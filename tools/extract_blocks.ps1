# [블록 떼기] 흉내 실행 시험용 - 원본 .ahk에서 함수·클래스·메서드 블록만 떼어 한 파일로 묶음
#  - 사용: powershell -File extract_blocks.ps1 -Src <원본> -Names 이름1,이름2,... -Out <출력> [-Fake]
#  - 이름 규칙 (ahk-dev.md):
#     · 함수 'Name'         : 줄 맨 앞 'Name(' ~ 줄 맨 앞 '}' (한 줄 '=>' 함수는 그 줄만)
#     · 클래스 'class:Name' : 줄 맨 앞 'class Name' ~ 줄 맨 앞 '}'
#     · 메서드 'Cls.Name'   : 'class Cls' 범위 안의 4칸 'static Name(' ~ 4칸 '}' (한 줄 '=>'는 그 줄만) -> 같은 Cls끼리 'class Cls {' … '}'로 감쌈
#     · 전역 줄 'global:Name' : 줄 맨 앞 'global Name ' 한 줄
#  - 블록 바로 위의 주석 줄(';'로 시작)은 넣지 않음 / 못 찾은 이름은 화면에 '없음'으로 알리고 exit 1
#  - -Fake: 화면·클립보드·키를 건드리는 내장 함수를 가짜 이름으로 바꿈 (시험 본문이 Fake… 함수를 정의)
#      Send( SendText( SendInput( SendEvent( MsgBox( ToolTip( ClipWait( Reload( -> FakeSend( …
#      A_Clipboard -> FakeClipboard / ClipboardAll() -> FakeClipboardAll()
param(
    [Parameter(Mandatory = $true)][string[]]$Src,   # 8단계: 여러 파일 (실행 파일 + 라이브러리) - 이어 붙여 찾음 (블록은 파일을 넘지 않음)
    [Parameter(Mandatory = $true)][string[]]$Names,
    [Parameter(Mandatory = $true)][string]$Out,
    [switch]$Fake
)
$all = New-Object System.Collections.Generic.List[string]
foreach ($sf in $Src) { $all.AddRange([IO.File]::ReadAllLines($sf, [Text.UTF8Encoding]::new($false))); $all.Add('') }
$lines = $all.ToArray()
$missing = @()
$plain = New-Object System.Collections.Generic.List[string]
$methods = [ordered]@{}

function Get-Block([string[]]$ls, [int]$start, [string]$endRx) {
    # 시작 줄이 '=>' 한 줄 함수면 그 줄만 (끝이 '{'가 아닌 경우)
    $first = $ls[$start]
    if ($first -match '=>' -and $first -notmatch '\{\s*(;.*)?$') { return @($first) }
    $res = New-Object System.Collections.Generic.List[string]
    for ($i = $start; $i -lt $ls.Length; $i++) {
        $res.Add($ls[$i])
        if ($i -gt $start -and $ls[$i] -match $endRx) { break }
    }
    return $res.ToArray()
}

foreach ($nm in $Names) {
    $found = $false
    if ($nm -like 'class:*') {
        $c = $nm.Substring(6)
        $rx = '^class\s+' + [regex]::Escape($c) + '\b'
        for ($i = 0; $i -lt $lines.Length; $i++) {
            if ($lines[$i] -match $rx) { $plain.AddRange([string[]](Get-Block $lines $i '^\}')); $plain.Add(''); $found = $true; break }
        }
    } elseif ($nm -like 'global:*') {
        $g = $nm.Substring(7)
        $rx = '^global\s+' + [regex]::Escape($g) + '\b'
        for ($i = 0; $i -lt $lines.Length; $i++) {
            if ($lines[$i] -match $rx) { $plain.Add($lines[$i]); $found = $true; break }
        }
    } elseif ($nm -match '^([A-Za-z_]\w*)\.([A-Za-z_]\w*)$') {
        $cls = $Matches[1]; $m = $Matches[2]
        $rx = '^    static\s+' + [regex]::Escape($m) + '\s*(\(|:=|=>)'
        # 0.6.0 전반 점검 E1: 그 클래스 범위(줄 맨 앞 'class Cls' ~ 다음 줄 맨 앞 '}') 안에서만 찾음
        #  (예전: 파일 전체에서 첫 4칸 'static 이름'을 잡아 다른 클래스·함수 안 static 줄을 가져옴 - 예 PopupManager.Busy가 StopMacro의 'static busy := …')
        $crx = '^class\s+' + [regex]::Escape($cls) + '\b'
        $cs = -1; $ce = -1
        for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match $crx) { $cs = $i; break } }
        if ($cs -ge 0) { for ($i = $cs + 1; $i -lt $lines.Length; $i++) { if ($lines[$i] -match '^\}') { $ce = $i; break } } }
        for ($i = $cs + 1; $cs -ge 0 -and $i -lt $ce; $i++) {
            if ($lines[$i] -match $rx) {
                if (-not $methods.Contains($cls)) { $methods[$cls] = New-Object System.Collections.Generic.List[string] }
                if ($Matches[1] -eq ':=') { $methods[$cls].Add($lines[$i]) }   # 정적 속성 한 줄 (메서드 인자의 ':='와 구별)
                else { $methods[$cls].AddRange([string[]](Get-Block $lines $i '^    \}')) }
                $found = $true; break
            }
        }
    } else {
        $rx = '^' + [regex]::Escape($nm) + '\(.*\)\s*(=>|\{\s*(;.*)?$)'   # 정의 줄만 (줄 맨 앞 호출 'Name(…)'은 아님)
        for ($i = 0; $i -lt $lines.Length; $i++) {
            if ($lines[$i] -match $rx) { $plain.AddRange([string[]](Get-Block $lines $i '^\}')); $plain.Add(''); $found = $true; break }
        }
    }
    if (-not $found) { $missing += $nm }
}
$outL = New-Object System.Collections.Generic.List[string]
$outL.Add('; ---- extract_blocks.ps1 이 ' + (($Src | ForEach-Object { [IO.Path]::GetFileName($_) }) -join ' + ') + ' 에서 뗀 블록 (' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ') ----')
$outL.AddRange($plain)
foreach ($cls in $methods.Keys) {
    $outL.Add('class ' + $cls + ' {')
    $outL.AddRange($methods[$cls])
    $outL.Add('}')
    $outL.Add('')
}
$text = ($outL -join "`n") + "`n"
if ($Fake) {
    foreach ($f in 'SendText', 'SendInput', 'SendEvent', 'Send', 'MsgBox', 'ToolTip', 'ClipWait', 'Reload') {
        $text = [regex]::Replace($text, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
    }
    $text = [regex]::Replace($text, '(?<![\w.])ClipboardAll\(\)', 'FakeClipboardAll()')
    $text = [regex]::Replace($text, '(?<![\w.])A_Clipboard\b', 'FakeClipboard')
    # 가짜 클립보드는 시험 본문의 전역 변수 -> 함수 안에서 대입하면 지역이 되므로 함수·메서드 머리 줄 뒤에 global 선언을 넣음
    if ($text.Contains('FakeClipboard')) {
        $text = [regex]::Replace($text, '(?m)^((?:    static )?[A-Za-z_]\w*\([^\n]*\)\s*\{)[ \t]*(;[^\n]*)?$', ('$1' + "`n    global FakeClipboard"))
    }
}
[IO.File]::WriteAllText($Out, $text, [Text.UTF8Encoding]::new($false))
"블록 " + ($Names.Count - $missing.Count) + "/" + $Names.Count + "개 -> " + $Out
if ($missing.Count) { "없음: " + ($missing -join ', '); exit 1 }
exit 0

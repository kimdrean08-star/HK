# ==========================================================
# [읽기만 검사] 실행 파일 [파트 9] 점검 모드(class Diag)와 그 파트가 부르는 함수를 따라가며 화면을 바꾸는 호출이 없는지 검사 (읽기만 - 파일을 바꾸지 않음)
#  (사용자 요청 2026-10-24 - 점검 모드 '읽기만 하는지'는 이 스크립트로 확인, run_all에 넣음)
#  - 사용: powershell -ExecutionPolicy Bypass -File tools\check_readonly.ps1 [-Exe 실행 파일] [-Lib 라이브러리] [-SelfTest]
#  - 따라가기: Diag의 모든 메서드에서 시작 -> 본문(주석 뺌)의 호출을 따라감
#     · 줄 맨 앞에 정의된 함수의 호출 '이름(' / 인자로 넘긴 함수 이름 ('(이름,' · ', 이름)' - 콜백) / 정의 줄의 자기 이름은 빼고
#     · '클래스.메서드(' (실행 파일·라이브러리의 class) / 'this.메서드(' (그 클래스)
#     · 객체 값의 메서드(Configs.Option.Load 등)는 따라가지 않음 (BeginMacro의 LoadOptions 같은 작업 시작 공통 길 - 모든 F키 작업과 같음)
#  - 금지 호출 (주석 뺀 본문): SafeClick · ActivateWin · WinActivate · WinRestore · WinMaximize · WinMinimize · WinMove · Send·SendText·SendInput·SendEvent·SendPlay
#     · ControlSend · ControlClick · ControlFocus · Click · MouseMove · MouseClick · ScrollIntoView · ScrollToTopFor · ScrollAncestorsTop · SetScrollPercent
#     · PostMessage · SendMessage · SelectWorkNotepadTab · A_Clipboard 대입 · ClipboardAll · BlockInput · Hotkey · MsgBox · Run
#     (크롬 접근성 깨우기 WakeChromeAccessibility의 SendMessageTimeoutW(WM_GETOBJECT)는 DllCall 글자라 걸리지 않음 - 읽기 허용)
#  - 누르기 판정(dry): UIAHelper.ClickElement를 부르는 곳은 마지막 인자가 true(dry)여야 함 / ClickElement·ClickAction 안의 누름 호출
#     (ComCall(3|4, pat|p|el))은 바로 앞 4줄 안에 'if (dry)'가 있어야 함 / ClickElement 안의 ClickAction 호출은 dry를 넘겨야 함
#  - -SelfTest: 금지 호출·dry 빠짐·dry 확인 빠짐을 메모리 사본에 일부러 넣어 모두 잡는지 확인 (원본은 0이어야 함)
#  - 결과: exit 코드 = 문제 수 (-SelfTest는 못 잡은 경우 수)
# ==========================================================
param(
    [string]$Exe = (Join-Path (Split-Path $PSScriptRoot -Parent) 'salesforce_auto_v7.ahk'),
    [string]$Lib = (Join-Path (Split-Path $PSScriptRoot -Parent) 'hk_lib_v7.ahk'),
    [switch]$SelfTest
)
$enc = [Text.UTF8Encoding]::new($false)
$ban = @(
    'SafeClick\(', 'ActivateWin\(', 'WinActivate\(', 'WinRestore\(', 'WinMaximize\(', 'WinMinimize\(', 'WinMove\(',
    '(?<![\w.])Send(Text|Input|Event|Play)?\(', 'ControlSend(Text)?\(', 'ControlClick\(', 'ControlFocus\(', '(?<![\w.])Click\(',
    'MouseMove\(', 'MouseClick(Drag)?\(', 'ScrollIntoView\(', 'ScrollToTopFor\(', 'ScrollAncestorsTop\(', 'SetScrollPercent',
    'PostMessage\(', '(?<![\w.])SendMessage\(', 'SelectWorkNotepadTab\(', 'A_Clipboard\s*:=', 'ClipboardAll\(', 'BlockInput\(',
    '(?<![\w.])Hotkey\(', '(?<![\w.])MsgBox\(', '(?<![\w.])Run\('
)

function StripComment([string]$s) { return [regex]::Replace($s, '(^|[ \t]);.*$', '') }

# 블록 나누기: 키 'Func' / 'Class.Method' -> @{ file; text(주석 뺀 줄들) }
function Parse([string[]]$exeLines, [string[]]$libLines) {
    $blocks = @{}
    foreach ($src in @(@('exe', $exeLines), @('lib', $libLines))) {
        $tag = $src[0]; $L = $src[1]
        $cls = ''
        for ($i = 0; $i -lt $L.Count; $i++) {
            $s = $L[$i]
            if ($s -match '^class\s+([A-Za-z_]\w*)') { $cls = $Matches[1]; continue }
            if ($cls -ne '' -and $s -match '^\}') { $cls = ''; continue }
            $name = ''; $endRx = ''
            if ($cls -eq '' -and $s -match '^([A-Za-z_]\w*)\(.*\)\s*(=>|\{\s*(;.*)?$)') { $name = $Matches[1]; $endRx = '^\}' }
            elseif ($cls -ne '' -and $s -match '^    (?:static\s+)?([A-Za-z_]\w*)\(.*\)\s*(=>|\{\s*(;.*)?$)') { $name = $cls + '.' + $Matches[1]; $endRx = '^    \}' }
            if ($name -eq '') { continue }
            $body = New-Object System.Collections.Generic.List[string]
            $body.Add((StripComment $s))
            if ($s -match '=>' -and $s -notmatch '\{\s*(;.*)?$') {
                while ($i + 1 -lt $L.Count -and $L[$i + 1].Trim() -match '^(\.|\?|:|\|\||&&|,)') { $i++; $body.Add((StripComment $L[$i])) }   # 이어 쓴 줄
            } else {
                for ($j = $i + 1; $j -lt $L.Count; $j++) { $body.Add((StripComment $L[$j])); if ($L[$j] -match $endRx) { break } }
                $i = $j
            }
            $blocks[$name] = @{ file = $tag; cls = $cls; lines = $body.ToArray() }
        }
    }
    return $blocks
}

function Analyze([string[]]$exeLines, [string[]]$libLines) {
    $blocks = Parse $exeLines $libLines
    $funcs = @{}
    foreach ($k in $blocks.Keys) { if ($k -notmatch '\.') { $funcs[$k] = $true } }
    $queue = New-Object System.Collections.Generic.Queue[string]
    $seen = @{}
    foreach ($k in $blocks.Keys) { if ($k -like 'Diag.*') { $queue.Enqueue($k); $seen[$k] = $true } }
    while ($queue.Count) {
        $k = $queue.Dequeue()
        $b = $blocks[$k]
        $text = (@([regex]::Replace($b.lines[0], '^\s*(?:static\s+)?[A-Za-z_]\w*\(', '(')) + @($b.lines | Select-Object -Skip 1)) -join "`n"   # 정의 줄의 자기 이름은 빼고
        $text = [regex]::Replace($text, '"[^"\n]*"', '""')                 # 글자열 안 낱말은 호출로 보지 않음
        $next = @()
        foreach ($m in [regex]::Matches($text, '(?<![\w.])([A-Za-z_]\w*)\(')) { $n = $m.Groups[1].Value; if ($funcs.ContainsKey($n)) { $next += $n } }            # 함수 호출
        foreach ($m in [regex]::Matches($text, '[(,]\s*([A-Za-z_]\w*)\s*(?=[,)])')) { $n = $m.Groups[1].Value; if ($funcs.ContainsKey($n)) { $next += $n } }      # 인자로 넘긴 함수 (콜백)
        foreach ($m in [regex]::Matches($text, '\b([A-Za-z_]\w*)\.([A-Za-z_]\w*)\(')) { $n = $m.Groups[1].Value + '.' + $m.Groups[2].Value; if ($blocks.ContainsKey($n)) { $next += $n } }
        if ($b.cls -ne '') { foreach ($m in [regex]::Matches($text, '\bthis\.([A-Za-z_]\w*)\(')) { $n = $b.cls + '.' + $m.Groups[1].Value; if ($blocks.ContainsKey($n)) { $next += $n } } }
        foreach ($n in $next) { if (-not $seen.ContainsKey($n)) { $seen[$n] = $true; $queue.Enqueue($n) } }
    }
    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($k in ($seen.Keys | Sort-Object)) {
        $b = $blocks[$k]
        for ($i = 0; $i -lt $b.lines.Count; $i++) {
            $line = [regex]::Replace($b.lines[$i], '"[^"\n]*"', '""')
            foreach ($rx in $ban) { if ($line -match $rx) { $bad.Add(('{0} ({1}): 금지 호출 {2} - {3}' -f $k, $b.file, $Matches[0], $b.lines[$i].Trim())) } }
            if ($k -ne 'UIAHelper.ClickElement' -and $line -match 'ClickElement\(') {
                $from = $b.lines[$i].IndexOf('ClickElement(') + 'ClickElement('.Length
                $depth = 1; $j = $from
                while ($j -lt $b.lines[$i].Length -and $depth -gt 0) { $ch = $b.lines[$i][$j]; if ($ch -eq '(') { $depth++ } elseif ($ch -eq ')') { $depth-- }; $j++ }
                $callArgs = $b.lines[$i].Substring($from, [Math]::Max(0, $j - $from - 1))
                if ($callArgs -notmatch ',\s*true\s*$') { $bad.Add(('{0} ({1}): ClickElement를 dry(마지막 인자 true) 없이 부름 - {2}' -f $k, $b.file, $b.lines[$i].Trim())) }
            }
            if ($k -eq 'UIAHelper.ClickElement' -and $line -match 'ClickAction\(' -and $line -notmatch 'ClickAction\([^)]*\bdry\)') {
                $bad.Add(('{0}: ClickAction에 dry를 넘기지 않음 - {1}' -f $k, $b.lines[$i].Trim()))
            }
            if (($k -eq 'UIAHelper.ClickElement' -or $k -eq 'UIAHelper.ClickAction') -and $line -match 'ComCall\(\s*[34]\s*,\s*(pat|p|el)\s*\)') {
                $guard = $false
                for ($g = [Math]::Max(0, $i - 4); $g -lt $i; $g++) { if ($b.lines[$g] -match 'if \(dry\)') { $guard = $true } }
                if (-not $guard) { $bad.Add(('{0}: 누름 호출 앞 4줄 안에 if (dry)가 없음 - {1}' -f $k, $b.lines[$i].Trim())) }
            }
        }
    }
    $nE = @($seen.Keys | Where-Object { $blocks[$_].file -eq 'exe' }).Count
    return [pscustomobject]@{ reached = $seen.Count; exe = $nE; lib = $seen.Count - $nE; bad = $bad; hasDiag = @($seen.Keys | Where-Object { $_ -like 'Diag.*' }).Count }
}

$exeLines = [IO.File]::ReadAllLines($Exe, $enc)
$libLines = [IO.File]::ReadAllLines($Lib, $enc)
if (-not $SelfTest) {
    $r = Analyze $exeLines $libLines
    if (-not $r.hasDiag) { '읽기만 검사: class Diag를 찾지 못함'; exit 1 }
    '읽기만 검사: 따라간 함수·메서드 {0}개 (Diag {1} · 실행 파일 {2} · 라이브러리 {3}) / 문제 {4}' -f $r.reached, $r.hasDiag, ($r.exe - $r.hasDiag), $r.lib, $r.bad.Count
    $r.bad | ForEach-Object { '  ! ' + $_ }
    exit $r.bad.Count
}

# ---------- -SelfTest: 일부러 넣은 문제를 잡는지 ----------
function Inject([string[]]$lines, [string]$afterRx, [string]$add) {
    $out = New-Object System.Collections.Generic.List[string]
    $done = $false
    foreach ($s in $lines) { $out.Add($s); if (-not $done -and $s -match $afterRx) { $out.Add($add); $done = $true } }
    if (-not $done) { throw "넣을 자리 없음: $afterRx" }
    return $out.ToArray()
}
$cases = @(
    @{ name = '원본은 문제 0'; exe = $exeLines; lib = $libLines; want = 0 },
    @{ name = 'Diag 메서드에 SafeClick'; exe = (Inject $exeLines '^    static Press\(rc\) \{' '        SafeClick(rc, 60)'); lib = $libLines; want = 1 },
    @{ name = '깊은 함수(FlowScan.ScanF2Entry)에 ScrollIntoView'; exe = (Inject $exeLines '^    static ScanF2Entry\(' '        UIAHelper.ScrollIntoView(0)'); lib = $libLines; want = 1 },
    @{ name = '라이브러리 함수(FocusCheck)에 Send'; exe = $exeLines; lib = (Inject $libLines '^FocusCheck\(' '    Send("^a")'); want = 1 },
    @{ name = 'Diag의 ClickElement dry 빠짐'; exe = @($exeLines | ForEach-Object { $_.Replace('UIAHelper.ClickElement(rc.ref, x, y, &why, true)', 'UIAHelper.ClickElement(rc.ref, x, y, &why)') }); lib = $libLines; want = 1 },
    @{ name = 'ClickAction의 if (dry) 빠짐'; exe = $exeLines; lib = @($libLines | ForEach-Object { if ($_ -match '^\s+if \(dry\)$') { '            ;' } else { $_ } }); want = 1 }
)
$miss = 0
foreach ($c in $cases) {
    $r = Analyze $c.exe $c.lib
    $ok = if ($c.want -eq 0) { $r.bad.Count -eq 0 } else { $r.bad.Count -ge 1 }
    if (-not $ok) { $miss++ }
    '{0} {1}: 문제 {2}개' -f ($(if ($ok) { '통과' } else { '실패' })), $c.name, $r.bad.Count
}
'check_readonly 자체 시험: 통과 {0} / 실패 {1}' -f ($cases.Count - $miss), $miss
exit $miss

# [8단계 라이브러리 나누기] 실행 파일에서 라이브러리 블록(함수·클래스 + 바로 위 주석)을 잘라 hk_lib_v7.ahk를 만듦
#  - 사용: powershell -File split8.ps1 [-Header <라이브러리 머리 파일>]
#  - 한 번만 (hk_lib_v7.ahk가 이미 있으면 멈춤) / 실행 파일은 같은 이름으로 고쳐 씀 (LF, BOM 없음)
#  - 블록 범위: 정의 줄 바로 위에 붙은 ';' 주석 줄들(빈 줄에서 멈춤, '; ####'·'; ## [' 머리 줄은 넣지 않음) ~ 줄 맨 앞 '}' (한 줄 '=>' 함수는 그 줄)
#    + 블록 뒤 빈 줄 1개 / HandleGlobalError는 위 'OnError(HandleGlobalError)' 줄을 실행 파일에 남기고 그 위 주석은 함께 옮김
#  - 엔진은 '; ## [파트 2]' 머리부터 '; ## [파트 2-2]' 머리 앞까지 통째로 (머리 줄은 '## [라이브러리 L6]'로)
param([string]$Header = '')
$ErrorActionPreference = 'Stop'
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'
$enc = [Text.UTF8Encoding]::new($false)
if (Test-Path $lib) { "이미 있음: $lib"; exit 1 }
$ls = [Collections.Generic.List[string]]::new([IO.File]::ReadAllLines($src, $enc))

function Find-Def([string]$name) {
    if ($name -like 'class:*') {
        $rx = '^class\s+' + [regex]::Escape($name.Substring(6)) + '\b'
    } else {
        $rx = '^' + [regex]::Escape($name) + '\(.*\)\s*(=>|\{\s*(;.*)?$)'
    }
    $hits = @()
    for ($i = 0; $i -lt $ls.Count; $i++) { if ($ls[$i] -match $rx) { $hits += $i } }
    if ($hits.Count -ne 1) { throw "정의를 찾지 못했거나 여럿: $name ($($hits.Count))" }
    return $hits[0]
}
function IsHeadLine([string]$s) { return ($s -match '^; #{10,}' -or $s -match '^; ## \[') }
function Cut-Block([string]$name) {
    $i = Find-Def $name
    $s = $i
    while ($s -gt 0 -and $ls[$s - 1].StartsWith(';') -and -not (IsHeadLine $ls[$s - 1])) { $s-- }
    $first = $ls[$i]
    if ($name -notlike 'class:*' -and $first -match '=>' -and $first -notmatch '\{\s*(;.*)?$') {
        $e = $i
    } else {
        $e = $i + 1
        while ($e -lt $ls.Count -and $ls[$e] -ne '}') { $e++ }
        if ($e -ge $ls.Count) { throw "블록 끝 '}'을 찾지 못함: $name" }
    }
    $extra = @()
    if ($name -eq 'HandleGlobalError' -and $i -gt 0 -and $ls[$i - 1].StartsWith('OnError(')) {
        # 'OnError(HandleGlobalError)' 줄은 실행 파일에 남기고, 그 위 주석은 함수와 함께 옮김
        $k = $i - 1; $c = $k
        while ($c -gt 0 -and $ls[$c - 1].StartsWith(';') -and -not (IsHeadLine $ls[$c - 1])) { $c-- }
        if ($c -lt $k) {
            $extra = $ls.GetRange($c, $k - $c).ToArray()
        }
        $s = $i
    }
    if ($e + 1 -lt $ls.Count -and $ls[$e + 1] -eq '') { $e++ }
    $block = [Collections.Generic.List[string]]::new()
    $block.AddRange([string[]]$extra)
    $block.AddRange([string[]]$ls.GetRange($s, $e - $s + 1).ToArray())
    $ls.RemoveRange($s, $e - $s + 1)
    if ($extra.Count) { $ls.RemoveRange($i - 1 - $extra.Count, $extra.Count) }
    if ($block[$block.Count - 1] -ne '') { $block.Add('') }
    return $block
}
function Section-Head([string]$tag, [string]$title) {
    return @('; ##########################################################', "; ## [라이브러리 $tag] $title", '; ##########################################################', '')
}

$sections = @(
    @{ tag = 'L1'; title = '툴팁 · 조건 대기 · 작업 시작/끝 · 전역 오류'; names = @('Tip', 'HideTip', 'KStr', 'WaitUntil', 'WaitStableRect', 'WaitMs', 'OptGet', 'CanStartMacro', 'BeginMacro', 'SetStep', 'LogRunEnd', 'EndMacro', 'FmtMs', 'ErrStackBrief', 'HandleGlobalError') },
    @{ tag = 'L2'; title = '실행 로그 · 고객 정보 가림 · 오류 파일 · 멈춤 도우미'; names = @('Log', 'RunLogOnly', 'RunLogAdd', 'MaskDigits', 'CleanupOldLogs', 'ErrorFileName', 'WinInfoText', 'WriteErrorFile', 'StopRecord', 'StopMacro', 'WaitOrStop') },
    @{ tag = 'L3'; title = '키 · 클립보드 · 붙여넣기 반영 확인 · 키 입력 전 커서 확인'; names = @('ReleaseModifiers', 'CopySelection', 'SafeRestoreClipboard', 'RestoreClipOrWarn', 'PasteAndConfirm', 'PasteReader', 'ChromeFocusValue', 'FocusCheck', 'WaitFocus', 'WaitSelectKeysUp') },
    @{ tag = 'L4'; title = '창 · 파일 · 글자 도구 (상담 창·소프트폰 창 찾기 · 메모장 본문 · 창 제목 바뀜)'; names = @('IsBrowserExe', 'ActivateWin', 'GetWinRect', 'GetTargetChromeHwnd', 'GetSoftphoneChromeHwnd', 'NotePasted', 'NoteEditCtl', 'NoteBodyIds', 'WinTitleChanged', 'ReadTextAuto', 'SafeGetFileStamp', 'ToIndex', 'FitOneLine', 'BindAction') },
    @{ tag = 'L5'; title = '클릭 (SafeClick - 찾아 둔 요소에만 백그라운드 동작) · 클릭 멈춤'; names = @('SafeClick', 'TargetPoint', 'StopForBgClickFail', 'StopForFocusLost') }
)
$out = [Collections.Generic.List[string]]::new()
if ($Header -ne '') { $out.AddRange([IO.File]::ReadAllLines($Header, $enc)); $out.Add('') }
foreach ($sec in $sections) {
    $out.AddRange([string[]](Section-Head $sec.tag $sec.title))
    foreach ($n in $sec.names) { $out.AddRange([string[]](Cut-Block $n)) }
}
# L6 엔진 (파트 2 통째로)
$p2 = $ls.FindIndex([Predicate[string]]{ param($x) $x -like '; ## `[파트 2`]*' })
$p22 = $ls.FindIndex([Predicate[string]]{ param($x) $x -like '; ## `[파트 2-2`]*' })
if ($p2 -lt 1 -or $p22 -lt $p2) { throw "파트 2 머리를 못 찾음" }
$eng = $ls.GetRange($p2 - 1, ($p22 - 1) - ($p2 - 1)).ToArray()
$ls.RemoveRange($p2 - 1, ($p22 - 1) - ($p2 - 1))
$eng[1] = '; ## [라이브러리 L6] 크롬 UIAutomation 화면 읽기·누르기 엔진 (LogOnce · UIAEl · UIAScan · UIAHelper)'
$out.AddRange([string[]]$eng)
# L7 설정 파일 틀
$out.AddRange([string[]](Section-Head 'L7' '설정 파일 읽기 틀 (ConfigFile - 바뀐 때만 읽기 · 구역 잘라내기)'))
foreach ($n in @('class:ConfigFile', 'ExtractSettingsSection')) { $out.AddRange([string[]](Cut-Block $n)) }
while ($out.Count -and $out[$out.Count - 1] -eq '') { $out.RemoveAt($out.Count - 1) }
# 라이브러리 안의 '[LIB]' 표시는 이제 필요 없음 (8단계 옮김 표시였음)
$txt = ($out -join "`n") + "`n"
$txt = [regex]::Replace($txt, '\s*;\s*\[LIB\](?=\s*$)', '', 'Multiline')
$txt = [regex]::Replace($txt, '  \[LIB\]', '')
[IO.File]::WriteAllText($lib, $txt, $enc)
[IO.File]::WriteAllText($src, (($ls -join "`n") + "`n"), $enc)
"라이브러리 {0}줄 / 실행 파일 {1}줄" -f ($txt -split "`n").Count, $ls.Count

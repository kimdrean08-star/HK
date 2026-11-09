# [2단계 시험 블록 만들기] 실제 v7 파일에서 블록을 떼고 화면·키·창 함수를 가짜 이름으로 바꿈
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't2_blocks.ahk'
$names = 'PasteAndConfirm', 'FocusCheck', 'WaitFocus', 'WaitUntil', 'StepWaitLog', 'WaitMs', 'SafeClick', 'ClickFrontExe', 'ClickFrontWait', 'TargetPoint', 'StartupWindowRegistration',   # StepWaitLog: 최적화 GAP-5 붙여넣기 WAIT 줄
         'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$t = $t.Replace('PasteReader()', 'FakeReaderGet()')
$t = [regex]::Replace($t, '(?<![\w.])WinActive\(', 'FakeWinActive(')
$t = [regex]::Replace($t, '(?<![\w.])WinGetProcessName\(', 'FakeProcName(')
$t = $t.Replace('UIAHelper.ClickElement(', 'FakeClick(')
$t = $t.Replace('UIAHelper.GetFocused(', 'FakeFocus.Get(')
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

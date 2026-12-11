# [2단계 시험 블록 만들기] 실제 v7 파일에서 블록을 떼고 화면·키·창 함수를 가짜 이름으로 바꿈
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t2_blocks.ahk'
$names = 'PasteAndConfirm', 'FocusCheck', 'WaitFocus', 'WaitUntil', 'StepWaitLog', 'WaitMs', 'SafeClick', 'ClickFrontExe', 'ClickFrontWait', 'ClickOwnWin', 'ClickFrontIsOther', 'ClickSameBrowser', 'ClickRefocus', 'ClickTargetWin', 'TargetPoint', 'StartupWindowRegistration', 'IsBrowserExe',   # StepWaitLog: 최적화 GAP-5 붙여넣기 WAIT 줄
         'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$t = $t.Replace('PasteReader()', 'FakeReaderGet()')
$t = [regex]::Replace($t, '(?<![\w.])WinActive\(', 'FakeWinActive(')
$t = [regex]::Replace($t, '(?<![\w.])WinGetProcessName\(', 'FakeProcName(')
$t = $t.Replace('UIAHelper.ClickElement(', 'FakeClick(')
# 0.13.0 앞 창 바로잡기 (ClickOwnWin·ClickTargetWin): 창 있음·프로세스 번호·최상위 창도 가짜 (ActivateWin은 떼지 않음 - 시험 본문이 가짜를 정의)
$t = [regex]::Replace($t, '(?<![\w.])WinExist\(', 'FakeWinExist(')
$t = [regex]::Replace($t, '(?<![\w.])WinGetPID\(', 'FakePid(')
$t = $t.Replace('UIAHelper.TopOf(', 'FakeTopOf(')
$t = $t.Replace('UIAHelper.GetFocused(', 'FakeFocus.Get(')
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

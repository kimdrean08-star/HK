# [6단계 시험 블록 만들기] 실제 v7 파일에서 F2 흐름 블록을 떼어 t6_blocks.ahk로 (-Fake + 창 함수·FlowScan 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't6_blocks.ahk'
$names = 'WaitUntil', 'WaitMs', 'OptGet', 'WaitStableRect', 'FocusCheck', 'WaitFocus', 'GetProductInfo', 'ProductCellLooksWrong',
         'IsValidContractNo', 'FitOneLine', 'F2Step', 'F2Stop', 'F2StopCleanup', 'F2AfterRun', 'TreeCause', 'F2SympStopWhy',
         'F2ListCleared', 'F2ProductUnmapped', 'AiReclickSkipOk', 'ProcessStep3_Salesforce', 'ProcessStep3_Part2_Symptom',
         'StartRecommendWatcher', 'StopRecommendWatcher', 'WatchRecommendModal', 'ProcessRecommendSelect', 'RecStop',
         'ScanTreeBaseline', 'ClickTreeItemVerified', 'RecModalBlocks', 'ShowRecommendMenuIfIdle', 'WaitDrawerTabSwitch', 'class:ScreenRef'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
foreach ($f in 'WinExist', 'WinActive', 'WinGetTitle', 'WinGetMinMax') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

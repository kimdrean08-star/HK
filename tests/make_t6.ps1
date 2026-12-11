# [6단계 시험 블록 만들기] 실제 v7 파일에서 F2 흐름 블록을 떼어 t6_blocks.ahk로 (-Fake + 창 함수·FlowScan 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t6_blocks.ahk'
$names = 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest', 'class:HudStat',   # 0.6.0 상태 줄 (추천 성공 뒤 '입력 중' 지움 - 그리기는 가짜 status_fake.ahk)
         'WaitUntil', 'WaitMs', 'OptGet', 'WaitStableRect', 'FocusCheck', 'WaitFocus', 'GetProductInfo', 'ProductCellLooksWrong',
         'IsValidContractNo', 'FitOneLine', 'F2Step', 'F2Stop', 'F2StopCleanup', 'F2AfterRun', 'TreeCause', 'F2SympStopWhy',
         'F2ListCleared', 'F2ProductUnmapped', 'AiReclickSkipOk', 'ProcessStep3_Salesforce', 'ProcessStep3_Part2_Symptom',
         'StartRecommendWatcher', 'StopRecommendWatcher', 'WatchRecommendModal', 'ProcessRecommendSelect', 'RecStop',
         'ScanTreeBaseline', 'ClickTreeItemVerified', 'RecModalBlocks', 'ShowRecommendMenuIfIdle', 'WaitDrawerTabSwitch', 'class:ScreenRef',
         'RecDialogGone', 'RecNoDialogEnd', 'ShowRecommendMenu',  # 7.3.0 추천 창 없음 (ShowRecommendMenu는 아래에서 RealShowRecommendMenu로 이름을 바꿈 - 시험 파일의 가짜와 겹치지 않게 / 0.12.0: 추천 메뉴 저절로 닫기 RecMenuAutoCloseTick·StartRecMenuAutoClose는 원본에서 뺌)
         'CsmsContractPick', 'CsmsColOf', 'F2CsmsFrontHwnd', 'F2CsmsPlan', 'F2SubSameOk', 'F2MidReclick', 'WinRoleWhy', 'WinRoleFail', 'WinRoleName',   # 0.9.0 상담 창 못 정한 까닭 안내 / 0.2.0 CSMS 계약 목록 화면 읽기·Shift+F2 (판정 함수는 실제 블록 - 화면 읽기 FlowScan.ScanCsmsContracts는 가짜)
         'F2ResumePlan', 'F2ResumeDrawerOk', 'F2ResumeDrawerRead', 'F2RowSaved', 'F2PreSaveCheck', 'F2SaveRowsDone', 'F2RowsRead', 'F2NoState', 'F2SympSame', 'F2ProductStage',   # 0.22.0 증상 팝업 먼저 (같음 판정·제품 단계 - 1부에서 뗌) / 0.20.0 세일즈포스 화면 F2 - 안 된 단계부터 (판정은 실제 블록 - 화면 읽기 FlowScan.ScanF2Resume·서랍 Search 값 UIAHelper.GetValue는 가짜)
         'class:TipBg',   # 0.6.0 UI/UX T1: F2 시작 전 진행 안내를 버리는 줄 (추천 메뉴로 갈 때)
         'TreeRowForClick'   # 0.0.2 (2026-11-02): 사라진 목록 행 다시 읽기 (요소 사라짐 판정 TreeElGone은 실제 UIA 호출이라 떼지 않고 시험 파일의 가짜를 씀 - 실제 함수는 t3_real)
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (Tip·멈춤 도우미·옵션이 KeyText 등을 부름)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
foreach ($f in 'WinExist', 'WinActive', 'WinGetTitle', 'WinGetMinMax') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
# 7.3.0 (점검 recmenu-3): 실제 ShowRecommendMenu는 이름을 바꿔 시험 (다른 블록이 부르는 ShowRecommendMenu는 시험 파일의 가짜) / (0.12.0: 저절로 닫기 타이머를 가짜 SetTimer로 바꾸던 줄은 뺌)
$t = [regex]::Replace($t, '(?m)^ShowRecommendMenu\(\) \{', 'RealShowRecommendMenu() {')
[IO.File]::WriteAllText($out, $t, $enc)
[IO.File]::AppendAllText($out, "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk')), $enc)   # 0.6.0 상태 줄 그리기 가짜
"가짜 바꿈 끝 -> $out"

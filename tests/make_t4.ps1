# [4단계 시험 블록 만들기] 실제 v7 파일에서 설정·상태 파일·팝업 도우미·F4 멈춤 블록을 떼어 t4_blocks.ahk로 (-Fake: 키·클립보드·툴팁 가짜)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t4_blocks.ahk'
$names = 'WaitUntil', 'WaitMs', 'OptGet', 'class:ConfigFile', 'IniTextEncode', 'IniTextDecode', 'IniFieldsPack', 'IniFieldsUnpack',
         'SaveSessionState', 'NoteWriteFail', 'LoadSessionState', 'SavedBrowserHwnd', 'WinAutoRegister', 'WinRoleSet', 'WinRoleName', 'WinRoleWhy', 'WinExeTail',   # 0.9.0 자동 등록 뒤 상태 저장 (0.23.0 WinExeTail 등록 로그 꼬리)
         'SettingsSrc', 'SettingsCurrent', 'SettingsSecInfo', 'SettingsSaved', 'SettingsIniKey', 'SettingsIniSection', 'SettingsOptionText', 'SettingsDefault',
         'ProductRowsParse', 'ApplyProductMap', 'SymptomRowsParse', 'ApplySymptomList', 'SendTextParse', 'ApplySendMessage',
         'HistoryRowsParse', 'ApplyHistoryTemplates', 'OptionSpecs', 'ParseOptions', 'OptionValue',
         'ApplyOptions', 'ApplyTemplateVars', 'GetTemplate', 'ToIndex', 'GetProductInfo',
         'ProductCellLooksWrong', 'SymptomMenuInfoRows', 'FitOneLine', 'SelectSymptom', 'SymptomMenuCancel',
         'StopWorkPaste', 'WaitWorkFocus', 'ChromeEditFocused', 'NotepadBodyFocused', 'WaitSelectKeysUp',
         'ResetSessionVariables', 'VarPick', 'ShowHistoryMenu', 'BindAction', 'PasteHistoryTemplateKey', 'RecallPasteText',   # 7.3.0 생년월일 변수 (변수삭제·VarPick birth / 7.6.0: '생년월일' 줄은 물결 키 메뉴, F4 팝업은 이력셋만)
         'class:UiCol', 'HudRows', 'HudVal', 'OneLineText', 'HudAnyVal', 'HudPhone', 'HudCellsJoin', 'HudNamesDiffer', 'HudPhonesDiffer', 'HudPhoneShow', 'HudNamesSame', 'HudBirthView', 'HudEmptyGray', 'HudDims', 'HudTotalH', 'HudStatusH', 'HudRowUnits', 'HudFlow', 'HudSplitText', 'HudCellRects', 'HudWrapLogText',   # 0.0.1 색 조각 (순수 함수) / 7.6.0 HUD 3줄 글 (화면 없이 - HudLayout·HudTextH·HudSetClientSize는 창이 있어야 해 빼고 문법 검사만) / H3 값 있음·H6 전화번호 모양
         'ShowTildeMenu', 'TildeMenuItems', 'TildeMenuRows', 'SessionVarText', 'SessionVarLabel',   # 7.6.0 물결 키 메뉴
         'class:KeyQ', 'KeyQueueText', 'KeyQueueHeld', 'KeyQueueHeldTick',   # 7.7.0 선입력: WaitSelectKeysUp이 봄 (선입력 자체 시험은 t10_keyq) / 0.0.1 WaitSelectKeysUp 한도 넘김 'q' / 0.11.0: HudRows는 선입력 줄을 안 그림 - KeyQueueText는 선입력 표시가 봄
         'class:KeyQTip', 'KeyQTipWant', 'KeyQTipUpdate', 'KeyQTipShow', 'KeyQTipHide', 'KeyQTipBroken',   # 0.11.0 마우스 옆 선입력 표시 - HudVisibleApply(F7·F8)가 함께 숨김·보임 (그리기 KeyQTipDraw·따라다니기 KeyQTipFollow는 t4_cfg 가짜 - 창 없음)
         'HudPosOnScreen',               # 7.7.2 HUD 자리가 화면 안인지 (MonitorFromPoint - 이 PC 모니터로 읽기만)
         'HudCellHit', 'HudCopyPlan', 'HudDragMoved', 'HudPressAccept', 'HudLParamXY', 'HudDragStartPos', 'HudTip', 'HudTipHide', 'HudStatusOn', 'HudStatusShow', 'HudStatusRest', 'HudStatusRefresh', 'HudStatusRemember', 'HudStatusIsResult', 'HudStatusParts', 'HudStatusSymColor', 'HudDimColor', 'HudStatusFlow', 'HudFitEll', 'HudWrapN', 'HudStatusBroken', 'HudStatusFallback', 'KeyQueueDup', 'KeyPressTick', 'class:HudStat', 'TipBgShow', 'TipShowNow', 'class:TipBg',   # 0.6.0 상태 줄 (그리기 HudStatusDraw는 가짜 status_fake.ahk) / 0.1.0 HUD 칸 복사 (0.3.0 HudFlow·HudCellRects는 시험 본문의 가짜 글 너비 FakeW10으로 / 누름·뗌 메시지 함수는 아래 t4m(가짜 창·마우스) - HudClickCell은 아래 t4p)
         'HudSavedAlphaValue', 'HudAlphaPick', 'HudLoadLook', 'HudMonitorWorkArea', 'ActiveWorkWin', 'class:SetWin',   # 0.1.0 HUD 모양 값 (0.6.0: 작은 HUD 설정 창을 뺌 - 통합 설정 창 시험은 t12 / SetWin은 HudEdgeCan이 봄)
         'HudSavedNum', 'HudSnapPct', 'HudGrowInside', 'HudMaxPct', 'HudPressEdge', 'HudEdgeZone', 'HudEdgeAt', 'HudEdgeCan', 'HudEdgePct', 'HudEdgeLeftX', 'HudEdgeLeftAvail', 'HudEdgeDone', 'HudScreenMaxPct', 'HudApplySize', 'HudApplyClickThrough',   #  (가짜 창 객체로 - t4 10-2절)
         'ShowSendOptionMenu', 'SendPayLine', 'SendProdText', 'SendProdRows'    # (0.19.0 SendProdText) 0.6.0 점검 v60-l7: F3 팝업 '포함 문구' 줄 (0.8.0: 판 확인 HKLibFixFile은 뺌 - 한 파일)
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (Tip·멈춤 도우미·옵션이 KeyText 등을 부름)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
[IO.File]::AppendAllText($out, "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk')), [Text.UTF8Encoding]::new($false))   # 0.6.0 상태 줄 그리기 가짜
# 7.6.0 점검 menu1: 실제 PasteToWorkWindow를 RealPasteToWorkWindow로 따로 떼어 t4p_blocks.ahk로 ('VAR' 로그가 작업 시작 뒤인지 - t4 11절)
#  - 따로 떼는 까닭: -Fake가 클립보드를 쓰는 블록이 있으면 모든 함수 머리에 'global FakeClipboard'를 넣음 -> 이 블록 파일에만
#  - t4_cfg의 가짜 PasteToWorkWindow(VarPick 시험)와 이름이 겹치지 않게 정의 줄만 바꿈
$outP = Join-Path $PSScriptRoot '생성\t4p_blocks.ahk'
#  - 0.1.0 점검 docs-4: HudClickCell도 여기 (클립보드를 쓰는 블록 - 가짜 클립보드 FakeClipboard·FakeClipWait로 t4 10-2절)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names 'PasteToWorkWindow', 'HudClickCell' -Out $outP -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$tp = [IO.File]::ReadAllText($outP, $enc)
$tp = [regex]::Replace($tp, '(?m)^PasteToWorkWindow\(', 'RealPasteToWorkWindow(')
[IO.File]::WriteAllText($outP, $tp, $enc)
# 0.1.0 고침 검증 press-2: HUD 누름·끌기·뗌 메시지 함수를 창 없이 흉내 (0.6.0: 작은 설정 창 저절로 닫힘은 뺌) -> t4m_blocks.ahk (t4 10-3절)
#  - 이 블록 파일에서만 창·마우스·타이머 함수를 가짜로 바꿈 (DllCall·GetKeyState·WinGetPos·WinMove·PostMessage·SetTimer·OnMessage -> Fake…)
#    · 따로 떼는 까닭: t4_blocks의 다른 함수(HudPosOnScreen의 MonitorFromPoint DllCall·물결 [F9] SetTimer 등)는 진짜로 돌아야 해서
#  - 시험 본문이 가짜에서 부른 순서를 적음 (SetCapture·ReleaseCapture·Move·Post·Timer·OnMsg)
$outM = Join-Path $PSScriptRoot '생성\t4m_blocks.ahk'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names 'OnHudLButtonDown', 'OnHudMouseMove', 'OnHudLButtonUp', 'OnHudCaptureChanged', 'HudPressTick', 'HudPressEnd', 'HudDragDist', 'HudEdgeDrag', 'OnHudSetCursor', 'HudSetClientSize', 'HudVisibleApply', 'SetHudVisible', 'HudUserToggle' -Out $outM   # (0.6.0 F7: HUD 보임 F8·F7 나눔 - 가짜 HUD 창)
if ($LASTEXITCODE -ne 0) { exit 1 }
$tm = [IO.File]::ReadAllText($outM, $enc)
foreach ($f in 'DllCall', 'GetKeyState', 'WinGetPos', 'WinGetClientPos', 'WinMove', 'PostMessage', 'SetTimer', 'OnMessage', 'WinSetTransparent') {
    $tm = [regex]::Replace($tm, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
[IO.File]::WriteAllText($outM, $tm, $enc)
"블록 -> $out"

# [4단계 시험 블록 만들기] 실제 v7 파일에서 설정·상태 파일·팝업 도우미·F4 멈춤 블록을 떼어 t4_blocks.ahk로 (-Fake: 키·클립보드·툴팁 가짜)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't4_blocks.ahk'
$names = 'WaitUntil', 'WaitMs', 'OptGet', 'SafeGetFileStamp', 'ReadTextAuto', 'ExtractSettingsSection', 'class:ConfigFile',
         'SaveSessionState', 'NoteWriteFail', 'LoadSessionState', 'SavedBrowserHwnd',
         'ParseSymptomList', 'ApplySymptomList', 'ParseSendMessage', 'ApplySendMessage', 'SettingsCodeTrace',
         'ParseHistoryTemplates', 'ApplyHistoryTemplates', 'OptionSpecs', 'ParseOptions', 'OptionValue', 'OptionLineKey',
         'StrayOptionLinesNote', 'ApplyOptions', 'LoadOptions', 'ApplyTemplateVars', 'GetTemplate', 'ToIndex', 'GetProductInfo',
         'ProductCellLooksWrong', 'SymptomMenuInfoRows', 'FitOneLine', 'SelectSymptom', 'SymptomMenuCancel',
         'StopWorkPaste', 'WaitWorkFocus', 'ChromeEditFocused', 'NotepadBodyFocused', 'WaitSelectKeysUp',
         'ResetSessionVariables', 'VarPick', 'ShowHistoryMenu', 'BindAction',   # 7.3.0 생년월일 변수 (변수삭제·VarPick birth / 7.6.0: '생년월일' 줄은 물결 키 메뉴, F4 팝업은 이력셋만)
         'HudRows', 'HudVal', 'OneLineText', 'HudAnyVal', 'HudPhone', 'HudPartsRow', 'HudNamesDiffer', 'HudPartsForDraw', 'HudPiecesFit', 'HudNoFitLogText',   # 0.0.1 색 조각 (순수 함수) / 7.6.0 HUD 3줄 글 (화면 없이 - HudLayout·HudTextH·HudSetClientSize는 창이 있어야 해 빼고 문법 검사만) / H3 값 있음·H6 전화번호 모양
         'ShowTildeMenu', 'TildeMenuItems', 'TildeMenuRows', 'SessionVarText', 'SessionVarLabel',   # 7.6.0 물결 키 메뉴
         'class:KeyQ', 'KeyQueueText', 'KeyQueueHeld', 'KeyQueueHeldTick',   # 7.7.0 선입력: HudRows '선입력' 줄·WaitSelectKeysUp이 봄 (선입력 자체 시험은 t10_keyq) / 0.0.1 WaitSelectKeysUp 한도 넘김 'q'
         'HudPosOnScreen',               # 7.7.2 HUD 자리가 화면 안인지 (MonitorFromPoint - 이 PC 모니터로 읽기만)
         'HKLibFixFile'                  # 0.0.1 판 확인 - 다시 붙일 파일 (옛 번호 라이브러리는 낮은 판)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
# 7.6.0 점검 menu1: 실제 PasteToWorkWindow를 RealPasteToWorkWindow로 따로 떼어 t4p_blocks.ahk로 ('VAR' 로그가 작업 시작 뒤인지 - t4 11절)
#  - 따로 떼는 까닭: -Fake가 클립보드를 쓰는 블록이 있으면 모든 함수 머리에 'global FakeClipboard'를 넣음 -> 이 블록 파일에만
#  - t4_cfg의 가짜 PasteToWorkWindow(VarPick 시험)와 이름이 겹치지 않게 정의 줄만 바꿈
$outP = Join-Path $PSScriptRoot 't4p_blocks.ahk'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names 'PasteToWorkWindow' -Out $outP -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$tp = [IO.File]::ReadAllText($outP, $enc)
$tp = [regex]::Replace($tp, '(?m)^PasteToWorkWindow\(', 'RealPasteToWorkWindow(')
[IO.File]::WriteAllText($outP, $tp, $enc)
"블록 -> $out"

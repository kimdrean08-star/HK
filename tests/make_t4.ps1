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
         'ResetSessionVariables', 'VarPick', 'ShowHistoryMenu', 'BindAction'   # 7.3.0 생년월일 변수 (변수삭제·F4 팝업 '생년월일' 줄·VarPick birth)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

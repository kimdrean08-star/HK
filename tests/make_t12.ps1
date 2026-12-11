# [0.6.0 시험 블록 만들기] 통합 설정 창의 저장 형식·저장 계획·검사·옛 상태 파일 옮기기 블록을 원본(0.8.0부터 한 파일)에서 떼어 tests\생성\t12_blocks.ahk로 (창을 만드는 함수는 빼고 - 창 없이 흉내)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t12_blocks.ahk'
$names = 'IniTextEncode', 'IniTextDecode', 'IniFieldsPack', 'IniFieldsUnpack', 'class:ConfigFile', 'ToIndex', 'FitOneLine',
         'OptionSpecs', 'ParseOptions', 'OptionValue',
         'SettingsSrc', 'SettingsCurrent', 'SettingsSecInfo', 'SettingsSaved', 'SettingsIniKey', 'SettingsIniSection', 'SettingsDecText', 'SettingsOptAdv', 'SettingsOptionText', 'SettingsDefault',
         'ProductRowsParse', 'SymptomRowsParse', 'HistoryRowsParse', 'SendTextParse', 'SettingsMoveOldIni',
         'SettingsPlan', 'SettingsRowsPairs', 'SettingsSendNorm', 'OptSameAsDef', 'OptOutText', 'SettingsWrite', 'SettingsOpDone', 'SettingsHas',
         'SettingsCheck', 'SettingsOptTab', 'SettingsOptName', 'SettingsKeySpec', 'SettingsKeyShow', 'SettingsKeyCollect', 'SettingsKeyModTexts', 'SettingsKeyBaseTexts', 'SettingsKeyPopSet', 'SettingsSetOpt', 'RecallPasteText',   # (0.10.0 단축키 탭)
         'SettingsWinPos', 'SettingsSig', 'SettingsTabName', 'HudSnapPct', 'class:SetWin',
         'SettingsLvKey', 'SettingsCountText', 'SettingsRowBlank', 'SettingsErrLine', 'SettingsSlideRange', 'SettingsSlideTail', 'class:UiCol',   # 0.6.0 UI/UX S2·S4·S1 순수 함수 · 0.24.0 슬라이더 숫자 칸 범위·꼬리
         'PopupMonPick', 'PopupMonLabel', 'PopupMonItems', 'PopupMonList', 'SettingsMonShow', 'SettingsMonName',   # 0.24.0 선택 팝업 모니터
         'SoundMediaFiles', 'SoundListMerge', 'SettingsSoundShow', 'SettingsSoundName', 'SettingsSoundTry', 'SettingsCollect'   # 0.13.0 통화 끝 알림 소리 목록 (동작 탭 - SettingsBuild가 부름) · 칸 값 모으기
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (Tip·멈춤 도우미·옵션이 KeyText 등을 부름)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out
if ($LASTEXITCODE -ne 0) { exit 1 }
# 0.6.0 확인 점검 z60-f2: 창이 있어야 하는 설정 창 갈래(다시 등록·확인창·닫기·표 선택·시작 등록 안내·HUD 끌어 놓음)를 실제 블록으로 -> t12m_blocks.ahk
#  - 이 블록 파일에서만 창·타이머·확인창 함수를 가짜로 바꿈 (WinActive·WinGetPos·WinMove·SetTimer·MsgBox·WinExist·WinActivate·WinSetTransparent -> Fake…, 시험 본문이 정의)
$outM = Join-Path $PSScriptRoot '생성\t12m_blocks.ahk'
#  - 0.6.0 UI/UX S2·S4·S12·S1: 표 Lv 함수 여섯 곳(번호 열 +1)·지우기 묻기·이력셋 새 항목·검사 오류 칸으로 (가짜 표 FakeLv2·가짜 칸 - SendMessage도 가짜)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names 'SettingsRegStart', 'SettingsRegTick', 'SettingsRegKindName', 'SettingsMsg', 'SettingsClose', 'SettingsLvSelect', 'SettingsLvShow', 'RegGuideTick', 'OnHudExitSizeMove',
    'SettingsLvFill', 'SettingsLvChange', 'SettingsLvAdd', 'SettingsLvDel', 'SettingsLvMove', 'SettingsLvRows', 'SettingsLvRenum', 'SettingsFocusEdit', 'SettingsGoErr', 'SettingsStageGray',
    'SettingsHistFill', 'SettingsHistShow', 'SettingsHistAdd', 'SettingsHistDel', 'SettingsSendShow', 'SettingsTabDefault', 'SettingsNote', 'SettingsNoteEnd', 'SettingsLineSet', 'SettingsWinFront',
    'SettingsBuild', 'SettingsListBuild', 'SettingsTabChanged', 'SettingsAlphaSlide', 'SettingsFontSlide', 'SettingsPctSlide', 'SettingsPopupSlide', 'SettingsSlideNumShow', 'SettingsSlideNumEdit', 'SettingsSlideNumLeave', 'SettingsSlideFire', 'SettingsAdvToggle',
    'SettingsHistSelect', 'SettingsHistEdit', 'SettingsHistMove', 'SettingsSendSelect', 'SettingsSendEdit', 'SettingsSave', 'SettingsApply', 'SettingsCancelEvt', 'SettingsCancel',
    'ChromeRoleCands', 'WinRolePick', 'WinRoleHwnd', 'WinAutoRegister', 'WinRoleSet', 'WinRoleName', 'WinRoleWhy', 'WinRoleFail', 'WinAutoRegisterMissing', 'WinRegNow', 'CsmsRegHwnd', 'GetTargetChromeHwnd', 'GetSoftphoneChromeHwnd', 'RegisterLockedWindow', 'WinExeTail', 'SettingsRegShow', 'SettingsRegText' -Out $outM   # 0.9.0 창 자동 등록 (t12 15절 - 창 목록 ChromeWinList는 시험 본문 가짜) / (0.6.0 설정 창 배치 시험: 가짜 창 FakeGuiG로 실제 SettingsBuild - 이벤트 함수는 이름만 있으면 됨)
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$tm = [IO.File]::ReadAllText($outM, $enc)
foreach ($f in 'WinActive', 'WinGetPos', 'WinMove', 'SetTimer', 'MsgBox', 'WinExist', 'WinActivate', 'WinSetTransparent', 'SendMessage') {
    $tm = [regex]::Replace($tm, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
[IO.File]::WriteAllText($outM, $tm, $enc)
"블록 -> $out"

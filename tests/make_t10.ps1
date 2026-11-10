# [7.7.0 선입력 시험 블록 만들기] 실제 실행 파일에서 선입력 블록([파트 0-1])·EndMacro·HudRows·팝업 키 처리(PopupManager.HandleKey)를 떼어 t10_blocks.ahk로
#  - -Fake: 툴팁·안내창 가짜 / 그 위에 GetKeyState·KeyWait·SetTimer를 가짜 이름으로 바꿈
#    (실제 키 상태·타이머 없이 - 시험 본문이 키 누름·뗌을 흉내 내고 꺼내기 타이머 KeyQueueTick을 직접 부름)
#  - PopupManager는 Show를 빼고 떼어 옴 (창을 만들지 않음 - 시험 본문 OpenPopup이 ActiveId·KeyMap을 직접 넣음)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t10_blocks.ahk'
$names = 'class:KeyQ', 'KeyQueueCapturing', 'FKeyDown', 'KeyDispatch', 'KeyQueueStar', 'KeyQueueUp', 'KeyQueueDup', 'KeyQueueErrHoldEnd', 'KeyGlobalAction', 'KeyQueueTake', 'KeyQueueHeld', 'KeyQueueHeldTick', 'KeyQueueText',
         'KeyQueueCancel', 'KeyQueueOnEnd', 'KeyQueueExpect', 'KeyQueueFlowPopup', 'KeyQueuePopupName', 'KeyQueueTick', 'KeyQueueNext',
         'class:KeyQTip', 'KeyQTipWant', 'KeyQTipUpdate', 'KeyQTipShow', 'KeyQTipHide', 'KeyQTipBroken', 'KeyQTipFollow', 'KeyQTipAt', 'KeyQTipPos',   # 0.11.0 마우스 옆 선입력 표시 (창·커서·옮기기 KeyQTipDraw·KeyQTipCursor·KeyQTipMoveTo·작업 영역은 시험 본문 가짜 / SetTimer는 아래 가짜)
         'EndMacro', 'LogRunEnd', 'FmtMs', 'WaitSelectKeysUp', 'PopupFKey', 'class:TipBg', 'TipBgShow', 'TipBgEndRun', 'TipShowNow', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest', 'class:HudStat',   # 0.6.0 상태 줄 · F7 / 0.6.0 UI/UX T1 바탕 안내 (EndMacro가 부름)
         'HudRows', 'HudEmptyGray', 'HudVal', 'HudAnyVal', 'HudPhone', 'OneLineText', 'HudCellsJoin', 'HudNamesDiffer', 'HudPhonesDiffer', 'HudPhoneShow', 'HudNamesSame', 'HudBirthView', 'class:UiCol',   # (0.6.0 H1 '이전' 색 이름)   # 0.0.1 HudRows 색 조각 (0.2.2 같음)
         'ShiftFKeyDown', 'ShiftFKeyBlockWhy',   # 0.2.0 Shift+F1·Shift+F2 받는 때·버리는 때
         'KeyHeldQ', 'KeyHeldQIdle',   # 0.0.1 점검 key-1 고른 키 'q' 판정 (#HotIf KeyHeldQIdle())
         'StopKeyDown', 'StopPopupKeyDown', 'PauseKeyDown', 'PauseTipText', 'ReloadKeyDown', 'ReloadKeyUp', 'ReloadPopupKeyDown', 'HudKeyIdle', 'HudUserToggle',   # 0.10.0 예전 고정 단축키 몸통 (단축키 표 키 글자를 받음)
         'KeyCondFn', 'KeyCondPopup', 'KeyCondCap', 'KeyCondPendUp', 'KeyCondNoSetWin', 'KeyCondRecall', 'KeyRecallHeld', 'RecallPopKey', 'KeyCb', 'OptionSpecs', 'OptionValue', 'KeysApply', 'KeyFixedPopup', 'KeyFixedPend', 'KeyHeldByOther', 'class:ConfigNotice',   # 0.10.0 등록 조건·콜백 (Hotkey 등록 KeysApply는 넣지 않음 - 시험이 진짜 단축키를 잡지 않게)
         'VarPick', 'WaitSelectKeysUpAbsorb', 'CanStartMacro',   # 0.0.1 다시 점검 key-3: 물결 [F8] 변수삭제를 실제 길로 (변수 지우기·붙여넣기·작업 시작은 시험 본문 가짜)
         'PopupManager.ActiveId', 'PopupManager.ActiveGui', 'PopupManager.KeyMap', 'PopupManager.OnCancel', 'PopupManager.HeldKeys',
         'PopupManager.BusyCount', 'PopupManager.ActionKey', 'PopupManager.Recall', 'PopupManager.IsOpen', 'PopupManager.Busy', 'PopupManager.IsActive',
         'PopupManager.Close', 'PopupManager.HandleKey', 'PopupManager.Cancel'
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
# 0.1.0 고침 검증 set-1: Esc 두 곳의 몸통을 시험 이름으로 (EscGlobalHK = 전역 비상 중지 키 / EscPopupHK = 팝업이 열렸을 때)
#  - 0.10.0 (단축키 표): 예전 고정 '~*Esc:: {'·'Esc:: {' 몸통이 함수 StopKeyDown(k)·StopPopupKeyDown(k)가 됨 -> 기본 키 'Esc'로 부르는 감싸기만 붙임
$t += "`nEscGlobalHK() => StopKeyDown(`"Esc`")`nEscPopupHK() => StopPopupKeyDown(`"Esc`")`n"
#  - 0.10.0 점검 set-4: KeysApply의 Hotkey·HotIf도 가짜 (FakeHotkey·FakeHotIf - 시험 본문이 부른 차례를 적음, 진짜 단축키를 잡지 않게 / 진짜 Hotkey 확인은 시험 본문이 'Off'로)
foreach ($f in 'GetKeyState', 'KeyWait', 'SetTimer', 'Hotkey', 'HotIf') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
# (0.6.0 전반 점검 E1: extract_blocks가 'Cls.Name'을 그 클래스 범위 안에서만 찾게 되어, StopMacro의 'static busy := …' 줄을 PopupManager.Busy로 잡던 것을 바꿔 끼우던 땜질을 뺌 - 확인만 남김)
if ($t -notmatch '(?m)^    static Busy => ') { "PopupManager.Busy 속성 줄 없음"; exit 1 }
[IO.File]::WriteAllText($out, $t, $enc)
[IO.File]::AppendAllText($out, "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk')), $enc)   # 0.6.0 상태 줄 그리기 가짜
"가짜 바꿈 끝 -> $out"

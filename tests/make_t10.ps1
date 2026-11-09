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
         'EndMacro', 'LogRunEnd', 'FmtMs', 'WaitSelectKeysUp', 'PopupFKey', 'class:TipBg', 'TipBgShow', 'TipBgEndRun', 'TipShowNow', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest', 'class:HudStat', 'HudF7Idle',   # 0.6.0 상태 줄 · F7 / 0.6.0 UI/UX T1 바탕 안내 (EndMacro가 부름)
         'HudRows', 'HudEmptyGray', 'HudVal', 'HudAnyVal', 'HudPhone', 'OneLineText', 'HudCellsJoin', 'HudNamesDiffer', 'HudNamesSame', 'HudBirthView', 'class:UiCol',   # (0.6.0 H1 '이전' 색 이름)   # 0.0.1 HudRows 색 조각 (0.2.2 같음)
         'ShiftFKeyDown', 'ShiftFKeyBlockWhy',   # 0.2.0 Shift+F1·Shift+F2 받는 때·버리는 때
         'KeyHeldQ', 'KeyHeldQIdle',   # 0.0.1 점검 key-1 고른 키 'q' 판정 (#HotIf KeyHeldQIdle())
         'VarPick', 'WaitSelectKeysUpAbsorb', 'CanStartMacro',   # 0.0.1 다시 점검 key-3: 물결 [F8] 변수삭제를 실제 길로 (변수 지우기·붙여넣기·작업 시작은 시험 본문 가짜)
         'PopupManager.ActiveId', 'PopupManager.ActiveGui', 'PopupManager.KeyMap', 'PopupManager.OnCancel', 'PopupManager.HeldKeys',
         'PopupManager.BusyCount', 'PopupManager.ActionKey', 'PopupManager.IsOpen', 'PopupManager.Busy', 'PopupManager.IsActive',
         'PopupManager.Close', 'PopupManager.HandleKey', 'PopupManager.Cancel'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
# 0.1.0 고침 검증 set-1: Esc 단축키 두 곳의 몸통을 함수로 떼어 붙임 (전역 '~*Esc:: {' -> EscGlobalHK / 팝업 'Esc:: {' -> EscPopupHK - 실제로 돌려 봄)
#  - 줄 맨 앞 단축키 줄부터 다음 줄 맨 앞 '}'까지 / 원본에 없으면 실패 (단축키 줄을 바꾸면 여기서 걸림)
$srcText = [IO.File]::ReadAllText($src, $enc).Replace("`r`n", "`n")
foreach ($hk in @(@('~*Esc:: {', 'EscGlobalHK() {'), @('Esc:: {', 'EscPopupHK() {'))) {
    $m = [regex]::Match($srcText, '(?ms)^' + [regex]::Escape($hk[0]) + '\n(.*?)\n\}')
    if (-not $m.Success) { "원본에 '$($hk[0])' 단축키 없음"; exit 1 }
    $t += "`n" + $hk[1] + "`n" + $m.Groups[1].Value + "`n}`n"
}
foreach ($f in 'GetKeyState', 'KeyWait', 'SetTimer') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
# (0.6.0 전반 점검 E1: extract_blocks가 'Cls.Name'을 그 클래스 범위 안에서만 찾게 되어, StopMacro의 'static busy := …' 줄을 PopupManager.Busy로 잡던 것을 바꿔 끼우던 땜질을 뺌 - 확인만 남김)
if ($t -notmatch '(?m)^    static Busy => ') { "PopupManager.Busy 속성 줄 없음"; exit 1 }
[IO.File]::WriteAllText($out, $t, $enc)
[IO.File]::AppendAllText($out, "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk')), $enc)   # 0.6.0 상태 줄 그리기 가짜
"가짜 바꿈 끝 -> $out"

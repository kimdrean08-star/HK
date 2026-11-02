# [7.7.0 선입력 시험 블록 만들기] 실제 실행 파일에서 선입력 블록([파트 0-1])·EndMacro·HudRows·팝업 키 처리(PopupManager.HandleKey)를 떼어 t10_blocks.ahk로
#  - -Fake: 툴팁·안내창 가짜 / 그 위에 GetKeyState·KeyWait·SetTimer를 가짜 이름으로 바꿈
#    (실제 키 상태·타이머 없이 - 시험 본문이 키 누름·뗌을 흉내 내고 꺼내기 타이머 KeyQueueTick을 직접 부름)
#  - PopupManager는 Show를 빼고 떼어 옴 (창을 만들지 않음 - 시험 본문 OpenPopup이 ActiveId·KeyMap을 직접 넣음)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'
$out = Join-Path $PSScriptRoot 't10_blocks.ahk'
$names = 'class:KeyQ', 'KeyQueueCapturing', 'FKeyDown', 'KeyDispatch', 'KeyQueueStar', 'KeyQueueUp', 'KeyQueueDup', 'KeyQueueErrHoldEnd', 'KeyGlobalAction', 'KeyQueueTake', 'KeyQueueHeld', 'KeyQueueHeldTick', 'KeyQueueText',
         'KeyQueueCancel', 'KeyQueueOnEnd', 'KeyQueueExpect', 'KeyQueueFlowPopup', 'KeyQueuePopupName', 'KeyQueueTick', 'KeyQueueNext',
         'EndMacro', 'LogRunEnd', 'FmtMs', 'WaitSelectKeysUp', 'PopupFKey',
         'HudRows', 'HudVal', 'HudAnyVal', 'HudPhone', 'OneLineText', 'HudPartsRow', 'HudNamesDiffer',   # 0.0.1 HudRows 색 조각
         'KeyHeldQ', 'KeyHeldQIdle',   # 0.0.1 점검 key-1 고른 키 'q' 판정 (#HotIf KeyHeldQIdle())
         'VarPick', 'WaitSelectKeysUpAbsorb', 'CanStartMacro',   # 0.0.1 다시 점검 key-3: 물결 [F8] 변수삭제를 실제 길로 (변수 지우기·붙여넣기·작업 시작은 시험 본문 가짜)
         'PopupManager.ActiveId', 'PopupManager.ActiveGui', 'PopupManager.KeyMap', 'PopupManager.OnCancel', 'PopupManager.HeldKeys',
         'PopupManager.BusyCount', 'PopupManager.ActionKey', 'PopupManager.IsOpen', 'PopupManager.Busy', 'PopupManager.IsActive',
         'PopupManager.Close', 'PopupManager.HandleKey', 'PopupManager.Cancel'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
foreach ($f in 'GetKeyState', 'KeyWait', 'SetTimer') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
# 'PopupManager.Busy'는 extract_blocks가 대소문자를 가리지 않아 먼저 나오는 StopMacro의 'static busy := false, …' 줄을 잡음 -> 실제 속성 줄로 바꿈
$busyLine = (Get-Content $src -Encoding UTF8 | Where-Object { $_ -cmatch '^    static Busy => ' } | Select-Object -First 1)
if (-not $busyLine) { "원본에 'static Busy =>' 줄 없음"; exit 1 }
$t = [regex]::Replace($t, '(?m)^    static busy := false, busyTick := -1$', $busyLine.Replace('$', '$$'))
if ($t -notmatch '(?m)^    static Busy => ') { "Busy 속성 줄 바꾸기 실패"; exit 1 }
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

#NoTrayIcon
#Warn All, Off
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
#Requires AutoHotkey v2.0
; [7.7.0 조작키 선입력 흉내 실행] make_t10.ps1이 실제 실행 파일에서 뗀 블록(t10_blocks.ahk)으로 담기·꺼내기·취소·마우스 옆 선입력 표시를 돌려 봄
;  - 0.11.0: 예전 HUD '선입력' 줄 대신 마우스 옆 표시 (KeyQTip - 창·커서·옮기기는 아래 가짜, 숨은 창으로 돌리는 시험은 t13 8절)
;  - 창·키·타이머 없음: 키 상태(FakeGetKeyState)·타이머(FakeSetTimer)는 가짜 / 꺼내기 타이머는 시험 본문이 KeyQueueTick()을 직접 부름
;  - 팝업은 실제 PopupManager.HandleKey·Close·Cancel (Show 대신 OpenPopup이 ActiveId·KeyMap을 직접 넣음 - 창을 만들지 않음)
;  - 작업은 가짜 (BeginTask -> 실제 EndMacro) / F1~F4 작업 함수는 부른 것만 적음 (GlobalHooks로 팝업을 띄우는 흉내)
#Include 생성\t10_blocks.ahk

; ---------- 가짜 함수·전역 ----------
global IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStep := "", BgStopNote := "", MacroStartTick := 0
global RecommendWatchActive := false, F2RecMenuPending := false, RecommendWaitSec := 20
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := false
global CurrentCsmsName := "", CurrentCsmsKind := "", CurrentContractNo := "", CurrentProductGroup := "", CurrentCsmsAddr := "", CurrentCsmsPhone := "", CurrentBirthDate := "", CurrentContractEnd := ""   ; (0.0.1 계약자 전화번호 / 0.4.0 HUD CSMS 줄 생년월일 -> 0.10.0 계약종료일)
global LogLines := [], TipLines := [], HudN := 0, Calls := [], Timers := [], KeysDown := Map(), KeyWaits := []
global LogHook := 0, GlobalHooks := Map()
global PressAt := 0   ; 7.7.1 같은 키 짧게 두 번 시험: 다음 누름의 '누른 때' (0이면 A_TickCount)
KeyPressTick() => (PressAt ? PressAt : A_TickCount)   ; (실제는 GetMessageTime - 시험은 값을 정해 넣음)

Log(msg, rawTail := "") {
    global LogLines, LogHook
    LogLines.Push(msg)
    if IsObject(LogHook) {   ; '넣기 직전 창이 바뀜' 시험: 로그를 쓰는 사이 다른 스레드가 끼어든 흉내 (한 번만)
        h := LogHook, LogHook := 0
        h.Call(msg)
    }
}
global HudInPrev := false   ; 0.6.0 UI/UX H1 (HudRows가 봄)
Tip(msg, ms := 2000, bg := "", mem := true) {   ; (0.6.0 T1: 셋째 인자 바탕 종류 - 가짜는 받기만)
    global TipLines
    TipLines.Push(msg)
}
LogRelease() => 0
UpdateHud() {   ; 실제 UpdateHud 대신: 부른 수만 (0.11.0: 선입력은 UpdateHud를 부르지 않음 - 마우스 옆 표시 KeyQTipUpdate, 아래 가짜)
    global HudN
    HudN++
}
; 0.11.0 마우스 옆 선입력 표시 (실제 KeyQTipUpdate·Show·Hide·Follow·At·Pos + 창·커서·옮기기·작업 영역 가짜 - 창 없음)
global HudPaused := false, HudOff := false   ; HUD 숨김 (F8 일시정지·F7 끔 - KeyQTipUpdate가 봄)
global QTipDraws := [], QTipMoves := [], QTipFail := false, QTipCur := { ok: true, x: 500, y: 400 }
KeyQTipDraw(text) {   ; 그리기 가짜: 실제처럼 커서를 읽고 그린 글만 적음 (QTipFail 참 = 그리다 오류)
    global QTipDraws, QTipFail
    if (QTipFail)
        throw Error("시험 오류")
    KeyQTipCursor()
    QTipDraws.Push(text)
}
KeyQTipCursor() {     ; 커서 읽기 가짜 (QTipCur.ok 거짓 = 못 읽음 - 보안 화면 등)
    global QTipCur
    if (!QTipCur.ok)
        return false
    KeyQTip.mx := QTipCur.x, KeyQTip.my := QTipCur.y
    return true
}
KeyQTipMoveTo(p) {    ; 옮기기 가짜: 자리만 적음
    global QTipMoves
    QTipMoves.Push(p[1] "," p[2])
}
HudMonitorWorkArea(x, y) => [0, 0, 1920, 1040]   ; 작업 영역 가짜 (1920x1080 - 작업 표시줄 40)
global QTipNear := false
KeyQTipNearTip() => QTipNear   ; 점검 qt-1 '툴팁 길인지' 가짜 (실제는 !HudStatusOn() - 참이면 커서 위로)
QTipNow() => (KeyQTip.shown != "") ? KeyQTip.shown : "-"   ; 지금 보이는 선입력 표시 글 (숨음 '-')
TimerLast(name) {     ; 그 함수의 마지막 타이머 기록 ('KeyQTipFollow:50' 꼴 - 다른 타이머가 뒤에 와도)
    global Timers
    Loop Timers.Length
        if (InStr(Timers[Timers.Length - A_Index + 1], name ":") == 1)
            return Timers[Timers.Length - A_Index + 1]
    return ""
}
FakeGetKeyState(k, mode := "") => (KeysDown.Has(k) && KeysDown[k])
FakeKeyWait(k, opt := "") {   ; (반환: KeyWaitRet - 1 = 뗌 / 0 = 한도 넘김 - 0.0.1 점검)
    global KeyWaits, KeyWaitRet
    KeyWaits.Push(k)
    return KeyWaitRet
}
global KeyWaitRet := 1
FakeSetTimer(fn, period := "", prio := 0) {
    global Timers
    Timers.Push((IsObject(fn) && HasProp(fn, "Name") ? fn.Name : "?") ":" period)
}
Act(s) {
    global Calls, GlobalHooks
    Calls.Push(s)
    if GlobalHooks.Has(s)
        GlobalHooks[s].Call()
}
ProcessFirstChromeData() => Act("F1 작업")
ProcessStep3_Salesforce(mode := "") => Act((mode == "multi") ? "Shift+F2 작업" : "F2 작업")   ; (0.2.0: Shift+F2는 mode "multi")
ShiftF1Read() => Act("Shift+F1 읽기")   ; 0.2.0 Shift+F1 (실제는 t5)
ProcessStep4_SendMessage() => Act("F3 작업")
ShowHistoryMenu(recall := false) => Act(recall ? "Shift+F4 재통화" : "F4 이력셋")   ; (0.10.0 Shift+F4 재통화 이력셋)
; 0.6.0 (사용자 2026-11-06 Q5): 통합 설정 창이 앞이면 F키 입구(KeyGlobalAction·ShiftFKeyDown)가 작업하지 않고 툴팁만 - 가짜는 부른 수만 셈 (창 없음)
;  - SetFront(설정 창이 앞인 척)이면 Act("설정 창 앞 - 막음:키")를 남기고 true -> 작업이 불리지 않는지 Calls로 확인
global SetCloseCalls := 0, SetFront := false
SettingsKeyBlocked(name) {
    global SetCloseCalls, SetFront
    SetCloseCalls += 1
    if (SetFront) {
        Act("설정 창 앞 - 막음:" name)
        return true
    }
    return false
}
; 고침 검증 set-1: Esc 두 곳의 실제 몸통(make_t10이 '~*Esc:: {'·'Esc:: {'를 EscGlobalHK·EscPopupHK 함수로 뗌)이 부르는 것 - 창·새로고침 없음
global IsWaitingCall := false, StaleRecheck := { active: false }, RegGuide := { active: false }
SettingsWinFront() => SetFront
SettingsCancel() {
    global SetFront
    SetFront := false
    Act("설정 창 취소(Esc)")
}
EmergencyStopMacro(cause := "") => Act("비상 중지:" cause)
CallWaitEsc(now) => Act("콜대기 Esc")
StopStalePhoneRecheck() => Act("재확인 취소")
StopRegGuide(msg := "") => Act("창 등록 안내 끔")

; 팝업 열기 흉내 (실제 Show 대신 - 창 없음): keys = Map(키, 동작 함수)
OpenPopup(id, keys := 0, recall := false) {   ; (셋째 점검 sf-1: recall = Shift+F4 재통화 팝업 - PopupManager.Recall)
    PopupManager.ActiveId := id, PopupManager.ActiveGui := "가짜창"
    PopupManager.KeyMap := IsObject(keys) ? keys : Map(), PopupManager.HeldKeys := Map(), PopupManager.OnCancel := "", PopupManager.Recall := recall
}
Pick(name, k) => (*) => Act(name ":" k)          ; 팝업 줄 동작: 고른 것만 적음
; 0.0.1 다시 점검 key-3: 실제 VarPick·WaitSelectKeysUpAbsorb 블록이 부르는 것 (변수 지우기·붙여넣기·작업 시작은 가짜 - 창·클립보드 없음)
BeginMacro(name, keep := false) => BeginTask(name)
ResetSessionVariables() => Act("변수삭제")
PasteToWorkWindow(text, what := "", item := "") => Act("붙여넣기:" item)
SessionVarText(which) => ""
SessionVarLabel(which) => which
BeginTask(name) {                                ; 작업 시작 흉내 (실제 BeginMacro 대신)
    global IsMacroRunning, MacroName, MacroStartTick
    IsMacroRunning := true, MacroName := name, MacroStartTick := A_TickCount
}
RunTask(name, result) {                          ; 작업 시작 -> 실제 EndMacro(result)
    BeginTask(name)
    EndMacro(result)
}
Press(k) {                                       ; 키 누름 + 뗌 (뗀 뒤 30ms 틱까지)
    global KeysDown
    KeysDown[k] := true
    RegExMatch(k, "^F[1-5]$") ? FKeyDown(k) : KeyQueueTake(k)
    KeysDown[k] := false
    KeyQueueHeldTick()
}
Reset() {
    global
    KeyQ.list := [], KeyQ.held := Map(), KeyQ.expect := "", KeyQ.endTick := 0, KeyQ.starting := 0, KeyQ.errHold := false, KeyQ.dupMs := 0   ; (같은 키 짧게 두 번은 18절에서만 켬)
    PopupManager.Close(), PopupManager.BusyCount := 0, PopupManager.ActionKey := ""
    IsMacroRunning := false, IsConfirming := false, MacroName := "", RecommendWatchActive := false, F2RecMenuPending := false
    LogLines := [], TipLines := [], HudN := 0, Calls := [], Timers := [], KeysDown := Map(), KeyWaits := []
    LogHook := 0, GlobalHooks := Map()
    KeyQTip.shown := "", KeyQTip.broken := false, KeyQTip.mx := "", KeyQTip.my := "", HudPaused := false, HudOff := false   ; 0.11.0 선입력 표시
    QTipDraws := [], QTipMoves := [], QTipFail := false, QTipCur := { ok: true, x: 500, y: 400 }, QTipNear := false
    KeysSet(KeysDefaultBind())   ; 0.10.0 단축키 표를 기본값으로 (20절이 바꿈)
}
LastLog() => LogLines.Length ? LogLines[LogLines.Length] : ""
KeyLogs() {                                      ; 'KEY' 줄만 ' / '로 이음
    s := ""
    for oneLine in LogLines
        if (SubStr(oneLine, 1, 3) == "KEY")
            s .= (s != "" ? " / " : "") oneLine
    return s
}
CallsText() {
    s := ""
    for c in Calls
        s .= (A_Index > 1 ? " | " : "") c
    return s
}

global Fails := 0, Passes := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, got, want) {
    global Fails, Passes
    ok := (String(got) == String(want))
    ok ? Passes++ : Fails++
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}

; ---------- 1) 담기 ----------
Out("1) 담기 - 작업 중 누름 / 자동 반복은 한 번 / 뗀 뒤 새로 누름 / 선입력 표시 (0.11.0 - HUD 줄은 3개 그대로)")
Reset()
KeysDown["F2"] := true
FKeyDown("F2")
Check("작업 밖·줄 빔 F2 -> 지금처럼 F2 작업", CallsText(), "F2 작업")
Check("  뗄 때까지 'd'로 기억", KeyQ.held.Has("F2") ? KeyQ.held["F2"] : "", "d")
BeginTask("F2 상담입력 1부")
FKeyDown("F2")
Check("작업 중 F2 자동 반복(안 뗌) -> 버림 (담지 않음·작업도 안 부름)", KeyQ.list.Length "|" Calls.Length, "0|1")
KeysDown["F2"] := false, KeyQueueHeldTick()
Check("뗀 뒤 키 감시 틱 -> 기억 지움·감시 끔", KeyQ.held.Has("F2") "|" Timers[Timers.Length], "0|KeyQueueHeldTick:0")
KeysDown["F1"] := true
FKeyDown("F1")
Check("작업 중 F1 -> 담음", KeyQueueText(), "F1")
Check("  로그 'KEY  담음' (키 이름만)", LastLog(), "KEY  담음 F1 (줄: F1)")
Check("  0.11.0 마우스 옆 선입력 표시 생김 (예전 HUD '선입력' 줄) · 따라다니기 타이머 켬 50ms", QTipNow() "|" TimerLast("KeyQTipFollow"), "⏳ 선입력  F1|KeyQTipFollow:50")
Check("  꺼내기 타이머 켬 (50ms)", Timers[Timers.Length], "KeyQueueTick:50")
FKeyDown("F1")
Check("F1 자동 반복 -> 한 번으로 셈", KeyQueueText(), "F1")
KeysDown["F1"] := false, KeyQueueHeldTick()
Press("F1"), Press("F9"), Press("F4")
Check("뗀 뒤 새로 누른 F1·작업 중 F9(예전엔 버림)·F4 -> 누른 순서대로", KeyQueueText(), "F1 → F1 → F9 → F4")
r := HudRows()
Check("0.11.0 HudRows는 남은 키가 있어도 3줄 (선입력 줄 없음 - HUD 높이 그대로) · 표시 글 'F1 → F1 → F9 → F4' · 담을 때마다 다시 그림 (4번)", r.Length "|" QTipNow() "|" QTipDraws.Length "|" HudN, "3|⏳ 선입력  F1 → F1 → F9 → F4|4|0")
KeyQueueCancel("시험")
Check("취소 -> 선입력 표시 숨김 · 따라다니기 타이머 끔", QTipNow() "|" TimerLast("KeyQTipFollow"), "-|KeyQTipFollow:0")
Check("  취소 툴팁·로그 이유와 버린 키", TipLines[TipLines.Length] "|" LastLog(), "❌ 선입력 취소|KEY  선입력 취소 - 시험 (버린 키: F1 → F1 → F9 → F4)")
Check("  꺼내기 타이머 끔", TimerLast("KeyQueueTick"), "KeyQueueTick:0")
Check("남은 키 없을 때 취소 -> 아무것도 안 함 (로그·툴팁 없음)", (n := LogLines.Length, t := TipLines.Length, KeyQueueCancel("없음"), (LogLines.Length - n) "|" (TipLines.Length - t)), "0|0")

; ---------- 2) 담는 때 ----------
Out("2) 담는 때 - Busy 틈·줄이 남았을 때 / 팝업 F6 / 확인창")
Reset()
PopupManager.BusyCount := 1
Check("작업은 끝났지만 팝업에서 고른 작업이 도는 중(Busy) -> 담음", (Press("F3"), KeyQueueText()), "F3")
PopupManager.BusyCount := 0
Check("작업·Busy가 없어도 남은 키가 있으면 담음 (순서 지킴)", (Press("F4"), KeyQueueText() "|" Calls.Length), "F3 → F4|0")
Reset()
OpenPopup("history", Map("F6", Pick("이력셋", "F6")))
KeysDown["F6"] := true
PopupFKey("F6")
KeysDown["F6"] := false, KeyQueueHeldTick()
Check("팝업이 열린 채(작업·줄 없음) F6 -> 지금처럼 팝업 6번", CallsText() "|" KeyQ.list.Length, "이력셋:F6|0")
Reset()
BeginTask("F2 상담입력 2부"), OpenPopup("symptom")
KeysDown["F6"] := true
PopupFKey("F6")
KeysDown["F6"] := false, KeyQueueHeldTick()
Check("작업 중 팝업 F6 -> 담음 (팝업 키로 안 씀)", KeyQueueText() "|" Calls.Length, "F6|0")
Reset()
BeginTask("F2 상담입력 1부")
Press("F1")
IsConfirming := true   ; 계약번호 확인창이 떠 있는 동안
KeysDown["F3"] := true
FKeyDown("F3")
Check("확인창 중 F3 -> 담지 않고 남은 키 취소 + 지금처럼 (작업 함수 - 그쪽이 '다른 작업 진행 중' 안내)", KeyQ.list.Length "|" CallsText(), "0|F3 작업")
KeysDown["F3"] := false, KeyQueueHeldTick()
Check("  취소 로그", InStr(KeyLogs(), "KEY  선입력 취소 - 확인창이 떠 있음 (버린 키: F1)") > 0, 1)
Reset()
BeginTask("F2 상담입력 1부"), Press("F1"), IsConfirming := true
KeyQueueTick()
Check("꺼내기 때 확인창(계약번호 확인창 등) -> 취소", KeyQ.list.Length "|" LastLog(), "0|KEY  선입력 취소 - 확인창이 떠 있음 (버린 키: F1)")

; ---------- 3) 작업 끝 ----------
Out("3) 작업 끝 - 첫 끝만 다음 단계를 정함 (EndMacro 두 번) / 꺼내기는 타이머 / 증상 팝업으로 넣기")
Reset()
BeginTask("F2 상담입력 1부")
Press("F1"), Press("F3")
OpenPopup("symptom", Map("F1", Pick("증상", "F1")))
EndMacro("완료(증상 선택 팝업으로)")
Check("1부 끝 '완료(증상 선택 팝업으로)' -> 다음 단계 'popup'·남은 키 그대로 (EndMacro 안에서 꺼내지 않음)", KeyQ.expect "|" KeyQueueText() "|" Calls.Length, "popup|F1 → F3|0")
EndMacro("중단 - finally 두 번째")
Check("두 번째 EndMacro -> 아무것도 안 함 (취소 없음)", KeyQ.expect "|" KeyQueueText() "|" InStr(KeyLogs(), "취소"), "popup|F1 → F3|0")
PopupManager.HeldKeys := Map("F1", true)   ; 증상 팝업이 뜰 때 F1을 누르고 있었음
KeyQueueTick()
Check("꺼내기 -> 증상 팝업 [F1] (팝업 HeldKeys를 거치지 않음)", CallsText() "|" KeyQueueText(), "증상:F1|F3")
Check("  로그 'KEY  꺼냄 F1 -> 증상 팝업 (남은 키: F3)'", LastLog(), "KEY  꺼냄 F1 -> 증상 팝업 (남은 키: F3)")
Check("  선입력 표시 'F3' (꺼낸 뒤 남은 키)", QTipNow(), "⏳ 선입력  F3")
KeyQueueTick()
Check("팝업이 닫히고 기다릴 창 없음 -> F3 작업으로 · 다 썼으면 표시 숨김", CallsText() "|" KeyQ.list.Length "|" QTipNow(), "증상:F1 | F3 작업|0|-")
KeyQueueTick()
Check("줄이 비면 타이머 스스로 끔", Timers[Timers.Length], "KeyQueueTick:0")

; ---------- 4) 팝업 HandleKey fed ----------
Out("4) PopupManager.HandleKey - 꺼낸 키(fed)만 HeldKeys를 거치지 않음")
Reset()
OpenPopup("history", Map("F2", Pick("이력셋", "F2")))
PopupManager.HeldKeys := Map("F2", true)
Check("직접 누름: 팝업이 뜰 때 누르던 키 -> 무시 (팝업 그대로)", PopupManager.HandleKey("F2") "|" Calls.Length "|" PopupManager.IsOpen, "1|0|1")
Check("꺼낸 키(fed) -> 고름 (팝업 닫힘)", PopupManager.HandleKey("F2", true) "|" CallsText() "|" PopupManager.IsOpen, "1|이력셋:F2|0")

; ---------- 5) 추천 메뉴 기다림 ----------
Out("5) F2 2부 끝 -> 추천 메뉴 기다림 (추천 감시 중엔 꺼내지 않음)")
Reset()
BeginTask("F2 상담입력 2부"), Press("F1"), Press("F4")
RecommendWatchActive := true
EndMacro("완료")
Check("2부 '완료' + 추천 감시 켜짐 -> 'recommend'", KeyQ.expect, "recommend")
KeyQueueTick()
KeyQ.endTick := A_TickCount - 15000
KeyQueueTick()
Check("감시가 도는 동안은 3초가 지나도 기다림 (F1 작업으로 안 넣음)", Calls.Length "|" KeyQueueText(), "0|F1 → F4")
RecommendWatchActive := false
OpenPopup("recommend", Map("F1", Pick("추천", "F1")))
KeyQueueTick()
Check("추천 메뉴가 뜸 -> [F1] 넣음", CallsText() "|" KeyQueueText(), "추천:F1|F4")
Reset()
RecommendWatchActive := true
RunTask("F2 상담입력 2부", "완료")
Check("남은 키가 없어도 다음 단계는 정함", KeyQ.expect, "recommend")
PopupManager.BusyCount := 1, Press("F1"), PopupManager.BusyCount := 0   ; 끝난 뒤 Busy 틈에 누름
KeyQueueTick()
Check("끝난 뒤 Busy 틈에 담긴 키도 추천 메뉴를 기다림 (F1 작업으로 안 넣음)", Calls.Length "|" KeyQueueText(), "0|F1")

; ---------- 6) 추천 안 뜸 ----------
Out("6) 추천 메뉴가 추천대기초 안에 안 뜸 -> 취소 / 정리 뒤 바로 띄울 추천 메뉴(F2RecMenuPending)")
Reset()
BeginTask("F2 상담입력 2부"), Press("F1"), RecommendWatchActive := true
EndMacro("완료")
RecommendWatchActive := false   ; 감시가 한도(추천대기초)에 닿아 끝남
KeyQ.endTick := A_TickCount - 25000
KeyQueueTick()
Check("감시가 끝났는데 메뉴 없음 -> 취소 (툴팁·이유)", KeyQ.list.Length "|" TipLines[TipLines.Length] "|" LastLog(), "0|❌ 선입력 취소|KEY  선입력 취소 - 추천 메뉴가 안 뜸 (추천대기초 20초) (버린 키: F1)")
Check("  선입력 표시 사라짐", QTipNow(), "-")
Reset()
BeginTask("F2 상담입력 2부"), Press("F1"), F2RecMenuPending := true   ; 저장 확인 때 추천 창이 이미 떠 있음 (작업 정리 뒤 메뉴)
EndMacro("완료")
F2RecMenuPending := false   ; (F2AfterRun이 비움)
KeyQueueTick()
Check("추천 창이 이미 떠 있었음 -> 'recommend' 기다림 (3초 안)", KeyQ.expect "|" KeyQueueText() "|" Calls.Length, "recommend|F1|0")
OpenPopup("recommend", Map("F1", Pick("추천", "F1")))
KeyQueueTick()
Check("  메뉴가 뜸 -> 넣음", CallsText(), "추천:F1")

; ---------- 7) 같은 계약 ----------
Out("7) 같은 계약이라 AI 추천을 건너뜀 (추천 감시 없음) -> 취소 (개발자 결정: 미리 누른 키가 무엇을 위한 것인지 모름)")
Reset()
BeginTask("F2 상담입력 2부"), Press("F1")
EndMacro("완료")
Check("2부 '완료' + 감시·추천 표시 없음 -> 취소 (F1 작업으로 안 넣음)", KeyQ.list.Length "|" Calls.Length "|" LastLog(), "0|0|KEY  선입력 취소 - F2 끝 - 추천 메뉴를 기다리지 않음 (같은 계약) (버린 키: F1)")

; ---------- 8) 흐름에 없는 창 ----------
Out("8) 흐름에 없는 창 (창 등록·물결 키 메뉴) -> 취소")
for pair in [["winlock", "창 등록"], ["tilde", "물결 키 메뉴"]] {
    Reset()
    BeginTask("이력셋 붙여넣기"), Press("F3")
    EndMacro("완료")
    OpenPopup(pair[1], Map("F3", Pick(pair[1], "F3")))
    KeyQueueTick()
    Check(pair[2] " 팝업 -> 취소 (그 팝업 키로 넣지 않음)", KeyQ.list.Length "|" Calls.Length "|" LastLog(), "0|0|KEY  선입력 취소 - 흐름에 없는 창 (" pair[2] ") (버린 키: F3)")
}

; ---------- 9) 앞 작업 결과 ----------
Out("9) 앞 작업이 멈춤·경고 붙은 완료로 끝남 -> 취소 / '완료(증상 선택 팝업으로)'·'넘김'은 이어감")
Reset()
BeginTask("상담결과 추천 선택"), Press("F4")
EndMacro("중단 - 추천 창 '처리내용' 칸 못 찾음")
Check("멈춤('중단 - …') -> 바로 취소 (EndMacro 안 - 멈춤 툴팁보다 먼저)", KeyQ.list.Length "|" LastLog(), "0|KEY  선입력 취소 - 앞 작업 멈춤 (버린 키: F4)")
Reset()
BeginTask("상담결과 추천 선택"), Press("F4")
EndMacro("완료(무상 못 찾음)")
Check("경고 붙은 완료 '완료(무상 못 찾음)' -> 취소", KeyQ.list.Length "|" LastLog(), "0|KEY  선입력 취소 - 앞 작업이 경고 붙은 완료로 끝남 (버린 키: F4)")
Reset()
BeginTask("F3 발송업무"), Press("F1")
EndMacro("완료(확인 안 됨)")
Check("F3 '완료(확인 안 됨)' -> 취소", KeyQ.list.Length, 0)
Reset()
BeginTask("F1 업무예약·콜대기"), Press("F2")
EndMacro("넘김 - 이미 통화중이라 고객정보 추출로")
Check("'넘김 - 고객정보 추출로' -> 이어감 (다음 단계 '')", KeyQ.expect "|" KeyQueueText(), "|F2")
BeginTask("F1 고객정보 추출"), EndMacro("완료")
KeyQueueTick()
Check("  이어진 고객정보 추출 '완료' 뒤 F2 작업으로", CallsText(), "F2 작업")

; ---------- 10) 3초 한도 ----------
Out("10) 다음 창이 3초 안에 안 뜸 -> 취소")
Reset()
BeginTask("상담결과 추천 선택"), Press("F2")
EndMacro("완료")   ; 이력셋 팝업이 떠야 하는데 (시험: 안 띄움)
Check("추천 선택 '완료' -> 'popup'", KeyQ.expect, "popup")
KeyQ.endTick := A_TickCount - 1000
KeyQueueTick()
Check("  1초 -> 기다림 (F2 작업으로 안 넣음)", Calls.Length "|" KeyQueueText(), "0|F2")
KeyQ.endTick := A_TickCount - 3100
KeyQueueTick()
Check("  3초 넘음 -> 취소", KeyQ.list.Length "|" LastLog(), "0|KEY  선입력 취소 - 다음 창이 3초 안에 안 뜸 (버린 키: F2)")
Reset()
BeginTask("상담결과 추천 선택"), Press("F2")
EndMacro("넘김 - 추천 창 없음(이력셋 팝업)")
Check("'넘김 - 추천 창 없음(이력셋 팝업)' -> 'popup'", KeyQ.expect, "popup")

; ---------- 11) 팝업 없이 F5~ / Busy ----------
Out("11) 팝업 없이 F5~F11 -> 취소 (앱으로 보내지 않음) / 작업·Busy 동안 기다림")
Reset()
BeginTask("이력셋 붙여넣기"), Press("F5")
EndMacro("완료")
KeyQueueTick()
Check("팝업 없음 + F5 -> 취소", KeyQ.list.Length "|" Calls.Length "|" LastLog(), "0|0|KEY  선입력 취소 - 팝업이 없을 때 F5는 넣지 않음 (버린 키: F5)")
Reset()
BeginTask("F3 발송업무"), Press("F1")
KeyQueueTick()
Check("작업 중 -> 기다림", Calls.Length "|" KeyQueueText(), "0|F1")
EndMacro("완료"), PopupManager.BusyCount := 1
KeyQueueTick()
Check("작업은 끝났지만 Busy -> 기다림", Calls.Length "|" KeyQueueText(), "0|F1")
PopupManager.BusyCount := 0
KeyQueueTick()
Check("Busy 끝 -> F1 작업으로", CallsText(), "F1 작업")

; ---------- 12) 넣기 직전 창이 바뀜 ----------
Out("12) 로그·선입력 표시를 고치는 사이 팝업이 바뀜 -> 넣지 않고 취소")
Reset()
BeginTask("F2 상담입력 1부"), Press("F1")
OpenPopup("symptom", Map("F1", Pick("증상", "F1")))
EndMacro("완료(증상 선택 팝업으로)")
LogHook := (msg) => InStr(msg, "꺼냄") ? OpenPopup("winlock", Map("F1", Pick("창 등록", "F1"))) : 0
KeyQueueTick()
Check("꺼낸 뒤 창 등록 팝업이 끼어듦 -> 증상·창 등록 어느 쪽에도 안 넣음 + 취소", Calls.Length "|" KeyQ.list.Length "|" LastLog(), "0|0|KEY  선입력 취소 - 넣기 직전 창이 바뀜 (버린 키: F1)")

; ---------- 13) 자동 반복 / WaitSelectKeysUp ----------
Out("13) 담은 누름의 자동 반복 (줄이 빈 뒤에도 버림) / WaitSelectKeysUp은 담은 키를 기다리지 않음")
Reset()
BeginTask("이력셋 붙여넣기")
KeysDown["F3"] := true
FKeyDown("F3")
EndMacro("완료"), KeyQueueTick()
Check("담은 F3을 넣음 (F3 작업)", CallsText(), "F3 작업")
FKeyDown("F3")
Check("  F3을 아직 누른 채 자동 반복 -> 줄이 비고 작업 밖이어도 버림 (F3 작업 두 번 안 함)", Calls.Length, 1)
KeysDown["F1"] := true, KeyQ.held["F1"] := "d"
WaitSelectKeysUp()
Check("WaitSelectKeysUp: 바로 쓴 키(F1)만 기다리고 담은 키(F3)는 건너뜀", KeyWaits.Length "|" (KeyWaits.Length ? KeyWaits[1] : ""), "1|F1")
KeysDown["F3"] := false, KeysDown["F1"] := false, KeyQueueHeldTick()
FKeyDown("F3")
Check("  뗀 뒤 다시 누름 -> 지금처럼 (F3 작업)", Calls.Length, 2)
; 0.0.1 점검 (사용자 2026-11-02 '모든 팝업에서 버림'): 팝업에서 고른 키를 1초 넘게 누른 채 -> 'q'로 바꿔 자동 반복을 버림
;  (물결 메뉴 [F8] 변수삭제를 길게 누르면 작업 끝 뒤 자동 반복이 $F8 일시정지로 가던 것 - $F8은 KeyQueueTake가 false면 KeyDispatch/일시정지)
Reset()
HeldAtPick := ""
VarResetLong(*) {                                ; 물결 [F8] 변수삭제 - 실제 VarPick("reset") 길 (다시 점검 key-3): ResetSessionVariables(가짜) -> Tip -> WaitSelectKeysUpAbsorb -> WaitSelectKeysUp
    global HeldAtPick, KeyWaitRet
    HeldAtPick := KeyQ.held.Has("F8") ? KeyQ.held["F8"] : "없음"
    KeyWaitRet := 0                              ; (키를 1초 넘게 누름 = KeyWait 한도 넘김)
    VarPick("reset")
    KeyWaitRet := 1
    HeldAtPick .= ">" (KeyQ.held.Has("F8") ? KeyQ.held["F8"] : "없음")
}
OpenPopup("tilde", Map("F8", VarResetLong))
KeysDown["F8"] := true
if !KeyQueueTake("F8")                           ; ($F8: 선입력이 안 받으면 팝업 키로)
    KeyDispatch("F8")
Check("물결 메뉴 [F8] 고름 -> 실제 VarPick 길(변수삭제·키 떼기 기다림 작업) / 고를 때 'd' -> 1초 넘김 뒤 'q'", CallsText() "|" HeldAtPick "|" IsMacroRunning, "변수삭제|d>q|0")
Check("  1초 넘게 누른 채 끝남 -> 'q'", KeyQ.held["F8"], "q")
Check("  작업이 끝난 뒤 자동 반복 -> 선입력이 버림 (일시정지로 가지 않음)", KeyQueueTake("F8") "|" KeyQ.list.Length, "1|0")
KeysDown["F8"] := false
KeyQueueUp("$F8 up")
Check("  떼면 풀림 (KeyQueueUp)", KeyQ.held.Has("F8"), 0)
KeysDown["F8"] := true
Check("  다음 새 누름은 지금처럼 ($F8 동작으로 - 선입력이 안 받음)", KeyQueueTake("F8") "|" KeyQ.held["F8"], "0|d")
KeysDown["F8"] := false, KeyQueueHeldTick()
Reset()
KeysDown["F2"] := true
BeginTask("이력셋 붙여넣기"), KeyWaitRet := 1
WaitSelectKeysUp()
EndMacro("완료")
Check("  1초 안에 뗌(KeyWait 1) -> 'q'로 바꾸지 않음", KeyQ.held.Has("F2"), 0)
KeysDown["F2"] := false
; 0.0.1 점검 key-1: 'q' 키 단축키 판정 - 누름 묶음 #HotIf KeyHeldQIdle()(작업 밖·팝업 닫힘의 $F5~$F7·$F9~$F11 버림) / 뗌 묶음 #HotIf KeyHeldQ()('q' 지움)
;  / 팝업 열림 = 팝업 단축키 KeyQueueTake / 담는 때 = *F키 KeyQueueStar / F8은 묶음에 없음($F8 KeyQueueTake) / F12 = 전역·팝업 $F12의 작업 밖 갈래
Reset()
KeyQ.held["F5"] := "q", KeyQ.held["F6"] := "d", KeyQ.held["F12"] := "q"
Check("KeyHeldQ: 'q' 누름·뗌 단축키 이름 -> 참 / 'd'·없는 키 -> 거짓", KeyHeldQ("$F5") KeyHeldQ("$F5 up") KeyHeldQ("*F12") KeyHeldQ("$F6") KeyHeldQ("$F7") KeyHeldQ("F12"), "111001")
srcK := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
pq := InStr(srcK, "`n#HotIf KeyHeldQIdle()`n"), pu := InStr(srcK, "`n#HotIf KeyHeldQ()`n"), pp := InStr(srcK, "`n#HotIf KeyFixedPopup()")   ; (0.10.0 점검 key-1: 예전 #HotIf PopupManager.IsOpen)
Check("  누름 묶음 #HotIf KeyHeldQIdle(): $F5~$F7·$F9~$F11 버림 (F8 없음) / 뗌 묶음 #HotIf KeyHeldQ(): F5 KeyQueueUp·F6~F11 PopupFKey(pend도 지움) / 둘 다 팝업 단축키보다 먼저"
    , (pq && pu && pp && pq < pp && pu < pp && InStr(srcK, "#HotIf KeyHeldQIdle()`n$F5::`n$F6::`n$F7::`n$F9::`n$F10::`n$F11:: return`n#HotIf KeyHeldQ()`n$F5 up:: KeyQueueUp(A_ThisHotkey)`n$F6 up::`n$F7 up::`n$F9 up::`n$F10 up::`n$F11 up:: PopupFKey(`"`", false, true)`n#HotIf")
    && RegExMatch(srcK, "(?m)^\*F6 up::\s*$") && InStr(srcK, "*F12 up:: KeyQueueUp(A_ThisHotkey)")) ? 1 : 0, 1)   ; (*F6 up도 KeyQueueUp만 함 - 뗌 묶음이 먼저 받아도 같은 일)
; 다시 점검 key-1 퇴행 막기 - 실제 차례 흉내: 담는 때 첫 F6을 담은 뒤, 긴 읽기 동안 '첫 F6 뗌 -> 둘째 F6 누름'이 함께 들어옴
;  (#HotIf는 키 신호가 온 순간 판정 - 그때는 아직 'q' / 그 뒤 스레드가 차례로: 뗌(KeyQueueUp) -> 누름(KeyQueueTake))
Reset()
BeginTask("F2 상담입력 1부")
KeysDown["F6"] := true
KeyQueueTake("F6")                               ; 담는 때 누른 F6 -> 줄에 담고 'q'
KeysDown["F6"] := false
upOn := KeyHeldQ("$F6 up")                      ; 뗌 신호가 온 순간 판정 -> 뗌 묶음이 받음
KeysDown["F6"] := true
downOn := KeyHeldQIdle("$F6")                    ; 둘째 누름 신호가 온 순간 판정 ('q'가 아직 남음)
Check("KeyHeldQIdle: 담는 때 'q'가 남은 채 둘째 F6 누름 판정 -> 누름 묶음 꺼짐 (KeyHeldQ는 참) / 뗌 묶음은 켜짐", KeyQ.held["F6"] "|" KeyHeldQ("$F6") "|" downOn "|" upOn, "q|1|0|1")
if (!downOn) {                                   ; 묶음이 안 받을 때만 *F6이 받음 -> 스레드 차례: 뗌 먼저, 누름 다음
    KeyQueueUp("$F6 up")
    KeyQueueStar("*F6")
}
Check("  뗌 -> 둘째 누름 차례로 -> 둘째 F6도 줄에 담김 (묶음이 버리지 않음)", KeyQueueText(), "F6 → F6")
KeysDown["F6"] := false, KeyQueueHeldTick()
Reset()
KeyQ.held["F6"] := "q"
OpenPopup("history", Map("F6", Pick("이력셋", "F6")))
Check("  팝업 열림 + 'q' -> 누름 묶음 꺼짐 / 뗌 묶음 켜짐 (담는 때 아님·pend 없음이어도 'q'를 지움)", KeyHeldQIdle("$F6") "|" KeyHeldQ("$F6 up") "|" KeyQueueCapturing(), "0|1|0")
KeysDown["F6"] := true
PopupFKey("F6")                                  ; 팝업 $F6 실제 처리: pend 적고 KeyQueueTake -> 'q'라 버림
Check("  팝업 $F6(PopupFKey) 실제로 부름 -> 'q' 자동 반복은 고르지 않음 (Calls 빔·'q' 그대로)", Calls.Length "|" KeyQ.held["F6"], "0|q")
KeysDown["F6"] := false
PopupManager.Close()
Check("  작업이 끝나고 팝업도 닫힘 + 'q' -> 누름 묶음 켜짐 / 'q' 아님 -> 꺼짐", KeyHeldQIdle("$F6") KeyHeldQIdle("$F7"), "10")
Check("  다시 불러오기 키(기본 F12) 작업 밖·팝업 쪽: 'q'면 새로고침·선택 안 함 (작업 중 비상 중지 갈래 뒤 - 0.10.0 ReloadKeyDown·ReloadPopupKeyDown)"
    , (RegExMatch(srcK, "s)\nReloadKeyDown\(k\) \{.*?EmergencyStopMacro\(lab\).*?if KeyHeldQ\(k\)\s+return\s+KeyQueueCancel\(lab, false\)")
    && RegExMatch(srcK, "s)\nReloadPopupKeyDown\(k\) \{.*?EmergencyStopMacro\(KeyLabel\(k\) `"\(팝업 열림\)`"\).*?if KeyHeldQ\(k\).*?return\s+KeyQueueCancel\(KeyLabel\(k\)\)")) ? 1 : 0, 1)
OpenPopup("history", Map("F12", Pick("이력셋", "F12"))), KeyQ.held["F12"] := "q"
ReloadPopupKeyDown("F12")
Check("  (실제) 팝업 열림 + F12 'q' -> 12번을 고르지 않음", CallsText() "|" (PopupManager.IsOpen ? 1 : 0), "|1")
PopupManager.Close(), KeyQ.held.Delete("F12")
; 0.0.1 점검 key-2: 팝업에서 고른 작업이 끝났는데 그 키를 아직 누르고 있으면 'q' (증상·발송·추천처럼 WaitSelectKeysUp을 거치지 않는 작업)
Reset()
OpenPopup("symptom", Map("F8", Pick("증상", "F8")))
KeysDown["F8"] := true
if !KeyQueueTake("F8")
    KeyDispatch("F8")
Check("HandleKey: 증상 [F8] 고른 작업이 끝나도 F8을 누르고 있음 -> 'q' / 자동 반복은 버림", CallsText() "|" KeyQ.held["F8"] "|" KeyQueueTake("F8"), "증상:F8|q|1")
KeysDown["F8"] := false, KeyQueueHeldTick()
Check("  떼면 풀림 (30ms 확인)", KeyQ.held.Has("F8"), 0)
Reset()
ReleaseIn(*) {
    global KeysDown
    Act("발송:F1")
    KeysDown["F1"] := false   ; 작업 도중에 뗌
}
OpenPopup("sendopt", Map("F1", ReleaseIn))
KeysDown["F1"] := true
FKeyDown("F1")
Check("  작업 도중에 뗌 -> 'q' 아님 (다음 F1은 지금처럼)", CallsText() "|" (KeyQ.held.Has("F1") ? KeyQ.held["F1"] : "없음"), "발송:F1|d")

; ---------- 14) 다음 단계 표 ----------
Out("14) KeyQueueExpect 표 (순수 함수)")
Check("1부 증상 팝업", KeyQueueExpect("F2 상담입력 1부", "완료(증상 선택 팝업으로)", false), "popup")
Check("0.4.0 Shift+F1 CSMS 탭 읽기: 완료 -> 그대로 / 결과 없음 -> 미리 누른 키 취소", KeyQueueExpect("F1 CSMS 결과 읽기 (Shift+F1)", "완료", false) "|" KeyQueueExpect("F1 CSMS 결과 읽기 (Shift+F1)", "완료(CSMS 결과 없음)", false), "|취소:앞 작업이 경고 붙은 완료로 끝남")
Check("2부 완료 + 추천 기다림", KeyQueueExpect("F2 상담입력 2부", "완료", true), "recommend")
Check("2부 완료 + 기다림 없음 (같은 계약)", KeyQueueExpect("F2 상담입력 2부", "완료", false), "취소:F2 끝 - 추천 메뉴를 기다리지 않음 (같은 계약)")
Check("추천 선택 완료 -> 이력셋 팝업", KeyQueueExpect("상담결과 추천 선택", "완료", false), "popup")
Check("추천 창 없음 [F4] 넘김 -> 이력셋 팝업", KeyQueueExpect("상담결과 추천 선택", "넘김 - 추천 창 없음(이력셋 팝업)", false), "popup")
Check("F1 넘김(백그라운드 재확인) -> 취소 (점검 deq1)", KeyQueueExpect("F1 고객정보 추출", "넘김 - 백그라운드 재확인(인입번호 아직 안 보임)", false), "취소:새 고객 화면을 아직 못 읽음 (백그라운드 재확인)")
Check("F1 넘김(백그라운드 재확인 - 직전 고객 번호) -> 취소", SubStr(KeyQueueExpect("F1 고객정보 추출", "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)", false), 1, 3), "취소:")
Check("이력셋 붙여넣기 완료 -> 다음 키", KeyQueueExpect("이력셋 붙여넣기", "완료", false), "")
Check("F3 완료 -> 다음 키", KeyQueueExpect("F3 발송업무", "완료", true), "")
Check("F1 완료 -> 다음 키", KeyQueueExpect("F1 업무예약·콜대기", "완료", false), "")
Check("멈춤 -> 취소", KeyQueueExpect("F2 상담입력 2부", "중단 - 오류", true), "취소:앞 작업 멈춤")
Check("결과 없음 -> 취소", KeyQueueExpect("F1 업무예약·콜대기", "", false), "취소:앞 작업 결과 모름")
Check("추천 창 없음 [F1]~[F3] '완료(추천 창 없음 - 메뉴만 닫음)' -> 취소", KeyQueueExpect("상담결과 추천 선택", "완료(추천 창 없음 - 메뉴만 닫음)", false), "취소:앞 작업이 경고 붙은 완료로 끝남")

; ---------- 15) 평소 흐름 전체 ----------
Out("15) 평소 흐름 전체: F2 중에 F1·F1·F4·F3·F3을 미리 누름 -> 증상 -> 추천 -> 이력셋 -> F3 -> 발송")
Reset()
Part2() {   ; 증상 [F1] -> 2부 (추천 감시 켬)
    global RecommendWatchActive
    Act("증상:F1")
    BeginTask("F2 상담입력 2부")
    RecommendWatchActive := true
    EndMacro("완료")
}
RecPick() {   ; 추천 [F1] -> 추천 선택 작업 -> 이력셋 팝업
    Act("추천:F1")
    BeginTask("상담결과 추천 선택")
    EndMacro("완료")
    OpenPopup("history", Map("F4", (*) => (Act("이력셋:F4"), RunTask("이력셋 붙여넣기", "완료"))))
}
GlobalHooks["F2 작업"] := () => BeginTask("F2 상담입력 1부")
GlobalHooks["F3 작업"] := () => OpenPopup("sendopt", Map("F3", (*) => (Act("발송:F3"), RunTask("F3 발송업무", "완료")), "F1", Pick("발송", "F1")))
Press("F2")
Press("F1"), Press("F1"), Press("F4"), Press("F3"), Press("F3")
Check("1부 도중 누른 키 5개", KeyQueueText(), "F1 → F1 → F4 → F3 → F3")
OpenPopup("symptom", Map("F1", (*) => Part2()))
EndMacro("완료(증상 선택 팝업으로)")
KeyQueueTick()                       ; 증상 [F1] -> 2부 -> 추천 기다림
KeyQueueTick(), KeyQueueTick()       ; 추천 감시 중 -> 기다림
Check("2부 뒤 추천 감시 중 -> 기다림", CallsText() "|" KeyQueueText(), "F2 작업 | 증상:F1|F1 → F4 → F3 → F3")
RecommendWatchActive := false
OpenPopup("recommend", Map("F1", (*) => RecPick()))   ; 감시가 추천 메뉴를 띄움
KeyQueueTick()                       ; 추천 [F1] -> 이력셋 팝업
KeyQueueTick()                       ; 이력셋 [F4] -> 붙여넣기
KeyQueueTick()                       ; F3 작업 -> 발송 팝업
KeyQueueTick()                       ; 발송 [F3] -> F3 발송업무
KeyQueueTick()                       ; 줄 빔 -> 타이머 끔
Check("누른 순서대로 들어감", CallsText(), "F2 작업 | 증상:F1 | 추천:F1 | 이력셋:F4 | F3 작업 | 발송:F3")
Check("  꺼냄 로그 5줄·취소 없음", (n := 0, StrReplace(KeyLogs(), "KEY  꺼냄", "", , &n), n) "|" InStr(KeyLogs(), "취소"), "5|0")
Check("  꺼냄 로그 차례 (팝업 이름·키 이름만)", RegExReplace(KeyLogs(), "KEY  담음[^/]*/ ", ""), "KEY  꺼냄 F1 -> 증상 팝업 (남은 키: F1 → F4 → F3 → F3) / KEY  꺼냄 F1 -> 추천 팝업 (남은 키: F4 → F3 → F3) / KEY  꺼냄 F4 -> 이력셋 팝업 (남은 키: F3 → F3) / KEY  꺼냄 F3 -> F3 작업 (남은 키: F3) / KEY  꺼냄 F3 -> 발송 팝업")
Check("  끝: 줄 빔·선입력 표시 사라짐·타이머 끔 (꺼내기·따라다니기)", KeyQ.list.Length "|" QTipNow() "|" TimerLast("KeyQueueTick") "|" TimerLast("KeyQTipFollow"), "0|-|KeyQueueTick:0|KeyQTipFollow:0")

; ---------- 17) 7.7.0 점검 고침 ----------
Out("17) 점검 고침 - 넣는 중 틈(cap2·cap4) / 수식키(cap3) / 뗌(cap5) / 팝업에 없는 키(deq2) / 작업 끝 취소 툴팁(deq8)")
Reset()
GlobalHooks["F2 작업"] := () => Press("F1")   ; 직접 누른 F2가 BeginMacro 전(추천 창 확인 등)일 때 증상 키를 누름
Press("F2")
Check("cap2: F2 작업 시작 전 틈에 누른 F1 -> 담음 (F1 작업으로 안 감)", CallsText() "|" KeyQueueText() "|" KeyQ.starting, "F2 작업|F1|0")
Reset()
BeginTask("이력셋 붙여넣기"), Press("F3")
EndMacro("완료")
LogHook := (msg) => InStr(msg, "꺼냄") ? Press("F2") : 0   ; 마지막 키를 줄에서 뺀 뒤 넣기 전에 다음 키를 누름
KeyQueueTick()
Check("cap4: 꺼낸 뒤 넣기 전 틈에 누른 F2 -> 담음 (F3 작업 뒤에 차례로)", CallsText() "|" KeyQueueText() "|" KeyQ.starting, "F3 작업|F2|0")
Reset()
GlobalHooks["F3 작업"] := () => Press("F1")   ; 꺼낸 F3 작업이 도는 중(BeginMacro 전) 누름
BeginTask("이력셋 붙여넣기"), Press("F3")
EndMacro("완료"), KeyQueueTick()
Check("cap4: 꺼낸 키의 작업이 시작되기 전 누른 F1 -> 담음", CallsText() "|" KeyQueueText(), "F3 작업|F1")
Reset()
KeyQ.starting := 1   ; 직접 누른 작업이 멈춤 안내창을 띄운 채 (작업은 끝남 - IsMacroRunning 거짓)
IsConfirming := true
Check("hk5: 넣는 중이어도 안내창이 떠 있으면 담는 때가 아님 (다른 창 F5 등은 7.6.0처럼)", KeyQueueCapturing(), 0)
IsMacroRunning := true
Check("  작업 중 확인창은 지금처럼 담는 때(흡수)", KeyQueueCapturing() ? 1 : 0, 1)
IsMacroRunning := false, IsConfirming := false
Check("  안내창이 없으면 넣는 중 = 담는 때", KeyQueueCapturing() ? 1 : 0, 1)
Reset()
BeginTask("F2 상담입력 1부")
KeysDown["Alt"] := true, KeyQueueStar("*F4")
Check("cap3: Alt+F4 -> 담지 않음 (흡수만) + 로그", KeyQ.list.Length "|" LastLog(), "0|KEY  수식키와 함께 누른 F4는 담지 않음")
n := LogLines.Length
KeyQueueStar("*F4")
KeysDown["Alt"] := false, KeyQueueStar("*F4")
Check("gap1: Alt+F4 자동 반복·Alt를 먼저 뗀 뒤 F4 자동 반복 -> 담지 않음, 로그 더 없음", KeyQ.list.Length "|" (LogLines.Length - n), "0|0")
KeyQueueUp("*F4 up")
KeysDown["Ctrl"] := true, KeyQueueStar("*F3"), KeysDown["Ctrl"] := false
Check("cap3: Ctrl+F3 -> 담지 않음", KeyQ.list.Length, 0)
KeysDown["F6"] := true, KeyQueueStar("*F6")
Check("수식키 없이 F6 -> 담음", KeyQueueText(), "F6")
Reset()
BeginTask("F2 상담입력 1부"), Press("F1")
KeyQ.errHold := true   ; 오류 창이 떠 있음 (HandleGlobalError)
Press("F3"), Press("F2")
Check("q1: 오류 창이 떠 있는 동안 누른 F3·F2 -> 담지도 쓰지도 않음", KeyQueueText() "|" Calls.Length, "F1|0")
Check("  버린 키는 로그 한 줄씩 (2차 확인)", InStr(KeyLogs(), "KEY  오류 뒤라 버림 F3 / KEY  오류 뒤라 버림 F2") > 0, 1)
KeysDown["F3"] := true, FKeyDown("F3")   ; 오류 창 중 누른 채
KeyQueueErrHoldEnd(), FKeyDown("F3")     ; 창이 닫힌 뒤 그 누름의 자동 반복
Check("  오류 창 중 누른 채 닫은 키의 자동 반복 -> 작업으로 가지 않음 ('q' 기억)", KeyQueueText() "|" Calls.Length, "F1|0")
KeysDown["F3"] := false, KeyQueueUp("$F3 up"), KeyQ.errHold := true
KeyQueueErrHoldEnd()
Press("F4")
Check("  오류 창 스레드가 끝나면(KeyQueueErrHoldEnd) 다시 담음", KeyQ.errHold "|" KeyQueueText(), "0|F1 → F4")
Reset()
ShowConfirmFake() {   ; (최상위 화살표 함수 안의 대입은 지역 변수가 됨 - AHK 함정)
    global IsConfirming
    IsConfirming := true
}
GlobalHooks["F2 작업"] := ShowConfirmFake   ; F2 작업이 확인창을 띄움 (계약번호 확인창 흉내 - 그 스레드는 확인창에 머묾)
KeysDown["F2"] := true, FKeyDown("F2")
FKeyDown("F2")   ; 확인창이 떠 있는 동안 F2 자동 반복 (같은 키 스레드 2개라 들어옴)
Check("gap3: 확인창 중 같은 누름의 자동 반복 -> 조용히 버림 (작업 함수를 다시 부르지 않음)", CallsText(), "F2 작업")
KeysDown["F2"] := false, KeyQueueUp("$F2 up")
FKeyDown("F2")
Check("  뗀 뒤 새로 누름 -> 지금처럼 작업 함수 ('다른 작업 진행 중' 안내는 그쪽)", CallsText(), "F2 작업 | F2 작업")
Reset()
BeginTask("F2 상담입력 1부")
KeysDown["F2"] := true, FKeyDown("F2")   ; 누름 (타이머가 못 돌아 뗌 확인이 늦음 - 30ms 틱 없이)
KeyQueueUp("$F2 up")                     ; 뗌 단축키가 차례대로 먼저 처리됨
FKeyDown("F2")                           ; 다시 누름
Check("cap5: 뗌 단축키 뒤 다시 누름 -> 자동 반복으로 버리지 않고 둘 다 담음", KeyQueueText(), "F2 → F2")
KeyQueueUp("*F2 up")
Check("  '*F2 up' 꼴도 기억 지움", KeyQ.held.Has("F2"), 0)
FKeyDown("F2")
Check("  뗀 뒤 새 누름 -> 담음", KeyQueueText(), "F2 → F2 → F2")
FKeyDown("F2")
Check("  뗌 없이 다시 들어온 누름(자동 반복) -> 버림", KeyQueueText(), "F2 → F2 → F2")
Reset()
BeginTask("F2 상담입력 1부"), Press("F7"), Press("F1")
OpenPopup("symptom", Map("F1", Pick("증상", "F1"), "F2", Pick("증상", "F2")))
EndMacro("완료(증상 선택 팝업으로)")
KeyQueueTick()
Check("deq2: 꺼낼 키 F7이 증상 팝업에 없음 -> 모두 취소 (다음 F1을 증상 팝업에 넣지 않음)", Calls.Length "|" KeyQ.list.Length "|" PopupManager.IsOpen "|" LastLog(), "0|0|1|KEY  선입력 취소 - F7 - 증상 팝업에 없는 키 (버린 키: F7 → F1)")
Reset()
BeginTask("F1 고객정보 추출"), Press("F2")
n := TipLines.Length
EndMacro("넘김 - 백그라운드 재확인(인입번호 아직 안 보임)")
Check("deq1·deq8: 백그라운드 재확인 넘김 -> 취소, 취소 툴팁 없음 (작업 안내를 덮지 않음)", KeyQ.list.Length "|" (TipLines.Length - n) "|" LastLog(), "0|0|KEY  선입력 취소 - 새 고객 화면을 아직 못 읽음 (백그라운드 재확인) (버린 키: F2)")
Reset()
BeginTask("F1 업무예약·콜대기"), Press("F2")
EndMacro("넘김 - 이미 통화중이라 고객정보 추출로")
Check("  '넘김 - 고객정보 추출로'는 그대로 이어감", KeyQ.expect "|" KeyQueueText(), "|F2")
; 7.7.1 F1 점검 note1 (사용자 2026-10-30 'F1 뒤 바로 잇는 F1은 취소')
Reset()
BeginTask("F1 고객정보 추출"), Press("F1"), Press("F2")
n := TipLines.Length
EndMacro("완료")
Check("note1: F1 기록 중 누른 F1(다음 키) -> 작업 끝에 모두 취소 (툴팁 없음 - 작업 안내를 덮지 않게)", KeyQ.list.Length "|" (TipLines.Length - n) "|" LastLog(), "0|0|KEY  선입력 취소 - F1 뒤 F1 (버린 키: F1 → F2)")
Reset()
BeginTask("F1 업무예약·콜대기"), Press("F1")
EndMacro("넘김 - 이미 통화중이라 고객정보 추출로")
Check("  콜대기 F1이 고객정보 추출로 넘김 + 다음 키 F1 -> 취소", KeyQ.list.Length "|" LastLog(), "0|KEY  선입력 취소 - F1 뒤 F1 (버린 키: F1)")
Reset()
BeginTask("F1 고객정보 추출"), Press("F2"), Press("F1")
EndMacro("완료")
Check("  F1 뒤 다음 키가 F2(그 뒤 F1)면 그대로 이어감", KeyQ.expect "|" KeyQueueText(), "|F2 → F1")
Reset()
BeginTask("이력셋 붙여넣기"), Press("F1")
EndMacro("완료")
Check("  F1이 아닌 작업 뒤 F1은 그대로 (F1 작업으로)", KeyQ.expect "|" KeyQueueText(), "|F1")

; ---------- 18) 같은 키 짧게 두 번 (7.7.1) ----------
Out("18) 같은 키를 짧게 두 번 누르면 둘째는 버림 (사용자 2026-10-30 - 0.5초, [옵션] 같은키간격 / 작업 중이면 이번 작업 동안 미리 누른 키 안 받음)")
At(ms) {   ; 다음 누름의 '누른 때' (KeyPressTick 흉내)
    global PressAt
    PressAt := ms
}
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")   ; (앞 절의 마지막 누름과 이어지지 않게)
BeginTask("F2 상담입력 1부")
At(10000), Press("F1"), At(10200), Press("F1")
Check("작업 중 F1 두 번(0.2초) -> 둘째 버림 + 남은 키 모두 취소 + 이번 작업 동안 안 받음", KeyQueueText() "|" KeyQ.dupBlock "|" (InStr(KeyLogs(), "KEY  같은 키 짧게 두 번 - 둘째 F1 버림") > 0) "|" (TipLines.Length ? TipLines[TipLines.Length] : ""), "|1|1|❌ 같은 키 두 번 - 선입력 멈춤")   ; (0.6.0 UI/UX 기호 정리: ⏹ -> ❌)
Check("  취소 로그 (버린 키: F1)", InStr(KeyLogs(), "KEY  선입력 취소 - 같은 키 짧게 두 번 (버린 키: F1)") > 0, 1)
At(11000), Press("F4"), At(12000), Press("F3")
Check("  그 뒤 작업 중 누른 키도 담지 않음 (밀리지 않게)", KeyQ.list.Length "|" Calls.Length "|" (InStr(KeyLogs(), "KEY  같은 키 두 번 뒤라 버림 F4") > 0) "|" (InStr(KeyLogs(), "KEY  같은 키 두 번 뒤라 버림 F3") > 0), "0|0|1|1")
EndMacro("완료(증상 선택 팝업으로)")
At(13000), Press("F2")
Check("  작업이 끝나면 풂 -> 다음 누름은 지금처럼 (F2 작업)", KeyQ.dupBlock "|" CallsText(), "0|F2 작업")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
BeginTask("F2 상담입력 1부")
At(20000), Press("F1"), At(20200), Press("F4"), At(20400), Press("F1")
Check("다른 키가 사이에 있으면 같은 키도 담음 (F1 → F4 → F1)", KeyQueueText() "|" KeyQ.dupBlock, "F1 → F4 → F1|0")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
OpenPopup("history", Map("F4", Pick("이력셋", "F4")))
At(30000), Press("F4"), At(30150), Press("F4")
Check("작업 밖: 팝업 [F4] 고른 뒤 0.15초에 또 F4 -> 둘째만 버림 (막기 없음)", CallsText() "|" KeyQ.dupBlock, "이력셋:F4|0")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
GlobalHooks["F2 작업"] := () => (KeyQueueUp("$F2 up"), At(40200), Press("F2"))   ; 직접 누른 F2의 작업이 도는 중(시작 전 화면 읽기) 처리된, 뗀 뒤 0.2초에 누른 F2 (뗌 메시지가 먼저 옴)
At(40000), Press("F2")
Check("직접 F2 -> 읽기 동안 밀려 처리된 F2(누른 간격 0.2초) -> 버림 + 이번 작업 동안 안 받음 (증상 2번으로 담지 않음)", CallsText() "|" KeyQ.list.Length "|" KeyQ.dupBlock, "F2 작업|0|1")
At(41000), Press("F1")
Check("  담는 때가 끝난 뒤 누름 -> 풀고 지금처럼 (F1 작업)", KeyQ.dupBlock "|" CallsText(), "0|F2 작업 | F1 작업")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
At(50000), Press("F3"), At(50600), Press("F3")
Check("0.6초 쉬고 같은 키 -> 둘 다", CallsText(), "F3 작업 | F3 작업")
Reset(), KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")   ; (Reset = 같은키간격 0)
At(60000), Press("F3"), At(60100), Press("F3")
Check("같은키간격 0 = 끔 -> 둘 다", CallsText(), "F3 작업 | F3 작업")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
At(70000), Press("F3"), At(69000), Press("F3")
Check("누른 때가 거꾸로(음수 간격) -> 두 번으로 보지 않음", CallsText(), "F3 작업 | F3 작업")
Reset(), KeyQ.dupMs := 500, KeyQ.dupBlock := false, At(1000), KeyQueueDup("-")
BeginTask("F2 상담입력 1부")
At(80000), KeysDown["F6"] := true, KeyQueueTake("F6"), KeyQueueTake("F6"), KeysDown["F6"] := false, KeyQueueUp("*F6 up")
Check("누른 채 자동 반복은 지금처럼 한 번 (같은 키 두 번 로그 없음)", KeyQueueText() "|" InStr(KeyLogs(), "짧게 두 번"), "F6|0")
At(0)

; ---------- 16) 연결 확인 (원본 글) ----------
Out("16) 연결 확인 - 핫키·확인창·비상 중지가 선입력을 부르는지 (실행 파일 원본 글)")
src := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Body(head) {   ; 원본에서 head 줄부터 다음 줄 맨 앞 '}'까지
    global src
    p := InStr(src, "`n" head)
    if (!p)
        return ""
    q := InStr(src, "`n}", , p + 1)
    return SubStr(src, p, q - p)
}
Check("작업 중 F키 #HotIf = KeyQueueCapturing()", InStr(src, "`n#HotIf KeyQueueCapturing()`n*F1::`n") > 0, 1)
Check("*F1~*F12(F8 포함 - 점검 hk4)이 KeyQueueStar (수식키 확인) / 0.10.0: *F12도 KeyQueueStar - 역할 없는 키는 흡수만 (KeyQueueRole)", InStr(src, "`n*F10::`n*F11::`n*F12:: KeyQueueStar(A_ThisHotkey)") > 0 && InStr(src, "`n*F7::`n*F8::`n*F9::`n") > 0 && InStr(Body("KeyQueueStar(hk) {"), "if !KeyQueueRole(k)") > 0, 1)
Reset(), IsMacroRunning := true
KeyQueueStar("*F12")
Check("  기본값 *F12 (다시 불러오기 키) -> 담지 않음·기록·'q' 없음 (0.9.0 '*F12:: return'과 같음)", KeyQ.list.Length "|" KeyQ.held.Count "|" KeyLogs(), "0|0|")
IsMacroRunning := false
; 0.10.0: 기본 단축키 표의 등록 계획 = 0.9.0 고정 라벨 (이름·조건·할 일·스레드·일시정지 예외)
DefPlanSig() {
    s := ""
    Loop 12   ; (셋째 점검 sf-1: 재통화 팝업 Shift+번호 키 - 0.9.0에 없음, 재통화 팝업이 떠 있을 때만 받음)
        s .= "$+F" A_Index "|recall|recallpop||T1 S0`n$+F" A_Index " up|pendup|poprel||T1 S0`n"
    s .= "$+Esc|recall|stoppop||T1 S0`n"
    for e in [["$F1", "", "job", "J1", "T2 S0"], ["$F1 up", "", "up", "", "T1 S0"], ["$F2", "", "job", "J2", "T2 S0"], ["$F2 up", "", "up", "", "T1 S0"]
            , ["$F3", "", "job", "J3", "T2 S0"], ["$F3 up", "", "up", "", "T1 S0"], ["$F4", "", "job", "J4", "T2 S0"], ["$F4 up", "", "up", "", "T1 S0"]
            , ["$+F1", "", "shift", "SF1", "T2 S0"], ["$+F1 up", "", "up", "", "T1 S0"], ["$+F2", "", "shift", "SF2", "T2 S0"], ["$+F2 up", "", "up", "", "T1 S0"], ["$+F4", "", "shift", "SF4", "T2 S0"], ["$+F4 up", "", "up", "", "T1 S0"]
            , ["$!q", "", "reg", "", "T1 S0"], ["$SC029", "nosetwin", "tilde", "", "T1 S0"], ["$F7", "hud", "hud", "", "T1 S0"]
            , ["$F8", "", "pause", "", "T2 S"], ["$F8 up", "", "up", "", "T1 S0"]
            , ["$F12", "", "reload", "", "T1 S"], ["$F12", "popup", "reloadpop", "", "T1 S0"], ["$F12 up", "popup", "up", "", "T1 S0"], ["$F12 up", "", "reloadup", "", "T1 S0"]
            , ["~*Esc", "", "stop", "", "T1 S"], ["Esc", "popup", "stoppop", "", "T1 S0"]]
        s .= e[1] "|" e[2] "|" e[3] "|" e[4] "|" e[5] "`n"
    return s
}
Check("0.10.0 기본 등록 계획 = 0.9.0 고정 단축키 ($F1~$F4 T2·뗌 / $+F1·$+F2 T2·뗌 / !q / $SC029 설정 창 앞 아님 / $F7 HUD 평소 / $F8 S T2·뗌 / $F12 S·팝업·뗌 2 / ~*Esc S·팝업 Esc) + 0.10.0 새것: $+F4 재통화·뗌 / 재통화 팝업 $+F1~$+F12·뗌·$+Esc", KeysPlanSig(KeysPlan(KeysDefaultBind())), DefPlanSig())
Check("  0.9.0 고정 라벨이 원본에서 빠짐 ($F1:: · $+F1:: · !q:: · $SC029:: · $F8:: · $F12:: · ~*Esc:: · 팝업 Esc:: · HudF7Idle)"
    , (!RegExMatch(src, "m)^\$F[1-4]::") && !RegExMatch(src, "m)^\$\+F[12]( up)?::") && !RegExMatch(src, "m)^!q::") && !RegExMatch(src, "m)^\$SC029::") && !RegExMatch(src, "m)^\$F8( up)?::")
       && !RegExMatch(src, "m)^\$F12( up)?::") && !RegExMatch(src, "m)^~\*Esc::") && !RegExMatch(src, "m)^Esc::") && !InStr(src, "HudF7Idle()")) ? 1 : 0, 1)
Check("  남긴 고정 라벨: 팝업 $F5~$F11·누른 채 버림 묶음 (KeysPlan은 F5~F11을 등록하지 않음)", (InStr(src, "`n#HotIf KeyFixedPopup()") && InStr(src, "`n$F11:: PopupFKey(`"F11`")`n")) ? 1 : 0, 1)
Check("  시작 때 [옵션]이 단축키를 못 등록했으면 기본 키로 (KeyTbl.reg가 비면 KeysApply(KeysDefaultBind()))", InStr(src, "if (!KeyTbl.reg.Length)`n    KeysApply(KeysDefaultBind())") > 0, 1)
f2s := Body("ProcessStep3_Salesforce(mode := `"`") {")   ; (0.2.0: Shift+F2 mode 인자)
Check("F2 진행 툴팁을 추천 창 확인 전에 (점검 hk2 - 사용자 2026-10-28 / 0.2.0 키 이름 F2·Shift+F2 / 0.6.0 C1: 확인은 ScanRecommendApply)", (InStr(f2s, "Tip(`"🚀 [`" keyName `"] 상담 입력 중...`", 0)") && InStr(f2s, "FlowScan.ScanRecommendApply(chkHwnd") > 0 && InStr(f2s, "Tip(`"🚀 [`" keyName `"] 상담 입력 중...`", 0)") < InStr(f2s, "FlowScan.ScanRecommendApply(chkHwnd") && InStr(f2s, "HideTip()") < InStr(f2s, "ShowRecommendMenu()")) ? 1 : 0, 1)
Check("클립보드 못 되돌림 -> 남은 키 취소 (점검 q2)", InStr(Body("RestoreClipOrWarn(clipAll, clipText) {"), "KeyQueueCancel(`"클립보드 못 되돌림`", false)") > 0, 1)
hge := Body("HandleGlobalError(thrown, mode) {")
Check("전역 오류 -> errHold 켜고 우선순위 -1 타이머로 풂 (점검 q1)", (InStr(hge, "KeyQ.errHold := true") && InStr(hge, "SetTimer(KeyQueueErrHoldEnd, -50, -1)")) ? 1 : 0, 1)
Check("*F1 up~*F12 up -> KeyQueueUp", InStr(src, "`n*F11 up::`n*F12 up:: KeyQueueUp(A_ThisHotkey)`n#HotIf") > 0, 1)
Check("뗌: 작업 키·일시정지 키 뗌 = KeyQueueUp (KeysPlan up) / 다시 불러오기 키 뗌 = ReloadKeyUp·팝업 뗌 = KeyQueueUp / 남긴 팝업 $F5 up = KeyQueueUp", (InStr(src, "`n$F5 up:: KeyQueueUp(`"F5`")`n") && InStr(Body("ReloadKeyUp(k) {"), "KeyQueueUp(k)") && InStr(DefPlanSig(), "$F8 up||up||") && InStr(DefPlanSig(), "$F12 up|popup|up||") && InStr(DefPlanSig(), "$F12 up||reloadup||")) ? 1 : 0, 1)
Check("PopupFKey 뗌 -> KeyQueueUp / 누름 -> KeyDispatch (0.10.0: 넷째 인자 hk)", (InStr(Body("PopupFKey(k, checkUp := false, releaseUp := false, hk := `"`") {"), "KeyQueueUp(key)") && InStr(Body("PopupFKey(k, checkUp := false, releaseUp := false, hk := `"`") {"), "KeyDispatch(k)")) ? 1 : 0, 1)
Check("작업 키(기본 $F1~$F4)·팝업 $F5 = FKeyDown (KeyCb job)", (InStr(Body("KeyCb(e) {"), "case `"job`":       return (hk) => FKeyDown(k)") && InStr(src, "`n$F5:: FKeyDown(`"F5`")")) ? 1 : 0, 1)
Check("작업 키는 같은 키 스레드 2개 (점검 cap1 - KeysPlan T2)", (InStr(DefPlanSig(), "$F1||job|J1|T2 S0") && InStr(DefPlanSig(), "$F4||job|J4|T2 S0")) ? 1 : 0, 1)
Check("일시정지 키(기본 $F8)도 같은 키 스레드 2개 + 일시정지 예외(S)", InStr(DefPlanSig(), "$F8||pause||T2 S`n") > 0, 1)
Check("비상 중지 키(~*Esc) -> KeyQueueCancel(키 이름 - 기본 Esc)", InStr(Body("StopKeyDown(k) {"), "KeyQueueCancel(lab)") > 0, 1)
f8 := Body("PauseKeyDown(k) {")
Check("일시정지 키 -> 일시정지 아닐 때 먼저 KeyQueueTake(k) (사용자: F8도 다른 키처럼 담음 - 팝업 번호 키일 때) / 취소 안 함", (InStr(f8, "if (!A_IsSuspended && role && KeyQueueTake(k))") && InStr(f8, "KeyQueueTake(k)") < InStr(f8, "Suspend(-1)") && !InStr(f8, "KeyQueueCancel(")) ? 1 : 0, 1)
Check("일시정지 키 팝업 [F8] -> KeyDispatch", InStr(f8, "KeyDispatch(k)") > 0, 1)
Check("전역 오류 -> 남은 키 취소 (툴팁 없음 - 점검 gap4)", InStr(Body("HandleGlobalError(thrown, mode) {"), "KeyQueueCancel(`"오류`", false)") > 0, 1)
f3fin := Body("F3Finish(")
Check("F3 끝 안내에 경고 -> 남은 키 취소 (툴팁 없음 - 점검 deq7)", (InStr(f3fin, "KeyQueueCancel(`"F3 끝 안내에 경고`", false)") && InStr(f3fin, "KeyQueueCancel(`"F3 끝 안내에 경고`", false)") < InStr(f3fin, "Tip(msg tail")) ? 1 : 0, 1)
; 점검 gap5: KeyQueueExpect가 글자 그대로 비교하는 작업 이름·결과 글이 원본에 그대로 있는지 (이름을 바꾸면 여기서 걸림)
Check("작업 이름 'F2 상담입력 2부'·'상담결과 추천 선택' = 원본 BeginMacro", (InStr(src, "BeginMacro(`"F2 상담입력 2부`"") && InStr(src, "BeginMacro(`"상담결과 추천 선택`")")) ? 1 : 0, 1)
Check("결과 글 '완료(증상 선택 팝업으로)'·'넘김 - 추천 창 없음(이력셋 팝업)'·'넘김 - 백그라운드 재확인(' = 원본", (InStr(src, "EndMacro(`"완료(증상 선택 팝업으로)`")") && InStr(src, "EndMacro(`"넘김 - 추천 창 없음(이력셋 팝업)`")") && InStr(src, "`"넘김 - 백그라운드 재확인(")) ? 1 : 0, 1)
Check("다시 불러오기 키(새로고침) -> KeyQueueCancel(키 이름, false)", InStr(Body("ReloadKeyDown(k) {"), "KeyQueueCancel(lab, false)") > 0, 1)
Check("팝업 비상 중지 키·다시 불러오기 키 -> 취소", InStr(Body("StopPopupKeyDown(k) {"), "KeyQueueCancel(KeyLabel(k))") && InStr(Body("ReloadPopupKeyDown(k) {"), "`n    KeyQueueCancel(KeyLabel(k))`n    PopupManager.HandleKey(k)") ? 1 : 0, 1)
Check("비상 중지 -> 취소", InStr(Body("EmergencyStopMacro(cause := `"`") {"), "KeyQueueCancel(`"비상 중지`", false)") > 0, 1)
; (0.6.0 사용자 선택 2026-11-07: '설정 값 확인' 확인창(ShowConfigNotice)을 빼서 그 선입력 취소 시험도 뺌 - 확인창이 없으니 취소할 일 없음)
Check("설정 확인창 함수 없음 (0.6.0 - 경고는 로그만)", (!InStr(src, "ShowConfigNotice() {") && !InStr(src, "KeyQueueCancel(`"설정 확인창`")")) ? 1 : 0, 1)
f2 := Body("ProcessStep3_Salesforce(mode := `"`") {")   ; (0.2.0: mode 인자)
Check("계약번호 확인창 -> 띄우기 전에 취소", (InStr(f2, "KeyQueueCancel(`"계약번호 확인창`")") && InStr(f2, "KeyQueueCancel(`"계약번호 확인창`")") < InStr(f2, "answer := MsgBox(")) ? 1 : 0, 1)
Check("UpdateHud는 Critical로 감싸고 되돌림", (InStr(Body("UpdateHud() {"), "Critical`n") && InStr(Body("UpdateHud() {"), "Critical(prevCrit)")) ? 1 : 0, 1)
Check("0.11.0 줄이 바뀌는 곳(담기·취소·꺼내기·꺼내기 오류)은 UpdateHud 대신 KeyQTipUpdate / HudRows에 선입력 줄 없음 / KeyQTipUpdate도 Critical로 감싸고 되돌림"
    , (InStr(Body("KeyQueueTake(k) {"), "KeyQTipUpdate()") && !InStr(Body("KeyQueueTake(k) {"), "UpdateHud()") && InStr(Body("KeyQueueCancel(why, showTip := true) {"), "KeyQTipUpdate()") && !InStr(Body("KeyQueueCancel(why, showTip := true) {"), "UpdateHud()")
    && InStr(Body("KeyQueueNext(&popId) {"), "KeyQTipUpdate()") && !InStr(Body("KeyQueueNext(&popId) {"), "UpdateHud()") && InStr(Body("KeyQueueTick() {"), "try KeyQTipUpdate()") && !InStr(Body("KeyQueueTick() {"), "UpdateHud()")
    && !InStr(Body("HudRows() {"), "KeyQ.") && !InStr(Body("HudRows() {"), "label: `"선입력`"") && InStr(Body("KeyQTipUpdate() {"), "Critical`n") && InStr(Body("KeyQTipUpdate() {"), "Critical(prevCrit)")) ? 1 : 0, 1)
hva := Body("HudVisibleApply() {")
Check("0.11.0 HUD 보임이 바뀌면(HudVisibleApply - F7·F8) 선입력 표시도 함께 (HUD 없음 갈래·보임/숨김 갈래 끝 두 곳)", (n := 0, StrReplace(hva, "try KeyQTipUpdate()", "", , &n), n), 2)
qtm := Body("KeyQTipMake() {"), qtd := Body("KeyQTipDraw(text) {")
;  - 점검 hd-3: 창 옵션(마우스 통과·활성 안 됨·반투명·늘 위)·크기·옮기기는 t13 8절이 숨은 창으로 실제로 봄 -> 여기는 보이게 하는 KeyQTipDraw(창이 떠서 시험에서 못 돌림)의 글만
Check("0.11.0 선입력 표시 그리기(KeyQTipDraw - 시험에서 돌리지 않는 유일한 함수): 크기는 KeyQTipSize · 보일 때 NA · 맨 위로 KeyQTipMoveTo / 옮기기는 보이게 하는 깃발 없는 SetWindowPos 0x211 (WinMove 안 씀)"
    , (InStr(qtd, "sz := KeyQTipSize(text)") && InStr(qtd, " NA`")") && InStr(qtd, "KeyQTipMoveTo(p)")
    && InStr(Body("KeyQTipMoveTo(p) {"), "DllCall(`"SetWindowPos`"") && InStr(Body("KeyQTipMoveTo(p) {"), "`"UInt`", 0x211)") && !InStr(src, "WinMove(KeyQTip") && !InStr(Body("KeyQTipFollow() {"), "WinMove(")) ? 1 : 0, 1)
Check("  색: 바탕 HUD 바탕(16181B) · 글 노랑 굵게(FFD54F - 예전 선입력 줄 이름표) · 맑은 고딕 12", UiCol.HudBg "|" UiCol.QTipText "|" KeyQTip.pt "|" (InStr(qtm, "g.SetFont(`"s`" KeyQTip.pt `" bold c`" UiCol.QTipText, `"Malgun Gothic`")") ? 1 : 0), "16181B|FFD54F|12|1")
Check("HudLayout 줄 라벨 글색 (labelColor)", InStr(Body("HudLayout() {"), "row.HasOwnProp(`"labelColor`")") > 0, 1)

; 0.6.0 (사용자 2026-11-06 Q5): 통합 설정 창이 앞이면 팝업 밖 F1~F4 작업을 하지 않고 툴팁만 / Esc는 설정 창 [취소]만
Reset(), SetCloseCalls := 0, SetFront := true
KeysDown["F2"] := true
FKeyDown("F2")
Check("0.6.0 F2 직접 (설정 창이 앞) -> KeyGlobalAction에서 막음 (F2 작업 없음)", SetCloseCalls "|" CallsText(), "1|설정 창 앞 - 막음:F2")
SetCloseCalls := 0
KeyGlobalAction("F7")
Check("  F5~ (팝업 밖 작업 없음) -> 설정 창 확인 안 함", SetCloseCalls, 0)
Reset(), SetFront := true
OpenPopup("symptom", Map("F5", Pick("증상", "F5")))
KeysDown["F5"] := true
FKeyDown("F5")
Check("  팝업이 열린 채 누른 키 (KeyDispatch -> PopupManager.HandleKey) -> 팝업 [F5] 그대로", CallsText(), "증상:F5")
Reset(), SetFront := true
KeyQ.list := ["F3"]
KeyQueueTick()
Check("  선입력에서 꺼낸 키 (KeyQueueTick -> KeyGlobalAction) -> 막음 (F3 작업 없음·키는 씀)", CallsText() "|" KeyQ.list.Length, "설정 창 앞 - 막음:F3|0")
SetFront := false
; Esc 두 곳 실제 몸통 (EscGlobalHK = 전역 ~*Esc / EscPopupHK = 팝업 Esc)
Reset(), SetFront := true, IsWaitingCall := true
EscGlobalHK()
e1 := CallsText()
SetFront := false
EscGlobalHK()
Check("  전역 ~*Esc: 설정 창이 앞 + 콜대기 -> 콜대기 Esc 안 부름 (설정 창은 창의 Escape로 닫힘) / 앞이 아니면 지금처럼", e1 "|" CallsText(), "|콜대기 Esc")
Reset(), SetFront := true, IsWaitingCall := false, StaleRecheck.active := true, RegGuide.active := true
EscGlobalHK()
e1 := CallsText()
SetFront := false
EscGlobalHK()
Check("  전역 ~*Esc: 설정 창이 앞 -> 재확인 취소·창 등록 안내 끄기도 안 함 / 앞이 아니면 재확인 취소", e1 "|" CallsText(), "|재확인 취소")
StaleRecheck.active := false, RegGuide.active := false
Reset(), SetFront := true, IsMacroRunning := true
EscGlobalHK()
Check("  전역 ~*Esc: 작업 중이면 설정 창이 앞이어도 비상 중지", CallsText(), "비상 중지:Esc")
Reset(), SetFront := true
OpenPopup("history", Map("F1", Pick("이력셋", "F1")))
EscPopupHK()
e1 := CallsText() "|" (PopupManager.IsOpen ? 1 : 0)
EscPopupHK()
Check("  팝업 Esc: 설정 창이 앞 -> 설정 창 [취소]만, 팝업은 그대로 / 다시 Esc -> 팝업 취소", e1 "|" (PopupManager.IsOpen ? 1 : 0), "설정 창 취소(Esc)|1|0")
Reset(), SetFront := true, IsMacroRunning := true
OpenPopup("history", Map())
EscPopupHK()
Check("  팝업 Esc: 작업 중이면 설정 창보다 비상 중지 먼저", CallsText() "|" (SetFront ? 1 : 0), "비상 중지:Esc(팝업 열림)|1")
Reset(), SetFront := false, IsWaitingCall := false
escG := Body("StopKeyDown(k) {"), escP := Body("StopPopupKeyDown(k) {")   ; (0.10.0: 예전 ~*Esc·팝업 Esc 몸통)
Check("  전역 ~*Esc: 설정 창이 앞이면 콜대기·재확인·창 등록 갈래 건너뜀 (비상 중지 다음 갈래)", (InStr(escG, "} else if SettingsWinFront() {") && InStr(escG, "} else if SettingsWinFront() {") < InStr(escG, "} else if (IsWaitingCall) {")) ? 1 : 0, 1)
Check("  팝업 Esc: 비상 중지 다음 설정 창 닫기 (팝업 취소 전)", (InStr(escP, "if SettingsWinFront() {") && InStr(escP, "SettingsCancel()") < InStr(escP, "PopupManager.Cancel()") && InStr(escP, "EmergencyStopMacro") < InStr(escP, "SettingsWinFront()")) ? 1 : 0, 1)
Reset()

; ---------- 19) 0.2.0 Shift+F1·Shift+F2 ----------
Out("19) 0.2.0 Shift+F1·Shift+F2 - 받는 때·버리는 때 (줄에 담지 않음) / 단축키 자리 (원본 글)")
Reset(), SetFront := false
ShiftFKeyDown("F1")
Check("작업 밖·줄 빔 Shift+F1 -> 읽기 1번 + 'q' 기억(0.2.0 점검 key-1 - 받은 누름도) + 설정 창 확인 + 넣는 중 수 되돌림", CallsText() "|" KeyQ.held["F1"] "|" KeyQ.starting "|" (SetCloseCalls > 0 ? 1 : 0), "Shift+F1 읽기|q|0|1")
ShiftFKeyDown("F1")
Check("  누른 채 자동 반복 -> 버림 (다시 안 함·로그 없음)", CallsText() "|" KeyLogs(), "Shift+F1 읽기|")
KeyQueueUp("$+F1 up")
Check("  Shift 누른 채 뗌('$+F1 up') -> 기억 지움 / 다시 누르면 받음", (KeyQ.held.Has("F1") ? 1 : 0), 0)
ShiftFKeyDown("F1")
Check("  뗀 뒤 새 누름 -> 다시 읽기", CallsText(), "Shift+F1 읽기 | Shift+F1 읽기")
Reset(), SetFront := true
ShiftFKeyDown("F2")
Check("Shift+F2 -> 설정 창이 앞이면 막음 (Shift+F2 작업 없음 - 0.6.0 Q5)", CallsText(), "설정 창 앞 - 막음:Shift+F2")
Reset(), SetFront := false
ShiftFKeyDown("F2")
Check("  설정 창이 앞이 아니면 Shift+F2 작업 (mode multi)", CallsText(), "Shift+F2 작업")
Reset(), SetFront := false, IsMacroRunning := true
ShiftFKeyDown("F2")
Check("작업 중 Shift+F2 -> 버림 (줄에 안 담음·로그 한 줄·뗄 때까지 'q')", CallsText() "|" KeyQ.list.Length "|" KeyLogs() "|" KeyQ.held["F2"], "|0|KEY  Shift+F2 버림 - 작업 중|q")
ShiftFKeyDown("F2")
Check("  누른 채 자동 반복은 로그도 없음", KeyLogs(), "KEY  Shift+F2 버림 - 작업 중")
IsMacroRunning := false
ShiftFKeyDown("F2")
Check("  작업이 끝나도 뗄 때까지는 버림 (작업 시작 안 함)", CallsText(), "")
ShiftBlock(setup, k := "F1") {   ; setup 뒤 Shift+키 -> [부른 작업 | 줄 길이 | KEY 로그]
    Reset()
    setup.Call()
    ShiftFKeyDown(k)
    return CallsText() "|" KeyQ.list.Length "|" KeyLogs()
}
Check("팝업 열림 -> 버림", ShiftBlock(() => OpenPopup("symptom", Map())), "|0|KEY  Shift+F1 버림 - 팝업 열림")
SetIsConfirming(v) {
    global IsConfirming
    IsConfirming := v
}
Check("확인창 -> 버림", ShiftBlock(() => SetIsConfirming(true)), "|0|KEY  Shift+F1 버림 - 확인창")
SetIsConfirming(false)
Check("선입력 키가 남음 -> 버림 (남은 키는 그대로)", ShiftBlock(() => KeyQ.list := ["F3"], "F2"), "|1|KEY  Shift+F2 버림 - 선입력 키 남음")
Check("오류 창 -> 버림", ShiftBlock(() => KeyQ.errHold := true), "|0|KEY  Shift+F1 버림 - 오류 창")
Check("작업 시작 중(넣는 중) -> 버림", ShiftBlock(() => KeyQ.starting := 1), "|0|KEY  Shift+F1 버림 - 작업 시작 중")
Reset()
Check("ShiftFKeyBlockWhy 평소 = 빈 값", ShiftFKeyBlockWhy(), "")
; 0.2.0 점검 key-1: Shift를 먼저 떼고 F키를 계속 누름 -> 자동 반복이 수식키 없는 F1·F2로 들어와도 뗄 때까지 버림 (보통 F1 업무예약·콜대기 / F2 복사 길로 가지 않음)
Reset(), KeysDown["F2"] := true
ShiftFKeyDown("F2")
FKeyDown("F2")                                   ; 작업 밖 자동 반복 ($F2)
Check("key-1 Shift+F2 뒤 Shift 먼저 뗀 F2 자동 반복 (작업 밖) -> 버림", CallsText() "|" KeyQ.list.Length, "Shift+F2 작업|0")
Reset(), KeysDown["F1"] := true
ShiftFKeyDown("F1")
FKeyDown("F1")
Check("key-1 Shift+F1 뒤 Shift 먼저 뗀 F1 자동 반복 (작업 밖) -> 업무예약·콜대기(F1 작업)로 안 감", CallsText(), "Shift+F1 읽기")
IsMacroRunning := true
KeyQueueStar("*F1")                              ; 작업 중 자동 반복 (*F1 - Shift는 이미 뗌)
Check("key-1 작업 중 자동 반복(*F1) -> 줄에 안 담음", KeyQ.list.Length "|" KeyQueueText(), "0|")
IsMacroRunning := false, KeysDown["F1"] := false
KeyQueueHeldTick()                               ; 뗌 (30ms 틱 대비)
FKeyDown("F1")
Check("key-1 뗀 뒤 새 F1 -> 지금처럼 F1 작업", CallsText(), "Shift+F1 읽기 | F1 작업")
; 0.2.0 점검 key-3: Shift+F키 누름도 '같은 키 짧게 두 번' 기록에 남김 (같은키간격 안 둘째는 버림)
Reset(), KeyQ.dupMs := 150, PressAt := 900000
KeyQueueDup("Z")                                 ; (앞 시험의 마지막 누름 기록을 다른 키로 비움)
ShiftFKeyDown("F2")
KeyQueueUp("$+F2 up")
PressAt := 900080
FKeyDown("F2")
Check("key-3 Shift+F2 바로 뒤(80ms) 보통 F2 -> 둘째로 버림 (증상 2번으로 담지 않음)", CallsText() "|" KeyQ.list.Length "|" KeyLogs(), "Shift+F2 작업|0|KEY  같은 키 짧게 두 번 - 둘째 F2 버림")
Reset(), KeyQ.dupMs := 150, PressAt := 910000
KeyQueueDup("Z")
ShiftFKeyDown("F1")
KeyQueueUp("$+F1 up")
PressAt := 910060
ShiftFKeyDown("F1")
Check("key-3 Shift+F1 두 번(60ms) -> 둘째 버림 + 로그 + 'q'", CallsText() "|" KeyLogs() "|" KeyQ.held["F1"], "Shift+F1 읽기|KEY  같은 키 짧게 두 번 - 둘째 Shift+F1 버림|q")
KeyQueueUp("$+F1 up")
PressAt := 910500
ShiftFKeyDown("F1")
Check("key-3 간격 넘게(440ms) -> 다시 받음", CallsText(), "Shift+F1 읽기 | Shift+F1 읽기")
; 0.2.0 재점검 keyfix-1: Shift+F2 읽는 동안 튄 F2가 켠 dupBlock이 (작업 끝을 거치지 않는) 시작 전 거절 뒤에도 남아 다음 Shift+F키 작업 중 미리 누른 키를 버리던 것
;  -> 받는 Shift 누름이 dupBlock을 풂
Reset(), KeyQ.dupMs := 150, PressAt := 920000
KeyQueueDup("Z")
GlobalHooks["Shift+F2 작업"] := () => (KeyQueueUp("$+F2 up"), PressAt := 920080, FKeyDown("F2"))   ; Shift+F2 읽는 중(KeyQ.starting 1) 뗀 뒤 튄 F2 -> 같은 키 두 번 -> dupBlock (거절이라 작업 시작·끝 없음)
ShiftFKeyDown("F2")
blockAfterRefuse := KeyQ.dupBlock
GlobalHooks := Map()
KeyQueueUp("$+F2 up"), KeyQueueUp("F2 up")
PressAt := 925000
GlobalHooks["Shift+F2 작업"] := () => (BeginTask("F2 상담입력 1부 (Shift+F2)"), PressAt := 925500, FKeyDown("F1"))   ; 다음 Shift+F2 작업 중 미리 누른 F1
ShiftFKeyDown("F2")
Check("keyfix-1 거절 뒤 남은 dupBlock -> 다음 Shift+F2를 받을 때 풂 -> 그 작업 중 미리 누른 F1은 담김", (blockAfterRefuse ? 1 : 0) "|" KeyQ.dupBlock "|" KeyQueueText(), "1|0|F1")
GlobalHooks := Map(), IsMacroRunning := false
Reset(), PressAt := 0
; 원본 글: +F1·+F2는 #HotIf 없는 전역 (와일드카드 *F1보다 구체적인 단축키가 이김 - hook.cpp 확인, 실행 파일 주석) / 뗌 단축키 / 담는 코드 없음
;  - 0.10.0 (단축키 표): 고정 라벨 대신 KeysPlan이 등록 -> 기본 계획에 전역('' 조건)·T2 누름 + 뗌이 있는지
Check("$+F1·$+F2(누름 T2·뗌)가 기본 등록 계획에 전역(조건 없음)으로", (InStr(KeysPlanSig(KeysPlan(KeysDefaultBind())), "$+F1||shift|SF1|T2 S0`n$+F1 up||up||T1 S0`n$+F2||shift|SF2|T2 S0`n$+F2 up||up||T1 S0`n")) ? 1 : 0, 1)
; 0.2.1 점검 gap-4: Shift+F2 시작 전 거절 두 곳 모두 바로 다음 줄에서 dupBlock을 풂 (거절은 작업 끝을 거치지 않음 - 동작 시험은 t6 FS15·FS16)
f2gap := Body("ProcessStep3_Salesforce(mode := `"`") {"), gapN := 0, gapPos := 1, gapAll := 0
while (gapPos := InStr(f2gap, "KeyQueueCancel(`"Shift+F2 시작 전 거절`", false)", , gapPos)) {
    gapAll++
    gapNl := InStr(f2gap, "`n", , gapPos)
    gapNext := SubStr(f2gap, gapNl + 1, InStr(f2gap, "`n", , gapNl + 1) - gapNl - 1)
    if RegExMatch(gapNext, "^\s*KeyQ\.dupBlock := false")
        gapN++
    gapPos := gapNl
}
Check("gap-4 Shift+F2 시작 전 거절 두 곳 -> 바로 다음 줄 KeyQ.dupBlock := false", gapAll "|" gapN, "2|2")
sfk := Body("ShiftFKeyDown(k, key := `"`") {")   ; (0.10.0: 둘째 인자 = 누른 키 글자)
Check("ShiftFKeyDown은 줄에 담지 않음 (KeyQ.list.Push·KeyQueueTake 없음) / 버리면 'q'", (sfk != "" && !InStr(sfk, "KeyQ.list.Push") && !InStr(sfk, "KeyQueueTake(") && InStr(sfk, "KeyQueueHeld(b, `"q`", key)")) ? 1 : 0, 1)   ; (0.10.0 재점검 rk-2: 누가 남긴 기억인지 key도)
Check("KeyQueueUp('$+F2 up') -> 'F2' 기억 지움 (+ 접두를 뗌)", (KeyQ.held["F2"] := "d", KeyQueueUp("$+F2 up"), KeyQ.held.Has("F2") ? 1 : 0), 0)
; ---------- 0.6.0 F7 = HUD 끄기·켜기 (사용자 2026-11-07): 평소에만 (0.10.0: 조건 HudKeyIdle - 예전 HudF7Idle) ----------
Out("F7) HudKeyIdle - 평소에만 HUD 끄기·켜기 / 담는 때·팝업·누른 채 자동 반복은 그대로")
Reset()
f7 := HudKeyIdle() ? "1" : "0"                         ; 평소
BeginTask("F2 상담입력 1부")
f7 .= HudKeyIdle() ? "1" : "0"                         ; 작업 중 -> *F7이 담음
IsMacroRunning := false, KeyQ.list := ["F1"]
f7 .= HudKeyIdle() ? "1" : "0"                         ; 남은 선입력 키 -> 담음
KeyQ.list := [], OpenPopup("history")
f7 .= HudKeyIdle() ? "1" : "0"                         ; 팝업 열림 -> 팝업 7번
PopupManager.Close(), KeyQ.held["F7"] := "q"
f7 .= HudKeyIdle() ? "1" : "0"                         ; 받은 누름을 누른 채 -> 자동 반복은 KeyHeldQIdle이 버림
KeyQ.held := Map(), IsConfirming := true
f7 .= HudKeyIdle() ? "1" : "0"                         ; 확인창 (작업 밖) -> HUD 끄기·켜기는 그대로 받음 (크롬 캐럿 브라우징으로 가지 않게)
Check("HudKeyIdle: 평소 1 / 작업 중 0 / 남은 키 0 / 팝업 0 / 누른 채 0 / 확인창(작업 밖) 1", f7, "100001")
Reset()
; ---------- 20) 0.10.0 단축키 표 (사용자 2026-11-10 '모든 단축키를 바꿀 수 있게' · '원래 키는 다른 프로그램에' · '팝업 번호 키도') ----------
Out("20) 0.10.0 단축키 표 - 검사·등록 계획·옮긴 키·맞바꿈·팝업 번호 키·안내 글")
KB(pairs*) {   ; 기본 표 + 바꾼 것 (KB("J2", "^F2", …))
    m := KeysDefaultBind()
    Loop pairs.Length // 2
        m[pairs[2 * A_Index - 1]] := pairs[2 * A_Index]
    return m
}
DigitBind() {   ; 팝업 번호 키 = 숫자 1~9·0·-·= (설정 창 '숫자 1~0·-·=로')
    m := KeysDefaultBind()
    for i, k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]
        m["P" i] := k
    return m
}
ErrMsgs(b) {
    s := ""
    for e in KeyBindCheck(b)
        s .= ((s != "") ? " / " : "") e.id ":" e.msg
    return s
}
Reset()
Check("기본 표 = 모두 기본값 (KeyTbl.def) · 검사 통과 · 이름 F1·Shift+F1·Alt+Q·`·Esc", (KeyTbl.def ? 1 : 0) "|" KeyBindCheck(KeysDefaultBind()).Length "|" KeyLabel("F1") "·" KeyLabel("+F1") "·" KeyLabel("!q") "·" KeyLabel("SC029") "·" KeyLabel("Esc"), "1|0|F1·Shift+F1·Alt+Q·``·Esc")
Check("검사: 기능 키 겹침", ErrMsgs(KB("J2", "F1")), "J2:F2 작업 F1 - F1 작업 키와 같음")
Check("검사: 팝업 번호 키끼리 겹침", ErrMsgs(KB("P2", "F1")), "P2:팝업 2번 F1 - 팝업 1번 키와 같음")
Check("검사: 팝업 번호 키 = 비상 중지 키 -> 막음 (사용자 2026-11-10)", ErrMsgs(KB("STOP", "F9")), "P9:팝업 9번 F9 - 비상 중지 키와 같음")
Check("검사: 팝업 번호 키 = 작업·HUD·일시정지·다시 불러오기 키 -> 됨 (기본값 F1~F4·F7·F8·F12와 같은 규칙)", ErrMsgs(KB("J1", "F5", "HUD", "F6")), "")
Check("검사: 막는 키 (Alt+F4·Ctrl+F5·Shift+Q·Esc 보조키)", ErrMsgs(KB("J1", "!F4")) " # " ErrMsgs(KB("J2", "^F5")) " # " ErrMsgs(KB("REG", "+q")) " # " ErrMsgs(KB("STOP", "^Esc"))
    , "J1:F1 작업 - Alt+F4 = 창 닫기 # J2:F2 작업 - Ctrl+F5 = 새로고침 # REG:창 등록 메뉴 - Shift+Q = 글자가 입력됨 # STOP:비상 중지 - Esc는 보조키 없이")
Check("검사: 고를 수 없는 키 (작업에 Q · 팝업 번호에 보조키 · 글자 키)", ErrMsgs(KB("J1", "!q")) " # " ErrMsgs(KB("P1", "^1")) " # " ErrMsgs(KB("J1", "^a"))
    , "J1:F1 작업 - 고를 수 없는 키 # P1:팝업 1번 - 고를 수 없는 키 # J1:F1 작업 - 고를 수 없는 키")
LogLines := []
b := KeysFromOpt(Map("키_F2작업", "F1"))
Check("[옵션] 표가 겹치면 모두 기본값 + 까닭은 KeyTbl.badOpt (로그·화면 안내는 KeysApply가 - 점검 gap-2·set-3)", b["J2"] "|" KeyLogs() "|" KeyTbl.badOpt, "F2||F2 작업 F1 - F1 작업 키와 같음")
KeyTbl.badOpt := ""
b := KeysFromOpt(Map("키_F2작업", "^F2", "키_팝업1", "1"))
Check("[옵션] 맞는 표는 그대로", b["J2"] "|" b["P1"] "|" b["J1"], "^F2|1|F1")
Check("바꾼 키 글 (로그 'KEY  단축키 적용')", KeysChangedText(KB("J2", "^F2", "P1", "1")) " # " KeysChangedText(KeysDefaultBind()), "F2 작업 Ctrl+F2 · 팝업 1번 1 # 없음")
; 옮긴 작업 키
sig := KeysPlanSig(KeysPlan(KB("J2", "^F2")))
Check("F2 작업 -> Ctrl+F2: 계획에 $^F2 전역 T2 + 뗌 / F2는 팝업 번호만 (누른 채 버림·팝업·뗌 2 - 0.9.0 F6 꼴) / F2 전역 없음 (평소엔 다른 프로그램으로)"
    , (InStr(sig, "$^F2||job|J2|T2 S0`n$^F2 up||up||T1 S0`n") && InStr(sig, "$F2|idleq|drop||T1 S0`n$F2|popup|pop||T1 S0`n$F2 up|heldq|poprel||T1 S0`n$F2 up|pendup|poprel||T1 S0`n") && !InStr(sig, "$F2||")) ? 1 : 0, 1)
Reset(), KeysSet(KB("J2", "^F2"))
FKeyDown("^F2")
Check("옮긴 키 Ctrl+F2 (작업 밖) -> F2 작업 / 누른 채 기억은 바탕 키 F2 'q' (보조키 키 - Shift+F1과 같게)", CallsText() "|" KeyQ.held["F2"], "F2 작업|q")
Reset(), KeysSet(KB("J2", "^F2"))
Check("  작업을 옮긴 F2 -> 작업 키 표에 없음 (KeyGlobalAction 거짓)", (KeyGlobalAction("F2") ? 1 : 0) "|" CallsText(), "0|")
BeginTask("F1 고객정보 추출")
FKeyDown("^F2")
Check("  작업 중 Ctrl+F2 -> 줄에 담음 (화면 이름 Ctrl+F2)", KeyQueueText() "|" KeyLogs(), "Ctrl+F2|KEY  담음 Ctrl+F2 (줄: Ctrl+F2)")
EndMacro("완료")
KeyQueueTick()
Check("  앞 작업 끝 -> 꺼내서 작업 키 표로 F2 작업 (로그 'F2 작업')", CallsText() "|" (InStr(KeyLogs(), "KEY  꺼냄 Ctrl+F2 -> F2 작업") ? 1 : 0), "F2 작업|1")
Reset(), KeysSet(KB("J2", "^F2"))
BeginTask("F2 상담입력 1부")
FKeyDown("^F2")
EndMacro("완료(증상 선택 팝업으로)")
OpenPopup("symptom", Map("F2", Pick("증상", "F2")))
KeyQueueTick()
Check("  담긴 Ctrl+F2를 꺼낼 때 흐름 팝업이 열려 있음 -> 팝업 번호 표에 없어 취소 (증상 2번으로 넣지 않음)", CallsText() "|" KeyQ.list.Length "|" (InStr(KeyLogs(), "선입력 취소 - Ctrl+F2 - 증상 팝업에 없는 키") ? 1 : 0), "|0|1")
Reset(), KeysSet(KB("J2", "^F2"))
OpenPopup("symptom", Map("F2", Pick("증상", "F2")))
KeysDown["F2"] := true
PopupFKey("F2")                                  ; (KeysPlan '$F2 popup pop' 변형이 부르는 길)
KeysDown["F2"] := false
Check("  작업을 옮긴 F2를 팝업에서 누름 -> 팝업 2번 그대로", CallsText(), "증상:F2")
; 맞바꿈
Reset(), KeysSet(KB("J1", "F2", "J2", "F1"))
KeyGlobalAction("F1"), KeyGlobalAction("F2")
Check("맞바꿈 F1↔F2: F1 -> F2 작업 / F2 -> F1 작업", CallsText(), "F2 작업 | F1 작업")
sig := KeysPlanSig(KeysPlan(KB("J1", "F2", "J2", "F1")))
Check("  맞바꾼 계획: $F1 = J2 · $F2 = J1 (팝업 번호는 그 단축키가 함 - 따로 등록 없음)", (InStr(sig, "$F2||job|J1|T2 S0") && InStr(sig, "$F1||job|J2|T2 S0") && !InStr(sig, "|idleq|")) ? 1 : 0, 1)
Reset(), KeysSet(KB("J1", "F2", "J2", "F1"))
KeyQ.list := ["F2", "F3"]
KeyQueueOnEnd("F1 고객정보 추출", "완료")
Check("  'F1 뒤 F1' 취소는 F1 작업 키(이제 F2)로 봄", KeyQ.list.Length "|" (InStr(KeyLogs(), "선입력 취소 - F1 뒤 F1") ? 1 : 0), "0|1")
; 팝업 번호 키 = 숫자
Check("숫자 팝업 번호 키: 검사 통과", KeyBindCheck(DigitBind()).Length, 0)
sig := KeysPlanSig(KeysPlan(DigitBind()))
Check("  계획: $1 누른 채 버림·팝업·담는 때 + 뗌 3 / F1~F4는 작업 그대로 (팝업 변형 없음)"
    , (InStr(sig, "$1|idleq|drop||T1 S0`n$1|popup|pop||T1 S0`n$1|cap|take||T1 S0`n$1 up|heldq|poprel||T1 S0`n$1 up|pendup|poprel||T1 S0`n$1 up|cap|up||T1 S0`n") && InStr(sig, "$=|cap|take") && InStr(sig, "$F1||job|J1|T2 S0") && !InStr(sig, "$F1|popup")) ? 1 : 0, 1)
Reset(), KeysSet(DigitBind())
OpenPopup("history", Map("F1", Pick("이력셋", "F1"), "F12", Pick("이력셋", "F12")))
hk1 := PopupManager.HandleKey("F1")
Check("  팝업 열림: F1은 이제 번호 키가 아님 -> 고르지 않음", (hk1 ? 1 : 0) "|" CallsText(), "0|")
PopupManager.HandleKey("=")
Check("  '=' -> 12번 줄", CallsText(), "이력셋:F12")
Reset(), KeysSet(DigitBind())
BeginTask("F2 상담입력 1부")
KeyQueueTake("3")                                ; (KeysPlan '$3 cap take')
KeyQueueStar("*F5")                              ; F5는 이제 역할 없음 -> 흡수만
Check("  작업 중 숫자 3 -> 담음 / F5 -> 담지 않음", KeyQueueText(), "3")
EndMacro("완료(증상 선택 팝업으로)")
OpenPopup("symptom", Map("F3", Pick("증상", "F3")))
KeyQueueTick()
Check("  팝업이 뜨면 숫자 3 -> 증상 3번", CallsText(), "증상:F3")
; 예전 고정 단축키 몸통 (기본 키 / 바꾼 키)
Reset(), IsMacroRunning := true
ReloadKeyDown("F12")
Check("다시 불러오기 키 (기본 F12): 작업 중 -> 비상 중지:F12", CallsText(), "비상 중지:F12")
Reset(), IsMacroRunning := true
ReloadPopupKeyDown("F12")
Check("  팝업 열림 쪽: 작업 중 -> 비상 중지:F12(팝업 열림)", CallsText(), "비상 중지:F12(팝업 열림)")
Reset()
OpenPopup("history", Map("F12", Pick("이력셋", "F12")))
ReloadPopupKeyDown("F12")
Check("  팝업 열림·작업 밖 -> 팝업 12번", CallsText(), "이력셋:F12")
Reset(), KeysSet(DigitBind())
OpenPopup("history", Map("F12", Pick("이력셋", "F12")))
ReloadPopupKeyDown("F12")
Check("  팝업 번호를 숫자로 옮긴 뒤 F12 (번호 아님) -> 팝업에서 아무 일 없음 (새로고침 안 함)", CallsText() "|" (PopupManager.IsOpen ? 1 : 0), "|1")
Reset()
PopupManager.ActionKey := "F12", KeyQ.held["F12"] := "d"
ReloadKeyUp("F12")
Check("  다시 불러오기 키 뗌 -> 기억·'고른 키' 지움 (0.9.0 $F12 up)", (KeyQ.held.Has("F12") ? 1 : 0) "|" PopupManager.ActionKey, "0|")
Reset()
OpenPopup("tilde", Map("F8", Pick("물결", "F8")))
PauseKeyDown("F8")
Check("일시정지 키 (기본 F8): 팝업 열림 -> 팝업 8번", CallsText(), "물결:F8")
Reset(), KeysSet(KB("PAUSE", "^F9"))
OpenPopup("tilde", Map("F8", Pick("물결", "F8")))
PauseKeyDown("^F9")
Check("  옮긴 일시정지 키 Ctrl+F9: 팝업 열림 -> 아무 일 없음 (팝업 번호 아님 - 일시정지하지 않음)", CallsText() "|" KeyQ.list.Length "|" (PopupManager.IsOpen ? 1 : 0), "|0|1")
Reset(), KeysSet(KB("SF1", "^F9"))
ShiftFKeyDown("F1", "^F9")
Check("옮긴 Shift+F1 키 Ctrl+F9 -> 읽기 + 바탕 키 F9 'q' / F1은 기억 안 함", CallsText() "|" KeyQ.held["F9"] "|" (KeyQ.held.Has("F1") ? 1 : 0), "Shift+F1 읽기|q|0")
Reset(), KeysSet(KB("SF1", "^F9")), IsMacroRunning := true
ShiftFKeyDown("F1", "^F9")
Check("  작업 중 -> 버림 (로그 이름 Ctrl+F9)", KeyLogs(), "KEY  Ctrl+F9 버림 - 작업 중")
Reset(), KeysSet(KB("STOP", "F10")), IsMacroRunning := true
StopKeyDown("F10")
Check("옮긴 비상 중지 키 F10: 작업 중 -> 비상 중지:F10", CallsText(), "비상 중지:F10")
Reset(), KeysSet(KB("STOP", "F10")), SetFront := true
OpenPopup("history", Map())
StopPopupKeyDown("F10")
Check("  설정 창이 앞 + 팝업: 바꾼 키는 설정 창 [취소]를 하지 않음 (창 [취소]는 Esc 그대로)", CallsText() "|" (PopupManager.IsOpen ? 1 : 0), "|1")
SetFront := false
StopPopupKeyDown("F10")
Check("  설정 창이 앞이 아니면 바꾼 키로 팝업 취소", (PopupManager.IsOpen ? 1 : 0), 0)
Reset(), KeyQ.held["F9"] := "q"
Check("HudKeyIdle(단축키 이름) -> 그 키의 'q'를 봄 / 이름 없으면 표의 HUD 키(F7)", (HudKeyIdle("$^F9") ? 1 : 0) (HudKeyIdle("$F7") ? 1 : 0) (HudKeyIdle() ? 1 : 0), "011")
Check("KeyCondFn: 조건 이름 -> 같은 함수 (끌 때 같은 변형을 찾음) / 전역 = 빈 값", (KeyCondFn("popup") == KeyCondFn("popup") && KeyCondFn("") == "" && KeyCondFn("idleq") == KeyHeldQIdle && KeyCondFn("hud") == HudKeyIdle) ? 1 : 0, 1)
Check("KeyBase: '$+F1 up'·'~*Esc'·'!q'·'$='·'$^!F5'", KeyBase("$+F1 up") "·" KeyBase("~*Esc") "·" KeyBase("!q") "·" KeyBase("$=") "·" KeyBase("$^!F5"), "F1·Esc·q·=·F5")
; 안내 글 바꿔 끼우기
Reset()
Check("KeyText 기본값 -> 글 그대로", KeyText("Alt+Q [F1]로 등록한 뒤 F1 · 추천 메뉴(F1~F4) · Esc 두 번 · 물결(~) 메뉴 [F9]"), "Alt+Q [F1]로 등록한 뒤 F1 · 추천 메뉴(F1~F4) · Esc 두 번 · 물결(~) 메뉴 [F9]")
b := DigitBind(), b["J1"] := "^F1", b["REG"] := "^F9", b["STOP"] := "F10", b["TILDE"] := "^F11", b["HUD"] := "+F7", b["PAUSE"] := "^F8", b["RELOAD"] := "^F12", b["SF2"] := "!F2"
Check("  (시험 표 검사 통과)", ErrMsgs(b), "")
KeysSet(b)
Check("KeyText 바꾼 키: 할 일·범위·대괄호·물결·Esc·F7·F8·F12·Shift+F2 (바꾸지 않은 F3·F4는 그대로)"
    , KeyText("소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1 / 추천 메뉴(F1~F4) / 물결(~) 메뉴 [F9] / (F7: 켜기) / (F8: 다시 켜기 / Esc 두 번: 취소) / F12 / 이력셋은 F4 / Shift+F2 / F3 팝업 [F2]·[F4] / [F1 ~ F9] 선택 / [F1 / F2 / F3]")
    , "소프트폰 창을 누르고 Ctrl+F9 → [2]로 등록한 뒤 Ctrl+F1 / 추천 메뉴(1~4) / Ctrl+F11 메뉴 [9] / (Shift+F7: 켜기) / (Ctrl+F8: 다시 켜기 / F10 두 번: 취소) / Ctrl+F12 / 이력셋은 F4 / Alt+F2 / F3 팝업 [2]·[4] / [1 ~ 9] 선택 / [1 / 2 / 3]")
Check("  툴팁 머리 [F1]은 작업 이름이라 그대로 (skipHead)", KeyText("📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)", true), "📞 [F1] 콜대기 중 (Ctrl+F1: 기록 / F10 두 번: 취소)")
Check("  이미 바꾼 이름 'Ctrl+F2' 안의 F2는 바꾸지 않음 · '물결 키 메뉴로'", KeyText("Ctrl+F2 · 물결 키 메뉴로"), "Ctrl+F2 · Ctrl+F11 메뉴로")
; ---------- 21) 0.10.0 점검 고침 (2026-11-10) - '어느 변형이 받는지' 흉내 (key-1·2·3·4) / KeysApply (set-3·4) ----------
Out("21) 점검 고침 - 변형 고르기 흉내(AHK 규칙: 맞는 비전역 변형 중 먼저 만든 것 · 전역은 맨 나중 · 없으면 *키) / KeysApply 가짜 등록")
; 고정 라벨 (원본 차례 - 아래 '원본 글' 확인이 같은지 봄): $F5~$F11(F8 빼고) 누른 채 버림 -> 팝업(KeyFixedPopup) / 뗌: KeyHeldQ -> (F5 팝업 KeyQueueUp · F6~ KeyFixedPend) / *F1~*F12 담는 때
StaticVariants(name) {
    arr := [], k := KeyBase(name), up := InStr(name, " up") > 0
    if (SubStr(name, 1, 1) == "*") {
        if RegExMatch(k, "^F([1-9]|1[0-2])$")
            arr.Push({ c: (hk) => KeyQueueCapturing(), h: up ? "고정:KeyQueueUp" : "고정:KeyQueueStar" })
        return arr
    }
    if (SubStr(name, 1, 1) != "$" || !RegExMatch(SubStr(name, 2), "^F([5-9]|1[01])( up)?$") || k == "F8")
        return arr
    if (!up) {
        arr.Push({ c: KeyHeldQIdle, h: "고정:drop" })
        arr.Push({ c: KeyFixedPopup, h: (k == "F5") ? "고정:FKeyDown" : "고정:PopupFKey" })
    } else {
        arr.Push({ c: KeyHeldQ, h: (k == "F5") ? "고정:KeyQueueUp" : "고정:poprel" })
        arr.Push({ c: (k == "F5") ? KeyFixedPopup : KeyFixedPend, h: (k == "F5") ? "고정:KeyQueueUp" : "고정:poprel" })
    }
    return arr
}
; 단축키 이름 하나 -> 받는 변형 ("" = 아무 변형도 안 맞음) / 같은 이름·같은 조건의 Hotkey()는 같은 변형 (나중 콜백)
VariantFor(name) {
    for v in StaticVariants(name)
        if v.c.Call(name)
            return { h: v.h, e: 0 }
    plan := KeysPlan(KeyTbl.bind), glob := 0
    for e in plan {
        if (e.name != name)
            continue
        if (e.cond == "") {
            glob := e
            continue
        }
        if KeyCondFn(e.cond).Call(name) {
            last := e
            for e2 in plan
                if (e2.name == name && e2.cond == e.cond)
                    last := e2
            return { h: last.h, e: last }
        }
    }
    return IsObject(glob) ? { h: glob.h, e: glob } : { h: "", e: 0 }
}
; 키 누름 (mods = "^"·"+" 등 보조키 글자, base = 바탕 키) -> 받는 변형: 보조키 그대로인 이름 먼저, 안 맞으면 와일드카드 '*키' (0.9.0 F5~F11 담기와 같은 길)
WhoPress(mods, base, up := false) {
    tail := up ? " up" : ""
    v := VariantFor(((base == "Esc" && mods == "") ? "" : "$") mods base tail)
    if (v.h != "")
        return v
    v := VariantFor("*" base tail)
    if (v.h == "" && base == "Esc")
        v := VariantFor("~*Esc" tail)
    return v
}
; 받은 변형을 실제로 부름 (고정 = 그 라벨 몸통 / 표 = KeyCb)
FirePress(mods, base, up := false) {
    v := WhoPress(mods, base, up), nm := (up ? "$" base " up" : "$" base)
    switch v.h {
        case "고정:FKeyDown":    FKeyDown(base)
        case "고정:PopupFKey":   PopupFKey(base)
        case "고정:KeyQueueUp":  KeyQueueUp(nm)
        case "고정:poprel":      PopupFKey("", false, true, nm)
        case "고정:KeyQueueStar": KeyQueueStar("*" base)
        case "고정:drop", "":    return v.h
        default:                 KeyCb(v.e).Call(v.e.name)
    }
    return v.h
}
srcV := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("원본 글: 고정 라벨이 흉내와 같음 (#HotIf KeyHeldQIdle $F5~$F11 · #HotIf KeyFixedPopup() $F5 FKeyDown·$F6~$F11 PopupFKey · #HotIf KeyFixedPend() 뗌)"
    , (InStr(srcV, "#HotIf KeyHeldQIdle()`n$F5::`n$F6::`n$F7::`n$F9::`n$F10::`n$F11:: return`n") && RegExMatch(srcV, "\n#HotIf KeyFixedPopup\(\)[^\n]*\n\$F5:: FKeyDown\(`"F5`"\)[^\n]*\n\$F5 up:: KeyQueueUp\(`"F5`"\)\n\$F6::  PopupFKey\(`"F6`"\)\n\$F7::  PopupFKey\(`"F7`"\)\n\$F9::  PopupFKey\(`"F9`"\)\n\$F10:: PopupFKey\(`"F10`"\)\n\$F11:: PopupFKey\(`"F11`"\)\n")
       && RegExMatch(srcV, "\n#HotIf KeyFixedPend\(\)[^\n]*\n\$F6 up::\n\$F7 up::\n\$F9 up::\n\$F10 up::\n\$F11 up:: PopupFKey\(`"`", false, true\)\n#HotIf\n")) ? 1 : 0, 1)
; 기본값 (0.9.0과 같은지)
Reset()
OpenPopup("history", Map("F6", Pick("이력셋", "F6")))
dv := WhoPress("", "F6").h " · " WhoPress("", "F12").h " · " WhoPress("", "Esc").h " · " WhoPress("", "F1").h
PopupManager.Close()
BeginTask("F2 상담입력 1부")
dv .= " · " WhoPress("", "F6").h " · " WhoPress("^", "F6").h " · " WhoPress("", "F12").h " · " WhoPress("^", "Esc").h
IsMacroRunning := false
dv .= " · " WhoPress("", "F6").h " · " WhoPress("", "F7").h
Check("기본값 변형: 팝업 F6 고정·F12 reloadpop·Esc stoppop·F1 job / 담는 때 F6·Ctrl+F6 *F6·F12 reload·Ctrl+Esc ~*Esc / 평소 F6 없음(다른 프로그램)·F7 HUD"
    , dv, "고정:PopupFKey · reloadpop · stoppop · job · 고정:KeyQueueStar · 고정:KeyQueueStar · reload · stop ·  · hud")
; key-1: 비상 중지 키를 F11로 + 팝업 번호 숫자 -> 팝업이 떠 있어도 비상 중지 키가 받음
b := DigitBind(), b["STOP"] := "F11"
Reset(), KeysSet(b)
OpenPopup("history", Map("F1", Pick("이력셋", "F1")))
k1 := FirePress("", "F11")
Check("key-1 비상 중지 F11 (숫자 팝업): 팝업 열림 -> stoppop 변형이 받아 팝업 닫힘 (예전: 고정 PopupFKey가 먹음)", k1 "|" (PopupManager.IsOpen ? 1 : 0), "stoppop|0")
Reset(), KeysSet(b)
OpenPopup("history", Map("F1", Pick("이력셋", "F1"))), BeginTask("이력셋 붙여넣기")
k1 := FirePress("", "F11")
Check("  작업 중 + 팝업 열림 -> 비상 중지 (선입력 줄에 담지 않음)", k1 "|" CallsText() "|" KeyQ.list.Length, "stoppop|비상 중지:F11(팝업 열림)|0")
; key-4: 보조키가 함께 눌린 순간 (담는 때 = 고정 *F11 -> KeyQueueStar가 비상 중지로 / 평소 = 표 '*F11' 전역)
Reset(), KeysSet(b), BeginTask("F2 상담입력 1부")
k4 := FirePress("^", "F11")
Check("key-4 비상 중지 F11 + Ctrl (작업 중): 고정 *F11 -> KeyQueueStar -> 비상 중지", k4 "|" CallsText(), "고정:KeyQueueStar|비상 중지:F11")
Reset(), KeysSet(b), IsWaitingCall := false
Check("  재점검 rk-1: 평소 Ctrl+F11 -> HK가 받지 않음 (전역 '*F11' 변형을 뺌 - Alt+F4·Ctrl+F4 등 평소 조합은 다른 프로그램으로, 0.9.0 '~*Esc'처럼)", WhoPress("^", "F11").h, "")
; key-2: 다시 불러오기 키를 F11로 (팝업 11번도 F11) -> 11번을 고른 뒤 떼면 ReloadKeyUp이 '고른 키'를 지움 -> 작업 중 다시 누르면 비상 중지
Reset(), KeysSet(KB("RELOAD", "F11"))
KeysDown["F11"] := true
OpenPopup("history", Map("F11", () => (BeginTask("이력셋 붙여넣기"), KeysDown["F11"] := false, Act("뗌:" FirePress("", "F11", true)), KeysDown["F11"] := true, Act("다시:" FirePress("", "F11")))))
k2 := FirePress("", "F11")
Check("key-2 다시 불러오기 F11: 팝업 11번 고름(reloadpop) -> 작업 중 뗌(reloadup) -> 다시 누름(reload) = 비상 중지", k2 "|" CallsText(), "reloadpop|뗌:reloadup | 비상 중지:F11 | 다시:reload")
KeysDown["F11"] := false
; key-3: 창 등록 키를 F10으로 (숫자 팝업) -> 창 등록 메뉴가 떠 있을 때 F10 = 창 등록 키 (메뉴 닫기·바꾸기 - LockTargetChrome)
b := DigitBind(), b["REG"] := "F10"
Reset(), KeysSet(b)
OpenPopup("winlock", Map("F1", Pick("창 등록", "F1")))
Check("key-3 창 등록 F10 (숫자 팝업): 팝업 열림 -> reg 변형 (고정 PopupFKey가 먹지 않음)", WhoPress("", "F10").h, "reg")
b := DigitBind(), b["REG"] := "F3", b["J3"] := "^F3"
Reset(), KeysSet(b)
OpenPopup("winlock", Map("F1", Pick("창 등록", "F1")))
Check("  창 등록 F3 (F3 작업은 Ctrl+F3): 팝업 열림 -> reg (KeysPlan '팝업 열림 흡수'가 먼저 받지 않음)", WhoPress("", "F3").h, "reg")
b := DigitBind(), b["HUD"] := "F1", b["J1"] := "^F1"
Reset(), KeysSet(b)
OpenPopup("history", Map())
hv := WhoPress("", "F1").h
PopupManager.Close()
Check("  HUD 키 F1 (팝업 번호 아님): 팝업 열림 -> 흡수(drop) / 평소 -> hud (HUD는 평소에만이라 팝업 동안 흡수는 남김)", hv "|" WhoPress("", "F1").h, "drop|hud")
; KeysApply (가짜 Hotkey·HotIf) - 끄기·켜기·같은 계획 건너뜀·실패하면 기본 키로·화면 안내 (점검 set-3·4)
global HkCalls := [], HkFail := Map(), HkCond := ""
FakeHotIf(c := "") {
    global HkCond
    HkCond := IsObject(c) ? c.Name : c
}
FakeHotkey(name, cb := "", opt := "") {
    global HkCalls, HkFail
    HkCalls.Push(name "|" (IsObject(cb) ? "on" : cb) "|" HkCond)
    if (IsObject(cb) && HkFail.Has(name))
        throw Error("가짜 실패")
}
HkCount(kind) {
    n := 0
    for c in HkCalls
        n += (StrSplit(c, "|")[2] == kind) ? 1 : 0
    return n
}
Reset(), KeyTbl.reg := [], KeyTbl.sig := "", KeyTbl.note := "", HkCalls := []
KeysApply(KeysDefaultBind())
nPlan := KeysPlan(KeysDefaultBind()).Length
Check("KeysApply 기본 표: 계획 줄 수만큼 켬 · 등록 기억 · 안내 없음", HkCount("on") "|" KeyTbl.reg.Length "|" KeyTbl.note "|" (nPlan == 50 ? 1 : 0), nPlan "|" nPlan "||1")
HkCalls := []
KeysApply(KeysDefaultBind())
Check("  같은 계획 -> 다시 등록하지 않음", HkCalls.Length, 0)
KeysApply(KB("J2", "^F2"))
Check("  바꾼 표 -> 앞 등록을 모두 끄고 새 계획을 켬", HkCount("Off") "|" HkCount("on") "|" KeyTbl.bind["J2"], nPlan "|" KeysPlan(KB("J2", "^F2")).Length "|^F2")
LogLines := [], HkCalls := [], HkFail := Map("$^F3", 1)
KeysApply(KB("J3", "^F3"))
Check("  바꾼 표의 등록 실패 -> 기본 표로 다시 등록 · 안내 '기본 키로' · 로그 (점검 set-3)", KeyTbl.bind["J3"] "|" KeyTbl.note "|" (InStr(KeyLogs(), "KEY  단축키 등록 실패 $^F3 - 가짜 실패") ? 1 : 0) "|" (KeyTbl.sig == KeysPlanSig(KeysPlan(KeysDefaultBind())) ? 1 : 0), "F3|단축키 등록 실패 - 기본 키로|1|1")
Check("  KeysNoteTake: 한 번 꺼내면 지움", KeysNoteTake() "#" KeysNoteTake(), " · ⚠️ 단축키 등록 실패 - 기본 키로 (설정 창 단축키 탭)#")
HkFail := Map(), LogLines := []
KeysApply(KeysFromOpt(Map("키_F2작업", "F1")))
Check("  [옵션] 표가 겹침 -> 기본 표 + 로그 한 줄 + 안내 (실사용판은 로그가 없어 안내만)", KeyTbl.bind["J2"] "|" KeyTbl.note "|" KeyLogs(), "F2|단축키 설정이 맞지 않아 기본 키로|KEY  단축키 설정이 맞지 않아 기본값으로 - F2 작업 F1 - F1 작업 키와 같음")
KeyTbl.note := "", KeyTbl.reg := [], KeyTbl.sig := ""
; 진짜 Hotkey()로 계획의 이름·옵션·조건을 등록해 봄 ('Off'로 만듦 - 키를 잡지 않음, 개발 PC 2026-11-10)
bad := "", nAll := 0
for bb in [KeysDefaultBind(), DigitBind(), KB("J1", "^F1", "J2", "!F2", "J3", "+F3", "J4", "^!F4", "SF1", "^+F1", "SF2", "!+F2", "REG", "^F9", "TILDE", "!SC029", "HUD", "F6", "PAUSE", "^F8", "RELOAD", "F11", "STOP", "F10")] {
    for e in KeysPlan(bb) {
        nAll++
        try {
            HotIf(KeyCondFn(e.cond))
            Hotkey(e.name, (*) => 0, e.opt " B0 P0 I0 Off")
        } catch Any as err
            bad .= e.name "(" err.Message ") "
    }
}
HotIf()
Check("진짜 Hotkey(): 세 표의 계획 " nAll "줄을 'Off'로 등록 -> 오류 없음 (이름 *F10·$^!F4·$!SC029 등)", "[" Trim(bad) "]", "[]")
; 안내 글 바꿔 끼우기 점검 고침 - 범위(txt-5)·조사(txt-11)·한 번만(txt-1)
Reset(), KeysSet(DigitBind())
Check("txt-5 범위: 숫자 팝업 -> '[1 ~ 9·0·-]'·'(1~9·0·-·=)'·'(1~4)'", KeyText("[F1 ~ F11] 선택 · (F1~F12) · (F1~F4)"), "[1 ~ 9·0·-] 선택 · (1~9·0·-·=) · (1~4)")
b := KeysDefaultBind(), b["P9"] := "9"
KeysSet(b)
Check("  9번만 바꿈 -> '[F1 ~ F8·9]' (가운데 F키가 보이게) · 바꾸지 않은 범위는 그대로", KeyText("[F1 ~ F9] 선택 · (F1~F4)"), "[F1 ~ F8·9] 선택 · (F1~F4)")
b := KeysDefaultBind(), b["J3"] := "F1", b["J1"] := "^F1", b["J4"] := "^F6", b["HUD"] := "^F7"
KeysSet(b)
Check("txt-11 조사: 'F3를'->'F1을' · 'F3가'->'F1이' · 'F4로'->'Ctrl+F6으로' · 'F7가'->'Ctrl+F7이' · 바꾸지 않은 'F2를'은 그대로"
    , KeyText("F3를 다시 · F3가 입력 · 이력셋은 F4로 · F7가 · F2를"), "F1을 다시 · F1이 입력 · 이력셋은 Ctrl+F6으로 · Ctrl+F7이 · F2를")
b := KeysDefaultBind(), b["J1"] := "F2", b["J2"] := "F1"
KeysSet(b)
once := KeyText("확인한 뒤 F1")
Check("txt-1 맞바꿈 F1↔F2: 한 번 바꾸면 'F2' (두 번 바꾸면 'F1'로 되돌아감 - 그래서 멈춤 툴팁은 keyed)", once "|" KeyText(once), "확인한 뒤 F2|확인한 뒤 F1")
; 0.10.0 Shift+F4 재통화 이력셋 (사용자 2026-11-10) - Shift+F1·Shift+F2와 같은 입구 (작업 중·팝업·확인창은 버림 - 선입력에 담지 않음)
Reset(), SetFront := false
ShiftFKeyDown("F4")
Check("Shift+F4 재통화 (기본 +F4): 작업 밖 -> 재통화 이력셋 팝업 · 'q' 기억", CallsText() "|" KeyQ.held["F4"], "Shift+F4 재통화|q")
Reset(), IsMacroRunning := true
ShiftFKeyDown("F4")
Check("  작업 중 -> 버림 (선입력에 담지 않음)", CallsText() "|" KeyQ.list.Length "|" KeyLogs(), "|0|KEY  Shift+F4 버림 - 작업 중")
Reset(), OpenPopup("symptom", Map())
ShiftFKeyDown("F4")
Check("  팝업 열림 -> 버림", KeyLogs(), "KEY  Shift+F4 버림 - 팝업 열림")
Reset(), SetFront := true
ShiftFKeyDown("F4")
Check("  설정 창이 앞 -> 막음", CallsText(), "설정 창 앞 - 막음:Shift+F4")
SetFront := false
Reset()
Check("  키 표 기본값·이름·변형 (평소 Shift+F4 -> shift 변형)", KeyTbl.bind["SF4"] "|" KeyLabel(KeyTbl.bind["SF4"]) "|" KeyAct("SF4").name "|" WhoPress("+", "F4").h, "+F4|Shift+F4|Shift+F4 (재통화)|shift")
; 재점검 고침 (2026-11-10) - rk-1 ②·rk-2·rk-3·rk-4·rk-5·rt-2
b := DigitBind(), b["STOP"] := "F11", b["J2"] := "^F11"
Reset(), KeysSet(b), IsMacroRunning := true
KeyQueueHeld("F11", "q", "^F11")
StopKeyDown("F11")
Check("rk-3 비상 중지 F11 + F2 작업 Ctrl+F11: Ctrl을 먼저 떼고 누른 F11 자동 반복('q' - 남긴 키 ^F11) -> 비상 중지 아님", CallsText(), "")
b := DigitBind(), b["RELOAD"] := "F11", b["J2"] := "^F11"
Reset(), KeysSet(b), IsMacroRunning := true
KeyQueueHeld("F11", "q", "^F11")
ReloadKeyDown("F11")
Check("  다시 불러오기 F11도 같음 (작업 중 갈래)", CallsText(), "")
b := DigitBind(), b["REG"] := "F2", b["J2"] := "^F2"
Reset(), KeysSet(b)
KeyQueueHeld("F2", "q", "+F2")
r2 := KeyCb({ h: "reg", k: "F2", a: "", name: "$F2" }).Call("$F2")
Check("rk-2 창 등록 F2: Shift+F2가 남긴 'q' 자동 반복 -> 창 등록 메뉴 안 엶 (부른 것 없음)", r2 "|" CallsText(), "0|")
b := DigitBind(), b["STOP"] := "F11", b["HUD"] := "+F11"
Reset(), KeysSet(b), BeginTask("F2 상담입력 1부"), KeysDown["Shift"] := true
KeyQueueStar("*F11")
KeysDown["Shift"] := false
Check("rk-1 ② 비상 중지 F11 + HUD Shift+F11: 작업 중 Shift+F11 -> 비상 중지 아님 (그 조합은 다른 기능 키 - 흡수만)", CallsText() "|" KeyQ.held["F11"], "|q")
Reset(), KeyTbl.note := ""
ConfigNotice.AddWarnings("설정 [옵션]", ["3번째 줄: 키_F2작업 값 '^f2'은(는) 고를 수 없는 키라 기본값 F2을(를) 씁니다"])
n4 := KeyTbl.note, KeyTbl.note := ""
ConfigNotice.AddWarnings("설정 [옵션]", ["2번째 줄: 대기배율 값 'x'이(가) 숫자(예: 1.5)가 아니어서 기본값 1을(를) 씁니다"])
Check("rk-4 [옵션] 키 줄 하나만 틀림 -> 화면 안내 / 다른 옵션 경고는 안내 없음 (지금처럼 로그만)", n4 "|" KeyTbl.note, "단축키 설정 일부가 맞지 않아 기본 키로|")
Reset(), KeyTbl.reg := [], KeyTbl.sig := "", LogLines := [], HkCalls := [], HkFail := Map("$^F3", 1)
KeysApply(KB("J3", "^F3"))
Check("rk-5 바꾼 표 등록 실패 -> 로그 '기본 키로 돌림' (적용 줄 없음)", (InStr(KeyLogs(), "KEY  단축키 등록 실패 -> 기본 키로 돌림 (바꾸려던 키: F3 작업 Ctrl+F3)") ? 1 : 0) (InStr(KeyLogs(), "단축키 적용") ? 1 : 0), "10")
HkFail := Map(), KeyTbl.note := "", KeyTbl.reg := [], KeyTbl.sig := ""
b := KeysDefaultBind(), b["P1"] := "3", b["P2"] := "Numpad6"
Reset(), KeysSet(b)
Check("rt-2 대괄호 키 뒤 조사: '[F1]로'(3 = 삼) -> '[3]으로' · '[F2]로'(Num6 = 육) -> '[Num6]으로'", KeyText("Alt+Q [F1]로 등록 · Alt+Q [F2]로 등록"), "Alt+Q [3]으로 등록 · Alt+Q [Num6]으로 등록")
; ---------- 22) 셋째 점검 고침 (2026-11-10) - sf-1 재통화 팝업 Shift+번호 키 · rk3-2 늦게 도는 *F키 · rk3-1 단축키 안내 ----------
Out("22) 셋째 점검 고침 - 재통화 팝업 보조키 번호 키 (sf-1) · 담는 때 보조키 조합 흡수 (rk3-2) · [옵션] 단축키 안내 (rk3-1)")
Reset(), OpenPopup("history", Map("F1", Pick("이력셋", "F1"), "F4", Pick("이력셋", "F4"), "F5", Pick("이력셋", "F5"), "F10", Pick("이력셋", "F10")), true)
s1 := WhoPress("+", "F5").h "|" WhoPress("+", "F1").h "|" WhoPress("+", "F4").h "|" WhoPress("+", "F10").h "|" WhoPress("+", "Esc").h "|" WhoPress("", "F5").h
Check("sf-1 재통화 팝업: Shift+F5·Shift+F1·Shift+F4·Shift+F10 -> 줄 고름 변형 (Shift+F1·F4의 '팝업 열림 버림'보다 먼저) · Shift+Esc -> 팝업 닫기 · 맨 F5는 고정 라벨 그대로", s1, "recallpop|recallpop|recallpop|recallpop|stoppop|고정:FKeyDown")
k := FirePress("+", "F5")
Check("  Shift+F5 -> 5번 줄 (크롬 새로고침으로 안 감) · 팝업 닫힘 / 뗌 -> 흡수 (누를 때 남긴 기록)", k "|" CallsText() "|" (PopupManager.IsOpen ? 1 : 0) "|" FirePress("+", "F5", true), "recallpop|이력셋:F5|0|poprel")
Reset(), OpenPopup("history", Map("F1", Pick("이력셋", "F1")), true)
k := FirePress("+", "F1")
Check("  Shift+F1 -> 1번 줄 (Shift+F1 읽기 아님·'버림' 로그 없음)", k "|" CallsText() "|" KeyLogs(), "recallpop|이력셋:F1|")
Reset(), OpenPopup("history", Map("F1", Pick("이력셋", "F1")), true)
k := FirePress("+", "Esc")
Check("  Shift+Esc -> 팝업 닫힘 (크롬 작업 관리자로 안 감)", k "|" (PopupManager.IsOpen ? 1 : 0), "stoppop|0")
Reset(), OpenPopup("history", Map("F5", Pick("이력셋", "F5")), true), KeysDown["F5"] := true
FirePress("+", "F5")
h1 := KeyQ.held["F5"] "|" KeyQ.by["F5"] "|" WhoPress("+", "F5").h
Calls := []
FirePress("+", "F5")
Check("  고른 뒤 계속 누름 ('q' - 남긴 키 +F5): 팝업이 닫혀도 자동 반복을 이 변형이 버림 (크롬 새로고침 안 감)", h1 "|" CallsText(), "q|+F5|recallpop|")
KeysDown["F5"] := false, KeyQueueHeldTick()
Check("  뗀 뒤 평소 Shift+F5 -> HK가 받지 않음 (다른 프로그램으로 - 0.9.0 그대로)", WhoPress("+", "F5").h, "")
Reset(), OpenPopup("history", Map("F5", Pick("이력셋", "F5")))
Check("  F4 이력셋 팝업(재통화 아님): Shift+F5 -> HK가 받지 않음 · Shift+F1 -> shift 변형 (0.9.0 그대로)", WhoPress("+", "F5").h "|" WhoPress("+", "F1").h, "|shift")
Reset(), OpenPopup("history", Map("F5", Pick("이력셋", "F5")), true), BeginTask("이력셋 붙여넣기"), KeyQ.list := ["F2"]
FirePress("+", "F5")
Check("  재통화 팝업 + 남은 선입력 키 -> 맨 F5와 같게 줄에 담음", KeyQueueText(), "F2 → F5")
IsMacroRunning := false
Reset(), PopupManager.Close()
Check("  작업 중(팝업 없음) Shift+F5 -> 고정 *F5 (0.9.0 그대로 - 흡수)", (BeginTask("F2 상담입력 1부"), WhoPress("+", "F5").h), "고정:KeyQueueStar")
IsMacroRunning := false
b := DigitBind()
Reset(), KeysSet(b), OpenPopup("history", Map("F1", Pick("이력셋", "F1")), true)
k := FirePress("+", "1")
Check("  숫자 팝업 키: Shift+1 -> 1번 줄 ('!' 글자가 안 들어감)", k "|" CallsText(), "recallpop|이력셋:F1")
pl := KeysPlanSig(KeysPlan(KB("SF4", "^+F9")))
pl2 := KeysPlanSig(KeysPlan(KB("SF4", "F9", "P9", "9")))
pl3 := KeysPlanSig(KeysPlan(KB("PAUSE", "+F8")))
Check("  계획: Shift+F4 키가 Ctrl+Shift+F9 -> 그 보조키로 ($^+F5) / 보조키 없음(F9) -> 재통화 변형 없음 / 일시정지 Shift+F8 -> 그 조합은 일시정지 그대로"
    , (InStr(pl, "$^+F5|recall|recallpop|") ? 1 : 0) (InStr(pl, "$+F5|recall") ? 1 : 0) (InStr(pl2, "|recall|") ? 1 : 0) (InStr(pl3, "$+F8|recall") ? 1 : 0) (InStr(pl3, "$+F7|recall") ? 1 : 0), "10001")
Reset()
srcS := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8"), nRec := 0, pS := 0
while (pS := InStr(srcS, "ShowHistoryMenu(true)", , pS + 1))
    nRec++
Check("sf-6 ③ 재통화 팝업을 여는 곳은 Shift+F4 하나 (추천 선택 뒤·추천 창 없음 [F4]로 저절로 뜨는 이력셋은 재통화 아님)", nRec "|" (InStr(Body("ShiftFKeyDown(k, key := `"`") {"), "ShowHistoryMenu(true)") ? 1 : 0), "1|1")
; rk3-2: 비상 중지 F11 · HUD Shift+F11 -> 담는 때 Shift+F11은 훅이 누른 순간 흡수 변형으로 (스레드가 늦게 돌아 Shift를 이미 뗐어도)
b := DigitBind(), b["STOP"] := "F11", b["HUD"] := "+F11"
Reset(), KeysSet(b), BeginTask("F2 상담입력 1부"), KeysDown["Shift"] := false
k := FirePress("+", "F11")
Check("rk3-2 비상 중지 F11 + HUD Shift+F11: 작업 중 Shift+F11 (스레드가 돌 때 Shift는 뗌) -> 흡수 변형 · 비상 중지 아님 · 'q'(남긴 키 +F11)", k "|" CallsText() "|" KeyQ.held["F11"] "|" KeyQ.by["F11"], "modq||q|+F11")
IsMacroRunning := false, KeyQ.held := Map()
Check("  평소 Shift+F11 -> HUD 그대로", WhoPress("+", "F11").h, "hud")
b := DigitBind(), b["STOP"] := "F11", b["TILDE"] := "+F11"
Reset(), KeysSet(b), BeginTask("F2 상담입력 1부"), SetFront := true
k := FirePress("+", "F11")
SetFront := false, IsMacroRunning := false
Check("  물결 Shift+F11 + 설정 창이 앞 + 작업 중 -> 흡수 (비상 중지 아님)", k "|" CallsText(), "modq|")
Check("  계획: 기본값·HUD가 비상 중지와 다른 바탕 키면 흡수 변형 없음", (InStr(KeysPlanSig(KeysPlan(KeysDefaultBind())), "|modq|") ? 1 : 0) (InStr(KeysPlanSig(KeysPlan(KB("STOP", "F11", "P11", "-", "HUD", "+F10"))), "|modq|") ? 1 : 0), "00")
; rk3-1: [옵션] 단축키 안내는 실제로 기본 키로 돌아간 줄만 · 먼저 정한 안내는 덮지 않음
Reset(), KeyTbl.note := ""
ConfigNotice.AddWarnings("설정 [옵션]", ["4번째 줄: 알 수 없는 옵션 '키_마이크'은(는) 무시했습니다 (쓸 수 있는 키: 대기배율, 키_…(단축키))", "5번째 줄: 키_F2작업 줄이 중복되어 아래쪽 값을 사용합니다"])
a1 := KeyTbl.note
KeyTbl.note := "단축키 등록 실패 - 기본 키로"
ConfigNotice.AddWarnings("설정 [옵션]", ["3번째 줄: 키_팝업1 값 'Num1'은(는) 고를 수 없는 키라 기본값 F1을(를) 씁니다"])
a2 := KeyTbl.note
KeyTbl.note := "단축키 설정이 맞지 않아 기본 키로"
ConfigNotice.AddWarnings("설정 [옵션]", ["3번째 줄: 키_팝업1 값 'Num1'은(는) 고를 수 없는 키라 기본값 F1을(를) 씁니다"])
Check("rk3-1 모르는 '키_마이크'·같은 줄 두 번 -> 안내 없음 (로그만) / 등록 실패·표 전체 기본값 안내는 그대로", "[" a1 "]|" a2 "|" KeyTbl.note, "[]|단축키 등록 실패 - 기본 키로|단축키 설정이 맞지 않아 기본 키로")
KeyTbl.note := ""
Reset()

; ---------- 23) 0.11.0 마우스 옆 선입력 표시 ----------
Out("23) 0.11.0 마우스 옆 선입력 표시 (사용자 2026-11-10) - 보일 글·자리(순수 함수)·보임/숨김·글 같으면 다시 안 그림·HUD 숨김(F7·F8)·따라다니기·오류")
Check("KeyQTipWant: 키 있음·HUD 보임 -> '⏳ 선입력  …' / 키 없음 -> 숨김 / HUD 숨김 -> 숨김", KeyQTipWant(2, false, "F2 → F4") "|" KeyQTipWant(0, false, "") "|" KeyQTipWant(1, true, "F2"), "⏳ 선입력  F2 → F4||")
QP(mx, my, w := 200, h := 30, l := 0, t := 0, r := 1920, b := 1040) => (p := KeyQTipPos(mx, my, w, h, l, t, r, b, 16, 20, 6), p[1] "," p[2])
Check("KeyQTipPos (영역 0,0~1920,1040 · 창 200x30 · 떨어짐 16·20·접을 때 6): 보통 오른쪽 아래 / 오른쪽 끝 -> 커서 왼쪽 / 아래 끝 -> 커서 위 / 오른쪽 아래 구석 -> 왼쪽 위 / 끝에 딱 맞음은 그대로"
    , QP(500, 400) " " QP(1800, 400) " " QP(500, 1030) " " QP(1900, 1035) " " QP(1704, 990), "516,420 1594,420 516,994 1694,999 1720,1010")
Check("  왼쪽 모니터(음수 자리 -1920~0) 오른쪽 끝 -> 그 모니터 안 커서 왼쪽 / 창이 영역보다 넓음 -> 왼쪽 끝 맞춤 / 영역 위·왼쪽 밖 커서 -> 영역 안으로"
    , QP(-100, 400, , , -1920, 0, 0, 1040) " " QP(500, 400, 3000) " " QP(-50, -40), "-306,420 0,420 0,0")
QA(mx, my) => (p := KeyQTipPos(mx, my, 200, 30, 0, 0, 1920, 1040, 16, 20, 6, true), p[1] "," p[2])
Check("점검 qt-1 툴팁 길(above): 커서 오른쪽 위 (툴팁은 오른쪽 아래) / 위 끝 넘음 -> 오른쪽 아래 / 오른쪽 끝 -> 커서 왼쪽 위", QA(500, 400) " " QA(500, 20) " " QA(1800, 400), "516,364 516,40 1594,364")
; 보임·숨김·다시 그림
Reset(), BeginTask("F2 상담입력 1부")
Press("F2")
d1 := QTipDraws.Length
KeyQTipUpdate(), KeyQTipUpdate()
Check("담음 -> 한 번 그림 · 같은 글로 다시 맞추면 다시 안 그림 (깜박임 없음)", d1 "|" QTipDraws.Length "|" QTipNow(), "1|1|⏳ 선입력  F2")
Press("F4")
Check("  키가 더해짐 -> 바로 새 글로", QTipDraws.Length "|" QTipDraws[QTipDraws.Length], "2|⏳ 선입력  F2 → F4")
HudOff := true, KeyQTipUpdate()
Check("HUD 숨김(F7 끔 HudOff) -> 표시도 숨김 · 따라다니기 타이머 끔 · 남은 키는 그대로", QTipNow() "|" TimerLast("KeyQTipFollow") "|" KeyQueueText(), "-|KeyQTipFollow:0|F2 → F4")
Press("F3")
Check("  숨은 동안 키가 더해져도 안 그림", QTipDraws.Length "|" QTipNow(), "2|-")
HudOff := false, KeyQTipUpdate()
Check("HUD 다시 켬 -> 지금 남은 키로 다시 보임 · 타이머 켬", QTipNow() "|" QTipDraws.Length "|" TimerLast("KeyQTipFollow"), "⏳ 선입력  F2 → F4 → F3|3|KeyQTipFollow:50")
HudPaused := true, KeyQTipUpdate()
hp := QTipNow()
HudPaused := false, KeyQTipUpdate()
Check("F8 일시정지 숨김(HudPaused)도 같음 -> 숨김 / 풀면 다시 보임", hp "|" QTipNow(), "-|⏳ 선입력  F2 → F4 → F3")
; 따라다니기 (커서 500,400에서 그림 - KeyQTipDraw 가짜가 커서를 읽음)
QTipMoves := []
KeyQTipFollow()
Check("따라다니기: 커서 그대로 -> 안 옮김", QTipMoves.Length, 0)
QTipCur.x := 600
KeyQTipFollow()
sc := A_ScreenDPI / 96
Check("  커서 움직임 -> 커서 오른쪽 아래로 (떨어짐 16·20 x 화면 배율)", QTipMoves.Length "|" (QTipMoves.Length ? QTipMoves[1] : ""), "1|" (600 + Round(16 * sc)) "," (400 + Round(20 * sc)))
QTipCur.ok := false, QTipCur.x := 900
KeyQTipFollow()
Check("  마우스를 못 읽음(보안 화면 등) -> 마지막 자리 그대로 (안 옮김)", QTipMoves.Length "|" KeyQTip.mx, "1|600")
QTipCur.ok := true, QTipCur.x := 700, QTipNear := true
KeyQTipFollow()
Check("  점검 qt-1: 작업 안내가 마우스 옆 툴팁으로 뜨는 길(상태 줄 못 씀) -> 커서 위로 옮김 (창 높이 0 - 가짜 그리기)", QTipMoves.Length "|" QTipMoves[QTipMoves.Length], "2|" (700 + Round(16 * sc)) "," (400 - Round(6 * sc)))
QTipNear := false
KeyQueueCancel("시험", false)
KeyQTipFollow()
Check("  줄 빔 -> 숨김 · 타이머 끔 · 그 뒤 틱은 안 옮김", QTipNow() "|" TimerLast("KeyQTipFollow") "|" QTipMoves.Length, "-|KeyQTipFollow:0|2")
; 그리기 오류 -> 이 실행 동안 표시 안 함 + 로그 한 줄 (선입력 담기는 그대로)
Reset(), BeginTask("F2 상담입력 1부"), QTipFail := true
Press("F2")
QTipFail := false
Press("F4")
Check("그리기 오류 -> 표시 안 함 · 로그 한 줄 · 그 뒤 키가 더해져도 다시 안 그림 · 선입력은 그대로", QTipNow() "|" KeyQTip.broken "|" (InStr(KeyLogs(), "KEY  선입력 표시 오류: 시험 오류 (이 실행 동안 표시 안 함)") ? 1 : 0) "|" QTipDraws.Length "|" KeyQueueText(), "-|1|1|0|F2 → F4")
Reset()
Out("== 합계: 통과 " Passes " / 실패 " Fails " ==")
Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

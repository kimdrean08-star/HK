#NoTrayIcon
#Warn All, Off
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
#Requires AutoHotkey v2.0
; [7.7.0 조작키 선입력 흉내 실행] make_t10.ps1이 실제 실행 파일에서 뗀 블록(t10_blocks.ahk)으로 담기·꺼내기·취소·HUD 줄을 돌려 봄
;  - 창·키·타이머 없음: 키 상태(FakeGetKeyState)·타이머(FakeSetTimer)는 가짜 / 꺼내기 타이머는 시험 본문이 KeyQueueTick()을 직접 부름
;  - 팝업은 실제 PopupManager.HandleKey·Close·Cancel (Show 대신 OpenPopup이 ActiveId·KeyMap을 직접 넣음 - 창을 만들지 않음)
;  - 작업은 가짜 (BeginTask -> 실제 EndMacro) / F1~F4 작업 함수는 부른 것만 적음 (GlobalHooks로 팝업을 띄우는 흉내)
#Include 생성\t10_blocks.ahk

; ---------- 가짜 함수·전역 ----------
global IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStep := "", BgStopNote := "", MacroStartTick := 0
global RecommendWatchActive := false, F2RecMenuPending := false, RecommendWaitSec := 20
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := false
global CurrentCsmsName := "", CurrentCsmsKind := "", CurrentContractNo := "", CurrentProductGroup := "", CurrentCsmsAddr := "", CurrentCsmsPhone := "", CurrentBirthDate := ""   ; (0.0.1 계약자 전화번호 / 0.4.0 HUD CSMS 줄 생년월일)
global LogLines := [], TipLines := [], HudN := 0, HudSeen := [], Calls := [], Timers := [], KeysDown := Map(), KeyWaits := []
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
UpdateHud() {   ; 실제 UpdateHud 대신: 부른 수 + 그때 HUD 줄 (4번째 줄 '라벨:값' / 없으면 '-')
    global HudN, HudSeen
    HudN++
    rows := HudRows()
    HudSeen.Push(rows.Length >= 4 ? rows[4].label ":" rows[4].text : "-")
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
ShowHistoryMenu() => Act("F4 이력셋")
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
OpenPopup(id, keys := 0) {
    PopupManager.ActiveId := id, PopupManager.ActiveGui := "가짜창"
    PopupManager.KeyMap := IsObject(keys) ? keys : Map(), PopupManager.HeldKeys := Map(), PopupManager.OnCancel := ""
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
    LogLines := [], TipLines := [], HudN := 0, HudSeen := [], Calls := [], Timers := [], KeysDown := Map(), KeyWaits := []
    LogHook := 0, GlobalHooks := Map()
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
Out("1) 담기 - 작업 중 누름 / 자동 반복은 한 번 / 뗀 뒤 새로 누름 / HUD 줄")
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
Check("  HUD '선입력' 줄 생김", HudSeen.Length ? HudSeen[HudSeen.Length] : "", "선입력:F1")
Check("  꺼내기 타이머 켬 (50ms)", Timers[Timers.Length], "KeyQueueTick:50")
FKeyDown("F1")
Check("F1 자동 반복 -> 한 번으로 셈", KeyQueueText(), "F1")
KeysDown["F1"] := false, KeyQueueHeldTick()
Press("F1"), Press("F9"), Press("F4")
Check("뗀 뒤 새로 누른 F1·작업 중 F9(예전엔 버림)·F4 -> 누른 순서대로", KeyQueueText(), "F1 → F1 → F9 → F4")
r := HudRows()
Check("HudRows 4줄: '선입력' · 'F1 → F1 → F9 → F4' · 라벨 노랑 · 값 있음", r.Length "|" r[4].label "|" r[4].text "|" r[4].labelColor "|" r[4].filled, "4|선입력|F1 → F1 → F9 → F4|FFD54F|1")
KeyQueueCancel("시험")
Check("취소 -> HudRows 3줄 (선입력 줄 사라짐)", HudRows().Length "|" HudSeen[HudSeen.Length], "3|-")
Check("  취소 툴팁·로그 이유와 버린 키", TipLines[TipLines.Length] "|" LastLog(), "❌ 선입력 취소|KEY  선입력 취소 - 시험 (버린 키: F1 → F1 → F9 → F4)")
Check("  꺼내기 타이머 끔", Timers[Timers.Length], "KeyQueueTick:0")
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
Check("  HUD 줄 'F3'", HudSeen[HudSeen.Length], "선입력:F3")
KeyQueueTick()
Check("팝업이 닫히고 기다릴 창 없음 -> F3 작업으로", CallsText() "|" KeyQ.list.Length "|" HudSeen[HudSeen.Length], "증상:F1 | F3 작업|0|-")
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
Check("  HUD 줄 사라짐", HudSeen[HudSeen.Length], "-")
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
Out("12) 로그·HUD를 고치는 사이 팝업이 바뀜 -> 넣지 않고 취소")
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
pq := InStr(srcK, "`n#HotIf KeyHeldQIdle()`n"), pu := InStr(srcK, "`n#HotIf KeyHeldQ()`n"), pp := InStr(srcK, "`n#HotIf PopupManager.IsOpen`n")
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
Check("  전역 $F12 작업 밖·팝업 $F12: 'q'면 새로고침·선택 안 함 (작업 중 비상 중지 갈래 뒤)"
    , (RegExMatch(srcK, "s)EmergencyStopMacro\(`"F12`"\).*?if KeyHeldQ\(`"F12`"\)\s+return\s+KeyQueueCancel\(`"F12`", false\)")
    && RegExMatch(srcK, "s)EmergencyStopMacro\(`"F12\(팝업 열림\)`"\).*?if KeyHeldQ\(`"F12`"\).*?return\s+KeyQueueCancel\(`"F12`"\)")) ? 1 : 0, 1)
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
Check("  끝: 줄 빔·HUD 줄 사라짐·타이머 끔", KeyQ.list.Length "|" HudSeen[HudSeen.Length] "|" Timers[Timers.Length], "0|-|KeyQueueTick:0")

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
Check("*F1~*F11(F8 포함 - 점검 hk4)이 KeyQueueStar (수식키 확인) / *F12만 흡수", InStr(src, "`n*F10::`n*F11:: KeyQueueStar(A_ThisHotkey)") > 0 && InStr(src, "`n*F7::`n*F8::`n*F9::`n") > 0 && InStr(src, "`n*F12:: return`n*F1 up::") > 0, 1)
f2s := Body("ProcessStep3_Salesforce(mode := `"`") {")   ; (0.2.0: Shift+F2 mode 인자)
Check("F2 진행 툴팁을 추천 창 확인 전에 (점검 hk2 - 사용자 2026-10-28 / 0.2.0 키 이름 F2·Shift+F2 / 0.6.0 C1: 확인은 ScanRecommendApply)", (InStr(f2s, "Tip(`"🚀 [`" keyName `"] 상담 입력 중...`", 0)") && InStr(f2s, "FlowScan.ScanRecommendApply(chkHwnd") > 0 && InStr(f2s, "Tip(`"🚀 [`" keyName `"] 상담 입력 중...`", 0)") < InStr(f2s, "FlowScan.ScanRecommendApply(chkHwnd") && InStr(f2s, "HideTip()") < InStr(f2s, "ShowRecommendMenu()")) ? 1 : 0, 1)
Check("클립보드 못 되돌림 -> 남은 키 취소 (점검 q2)", InStr(Body("RestoreClipOrWarn(clipAll, clipText) {"), "KeyQueueCancel(`"클립보드 못 되돌림`", false)") > 0, 1)
hge := Body("HandleGlobalError(thrown, mode) {")
Check("전역 오류 -> errHold 켜고 우선순위 -1 타이머로 풂 (점검 q1)", (InStr(hge, "KeyQ.errHold := true") && InStr(hge, "SetTimer(KeyQueueErrHoldEnd, -50, -1)")) ? 1 : 0, 1)
Check("*F1 up~*F12 up -> KeyQueueUp", InStr(src, "`n*F11 up::`n*F12 up:: KeyQueueUp(A_ThisHotkey)`n#HotIf") > 0, 1)
Check("$F1 up~$F4 up·$F8 up·$F12 up·팝업 $F5 up·$F12 up -> KeyQueueUp", (InStr(src, "`n$F4 up::`n$F8 up:: KeyQueueUp(A_ThisHotkey)`n") && InStr(src, "`n$F12 up:: {`n    KeyQueueUp(`"F12`")") && InStr(src, "`n$F5 up:: KeyQueueUp(`"F5`")`n") && InStr(src, "`n$F12 up:: KeyQueueUp(`"F12`")`n")) ? 1 : 0, 1)
Check("PopupFKey 뗌 -> KeyQueueUp / 누름 -> KeyDispatch", (InStr(Body("PopupFKey(k, checkUp := false, releaseUp := false) {"), "KeyQueueUp(key)") && InStr(Body("PopupFKey(k, checkUp := false, releaseUp := false) {"), "KeyDispatch(k)")) ? 1 : 0, 1)
Check("$F1~$F4·팝업 $F5 = FKeyDown", InStr(src, "`n$F1::  FKeyDown(`"F1`")") && InStr(src, "`n$F4::  FKeyDown(`"F4`")") && InStr(src, "`n$F5:: FKeyDown(`"F5`")") ? 1 : 0, 1)
Check("$F1~$F4는 같은 키 스레드 2개 (점검 cap1) - 바로 뒤에서 1로 되돌림", InStr(src, "`n#MaxThreadsPerHotkey 2`n$F1::  FKeyDown(`"F1`")`n$F2::  FKeyDown(`"F2`")`n$F3::  FKeyDown(`"F3`")`n$F4::  FKeyDown(`"F4`")`n#MaxThreadsPerHotkey 1`n") > 0, 1)
Check("$F8도 같은 키 스레드 2개 - 블록 끝에서 1로", (InStr(src, "`n#MaxThreadsPerHotkey 2`n$F8:: {") && RegExMatch(src, "Tip\(`"ℹ️ 다시 가동`" \(HudOff [^\n]*\n\}\n#MaxThreadsPerHotkey 1\n")) ? 1 : 0, 1)
Check("~*Esc -> KeyQueueCancel('Esc')", InStr(Body("~*Esc:: {"), "KeyQueueCancel(`"Esc`")") > 0, 1)
f8 := Body("$F8:: {")
Check("$F8 -> 일시정지 아닐 때 먼저 KeyQueueTake('F8') (사용자: F8도 다른 키처럼 담음) / 취소 안 함", (InStr(f8, "if (!A_IsSuspended && KeyQueueTake(`"F8`"))") && InStr(f8, "KeyQueueTake(`"F8`")") < InStr(f8, "Suspend(-1)") && !InStr(f8, "KeyQueueCancel(")) ? 1 : 0, 1)
Check("$F8 팝업 [F8] -> KeyDispatch", InStr(f8, "KeyDispatch(`"F8`")") > 0, 1)
Check("전역 오류 -> 남은 키 취소 (툴팁 없음 - 점검 gap4)", InStr(Body("HandleGlobalError(thrown, mode) {"), "KeyQueueCancel(`"오류`", false)") > 0, 1)
f3fin := Body("F3Finish(")
Check("F3 끝 안내에 경고 -> 남은 키 취소 (툴팁 없음 - 점검 deq7)", (InStr(f3fin, "KeyQueueCancel(`"F3 끝 안내에 경고`", false)") && InStr(f3fin, "KeyQueueCancel(`"F3 끝 안내에 경고`", false)") < InStr(f3fin, "Tip(msg tail")) ? 1 : 0, 1)
; 점검 gap5: KeyQueueExpect가 글자 그대로 비교하는 작업 이름·결과 글이 원본에 그대로 있는지 (이름을 바꾸면 여기서 걸림)
Check("작업 이름 'F2 상담입력 2부'·'상담결과 추천 선택' = 원본 BeginMacro", (InStr(src, "BeginMacro(`"F2 상담입력 2부`"") && InStr(src, "BeginMacro(`"상담결과 추천 선택`")")) ? 1 : 0, 1)
Check("결과 글 '완료(증상 선택 팝업으로)'·'넘김 - 추천 창 없음(이력셋 팝업)'·'넘김 - 백그라운드 재확인(' = 원본", (InStr(src, "EndMacro(`"완료(증상 선택 팝업으로)`")") && InStr(src, "EndMacro(`"넘김 - 추천 창 없음(이력셋 팝업)`")") && InStr(src, "`"넘김 - 백그라운드 재확인(")) ? 1 : 0, 1)
Check("$F12(새로고침) -> KeyQueueCancel('F12', false)", InStr(src, "KeyQueueCancel(`"F12`", false)") > 0, 1)
Check("팝업 Esc·F12 -> 취소", InStr(Body("Esc:: {"), "KeyQueueCancel(`"Esc`")") && InStr(src, "`n    KeyQueueCancel(`"F12`")`n    PopupManager.HandleKey(`"F12`")") ? 1 : 0, 1)
Check("비상 중지 -> 취소", InStr(Body("EmergencyStopMacro(cause := `"`") {"), "KeyQueueCancel(`"비상 중지`", false)") > 0, 1)
; (0.6.0 사용자 선택 2026-11-07: '설정 값 확인' 확인창(ShowConfigNotice)을 빼서 그 선입력 취소 시험도 뺌 - 확인창이 없으니 취소할 일 없음)
Check("설정 확인창 함수 없음 (0.6.0 - 경고는 로그만)", (!InStr(src, "ShowConfigNotice() {") && !InStr(src, "KeyQueueCancel(`"설정 확인창`")")) ? 1 : 0, 1)
f2 := Body("ProcessStep3_Salesforce(mode := `"`") {")   ; (0.2.0: mode 인자)
Check("계약번호 확인창 -> 띄우기 전에 취소", (InStr(f2, "KeyQueueCancel(`"계약번호 확인창`")") && InStr(f2, "KeyQueueCancel(`"계약번호 확인창`")") < InStr(f2, "answer := MsgBox(")) ? 1 : 0, 1)
Check("UpdateHud는 Critical로 감싸고 되돌림", (InStr(Body("UpdateHud() {"), "Critical`n") && InStr(Body("UpdateHud() {"), "Critical(prevCrit)")) ? 1 : 0, 1)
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
escG := Body("~*Esc:: {"), escP := Body("Esc:: {")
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
blk := "`n#MaxThreadsPerHotkey 2`n$+F1:: ShiftFKeyDown(`"F1`")`n$+F2:: ShiftFKeyDown(`"F2`")`n#MaxThreadsPerHotkey 1`n$+F1 up::`n$+F2 up:: KeyQueueUp(A_ThisHotkey)`n"   ; (0.2.0 점검 key-2: 누름은 같은 키 스레드 2개)
pos := InStr(src, blk)
lastHotIf := ""
if (pos) {
    before := SubStr(src, 1, pos)
    hp := InStr(before, "`n#HotIf", , -1)
    if (hp && RegExMatch(SubStr(before, hp + 1), "^#HotIf[^\n]*", &mH))
        lastHotIf := mH[0]
}
Check("$+F1·$+F2(누름·뗌)가 원본에 있고 앞의 가장 가까운 #HotIf가 빈 줄(전역)", (pos > 0 ? 1 : 0) "|" lastHotIf, "1|#HotIf")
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
sfk := Body("ShiftFKeyDown(k) {")
Check("ShiftFKeyDown은 줄에 담지 않음 (KeyQ.list.Push·KeyQueueTake 없음) / 버리면 'q'", (sfk != "" && !InStr(sfk, "KeyQ.list.Push") && !InStr(sfk, "KeyQueueTake(") && InStr(sfk, "KeyQueueHeld(k, `"q`")")) ? 1 : 0, 1)
Check("KeyQueueUp('$+F2 up') -> 'F2' 기억 지움 (+ 접두를 뗌)", (KeyQ.held["F2"] := "d", KeyQueueUp("$+F2 up"), KeyQ.held.Has("F2") ? 1 : 0), 0)
; ---------- 0.6.0 F7 = HUD 끄기·켜기 (사용자 2026-11-07): 평소에만 (#HotIf HudF7Idle) ----------
Out("F7) HudF7Idle - 평소에만 HUD 끄기·켜기 / 담는 때·팝업·누른 채 자동 반복은 그대로")
Reset()
f7 := HudF7Idle() ? "1" : "0"                         ; 평소
BeginTask("F2 상담입력 1부")
f7 .= HudF7Idle() ? "1" : "0"                         ; 작업 중 -> *F7이 담음
IsMacroRunning := false, KeyQ.list := ["F1"]
f7 .= HudF7Idle() ? "1" : "0"                         ; 남은 선입력 키 -> 담음
KeyQ.list := [], OpenPopup("history")
f7 .= HudF7Idle() ? "1" : "0"                         ; 팝업 열림 -> 팝업 7번
PopupManager.Close(), KeyQ.held["F7"] := "q"
f7 .= HudF7Idle() ? "1" : "0"                         ; 받은 누름을 누른 채 -> 자동 반복은 KeyHeldQIdle이 버림
KeyQ.held := Map(), IsConfirming := true
f7 .= HudF7Idle() ? "1" : "0"                         ; 확인창 (작업 밖) -> HUD 끄기·켜기는 그대로 받음 (크롬 캐럿 브라우징으로 가지 않게)
Check("HudF7Idle: 평소 1 / 작업 중 0 / 남은 키 0 / 팝업 0 / 누른 채 0 / 확인창(작업 밖) 1", f7, "100001")
Reset()
Out("== 합계: 통과 " Passes " / 실패 " Fails " ==")
Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

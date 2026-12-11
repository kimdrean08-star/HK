#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [2단계 흉내 실행] 실제 salesforce_auto_v7.ahk에서 뗀 PasteAndConfirm·FocusCheck·WaitFocus·SafeClick·TargetPoint·StartupWindowRegistration (t2_blocks.ahk)
;  - 키·클립보드·창·화면 조작 없음: Send·WinActive·WinGetProcessName·PasteReader·UIAHelper.GetFocused·ClickElement는 가짜 (make_t2.ps1이 글자를 바꿈)
#Include %A_ScriptDir%\생성\t2_blocks.ahk
global IsMacroRunning := false, WaitScale := 1.0, LastPasteTick := 0, RegGuide := 0
global FakeSendTick := 0, FakeMode := "", FakeFocusMode := "", FakeStart := 0
global FakeActive := 100, FakeAfterClick := 0, FakeExe := "chrome.exe", FakeClickHow := "Invoke", Calls := []
global WaitLog := [], MacroName := "", MacroStep := ""   ; 최적화 GAP-5: 붙여넣기 확인의 WAIT 줄 (StepWaitLog)
P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok) => P((ok ? "통과 " : "실패 ") name)
Log(msg, rawTail := "") {
    global WaitLog, ClickLog
    if InStr(msg, "WAIT ")
        WaitLog.Push(msg rawTail)
    if (SubStr(msg, 1, 6) == "CLICK ")
        ClickLog.Push(msg)
    P("   [로그] " msg rawTail)
}
FakeToolTip(*) => 0
FakeMsgBox(*) => 0
Tip(msg, ms := 2000, bg := "", mem := true) => (Calls.Push("Tip:" msg), P("   [툴팁 " ms "] " StrReplace(msg, "`n", " / ")))
FakeSend(k) {
    global FakeSendTick := A_TickCount
}
; ---- 붙여넣기 가짜 읽기 (design_base 7.1과 같은 경우) ----
FakeReaderGet() {
    global FakeMode
    return (FakeMode == "none") ? 0 : FakeRead
}
FakeRead(&v) {
    global FakeMode, FakeSendTick
    sent := FakeSendTick != 0
    el := sent ? A_TickCount - FakeSendTick : -1
    pre := "기존 글"
    switch FakeMode {
        case "A":   ; 붙이기 전 읽힘, 120ms 뒤 반영
            v := (sent && el >= 120) ? pre "안녕하세요 고객님" : pre
            return true
        case "B":   ; ^v 직후 200ms 동안 못 읽음, 그 뒤 반영
            if (sent && el < 200)
                return false
            v := sent ? pre "안녕하세요 고객님" : pre
            return true
        case "C":   ; 붙이기 전은 읽히고 그 뒤로 못 읽음
            if (sent)
                return false
            v := pre
            return true
        ; (7.1.0: '붙이기 전 값 읽기 생략' preRead 인자를 빼며 그 경우 D·D0를 뺌)
        case "K":   ; 칸을 비운 뒤 ^v 즉시 반영 (K = knownEmpty)
            v := sent ? "안녕하세요 고객님" : ""
            return true
        case "N":   ; 0.2.0 Shift+F2 계약번호 여러 개 (띄어쓰기) - 칸이 빈칸을 두 개로 보여도
            v := sent ? pre "25000001  25000002" : pre
            return true
        case "F":   ; 끝까지 안 바뀜
            v := pre
            return true
    }
    return false
}
RunPaste(mode, minWait, knownEmpty := false) {
    global FakeMode, FakeSendTick, LastPasteTick, IsMacroRunning
    FakeMode := mode, FakeSendTick := 0, IsMacroRunning := true
    r := PasteAndConfirm((mode == "N") ? "25000001 25000002" : "안녕하세요 고객님`n둘째 줄", minWait, knownEmpty)   ; (0.2.0 N: 띄어쓴 계약번호 여러 개)
    ms := A_TickCount - FakeSendTick
    P("PASTE " mode " (min " minWait " known " knownEmpty ") -> " r " (^v 뒤 " ms "ms) LastPasteTick=" (LastPasteTick ? "그대로" : "0"))
    return { r: r, ms: ms }
}
; ---- 커서 가짜 ----
class FakeFocus {
    static Get(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {   ; 점검 A5: nameOk (이름 읽기 성공)
        global FakeFocusMode, FakeStart
        el := A_TickCount - FakeStart
        name := "", value := "", ct := 0, nameOk := (FakeFocusMode != "noname" && FakeFocusMode != "fail")
        switch FakeFocusMode {
            case "noname":   ; 요소는 받았지만 이름 읽기 실패 (크롬이 바쁨) - 종류는 읽힘
                return (ct := 50004, true)
            case "late":   ; 120ms 뒤 Search 편집칸
                if (el < 120)
                    return (ct := 50030, name := "", true)
                return (ct := 50004, name := "Search", true)
            case "fail":
                return false
            case "other":
                return (ct := 50004, name := "구독계약번호", true)
            case "noct":
                return (name := "x", ct := 0, true)
            case "nameonly":   ; 이름은 맞고 종류는 다른 칸 (wantCt 0이면 통과)
                return (ct := 50025, name := "처리내용", true)
            case "cust":       ; 고객 이름이 든 요소 (기록에 이름이 나오면 안 됨)
                return (ct := 50004, name := "홍길동 고객님", true)
        }
        return false
    }
}
RunFocus(mode, want := "Search", wantCt := 50004, scale := 1.0) {
    global FakeFocusMode, FakeStart, WaitScale, IsMacroRunning
    FakeFocusMode := mode, FakeStart := A_TickCount, WaitScale := scale, IsMacroRunning := true
    info := ""
    r := WaitFocus(want, wantCt, &info)
    ms := A_TickCount - FakeStart
    P("FOCUS " mode " (" want "/" wantCt " 배율 " scale ") -> " r " (" ms "ms) " info)
    WaitScale := 1.0
    return { r: r, ms: ms, info: info }
}
; ---- SafeClick 가짜 ----
; 0.6.1 (라이브러리 0.1.1): 앞 창 차례 FakeSeq = [{ t: 시작 뒤 ms, h: 창 }] (시간이 지나면 다음 창 - 0 = 앞 창 없음) / FakeExeOf: 창 -> 프로그램 이름 ("" = 이름 못 읽음 -> 오류)
; 0.13.0 (앞 창 바로잡기): 가짜 ActivateWin이 되면 FakeForce = 그 창 (그 뒤 앞 창은 늘 그 창 - FakeSeq·FakeAfterClick보다 먼저) / FakeActOk 거짓 = 못 가져옴
;  - FakePidOf: 창 -> 프로세스 번호 (HK 자기 창 흉내 = ProcessExist() - 없으면 다른 프로세스) / ActCalls: 가짜 ActivateWin에 넘긴 '창@한도'
global FakeSeq := 0, FakeSeqStart := 0, FakeExeOf := Map(), ClickLog := []
global FakeForce := 0, FakeActOk := true, ActCalls := [], FakePidOf := Map(), ClickRefocusN := 0
FakeWinActive(t := "") {
    global FakeActive, FakeAfterClick, FakeSeq, FakeSeqStart, FakeForce
    cur := FakeActive
    if IsObject(FakeSeq) {
        el := A_TickCount - FakeSeqStart
        for st in FakeSeq
            if (st.t <= el)
                cur := st.h
    }
    if (FakeForce)
        cur := FakeForce
    if (t == "A")
        return cur
    if (FakeAfterClick && !IsObject(FakeSeq) && !FakeForce)
        return 0
    return (t == "ahk_id " cur && cur) ? cur : 0
}
FakeProcName(t) {
    global FakeExe, FakeExeOf
    h := Integer(RegExReplace(t, "\D"))
    if (!h)
        throw TargetError("창 없음")
    if FakeExeOf.Has(h) {
        if (FakeExeOf[h] == "")
            throw TargetError("이름 못 읽음 (닫힌 창 흉내)")
        return FakeExeOf[h]
    }
    return FakeExe
}
FakeWinExist(t) => Integer(RegExReplace(t, "\D"))   ; (0.13.0: 0이 아닌 창은 있음)
FakePid(t) {
    global FakePidOf
    h := Integer(RegExReplace(t, "\D"))
    return FakePidOf.Has(h) ? FakePidOf[h] : 999999
}
FakeTopOf(h) => h
ActivateWin(h, timeout := 1.5) {   ; 0.13.0 가짜 - 부른 창·한도를 적고 FakeActOk면 그 창을 앞으로
    global FakeForce, FakeActOk, ActCalls
    ActCalls.Push(h "@" timeout)
    if (FakeActOk)
        FakeForce := h
    return FakeActOk
}
; (0.23.0: IsBrowserExe는 원본 블록 - make_t2가 뗌, 크롬·엣지)
FakeClick(el, x, y, &why) {
    global FakeClickHow, Calls
    Calls.Push("Click:" (IsObject(el) ? el.p : el) "@" x "," y)   ; 3단계: SafeClick이 target.ref(감싸개)를 그대로 넘김
    if (FakeClickHow == "")
        why := "찾아 둔 요소(종류 50020)에 누를 동작이 없음"
    return FakeClickHow
}
StopForBgClickFail(target, why) => Calls.Push("BgFail:" why)
StopForFocusLost(h, before := false) => Calls.Push("FocusLost:" (before ? "전" : "뒤") "#" h)
RunClick(name, target, postWait := 50) {
    global Calls, IsMacroRunning, FakeForce, ActCalls
    Calls := [], IsMacroRunning := true, FakeForce := 0, ActCalls := []
    t0 := A_TickCount
    r := SafeClick(target, postWait)
    s := ""
    for c in Calls
        s .= " " c
    for a in ActCalls
        s .= " Act:" a
    P("CLICK " name " -> " r " (" (A_TickCount - t0) "ms)" s)
    return { r: r, calls: s, ms: A_TickCount - t0 }
}
; ---- 시작 등록 안내 가짜 ----
global FakeMissing := ""
MissingRegistrations() => FakeMissing
RegGuideTick() => 0
global FakeAuto := ""   ; 0.9.0: 시작 때 자동 등록한 역할 이름 (WinAutoRegisterMissing 흉내)
WinAutoRegisterMissing(quiet := true) => FakeAuto

UIAHelper.SetLabels(["Search", "처리내용", "구독계약번호"])

; 1) 붙여넣기 (design_base 7.1 + knownEmpty)
a := RunPaste("A", 350)
Check("A 붙이기 전 읽음 -> 고정 대기 없이 1·LastPasteTick 0", a.r == 1 && a.ms < 330 && LastPasteTick == 0)
b := RunPaste("B", 350)
Check("B ^v 직후 못 읽음 -> 다시 읽어 1", b.r == 1)
c := RunPaste("C", 350)
Check("C 계속 못 읽음 -> 350 이상에서 -1", c.r == -1 && c.ms >= 340)
k := RunPaste("K", 100, true)
Check("K knownEmpty -> 최소 대기 없이 바로 1", k.r == 1 && k.ms < 50)
n := RunPaste("none", 350)
Check("none 읽을 방법 없음 -> 350 뒤 -1", n.r == -1 && n.ms >= 340)
nm := RunPaste("N", 350)
Check("0.2.0 띄어쓴 계약번호 여러 개(물결 메뉴 계약번호 - Shift+F2 값) -> 숫자만 비교로 확인 1", nm.r == 1)
LastPasteTick := 0
f := RunPaste("F", 350)
Check("F 끝까지 안 바뀜 -> 0 (2초 + 0.7초)·LastPasteTick 그대로", f.r == 0 && f.ms >= 2600 && LastPasteTick != 0)
WaitScale := 0.5
LastPasteTick := 0
f2 := RunPaste("F", 350)
Check("F 대기배율 0.5 -> 약 1초 + 0.7초", f2.r == 0 && f2.ms < 2300)
WaitScale := 1.0
; 최적화 GAP-5 (2026-10-24, WaitUntil 위로): 단계 통과 기록(WAIT 줄)은 결과대로 한 줄 - 1 '통과' / -1 '확인할 수 없는 칸' / 0 '시간 초과' ([옵션] 단계기록 켜기일 때만)
Check("GAP-5 단계기록 꺼짐(없음) -> WAIT 줄 없음", WaitLog.Length == 0)
global StepLogOn := true
MacroName := "F4 시험", MacroStep := "붙여넣기"
a2 := RunPaste("A", 350)
c2 := RunPaste("C", 350)
f3 := RunPaste("F", 350)
Check("GAP-5 WAIT 줄 3개: 통과 / 확인할 수 없는 칸 / 시간 초과 2000ms (결과 1·-1·0 그대로)", WaitLog.Length == 3 && RegExMatch(WaitLog[1], "WAIT \[F4 시험\] 붙여넣기 @\d+ \| ") && InStr(WaitLog[1], "| 통과 ")
    && InStr(WaitLog[2], "| 확인할 수 없는 칸 ") && InStr(WaitLog[3], "| 시간 초과 2000ms") && a2.r == 1 && c2.r == -1 && f3.r == 0)
StepLogOn := false, MacroName := "", MacroStep := ""

; 2) 커서 확인 (D1)
r := RunFocus("late")
Check("late -> 1", r.r == 1 && r.ms < 400)
r := RunFocus("fail")
Check("fail -> -1 (약 1초)", r.r == -1 && r.ms >= 950 && InStr(r.info, "읽지 못함"))
r := RunFocus("other")
Check("other -> 0, 이름은 라벨이라 그대로", r.r == 0 && InStr(r.info, "'구독계약번호'"))
r := RunFocus("noct")
Check("noct -> -1", r.r == -1 && InStr(r.info, "종류를 읽지 못함"))
r := RunFocus("fail", "Search", 50004, 2.0)
Check("대기배율 2.0 -> 약 2초", r.r == -1 && r.ms >= 1900)
r := RunFocus("nameonly", "처리내용", 0)
Check("wantCt 0 이름만 -> 1", r.r == 1)
r := RunFocus("nameonly", "처리내용", 50004)
Check("같은 칸 wantCt 50004 -> 0", r.r == 0)
r := RunFocus("cust", "제목", 50004)
Check("고객 이름은 기록에 안 나옴", r.r == 0 && InStr(r.info, "(가림)") && !InStr(r.info, "홍길동"))
r := RunFocus("noct", "입력하세요.", 0)
Check("wantCt 0이면 종류 못 읽어도 이름으로 판정 (다른 이름 -> 0)", r.r == 0)
r := RunFocus("noname", "구독계약번호", 0)
Check("A5 이름 못 읽음 -> 판정 불가(-1)·이유 문구", r.r == -1 && InStr(r.info, "이름을 읽지 못함"))
r := RunFocus("noname", "Search", 50004)
Check("A5 종류는 읽고 이름 못 읽음(50004 칸) -> -1", r.r == -1)

; 3) SafeClick (design_base 7.2 T5)
FakeExe := "chrome.exe", FakeActive := 100, FakeAfterClick := 0, FakeClickHow := "Invoke"
el := { x: 10, y: 20, w: 30, h: 40, cx: 25, cy: 40, ref: { p: 777 } }   ; (ref에 읽은 창 win 없음 = 0.13.0 '누를 요소의 크롬 창을 모름')
r := RunClick("보통", el, 50)
Check("보통 -> true, 가운데 점", r.r == true && InStr(r.calls, "Click:777@25,40") && r.ms >= 45)
r := RunClick("요소 없음", { cx: 1, cy: 2 }, 50)
Check("요소 없음 -> 좌표로 안 찾고 멈춤", r.r == false && InStr(r.calls, "BgFail:찾아 둔 요소가 없음") && !InStr(r.calls, "Click:"))
r := RunClick("0 대상", 0, 50)
Check("대상 0 -> 멈춤", r.r == false && InStr(r.calls, "BgFail:찾아 둔 요소가 없음"))
FakeClickHow := ""
r := RunClick("못 누름", el, 50)
Check("못 누름 -> 멈춤(이유)", r.r == false && InStr(r.calls, "BgFail:찾아 둔 요소(종류 50020)에 누를 동작이 없음"))
FakeClickHow := "Invoke"
; 7.1.0 (필요 없는 로직 정리): SafeClick의 x·y 인자와 TargetPoint의 x·y 갈래를 뺌 -> 가운데(cx·cy)가 없는 대상(연필 판정 결과 - ref만)은 점 0,0
r := RunClick("cx 없는 대상(연필 - ref만)", { alreadyEditing: false, contractEdit: 0, ref: { p: 5 } }, 60)
Check("cx 없는 대상 -> 점 0,0으로 그 요소에 누름", r.r == true && InStr(r.calls, "Click:5@0,0"))
r := RunClick("postWait 0", el, 0)
Check("postWait 0 -> 쉬지 않음", r.r == true && r.ms < 30)
FakeExe := "EXCEL.EXE"
r := RunClick("앞 창 엑셀", el, 50)
Check("앞 창 크롬 아님 + 누를 요소의 창을 모름(win 없음) -> 가져오지 않고 누르기 전 포커스 잃음 (0.13.0)", r.r == false && InStr(r.calls, "FocusLost:전") && !InStr(r.calls, "Click:") && !InStr(r.calls, "Act:"))
FakeExe := "chrome.exe", FakeAfterClick := 1
r := RunClick("누른 뒤 앞 창 바뀜", el, 10)
Check("누른 뒤 다른 크롬 창 -> 포커스 잃음(뒤) (0.13.0: 크롬이면 가져오지 않음 - 그대로)", r.r == false && InStr(r.calls, "FocusLost:뒤") && !InStr(r.calls, "Act:"))
FakeAfterClick := 0
; 0.6.1 (사용자 선택 2026-11-09 '잠깐 기다렸다 다시 확인' - 라이브러리 0.1.1): 앞 창 '없음'(0·이름 못 읽음)이면 최대 0.5초 x 대기배율 기다려 다시 판정
SeqClick(name, seq, postWait := 50, tgt := 0) {
    global FakeSeq, FakeSeqStart, ClickLog
    ClickLog := [], FakeSeq := seq, FakeSeqStart := A_TickCount
    r := RunClick(name, tgt ? tgt : el, postWait)
    FakeSeq := 0
    r.log := ClickLog.Length ? ClickLog[1] : ""
    r.logN := ClickLog.Length
    P("   -> 로그 " r.logN "줄: " r.log)
    return r
}
LogMs(s) => RegExMatch(s, "-> (\d+)ms", &m) ? Integer(m[1]) : -1
FakeExeOf := Map(200, "EXCEL.EXE", 300, "")
r := SeqClick("앞 창 0 -> 120ms 뒤 크롬", [{ t: 0, h: 0 }, { t: 120, h: 100 }])
Check("0.6.1 누르기 전 앞 창 0 -> 크롬이 다시 앞(약 120ms) -> 그대로 누름 + 로그 한 줄 'CLICK 앞 창 없음(0) -> …ms 뒤 크롬 다시 앞 - 계속'"
    , r.r == true && InStr(r.calls, "Click:777@25,40") && !InStr(r.calls, "FocusLost") && r.logN == 1 && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 뒤 크롬 다시 앞 - 계속$") && LogMs(r.log) >= 100 && LogMs(r.log) < 400)
r := SeqClick("앞 창 0이 계속", [{ t: 0, h: 0 }])
Check("  0.5초 넘게 앞 창 0 + 요소의 창 모름 -> 누르지 않고 멈춤 (StopForFocusLost(0, 전)) + 로그 'CLICK 앞 창 없음(0) -> …ms 동안 없음 -> 누를 요소의 크롬 창을 모름 - 멈춤' (0.13.0)"
    , r.r == false && !InStr(r.calls, "Click:") && InStr(r.calls, "FocusLost:전#0") && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 동안 없음 -> 누를 요소의 크롬 창을 모름 - 멈춤$") && r.ms >= 480 && r.ms < 900)
WaitScale := 2.0
r := SeqClick("대기배율 2.0 - 앞 창 0이 계속", [{ t: 0, h: 0 }])
WaitScale := 1.0
Check("  대기배율 2.0 -> 약 1초 기다림 (WaitMs(500))", r.r == false && r.ms >= 950 && r.ms < 1500)
r := SeqClick("처음부터 엑셀", [{ t: 0, h: 200 }])
Check("  처음부터 다른 프로그램(엑셀)이 앞 + 요소의 창 모름 -> 기다리지 않고 바로 멈춤 + 로그 'CLICK 앞 창 EXCEL.EXE -> 누를 요소의 크롬 창을 모름 - 멈춤' (0.13.0)"
    , r.r == false && InStr(r.calls, "FocusLost:전#200") && r.logN == 1 && r.log == "CLICK 앞 창 EXCEL.EXE -> 누를 요소의 크롬 창을 모름 - 멈춤" && r.ms < 60)
r := SeqClick("앞 창 0 -> 80ms 뒤 엑셀", [{ t: 0, h: 0 }, { t: 80, h: 200 }])
Check("  앞 창 0 -> 다른 프로그램이 앞 + 요소의 창 모름 -> 멈춤 + 로그 '… -> …ms 뒤 다른 창(EXCEL.EXE) -> 누를 요소의 크롬 창을 모름 - 멈춤' (창 제목 없음)"
    , r.r == false && !InStr(r.calls, "Click:") && InStr(r.calls, "FocusLost:전#200") && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 뒤 다른 창\(EXCEL\.EXE\) -> 누를 요소의 크롬 창을 모름 - 멈춤$"))
r := SeqClick("이름 못 읽는 창 -> 크롬", [{ t: 0, h: 300 }, { t: 100, h: 100 }])
Check("  이름을 못 읽는 창(방금 닫힌 창) -> '앞 창 없음(이름 못 읽음)'으로 기다려 크롬이면 누름", r.r == true && RegExMatch(r.log, "^CLICK 앞 창 없음\(이름 못 읽음\) -> \d+ms 뒤 크롬 다시 앞 - 계속$"))
r := SeqClick("누른 뒤 앞 창 0 -> 크롬 다시 앞", [{ t: 0, h: 100 }, { t: 30, h: 0 }, { t: 250, h: 100 }], 60)
Check("  누른 뒤 앞 창 0 -> 누르기 전 크롬이 다시 앞 -> 통과 + 로그 'CLICK 누른 뒤 앞 창 없음(0) -> …ms 뒤 크롬 다시 앞 - 계속'"
    , r.r == true && InStr(r.calls, "Click:777") && !InStr(r.calls, "FocusLost") && RegExMatch(r.log, "^CLICK 누른 뒤 앞 창 없음\(0\) -> \d+ms 뒤 크롬 다시 앞 - 계속$"))
r := SeqClick("누른 뒤 앞 창 0 -> 엑셀", [{ t: 0, h: 100 }, { t: 30, h: 0 }, { t: 150, h: 200 }], 60)
Check("  누른 뒤 앞 창 0 -> 다른 프로그램 + 요소의 창 모름 -> 멈춤(뒤) + 로그 '… 뒤 다른 창(EXCEL.EXE) -> 누를 요소의 크롬 창을 모름 - 멈춤'", r.r == false && InStr(r.calls, "FocusLost:뒤#200") && InStr(r.log, "CLICK 누른 뒤 앞 창 없음(0) -> ") && InStr(r.log, "뒤 다른 창(EXCEL.EXE) -> 누를 요소의 크롬 창을 모름 - 멈춤"))
r := SeqClick("누른 뒤 앞 창 0이 계속", [{ t: 0, h: 100 }, { t: 30, h: 0 }], 60)
Check("  누른 뒤 0.5초 넘게 앞 창 0 + 요소의 창 모름 -> 멈춤(뒤, 앞 창 0) + 로그 '… 동안 없음 -> 누를 요소의 크롬 창을 모름 - 멈춤'", r.r == false && InStr(r.calls, "FocusLost:뒤#0") && InStr(r.log, "동안 없음 -> 누를 요소의 크롬 창을 모름 - 멈춤"))
; 0.13.0 (사용자 선택 2026-11-11 '2' · '안전장치 빼기'): 다른 프로그램이 앞이거나 '없음'이 이어지면 누를 요소가 든 크롬 창(ref.win)을 한 번 앞으로 가져와 이어 감
;  - 창 100 = 그 요소를 읽은 크롬 창 / 200 메신저(업무 PC 0.12.0 NEXUSCUBE-M.exe) / 400 HK 자기 창 (같은 프로세스) / 500 다른 크롬 창
elW := { x: 10, y: 20, w: 30, h: 40, cx: 25, cy: 40, ref: { p: 778, win: 100 } }
FakeExeOf := Map(100, "chrome.exe", 200, "NEXUSCUBE-M.exe", 300, "", 400, "AutoHotkey64.exe", 500, "chrome.exe")
FakePidOf := Map(400, ProcessExist())
Check("RF-0 누를 요소의 크롬 창 (ClickTargetWin): 읽은 창 100(크롬) / 창 없음·0·요소 없음 0 / 읽은 창이 크롬이 아님(200) 0"
    , ClickTargetWin(elW) == 100 && ClickTargetWin(el) == 0 && ClickTargetWin({ ref: { p: 1, win: 0 } }) == 0 && ClickTargetWin(0) == 0 && ClickTargetWin({ ref: { p: 1, win: 200 } }) == 0)
Check("RF-0b 앞 창이 다른 프로그램인지 (ClickFrontIsOther - 점검 A1·A2·T3): 메신저 참 / 크롬·다른 크롬 창·HK 자기 창·0·이름 못 읽는 창 거짓"
    , (ClickFrontIsOther(200) "|" ClickFrontIsOther(100) "|" ClickFrontIsOther(500) "|" ClickFrontIsOther(400) "|" ClickFrontIsOther(0) "|" ClickFrontIsOther(300)) == "1|0|0|0|0|0")
; 0.23.0 엣지 (사용자 2026-12-11 '엣지에서도'): 엣지 창(600 msedge.exe)도 크롬처럼 - 요소의 창으로 인정 · 다른 프로그램이 아님 / 웨일 등은 여전히 다른 프로그램
FakeExeOf[600] := "msedge.exe", FakeExeOf[700] := "whale.exe"
Check("RF-0c 엣지 창: 허용 브라우저 (IsBrowserExe 크롬·엣지·대소문자 무시 / 웨일 아님) · 요소의 창 600 · 다른 프로그램 아님 / 웨일 창은 요소의 창 0 · 다른 프로그램"
    , (IsBrowserExe("msedge.exe") "|" IsBrowserExe("MSEDGE.EXE") "|" IsBrowserExe("chrome.exe") "|" IsBrowserExe("whale.exe") "|" ClickTargetWin({ ref: { p: 1, win: 600 } }) "|" ClickFrontIsOther(600) "|" ClickTargetWin({ ref: { p: 1, win: 700 } }) "|" ClickFrontIsOther(700)) == "1|1|1|0|600|0|0|1")
; 0.23.0 점검 (사용자 선택 2026-12-11 '같은 브라우저만'): 상담 화면이 든 창(100 크롬)과 다른 브라우저 창(600 엣지)은 다른 프로그램 / 같은 크롬 창(500)은 아님 / 기준 창이 없으면 예전처럼 브라우저
Check("RF-0d 같은 브라우저 판정 (ClickSameBrowser·ClickFrontIsOther 기준 창): 크롬 기준 엣지 앞 참 · 크롬 기준 다른 크롬 거짓 · 엣지 기준 엣지 거짓 · 기준 없음 엣지 거짓"
    , (ClickSameBrowser("msedge.exe", "chrome.exe") "|" ClickSameBrowser("CHROME.EXE", "chrome.exe") "|" ClickSameBrowser("msedge.exe", "") "|" ClickFrontIsOther(600, 100) "|" ClickFrontIsOther(500, 100) "|" ClickFrontIsOther(600, 600) "|" ClickFrontIsOther(600)) == "0|1|1|1|0|0|0")
FakeActOk := true, ClickRefocusN := 0
r := SeqClick("RF-0e 엣지 앞 -> 가져옴", [{ t: 0, h: 600 }], 50, elW)
Check("RF-0e 누르기 전 다른 브라우저(엣지)가 앞 -> 요소의 크롬 창(100)을 앞으로 -> 그대로 누름 + 로그 'CLICK 앞 창 msedge.exe -> 크롬 다시 앞으로 (…ms) - 계속' (0.22.0과 같은 동작)"
    , r.r == true && InStr(r.calls, "Click:778") && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75")
    && RegExMatch(r.log, "^CLICK 앞 창 msedge\.exe -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
FakeExeOf.Delete(600), FakeExeOf.Delete(700)
FakeActOk := true, ClickRefocusN := 0
r := SeqClick("RF-1 메신저 앞 -> 가져옴", [{ t: 0, h: 200 }], 50, elW)
Check("RF-1 누르기 전 다른 프로그램(메신저)이 앞 -> 요소의 크롬 창(100)을 한도 0.75초로 앞으로 -> 그대로 누름 + 로그 'CLICK 앞 창 NEXUSCUBE-M.exe -> 크롬 다시 앞으로 (…ms) - 계속' · 1번 셈"
    , r.r == true && InStr(r.calls, "Click:778@25,40") && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75") && r.logN == 1
    && RegExMatch(r.log, "^CLICK 앞 창 NEXUSCUBE-M\.exe -> 크롬 다시 앞으로 \(\d+ms\) - 계속$") && ClickRefocusN == 1)
FakeActOk := false, ClickRefocusN := 0
r := SeqClick("RF-2 메신저 앞 -> 못 가져옴", [{ t: 0, h: 200 }], 50, elW)
Check("RF-2 못 가져옴 -> 누르지 않고 지금처럼 멈춤(전, 메신저 창) + 로그 '… -> 크롬을 앞으로 못 가져옴 (…ms) - 멈춤'"
    , r.r == false && !InStr(r.calls, "Click:") && InStr(r.calls, "FocusLost:전#200") && InStr(r.calls, "Act:100@0.75")
    && RegExMatch(r.log, "^CLICK 앞 창 NEXUSCUBE-M\.exe -> 크롬을 앞으로 못 가져옴 \(\d+ms\) - 멈춤$"))
FakeActOk := true, ClickRefocusN := 0
r := SeqClick("RF-3 앞 창 0이 계속 -> 가져옴", [{ t: 0, h: 0 }], 50, elW)
Check("RF-3 앞 창 '없음'이 0.5초 넘게 -> 크롬을 앞으로 -> 누름 + 로그 'CLICK 앞 창 없음(0) -> …ms 동안 없음 -> 크롬 다시 앞으로 (…ms) - 계속'"
    , r.r == true && InStr(r.calls, "Click:778") && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75") && r.ms >= 480 && r.logN == 1
    && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 동안 없음 -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
r := SeqClick("RF-4 앞 창 0 -> 80ms 뒤 메신저 -> 가져옴", [{ t: 0, h: 0 }, { t: 80, h: 200 }], 50, elW)
Check("RF-4 앞 창 0 -> 다른 프로그램 -> 크롬을 앞으로 -> 누름 + 로그 '… -> …ms 뒤 다른 창(NEXUSCUBE-M.exe) -> 크롬 다시 앞으로 (…ms) - 계속'"
    , r.r == true && InStr(r.calls, "Click:778") && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 뒤 다른 창\(NEXUSCUBE-M\.exe\) -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
ClickRefocusN := 0
rf5 := ""
Loop 3 {
    r := SeqClick("RF-5 " A_Index "번째", [{ t: 0, h: 200 }], 0, elW)
    rf5 .= r.r
}
r := SeqClick("RF-5 4번째 -> 한도", [{ t: 0, h: 200 }], 0, elW)
Check("RF-5 한 작업 3번까지 가져옴 -> 4번째는 가져오지 않고 멈춤(전) + 로그 '… -> 한 작업에서 3번 넘음 - 멈춤'"
    , rf5 == "111" && r.r == false && !InStr(r.calls, "Click:") && !InStr(r.calls, "Act:") && InStr(r.calls, "FocusLost:전#200")
    && r.log == "CLICK 앞 창 NEXUSCUBE-M.exe -> 한 작업에서 3번 넘음 - 멈춤" && ClickRefocusN == 3)
ClickRefocusN := 0
r := SeqClick("RF-6 HK 자기 창 앞", [{ t: 0, h: 400 }], 50, elW)
Check("RF-6 HK 자기 창(같은 프로세스)이 앞 -> 가져오지 않고 지금처럼 바로 멈춤(전) · 로그 없음 · 세지 않음"
    , r.r == false && !InStr(r.calls, "Click:") && !InStr(r.calls, "Act:") && InStr(r.calls, "FocusLost:전#400") && r.logN == 0 && r.ms < 60 && ClickRefocusN == 0)
r := SeqClick("RF-6b 앞 창 0 -> HK 자기 창", [{ t: 0, h: 0 }, { t: 80, h: 400 }], 50, elW)
Check("RF-6b 앞 창 0 -> HK 자기 창 -> 가져오지 않고 멈춤(전) + 로그 '… 뒤 다른 창(AutoHotkey64.exe) - 멈춤' (0.6.1 그대로)"
    , r.r == false && !InStr(r.calls, "Act:") && InStr(r.calls, "FocusLost:전#400") && RegExMatch(r.log, "^CLICK 앞 창 없음\(0\) -> \d+ms 뒤 다른 창\(AutoHotkey64\.exe\) - 멈춤$"))
FakeActOk := true, ClickRefocusN := 0
r := SeqClick("RF-7 누른 뒤 메신저 -> 가져옴", [{ t: 0, h: 100 }, { t: 30, h: 200 }], 60, elW)
Check("RF-7 누른 뒤 다른 프로그램이 앞 -> 크롬을 앞으로 -> 계속(true) + 로그 'CLICK 누른 뒤 앞 창 NEXUSCUBE-M.exe -> 크롬 다시 앞으로 (…ms) - 계속'"
    , r.r == true && InStr(r.calls, "Click:778") && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75")
    && RegExMatch(r.log, "^CLICK 누른 뒤 앞 창 NEXUSCUBE-M\.exe -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
FakeActOk := false
r := SeqClick("RF-8 누른 뒤 메신저 -> 못 가져옴", [{ t: 0, h: 100 }, { t: 30, h: 200 }], 60, elW)
Check("RF-8 누른 뒤 못 가져옴 -> 지금처럼 멈춤(뒤, 메신저 창) + 로그 'CLICK 누른 뒤 앞 창 NEXUSCUBE-M.exe -> 크롬을 앞으로 못 가져옴 (…ms) - 멈춤'"
    , r.r == false && InStr(r.calls, "FocusLost:뒤#200") && RegExMatch(r.log, "^CLICK 누른 뒤 앞 창 NEXUSCUBE-M\.exe -> 크롬을 앞으로 못 가져옴 \(\d+ms\) - 멈춤$"))
FakeActOk := true, ClickRefocusN := 0
r := SeqClick("RF-9 누른 뒤 앞 창 0이 계속 -> 가져옴", [{ t: 0, h: 100 }, { t: 30, h: 0 }], 60, elW)
Check("RF-9 누른 뒤 앞 창 '없음'이 0.5초 넘게 (업무 PC 0.12.0 F2 10:09:12 경우) -> 크롬을 앞으로 -> 계속 + 로그 'CLICK 누른 뒤 앞 창 없음(0) -> …ms 동안 없음 -> 크롬 다시 앞으로 (…ms) - 계속'"
    , r.r == true && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75") && RegExMatch(r.log, "^CLICK 누른 뒤 앞 창 없음\(0\) -> \d+ms 동안 없음 -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
r := SeqClick("RF-9b 누른 뒤 앞 창 0 -> 메신저 -> 가져옴", [{ t: 0, h: 100 }, { t: 30, h: 0 }, { t: 150, h: 200 }], 60, elW)
Check("RF-9b 누른 뒤 앞 창 '없음' -> 다른 프로그램(메신저)이 앞 -> 크롬을 앞으로 -> 계속 + 로그 'CLICK 누른 뒤 앞 창 없음(0) -> …ms 뒤 다른 창(NEXUSCUBE-M.exe) -> 크롬 다시 앞으로 (…ms) - 계속' (점검 C5)"
    , r.r == true && !InStr(r.calls, "FocusLost") && InStr(r.calls, "Act:100@0.75") && RegExMatch(r.log, "^CLICK 누른 뒤 앞 창 없음\(0\) -> \d+ms 뒤 다른 창\(NEXUSCUBE-M\.exe\) -> 크롬 다시 앞으로 \(\d+ms\) - 계속$"))
r := SeqClick("RF-10 누른 뒤 다른 크롬 창", [{ t: 0, h: 100 }, { t: 30, h: 500 }], 60, elW)
Check("RF-10 누른 뒤 다른 크롬 창이 앞 -> 가져오지 않고 지금처럼 멈춤(뒤) · 로그 없음", r.r == false && !InStr(r.calls, "Act:") && InStr(r.calls, "FocusLost:뒤#500") && r.logN == 0)
r := SeqClick("RF-11 누른 뒤 HK 자기 창", [{ t: 0, h: 100 }, { t: 30, h: 400 }], 60, elW)
Check("RF-11 누른 뒤 HK 자기 창이 앞 -> 가져오지 않고 지금처럼 멈춤(뒤) · 로그 없음", r.r == false && !InStr(r.calls, "Act:") && InStr(r.calls, "FocusLost:뒤#400") && r.logN == 0)
FakeExeOf := Map(), FakePidOf := Map(), FakeActOk := true, ClickRefocusN := 0
IsMacroRunning := false
Check("실행 중 아님 -> false", SafeClick(el) == false)

; 4) 시작 등록 안내 (design_base 7.2 T4)
Calls := []
FakeMissing := "메인 상담창 / 소프트폰"
r := StartupWindowRegistration("⚠️ 비상 중지 - 다시 시작 (로그 확인) · ")   ; 7.4.0 툴팁 간소화: 시작 코드가 넘기는 접두와 같은 꼴 (0.6.0 UI/UX 기호 정리: 🛑·📌 -> ⚠️)
Check("빠짐 -> true + 접두 + 타이머", r == true && RegGuide.active && InStr(Calls[1], "Tip:⚠️ 비상 중지 - 다시 시작 (로그 확인) · ⚠️ 창 등록 필요: 메인 상담창 / 소프트폰 - 브라우저 창 클릭"))
Check("7.4.0 등록 안내 한 줄", !InStr(Calls[1], "`n"))
SetTimer(RegGuideTick, 0)
FakeMissing := ""
Check("다 있음 -> false", StartupWindowRegistration() == false)
; 0.9.0 (사용자 2026-11-10 '창 등록은 자동, 필요할 때만 수동'): 안내 전에 빈 등록을 자동으로 채워 봄 (WinAutoRegisterMissing - 시험 t12) -> 자동 등록한 것은 꼬리 ' · … 자동 등록'
Calls := [], FakeAuto := "상담 창", FakeMissing := "소프트폰", an := "?"
r := StartupWindowRegistration("", " · HUD 꺼짐 (F7)", &an)
Check("0.9.0 자동 등록 뒤에도 빠짐 -> 안내 + 자동 등록 꼬리(HUD 꺼짐 앞) / autoNote", r == true && Calls.Length && Calls[1] == "Tip:⚠️ 창 등록 필요: 소프트폰 - 브라우저 창 클릭 · 상담 창 자동 등록 · HUD 꺼짐 (F7)" && an == " · 상담 창 자동 등록")
SetTimer(RegGuideTick, 0)
Calls := [], FakeAuto := "상담 창·소프트폰 창", FakeMissing := "", an := "?"
r := StartupWindowRegistration("", "", &an)
Check("  모두 자동 등록 -> false (안내 없음·툴팁 없음 - 시작 코드가 '준비'에 꼬리) / autoNote", r == false && Calls.Length == 0 && an == " · 상담 창·소프트폰 창 자동 등록")
FakeAuto := "", an := "?"
StartupWindowRegistration("", "", &an)
Check("  자동 등록 없음 -> autoNote 빈 값", an == "")
ExitApp(0)

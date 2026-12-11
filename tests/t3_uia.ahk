#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line " " e.What "`n", "*", "UTF-8"), ExitApp(1)))
; [3단계 흉내 실행] 실제 블록(t3_blocks.ahk - make_t3.ps1로 뗌) + 가짜 스캔·가짜 누르기 (화면·창·키·클릭 없음)
;  T2 소프트폰 B9 / T3 Scan 가지 7개 / T4 c43 고르기 / 기타 (SoftReservePlan, TreeFromArray, WaitDrawerTreeItem 인정 시점)
#Include 생성\t3_blocks.ahk

global IsMacroRunning := true, WaitScale := 1.0, LogLines := [], MacroName := "", MacroStartTick := 0, CurrentPhoneNumber := ""   ; MacroName·MacroStartTick: 결정 읽기 해석 머리 (점검 D1)
Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg rawTail)
}
global PassN := 0, FailN := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
HasLogT(s) {   ; 0.21.0: 로그 줄 가운데 정확히 같은 줄이 있는지
    for x in LogLines
        if (x == s)
            return true
    return false
}
Check(name, cond, info := "") {
    global PassN, FailN
    if (cond)
        PassN++
    else
        FailN++, Out("FAIL " name (info != "" ? " | " info : ""))
}

; ---------- 가짜 요소·가짜 스캔 ----------
class FE {
    __New(name, ct, x := 0, y := 0, w := 10, h := 10, off := false, cls := "") {
        this.Name := name, this.CT := ct, this.Off := off, this.Cls := cls, this.Enabled := 1
        this.rx := x, this.ry := y, this.rw := w, this.rh := h
    }
    Rect => { x: this.rx, y: this.ry, w: this.rw, h: this.rh, cx: this.rx + this.rw // 2, cy: this.ry + this.rh // 2, ref: this }
}
class FS {
    __New(a, n := -2) {
        this.a := a, this.n := (n == -2) ? a.Length : n, this.ok := (this.n > 0)
    }
    __Enum(nv) => this.a.__Enum(nv)
}
global NextScan := 0, ScanN := 0   ; ScanN: 화면 읽기 횟수 (최적화 F3-3 - 끌어오기가 다시 읽지 않는지)
FakeScan(cls, hwnd, cond, tag := "", kind := "base", fill := 0) {   ; (fill: 0.12.0 Scan 다섯째 인자 - 찬 화면 판정 조건)
    global NextScan, ScanN
    ScanN++
    return NextScan
}
global CondTypes := ""
CondSpy(cls, types*) {   ; CondCT 대신 - 받은 종류를 기록 (최적화 F3-4 wantBtn)
    global CondTypes
    t := ""
    for c in types
        t .= (A_Index > 1 ? "," : "") c
    CondTypes := t
    return 1
}
; v7.0.0 ScrollSendIntoView의 고르기 그대로 (다시 읽던 때 - 스크롤 요청 대신 대상을 돌려줌 / 최적화 F3-3 같음 비교용)
OldScrollPick(sc, minY, tabMinY) {
    if !sc.ok
        return { what: "", el: 0 }
    panel := 0, tab := 0, titles := [], bodies := []
    for el in sc {
        ct := el.CT
        name := (ct == 50004 || ct == 50019 || ct == 50033) ? Trim(el.Name) : ""
        if ((ct == 50033 && name == "발송업무" && !panel) || (ct == 50019 && name == "발송업무" && !tab)
            || (ct == 50004 && (name == "제목" || name == "내용"))) {
            rc := el.Rect
            if (rc.w > 0 && rc.h > 0 && (ct != 50004 || rc.w > 100)) {
                item := { el: el, rc: rc, off: el.Off }
                if (ct == 50033)
                    panel := item
                else if (ct == 50019)
                    tab := item
                else
                    (name == "제목") ? titles.Push(item) : bodies.Push(item)
            }
        }
    }
    Hidden(it, lim) => (it.off || it.rc.cy < lim)
    InPanel(it) => (it.rc.cx >= panel.rc.x && it.rc.cx <= panel.rc.x + panel.rc.w && it.rc.cy >= panel.rc.y && it.rc.cy <= panel.rc.y + panel.rc.h)
    FirstInPanel(list) {
        for it in list
            if InPanel(it)
                return it
        return 0
    }
    target := 0, what := ""
    if (panel) {
        t := FirstInPanel(titles), b := FirstInPanel(bodies)
        if (t && Hidden(t, minY))
            target := t, what := "제목 칸"
        else if (b && Hidden(b, minY))
            target := b, what := "내용 칸"
        else if (!t || !b)
            target := panel, what := "패널"
    } else if (tab && Hidden(tab, tabMinY ? tabMinY : minY)) {
        target := tab, what := "탭"
    }
    return { what: what, el: target ? target.el : 0 }
}
global OrigScan := UIAHelper.GetOwnPropDesc("Scan")
UIAHelper.DefineProp("Scan", { Call: FakeScan })
UIAHelper.DefineProp("CondCT", { Call: (cls, types*) => 1 })
UIAHelper.DefineProp("CondNameNotEmpty", { Call: (cls) => 1 })
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })   ; 0.12.0: 이름 일부 일치를 못 쓰는 것으로 = 지금 조건 (좁힌 조건은 끝 NR 절)

; ==========================================================
; T2 소프트폰 업무예약 + 콜대기 (design_review B9 합친 초안 - 반환 { r, why, reservePressed })
; ==========================================================
global Clicks := [], ClickRet := Map(), TogSeq := []
FakeClick(cls, el, x, y, &why := "") {
    global Clicks, ClickRet
    Clicks.Push(el.Name)
    r := ClickRet.Has(el.Name) ? ClickRet[el.Name] : "Invoke"
    if (r == "")
        why := "누를 동작 없음(가짜)"
    return r
}
; 체크 상태: TogSeq 앞에서 하나씩 (마지막 값은 계속) / 누른 뒤에는 TogAfter
global TogBefore := 0, TogAfter := 0, TogHook := 0   ; TogHook: 0.13.1 체크 상태를 읽을 때마다 부름 (누르기 직전 상태 칸이 바뀌는 흉내)
FakeToggle(cls, el, live := false) {
    global Clicks, TogBefore, TogAfter, TogHook
    if IsObject(TogHook)
        TogHook.Call()
    return Clicks.Length ? TogAfter : TogBefore
}
UIAHelper.DefineProp("ClickElement", { Call: FakeClick })
UIAHelper.DefineProp("GetToggleState", { Call: FakeToggle })

Soft(els, before, after := 0, n := -2) {
    global NextScan, Clicks, TogBefore, TogAfter
    NextScan := FS(els, n), Clicks := [], TogBefore := before, TogAfter := after
    FlowScan.softCell := 0, FlowScan.softCellWin := 0, FlowScan.softFindWhy := ""   ; (0.13.1: 누르기 직전 다시 읽기가 기억한 칸 없이 이 화면에서 찾게)
    t0 := A_TickCount
    r := FlowScan.SoftphoneReserveAndCallWait(123)
    r.ms := A_TickCount - t0
    return r
}
chk := () => FE("업무예약", 50002)
lab := () => FE("업무예약", 50020)
btn := () => FE("콜대기", 50000)

r := Soft([chk(), FE("통화중", 50020), btn()], 0)
Check("T2-1 통화중 r2", r.r == 2 && Clicks.Length == 0, r.r " / 누름 " Clicks.Length)
; 0.13.0 (사용자 2026-11-11 "발신 중이랑 통화 중일 때만 그 부분을 스킵하고 CSMS부터 확인"): 상태 칸 '발신중'도 r 2 (dial 참 - 아무것도 안 누름)
r := Soft([chk(), FE(" 발신중" Chr(0xA0), 50020), btn()], 0)
Check("T2-1b 발신중(글자 50020 - 다듬은 이름) r2 · dial 참 · 누름 0 / 통화중 r2는 dial 거짓", r.r == 2 && r.dial && Clicks.Length == 0 && !Soft([chk(), FE("통화중", 50020), btn()], 0).dial, r.r " / 누름 " Clicks.Length)
r1b := Soft([chk(), FE("발신중", 50020, 0, 0, 10, 10, true), btn()], 0, 1)
r2b := Soft([chk(), FE("발신중", 50000), btn()], 0, 1)
r3b := Soft([chk(), FE("발신중 안내", 50020), btn()], 0, 1)
Check("T2-1c 화면 밖 발신중·글자 요소가 아닌 발신중·'발신중 안내'(다른 글)는 넘기지 않음 -> 업무예약·콜대기 r1", r1b.r == 1 && r2b.r == 1 && r3b.r == 1 && !r1b.dial, r1b.r "/" r2b.r "/" r3b.r)
; 0.13.1 (업무 PC 0.13.0 로그 2026-11-11 16:01:19 - 사용자 '발신중에 f1 눌렀을 때 진행이 안 됨'): 판정 로그 + 누르기 직전 상태 칸 다시 읽기
LogLines := []
Soft([chk(), FE("후처리", 50020), btn()], 0, 1), Soft([chk(), btn()], 0, 1), Soft([chk(), FE("통화중", 50020), btn()], 0), Soft([chk(), FE("발신중", 50020), btn()], 0)
Check("T2-1d 판정 로그 (본 상태 낱말 - 고정 낱말만): 후처리 -> 업무예약·콜대기 / 상태 칸 없음 '그 밖' / 통화중·발신중 -> 안 누름"
    , NrLog("F1   소프트폰 상태 '후처리' -> 업무예약·콜대기") && NrLog("F1   소프트폰 상태 '그 밖' -> 업무예약·콜대기")
    && NrLog("F1   소프트폰 상태 '통화중' -> 업무예약·콜대기 안 누름 (고객정보 추출로)") && NrLog("F1   소프트폰 상태 '발신중' -> 업무예약·콜대기 안 누름 (고객정보 추출로)"))
stc := FE("대기", 50020)
SetDial() {
    global stc
    stc.Name := "발신중"
}
TogHook := SetDial, LogLines := []
r := Soft([chk(), stc, btn()], 0, 1)
TogHook := 0
Check("T2-1e 업무예약 누르기 직전 상태 칸이 '발신중'으로 바뀜 -> 아무것도 안 누름 · r 2·dial · 로그", r.r == 2 && r.dial && Clicks.Length == 0 && !r.reservePressed
    && NrLog("F1   소프트폰 상태 '대기' -> 업무예약·콜대기") && NrLog("F1   소프트폰 상태가 업무예약 누르기 직전 '발신중' -> 누르지 않음 (고객정보 추출로)"), r.r " / 누름 " Clicks.Length)
stc := FE("대기", 50020)
SetCallAfterPress() {
    global stc, Clicks
    if (Clicks.Length)
        stc.Name := "통화중"
}
TogHook := SetCallAfterPress, LogLines := []
r := Soft([chk(), stc, btn()], 0, 1)
TogHook := 0
Check("T2-1f 업무예약을 누른 뒤 콜대기 누르기 직전 '통화중' -> 콜대기 안 누름 · r 2 (dial 아님) · reservePressed 그대로 · 로그"
    , r.r == 2 && !r.dial && Clicks.Length == 1 && Clicks[1] == "업무예약" && r.reservePressed
    && NrLog("F1   소프트폰 상태가 콜대기 누르기 직전 '통화중' -> 누르지 않음 (고객정보 추출로 - 업무예약은 누름)"), r.r " / 누름 " Clicks.Length)
r := Soft([chk(), FE("대기", 50020), btn()], 0, 1)
Check("T2-1g (대조) 누르기 직전에도 '대기' -> 지금처럼 업무예약·콜대기 r1", r.r == 1 && Clicks.Length == 2, r.r " / 누름 " Clicks.Length)
r := Soft([], 0, 0, 0)
Check("T2-2a 요소 0개 r0", r.r == 0 && InStr(r.why, "찾지 못함") && Clicks.Length == 0, r.why)
r := Soft([], 0, 0, -1)
Check("T2-2b 읽기 실패 r0", r.r == 0 && InStr(r.why, "읽지 못함") && Clicks.Length == 0, r.why)
r := Soft([FE("기타", 50000)], 0)
Check("T2-3 업무예약·콜대기 없음 r0", r.r == 0 && InStr(r.why, "찾지 못함") && Clicks.Length == 0, r.why)
; 0.20.2 (업무 PC 0.20.1 로그 2026-11-19 - 소프트폰 창 앞에 고객 화면): 창 제목에 Softphone이 없으면 이유만 바뀜 (누름 0 그대로)
origFront := FlowScan.GetOwnPropDesc("SoftFrontNotSoft")
FlowScan.DefineProp("SoftFrontNotSoft", { Call: (cls, h) => true })
r := Soft([FE("기타", 50000)], 0)
FlowScan.DefineProp("SoftFrontNotSoft", origFront)
Check("T2-3b 제목에 Softphone 없음 -> 이유 '앞 화면이 소프트폰이 아님' r0 · 누름 0", r.r == 0 && InStr(r.why, "앞 화면이 소프트폰이 아님") && Clicks.Length == 0, r.why)
r := Soft([FE("기타", 50000)], 0)
Check("T2-3c 제목을 못 읽음(가짜 창) -> 예전 이유 그대로", r.r == 0 && InStr(r.why, "찾지 못함"), r.why)
r := Soft([lab(), btn()], 0)
Check("T2-4 글자만 r0 (#36b)", r.r == 0 && InStr(r.why, "글자만") && Clicks.Length == 0 && !r.reservePressed, r.why)
r := Soft([btn()], 0)
Check("T2-4b 체크 없고 콜대기만 r0 (#36b)", r.r == 0 && Clicks.Length == 0, r.why)
r := Soft([chk(), btn()], -1)
Check("T2-5a 상태 -1 r0, 누름 0", r.r == 0 && InStr(r.why, "읽지 못함") && Clicks.Length == 0, r.why)
r := Soft([chk(), btn()], 2)
Check("T2-5b 상태 2 r0", r.r == 0 && InStr(r.why, "애매") && Clicks.Length == 0, r.why)
; 점검 G2 (2026-10-26): F1 업무예약·콜대기 판단 읽기도 결정 읽기에 기억 (why는 고정 낱말 - 허용 키)
r := Soft([lab(), btn()], 0)
Check("T2-G2 업무예약 판단 결과 Keep (r·why·reservePressed)", FlowScan.kept.name == "SoftphoneReserveAndCallWait" && FlowScan.kept.res.r == 0 && FlowScan.kept.res.why == r.why && FlowScan.kept.res.reservePressed == 0)
r := Soft([chk(), FE("통화중", 50020), btn()], 0)
Check("T2-G2b 통화중 길도 Keep", FlowScan.kept.name == "SoftphoneReserveAndCallWait" && FlowScan.kept.res.r == 2)
r := Soft([chk(), btn()], 0, 1)
Check("T2-6 0 -> 누름 1번 -> 켜짐 r1", r.r == 1 && r.reservePressed && Clicks.Length == 2 && Clicks[1] == "업무예약" && Clicks[2] == "콜대기", r.r " / " Clicks.Length)
LogLines := []
r := Soft([chk(), btn()], 0, 0)
Check("T2-7 계속 0 -> 약 1.5초 뒤 r0·reservePressed", r.r == 0 && r.reservePressed && Clicks.Length == 1 && r.ms >= 1400 && r.ms < 2500 && InStr(r.why, "확인 안 됨"), r.ms "ms / " r.why)
Check("T2-7 로그 'SOFT 업무예약 체크 누름 (Invoke)' (0.13.1: 앞에 F1 판정 줄이 있어 첫 줄이 아님)", NrLog("SOFT 업무예약 체크 누름 (Invoke)") >= 1, LogLines.Length ? LogLines[1] : "")
ClickRet["업무예약"] := ""
r := Soft([chk(), btn()], 0, 1)
Check("T2-8 누르기 실패 r0, reservePressed 거짓", r.r == 0 && !r.reservePressed && InStr(r.why, "누를 동작") && Clicks.Length == 1, r.why)
ClickRet.Delete("업무예약")
r := Soft([chk()], 1)
Check("T2-9 켜짐 + 콜대기 없음 r-1", r.r == -1 && Clicks.Length == 0, r.r)
ClickRet["콜대기"] := ""
r := Soft([chk(), btn()], 1)
Check("T2-10 켜짐 + 콜대기 누르기 실패 r-1", r.r == -1 && Clicks.Length == 1, r.r)
ClickRet.Delete("콜대기")
r := Soft([chk(), btn()], 1)
Check("T2-11 켜짐 + 콜대기 r1 (체크는 안 누름)", r.r == 1 && Clicks.Length == 1 && Clicks[1] == "콜대기", r.r)
StopNow() {
    global IsMacroRunning
    IsMacroRunning := false
}
SetTimer(StopNow, -300)
r := Soft([chk(), btn()], 0, 0)
IsMacroRunning := true
Check("T2-12 대기 중 중지 -> '중지됨'", r.r == 0 && r.why == "중지됨" && r.ms < 1200, r.why " " r.ms "ms")
; SoftReservePlan (f1 3-2 순수 함수)
Check("Plan pass", SoftReservePlan(true, false, 1) == "pass")
Check("Plan press", SoftReservePlan(true, true, 0) == "press")
Check("Plan 글자만", InStr(SoftReservePlan(false, true, -1), "글자만"))
Check("Plan 없음", InStr(SoftReservePlan(false, false, -1), "찾지 못함"))
Check("Plan -1", InStr(SoftReservePlan(true, false, -1), "읽지 못함"))
Check("Plan 2", InStr(SoftReservePlan(true, false, 2), "애매"))

; ==========================================================
; T3 Scan 가지 7개 (실제 Scan·ScanInner + 가짜 루트·목록·깨우기) - 각 20ms 미만
; ==========================================================
UIAHelper.DefineProp("Scan", OrigScan)   ; 실제 Scan으로 되돌림 (아래 가짜는 그 안에서 부르는 것만)
global Cs := {}, WakeForce := 0, FindCalls := 0
UIAHelper.DefineProp("Init", { Call: (cls) => true })
global OrigTreeFilled := UIAHelper.GetOwnPropDesc("TreeFilled"), OrigHasMatch := UIAHelper.GetOwnPropDesc("HasMatch")   ; 0.12.0 nr-1 시험(T3-10)이 실제 TreeFilled로 되돌려 씀
FakeWake(cls, hwnd, force := false) {
    global WakeForce
    if (force)
        WakeForce++
    return 200                          ; 렌더 창 (최상위 창 100과 다름)
}
FakeRoot(cls, h) => Cs.root ? { kind: "root" } : 0
FakeFind(cls, root, cond, kind := "base") {
    global FindCalls
    FindCalls++
    return Cs.arr ? { len: Cs.len } : 0
}
UIAHelper.DefineProp("WakeChromeAccessibility", { Call: FakeWake })
UIAHelper.DefineProp("ElementFromHandle", { Call: FakeRoot })
UIAHelper.DefineProp("FindAllElements", { Call: FakeFind })
UIAHelper.DefineProp("ArrLen", { Call: (cls, arr) => arr ? arr.len : 0 })
UIAHelper.DefineProp("TreeFilled", { Call: (cls, el, n, cond) => Cs.filled })
UIAHelper.DefineProp("TopOf", { Call: (cls, h) => 100 })
FakeUseTop(cls, top, cond, &root, &arr, &len, kind := "base") {
    if (!Cs.doc)
        return false
    root := { kind: "doc" }, arr := { len: Cs.doc }, len := Cs.doc
    return true
}
UIAHelper.DefineProp("UseTopDoc", { Call: FakeUseTop })
ScanCase(name, c, cond := 1) {
    global Cs, WakeForce, FindCalls, LogLines
    Cs := c, WakeForce := 0, FindCalls := 0, LogLines := []
    t0 := A_TickCount
    sc := UIAHelper.Scan(55, cond, "시험")
    sc.ms := A_TickCount - t0
    return sc
}
UIAHelper.TopReadMap := Map()
sc := ScanCase("1", { root: 1, arr: 1, len: 10, filled: true, doc: 0 })
Check("T3-1 렌더 정상", sc.ok && sc.n == 10 && !UIAHelper.TopReadMap.Count && sc.ms < 20 && UIAHelper.lastLen == 10 && UIAHelper.lastHwnd == 55, sc.n " " sc.ms "ms")
sc := ScanCase("2", { root: 1, arr: 1, len: 0, filled: false, doc: 7 })
Check("T3-2 렌더 빔 + 웹 문서 참 -> 기억·로그 1줄", sc.ok && sc.n == 7 && UIAHelper.TopReadMap.Has(100) && LogLines.Length == 1 && InStr(LogLines[1], "웹 문서에서 읽음") && sc.ms < 20, sc.n " / 로그 " LogLines.Length)
sc := ScanCase("2b", { root: 1, arr: 1, len: 0, filled: false, doc: 7 })
Check("T3-2b 두 번째는 로그 없음", sc.ok && LogLines.Length == 0, LogLines.Length)
sc := ScanCase("3", { root: 1, arr: 1, len: 9, filled: true, doc: 0 })
Check("T3-3 기억된 창 + 렌더 참 -> 기억 지움", sc.ok && sc.n == 9 && !UIAHelper.TopReadMap.Has(100) && LogLines.Length == 1 && InStr(LogLines[1], "다시 읽힘") && sc.ms < 20, LogLines.Length)
sc := ScanCase("4", { root: 1, arr: 1, len: 0, filled: false, doc: 0 })
Check("T3-4 렌더·웹 문서 모두 빔 -> -1, 강제 깨우기 1번 (120ms 대기 없음)", !sc.ok && sc.n == -1 && WakeForce == 1 && sc.ms < 20 && UIAHelper.lastLen == -1, sc.n " / 깨우기 " WakeForce " / " sc.ms "ms")
sc := ScanCase("4b", { root: 1, arr: 1, len: 3, filled: false, doc: 0 })
Check("T3-4b 빈 트리지만 3개 -> 정상 3 (v6와 같음)", sc.ok && sc.n == 3 && WakeForce == 1, sc.n)
sc := ScanCase("5", { root: 1, arr: 1, len: 0, filled: true, doc: 0 })
Check("T3-5 단추 있는 정상 화면 0개 -> n 0", !sc.ok && sc.n == 0 && sc.ms < 20, sc.n)
sc := ScanCase("6", { root: 1, arr: 1, len: 10, filled: true, doc: 0 }, 0)
Check("T3-6 조건 0 -> -1 (전체 스캔 안 함)", !sc.ok && sc.n == -1 && FindCalls == 0 && sc.ms < 20 && LogLines.Length == 1, sc.n " / 로그 " LogLines.Length)
sc := ScanCase("6b", { root: 1, arr: 1, len: 10, filled: true, doc: 0 }, 0)
Check("T3-6b 조건 0 로그는 1번만 (LogOnce)", LogLines.Length == 0, LogLines.Length)
sc := ScanCase("7", { root: 0, arr: 1, len: 10, filled: true, doc: 0 })
Check("T3-7 렌더 루트 못 받음 -> -1, 목록 요청 없음", !sc.ok && sc.n == -1 && FindCalls == 0 && sc.ms < 20, sc.n " / " FindCalls)
sc := ScanCase("8", { root: 1, arr: 0, len: 10, filled: true, doc: 0 })
Check("T3-8 목록 못 받음 -> -1", !sc.ok && sc.n == -1, sc.n)
; 점검 G1·L3 (2026-10-26): 진단이 아닌 읽기는 결정 읽기 값(decTag·decLen·decHwnd·decTick)도 한 문장으로 / 이름표 '진단'은 lastLen·lastHwnd만
UIAHelper.decTag := "", UIAHelper.decTick := 0
sc := ScanCase("9", { root: 1, arr: 1, len: 10, filled: true, doc: 0 })
Check("T3-9 진단 아닌 읽기 = 결정 읽기 값도", UIAHelper.decTag == "시험" && UIAHelper.decLen == 10 && UIAHelper.decHwnd == 55 && UIAHelper.decTick > 0 && UIAHelper.lastLen == 10)
t9 := UIAHelper.decTick
Cs := { root: 1, arr: 1, len: 4, filled: true, doc: 0 }
sc := UIAHelper.Scan(66, 1, "진단")
Check("T3-9b 이름표 '진단' = lastLen·lastHwnd만 (결정 읽기 값 그대로)", sc.n == 4 && UIAHelper.lastLen == 4 && UIAHelper.lastHwnd == 66 && UIAHelper.decTag == "시험" && UIAHelper.decLen == 10 && UIAHelper.decHwnd == 55 && UIAHelper.decTick == t9)
; T3-10 0.12.0 점검 nr-1·nr-2: 실제 TreeFilled(단추 확인 HasMatch·지금 조건 세기 CountOf만 가짜) - 좁힌 조건 읽기(Scan 다섯째 인자)의 빈 화면 판정이
;  지금 조건으로 읽던 0.11.0과 같은지 ('지금 조건 5개 이상 또는 단추 있음'이면 찬 화면 / 빈 화면이어도 지금 조건 1~4개면 0)
;  (0.13.0: 엔진이 간 길 lastWay를 빼며 그 확인을 뺌 - 세기·깨우기 수로 같은 길을 봄)
UIAHelper.DefineProp("TreeFilled", OrigTreeFilled)
global FillBtn := true, FillCount := 0, FillCountN := 0
FakeCountOf(cls, el, cond) {
    global FillCount, FillCountN
    FillCountN += 1
    return FillCount
}
UIAHelper.DefineProp("HasMatch", { Call: (cls, el, scope, cond) => FillBtn })
UIAHelper.DefineProp("CountOf", { Call: FakeCountOf })
ScanFill(c, btn, cnt, fill) {
    global Cs, WakeForce, FindCalls, LogLines, FillBtn, FillCount, FillCountN
    Cs := c, WakeForce := 0, FindCalls := 0, LogLines := [], FillBtn := btn, FillCount := cnt, FillCountN := 0
    return UIAHelper.Scan(55, 1, "시험", "base", fill)
}
sc := ScanFill({ root: 1, arr: 1, len: 2, doc: 0 }, true, 0, "지금")
Check("T3-10a 좁힌 2개 + 단추 있음 -> 찬 화면 n 2 · 세지 않음 · 깨우기 없음", sc.n == 2 && FillCountN == 0 && WakeForce == 0, sc.n "/" FillCountN "/" WakeForce)
sc := ScanFill({ root: 1, arr: 1, len: 0, doc: 0 }, false, 7, "지금")
Check("T3-10b 좁힌 0개 + 단추 없음 + 지금 조건 7개 -> 찬 화면 n 0 (예전 초안은 -1) · 1번 셈 · 웹 문서·깨우기 없음", sc.n == 0 && FillCountN == 1 && WakeForce == 0, sc.n "/" FillCountN "/" WakeForce)
sc := ScanFill({ root: 1, arr: 1, len: 0, doc: 0 }, false, 3, "지금")
Check("T3-10c 좁힌 0개 + 단추 없음 + 지금 조건 3개 -> 빈 화면(깨우기 1번)이지만 n 0 (0.11.0도 그 3개를 읽어 판정)", sc.n == 0 && FillCountN == 1 && WakeForce == 1, sc.n "/" FillCountN "/" WakeForce)
sc := ScanFill({ root: 1, arr: 1, len: 0, doc: 0 }, false, 0, "지금")
Check("T3-10d 지금 조건도 0개 -> -1 (0.11.0과 같음) · 깨우기 1번", sc.n == -1 && WakeForce == 1, sc.n "/" WakeForce)
sc := ScanFill({ root: 1, arr: 1, len: 0, doc: 0 }, false, 3, 0)
Check("T3-10e 다섯째 인자 없음(좁히지 않은 읽기) -> 예전 그대로 -1 · 세지 않음", sc.n == -1 && FillCountN == 0, sc.n "/" FillCountN)
sc := ScanFill({ root: 1, arr: 1, len: 2, doc: 4 }, false, 0, "지금")
Check("T3-10f 빈 화면 + 웹 문서 참 -> 웹 문서 4개 · 깨우기 없음", sc.n == 4 && WakeForce == 0, sc.n "/" WakeForce)
sc := ScanFill({ root: 1, arr: 1, len: 9, doc: 0 }, false, 0, "지금")
Check("T3-10g 5개 이상 -> 단추 확인·세기 없음", sc.n == 9 && FillCountN == 0, sc.n "/" FillCountN)
Check("T3-10h 끝난 뒤 찬 화면 판정 조건은 되돌림 (다음 읽기에 남지 않음)", UIAHelper.fillCond == 0, UIAHelper.fillCond)
; T3-11 0.13.0 읽은 창: 스캔 결과(UIAScan)에 Scan에 넘긴 창이 담김 -> 열거한 요소마다 UIAEl.win (SafeClick 앞 창 바로잡기의 '누를 요소가 든 크롬 창' - 열거는 t3_real WIN-1)
sc := ScanFill({ root: 1, arr: 1, len: 9, doc: 0 }, false, 0, 0)
sc0 := ScanFill({ root: 1, arr: 1, len: 0, doc: 0 }, false, 0, 0)
Check("T3-11 0.13.0 스캔 결과의 읽은 창 = Scan에 넘긴 창 55 · 요소 없는 결과는 0 · 감싸개 win 인자", sc.win == 55 && sc0.win == 0 && UIAEl(0, false, 77).win == 77 && UIAEl(0).win == 0, sc.win "/" sc0.win)
sc := 0, sc0 := 0
UIAHelper.DefineProp("TreeFilled", { Call: (cls, el, n, cond) => Cs.filled }), UIAHelper.DefineProp("HasMatch", OrigHasMatch)
UIAHelper.TopReadMap := Map()

; ==========================================================
; T4 c43 고르기 (가짜 요소 영역 목록)
; ==========================================================
UIAHelper.DefineProp("Scan", { Call: FakeScan })
UIAHelper.DefineProp("GetSelectedState", { Call: (cls, el) => 1 })
UIAHelper.DefineProp("GetValue", { Call: (cls, el, &hasPat := false) => (hasPat := !el.HasOwnProp("noPat"), (hasPat && el.HasOwnProp("val")) ? el.val : "") })   ; (7.7.1: 실제 GetValue처럼 hasPat을 채움 - noPat이면 값 패턴 없음)
UIAHelper.DefineProp("GetExpandState", { Call: (cls, el) => -1 })
UIAHelper.DefineProp("InSubList", { Call: (cls, el, listName) => false })
geo := { left: 0, top: 0, right: 1936, bottom: 1048 }
dlgEl := FE("검색 도구", 50032, 0, 500, 840, 480)
tab   := FE("제품검색", 50019, 20, 520, 80, 20)
srch  := FE("Search", 50004, 30, 600, 200, 20)
sv1   := FE("저장", 50000, 700, 900, 50, 20)
mn1   := FE("최소화", 50000, 600, 900, 50, 20)
rs1   := FE("초기화", 50000, 500, 900, 50, 20)
util  := FE("검색 도구", 50000, 10, 1000, 80, 20)
d := FlowScan.DrawerFromArray(FS([tab, srch, sv1, mn1, rs1, util]), geo)
Check("T4-1 서랍 창 없음 -> 단추·Search 모두 0 (7.0.3: 최소화·초기화 칸 없음)", d.isSearchOpen && !d.saveBtn && !d.searchInput && d.utilityBtn && !d.HasOwnProp("minBtn") && !d.HasOwnProp("resetBtn"))
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, mn1, rs1, util]), geo)
Check("T4-2b 서랍 창 안 하나씩 ref (저장·Search)", d.saveBtn && d.saveBtn.ref == sv1 && d.searchInput.ref == srch && !d.HasOwnProp("minBtn"))
sv2 := FE("저장", 50000, 760, 900, 50, 20)
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, sv2, mn1, rs1, util]), geo)
Check("T4-3 서랍 창 안 [저장] 2개 -> saveBtn 0, 나머지 그대로", !d.saveBtn && d.searchInput && d.utilityBtn)
svOut := FE("저장", 50000, 1200, 900, 50, 20)
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, svOut, mn1, rs1, util]), geo)
Check("T4-3b 서랍 창 밖 [저장]은 세지 않음", d.saveBtn && d.saveBtn.ref == sv1)
; 0.21.0 서랍 창 자손으로 셈 (다른 분 PC 0.20.1 '[저장] 단추 못 찾음' - 짧은 창에서 레코드 편집 칸 [저장]이 서랍 사각형 안에 겹침, 개발 PC 실측 2026-11-19)
;  - 위 T4-1~3b는 가짜 서랍 창 요소(FE)라 진짜 DrawerKids가 하위 찾기를 못 해(0) 예전 규칙(사각형 안 + 높이 하한)으로 그대로 통과 = '자손 확인 실패면 예전 규칙' 시험
Check("T4-5a 자손 확인 실패 -> 예전 규칙 (위 T4-3: 2개 -> saveN 2 · 로그 '서랍 자손 확인 못 함')", FlowScan.DrawerKids({ x: 0, y: 500, w: 840, h: 480, ref: dlgEl }) == 0
    && HasLogT("UIA  서랍 판정: 서랍 자손 확인 못 함 -> 사각형 안 + 높이 하한 ([저장] 2개)"))
global KidsQ := 0, KidsN := 0
origKids := FlowScan.GetOwnPropDesc("DrawerKids")
KidsFake(cls, dlg) {
    global KidsN, KidsQ
    KidsN++
    return KidsQ
}
FlowScan.DefineProp("DrawerKids", { Call: KidsFake })
svRec := FE("저장", 50000, 720, 940, 59, 32)   ; 레코드 편집 칸 [저장] (서랍 사각형 안 · 서랍 자손 아님 - 개발 PC 1497x872 실측 754,784 자리)
LogLines := []
KidsQ := { saves: [sv1.Rect], searches: [srch.Rect] }
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, svRec, util]), geo)
Check("T4-5 사각형 안 [저장] 2개 중 서랍 자손 1개 -> 그것만 고름 (예전 규칙이면 0) · saveN 1 · Search도 자손",
    d.saveBtn && d.saveBtn.ref == sv1 && d.saveN == 1 && d.searchInput && d.searchInput.ref == srch && KidsN == 1)
Check("T4-5b 로그 숫자만 '사각형 안 2개 · 서랍 자손 1개'", HasLogT("UIA  서랍 판정: [저장] 사각형 안 2개 · 서랍 자손 1개 / Search 사각형 안 1개 · 서랍 자손 1개"), JoinL(LogLines))
n0 := LogLines.Length
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, svRec, util]), geo)
Check("T4-5c 같은 판정이 이어지면 로그를 다시 남기지 않음", LogLines.Length == n0, LogLines.Length - n0)
KidsQ := { saves: [], searches: [srch.Rect] }
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, svRec, util]), geo)
Check("T4-6 사각형 안 [저장]이 자손이 아님 -> 0 (예전 규칙이면 svRec를 고름) · saveN 0", !d.saveBtn && d.saveN == 0 && d.searchInput)
KidsQ := { saves: [sv1.Rect, sv2.Rect], searches: [srch.Rect] }
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, sv2, util]), geo)
Check("T4-7 서랍 자손 [저장] 2개 -> 0 · saveN 2", !d.saveBtn && d.saveN == 2 && d.searchInput)
KidsQ := { saves: [sv1.Rect], searches: [srch.Rect, srch.Rect] }
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, srch, sv1, util]), geo)
Check("T4-7b 서랍 자손 Search 2개 -> searchInput 0 ([저장]은 그대로)", !d.searchInput && d.saveBtn)
; 높이 하한: 자손으로 셀 때는 보지 않음 / 예전 규칙(자손 확인 실패)에서는 그대로
dlgTall := FE("검색 도구", 50032, 0, 300, 840, 680)
svHi := FE("저장", 50000, 700, 400, 50, 20)   ; 서랍 사각형 안 · 높이 하한(창 위 + 450) 위
KidsQ := { saves: [svHi.Rect], searches: [] }
d := FlowScan.DrawerFromArray(FS([dlgTall, tab, svHi, util]), geo)
Check("T4-8 자손이면 높이 하한 위의 서랍 [저장]도 고름", d.saveBtn && d.saveBtn.ref == svHi && d.saveN == 1)
KidsQ := 0
d := FlowScan.DrawerFromArray(FS([dlgTall, tab, svHi, sv1, util]), geo)
Check("T4-8b 자손 확인 실패 -> 예전 규칙 (높이 하한 위 [저장]은 세지 않음 -> sv1)", d.saveBtn && d.saveBtn.ref == sv1 && d.saveN == 1)
KidsN := 0, KidsQ := { saves: [], searches: [] }
d := FlowScan.DrawerFromArray(FS([dlgEl, tab, svOut, util]), geo)
Check("T4-9 사각형 안 후보가 없으면 자손 찾기를 하지 않음 · saveN 0", KidsN == 0 && !d.saveBtn && d.saveN == 0)
d := FlowScan.DrawerFromArray(FS([tab, sv1, util]), geo)
Check("T4-9b 서랍 창 못 찾음 -> saveN -1 · 자손 찾기 안 함", KidsN == 0 && !d.saveBtn && d.saveN == -1)
FlowScan.DefineProp("DrawerKids", origKids)
; 0.21.0 웹 화면 위 끝 (WebTopY - 창마다 기억 · 못 읽으면 창 위 + 129 · 바뀔 때만 로그)
global DocQ := 0, DocN := 0
DocFake(cls, h) {
    global DocN, DocQ
    DocN++
    return DocQ
}
UIAHelper.DefineProp("TopDocOf", { Call: DocFake })
LogLines := []
DocQ := FE("", 50030, 0, 221, 1481, 743)
y := WebTopY(9101, [0, 100, 1497, 972])
Check("W-1 웹 문서 위 끝 = 창 위 + 121 (보통 크기 창 실측) · 로그 숫자만 (0.23.0 끝에 왼쪽 - 가짜 창이라 프로그램 이름 없음)", y == 221 && DocN == 1 && HasLogT("UIA  웹 화면 위 = 창 위 + 121 (창 1497x872) · 왼쪽 + 0"), y " / " JoinL(LogLines))
Check("W-1b 웹 화면 왼쪽 끝 (WebLeftX - 같은 기억에서, 다시 읽지 않음) = 창 왼쪽 + 0", WebLeftX(9101, [0, 100, 1497, 972]) == 0 && DocN == 1)
DocQ := FE("", 50030, 0, 900, 10, 10)
y := WebTopY(9101, [0, 100, 1497, 972])
Check("W-2 같은 창·같은 크기·30초 안 -> 다시 읽지 않음 (기억 값) · 로그 없음", y == 221 && DocN == 1 && LogLines.Length == 1)
y := WebTopY(9101, [0, 100, 1497, 1000])
Check("W-3 창 크기가 바뀌면 다시 읽음 -> 위 끝이 창 위 + 800 (범위 0~300 밖) -> 129 · '못 읽음' 로그", y == 229 && DocN == 2 && HasLogT("UIA  웹 화면 위를 못 읽음 -> 창 위 + 129로 (창 1497x900)"), y " / " JoinL(LogLines))
DocQ := 0
y := WebTopY(9102, [-8, -8, 1928, 1040])
Check("W-4 웹 문서 없음 -> 창 위 + 129 (업무 PC 최대화 창 = 예전과 같은 결과)", y == 121 && DocN == 3, y)
Check("W-4b 웹 문서 없음 -> 왼쪽은 창 왼쪽 + 8 (업무 PC 최대화 크롬 창 -8 -> 0 = 예전 '창 왼쪽' 기준과 같은 AI 추천 영역)", WebLeftX(9102, [-8, -8, 1928, 1040]) == 0 && DocN == 3)
; 0.23.0 엣지: 못 읽을 때 기본값 (개발 PC 엣지 158 최대화 실측 + 90) · 세로 탭 (웹 문서 왼쪽이 창 왼쪽 + 300)
Check("W-5 못 읽을 때 웹 위 기본값: 크롬 129 · 엣지 90 (대소문자 무시) · 이름 모름 129", WebTopFallback("chrome.exe") "|" WebTopFallback("MSEDGE.EXE") "|" WebTopFallback(""), "129|90|129")
DocQ := FE("", 50030, 300, 82, 1500, 900)
y := WebTopY(9103, [-8, -8, 1928, 1040]), x := WebLeftX(9103, [-8, -8, 1928, 1040])
Check("W-6 세로 탭을 켠 엣지 꼴 (웹 문서 x 300) -> 왼쪽 = 300 · 위 = 82 · 한 번 읽음 · 로그 '… · 왼쪽 + 308'", y == 82 && x == 300 && DocN == 4 && HasLogT("UIA  웹 화면 위 = 창 위 + 90 (창 1936x1048) · 왼쪽 + 308"), y "," x " / " JoinL(LogLines))
DocQ := FE("", 50030, 900, 82, 900, 900)
y := WebTopY(9104, [-8, -8, 1928, 1040]), x := WebLeftX(9104, [-8, -8, 1928, 1040])
Check("W-7 왼쪽 끝이 창 왼쪽 + 600 밖 -> 위는 그대로 쓰고 왼쪽만 + 8", y == 82 && x == 0, y "," x)
UIAHelper.DefineProp("TopDocOf", { Call: (cls, h) => 0 })   ; 아래 시험(추천 창 읽기 등)은 웹 위 = 창 위 + 129 (예전 값 그대로)
ai1 := FE("AI 추천", 50000, 400, 300, 60, 20)
ai2 := FE("AI 추천", 50000, 1500, 300, 60, 20)
d := FlowScan.DrawerFromArray(FS([ai2, ai1]), geo, "", { x1: 340, x2: 960, y1: 190, y2: 610 })   ; (v6와 같이 영역 안 단추를 찾기 전의 영역 밖 단추만 셈)
Check("T4-4 AI 추천 영역 안 1개 + 영역 밖 개수 (enabled·위치 목록 없음)", d.aiBtn && d.aiBtn.ref == ai1 && d.aiOutside == 1 && !d.aiBtn.HasOwnProp("enabled") && !d.HasOwnProp("aiOutsidePos"))
; CSMS 짝
inp1 := FE("입력하세요.", 50004, 1291, 215, 110, 18)
btn1 := FE("조회", 50000, 1794, 208, 56, 32)
tabC := FE("고객 통합 관리", 50019, 0, 1000, 127, 32)
cmb  := FE("", 50003, 1150, 210, 99, 28, false, "MuiAutocomplete-input x"), cmb.val := "계약자연락처"
NextScan := FS([inp1, btn1, tabC, cmb])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-5 CSMS 짝 1개 -> 그 짝 + 콤보 + 탭", p.input && p.input.ref == inp1 && p.button.ref == btn1 && p.combo && p.comboVal == "계약자연락처" && p.tab.ref == tabC && p.tabSel == 1 && !p.HasOwnProp("count"))
inp2 := FE("입력하세요.", 50004, 1291, 400, 110, 18)
btn2 := FE("조회", 50000, 1794, 393, 56, 32)
NextScan := FS([inp1, btn1, inp2, btn2, tabC, cmb])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6 CSMS 짝 2개 중 연락처 종류 칸이 붙은 것 1개 -> 그 짝 (7.0.1)", p.input && p.input.ref == inp1 && p.button.ref == btn1 && p.combo.ref == cmb && p.tab)
; 7.0.1 (업무 PC 오류 파일·점검 모드 2026-10-26): 한 줄에 '입력하세요.' 2개 + '조회' 1개 - 왼쪽 콤보 값에 '연락처'가 든 칸만
wInA := FE("입력하세요.", 50004, 925, 232, 110, 18)
wInB := FE("입력하세요.", 50004, 1354, 232, 110, 18)
wBtn := FE("조회", 50000, 1830, 225, 56, 32)
wCbA := FE("", 50003, 778, 227, 99, 28, false, "MuiAutocomplete-input x"), wCbA.val := "고객명"
wCbB := FE("", 50003, 1207, 227, 99, 28, false, "MuiAutocomplete-input x"), wCbB.val := "계약자연락처"
wOpB := FE("Open", 50000, 1309, 231, 20, 21)
NextScan := FS([wCbA, wInA, wCbB, wOpB, wInB, wBtn, tabC])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6b 업무 PC 모양 (같은 줄 입력칸 2개) -> 연락처 종류 칸 옆 입력칸 (7.0.3: ▼ 열기 단추는 찾지 않음 - opener 없음)", p.input && p.input.ref == wInB && p.button.ref == wBtn && p.combo.ref == wCbB && p.comboVal == "계약자연락처" && !p.HasOwnProp("opener"))
wCbB.val := "실사용자연락처"
NextScan := FS([wCbA, wInA, wCbB, wOpB, wInB, wBtn, tabC])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6c '실사용자연락처'여도 그 칸 (값은 그대로 넘김)", p.input && p.input.ref == wInB && p.comboVal == "실사용자연락처")
wCbA.val := "계약자연락처"
NextScan := FS([wCbA, wInA, wCbB, wOpB, wInB, wBtn, tabC])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6d 연락처 종류 칸이 붙은 입력칸 2개 -> 고르지 않음 (input 0)", !p.input && !p.button && !p.combo && p.tab)
wCbA.val := "고객명", wCbB.val := ""
NextScan := FS([wCbA, wInA, wCbB, wOpB, wInB, wBtn, tabC])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6e 콤보 값을 못 읽음 ('') -> 고르지 않음", !p.input && !p.button && p.tab)
NextScan := FS([wInA, wInB, wBtn, tabC])
p := FlowScan.ScanCsmsPhoneSearch(1)
Check("T4-6f 연락처 종류 콤보 없음 -> 고르지 않음", !p.input && !p.combo && p.tab)
; 구독여부 'Y'
y1 := FE("Y", 50007, 800, 680, 60, 20)
y2 := FE("Y", 50007, 300, 500, 60, 20)
sub := FE("구독여부", 50003, 760, 640, 200, 30), sub.val := "--없음--"
NextScan := FS([sub, y1])
s := FlowScan.ScanInlineSubFields(1, 190, 948)
Check("T4-7 화면 안 'Y' 1개 -> 그것", s.yOption && s.yOption.ref == y1 && s.subCombo && s.subCombo.value == "--없음--" && !s.subCombo.HasOwnProp("expanded"))
NextScan := FS([sub, y1, y2])
s := FlowScan.ScanInlineSubFields(1, 190, 948)
Check("T4-8 화면 안 'Y' 2개 -> 0", !s.yOption && s.subCombo)
; 최적화 ENG-5 (2026-10-24): 스캔 결과에 그 스캔(sc)을 담음 + ScrollToTopFor가 넘겨받은 스캔을 쓰면 새로 스캔하지 않음 (조상 스크롤은 가짜)
Check("T4-8b 편집칸 스캔 결과에 sc", s.sc == NextScan)
pencilB := FE("구독여부 편집", 50000, 500, 100, 17, 17)
NextScan := FS([sub, pencilB])
e := FlowScan.ScanF2Entry(1, 190, 948)
Check("T4-8c F2 시작 스캔 결과에 sc (연필이 범위 밖 -> pencilHidden)", e.sc == NextScan && !e.pencil && e.pencilHidden)
Check("T4-8d0 점검 D3: F2 시작 Keep에 recModalSeen (결과 밖 판정 값)", FlowScan.kept.name == "ScanF2Entry" && FlowScan.kept.res.HasOwnProp("recModalSeen") && !FlowScan.kept.res.HasOwnProp("sc"))
global AncN := 0, AncEl := 0
FakeAnc(cls, el) {
    global AncN, AncEl
    AncN++, AncEl := el
    return 1
}
origAnc := UIAHelper.GetOwnPropDesc("ScrollAncestorsTop")
UIAHelper.DefineProp("ScrollAncestorsTop", { Call: FakeAnc })
PenFn(ct, name, rc) => (ct == 50000 && name == "구독여부 편집") ? 1 : 0
passSc := NextScan
NextScan := FS([])   ; 새로 스캔하면 빈 목록 -> 대상 없음 ""
r1 := UIAHelper.ScrollToTopFor(1, 1, PenFn, passSc)
Check("T4-8d 넘긴 스캔에서 대상 -> 조상 맨 위로 (새 스캔 없음)", r1 == "맨 위로 1곳" && AncN == 1 && AncEl == pencilB, r1 " / " AncN)
NextScan := passSc, AncN := 0
r2 := UIAHelper.ScrollToTopFor(1, 1, PenFn)
Check("T4-8e 스캔을 안 넘기면 지금처럼 새로 스캔", r2 == "맨 위로 1곳" && AncN == 1, r2)
UIAHelper.DefineProp("ScrollAncestorsTop", origAnc)
; 처리결과 줄 화면 안 + 줄 안 연필 화면 밖 -> pencil 0 (c43)
row := FE("처리결과응대중처리결과 편집", 50007, 100, 500, 400, 30)
pen := FE("처리결과 편집", 50000, 480, 505, 16, 16, true)
NextScan := FS([row, pen])
f := FlowScan.ScanResultField(1)
Check("T4-9 처리결과 줄 안 화면 밖 연필 -> pencil 0", f.ok && f.row && f.rowValue == "응대중" && !f.pencil, f.ambiguous)
pen2 := FE("처리결과 편집", 50000, 480, 505, 16, 16, false)
NextScan := FS([row, pen2])
f := FlowScan.ScanResultField(1)
Check("T4-10 처리결과 연필 화면 안 1개 -> 그것", f.pencil && f.pencil.ref == pen2)
; 2026-10-26 (A1): 로딩 표시(50017) 셈 / [저장]·[취소] 짝은 화면 안·크기 있는 것만 (화면 밖·크기 0 거름) / 콤보 사용가능(로그용)
cbx := FE("처리결과", 50003, 100, 500, 300, 30), cbx.val := "기타_부재"
svOn := FE("저장", 50000, 974, 960, 52, 32), cnOn := FE("취소", 50000, 912, 960, 52, 32)
svOff := FE("저장", 50000, 974, 1900, 52, 32, true), cnOff := FE("취소", 50000, 912, 1900, 52, 32, true), svZero := FE("저장", 50000, 1000, 976, 0, 0)
ldOn := FE("", 50017, 958, 532, 29, 17), ldOff := FE("", 50017, 958, 532, 29, 17, true), ldZero := FE("", 50017, 8, 8, 0, 0, true)
ldBig := FE("", 50017, 1103, 600, 230, 41), ldNamed := FE("알림", 50017, 958, 532, 29, 17)
NextScan := FS([cbx, svOn, cnOn, svOff, cnOff, svZero, ldOn, ldOff, ldZero, ldBig, ldNamed])
f := FlowScan.ScanResultField(1)
Check("T4-10b 로딩 1 (화면 안·이름 없음·80x60 이하만)", f.loading == 1, f.loading)
Check("T4-10c [저장]·[취소] 화면 밖·크기 0은 짝 후보가 아님 -> 짝 1 (화면 안 [저장]·[취소])", f.pairs == 1 && f.save.ref == svOn && f.cancel.ref == cnOn && f.save.enabled == 1, f.pairs)
Check("T4-10d 콤보 사용가능(로그용)·값", f.combo && f.combo.enabled == 1 && f.combo.value == "기타_부재")
np := FE("처리결과", 50003, 100, 500, 300, 30), np.noPat := true
NextScan := FS([np])
fnp := FlowScan.ScanResultField(1)
NextScan := FS([cbx, svOn, cnOn, svOff, cnOff, svZero, ldOn, ldOff, ldZero, ldBig, ldNamed]), f := FlowScan.ScanResultField(1)   ; (아래 T4-10e가 보는 마지막 결과를 되돌림)
Check("T4-10d2 콤보 값 패턴 없음 -> '(값 못 읽음)' (''=--없음--으로 보지 않음 - 7.7.1 F3 점검 result2)", fnp.combo && fnp.combo.value == "(값 못 읽음)", fnp.combo ? fnp.combo.value : "콤보 없음")
Check("T4-10e 결정 읽기: 마지막 결과 기억 (Keep)", FlowScan.kept.name == "ScanResultField" && FlowScan.kept.res.loading == 1 && FlowScan.kept.res.pairs == 1 && FlowScan.kept.res.combo.value == "기타_부재")
Check("T4-10e2 기억은 베낀 값만 (감싸개·스캔 목록을 쥐지 않음)", FlowScan.kept.res != f && !FlowScan.kept.res.combo.HasOwnProp("ref") && !FlowScan.kept.res.save.HasOwnProp("ref") && FlowScan.kept.res.save._rect && FlowScan.kept.res.save.enabled == 1)
NextScan := FS([], -1)
f2 := FlowScan.ScanResultField(1)
Check("T4-10f 읽기 실패 길도 Keep (새 필드 기본 0)", !f2.ok && FlowScan.kept.res.ok == 0 && f2.loading == 0)
; 7.2.1 점검 R2: 기억한 창이 없어져 창 위치를 못 읽어도 위치 객체 요약이 오류 없이 나옴 (창 기준 0으로)
FlowScan.Keep("ScanResultField", { combo: { x: 10, y: 20, w: 300, h: 30, value: "기타_기타", off: false } }), FlowScan.kept.hwnd := 0x7FFFFFF0
s := "오류"
try s := JoinL(FlowScan.StopFacts())
Check("T4-10k 없는 창 + 위치 객체 = 오류 없이 창 기준 0", InStr(s, "combo 있음(화면 안 10,20 300x30, 값 '기타_기타')"), s)
FlowScan.kept := 0

; ==========================================================
; 2026-10-26 (B3) 결정 읽기 요약 FlowScan.Facts / StopFacts - 허용 안 된 글자는 '(n자)'만, 원래 글자는 어디에도 없음
; ==========================================================
KF(name, res) {   ; Keep으로 베낀 뒤 요약 (창 기준 = 0,0)
    FlowScan.Keep(name, res), FlowScan.kept.hwnd := 0
    return JoinL(FlowScan.Facts(FlowScan.kept))
}
JoinL(a) {
    s := ""
    for x in a
        s .= x "`n"
    return s
}
k := { name: "ScanSendMessageTab", tick: A_TickCount, hwnd: 0
     , res: { titleEdit: { x: 100, y: 500, w: 400, h: 30, cx: 300, cy: 515, text: "홍길동 고객님 01012345678", hasText: true, ref: FE("제목", 50004) }
            , sendBtnCount: 1, recModal: false, drag: { panel: 0, tab: 0, titles: [], bodies: [] }, note: "비밀값", sc: UIAScan(), ref: FE("x", 50000) } }
s := KF(k.name, k.res)
Out("   Facts 발송: " StrReplace(s, "`n", " // "))
Check("F-1 허용 안 된 글자 키는 '(n자)'만", InStr(s, "note (3자)") && !InStr(s, "비밀값"))
Check("F-2 위치 객체의 text(발송 제목)는 적지 않음", InStr(s, "titleEdit 있음(100,500 400x30, 글 있음 1)") && !InStr(s, "홍길동") && !InStr(s, "01012345678") && !InStr(s, "고객님"))
Check("F-3 숫자·참거짓·묶음 / ref·sc 건너뜀", InStr(s, "sendBtnCount 1") && InStr(s, "recModal 0") && InStr(s, "drag (묶음)") && !InStr(s, "sc ") && !InStr(s, "ref"))
Check("F-3b 기억에 감싸개·스캔 목록·발송 제목·허용 안 된 글자가 없음 (길이만)", !FlowScan.kept.res.HasOwnProp("sc") && !FlowScan.kept.res.HasOwnProp("ref") && !FlowScan.kept.res.titleEdit.HasOwnProp("text")
    && !FlowScan.kept.res.titleEdit.HasOwnProp("ref") && FlowScan.kept.res.note._len == 3 && FlowScan.kept.res.drag._bundle)
k := { name: "ScanResultField", tick: A_TickCount, hwnd: 0
     , res: { ok: true, rowValue: "응대중", ambiguous: "줄 2개", combo: { x: 10, y: 20, w: 300, h: 30, value: "기타_기타", enabled: 1, off: false, expanded: -1 }
            , row: { x: 1, y: 2, w: 3, h: 4, value: "가나다라마바사아자차카타파하가나다라마바사아자", off: true }, pairs: 0, loading: 1 } }
s := KF(k.name, k.res)
Out("   Facts 처리결과: " StrReplace(s, "`n", " // "))
Check("F-4 허용 키(처리결과 값·애매함)는 그 값", InStr(s, "rowValue '응대중'") && InStr(s, "ambiguous '줄 2개'"))
Check("F-5 위치 객체: 화면 안·위치·사용·값(허용) / 펼침 -1은 안 적음", InStr(s, "combo 있음(화면 안 10,20 300x30, 사용 1, 값 '기타_기타')") && !InStr(s, "펼침"))
Check("F-6 허용 값도 20자에서 자름 / 화면 밖", InStr(s, "row 있음(화면 밖 1,2 3x4, 값 '가나다라마바사아자차카타파하가나다라마바…')"))
Check("F-7 숫자 키", InStr(s, "pairs 0") && InStr(s, "loading 1") && InStr(s, "ok 1"))
k := { name: "ScanInlineSubFields", tick: A_TickCount, hwnd: 0, res: { subCombo: { x: 0, y: 0, w: 50, h: 20, value: "Y" }, contractEdit: { x: 0, y: 0, w: 50, h: 20, value: "12345678" } } }
s := KF(k.name, k.res)
Check("F-8 허용 위치 키만 값 (구독여부 'Y') / 다른 칸 값은 길이만", InStr(s, "subCombo 있음(0,0 50x20, 값 'Y')") && InStr(s, "contractEdit 있음(0,0 50x20, 값 (8자))") && !InStr(s, "12345678"), s)
k := { name: "ScanRecommendModal", tick: A_TickCount, hwnd: 0, res: { rowCells: [1, 2, 3], isOpen: true, freeRadio: { x: 5, y: 6, w: 7, h: 8, selected: 1 } } }
s := KF(k.name, k.res)
Check("F-9 배열 'n개' / 선택", InStr(s, "rowCells 3개") && InStr(s, "freeRadio 있음(5,6 7x8, 선택 1)") && InStr(s, "isOpen 1"), s)
items := FlowScan.KeepTree([{ name: "제품A" }, { name: "제품B" }])
s := JoinL(FlowScan.StopFacts())
Check("F-10 서랍 목록: 결과 배열은 그대로 돌려주고 개수만 (행 이름 없음)", items.Length == 2 && InStr(s, "해석: ScanDrawerTreeColumn (") && InStr(s, "ms 전) | ") && InStr(s, "rows 2개") && !InStr(s, "제품A"), s)
big := {}
Loop 120
    nm := "키" A_Index, big.%nm% := A_Index * 1000
FlowScan.Keep("ScanCsmsListOption", big)
lines := FlowScan.StopFacts()
Check("F-11 긴 결과는 최대 4줄 (버리지 않고 마지막 줄에 붙임)", lines.Length == 4 && InStr(JoinL(lines), "키99 99000") && InStr(JoinL(lines), "키120 120000") && InStr(lines[2], "  ") == 1, lines.Length)
FlowScan.kept := 0
Check("F-12 기억한 결과 없음", InStr(JoinL(FlowScan.StopFacts()), "흐름 화면 읽기 결과 없음"))
; 점검 D3: Keep extra (결과 밖 판정 값 - 숫자만) / 점검 D1: 해석 머리의 경과 시간 FmtMs + '(이번 작업 전 읽기)' (작업 밖이면 안 붙임)
FlowScan.Keep("ScanInlineSubFields", { subCombo: 0, hidden: false }, { recModalSeen: true, note: "글자는 안 받음" })
Check("F-13 extra 숫자만 더함 (recModalSeen 1 / 글자 안 받음)", FlowScan.kept.res.recModalSeen == 1 && !FlowScan.kept.res.HasOwnProp("note") && InStr(JoinL(FlowScan.StopFacts()), "recModalSeen 1"))
FlowScan.kept.tick := A_TickCount - 1234567, MacroName := "F4 이력셋", MacroStartTick := A_TickCount - 100
s := JoinL(FlowScan.StopFacts())
Check("F-14 오래된 해석 = '초' + 이번 작업 전 읽기", RegExMatch(s, "^해석: ScanInlineSubFields \(123[45]초 전\) \(이번 작업 전 읽기\) \| "), s)
FlowScan.kept.tick := A_TickCount - 30
s := JoinL(FlowScan.StopFacts())
Check("F-14b 이번 작업 읽기 = 표시 없음 (ms)", RegExMatch(s, "^해석: ScanInlineSubFields \(\d+ms 전\) \| ") && !InStr(s, "이번 작업 전"), s)
MacroName := "", FlowScan.kept.tick := A_TickCount - 1234567
s := JoinL(FlowScan.StopFacts())
Check("F-14c 작업 밖 = 표시 없음", !InStr(s, "이번 작업 전") && InStr(s, "초 전)"), s)
; 점검 N1: 흐름이 IsRecommendModalOpen()==1을 직접 보고 켜는 자리 = MarkRecModal (켬 + 그 판단을 기억 - 앞 Keep의 recModalSeen 0이 남지 않게)
FlowScan.Keep("ScanSearchToolDrawer", { isSearchOpen: 1 }, { recModalSeen: 0 }), FlowScan.recModalSeen := false
FlowScan.MarkRecModal()
Check("F-15 MarkRecModal = recModalSeen 켬 + 해석 줄에 그 판단", FlowScan.recModalSeen == true && FlowScan.kept.name == "IsRecommendModalOpen" && FlowScan.kept.res.open == 1 && FlowScan.kept.res.recModalSeen == 1
    && InStr(JoinL(FlowScan.StopFacts()), "해석: IsRecommendModalOpen (") && InStr(JoinL(FlowScan.StopFacts()), "recModalSeen 1"))
FlowScan.recModalSeen := false
FlowScan.kept := 0
; 발송업무 (wantSend 아니면 값 읽기 없음 / 패널 안만)
panel := FE("발송업무", 50033, 100, 300, 777, 433)
ti := FE("제목", 50004, 120, 320, 600, 30), ti.val := "제목값"
bo := FE("내용", 50004, 120, 400, 600, 200), bo.val := ""
sendB := FE("보내기", 50000, 700, 700, 60, 30)
NextScan := FS([panel, ti, bo])          ; (실제 스캔은 wantSend가 아니면 단추를 받지 않음)
m := FlowScan.ScanSendMessageTab(1, 200, 0, false)
Check("T4-11 발송 칸 (값 안 읽음)", m.titleEdit && m.bodyEdit && !m.titleEdit.HasOwnProp("text") && !m.bodyEdit.HasOwnProp("hasText") && !m.sendBtn)
NextScan := FS([panel, ti, bo, sendB])
m := FlowScan.ScanSendMessageTab(1, 200, 0, true)
Check("T4-12 보내기 단계 (제목 값·글 있음·보내기 1개)", m.titleEdit.text == "제목값" && m.titleEdit.hasText && !m.bodyEdit.hasText && m.sendBtn && m.sendBtnCount == 1 && m.sendBtn.enabled == 1)
; ScrollSendIntoView: 제목 칸 화면 밖 -> '제목 칸' (스크롤 요청 가짜)
global ScrollAsk := []
UIAHelper.DefineProp("ScrollIntoView", { Call: (cls, el, &err := "") => (ScrollAsk.Push(el.Name), true) })
tiOff := FE("제목", 50004, 120, 320, 600, 30, true)
NextScan := FS([panel, tiOff, bo])
s := FlowScan.ScanSendMessageTab(1, 200, 0)
n0 := ScanN
w := FlowScan.ScrollSendIntoView(1, s, 200, 0)
Check("T4-13 화면 밖 제목 칸 -> 스크롤 요청", w == "제목 칸" && ScrollAsk.Length == 1 && ScrollAsk[1] == "제목")
Check("T4-13b 최적화 F3-3: 방금 읽은 s로 고름 (다시 읽지 않음) / 끌어오기 후보는 화면 밖 칸도 담음", ScanN == n0 && !s.titleEdit && s.drag.titles.Length == 1 && s.drag.titles[1].off && s.drag.titles[1].el == tiOff, ScanN - n0)
UIAHelper.DefineProp("ScrollIntoView", { Call: (cls, el, &err := "") => (err := "스크롤 요청 미지원", false) })
e := ""
w := FlowScan.ScrollSendIntoView(1, s, 200, 0, &e)
Check("T4-14 스크롤 요청 미지원 -> '' + err", w == "" && e == "스크롤 요청 미지원", w "/" e)
; 최적화 F3-3: 받은 읽기가 실패(drag 0)면 지금처럼 직접 읽음 / '보내기' 단계 읽기는 후보를 담지 않음
UIAHelper.DefineProp("ScrollIntoView", { Call: (cls, el, &err := "") => (ScrollAsk.Push(el.Name), true) })
NextScan := FS([panel, tiOff, bo]), n0 := ScanN, ScrollAsk := []
w := FlowScan.ScrollSendIntoView(1, { drag: 0 }, 200, 0)
Check("T4-14b 받은 읽기 실패 -> 직접 읽어 '제목 칸'", w == "제목 칸" && ScanN == n0 + 1 && ScrollAsk.Length == 1, w " / 읽기 " (ScanN - n0))
NextScan := FS([panel, ti, bo, sendB])
m := FlowScan.ScanSendMessageTab(1, 200, 0, true)
Check("T4-14c '보내기' 단계 읽기는 끌어오기 후보 없음 (drag 0)", m.drag == 0 && m.sendBtn)
; 최적화 F3-4: wantBtn - 기본(-1)은 wantSend와 같음 / false면 단추 종류 없이 읽음 (조건 인자 기록)
UIAHelper.DefineProp("CondCT", { Call: CondSpy })
CondTypes := ""
FlowScan.ScanSendMessageTab(1, 200, 0, true)
c1 := CondTypes
FlowScan.ScanSendMessageTab(1, 200, 0, true, false)
c2 := CondTypes
FlowScan.ScanSendMessageTab(1, 200, 0, false)
c3 := CondTypes
UIAHelper.DefineProp("CondCT", { Call: (cls, types*) => 1 })
Check("T4-14d wantBtn 기본 = 단추 받음 / false = 안 받음 / 발송 칸 읽기 = 안 받음", c1 == "50000,50004,50019,50033,50032" && c2 == "50004,50019,50033,50032" && c3 == c2, c1 " | " c2 " | " c3)
; 7.1.4·7.1.5 F3 시작 추천 창 '적용' (ScanRecommendApply) - 업무 PC F10 모양: 대화상자 1905x911 > 아래쪽 줄 '적용' 54x33
recDlg := FE("상담 결과 추천", 50032, 8, 129, 1905, 911)
apBtn  := FE("적용", 50000, 1211, 818, 54, 33)
NextScan := FS([recDlg, apBtn])
a := FlowScan.ScanRecommendApply(1)
Check("T4-15 추천 창 + '적용' 1개 -> 그 단추", a.ok && a.open && a.btn && a.btn.ref == apBtn && a.btnCount == 1 && a.btn.enabled == 1)
NextScan := FS([recDlg, apBtn, FE("적용", 50000, 300, 400, 54, 33)])
a := FlowScan.ScanRecommendApply(1)
Check("T4-15b '적용' 2개 -> 고르지 않음", a.open && !a.btn && a.btnCount == 2)
NextScan := FS([recDlg, FE("적용", 50000, 1211, 818, 54, 33, true)])
a := FlowScan.ScanRecommendApply(1)
Check("T4-15c 화면 밖 '적용'은 세지 않음", a.open && !a.btn && a.btnCount == 0)
NextScan := FS([])   ; 정상 스캔인데 대화상자 0개 (sc.n 0, sc.ok 거짓) = 추천 창 닫힘
a := FlowScan.ScanRecommendApply(1, false)
Check("T4-15d 7.1.5 대화상자 0개 = 읽기 성공 + 닫힘 (7.1.4는 읽기 실패로 보아 닫힘을 못 알아챔)", a.ok && !a.open)
NextScan := FS([], -1)
a := FlowScan.ScanRecommendApply(1, false)
Check("T4-15e 읽기 실패(n -1) = ok 거짓", !a.ok && !a.open)
NextScan := FS([FE("다른 대화상자", 50032, 8, 129, 600, 400)])
a := FlowScan.ScanRecommendApply(1, false)
Check("T4-15f 다른 이름의 대화상자만 = 닫힘", a.ok && !a.open)
; 최적화 F3-3: 고른 대상이 v7.0.0(다시 읽던 때)과 같은지 - 무작위 화면 3000번 (패널·탭 여럿, 화면 밖, 너비 100 이하, 영역 0, 다른 이름 섞음)
ScrollEl := []
UIAHelper.DefineProp("ScrollIntoView", { Call: (cls, el, &err := "") => (ScrollEl.Push(el), true) })
diffN := 0, kinds := Map()
Loop 3000 {
    list := []
    Loop Random(1, 9) {
        k := Random(1, 6)
        ct := (k == 1) ? 50033 : (k == 2) ? 50019 : 50004
        nm := (k <= 2) ? (Random(0, 4) ? "발송업무" : "제품검색") : (k == 3 || k == 4) ? "제목" : (k == 5) ? "내용" : "기타"
        x := Random(0, 900), y := Random(-300, 900), w0 := Random(0, 5) ? Random(1, 800) : 0, h0 := Random(0, 5) ? Random(1, 450) : 0
        if (Random(0, 3) == 0)
            w0 := Random(90, 110)
        list.Push(FE(nm, ct, x, y, w0, h0, Random(0, 2) == 0))
    }
    minY := Random(150, 260), tabMinY := Random(0, 1) ? 0 : minY - 15
    old := OldScrollPick(FS(list), minY, tabMinY)
    NextScan := FS(list), ScrollEl := []
    sNew := FlowScan.ScanSendMessageTab(1, minY, tabMinY)
    n0 := ScanN
    wNew := FlowScan.ScrollSendIntoView(1, sNew, minY, tabMinY)
    elNew := ScrollEl.Length ? ScrollEl[1] : 0
    kinds[old.what] := 1
    if (wNew != old.what || elNew != old.el || ScanN != n0 || ScrollEl.Length > 1)
        diffN++
}
Check("T4-14e 끌어오기 대상 v7.0.0과 같음 (3000번, 다시 읽기 0)", diffN == 0 && kinds.Count >= 5, "다름 " diffN " / 나온 대상 종류 " kinds.Count)
; 추천 창 (라벨 글자 50020은 받지 않음)
dlgR := FE("상담 결과 추천", 50032, 0, 100, 1900, 900)
body := FE("처리내용", 50004, 600, 500, 541, 53)
grp := FE("유/무상", 50026, 600, 556, 300, 30)
rad := FE("무상", 50013, 700, 555, 2, 1)
NextScan := FS([dlgR, body, grp, rad])
mo := FlowScan.ScanRecommendModal(1)
Check("T4-15 추천 창: 처리내용·무상 라디오 (freeLabel 없음)", mo.isOpen && mo.bodyEdit.ref == body && mo.freeRadio && mo.freeRadio.ref == rad && mo.freeRadio.selected == 1 && !mo.HasOwnProp("freeLabel"))

; ==========================================================
; 서랍 목록 (TreeFromArray·WaitDrawerTreeItem 인정 시점 - 대기배율)
; ==========================================================
mk(n, x := 400) {
    a := []
    Loop n
        a.Push(FE("항목" A_Index, 50024, x, 600 + A_Index * 30, 200, 24))
    return a
}
NextScan := FS(mk(3))
items := FlowScan.ScanDrawerTreeColumn(1, 2, 0, 500, -1)
Check("T5-1 2열 3행 + 선택 상태 모두", FlowScan.lastScanOk && items.Length == 3 && items[1].selected == 1 && items[3].name == "항목3")
NextScan := FS(mk(3))
items := FlowScan.ScanDrawerTreeColumn(1, 2, 0, 500, 0)
Check("T5-2 선택 계산 안 함 -> -1", items.Length == 3 && items[2].selected == -1)
mixed := mk(2), mixed.Push(FE("섞임", 50024, 470, 700, 200, 24))
mixed[1].rx := 250
NextScan := FS(mixed)
LogLines := []
items := FlowScan.ScanDrawerTreeColumn(1, 2, 0, 500, 0)
Check("T5-3 열 섞임 -> 빈 목록 + 로그 (배율 글자 없음)", items.Length == 0 && FlowScan.treeMixed && LogLines.Length == 1 && !InStr(LogLines[1], "배율"))
NextScan := FS([], -1)
items := FlowScan.ScanDrawerTreeColumn(1, 2, 0, 500, 0)
Check("T5-4 읽기 실패 -> lastScanOk 거짓", items.Length == 0 && !FlowScan.lastScanOk)
NextScan := FS([], 0)
FlowScan.recModalSeen := true
items := FlowScan.ScanDrawerTreeColumn(1, 2, 0, 500, 0)
Check("T5-5 정상 0개 -> lastScanOk 참, recModalSeen 거짓", FlowScan.lastScanOk && !FlowScan.recModalSeen)
; WaitDrawerTreeItem: 같은 목록 + 검색어 포함 -> '곱하기 전 한도의 절반'에서 인정 (대기배율 2.0이어도 그대로)
same := mk(2)
same[1].Name := "청소기A", same[2].Name := "청소기B"
NextScan := FS(same)
sig := FlowScan.TreeSignature([{ name: "청소기A" }, { name: "청소기B" }])
WaitScale := 2.0
t0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, WaitMs(1000), sig, "청소기")
el := A_TickCount - t0
WaitScale := 1.0
Check("T5-6 변경 없음 인정 시점 = 곱하기 전 한도의 절반 (약 500ms)", it && it.name == "청소기A" && el >= 450 && el < 900, el "ms")
NextScan := FS(mk(2))
t0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 600, FlowScan.TreeSignature(mk(2)), "")
el := A_TickCount - t0
Check("T5-7 갱신 안 됨 -> 한도 뒤 0", !it && el >= 550, el "ms")
NextScan := FS(mk(2))
it := FlowScan.WaitDrawerTreeItem(1, 2, 2, 0, 500, 600, "다른서명", "")
Check("T5-8 바뀐 목록 -> 바로 그 행 + listSig", it && it.name == "항목2" && it.listSig != "")
NextScan := FS(mk(2))
LogLines := []
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 600, FlowScan.TreeSignature(mk(2)), "", "", 1)
Check("T5-9 선택 풀림 신호 (selBefore) - 가짜 선택 1이라 인정 안 됨 -> 0", !it)
; 0.13.4 (사용자 2026-11-12 '0.5초 더 지켜본 뒤 인정 (추천)'): 목록 그대로 + 선택 0 -> 바로 인정하지 않고 0.5초 x 대기배율 더 봄 (가짜 선택 = 요소의 sel 칸, 없으면 1)
;  - 업무 PC 2026-11-12 09:44:40 꼴: 선택이 먼저 풀리고 약 0.1초 뒤 새 목록 -> 새 목록을 받음 / 끝까지 그대로면 0.5초 뒤 인정
UIAHelper.DefineProp("GetSelectedState", { Call: (cls, el) => el.HasOwnProp("sel") ? el.sel : 1 })
SelOld := mk(2), SelOld[1].sel := 0, SelOld[2].sel := 0
SelNew := mk(2), SelNew[1].Name := "새항목1", SelNew[2].Name := "새항목2", SelNew[1].sel := 0, SelNew[2].sel := 0
global SelT0 := 0, SelSwitch := 100   ; SelSwitch: 시작부터 이 ms가 지나면 새 목록 (-1 = 늘 옛 목록)
SelScan(cls, hwnd, cond, tag := "", kind := "base", fill := 0) => FS((SelSwitch >= 0 && A_TickCount - SelT0 >= SelSwitch) ? SelNew : SelOld)
UIAHelper.DefineProp("Scan", { Call: SelScan })
LogLines := [], SelT0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 2000, FlowScan.TreeSignature(mk(2)), "", "", 1)
el := A_TickCount - SelT0
Check("T5-9b 0.13.4 선택 풀림 뒤 0.1초에 목록 바뀜 -> 새 목록 받음 (옛 목록 인정 안 함) + 로그 '선택 풀림 뒤 목록 바뀜'"
    , it && it.name == "새항목1" && NrLog("UIA  2열 선택 풀림 뒤 목록 바뀜 -> 새 목록 (풀림 ") == 1 && NrLog("새 목록으로 인정") == 0 && el >= 90 && el < 500, el "ms / " (it ? it.name : "0"))
SelSwitch := -1
LogLines := [], SelT0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 2000, FlowScan.TreeSignature(mk(2)), "", "", 1)
el := A_TickCount - SelT0
Check("T5-9c 0.13.4 목록 그대로 + 선택 0이 0.5초 x 대기배율 그대로 -> 그때 인정 + 로그 (풀림·인정 ms)"
    , it && it.name == "항목1" && NrLog("UIA  2열 목록 그대로 + 선택 풀림 -> 500ms 그대로 -> 새 목록으로 인정 (풀림 ") == 1 && NrLog("목록 바뀜") == 0 && el >= 480 && el < 1500, el "ms")
; 0.18.0 (사용자 선택 2026-11-13 '같은 제품만 0.2초'): quick = 참이면 선택 풀림 뒤 0.5초 대신 0.2초 x 대기배율 (0.17.0 '다시 그려짐 보기' redrawFn은 뺌 - 업무 PC에서 맞은 적 없음)
LogLines := [], SelT0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 2000, FlowScan.TreeSignature(mk(2)), "", "", 1, 0, true)
el := A_TickCount - SelT0
Check("T5-9d 0.18.0 quick: 목록 그대로 + 선택 0이 0.2초 그대로 -> 그때 인정 + 로그 '200ms 그대로'"
    , it && it.name == "항목1" && NrLog("UIA  2열 목록 그대로 + 선택 풀림 -> 200ms 그대로 -> 새 목록으로 인정 (풀림 ") == 1 && NrLog("500ms") == 0 && el >= 180 && el < 480, el "ms")
SelSwitch := 100
LogLines := [], SelT0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 2, 1, 0, 500, 2000, FlowScan.TreeSignature(mk(2)), "", "", 1, 0, true)
Check("T5-9e 0.18.0 quick이어도 0.2초 안에 목록이 바뀌면 바뀐 새 목록 (옛 목록 인정 안 함)", it && it.name == "새항목1" && NrLog("UIA  2열 선택 풀림 뒤 목록 바뀜") == 1 && NrLog("그대로 -> 새 목록으로 인정") == 0, it ? it.name : "0")
SelSwitch := -1
SelOld := mk(2, 600), SelOld[1].sel := 0, SelOld[2].sel := 0   ; 3열(제품(소)) 자리
savedScale := WaitScale
WaitScale := 2
LogLines := [], SelT0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 3, 1, 0, 500, 4000, FlowScan.TreeSignature(mk(2, 600)), "", "", 1, 0, true)
el := A_TickCount - SelT0
WaitScale := savedScale
Check("T5-9f 0.18.0 quick 0.2초도 대기배율을 따름 (배율 2 -> 400ms) · 3열(제품(소))도 같은 규칙"
    , it && NrLog("UIA  3열 목록 그대로 + 선택 풀림 -> 400ms 그대로 -> 새 목록으로 인정 (풀림 ") == 1 && el >= 380, el "ms")
SelOld := mk(2), SelOld[1].sel := 0, SelOld[2].sel := 0
UIAHelper.DefineProp("Scan", { Call: FakeScan })
UIAHelper.DefineProp("GetSelectedState", { Call: (cls, el) => 1 })
; 0.2.1 (사용자 선택 2026-11-06 '그 목록에서 고름'): sameOk = 누르기 전 그 행 요소가 사라졌는지 보는 함수 (점검 f2flow-2)
;  -> 사라졌으면(다시 그려짐) 그 뒤 읽은 목록으로 바로 / 아니면 '곱하기 전 한도의 절반'이 지난 뒤 - 로그에 근거
NextScan := FS(mk(2, 600))
LogLines := [], t0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 3, 2, 0, 500, 2000, FlowScan.TreeSignature(mk(2, 600)), "", "", 0, () => true)
el := A_TickCount - t0
sameLog := ""
for logLn in LogLines
    if InStr(logLn, "UIA  제품(중)이 검색 전과 같은 행 -> 제품(소) 목록 그대로 인정 (")
        sameLog := logLn
Check("T5-10 sameOk + 누르기 전 행 사라짐(다시 그려짐) -> 첫 확인에서 그 행 + 로그 근거 '다시 그려짐'", it && it.name == "항목2" && InStr(sameLog, "(다시 그려짐 · ") && el < 500, el "ms / " sameLog)
NextScan := FS(mk(2, 600))
LogLines := [], t0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 3, 2, 0, 500, 2000, FlowScan.TreeSignature(mk(2, 600)), "", "", 0, () => false)
el := A_TickCount - t0
sameLog := ""
for logLn in LogLines
    if InStr(logLn, "UIA  제품(중)이 검색 전과 같은 행 -> 제품(소) 목록 그대로 인정 (")
        sameLog := logLn
Check("T5-10b sameOk + 사라지지 않음 -> 한도 절반(2000ms의 1000ms) 뒤에만 인정 + 로그 근거 'n ms 그대로'", it && it.name == "항목2" && InStr(sameLog, "(1000ms 그대로 · ") && el >= 950 && el < 1800, el "ms / " sameLog)
; 0.2.1 점검 drawer-2: sameOk 인정 시점은 대기배율을 곱한 한도의 절반 (부르는 쪽이 WaitMs로 곱한 한도를 넘김 - 대기배율 2면 1200 -> 600ms / 키워드 길 unchangedMs는 곱하기 전 300ms)
savedScale := WaitScale
WaitScale := 2
NextScan := FS(mk(2, 600))
LogLines := [], t0 := A_TickCount
it := FlowScan.WaitDrawerTreeItem(1, 3, 2, 0, 500, 1200, FlowScan.TreeSignature(mk(2, 600)), "", "", 0, () => false)
el := A_TickCount - t0
sameLog := ""
for logLn in LogLines
    if InStr(logLn, "UIA  제품(중)이 검색 전과 같은 행 -> 제품(소) 목록 그대로 인정 (")
        sameLog := logLn
WaitScale := savedScale
Check("T5-10c 대기배율 2 -> sameOk 인정은 곱한 한도의 절반(600ms) 뒤 (곱하기 전 절반 300ms가 아님 - drawer-2)", it && InStr(sameLog, "(600ms 그대로 · ") && el >= 570, el "ms / " sameLog)
NextScan := FS(mk(2, 600))
LogLines := []
it := FlowScan.WaitDrawerTreeItem(1, 3, 1, 0, 500, 600, "다른서명", "", "", 0, () => false)
Check("T5-11 sameOk + 목록이 바뀜 -> 지금처럼 바로 그 행 (같은 목록 로그 없음)", it && it.name == "항목1" && LogLines.Length == 0)
NextScan := FS(mk(1, 600))
it := FlowScan.WaitDrawerTreeItem(1, 3, 2, 0, 500, 600, FlowScan.TreeSignature(mk(1, 600)), "", "", 0, () => true)
Check("T5-12 sameOk + 행 모자람 -> 한도 뒤 0 (멈춤 그대로)", !it)

; ==========================================================
; ClickAction '이미 선택된 항목' (결정 c19 ③ - 확인은 실시간, 누르지 않고 "" + 이유)
; ==========================================================
UIAHelper.DefineProp("Pat", { Call: (cls, el, id) => 0 })
global SelLive := 1
UIAHelper.DefineProp("GetIsSelected", { Call: (cls, el, live := false) => (live ? SelLive : -9) })
w := ""
how := UIAHelper.ClickAction({ Ptr: 0 }, &w)
Check("CA-1 이미 선택됨(실시간 1) -> 누르지 않음 + 이유", how == "" && InStr(w, "이미 선택된"), how "/" w)
SelLive := 0, w := "x"
how := UIAHelper.ClickAction({ Ptr: 0 }, &w)
Check("CA-2 선택 안 됨 + 패턴 없음 -> '' (이유 없음 - ClickElement가 '누를 동작 없음')", how == "" && w == "", how "/" w)
; ==========================================================
; 7.3.0 (사용자 2026-10-27) F1 CSMS 결과 읽기 ScanCsmsResult - 표 칸 [50029](머리글 rg-header-cell / 데이터 rg-data-cell) + 고객 정보 묶음 [50026]
;  가짜 화면: 고객 목록 머리글 y 320(가운데 330) / 계약 목록 머리글 '실사용자' 묶음 y 640 + 그 아래 '휴대폰번호'·'전화번호'·'주소' y 662, '계약번호' 2줄 높이
;  - 고객 목록 '구독고객명'(x 50)과 계약 목록 '계약번호'(x 50)가 같은 x (바로 위 머리글 규칙)
; ==========================================================
HC(name, x, y, w, h := 20) => FE(name, 50029, x, y, w, h, false, "rg-header-cell rg-header")
HG(name, x, y, w, h := 20) => FE(name, 50029, x, y, w, h, false, "rg-header-group-cell rg-header")   ; 묶음 머리글 (점검 csms-2)
DC(text, x, y, w, h := 20) => FE(text, 50029, x, y, w, h, false, "rg-data-cell rg-data-readonly-cell")
CsmsScreen(opt := 0) {   ; opt: { birth1, birth2, birth3, group, noCust, noCon, noRows, noContract }
    O(k, d) => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d
    a := [FE("CSMS", 50026, 0, 0, 1900, 900), FE(O("group", "휴대폰번호 010-1111-2222"), 50026, 1500, 200, 300, 30)
        , HC("구독고객명", 50, 320, 150), HC("생년월일/사업자번호", 200, 320, 160)
        , HC("계약번호", 50, 640, 150, 42), HG("실사용자", 400, 640, 500)
        , HC("휴대폰번호", 400, 662, 120), HC("전화번호", 520, 662, 120), HC("주소", 640, 662, 260)
        , FE("", 50029, 50, 358, 310, 20, false, "rg-data-row rg-focused-row")]   ; 줄 묶음 (데이터 칸 아님)
    if (O("noCust", false))
        a.Push(FE("조회결과가 없습니다", 50029, 50, 345, 310, 280, false, "rg-nodata"))
    else if (!O("noRows", false)) {
        a.Push(DC("김가", 50, 358, 150), DC(O("birth1", ""), 200, 358, 160))
        a.Push(DC("이나", 50, 380, 150), DC(O("birth2", "19900101-1"), 200, 380, 160))
        a.Push(DC("박다", 50, 402, 150), DC(O("birth3", "19851212-2"), 200, 402, 160))
    }
    if (O("noCon", false))
        a.Push(FE("조회결과가 없습니다", 50029, 50, 690, 850, 150, false, "rg-nodata"))
    else if (!O("noContract", false)) {
        ; 7.3.1: 업무 PC 실측처럼 계약마다 두 줄에 같은 '주소' 칸이 하나씩 (창 기준 y 694·732)
        a.Push(DC("25000001", 50, 700, 150, 40), DC("010-9999-0000", 400, 700, 120), DC("", 520, 700, 120), DC("서울 A동", 640, 700, 260), DC("서울 A동", 640, 720, 260))
        a.Push(DC("25000002", 50, 740, 150, 40), DC("010-1111-2222", 400, 740, 120), DC("부산 B동", 640, 740, 260), DC("부산 B동", 640, 760, 260))
    }
    return a
}
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-1 계약자: 묶음 번호 일치 + 이름 칸 -> 결과 있음", c.ok && c.found && !c.none && c.groupHit && !c.contractHit && c.contractReady, c.found " " c.groupHit)
Check("CS-2 이름 칸은 고객 목록 3개만 (같은 x의 계약번호 칸은 아님 - 바로 위 머리글)", c.nameCellN == 3 && c.custRowN == 3, c.nameCellN "/" c.custRowN)
Check("CS-3 생년월일 빈 줄 건너뜀 -> 둘째 줄 / '숫자8-숫자1' -> 8자리", c.name == "이나" && c.birth == "19900101", c.name "/" c.birth)
Check("CS-4 계약자 = 맨 위 계약의 맨 위 '주소' 칸 하나 (같은 주소 칸 2개 -> 한 번만, 7.3.1)", c.addr == "서울 A동", c.addr)
Check("CS-5 결정 읽기: 고객 글자는 길이만 (허용 목록 없음)", FlowScan.kept.name == "ScanCsmsResult" && FlowScan.kept.res.name._len == 2 && FlowScan.kept.res.addr._len == StrLen("서울 A동")
    && FlowScan.kept.res.birth._len == 8 && FlowScan.kept.res.found == 1 && !FlowScan.FactsAllow.Has("ScanCsmsResult"))
s := JoinL(FlowScan.StopFacts())
Check("CS-5b 해석 줄에 이름·생년월일·주소 없음 (글자 수만)", InStr(s, "name (2자)") && !InStr(s, "이나") && !InStr(s, "19900101") && !InStr(s, "서울") && InStr(s, "nameCellN 3"), s)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-6 실사용자: 계약 목록 번호 칸 -> 결과 있음 / 주소 = 번호가 맞는 계약", c.found && c.contractHit && !c.groupHit && c.addr == "부산 B동" && c.name == "이나", c.found " " c.addr)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-7 계약자 조회는 계약 목록 번호를 보지 않음 (묶음만) -> 결과 아님", !c.found && !c.none && !c.contractHit)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "")
Check("CS-7b 종류 모름 -> 둘 다 봄 (계약 목록 번호 칸)", c.found && c.contractHit && c.addr == "부산 B동")
NextScan := FS(CsmsScreen({ birth2: "", birth3: "" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-8 생년월일 모두 빈 칸 -> 맨 위 줄 이름 + 빈 생년월일", c.found && c.name == "김가" && c.birth == "", c.name "/" c.birth)
NextScan := FS(CsmsScreen({ birth1: "123-45-67890" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-9 사업자번호는 그대로", c.name == "김가" && c.birth == "123-45-67890", c.birth)
Check("CS-9b CsmsBirth 모양", FlowScan.CsmsBirth(" 19900101-1 ") == "19900101" && FlowScan.CsmsBirth("19900101") == "19900101" && FlowScan.CsmsBirth("19900101-12") == "19900101-12")
; 0.5.0 점검 A4: ScanCsmsResult anyRow (Shift+F1 CSMS 읽기 - 조회 없이 화면만) / A1: 고객 줄이 여럿이면 고른 줄(하이라이트 - 짐작)만
SgN := 0
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &SgN, true)
Check("AR-1 anyRow + 번호 일치 -> 결과 있음·rowOnly 아님 / 고객 3명 -> 고른 줄(rg-focused-row - 첫 줄 김가)의 이름", c.found && !c.rowOnly && c.groupHit && c.name == "김가" && c.birth == "" && !c.multiNoPick, c.found " " c.rowOnly " " c.name)
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("AR-2 anyRow + 번호 빈 값 -> 고객 줄로만 결과 있음(rowOnly) · 맨 위 계약 주소", c.found && c.rowOnly && c.addr == "서울 A동", c.found " " c.rowOnly " " c.addr)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01077778888", "실사용자", &SgN, true)
Check("AR-3 anyRow + 실사용자 + 번호 불일치 -> rowOnly · 번호 칸이 아니라 맨 위 계약 주소", c.found && c.rowOnly && !c.contractHit && c.addr == "서울 A동", c.addr)
NextScan := FS(CsmsScreen({ noRows: true }))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("AR-4 anyRow + 고객 줄 0개 -> 결과 없음", !c.found && !c.rowOnly && c.custRowN == 0)
NextScan := FS(CsmsScreen({ noRows: true }))
c := FlowScan.ScanCsmsResult(1, "", "")
Check("AR-4b (대조) anyRow 없이 번호 빈 값 -> 결과 없음 (F1 길 그대로)", !c.found)
Focus2(a, mode) {   ; mode 'row2' = 고른 줄 표시를 둘째 줄로 / 'none' = 고른 줄 없음 / 'cell3' = 셋째 줄 이름 칸 rg-focused-cell
    for el in a {
        if InStr(el.Cls, "rg-focused-row")
            (mode == "row2") ? (el.ry := 380) : (el.Cls := "rg-data-row")
        if (mode == "cell3" && el.Name == "박다")
            el.Cls := "rg-data-cell rg-focused-cell"
    }
    return a
}
NextScan := FS(Focus2(CsmsScreen(), "row2"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("AR-5 고객 여러 명 + 고른 줄(둘째 줄 rg-focused-row) -> 그 줄 이름·생년월일", c.name == "이나" && c.birth == "19900101" && !c.multiNoPick, c.name "/" c.birth)
NextScan := FS(Focus2(CsmsScreen(), "cell3"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("AR-5b 고른 줄이 칸 하이라이트(rg-focused-cell - 셋째 줄)여도 그 줄", c.name == "박다" && c.birth == "19851212", c.name "/" c.birth)
NextScan := FS(Focus2(CsmsScreen(), "none"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("AR-6 고객 여러 명 + 고른 줄 없음 -> 이름·생년월일 빈 값 + multiNoPick (첫 줄 것 넣지 않음)", c.found && c.name == "" && c.birth == "" && c.multiNoPick, c.name "/" c.multiNoPick)
NextScan := FS(Focus2(CsmsScreen(), "none"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("AR-6b (대조) F1 길(anyRow 아님)은 고른 줄과 상관없이 지금처럼 생년월일 있는 첫 줄", c.name == "이나" && !c.multiNoPick, c.name)
; 0.5.0 C (사용자 2026-11-06 '선택을 생년월일이 있는 걸로'): F1 길(anyRow 아님) 쓸 줄 고르기 정보 - pickNeed·pickIdx·pickFocused·pickFKnown + &pickCell(쓸 줄 이름 칸 - 결과·결정 읽기에는 없음)
;  (가짜 화면 기본: 김가(생년월일 없음·골라짐 rg-focused-row) / 이나(생년월일 있음) / 박다 - 업무 PC 실측 2026-11-06 16:27 골라진 줄 = 칸 rg-focused-cell·줄 rg-focused-row)
pkC := 0
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &SgN, false, &pkC)
Check("PK-1 생년월일 있는 첫 줄(둘째 이나)이 안 골라짐(첫 줄 김가가 골라짐) -> pickNeed·2째 줄·이름 칸(이나) 넘김 / 이름·생년월일은 이나", c.pickNeed && c.pickIdx == 2 && !c.pickFocused && c.pickFKnown && IsObject(pkC) && pkC.ref.Name == "이나" && c.name == "이나"
    , c.pickNeed " " c.pickIdx " " c.pickFocused " " (IsObject(pkC) ? pkC.ref.Name : "-"))
Check("PK-1b 이름 칸 요소는 결과·결정 읽기에 넣지 않음 (숫자·참거짓만)", !c.HasOwnProp("pickCell") && FlowScan.kept.res.pickIdx == 2 && !IsObject(FlowScan.kept.res.pickNeed))
pkC := 0
NextScan := FS(Focus2(CsmsScreen(), "row2"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &SgN, false, &pkC)
Check("PK-2 쓸 줄(이나)이 이미 골라짐 -> 고를 일 없음 (pickFocused)", !c.pickNeed && c.pickFocused && c.pickIdx == 2, c.pickNeed " " c.pickFocused)
NextScan := FS(Focus2(CsmsScreen(), "cell3"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("PK-3 다른 줄(셋째 박다 rg-focused-cell)이 골라짐 -> pickNeed", c.pickNeed && c.pickFKnown && c.pickIdx == 2, c.pickNeed " " c.pickFKnown)
NextScan := FS(Focus2(CsmsScreen(), "none"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("PK-4 골라진 줄을 못 가림 + 쓸 줄이 맨 위 줄이 아님 -> pickNeed (pickFKnown 거짓)", c.pickNeed && !c.pickFKnown && c.pickIdx == 2, c.pickNeed " " c.pickFKnown)
NextScan := FS(Focus2(CsmsScreen({ birth1: "19700101" }), "none"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("PK-5 골라진 줄 못 가림 + 쓸 줄이 맨 위 줄 -> 고를 일 없음", !c.pickNeed && c.pickIdx == 1, c.pickNeed " " c.pickIdx)
NextScan := FS(CsmsScreen({ birth2: "", birth3: "" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("PK-6 생년월일 있는 줄이 없음 -> 고를 일 없음 (맨 위 줄 그대로)", !c.pickNeed && c.pickIdx == 0 && c.name == "김가", c.pickNeed " " c.pickIdx)
pkC := 0
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &SgN, true, &pkC)
Check("PK-7 anyRow(CSMS 탭 Shift+F1 읽기)는 고르기 정보 없음 (누르지 않음)", !c.pickNeed && c.pickIdx == 0 && !IsObject(pkC), c.pickNeed " " c.pickIdx)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("PK-8 결과 아님(번호 안 맞음)이어도 고르기 정보는 셈 (누른 뒤 오른쪽 묶음이 바뀌어도 골라짐을 봄 - CsmsPickRow)", !c.found && c.pickNeed && c.pickIdx == 2, c.found " " c.pickNeed)
; 0.5.0 점검 v50-d5: ScanContactCardPhone 실제 걸러내기 (ContactCardPick 블록 - make_t3) - '전화하려면 클릭' 링크만·'전화번호1' 글만·화면 밖 뺌 / 결정 읽기에 번호 없음
NextScan := FS([FE("전화번호1", 50020, 41, 447, 52, 17), FE("전화번호2", 50020, 308, 447, 52, 17)
    , FE("전화하려면 클릭 010-1111-2222", 50005, 41, 463, 110, 20), FE("전화하려면 클릭 010-9999-8888", 50005, 308, 463, 109, 20)
    , FE("다른 링크 010-3333-4444", 50005, 41, 464, 110, 20), FE("전화번호1", 50005, 41, 470, 110, 20)
    , FE("전화하려면 클릭 010-7777-6666", 50005, 41, 465, 110, 20, true), FE("전화하려면 클릭", 50005, 41, 466, 110, 20)
    , FE("전화하려면 클릭 010-5555-4444", 50005, 41, 463, 0, 0)])
cd := FlowScan.ScanContactCardPhone(1)
Check("CD5-1 링크는 '전화하려면 클릭'으로 시작하고 번호가 있는 것만(다른 링크·이름이 '전화번호1'인 링크·화면 밖·크기 0·번호 없음 뺌) / 제목은 '전화번호1' 글만 -> 전화번호1 번호"
    , cd.ok && cd.phone == "01011112222" && cd.titleN == 1 && cd.linkN == 2 && cd.pairN == 1, cd.phone " " cd.titleN " " cd.linkN " " cd.pairN)
Check("CD5-2 결정 읽기에 번호 없음 (찾음·이유·개수만)", FlowScan.kept.name == "ScanContactCardPhone" && !FlowScan.kept.res.HasOwnProp("phone") && FlowScan.kept.res.found == 1 && FlowScan.kept.res.linkN == 2)
NextScan := FS([FE("전화번호2", 50020, 308, 447, 52, 17), FE("전화하려면 클릭 010-9999-8888", 50005, 308, 463, 109, 20)])
cd := FlowScan.ScanContactCardPhone(1)
Check("CD5-3 '전화번호1' 제목 없음(전화번호2만) -> 번호 빈 값 + 이유", cd.ok && cd.phone == "" && cd.why == "'전화번호1' 칸 제목 없음", cd.why)
NextScan := FS([], -1)
cd := FlowScan.ScanContactCardPhone(1)
Check("CD5-4 화면 읽기 실패 -> ok 거짓 · 이유 '화면 읽기 실패'", !cd.ok && cd.why == "화면 읽기 실패", cd.why)
Check("CD6-0 0.13.2 읽기 실패 -> 화면 밖 0개 · 담은 요소 없음", cd.offN == 0 && cd.offEls.Length == 0, cd.offN)
; 0.13.2 (사용자 2026-11-11 Shift+F1 '맨 위로 올린 뒤 읽기 (추천)'): 화면 밖(Off)이면서 크기가 있는 '전화번호1' 제목만 셈 (링크·크기 0·다른 이름·이름이 '전화번호1'인 링크는 아님) / 판정은 화면 안만
offA := FE("전화번호1", 50020, 41, -300, 52, 17, true), offB := FE("전화번호1", 50020, 41, -200, 52, 17, true)
offC := FE("전화번호1", 50020, 41, -100, 52, 17, true), offD := FE("전화번호1", 50020, 41, -50, 52, 17, true)
NextScan := FS([offA, FE("전화번호1", 50020, 41, -400, 0, 0, true), FE("전화하려면 클릭 010-7777-6666", 50005, 41, -280, 110, 20, true)
    , FE("전화번호1", 50005, 41, -260, 110, 20, true), FE("전화번호2", 50020, 308, -300, 52, 17, true), offB, offC, offD])
cd := FlowScan.ScanContactCardPhone(1)
Check("CD6-1 화면 밖 '전화번호1' 제목만 셈 (크기 0·링크·이름이 '전화번호1'인 링크·전화번호2는 뺌) -> offN 4 · 담은 요소도 4개 모두 (한도 없음) · 판정은 화면 안만(번호 없음)"
    , cd.ok && cd.phone == "" && cd.offN == 4 && cd.offEls.Length == 4 && cd.offEls[1] == offA && cd.offEls[4] == offD && cd.titleN == 0 && cd.linkN == 0
    , cd.offN " " cd.offEls.Length " " cd.titleN " " cd.linkN)
Check("CD6-2 결정 읽기에는 offN 개수만 (요소·번호 없음)", FlowScan.kept.res.HasOwnProp("offN") && FlowScan.kept.res.offN == 4 && !FlowScan.kept.res.HasOwnProp("offEls") && !FlowScan.kept.res.HasOwnProp("phone"))
NextScan := FS([FE("전화번호1", 50020, 41, 447, 52, 17), FE("전화하려면 클릭 010-1111-2222", 50005, 41, 463, 110, 20), offA])
cd := FlowScan.ScanContactCardPhone(1)
Check("CD6-3 화면 안 카드로 번호를 찾아도 화면 밖 제목은 셈 (호출부가 번호가 없을 때만 씀)", cd.phone == "01011112222" && cd.offN == 1, cd.phone " " cd.offN)
; 맨 위로 (실제 ContactCardScrollTop + 가짜 ScrollAncestorsTop - 요소마다 '맨 위로 n곳'을 돌려줌)
global AncSeq := [], AncGot := []
FakeAncTop(cls, el) {
    global AncSeq, AncGot
    AncGot.Push(el)
    return AncSeq.Length ? AncSeq.RemoveAt(1) : 0
}
origAnc2 := UIAHelper.GetOwnPropDesc("ScrollAncestorsTop")
UIAHelper.DefineProp("ScrollAncestorsTop", { Call: FakeAncTop })
AncSeq := [2, 0, 1], AncGot := []
n6 := FlowScan.ContactCardScrollTop({ offEls: [offA, offB, offC] })
Check("CD6-4 담은 요소마다 조상 맨 위로 (3개) -> 곳 수 합", n6 == 3 && AncGot.Length == 3 && AncGot[1] == offA && AncGot[3] == offC, n6 " " AncGot.Length)
AncSeq := [], AncGot := []
n6 := FlowScan.ContactCardScrollTop({ offEls: [] }), n7 := FlowScan.ContactCardScrollTop({ phone: "" }), n8 := FlowScan.ContactCardScrollTop(0)
Check("CD6-5 담은 요소 없음·칸 없음·결과 아님 -> 0 (스크롤 요청 없음)", n6 == 0 && n7 == 0 && n8 == 0 && AncGot.Length == 0, n6 " " n7 " " n8)
AncSeq := [0], AncGot := []
n6 := FlowScan.ContactCardScrollTop({ offEls: [offA] })
Check("CD6-6 이미 맨 위·스크롤 칸 없음(0곳) -> 0", n6 == 0 && AncGot.Length == 1, n6)
UIAHelper.DefineProp("ScrollAncestorsTop", origAnc2)
; 0.5.0 '구독 청약 내역조회' 화면 읽기 (업무 PC 실측 2026-11-06 자리 그대로 - FlowScan.ScanCsmsSubscribe 머리)
SubScreen(opt := 0) {   ; opt: { total: "3" / "" = 건수 글 없음, single: '총 N 건' 한 글, data: 결과 칸 수, noTab, focus } (0.7.0: 건수·결과 칸은 청약 읽기가 보지 않음 - F2 SB-4·흉내 화면용)
    O(k, d) => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d
    a := [FE("고객 통합 관리", 50019, 7, 1008, 127, 32)]
    if !O("noTab", false)
        a.Push(FE("구독 청약 내역조회", 50019, 131, 1008, 149, 32))
    a.Push(FE("등록일자", 50020, 1057, 234, 43, 14), FE("YYYY.MM.DD", 50004, 1240, 225, 94, 32), FE("YYYY.MM.DD", 50004, 1125, 225, 93, 32)
        , FE("입력하세요", 50004, 911, 380, 128, 18), FE("휴대폰번호(계약자)", 50020, 1103, 375, 54, 28), FE("", 50020, 1171, 387, 4, 15)
        , FE("입력하세요", 50004, 1470, 380, 128, 18), FE("입력하세요", 50004, 1183, 380, 143, 18)
        , FE("초기화", 50000, 1761, 251, 65, 32), FE("조회", 50000, 1830, 251, 56, 32), FE("청약 목록", 50020, 34, 537, 90, 19)
        , FE("계약번호", 50029, 175, 568, 100, 42, false, "rg-header-cell rg-header"), FE("청약번호", 50029, 75, 568, 100, 42, false, "rg-header-cell rg-header"))
    t := O("total", "3")
    if O("single", false)
        a.Push(FE("총 " t " 건", 50020, 135, 539, 40, 16))
    else if (t != "")
        a.Push(FE("총", 50020, 135, 539, 17, 16), FE(t, 50020, 151, 539, 10, 16), FE("건", 50020, 160, 539, 13, 16))
    Loop O("data", 3)
        a.Push(FE("2025110" A_Index, 50029, 75, 610 + (A_Index - 1) * 38, 100, 38, false, (O("focus", false) && A_Index == 1) ? "rg-data-cell rg-focused-cell" : "rg-data-cell rg-data-readonly-cell"))
    return a
}
NextScan := FS(SubScreen())
UIAHelper.DefineProp("CondCT", { Call: CondSpy })
CondTypes := ""
u := FlowScan.ScanCsmsSubscribe(1)
UIAHelper.DefineProp("CondCT", { Call: (cls, types*) => 1 })
Check("SB-1 청약 화면: 탭(131)·선택·고객 통합 관리 탭(7) / 등록일자 시작 칸(왼쪽 1125) / 휴대폰번호(계약자) 오른쪽 첫 칸(1183) / '조회'만(초기화 아님)",
    u.ok && u.tab.x == 131 && u.tabSel == 1 && u.mainTab.x == 7 && u.date.x == 1125 && u.phoneIn.x == 1183 && u.btn.x == 1830 && u.btnN == 1
    , u.date.x "/" u.phoneIn.x "/" u.btnN)
sb1b := (u.HasOwnProp("total") || u.HasOwnProp("dataN") || u.HasOwnProp("phoneHit") ? 1 : 0) "|" ((FlowScan.kept.name == "ScanCsmsSubscribe" && !FlowScan.kept.res.HasOwnProp("total")) ? 1 : 0) "|" CondTypes
Check("SB-1b 0.7.0: 결과(건수·결과 칸·번호 보임)는 읽지 않음 - 반환·결정 읽기에 없음 / 결과 표 칸(50029)은 화면 읽기 조건에서 뺌 / 결정 읽기 이름"
    , sb1b == "0|1|50019,50004,50000,50020", sb1b)
NextScan := FS(SubScreen({ total: "0", data: 0 }))
u := FlowScan.ScanCsmsSubscribe(1)
Check("SB-2 결과 없음 화면도 칸·단추를 똑같이 찾음", u.ok && u.date.x == 1125 && u.phoneIn.x == 1183 && u.btn.x == 1830)
NextScan := FS(SubScreen({ noTab: true }))
Check("SB-3 청약 탭 없음 -> 0 / 화면 읽기 실패 -> ok 거짓", FlowScan.ScanCsmsSubscribe(1).tab == 0 && (NextScan := FS([], -1), !FlowScan.ScanCsmsSubscribe(1).ok))
NextScan := FS(SubScreen({ focus: true }))
k := FlowScan.ScanCsmsContracts(1)
Check("SB-4 F2가 청약 화면 하이라이트(결과 칸 rg-focused-cell)에서 눌려도 계약 목록으로 보지 않음 ('고객 계약 목록' 글 없음)", !k.list && k.cons.Length == 0 && k.hiIn == 0, k.list " " k.cons.Length " " k.hiIn)
; B2: 청약 화면이 앞이어도 F1 CSMS 조회 길(ScanCsmsPhoneSearch)이 '고객 통합 관리' 탭(선택 안 됨)을 찾음 -> CsmsSearchPhone [하단 탭 이동]이 눌러 돌아감
UIAHelper.DefineProp("GetSelectedState", { Call: (cls, el) => 0 })
NextScan := FS(SubScreen())
p := FlowScan.ScanCsmsPhoneSearch(1)
UIAHelper.DefineProp("GetSelectedState", { Call: (cls, el) => 1 })
Check("SB-5 (B2) 청약 화면에서 F1 CSMS 조회: '고객 통합 관리' 탭 찾음·선택 안 됨 / CSMS 입력칸('입력하세요.')은 없음 -> 그 탭을 눌러 돌아가는 길 (Settled)", IsObject(p.tab) && p.tab.x == 7 && p.tabSel == 0 && !p.input, p.tabSel " " p.input)
NextScan := FS(CsmsScreen({ group: "휴대폰번호", noCust: true, noCon: true }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-10 결과 없음 = 고객 목록의 '조회결과가 없습니다' (묶음은 라벨만)", c.ok && c.none && !c.found && c.noResN == 2 && c.noResCust == 1 && c.contractReady && c.name == "")
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666", noCon: true }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-11 계약 목록만 '결과 없음' -> 결과 없음 아님 (고객 목록에 줄 있음)", !c.none && !c.found && c.noResCust == 0 && c.noResN == 1)
NextScan := FS(CsmsScreen({ noContract: true }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-12 계약 목록 아직 안 그려짐 -> contractReady 0 (주소 빈 값)", c.found && !c.contractReady && c.addr == "", c.contractReady)
NextScan := FS([FE("조회결과가 없습니다", 50029, 50, 345, 310, 280)])
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-13 머리글을 못 읽음 + '조회결과가 없습니다' -> 결과 없음", c.none && !c.custHdr && c.noResCust == 1)
NextScan := FS([], -1)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-14 읽기 실패 -> ok 0 (Keep)", !c.ok && !c.found && !c.none && FlowScan.kept.name == "ScanCsmsResult" && FlowScan.kept.res.ok == 0)
NextScan := FS([], 0)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-15 정상 읽기 0개 -> ok 1, 있음·없음 모두 아님", c.ok && !c.found && !c.none)
; 점검 csms-1: 서명 (조회 전과 비교 - 메모리만, 결과·Keep에 없음)
NextScan := FS(CsmsScreen())
sg := 0
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("CS-16 서명: 고객 목록 줄(이름·생년월일) / 계약번호 칸 / 계약 그려짐", IsObject(sg) && sg.cust == "김가`t`n이나`t19900101-1`n박다`t19851212-2`n" && sg.con == "25000001`n25000002`n" && sg.conDrawn && !sg.conNone, IsObject(sg) ? sg.con : "없음")
Check("CS-16b 서명은 결과·결정 읽기 기억에 없음", !c.HasOwnProp("cust") && !c.HasOwnProp("con") && !FlowScan.kept.res.HasOwnProp("cust") && !FlowScan.kept.res.HasOwnProp("con") && !InStr(JoinL(FlowScan.StopFacts()), "25000001"))
NextScan := FS(CsmsScreen({ group: "휴대폰번호", noCust: true, noCon: true }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("CS-17 결과 없음 화면 서명: 고객 빈 값 / 계약 '조회결과가 없습니다'뿐", sg.cust == "" && sg.con == "" && !sg.conDrawn && sg.conNone)
NextScan := FS([], -1)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("CS-17b 읽기 실패 -> 서명 0", sg == 0)
; 점검 csms-2: 계약 목록 '휴대폰번호'·'주소'는 묶음 머리글 '실사용자' 안 열만
OutsideScreen(withGrp) {
    a := CsmsScreen({ group: "휴대폰번호 010-5555-6666" })
    for el in a
        if (el.Name == "010-1111-2222")
            el.Name := "010-7777-8888"                         ; 실사용자 열의 번호는 다르게
    a.Push(HC("휴대폰번호", 1000, 662, 120), DC("010-1111-2222", 1000, 740, 120))   ; 묶음 밖(다른 묶음) '휴대폰번호' 열에만 번호가 맞음
    if (!withGrp) {
        b := []
        for el in a
            if !(el.Name == "실사용자")
                b.Push(el)
        a := b
    }
    return a
}
NextScan := FS(OutsideScreen(true))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-18 묶음 '실사용자' 밖의 '휴대폰번호' 열은 보지 않음 -> 결과 아님", c.userGrp && !c.contractHit && !c.found, c.contractHit)
NextScan := FS(OutsideScreen(false))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-18b 묶음 머리글을 못 찾으면 그 이름의 열 모두 (지금처럼)", !c.userGrp && c.contractHit && c.found)
; 점검 csms-3: 가로 스크롤로 밀린 머리글이 고정 열 위에 겹침 -> 왼쪽 x·너비가 같은 머리글을 먼저
ov := CsmsScreen()
ov.InsertAt(3, HC("밀린열", 55, 320, 150))                    ; '구독고객명'(50, 150)보다 먼저 읽히고 가운데 x도 품음
NextScan := FS(ov)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-19 겹친 머리글 -> 같은 x·너비 머리글('구독고객명')로 열을 정함", c.found && c.nameCellN == 3 && c.name == "이나", c.nameCellN)
ov2 := CsmsScreen()
for el in ov2
    if (el.Name == "김가" || el.Name == "이나" || el.Name == "박다")
        el.rx += 7, el.rw -= 10                                 ; 너비가 다른 칸 -> 가운데 x 규칙 (예전)
NextScan := FS(ov2)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-19b 같은 x·너비 머리글이 없으면 가운데 x를 품은 바로 위 머리글 (예전 규칙)", c.found && c.nameCellN == 3, c.nameCellN)
; 7.3.1 (사용자 2026-10-27): 주소는 칸 하나만 - 실사용자 = 번호가 맞은 칸과 같은 줄 / 없으면 그 계약의 맨 위 / 계약자 = 맨 위 계약의 맨 위 (빈 칸 건너뜀)
AddrScreen(line1Phone, line1Addr, line2Phone, line2Addr, top1 := "서울 A동", top2 := "서울 A동", grp := "휴대폰번호 010-5555-6666") {
    a := CsmsScreen({ group: grp, noContract: true })
    a.Push(DC("25000001", 50, 700, 150, 40), DC("010-9999-0000", 400, 700, 120), DC(top1, 640, 700, 260), DC(top2, 640, 720, 260))
    a.Push(DC("25000002", 50, 740, 150, 40), DC(line1Phone, 400, 740, 120), DC(line1Addr, 640, 740, 260), DC(line2Phone, 400, 760, 120), DC(line2Addr, 640, 760, 260))
    return a
}
NextScan := FS(AddrScreen("010-2222-3333", "부산 B동", "010-1111-2222", "부산 C동"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-20 실사용자: 번호가 둘째 줄에서 맞음 -> 그 줄의 주소 하나", c.found && c.addr == "부산 C동", c.addr)
NextScan := FS(AddrScreen("010-1111-2222", "", "", "부산 B동"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-20b 번호 줄의 주소 칸이 빔 -> 그 계약의 맨 위(비지 않은) 주소", c.found && c.addr == "부산 B동", c.addr)
NextScan := FS(AddrScreen("010-1111-2222", "부산 B동", "", "부산 B동"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-20c 같은 계약 두 줄에 같은 주소 -> 한 번만", c.addr == "부산 B동", c.addr)
NextScan := FS(AddrScreen("010-7777-8888", "부산 B동", "", "부산 B동", "", "서울 A동", "휴대폰번호 010-1111-2222"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-20d 계약자: 맨 위 계약 첫 줄 주소가 빔 -> 그 계약의 둘째 줄 주소 하나", c.found && c.groupHit && c.addr == "서울 A동", c.addr)
; 0.0.1 (사용자 2026-11-02): 오른쪽 고객 정보 '휴대폰번호' 묶음 [50026]의 번호 = custPhone (계약자 전화번호 - 보이는 그대로, found일 때만)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21 실사용자 결과 -> '휴대폰번호' 묶음 번호를 보이는 그대로 받음 (묶음 1개·번호 1가지)", c.found && c.custPhone == "010-5555-6666" && c.custPhoneGrpN == 1 && c.custPhoneNumN == 1, c.custPhone)
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-21b 계약자 조회: groupHit 그대로 + 같은 묶음 번호도 받음", c.found && c.groupHit && !c.contractHit && c.custPhone == "010-1111-2222", c.custPhone)
NextScan := FS(CsmsScreen({ group: "휴대폰번호" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21c 라벨만 (번호 없음) -> 빈 값 (묶음 1개·번호 0가지)", c.found && c.custPhone == "" && c.custPhoneGrpN == 1 && c.custPhoneNumN == 0, c.custPhone)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 -" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21d 뒤 글에 숫자가 없음 -> 빈 값 (개발 결정)", c.found && c.custPhone == "" && c.custPhoneNumN == 0, c.custPhone)
a := CsmsScreen({ group: "휴대폰번호 010-5555-6666" })
a.Push(FE("휴대폰번호 010-7777-8888", 50026, 1500, 240, 300, 30))
NextScan := FS(a)
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21e 서로 다른 번호 묶음 2개 -> 애매 -> 빈 값 (묶음 2개·번호 2가지)", c.found && c.custPhone == "" && c.custPhoneGrpN == 2 && c.custPhoneNumN == 2, c.custPhone)
a := CsmsScreen({ group: "휴대폰번호 010-5555-6666" })
a.Push(FE("휴대폰번호:`n010-5555-6666", 50026, 1510, 205, 280, 20))   ; 부모·자식 묶음처럼 같은 번호 (콜론·줄바꿈)
NextScan := FS(a)
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21f 같은 번호 묶음 2개(콜론·줄바꿈 섞임) -> 하나로 셈 -> 그 번호", c.found && c.custPhone == "010-5555-6666" && c.custPhoneGrpN == 2 && c.custPhoneNumN == 1, c.custPhone)
NextScan := FS(CsmsScreen({ group: "전화번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CS-21g '전화번호' 묶음은 쓰지 않음 -> 빈 값 (묶음 0개)", c.found && c.custPhone == "" && c.custPhoneGrpN == 0, c.custPhoneGrpN)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CS-21h 결과 아님 -> 번호 빈 값 (개수는 셈)", !c.found && c.custPhone == "" && c.custPhoneNumN == 1, c.custPhone)
NextScan := FS(CsmsScreen({ group: "휴대폰번호 010-5555-6666" }))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
s := JoinL(FlowScan.StopFacts())
Check("CS-21i 결정 읽기: 번호는 글자 수만 (해석 줄에 번호 없음)", FlowScan.kept.res.custPhone._len == 13 && FlowScan.kept.res.custPhoneNumN == 1 && !InStr(s, "5555") && InStr(s, "custPhone (13자)"), s)
FlowScan.kept := 0

; ==========================================================
; 0.2.0 (사용자 2026-11-04) F1 CSMS 주소: 해지·만기(취소선 - 계약번호 칸 클래스 'deleted-row') 계약은 건너뜀
; 0.14.0 (사용자 2026-11-12 '주소와 같은 계약 하나 (추천)'): 계약번호(contractNo) = 주소를 고른 그 계약의 계약번호 칸 (8자리 꼴만) - 아래 CD-1~7에 함께 봄
;  가짜 화면: CsmsScreen 계약 목록 머리글 그대로 / 계약번호 칸 한 줄(20px - 해지·만기)·두 줄(40px) 섞음, 주소 칸은 칸 세로 가운데로 계약에 짝
; ==========================================================
DelNo(no, y, h := 20) => FE(no, 50029, 50, y, 150, h, false, "rg-data-cell deleted-row-transparent rg-data-readonly-cell")
DelScreen(cons, grp := "휴대폰번호 010-1111-2222") {   ; cons: [{ no, del, rows: [[번호, 주소], …] }] 위에서부터 (줄마다 20px, y 700부터)
    a := CsmsScreen({ group: grp, noContract: true }), y := 700
    for c in cons {
        h := 20 * c.rows.Length
        a.Push(c.del ? DelNo(c.no, y, h) : DC(c.no, 50, y, 150, h))
        for r in c.rows {
            a.Push(DC(r[1], 400, y, 120), DC(r[2], 640, y, 260))
            y += 20
        }
    }
    return a
}
NextScan := FS(DelScreen([{ no: "25000001", del: true, rows: [["010-9999-0000", "서울 X동"]] }
    , { no: "25000002", del: false, rows: [["010-8888-0000", "부산 B동"], ["", "부산 B동"]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CD-1 계약자: 맨 위 계약이 해지·만기(한 줄 20px) -> 다음 계약(두 줄 40px) 주소 + 건너뜀 1", c.found && c.groupHit && c.addr == "부산 B동" && c.addrDelSkip == 1 && !c.addrAllDel && c.contractNo == "25000002", c.addr " / " c.addrDelSkip " / " c.contractNo)
NextScan := FS(DelScreen([{ no: "25000001", del: true, rows: [["", "서울 X동"]] }, { no: "25000002", del: true, rows: [["", "부산 B동"], ["", ""]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CD-2 계약자: 보이는 계약이 모두 해지·만기 -> 지금처럼 맨 위 계약 주소 + addrAllDel (건너뜀 0)", c.found && c.addr == "서울 X동" && c.addrAllDel && c.addrDelSkip == 0 && c.contractNo == "25000001", c.addr " / " c.addrAllDel " / " c.contractNo)
NextScan := FS(DelScreen([{ no: "25000001", del: false, rows: [["", "서울 A동"], ["", ""]] }, { no: "25000002", del: true, rows: [["", "부산 B동"]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CD-3 계약자: 맨 위가 해지·만기 아님 -> 지금과 같음 (건너뜀 0)", c.addr == "서울 A동" && c.addrDelSkip == 0 && !c.addrAllDel && c.contractNo == "25000001", c.addr " / " c.contractNo)
grpU := "휴대폰번호 010-5555-6666"
NextScan := FS(DelScreen([{ no: "25000001", del: true, rows: [["010-1111-2222", "서울 X동"]] }
    , { no: "25000002", del: false, rows: [["010-7777-0000", "부산 B동"], ["", "부산 B동"]] }
    , { no: "25000003", del: false, rows: [["010-1111-2222", "대구 C동"], ["", "대구 C동"]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CD-4 실사용자: 번호가 맞는 맨 위 계약이 해지·만기 -> 번호가 맞는 다음 계약 주소 + 건너뜀 1", c.found && c.contractHit && c.addr == "대구 C동" && c.addrDelSkip == 1 && !c.addrAllDel && c.contractNo == "25000003", c.addr " / " c.addrDelSkip " / " c.contractNo)
NextScan := FS(DelScreen([{ no: "25000001", del: true, rows: [["010-1111-2222", "서울 X동"]] }
    , { no: "25000002", del: false, rows: [["010-7777-0000", "부산 B동"], ["", "부산 B동"]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CD-5 실사용자: 번호가 맞는 계약이 모두 해지·만기 -> 지금처럼 맨 위 맞는 계약 주소 + addrAllDel (다른 계약 주소 아님) · 계약번호도 그 계약", c.found && c.addr == "서울 X동" && c.addrAllDel && c.addrDelSkip == 0 && c.contractNo == "25000001", c.addr " / " c.contractNo)
NextScan := FS(DelScreen([{ no: "25000001", del: false, rows: [["010-1111-2222", "서울 A동"], ["", ""]] }
    , { no: "25000002", del: true, rows: [["010-1111-2222", "부산 X동"]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("CD-6 실사용자: 맨 위 맞는 계약이 해지·만기 아님 -> 지금과 같음", c.addr == "서울 A동" && c.addrDelSkip == 0 && !c.addrAllDel && c.contractNo == "25000001", c.addr " / " c.contractNo)
NextScan := FS(CsmsScreen())
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("CD-7 해지·만기 없는 화면 -> 두 값 0 + 서명은 그대로 (계약번호 칸 글) · 계약번호 = 맨 위 계약", c.addr == "서울 A동" && c.addrDelSkip == 0 && !c.addrAllDel && sg.con == "25000001`n25000002`n" && c.contractNo == "25000001", c.addrDelSkip " / " c.contractNo)
Check("CD-8 결정 읽기에 두 값은 숫자로 · 0.14.0 계약번호는 해석 줄에 글자 수만 (번호 없음)", FlowScan.kept.res.addrDelSkip == 0 && FlowScan.kept.res.addrAllDel == 0 && !InStr(KF("ScanCsmsResult", { contractNo: "25000001" }), "25000001"))
NextScan := FS(DelScreen([{ no: "2500001", del: false, rows: [["", "서울 A동"], ["", ""]] }, { no: "25000002", del: false, rows: [["", "부산 B동"]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CD-9 0.14.0 주소 계약의 계약번호가 8자리 꼴이 아님(7자리) -> 계약번호 빈 값 (다음 계약 번호를 대신 넣지 않음 · 주소는 그대로)", c.found && c.addr == "서울 A동" && c.contractNo == "", c.addr " / " c.contractNo)
; 0.15.0 (사용자 2026-11-13 '계약 목록에서 클릭한 줄' · 없으면 '지금 규칙대로 (추천)'): Shift+F1 CSMS 화면 읽기(anyRow)는 계약 목록 하이라이트(rg-focused-cell) 계약의 주소·계약번호
;  가짜 화면: DelScreen - 계약 셋 (첫째 두 줄 / 둘째 해지·만기 한 줄 / 셋째 한 줄)
HiMark(a, text) {   ; 그 글의 데이터 칸에 하이라이트를 더함 (F2가 보는 '클릭한 칸' 꼴 - 업무 PC 실측 2026-11-04 'rg-data-cell … rg-focused-cell')
    for el in a
        if (el.CT == 50029 && el.Name == text && InStr(el.Cls, "rg-data-cell"))
            el.Cls .= " rg-focused-cell"
    return a
}
cons3 := [{ no: "25000001", del: false, rows: [["", "서울 A동"], ["", ""]] }, { no: "25000002", del: true, rows: [["", "부산 X동"]] }, { no: "25000003", del: false, rows: [["", "대구 C동"]] }]
NextScan := FS(HiMark(DelScreen(cons3), "25000003"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-1 Shift+F1 CSMS: 계약 목록에서 클릭한 계약(셋째 계약번호 칸) -> 그 계약 주소·계약번호 · conHi", c.found && c.addr == "대구 C동" && c.contractNo == "25000003" && c.conHi && c.conHiN == 1 && !c.conHiDel, c.addr " / " c.contractNo " / " c.conHiN)
NextScan := FS(HiMark(DelScreen(cons3), "대구 C동"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-1b 같은 계약의 다른 칸(주소 칸)을 클릭해도 그 계약", c.addr == "대구 C동" && c.contractNo == "25000003" && c.conHi, c.addr " / " c.contractNo)
NextScan := FS(DelScreen(cons3))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-2 클릭한 칸 없음 -> 지금 규칙 (해지·만기 아닌 맨 위 계약) · conHi 거짓", c.addr == "서울 A동" && c.contractNo == "25000001" && !c.conHi && c.conHiN == 0, c.addr " / " c.contractNo)
NextScan := FS(HiMark(DelScreen(cons3), "25000002"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-3 해지·만기 계약을 클릭 -> 그 계약 그대로 (건너뛰지 않음) · conHiDel", c.addr == "부산 X동" && c.contractNo == "25000002" && c.conHi && c.conHiDel && c.addrDelSkip == 0, c.addr " / " c.contractNo " / " c.addrDelSkip)
NextScan := FS(HiMark(HiMark(DelScreen(cons3), "25000002"), "25000003"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-4 클릭한 칸이 둘 -> 고르지 않고 지금 규칙 · conHiN 2", c.addr == "서울 A동" && c.contractNo == "25000001" && !c.conHi && c.conHiN == 2, c.addr " / " c.conHiN)
NextScan := FS(HiMark(DelScreen(cons3), "25000003"))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CH-5 (대조) F1 조회 길(anyRow 아님)은 하이라이트를 보지 않음 -> 지금 규칙", c.found && c.addr == "서울 A동" && c.contractNo == "25000001" && !c.conHi && c.conHiN == 0, c.addr " / " c.conHiN)
NextScan := FS(HiMark(DelScreen(cons3), "김가"))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("CH-6 고객 목록 칸 하이라이트(고른 고객)는 계약으로 보지 않음 -> 지금 규칙 · 고객 줄 고르기는 그대로", c.addr == "서울 A동" && !c.conHi && c.conHiN == 0 && c.name == "김가", c.addr " / " c.conHiN " / " c.name)

; ==========================================================
; 0.10.0 (사용자 2026-11-10 '생년월일·사업자번호 자리에 계약종료일' · '주소와 같은 계약'): ScanCsmsResult endDate = '계약종료일' 열 칸 (주소를 고른 계약과 같은 규칙)
;  가짜 화면: DelScreen과 같음 + '계약종료일' 머리글(x hx, y 662 - 업무 PC 실측 2026-11-10 11:17: 머리글 둘째 줄 100x21) · 줄마다 그 열 칸 (rows: [번호, 주소, 종료일])
; ==========================================================
EndScreen(cons, grp := "휴대폰번호 010-1111-2222", hx := 250, withHdr := true) {
    a := CsmsScreen({ group: grp, noContract: true }), y := 700
    if (withHdr)
        a.Push(HC("계약종료일", hx, 662, 100))
    for c in cons {
        h := 20 * c.rows.Length
        a.Push(c.del ? DelNo(c.no, y, h) : DC(c.no, 50, y, 150, h))
        for r in c.rows {
            a.Push(DC(r[1], 400, y, 120), DC(r[2], 640, y, 260), DC(r[3], hx, y, 100))
            y += 20
        }
    }
    return a
}
EdTwo := [{ no: "25000001", del: false, rows: [["010-9999-0000", "서울 A동", "2027-03-31"], ["", "서울 A동", ""]] }
    , { no: "25000002", del: false, rows: [["010-8888-0000", "부산 B동", "2028-01-31"], ["", "부산 B동", ""]] }]
NextScan := FS(EndScreen(EdTwo))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-1 계약자: 맨 위 계약 블록의 계약종료일 (주소와 같은 계약) · 보이는 그대로", c.found && c.groupHit && c.endDate == "2027-03-31" && c.addr == "서울 A동", c.endDate " / " c.addr)
s := JoinL(FlowScan.StopFacts())
Check("ED-1b 결정 읽기: 날짜는 글자 수만 (해석 줄에 날짜 없음 · 허용 목록 없음)", FlowScan.kept.res.endDate._len == 10 && !InStr(s, "2027") && InStr(s, "endDate (10자)") && !FlowScan.FactsAllow.Has("ScanCsmsResult"), s)
NextScan := FS(EndScreen([{ no: "25000001", del: true, rows: [["010-9999-0000", "서울 X동", "2026-01-31"]] }, EdTwo[2]]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-2 계약자: 맨 위 계약이 해지·만기 -> 건너뛴 다음 계약의 날짜 (주소와 같음 · 건너뜀 1)", c.endDate == "2028-01-31" && c.addr == "부산 B동" && c.addrDelSkip == 1, c.endDate " / " c.addr " / " c.addrDelSkip)
grpU := "휴대폰번호 010-5555-6666"
NextScan := FS(EndScreen([EdTwo[1], { no: "25000002", del: false, rows: [["010-7777-0000", "부산 B동", "2028-01-31"], ["010-1111-2222", "부산 C동", ""]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("ED-3 실사용자: 번호가 맞는 계약(둘째)의 날짜 - 번호 줄 날짜 칸이 비면 그 계약의 맨 위 날짜 (맨 위 계약 날짜 아님)", c.found && c.contractHit && c.endDate == "2028-01-31" && c.addr == "부산 C동", c.endDate " / " c.addr)
NextScan := FS(EndScreen([EdTwo[1], { no: "25000002", del: false, rows: [["010-7777-0000", "부산 B동", "2028-01-31"], ["010-1111-2222", "부산 C동", "2029-12-31"]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("ED-3b 실사용자: 번호가 맞은 줄에 날짜가 있으면 그 줄 날짜 (주소와 같은 규칙)", c.endDate == "2029-12-31" && c.addr == "부산 C동", c.endDate " / " c.addr)
NextScan := FS(EndScreen([{ no: "25000001", del: true, rows: [["010-1111-2222", "서울 X동", "2026-01-31"]] }
    , { no: "25000002", del: false, rows: [["010-1111-2222", "부산 B동", "2028-01-31"], ["", "부산 B동", ""]] }], grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "실사용자")
Check("ED-3c 실사용자: 번호가 맞는 맨 위 계약이 해지·만기 -> 번호가 맞는 다음 계약 날짜 (주소와 같음)", c.endDate == "2028-01-31" && c.addr == "부산 B동" && c.addrDelSkip == 1, c.endDate " / " c.addr)
NextScan := FS(EndScreen(EdTwo, , 1100, false))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-4 '계약종료일' 머리글 없음 -> 빈 값 (주소는 그대로)", c.found && c.endDate == "" && c.addr == "서울 A동", c.endDate " / " c.addr)
NextScan := FS(EndScreen(EdTwo, , 1100))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-5 가로 스크롤로 열 자리(x)가 바뀌어도 머리글 글자로 찾음", c.endDate == "2027-03-31", c.endDate)
NextScan := FS(EndScreen(EdTwo))
c := FlowScan.ScanCsmsResult(1, "", "", &SgN, true)
Check("ED-6 Shift+F1 CSMS 읽기(anyRow·번호로 못 가림 rowOnly) -> 맨 위 계약 날짜 (주소와 같음)", c.found && c.rowOnly && c.endDate == "2027-03-31" && c.addr == "서울 A동", c.endDate)
NextScan := FS(EndScreen(EdTwo, grpU))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-7 결과 아님 -> 빈 값", !c.found && c.endDate == "", c.endDate)
NextScan := FS(EndScreen([{ no: "25000001", del: false, rows: [["", "서울 A동", " 2027-03-31 "], ["", "", ""]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-8 앞뒤 빈칸은 지움 (머리글이 오류 파일 이름표 목록에 있는지는 t1_labels)", c.endDate == "2027-03-31", "[" c.endDate "]")
; 재점검 ed-1 (2026-11-10 - 보수적): 열은 계약 목록 머리글 줄('계약번호' 머리글과 세로로 겹침)의 '계약종료일'만 / 그 줄에 자리가 다른 같은 이름 머리글이 2개 이상이면 빈 값
a := EndScreen(EdTwo)
a.Push(HC("계약종료일", 1100, 662, 100), DC("2099-12-31", 1100, 700, 100))
NextScan := FS(a)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-9 계약 목록 머리글 줄에 '계약종료일'이 둘(자리 다름) -> 애매 -> 빈 값 (어느 쪽도 고르지 않음) · 머리글 수 2", c.found && c.endDate == "" && c.endHdrN == 2 && c.addr == "서울 A동", c.endDate " / " c.endHdrN)
a := EndScreen(EdTwo)
a.Push(HC("계약종료일", 250, 662, 100))
NextScan := FS(a)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-9b 같은 자리 머리글을 두 번 읽음 -> 하나로 셈 -> 날짜 그대로", c.endDate == "2027-03-31" && c.endHdrN == 1, c.endDate " / " c.endHdrN)
a := EndScreen(EdTwo, , 1100, false)
a.Push(HC("계약종료일", 1100, 800, 100), DC("2099-12-31", 1100, 830, 100))   ; 계약 목록 아래 다른 표의 같은 이름 열
NextScan := FS(a)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-10 계약 목록 아래 다른 표의 '계약종료일' 열은 쓰지 않음 (머리글 0 · 칸 0 · 빈 값)", c.found && c.endDate == "" && c.endHdrN == 0 && c.endCellN == 0, c.endDate " / " c.endHdrN " / " c.endCellN)
b := []
for el in EndScreen(EdTwo)
    if !(el.Name == "계약번호")
        b.Push(el)
NextScan := FS(b)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-11 '계약번호' 머리글을 못 찾음 -> 어느 표인지 몰라 날짜 빈 값 (주소는 지금처럼 맨 위 주소 칸)", c.found && c.endDate == "" && c.endHdrN == 0 && c.addr == "서울 A동", c.endDate " / " c.addr)
NextScan := FS(EndScreen([{ no: "25000001", del: true, rows: [["", "서울 X동", "2026-01-31"]] }, { no: "25000002", del: true, rows: [["", "부산 B동", "2026-06-30"], ["", "", ""]] }]))
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("ED-12 보이는 계약이 모두 해지·만기 -> 주소처럼 맨 위 계약 날짜 (addrAllDel)", c.endDate == "2026-01-31" && c.addr == "서울 X동" && c.addrAllDel, c.endDate " / " c.addr)
FlowScan.kept := 0

; ==========================================================
; 0.2.0 (사용자 2026-11-04) CSMS 고객 계약 목록 읽기 CsmsContractPick + FlowScan.ScanCsmsContracts
;  - 업무 PC 실측 좌표(창 기준)를 그대로: '고객 계약 목록' 글 @68 / '(총 N건)' 낱글자 @217~253 (그 사이 @139 10자리 숫자 글)
;    머리글 '계약번호' @67,652 100x42 · '제품군' @167 · '모델명' @267 / 계약번호 칸 100x76(두 줄) · 해지·만기 100x38(한 줄) / 줄 38px
; ==========================================================
global CurrentPhoneNumber := ""
TX(t, x, y, w := 8, h := 16) => FE(t, 50020, x, y, w, h)
CC(t, x, y, w, h, cls := "rg-data-cell rg-data-readonly-cell") => FE(t, 50029, x, y, w, h, false, cls)
global MCls := "rg-data-cell rg-merged-cell rg-data-readonly-cell", DelCls := "rg-data-cell deleted-row-transparent rg-data-readonly-cell", PlainCls := "rg-data-cell rg-data-readonly-cell"
Foc(cls) => cls " rg-focused-cell"
; cons: [{ no, prod, h(76·38 - 없으면 76), cls(없으면 높이로), skipRow(그 줄 칸 없음 - 위로 가린 줄) }]
; opt: hi("c1" 1번 계약번호 칸 / "p1b" 1번 계약 둘째 줄 제품군 / "m2b" 모델명 / "a1a" 주소) · total("2") · count(건수 줄) · label · startY · addrX · custHi · below(아래 다른 표)
ConScreen(cons, opt := 0) {
    O(k, d) => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d
    hiAt := O("hi", ""), addrX := O("addrX", 400)
    Cell(t, x, y, w, h, key, cls := "") => CC(t, x, y, w, h, (hiAt == key) ? Foc(cls != "" ? cls : PlainCls) : (cls != "" ? cls : PlainCls))
    a := [HC("구독고객명", 67, 310, 150, 40), CC("김가", 67, 350, 150, 38, O("custHi", false) ? Foc(PlainCls) : PlainCls)]
    if O("label", true)
        a.Push(TX("고객 계약 목록", 68, 610, 70, 18))
    if O("count", true)
        a.Push(TX("1234567890", 139, 611, 70, 16), TX("(", 217, 611, 4), TX("총", 222, 611, 9), TX(" ", 232, 611, 3)
            , TX(O("total", "2"), 235, 611, 7), TX("건", 243, 611, 9), TX(")", 253, 611, 4))
    a.Push(HC("계약번호", 67, 652, 100, 42), HC("제품군", 167, 652, 100, 42), HC("모델명", 267, 652, 100, 42), HC("주소", addrX, 652, 200, 42))
    y := O("startY", 694)
    for i, c in cons {
        h := c.HasOwnProp("h") ? c.h : 76
        a.Push(Cell(c.no, 67, y, 100, h, "c" i, c.HasOwnProp("cls") ? c.cls : (h == 76) ? MCls : DelCls))
        Loop h // 38 {
            ry := y + (A_Index - 1) * 38, sfx := (A_Index == 1) ? "a" : "b"
            if (c.HasOwnProp("skipRow") && c.skipRow == A_Index)
                continue
            a.Push(Cell(c.prod, 167, ry, 100, 38, "p" i sfx), Cell("M-" i, 267, ry, 100, 38, "m" i sfx), Cell("주소" i, addrX, ry, 200, 38, "a" i sfx))
            a.Push(FE("", 50029, 67, ry, 300, 38, false, (h == 38) ? " rg-data-row" : "rg-data-row"))
        }
        y += h
    }
    if O("below", false)                                       ; 계약 목록 아래 다른 표 (같은 x·너비 '계약번호' 열) - 계약으로 세지 않음
        a.Push(HC("계약번호", 67, 1000, 100, 42), CC("25009999", 67, 1042, 100, 38, Foc(PlainCls)))
    return a
}
Two := [{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "공기청정기" }]
PickOf(cons, opt := 0) {
    global NextScan
    NextScan := FS(ConScreen(cons, opt))
    return FlowScan.ScanCsmsContracts(1)
}
k := PickOf(Two, { hi: "c1" })
Check("CK-1 계약번호 칸 하이라이트 -> 계약 목록·1번 계약·열 '계약번호' / 총 2건(10자리 숫자 글 섞임)·보이는 2개", k.ok && k.list && k.hiN == 1 && k.hiIn == 1 && k.hiIdx == 1 && k.hiCol == "계약번호"
    && k.total == 2 && k.shownN == 2 && k.cons.Length == 2 && k.cons[1].no == "25000001" && k.cons[2].prod == "공기청정기" && k.cons[1].valid && !k.cons[1].del, k.hiIdx " " k.hiCol " " k.total)
Check("CK-1b 계약 범위 = 칸 자기 y 범위 (두 줄 76px) / 줄 클래스 남김", k.cons[1].top == 694 && k.cons[1].bot == 770 && k.cons[2].top == 770 && k.cons[1].rowCls == "rg-data-row" && InStr(k.cons[1].cls, "rg-merged-cell"))
k := PickOf(Two, { hi: "p1b" })
Check("CK-2 제품군 칸(1번 계약 둘째 줄) 하이라이트 -> 열 '제품군'·그 칸 글", k.hiIdx == 1 && k.hiCol == "제품군" && k.hiColText == "정수기", k.hiCol)
k := PickOf(Two, { hi: "m2b" })
Check("CK-3 둘째 계약 아래 줄 모델명 칸 -> 2번 계약·열 '기타'", k.hiIdx == 2 && k.hiCol == "기타" && k.hiIn == 1, k.hiIdx " " k.hiCol)
k := PickOf(Two, { hi: "a1a", addrX: -300 })
Check("CK-4 가로 스크롤 쪽 주소 칸(화면 밖 x 음수) -> 1번 계약·'기타'", k.hiIdx == 1 && k.hiCol == "기타", k.hiIdx " " k.hiCol)
k := PickOf(Two, { custHi: true })
Check("CK-5 고객 목록 표에만 하이라이트 -> 계약 목록 안 0 (화면 전체 1개·그 글)", k.list && k.hiIn == 0 && k.hiIdx == 0 && k.hiN == 1 && k.hiText == "김가", k.hiIn " " k.hiN)
k := PickOf(Two)
Check("CK-6 하이라이트 없음 -> 0", k.list && k.hiN == 0 && k.hiIn == 0 && k.hiIdx == 0 && k.hiCol == "")
k := PickOf([{ no: "25000001", prod: "정수기" }], { hi: "c1", total: "1" })
Check("CK-7 계약 1개 -> 보이는 1·총 1", k.shownN == 1 && k.total == 1 && k.hiIdx == 1)
k := PickOf([{ no: "25000001", prod: "정수기", skipRow: 1 }, { no: "25000002", prod: "공기청정기" }], { hi: "p1b", startY: 664 })
Check("CK-8 위 계약이 반쯤 가려짐(첫 줄 칸 없음·계약번호 칸이 머리글 밑으로) -> 범위는 머리글 아래부터·둘째 줄 하이라이트는 1번 계약", k.hiIdx == 1 && k.cons[1].top == 694 && k.cons[1].bot == 740
    && k.cons[1].prod == "정수기" && k.cons[2].top == 740, k.hiIdx " " k.cons[1].top)
k := PickOf([{ no: "25000001", prod: "정수기" }, { no: "25000001", prod: "정수기" }], { hi: "c2" })
Check("CK-9 같은 번호 두 번 -> 보이는 계약은 1개 (칸은 둘)", k.shownN == 1 && k.cons.Length == 2 && k.hiIdx == 2)
k := PickOf([{ no: "2500001", prod: "정수기" }, { no: "25000002", prod: "공기청정기" }], { hi: "m1a" })
Check("CK-10 계약번호 꼴 아님(7자리) -> 범위는 남고 valid 0·badN 1·보이는 1", k.hiIdx == 1 && !k.cons[1].valid && k.badN == 1 && k.shownN == 1, k.badN)
k := PickOf(Two, { hi: "c1", count: false })
Check("CK-11 '(총 N건)' 없음 -> -1", k.total == -1 && k.list)
k := PickOf([{ no: "25000001", prod: "정수기" }], { hi: "c1", total: "12" })
Check("CK-11b 두 자리 건수", k.total == 12)
k := PickOf([{ no: "25000001", prod: "정수기" }, { no: "25000003", prod: "정수기", h: 38 }, { no: "25000002", prod: "공기청정기" }], { hi: "c2", total: "3" })
Check("CK-12 해지·만기 한 줄(38px) 계약 섞임 -> del 1·범위 38px·뒤 계약 범위 이어짐 / 줄 클래스(앞 빈칸 뺌)", k.cons.Length == 3 && k.cons[2].del && !k.cons[1].del && !k.cons[3].del
    && k.cons[2].bot - k.cons[2].top == 38 && k.cons[3].top == 808 && k.hiIdx == 2 && k.shownN == 3 && k.cons[2].rowCls == "rg-data-row", k.cons[2].rowCls)
k := PickOf(Two, { hi: "c1", below: true })
Check("CK-13 계약 목록 아래 다른 표의 '계약번호' 열(같은 x·너비) -> 계약으로 세지 않음·하이라이트 2개(목록 안 1)", k.shownN == 2 && k.cons.Length == 2 && k.hiN == 2 && k.hiIn == 1, k.shownN " " k.hiN)
k := PickOf(Two, { hi: "c1", label: false })
Check("CK-14 '고객 계약 목록' 글이 없음 -> 계약 목록 없음 (하이라이트는 화면 전체 수만)", !k.list && k.hiIn == 0 && k.hiN == 1 && k.total == -1 && k.cons.Length == 0)
; CSMS 다른 화면 (2026-11-04 업무 PC 실측 - 고정 열 없는 표: 머리 y 568, 줄 @606 높이 109·@715 38, 제품군 열 x 1125)
NextScan := FS([HC("계약일", 175, 568, 100, 38), HC("제품군", 1125, 568, 100, 38)
    , CC("12345678", 175, 606, 100, 109), CC("워시타워(세탁기)", 1125, 606, 100, 109, Foc(PlainCls)), CC("복합로봇청소기", 1125, 715, 100, 38)
    , FE("", 50029, 75, 606, 11670, 109, false, "rg-data-row rg-focused-row")])
k := FlowScan.ScanCsmsContracts(1)
Check("CK-15 다른 화면 제품군 칸 하나만 하이라이트 -> 계약 목록 없음·화면 전체 1개·그 글", k.ok && !k.list && k.hiN == 1 && k.hiText == "워시타워(세탁기)" && k.hiIn == 0)
s := JoinL(FlowScan.StopFacts())
Check("CK-16 결정 읽기: 칸 글·계약번호는 글자 수·개수만 / hiCol은 고정 낱말 그대로", FlowScan.kept.name == "ScanCsmsContracts" && FlowScan.kept.res.hiText._len == 9 && !InStr(s, "워시타워")
    && FlowScan.FactsAllow.Has("ScanCsmsContracts") && InStr(s, "hiN 1"), s)
k := PickOf(Two, { hi: "c1" })
s := JoinL(FlowScan.StopFacts())
Check("CK-16b 계약 목록 결정 읽기에 계약번호·제품군 없음 (cons 2개·hiCol '계약번호')", !InStr(s, "25000001") && !InStr(s, "정수기") && InStr(s, "cons 2개") && InStr(s, "hiCol '계약번호'"), s)
NextScan := FS([], -1)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-17 읽기 실패 -> ok 0·모두 없음", !k.ok && !k.list && k.hiN == 0 && k.total == -1 && FlowScan.kept.res.ok == 0)
; 직접 부르기: 계약 목록 안 하이라이트 2개 (다른 계약) -> hiIn 2·hiIdx 0
it2 := []
for el in ConScreen(Two, { hi: "c1" })
    it2.Push({ ct: el.CT, t: el.Name, cls: el.Cls, x: el.rx, y: el.ry, w: el.rw, h: el.rh })
it2.Push({ ct: 50029, t: "M-2", cls: Foc(PlainCls), x: 267, y: 770, w: 100, h: 38 })
k := CsmsContractPick(it2)
Check("CK-18 계약 목록 안 하이라이트 2개 -> hiIn 2·hiIdx 0 (F2가 멈춤)", k.hiIn == 2 && k.hiIdx == 0 && k.hiN == 2, k.hiIn)
; 0.2.0 점검 csms-4: ColOf ①에서 같은 높이·다른 이름 머리글이 비기면 정하지 않음 (가로 스크롤로 고정 열 뒤에 숨은 '계약일' 열이 계약번호 열과 x·너비가 같은 장면 - 짐작)
tieScr := ConScreen(Two, { hi: "c1" })
tieScr.Push(HC("계약일", 67, 652, 100, 42), CC("20251103", 67, 694, 100, 38))
NextScan := FS(tieScr)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-19 계약번호 열에 다른 이름 머리글이 같은 높이로 겹침 -> 그 열 칸을 버림 (계약 0개·하이라이트 목록 밖 -> F2 복사·Shift+F2 거절 쪽)", k.list && k.cons.Length == 0 && k.shownN == 0 && k.hiIn == 0 && k.hiN == 1
    , k.cons.Length " " k.hiIn)
dupScr := ConScreen(Two, { hi: "c1" })
dupScr.Push(HC("계약번호", 67, 652, 100, 42))                  ; 같은 이름 머리글이 두 번 읽힘 -> 비김 아님
NextScan := FS(dupScr)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-19b 같은 이름 머리글 겹침은 그대로 (계약 2개·1번 하이라이트)", k.cons.Length == 2 && k.hiIdx == 1 && k.hiCol == "계약번호", k.cons.Length)
ov3 := CsmsScreen()
ov3.Push(HC("밀린열", 50, 320, 150))                           ; F1 ScanCsmsResult: '구독고객명'과 같은 x·너비·높이, 다른 이름
NextScan := FS(ov3)
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("CK-19c F1 ScanCsmsResult도 같은 규칙 -> 고객 이름 칸을 어느 열에도 안 셈 (결과 있음 못 가림 - 빈 값 쪽)", c.nameCellN == 0 && !c.found && c.name == "", c.nameCellN)
; 0.2.0 점검 gap-3: '고객 계약 목록' 글이 여럿 (위에 화면 제목 등) -> 아래 120px 안에 '계약번호' 머리글이 짝지어지는 글
lblScr := ConScreen(Two, { hi: "c1" })
lblScr.Push(TX("고객 계약 목록", 68, 150, 70, 18))                ; 위쪽 같은 글 (머리글 짝 없음)
NextScan := FS(lblScr)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-20 같은 글이 위에 하나 더 -> 머리글 짝 맞는 글로 계약 목록·총 건수 읽음", k.list && k.total == 2 && k.cons.Length == 2 && k.hiIdx == 1, k.list " " k.total)
lblScr2 := ConScreen(Two, { hi: "c1", label: false })
lblScr2.Push(TX("고객 계약 목록", 68, 150, 70, 18))
NextScan := FS(lblScr2)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-20b 짝 없는 글만 있음 -> 계약 목록 없음 (예전과 같음)", !k.list && k.cons.Length == 0, k.list)
; 0.2.0 재점검 csmsfix-2: 짝지어지는 글이 여럿(위 글도 120px 안 - y560) -> 머리글에 가장 가까운 글(그 줄에 '(총 N건)') / 머리글 x가 글 x ±40px 밖이면 짝 아님
lblScr3 := ConScreen(Two, { hi: "c1" })
lblScr3.Push(TX("고객 계약 목록", 68, 560, 70, 18))
NextScan := FS(lblScr3)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-20c 위 글도 머리글 120px 안 -> 머리글 바로 위 글로 총 건수 2 (예전: 맨 위 글이라 -1)", k.list && k.total == 2 && k.cons.Length == 2, k.total)
lblScr4 := ConScreen(Two, { hi: "c1", label: false })
lblScr4.Push(TX("고객 계약 목록", 300, 610, 70, 18))                ; 머리글(x67)과 x가 233px 떨어짐
NextScan := FS(lblScr4)
k := FlowScan.ScanCsmsContracts(1)
Check("CK-20d 글과 머리글 x가 40px 넘게 떨어짐 -> 짝 아님 (계약 목록 없음)", !k.list && k.cons.Length == 0, k.list)
; 0.2.0 점검 csms-3: KeptToRun - 작업 시작 직전 읽기를 이번 작업 읽기로 (기억·엔진 마지막 화면 읽기 시각을 작업 시작 시각으로)
k := PickOf(Two, { hi: "c1" })
UIAHelper.decTag := "CSMS계약", UIAHelper.decTick := FlowScan.kept.tick
MacroName := "F2 상담입력 1부", MacroStartTick := FlowScan.kept.tick + 50
before := JoinL(FlowScan.StopFacts())
FlowScan.KeptToRun("ScanCsmsContracts", "CSMS계약")
after := JoinL(FlowScan.StopFacts())
Check("CK-21 KeptToRun -> 기억·엔진 시각 = 작업 시작 / 해석 줄 '(이번 작업 전 읽기)'가 사라짐", FlowScan.kept.tick == MacroStartTick && UIAHelper.decTick == MacroStartTick
    && InStr(before, "이번 작업 전 읽기") && !InStr(after, "이번 작업 전 읽기"), after)
t0 := FlowScan.kept.tick, MacroStartTick := t0 + 100
FlowScan.KeptToRun("ScanCsmsResult", "CSMS결과")
Check("CK-21b 다른 이름·이름표면 바꾸지 않음", FlowScan.kept.tick == t0 && UIAHelper.decTick == t0)
MacroName := "", MacroStartTick := 0, UIAHelper.decTag := "", UIAHelper.decTick := 0
FlowScan.kept := 0
; ==========================================================
; 0.2.1 (조정자 2026-11-06 - 업무 PC 10:17 멈춤 대비, 원인은 짐작): 가로 스크롤로 스크롤 열의 둘째 줄 머리글(y673 h21)이 고정 '계약번호' 머리글(x67 w100)과 겹침
;  -> 고정 열 자리에 x·너비가 같은 다른 머리글이 있을 때만(점검 csms-2) 칸·머리글마다 부모를 걸어 올라가 고정('rg-fixed' 클래스 또는 가장 가까운 rg-table·rg-data-row 너비 < 1000)·
;     스크롤(그 너비 1000 이상)을 정하고 같은 쪽 머리글로만 열을 정함 (GridOwnerMark - 점검 csms-1) / 거른 뒤 후보가 없으면 지금 규칙
;  가짜 부모: 고정 칸 -> 줄 300 -> rg-table -> rg-fixed-body / 스크롤 칸 -> 줄 11670 / 스크롤 머리글 -> rg-table 3310 (실측 2026-11-04 Ctrl+F9)
;   / 고정 머리글 -> 이름 없는 300x21 -> rg-table 300 -> rg-header 303 (업무 PC 실측 2026-11-06 11:31 F10 '계약번호' 머리글)
GrParN := 0
GrPar(cls, el) {   ; 부모 읽기 수를 셈
    global GrParN
    GrParN++
    return (IsObject(el) && el.HasOwnProp("par")) ? el.par : 0
}
; ==========================================================
origParent := UIAHelper.GetOwnPropDesc("Parent")
UIAHelper.DefineProp("Parent", { Call: GrPar })
gFixBody := FE("", 50026, 60, 640, 303, 279, false, "rg-fixed-body")
gFixTbl := FE("", 50026, 67, 694, 300, 152, false, "rg-table"), gFixTbl.par := gFixBody
gFixRow := FE("", 50029, 67, 694, 300, 38, false, "rg-data-row"), gFixRow.par := gFixTbl
gFixHdrBox := FE("", 50026, 64, 652, 303, 42, false, "rg-header")
gFixHdrTbl := FE("grid table", 50036, 67, 652, 300, 42, false, "rg-table"), gFixHdrTbl.par := gFixHdrBox
gFixHdrRow := FE("", 50029, 67, 652, 300, 21, false, ""), gFixHdrRow.par := gFixHdrTbl
gScrRow := FE("", 50029, -2000, 694, 11670, 38, false, "rg-data-row")
gScrHdr := FE("grid table", 50036, -1409, 652, 3310, 42, false, "rg-table")
OverlapScreen() {   ; 계약 2개(하이라이트 1번 계약번호 칸) + 겹친 스크롤 머리글 '계약일'(x67 w100 y673 h21) + 그 열 칸(8자리 날짜꼴)
    a := ConScreen(Two, { hi: "c1" })
    for el in a
        if (el.CT == 50029 && el.rx >= 60 && el.rx < 370) {
            if InStr(el.Cls, "rg-header-cell")
                el.par := gFixHdrRow
            else if InStr(el.Cls, "rg-data-cell")
                el.par := gFixRow
        }
    sh := HC("계약일", 67, 673, 100, 21), sh.par := gScrHdr
    d1 := CC("20251103", 67, 694, 100, 38), d1.par := gScrRow
    d2 := CC("20251104", 67, 770, 100, 38), d2.par := gScrRow
    a.Push(sh, d1, d2)
    return a
}
NextScan := FS(OverlapScreen())
k := FlowScan.ScanCsmsContracts(1)
Check("GR-1 겹친 스크롤 머리글 -> 고정 계약번호 칸이 계약으로 잡힘 (2개·1번 하이라이트) · 겹친 스크롤 칸(8자리 날짜꼴)은 계약에 안 들어감", k.list && k.cons.Length == 2 && k.shownN == 2
    && k.hiIdx == 1 && k.hiCol == "계약번호" && k.cons[1].no == "25000001" && k.cons[2].no == "25000002", k.cons.Length " " k.hiCol)
Check("GR-2 결정 읽기 개수: 겹친 스크롤 머리글 1 · 스크롤 3(머리글 1·칸 2) · 고정 15(계약 칸 10·고객 목록 칸 1·고정 머리글 4 - rg-table 300) · 판정 못 함 0", k.gridOvHdr == 1 && k.gridScr == 3 && k.gridFix == 15 && k.gridUnk == 0
    && FlowScan.kept.res.gridOvHdr == 1, k.gridOvHdr "/" k.gridScr "/" k.gridFix "/" k.gridUnk)
UIAHelper.DefineProp("Parent", { Call: (cls, el) => 0 })
NextScan := FS(OverlapScreen())
k := FlowScan.ScanCsmsContracts(1)
Check("GR-3 (대조) 부모를 못 읽으면 지금 규칙 -> 더 아래(스크롤) 머리글로 가 계약 0개 (10:17 멈춤과 같은 모양 - 짐작 확인)", k.cons.Length == 0 && k.hiCol == "기타" && k.gridUnk > 0, k.cons.Length " " k.hiCol)
UIAHelper.DefineProp("Parent", { Call: GrPar })
NextScan := FS(ConScreen(Two, { hi: "c1" }))
k := FlowScan.ScanCsmsContracts(1)
Check("GR-4 평소(스크롤 머리글 없음) -> 부모를 읽지 않음(판정 수 0) · 결과 그대로", k.cons.Length == 2 && k.gridOvHdr == 0 && k.gridFix == 0 && k.gridScr == 0 && k.gridUnk == 0)
; 점검 csms-2: 실측 7.3.0 가로 스크롤 모양 - 스크롤 둘째 줄 머리글 x81·181·281 y673 h21 (고정 67·167·267 y652 h42와 14px 어긋남) + 그 열 칸 -> 겹침 아님
MeasuredScrScreen() {
    a := OverlapScreen()
    b := []
    for el in a                                                 ; OverlapScreen의 x67 겹침 머리글·칸은 빼고 실측 모양으로
        if !(el.rx == 67 && (el.ry == 673 || ((el.ry == 694 || el.ry == 770) && RegExMatch(el.Name, "^2025110"))))
            b.Push(el)
    for i, nm in ["계약일", "해지일", "상태"] {
        hx := 81 + (i - 1) * 100
        sh := HC(nm, hx, 673, 100, 21), sh.par := gScrHdr
        d1 := CC("2025110" i, hx, 694, 100, 38), d1.par := gScrRow
        d2 := CC("2025111" i, hx, 770, 100, 38), d2.par := gScrRow
        b.Push(sh, d1, d2)
    }
    return b
}
GrParN := 0
NextScan := FS(MeasuredScrScreen())
k := FlowScan.ScanCsmsContracts(1)
Check("GR-6 실측 가로 스크롤 모양(14px 어긋남) -> 겹침 아님: 부모 읽기 0 · 판정 수 0 · 계약 2개 맞게 (①이 고정 머리글을 고름)", GrParN == 0 && k.gridOvHdr == 0 && k.gridFix + k.gridScr + k.gridUnk == 0
    && k.cons.Length == 2 && k.hiIdx == 1 && k.hiCol == "계약번호" && k.cons[1].no == "25000001", GrParN " " k.cons.Length " " k.hiCol)
; 점검 csms-1: 고정 머리글 표(rg-table 300) 위에 'rg-fixed'가 아닌 표 전체 너비 칸(rg-header 1500 - 짐작 모양)이 있어도 가장 가까운 rg-table로 고정
gHdrWide := FE("", 50026, -2000, 640, 1500, 60, false, "rg-header")
gFixHdrTbl.par := gHdrWide
NextScan := FS(OverlapScreen())
k := FlowScan.ScanCsmsContracts(1)
Check("GR-7 고정 머리글 표 위에 넓은 칸(1500)이 있어도 고정 머리글은 고정 (가장 가까운 rg-table 300) -> 계약 2개", k.cons.Length == 2 && k.hiCol == "계약번호" && k.gridOvHdr == 1 && k.gridUnk == 0, k.cons.Length " " k.hiCol)
gFixHdrTbl.par := gFixHdrBox
; 점검 csms-1: 거른 뒤 후보가 없으면 거르지 않은 지금 규칙 - 고정 머리글 표를 넓게(3000 - 스크롤로 잘못 정해짐) + 겹침은 '제품군' 열(x167)에만
gFixHdrTbl.rw := 3000
WideHdrScreen() {
    a := ConScreen(Two, { hi: "c1" })
    for el in a
        if (el.CT == 50029 && el.rx >= 60 && el.rx < 370) {
            if InStr(el.Cls, "rg-header-cell")
                el.par := gFixHdrRow
            else if InStr(el.Cls, "rg-data-cell")
                el.par := gFixRow
        }
    sh := HC("계약일", 167, 673, 100, 21), sh.par := gScrHdr
    a.Push(sh)
    return a
}
CustHdrOf(a) {   ; 고객 목록 '구독고객명' 머리글
    for el in a
        if (el.Name == "구독고객명")
            return el
    return 0
}
NextScan := FS(WideHdrScreen())
k := FlowScan.ScanCsmsContracts(1)
Check("GR-8 고정 칸의 고정 머리글이 모두 스크롤로 잘못 정해져 거르면 후보 0 -> 거르지 않고 다시 골라 계약번호 열 (계약 2개)", k.cons.Length == 2 && k.hiCol == "계약번호" && k.gridScr > 0, k.cons.Length " " k.hiCol " " k.gridScr)
; 점검 fix-2: '구독고객명'(위 고객 목록 - 같은 x)이 넓은 부모를 받지 않으면 첫 바퀴에 ②로 남음 -> ① 후보(계약번호)를 걸렀고 ①이 비었으니 둘째 바퀴로
wh := WideHdrScreen(), CustHdrOf(wh).DeleteProp("par")            ; 부모 없음 (판정 못 함 - 거르지 않음)
NextScan := FS(wh)
k := FlowScan.ScanCsmsContracts(1)
Check("GR-8b 구독고객명 부모 없음 -> 첫 바퀴 ②가 구독고객명이어도 둘째 바퀴로 계약번호 열 (계약 2개)", k.cons.Length == 2 && k.hiCol == "계약번호", k.cons.Length " " k.hiCol)
gCustTbl := FE("grid table", 50036, 67, 310, 600, 40, false, "rg-table")
wh := WideHdrScreen(), CustHdrOf(wh).par := gCustTbl               ; 자기 표 600 (고정으로 정해짐 - 거르지 않음)
NextScan := FS(wh)
k := FlowScan.ScanCsmsContracts(1)
Check("GR-8c 구독고객명 자기 표 600(고정) -> 둘째 바퀴로 계약번호 열 (계약 2개)", k.cons.Length == 2 && k.hiCol == "계약번호", k.cons.Length " " k.hiCol)
gFixHdrTbl.rw := 300
; 점검 fix-1: 짝은 같은 머리글 줄(세로 겹침)만 - 위 고객 목록 '구독고객명'과 아래 계약 목록 머리글이 x·너비가 같아도 평소 화면은 부모를 읽지 않음
GrParN := 0
NextScan := FS(CsmsScreen())
sg := 0
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("GR-9 F1 평소 화면(CsmsScreen 그대로 - 구독고객명·계약번호 x50 w150) -> 부모 읽기 0 · 판정 수 0", c.found && GrParN == 0 && c.gridOvHdr + c.gridFix + c.gridScr + c.gridUnk == 0, GrParN " / " c.gridUnk)
cs := ConScreen(Two, { hi: "c1" }), CustHdrOf(cs).rw := 100
GrParN := 0
NextScan := FS(cs)
k := FlowScan.ScanCsmsContracts(1)
Check("GR-9b 계약 목록 평소 화면 + 구독고객명 x67 w100(계약번호와 같음·스크롤 안 함) -> 부모 읽기 0 · 판정 수 0 · 계약 2개", GrParN == 0 && k.gridOvHdr + k.gridFix + k.gridScr + k.gridUnk == 0 && k.cons.Length == 2, GrParN " / " k.gridUnk)
ms := MeasuredScrScreen(), CustHdrOf(ms).rw := 100
GrParN := 0
NextScan := FS(ms)
k := FlowScan.ScanCsmsContracts(1)
Check("GR-9c 실측 가로 스크롤 모양 + 구독고객명 x67 w100 -> 부모 읽기 0 · 판정 수 0 · 계약 2개", GrParN == 0 && k.gridOvHdr + k.gridFix + k.gridScr + k.gridUnk == 0 && k.cons.Length == 2 && k.hiCol == "계약번호", GrParN " / " k.gridUnk)
; F1 ScanCsmsResult도 같은 규칙 (CsmsScreen: 고정 줄 = 고객 목록 줄 310 - 계약 목록 '계약번호' 머리글 x50 w150 y640 h42에 스크롤 머리글이 겹침)
f1Scr := CsmsScreen()
for el in f1Scr
    if (el.CT == 50029 && InStr(el.Cls, "rg-data-cell") && el.rx == 50 && el.ry >= 700)
        el.par := gFixRow                                       ; 계약번호 칸 = 고정
f1Sh := HC("계약일", 50, 662, 150, 20), f1Sh.par := gScrHdr
f1D := DC("20251103", 50, 700, 150, 20), f1D.par := gScrRow
f1Scr.Push(f1Sh, f1D)
NextScan := FS(f1Scr)
sg := 0
c := FlowScan.ScanCsmsResult(1, "01011112222", "계약자", &sg)
Check("GR-5 F1 결과 읽기: 겹친 스크롤 머리글이 있어도 계약번호 칸은 고정 머리글로 (서명 계약번호 그대로·주소 그대로)", c.found && IsObject(sg) && sg.con == "25000001`n25000002`n" && c.addr == "서울 A동"
    && c.gridOvHdr == 1 && c.gridScr == 2 && FlowScan.kept.res.gridOvHdr == 1   ; 점검 csms-3: F1도 결정 읽기에 개수
    , IsObject(sg) ? sg.con : "서명 없음")
UIAHelper.DefineProp("Parent", origParent)
; (0.6.0 사용자 선택 H2-3 - 2026-11-07: F2 서랍 탭 전환 실패 진단 DrawerEditCounts·DlgEdits·DrawerTabFailDiag를 빼며 그 시험 DG-1~DG-6b도 뺌 - 원문은 git 0.5.0)

; ---------- NR) 0.12.0 읽는 범위 좁히기 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 w-1 B·w-3 A·c-1-1·c-1-2·c-6-1) ----------
;  - 조건은 가짜 글자로 만들어 어느 조건·캐시 종류를 넘기는지 봄 (실제 조건 만들기·자가 확인은 t3_real NH 절) / 판정은 실제 FlowScan 블록
global NrCond := "", NrKind := "", NrQ := [], NrFill := "", NrScanN := 0   ; NrScanN: 0.13.0 읽은 수 (견주기를 뺀 뒤 틱마다 한 번인지)
NrScan(cls, hwnd, cond, tag := "", kind := "base", fill := 0) {
    global NrCond, NrKind, NrQ, NextScan, NrFill, NrScanN
    NrFill := fill, NrScanN += 1
    NrCond := cond, NrKind := kind
    return NrQ.Length ? NrQ.RemoveAt(1) : NextScan
}
NrJoin(a) {
    s := ""
    for x in a
        s .= ((A_Index > 1) ? "," : "") x
    return s
}
NrEq(name, got, want) => Check(name, String(got) == String(want), "[" got "] (기대 [" want "])")
NrLog(sub) {
    global LogLines
    n := 0
    for s in LogLines
        if InStr(s, sub)
            n += 1
    return n
}
UIAHelper.DefineProp("Scan", { Call: NrScan })
UIAHelper.DefineProp("CondCT", { Call: (cls, types*) => "ct(" NrJoin(types) ")" })
UIAHelper.DefineProp("CondNameNotEmpty", { Call: (cls) => "named" })
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => "has(" NrJoin(words) ")" })
UIAHelper.DefineProp("CondAnd", { Call: (cls, a, b) => (a && b) ? "and(" a "," b ")" : 0 })
UIAHelper.DefineProp("CondOr", { Call: (cls, cs*) => "or(" NrJoin(cs) ")" })
NextScan := FS(CsmsScreen())
FlowScan.ScanCsmsResult(1, "01011112222", "계약자")
Check("NR-1 CSMS 결과 읽기: 표 칸 전부 OR (묶음 AND 이름에 휴대폰번호·전화번호·주소) · 캐시 noOff(화면밖 뺌)", NrCond == "or(ct(50029),and(ct(50026),has(휴대폰번호,전화번호,주소)))" && NrKind == "noOff", NrCond "|" NrKind)
NrEq("NR-1b 점검 nr-1: 찬 화면 판정은 지금 조건(다섯째 인자)", NrFill, "ct(50029,50026)")
FlowScan.ScanCsmsContracts(1)
Check("NR-2 CSMS 계약 목록: 조건 그대로 · 캐시 noOff", NrCond == "ct(50029,50020)" && NrKind == "noOff", NrCond "|" NrKind)
NextScan := FS([])
FlowScan.ScanCsmsPhoneSearch(1)
Check("NR-3 CSMS 번호 검색 줄: (입력칸 AND '입력하세요.') OR (단추 AND '조회') OR (탭 AND '고객 통합 관리') OR 콤보 전부 · 캐시 base"
    , NrCond == "or(and(ct(50004),has(입력하세요.)),and(ct(50000),has(조회)),and(ct(50019),has(고객 통합 관리)),ct(50003))" && NrKind == "base", NrCond)
NrEq("NR-3b 점검 nr-1: 찬 화면 판정은 지금 조건", NrFill, "ct(50004,50000,50019,50003)")
FlowScan.softCell := 0, FlowScan.IsSoftphoneInCall(1)
Check("NR-4 통화확인(0.13.0 상태 칸 찾기): 이름에 업무예약·대기·통화중·후처리·발신중 (아래 SC)", NrCond == "has(업무예약,대기,통화중,후처리,발신중)", NrCond)
NrEq("NR-4b 점검 nr-1: 찬 화면 판정은 이름 있는 요소", NrFill, "named")
FlowScan.ScanIncomingPhone(1)
Check("NR-5 재확인번호: 이름에 인입번호", NrCond == "has(인입번호)", NrCond)
NrEq("NR-5b 점검 nr-1: 찬 화면 판정은 이름 있는 요소 (ExtractCustomerInfo 조건)", NrFill, "named")
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })
FlowScan.ScanCsmsResult(1, "01011112222", "계약자"), nr6a := NrCond, nr6f := NrFill
FlowScan.ScanCsmsPhoneSearch(1), nr6b := NrCond
FlowScan.softCell := 0, FlowScan.IsSoftphoneInCall(1), nr6c := NrCond
NrEq("NR-6 이름 일부 일치를 못 씀 -> 지금 조건 그대로 (c33 예외 - 찬 화면 판정 조건 없음) · 재확인번호는 0 (호출부가 전체 읽기)", nr6a "|" nr6f "|" nr6b "|" nr6c "|" FlowScan.ScanIncomingPhone(1)
    , "ct(50029,50026)|0|ct(50004,50000,50019,50003)|named|0")
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => "has(" NrJoin(words) ")" })
; ---------- SC) 0.13.0 소프트폰 상태 칸 하나 (사용자 2026-11-11 "요기가 통화중, 후처리, 대기 중 하나일거야" · "'발신중' 일때도 있어" · '발신중 = 바로 통화로 봄') ----------
;  - 찾기(SoftCellFind)는 가짜 화면 읽기(NrScan) / 기억한 칸의 이름 읽기(SoftCellName - 실제는 get_CurrentName)는 가짜 FE의 Name (CellGone이면 실패 = 요소가 사라짐)
global CellGone := false
FakeCellName(cls, el, &txt) {
    global CellGone
    txt := ""
    if (CellGone || !IsObject(el) || !el.HasOwnProp("Name"))
        return false
    txt := el.Name
    return true
}
OrigCellName := FlowScan.GetOwnPropDesc("SoftCellName")
FlowScan.DefineProp("SoftCellName", { Call: FakeCellName })
ScReset() {
    global NrScanN, LogLines, NrQ, CellGone
    FlowScan.softCell := 0, FlowScan.softCellWin := 0, FlowScan.softFindWhy := "", FlowScan.softLostN := 0
    NrScanN := 0, LogLines := [], NrQ := [], CellGone := false
}
ScTick(h := 1) {   ; 한 틱 -> '판정|상태 글자|칸 글'
    st := "", cl := ""
    r := FlowScan.IsSoftphoneInCall(h, &st, &cl)
    return r "|" st "|" cl
}
; 판정 (순수)
Sjd(t) => (r := FlowScan.SoftStatusJudge(t, &s)) "" s
NrEq("SC-1 판정: 통화중·발신중 = 1 / 대기·후처리 = 0 + 상태 글자 / 그 밖·빈 글 = 0", Sjd("통화중") "|" Sjd("발신중") "|" Sjd("대기") "|" Sjd("후처리") "|" Sjd("교육") "|" Sjd(""), "1|1|0대기|0후처리|0|0")
IsMacroRunning := false
ScReset()
cell := FE("통화중", 50020)
NextScan := FS([FE("업무예약", 50002), FE("콜대기", 50000), FE("상담사 김", 50020), cell])
a := ScTick()
NrEq("SC-2 찾기: 표지(업무예약·콜대기) + 상태 글자 하나 -> 기억 · 통화중 1 · 좁힌 조건(업무예약·대기·통화중·후처리·발신중 - 찬 화면 판정은 이름 있는 요소) · 로그 '찾음'"
    , a "|" NrCond "|" NrFill "|" IsObject(FlowScan.softCell) "|" NrLog("SOFT 소프트폰 상태 칸 찾음 ('통화중')"), "1||통화중|has(업무예약,대기,통화중,후처리,발신중)|named|1|1")
cell.Name := "후처리", b := ScTick()
cell.Name := " 대기" Chr(0xA0), c := ScTick()
cell.Name := "발신중", d := ScTick()
cell.Name := "교육", e := ScTick()
NrEq("SC-3 기억한 뒤 틱마다 이름만 읽음 (화면 읽기 1번뿐): 후처리 / 대기(NBSP·빈칸 다듬음) / 발신중 1 / 그 밖 '교육' 0 (같은 칸)"
    , NrScanN "|" b "|" c "|" d "|" e, "1|0|후처리|후처리|0|대기|대기|1||발신중|0||교육")
CellGone := true
cell2 := FE("후처리", 50020)
NextScan := FS([FE("콜대기", 50000), cell2])
f := ScTick(), CellGone := false
NrEq("SC-4 기억한 칸을 못 읽음(사라짐) -> 다시 찾음 (화면 읽기 1번 더) + 로그 · 새 칸 기억", f "|" NrScanN "|" NrLog("SOFT 소프트폰 상태 칸을 못 읽음 -> 다시 찾음") "|" (FlowScan.softCell == cell2), "0|후처리|후처리|2|1|1")
cell2.Name := "", g1 := ScTick()
NrEq("SC-4b 읽힌 이름이 빈 글 -> 다시 찾음 (사라진 요소일 수 있음 - 짐작)", NrScanN, 3)
ScReset()
cellL := FE("통화중", 50020)
NextScan := FS([FE("콜대기", 50000), cellL])
ScTick()
Loop 21 {
    CellGone := true
    ScTick()
    CellGone := false
}
NrEq("SC-4c 칸을 21번 잃음 -> '못 읽음 -> 다시 찾음' 줄은 20줄까지 · 다시 찾은 '찾음' 줄도 21번째에는 안 남음 (점검 T6 - 로그가 쌓이지 않게)"
    , NrLog("SOFT 소프트폰 상태 칸을 못 읽음 -> 다시 찾음") "|" NrLog("SOFT 소프트폰 상태 칸 찾음") "|" FlowScan.softLostN "|" (FlowScan.softCell == cellL), "20|21|21|1")
ScReset()
NextScan := FS([FE("통화중", 50020), FE("상담 메뉴", 50000)])
s1 := ScTick()
NextScan := FS([FE("발신중", 50020)])
FlowScan.softCell := 0, FlowScan.softCellWin := 0
s2 := ScTick()
NrEq("SC-4d 표지가 없어도 '통화중'·'발신중' 칸은 받음 (점검 S1 - 통화 중에 켜거나 칸을 다시 찾을 때) · 기억함", s1 "|" s2 "|" IsObject(FlowScan.softCell), "1||통화중|1||발신중|1")
ScReset()
NextScan := FS([FE("콜대기", 50000), FE("대기", 50020), FE("후처리", 50020)])
h1 := ScTick(), h2 := ScTick()
NrEq("SC-5 상태 글자가 둘 이상 -> 기억하지 않고 판정 안 함(-1) · 로그 한 번 (다음 틱도 다시 찾음 - 같은 까닭은 로그 안 함)"
    , h1 "|" h2 "|" IsObject(FlowScan.softCell) "|" NrLog("SOFT 소프트폰 상태 칸 상태 글자 2개 - 판정 안 함") "|" NrScanN, "-1||" "|-1||" "|0|1|2")
ScReset()
NextScan := FS([FE("후처리", 50020), FE("상담 메뉴", 50000)])
NrEq("SC-6 소프트폰 표지 없음(다른 탭이 앞) -> 0 · 기억 안 함 · 로그", ScTick() "|" IsObject(FlowScan.softCell) "|" NrLog("SOFT 소프트폰 상태 칸 소프트폰 표지 없음 - 다른 탭이 앞일 수 있음"), "0|||0|1")
ScReset()
NextScan := FS([FE("콜대기", 50000), FE("대기", 50020, 0, 0, 10, 10, true), FE("대기중 고객 3", 50020), FE("통화중", 50000)])
NrEq("SC-7 화면 밖 글자·다른 글(대기중 고객 3)·글자 요소가 아닌 '통화중'(단추)은 상태 칸이 아님 -> 0 · '상태 글자 없음'", ScTick() "|" NrLog("SOFT 소프트폰 상태 칸 상태 글자 없음"), "0|||1")
NextScan := FS([], -1)
NrEq("SC-8 읽기 실패 -> -1 (판정 불가 - 로그 없음) / 정상 0개 -> 0", ScTick() "|" (NextScan := FS([], 0), ScTick()), "-1|||0||")
ScReset()
cell3 := FE("통화중", 50020)
NextScan := FS([FE("콜대기", 50000), cell3])
ScTick(1), ScTick(1)
NextScan := FS([FE("콜대기", 50000), FE("대기", 50020)])
NrEq("SC-9 소프트폰 창이 바뀜 -> 다시 찾음", ScTick(2) "|" NrScanN "|" FlowScan.softCellWin, "0|대기|대기|2|2")
ScReset()
FlowScan.DefineProp("SoftCellName", OrigCellName)
; 0.13.0 (사용자 2026-11-10 '추천대로'·2026-11-11 '실측은 여기까지만 하고 진행'): 견주기·되돌리기(SoftNarrowCompare·PhoneNarrowCompare)를 뺌 -> 작업 밖에서도 틱마다 한 번만 읽음
;  (예전 NR-7~NR-11·NR-13~NR-17 견주기·통화확인 판정 루프 시험은 뺌 - 통화확인은 위 SC 상태 칸 시험 / 원문은 백업 배포\백업\원본_v0.12.0_20261111)
IsMacroRunning := false, LogLines := [], NrScanN := 0
NrScanN := 0
NextScan := FS([FE("인입번호 : 010-3333-4444", 50007)])
Loop 12
    p := FlowScan.ScanIncomingPhone(1)
NrEq("NR-10 0.13.0 재확인번호도 작업 밖 12틱 -> 읽기 12번 (전체 읽기 ExtractCustomerInfo를 함께 하지 않음 - 결과에 full 칸 없음) · 로그 없음"
    , NrScanN "|" NrCond "|" p.phone "|" p.HasOwnProp("full") "|" NrLog("좁힌 읽기"), "12|has(인입번호)|01033334444|0|0")
; ---------- EC) 0.13.0 F1 고객정보 읽기 (사용자 2026-11-11 '좁혀 보기' · "F1에서 이름을 추출할 때 아래 위치에서 추출해야 돼" - 연락처 카드 '고객명' 칸만) ----------
IsMacroRunning := true
NextScan := FS([])
FlowScan.ExtractCustomerInfo(1)
NrEq("EC-1 F1정보: 이름에 인입번호·ARS·고객명이 든 요소만 · 찬 화면 판정은 이름 있는 요소 (점검 nr-1)", NrCond "|" NrFill, "has(인입번호,ARS,고객명)|named")
FlowScan.ScanContactCardPhone(1)
NrEq("EC-2 연락처카드(Shift+F1 카드 모드): 지금 종류 AND 이름에 전화번호1·전화하려면 클릭 · 찬 화면 판정은 지금 종류", NrCond "|" NrFill, "and(ct(50005,50020,50026,50025),has(전화번호1,전화하려면 클릭))|ct(50005,50020,50026,50025)")
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })
FlowScan.ExtractCustomerInfo(1), ec3a := NrCond "|" NrFill
FlowScan.ScanContactCardPhone(1), ec3b := NrCond "|" NrFill
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => "has(" NrJoin(words) ")" })
NrEq("EC-3 이름 일부 일치를 못 씀 -> 지금 조건 그대로 (c33 예외 - 찬 화면 판정 조건 없음)", ec3a "#" ec3b, "named|0#ct(50005,50020,50026,50025)|0")
; 짝 고르기 (순수 - 실측 꼴: 제목 49,481 / 값 49,498 · 옆 칸 308 · 아래 줄 +43)
pk1 := ContactCardNamePick({ x: 49, y: 481, h: 17 }, [{ x: 49, y: 498, name: "홍길동" }, { x: 308, y: 498, name: "옆 칸" }, { x: 49, y: 524, name: "아래 줄" }])
pk2 := ContactCardNamePick({ x: 49, y: 481 }, [{ x: 308, y: 498, name: "옆 칸" }])
pk3 := ContactCardNamePick({ x: 49, y: 481 }, [{ x: 49, y: 498, name: "홍길동" }, { x: 49, y: 498, name: "김철수" }])
pk4 := ContactCardNamePick({ x: 49, y: 481 }, [{ x: 49, y: 498, name: "홍길동" }, { x: 49, y: 498, name: "홍길동" }])
NrEq("EC-P 짝: 제목 아래 10~30px·x 10px 안만 (옆 칸·아래 줄 아님) / 값 없음 / 같은 거리 다른 글 둘 = 애매 / 같은 글 둘은 그 글"
    , pk1.name "|" pk1.why "|" pk1.pairN "#" pk2.name "|" pk2.why "#" pk3.name "|" pk3.why "#" pk4.name "|" pk4.why
    , "홍길동||1#|'고객명' 짝 값 없음#|'고객명' 짝이 여럿이라 애매#홍길동|")
; 3차 점검 F4: 제목 높이 비율 (0.5h~2h 아래 · x 차 h 안) - 150%(h 26 · 아래 26px)·200%(h 34 · 아래 34px)도 / 다음 줄(2.5h)·옆 칸은 아님 / h가 없으면 17(100% 실측)
p150 := ContactCardNamePick({ x: 74, y: 722, h: 26 }, [{ x: 74, y: 748, name: "홍길동" }, { x: 74, y: 787, name: "다음 줄" }, { x: 462, y: 748, name: "옆 칸" }])
p200 := ContactCardNamePick({ x: 98, y: 962, h: 34 }, [{ x: 99, y: 996, name: "홍길동" }, { x: 98, y: 1048, name: "다음 줄" }, { x: 616, y: 996, name: "옆 칸" }])
pNoH := ContactCardNamePick({ x: 49, y: 481 }, [{ x: 49, y: 498, name: "홍길동" }])
pOld := (996 - 962 > 30)   ; (예전 고정 10~30px이면 200%에서 못 찾았음)
NrEq("EC-P2 150%·200% 화면 배율도 제목 바로 아래 값 (다음 줄·옆 칸 아님) · h 없으면 17 · (대조) 200%는 예전 30px 한도 밖", p150.name "|" p150.pairN "#" p200.name "|" p200.pairN "#" pNoH.name "#" pOld, "홍길동|1#홍길동|1#홍길동#1")
; 연락처 카드 '고객명' 칸 읽기 (CardNameOf - 부모 읽기·칸 안 읽기는 가짜: FE.par·FE.kids)
OrigParent := UIAHelper.GetOwnPropDesc("Parent"), OrigCardTexts := FlowScan.GetOwnPropDesc("CardTexts")
UIAHelper.DefineProp("Parent", { Call: (cls, el) => (IsObject(el) && el.HasOwnProp("par")) ? el.par : 0 })
FlowScan.DefineProp("CardTexts", { Call: (cls, p) => p.HasOwnProp("kids") ? FS(p.kids) : 0 })
CardT(valName := "홍길동", opt := "") {   ; 실측 꼴 카드 칸 -> 제목 요소 (opt: notCard 카드가 아님 / two 같은 자리 값 둘 / deep 감싸는 칸 하나 더 / noKids 칸 안을 못 읽음)
    t := FE("고객명", 50020, 49, 481, 34, 17)
    p := FE("", 50026, 49, 478, 244, 43, false, "slds-form-element slds-form-element_readonly")
    g := FE("", 50026, 40, 300, 536, 394, false, (opt == "notCard") ? "slds-card other" : "slds-card cSC_ContactCard")
    t.par := p
    if (opt == "deep") {
        w := FE("", 50026, 40, 300, 536, 394, false, "slds-grid")
        p.par := w, w.par := g
    } else
        p.par := g
    if (opt != "noKids") {
        kids := [t]
        if (valName != "")
            kids.Push(FE(valName, 50020, 49, 498, 40, 20))
        if (opt == "two")
            kids.Push(FE("김철수", 50020, 49, 498, 40, 20))
        p.kids := kids
    }
    return t
}
EcName(els*) {   ; 인입번호·ARS 구분 + els -> '이름|출처|까닭'
    global NextScan
    a := [FE("인입번호 : 010-1234-5678", 50007), FE("ARS 구분 : 렌탈", 50007)]
    for e in els
        a.Push(e)
    NextScan := FS(a)
    r := FlowScan.ExtractCustomerInfo(1)
    return r.name "|" r.nameSrc "|" r.nameWhy
}
NrEq("EC-4 카드 '고객명' 칸 -> 제목 바로 아래 값 · 출처 '연락처 카드' (감싸는 칸이 하나 더 있어도)", EcName(CardT()) "#" EcName(CardT("홍길동", "deep")), "홍길동|연락처 카드|#홍길동|연락처 카드|")
NrEq("EC-5 제목 없음 -> 빈칸 (인사말 '김지원 고객님'·선택된 탭 '콜센터-김춘우'·제목 '콜센터 | 박 |'은 더 읽지 않음 - 사용자 '연락처 카드만')"
    , EcName(FE("김지원 고객님", 50020), FE("콜센터-김춘우", 50019), FE("콜센터 | 박 |", 50007)), "||'고객명' 칸 제목 없음")
; 3차 점검 F1: 카드 밖 같은 글(표 머리글 등 - 부모가 연락처 카드 칸이 아님)은 세지 않음 -> 카드 안 제목 하나면 그 값
hdr := FE("고객명", 50020, 300, 100, 40, 17), hdr.par := FE("", 50026, 290, 90, 120, 30, false, "slds-th__action")
hdr2 := FE("고객명", 50020, 300, 140, 40, 17)   ; (부모를 못 읽는 제목)
NextScan := FS([FE("인입번호 : 010-1234-5678", 50007), hdr, CardT(), hdr2])
r6 := FlowScan.ExtractCustomerInfo(1)
NrEq("EC-6a 카드 밖 '고객명'(표 머리글·부모 못 읽음)은 세지 않음 -> 카드 안 제목 하나의 값 · 제목 3개 · 값 1개", r6.name "|" r6.nameSrc "|" r6.titleN "|" r6.valN, "홍길동|연락처 카드|3|1")
NextScan := FS([FE("인입번호 : 010-1234-5678", 50007), hdr])
r6b := FlowScan.ExtractCustomerInfo(1)
NrEq("EC-6b 카드 밖 제목뿐 -> 빈칸 · 까닭 '카드가 아님' · 제목 1개 · 값 0개", r6b.name "|" r6b.nameWhy "|" r6b.titleN "|" r6b.valN, "|'고객명' 칸이 연락처 카드가 아님|1|0")
NrEq("EC-6 제목 둘 -> 빈칸 / 화면 밖·글자 요소가 아닌 '고객명'은 제목이 아님", EcName(CardT(), CardT()) "#" EcName(FE("고객명", 50020, 49, 481, 34, 17, true), FE("고객명", 50000)), "||'고객명' 칸 제목이 여럿#||'고객명' 칸 제목 없음")
NrEq("EC-7 값 없음 / 같은 자리 값 둘(애매) / 카드가 아님 / 칸 안을 못 읽음 -> 빈칸"
    , EcName(CardT("")) "#" EcName(CardT("홍길동", "two")) "#" EcName(CardT("홍길동", "notCard")) "#" EcName(CardT("홍길동", "noKids"))
    , "||'고객명' 짝 값 없음#||'고객명' 짝이 여럿이라 애매#||'고객명' 칸이 연락처 카드가 아님#||'고객명' 칸을 읽지 못함")
; 3차 점검 F5: wantName - 0 안 읽음 / 2 인입번호를 찾았을 때만 / G2: 맞는 요소 0개여도 읽기가 됐으면 ok
NextScan := FS([FE("인입번호 : 010-1234-5678", 50007), CardT()])
w0 := FlowScan.ExtractCustomerInfo(1, 0), w2 := FlowScan.ExtractCustomerInfo(1, 2)
NextScan := FS([FE("ARS 구분 : 렌탈", 50007), CardT()])
w2n := FlowScan.ExtractCustomerInfo(1, 2)
NrEq("EC-10 wantName 0 -> 이름 안 읽음 (번호는 읽음) / 2 + 번호 있음 -> 읽음 / 2 + 번호 없음 -> 안 읽음", w0.phone "|" w0.name "|" w0.nameWhy "#" w2.name "#" w2n.name "|" w2n.nameWhy
    , "01012345678||'고객명' 읽지 않음#홍길동#|'고객명' 읽지 않음")
NextScan := FS([], 0), g0 := FlowScan.ExtractCustomerInfo(1)
NextScan := FS([], -1), g1 := FlowScan.ExtractCustomerInfo(1)
NrEq("EC-11 맞는 요소 0개(읽기는 됨) -> ok · 이름 까닭 '제목 없음' / 읽기 실패 -> ok 0", g0.ok "|" g0.nameWhy "#" g1.ok, "1|'고객명' 칸 제목 없음#0")
NextScan := FS([FE("인입번호 : 010-1234-5678", 50007), FE("ARS 구분 : 렌탈", 50007), FE("ARS를 통해 이름 및 전화번호가 확인된 고객입니다.", 50020), FE("ARS 이름 일치여부(인입) : Y", 50007), CardT()])
r := FlowScan.ExtractCustomerInfo(1)
NrEq("EC-8 인입번호·ARS 구분·본인확인 문구·일치여부 Y·카드 이름 함께", r.phone "|" r.ars "|" r.verified "|" r.arsNameY "|" r.name, "01012345678|렌탈|1|1|홍길동")
; 재확인번호 (ScanIncomingPhone - ExtractCustomerInfo (1) 규칙 그대로: 첫 정규식 일치 · 화면 밖이면 다음)
IsMacroRunning := true
NextScan := FS([FE("인입번호 : 010-1111-2222", 50007, 0, 0, 10, 10, true), FE("ARS 인입번호 안내", 50020), FE(" 인입번호 : 010-3333-4444 ", 50007), FE("인입번호 : 010-5555-6666", 50007)])
p := FlowScan.ScanIncomingPhone(1)
NrEq("NR-12 재확인번호: 화면 밖 첫 일치는 건너뛰고 다음 일치 (정규식 안 맞는 이름도 건너뜀)", p.ok "|" p.phone "|" p.HasOwnProp("full"), "1|01033334444|0")
NextScan := FS([], 0)
p := FlowScan.ScanIncomingPhone(1)
NextScan := FS([], -1)
p2 := FlowScan.ScanIncomingPhone(1)
NrEq("NR-12b 인입번호 요소 없음(정상 0개) -> ok·빈 번호 / 읽기 실패 -> ok 0·빈 번호", p.ok "|" p.phone "|" p2.ok "|" p2.phone, "1||0|")
; ---------- NQ) 0.12.0 점검 nr-3: 좁힌 조건으로 실제로 거른 화면의 결과 = 지금 조건으로 거른 화면의 결과 (조건 = 가짜 거르기 함수, 판정은 실제 FlowScan) ----------
;  - 화면은 단추가 있는 보통 화면 (빈 화면 판정은 위 T3-10) / 지금 조건 = 이름 일부 일치를 못 쓸 때 FlowScan이 쓰는 조건 그대로
NqIn(a, v) {
    for x in a
        if (x == v)
            return true
    return false
}
NqAny(ws, nm) {
    for w in ws
        if InStr(nm, w, true)
            return true
    return false
}
NqOrAny(cs, el) {
    for c in cs
        if c(el)
            return true
    return false
}
NqCT(cls, types*) => (el) => NqIn(types, el.CT)
NqHas(cls, words*) => (el) => NqAny(words, el.Name)
NqAnd(cls, a, b) => (a && b) ? ((el) => (a(el) && b(el))) : 0
NqOr(cls, cs*) {
    for c in cs
        if (!c)
            return 0
    return (el) => NqOrAny(cs, el)
}
global NqScreen := []
NqScan(cls, hwnd, cond, tag := "", kind := "base", fill := 0) {
    global NqScreen
    out := []
    for el in NqScreen
        if cond(el)
            out.Push(el)
    return FS(out)
}
NqOld() => UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })
NqNew() => UIAHelper.DefineProp("CondNameHas", { Call: NqHas })
UIAHelper.DefineProp("Scan", { Call: NqScan })
UIAHelper.DefineProp("CondCT", { Call: NqCT })
UIAHelper.DefineProp("CondAnd", { Call: NqAnd })
UIAHelper.DefineProp("CondOr", { Call: NqOr })
UIAHelper.DefineProp("CondNameNotEmpty", { Call: (cls) => (el) => (el.Name != "") })
IsMacroRunning := true   ; (한 번씩만 읽음 - 0.13.0부터 작업 밖도 같음)
SoftBoth(extra) {
    global NqScreen
    NqScreen := [FE("상담사 김", 50020), FE("메뉴", 50000), FE("설정", 50000), FE("기록", 50000), FE("", 50000)]
    for el in extra
        NqScreen.Push(el)
    NqOld(), FlowScan.softCell := 0, r0 := FlowScan.IsSoftphoneInCall(1, &s0)   ; (0.13.0: 기억한 상태 칸을 지우고 두 조건 모두 찾기부터)
    NqNew(), FlowScan.softCell := 0, r1 := FlowScan.IsSoftphoneInCall(1, &s1)
    return (r0 == r1 && s0 == s1) ? "1" : "[" r0 "'" s0 "' / " r1 "'" s1 "']"
}
nb := Chr(0xA0)
nq1 := SoftBoth([FE("업무예약", 50002), FE("콜대기", 50000), FE("대기", 50020)])
    . SoftBoth([FE("업무예약", 50002), FE("콜대기", 50000), FE("통화중", 50020), FE("전화끊기", 50000)])
    . SoftBoth([FE("업무예약", 50002), FE("콜대기", 50000), FE("후처리", 50020)])
    . SoftBoth([FE("콜대기", 50000), FE("대기", 50020), FE("후처리", 50020)])
    . SoftBoth([FE("후처리", 50020)])
    . SoftBoth([FE("콜대기", 50000), FE(nb "대기" nb, 50020)])
    . SoftBoth([FE("콜대기", 50000), FE("대기", 50020, 0, 0, 10, 10, true)])
    . SoftBoth([FE("업무예약", 50002), FE("콜대기 버튼을 누르면 대기 상태가 됩니다", 50020)])
    . SoftBoth([FE("콜대기", 50000), FE("대기", 50000)])
    . SoftBoth([FE("콜대기", 50000), FE("대기열 3", 50020), FE("후처리중", 50020)])
    . SoftBoth([FE("업무예약", 50002), FE("콜대기", 50000), FE("통화중 아님 안내", 50020), FE("대기", 50020)])
NrEq("NQ-1 통화확인 11가지 화면 (대기·통화중·후처리·둘 다·표지 없음·NBSP·화면 밖·긴 글·다른 종류·비슷한 낱말·글 속 통화중): 판정·상태 글자가 지금 조건과 같음", nq1, "11111111111")
NqSum(c, sg) => c.ok c.found c.none c.groupHit c.contractHit "|" c.hdrN "|" c.nameCellN "|" c.custRowN "|" c.contractCellN "|" c.addrCellN "|" c.noResN "|" c.custPhoneGrpN
    . "|" c.name "|" c.birth "|" c.addr "|" c.custPhone "|" c.endDate "|" (IsObject(sg) ? sg.cust "/" sg.con "/" (sg.HasOwnProp("grp") ? sg.grp : "") : "-")
CsmsBoth(screen, phone, mode) {
    global NqScreen
    NqScreen := screen
    NqOld(), sg0 := 0, c0 := FlowScan.ScanCsmsResult(1, phone, mode, &sg0)
    NqNew(), sg1 := 0, c1 := FlowScan.ScanCsmsResult(1, phone, mode, &sg1)
    a := NqSum(c0, sg0), b := NqSum(c1, sg1)
    return (a == b) ? "1" : "[" a " / " b "]"
}
NqX(a) {   ; 지금 조건에만 걸리는 묶음 (이름 없음·다른 이름) + 좁힌 조건에도 걸리는 주소·전화번호 묶음
    for el in [FE("", 50026, 0, 0, 10, 10), FE("고객 정보", 50026, 10, 10, 300, 30), FE("주소 서울 A동 101", 50026, 1500, 240, 300, 30), FE("전화번호 02-123-4567", 50026, 1500, 280, 300, 30)]
        a.Push(el)
    return a
}
nq2 := CsmsBoth(CsmsScreen(), "01011112222", "계약자") . CsmsBoth(NqX(CsmsScreen()), "01011112222", "계약자")
    . CsmsBoth(NqX(CsmsScreen({ group: "휴대폰번호 010-5555-6666" })), "01055556666", "계약자") . CsmsBoth(NqX(CsmsScreen({ group: "휴대폰번호 010-5555-6666" })), "01011112222", "계약자")
    . CsmsBoth(NqX(CsmsScreen()), "01099990000", "실사용자") . CsmsBoth(NqX(CsmsScreen({ noCust: true })), "01011112222", "계약자")
    . CsmsBoth(NqX(CsmsScreen({ noCon: true })), "01011112222", "계약자") . CsmsBoth(NqX(CsmsScreen()), "", "")
NrEq("NQ-2 CSMS 결과 8가지 (묶음이 더 있는 화면·번호 다름·실사용자·고객 없음·계약 없음·번호 없음): 결과·서명이 지금 조건과 같음", nq2, "11111111")
SearchBoth(screen) {
    global NqScreen
    NqScreen := screen
    NqOld(), p0 := FlowScan.ScanCsmsPhoneSearch(1)
    NqNew(), p1 := FlowScan.ScanCsmsPhoneSearch(1)
    S(p) => (p.tab ? p.tab.x "," p.tab.y : "-") "|" p.tabSel "|" (p.input ? p.input.x : "-") "|" (p.button ? p.button.x : "-") "|" (p.combo ? p.combo.x : "-") "|" p.comboVal "|" p.pairN "|" p.contactN "|" p.unreadN
    return (S(p0) == S(p1)) ? "1" : "[" S(p0) " / " S(p1) "]"
}
cb1 := FE("", 50003, 1199, 219, 99, 28, false, "MuiAutocomplete-input a"), cb1.val := "계약자연락처"
cb2 := FE("", 50003, 780, 227, 99, 28, false, "MuiAutocomplete-input b"), cb2.val := "기타"
srch := [FE("입력하세요.", 50004, 925, 232, 110, 18), FE("입력하세요.", 50004, 1346, 224, 110, 18), FE("조회", 50000, 1822, 217, 56, 32), FE("상세조회", 50000, 1700, 217, 56, 32)
    , FE("고객 통합 관리", 50019, 0, 1000, 127, 32), FE("고객 통합 관리", 50019, 0, 40, 127, 32), FE("구독 청약 내역조회", 50019, 130, 1000, 127, 32), cb1, cb2, FE("검색", 50004, 10, 10, 100, 20), FE("메뉴", 50000, 0, 0, 30, 30)]
nq3 := SearchBoth(srch) . SearchBoth([FE("입력하세요.", 50004, 1346, 224, 110, 18), FE("조회 ", 50000, 1822, 217, 56, 32), cb1, FE("메뉴", 50000, 0, 0, 30, 30)])
NrEq("NQ-3 CSMS 번호 검색 줄 2가지 (입력칸 둘·'상세조회'·탭 둘·콤보 둘 / 단추 이름 뒤 빈칸): 고른 칸·단추·탭·콤보 값·개수가 지금 조건과 같음", nq3, "11")
PhoneBoth(screen) {
    global NqScreen
    NqScreen := screen
    NqOld(), e := FlowScan.ExtractCustomerInfo(1)
    NqNew(), p := FlowScan.ScanIncomingPhone(1)
    return (IsObject(p) && p.phone == e.phone) ? "1" : "[" e.phone " / " (IsObject(p) ? p.phone : "0") "]"
}
nq4 := PhoneBoth([FE("인입번호 : 010-1111-2222", 50007, 0, 0, 10, 10, true), FE("인입번호 : 010-3333-4444", 50007), FE("홍길동 고객님", 50020)])
    . PhoneBoth([FE("ARS 구분 : 렌탈", 50007), FE("홍길동 고객님", 50020)])
    . PhoneBoth([FE("인입번호" nb ": 010-5555-6666" nb, 50007)])
    . PhoneBoth([FE("인입 번호 : 010-7777-8888", 50007), FE("인입번호 : ", 50007), FE("인입번호 안내", 50020)])
NrEq("NQ-4 재확인번호 4가지 (화면 밖 첫 일치·번호 없음·NBSP·비슷한 글): 번호가 ExtractCustomerInfo와 같음", nq4, "1111")
EcBoth(screen) {   ; 0.13.0 F1정보 좁힌 조건(인입번호·ARS·고객명)으로 거른 화면 = 지금 조건(이름 있는 요소)으로 거른 화면의 결과
    global NqScreen
    NqScreen := screen
    NqOld(), e0 := FlowScan.ExtractCustomerInfo(1)
    NqNew(), e1 := FlowScan.ExtractCustomerInfo(1)
    S(e) => e.ok e.phone "|" e.ars "|" e.arsSeen "|" e.verified "|" e.arsNameY "|" e.name "|" e.nameSrc "|" e.nameWhy
    return (S(e0) == S(e1)) ? "1" : "[" S(e0) " / " S(e1) "]"
}
cardV := CardT()
nq5 := EcBoth([FE("김지원 고객님 안녕하세요", 50020), FE("인입번호 : 010-1111-2222", 50007, 0, 0, 10, 10, true), FE(" 인입번호 : 010-3333-4444 ", 50007), FE("ARS 구분 : 렌탈해지", 50007)
        , FE("김지원 고객님 ARS를 통해 이름 및 전화번호가 확인된 고객입니다.", 50020), FE("ARS 이름 일치여부(인입) : Y", 50007), FE("콜센터-김지원", 50019), cardV, FE("홍길동", 50020, 49, 498, 40, 20), FE("메뉴", 50000)])
    . EcBoth([FE("인입번호 : 010-5555-6666", 50007), FE("ARS 구분 : ", 50007), FE("ARS 이름 일치여부(인입) : ", 50007), FE("상담 메모", 50020)])
    . EcBoth([FE("인입번호 : 010-7777-8888", 50007), FE("ARS 구분 : 해지", 50007, 0, 0, 10, 10, true), FE("ARS 구분 : 렌탈", 50007), FE("ARS를 통해 이름 및 전화번호가 확인된 고객이 아닌 경우", 50020), CardT("")])
    . EcBoth([FE("고객명", 50020, 49, 481, 34, 17, true), FE("인입번호 : 010-9999-0000", 50007), CardT(), CardT()])
NrEq("EC-9 F1정보 4가지 (화면 밖 번호·ARS·제목 무시 · 빈 ARS · 부정문 안내 · 인사말·탭 · 카드 값 없음 · 카드 둘): 좁힌 조건 결과 = 지금 조건 결과", nq5, "1111")
UIAHelper.DefineProp("Parent", OrigParent), FlowScan.DefineProp("CardTexts", OrigCardTexts)   ; (EC 가짜 되돌림)
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })
; ==========================================================
; T-R 0.20.1 점검 (시험 빈틈): F2 안 된 단계 읽기 FlowScan.ScanF2Resume - 실제 줄 이름 꼴·label-inline 거르기·화면 밖 고르기·콤보/칸 값 (가짜 요소)
; ==========================================================
UIAHelper.DefineProp("Scan", { Call: FakeScan })
UIAHelper.DefineProp("CondCT", { Call: (cls, types*) => 1 })
UIAHelper.DefineProp("CondNameHas", { Call: (cls, words*) => 0 })   ; 이름 조건 못 씀 = 지금 조건 (거르기는 함수 안 판정이 함)
UIAHelper.DefineProp("GetValue", { Call: (cls, el, &hasPat := false) => (hasPat := !el.HasOwnProp("noPat"), (hasPat && el.HasOwnProp("val")) ? el.val : "") })
LI := "slds-grid slds-size_1-of-1 label-inline"
RowE(name, y := 600, off := false, cls := "") => FE(name, 50007, 100, y, 365, 29, off, (cls != "") ? cls : LI)
NextScan := FS([RowE("구독여부Y구독여부 편집", 560), FE("구독여부 편집", 50000, 450, 566, 17, 17), RowE("구독계약번호23456789구독계약번호 편집", 600)
    , RowE("제품명(소)정수기_직수", 640), RowE("접수증상(소)누수", 680)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R1 읽기 모드 줄 이름 4개 · 연필 단추는 콤보 아님", r.ok && r.subRow == "구독여부Y구독여부 편집" && r.noRow == "구독계약번호23456789구독계약번호 편집" && r.prodRow == "제품명(소)정수기_직수" && r.prodN == 1
    && r.sympRow == "접수증상(소)누수" && r.sympN == 1 && !r.comboHas && !r.noEditHas, r.subRow " / " r.prodN " / " r.sympN)
cbx := FE("구독여부", 50003, 300, 560, 200, 30), cbx.val := "Y"
edt := FE("구독계약번호", 50004, 300, 600, 234, 33), edt.val := "23456789"
NextScan := FS([RowE("구독여부", 560), cbx, RowE("구독계약번호", 600), edt, RowE("제품명(소)저장 시 이 필드가 계산됨", 640), RowE("접수증상(소)저장 시 이 필드가 계산됨", 680)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R2 편집 모드 콤보 값·칸 값·줄 이름 (안내 글)", r.comboHas && r.comboVal == "Y" && r.noEditHas && r.noEditVal == "23456789" && r.noRow == "구독계약번호" && r.prodRow == "제품명(소)저장 시 이 필드가 계산됨" && r.sympN == 1
    , r.comboVal " / " r.noEditVal " / " r.prodRow)
p := F2ResumePlan(r, "23456789", "정수기", { y: true, num: true, prod: true, symp: true })
Check("T-R2b 그 읽기로 판정 -> 'Y'·번호 됨 · 제품·증상 저장 전 · 안내 글만", p.way == "go" && !p.doY && !p.doNo && p.doProd && p.prodMemo && p.saved == 0 && p.sympSaved == 0, p.desc)
NextScan := FS([RowE("구독여부구독여부 편집", 560), RowE("제품명(소)정수기_직수", 1200, true), RowE("접수증상(소)", 1240, true)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R3 화면 안 구독 줄 + 화면 밖 제품·증상 줄 1개씩 -> 고름", r.prodN == 1 && r.prodRow == "제품명(소)정수기_직수" && r.sympN == 1 && r.sympRow == "접수증상(소)", r.prodN " / " r.sympN)
NextScan := FS([RowE("구독여부구독여부 편집", 1100, true), RowE("제품명(소)정수기_직수", 1200, true), RowE("접수증상(소)", 1240, true)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R4 구독 줄도 화면 밖(숨은 탭일 수 있음) -> 제품·증상 줄 안 고름 · 3(화면 밖만) · 구독 줄도 안 씀", r.prodN == 3 && r.prodRow == "" && r.sympN == 3 && r.subRow == "", r.prodN " / " r.sympN " / " r.subRow)
NextScan := FS([RowE("구독여부구독여부 편집", 560), RowE("제품명(소)정수기_직수", 640, false, "slds-form-element"), RowE("구독여부 문의드립니다", 700), RowE("제품명(소)", 720), RowE("제품명(소)", 760)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R5 label-inline 아닌 줄·칸 꼴 아닌 이름 무시 · 화면 안 제품 줄 2개 -> 2(여럿)", r.subRow == "구독여부구독여부 편집" && r.prodN == 2 && r.prodRow == "", r.subRow " / " r.prodN)
NextScan := FS([RowE("구독여부구독여부 편집", 560), RowE("구독여부Y구독여부 편집", 600)])
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R6 구독여부 줄 화면 안 2개 -> 못 읽음 (빈 값)", r.subRow == "" && r.prodN == 0, r.subRow)
NextScan := FS([], 0)
r := FlowScan.ScanF2Resume(1, 190, 948)
Check("T-R7 읽기 실패 -> ok 거짓 · 결정 읽기 기억은 글자 수만", !r.ok && FlowScan.kept.name == "ScanF2Resume", r.ok)
FlowScan.kept := "앞 읽기"
NextScan := FS([RowE("구독여부", 560), cbx, RowE("구독계약번호", 600), edt, RowE("제품명(소)저장 시 이 필드가 계산됨", 640), RowE("접수증상(소)누수", 680)])
r := FlowScan.ScanF2Resume(1, 190, 948, false, false)
Check("T-R8 (0.20.1 정리) vals·keep 거짓 -> 콤보·칸은 있음만(값 안 읽음) · 줄은 그대로 · 결정 읽기 기억 그대로", r.ok && r.comboHas && r.comboVal == "" && r.noEditHas && r.noEditVal == ""
    && r.prodRow == "제품명(소)저장 시 이 필드가 계산됨" && r.sympRow == "접수증상(소)누수" && r.sympN == 1 && FlowScan.kept == "앞 읽기", r.comboVal " / " r.sympN)
IsMacroRunning := true
UIAHelper.DefineProp("Scan", OrigScan)

Out("t3_uia: 통과 " PassN " / 실패 " FailN)
ExitApp(FailN ? 1 : 0)

#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | line " e.Line "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [점검 모드 흉내 실행] 실행 파일 [파트 9] class Diag (make_t8d.ps1 -> t8d_blocks.ahk) - 가짜 화면(전역 S)으로
;  단계별 전제 점검(찾기·누르기·확인 -> [메인 가능]/[서브 필요 후보]/[돌려 봐야 앎]/[읽기 실패]·볼 것 없음 개수)·요약·커서 판정(그 칸 안일 때만)
;  ·개인정보 가림·'누르지 않음'(ClickElement는 dry만 / 스크롤·클릭·키 가짜 0번)·시간 한도·시작 막힘
;  - 창·키·클릭·실제 화면 읽기 없음 (FlowScan·UIAHelper 화면 읽기·FocusCheck·메모장·앞 창은 가짜 / 메모장 창 목록만 실제로 읽음)
#Include %A_ScriptDir%\t8d_blocks.ahk

global ScriptVersion := "7.0.0", HKLibVersion := "7.0.0", HKLibWant := "7.0.0", SettingsFile := A_ScriptDir "\없는_설정_t8d.txt"
global IsMacroRunning := false, IsConfirming := false, WaitScale := 1.0, F3ResultTarget := "기타_기타", WorkFileName := "업무.txt", WorkFileNameNoExt := "업무"
global TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, LogDir := A_ScriptDir "\logs_t8d"
global S := {}, G := {}, PassN := 0, FailN := 0, StaleRecheck := { active: false }, IsWaitingCall := false, CallDeferPending := false

P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok, info := "") {
    global PassN, FailN
    if (ok)
        PassN++
    else
        FailN++, P("실패 " name ((info != "") ? " | " info : ""))
}
; ---- 가짜 라이브러리·실행 파일 함수 (누르기·키·창 함수는 불리면 G.forbidden++) ----
Tip(msg, ms := 2000) => G.tips.Push(msg)
Log(msg, rawTail := "") => G.logs.Push(MaskDigits(msg) rawTail)   ; 실제 Log처럼 msg만 가림 (rawTail 그대로)
BeginMacro(name, keepRunLog := false) {
    global IsMacroRunning
    IsMacroRunning := true, G.begins++
}
EndMacro(result := "") {
    global IsMacroRunning
    IsMacroRunning := false, G.ends.Push(result)
}
GetTargetChromeHwnd() => S.main
GetSoftphoneChromeHwnd() => S.soft
GetWinRect(hwnd) => [0, 0, 1920, 1040]
FocusCheck(want, wantCt := 50004, &info := "") {
    info := S.focusInfo
    return S.focusRes.Has(want) ? S.focusRes[want] : S.focusDefault
}
ChromeFocusValue(&v) => (v := "", S.focusValueOk)
ChromeEditFocused() => S.chromeEdit
NotepadBodyFocused(h) => S.noteFocus
GetWorkNotepadHwnd() => S.note
NoteEditCtl(h) => S.noteCtl
FakeControlGetText(ctl, win := "") {
    if (!S.noteText)
        throw Error("못 읽음")
    return "메모장글자XYZ 010-9999-8888"
}
FakeActive() => S.front
FakeProcName(w) => S.frontProc
SafeClick(*) => (G.forbidden++, false)
ActivateWin(*) => (G.forbidden++, false)
FakeSend(*) => G.forbidden++
FakeSendText(*) => G.forbidden++
FakeSendInput(*) => G.forbidden++
SelectWorkNotepadTab(*) => (G.forbidden++, 0)
class PopupManager {
    static IsOpen := false, Busy := false
}
class ScreenRef {
    static WinW := 1936, WinH := 1048
}
class UIAEl {
    static Borrow(p, sc := false) => { Ptr: p, CT: 50024, src: S.byPtr[p] }
}
class UIAScan {
    __New(root := 0, arr := 0, n := -1, sc := false) {
        this.arr := IsObject(arr) ? arr : []
    }
    __Enum(nv) => this.arr.__Enum(nv)
}
class FakeSc {
    __New(items, n := -99) {
        this.items := items, this.n := (n == -99) ? items.Length : n
        this.ok := (this.n > 0 && items.Length > 0)
    }
    __Enum(nv) => this.items.__Enum(nv)
}
FakeScanOf(hwnd, tag, kind) {
    G.scans.Push(tag)
    if (tag == "점검")
        return FakeSc(S.names, S.nameN)
    if (tag == "점검소프트폰")
        return FakeSc(S.softEls, S.softN)
    if (tag == "점검캐시")
        return FakeSc(S.cacheEls)
    return FakeSc([])
}
class FakeScan {
    static lastScanOk := true, treeMixed := false, treeScrolled := false
    static ExtractCustomerInfo(h) => S.info
    static IsSoftphoneInCall(h, &status := "") {
        status := S.softStatus
        return S.softCall
    }
    static ScanF2Entry(h, a, b) => S.entry
    static ScanSearchToolDrawer(h, stateTab := "", aiRgn := 0) => S.drawer
    static ScanInlineSubFields(h, a, b, listY := false) => S.inline
    static IsRecommendModalOpen(h) => S.modalOpen
    static ScanRecommendModal(h) => S.modal
    static ScanResultField(h, optName := "", wantExpand := false) => S.result
    static ScanSendMessageTab(h, minY := 200, tabMinY := 0, wantSend := false) => S.send
    static ScanCsmsPhoneSearch(h) => S.csms
    static ScanCsmsListOption(h, want, combo) => S.listOpt
    static ScanDrawerTreeColumn(h, col, dl, minY, selIdx := 0) {
        r := S.rows.Has(col) ? S.rows[col] : { ok: true, items: [], mixed: false, scrolled: false }
        this.lastScanOk := r.ok, this.treeMixed := r.mixed, this.treeScrolled := r.scrolled
        return r.items
    }
}
; ---- 가짜 화면 값 ----
R(tag, x := 100, y := 600, w := 80, h := 30, extra := 0) {
    rc := { x: x, y: y, w: w, h: h, cx: x + w // 2, cy: y + h // 2, ref: { tag: tag } }
    if IsObject(extra)
        for k, v in extra.OwnProps()
            rc.%k% := v
    return rc
}
NE(name, ct := 50000, off := false) => { Name: name, CT: ct, Off: off, Rect: R(name) }
RE(ct, x, y) => { CT: ct, Name: "", Off: false, Rect: { x: x, y: y, w: 10, h: 10 } }
TR(x, y) => { Name: "행", CT: 50024, Off: false, Rect: { x: x, y: y, w: 200, h: 24 } }   ; 서랍 목록 행 (스캔 비용 비교 E0-9)
Merge(base, p) {
    if IsObject(p)
        for k, v in p.OwnProps()
            base.%k% := v
    return base
}
RFx(p := 0) => Merge({ ok: true, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: "" }, p)
Row(sel, tag := "row") => { name: "행", selected: sel, x: 400, y: 800, w: 200, h: 24, cx: 500, cy: 812, ref: { tag: tag } }
CE(ptr, vals, live := 0) {                       ; 상태 캐시 비교용 행 (cs = 캐시 값 / 실시간 = S.byPtr[ptr].ls)
    S.byPtr[ptr] := { ls: IsObject(live) ? live : vals }
    return { Ptr: ptr, CT: 50024, cs: vals, got: true }
}
Base() {
    global S, G, IsMacroRunning, IsConfirming, F3ResultTarget, WaitScale
    global StaleRecheck, IsWaitingCall, CallDeferPending
    IsMacroRunning := false, IsConfirming := false, F3ResultTarget := "기타_기타", WaitScale := 1.0, PopupManager.IsOpen := false, PopupManager.Busy := false
    StaleRecheck := { active: false }, IsWaitingCall := false, CallDeferPending := false
    G := { tips: [], logs: [], begins: 0, ends: [], clickCalls: 0, realClicks: 0, forbidden: 0, scans: [], firsts: 0 }
    S := { main: 0x7FF0A1, soft: 0x7FF0B3, nameN: -99, softN: -99, focusRes: Map("Search", 1), focusDefault: 0, focusValueOk: true
         , focusInfo: "커서 요소 종류 50004 / 이름 'Search'", focusRole: "searchbox", focusEl: { tag: "focus" }, focusRect: { cx: 270, cy: 715 }
         , plan: Map("sympTab", ["", "이미 선택된 항목이라 누르지 않음 (크롬 Select는 이미 선택된 항목에 아무것도 안 함)"])
         , render: 0x7FF0C5, top: 0x7FF0A1, docOk: true, r7: Map(), byPtr: Map(), valuePat: true
         , info: { phone: "01012345678", name: "홍길동", nameSrc: "인사말", ars: "렌탈해지", arsSeen: false, verified: true, arsNameY: true }
         , softCall: 0, softStatus: "대기", listOpt: { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
         , note: 0x7FF0D7, noteCtl: { hwnd: 1 }, noteFocus: 1, noteText: true, front: 0x7FF0E9, frontProc: "chrome.exe", chromeEdit: 1 }
    S.names := [NE("Search", 50004), NE("저장"), NE("홍길동 고객님", 50020), NE("01012345678", 50004), NE("인입번호 : 010-1234-5678", 50020), NE("제목", 50004), NE("내용", 50004)]
    chk := NE("업무예약", 50002), chk.Rect.ref.tog := 1
    S.softEls := [chk, NE("콜대기", 50000)]
    S.entry := { pencil: { x: 1508, y: 308, h: 17, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부편집", ref: { tag: "pencil" } }, drawer: 0, pencilHidden: false }
    S.drawer := { isSearchOpen: true, utilityBtn: R("util", 100, 1000), prodTab: R("prodTab", 120, 650, 80, 30, { selected: 1 }), sympTab: R("sympTab", 220, 650)
                , searchInput: R("search", 120, 700, 300, 30), resetBtn: R("reset", 500, 900), saveBtn: 0, minBtn: 0, aiBtn: R("ai", 600, 400), aiOutside: 0 }
    S.drawer.sympTab.ref.sel := -1
    S.inline := { isReady: false, subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
    S.modalOpen := 0, S.modal := 0
    S.result := RFx({ row: R("row", 900, 500, 300, 30, { value: "기타_기타", off: false }), rowValue: "기타_기타", pencil: R("rpencil", 1180, 500, 17, 17, { off: false }) })
    S.send := { titleEdit: R("title", 300, 400, 500, 30, { hasText: false }), bodyEdit: R("body", 300, 450, 500, 200, { hasText: false }), sendTab: R("sendTab", 300, 350)
              , recModal: false, sendBtn: R("send", 700, 680, 60, 30, { enabled: 0 }), sendBtnCount: 1 }
    S.send.sendTab.ref.sel := 0
    S.csms := { tab: 0, tabSel: -1, input: 0, button: 0, combo: 0, comboVal: "" }
    S.rows := Map(2, { ok: true, items: [Row(1), Row(0)], mixed: false, scrolled: false }, 3, { ok: true, items: [Row(1), Row(0), Row(-1)], mixed: false, scrolled: false })
    S.cacheEls := [CE(11, [1, 2, 3, "selected=true", 1, 1]), CE(12, [0, 2, 3, "", 1, 0])]
    S.r7 := Map("r", [RE(50000, 1, 2), RE(50004, 3, 4)], "d", [RE(50000, 1, 2), RE(50004, 3, 4)])
    ; 스캔 비용 비교 (E0-6~10) - 조건별 결과 S.r7['루트|조건'] (가짜 CondCT 'ct,종류…' / 이름 있음 'name' / 낱말 'word:첫 낱말')
    S.wordOk := true, S.lightOk := true, S.softRender := 0x7FF0C7
    dlg := NE("검색 도구", 50032), dlg.Rect := R("dlg", 100, 600, 840, 480), dlg.root := "dlg"
    S.r7["r|name"] := [NE("인입번호 : 010-1234-5678", 50020), NE("홍길동 고객님", 50020), NE("ARS 구분 : 렌탈해지", 50007), NE("저장"), NE("Search", 50004), NE("제목", 50004)]
    S.r7["r|word:인입번호"] := [NE("인입번호 : 010-1234-5678", 50020), NE("홍길동 고객님", 50020), NE("ARS 구분 : 렌탈해지", 50007)]
    S.r7["r|ct,50007,50004,50000,50003,50032"] := [NE("Y", 50007), NE("구독여부", 50003), NE("저장"), NE("목록 줄", 50007), dlg]
    S.r7["r|ct,50004,50000,50003,50032"] := [NE("구독여부", 50003), NE("저장"), dlg]
    S.r7["r|ct,50032"] := [NE("다른 창", 50032), dlg]
    S.r7["r|ct,50024,50032"] := [TR(400, 800), TR(400, 830), TR(1300, 800), dlg]          ; 셋째 행은 서랍 영역 밖
    S.r7["d|ct,50024,50032"] := S.r7["r|ct,50024,50032"]                                  ; E0-2 '목록'이 문서와 같게
    S.r7["dlg|ct,50024,50032"] := [TR(400, 800), TR(400, 830)]
    S.r7["s"] := [RE(50000, 5, 6)]
    S.r7["s|name"] := [NE("업무예약", 50002), NE("업무예약", 50020), NE("콜대기"), NE("대기", 50020), NE("메뉴"), NE("상담원", 50020)]
    S.r7["s|word:통화중"] := [NE("업무예약", 50002), NE("업무예약", 50020), NE("콜대기"), NE("대기", 50020)]
    Diag.maxMs := 10000, Diag.cmpMs := 1000
}
LastTip() => G.tips.Length ? G.tips[G.tips.Length] : ""
DiagFile() {                                     ; 마지막 'DIAG' 로그 줄의 '| 기록 점검_….log' 파일 이름 (7.4.0: 툴팁에는 파일 이름이 없음)
    f := ""
    for l in G.logs
        if (InStr(l, "DIAG ") && RegExMatch(l, "\| 기록 (점검_\S+\.log)", &mm))
            f := mm[1]
    return f
}
DiagText() {                                     ; 그 점검 파일 글 (없으면 "")
    f := DiagFile()
    return (f != "" && FileExist(LogDir "\" f)) ? FileRead(LogDir "\" f, "UTF-8") : ""
}
HasLog(sub) {
    for l in G.logs
        if InStr(l, sub)
            return true
    return false
}
LineOf(txt, head) {                              ; head로 시작하는 줄
    Loop Parse txt, "`n", "`r"
        if (InStr(A_LoopField, head) == 1)
            return A_LoopField
    return ""
}
CheckHeads(txt) {                                ; 판정 줄은 모두 '[판정] 번호 ' 로 시작 (설명 줄은 '#')
    Loop Parse txt, "`n", "`r" {
        s := A_LoopField
        if (s == "" || SubStr(s, 1, 1) == "#")
            continue
        if !RegExMatch(s, "^\[(메인 가능|서브 필요 후보|돌려 봐야 앎|읽기 실패)\] (F1|F2a|F2b|R|F3|F4|E0)(-[\d~]+)? ")
            return false
    }
    return true
}

try DirDelete(LogDir, true)
DirCreate(LogDir)
UIAHelper.SetLabels(["기타_기타", "Search", "저장", "제품검색", "증상검색", "계약자연락처", "Y"], ["처리결과"])

; ---------- 0) 스캔 비용 비교의 COM 만들기 (실제 메서드 - 가짜 UIA(uia 0)에서는 오류 없이 0 = '못 만듦' 길) -> 그다음 가짜로 바꿈 ----------
Check("G-0 낱말 조건·가벼운 캐시·캐시 받기를 못 만들면 0 (오류 없음)", Diag.WordCond("인입번호", "ARS") == 0 && Diag.LightReq() == 0 && Diag.FindWith({ root: "r" }, "name", 1) == 0)
Diag.DefineProp("WordCond", { Call: (this, words*) => S.wordOk ? "word:" words[1] : 0 })
Diag.DefineProp("LightReq", { Call: (this) => S.lightOk ? "light" : 0 })
Diag.DefineProp("FindWith", { Call: (this, root, cond, cr) => S.HasOwnProp("lightArr") ? S.lightArr : UIAHelper.FindAllElements(root, cond) })   ; S.lightArr: 가벼운 캐시 결과 (0 = 받기 실패)
DiagLines() {                                    ; 지금 Diag 기록 줄 (Start 없이 메서드만 부른 시험용)
    j := ""
    for x in Diag.lines
        j .= x "`n"
    return j
}

; ---------- A) 시작 막힘 ----------
Base()
IsMacroRunning := true
Diag.Start()
Check("A-1 다른 작업 중이면 시작 안 함 (7.4.0 한 줄)", LastTip() == "⏳ [점검] 다른 작업·창이 열려 있어 시작 안 함" && G.begins == 0)
Base()
PopupManager.IsOpen := true
Diag.Start()
Check("A-2 팝업 열림이면 시작 안 함", InStr(LastTip(), "다른 작업·창이 열려 있어 시작 안 함") && G.begins == 0 && !FileExist(LogDir "\점검_*.log"))

; 3차 점검 T2: 직전 고객 재확인·콜대기·미룬 통화·팝업 작업(Busy) 중에는 시작 안 함
for x in ["재확인", "콜대기", "미룬 통화", "팝업 Busy"] {
    Base()
    switch x {
        case "재확인": StaleRecheck := { active: true }
        case "콜대기": IsWaitingCall := true
        case "미룬 통화": CallDeferPending := true
        case "팝업 Busy": PopupManager.Busy := true
    }
    Diag.Start()
    Check("A-3 " x " 중이면 시작 안 함", G.begins == 0 && InStr(LastTip(), (x == "팝업 Busy") ? "다른 작업·창이 열려 있어 시작 안 함" : "⏳ [점검] 재확인·콜대기 중 - 시작 안 함"))
}
; ---------- B) 보통 화면 (소프트폰 · 상담 1번 탭 · 메모장 · 서랍 제품검색 · 처리결과 보기 · 발송업무 · 크롬 편집칸 커서) ----------
Base()
Diag.Start()
t := DiagText()
Check("B-1 파일·실행 표시", t != "" && G.begins == 1 && G.ends.Length == 1 && G.ends[1] == "완료" && !IsMacroRunning)
Check("B-2 요약 (단계 34개 봄 · 메인 가능 27 · 서브 2 · 돌려 5 · 볼 것 없음 16 - 7.0.3: F2a-2 서랍 접기 뺌 · 7.1.0: E0-1 시간 한도 판정 뺌)", InStr(t, "# 요약: 단계 34개 봄 · 메인 가능 27 · 서브 필요 후보 2 · 돌려 봐야 앎 5 · 볼 것 없음 16")
    && LastTip() == "🔎 [점검] 끝 - 단계 34개 (로그 확인)", LineOf(t, "# 요약") " / " LastTip())   ; 7.4.0 툴팁 한 줄 (요약 전체는 파일·DIAG 줄)
Check("B-3 F1 소프트폰", InStr(t, "[메인 가능] F1-1 소프트폰 읽기 | 찾기 이름 있는 요소 2개 (등록 안 됨 - 제목으로 찾음)")
    && InStr(t, "[메인 가능] F1-2 업무예약 체크 칸 | 찾기 1개 · 누르기 이미 켜짐 - 누르지 않음 · 확인 체크 상태 1 읽힘")
    && InStr(t, "[메인 가능] F1-3 콜대기 단추 | 찾기 1개 · 누르기 Invoke") && InStr(t, "[메인 가능] F1-4 통화 표지·상태 글자 | 찾기 소프트폰 표지 보임 · 누르기 - · 확인 통화중 아님 / 상태 글자 '대기'"))
Check("B-4 F1 상담 1번 탭·메모장 (값 없이)", InStr(t, "[메인 가능] F1-5 인입번호 | 찾기 화면 안 1개 · 누르기 - · 확인 v7 F1 읽기 읽힘 (번호는 안 적음)")
    && InStr(t, "[메인 가능] F1-6 고객명 | 찾기 1순위 인사말") && InStr(t, "[메인 가능] F1-7 업무.txt 메모장 본문 | 찾기 제목으로 찾음 · 누르기 본문 컨트롤 찾음 · 확인 본문 읽힘 (글은 안 적음)"))
Check("B-5 F1 CSMS 볼 것 없음 줄", InStr(t, "#   볼 것 없음: F1-8~11 CSMS (2번 탭이 앞이 아님)"))
Check("B-6 F2a 연필 = 돌려 봐야 앎 (편집 칸 열림)", InStr(t, "[돌려 봐야 앎] F2a-1 '구독여부 편집' 연필 | 찾기 1개 · 누르기 Invoke · 확인 누른 뒤 편집 칸이 열리는지") && InStr(t, "-> 확인"))
Check("B-7 F2a 서랍 열기·탭·Search·목록 (7.0.3: F2a-2 서랍 접기 줄 없음)", !InStr(t, "F2a-2 ")
    && InStr(t, "[메인 가능] F2a-6 서랍 열기 | 찾기 이미 열림") && InStr(t, "[메인 가능] F2a-7 '제품검색' 탭 | 찾기 1개 · 누르기 이미 선택 - 누르지 않음 · 확인 선택 상태 1 읽힘")
    && InStr(t, "[메인 가능] F2a-8 제품 Search 칸 (커서) | 찾기 서랍 창 안 1개 · 누르기 커서 판정 1") && InStr(t, "[메인 가능] F2a-9 제품(중) 목록 행 (선택 상태) | 찾기 행 2개 · 누르기 Invoke · 확인 선택 1 1 · 0 1 · -1 0")
    && InStr(t, "[메인 가능] F2a-10 제품(소) 목록 행 (선택 상태) | 찾기 행 3개"))
Check("B-8 F2a 편집 모드 단계 볼 것 없음", InStr(t, "#   볼 것 없음: F2a-3~5 구독여부 콤보·'Y'·계약번호 칸 (편집 모드 아님)"))
Check("B-9 F2b (증상검색 탭 -1·이미 선택 = 서브 / [저장] c43 = 서브 / D5 = 돌려 봐야 앎)", InStr(t, "[메인 가능] F2b-1 'AI 추천' 단추 | 찾기 영역 안 1개")
    && InStr(t, "[서브 필요 후보] F2b-2 '증상검색' 탭 | 찾기 1개 · 누르기 누를 동작 없음 (이미 선택된") && InStr(t, "-> 누르기·확인")
    && InStr(t, "[서브 필요 후보] F2b-5 서랍 [저장] | 찾기 서랍 창 안 정확히 1개가 아님 (c43) - 화면 안 '저장' 1") && InStr(t, "[돌려 봐야 앎] F2b-6 저장 확인 신호 (D5) | 찾기 - · 누르기 - · 확인 저장 뒤 2초 안 3열 목록 비워짐")
    && InStr(t, "[메인 가능] F2b-7 서랍 접기"))
Check("B-10 추천 창 볼 것 없음", InStr(t, "#   볼 것 없음: R-1~4 추천 창 (떠 있지 않음)"))
Check("B-11 F3", InStr(t, "[메인 가능] F3-1 처리결과 보기 줄·연필 | 찾기 줄 1개 · 누르기 이미 '기타_기타' - 건너뜀") && InStr(t, "[메인 가능] F3-5 '발송업무' 탭 | 찾기 1개 · 누르기 제목 칸이 보여 누르지 않음")
    && InStr(t, "[돌려 봐야 앎] F3-6 제목 칸 (커서) | 찾기 패널 안 1개 · 누르기 커서 판정 (칸을 눌러 커서를 넣고 다시) · 확인 칸 값 읽힘") && InStr(t, "[돌려 봐야 앎] F3-8 '보내기' 단추 | 찾기 패널 안 1개 · 누르기 Invoke · 확인 보낸 뒤 두 칸 비워짐"))
Check("B-12 F4 크롬 편집칸", InStr(t, "[메인 가능] F4-1 붙일 창 커서 | 찾기 앞 창 chrome.exe · 누르기 - · 확인 크롬 편집칸 (50004)"))
Check("B-13 E0", InStr(t, "[메인 가능] E0-1 화면 읽기 준비 (c33) | 찾기 - · 누르기 - · 확인 UIA·조건 필터·캐시 요청 3종 됨 (호출 시간 한도는 쓰지 않음 - 7.1.0 결정)") && InStr(t, "[메인 가능] E0-2 렌더 창 vs 웹 문서 (c31) | 찾기 - · 누르기 - · 확인 렌더 창(메인)으로 읽힘 · 문서와 같음")
    && InStr(t, "#   E0-2 F2시작 렌더 2개") && InStr(t, "[메인 가능] E0-3 상태 캐시 비교 (①) | 찾기 - · 누르기 - · 확인 행 2개 다름 0") && InStr(t, "[메인 가능] E0-4 logs 폴더 쓰기") && InStr(t, "[메인 가능] E0-5 라이브러리 판 | 찾기 - · 누르기 - · 확인 HK 7.0.0 · lib 7.0.0"))
Check("B-14 개인정보: 고객 이름·번호·값 없음", !InStr(t, "홍길동") && !InStr(t, "01012345678") && !InStr(t, "1234-5678") && !InStr(t, "고객님") && !InStr(t, "렌탈해지") && !InStr(t, "메모장글자XYZ") && !InStr(t, "9999-8888"))
Check("B-15 누르지 않음: ClickElement는 dry만, 누르기·키·창·스크롤 가짜 0번 (7.0.3: F2a-2 접기 누르기 계획 1번 줄어 8번)", G.clickCalls >= 8 && G.realClicks == 0 && G.forbidden == 0, G.clickCalls " / " G.realClicks " / " G.forbidden)
Check("B-16 줄 머리 규칙 (판정 4가지 + 단계 번호)", CheckHeads(t))
Check("B-17 로그 한 줄·스위치 되돌림", HasLog("DIAG 점검 모드 단계 34개 봄") && !UIAHelper.stateCacheOK)
fmName := DiagFile()
Check("B-18 DIAG 줄의 점검 파일 이름이 가려지지 않음 (T6)", fmName != "" && HasLog("| 기록 " fmName) && InStr(fmName, FormatTime(, "yyyyMMdd")))
Check("B-18b 7.4.0 툴팁에 점검 파일 이름 없음", fmName != "" && !InStr(LastTip(), fmName))
; 스캔 비용 비교 (최적화 묶음 11): 줄마다 개수·판정 / 5개 미만이면 단추 확인 포함 표시 / 3번 가운데 (ms 값은 재 보지 않음)
Check("B-19 E0-6 이름 조건 비교 = 메인 (빠짐 0)", InStr(t, "#   E0-6~10 스캔 비용 비교 (최적화 실측): 같은 루트를 번갈아 3번까지 재어 가운데 ms")
    && RegExMatch(t, "\[메인 가능\] E0-6 이름 조건 비교 \(F1-1\) \| 찾기 - · 누르기 - · 확인 지금 6개 \d+ms / 낱말 조건 3개 \d+ms \(5개 미만 - 단추 확인 1번 포함\) / 판정에 쓰는 요소 3개 · 빠짐 0 \(렌더 창 · 3번 가운데\) - 결과 같음"), LineOf(t, "[메인 가능] E0-6"))
Check("B-20 E0-7 가벼운 캐시 / E0-8 편집칸 50007 뺌", RegExMatch(t, "\[메인 가능\] E0-7 가벼운 캐시 \(ENG-6\) \| 찾기 - · 누르기 - · 확인 이름 있는 요소: 지금 캐시\(이름·종류·클래스·화면밖·영역\) 6개 \d+ms / 가벼운 캐시\(이름·종류·화면밖\) 6개 \d+ms \(렌더 창 · 3번 가운데\)")
    && RegExMatch(t, "\[메인 가능\] E0-8 편집칸 조건 50007 빼기 \(F2-2\) \| 찾기 - · 누르기 - · 확인 지금 5개 \d+ms / 50007 뺌 3개 \d+ms \(5개 미만 - 단추 확인 1번 포함\) · 빠진 목록 항목 약 2개 \(렌더 창 · 3번 가운데\)"), LineOf(t, "[메인 가능] E0-8"))
Check("B-21 E0-9 서랍 안 = 메인 (영역 안 행 2개 모두 서랍 창 아래)", RegExMatch(t, "\[메인 가능\] E0-9 서랍 안에서 찾기 \(ENG-2\) \| 찾기 - · 누르기 - · 확인 전체 4개 \d+ms \(5개 미만 - 단추 확인 1번 포함\) \(목록 행 3개 · 서랍 영역 안 2개\) / 서랍 창 아래 2개 \d+ms \(5개 미만 - 단추 확인 1번 포함\) \(목록 행 2개 · 같은 행 2개\) \(렌더 창 · 3번 가운데\) - 목록 행이 모두 서랍 창 아래 \(추천 창 확인 #45는 따로 필요\)"), LineOf(t, "[메인 가능] E0-9"))
Check("B-22 E0-10 소프트폰 이름 조건 = 메인", RegExMatch(t, "\[메인 가능\] E0-10 소프트폰 이름 조건 비교 \(F1-1\) \| 찾기 - · 누르기 - · 확인 지금 6개 \d+ms / 낱말 조건 4개 \d+ms \(5개 미만 - 단추 확인 1번 포함\) / 판정에 쓰는 요소 4개 · 빠짐 0 \(렌더 창 · 3번 가운데\)"), LineOf(t, "[메인 가능] E0-10"))

; ---------- C) 서브 필요 후보들: 인입번호 화면 밖·고객명 2순위·통화 판정 불가·'Y' 여럿·계약번호 커서·행 -1·추천 창·CSMS·메모장 커서·렌더 창 빔 ----------
Base()
S.names := [NE("인입번호 : 010-1234-5678", 50020, true), NE("Y", 50007), NE("Y", 50007), NE("구독여부", 50003), NE("저장")]
S.info := { phone: "", name: "홍길동", nameSrc: "탭" }
S.softCall := -1, S.softStatus := "", S.softEls[1].Rect.ref.tog := 0
S.entry := { pencil: { x: 1508, y: 308, h: 17, alreadyEditing: true, contractEdit: R("ce", 900, 300, 200, 30), source: "UIA_이미편집모드", ref: { tag: "pencil" } }, drawer: 0, pencilHidden: false }
S.inline := { isReady: true, subCombo: R("sub", 700, 300, 120, 30, { value: "--없음--" }), yOption: 0, yListOpt: 0, contractEdit: R("ce", 900, 300, 200, 30), hidden: false }
for col in [2, 3]
    for x in S.rows[col].items
        x.selected := -1
S.modalOpen := 1
S.modal := { isOpen: true, rowCells: [R("row1", 300, 400, 30, 30, { off: false, inner: -1 }), R("row2", 300, 440, 30, 30, { off: false, inner: -1 })]
           , radioGroup: R("grp", 300, 600, 200, 30), freeRadio: R("free", 320, 600, 20, 20, { selected: -1 }), bodyEdit: R("mbody", 300, 520, 500, 60) }
S.plan["free"] := ["", "이미 선택된 항목이라 누르지 않음 (크롬 Select는 이미 선택된 항목에 아무것도 안 함)"]
S.focusRect := { cx: 550, cy: 550 }, S.focusRes := Map(), S.focusDefault := 0, S.focusInfo := "커서 요소 종류 50004 / 이름 (이름 4자)"
S.csms := { tab: R("ctab", 0, 1000, 127, 32), tabSel: 1, input: R("cin", 1346, 224, 110, 18), button: R("cbtn", 1822, 217, 56, 32), combo: R("ccombo", 1199, 219, 99, 28)
          , comboVal: "실사용자연락처" }
S.listOpt := { opt: R("opt"), n: 1, any: 2, hi: false, hiY: -1 }
S.frontProc := "notepad.exe", S.noteFocus := 0
S.r7 := Map("r", [], "d", [RE(50000, 1, 2)])
Diag.Start()
t := DiagText()
Check("C-1 F1-5 화면 밖에만 = 서브 / F1-6 2순위 = 서브 / F1-4 판정 불가 = 서브", InStr(t, "[서브 필요 후보] F1-5 인입번호 | 찾기 화면 밖에만 1개 (c37 - 화면 안 값만 씀)")
    && InStr(t, "[서브 필요 후보] F1-6 고객명 | 찾기 1순위 인사말 없음 - 2순위 '탭'로 읽힘") && InStr(t, "[서브 필요 후보] F1-4 통화 표지·상태 글자 |") && !InStr(t, "홍길동"))
Check("C-2 F1-2 꺼짐 -> 누름 계획 + 상태 읽힘 = 메인 가능", InStr(t, "[메인 가능] F1-2 업무예약 체크 칸 | 찾기 1개 · 누르기 Invoke · 확인 체크 상태 0 읽힘"))
Check("C-3 F2a 편집 모드 (콤보 = 메인 / 'Y' 여럿 = 서브 / 계약번호 커서 밖 = 돌려 봐야 앎)", InStr(t, "[메인 가능] F2a-1 '구독여부 편집' 연필 | 찾기 이미 편집 모드 (계약번호 칸) · 누르기 이미 편집 - 누르지 않음 · 확인 편집 칸 보임")
    && InStr(t, "[메인 가능] F2a-3 구독여부 콤보 | 찾기 1개 · 누르기 Invoke · 확인 값 (이름 6자) 읽힘") && InStr(t, "[서브 필요 후보] F2a-4 'Y' 항목 | 찾기 화면 안 2개 - 여럿 (c43)")
    && InStr(t, "[돌려 봐야 앎] F2a-5 구독계약번호 칸 (커서) | 찾기 1개 · 누르기 커서 판정 (칸을 눌러 커서를 넣고 다시) · 확인 칸 값 읽힘 (값은 안 적음)"))
Check("C-4 F2a-10 선택 -1뿐 = 서브", InStr(t, "[서브 필요 후보] F2a-10 제품(소) 목록 행 (선택 상태) | 찾기 행 3개 · 누르기 Invoke · 확인 선택 상태 -1뿐"))
Check("C-5 추천 창 (체크 -1뿐 / 무상 -1·이미 선택 / 처리내용 커서 판정 0)", InStr(t, "[메인 가능] R-1 추천 창 열림 판정") && InStr(t, "[서브 필요 후보] R-2 유형 체크 칸 | 찾기 보이는 행 2개 · 누르기 Invoke · 확인 체크 상태 -1뿐")
    && InStr(t, "[서브 필요 후보] R-3 '무상' 라디오 (#121) | 찾기 유/무상 그룹 안 1개 · 누르기 누를 동작 없음") && InStr(t, "-> 누르기·확인")
    && InStr(t, "[서브 필요 후보] R-4 '처리내용' 칸 (커서) | 찾기 1개 · 누르기 커서 판정 0 (커서 요소 종류 50004 / 이름 (이름 4자) / 역할 searchbox / 기대 이름 '처리내용')"))
Check("C-6 CSMS (탭 이미 선택 = 메인 / 7.0.3 연락처 종류 = 콤보 누름·목록 1개 메인 / 입력칸 커서 밖 = 돌려 / 조회 = 메인)", InStr(t, "[메인 가능] F1-8 CSMS 하단 탭 | 찾기 1개 · 누르기 이미 선택 - 누르지 않음 · 확인 선택 상태 1 읽힘")
    && InStr(t, "[메인 가능] F1-9 연락처 종류 콤보·'계약자연락처' | 찾기 콤보 1개 · 누르기 Invoke · 확인 목록 열림 - '계약자연락처' 1개")
    && InStr(t, "[돌려 봐야 앎] F1-10 CSMS 입력칸 (커서) | 찾기 연락처 종류 칸이 붙은 입력칸·조회 짝 1개 · 누르기 커서 판정") && InStr(t, "[메인 가능] F1-11 '조회' 단추 | 찾기 1개 (짝) · 누르기 Invoke"))
Check("C-7 F4 메모장 커서가 본문 아님 = 서브 / E0-2 렌더 창 빔 = 서브 / E0-3 행 -1 캐시 같음", InStr(t, "[서브 필요 후보] F4-1 붙일 창 커서 | 찾기 앞 창 notepad.exe · 누르기 - · 확인 메모장 커서가 본문이 아님")
    && InStr(t, "[서브 필요 후보] E0-2 렌더 창 vs 웹 문서 (c31) | 찾기 - · 누르기 - · 확인 렌더 창이 비어 웹 문서(서브)로만 읽힘"))
Check("C-8 줄 머리 규칙·누르지 않음", CheckHeads(t) && G.realClicks == 0 && G.forbidden == 0)
; 7.0.3 F1-9 키보드 한 길: 목록이 닫혀 있으면 '돌려 봐야 앎' (누르기 = 콤보 칸 - 열기 단추 아님) / 값이 이미 '계약자연락처'면 누르지 않음
S.listOpt := { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
Diag.Start()
t := DiagText()
Check("C-9 F1-9 목록 닫힘 -> 돌려 봐야 앎 (콤보 누름 계획)", InStr(t, "[돌려 봐야 앎] F1-9 연락처 종류 콤보·'계약자연락처' | 찾기 콤보 1개 · 누르기 Invoke · 확인 목록을 연 뒤 '계약자연락처' 1개인지"), LineOf(t, "F1-9"))
S.csms.comboVal := "계약자연락처"
Diag.Start()
t := DiagText()
Check("C-10 F1-9 이미 '계약자연락처' -> 누르지 않음 (메인 가능)", InStr(t, "[메인 가능] F1-9 연락처 종류 콤보·'계약자연락처' | 찾기 콤보 1개 · 누르기 이미 '계약자연락처' - 누르지 않음"), LineOf(t, "F1-9"))
Check("C-11 누르지 않음 (가짜 클릭·키 0번)", G.realClicks == 0 && G.forbidden == 0)

; ---------- C2) 상담 창 못 읽음 (100% 가려짐) / 창 없음 ----------
Base()
S.nameN := -1
Diag.DefineProp("Covered", { Call: (this, h) => 100 })
Diag.Start()
t := DiagText()
Check("C2-1 상담 창 못 읽음 = 흐름마다 읽기 실패 한 줄 (가림 넓이)", InStr(t, "[읽기 실패] F2a 상담 화면 | 상담 창을 못 읽음 (보임 · 위 창에 가려진 넓이 약 100% - 완전히 가려짐)")
    && InStr(t, "[읽기 실패] F1-5~11 상담 1번 탭·CSMS | 상담 창을 못 읽음") && InStr(t, "[읽기 실패] F3 상담 화면 |") && InStr(t, "[메인 가능] F1-1 소프트폰 읽기"))
Diag.DefineProp("Covered", { Call: (this, h) => -1 })
Base()
S.main := 0, S.soft := 0, S.note := 0
Diag.Start()
t := DiagText()
Check("C2-2 창 없음: 보이는 단계는 F4·E0(1·4·5)뿐", InStr(t, "# 요약: 단계 4개 봄") && InStr(t, "#   볼 것 없음: F1-1~4 소프트폰 (창 없음) · F1-5~11 상담 1번 탭·CSMS (상담 창 없음) · F1-7 업무.txt 메모장"), LineOf(t, "# 요약"))

; ---------- D) F3 처리결과 갈래 (F3SetResult와 같은 막힘 기준) ----------
R3(p, id) {
    Diag.lines := [], Diag.cnt := Map(), Diag.hid := "", Diag.t0 := A_TickCount
    Diag.F3({ hwnd: 1, n: 5, result: RFx(p), send: 0 })
    for s in Diag.lines
        if InStr(s, "] " id " ")
            return s
    return ""
}
cb(v, ex := -1) => R("combo", 900, 500, 300, 30, { value: v, expanded: ex, off: false })
sv(en) => R("save", 900, 960, 60, 30, { enabled: en })
Check("D-1 편집 모드 값 같음 -> 콤보·항목 누르지 않음 / 짝 1 = 돌려 봐야 앎", InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(1) }, "F3-2"), "[메인 가능] F3-2 처리결과 콤보 | 찾기 1개 · 누르기 이미 '기타_기타' - 누르지 않음")
    && InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(1) }, "F3-3"), "[메인 가능] F3-3") && InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(1) }, "F3-4"), "[돌려 봐야 앎] F3-4 [취소]·[저장] 짝 | 찾기 화면 안 짝 1개 · 지금 화면 로딩 0개 (실제 기준은 항목을 고른 뒤 누르기 직전에 다시 읽음) · 누르기 Invoke · 확인 누른 뒤 로딩이 누르기 직전보다 늘었다 줄어듦 또는 편집 칸 닫힘·보기 값 (10초)"))
Check("D-2 짝 2개 = 서브", InStr(R3({ combo: cb("기타_기타", 0), pairs: 2, save: sv(1) }, "F3-4"), "[서브 필요 후보] F3-4 [취소]·[저장] 짝 | 찾기 화면 안 짝 2개"))
Check("D-2b 점검 F2: 짝 0·사용 불가 = 기다림 대상(돌려 봐야 앎) - 실제 F3처럼 3초 기다림", InStr(R3({ combo: cb("기타_기타", 0), pairs: 0 }, "F3-4"), "[돌려 봐야 앎] F3-4 [취소]·[저장] 짝 | 찾기 화면 안 짝 0개 - 기다림 대상 (3초 x 대기배율")
    && InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(0) }, "F3-4"), "찾기 화면 안 짝 1개 · [저장] 사용 불가 - 기다림 대상 (3초 x 대기배율"))   ; 7.2.1 점검 R6: 짝 1인데 기다리는 이유
Check("D-2c 7.2.1: 로딩은 [저장] 앞 조건이 아님 - 짝 1·로딩 2 = 기다리지 않음 (지금 화면 개수는 참고 - 점검 G2)", InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(1), loading: 2 }, "F3-4"), "찾기 화면 안 짝 1개 · 지금 화면 로딩 2개 (실제 기준은 항목을 고른 뒤 누르기 직전에 다시 읽음)")
    && !InStr(R3({ combo: cb("기타_기타", 0), pairs: 1, save: sv(1), loading: 2 }, "F3-4"), "기다림 대상"))
Check("D-3 목록 열림 + 항목 2개 = 서브 / 닫힘 = 돌려 봐야 앎", InStr(R3({ combo: cb("응대중", 1), optCount: 2, pairs: 1, save: sv(1) }, "F3-3"), "[서브 필요 후보] F3-3 [옵션] 처리결과 항목 | 찾기 여럿 2개")
    && InStr(R3({ combo: cb("응대중", 0), pairs: 1, save: sv(1) }, "F3-3"), "[돌려 봐야 앎] F3-3 [옵션] 처리결과 항목 | 찾기 목록을 연 뒤 항목 1개인지"))
Check("D-4 펼침 -1 = 서브", InStr(R3({ combo: cb("응대중", -1), pairs: 1, save: sv(1) }, "F3-2"), "[서브 필요 후보] F3-2 처리결과 콤보 | 찾기 1개 · 누르기 Invoke · 확인 펼침 상태 판정 불가"))
Check("D-5 보기 줄·연필 = 돌려 봐야 앎 / 연필 없음·여럿 = 서브 / [옵션] 비움 = 메인", InStr(R3({ row: R("row"), rowValue: "응대중", pencil: R("p") }, "F3-1"), "[돌려 봐야 앎] F3-1 처리결과 보기 줄·연필 | 찾기 줄·연필 1개씩 · 누르기 Invoke · 확인 누른 뒤 콤보가 열리는지")
    && InStr(R3({ row: R("row"), rowValue: "응대중" }, "F3-1"), "[서브 필요 후보] F3-1 처리결과 보기 줄·연필 | 찾기 연필 못 찾음") && InStr(R3({ row: R("row"), ambiguous: "줄 2개" }, "F3-1"), "찾기 여럿 (줄 2개)")
    && (F3ResultTarget := "", InStr(R3({ row: R("row") }, "F3-1"), "[메인 가능] F3-1 처리결과 보기 줄·연필 | 찾기 [옵션] 처리결과 비어 있음")))
F3ResultTarget := "기타_기타"
Check("D-6 콤보 값 이름 가림", InStr(R3({ combo: cb("홍길동님메모", 0), pairs: 1, save: sv(1) }, "F3-2"), "값 (이름 6자)") && !InStr(R3({ combo: cb("홍길동님메모", 0), pairs: 1, save: sv(1) }, "F3-2"), "홍길동"))
; 7.1.2: '기타_'로 시작하는 값은 바꾸지 않음 (F3SetResult와 같은 판정 F3ResultKept) - 목록에 없는 값은 글자 수만
Check("D-7 보기 값 '기타_…' = 건너뜀 / 편집 모드 '기타_…' = 콤보·항목 누르지 않음", InStr(R3({ row: R("row"), rowValue: "기타_부재", pencil: R("p") }, "F3-1"), "[메인 가능] F3-1 처리결과 보기 줄·연필 | 찾기 줄 1개 · 누르기 이미 (이름 5자) - 건너뜀")
    && InStr(R3({ combo: cb("기타_부재", 0), pairs: 1, save: sv(1) }, "F3-2"), "누르기 이미 (이름 5자) - 누르지 않음")
    && InStr(R3({ combo: cb("기타_부재", 0), pairs: 1, save: sv(1) }, "F3-3"), "[메인 가능] F3-3 [옵션] 처리결과 항목 | 찾기 이미 골라져 있음")
    && InStr(R3({ row: R("row"), rowValue: "기타", pencil: R("p") }, "F3-1"), "누르기 이미 (이름 2자) - 건너뜀")
    && InStr(R3({ row: R("row"), rowValue: "수리접수", pencil: R("p") }, "F3-1"), "누르기 이미 (이름 4자) - 건너뜀")
    && InStr(R3({ row: R("row"), rowValue: "재통화", pencil: R("p") }, "F3-1"), "[돌려 봐야 앎] F3-1"))

; ---------- E) 상태 캐시 다름 ----------
Base()
S.cacheEls := [CE(21, [1, 2, 3, "", 1, 1], [0, 2, 3, "", 1, 0])]
Diag.Start()
t := DiagText()
Check("E-1 E0-3 다름 2 (선택·종합) = 서브, 스위치 되돌림", InStr(t, "[서브 필요 후보] E0-3 상태 캐시 비교 (①) | 찾기 - · 누르기 - · 확인 행 1개 다름 2 (") && InStr(t, "선택 1") && InStr(t, "종합 1") && !UIAHelper.stateCacheOK)

; ---------- G) 스캔 비용 비교 (최적화 묶음 11 - E0-6~10): 못 만듦·빠짐·서랍 창 밖 행·숨김·회차 한도 ----------
Base()
S.wordOk := false, S.lightOk := false, S.r7["r|ct,50032"] := []
Diag.Start()
t := DiagText()
Check("G-1 낱말 조건·가벼운 캐시를 못 만듦 / 서랍 창 못 찾음 = 서브", InStr(t, "[서브 필요 후보] E0-6 이름 조건 비교 (F1-1) | 찾기 - · 누르기 - · 확인 지금 6개 ") && InStr(t, "/ 낱말 조건을 못 만듦 (Windows 10 1809 전) - 지금 조건 유지 (렌더 창 · 3번 가운데)")
    && InStr(t, "[서브 필요 후보] E0-7 가벼운 캐시 (ENG-6) | 찾기 - · 누르기 - · 확인 가벼운 캐시 요청을 못 만듦 - 지금 캐시 유지")
    && InStr(t, "[서브 필요 후보] E0-9 서랍 안에서 찾기 (ENG-2) | 찾기 - · 누르기 - · 확인 '검색 도구' 서랍 창(50032)을 못 찾음")
    && InStr(t, "[서브 필요 후보] E0-10 소프트폰 이름 조건 비교 (F1-1) | 찾기 - · 누르기 - · 확인 지금 6개 ") && InStr(t, "[메인 가능] E0-8 "), LineOf(t, "[서브 필요 후보] E0-6"))
Base()
S.r7["r|word:인입번호"].RemoveAt(2)                          ; 판정에 쓰는 '고객님' 요소가 낱말 조건 결과에서 빠짐
S.r7["dlg|ct,50024,50032"] := [TR(400, 800)]                 ; 서랍 영역 안 행 하나가 서랍 창 아래에 없음 (포털 흉내)
S.soft := 0
Diag.Start()
t := DiagText()
Check("G-2 빠짐 1 = 서브 / 서랍 창 아래에 없는 행 = 서브 / 소프트폰 없음 = 볼 것 없음", InStr(t, "/ 판정에 쓰는 요소 3개 · 빠짐 1 (렌더 창 · 3번 가운데) - 빠지는 요소가 있음 (지금 조건 유지)") && InStr(t, "[서브 필요 후보] E0-6 ")
    && InStr(t, "(목록 행 1개 · 같은 행 1개) (렌더 창 · 3번 가운데) - 서랍 창 아래에 없는 행 1개 (안에서 찾기 못 씀)") && InStr(t, "[서브 필요 후보] E0-9 ")
    && InStr(t, "E0-10 소프트폰 이름 조건 비교 (소프트폰 창 없음·못 읽음)") && !InStr(t, "] E0-10 "), LineOf(t, "[서브 필요 후보] E0-6"))
Base()
S.r7["r|name"] := [NE("저장"), NE("Search", 50004), NE("제목", 50004), NE("내용", 50004), NE("조회")]
S.r7["r|word:인입번호"] := []
S.drawer.isSearchOpen := false
Diag.cmpMs := 0
Diag.Start()
t := DiagText()
Check("G-3 판정 낱말 요소 0개 = 돌려 봐야 앎 / 서랍 닫힘 = 볼 것 없음 / 회차 한도 0 = 1번만", InStr(t, "[돌려 봐야 앎] E0-6 이름 조건 비교 (F1-1) | 찾기 - · 누르기 - · 확인 지금 5개 ")
    && InStr(t, "/ 낱말 조건 0개 ") && InStr(t, "/ 판정에 쓰는 요소 0개 · 빠짐 0 (렌더 창 · 1번) - 판정 낱말이 든 요소 0개") && InStr(t, "E0-9 서랍 안에서 찾기 (서랍이 닫힘)") && !InStr(t, "] E0-9 "), LineOf(t, "[돌려 봐야 앎] E0-6"))
Base()
S.r7["r"] := []                                              ; 렌더 창에 단추 없음 -> 웹 문서 루트 (Scan과 같은 길)
S.r7["d|name"] := S.r7["r|name"], S.r7["d|word:인입번호"] := S.r7["r|word:인입번호"]
Diag.Start()
t := DiagText()
Check("G-4 렌더 창 빔 -> 웹 문서 루트로 잼", InStr(t, "/ 판정에 쓰는 요소 3개 · 빠짐 0 (웹 문서 · 3번 가운데)"), LineOf(t, "[메인 가능] E0-6"))
Check("G-5 개인정보·누르지 않음·줄 머리", !InStr(t, "홍길동") && !InStr(t, "고객님") && !InStr(t, "렌탈해지") && !InStr(t, "1234-5678") && G.realClicks == 0 && G.forbidden == 0 && CheckHeads(t))
; 점검 C2·C4 (2026-10-24): 가벼운 캐시 받기 실패 = 서브('못 읽음') / 서랍 창 찾기 받기 실패 = '못 읽음' ('못 찾음' 아님)
Base()
S.lightArr := 0, S.r7["r|ct,50032"] := 0
Diag.Start()
t := DiagText()
Check("G-6 가벼운 캐시로 못 읽음 = 서브 / 서랍 창 찾기 스캔 못 읽음", InStr(t, "[서브 필요 후보] E0-7 가벼운 캐시 (ENG-6) | 찾기 - · 누르기 - · 확인 가벼운 캐시로 못 읽음 (렌더 창 · 3번 가운데)") && !InStr(t, "[메인 가능] E0-7")
    && InStr(t, "[서브 필요 후보] E0-9 서랍 안에서 찾기 (ENG-2) | 찾기 - · 누르기 - · 확인 서랍 창(50032) 찾기 스캔을 못 읽음 (다시 점검)") && !InStr(t, "서랍 창(50032)을 못 찾음"), LineOf(t, "[서브 필요 후보] E0-7"))
Base()
S.lightArr := [NE("저장")]
Diag.Start()
t := DiagText()
Check("G-7 가벼운 캐시 개수 다름 = 돌려 봐야 앎", RegExMatch(t, "\[돌려 봐야 앎\] E0-7 가벼운 캐시 \(ENG-6\) \| 찾기 - · 누르기 - · 확인 이름 있는 요소: 지금 캐시\(이름·종류·클래스·화면밖·영역\) 6개 \d+ms / 가벼운 캐시\(이름·종류·화면밖\) 1개 \d+ms \(렌더 창 · 3번 가운데\) - 개수 다름 \(화면이 바뀜 - 다시\)"), LineOf(t, "[돌려 봐야 앎] E0-7"))
; 점검 C3: E0-6이 시간 한도로 빠지면 E0-7도 '[읽기 실패]' 한 줄
Base()
Diag.lines := [], Diag.cnt := Map(), Diag.hid := "", Diag.t0 := A_TickCount, Diag.maxMs := 0
Diag.NameCmp("E0-6", "이름 조건 비교 (F1-1)", { root: "r" }, "렌더 창", Diag.F1Words, true)
j := DiagLines()
Check("G-8 E0-6 시간 한도 -> E0-7도 읽기 실패 한 줄", InStr(j, "[읽기 실패] E0-6 이름 조건 비교 (F1-1) | 시간 한도") && InStr(j, "[읽기 실패] E0-7 가벼운 캐시 (ENG-6) | 시간 한도") && Diag.N("읽기 실패") == 2, j)
; 점검 C1: 비교 줄 한도는 아직 한도 안일 때만 '지금 + costMs'로 늘리고 끝나면 되돌림 (넘겼으면 그대로)
Base()
costRunDesc := Diag.GetOwnPropDesc("CostRun")
Diag.DefineProp("CostRun", { Call: (this, mm, ss) => (G.seenMax := this.maxMs) })
Diag.t0 := A_TickCount - 9000, Diag.maxMs := 10000
Diag.Cost({ hwnd: 0, n: -1 }, 0)
in1 := G.seenMax, out1 := Diag.maxMs
Diag.t0 := A_TickCount - 11000, Diag.maxMs := 10000
Diag.Cost({ hwnd: 0, n: -1 }, 0)
in2 := G.seenMax, out2 := Diag.maxMs
Diag.DefineProp("CostRun", costRunDesc)
Check("G-9 한도 안(9초) -> 약 15초로 늘림 / 넘김(11초) -> 10초 그대로 / 끝나면 10초", in1 >= 14900 && in1 <= 15600 && out1 == 10000 && in2 == 10000 && out2 == 10000, in1 " " out1 " " in2 " " out2)

; ---------- F) 시간 한도 ----------
Base()
Diag.maxMs := 0
t0 := A_TickCount
Diag.Start()
t := DiagText()
Check("F-1 시간 한도 0 -> '읽기 실패 - 시간 한도' + 파일은 씀 / 비교 줄(E0-6~10)도 늘리지 않고 읽기 실패 (점검 C1)", InStr(t, "[읽기 실패] F1 상담 창 화면 읽기 | 시간 한도 0ms를 넘어 건너뜀") && (A_TickCount - t0) < 3000
    && InStr(t, "[읽기 실패] E0-6~9 스캔 비용 비교 | 시간 한도 0ms를 넘어 건너뜀") && !RegExMatch(t, "\[(메인 가능|서브 필요 후보|돌려 봐야 앎)\] E0-([6-9]|10) "), LineOf(t, "[읽기 실패] E0-6"))

try DirDelete(LogDir, true)
P("t8_diag: 통과 " PassN " / 실패 " FailN)
ExitApp(FailN ? 1 : 0)

#NoTrayIcon
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(OnErr)
OnErr(e, mode) {
    FileAppend("UNCAUGHT " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [7단계 흉내 실행] design_f3 f3_mock.ahk 63개를 실제 v7 블록(make_t7.ps1 -> t7_blocks.ahk)으로 다시 + Q9 (나)·B1 멈춤 도우미 인자 확인
;  - 화면·키·클립보드 없음 (Send·클립보드·FlowScan·UIAHelper·SafeClick·StopMacro·StopRecord는 가짜)
;  - f3_mock과 다른 점: FocusOn 가짜 대신 실제 WaitFocus·FocusCheck (가짜 UIAHelper.GetFocused - 값 안 읽는 호출 = 커서 확인 / 값 읽는 호출 = 빈 칸 확인)
;    / HaltMacro·RecordErrorFile 대신 StopMacro·StopRecord(WARN) 가짜 (멈춤은 EndMacro '중단 - 이유'까지)
#Include t7_blocks.ahk

global IsMacroRunning := true, SendTitleText := "", SendMsgProblem := "", SendContentText := "고객님 안녕하세요`n본문", CurrentProductGroup := ""
global Step4ClipBakText := "", Step4ClipBakAll := "", BgStopNote := "", F3ResultTarget := "기타_기타", WaitScale := 0.02, MacroStep := ""
global FakeClipboard := "원래", Configs := { Send: { Load: (*) => 0 } }
global G := {}, passN := 0, failN := 0

Out(t) => FileAppend(t "`n", "*", "UTF-8")
Check(name, cond) {
    global passN, failN
    if (cond)
        passN++
    else {
        failN++
        Out("FAIL " name)
    }
}
Joined(arr) {
    s := ""
    for v in arr
        s .= (A_Index > 1 ? "," : "") v
    return s
}
HasLog(sub) {
    global G
    for l in G.logs
        if InStr(l, sub)
            return true
    return false
}
LastTip() {
    global G
    return G.tips.Length ? G.tips[G.tips.Length] : ""
}
ResetMock() {
    global G, IsMacroRunning, BgStopNote, Step4ClipBakText, Step4ClipBakAll, FakeClipboard, F3ResultTarget, SendMsgProblem, SendTitleText
    G := { RQ: [], SQ: [], BQ: [], XQ: [], FQ: [], GQ: [{ n: "내용", v: "", ct: 50004 }], PR: 1, clicks: [], clickFail: Map(), logs: [], tips: []
         , halt: [], recs: [], recKinds: [], ends: [], resets: 0, restores: 0, restoreOk: true, sends: [], sendTexts: 0, optNames: []
         , rCount: 0, sCount: 0, bCount: 0, xCount: 0, pastes: 0, pasteArgs: "", throwAt: "", emergClear: false, recOpen: 0, clipOk: true, tabSel: 0
         , btnArgs: [], lastScan: 0, xFromOk: true }
    IsMacroRunning := true, BgStopNote := "", Step4ClipBakText := "", Step4ClipBakAll := ""
    FakeClipboard := "원래", F3ResultTarget := "기타_기타", SendMsgProblem := "", SendTitleText := "[LG전자] 고객님, 안녕하세요."
}
Pop(q) {   ; 앞에서 꺼냄 - 마지막 1개는 계속 돌려줌
    if (q.Length == 0)
        return 0
    return (q.Length > 1) ? q.RemoveAt(1) : q[1]
}

; ---- 가짜 화면 값 ----
E(name, x := 100, y := 300, w := 300, h := 30) => { name: name, x: x, y: y, w: w, h: h, cx: x + w // 2, cy: y + h // 2, ref: {} }
C(value, expanded := -1) {
    c := E("combo"), c.value := value, c.expanded := expanded
    return c
}
Sv(enabled := 1) {
    s := E("save"), s.enabled := enabled
    return s
}
Merge(base, p) {
    if IsObject(p)
        for k, v in p.OwnProps()
            base.%k% := v
    return base
}
RF(p := 0) => Merge({ ok: true, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: "" }, p)
SM(p := 0) => Merge({ titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, drawerRc: 0, sendBtn: 0, sendBtnCount: 0 }, p)
TT(text) {
    x := E("title", 100, 500, 400, 30), x.text := text, x.hasText := (Trim(text) != "")
    return x
}
BB(has) {
    x := E("body", 100, 560, 400, 90), x.hasText := has
    return x
}
Btn(en) {
    x := E("send", 700, 650, 71, 33), x.enabled := en
    return x
}
View() => RF({ row: E("row"), rowValue: "응대중", pencil: E("pencil") })
EditM() => RF({ combo: C("응대중"), pairs: 1, save: Sv() })
Pick() => RF({ combo: C("응대중", 1), opt: E("opt"), optCount: 1 })
ValOk(v := "기타_기타") => RF({ combo: C(v), pairs: 1, save: Sv() })
Saved(v := "기타_기타") => RF({ row: E("row"), rowValue: v })

; ---- 가짜 화면 읽기 (실제 이름 FlowScan -> FakeScan) ----
class FakeScan {
    static ScanResultField(hwnd, optName := "", wantExpand := false) {
        global G
        G.rCount++
        if (optName != "")
            G.optNames.Push(optName)
        if (G.throwAt == "result")
            throw Error("mock throw")
        return Pop(G.RQ)
    }
    static ScanSendMessageTab(hwnd, minY := 200, tabMinY := 0, wantSend := false, wantBtn := -1) {
        global G
        if (wantSend) {
            G.bCount++
            G.btnArgs.Push(wantBtn)   ; 최적화 F3-4: 보내기 전 확인 -1(단추 받음) / 보낸 뒤 확인 false(0)
            return Pop(G.BQ)
        }
        G.sCount++
        G.lastScan := Pop(G.SQ)
        return G.lastScan
    }
    static ScrollSendIntoView(hwnd, s, minY, tabMinY, &err := "") {
        global G
        G.xCount++
        if (s != G.lastScan)   ; 최적화 F3-3: 끌어오기는 바로 전 읽기 결과로 고름 (다시 읽지 않음)
            G.xFromOk := false
        x := Pop(G.XQ)
        err := IsObject(x) ? x.err : ""
        return IsObject(x) ? x.what : ""
    }
    static IsRecommendModalOpen(h) {
        global G
        return G.recOpen
    }
}
class UIAHelper {
    ; 값 안 읽는 호출(FocusCheck) = 커서 확인: FQ가 있으면 그것(0 = 판정 불가), 없으면 마지막으로 누른 칸
    ; 값 읽는 호출(F3Run BodyEmpty) = 빈 칸 확인: GQ
    static GetFocused(&n, &v, wantValue := true, &ct := 0, &nameOk := false) {
        nameOk := true   ; (점검 A5 2026-10-24 공통: GetFocused에 이름 읽기 성공 표시가 더해짐 - 가짜는 늘 성공)
        global G
        n := "", v := "", ct := 0
        if (wantValue) {
            fx := Pop(G.GQ)
        } else if (G.FQ.Length) {
            fx := Pop(G.FQ)
        } else {
            last := G.clicks.Length ? G.clicks[G.clicks.Length] : ""
            fx := (last == "title") ? { n: "제목", v: "", ct: 50004 } : (last == "body") ? { n: "내용", v: "", ct: 50004 } : 0
        }
        if !IsObject(fx)
            return false
        n := fx.n, v := fx.v, ct := fx.ct
        return true
    }
    static NameShown(n, lab := -1, hit := "") => (n == "제목" || n == "내용" || n == "처리내용") ? n : "(이름 " StrLen(n) "자)"
    static GetSelectedState(el) {   ; 점검 X1: '발송업무' 탭 선택 상태 (G.tabSel - 기본 0 = 선택 안 됨)
        global G
        return G.tabSel
    }
}

; ---- 가짜 공통 함수 ----
CanStartMacro(q := false) => true
BeginMacro(name, keep := false) {
    global IsMacroRunning, BgStopNote
    IsMacroRunning := true, BgStopNote := ""
}
EndMacro(result := "") {
    global G, IsMacroRunning
    if (IsMacroRunning)
        G.ends.Push(result)
    IsMacroRunning := false
}
ShowSendOptionMenu() => 0
GetTargetChromeHwnd() => 1
ActivateWin(h, t := 1.5) => true
StopRecommendWatcher() => 0
ReleaseModifiers(w := 50, a := false) => 0
Tip(t, ms := 0) {
    global G
    G.tips.Push(t)
}
Log(t, raw := "") {
    global G
    G.logs.Push(t)
}
SafeClick(t, post := 50, x := 0, y := 0) {
    global G, Step4ClipBakAll, Step4ClipBakText
    nm := IsObject(t) ? t.name : "?"
    G.clicks.Push(nm)
    if G.clickFail.Has(nm) {
        if (G.emergClear)   ; 비상 중지가 클립보드를 먼저 되돌리고 백업을 비운 경우 흉내
            Step4ClipBakAll := "", Step4ClipBakText := ""
        return false
    }
    return true
}
PasteAndConfirm(t, m := 350, p := true, k := false) {
    global G
    G.pastes++
    G.pasteArgs := m "," p "," k
    return G.PR
}
SafeRestoreClipboard(a, t) {
    global G
    G.restores++
    return G.restoreOk
}
; 멈춤 도우미 흉내 (design_review B1 - F3Finish가 넘기는 인자 그대로 받음)
StopMacro(reason, opt := 0) {
    global G, IsMacroRunning
    if (!IsMacroRunning && OptGet(opt, "run", "") == "")
        return ""
    els := OptGet(opt, "els", 0)
    G.halt.Push({ stage: OptGet(opt, "step", ""), why: reason, done: OptGet(opt, "done", ""), tail: OptGet(opt, "tip", ""), hasHint: IsObject(els), els: els })
    if (IsMacroRunning)
        EndMacro(OptGet(opt, "result", "중단 - " reason))
    return "오류_test.log"
}
StopRecord(reason, opt := 0) {
    global G
    G.recs.Push(OptGet(opt, "step", "") "|" reason)
    G.recKinds.Push(OptGet(opt, "kind", "STOP"))
    return "오류_test.log"
}
ResetSessionVariables() {
    global G
    G.resets++
}
GetWinRect(h) => [0, 0, 1200, 900]
FakeSend(k) {
    global G
    G.sends.Push(k)
}
FakeSendText(t) {
    global G
    G.sendTexts++
}
FakeClipboardAll(*) => { Size: 3, mock: true }
FakeClipWait(s := 1) {
    global G
    return G.clipOk
}

; ======================= 시험 (f3_mock.ahk와 같은 경우) =======================
TestSetResult() {
    global G, F3ResultTarget, BgStopNote
    ResetMock(), F3ResultTarget := ""
    r := F3SetResult(1)
    Check("T1 설정 비움 = 건너뜀", r.act == "off" && G.rCount == 0)
    ResetMock(), G.RQ := [Saved()]
    r := F3SetResult(1)
    Check("T2 이미 그 값", r.act == "ok" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [RF({ ok: false })]
    r := F3SetResult(1)
    Check("T3 읽기 실패 = 경고", r.act == "warn" && G.clicks.Length == 0 && InStr(r.warn, "화면 읽기 실패"))
    ResetMock(), G.RQ := [RF({ recModal: true })]
    r := F3SetResult(1)
    Check("T4 처음 추천 창 = 멈춤", r.act == "stop" && r.done == "" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [RF({ ambiguous: "줄 2개" })]
    r := F3SetResult(1)
    Check("T5 처음 여럿 = 경고", r.act == "warn" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: "응대중" })]
    r := F3SetResult(1)
    Check("T6 연필 없음 = 경고", r.act == "warn" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [View()]
    r := F3SetResult(1)
    Check("T7 편집 칸 안 열림 = 멈춤", r.act == "stop" && InStr(r.why, "편집 칸 안 열림") && InStr(r.done, "편집 모드") && Joined(G.clicks) == "pencil")
    ResetMock(), G.RQ := [View(), RF({ ambiguous: "콤보 2개" })]
    r := F3SetResult(1)
    Check("T8 연필 뒤 여럿 = 멈춤", r.act == "stop" && InStr(r.why, "여럿"))
    ResetMock(), G.RQ := [View(), EditM(), RF({ combo: C("응대중", 1), optCount: 0 })]
    r := F3SetResult(1)
    Check("T9 항목 못 찾음 = 멈춤", r.act == "stop" && InStr(r.why, "못 찾음") && Joined(G.clicks) == "pencil,combo")
    ResetMock(), G.RQ := [View(), EditM(), RF({ combo: C("응대중", 1), optCount: 2 })]
    r := F3SetResult(1)
    Check("T10 항목 여럿 = 멈춤", r.act == "stop" && InStr(r.why, "2개(여럿"))
    ResetMock(), G.RQ := [View(), EditM(), Pick(), EditM()]
    r := F3SetResult(1)
    Check("T11 값 안 바뀜 = 멈춤", r.act == "stop" && InStr(r.why, "값이 안 바뀜") && Joined(G.clicks) == "pencil,combo,opt")
    ResetMock(), G.RQ := [View(), EditM(), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T12 저장 확인", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save" && BgStopNote == "" && HasLog("저장 확인"))
    ResetMock(), G.RQ := [View(), EditM(), Pick(), ValOk()]
    r := F3SetResult(1)
    Check("T13 저장 확인 안 됨 = 계속, 다시 안 누름", r.act == "unconf" && r.HasOwnProp("rec") && Joined(G.clicks) == "pencil,combo,opt,save")
    for p in [0, 2] {
        ResetMock(), G.RQ := [View(), EditM(), Pick(), RF({ combo: C("기타_기타"), pairs: p, save: p ? Sv() : 0 })]
        r := F3SetResult(1)
        Check("T14 짝 " p "개 = 멈춤", r.act == "stop" && !InStr(Joined(G.clicks), "save"))
    }
    ResetMock(), G.RQ := [View(), EditM(), Pick(), RF({ combo: C("기타_기타"), pairs: 1, save: Sv(0) })]
    r := F3SetResult(1)
    Check("T14 사용 불가 = 멈춤", r.act == "stop" && InStr(r.why, "사용 불가"))
    ResetMock(), G.RQ := [RF({ combo: C("기타_기타"), pairs: 0 })]
    r := F3SetResult(1)
    Check("T15a 처음부터 편집 + 값 같음 + 짝 없음 = 경고", r.act == "warn" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T15b 처음부터 편집 + 값 같음 = [저장]만", r.act == "ok" && Joined(G.clicks) == "save")
    ResetMock(), G.RQ := [View()], G.clickFail["pencil"] := true
    r := F3SetResult(1)
    Check("T16 누르기 못 함", r.act == "handled")
    ResetMock(), G.RQ := [View(), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("T17 연필 뒤 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "추천 창") && InStr(r.done, "편집 모드"))
    ResetMock(), F3ResultTarget := "재통화", G.RQ := [View(), EditM(), Pick(), ValOk("재통화"), Saved("재통화")]
    r := F3SetResult(1)
    Check("T18 이름 바꿈 = 그 이름으로 고름", r.act == "ok" && G.optNames.Length >= 1 && G.optNames[1] == "재통화")
    ResetMock(), G.RQ := [View(), EditM(), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("T19 목록 뒤 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "목록 연 뒤"))
}

TestFind() {
    global G
    T := E("title", 100, 500, 400, 30), B := E("body", 100, 560, 400, 90), TB := E("tab", 100, 450, 80, 30)
    ResetMock(), G.SQ := [SM({ titleEdit: T, bodyEdit: B })]
    r := F3FindSendFields(1)
    Check("U1 다 보임", r.act == "ok" && G.clicks.Length == 0 && G.xCount == 0)
    ResetMock(), G.SQ := [SM({ recModal: true })]
    r := F3FindSendFields(1)
    Check("U2 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "추천 창"))
    ResetMock(), G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB })], G.XQ := [{ what: "", err: "" }]
    r := F3FindSendFields(1)
    Check("U3 탭만 -> 끌어오기 시도 + 탭 누름", r.act == "ok" && Joined(G.clicks) == "tab" && G.xCount == 1)
    ResetMock(), G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, sendTab: TB }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB })]
    G.XQ := [{ what: "", err: "" }, { what: "패널", err: "" }]
    r := F3FindSendFields(1)
    Check("U4 탭 뒤 한 번 더 끌어오기", r.act == "ok" && Joined(G.clicks) == "tab" && G.xCount == 2)
    Check("U4b 끌어오기 2번 모두 바로 전 읽기 결과로 고름 (최적화 F3-3 - 다시 읽지 않음)", G.xFromOk && G.sCount == 3)
    ResetMock(), G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, sendTab: TB })], G.XQ := [{ what: "", err: "" }, { what: "", err: "스크롤 요청 미지원" }]
    r := F3FindSendFields(1)
    Check("U5 스크롤 못 함 + 두 칸 안 보임 -> 내용 칸 못 찾음 멈춤", r.act == "stop" && InStr(r.why, "'내용' 칸 못 찾음") && InStr(r.why, "스크롤 요청 미지원") && Joined(G.clicks) == "tab")
    ; Q9 (나): 스크롤 요청을 못 해도 '제목' 칸이 보이면 두 칸이 보일 때까지 기다림 -> 내용 칸이 늦게 그려져도 진행
    ResetMock(), G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, sendTab: TB }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB })]
    G.XQ := [{ what: "", err: "" }, { what: "", err: "스크롤 요청 미지원" }]
    r := F3FindSendFields(1)
    Check("U5b Q9 스크롤 못 함 -> 두 칸 대기 뒤 진행", r.act == "ok" && Joined(G.clicks) == "tab" && G.xCount == 2)
    ResetMock(), G.SQ := [SM({ sendTab: TB })], G.XQ := [{ what: "", err: "" }]
    r := F3FindSendFields(1)
    Check("U6 탭 다시 안 누름 -> 제목 칸 못 찾음", r.act == "stop" && InStr(r.why, "'제목' 칸 못 찾음") && Joined(G.clicks) == "tab")
    ResetMock(), G.SQ := [SM({ titleEdit: T, bodyEdit: B, drawerRc: { x: 150, y: 480, w: 840, h: 480 } })]
    r := F3FindSendFields(1)
    Check("U7 서랍 가림 = 멈춤", r.act == "stop" && InStr(r.why, "서랍"))
    ResetMock(), G.SQ := [SM({ titleEdit: T }), SM({ titleEdit: T, bodyEdit: B })], G.XQ := [{ what: "내용 칸", err: "" }]
    r := F3FindSendFields(1)
    Check("U8 화면 밖 칸 끌어오기", r.act == "ok" && G.clicks.Length == 0 && G.xCount == 1 && HasLog("보이도록 스크롤"))
    Check("U8b 끌어오기는 첫 읽기 결과로 (최적화 F3-3)", G.xFromOk)
    same := true, d := 0
    InDrawer6(x, y) => (d && x >= d.x && x <= d.x + d.w && y >= d.y && y <= d.y + d.h)
    Loop 3000 {
        t := E("t", Random(0, 900), Random(150, 800), Random(101, 600), Random(1, 120))
        b := E("b", Random(0, 900), Random(150, 800), Random(101, 600), Random(1, 200))
        d := { x: Random(0, 900), y: Random(0, 800), w: Random(1, 900), h: Random(1, 600) }
        mine := F3DrawerCovers({ titleEdit: t, bodyEdit: b, drawerRc: d })
        v6 := InDrawer6(t.x + Min(120, t.w // 2), t.cy) || InDrawer6(b.x + Min(120, b.w // 2), b.y + Min(45, b.h // 2))
        if (!!mine != !!v6) {
            same := false
            break
        }
    }
    Check("U9 서랍 판정 v6와 같음", same)
    ; 점검 X1: '발송업무' 탭이 이미 선택(1)이면 누르지 않고 '제목' 칸 대기 -> 진행 / 판정 불가(-1)면 지금처럼 누름
    ResetMock(), G.tabSel := 1, G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB })], G.XQ := [{ what: "", err: "" }]
    r := F3FindSendFields(1)
    Check("U10 X1 탭 이미 선택 -> 누르지 않고 진행", r.act == "ok" && G.clicks.Length == 0 && HasLog("이미 선택됨"))
    ResetMock(), G.tabSel := -1, G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB })], G.XQ := [{ what: "", err: "" }]
    r := F3FindSendFields(1)
    Check("U11 X1 탭 선택 판정 불가 -> 지금처럼 누름", r.act == "ok" && Joined(G.clicks) == "tab")
    ResetMock(), G.tabSel := 1, G.SQ := [SM({ sendTab: TB })], G.XQ := [{ what: "", err: "" }]
    r := F3FindSendFields(1)
    Check("U12 X1 탭 이미 선택인데 칸 안 보임 -> 누르지 않고 '제목' 칸 못 찾음 멈춤", r.act == "stop" && InStr(r.why, "'제목' 칸 못 찾음") && G.clicks.Length == 0 && G.xCount == 2)
}

TestSend() {
    global G, SendTitleText, BgStopNote
    OkScan() => SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtn: Btn(1), sendBtnCount: 1 })
    Emptied() => SM({ titleEdit: TT(""), bodyEdit: BB(false) })
    ResetMock(), SendTitleText := ""
    r := F3PressSend(1, 200, 185)
    Check("V1 제목 설정 빔 = 멈춤", r.act == "stop" && G.bCount == 0)
    ResetMock(), G.BQ := [SM({ recModal: true })]
    r := F3PressSend(1, 200, 185)
    Check("V2a 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "추천 창") && G.clicks.Length == 0)
    ResetMock(), G.BQ := [SM({ bodyEdit: BB(true), sendBtn: Btn(1), sendBtnCount: 1 })]
    r := F3PressSend(1, 200, 185)
    Check("V2b 칸 못 찾음 = 멈춤", r.act == "stop" && InStr(r.why, "다시 찾지 못해"))
    ResetMock(), G.BQ := [SM({ titleEdit: TT("다른 제목"), bodyEdit: BB(true), sendBtn: Btn(1), sendBtnCount: 1 })]
    r := F3PressSend(1, 200, 185)
    Check("V2c 제목 다름 = 멈춤", r.act == "stop" && InStr(r.why, "달라"))
    ResetMock(), G.BQ := [SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(false), sendBtn: Btn(1), sendBtnCount: 1 })]
    r := F3PressSend(1, 200, 185)
    Check("V2d 내용 빔 = 멈춤", r.act == "stop" && InStr(r.why, "비어 있어"))
    ResetMock(), G.BQ := [SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtnCount: 0 })]
    r := F3PressSend(1, 200, 185)
    Check("V2e 단추 없음 = 멈춤", r.act == "stop" && InStr(r.why, "못 찾음"))
    ResetMock(), G.BQ := [SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtnCount: 2 })]
    r := F3PressSend(1, 200, 185)
    Check("V2e 단추 여럿 = 멈춤", r.act == "stop" && InStr(r.why, "2개(여럿)"))
    ResetMock(), G.BQ := [SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtn: Btn(0), sendBtnCount: 1 })]
    r := F3PressSend(1, 200, 185)
    Check("V2f 사용 불가 = 멈춤", r.act == "stop" && InStr(r.why, "사용 불가") && G.clicks.Length == 0)
    ResetMock(), G.BQ := [OkScan(), Emptied()]
    r := F3PressSend(1, 200, 185)
    Check("V3 발송 확인", r.act == "sent" && Joined(G.clicks) == "send" && BgStopNote != "" && HasLog("보내기 누름") && HasLog("발송 확인"))
    Check("V3b 보내기 전 확인은 단추 받음(-1) / 보낸 뒤 확인은 안 받음(0) (최적화 F3-4)", Joined(G.btnArgs) == "-1,0")
    ResetMock(), G.BQ := [OkScan()]
    r := F3PressSend(1, 200, 185)
    Check("V4 발송 확인 안 됨 = 다시 안 누름", r.act == "unconf" && Joined(G.clicks) == "send")
    ResetMock(), G.BQ := [OkScan()], G.clickFail["send"] := true
    r := F3PressSend(1, 200, 185)
    Check("V5 누르기 못 함", r.act == "handled")
}

TestE2E() {
    global G, SendMsgProblem, F3ResultTarget
    T := E("title", 100, 500, 400, 30), B := E("body", 100, 560, 400, 90)
    Both() => SM({ titleEdit: T, bodyEdit: B })
    OkScan() => SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtn: Btn(1), sendBtnCount: 1 })
    Emptied() => SM({ titleEdit: TT(""), bodyEdit: BB(false) })
    ResOK() => [View(), EditM(), Pick(), ValOk(), Saved()]

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E1 [F1] 완료", Joined(G.ends) == "완료" && InStr(LastTip(), "완료!") && G.restores == 1 && G.sends.Length == 2 && G.sendTexts == 1 && G.pastes == 1 && G.halt.Length == 0)
    Check("E1b 붙여넣기 인자 (100, 붙이기 전 읽기 생략, 빈 칸 확인함 - B5)", G.pasteArgs == "100,0,1")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E2 [F3] 보내기 + 변수삭제", Joined(G.ends) == "완료" && G.resets == 1 && InStr(LastTip(), "보내기") && InStr(LastTip(), "변수삭제"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.FQ := [0]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E3 D1 제목 커서 판정 불가 = 멈춤 (키 0개)", G.halt.Length == 1 && G.halt[1].stage == "제목 입력" && InStr(G.halt[1].why, "판정 불가") && G.sends.Length == 0 && G.restores == 1
        && Joined(G.ends) == "중단 - " G.halt[1].why && G.halt[1].hasHint && G.halt[1].els.cts[1] == 50004)
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.FQ := [{ n: "처리내용", v: "", ct: 50004 }]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E3b D1 제목 커서 다른 칸 = 멈춤 (이유에 라벨)", G.halt.Length == 1 && InStr(G.halt[1].why, "다른 요소") && InStr(G.halt[1].why, "처리내용") && G.sends.Length == 0)

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.GQ := [{ n: "내용", v: "남은 글", ct: 50004 }]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E4 빈 칸 확인 안 됨 = 멈춤, 붙여넣기 안 함", G.halt.Length == 1 && InStr(G.halt[1].why, "비운 것을") && G.sendTexts == 1 && G.pastes == 0 && G.halt[1].done == "제목만 입력됨")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.PR := 0
    ExecuteStep4_SendMessage(false, false, false)
    Check("E5 [F1] 붙여넣기 확인 안 됨 = 멈춤 (Q8)", G.halt.Length == 1 && InStr(G.halt[1].why, "붙여넣기 확인 안 됨") && Joined(G.ends) == "중단 - 내용 붙여넣기 확인 안 됨")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.PR := -1
    ExecuteStep4_SendMessage(false, false, false)
    Check("E6 [F1] 붙여넣기 -1 = 완료(확인 안 됨)", Joined(G.ends) == "완료(확인 안 됨)" && G.recs.Length == 1 && Joined(G.recKinds) == "WARN" && InStr(LastTip(), "확인하지 못했습니다"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.PR := -1
    ExecuteStep4_SendMessage(false, true, true)
    Check("E7 [F3] 붙여넣기 -1 = 보내기 안 누름 멈춤", G.halt.Length == 1 && G.halt[1].stage == "보내기" && G.bCount == 0)

    ResetMock(), SendMsgProblem := "옵션 줄"
    ExecuteStep4_SendMessage(false, false, false)
    Check("E8 발송문구 섞임 = 시작 멈춤", G.halt.Length == 1 && G.halt[1].stage == "시작" && G.restores == 0 && G.rCount == 0 && !G.halt[1].hasHint)

    ResetMock(), G.RQ := [View(), EditM(), Pick(), ValOk()], G.SQ := [Both()], G.BQ := [OkScan()]
    ExecuteStep4_SendMessage(true, true, true)
    Check("E9 처리결과·보내기 둘 다 확인 안 됨", Joined(G.ends) == "완료(확인 안 됨)" && G.recs.Length == 2 && G.resets == 0 && Joined(G.recKinds) == "WARN,WARN"
        && InStr(LastTip(), "'보내기'를 눌렀지만") && InStr(LastTip(), "처리결과 [저장]") && InStr(LastTip(), "오류_test.log"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.restoreOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E10a 클립보드 복원 실패 안내(완료)", InStr(LastTip(), "클립보드") && HasLog("CLIP"))
    ResetMock(), G.RQ := ResOK(), G.SQ := [SM({ recModal: true })], G.restoreOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E10b 클립보드 복원 실패 안내(멈춤)", G.halt.Length == 1 && InStr(G.halt[1].tail, "클립보드"))

    ResetMock(), G.throwAt := "result"
    try ExecuteStep4_SendMessage(false, false, false)
    Check("E11 예외 = 클립보드만 되돌리고 EndMacro", G.restores == 1 && Joined(G.ends) == "중단 - 오류" && G.halt.Length == 0)

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clickFail["title"] := true
    ExecuteStep4_SendMessage(false, false, false)
    Check("E12a 누르기 못 함 = 끝 정리 없음", G.ends.Length == 0 && G.halt.Length == 0 && G.restores == 1)
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clickFail["title"] := true, G.emergClear := true
    ExecuteStep4_SendMessage(false, false, false)
    Check("E12b 비상 중지가 이미 되돌림 = 다시 안 되돌림 (B15)", G.restores == 0)

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.recOpen := 1
    ExecuteStep4_SendMessage(false, false, false)
    Check("E13 내용 전 추천 창 = 멈춤(제목만)", G.halt.Length == 1 && InStr(G.halt[1].why, "추천 창이 뜸") && G.sendTexts == 1 && G.pastes == 0)

    ResetMock(), F3ResultTarget := "", G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E14 처리결과 끔 = 처리결과 읽기 없이 완료", Joined(G.ends) == "완료" && G.rCount == 0 && HasLog("건너뜀"))

    ResetMock(), G.RQ := [View()], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E15 처리결과 연필 뒤 막힘 = F3 멈춤(입력 안 함)", G.halt.Length == 1 && G.halt[1].stage == "처리결과" && G.sendTexts == 0 && InStr(G.halt[1].done, "편집 모드"))

    ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: "응대중" })], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E16 처리결과 칸 못 찾음 = 경고 들고 완료", Joined(G.ends) == "완료" && InStr(LastTip(), "처리결과를 '기타_기타'로 저장하지 못했습니다"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clipOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E17 클립보드에 내용 못 넣음 = 붙이지 않고 멈춤 (f3 15장 4)", G.halt.Length == 1 && InStr(G.halt[1].why, "클립보드에 내용을 넣지 못함") && G.pastes == 0)

    ; 점검 C2: 처리결과 [저장] 확인 안 됨(unconf) 뒤 발송업무 단계에서 멈추면 그 사실이 멈춤의 '이미 끝난 일'에 (WARN 파일은 따로 안 씀 - 멈춤 파일 하나)
    ResetMock(), G.RQ := [View(), EditM(), Pick(), ValOk()], G.SQ := [Both()], G.FQ := [0]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E18 C2 처리결과 확인 안 됨 뒤 제목 D1 멈춤 -> '이미 끝난 일'에 [저장] 누름", G.halt.Length == 1 && G.halt[1].stage == "제목 입력"
        && InStr(G.halt[1].done, "처리결과 - [저장] 누름 -> 저장 확인 안 됨") && InStr(G.halt[1].done, "1번 누름") && InStr(G.halt[1].tail, "1번 누름") && G.recs.Length == 0)
    ResetMock(), G.RQ := [View(), EditM(), Pick(), ValOk()], G.SQ := [SM({})]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E18b C2 처리결과 확인 안 됨 뒤 칸 못 찾음 멈춤 -> '이미 끝난 일'에 [저장] 누름", G.halt.Length == 1 && G.halt[1].stage == "발송업무" && InStr(G.halt[1].done, "[저장] 누름 -> 저장 확인 안 됨"))
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.FQ := [0]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E18c 처리결과 정상 뒤 멈춤 -> '이미 끝난 일'에 처리결과 없음", G.halt.Length == 1 && !InStr(G.halt[1].done, "처리결과"))
}

TestFinishTiming() {
    global G
    ResetMock(), G.ends := []
    t0 := A_TickCount
    F3Finish({ clip: false, paste: 1, warn: "", recs: [] }, { act: "done", sent: false, reset: false, unconfSend: false })
    d1 := A_TickCount - t0
    ResetMock()
    t0 := A_TickCount
    F3Finish({ clip: false, paste: -1, warn: "", recs: [] }, { act: "done", sent: false, reset: false, unconfSend: false })
    d2 := A_TickCount - t0
    ResetMock()
    t0 := A_TickCount
    F3Finish({ clip: false, paste: "", warn: "", recs: [] }, F3Stop("시작", "x"))
    d3 := A_TickCount - t0
    Check("W1 붙여넣기 확인(1) = 기다리지 않음 (" d1 "ms)", d1 < 100)
    Check("W2 -1 = 0.15초 (" d2 "ms)", d2 >= 140)
    Check("W3 ^v 안 보냄 = 기다리지 않음 (" d3 "ms)", d3 < 100)
}

TestSetResult()
TestFind()
TestSend()
TestE2E()
TestFinishTiming()
Out("PASS " passN " / FAIL " failN)
ExitApp(failN ? 1 : 0)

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
#Include 생성\t7_blocks.ahk

global IsMacroRunning := true, SendTitleText := "", SendContentText := "고객님 안녕하세요`n본문", CurrentProductGroup := ""
global AgentName := "김드린", PayLineText := "{제품군} 납부방법 변경 완료 하였습니다."   ; 0.6.0 [옵션] 상담사·납부방법줄
global Step4ClipBakText := "", Step4ClipBakAll := "", BgStopNote := "", F3ResultTarget := "기타_기타", WaitScale := 0.02, MacroStep := ""
global FakeClipboard := "원래"   ; (0.6.0 전반 점검 A1: F3가 Configs.Send.Load()를 더 부르지 않아 그 흉내를 뺌)
global G := {}, passN := 0, failN := 0

Out(t) => FileAppend(t "`n", "*", "UTF-8")
Check(name, cond, info := "") {   ; (7.4.1: 실패 때 받은 값 info)
    global passN, failN
    if (cond)
        passN++
    else {
        failN++
        Out("FAIL " name ((info != "") ? " | " info : ""))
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
    global G, IsMacroRunning, BgStopNote, Step4ClipBakText, Step4ClipBakAll, FakeClipboard, F3ResultTarget, SendTitleText, AgentName, PayLineText
    G := { RQ: [], SQ: [], BQ: [], XQ: [], FQ: [], GQ: [{ n: "내용", v: "", ct: 50004 }], PR: 1, clicks: [], clickFail: Map(), logs: [], tips: []
         , halt: [], recs: [], recKinds: [], ends: [], resets: 0, restores: 0, restoreOk: true, sends: [], sendTexts: 0, optNames: []
         , rCount: 0, sCount: 0, bCount: 0, xCount: 0, pastes: 0, pasteArgs: "", throwAt: "", emergClear: false, recOpen: 0, recLight: 0, recHeavy: 0, clipOk: true, tabSel: 0
         , btnArgs: [], lastScan: 0, xFromOk: true, AQ: [], aCount: 0, recFacts: [], kq: [] }
    IsMacroRunning := true, BgStopNote := "", Step4ClipBakText := "", Step4ClipBakAll := ""
    FakeClipboard := "원래", F3ResultTarget := "기타_기타", SendTitleText := "[LG전자] 고객님, 안녕하세요.", AgentName := "김드린", PayLineText := "{제품군} 납부방법 변경 완료 하였습니다."
}
Pop(q) {   ; 앞에서 꺼냄 - 마지막 1개는 계속 돌려줌
    if (q.Length == 0)
        return 0
    return (q.Length > 1) ? q.RemoveAt(1) : q[1]
}

; ---- 가짜 화면 값 ----
E(name, x := 100, y := 300, w := 300, h := 30) => { name: name, x: x, y: y, w: w, h: h, cx: x + w // 2, cy: y + h // 2, ref: {} }
C(value, expanded := -1) {
    c := E("combo"), c.value := value, c.expanded := expanded, c.enabled := 1   ; (2026-10-26 enabled: 진단 줄용)
    return c
}
C0(value) {   ; 7.4.1: 아직 사용 불가(enabled 0)인 콤보 - 업무 PC 2026-10-27 14:41 편집 칸이 처음 보인 읽기 (값은 임시 글자 'C')
    cb := C(value), cb.enabled := 0   ; (지역 이름을 c로 하면 함수 C와 겹침 - AHK 함정)
    return cb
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
RF(p := 0) => Merge({ ok: true, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: ""
    , loading: 0, loadingInfo: "", saveOn: 0, saveOff: 0, saveZero: 0, cancelOn: 0, cancelOff: 0, cancelZero: 0 }, p)   ; (2026-10-26: 로딩·[저장]·[취소] 개수 - ScanResultField)
SM(p := 0) => Merge({ titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, sendBtn: 0, sendBtnCount: 0 }, p)   ; (7.0.3: 서랍 영역 drawerRc는 읽지 않음)
TT(text) {
    x := E("title", 100, 500, 400, 30), x.text := text, x.hasText := (Trim(text) != ""), x.readOk := true
    return x
}
BB(has) {
    x := E("body", 100, 560, 400, 90), x.hasText := has, x.readOk := true
    return x
}
NoRead(which) {   ; F3 점검 send1 (2026-10-30): 값 패턴을 못 읽은 칸 (값 '' · readOk false - 다시 그리는 순간 사라진 칸)
    x := (which == "title") ? TT("") : BB(false)
    x.readOk := false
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
        return G.HasOwnProp("RFn") ? G.RFn.Call() : Pop(G.RQ)   ; (7.4.1 점검 f3-5: 읽기 차례 대신 상태로 고르는 함수 - 시간에 따라 읽기 수가 다른 길)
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
    static ScanRecommendApply(hwnd, wantBtn := true) {   ; 7.1.4 F3 시작 추천 창 '적용' - AQ 차례대로 (없으면 추천 창 없음)
        global G
        G.aCount++
        x := Pop(G.AQ)
        return IsObject(x) ? x : { ok: true, open: false, btn: 0, btnCount: 0 }
    }
    static IsRecommendModalOpen(h) {   ; 7.0.2: F3는 이 무거운 확인을 쓰지 않음 (부르면 recHeavy로 셈)
        global G
        G.recHeavy++
        return G.recOpen
    }
    static IsRecommendDialogOpen(h) {   ; 7.0.2 '가볍게 확인' - 대화상자 이름만
        global G
        G.recLight++
        return G.recOpen
    }
}
class UIAHelper {
    ; 값 안 읽는 호출(FocusCheck) = 커서 확인: FQ가 있으면 그것(0 = 판정 불가), 없으면 마지막으로 누른 칸
    ; 값 읽는 호출(F3Run BodyEmpty) = 빈 칸 확인: GQ
    static GetFocused(&n, &v, wantValue := true, &ct := 0, &nameOk := false) {
        nameOk := true   ; (점검 A5 2026-10-24 공통: GetFocused에 이름 읽기 성공 표시가 더해짐 - 가짜는 늘 성공)
        global G, SendTitleText
        n := "", v := "", ct := 0
        last := G.clicks.Length ? G.clicks[G.clicks.Length] : ""
        if (wantValue && last == "title") {
            ; 7.0.3 제목 반영 확인: 제목 칸을 누른 뒤의 값 읽기 = TQ가 있으면 그것(0 = 못 읽음), 없으면 넣은 제목 그대로
            fx := G.HasOwnProp("TQ") && G.TQ.Length ? Pop(G.TQ) : { n: "제목", v: SendTitleText, ct: 50004 }
        } else if (wantValue) {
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
    static NameShown(n, lab := -1) => (n == "제목" || n == "내용" || n == "처리내용") ? n : "(이름 " StrLen(n) "자)"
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
Tip(t, ms := 0, bg := "", mem := true) {   ; (0.6.0 T1: 셋째 인자 바탕 종류 - 가짜는 받기만)
    global G
    G.tips.Push(t)
}
; 7.7.0 점검 deq7: F3 끝 안내에 경고가 붙으면 남은 선입력 키 취소 (부른 이유·툴팁 여부만 적음)
KeyQueueCancel(why, showTip := true) {
    global G
    G.kq.Push(why (showTip ? "" : "|툴팁없음"))
    return false
}
Log(t, raw := "") {
    global G
    G.logs.Push(t)
}
SafeClick(t, post := 50) {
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
PasteAndConfirm(t, m := 350, k := false) {   ; (7.1.0: 라이브러리가 '붙이기 전 값 읽기' preRead 인자를 뺌 - 셋째가 knownEmpty)
    global G
    G.pastes++
    G.pasteArgs := m "," k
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
    G.halt.Push({ stage: OptGet(opt, "step", ""), why: reason, done: OptGet(opt, "done", ""), tail: OptGet(opt, "tip", ""), todo: OptGet(opt, "todo", ""), hasHint: IsObject(els), els: els, box: OptGet(opt, "box", false), boxTitle: OptGet(opt, "boxTitle", "") })
    if (IsMacroRunning)
        EndMacro(OptGet(opt, "result", "중단 - " reason))
    return "오류_test.log"
}
StopRecord(reason, opt := 0) {
    global G
    G.recs.Push(OptGet(opt, "step", "") "|" reason)
    G.recKinds.Push(OptGet(opt, "kind", "STOP"))
    G.recFacts.Push(OptGet(opt, "facts", 0))   ; 점검 D2: 판단한 순간에 받아 둔 결정 읽기 줄
    return "오류_test.log"
}
ResetSessionVariables() {
    global G
    G.resets++
}
GetWinRect(h) => [0, 0, 1200, 900]
; 점검 D2 (2026-10-26): F3Facts가 부르는 라이브러리 결정 읽기 줄 - 가짜 (받아 둔 때를 읽기 횟수로 가림)
ErrDecisionLines(h) {
    global G
    return ["가짜 결정 줄 r" G.rCount " b" G.bCount]
}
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
    global G, F3ResultTarget, BgStopNote, WaitScale
    ResetMock(), F3ResultTarget := ""
    r := F3SetResult(1)
    Check("T1 설정 비움 = 건너뜀", r.act == "off" && G.rCount == 0)
    ResetMock(), G.RQ := [Saved()]
    r := F3SetResult(1)
    Check("T2 이미 그 값", r.act == "ok" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [RF({ ok: false })]
    r := F3SetResult(1)
    Check("T3 읽기 실패 = 경고", r.act == "warn" && G.clicks.Length == 0 && r.warn == "처리결과 못 바꿈" && HasLog("처리결과 못 바꿈 -> 발송업무 계속: 화면 읽기 실패"))   ; 7.4.0: 경고 글은 짧게, 이유는 로그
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
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), EditM()]
    r := F3SetResult(1)
    Check("T11 값 안 바뀜 = 멈춤", r.act == "stop" && InStr(r.why, "값이 안 바뀜") && Joined(G.clicks) == "pencil,combo,opt")
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T12 저장 확인", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save" && BgStopNote == "" && HasLog("저장 확인"))
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk()]
    r := F3SetResult(1)
    Check("T13 저장 확인 안 됨 = 계속, 다시 안 누름", r.act == "unconf" && r.HasOwnProp("rec") && Joined(G.clicks) == "pencil,combo,opt,save")
    for p in [0, 2] {
        ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), RF({ combo: C("기타_기타"), pairs: p, save: p ? Sv() : 0 })]
        r := F3SetResult(1)
        Check("T14 짝 " p "개 = 멈춤", r.act == "stop" && !InStr(Joined(G.clicks), "save"))
        ; 2026-10-26: 짝 0은 3초 x 대기배율 기다린 뒤 멈춤 (이유에 '(n ms 기다림)') / 짝 2개는 기다리지 않음 (읽기 5번 - 7.4.1 콤보 준비 확인 1번 늘어남)
        Check("T14b 짝 " p "개 = " (p ? "기다리지 않음" : "기다린 뒤 멈춤"), p ? (G.rCount == 5 && !InStr(r.why, "기다림")) : (G.rCount >= 7 && InStr(r.why, "ms 기다림)") && HasLog("[저장] 기다림")))
    }
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), RF({ combo: C("기타_기타"), pairs: 1, save: Sv(0) })]
    r := F3SetResult(1)
    Check("T14 사용 불가 = 멈춤", r.act == "stop" && InStr(r.why, "사용 불가"))
    ResetMock(), G.RQ := [RF({ combo: C("기타_기타"), pairs: 0 })]
    r := F3SetResult(1)
    Check("T15a 처음부터 편집 + 값 같음 + 짝 없음 = 경고", r.act == "warn" && G.clicks.Length == 0)
    ResetMock(), G.RQ := [ValOk(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T15b 처음부터 편집 + 값 같음 = [저장]만", r.act == "ok" && Joined(G.clicks) == "save")
    ResetMock(), G.RQ := [View()], G.clickFail["pencil"] := true
    r := F3SetResult(1)
    Check("T16 누르기 못 함", r.act == "handled")
    ResetMock(), G.RQ := [View(), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("T17 연필 뒤 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "추천 창") && InStr(r.done, "편집 모드"))
    ResetMock(), F3ResultTarget := "재통화", G.RQ := [View(), EditM(), EditM(), Pick(), ValOk("재통화"), Saved("재통화")]
    r := F3SetResult(1)
    Check("T18 이름 바꿈 = 그 이름으로 고름", r.act == "ok" && G.optNames.Length >= 1 && G.optNames[1] == "재통화")
    ResetMock(), G.RQ := [View(), EditM(), EditM(), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("T19 목록 뒤 추천 창 = 멈춤", r.act == "stop" && InStr(r.why, "목록 연 뒤"))
    ; 7.1.2·7.1.3 (사용자 요청 2026-10-26): [옵션] 항목이 아닌 '기타_…'·완료 등도 바꾸지 않음
    ResetMock(), G.RQ := [Saved("기타_부재")]
    r := F3SetResult(1)
    Check("T20 저장된 값 '기타_…' = 건너뜀", r.act == "ok" && G.clicks.Length == 0 && G.rCount == 1 && HasLog("이미 '기타_부재' (그대로 두는 항목) -> 건너뜀"))
    ResetMock(), G.RQ := [Saved()]
    r := F3SetResult(1)
    Check("T20b 저장된 값 = [옵션] 항목 -> 로그에 '그대로 두는 항목' 안 붙음", r.act == "ok" && HasLog("이미 '기타_기타' -> 건너뜀"))
    ResetMock(), G.RQ := [ValOk("기타_부재"), ValOk("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("T21 편집 모드 '기타_…' 골라져 있음 = 바꾸지 않고 [저장]만", r.act == "ok" && Joined(G.clicks) == "save" && G.optNames.Length == 0 && HasLog("-> '기타_부재' 저장 확인"))
    ResetMock(), G.RQ := [ValOk("기타_부재"), ValOk("기타_부재"), Saved("기타_기타")]
    r := F3SetResult(1)
    Check("T21b 편집 모드 '기타_…' [저장] 뒤 값이 다름 = 확인 안 됨 (다시 안 누름)", r.act == "unconf" && Joined(G.clicks) == "save")
    ResetMock(), G.RQ := [RF({ combo: C("기타_부재"), pairs: 0 })]
    r := F3SetResult(1)
    Check("T21c 편집 모드 '기타_…' + 짝 없음 = 경고에 그 값", r.act == "warn" && G.clicks.Length == 0 && r.warn == "처리결과 못 바꿈" && HasLog("처리결과 못 바꿈 -> 발송업무 계속"))   ; 7.4.0: 경고 글은 짧게 (그 값은 안내에 안 씀)
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T22 '응대중' = 지금처럼 바꿈", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save")
    ; 7.1.3 (사용자 요청 2026-10-26): 바꿀 값만 정함 - '--없음--'(빈 값)·'재통화'·'응대중'만 바꾸고 나머지(목록에 없던 이름도)는 그대로
    ; 업무 PC 스크린샷 2026-10-26 처리결과 목록 그대로 + 목록에 없는 이름
    for v in ["기타_기타", "기타_부재", "기타_기접수", "기타_고객직접해결/타사", "완료", "수리접수", "기타", "새항목"] {
        ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: v })]
        r := F3SetResult(1)
        Check("T25 '" v "' = 그대로 두고 건너뜀", r.act == "ok" && G.clicks.Length == 0)
    }
    for v in ["--없음--", "", "재통화", "응대중", "독촉"] {   ; 바꾸러 감 (연필 없어 경고 = 건너뛰지 않음) / '독촉'은 사용자 2026-10-27
        ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: v })]
        r := F3SetResult(1)
        Check("T25b '" v "' = 바꾸러 감 (연필 없어 경고)", r.act == "warn" && r.warn == "처리결과 못 바꿈" && HasLog("칸 못 찾음"))   ; 7.4.0
    }
    ResetMock(), G.RQ := [RF({ combo: C("재통화"), pairs: 1, save: Sv() }), RF({ combo: C("재통화"), pairs: 1, save: Sv() }), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T25d 편집 모드 '재통화' = [옵션] 항목으로 바꾸고 저장", r.act == "ok" && Joined(G.clicks) == "combo,opt,save" && HasLog("'재통화' -> '기타_기타' 저장 확인"))
    ; 사용자 2026-10-27: '독촉'도 바꿀 값 - 보기 줄 '독촉' -> 연필·콤보·항목·[저장] / 편집 모드 콤보 '독촉'은 목록 이름이라 3초 기다리지 않고 바로 바꿈
    EdDok := RF({ combo: C("독촉"), pairs: 1, save: Sv() })
    ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: "독촉", pencil: E("pencil") }), EdDok, EdDok, Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T25e 보기 '독촉' = 기타_기타로 바꾸고 저장", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save" && HasLog("'독촉' -> '기타_기타' 저장 확인"))
    ResetMock(), G.RQ := [RF({ combo: C("독촉"), pairs: 1, save: Sv() }), RF({ combo: C("독촉"), pairs: 1, save: Sv() }), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("T25f 편집 모드 '독촉' = [옵션] 항목으로 바꾸고 저장 (목록 밖 값으로 막지 않음)", r.act == "ok" && Joined(G.clicks) == "combo,opt,save"
        && HasLog("'독촉' -> '기타_기타' 저장 확인") && !HasLog("목록 밖 값"))
    ResetMock(), G.RQ := [ValOk("완료"), ValOk("완료"), Saved("완료")]
    r := F3SetResult(1)
    Check("T25c 편집 모드 '완료' 골라져 있음 = 바꾸지 않고 [저장]만", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("-> '완료' 저장 확인"))
    ResetMock(), F3ResultTarget := "재통화", G.RQ := [Saved("기타_기타")]
    r := F3SetResult(1)
    Check("T24 [옵션] 항목이 다른 이름이어도 '기타_…'면 건너뜀", r.act == "ok" && G.clicks.Length == 0)

    ; ===== 2026-10-26 (업무 PC 7.1.5 F3 멈춤 '편집 아래 [저장] 못 찾음' - 콤보가 처음 보인 읽기에 [취소]·[저장]이 아직 없었음) =====
    EdNoPair(v) => RF({ combo: C(v), pairs: 0 })
    EdPair(v, loading := 0) => RF({ combo: C(v), pairs: 1, save: Sv(), loading: loading })
    ; N1 업무 PC 경우 그대로: 보기('응대중') -> 연필 -> 그대로 두는 값('기타_부재') + 짝 0 -> 짝 1 -> [저장] -> 보기 값 확인
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("N1 보기 -> 그대로 값 + 짝 0 -> 짝 1 -> 저장 확인 = 'pencil,save'", r.act == "ok" && Joined(G.clicks) == "pencil,save" && HasLog("[저장] 기다림") && HasLog("저장 확인 (보기 값"))
    Check("N1b 진단 줄 (A4) - 보기·콤보·사용가능·짝·로딩·판단", HasLog("처리결과 편집 칸 - 보기 '응대중' / 콤보 '기타_부재' 사용가능 1 / 짝 0 / 로딩 0 -> 그대로 [저장]만"))
    ; N2 (7.4.1 바뀜 - 업무 PC 2026-10-27 14:41) [저장] 기다리는 중 값이 바뀜 + 아직 콤보를 안 누름(연필만) -> 멈추지 않고 새 값으로 한 번 다시 판정
    ;   '재통화' = 바꿀 값 -> 콤보 -> 항목 -> [저장]
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("재통화"), EdPair("재통화"), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("N2 7.4.1 [저장] 기다림 뒤 값 바뀜(콤보 안 누름) = 다시 판정 -> 바꾸고 저장", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save"
        && HasLog("처리결과 [저장] 기다림 뒤 값이 바뀜 ('기타_부재' -> '재통화') -> 콤보를 안 눌러 한 번 다시 판정") && HasLog("'응대중' -> '기타_기타' 저장 확인"))
    ;   '완료' = 그대로 두는 값 -> [저장]만
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("완료"), EdPair("완료"), Saved("완료")]
    r := F3SetResult(1)
    Check("N2b 7.4.1 값 바뀜 -> 다시 판정: 그대로 두는 값이면 [저장]만", r.act == "ok" && Joined(G.clicks) == "pencil,save" && HasLog("-> '완료' 저장 확인"))
    ;   다시 판정 뒤 또 바뀜 -> 멈춤 (한 번만)
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("완료"), RF({ combo: C("완료"), pairs: 0 }), EdPair("수리접수")]
    r := F3SetResult(1)
    Check("N2c 7.4.1 다시 판정은 한 번만 (두 번째 값 바뀜 = 멈춤)", r.act == "stop" && InStr(r.why, "기다리는 사이 처리결과 값이 바뀜") && Joined(G.clicks) == "pencil")
    ;   콤보·항목을 누른 뒤의 값 바뀜 = 지금처럼 멈춤
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), RF({ combo: C("기타_기타"), pairs: 0 }), EdPair("재통화")]
    r := F3SetResult(1)
    Check("N2d 7.4.1 콤보를 누른 뒤 [저장] 기다림 중 값 바뀜 = 멈춤 (다시 판정 안 함)", r.act == "stop" && InStr(r.why, "기다리는 사이 처리결과 값이 바뀜") && Joined(G.clicks) == "pencil,combo,opt"
        && !HasLog("한 번 다시 판정"))
    ; N3 기다리는 중 편집 칸이 닫힘 -> 멈춤
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ row: E("row"), rowValue: "응대중" })]
    r := F3SetResult(1)
    Check("N3 기다리는 중 칸 닫힘 = 멈춤", r.act == "stop" && InStr(r.why, "편집 칸이 닫힘") && Joined(G.clicks) == "pencil")
    ; N3b 기다리는 중 추천 창 / 칸 여럿 -> 멈춤
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("N3b 기다리는 중 추천 창 = 멈춤 (저장 전)", r.act == "stop" && InStr(r.why, "추천 창이 떠 있음(저장 전)") && Joined(G.clicks) == "pencil")
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ combo: C("기타_부재"), ambiguous: "콤보 2개" })]
    r := F3SetResult(1)
    Check("N3c 기다리는 중 칸 여럿 = 멈춤", r.act == "stop" && InStr(r.why, "여럿(콤보 2개)") && Joined(G.clicks) == "pencil")
    ; N4 (7.2.1 바뀜) [저장] 앞 로딩만 있고 짝 1 = 기다리지 않고 누름 (로딩은 [저장] 앞 조건이 아님 - 누르기 직전 개수는 기준으로만)
    ResetMock(), G.RQ := [View(), EdPair("기타_부재", 1), EdPair("기타_부재", 1), EdPair("기타_부재", 0), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("N4 [저장] 앞 로딩 1·짝 1 = 기다리지 않고 누름 (7.2.1)", r.act == "ok" && Joined(G.clicks) == "pencil,save" && !HasLog("[저장] 기다림") && HasLog("로딩 기준 1"))
    ; N4b (7.2.1 바뀜) 로딩이 그대로여도 누름 ('로딩이 끝나지 않음' 멈춤 없앰) -> 늘어남·보기 값이 없으면 확인 안 됨
    ResetMock(), G.RQ := [View(), EdPair("기타_부재", 1)]
    r := F3SetResult(1)
    Check("N4b 로딩 1 그대로 = 누르고 확인 안 됨 (멈추지 않음)", r.act == "unconf" && Joined(G.clicks) == "pencil,save" && r.rec.why == "[저장] 누름 -> 저장 확인 안 됨" && !InStr(r.rec.why, "로딩"))   ; (점검 R5: rec.why로)
    ; N4c [저장] 사용 불가였다가 사용 가능 -> 누름
    ResetMock(), G.RQ := [View(), RF({ combo: C("기타_부재"), pairs: 1, save: Sv(0) }), RF({ combo: C("기타_부재"), pairs: 1, save: Sv(0) }), EdPair("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("N4c [저장] 사용 불가 -> 사용 가능 뒤 누름", r.act == "ok" && Joined(G.clicks) == "pencil,save")
    ; N5 누른 뒤 로딩이 나타났다 사라짐 = 확인 (편집 아래 짝이 남아 있어도 - 사용자 2026-10-26)
    ResetMock(), G.RQ := [EdPair("기타_부재"), EdPair("기타_부재"), EdPair("기타_부재", 1), EdPair("기타_부재", 0)]
    r := F3SetResult(1)
    Check("N5 누른 뒤 로딩 나타났다 사라짐 = 확인 (로딩 끝)", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("저장 확인 (로딩 끝"))
    ; N5b (7.2.1 바뀜) 누른 뒤 로딩이 늘었다가 보기 줄이 그 값 = 보기 값을 먼저 봄 (로딩 개수와 상관없이)
    ResetMock(), G.RQ := [EdPair("기타_부재"), EdPair("기타_부재"), EdPair("기타_부재", 1), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("N5b 로딩 뒤 보기 값 같음 = 확인 (보기 값 - 먼저 확인)", r.act == "ok" && HasLog("저장 확인 (보기 값"))
    ; N6 로딩 없이 보기 값 = 확인 (보기 값)
    ResetMock(), G.RQ := [EdPair("기타_부재"), EdPair("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("N6 로딩 없이 보기 값 = 확인 (보기 값)", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("저장 확인 (보기 값"))
    ; N7 로딩 끝인데 보기 값이 다름 = 확인 안 됨 (다시 누르지 않음)
    ResetMock(), G.RQ := [EdPair("기타_부재"), EdPair("기타_부재"), EdPair("기타_부재", 1), Saved("기타_기타")]
    r := F3SetResult(1)
    Check("N7 로딩 끝인데 보기 값 다름 = unconf (다시 안 누름)", r.act == "unconf" && Joined(G.clicks) == "save" && HasLog("로딩 늘어난 것 봤음 / 로딩 기준 0"))
    ResetMock(), G.RQ := [EdPair("기타_부재"), EdPair("기타_부재"), EdPair("기타_부재", 1), EdPair("재통화")]
    r := F3SetResult(1)
    Check("N7b 로딩 끝인데 콤보 값 다름 = unconf", r.act == "unconf" && Joined(G.clicks) == "save")
    ; N7c 로딩도 보기 값도 없음 = unconf (로딩 못 봄)
    ResetMock(), G.RQ := [EdPair("기타_부재")]
    r := F3SetResult(1)
    Check("N7c 신호 없음 = unconf (늘어난 로딩 못 봄)", r.act == "unconf" && HasLog("로딩 늘어난 것 못 봄"))
    ; N8 바꾸는 경우의 진단 줄
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("N8 진단 줄 -> 바꿈 / 짝이 이미 있으면 읽기를 늘리지 않음 (6번 - 7.4.1 콤보 준비 확인 1번)", r.act == "ok" && HasLog("콤보 '응대중' 사용가능 1 / 짝 1 / 로딩 0 -> 바꿈") && G.rCount == 6 && !HasLog("콤보 준비 기다림") && !HasLog("[저장] 기다림"))
    ; N9 처음부터 편집 모드(아무것도 안 누름) + 짝이 늦게 그려짐 -> 기다렸다 [저장] (예전: 경고만 하고 저장 없이 발송으로 - 같은 경주)
    ResetMock(), G.RQ := [EdNoPair("기타_기타"), EdNoPair("기타_기타"), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("N9 처음부터 편집 + 짝 늦게 = 기다렸다 [저장]만", r.act == "ok" && Joined(G.clicks) == "save")
    ; ===== 점검 F1·F3 (2026-10-26): 기다림은 누를 수 있음·추천 창·짝 2개 이상·시간 초과로만 끝남 (콤보가 한 번 안 잡혀도 계속 기다림) =====
    ResetMock(), G.RQ := [View(), RF({ combo: C("기타_부재"), pairs: 0, loading: 1 }), RF({ combo: C("기타_부재"), pairs: 0, loading: 1 }), EdPair("기타_부재", 1), EdPair("기타_부재", 0), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("F3a 연필 뒤 '짝 0·로딩 1 -> 짝 1·로딩 1' = 짝이 보이면 로딩과 상관없이 누름 (7.2.1) -> 보기 값", r.act == "ok" && Joined(G.clicks) == "pencil,save" && G.rCount == 6
        && HasLog("로딩 기준 1") && HasLog("저장 확인 (보기 값"))
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ row: E("row"), rowValue: "응대중", pairs: 1, save: Sv() }), EdPair("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("F3b 기다리는 중 콤보 한 번 빠졌다 다시 잡힘 = 계속 기다려 누름 (F1)", r.act == "ok" && Joined(G.clicks) == "pencil,save")
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ combo: C("기타_부재"), pairs: 2, save: Sv() })]
    r := F3SetResult(1)
    Check("F3c 기다림이 짝 2개로 끝남 = 바로 멈춤 (더 안 읽음)", r.act == "stop" && InStr(r.why, "짝이 2개") && Joined(G.clicks) == "pencil" && G.rCount == 4)
    ; F3d (7.4.1 바뀜) 처음부터 편집(아무것도 안 누름) + [저장] 기다린 뒤 값 바뀜 = 한 번 다시 판정 / 다시 판정 뒤 또 바뀌면 경고로 계속(아무것도 안 누름)
    ResetMock(), G.RQ := [EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("완료"), EdPair("완료"), Saved("완료")]
    r := F3SetResult(1)
    Check("F3d 처음부터 편집 + 기다린 뒤 값 바뀜 = 다시 판정 -> 그대로 두는 값 [저장]만 (7.4.1)", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("한 번 다시 판정") && HasLog("-> '완료' 저장 확인"))
    ResetMock(), G.RQ := [EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("완료"), RF({ combo: C("완료"), pairs: 0 }), EdPair("재통화")]
    r := F3SetResult(1)
    Check("F3d2 처음부터 편집 + 두 번 바뀜 = 경고로 계속 (아무것도 안 누름)", r.act == "warn" && r.warn == "처리결과 못 바꿈" && HasLog("기다리는 사이 처리결과 값이 바뀜") && G.clicks.Length == 0)
    ResetMock(), G.RQ := [EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ row: E("row"), rowValue: "응대중" })]
    r := F3SetResult(1)
    Check("F3e 처음부터 편집 + 기다린 뒤 칸 닫힘 = 경고로 계속 (시간 초과 뒤)", r.act == "warn" && r.warn == "처리결과 못 바꿈" && HasLog("편집 칸이 닫힘") && G.clicks.Length == 0 && G.rCount >= 4)
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ ok: false })]
    r := F3SetResult(1)
    Check("F3f 기다림 마지막 읽기 실패 = '화면 읽기 실패'로 멈춤", r.act == "stop" && InStr(r.why, "화면 읽기 실패") && Joined(G.clicks) == "pencil")
    ResetMock(), G.RQ := [View(), EdNoPair("기타_부재"), EdNoPair("기타_부재"), RF({ combo: C("기타_부재"), ambiguous: "콤보 2개", pairs: 1, save: Sv() }), EdPair("기타_부재"), Saved("기타_부재")]
    r := F3SetResult(1)
    Check("F3g 기다리는 중 칸이 한 번 둘로 잡힘 = 계속 기다려 누름 (F1)", r.act == "ok" && Joined(G.clicks) == "pencil,save")
    ; 점검 D2: [저장] 확인 안 됨 기록에 판단한 순간의 결정 읽기 줄
    ResetMock(), G.RQ := [EdPair("기타_부재")]
    r := F3SetResult(1)
    Check("F3h unconf 기록에 그 순간의 결정 읽기 줄 (facts)", r.act == "unconf" && IsObject(r.rec.facts) && r.rec.facts.lines[1] == "가짜 결정 줄 r" G.rCount " b0" && r.rec.facts.HasOwnProp("tick"))
    ; ===== 7.2.1 (업무 PC 7.2.0 오류 파일 2026-10-27 09:21 - 편집 화면에 늘 떠 있는 작은 빈 이름 50017 2개 = '로딩 2') =====
    LI := "29x17@958,532 slds-spinner_container / 16x16@1180,240 slds-assistive-text"
    L2(p) => RF(Merge({ loading: 2, loadingInfo: LI }, p))
    ; W1 업무 PC 순서 재현: 콤보 '응대중'·짝 1·로딩 2 -> 기타_기타 고름 -> 값 확인 -> 기다리지 않고 [저장] -> 로딩 2 -> 3 -> 2 = 확인(로딩 끝)
    ;  (점검 F3·R4: 저장 확인 줄 끝에 기준 읽기와 늘어난 것을 처음 본 읽기의 후보 정보)
    GI := LI " / 29x17@958,532 forceInlineSpinner"
    ResetMock(), G.RQ := [L2({ combo: C("응대중"), pairs: 1, save: Sv() }), L2({ combo: C("응대중"), pairs: 1, save: Sv() }), L2({ combo: C("응대중", 1), opt: E("opt"), optCount: 1, pairs: 1, save: Sv() })
        , L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() })
        , L2({ combo: C("기타_기타"), pairs: 1, save: Sv(), loading: 3, loadingInfo: GI }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("W1 업무 PC 순서: 로딩 2(늘 떠 있음) -> 기다리지 않고 [저장] -> 2→3→2 = 확인(로딩 끝)", r.act == "ok" && Joined(G.clicks) == "combo,opt,save" && !HasLog("[저장] 기다림")
        && HasLog("저장 확인 (로딩 끝"))
    Check("W1c 저장 확인 줄 끝 = 로딩 기준 + 기준 때 [후보] + 늘어난 때 [후보] (점검 F3·R4)", HasLog("/ 로딩 기준 2 / 기준 때 [" LI "] / 늘어난 때 [" GI "])"))
    Check("W1b 진단 줄 = 로딩 개수 + 후보 정보 (괄호)", HasLog("처리결과 편집 칸 - 보기 '응대중' / 콤보 '응대중' 사용가능 1 / 짝 1 / 로딩 2 (" LI ") -> 바꿈"))
    ; W2 로딩 2 그대로 + 보기 값 = 확인(보기 값)
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ row: E("row"), rowValue: "기타_기타" })]
    r := F3SetResult(1)
    Check("W2 로딩 2 그대로 + 보기 값 = 확인(보기 값)", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("저장 확인 (보기 값") && HasLog("로딩 기준 2"))
    ; W2b 점검 R5: 기준 2에서 누른 뒤 보기 값과 로딩 3이 함께 = '보기 값'으로 확인 (보기 값을 로딩보다 먼저 봄)
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ row: E("row"), rowValue: "기타_기타", loading: 3 })]
    r := F3SetResult(1)
    Check("W2b 보기 값 + 로딩 3(기준 2보다 많음) = 보기 값으로 확인 (로딩보다 먼저)", r.act == "ok" && HasLog("저장 확인 (보기 값") && !HasLog("늘어난 때"))
    ; W3 로딩 2 그대로 + 편집 칸 남음 = 확인 안 됨 (10초 x 대기배율 - 다시 안 누름)
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("W3 로딩 2 그대로 + 편집 칸 남음 = unconf (다시 안 누름) + 기준 때 후보", r.act == "unconf" && Joined(G.clicks) == "save" && HasLog("로딩 늘어난 것 못 봄 / 로딩 기준 2 / 기준 때 [" LI "])"))
    ; W4 로딩 0 기준 0 -> 1 -> 0 = 로딩 끝
    ResetMock(), G.RQ := [EdPair("기타_기타"), EdPair("기타_기타"), EdPair("기타_기타", 1), EdPair("기타_기타", 0)]
    r := F3SetResult(1)
    Check("W4 로딩 0 기준 0→1→0 = 로딩 끝 (후보 정보 없으면 안 붙임)", r.act == "ok" && HasLog("저장 확인 (로딩 끝") && HasLog("로딩 기준 0)"))
    ; W5 로딩 2 기준에서 늘지 않고 줄기만 (2 -> 1) = 신호 아님 -> unconf
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv(), loading: 1 })]
    r := F3SetResult(1)
    Check("W5 기준보다 늘지 않고 줄기만 = 신호 아님 (unconf)", r.act == "unconf")
    ; W6 점검 R1: 늘어난 뒤 줄·콤보가 둘 다 안 읽힌 읽기(폼을 다시 그리는 중)는 '로딩 끝'으로 보지 않음
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv(), loading: 3, loadingInfo: GI }), RF({ loading: 1 })]
    r := F3SetResult(1)
    Check("W6 늘어난 뒤 줄·콤보 없는 읽기만 = 로딩 끝 아님 (unconf + 늘어난 때 후보)", r.act == "unconf" && HasLog("로딩 늘어난 것 봤음 / 로딩 기준 2 / 기준 때 [" LI "] / 늘어난 때 [" GI "])"))
    ResetMock(), G.RQ := [L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv(), loading: 3 }), RF({ loading: 1 }), L2({ combo: C("기타_기타"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("W6b 줄·콤보 없는 읽기 뒤 콤보가 읽히면 = 로딩 끝", r.act == "ok" && HasLog("저장 확인 (로딩 끝"))
    ; W7 점검 G1: 연필 뒤 '짝 0·로딩 0' -> 기다림 마지막 읽기 '짝 1·로딩 2' -> 기준은 마지막 읽기(2) -> 누른 뒤 2 그대로 = 늘어남 아님 (unconf)
    ResetMock(), G.RQ := [View(), RF({ combo: C("기타_부재"), pairs: 0, loading: 0 }), RF({ combo: C("기타_부재"), pairs: 0, loading: 0 }), L2({ combo: C("기타_부재"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("W7 기다림 길: 기준 = 기다림의 마지막 읽기 (로딩 기준 2 / 늘어난 것 못 봄)", r.act == "unconf" && Joined(G.clicks) == "pencil,save" && HasLog("[저장] 기다림")
        && HasLog("로딩 늘어난 것 못 봄 / 로딩 기준 2 / 기준 때 [" LI "])"))
    ; N10 진단 줄 값 20자 자름
    ;  (7.4.1 점검 f3-3: 목록 밖 값은 준비되지 않아 막히므로 [옵션] 처리결과를 그 긴 이름으로 - [옵션] 값은 목록과 같게 봄)
    ResetMock(), F3ResultTarget := "가나다라마바사아자차카타파하가나다라마바사아자", G.RQ := [RF({ combo: C("가나다라마바사아자차카타파하가나다라마바사아자"), pairs: 1, save: Sv() }), RF({ combo: C("가나다라마바사아자차카타파하가나다라마바사아자"), pairs: 1, save: Sv() }), Saved("가나다라마바사아자차카타파하가나다라마바사아자")]
    r := F3SetResult(1)
    diag := ""
    for l in G.logs
        if InStr(l, "처리결과 편집 칸 - ")
            diag := l
    Check("N10 진단 줄 값 20자에서 자름", InStr(diag, "콤보 '가나다라마바사아자차카타파하가나다라마바' 사용가능") && !InStr(diag, "가나다라마바사아자차카타파하가나다라마바사"))
    ; ===== 7.4.1 (업무 PC 2026-10-27 14:41 - 연필 뒤 콤보가 처음 보인 읽기: 사용 불가 0·임시 값 'C' -> '그대로 [저장]만'으로 정해 값 바뀜 멈춤) =====
    ;  (점검 f3-5: 콤보 준비 기다림이 여러 번 읽는 순서는 대기배율을 크게(0.5 = 한도 1.5초·간격 0.1초) 잡아 실제로 돌림 - 끝나면 0.02로 되돌림)
    ; K1 업무 PC 순서 그대로: 콤보 'C' 사용 0·짝 0 -> '응대중' 사용 1·짝 1 -> 같음 -> '응대중'을 기타_기타로 바꾸고 [저장]
    WaitScale := 0.5
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0, loading: 5 }), RF({ combo: C("응대중"), pairs: 1, save: Sv(), loading: 4 }), RF({ combo: C("응대중"), pairs: 1, save: Sv(), loading: 4 })
        , Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    diag := ""
    for l in G.logs
        if InStr(l, "처리결과 편집 칸 - ")
            diag := l
    Check("K1 업무 PC 순서: 콤보 준비 기다린 뒤 '응대중' -> 기타_기타로 바꾸고 [저장]", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save" && HasLog("'응대중' -> '기타_기타' 저장 확인"), Joined(G.clicks))
    Check("K1b 진단 줄은 준비된 읽기 ('응대중' 사용가능 1 - 임시 값 'C' 아님)", InStr(diag, "보기 '응대중' / 콤보 '응대중' 사용가능 1 / 짝 1") && InStr(diag, "-> 바꿈") && !InStr(diag, "콤보 'C'"), diag)
    Check("K1c 기다림 로그 한 줄 (읽기 2번·처음 콤보 사용가능 0·목록 밖 값은 글자 수만)", RegExMatch(Joined(G.logs), "F3   처리결과 콤보 준비 기다림 \d+ms \(읽기 2번 / 처음 콤보 사용가능 0 / 값 \(목록 밖 값 1자\)\)"), Joined(G.logs))
    ; K1d 사용 불가 -> 값 A -> 값 B -> 값 B (읽기 3번 만에 준비) = B로 판정
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0 }), RF({ combo: C("재통화"), pairs: 1, save: Sv() }), RF({ combo: C("완료"), pairs: 1, save: Sv() }), RF({ combo: C("완료"), pairs: 1, save: Sv() })
        , Saved("완료")]
    r := F3SetResult(1)
    Check("K1d 사용 불가 -> '재통화' -> '완료' -> '완료' = 읽기 3번 뒤 '완료'(그대로)로 [저장]만", r.act == "ok" && Joined(G.clicks) == "pencil,save" && HasLog("(읽기 3번 / 처음 콤보 사용가능 0") && HasLog("-> '완료' 저장 확인"), Joined(G.logs))
    ; K1e 사용가능 판정 불가(-1) 콤보 = 사용 가능으로 봄 (준비됨 - 기다림 로그 없음)
    Cm1(v) {
        cb := C(v), cb.enabled := -1
        return cb
    }
    ResetMock(), G.RQ := [RF({ combo: Cm1("기타_기타"), pairs: 1, save: Sv() }), RF({ combo: Cm1("기타_기타"), pairs: 1, save: Sv() }), Saved()]
    r := F3SetResult(1)
    Check("K1e 콤보 사용가능 -1(판정 불가) = 준비됨 -> [저장]만", r.act == "ok" && Joined(G.clicks) == "save" && !HasLog("콤보 준비 기다림") && HasLog("사용가능 -1"), Joined(G.logs))
    ; K4b (점검 f3-2) 콤보가 한 번 안 잡혀도 견딤 -> 다음 읽기로 진행
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0 }), RF({ row: E("row"), rowValue: "응대중" }), RF({ combo: C("응대중"), pairs: 1, save: Sv() }), RF({ combo: C("응대중"), pairs: 1, save: Sv() })
        , Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("K4b 기다리는 사이 콤보 한 번 빠짐 = 견디고 진행 (바꾸고 [저장])", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save", Joined(G.clicks) " / " r.act)
    ; K4c (점검 f3-2) 칸이 한 번 둘로 잡혀도 견딤 (처음부터 편집 모드)
    ResetMock(), G.RQ := [RF({ combo: C0("C"), pairs: 0 }), RF({ combo: C("응대중"), ambiguous: "콤보 2개" }), RF({ combo: C("응대중"), pairs: 1, save: Sv() }), RF({ combo: C("응대중"), pairs: 1, save: Sv() })
        , Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("K4c 기다리는 사이 칸 여럿 한 번 = 견디고 진행", r.act == "ok" && Joined(G.clicks) == "combo,opt,save" && HasLog("'응대중' -> '기타_기타' 저장 확인"), Joined(G.clicks) " / " r.act)
    ; K4d (점검 f3-2) 읽기 실패 한 번도 견딤
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0 }), RF({ ok: false }), RF({ combo: C("응대중"), pairs: 1, save: Sv() }), RF({ combo: C("응대중"), pairs: 1, save: Sv() })
        , Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("K4d 기다리는 사이 읽기 실패 한 번 = 견디고 진행", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save", Joined(G.clicks) " / " r.act)
    ; K5 (점검 f3-4) 처음부터 편집 모드 + [저장] 기다림 뒤 값 바뀜 -> 다시 판정: 진단 줄·저장 확인 줄의 바꾸기 전 값 = 새로 판정한 값
    ResetMock(), G.RQ := [EdNoPair("기타_부재"), EdNoPair("기타_부재"), EdPair("응대중"), EdPair("응대중"), Pick(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("K5 처음부터 편집 + 다시 판정 = 저장 확인 줄 '응대중' -> '기타_기타' (첫 판정 값 아님)", r.act == "ok" && Joined(G.clicks) == "combo,opt,save" && HasLog("처리결과 '응대중' -> '기타_기타' 저장 확인")
        && HasLog("처리결과 편집 칸 - 보기 '응대중' / 콤보 '응대중'") && !HasLog("처리결과 '기타_부재' -> '기타_기타'"), Joined(G.logs))
    WaitScale := 0.02
    ; K2 처음부터 준비된 콤보(편집 모드로 시작) = 읽기 1번만 늘어남 (기다림 로그 없음)
    ResetMock(), G.RQ := [ValOk(), ValOk(), Saved()]
    r := F3SetResult(1)
    Check("K2 처음부터 준비된 콤보 = 읽기 1번만 늘어남 (3번 = 처음·준비 확인·저장 확인) / 기다림 로그 없음", r.act == "ok" && G.rCount == 3 && !HasLog("콤보 준비 기다림"), G.rCount)
    ; K3 (점검 f3-1) 한도 넘게 사용 불가 = 그 값으로 판정하지 않고 막힘 - [저장] 안 누름 (연필을 눌렀으면 멈춤)
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("K3 한도 넘김 + 사용 불가 = 멈춤·[저장] 안 누름", r.act == "stop" && InStr(r.why, "편집 칸 콤보가 준비되지 않음 (사용 불가 - ") && Joined(G.clicks) == "pencil", Joined(G.clicks) " / " r.act " / " r.why)
    ResetMock(), G.RQ := [RF({ combo: C0("C"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("K3b 처음부터 편집 + 한도 넘게 사용 불가 = 경고만·발송 계속 (아무것도 안 누름)", r.act == "warn" && G.clicks.Length == 0 && HasLog("편집 칸 콤보가 준비되지 않음 (사용 불가"))
    ; K3c (점검 f3-3) 사용 가능이지만 목록 밖 값 'C' = 준비 안 됨 -> 막힘 (글자 수만)
    ResetMock(), G.RQ := [View(), RF({ combo: C("C"), pairs: 1, save: Sv() })]
    r := F3SetResult(1)
    Check("K3c 목록 밖 값 'C'(사용 가능) = 멈춤·[저장] 안 누름 (이유는 글자 수만)", r.act == "stop" && InStr(r.why, "편집 칸 콤보가 준비되지 않음 (목록 밖 값 1자 - ") && Joined(G.clicks) == "pencil", r.why)
    ; K3d 한도 넘김인데 마지막 읽기가 준비됨(값이 계속 바뀜) = 그 읽기로 판정 + 로그 한 줄
    global AltLast := ""
    AltScan() {
        global G, AltLast
        if HasLog("한도 넘김")
            return Saved(AltLast)
        AltLast := Mod(G.rCount, 2) ? "완료" : "수리접수"
        return RF({ combo: C(AltLast), pairs: 1, save: Sv() })
    }
    ResetMock(), G.RFn := AltScan
    r := F3SetResult(1)
    Check("K3d 값이 계속 바뀌다 한도 넘김 = 마지막(준비된) 읽기로 판정 + 로그", r.act == "ok" && Joined(G.clicks) == "save" && HasLog("처리결과 콤보 준비 기다림 한도 넘김") && HasLog("-> 마지막 읽기로 판정 (콤보 사용가능 1 / 값 '")
        && HasLog("-> '" AltLast "' 저장 확인"), Joined(G.logs))
    ; K4 끝까지 추천 창·편집 칸 닫힘·칸 여럿 = 지금 규칙대로 (추천 창은 바로)
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0 }), RF({ recModal: true })]
    r := F3SetResult(1)
    Check("K4a 기다리는 사이 추천 창 = 바로 멈춤 (편집 칸 준비)", r.act == "stop" && InStr(r.why, "추천 창이 떠 있음(편집 칸 준비)") && Joined(G.clicks) == "pencil" && G.rCount == 3, r.why)
    ResetMock(), G.RQ := [View(), RF({ combo: C0("C"), pairs: 0 }), RF({ row: E("row"), rowValue: "응대중" })]
    r := F3SetResult(1)
    Check("K4e 끝까지 콤보 없음 = 한도 뒤 멈춤", r.act == "stop" && InStr(r.why, "콤보를 기다리는 사이 편집 칸이 닫힘"), r.why)
    ResetMock(), G.RQ := [RF({ combo: C0("C"), pairs: 0 }), RF({ combo: C("응대중"), ambiguous: "콤보 2개" })]
    r := F3SetResult(1)
    Check("K4f 처음부터 편집 + 끝까지 칸 여럿 = 경고로 계속 (아무것도 안 누름)", r.act == "warn" && HasLog("처리결과 칸이 여럿(콤보 2개)") && G.clicks.Length == 0)
    ; S6 (점검 f3-5) [저장] 기다림이 시간 초과(짝 0)로 끝나며 값이 바뀜 -> 다시 판정 -> 바꾸고 [저장]
    S6Scan() {
        global G
        last := G.clicks.Length ? G.clicks[G.clicks.Length] : ""
        if (last == "")
            return View()
        if (last == "pencil")
            return HasLog("처리결과 편집 칸 - ") ? RF({ combo: C("재통화"), pairs: 0 }) : EdNoPair("기타_부재")
        if (last == "combo")
            return Pick()
        if (last == "opt")
            return ValOk()
        return Saved()
    }
    ResetMock(), G.RFn := S6Scan
    r := F3SetResult(1)
    nWait := 0
    for l in G.logs
        nWait += RegExMatch(l, "처리결과 \[저장\] 기다림 \d+ms") ? 1 : 0   ; ('기다림 뒤 값이 바뀜' 줄은 세지 않음)
    Check("S6 [저장] 기다림 시간 초과 + 값 바뀜 = 다시 판정 -> 바꾸고 [저장]", r.act == "ok" && Joined(G.clicks) == "pencil,combo,opt,save" && nWait == 1
        && HasLog("처리결과 [저장] 기다림 뒤 값이 바뀜 ('기타_부재' -> '재통화') -> 콤보를 안 눌러 한 번 다시 판정"), Joined(G.clicks) " / 기다림 줄 " nWait)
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
    ; 7.0.3 (사용자 선택 - c162 바뀜): 열린 '검색 도구' 서랍이 칸을 덮어도 멈추지 않음 (읽기 결과에 서랍 영역이 있어도 쓰지 않음)
    ResetMock(), G.SQ := [SM({ titleEdit: T, bodyEdit: B, drawerRc: { x: 150, y: 480, w: 840, h: 480 } })]
    r := F3FindSendFields(1)
    Check("U7 서랍이 덮어도 멈추지 않음 (7.0.3)", r.act == "ok" && G.clicks.Length == 0)
    ResetMock(), G.SQ := [SM({ titleEdit: T }), SM({ titleEdit: T, bodyEdit: B })], G.XQ := [{ what: "내용 칸", err: "" }]
    r := F3FindSendFields(1)
    Check("U8 화면 밖 칸 끌어오기", r.act == "ok" && G.clicks.Length == 0 && G.xCount == 1 && HasLog("보이도록 스크롤"))
    Check("U8b 끌어오기는 첫 읽기 결과로 (최적화 F3-3)", G.xFromOk)
    ; (7.0.3: U9 '서랍 판정 v6와 같음'은 F3DrawerCovers를 빼서 없앰)
    ; 7.0.3 (사용자 선택 - #148 바뀜): 칸 찾기 중간(끌어오기·탭 뒤)의 추천 창 표시로는 멈추지 않음 - 첫 읽기 확인(U2)·'보내기' 직전 확인(V2a)은 그대로
    ResetMock(), G.SQ := [SM({ titleEdit: T }), SM({ titleEdit: T, bodyEdit: B, recModal: true })], G.XQ := [{ what: "내용 칸", err: "" }]
    r := F3FindSendFields(1)
    Check("U13 끌어오기 뒤 읽기에 추천 창 -> 멈추지 않고 진행", r.act == "ok" && G.xCount == 1)
    ResetMock(), G.SQ := [SM({ sendTab: TB }), SM({ titleEdit: T, sendTab: TB, recModal: true }), SM({ titleEdit: T, bodyEdit: B, sendTab: TB, recModal: true })]
    G.XQ := [{ what: "", err: "" }, { what: "", err: "스크롤 요청 미지원" }]
    r := F3FindSendFields(1)
    Check("U14 탭 뒤 대기 중 추천 창 -> 대기를 끊지 않고 두 칸 찾아 진행", r.act == "ok" && Joined(G.clicks) == "tab" && G.sCount == 3)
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
    Check("V3b 보내기 전 확인은 단추 받음(-1) / 보낸 뒤 확인은 안 받음(0) (최적화 F3-4) - 보낸 뒤는 빈 읽기 두 번 (F3 점검 send1)", Joined(G.btnArgs) == "-1,0,0")
    ResetMock(), G.BQ := [OkScan(), SM({ titleEdit: NoRead("title"), bodyEdit: NoRead("body") })]
    r := F3PressSend(1, 200, 185)
    Check("V3c 보낸 뒤 두 칸 값을 못 읽음(읽기 실패 '') = 비워짐으로 안 봄 -> 확인 안 됨 (F3 점검 send1)", r.act == "unconf" && Joined(G.clicks) == "send")
    ResetMock(), G.BQ := [OkScan(), Emptied(), OkScan()]
    r := F3PressSend(1, 200, 185)
    Check("V3d 빈 읽기 한 번 뒤 다시 글 있음 = 확인 안 됨 (두 번 연달아일 때만 확인)", r.act == "unconf")
    ResetMock(), G.BQ := [OkScan()]
    r := F3PressSend(1, 200, 185)
    Check("V4 발송 확인 안 됨 = 다시 안 누름", r.act == "unconf" && Joined(G.clicks) == "send")
    ResetMock(), G.BQ := [OkScan()], G.clickFail["send"] := true
    r := F3PressSend(1, 200, 185)
    Check("V5 누르기 못 함", r.act == "handled")
}

TestE2E() {
    global G, F3ResultTarget, AgentName, SendContentText, SendTitleText, CurrentProductGroup, PayLineText
    T := E("title", 100, 500, 400, 30), B := E("body", 100, 560, 400, 90)
    Both() => SM({ titleEdit: T, bodyEdit: B })
    OkScan() => SM({ titleEdit: TT(SendTitleText), bodyEdit: BB(true), sendBtn: Btn(1), sendBtnCount: 1 })
    Emptied() => SM({ titleEdit: TT(""), bodyEdit: BB(false) })
    ResOK() => [View(), EditM(), EditM(), Pick(), ValOk(), Saved()]

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E1 [F1] 완료", Joined(G.ends) == "완료" && LastTip() == "✅ [F3] 완료" && G.restores == 1 && G.sends.Length == 2 && G.sendTexts == 1 && G.pastes == 1 && G.halt.Length == 0)
    Check("E1b 붙여넣기 인자 (100, 빈 칸 확인함 - B5 / 7.1.0 preRead 뺌)", G.pasteArgs == "100,1")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E2 [F3] 보내기 + 변수삭제", Joined(G.ends) == "완료" && G.resets == 1 && LastTip() == "✅ [F3] 완료 - 보내기·변수삭제")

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
    Check("E5 [F1] 붙여넣기 확인 안 됨 = 멈춤 (Q8)", G.halt.Length == 1 && InStr(G.halt[1].why, "붙여넣기 확인 안 됨") && G.halt[1].todo == "" && Joined(G.ends) == "중단 - 내용 붙여넣기 확인 안 됨")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.PR := -1
    ExecuteStep4_SendMessage(false, false, false)
    Check("E6 [F1] 붙여넣기 -1 = 완료(확인 안 됨)", Joined(G.ends) == "완료(확인 안 됨)" && G.recs.Length == 1 && Joined(G.recKinds) == "WARN" && LastTip() == "⚠️ [F3] 내용 확인 안 됨 - 화면 확인")
    Check("E6b 점검 D2: 붙여넣기 -1 WARN 기록에 받아 둔 결정 읽기 줄", G.recFacts.Length == 1 && IsObject(G.recFacts[1]) && InStr(G.recFacts[1].lines[1], "가짜 결정 줄"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.PR := -1
    ExecuteStep4_SendMessage(false, true, true)
    Check("E7 [F3] 붙여넣기 -1 = 보내기 안 누름 멈춤", G.halt.Length == 1 && G.halt[1].stage == "보내기" && G.bCount == 0)

    ; 0.6.0 (사용자 2026-11-06 Q1): 상담사 이름이 비었는데 {상담사}가 있으면 시작 멈춤 (예전 E8 '발송문구 섞임' 자리 - 섞임 감지는 뺌)
    keepBody := SendContentText
    ResetMock(), AgentName := "", SendContentText := "LG전자 고객센터 {상담사}입니다.`n본문"
    ExecuteStep4_SendMessage(false, false, false)
    Check("E8 상담사 이름 빈칸 + {상담사} = 시작 멈춤 (크롬 안 건드림)", G.halt.Length == 1 && G.halt[1].stage == "시작" && G.restores == 0 && G.rCount == 0 && !G.halt[1].hasHint && G.halt[1].why == "상담사 이름이 비어 있음")
    Check("E8a 점검 v60-l1 (사용자 '안내창으로'): 안내창(box '알림') + 할 일 '물결 메뉴 [F9] 설정 창 > 동작 탭 > 상담사 이름에 넣어 주세요'", G.halt.Length == 1 && G.halt[1].box == true && G.halt[1].boxTitle == "알림" && G.halt[1].todo == "물결 메뉴 [F9] 설정 창 > 동작 탭 > 상담사 이름에 넣어 주세요" && G.halt[1].done == "입력·보내기 안 함")
    ResetMock(), AgentName := "", SendContentText := keepBody
    Check("E8b 이름 빈칸이어도 {상담사}가 없으면 멈추지 않음 (제목·본문·납부 줄 모두 없음)", !SendAgentMissing(true))
    ResetMock(), SendContentText := "LG전자 고객센터 {상담사}입니다.`n`n본문 둘째", CurrentProductGroup := "정수기"
    Check("E8c 이름이 있으면 본문 {상담사} -> 이름 / 납부 줄 {제품군} -> 제품군 (첫 줄 뒤)", BuildSendContentText(true) == "LG전자 고객센터 김드린입니다.`n`n정수기 납부방법 변경 완료 하였습니다.`n`n본문 둘째")
    CurrentProductGroup := "", PayLineText := "{제품군} 결제 수단 변경 완료"
    Check("E8d 제품군 빈칸 -> 납부 줄에서 {제품군}과 붙은 빈칸이 빠짐 / 고친 납부 줄 문구", SendPayLine("") "|" SendPayLine(" 냉장고 "), "결제 수단 변경 완료|냉장고 결제 수단 변경 완료")
    SendTitleText := "{상담사} 제목"
    Check("E8e 제목의 {상담사}도 이름으로 (SendTitleFinal)", SendTitleFinal() == "김드린 제목")
    SendContentText := keepBody, CurrentProductGroup := ""

    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk()], G.SQ := [Both()], G.BQ := [OkScan()]
    ExecuteStep4_SendMessage(true, true, true)
    Check("E9 처리결과·보내기 둘 다 확인 안 됨", Joined(G.ends) == "완료(확인 안 됨)" && G.recs.Length == 2 && G.resets == 0 && Joined(G.recKinds) == "WARN,WARN"
        && LastTip() == "⚠️ [F3] 보내기 누름·발송 확인 안 됨 - 다시 보내기 전 발송 내역 확인 · 처리결과 [저장] 누름 - 다시 저장 말고 확인" && !InStr(LastTip(), "오류_test.log"))   ; 7.4.0 한 줄·기록 파일 이름 없음 / 0.6.0 UI/UX T2 다시 보내지·저장하지 말 것
    Check("E9b 점검 D2: 처리결과 기록은 발송 단계 전에 받아 둔 줄(b0) / 보내기 기록은 보낸 뒤 줄", G.recFacts.Length == 2 && IsObject(G.recFacts[1]) && IsObject(G.recFacts[2])
        && InStr(G.recFacts[1].lines[1], " b0") && !InStr(G.recFacts[2].lines[1], " b0"))

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.restoreOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E10a 클립보드 복원 실패 안내(완료 - 0.6.0 UI/UX T3: 확인할 일이 붙으면 ⚠️)", LastTip() == "⚠️ [F3] 완료 · 클립보드 확인" && HasLog("CLIP"))
    Check("E10a2 클립보드 경고 -> 남은 선입력 키 취소 (툴팁 없음 - 7.7.0 점검 deq7)", Joined(G.kq) == "F3 끝 안내에 경고|툴팁없음")
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E10a3 경고 없는 완료 -> 선입력 취소 안 부름", G.kq.Length == 0 && InStr(LastTip(), "✅ [F3] 완료") == 1 && !InStr(LastTip(), " · "))
    ResetMock(), G.RQ := ResOK(), G.SQ := [SM({ recModal: true })], G.restoreOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E10b 클립보드 복원 실패(멈춤) = CLIP 로그만 (7.4.0: 멈춤 안내는 툴팁 한 줄 - tip 인자 없음)", G.halt.Length == 1 && G.halt[1].tail == "" && HasLog("CLIP")
        && G.halt[1].todo == "원래 클립보드 못 되돌림 - 붙여넣기 전 클립보드 확인")   ; 7.4.0 점검 wrap-2: 할 일(TODO 로그)

    ResetMock(), G.throwAt := "result"   ; 7.1.4: 처리결과는 [F3]·[F4]만 -> [F3]로
    try ExecuteStep4_SendMessage(false, true, true)
    Check("E11 예외 = 클립보드만 되돌리고 EndMacro", G.restores == 1 && Joined(G.ends) == "중단 - 오류" && G.halt.Length == 0)

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clickFail["title"] := true
    ExecuteStep4_SendMessage(false, false, false)
    Check("E12a 누르기 못 함 = 끝 정리 없음", G.ends.Length == 0 && G.halt.Length == 0 && G.restores == 1)
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clickFail["title"] := true, G.emergClear := true
    ExecuteStep4_SendMessage(false, false, false)
    Check("E12b 비상 중지가 이미 되돌림 = 다시 안 되돌림 (B15)", G.restores == 0)

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.recOpen := 1
    ExecuteStep4_SendMessage(false, false, false)
    Check("E13 내용 칸 앞 추천 창 확인 없음 (7.0.3 뺌) = 그대로 붙여넣기", G.halt.Length == 0 && G.pastes == 1 && G.recLight == 0 && G.recHeavy == 0)
    ; 7.0.3: 추천 창이 커서를 가져가면(커서 이름 '처리내용') 내용 칸 커서 확인(D1)이 키 없이 멈춤 - 빠진 확인 대신
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    G.FQ := [{ n: "제목", v: "", ct: 50004 }]
    Loop 60
        G.FQ.Push({ n: "처리내용", v: "", ct: 50004 })
    ExecuteStep4_SendMessage(false, false, false)
    Check("E13b 추천 창이 커서를 가져감 = '내용' 칸 커서 확인 안 됨으로 멈춤 (지우기·붙여넣기 없음)", G.halt.Length == 1 && InStr(G.halt[1].why, "'내용' 칸 커서 확인 안 됨") && G.sendTexts == 1 && G.pastes == 0 && G.sends.Length == 1)
    ; 7.0.3 제목 반영 확인 (고친 부분 점검 rC-1): 제목 칸 값이 넣은 제목과 다르면(글자가 덜 들어감) 내용 칸을 누르지 않고 멈춤
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.TQ := [{ n: "제목", v: "[LG", ct: 50004 }]
    ExecuteStep4_SendMessage(false, false, false)
    bodyClicked := false
    for c in G.clicks
        if (c == "body")
            bodyClicked := true
    Check("E13c 제목 값이 덜 들어감 = '제목 입력 확인 안 됨'으로 멈춤 (내용 칸 누름·붙여넣기 없음)", G.halt.Length == 1 && InStr(G.halt[1].why, "제목 입력 확인 안 됨") && !bodyClicked && G.pastes == 0)
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.TQ := [{ n: "제목", v: "[LG", ct: 50004 }, { n: "제목", v: SendTitleText, ct: 50004 }]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E13d 제목 값이 늦게 다 들어옴 = 기다렸다가 그대로 진행", G.halt.Length == 0 && G.pastes == 1)

    ; (7.1.4: 처리결과는 팝업 [F3]·[F4]만 - 아래 처리결과 시험은 [F3](보내기)로)
    ResetMock(), F3ResultTarget := "", G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E14 처리결과 끔 = 처리결과 읽기 없이 완료", Joined(G.ends) == "완료" && G.rCount == 0 && HasLog("(설정 창 동작 탭 F3 처리결과 비어 있음)"))

    ResetMock(), G.RQ := [View()], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E15 처리결과 연필 뒤 막힘 = F3 멈춤(입력 안 함)", G.halt.Length == 1 && G.halt[1].stage == "처리결과" && G.sendTexts == 0 && InStr(G.halt[1].done, "편집 모드"))
    ; 2026-10-26 (A5): 요소 정보 범위에 로딩 표시(50017)·찾던 이름(want)을 넘김
    Check("E15b 요소 정보에 want('저장'·'취소'·'처리결과'·'처리결과 편집')와 50017", G.halt.Length == 1 && G.halt[1].hasHint && Joined(G.halt[1].els.want) == "저장,취소,처리결과,처리결과 편집"
        && InStr("," Joined(G.halt[1].els.cts) ",", ",50017,"))

    ResetMock(), G.RQ := [RF({ row: E("row"), rowValue: "응대중" })], G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E16 처리결과 칸 못 찾음 = 경고 들고 완료 (0.6.0 T3: ⚠️)", Joined(G.ends) == "완료" && LastTip() == "⚠️ [F3] 완료 - 보내기·변수삭제 · 처리결과 못 바꿈")
    Check("E16b 처리결과 못 바꿈 경고 -> 남은 선입력 키 취소 (툴팁 없음 - 7.7.0 점검 deq7)", Joined(G.kq) == "F3 끝 안내에 경고|툴팁없음")

    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.clipOk := false
    ExecuteStep4_SendMessage(false, false, false)
    Check("E17 클립보드에 내용 못 넣음 = 붙이지 않고 멈춤 (f3 15장 4)", G.halt.Length == 1 && InStr(G.halt[1].why, "클립보드에 내용을 넣지 못함") && G.pastes == 0)

    ; 점검 C2: 처리결과 [저장] 확인 안 됨(unconf) 뒤 발송업무 단계에서 멈추면 그 사실이 멈춤의 '이미 끝난 일'에 (WARN 파일은 따로 안 씀 - 멈춤 파일 하나)
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk()], G.SQ := [Both()], G.FQ := [0]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E18 C2 처리결과 확인 안 됨 뒤 제목 D1 멈춤 -> '이미 끝난 일'에 [저장] 누름", G.halt.Length == 1 && G.halt[1].stage == "제목 입력"
        && InStr(G.halt[1].done, "처리결과 - [저장] 누름 -> 저장 확인 안 됨") && InStr(G.halt[1].done, "1번 누름") && G.halt[1].tail == "" && G.recs.Length == 0)   ; 7.4.0: 화면 안내 문구 없음 ('이미 끝난 일'은 STOP 줄·오류 파일)
    ResetMock(), G.RQ := [View(), EditM(), EditM(), Pick(), ValOk()], G.SQ := [SM({})]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E18b C2 처리결과 확인 안 됨 뒤 칸 못 찾음 멈춤 -> '이미 끝난 일'에 [저장] 누름", G.halt.Length == 1 && G.halt[1].stage == "발송업무" && InStr(G.halt[1].done, "[저장] 누름 -> 저장 확인 안 됨"))
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.FQ := [0]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E18c 처리결과 정상 뒤 멈춤 -> '이미 끝난 일'에 처리결과 없음", G.halt.Length == 1 && G.rCount >= 1 && !InStr(G.halt[1].done, "처리결과"))

    ; 7.1.4 (사용자 요청 2026-10-26): 팝업 [F1]·[F2]는 처리결과를 손대지 않음 / [F3]·[F4]만 처리결과
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E19 [F1] 처리결과 읽기·누르기 없이 발송업무 완료", Joined(G.ends) == "완료" && G.rCount == 0 && HasLog("처리결과 단계 건너뜀 (팝업 [F1]·[F2]") && Joined(G.clicks) == "title,body")
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(true, false, false)
    Check("E19b [F2] 처리결과 손대지 않음", Joined(G.ends) == "완료" && G.rCount == 0)
    ResetMock(), G.RQ := ResOK(), G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(true, true, true)
    Check("E19c [F4] 처리결과 바꾸고 저장 뒤 보내기", Joined(G.ends) == "완료" && InStr(Joined(G.clicks), "pencil,combo,opt,save,title,body") && G.resets == 1)

    ; 7.1.4 (사용자 요청 2026-10-26): F3 시작 때 상담 결과 추천 창이 떠 있으면 '적용'을 누르고 닫힘 확인 뒤 이어서
    AOpen() => { ok: true, open: true, btn: 0, btnCount: 0 }
    AClosed() => { ok: true, open: false, btn: 0, btnCount: 0 }
    ABtn(en := 1, n := 1) {
        ap := E("apply", 1203, 810, 54, 33), ap.enabled := en   ; (이름 b는 바깥 B(내용 칸)와 같은 변수가 됨 - 대소문자 무시)
        return { ok: true, open: true, btn: (n == 1) ? ap : 0, btnCount: n }
    }
    ResetMock(), G.AQ := [AClosed()], G.RQ := ResOK(), G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E20 추천 창 없음 = 가벼운 읽기 1번, 누르지 않음", Joined(G.ends) == "완료" && G.aCount == 1 && !HasLog("'적용'"))
    ResetMock(), G.AQ := [AOpen(), ABtn(), AClosed()], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E21 [F1] 추천 창 -> '적용' -> 닫힘 -> 처리결과 없이 발송업무", Joined(G.ends) == "완료" && Joined(G.clicks) == "apply,title,body" && G.rCount == 0
        && HasLog("추천 창이 떠 있음 -> '적용' 누름") && HasLog("'적용' -> 닫힘 확인"))
    ResetMock(), G.AQ := [AOpen(), ABtn(), AClosed()], G.RQ := [EditM(), EditM(), Pick(), ValOk(), Saved()], G.SQ := [Both()], G.BQ := [OkScan(), Emptied()]
    ExecuteStep4_SendMessage(false, true, true)
    Check("E21b [F3] 추천 창 '적용' -> 편집 모드 처리결과 바꾸고 저장 -> 보내기", Joined(G.ends) == "완료" && InStr(Joined(G.clicks), "apply,combo,opt,save,title,body") && G.resets == 1)
    ResetMock(), G.AQ := [AOpen(), ABtn(1, 2)], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E22 '적용' 단추 2개 = 누르지 않고 멈춤", G.halt.Length == 1 && G.halt[1].stage == "추천 창 적용" && InStr(G.halt[1].why, "2개(여럿") && G.clicks.Length == 0 && G.sendTexts == 0 && G.halt[1].hasHint)
    ResetMock(), G.AQ := [AOpen(), ABtn(1, 0)], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E22b '적용' 단추 못 찾음 = 멈춤", G.halt.Length == 1 && InStr(G.halt[1].why, "'적용' 단추 못 찾음") && G.clicks.Length == 0)
    ResetMock(), G.AQ := [AOpen(), ABtn(0)], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E22c '적용' 사용 불가 = 멈춤", G.halt.Length == 1 && InStr(G.halt[1].why, "사용 불가") && G.clicks.Length == 0)
    ResetMock(), G.AQ := [AOpen(), ABtn(-1), AClosed()], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E22d '적용' 사용 가능 판정 불가 = 그대로 누름", Joined(G.ends) == "완료" && G.clicks.Length >= 1 && G.clicks[1] == "apply")
    ResetMock(), G.AQ := [AOpen(), ABtn(), AOpen()], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E23 '적용' 뒤 안 닫힘 = 다시 안 누르고 멈춤", G.halt.Length == 1 && InStr(G.halt[1].why, "닫히지 않음") && Joined(G.clicks) == "apply" && InStr(G.halt[1].done, "1번 누름") && G.sendTexts == 0)
    ResetMock(), G.AQ := [{ ok: false, open: false, btn: 0, btnCount: 0 }], G.SQ := [Both()]
    ExecuteStep4_SendMessage(false, false, false)
    Check("E24 추천 창 읽기 실패 = 여기서는 넘어감 (뒤 단계 확인이 막음)", Joined(G.ends) == "완료" && G.aCount == 1)
    ResetMock(), G.AQ := [AOpen(), ABtn()], G.SQ := [Both()], G.clickFail["apply"] := true
    ExecuteStep4_SendMessage(false, false, false)
    Check("E25 '적용' 누르기 못 함 = 끝 정리 없음(handled)", G.ends.Length == 0 && G.halt.Length == 0 && Joined(G.clicks) == "apply")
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

#NoTrayIcon
#SingleInstance Off
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [6단계 흉내 실행] f2_mock_test.ahk T1~T15를 실제 v7 블록(make_t6.ps1 -> t6_blocks.ahk)으로 + D5 연속 2번 + f2 10장 3번 (a)~(d) + 1부·2부 전체 흐름
;  - 창·키·클립보드·크롬을 건드리지 않음 (Send·클립보드·창 함수·FlowScan·UIAHelper·SafeClick·StopMacro는 가짜)
#Include 생성\t6_blocks.ahk

Out(s) => FileAppend(s "`n", "*", "UTF-8")
global PassN := 0, FailN := 0
Ck(name, cond, detail := "") {
    global PassN, FailN
    if (cond)
        PassN++
    else
        FailN++
    Out((cond ? "ok   " : "FAIL ") name (detail != "" ? "  | " detail : ""))
}

; ---------- 가짜 전역 ----------
global IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStep := "", BgStopNote := "", StopRecorded := false
global WaitScale := 0.3   ; 시험을 빠르게 (한도 x 0.3 - 최소 횟수는 그대로)
global CurrentContractNo := "", CurrentProductGroup := "", CurrentPhoneNumber := "", TargetChromeHwnd := 1, SoftphoneChromeHwnd := 0   ; (0.9.0: F2CsmsFrontHwnd가 등록한 소프트폰 창을 뺌)
global CurrentProductGroups := ""   ; 0.19.0 F3 납부방법 줄 제품군 (Shift+F2 여러 제품군)
global Step3Context := {}, Step3ClipBak := "", Step3ClipBakAll := "", PendingRelease := "", IsWaitingCall := false
global LastProdSearch := { term: "", sig: "" }, F2RecMenuPending := false
global AiClickTick := 0, AiClickContract := "", RecShownTick := 0
global RecommendWatchStartTick := 0, RecommendWatchActive := false, RecommendWatchMaxMs := 20000, RecommendWaitSec := 20
global ContractNoPattern := "^[1-9]\d{7}$", DummyContractNo := "12345678"   ; 7.0.3: 실행 파일과 같은 8자리
; (0.6.0: SettingsFile 전역을 뺌 - 설정 파일 없음 갈래가 없어짐)
global ProductMap := Map("정수기", { mid: "정수기", midIndex: 1, subIndex: 1 })
; (0.6.0 전반 점검 A1: F2가 Configs.Product.Load()를 더 부르지 않아 그 흉내 줄을 뺌)
global FakeClipboard := "", FakeFocus := 0, FocusOverride := "", NoTypeEcho := false, MsgRet := "OK"
global Sent := [], Tips := [], Logs := [], Stops := [], Runs := [], Clicks := [], ClickQ := [], InnerQ := []
global Restores := 0, MenuShown := 0, HistShown := 0, ActivateRet := true, ActivateN := 0, CopyQ := []   ; (7.8.0: 업무.txt 3차 흉내 WorkTextRet·BlockRet을 뺌)
global Recs := [], TabSelFixed := ""   ; 점검 고침(2026-10-24): StopRecord(WARN) 기록 / 탭 선택 상태 고정값 ("" = 누르기 전 0·누른 뒤 1)
global SaveN := 0, HudN := 0, SavedNo := "", SavedProd := ""   ; 2차 점검 G3: 상태 저장·HUD 갱신 흉내 기록
global Begun := [], Typed := []   ; 0.2.0 점검: 가짜 BeginMacro가 받은 작업 이름 / 0.2.1: SendText로 넣은 글
class KeyQ {   ; 0.2.1 점검 gap-4: Shift+F2 시작 전 거절이 '같은 키 두 번 뒤 미리 누른 키 안 받음'을 푸는지 (선입력의 다른 값은 t10)
    static dupBlock := false
}
; (0.6.0 사용자 선택 H2-3: 탭 전환 실패 진단 DrawerTabFailDiag를 빼며 그 흉내·DiagCalls도 뺌 - 아래 DG6·DG7은 멈춤 동작만 봄)
global ScrollArgs := []   ; 최적화 ENG-5: ScrollToTopFor가 넘겨받은 스캔
global CopyN := 0         ; 최적화 GAP-5: 복사 횟수
global MinMaxRet := 0, MacroStartTick := 0   ; 7.3.0: 상담 창 최소화(-1) 흉내 / 작업 시작 시각(읽는 사이 끼어든 작업) (0.12.0: 추천 메뉴 저절로 닫기 센 수 RecMenuGoneN을 뺌)
global TitleRet := "콜센터 | 고객 | Salesforce", RestoreOnActivate := false, KeysUpCalls := []   ; 7.3.0 점검: 앞 탭 제목 / 창을 앞으로 가져오면 최소화 풀림 / 키 떼기 기다림(그때 작업 중인지) (0.12.0: 저절로 닫기 타이머 기록 TimerLog·FakeSetTimer를 뺌)
global TargetHwndRet := 1   ; 7.3.0 점검 fix-9: 상담 창 찾기 결과 (0.12.0: 저절로 닫기의 이유 로그 표시 RecMenuWhyLogged를 뺌)
global OptCurrent := Map()   ; 0.15.0 구간 켜기·끄기 (StageOn이 읽음 - 시험이 끌 때만 넣고 되돌림)
WaitSelectKeysUp() {
    global KeysUpCalls, IsMacroRunning
    KeysUpCalls.Push(IsMacroRunning ? 1 : 0)
}

; ---------- 가짜 함수 ----------
FakeSend(k) {
    global Sent
    Sent.Push(k)
}
FakeSendText(t) {
    global Sent, FakeFocus, NoTypeEcho, Typed
    Sent.Push("TEXT"), Typed.Push(t)   ; (0.2.1: 넣은 글 - 구독계약번호 칸에 첫 번호만인지)
    if (IsObject(FakeFocus) && !NoTypeEcho)
        FakeFocus.v := t
}
FakeSendEvent(k) => FakeSend(k)
FakeSendInput(k) => FakeSend(k)
FakeClipWait(*) => true
global ClipAllThrow := false   ; 0.6.0 사용자 선택 D5: 참이면 다음 ClipboardAll()이 오류를 던짐 (클립보드를 잡은 다른 프로그램 흉내 - 한 번만)
FakeClipboardAll(*) {
    global ClipAllThrow
    if (ClipAllThrow) {
        ClipAllThrow := false
        throw Error("클립보드 열기 실패 (시험)")
    }
    return ""
}
FakeToolTip(*) => 0
FakeMsgBox(*) => MsgRet
FakeWinExist(*) => 1
global FrontA := 0   ; 0.20.0: WinActive("A") 흉내 - 앞 창 번호 (기본 0 = 상담 창이 앞이 아님 -> 예전 시험은 지금 길 그대로 / 상담 창 번호 1이면 세일즈포스 화면 F2)
FakeWinActive(t := "", *) => (t == "A") ? FrontA : 1
FakeWinGetTitle(*) => TitleRet   ; (7.3.0 점검 recmenu-1: 앞 탭 제목 - 기본은 세일즈포스 상담 화면)
FakeWinGetMinMax(*) => MinMaxRet
Tip(msg, ms := 2000, bg := "", mem := true) {   ; (0.6.0 T1: 셋째 인자 바탕 종류 - 가짜는 받기만)
    global Tips
    Tips.Push(msg)
}
HideTip() => 0
Log(msg, rawTail := "") {
    global Logs
    Logs.Push(msg)
}
SetStep(n) {
    global MacroStep
    MacroStep := n
}
CanStartMacro(quiet := false) => !(IsMacroRunning || IsConfirming)
BeginMacro(name, keep := false) {
    global IsMacroRunning, MacroName, MacroStep, BgStopNote
    IsMacroRunning := true, MacroName := name, MacroStep := "", BgStopNote := ""
    Begun.Push(name)   ; 0.2.0 점검: 시작한 작업 이름 (Shift+F2 1부 이름)
}
EndMacro(result := "") {
    global IsMacroRunning, Runs, MacroName
    if (IsMacroRunning)
        Runs.Push(result)
    IsMacroRunning := false, MacroName := ""
}
StopMacro(reason, opt := 0) {
    global Stops, IsMacroRunning, MacroStep, BgStopNote
    if (!IsMacroRunning && OptGet(opt, "run", "") == "")
        return ""
    els := OptGet(opt, "els", 0)
    ; (7.4.0 점검: todo = 로그 'TODO' 줄로 남길 할 일 - F2Stop·RecStop이 넘김)
    Stops.Push({ reason: reason, step: MacroStep, done: BgStopNote, tip: OptGet(opt, "tip", ""), todo: OptGet(opt, "todo", ""), cts: IsObject(els) ? els.cts : -9, focus: IsObject(els) ? els.focus : false })
    c := OptGet(opt, "cleanup", 0)
    if IsObject(c)
        c.Call()
    if (IsMacroRunning)
        EndMacro(OptGet(opt, "result", "중단 - " reason))
    return "오류_시험.log"
}
StopRecord(reason, opt := 0) {   ; 점검 C3: '확인 안 됨' 기록 흉내 (멈추지 않음)
    global Recs
    els := OptGet(opt, "els", 0)
    Recs.Push({ reason: reason, kind: OptGet(opt, "kind", "STOP"), cts: IsObject(els) ? els.cts : 0 })
    return "오류_시험.log"
}
global RestoreSeen := ""   ; 0.6.0 D5 (고친 부분 점검 C2): 가짜 되돌리기가 불릴 때의 두 백업 값 '글|서식' (멈춤 정리가 무엇을 되돌리려 했는지)
RestoreStep3Clipboard() {
    global Restores, Step3ClipBak, Step3ClipBakAll, RestoreSeen
    if (RestoreSeen == "안 불림")   ; 시험이 '안 불림'을 넣어 둔 때의 첫 부름만 (멈춤 정리 뒤 1부 끝 정리가 또 불러 빈 값으로 덮지 않게)
        RestoreSeen := Step3ClipBak "|" (IsObject(Step3ClipBakAll) ? "(서식)" : Step3ClipBakAll)
    Restores++
    Step3ClipBak := "", Step3ClipBakAll := ""
}
SafeClick(t, post := 50) {
    global ClickQ, Clicks, FakeFocus, FocusOverride
    if (TreeElGone(t)) {   ; 0.0.2: 사라진 요소 -> 실제처럼 누르지 않고 '다시 그려짐'으로 멈춤 (StopForBgClickFail 흉내 - 누른 기록은 'gone')
        Clicks.Push("gone")
        StopMacro("누르지 못함 - 찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)")
        return false
    }
    ok := ClickQ.Length ? ClickQ.RemoveAt(1) : true
    Clicks.Push((IsObject(t) && t.HasOwnProp("tag")) ? t.tag : "?")
    if (IsObject(t) && t.HasOwnProp("tag") && (t.tag == "prod" || t.tag == "symp") && !FakeScan.tabClickScans.Has(t.tag))
        FakeScan.tabClickScans[t.tag] := FakeScan.drawerScans   ; 최적화 F2-1 시험: 처음 누른 때까지의 서랍 스캔 수
    if (ok && IsObject(t) && t.HasOwnProp("fname"))
        FakeFocus := (FocusOverride == "none") ? 0 : (IsObject(FocusOverride) && (!FocusOverride.HasOwnProp("only") || FocusOverride.only == t.fname)) ? FocusOverride : { n: t.fname, ct: t.fct, v: "" }   ; (0.20.1: only = 그 칸을 누를 때만)
    return ok
}
; 0.0.2: 찾아 둔 요소 사라짐 판정 흉내 (요소에 gone: true면 사라짐 - 실제 TreeElGone은 UIA 호출이라 t3_real에서 시험)
TreeElGone(t) => (IsObject(t) && t.HasOwnProp("gone") && t.gone)
ClickList() {   ; 누른 기록을 쉼표로 (0.0.2 시험)
    global Clicks
    s := ""
    for c in Clicks
        s .= ((s == "") ? "" : ",") c
    return s
}
CountTag(tag) {
    global Clicks
    n := 0
    for c in Clicks
        n += (c == tag)
    return n
}
GetTargetChromeHwnd() => TargetHwndRet   ; (7.3.0 점검 fix-9: 상담 창 찾기 결과 - 기본 1)
ActivateWin(*) {
    global ActivateRet, ActivateN, RestoreOnActivate, MinMaxRet
    ActivateN++
    if (RestoreOnActivate && ActivateRet)   ; 7.3.0 점검 sweep-2: 최소화된 창을 앞으로 가져오면 복원됨
        MinMaxRet := 0
    return ActivateRet
}
GetWinRect(*) => [0, 0, 1936, 1048]
global FakeWebOff := 129   ; 0.21.0 웹 화면 위 = 창 위 + FakeWebOff (WebTopY 가짜 - 업무 PC 최대화 창 129)
WebTopY(h, wr := 0) => (IsObject(wr) ? wr[2] : GetWinRect(h)[2]) + FakeWebOff
global FakeWebLeft := 8   ; 0.23.0 웹 화면 왼쪽 = 창 왼쪽 + FakeWebLeft (WebLeftX 가짜 - 업무 PC 최대화 크롬 8 = 예전 창 왼쪽 기준)
WebLeftX(h, wr := 0) => (IsObject(wr) ? wr[1] : GetWinRect(h)[1]) + FakeWebLeft
ReleaseModifiers(*) => 0
CopySelection(*) {
    global CopyQ, CopyN
    CopyN++   ; 최적화 GAP-5 시험: 복사 횟수
    return CopyQ.Length ? Trim(CopyQ.RemoveAt(1), " `t`r`n") : ""   ; (0.6.0 점검 R2: 실제 CopySelection처럼 앞뒤 빈칸·줄바꿈을 지움)
}
; (7.8.0: F2 3차(업무.txt 지금 고객 묶음) 흉내 GetWorkText·ExtractCurrentWorkBlock을 뺌 - 실행 파일에서 빠짐)
SaveSessionState(*) {   ; 2차 점검 G3: 저장한 횟수와 그때의 계약번호·제품군 (D4로 멈춰도 저장되는지)
    global SaveN, SavedNo, SavedProd, CurrentContractNo, CurrentProductGroup
    SaveN++, SavedNo := CurrentContractNo, SavedProd := CurrentProductGroup
}
UpdateHud() {
    global HudN
    HudN++
}
; 7.7.0 선입력: 계약번호 확인창 앞에서 남은 키 취소 (부른 이유만 적음 - D절 확인창 시험)
global KQCancels := [], KQCancelAtRead := []   ; (0.2.0 점검 gap-1: 취소할 때 CSMS 계약 목록을 읽은 수 - 읽은 뒤 취소인지)
KeyQueueCancel(why, showTip := true) {
    global KQCancels
    KQCancels.Push(why), KQCancelAtRead.Push(FakeScan.csmsN)
    return false
}
WinTitleChanged(*) => true
global SymMenuN := 0   ; 0.22.0: 증상 팝업을 띄운 수 (증상 팝업 먼저 - 다른 증상이어도 팝업을 두 번 띄우지 않는지)
ShowSymptomMenu() {
    global SymMenuN
    SymMenuN++
    PopupManager.active := "symptom", PopupManager.IsOpen := true
}
ShowRecommendMenu() {
    global MenuShown
    MenuShown++
}
ShowHistoryMenu() {
    global HistShown
    HistShown++
}
class PopupManager {
    static IsOpen := false, active := "", Busy := false, cfg := 0   ; Busy: 고른 작업 처리 중 (7.3.0 - 저절로 닫기는 0.12.0에서 뺌, 값 자리는 그대로) / cfg: Show가 받은 설정
    static IsActive(id) => (this.active == id)
    static Show(config) {   ; 7.3.0 점검 recmenu-3: 실제 ShowRecommendMenu 시험용
        this.active := config.id, this.IsOpen := true, this.cfg := config
    }
    static Close() {
        this.active := "", this.IsOpen := false
    }
}
class UIAHelper {
    static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
        nameOk := true   ; (점검 A5 2026-10-24 공통: GetFocused에 이름 읽기 성공 표시가 더해짐 - 가짜는 늘 성공)
        global FakeFocus
        name := "", value := "", ct := 0
        if !IsObject(FakeFocus)
            return false
        name := FakeFocus.n, ct := FakeFocus.ct, value := FakeFocus.v
        return true
    }
    static NameShown(n, lab := -1) => n
    static GetValue(el, &hasPat := false) => (hasPat := true, FakeScan.searchVal)   ; 0.20.0 서랍 'Search' 칸 값 (F2ResumeDrawerRead - 0.20.1 정리: FakeScan.ValueOf에서 옮김)
    static ScrollToTopFor(h, cond, fn, sc := 0) {   ; 최적화 ENG-5 시험: 넘겨받은 스캔(마커)을 기록 / 스크롤은 못 한 것으로 ("")
        global ScrollArgs
        ScrollArgs.Push(sc)
        return ""
    }
    static CondCT(*) => 0
    static InnerCheckState(t) {
        global InnerQ
        return InnerQ.Length ? InnerQ.RemoveAt(1) : 1
    }
    static expQ := [], expN := 0, expDef := -1
    static GetExpandState(el) {   ; 7.0.2 구독여부 다시 누르기 시험: 콤보 펼침 상태 (큐가 비면 expDef - 기본 -1 = 판정 불가)
        this.expN++   ; (0.6.0 사용자 선택 C10: 다시 누르기 전 확인이 0.15초 x 대기배율 동안 0.05초마다 읽어 읽은 수가 시각에 따라 달라짐 -> '내내 접힘'은 expDef 0으로)
        return this.expQ.Length ? this.expQ.RemoveAt(1) : this.expDef
    }
}
class FakeScan {
    static lastScanOk := true, treeMixed := false, treeScrolled := false, recModalSeen := false
    static drawerFn := 0, treeFn := 0, treeQ := [], modalFn := 0, recFn := 0, entry := 0, inlineFn := 0
    static waitItemQ := [], waitArgs := [], treeScans := 0
    static drawerScans := 0, tabClickScans := Map()   ; 최적화 F2-1 시험: 서랍 스캔 수 / 탭을 누른 때까지의 서랍 스캔 수 (탭 tag -> 수)
    static Reset() {
        this.lastScanOk := true, this.treeMixed := false, this.treeScrolled := false, this.recModalSeen := false
        this.drawerFn := 0, this.treeFn := 0, this.treeQ := [], this.modalFn := 0, this.recFn := 0, this.entry := 0, this.inlineFn := 0
        this.waitItemQ := [], this.waitArgs := [], this.treeScans := 0
        this.drawerScans := 0, this.tabClickScans := Map(), this.entryRec := false, this.markN := 0
        this.applyFn := 0, this.applyN := 0, this.kept := 0
        this.modalCalls := 0, this.csmsRes := 0, this.csmsN := 0, this.csmsH := 0, this.keptRun := []
        this.resumeRes := 0, this.resumeN := 0, this.searchVal := "", this.resumeFn := 0, this.resumeKeep := false
    }
    ; 0.20.0 세일즈포스 화면 F2: 상담 레코드 칸 읽기 흉내 (resumeRes 없으면 읽기 실패) / 서랍 'Search' 칸 값
    static resumeRes := 0, resumeN := 0, searchVal := "", resumeFn := 0   ; (resumeFn: 부를 때마다 결과를 정함 - 2부 [저장] 앞뒤)
    static resumeKeep := false   ; 0.20.1: 참이면 읽을 때 결정 읽기 기억(kept)을 바꿈 (실제 Keep 흉내 - 저장 확인 칸 읽기가 되돌리는지)
    static ScanF2Resume(h, a, b, vals := true, keep := true) {   ; (0.20.1 정리: vals·keep 인자 - keep 거짓이면 기억을 바꾸지 않음)
        this.resumeMinY := a   ; 0.21.0: 위쪽 한계 (웹 화면 위 + 61)
        this.resumeN++
        if (this.resumeKeep && keep)
            this.kept := "F2이어 읽기"
        if (this.resumeFn)
            return this.resumeFn.Call()
        return this.resumeRes ? this.resumeRes : { ok: false, subRow: "", noRow: "", prodRow: "", prodN: 0, sympRow: "", sympN: 0, comboHas: false, comboVal: "", noEditHas: false, noEditVal: "" }
    }
    static ScanSearchToolDrawer(h, stateTab := "", aiRgn := 0) {
        if (aiRgn)
            this.lastAiRgn := aiRgn   ; 0.21.0: AI 추천 영역 (세로 = 웹 화면 위 + 61~481)
        this.drawerScans++
        d := this.drawerFn ? this.drawerFn.Call() : { isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: 0, aiOutside: 0 }
        this.recModalSeen := d.HasOwnProp("rec") ? d.rec : false
        ; 최적화 F2-1 (2026-10-24): 실제 스캔처럼 stateTab으로 고른 탭만 선택 상태를 읽음 (그 밖의 탭은 -1)
        ;  -> 탭 전 다시 읽기를 뺀 뒤 앞 스캔이 탭 상태를 함께 읽지 않으면 X1 시험(이미 선택 -> 누르지 않음)이 실패함
        d := d.Clone()
        for k in ["prodTab", "sympTab"]
            if (k != stateTab && IsObject(d.%k%))
                t := d.%k%.Clone(), t.selected := -1, d.%k% := t
        return d
    }
    static lastSel := ""   ; 0.0.2 f-2 시험: 마지막 목록 읽기의 선택 상태 인자
    static ScanDrawerTreeColumn(h, col, x, y, sel := 0) {
        this.lastSel := sel
        this.treeScans++
        this.treeMixed := false, this.treeScrolled := false
        r := this.treeQ.Length ? this.treeQ.RemoveAt(1) : this.treeFn ? this.treeFn.Call(col) : []
        if (r == "fail") {
            this.lastScanOk := false
            return []
        }
        this.lastScanOk := true
        if (r == "mixed") {
            this.treeMixed := true
            return []
        }
        if (r == "modal") {
            this.recModalSeen := true
            return []
        }
        this.recModalSeen := false
        return r
    }
    static WaitDrawerTreeItem(h, col, idx, x, y, ms, prevSig := "", kw := "", stale := "", selBefore := 0, sameOk := false, quick := false) {   ; (0.2.1 sameOk / 0.18.0 quick)
        this.waitArgs.Push({ col: col, idx: idx, ms: ms, prevSig: prevSig, kw: kw, stale: stale, selBefore: selBefore, sameOk: sameOk, quick: quick })
        it := this.waitItemQ.Length ? this.waitItemQ.RemoveAt(1) : 0
        if IsObject(it)
            it.listSig := "1:|" it.name   ; 실제 함수처럼 그 시점 목록 서명을 붙임
        return it
    }
    static TreeSignature(items) {
        sig := items.Length ":"
        for it in items
            sig .= "|" it.name
        return sig
    }
    static SelectedCount(items) {
        n := 0
        for it in items
            if (it.selected == 1)
                n++
        return n
    }
    static modalCalls := 0   ; 0.2.0: 추천 창 확인을 부른 수 (CSMS 탭이 앞이면 건너뜀)
    static IsRecommendModalOpen(h) => (this.modalCalls += 1, this.modalFn ? this.modalFn.Call() : 0)
    static csmsRes := 0, csmsN := 0, csmsH := 0   ; 0.2.0: CSMS 계약 목록 읽기 흉내 (결과 = CsmsContractPick + ok / 부른 수 / 0.9.0 읽은 창 번호)
    static ScanCsmsContracts(h) => (this.csmsN += 1, this.csmsH := h, this.csmsRes)
    static keptRun := []   ; 0.2.0 점검 csms-3: KeptToRun을 부른 때 (이름|태그|작업 중 1·0)
    static KeptToRun(name, tag) => this.keptRun.Push(name "|" tag "|" (IsMacroRunning ? 1 : 0))
    static markN := 0   ; 점검 N1: 흐름이 추천 창을 직접 확인해 켠 횟수 (MarkRecModal)
    static MarkRecModal() {
        this.recModalSeen := true, this.markN += 1
    }
    static ScanRecommendModal(h) => this.recFn.Call()
    ; 7.3.0: 추천 창 대화상자만 읽기 흉내 (applyFn 없으면 읽기 실패 - 예전 시험은 그대로 진행) / 실제처럼 결정 읽기 기억(kept)을 바꿈
    static applyFn := 0, applyN := 0, kept := 0, applyH := 0
    static ScanRecommendApply(h, wantBtn := true) {
        this.applyN++, this.kept := "추천적용 읽기", this.applyH := h   ; applyH: 읽은 창 (점검 fix-9)
        return this.applyFn ? this.applyFn.Call() : { ok: false, open: false, btn: 0, btnCount: 0 }
    }
    static entryRec := false   ; 7.0.3 시험: 시작 스캔(연필 찾기)에서 추천 창이 보였는지
    static ScanF2Entry(h, a, b) {
        this.recModalSeen := this.entryRec
        return this.entry
    }
    static ScanInlineSubFields(h, a, b, listY := false) {
        this.recModalSeen := false
        return this.inlineFn.Call()
    }
}

; 영역(요소) 흉내: tag(누른 기록용)·fname/fct(누르면 커서가 그 칸으로)
Rc(o := 0) {
    r := { x: 10, y: 500, w: 100, h: 20, cx: 60, cy: 510, ref: {} }
    if IsObject(o)
        for k, v in o.OwnProps()
            r.%k% := v
    return r
}
Row(name, sel, tag := "row") => Rc({ name: name, selected: sel, tag: tag })

ResetAll() {
    global
    IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStep := "", BgStopNote := ""
    CurrentContractNo := "", CurrentProductGroup := "", CurrentPhoneNumber := "", Step3Context := {}, Step3ClipBak := "", Step3ClipBakAll := ""
    LastProdSearch := { term: "", sig: "" }, F2RecMenuPending := false, AiClickTick := 0, AiClickContract := "", RecShownTick := 0
    FakeClipboard := "", FakeFocus := 0, FocusOverride := "", NoTypeEcho := false, MsgRet := "OK"
    Sent := [], Tips := [], Logs := [], Stops := [], Runs := [], Clicks := [], ClickQ := [], InnerQ := []
    Restores := 0, MenuShown := 0, HistShown := 0, ActivateRet := true, ActivateN := 0, CopyQ := []   ; (7.8.0: 업무.txt 3차 흉내 WorkTextRet·BlockRet을 뺌)
    Recs := [], TabSelFixed := ""
    SaveN := 0, HudN := 0, SavedNo := "", SavedProd := "", Begun := [], KQCancels := [], KQCancelAtRead := [], Typed := []
    ScrollArgs := [], CopyN := 0
    MinMaxRet := 0, PopupManager.Busy := false   ; 7.3.0
    TitleRet := "콜센터 | 고객 | Salesforce", RestoreOnActivate := false, KeysUpCalls := []   ; 7.3.0 점검
    TargetHwndRet := 1, FakeScan.applyH := 0, FrontA := 0   ; (0.20.0 앞 창)
    UIAHelper.expQ := [], UIAHelper.expN := 0, UIAHelper.expDef := -1
    StopRecommendWatcher()
    PopupManager.Close()
    FakeScan.Reset()
}
LastStop() => Stops.Length ? Stops[Stops.Length] : { reason: "", step: "", done: "", tip: "", todo: "", cts: 0, focus: false }
LastRun() => Runs.Length ? Runs[Runs.Length] : ""
CountLog(s) {   ; 7.3.0 점검 fix-2: 그 글이 든 로그 줄 수
    global Logs
    c := 0
    for l in Logs
        if InStr(l, s)
            c++
    return c
}
HasLog(s) {
    for l in Logs
        if InStr(l, s)
            return true
    return false
}
HasTip(s) {
    for t in Tips
        if InStr(t, s)
            return true
    return false
}

; =====================================================================
; A. 도우미 (f2_mock_test T1~T15를 실제 블록으로)
; =====================================================================
Out("== A. 도우미 ==")
item := Row("A", 0, "item")
StartUnit() {
    global IsMacroRunning
    ResetAll()
    IsMacroRunning := true
}
StartUnit(), FakeScan.treeQ := [[Row("A", 1)]]
Ck("T1 행 선택 바로 확인", ClickTreeItemVerified(1, 3, 1, item, 0, 0) == 1)
StartUnit(), FakeScan.treeQ := [[Row("A", -1)]], t := A_TickCount
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("T2 판정 불가 -1 바로 (고정 대기 없음 - w137)", r == -1 && (A_TickCount - t) < 150, r " / " (A_TickCount - t) "ms")
StartUnit(), FakeScan.treeFn := (c) => [Row("B", 1)]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("T3 행 이름 바뀜 -2 (한도까지 본 뒤)", r == -2 && HasLog("행 이름이 바뀜"), r)
StartUnit(), FakeScan.treeFn := (c) => (Clicks.Length >= 2) ? [Row("A", 1)] : [Row("A", 0)]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("T4 선택 미반영 -> 1번 다시 누름 -> 1 (c114)", r == 1 && Clicks.Length == 2 && HasLog("1회 다시 누름"), r " / 누름 " Clicks.Length)
StartUnit(), FakeScan.treeFn := (c) => [Row("A", 0)]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("T4b 다시 눌러도 0 -> 0 (누름 2번)", r == 0 && Clicks.Length == 2, r " / 누름 " Clicks.Length)
StartUnit(), FakeScan.treeFn := (c) => "modal"   ; 7.0.3: 누르기 전 확인은 뺌(부르는 쪽이 봄) -> 누른 뒤 확인 중 추천 창이면 -4, 다시 누르지 않음
Ck("T5 확인 중 추천 창 -4 (1번 누르고 다시 안 누름)", ClickTreeItemVerified(1, 3, 1, item, 0, 0) == -4 && Clicks.Length == 1)
StartUnit(), ClickQ := [false]
Ck("T6 클릭 거부 -3", ClickTreeItemVerified(1, 3, 1, item, 0, 0) == -3)
; 0.0.2 (사용자 2026-11-02 '다시 읽어 같은 행이면 누름'): 누르기 직전 찾아 둔 행이 사라졌으면 같은 열을 한 번 다시 읽어 같은 번호·이름 행을 누름
GoneRow(name, sel, tag := "gone") => Rc({ name: name, selected: sel, tag: tag, gone: true })
StartUnit(), FakeScan.treeQ := [[Row("A", 1)]]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("RG1 안 사라짐 -> 지금과 같음 (찾아 둔 행을 누름, 다시 읽기 로그 없음)", r == 1 && ClickList() == "item" && !HasLog("다시 그려짐"), r " / " ClickList())
StartUnit(), FakeScan.treeQ := [[Row("A", 0, "new")], [Row("A", 1)]]
r := ClickTreeItemVerified(1, 2, 1, GoneRow("A", 0), 0, 0)
Ck("RG2 사라짐 + 같은 번호·이름 -> 다시 읽은 새 행을 누름 (로그)", r == 1 && ClickList() == "new" && Stops.Length == 0
    && HasLog("UIA  목록 행이 다시 그려짐 -> 다시 읽은 같은 행을 누름 (2열 1번)"), r " / " ClickList())
StartUnit(), FakeScan.treeQ := [[Row("B", 0, "new")]]
r := ClickTreeItemVerified(1, 3, 1, GoneRow("A", 0), 0, 0)
Ck("RG3 사라짐 + 이름 다름 -> 찾아 둔 요소로 SafeClick -> '다시 그려짐' 멈춤 -3", r == -3 && ClickList() == "gone" && Stops.Length == 1 && InStr(LastStop().reason, "다시 그려짐")
    && HasLog("UIA  목록 행이 다시 그려짐 -> 다시 읽은 1번 행 이름이 다름 -> 찾아 둔 요소로 누름 (3열 1번)") && FakeScan.treeScans == 1, r " / " ClickList())
StartUnit(), FakeScan.treeQ := [[Row("A", 0, "new")]]
r := ClickTreeItemVerified(1, 2, 2, GoneRow("A", 0), 0, 0)
Ck("RG3b 사라짐 + 행 수 모자람 -> 찾아 둔 요소로 (멈춤)", r == -3 && ClickList() == "gone" && HasLog("다시 읽은 목록 1행 -> 찾아 둔 요소로 누름 (2열 2번)"), r " / " ClickList())
StartUnit(), FakeScan.treeQ := ["fail"]
r := ClickTreeItemVerified(1, 3, 1, GoneRow("A", 0), 0, 0)
Ck("RG4 사라짐 + 다시 읽기 안 됨(스캔 false) -> 찾아 둔 요소로 (멈춤)", r == -3 && ClickList() == "gone" && Stops.Length == 1 && HasLog("다시 읽기 실패 -> 찾아 둔 요소로 누름 (3열 1번)"), r " / " ClickList())
StartUnit(), FakeScan.treeQ := ["modal"]
r := ClickTreeItemVerified(1, 3, 1, GoneRow("A", 0), 0, 0)
Ck("RG5 사라짐 + 다시 읽는 동안 추천 창 -> -4, 누르지 않음·멈추지 않음 (다시 읽기는 선택 상태 계산 안 함 - f-2)", r == -4 && FakeScan.lastSel == 0 && Clicks.Length == 0 && Stops.Length == 0 && HasLog("추천 창이 서랍을 덮음 -> 누르지 않음 (3열 1번)"), r " / " ClickList())
StartUnit(), FakeScan.treeQ := [[GoneRow("A", 0, "new")]]
r := ClickTreeItemVerified(1, 3, 1, GoneRow("A", 0), 0, 0)
Ck("RG7 다시 읽은 행마저 사라짐 -> 다시 찾지 않고 SafeClick이 멈춤 (다시 읽기 1번)", r == -3 && ClickList() == "gone" && FakeScan.treeScans == 1 && HasLog("다시 읽은 같은 행을 누름"), r " / 읽기 " FakeScan.treeScans)
; '선택 미반영 -> 1회 다시 누름' 쪽: 확인 중 새로 읽은 행(fresh)이 누르기 전에 사라짐
StartUnit(), FakeScan.treeFn := (c) => CountTag("new2") ? [Row("A", 1)] : HasLog("1회 다시 누름") ? [Row("A", 0, "new2")] : [GoneRow("A", 0, "stale")]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("RG6 다시 누름 쪽 사라짐 + 같은 행 -> 다시 읽은 새 행을 누름 -> 1", r == 1 && ClickList() == "item,new2" && HasLog("다시 읽은 같은 행을 누름 (3열 1번)") && Stops.Length == 0, r " / " ClickList())
StartUnit(), FakeScan.treeFn := (c) => HasLog("1회 다시 누름") ? "modal" : [GoneRow("A", 0, "stale")]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("RG6b 다시 누름 쪽 사라짐 + 추천 창 -> -4 (다시 누르지 않음)", r == -4 && ClickList() == "item" && Stops.Length == 0 && HasLog("추천 창이 서랍을 덮음 -> 누르지 않음"), r " / " ClickList())
StartUnit(), FakeScan.treeFn := (c) => HasLog("1회 다시 누름") ? [Row("B", 0, "new2")] : [GoneRow("A", 0, "stale")]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0)
Ck("RG6c 다시 누름 쪽 사라짐 + 이름 다름 -> 찾아 둔(확인 중 읽은) 요소로 -> 멈춤 -3", r == -3 && ClickList() == "item,gone" && Stops.Length == 1 && HasLog("행 이름이 다름 -> 찾아 둔 요소로 누름"), r " / " ClickList())
; 0.2.1 점검 drawer-1: redo 표시 (누를 행을 새 행으로 바꿨거나 1회 다시 누름)
StartUnit(), FakeScan.treeQ := [[Row("A", 1)]], rd := ""
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0, &rd)
Ck("RD1 찾아 둔 행을 한 번 눌러 확인 -> redo 거짓", r == 1 && rd == false, rd)
StartUnit(), FakeScan.treeQ := [[Row("A", 0, "new")], [Row("A", 1)]], rd := ""
r := ClickTreeItemVerified(1, 2, 1, GoneRow("A", 0), 0, 0, &rd)
Ck("RD2 누르기 직전 사라져 다시 읽은 새 행을 누름 -> redo 참", r == 1 && ClickList() == "new" && rd == true, rd)
StartUnit(), rd := "", FakeScan.treeFn := (c) => (Clicks.Length >= 2) ? [Row("A", 1)] : [Row("A", 0)]
r := ClickTreeItemVerified(1, 3, 1, item, 0, 0, &rd)
Ck("RD3 선택 미반영 -> 1회 다시 누름 -> redo 참", r == 1 && Clicks.Length == 2 && rd == true, rd)
Ck("T7 D2·D3 문구", F2SympStopWhy(1) == "" && F2SympStopWhy(0) == "증상 행 선택 안 됨 (다시 눌러도)" && F2SympStopWhy(-1) == "증상 행 선택 상태 못 읽음" && F2SympStopWhy(-2) == "증상 행 이름이 바뀜")
Ck("T8 D4 판정 (매핑된 이름은 속성 오류 없이 거짓 / 매핑 없음 참 / 빈 값 참 - 0.6.0 기본 검색어를 뺌)", !F2ProductUnmapped(" 정수기 ") && F2ProductUnmapped("공기청정기") && F2ProductUnmapped(""))
StartUnit()
fi := ""
FakeFocus := { n: "Search", ct: 50004, v: "" }, a1 := FocusCheck("Search", 50004, &fi)
FakeFocus := 0, a2 := FocusCheck("Search", 50004, &fi)
FakeFocus := { n: "다른칸", ct: 50004, v: "" }, a3 := FocusCheck("Search", 50004, &fi)
FakeFocus := { n: "Search", ct: 50000, v: "" }, a4 := FocusCheck("Search", 50004, &fi)
FakeFocus := { n: "처리내용", ct: 50030, v: "" }, a5 := FocusCheck("처리내용", 0, &fi)
Ck("T9 D1 커서 판정 1 / -1 / 0 / 0 / 이름만 1", a1 == 1 && a2 == -1 && a3 == 0 && a4 == 0 && a5 == 1, a1 " " a2 " " a3 " " a4 " " a5)
Part1Like() {
    global IsMacroRunning
    try {
        F2Step("제품 검색")
        FakeScan.recModalSeen := true
        if RecModalBlocks("제품 검색")
            return
        Out("  (여기 오면 안 됨)")
    } finally {
        if (IsMacroRunning)
            F2Stop("안내 없이 끝남")
        RestoreStep3Clipboard()
        F2AfterRun()
    }
}
StartUnit()
Part1Like()
Sleep(80)
Ck("T10 추천 창 멈춤 -> 정리 뒤 추천 메뉴 1번 (w141)", Stops.Length == 1 && LastStop().step == "제품 검색" && InStr(LastStop().reason, "추천 창") && Restores == 2 && MenuShown == 1 && LastStop().cts[1] == 50032
    , Stops.Length " / " LastStop().reason " / 복원 " Restores " / 메뉴 " MenuShown)
Ck("7.4.0 점검 tips-1: 1부 추천 창 가림 할 일(TODO) = 'F2 다시'", LastStop().todo == "추천 메뉴(F1~F4)로 추천 창 처리 뒤 F2 다시", LastStop().todo)
Part1Missed() {
    global IsMacroRunning
    try {
        F2Step("구독여부 'Y' 선택")
        return
    } finally {
        if (IsMacroRunning)
            F2Stop("안내 없이 끝남")
        F2AfterRun()
    }
}
StartUnit()
Part1Missed()
Ck("T11 놓친 return -> '안내 없이 끝남' 기록 (7.4.0: 안내 문구 tip 없음 - 툴팁 한 줄은 멈춤 도우미)", Stops.Length == 1 && LastStop().reason == "안내 없이 끝남" && !IsMacroRunning && LastStop().tip == "" && LastStop().todo == "")
StartUnit(), F2Step("저장 확인"), BgStopNote := "서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요."
F2Stop("x")
Ck("T12 [저장] 뒤 '이미 끝난 일' 전달 (#103)", InStr(LastStop().done, "다시 저장하지 마세요") && LastStop().step == "저장 확인")
StartUnit()
FakeScan.treeQ := [[]]
c1 := F2ListCleared(FakeScan.ScanDrawerTreeColumn(1, 3, 0, 0, 0))
FakeScan.treeQ := ["fail"]
c2 := F2ListCleared(FakeScan.ScanDrawerTreeColumn(1, 3, 0, 0, 0))
FakeScan.treeQ := ["mixed"]
c3 := F2ListCleared(FakeScan.ScanDrawerTreeColumn(1, 3, 0, 0, 0))
FakeScan.treeQ := [[Row("S", 1)]]
c4 := F2ListCleared(FakeScan.ScanDrawerTreeColumn(1, 3, 0, 0, 0))
Ck("T13·T14 D5 신호 (빈 목록만 / 실패·열 섞임·행 있음은 아님)", c1 && !c2 && !c3 && !c4, c1 " " c2 " " c3 " " c4)
Ck("T13b TreeCause", (FakeScan.treeMixed := true, TreeCause()) == " (목록 열 섞임)" && (FakeScan.treeMixed := false, FakeScan.treeScrolled := true, TreeCause()) == " (목록 스크롤됨)")
FakeScan.treeScrolled := false
StartUnit(), FakeScan.treeQ := ["fail", "fail", [Row("S", 0)]]
b := ScanTreeBaseline(1, 3, 0, 0)
StartUnit(), FakeScan.treeFn := (c) => "fail"
b2 := ScanTreeBaseline(1, 3, 0, 0)
Ck("T13c ScanTreeBaseline: 실패 뒤 성공 목록 / 끝내 실패 0", IsObject(b) && b.Length == 1 && b2 == 0)
Ck("T13d AiReclickSkipOk", AiReclickSkipOk("1", "1", 5, 9) && !AiReclickSkipOk("1", "2", 5, 9) && !AiReclickSkipOk("1", "1", 5, 3) && !AiReclickSkipOk("", "", 5, 9))

; T15 OnError가 finally보다 먼저 (1부 try 합치기의 전제)
global Order := []
RecErr(e, mode) {
    global Order
    Order.Push("OnError")
    return 1
}
ThrowInTry() {
    global Order
    try {
        throw Error("시험 오류")
    } finally {
        Order.Push("finally")
    }
}
OnError(ErrOut, 0)
OnError(RecErr, -1)
SetTimer(ThrowInTry, -1)
Sleep(200)
OnError(RecErr, 0)
OnError(ErrOut)
Ck("T15 OnError -> finally 순서", Order.Length == 2 && Order[1] == "OnError" && Order[2] == "finally")

; =====================================================================
; B. 2부 전체 흐름 (D5 연속 2번 4가지 + D2·D3 + Q11 + D1)
; =====================================================================
Out("== B. 2부 ==")
; 열린 서랍 흉내 - 탭 선택 상태는 그 탭을 누르기 전 0·누른 뒤 1 (TabSelFixed를 주면 그 값 고정 - 점검 X1 시험)
TabSel(tag) => (TabSelFixed != "") ? TabSelFixed : (CountTag(tag) ? 1 : 0)
OpenDrawer(util) => { isSearchOpen: true, utilityBtn: util, prodTab: Rc({ tag: "prod", selected: TabSel("prod") }), sympTab: Rc({ tag: "symp", selected: TabSel("symp") })
    , searchInput: Rc({ tag: "search", fname: "Search", fct: 50004 }), saveBtn: Rc({ tag: "save" }), aiBtn: 0, aiOutside: 0 }
global Symp := { name: "계약 관련", keyword: "계약 관련" }
Setup2(afterSave, modalAfterSave := 0, aiBtn := true, sympAfterClick := 0) {
    global
    ResetAll()
    CurrentContractNo := "23456789"
    Step3Context := { chromeHwnd: 1, prodInfo: { mid: "정수기", midIndex: 1, subIndex: 1 } }
    util := Rc({ tag: "util" })
    closedD := { isSearchOpen: false, utilityBtn: util, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: aiBtn ? Rc({ tag: "ai" }) : 0, aiOutside: 0 }
    FakeScan.drawerFn := () => (CountTag("util") == 1) ? OpenDrawer(util) : closedD
    sa := sympAfterClick ? sympAfterClick : [Row("S", 1)]
    AfterSaveQ := afterSave.Clone()
    FakeScan.treeFn := (c) => (CountTag("save") >= 1) ? (AfterSaveQ.Length ? AfterSaveQ.RemoveAt(1) : afterSave[afterSave.Length])
                           : (CountTag("symprow") >= 1) ? sa : [Row("old", 0)]
    FakeScan.waitItemQ := [Row("S", 0, "symprow")]
    FakeScan.modalFn := () => (CountTag("save") >= 1) ? modalAfterSave : 0
}
EmptyThenStay(rows*) => rows
; D5-1 3행 -> 빔 -> 빔 = 확인
Setup2([[Row("S", 1)], [], [], []])
ProcessStep3_Part2_Symptom(Symp)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("D5-1 [저장] 뒤 목록 비워짐 연속 2번 -> 완료", LastRun() == "완료" && Stops.Length == 0 && HasLog("비워짐 확인") && CountTag("util") == 2 && watchOn && AiClickContract == "" && Restores >= 1 && !Step3Context.HasOwnProp("chromeHwnd")
    , LastRun() " / 멈춤 " Stops.Length " / 접기 누름 " CountTag("util") " / 감시 " watchOn)
Ck("D5-1b 순서: AI 추천 -> 서랍 -> 탭 -> Search -> 행 -> 저장", CountTag("ai") == 1 && CountTag("symp") == 1 && CountTag("search") == 1 && CountTag("symprow") == 1 && CountTag("save") == 1)
; 최적화 F2-1: 탭 전 서랍 다시 읽기를 뺌 -> 탭을 누른 때까지 서랍 스캔 4번 (8단계 대기 1 + AI 추천 뒤 다시 읽기 1 + 서랍 열기 위치 안정 2 / 예전 5번)
Ck("F2-1 2부 탭 전 다시 읽기 없음 (탭 누를 때까지 서랍 스캔 4번)", FakeScan.tabClickScans.Has("symp") && FakeScan.tabClickScans["symp"] == 4
    , FakeScan.tabClickScans.Has("symp") ? FakeScan.tabClickScans["symp"] : "탭 안 누름")
Ck("D5-1c 증상 직전 목록 거부 없음 (staleSig 빈 값)·대기 한도 x 대기배율", FakeScan.waitArgs.Length == 1 && FakeScan.waitArgs[1].stale == "" && FakeScan.waitArgs[1].ms == WaitMs(5000) && FakeScan.waitArgs[1].prevSig == "1:|old")
Ck("D5-1d 0.18.0 증상 대기에는 quick을 넘기지 않음 (제품만 - 지금 규칙 그대로)", FakeScan.waitArgs.Length == 1 && FakeScan.waitArgs[1].quick == false)
; 0.21.0 웹 화면 위 기준: 업무 PC 최대화 창(웹 위 = 창 위 + 129)에서 예전 값 그대로 (AI 추천 영역 y 190~610 · [저장] 직전 칸 읽기 위쪽 190)
Ck("WEB-1 2부 AI 추천 영역 세로·[저장] 직전 칸 읽기 위쪽 = 예전 값 (웹 위 129 + 61·481)", FakeScan.HasOwnProp("lastAiRgn") && FakeScan.lastAiRgn.y1 == 190 && FakeScan.lastAiRgn.y2 == 610 && FakeScan.resumeMinY == 190
    , FakeScan.HasOwnProp("lastAiRgn") ? FakeScan.lastAiRgn.y1 "~" FakeScan.lastAiRgn.y2 " / " FakeScan.resumeMinY : "영역 없음")
FakeWebOff := 121   ; 보통 크기 창 (개발 PC 1497x872 실측)
Setup2([[Row("S", 1)], [], [], []])
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
FakeWebOff := 129
Ck("WEB-2 웹 위 = 창 위 + 121이면 영역·위쪽이 8 줄어듦 (182~602 · 182) · 완료 그대로", LastRun() == "완료" && FakeScan.lastAiRgn.y1 == 182 && FakeScan.lastAiRgn.y2 == 602 && FakeScan.resumeMinY == 182
    , LastRun() " / " FakeScan.lastAiRgn.y1 "~" FakeScan.lastAiRgn.y2 " / " FakeScan.resumeMinY)
; 0.23.0 가로도 웹 화면 왼쪽 기준 (사용자 선택 2026-12-11): 웹 왼쪽 = 창 왼쪽 + 8 (크롬 최대화)이면 예전 340~960 · 엣지 세로 탭(+ 308)이면 300 오른쪽으로
Ck("WEB-3 AI 추천 영역 가로: 웹 왼쪽 + 8 -> 340~960 (예전 값 그대로)", FakeScan.lastAiRgn.x1 == 340 && FakeScan.lastAiRgn.x2 == 960, FakeScan.lastAiRgn.x1 "~" FakeScan.lastAiRgn.x2)
FakeWebLeft := 308
Setup2([[Row("S", 1)], [], [], []])
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
FakeWebLeft := 8
Ck("WEB-4 웹 왼쪽 + 308 (엣지 세로 탭 꼴) -> 640~1260 · 세로 그대로 · 완료", LastRun() == "완료" && FakeScan.lastAiRgn.x1 == 640 && FakeScan.lastAiRgn.x2 == 1260 && FakeScan.lastAiRgn.y1 == 190
    , LastRun() " / " FakeScan.lastAiRgn.x1 "~" FakeScan.lastAiRgn.x2 " / " FakeScan.lastAiRgn.y1)
; 0.21.0 [저장] 못 찾음 까닭 나눔 (서랍 판정 saveN: 0개 / 2개 이상 / 서랍 창 못 찾음 / 없으면 예전 글)
NoSave(d, n) {
    d.saveBtn := 0
    if (n != "")
        d.saveN := n
    return d
}
for c in [[0, "[저장] 단추 못 찾음 (서랍 안 0개) - 저장 안 함"], [2, "[저장] 단추 못 찾음 (서랍 안 2개 이상) - 저장 안 함"], [3, "[저장] 단추 못 찾음 (서랍 안 2개 이상) - 저장 안 함"]
       , [-1, "[저장] 단추 못 찾음 (서랍 창 못 찾음) - 저장 안 함"], ["", "[저장] 단추 못 찾음 - 저장 안 함"]] {
    Setup2([[Row("S", 1)], [], [], []])
    sn := c[1]
    FakeScan.drawerFn := () => (CountTag("util") == 1) ? NoSave(OpenDrawer(util), sn) : closedD
    ProcessStep3_Part2_Symptom(Symp)
    StopRecommendWatcher()
    Ck("SAVE-N " (sn == "" ? "없음" : sn) " -> 멈춤 이유 '" c[2] "' · [저장] 안 누름", Stops.Length && LastStop().reason == c[2] && CountTag("save") == 0, Stops.Length ? LastStop().reason : "멈춤 없음")
}
; 0.15.0 [저장] 구간 끔 -> 증상까지 고르고 [저장]·저장 확인·서랍 접기 없이 완료 (AI 추천은 누름 · 추천 감시 켬 · 같은 계약 AI 기억은 남김 - 저장 확인 전)
Setup2([[Row("S", 1)], [], [], []])
OptCurrent := Map("구간_F2_저장", false)
ProcessStep3_Part2_Symptom(Symp)
OptCurrent := Map()
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("0.15.0 [저장] 끔 -> [저장]·접기 안 누름 · 증상 행은 고름 · 완료 · 감시 켬 · AI 기억 남김 · 툴팁 '✅ [F2] 완료' · 로그"
    , CountTag("save") == 0 && CountTag("util") == 1 && CountTag("symprow") == 1 && CountTag("ai") == 1 && LastRun() == "완료" && watchOn && AiClickContract == "23456789"
        && (Tips.Length && Tips[Tips.Length] == "✅ [F2] 완료") && HasLog("F2   구간 꺼짐 - [저장] 누르기 건너뜀 (검색 도구 접기도)")
    , "저장 " CountTag("save") " / 접기 " CountTag("util") " / " LastRun() " / 감시 " watchOn " / AI " AiClickContract)
; 0.15.0 AI 추천 구간 끔 -> 'AI 추천' 안 누름 · [저장]까지 완료 · 추천 감시 안 켬 (새 추천 창이 오지 않음)
Setup2([[Row("S", 1)], [], [], []])
OptCurrent := Map("구간_F2_AI추천", false)
ProcessStep3_Part2_Symptom(Symp)
OptCurrent := Map()
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("0.15.0 AI 추천 끔 -> AI 안 누름 · [저장]·접기까지 완료 · 감시 안 켬 · 로그"
    , CountTag("ai") == 0 && CountTag("save") == 1 && CountTag("util") == 2 && LastRun() == "완료" && !watchOn && HasLog("F2   구간 꺼짐 - AI 추천 누르기·추천 메뉴 건너뜀 (추천 창 기다리기도)")
    , "AI " CountTag("ai") " / 저장 " CountTag("save") " / " LastRun() " / 감시 " watchOn)
; D5-2a 빔 -> 읽기 실패 -> 빔 -> 행 있음 = 미확인 (실패가 셈을 0으로)
Setup2([[], "fail", [], [Row("S", 1)]])
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("D5-2a 빔·실패·빔 뒤 행 = 미확인 멈춤", InStr(LastStop().reason, "[저장] 뒤 저장 반영 확인 안 됨") && CountTag("util") == 1, LastStop().reason)
; D5-2b 빔 -> 읽기 실패 -> 빔 -> 빔 = 다시 세어 확인
Setup2([[], "fail", [], [], []])
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("D5-2b 빔·실패·빔·빔 = 다시 세어 확인 -> 완료", LastRun() == "완료" && Stops.Length == 0, LastRun())
; D5-3 계속 3행 = 미확인 -> F2Stop·서랍 안 접음
Setup2([[Row("S", 1)]])
ProcessStep3_Part2_Symptom(Symp)
watchOn := RecommendWatchActive
StopRecommendWatcher()
st := LastStop()
Ck("D5-3 계속 행 있음 -> 멈춤·서랍 그대로·감시 켬", InStr(st.reason, "[저장] 뒤 저장 반영 확인 안 됨") && InStr(st.done, "눌렀지만") && st.step == "저장 확인" && CountTag("util") == 1 && CountTag("save") == 1 && watchOn && MenuShown == 0 && InStr(LastRun(), "중단 - [저장] 뒤")
    , st.reason " / " st.done " / 접기 " CountTag("util"))
Ck("7.4.0 점검 tips-1: [저장] 뒤 확인 안 됨 할 일(TODO)", st.todo == "저장됐는지 화면 확인 (안 됐으면 [저장] 직접 - 서랍은 그대로)", st.todo)
Ck("D5-3b 요소 정보 종류 [50024, 50000]", IsObject(st.cts) && st.cts.Length == 2 && st.cts[1] == 50024)
; D5-4 확인 + 추천 창 = 완료·메뉴 1번·감시 안 켬·접기 생략
Setup2([[], [], []], 1)
ProcessStep3_Part2_Symptom(Symp)
Sleep(80)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("D5-4 확인 + 추천 창 -> 완료·메뉴 1번", LastRun() == "완료" && MenuShown == 1 && !watchOn && CountTag("util") == 1 && AiClickContract == "", LastRun() " / 메뉴 " MenuShown " / 감시 " watchOn)
; D5-5 미확인 + 추천 창 = 멈춤 + 메뉴 1번 (감시 안 켬)
Setup2([[Row("S", 1)]], 1)
ProcessStep3_Part2_Symptom(Symp)
Sleep(80)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("D5-5 미확인 + 추천 창 -> 멈춤·메뉴 1번", InStr(LastStop().reason, "추천 창 떠 있음") && MenuShown == 1 && !watchOn)
; 점검 N1 (2026-10-26): [저장] 클릭 전 흐름이 추천 창을 직접 확인하면 MarkRecModal로 켬 (결정 읽기에 기억 - 가짜는 횟수만)
Setup2([[Row("S", 1)]])
FakeScan.modalFn := () => (CountTag("symprow") >= 1 && CountTag("save") == 0) ? 1 : 0
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("N1 [저장] 클릭 전 추천 창 -> MarkRecModal 1번·저장 안 누름·추천 창 멈춤", FakeScan.markN == 1 && CountTag("save") == 0 && Stops.Length >= 1 && InStr(LastStop().reason, "추천 창"), "mark " FakeScan.markN " / save " CountTag("save") " / " (Stops.Length ? LastStop().reason : "-"))
Ck("7.4.0 점검 tips-1: 2부 추천 창 가림 할 일(TODO) = 증상·[저장]은 직접", LastStop().todo == "추천 메뉴(F1~F4)로 추천 창 처리 뒤 증상·[저장]은 직접", LastStop().todo)
; D3 증상 행 선택 상태 못 읽음 -> [저장] 전 멈춤
Setup2([[]], 0, true, [Row("S", -1)])
ProcessStep3_Part2_Symptom(Symp)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("D3 선택 상태 -1 -> [저장] 전 멈춤 (저장 안 누름)", LastStop().reason == "증상 행 선택 상태 못 읽음 - [저장] 전 멈춤" && CountTag("save") == 0 && watchOn, LastStop().reason)
; D2 행 이름 바뀜 -> [저장] 전 멈춤
Setup2([[]], 0, true, [Row("X", 1)])
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("D2 행 이름 바뀜 -> [저장] 전 멈춤", LastStop().reason == "증상 행 이름이 바뀜 - [저장] 전 멈춤" && CountTag("save") == 0, LastStop().reason)
; Q11 AI 추천 단추 못 찾음 -> 완료 안내에 한 줄
Setup2([[], [], []], 0, false)
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("Q11 AI 추천 못 찾음 -> 완료 + 안내 한 줄 (7.4.0 / 0.6.0 UI/UX T3: 할 일이 남은 완료 '⚠️ [F2] 완료 - AI 추천은 직접')", LastRun() == "완료" && Tips.Length && Tips[Tips.Length] == "⚠️ [F2] 완료 - AI 추천은 직접" && CountTag("ai") == 0, Tips.Length ? Tips[Tips.Length] : "")
Ck("  0.6.0 UI/UX 툴팁 정리: 'AI 추천 단추 없음 - 건너뜀' 짧은 툴팁은 없음 (할 일은 끝 안내가 알림)", !HasTip("AI 추천 단추 없음"), "")
; D1 2부 Search 칸 커서 판정 불가 -> 키 없이 멈춤
Setup2([[]])
FocusOverride := "none"
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
st := LastStop()
Ck("D1 2부 Search 커서 판정 불가 -> 멈춤 (키 0개·focus 정보)", st.reason == "증상 Search 칸 커서 확인 안 됨 (판정 불가)" && st.focus && Sent.Length == 0, st.reason " / 키 " Sent.Length)
Ck("7.4.0 점검 tips-1: 2부 [저장] 전 멈춤 할 일(TODO) 기본값", st.todo == "증상 선택과 [저장]은 직접", st.todo)
; 점검 X1: '증상검색' 탭이 이미 선택(1)이면 누르지 않고 전환 확인 -> 진행 / 판정 불가(-1)면 지금처럼 누름
Setup2([[], [], []])
TabSelFixed := 1
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("X1 2부 '증상검색' 탭 이미 선택 -> 누르지 않고 완료", LastRun() == "완료" && CountTag("symp") == 0 && HasLog("'증상검색' 탭이 이미 선택됨") && CountTag("save") == 1, LastRun() " / 탭 누름 " CountTag("symp"))
Ck("7.4.0 F2 완료 툴팁 한 줄 (제품·증상 이름 없음)", Tips.Length && Tips[Tips.Length] == "✅ [F2] 완료", Tips.Length ? Tips[Tips.Length] : "")
Setup2([[], [], []])
TabSelFixed := -1
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("X1b 2부 탭 선택 판정 불가 -> 지금처럼 누름 (0.35초 뒤 인정)", LastRun() == "완료" && CountTag("symp") == 1, LastRun() " / 탭 누름 " CountTag("symp"))
; 최적화 ENG-5: 'AI 추천'이 영역 밖이면 8단계 대기의 마지막 스캔을 ScrollToTopFor에 넘김 (다시 스캔 안 함) - 스크롤 못 하면 지금처럼 건너뜀
Setup2([[], [], []], 0, false)
closedD.aiOutside := 1, closedD.sc := "서랍스캔"
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("ENG-5 2부 AI 추천 맨 위로: 직전 서랍 스캔을 넘김 -> 못 하면 건너뛰고 완료", ScrollArgs.Length == 1 && ScrollArgs[1] == "서랍스캔" && LastRun() == "완료" && CountTag("ai") == 0
    , "넘김 " ScrollArgs.Length " / " LastRun())
; 2부 컨텍스트 없음 = 시작 전 거절 (기록 없음)
ResetAll()
ProcessStep3_Part2_Symptom(Symp)
Ck("2부 컨텍스트 만료 -> 시작 전 거절 (멈춤 기록 없음)", Stops.Length == 0 && Runs.Length == 0 && HasTip("만료"))
; 2부 크롬 창 활성화 실패
Setup2([[]])
ActivateRet := false
ProcessStep3_Part2_Symptom(Symp)
Ck("2부 활성화 실패 -> 멈춤 + 정리", LastStop().reason == "브라우저 창 다시 활성화 실패" && Restores >= 1 && !Step3Context.HasOwnProp("chromeHwnd"))

; =====================================================================
; C. 추천 선택 (a)·감시 (b)
; =====================================================================
Out("== C. 추천 ==")
SetupRec(freeSel, bodyName := "처리내용", hasFree := true) {
    global
    ResetAll()
    recBody := Rc({ tag: "body", fname: bodyName, fct: 50004 })
    recRow := Rc({ tag: "row1", off: false })
    recFree := Rc({ tag: "free", selected: 0 })
    FakeScan.recFn := () => { bodyEdit: recBody, rowCells: [recRow, Rc({ off: false }), Rc({ off: false })], freeRadio: hasFree ? Rc({ tag: "free", selected: (CountTag("free") ? freeSel : 0) }) : 0, radioGroup: 0 }
    InnerQ := [0, 0, 0, 1]   ; (7.7.1: 누르기 전 세 행 상태 0·0·0 -> 누른 뒤 고른 행 1)
}
SetupRec(1)
ProcessRecommendSelect(1)
Ck("(a1) 체크·무상 1·커서 1 -> 이력셋 팝업", HistShown == 1 && LastRun() == "완료" && Stops.Length == 0 && CountTag("row1") == 1 && CountTag("free") == 1)
SetupRec(0)
ProcessRecommendSelect(1)
Ck("(a2) 무상 선택 0 -> 멈춤 (팝업 없음)", HistShown == 0 && LastStop().reason == "'무상' 선택 확인 안 됨 (선택 상태 0)" && CountTag("body") == 0, LastStop().reason)
Ck("7.4.0 점검 tips-1: 추천 멈춤 할 일(TODO)", LastStop().todo == "추천 창에서 '무상' 확인 뒤 처리내용 입력, 이력셋은 F4", LastStop().todo)
SetupRec(-1)
ProcessRecommendSelect(4)
Ck("(a3) 무상 선택 -1 -> 멈춤 (#121 확인될 때만)", HistShown == 0 && LastStop().reason == "'무상' 선택 확인 안 됨 (선택 상태 -1)", LastStop().reason)
SetupRec(1, "다른칸")
ProcessRecommendSelect(4)
Ck("(a4) 처리내용 커서 다른 요소 -> 멈춤", HistShown == 0 && LastStop().reason == "처리내용 커서 확인 안 됨 (다른 요소) - 이력셋 팝업 안 띄움" && LastStop().focus, LastStop().reason)
SetupRec(1)
FocusOverride := "none"
ProcessRecommendSelect(4)
Ck("(a5) 처리내용 커서 판정 불가 -> 멈춤", HistShown == 0 && LastStop().reason == "처리내용 커서 확인 안 됨 (판정 불가) - 이력셋 팝업 안 띄움", LastStop().reason)
SetupRec(1, "처리내용", false)
ProcessRecommendSelect(4)
Ck("(a6) 무상 라디오 없음 -> '완료(무상 못 찾음)' + 팝업 + 안내 (7.4.0 한 줄)", HistShown == 1 && LastRun() == "완료(무상 못 찾음)" && Tips.Length && Tips[Tips.Length] == "⚠️ [추천] '무상' 못 찾음 - 직접 선택")
Ck("(a6b) 점검 C3: 무상 못 찾음 -> WARN 기록 1개(라디오·그룹 요소) / 7.4.0 안내에 기록 이름 없음 / 멈춤 없음", Recs.Length == 1 && Recs[1].kind == "WARN" && Recs[1].reason == "'무상' 라디오 못 찾음 - 누르지 않음"
    && Recs[1].cts[1] == 50013 && !HasTip("오류_시험.log") && Stops.Length == 0)
SetupRec(1)
ProcessRecommendSelect(4)
Ck("(a6c) 무상 있음 -> WARN 기록 없음", Recs.Length == 0 && HistShown == 1)
SetupRec(1)
InnerQ := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
ProcessRecommendSelect(2)
Ck("(a7) 추천 2번 체크 반영 안 됨 -> 멈춤 (#123)", LastStop().reason == "추천 2번 유형 체크 반영 안 됨" && HistShown == 0, LastStop().reason)
; (a11)~(a12) 7.7.1 F2 점검 rec1·rec2 (사용자 2026-10-30 '손으로 고친 곳은 넘기고 다른 스텝 진행' - 처음 뜰 때 유형·유/무상은 모두 비어 있음)
SetupRec(1)
InnerQ := [0, 1, 0]
ProcessRecommendSelect(1)
Ck("(a11) 다른 유형 행이 이미 체크됨 -> 유형 체크 건너뜀, 무상·처리내용 -> 이력셋", HistShown == 1 && LastRun() == "완료" && CountTag("row1") == 0 && CountTag("free") == 1 && HasLog("REC  유형이 이미 체크돼 있음(다른 행) -> 유형 체크 건너뜀 (손으로 고른 것으로 봄)"), LastRun())
SetupRec(1)
InnerQ := [1, 0, 0]
ProcessRecommendSelect(1)
Ck("(a11b) 고른 행이 이미 체크됨 -> 누르지 않음 (풀지 않음)", HistShown == 1 && LastRun() == "완료" && CountTag("row1") == 0 && Stops.Length == 0 && HasLog("REC  유형이 이미 체크돼 있음(1번) -> 유형 체크 건너뜀 (손으로 고른 것으로 봄)"), LastRun())
SetupRec(1)
FakeScan.recFn := () => { bodyEdit: recBody, rowCells: [recRow, Rc({ off: false }), Rc({ off: false })], freeRadio: Rc({ tag: "free", selected: 0 }), otherPicked: true, radioGroup: 0 }
ProcessRecommendSelect(4)
Ck("(a12) 유/무상이 이미 다른 값(유상) -> '무상' 누르지 않음, 처리내용 -> 이력셋", HistShown == 1 && LastRun() == "완료" && CountTag("free") == 0 && HasLog("REC  유/무상이 이미 다른 값으로 골라져 있음 -> '무상' 건너뜀 (손으로 고른 것으로 봄)"), LastRun())
SetupRec(1)
FakeScan.recFn := () => { bodyEdit: recBody, rowCells: [recRow, Rc({ off: false }), Rc({ off: false })], freeRadio: Rc({ tag: "free", selected: 1 }), radioGroup: 0 }
ProcessRecommendSelect(4)
Ck("(a12b) '무상' 이미 골라짐 -> 누르지 않음", HistShown == 1 && LastRun() == "완료" && CountTag("free") == 0 && HasLog("REC  '무상' 이미 골라져 있음 -> 누르지 않음"), LastRun())

; (a8) 7.3.0 (사용자 2026-10-27): 추천 창이 아예 없으면 멈추지 않음 - [F4] 이력셋 팝업 / [F1]~[F3] 메뉴만 닫고 툴팁 (창 활성화·누르기 없음)
NoDlg() => { ok: true, open: false, btn: 0, btnCount: 0 }
SetupRec(1)
FakeScan.applyFn := NoDlg
ProcessRecommendSelect(4)
Ck("(a8) 추천 창 없음 + [F4] -> 이력셋 팝업, 멈춤·누르기·창 활성화 없음", HistShown == 1 && Stops.Length == 0 && Clicks.Length == 0 && ActivateN == 0
    && LastRun() == "넘김 - 추천 창 없음(이력셋 팝업)" && HasLog("REC  추천 창 없음 -> [F4] 이력셋 팝업을 엶 (멈추지 않음)") && FakeScan.applyN == 1, LastRun())
SetupRec(1)
FakeScan.applyFn := NoDlg
ProcessRecommendSelect(2)
Ck("(a8b) 추천 창 없음 + [F2] -> 메뉴만 닫고 툴팁 (이력셋·오류 파일 없음)", HistShown == 0 && Stops.Length == 0 && Recs.Length == 0 && Clicks.Length == 0
    && LastRun() == "완료(추천 창 없음 - 메뉴만 닫음)" && HasTip("ℹ️ [추천] 추천 창 없음 - 메뉴만 닫음") && HasLog("REC  추천 창 없음 -> [F2] 추천 메뉴만 닫음 (멈추지 않음)"), LastRun())
Ck("(a8b2) 점검 sweep-1: [F1]~[F3]은 작업 중인 채로 고른 키를 뗄 때까지 기다린 뒤 끝냄 / [F4]는 기다리지 않음 (팝업 HeldKeys)", KeysUpCalls.Length == 1 && KeysUpCalls[1] == 1, KeysUpCalls.Length)
SetupRec(1)
FakeScan.applyFn := NoDlg
ProcessRecommendSelect(4)
Ck("(a8b3) [F4] 추천 창 없음 -> 키 떼기 기다림 없이 이력셋 팝업", KeysUpCalls.Length == 0 && HistShown == 1)
SetupRec(1)
FakeScan.applyFn := NoDlg, TitleRet := "CSMS - 콜센터"
ProcessRecommendSelect(4)
Ck("(a8f) 점검 recmenu-1: 앞 탭이 CSMS -> 추천 창 없음으로 보지 않고(읽지 않음) 지금처럼 진행", FakeScan.applyN == 0 && HistShown == 1 && LastRun() == "완료" && CountTag("free") == 1, LastRun())
SetupRec(1)
FakeScan.applyFn := NoDlg, TitleRet := "새 탭 - Chrome"
ProcessRecommendSelect(1)
Ck("(a8g) 앞 탭이 상담 화면이 아님(제목에 Salesforce·콜센터 없음) -> 지금처럼 진행", FakeScan.applyN == 0 && LastRun() == "완료" && CountTag("row1") == 1, LastRun())
Ck("(a8g2) 점검 fix-2: 판정 못 한 이유 로그 한 줄 (제목 글자 없음)", CountLog("REC  추천 창 없음 판정 못 함 (창 제목: Salesforce·콜센터 낱말 없음)") == 1 && !HasLog("새 탭"))
SetupRec(1)
FakeScan.applyFn := NoDlg, TitleRet := "CSMS - 콜센터"
ProcessRecommendSelect(4)
Ck("(a8f2) 앞 탭이 CSMS -> 이유 로그 '창 제목: CSMS 있음' 한 줄", CountLog("REC  추천 창 없음 판정 못 함 (창 제목: CSMS 있음)") == 1)
SetupRec(1)
FakeScan.applyFn := () => { ok: false, open: false, btn: 0, btnCount: 0 }
ProcessRecommendSelect(1)
Ck("(a8c) 읽기 실패 -> 지금처럼 진행 (체크·무상·처리내용 -> 이력셋)", HistShown == 1 && LastRun() == "완료" && CountTag("row1") == 1 && ActivateN == 1, LastRun())
Ck("(a8c2) 이유 로그 '화면 읽기 실패' 한 줄", CountLog("REC  추천 창 없음 판정 못 함 (화면 읽기 실패)") == 1)
SetupRec(1)
FakeScan.applyFn := () => { ok: true, open: true, btn: 0, btnCount: 0 }
ProcessRecommendSelect(4)
Ck("(a8d) 추천 창 있음 -> 지금처럼 진행", HistShown == 1 && LastRun() == "완료" && CountTag("free") == 1, LastRun())
SetupRec(1)
FakeScan.applyFn := NoDlg, MinMaxRet := -1
ProcessRecommendSelect(4)
Ck("(a8e) 상담 창 최소화(앞으로 가져와도 최소화 그대로) -> 대화상자를 읽지 않고 지금처럼 진행", FakeScan.applyN == 0 && HistShown == 1 && LastRun() == "완료", FakeScan.applyN)
Ck("(a8e2) 이유 로그는 앞으로 가져온 뒤 판정으로 한 줄 ('최소화')", CountLog("REC  추천 창 없음 판정 못 함 (최소화)") == 1, CountLog("판정 못 함"))
SetupRec(1)
FakeScan.applyFn := NoDlg, MinMaxRet := -1, RestoreOnActivate := true
ProcessRecommendSelect(4)
Ck("(a8h) 점검 sweep-2: 최소화된 창 -> 앞으로 가져온 뒤 다시 확인 -> 추천 창 없음이면 이력셋 팝업 (누르기 없음)", FakeScan.applyN == 1 && ActivateN == 1 && HistShown == 1 && Clicks.Length == 0
    && LastRun() == "넘김 - 추천 창 없음(이력셋 팝업)", LastRun())
MinMaxRet := 0, RestoreOnActivate := false

; (a10) 0.12.0 (사용자 2026-11-10 '추천메뉴 저절로닫기는 삭제'): 실제 ShowRecommendMenu(RealShowRecommendMenu)는 메뉴만 띄움
;  - 7.3.0 저절로 닫기(RecMenuAutoCloseTick·StartRecMenuAutoClose - 예전 a9·a10 절)는 뺌: 메뉴를 띄운 뒤 추천 창을 읽는 타이머가 없음 (원문은 git v0.11.0의 이 파일)
;  - 남은 메뉴에서 고른 키는 위 (a8) [추천 창 없음]이 받음 (없음 확실 -> [F4] 이력셋 팝업·[F1]~[F3] 메뉴만 닫음 / 판정 못 함 -> 지금처럼 진행)
ResetAll()
RealShowRecommendMenu()
Ck("(a10) 추천 메뉴를 띄움 (추천 창 처리 시각 적음 · 화면 읽기 없음)", PopupManager.IsActive("recommend") && RecShownTick > 0 && FakeScan.applyN == 0, RecShownTick)
PopupManager.cfg := 0, RecShownTick := 0
RealShowRecommendMenu()
Ck("(a10c) 메뉴가 이미 떠 있으면 다시 그리지 않음 (처리 시각도 다시 적지 않음)", PopupManager.cfg == 0 && RecShownTick == 0)
ResetAll()

; (b) 감시 한도
WatchCase(busy, popup) {
    global
    ResetAll()
    RecommendWatchActive := true, RecommendWatchStartTick := A_TickCount - 30000, RecommendWatchMaxMs := 20000
    IsMacroRunning := busy
    PopupManager.IsOpen := popup
    WatchRecommendModal()
    return { tip: HasTip("뜨지 않아"), log: HasLog("안 뜸 -> 기다리기 끝 (안내 없음)"), active: RecommendWatchActive }
}
w1 := WatchCase(true, false), w2 := WatchCase(false, true), w3 := WatchCase(false, false)
; 7.1.1 (사용자 2026-10-26): 한도에 닿으면 늘 안내 없이 끝 (로그 한 줄만)
Ck("(b) 한도 넘김: 안내 없이 끝·로그 한 줄 (작업 중·팝업 중·평소 모두, 감시 꺼짐)", !w1.tip && !w2.tip && !w3.tip && w1.log && w2.log && w3.log && !w1.active && !w2.active && !w3.active)
ResetAll()
RecommendWatchActive := true, RecommendWatchStartTick := A_TickCount, RecommendWatchMaxMs := 20000
; 0.6.0 사용자 선택 C1·C5: 감시는 대화상자만 읽음(ScanRecommendApply(h, false)) + 상담 창은 GetTargetChromeHwnd + 결정 읽기 기억(kept)은 되돌림
FakeScan.applyFn := () => { ok: true, open: true, btn: 0, btnCount: 0 }, FakeScan.kept := "앞 기억", TargetHwndRet := 7
WatchRecommendModal()
Ck("(b2) 한도 안 추천 창 열림 -> 메뉴 1번·감시 꺼짐 / 대화상자만 읽음·상담 창 7·기억 되돌림 (C1·C5)", MenuShown == 1 && !RecommendWatchActive && FakeScan.applyN == 1 && FakeScan.modalCalls == 0 && FakeScan.applyH == 7 && FakeScan.kept == "앞 기억", FakeScan.applyN " " FakeScan.applyH " " FakeScan.kept)
ResetAll()
RecommendWatchActive := true, RecommendWatchStartTick := A_TickCount, RecommendWatchMaxMs := 20000
FakeScan.applyFn := () => { ok: true, open: false, btn: 0, btnCount: 0 }, TargetHwndRet := 0
WatchRecommendModal()
Ck("(b2b) 상담 창 못 찾음(0) -> 이 주기 건너뜀 (읽지 않음·감시 그대로) (C5)", MenuShown == 0 && RecommendWatchActive && FakeScan.applyN == 0, FakeScan.applyN)
TargetHwndRet := 7
WatchRecommendModal()
Ck("(b2c) 대화상자 없음 -> 메뉴 없음·감시 그대로", MenuShown == 0 && RecommendWatchActive && FakeScan.applyN == 1, FakeScan.applyN)
StopRecommendWatcher()
; 7.1.1 (사용자 2026-10-26): 새 F2를 시작하면 기다리기를 끔 (추천 창이 안 떠 있을 때 - 1부를 진행)
Setup1()
RecommendWatchActive := true, RecommendWatchStartTick := A_TickCount, RecommendWatchMaxMs := 20000
FakeScan.applyFn := () => { ok: true, open: false, btn: 0, btnCount: 0 }   ; (C1: F2 시작 추천 창 확인 = 대화상자만 - 없음)
ProcessStep3_Salesforce()
Ck("(b3) 기다리는 중 새 F2 시작 -> 기다리기 꺼짐·1부 진행", !RecommendWatchActive && MenuShown == 0 && CountTag("pencil") == 1, "감시 " RecommendWatchActive " / 메뉴 " MenuShown)

; =====================================================================
; D. 1부 전체 흐름 ((c) #106·(d) 성공 finally + D4·w133·확인창 취소)
; =====================================================================
Out("== D. 1부 ==")
Setup1() {
    global
    ResetAll()
    CopyQ := ["23456789", "정수기"]
    util1 := Rc({ tag: "util" })
    pencil := { x: 10, y: 500, ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }
    closed1 := { isSearchOpen: false, utilityBtn: util1, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: 0, aiOutside: 0 }
    open1 := { isSearchOpen: true, utilityBtn: util1, prodTab: Rc({ tag: "prod", selected: 1 }), sympTab: Rc({ tag: "symp", selected: -1 })
             , searchInput: Rc({ tag: "search", fname: "Search", fct: 50004 }), saveBtn: Rc({ tag: "save" }), aiBtn: 0, aiOutside: 0 }
    FakeScan.entry := { pencil: pencil, drawer: closed1, pencilHidden: false }
    FakeScan.drawerFn := () => (CountTag("util") >= 1) ? OpenDrawer(util1) : closed1
    combo := Rc({ tag: "combo", value: "--없음--", cx: 500 })
    contractR := Rc({ tag: "contract", fname: "구독계약번호", fct: 50004 })
    yR := Rc({ tag: "Y", cx: 520 })
    FakeScan.inlineFn := () => { isReady: true, subCombo: Rc({ tag: "combo", value: (CountTag("Y") ? "Y" : "--없음--"), cx: 500 })
        , yOption: (CountTag("combo") && !CountTag("Y")) ? yR : 0, yListOpt: 0, contractEdit: contractR, hidden: false }
    FakeScan.treeFn := (c) => (c == 2) ? [Row("M", 1)] : (CountTag("sub") ? [Row("S", 1)] : [Row("s0", 1)])
    FakeScan.waitItemQ := [Row("M", 1, "mid"), Row("S", 0, "sub")]
}
; (d) 성공
Setup1()
ProcessStep3_Salesforce()
Ck("(d) 1부 성공 -> '완료(증상 선택 팝업으로)'·1부 결과 넘김", LastRun() == "완료(증상 선택 팝업으로)" && Stops.Length == 0 && Step3Context.HasOwnProp("midName") && Step3Context.midName == "M" && Step3Context.subSt == 1
    , LastRun() " / 멈춤 " Stops.Length (Stops.Length ? " " LastStop().reason : ""))
order := ""
for c in Clicks
    order .= c " "
Ck("(d2) 누른 순서 pencil·combo·Y·contract·util·prod·search·mid·sub", Trim(order) == "pencil combo Y contract util prod search mid sub", order)
; 최적화 F2-1: 4단계에서 서랍을 방금 열었으면 그 대기의 마지막 스캔을 씀 -> 탭을 누른 때까지 서랍 스캔 2번 (위치 안정 2 / 예전 3번)
Ck("F2-1 1부 서랍 연 뒤 탭 전 다시 읽기 없음 (탭 누를 때까지 서랍 스캔 2번)", FakeScan.tabClickScans.Has("prod") && FakeScan.tabClickScans["prod"] == 2
    , FakeScan.tabClickScans.Has("prod") ? FakeScan.tabClickScans["prod"] : "탭 안 누름")
Ck("(d3) 대기 인자: 제품(중) staleSig·선택 수 / 제품(소) 4초", FakeScan.waitArgs.Length == 2 && FakeScan.waitArgs[1].selBefore == 1 && FakeScan.waitArgs[1].kw == "정수기" && FakeScan.waitArgs[2].ms == WaitMs(4000) && LastProdSearch.term == "정수기")
; 0.18.0 (사용자 선택 2026-11-13 '같은 제품만 0.2초'): 제품(중)은 바로 앞에 같은 검색어로 고른 목록이 그대로일 때만 quick (여기는 앞 검색 기억 없음 -> 거짓)
;  / 제품(소)는 검색 전 선택된 제품(중)(M)을 그대로 다시 누름 -> 참 / 증상은 넘기지 않음 (D5-1d)
Ck("(d3b) 0.18.0 quick: 제품(중) 거짓(앞 검색 기억 없음) · 제품(소) 참(같은 제품(중) 다시 누름)", FakeScan.waitArgs.Length == 2 && FakeScan.waitArgs[1].quick == false && FakeScan.waitArgs[2].quick == true
    , (FakeScan.waitArgs.Length == 2) ? FakeScan.waitArgs[1].quick " / " FakeScan.waitArgs[2].quick : "대기 " FakeScan.waitArgs.Length)
Ck("(d4) 클립보드 백업은 팝업 대기 중 남김 (복원 0번)", Restores == 0)
Ck("(d5) 0.0.2 f-1: 제품(중) 행이 그대로면 제품(소) 기준을 다시 읽지 않음 (다시 그려짐 로그 없음)", !HasLog("제품(소) 기준 목록 다시 읽음") && !HasLog("다시 그려짐"))
PopupManager.Close()
; 0.15.0 구간 (설정 창 '구간' 탭 - 시험은 OptCurrent로 끔)
ClickOrder() {
    s := ""
    for c in Clicks
        s .= c " "
    return Trim(s)
}
Setup1()
OptCurrent := Map("구간_F2_구독여부", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("0.15.0 구독여부 'Y' 끔 -> 연필·콤보·'Y'·계약번호 칸 안 누름 (구독계약번호 입력도 함께) · 제품 검색은 그대로 · 증상 팝업 · 로그"
    , ClickOrder() == "util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && Typed.Length == 1 && HasLog("F2   구간 꺼짐 - 구독여부 'Y' 고르기 건너뜀 (구독계약번호 입력도)")
    , ClickOrder() " / " LastRun() " / 넣은 글 " Typed.Length)
PopupManager.Close()
Setup1()
OptCurrent := Map("구간_F2_계약번호", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("0.15.0 구독계약번호 입력만 끔 -> 'Y'까지 · 계약번호 칸 안 누름·안 넣음 · 증상 팝업 · 로그"
    , ClickOrder() == "pencil combo Y util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && Typed.Length == 1 && HasLog("F2   구간 꺼짐 - 구독계약번호 입력 건너뜀")
    , ClickOrder() " / " LastRun() " / 넣은 글 " Typed.Length)
PopupManager.Close()
Setup1()
OptCurrent := Map("구간_F2_증상", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("0.15.0 증상 끔 -> 제품(소)까지 고르고 증상 팝업 없이 1부 끝 '완료(구간 꺼짐)' · 클립보드 되돌림 · 툴팁 F2 완료 · 로그"
    , ClickOrder() == "pencil combo Y contract util prod search mid sub" && LastRun() == "완료(구간 꺼짐)" && !PopupManager.IsActive("symptom") && Restores >= 1 && Stops.Length == 0
        && (Tips.Length && Tips[Tips.Length] == "✅ [F2] 완료") && HasLog("F2   구간 꺼짐 - 증상 검색·선택 (증상 팝업) 건너뜀 -> 1부에서 끝 (증상 팝업 없음)")
    , ClickOrder() " / " LastRun() " / 툴팁 " (Tips.Length ? Tips[Tips.Length] : ""))
Setup1()
OptCurrent := Map("구간_F2_읽기", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("0.15.0 계약번호·제품군 읽기 끔 -> 복사 없음 · 'Y'·계약번호·서랍 안 누름 · 기억값 그대로 · 1부 끝 '완료(구간 꺼짐)' (제품 검색도 함께 꺼짐)"
    , CopyN == 0 && Clicks.Length == 0 && CurrentContractNo == "" && LastRun() == "완료(구간 꺼짐)" && HasLog("F2   구간 꺼짐 - 계약번호·제품군 읽기 건너뜀 (구독여부·계약번호·제품 검색도)")
        && HasLog("F2   구간 꺼짐 - 제품 검색·선택 (제품(중)·(소)) 건너뜀 -> 1부에서 끝")
    , "복사 " CopyN " / 누름 " ClickOrder() " / " LastRun())
; 0.0.2 검증 f-1 (2026-11-02): 제품(소) 기준을 읽는 사이 제품(중) 목록이 다시 그려져 찾아 둔 제품(중) 행이 사라짐
;  -> 제품(중) 행을 다시 읽은 같은 행으로 바꾸고, 제품(소) 기준도 한 번 더 읽어 그 값을 제품(소) 대기에 넘김
global Sub3N := 0
F1fTree(c) {   ; 2열 = 다시 그려진 같은 이름 행 / 3열 = 첫 기준(다시 그려지기 전, 선택 1) -> 다시 읽은 기준(새 목록, 선택 0) -> 제품(소) 누른 뒤
    global Sub3N
    if (c == 2)
        return [Row("M", 1, "mid2")]
    if CountTag("sub")
        return [Row("S", 1)]
    Sub3N++
    return (Sub3N == 1) ? [Row("old", 1)] : [Row("s0", 0), Row("s1", 0)]
}
Setup1()
Sub3N := 0, FakeScan.treeFn := F1fTree, FakeScan.waitItemQ := [GoneRow("M", 1, "midgone"), Row("S", 0, "sub")]
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
Ck("(f1) 기준 읽는 사이 제품(중) 다시 그려짐 -> 제품(중)은 다시 읽은 행을 누름·1부 완료", LastRun() == "완료(증상 선택 팝업으로)" && Stops.Length == 0
    && Trim(order) == "pencil combo Y contract util prod search mid2 sub" && HasLog("UIA  목록 행이 다시 그려짐 -> 다시 읽은 같은 행을 누름 (2열 1번)"), LastRun() " / " order)
Ck("(f1b) 제품(소) 기준을 다시 읽어 그 값을 제품(소) 대기에 넘김 (서명·선택 수) + 로그 한 줄", FakeScan.waitArgs.Length == 2 && FakeScan.waitArgs[2].prevSig == "2:|s0|s1" && FakeScan.waitArgs[2].selBefore == 0
    && CountLog("UIA  제품(중) 행이 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (2행 · 선택 0개)") == 1 && Sub3N == 2
    , (FakeScan.waitArgs.Length == 2) ? FakeScan.waitArgs[2].prevSig " / 선택 " FakeScan.waitArgs[2].selBefore : "대기 " FakeScan.waitArgs.Length)
PopupManager.Close()
Setup1()
FakeScan.waitItemQ := [GoneRow("M", 1, "midgone"), Row("S", 0, "sub")]
FakeScan.treeFn := (c) => (c == 2) ? (FakeScan.waitArgs.Length ? "modal" : [Row("M", 1)]) : [Row("s0", 1)]
ProcessStep3_Salesforce()
Ck("(f1c) 제품(중) 다시 읽는 동안 추천 창 -> 누르지 않고 추천 창 멈춤 (제품(소) 기준 다시 읽지 않음)", CountTag("midgone") == 0 && CountTag("gone") == 0 && CountTag("row") == 0
    && InStr(LastStop().reason, "추천 창") && InStr(LastStop().reason, "제품(중) 선택") && !HasLog("제품(소) 기준 목록 다시 읽음"), LastStop().reason)
Setup1()
FakeScan.waitItemQ := [GoneRow("M", 1, "midgone"), Row("S", 0, "sub")]
FakeScan.treeFn := (c) => (c == 2) ? (FakeScan.waitArgs.Length ? [Row("X", 1)] : [Row("M", 1)]) : [Row("s0", 1)]
ProcessStep3_Salesforce()
Ck("(f1d) 제품(중) 다시 읽은 행 이름이 다름 -> 기준만 다시 읽고 진행 -> 찾아 둔 요소로 '다시 그려짐' 멈춤 (0.0.1과 같은 멈춤)", CountTag("gone") == 1 && CountTag("sub") == 0
    && InStr(LastStop().reason, "다시 그려짐") && HasLog("제품(소) 기준 목록 다시 읽음") && CountLog("행 이름이 다름 -> 찾아 둔 요소로 누름 (2열 1번)") == 2, LastStop().reason)
; (c) #106 계약번호 못 찾음
ResetAll()
CopyQ := [""], FakeClipboard := ""
ProcessStep3_Salesforce()
st := LastStop()
Ck("(c) #106 셀·클립보드 모두 없음 -> 멈춤 (이전 값 안 씀 / 7.8.0: 업무.txt 3차 없음)", st.reason == "계약번호 못 찾음 (셀·클립보드)" && st.step == "계약번호·제품군 읽기" && Restores >= 1 && !IsConfirming && st.cts == 0 && ActivateN == 0
    , st.reason " / " st.step)
ResetAll()
CurrentContractNo := "23456789", CopyQ := [""], FakeClipboard := ""
ProcessStep3_Salesforce()
Ck("(c2) 기억된 계약번호가 있어도 못 찾으면 멈춤 (#106)", LastStop().reason == "계약번호 못 찾음 (셀·클립보드)" && ActivateN == 0 && LastStop().todo == "CSMS 계약 목록에서 계약을 클릭한 뒤 F2", LastStop().todo)   ; (0.2.0 '엑셀' 말 고침)
; 0.6.0 사용자 선택 D5 (2026-11-07): 작업 전 클립보드 백업에서 오류 -> AutoHotkey 오류 창 대신 F2Stop (복사·상담 창 건드리기 전 / 백업 비움)
ResetAll()
CopyQ := ["23456789", "정수기"], FakeClipboard := "", ClipAllThrow := true
Step3Context := {}, Step3ClipBakAll := "옛 서식", RestoreSeen := "안 불림"   ; (점검 C2: 비우기 줄이 빠지면 멈춤 정리가 '옛 서식'을 되돌리려 함 -> 아래 '|' 확인이 실패 / Step3Context: 앞 시험의 1부 결과가 남아 시작 때 되돌리기가 먼저 비우지 않게)
ProcessStep3_Salesforce()
Ck("D5 작업 전 클립보드 못 읽음 -> 멈춤 (복사·상담 창 안 건드림 · 할 일 '잠시 뒤 다시 F2' · 단계 '계약번호·제품군 읽기')", LastStop().reason == "작업 전 클립보드를 읽지 못함" && LastStop().todo == "잠시 뒤 다시 F2"
    && LastStop().step == "계약번호·제품군 읽기" && CopyN == 0 && ActivateN == 0 && !ClipAllThrow, LastStop().reason " / " LastStop().step " / 복사 " CopyN)
Ck("  멈춤 정리가 볼 때 백업 두 값이 빔 (되돌릴 것 없음 - 점검 C2)", RestoreSeen == "|", RestoreSeen)
; D4 매핑에 없는 제품군 -> 창을 건드리기 전에 멈춤
Setup1()
CopyQ := ["23456789", "공기청정기"]
FakeScan.kept := "앞 기억"   ; 0.6.0 C1 (고친 부분 점검 C3): F2 시작 추천 창 확인(ScanRecommendApply - 기억을 바꿈)이 기억을 되돌리는지
ProcessStep3_Salesforce()
Ck("D4 매핑 없는 제품군 -> 상담 창 건드리기 전 멈춤 (7.4.0: 안내 문구 tip 없음)", LastStop().reason == "제품매핑에 없는 제품군" && ActivateN == 0 && Clicks.Length == 0 && LastStop().tip == "", LastStop().reason)
Ck("  C1 F2 시작 추천 창 확인 1번 뒤 결정 읽기 기억 되돌림 ('앞 기억' 그대로 - 오류 파일 결정 읽기가 추천 창 읽기로 바뀌지 않음)", FakeScan.applyN == 1 && FakeScan.kept == "앞 기억", FakeScan.applyN " / " FakeScan.kept)
Ck("7.4.0 점검 wrap-3·fix-1: D4 할 일(TODO)은 고치는 법만 - 제품군 원문(셀 글)은 넣지 않음 (0.6.0 UI/UX T9: 40자 안 - 실사용판 툴팁 둘째 줄)", LastStop().todo == "물결 [F9] 제품매핑에 넣고 저장 뒤 F2" && StrLen(LastStop().todo) <= 40 && !InStr(LastStop().todo, "공기청정기"), LastStop().todo)
Ck("G3 D4로 멈춰도 이번 계약번호·제품군 저장 + HUD 갱신 (D4 판정 앞)", SaveN == 1 && HudN == 1 && SavedNo == "23456789" && SavedProd == "공기청정기", "저장 " SaveN " / HUD " HudN)
Setup1()
CopyQ := ["23456789", "12345"]
ProcessStep3_Salesforce()
Ck("G3b 제품군 칸 숫자 모양으로 멈추면 저장 안 함 (기억값을 바꾸기 전)", LastStop().reason == "제품군 칸 숫자·날짜 모양" && SaveN == 0 && HudN == 0, LastStop().reason " / 저장 " SaveN)
; 최적화 GAP-5: 제품군 셀 다시 복사 (WaitUntil 위로 - 한도 1.5초·최소 3회·첫 회만 '다시 복사' 줄)
Setup1()
CopyQ := ["23456789", "23456789", "", "정수기"]   ; 이동 미반영 -> 빈 값 -> 제품군
ProcessStep3_Salesforce()
nLog := 0
for l in Logs
    nLog += InStr(l, "-> 다시 복사") ? 1 : 0
Ck("GAP-5 제품군 셀 이동 미반영·빈 값 뒤 3번째에 읽음 -> 진행 ('다시 복사' 줄 1번)", LastRun() == "완료(증상 선택 팝업으로)" && CopyN == 4 && nLog == 1 && HasLog("제품군 셀 이동 미반영 -> 다시 복사")
    , LastRun() " / 복사 " CopyN " / 줄 " nLog)
PopupManager.Close()
Setup1()
CopyQ := ["23456789"], t := A_TickCount   ; 그 뒤로 계속 빈 값
ProcessStep3_Salesforce()
t := A_TickCount - t
Ck("GAP-5 제품군 셀 계속 빈 값 -> 1.5초·3회 이상 본 뒤 멈춤", LastStop().reason == "제품군 셀 읽기 실패 (빈 값/복사 응답 없음)" && CopyN >= 4 && t >= 1450 && t < 2500
    , LastStop().reason " / 복사 " CopyN " / " t "ms")
; 빈 제품군 -> 확인창 없이 멈춤 (0.6.0 사용자 요청 2026-11-07 '기본 검색어 항목 삭제. 못 읽으면 오류 표시' - 예전: 확인창 뒤 기본 검색어 '정수기'로 진행)
;  ① 클립보드에 계약번호만 (새 번호 - 예전에는 확인창 '(미확인 - 기본 정수기로 검색)')
Setup1()
CopyQ := [""], FakeClipboard := "23456789", KQCancels := [], CurrentContractNo := "11112222", CurrentProductGroup := "냉장고"
ProcessStep3_Salesforce()
Ck("D4b 클립보드 번호만(빈 제품군) -> 확인창 없이 멈춤 (단계·할 일·상담 창 안 건드림·기억값 그대로·클립보드 되돌림)", LastStop().reason == "제품군 못 읽음 (클립보드에 계약번호만)"
    && LastStop().step == "계약번호·제품군 읽기" && LastStop().todo == "CSMS 계약 목록에서 계약을 클릭한 뒤 F2" && KQCancels.Length == 0 && ActivateN == 0 && Clicks.Length == 0
    && CurrentContractNo == "11112222" && CurrentProductGroup == "냉장고" && Restores >= 1, LastStop().reason " / 확인창 " KQCancels.Length)
;  ② 같은 계약번호인데 기억한 제품군이 빔 (예전: 확인창 없이 기본 검색어로)
Setup1()
CopyQ := [""], FakeClipboard := "23456789", KQCancels := [], CurrentContractNo := "23456789", CurrentProductGroup := ""
ProcessStep3_Salesforce()
Ck("D4c 같은 계약번호 + 기억한 제품군 없음 -> 확인창 없이 멈춤", LastStop().reason == "제품군 못 읽음 (같은 계약번호 - 기억한 제품군 없음)" && KQCancels.Length == 0 && ActivateN == 0
    && CurrentContractNo == "23456789" && CurrentProductGroup == "", LastStop().reason)
;  (대조) 같은 계약번호 + 기억한 제품군 있음 -> 지금처럼 확인창 없이 진행
Setup1()
CopyQ := [""], FakeClipboard := "23456789", KQCancels := [], CurrentContractNo := "23456789", CurrentProductGroup := "정수기"
ProcessStep3_Salesforce()
Ck("D4d (대조) 같은 계약번호 + 기억한 제품군 -> 확인창 없이 진행 (그 제품군으로 검색)", LastRun() == "완료(증상 선택 팝업으로)" && KQCancels.Length == 0 && FakeScan.waitArgs[1].kw == "정수기", LastRun())
PopupManager.Close()
; 확인창 취소 -> 기록 없이 '중단 - 계약번호 확인창에서 취소' (0.6.0: 제품군이 있는 클립보드로 - 번호만이면 위 D4b로 멈춤)
Setup1()
CopyQ := [""], FakeClipboard := "문의내용 : 23456789 / 정수기", MsgRet := "Cancel"
ProcessStep3_Salesforce()
Ck("확인창 취소 -> 오류 기록 없음·복원·결과", Stops.Length == 0 && LastRun() == "중단 - 계약번호 확인창에서 취소" && Restores >= 1 && !IsConfirming)
; 7.7.0 선입력: 계약번호 확인창이 뜨면 남은 키 취소 (확인창 앞 1번) / 셀에서 바로 찾은 계약번호(확인창 없음)는 취소 없음
Setup1()
CopyQ := [""], FakeClipboard := "문의내용 : 23456789 / 정수기", MsgRet := "OK", KQCancels := []
ProcessStep3_Salesforce()
Ck("7.7.0 계약번호 확인창 -> 선입력 취소 '계약번호 확인창' 1번", KQCancels.Length == 1 && KQCancels[1] == "계약번호 확인창" && LastRun() == "완료(증상 선택 팝업으로)", KQCancels.Length " / " LastRun())
PopupManager.Close()
Setup1()
KQCancels := []
ProcessStep3_Salesforce()
Ck("7.7.0 셀 계약번호(확인창 없음) -> 선입력 취소 없음", KQCancels.Length == 0 && LastRun() == "완료(증상 선택 팝업으로)", KQCancels.Length " / " LastRun())
PopupManager.Close()
; w133 계약번호 입력 확인 안 됨
Setup1()
NoTypeEcho := true
ProcessStep3_Salesforce()
Ck("w133 칸 값이 계약번호와 다름 -> 서랍 열기 전 멈춤", LastStop().reason == "계약번호 입력 확인 안 됨 (칸 값이 계약번호와 다름·못 읽음)" && CountTag("util") == 0 && LastStop().focus, LastStop().reason)
; D1 계약번호 칸 커서 다른 요소
Setup1()
FocusOverride := { n: "다른칸", ct: 50004, v: "" }
ProcessStep3_Salesforce()
sentTxt := ""
for k in Sent
    sentTxt .= k " "
; 보낸 키는 CSMS 표 오른쪽 칸 이동({Right down}{Right up})과 ^1뿐 - 계약번호 칸에는 ^a·입력을 하나도 보내지 않음
Ck("D1 계약번호 칸 커서 다른 요소 -> 키 없이 멈춤", LastStop().reason == "계약번호 칸 커서 확인 안 됨 (다른 요소)" && Trim(sentTxt) == "{Right down} {Right up} ^1" && LastStop().step == "계약번호 입력", LastStop().reason " / 키 " sentTxt)
; #112 'Y' 못 찾음 -> 멈춤 (다시 누르지 않음)
Setup1()
FakeScan.inlineFn := () => { isReady: true, subCombo: Rc({ tag: "combo", value: "--없음--", cx: 500 }), yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
ProcessStep3_Salesforce()
Ck("#112 'Y' 못 찾음 + 펼침 판정 불가 -> 다시 누르지 않고 멈춤 (콤보 1번만)", LastStop().reason == "구독여부 'Y' 항목 못 찾음" && CountTag("combo") == 1 && !HasLog("RETRY"), LastStop().reason)
; 7.0.2 짧게 확인 뒤 다시 누르기 (업무 PC 2026-10-26: 편집칸이 열린 직후 콤보를 눌렀는데 목록이 안 열림)
Inline702() => { isReady: true, subCombo: Rc({ tag: "combo", value: (CountTag("Y") ? "Y" : "--없음--"), cx: 500 })
    , yOption: (CountTag("combo") >= 2 && !CountTag("Y")) ? Rc({ tag: "Y", cx: 520 }) : 0, yListOpt: 0
    , contractEdit: Rc({ tag: "contract", fname: "구독계약번호", fct: 50004 }), hidden: false }
Setup1()
FakeScan.inlineFn := Inline702
UIAHelper.expQ := [], UIAHelper.expDef := 0   ; (C10: 0.15초 x 대기배율 내내 접힘)
ProcessStep3_Salesforce()
Ck("7.0.2 'Y' 안 보임 + 0.15초 내내 접힘 -> 1번 다시 누름 -> 'Y' -> 1부 완료 / RETRY 줄 '펼침 상태 (0.15초 x 대기배율)ms 동안 0 - n번 읽음' (C10)", LastRun() == "완료(증상 선택 팝업으로)" && CountTag("combo") == 2 && CountTag("Y") == 1 && HasLog("RETRY 구독여부 콤보 다시 누름 (누른 뒤 " WaitMs(300) "ms 동안 'Y' 안 보임 · 펼침 상태 " WaitMs(150) "ms 동안 0 - ") && UIAHelper.expN >= 2
    , LastRun() " / 콤보 " CountTag("combo") " / 펼침 읽기 " UIAHelper.expN)
Setup1()
FakeScan.inlineFn := Inline702
UIAHelper.expQ := [0, 1]
ProcessStep3_Salesforce()
Ck("7.0.2 접힘 뒤 펼침 -> 거기서 그만 읽고 다시 누르지 않음 (콤보 1번·읽기 2번) -> 'Y' 없음 멈춤 (C10)", LastStop().reason == "구독여부 'Y' 항목 못 찾음" && CountTag("combo") == 1 && !HasLog("RETRY") && UIAHelper.expN == 2, LastStop().reason " / 콤보 " CountTag("combo") " / 읽기 " UIAHelper.expN)
Setup1()
FakeScan.inlineFn := Inline702
UIAHelper.expQ := [1]
ProcessStep3_Salesforce()
Ck("7.0.2 펼침(1) -> 두 번째 읽기 없이 다시 누르지 않음", CountTag("combo") == 1 && UIAHelper.expN == 1 && !HasLog("RETRY"), "콤보 " CountTag("combo") " / 펼침 읽기 " UIAHelper.expN)
Setup1()
FakeScan.inlineFn := () => { isReady: true, subCombo: Rc({ tag: "combo", value: "--없음--", cx: 500 }), yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
UIAHelper.expQ := [], UIAHelper.expDef := 0   ; (C10: 내내 접힘)
ProcessStep3_Salesforce()
Ck("7.0.2 다시 눌러도 'Y' 없음 -> 멈춤 (콤보 2번, 더 누르지 않음)", LastStop().reason == "구독여부 'Y' 항목 못 찾음" && CountTag("combo") == 2, LastStop().reason " / 콤보 " CountTag("combo"))
Setup1()
FakeScan.inlineFn := () => { isReady: true, subCombo: Rc({ tag: "combo", value: "--없음--", cx: 500 })
    , yOption: CountTag("combo") ? Rc({ tag: "Y", cx: 520 }) : 0, yListOpt: 0, contractEdit: Rc({ tag: "contract", fname: "구독계약번호", fct: 50004 }), hidden: false }
ProcessStep3_Salesforce()
Ck("7.0.2 첫 누름에 'Y' 보임 -> 펼침 읽기 없음·다시 누르지 않음", CountTag("combo") == 1 && UIAHelper.expN == 0 && !HasLog("RETRY"), "콤보 " CountTag("combo") " / 펼침 읽기 " UIAHelper.expN)
; 제품(중) 못 찾음 + 목록이 검색 전과 같음
Setup1()
FakeScan.waitItemQ := []
ProcessStep3_Salesforce()
Ck("#116 제품(중) 목록이 검색 전과 같음 -> 멈춤", LastStop().reason == "제품(중) 목록이 검색 전과 같음 (새 결과인지 모름)", LastStop().reason)
Setup1()
FakeScan.waitItemQ := []
FakeScan.treeFn := (c) => (CountTag("search") ? "mixed" : [Row("M", 1)])
ProcessStep3_Salesforce()
Ck("#116 제품(중) N번째 못 찾음 + 원인(열 섞임)", LastStop().reason == "제품(중) 1번째 항목 못 찾음 (목록 열 섞임)", LastStop().reason)
; 시작 스캔(ScanF2Entry)이 받은 서랍 = open1과 같되 탭 선택 상태는 늘 -1 (실제 ScanF2Entry는 DrawerFromArray를 탭 상태 없이 부름 - 고친 부분 점검 rB-1)
;  -> 4·5단계가 탭 상태를 새로 읽지 않고 시작 스캔 값을 쓰면 '이미 선택'을 몰라 제품검색 탭을 누름 (시험이 잡음)
EntryDrawer() {
    global open1
    d := open1.Clone()
    d.prodTab := Rc({ tag: "prod", selected: -1 }), d.sympTab := Rc({ tag: "symp", selected: -1 })
    return d
}
; 7.0.3 (사용자 선택 - c110 접기 뺌): 서랍 열린 채 시작 -> 접지 않고 연필부터, 4단계는 이미 열린 서랍 길 (탭 선택 상태를 새로 읽음 - 이미 선택이면 안 누름)
Setup1()
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
Ck("F2-4 서랍 열린 채 -> 접기 없이 pencil·combo·Y·contract·search·mid·sub로 완료", LastRun() == "완료(증상 선택 팝업으로)" && Trim(order) == "pencil combo Y contract search mid sub" && CountTag("util") == 0 && HasLog("'제품검색' 탭이 이미 선택됨")
    , LastRun() " / " order (Stops.Length ? " / " LastStop().reason : ""))
PopupManager.Close()
; 서랍 열린 채 + 연필을 눌러도 편집칸이 안 열림(서랍 아래 누름이 안 먹는 경우 흉내) -> 지금처럼 편집칸 대기 뒤 키 없이 멈춤
Setup1()
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1
FakeScan.inlineFn := () => { subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
ProcessStep3_Salesforce()
sentTxt := ""
for k in Sent
    sentTxt .= k " "
Ck("F2-4b 서랍 열린 채 + 편집칸 안 열림 -> 멈춤 (계약번호 키 없음)", LastStop().reason == "구독여부 편집칸 안 열림" && Trim(sentTxt) == "{Right down} {Right up} ^1" && CountTag("util") == 0, LastStop().reason " / " sentTxt)
; 점검 X1: '제품검색' 탭이 이미 선택(1)이면 누르지 않고 전환 확인 -> 1부 끝까지
Setup1()
TabSelFixed := 1
ProcessStep3_Salesforce()
Ck("X1 1부 '제품검색' 탭 이미 선택 -> 누르지 않고 완료", LastRun() == "완료(증상 선택 팝업으로)" && CountTag("prod") == 0 && HasLog("'제품검색' 탭이 이미 선택됨") && CountTag("mid") == 1, LastRun() " / 탭 누름 " CountTag("prod"))
PopupManager.Close()
; 최적화 ENG-5: 연필·편집칸이 범위 밖이면 방금 한 스캔(결과의 sc)을 ScrollToTopFor에 넘김 (연필 최대 2번·편집칸 1번 - 스크롤 못 하면 지금처럼 멈춤)
Setup1()
FakeScan.entry := { pencil: 0, drawer: 0, pencilHidden: true, sc: "시작스캔" }
ProcessStep3_Salesforce()
Ck("ENG-5 1부 연필 맨 위로: 시작 스캔을 넘김 (2번) -> 못 찾으면 멈춤", ScrollArgs.Length == 2 && ScrollArgs[1] == "시작스캔" && ScrollArgs[2] == "시작스캔" && LastStop().reason == "'구독여부 편집' 단추 못 찾음"
    , "넘김 " ScrollArgs.Length " / " LastStop().reason)
Setup1()
FakeScan.inlineFn := () => { isReady: false, subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: true, sc: "편집칸스캔" }
ProcessStep3_Salesforce()
Ck("ENG-5 1부 편집칸 맨 위로: 편집칸 스캔을 넘김 (1번) -> 못 찾으면 멈춤", ScrollArgs.Length == 1 && ScrollArgs[1] == "편집칸스캔" && LastStop().reason == "구독여부 편집칸 안 열림"
    , "넘김 " ScrollArgs.Length " / " LastStop().reason)
; 점검 C4 (0.6.0 바뀜): '설정 파일 없음' 때는 없어짐 (기본값이 늘 있음) - 제품매핑이 0개(설정 창에서 모두 지움)면 시작 전 거절 (툴팁만 - 상담 창 안 건드림)
Setup1()
ProductMap := Map()
ProcessStep3_Salesforce()
Ck("C4 (0.6.0) 제품매핑 0개 -> 시작 전 거절 (툴팁·로그만, 멈춤 기록·상담 창 없음)", Stops.Length == 0 && ActivateN == 0 && Clicks.Length == 0 && Tips.Length && InStr(Tips[Tips.Length], "제품매핑 없음 - 물결(~) [F9] 설정 창") && HasLog("F2   제품매핑 0개 -> 시작 전 거절"), Tips.Length ? Tips[Tips.Length] : "(툴팁 없음)")
ProductMap := Map("정수기", { mid: "정수기", midIndex: 1, subIndex: 1 })

; =====================================================================
; E. 7.0.3 계약번호 8자리 + '제품군만' (사용자 2026-10-26)
; =====================================================================
Out("== E. 7.0.3 계약번호 8자리·제품군만 ==")
srcTxt := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
RegExMatch(srcTxt, "m)^global ContractNoPattern\s*:=\s*`"([^`"]+)`"", &mPat)
Ck("E0 시험의 계약번호 패턴 = 실행 파일 패턴", IsObject(mPat) && mPat[1] == ContractNoPattern, IsObject(mPat) ? mPat[1] : "(못 찾음)")
Ck("E1 8자리만 계약번호 (7·9자리·0 시작·더미 아님)", IsValidContractNo("23456789") && IsValidContractNo(" 23456789 ") && !IsValidContractNo("2345678") && !IsValidContractNo("234567890")
    && !IsValidContractNo("03456789") && !IsValidContractNo("12345678") && !IsValidContractNo(""))
; E2 제품군만: 선택 셀 값이 [제품매핑]에 있는 제품군 -> 오른쪽 셀 복사·확인창·연필·콤보·'Y'·계약번호 칸 없이 검색 도구부터
Setup1()
CopyQ := ["정수기`r`n"], MsgRet := "Cancel", CurrentContractNo := "23456789", CurrentProductGroup := "공기청정기"   ; 확인창이 뜨면 취소로 끝나 아래 시험이 실패함
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
sentTxt := ""
for k in Sent
    sentTxt .= k " "
Ck("E2 제품군만 -> 1부 완료 (증상 선택 팝업)", LastRun() == "완료(증상 선택 팝업으로)" && Stops.Length == 0, LastRun() (Stops.Length ? " / " LastStop().reason : ""))
Ck("E2b 누른 순서 util·prod·search·mid·sub (연필·콤보·'Y'·계약번호 칸 없음)", Trim(order) == "util prod search mid sub", order)
Ck("E2c 오른쪽 셀 이동·복사 없음 (복사 1번, {Right} 키 없음)", CopyN == 1 && !InStr(sentTxt, "{Right"), "복사 " CopyN " / 키 " sentTxt)
Ck("E2d 계약번호 빈 값·제품군 = 셀 값 (앞 계약 값 비움) + 저장·HUD", CurrentContractNo == "" && CurrentProductGroup == "정수기" && SaveN == 1 && HudN == 1 && SavedNo == "" && SavedProd == "정수기"
    , "'" CurrentContractNo "' / '" CurrentProductGroup "' / 저장 " SaveN)
Ck("E2e 로그 1줄 (제품군 원문 없음)·계약번호 입력 안내 없음·검색어 = 제품군", HasLog("F2   선택 셀이 제품군 -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)") && !HasTip("계약번호 [")
    && FakeScan.waitArgs.Length == 2 && FakeScan.waitArgs[1].kw == "정수기")
noProdLog := true
for l in Logs
    if InStr(l, "선택 셀이 제품군") && InStr(l, "정수기")
        noProdLog := false
Ck("E2f 제품군만 로그 줄에 제품군 원문 없음", noProdLog)
PopupManager.Close()
; E3 제품군만 + 서랍이 열린 채 시작 -> 접지 않고 '이미 열린 서랍' 길 (탭 선택 상태를 새로 읽음 - 이미 선택이면 누르지 않음)
Setup1()
CopyQ := ["정수기"]
FakeScan.entry := { pencil: { x: 10, y: 500, ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
Ck("E3 제품군만 + 서랍 열림 -> 접기 없이 search·mid·sub로 완료", LastRun() == "완료(증상 선택 팝업으로)" && Trim(order) == "search mid sub" && HasLog("'제품검색' 탭이 이미 선택됨")
    , LastRun() " / " order (Stops.Length ? " / " LastStop().reason : ""))
PopupManager.Close()
; E4 셀 값이 계약번호도 매핑 제품군도 아님 -> 예전 길 (2차 클립보드·#106 - 7.8.0: 3차 업무.txt는 뺌)
Setup1()
CopyQ := ["공기청정기"], FakeClipboard := ""
ProcessStep3_Salesforce()
Ck("E4 매핑에 없는 글자 셀 -> #106 멈춤 (제품군만 아님)", LastStop().reason == "계약번호 못 찾음 (셀·클립보드)" && ActivateN == 0 && CopyN == 1 && !HasLog("선택 셀이 제품군"), LastStop().reason)
Setup1()
CopyQ := ["공기청정기"], FakeClipboard := "문의내용 : 23456789 / 정수기"   ; (0.6.0: 제품군이 있는 클립보드 - 번호만이면 '제품군 못 읽음' 멈춤)
ProcessStep3_Salesforce()
Ck("E4b 매핑에 없는 글자 셀 + 클립보드 8자리 -> 2차(확인창 뒤)로 진행", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "23456789" && CountTag("contract") == 1, LastRun())
PopupManager.Close()
; E5 7자리·9자리 숫자는 계약번호가 아님 (셀·클립보드·라벨)
Setup1()
CopyQ := ["2345678"], FakeClipboard := ""
ProcessStep3_Salesforce()
r7 := LastStop().reason
Setup1()
CopyQ := ["234567890"], FakeClipboard := ""
ProcessStep3_Salesforce()
r9 := LastStop().reason
Setup1()
CopyQ := [""], FakeClipboard := "문의내용 : 234567890 / 정수기"
ProcessStep3_Salesforce()
rL9 := LastStop().reason
Ck("E5 셀 7자리·9자리 / 클립보드 라벨 9자리 -> 모두 #106 (7.8.0: 업무.txt 라벨 7자리 시험은 3차와 함께 뺌)", r7 == "계약번호 못 찾음 (셀·클립보드)" && r9 == r7 && rL9 == r7, r7 " / " r9 " / " rL9)
; 7.8.0 (사용자 2026-11-02): F2 1부 블록 코드에 업무.txt 3차 찾기(메모장 읽기·지금 고객 묶음)가 없음 (주석 줄·줄 끝 주석은 뺌)
T6CodeOnly() {
    s := ""
    for l in StrSplit(FileRead(A_ScriptDir "\생성\t6_blocks.ahk", "UTF-8"), "`n", "`r") {
        l := Trim(l)
        if (l == "" || SubStr(l, 1, 1) == ";")
            continue
        if (p := InStr(l, " `;"))   ; 빈칸 뒤 ; 부터는 주석 (AHK 규칙)
            l := SubStr(l, 1, p - 1)
        s .= l "`n"
    }
    return s
}
codeT6 := T6CodeOnly()
Ck("7.8.0 F2 블록 코드에 업무.txt 찾기 없음 (GetWorkText·ExtractCurrentWorkBlock·Notepad·업무.txt)", InStr(codeT6, "ProcessStep3_Salesforce(mode := `"`") {") && !RegExMatch(codeT6, "i)WorkText|WorkBlock|Notepad|업무\.txt"))
Setup1()
CopyQ := [""], FakeClipboard := "문의내용 : 23456789 / 정수기"
ProcessStep3_Salesforce()
Ck("E5b 클립보드 라벨 8자리 + 제품군 -> 확인창 뒤 진행", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "23456789" && CurrentProductGroup == "정수기", LastRun())
PopupManager.Close()
; E6 #105: 빈 계약번호(제품군만)끼리는 '같은 계약'으로 보지 않음 -> 'AI 추천'을 누름 / 같은 8자리 계약은 지금처럼 생략
Setup2([[], [], []])
CurrentContractNo := "", AiClickContract := "", AiClickTick := 5, RecShownTick := 9
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("E6 빈 계약번호 + 앞 F2도 빈 계약번호 -> AI 추천 누름", CountTag("ai") == 1 && !HasLog("AI 추천 생략") && LastRun() == "완료", "ai " CountTag("ai") " / " LastRun())
Setup2([[], [], []])
CurrentContractNo := "23456789", AiClickContract := "23456789", AiClickTick := 5, RecShownTick := 9
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("E6b (대조) 같은 8자리 계약 + 추천 창 떴음 -> AI 추천 생략", CountTag("ai") == 0 && HasLog("AI 추천 생략"), "ai " CountTag("ai"))
; E7 제품군만 + 시작 스캔에 추천 창 -> 2·3단계를 건너뛰므로 4단계 '검색 도구 열기' 전 확인이 처음 보고 멈춤 (7.0.3 F2-1: 보통 길에서는 이 확인을 다시 하지 않음)
Setup1()
CopyQ := ["정수기"], FakeScan.entryRec := true
ProcessStep3_Salesforce()
Ck("E7 제품군만 + 시작 스캔 추천 창 -> 검색 도구 열기 전에 멈춤 (아무것도 안 누름)", InStr(LastStop().reason, "추천 창") && LastStop().step == "검색 도구 열기" && Clicks.Length == 0
    , LastStop().reason " / " LastStop().step " / 누름 " Clicks.Length)
Setup1()
FakeScan.entryRec := true
ProcessStep3_Salesforce()
Ck("E7b (대조) 보통 길 + 시작 스캔 추천 창 -> 연필 누르기 전에 멈춤", InStr(LastStop().reason, "추천 창") && LastStop().step == "구독여부 'Y' 선택" && Clicks.Length == 0
    , LastStop().reason " / " LastStop().step)

; =====================================================================
; F. 0.2.0 (사용자 2026-11-04) F2 CSMS 계약 목록 화면 읽기 · Shift+F2 여러 계약 · 입력 확인 비교
;  - 요소 목록(업무 PC 실측 좌표) -> 실제 CsmsContractPick -> 실제 F2CsmsPlan / 흐름은 실제 ProcessStep3_Salesforce (화면 읽기 FlowScan.ScanCsmsContracts만 가짜)
; =====================================================================
Out("== F. 0.2.0 CSMS 화면 읽기·Shift+F2 ==")
global PCls := "rg-data-cell rg-data-readonly-cell", DelCls := "rg-data-cell deleted-row-transparent rg-data-readonly-cell"
CItem(t, x, y, w, h, cls := "") => { ct: 50029, t: t, cls: ((cls != "") ? cls : PCls), x: x, y: y, w: w, h: h }
TItem(t, x, y, w := 8, h := 16) => { ct: 50020, t: t, cls: "", x: x, y: y, w: w, h: h }
HItem(t, x, y, w := 100, h := 42) => CItem(t, x, y, w, h, "rg-header-cell rg-header")
; cons: [{ no, prod, h(76 두 줄 / 38 한 줄), del }] / hi: "c2" 2번 계약번호 칸 · "p1" 1번 첫 줄 제품군 · "m2" 2번 첫 줄 모델명 / total: '(총 N건)' (빈 값 = 없음)
CsmsItems(cons, hi := "", total := "") {
    a := [TItem("고객 계약 목록", 68, 610, 70, 18)]
    if (total != "")
        a.Push(TItem("1234567890", 139, 611, 70), TItem("(", 217, 611, 4), TItem("총", 222, 611, 9), TItem(total, 235, 611, 7), TItem("건", 243, 611, 9), TItem(")", 253, 611, 4))
    a.Push(HItem("계약번호", 67, 652), HItem("제품군", 167, 652), HItem("모델명", 267, 652))
    y := 694
    for i, c in cons {
        h := c.HasOwnProp("h") ? c.h : 76
        cls := (c.HasOwnProp("del") && c.del) ? DelCls : (h == 76) ? "rg-data-cell rg-merged-cell rg-data-readonly-cell" : PCls
        a.Push(CItem(c.no, 67, y, 100, h, (hi == "c" i) ? cls " rg-focused-cell" : cls))
        a.Push(CItem(c.prod, 167, y, 100, 38, (hi == "p" i) ? PCls " rg-focused-cell" : PCls), CItem("M" i, 267, y, 100, 38, (hi == "m" i) ? PCls " rg-focused-cell" : PCls))
        if (h == 76)
            a.Push(CItem(c.prod, 167, y + 38, 100, 38), CItem("M" i, 267, y + 38, 100, 38))
        y += h
    }
    return a
}
CsmsPk(items) {
    r := CsmsContractPick(items)
    r.ok := true
    return r
}
MkPk(cons, hi := "", total := "") => CsmsPk(CsmsItems(cons, hi, total))
OtherPk(cells*) {   ; CSMS 다른 화면 (고정 열 없는 표 - 2026-11-04 실측: 머리 y 568, 줄 @606 높이 109, 제품군 열 x 1125) / cells: [글, 하이라이트] …
    a := [HItem("계약일", 175, 568, 100, 38), HItem("제품군", 1125, 568, 100, 38)], y := 606
    for c in cells
        a.Push(CItem(c[1], 1125, y, 100, 109, c[2] ? PCls " rg-focused-cell" : PCls)), y += 109
    return CsmsPk(a)
}
Two := [{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기" }]
Three := [{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기" }, { no: "25000003", prod: "정수기" }]
; ---- F2CsmsPlan (F2) ----
p := F2CsmsPlan(MkPk(Two, "c1", "2"), false)
Ck("P1 F2 계약번호 칸 하이라이트 -> 화면 읽기 (그 계약 번호·제품군)", p.way == "screen" && p.no == "25000001" && p.prod == "정수기" && p.n == 1 && p.col == "계약번호" && p.shown == 2 && p.total == 2, p.way " " p.no)
p := F2CsmsPlan(MkPk(Two, "p1", "2"), false)
Ck("P2 F2 제품군 칸 하이라이트 -> 제품군만 (그 칸 글)", p.way == "prodOnly" && p.prod == "정수기" && p.no == "" && p.src == "CSMS 계약 목록 하이라이트가 제품군 열", p.way)
p := F2CsmsPlan(MkPk(Two, "m2", "2"), false)
Ck("P3 F2 둘째 계약 모델명 칸 -> 둘째 계약 번호", p.way == "screen" && p.no == "25000002" && p.col == "기타", p.no)
p := F2CsmsPlan(OtherPk(["정수기", true], ["복합로봇청소기", false]), false)
Ck("P4 F2 다른 화면 하이라이트 칸 1개가 매핑 제품군 -> 제품군만 (2번 갈래)", p.way == "prodOnly" && p.prod == "정수기" && p.src == "CSMS 계약 목록 밖 하이라이트 칸 1개가 제품군", p.way " " p.src)
p := F2CsmsPlan(OtherPk(["워시타워(세탁기)", true]), false)
Ck("P5 F2 하이라이트 1개가 매핑에 없는 글자 -> 복사 (3번 갈래)", p.way == "copy" && p.src == "CSMS 계약 목록 없음 (하이라이트 칸 1개 - 제품매핑 제품군 아님)", p.src)
p := F2CsmsPlan(OtherPk(["정수기", true], ["정수기", true]), false)
Ck("P6 F2 하이라이트 2개 -> 복사", p.way == "copy" && p.src == "CSMS 계약 목록 없음 (하이라이트 칸 2개)", p.src)
p := F2CsmsPlan(OtherPk(["12345678", true]), false)
Ck("P7 F2 하이라이트 1개가 8자리 숫자 -> 복사", p.way == "copy", p.way)
p := F2CsmsPlan(MkPk(Two, "", "2"), false)
Ck("P7b F2 계약 목록은 있는데 하이라이트 없음 -> 복사 (갈래 글)", p.way == "copy" && p.src == "CSMS 계약 목록 하이라이트 없음 (하이라이트 칸 0개)", p.src)
failPk := CsmsContractPick([]), failPk.ok := false
p := F2CsmsPlan(failPk, false)
p2 := F2CsmsPlan(failPk, true)
Ck("P8 읽기 실패 -> F2 복사 / Shift+F2 거절", p.way == "copy" && p.src == "CSMS 화면 읽기 실패" && p2.way == "refuse" && p2.why == "CSMS 화면 읽기 실패")
p := F2CsmsPlan(MkPk([{ no: "2500001", prod: "정수기" }, { no: "25000002", prod: "정수기" }], "m1", "2"), false)
Ck("P9 하이라이트 계약의 계약번호 꼴 아님 -> 멈춤 (복사로 안 감)", p.way == "stop" && p.why == "CSMS 계약 목록 하이라이트 계약의 계약번호 꼴 아님" && p.todo == "CSMS 계약 목록에서 계약을 클릭한 뒤 F2", p.why)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "" }], "c1", "1"), false)
Ck("P10 하이라이트 계약의 제품군 빈 값 -> 멈춤", p.way == "stop" && p.why == "CSMS 계약 목록 하이라이트 계약의 제품군 칸 빈 값", p.why)
it := CsmsItems(Two, "c1", "2")
it.Push(CItem("M2", 267, 770, 100, 38, PCls " rg-focused-cell"))
p := F2CsmsPlan(CsmsPk(it), false)
Ck("P11 계약 목록 안 하이라이트 2개 -> 멈춤 (2개)", p.way == "stop" && p.why == "CSMS 계약 목록 하이라이트 칸이 여러 개 (2개)", p.why)
p := F2CsmsPlan({ ok: true, list: true, total: 2, cons: [], shownN: 0, badN: 0, hiN: 1, hiText: "", hiIn: 1, hiIdx: 0, hiCol: "기타", hiColText: "" }, false)
Ck("P12 하이라이트 줄의 계약번호 칸 없음 -> 멈춤", p.way == "stop" && p.why == "CSMS 계약 목록 하이라이트 줄의 계약번호 칸 못 찾음", p.why)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기", h: 38, del: true }, { no: "25000002", prod: "정수기" }], "c1", "2"), false)
Ck("P13 F2(하나)는 해지·만기 계약도 그대로 (delHi)", p.way == "screen" && p.no == "25000001" && p.delHi, p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }], "p1", ""), false)
Ck("P14 총 건수 없음 -> -1 (F2는 그대로)", p.way == "prodOnly" && p.total == -1)
; ---- F2CsmsPlan (Shift+F2) ----
p := F2CsmsPlan(MkPk(Three, "c1", "3"), true)
Ck("M1 Shift+F2 맨 위 하이라이트 -> 세 번호 띄어쓰기", p.way == "screen" && p.no == "25000001 25000002 25000003" && p.n == 3 && p.prod == "정수기" && !p.hidden, p.no)
p := F2CsmsPlan(MkPk(Three, "c2", "3"), true)
Ck("M2 둘째 하이라이트 -> 그 아래만", p.no == "25000002 25000003" && p.n == 2, p.no)
p := F2CsmsPlan(MkPk(Three, "p1", "3"), true)
Ck("M3 제품군 열 하이라이트여도 계약번호를 넣음 (제품군만 아님)", p.way == "screen" && p.no == "25000001 25000002 25000003", p.way)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기", h: 38, del: true }, { no: "25000003", prod: "정수기" }], "c1", "3"), true)
Ck("M4 가운데 해지·만기(38px) -> 빼고 이음 (뺀 1개)", p.no == "25000001 25000003" && p.delOut == 1 && p.n == 2, p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "공기청정기", h: 38, del: true }, { no: "25000002", prod: "정수기" }, { no: "25000003", prod: "정수기" }], "c1", "3"), true)
Ck("M5 하이라이트 계약 자신이 해지·만기 -> 그 계약부터 해지·만기 포함으로 모두 (0.2.1 사용자 2026-11-06), 제품군은 그 계약 칸", p.no == "25000001 25000002 25000003" && p.delIn == 1 && p.delOut == 0 && p.prod == "공기청정기", p.no " / " p.prod)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기", h: 38, del: true }, { no: "25000003", prod: "정수기", h: 38, del: true }], "c2", "3"), true)
Ck("M6 하이라이트(해지·만기)부터 아래가 모두 해지·만기 -> 모두 넣음 (0.2.1 - 멈추지 않음)", p.way == "screen" && p.no == "25000002 25000003" && p.delIn == 2 && p.delOut == 0, p.way " " p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기", h: 38, del: true }, { no: "25000003", prod: "정수기" }, { no: "25000004", prod: "정수기", h: 38, del: true }], "c1", "4"), true)
Ck("M6b 하이라이트가 해지·만기 아님 -> 아래 해지·만기 모두 뺌 (지금 규칙)", p.no == "25000001 25000003" && p.delOut == 2 && p.delIn == 0, p.no)
p := F2CsmsPlan(MkPk(Three, "c1", "2"), true)
Ck("M7 보이는 계약 3 > 총 2건 -> 읽기 이상 멈춤 (개수만)", p.way == "stop" && p.why == "계약 목록 읽기 이상 - 화면 계약 3 > 총 2건" && p.todo == "CSMS 계약 목록을 확인한 뒤 Shift+F2", p.why)
p := F2CsmsPlan(MkPk(Three, "c1", "5"), true)
p2 := F2CsmsPlan(MkPk(Three, "c1", ""), true)
Ck("M8 총 5건 > 화면 3 -> 가려진 계약 있음 (진행) / 총 건수 못 읽음 -> 두 비교 건너뜀", p.way == "screen" && p.hidden && p.total == 5 && p.shown == 3 && p2.way == "screen" && !p2.hidden && p2.total == -1)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기", h: 38, del: true }], "c1", "2"), true)
Ck("M8b 총 건수에 해지·만기도 셈 (보이는 2 = 총 2 - 멈추지 않음, 넣는 것은 1개)", p.way == "screen" && p.no == "25000001" && !p.hidden && p.delOut == 1, p.way " " p.why)
p := F2CsmsPlan(MkPk(Three, "", "3"), true)
it := CsmsItems(Three, "c1", "3")
it.RemoveAt(1)   ; '고객 계약 목록' 글 없음
p2 := F2CsmsPlan(CsmsPk(it), true)
Ck("M9 Shift+F2 하이라이트 없음 / 계약 목록 없음 -> 시작 전 거절 (이유)", p.way == "refuse" && p.why == "CSMS 계약 목록에 하이라이트 없음" && p2.way == "refuse" && p2.why == "CSMS 계약 목록 못 찾음", p.why " / " p2.why)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기" }], "c1", "2"), true)
Ck("M10 같은 번호 두 칸 -> 한 번만", p.no == "25000001 25000002" && p.n == 2, p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "2500002", prod: "정수기" }, { no: "25000003", prod: "정수기" }], "c1", "3"), true)
Ck("M11 아래 계약번호 꼴 아님 -> 빼고 이음 (badOut 1)", p.no == "25000001 25000003" && p.badOut == 1, p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }], "c1", "1"), true)
Ck("M12 계약 하나 -> F2와 같은 값 (띄어쓰기 없음)", p.no == "25000001" && p.n == 1)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기", h: 38 }, { no: "25000002", prod: "정수기" }, { no: "25000003", prod: "정수기", h: 38 }], "m2", "3"), true)
Ck("M13 38·76 높이 섞임 -> 하이라이트(둘째 계약 첫 줄) 계약부터", p.no == "25000002 25000003", p.no)
; 0.19.0 (사용자 2026-11-16): 넣는 계약들의 제품군을 차례대로 모음 (F3 납부방법 줄 - 쉼표, 같은 것 한 번) / prod(제품 검색)는 첫 제품군 그대로
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "비데" }, { no: "25000003", prod: "정수기" }, { no: "25000004", prod: "공기청정기" }], "c1", "4"), true)
Ck("M14 제품군 여럿 -> '정수기, 비데, 공기청정기' (같은 것 한 번·차례대로) · prod는 첫 제품군", p.prods == "정수기, 비데, 공기청정기" && p.prodN == 3 && p.prod == "정수기", p.prods)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "비데" }, { no: "25000002", prod: "정수기", h: 38, del: true }, { no: "25000003", prod: "" }, { no: "2500004", prod: "연수기" }], "c1", "4"), true)
Ck("M15 뺀 계약(해지·만기·꼴 아님)의 제품군·빈 칸은 안 넣음", p.prods == "비데" && p.prodN == 1 && p.no == "25000001 25000003", p.prods " / " p.no)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기", h: 38, del: true }, { no: "25000002", prod: "비데", h: 38, del: true }, { no: "25000003", prod: "정수기" }], "c1", "3"), true)
Ck("M16 하이라이트가 해지·만기(모두 넣음) -> 그 계약들 제품군도 모두", p.prods == "정수기, 비데" && p.prodN == 2, p.prods)
p := F2CsmsPlan(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "비데" }], "c1", "2"), false)
Ck("M17 (대조) F2(하나)는 prods 빈 값", p.way == "screen" && p.prods == "" && p.prodN == 0 && p.prod == "정수기", p.prods)
; ---- 입력 확인 비교·같은 계약 생략 ----
; (0.2.1: 여러 번호 입력 확인 F2ContractTypedOk를 뺌 - 구독계약번호 칸에는 첫 번호 하나만, 입력 확인은 숫자 비교 - FS3·FS7)
Ck("T4 같은 계약 AI 추천 생략: 띄어쓴 번호 묶음이 같을 때만", AiReclickSkipOk("25000001 25000002", "25000001 25000002", 5, 9) && !AiReclickSkipOk("25000001 25000002", "25000001", 5, 9))
; ---- 흐름: F2 (CSMS 탭 앞) ----
SetupCsms(res, title := "CSMS - 고객 통합 관리") {   ; Setup1 + 앞 탭 제목 CSMS + 계약 목록 읽기 결과
    global TitleRet
    Setup1()
    TitleRet := title, FakeScan.csmsRes := res
}
NoNumberInLogs() {   ; 로그에 계약번호 원문이 없음
    for l in Logs
        if RegExMatch(l, "2500000\d")
            return false
    return true
}
SetupCsms(MkPk(Two, "c1", "2"))
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
sentTxt := ""
for k in Sent
    sentTxt .= k " "
Ck("FF1 F2 화면 읽기 -> 1부 완료·복사·오른쪽 키 없음·확인창 없음", LastRun() == "완료(증상 선택 팝업으로)" && CopyN == 0 && !InStr(sentTxt, "{Right") && Trim(order) == "pencil combo Y contract util prod search mid sub"
    && CurrentContractNo == "25000001" && CurrentProductGroup == "정수기" && SavedNo == "25000001", LastRun() " / " order " / 복사 " CopyN)
Ck("FF1b 로그 갈래 한 줄(개수만)·번호 원문 없음 / CSMS 탭이 앞이면 추천 창 확인 건너뜀·계약 목록 1번 읽음", HasLog("F2   CSMS 계약 목록 화면 읽기 - 하이라이트 열 계약번호 · 보이는 계약 2개 · 총 2건")
    && NoNumberInLogs() && FakeScan.applyN == 0 && FakeScan.csmsN == 1, "추천 창 확인 " FakeScan.applyN)   ; (0.6.0 C1: F2 시작 추천 창 확인은 ScanRecommendApply)
PopupManager.Close()
SetupCsms(MkPk(Two, "p1", "2"))
ProcessStep3_Salesforce()
order := ""
for c in Clicks
    order .= c " "
Ck("FF2 제품군 칸 하이라이트 -> 제품군만 (연필·계약번호 없이) + 갈래 로그", LastRun() == "완료(증상 선택 팝업으로)" && Trim(order) == "util prod search mid sub" && CurrentContractNo == "" && CurrentProductGroup == "정수기"
    && HasLog("F2   CSMS 계약 목록 하이라이트가 제품군 열 -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)") && !HasLog("선택 셀이 제품군") && CopyN == 0, order)
PopupManager.Close()
SetupCsms(OtherPk(["정수기", true]))
ProcessStep3_Salesforce()
Ck("FF3 다른 화면 제품군 칸 하나 -> 제품군만 (복사 없음)", LastRun() == "완료(증상 선택 팝업으로)" && CopyN == 0 && CurrentContractNo == "" && CurrentProductGroup == "정수기"
    && HasLog("F2   CSMS 계약 목록 밖 하이라이트 칸 1개가 제품군 -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)"), LastRun())
PopupManager.Close()
SetupCsms(OtherPk(["정수기", true], ["정수기", true]))
ProcessStep3_Salesforce()
Ck("FF4 하이라이트 2개 -> 지금 복사 길 (셀 복사 값으로 완료) + 로그 '-> 복사로'", LastRun() == "완료(증상 선택 팝업으로)" && CopyN >= 2 && CurrentContractNo == "23456789"
    && HasLog("F2   CSMS 계약 목록 없음 (하이라이트 칸 2개) -> 복사로"), LastRun() " / 복사 " CopyN)
PopupManager.Close()
SetupCsms(MkPk(Two, "", "2"))
ProcessStep3_Salesforce()
Ck("FF4b 계약 목록 하이라이트 없음 -> 복사로 (사용자 2026-11-04 고친 사양)", LastRun() == "완료(증상 선택 팝업으로)" && CopyN >= 2 && HasLog("F2   CSMS 계약 목록 하이라이트 없음 (하이라이트 칸 0개) -> 복사로"), LastRun())
PopupManager.Close()
SetupCsms(MkPk([{ no: "2500001", prod: "정수기" }], "m1", "1"))
ProcessStep3_Salesforce()
Ck("FF5 하이라이트 계약 번호 꼴 아님 -> F2Stop (상담 창 건드리기 전·복사 없음·클립보드 되돌림)", LastStop().reason == "CSMS 계약 목록 하이라이트 계약의 계약번호 꼴 아님" && LastStop().todo == "CSMS 계약 목록에서 계약을 클릭한 뒤 F2"
    && ActivateN == 0 && CopyN == 0 && Restores >= 1 && Clicks.Length == 0, LastStop().reason)
Setup1()
FakeScan.csmsRes := MkPk(Two, "c1", "2")
ProcessStep3_Salesforce()
Ck("FF6 CSMS 탭이 앞이 아님 -> 계약 목록 읽지 않음·추천 창 확인은 그대로 (지금 길)", FakeScan.csmsN == 0 && FakeScan.applyN == 1 && FakeScan.modalCalls == 0 && CopyN >= 2 && LastRun() == "완료(증상 선택 팝업으로)", FakeScan.csmsN)
PopupManager.Close()
SetupCsms(MkPk([{ no: "25000001", prod: "정수기", h: 38, del: true }], "c1", "1"))
ProcessStep3_Salesforce()
Ck("FF7 F2 해지·만기 계약 -> 그대로 넣음 + 로그 한 줄", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "25000001" && HasLog("F2   하이라이트 계약 해지·만기 표시 - 그대로 넣음"), LastRun())
PopupManager.Close()
SetupCsms(MkPk([{ no: "25000001", prod: "12345" }], "c1", "1"))
ProcessStep3_Salesforce()
Ck("FF8 제품군 칸 숫자 모양 -> 입력 전 멈춤 (저장 안 함)", LastStop().reason == "제품군 칸 숫자·날짜 모양" && LastStop().todo == "CSMS 계약 목록의 제품군 칸 확인 뒤 F2" && SaveN == 0 && ActivateN == 0, LastStop().reason)
; 0.9.0 (사용자 2026-11-10 '추천대로' - 화면 읽기는 앞에 있는 CSMS 창이면 어느 것이든): F2CsmsFrontHwnd = 앞 크롬 창(가짜 1)이 소프트폰이 아니고 제목에 CSMS
PopupManager.Close()
SetupCsms(MkPk(Two, "c1", "2"))
TargetHwndRet := 7   ; 상담 창은 다른 창 (7) - 앞 창(1)은 따로 띄운 CSMS 창
ProcessStep3_Salesforce()
Ck("FF9 따로 띄운 CSMS 창이 앞 (상담 창 7) -> 그 창(1)의 계약 목록 읽기 -> 상담 창 앞으로·1부 완료 (추천 창 확인은 지금처럼 건너뜀·복사 없음)"
    , LastRun() == "완료(증상 선택 팝업으로)" && FakeScan.csmsN == 1 && FakeScan.csmsH == 1 && FakeScan.applyN == 0 && ActivateN >= 1 && CurrentContractNo == "25000001" && CopyN == 0
    , LastRun() " / 읽은 창 " FakeScan.csmsH)
PopupManager.Close()
SetupCsms(MkPk(Two, "c1", "2"))
SoftphoneChromeHwnd := 1   ; 앞 창(1)이 등록한 소프트폰 창
ProcessStep3_Salesforce()
SoftphoneChromeHwnd := 0
Ck("FF10 앞 창이 등록한 소프트폰 창이면 제목에 CSMS가 있어도 CSMS 화면이 아님 -> 계약 목록 읽지 않음·추천 창 확인 (지금 길)", FakeScan.csmsN == 0 && FakeScan.applyN == 1, FakeScan.csmsN)
PopupManager.Close()
SetupCsms(MkPk(Two, "c1", "2"), "CSMS - LGE 서비스 Softphone")
ProcessStep3_Salesforce()
Ck("  앞 창 제목에 'Softphone'이 함께 있으면 CSMS 화면이 아님", FakeScan.csmsN == 0 && FakeScan.applyN == 1, FakeScan.csmsN)
PopupManager.Close()
; ---- 흐름: Shift+F2 ----
Setup1()
FakeScan.csmsRes := MkPk(Three, "c1", "3")
ProcessStep3_Salesforce("multi")
Ck("FS1 Shift+F2 CSMS 탭이 아님 -> 시작 전 거절 (작업 없음·오류 파일 없음·읽기 없음)", Runs.Length == 0 && Stops.Length == 0 && !IsMacroRunning && FakeScan.csmsN == 0
    && HasLog("F2   Shift+F2 - CSMS 화면(탭·창)이 앞이 아님 -> 시작 전 거절") && HasTip("⚠️ [Shift+F2] CSMS 계약 목록에서 계약을 클릭한 뒤 Shift+F2") && FakeScan.applyN == 0
    && KQCancels.Length == 1 && KQCancels[1] == "Shift+F2 시작 전 거절", Runs.Length)   ; (0.2.0 점검 gap-1: 남은 선입력 키 취소)
SetupCsms(MkPk(Three, "", "3"))
ProcessStep3_Salesforce("multi")
Ck("FS2 Shift+F2 계약 목록 하이라이트 없음 -> 시작 전 거절 (복사로 안 감)", Runs.Length == 0 && Stops.Length == 0 && CopyN == 0 && FakeScan.csmsN == 1
    && HasLog("F2   Shift+F2 - CSMS 계약 목록에 하이라이트 없음 -> 시작 전 거절")
    && KQCancels.Length == 1 && KQCancels[1] == "Shift+F2 시작 전 거절" && KQCancelAtRead[1] == 1, Runs.Length)   ; (0.2.0 점검 gap-1: 읽는 동안 담긴 키를 읽은 뒤 거절하며 취소)
SetupCsms(MkPk(Three, "c1", "3"))
ProcessStep3_Salesforce("multi")
order := ""
for c in Clicks
    order .= c " "
Ck("FS3 Shift+F2 세 계약 -> 기억은 '번호 번호 번호'·구독계약번호 칸에는 첫 번호만(0.2.1) 입력·확인 통과·1부 완료", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "25000001 25000002 25000003" && SavedNo == CurrentContractNo
    && Typed.Length >= 1 && Typed[1] == "25000001"
    && Trim(order) == "pencil combo Y contract util prod search mid sub" && CopyN == 0, LastRun() " / " CurrentContractNo)
Ck("FS3b 로그(개수만)·진행 툴팁 / 번호 원문 없음", HasLog("F2   Shift+F2 계약 목록 화면 읽기 - 하이라이트 열 계약번호 · 넣을 계약 3개 · 보이는 계약 3개 · 총 3건") && HasTip("🚀 [Shift+F2] 계약 3개 입력 중") && !HasTip("첫 번호만")   ; (0.6.0 UI/UX 툴팁 정리: 첫 번호만은 로그에)
    && HasLog("F2   Shift+F2 - 구독계약번호 칸에는 첫 번호만 (번호 모두는 이력셋 {계약번호}·물결 메뉴 계약번호)")
    && NoNumberInLogs() && !HasLog("가려진 계약"))
PopupManager.Close()
SetupCsms(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "정수기", h: 38, del: true }, { no: "25000003", prod: "정수기" }], "c1", "5"))
ProcessStep3_Salesforce("multi")
Ck("FS4 해지·만기 뺌 + 가려진 계약 있음(총 5 > 화면 3) -> 알리고 진행", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "25000001 25000003"
    && HasLog("F2   Shift+F2 계약 목록 화면 읽기 - 하이라이트 열 계약번호 · 넣을 계약 2개 · 해지·만기 1개 뺌 · 보이는 계약 3개 · 총 5건")
    && HasLog("F2   가려진 계약 있음 (목록 5건 중 화면 3건)") && HasTip("🚀 [Shift+F2] 계약 2개 입력 중 (가려진 계약 있음 - 목록 확인)") && !HasTip("해지·만기")   ; (0.6.0 UI/UX 툴팁 정리: 경고만 짧게 - 개수는 로그에)
    && Typed[1] == "25000001", CurrentContractNo)
PopupManager.Close()
SetupCsms(MkPk(Three, "c1", "2"))
ProcessStep3_Salesforce("multi")
Ck("FS5 화면 3 > 총 2 -> 넣기 전 멈춤 (상담 창 안 건드림)", LastStop().reason == "계약 목록 읽기 이상 - 화면 계약 3 > 총 2건" && LastStop().todo == "CSMS 계약 목록을 확인한 뒤 Shift+F2" && ActivateN == 0 && Clicks.Length == 0, LastStop().reason)
SetupCsms(MkPk([{ no: "25000001", prod: "정수기", h: 38, del: true }], "c1", "1"))
ProcessStep3_Salesforce("multi")
Ck("FS6 해지·만기 계약 하나를 하이라이트 -> 그 계약을 넣음 (0.2.1 해지 포함 - 멈추지 않음) + 로그 포함 글", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "25000001" && Typed[1] == "25000001"
    && HasLog("F2   Shift+F2 계약 목록 화면 읽기 - 하이라이트 열 계약번호 · 넣을 계약 1개 · 해지·만기 1개 포함(하이라이트가 해지·만기) · 보이는 계약 1개 · 총 1건"), LastRun())
PopupManager.Close()
SetupCsms(MkPk(Three, "c1", "3"))
NoTypeEcho := true   ; 칸 값이 안 바뀜 (빈 값) -> 입력 확인 실패
ProcessStep3_Salesforce("multi")
Ck("FS7 Shift+F2 입력 확인 실패 -> F2와 같은 이유·할 일 (0.2.1 - 첫 번호 숫자 비교)", LastStop().reason == "계약번호 입력 확인 안 됨 (칸 값이 계약번호와 다름·못 읽음)" && Typed[1] == "25000001"
    && LastStop().todo == "구독계약번호 칸 값 확인" && CountTag("util") == 0, LastStop().reason)
SetupCsms(MkPk(Three, "p2", "3"))
ProcessStep3_Salesforce("multi")
Ck("FS8 Shift+F2 제품군 칸 하이라이트 -> 계약번호를 넣음 (제품군만 아님)", LastRun() == "완료(증상 선택 팝업으로)" && CurrentContractNo == "25000002 25000003" && CountTag("contract") == 1, CurrentContractNo)
PopupManager.Close()
; 0.19.0 (사용자 2026-11-16): Shift+F2 제품군 여럿 -> F3 납부방법 줄용 CurrentProductGroups / 제품 검색·D4는 첫 제품군만 (CurrentProductGroup)
SetupCsms(MkPk([{ no: "25000001", prod: "정수기" }, { no: "25000002", prod: "비데" }, { no: "25000003", prod: "정수기" }], "c1", "3"))
ProcessStep3_Salesforce("multi")
Ck("FS8b Shift+F2 제품군 여럿 -> 첫 제품군으로 검색·완료 · F3 제품군 '정수기, 비데' · 로그는 개수만", LastRun() == "완료(증상 선택 팝업으로)" && CurrentProductGroup == "정수기" && CurrentProductGroups == "정수기, 비데"
    && HasLog(" · 총 3건 · 제품군 2개") && !HasLog("비데") && CountTag("search") == 1, CurrentProductGroup " / " CurrentProductGroups)
PopupManager.Close()
Setup1()
ProcessStep3_Salesforce()
Ck("FS8c 뒤이은 F2(하나) -> F3 제품군 비움 (제품군 하나만)", CurrentProductGroups == "", CurrentProductGroups)
PopupManager.Close()
Setup1()
NoTypeEcho := true
ProcessStep3_Salesforce()
Ck("FS9 (대조) F2 하나 입력 확인 실패 -> 예전 이유·할 일 그대로", LastStop().reason == "계약번호 입력 확인 안 됨 (칸 값이 계약번호와 다름·못 읽음)" && LastStop().todo == "구독계약번호 칸 값 확인", LastStop().reason)
; ---- 0.2.0 점검 고침 (2026-11-04) ----
; csms-2·f1doc-1: Shift+F2 1부 멈춤 할 일의 'F2' -> 'Shift+F2' (작업 이름 'F2 상담입력 1부 (Shift+F2)') / 2부·F2는 그대로
SetupCsms(MkPk([{ no: "25000001", prod: "공기청정기" }], "c1", "1"))
ProcessStep3_Salesforce("multi")
Ck("FS10 Shift+F2 D4(매핑 없는 제품군) -> 할 일 '… 넣은 뒤 Shift+F2 - …' + 작업 이름 '(Shift+F2)'", LastStop().reason == "제품매핑에 없는 제품군"
    && LastStop().todo == "물결 [F9] 제품매핑에 넣고 저장 뒤 Shift+F2" && StrLen(LastStop().todo) <= 40   ; (0.2.1 점검 gap-3 / 0.6.0 UI/UX T9: Shift+F2로 바꾼 글도 40자 안 - 검증 의견)
    && Begun.Length == 1 && Begun[1] == "F2 상담입력 1부 (Shift+F2)", LastStop().todo)
SetupCsms(MkPk(Three, "c1", "3"))
ActivateRet := false
ProcessStep3_Salesforce("multi")
Ck("FS11 Shift+F2 상담 창 활성화 실패 -> 할 일 'Alt+Q로 상담 창 등록 뒤 Shift+F2'", LastStop().todo == "Alt+Q로 상담 창 등록 뒤 Shift+F2", LastStop().todo)
Setup1()
ActivateRet := false
ProcessStep3_Salesforce()
Ck("FS11b (대조) F2는 그대로 'Alt+Q로 상담 창 등록 뒤 F2' + 작업 이름 그대로", LastStop().todo == "Alt+Q로 상담 창 등록 뒤 F2" && Begun[1] == "F2 상담입력 1부", LastStop().todo)
; 0.9.0 점검 gap-2: F2 연필 못 찾음 + ^1 뒤에도 상담 창 제목에 CSMS (세일즈포스 탭을 끌어내 상담 창에 CSMS만 남음) -> 할 일만 'Alt+Q로 … 다시 등록' (키 없이 - Shift+F2도 40자 안)
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.entry := { pencil: 0, drawer: 0, pencilHidden: false, sc: 0 }
ProcessStep3_Salesforce()
Ck("FF11 연필 못 찾음 + 상담 창 제목 CSMS -> 할 일 'Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록' · 로그 (동작은 그대로 멈춤)"
    , LastStop().reason == "'구독여부 편집' 단추 못 찾음" && LastStop().todo == "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록" && HasLog("F2   ^1 뒤에도 상담 창 제목에 CSMS"), LastStop().todo)
PopupManager.Close()
SetupCsms(MkPk(Three, "c1", "3"))
FakeScan.entry := { pencil: 0, drawer: 0, pencilHidden: false, sc: 0 }
ProcessStep3_Salesforce("multi")
Ck("  Shift+F2도 같은 할 일 (F2Stop이 키 이름을 붙이지 않음 - 40자 안)", LastStop().todo == "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록" && StrLen(LastStop().todo) <= 40, LastStop().todo)
Setup1()
FakeScan.entry := { pencil: 0, drawer: 0, pencilHidden: false, sc: 0 }
ProcessStep3_Salesforce()
Ck("  (대조) 제목 세일즈포스 -> 지금 할 일 '1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2'", LastStop().todo == "1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2" && !HasLog("F2   ^1 뒤에도"), LastStop().todo)
; 0.9.0 점검 reg-6 + 사용자 선택: 상담 창을 못 정한 까닭별 F2 멈춤 (여럿 / CSMS 화면인 창 있음) - 없음은 지금 글
Setup1()
TargetHwndRet := 0, ActivateRet := false   ; (가짜 ActivateWin은 창 번호를 보지 않음 - 실제는 0이면 거짓)
WinRoleWhy("main", "multi", 2)
ProcessStep3_Salesforce()
Ck("FS16 F2 상담 창이 여럿 -> 이유·할 일 '상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록'", LastStop().reason == "상담 브라우저 창이 여럿 (자동 등록 안 함)" && LastStop().todo == "상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록", LastStop().reason " / " LastStop().todo)
SetupCsms(MkPk(Three, "c1", "3"))
TargetHwndRet := 0, ActivateRet := false   ; (가짜 ActivateWin은 창 번호를 보지 않음 - 실제는 0이면 거짓)
WinRoleWhy("main", "csms", 1)
ProcessStep3_Salesforce("multi")
Ck("  Shift+F2 CSMS 화면인 창이 있어 못 정함 -> 이유·할 일 '쓸 상담 창을 누르고 Alt+Q [F1]로 등록' (키 이름 안 붙음 - 40자 안)"
    , LastStop().reason == "CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함" && LastStop().todo == "쓸 상담 창을 누르고 Alt+Q [F1]로 등록" && StrLen(LastStop().todo) <= 40, LastStop().todo)
Setup1()
TargetHwndRet := 0, ActivateRet := false   ; (가짜 ActivateWin은 창 번호를 보지 않음 - 실제는 0이면 거짓)
WinRoleWhy("main", "")
ProcessStep3_Salesforce()
Ck("  (대조) 까닭 모름·없음 -> 지금 글 '상담 브라우저 창 없음 (활성화 실패)'", LastStop().reason == "상담 브라우저 창 없음 (활성화 실패)" && LastStop().todo == "Alt+Q로 상담 창 등록 뒤 F2", LastStop().reason)
PopupManager.Close()
F2StopTodo(name, todo) {   ; 작업 이름 name으로 F2Stop -> 남은 할 일
    global IsMacroRunning, MacroName
    ResetAll()
    IsMacroRunning := true, MacroName := name
    F2Stop("시험", todo)
    return LastStop().todo
}
Ck("FS12 F2Stop 바꿈: 1부(Shift+F2)만 · 'F2 다시'·'(F1~F4)' 섞임 · 이미 Shift+F2는 그대로 · 2부·F2는 안 바꿈"
    , F2StopTodo("F2 상담입력 1부 (Shift+F2)", "추천 메뉴(F1~F4)로 추천 창 처리 뒤 F2 다시") == "추천 메뉴(F1~F4)로 추천 창 처리 뒤 Shift+F2 다시"
    && F2StopTodo("F2 상담입력 1부 (Shift+F2)", "CSMS 계약 목록의 제품군 칸 확인 뒤 F2") == "CSMS 계약 목록의 제품군 칸 확인 뒤 Shift+F2"
    && F2StopTodo("F2 상담입력 1부 (Shift+F2)", "해지·만기 아닌 계약을 클릭한 뒤 Shift+F2") == "해지·만기 아닌 계약을 클릭한 뒤 Shift+F2"
    && F2StopTodo("F2 상담입력 2부", "제품(소) 직접 선택 뒤 F2 다시") == "제품(소) 직접 선택 뒤 F2 다시"
    && F2StopTodo("F2 상담입력 1부", "잠시 뒤 F2 다시") == "잠시 뒤 F2 다시")
; csms-3: CSMS 탭 길에서만 작업 시작 뒤 KeptToRun 한 번 (계약 목록 읽기를 이번 작업 읽기로)
SetupCsms(MkPk(Three, "c1", "3"))
ProcessStep3_Salesforce("multi")
Ck("FS13 CSMS 길 -> 작업 시작 뒤 KeptToRun 1번 (이름·태그) + 증상 툴팁 [Shift+F2]", FakeScan.keptRun.Length == 1 && FakeScan.keptRun[1] == "ScanCsmsContracts|CSMS계약|1"
    && HasTip("ℹ️ [Shift+F2] 증상 선택"), FakeScan.keptRun.Length ? FakeScan.keptRun[1] : "없음")
PopupManager.Close()
Setup1()
ProcessStep3_Salesforce()
Ck("FS13b (대조) CSMS 탭 아님 -> KeptToRun 없음 · 증상 툴팁 [F2]", FakeScan.keptRun.Length == 0 && HasTip("ℹ️ [F2] 증상 선택"), FakeScan.keptRun.Length)
PopupManager.Close()
; f1doc-3: 새 멈춤 이유는 숫자가 실사용판 멈춤 툴팁 40자 안에 (두 자리 수도)
twelve := []
Loop 12
    twelve.Push({ no: String(25000000 + A_Index), valid: true, del: false, top: A_Index * 76, bot: A_Index * 76 + 76, prod: "정수기", cls: "", rowCls: "" })
p := F2CsmsPlan({ ok: true, list: true, total: 10, cons: twelve, shownN: 12, badN: 0, hiN: 1, hiText: "", hiIn: 1, hiIdx: 1, hiCol: "계약번호", hiColText: "" }, true)
Ck("FS14 '읽기 이상 - 화면 계약 12 > 총 10건' 40자 안 (실사용판 멈춤 툴팁)", p.why == "계약 목록 읽기 이상 - 화면 계약 12 > 총 10건" && StrLen(p.why) <= 40
    , StrLen(p.why))
; 0.2.1 (사용자 선택 2026-11-06 '그 목록에서 고름'): 제품(중)이 검색 전에 이미 같은 행으로 선택돼 있었으면 제품(소) 목록 그대로 인정 (F2SubSameOk -> WaitDrawerTreeItem sameOk)
;  - 실제 인정 시점(두 번째 확인부터)·로그는 t3 T5-10~12 (실제 WaitDrawerTreeItem)
;  - 0.2.1 점검 f2flow-1: 검색 전 선택 행의 번호 == 누른 번호([제품매핑] 위치) + 검색 전 목록이 이번 검색어의 결과(행 이름 절반 이상이 검색어를 품음)
Fridge := [Row("김치냉장고", 0), Row("냉장고", 1)]   ; 09:50 실측 모양 - '냉장고' 검색 목록, 2번 행 '냉장고' 선택
Ck("SS1 09:50 실측 모양 (같은 '냉장고' 검색·2번 행 선택 1개·누른 2번 행 같은 이름) + midSt 1 + 제품(소) 선택 0 + 행 충분 -> 참", F2SubSameOk(Fridge, "냉장고", 2, "냉장고", 1, 0, 3, 1, true))
Ck("SS1b 검색 전 목록이 이번 검색어 결과가 아님 (옛 '냉장고' 목록 + '에어컨' 검색 - 재시작 직후 길) -> 거짓", !F2SubSameOk(Fridge, "냉장고", 2, "에어컨", 1, 0, 3, 1, true))
Ck("SS1c 같은 이름 다른 번호 (앞 고객 1번 '에어컨' 선택 · 이번 2번 '에어컨') -> 거짓", !F2SubSameOk([Row("에어컨", 1), Row("에어컨", 0)], "에어컨", 2, "에어컨", 1, 0, 3, 1, true))
Ck("SS2 검색 전 선택 2개 -> 거짓", !F2SubSameOk([Row("냉장고", 1), Row("김치냉장고", 1)], "냉장고", 1, "냉장고", 1, 0, 3, 1, true))
Ck("SS3 선택된 행 이름이 누른 행과 다름 / 선택 없음 -> 거짓", !F2SubSameOk(Fridge, "김치냉장고", 2, "냉장고", 1, 0, 3, 1, true) && !F2SubSameOk([Row("냉장고", 0)], "냉장고", 1, "냉장고", 1, 0, 3, 1, true))
Ck("SS4 midSt 1 아님(-1 판정 불가·-2 이름 바뀜) -> 거짓", !F2SubSameOk(Fridge, "냉장고", 2, "냉장고", -1, 0, 3, 1, true) && !F2SubSameOk(Fridge, "냉장고", 2, "냉장고", -2, 0, 3, 1, true))
Ck("SS5 누르기 전 제품(소) 선택 1개 -> 거짓 (선택 풀림 신호 길 그대로)", !F2SubSameOk(Fridge, "냉장고", 2, "냉장고", 1, 1, 3, 1, true))
Ck("SS6 제품(소) 행 모자람·누르기 전 목록 열 섞임/스크롤 -> 거짓", !F2SubSameOk(Fridge, "냉장고", 2, "냉장고", 1, 0, 1, 2, true) && !F2SubSameOk(Fridge, "냉장고", 2, "냉장고", 1, 0, 3, 1, false))
Setup1()
FakeScan.treeFn := (c) => (c == 2) ? [Row("정수기", 1)] : (CountTag("sub") ? [Row("S", 1)] : [Row("S", 0)])   ; 제품(중) 정수기(검색어 결과)가 검색 전부터 선택 · 제품(소) 선택 없이 떠 있음
FakeScan.waitItemQ := [Row("정수기", 1, "mid"), Row("S", 0, "sub")]
ProcessStep3_Salesforce()
Ck("SS7 흐름: 같은 제품(중) 다시 누름 -> 제품(소) 대기에 sameOk 참 + 1부 완료", LastRun() == "완료(증상 선택 팝업으로)" && FakeScan.waitArgs.Length == 2 && IsObject(FakeScan.waitArgs[2].sameOk)   ; (0.2.1 점검 f2flow-2: 누르기 전 행 사라짐을 보는 함수)
    && !IsObject(FakeScan.waitArgs[1].sameOk), LastRun() " / 대기 수 " FakeScan.waitArgs.Length)
PopupManager.Close()
Setup1()
ProcessStep3_Salesforce()
Ck("SS8 (대조) 누르기 전 제품(소)에 선택이 있음(Setup1 기본) -> sameOk 거짓 (지금 길)", FakeScan.waitArgs.Length == 2 && !IsObject(FakeScan.waitArgs[2].sameOk))
PopupManager.Close()
global Col2N := 0
SS9Tree(c) {   ; 검색 전(첫 2열 읽기)에는 다른 이름(X)이 선택 / 그 뒤는 M (최상위 fat arrow 안 대입은 지역 변수 - 함수로)
    global Col2N
    if (c == 2) {
        Col2N += 1
        return (Col2N == 1) ? [Row("정수기A", 1)] : [Row("정수기", 1)]   ; (검색어는 둘 다 품음 - 이름만 다름)
    }
    return CountTag("sub") ? [Row("S", 1)] : [Row("S", 0)]
}
Setup1()
Col2N := 0
FakeScan.treeFn := SS9Tree
FakeScan.waitItemQ := [Row("정수기", 1, "mid"), Row("S", 0, "sub")]
ProcessStep3_Salesforce()
Ck("SS9 검색 전 선택 행 이름이 누른 행과 다름 -> sameOk 거짓", FakeScan.waitArgs.Length == 2 && !IsObject(FakeScan.waitArgs[2].sameOk))
Ck("SS9b 0.17.1 점검·0.18.0: 다른 제품(중)을 누름 -> 제품(소) 대기 quick 거짓 (지금처럼 0.5초)"
    , FakeScan.waitArgs.Length == 2 && FakeScan.waitArgs[2].quick == false)
PopupManager.Close()
; 0.18.0 (사용자 선택 '같은 제품만 0.2초'): 제품(중) quick = 바로 앞 F2가 같은 검색어로 고른 그 목록(서명)이 검색 전에 그대로 있을 때만
;  (Setup1의 2열 목록 [M 선택] 서명 '1:|M' / 검색어 '정수기')
qRun(term, sig) {
    global LastProdSearch
    Setup1()
    LastProdSearch := { term: term, sig: sig }
    ProcessStep3_Salesforce()
    q := (FakeScan.waitArgs.Length >= 1) ? FakeScan.waitArgs[1].quick : "대기 없음"
    PopupManager.Close()
    return q
}
qSame := qRun("정수기", "1:|M"), qTerm := qRun("냉장고", "1:|M"), qSig := qRun("정수기", "1:|X"), qNone := qRun("", "")
Ck("SS9c 0.18.0 제품(중) quick: 같은 검색어 + 같은 목록이면 참 / 검색어가 다름·목록이 다름·기억 없음(재시작 뒤)이면 거짓"
    , qSame == true && qTerm == false && qSig == false && qNone == false, qSame " / " qTerm " / " qSig " / " qNone)
; 0.2.1 점검 drawer-1: 제품(중) 누르기 직전에 제품(소) 그 행 요소가 이미 사라졌으면 제품(소) 기준을 다시 읽음 -> '사라짐' 신호는 다시 읽은 행으로
global Col3N := 0
SS10Tree(c) {   ; 첫 제품(소) 기준 읽기만 사라진 행 (누르기 전 다시 그리기) / 그 뒤는 새 행
    global Col3N
    if (c == 2)
        return [Row("정수기", 1)]
    Col3N += 1
    return (Col3N == 1) ? [GoneRow("S", 0, "subold")] : CountTag("sub") ? [Row("S", 1)] : [Row("S", 0, "subnew")]
}
Setup1()
Col3N := 0
FakeScan.treeFn := SS10Tree
FakeScan.waitItemQ := [Row("정수기", 1, "mid"), Row("S", 0, "sub")]
ProcessStep3_Salesforce()
ss10Same := (FakeScan.waitArgs.Length == 2) ? FakeScan.waitArgs[2].sameOk : 0
Ck("SS10 누르기 전 제품(소) 행 사라짐 -> 기준 다시 읽음(로그) · sameOk는 다시 읽은 행을 봄(안 사라짐 -> 거짓) · 1부 완료", LastRun() == "완료(증상 선택 팝업으로)"
    && HasLog("UIA  제품(소) 행이 제품(중) 누르기 전에 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (1행 · 선택 0개)") && IsObject(ss10Same) && ss10Same.Call() == false
    , LastRun() " / 읽기 " Col3N)
PopupManager.Close()
; 0.2.1 점검 drawer-1: 제품(중)을 다시 누름(선택 미반영) -> '사라짐'을 믿지 않는 함수(늘 거짓) + 로그
global Col2M := 0
SS11Tree(c) {   ; 검색 전 제품(중) 정수기 선택 1 / 누른 뒤 첫 확인은 선택 0 (다시 누름) -> 두 번째 누름 뒤 1
    global Col2M
    if (c == 2) {
        Col2M += 1
        return (Col2M == 1 || CountTag("mid2") >= 1) ? [Row("정수기", 1)] : [Row("정수기", 0, "mid2")]   ; 다시 누를 때는 확인 중 읽은 행(mid2)을 누름
    }
    return CountTag("sub") ? [Row("S", 1)] : [GoneRow("S", 0, "subgone")]
}
Setup1()
Col2M := 0
FakeScan.treeFn := SS11Tree
FakeScan.waitItemQ := [Row("정수기", 1, "mid"), Row("S", 0, "sub")]
ProcessStep3_Salesforce()
ss11Same := (FakeScan.waitArgs.Length == 2) ? FakeScan.waitArgs[2].sameOk : 0
Ck("SS11 제품(중) 다시 누름 -> sameOk는 늘 거짓(한도 절반 뒤에만) + 로그 · 1부 완료", LastRun() == "완료(증상 선택 팝업으로)" && CountTag("mid") == 1 && CountTag("mid2") == 1
    && HasLog("UIA  제품(중)을 새 행으로 누르거나 다시 누름 -> 제품(소) 목록 그대로 인정은 한도의 절반 뒤에만") && IsObject(ss11Same) && ss11Same.Call() == false
    , LastRun() " / 제품(중) 누름 " CountTag("mid") "+" CountTag("mid2"))
PopupManager.Close()
; 0.2.1 (사용자 2026-11-06 '빗금 친 곳에서 누르면 빗금 친 것 포함'): 하이라이트 계약이 해지·만기면 해지·만기 포함으로 모두 -> 칸에는 하이라이트 계약 / 계약 하나면 로그·툴팁에 '첫 번호만' 없음
SetupCsms(MkPk([{ no: "25000001", prod: "정수기", h: 38, del: true }, { no: "25000002", prod: "정수기" }, { no: "25000003", prod: "정수기" }], "c1", "3"))
ProcessStep3_Salesforce("multi")
Ck("FS17 하이라이트 계약 해지·만기 -> 칸에는 하이라이트 계약(25000001) · 기억은 셋 다 (해지 포함)", LastRun() == "완료(증상 선택 팝업으로)" && Typed[1] == "25000001" && CurrentContractNo == "25000001 25000002 25000003"
    && HasLog("해지·만기 1개 포함(하이라이트가 해지·만기)") && !HasTip("해지·만기")   ; (0.6.0 UI/UX 툴팁 정리: 개수는 로그에)
    , Typed.Length ? Typed[1] : "넣은 글 없음")
PopupManager.Close()
SetupCsms(MkPk([{ no: "25000001", prod: "정수기" }], "c1", "1"))
ProcessStep3_Salesforce("multi")
Ck("FS17b 계약 하나 -> 칸에 그 번호 · '첫 번호만' 로그·툴팁 없음", LastRun() == "완료(증상 선택 팝업으로)" && Typed[1] == "25000001" && CurrentContractNo == "25000001"
    && !HasLog("첫 번호만") && !HasTip("첫 번호만") && HasTip("🚀 [Shift+F2] 계약 1개 입력 중"), LastRun())
PopupManager.Close()
; 0.2.1 점검 gap-4: Shift+F2 시작 전 거절 두 갈래 모두 '같은 키 두 번 뒤 미리 누른 키 안 받음'(dupBlock)을 풂 / 받아 시작한 1부는 건드리지 않음
Setup1()
KeyQ.dupBlock := true
ProcessStep3_Salesforce("multi")
Ck("FS15 Shift+F2 CSMS 탭 아님 거절 -> dupBlock 풂", !KeyQ.dupBlock && Runs.Length == 0 && HasLog("CSMS 화면(탭·창)이 앞이 아님 -> 시작 전 거절"))
SetupCsms(MkPk(Three, "", "3"))
KeyQ.dupBlock := true
ProcessStep3_Salesforce("multi")
Ck("FS16 계약 목록 하이라이트 없음 거절 -> dupBlock 풂", !KeyQ.dupBlock && Runs.Length == 0 && HasLog("CSMS 계약 목록에 하이라이트 없음 -> 시작 전 거절"))
SetupCsms(MkPk(Three, "c1", "3"))
KeyQ.dupBlock := true
ProcessStep3_Salesforce("multi")
Ck("FS16b (대조) 받아 시작한 Shift+F2는 여기서 풀지 않음 (작업 끝 KeyQueueOnEnd·받는 Shift 누름이 풂 - t10)", KeyQ.dupBlock && LastRun() == "완료(증상 선택 팝업으로)")
KeyQ.dupBlock := false
PopupManager.Close()
; 탭 전환 끝내 실패 -> 0(멈춤 그대로) + 실패 로그 (0.6.0 사용자 선택 H2-3: 멈추기 전 진단 로그 줄은 뺌)
ResetAll()
IsMacroRunning := true
FakeScan.drawerFn := () => { isSearchOpen: true, utilityBtn: 0, prodTab: 0, sympTab: Rc({ tag: "symp", selected: 1 }), searchInput: 0, saveBtn: 0, aiBtn: 0, aiOutside: 0 }
r := WaitDrawerTabSwitch(1, "sympTab", A_TickCount, 200)
Ck("DG6 탭 선택 1인데 Search 칸 없음 -> 0(멈춤 그대로) + 실패 로그 · 진단 줄 없음 (H2-3)", r == 0
    && HasLog("UIA  검색 도구 탭 전환 실패: sympTab (선택상태 1)") && !HasLog("서랍 입력칸 진단"))
Logs := []
FakeScan.drawerFn := () => { isSearchOpen: true, utilityBtn: 0, prodTab: 0, sympTab: Rc({ tag: "symp", selected: 1 }), searchInput: Rc({ tag: "search" }), saveBtn: 0, aiBtn: 0, aiOutside: 0 }
r := WaitDrawerTabSwitch(1, "sympTab", A_TickCount, 200)
Ck("DG7 (대조) 전환 확인 -> 실패 로그 없음", IsObject(r) && !HasLog("탭 전환 실패"))
IsMacroRunning := false

; =====================================================================
; G. 0.20.0 세일즈포스 화면 F2 - 안 된 곳부터 (사용자 2026-11-18 / 업무 PC 실측 2026-11-18 줄 이름 꼴)
; =====================================================================
Out("== G. 0.20.0 세일즈포스 화면 F2 ==")
global On3 := { y: true, num: true, prod: true }, MemoTxt := "저장 시 이 필드가 계산됨"
RS(o := 0) {   ; 레코드 칸 읽기 결과 흉내 (기본 = 편집 칸 닫힘·구독여부 빈 값·계약번호 빈 칸·제품 저장 전)
    r := { ok: true, subRow: "구독여부구독여부 편집", noRow: "구독계약번호구독계약번호 편집", prodRow: "제품명(소)", prodN: 1, sympRow: "접수증상(소)", sympN: 1
         , comboHas: false, comboVal: "", noEditHas: false, noEditVal: "" }
    if IsObject(o)
        for k, v in o.OwnProps()
            r.%k% := v
    return r
}
RsEdit(o := 0) {   ; 편집 칸이 열린 화면 (F2 1부 뒤 증상 [저장] 전 - 콤보 'Y'·계약번호 칸 값·줄 이름 '구독계약번호'만·제품명(소) 안내 글)
    r := RS({ subRow: "구독여부", noRow: "구독계약번호", prodRow: "제품명(소)" MemoTxt, sympRow: "접수증상(소)" MemoTxt, comboHas: true, comboVal: "Y", noEditHas: true, noEditVal: "23456789" })
    if IsObject(o)
        for k, v in o.OwnProps()
            r.%k% := v
    return r
}
global SavedRows := { prodRow: "제품명(소)정수기_직수", sympRow: "접수증상(소)누수" }   ; 제품·증상 저장 끝 (읽기 모드)
Mg(a, b) {   ; 두 흉내 객체 합치기 (b가 이김)
    r := {}
    for k, v in a.OwnProps()
        r.%k% := v
    for k, v in b.OwnProps()
        r.%k% := v
    return r
}
; --- 판정 (F2ResumePlan) ---
p := F2ResumePlan(RS(), "23456789", "정수기", On3)
Ck("GP1 닫힘·빈 칸·저장 전 -> 셋 다 함 · 로그 낱말", p.way == "go" && p.doY && p.doNo && p.doProd && p.saved == 0 && !p.editing
    && p.desc == "구독여부 넣음 · 계약번호 넣음 · 제품 저장 전 · 증상 저장 전" && p.doSymp, p.way " / " p.desc)
p := F2ResumePlan(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기", On3)
Ck("GP2 닫힘·'Y'·같은 번호·제품·증상 저장 끝 -> 증상만 다시 고름 (0.22.0 - 예전: 할 일 없음)", p.way == "go" && !p.doY && !p.doNo && !p.doProd && p.doSymp && p.yDone == 1 && p.noSt == "same" && p.saved == 1 && p.sympSaved == 1
    && p.desc == "구독여부 됨 · 계약번호 됨 · 제품 저장 끝 · 증상 저장 끝 - 다시 고름", p.way " / " p.desc)
p := F2ResumePlan(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기", { y: true, num: true, prod: true, symp: false })
Ck("GP2b (0.22.0) 모두 저장 끝 + 증상 구간 꺼짐 -> 할 일 없음 (예전 그대로)", p.way == "none" && !p.doSymp, p.way " / " p.desc)
p := F2ResumePlan(RsEdit(), "23456789", "정수기", On3)
Ck("GP3 편집 칸 열림(1부 뒤 Esc)·콤보 'Y'·칸 같은 번호·안내 글만 -> 제품부터 (저장 전 · 안내 글만 표시)", p.way == "go" && !p.doY && !p.doNo && p.doProd && p.doSymp && p.saved == 0 && p.editing && p.prodMemo
    && p.desc == "구독여부 됨 · 계약번호 됨 · 제품 저장 전 · 증상 저장 전", p.way " / " p.desc)
p := F2ResumePlan(RsEdit({ prodRow: "제품명(소)정수기_직수" MemoTxt, sympRow: "접수증상(소)누수" MemoTxt }), "23456789", "정수기", On3)
Ck("GP4 편집 칸 열림·저장된 값 + 안내 글 -> 저장 끝 · 증상만 다시 (사용자 사진 2026-11-18 / 0.22.0 - 예전: 할 일 없음)", p.way == "go" && !p.doProd && p.doSymp && p.saved == 1, p.way " / " p.saved)
p := F2ResumePlan(RsEdit({ prodRow: "제품명(소) 정수기_직수`r`n" MemoTxt " " }), "23456789", "정수기", On3)
Ck("GP4b 값과 안내 글 사이 빈칸·줄바꿈 -> 저장 끝 (Trim)", p.saved == 1, p.saved)
p := F2ResumePlan(RS({ prodRow: "제품명(소) `n" MemoTxt }), "23456789", "정수기", On3)
Ck("GP4c 안내 글만(빈칸 낌) -> 저장 전", p.saved == 0 && p.doProd, p.saved)
p := F2ResumePlan(RS({ noRow: "구독계약번호34567890구독계약번호 편집" }), "23456789", "정수기", On3)
Ck("GP5 닫힘·칸에 다른 번호 -> 멈춤 (이유·할 일에 번호 없음)", p.way == "stop" && p.why == "구독계약번호 칸에 다른 번호 있음" && p.todo == "칸 번호 확인 - 바꾸려면 직접"
    && !RegExMatch(p.why p.todo p.desc, "\d{4}") && InStr(p.desc, "계약번호 칸에 다른 번호"), p.way " / " p.why)
p := F2ResumePlan(RsEdit({ noEditVal: "34567890" }), "23456789", "정수기", On3)
Ck("GP5b 편집 칸 값이 다른 번호 -> 멈춤", p.way == "stop" && p.noSt == "other", p.way)
p := F2ResumePlan(RS({ noRow: "구독계약번호34567890구독계약번호 편집" }), "23456789", "정수기", { y: true, num: false, prod: true })
Ck("GP5c 다른 번호지만 계약번호 구간 꺼짐 -> 멈추지 않음 · 계약번호 안 넣음", p.way == "go" && p.doY && !p.doNo && InStr(p.desc, "계약번호 구간 꺼짐"), p.way " / " p.desc)
p := F2ResumePlan(RS({ prodRow: "", prodN: 0 }), "23456789", "정수기", On3)
Ck("GP6 제품명(소) 줄 없음 + 제품군 기억 -> 멈춤 (판정 불가 - [저장] 두 번 막음)", p.way == "stop" && p.why == "제품 저장 여부 못 읽음 (제품명(소) 줄 없음)" && p.saved == -1, p.why)
p := F2ResumePlan(RS({ prodRow: "", prodN: 2 }), "23456789", "정수기", On3)
Ck("GP6b 제품명(소) 줄 여럿 -> 멈춤 '여럿'", p.way == "stop" && p.why == "제품 저장 여부 못 읽음 (제품명(소) 줄 여럿)", p.why)
p := F2ResumePlan({ ok: false }, "23456789", "정수기", On3)
Ck("GP6c 화면 읽기 실패 + 제품군 기억 -> 멈춤 '화면 읽기 실패'", p.way == "stop" && InStr(p.why, "화면 읽기 실패"), p.why)
p := F2ResumePlan({ ok: false }, "23456789", "", On3)
Ck("GP6d 화면 읽기 실패 + 계약번호만 기억 -> 'Y'·계약번호 함 (계약번호 칸은 넣기 직전 다시 봄)", p.way == "go" && p.doY && p.doNo && !p.doProd && p.noSt == "unknown", p.way)
p := F2ResumePlan(RS({ prodRow: "", prodN: 0 }), "23456789", "", On3)
Ck("GP6e 제품명(소) 줄 없음이어도 제품군 기억 없으면 멈추지 않음 (구독여부·계약번호까지)", p.way == "go" && p.doY && p.doNo && !p.doProd && InStr(p.desc, "제품군 기억 없음"), p.desc)
p := F2ResumePlan(RS(), "", "정수기", On3)
Ck("GP7 계약번호 기억 없음 -> 제품만", p.way == "go" && !p.doY && !p.doNo && p.doProd && p.desc == "계약번호 기억 없음 · 제품 저장 전 · 증상 저장 전", p.desc)
p := F2ResumePlan(RS(), "", "", On3)
Ck("GP8 기억 둘 다 없음 -> 할 일 없음", p.way == "none", p.way)
p := F2ResumePlan(RS({ subRow: "구독여부N구독여부 편집" }), "23456789", "정수기", On3)
Ck("GP9 구독여부 다른 값 -> 'Y' 고름", p.doY && p.yDone == 0, p.yDone)
p := F2ResumePlan(RsEdit({ noEditHas: false, noEditVal: "" }), "23456789", "정수기", On3)
Ck("GP10 편집 칸 열림인데 계약번호 칸 못 읽음 (줄 이름 '구독계약번호'만) -> 못 읽음 · 넣는 쪽", p.noSt == "unknown" && p.doNo, p.noSt)
p := F2ResumePlan(RS(), "23456789", "정수기", { y: false, num: false, prod: true })
Ck("GP11 구독여부 구간 꺼짐 -> 'Y'·계약번호 안 함", !p.doY && !p.doNo && p.doProd && InStr(p.desc, "구독여부 구간 꺼짐") && !InStr(p.desc, "계약번호"), p.desc)
p := F2ResumePlan(RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }), "23456789", "정수기", { y: true, num: true, prod: false, symp: true })
Ck("GP12 제품 구간 꺼짐·나머지 됨 -> 할 일 없음 (줄이 있어도 저장 여부 안 봄)", p.way == "none" && InStr(p.desc, "제품 구간 꺼짐"), p.desc)
; --- 서랍 고른 그대로 (F2ResumeDrawerOk) ---
d := F2ResumeDrawerOk(1, " 정수기 ", "정수기", [Row("M", 1), Row("M2", 0)], [Row("S", 1)], 1, 1)
Ck("GD1 탭 선택·Search 값 같음·(중)(소) 선택 1개씩·번호 맞음 -> 고른 행 이름", IsObject(d) && d.midName == "M" && d.subName == "S")
Ck("GD2 탭 선택 아님(-1·0) -> 아님", !F2ResumeDrawerOk(-1, "정수기", "정수기", [Row("M", 1)], [Row("S", 1)], 1, 1) && !F2ResumeDrawerOk(0, "정수기", "정수기", [Row("M", 1)], [Row("S", 1)], 1, 1))
Ck("GD3 Search 값 다름·빈 검색어 -> 아님", !F2ResumeDrawerOk(1, "냉장고", "정수기", [Row("M", 1)], [Row("S", 1)], 1, 1) && !F2ResumeDrawerOk(1, "", "", [Row("M", 1)], [Row("S", 1)], 1, 1))
Ck("GD4 (중) 선택 2개·(소) 선택 0개 -> 아님", !F2ResumeDrawerOk(1, "정수기", "정수기", [Row("M", 1), Row("M2", 1)], [Row("S", 1)], 1, 1)
    && !F2ResumeDrawerOk(1, "정수기", "정수기", [Row("M", 1)], [Row("S", 0)], 1, 1))
Ck("GD5 선택 행 번호가 기억 제품 번호와 다름 -> 아님", !F2ResumeDrawerOk(1, "정수기", "정수기", [Row("M1", 0), Row("M", 1)], [Row("S", 1)], 1, 1)
    && F2ResumeDrawerOk(1, "정수기", "정수기", [Row("M1", 0), Row("M", 1)], [Row("S0", 0), Row("S", 1)], 2, 2))
Ck("GD6 목록 못 읽음(0)·빈 목록 -> 아님", !F2ResumeDrawerOk(1, "정수기", "정수기", 0, [Row("S", 1)], 1, 1) && !F2ResumeDrawerOk(1, "정수기", "정수기", [], [Row("S", 1)], 1, 1))

; --- 흐름 (ProcessStep3_Salesforce) ---
LogsText() {   ; 로그 줄 모두 (줄바꿈으로)
    s := ""
    for l in Logs
        s .= l "`n"
    return s
}
SentList() {   ; 보낸 키 (쉼표 없이 빈칸으로)
    s := ""
    for k in Sent
        s .= k " "
    return s
}
SetupSf(rs, no, prod) {   ; Setup1 + 앞 창 = 상담 창(1) + 기억값 + 레코드 읽기 결과 (복사·확인창이 일어나면 시험이 잡게 CopyQ·MsgRet를 둠)
    global
    Setup1()
    FrontA := 1, CopyQ := ["34567890", "비데"], MsgRet := "Cancel"
    CurrentContractNo := no, CurrentProductGroup := prod, CurrentProductGroups := ""
    FakeScan.resumeRes := rs
}
; GF1 기억 둘 다 없음 -> 시작 전 끝
SetupSf(RS(), "", "")
KeyQ.dupBlock := true
ProcessStep3_Salesforce()
Ck("GF1 기억값 없음 -> 작업 시작 전 끝 (작업·창·누름·복사 없음 · 선입력 취소 · 로그·툴팁)", Begun.Length == 0 && ActivateN == 0 && Clicks.Length == 0 && CopyN == 0 && Stops.Length == 0
    && HasLog("F2   세일즈포스 화면 F2 - 계약번호·제품군 기억 없음 -> 할 일 없음 (시작 전 끝)") && KQCancels.Length && KQCancels[1] == "F2 할 일 없음" && !KeyQ.dupBlock
    && HasTip("ℹ️ [F2] 계약 기억 없음 - CSMS 계약 목록에서 F2"), "작업 " Begun.Length " / 누름 " Clicks.Length)
KeyQ.dupBlock := false
; GF2 닫힘·빈 칸·저장 전·서랍 닫힘 -> 처음부터 (복사·확인창 없이 기억값으로)
SetupSf(RS(), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("GF2 안 된 것 모두 -> 'Y'·계약번호·제품·증상 팝업 (복사·확인창 없음 · 기억값 그대로)", ClickOrder() == "pencil combo Y contract util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)"
    && CopyN == 0 && Typed.Length == 2 && Typed[1] == "23456789" && CurrentContractNo == "23456789" && CurrentProductGroup == "정수기" && FakeScan.resumeN == 1
    && HasLog("F2   세일즈포스 화면 F2 - 안 된 곳부터 (구독여부 넣음 · 계약번호 넣음 · 제품 저장 전 · 증상 저장 전 -> 구독여부부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
; GF3 1부 뒤 증상 팝업 Esc (편집 칸 열림·'Y'·같은 번호·안내 글만 + 서랍 고른 그대로) -> 아무것도 누르지 않고 증상 팝업부터
SetupSf(RsEdit(), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: true, contractEdit: Rc({ tag: "contract" }), tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "정수기"
FakeScan.treeFn := (c) => (c == 2) ? [Row("M", 1)] : [Row("S", 1)]
ProcessStep3_Salesforce()
Ck("GF3 1부 뒤 Esc -> 누름·입력 없이 증상 팝업 · 고른 행 이름·확인 1 · 로그", Clicks.Length == 0 && Typed.Length == 0 && LastRun() == "완료(증상 선택 팝업으로)" && PopupManager.IsActive("symptom")
    && Step3Context.midName == "M" && Step3Context.subName == "S" && Step3Context.midSt == 1 && Step3Context.subSt == 1 && !Step3Context.productOnly
    && HasLog("F2   세일즈포스 화면 F2 - 안 된 곳부터 (구독여부 됨 · 계약번호 됨 · 제품 저장 전 · 증상 저장 전 · 서랍 고른 그대로 -> 증상 팝업부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
; GF3b 서랍 Search 값이 다름 -> 지금처럼 제품 검색부터 (열린 서랍·선택된 탭이라 search부터)
SetupSf(RsEdit(), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: true, contractEdit: Rc({ tag: "contract" }), tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "냉장고"
ProcessStep3_Salesforce()
Ck("GF3b 서랍 고른 것 다름 -> 제품 검색부터 (search·mid·sub)", ClickOrder() == "search mid sub" && LastRun() == "완료(증상 선택 팝업으로)"
    && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 전 · 증상 저장 전 · 서랍 고른 것 다름 -> 제품 검색부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
; GF3c 서랍 고른 그대로지만 증상 구간 꺼짐 -> 증상 팝업 없이 '완료(구간 꺼짐)'
SetupSf(RsEdit(), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: true, contractEdit: Rc({ tag: "contract" }), tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "정수기"
FakeScan.treeFn := (c) => (c == 2) ? [Row("M", 1)] : [Row("S", 1)]
OptCurrent := Map("구간_F2_증상", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF3c 증상 구간 꺼짐 -> 증상 팝업 없이 1부 끝", Clicks.Length == 0 && LastRun() == "완료(구간 꺼짐)" && !PopupManager.IsActive("symptom"), LastRun())
; GF4 저장 끝·모두 됨 -> 0.22.0 증상만 다시 고름 / 증상 구간을 끄면 예전처럼 할 일 없음 (누름 없음)
;  - 기대값 바뀜 (0.22.0 사용자 2026-11-23 '증상이 입력되어 있을 때 증상 팝업을 물어봐'): 예전 '서랍 닫힘 -> 제품 검색부터(util prod search mid sub)'
;    -> 제품·증상 모두 저장 끝이라 서랍을 열지 않고 증상 팝업 먼저 (누름·입력 없음 - 같음·다름은 2부가 가림)
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("GF4 (0.22.0) 저장 끝·모두 됨 -> 서랍 없이 증상 팝업 먼저 (누름·입력 없음) · 1부 결과 sympFirst·저장된 값 · recSave 거짓", Clicks.Length == 0 && Typed.Length == 0 && Stops.Length == 0 && LastRun() == "완료(증상 선택 팝업으로)"
    && Step3Context.sympFirst && Step3Context.sympVal == "누수" && !Step3Context.recSave && IsObject(Step3Context.prodInfo) && Step3Context.prodInfo.mid == "정수기"
    && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 끝 · 증상 저장 끝 - 다시 고름 -> 증상 팝업 먼저)") && HasLog("F2   제품·증상 저장 끝 -> 증상 팝업 먼저") && !InStr(LogsText(), "누수")
    , LastRun() " / " ClickOrder() " / " RegExReplace(LogsText(), "s).*(F2   세일즈포스 화면 F2[^\n]*).*", "$1"))
PopupManager.Close()
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
OptCurrent := Map("구간_F2_증상", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF4b 저장 끝·모두 됨 + 증상 구간 꺼짐 -> '완료(할 일 없음)' (누름·입력·멈춤 없음)", Clicks.Length == 0 && Typed.Length == 0 && Stops.Length == 0 && LastRun() == "완료(할 일 없음)"
    && HasTip("ℹ️ [F2] 할 일 없음") && HasLog("F2   할 일 없음 -> 끝"), LastRun())
; GF5 칸에 다른 번호 -> 누르기 전 멈춤
SetupSf(RS({ noRow: "구독계약번호34567890구독계약번호 편집" }), "23456789", "정수기")
ProcessStep3_Salesforce()
st := LastStop()
Ck("GF5 다른 번호 -> 덮어쓰지 않고 멈춤 (누름 없음)", Clicks.Length == 0 && Typed.Length == 0 && st.reason == "구독계약번호 칸에 다른 번호 있음" && st.todo == "칸 번호 확인 - 바꾸려면 직접"
    && st.step == "안 된 단계 읽기" && HasLog("-> 멈춤)"), st.reason)
; GF6 구독여부 'Y' 됨·계약번호 빈 칸·편집 칸 닫힘 -> 연필로 편집 칸만 열고 콤보는 안 건드림
SetupSf(RS({ subRow: "구독여부Y구독여부 편집" }), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("GF6 'Y' 됨 -> 연필·계약번호 칸만 (콤보·'Y' 안 누름) · 제품까지", ClickOrder() == "pencil contract util prod search mid sub" && Typed.Length == 2 && Typed[1] == "23456789"
    && LastRun() == "완료(증상 선택 팝업으로)" && HasLog("(구독여부 됨 · 계약번호 넣음 · 제품 저장 전 · 증상 저장 전 -> 계약번호부터)"), ClickOrder())
PopupManager.Close()
; GF7 제품 저장 끝인데 구독여부 빈 값 -> 'Y'·계약번호만 넣고 '레코드 [저장]은 직접' (서랍·[저장] 없음)
SetupSf(RS(SavedRows), "23456789", "정수기")
ProcessStep3_Salesforce()
;  - 기대값 바뀜 (0.22.0 증상 팝업 먼저): 예전 'Y'·계약번호 뒤 'util prod search mid sub' -> 'Y'·계약번호까지 하고 서랍 없이 증상 팝업 (넣었으므로 recSave 참)
Ck("GF7 (0.22.0) 저장 끝·'Y' 빈 값 -> 'Y'·계약번호 뒤 서랍 없이 증상 팝업 먼저 · recSave 참", ClickOrder() == "pencil combo Y contract" && LastRun() == "완료(증상 선택 팝업으로)" && Stops.Length == 0
    && Step3Context.sympFirst && Step3Context.recSave, ClickOrder() " / " LastRun())
PopupManager.Close()
SetupSf(RS(SavedRows), "23456789", "정수기")
OptCurrent := Map("구간_F2_증상", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF7b 증상 구간 꺼짐 -> 예전처럼 'Y'·계약번호만 · 완료(레코드 [저장]은 직접) · 서랍 안 엶", ClickOrder() == "pencil combo Y contract" && LastRun() == "완료(레코드 [저장]은 직접)" && Stops.Length == 0
    && HasTip("✅ [F2] 완료 - 레코드 [저장]은 직접") && HasLog("F2   제품 저장 끝 - 구독여부·계약번호만 넣음 (할 일: 레코드 [저장]은 직접)"), ClickOrder() " / " LastRun())
; GF8 계약번호만 기억 -> 구독여부·계약번호까지 (제품매핑 D4 멈춤 없음)
SetupSf(RS(), "23456789", "")
ProcessStep3_Salesforce()
Ck("GF8 계약번호만 기억 -> 'Y'·계약번호까지 '완료(구독여부·계약번호까지)' · 제품군 기억 그대로 빈 값", ClickOrder() == "pencil combo Y contract" && LastRun() == "완료(구독여부·계약번호까지)"
    && CurrentProductGroup == "" && Stops.Length == 0 && HasTip("✅ [F2] 완료 - 구독여부·계약번호까지") && HasLog("F2   제품 할 일 없음 - 구독여부·계약번호까지 하고 끝"), ClickOrder() " / " LastRun())
; GF9 제품군만 기억 -> 제품부터 (제품군만 길)
SetupSf(RS(), "", "정수기")
ProcessStep3_Salesforce()
Ck("GF9 제품군만 기억 -> 제품부터 · 1부 결과 '제품군만'", ClickOrder() == "util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && Step3Context.productOnly
    && HasLog("(계약번호 기억 없음 · 제품 저장 전 · 증상 저장 전 -> 제품 검색부터)"), ClickOrder())
PopupManager.Close()
; GF10 제품명(소) 줄 못 찾음 + 제품군 기억 -> 멈춤 (누름 없음)
SetupSf(RS({ prodRow: "", prodN: 0 }), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("GF10 제품 저장 여부 못 읽음 -> 누르기 전 멈춤", Clicks.Length == 0 && LastStop().reason == "제품 저장 여부 못 읽음 (제품명(소) 줄 없음)" && LastStop().todo == "제품·증상은 직접 (저장됐는지 화면 확인)", LastStop().reason)
; GF11 Shift+F2로 넣은 '번호 번호' 기억 -> 첫 번호로 판정 · 기억값(여러 번호·여러 제품군) 그대로
SetupSf(RsEdit({ noEditVal: "25000001" }), "25000001 25000002", "정수기")
CurrentProductGroups := "정수기, 비데"
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: true, contractEdit: Rc({ tag: "contract" }), tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "정수기"
FakeScan.treeFn := (c) => (c == 2) ? [Row("M", 1)] : [Row("S", 1)]
ProcessStep3_Salesforce()
Ck("GF11 '번호 번호' 기억 -> 첫 번호가 칸과 같음 · 기억값 그대로", LastRun() == "완료(증상 선택 팝업으로)" && Clicks.Length == 0 && CurrentContractNo == "25000001 25000002" && CurrentProductGroups == "정수기, 비데"
    && HasLog("계약번호 됨"), LastRun())
PopupManager.Close()
; GF12 계약번호 칸을 못 읽음 -> 넣기 직전 커서 칸 값이 다른 번호면 멈춤 (두 번째 안전망)
SetupSf(RS({ noRow: "" }), "23456789", "정수기")
FocusOverride := { n: "구독계약번호", ct: 50004, v: "34567890" }
ProcessStep3_Salesforce()
Ck("GF12 넣기 직전 칸에 다른 번호 -> 키 없이 멈춤", ClickOrder() == "pencil combo Y contract" && Typed.Length == 0 && LastStop().reason == "구독계약번호 칸에 다른 번호 있음" && LastStop().focus
    && !HasLog("이미 같은 번호"), ClickOrder() " / " LastStop().reason)
; GF12b 넣기 직전 칸이 같은 번호 -> 넣지 않고 진행 (계약번호만 기억 - 커서 흉내가 모든 칸에 붙어 제품 Search 칸까지 가지 않게)
SetupSf(RS({ noRow: "" }), "23456789", "")
FocusOverride := { n: "구독계약번호", ct: 50004, v: "23456789" }
ProcessStep3_Salesforce()
Ck("GF12b 넣기 직전 칸이 같은 번호 -> 넣지 않고 진행 (키 없음)", ClickOrder() == "pencil combo Y contract" && Typed.Length == 0 && !InStr(SentList(), "^a") && LastRun() == "완료(구독여부·계약번호까지)"
    && HasLog("F2   구독계약번호 칸에 이미 같은 번호 -> 넣지 않음"), ClickOrder() " / " LastRun())
; GF13 (대조) 앞 창이 상담 창이 아님 -> 지금 복사 길 (0.20.0 B1: 상담 화면 읽기는 함 - 된 것 없으면 지금 그대로)
SetupSf(RS(), "23456789", "정수기")
FrontA := 5, CopyQ := ["23456789", "정수기"]
ProcessStep3_Salesforce()
Ck("GF13 (대조) 앞 창이 다른 창 -> 칸 복사 길 그대로 · 상담 화면 로그 머리 다름", CopyN >= 2 && ClickOrder() == "pencil combo Y contract util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && !HasLog("세일즈포스 화면 F2")
    && HasLog("F2   상담 화면 - 된 것 건너뜀 (구독여부 넣음 · 계약번호 넣음 · 제품 저장 전 · 증상 저장 전 -> 구독여부부터)"), "복사 " CopyN " / " ClickOrder())
PopupManager.Close()
; GF14 (대조) 상담 창이 앞이어도 Shift+F2는 지금처럼 시작 전 거절
SetupSf(RS(), "23456789", "정수기")
ProcessStep3_Salesforce("multi")
Ck("GF14 (대조) Shift+F2 -> CSMS 화면 아님 거절 그대로", Runs.Length == 0 && FakeScan.resumeN == 0 && HasLog("CSMS 화면(탭·창)이 앞이 아님 -> 시작 전 거절"))
; GF15 (대조) 상담 창이지만 CSMS 탭이 앞 -> CSMS 길 (세일즈포스 화면 F2 아님)
SetupCsms(MkPk(Two, "c1", "2"))
FrontA := 1, FakeScan.resumeRes := RS()
ProcessStep3_Salesforce()
Ck("GF15 (대조) CSMS 탭이 앞 -> CSMS 계약 목록 읽기 길 (세일즈포스 화면 F2 아님)", FakeScan.csmsN == 1 && !HasLog("세일즈포스 화면 F2") && HasLog("F2   상담 화면 - 된 것 건너뜀 ("), "CSMS 읽기 " FakeScan.csmsN)
PopupManager.Close()

; --- 0.20.0 2차 (점검 고침·사용자 고른 개선 2026-11-18) ---
; 줄로 본 저장 여부 (F2RowSaved)
m := false
Ck("GR1 칸 이름만 -> 저장 전 0 · 안내 글 아님", F2RowSaved("제품명(소)", 1, "제품명(소)", &m) == 0 && !m)
Ck("GR2 안내 글만 -> 0 · 안내 글", F2RowSaved("접수증상(소)" MemoTxt, 1, "접수증상(소)", &m) == 0 && m)
Ck("GR3 값 -> 1 / 값 + 안내 글 -> 1 · 안내 글", F2RowSaved("접수증상(소)누수", 1, "접수증상(소)", &m) == 1 && !m && F2RowSaved("접수증상(소)누수 " MemoTxt, 1, "접수증상(소)", &m) == 1 && m)
Ck("GR4 후보 0·2개·다른 칸 이름 -> 못 읽음 -1", F2RowSaved("", 0, "제품명(소)") == -1 && F2RowSaved("제품명(소)", 2, "제품명(소)") == -1 && F2RowSaved("제품명(중)정수기", 1, "제품명(소)") == -1)
; 판정 - 증상 줄·CSMS 길
p := F2ResumePlan(RS({ prodRow: SavedRows.prodRow }), "23456789", "정수기", On3)
Ck("GP13 제품 저장 끝·증상 저장 전 -> 제품 건너뛰고 증상부터", p.way == "go" && !p.doProd && p.doSymp && p.saved == 1 && p.sympSaved == 0 && InStr(p.desc, "제품 저장 끝 · 증상 저장 전"), p.desc)
p := F2ResumePlan(RS({ sympRow: SavedRows.sympRow }), "23456789", "정수기", On3)
Ck("GP14 (0.22.0) 제품 저장 전·증상 저장 끝 -> 멈추지 않고 제품부터 · 증상 다시", p.way == "go" && p.doProd && p.doSymp && InStr(p.desc, "증상 저장 끝 - 다시 고름"), p.way " / " p.why)
p := F2ResumePlan(RS({ sympRow: SavedRows.sympRow }), "23456789", "정수기", On3, true)
Ck("GP14b (0.22.0) CSMS 길도 제품 전·증상 끝 -> 제품부터", p.way == "go" && p.doProd && p.doSymp, p.way)
p := F2ResumePlan(RS({ prodRow: SavedRows.prodRow, sympRow: "", sympN: 0 }), "23456789", "정수기", On3)
Ck("GP15 (0.22.0) 세일즈포스 화면 F2: 제품 끝·증상 줄 없음 -> 멈추지 않고 증상 다시", p.way == "go" && !p.doProd && p.doSymp && InStr(p.desc, "증상 저장 여부 못 읽음 - 다시 고름"), p.way " / " p.why)
p := F2ResumePlan(RS({ sympRow: "", sympN: 0 }), "23456789", "정수기", On3)
Ck("GP16 제품 전·증상 줄 없음 -> 제품부터 (2부 [저장] 직전 다시 봄)", p.way == "go" && p.doProd && p.doSymp && p.sympSaved == -1, p.way)
p := F2ResumePlan(RS({ noRow: "구독계약번호34567890구독계약번호 편집", subRow: "구독여부Y구독여부 편집" }), "25000001", "정수기", On3, true)
Ck("GP17 CSMS 길: 칸에 다른 번호 -> 멈추지 않고 덮어씀 · 'Y' 됨은 건너뜀", p.way == "go" && !p.doY && p.doNo && InStr(p.desc, "계약번호 칸 다른 번호 - 덮어씀"), p.desc)
p := F2ResumePlan({ ok: false }, "25000001", "정수기", On3, true)
Ck("GP18 CSMS 길: 화면 읽기 실패 -> 지금처럼 모두 (멈춤 없음)", p.way == "go" && p.doY && p.doNo && p.doProd && p.doSymp, p.way)
p := F2ResumePlan(RS({ prodRow: SavedRows.prodRow, sympRow: "", sympN: 0 }), "25000001", "정수기", On3, true)
Ck("GP18b CSMS 길: 제품 끝·증상 못 읽음 -> 지금처럼 제품부터", p.way == "go" && p.doProd && p.doSymp, p.way)
p := F2ResumePlan(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호25000001구독계약번호 편집" }, SavedRows)), "25000001", "정수기", On3, true)
Ck("GP19 (0.22.0) CSMS 길: 모두 됨 -> 증상만 다시", p.way == "go" && !p.doY && !p.doNo && !p.doProd && p.doSymp, p.way)
p := F2ResumePlan(RS(), "23456789", "정수기", { y: true, num: true, prod: true, symp: false })
Ck("GP20 증상 구간 꺼짐 -> 제품까지 · 증상 안 함", p.doProd && !p.doSymp && InStr(p.desc, "증상 구간 꺼짐"), p.desc)
p := F2ResumePlan(RsEdit({ prodRow: SavedRows.prodRow MemoTxt }), "23456789", "정수기", On3)
Ck("GP21 편집 중·저장된 값 + 안내 글 -> '안내 글만' 아님 (서랍 지름길 근거 아님)", !p.prodMemo && p.saved == 1, p.prodMemo)
; [저장] 직전 확인·저장 반영 (F2PreSaveCheck·F2SaveRowsDone)
pc := F2PreSaveCheck(RsEdit())
Ck("GS1 [저장] 직전 편집 중·안내 글만 -> 안내 글 있음", pc.memo && !pc.HasOwnProp("stop"))   ; (0.22.0: stop을 뺌)
pc := F2PreSaveCheck(RS({ sympRow: SavedRows.sympRow }))
Ck("GS2 [저장] 직전 증상 값 보임 -> 안내 글 없음", !pc.memo)
pc := F2PreSaveCheck({ ok: false })
Ck("GS3 [저장] 직전 못 읽음 -> 안내 글 없음", !pc.memo)
Ck("GS4 저장 반영: 전 안내 글 + 뒤 값만 -> 참 / 뒤에도 안내 글·전 안내 글 없음 -> 거짓", F2SaveRowsDone(true, RS(SavedRows)) && F2SaveRowsDone(true, RS({ sympRow: SavedRows.sympRow }))
    && !F2SaveRowsDone(true, RsEdit()) && !F2SaveRowsDone(true, RsEdit({ prodRow: SavedRows.prodRow MemoTxt })) && !F2SaveRowsDone(false, RS(SavedRows)) && !F2SaveRowsDone(true, { ok: false }))

; --- 흐름 ---
; GF16 (A1) 읽기 모드(편집 칸 닫힘)면 서랍이 고른 그대로여도 증상 팝업부터 하지 않음 -> 제품 검색부터 (서랍 읽기 없음)
SetupSf(RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "정수기"
ProcessStep3_Salesforce()
Ck("GF16 (A1) 편집 중 근거 없음 -> 서랍 그대로여도 제품 검색부터 (서랍 고른 것 안 봄)", ClickOrder() == "search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && !HasLog("서랍 고른")
    && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 전 · 증상 저장 전 -> 제품 검색부터)"), ClickOrder())
PopupManager.Close()
; GF17 (A2) 세일즈포스 화면 F2가 할 일 없음·멈춤으로 끝나면 추천 창 기다리기를 끄지 않음 / 진행이면 끔
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
StartRecommendWatcher()
OptCurrent := Map("구간_F2_증상", false)   ; (0.22.0: 증상을 늘 다시 고르므로 할 일 없음 길은 증상 구간을 꺼야 닿음)
ProcessStep3_Salesforce()
OptCurrent := Map()
w1 := RecommendWatchActive
SetupSf(RS({ noRow: "구독계약번호34567890구독계약번호 편집" }), "23456789", "정수기")
StartRecommendWatcher()
ProcessStep3_Salesforce()
w2 := RecommendWatchActive
SetupSf(RS(), "23456789", "정수기")
StartRecommendWatcher()
ProcessStep3_Salesforce()
w3 := RecommendWatchActive
StopRecommendWatcher(), PopupManager.Close()
Ck("GF17 (A2) 할 일 없음·멈춤 -> 기다리기 그대로 / 진행 -> 끔", w1 && w2 && !w3, w1 " / " w2 " / " w3)
; GF18 (A3) 제품·증상 할 일 없으면 하단 '검색 도구' 단추가 없어도 멈추지 않음
SetupSf(RS(SavedRows), "23456789", "정수기")
noUtil := { isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: 0, aiOutside: 0 }
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: noUtil, pencilHidden: false }
FakeScan.drawerFn := () => noUtil
OptCurrent := Map("구간_F2_증상", false)   ; (0.22.0: 증상을 늘 다시 고르므로 할 일 없음 길은 증상 구간을 꺼야 닿음)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF18 (A3) 서랍 단추 없음 + 제품·증상 할 일 없음 -> 'Y'·계약번호만 넣고 '레코드 [저장]은 직접' (단추 멈춤 없음)", ClickOrder() == "pencil combo Y contract" && LastRun() == "완료(레코드 [저장]은 직접)" && Stops.Length == 0, ClickOrder() " / " LastRun())
SetupSf(RS(SavedRows), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: noUtil, pencilHidden: false }
FakeScan.drawerFn := () => noUtil
ProcessStep3_Salesforce()
Ck("GF18b (0.22.0) 서랍 단추 없음 + 증상 다시 고름 -> 아무것도 넣기 전에 '검색 도구' 단추 못 찾음 멈춤", Clicks.Length == 0 && Typed.Length == 0 && InStr(LastStop().reason, "'검색 도구' 단추 못 찾음"), ClickOrder() " / " LastStop().reason)
SetupSf(RS(), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: noUtil, pencilHidden: false }
FakeScan.drawerFn := () => noUtil
ProcessStep3_Salesforce()
Ck("GF18b (대조) 제품 할 일 있음 + 단추 없음 -> 입력 전 멈춤 (지금 그대로)", Clicks.Length == 0 && LastStop().reason == "하단 '검색 도구' 단추 못 찾음 (입력 전)", LastStop().reason)
; GF19 (A4) 제품 구간 꺼짐이어도 넣었고 제품 저장 끝이면 '레코드 [저장]은 직접' / 넣은 것 없으면 '완료(구간 꺼짐)'
SetupSf(RS(SavedRows), "23456789", "정수기")
OptCurrent := Map("구간_F2_제품", false)
ProcessStep3_Salesforce()
r1 := LastRun()
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
OptCurrent := Map("구간_F2_제품", false)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF19 (A4) 제품 구간 꺼짐: 넣음+저장 끝 -> 레코드 [저장]은 직접 / 넣은 것 없음 -> 구간 꺼짐", r1 == "완료(레코드 [저장]은 직접)" && LastRun() == "완료(구간 꺼짐)", r1 " / " LastRun())
; GF20 (A5) 계약번호 칸을 못 읽어 편집 칸만 열고 같은 번호라 안 넣음 -> '할 일 없음 - 편집 칸 열림'
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "" }, SavedRows)), "23456789", "정수기")
FocusOverride := { n: "구독계약번호", ct: 50004, v: "23456789" }
OptCurrent := Map("구간_F2_증상", false)   ; (0.22.0: 증상을 늘 다시 고르므로 할 일 없음 길은 증상 구간을 꺼야 닿음)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF20 (A5) 넣은 것 없이 편집 칸만 엶 -> '완료(할 일 없음 - 편집 칸 열림)' · 안내", ClickOrder() == "pencil contract" && Typed.Length == 0 && LastRun() == "완료(할 일 없음 - 편집 칸 열림)"
    && HasTip("ℹ️ [F2] 할 일 없음 - 편집 칸 취소는 직접") && HasLog("F2   넣은 것 없음 - 편집 칸만 열림 (할 일: 편집 칸 취소는 직접)"), ClickOrder() " / " LastRun())
; GF21 (B2 + 2차 점검 1) 제품 저장 끝·증상 저장 전: 서랍이 기억 제품 그대로일 때만 증상 팝업부터 / 서랍 닫힘·다름 -> 제품 검색부터 (멈추지 않음)
SetupSf(RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집", prodRow: SavedRows.prodRow }), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("GF21 (B2) 제품 끝·증상 전 + 서랍 닫힘 -> 제품 검색부터 (기억 제품 다시 고름)", ClickOrder() == "util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)" && !Step3Context.HasOwnProp("sympRecheck")
    && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 끝 · 증상 저장 전 · 서랍 닫힘 -> 제품 검색부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
SetupSf(RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집", prodRow: SavedRows.prodRow }), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "정수기"
FakeScan.treeFn := (c) => (c == 2) ? [Row("M", 1)] : [Row("S", 1)]
ProcessStep3_Salesforce()
Ck("GF21b (B2) 제품 끝·증상 전 + 서랍 기억 제품 그대로 -> 누름 없이 증상 팝업 (읽은 선택 행 이름)", Clicks.Length == 0 && LastRun() == "완료(증상 선택 팝업으로)" && Step3Context.midName == "M" && Step3Context.subName == "S"
    && IsObject(Step3Context.prodInfo) && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 끝 · 증상 저장 전 · 서랍 고른 그대로 -> 증상 팝업부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
SetupSf(RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집", prodRow: SavedRows.prodRow }), "23456789", "정수기")
FakeScan.entry := { pencil: { ref: {}, alreadyEditing: false, contractEdit: 0, tag: "pencil" }, drawer: EntryDrawer(), pencilHidden: false }
FakeScan.drawerFn := () => open1, FakeScan.searchVal := "냉장고"
ProcessStep3_Salesforce()
Ck("GF21c (B2) 제품 끝·증상 전 + 서랍에 다른 제품군 -> 제품 검색부터", ClickOrder() == "search mid sub" && LastRun() == "완료(증상 선택 팝업으로)"
    && HasLog("(구독여부 됨 · 계약번호 됨 · 제품 저장 끝 · 증상 저장 전 · 서랍 고른 것 다름 -> 제품 검색부터)"), ClickOrder())
PopupManager.Close()
; GF22 (B1) CSMS 길: 'Y'·같은 번호 됨 -> 연필·콤보·계약번호 칸 안 누름 · 제품부터
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호25000001구독계약번호 편집" })
ProcessStep3_Salesforce()
Ck("GF22 (B1) CSMS F2: 'Y'·같은 번호 -> 제품부터 · 로그", ClickOrder() == "util prod search mid sub" && Typed.Length == 1 && LastRun() == "완료(증상 선택 팝업으로)"
    && HasLog("F2   상담 화면 - 된 것 건너뜀 (구독여부 됨 · 계약번호 됨 · 제품 저장 전 · 증상 저장 전 -> 제품 검색부터)"), ClickOrder())
PopupManager.Close()
; GF23 (B1) CSMS 길: 'Y' 됨·칸에 다른 번호 -> 연필·계약번호 칸만, 덮어씀 (멈추지 않음)
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호34567890구독계약번호 편집" })
FocusOverride := { n: "구독계약번호", ct: 50004, v: "34567890" }
ProcessStep3_Salesforce()
Ck("GF23 (B1) CSMS F2: 다른 번호 -> 덮어씀 (넣기 직전 다른 번호여도 멈추지 않음)", InStr(ClickOrder(), "pencil contract") == 1 && !CountTag("combo") && Typed.Length && Typed[1] == "25000001" && !InStr(LastStop().reason, "다른 번호")
    , ClickOrder() " / " LastStop().reason)
; GF24 (B2) CSMS 길: 모두 됨 -> 할 일 없음 / 제품 끝·증상 전 -> 증상 팝업부터 / 제품 전·증상 끝 -> 멈춤
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호25000001구독계약번호 편집" }, SavedRows))
ProcessStep3_Salesforce()
r1 := LastRun(), c1 := ClickOrder()
PopupManager.Close()
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호25000001구독계약번호 편집", prodRow: SavedRows.prodRow })
ProcessStep3_Salesforce()
r2 := LastRun(), c2 := ClickOrder()
PopupManager.Close()
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS({ sympRow: SavedRows.sympRow })
ProcessStep3_Salesforce()
;  - 기대값 바뀜 (0.22.0 증상 팝업 먼저): 모두 됨(c1)은 예전 'util prod search mid sub' -> 누름 없이 증상 팝업 먼저 (CSMS 길도 같음 - 다른 번호 덮어쓰기가 아닐 때)
Ck("GF24 (B2·0.22.0) CSMS F2: 모두 됨 -> 서랍 없이 증상 팝업 먼저 · 제품 끝·증상 전(서랍 닫힘) -> 제품 검색부터 · 제품 전·증상 끝 -> 멈추지 않고 제품부터", r1 == "완료(증상 선택 팝업으로)" && c1 == "" && r2 == "완료(증상 선택 팝업으로)" && c2 == "util prod search mid sub"
    && LastRun() == "완료(증상 선택 팝업으로)" && Stops.Length == 0, r1 " / " r2 " / " LastRun())
PopupManager.Close()
; GF25 (B3·0.22.0) 2부: [저장] 직전 증상 값이 보여도 멈추지 않고 고른 증상으로 [저장] (예전 0.20.0: 1부가 못 읽었으면 멈춤 - '증상 늘 다시 고름'으로 뺌)
Setup2([[Row("S", 1)], [], [], []])
FakeScan.resumeRes := RS({ sympRow: SavedRows.sympRow })
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF25 (0.22.0) 증상 이미 저장 -> 멈추지 않고 [저장] · 1부 결과에 sympRecheck 없음", CountTag("save") == 1 && LastRun() == "완료" && !HasLog("증상이 이미 저장돼 있음"), LastRun())
; GF26 (B3) 저장 확인: 목록이 안 비워져도 [저장] 전 안내 글 -> 뒤 값만 이면 저장 확인
Setup2([[Row("S", 1)]])
FakeScan.resumeFn := () => CountTag("save") ? RS(SavedRows) : RsEdit()
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF26 (B3) 목록 그대로 + 칸 안내 글 없어짐 -> 저장 확인 · 완료 · 로그", LastRun() == "완료" && Stops.Length == 0 && HasLog("F2   [저장] 뒤 상담 화면 칸 저장 확인 (안내 글 없어짐 - ") && !HasLog("비워짐 확인"), LastRun() (Stops.Length ? " / " LastStop().reason : ""))
Setup2([[Row("S", 1)]])
FakeScan.resumeFn := () => RS(SavedRows)
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF26b (대조) [저장] 전 안내 글 없음 -> 지금 신호만 (목록 그대로면 멈춤 그대로)", InStr(LastStop().reason, "[저장] 뒤 저장 반영 확인 안 됨") == 1, LastStop().reason)
Setup2([[Row("S", 1)]])
FakeScan.resumeFn := () => RsEdit()
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF26c (대조) 뒤에도 안내 글 그대로 -> 확인 안 됨 멈춤", InStr(LastStop().reason, "[저장] 뒤 저장 반영 확인 안 됨") == 1, LastStop().reason)

; --- 3차 (2차 점검 2026-11-18) ---
; GP22 CSMS 길: 다른 번호를 덮어쓰면 칸의 제품·증상(앞 계약 것)을 건너뛰지 않음 · 제품 전·증상 끝이어도 멈추지 않음
p := F2ResumePlan(RS(Mg({ noRow: "구독계약번호34567890구독계약번호 편집" }, SavedRows)), "25000001", "정수기", On3, true)
p2 := F2ResumePlan(RS({ noRow: "구독계약번호34567890구독계약번호 편집", sympRow: SavedRows.sympRow }), "25000001", "정수기", On3, true)
p3 := F2ResumePlan(RS(Mg({ noRow: "구독계약번호25000001구독계약번호 편집" }, SavedRows)), "25000001", "정수기", On3, true)
Ck("GP22 CSMS 다른 번호 덮어씀 -> 제품·증상 다시 · 멈춤 없음 / 같은 번호면 건너뜀", p.way == "go" && p.doNo && p.doProd && p.doSymp && InStr(p.desc, " · 다른 계약 - 제품·증상 다시")
    && p2.way == "go" && p2.doProd && p3.way == "go" && !p3.doProd && p3.doSymp, p.desc " / " p2.way)   ; (0.22.0: 같은 번호·모두 저장이어도 증상은 다시)
; GF27 CSMS 길 흐름: 다른 번호 + 칸 저장 끝 -> 'Y'·덮어쓰기 뒤 제품부터 다시
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호34567890구독계약번호 편집" }, SavedRows))
ProcessStep3_Salesforce()
Ck("GF27 CSMS F2 다른 계약 덮어씀 -> 계약번호 넣고 제품·증상 다시", ClickOrder() == "pencil contract util prod search mid sub" && Typed.Length == 2 && Typed[1] == "25000001" && LastRun() == "완료(증상 선택 팝업으로)"
    && HasLog("다른 계약 - 제품·증상 다시 -> 계약번호부터)"), ClickOrder() " / " LastRun())
PopupManager.Close()
; GF28 2부: [저장] 직전 칸 읽기 동안 추천 창이 뜸 -> 그 뒤 추천 창 확인이 잡아 [저장]을 누르지 않음
Setup2([[Row("S", 1)], [], [], []])
FakeScan.modalFn := () => (FakeScan.resumeN >= 1 && !CountTag("save")) ? 1 : 0
ProcessStep3_Part2_Symptom(Symp)
Ck("GF28 [저장] 직전 칸 읽기 뒤 추천 창 확인 -> [저장] 안 누름 (추천 창 멈춤)", CountTag("save") == 0 && FakeScan.resumeN == 1 && InStr(LastStop().reason, "추천 창") && InStr(LastStop().reason, "[저장] 클릭"), LastStop().reason)
StopRecommendWatcher()
; GF29 저장 확인: 목록이 비워진 회차에는 칸을 읽지 않음 (연속 2번 간격 그대로) · 칸 읽기 횟수·ms 로그
Setup2([[Row("S", 1)], [], [], []])
FakeScan.resumeFn := () => RsEdit()
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF29 목록 비워짐 확인 · 칸 읽기는 안 비워진 1회차만 (직전 1 + 확인 중 1) · 로그 끝 '칸 읽기 1번'", LastRun() == "완료" && FakeScan.resumeN == 2
    && RegExMatch(LogsText(), "F2   \[저장\] 뒤 서랍 목록 비워짐 확인 \(\d+ms · 칸 읽기 1번 \d+ms\)"), FakeScan.resumeN " / " LastRun())
Setup2([[Row("S", 1)]])
FakeScan.resumeFn := () => RsEdit()
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF29b 저장 확인 못 함 -> 칸 읽기 줄 + 멈춤 문구 그대로", InStr(LastStop().reason, "[저장] 뒤 저장 반영 확인 안 됨") == 1 && RegExMatch(LogsText(), "F2   \[저장\] 뒤 칸 읽기 \d+번 \d+ms \(저장 확인 못 함\)"), LastStop().reason)

; --- 4차 (전체 점검 0.20.1) ---
p := F2ResumePlan(RS({ prodRow: "", prodN: 0, sympRow: SavedRows.sympRow }), "25000001", "정수기", On3, true)
Ck("GP23 (0.22.0) CSMS 길: 제품 못 읽음·증상 저장 끝 -> 멈추지 않고 제품부터 (증상 다시)", p.way == "go" && p.doProd && p.doSymp, p.way " / " p.why)
p := F2ResumePlan(RS({ noRow: "구독계약번호34567890구독계약번호 편집", prodRow: "", prodN: 0, sympRow: SavedRows.sympRow }), "25000001", "정수기", On3, true)
Ck("GP23b CSMS 길 다른 번호 덮어씀이면 멈추지 않음 · redo 참", p.way == "go" && p.redo && p.doProd, p.way)
p := F2ResumePlan(RS({ prodRow: "", prodN: 3 }), "23456789", "정수기", On3)
p2 := F2ResumePlan(RS({ prodRow: SavedRows.prodRow, sympRow: "", sympN: 3 }), "23456789", "정수기", On3)
Ck("GP24 줄 못 정한 까닭 나눔: 화면 밖만(3) -> '화면 밖' / (0.22.0) 증상 줄 화면 밖은 멈추지 않음", p.why == "제품 저장 여부 못 읽음 (제품명(소) 줄 화면 밖)" && p2.way == "go" && p2.doSymp, p.why " / " p2.way)
; GF30 CSMS 길: 1-2단계가 칸을 못 읽었는데 넣기 직전 다른 번호 -> 덮어쓰고 제품·증상 다시 (칸 저장 끝이어도)
SetupCsms(MkPk(Two, "c1", "2"))
FakeScan.resumeRes := RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "" }, SavedRows))
FocusOverride := { n: "구독계약번호", ct: 50004, v: "34567890", only: "구독계약번호" }
ProcessStep3_Salesforce()
Ck("GF30 넣기 직전 덮어쓰기 -> 제품 검색부터 · 1부 결과 redo", ClickOrder() == "pencil contract util prod search mid sub" && Typed.Length == 2 && Typed[1] == "25000001" && LastRun() == "완료(증상 선택 팝업으로)"
    && !Step3Context.HasOwnProp("sympRecheck") && HasLog("F2   구독계약번호 칸에 다른 번호 - 덮어씀 (제품·증상 다시)"), ClickOrder() " / " LastRun())   ; (0.22.0: sympRecheck를 뺌)
PopupManager.Close()
; GF31 (0.22.0) 2부: 제품·증상 줄이 모두 저장 끝이어도 [저장] (예전: 다시 함이 아니면 멈춤)
Setup2([[Row("S", 1)], [], [], []])
FakeScan.resumeRes := RS(SavedRows)
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF31 (0.22.0) 2부 제품·증상 저장 끝 -> [저장] · 완료", LastRun() == "완료" && CountTag("save") == 1, LastRun())
; GF32 할 일 없음인데 편집 칸이 열려 있음 -> '레코드 [저장]·취소는 직접'
SetupSf(RsEdit({ prodRow: SavedRows.prodRow MemoTxt, sympRow: SavedRows.sympRow MemoTxt }), "23456789", "정수기")
OptCurrent := Map("구간_F2_증상", false)   ; (0.22.0: 증상을 늘 다시 고르므로 할 일 없음 길은 증상 구간을 꺼야 닿음)
ProcessStep3_Salesforce()
OptCurrent := Map()
Ck("GF32 할 일 없음 + 편집 칸 열림 -> '완료(할 일 없음 - 편집 칸 열림)' · 안내", Clicks.Length == 0 && LastRun() == "완료(할 일 없음 - 편집 칸 열림)"
    && HasTip("ℹ️ [F2] 할 일 없음 - [저장]·취소는 직접") && HasLog("F2   할 일 없음 - 편집 칸이 열려 있음 (할 일: 레코드 [저장]·취소는 직접)"), LastRun())
; GF33 계약번호만 기억 -> '구독여부·계약번호까지 · [저장]은 직접'
SetupSf(RS(), "23456789", "")
ProcessStep3_Salesforce()
Ck("GF33 계약번호까지 끝 안내에 [저장]은 직접", LastRun() == "완료(구독여부·계약번호까지)" && HasTip("✅ [F2] 완료 - 구독여부·계약번호까지 · [저장]은 직접")
    && HasLog("F2   제품 할 일 없음 - 구독여부·계약번호까지 하고 끝 (할 일: 레코드 [저장]은 직접)"), LastRun())
; GF34 Shift+F2로 이 길에 닿으면 툴팁 머리 [Shift+F2]
SetupCsms(MkPk(Three, "c1", "3"))
FakeScan.resumeRes := RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호25000001구독계약번호 편집" }, SavedRows))
OptCurrent := Map("구간_F2_증상", false)   ; (0.22.0: 증상을 늘 다시 고르므로 할 일 없음 길은 증상 구간을 꺼야 닿음)
ProcessStep3_Salesforce("multi")
OptCurrent := Map()
Ck("GF34 Shift+F2 할 일 없음 -> 툴팁 [Shift+F2]", LastRun() == "완료(할 일 없음)" && HasTip("ℹ️ [Shift+F2] 할 일 없음"), LastRun())
; GF35 저장 확인 칸 읽기가 결정 읽기 기억을 바꾸지 않음 (멈추면 목록 읽기가 남음)
Setup2([[Row("S", 1)]])
FakeScan.resumeFn := () => RsEdit(), FakeScan.resumeKeep := true
tf := FakeScan.treeFn
FakeScan.treeFn := (c) => (FakeScan.kept := "목록 읽기", tf.Call(c))
ProcessStep3_Part2_Symptom(Symp)
StopRecommendWatcher()
Ck("GF35 저장 확인 칸 읽기 뒤 결정 읽기 기억 = 목록 읽기", InStr(LastStop().reason, "[저장] 뒤 저장 반영 확인 안 됨") == 1 && FakeScan.kept == "목록 읽기" && FakeScan.resumeN >= 2, FakeScan.kept)

; --- 0.20.1 정리 (동작 그대로 - 판정 함수 나눔) ---
Ck("GN1 F2NoState 빈 칸·같은 번호·다른 번호", F2NoState("", "23456789") == "empty" && F2NoState("23456789", "23456789") == "same" && F2NoState("34567890", "23456789") == "other")
; GN2 3단계 넣기 직전 덮어쓰기 -> F2ResumePlan(…, "other")로 다시 판정 = 예전 고쳐 쓰기 (제품 구간·제품군 있으면 doProd 참 · doSymp = 증상 구간 · redo 참 / 없으면 할 일 그대로)
gnBad := "", gnN := 0
for gnRs in [RS({ noRow: "" }), RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "" }, SavedRows)), RS({ ok: false }), RS({ noRow: "", sympRow: SavedRows.sympRow })]
    for gnPg in ["정수기", ""]
        for gnOn in [On3, { y: true, num: true, prod: true, symp: false }, { y: true, num: true, prod: false, symp: true }] {
            b := F2ResumePlan(gnRs, "25000001", gnPg, gnOn, true)
            if (b.way != "go" || !b.doNo || b.redo)   ; (예전 고쳐 쓰기가 닿는 판정만 - 3단계 넣기 · 다시 함 아님)
                continue
            gnN++
            o := { doProd: b.doProd, doSymp: b.doSymp }
            if (gnOn.prod && gnPg != "")
                o.doProd := true, o.doSymp := (!gnOn.HasOwnProp("symp") || gnOn.symp)
            n := F2ResumePlan(gnRs, "25000001", gnPg, gnOn, true, "other")
            if (n.way != "go" || n.doProd != o.doProd || n.doSymp != o.doSymp || ((gnOn.prod && gnPg != "") && !n.redo) || n.saved != b.saved || n.sympSaved != b.sympSaved || n.editing != b.editing)
                gnBad .= gnN " "
        }
Ck("GN2 넣기 직전 덮어쓰기 다시 판정 = 예전 고쳐 쓰기 (" gnN "가지)", gnBad == "" && gnN >= 12, gnBad)

; =====================================================================
; H. 0.22.0 증상 팝업 먼저 (사용자 2026-11-23 '증상이 입력되어 있을 때 증상 팝업을 물어봐 - 같으면 AI 추천만, 다르면 제품·증상·AI 추천')
; =====================================================================
Out("== H. 0.22.0 증상 팝업 먼저 ==")
; --- 같음 판정 (F2SympSame) - 저장된 값 안에 검색어 (짐작: 실제 접수증상(소) 글과 검색어 관계는 실측 없음) ---
Ck("HS1 같은 글·값 안에 포함 -> 같음", F2SympSame("누수", "누수") && F2SympSame("정수기 누수 점검", "누수") && F2SympSame(" 계약 관련 문의 ", " 계약 관련 "))
Ck("HS2 대소문자 가리지 않음", F2SympSame("AS 접수", "as"))
Ck("HS3 검색어 빈 값·빈칸 -> 다름", !F2SympSame("누수", "") && !F2SympSame("누수", "  "))
Ck("HS4 저장된 값 없음 -> 다름", !F2SympSame("", "누수") && !F2SympSame(" `n", "누수"))
Ck("HS5 들어 있지 않음 -> 다름", !F2SympSame("누수", "냉각 불량") && !F2SympSame("누", "누수"))
m := false, v := "x"
r1 := F2RowSaved("접수증상(소)누수 " MemoTxt, 1, "접수증상(소)", &m, &v)
v1 := v
r2 := F2RowSaved("", 0, "접수증상(소)", &m, &v)
Ck("HS6 F2RowSaved val: 칸 이름·안내 글 뗀 값 / 못 읽음이면 빈 값", r1 == 1 && v1 == "누수" && r2 == -1 && v == "", v1 " / " v)
; --- 판정 (F2ResumePlan sympFirst) ---
AllSaved := RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows))
p := F2ResumePlan(AllSaved, "23456789", "정수기", On3)
Ck("HP1 제품·증상 모두 저장 끝 -> 증상 팝업 먼저 · 저장된 값 · desc에 값 없음", p.sympFirst && p.sympVal == "누수" && p.doSymp && !p.doProd && !InStr(p.desc, "누수"), p.desc)
p := F2ResumePlan(RS(SavedRows), "23456789", "정수기", On3)
Ck("HP2 'Y'·계약번호 할 일 있어도 모두 저장 끝이면 증상 팝업 먼저", p.sympFirst && p.doY && p.doNo, p.desc)
p1 := F2ResumePlan(RS({ prodRow: SavedRows.prodRow }), "23456789", "정수기", On3)
p2 := F2ResumePlan(RS({ sympRow: SavedRows.sympRow }), "23456789", "정수기", On3)
p3 := F2ResumePlan(RS({ prodRow: SavedRows.prodRow, sympRow: "", sympN: 0 }), "23456789", "정수기", On3)
Ck("HP3 제품만 저장·증상만 저장·증상 못 읽음 -> 아님 (지금 흐름)", !p1.sympFirst && !p2.sympFirst && !p3.sympFirst)
p1 := F2ResumePlan(AllSaved, "23456789", "정수기", { y: true, num: true, prod: true, symp: false })
p2 := F2ResumePlan(AllSaved, "23456789", "정수기", { y: true, num: true, prod: false, symp: true })
Ck("HP4 증상 구간·제품 구간 꺼짐 -> 아님", !p1.sympFirst && !p2.sympFirst)
p1 := F2ResumePlan(AllSaved, "25000001", "정수기", On3, true)
p2 := F2ResumePlan(AllSaved, "23456789", "정수기", On3, true, "other")
p3 := F2ResumePlan(AllSaved, "23456789", "정수기", On3, true)
Ck("HP5 CSMS 길: 다른 번호 덮어씀(redo)·넣기 직전 다른 번호 -> 아님 / 같은 번호 -> 증상 팝업 먼저", !p1.sympFirst && p1.redo && !p2.sympFirst && p3.sympFirst)
; --- 흐름: 1부 (서랍 없이 팝업 먼저) -> 2부 ---
AiDrawer(d) => Mg(d, { aiBtn: Rc({ tag: "ai" }) })   ; 상담 화면 'AI 추천' 단추가 영역 안에 보임
SameRows := Mg(SavedRows, { sympRow: "접수증상(소)계약 관련 문의" })   ; 고를 증상(Symp - 검색어 '계약 관련')이 저장된 값 안에 있음
; HF1 같은 증상 -> AI 추천만 (서랍·증상 검색·[저장] 없음)
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SameRows)), "23456789", "정수기")
SymMenuN := 0
ProcessStep3_Salesforce()
c1 := ClickOrder(), r1 := LastRun(), d1 := FakeScan.drawerScans
Ck("HF1a 모두 저장 끝 -> 누름·서랍 읽기 없이 증상 팝업 (한 번) · 로그", c1 == "" && r1 == "완료(증상 선택 팝업으로)" && SymMenuN == 1 && d1 == 0 && Step3Context.sympFirst
    && HasLog("F2   제품·증상 저장 끝 -> 증상 팝업 먼저") && !InStr(LogsText(), "계약 관련"), c1 " / " r1 " / 서랍 읽기 " d1)
PopupManager.Close()
FakeScan.drawerFn := () => AiDrawer(closed1)
ProcessStep3_Part2_Symptom(Symp, 3)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("HF1b 같은 증상 -> 'AI 추천'만 누름 · 서랍·[저장] 0 · 완료 · 추천 감시 켬 · AI 기억 남김 · 툴팁 · 로그 (증상 이름 없음)", ClickOrder() == "ai" && CountTag("save") == 0 && CountTag("util") == 0
    && LastRun() == "완료" && watchOn && AiClickContract == "23456789" && Typed.Length == 0 && FakeScan.resumeN == 1 && SymMenuN == 1
    && HasLog("F2   고른 증상(3번)이 저장된 증상과 같음 -> AI 추천만") && HasLog("F2   AI 추천만 하고 끝 (서랍·증상·[저장] 안 함)")
    && (Tips.Length && Tips[Tips.Length] == "✅ [F2] 완료 - 같은 증상 그대로") && !InStr(LogsText(), "계약 관련") && !Step3Context.HasOwnProp("chromeHwnd")
    , ClickOrder() " / " LastRun() " / 감시 " watchOn " / " (Tips.Length ? Tips[Tips.Length] : ""))
; HF2 같은 증상 + 편집 칸 열림 -> AI 추천만 · 끝 안내 '레코드 [저장]은 직접'
SetupSf(RsEdit({ prodRow: SavedRows.prodRow MemoTxt, sympRow: SameRows.sympRow MemoTxt }), "23456789", "정수기")
ProcessStep3_Salesforce()
c1 := ClickOrder(), rs1 := Step3Context.HasOwnProp("recSave") && Step3Context.recSave
PopupManager.Close()
FakeScan.drawerFn := () => AiDrawer(closed1)
ProcessStep3_Part2_Symptom(Symp, 1)
StopRecommendWatcher()
Ck("HF2 편집 칸 열림 + 같은 증상 -> 1부 누름 없음 · AI 추천만 · '완료(AI 추천만 - 레코드 [저장]은 직접)' · 안내", c1 == "" && rs1 && ClickOrder() == "ai" && CountTag("save") == 0
    && LastRun() == "완료(AI 추천만 - 레코드 [저장]은 직접)" && (Tips.Length && Tips[Tips.Length] == "✅ [F2] 완료 - 같은 증상 그대로 · 레코드 [저장]은 직접")
    && HasLog("F2   AI 추천만 하고 끝 (서랍·증상·[저장] 안 함 · 할 일: 레코드 [저장]은 직접)"), c1 " / " ClickOrder() " / " LastRun())
; HF2b 'Y'·계약번호를 넣은 뒤 같은 증상 -> AI 추천만 · '레코드 [저장]은 직접'
SetupSf(RS(SameRows), "23456789", "정수기")
ProcessStep3_Salesforce()
c1 := ClickOrder()
PopupManager.Close()
FakeScan.drawerFn := () => AiDrawer(closed1)
ProcessStep3_Part2_Symptom(Symp, 1)
StopRecommendWatcher()
Ck("HF2b 'Y'·계약번호 넣음 + 같은 증상 -> 'Y'·계약번호 뒤 AI 추천만 · 레코드 [저장]은 직접", c1 == "pencil combo Y contract" && ClickOrder() == "pencil combo Y contract ai"
    && LastRun() == "완료(AI 추천만 - 레코드 [저장]은 직접)", c1 " / " ClickOrder() " / " LastRun())
; HF3 다른 증상 -> 서랍 열기·제품 검색·(중)(소) 뒤 2부 그대로 (AI 추천·증상검색·행·[저장]·접기) · 팝업 한 번
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
SymMenuN := 0
ProcessStep3_Salesforce()
PopupManager.Close()
FakeScan.drawerFn := () => (CountTag("util") == 1) ? AiDrawer(OpenDrawer(util1)) : AiDrawer(closed1)
FakeScan.treeFn := (c) => (CountTag("save") >= 1) ? [] : (c == 2) ? [Row("M", 1)] : CountTag("symprow") ? [Row("S", 1)] : CountTag("sub") ? [Row("SS", 1)] : [Row("old", 0)]
FakeScan.waitItemQ := [Row("M", 1, "mid"), Row("SS", 0, "sub"), Row("S", 0, "symprow")]
ProcessStep3_Part2_Symptom(Symp, 2)
StopRecommendWatcher()
Ck("HF3 다른 증상 -> util prod search mid sub 뒤 2부 ai symp search symprow save util · 완료 · 팝업 한 번 · 검색어 제품군·증상 · 로그", ClickOrder() == "util prod search mid sub ai symp search symprow save util"
    && LastRun() == "완료" && SymMenuN == 1 && Typed.Length == 2 && Typed[1] == "정수기" && Typed[2] == "계약 관련" && Stops.Length == 0
    && HasLog("F2   고른 증상(2번)이 저장된 증상과 다름 -> 제품·증상 다시") && !HasLog("AI 추천만 하고 끝") && !InStr(LogsText(), "누수")
    , ClickOrder() " / " LastRun() " / 멈춤 " (Stops.Length ? LastStop().reason : "없음"))
; HF3c (0.22.0 점검) 다른 증상 + 제품(중) 선택 판정 불가(-1) -> 제품 단계 뒤 AI 추천·증상·[저장] 전에 멈춤 (팝업이 이미 닫혀 확인 기회가 없음)
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
ProcessStep3_Salesforce()
PopupManager.Close()
FakeScan.drawerFn := () => (CountTag("util") == 1) ? AiDrawer(OpenDrawer(util1)) : AiDrawer(closed1)
FakeScan.treeFn := (c) => (c == 2) ? [Row("M", -1)] : CountTag("sub") ? [Row("SS", 1)] : [Row("old", 0)]
FakeScan.waitItemQ := [Row("M", -1, "mid"), Row("SS", 0, "sub")]
ProcessStep3_Part2_Symptom(Symp, 2)
StopRecommendWatcher()
Ck("HF3c 다름 + 제품 선택 확인 못 함 -> 제품 단계 뒤 [저장] 전 멈춤 (AI 추천·증상·[저장] 없음)", InStr(ClickOrder(), "util prod search mid") == 1 && CountTag("ai") == 0 && CountTag("save") == 0 && CountTag("symp") == 0
    && LastStop().reason == "제품 선택 확인 못 함 (증상 바꾸는 중) - [저장] 전 멈춤" && LastStop().todo == "제품(중)·(소) 확인 뒤 증상·[저장]은 직접", ClickOrder() " / " (Stops.Length ? LastStop().reason : "멈춤 없음"))
; HF3b 다른 증상인데 서랍 단추가 끝내 없음 -> 제품 단계가 '서랍 열기' 단추 못 찾음으로 멈춤 (AI 추천·[저장] 없음)
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SavedRows)), "23456789", "정수기")
ProcessStep3_Salesforce()
PopupManager.Close()
FakeScan.drawerFn := () => { isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: Rc({ tag: "ai" }), aiOutside: 0 }
ProcessStep3_Part2_Symptom(Symp, 2)
StopRecommendWatcher()
Ck("HF3b 다름 + 서랍 단추 없음 -> 누름 없이 멈춤 '하단 검색 도구 단추 못 찾음 (서랍 열기)'", Clicks.Length == 0 && LastStop().reason == "하단 '검색 도구' 단추 못 찾음 (서랍 열기)", ClickOrder() " / " LastStop().reason)
; HF4 (대조) 제품 저장 전·증상 저장 끝 -> 지금처럼 제품부터 (팝업 먼저 아님)
SetupSf(RS({ sympRow: SavedRows.sympRow }), "23456789", "정수기")
ProcessStep3_Salesforce()
Ck("HF4 (대조) 제품 저장 전 -> 'Y'·계약번호·제품 뒤 팝업 (sympFirst 없음 · 팝업 먼저 로그 없음)", ClickOrder() == "pencil combo Y contract util prod search mid sub" && LastRun() == "완료(증상 선택 팝업으로)"
    && !Step3Context.HasOwnProp("sympFirst") && Step3Context.midName == "M" && !HasLog("증상 팝업 먼저"), ClickOrder() " / " LastRun())
PopupManager.Close()
; HF5 (대조) sympFirst 없는 1부 결과 -> 2부 지금 그대로 (같음·다름 로그 없음)
Setup2([[Row("S", 1)], [], [], []])
ProcessStep3_Part2_Symptom(Symp, 1)
StopRecommendWatcher()
Ck("HF5 (대조) 보통 2부 -> 지금 그대로 [저장]까지 · 같음·다름 로그 없음", LastRun() == "완료" && CountTag("save") == 1 && !HasLog("저장된 증상과"), LastRun())
; HF6 같은 증상 + 같은 계약 추천 창이 이미 떴음(#105) -> AI 추천도 누르지 않고 끝 (감시 안 켬)
SetupSf(RS(Mg({ subRow: "구독여부Y구독여부 편집", noRow: "구독계약번호23456789구독계약번호 편집" }, SameRows)), "23456789", "정수기")
ProcessStep3_Salesforce()
PopupManager.Close()
FakeScan.drawerFn := () => AiDrawer(closed1)
AiClickContract := "23456789", AiClickTick := 5, RecShownTick := 9
ProcessStep3_Part2_Symptom(Symp, 1)
watchOn := RecommendWatchActive
StopRecommendWatcher()
Ck("HF6 같은 증상 + 같은 계약 생략 -> 누름 없음 · 완료 · 감시 안 켬", Clicks.Length == 0 && LastRun() == "완료" && !watchOn && HasLog("같은 계약 추천 창이 이미 떴음"), ClickOrder() " / " LastRun())

Out("== 합계: 통과 " PassN " / 실패 " FailN " ==")
ExitApp(FailN ? 1 : 0)

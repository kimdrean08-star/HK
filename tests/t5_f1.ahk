#NoTrayIcon
#SingleInstance Off
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [5단계 흉내 실행] f1w_mock_test.ahk의 DraftExtract·SoftReservePlan·RecheckDone을 실제 v7 블록(make_t5.ps1 -> t5_blocks.ahk)으로 바꾼 것
;  - 창·키·클립보드·크롬을 건드리지 않음 (Send·클립보드·창 함수·FlowScan은 가짜)
#Include 생성\t5_blocks.ahk

; ---------- 가짜 전역·함수 ----------
global IsMacroRunning := false, IsConfirming := false, MacroName := "", StopRecorded := false, BgStopNote := ""
global WaitScale := 0.1   ; 시험을 빠르게 (한도 x 0.1 - 최소 횟수는 그대로)
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentContractNo := "", CurrentProductGroup := ""
global CurrentProductGroups := ""   ; 0.19.0
global LastRecordedPhone := "", CallWaitBasePhone := "", AiClickContract := "", CsmsLookupOn := true, StaleRecheckSec := 10
global IsWaitingCall := false, CallDeferNoticed := false, CallDeferPending := false
global CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSawWait := false, CallWaitAfterCnt := 0
global StaleRecheck := { active: false, hwnd: 0, startTick: 0, checks: 0, kind: "samePhone", sec: 10 }
global FakeClipboard := "", FakeIdle := 5000, Sent := [], Tips := [], Logs := [], Stops := [], Runs := []
global CsmsRet := "", CsmsNoteRet := "", CsmsCalls := 0, ReCalls := [], StepLog := []   ; (7.8.0: 업무.txt 기록 흉내 NoteRet·NoteSent·NoteCalls를 뺌 / StepLog: 지나간 단계 이름)
global SoftHwndRet := 7, SoftResult := 0, WatcherNotice := "", InCallRet := 0, InCallStatus := "", FocusRet := false, FocusName := ""
global TargetRet := 1, ActivateRet := true, WinExistRet := true
global FocusCt := 50004, FocusVal := "", EchoText := false, CsmsClicks := [], ClickHook := 0   ; 7.0.3 연락처 종류 키보드 시험 (커서 종류·값 / 입력 글자를 커서 칸 값으로 / 누른 요소 / 누를 때 할 일)
global MacroStartTick := 0
; 7.3.0 F1 CSMS 기능 1·2 시험: 생년월일 변수 / CsmsSearchPhone out 흉내 / 입력칸 값 (7.8.0: 업무.txt 둘째 줄 넣기·메모장 본문·커서 흉내를 뺌)
global CurrentBirthDate := "", CsmsOutRet := 0, NoteAtCsms := "", ActN := 0
global InputVal := "", InputClearOnKind := false, BtnClicks := 0, LastPasteTick := 0
global OptCurrent := Map()   ; 0.15.0 구간 켜기·끄기 (StageOn이 읽음 - 시험이 끌 때만 넣고 되돌림)
global ClipWaitRet := true
; 0.13.0 소프트폰 상태 감시·통화 끝 알림음 (InCallCell: 가짜 IsSoftphoneInCall이 돌려줄 칸 글 · InCallN: 부른 수 · Sounds: 낸 소리 · MediaHas: 소리 파일 있음 흉내)
global InCallCell := "", InCallN := 0, Sounds := [], MediaHas := true, SoftEndAlarmOn := true, SoftEndSound := "Speech Off.wav", SoftLastCell := ""
; 0.13.0 점검 A1·A2: 앞 창이 다른 프로그램(메신저 등) 흉내 / RefocusTag: 그 요소를 누르면 가짜 SafeClick이 크롬을 다시 앞으로 가져온 것처럼 (WinActiveRet 참)
global FrontOther := false, RefocusTag := ""
FakeSoundPlay(f, wait := false) => Sounds.Push("play:" f)
FakeSoundBeep(*) => Sounds.Push("beep")
FakeFileExist(f) => MediaHas ? "A" : ""
ClickFrontIsOther(h, refHwnd := 0) => FrontOther   ; (0.23.0: 상담 화면이 든 창도 받음 - 가짜는 쓰지 않음)
global WinActiveRet := true, ClipSetFail := false, TextMovesFocus := ""   ; 점검 r50-g1 앞 창 / r50-f3 클립보드 넣기 실패 / r50-f2 입력 뒤 커서가 다른 칸으로
FakeClipSet(v) {   ; (make_t5: 'try FakeClipboard := phoneNum' -> 실패 흉내)
    global ClipSetFail
    if (ClipSetFail)
        throw Error("클립보드 잡힘 흉내")
    return v
}
; 7.6.0 HUD 새 값 (인입유형·CSMS 이름·종류·주소) / HUD 갱신 수·그때 CSMS 이름
global CurrentArsType := "", CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", HudN := 0, HudCsmsSeen := [], CurrentArsVerified := false   ; (+ H7 본인확인)
global CurrentCsmsPhone := ""   ; 0.0.1 계약자 전화번호 (CSMS '휴대폰번호' - 숫자만)
global CurrentContractEnd := ""   ; 0.10.0 계약종료일 (CSMS 계약 목록 - HUD CSMS 줄 맨 끝)

FakeSend(k) {
    global Sent, TitleReads, TitleReadsAt2
    Sent.Push(k)
    if (k == "^2" && TitleReadsAt2 < 0)   ; 0.9.0: ^2(CSMS로 옮기기) 전까지 읽은 제목 수 (1차·2차 제목 판정 시험 - CsmsGoTo가 ^2 뒤 제목을 더 읽음)
        TitleReadsAt2 := TitleReads
}
FakeSendText(k) {
    global FocusVal, EchoText, InputVal, TextMovesFocus, FocusName
    FakeSend("TEXT")
    if (EchoText)   ; 7.0.3 시험: 입력한 글자가 커서 칸 값이 됨 (7.3.0: 입력칸 값으로도 남음 - 실사용자 다시 조회 시험)
        FocusVal := k, InputVal := k
    if (TextMovesFocus != "")   ; 점검 r50-f2: 입력 뒤 커서가 다른 칸으로 옮겨 감 (그 칸 이름)
        FocusName := TextMovesFocus
}
FakeSendInput(k) => FakeSend(k)   ; (7.8.0: 메모장 ^v 흉내를 뺌 - 보낸 키만 적음, ^v·^{Home}이 있으면 업무.txt에 붙인 것)
; (7.8.0: 메모장 흉내 GetWorkNotepadHwnd·SelectWorkNotepadTab·NoteEditCtl·NoteBodyIds·FakeControl*·FakeSendMessage를 뺌 - 실행 파일에서 그 함수들이 빠짐)
FakeClipWait(*) => ClipWaitRet   ; (7.3.0 점검 f1note-2: 거짓이면 클립보드에 안 들어감 흉내)
FakeToolTip(*) => 0
FakeMsgBox(*) => ""
FakeWinExist(*) => WinExistRet
FakeWinActive(t := "") => (InStr(t, "ahk_group SfBrowser") && !FrontIsChrome) ? 0 : WinActiveRet   ; (점검 r50-g1: 앞 창이 상담 크롬 창인지 - 기본 참 / 0.9.0: FrontIsChrome 거짓 = 앞 창이 크롬이 아님 - 메모장 등)
global FrontIsChrome := true
; 창 제목 (최적화 F1-3 시험): FakeTitle = 처음 제목 / FakeTitleAfter1 = ^1을 보낸 뒤 제목 ("" = 바뀌지 않음) / TitleReads = 읽은 수
;  (1~4절은 1번 탭 제목, 5절 ProcessFirstChromeData·11절 CsmsSearchPhone은 예전처럼 CSMS 제목)
global FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := "", TitleReads := 0
; 0.9.0 (CsmsGoTo): FakeTitleAfter2 = ^2를 보낸 뒤 상담 창 제목 ("" = 바뀌지 않음 - ③ 따로 띄운 CSMS 창 찾기로) / FakeTitleOf = 창 번호별 제목 (따로 띄운 CSMS 창·앞 창 판정)
;  TitleReadsAt2 = ^2를 보내기 전까지 읽은 제목 수 (-1 = ^2 안 보냄)
global FakeTitleAfter2 := "CSMS - 고객 통합 관리", FakeTitleOf := Map(), TitleReadsAt2 := -1
FakeWinGetTitle(win := "") {
    global FakeTitle, FakeTitleAfter1, FakeTitleAfter2, FakeTitleOf, Sent, TitleReads
    TitleReads++
    if (RegExMatch(String(win), "^ahk_id (\d+)$", &m) && FakeTitleOf.Has(Integer(m[1])))
        return FakeTitleOf[Integer(m[1])]
    ; 점검 v50-d4: 마지막으로 보낸 탭 키(^1·^2)를 따름 (^1 뒤 ^2를 보내면 다시 FakeTitle - 예전: ^1을 한 번이라도 보냈으면 늘 FakeTitleAfter1)
    last := ""
    for k in Sent
        if (k == "^1" || k == "^2")
            last := k
    if (FakeTitleAfter1 != "" && last == "^1")
        return FakeTitleAfter1
    if (FakeTitleAfter2 != "" && last == "^2")
        return FakeTitleAfter2
    return FakeTitle
}
FakeWinGetMinMax(*) => 0
global HudInPrev := false   ; 0.6.0 UI/UX H1 (ExtractCustomerInfo가 켜고 끔)
Tip(msg, ms := 2000, bg := "", mem := true) {   ; (0.6.0 T1: 셋째 인자 바탕 종류 - bg로 남김)
    global Tips
    Tips.Push({ msg: msg, ms: ms, bg: bg })
    if (ms == 0 && bg != "")   ; 실제 Tip처럼 바탕 안내 기억 (재확인 끝 StopStalePhoneRecheck가 비우는지 봄)
        TipBg.%bg% := msg
}
HideTip() => 0
Log(msg, rawTail := "") {
    global Logs
    Logs.Push(msg)
}
SetStep(n) {
    global MacroStep, StepLog
    MacroStep := n
    StepLog.Push(n)   ; 7.8.0: 지나간 단계 ('업무.txt 기록'·'업무.txt 둘째·셋째 줄' 단계가 없는지)
}
CanStartMacro(quiet := false) => !(IsMacroRunning || IsConfirming)
BeginMacro(name, keep := false) {
    global IsMacroRunning, MacroName
    IsMacroRunning := true, MacroName := name
}
EndMacro(result := "") {
    global IsMacroRunning, Runs, MacroName
    if (IsMacroRunning)
        Runs.Push(result)
    IsMacroRunning := false, MacroName := ""
}
StopMacro(reason, opt := 0) {
    global Stops, IsMacroRunning, StopRecorded
    if (!IsMacroRunning && OptGet(opt, "run", "") == "")
        return ""
    Stops.Push({ reason: reason, opt: opt, recordedBefore: StopRecorded })
    StopRecorded := true
    if (IsMacroRunning)
        EndMacro(OptGet(opt, "result", "중단 - " reason))
    return "오류_시험.log"
}
ReleaseModifiers(*) => 0
ActivateWin(h := 0, *) {   ; 7.3.0: 부른 수 (둘째 줄 뒤 상담 크롬 창을 앞으로) / 0.9.0: 앞으로 가져온 창 번호 (ActHs)
    global ActN, ActivateRet, ActHs, ActFail
    ActN++
    ActHs.Push(h)
    return ActivateRet && !ActFail.Has(h)   ; (0.9.0 점검 docs-6: 창 번호별 실패 - ② 상담 창만 / ③ CSMS 창만)
}
global ActFail := Map()
; 0.9.0 창 등록 (CsmsGoTo·CsmsRegHwnd·WinAutoRegister는 실제 블록 - 창 목록·크롬 확인·설정 창 글은 가짜)
global TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0, FakeWins := [], ActHs := [], CsmsAlive := true, StubH := 0
ChromeWinList() => FakeWins
SavedBrowserHwnd(saved) => (CsmsAlive && saved != "0" && IsInteger(saved)) ? Integer(saved) : 0   ; (가짜: CsmsAlive면 그 창이 있고 크롬)
SettingsRegShow() => 0
GetTargetChromeHwnd() => TargetRet
GetSoftphoneChromeHwnd() => SoftHwndRet
SaveSessionState(*) => 0
UpdateHud() {   ; 7.6.0: 부른 수 (F1 시작 비우기·CSMS 결과 뒤 HUD 갱신) + 그때 CSMS 이름 (시작 비우기가 기록보다 먼저인지)
    global HudN, HudCsmsSeen, CurrentCsmsName
    HudN++, HudCsmsSeen.Push(CurrentCsmsName)
}
StopRecommendWatcher() => 0
; 7.7.0 선입력: 통화 자동 기록이면 남은 키 취소 (ExtractCustomerInfo 머리 - 부른 이유만 적음, 17절)
global KQCancels := []
KeyQueueCancel(why, showTip := true) {
    global KQCancels
    KQCancels.Push(why)
    return false
}
StopSoftphoneCallWatcher() {
    global IsWaitingCall, CallWaitDial
    IsWaitingCall := false, CallWaitDial := false   ; (0.13.1: 실제처럼 '발신중으로 잡힘' 표시도 비움)
}
StartSoftphoneCallWatcher(notice := "") {
    global WatcherNotice, IsWaitingCall
    WatcherNotice := notice, IsWaitingCall := true
}
IsSoftphoneInCall(h, &status := "", &cell := "") {   ; (0.13.0: cell - 상태 칸 글, 부른 수 InCallN)
    global InCallStatus, InCallCell, InCallN
    InCallN++
    status := InCallStatus, cell := InCallCell
    return InCallRet
}
; (7.8.0: 업무.txt 첫 줄 기록 흉내 WriteToNotepad를 뺌 - 실행 파일 ExtractCustomerInfo가 부르지 않음)
CsmsSearchPhoneStub(h, p, &note := "", &out := 0) {   ; 7.3.0: out (CsmsOutRet - 0이면 예전 시험처럼 결과 상태 없음) / 부를 때의 '이미 끝난 일'
    global CsmsRet, CsmsNoteRet, CsmsCalls, CsmsOutRet, NoteAtCsms, BgStopNote, StubH
    CsmsCalls++, StubH := h   ; (0.9.0: 조회할 창 - CsmsGoTo가 고른 CSMS 화면 창)
    NoteAtCsms := BgStopNote
    note := CsmsNoteRet
    out := CsmsOutRet
    if (IsObject(out) && !out.HasOwnProp("endDate"))   ; 0.10.0: 실제 out에는 늘 endDate(계약종료일)가 있음 - 그 칸을 적지 않은 옛 시험 값은 빈 값으로
        out.endDate := ""
    if (IsObject(out) && !out.HasOwnProp("contractNo"))   ; 0.14.0: 실제 out에는 늘 contractNo(주소 계약의 계약번호)가 있음 - 옛 시험 값은 빈 값으로
        out.contractNo := ""
    if (IsObject(CsmsOutRet) && CsmsOutRet.HasOwnProp("stage"))   ; 점검 f1note-4 흉내: 실제 CsmsSearchPhone처럼 '조회' 뒤 이미 끝난 일을 바꿈
        BgStopNote := CsmsOutRet.stage
    return CsmsRet
}
; (7.8.0: 업무.txt 둘째·셋째 줄 흉내 WriteNotepadSecondLineStub을 뺌)
SafeClick(t, post := 50) {   ; 7.0.3 시험: 누른 요소(tag)를 적고, ClickHook이 있으면 그 요소로 부름 (늘 성공)
    global CsmsClicks, ClickHook, RefocusTag, WinActiveRet
    CsmsClicks.Push((IsObject(t) && t.HasOwnProp("tag")) ? t.tag : "?")
    if (RefocusTag != "" && IsObject(t) && t.HasOwnProp("tag") && t.tag == RefocusTag)   ; 0.13.0 A1·A2: 다른 프로그램이 앞 -> SafeClick이 크롬을 다시 앞으로
        WinActiveRet := true
    if IsObject(ClickHook)
        ClickHook.Call(t)
    return true
}
class PopupManager {
    static IsOpen := false, Busy := false
}
class UIAHelper {
    static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
        nameOk := true   ; (점검 A5 2026-10-24 공통: GetFocused에 이름 읽기 성공 표시가 더해짐 - 가짜는 늘 성공)
        global FocusRet, FocusName, FocusCt, FocusVal
        name := FocusName, value := FocusVal, ct := FocusCt   ; (7.0.3: 종류·값을 바꿀 수 있게 - 기본 50004·빈 값은 예전과 같음)
        return FocusRet
    }
    static NameShown(n, lab := -1) {   ; 점검 r50-d6: 실제처럼 라벨(ScreenLabels - 0.5.0 'YYYY.MM.DD'·'입력하세요' 더함)은 따옴표로 그대로, 그 밖은 길이만
        for lb in ["입력하세요.", "입력하세요", "YYYY.MM.DD", "구독 청약 내역조회", "조회"]
            if (n == lb)
                return "'" n "'"
        return (n == "") ? "(이름 없음)" : "(이름 " StrLen(n) "자)"
    }
    static GetValue(el, &hasPat := false) => InputVal   ; 7.3.0: 입력칸 값 (실사용자 다시 조회 - 번호가 남았는지)
}
; 7.3.0 CSMS 결과 읽기 흉내 (ScanCsmsResult 모양) - kind: "found" / "none" / "other"(다른 고객 결과 - 있음·없음 아님) / "fail"(읽기 실패)
;  - 점검 csms-1: 서명(_sig - 흉내 ScanCsmsResult가 &sig로 넘김) / ready 거짓 = 계약 목록 안 그려짐
;    con: "" = 종류마다 기본 (found 새 계약 / other 앞 고객 계약) / "old" = 앞 고객 계약 그대로 / "none" = 계약 목록 '조회결과가 없습니다'뿐
;    cust: "" = 종류마다 기본 (found 새 고객 / other 앞 고객) / "old" = 앞 고객 줄 그대로
CsRes(kind, ready := true, con := "", cust := "") {
    r := { ok: kind != "fail", found: kind == "found", none: kind == "none", contractReady: ready, groupHit: kind == "found", contractHit: false
        , hdrN: 9, custHdr: true, nameCellN: (kind == "found") ? 1 : 0, custRowN: 1, contractCellN: 1, addrCellN: 1, noResN: (kind == "none") ? 2 : 0, noResCust: (kind == "none") ? 1 : 0
        , name: (kind == "found") ? "홍길동" : "", birth: (kind == "found") ? "19900101" : "", addr: (kind == "found" && con != "none") ? "서울 A동" : ""
        , custPhone: (kind == "found") ? "010-9876-5432" : "", custPhoneGrpN: (kind == "found") ? 1 : 0, custPhoneNumN: (kind == "found") ? 1 : 0   ; 0.0.1 '휴대폰번호' 묶음
        , addrDelSkip: 0, addrAllDel: false, rowOnly: false, multiNoPick: false   ; 0.2.0 주소 고를 때 건너뛴 해지·만기 계약 수 · 모두 해지·만기 / 0.4.0 고객 줄로만 결과 있음
        , conHi: false, conHiN: 0, conHiDel: false   ; 0.15.0 Shift+F1 CSMS: 계약 목록에서 클릭한 계약을 씀 · 하이라이트 칸 수 · 해지·만기 (고르기 자체는 t3 CH-1~6)
        , endDate: (kind == "found" && con != "none") ? "2027-03-31" : "", endCellN: (kind == "found" && con != "none") ? 1 : 0, endHdrN: 1
        , contractNo: (kind == "found" && con != "none") ? "25000001" : "" }   ; 0.10.0 계약종료일 (주소와 같은 계약 - 주소가 있을 때만) · 재점검 ed-1 머리글 수 / 0.14.0 주소 계약의 계약번호
    if (kind == "fail") {
        r._sig := 0
        return r
    }
    sCust := (kind == "none") ? "" : (kind == "other" || cust == "old") ? "앞고객`t1`n" : "홍길동`t19900101-1`n"
    if (kind == "none" || con == "none")
        s := { cust: sCust, con: "", conDrawn: false, conNone: true }
    else if (!ready)
        s := { cust: sCust, con: "", conDrawn: false, conNone: false }
    else
        s := { cust: sCust, con: (kind == "other" || con == "old") ? "25009999`n" : "25000001`n", conDrawn: true, conNone: false }
    r._sig := s
    return r
}
class FakeScan {
    static resFn := 0, resN := 0, resModes := [], resTicks := [], resAny := [], resPhones := []   ; 7.3.0: 결과 읽기 흉내 (resFn(n) - 없으면 늘 결과 있음) / 읽은 수 / 넘겨받은 mode / 읽은 시각 / 0.4.0 anyRow·번호
    static resHs := []   ; 0.9.0: 결과를 읽은 창 번호
    static ScanCsmsResult(h, phone, mode := "", &sig := 0, anyRow := false, &pickCell := 0) {   ; pickCell: 0.5.0 C (흉내 결과 _cell)
        this.resN++, this.resModes.Push(mode), this.resTicks.Push(A_TickCount), this.resAny.Push(anyRow), this.resPhones.Push(phone), this.resHs.Push(h)
        r := this.resFn ? this.resFn.Call(this.resN) : CsRes("found")
        sig := r.HasOwnProp("_sig") ? r._sig : 0
        pickCell := r.HasOwnProp("_cell") ? r._cell : 0
        return r
    }
    static seq := [], i := 0, soft := 0, csms := 0, ticks := [], csmsFn := 0, listFn := 0   ; csmsFn·listFn: 7.0.3 연락처 종류 시험 (있으면 그 함수 결과)
    static ExtractCustomerInfo(h, wantName := 1) {   ; (0.13.0 점검 F5: 이름 읽기 여부 - 가짜는 받기만, 읽은 이름 칸을 그대로 돌려줌)
        this.i++
        this.ticks.Push(A_TickCount)   ; 읽은 시각 (최적화 F1-2 - 보완 첫 읽기가 200ms 쉰 뒤인지)
        return this.seq[Min(this.i, this.seq.Length)]
    }
    static incFn := 0, incN := 0   ; 0.12.0 재확인번호 흉내 (incFn(n) -> { ok, phone } - 0.13.0 full 칸 뺌 / 없으면 0 = 좁힌 조건 못 씀 - 예전처럼 틱마다 전체 읽기 ExtractCustomerInfo)
    static ScanIncomingPhone(h) => (this.incN += 1, this.incFn ? this.incFn.Call(this.incN) : 0)
    static softKnown := true   ; 0.13.0: 상태 칸을 기억했는지 흉내 (거짓 = 콜대기 밖 찾기는 2초에 한 번)
    static SoftCellKnown(h) => this.softKnown
    static softN := 0   ; 0.9.0: 업무예약·콜대기를 읽고 누른 수 (상담 창을 못 정하면 0 - 사용자 선택 '콜대기 전에 멈춤')
    static SoftphoneReserveAndCallWait(h) => (this.softN += 1, this.soft)
    static ScanCsmsPhoneSearch(h) => this.csmsFn ? this.csmsFn.Call() : this.csms
    static cardRet := 0, cardN := 0   ; 0.5.0 D 연락처 카드 '전화번호1' 흉내 (0 = 01055556666 찾음)
    static cardFn := 0   ; (0.5.0 D 보완: 부른 차례마다 다른 결과 - cardFn(n))
    static ScanContactCardPhone(h) {
        this.cardN++
        if IsObject(this.cardFn)
            return this.cardFn.Call(this.cardN)
        return IsObject(this.cardRet) ? this.cardRet : { ok: true, phone: "01055556666", why: "", titleN: 1, linkN: 2, pairN: 1 }
    }
    static topN := 0, topRet := 1, topAt := 0   ; 0.13.2 연락처 카드 맨 위로 흉내 (부른 수 · 돌려줄 '맨 위로 n곳' - 실제 ScrollAncestorsTop 걸러내기는 t3 CD6 / topAt: 0.14.0 부른 때의 카드 읽기 차례)
    static ContactCardScrollTop(card) => (this.topN += 1, this.topAt := this.cardN, this.topRet)
    static subFn := 0, subN := 0   ; 0.5.0 청약 화면 읽기 흉내 (subFn(n) -> 읽기 결과) / 0.7.0: 결과(건수·서명)는 읽지 않음
    static ScanCsmsSubscribe(h) {
        this.subN++
        return this.subFn ? this.subFn.Call(this.subN) : { ok: false }
    }
    static ScanCsmsListOption(h, want := "", combo := 0) => this.listFn ? this.listFn.Call(want) : { opt: 0, any: false, hi: 0, hiY: -1, n: 0 }   ; (7.3.0: 고를 값도 넘김)
}
Info(phone := "", name := "", ars := "", arsSeen := false, verified := false, arsNameY := false, src := "연락처 카드")
    => { ok: true, phone: phone, name: name, nameSrc: (name != "" ? src : ""), ars: ars, arsSeen: arsSeen, verified: verified, arsNameY: arsNameY }   ; ok: 점검 v50-k2 (읽기 성공)
HasSent(key) {
    global Sent
    for k in Sent
        if (k == key)
            return true
    return false
}
StepHas(word) {   ; 7.8.0: 지나간 단계 이름 중 word가 든 것이 있는지
    global StepLog
    for s in StepLog
        if InStr(s, word)
            return true
    return false
}
StartStalePhoneRecheckSpy(h, kind := "samePhone") {   ; (7.4.0: 직전 고객 번호 인자를 뺌)
    global ReCalls
    ReCalls.Push(kind)
}

Out(s) => FileAppend(s "`n", "*", "UTF-8")
global fails := 0
Check(name, got, want) {
    global fails
    ok := (String(got) == String(want))
    if (!ok)
        fails++
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}
Reset(seq, first := 0) {
    global
    FakeScan.seq := seq, FakeScan.i := 0, FakeScan.ticks := [], TitleReads := 0, TitleReadsAt2 := -1
    FakeTitleAfter2 := "CSMS - 고객 통합 관리", FakeTitleOf := Map(), CsmsChromeHwnd := 0, SoftphoneChromeHwnd := 0, FakeWins := [], ActHs := [], CsmsAlive := true, StubH := 0, FrontIsChrome := true, WinActiveRet := true   ; 0.9.0
    ActFail := Map(), WinRoleWhy("main", ""), WinRoleWhy("soft", "")   ; 0.9.0 점검
    Sent := [], Tips := [], Logs := [], Stops := [], Runs := [], ReCalls := [], CsmsCalls := 0, StepLog := []
    CsmsRet := "", CsmsNoteRet := "", CsmsLookupOn := true, TargetRet := 1, ActivateRet := true
    CurrentPhoneNumber := "", LastRecordedPhone := "", CallWaitBasePhone := "", CurrentContractNo := "99999999", StopRecorded := false
    FakeClipboard := ""
    CsmsOutRet := 0, NoteAtCsms := "", ActN := 0, CurrentBirthDate := "옛생일", CurrentContractEnd := "옛종료"   ; 7.3.0 / 0.10.0 계약종료일 (앞 고객 값)
    CurrentArsType := "옛유형", CurrentCsmsName := "옛이름", CurrentCsmsKind := "계약자", CurrentCsmsAddr := "옛주소", CurrentCsmsPhone := "01000001111", HudN := 0, HudCsmsSeen := [], CurrentArsVerified := "옛"   ; 7.6.0 (앞 고객 값 - H7은 기록 성공 때만 바뀌는지 보려고 "옛")
}
; ExtractCustomerInfo 안의 CsmsSearchPhone 호출은 make_t5.ps1이 CsmsSearchPhoneStub으로 바꿈 (실제 CsmsSearchPhone은 아래 D1 시험에서 따로)

Out("1) ExtractCustomerInfo - 1차·2차·보완 (DraftExtract 대신 실제 블록)")
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
Check("1차 완료: 번호", CurrentPhoneNumber, "01011112222")
Check("1차 완료: 2차 없음 (Ctrl+1 안 보냄)", Sent.Length >= 1 && Sent[1] == "^1", 0)
Check("1차 완료: 7.8.0 업무.txt에 붙이지 않음 (^v·Ctrl+Home 없음 / 업무.txt 단계 없음)", (HasSent("^v") || HasSent("^{Home}") || StepHas("업무.txt")) ? 1 : 0, 0)
Check("  상담 창 앞으로는 ^2 전 1번 (메모장으로 가지 않음)", ActN, 1)
Check("1차 완료: 결과", Runs.Length ? Runs[Runs.Length] : "", "완료")
lastTip := Tips.Length ? Tips[Tips.Length].msg : ""
Check("  완료 툴팁이 떴고 고객 정보 없음 (번호·이름·ARS) - 문구는 16절(결과 있음·없음)에서", (InStr(lastTip, "✅ [F1] 완료") == 1 && !InStr(lastTip, "0101111") && !InStr(lastTip, "가 렌탈") && !InStr(lastTip, "`n")) ? 1 : 0, 1)   ; (점검 fix-5: 빈 글이면 실패)
Check("직전 계약번호 지움 (c97)", CurrentContractNo, "")
Check("0.6.0 UI/UX H1: 기록 성공 -> '이전' 표시 끔 (시작 때 켬)", HudInPrev ? 1 : 0, 0)
Check("클립보드 = 전화번호", FakeClipboard, "01011112222")
Check("고객명 출처 로그 (#37 - 0.13.0 연락처 카드)", LogHas("고객명 출처 연락처 카드"), 1)   ; (0.9.0: 그 뒤 'F1   CSMS 위치' 줄이 붙어 마지막 줄이 아님)
Check("1번 탭 제목: 1차 그대로 (제목 판정 1번·읽기 1번 - 최적화 F1-3 / ^2 전까지)", TitleReadsAt2 "/" FakeScan.i, "1/1")

; 0.13.0 (3차 점검 G1·F2·F3·R4): 이름을 못 읽은 화면 - 로그 'F1   고객명 출처 없음 (까닭 · 제목 n개 · 값 n개)' · 완료 안내 끝 ' · 이름 못 읽음' + ⚠️ (결과 글은 '완료' 그대로)
NoName(why, tn, vn) {   ; 이름이 빈 화면 (까닭·개수 칸이 있는 실제 꼴)
    i := Info("01011112222", "", "렌탈")
    i.nameWhy := why, i.titleN := tn, i.valN := vn
    return i
}
Reset([NoName("'고객명' 칸이 연락처 카드가 아님", 1, 0)])
ExtractCustomerInfo(true)
lastTip := Tips.Length ? Tips[Tips.Length].msg : ""
Check("R4 이름 못 읽음(카드 아님) -> 로그 'F1   고객명 출처 없음 (… · 제목 1개 · 값 0개)' · 완료 안내 ⚠️ + ' · 이름 못 읽음' · 결과 '완료' 그대로 · 이름은 기다리지 않음(읽기 1번 - 점검 F2)"
    , LogHas("F1   고객명 출처 없음 ('고객명' 칸이 연락처 카드가 아님 · 제목 1개 · 값 0개)") "|" (InStr(lastTip, "⚠️ [F1] 완료") == 1 && InStr(lastTip, " · 이름 못 읽음") ? 1 : 0) "|" (Runs.Length ? Runs[Runs.Length] : "") "|" FakeScan.i
    , "1|1|완료|1")
Reset([NoName("'고객명' 칸 제목이 여럿", 2, 0)])
ExtractCustomerInfo(true)
Check("  제목 여럿 -> 이름을 기다리지 않음 (읽기 1번) · 로그 까닭·개수", FakeScan.i "|" LogHas("F1   고객명 출처 없음 ('고객명' 칸 제목이 여럿 · 제목 2개 · 값 0개)"), "1|1")
Reset([NoName("'고객명' 짝 값 없음", 1, 0), NoName("'고객명' 짝 값 없음", 1, 0), Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
lastTip := Tips.Length ? Tips[Tips.Length].msg : ""
Check("  짝 값 없음(아직 안 그려짐) -> 보완 대기에서 이름을 기다려 받음 · 완료 안내 ✅ 그대로 (이름 못 읽음 꼬리 없음)", (FakeScan.i >= 3 ? 1 : 0) "|" CurrentCustomerName "|" (InStr(lastTip, "✅ [F1] 완료") == 1 && !InStr(lastTip, "이름 못 읽음") ? 1 : 0), "1|가|1")
Reset([Info("01011112222", "미확인", "렌탈")])
ExtractCustomerInfo(true)
lastTip := Tips.Length ? Tips[Tips.Length].msg : ""
Check("  카드 값이 '미확인' -> 그 글을 이름으로 (사용자 '미확인 뜨고 넘어가거든') · 안내 ✅", CurrentCustomerName "|" (InStr(lastTip, "✅ [F1] 완료") == 1 ? 1 : 0), "미확인|1")
Reset([Info(), Info(), Info("01033334444", "나", "", true, false, false, "연락처 카드")])
ExtractCustomerInfo(true, false, Info())   ; preInfo 빈 화면 (preHwnd 0 -> 1차는 스캔)
Check("2차 3번째 성공 (closure로 uiaInfo 갱신)", CurrentPhoneNumber, "01033334444")
Check("2차: Ctrl+1 보냄", Sent.Length ? Sent[1] : "", "^1")
Check("arsSeen이면 보완 안 함 (스캔 3번)", FakeScan.i, 3)

Out("2) 직전 고객 화면·번호 못 찾음")
Reset([Info("01099990000", "옛")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(true, true)
Check("자동 감지 + 직전 고객 -> 재확인으로 넘김", (Runs.Length ? Runs[1] : ""), "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)")
Check("  빠른 모드 최소 10회 다시 읽음", FakeScan.i >= 11, 1)
Check("  직전 계약번호 지움", CurrentContractNo, "")
Check("  재확인 시작", StaleRecheck.active && StaleRecheck.kind == "samePhone", 1)
Check("  0.6.0 UI/UX H1: 재확인으로 넘김 -> 인입 줄은 앞 고객 그대로라 '이전' 표시 켠 채", HudInPrev ? 1 : 0, 1)
StaleRecheck.active := false
Reset([Info("01099990000", "옛")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(true)
Check("콜대기 중 F1 + 직전 고객 -> 멈춤", Stops.Length ? Stops[1].reason : "", "화면이 직전 고객 번호(기록 안 함)")
Check("  안내는 툴팁 (box 아님)", OptGet(Stops[1].opt, "box", false), 0)
Check("  이미 끝난 일", Stops[1].opt.done, "직전 고객 계약번호·제품군 기억을 지웠습니다")
Check("  결과 '중단 - …'", Runs[1], "중단 - 화면이 직전 고객 번호(기록 안 함)")
Check("  이유에 번호 없음", InStr(Stops[1].reason, "0109") ? 1 : 0, 0)
Check("  7.4.0 화면 안내 문구(tip) 없음 - 직전 고객 번호를 보이지 않음 (멈춤 툴팁 한 줄은 멈춤 도우미)", Stops[1].opt.HasOwnProp("tip"), 0)
Check("  7.4.0 점검 lib-3·wrap-1: 할 일(TODO 로그) '재인입이면 F1'", OptGet(Stops[1].opt, "todo", ""), "같은 고객 재인입이면 F1 한 번 더")
Check("  0.6.0 UI/UX H1: 기록 전에 멈춤 -> '이전' 표시 켠 채 (앞 고객 인입 줄)", HudInPrev ? 1 : 0, 1)
Reset([Info("01099990000", "옛", "x")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(false)
Check("수동 F1은 직전 번호도 기록", CurrentPhoneNumber, "01099990000")
Reset([Info()])
ExtractCustomerInfo(false)
Check("번호 못 찾음 -> 안내창 멈춤", Stops.Length && Stops[1].reason == "1번 탭 인입번호 못 찾음(기록 안 함)" && Stops[1].opt.box ? 1 : 0, 1)
Check("  7.4.0 안내창 둘째 줄 할 일 (tip 없음)", OptGet(Stops[1].opt, "todo", "") "|" Stops[1].opt.HasOwnProp("tip"), "1번 탭 화면을 확인한 뒤 F1을 다시 누르세요|0")
Check("  수동이면 계약번호 안 지움", CurrentContractNo, "99999999")
; (0.6.0 사용자 선택 H1-3: 미룬 통화가 끝난 뒤의 1회 기록(callEnded)을 빼며 그 할 일 시험 6개를 뺌 - 콜대기 감시 쪽 시험은 7절)
Reset([Info()])
TargetRet := 0
ExtractCustomerInfo(false)
Check("상담 창 없음 -> 안내창 멈춤", Stops.Length ? Stops[1].reason : "", "상담 브라우저 창을 찾지 못함")
Check("  7.4.0 안내창 할 일", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "", "상담 창을 누르고 Alt+Q로 등록한 뒤 F1")
Reset([Info()])
ActivateRet := false
ExtractCustomerInfo(false)
Check("상담 창 앞으로 실패 -> 멈춤", Stops.Length ? Stops[1].opt.step : "", "상담 창 앞으로")

Out("3) 보완 대기 (c88 WaitUntil)")
Reset([Info(), Info("01055556666", "", "해지"), Info("01055556666", "다", "해지")])
ExtractCustomerInfo(true, false, Info("01055556666", "", "해지"), 1)   ; 재확인 틱이 읽은 화면 (preHwnd = 창 1)
Check("이름 늦게: 이름", CurrentCustomerName, "다")
Check("  스캔 실패 회차 무효 (보완 3번)", FakeScan.i, 3)
Reset([Info("01077778888", "남", "z")])
ExtractCustomerInfo(true, false, Info("01055556666", "", "해지"), 1)
Check("보완 중 번호 바뀜 -> 이름 안 섞임", CurrentCustomerName, "")
Check("  1번에 끝", FakeScan.i, 1)
Reset([Info("01012340000", "라", "a", false, false, true), Info("01012340000", "라", "a", false, true, true)])
ExtractCustomerInfo(true, false, Info("01012340000", "라", "a", false, false, true), 1)
Check("Y인데 확인 문구 늦게 -> (확인)", CurrentCustomerName, "라")
Reset([Info("01012345678", "", "a")])
ExtractCustomerInfo(true, false, Info("01012345678", "", "a"), 1)
Check("이름 끝내 없음 -> 새 읽기 최소 7회", FakeScan.i >= 7, 1)
Check("  읽기 정확히 7회 (최적화 F1-2·점검 B1: 읽지 않는 첫 회 + 7회 = 7.0.0의 새 읽기 수 - 시험 한도 0.3초라 횟수가 끝을 정함)", FakeScan.i, 7)
Check("  이름 없이 완료", Runs.Length ? Runs[1] : "", "완료")
; 최적화 F1-2: 보완 첫 회는 읽지 않음 -> 첫 읽기는 200ms 쉰 뒤 (1차는 재확인 틱 화면이라 읽기 없음)
Reset([Info("01055556666", "다", "해지")])
t0 := A_TickCount
ExtractCustomerInfo(true, false, Info("01055556666", "", "해지"), 1)
Check("보완 첫 회 읽지 않음: 읽기 1번에 이름", CurrentCustomerName "/" FakeScan.i, "다/1")
Check("  첫 읽기는 200ms 쉰 뒤", (FakeScan.ticks.Length && FakeScan.ticks[1] - t0 >= 180) ? 1 : 0, 1)

Out("3b) CSMS 탭이 앞이면 1차 없음 (최적화 F1-3)")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := "상담 - Salesforce"
ExtractCustomerInfo(true)
Check("CSMS 탭 앞: 1차 없이 2차 첫 읽기로 끝 (읽기 1번)", FakeScan.i, 1)
Check("  Ctrl+1 보냄", Sent.Length ? Sent[1] : "", "^1")
Check("  번호 받음", CurrentPhoneNumber, "01011112222")
Check("  ^1 뒤 제목 바뀜을 바로 봄 (제목 읽기 = 판정 1 + 바뀜 1 - ^2 전까지)", TitleReadsAt2, 2)
Reset([Info(), Info("01011112222", "가", "렌탈")])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
t0 := A_TickCount
ExtractCustomerInfo(true)
Check("제목이 안 바뀌어도 최대 60ms 뒤 2차 읽기 -> 번호 받음", CurrentPhoneNumber "/" FakeScan.i, "01011112222/2")
Check("  제목 바뀜 대기 여러 번 + 60ms 넘게 기다린 뒤 첫 읽기", (TitleReads >= 3 && FakeScan.ticks[1] - t0 >= 55) ? 1 : 0, 1)
Reset([Info()])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := "상담 - Salesforce"
ExtractCustomerInfo(false)
Check("CSMS 탭 앞 + 끝내 번호 없음 -> 같은 멈춤", Stops.Length ? Stops[1].reason : "", "1번 탭 인입번호 못 찾음(기록 안 함)")
Check("  2차 수동 최소 4회 읽기", FakeScan.i >= 4, 1)
Reset([Info("01055556666", "다", "해지")])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
ExtractCustomerInfo(true, false, Info("01055556666", "다", "해지"), 1)
Check("재확인 틱 화면(preInfo)은 CSMS 제목이어도 그대로 씀 (제목 안 읽음·^1 없음 - ^2 전까지)", TitleReadsAt2 "/" (HasSent("^1") ? 1 : 0), "0/0")
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := ""

Out("4) 7.8.0 업무.txt(메모장)를 건드리지 않음 · CSMS (B1 멈춤 한 길)")
; 7.8.0 (사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어'): 예전 '업무.txt 실패 -> 안내창 멈춤'·'^v 뒤 확인 안 됨' 시험 2개를 이 시험으로 바꿈
;  - 뗀 블록(ExtractCustomerInfo·CsmsSearchPhone 등) 코드 줄에 메모장·업무.txt 함수·메모장 칸 함수 이름이 없음 (주석 줄·줄 끝 주석은 뺌)
T5CodeOnly() {
    s := ""
    for l in StrSplit(FileRead(A_ScriptDir "\생성\t5_blocks.ahk", "UTF-8"), "`n", "`r") {
        l := Trim(l)
        if (l == "" || SubStr(l, 1, 1) == ";")
            continue
        if (p := InStr(l, " `;"))   ; 빈칸 뒤 ; 부터는 주석 (AHK 규칙)
            l := SubStr(l, 1, p - 1)
        s .= l "`n"
    }
    return s
}
codeT5 := T5CodeOnly()
Check("뗀 블록 코드에 메모장·업무.txt 부르기 없음 (Notepad·WorkText·WorkBlock·NoteNormLines·CsmsNoteLines·notepad.exe·업무.txt·Control*·SendMessage)"
    , RegExMatch(codeT5, "i)Notepad|WorkText|WorkBlock|NoteNorm|NoteSecond|CsmsNoteLines|NotePasted|NoteEditCtl|NoteBodyIds|업무\.txt|(?<![\w.])(SendMessage|ControlGetText|ControlFocus|ControlGetFocus|ControlGetHwnd|ControlSend|ControlSetText)\(") ? 1 : 0, 0)
Check("  (읽은 코드가 비지 않음 - ExtractCustomerInfo 블록이 있음)", InStr(codeT5, "ExtractCustomerInfo(fast := false") ? 1 : 0, 1)
Reset([Info("01011112222", "가", "렌탈", false, true)])
ExtractCustomerInfo(false)
Check("평소 F1 (본인확인 고객) -> 완료 / 키는 ^2·CSMS뿐 (^v·Ctrl+Home 없음) / 업무.txt 단계 없음", (Runs.Length ? Runs[1] : "") "|" JoinArr(Sent) "|" (StepHas("업무.txt") ? 1 : 0), "완료|^2|0")
Check("  HUD 값: 이름은 이름만·본인확인 참·인입유형 / 클립보드 = 인입번호", CurrentCustomerName "|" CurrentArsVerified "|" CurrentArsType "|" FakeClipboard, "가|1|렌탈|01011112222")
Check("  CSMS로 감 (조회 1번) / 상담 창 앞으로 1번", CsmsCalls "|" ActN, "1|1")
Check("  이미 끝난 일 (CSMS를 부를 때) = 'HUD에 넣음 + CSMS 조회만 직접'", NoteAtCsms, "고객정보는 HUD에 넣었습니다. CSMS 조회만 직접 해 주세요. (전화번호는 클립보드에 있습니다)")
Check("  로그에 업무.txt 낱말 없음", LogHas("업무.txt"), 0)
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "입력칸 커서를 읽지 못해(판정 불가) 입력하지 않음"
ExtractCustomerInfo(false)
Check("CSMS 못 함 -> 결과 '완료(CSMS 조회 못 함)'", Runs.Length ? Runs[1] : "", "완료(CSMS 조회 못 함)")
Check("  오류 기록 (StopMacro)", Stops.Length ? Stops[1].opt.step : "", "CSMS 조회")
Check("  2번 탭 Ctrl+2", Sent.Length ? Sent[Sent.Length] : "", "^2")
Check("  7.4.0 점검 lib-2·tips-3: 완료 툴팁 낱말·할 일 (TODO 로그 - 7.8.0 꼬리 '고객정보는 HUD에 넣음')", Stops.Length ? (OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "")) : ""
    , "CSMS 못 함|CSMS 조회는 직접 (번호는 클립보드에) - 고객정보는 HUD에 넣음")
Check("  7.8.0 이미 끝난 일 ('조회' 누르기 전)", Stops.Length ? Stops[1].opt.done : "", "고객정보는 HUD에 넣었습니다 (전화번호는 클립보드에)")
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "'조회' 뒤 결과 있음·없음을 가리지 못함 (머리글 0개)"
CsmsOutRet := { pressed: true, again: false, state: "", kind: "", name: "", birth: "", addr: "", stage: "조회 뒤 단계 문구" }
ExtractCustomerInfo(false)
Check("  '조회' 누른 뒤 실패 -> 낱말 'CSMS 결과 확인 못 함'", Stops.Length ? OptGet(Stops[1].opt, "tipWord", "") : "", "CSMS 결과 확인 못 함")
Reset([Info("01011112222", "가", "렌탈")])
CsmsNoteRet := "연락처 종류를 바꾸지 못해 …"
ExtractCustomerInfo(false)
Check("연락처 종류 못 바꿈 -> 오류 파일 없음 (Q5)", Stops.Length, 0)
Check("  결과", Runs.Length ? Runs[1] : "", "완료(CSMS 연락처 종류 못 바꿈)")
Check("  7.4.0 완료 툴팁 한 줄 (못 바꾼 이유 글은 안 보임)", Tips.Length ? Tips[Tips.Length].msg : "", "⚠️ [F1] 완료 - CSMS 조회 · 종류 못 바꿈")   ; (0.6.0 UI/UX T3: 직접 확인할 일이 남은 완료 -> ⚠️)
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false
ExtractCustomerInfo(false)
Check("CSMS조회 끄기 -> 조회 안 함 (Q3 가)", CsmsCalls, 0)
Check("  2번 탭 이동은 함", Sent.Length ? Sent[Sent.Length] : "", "^2")
Check("  결과 완료", Runs.Length ? Runs[1] : "", "완료")
Check("  7.4.0 완료 툴팁", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 (CSMS 조회 끔)")
Check("  이미 끝난 일에 'CSMS 조회' 없음 (점검 B2)", InStr(BgStopNote, "2번 탭 이동만") && !InStr(BgStopNote, "CSMS") ? 1 : 0, 1)
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
Check("CSMS조회 켜기 -> 이미 끝난 일 'CSMS 조회만 직접'", InStr(BgStopNote, "CSMS 조회만 직접") ? 1 : 0, 1)
; 0.15.0 구간 (설정 창 '구간' 탭 - 시험은 OptCurrent로 끔): CSMS 조회 끔 로그 / 세일즈포스 고객정보 읽기 끔 (CSMS도 함께)
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false
ExtractCustomerInfo(false)
Check("0.15.0 CSMS 조회 끔 -> 조회 0번 · 2번 탭 이동은 함 · 로그 한 줄 (고정 낱말)", CsmsCalls "|" (Sent.Length ? Sent[Sent.Length] : "") "|" LogHas("F1   구간 꺼짐 - CSMS 전화번호 조회 (계약자) 건너뜀 (2번 탭 이동만)"), "0|^2|1")
Reset([Info("01011112222", "가", "렌탈")])
OptCurrent := Map("구간_F1_고객정보", false)
ExtractCustomerInfo(false)
Check("0.15.0 고객정보 읽기 끔 -> 화면 읽기·키·CSMS 없음 · HUD 값 그대로(앞 CSMS 이름) · 결과 완료 · 툴팁 · 로그"
    , FakeScan.i "|" Sent.Length "|" CsmsCalls "|" CurrentPhoneNumber "|" CurrentCsmsName "|" (Runs.Length ? Runs[1] : "") "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" LogHas("F1   구간 꺼짐 - 세일즈포스 고객정보 읽기 건너뜀 (CSMS 조회도)")
    , "0|0|0||옛이름|완료|✅ [F1] 완료 (고객정보 읽기 끔)|1")
OptCurrent := Map()

Out("5) ProcessFirstChromeData (#36·#36b 호출부)")
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""   ; (이 절과 11절은 예전처럼 CSMS 제목)
Reset([Info()])
SoftHwndRet := 0
ProcessFirstChromeData()
Check("소프트폰 창 없음 -> 안내창 멈춤", Stops.Length && Stops[1].opt.box ? Stops[1].reason : "", "소프트폰 창을 찾지 못함")
Check("  7.4.0 안내창 할 일", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "", "소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1")
Check("  결과 '중단 - …'", Runs.Length ? Runs[1] : "", "중단 - 소프트폰 창을 찾지 못함")
Reset([Info()])
SoftHwndRet := 7, FakeScan.soft := { r: 0, why: "'업무예약' 체크 확인 안 됨 (누른 뒤 1.5초)", reservePressed: true }
ProcessFirstChromeData()
Check("업무예약 확인 안 됨 -> 멈춤", Stops.Length ? Stops[1].reason : "", "'업무예약' 체크 확인 안 됨 (누른 뒤 1.5초)")
Check("  이미 끝난 일 = 1번 누름", InStr(Stops[1].opt.done, "1번 눌렀습니다") ? 1 : 0, 1)
Check("  7.4.0 점검 fix-4: 할 일(TODO 로그)", OptGet(Stops[1].opt, "todo", ""), "소프트폰의 업무예약 체크·콜대기를 확인한 뒤 F1")
Check("  기준 번호 비움", CallWaitBasePhone, "")
Reset([Info()])
FakeScan.soft := { r: -1, why: "", reservePressed: false }
WatcherNotice := ""
ProcessFirstChromeData()
Check("콜대기 단추 못 누름 -> 감시는 시작 + 안내", InStr(WatcherNotice, "콜대기") ? 1 : 0, 1)
Check("  7.4.0 점검 tips-4: 계속 떠 있는 안내에 'F1: 기록 / Esc 두 번: 취소'도", WatcherNotice, "⚠️ [F1] 콜대기 못 누름·감시 중 (F1: 기록 / Esc 두 번: 취소)")
Check("  평소 콜대기 안내 문구", CallWaitTipText(), "📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)")
; 7.4.0 점검 fix-5: 실제 StartSoftphoneCallWatcher(make_t5가 RealStartSoftphoneCallWatcher로 이름을 바꾸고 타이머는 셈만)를 돌려 툴팁 비교
global RealWatcherTimers := []
Tips := []
RealStartSoftphoneCallWatcher()
Check("  fix-5 실제 콜대기 시작: 평소 안내를 0초(계속) + 감시 0.5초 (0.12.0 - 0.11.0까지 0.2초)", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : "") "|" (RealWatcherTimers.Length ? RealWatcherTimers[1] : ""), "📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)|0|500")
Tips := []
RealStartSoftphoneCallWatcher(CallWaitTipText(true))
Check("  fix-5 콜대기 단추 못 누름: notice가 안내를 대신함 (덧붙이지 않음·0초)", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : ""), "⚠️ [F1] 콜대기 못 누름·감시 중 (F1: 기록 / Esc 두 번: 취소)|0")
Check("  0.6.0 UI/UX T1: 콜대기 안내는 바탕 안내 'wait' (짧은 툴팁이 끝나면 되살아남)", Tips.Length ? Tips[Tips.Length].bg : "", "wait")
Check("0.6.0 UI/UX T4 일시정지 툴팁: 콜대기 중 / 재확인 중 / 그 밖", PauseTipText(true, false) "|" PauseTipText(false, true) "|" PauseTipText(false, false)
    , "ℹ️ 일시정지 - 콜대기는 계속 (F8: 다시 켜기 / Esc 두 번: 콜대기 취소)|ℹ️ 일시정지 - 재확인은 계속 (F8: 다시 켜기 / Esc: 재확인 취소)|ℹ️ 일시정지 (F8: 다시 켜기)")
IsWaitingCall := false
Check("  결과", Runs.Length ? Runs[1] : "", "완료(콜대기 단추 실행 못 함)")
StopSoftphoneCallWatcher()
Reset([Info()])
FakeScan.soft := { r: 1, why: "", reservePressed: false }
ProcessFirstChromeData()
Check("정상 -> 감시 시작, 안내 앞말 없음", WatcherNotice, "")
StopSoftphoneCallWatcher()
; 0.13.0 (사용자 2026-11-11 "발신 중이랑 통화 중일 때만 그 부분을 스킵하고 CSMS부터 확인"): 발신중도 r 2 (FlowScan이 dial 참 - 실제 판정은 t3 T2-1b)
; 0.13.1 (사용자 2026-11-11 발신중에 F1 = "연락처 카드 번호 (Shift+F1처럼)"): 발신중이면 Shift+F1 길 (지금 화면 연락처 카드 '전화번호1' 번호 / CSMS 화면이 앞이면 화면 결과만)
Reset([Info("01012345678", "가")])
FakeTitle := "상담 - Salesforce", FakeScan.soft := { r: 2, why: "", reservePressed: false, dial: true }
ProcessFirstChromeData()
Check("0.13.1 발신중(r 2·dial) -> 결과 '넘김 - 발신중이라 연락처 카드 번호로 고객정보 추출' · Shift+F1 길(카드 '전화번호1' 번호로 HUD·조회) · 콜대기 안 검"
    , (Runs.Length ? Runs[1] : "") "|" CurrentPhoneNumber "|" LogHas("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회") "|" IsWaitingCall, "넘김 - 발신중이라 연락처 카드 번호로 고객정보 추출|01055556666|1|0")
Reset([Info("01012345678", "가")])
FakeTitle := "CSMS - 고객 통합 관리", FakeScan.soft := { r: 2, why: "", reservePressed: false, dial: true }
FakeScan.csms := CsmsBox("계약자연락처", "01098765432"), InputVal := "01098765432"   ; (CSMS 화면 흉내 - 18절과 같음)
ProcessFirstChromeData()
FakeScan.csms := 0
Check("  발신중 + CSMS 화면이 앞 -> Shift+F1처럼 화면의 CSMS 결과만 읽음 (인입번호·카드 읽기 없음)", LogHas("F1   Shift+F1 -> CSMS 화면이 앞 - 화면의 CSMS 결과만 읽음 (조회 안 함 · 인입 줄 그대로)") "|" FakeScan.i, "1|0")
Reset([Info("01012345678", "가")])
FakeTitle := "상담 - Salesforce", FakeScan.soft := { r: 2, why: "", reservePressed: false }
ProcessFirstChromeData()
Check("  (대조) 통화중(r 2·dial 없음) -> '넘김 - 이미 통화중이라 고객정보 추출로' · 인입번호 길 (카드 번호 아님)", (Runs.Length ? Runs[1] : "") "|" CurrentPhoneNumber "|" LogHas("연락처 카드 '전화번호1' 번호로"), "넘김 - 이미 통화중이라 고객정보 추출로|01012345678|0")
; 0.15.0 업무예약·콜대기 구간 끔 -> 소프트폰을 읽고 누르는 함수(SoftphoneReserveAndCallWait)를 부르지 않고 콜대기 감시만 / 이미 통화중이면 상태 칸만 읽고 바로 고객정보 추출
Reset([Info("01012345678", "가")])
OptCurrent := Map("구간_F1_콜대기", false), FakeScan.softN := 0, InCallRet := 0, InCallCell := "대기", WatcherNotice := "x"
ProcessFirstChromeData()
Check("0.15.0 업무예약·콜대기 끔 -> 누르는 함수 0번 · 감시 시작(안내 앞말 없음) · 결과 완료 · 로그"
    , FakeScan.softN "|" IsWaitingCall "|" WatcherNotice "|" (Runs.Length ? Runs[1] : "") "|" LogHas("F1   구간 꺼짐 - 업무예약·콜대기 누르기 건너뜀 (누르지 않고 통화만 기다림)"), "0|1||완료|1")
StopSoftphoneCallWatcher()
Reset([Info("01012345678", "가")])
InCallRet := 1, InCallCell := "통화중", FakeScan.softN := 0
ProcessFirstChromeData()
Check("  이미 통화중 -> 누르지 않고 '넘김 - 이미 통화중이라 고객정보 추출로' · 인입번호 길 · 감시 안 켬", FakeScan.softN "|" (Runs.Length ? Runs[1] : "") "|" CurrentPhoneNumber "|" IsWaitingCall
    , "0|넘김 - 이미 통화중이라 고객정보 추출로|01012345678|0")
InCallRet := 0, InCallCell := "", OptCurrent := Map()
FakeTitle := "CSMS - 콜센터"   ; (이 절은 예전처럼 CSMS 제목)
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)

Out("6) CallWaitEsc (Q1 답 나)")
IsWaitingCall := true, CallDeferPending := false, CallWaitEscTick := 0, Tips := []
Check("Esc 1번 -> 취소 안 함", CallWaitEsc(1000), 0)
Check("  0.6.0 UI/UX T7: Esc 한 번 안내는 2초 (뒤에 콜대기 바탕 안내가 되살아남 - 'F1: 기록'은 그 안내에)", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : ""), "ℹ️ [F1] 0.5초 안에 Esc 한 번 더 = 콜대기 취소|2000")
Check("0.3초 뒤 2번째 -> 취소", CallWaitEsc(1300), 1)
Check("  감시 꺼짐", IsWaitingCall, 0)
IsWaitingCall := true, CallDeferPending := true, CallWaitEscTick := 0
CallWaitEsc(2000)
Check("미룬 통화 있음: 2번째 Esc도 취소 안 함", CallWaitEsc(2100), 0)
Check("  감시 그대로", IsWaitingCall, 1)
Check("  안내 문구 (7.4.0 한 줄)", Tips[Tips.Length].msg, "ℹ️ [F1] 미룬 통화 있음 - 취소 안 함 (창을 닫으면 기록)")
IsWaitingCall := false, CallDeferPending := false

Out("7) WatchSoftphoneCall 소프트폰 못 찾음 (#84 단순안)")
IsWaitingCall := true, CallWaitSoftMissing := false, Tips := [], Logs := []
SoftHwndRet := 0
WatchSoftphoneCall()
WatchSoftphoneCall()
WatchSoftphoneCall()
Check("못 찾음 경고 1번", Tips.Length, 1)
Check("  4초 툴팁", Tips[1].ms, 4000)
Check("  로그 1줄", Logs.Length, 1)
Check("  감시는 계속", IsWaitingCall, 1)
SoftHwndRet := 7, InCallRet := 0, InCallStatus := "대기"
WatchSoftphoneCall()
Check("다시 찾음 로그", InStr(Logs[Logs.Length], "다시 찾음") ? 1 : 0, 1)
Check("  다시 찾아도 툴팁 없음 (콜대기 안내는 경고가 끝나면 바탕 안내가 되살림 - 0.13.3 되살리기 판정을 뺌)", Tips.Length, 1)
Check("  '대기' 봄", CallWaitSawWait, 1)
WatchSoftphoneCall()
Check("  찾은 상태가 이어지면 안내 다시 안 띄움", Tips.Length, 1)
Check("  감시는 계속", IsWaitingCall, 1)
InCallStatus := "후처리"
WatchSoftphoneCall()
WatchSoftphoneCall()
Check("'후처리' 2번 -> 감시 끝", IsWaitingCall, 0)
SetTimer(WatchSoftphoneCall, 0)
; 0.6.0 사용자 선택 H1-3 (2026-11-07): 미룬 통화(CallDeferPending)가 끝나면 1회 기록 없이 콜대기 끝 (예전: 지금 화면으로 1회 기록)
;  - 고친 부분 점검 A1·B1·C1: 열린 창이 닫혔고 통화중 아님(0)이면 '후처리'를 못 봐도('대기'를 못 본 콜대기·'대기'로 돌아감) 미룬 표시를 지우고 끝냄
H13Ended(sawWait, status, inCall := 0) {   ; 미룬 통화 + 열린 창 없음에서 감시 1틱 -> '감시 중|미룬 표시|작업 수|새 로그 줄'
    global
    IsWaitingCall := true, CallWaitSoftMissing := false, CallWaitSawWait := sawWait, CallWaitAfterCnt := 0
    CallDeferPending := true, PopupManager.Busy := false, PopupManager.IsOpen := false, IsConfirming := false, Tips := [], Logs := [], Stops := [], Runs := []
    SoftHwndRet := 7, InCallRet := inCall, InCallStatus := status
    WatchSoftphoneCall()
    SetTimer(WatchSoftphoneCall, 0)
    return IsWaitingCall "|" CallDeferPending "|" (Runs.Length + Stops.Length) "|" LogHas("F1   미룬 통화가 끝남 -> 기록 없이 콜대기 끝")
}
Check("H1-3 미룬 통화가 끝남('후처리') + 열린 창 없음 -> 기록 없이 1틱에 콜대기 끝·미룬 표시 지움·새 로그 줄", H13Ended(true, "후처리"), "0|0|0|1")
Check("  툴팁 '콜대기 끝 (미룬 통화가 끝남 - 기록 안 함)' / 옛 '미뤘던 통화가 그 사이 끝남' 로그 없음", (Tips.Length ? Tips[Tips.Length].msg : "") "|" LogHas("미뤘던 통화가 그 사이 끝남"), "❌ [F1] 콜대기 끝 (미룬 통화가 끝남 - 기록 안 함)|0")
Check("H1-3 '대기'를 못 본 콜대기(sawWait 거짓) + 미룬 통화 끝남 -> 콜대기 끝·미룬 표시 거짓 (점검 A1·C1)", H13Ended(false, "후처리"), "0|0|0|1")
Check("H1-3 상태가 '대기'로 돌아감 + 미룬 통화 끝남 -> 콜대기 끝 (점검 B1)", H13Ended(true, "대기"), "0|0|0|1")
Check("  (대조) 통화중 판정 불가(-1) -> 기다림 (감시 계속·미룬 표시 그대로)", H13Ended(false, "", -1), "1|1|0|0")
IsWaitingCall := true, CallDeferPending := true, CallWaitEscTick := 0
CallWaitEsc(1000), r1 := CallWaitEsc(1100)
Check("  (대조) 미룬 통화가 아직 있는 동안 Esc 두 번 -> 그대로 막음 (#96)", r1 "|" IsWaitingCall, "0|1")
IsWaitingCall := false, CallDeferPending := false
Reset([Info("01011112222", "가", "렌탈")])
IsWaitingCall := true, CallWaitSawWait := true, CallWaitAfterCnt := 0, CallDeferPending := true, PopupManager.Busy := true
SoftHwndRet := 7, InCallRet := 1, InCallStatus := "통화중"
WatchSoftphoneCall()
Check("H1-3 (가) 미루기 그대로: 통화중 + 열린 창 -> 기록하지 않고 감시 계속", IsWaitingCall "|" (Runs.Length + Stops.Length), "1|0")
PopupManager.Busy := false
WatchSoftphoneCall()
Check("  창이 닫힌 뒤 아직 통화중 -> 지금처럼 기록 (감시 끝·작업 1번)", IsWaitingCall "|" (Runs.Length + Stops.Length), "0|1")
SetTimer(WatchSoftphoneCall, 0)
IsWaitingCall := false, CallDeferPending := false, InCallRet := 0, InCallStatus := "대기"

Out("8) StalePhoneRecheckTick 끝 = 멈춤 도우미 (run)")
Stops := []
StaleRecheck := { active: true, hwnd: 1, startTick: A_TickCount - 31000, checks: 0, kind: "samePhone", sec: 10 }   ; (7.4.0: shownPhone 뺌)
IsMacroRunning := false, IsConfirming := true   ; 안내창이 떠 있음
StalePhoneRecheckTick()
Check("안내창 중에는 양보 (점검 A3) - 멈춤 안 부름", Stops.Length, 0)
Check("  양보한 주기도 셈", StaleRecheck.checks, 1)
Check("  재확인은 그대로", StaleRecheck.active, 1)
IsConfirming := false
StalePhoneRecheckTick()
Check("재확인 끝 -> StopMacro(run)", Stops.Length ? Stops[1].opt.run : "", "F1 직전 고객 화면 재확인")
Check("  이유 (번호 없음)", Stops[1].reason, "재확인 10초 동안 화면이 직전 고객 번호 그대로")
Check("  7.4.0 화면 안내 문구(tip) 없음 (멈춤 툴팁 한 줄은 멈춤 도우미)", Stops[1].opt.HasOwnProp("tip"), 0)
Check("  7.4.0 점검 wrap-1: 할 일(TODO 로그) '같은 고객 재인입이면 F1'", OptGet(Stops[1].opt, "todo", ""), "같은 고객 재인입이면 F1")
Check("  7.8.0 이미 끝난 일 'HUD에 넣지 않음' (예전 '업무.txt에 기록하지 않았습니다')", OptGet(Stops[1].opt, "done", ""), "고객정보를 HUD에 넣지 않았습니다")
Check("  재확인 꺼짐", StaleRecheck.active, 0)
SetTimer(StalePhoneRecheckTick, 0)
StaleRecheckSec := 3
Tips := []
StartStalePhoneRecheck(1, "noPhone")
Check("재확인초 3 담음", StaleRecheck.sec, 3)
Check("  안내 '약 3초'", InStr(Tips[1].msg, "약 3초") ? 1 : 0, 1)
Check("  7.4.0 안내 한 줄 (직전 고객 번호 없음)", Tips[1].msg "|" StaleRecheck.kind "|" StaleRecheck.HasOwnProp("shownPhone"), "📞 [F1] 새 번호 기다림 약 3초 (F1: 기록 / Esc: 취소)|noPhone|0")   ; (0.6.0 기호 ⏳ -> 📞)
Check("  0.6.0 UI/UX T1: 재확인 안내는 바탕 안내 'recheck' / 재확인 끝 -> 비움", Tips[1].bg "|" TipBg.recheck "|" (StopStalePhoneRecheck(), TipBg.recheck), "recheck|📞 [F1] 새 번호 기다림 약 3초 (F1: 기록 / Esc: 취소)|")
StopStalePhoneRecheck()
Tips := []
StartStalePhoneRecheck(1, "samePhone")
Check("  7.4.0 점검 sweep-2: 같은 번호면 'F1: 다시 기록' (번호 없음·계속 떠 있음 / 0.6.0 '화면이 직전 고객 번호')", (Tips.Length ? Tips[1].msg "|" Tips[1].ms : ""), "📞 [F1] 화면이 직전 고객 번호 (F1: 다시 기록 / Esc: 취소)|0")
StopStalePhoneRecheck()

Out("8b) 0.12.0 재확인 좁힌 읽기 (사용자 2026-11-10 '모니터링 범위를 좁혀서' - 조사 w-3 A): 틱마다 인입번호만 보고, 새 번호가 보인 틱에만 전체 읽기")
RcSetup(incFn) {
    global
    Reset([Info("01099998888", "새고객", "렌탈")])
    StaleRecheck := { active: true, hwnd: 1, startTick: A_TickCount, checks: 0, kind: "noPhone", sec: 10 }
    IsMacroRunning := false, IsConfirming := false, FakeIdle := 5000, InCallRet := 1, SoftHwndRet := 7, WinExistRet := true
    LastRecordedPhone := "01011112222", CallWaitBasePhone := ""
    FakeScan.incN := 0, FakeScan.incFn := incFn
}
RcSetup((n) => { ok: true, phone: "" })
StalePhoneRecheckTick()
Check("번호가 아직 안 보임 -> 전체 읽기 안 함 · 재확인 그대로", FakeScan.incN "|" FakeScan.i "|" StaleRecheck.active, "1|0|1")
RcSetup((n) => { ok: false, phone: "" })
StalePhoneRecheckTick()
Check("좁힌 읽기 실패 -> 전체 읽기 안 함 · 재확인 그대로 (예전 전체 읽기 실패와 같음 - 다음 틱)", FakeScan.i "|" StaleRecheck.active, "0|1")
RcSetup((n) => { ok: true, phone: "01011112222" })
StalePhoneRecheckTick()
Check("직전 고객 번호 그대로 -> 전체 읽기 안 함", FakeScan.i "|" StaleRecheck.active, "0|1")
RcSetup((n) => { ok: true, phone: "01099998888" })
StalePhoneRecheckTick()
rcI1 := FakeScan.i
Check("새 번호 -> 전체 읽기 -> 그 결과로 기록 (재확인 끝 · 번호)", (rcI1 >= 1 ? 1 : 0) "|" StaleRecheck.active "|" CurrentPhoneNumber, "1|0|01099998888")
RcSetup((n) => { ok: true, phone: "01099998888", full: Info("01099998888", "새고객", "렌탈") })
StalePhoneRecheckTick()
Check("0.13.0 견주기를 빼며 결과의 전체 읽기 칸(full)은 보지 않음 -> 새 번호 틱은 늘 전체 읽기를 한 번 더 함 (예전: 견주기가 읽어 둔 것을 씀)", (FakeScan.i == rcI1 ? 1 : 0) "|" StaleRecheck.active "|" CurrentPhoneNumber, "1|0|01099998888")
Reset([Info("01011112222", "앞고객", "렌탈")])
StaleRecheck := { active: true, hwnd: 1, startTick: A_TickCount, checks: 0, kind: "samePhone", sec: 10 }, LastRecordedPhone := "01011112222"
FakeScan.incN := 0, FakeScan.incFn := (n) => { ok: true, phone: "01099998888" }
StalePhoneRecheckTick()
Check("새 번호를 봤는데 전체 읽기 때 다시 직전 고객 번호 -> 이 틱은 넘김 (재확인 그대로 - 다음 틱)", (FakeScan.i >= 1 ? 1 : 0) "|" StaleRecheck.active, "1|1")
RcSetup(0)
StalePhoneRecheckTick()
Check("좁힌 조건을 못 씀(0) -> 예전처럼 틱마다 전체 읽기 -> 새 번호 기록", (FakeScan.i >= 1 ? 1 : 0) "|" FakeScan.incN "|" StaleRecheck.active, "1|1|0")
SetTimer(StalePhoneRecheckTick, 0), StopStalePhoneRecheck(), FakeScan.incFn := 0, InCallRet := 0

Out("8c) 0.13.0 소프트폰 상태 감시 (HK 켜진 동안 늘) · 통화 끝 알림음 (사용자 2026-11-11 '통화중→후처리만' · 'Speech Off.wav' · '켜기 + 소리 고르기')")
; 틱마다 가짜 IsSoftphoneInCall이 돌려줄 칸 글 (판정은 실제 규칙과 같게 - t3 SC가 실제 판정) / "?" = 못 읽음(-1, 칸 글 "")
SwTicks(seq) {
    global InCallCell, InCallRet, InCallStatus
    for t in seq {
        InCallCell := (t == "?") ? "" : t
        InCallRet := (t == "통화중" || t == "발신중") ? 1 : (t == "?") ? -1 : 0
        InCallStatus := (t == "대기" || t == "후처리") ? t : ""
        WatchSoftphoneCall()
    }
}
SwReset() {
    global
    IsWaitingCall := false, IsMacroRunning := false, IsConfirming := false, SoftHwndRet := 7, SoftEndAlarmOn := true, SoftEndSound := "Speech Off.wav"
    SoftLastCell := "", Sounds := [], Logs := [], Tips := [], Runs := [], Stops := [], InCallN := 0, MediaHas := true, FakeScan.softKnown := true
    CallWaitSoftMissing := false, CallDeferPending := false, PopupManager.Busy := false, PopupManager.IsOpen := false
    SoftphoneChromeHwnd := 7, WinExistRet := true   ; (점검 S4: 콜대기 밖 감시는 살아 있는 등록 창만 - SoftphoneChromeHwnd·WinExist)
}
LogN(s) {   ; 그 글이 든 로그 줄 수
    global Logs
    n := 0
    for l in Logs
        if InStr(l, s)
            n += 1
    return n
}
SwReset()
SwTicks(["대기", "통화중", "통화중", "후처리", "후처리", "대기"])
Check("콜대기 밖에서도 틱마다 읽음 · 통화중 -> 후처리에 알림음 한 번 (Windows\Media\Speech Off.wav - 기다리지 않음) · 로그 한 줄 · 콜대기·기록·안내 없음"
    , InCallN "|" Sounds.Length "|" (Sounds.Length ? Sounds[1] : "") "|" LogHas("SOFT 통화 끝 ('통화중' -> '후처리') - 알림음") "|" IsWaitingCall "|" (Runs.Length + Stops.Length) "|" Tips.Length
    , "6|1|play:" A_WinDir "\Media\Speech Off.wav|1|0|0|0")
SwReset()
SwTicks(["대기", "발신중", "후처리", "대기", "후처리"])
Check("발신중 -> 후처리·대기 -> 후처리는 울리지 않음 (사용자 '통화중→후처리만')", Sounds.Length, 0)
SwReset()
SwTicks(["통화중"])
IsMacroRunning := true
SwTicks(["후처리", "후처리"])
n1 := InCallN "|" Sounds.Length
IsMacroRunning := false
SwTicks(["후처리"])
Check("작업 중 틱은 건너뜀(읽지 않음) -> 작업이 끝난 뒤 첫 틱에 알림 (직전 값 '통화중'이 남음)", n1 "|" InCallN "|" Sounds.Length, "1|0|2|1")
SwReset()
SwTicks(["통화중", "?", "?", "후처리"])
Check("못 읽은 틱(판정 불가)은 직전 값을 바꾸지 않음 -> 통화중 · 못 읽음 · 후처리에 알림", Sounds.Length, 1)
SwReset()
SwTicks(["통화중", "교육", "후처리"])
Check("그 밖 글(교육)이 끼면 직전 값이 바뀌어 울리지 않음", Sounds.Length, 0)
SwReset()
SwTicks(["통화중"])
SoftEndAlarmOn := false
SwTicks(["후처리", "후처리"])
n2 := InCallN "|" Sounds.Length "|" SoftLastCell
SoftEndAlarmOn := true
SwTicks(["후처리"])
Check("[옵션] 통화끝알림음 끄기: 콜대기 밖에서는 읽지 않음·소리 없음·직전 값 비움 -> 다시 켜도 옛 '통화중'으로 울리지 않음", n2 "|" Sounds.Length, "1|0||0")
SwReset()
IsWaitingCall := true, CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitSoftMissing := false, CallDeferPending := false
SoftEndAlarmOn := false
SwTicks(["대기", "후처리"])
Check("알림 끔이어도 콜대기 중에는 지금처럼 읽음 (소리 없음 · '대기 -> 후처리' 1번은 콜대기 그대로)", InCallN "|" Sounds.Length "|" IsWaitingCall, "2|0|1")
SwTicks(["후처리"])
Check("  '후처리' 연달아 2번 -> 콜대기 끝 (예전 그대로)", IsWaitingCall, 0)
SwReset()
SoftphoneChromeHwnd := 0, SoftHwndRet := 7   ; (등록이 비었고 자동 등록할 후보 창은 있음 - GetSoftphoneChromeHwnd는 7)
SwTicks(["통화중", "후처리"])
Check("콜대기 밖 + 소프트폰 등록이 비었음 -> 그 틱은 건너뜀 (자동 등록 안 함 - 점검 S4 · 읽기·경고·툴팁 없음) · 3차 점검 R2: 로그는 그 실행에서 처음 한 번만 한 줄", InCallN "|" Tips.Length "|" Logs.Length "|" LogN("SOFT 소프트폰 창이 등록돼 있지 않아 통화 끝 알림음 감시를 쉼 (HK를 켤 때 저절로 / F1 한 번 / Alt+Q [F2]로 등록)") "|" Sounds.Length, "0|0|1|1|0")
SwReset()
WinExistRet := false
SwTicks(["통화중", "후처리"])
Check("  등록 창이 닫힘(WinExist 거짓) -> 그 틱은 건너뜀 (읽기 없음 · 등록 없음 로그는 이미 한 번 남겨 다시 안 남김)", InCallN "|" Logs.Length "|" Sounds.Length, "0|0|0")
SwReset()
SoftHwndRet := 0
SwTicks(["통화중", "후처리"])
Check("  (대조) 콜대기 밖에서는 자동 등록 길(GetSoftphoneChromeHwnd)을 쓰지 않음 - 등록 창이 살아 있으면 그대로 읽고 알림", InCallN "|" Sounds.Length, "2|1")
SwReset()
FakeScan.softKnown := false
SwTicks(["대기"]), n3 := InCallN
SwTicks(["대기"]), n4 := InCallN
IsWaitingCall := true, CallWaitSawWait := false, CallWaitAfterCnt := 0, CallDeferPending := false
SwTicks(["대기", "대기"]), n5 := InCallN
IsWaitingCall := false
Check("상태 칸을 아직 못 찾음: 콜대기 밖 찾기는 2초에 한 번 (바로 다음 틱은 건너뜀) / 콜대기 중에는 틱마다", n3 "|" n4 "|" n5, "1|1|3")
FakeScan.softKnown := true
SwReset()
MediaHas := false
SwTicks(["통화중", "후처리", "통화중", "후처리"])
Check("소리 파일이 없음(다른 PC의 ini 등) -> 짧은 삑 두 번 · '파일 없음' 로그는 처음 한 번만", JoinArr(Sounds) "|" LogN("SOFT 알림 소리 파일 없음·못 냄 (Speech Off.wav) - 짧은 삑 두 번으로 대신") "|" LogN("SOFT 통화 끝"), "beep beep beep beep|1|2")
SwReset()
SoftEndSound := "Windows Ding.wav"
SwTicks(["통화중", "후처리"])
Check("고른 소리 이름 ([옵션] 통화끝소리 - Windows\Media에서 찾음)", Sounds.Length ? Sounds[1] : "", "play:" A_WinDir "\Media\Windows Ding.wav")
Check("통화 끝 판정 (순수)", SoftEndAlarmDue("통화중", "후처리") "|" SoftEndAlarmDue("발신중", "후처리") "|" SoftEndAlarmDue("대기", "후처리") "|" SoftEndAlarmDue("", "후처리") "|" SoftEndAlarmDue("통화중", "대기"), "1|0|0|0|0")
Reset([Info("01011112222", "가", "렌탈")])
IsWaitingCall := true, IsMacroRunning := false, CallWaitSawWait := true, CallWaitAfterCnt := 0, CallDeferPending := false, PopupManager.Busy := false, PopupManager.IsOpen := false, SoftHwndRet := 7, InCallN := 0
FakeTitle := "상담 - Salesforce", CallWaitDial := false
SwTicks(["대기", "발신중"])
Check("콜대기 중 '발신중' -> 통화로 보고 기록 (사용자 '발신중 = 바로 통화로 봄' - 감시 끝·작업 1번) · 0.13.1 Shift+F1 길 (카드 번호 - 사용자 '연락처 카드 번호 (Shift+F1처럼)') · 로그"
    , IsWaitingCall "|" (Runs.Length + Stops.Length) "|" InCallN "|" CurrentPhoneNumber "|" LogHas("F1   콜대기 중 발신중으로 잡힘 -> 연락처 카드 번호로 고객정보 추출") "|" LogHas("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회"), "0|1|2|01055556666|1|1")
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)
; 0.13.1 대조·미룸·CSMS 화면 (같은 고객에게 다시 건 경우 - 업무 PC 0.13.0 로그 16:01:20 꼴: 화면 인입번호 = 직전 고객 번호)
CallSetup(busy := false) {
    global
    Reset([Info("01099990000", "가", "렌탈")])
    LastRecordedPhone := "01099990000", FakeTitle := "상담 - Salesforce"
    IsWaitingCall := true, IsMacroRunning := false, CallWaitSawWait := true, CallWaitAfterCnt := 0, CallDeferPending := false, CallDeferNoticed := false
    PopupManager.Busy := busy, PopupManager.IsOpen := false, SoftHwndRet := 7, CallWaitDial := false, InCallN := 0
}
CallSetup()
SwTicks(["통화중"])
Check("  (대조) 통화중으로 잡힘 -> 지금 그대로 인바운드 자동 기록 (직전 고객 번호 -> 백그라운드 재확인) · 카드 길 아님"
    , StaleRecheck.active "|" (Runs.Length ? Runs[Runs.Length] : "") "|" LogHas("발신중으로 잡힘") "|" LogHas("연락처 카드 '전화번호1' 번호로"), "1|넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)|0|0")
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)
CallSetup(true)
SwTicks(["발신중"])
d7 := CallDeferPending "|" IsWaitingCall
PopupManager.Busy := false
SwTicks(["통화중"])
Check("  미룸(열린 창) 중 발신중으로 잡힘 -> 창이 닫힌 뒤 '통화중'이 됐어도 카드 길로 기록 (미룸은 그대로) · 재확인 없음"
    , d7 "|" CurrentPhoneNumber "|" StaleRecheck.active "|" IsWaitingCall, "1|1|01055556666|0|0")
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)
CallSetup()
FakeTitle := "CSMS - 고객 통합 관리", FakeScan.csms := CsmsBox("계약자연락처", "01098765432"), InputVal := "01098765432"
SwTicks(["발신중"])
FakeScan.csms := 0
Check("  발신중으로 잡힘 + CSMS 화면이 앞 -> Shift+F1처럼 화면의 CSMS 결과만 읽음 · 감시 끝 (다시 잡지 않음)"
    , LogHas("F1   Shift+F1 -> CSMS 화면이 앞 - 화면의 CSMS 결과만 읽음 (조회 안 함 · 인입 줄 그대로)") "|" IsWaitingCall "|" FakeScan.i, "1|0|0")
CallWaitDial := false, CallDeferPending := false, PopupManager.Busy := false, FakeTitle := "CSMS - 콜센터"   ; (앞 절들의 제목으로 되돌림 - 뒤 시험이 CSMS 제목에서 시작)
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)
SwReset()
SetTimer(WatchSoftphoneCall, 0)
SoftphoneChromeHwnd := 0   ; (뒤 시험은 등록 없음에서 시작)

Out("9) SoftReservePlan (#36·#36b) - 실제 블록")

Check("체크 칸 없음·글자만", SoftReservePlan(false, true, -1), "'업무예약' 체크 칸이 없고 글자만 보임")
Check("업무예약 없음", SoftReservePlan(false, false, -1), "'업무예약'을 찾지 못함")
Check("이미 체크", SoftReservePlan(true, true, 1), "pass")
Check("꺼짐 -> 누름", SoftReservePlan(true, false, 0), "press")
Check("판정 불가 -> 멈춤", SoftReservePlan(true, true, -1), "'업무예약' 체크 상태를 읽지 못함")
Check("혼합 -> 멈춤", SoftReservePlan(true, true, 2), "'업무예약' 체크 상태가 애매함 (2)")

Out("10) RecheckDone - 실제 블록")
V6RecheckDone(el, checks) => ((el > 10000 && checks >= 12) || el > 30000)
diff := 0
Loop 71 {
    el := (A_Index - 1) * 500
    Loop 71 {
        c := A_Index - 1
        if (RecheckDone(el, c, 10) != V6RecheckDone(el, c))
            diff++
    }
}
Check("재확인초 10 = v6 기준 (0~35초·0~70회)", diff, 0)
Check("재확인초 3: 3초+4회", RecheckDone(3500, 4, 3), 1)
Check("재확인초 3: 9초 넘으면 끝", RecheckDone(9500, 0, 3), 1)
Check("재확인초 30: 30초+35회는 아직", RecheckDone(30500, 35, 30), 0)

Out("11) CsmsSearchPhone D1 (실제 블록 - 키를 보내기 전 갈래만)")
IsMacroRunning := true, Sent := [], Logs := []
FakeScan.csms := { tab: { cx: 1 }, tabSel: 1, input: { cx: 2 }, button: { cx: 3 }, combo: 0, comboVal: "", opener: 0 }
FocusRet := false, FocusName := ""
note := ""
r := CsmsSearchPhone(1, "01011112222", &note)
Check("커서 못 읽음 -> 이유 (판정 불가)", r, "입력칸 커서를 읽지 못해(판정 불가) 입력하지 않음")
Check("  키 하나도 안 보냄", Sent.Length, 0)
Check("  연락처 칸 없음 안내(note)", InStr(note, "바꾸지 못해") ? 1 : 0, 1)
FocusRet := true, FocusName := "다른칸"
r := CsmsSearchPhone(1, "01011112222", &note)
Check("다른 요소 -> 이유", r, "입력칸에 커서가 들어가지 않아 입력하지 않음")
Check("  키 하나도 안 보냄", Sent.Length, 0)
Check("  로그에 이름 대신 길이", InStr(Logs[Logs.Length], "(이름 3자)") ? 1 : 0, 1)
IsMacroRunning := false

Out("12) CsmsSearchPhone 연락처 종류 - 키보드 한 길 (7.0.3, 실제 CsmsSearchPhone·CsmsKeyPick 블록)")
; 가짜 CSMS 화면: 연락처 종류 목록 항목 2개 ('계약자연락처' 위 cy 250 / '실사용자연락처' 아래 cy 282)
;  - 보낸 키(Sent)를 차례로 따라 목록 열림·강조·고른 값을 정함: 닫힌 목록에 ↓ = 열기(강조 openHi) / 열린 목록 ↓·↑ = 강조 이동 / 강조된 채 Enter = 그 값
;  - stuck: 화살표로 강조가 안 움직임 / focusIn: 콤보 칸을 누르면 커서가 그 칸으로 들어감
global KindStart := "", KindOpenHi := -1, KindStuck := false, KindFocusIn := true
KindState() {
    global Sent, KindOpenHi, KindStuck
    names := ["계약자연락처", "실사용자연락처"]
    open := false, hi := -1, picked := ""
    for k in Sent {
        if (k == "{Down}") {
            if (!open)
                open := true, hi := KindOpenHi
            else if (!KindStuck)
                hi := Min(hi + 1, 1)
        } else if (k == "{Up}" && open && !KindStuck) {
            hi := Max(hi - 1, 0)
        } else if (k == "{Enter}" && open) {
            if (hi >= 0)
                picked := names[hi + 1]
            open := false
        }
    }
    return { open: open, hi: hi, picked: picked }
}
KindList(want := "계약자연락처") {   ; (7.3.0: 고를 값 - '실사용자연락처'는 아래 항목 cy 282)
    s := KindState()
    if (!s.open)
        return { opt: 0, any: 0, hi: false, hiY: -1, n: 0 }
    idx := (want == "실사용자연락처") ? 1 : 0
    return { opt: { tag: "opt", cx: 1250, cy: idx ? 282 : 250 }, any: 2, n: 1, hi: (s.hi == idx), hiY: (s.hi == 0) ? 250 : (s.hi == 1) ? 282 : -1 }
}
KindCsms() {
    global KindStart
    p := KindState().picked
    return { tab: { tag: "tab", cx: 1 }, tabSel: 1, input: { tag: "in", cx: 2, ref: 1 }, button: { tag: "btn", cx: 3 }, combo: { tag: "combo", cx: 1250, cy: 230 }
           , comboVal: (p != "") ? p : KindStart }
}
KindClick(t) {
    global FocusName, FocusCt, FocusVal, KindFocusIn, BtnClicks, InputClearOnKind, InputVal, RowClicks, BtnTick, RowTick
    if (t.tag == "row2")   ; 0.5.0 C: 생년월일 있는 아래 고객 줄 이름 칸 (18f)
        RowClicks++, RowTick := A_TickCount
    else if (t.tag == "combo" && KindFocusIn) {
        FocusName := "", FocusCt := 50003, FocusVal := KindCsms().comboVal   ; 커서가 콤보 칸 (값 = 지금 콤보 값)
        if (InputClearOnKind)   ; 7.3.0 시험: 연락처 종류를 바꾸면 입력칸 번호가 지워지는 경우
            InputVal := ""
    } else if (t.tag == "in")
        FocusName := "입력하세요.", FocusCt := 50004, FocusVal := ""
    else if (t.tag == "btn")
        BtnClicks++, BtnTick := A_TickCount   ; (점검 z50-f1: '조회' 누른 시각)
}
; resFn (7.3.0): CSMS 결과 읽기 흉내 (0 = 늘 결과 있음) / 반환에 out (CsmsSearchPhone 결과 묶음)
KindRun(start, openHi := -1, stuck := false, focusIn := true, resFn := 0) {
    global
    KindStart := start, KindOpenHi := openHi, KindStuck := stuck, KindFocusIn := focusIn
    FakeScan.csmsFn := KindCsms, FakeScan.listFn := KindList, ClickHook := KindClick
    FakeScan.resFn := resFn, FakeScan.resN := 0, FakeScan.resModes := [], BtnClicks := 0, InputVal := ""
    IsMacroRunning := true, Sent := [], Logs := [], CsmsClicks := []
    FocusRet := true, FocusName := "다른칸", FocusCt := 50004, FocusVal := "", EchoText := true
    FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
    kindNote := "", kindOut := 0
    r := CsmsSearchPhone(1, "01011112222", &kindNote, &kindOut)
    IsMacroRunning := false
    FakeScan.resFn := 0
    return { r: r, note: kindNote, keys: JoinArr(Sent), clicks: JoinArr(CsmsClicks), picked: KindState().picked, out: kindOut, modes: JoinArr(FakeScan.resModes) }
}
JoinArr(a) {
    s := ""
    for x in a
        s .= (s != "" ? " " : "") x
    return s
}
LogHas(s) {
    global Logs
    for l in Logs
        if InStr(l, s)
            return 1
    return 0
}
; (가) '실사용자연락처' + 목록을 열면 지금 값이 강조됨 -> ↓(열기) ↑(계약자 강조 확인) Enter -> 바뀜 -> 번호 입력·조회
k := KindRun("실사용자연락처", 1)
Check("실사용자 -> 키보드로 바꾼 뒤 조회", k.r, "")
Check("  누른 요소: 콤보 칸(커서 넣기) -> 입력칸 -> 조회 (열기 단추·목록 항목은 안 누름)", k.clicks, "combo in btn")
Check("  보낸 키: 열기 ↓ -> 강조 ↑ -> Enter -> ^a·번호", k.keys, "{Down} {Up} {Enter} ^a TEXT")
Check("  고른 값 = 계약자연락처", k.picked, "계약자연락처")
Check("  바꿈 로그 (키보드)", LogHas("F1   CSMS 연락처 종류를 '계약자연락처'로 바꿈 (키보드)"), 1)
Check("  열기 단추·항목 누름 진단 줄 없음", LogHas("열기 단추") + LogHas("항목을 눌렀는데"), 0)
Check("  안내(note) 없음", k.note, "")
; (나) 목록을 열면 강조 없음 -> ↓ 두 번째가 위 항목(계약자) 강조 -> Enter
k := KindRun("실사용자연락처", -1)
Check("강조 없이 열림 -> ↓ 로 계약자 강조 뒤 Enter", k.keys "|" k.picked "|" k.r, "{Down} {Down} {Enter} ^a TEXT|계약자연락처|")
; (다) 이미 '계약자연락처' -> 콤보를 건드리지 않음 (↓·Enter가 반대쪽으로 바꾸지 않게)
k := KindRun("계약자연락처", 1)
Check("이미 계약자 -> 콤보 안 누름·화살표 없음", k.clicks "|" k.keys "|" k.r, "in btn|^a TEXT|")
Check("  바꿈 로그 없음", LogHas("연락처 종류"), 0)
; (라) 화살표로 강조가 안 움직임 -> Enter 안 보냄 -> 지금 종류로 조회 + 안내
k := KindRun("실사용자연락처", 1, true)
Check("강조 못 함 -> Enter 없음", InStr(k.keys, "{Enter}") ? 1 : 0, 0)
Check("  그래도 조회 (사용자 선택)", k.r "|" k.clicks, "|combo in btn")
Check("  안내에 이유", InStr(k.note, "화살표로 강조하지 못함") && InStr(k.note, "실사용자연락처") ? 1 : 0, 1)
Check("  못 바꿈 로그", LogHas("'계약자연락처'로 못 바꿈 -> 지금 종류 '실사용자연락처'로 조회"), 1)
; (마) 콤보 칸에 커서가 안 들어감 -> 키 없이 지금 종류로 조회
k := KindRun("실사용자연락처", 1, false, false)
Check("콤보 커서 안 들어감 -> 화살표·Enter 없이 조회", k.keys "|" k.r, "^a TEXT|")
Check("  안내에 이유", InStr(k.note, "커서가 들어가지 않아 키보드로 고르지 않음") ? 1 : 0, 1)
; 0.13.0 점검 A1 (사용자 '적용 (추천)'): 시작 전 앞 창 확인 - 다른 프로그램이 앞이면 건너뛰고 SafeClick(콤보)의 크롬 다시 앞으로에 맡김 / 다른 크롬 창·HK 창이면 지금처럼 멈춤
WinActiveRet := false, FrontOther := true, RefocusTag := "combo"
k := KindRun("실사용자연락처", 1)
WinActiveRet := true, FrontOther := false, RefocusTag := ""
Check("A1 앞 창이 다른 프로그램 -> 콤보를 눌러(크롬 다시 앞으로) 키보드로 바꾼 뒤 조회", k.r "|" k.clicks "|" k.keys "|" k.picked, "|combo in btn|{Down} {Up} {Enter} ^a TEXT|계약자연락처")
WinActiveRet := false, FrontOther := false
k := KindRun("실사용자연락처", 1)
WinActiveRet := true
Check("A1 (대조) 다른 크롬 창·HK 창이 앞(다른 프로그램 아님) -> 지금처럼 누르지 않고 멈춤 이유", (InStr(k.r, "다른 창·탭이 앞으로 나옴") ? 1 : 0) "|" (InStr(k.clicks, "combo") ? 1 : 0) "|" k.keys, "1|0|")
WinActiveRet := false, FrontOther := true, RefocusTag := ""
k := KindRun("실사용자연락처", 1)
WinActiveRet := true, FrontOther := false
Check("A1 (대조) 다른 프로그램이 앞인데 콤보를 눌러도 크롬이 앞으로 안 옴 -> 키 보내기 전 확인(KeyCheck)이 멈춤 (키 없음)", (InStr(k.r, "다른 창·탭이 앞으로 나옴") ? 1 : 0) "|" k.keys, "1|")
FakeScan.csmsFn := 0, FakeScan.listFn := 0, ClickHook := 0, EchoText := false, FocusCt := 50004, FocusVal := ""

Out("13) CsmsWaitResult - 결과 기다림 (7.3.0, 한도 5초·계약 없음 1.5초·결과 없음 1초(0.19.1 - 7.8.0~0.19.0 0.5초) x 대기배율 0.1 = 0.5초·0.15초·0.1초)")
; preKind: 조회 전 화면 (CsRes 종류 - "other" 앞 고객 결과 / "none" 결과 없음 / "found" 같은 번호) 또는 CsRes 결과 그대로 (점검 csms-1: 서명과 함께 넘김)
WR(fn, preKind, mode := "계약자") {
    global IsMacroRunning
    pre := IsObject(preKind) ? preKind : CsRes(preKind)
    FakeScan.resFn := fn, FakeScan.resN := 0, FakeScan.resModes := [], FakeScan.resTicks := []
    IsMacroRunning := true
    t0 := A_TickCount
    w := CsmsWaitResult(1, "01011112222", mode, pre, pre._sig)
    ms := A_TickCount - t0
    IsMacroRunning := false
    FakeScan.resFn := 0
    return { st: w.state, n: FakeScan.resN, ms: ms, res: w.res, addrOk: w.addrOk, stale: w.stale, t0: t0 }
}
Always(kind, ready := true, con := "", cust := "") => (n) => CsRes(kind, ready, con, cust)
w := WR(Always("found"), "other")
Check("결과 있음 (고객·계약 목록 모두 조회 전과 다름) -> found (읽기 1번)·주소 씀", w.st "/" w.n "/" w.addrOk, "found/1/1")
w := WR(Always("none"), "other")
Check("결과 없음 (조회 전 화면은 결과 없음 아님) -> 첫 읽기는 안 받고 1초(x0.1) 지난 다음 읽기에 none (0.19.1 - 7.8.0~0.19.0 0.5초, 예전: 바로)", w.st "/" w.n, "none/2")
w := WR(Always("none"), "none")
Check("조회 전 이미 결과 없음 -> 1.5초(x0.1 = 150ms) 지켜본 뒤 none", (w.st == "none" && w.n >= 2 && w.ms >= 150) ? 1 : 0, 1)
w := WR((n) => CsRes((n >= 2) ? "found" : "none"), "none")
Check("조회 전 이미 결과 없음 + 그 사이 새 결과 -> found", w.st "/" w.n, "found/2")
w := WR(Always("other"), "other")
Check("끝내 못 가림 (다른 고객 결과 그대로) -> '' (5초 x0.1 한도까지)", (w.st == "" && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("fail"), "other")
Check("읽기 실패만 -> ''", w.st, "")
w := WR(Always("found", false), "other")
Check("결과 있음 + 계약 목록 안 그려짐 -> 한도까지 본 뒤 found·주소 빈 값 (addrOk 0)", (w.st == "found" && w.n >= 2 && w.ms >= 500 && !w.addrOk) ? 1 : 0, 1)
w := WR((n) => CsRes("found", n >= 2), "other")
Check("계약 목록이 다음 읽기에 그려짐 -> found (읽기 2번)", w.st "/" w.n "/" w.addrOk, "found/2/1")
w := WR(Always("found"), "other", "실사용자")
Check("mode 그대로 넘김", JoinArr(FakeScan.resModes), "실사용자")
; 점검 csms-1: 조회 전 화면(서명)과 비교
WaitScale := 1.0   ; 0.12.0: 확인 간격 0.5초 - 한도 5초(x 1.0) 안에서 읽기 3번 (x0.1이면 0.5초 한도라 읽기 2번에서 끝남)
w := WR((n) => CsRes("found", true, (n >= 3) ? "" : "old"), "other")
WaitScale := 0.1
Check("계약 목록이 조회 전 그대로(앞 고객 계약)면 기다렸다가 바뀐 뒤 found (읽기 3번)", w.st "/" w.n "/" w.addrOk, "found/3/1")
w := WR(Always("found", true, "old"), "other")
Check("계약 목록이 끝내 조회 전 그대로 -> 한도 뒤 found·주소 빈 값 (앞 고객 주소 안 씀)", (w.st == "found" && !w.addrOk && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("found", true, "", "old"), "other")
Check("점검 fix-5: 번호는 새로 보이나 고객 목록 글자가 조회 전과 같음 -> 한도 뒤 받음 (stale 표시·주소는 계약 규칙대로)", (w.st == "found" && w.stale && w.addrOk && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("found", true, "old", "old"), "other")
Check("  고객·계약 목록 모두 조회 전과 같음 -> 한도 뒤 받음·주소 빈 값", (w.st == "found" && w.stale && !w.addrOk) ? 1 : 0, 1)
w := WR(Always("found", true, "old", "old"), "found")
Check("조회 전에도 그 번호가 보임(같은 고객 다시 조회) -> 화면이 그대로여도 found (0.18.1: 계약 목록이 두 번 같게 읽혀야 - 읽기 2번)", w.st "/" w.n "/" w.addrOk, "found/2/1")
; 0.18.1 (업무 PC 2026-11-16 09:57·09:59 '주소 0자 · 계약번호 못 읽음'): 같은 고객 다시 조회 - '조회' 뒤 계약 목록이 비었다 다시 그려지는 사이에 받지 않음
w := WR((n) => CsRes("found", n >= 3, "old", "old"), "found")
Check("0.18.1 같은 고객 다시 조회 + 계약 목록이 셋째 읽기에 그려짐 -> 넷째 읽기(두 번 같음)에 found·주소 씀", w.st "/" w.n "/" w.addrOk "/" (w.res.addr != "" ? 1 : 0), "found/4/1/1")
w := WR((n) => CsRes("found", true, (n == 1) ? "half" : "old", "old"), "found")
Check("0.18.1 같은 고객 다시 조회 + 계약 목록이 그려지는 중(첫 읽기와 둘째 글이 다름) -> 같은 글이 두 번 읽힌 셋째에 found", w.st "/" w.n "/" w.addrOk, "found/3/1")
w := WR(Always("found", false, "old", "old"), "found")
Check("0.18.1 같은 고객 다시 조회 + 계약 목록이 끝내 안 그려짐 -> 한도 뒤 found·주소 빈 값 (빈 주소를 결과로 넣지 않음)", (w.st == "found" && !w.addrOk && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("found", true, "none"), "other")
Check("계약 목록 '조회결과가 없습니다' -> 1.5초(x0.1) 그대로일 때 계약 없음 -> found·주소 빈 값", (w.st == "found" && w.addrOk && w.res.addr == "" && w.n >= 2 && w.ms >= 150) ? 1 : 0, 1)
w := WR((n) => CsRes("found", true, (n == 1) ? "none" : ""), "other")
Check("계약 목록이 잠깐 비었다가 그려짐 -> 그려진 것으로 found (읽기 2번)", w.st "/" w.n "/" w.addrOk, "found/2/1")
w := WR(Always("found"), CsRes("fail"))
Check("조회 전 읽기 실패 -> 서명 비교 없이 found", w.st "/" w.n, "found/1")
; 점검 recmenu-2: 대기배율 1.0으로 '결과 없음은 조회 뒤 0.5초 지켜봄'(7.8.0 - 예전: 조회 전이 결과 없음일 때만 1.5초)을 실제 시간으로
WaitScale := 1.0
w := WR(Always("none"), "none")
Check("[1.0배] 조회 전 이미 결과 없음 -> 0.5초 전 읽기들은 정하지 않고 0.5초 뒤 none (1.5초 기다리지 않음)", (w.st == "none" && FakeScan.resTicks[1] - w.t0 < 500 && w.n >= 2 && w.ms >= 500 && w.ms < 1500) ? 1 : 0, 1)
w := WR((n) => CsRes((A_TickCount - FakeScan.resTicks[1] >= 200) ? "found" : "none"), "none")   ; 0.18.0: 확인 간격 0.15초로 되돌림 - 첫 읽기 0.2초 뒤부터 새 결과 (0.12.0~0.17.1 0.5초 간격이면 약 0.5초에 받음)
Check("[1.0배] 1초(조회 전 결과 없음) 안에 새 결과가 보이면 결과 있음 (그 전의 결과 없음은 안 받음 - 0.18.0: 0.15초 간격이라 약 0.3초에 받음)", (w.st == "found" && w.n >= 2 && w.ms < 450) ? 1 : 0, 1)
w := WR(Always("none"), "other")
Check("[1.0배] 조회 전 결과 없음이 아니어도 결과 없음은 1초 지나야 받음 (0.19.1 사용자 2026-11-18 '1초' - 7.8.0~0.19.0 0.5초 / 계약자 결과가 나오기 전에 실사용자로 넘어가지 않게)", (w.st == "none" && w.n >= 2 && w.ms >= 1000 && w.ms < 1500) ? 1 : 0, 1)
w := WR((n) => CsRes((A_TickCount - FakeScan.resTicks[1] >= 700) ? "found" : "none"), "other")
Check("[1.0배] 0.19.1 조회 전 결과 있음 + 0.7초에 계약자 결과가 그려짐 -> 결과 있음 (0.19.0까지는 0.5초에 결과 없음으로 받아 실사용자로 넘어감)", (w.st == "found" && w.ms >= 700 && w.ms < 1000) ? 1 : 0, 1)
; 점검 fix-1: 묶음이 먼저 B 번호 -> 고객 목록 1.6초 -> 계약 목록 2.0초에 바뀜 (조회 전 앞 고객은 '계약 없음')
;  - '계약 없음' 1.5초를 고객 목록이 바뀐 뒤부터 세야 B 계약이 그려진 뒤 주소를 읽음 (예전: 1.6초에 '계약 없음'으로 받아 주소 빈 값)
LateB(n) {
    el := A_TickCount - FakeScan.resTicks[1]
    return CsRes("found", true, (el >= 2000) ? "" : "none", (el >= 1600) ? "" : "old")
}
w := WR(LateB, CsRes("other", true, "none"))
Check("[1.0배] 묶음 B·고객 1.6초·계약 2.0초 -> B 계약이 그려진 뒤 받음 (주소 = B 주소)", (w.st == "found" && w.addrOk && w.res.addr == "서울 A동" && w.ms >= 2000) ? 1 : 0, 1)
; 점검 fix-3: 조회 전 읽기 실패 -> 0.5초 x 대기배율 동안 0.1초마다 다시 읽음
PR(fn) {
    global IsMacroRunning, Logs
    FakeScan.resFn := fn, FakeScan.resN := 0, Logs := []
    IsMacroRunning := true
    ps := 0
    p := CsmsPreRead(1, "01011112222", "계약자연락처", &ps)
    IsMacroRunning := false
    FakeScan.resFn := 0
    return { ok: IsObject(p) && p.ok, n: FakeScan.resN, sig: ps }
}
p := PR((n) => CsRes((n <= 2) ? "fail" : "other"))
Check("[1.0배] 조회 전 읽기 2번 실패 -> 다시 읽어 3번째에 받음 (서명 있음·로그 없음)", (p.ok && p.n == 3 && IsObject(p.sig) && !LogHas("조회 전 결과 표를 읽지 못함")) ? 1 : 0, 1)
p := PR(Always("other"))
Check("  평소는 첫 읽기로 끝 (1번)", p.ok "|" p.n, "1|1")
p := PR(Always("fail"))
Check("  끝내 실패 -> 로그 한 줄 + 서명 없음 (비교 없이 받는 예비 규칙)", (!p.ok && p.n >= 5 && p.sig == 0 && LogHas("F1   CSMS 조회 전 결과 표를 읽지 못함 -> 조회 뒤 결과를 조회 전과 비교하지 않음")) ? 1 : 0, 1)
WaitScale := 0.1

Out("14) CsmsSearchPhone 결과 기다림·실사용자 다시 조회 (7.3.0, 실제 CsmsSearchPhone·CsmsKindAndSearch·CsmsKeyPick 블록)")
NoneThenFound(n) => CsRes((BtnClicks >= 2) ? "found" : "none")   ; 두 번째 '조회'를 누르면 결과 있음
k := KindRun("계약자연락처", 0, false, true, NoneThenFound)
Check("계약자 결과 없음 -> 실사용자로 다시 조회 -> 결과 있음", k.r "|" k.out.state "|" k.out.kind "|" k.out.again "|" k.out.pressed, "|found|실사용자|1|1")
Check("  누른 요소: 입력칸·조회 -> 콤보 -> 조회 (번호가 남아 칸을 누르지 않음)", k.clicks, "in btn combo btn")
Check("  보낸 키: ^a·번호 -> 열기 ↓ -> 강조 ↓ -> Enter (다시 입력 없음)", k.keys, "^a TEXT {Down} {Down} {Enter}")
Check("  고른 값 = 실사용자연락처", k.picked, "실사용자연락처")
Check("  결과 읽기 길: 계약자(조회 전·기다림) -> 실사용자(조회 전·기다림)", RegExMatch(k.modes, "^(계약자 ){2,}실사용자 실사용자$") ? 1 : 0, 1)
Check("  값 담음 (이름·생년월일·주소 / 0.10.0 계약종료일)", k.out.name "|" k.out.birth "|" k.out.addr "|" k.out.endDate, "홍길동|19900101|서울 A동|2027-03-31")
Check("  로그: 다시 조회 / 번호 그대로 / 결과 있음(글자 수만)", LogHas("F1   CSMS '계약자연락처' 조회 결과 없음 -> '실사용자연락처'로 다시 조회")
    + LogHas("F1   CSMS 입력칸 번호가 인입번호와 같음 -> 다시 입력하지 않고 '조회'")
    + LogHas("F1   CSMS 결과 있음 (실사용자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 13자(묶음 1개 · 번호 1가지) · 종료일 10자 · 계약번호 기억 (주소 계약))"), 3)
Check("  로그에 고객 정보 없음", LogHas("홍길동") + LogHas("19900101") + LogHas("서울"), 0)
Check("  0.0.1 out.phone = '휴대폰번호' 묶음 번호 (보이는 그대로) / 로그에 번호 없음 (글자 수만)", k.out.phone "|" (LogHas("9876") + LogHas("010-")), "010-9876-5432|0")
; 0.15.0 '결과 없으면 실사용자로 다시 조회' 구간 끔 -> 계약자 결과 없음으로 끝 (다시 조회·청약 내역 조회 없음 - again 거짓)
OptCurrent := Map("구간_F1_실사용자", false)
k := KindRun("계약자연락처", 0, false, true, NoneThenFound)
OptCurrent := Map()
Check("0.15.0 실사용자 다시 조회 끔 -> '조회' 한 번(입력칸·조회) · 결과 없음 · again 거짓 · 청약 없음 · 로그"
    , k.r "|" k.out.state "|" k.out.again "|" k.clicks "|" IsObject(k.out.sub) "|" LogHas("F1   구간 꺼짐 - 결과 없으면 실사용자로 다시 조회 건너뜀 (청약 내역 조회도)") "|" LogHas("'실사용자연락처'로 다시 조회")
    , "|none|0|in btn|0|1|0")
; 0.0.1: 서로 다른 번호 묶음 2개 (애매) -> 빈 값 + 로그에 묶음·번호 가짓수
AmbigFound(n) {
    r := CsRes((BtnClicks >= 2) ? "found" : "none")
    if (r.found)
        r.custPhone := "", r.custPhoneGrpN := 2, r.custPhoneNumN := 2
    return r
}
k := KindRun("계약자연락처", 0, false, true, AmbigFound)
Check("0.0.1 휴대폰번호 애매 -> out.phone 빈 값 + 로그 '휴대폰 0자(묶음 2개 · 번호 2가지 - 빈 값)'", k.out.phone "|" LogHas("F1   CSMS 결과 있음 (실사용자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 0자(묶음 2개 · 번호 2가지 - 빈 값) · 종료일 10자 · 계약번호 기억 (주소 계약))"), "|1")
; 점검 gap-1 (개발 결정): 연락처 종류를 못 바꿔 처음부터 실사용자로 조회 -> 계약 목록 번호로 결과 (groupHit 아님·다시 조회 아님) -> 묶음이 앞 고객 것일 수 있어 번호를 넣지 않음
UserFoundByContract(n) {
    r := CsRes((BtnClicks >= 1) ? "found" : "other")
    if (r.found)
        r.groupHit := false, r.contractHit := true
    return r
}
k := KindRun("실사용자연락처", 1, true, true, UserFoundByContract)
Check("점검 gap-1: 처음부터 실사용자 조회(종류 못 바꿈)로 결과 -> out.phone 빈 값 + 로그 꼬리 '앞 고객 것일 수 있어 안 넣음'", k.r "|" k.out.state "|" k.out.kind "|" k.out.again "|" k.out.phone "|"
    . LogHas("F1   CSMS 결과 있음 (실사용자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 0자(묶음 1개 · 번호 1가지 - 앞 고객 것일 수 있어 안 넣음) · 종료일 10자 · 계약번호 기억 (주소 계약))"), "|found|실사용자|0||1")
k := KindRun("계약자연락처", 0)
Check("  계약자 조회 groupHit 결과 -> 번호 넣음 (묶음 번호 = 조회 번호)", k.out.kind "|" k.out.phone, "계약자|010-9876-5432")
; (다시 점검 key-3: 실사용자 모드 결과는 실제처럼 groupHit 거짓·contractHit 참 - '|| out.again' 길만으로 넣는지 따로 봄)
NoneThenUserFound(n) {
    r := CsRes((BtnClicks >= 2) ? "found" : "none")
    if (r.found)
        r.groupHit := false, r.contractHit := true
    return r
}
k := KindRun("계약자연락처", 0, false, true, NoneThenUserFound)
Check("  계약자 결과 없음 뒤 실사용자 다시 조회 결과(groupHit 거짓) -> 번호 넣음 (again 길)", k.out.again "|" k.out.kind "|" k.out.phone "|"
    . LogHas("F1   CSMS 결과 있음 (실사용자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 13자(묶음 1개 · 번호 1가지) · 종료일 10자 · 계약번호 기억 (주소 계약))"), "1|실사용자|010-9876-5432|1")
; 0.2.0 (사용자 2026-11-04): 주소 고를 때 해지·만기 계약을 건너뜀 -> 로그 꼬리 개수만 / 모두 해지·만기면 로그 한 줄 (주소 고르기 자체는 t3 CD-1~8)
DelSkipFound(n) {
    r := CsRes((BtnClicks >= 1) ? "found" : "other")
    if (r.found)
        r.addrDelSkip := 2
    return r
}
k := KindRun("계약자연락처", 0, false, true, DelSkipFound)
Check("0.2.0 주소 해지·만기 2줄 건너뜀 -> 결과 있음 줄 꼬리 (개수만·주소 원문 없음)", LogHas("F1   CSMS 결과 있음 (계약자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 13자(묶음 1개 · 번호 1가지) · 종료일 10자 · 주소 해지·만기 2줄 건너뜀 · 계약번호 기억 (주소 계약))")
    "|" LogHas("서울") "|" LogHas("모두 해지·만기"), "1|0|0")
AllDelFound(n) {
    r := CsRes((BtnClicks >= 1) ? "found" : "other")
    if (r.found)
        r.addrAllDel := true
    return r
}
k := KindRun("계약자연락처", 0, false, true, AllDelFound)
Check("0.2.0 주소 고를 계약이 모두 해지·만기 -> 로그 한 줄 (꼬리 없음 - 맨 위 계약 주소 그대로)", LogHas("F1   CSMS 주소 고를 계약이 모두 해지·만기 -> 맨 위 계약 주소 (그대로)") "|" LogHas("줄 건너뜀") "|" k.out.addr, "1|0|서울 A동")
k := KindRun("계약자연락처", 0)
Check("  (대조) 해지·만기 없음 -> 꼬리·줄 없음", LogHas("해지·만기"), 0)
; 재점검 ed-1: 계약 목록 머리글 줄에 '계약종료일' 머리글이 2개 이상(애매) -> ScanCsmsResult가 빈 값 + endHdrN -> 결과 줄 꼬리 (개수만)
EndAmbigFound(n) {
    r := CsRes((BtnClicks >= 1) ? "found" : "other")
    if (r.found)
        r.endDate := "", r.endHdrN := 2
    return r
}
k := KindRun("계약자연락처", 0, false, true, EndAmbigFound)
Check("재점검 ed-1: '계약종료일' 머리글 2개 -> 빈 값 + 결과 줄 꼬리 ' · 종료일 머리글 2개 - 빈 값' / (대조) 1개면 꼬리 없음", k.out.endDate "|" (LogHas(" · 종료일 0자 · 종료일 머리글 2개 - 빈 값 · 계약번호 기억 (주소 계약))") ? 1 : 0)
    . "|" (KindRun("계약자연락처", 0).out.endDate) "|" (LogHas("종료일 머리글") ? 1 : 0), "|1|2027-03-31|0")
InputClearOnKind := true
k := KindRun("계약자연락처", 0, false, true, NoneThenFound)
InputClearOnKind := false
Check("종류를 바꾸며 번호가 지워짐 -> 다시 입력 뒤 조회", k.r "|" k.out.state "|" k.clicks "|" k.keys, "|found|in btn combo in btn|^a TEXT {Down} {Down} {Enter} ^a TEXT")
Check("  로그 '번호가 다름 (0자리)'", LogHas("F1   CSMS 입력칸 번호가 인입번호와 다름 (0자리) -> 다시 입력"), 1)
k := KindRun("계약자연락처", 0, false, true, Always("none"))
Check("다시 조회도 결과 없음 -> state none (둘째 줄 없음)", k.r "|" k.out.state "|" k.out.again "|" k.out.kind, "|none|1|")
Check("  로그 '모두'", LogHas("F1   CSMS 결과 없음 (계약자연락처·실사용자연락처 모두)"), 1)
k := KindRun("실사용자연락처", 1, true, true, Always("none"))
Check("첫 조회 종류를 못 바꿈(실사용자 그대로) -> 결과 없음이어도 다시 조회 안 함", k.r "|" k.out.state "|" k.out.again "|" k.clicks, "|none|0|combo in btn")
Check("  결과 읽기는 실사용자 길", RegExMatch(k.modes, "^(실사용자 ?)+$") ? 1 : 0, 1)
Check("  안내(note)는 그대로", InStr(k.note, "화살표로 강조하지 못함") ? 1 : 0, 1)
k := KindRun("계약자연락처", 0, true, true, Always("none"))
Check("다시 조회에서 종류를 못 바꿈 -> 조회하지 않고 이유", (InStr(k.r, "'계약자연락처' 결과 없음 -> 다시 조회 못 함: 연락처 종류를 '실사용자연락처'로 바꾸지 못함") && BtnClicks == 1) ? 1 : 0, 1)
Check("  '조회' 누름 표시는 첫 조회 것", k.out.pressed "|" k.out.again, "1|1")
Check("  로그 '다시 조회하지 않음'", LogHas("F1   CSMS 연락처 종류를 '실사용자연락처'로 못 바꿈 -> 다시 조회하지 않음 (지금 종류 '계약자연락처')"), 1)
k := KindRun("계약자연락처", 0, false, true, Always("other"))
Check("결과를 끝내 못 가림 -> 이유(개수만)·누름 표시", (InStr(k.r, "'조회' 뒤 결과 있음·없음을 가리지 못함 (머리글 9개 · '구독고객명' 머리글 있음 · 이름 칸 0개") && k.out.pressed && !k.out.again) ? 1 : 0, 1)
k := KindRun("계약자연락처", 0)
Check("평소(결과 바로 있음) -> 계약자 + 다시 조회 없음", k.r "|" k.out.state "|" k.out.kind "|" k.out.again "|" k.clicks, "|found|계약자|0|in btn")
; 점검 csms-5: 조회 전 결과 읽기는 입력·값 확인 뒤 '조회' 바로 앞 (입력 단계에서 멈추면 결과 표를 읽지 않음)
FakeScan.csmsFn := KindCsms, FakeScan.listFn := KindList, ClickHook := 0   ; 누름 흉내 없음 -> 입력칸을 눌러도 커서가 '다른칸' 그대로
IsMacroRunning := true, Sent := [], FakeScan.resN := 0, FocusRet := true, FocusName := "다른칸", FocusCt := 50004, KindStart := "계약자연락처"
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
kn := "", ko := 0
r5 := CsmsSearchPhone(1, "01011112222", &kn, &ko)
IsMacroRunning := false
Check("입력칸 커서 확인 실패로 멈춤 -> 결과 표는 읽지 않음 (조회 전 읽기 0번)", r5 "|" FakeScan.resN "|" ko.pressed, "입력칸에 커서가 들어가지 않아 입력하지 않음|0|0")
FakeScan.csmsFn := 0, FakeScan.listFn := 0
; 점검 csms-1: 계약 목록이 조회 전(앞 고객) 그대로 -> 결과는 받고 주소만 빈 값 + 로그
OldConThenFound(n) => (BtnClicks >= 1) ? CsRes("found", true, "old") : CsRes("other")
k := KindRun("계약자연락처", 0, false, true, OldConThenFound)
Check("계약 목록이 조회 뒤 안 바뀜 -> found·주소 빈 값 (0.10.0: 같은 계약의 계약종료일도 빈 값)", k.r "|" k.out.state "|" k.out.name "|" k.out.addr "|" k.out.endDate, "|found|홍길동||")
Check("  로그 '주소 빈 값' + 결과 줄 주소 0자", LogHas("F1   CSMS 계약 목록이 조회 뒤 바뀌지 않음 -> 주소 빈 값 (한도 500ms)") + LogHas("주소 0자 · 휴대폰 13자(묶음 1개 · 번호 1가지) · 종료일 0자 · 계약번호 못 읽음)"), 2)
; 점검 fix-5: 고객 목록 글자가 조회 전과 같은 다른 기록 -> 한도 뒤 받음 + 로그 꼬리
SameCustThenFound(n) => (BtnClicks >= 1) ? CsRes("found", true, "", "old") : CsRes("other")
k := KindRun("계약자연락처", 0, false, true, SameCustThenFound)
Check("고객 목록 글자가 조회 전과 같음 -> 멈추지 않고 받음 (주소는 계약 규칙대로)", k.r "|" k.out.state "|" k.out.addr, "|found|서울 A동")
Check("  로그 꼬리 '고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음'", LogHas("F1   CSMS 결과 있음 (계약자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 휴대폰 13자(묶음 1개 · 번호 1가지) · 종료일 10자 · 고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음 · 계약번호 기억 (주소 계약))"), 1)
; 점검 fix-3: 조회 전 읽기가 끝내 실패 -> 로그 한 줄 뒤 비교 없이 받음
PreFailThenFound(n) => (BtnClicks >= 1) ? CsRes("found") : CsRes("fail")
k := KindRun("계약자연락처", 0, false, true, PreFailThenFound)
Check("조회 전 읽기 끝내 실패 -> 로그 한 줄 + 결과는 받음", (k.r == "" && k.out.state == "found" && LogHas("F1   CSMS 조회 전 결과 표를 읽지 못함 -> 조회 뒤 결과를 조회 전과 비교하지 않음")) ? 1 : 0, 1)
; 점검 f1note-4: '조회'를 누른 뒤의 '이미 끝난 일' (단계마다 - 고객 정보 없음)
BgStopNote := ""
FakeClipboard := "01011112222"   ; (7.8.0 점검 f14: 꼬리 '(전화번호는 클립보드에 있습니다)'는 클립보드에 그 번호가 있을 때만)
k := KindRun("계약자연락처", 0, false, true, Always("other"))
Check("조회 뒤 결과 못 가림 -> 이미 끝난 일 '조회는 끝 - 결과 확인은 직접' (7.8.0: 업무.txt 줄 뺌)", BgStopNote, "고객정보 추출·CSMS 조회는 끝났습니다. 결과 확인은 직접 해 주세요 (전화번호는 클립보드에 있습니다)")
k := KindRun("계약자연락처", 0, true, true, Always("none"))
Check("실사용자 다시 조회 중 멈춤 -> '실사용자연락처 조회·결과 확인은 직접'", BgStopNote, "고객정보 추출·CSMS 계약자연락처 조회(결과 없음)는 끝났습니다. 실사용자연락처 조회·결과 확인은 직접 해 주세요 (전화번호는 클립보드에 있습니다)")
k := KindRun("계약자연락처", 0, false, true, NoneThenFound)
Check("실사용자 다시 조회 '조회' 뒤 -> '조회(계약자 -> 실사용자)는 끝'", BgStopNote, "고객정보 추출·CSMS 조회(계약자연락처 결과 없음 -> 실사용자연락처)는 끝났습니다. 결과 확인은 직접 해 주세요 (전화번호는 클립보드에 있습니다)")
Check("  이미 끝난 일에 고객 정보·업무.txt 없음", InStr(BgStopNote, "0101") + InStr(BgStopNote, "홍길동") + InStr(BgStopNote, "업무.txt"), 0)
FakeClipboard := "앞 고객 번호"
k := KindRun("계약자연락처", 0, false, true, Always("other"))
Check("  클립보드가 이번 번호가 아니면(F1이 못 넣음) 꼬리 '(전화번호는 클립보드에 있습니다)' 없음 (7.8.0 점검 f14)", BgStopNote, "고객정보 추출·CSMS 조회는 끝났습니다. 결과 확인은 직접 해 주세요")
FakeClipboard := ""
FakeScan.csmsFn := 0, FakeScan.listFn := 0, ClickHook := 0, EchoText := false, FocusCt := 50004, FocusVal := ""

; (7.8.0 사용자 2026-11-02: 예전 15절 'WriteNotepadSecondLine - 업무.txt 둘째 줄'과 16절 CsmsNoteLines 모양 시험을 뺌 - 두 함수가 실행 파일에서 빠짐)

Out("16) ExtractCustomerInfo CSMS 결과 -> HUD·생년월일 (7.3.0 / 7.8.0: 업무.txt 둘째·셋째 줄 없음)")
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := ""
FoundOut(kind := "계약자") => { pressed: true, again: (kind == "실사용자"), state: "found", kind: kind, name: "홍길동", birth: "19900101", addr: "서울 A동", phone: "010-9876-5432", endDate: "2027-03-31", contractNo: "25000001" }
Reset([Info("01011112222", "가", "렌탈")])
CurrentProductGroup := "정수기"   ; (0.14.0 계약번호·제품군 짝: 기록 때 ForgetPrevContract로 비운 뒤 번호만 들어옴 - 아래 기대 제품군 빈 값)
CsmsOutRet := FoundOut()
ExtractCustomerInfo(false)
Check("결과 있음 -> 7.8.0 업무.txt 둘째·셋째 줄 없음 (^v·Ctrl+Home 없음 / 업무.txt 단계 없음 / 키는 ^2뿐)", JoinArr(Sent) "|" (StepHas("업무.txt") ? 1 : 0), "^2|0")
Check("  생년월일 변수", CurrentBirthDate, "19900101")
Check("  끝나면 클립보드 = 인입번호", FakeClipboard, "01011112222")
Check("  결과 완료 + 상담 창 앞으로는 ^2 전 1번만 (7.8.0: 메모장에서 돌아오는 끝 1번 없음 - 예전 2번)", (Runs.Length ? Runs[1] : "") "|" ActN, "완료|1")
Check("  7.4.0 완료 안내 한 줄 '✅ [F1] 완료 - CSMS 계약자'", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 - CSMS 계약자")
Check("  7.4.0 안내에 고객 정보 없음 (툴팁이 떴는지부터)", (Tips.Length && Tips[Tips.Length].msg != "" && !InStr(Tips[Tips.Length].msg, "홍길동") && !InStr(Tips[Tips.Length].msg, "서울") && !InStr(Tips[Tips.Length].msg, "0101111")) ? 1 : 0, 1)
Check("  로그에 고객 정보 없음", LogHas("홍길동") + LogHas("19900101") + LogHas("서울"), 0)
Check("  CSMS를 부를 때 이미 끝난 일은 'HUD에 넣음 + CSMS 조회만 직접' (7.8.0: 그 뒤 둘째 줄 단계로 바뀌지 않음)", (InStr(NoteAtCsms, "고객정보는 HUD에 넣었습니다. CSMS 조회만 직접") && BgStopNote == NoteAtCsms) ? 1 : 0, 1)
Check("  HUD CSMS 값 (이름·종류·주소)", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr, "홍길동|계약자|서울 A동")
Check("  0.0.1 계약자 결과여도 계약자 전화번호 넣음 (숫자만 - HUD 줄에는 실사용자일 때만 보임) / 로그에 번호 없음", CurrentCsmsPhone "|" LogHas("9876"), "01098765432|0")
Check("  0.10.0 계약종료일 넣음 (CsmsSetInfo - HUD CSMS 줄 맨 끝) / 로그에 날짜 없음", CurrentContractEnd "|" LogHas("2027"), "2027-03-31|0")
Check("  0.14.0 계약번호 기억 (주소 계약 - 사용자 2026-11-12 '그 계약 번호를 그 변수에 등록') · 제품군 빈 값 · 로그에 번호 없음", CurrentContractNo "|" CurrentProductGroup "|" LogHas("25000001"), "25000001||0")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "" }
ExtractCustomerInfo(false)
Check("결과 없음 -> 결과 '완료(CSMS 결과 없음)'", Runs.Length ? Runs[1] : "", "완료(CSMS 결과 없음)")
Check("  7.4.0 안내 한 줄 'CSMS 결과 없음'", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 - CSMS 결과 없음")
Check("  새 통화 -> 옛 생년월일 지움 (ForgetPrevContract)", CurrentBirthDate, "")
Check("  클립보드 = 인입번호 / 상담 창 앞으로는 ^2 전 1번만", FakeClipboard "|" ActN, "01011112222|1")
; (7.8.0: 예전 '둘째 줄 못 넣음 -> 안내창'·'클립보드에 다시 넣기도 확인 안 됨'·'^v 뒤 확인 안 됨' 시험 3개를 뺌 - 그 멈춤이 없어짐)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut("실사용자"), ClipWaitRet := false   ; (예전 '클립보드에 못 넣음' 길 - 이제 ClipWait을 쓰지 않아 그대로 완료)
ExtractCustomerInfo(false)
ClipWaitRet := true
Check("7.8.0 실사용자 결과 -> 멈춤 없이 완료 / 클립보드 = 인입번호 / 생년월일 저장", (Runs.Length ? Runs[1] : "") "|" Stops.Length "|" FakeClipboard "|" CurrentBirthDate, "완료|0|01011112222|19900101")
Check("  0.0.1 실사용자 결과 -> 계약자 전화번호 숫자만", CurrentCsmsPhone, "01098765432")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "", phone: "" }
ExtractCustomerInfo(false)
Check("7.3.1: 주소 빈 값 -> 완료 / HUD 주소 빈 값", CurrentCsmsAddr "|" (Runs.Length ? Runs[1] : ""), "|완료")
Check("  0.0.1 번호를 못 읽음(빈 값) -> 계약자 전화번호 빈 값", CurrentCsmsPhone, "")
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "'조회' 뒤 결과 있음·없음을 가리지 못함 (머리글 0개)"
CsmsOutRet := { pressed: true, again: false, state: "", kind: "", name: "", birth: "", addr: "", stage: "조회 뒤 단계 문구" }
ExtractCustomerInfo(false)
Check("조회 뒤 결과 못 가림 -> '완료(CSMS 결과 확인 못 함)'", Runs.Length ? Runs[1] : "", "완료(CSMS 결과 확인 못 함)")
Check("  이미 끝난 일 = 그때 단계 문구 (점검 f1note-4)", Stops.Length ? Stops[1].opt.done : "", "조회 뒤 단계 문구")
Check("  단계는 그때 단계(기본) / 요소 정보에 표 칸·찾던 것", (Stops.Length && !Stops[1].opt.HasOwnProp("step") && Stops[1].opt.els.cts[1] == 50029 && Stops[1].opt.els.want[1] == "구독고객명") ? 1 : 0, 1)
Check("  7.4.0 안내 문구(tip) 없음 (툴팁 한 줄은 멈춤 도우미)", (!Stops[1].opt.HasOwnProp("tip") && !Stops[1].opt.HasOwnProp("ms")) ? 1 : 0, 1)
Check("  7.8.0 할 일 'CSMS 결과 확인은 직접 - 고객정보는 HUD에 넣음' (업무.txt 둘째·셋째 줄 없음)", OptGet(Stops[1].opt, "todo", ""), "CSMS 결과 확인은 직접 - 고객정보는 HUD에 넣음")

Out("17) 7.6.0 HUD 새 값 - F1 시작 때 CSMS 값 비우기 · 인입유형 · CSMS 결과 (사용자 2026-10-27)")
; 시작하자마자 멈춰도(상담 창 없음) CSMS 이름·종류·주소는 '-'로 / 인입 줄(이름·인입유형)은 그대로 (기록 성공 때만 바뀜)
Reset([Info("01011112222", "가", "렌탈")])
CurrentCustomerName := "옛고객"
TargetRet := 0
ExtractCustomerInfo(false)
TargetRet := 1
Check("상담 창 없음으로 멈춰도 CSMS 이름·종류·주소(0.0.1 + 계약자 전화번호) 비움 (HUD 갱신 1번) / 인입 줄 그대로", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" CurrentCsmsPhone "|" HudN "|" CurrentCustomerName "|" CurrentArsType "|" Stops.Length, "||||1|옛고객|옛유형|1")
; 기록 성공 + CSMS 결과 있음 -> 인입유형 = ARS 구분 / CSMS 이름·종류·주소 (이름·주소는 한 줄로)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: " 홍길동 ", birth: "19900101", addr: "서울`r`n A동  101호", phone: "010-9876-5432" }
ExtractCustomerInfo(false)
Check("기록 성공 -> 인입유형 = ARS 구분", CurrentArsType, "렌탈")
Check("CSMS 결과 있음 -> CSMS 이름·종류·주소 (한 줄로 고름) / 0.0.1 계약자 전화번호 숫자만", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" CurrentCsmsPhone, "홍길동|계약자|서울 A동 101호|01098765432")
hs := ""
for s in HudCsmsSeen
    hs .= "[" s "]"
Check("  HUD 갱신 때 CSMS 이름: 시작 비우기 '' -> 기록 성공 '' -> CSMS 결과 '홍길동' (앞 고객 이름이 새 인입 줄과 함께 안 보임)", hs, "[][][홍길동]")
Check("  결과 완료 / 7.8.0 업무.txt에 붙이지 않음 (^v 없음)", (Runs.Length ? Runs[1] : "") "|" (HasSent("^v") ? 1 : 0), "완료|0")
Check("  로그에 인입유형·CSMS 주소 없음", LogHas("렌탈") + LogHas("서울"), 0)
; CSMS 결과 없음 -> CSMS 값은 빈 값 그대로 (앞 고객 값이 남지 않음) / 인입유형은 새 고객 값
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "" }
ExtractCustomerInfo(false)
Check("CSMS 결과 없음 -> CSMS 이름·종류·주소·계약자 전화번호 빈 값 / 인입유형 새 값", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" CurrentCsmsPhone "|" CurrentArsType, "||||렌탈")
; 실사용자 결과 -> HUD CSMS 값 (7.8.0: 예전 '둘째·셋째 줄 넣기 실패해도 CSMS 값 들어감' 시험 - 그 넣기가 없어짐)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut("실사용자")
ExtractCustomerInfo(false)
Check("실사용자 결과 -> CSMS 값 들어감·결과 완료", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" (Runs.Length ? Runs[1] : ""), "홍길동|실사용자|서울 A동|완료")
; CSMS 조회 끄기 -> CSMS 값은 시작 때 비운 채 / ARS 구분이 없는 고객 -> 인입유형 빈 값
Reset([Info("01011112222", "가", "", true)])
CsmsLookupOn := false
ExtractCustomerInfo(false)
Check("CSMS 조회 끄기 -> CSMS 값 빈 값 / ARS 구분 없는 고객 -> 인입유형 빈 값", CurrentCsmsName "|" CurrentArsType "|" (Runs.Length ? Runs[1] : ""), "||완료")
CsmsLookupOn := true
; H7 (사용자 선택 2026-10-27): 본인확인(ARS 확인 문구)이면 HUD '(확인)' 표시값 true / 추출 성공 때만 바뀜 (7.8.0: 업무.txt 첫 줄 '이름(확인)'은 없어짐)
Reset([Info("01011112222", "가", "렌탈", false, true)])
ExtractCustomerInfo(false)
Check("H7 본인확인 고객 -> CurrentArsVerified 참 / 이름 변수는 이름만 ('(확인)' 안 붙음)", CurrentArsVerified "|" CurrentCustomerName, "1|가")
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
Check("  확인 아님 -> 거짓", CurrentArsVerified, 0)
Reset([Info("01011112222", "가", "렌탈")])
TargetRet := 0
ExtractCustomerInfo(false)
TargetRet := 1
Check("  기록 전에 멈추면 앞 고객 값 그대로 (인입 줄과 함께 바뀜)", CurrentArsVerified, "옛")
Check("ForgetCsmsInfo 실제 블록 (CSMS 값만 비우고 HUD 갱신 - 계약번호는 그대로 / 0.0.1 계약자 전화번호도 비움)", (CurrentContractNo := "23456789", CurrentCsmsName := "a", CurrentCsmsPhone := "0101", HudN := 0, ForgetCsmsInfo(), CurrentCsmsName "|" CurrentCsmsPhone "|" CurrentContractNo "|" HudN), "||23456789|1")
Check("  0.10.0 계약종료일도 비움", (CurrentContractEnd := "2027-03-31", ForgetCsmsInfo(), CurrentContractEnd), "")

Out("17) 7.7.0 선입력 - 통화 자동 기록은 남은 키 취소 (콜대기 감시·직전 고객 재확인 / F1 직접 기록은 아님 - 0.6.0 H1-3: 미룬 통화 1회 기록은 뺌)")
CsmsOutRet := 0
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
Check("F1 직접 기록 (fast 아님) -> 취소 없음", KQCancels.Length, 0)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
Check("콜대기 중 F1 직접 기록 (fast) -> 취소 없음", KQCancels.Length, 0)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true, true)
Check("콜대기 감시 자동 기록 -> '통화 자동 기록' 취소 1번", KQCancels.Length "|" (KQCancels.Length ? KQCancels[1] : ""), "1|통화 자동 기록")

KQCancels := [], Reset([Info("01055556666", "다", "해지")])
ExtractCustomerInfo(true, false, Info("01055556666", "다", "해지"), 1)
Check("직전 고객 재확인 기록 -> 취소 1번", KQCancels.Length, 1)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
IsMacroRunning := true
ExtractCustomerInfo(true, true)
IsMacroRunning := false
Check("다른 작업 중이라 자동 기록을 시작하지 않으면 취소도 없음", KQCancels.Length, 0)

Out("18) 0.2.0 Shift+F1 - 업무예약·콜대기 없이 고객정보 읽기·CSMS 조회만 (실제 ShiftF1Read 블록)")
Reset([Info("01011112222", "가", "렌탈")])
IsWaitingCall := false, StaleRecheck.active := false, WatcherNotice := ""
ShiftF1Read()
Check("평소: 고객정보 추출 1번 (작업 이름·결과) + 로그 '업무예약·콜대기 안 건드림'", (Runs.Length ? Runs[Runs.Length] : "") "|" CurrentPhoneNumber "|" LogHas("F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (업무예약·콜대기 안 건드림 · 이전 내역 지움)"), "완료|01055556666|1")   ; (0.5.0 D: Shift+F1 메인 길은 연락처 카드 번호 - 흉내 기본 01055556666)
Check("  소프트폰(업무예약·콜대기)은 건드리지 않음 - 콜대기 감시를 켜지 않음·CSMS 조회는 함", (IsWaitingCall ? 1 : 0) "|" WatcherNotice "|" CsmsCalls, "0||1")
Reset([Info("01099990000", "옛", "x")])
LastRecordedPhone := "01099990000"
IsWaitingCall := true
ShiftF1Read()
Check("콜대기 감시 중: 감시를 멈추고 바로 읽음 (수동 모드 - 직전 번호도 기록) + 로그", (IsWaitingCall ? 1 : 0) "|" CurrentPhoneNumber "|" LogHas("F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (콜대기 감시 멈춤 · 이전 내역 지움)"), "0|01055556666|1")   ; (0.5.0 D: 카드 번호)
Reset([Info("01011112222", "가", "렌탈")])
StaleRecheck.active := true
ShiftF1Read()
Check("직전 고객 재확인 중: 재확인을 멈추고 읽음 + 로그", (StaleRecheck.active ? 1 : 0) "|" CurrentPhoneNumber "|" LogHas("F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (직전 고객 재확인 멈춤 · 이전 내역 지움)"), "0|01055556666|1")   ; (0.5.0 D: 카드 번호)
Reset([Info("01011112222", "가", "렌탈")])
IsMacroRunning := true
ShiftF1Read()
IsMacroRunning := false
Check("작업 중이면 아무것도 안 함 (CanStartMacro - 단축키 쪽 버림은 t10)", Runs.Length "|" FakeScan.i "|" LogHas("Shift+F1"), "0|0|0")
; 0.2.0 점검 key-4: Shift+F1로 시작한 추출의 수동 멈춤 할 일은 'Shift+F1을 다시' (F1은 업무예약·콜대기를 누름) / F1은 그대로
Reset([Info()])
FakeScan.cardRet := { ok: true, phone: "", why: "'전화번호1' 칸 제목 없음", titleN: 0, linkN: 0, pairN: 0 }   ; (0.5.0 D 보완: Shift+F1은 카드 번호로 받음 - 인입번호·카드 둘 다 없음)
ShiftF1Read()
FakeScan.cardRet := 0
Check("key-4 Shift+F1 (0.5.0 D: 인입번호·카드 번호 둘 다 없음) -> 카드 못 찾음 멈춤 · 안내창 할 일 '… 뒤 Shift+F1'", (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") "|" OptGet(Stops[1].opt, "box", false) : "멈춤 없음")
    , "연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|세일즈포스 연락처 카드 확인 뒤 Shift+F1|1")
Reset([Info()])
TargetRet := 0
ShiftF1Read()
Check("key-4 Shift+F1 상담 창 없음 -> 할 일 '… Alt+Q로 등록한 뒤 Shift+F1'", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "멈춤 없음", "상담 창을 누르고 Alt+Q로 등록한 뒤 Shift+F1")
Reset([Info()])
ExtractCustomerInfo(false)
Check("key-4 (대조) F1 수동 -> 예전 할 일 'F1을 다시'", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "멈춤 없음", "1번 탭 화면을 확인한 뒤 F1을 다시 누르세요")
; 0.2.0 점검 gap-2: Shift+F1 알림 줄은 작업 시작(BeginMacro) 뒤 - 이번 작업 로그·오류 파일에 들어감 (뗀 블록 글로 순서 확인)
ecBody := ""
if RegExMatch(FileRead(A_ScriptDir "\생성\t5_blocks.ahk", "UTF-8"), "s)\nExtractCustomerInfo\(fast.*?\n\}", &mEc)
    ecBody := mEc[0]
pB := InStr(ecBody, "BeginMacro(`"F1 고객정보 추출`")"), pN := InStr(ecBody, "Log(startNote)")
srcSF := ""   ; (0.13.2: 머리가 ShiftF1Read(auto := false))
if RegExMatch(FileRead(A_ScriptDir "\생성\t5_blocks.ahk", "UTF-8"), "s)\nShiftF1Read\((auto := false)?\).*?\n\}", &mSf)
    srcSF := mSf[0]
Check("gap-2 알림 줄은 BeginMacro 뒤 (ExtractCustomerInfo startNote) / ShiftF1Read는 작업 전 로그 없이 넘김", ((pB && pN > pB) ? 1 : 0) "|" (InStr(srcSF, "Log(") ? 1 : 0) "|" (InStr(srcSF, "`"Shift+F1`", `"F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (`"") ? 1 : 0), "1|0|1")

Out("18b) 0.4.0 Shift+F1 - CSMS 탭이 앞이면 화면의 CSMS 결과만 읽음 (실제 ShiftF1Read·ShiftF1CsmsRead 블록)")
CsmsBox(val, num) => { input: { ref: 1 }, comboVal: val, tab: { tag: "mainTab" }, tabSel: 1, button: 0, combo: 0, pairN: 1, contactN: 1, unreadN: 0, _num: num }
SF1Csms(res, comboVal := "계약자연락처", num := "01098765432") {
    global
    Reset([Info("01011112222", "가", "렌탈")])
    FakeTitle := "CSMS - 고객 통합 관리", FakeScan.csms := CsmsBox(comboVal, num), InputVal := num
    FakeScan.resN := 0, FakeScan.resModes := [], FakeScan.resAny := [], FakeScan.resPhones := []
    FakeScan.resFn := (n) => res
    CurrentCustomerName := "인입이름", CurrentPhoneNumber := "01011112222", CurrentArsType := "렌탈", CurrentArsVerified := true
    ShiftF1Read()
}
fr := CsRes("found")
SF1Csms(fr)
Check("CSMS 탭이 앞 -> 조회 없이 읽기만 (고객정보 추출·CSMS 조회 없음) · 작업 이름 · 결과 '완료'", FakeScan.i "|" CsmsCalls "|" (Runs.Length ? Runs[Runs.Length] : "") "|" FakeScan.resAny[1] "|" FakeScan.resPhones[1] "|" FakeScan.resModes[1], "0|0|완료|1|01098765432|계약자")
Check("  HUD CSMS·주소·휴대폰·생년월일 바뀜 / 인입 줄(이름·번호·인입유형·본인확인) 그대로 / HUD 갱신", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" CurrentCsmsPhone "|" CurrentBirthDate "|" CurrentCustomerName "|" CurrentPhoneNumber "|" CurrentArsType "|" CurrentArsVerified "|" (HudN > 0)
    , "홍길동|계약자|서울 A동|01098765432|19900101|인입이름|01011112222|렌탈|1|1")
Check("  로그: 갈래 한 줄 + 결과 줄(글자 수·개수만 - 이름·번호·주소 글자 없음) · 툴팁", (LogHas("F1   Shift+F1 -> CSMS 화면이 앞 - 화면의 CSMS 결과만 읽음 (조회 안 함 · 인입 줄 그대로)") ? 1 : 0) "|" (LogHas("F1   Shift+F1 CSMS 결과 읽음 (계약자 조회 · 연락처 종류 계약자 · 번호 칸 11자리 · 고객 줄 1개 · 이름 3자") ? 1 : 0)
    . "|" (LogHas("홍길동") || LogHas("서울") || LogHas("9876") ? 1 : 0) "|" (Tips.Length ? Tips[Tips.Length].msg : ""), "1|1|0|✅ [Shift+F1] CSMS 계약자 읽음")
Check("  0.10.0 계약종료일도 바뀜 (CsmsSetInfo) · 로그 꼬리 '휴대폰 n자 · 종료일 n자' (날짜 글자 없음)", CurrentContractEnd "|" (LogHas(" · 주소 5자 · 휴대폰 11자 · 종료일 10자") ? 1 : 0) "|" (LogHas("2027") ? 1 : 0), "2027-03-31|1|0")
; 0.14.0 계약번호 (Reset이 앞 번호 99999999를 둠 - 앞 F2 번호 흉내 / 제품군은 Reset이 건드리지 않음)
CurrentProductGroup := "정수기"
SF1Csms(fr)
Check("  0.14.0 Shift+F1 CSMS 읽기 -> 앞 계약번호·제품군은 시작 때 지우고 주소 계약 번호 기억 · 로그 꼬리 (번호 없음 · 0.15.0 끝 꼬리 '클릭한 줄 없음')", CurrentContractNo "|" CurrentProductGroup "|" LogHas(" · 계약번호 기억 (주소 계약) · 클릭한 줄 없음 - 지금 규칙)") "|" LogHas("25000001"), "25000001||1|0")
frE := CsRes("found"), frE.contractNo := "", CurrentProductGroup := "정수기"
SF1Csms(frE)
Check("  계약번호 못 읽음(칸 없음·형식 아님 - 빈 값) -> 지운 채 (앞 번호 99999999·제품군 남지 않음) · 꼬리 '계약번호 못 읽음'", CurrentContractNo "|" CurrentProductGroup "|" LogHas(" · 계약번호 못 읽음 · 클릭한 줄 없음 - 지금 규칙)"), "||1")
; 0.15.0 (사용자 2026-11-13 '계약 목록에서 클릭한 줄'): 클릭한 계약을 썼으면 결과 줄 끝 꼬리 (고르기는 ScanCsmsResult - t3 CH-1~6) / 하이라이트 칸 여럿이면 개수
frH := CsRes("found"), frH.conHi := true, frH.conHiN := 1, frH.conHiDel := true
SF1Csms(frH)
frM := CsRes("found"), frM.conHiN := 2
n15 := LogHas(" · 계약번호 기억 (주소 계약) · 클릭한 계약 줄 (해지·만기 - 그대로))")
SF1Csms(frM)
Check("  0.15.0 클릭한 계약 -> 결과 줄 꼬리 ' · 클릭한 계약 줄 (해지·만기 - 그대로)' · HUD 주소·계약번호는 그 결과 / 칸 둘 -> ' · 클릭한 칸 2개 - 지금 규칙'"
    , n15 "|" LogHas(" · 계약번호 기억 (주소 계약) · 클릭한 칸 2개 - 지금 규칙)") "|" CurrentCsmsAddr "|" CurrentContractNo, "1|1|서울 A동|25000001")
CurrentProductGroup := ""
ru := CsRes("found"), ru.groupHit := false, ru.contractHit := true
SF1Csms(ru, "실사용자연락처")
Check("연락처 종류 '실사용자연락처' -> 실사용자 (mode 넘김)", CurrentCsmsKind "|" FakeScan.resModes[1], "실사용자|실사용자")
ro := CsRes("found"), ro.groupHit := false, ro.rowOnly := true
SF1Csms(ro, "", "")
Check("번호로 못 가림(이름으로 직접 검색 - 번호 칸 빔·종류 모름) -> 계약자로 봄 + 로그 꼬리", CurrentCsmsKind "|" FakeScan.resPhones[1] "|" (LogHas("계약자 - 번호로 못 가려 계약자로 봄") ? 1 : 0), "계약자||1")
SF1Csms(CsRes("none"))
Check("  결과 없음 -> 계약종료일·계약번호도 지운 채 (0.14.0 - 예전 0.10.0은 그대로) · 인입 줄 그대로", CurrentContractEnd "|" CurrentContractNo "|" CurrentCustomerName "|" CurrentPhoneNumber "|" CurrentArsType, "||인입이름|01011112222|렌탈")
Check("결과 없음 -> 0.14.0 CSMS 값 지운 채 (사용자 '인입내용은 남겨두고 초기화' - 0.5.0 A1 '값 그대로'를 바꿈) · 툴팁 · 로그 · 결과 '완료(CSMS 결과 없음)' (오류 파일 없음)", CurrentCsmsName "|" CurrentCsmsAddr "|" CurrentCsmsPhone "|" CurrentBirthDate "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" (LogHas("F1   Shift+F1 CSMS 결과 없음 - CSMS 값 지운 채 (") ? 1 : 0) "|" Runs[Runs.Length] "|" Stops.Length
    , "||||⚠️ [Shift+F1] CSMS 결과 없음 - 조회 뒤 다시|1|완료(CSMS 결과 없음)|0")
SF1Csms(CsRes("fail"))
Check("  읽기 실패 -> 결과 없음과 같음 (지운 채 · 로그 '인입만 남기고 지우고 진행')", CurrentCsmsName "|" Runs[Runs.Length] "|" LogHas("F1   Shift+F1 CSMS -> 인입만 남기고 지우고 진행"), "|완료(CSMS 결과 없음)|1")
; 기다림: 두 번 읽어 같을 때까지 (그려지는 중 - 첫 읽기 앞 고객 -> 둘째부터 새 고객)
Reset([Info()])
FakeTitle := "CSMS - 고객 통합 관리", FakeScan.csms := CsmsBox("계약자연락처", "01098765432"), InputVal := "01098765432"
FakeScan.resN := 0, FakeScan.resModes := [], FakeScan.resAny := [], FakeScan.resPhones := []
FakeScan.resFn := (n) => (n == 1) ? CsRes("found", true, "", "old") : CsRes("found")
WaitScale := 1.0   ; 0.12.0: 확인 간격 0.5초 - 한도 1초(x 대기배율 1.0) 안에 읽기 3번 (x0.1이면 0.1초 한도라 읽기 2번에서 끝남)
ShiftF1Read()
WaitScale := 0.1
Check("결과가 그려지는 중(첫 읽기와 다름) -> 같은 읽기 두 번까지 기다림 (읽기 3번) · 새 고객 값", FakeScan.resN "|" CurrentCsmsName "|" (LogHas("안정 확인 못 함") ? 1 : 0), "3|홍길동|0")
Check("ShiftF1CsmsKind: 고객 줄로만 -> 계약자 / 종류 앎 / 모름 + 오른쪽 묶음 -> 계약자 / 모름 + 계약 목록 -> 실사용자"
    , ShiftF1CsmsKind("실사용자", { rowOnly: true, groupHit: false }) ShiftF1CsmsKind("실사용자", { rowOnly: false, groupHit: false }) ShiftF1CsmsKind("", { rowOnly: false, groupHit: true }) ShiftF1CsmsKind("", { rowOnly: false, groupHit: false })
    , "계약자실사용자계약자실사용자")
Check("ShiftF1CsmsSame: 같음 / 고객 다름 / 읽기 실패", ShiftF1CsmsSame({ cust: "a", con: "b" }, { cust: "a", con: "b" }) ShiftF1CsmsSame({ cust: "a", con: "b" }, { cust: "x", con: "b" }) ShiftF1CsmsSame(0, { cust: "a", con: "b" }), "100")
; 상담 탭(제목에 CSMS 없음)·다른 창이 앞 -> 지금 Shift+F1 그대로
Reset([Info("01011112222", "가", "렌탈")])
FakeTitle := "상담 - Salesforce", FakeScan.resN := 0, FakeScan.resFn := 0
ShiftF1Read()
Check("상담 탭이 앞(제목에 CSMS 없음) -> 지금 Shift+F1 (고객정보 추출 1번)", FakeScan.i "|" (LogHas("CSMS 화면이 앞") ? 1 : 0) "|" (Runs.Length ? Runs[Runs.Length] : ""), "1|0|완료")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitle := "CSMS - 고객 통합 관리", FrontIsChrome := false     ; (앞 창이 크롬이 아님: 메모장 등 - 0.9.0: 크롬 CSMS 창이면 상담 창이 아니어도 CSMS 읽기 - 18e절)
ShiftF1Read()
Check("  다른 창이 앞(제목에 CSMS가 있어도 크롬이 아님 - 메모장 등) -> 메인처럼 지금 Shift+F1", (LogHas("CSMS 화면이 앞") ? 1 : 0) "|" FakeScan.i, "0|1")
FrontIsChrome := true
FakeTitle := "상담 - Salesforce", TargetRet := 1, FakeScan.resFn := 0

Out("18c) 0.5.0 CSMS 결과 없음 -> 구독 청약 내역조회 (실제 CsmsSubscribeLookup 블록 / 화면은 흉내) - 0.7.0: '조회'만 누르고 끝 (결과는 보지 않음)")
SubRes(tabSel, ready) => { ok: true, tab: { tag: "subTab", ref: 1 }, tabSel: tabSel, mainTab: { tag: "mainTab" }, date: ready ? { tag: "date", ref: 1 } : 0
    , phoneIn: ready ? { tag: "phone", ref: 1 } : 0, btn: ready ? { tag: "btn", ref: 1 } : 0, btnN: ready ? 1 : 0 }
global SubTabOn := false, SubFocus := true, SubNAtBtn := -1   ; SubNAtBtn: '조회'를 누를 때까지 읽은 청약 화면 수 (0.7.0: 그 뒤 읽기 없음 확인)
SubClick(t) {
    global SubTabOn, FocusName, SubFocus, SubNAtBtn
    tg := (IsObject(t) && t.HasOwnProp("tag")) ? t.tag : ""
    if (tg == "subTab")
        SubTabOn := true
    else if (tg == "date")
        FocusName := "YYYY.MM.DD"
    else if (tg == "phone" && SubFocus)
        FocusName := "입력하세요"
    else if (tg == "btn" || tg == "btn2")
        SubNAtBtn := FakeScan.subN
}
SubScreenFn(n) {
    global SubTabOn
    return SubRes(SubTabOn ? 1 : 0, SubTabOn)
}
SubStart(dateVal := "2026.11.06", tabOn := false) {
    global
    Reset([Info()])
    SubTabOn := tabOn, SubFocus := true, SubNAtBtn := -1
    FakeScan.subN := 0, FakeScan.subFn := SubScreenFn, ClickHook := SubClick, CsmsClicks := []
    FocusRet := 1, FocusName := "", FocusVal := "", EchoText := true, InputVal := dateVal
    IsMacroRunning := true
}
SubStart()
t0 := A_TickCount
sr := CsmsSubscribeLookup(1, "01011112222")
subMs := A_TickCount - t0
IsMacroRunning := false
Check("청약 조회: 탭 누름 -> 등록일자 칸 -> 2026.01.01(점) -> 휴대폰번호 칸 -> 번호 -> '조회' -> 바로 done (0.7.0)", sr.state "|" sr.why "|" JoinArr(CsmsClicks) "|" (InStr(JoinArr(Sent), "TEXT") ? 1 : 0)
    , "done||subTab date phone btn|1")
Check("  0.7.0: '조회' 뒤 화면을 다시 읽지 않음 · 탭 키(^1) 없음 · 결과 기다림 없음(1초 안)", (FakeScan.subN == SubNAtBtn ? 1 : 0) "|" (InStr(JoinArr(Sent), "^1") ? 1 : 0) "|" (subMs < 1000 ? 1 : 0), "1|0|1")
Check("  로그: 고정 낱말만 (번호·날짜 값 없음) · 새 끝 줄 · 예전 결과 줄 없음", (LogHas("F1   CSMS 결과 없음 -> 하단 '구독 청약 내역조회' 탭 누름") ? 1 : 0) (LogHas("F1   CSMS 청약 등록일자 시작을 기준일로 바꿈") ? 1 : 0)
    . (LogHas("F1   CSMS 청약 내역 '조회' 누름 - 결과는 보지 않음(사용자 2026-11-09)") ? 1 : 0) (LogHas("청약 내역조회 결과") ? 1 : 0)
    . (LogHas("01011112222") || LogHas("2026.01.01") || LogHas("20260101") ? 1 : 0), "11100")
SubStart("2026.01.01", true)
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  등록일자가 이미 2026.01.01 -> 그 칸을 누르지 않고 그대로 · 탭이 이미 선택됨 -> 탭 안 누름", sr.state "|" JoinArr(CsmsClicks) "|" (LogHas("F1   CSMS 청약 등록일자 시작이 이미 기준일 -> 그대로") ? 1 : 0), "done|phone btn|1")
; ④ '조회' 단추는 입력 뒤 한 번 더 읽어 새 단추를 누름 / 다시 읽기 실패·단추가 1개가 아니면 처음 찾은 단추 + 로그 한 줄 (0.5.0부터 같음 - 0.7.0은 다시 읽기를 한 번만, 기다림 없음 / 로그는 0.7.0 점검 K2)
SubStart("2026.01.01", true)
FakeScan.subFn := (n) => (n <= 1) ? SubScreenFn(n) : (r := SubScreenFn(n), r.btn := { tag: "btn2", ref: 1 }, r)
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  '조회' 전 다시 읽은 단추를 누름 · 다시 읽기 로그 없음", sr.state "|" JoinArr(CsmsClicks) "|" (LogHas("'조회' 전 다시 읽기") ? 1 : 0), "done|phone btn2|0")
SubStart("2026.01.01", true)
FakeScan.subFn := (n) => (n <= 1) ? SubScreenFn(n) : { ok: false }
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  '조회' 전 다시 읽기 실패 -> 처음 찾은 단추로 누름 · done (읽기 2번) · 로그 한 줄 (K2)", sr.state "|" JoinArr(CsmsClicks) "|" FakeScan.subN "|" (LogHas("F1   CSMS 청약 '조회' 전 다시 읽기 실패 - 처음 찾은 단추로 누름") ? 1 : 0), "done|phone btn|2|1")
SubStart("2026.01.01", true)
FakeScan.subFn := (n) => (n <= 1) ? SubScreenFn(n) : (r := SubScreenFn(n), r.btn := 0, r.btnN := 2, r)
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  '조회' 전 다시 읽으니 단추 2개 -> 처음 찾은 단추로 누름 · 로그 한 줄 (K2)", sr.state "|" JoinArr(CsmsClicks) "|" (LogHas("F1   CSMS 청약 '조회' 전 다시 읽기 단추 2개 - 처음 찾은 단추로 누름") ? 1 : 0), "done|phone btn|1")
; '조회' 누르기 전 실패는 그대로 (0.5.0 결정 '조회 못 함 = CSMS 그대로 + 안내')
SubStart()
ClickHook := 0   ; 탭을 눌러도 화면이 안 바뀜
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("조회 못 함: 탭을 눌러도 청약 화면이 안 됨 -> 3초 x 대기배율 뒤 fail + 이유(개수만) · '조회' 안 누름", sr.state "|" sr.why "|" JoinArr(CsmsClicks)
    , "fail|청약 탭으로 바뀌거나 등록일자·휴대폰번호(계약자) 칸·조회 단추가 보이는 것을 확인하지 못함 (탭 선택 0 · 등록일자 칸 0 · 휴대폰번호 칸 0 · 조회 단추 0개)|subTab")
SubStart()
FakeScan.subFn := (n) => { ok: true, tab: 0, tabSel: -1, mainTab: 0, date: 0, phoneIn: 0, btn: 0, btnN: 0 }
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("조회 못 함: 청약 탭 없음 -> fail + 이유 (누른 것 없음)", sr.state "|" sr.why "|" CsmsClicks.Length, "fail|하단 '구독 청약 내역조회' 탭을 찾지 못함|0")
SubStart()
SubFocus := false
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  휴대폰번호 칸 커서 확인 안 됨 -> 입력하지 않고 fail ('조회' 안 누름)", sr.state "|" sr.why "|" (InStr(JoinArr(CsmsClicks), "btn") ? 1 : 0), "fail|휴대폰번호(계약자) 칸 커서 확인 안 됨 (다른 요소 - 커서 요소 종류 50004 / 이름 'YYYY.MM.DD') - 입력하지 않음|0")   ; (점검 v50-d2: 다른 요소·판정 불가 + 커서 정보 / r50-d6: 라벨은 실제처럼 이름 그대로)
SubStart()
FocusRet := 0   ; 커서 요소를 읽지 못함 -> 판정 불가(-1)
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  점검 v50-d2: 커서 판정 불가(읽기 실패) -> 이유 '판정 불가' + 커서 정보 · 입력 없음", sr.state "|" sr.why "|" (InStr(JoinArr(Sent), "TEXT") ? 1 : 0)
    , "fail|등록일자 칸 커서 확인 안 됨 (판정 불가 - 커서 요소를 읽지 못함) - 입력하지 않음|0")
SubStart()
EchoText := false, FocusVal := "2026.11.06"   ; 입력해도 값이 안 바뀜
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  점검 v50-d2: 등록일자 값 확인 실패 -> 이유에 값 모양(숫자는 9)만", sr.state "|" sr.why, "fail|등록일자 입력 확인 안 됨 (읽은 값 모양 '9999.99.99')")
SubStart("2026.01.01", true)
EchoText := false, FocusVal := "0101111"
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  점검 v50-d2: 휴대폰번호 값 확인 실패 -> 이유에 자리 수만 (번호 없음)", sr.state "|" sr.why, "fail|휴대폰번호(계약자) 입력 확인 안 됨 (읽은 값 7자리)")
SubStart()
EchoText := false, FocusVal := "2026.11.06 홍길동 서울시 강남구 테헤란로 123"
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false
Check("  점검 r50-f2: 등록일자 칸 값에 글자가 섞임 -> 숫자 9·점·하이픈·빗금 밖은 '?' · 20자까지 (글자 원문 없음)", sr.why, "등록일자 입력 확인 안 됨 (읽은 값 모양 '9999.99.99??????????')")
SubStart()
EchoText := false, FocusVal := "홍길동", TextMovesFocus := "고객명"
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false, TextMovesFocus := ""
Check("  점검 r50-f2: 입력 뒤 커서가 다른 칸 -> 값을 남기지 않고 '커서가 등록일자 칸 밖'", sr.why, "등록일자 입력 확인 안 됨 (커서가 등록일자 칸 밖)")
SubStart("2026.01.01", true)
EchoText := false, FocusVal := "홍길동", TextMovesFocus := "고객명"
sr := CsmsSubscribeLookup(1, "01011112222")
IsMacroRunning := false, TextMovesFocus := ""
Check("  점검 r50-f2: 휴대폰번호 칸도 커서가 다른 칸이면 자리 수 대신 '커서가 휴대폰번호 칸 밖'", sr.why, "휴대폰번호(계약자) 입력 확인 안 됨 (커서가 휴대폰번호 칸 밖)")
FakeScan.subFn := 0, ClickHook := 0, EchoText := false, FocusRet := false, FocusName := "", FocusVal := ""
; F1 완료 안내: CSMS 결과 없음(계약자·실사용자 모두) + 청약 '조회'함 (CsmsSearchPhone 흉내의 out.sub - 0.7.0 'done')
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "", sub: { state: "done", why: "" } }
ExtractCustomerInfo(false)
Check("F1 청약 '조회'함 -> 툴팁 '✅ [F1] 완료 - CSMS 결과 없음 · 청약 내역 조회함' · 결과 '완료(CSMS 결과 없음)' · 탭 그대로(^1 없음 - 0.7.0) · 멈춤 없음"
    , (Tips.Length ? Tips[Tips.Length].msg : "") "|" Runs[1] "|" (InStr(JoinArr(Sent), "^1") ? 1 : 0) "|" Stops.Length
    , "✅ [F1] 완료 - CSMS 결과 없음 · 청약 내역 조회함|완료(CSMS 결과 없음)|0|0")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "", sub: { state: "fail", why: "등록일자 입력 확인 안 됨" } }
ExtractCustomerInfo(false)
Check("F1 청약 조회 못 함 -> CSMS에 두고 안내 (StopMacro 완료 꼴 - 기존 'CSMS 결과 확인 못 함'과 같은 방식) · 할 일", (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "result", "") "|" OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "") : "멈춤 없음")
    , "구독 청약 내역조회 못 함 - 등록일자 입력 확인 안 됨|완료(청약 조회 못 함)|청약 조회 못 함 - 직접 확인|구독 청약 내역조회는 직접 확인 (전화번호는 클립보드에)")   ; (점검 v50-s2 꼬리 / r50-f3: 40자 안 - '고객정보는 HUD에 넣음'은 done)
Check("  점검 v50-s3·d1: 요소 정보 want = 실제로 읽히는 이름 (청약 탭·등록일자·휴대폰번호 칸·조회)", (Stops.Length ? JoinArr(OptGet(OptGet(Stops[1].opt, "els", 0), "want", [])) : ""), "구독 청약 내역조회 YYYY.MM.DD 입력하세요 조회")
; 0.5.0 점검 A2: F1 시작 때 앞 고객 생년월일도 지움 (ForgetCsmsInfo) / A3: 두 번 읽기 비교에 휴대폰번호 묶음도
Reset([Info("01011112222", "가", "렌탈")])
HudCsmsSeen := []
ForgetCsmsInfo()
Check("점검 A2: ForgetCsmsInfo -> CSMS 값과 생년월일 함께 지움", CurrentCsmsName "|" CurrentCsmsPhone "|" CurrentBirthDate, "||")
Check("점검 A3: ShiftF1CsmsSame - 휴대폰번호 묶음이 다르면 같지 않음", ShiftF1CsmsSame({ cust: "a", con: "b" }, { cust: "a", con: "b" }, "010-1", "010-1") ShiftF1CsmsSame({ cust: "a", con: "b" }, { cust: "a", con: "b" }, "010-1", "010-2"), "10")
; 점검 A1: Shift+F1 CSMS 읽기 - 고객 여러 명인데 고른 줄을 못 가림 -> 이름·생년월일 빈 값 + 툴팁 + 로그 (앞 값을 남기지 않음)
mp := CsRes("found"), mp.name := "", mp.birth := "", mp.multiNoPick := true, mp.custRowN := 2
SF1Csms(mp)
Check("점검 A1: 고객 여러 명 + 고른 줄 못 가림 -> 이름·생년월일 빈 값(앞 값 안 남김) · 툴팁 '고객 여러 명 - 이름 확인' · 로그 고정 낱말", CurrentCsmsName "|" CurrentBirthDate "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" (LogHas("고객 여러 명 - 고른 줄 못 가림 (이름·생년월일 빈 값)") ? 1 : 0)
    , "||⚠️ [Shift+F1] CSMS 계약자 읽음 · 고객 여러 명 - 이름 확인|1")   ; (0.6.0 UI/UX T3: 이름 확인할 일 -> ⚠️)
FakeScan.resFn := 0, FakeTitle := "상담 - Salesforce"

Out("18d) 0.5.0 D Shift+F1 메인 길 = 연락처 카드 '전화번호1' 번호 (실제 ExtractCustomerInfo·ContactCardPick 블록)")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitle := "상담 - Salesforce", FakeScan.cardRet := 0, FakeScan.cardN := 0
ShiftF1Read()
Check("Shift+F1 상담 탭 -> 카드 번호로 HUD·클립보드 / 직전 고객 비교 기준은 화면 인입번호 / 이름·ARS는 지금처럼 / 로그에 번호 없음"
    , FakeScan.cardN "|" CurrentPhoneNumber "|" FakeClipboard "|" LastRecordedPhone "|" CurrentCustomerName "|" (Runs.Length ? Runs[Runs.Length] : "") "|" (LogHas("01055556666") || LogHas("5555") ? 1 : 0)
    . "|" (LogHas("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회 (11자리 · 인입번호 다름 · 제목 1개 · 링크 2개)") ? 1 : 0)
    , "1|01055556666|01055556666|01011112222|가|완료|0|1")
Reset([Info("01011112222", "가", "렌탈")])
FakeScan.cardRet := { ok: true, phone: "", why: "'전화번호1' 칸 제목 없음", titleN: 0, linkN: 1, pairN: 0 }
ShiftF1Read()
Check("카드 번호 못 찾음 -> 멈추고 안내 (HUD·CSMS 안 함) · 이유 구분 · 할 일 · 로그 개수", (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") : "멈춤 없음") "|" CurrentPhoneNumber "|" CsmsCalls
    . "|" (LogHas("F1   Shift+F1 연락처 카드 번호 못 찾음 - '전화번호1' 칸 제목 없음 (제목 0개 · 링크 1개 · 짝 0개)") ? 1 : 0)
    , "연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|세일즈포스 연락처 카드 확인 뒤 Shift+F1||0|1")
Reset([Info("01011112222", "가", "렌탈")])
FakeScan.cardRet := 0, FakeScan.cardN := 0
ExtractCustomerInfo(false)
Check("F1(수동)은 카드를 읽지 않고 그대로 인입번호", FakeScan.cardN "|" CurrentPhoneNumber "|" LastRecordedPhone, "0|01011112222|01011112222")
; 0.5.0 D 보완 (사용자 2026-11-06 '카드 번호로 진행 (추천)'): Shift+F1 받기 조건 = 카드 '전화번호1' (인입번호가 없어도 진행 - 인입 유형·(확인) 빈 칸, 보완 대기 없음)
Reset([Info("", "나")])
LastRecordedPhone := "01099990000", FakeScan.cardRet := 0, FakeScan.cardFn := 0, FakeScan.cardN := 0
t0 := A_TickCount
ShiftF1Read()
Check("D 보완: 인입번호 없음 + 카드 있음 -> 진행 (HUD·클립보드 카드 번호 · 이름 보이는 대로 · 인입 유형·(확인) 빈 칸 · 직전 비교 기준 그대로 · 보완 대기 없음)"
    , (Runs.Length ? Runs[Runs.Length] : "") "|" CurrentPhoneNumber "|" FakeClipboard "|" CurrentCustomerName "|" CurrentArsType "|" (CurrentArsVerified ? 1 : 0) "|" LastRecordedPhone "|" ((A_TickCount - t0) < 1500 ? 1 : 0)
    . "|" (LogHas("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회 (11자리 · 인입번호 없음 · 제목 1개 · 링크 2개)") ? 1 : 0)
    , "완료|01055556666|01055556666|나||0|01099990000|1|1")
Reset([Info("01011112222", "가", "렌탈")])
FakeScan.cardN := 0
FakeScan.cardFn := (n) => (n == 1) ? { ok: true, phone: "", why: "'전화번호1' 칸 제목 없음", titleN: 0, linkN: 0, pairN: 0 } : { ok: true, phone: "01055556666", why: "", titleN: 1, linkN: 1, pairN: 1 }
ShiftF1Read()
FakeScan.cardFn := 0
Check("D 보완: 1차(백그라운드)는 카드 없음 -> 2차(창 앞으로 + ^1) 카드 있음 -> 진행 (인입번호 있음 -> 직전 비교 기준 = 인입번호)", (Runs.Length ? Runs[Runs.Length] : "") "|" (InStr(JoinArr(Sent), "^1") ? 1 : 0) "|" (FakeScan.cardN >= 2 ? 1 : 0) "|" CurrentPhoneNumber "|" LastRecordedPhone "|" CurrentArsType
    , "완료|1|1|01055556666|01011112222|렌탈")
; ContactCardPick (업무 PC 실측 2026-11-06 15:36 - 제목이 링크 위에 쌓인 꼴만)
T1 := { x: 49, y: 515, w: 60, h: 16, cx: 79, cy: 523 }
L1 := { x: 49, y: 539, w: 110, h: 20, cx: 104, cy: 549, num: "01011112222" }
L2 := { x: 293, y: 539, w: 110, h: 20, cx: 348, cy: 549, num: "01099998888" }
CP(r) => r.phone "|" r.why "|" r.titleN "|" r.linkN "|" r.pairN
Check("ContactCardPick: 제목 아래 쌓인 링크(전화번호1) / 오른쪽 전화번호2 링크는 안 씀", CP(ContactCardPick([T1], [L1, L2])), "01011112222||1|2|1")
Check("  제목 없음(전화번호2만 보임 - 링크 1개여도 안 씀)", CP(ContactCardPick([], [L2])), "|'전화번호1' 칸 제목 없음|0|1|0")
Check("  제목은 있는데 짝 링크 없음 (전화번호1 칸이 빔)", CP(ContactCardPick([T1], [L2])), "|'전화번호1' 짝 링크 없음|1|1|0")
TR := { x: 0, y: 541, w: 45, h: 16, cx: 22, cy: 549 }
Check("  같은 줄 왼쪽 제목 꼴은 받지 않음 (실측 2026-11-06 15:36 - 제목은 링크 위에 쌓임)", CP(ContactCardPick([TR], [L1])), "|'전화번호1' 짝 링크 없음|1|1|0")
T2 := { x: 49, y: 715, w: 60, h: 16, cx: 79, cy: 723 }, L3 := { x: 49, y: 739, w: 110, h: 20, cx: 104, cy: 749, num: "01033334444" }
Check("  '전화번호1'이 둘이고 번호가 다름 (카드 두 개) -> 애매", CP(ContactCardPick([T1, T2], [L1, L3])), "|'전화번호1' 짝이 여럿이라 애매|2|2|2")
L1b := { x: 49, y: 539, w: 110, h: 20, cx: 104, cy: 549, num: "01077776666" }
; 업무 PC 실측 2026-11-06 15:30 (두 칸 배치 - 같은 줄 왼쪽 전화번호1 41,463 · 오른쪽 전화번호2 308,463, 칸 사이 267px)
W1 := { x: 41, y: 463, w: 110, h: 20, cx: 96, cy: 473, num: "01011112222" }, W2 := { x: 308, y: 463, w: 109, h: 20, cx: 362, cy: 473, num: "01099998888" }
WT := { x: 41, y: 447, w: 52, h: 17, cx: 67, cy: 455 }   ; (업무 PC 실측 15:36:40 '전화번호1' 제목 41,447 52x17)
Check("두 칸 배치: 왼쪽 '전화번호1' 제목 아래 링크 -> 그 번호 (오른쪽 칸 링크는 안 씀)", CP(ContactCardPick([WT], [W1, W2])), "01011112222||1|2|1")
Check("  전화번호1이 빔 (오른쪽 전화번호2 링크만) -> 짝 없음 (멈춤)", CP(ContactCardPick([WT], [W2])), "|'전화번호1' 짝 링크 없음|1|1|0")
WF := { x: 41, y: 420, w: 52, h: 17, cx: 67, cy: 428 }
Check("  제목과 링크 위쪽 차 43px(30 넘음)·x 차 11px -> 짝 아님", CP(ContactCardPick([WF], [W1])) " / " CP(ContactCardPick([{ x: 52, y: 447, w: 52, h: 17, cx: 78, cy: 455 }], [W1])), "|'전화번호1' 짝 링크 없음|1|1|0 / |'전화번호1' 짝 링크 없음|1|1|0")
Check("  한 제목에 같은 거리 링크 둘(번호 다름) -> 애매 / 같은 번호면 그 번호", CP(ContactCardPick([T1], [L1, L1b])) " / " ContactCardPick([T1], [L1, { x: 49, y: 539, w: 110, h: 20, cx: 104, cy: 549, num: "01011112222" }]).phone
    , "|'전화번호1' 짝이 여럿이라 애매|1|2|2 / 01011112222")
FakeScan.cardRet := 0

Out("18e) 0.5.0 점검 v50 보완 - k2·k4·g2·d3 (실제 ExtractCustomerInfo·ShiftF1CsmsRead·CsmsSearchPhone 블록)")
; k2: 카드 길은 상담 화면 읽기가 성공(ok)했을 때만 받음 (0.13.3: 인입번호가 늦게 보이면 짧게 한 번 더 읽던 갈래는 뺌 - 그 시험도 뺌)
Reset([{ ok: false, phone: "", name: "", nameSrc: "", ars: "", arsSeen: false, verified: false, arsNameY: false }])
FakeTitle := "상담 - Salesforce", FakeScan.cardRet := 0, FakeScan.cardFn := 0, FakeScan.cardN := 0
ShiftF1Read()
Check("점검 v50-k2: 상담 화면 읽기 실패(ok 거짓)만 -> 카드로 받지 않음 -> 멈춤 이유 '상담 화면 읽기 실패' (HUD 그대로)"
    , (Stops.Length ? Stops[1].reason : "멈춤 없음") "|" CurrentPhoneNumber "|" CsmsCalls, "연락처 카드 번호 못 찾음 (상담 화면 읽기 실패)||0")
; k4: 직전 고객 비교는 화면 인입번호 기준 (Shift+F1 뒤 CurrentPhoneNumber = 카드 번호는 보지 않음)
LastRecordedPhone := "01011112222", CurrentPhoneNumber := "01055556666", CallWaitBasePhone := "01077770000"
Check("점검 v50-k4: IsOldCustomerPhone - 기록 인입번호·콜대기 기준 번호만 (카드 번호 아님·빈 값 아님)", IsOldCustomerPhone("01011112222") IsOldCustomerPhone("01077770000") IsOldCustomerPhone("01055556666") IsOldCustomerPhone(""), "1100")
LastRecordedPhone := "", CurrentPhoneNumber := "", CallWaitBasePhone := ""
; g2 (사용자 '돌아가서 읽기'): CSMS 탭 Shift+F1 - 하단 탭이 '고객 통합 관리'가 아니면 그 탭을 눌러 돌아간 뒤 읽음
global TabBackOn := false, TabBackWorks := true, TabBackN := 0, TabBackSel := 0
TabBackBox() {   ; 점검 r50-d2: 누르기 전(청약 화면)은 번호 칸 없음 / 누른 뒤 첫 회차는 'tabSel 1·input 0'(칸이 늦게 보임 - 짐작 화면) / TabBackSel: 누르기 전 선택 상태
    global TabBackOn, TabBackN, TabBackSel
    if (TabBackOn)
        TabBackN++
    inOk := (TabBackOn && TabBackN >= 2)
    return { input: inOk ? { ref: 1 } : 0, comboVal: inOk ? "실사용자연락처" : "", tab: { tag: "mainTab" }, tabSel: TabBackOn ? 1 : TabBackSel, button: 0, combo: 0, pairN: 1, contactN: 1, unreadN: 0 }
}
TabBackClick(t) {
    global TabBackOn, TabBackWorks
    if (IsObject(t) && t.HasOwnProp("tag") && t.tag == "mainTab" && TabBackWorks)
        TabBackOn := true
}
TabBackRun(works, resFn := 0) {   ; resFn: 점검 z50-f4 (돌아간 뒤 결과 표 흉내 - 없으면 실사용자 결과)
    global
    Reset([Info("01011112222", "가", "렌탈")])
    TabBackOn := false, TabBackWorks := works, TabBackN := 0
    FakeTitle := "CSMS - 고객 통합 관리", FakeScan.csmsFn := TabBackBox, InputVal := "01098765432"
    FakeScan.resN := 0, FakeScan.resModes := [], FakeScan.resAny := [], FakeScan.resPhones := []
    FakeScan.resFn := resFn ? resFn : (n) => (ru2 := CsRes("found"), ru2.groupHit := false, ru2.contractHit := true, ru2)   ; 실사용자 조회 화면 (번호 칸으로 가림)
    ClickHook := TabBackClick, CsmsClicks := []
    ShiftF1Read()
    FakeScan.csmsFn := 0, FakeScan.resFn := 0, ClickHook := 0
}
TabBackRun(true)
Check("점검 v50-g2: 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름 -> 골라짐 확인 뒤 읽음 (값 바뀜)", JoinArr(CsmsClicks) "|" CurrentCsmsName "|" (Runs.Length ? Runs[Runs.Length] : "") "|" (LogHas("F1   Shift+F1 CSMS 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름") ? 1 : 0) "|" FakeScan.resN
    , "mainTab|홍길동|완료|1|2")
Check("  점검 r50-n7·d2: 돌아간 뒤 번호 칸까지 기다려 읽음 -> 번호·연락처 종류(실사용자)가 빈 값이 아님", FakeScan.resPhones[1] "|" FakeScan.resModes[1] "|" CurrentCsmsKind "|" (TabBackN >= 2 ? 1 : 0), "01098765432|실사용자|실사용자|1")
TabBackRun(false)
Check("  못 돌아감 -> CSMS 값 지운 채 (0.14.0) · 툴팁 '고객 통합 관리 탭에서 Shift+F1' · 결과 줄 · 로그 (결과 표는 읽지 않음)", CurrentCsmsName "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" (Runs.Length ? Runs[Runs.Length] : "") "|" (LogHas("F1   Shift+F1 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함 - CSMS 값 지운 채") ? 1 : 0) "|" FakeScan.resN
    , "|⚠️ [Shift+F1] 고객 통합 관리 탭에서 Shift+F1|완료(고객 통합 관리 탭 못 돌아감)|1|0")
LateRes(n) => (n <= 3) ? CsRes("other") : (ru3 := CsRes("found"), ru3.groupHit := false, ru3.contractHit := true, ru3)   ; 돌아간 뒤 표가 늦게 그려짐 (짐작 화면 - 3번째 읽기까지 결과 줄 없음)
WaitScale := 1.0   ; 0.12.0: 확인 간격 0.5초 - 한도 3초(x 1.0) 안에 읽기 5번까지 (x0.1이면 0.3초 한도라 읽기 2번에서 끝남)
TabBackRun(true, LateRes)
WaitScale := 0.1
Check("점검 z50-f4: 탭을 돌린 뒤 결과 표가 1초 x 대기배율보다 늦게 그려짐 -> 한도 3초 x 대기배율 안에서 받음 (거짓 '결과 없음' 아님)", CurrentCsmsName "|" (Runs.Length ? Runs[Runs.Length] : "") "|" (FakeScan.resN >= 5 ? 1 : 0), "홍길동|완료|1")
TabBackRun(true, (n) => CsRes("none"))
Check("  z50-f4: 탭을 돌린 뒤 '결과 없음'이 두 번 연달아 보이면 그때 판정 (한도까지 안 기다림)", FakeScan.resN "|" (Runs.Length ? Runs[Runs.Length] : ""), "2|완료(CSMS 결과 없음)")
TabBackSel := -1
TabBackRun(true)
TabBackSel := 0
Check("점검 r50-g3: 하단 탭 선택 상태를 끝내 못 읽음(-1) -> 누르지 않고 결과도 읽지 않음 · 툴팁 · 로그(탭 찾음·선택·번호 칸 숫자) · CSMS 값 지운 채 (0.14.0)", JoinArr(CsmsClicks) "|" FakeScan.resN "|" CurrentCsmsName "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" (Runs.Length ? Runs[Runs.Length] : "")
    . "|" (LogHas("F1   Shift+F1 CSMS 하단 탭 상태를 못 가림 (탭 찾음 1 · 선택 -1 · 번호 칸 0) - CSMS 값 지운 채") ? 1 : 0), "|0||⚠️ [Shift+F1] 고객 통합 관리 탭에서 Shift+F1|완료(CSMS 하단 탭 못 가림)|1")
FakeTitle := "상담 - Salesforce"
; d3: 청약 내역조회를 부르는 조건 - 실제 CsmsSearchPhone 길 (계약자·실사용자 모두 결과 없음일 때만)
k := KindRun("계약자연락처", 0, false, true, Always("none"))
Check("점검 v50-d3: 실제 CsmsSearchPhone - 계약자 없음 -> 실사용자 없음 -> 청약 내역조회 부름 (out.sub) · 이미 끝난 일 바뀜"
    , (IsObject(k.out.sub) ? k.out.sub.state : "부르지 않음") "|" (LogHas("F1   CSMS 청약 내역조회 못 함 - 화면 읽기 실패") ? 1 : 0) "|" (InStr(BgStopNote, "구독 청약 내역조회는 직접 해 주세요") ? 1 : 0)
    , "fail|1|1")
k := KindRun("실사용자연락처", 1, true, true, Always("none"))
Check("  첫 조회 종류를 못 바꿈(실사용자로 한 번만 - again 거짓) -> 결과 없음이어도 청약 조회 안 함", IsObject(k.out.sub) ? 1 : 0, 0)
k := KindRun("계약자연락처", 0)
Check("  결과 있음 -> 청약 조회 안 함", IsObject(k.out.sub) ? 1 : 0, 0)
FakeScan.csmsFn := 0, FakeScan.listFn := 0, ClickHook := 0, EchoText := false, FocusCt := 50004, FocusVal := ""

Out("18f) 0.5.0 C 생년월일 있는 고객 줄 고르기 (실제 CsmsSearchPhone·CsmsPickRow 블록 / 화면은 흉내)")
; 흉내 화면: '조회' 뒤 고객 줄 2개 (위 줄 생년월일 없음·골라짐 / 아래 줄 생년월일 있음) - 아래 줄 이름 칸(tag row2)을 누르면 PickState대로 바뀜
;  PickState: "ok" = 골라지고 계약 목록·묶음 바뀜 / "same" = 골라졌는데 계약 목록 그대로 / "grpSame" = 계약 목록만 바뀌고 묶음 그대로(번호 = 조회 번호) / "grpSameDiff" = 묶음 그대로(번호 다름) / "stuck" = 안 골라짐
;   / "gone" = 고객 목록이 사라짐 / "lost" = 골라졌는데 번호가 맞는 칸 없음 / "readFail" = 누른 뒤 읽기 실패만 / "noneBlip" = 누른 뒤 한 번 '결과 없음' 뒤 새 계약
;   / "r0fail" = 고르기 전 다시 읽기 실패 / "unstable" = 고르기 전 읽을 때마다 다름 / "noCell" = 이름 칸 없음 / "already" = 다시 읽으니 이미 골라짐 / "preAddrNo" = 조회 뒤 계약 목록이 안 바뀜(조회 전과 같음)
;  PickPreN: '조회' 뒤 누르기 전 읽은 수 (1 = CsmsWaitResult, 2부터 CsmsPickRow) / PickPostN: 누른 뒤 읽은 수 (1 = 골라짐 확인, 2부터 계약 목록 기다림)
global PickState := "ok", RowClicks := 0, PickPreN := 0, PickPostN := 0
PickRes(picked) {
    global PickState, PickPreN, PickPostN
    st := PickState
    r := CsRes("found")
    r.custRowN := 2, r.pickIdx := 2, r.pickFKnown := true, r._cell := { tag: "row2" }
    if (!picked) {
        PickPreN++
        if (st == "r0fail" && PickPreN >= 2)
            return CsRes("fail")
        if (st == "noCell")
            r.DeleteProp("_cell")
        already := (st == "already" && PickPreN >= 2)
        gPh := (st == "grpSameDiff") ? "010-5555-6666" : "010-1111-2222"   ; (grpSameDiff: 두 고객 묶음 번호가 같고 조회 번호와 다름)
        r.pickNeed := !already, r.pickFocused := already, r.addr := "위 고객 주소", r.custPhone := gPh, r.endDate := "2027-01-01"   ; (재점검 ed-3: 위 고객 계약종료일 - 아래 고객과 다른 날짜)
        r._sig := { cust: (st == "unstable") ? "a" PickPreN : "a", con: (st == "preAddrNo") ? "25009999`n" : "25000001`n", conDrawn: true, conNone: false, grp: "휴대폰번호 " gPh "`n" }
        if (st == "noneBoth")   ; 점검 z50-f3: 위 고객도 계약 없음 ('조회결과가 없습니다'뿐)
            r.addr := "", r.endDate := "", r.contractNo := "", r.contractCellN := 0, r._sig.con := "", r._sig.conDrawn := false, r._sig.conNone := true
        return r
    }
    PickPostN++
    if (st == "readFail")
        return CsRes("fail")
    if (st == "gone") {
        r.found := false, r.custHdr := false, r.nameCellN := 0, r.pickNeed := false, r.pickFocused := false
        r._sig := { cust: "", con: "", conDrawn: false, conNone: false, grp: "" }
        return r
    }
    focused := (st != "stuck")
    r.pickNeed := !focused, r.pickFocused := focused
    conSame := (st == "same" || st == "stuck")
    gPh := (st == "grpSame" || st == "stuck") ? "010-1111-2222" : (st == "grpSameDiff") ? "010-5555-6666" : "010-9876-5432"
    r.addr := conSame ? "위 고객 주소" : "아래 고객 주소", r.custPhone := gPh
    r.endDate := conSame ? "2027-01-01" : "2029-09-30"   ; 재점검 ed-3: 계약 목록이 바뀌면 아래 고객 계약종료일 (위 고객과 다른 날짜)
    r.contractNo := conSame ? "25000001" : "25000002"   ; 0.14.0: 계약 목록이 바뀌면 아래 고객 계약번호 (고르기 전 = CsRes의 25000001 - 위 고객)
    r._sig := { cust: "a", con: conSame ? "25000001`n" : "25000002`n", conDrawn: true, conNone: false, grp: "휴대폰번호 " gPh "`n" }
    if (st == "noneBlip" && PickPostN == 2) {   ; 새 계약 목록을 불러오는 동안 잠깐 '결과 없음' (짐작 화면)
        r.addr := "", r.endDate := "", r.contractNo := "", r.contractCellN := 0
        r._sig := { cust: "a", con: "", conDrawn: false, conNone: true, grp: "휴대폰번호 010-9876-5432`n" }
    }
    if (st == "noneBoth")   ; 아래 고객도 계약 없음
        r.addr := "", r.endDate := "", r.contractNo := "", r.contractCellN := 0, r._sig.con := "", r._sig.conDrawn := false, r._sig.conNone := true
    if (st == "lost")
        r.found := false
    return r
}
PickResFn(n) => (BtnClicks >= 1 || PickState == "preHit") ? PickRes(RowClicks > 0) : CsRes("other")   ; preHit: 조회 전 화면도 같은 결과 (같은 번호 다시 조회)
PickKindRun(state) {   ; (row2 누름은 KindClick이 RowClicks로 셈)
    global
    PickState := state, RowClicks := 0, PickPreN := 0, PickPostN := 0
    return KindRun("계약자연락처", 0, false, true, PickResFn)
}
PickNote(k) => k.out.HasOwnProp("pickNote") ? k.out.pickNote : ""
k := PickKindRun("ok")
Check("C: 생년월일 있는 아래 줄이 안 골라짐 -> (두 번 읽어 안정) 그 줄 이름 칸 누름 -> 골라짐·계약 목록·묶음 바뀜 -> 새 화면 값 (주소·휴대폰은 아래 고객 것)"
    , k.r "|" k.clicks "|" k.out.name "|" k.out.birth "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (PickPreN >= 3 ? 1 : 0), "|in btn row2|홍길동|19900101|아래 고객 주소|010-9876-5432||1")
Check("  로그: 누름(몇째 줄·개수) · 고름(계약 목록 바뀜) · 결과 줄 (고객 정보 없음)", (LogHas("F1   CSMS 고객 줄 2개 - 생년월일 있는 2째 줄이 골라져 있지 않음 -> 그 줄 이름 칸 누름") ? 1 : 0)
    . (LogHas("F1   CSMS 아래 고객 줄 고름 -> 계약 목록 바뀜 (계약 칸 1개)") ? 1 : 0) (LogHas("F1   CSMS 결과 있음 (계약자 조회 · 고객 줄 2개 · 이름 3자 · 생년월일 8자 · 주소 8자") ? 1 : 0)
    . (LogHas("홍길동") || LogHas("고객 주소") || LogHas("9876") ? 1 : 0), "1110")
k := PickKindRun("same")
Check("점검 r50-d1: 골라졌는데 계약 목록이 한도까지 그대로 -> 주소 빈 값 (위 고객 주소 안 넣음) · 휴대폰은 바뀐 묶음 · 안내 '아래 고객 주소 못 읽음' · 로그 꼬리"
    , k.r "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (LogHas("F1   CSMS 아래 고객 줄 고름 -> 계약 목록 안 바뀜 (한도 " WaitMs(3000) "ms) -> 주소 빈 값 (계약 칸 1개)") ? 1 : 0)
    , "||010-9876-5432|아래 고객 주소 못 읽음 - 직접 확인|1")
t0 := A_TickCount
k := PickKindRun("grpSame")
Check("점검 r50-n4 보완: 묶음 그대로 + 묶음 번호 = 조회 번호(같은 사람 두 번 등록) -> 한도를 기다리지 않고 받음 · 휴대폰 그대로 · 꼬리 없음"
    , k.r "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (LogHas("오른쪽 묶음 안 바뀜") ? 1 : 0) "|" ((A_TickCount - t0) < WaitMs(3000) + 1500 * WaitScale ? 1 : 0)
    , "|아래 고객 주소|010-1111-2222||0|1")
k := PickKindRun("grpSameDiff")
Check("점검 r50-n4: 묶음이 한도까지 그대로 + 번호가 조회 번호와 다름 -> 주소는 새 것 · 휴대폰 빈 값 + 로그 꼬리 (안내 없음)"
    , k.r "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (LogHas(" · 오른쪽 묶음 안 바뀜 -> 휴대폰 빈 값") ? 1 : 0) "|" (LogHas("휴대폰 0자(묶음 1개 · 번호 1가지 - 고른 뒤 묶음 안 바뀜 (빈 값))") ? 1 : 0)
    , "|아래 고객 주소|||1|1")
; 실사용자 다시 조회(again - phoneSure 참·groupHit 거짓) 길: 묶음 번호가 조회 번호와 달라도 바뀌면 그 번호 / 그대로면 빈 값
PickResU(n) {
    global BtnClicks, RowClicks
    if (BtnClicks < 2)
        return CsRes("none")
    r := PickRes(RowClicks > 0)
    r.groupHit := false, r.contractHit := true
    return r
}
PickKindRunU(state) {
    global
    PickState := state, RowClicks := 0, PickPreN := 0, PickPostN := 0
    return KindRun("계약자연락처", 0, false, true, PickResU)
}
k := PickKindRunU("ok")
Check("  n4 실사용자 다시 조회: 고른 뒤 묶음이 바뀜 -> 그 묶음 번호 (조회 번호와 달라도)", k.r "|" k.out.again "|" k.out.kind "|" k.clicks "|" k.out.phone, "|1|실사용자|in btn combo btn row2|010-9876-5432")
k := PickKindRunU("grpSameDiff")
Check("  n4 실사용자 다시 조회: 묶음 그대로 + 번호 다름 -> 휴대폰 빈 값 + 결과 줄 꼬리", k.out.phone "|" (LogHas("고른 뒤 묶음 안 바뀜 (빈 값)") ? 1 : 0), "|1")
k := PickKindRun("noneBlip")
Check("점검 r50-n3: 누른 뒤 잠깐 '결과 없음'(1.5초 x 대기배율 안) -> 받지 않고 그려진 새 계약 목록으로", k.r "|" k.out.addr "|" (LogHas("계약 목록 바뀜 (계약 칸 1개)") ? 1 : 0), "|아래 고객 주소|1")
k := PickKindRun("preAddrNo")
Check("점검 r50-n2: 조회 뒤 계약 목록이 안 바뀐 채(addrOk 거짓) 골라도 주소 빈 값 + 기존 로그 + 안내", k.r "|" k.out.addr "|" PickNote(k) "|" (LogHas("F1   CSMS 계약 목록이 조회 뒤 바뀌지 않음 -> 주소 빈 값") ? 1 : 0)
    , "||아래 고객 주소 못 읽음 - 직접 확인|1")
k := PickKindRun("stuck")
Check("C: 골라짐 확인 안 됨 (사용자 '이름만 넣고 안내') -> 이름·생년월일만 · 주소·휴대폰 빈 값 · 안내 낱말 · 로그", k.r "|" k.out.name "|" k.out.birth "|" k.out.addr "|" k.out.phone "|" PickNote(k)
    . "|" (LogHas("F1   CSMS 아래 고객 줄 고르기 확인 안 됨 - 이름·생년월일만 (주소·휴대폰 빈 값)") ? 1 : 0), "|홍길동|19900101|||아래 고객 선택 못 함 - 직접 눌러 주세요|1")
k := PickKindRun("lost")
Check("C (개발 결정): 골라진 뒤 번호가 맞는 칸·묶음 없음 -> 이름·생년월일만 + 안내 '주소·번호 못 읽음'", k.r "|" k.out.name "|" k.out.addr "|" k.out.phone "|" PickNote(k), "|홍길동|||아래 고객 주소·번호 못 읽음 - 직접 확인")
k := PickKindRun("gone")
Check("C (짐작 대비): 누른 뒤 고객 목록이 안 보임(다른 화면·창) -> 멈춤 쪽 (이유 · 값 없음)", k.r "|" k.out.addr, "고객 줄을 누른 뒤 고객 목록이 보이지 않음 (다른 화면·창이 뜬 것으로 봄)|")
k := PickKindRun("readFail")
Check("점검 r50-n5: 누른 뒤 읽기 실패만 (창이 크롬을 가림 - 짐작) -> 멈춤 쪽 '고객 목록을 읽지 못함'", k.r, "고객 줄을 누른 뒤 고객 목록을 읽지 못함 (다른 화면·창이 뜬 것으로 봄)")
k := PickKindRun("r0fail")
Check("점검 r50-n1·d5: 고르기 전 다시 읽기 실패 -> 누르지 않고 이름·생년월일만 + 안내 + 로그 (위 고객 주소·휴대폰 안 넣음)", k.r "|" k.clicks "|" k.out.name "|" k.out.addr "|" k.out.phone "|" PickNote(k)
    . "|" (LogHas("F1   CSMS 고르기 전 다시 읽기 실패 (결과 있음 아님) - 이름·생년월일만 (주소·휴대폰 빈 값)") ? 1 : 0), "|in btn|홍길동|||아래 고객 선택 못 함 - 직접 눌러 주세요|1")
k := PickKindRun("noCell")
Check("점검 r50-d5: 고를 줄 이름 칸 없음(_cell 없음) -> 누르지 않고 이름·생년월일만 + 안내 + 로그", k.r "|" k.clicks "|" k.out.addr "|" PickNote(k) "|" (LogHas("F1   CSMS 고를 줄 이름 칸을 못 찾음 - 이름·생년월일만 (주소·휴대폰 빈 값)") ? 1 : 0)
    , "|in btn||아래 고객 선택 못 함 - 직접 눌러 주세요|1")
k := PickKindRun("unstable")
Check("점검 r50-n6: 고르기 전 두 번 읽기가 다름(다시 그리는 중) -> 누르지 않고 이름·생년월일만 + 로그", k.clicks "|" k.out.addr "|" (LogHas("F1   CSMS 고르기 전 화면이 그려지는 중 (두 번 읽기 다름)") ? 1 : 0), "in btn||1")
k := PickKindRun("already")
Check("점검 r50-n1: 다시 읽으니 쓸 줄이 이미 골라짐 -> 누르지 않고 이름·생년월일만 (주소·휴대폰 빈 값 - 0.13.3 z50-r4 비교 기다림 뺌) + 안내 + 로그", k.r "|" k.clicks "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (LogHas("F1   CSMS 다시 읽으니 쓸 줄이 이미 골라짐 - 이름·생년월일만 (주소·휴대폰 빈 값)") ? 1 : 0), "|in btn|||아래 고객 주소·번호 못 읽음 - 직접 확인|1")
k := PickKindRun("noneBoth")
Check("점검 z50-f3·r1: 위·아래 고객 모두 계약 없음 -> '결과 없음' 1.5초 x 대기배율 그대로면 받음 (거짓 '주소 못 읽음' 없음 · 결과 줄 꼬리 없음)", k.r "|" k.out.addr "|" PickNote(k) "|" (LogHas("F1   CSMS 아래 고객 줄 고름 -> 계약 목록 바뀜") ? 1 : 0), "|||1")
; 재점검 ed-3: 계약종료일은 주소와 같은 화면·같은 때 빈 값 (위 고객 2027-01-01 · 아래 고객 2029-09-30 - 흉내 날짜를 다르게 둠)
EdOf(state) => PickKindRun(state).out.endDate
Check("재점검 ed-3: 계약종료일 - ok·grpSameDiff = 아래 고객 날짜 / same·preAddrNo·already(계약 목록 그대로)·stuck·r0fail·noCell·unstable(이름만)·noneBoth(계약 없음) = 빈 값 (위 고객 날짜를 넣지 않음)"
    , EdOf("ok") "|" EdOf("same") "|" EdOf("preAddrNo") "|" EdOf("already") "|" EdOf("stuck") "|" EdOf("r0fail") "|" EdOf("noCell") "|" EdOf("unstable") "|" EdOf("noneBoth") "|" EdOf("grpSameDiff")
    , "2029-09-30|||||||||2029-09-30")
CnOf(state) => PickKindRun(state).out.contractNo
Check("0.14.0 계약번호 - 계약종료일과 같은 자리 (ok·grpSameDiff = 아래 고객 번호 / same·preAddrNo·already·stuck·r0fail·noCell·unstable(이름만)·noneBoth = 빈 값 - 위 고객 번호를 넣지 않음)"
    , CnOf("ok") "|" CnOf("same") "|" CnOf("preAddrNo") "|" CnOf("already") "|" CnOf("stuck") "|" CnOf("r0fail") "|" CnOf("noCell") "|" CnOf("unstable") "|" CnOf("noneBoth") "|" CnOf("grpSameDiff")
    , "25000002|||||||||25000002")
global BtnTick := 0, RowTick := 0
k := PickKindRun("preHit")
Check("점검 z50-f1·r2: 같은 번호 다시 조회(preHit) -> '조회' 뒤 1초 x 대기배율 지난 다음 두 번 읽어 같을 때만 누름 + 로그", k.r "|" k.clicks "|" ((RowTick - BtnTick) >= WaitMs(1000) - 16 ? 1 : 0) "|" (LogHas("F1   CSMS 같은 번호 다시 조회 - 고르기 전 '조회' 뒤 " WaitMs(1000) "ms 기다린 뒤 두 번 읽음") ? 1 : 0) "|" k.out.addr
    , "|in btn row2|1|1|아래 고객 주소")
WinActiveRet := false
k := PickKindRun("ok")
WinActiveRet := true
Check("점검 r50-g1 (사용자 '안 누르고 이름만 넣음'): 앞 창이 상담 크롬 창이 아님 -> 누르지 않고(새로고침 멈춤 없음) 이름·생년월일만 + 안내 + 로그"
    , k.r "|" k.clicks "|" k.out.name "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" (LogHas("F1   CSMS 앞 창이 상담 크롬 창이 아니라 고객 줄을 누르지 않음 - 이름·생년월일만 (주소·휴대폰 빈 값)") ? 1 : 0)
    , "|in btn|홍길동|||아래 고객 선택 못 함 - 직접 눌러 주세요|1")
WinActiveRet := false, FrontOther := true, RefocusTag := "row2"
k := PickKindRun("ok")
WinActiveRet := true, FrontOther := false, RefocusTag := ""
Check("0.13.0 점검 A2 (사용자 '적용 (추천)'): 앞 창이 다른 프로그램(메신저 등) -> 앞 창 확인을 건너뛰고 고객 줄을 누름 (SafeClick의 크롬 다시 앞으로에 맡김) -> 아래 고객 값"
    , k.r "|" k.clicks "|" k.out.name "|" k.out.addr "|" k.out.phone "|" PickNote(k) "|" LogHas("앞 창이 상담 크롬 창이 아니라"), "|in btn row2|홍길동|아래 고객 주소|010-9876-5432||0")
OneRow(n) => CsRes((BtnClicks >= 1) ? "found" : "other")
k := KindRun("계약자연락처", 0, false, true, OneRow)
Check("C: 고를 일 없음(고객 줄 1개 - pickNeed 없음) -> 누르지 않고 다시 읽지 않음", k.clicks "|" (LogHas("고객 줄 고름") || LogHas("이름 칸 누름") ? 1 : 0), "in btn|0")
; ExtractCustomerInfo: 아래 줄 못 고름 -> HUD 이름·생년월일만, 주소·휴대폰 빈 값 + 툴팁 + 결과 줄
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "", phone: "", endDate: "", pickNote: "아래 고객 선택 못 함 - 직접 눌러 주세요" }
ExtractCustomerInfo(false)
Check("C: F1 완료 - 이름·생년월일만 HUD (주소·휴대폰 빈 값 - 앞 값 안 남김) · 툴팁 '아래 고객 선택 못 함 - 직접 눌러 주세요' · 결과 '완료(아래 고객 선택 못 함)'"
    , CurrentCsmsName "|" CurrentBirthDate "|" CurrentCsmsAddr "|" CurrentCsmsPhone "|" (Tips.Length ? Tips[Tips.Length].msg : "") "|" (Runs.Length ? Runs[Runs.Length] : "")
    , "홍길동|19900101|||⚠️ [F1] 완료 - CSMS 계약자 · 아래 고객 선택 못 함 - 직접 눌러 주세요|완료(아래 고객 선택 못 함)")
Check("  재점검 ed-3: 계약종료일도 빈 값 (앞 고객 '옛종료'를 남기지 않음)", CurrentContractEnd, "")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "", phone: "010-9876-5432", pickNote: "아래 고객 주소 못 읽음 - 직접 확인" }
ExtractCustomerInfo(false)
Check("  점검 r50-d1: 주소 못 읽음 -> 결과 '완료(아래 고객 주소 못 읽음)' · 툴팁 끝 안내", (Tips.Length ? Tips[Tips.Length].msg : "") "|" (Runs.Length ? Runs[Runs.Length] : "")
    , "⚠️ [F1] 완료 - CSMS 계약자 · 아래 고객 주소 못 읽음 - 직접 확인|완료(아래 고객 주소 못 읽음)")
; 점검 r50-f3·d7·g2: 클립보드에 번호를 못 넣음(phoneClip 거짓) -> 그때 안내 끝에 ' · 클립보드 확인'을 붙여 한 번만 (따로 덮지 않음)
ClipTipRun(outRet) {
    global
    Reset([Info("01011112222", "가", "렌탈")])
    CsmsOutRet := outRet, ClipSetFail := true
    ExtractCustomerInfo(false)
    ClipSetFail := false
    return JoinArr2(Tips) "|" (Runs.Length ? Runs[Runs.Length] : "")
}
JoinArr2(a) {   ; 툴팁 글 (여러 개면 ' / '로 - 시작 툴팁 '🚀 …'은 뺌: 완료 안내가 한 번만 뜨는지 봄)
    s := ""
    for x in a
        if (SubStr(x.msg, 1, 2) != "🚀")
            s .= (s != "" ? " / " : "") x.msg
    return s
}
Check("점검 r50-d7: 아래 고객 선택 못 함 + 클립보드 못 넣음 -> 한 툴팁에 둘 다", ClipTipRun({ pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "", phone: "", pickNote: "아래 고객 선택 못 함 - 직접 눌러 주세요" })
    , "⚠️ [F1] 완료 - CSMS 계약자 · 아래 고객 선택 못 함 - 직접 눌러 주세요 · 클립보드 확인|완료(아래 고객 선택 못 함)")
Check("점검 r50-g2: 청약 '조회'함 + 클립보드 못 넣음 -> 청약 안내가 남음 (0.6.0 T10: ✅ -> ⚠️ / 0.7.0 'done')", ClipTipRun({ pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "", sub: { state: "done", why: "" } })
    , "⚠️ [F1] 완료 - CSMS 결과 없음 · 청약 내역 조회함 · 클립보드 확인|완료(CSMS 결과 없음)")
Check("점검 r50-f3: 평소 완료 + 클립보드 못 넣음 -> 한 툴팁 · 결과 '완료(클립보드 못 넣음)'", ClipTipRun({ pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "서울 A동", phone: "" })
    , "⚠️ [F1] 완료 - CSMS 계약자 · 클립보드 확인|완료(클립보드 못 넣음)")
ClipTipRun({ pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "", sub: { state: "fail", why: "등록일자 입력 확인 안 됨" } })
Check("점검 r50-f3: 청약 못 함 + 클립보드 못 넣음 -> 완료 꼴 툴팁 낱말(첫 줄 - 자르지 않음)에 '클립보드 확인' · 할 일 40자 안", (Stops.Length ? OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "") "|" (StrLen(OptGet(Stops[1].opt, "todo", "")) <= 40 ? 1 : 0) : "멈춤 없음")
    , "청약 조회 못 함 - 직접 확인 · 클립보드 확인|구독 청약 내역조회는 직접 확인 - 클립보드 확인|1")
; 점검 z50-f2·r3: CSMS 조회 못 함(멈춤) + 클립보드 못 넣음 -> 완료 꼴 툴팁 낱말에 '클립보드 확인' · 할 일 꼬리 (40자 안)
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "입력칸에 커서가 들어가지 않아 입력하지 않음", CsmsOutRet := { pressed: false, again: false, state: "", kind: "", name: "", birth: "", addr: "" }, ClipSetFail := true
ExtractCustomerInfo(false)
ClipSetFail := false
Check("점검 z50-f2·r3: CSMS 못 함 + 클립보드 못 넣음 -> tipWord·todo에 클립보드 꼬리 (todo 40자 안)", (Stops.Length ? OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "") "|" (StrLen(OptGet(Stops[1].opt, "todo", "")) <= 40 ? 1 : 0) : "멈춤 없음")
    , "CSMS 못 함 · 클립보드 확인|CSMS 조회는 직접 - 클립보드 확인 - 고객정보는 HUD에 넣음|1")
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "입력칸에 커서가 들어가지 않아 입력하지 않음", CsmsOutRet := { pressed: false, again: false, state: "", kind: "", name: "", birth: "", addr: "" }
ExtractCustomerInfo(false)
Check("  (대조) 클립보드에 넣음 -> 꼬리 없음 · todo '(전화번호는 클립보드에)' (40자 안)", (Stops.Length ? OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "") "|" (StrLen(OptGet(Stops[1].opt, "todo", "")) <= 40 ? 1 : 0) : "멈춤 없음")
    , "CSMS 못 함|CSMS 조회는 직접 (번호는 클립보드에) - 고객정보는 HUD에 넣음|1")
CsmsRet := ""
; CSMS 탭 Shift+F1(화면만 읽기)은 누르지 않음 (pickNeed가 있는 결과여도)
PickState := "ok", PickPreN := 0, PickPostN := 0
pkRes := PickRes(false)
CsmsClicks := []
SF1Csms(pkRes)
Check("C: CSMS 탭 Shift+F1은 고객 줄을 누르지 않음", (InStr(JoinArr(CsmsClicks), "row2") ? 1 : 0) "|" (LogHas("이름 칸 누름") ? 1 : 0), "0|0")
FakeScan.resFn := 0, FakeTitle := "상담 - Salesforce", CsmsOutRet := 0


Out("18g) 0.9.0 CSMS 위치 (CsmsGoTo ① 등록한 창 ② 2번 탭 ③ 따로 띄운 창) · 앞 CSMS 창 판정 (F2CsmsFrontHwnd) · 세일즈포스 탭 없음 할 일 (사용자 2026-11-10)")
W5(h, t) => ({ hwnd: h, title: t })
StepsOf(word) {   ; 로그 중 word가 든 줄 수
    global Logs
    n := 0
    for l in Logs
        if InStr(l, word)
            n++
    return n
}
; --- 앞 CSMS 창 판정 (화면 읽기 - F2·Shift+F2·Shift+F1이 씀) ---
Reset([Info()])
FakeTitle := "CSMS - 고객 통합 관리", WinActiveRet := 1
a1 := F2CsmsFrontHwnd()
WinActiveRet := 5, FakeTitleOf := Map(5, "CSMS - 고객 통합 관리")
a2 := F2CsmsFrontHwnd()
FrontIsChrome := false
a3 := F2CsmsFrontHwnd()
FrontIsChrome := true, SoftphoneChromeHwnd := 5
a4 := F2CsmsFrontHwnd()
SoftphoneChromeHwnd := 0, FakeTitleOf := Map(5, "LGE 서비스 Softphone CSMS")
a5 := F2CsmsFrontHwnd()
FakeTitleOf := Map(5, "상담 - Salesforce")
a6 := F2CsmsFrontHwnd()
Check("F2CsmsFrontHwnd: 상담 창 CSMS 탭(1) / 따로 띄운 CSMS 창(5) / 크롬이 아님(메모장 등) 0 / 등록한 소프트폰 창 0 / 제목에 Softphone 0 / 제목에 CSMS 없음 0 · 등록 안 함"
    , a1 "|" a2 "|" a3 "|" a4 "|" a5 "|" a6 "|" CsmsChromeHwnd, "1|5|0|0|0|0|0")
; Shift+F1: 따로 띄운 CSMS 창이 앞 -> 그 창의 CSMS 결과만 읽음 (조회·등록 안 함)
Reset([Info("01011112222", "가", "렌탈")])
WinActiveRet := 5, FakeTitleOf := Map(5, "CSMS - 고객 통합 관리"), FakeScan.csms := CsmsBox("계약자연락처", "01098765432"), InputVal := "01098765432"
FakeScan.resN := 0, FakeScan.resModes := [], FakeScan.resAny := [], FakeScan.resPhones := [], FakeScan.resHs := [], FakeScan.resFn := (n) => CsRes("found")
ShiftF1Read()
Check("Shift+F1 따로 띄운 CSMS 창(5)이 앞 -> 그 창 결과만 읽음 (고객정보 추출·조회 없음·등록 안 함) · HUD CSMS 이름"
    , FakeScan.i "|" CsmsCalls "|" (FakeScan.resHs.Length ? FakeScan.resHs[1] : 0) "|" CurrentCsmsName "|" CsmsChromeHwnd "|" (Runs.Length ? Runs[Runs.Length] : ""), "0|0|5|홍길동|0|완료")
FakeScan.resFn := 0, WinActiveRet := true, FakeTitleOf := Map(), FakeTitle := "상담 - Salesforce"

; --- F1 CSMS 위치 (CsmsGoTo) - ExtractCustomerInfo 안 (조회는 CsmsSearchPhoneStub - 넘겨받은 창 StubH) ---
; ① 등록한 CSMS 창이 살아 있고 제목에 CSMS -> 그 창을 앞으로·그 창에서 조회 (^2 없음)
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "CSMS - 고객 통합 관리")
ExtractCustomerInfo(false)
Check("① 등록한 CSMS 창(5) -> 그 창 앞으로·그 창 조회·^2 없음·로그 'F1   CSMS 위치: 등록한 창' · 결과 완료"
    , JoinArr(ActHs) "|" StubH "|" JoinArr(Sent) "|" LogHas("F1   CSMS 위치: 등록한 창") "|" (Runs.Length ? Runs[1] : ""), "5|5||1|완료")
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, CsmsAlive := false   ; 등록 번호의 창이 없거나 크롬이 아님 (SavedBrowserHwnd 0)
ExtractCustomerInfo(false)
Check("  등록 창이 없음(닫힘·크롬 아님) -> ② 2번 탭 (지금 길)", JoinArr(ActHs) "|" StubH "|" JoinArr(Sent) "|" LogHas("F1   CSMS 위치: 등록한 창"), "1|1|^2|0")
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "CSMS - 고객 통합 관리"), CsmsRet := "입력칸 커서를 읽지 못해(판정 불가) 입력하지 않음"
ExtractCustomerInfo(false)
Check("  ① 조회 실패 -> 완료(CSMS 조회 못 함) · 오류 파일 요소 정보는 CSMS 창(5)", (Runs.Length ? Runs[1] : "") "|" (Stops.Length ? Stops[1].opt.els.hwnd : ""), "완료(CSMS 조회 못 함)|5")
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "CSMS - 고객 통합 관리"), ActFail := Map(5, 1)
ExtractCustomerInfo(false)
Check("  ① 등록 창을 앞으로 못 가져옴 -> 멈춤 이유 · 조회 안 함 · ^2 없음", (Stops.Length ? Stops[1].reason : "") "|" CsmsCalls "|" (Runs.Length ? Runs[1] : "") "|" JoinArr(Sent), "등록한 CSMS 창을 앞으로 가져오지 못함|0|완료(CSMS 조회 못 함)|")
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "Gmail - Chrome")   ; 등록 창의 앞 탭이 CSMS가 아님
ExtractCustomerInfo(false)
Check("  ① 등록 창에 CSMS 화면 없음 -> 앞으로 가져오지 않고 로그 뒤 ② 2번 탭 · 등록은 그대로 (점검 reg-4·csms-1)"
    , JoinArr(ActHs) "|" JoinArr(Sent) "|" StubH "|" LogHas("F1   CSMS 위치: 등록한 창에 CSMS 화면 없음 -> 2번 탭 먼저") "|" CsmsChromeHwnd "|" (Runs.Length ? Runs[1] : ""), "1|^2|1|1|5|완료")
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "Gmail - Chrome"), FakeTitleAfter2 := "", FakeWins := [W5(5, "Gmail - Chrome"), W5(6, "CSMS - 새 창")]
ExtractCustomerInfo(false)
Check("  ① 등록 창에 CSMS 없음 + ② 아님 + ③ 따로 창 1개(6) -> 그 창으로 바꿔 등록·조회 (살아 있는 등록 안 바꿈의 예외) · 로그 '(등록 창을 바꿈)'"
    , CsmsChromeHwnd "|" StubH "|" LogHas("F1   CSMS 위치: 따로 창 자동 등록 (등록 창을 바꿈)"), "6|6|1")
; 점검 docs-6: ② 상담 창을 앞으로 못 가져옴 -> ^2 안 보냄 / ③ 자동 등록한 창을 못 가져옴 -> 등록은 남고 멈춤
Reset([Info("01011112222", "가", "렌탈")])
ActFail := Map(1, 1)
ExtractCustomerInfo(false)
Check("  ② 상담 창 활성화 실패 -> ^2 안 보냄·이유 '상담 창을 앞으로 가져오지 못함'", JoinArr(Sent) "|" (Stops.Length ? Stops[1].reason : "") "|" (Runs.Length ? Runs[1] : ""), "|상담 창을 앞으로 가져오지 못함|완료(CSMS 조회 못 함)")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - 고객")], ActFail := Map(5, 1)
ExtractCustomerInfo(false)
Check("  ③ 자동 등록한 창 활성화 실패 -> 등록은 남음(5)·이유", CsmsChromeHwnd "|" (Stops.Length ? Stops[1].reason : "") "|" CsmsCalls, "5|자동 등록한 CSMS 창을 앞으로 가져오지 못함|0")
; ② 2번 탭 (지금과 같음) - ^2 뒤 제목에 CSMS가 생김
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
c2 := 0
for l in Logs
    if RegExMatch(l, "^F1   CSMS 위치: 2번 탭 \(\d+ms\)$")
        c2++
Check("② 2번 탭 -> 상담 창(1) 앞으로·^2·상담 창에서 조회 · 로그 'F1   CSMS 위치: 2번 탭 (…ms)' 한 줄 · ^1 없음", JoinArr(ActHs) "|" JoinArr(Sent) "|" StubH "|" c2 "|" CsmsChromeHwnd, "1|^2|1|1|0")
; ③ 2번 탭이 CSMS가 아님 (^2 뒤 제목 그대로) -> ^1로 되돌림 -> 따로 띄운 CSMS 창 후보
Reset([Info("01011112222", "가", "렌탈")])
FakeTitleAfter2 := ""
FakeWins := [W5(1, "상담 - Salesforce"), W5(2, "LGE Softphone - Salesforce"), W5(5, "CSMS - 고객 통합 관리"), W5(8, "Gmail")]
ExtractCustomerInfo(false)
Check("③ 후보 1개 -> ^2·^1 -> CSMS 창 자동 등록(5)·그 창 앞으로·그 창 조회 · 결과 완료 · 작업 중이라 툴팁 없음 (로그만 - 0.13.3)"
    , JoinArr(Sent) "|" CsmsChromeHwnd "|" JoinArr(ActHs) "|" StubH "|" (Runs.Length ? Runs[1] : "") "|" (InStr(JoinArr2(Tips), "자동 등록") ? 1 : 0), "^2 ^1|5|1 5|5|완료|0")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - 고객")], WinActiveRet := 0   ; 대기 동안 사용자가 다른 창(엑셀 등)을 누름
ExtractCustomerInfo(false)
Check("  ③ 대기 뒤 상담 창이 앞이 아님 -> ^1 안 보냄·로그 (점검 csms-3·docs-2) · 조회는 그대로", JoinArr(Sent) "|" LogHas("F1   CSMS 위치: 상담 창이 앞이 아니라 ^1 안 보냄") "|" StubH, "^2|1|5")
Check("  로그: '2번 탭 아님 (…ms) -> 후보 1개' · 'REG  CSMS 창 자동 등록 (후보 1개)' · '따로 창 자동 등록' (창 제목 글 없음)"
    , StepsOf("F1   CSMS 위치: 2번 탭 아님 (") "|" StepsOf("-> 따로 띄운 CSMS 창 후보 1개") "|" LogHas("REG  CSMS 창 자동 등록 (후보 1개)") "|" LogHas("F1   CSMS 위치: 따로 창 자동 등록") "|" (LogHas("고객 통합 관리") || LogHas("Gmail") ? 1 : 0), "1|1|1|1|0")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitleAfter2 := "", FakeWins := [W5(1, "CSMS - 상담 창이 CSMS만"), W5(2, "Softphone CSMS - Salesforce"), W5(7, "CSMS 알림")], SoftphoneChromeHwnd := 7
ExtractCustomerInfo(false)
Check("  상담 창(1)·제목 Softphone(2)·등록한 소프트폰 창(7)은 CSMS 후보가 아님 -> 0개 -> 멈춤 '2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창도 없음' · 할 일은 지금 글"
    , (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") : "") "|" (Runs.Length ? Runs[1] : "") "|" CsmsCalls "|" CsmsChromeHwnd
    , "2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창도 없음|CSMS 조회는 직접 (번호는 클립보드에) - 고객정보는 HUD에 넣음|완료(CSMS 조회 못 함)|0|0")
Reset([Info("01011112222", "가", "렌탈")])
FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - A"), W5(6, "CSMS - B")]
ExtractCustomerInfo(false)
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  후보 여럿 -> 멈춤(완료 꼴) · 할 일 'CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1' (F1도 - 점검 csms-7, 40자 안) · 자동 등록·조회 안 함"
    , (Stops.Length ? Stops[1].reason : "") "|" td "|" (StrLen(td) <= 40) "|" CsmsChromeHwnd "|" CsmsCalls "|" (Runs.Length ? Runs[1] : "")
    , "2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창이 2개 (어느 창인지 모름)|CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1|1|0|0|완료(CSMS 조회 못 함)")
Reset([Info()])
FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - A"), W5(6, "CSMS - B")]
FakeScan.cardRet := 0
ShiftF1Read()
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  Shift+F1도 같은 할 일 (세일즈포스 창에서 - CSMS 창이 앞이면 읽기만으로 감, 점검 gap-1)", td "|" (StrLen(td) <= 40), "CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1|1")
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false, FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - 고객")]
ExtractCustomerInfo(false)
Check("  [옵션] CSMS조회 끔 -> ③ 옮기기(자동 등록·앞으로)까지만 · 조회 안 함 · 완료", CsmsChromeHwnd "|" JoinArr(ActHs) "|" CsmsCalls "|" (Runs.Length ? Runs[1] : ""), "5|1 5|0|완료")
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false, FakeTitleAfter2 := "", FakeWins := []
ExtractCustomerInfo(false)
Check("  [옵션] CSMS조회 끔 + 따로 창 0개 -> ^1 없이 2번 탭에 둔 채 '완료' (0.8.0 '2번 탭 이동까지만'과 같음 - 점검 csms-5) · 로그"
    , (Runs.Length ? Runs[1] : "") "|" Stops.Length "|" JoinArr(Sent) "|" LogHas("F1   CSMS 위치: CSMS조회 끔 - 2번 탭에 둠 (따로 띄운 CSMS 창 없음)"), "완료|0|^2|1")
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false, FakeTitleAfter2 := "", FakeWins := [W5(5, "CSMS - A"), W5(6, "CSMS - B")]
ExtractCustomerInfo(false)
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  [옵션] CSMS조회 끔 + 따로 창 여럿 -> 할 일 'CSMS 창 Alt+Q [F3] 등록 (이동은 직접)' (조회 끔에 맞게 - 재점검 docs-3, 40자 안) · 완료(2번 탭 이동 못 함)"
    , td "|" (StrLen(td) <= 40) "|" (Runs.Length ? Runs[1] : ""), "CSMS 창 Alt+Q [F3] 등록 (이동은 직접)|1|완료(2번 탭 이동 못 함)")
; 다음 F1: ③에서 자동 등록한 창이 살아 있으면 ① (바로 그 창)
Reset([Info("01011112222", "가", "렌탈")])
CsmsChromeHwnd := 5, FakeTitleOf := Map(5, "CSMS - 고객"), FakeTitleAfter2 := ""
ExtractCustomerInfo(false)
Check("  ③ 다음 F1은 ① 등록한 창 (^2 없음)", JoinArr(Sent) "|" StubH, "|5")
; 원본 글: ② 기다림 한도 1.5초 x 대기배율 · ③에서만 CSMS 자동 등록 (켤 때·안내 틱은 상담·소프트폰만)
srcG := ""
if RegExMatch(FileRead(A_ScriptDir "\생성\t5_blocks.ahk", "UTF-8"), "s)\nCsmsGoTo\(targetHwnd.*?\n\}", &mG)
    srcG := mG[0]
Check("원본 CsmsGoTo: ② 'WaitUntil(() => TitleCsms(targetHwnd), WaitMs(1500), 50)' · ③ 후보를 먼저 센 뒤 상담 창이 앞일 때만 Send(`"^1`") · WinAutoRegister(cands[1], `"csms`", 1)"
    , (InStr(srcG, "WaitUntil(() => TitleCsms(targetHwnd), WaitMs(1500), 50)") && (p0 := InStr(srcG, "ChromeRoleCands(ChromeWinList(), `"csms`", reg)")) && (p1 := InStr(srcG, "if FakeWinActive(`"ahk_id `" targetHwnd)")) && p0 < p1 && p1 < InStr(srcG, "FakeSend(`"^1`")") && InStr(srcG, "WinAutoRegister(cands[1], `"csms`", 1)")) ? 1 : 0, 1)

; --- 세일즈포스 탭 없음 (탭을 끌어내 상담 창에 CSMS만 남음): ^1 뒤에도 상담 창 제목에 CSMS -> 할 일만 'Alt+Q로 … 다시 등록' (동작은 그대로 멈춤) ---
Reset([Info()])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
ExtractCustomerInfo(false)
Check("세일즈포스 탭 없음: F1 ^1 뒤에도 제목 CSMS + 인입번호 없음 -> 같은 멈춤·할 일 'Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 F1' · 로그 한 줄"
    , (Stops.Length ? Stops[1].reason "|" Stops[1].opt.todo "|" OptGet(Stops[1].opt, "box", false) : "") "|" LogHas("F1   ^1 뒤에도 상담 창 제목에 CSMS")
    , "1번 탭 인입번호 못 찾음(기록 안 함)|Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 F1|1|1")
Reset([Info()])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := "상담 - Salesforce"
ExtractCustomerInfo(false)
Check("  (대조) ^1 뒤 세일즈포스 제목 -> 할 일 지금 글 · 로그 없음", (Stops.Length ? Stops[1].opt.todo : "") "|" LogHas("F1   ^1 뒤에도 상담 창 제목에 CSMS"), "1번 탭 화면을 확인한 뒤 F1을 다시 누르세요|0")
Reset([Info()])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := "", FrontIsChrome := false   ; (앞 창이 메모장 등 - Shift+F1이 CSMS 읽기로 가지 않게)
FakeScan.cardRet := { ok: true, phone: "", why: "'전화번호1' 칸 제목 없음", titleN: 0, linkN: 0, pairN: 0 }
ShiftF1Read()
FakeScan.cardRet := 0
td := Stops.Length ? Stops[1].opt.todo : ""
Check("  Shift+F1 카드 번호 못 찾음 + 제목 CSMS -> 할 일 '… 다시 등록 뒤 Shift+F1' (40자 안)", (Stops.Length ? Stops[1].reason : "") "|" td "|" (StrLen(td) <= 40)
    , "연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 Shift+F1|1")
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := "", FrontIsChrome := true

; --- 0.9.0 점검 reg-6 + 사용자 선택 (2026-11-10): 창을 못 정한 까닭(없음·여럿·CSMS 화면인 창)별 안내 / F1 콜대기 전에 상담 창을 못 정하면 멈춤 ---
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := ""
Reset([Info()])
TargetRet := 0, FakeScan.softN := 0, FakeScan.soft := { r: 1, why: "", reservePressed: false }
ProcessFirstChromeData()
Check("F1 콜대기 전 상담 창 없음 -> 소프트폰처럼 안내창 멈춤 · 업무예약·콜대기 안 누름(읽지도 않음) · 이미 끝난 일 · 할 일 (사용자 선택 '콜대기 전에 멈춤')"
    , (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "box", false) "|" OptGet(Stops[1].opt, "boxTitle", "") "|" OptGet(Stops[1].opt, "done", "") "|" OptGet(Stops[1].opt, "todo", "") : "멈춤 없음") "|" FakeScan.softN "|" IsWaitingCall
    , "상담 브라우저 창을 찾지 못함|1|상담 창 등록 필요|아무것도 누르지 않았습니다 (업무예약·콜대기 안 누름)|상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1|0|0")
Reset([Info()])
TargetRet := 0, FakeScan.softN := 0
WinRoleWhy("main", "multi", 2)
ProcessFirstChromeData()
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  상담 창이 여럿 -> 이유·할 일 '상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록' (40자 안) · 안 누름"
    , (Stops.Length ? Stops[1].reason : "") "|" td "|" (StrLen(td) <= 40) "|" FakeScan.softN, "상담 브라우저 창이 여럿 (자동 등록 안 함)|상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록|1|0")
Reset([Info()])
TargetRet := 0, FakeScan.softN := 0
WinRoleWhy("main", "csms", 1)
ProcessFirstChromeData()
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  CSMS 화면인 창이 있어 못 정함 -> 이유·할 일 '쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1' (40자 안) · 로그 줄"
    , (Stops.Length ? Stops[1].reason : "") "|" td "|" (StrLen(td) <= 40) "|" FakeScan.softN "|" LogHas("REG  상담 창 자동 등록 안 함 - CSMS 화면인 창이 있음 (후보 1개 - Alt+Q로 고름)")
    , "CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함|쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1|1|0|1")
Reset([Info()])
SoftHwndRet := 0
WinRoleWhy("soft", "multi", 2)
ProcessFirstChromeData()
Check("  소프트폰 창이 여럿 -> 이유·할 일 '소프트폰 창이 여럿 - 쓸 창을 누르고 Alt+Q [F2]로 등록'"
    , (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") : ""), "소프트폰 창이 여럿 (자동 등록 안 함)|소프트폰 창이 여럿 - 쓸 창을 누르고 Alt+Q [F2]로 등록")
SoftHwndRet := 7
Reset([Info("01011112222", "가", "렌탈")])
TargetRet := 0
WinRoleWhy("main", "csms", 1)
ExtractCustomerInfo(false, false, 0, 0, "Shift+F1")
td := Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""
Check("  고객정보 추출(Shift+F1) 상담 창 못 정함(CSMS 화면인 창) -> 이유·할 일 '… 등록한 뒤 Shift+F1' (40자 안)"
    , (Stops.Length ? Stops[1].reason : "") "|" td "|" (StrLen(td) <= 40), "CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함|쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 Shift+F1|1")
Reset([Info()])
IsWaitingCall := true, CallWaitSoftMissing := false, SoftHwndRet := 0
WinRoleWhy("soft", "multi", 2)
Tips := []
WatchSoftphoneCall()
Check("  콜대기 감시: 소프트폰 창이 여럿 -> 경고 '⚠️ [F1] 소프트폰 창이 여럿 - 쓸 창에서 Alt+Q [F2] (감시는 계속)'", (Tips.Length ? Tips[1].msg : "") "|" IsWaitingCall, "⚠️ [F1] 소프트폰 창이 여럿 - 쓸 창에서 Alt+Q [F2] (감시는 계속)|1")
SetTimer(WatchSoftphoneCall, 0)
IsWaitingCall := false, CallWaitSoftMissing := false, SoftHwndRet := 7, TargetRet := 1
WinRoleWhy("main", ""), WinRoleWhy("soft", "")
; --- 재확인 멈춤 할 일 (0.13.3: 창 제목 CSMS를 보고 할 일만 바꾸던 0.9.0 점검 gap-2 갈래를 뺌 - 제목과 상관없이 같은 할 일) ---
Reset([Info()])
FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
StaleRecheck := { active: true, hwnd: 1, startTick: A_TickCount - 31000, checks: 99, kind: "noPhone", sec: 10 }
IsMacroRunning := false, IsConfirming := false, FakeIdle := 5000
StalePhoneRecheckTick()
Check("재확인 끝(인입번호 없음) + 상담 창 제목 CSMS -> 할 일 '1번 탭 화면 확인 뒤 F1' (제목을 보지 않음)"
    , (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") : "")
    , "재확인 10초 동안 인입번호가 보이지 않음|1번 탭 화면 확인 뒤 F1")
SetTimer(StalePhoneRecheckTick, 0)

Out("18h) 0.13.2 Shift+F1 화면 밖 '전화번호1' -> 화면 맨 위로 올린 뒤 다시 읽기 (사용자 2026-11-11 '맨 위로 올린 뒤 읽기 (추천)' · 'Shift+F1만 (추천)' / 0.14.0 '처음 읽을 때 바로 (추천)' · 이전 내역 지움 / 실제 ExtractCustomerInfo·ShiftF1Read 블록)")
; 카드 읽기 흉내: 맨 위로(FakeScan.ContactCardScrollTop)를 부르기 전에는 '전화번호1'이 화면 밖(offN) -> 부른 뒤에는 hit이면 번호 찾음
T132Card(off, hit := false) => hit ? { ok: true, phone: "01055556666", why: "", titleN: 1, linkN: 2, pairN: 1, offN: 0, offEls: [] }
    : { ok: true, phone: "", why: "'전화번호1' 칸 제목 없음", titleN: 0, linkN: 1, pairN: 0, offN: off, offEls: [] }
T132Set(off, afterHit, topRet := 1) {
    FakeScan.cardRet := 0, FakeScan.cardN := 0, FakeScan.topN := 0, FakeScan.topRet := topRet, FakeScan.topAt := 0
    FakeScan.cardFn := (n) => T132Card(FakeScan.topN ? (afterHit ? 0 : off) : off, FakeScan.topN && afterHit)
}
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := "", FrontIsChrome := true
Reset([Info("01011112222", "가", "렌탈")])
T132Set(1, true)
ShiftF1Read()
Check("화면 밖 '전화번호1' 1개 -> 처음 카드 읽기에서 바로 맨 위로 1번 (0.14.0) · 다음 읽기가 카드 번호로 진행 · 로그 (개수만 - 번호 없음) · 멈춤 없음"
    , FakeScan.topN "|" FakeScan.topAt "|" CurrentPhoneNumber "|" (Runs.Length ? Runs[Runs.Length] : "") "|" Stops.Length
    . "|" LogN("F1   Shift+F1 연락처 카드 '전화번호1'이 화면 밖 (1개) -> 화면 맨 위로 1곳 -> 다시 읽음") "|" ((LogHas("01055556666") || LogHas("5555")) ? 1 : 0)
    , "1|1|01055556666|완료|0|1|0")
Reset([Info("01011112222", "가", "렌탈")])
T132Set(0, false)
CurrentCustomerName := "앞고객", CurrentPhoneNumber := "01000000000", CurrentArsVerified := true, LastRecordedPhone := "01077770000", CurrentProductGroup := "정수기"   ; (Reset이 앞 계약번호·인입유형·CSMS 값도 둠)
ShiftF1Read()
Check("  화면 밖 제목 없음 -> 맨 위로 안 함 · 지금 멈춤·로그 그대로 (꼬리 없음)"
    , FakeScan.topN "|" (Stops.Length ? Stops[1].reason : "멈춤 없음") "|" LogN("화면 밖") "|" LogN("맨 위로")
    . "|" LogHas("F1   Shift+F1 연락처 카드 번호 못 찾음 - '전화번호1' 칸 제목 없음 (제목 0개 · 링크 1개 · 짝 0개)")
    , "0|연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|0|0|1")
Check("  0.14.0 Shift+F1(상담 탭) -> 시작 때 이전 내역 지움 (인입·CSMS·계약번호·제품군 - 사용자 '이전내역 초기화하고 진행') · 직전 고객 비교 기준은 그대로 · 알림 줄 꼬리"
    , CurrentCustomerName "|" CurrentPhoneNumber "|" CurrentArsType "|" CurrentArsVerified "|" CurrentCsmsName "|" CurrentBirthDate "|" CurrentContractNo "|" CurrentProductGroup "|" LastRecordedPhone
    . "|" LogHas("F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (업무예약·콜대기 안 건드림 · 이전 내역 지움)")
    , "|||0|||||01077770000|1")
Reset([Info("01011112222", "가", "렌탈")])
FakeScan.cardRet := 0, FakeScan.cardN := 0, FakeScan.topN := 0, FakeScan.topAt := 0
FakeScan.cardFn := (n) => { ok: true, phone: "", why: "'전화번호1' 짝 없음", titleN: 1, linkN: 0, pairN: 0, offN: 1, offEls: [] }
ShiftF1Read()
Check("  0.14.0 화면 안 '전화번호1' 제목이 있으면(titleN 1) 화면 밖 제목이 있어도 맨 위로 안 함 · 꼬리 없음", FakeScan.topN "|" LogN("화면 밖"), "0|0")
Reset([Info("01011112222", "가", "렌탈")])
T132Set(2, false)
ShiftF1Read()
Check("  맨 위로 올린 뒤에도 못 찾음 -> 맨 위로는 1번만 (이어지는 읽기에서 되풀이 안 함) · 지금 멈춤 + 꼬리 '화면 밖 2개 · 맨 위로 1곳' · 할 일 그대로"
    , FakeScan.topN "|" (Stops.Length ? Stops[1].reason "|" OptGet(Stops[1].opt, "todo", "") : "멈춤 없음") "|" CurrentPhoneNumber "|" CsmsCalls
    . "|" LogN("-> 화면 맨 위로 1곳 -> 다시 읽음") "|" (FakeScan.cardN >= 2 ? 0 : 1)
    . "|" LogHas("F1   Shift+F1 연락처 카드 번호 못 찾음 - '전화번호1' 칸 제목 없음 (제목 0개 · 링크 1개 · 짝 0개 · 화면 밖 2개 · 맨 위로 1곳)")
    , "1|연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|세일즈포스 연락처 카드 확인 뒤 Shift+F1||0|1|0|1")
Reset([Info("01011112222", "가", "렌탈")])
T132Set(1, false, 0)
ShiftF1Read()
Check("  올릴 스크롤 없음(이미 맨 위·스크롤 칸 없음 - 0곳) -> 로그 한 줄 · 지금 멈춤 + 꼬리 '맨 위로 0곳'"
    , FakeScan.topN "|" (Stops.Length ? Stops[1].reason : "멈춤 없음")
    . "|" LogN("F1   Shift+F1 연락처 카드 '전화번호1'이 화면 밖 (1개) -> 올릴 스크롤 없음 (이미 맨 위·스크롤 칸 없음)") "|" LogN("다시 읽음")
    . "|" LogHas("(제목 0개 · 링크 1개 · 짝 0개 · 화면 밖 1개 · 맨 위로 0곳)")
    , "1|연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)|1|0|1")
; F1 발신중 넘김 (0.13.1 - ProcessFirstChromeData -> ShiftF1Read) = 키를 눌러 시작한 길 -> 맨 위로 함
Reset([Info("01012345678", "가")])
FakeTitle := "상담 - Salesforce", FakeScan.soft := { r: 2, why: "", reservePressed: false, dial: true }
T132Set(1, true)
ProcessFirstChromeData()
Check("  F1 발신중 넘김(Shift+F1 길) -> 맨 위로 1번 · 카드 번호로 진행 · 콜대기 안 검 · 0.14.0 이전 내역 지움 (같은 길)"
    , FakeScan.topN "|" CurrentPhoneNumber "|" LogN("-> 화면 맨 위로 1곳 -> 다시 읽음") "|" IsWaitingCall "|" Stops.Length "|" LogN("· 이전 내역 지움)"), "1|01055556666|1|0|0|1")
FakeScan.soft := { r: 1, why: "", reservePressed: false }
; 콜대기 감시가 발신중으로 잡아 부른 길 (WatchSoftphoneCall -> ShiftF1Read(true)) = 저절로 부른 길 -> 올리지 않음 (개발자 결정) · 지금처럼 멈춤
SwReset()
CallSetup()
T132Set(1, true)
SwTicks(["발신중"])
Check("  콜대기 감시가 발신중으로 잡아 부른 길 -> 맨 위로 안 함 · 건너뜀 로그 한 줄 (개수만) · 지금 멈춤 + 꼬리 '맨 위로 안 함'"
    , FakeScan.topN "|" IsWaitingCall "|" (Stops.Length ? Stops[1].reason : "멈춤 없음") "|" CurrentPhoneNumber
    . "|" LogN("F1   Shift+F1 연락처 카드 '전화번호1'이 화면 밖 (1개) -> 콜대기 감시가 부른 길이라 맨 위로 올리지 않음") "|" LogN("다시 읽음")
    . "|" LogHas("(제목 0개 · 링크 1개 · 짝 0개 · 화면 밖 1개 · 맨 위로 안 함)")
    , "0|0|연락처 카드 번호 못 찾음 ('전화번호1' 칸 제목 없음)||1|0|1")
Check("  0.14.0 콜대기 감시 길도 이전 내역 지움 (같은 길 모두) · 직전 고객 비교 기준 그대로", CurrentContractNo "|" CurrentArsType "|" CurrentCsmsName "|" LastRecordedPhone "|" LogN("· 이전 내역 지움)"), "|||01099990000|1")
StopStalePhoneRecheck(), SetTimer(StalePhoneRecheckTick, 0)
SwReset()
SetTimer(WatchSoftphoneCall, 0)
SoftphoneChromeHwnd := 0, CallWaitDial := false
FakeScan.cardFn := 0, FakeScan.cardRet := 0, FakeScan.cardN := 0, FakeScan.topN := 0, FakeScan.topRet := 1
Out(fails ? "실패 " fails "건" : "모두 통과")
ExitApp(fails ? 1 : 0)

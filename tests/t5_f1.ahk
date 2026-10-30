#NoTrayIcon
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [5단계 흉내 실행] f1w_mock_test.ahk의 DraftExtract·SoftReservePlan·RecheckDone을 실제 v7 블록(make_t5.ps1 -> t5_blocks.ahk)으로 바꾼 것
;  - 창·키·클립보드·크롬을 건드리지 않음 (Send·클립보드·창 함수·FlowScan은 가짜)
#Include t5_blocks.ahk

; ---------- 가짜 전역·함수 ----------
global IsMacroRunning := false, IsConfirming := false, MacroName := "", StopRecorded := false, BgStopNote := ""
global WaitScale := 0.1   ; 시험을 빠르게 (한도 x 0.1 - 최소 횟수는 그대로)
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentContractNo := "", CurrentProductGroup := ""
global LastRecordedPhone := "", CallWaitBasePhone := "", AiClickContract := "", CsmsLookupOn := true, StaleRecheckSec := 10
global IsWaitingCall := false, CallDeferNoticed := false, CallDeferPending := false
global CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSawWait := false, CallWaitAfterCnt := 0
global StaleRecheck := { active: false, hwnd: 0, startTick: 0, checks: 0, kind: "samePhone", sec: 10 }
global FakeClipboard := "", FakeIdle := 5000, Sent := [], Tips := [], Logs := [], Stops := [], Runs := []
global NoteRet := "", NoteSent := false, NoteCalls := 0, CsmsRet := "", CsmsNoteRet := "", CsmsCalls := 0, ReCalls := []
global SoftHwndRet := 7, SoftResult := 0, WatcherNotice := "", InCallRet := 0, InCallStatus := "", FocusRet := false, FocusName := ""
global TargetRet := 1, ActivateRet := true, WinExistRet := true
global FocusCt := 50004, FocusVal := "", EchoText := false, CsmsClicks := [], ClickHook := 0   ; 7.0.3 연락처 종류 키보드 시험 (커서 종류·값 / 입력 글자를 커서 칸 값으로 / 누른 요소 / 누를 때 할 일)
global CallWaitSoftWarn := { tick: 0, run: 0, seq: 0 }, MacroStartTick := 0, TipSeq := 0   ; (2차 점검 R3·G2·3차 T1 - 못 찾음 경고 뒤 다른 안내가 떴는지)
; 7.3.0 F1 CSMS 기능 1·2 시험: 생년월일 변수 / CsmsSearchPhone out 흉내 / 둘째 줄 넣기 흉내 / 입력칸 값 / 메모장 본문·커서 흉내
global CurrentBirthDate := "", CsmsOutRet := 0, NoteAtCsms := "", SecondCalls := 0, SecondRet := "", SecondSent := false, SecondArgs := [], ActN := 0
global InputVal := "", InputClearOnKind := false, BtnClicks := 0, LastPasteTick := 0
global NoteHwndRet := 5, NoteText := "", NoteSel := -1, SelRet := "", SelOk := true, NotePasteOn := true, NoteMsgs := [], ClipWaitRet := true
; 7.6.0 HUD 새 값 (인입유형·CSMS 이름·종류·주소) / HUD 갱신 수·그때 CSMS 이름
global CurrentArsType := "", CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", HudN := 0, HudCsmsSeen := [], CurrentArsVerified := false, NoteFirstArg := ""   ; (+ H7 본인확인·업무.txt 첫 줄 이름 칸)

FakeSend(k) {
    global Sent
    Sent.Push(k)
}
FakeSendText(k) {
    global FocusVal, EchoText, InputVal
    FakeSend("TEXT")
    if (EchoText)   ; 7.0.3 시험: 입력한 글자가 커서 칸 값이 됨 (7.3.0: 입력칸 값으로도 남음 - 실사용자 다시 조회 시험)
        FocusVal := k, InputVal := k
}
FakeSendInput(k) {   ; 7.3.0: 메모장 ^v 흉내 - 커서 자리(NoteSel)에 클립보드 글을 끼워 넣음 (NotePasteOn 거짓이면 반영 안 됨)
    global NoteText, NoteSel, NotePasteOn, FakeClipboard
    FakeSend(k)
    if (k == "^v" && NotePasteOn && NoteSel >= 0)
        NoteText := SubStr(NoteText, 1, NoteSel) FakeClipboard SubStr(NoteText, NoteSel + 1)
}
; 7.3.0 메모장 흉내 (WriteNotepadSecondLine): 창 5 / 본문 칸 77 / EM_SETSEL(0xB1)은 SelOk면 커서 자리를 바꿈 / EM_GETSEL(0xB0)은 SelRet(""이면 커서 자리 두 번)
GetWorkNotepadHwnd() => NoteHwndRet
SelectWorkNotepadTab() => 0
NoteEditCtl(h) => { hwnd: 77 }
NoteBodyIds(eb) => [77]
FakeControlFocus(*) => 0
FakeControlGetFocus(*) => 77
FakeControlGetHwnd(*) => 77
FakeControlGetText(*) => NoteText
FakeSendMessage(msg, wp := 0, lp := 0, ctl := "", win := "") {
    global NoteSel, SelRet, SelOk, NoteMsgs
    NoteMsgs.Push(Format("0x{:X}", msg))
    if (msg == 0xB1 && SelOk)
        NoteSel := wp
    if (msg == 0xB0)
        return (SelRet != "") ? SelRet : (NoteSel | (NoteSel << 16))
    return 0
}
FakeClipWait(*) => ClipWaitRet   ; (7.3.0 점검 f1note-2: 거짓이면 클립보드에 안 들어감 흉내)
FakeToolTip(*) => 0
FakeMsgBox(*) => ""
FakeWinExist(*) => WinExistRet
FakeWinActive(*) => true
; 창 제목 (최적화 F1-3 시험): FakeTitle = 처음 제목 / FakeTitleAfter1 = ^1을 보낸 뒤 제목 ("" = 바뀌지 않음) / TitleReads = 읽은 수
;  (1~4절은 1번 탭 제목, 5절 ProcessFirstChromeData·11절 CsmsSearchPhone은 예전처럼 CSMS 제목)
global FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := "", TitleReads := 0
FakeWinGetTitle(*) {
    global FakeTitle, FakeTitleAfter1, Sent, TitleReads
    TitleReads++
    if (FakeTitleAfter1 != "")
        for k in Sent
            if (k == "^1")
                return FakeTitleAfter1
    return FakeTitle
}
FakeWinGetMinMax(*) => 0
Tip(msg, ms := 2000) {
    global Tips, TipSeq
    TipSeq += 1   ; 라이브러리 Tip처럼 순번 (3차 점검 T1)
    Tips.Push({ msg: msg, ms: ms })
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
ActivateWin(*) {   ; 7.3.0: 부른 수 (둘째 줄 뒤 상담 크롬 창을 앞으로)
    global ActN, ActivateRet
    ActN++
    return ActivateRet
}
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
    global IsWaitingCall
    IsWaitingCall := false
}
StartSoftphoneCallWatcher(notice := "") {
    global WatcherNotice, IsWaitingCall
    WatcherNotice := notice, IsWaitingCall := true
}
IsSoftphoneInCall(h, &status := "") {
    global InCallStatus
    status := InCallStatus
    return InCallRet
}
WriteToNotepad(phone, name, ars, &pasteSent := false) {
    global NoteRet, NoteSent, NoteCalls, NoteFirstArg
    NoteCalls++
    NoteFirstArg := name   ; 7.6.0 H7 시험: 업무.txt 첫 줄 이름 칸 ('이름(확인)' 판정이 HUD와 같은지)
    pasteSent := NoteSent
    return NoteRet
}
CsmsSearchPhoneStub(h, p, &note := "", &out := 0) {   ; 7.3.0: out (CsmsOutRet - 0이면 예전 시험처럼 결과 상태 없음) / 부를 때의 '이미 끝난 일'
    global CsmsRet, CsmsNoteRet, CsmsCalls, CsmsOutRet, NoteAtCsms, BgStopNote
    CsmsCalls++
    NoteAtCsms := BgStopNote
    note := CsmsNoteRet
    out := CsmsOutRet
    if (IsObject(CsmsOutRet) && CsmsOutRet.HasOwnProp("stage"))   ; 점검 f1note-4 흉내: 실제 CsmsSearchPhone처럼 '조회' 뒤 이미 끝난 일을 바꿈
        BgStopNote := CsmsOutRet.stage
    return CsmsRet
}
WriteNotepadSecondLineStub(first, second, &pasteSent := false) {   ; 7.3.0: ExtractCustomerInfo 안의 둘째 줄 넣기 흉내
    global SecondCalls, SecondRet, SecondSent, SecondArgs, FakeClipboard
    SecondCalls++, SecondArgs := [first, second]
    pasteSent := SecondSent
    if (SecondSent)
        FakeClipboard := "`r`n" second   ; 실제 함수처럼 ^v를 보냈으면 클립보드는 줄바꿈 + 둘째 줄
    return SecondRet
}
SafeClick(t, post := 50) {   ; 7.0.3 시험: 누른 요소(tag)를 적고, ClickHook이 있으면 그 요소로 부름 (늘 성공)
    global CsmsClicks, ClickHook
    CsmsClicks.Push((IsObject(t) && t.HasOwnProp("tag")) ? t.tag : "?")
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
    static NameShown(n, lab := -1) => (n == "입력하세요.") ? n : "(이름 " StrLen(n) "자)"
    static GetValue(el, &hasPat := false) => InputVal   ; 7.3.0: 입력칸 값 (실사용자 다시 조회 - 번호가 남았는지)
}
; 7.3.0 CSMS 결과 읽기 흉내 (ScanCsmsResult 모양) - kind: "found" / "none" / "other"(다른 고객 결과 - 있음·없음 아님) / "fail"(읽기 실패)
;  - 점검 csms-1: 서명(_sig - 흉내 ScanCsmsResult가 &sig로 넘김) / ready 거짓 = 계약 목록 안 그려짐
;    con: "" = 종류마다 기본 (found 새 계약 / other 앞 고객 계약) / "old" = 앞 고객 계약 그대로 / "none" = 계약 목록 '조회결과가 없습니다'뿐
;    cust: "" = 종류마다 기본 (found 새 고객 / other 앞 고객) / "old" = 앞 고객 줄 그대로
CsRes(kind, ready := true, con := "", cust := "") {
    r := { ok: kind != "fail", found: kind == "found", none: kind == "none", contractReady: ready, groupHit: kind == "found", contractHit: false
        , hdrN: 9, custHdr: true, nameCellN: (kind == "found") ? 1 : 0, custRowN: 1, contractCellN: 1, addrCellN: 1, noResN: (kind == "none") ? 2 : 0, noResCust: (kind == "none") ? 1 : 0
        , name: (kind == "found") ? "홍길동" : "", birth: (kind == "found") ? "19900101" : "", addr: (kind == "found" && con != "none") ? "서울 A동" : "" }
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
    static resFn := 0, resN := 0, resModes := [], resTicks := []   ; 7.3.0: 결과 읽기 흉내 (resFn(n) - 없으면 늘 결과 있음) / 읽은 수 / 넘겨받은 mode / 읽은 시각
    static ScanCsmsResult(h, phone, mode := "", &sig := 0) {
        this.resN++, this.resModes.Push(mode), this.resTicks.Push(A_TickCount)
        r := this.resFn ? this.resFn.Call(this.resN) : CsRes("found")
        sig := r.HasOwnProp("_sig") ? r._sig : 0
        return r
    }
    static seq := [], i := 0, soft := 0, csms := 0, ticks := [], csmsFn := 0, listFn := 0   ; csmsFn·listFn: 7.0.3 연락처 종류 시험 (있으면 그 함수 결과)
    static ExtractCustomerInfo(h) {
        this.i++
        this.ticks.Push(A_TickCount)   ; 읽은 시각 (최적화 F1-2 - 보완 첫 읽기가 200ms 쉰 뒤인지)
        return this.seq[Min(this.i, this.seq.Length)]
    }
    static SoftphoneReserveAndCallWait(h) => this.soft
    static ScanCsmsPhoneSearch(h) => this.csmsFn ? this.csmsFn.Call() : this.csms
    static ScanCsmsListOption(h, want := "", combo := 0) => this.listFn ? this.listFn.Call(want) : { opt: 0, any: false, hi: 0, hiY: -1, n: 0 }   ; (7.3.0: 고를 값도 넘김)
}
Info(phone := "", name := "", ars := "", arsSeen := false, verified := false, arsNameY := false, src := "인사말")
    => { phone: phone, name: name, nameSrc: (name != "" ? src : ""), ars: ars, arsSeen: arsSeen, verified: verified, arsNameY: arsNameY }
HasSent(key) {
    global Sent
    for k in Sent
        if (k == key)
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
    FakeScan.seq := seq, FakeScan.i := 0, FakeScan.ticks := [], TitleReads := 0
    Sent := [], Tips := [], Logs := [], Stops := [], Runs := [], ReCalls := [], NoteCalls := 0, CsmsCalls := 0
    NoteRet := "", NoteSent := false, CsmsRet := "", CsmsNoteRet := "", CsmsLookupOn := true, TargetRet := 1, ActivateRet := true
    CurrentPhoneNumber := "", LastRecordedPhone := "", CallWaitBasePhone := "", CurrentContractNo := "99999999", StopRecorded := false
    FakeClipboard := ""
    CsmsOutRet := 0, NoteAtCsms := "", SecondCalls := 0, SecondRet := "", SecondSent := false, SecondArgs := [], ActN := 0, CurrentBirthDate := "옛생일"   ; 7.3.0
    CurrentArsType := "옛유형", CurrentCsmsName := "옛이름", CurrentCsmsKind := "계약자", CurrentCsmsAddr := "옛주소", HudN := 0, HudCsmsSeen := [], CurrentArsVerified := "옛"   ; 7.6.0 (앞 고객 값 - H7은 기록 성공 때만 바뀌는지 보려고 "옛")
}
; ExtractCustomerInfo 안의 CsmsSearchPhone 호출은 make_t5.ps1이 CsmsSearchPhoneStub으로 바꿈 (실제 CsmsSearchPhone은 아래 D1 시험에서 따로)

Out("1) ExtractCustomerInfo - 1차·2차·보완 (DraftExtract 대신 실제 블록)")
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
Check("1차 완료: 번호", CurrentPhoneNumber, "01011112222")
Check("1차 완료: 2차 없음 (Ctrl+1 안 보냄)", Sent.Length >= 1 && Sent[1] == "^1", 0)
Check("1차 완료: 업무.txt 1번", NoteCalls, 1)
Check("1차 완료: 결과", Runs.Length ? Runs[Runs.Length] : "", "완료")
lastTip := Tips.Length ? Tips[Tips.Length].msg : ""
Check("  완료 툴팁이 떴고 고객 정보 없음 (번호·이름·ARS) - 문구는 16절(결과 있음·없음)에서", (InStr(lastTip, "✅ [F1] 완료") == 1 && !InStr(lastTip, "0101111") && !InStr(lastTip, "가 렌탈") && !InStr(lastTip, "`n")) ? 1 : 0, 1)   ; (점검 fix-5: 빈 글이면 실패)
Check("직전 계약번호 지움 (c97)", CurrentContractNo, "")
Check("클립보드 = 전화번호", FakeClipboard, "01011112222")
Check("고객명 출처 로그 (#37)", Logs.Length && InStr(Logs[Logs.Length], "고객명 출처 인사말") ? 1 : 0, 1)
Check("1번 탭 제목: 1차 그대로 (제목 판정 1번·읽기 1번 - 최적화 F1-3)", TitleReads "/" FakeScan.i, "1/1")

Reset([Info(), Info(), Info("01033334444", "나", "", true, false, false, "탭")])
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
Reset([Info("01099990000", "옛", "x")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(false)
Check("수동 F1은 직전 번호도 기록", CurrentPhoneNumber, "01099990000")
Reset([Info()])
ExtractCustomerInfo(false)
Check("번호 못 찾음 -> 안내창 멈춤", Stops.Length && Stops[1].reason == "1번 탭 인입번호 못 찾음(기록 안 함)" && Stops[1].opt.box ? 1 : 0, 1)
Check("  7.4.0 안내창 둘째 줄 할 일 (tip 없음)", OptGet(Stops[1].opt, "todo", "") "|" Stops[1].opt.HasOwnProp("tip"), "1번 탭 화면을 확인한 뒤 F1을 다시 누르세요|0")
Check("  수동이면 계약번호 안 지움", CurrentContractNo, "99999999")
Reset([Info()])
ExtractCustomerInfo(true, false, 0, 0, true)
Check("미룬 통화 끝남 + 번호 없음 -> 툴팁 (안내창 아님 - 7.4.0: 안내 문구·시간 인자 없음)", Stops.Length ? (OptGet(Stops[1].opt, "box", false) "|" Stops[1].opt.HasOwnProp("tip") "|" Stops[1].opt.HasOwnProp("ms")) : "", "0|0|0")
EndedTodo := "이 통화는 업무.txt에 직접 적기 - 지금 F1은 콜대기를 누름"
Check("  7.4.0 점검 tips-2: 할 일(TODO 로그) = 업무.txt에 직접 적기 (F1 다시 아님)", OptGet(Stops[1].opt, "todo", ""), EndedTodo)
Reset([Info("01099990000", "옛")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(true, false, 0, 0, true)
Check("미룬 통화 끝남 + 직전 고객 화면 -> 할 일도 업무.txt에 직접 (재인입 F1 아님)", (Stops.Length ? Stops[1].reason : "") "|" (Stops.Length ? OptGet(Stops[1].opt, "todo", "") : ""), "화면이 직전 고객 번호(기록 안 함)|" EndedTodo)
Reset([Info()])
TargetRet := 0
ExtractCustomerInfo(false)
Check("상담 창 없음 -> 안내창 멈춤", Stops.Length ? Stops[1].reason : "", "상담 크롬 창을 찾지 못함")
Check("  7.4.0 안내창 할 일", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "", "상담 창을 누르고 Alt+Q로 등록한 뒤 F1")
Reset([Info()])
TargetRet := 0
ExtractCustomerInfo(true, false, 0, 0, true)
Check("7.4.0 점검 sweep-3: 미룬 통화 끝남 + 상담 창 없음 -> 할 일 '업무.txt에 직접' (Alt+Q 뒤 F1 아님)", (Stops.Length && Stops[1].opt.box) ? OptGet(Stops[1].opt, "todo", "") : "", EndedTodo)
Reset([Info()])
ActivateRet := false
ExtractCustomerInfo(true, false, 0, 0, true)
Check("  미룬 통화 끝남 + 상담 창 앞으로 실패 -> 같은 할 일", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "", EndedTodo)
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
Check("  ^1 뒤 제목 바뀜을 바로 봄 (제목 읽기 = 판정 1 + 바뀜 1)", TitleReads, 2)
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
Check("재확인 틱 화면(preInfo)은 CSMS 제목이어도 그대로 씀 (제목 안 읽음·^1 없음)", TitleReads "/" (HasSent("^1") ? 1 : 0), "0/0")
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := ""

Out("4) 업무.txt 실패·CSMS (B1 멈춤 한 길)")
Reset([Info("01011112222", "가", "렌탈")])
NoteRet := "업무.txt 본문을 읽을 수 없어 기록하지 않았습니다.", NoteSent := false
ExtractCustomerInfo(false)
Check("업무.txt 실패 -> 안내창 멈춤", Stops.Length && Stops[1].opt.box ? Stops[1].reason : "", "업무.txt 본문을 읽을 수 없어 기록하지 않았습니다.")
Check("  ^v 전 실패 -> 클립보드 = 기록할 줄", FakeClipboard, "01011112222 가 렌탈")
Check("  7.4.0 안내창 할 일 '클립보드에 있음' (기록할 줄은 안내창에 없음 - tip 인자 없음)", OptGet(Stops[1].opt, "todo", "") "|" Stops[1].opt.HasOwnProp("tip"), "클립보드에 있음 - 업무.txt 맨 위에 Ctrl+V|0")
Check("  CSMS 안 감", CsmsCalls, 0)
Reset([Info("01011112222", "가", "렌탈")])
NoteRet := "업무.txt 맨 윗줄에 기록된 것을 확인하지 못했습니다.", NoteSent := true
ExtractCustomerInfo(false)
Check("^v 보낸 뒤 확인 안 됨 -> 클립보드 그대로", FakeClipboard, "")
Check("  제목 '확인 필요'", Stops[1].opt.boxTitle, "업무.txt 기록 확인 필요")
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "입력칸 커서를 읽지 못해(판정 불가) 입력하지 않음"
ExtractCustomerInfo(false)
Check("CSMS 못 함 -> 결과 '완료(CSMS 조회 못 함)'", Runs.Length ? Runs[1] : "", "완료(CSMS 조회 못 함)")
Check("  오류 기록 (StopMacro)", Stops.Length ? Stops[1].opt.step : "", "CSMS 조회")
Check("  2번 탭 Ctrl+2", Sent.Length ? Sent[Sent.Length] : "", "^2")
Check("  7.4.0 점검 lib-2·tips-3: 완료 툴팁 낱말·할 일 (TODO 로그 - F1 다시 누르지 않기)", Stops.Length ? (OptGet(Stops[1].opt, "tipWord", "") "|" OptGet(Stops[1].opt, "todo", "")) : ""
    , "CSMS 못 함|CSMS 조회는 직접 (전화번호는 클립보드에) - 기록은 끝남, F1 다시 누르지 않기")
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
Check("  7.4.0 완료 툴팁 한 줄 (못 바꾼 이유 글은 안 보임)", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 - CSMS 조회 · 종류 못 바꿈")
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
Check("  fix-5 실제 콜대기 시작: 평소 안내를 0초(계속) + 감시 0.2초", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : "") "|" (RealWatcherTimers.Length ? RealWatcherTimers[1] : ""), "📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)|0|200")
Tips := []
RealStartSoftphoneCallWatcher(CallWaitTipText(true))
Check("  fix-5 콜대기 단추 못 누름: notice가 안내를 대신함 (덧붙이지 않음·0초)", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : ""), "⚠️ [F1] 콜대기 못 누름·감시 중 (F1: 기록 / Esc 두 번: 취소)|0")
IsWaitingCall := false
Check("  결과", Runs.Length ? Runs[1] : "", "완료(콜대기 단추 실행 못 함)")
StopSoftphoneCallWatcher()
Reset([Info()])
FakeScan.soft := { r: 1, why: "", reservePressed: false }
ProcessFirstChromeData()
Check("정상 -> 감시 시작, 안내 앞말 없음", WatcherNotice, "")
StopSoftphoneCallWatcher()

Out("6) CallWaitEsc (Q1 답 나)")
IsWaitingCall := true, CallDeferPending := false, CallWaitEscTick := 0, Tips := []
Check("Esc 1번 -> 취소 안 함", CallWaitEsc(1000), 0)
Check("  7.4.0 점검 sweep-1: 계속 떠 있는 안내 '빠르게(0.5초 안)'·'F1: 기록'", (Tips.Length ? Tips[Tips.Length].msg "|" Tips[Tips.Length].ms : ""), "ℹ️ [F1] Esc 빠르게(0.5초 안) 한 번 더 = 콜대기 취소 / F1: 기록|0")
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
Check("  평소 콜대기 안내로 되돌림 (점검 M1)", Tips.Length == 2 && Tips[2].ms == 0 && Tips[2].msg == CallWaitTipText() ? 1 : 0, 1)
Check("  '대기' 봄", CallWaitSawWait, 1)
WatchSoftphoneCall()
Check("  찾은 상태가 이어지면 안내 다시 안 띄움", Tips.Length, 2)
; [2차 점검 R3·G2] 되돌리기는 못 찾음 경고가 아직 떠 있을 때만 - 그 밖에는 지금 안내를 덮지 않음
LostThenBack(setup, undo) {   ; 못 찾음(경고) -> setup -> 다시 찾음 -> undo / 반환: 다시 찾을 때 띄운 툴팁 수
    global SoftHwndRet, Tips
    SoftHwndRet := 0
    WatchSoftphoneCall()
    setup.Call()
    n := Tips.Length
    SoftHwndRet := 7
    WatchSoftphoneCall()
    undo.Call()
    return Tips.Length - n
}
; (최상위 fat arrow 안의 대입은 그 arrow의 지역 변수 - ahk-dev 함정 -> global을 선언한 이름 있는 함수로)
Nop() => 0
NewTask() {
    global MacroStartTick
    MacroStartTick += 1   ; 다른 작업이 시작됨 (BeginMacro가 MacroStartTick을 바꿈)
}
OldWarn() {
    global CallWaitSoftWarn
    CallWaitSoftWarn.tick -= 5000
}
ConfOn() {
    global IsConfirming
    IsConfirming := true
}
ConfOff() {
    global IsConfirming
    IsConfirming := false
}
PopOn() => (PopupManager.IsOpen := true)
PopOff() => (PopupManager.IsOpen := false)
DeferOn() {
    global CallDeferPending
    CallDeferPending := true, PopupManager.Busy := true   ; (Busy: 미룬 통화 1회 기록 갈래로 가지 않게)
}
DeferOff() {
    global CallDeferPending
    CallDeferPending := false, PopupManager.Busy := false
}
EscOnce() => CallWaitEsc(A_TickCount)
EscClear() {
    global CallWaitEscTick
    CallWaitEscTick := 0
}
Check("  경고 중 다시 찾음 -> 되돌림 (기준)", LostThenBack(Nop, Nop), 1)
Check("  그 사이 다른 작업이 시작됨 -> 안 덮음", LostThenBack(NewTask, Nop), 0)
Check("  경고 4초가 지남(경고가 사라짐) -> 되돌림 (3차 점검 T1)", LostThenBack(OldWarn, Nop), 1)
OtherTip() => Tip("⚠️ 다른 작업 안내", 3000)
Check("  그 사이 다른 Tip이 뜸 -> 안 덮음 (T1)", LostThenBack(OtherTip, Nop), 0)
Check("    다음 틱에도 안 덮음 (기록 지움)", (n := Tips.Length, WatchSoftphoneCall(), Tips.Length - n), 0)
Check("  안내창(IsConfirming) -> 안 덮음", LostThenBack(ConfOn, ConfOff), 0)
Check("    안내창이 닫힌 다음 틱에 되돌림 (기록을 둠)", (n := Tips.Length, WatchSoftphoneCall(), Tips.Length - n), 1)
Check("  선택 팝업 열림 -> 안 덮음", LostThenBack(PopOn, PopOff), 0)
Check("    팝업이 닫힌 다음 틱에 되돌림", (n := Tips.Length, WatchSoftphoneCall(), Tips.Length - n), 1)
Check("  미룬 통화 있음 -> 안 덮음", LostThenBack(DeferOn, DeferOff), 0)
Check("  그 사이 Esc 안내 -> 그 안내를 안 덮음", LostThenBack(EscOnce, EscClear), 0)
Check("  감시는 계속", IsWaitingCall, 1)
InCallStatus := "후처리"
WatchSoftphoneCall()
WatchSoftphoneCall()
Check("'후처리' 2번 -> 감시 끝", IsWaitingCall, 0)
SetTimer(WatchSoftphoneCall, 0)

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
Check("  재확인 꺼짐", StaleRecheck.active, 0)
SetTimer(StalePhoneRecheckTick, 0)
StaleRecheckSec := 3
Tips := []
StartStalePhoneRecheck(1, "noPhone")
Check("재확인초 3 담음", StaleRecheck.sec, 3)
Check("  안내 '약 3초'", InStr(Tips[1].msg, "약 3초") ? 1 : 0, 1)
Check("  7.4.0 안내 한 줄 (직전 고객 번호 없음)", Tips[1].msg "|" StaleRecheck.kind "|" StaleRecheck.HasOwnProp("shownPhone"), "⏳ [F1] 새 번호 기다림 약 3초 (F1: 기록 / Esc: 취소)|noPhone|0")
StopStalePhoneRecheck()
Tips := []
StartStalePhoneRecheck(1, "samePhone")
Check("  7.4.0 점검 sweep-2: 같은 번호면 'F1: 다시 기록' (번호 없음·계속 떠 있음)", (Tips.Length ? Tips[1].msg "|" Tips[1].ms : ""), "⏳ [F1] 같은 번호 - F1: 다시 기록 / Esc: 취소|0")
StopStalePhoneRecheck()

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
    global FocusName, FocusCt, FocusVal, KindFocusIn, BtnClicks, InputClearOnKind, InputVal
    if (t.tag == "combo" && KindFocusIn) {
        FocusName := "", FocusCt := 50003, FocusVal := KindCsms().comboVal   ; 커서가 콤보 칸 (값 = 지금 콤보 값)
        if (InputClearOnKind)   ; 7.3.0 시험: 연락처 종류를 바꾸면 입력칸 번호가 지워지는 경우
            InputVal := ""
    } else if (t.tag == "in")
        FocusName := "입력하세요.", FocusCt := 50004, FocusVal := ""
    else if (t.tag == "btn")
        BtnClicks++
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
FakeScan.csmsFn := 0, FakeScan.listFn := 0, ClickHook := 0, EchoText := false, FocusCt := 50004, FocusVal := ""

Out("13) CsmsWaitResult - 결과 기다림 (7.3.0, 한도 5초·1.5초 x 대기배율 0.1 = 0.5초·0.15초)")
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
Check("결과 없음 (조회 전 화면은 결과 없음 아님) -> 바로 none", w.st "/" w.n, "none/1")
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
w := WR((n) => CsRes("found", true, (n >= 3) ? "" : "old"), "other")
Check("계약 목록이 조회 전 그대로(앞 고객 계약)면 기다렸다가 바뀐 뒤 found (읽기 3번)", w.st "/" w.n "/" w.addrOk, "found/3/1")
w := WR(Always("found", true, "old"), "other")
Check("계약 목록이 끝내 조회 전 그대로 -> 한도 뒤 found·주소 빈 값 (앞 고객 주소 안 씀)", (w.st == "found" && !w.addrOk && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("found", true, "", "old"), "other")
Check("점검 fix-5: 번호는 새로 보이나 고객 목록 글자가 조회 전과 같음 -> 한도 뒤 받음 (stale 표시·주소는 계약 규칙대로)", (w.st == "found" && w.stale && w.addrOk && w.ms >= 500) ? 1 : 0, 1)
w := WR(Always("found", true, "old", "old"), "other")
Check("  고객·계약 목록 모두 조회 전과 같음 -> 한도 뒤 받음·주소 빈 값", (w.st == "found" && w.stale && !w.addrOk) ? 1 : 0, 1)
w := WR(Always("found", true, "old", "old"), "found")
Check("조회 전에도 그 번호가 보임(같은 고객 다시 조회) -> 화면이 그대로여도 바로 found", w.st "/" w.n "/" w.addrOk, "found/1/1")
w := WR(Always("found", true, "none"), "other")
Check("계약 목록 '조회결과가 없습니다' -> 1.5초(x0.1) 그대로일 때 계약 없음 -> found·주소 빈 값", (w.st == "found" && w.addrOk && w.res.addr == "" && w.n >= 2 && w.ms >= 150) ? 1 : 0, 1)
w := WR((n) => CsRes("found", true, (n == 1) ? "none" : ""), "other")
Check("계약 목록이 잠깐 비었다가 그려짐 -> 그려진 것으로 found (읽기 2번)", w.st "/" w.n "/" w.addrOk, "found/2/1")
w := WR(Always("found"), CsRes("fail"))
Check("조회 전 읽기 실패 -> 서명 비교 없이 found", w.st "/" w.n, "found/1")
; 점검 recmenu-2: 대기배율 1.0으로 '조회 전 결과 없음이면 1.5초 지켜봄'을 실제 시간으로
WaitScale := 1.0
w := WR(Always("none"), "none")
Check("[1.0배] 조회 전 이미 결과 없음 -> 1.5초 전 읽기들은 정하지 않고 1.5초 뒤 none", (w.st == "none" && FakeScan.resTicks[1] - w.t0 < 1500 && w.n >= 5 && w.ms >= 1500) ? 1 : 0, 1)
w := WR((n) => CsRes((n >= 4) ? "found" : "none"), "none")
Check("[1.0배] 1.5초 안에 새 결과가 보이면 결과 있음 (그 전의 결과 없음은 안 받음)", (w.st == "found" && w.n == 4 && w.ms < 1500) ? 1 : 0, 1)
w := WR(Always("none"), "other")
Check("[1.0배] 조회 전 결과 없음이 아니면 결과 없음을 바로 받음", (w.st == "none" && w.n == 1 && w.ms < 500) ? 1 : 0, 1)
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
Check("  값 담음 (이름·생년월일·주소)", k.out.name "|" k.out.birth "|" k.out.addr, "홍길동|19900101|서울 A동")
Check("  로그: 다시 조회 / 번호 그대로 / 결과 있음(글자 수만)", LogHas("F1   CSMS '계약자연락처' 조회 결과 없음 -> '실사용자연락처'로 다시 조회")
    + LogHas("F1   CSMS 입력칸 번호가 인입번호와 같음 -> 다시 입력하지 않고 '조회'")
    + LogHas("F1   CSMS 결과 있음 (실사용자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자)"), 3)
Check("  로그에 고객 정보 없음", LogHas("홍길동") + LogHas("19900101") + LogHas("서울"), 0)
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
Check("계약 목록이 조회 뒤 안 바뀜 -> found·주소 빈 값", k.r "|" k.out.state "|" k.out.name "|" k.out.addr, "|found|홍길동|")
Check("  로그 '주소 빈 값' + 결과 줄 주소 0자", LogHas("F1   CSMS 계약 목록이 조회 뒤 바뀌지 않음 -> 주소 빈 값 (한도 500ms)") + LogHas("주소 0자)"), 2)
; 점검 fix-5: 고객 목록 글자가 조회 전과 같은 다른 기록 -> 한도 뒤 받음 + 로그 꼬리
SameCustThenFound(n) => (BtnClicks >= 1) ? CsRes("found", true, "", "old") : CsRes("other")
k := KindRun("계약자연락처", 0, false, true, SameCustThenFound)
Check("고객 목록 글자가 조회 전과 같음 -> 멈추지 않고 받음 (주소는 계약 규칙대로)", k.r "|" k.out.state "|" k.out.addr, "|found|서울 A동")
Check("  로그 꼬리 '고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음'", LogHas("F1   CSMS 결과 있음 (계약자 조회 · 고객 줄 1개 · 이름 3자 · 생년월일 8자 · 주소 5자 · 고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음)"), 1)
; 점검 fix-3: 조회 전 읽기가 끝내 실패 -> 로그 한 줄 뒤 비교 없이 받음
PreFailThenFound(n) => (BtnClicks >= 1) ? CsRes("found") : CsRes("fail")
k := KindRun("계약자연락처", 0, false, true, PreFailThenFound)
Check("조회 전 읽기 끝내 실패 -> 로그 한 줄 + 결과는 받음", (k.r == "" && k.out.state == "found" && LogHas("F1   CSMS 조회 전 결과 표를 읽지 못함 -> 조회 뒤 결과를 조회 전과 비교하지 않음")) ? 1 : 0, 1)
; 점검 f1note-4: '조회'를 누른 뒤의 '이미 끝난 일' (단계마다 - 고객 정보 없음)
BgStopNote := ""
k := KindRun("계약자연락처", 0, false, true, Always("other"))
Check("조회 뒤 결과 못 가림 -> 이미 끝난 일 '조회는 끝 - 결과 확인·둘째 줄은 직접'", BgStopNote, "업무.txt 첫 줄·CSMS 조회는 끝났습니다. 결과 확인과 업무.txt 둘째·셋째 줄은 직접 해 주세요 (전화번호는 클립보드에 있습니다)")
k := KindRun("계약자연락처", 0, true, true, Always("none"))
Check("실사용자 다시 조회 중 멈춤 -> '실사용자연락처 조회·결과 확인과 둘째 줄은 직접'", InStr(BgStopNote, "업무.txt 첫 줄·CSMS 계약자연락처 조회(결과 없음)는 끝났습니다. 실사용자연락처 조회") ? 1 : 0, 1)
k := KindRun("계약자연락처", 0, false, true, NoneThenFound)
Check("실사용자 다시 조회 '조회' 뒤 -> '조회(계약자 -> 실사용자)는 끝'", InStr(BgStopNote, "업무.txt 첫 줄·CSMS 조회(계약자연락처 결과 없음 -> 실사용자연락처)는 끝났습니다") ? 1 : 0, 1)
Check("  이미 끝난 일에 고객 정보 없음", InStr(BgStopNote, "0101") + InStr(BgStopNote, "홍길동"), 0)
FakeScan.csmsFn := 0, FakeScan.listFn := 0, ClickHook := 0, EchoText := false, FocusCt := 50004, FocusVal := ""

Out("15) WriteNotepadSecondLine - 업무.txt 둘째 줄 (7.3.0, 메모장 메시지·본문 흉내 - 개발 PC 메모장에 보내지 않음)")
global First1 := "01011112222 가 렌탈", Second1 := "홍길동 계약자`r`n서울 A동"   ; 7.3.1: 둘째 줄 '이름 종류' + 셋째 줄 주소
NoteCase(text, aSel := "", aSelOk := true, aPaste := true, aHwnd := 5, aLines := "") {   ; (인자 이름은 전역과 겹치지 않게 - 대소문자 무시) / aLines: 붙일 줄 (""이면 Second1)
    global NoteText, NoteSel, SelRet, SelOk, NotePasteOn, NoteMsgs, NoteHwndRet, Sent, Logs, FakeClipboard, IsMacroRunning, LastPasteTick, ActivateRet
    NoteText := text, NoteSel := -1, SelRet := aSel, SelOk := aSelOk, NotePasteOn := aPaste, NoteMsgs := [], NoteHwndRet := aHwnd
    Sent := [], Logs := [], FakeClipboard := "01011112222", IsMacroRunning := true, LastPasteTick := 0, ActivateRet := true
    ps := false
    e := WriteNotepadSecondLine(First1, (aLines != "") ? aLines : Second1, &ps)
    IsMacroRunning := false
    return { e: e, sent: ps, v: HasSent("^v"), text: NoteText, clip: FakeClipboard, msgs: JoinArr(NoteMsgs) }
}
n := NoteCase(First1 "`r`n예전 줄`r`n")
Check("넣고 확인 -> '' / ^v 1번", n.e "|" n.sent "|" n.v, "|1|1")
Check("  본문 = 첫 줄 + 둘째 줄 + 나머지 그대로", n.text == First1 "`r`n" Second1 "`r`n예전 줄`r`n" ? 1 : 0, 1)
Check("  EM_SETSEL(첫 줄 끝) -> EM_GETSEL 확인 뒤 붙임", InStr(n.msgs, "0xB1 0xB0") ? 1 : 0, 1)
Check("  클립보드 = 줄바꿈 + 둘째 줄 (호출부가 인입번호로 되돌림) / LastPasteTick 비움", (n.clip == "`r`n" Second1 && LastPasteTick == 0) ? 1 : 0, 1)
noteLn := StrSplit(NoteNormLines(n.text), "`n")
Check("  7.3.1 세 줄: 1 첫 줄 / 2 '이름 종류' / 3 주소 / 4 예전 줄 (한 번에 붙임)", noteLn[1] "|" noteLn[2] "|" noteLn[3] "|" noteLn[4] "|" (Sent.Length), First1 "|홍길동 계약자|서울 A동|예전 줄|1")
n := NoteCase(First1 "`r`n예전 줄`r`n", "", true, true, 5, "홍길동 계약자")
Check("  주소 없음 -> 두 줄만 (빈 셋째 줄 없음)", (n.e == "" && n.text == First1 "`r`n홍길동 계약자`r`n예전 줄`r`n") ? 1 : 0, 1)
NoteText := First1 "`r`n홍길동 계약자`r`n예전 줄`r`n"
Check("  다시 읽기 확인은 세 줄 모두 (셋째 줄이 빠지면 확인 안 됨)", NoteSecondPasted(77, 5, First1 "`n홍길동 계약자`n서울 A동`n예전 줄`n") ? 1 : 0, 0)
n := NoteCase(First1 "`r`n예전 줄`r`n", 5)
Check("커서 자리 확인 안 됨 -> 붙이지 않음", n.e "|" n.sent "|" n.v, "업무.txt 첫 줄 끝에 커서를 둔 것을 확인하지 못해 둘째·셋째 줄을 넣지 않았습니다.|0|0")
Check("  로그 (글자 수·자리만)", LogHas("NOTE 업무.txt 첫 줄 끝 커서 확인 안 됨 (첫 줄 " StrLen(First1) "자 / 읽은 자리 5~0)"), 1)
Check("  본문 그대로", n.text == First1 "`r`n예전 줄`r`n" ? 1 : 0, 1)
n := NoteCase(First1 "`r`n예전 줄`r`n", "", false)
Check("EM_SETSEL을 안 받음(커서 그대로 -1) -> 붙이지 않음", n.e "|" n.v, "업무.txt 첫 줄 끝에 커서를 둔 것을 확인하지 못해 둘째·셋째 줄을 넣지 않았습니다.|0")
n := NoteCase(First1 "`r`n예전 줄`r`n", -1)
Check("EM_GETSEL -1 (자리 65535 넘음) -> 붙이지 않음", n.v, 0)
n := NoteCase("다른 줄`r`n" First1 "`r`n")
Check("첫 줄이 방금 넣은 줄이 아님 -> 넣지 않음 (키 없음)", n.e "|" n.v "|" n.msgs, "업무.txt 첫 줄이 방금 넣은 줄과 달라 둘째·셋째 줄을 넣지 않았습니다.|0|0x1F")
n := NoteCase(First1 " 덧붙임`r`n")
Check("첫 줄 뒤에 글이 더 있음 -> 넣지 않음", n.v, 0)
n := NoteCase(First1 "`r예전 줄`r")
Check("줄바꿈이 \r 하나인 본문도 같은 꼴로 비교 -> ''", n.e "|" n.v, "|1")
n := NoteCase(First1 "`r`n")
Check("본문이 첫 줄뿐 -> 둘째 줄 넣음", (n.e == "" && n.text == First1 "`r`n" Second1 "`r`n") ? 1 : 0, 1)
n := NoteCase(First1 "`r`n예전 줄`r`n", "", true, false)
Check("^v 반영 안 됨 -> 확인 못 함 (pasteSent 1)", n.e "|" n.sent, "업무.txt 둘째·셋째 줄이 들어간 것을 확인하지 못했습니다.|1")
n := NoteCase(First1 "`r`n", "", true, true, 0)
Check("업무.txt 메모장 없음 -> 넣지 않음 (새로 열지 않음)", n.e "|" n.v, "업무.txt 메모장을 찾지 못해 둘째·셋째 줄을 넣지 않았습니다.|0")
ClipWaitRet := false
n := NoteCase(First1 "`r`n예전 줄`r`n")
ClipWaitRet := true
Check("클립보드에 둘째 줄이 안 들어감(ClipWait 실패) -> 커서 메시지·^v 없이 멈춤 (점검 f1note-2)", n.e "|" n.v "|" n.msgs, "클립보드에 둘째·셋째 줄을 넣지 못해 둘째·셋째 줄을 넣지 않았습니다.|0|0x1F")
n := NoteCase(First1 "`r`n예전 줄`r`n")
Check("  클립보드는 비운 뒤 넣음 (넣고 확인 뒤 붙임)", (n.e == "" && n.clip == "`r`n" Second1) ? 1 : 0, 1)
Check("f1note-3 확인: 붙인 뒤 첫 줄까지 글자 그대로 비교 (첫 줄이 바뀌면 확인 안 됨)", NoteSecondPasted(77, 5, "다른 첫 줄`n" Second1 "`n예전 줄`n") ? 1 : 0, 0)
Check("로그에 둘째 줄 글 없음", LogHas("홍길동") + LogHas("서울"), 0)

Out("16) CsmsNoteLines · ExtractCustomerInfo CSMS 결과 -> 둘째·셋째 줄·생년월일 (7.3.0 / 7.3.1 둘째 줄 '이름 종류' + 셋째 줄 주소)")
Check("둘째·셋째 줄 모양 (쉼표 없음)", CsmsNoteLines("홍길동", "계약자", "서울 A동 101호"), "홍길동 계약자`r`n서울 A동 101호")
Check("  줄바꿈·탭·빈칸 여럿 -> 빈칸 하나 (각 줄 안)", CsmsNoteLines(" 홍길동 ", "실사용자", "서울`r`n  A동`t101호"), "홍길동 실사용자`r`n서울 A동 101호")
Check("  주소 빈 값 -> 둘째 줄만 (빈 셋째 줄 안 만듦)", CsmsNoteLines("홍길동", "계약자", " "), "홍길동 계약자")
Check("  이름 빈 값 -> 둘째 줄은 종류만", CsmsNoteLines("", "실사용자", "서울 A동"), "실사용자`r`n서울 A동")
FakeTitle := "상담 - Salesforce", FakeTitleAfter1 := ""
FoundOut(kind := "계약자") => { pressed: true, again: (kind == "실사용자"), state: "found", kind: kind, name: "홍길동", birth: "19900101", addr: "서울 A동" }
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut()
ExtractCustomerInfo(false)
Check("결과 있음 -> 둘째·셋째 줄 넣기 1번 (첫 줄 = 방금 기록한 줄)", SecondCalls "|" (SecondArgs.Length ? SecondArgs[1] "|" SecondArgs[2] : ""), "1|01011112222 가 렌탈|홍길동 계약자`r`n서울 A동")
Check("  생년월일 변수", CurrentBirthDate, "19900101")
Check("  끝나면 클립보드 = 인입번호", FakeClipboard, "01011112222")
Check("  결과 완료 + 상담 창 앞으로 (^2 전 1번 + 끝 1번)", (Runs.Length ? Runs[1] : "") "|" ActN, "완료|2")
Check("  7.4.0 완료 안내 한 줄 '✅ [F1] 완료 - CSMS 계약자'", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 - CSMS 계약자")
Check("  7.4.0 안내에 둘째·셋째 줄·업무.txt 줄(고객 정보) 없음 (툴팁이 떴는지부터)", (Tips.Length && Tips[Tips.Length].msg != "" && !InStr(Tips[Tips.Length].msg, "홍길동") && !InStr(Tips[Tips.Length].msg, "서울") && !InStr(Tips[Tips.Length].msg, "0101111")) ? 1 : 0, 1)
Check("  로그에 고객 정보 없음", LogHas("홍길동") + LogHas("19900101") + LogHas("서울"), 0)
Check("  CSMS를 부를 때 이미 끝난 일은 'CSMS 조회만 직접' (그 뒤 둘째 줄 단계로 바뀜)", (InStr(NoteAtCsms, "CSMS 조회만 직접") && BgStopNote == "업무.txt 첫 줄 기록과 CSMS 조회는 끝났습니다. 업무.txt 둘째·셋째 줄은 직접 확인해 주세요") ? 1 : 0, 1)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "" }
ExtractCustomerInfo(false)
Check("결과 없음 -> 둘째 줄 없음·결과 '완료(CSMS 결과 없음)'", SecondCalls "|" (Runs.Length ? Runs[1] : ""), "0|완료(CSMS 결과 없음)")
Check("  7.4.0 안내 한 줄 'CSMS 결과 없음'", Tips.Length ? Tips[Tips.Length].msg : "", "✅ [F1] 완료 - CSMS 결과 없음")
Check("  새 통화 -> 옛 생년월일 지움 (ForgetPrevContract)", CurrentBirthDate, "")
Check("  클립보드 = 인입번호 / 상담 창 앞으로는 ^2 전 1번만", FakeClipboard "|" ActN, "01011112222|1")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut("실사용자"), SecondRet := "업무.txt 첫 줄 끝에 커서를 둔 것을 확인하지 못해 둘째·셋째 줄을 넣지 않았습니다."
ExtractCustomerInfo(false)
st := Stops.Length ? Stops[1] : { reason: "", opt: { box: false, tip: "" } }
Check("둘째 줄 못 넣음 -> 안내창 멈춤·결과", (st.opt.box ? (Runs.Length ? Runs[1] : "") : ""), "완료(업무.txt 둘째·셋째 줄 못 넣음)")
Check("  7.4.0 안내창 할 일 '클립보드에 있음' / 안내창·이유에 넣을 줄(고객 정보) 없음", (OptGet(st.opt, "todo", "") == "클립보드에 있음 - 업무.txt 첫 줄 끝에서 Ctrl+V" && !st.opt.HasOwnProp("tip") && !InStr(st.reason, "홍길동")) ? 1 : 0, 1)
Check("  7.4.0 클립보드 = 줄바꿈 + 넣을 줄 (^v 전 실패) / 생년월일은 저장됨", (FakeClipboard == "`r`n홍길동 실사용자`r`n서울 A동" && CurrentBirthDate == "19900101") ? 1 : 0, 1)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut("실사용자"), SecondRet := "클립보드에 둘째·셋째 줄을 넣지 못해 둘째·셋째 줄을 넣지 않았습니다."
ClipWaitRet := false
ExtractCustomerInfo(false)
ClipWaitRet := true
st := Stops.Length ? Stops[1] : { reason: "", opt: {} }
Check("  7.4.0 점검 tips-5: 클립보드에 다시 넣기도 확인 안 됨 -> 할 일 '못 넣음 - 직접 적기'", OptGet(st.opt, "todo", ""), "클립보드에 못 넣음 - 둘째·셋째 줄은 CSMS 화면을 보고 직접 적기")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut(), SecondRet := "업무.txt 둘째·셋째 줄이 들어간 것을 확인하지 못했습니다.", SecondSent := true
ExtractCustomerInfo(false)
Check("^v 뒤 확인 안 됨 -> 클립보드 그대로 (줄바꿈 + 둘째·셋째 줄)", (FakeClipboard == "`r`n홍길동 계약자`r`n서울 A동") ? 1 : 0, 1)
Check("  결과·제목", (Runs.Length ? Runs[1] : "") "|" (Stops.Length ? Stops[1].opt.boxTitle : ""), "완료(업무.txt 둘째·셋째 줄 확인 안 됨)|업무.txt 둘째·셋째 줄 확인 필요")
Check("  7.4.0 안내창 할 일", Stops.Length ? OptGet(Stops[1].opt, "todo", "") : "", "둘째·셋째 줄 확인 - 없으면 클립보드에 있음, 첫 줄 끝에서 Ctrl+V")
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: "홍길동", birth: "19900101", addr: "" }
ExtractCustomerInfo(false)
Check("7.3.1: 주소 빈 값 -> 둘째 줄만 넣음", (SecondArgs.Length ? SecondArgs[2] : "") "|" (Runs.Length ? Runs[1] : ""), "홍길동 계약자|완료")
Reset([Info("01011112222", "가", "렌탈")])
CsmsRet := "'조회' 뒤 결과 있음·없음을 가리지 못함 (머리글 0개)"
CsmsOutRet := { pressed: true, again: false, state: "", kind: "", name: "", birth: "", addr: "", stage: "조회 뒤 단계 문구" }
ExtractCustomerInfo(false)
Check("조회 뒤 결과 못 가림 -> '완료(CSMS 결과 확인 못 함)'", Runs.Length ? Runs[1] : "", "완료(CSMS 결과 확인 못 함)")
Check("  이미 끝난 일 = 그때 단계 문구 (점검 f1note-4)", Stops.Length ? Stops[1].opt.done : "", "조회 뒤 단계 문구")
Check("  단계는 그때 단계(기본) / 요소 정보에 표 칸·찾던 것", (Stops.Length && !Stops[1].opt.HasOwnProp("step") && Stops[1].opt.els.cts[1] == 50029 && Stops[1].opt.els.want[1] == "구독고객명") ? 1 : 0, 1)
Check("  7.4.0 안내 문구(tip) 없음 (툴팁 한 줄은 멈춤 도우미)·둘째 줄 없음", (!Stops[1].opt.HasOwnProp("tip") && !Stops[1].opt.HasOwnProp("ms") && SecondCalls == 0) ? 1 : 0, 1)

Out("17) 7.6.0 HUD 새 값 - F1 시작 때 CSMS 값 비우기 · 인입유형 · CSMS 결과 (사용자 2026-10-27)")
; 시작하자마자 멈춰도(상담 창 없음) CSMS 이름·종류·주소는 '-'로 / 인입 줄(이름·인입유형)은 그대로 (기록 성공 때만 바뀜)
Reset([Info("01011112222", "가", "렌탈")])
CurrentCustomerName := "옛고객"
TargetRet := 0
ExtractCustomerInfo(false)
TargetRet := 1
Check("상담 창 없음으로 멈춰도 CSMS 이름·종류·주소 비움 (HUD 갱신 1번) / 인입 줄 그대로", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" HudN "|" CurrentCustomerName "|" CurrentArsType "|" Stops.Length, "|||1|옛고객|옛유형|1")
; 기록 성공 + CSMS 결과 있음 -> 인입유형 = ARS 구분 / CSMS 이름·종류·주소 (이름·주소는 한 줄로)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: false, state: "found", kind: "계약자", name: " 홍길동 ", birth: "19900101", addr: "서울`r`n A동  101호" }
ExtractCustomerInfo(false)
Check("기록 성공 -> 인입유형 = ARS 구분", CurrentArsType, "렌탈")
Check("CSMS 결과 있음 -> CSMS 이름·종류·주소 (한 줄로 고름)", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr, "홍길동|계약자|서울 A동 101호")
hs := ""
for s in HudCsmsSeen
    hs .= "[" s "]"
Check("  HUD 갱신 때 CSMS 이름: 시작 비우기 '' -> 기록 성공 '' -> CSMS 결과 '홍길동' (앞 고객 이름이 새 인입 줄과 함께 안 보임)", hs, "[][][홍길동]")
Check("  결과 완료 / 업무.txt 둘째·셋째 줄 글은 예전 그대로 (CsmsNoteLines)", (Runs.Length ? Runs[1] : "") "|" (SecondArgs.Length ? SecondArgs[2] : ""), "완료|홍길동 계약자`r`n서울 A동 101호")
Check("  로그에 인입유형·CSMS 주소 없음", LogHas("렌탈") + LogHas("서울"), 0)
; CSMS 결과 없음 -> CSMS 값은 빈 값 그대로 (앞 고객 값이 남지 않음) / 인입유형은 새 고객 값
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := { pressed: true, again: true, state: "none", kind: "", name: "", birth: "", addr: "" }
ExtractCustomerInfo(false)
Check("CSMS 결과 없음 -> CSMS 이름·종류·주소 빈 값 / 인입유형 새 값", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" CurrentArsType, "|||렌탈")
; 둘째·셋째 줄 넣기가 실패해도 HUD CSMS 값은 들어감 (넣기 전에 넣음)
Reset([Info("01011112222", "가", "렌탈")])
CsmsOutRet := FoundOut("실사용자"), SecondRet := "업무.txt 첫 줄 끝에 커서를 둔 것을 확인하지 못해 둘째·셋째 줄을 넣지 않았습니다."
ExtractCustomerInfo(false)
Check("둘째·셋째 줄 넣기 실패해도 CSMS 값 들어감 (결과 '완료(업무.txt 둘째·셋째 줄 못 넣음)')", CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr "|" (Runs.Length ? Runs[1] : ""), "홍길동|실사용자|서울 A동|완료(업무.txt 둘째·셋째 줄 못 넣음)")
; CSMS 조회 끄기 -> CSMS 값은 시작 때 비운 채 / ARS 구분이 없는 고객 -> 인입유형 빈 값
Reset([Info("01011112222", "가", "", true)])
CsmsLookupOn := false
ExtractCustomerInfo(false)
Check("CSMS 조회 끄기 -> CSMS 값 빈 값 / ARS 구분 없는 고객 -> 인입유형 빈 값", CurrentCsmsName "|" CurrentArsType "|" (Runs.Length ? Runs[1] : ""), "||완료")
CsmsLookupOn := true
; H7 (사용자 선택 2026-10-27): 본인확인(ARS 확인 문구)이면 HUD '(확인)' 표시값 true - 업무.txt 첫 줄 '이름(확인)'과 같은 판정 / 기록 성공 때만 바뀜
Reset([Info("01011112222", "가", "렌탈", false, true)])
ExtractCustomerInfo(false)
Check("H7 본인확인 고객 -> CurrentArsVerified 참 / 업무.txt 첫 줄은 예전처럼 '가(확인)'", CurrentArsVerified "|" (InStr(NoteFirstArg, "가(확인)") ? 1 : 0), "1|1")
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
Check("  확인 아님 -> 거짓", CurrentArsVerified, 0)
Reset([Info("01011112222", "가", "렌탈")])
TargetRet := 0
ExtractCustomerInfo(false)
TargetRet := 1
Check("  기록 전에 멈추면 앞 고객 값 그대로 (인입 줄과 함께 바뀜)", CurrentArsVerified, "옛")
Check("ForgetCsmsInfo 실제 블록 (세 값만 비우고 HUD 갱신 - 계약번호는 그대로)", (CurrentContractNo := "23456789", CurrentCsmsName := "a", HudN := 0, ForgetCsmsInfo(), CurrentCsmsName "|" CurrentContractNo "|" HudN), "|23456789|1")

Out("17) 7.7.0 선입력 - 통화 자동 기록은 남은 키 취소 (콜대기 감시·미룬 통화·직전 고객 재확인 / F1 직접 기록은 아님)")
CsmsOutRet := 0, SecondRet := ""
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(false)
Check("F1 직접 기록 (fast 아님) -> 취소 없음", KQCancels.Length, 0)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
Check("콜대기 중 F1 직접 기록 (fast) -> 취소 없음", KQCancels.Length, 0)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true, true)
Check("콜대기 감시 자동 기록 -> '통화 자동 기록' 취소 1번", KQCancels.Length "|" (KQCancels.Length ? KQCancels[1] : ""), "1|통화 자동 기록")
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true, false, 0, 0, true)
Check("미룬 통화 1회 기록 -> 취소 1번", KQCancels.Length, 1)
KQCancels := [], Reset([Info("01055556666", "다", "해지")])
ExtractCustomerInfo(true, false, Info("01055556666", "다", "해지"), 1)
Check("직전 고객 재확인 기록 -> 취소 1번", KQCancels.Length, 1)
KQCancels := [], Reset([Info("01011112222", "가", "렌탈")])
IsMacroRunning := true
ExtractCustomerInfo(true, true)
IsMacroRunning := false
Check("다른 작업 중이라 자동 기록을 시작하지 않으면 취소도 없음", KQCancels.Length, 0)

Out(fails ? "실패 " fails "건" : "모두 통과")
ExitApp(fails ? 1 : 0)

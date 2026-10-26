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
global StaleRecheck := { active: false, hwnd: 0, shownPhone: "", startTick: 0, checks: 0, kind: "samePhone", sec: 10 }
global FakeClipboard := "", FakeIdle := 5000, Sent := [], Tips := [], Logs := [], Stops := [], Runs := []
global NoteRet := "", NoteSent := false, NoteCalls := 0, CsmsRet := "", CsmsNoteRet := "", CsmsCalls := 0, ReCalls := []
global SoftHwndRet := 7, SoftResult := 0, WatcherNotice := "", InCallRet := 0, InCallStatus := "", FocusRet := false, FocusName := ""
global TargetRet := 1, ActivateRet := true, WinExistRet := true
global FocusCt := 50004, FocusVal := "", EchoText := false, CsmsClicks := [], ClickHook := 0   ; 7.0.3 연락처 종류 키보드 시험 (커서 종류·값 / 입력 글자를 커서 칸 값으로 / 누른 요소 / 누를 때 할 일)
global CallWaitSoftWarn := { tick: 0, run: 0, seq: 0 }, MacroStartTick := 0, TipSeq := 0   ; (2차 점검 R3·G2·3차 T1 - 못 찾음 경고 뒤 다른 안내가 떴는지)

FakeSend(k) {
    global Sent
    Sent.Push(k)
}
FakeSendText(k) {
    global FocusVal, EchoText
    FakeSend("TEXT")
    if (EchoText)   ; 7.0.3 시험: 입력한 글자가 커서 칸 값이 됨
        FocusVal := k
}
FakeSendInput(k) => FakeSend(k)
FakeClipWait(*) => true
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
ActivateWin(*) => ActivateRet
GetTargetChromeHwnd() => TargetRet
GetSoftphoneChromeHwnd() => SoftHwndRet
SaveSessionState(*) => 0
UpdateHud() => 0
StopRecommendWatcher() => 0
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
    global NoteRet, NoteSent, NoteCalls
    NoteCalls++
    pasteSent := NoteSent
    return NoteRet
}
CsmsSearchPhoneStub(h, p, &note := "") {
    global CsmsRet, CsmsNoteRet, CsmsCalls
    CsmsCalls++
    note := CsmsNoteRet
    return CsmsRet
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
}
class FakeScan {
    static seq := [], i := 0, soft := 0, csms := 0, ticks := [], csmsFn := 0, listFn := 0   ; csmsFn·listFn: 7.0.3 연락처 종류 시험 (있으면 그 함수 결과)
    static ExtractCustomerInfo(h) {
        this.i++
        this.ticks.Push(A_TickCount)   ; 읽은 시각 (최적화 F1-2 - 보완 첫 읽기가 200ms 쉰 뒤인지)
        return this.seq[Min(this.i, this.seq.Length)]
    }
    static SoftphoneReserveAndCallWait(h) => this.soft
    static ScanCsmsPhoneSearch(h) => this.csmsFn ? this.csmsFn.Call() : this.csms
    static ScanCsmsListOption(*) => this.listFn ? this.listFn.Call() : { opt: 0, any: false, hi: 0, hiY: -1, n: 0 }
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
StartStalePhoneRecheckSpy(h, shown, kind := "samePhone") {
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
}
; ExtractCustomerInfo 안의 CsmsSearchPhone 호출은 make_t5.ps1이 CsmsSearchPhoneStub으로 바꿈 (실제 CsmsSearchPhone은 아래 D1 시험에서 따로)

Out("1) ExtractCustomerInfo - 1차·2차·보완 (DraftExtract 대신 실제 블록)")
Reset([Info("01011112222", "가", "렌탈")])
ExtractCustomerInfo(true)
Check("1차 완료: 번호", CurrentPhoneNumber, "01011112222")
Check("1차 완료: 2차 없음 (Ctrl+1 안 보냄)", Sent.Length >= 1 && Sent[1] == "^1", 0)
Check("1차 완료: 업무.txt 1번", NoteCalls, 1)
Check("1차 완료: 결과", Runs.Length ? Runs[Runs.Length] : "", "완료")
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
Reset([Info("01099990000", "옛", "x")])
LastRecordedPhone := "01099990000"
ExtractCustomerInfo(false)
Check("수동 F1은 직전 번호도 기록", CurrentPhoneNumber, "01099990000")
Reset([Info()])
ExtractCustomerInfo(false)
Check("번호 못 찾음 -> 안내창 멈춤", Stops.Length && Stops[1].reason == "1번 탭 인입번호 못 찾음(기록 안 함)" && Stops[1].opt.box ? 1 : 0, 1)
Check("  수동이면 계약번호 안 지움", CurrentContractNo, "99999999")
Reset([Info()])
ExtractCustomerInfo(true, false, 0, 0, true)
Check("미룬 통화 끝남 + 번호 없음 -> 툴팁 6초", Stops.Length ? Stops[1].opt.ms : "", 6000)
Check("  '직접 적어 주세요' 안내", InStr(Stops[1].opt.tip, "직접 적어") ? 1 : 0, 1)
Reset([Info()])
TargetRet := 0
ExtractCustomerInfo(false)
Check("상담 창 없음 -> 안내창 멈춤", Stops.Length ? Stops[1].reason : "", "상담 크롬 창을 찾지 못함")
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
Reset([Info("01011112222", "가", "렌탈")])
CsmsNoteRet := "연락처 종류를 바꾸지 못해 …"
ExtractCustomerInfo(false)
Check("연락처 종류 못 바꿈 -> 오류 파일 없음 (Q5)", Stops.Length, 0)
Check("  결과", Runs.Length ? Runs[1] : "", "완료(CSMS 연락처 종류 못 바꿈)")
Reset([Info("01011112222", "가", "렌탈")])
CsmsLookupOn := false
ExtractCustomerInfo(false)
Check("CSMS조회 끄기 -> 조회 안 함 (Q3 가)", CsmsCalls, 0)
Check("  2번 탭 이동은 함", Sent.Length ? Sent[Sent.Length] : "", "^2")
Check("  결과 완료", Runs.Length ? Runs[1] : "", "완료")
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
Check("  결과 '중단 - …'", Runs.Length ? Runs[1] : "", "중단 - 소프트폰 창을 찾지 못함")
Reset([Info()])
SoftHwndRet := 7, FakeScan.soft := { r: 0, why: "'업무예약' 체크 확인 안 됨 (누른 뒤 1.5초)", reservePressed: true }
ProcessFirstChromeData()
Check("업무예약 확인 안 됨 -> 멈춤", Stops.Length ? Stops[1].reason : "", "'업무예약' 체크 확인 안 됨 (누른 뒤 1.5초)")
Check("  이미 끝난 일 = 1번 누름", InStr(Stops[1].opt.done, "1번 눌렀습니다") ? 1 : 0, 1)
Check("  기준 번호 비움", CallWaitBasePhone, "")
Reset([Info()])
FakeScan.soft := { r: -1, why: "", reservePressed: false }
WatcherNotice := ""
ProcessFirstChromeData()
Check("콜대기 단추 못 누름 -> 감시는 시작 + 안내", InStr(WatcherNotice, "콜대기") ? 1 : 0, 1)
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
Check("0.3초 뒤 2번째 -> 취소", CallWaitEsc(1300), 1)
Check("  감시 꺼짐", IsWaitingCall, 0)
IsWaitingCall := true, CallDeferPending := true, CallWaitEscTick := 0
CallWaitEsc(2000)
Check("미룬 통화 있음: 2번째 Esc도 취소 안 함", CallWaitEsc(2100), 0)
Check("  감시 그대로", IsWaitingCall, 1)
Check("  안내 문구", InStr(Tips[Tips.Length].msg, "미뤄 둔 통화") ? 1 : 0, 1)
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
StaleRecheck := { active: true, hwnd: 1, shownPhone: "01099990000", startTick: A_TickCount - 31000, checks: 0, kind: "samePhone", sec: 10 }
IsMacroRunning := false, IsConfirming := true   ; 안내창이 떠 있음
StalePhoneRecheckTick()
Check("안내창 중에는 양보 (점검 A3) - 멈춤 안 부름", Stops.Length, 0)
Check("  양보한 주기도 셈", StaleRecheck.checks, 1)
Check("  재확인은 그대로", StaleRecheck.active, 1)
IsConfirming := false
StalePhoneRecheckTick()
Check("재확인 끝 -> StopMacro(run)", Stops.Length ? Stops[1].opt.run : "", "F1 직전 고객 화면 재확인")
Check("  이유 (번호 없음)", Stops[1].reason, "재확인 10초 동안 화면이 직전 고객 번호 그대로")
Check("  재확인 꺼짐", StaleRecheck.active, 0)
SetTimer(StalePhoneRecheckTick, 0)
StaleRecheckSec := 3
Tips := []
StartStalePhoneRecheck(1, "", "noPhone")
Check("재확인초 3 담음", StaleRecheck.sec, 3)
Check("  안내 '약 3초'", InStr(Tips[1].msg, "약 3초") ? 1 : 0, 1)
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
KindList() {
    s := KindState()
    if (!s.open)
        return { opt: 0, any: 0, hi: false, hiY: -1, n: 0 }
    return { opt: { tag: "opt", cx: 1250, cy: 250 }, any: 2, n: 1, hi: (s.hi == 0), hiY: (s.hi == 0) ? 250 : (s.hi == 1) ? 282 : -1 }
}
KindCsms() {
    global KindStart
    p := KindState().picked
    return { tab: { tag: "tab", cx: 1 }, tabSel: 1, input: { tag: "in", cx: 2 }, button: { tag: "btn", cx: 3 }, combo: { tag: "combo", cx: 1250, cy: 230 }
           , comboVal: (p != "") ? p : KindStart }
}
KindClick(t) {
    global FocusName, FocusCt, FocusVal, KindFocusIn
    if (t.tag == "combo" && KindFocusIn)
        FocusName := "", FocusCt := 50003, FocusVal := KindCsms().comboVal   ; 커서가 콤보 칸 (값 = 지금 콤보 값)
    else if (t.tag == "in")
        FocusName := "입력하세요.", FocusCt := 50004, FocusVal := ""
}
KindRun(start, openHi := -1, stuck := false, focusIn := true) {
    global
    KindStart := start, KindOpenHi := openHi, KindStuck := stuck, KindFocusIn := focusIn
    FakeScan.csmsFn := KindCsms, FakeScan.listFn := KindList, ClickHook := KindClick
    IsMacroRunning := true, Sent := [], Logs := [], CsmsClicks := []
    FocusRet := true, FocusName := "다른칸", FocusCt := 50004, FocusVal := "", EchoText := true
    FakeTitle := "CSMS - 콜센터", FakeTitleAfter1 := ""
    kindNote := ""
    r := CsmsSearchPhone(1, "01011112222", &kindNote)
    IsMacroRunning := false
    return { r: r, note: kindNote, keys: JoinArr(Sent), clicks: JoinArr(CsmsClicks), picked: KindState().picked }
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

Out(fails ? "실패 " fails "건" : "모두 통과")
ExitApp(fails ? 1 : 0)

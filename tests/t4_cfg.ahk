#NoTrayIcon
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [4단계 흉내 실행] cfgtest\t_cfg.ahk를 v7 실제 블록(make_t4.ps1 -> t4_blocks.ahk)으로 바꾼 것 - 창·키·클립보드 안 건드림
#Include t4_blocks.ahk
#Include t4p_blocks.ahk   ; 7.6.0 점검 menu1: 실제 PasteToWorkWindow (이름 RealPasteToWorkWindow - make_t4.ps1)
#Include t4m_blocks.ahk   ; 0.1.0 고침 검증: HUD 누름·끌기·뗌 메시지 함수·설정 창 저절로 닫힘 (창·마우스·타이머 가짜 - 10-3절)

; ---------- 가짜 함수·전역 ----------
global LogLines := [], TipLines := [], StopCalls := [], Warned := []
global HudIniFile := A_ScriptDir "\t4_hud.ini", SettingsFile := A_ScriptDir "\t4_settings.txt"
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentContractNo := "", CurrentProductGroup := ""
global LastRecordedPhone := "", DummyContractNo := "12345678", TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0
global AiClickContract := "", Step3Context := {}, PrevHwnd := 0
global SymptomList := [{ name: "계약 관련", keyword: "계약 관련" }]
global SendTitleText := "기본 제목", SendContentText := "기본 본문", SendMsgProblem := ""
global HistoryTemplates := Map(), ProductMap := Map()
global HudAlpha := 170, HudGui := "", DefaultSearchTerm := "정수기", RecommendWaitSec := 20
global LogEnabled := true, LogEnabledIni := true, LogKeepDays := 14
global WaitScale := 1.0, StaleRecheckSec := 10, CsmsLookupOn := true, F3ResultTarget := "기타_기타"
global Configs := "", IsMacroRunning := false, IsConfirming := false
global Step4ClipBakText := "", Step4ClipBakAll := ""
global FakeFocusCt := 0, FakeRestoreOk := true, Part2Called := 0, Step3Restored := 0, LabelsRefreshed := 0

Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg)
}
Tip(msg, ms := 2000) {
    global TipLines
    TipLines.Push(msg)
}
IsBrowserExe(name) => (name = "chrome.exe")
UpdateHud() {
}
RefreshScreenLabels() {
    global LabelsRefreshed
    LabelsRefreshed += 1
}
StopMacro(reason, opt := 0) {
    global StopCalls
    StopCalls.Push({ reason: reason, opt: opt })
    return ""
}
RestoreStep3Clipboard() {
    global Step3Restored
    Step3Restored += 1
}
SafeRestoreClipboard(clipAll, clipText) => FakeRestoreOk
ProcessStep3_Part2_Symptom(sel) {
    global Part2Called
    Part2Called += 1
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
        global Warned
        Warned.Push(label ":" warnings.Length)
    }
}
class PopupManager {
    static Alpha := 225
    static shown := 0   ; 7.3.0: ShowHistoryMenu가 넘긴 팝업 설정 (7.6.0: F4 이력셋만 / 물결 키 메뉴 줄 시험)
    static IsOpen := false, Busy := false   ; 7.6.0: ShowTildeMenu가 봄 (팝업 열림·고른 작업 시작 중이면 안 엶)
    static Show(config) {
        this.shown := config
    }
}
; 7.6.0 HUD 새 값 (HudRows·물결 메뉴·변수삭제가 씀)
global CurrentArsType := "", CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentArsVerified := false   ; (+ H7 본인확인)
global CurrentCsmsPhone := ""   ; 0.0.1 계약자 전화번호 (CSMS '휴대폰번호' - 숫자만)
; 0.1.0 HUD 칸 복사·HUD 설정 창 (HudLoadLook·ActiveWorkWin·ApplyOptions가 봄 / 물결 메뉴 [F9]는 가짜 HudSettingsFromMenu)
global HudAlphaUser := 0, HudClickThrough := false, HudSetGui := "", HudSetPrevHwnd := 0, HudCellMap := [], MenuSetOpened := 0, MenuSetState := ""
global HudSetNum := "", HudSetBtn := "", HudSetCloseBtn := "", HudSetOpenAlpha := 0, HudPress := { on: false, cap: false, cx: 0, cy: 0, up: 0 }
global Step3ClipBak := "", Step3ClipBakAll := "", HudTips := [], FocusN := 0, DestroyN := 0
; 0.1.0 점검 docs-5: 불릴 때 '고른 작업 표시'(PopupManager.Busy)·'F키 넣는 중'(KeyQ.starting)을 기록 -> 풀린 뒤 불렸는지 검사
HudSettingsFromMenu() {
    global MenuSetOpened, MenuSetState
    MenuSetOpened += 1
    MenuSetState := (PopupManager.Busy ? 1 : 0) "|" KeyQ.starting
}
; 0.1.0 HUD 툴팁(HudTip - 2번 툴팁) 가짜: 번호와 글만 적음 (지우기는 적지 않음)
FakeToolTip(msg := "", x := "", y := "", n := 1) {
    global HudTips
    if (msg != "")
        HudTips.Push(n ":" msg)
}
; 설정 창 가짜 단추·창 (창 없이 - Focus·Destroy는 부른 수만)
FakeFocus(*) {
    global FocusN
    FocusN += 1
}
FakeDestroy(*) {
    global DestroyN
    DestroyN += 1
}
; 0.1.0 고침 검증 press-2·set-2: t4m_blocks의 창·마우스·타이머 가짜 (부른 순서를 MSeq에 - 창을 만들거나 마우스를 잡지 않음)
;  MVisible = HUD가 보임 / MDown = 왼쪽 버튼 누름 / MCurX·MCurY = 커서(화면) / MCapture = 지금 마우스를 잡은 창 / MWin = HUD 자리·크기
global MSeq := [], MVisible := 1, MDown := 1, MCurX := 0, MCurY := 0, MCapture := 0, MWin := [1000, 0, 600, 150]
FakeDllCall(fn, args*) {
    global MSeq, MVisible, MCurX, MCurY, MCapture
    switch fn {
        case "IsWindowVisible":
            return MVisible
        case "GetCursorPos":
            NumPut("Int", MCurX, "Int", MCurY, args[2])
            return 1
        case "SetCapture":
            MSeq.Push("SetCapture"), MCapture := args[2]
            return 0
        case "GetCapture":
            return MCapture
        case "ReleaseCapture":
            MSeq.Push("ReleaseCapture"), MCapture := 0
            return 1
        case "GetSystemMetrics":
            return 4
    }
    return 0
}
FakeGetKeyState(k, mode := "") => MDown
FakeWinGetPos(&x := 0, &y := 0, &w := 0, &h := 0, win*) {
    x := MWin[1], y := MWin[2], w := MWin[3], h := MWin[4]
}
FakeWinMove(x := "", y := "", w := "", h := "", win*) {
    global MSeq
    MSeq.Push("Move:" x "," y)
}
FakePostMessage(msg, wp := 0, lp := 0, ctl := "", win*) {
    global MSeq
    MSeq.Push("Post:" Format("0x{:X}", msg))
}
FakeSetTimer(fn, period := "") {
    global MSeq
    MSeq.Push("Timer:" ((Type(fn) == "BoundFunc") ? "BoundFunc" : fn.Name) ":" period)
}
FakeOnMessage(msg, fn, mt := 1) {
    global MSeq
    MSeq.Push("OnMsg:" Format("0x{:X}", msg) ":" mt)
}
MSeqText() {
    s := ""
    for x in MSeq
        s .= ((A_Index > 1) ? "|" : "") x
    return s
}
LP(x, y) => ((y & 0xFFFF) << 16) | (x & 0xFFFF)
; 가짜 글 너비 (HudCellEntry 시험 - 글자마다 10px, 창 없이): 실제는 값 칸 글꼴로 DrawText
HudTextW(ctrl, text) => StrLen(text) * 10
; 7.6.0 점검 menu1: RealPasteToWorkWindow 시험용 가짜 (클립보드·작업 시작/끝·붙여넣기 확인 - 창·키를 건드리지 않음, PrevHwnd 0이면 창 전환 없음)
global FakeClipboard := "원래", FakePasteRes := 1
global FakeClipOk := true   ; 0.1.0 HudClickCell 시험: false면 클립보드에 못 넣음 흉내
FakeClipWait(*) => FakeClipOk
FakeClipboardAll() => "ALL"
CanStartMacro(quiet := false) => !(IsMacroRunning || IsConfirming)
BeginMacro(name, keep := false) {
    global IsMacroRunning, LogLines
    IsMacroRunning := true
    LogLines.Push("RUN  [" name "] 시작")
}
EndMacro(result := "") {
    global IsMacroRunning, LogLines
    if (IsMacroRunning)
        LogLines.Push("RUN  END " result)
    IsMacroRunning := false
}
ReleaseModifiers(*) => 0
ActivateWin(*) => true
PasteAndConfirm(text, minWait := 0) => FakePasteRes
RestoreClipOrWarn(*) => 0
; 7.3.0 생년월일 변수 시험용 가짜 (VarPick이 부름 - 7.6.0: 물결 키 메뉴 줄·변수삭제 / F4 ShowHistoryMenu는 이력셋만)
;  - 7.6.0 점검 menu1: 셋째 인자 = 물결 메뉴 항목 이름 (PastedItems - 실제 'VAR' 로그는 RealPasteToWorkWindow 시험 11절)
global Pasted := [], PastedItems := [], Absorbed := [], CurrentBirthDate := ""
PasteToWorkWindow(text, kind, item := "") {
    global Pasted, PastedItems
    Pasted.Push(kind ":" text), PastedItems.Push(item)
}
WaitSelectKeysUpAbsorb(name) {
    global Absorbed
    Absorbed.Push(name)
}
StopRecommendWatcher() => 0
PasteHistoryTemplateKey(k) => 0
class UIAHelper {
    static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
        nameOk := true   ; (점검 A5 2026-10-24 공통: GetFocused에 이름 읽기 성공 표시가 더해짐 - 가짜는 늘 성공)
        global FakeFocusCt
        name := "", value := "", ct := FakeFocusCt
        return FakeFocusCt != 0
    }
}

global Fails := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, got, want) {
    global Fails
    ok := (String(got) == String(want))
    if !ok
        Fails += 1
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}

; ---------- 1) ParseOptions 새 키 ----------
Out("1) ParseOptions")
r := ParseOptions("
(
대기배율 = 1.5
재확인초 = 15
CSMS조회 = 끄기
처리결과 = 기타_상담완료
)")
Check("대기배율 1.5", r.data["대기배율"], "1.5")
Check("재확인초 15", r.data["재확인초"], 15)
Check("CSMS조회 끄기", r.data["CSMS조회"], 0)
Check("처리결과", r.data["처리결과"], "기타_상담완료")
Check("경고 0건", r.warnings.Length, 0)
r := ParseOptions("
(
대기 배율 = 0.75
csms조회 = on
처리결과 =
재확인초 = 2
)")
Check("띄어쓴 키 대기 배율 0.75", r.data["대기배율"], "0.75")
Check("영문 소문자 키 csms조회 on", r.data["CSMS조회"], 1)
Check("처리결과 빈 값 = 건너뜀", r.data["처리결과"], "")
Check("재확인초 2 범위 밖 -> 기본 10", r.data["재확인초"], 10)
Check("경고 1건", r.warnings.Length, 1)
r := ParseOptions("
(
대기배율 = 1,5
CSMS조회 = 아마
처리결과 = 가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다
대기배율 = 3.5
)")
Check("1,5 -> 기본 1.0 (뒤 줄 3.5도 범위 밖 -> 1.0)", r.data["대기배율"], "1.0")
Check("CSMS조회 아마 -> 기본 켜기", r.data["CSMS조회"], 1)
Check("처리결과 31자 -> 기본", r.data["처리결과"], "기타_기타")
Check("경고 5건", r.warnings.Length, 5)
r := ParseOptions("로그 = 아마")
Check("로그 잘못된 값 -> 키 없음(hud_config)", r.data.Has("로그"), 0)

; ---------- 2) OptionValue·ApplyOptions ----------
Out("2) ApplyOptions")
Check("처리결과 줄 없음 -> 기본", OptionValue(Map(), "처리결과"), "기타_기타")
Check("처리결과 빈 값 -> 빈 값", OptionValue(Map("처리결과", ""), "처리결과"), "")
ApplyOptions(Map())
Check("기본 WaitScale", WaitScale, "1.0")
Check("기본 StaleRecheckSec", StaleRecheckSec, 10)
Check("기본 CsmsLookupOn", CsmsLookupOn, 1)
Check("기본 F3ResultTarget", F3ResultTarget, "기타_기타")
Check("처음 적용 + 구역 없음 -> 로그 줄 없음", LogLines.Length, 0)
Check("라벨 목록 새로 고침 (Q2)", LabelsRefreshed >= 1, 1)
ApplyOptions(Map("대기배율", 2.0, "처리결과", "", "CSMS조회", false))
Check("WaitScale 2.0", WaitScale, "2.0")
Check("WaitMs(1000) = 2000", WaitMs(1000), 2000)
Check("F3ResultTarget 빈 값", F3ResultTarget, "")
Check("CsmsLookupOn 끄기", CsmsLookupOn, 0)
Check("적용 로그 1줄", LogLines.Length, 1)
Check("요약에 (건너뜀)", InStr(LogLines[1], "처리결과 (건너뜀)") > 0, 1)
ApplyOptions(Map())   ; 되돌림 (아래 시험이 기본값 기준)

; ---------- 3) ConfigFile + 구역 등록 (v7 opts·ConfigNotice.AddWarnings 직접) ----------
Out("3) ConfigFile")
try FileDelete(SettingsFile)
FileAppend("
(
대기배율 = 2
===== [제품매핑] =====
정수기	정수기	1	1
===== [이력셋] =====
[F1] 효성 {계약번호}
[효성] {계약번호} / {제품군}{엔터}끝 {고객}
[A] 못 누름
===== [발송문구] =====
[제목]
안녕하세요
[내용]
본문 첫 줄
처리결과 = 완료
)", SettingsFile, "UTF-8")
ParseProductMapStub(t) => { data: Map("정수기", 1), warnings: [] }
ApplyProductMapStub(d) => true
Configs := {
    Option:  ConfigFile(SettingsFile, "옵션",     ParseOptions,          ApplyOptions,          () => Map(), { optional: true, missFn: StrayOptionLinesNote }),
    Product: ConfigFile(SettingsFile, "제품매핑", ParseProductMapStub,   ApplyProductMapStub,   () => Map(), { missText: "설정 구역에 '===== [제품매핑] =====' 줄이 없습니다 (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)" }),
    History: ConfigFile(SettingsFile, "이력셋",   ParseHistoryTemplates, ApplyHistoryTemplates, () => Map(), { missText: "설정 구역에 '===== [이력셋] =====' 줄이 없어 F4에 이력셋이 나오지 않습니다" }),
    Symptom: ConfigFile(SettingsFile, "증상목록", ParseSymptomList,      ApplySymptomList,      () => []),
    Send:    ConfigFile(SettingsFile, "발송문구", ParseSendMessage,      ApplySendMessage,      () => ({ title: "", body: "", problem: "" }))
}
LogLines := []
Check("옵션 Load -> 다시 읽음", Configs.Option.Load(), 1)
Check("옵션 구역 없음 + 맨 위 옵션 줄 -> 경고 1건 알림", Warned.Length ? Warned[1] : "", "t4_settings.txt [옵션]:1")
Check("  경고 CFG 줄", (LogLines.Length && InStr(LogLines[1], "CFG  t4_settings.txt [옵션]: '===== [옵션] =====' 줄이 없어")) ? 1 : 0, 1)
Check("옵션 기본값 그대로 (구역 없음)", WaitScale, "1.0")
Check("두 번째 Load -> 안 바뀜 false", Configs.Option.Load(), 0)
Check("경고 다시 알리지 않음", Warned.Length, 1)
Configs.Symptom.Load()
Check("증상목록 구역 없음 -> 기본값 경고", Warned.Length, 2)
Check("증상목록 기존 유지", SymptomList.Length, 1)
Check("증상목록 다시 Load -> 같은 경고 다시 안 알림", (Configs.Symptom.Load(), Warned.Length), 2)
Configs.History.Load()
Check("이력셋 F1 제목", HistoryTemplates["F1"].title, "효성 {계약번호}")
Check("이력셋 [A]는 Map에 있지만 경고", HistoryTemplates.Has("A"), 1)
Check("이력셋 경고 1건(선택 못 하는 키 / 알 수 없는 태그 경고 없음 c56)", Warned[Warned.Length], "t4_settings.txt [이력셋]:1")
Configs.Send.Load()
Check("발송문구에 '처리결과 =' 줄 -> 옵션 줄 섞임", SendMsgProblem, "옵션 줄")
Check("  섞임 경고 짧은 문구(c57)", InStr(LogLines[LogLines.Length], "(고칠 때까지 F3는 멈춥니다)") > 0, 1)
CurrentContractNo := "87654321", CurrentProductGroup := "정수기"
Check("GetTemplate F1 (치환·줄바꿈·오타 태그 그대로)", StrReplace(GetTemplate("F1"), "`n", "/"), "[효성] 87654321 / 정수기/끝 {고객}")
Check("GetTemplate 없는 키 -> 빈 값 (c68 옛 기본 없음)", GetTemplate("F2"), "")
; [이력셋] 구역 없음 -> missText
FileDelete(SettingsFile)
FileAppend("===== [증상목록] =====`n계약 관련`n결제 방법", SettingsFile, "UTF-8")
Sleep(1100)
FileAppend("`n", SettingsFile, "UTF-8")
Configs.History.Load()
Check("이력셋 구역 없음 -> 빈 Map", HistoryTemplates.Count, 0)
Check("  missText 경고", InStr(LogLines[LogLines.Length], "F4에 이력셋이 나오지 않습니다") > 0, 1)
Configs.Send.Load()
Check("발송문구 구역 없음 -> problem 빈 값 (emptyFn problem)", SendMsgProblem, "")
Check("  제목 기존 유지", SendTitleText, "안녕하세요")
Configs.Symptom.Load()
Check("증상목록 2개 적용", SymptomList.Length, 2)
; 파일을 고치면 다시 읽음 ([옵션] 구역 추가)
FileDelete(SettingsFile)
FileAppend("===== [옵션] =====`n대기배율 = 2`n처리결과 = 기타_완료`n===== [증상목록] =====`n계약 관련", SettingsFile, "UTF-8")
Check("옵션 구역 추가 뒤 Load -> true", Configs.Option.Load(), 1)
Check("WaitScale 2.0 적용", WaitScale, "2.0")
Check("F3ResultTarget 적용", F3ResultTarget, "기타_완료")
; ANSI(CP949) 파일 읽기 (형식 자동 판별 - 로그 줄 없음 c58)
FileDelete(SettingsFile)
FileAppend("===== [증상목록] =====`n유지 관리", SettingsFile, "CP949")
LogLines := []
Check("ReadTextAuto CP949", InStr(ReadTextAuto(SettingsFile), "[증상목록]") > 0, 1)
try FileDelete(SettingsFile)
ApplyOptions(Map())

; ---------- 4) 상태 파일 (c60 구역 통째 쓰기 / c61 [Search] 안 읽음 / c62 창 번호) ----------
Out("4) SaveSessionState / LoadSessionState")
try FileDelete(HudIniFile)
IniWrite("123", HudIniFile, "HUD", "X")
IniWrite("x.log", HudIniFile, "Stop", "File")
IniWrite("old", HudIniFile, "Session", "OldKey")
CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", LastRecordedPhone := "01099998888"
CurrentContractNo := "23456789", CurrentProductGroup := "정수기`n870L", TargetChromeHwnd := 999999, SoftphoneChromeHwnd := 0
IsMacroRunning := true   ; 작업 중에도 바로 씀 (c60 - 미루지 않음)
SaveSessionState()
IsMacroRunning := false
Check("작업 중에도 바로 씀", IniRead(HudIniFile, "Session", "CustomerName", "?"), "홍길동")
Check("계약번호 그대로 저장 (7.0.3: 더미 거르기 뺌 - 확인된 번호만 옴)", IniRead(HudIniFile, "Session", "ContractNo", "?"), "23456789")
Check("ARS 구분 줄도 씀 (7.8.0 점검 f11 - 여기서는 빈 값)", IniRead(HudIniFile, "Session", "ArsType", "(없음)"), "")
Check("줄바꿈 -> 빈칸", IniRead(HudIniFile, "Session", "ProductGroup", "?"), "정수기 870L")
Check("비상 중지 0", IniRead(HudIniFile, "Session", "EmergencyStopped", "?"), "0")
Check("옛 키 지워짐 (구역 통째)", IniRead(HudIniFile, "Session", "OldKey", "(없음)"), "(없음)")
Check("HUD 구역 그대로", IniRead(HudIniFile, "HUD", "X", "?"), "123")
Check("Stop 구역 그대로", IniRead(HudIniFile, "Stop", "File", "?"), "x.log")
SaveSessionState(true)
CurrentCustomerName := "", TargetChromeHwnd := 5
Check("LoadSessionState 비상 중지 -> true", LoadSessionState(), 1)
Check("이름 되살림", CurrentCustomerName, "홍길동")
Check("없는 창 번호 -> 0", TargetChromeHwnd, 0)
Check("비상 표시 0으로 돌림", IniRead(HudIniFile, "Session", "EmergencyStopped", "?"), "0")
Check("두 번째 Load -> false", LoadSessionState(), 0)
Check("SavedBrowserHwnd 글자 -> 0", SavedBrowserHwnd("abc"), 0)
try FileDelete(HudIniFile)
; 쓰기 실패 -> 로그 매번 + 툴팁 1번 (Q6 답 (나))
TipLines := [], LogLines := []
NoteWriteFail("세션 상태")
NoteWriteFail("세션 상태")
Check("쓰기 실패 로그 2줄", LogLines.Length, 2)
Check("쓰기 실패 툴팁 1번 (Q6)", TipLines.Length, 1)

; ---------- 5) 증상 팝업 안내 행·증상 고르기·취소 ----------
Out("5) SymptomMenuInfoRows / SelectSymptom / SymptomMenuCancel")
rows := SymptomMenuInfoRows({ midName: "R&D 냉장고 아주아주아주 긴 이름입니다 정말로", subName: "상냉장", midSt: -1, subSt: 1, prodInfo: { unmapped: true, mid: "x" } })
Check("행 3개(중·소·간격) - 매핑 경고 없음 (c70·D4)", rows.Length, 3)
Check("(중) 12자 + 확인 못 함", rows[1].text, "(중) R&&D 냉장고 아주아…" " (선택 확인 못 함)")
Check("(소) 그대로", rows[2].text, "(소) 상냉장")
Check("빈 ctx -> 행 없음", SymptomMenuInfoRows({}).Length, 0)
SymptomList := [{ name: "계약 관련", keyword: "계약 관련" }]
Step3Context := { chromeHwnd: 1 }
IsMacroRunning := true
TipLines := []
SelectSymptom(1)
Check("다른 작업 중 -> 2부 안 함 (c71)", Part2Called, 0)
Check("1부 결과 남김", Step3Context.HasOwnProp("chromeHwnd"), 1)
Check("클립보드 백업 되돌리지 않음", Step3Restored, 0)
Check("안내 1건", TipLines.Length, 1)
IsMacroRunning := false
SelectSymptom(1)
Check("평소 -> 2부 실행", Part2Called, 1)
SymptomMenuCancel()
Check("취소 -> 클립보드 되돌림", Step3Restored, 1)
Check("취소 -> 1부 결과 지움", Step3Context.HasOwnProp("chromeHwnd"), 0)
Check("취소 안내 (F2ProgText 없음)", InStr(TipLines[TipLines.Length], "증상·[저장]은 직접") > 0, 1)
Check("7.4.0 취소 안내 한 줄", TipLines[TipLines.Length], "❌ [F2] 증상 선택 취소 - 증상·[저장]은 직접")

; ---------- 6) F4 멈춤 쪽 (w27·#73) ----------
Out("6) StopWorkPaste / WaitWorkFocus")
FakeRestoreOk := false
Step4ClipBakText := "원래", PrevHwnd := 0
LogLines := []
StopWorkPaste("붙여넣기 반영 확인", "붙여넣기 확인 안 됨", "붙여넣기 키(^v)는 보냄", "칸 먼저 확인")   ; 7.4.0: 안내 문구(notice)·what 인자를 뺌 / 점검: 할 일(todo)
Check("StopMacro 1번", StopCalls.Length, 1)
Check("이유", StopCalls[1].reason, "붙여넣기 확인 안 됨")
Check("단계", StopCalls[1].opt.step, "붙여넣기 반영 확인")
Check("이미 끝난 일", StopCalls[1].opt.done, "붙여넣기 키(^v)는 보냄")
clipLogN := 0
for l in LogLines
    clipLogN += InStr(l, "CLIP 원래 클립보드 복원 실패") ? 1 : 0
Check("7.4.0 클립보드 못 되돌림 -> CLIP 로그 1줄·화면 안내 문구 없음 (멈춤 툴팁 한 줄)", clipLogN "|" StopCalls[1].opt.HasOwnProp("tip"), "1|0")
Check("7.4.0 점검 wrap-2: 할 일(TODO 로그)에 클립보드 못 되돌림 덧붙임", StopCalls[1].opt.todo, "칸 먼저 확인 / 원래 클립보드 못 되돌림 - 붙여넣기 전 클립보드 확인")
Check("요소 정보 = 커서 요소", StopCalls[1].opt.els.focus, 1)
Check("백업 비움", Step4ClipBakText, "")
FakeRestoreOk := true
StopWorkPaste("작업 창 확인", "작업 창이 앞에 없음(앞 창 모름)", "", "붙일 칸을 클릭한 뒤 F4로 다시")
Check("복원 성공 -> 안내 문구 없음·할 일 그대로", StopCalls[2].opt.HasOwnProp("tip") "|" StopCalls[2].opt.todo, "0|붙일 칸을 클릭한 뒤 F4로 다시")
; 7.4.0 점검 sweep-4: 실제 호출부의 할 일 글 (붙여넣기 확인 안 됨 = 칸에 이미 들어갔는지 먼저)
srcPaste := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
;  - 7.6.0: '다시 여는 키'가 what에 따라 (이력셋 = F4 / 변수 = 물결 키 메뉴 - F4 팝업에 변수 줄이 없어짐)
Check("sweep-4 '붙여넣기 확인 안 됨' 할 일 글이 실행 파일에 있음 (7.6.0 다시 여는 키는 againKey)", InStr(srcPaste, "`"칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 `" againKey `" 다시)`"") ? 1 : 0, 1)
Check("  7.6.0 againKey = 변수면 '물결 키 메뉴로', 이력셋이면 'F4로'", InStr(srcPaste, "againKey := (what == `"변수`") ? `"물결 키 메뉴로`" : `"F4로`"") ? 1 : 0, 1)
Check("  7.6.0 '작업 창이 앞에 없음' 할 일도 againKey", InStr(srcPaste, "`"붙일 칸을 클릭한 뒤 `" againKey `" 다시`"") ? 1 : 0, 1)
IsMacroRunning := true
t0 := A_TickCount
Check("없는 창 -> 신호 없음 -1", WaitWorkFocus(0), -1)
Check("  150ms 고정", (A_TickCount - t0) >= 140, 1)
FakeFocusCt := 50004
Check("크롬 편집칸 -> 1", ChromeEditFocused(), 1)
FakeFocusCt := 50000
Check("크롬 단추 -> 0", ChromeEditFocused(), 0)
IsMacroRunning := false

; ---------- 7) F4 팝업 = 이력셋만 (7.6.0 사용자 2026-10-27 - 예전 '변수 키 배정' 시험은 그 계산이 빠져 이 절로 바꿈) ----------
Out("7) F4 팝업 이력셋만 (7.6.0)")
PopupRowsText(cfg) {
    s := ""
    if IsObject(cfg)
        for rw in cfg.rows
            if rw.HasOwnProp("text")
                s .= rw.text "`n"
    return s
}
PopupKeys(cfg) {
    s := ""
    if IsObject(cfg)
        for rw in cfg.rows
            if (rw.HasOwnProp("key") && rw.key != "")
                s .= rw.key " "
    return Trim(s)
}
cfgBak7 := Configs, Configs := { History: { Load: (*) => 0 } }
HistoryTemplates := Map("F1", { title: "효성 {계약번호}", body: "b" }, "F2", { title: "둘", body: "b" }, "F3", { title: "셋", body: "b" }, "F4", { title: "넷", body: "b" })
CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentContractNo := "23456789", CurrentBirthDate := "19900101"
IsMacroRunning := false, IsConfirming := false, PopupManager.shown := 0
ShowHistoryMenu()
tx := PopupRowsText(PopupManager.shown)
Check("이력셋 F1~F4 -> 키는 F1~F4뿐 (예전 변수 키 F5~F8 없음)", PopupKeys(PopupManager.shown), "F1 F2 F3 F4")
Check("  변수 줄·변수삭제 줄·섹션 줄 없음 (이름·전화번호·생년월일·변수삭제 글 없음)", (InStr(tx, "이름") || InStr(tx, "전화번호") || InStr(tx, "생년월일") || InStr(tx, "변수삭제") || InStr(tx, "상담 세션 변수") || InStr(tx, "홍길동")) ? 1 : 0, 0)
Check("  줄 수 = 이력셋 4줄 (간격·섹션 줄 없음)", IsObject(PopupManager.shown) ? PopupManager.shown.rows.Length : -1, 4)
Check("  제목 {계약번호} 치환 그대로 / 창 제목 '이력셋'", (InStr(tx, "[F1]  효성 23456789") ? 1 : 0) "|" (IsObject(PopupManager.shown) ? PopupManager.shown.title : ""), "1|이력셋")
HistoryTemplates := Map()
PopupManager.shown := 0
ShowHistoryMenu()
Check("이력셋 없음 -> 키 없는 회색 안내 한 줄 (예전: 변수 4줄)", (IsObject(PopupManager.shown) && PopupManager.shown.rows.Length == 1 && PopupKeys(PopupManager.shown) == "" && InStr(PopupManager.shown.rows[1].text, "이력셋이 없습니다")) ? 1 : 0, 1)
IsMacroRunning := true, PopupManager.shown := 0
ShowHistoryMenu()
Check("작업 중이면 열지 않음 (그대로)", IsObject(PopupManager.shown) ? 1 : 0, 0)
IsMacroRunning := false
Configs := cfgBak7
srcF4 := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("실행 파일에 '상담 세션 변수 입력' 섹션 줄 글이 없음", InStr(srcF4, "상담 세션 변수 입력 / 초기화") ? 1 : 0, 0)

; ---------- 8) 제품군 칸 점검 (c63 두기) ----------
Out("8) ProductCellLooksWrong")
ProductMap := Map("정수기", { mid: "정수기", midIndex: 1, subIndex: 1 })
Check("날짜 모양 -> true", ProductCellLooksWrong("2026-10-22"), 1)
Check("매핑 이름 -> false", ProductCellLooksWrong("정수기"), 0)
Check("빈 값 unmapped 아님 (D4 대상 아님)", GetProductInfo("").unmapped, 0)
Check("매핑 없는 글자 unmapped (D4)", GetProductInfo("냉장고").unmapped, 1)

; ---------- 9) 7.3.0 생년월일 변수 (사용자 2026-10-27): 세션 저장·복원 / 변수삭제 / 7.6.0 물결 키 메뉴 '생년월일' 줄 (예전 F4 팝업) / VarPick birth ----------
Out("9) 생년월일 변수 (7.3.0)")
try FileDelete(HudIniFile)
CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentContractNo := "23456789", CurrentProductGroup := "정수기"
CurrentBirthDate := "19900101", TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0
SaveSessionState()
Check("세션 저장에 BirthDate", IniRead(HudIniFile, "Session", "BirthDate", "?"), "19900101")
CurrentBirthDate := ""
LoadSessionState()
Check("세션 복원 -> 생년월일 되살림", CurrentBirthDate, "19900101")
IniDelete(HudIniFile, "Session", "BirthDate")
CurrentBirthDate := ""
LoadSessionState()
Check("예전 상태 파일(항목 없음) -> 빈 값 그대로", CurrentBirthDate, "")
CurrentBirthDate := "123-45-67890"
; 7.6.0: '생년월일' 줄은 F4 팝업에서 물결 키 메뉴 [F4]로 옮김 (VarPick birth 그대로) / 0.0.1: [F4] 계약자 전화번호가 들어가 [F5]로
PrevHwnd := 0, PopupManager.shown := 0
ShowTildeMenu()
birthRow := 0
if IsObject(PopupManager.shown)
    for rw in PopupManager.shown.rows
        if (rw.HasOwnProp("text") && InStr(rw.text, "생년월일 :"))
            birthRow := rw
Check("물결 메뉴 '생년월일' 줄 (값) 키 F5 (0.0.1 - 예전 F4)", IsObject(birthRow) ? birthRow.text "|" birthRow.key : "", "[F5]  생년월일 : 123-45-67890|F5")
Pasted := [], PastedItems := [], LogLines := []
if IsObject(birthRow)
    birthRow.action.Call()
Check("  '생년월일' 고르면 생년월일을 붙임 (VarPick birth)", Pasted.Length ? Pasted[1] : "", "변수:123-45-67890")
Check("  7.6.0 점검 menu1: 항목 이름을 붙여넣기에 넘김 / VarPick은 로그를 직접 쓰지 않음 (작업 시작 뒤 PasteToWorkWindow가 씀)", (PastedItems.Length ? PastedItems[1] : "") "|" LogLines.Length, "생년월일|0")
Pasted := [], Absorbed := [], TipLines := []
CurrentBirthDate := ""
VarPick("birth")
Check("VarPick birth 빈 값 -> 붙이지 않고 안내", Pasted.Length "|" (Absorbed.Length ? Absorbed[1] : "") "|" (TipLines.Length ? TipLines[1] : ""), "0|빈 변수 안내|⚠️ [변수] 값 없음")   ; 7.4.0 툴팁 간소화
Pasted := []
VarPick("no")
Check("옛 이름 'no'는 붙이지 않음 (7.6.0 계약번호는 'contract')", Pasted.Length, 0)
CurrentBirthDate := "19900101"
VarPick("reset")
Check("변수삭제 -> 생년월일 지움 + 저장 파일도 빈 값", CurrentBirthDate "|" IniRead(HudIniFile, "Session", "BirthDate", "?"), "|")
try FileDelete(HudIniFile)

; ---------- 10) 7.6.0 HUD 3줄·물결 키 메뉴·변수삭제 (사용자 2026-10-27) / 0.0.1 CSMS 줄·빨간 글자 조각·계약자 전화번호 (사용자 2026-11-02) ----------
Out("10) HUD 3줄·물결 키 메뉴 (7.6.0 / 0.0.1)")
SetAll() {
    global
    CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentArsType := "렌탈해지"
    CurrentCsmsName := "홍길동", CurrentCsmsKind := "실사용자", CurrentContractNo := "23456789", CurrentProductGroup := "정수기"
    CurrentCsmsAddr := "서울 강남구 테헤란로 1 A동 101호", CurrentBirthDate := "19900101", CurrentArsVerified := false
    CurrentCsmsPhone := "01098765432"
}
HudText() {
    s := ""
    for r in HudRows()
        s .= r.label "  " r.text "`n"
    return s
}
; 색 조각 글: '글{색}' 이어 붙임 (색 없는 조각은 글만) / parts가 없으면 '(없음)'
PartsText(r) {
    if !r.HasOwnProp("parts")
        return "(없음)"
    s := ""
    for p in r.parts
        s .= "[" p.t "]" (p.HasOwnProp("color") ? "{" p.color "}" : "")
    return s
}
PartsJoin(r) {
    s := ""
    for p in r.parts
        s .= p.t
    return s
}
SetAll()
Check("HUD 3줄 (값 있음 - H6 전화번호 하이픈 / 0.0.1 CSMS 줄 '이름 | 휴대폰번호 | 실사용자', 계약번호·제품군 없음)", HudText(), "인입  홍길동 | 010-1234-5678 | 렌탈해지`nCSMS  홍길동 | 010-9876-5432 | 실사용자`n주소  서울 강남구 테헤란로 1 A동 101호`n")
Check("  줄은 3개 (라벨 인입·CSMS·주소)", (r := HudRows()).Length "|" r[1].label "|" r[2].label "|" r[3].label, "3|인입|CSMS|주소")
Check("  0.0.1 계약번호·제품군이 있어도 HUD 글에 안 나옴 (값은 그대로)", (InStr(HudText(), "23456789") || InStr(HudText(), "정수기")) "|" CurrentContractNo "|" CurrentProductGroup, "0|23456789|정수기")
CurrentCsmsKind := "계약자"
Check("  계약자 -> '이름 | 계약자' (번호 칸 없음 - 번호 값이 있어도)", HudRows()[2].text, "홍길동 | 계약자")
CurrentCsmsKind := "실사용자", CurrentCsmsPhone := ""
Check("  실사용자 + 번호 못 읽음 -> '이름 | - | 실사용자' (개발 결정)", HudRows()[2].text, "홍길동 | - | 실사용자")
CurrentCsmsPhone := "0111234567"
Check("  실사용자 번호 10자리 -> 하이픈 3-3-4 (HudPhone)", HudRows()[2].text, "홍길동 | 011-123-4567 | 실사용자")
CurrentArsType := "", CurrentCsmsKind := " "
Check("  빈 값·빈칸 값 -> '-' / 종류 모름 -> '이름 | -' (두 칸)", HudRows()[1].text "/" HudRows()[2].text, "홍길동 | 010-1234-5678 | -/홍길동 | -")
CurrentCsmsAddr := "서울`r`n  강남구`t테헤란로"
Check("  값 안 줄바꿈·탭·빈칸 여럿 -> 빈칸 하나 (줄은 HUD가 너비로 바꿈)", HudRows()[3].text, "서울 강남구 테헤란로")
Check("OneLineText", OneLineText("  a`r`n b`t c  "), "a b c")

; HUD 개선 (사용자 선택 2026-10-27 - 보이는 것만)
; H6 전화번호 하이픈 (HUD에서만 - 01x 11자리 3-4-4 / 10자리 3-3-4 / 02는 2-(3|4)-4 / 그 밖·숫자 아님 그대로)
ph := ""
for p in ["01012345678", "0111234567", "021234567", "0212345678", "0311234567", "15887777", "010-1234-5678", "0101234567890", "02123", " 01012345678 ", "", "abc"]
    ph .= "[" HudPhone(p) "]"
Check("H6 HudPhone 모양", ph, "[010-1234-5678][011-123-4567][02-123-4567][02-1234-5678][0311234567][15887777][010-1234-5678][0101234567890][02123][010-1234-5678][][abc]")
SetAll()
Check("  인입 줄에만 하이픈 / 전역·물결 메뉴 [F2] 미리보기·붙일 값은 숫자 그대로", HudRows()[1].text "|" CurrentPhoneNumber "|" TildeMenuRows()[2].text "|" SessionVarText("phone"), "홍길동 | 010-1234-5678 | 렌탈해지|01012345678|[F2]  전화번호 : 01012345678|01012345678")
; H7 본인확인 '(확인)' - HUD 이름 뒤만 (붙이는 이름은 이름만)
CurrentArsVerified := true
Check("H7 본인확인 -> 이름 뒤 '(확인)' / 물결 [F1] 미리보기·붙일 값은 이름만", HudRows()[1].text "|" TildeMenuRows()[1].text "|" SessionVarText("name"), "홍길동(확인) | 010-1234-5678 | 렌탈해지|[F1]  인입 이름 : 홍길동|홍길동")
CurrentCustomerName := ""
Check("  이름 빈 값 + 본인확인 -> '(확인)'만 (7.8.0 점검 gap3)", HudRows()[1].text, "(확인) | 010-1234-5678 | 렌탈해지")
CurrentArsVerified := false, CurrentCustomerName := "홍길동"
Check("  확인 아님 -> 이름만", HudRows()[1].text, "홍길동 | 010-1234-5678 | 렌탈해지")

; 0.0.1 색 글자 조각 (사용자 2026-11-02 최종 '다를 때만 주황'): 인입 이름 부분 = 본인확인이면 빨강 FF5252 / CSMS 이름 = 두 이름이 비지 않았고 다르면 주황 FFA726
;  / 전화번호는 색 없음 (같아도 칠하지 않음)
SetAll()
r := HudRows()
Check("확인 안 됨 + 이름 같음 -> 색 없음 (세 줄 모두 parts 없음)", PartsText(r[1]) "|" PartsText(r[2]) "|" PartsText(r[3]), "(없음)|(없음)|(없음)")
CurrentArsVerified := true
r := HudRows()
Check("확인 -> 인입 이름 부분 빨강 / 이름 같음 -> CSMS 이름 색 없음", PartsText(r[1]) " / " PartsText(r[2]), "[홍길동(확인)]{FF5252}[ | 010-1234-5678 | 렌탈해지] / (없음)")
Check("  조각을 이어 붙이면 text와 같음 / 주소 줄은 parts 없음", ((PartsJoin(r[1]) == r[1].text) ? 1 : 0) "|" PartsText(r[3]), "1|(없음)")
CurrentCsmsName := "김철수"
r := HudRows()
Check("확인 + 이름 다름 -> 인입 이름 빨강 · CSMS 이름 주황 (실사용자)", PartsText(r[1]) " / " PartsText(r[2]), "[홍길동(확인)]{FF5252}[ | 010-1234-5678 | 렌탈해지] / [김철수]{FFA726}[ | 010-9876-5432 | 실사용자]")
Check("  조각을 이어 붙이면 text와 같음 (두 줄)", (PartsJoin(r[1]) == r[1].text && PartsJoin(r[2]) == r[2].text) ? 1 : 0, 1)
CurrentArsVerified := false, CurrentCsmsKind := "계약자"
Check("확인 안 됨 + 이름 다름 -> CSMS 이름만 주황 (계약자도)", PartsText(HudRows()[1]) " / " PartsText(HudRows()[2]), "(없음) / [김철수]{FFA726}[ | 계약자]")
CurrentCsmsKind := "실사용자", CurrentCsmsName := " 홍 길동`r`n"
Check("  CSMS 이름 빈칸·줄바꿈만 다름 -> 같은 이름 -> 색 없음 (빈칸 모두 지워 비교 - 개발 결정)", PartsText(HudRows()[2]), "(없음)")
CurrentCsmsName := ""
Check("  CSMS 이름 빈 값 -> 색 없음 (한쪽 이름 빔)", PartsText(HudRows()[2]) "|" HudRows()[2].text, "(없음)|- | 010-9876-5432 | 실사용자")
CurrentCsmsName := "김철수", CurrentCustomerName := ""
Check("  인입 이름 빈 값 -> 색 없음 (한쪽 이름 빔)", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "(없음)|(없음)")
CurrentArsVerified := true
Check("  인입 이름 빈 값 + 확인 -> '(확인)'만 빨강 / CSMS 색 없음", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "[(확인)]{FF5252}[ | 010-1234-5678 | 렌탈해지]|(없음)")
SetAll()
CurrentCsmsPhone := "01012345678"
Check("번호 위아래가 같아도 색 없음 (번호는 칠하지 않음)", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "(없음)|(없음)")
; HudPartsRow: 같은 색 이웃 조각은 합침 / 색 없는 조각만이면 parts 없음 / 빈 색('')은 색 없음
pr := HudPartsRow("x", [{ t: "a", color: "FF5252" }, { t: "b", color: "FF5252" }, { t: " | " }, { t: "c", color: "" }, { t: "d", color: "123456" }], true)
Check("HudPartsRow: 같은 색 이웃 합침·빈 색은 기본색 / text·filled", PartsText(pr) "|" pr.text "|" pr.filled, "[ab]{FF5252}[ | c][d]{123456}|ab | cd|1")
Check("  색 조각 없음 -> parts 없음", PartsText(HudPartsRow("x", [{ t: "a" }, { t: " | b", color: "" }], false)), "(없음)")
; HudNamesDiffer
Check("HudNamesDiffer: 다름·같음·빈칸만 다름·하나 빔·둘 다 빔", HudNamesDiffer("홍길동", "홍길순") HudNamesDiffer("홍길동", "홍길동") HudNamesDiffer("홍 길동", " 홍길동`t") HudNamesDiffer("홍길동", "") HudNamesDiffer("", " "), "10000")
; HudPartsForDraw: 조각 맨 앞 빈칸을 앞 조각 끝으로 (글 칸이 맨 앞 빈칸을 그리는지에 기대지 않음) / 빈칸만인 조각은 없어짐 / 넘긴 배열은 그대로
src := [{ t: "김철수", color: "FFA726" }, { t: " | 010-1234-5678 | 실사용자" }]
dr := HudPartsForDraw(src)
Check("HudPartsForDraw: 앞 빈칸 -> 앞 조각 끝", PartsText({ parts: dr }), "[김철수 ]{FFA726}[| 010-1234-5678 | 실사용자]")
Check("  이어 붙이면 원래 글과 같음 / 넘긴 배열 그대로", PartsJoin({ parts: dr }) "|" src[2].t "|" src[1].t, "김철수 | 010-1234-5678 | 실사용자| | 010-1234-5678 | 실사용자|김철수")
Check("  빈칸만인 조각은 없어짐 · 첫 조각 앞 빈칸은 그대로", PartsText({ parts: HudPartsForDraw([{ t: " a" }, { t: "  ", color: "FF5252" }, { t: "b", color: "FF5252" }]) }), "[ a  ][b]{FF5252}")
; HudPiecesFit: 모두 잰 값이고 합이 값 칸 안이면 true (개발 결정: 넘치거나 못 재면 그 줄만 값 칸 하나에 기본색 - 줄마다 따로, 두 줄은 짝이 아님)
Check("HudPiecesFit: 안·딱 맞음·넘침·못 잼(0)·빈 배열", HudPiecesFit([116, 30, 100], 340) HudPiecesFit([170, 170], 340) HudPiecesFit([200, 141], 340) HudPiecesFit([100, 0], 340) HudPiecesFit([], 340), "11000")
; H3 값 있음 표시 (모든 칸 '-'인 줄만 false -> HudLayout이 회색 777777)
Fl() {
    s := ""
    for r in HudRows()
        s .= r.filled ? "1" : "0"
    return s
}
SetAll()
Check("H3 값 다 있음 -> 세 줄 모두 값 있음", Fl(), "111")
CurrentCsmsName := "", CurrentCsmsKind := "", CurrentContractNo := "", CurrentProductGroup := " ", CurrentCsmsAddr := "`r`n", CurrentCsmsPhone := ""
Check("  CSMS 줄 모두 빈 값(빈칸만 포함)·주소 줄바꿈만 -> 그 줄만 값 없음", Fl() "|" HudRows()[2].text "|" HudRows()[3].text, "100|- | -|-")
CurrentProductGroup := "정수기", CurrentContractNo := "23456789", CurrentCsmsPhone := "01012345678"
Check("  0.0.1 계약번호·제품군·번호만 있으면 CSMS 줄은 값 없음(회색) - HUD에 안 보이는 값", Fl() "|" HudRows()[2].text, "100|- | -")
CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := true
Check("  인입 줄 모두 빈 값 (본인확인 표시만 남아도) -> 값 없음(회색) - 글은 '(확인)'(빨강 조각)", Fl() "|" HudRows()[1].text "|" PartsText(HudRows()[1]), "000|(확인) | - | -|[(확인)]{FF5252}[ | - | -]")
srcH := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("H3 HudLayout: 값 없음이면 777777·있으면 White (실행 파일 글)", InStr(srcH, "want := (!row.HasOwnProp(`"filled`") || row.filled) ? `"White`" : `"777777`"") ? 1 : 0, 1)
Check("H1 HUD 기본 불투명도 225 (HudAlpha·[옵션] 기본값) / +Border / 크기는 안쪽 크기로", (InStr(srcH, "global HudAlpha             := 225") && OptionValue(Map(), "HUD투명도") == 225 && InStr(srcH, "Gui(`"+AlwaysOnTop -Caption +Border +ToolWindow") && InStr(srcH, "HudSetClientSize(HudWidth, h)") && !InStr(srcH, "HudGui.Move(, , HudWidth, h)")) ? 1 : 0, 1)
; 0.0.1 HudLayout (창을 띄워야 해 흉내 실행은 못 함 - 실행 파일 글로 확인): 조각 칸은 줄 바꿈 없음(0x8C)·숨김으로 만듦 / 색 없는 조각은 줄 기본색 / 조각이 안 들면 값 칸 하나
Check("0.0.1 HudLayout 조각 칸 (실행 파일 글)", (InStr(srcH, "pcs.Push(HudGui.Add(`"Text`", `"x`" valX `" y`" y `" w`" valW `" +0x8C Hidden`"))") && InStr(srcH, "c := (p.HasOwnProp(`"color`") && p.color != `"`") ? p.color : want")
    && InStr(srcH, "usePieces := (parts.Length && HudPiecesFit(ws, valW))") && InStr(srcH, "for pc in c[5]") && !InStr(srcH, "HudPartsAgree") && !InStr(srcH, "fitIn")) ? 1 : 0, 1)   ; (한 줄만 넘침 -> 그 줄만 기본색: 줄마다 usePieces, 두 줄 맞춤 없음)
Check("  마지막 점검 hud-3: 색 조각이 안 들면 로그 한 줄 (HudLayout이 판정 글을 만들어 HudNoFitLogText로)", (InStr(srcH, "if ((logText := HudNoFitLogText(row.label, fitText, noFitLogged)) != `"`")") && InStr(srcH, "fitText := wBad ? `"너비 못 잼`" : `"너비 합 `" wSum `" > 칸 `" valW")) ? 1 : 0, 1)
; HudNoFitLogText: 판정 글이 바뀐 때만 로그 (같은 상태로 다시 그릴 때 되풀이 안 함 / 다시 들어가면 기억 지움)
nm := Map(), seq := ""
for st in [["인입", "너비 합 600 > 칸 520"], ["인입", "너비 합 600 > 칸 520"], ["인입", ""], ["인입", "너비 합 600 > 칸 520"], ["인입", "너비 합 640 > 칸 520"], ["CSMS", "너비 못 잼"], ["인입", "너비 합 640 > 칸 520"]]
    seq .= "[" HudNoFitLogText(st[1], st[2], nm) "]"
Check("HudNoFitLogText: 안 들어감 -> 같은 상태 -> 들어감 -> 다시 안 들어감 -> 너비만 다름 -> 다른 줄 -> 같은 상태"
    , seq, "[HUD  색 글자 줄 안 들어감 (인입 줄 · 너비 합 600 > 칸 520)][][][HUD  색 글자 줄 안 들어감 (인입 줄 · 너비 합 600 > 칸 520)][HUD  색 글자 줄 안 들어감 (인입 줄 · 너비 합 640 > 칸 520)][HUD  색 글자 줄 안 들어감 (CSMS 줄 · 너비 못 잼)][]")
Check("  기억: 줄 이름 -> 마지막 판정 글 (들어가면 지움)", (HudNoFitLogText("CSMS", "", nm), nm.Count "|" nm["인입"]), "1|너비 합 640 > 칸 520")

; 물결 메뉴 줄: 순서·키·회색·고를 수 없음 (사용자 최종 순서: 인입 이름·전화번호·CSMS 이름·생년월일·계약번호·주소·변수삭제 / 0.0.1 [F4] 계약자 전화번호 - 뒤는 한 칸씩, 변수삭제 F8)
SetAll()
PrevHwnd := 0, PopupManager.shown := 0, PopupManager.IsOpen := false, PopupManager.Busy := false
IsMacroRunning := false, IsConfirming := false
ShowTildeMenu()
tc := PopupManager.shown
Check("물결 메뉴가 뜸 (id tilde)", IsObject(tc) ? tc.id : "", "tilde")
Check("  키 순서 F1~F9 / 아래 안내 '[F1 ~ F9] 선택' (0.1.0 [F9] HUD 설정)", PopupKeys(tc) "|" (IsObject(tc) ? tc.footer : ""), "F1 F2 F3 F4 F5 F6 F7 F8 F9|[F1 ~ F9] 선택   |   [Esc] 닫기")
Check("  줄 글 (값 미리보기)", PopupRowsText(tc), "[F1]  인입 이름 : 홍길동`n[F2]  전화번호 : 01012345678`n[F3]  CSMS 이름 : 홍길동`n[F4]  계약자 전화번호 : 01098765432`n[F5]  생년월일 : 19900101`n[F6]  계약번호 : 23456789`n[F7]  주소 : 서울 강남구 테헤란로 1 A동…`n[F8]  🧹 변수삭제 (전체 초기화)`n[F9]  ⚙ HUD 설정 (투명도·클릭 통과)`n")
Check("  PrevHwnd = 열 때 앞 창 (붙일 창)", PrevHwnd == WinActive("A") ? 1 : 0, 1)
; 고르면 그 값을 붙임 (VarPick -> PasteToWorkWindow '변수')
picks := "", items := ""
for rw in tc.rows
    if (rw.HasOwnProp("key") && rw.key != "F8" && rw.key != "F9") {
        Pasted := [], PastedItems := []
        rw.action.Call()
        picks .= rw.key "=" (Pasted.Length ? Pasted[1] : "") " "
        items .= (PastedItems.Length ? PastedItems[1] : "") "/"
    }
Check("  F1~F7 고르면 각 값을 붙임 ([F4] 계약자 전화번호는 숫자 그대로)", Trim(picks), "F1=변수:홍길동 F2=변수:01012345678 F3=변수:홍길동 F4=변수:01098765432 F5=변수:19900101 F6=변수:23456789 F7=변수:서울 강남구 테헤란로 1 A동 101호")
Check("  붙여넣기에 넘기는 항목 이름 (로그 'VAR' 줄용 - 고객 값 아님)", items, "인입 이름/전화번호/CSMS 이름/계약자 전화번호/생년월일/계약번호/주소/")
; 0.1.0 [F9] HUD 설정 -> 바로 열지 않고 메뉴가 닫히고 고른 작업 표시가 풀린 뒤(타이머 30ms 한 번) 설정 창 (가짜 HudSettingsFromMenu)
f9 := 0
for rw in tc.rows
    if (rw.HasOwnProp("key") && rw.key == "F9")
        f9 := rw
MenuSetOpened := 0, MenuSetState := "", Pasted := []
; (실제 길 흉내: KeyDispatch가 F키 넣는 중 표시(KeyQ.starting)를, HandleKey가 고른 작업 표시(Busy)를 켠 채 동작을 부르고 끝에 끔)
PopupManager.Busy := true, KeyQ.starting := 1
if IsObject(f9)
    f9.action.Call()
nowCnt := MenuSetOpened
PopupManager.Busy := false, KeyQ.starting := 0
Sleep(100)
Check("  0.1.0 [F9] HUD 설정 -> 그 자리에서는 안 열고 타이머로 한 번 / 붙여넣기 없음 / 글색", nowCnt "|" MenuSetOpened "|" Pasted.Length "|" (IsObject(f9) ? f9.color : ""), "0|1|0|90CAF9")
Check("  0.1.0 점검 docs-5: 설정 창을 여는 때는 고른 작업 표시(Busy)·F키 넣는 중(starting)이 풀린 뒤", MenuSetState, "0|0")
; 0.1.0 점검 settings-4·5: HUD 설정 창이 앞이면 물결 메뉴·F4 이력셋이 먼저 설정 창을 닫고(앞에 있던 창 되돌림) 지금 앞 창을 붙일 창으로 (ActiveWorkWin)
;  (가짜 설정 창 = 지금 앞 창 번호 / 되돌릴 창은 0 - 시험이 다른 창을 앞으로 가져오지 않게. 되돌리는 판정은 HudSetRestoreTarget 시험 10-2절)
HudSetGui := { Hwnd: WinActive("A"), Destroy: FakeDestroy }, HudSetPrevHwnd := 0, PrevHwnd := 0, PopupManager.shown := 0, DestroyN := 0
HudAlpha := 225, HudAlphaUser := 0, HudSetOpenAlpha := 225
ShowTildeMenu()
Check("  0.1.0 설정 창이 앞 -> 물결 메뉴가 먼저 설정 창을 닫음 (창 없앰·비움) · PrevHwnd = 지금 앞 창 · 메뉴는 뜸", DestroyN "|" (HudSetGui == "") "|" (PrevHwnd == WinActive("A") ? 1 : 0) "|" (IsObject(PopupManager.shown) ? PopupManager.shown.id : ""), "1|1|1|tilde")
HudSetGui := ""
Check("  0.1.0 설정 창 없음 -> 지금 앞 창 (닫지 않음)", (ActiveWorkWin() == WinActive("A") ? 1 : 0) "|" DestroyN, "1|1")
; 빈 값 -> 회색·키 없음
CurrentCsmsName := "", CurrentCsmsAddr := "", CurrentContractNo := "", CurrentCsmsPhone := ""
PopupManager.shown := 0
ShowTildeMenu()
tc := PopupManager.shown
grayRows := ""
for rw in tc.rows
    if (rw.HasOwnProp("text") && !rw.HasOwnProp("key"))
        grayRows .= rw.text "(" rw.color ") "
Check("빈 값 줄은 회색·키 없음 (CSMS 이름·계약자 전화번호·계약번호·주소)", Trim(grayRows), "[F3]  CSMS 이름 : -(666666) [F4]  계약자 전화번호 : -(666666) [F6]  계약번호 : -(666666) [F7]  주소 : -(666666)")
Check("  고를 수 있는 키 = 값 있는 줄 + F8·F9", PopupKeys(tc), "F1 F2 F5 F8 F9")
; '&'는 '&&'로 (팝업 글 칸이 & 를 밑줄로 먹음) / 긴 값은 18자까지
CurrentCustomerName := "R&D 홍길동"
Check("  '&' -> '&&'", TildeMenuRows()[1].text, "[F1]  인입 이름 : R&&D 홍길동")
; 열지 않는 때: 작업 중·확인창·팝업 열림(이 메뉴 포함)·고른 작업 시작 중 (Show가 열린 팝업의 onCancel을 부르지 않게)
notOpen := ""
for st in [["작업 중", 1, 0, 0, 0], ["확인창", 0, 1, 0, 0], ["팝업 열림", 0, 0, 1, 0], ["고른 작업 시작 중", 0, 0, 0, 1]] {
    IsMacroRunning := st[2], IsConfirming := st[3], PopupManager.IsOpen := st[4], PopupManager.Busy := st[5]
    PopupManager.shown := 0
    ShowTildeMenu()
    notOpen .= (IsObject(PopupManager.shown) ? "열림" : "안 열림") " "
}
IsMacroRunning := false, IsConfirming := false, PopupManager.IsOpen := false, PopupManager.Busy := false
Check("작업 중·확인창·팝업 열림·고른 작업 시작 중 -> 안 엶", Trim(notOpen), "안 열림 안 열림 안 열림 안 열림")
Check("SessionVarLabel / 모르는 이름", SessionVarLabel("addr") "|" SessionVarLabel("contract") "|" SessionVarLabel("csmsPhone") "|" SessionVarText("x"), "주소|계약번호|계약자 전화번호|")
CurrentCsmsPhone := "01098765432"
Check("  SessionVarText csmsPhone = 계약자 전화번호 (숫자 그대로)", SessionVarText("csmsPhone"), "01098765432")

; 변수삭제 = 물결 메뉴 [F8] (0.0.1 - 예전 [F7]) -> 새 값까지 모두 지움 (HUD 세 줄 '-') / 직전 고객 판별 기준 LastRecordedPhone은 남김
SetAll()
LastRecordedPhone := "01012345678"
try FileDelete(HudIniFile)
SaveSessionState()
Check("새 값(인입유형·본인확인·CSMS 이름·종류·주소)도 저장 파일에 씀 (7.8.0 점검 f11 - 새로고침 뒤에도 HUD에)", IniRead(HudIniFile, "Session", "ArsType", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsName", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsKind", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsAddr", "(없음)"), CurrentArsType "|" CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr)
Check("  0.0.1 계약자 전화번호도 저장 (CsmsPhone - 숫자만)", IniRead(HudIniFile, "Session", "CsmsPhone", "(없음)"), "01098765432")
f4body := FileRead(HudIniFile)
Check("  저장 파일에 CSMS 종류·주소·인입유형 글이 있음 (7.8.0)", (InStr(f4body, "실사용자") && InStr(f4body, "테헤란로") && InStr(f4body, "렌탈해지")) ? 1 : 0, 1)
CurrentCsmsPhone := ""
LoadSessionState()
Check("  되살림: 이름·CSMS 이름 / 0.0.1 계약자 전화번호", CurrentCustomerName "|" CurrentCsmsName "|" CurrentCsmsPhone, "홍길동|홍길동|01098765432")
IniDelete(HudIniFile, "Session", "CsmsPhone")
CurrentCsmsPhone := "그대로"
LoadSessionState()
Check("  예전 상태 파일(CsmsPhone 없음) -> 메모리 값 그대로 (F12 뒤 처음이면 빈 값)", CurrentCsmsPhone, "그대로")
SetAll()
PrevHwnd := 0, PopupManager.shown := 0
ShowTildeMenu()
f8 := 0
for rw in PopupManager.shown.rows
    if (rw.HasOwnProp("key") && rw.key == "F8")
        f8 := rw
TipLines := [], Absorbed := []
if IsObject(f8)
    f8.action.Call()
Check("[F8] 변수삭제 -> HUD 세 줄 모두 '-' (CSMS 줄 '- | -')", HudText(), "인입  - | - | -`nCSMS  - | -`n주소  -`n")
Check("  전역 모두 빈 값 (새 값·계약자 전화번호 포함)", CurrentCustomerName CurrentPhoneNumber CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentContractNo CurrentProductGroup CurrentCsmsAddr CurrentBirthDate CurrentCsmsPhone, "")
Check("  저장 파일의 계약자 전화번호도 빈 값", IniRead(HudIniFile, "Session", "CsmsPhone", "(없음)"), "")
Check("  LastRecordedPhone은 남김", LastRecordedPhone, "01012345678")
Check("  안내·키 떼기 기다림 (예전 변수삭제와 같음)", (TipLines.Length ? TipLines[1] : "") "|" (Absorbed.Length ? Absorbed[1] : ""), "🧹 [변수] 모두 삭제|변수삭제")
SetAll()
CurrentArsVerified := true
ResetSessionVariables()   ; F3 팝업 [F3]·[F4] 보내기 뒤와 같은 함수
Check("ResetSessionVariables(F3 보내기 뒤) -> 새 값도 지움 (H7 본인확인·계약자 전화번호 포함) / 세 줄 모두 값 없음(H3 회색)", CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentCsmsAddr CurrentCsmsPhone "|" CurrentArsVerified "|" Fl(), "|0|000")
try FileDelete(HudIniFile)

; ---------- 10-2) 0.1.0 HUD 칸 복사·HUD 설정 창 (사용자 2026-11-02 '칸을 누르면 클립보드로 · 투명도 슬라이드 · 클릭 통과 단추') ----------
;  (누름·타이머·클립보드 넣기·설정 창 만들기는 창이 있어야 해 흉내 실행 못 함 - 순수 함수·저장 값 읽기·실행 파일 글만)
Out("10-2) HUD 칸 복사·설정 창 (0.1.0)")
CellsText(r) {
    s := ""
    for c in (r.HasOwnProp("cells") ? r.cells : [])
        s .= ((A_Index > 1) ? " / " : "") c.name "=" c.copy
    return r.HasOwnProp("cells") ? s : "(칸 없음)"
}
CellsJoin(r) {
    s := ""
    for c in r.cells
        s .= ((A_Index > 1) ? " | " : "") c.t
    return s
}
SetAll()
KeyQ.list := ["F1", "F4"]
r := HudRows()
Check("cells: 인입 줄 (이름·숫자만 번호·인입유형)", CellsText(r[1]), "인입 이름=홍길동 / 전화번호=01012345678 / 인입유형=렌탈해지")
Check("  CSMS 줄 실사용자 (이름·계약자 전화번호 숫자만·구분) / 주소 줄 하나 / 선입력 줄 칸 없음", CellsText(r[2]) "|" CellsText(r[3]) "|" CellsText(r[4]), "CSMS 이름=홍길동 / 계약자 전화번호=01098765432 / CSMS 구분=실사용자|주소=서울 강남구 테헤란로 1 A동 101호|(칸 없음)")
Check("  칸 글을 ' | '로 이으면 줄 글과 같음 (세 줄)", (CellsJoin(r[1]) == r[1].text) (CellsJoin(r[2]) == r[2].text) (CellsJoin(r[3]) == r[3].text), "111")
KeyQ.list := []
CurrentArsVerified := true, CurrentCsmsKind := "계약자", CurrentCsmsName := "김철수"
r := HudRows()
Check("  본인확인 -> 보이는 글 '홍길동(확인)'·넣을 글 이름만 / 계약자 -> 번호 칸 없음 (두 칸)", r[1].cells[1].t "|" r[1].cells[1].copy "|" CellsText(r[2]) "|" (CellsJoin(r[2]) == r[2].text), "홍길동(확인)|홍길동|CSMS 이름=김철수 / CSMS 구분=계약자|1")
CurrentCustomerName := "", CurrentPhoneNumber := " ", CurrentCsmsAddr := "서울`n강남구"
r := HudRows()
Check("  빈 값 -> 보이는 글 '(확인)'·'-' / 넣을 글 '' / 주소는 한 줄로", r[1].cells[1].t "|" r[1].cells[1].copy "|" r[1].cells[2].t "|" r[1].cells[2].copy "|" r[3].cells[1].copy, "(확인)||-||서울 강남구")
; HudCellBounds: ' | ' 가운데가 경계 / 마지막 칸은 값 칸 끝까지 / 첫 줄에 다 들어가는지 / 못 잼 -> 빈 표
BT(b) {
    s := ""
    for i, v in b.bounds
        s .= ((v == Floor(v)) ? Integer(v) : v) (b.fits[i] ? "" : "x") " "   ; (경계는 소수일 수 있음 - 정수면 정수로 보임)
    return Trim(s)
}
Check("HudCellBounds: 한 줄 (30·190·260 / 칸 520)", BT(HudCellBounds([30, 190, 260], [60, 220], 520)), "45 205 520")
Check("  줄 바꿈 (칸 200 - 셋째 칸은 첫 줄에 안 들어감, 경계는 칸 끝까지)", BT(HudCellBounds([30, 190, 260], [60, 220], 200)), "45 200 200x")
Check("  칸 하나 / 못 잼(0) -> 빈 표 (끝 칸·구분 너비)", BT(HudCellBounds([30], [], 520)) "|" BT(HudCellBounds([30, 0], [60], 520)) "|" BT(HudCellBounds([30, 190], [0], 520)), "520||")
; HudCellEntry (가짜 HudTextW = 글자마다 10px): 칸 경계 = 앞에서부터 이은 글 너비
SetAll()
r := HudRows()
m := [HudCellEntry(0, r[1], 8, 25, 25, 80, 520), HudCellEntry(0, r[2], 36, 25, 25, 80, 520), HudCellEntry(0, r[3], 64, 50, 25, 80, 520), HudCellEntry(0, { label: "선입력", text: "F1" }, 117, 25, 25, 80, 520)]
Check("HudCellEntry: 인입 줄 경계 ('홍길동' 30·' | ' 60 -> 45 / +'010-1234-5678' 190·220 -> 205 / 끝 520) · 주소 줄 520 · 선입력 줄 없음", BT(m[1]) "|" BT(m[3]) "|" BT(m[4]) "|" m[1].label m[1].top m[1].bottom, "45 205 520|520||인입833")
CellAt(x, y) => (t := HudCellHit(m, x, y), t.r ":" t.c)
Check("HudCellHit: 이름·경계 바로 앞·경계·번호·인입유형·값 칸 끝 넘음", CellAt(90, 10) " " CellAt(124, 10) " " CellAt(125, 10) " " CellAt(284, 10) " " CellAt(285, 10) " " CellAt(599, 10) " " CellAt(600, 10), "1:1 1:1 1:2 1:2 1:3 1:3 1:0")
Check("  라벨 칸·줄 사이·주소 둘째 줄·선입력 줄·HUD 아래", CellAt(50, 10) " " CellAt(90, 34) " " CellAt(300, 100) " " CellAt(100, 120) " " CellAt(100, 300), "1:0 0:0 3:1 4:0 0:0")
mw := [HudCellEntry(0, r[1], 8, 50, 25, 80, 200)]   ; 인입 줄이 칸 200에서 두 줄로
CellAtW(x, y) => (t := HudCellHit(mw, x, y), t.r ":" t.c)
Check("  줄 바꿈 된 인입 줄: 첫 줄 이름·번호 / 첫 줄 끝 / 둘째 줄 -> 알 수 없음(-1)", CellAtW(90, 10) " " CellAtW(200, 10) " " CellAtW(279, 10) " " CellAtW(90, 40), "1:1 1:2 1:2 1:-1")
mf := [{ label: "인입", top: 0, bottom: 25, lineH: 25, valX: 80, valW: 520, cells: r[1].cells, bounds: [], fits: [] }]   ; 너비 못 잼
Check("  너비 못 잼 -> 알 수 없음", HudCellHit(mf, 100, 10).c, -1)
; HudCopyPlan: 칸 아님 / 작업 중 / 알 수 없음 / 빈 칸 / 복사
PL(p) => p.text "|" p.tip "|" p.name "|" p.log
Check("HudCopyPlan: 칸 아님 -> 아무것도 안 함", PL(HudCopyPlan(m, { r: 1, c: 0 }, false)), "|||")
Check("  전화번호 -> 숫자만 + '📋 전화번호 복사'", PL(HudCopyPlan(m, { r: 1, c: 2 }, false)), "01012345678|📋 전화번호 복사|전화번호|")
Check("  계약자 전화번호·주소", PL(HudCopyPlan(m, { r: 2, c: 2 }, false)) " / " PL(HudCopyPlan(m, { r: 3, c: 1 }, false)), "01098765432|📋 계약자 전화번호 복사|계약자 전화번호| / 서울 강남구 테헤란로 1 A동 101호|📋 주소 복사|주소|")
Check("  작업 중 -> 안 넣음 + 툴팁·로그 (줄 이름만)", PL(HudCopyPlan(m, { r: 1, c: 2 }, true)), "|⏳ 작업 중 - 복사 안 함||HUD  작업 중이라 칸 복사 안 함 (인입 줄)")
Check("  알 수 없음 -> 안 넣음 + 툴팁·로그", PL(HudCopyPlan(mw, { r: 1, c: -1 }, false)), "|⚠️ 칸을 알 수 없음 - 복사 안 함||HUD  누른 칸을 알 수 없음 (인입 줄)")
CurrentCsmsName := "", CurrentArsVerified := true
r := HudRows()
m2 := [HudCellEntry(0, r[1], 8, 25, 25, 80, 520), HudCellEntry(0, r[2], 36, 25, 25, 80, 520)]
Check("  빈 칸('-') -> 안 넣음 + '비어 있음' / 본인확인 이름 -> 이름만", PL(HudCopyPlan(m2, { r: 2, c: 1 }, false)) " / " PL(HudCopyPlan(m2, { r: 1, c: 1 }, false)), "|⚠️ CSMS 이름 비어 있음 - 복사 안 함|CSMS 이름| / 홍길동|📋 인입 이름 복사|인입 이름|")
Check("  로그에 고객 값 없음 (작업 중·알 수 없음 로그 = 줄 이름만)", (InStr(HudCopyPlan(m, { r: 1, c: 1 }, true).log, "홍길동") || InStr(HudCopyPlan(mw, { r: 1, c: -1 }, false).log, "010")) ? 1 : 0, 0)
; HudDragMoved: 끌기 거리(양옆으로 cx·cy)를 넘어야 끌기
Check("HudDragMoved: 4·4 안 / x 5 / y -5 / -4·3 안", HudDragMoved(4, 4, 4, 4) HudDragMoved(5, 0, 4, 4) HudDragMoved(0, -5, 4, 4) HudDragMoved(-4, 3, 4, 4), "0110")
; 0.1.0 점검 gap-1: 누름 메시지를 처리하는 순간 - 누르는 중+HUD 위 = 잡음 / 누르는 중+HUD 밖 = 무시(이미 끄는 중·다른 창 누름) / 이미 뗌 = 뗌 메시지만 기다림(끌지 않음)
Check("HudPressAccept: 누름·위 / 누름·밖 / 뗌·위 / 뗌·밖", HudPressAccept(1, 1) "|" HudPressAccept(1, 0) "|" HudPressAccept(0, 1) "|" HudPressAccept(0, 0), "cap||wait|wait")
XY(a) => a[1] "," a[2]
Check("HudLParamXY: 보통 / 잡은 동안 HUD 왼쪽 위 밖(음수 16비트) / 64비트 음수로 온 값", XY(HudLParamXY(0x00140010)) " " XY(HudLParamXY(0xFFF0FFFB)) " " XY(HudLParamXY(-983045)), "16,20 -5,-16 -5,-16")
; 0.1.0 점검 press-4: 끌기 시작 때 움직인 만큼 먼저 옮김 (커서와 HUD 사이가 처음 누른 자리 그대로)
Check("HudDragStartPos: (100,50) + (6,-3) / 보조 모니터 음수", XY(HudDragStartPos(100, 50, 6, -3)) " " XY(HudDragStartPos(-1800, 10, -5, 0)), "106,47 -1805,10")
; 저장 값 (hud_config.ini [HUD] Alpha·ClickThrough)
sv := ""
for s in ["", "180", " 60 ", "59", "256", "255", "abc", "1e2", "0180", "-100"]
    sv .= HudSavedAlphaValue(s) " "
Check("HudSavedAlphaValue: 60~255 정수만", Trim(sv), "0 180 60 0 0 255 0 0 0 0")
try FileDelete(HudIniFile)
HudAlpha := 225, HudAlphaUser := 0, HudClickThrough := true
HudLoadLook()
Check("HudLoadLook: 파일 없음 -> 저장 값 없음·클릭 통과 꺼짐·투명도 그대로", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "0|0|225")
IniWrite("150", HudIniFile, "HUD", "Alpha"), IniWrite("1", HudIniFile, "HUD", "ClickThrough")
HudLoadLook()
Check("  Alpha 150·ClickThrough 1 -> 150 (HudAlpha도)·켬", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "150|1|150")
IniWrite("30", HudIniFile, "HUD", "Alpha"), IniWrite("0", HudIniFile, "HUD", "ClickThrough")
HudAlpha := 225
HudLoadLook()
Check("  범위 밖 Alpha 30 -> 저장 값 없음 ([옵션] 값 그대로)·끔", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "0|0|225")
try FileDelete(HudIniFile)
HudAlphaUser := 0, HudClickThrough := false
Check("HudAlphaPick / HudClickThroughLabel", HudAlphaPick(225, 100) HudAlphaPick(225, 0) "|" HudClickThroughLabel(true) "|" HudClickThroughLabel(false), "100225|클릭 통과: 켜짐  (누르면 끔)|클릭 통과: 꺼짐  (누르면 켬)")
; HudSetPos: HUD 바로 아래 / 아래 모자라면 위 / 작업 영역 안으로
P2(a) => a[1] "," a[2]
Check("HudSetPos: 아래·위·오른쪽 끝·둘 다 모자람·왼쪽 보조 모니터", P2(HudSetPos(1000, 0, 120, 300, 200, 0, 0, 1920, 1040)) " " P2(HudSetPos(1000, 900, 120, 300, 200, 0, 0, 1920, 1040)) " " P2(HudSetPos(1800, 0, 120, 300, 200, 0, 0, 1920, 1040)) " " P2(HudSetPos(100, 100, 900, 300, 200, 0, 0, 1920, 1040)) " " P2(HudSetPos(-1900, 0, 120, 300, 200, -1920, 0, 0, 1040)), "1000,128 1000,692 1620,128 100,0 -1900,128")
wa := HudMonitorWorkArea(-99999, -99999)
MonitorGetWorkArea(MonitorGetPrimary(), &wl, &wtp, &wr, &wb)
Check("HudMonitorWorkArea: 어느 모니터에도 없는 점 -> 주 모니터 작업 영역", wa[1] "," wa[2] "," wa[3] "," wa[4], wl "," wtp "," wr "," wb)
; 0.1.0 점검 docs-4: 설정 창 함수 (가짜 단추·창 - HudGui가 없어 HUD에는 안 바뀜, hud_config.ini는 시험 파일)
;  · gap-2 투명도 저장 판정: 저장 값과 같으면 안 씀 / 저장 값이 있으면 다를 때마다 / 없으면 연 때 값과 다를 때만
Check("HudAlphaShouldSave: 같음·누르기만·바꿈·저장 값 있음에서 연 때 값으로 되돌림", HudAlphaShouldSave(150, 150, 225) HudAlphaShouldSave(225, 0, 225) HudAlphaShouldSave(150, 0, 225) HudAlphaShouldSave(225, 150, 225), "0011")
try FileDelete(HudIniFile)
HudAlpha := 225, HudAlphaUser := 0, HudSetOpenAlpha := 225, HudSetNum := { Value: "" }, LogLines := []
HudSetSlide({ Value: 200 }, 5)
st1 := HudAlpha "|" HudSetNum.Value "|" IniRead(HudIniFile, "HUD", "Alpha", "없음")
HudSetSlide({ Value: 225 }, 8)
st2 := HudAlpha "|" IniRead(HudIniFile, "HUD", "Alpha", "없음")
HudSetSlide({ Value: 150 }, 8)
st3 := HudAlphaUser "|" IniRead(HudIniFile, "HUD", "Alpha", "없음") "|" (LogLines.Length ? LogLines[LogLines.Length] : "")
HudSetSlide({ Value: 225 }, 4)
st4 := HudAlphaUser "|" IniRead(HudIniFile, "HUD", "Alpha", "없음")
Check("HudSetSlide: 끄는 중(5) 바로 바뀜·저장 안 함 / 연 때 값으로 놓음 -> 저장 안 함 (gap-2)", st1 " / " st2, "200|200|없음 / 225|없음")
Check("  150으로 놓음 -> 저장·로그 / 다시 225로 놓음 -> 저장 값 맞춤", st3 " / " st4, "150|150|HUD  투명도 저장 150 (HUD 설정 창 - [옵션] HUD투명도보다 우선) / 225|225")
HudClickThrough := false, HudSetBtn := { Text: "" }, HudSetCloseBtn := { Focus: FakeFocus }, FocusN := 0, HudTips := [], LogLines := []
HudSetToggleClickThrough()
Check("HudSetToggleClickThrough: 켬 -> 단추 글·포커스 [닫기](settings-6)·저장·로그·2번 툴팁", HudClickThrough "|" HudSetBtn.Text "|" FocusN "|" IniRead(HudIniFile, "HUD", "ClickThrough", "없음") "|" (LogLines.Length ? LogLines[1] : "") "|" (HudTips.Length ? HudTips[1] : ""), "1|클릭 통과: 켜짐  (누르면 끔)|1|1|HUD  클릭 통과 켬|2:HUD 클릭 통과 켬 - 끄려면 물결(~) 메뉴 [F9]")
HudSetToggleClickThrough()
Check("  다시 누름 -> 끔", HudClickThrough "|" IniRead(HudIniFile, "HUD", "ClickThrough", "없음") "|" HudTips[HudTips.Length], "0|0|2:HUD 클릭 통과 끔")
; 닫기: 앞이 아닌 설정 창 (없는 창 번호) -> 저장 판정·창 없앰·비움·되돌릴 창 없음 / 앞인 설정 창 + 되돌릴 창 0 -> 닫고 0
HudSetGui := { Hwnd: 0x7FFFFFF0, Destroy: FakeDestroy }, HudSetPrevHwnd := 0, DestroyN := 0
r1 := HudSettingsClose()
Check("HudSettingsClose: 창 없앰·전역 비움·되돌린 창 0", DestroyN "|" (HudSetGui == "") "|" (HudSetBtn == "") "|" (HudSetCloseBtn == "") "|" r1, "1|1|1|1|0")
HudSetGui := { Hwnd: 0x7FFFFFF0, Destroy: FakeDestroy }
Check("  HudSettingsCloseIfFront: 설정 창이 앞이 아니면 닫지 않음", HudSettingsCloseIfFront() "|" (HudSetGui != "") "|" DestroyN, "0|1|1")
HudSetGui := { Hwnd: WinActive("A"), Destroy: FakeDestroy }
Check("  설정 창이 앞이면 닫음 (되돌릴 창 0 - 시험은 다른 창을 앞으로 가져오지 않음)", HudSettingsFront() "|" HudSettingsCloseIfFront() "|" (HudSetGui == "") "|" DestroyN, "1|0|1|2")
Check("HudSetRestoreTarget: 되돌림 / 앞 아니었음 / 기억 없음 / 창 없어짐 / 작업 중", HudSetRestoreTarget(1, 100, 1, 0) "|" HudSetRestoreTarget(0, 100, 1, 0) "|" HudSetRestoreTarget(1, 0, 1, 0) "|" HudSetRestoreTarget(1, 100, 0, 0) "|" HudSetRestoreTarget(1, 100, 1, 1), "100|0|0|0|0")
Check("HudSetDeactivated (설정 창 저절로 닫힘 판정): 비활성 0·활성 1·클릭 활성 2·최소화+비활성·최소화+활성", HudSetDeactivated(0) HudSetDeactivated(1) HudSetDeactivated(2) HudSetDeactivated(0x10000) HudSetDeactivated(0x10001), "10010")
try FileDelete(HudIniFile)
HudAlpha := 225, HudAlphaUser := 0, HudClickThrough := false
; 0.1.0 점검 docs-4·press-1·press-2: HudClickCell (실제 블록 - t4p, 가짜 클립보드) - 2번 툴팁 / F2 증상 선택 대기 중이면 F2 백업도 새 값
HudCellMap := m, IsMacroRunning := false, IsConfirming := false, PopupManager.Busy := false, KeyQ.starting := 0
Step3Context := {}, Step3ClipBak := "원래", Step3ClipBakAll := "ALL", FakeClipboard := "처음", FakeClipOk := true, HudTips := [], LogLines := []
HudClickCell(90, 10)
Check("HudClickCell: 이름 칸 -> 클립보드·2번 툴팁·로그(칸 이름·글자 수) / F2 대기 아님 -> F2 백업 그대로", FakeClipboard "|" HudTips[HudTips.Length] "|" LogLines[LogLines.Length] "|" Step3ClipBak "|" Step3ClipBakAll, "홍길동|2:📋 인입 이름 복사|HUD  칸 복사 (인입 이름 · 3자)|원래|ALL")
Step3Context := { chromeHwnd: 123 }, LogLines := []
HudClickCell(130, 10)
Check("  F2 증상 선택 대기 중 -> 전화번호 숫자만 + F2 백업도 새 값(바이너리 백업 지움) + 로그", FakeClipboard "|" Step3ClipBak "|" Step3ClipBakAll "|" LogLines.Length "|" LogLines[2], "01012345678|01012345678||2|HUD  증상 선택 대기 중 - F2 클립보드 백업도 복사한 값으로")
Step3Context := {}, IsMacroRunning := true, HudTips := [], LogLines := []
HudClickCell(130, 10)
Check("  작업 중 -> 클립보드 그대로·2번 툴팁·로그 (줄 이름만)", FakeClipboard "|" HudTips[1] "|" LogLines[1], "01012345678|2:⏳ 작업 중 - 복사 안 함|HUD  작업 중이라 칸 복사 안 함 (인입 줄)")
IsMacroRunning := false, FakeClipOk := false, HudTips := [], LogLines := []
HudClickCell(90, 10)
Check("  클립보드에 못 넣음 -> '⚠️ 복사 못 함'·로그", HudTips[1] "|" LogLines[1], "2:⚠️ 복사 못 함|HUD  칸 복사 못 함 (인입 이름 - 클립보드에 넣지 못함)")
FakeClipOk := true, HudTips := [], LogLines := []
HudClickCell(50, 10)
Check("  라벨 칸 -> 아무것도 안 함 (툴팁·로그 없음)", HudTips.Length "|" LogLines.Length, "0|0")
Check("  HUD 툴팁은 1번(Tip)을 쓰지 않음 (HudClickCell·설정 창 글)", (InStr(srcH, "HudTip(plan.tip, 1200)") && !InStr(srcH, " Tip(plan.tip") && !InStr(srcH, " Tip(`"⏳ 작업 중") && !InStr(srcH, " Tip(HudClickThrough") && InStr(srcH, "ToolTip(msg, , , 2)") && InStr(srcH, "HudTip(`"⏳ 작업 중 - 끝난 뒤 다시`", 1500)")) ? 1 : 0, 1)
HudCellMap := [], Step3ClipBak := "", Step3ClipBakAll := ""
; 실행 파일 글 (창이 있어야 하는 부분 - 흉내 실행 못 함)
Check("0.1.0 HudLayout 칸 자리 기억·CreateHudGui 누름·뗌·두 번 누르기·잡기 잃음·우클릭·클릭 통과 적용 (실행 파일 글)", (InStr(srcH, "cellMap.Push(HudCellEntry(val, row, y, h, lineH, valX, valW))") && InStr(srcH, "HudCellMap := cellMap")
    && InStr(srcH, "OnMessage(0x0203, OnHudLButtonDown)") && InStr(srcH, "OnMessage(0x0202, OnHudLButtonUp)") && InStr(srcH, "OnMessage(0x0215, OnHudCaptureChanged)") && InStr(srcH, "OnMessage(0x0205, OnHudRButtonUp)")
    && InStr(srcH, "HudApplyClickThrough()                `; 0.1.0") && InStr(srcH, "DllCall(`"SetCapture`", `"Ptr`", hwnd)") && InStr(srcH, "OnMessage(0x0200, OnHudMouseMove)") && InStr(srcH, "OnMessage(0x0200, OnHudMouseMove, 0)")
    && InStr(srcH, "WinMove(np[1], np[2], , , h)") && InStr(srcH, "PostMessage(0xA1, 2, 0, , h)   `; WM_NCLBUTTONDOWN + HTCAPTION (예전처럼 끌어 옮김)")
    && InStr(srcH, "SetTimer(HudClickCell.Bind(p[1] / scale, p[2] / scale), -1)") && InStr(srcH, "if !DllCall(`"IsWindowVisible`", `"Ptr`", hwnd)")
    && InStr(srcH, "DllCall(`"GetSystemMetrics`", `"Int`", 68, `"Int`")") && InStr(srcH, "WinSetExStyle(HudClickThrough ? `"+0x20`" : `"-0x20`", HudGui.Hwnd)")
    && InStr(srcH, "Range60-255 AltSubmit") && InStr(srcH, "HudLoadLook()   `; 0.1.0") && InStr(srcH, "OnMessage(0x0006, OnHudSetActivate)")) ? 1 : 0, 1)
Check("  설정 창은 제목줄 있는 창 (-Caption 없음 - uia_test 팝업 판정에 안 걸림)", InStr(srcH, "Gui(`"+AlwaysOnTop +ToolWindow -MinimizeBox -MaximizeBox`", `"HUD 설정`")") ? 1 : 0, 1)
oh := SubStr(srcH, InStr(srcH, "`nHudSettingsOpen(from"), 900)
Check("  settings-1·3: 작업 중(남은 선입력 포함)·팝업 열림 확인이 '이미 열림'보다 먼저", (InStr(oh, "KeyQ.list.Length") && InStr(oh, "KeyQ.list.Length") < InStr(oh, "if (PopupManager.IsOpen) {") && InStr(oh, "if (PopupManager.IsOpen) {") < InStr(oh, "if (HudSetGui != `"`") {")) ? 1 : 0, 1)
SetAll()
HudSetGui := "", HudSetPrevHwnd := 0, HudSetNum := "", HudSetBtn := "", HudSetCloseBtn := ""

; ---------- 10-3) 0.1.0 고침 검증 press-2·set-2: HUD 누름·끌기·뗌 메시지 함수 / 설정 창 저절로 닫힘 (실제 블록 t4m - 창·마우스·타이머 가짜) ----------
Out("10-3) HUD 누름 메시지·설정 창 저절로 닫힘 (0.1.0 고침 검증)")
HudGui := { Hwnd: 123 }
MStart(down := 1, vis := 1, cx := 1100, cy := 20) {
    global
    MSeq := [], MDown := down, MVisible := vis, MCurX := cx, MCurY := cy, MCapture := 0, MWin := [1000, 0, 600, 150]
    HudPress := { on: false, cap: false, cx: 0, cy: 0, up: 0 }
}
; 누름 -> 끌기 거리 안 움직임 -> 4px 넘게 움직임 -> 뗌
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
s1 := MSeqText(), MSeq := []
OnHudMouseMove(1, LP(103, 20), 0x200, 123)
s2 := MSeqText()
OnHudMouseMove(1, LP(106, 21), 0x200, 123)
s3 := MSeqText(), MSeq := []
OnHudLButtonUp(0, LP(106, 21), 0x202, 123)
Check("누름 -> 마우스 잡기·움직임 받기 켬·보조 타이머 50ms", s1, "SetCapture|OnMsg:0x200:1|Timer:HudPressTick:50")
Check("  3px 움직임 -> 아무것도 안 함 (끌기 거리 4px)", s2, "")
Check("  6px 움직임 -> 누름 끝(움직임 받기·타이머 끔) -> 잡기 놓음 -> 움직인 만큼 먼저 옮김 -> 끌기 시작 (순서)", s3, "OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|Move:1006,1|Post:0xA1")
Check("  끈 뒤 뗌 -> 아무것도 안 함 (복사 타이머 없음)", MSeqText() "|" HudPress.on, "|0")
; 누름 -> 그 자리에서 뗌 -> 복사 1번
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := []
OnHudLButtonUp(0, LP(101, 21), 0x202, 123)
Check("누름 -> 뗌 -> 누름 끝·잡기 놓음·복사 타이머 1번 (메시지 함수 밖에서 복사)", MSeqText() "|" HudPress.on, "OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|Timer:BoundFunc:-1|0")
; 이미 뗀 누름 (처리가 늦음) -> 잡지 않음 / 그 뒤 움직임 메시지가 와도 끌지 않음
MStart(0)
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
s1 := MSeqText(), MSeq := []
OnHudMouseMove(1, LP(120, 20), 0x200, 123)
Check("이미 뗀 누름 -> 잡지 않고 뗌 메시지만 기다림 / 움직임이 와도 끌지 않음 (누름 끝만)", s1 " / " MSeqText(), "OnMsg:0x200:1|Timer:HudPressTick:50 / OnMsg:0x200:0|Timer:HudPressTick:0")
; 누르는 중인데 커서가 HUD 밖 (이미 끄는 중·다른 창 누름) -> 무시
MStart(1, 1, 2000, 500)
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
Check("누르는 중 + 커서가 HUD 밖 -> 아무것도 안 함", MSeqText() "|" HudPress.on, "|0")
; 잡기를 잃음 (다른 창이 마우스를 가져감) -> 누름 끝 (놓을 잡기 없음) / 그 뒤 뗌 -> 복사 없음
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], MCapture := 999
OnHudCaptureChanged(0, 999, 0x215, 123)
OnHudLButtonUp(0, LP(100, 20), 0x202, 123)
Check("잡기를 잃음 -> 누름 끝 (잡기 놓지 않음)·뒤 뗌은 복사 안 함", MSeqText() "|" HudPress.on, "OnMsg:0x200:0|Timer:HudPressTick:0|0")
; 숨은 HUD (F8) - 누름 / 누른 뒤 숨고 뗌·움직임 (고침 검증 press-1)
MStart(1, 0)
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
Check("숨은 HUD 누름 -> 아무것도 안 함", MSeqText() "|" HudPress.on, "|0")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], MVisible := 0
OnHudLButtonUp(0, LP(100, 20), 0x202, 123)
Check("  누른 뒤 숨고 뗌 -> 누름 끝·잡기 놓음·복사 없음", MSeqText() "|" HudPress.on, "OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|0")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], MVisible := 0
OnHudMouseMove(1, LP(120, 20), 0x200, 123)
Check("  누른 뒤 숨고 움직임 -> 누름 끝·끌지 않음", MSeqText() "|" HudPress.on, "OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|0")
; 보조 타이머: 뗐는데 뗌 메시지가 안 옴 -> 세 번째에 누름 끝 / 누르는 중이면 셈을 지움 / 숨으면 바로 끝
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], MDown := 0
HudPressTick(), HudPressTick()
t2 := HudPress.on
MDown := 1, HudPressTick(), MDown := 0, HudPressTick(), HudPressTick()
t4 := HudPress.on
HudPressTick()
Check("HudPressTick: 뗌 두 번 -> 그대로 / 누름으로 셈 지움 -> 다시 두 번 그대로 / 세 번째 -> 누름 끝·잡기 놓음", t2 "|" t4 "|" HudPress.on "|" MSeqText(), "1|1|0|OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], MVisible := 0
HudPressTick()
Check("  누르는 중 HUD가 숨음 -> 바로 누름 끝", HudPress.on "|" MSeqText(), "0|OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 999)
Check("다른 창(팝업·설정 창 단추)의 누름 -> 그대로 넘김", MSeqText() "|" HudPress.on, "|0")
; set-2: 설정 창 저절로 닫힘 (WM_ACTIVATE) - 다른 창 / 활성 / 비활성 -> 타이머 / 타이머 때 다시 앞이면 닫지 않음
HudAlpha := 225, HudAlphaUser := 0, HudSetOpenAlpha := 225, HudSetPrevHwnd := 0, DestroyN := 0
HudSetGui := { Hwnd: 555, Destroy: FakeDestroy }
MSeq := []
OnHudSetActivate(0, 0, 6, 777)
a1 := MSeqText()
OnHudSetActivate(1, 0, 6, 555)
a2 := MSeqText()
OnHudSetActivate(0, 0, 6, 555)
Check("OnHudSetActivate: 다른 창 비활성 -> 없음 / 설정 창 활성 -> 없음 / 설정 창 비활성 -> 10ms 뒤 닫기 타이머", a1 "|" a2 "|" MSeqText(), "||Timer:HudSettingsAutoClose:-10")
HudSetGui := { Hwnd: WinActive("A"), Destroy: FakeDestroy }
HudSettingsAutoClose()
Check("  타이머 때 설정 창이 다시 앞 -> 닫지 않음", (HudSetGui != "") "|" DestroyN, "1|0")
HudSetGui := { Hwnd: 0x7FFFFFF0, Destroy: FakeDestroy }
HudSettingsAutoClose()
Check("  타이머 때도 앞이 아님 -> 닫음 (창 없앰·비움 - 되돌릴 창 없음)", (HudSetGui == "") "|" DestroyN, "1|1")
HudSetGui := "", HudGui := "", HudPress := { on: false, cap: false, cx: 0, cy: 0, up: 0 }, MSeq := []

; ---------- 11) 7.6.0 점검 menu1: 실제 PasteToWorkWindow - 'VAR' 로그는 작업 시작 바로 뒤 (작업 로그 모음 -> 멈춤 오류 파일 '이번 작업 로그'에 남음) ----------
Out("11) PasteToWorkWindow 'VAR' 로그 자리 (7.6.0 점검 menu1)")
PrevHwnd := 0, IsMacroRunning := false, IsConfirming := false, LogLines := [], FakePasteRes := 1, FakeRestoreOk := true
RealPasteToWorkWindow("서울 A동", "변수", "주소")
Check("작업 시작 줄 바로 다음 'VAR' 줄 (항목 이름·글자 수만, 고객 값 없음)", (LogLines.Length >= 2 ? LogLines[1] "|" LogLines[2] : ""), "RUN  [변수 붙여넣기] 시작|VAR  붙일 값: 주소 (5자)")
Check("  끝 '완료'", LogLines.Length ? LogLines[LogLines.Length] : "", "RUN  END 완료")
LogLines := []
RealPasteToWorkWindow("본문", "이력셋")
varN := 0
for oneLine in LogLines
    varN += InStr(oneLine, "VAR") ? 1 : 0
Check("이력셋(항목 이름 없음) -> 'VAR' 줄 없음", varN "|" LogLines.Length, "0|2")
LogLines := [], TipLines := [], IsMacroRunning := true   ; 다른 작업 중 -> 시작 거절
RealPasteToWorkWindow("서울 A동", "변수", "주소")
Check("다른 작업 중이라 시작을 거절하면 'VAR' 줄도 없음", LogLines.Length, 0)
IsMacroRunning := false
LogLines := [], FakePasteRes := 0, StopCalls := []
RealPasteToWorkWindow("서울 A동", "변수", "주소")
FakePasteRes := 1
Check("붙여넣기 확인 안 됨 멈춤 -> 'VAR' 줄은 멈춤 전 작업 로그에 / 할 일 '물결 키 메뉴로'", (LogLines.Length >= 2 ? LogLines[2] : "") "|" (StopCalls.Length ? StopCalls[1].opt.todo : ""), "VAR  붙일 값: 주소 (5자)|칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 물결 키 메뉴로 다시)")
Check("  원래 클립보드는 되돌린 뒤 (백업 비움)", Step4ClipBakText Step4ClipBakAll, "")

; 7.7.2 HUD 자리가 화면 안인지 (사용자 2026-11-02 '보조 모니터에 둔 HUD가 F12 뒤 처음 자리로' - 저장된 왼쪽 위 점이 어느 모니터 안이면 그대로)
MonitorGet(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
Check("HudPosOnScreen: 주 모니터 안 -> 참 / 오른쪽 아래 끝에 걸침 -> 참 / 멀리 밖 -> 거짓", HudPosOnScreen(ml + 100, mt + 100) "|" HudPosOnScreen(mr - 25, mb - 15) "|" HudPosOnScreen(-99999, -99999) HudPosOnScreen(99999, 99999), "1|1|00")
Loop MonitorGetCount() {   ; 이 PC의 모든 모니터 (보조 모니터 음수 좌표 포함)
    MonitorGet(A_Index, &l, &t, &r, &b)
    Check("  모니터 " A_Index " 안쪽 -> 참", HudPosOnScreen(l + 50, t + 50), 1)
}

; ---------- 12) 0.0.1 판 확인 - 다시 붙일 파일 (사용자 2026-11-02 '0.0.1부터 다시': 옛 번호(앞자리 6 이상) 라이브러리는 낮은 판) ----------
Out("12) HKLibFixFile (0.0.1)")
L := "HK_lib.ahk (라이브러리)", X := "HK.ahk (실행 파일)"
Check("판 줄 없음 -> 라이브러리", HKLibFixFile("없음", "0.0.1"), L)
Check("새 번호: 라이브러리가 낮음 -> 라이브러리 / 높음 -> 실행 파일", HKLibFixFile("0.0.0", "0.0.1") "|" HKLibFixFile("0.1.0", "0.0.1") "|" HKLibFixFile("5.9.9", "0.0.2"), L "|" X "|" X)
Check("옛 번호 라이브러리(7.5.0·6.0.0) + 새 실행 파일 0.0.1 -> 라이브러리 (7.5.0 > 0.0.1이어도 - 예전 안내는 실행 파일)", HKLibFixFile("7.5.0", "0.0.1") "|" HKLibFixFile("6.0.0", "0.1.0"), L "|" L)
Check("옛 번호끼리는 예전 그대로 (7.6.0 > 7.5.0 -> 실행 파일 / 7.4.0 < 7.5.0 -> 라이브러리)", HKLibFixFile("7.6.0", "7.5.0") "|" HKLibFixFile("7.4.0", "7.5.0"), X "|" L)
Check("새 번호 라이브러리 + 옛 번호 실행 파일 -> 옛 쪽(실행 파일) 안내 (실제로는 옛 실행 파일에 이 함수가 없어 옛 안내 - 할일.md '두 파일 모두')", HKLibFixFile("0.0.1", "7.8.0"), X)

Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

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
; 7.6.0 점검 menu1: RealPasteToWorkWindow 시험용 가짜 (클립보드·작업 시작/끝·붙여넣기 확인 - 창·키를 건드리지 않음, PrevHwnd 0이면 창 전환 없음)
global FakeClipboard := "원래", FakePasteRes := 1
FakeClipWait(*) => true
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
; 7.6.0: '생년월일' 줄은 F4 팝업에서 물결 키 메뉴 [F4]로 옮김 (VarPick birth 그대로)
PrevHwnd := 0, PopupManager.shown := 0
ShowTildeMenu()
birthRow := 0
if IsObject(PopupManager.shown)
    for rw in PopupManager.shown.rows
        if (rw.HasOwnProp("text") && InStr(rw.text, "생년월일 :"))
            birthRow := rw
Check("물결 메뉴 '생년월일' 줄 (값) 키 F4", IsObject(birthRow) ? birthRow.text "|" birthRow.key : "", "[F4]  생년월일 : 123-45-67890|F4")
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

; ---------- 10) 7.6.0 HUD 3줄·물결 키 메뉴·변수삭제 (사용자 2026-10-27) ----------
Out("10) HUD 3줄·물결 키 메뉴 (7.6.0)")
SetAll() {
    global
    CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentArsType := "렌탈해지"
    CurrentCsmsName := "홍길동", CurrentCsmsKind := "실사용자", CurrentContractNo := "23456789", CurrentProductGroup := "정수기"
    CurrentCsmsAddr := "서울 강남구 테헤란로 1 A동 101호", CurrentBirthDate := "19900101", CurrentArsVerified := false
}
HudText() {
    s := ""
    for r in HudRows()
        s .= r.label "  " r.text "`n"
    return s
}
SetAll()
Check("HUD 3줄 (값 있음 - H6 전화번호는 하이픈으로)", HudText(), "인입  홍길동 | 010-1234-5678 | 렌탈해지`nCSMS  홍길동 | 실사용자 | 23456789 (정수기)`n주소  서울 강남구 테헤란로 1 A동 101호`n")
Check("  줄은 3개 (라벨 인입·CSMS·주소)", (r := HudRows()).Length "|" r[1].label "|" r[2].label "|" r[3].label, "3|인입|CSMS|주소")
CurrentProductGroup := ""
Check("  제품군 없음 -> 괄호 없이 계약번호만", HudRows()[2].text, "홍길동 | 실사용자 | 23456789")
CurrentContractNo := "", CurrentProductGroup := "정수기"
Check("  계약번호 없고 제품군만 -> '- (정수기)'", HudRows()[2].text, "홍길동 | 실사용자 | - (정수기)")
CurrentArsType := "", CurrentCsmsKind := " "
Check("  빈 값·빈칸 값 -> '-'", HudRows()[1].text "/" HudRows()[2].text, "홍길동 | 010-1234-5678 | -/홍길동 | - | - (정수기)")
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
; H7 본인확인 '(확인)' - HUD 이름 뒤만 (붙이는 이름은 이름만) / 이름이 빈 값이면 붙이지 않음
CurrentArsVerified := true
Check("H7 본인확인 -> 이름 뒤 '(확인)' / 물결 [F1] 미리보기·붙일 값은 이름만", HudRows()[1].text "|" TildeMenuRows()[1].text "|" SessionVarText("name"), "홍길동(확인) | 010-1234-5678 | 렌탈해지|[F1]  인입 이름 : 홍길동|홍길동")
CurrentCustomerName := ""
Check("  이름 빈 값 + 본인확인 -> '(확인)'만 (7.8.0 점검 gap3)", HudRows()[1].text, "(확인) | 010-1234-5678 | 렌탈해지")
CurrentArsVerified := false, CurrentCustomerName := "홍길동"
Check("  확인 아님 -> 이름만", HudRows()[1].text, "홍길동 | 010-1234-5678 | 렌탈해지")
; H3 값 있음 표시 (모든 칸 '-'인 줄만 false -> HudLayout이 회색 777777)
Fl() {
    s := ""
    for r in HudRows()
        s .= r.filled ? "1" : "0"
    return s
}
SetAll()
Check("H3 값 다 있음 -> 세 줄 모두 값 있음", Fl(), "111")
CurrentCsmsName := "", CurrentCsmsKind := "", CurrentContractNo := "", CurrentProductGroup := " ", CurrentCsmsAddr := "`r`n"
Check("  CSMS 줄 모두 빈 값(빈칸만 포함)·주소 줄바꿈만 -> 그 줄만 값 없음", Fl() "|" HudRows()[2].text "|" HudRows()[3].text, "100|- | - | -|-")
CurrentProductGroup := "정수기"
Check("  제품군 하나만 있어도 CSMS 줄은 값 있음 (일부 칸만 비면 흰색 그대로)", Fl(), "110")
CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := true
Check("  인입 줄 모두 빈 값 (본인확인 표시만 남아도) -> 값 없음(회색) - 글은 '(확인)' (7.8.0 점검 gap3)", Fl() "|" HudRows()[1].text, "010|(확인) | - | -")
srcH := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("H3 HudLayout: 값 없음이면 777777·있으면 White (실행 파일 글)", InStr(srcH, "want := (!row.HasOwnProp(`"filled`") || row.filled) ? `"White`" : `"777777`"") ? 1 : 0, 1)
Check("H1 HUD 기본 불투명도 225 (HudAlpha·[옵션] 기본값) / +Border / 크기는 안쪽 크기로", (InStr(srcH, "global HudAlpha             := 225") && OptionValue(Map(), "HUD투명도") == 225 && InStr(srcH, "Gui(`"+AlwaysOnTop -Caption +Border +ToolWindow") && InStr(srcH, "HudSetClientSize(HudWidth, h)") && !InStr(srcH, "HudGui.Move(, , HudWidth, h)")) ? 1 : 0, 1)

; 물결 메뉴 줄: 순서·키·회색·고를 수 없음 (사용자 최종 순서: 인입 이름·전화번호·CSMS 이름·생년월일·계약번호·주소·변수삭제)
SetAll()
PrevHwnd := 0, PopupManager.shown := 0, PopupManager.IsOpen := false, PopupManager.Busy := false
IsMacroRunning := false, IsConfirming := false
ShowTildeMenu()
tc := PopupManager.shown
Check("물결 메뉴가 뜸 (id tilde)", IsObject(tc) ? tc.id : "", "tilde")
Check("  키 순서 F1~F7", PopupKeys(tc), "F1 F2 F3 F4 F5 F6 F7")
Check("  줄 글 (값 미리보기)", PopupRowsText(tc), "[F1]  인입 이름 : 홍길동`n[F2]  전화번호 : 01012345678`n[F3]  CSMS 이름 : 홍길동`n[F4]  생년월일 : 19900101`n[F5]  계약번호 : 23456789`n[F6]  주소 : 서울 강남구 테헤란로 1 A동…`n[F7]  🧹 변수삭제 (전체 초기화)`n")
Check("  PrevHwnd = 열 때 앞 창 (붙일 창)", PrevHwnd == WinActive("A") ? 1 : 0, 1)
; 고르면 그 값을 붙임 (VarPick -> PasteToWorkWindow '변수')
picks := "", items := ""
for rw in tc.rows
    if (rw.HasOwnProp("key") && rw.key != "F7") {
        Pasted := [], PastedItems := []
        rw.action.Call()
        picks .= rw.key "=" (Pasted.Length ? Pasted[1] : "") " "
        items .= (PastedItems.Length ? PastedItems[1] : "") "/"
    }
Check("  F1~F6 고르면 각 값을 붙임", Trim(picks), "F1=변수:홍길동 F2=변수:01012345678 F3=변수:홍길동 F4=변수:19900101 F5=변수:23456789 F6=변수:서울 강남구 테헤란로 1 A동 101호")
Check("  붙여넣기에 넘기는 항목 이름 (로그 'VAR' 줄용 - 고객 값 아님)", items, "인입 이름/전화번호/CSMS 이름/생년월일/계약번호/주소/")
; 빈 값 -> 회색·키 없음
CurrentCsmsName := "", CurrentCsmsAddr := "", CurrentContractNo := ""
PopupManager.shown := 0
ShowTildeMenu()
tc := PopupManager.shown
grayRows := ""
for rw in tc.rows
    if (rw.HasOwnProp("text") && !rw.HasOwnProp("key"))
        grayRows .= rw.text "(" rw.color ") "
Check("빈 값 줄은 회색·키 없음 (CSMS 이름·계약번호·주소)", Trim(grayRows), "[F3]  CSMS 이름 : -(666666) [F5]  계약번호 : -(666666) [F6]  주소 : -(666666)")
Check("  고를 수 있는 키 = 값 있는 줄 + F7", PopupKeys(tc), "F1 F2 F4 F7")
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
Check("SessionVarLabel / 모르는 이름", SessionVarLabel("addr") "|" SessionVarLabel("contract") "|" SessionVarText("x"), "주소|계약번호|")

; 변수삭제 = 물결 메뉴 [F7] -> 새 값까지 모두 지움 (HUD 세 줄 '-') / 직전 고객 판별 기준 LastRecordedPhone은 남김 / 새 값은 저장 파일에 없음
SetAll()
LastRecordedPhone := "01012345678"
try FileDelete(HudIniFile)
SaveSessionState()
Check("새 값(인입유형·본인확인·CSMS 이름·종류·주소)도 저장 파일에 씀 (7.8.0 점검 f11 - 새로고침 뒤에도 HUD에)", IniRead(HudIniFile, "Session", "ArsType", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsName", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsKind", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsAddr", "(없음)"), CurrentArsType "|" CurrentCsmsName "|" CurrentCsmsKind "|" CurrentCsmsAddr)
f4body := FileRead(HudIniFile)
Check("  저장 파일에 CSMS 종류·주소·인입유형 글이 있음 (7.8.0)", (InStr(f4body, "실사용자") && InStr(f4body, "테헤란로") && InStr(f4body, "렌탈해지")) ? 1 : 0, 1)
LoadSessionState()
Check("  복원은 기존 값만 (새 값은 메모리 그대로 - F12 뒤에는 처음 빈 값)", CurrentCustomerName "|" CurrentCsmsName, "홍길동|홍길동")
PrevHwnd := 0, PopupManager.shown := 0
ShowTildeMenu()
f7 := 0
for rw in PopupManager.shown.rows
    if (rw.HasOwnProp("key") && rw.key == "F7")
        f7 := rw
TipLines := [], Absorbed := []
if IsObject(f7)
    f7.action.Call()
Check("[F7] 변수삭제 -> HUD 세 줄 모두 '-'", HudText(), "인입  - | - | -`nCSMS  - | - | -`n주소  -`n")
Check("  전역 모두 빈 값 (새 값 포함)", CurrentCustomerName CurrentPhoneNumber CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentContractNo CurrentProductGroup CurrentCsmsAddr CurrentBirthDate, "")
Check("  LastRecordedPhone은 남김", LastRecordedPhone, "01012345678")
Check("  안내·키 떼기 기다림 (예전 변수삭제와 같음)", (TipLines.Length ? TipLines[1] : "") "|" (Absorbed.Length ? Absorbed[1] : ""), "🧹 [변수] 모두 삭제|변수삭제")
SetAll()
CurrentArsVerified := true
ResetSessionVariables()   ; F3 팝업 [F3]·[F4] 보내기 뒤와 같은 함수
Check("ResetSessionVariables(F3 보내기 뒤) -> 새 값도 지움 (H7 본인확인 포함) / 세 줄 모두 값 없음(H3 회색)", CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentCsmsAddr "|" CurrentArsVerified "|" Fl(), "|0|000")
try FileDelete(HudIniFile)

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

Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

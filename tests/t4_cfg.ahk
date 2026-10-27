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
    static shown := 0   ; 7.3.0: ShowHistoryMenu가 넘긴 팝업 설정 (F4 '상담 세션 변수' 줄 시험)
    static Show(config) {
        this.shown := config
    }
}
; 7.3.0 생년월일 변수 시험용 가짜 (VarPick·ShowHistoryMenu가 부름)
global Pasted := [], Absorbed := [], CurrentBirthDate := ""
PasteToWorkWindow(text, kind) {
    global Pasted
    Pasted.Push(kind ":" text)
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
Check("ARS 구분 줄 안 씀 (7.0.3)", IniRead(HudIniFile, "Session", "ArsType", "(없음)"), "(없음)")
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
Check("sweep-4 '붙여넣기 확인 안 됨' 할 일 글이 실행 파일에 있음", InStr(srcPaste, "`"칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 F4로 다시)`"") ? 1 : 0, 1)
IsMacroRunning := true
t0 := A_TickCount
Check("없는 창 -> 신호 없음 -1", WaitWorkFocus(0), -1)
Check("  150ms 고정", (A_TickCount - t0) >= 140, 1)
FakeFocusCt := 50004
Check("크롬 편집칸 -> 1", ChromeEditFocused(), 1)
FakeFocusCt := 50000
Check("크롬 단추 -> 0", ChromeEditFocused(), 0)
IsMacroRunning := false

; ---------- 7) 변수 키 배정 (ShowHistoryMenu 안 계산과 같은 식) ----------
Out("7) 변수 키 배정")
FreeKeys(tpl) {
    maxTplNum := 0
    Loop 12
        if tpl.Has("F" A_Index)
            maxTplNum := A_Index
    freeKeys := []
    for pass in [1, 2] {
        Loop 12 {
            n := A_Index
            if ((pass == 1) ? (n > maxTplNum) : (n <= maxTplNum)) && !tpl.Has("F" n)
                freeKeys.Push("F" n)
        }
    }
    s := ""
    Loop Min(4, freeKeys.Length)
        s .= freeKeys[A_Index] " "
    return Trim(s)
}
Check("이력셋 F1~F4 -> F5~F8", FreeKeys(Map("F1", 1, "F2", 1, "F3", 1, "F4", 1)), "F5 F6 F7 F8")
Check("이력셋 없음 -> F1~F4 (c68)", FreeKeys(Map()), "F1 F2 F3 F4")
Check("이력셋 F1·F10 -> F11 F12 F2 F3", FreeKeys(Map("F1", 1, "F10", 1)), "F11 F12 F2 F3")

; ---------- 8) 제품군 칸 점검 (c63 두기) ----------
Out("8) ProductCellLooksWrong")
ProductMap := Map("정수기", { mid: "정수기", midIndex: 1, subIndex: 1 })
Check("날짜 모양 -> true", ProductCellLooksWrong("2026-10-22"), 1)
Check("매핑 이름 -> false", ProductCellLooksWrong("정수기"), 0)
Check("빈 값 unmapped 아님 (D4 대상 아님)", GetProductInfo("").unmapped, 0)
Check("매핑 없는 글자 unmapped (D4)", GetProductInfo("냉장고").unmapped, 1)

; ---------- 9) 7.3.0 생년월일 변수 (사용자 2026-10-27): 세션 저장·복원 / 변수삭제 / F4 팝업 '생년월일' 줄 / VarPick birth ----------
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
; F4 팝업: '계약번호' 줄 -> '생년월일' 줄 (VarPick birth) / 이력셋 제목 {계약번호}는 그대로
cfgBak := Configs, Configs := { History: { Load: (*) => 0 } }
HistoryTemplates := Map("F1", { title: "제목 {계약번호}", body: "본문" })
IsMacroRunning := false, IsConfirming := false, PopupManager.shown := 0
ShowHistoryMenu()
Configs := cfgBak
rowsTxt := "", birthRow := 0
if IsObject(PopupManager.shown)
    for rw in PopupManager.shown.rows
        if rw.HasOwnProp("text") {
            rowsTxt .= rw.text "`n"
            if InStr(rw.text, "생년월일 :")
                birthRow := rw
        }
Check("F4 팝업에 '생년월일' 줄 (값) / '계약번호' 줄 없음", (InStr(rowsTxt, "[F4]   생년월일 : 123-45-67890") && !InStr(rowsTxt, "계약번호 :")) ? 1 : 0, 1)
Check("  이력셋 제목 {계약번호}는 그대로 계약번호", InStr(rowsTxt, "[F1]  제목 23456789") ? 1 : 0, 1)
Check("  '생년월일' 줄 키 F4", IsObject(birthRow) ? birthRow.key : "", "F4")
Pasted := []
if IsObject(birthRow)
    birthRow.action.Call()
Check("  '생년월일' 고르면 생년월일을 붙임 (VarPick birth)", Pasted.Length ? Pasted[1] : "", "변수:123-45-67890")
Pasted := [], Absorbed := [], TipLines := []
CurrentBirthDate := ""
VarPick("birth")
Check("VarPick birth 빈 값 -> 붙이지 않고 안내", Pasted.Length "|" (Absorbed.Length ? Absorbed[1] : "") "|" (TipLines.Length ? TipLines[1] : ""), "0|빈 변수 안내|⚠️ [변수] 값 없음")   ; 7.4.0 툴팁 간소화
Pasted := []
VarPick("no")
Check("옛 'no'(계약번호)는 붙이지 않음 (팝업 줄이 없어짐)", Pasted.Length, 0)
CurrentBirthDate := "19900101"
VarPick("reset")
Check("변수삭제 -> 생년월일 지움 + 저장 파일도 빈 값", CurrentBirthDate "|" IniRead(HudIniFile, "Session", "BirthDate", "?"), "|")
try FileDelete(HudIniFile)

Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

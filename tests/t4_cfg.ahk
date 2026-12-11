#NoTrayIcon
#SingleInstance Off
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | " e.File " line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [4단계 흉내 실행] cfgtest\t_cfg.ahk를 v7 실제 블록(make_t4.ps1 -> t4_blocks.ahk)으로 바꾼 것 - 창·키·클립보드 안 건드림
#Include 생성\t4_blocks.ahk
#Include 생성\t4p_blocks.ahk   ; 7.6.0 점검 menu1: 실제 PasteToWorkWindow (이름 RealPasteToWorkWindow - make_t4.ps1)
#Include 생성\t4m_blocks.ahk   ; 0.1.0 고침 검증: HUD 누름·끌기·뗌 메시지 함수 (창·마우스·타이머 가짜 - 10-3절 / 0.6.0: 작은 HUD 설정 창 저절로 닫힘은 뺌)
KeysApply(bind) => KeysSet(bind)   ; 0.10.0 가짜 단축키 등록 (진짜는 Hotkey()로 등록 - 시험 중 키를 잡지 않게 / 표만 맞춤)

; ---------- 가짜 함수·전역 ----------
global LogLines := [], TipLines := [], StopCalls := [], Warned := []
global HudIniFile := A_ScriptDir "\생성\t4_hud.ini", OldHudIniFile := A_ScriptDir "\생성\t4_old_hud.ini", SettingsGen := 1   ; 0.6.0 (HK_config.ini 자리 - 시험 파일)
global CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentContractNo := "", CurrentProductGroup := ""
global CurrentProductGroups := ""   ; 0.19.0 F3 납부방법 줄 제품군 (Shift+F2 여러 제품군)
global LastRecordedPhone := "", DummyContractNo := "12345678", TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0   ; (0.9.0 CSMS 창)
global RegShowN := 0
SettingsRegShow() {   ; 0.9.0: 자동 등록이 부르는 설정 창 글 갱신 (가짜 - 부른 수만)
    global RegShowN
    RegShowN += 1
}
global AiClickContract := "", Step3Context := {}, PrevHwnd := 0
global SymptomList := [{ name: "계약 관련", keyword: "계약 관련" }]
global SendTitleText := "기본 제목", SendContentText := "기본 본문"
global OptCurrent := Map(), AgentName := "", PayLineText := "", HudAlphaDef := 225   ; 0.6.0
global HistoryTemplates := Map(), ProductMap := Map()
global HudAlpha := 170, HudGui := "", RecommendWaitSec := 20
global HudInPrev := false, HudClickBar := ""   ; 0.6.0 UI/UX H1 '이전' 인입 줄 · H3 클릭 통과 띠 (실행 파일 맨 위 전역과 같은 처음 값)
global LogEnabled := true, LogKeepDays := 14
global WaitScale := 1.0, StaleRecheckSec := 10, CsmsLookupOn := true, F3ResultTarget := "기타_기타"
global Configs := "", IsMacroRunning := false, IsConfirming := false
global Step4ClipBakText := "", Step4ClipBakAll := ""
global FakeFocusCt := 0, FakeRestoreOk := true, Part2Called := 0, Step3Restored := 0, LabelsRefreshed := 0

Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg)
}
Tip(msg, ms := 2000, bg := "", mem := true) {   ; (0.6.0 T1: 셋째 인자 바탕 종류 - 가짜는 받기만)
    global TipLines
    TipLines.Push(msg)
}
IsBrowserExe(name) => (name = "chrome.exe" || name = "msedge.exe")   ; (0.23.0 원본과 같게 - 크롬·엣지)
global UpdateHudN := 0, KeepOnScreenN := 0, LastAnchor := ""   ; 0.3.0 HudApplySize 시험: 다시 그리기·화면 안으로 부른 수 / 그때 왼쪽 끌기 기준(점검 edge-2)
global HudHiddenByUser := false, HudEdgeStep := false, HudEdgeAnchor := 0   ; 0.3.0 점검 edge-1·2
UpdateHud() {
    global UpdateHudN, LastAnchor, HudEdgeAnchor
    UpdateHudN += 1
    LastAnchor := IsObject(HudEdgeAnchor) ? HudEdgeAnchor.right "/" HudEdgeAnchor.minX : ""
}
; 0.11.0 마우스 옆 선입력 표시: 그리기·따라다니기는 가짜 (창 없음 - 실제 KeyQTipUpdate·Show·Hide가 HudVisibleApply(F7·F8)에서 불림, F7 절)
global QTipDrawN := 0
KeyQTipDraw(text) {
    global QTipDrawN
    QTipDrawN += 1
}
KeyQTipFollow() => 0   ; (실제 SetTimer가 50ms마다 부름 - 아무것도 안 함, 숨기면 꺼짐)
HudKeepOnScreen(oldW := 0, oldH := 0) {
    global KeepOnScreenN
    KeepOnScreenN += 1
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
ProcessStep3_Part2_Symptom(sel, num := 0) {   ; (0.22.0: SelectSymptom이 고른 번호도 넘김 - 로그 '고른 증상(n번)')
    global Part2Called, Part2Num
    Part2Called += 1, Part2Num := num
}
global Part2Num := 0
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
global CurrentContractEnd := ""   ; 0.10.0 계약종료일 (HUD CSMS 줄 맨 끝)
; 0.1.0 HUD 칸 복사·HUD 모양 값 (HudLoadLook·ActiveWorkWin·ApplyOptions가 봄 / 물결 메뉴 [F9]는 가짜 SettingsFromMenu)
; (0.6.0 전반 점검 E6: 0.6.0에서 뺀 작은 HUD 설정 창의 전역 HudSet* 12개·가짜 FakeFocus·FakeDestroy를 뺌 - 지금 상태는 SetWin.gui)
global HudAlphaUser := 0, HudClickThrough := false, HudCellMap := [], MenuSetOpened := 0, MenuSetState := ""
global HudPress := { on: false, cap: false, cx: 0, cy: 0, up: 0 }
; 0.3.0 HUD 글자 크기·너비 (0.6.0부터 설정 창 화면 탭)
global HudFontSize := 14, HudFontNow := 14, HudFontUser := 0, HudWidthPct := 100, HudWidthUser := 0, HudWidth := 616, HudRowCtrls := []
global Step3ClipBak := "", Step3ClipBakAll := "", HudTips := []
; 0.1.0 점검 docs-5: 불릴 때 '고른 작업 표시'(PopupManager.Busy)·'F키 넣는 중'(KeyQ.starting)을 기록 -> 풀린 뒤 불렸는지 검사
SettingsFromMenu() {   ; 0.6.0 물결 메뉴 [F9] = 통합 설정 창 (가짜 - 부른 수·그때 상태만)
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
        case "SetCursor":
            MSeq.Push("SetCursor")
            return 0
    }
    return 0
}
FakeWinGetClientPos(&x := 0, &y := 0, &w := 0, &h := 0, win*) {   ; 0.3.0 너비 끌기: HUD 안쪽 = 바깥에서 테두리 1px씩 뺌
    x := MWin[1] + 1, y := MWin[2] + 1, w := MWin[3] - 2, h := MWin[4] - 2
}
global SaveHudPosN := 0
SaveHudPosition() {   ; 0.3.0 HudEdgeDone 시험: 자리 저장 수
    global SaveHudPosN
    SaveHudPosN += 1
}
FakeGetKeyState(k, mode := "") => MDown
FakeWinGetPos(&x := 0, &y := 0, &w := 0, &h := 0, win*) {
    x := MWin[1], y := MWin[2], w := MWin[3], h := MWin[4]
}
FakeWinMove(x := "", y := "", w := "", h := "", win*) {
    global MSeq
    MSeq.Push("Move:" x "," y ((w != "") ? "," w "," h : ""))   ; (0.3.0 edge-2: 크기도 함께 옮기면 너비·높이까지)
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
; 가짜 글 너비 (글자마다 10px, 창 없이 - 0.3.0부터 HudFlow 시험은 FakeW10을 넘김): 실제는 값 칸 글꼴로 DrawText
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
global Pasted := [], PastedItems := [], PastedMore := [], Absorbed := [], CurrentBirthDate := "", RecallLine := "[재통화] {오늘} 고객요청"   ; (셋째 점검 sf-6: PastedMore = 다시 여는 키#로그 한 줄 · RecallLine = 실제 PasteHistoryTemplateKey가 봄)
PasteToWorkWindow(text, kind, item := "", again := "", note := "") {   ; (셋째 점검 sf-2: again·note - 재통화)
    global Pasted, PastedItems, PastedMore
    Pasted.Push(kind ":" text), PastedItems.Push(item), PastedMore.Push(again "#" note)
}
WaitSelectKeysUpAbsorb(name) {
    global Absorbed
    Absorbed.Push(name)
}
StopRecommendWatcher() => 0
; (셋째 점검 sf-6: PasteHistoryTemplateKey·RecallPasteText는 실제 블록 - make_t4)
ExecuteStep4_SendMessage(*) => 0   ; 0.6.0 점검 v60-l7: ShowSendOptionMenu 줄 동작 (부르지 않음)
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
; 0.6.0 사용자 요청 (2026-11-07): 뺀 옵션 '기본검색어'가 HK_config.ini에 남아 있으면 '알 수 없는 옵션' 경고만 (값은 쓰지 않음 - 조용히 넘기는 목록은 두지 않음)
r := ParseOptions("기본검색어 = 냉장고")
Check("뺀 옵션 기본검색어 -> 알 수 없는 옵션 경고 1건·값 없음", r.warnings.Length "|" (InStr(r.warnings[1], "알 수 없는 옵션 '기본검색어'") ? 1 : 0) "|" r.data.Count, "1|1|0")
r := ParseOptions("로그 = 아마")
Check("로그 잘못된 값 -> 기본 켜기 (0.6.0)", r.data["로그"], 1)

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

; ---------- 2-1) 0.15.0 구간 표 (StageSpecs·StageOnIn·StageOn - 설정 창 '구간' 탭) ----------
Out("2-1) 0.15.0 구간 표")
stKeys := Map(), stBad := ""
for i, sp in StageSpecs() {
    stKeys[sp.key] := true
    if (sp.par != "") {   ; 앞 구간은 같은 작업의 더 위 줄 (설정 창 들여쓰기·실행 판정이 같은 표)
        pi := 0
        for j, q in StageSpecs()
            if (q.id == sp.par)
                pi := j
        if (!pi || pi >= i || StageSpecs()[pi].act != sp.act)
            stBad .= sp.id " "
    }
}
stOk := 0
for s in OptionSpecs()
    if (stKeys.Has(s.key) && s.kind == "onoff" && s.def)
        stOk++
Check("표 18줄 · 키 겹침 없음 · 앞 구간은 같은 작업의 더 위 줄 · OptionSpecs에 18개 모두 켜기·끄기 기본 켬 (CSMS조회 포함, 한 번씩)", StageSpecs().Length "|" stKeys.Count "|[" Trim(stBad) "]|" stOk, "18|18|[]|18")
Check("설정이 비면 모두 켬 (지금 동작 그대로)", StageOnIn(Map(), "F1청약") StageOnIn(Map(), "F2접기") StageOnIn(Map(), "F3보내기"), "111")
r := ParseOptions("CSMS조회 = 끄기`n구간_F2_제품 = 끄기")
Check("0.14.0까지의 키 'CSMS조회 = 끄기' 그대로 -> CSMS·그 아래(실사용자·청약·고객 줄) 함께 꺼짐 · 고객정보 읽기·콜대기는 켬 · 경고 0"
    , StageOnIn(r.data, "F1CSMS") StageOnIn(r.data, "F1실사용자") StageOnIn(r.data, "F1청약") StageOnIn(r.data, "F1고객줄") StageOnIn(r.data, "F1읽기") StageOnIn(r.data, "F1콜대기") "|" r.warnings.Length, "000011|0")
Check("F2 제품 끄기 -> 증상·[저장]·접기·AI 함께 꺼짐 · 읽기·구독여부·계약번호는 켬", StageOnIn(r.data, "F2증상") StageOnIn(r.data, "F2저장") StageOnIn(r.data, "F2접기") StageOnIn(r.data, "F2AI") StageOnIn(r.data, "F2읽기") StageOnIn(r.data, "F2구독여부") StageOnIn(r.data, "F2계약번호"), "0000111")
r := ParseOptions("구간_F3_발송입력 = 끄기`n구간_f1_고객정보 = off")
Check("F3 발송업무 입력 끄기 -> 보내기 함께 꺼짐 (처리결과는 켬) / 영문 소문자 키 f1 -> 고객정보 읽기 끔 -> CSMS도", StageOnIn(r.data, "F3보내기") StageOnIn(r.data, "F3처리결과") StageOnIn(r.data, "F1CSMS"), "010")
stThrown := 0
try StageOnIn(Map(), "없는구간")
catch ValueError
    stThrown := 1
Check("표에 없는 id -> 오류 (흐름 코드의 글자 틀림을 시험에서 잡음)", stThrown, 1)
srcT := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8"), pos := 1, stBadId := "", stN := 0
while (pos := RegExMatch(srcT, 'Stage(?:On|Skip|End)\("([^"]+)"', &mId, pos)) {
    stN++
    try StageSpec(mId[1])
    catch
        stBadId .= mId[1] " "
    pos += mId.Len
}
Check("원본 흐름 코드의 StageOn·StageSkip·StageEnd(…) id가 모두 표에 있음 (" stN "곳)", (stN >= 30 ? "30곳 이상" : stN "곳") "|[" Trim(stBadId) "]", "30곳 이상|[]")
LogLines := []
ApplyOptions(Map("구간_F2_저장", false, "구간_F3_보내기", false))
Check("적용: 요약 끝 ' · 구간 끔 2개' · StageOn = 지금 적용 값 (OptCurrent - [저장] 꺼짐 -> 접기도) · CSMS 조회는 그대로 켬"
    , (LogLines.Length && InStr(LogLines[LogLines.Length], " · 구간 끔 2개") ? 1 : 0) "|" StageOn("F2저장") StageOn("F2접기") StageOn("F2증상") StageOn("F3보내기") "|" CsmsLookupOn, "1|0010|1")
ApplyOptions(Map())   ; 되돌림
Check("  모두 켜면 요약에 '구간' 낱말 없음 (0.14.0과 같은 글)", (LogLines.Length && !InStr(LogLines[LogLines.Length], "구간")) ? 1 : 0, 1)

; ---------- 3) ConfigFile + 설정 원본 (0.6.0: 스크립트 기본값 + HK_config.ini 고친 값 - SettingsSrc / 설정 세대 SettingsGen) ----------
Out("3) ConfigFile·SettingsSrc (0.6.0)")
try FileDelete(HudIniFile)
Configs := {
    Option:  ConfigFile(SettingsSrc, "옵션",     ParseOptions,     ApplyOptions),
    Product: ConfigFile(SettingsSrc, "제품매핑", ProductRowsParse, ApplyProductMap),
    History: ConfigFile(SettingsSrc, "이력셋",   HistoryRowsParse, ApplyHistoryTemplates),
    Symptom: ConfigFile(SettingsSrc, "증상목록", SymptomRowsParse, ApplySymptomList),
    Send:    ConfigFile(SettingsSrc, "발송문구", SendTextParse,    ApplySendMessage)
}
LogLines := [], Warned := []
Check("파일 없음 -> 기본값: 옵션 Load 다시 읽음·고친 키 0개", Configs.Option.Load() "|" OptCurrent.Count, "1|0")
Configs.Product.Load(), Configs.Symptom.Load(), Configs.History.Load(), Configs.Send.Load()
Check("  기본 제품매핑 31줄 (노트북 포함)·증상 5·이력셋 4·경고 0 (0.6.0: 유지 관리 뺌)", ProductMap.Count "|" (ProductMap.Has("노트북") ? ProductMap["노트북"].mid : "") "|" SymptomList.Length "|" HistoryTemplates.Count "|" Warned.Length, "31|노트북|5|4|0")
Check("  기본 제품매핑 값 (스탠바이미 TV 1·7 / 얼음정수기냉장고 냉장고 2·3)", ProductMap["스탠바이미"].mid ProductMap["스탠바이미"].midIndex ProductMap["스탠바이미"].subIndex "|" ProductMap["얼음정수기냉장고"].mid ProductMap["얼음정수기냉장고"].midIndex ProductMap["얼음정수기냉장고"].subIndex, "TV17|냉장고23")
Check("  기본 이력셋 F2·F4 제목 / F2 내용 3줄", HistoryTemplates["F2"].title "|" HistoryTemplates["F4"].title "|" StrSplit(HistoryTemplates["F2"].body, "`n").Length, "[효성] 납부정보 변경|★[구독 미완료 양식] (해지)|3")
Check("  기본 발송문구: 제목 / 본문 첫 줄 {상담사} / 끝 줄 따옴표", SendTitleText "|" StrSplit(SendContentText, "`n")[1] "|" SubStr(SendContentText, -13), "[LG전자] 고객님, 안녕하세요.|LG전자 고객센터 {상담사}입니다.|(ARS `"구독`" 선택)")
Check("  두 번째 Load -> 세대 그대로면 다시 읽지 않음", Configs.Product.Load() Configs.Option.Load(), "00")
; 고친 값 (설정 창이 쓰는 모양): [Product] N·줄 / [Option] 키 / 세대 +1 뒤 다시 읽음
IniWrite("N=2`n1=" IniFieldsPack(["정수기", "정수기", "1", "1"]) "`n2=" IniFieldsPack(["가|나", "검색", "x", "3"]), HudIniFile, "Product")
IniWrite("대기배율=2`n처리결과=기타_완료`n상담사=" IniTextEncode(" 김 드린 "), HudIniFile, "Option")
Check("  세대 그대로 -> 파일을 바꿔도 다시 읽지 않음", Configs.Product.Load(), 0)
SettingsGen += 1
Check("  세대 +1 -> 다시 읽음: 제품 2줄 ('|' 든 이름·위치 x -> 1)", Configs.Product.Load() "|" ProductMap.Count "|" ProductMap["가|나"].midIndex ProductMap["가|나"].subIndex, "1|2|13")
Configs.Option.Load()
Check("  옵션: 대기배율 2.0·처리결과·상담사(앞뒤 빈칸은 ParseOptions가 지움)", WaitScale "|" F3ResultTarget "|[" AgentName "]", "2.0|기타_완료|[김 드린]")
; 잘못된 저장 값: N이 숫자가 아님 -> 기본값 / 증상 N=0 -> 기본 목록 + 경고 / [Option] 범위 밖 -> 경고 (같은 세대면 다시 안 알림)
IniWrite("abc", HudIniFile, "Product", "N")
IniWrite("N=0", HudIniFile, "Symptom")
IniWrite("재확인초=99", HudIniFile, "Option")
SettingsGen += 1, Warned := []
Configs.Product.Load(), Configs.Symptom.Load(), Configs.Option.Load()
Check("  N=abc -> 기본 31줄 / 증상 N=0 -> 기본 목록 + 경고 / 옵션 범위 밖 -> 기본 10 + 경고", ProductMap.Count "|" SymptomList.Length "|" StaleRecheckSec "|" Warned.Length, "31|5|10|2")
Check("  경고 이름 '설정 [증상목록]' (CFG 줄)", (InStr(JoinSplit(LogLines), "CFG  설정 [증상목록]: 증상 목록이 비어 있어 기본 목록을 씁니다") > 0) ? 1 : 0, 1)
Configs.Option.Load()
Check("  같은 세대 다시 Load -> 경고 다시 안 알림", Warned.Length, 2)
; 이력셋 13개 -> 12개까지 + 경고 / 제목 빈칸 -> '항목 F2' / 내용 빈칸 -> 제목
h := "N=13"
Loop 13
    h .= "`n" A_Index "=" IniFieldsPack([(A_Index == 2) ? "" : "제목" A_Index, (A_Index == 3) ? "" : "줄1`n줄2 {계약번호}"])
IniWrite(h, HudIniFile, "History")
SettingsGen += 1, Warned := []
Configs.History.Load()
Check("  이력셋 13개 -> F1~F12만·경고 1 / 제목 빈칸 -> '항목 F2' / 내용 빈칸 -> 제목", HistoryTemplates.Count "|" Warned.Length "|" HistoryTemplates["F2"].title "|" HistoryTemplates["F3"].body, "12|1|항목 F2|제목3")
CurrentContractNo := "87654321", CurrentProductGroup := "정수기"
Check("GetTemplate F1 (치환·줄바꿈)", StrReplace(GetTemplate("F1"), "`n", "/"), "줄1/줄2 87654321")
Check("GetTemplate 없는 키 -> 빈 값", GetTemplate("F13"), "")
; 발송문구 고친 값 (Title·Body - 여러 줄·따옴표·앞 빈칸)
IniWrite("Title=" IniTextEncode("제목 {상담사}") "`nBody=" IniTextEncode("  첫 줄`n`"인용`"`n끝"), HudIniFile, "Send")
SettingsGen += 1
Configs.Send.Load()
Check("발송문구 고친 값 그대로 (앞 빈칸·따옴표·줄바꿈)", SendTitleText "|" StrReplace(SendContentText, "`n", "/"), "제목 {상담사}|  첫 줄/`"인용`"/끝")
IniDelete(HudIniFile, "Send")
IniWrite("Title=", HudIniFile, "Send")
SettingsGen += 1, Warned := []
Configs.Send.Load()
Check("  Title만 빈 값 -> 기본 제목·기본 내용 + 경고 2건 (한 번에 알림 1번 - 0.6.0: 확인창 없이 로그만)", SendTitleText "|" InStr(SendContentText, "{상담사}") "|" JoinSplit(Warned), "[LG전자] 고객님, 안녕하세요.|11|설정 [발송문구]:2")
try FileDelete(HudIniFile)
SettingsGen += 1
for cfg in [Configs.Option, Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
    cfg.Load()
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
; 0.19.0 (사용자 2026-11-16): F3 납부방법 줄 제품군 여럿(Shift+F2)도 저장·되살림 / 예전 상태 파일(항목 없음)은 빈 값
CurrentProductGroups := "정수기, 비데"
SaveSessionState()
CurrentProductGroups := "?"
LoadSessionState()
Check("0.19.0 F3 제품군 여럿 저장·되살림 (ProductGroups)", IniRead(HudIniFile, "Session", "ProductGroups", "(없음)") "|" CurrentProductGroups, "정수기, 비데|정수기, 비데")
IniDelete(HudIniFile, "Session", "ProductGroups")
LoadSessionState()
Check("  예전 상태 파일(항목 없음) -> 빈 값", CurrentProductGroups, "")
; 0.9.0 (사용자 2026-11-10): CSMS 창 번호도 상태 파일에 (CsmsChromeHwnd) - 없는 창·예전 파일(항목 없음)은 0
try FileDelete(HudIniFile)
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 999999
SaveSessionState()
Check("0.9.0 CSMS 창 번호 저장 (CsmsChromeHwnd)", IniRead(HudIniFile, "Session", "CsmsChromeHwnd", "(없음)"), "999999")
LoadSessionState()
Check("  되살림: 없는 창 번호 -> 0 (SavedBrowserHwnd - 상담·소프트폰과 같은 확인)", CsmsChromeHwnd, 0)
IniDelete(HudIniFile, "Session", "CsmsChromeHwnd")
CsmsChromeHwnd := 5
LoadSessionState()
Check("  예전 상태 파일(항목 없음) -> 0", CsmsChromeHwnd, 0)
; 0.9.0 자동 등록 뒤 상태 저장 (WinAutoRegister - 역할 넣기·저장·로그 한 줄·툴팁 / 창 제목은 남기지 않음)
try FileDelete(HudIniFile)
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0, LogLines := [], TipLines := [], RegShowN := 0
WinAutoRegister(4242, "main", 1)
Check("자동 등록(상담) -> 전역·상태 파일·로그 'REG  상담 창 자동 등록 (후보 1개)'·툴팁·설정 창 글 갱신 부름"
    , TargetChromeHwnd "|" IniRead(HudIniFile, "Session", "TargetChromeHwnd", "?") "|" (LogLines.Length ? LogLines[LogLines.Length] : "") "|" (TipLines.Length ? TipLines[TipLines.Length] : "") "|" RegShowN
    , "4242|4242|REG  상담 창 자동 등록 (후보 1개)|✅ 상담 창 자동 등록|1")
TipLines := [], IsMacroRunning := true
WinAutoRegister(5151, "csms", 1)
IsMacroRunning := false
Check("  CSMS 자동 등록(작업 중) -> 저장·로그만 (툴팁 없음 - 0.13.3 모아 두던 꼬리를 뺌)", CsmsChromeHwnd "|" IniRead(HudIniFile, "Session", "CsmsChromeHwnd", "?") "|" LogLines[LogLines.Length] "|" TipLines.Length, "5151|5151|REG  CSMS 창 자동 등록 (후보 1개)|0")
TipLines := [], IsConfirming := true
WinAutoRegister(5252, "main", 1)
IsConfirming := false
Check("  확인창·안내창 중(IsConfirming) 자동 등록 -> 툴팁 없음 (재점검 docs-5)", TargetChromeHwnd "|" TipLines.Length, "5252|0")
TipLines := [], TargetChromeHwnd := 4242   ; (아래 '한 창은 한 역할' 시험을 위해 상담 4242로 되돌림)
WinAutoRegister(6161, "soft", 1, true)
Check("  소프트폰 자동 등록 quiet -> 툴팁 없음 / 로그 이름 '소프트폰 창'", SoftphoneChromeHwnd "|" IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "?") "|" LogLines[LogLines.Length] "|" TipLines.Length, "6161|6161|REG  소프트폰 창 자동 등록 (후보 1개)|0")
WinAutoRegister(4242, "csms", 1)
Check("  한 창은 한 역할: 상담 창 4242를 CSMS로 -> 상담 비움·CSMS 4242 (저장도)", TargetChromeHwnd "|" CsmsChromeHwnd "|" IniRead(HudIniFile, "Session", "TargetChromeHwnd", "?") "|" IniRead(HudIniFile, "Session", "CsmsChromeHwnd", "?"), "0|4242|0|4242")
WinRoleSet(6161, "main")
Check("  WinRoleSet: 소프트폰 6161을 상담으로 -> 소프트폰 비움", TargetChromeHwnd "|" SoftphoneChromeHwnd "|" CsmsChromeHwnd, "6161|0|4242")
Check("  WinRoleName 세 역할 (softphone도 소프트폰 창)", WinRoleName("main") "|" WinRoleName("soft") "|" WinRoleName("softphone") "|" WinRoleName("csms"), "상담 창|소프트폰 창|소프트폰 창|CSMS 창")
f4s := FileRead(HudIniFile)
Check("  상태 파일에 창 제목 글이 없음 (번호만)", (InStr(f4s, "Salesforce") || InStr(f4s, "CSMS -")) ? 1 : 0, 0)
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0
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
Check("0.22.0 2부에 고른 번호 넘김", Part2Num, 1)
; 0.22.0 증상 팝업 먼저: (중)·(소) 대신 '지금 저장된 증상: …' 한 줄 + 간격 (15자 자르기·& 바꿈) / 값이 비면 행 없음
rows := SymptomMenuInfoRows({ sympFirst: true, sympVal: "R&D 누수 아주아주아주 긴 증상 이름", midName: "", subName: "" })
Check("0.22.0 증상 먼저 -> 행 2개(안내·간격)", rows.Length, 2)
Check("0.22.0 증상 먼저 안내 줄", rows[1].text, "지금 저장된 증상: R&&D 누수 아주아주아주…")
Check("0.22.0 증상 먼저 값 없음 -> 행 없음", SymptomMenuInfoRows({ sympFirst: true, sympVal: " ", midName: "M" }).Length, 0)
SymptomMenuCancel()
Check("취소 -> 클립보드 되돌림", Step3Restored, 1)
Check("취소 -> 1부 결과 지움", Step3Context.HasOwnProp("chromeHwnd"), 0)
Check("취소 안내 (F2ProgText 없음)", InStr(TipLines[TipLines.Length], "증상·[저장]은 직접") > 0, 1)
Check("7.4.0 취소 안내 한 줄", TipLines[TipLines.Length], "❌ [F2] 증상 선택 취소 - 증상·[저장]은 직접")
; 0.22.0 증상 팝업 먼저에서 Esc -> 지금과 같은 취소 (클립보드 되돌림·1부 결과(저장된 증상 값 포함) 지움·같은 안내)
Step3Context := { chromeHwnd: 1, sympFirst: true, sympVal: "누수", recSave: true }
SymptomMenuCancel()
Check("0.22.0 증상 먼저 Esc -> 1부 결과 지움", Step3Context.HasOwnProp("sympFirst") || Step3Context.HasOwnProp("sympVal"), 0)
Check("0.22.0 증상 먼저 Esc -> 클립보드 되돌림", Step3Restored, 2)
Check("0.22.0 증상 먼저 Esc -> 같은 안내", TipLines[TipLines.Length], "❌ [F2] 증상 선택 취소 - 증상·[저장]은 직접")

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
Check("  7.6.0 againKey = 변수면 '물결 키 메뉴로', 이력셋이면 'F4로' (셋째 점검 sf-2: 부른 쪽이 again을 주면 그 글 - 재통화 'Shift+F4로')", InStr(srcPaste, "againKey := (again != `"`") ? again : (what == `"변수`") ? `"물결 키 메뉴로`" : `"F4로`"") ? 1 : 0, 1)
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
hdr4 := IsObject(PopupManager.shown) ? PopupManager.shown.header : ""
PopupManager.shown := 0
ShowHistoryMenu(true)
Check("0.10.0 Shift+F4 재통화: 머리 '(재통화)' · 같은 이력셋 줄·키 / F4 머리는 그대로", hdr4 " # " (IsObject(PopupManager.shown) ? PopupManager.shown.header " # " PopupKeys(PopupManager.shown) : ""), "=== 📋 이력셋 템플릿 선택 === # === 📋 이력셋 (재통화) === # F1 F2 F3 F4")
; 셋째 점검 sf-6 ①②: 고른 줄 동작 -> 실제 PasteHistoryTemplateKey -> 붙일 글 (재통화 = 문구 + 줄바꿈 + 본문(태그 바꾼 뒤) / F4 = 본문만 / 빈 본문 = 안 붙임) · sf-2 다시 여는 키·로그 한 줄
HistoryTemplates := Map("F1", { title: "하나", body: "본문 {계약번호}" }, "F2", { title: "빈 본문", body: "" })
RecallLine := "[재통화] {오늘} 고객요청", Pasted := [], PastedMore := []
PopupManager.shown := 0, ShowHistoryMenu(true)
rc := PopupManager.shown
rc.rows[1].action(), rc.rows[2].action()
td := FormatTime(, "MM/dd")
Check("sf-6 재통화 팝업 줄 동작 -> '문구⏎본문' (본문 태그 바꿈·{오늘} = 오늘) · 빈 본문 줄은 안 붙임 · 할 일 키 'Shift+F4로' · 로그 글자 수만 · 팝업 recall 표시"
    , (rc.recall ? 1 : 0) "|" Pasted.Length "|" (Pasted.Length ? StrReplace(Pasted[1], "`n", "⏎") : "") "|" (PastedMore.Length ? PastedMore[1] : "")
    , "1|1|이력셋:[재통화] " td " 고객요청⏎본문 23456789|Shift+F4로#HIST 재통화 Shift+F4 - 문구 16자 + 이력셋 11자")
Pasted := [], PastedMore := []
PopupManager.shown := 0, ShowHistoryMenu()
PopupManager.shown.rows[1].action()
Check("  F4 이력셋 팝업 줄 동작 -> 본문만 · 다시 여는 키·로그는 F4 그대로 (빈 값) · recall 거짓", (PopupManager.shown.recall ? 1 : 0) "|" (Pasted.Length ? Pasted[1] : "") "|" (PastedMore.Length ? PastedMore[1] : ""), "0|이력셋:본문 23456789|#")
RecallLine := "", Pasted := [], PastedMore := []
PasteHistoryTemplateKey("F1", true)
Check("  재통화 문구를 비움 -> 본문만 (로그 '문구 0자' - Shift+F4로 붙인 것은 남음)", (Pasted.Length ? Pasted[1] : "") "|" (PastedMore.Length ? PastedMore[1] : ""), "이력셋:본문 23456789|Shift+F4로#HIST 재통화 Shift+F4 - 문구 0자 + 이력셋 11자")
RecallLine := "[재통화] {오늘} {고객명} {엔터}", Pasted := []
PasteHistoryTemplateKey("F1", true)
Check("  문구에서는 {오늘}만 바뀜 (본문 태그·{엔터}는 글자 그대로 - 설정 창 안내 sf-3과 같음)", (Pasted.Length ? StrReplace(Pasted[1], "`n", "⏎") : ""), "이력셋:[재통화] " td " {고객명} {엔터}⏎본문 23456789")
RecallLine := "[재통화] {오늘} 고객요청", HistoryTemplates := Map("F1", { title: "효성 {계약번호}", body: "b" }, "F2", { title: "둘", body: "b" }, "F3", { title: "셋", body: "b" }, "F4", { title: "넷", body: "b" })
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
Check("빈 값도 unmapped (0.6.0 사용자 요청: 기본 검색어를 뺌 - 빈 검색어로 검색하지 않게 D4 안전망)", GetProductInfo("").unmapped "|" GetProductInfo("").mid, "1|")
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
; 0.10.0 (사용자 2026-11-10): 계약종료일(CurrentContractEnd)도 세션에 저장·복원 (CsmsEnd) / 예전 상태 파일(항목 없음)은 메모리 값 그대로
CurrentContractEnd := "2027-03-31"
SaveSessionState()
Check("0.10.0 세션 저장에 CsmsEnd (보이는 날짜 그대로)", IniRead(HudIniFile, "Session", "CsmsEnd", "?"), "2027-03-31")
CurrentContractEnd := ""
LoadSessionState()
Check("  세션 복원 -> 계약종료일 되살림", CurrentContractEnd, "2027-03-31")
IniDelete(HudIniFile, "Session", "CsmsEnd")
CurrentContractEnd := ""
LoadSessionState()
Check("  예전 상태 파일(CsmsEnd 없음) -> 빈 값 그대로", CurrentContractEnd, "")
CurrentBirthDate := "123-45-67890"
; 7.6.0: '생년월일' 줄은 F4 팝업에서 물결 키 메뉴 [F4]로 옮김 (VarPick birth 그대로) / 0.0.1: [F4] 계약자 전화번호가 들어가 [F5]로
PrevHwnd := 0, PopupManager.shown := 0
ShowTildeMenu()
birthRow := 0
if IsObject(PopupManager.shown)
    for rw in PopupManager.shown.rows
        if (rw.HasOwnProp("text") && (InStr(rw.text, "생년월일 :") || InStr(rw.text, "사업자번호 :")))
            birthRow := rw
Check("물결 메뉴 '생년월일' 줄 (값) 키 F5 (0.0.1 - 예전 F4) / 0.4.0 10자리면 이름표 '사업자번호' (붙이는 값은 그대로)", IsObject(birthRow) ? birthRow.text "|" birthRow.key : "", "[F5]  사업자번호 : 123-45-67890|F5")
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
CurrentBirthDate := "19900101", CurrentContractEnd := "2027-03-31"
VarPick("reset")
Check("변수삭제 -> 생년월일 지움 + 저장 파일도 빈 값", CurrentBirthDate "|" IniRead(HudIniFile, "Session", "BirthDate", "?"), "|")
Check("  0.10.0 변수삭제 -> 계약종료일도 지움 + 저장 파일 CsmsEnd 빈 값", CurrentContractEnd "|" IniRead(HudIniFile, "Session", "CsmsEnd", "?"), "|")
try FileDelete(HudIniFile)

; ---------- 10) 7.6.0 HUD 3줄·물결 키 메뉴·변수삭제 (사용자 2026-10-27) / 0.0.1 CSMS 줄·빨간 글자 조각·계약자 전화번호 (사용자 2026-11-02) ----------
Out("10) HUD 3줄·물결 키 메뉴 (7.6.0 / 0.0.1)")
SetAll() {
    global
    CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentArsType := "렌탈해지"
    CurrentCsmsName := "홍길동", CurrentCsmsKind := "실사용자", CurrentContractNo := "23456789", CurrentProductGroup := "정수기"
    CurrentCsmsAddr := "서울 강남구 테헤란로 1 A동 101호", CurrentBirthDate := "19900101", CurrentArsVerified := false
    CurrentCsmsPhone := "01098765432", CurrentContractEnd := "2027-03-31"   ; 0.10.0 계약종료일 (HUD CSMS 줄 맨 끝 - 0.9.0까지 생년월일 자리)
}
SetAllHud() {   ; 0.4.0 HUD 줄 시험: SetAll + 생년월일 비움 (0.10.0: + 계약종료일 비움 - CSMS 줄 맨 끝 계약종료일 칸 시험은 따로)
    global CurrentBirthDate, CurrentContractEnd
    SetAll()
    CurrentBirthDate := "", CurrentContractEnd := ""
}
HudText() {
    s := ""
    for r in HudRows()
        s .= r.label "  " r.text "`n"
    return s
}
; 색 조각 글: 줄의 칸(cells)을 ' | '와 함께 조각으로 늘어놓고 같은 색 이웃을 합쳐 '[글]{색}' 이어 붙임 (색 없는 조각은 [글]만) / 색 있는 칸이 없으면 '(없음)'
;  - 0.6.0 전반 점검 B5: 실행 파일의 줄 색 조각 parts(HudPartsRow)를 빼서 칸 색(그리는 값)으로 같은 모양을 만듦 (아래 기대 글은 예전 parts 시험과 같음)
PartsList(r) {
    pcs := []
    for c in (r.HasOwnProp("cells") ? r.cells : []) {
        for p in ((A_Index > 1) ? [{ t: " | ", color: "" }] : [])
            pcs.Push(p)
        pcs.Push({ t: c.t, color: c.HasOwnProp("color") ? c.color : "" })
    }
    out := [], colored := false
    for p in pcs {
        if (p.color != "")
            colored := true
        if (out.Length && out[out.Length].color == p.color)
            out[out.Length].t .= p.t
        else
            out.Push({ t: p.t, color: p.color })
    }
    return colored ? out : 0
}
PartsText(r) {
    if !(pl := PartsList(r))
        return "(없음)"
    s := ""
    for p in pl
        s .= "[" p.t "]" ((p.color != "") ? "{" p.color "}" : "")
    return s
}
PartsJoin(r) {
    s := ""
    for p in PartsList(r)
        s .= p.t
    return s
}
SetAllHud()
Check("HUD 3줄 (값 있음 - H6 전화번호 하이픈 / 0.0.1 CSMS 줄 '이름 | 휴대폰번호 | 실사용자', 계약번호·제품군 없음)", HudText(), "인입  홍길동 | 010-1234-5678 | 렌탈해지`nCSMS  홍길동 | 010-9876-5432 | 실사용자`n주소  서울 강남구 테헤란로 1 A동 101호`n")
Check("  줄은 3개 (라벨 인입·CSMS·주소)", (r := HudRows()).Length "|" r[1].label "|" r[2].label "|" r[3].label, "3|인입|CSMS|주소")
Check("  0.0.1 계약번호·제품군이 있어도 HUD 글에 안 나옴 (값은 그대로)", (InStr(HudText(), "23456789") || InStr(HudText(), "정수기")) "|" CurrentContractNo "|" CurrentProductGroup, "0|23456789|정수기")
CurrentCsmsKind := "계약자"
Check("  0.10.0 계약자 + 번호가 인입번호와 다름 -> '이름 | 번호 | 계약자' · 번호 노랑 (사용자 2026-11-10)", HudRows()[2].text "|" PartsText(HudRows()[2]), "홍길동 | 010-9876-5432 | 계약자|[홍길동]{69F0AE}[ | ][010-9876-5432]{FFD740}[ | 계약자]")
CurrentCsmsPhone := "010-1234-5678"
Check("  계약자 + 번호가 인입번호와 같음 (하이픈 섞여도 숫자로 비교) -> '이름 | 계약자' (번호 칸 없음 - 0.9.0과 같음)", HudRows()[2].text, "홍길동 | 계약자")
CurrentCsmsPhone := ""
Check("  계약자 + 번호 못 읽음 -> '이름 | 계약자' (번호 칸 없음)", HudRows()[2].text, "홍길동 | 계약자")
CurrentCsmsPhone := "01098765432", CurrentPhoneNumber := ""
Check("  계약자 + 인입번호 빈 값 -> 번호 칸 보임 · 번호 색 없음 (비교할 번호 없음)", HudRows()[2].text "|" PartsText(HudRows()[2]), "홍길동 | 010-9876-5432 | 계약자|[홍길동]{69F0AE}[ | 010-9876-5432 | 계약자]")
CurrentPhoneNumber := "01012345678"
CurrentCsmsKind := "실사용자", CurrentCsmsPhone := ""
Check("  실사용자 + 번호 못 읽음 -> '이름 | - | 실사용자' (개발 결정)", HudRows()[2].text, "홍길동 | - | 실사용자")
CurrentCsmsPhone := "0111234567"
Check("  실사용자 번호 10자리 -> 하이픈 3-3-4 (HudPhone)", HudRows()[2].text, "홍길동 | 011-123-4567 | 실사용자")
CurrentArsType := "", CurrentCsmsKind := " "
Check("  빈 값·빈칸 값 -> '-' / 종류 모름 + 번호 다름 -> '이름 | 번호 | -' (0.10.0 - 번호가 다르면 보임)", HudRows()[1].text "/" HudRows()[2].text, "홍길동 | 010-1234-5678 | -/홍길동 | 011-123-4567 | -")
CurrentCsmsPhone := "01012345678"
Check("  종류 모름 + 번호 같음 -> '이름 | -' (두 칸 - 예전처럼)", HudRows()[2].text, "홍길동 | -")
CurrentCsmsPhone := "0111234567"
CurrentCsmsAddr := "서울`r`n  강남구`t테헤란로"
Check("  값 안 줄바꿈·탭·빈칸 여럿 -> 빈칸 하나 (줄은 HUD가 너비로 바꿈)", HudRows()[3].text, "서울 강남구 테헤란로")
Check("OneLineText", OneLineText("  a`r`n b`t c  "), "a b c")

; HUD 개선 (사용자 선택 2026-10-27 - 보이는 것만)
; H6 전화번호 하이픈 (HUD에서만 - 01x 11자리 3-4-4 / 10자리 3-3-4 / 02는 2-(3|4)-4 / 그 밖·숫자 아님 그대로)
ph := ""
for p in ["01012345678", "0111234567", "021234567", "0212345678", "0311234567", "15887777", "010-1234-5678", "0101234567890", "02123", " 01012345678 ", "", "abc"]
    ph .= "[" HudPhone(p) "]"
Check("H6 HudPhone 모양", ph, "[010-1234-5678][011-123-4567][02-123-4567][02-1234-5678][0311234567][15887777][010-1234-5678][0101234567890][02123][010-1234-5678][][abc]")
SetAllHud()
Check("  인입 줄에만 하이픈 / 전역·물결 메뉴 [F2] 미리보기·붙일 값은 숫자 그대로", HudRows()[1].text "|" CurrentPhoneNumber "|" TildeMenuRows()[2].text "|" SessionVarText("phone"), "홍길동 | 010-1234-5678 | 렌탈해지|01012345678|[F2]  전화번호 : 01012345678|01012345678")
; H7 본인확인 '(확인)' - HUD 이름 뒤만 (붙이는 이름은 이름만)
CurrentArsVerified := true
Check("H7 본인확인 -> 이름 뒤 '(확인)' / 물결 [F1] 미리보기·붙일 값은 이름만", HudRows()[1].text "|" TildeMenuRows()[1].text "|" SessionVarText("name"), "홍길동(확인) | 010-1234-5678 | 렌탈해지|[F1]  인입 이름 : 홍길동|홍길동")
CurrentCustomerName := ""
Check("  이름 빈 값 + 본인확인 -> '(확인)'만 (7.8.0 점검 gap3)", HudRows()[1].text, "(확인) | 010-1234-5678 | 렌탈해지")
CurrentArsVerified := false, CurrentCustomerName := "홍길동"
Check("  확인 아님 -> 이름만", HudRows()[1].text, "홍길동 | 010-1234-5678 | 렌탈해지")

; 0.4.0 생년월일·사업자번호 보이기 (사용자 2026-11-06 '구분해서 보기' / 'HUD에 사업자는 빼자') - 0.10.0부터 HUD 칸에는 없고 물결 메뉴 [F5] 이름표와 HUD CSMS 이름 사업자 하늘색 판정(HudRows - bv.name '사업자번호')이 씀
Check("HudBirthView: 8자리 -> 생년월일 꼴 / 10자리 -> 사업자번호 3-2-5 (사업자 글자 없음) / 하이픈 섞인 원문 / 빈 값·다른 자릿수·숫자 없음 -> 없음"
    , (b := HudBirthView("19850101")).t "=" b.copy "=" b.name " / " (b := HudBirthView("1234567890")).t "=" b.copy "=" b.name " / " HudBirthView("123-45-67890").t " / " (HudBirthView("") ? 1 : 0) (HudBirthView("8501011") ? 1 : 0) (HudBirthView("abc") ? 1 : 0)
    , "1985-01-01=19850101=생년월일 / 123-45-67890=1234567890=사업자번호 / 123-45-67890 / 000")
; 0.10.0 (사용자 2026-11-10 'HUD 생년월일이나 사업자번호 들어가는 자리에 … 계약종료일' · 'HUD에서만 빼기'): CSMS 줄 맨 끝 = 계약종료일 (CurrentContractEnd)
;  - 0.11.0 (사용자 2026-11-10 'HUD에 종료 글자는 빼자'): 0.10.0의 앞 글자 '종료 '를 뺌 - 보이는 글 = 날짜만 (복사 값·칸 이름·툴팁 그대로)
SetAllHud()
CurrentContractEnd := "2027-03-31"
r := HudRows()
Check("0.10.0 CSMS 줄 맨 끝 계약종료일 칸 '2027-03-31' (0.11.0: '종료 ' 없이 날짜만 · 기본색 - 색 조각 뒤 글) · 칸 '계약종료일' 보이는 날짜 그대로 복사", r[2].text "|" PartsText(r[2]) "|" CellsText(r[2])
    , "홍길동 | 010-9876-5432 | 실사용자 | 2027-03-31|[홍길동]{69F0AE}[ | ][010-9876-5432]{FFD740}[ | 실사용자 | 2027-03-31]|CSMS 이름=홍길동 / 계약자 전화번호=01098765432 / CSMS 구분=실사용자 / 계약종료일=2027-03-31")
CurrentBirthDate := "19850101"
Check("  생년월일이 있어도 HUD에는 안 보임 (HUD에서만 빼기 - 값·물결 메뉴 [F5] 붙일 값은 그대로)", HudRows()[2].text "|" SessionVarText("birth"), "홍길동 | 010-9876-5432 | 실사용자 | 2027-03-31|19850101")
CurrentBirthDate := "123-45-67890", CurrentCsmsKind := "계약자", CurrentCsmsName := "(주)가나다", CurrentCsmsPhone := "01012345678"   ; (0.10.0: 번호를 인입번호와 같게 - 계약자 번호 칸 없음)
r := HudRows()
cp := HudCopyPlan([{ label: "CSMS", cells: r[2].cells }], { r: 1, c: 3 }, false)
Check("  사업자번호 고객 + 계약자 -> 사업자번호 칸 없음 · 맨 끝 계약종료일 · 복사 '2027-03-31' · 툴팁 '📋 계약종료일 복사'", r[2].text "|" CellsText(r[2]) "|" cp.text "|" cp.tip
    , "(주)가나다 | 계약자 | 2027-03-31|CSMS 이름=(주)가나다 / CSMS 구분=계약자 / 계약종료일=2027-03-31|2027-03-31|📋 계약종료일 복사")
CurrentContractEnd := ""
Check("  계약종료일 빈 값 -> 칸 없음 (0.9.0까지 생년월일이 없을 때와 같음)", HudRows()[2].text, "(주)가나다 | 계약자")
CurrentContractEnd := "-"
e1 := HudRows()[2].text "|" HudRows()[2].cells.Length
CurrentContractEnd := " - -`n"
Check("  0.11.0 점검 hd-2: 값이 '-'·빈칸뿐 -> 빈 값과 같게 칸 없음 (회색 '-' 칸을 눌러 '-'가 복사되지 않게)", e1 " / " HudRows()[2].text, "(주)가나다 | 계약자|2 / (주)가나다 | 계약자")
CurrentContractEnd := " 2027-03-31`r`n"
Check("  값 앞뒤 빈칸·줄바꿈 -> 한 줄로 고른 값 (OneLineText)", HudRows()[2].text "|" CellsText(HudRows()[2]), "(주)가나다 | 계약자 | 2027-03-31|CSMS 이름=(주)가나다 / CSMS 구분=계약자 / 계약종료일=2027-03-31")
CurrentContractEnd := "2027-03-31", CurrentCsmsName := "홍길동", CurrentCsmsKind := "실사용자", CurrentCsmsPhone := "01098765432"
fb := HudFlow(HudRowUnits(HudRows()[2]), 300, FakeW10)
Check("  좁은 칸(300)에서 계약종료일 칸이 다음 줄 맨 앞으로 (칸 단위 줄바꿈 - 0.3.0)", fb.lines "|" fb.segs[fb.segs.Length].line ":" fb.segs[fb.segs.Length].x "[" fb.segs[fb.segs.Length].t "]", "2|2:0[2027-03-31]")
SetAllHud()
; 색 글자 조각 - 0.2.2 표 (사용자 2026-11-06 'CSMS 이름이 인입 이름과 같고 인입이 빨간색인 경우 CSMS도 빨간색으로' + '주황은 시인성 좋게' + '확인 안 됨 + 같음을 둘 다 초록으로')
;  확인+같음 빨강/빨강 · 확인+다름 빨강/노랑 FFD740 · 미확인+같음 초록 69F0AE/초록 · 미확인+다름 기본/노랑 · CSMS 이름 빔 인입(확인 빨강·아니면 기본)/CSMS 기본 · 인입 이름 빔 CSMS 노랑(0.13.5)
;  / 전화번호는 같으면 색 없음 (같아도 칠하지 않음) / 0.10.0 (사용자 2026-11-10 '다르면 노랑'): CSMS 번호가 인입번호와 다르면 번호 노랑 FFD740 (아래 SetAllHud는 두 번호가 다름)
SetAllHud()
r := HudRows()
Check("0.2.2 확인 안 됨 + 이름 같음 -> 인입·CSMS 이름 초록 / 주소 줄 색 없음 (0.10.0 번호 다름 -> 번호 노랑)", PartsText(r[1]) " / " PartsText(r[2]) "|" PartsText(r[3]), "[홍길동]{69F0AE}[ | 010-1234-5678 | 렌탈해지] / [홍길동]{69F0AE}[ | ][010-9876-5432]{FFD740}[ | 실사용자]|(없음)")
CurrentArsVerified := true
r := HudRows()
Check("0.2.2 확인 + 이름 같음 -> 인입 이름 빨강 · CSMS 이름도 같은 빨강", PartsText(r[1]) " / " PartsText(r[2]), "[홍길동(확인)]{FF6B6B}[ | 010-1234-5678 | 렌탈해지] / [홍길동]{FF6B6B}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")   ; (0.6.0 디자인 A: 빨강 FF5252 -> FF6B6B, 사용자 승인)
Check("  조각을 이어 붙이면 text와 같음 (두 줄)", (PartsJoin(r[1]) == r[1].text && PartsJoin(r[2]) == r[2].text) ? 1 : 0, 1)
CurrentCsmsName := " 홍 길동`r`n"
Check("  확인 + 빈칸·줄바꿈만 다름 -> 같은 이름 -> CSMS 빨강 (빈칸 모두 지워 비교 - 개발 결정)", PartsText(HudRows()[2]), "[홍 길동]{FF6B6B}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentCsmsName := ""
Check("  확인 + CSMS 이름 빈 값 -> 인입 빨강 · CSMS 이름 색 없음 (한쪽 이름 빔 - 0.6.0 디자인 A: 빈 값 '-'는 회색 7A8089)", PartsText(HudRows()[1]) " / " PartsText(HudRows()[2]), "[홍길동(확인)]{FF6B6B}[ | 010-1234-5678 | 렌탈해지] / [-]{7A8089}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentCsmsName := "김철수"
r := HudRows()
Check("0.2.2 확인 + 이름 다름 -> 인입 이름 빨강 · CSMS 이름 노랑 (실사용자)", PartsText(r[1]) " / " PartsText(r[2]), "[홍길동(확인)]{FF6B6B}[ | 010-1234-5678 | 렌탈해지] / [김철수]{FFD740}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentArsVerified := false, CurrentCsmsKind := "계약자"
Check("0.2.2 확인 안 됨 + 이름 다름 -> 인입 기본색 · CSMS 이름 노랑 (계약자도 - 0.10.0 번호 다름 -> 번호 칸 보임·노랑)", PartsText(HudRows()[1]) " / " PartsText(HudRows()[2]), "(없음) / [김철수]{FFD740}[ | ][010-9876-5432]{FFD740}[ | 계약자]")
CurrentCsmsKind := "실사용자", CurrentCsmsName := " 홍 길동`r`n"
Check("  확인 안 됨 + 빈칸·줄바꿈만 다름 -> 같은 이름 -> 둘 다 초록", PartsText(HudRows()[1]) " / " PartsText(HudRows()[2]), "[홍길동]{69F0AE}[ | 010-1234-5678 | 렌탈해지] / [홍 길동]{69F0AE}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentCsmsName := ""
Check("  확인 안 됨 + CSMS 이름 빈 값 -> 이름 색 없음 (한쪽 이름 빔 - CSMS 조회 전 / 빈 값 '-'는 회색)", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]) "|" HudRows()[2].text, "(없음)|[-]{7A8089}[ | ][010-9876-5432]{FFD740}[ | 실사용자]|- | 010-9876-5432 | 실사용자")
CurrentCsmsName := "김철수", CurrentCustomerName := ""
Check("  0.13.5 인입 이름 빈 값 + CSMS 이름 있음 -> CSMS 이름 노랑 (사용자 2026-11-12 '셀포스의 이름이 입력이 되지 않았을 때도 CSMS 이름은 노란색') · 인입 '-' 회색", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "[-]{7A8089}[ | 010-1234-5678 | 렌탈해지]|[김철수]{FFD740}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentArsVerified := true
Check("  인입 이름 빈 값 + 확인 -> '(확인)'만 빨강 / CSMS 이름 노랑 (0.13.5)", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "[(확인)]{FF6B6B}[ | 010-1234-5678 | 렌탈해지]|[김철수]{FFD740}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentArsVerified := false, CurrentBirthDate := "1234567890"
Check("  0.13.5 인입 이름 빈 값 + 사업자 계약 -> CSMS 이름 하늘색 (노랑보다 먼저 - 메인 결정 사업자 표시 유지)", PartsText(HudRows()[2]), "[김철수]{81D4FA}[ | ][010-9876-5432]{FFD740}[ | 실사용자]")
CurrentBirthDate := ""
SetAllHud()
CurrentCsmsPhone := "01012345678"
Check("번호 위아래가 같아도 번호는 칠하지 않음 (이름만 초록)", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "[홍길동]{69F0AE}[ | 010-1234-5678 | 렌탈해지]|[홍길동]{69F0AE}[ | 010-1234-5678 | 실사용자]")
; 0.10.0 사업자 계약 CSMS 이름 하늘색 81D4FA (사용자 2026-11-10) - CSMS 생년월일 칸이 10자리 사업자번호면 같음·다름 색보다 먼저 / 인입 이름 색은 그대로
CurrentBirthDate := "1234567890", CurrentCsmsName := "(주)가나다"
Check("0.10.0 사업자 계약 -> CSMS 이름 하늘색 (이름 다름 노랑 대신) · 인입 이름 색 그대로", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "(없음)|[(주)가나다]{81D4FA}[ | 010-1234-5678 | 실사용자]")
CurrentArsVerified := true
Check("  사업자 + 본인확인 -> 인입 빨강 그대로 · CSMS 하늘색", PartsText(HudRows()[1]) "|" PartsText(HudRows()[2]), "[홍길동(확인)]{FF6B6B}[ | 010-1234-5678 | 렌탈해지]|[(주)가나다]{81D4FA}[ | 010-1234-5678 | 실사용자]")
CurrentArsVerified := false, CurrentBirthDate := "123-45-67890"
Check("  하이픈 섞인 사업자번호도 사업자 (숫자 10자리 - HudBirthView)", PartsText(HudRows()[2]), "[(주)가나다]{81D4FA}[ | 010-1234-5678 | 실사용자]")
CurrentBirthDate := "19850101"
Check("  8자리 생년월일 -> 지금 색 (이름 다름 노랑)", PartsText(HudRows()[2]), "[(주)가나다]{FFD740}[ | 010-1234-5678 | 실사용자]")
CurrentBirthDate := "1234567890", CurrentCsmsName := ""
Check("  사업자 + CSMS 이름 빈 값 -> 하늘색 없음 ('-' 회색)", PartsText(HudRows()[2]), "[-]{7A8089}[ | 010-1234-5678 | 실사용자]")
SetAllHud()
; HudCellsJoin (0.6.0 전반 점검 B5 - 예전 HudPartsRow 시험 자리): 칸 글을 ' | '로 이음 / 칸 하나·없음
Check("HudCellsJoin: 세 칸 · 한 칸 · 칸 없음", HudCellsJoin([{ t: "a" }, { t: "b", color: "FF5252" }, { t: "" }]) "/" HudCellsJoin([{ t: "x" }]) "/" HudCellsJoin([]), "a | b | /x/")
Check("  색 없는 칸만이면 색 조각 없음 / 빈 색('')은 색 없음", PartsText({ cells: [{ t: "a" }, { t: "b", color: "" }] }), "(없음)")
; HudNamesDiffer
Check("HudNamesDiffer: 다름·같음·빈칸만 다름·하나 빔·둘 다 빔", HudNamesDiffer("홍길동", "홍길순") HudNamesDiffer("홍길동", "홍길동") HudNamesDiffer("홍 길동", " 홍길동`t") HudNamesDiffer("홍길동", "") HudNamesDiffer("", " "), "10000")
; 0.10.0 HudPhonesDiffer (두 번호 모두 있고 숫자가 다름) / HudPhoneShow (CSMS 번호가 있고 인입번호가 비었거나 다름 - 계약자 번호 칸)
Check("0.10.0 HudPhonesDiffer: 다름·같음·하이픈만 다름·인입 빔·CSMS 빔·둘 다 빔", HudPhonesDiffer("01098765432", "01012345678") HudPhonesDiffer("01012345678", "01012345678") HudPhonesDiffer("010-1234-5678", "01012345678") HudPhonesDiffer("01098765432", "") HudPhonesDiffer("", "01012345678") HudPhonesDiffer("", ""), "100000")
Check("0.10.0 HudPhoneShow: 다름·같음·하이픈만 다름·인입 빔·CSMS 빔·둘 다 빔", HudPhoneShow("01098765432", "01012345678") HudPhoneShow("01012345678", "01012345678") HudPhoneShow("010-1234-5678", "01012345678") HudPhoneShow("01098765432", "") HudPhoneShow("", "01012345678") HudPhoneShow("", ""), "100100")
Check("HudNamesSame (0.2.2): 다름·같음·빈칸만 다름·하나 빔·둘 다 빔", HudNamesSame("홍길동", "홍길순") HudNamesSame("홍길동", "홍길동") HudNamesSame("홍 길동", " 홍길동`t") HudNamesSame("홍길동", "") HudNamesSame("", " "), "01100")
; 0.3.0 흘려 놓기 (사용자 2026-11-06 '줄였을 때 줄바꿈도 자동으로' · '이름이 아주 긴 외국인 - 필요하면 자동 줄바꿈' · '높이는 글자 크기에 맞춰')
;  가짜 글 너비 FakeW10 = 글자마다 10px (실제는 값 칸 글꼴로 DrawText - 짐작, 업무 PC 사진 요청) / ' | ' 30 · ' |' 20
FakeW10(t) => StrLen(t) * 10
SegsText(flo) {   ; 조각마다 '줄:x[글]{색}#칸'
    s := ""
    for sg in flo.segs
        s .= sg.line ":" sg.x "[" sg.t "]" ((sg.color != "") ? "{" sg.color "}" : "") (sg.cell ? "#" sg.cell : "") " "
    return Trim(s)
}
U3 := [{ t: "홍길동", color: "FF5252", cell: 1 }, { t: "010-1234-5678", color: "", cell: 2 }, { t: "렌탈해지", color: "", cell: 3 }]
flw := HudFlow(U3, 520, FakeW10)
Check("HudFlow 넓을 때 한 줄 (칸 520): 칸 사이 ' | ' 기본색 / 이름 색 그대로", flw.ok "|" flw.lines "|" SegsText(flw), "1|1|1:0[홍길동]{FF5252}#1 1:30[ | ] 1:60[010-1234-5678]#2 1:190[ | ] 1:220[렌탈해지]#3")
flw := HudFlow(U3, 200, FakeW10)
Check("  좁을 때 (칸 200): 번호 칸이 다음 줄 맨 앞부터 (칸 단위 - '|'는 첫 줄 끝)", flw.lines "|" SegsText(flw), "2|1:0[홍길동]{FF5252}#1 1:30[ | ] 2:0[010-1234-5678]#2 2:130[ | ] 2:160[렌탈해지]#3")
UL := [{ t: "Alexander Christopher Montgomery(확인)", color: "FF5252", cell: 1 }, { t: "010-1234-5678", color: "", cell: 2 }, { t: "렌탈해지", color: "", cell: 3 }]
flw := HudFlow(UL, 200, FakeW10)
Check("  긴 영문 이름(띄어쓰기 있음, 칸 200) -> 띄어쓰기에서 세 줄 · 색·칸 번호 그대로 · '(확인)'은 끝 낱말에 붙은 채", flw.lines "|" SegsText(flw)
    , "4|1:0[Alexander]{FF5252}#1 2:0[Christopher]{FF5252}#1 3:0[Montgomery(확인)]{FF5252}#1 3:140[ | ] 4:0[010-1234-5678]#2 4:130[ | ] 4:160[렌탈해지]#3")
flw := HudFlow([{ t: "서울특별시 강남구 테헤란로 123 삼성빌딩 5층", color: "", cell: 1 }], 120, FakeW10)
Check("  긴 주소 (칸 하나·칸 120) -> 칸 안에서 띄어쓰기로 세 줄", flw.lines "|" SegsText(flw), "3|1:0[서울특별시 강남구]#1 2:0[테헤란로 123]#1 3:0[삼성빌딩 5층]#1")
flw := HudFlow([{ t: "ABCDEFGHIJ", color: "", cell: 1 }, { t: "x", color: "", cell: 2 }], 105, FakeW10)
Check("  점검 layout-2: 칸 글이 값 칸 안(100 <= 105)이면 뒤 ' |'가 넘쳐도 쪼개지 않음 -> 다음 칸만 다음 줄", flw.lines "|" SegsText(flw), "2|1:0[ABCDEFGHIJ]#1 1:100[ | ] 2:0[x]#2")
flw := HudFlow([{ t: "F1 → F4", color: "", cell: 0 }], 520, FakeW10)
Check("  칸 없는 줄 -> 조각 하나 (칸 번호 0 - 0.10.0까지 '선입력' 줄, 지금 HUD 줄은 모두 칸이 있음 · 대비 길)", flw.lines "|" SegsText(flw), "1|1:0[F1 → F4]")
Check("  글 너비를 못 잼 -> ok 거짓 (예전 한 칸으로)", HudFlow(U3, 520, (t) => 0).ok, 0)
; HudSplitText: 띄어쓰기에서 / 한 낱말이 길면 글자 단위 / '(확인)'은 한 덩어리
JoinSplit(a) {
    s := ""
    for v in a
        s .= ((A_Index > 1) ? "|" : "") v
    return s
}
Check("HudSplitText: 긴 영문 이름(띄어쓰기) / 띄어쓰기 없는 긴 이름(글자 단위·'(확인)'만 다음 줄) / 들어가면 그대로"
    , JoinSplit(HudSplitText("Alexander Christopher Montgomery(확인)", 180, FakeW10)) " / " JoinSplit(HudSplitText("가나다라마바사아자차(확인)", 60, FakeW10)) " / " JoinSplit(HudSplitText("홍길동", 60, FakeW10))
    , "Alexander|Christopher|Montgomery(확인) / 가나다라마바|사아자차|(확인) / 홍길동")
Check("  띄어쓰기 없는 긴 영문 이름 -> 글자 단위 / 글자 하나도 안 들어가는 너비 -> 글자마다", JoinSplit(HudSplitText("ABCDEFGHIJKLMNOPQRST", 80, FakeW10)) " / " JoinSplit(HudSplitText("가나", 5, FakeW10))
    , "ABCDEFGH|IJKLMNOP|QRST / 가|나")
; HudDims·HudTotalH: 글자 8·14·24에서 여백·줄 높이·전체 높이가 글자에 맞음 / 너비 배율은 가로(값 칸)만
DimsText(d) => d.padX " " d.padY " " d.labW " " d.gap " " d.valX " " d.valW " " d.width " " d.lineH
Check("HudDims: 글자 14·8·24 (padX padY labW gap valX valW width lineH)", DimsText(HudDims(14, 100)) " / " DimsText(HudDims(8, 100)) " / " DimsText(HudDims(24, 100))
    , "10 6 48 4 64 542 616 25 / 6 3 36 2 45 301 352 14 / 17 10 82 7 109 930 1056 43")   ; (0.6.0 여백 줄임: 글자 14 기준 양옆 10·위아래 6·이름표 칸 48·이름표~값 6·줄 사이 4 / 글자 8은 이름표 칸 4 x 8 + 4 = 36)
Check("  너비 70%·200% -> 값 칸·전체 너비만 (높이 쪽 여백·줄 높이 그대로)", DimsText(HudDims(14, 70)) " / " DimsText(HudDims(14, 200)), "10 6 48 4 64 379 453 25 / 10 6 48 4 64 1084 1158 25")
Check("HudTotalH: 세 줄 한 줄씩 - 글자 14·8·24 / 글자 14 둘째 줄이 두 줄", HudTotalH(14, [25, 25, 25]) " " HudTotalH(8, [14, 14, 14]) " " HudTotalH(24, [43, 43, 43]) " " HudTotalH(14, [25, 50, 25]), "95 52 163 120")
; HudRowUnits: 칸마다 (색은 칸의 color) / 칸 없는 줄은 줄 글 하나
SetAllHud()
CurrentArsVerified := true
ru := HudRowUnits(HudRows()[1]), rs := HudRowUnits({ label: "칸없음", text: "F1 → F4" })
Check("HudRowUnits: 인입 줄 3칸 (이름 칸 빨강 - 0.2.2 표) / 칸 없는 줄 하나(칸 0 - 0.10.0까지 '선입력' 줄)", ru.Length "|" ru[1].t "{" ru[1].color "}#" ru[1].cell "|" ru[2].t "#" ru[2].cell "{" ru[2].color "}|" rs.Length "|" rs[1].t "#" rs[1].cell
    , "3|홍길동(확인){FF6B6B}#1|010-1234-5678#2{}|1|F1 → F4#0")
SetAllHud()
; H3 값 있음 표시 (모든 칸 '-'인 줄만 false -> HudLayout이 회색 777777)
Fl() {
    s := ""
    for r in HudRows()
        s .= r.filled ? "1" : "0"
    return s
}
SetAllHud()
Check("H3 값 다 있음 -> 세 줄 모두 값 있음", Fl(), "111")
CurrentCsmsName := "", CurrentCsmsKind := "", CurrentContractNo := "", CurrentProductGroup := " ", CurrentCsmsAddr := "`r`n", CurrentCsmsPhone := ""
Check("  CSMS 줄 모두 빈 값(빈칸만 포함)·주소 줄바꿈만 -> 그 줄만 값 없음", Fl() "|" HudRows()[2].text "|" HudRows()[3].text, "100|- | -|-")
CurrentProductGroup := "정수기", CurrentContractNo := "23456789", CurrentCsmsPhone := "01012345678"
Check("  0.0.1 계약번호·제품군·번호만 있으면 CSMS 줄은 값 없음(회색) - HUD에 안 보이는 값", Fl() "|" HudRows()[2].text, "100|- | -")
CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := true
Check("  인입 줄 모두 빈 값 (본인확인 표시만 남아도) -> 값 없음(회색) - 글은 '(확인)'(빨강 조각) / 0.10.0 점검 txt-10: 인입번호가 비면 계약자 번호가 보여 CSMS 줄은 값 있음", Fl() "|" HudRows()[1].text "|" PartsText(HudRows()[1]), "010|(확인) | - | -|[(확인)]{FF6B6B}[ | ][-]{7A8089}[ | ][-]{7A8089}")   ; (0.6.0 디자인 A: 빈 값 '-'는 칸마다 회색)
srcH := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("H3 HudLayout: 값 없음이면 회색(0.6.0 디자인 A UiCol.HudEmpty 7A8089 - 예전 777777)·있으면 White / H1 이전 줄 valColor (실행 파일 글)", InStr(srcH, "want := row.HasOwnProp(`"valColor`") ? row.valColor : (!row.HasOwnProp(`"filled`") || row.filled) ? `"White`" : UiCol.HudEmpty") ? 1 : 0, 1)
Check("H1 HUD 기본 불투명도 225 (HudAlpha·[옵션] 기본값) / +Border / 크기는 안쪽 크기로", (InStr(srcH, "global HudAlpha             := 225") && HudAlphaDef == 225 && InStr(srcH, "Gui(`"+AlwaysOnTop -Caption +Border +ToolWindow") && InStr(srcH, "HudSetClientSize(HudWidth, h)") && !InStr(srcH, "HudGui.Move(, , HudWidth, h)")) ? 1 : 0, 1)
; 0.3.0 HudLayout (창을 띄워야 해 흉내 실행은 못 함 - 실행 파일 글로 확인): 모든 줄을 칸 조각으로 흘려 놓음(HudFlow)·조각 칸은 줄 바꿈 없음(0x8C)·숨김으로 만듦
;  / 칸 색 없으면 줄 기본색 / 높이 = 줄 수 x 한 줄 높이 (HudTotalH) / 0.0.1 '색 글자 줄이 안 들면 한 칸 기본색'(HudNoFitLogText·HudPiecesFit)은 뺌
Check("0.3.0 HudLayout 흘려 놓기·조각 칸·높이 (실행 파일 글)", (InStr(srcH, "flow := HudFlow(HudRowUnits(row), valW, HudTextW.Bind(val))") && InStr(srcH, "pcs.Push(HudGui.Add(`"Text`", `"x`" valX `" y`" y `" w`" valW `" +0x8C Hidden`"))")
    && InStr(srcH, "c := isSep ? UiCol.HudSep : (sg.color != `"`") ? sg.color : want") && InStr(srcH, "h := flow.lines * lineH") && InStr(srcH, "try stH := HudStatusDraw(stTop)") && InStr(srcH, "return HudTotalH(HudFontNow, heights, stH)") && InStr(srcH, "for pc in c[5]")
    && InStr(srcH, "lab.Move(padX, y, labW, lineH)") && InStr(srcH, "try SendMessage(0x000B, 0, 0, , HudGui.Hwnd)") && InStr(srcH, "HudKeepOnScreen(oldW, oldH)") && InStr(srcH, "try WinGetPos(&currX, &currY, , , HudGui.Hwnd)") && !InStr(srcH, "HudNoFitLogText(") && !InStr(srcH, "HudPiecesFit(") && !InStr(srcH, "HudCellEntry(")) ? 1 : 0, 1)
Check("  줄바꿈·못 잼 로그 한 줄 (HudWrapLogText - 줄 이름·줄 수만)", InStr(srcH, "if ((logText := HudWrapLogText(row.label, flow.lines, wrapLogged, flow.ok)) != `"`")") ? 1 : 0, 1)
; HudWrapLogText: 줄 수가 2 이상으로 바뀐 때만 로그 (같은 줄 수로 다시 그릴 때 되풀이 안 함 / 1줄로 돌아가면 기억 지움)
nm := Map(), seq := ""
for st in [["인입", 1], ["인입", 2], ["인입", 2], ["인입", 1], ["인입", 2], ["인입", 3], ["주소", 2], ["인입", 3]]
    seq .= "[" HudWrapLogText(st[1], st[2], nm) "]"
Check("HudWrapLogText: 1줄 -> 2줄 -> 같음 -> 1줄 -> 2줄 -> 3줄 -> 다른 줄 -> 같음", seq, "[][HUD  줄바꿈 (인입 줄 2줄)][][][HUD  줄바꿈 (인입 줄 2줄)][HUD  줄바꿈 (인입 줄 3줄)][HUD  줄바꿈 (주소 줄 2줄)][]")
Check("  기억: 줄 이름 -> 줄 수 (1줄이면 지움)", (HudWrapLogText("주소", 1, nm), nm.Count "|" nm["인입"]), "1|3")
seq := ""
for st in [["CSMS", 1, false], ["CSMS", 1, false], ["CSMS", 1, true], ["CSMS", 2, false]]
    seq .= "[" HudWrapLogText(st[1], st[2], nm, st[3]) "]"
Check("  점검 layout-1: 너비 못 잼 -> 한 줄 (같은 상태 되풀이 안 함 / 잼·1줄이면 지움 / 다시 못 잼)", seq, "[HUD  글 너비 못 잼 (CSMS 줄 - 한 칸에 기본색으로)][][][HUD  글 너비 못 잼 (CSMS 줄 - 한 칸에 기본색으로)]")

; 물결 메뉴 줄: 순서·키·회색·고를 수 없음 (사용자 최종 순서: 인입 이름·전화번호·CSMS 이름·생년월일·계약번호·주소·변수삭제 / 0.0.1 [F4] 계약자 전화번호 - 뒤는 한 칸씩, 변수삭제 F8)
SetAll()
PrevHwnd := 0, PopupManager.shown := 0, PopupManager.IsOpen := false, PopupManager.Busy := false
IsMacroRunning := false, IsConfirming := false
ShowTildeMenu()
tc := PopupManager.shown
Check("물결 메뉴가 뜸 (id tilde)", IsObject(tc) ? tc.id : "", "tilde")
Check("  키 순서 F1~F9 / 아래 안내 '[F1 ~ F9] 선택' (0.1.0 [F9] HUD 설정)", PopupKeys(tc) "|" (IsObject(tc) ? tc.footer : ""), "F1 F2 F3 F4 F5 F6 F7 F8 F9|[F1 ~ F9] 선택   |   [Esc] 닫기")
Check("  줄 글 (값 미리보기)", PopupRowsText(tc), "[F1]  인입 이름 : 홍길동`n[F2]  전화번호 : 01012345678`n[F3]  CSMS 이름 : 홍길동`n[F4]  계약자 전화번호 : 01098765432`n[F5]  생년월일 : 19900101`n[F6]  계약번호 : 23456789`n[F7]  주소 : 서울 강남구 테헤란로 1 A동…`n[F8]  🧹 변수삭제 (전체 초기화)`n[F9]  ⚙ 설정 (HUD·문구·제품매핑 등)`n")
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
; 0.6.0: 붙일 창 = 지금 앞 창 (예전 0.1.0 '작은 HUD 설정 창이 앞이면 닫고 그 전 창'은 뺌 - 통합 설정 창이 앞이면 물결 키·F4가 작업하지 않음)
Check("  0.6.0 ActiveWorkWin = 지금 앞 창", (ActiveWorkWin() == WinActive("A")) ? 1 : 0, 1)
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
Check("  0.10.0 계약종료일도 저장 (CsmsEnd)", IniRead(HudIniFile, "Session", "CsmsEnd", "(없음)"), "2027-03-31")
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
Check("  전역 모두 빈 값 (새 값·계약자 전화번호·0.10.0 계약종료일 포함)", CurrentCustomerName CurrentPhoneNumber CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentContractNo CurrentProductGroup CurrentProductGroups CurrentCsmsAddr CurrentBirthDate CurrentCsmsPhone CurrentContractEnd, "")
Check("  저장 파일의 계약자 전화번호·계약종료일도 빈 값", IniRead(HudIniFile, "Session", "CsmsPhone", "(없음)") "|" IniRead(HudIniFile, "Session", "CsmsEnd", "(없음)"), "|")
Check("  LastRecordedPhone은 남김", LastRecordedPhone, "01012345678")
Check("  안내·키 떼기 기다림 (예전 변수삭제와 같음)", (TipLines.Length ? TipLines[1] : "") "|" (Absorbed.Length ? Absorbed[1] : ""), "✅ [변수] 모두 삭제|변수삭제")   ; (0.6.0 UI/UX 기호 정리: 🧹 -> ✅)
SetAllHud()
CurrentArsVerified := true, CurrentContractEnd := "2027-03-31"
ResetSessionVariables()   ; F3 팝업 [F3]·[F4] 보내기 뒤와 같은 함수
Check("ResetSessionVariables(F3 보내기 뒤) -> 새 값도 지움 (H7 본인확인·계약자 전화번호·0.10.0 계약종료일 포함) / 세 줄 모두 값 없음(H3 회색)", CurrentArsType CurrentCsmsName CurrentCsmsKind CurrentCsmsAddr CurrentCsmsPhone CurrentContractEnd "|" CurrentArsVerified "|" Fl(), "|0|000")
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
SetAllHud()
KeyQ.list := ["F1", "F4"]
r := HudRows()
Check("cells: 인입 줄 (이름·숫자만 번호·인입유형)", CellsText(r[1]), "인입 이름=홍길동 / 전화번호=01012345678 / 인입유형=렌탈해지")
Check("  CSMS 줄 실사용자 (이름·계약자 전화번호 숫자만·구분) / 주소 줄 하나 / 0.11.0: 남은 선입력 키가 있어도 줄 3개 (선입력 줄 없음 - 마우스 옆 표시)", CellsText(r[2]) "|" CellsText(r[3]) "|" r.Length, "CSMS 이름=홍길동 / 계약자 전화번호=01098765432 / CSMS 구분=실사용자|주소=서울 강남구 테헤란로 1 A동 101호|3")
Check("  칸 글을 ' | '로 이으면 줄 글과 같음 (세 줄)", (CellsJoin(r[1]) == r[1].text) (CellsJoin(r[2]) == r[2].text) (CellsJoin(r[3]) == r[3].text), "111")
KeyQ.list := []
CurrentArsVerified := true, CurrentCsmsKind := "계약자", CurrentCsmsName := "김철수", csmsPhoneKeep := CurrentCsmsPhone, CurrentCsmsPhone := CurrentPhoneNumber   ; (0.10.0: 번호를 인입번호와 같게 - 계약자 번호 칸 없음)
r := HudRows()
Check("  본인확인 -> 보이는 글 '홍길동(확인)'·넣을 글 이름만 / 계약자 + 번호 같음 -> 번호 칸 없음 (두 칸)", r[1].cells[1].t "|" r[1].cells[1].copy "|" CellsText(r[2]) "|" (CellsJoin(r[2]) == r[2].text), "홍길동(확인)|홍길동|CSMS 이름=김철수 / CSMS 구분=계약자|1")
CurrentCsmsPhone := csmsPhoneKeep
CurrentCustomerName := "", CurrentPhoneNumber := " ", CurrentCsmsAddr := "서울`n강남구"
r := HudRows()
Check("  빈 값 -> 보이는 글 '(확인)'·'-' / 넣을 글 '' / 주소는 한 줄로", r[1].cells[1].t "|" r[1].cells[1].copy "|" r[1].cells[2].t "|" r[1].cells[2].copy "|" r[3].cells[1].copy, "(확인)||-||서울 강남구")
; 0.3.0 HudCellRects·HudCellHit (가짜 글 너비 FakeW10): 칸 자리 = 흘려 놓은 조각 자리 (줄이 바뀐 칸·긴 이름 둘째 줄도 그 칸)
;  - MapEntry: HudLayout이 HudCellMap에 넣는 것과 같은 모양 (값 칸 x 80)
MapEntry(row, top, valW, lineH := 25) {
    flo := HudFlow(HudRowUnits(row), valW, FakeW10)
    cells := row.HasOwnProp("cells") ? row.cells : []
    h := flo.lines * lineH
    return { label: row.label, top: top, bottom: top + h, valX: 80, valW: valW, cells: cells, rects: HudCellRects(flo, valW, lineH, cells.Length, h) }
}
SetAll()
r := HudRows()
m := [MapEntry(r[1], 8, 520), MapEntry(r[2], 36, 520), MapEntry(r[3], 64, 520), MapEntry({ label: "칸없음", text: "F1" }, 117, 520)]   ; (넷째 = 칸 없는 줄 - 0.10.0까지 '선입력' 줄, 대비 길)
Check("HudCellRects: 인입 줄 ('홍길동' 0~30 · ' | ' 가운데 45 · 번호 ~190 · ' | ' 가운데 205 · 끝 칸은 값 칸 끝 520) · 주소 줄 한 칸 전체 · 칸 없는 줄 없음"
    , m[1].rects.Length "|" m[1].rects[2].x2 "|" m[1].rects[3].x1 "|" m[1].rects[7].x2 "|" m[3].rects.Length "|" m[3].rects[1].x2 "|" m[4].rects.Length "|" m[1].label m[1].top m[1].bottom, "7|45|45|520|1|520|0|인입833")
CellAt(x, y) => (t := HudCellHit(m, x, y), t.r ":" t.c)
Check("HudCellHit: 이름·경계 바로 앞·경계·번호·인입유형·값 칸 끝 넘음", CellAt(90, 10) " " CellAt(124, 10) " " CellAt(125, 10) " " CellAt(284, 10) " " CellAt(285, 10) " " CellAt(599, 10) " " CellAt(600, 10), "1:1 1:1 1:2 1:2 1:3 1:3 1:0")
Check("  라벨 칸·줄 사이·주소 줄·칸 없는 줄·HUD 아래", CellAt(50, 10) " " CellAt(90, 34) " " CellAt(300, 70) " " CellAt(100, 120) " " CellAt(100, 300), "1:0 0:0 3:1 4:0 0:0")
mw := [MapEntry(r[1], 8, 200)]   ; 인입 줄이 칸 200에서 두 줄로 (번호부터 둘째 줄)
CellAtW(x, y) => (t := HudCellHit(mw, x, y), t.r ":" t.c)
Check("  줄 바꿈 된 인입 줄: 첫 줄 이름·첫 줄 끝 빈자리(앞 칸)·둘째 줄 번호·' | ' 가운데 앞뒤·인입유형 (예전: 둘째 줄은 알 수 없음)"
    , CellAtW(90, 10) " " CellAtW(200, 10) " " CellAtW(279, 10) " " CellAtW(90, 40) " " CellAtW(224, 40) " " CellAtW(226, 40) " " CellAtW(270, 40), "1:1 1:1 1:1 1:2 1:2 1:3 1:3")
mf := [{ label: "인입", top: 0, bottom: 25, valX: 80, valW: 520, cells: r[1].cells, rects: [] }]   ; 너비 못 잼
Check("  너비 못 잼 -> 알 수 없음", HudCellHit(mf, 100, 10).c, -1)
ma := [MapEntry({ label: "주소", text: "x", cells: [{ t: "서울특별시 강남구 테헤란로 123 삼성빌딩 5층", copy: "서울특별시 강남구 테헤란로 123 삼성빌딩 5층", name: "주소" }] }, 0, 120)]
Check("  긴 주소 세 줄 (칸 하나) -> 셋째 줄도 그 칸", HudCellHit(ma, 90, 60).c " " ma[1].bottom, "1 75")
CurrentCustomerName := "Alexander Christopher Montgomery", CurrentArsVerified := true
ml := [MapEntry(HudRows()[1], 0, 200)]
hl := HudCellHit(ml, 100, 30)
Check("  긴 영문 이름 둘째 줄을 누름 -> 이름 칸 · 복사는 '(확인)'을 뺀 이름 전체", hl.r ":" hl.c "|" HudCopyPlan(ml, hl, false).text "|" ml[1].bottom, "1:1|Alexander Christopher Montgomery|100")
Check("  점검 gap-2: 나뉜 이름 첫 줄 끝 빈자리(Alexander 뒤) -> 이름 칸", HudCellHit(ml, 230, 10).c, 1)
SetAll()
r := HudRows()
; HudCopyPlan: 칸 아님 / 작업 중 / 알 수 없음 / 빈 칸 / 복사
PL(p) => p.text "|" p.tip "|" p.name "|" p.log
Check("HudCopyPlan: 칸 아님 -> 아무것도 안 함", PL(HudCopyPlan(m, { r: 1, c: 0 }, false)), "|||")
Check("  전화번호 -> 숫자만 + '📋 전화번호 복사'", PL(HudCopyPlan(m, { r: 1, c: 2 }, false)), "01012345678|📋 전화번호 복사|전화번호|")
Check("  계약자 전화번호·주소", PL(HudCopyPlan(m, { r: 2, c: 2 }, false)) " / " PL(HudCopyPlan(m, { r: 3, c: 1 }, false)), "01098765432|📋 계약자 전화번호 복사|계약자 전화번호| / 서울 강남구 테헤란로 1 A동 101호|📋 주소 복사|주소|")
Check("  작업 중 -> 안 넣음 + 툴팁·로그 (줄 이름만)", PL(HudCopyPlan(m, { r: 1, c: 2 }, true)), "|⚠️ 작업 중 - 복사 안 함||HUD  작업 중이라 칸 복사 안 함 (인입 줄)")
Check("  알 수 없음 -> 안 넣음 + 툴팁·로그", PL(HudCopyPlan(mw, { r: 1, c: -1 }, false)), "|⚠️ 칸을 알 수 없음 - 복사 안 함||HUD  누른 칸을 알 수 없음 (인입 줄)")
CurrentCsmsName := "", CurrentArsVerified := true
r := HudRows()
m2 := [MapEntry(r[1], 8, 520), MapEntry(r[2], 36, 520)]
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
HudAlpha := 170, HudAlphaUser := 0, HudClickThrough := true
HudLoadLook()
Check("HudLoadLook: 파일 없음 -> 저장 값 없음·클릭 통과 꺼짐·투명도 기본 225 (0.6.0 - 예전 [옵션] 값 그대로)", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "0|0|225")
IniWrite("150", HudIniFile, "HUD", "Alpha"), IniWrite("1", HudIniFile, "HUD", "ClickThrough")
HudLoadLook()
Check("  Alpha 150·ClickThrough 1 -> 150 (HudAlpha도)·켬", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "150|1|150")
IniWrite("30", HudIniFile, "HUD", "Alpha"), IniWrite("0", HudIniFile, "HUD", "ClickThrough")
HudAlpha := 225
HudLoadLook()
Check("  범위 밖 Alpha 30 -> 저장 값 없음 (기본 225)·끔", HudAlphaUser "|" HudClickThrough "|" HudAlpha, "0|0|225")
try FileDelete(HudIniFile)
HudAlphaUser := 0, HudClickThrough := false
Check("HudAlphaPick", HudAlphaPick(225, 100) HudAlphaPick(225, 0), "100225")
wa := HudMonitorWorkArea(-99999, -99999)
MonitorGetWorkArea(MonitorGetPrimary(), &wl, &wtp, &wr, &wb)
Check("HudMonitorWorkArea: 어느 모니터에도 없는 점 -> 주 모니터 작업 영역", wa[1] "," wa[2] "," wa[3] "," wa[4], wl "," wtp "," wr "," wb)
; 0.3.0 HUD 설정 창 글자 크기·너비 (사용자 2026-11-06 - 창 없이: 가짜 슬라이더·숫자 칸 / HUD가 없으면(HudGui "") 값만, 있으면 글꼴 바꿈·다시 그리기·화면 안으로)
Check("HudSnapPct: 5 단위·70~200", HudSnapPct(73) " " HudSnapPct(72) " " HudSnapPct(100) " " HudSnapPct(60) " " HudSnapPct(203), "75 70 100 70 200")
sv := ""
for s in ["18", " 24 ", "7", "25", "abc", "", "1.5"]
    sv .= HudSavedNum(s, 8, 24) " "
Check("HudSavedNum: 글자 8~24 정수만 / 너비 70~200", Trim(sv) "|" HudSavedNum("200", 70, 200) HudSavedNum("201", 70, 200), "18 24 0 0 0 0 0|2000")
Check("HudGrowInside (점검 settings-4): 커졌고 끝이 모니터 밖 -> 안으로 / 줄어듦·끝이 다른 모니터 위 -> 그대로 / 영역보다 크면 왼쪽·위"
    , JoinSplit(HudGrowInside(1500, 900, 600, 300, 500, 200, false, false, 0, 0, 1920, 1080)) " " JoinSplit(HudGrowInside(1500, 900, 400, 150, 600, 300, false, false, 0, 0, 1920, 1080))
    . " " JoinSplit(HudGrowInside(1500, 900, 600, 300, 500, 200, true, true, 0, 0, 1920, 1080)) " " JoinSplit(HudGrowInside(-50, 900, 3000, 300, 500, 200, false, true, 0, 0, 1920, 1080))
    , "1320|780 1500|900 1500|900 0|900")
Check("HudMaxPct (점검 settings-2): 글자 24 화면 1916 -> 190 / 글자 14 -> 200 / 너무 좁음 -> 70", HudMaxPct(24, 1916) " " HudMaxPct(14, 1916) " " HudMaxPct(24, 500), "190 200 70")   ; (0.6.0 여백 줄임: 이름표 칸이 좁아져 값 칸이 넓어짐 - 글자 24 195 -> 190)
try IniDelete(HudIniFile, "HUD", "FontSize")
try IniDelete(HudIniFile, "HUD", "WidthPct")
HudGui := "", HudFontSize := 14, HudFontNow := 14, HudFontUser := 0, HudWidthPct := 100, HudWidthUser := 0, HudWidth := 616
IniWrite("18", HudIniFile, "HUD", "FontSize"), IniWrite("70", HudIniFile, "HUD", "WidthPct")
HudLoadLook()
Check("HudLoadLook: 저장된 FontSize 18·WidthPct 70 -> 글자 저장 값·너비 70", HudFontUser "|" HudWidthUser "|" HudWidthPct, "18|70|70")
IniWrite("99", HudIniFile, "HUD", "FontSize"), IniWrite("abc", HudIniFile, "HUD", "WidthPct")
HudLoadLook()
Check("  잘못된 값 (글자 99·너비 abc) -> 무시하고 기본 (글자 14·너비 100)", HudFontUser "|" HudWidthUser "|" HudWidthPct, "0|0|100")
IniWrite("73", HudIniFile, "HUD", "WidthPct")
HudLoadLook()
Check("  점검 gap-4: 손으로 고친 너비 73 -> 읽을 때 75 (5 단위)", HudWidthUser "|" HudWidthPct, "75|75")
; HudApplySize (HUD 있음 - 가짜 글 칸): 모든 칸 글꼴을 새 크기·기억한 색으로 / 다시 그리기·화면 안으로 한 번씩
class FakeFontCtrl {
    __New() => this.fonts := []
    SetFont(opt, name := "") => this.fonts.Push(opt)
}
fa := FakeFontCtrl(), fb := FakeFontCtrl(), fp := FakeFontCtrl(), fp2 := FakeFontCtrl()
HudRowCtrls := [[fa, fb, "777777", "FFD54F", [fp, fp2], ["FF5252", "5F656E"], true, [true, false]]]   ; (0.6.0 디자인 A: [7] 라벨 굵게 · [8] 조각 굵게 - 이름 굵게·' | ' 보통)
HudGui := { Hwnd: 77 }, UpdateHudN := 0, KeepOnScreenN := 0, HudFontNow := 14, HudWidthPct := 100
HudApplySize(20, 120)
Check("HudApplySize: 라벨(작은 글자 16·기억한 굵기)·값·조각 칸 글꼴 (크기·기억한 굵기·색 - 0.6.0 must_fix) / 다시 그리기 1·화면 안으로 1 / 너비", fa.fonts[1] "|" fb.fonts[1] "|" fp.fonts[1] "|" fp2.fonts[1] "|" UpdateHudN "|" KeepOnScreenN "|" HudWidth
    , "s16 bold cFFD54F|s20 bold c777777|s20 bold cFF5252|s20 norm c5F656E|1|1|" HudDims(20, 120).width)
HudApplySize(20, 120)
Check("  같은 크기 -> 아무것도 안 함", UpdateHudN "|" fa.fonts.Length, "1|1")
HudGui := "", HudRowCtrls := [], HudFontNow := 14, HudWidthPct := 100, HudWidth := 616, HudFontUser := 0, HudWidthUser := 0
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
Check("  작업 중 -> 클립보드 그대로·2번 툴팁·로그 (줄 이름만)", FakeClipboard "|" HudTips[1] "|" LogLines[1], "01012345678|2:⚠️ 작업 중 - 복사 안 함|HUD  작업 중이라 칸 복사 안 함 (인입 줄)")
IsMacroRunning := false, FakeClipOk := false, HudTips := [], LogLines := []
HudClickCell(90, 10)
Check("  클립보드에 못 넣음 -> '⚠️ 복사 못 함'·로그", HudTips[1] "|" LogLines[1], "2:⚠️ 복사 못 함|HUD  칸 복사 못 함 (인입 이름 - 클립보드에 넣지 못함)")
FakeClipOk := true, HudTips := [], LogLines := []
HudClickCell(50, 10)
Check("  라벨 칸 -> 아무것도 안 함 (툴팁·로그 없음)", HudTips.Length "|" LogLines.Length, "0|0")
Check("  HUD 툴팁은 1번(Tip)을 쓰지 않음 (HudClickCell·설정 창 글 - 0.6.0 설정 창 안은 안내 줄 SettingsNote)", (InStr(srcH, "HudTip(plan.tip, 1200)") && !InStr(srcH, " Tip(plan.tip") && !InStr(srcH, " Tip(`"⚠️ 작업 중") && InStr(srcH, "SettingsNote(`"⚠️ 작업 중 - 끝난 뒤 저장`", 1500)") && InStr(srcH, "ToolTip(msg, , , 2)") && InStr(srcH, "HudTip(`"⚠️ 작업 중 - 끝난 뒤 다시`", 1500)")) ? 1 : 0, 1)
HudCellMap := [], Step3ClipBak := "", Step3ClipBakAll := ""
; 실행 파일 글 (창이 있어야 하는 부분 - 흉내 실행 못 함)
Check("0.1.0 HudLayout 칸 자리 기억·CreateHudGui 누름·뗌·두 번 누르기·잡기 잃음·우클릭·클릭 통과 적용 (실행 파일 글)", (InStr(srcH, ", rects: HudCellRects(flow, valW, lineH, cells.Length, h)   `; 0.1.0 칸 자리") && InStr(srcH, "HudCellMap := cellMap")
    && InStr(srcH, "OnMessage(0x0203, OnHudLButtonDown)") && InStr(srcH, "OnMessage(0x0202, OnHudLButtonUp)") && InStr(srcH, "OnMessage(0x0215, OnHudCaptureChanged)") && InStr(srcH, "OnMessage(0x0205, OnHudRButtonUp)")
    && InStr(srcH, "HudApplyClickThrough()                `; 0.1.0") && InStr(srcH, "DllCall(`"SetCapture`", `"Ptr`", hwnd)") && InStr(srcH, "OnMessage(0x0200, OnHudMouseMove)") && InStr(srcH, "OnMessage(0x0200, OnHudMouseMove, 0)")
    && InStr(srcH, "WinMove(np[1], np[2], , , h)") && InStr(srcH, "PostMessage(0xA1, 2, 0, , h)   `; WM_NCLBUTTONDOWN + HTCAPTION (예전처럼 끌어 옮김)")
    && InStr(srcH, "SetTimer(HudClickCell.Bind(p[1] / scale, p[2] / scale), -1)") && InStr(srcH, "if HudHiddenByUser   `; 0.1.0 점검 press-3")
    && InStr(srcH, "DllCall(`"GetSystemMetrics`", `"Int`", 68, `"Int`")") && InStr(srcH, "WinSetExStyle(HudClickThrough ? `"+0x20`" : `"-0x20`", HudGui.Hwnd)")
    && InStr(srcH, "Range60-255 AltSubmit") && InStr(srcH, "HudLoadLook()   `; 0.1.0") && !InStr(srcH, "OnHudSetActivate")) ? 1 : 0, 1)
; 0.6.0 UI/UX H1 (사용자 선택 2026-11-07): F1이 새 고객을 읽는 동안·그 전에 멈춘 뒤 '인입' 줄 = '이전'(노랑) + 값 모두 회색 / 복사는 그대로·툴팁에 '이전 고객'
SetAll(), CurrentArsVerified := true, HudInPrev := true
r := HudRows()
cols := ""
for c in r[1].cells
    cols .= c.color " "
Check("H1 이전: 이름표 '이전'·노랑 / 값·' | ' 회색 (본인확인 빨강·이름 같음 초록보다 먼저) / prev / CSMS 줄 그대로", r[1].label "|" r[1].labelColor "|" r[1].valColor "|" Trim(cols) "|" r[1].prev "|" r[2].label "|" (r[2].HasOwnProp("valColor") ? 1 : 0), "이전|FFD54F|7A8089|7A8089 7A8089 7A8089|1|CSMS|0")   ; (0.6.0 디자인 A: 회색 777777 -> 7A8089)
mp := [MapEntry(r[1], 8, 520)], mp[1].prev := true   ; (HudLayout이 row.prev를 칸 자리 표에 옮김 - 아래 실행 파일 글 확인)
Check("  복사: 값 그대로 + 툴팁 '📋 이전 고객 전화번호 복사' / 이전 표시 없는 줄은 예전 툴팁", PL(HudCopyPlan(mp, { r: 1, c: 2 }, false)) " / " PL(HudCopyPlan(m, { r: 1, c: 2 }, false)), "01012345678|📋 이전 고객 전화번호 복사|전화번호| / 01012345678|📋 전화번호 복사|전화번호|")
CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := false
r := HudRows()
Check("  인입 값이 모두 비면 '인입' 그대로 (이전 표시 없음)", r[1].label "|" (r[1].HasOwnProp("prev") ? 1 : 0), "인입|0")
SetAll(), HudInPrev := true
ResetSessionVariables()
Check("  변수삭제(ResetSessionVariables) -> 이전 표시 끔", HudInPrev ? 1 : 0, 0)
Check("  HudLayout: valColor면 그 색(' | ' 포함)·칸 자리 표에 prev (실행 파일 글)", (InStr(srcH, "want := row.HasOwnProp(`"valColor`") ? row.valColor :") && InStr(srcH, ", prev: row.HasOwnProp(`"prev`") && row.prev })")) ? 1 : 0, 1)
; 0.6.0 UI/UX H3: 클릭 통과면 HUD 왼쪽 끝 3px 띠 (이 시험 스크립트의 숨은 창으로 - 다른 창을 건드리지 않음)
HudGui := { Hwnd: A_ScriptHwnd }, HudClickBar := { Visible: false }, HudClickThrough := true
HudApplyClickThrough()
h3a := HudClickBar.Visible
HudClickThrough := false
HudApplyClickThrough()
Check("H3 클릭 통과 켬 -> 띠 보임 / 끔 -> 숨김 / 띠 색 이름·높이 맞춤 (실행 파일 글)", h3a "|" HudClickBar.Visible "|" ((InStr(srcH, "HudClickBar := HudGui.Add(`"Text`", `"x0 y0 w3 h10 Background`" UiCol.HudClickBar `" Hidden`")") && InStr(srcH, "try HudClickBar.Move(0, 0, 3, h)") && InStr(srcH, "static HudClickBar  := `"9575CD`"")) ? 1 : 0), "1|0|1")
HudGui := "", HudClickBar := ""
Check("  설정 창은 제목줄 있는 창 (-Caption 없음 - uia_test 팝업 판정에 안 걸림)", InStr(srcH, "g := Gui(`"-MinimizeBox -MaximizeBox`", `"HK 설정 (v`" ScriptVersion `")`")") ? 1 : 0, 1)
oh := SubStr(srcH, InStr(srcH, "`nSettingsOpen(from"), 900)
Check("  settings-1·3: 작업 중(남은 선입력 포함)·팝업 열림 확인이 '이미 열림'보다 먼저", (InStr(oh, "KeyQ.list.Length") && InStr(oh, "KeyQ.list.Length") < InStr(oh, "if (PopupManager.IsOpen) {") && InStr(oh, "if (PopupManager.IsOpen) {") < InStr(oh, "if (SetWin.gui != `"`") {")) ? 1 : 0, 1)
SetAll()

; ---------- 10-3) 0.1.0 고침 검증 press-2·set-2: HUD 누름·끌기·뗌 메시지 함수 (실제 블록 t4m - 창·마우스·타이머 가짜 / 0.6.0: 작은 설정 창 저절로 닫힘은 뺌) ----------
Out("10-3) HUD 누름 메시지 (0.1.0 고침 검증)")
HudGui := { Hwnd: 123 }
MStart(down := 1, vis := 1, cx := 1100, cy := 20) {
    global
    MSeq := [], MDown := down, MVisible := vis, MCurX := cx, MCurY := cy, MCapture := 0, MWin := [1000, 0, 600, 150]
    HudHiddenByUser := !vis, HudEdgeStep := false, HudEdgeAnchor := 0   ; 0.3.0 점검 edge-1: '숨음'은 F8 숨김 표시로 판정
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
; ---------- 0.3.0 HUD 가장자리 끌어 너비 (사용자 2026-11-06 '양쪽'·'바로바로 다시 배치' - 실제 블록 t4m, 창·마우스 가짜 / 커서 모양·실제 끌기는 짐작) ----------
Check("HudEdgeZone: 글자 14·배율 1 -> 6 / 글자 24·배율 1.25 -> 13 / 글자 8 -> 6", HudEdgeZone(14, 1) " " HudEdgeZone(24, 1.25) " " HudEdgeZone(8, 1), "6 13 6")
Check("HudEdgeAt: 왼쪽 끝·왼쪽 경계 밖·가운데·오른쪽 경계·오른쪽 끝·너무 좁음", HudEdgeAt(0, 600, 6) HudEdgeAt(5, 600, 6) "|" HudEdgeAt(6, 600, 6) "|" HudEdgeAt(300, 600, 6) "|" HudEdgeAt(593, 600, 6) "|" HudEdgeAt(594, 600, 6) HudEdgeAt(599, 600, 6) "|" HudEdgeAt(3, 10, 6), "LL||||RR|")
Check("HudEdgePct: 오른쪽 +52 -> 110 / 왼쪽 -52 -> 110 / 왼쪽 +52 -> 90 / +27 -> 105 / 많이 줄임 -> 70 / 화면 한도 150", HudEdgePct("R", 52, 14, 100, 0) " " HudEdgePct("L", -52, 14, 100, 0) " " HudEdgePct("L", 52, 14, 100, 0) " " HudEdgePct("R", 27, 14, 100, 0) " " HudEdgePct("R", -400, 14, 100, 0) " " HudEdgePct("R", 2000, 14, 100, 150)
    , "110 110 90 105 70 150")
Check("HudEdgeLeftX: 오른쪽 끝 그대로 / 작업 영역 왼쪽까지", HudEdgeLeftX(1900, 700, 0) " " HudEdgeLeftX(500, 700, 0), "1200 0")
sc := A_ScreenDPI / 96, zn := HudEdgeZone(14, sc)
HudFontNow := 14, HudWidthPct := 100, HudWidthUser := 0, HudRowCtrls := [], UpdateHudN := 0, SaveHudPosN := 0, LogLines := []
try IniDelete(HudIniFile, "HUD", "WidthPct")
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(598 - 2, 20), 0x201, 123)
e1 := HudPress.edge "|" HudPress.mx0 "|" HudPress.wr0 "|" HudPress.pct0 "|" MSeqText()
MSeq := [], MCurX := 1590 + Round(52 * sc)
OnHudMouseMove(1, LP(600, 20), 0x200, 123)
e2 := HudWidthPct "|" UpdateHudN "|" MSeqText() "|" LogLines.Length
MSeq := [], MCurX := 1590 + Round(53 * sc)
OnHudMouseMove(1, LP(601, 20), 0x200, 123)
e3 := UpdateHudN
MSeq := []
OnHudLButtonUp(0, LP(601, 20), 0x202, 123)
Check("오른쪽 가장자리 누름 -> edge R·누른 커서 x·오른쪽 끝·배율 / 잡기·움직임 받기 (옮기기 아님)", e1, "R|1590|1600|100|SetCapture|OnMsg:0x200:1|Timer:HudPressTick:50")
Check("  52 논리 px 끔 -> 110%로 다시 배치 1번 (로그 없이)·커서 ↔ / 같은 5% 안 움직임 -> 다시 배치 안 함", e2 "|" e3, "110|1|SetCursor|0|1")
Check("  놓음 -> 잡기 놓음·복사 타이머 없음 / WidthPct 저장·자리 저장·로그 한 줄", MSeqText() "|" IniRead(HudIniFile, "HUD", "WidthPct", "없음") "|" HudWidthUser "|" SaveHudPosN "|" JoinSplit(LogLines)
    , "SetCursor|OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|110|110|1|HUD  너비 끌어 바꿈 110%")   ; (SetCursor: 점검 edge-4 놓을 때 따라잡기 - 배율 같아 다시 배치 없음)
; 왼쪽 가장자리: 왼쪽으로 끌면 넓어지고 x를 옮겨 오른쪽 끝 그대로 / 설정 창이 열려 있으면 슬라이더·숫자도
LogLines := []   ; (0.6.0: 설정 창 슬라이더 맞춤은 뺌 - 설정 창이 열려 있으면 끌지 않음)
MStart(1, 1, 1003, 20)
OnHudLButtonDown(1, LP(2, 20), 0x201, 123)
e1 := HudPress.edge
MSeq := [], MCurX := 1003 - Round(52 * sc)
OnHudMouseMove(1, LP(-50, 20), 0x200, 123)
e2 := HudWidthPct "|" MSeqText() "|" LastAnchor
OnHudLButtonUp(0, LP(-50, 20), 0x202, 123)
Check("왼쪽 가장자리 -> edge L / 왼쪽으로 52 끔 -> 120%·다시 그릴 때 왼쪽 기준(오른쪽 끝 1600·모니터 왼쪽 - edge-2 한 번에 옮김) / 놓음 -> 저장", e1 "|" e2 "|" IniRead(HudIniFile, "HUD", "WidthPct", "없음")
    , "L|120|SetCursor|1600/" HudMonitorWorkArea(1020, 10)[1] "|120")
; 0.6.0: 설정 창이 열려 있으면 가장자리 끌기를 받지 않음 (HudEdgeCan) / 100%로 놓으면 저장 값을 지움 (기본값)
SetWin.gui := { Hwnd: 1 }
ec1 := HudEdgeCan()
SetWin.gui := ""
Check("  0.6.0 설정 창 열림 -> HudEdgeCan 거짓 / 닫힘 -> 참", ec1 "|" HudEdgeCan(), "0|1")
HudWidthPct := 100, HudWidthUser := 120, SaveHudPosN := 0
IniWrite("120", HudIniFile, "HUD", "WidthPct")
HudEdgeDone(120)
Check("  0.6.0 HudEdgeDone: 100%로 놓음 -> WidthPct 지움·저장 값 0·자리 저장", IniRead(HudIniFile, "HUD", "WidthPct", "없음") "|" HudWidthUser "|" SaveHudPosN, "없음|0|1")
; 같은 배율로 놓음 -> 아무것도 안 함 / 가운데 누름은 지금처럼 (edge 없음) / 작업 중 가장자리 누름 -> 받지 않음 + 툴팁
SaveHudPosN := 0, LogLines := []
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(596, 20), 0x201, 123)
OnHudLButtonUp(0, LP(596, 20), 0x202, 123)
e1 := SaveHudPosN "|" LogLines.Length
MStart()
OnHudLButtonDown(1, LP(300, 20), 0x201, 123)
e2 := HudPress.edge
HudPressEnd()
IsMacroRunning := true, HudTips := []
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(596, 20), 0x201, 123)
e3 := HudPress.on "|" MSeqText() "|" HudStat.src ":" HudStat.text   ; (0.6.0 상태 줄: HUD가 보이면 HudTip은 상태 줄)
IsMacroRunning := false
Check("같은 배율로 놓음 -> 저장·로그 없음 / 가운데 누름 -> 옮기기·복사 그대로(edge 없음) / 작업 중 가장자리 -> 받지 않음 + 툴팁", e1 "|" e2 "|" e3, "0|0||0||hud:⚠️ 작업 중 - HUD 너비는 끝난 뒤 다시")
HudWidthPct := 100, HudWidthUser := 0
try IniDelete(HudIniFile, "HUD", "WidthPct")
; ---------- 0.3.0 가장자리 끌기 점검 (wj7oyvy18) ----------
; edge-1 (a): '숨음'은 F8 숨김 표시로 - WM_SETREDRAW 0 등으로 IsWindowVisible이 거짓이어도 누름·끌기는 그대로
MStart()
MVisible := 0
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
g1 := HudPress.on
MSeq := []
OnHudMouseMove(1, LP(103, 20), 0x200, 123)
Check("점검 edge-1: 보임 표시가 꺼져도(IsWindowVisible 거짓) F8 숨김이 아니면 누름·움직임 그대로", g1 "|" HudPress.on "|" MSeqText(), "1|1|")
HudPressEnd()
; edge-1 (d): 걸음(다시 배치) 중 온 뗌 -> 걸음이 끝난 뒤 끝냄 (저장은 x를 옮긴 뒤) / 걸음 중 보조 틱은 건너뜀
HudFontNow := 14, HudWidthPct := 100, HudWidthUser := 0, HudRowCtrls := [], SaveHudPosN := 0, LogLines := []
try IniDelete(HudIniFile, "HUD", "WidthPct")
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(596, 20), 0x201, 123)
MCurX := 1590 + Round(52 * sc)
HudEdgeStep := true                                   ; (걸음 한가운데에 뗌 메시지가 끼어든 것처럼)
MSeq := []
OnHudLButtonUp(0, LP(600, 20), 0x202, 123)
HudPressTick()
d1 := HudPress.on "|" HudPress.upPending "|" MSeqText() "|" SaveHudPosN
HudEdgeStep := false
HudEdgeDrag()                                         ; 걸음이 끝남 -> 따라잡고(110%) 미룬 끝내기
Check("점검 edge-1: 걸음 중 뗌·틱 -> 미룸 (누름 그대로·저장 없음) / 걸음 끝 -> 110%로 맞춘 뒤 끝냄·저장·자리 저장", d1 " / " HudPress.on "|" HudWidthPct "|" IniRead(HudIniFile, "HUD", "WidthPct", "없음") "|" SaveHudPosN
    , "1|1||0 / 0|110|110|1")
; edge-1 (b)(c): 가장자리 끌기(quiet)는 WM_SETREDRAW를 쓰지 않음 / 설정 창 길에서 F8로 숨긴 HUD면 그리기를 되살린 뒤 다시 숨김
Check("점검 edge-1: quiet면 WM_SETREDRAW 안 씀 (실행 파일 글)", (InStr(srcH, "noRedraw := !quiet") && InStr(srcH, "if (noRedraw)`n        try SendMessage(0x000B, 0, 0, , HudGui.Hwnd)")) ? 1 : 0, 1)
global HideN := 0
FakeHide(*) {
    global HideN
    HideN += 1
}
HudGui := { Hwnd: 123, Hide: FakeHide }, HudRowCtrls := [], HudFontNow := 14, HudWidthPct := 100, HudHiddenByUser := true
HudApplySize(16, 100)
h1 := HideN
HudHiddenByUser := false
HudApplySize(18, 100)
Check("점검 edge-1: 설정 창 길 - F8로 숨긴 HUD면 다시 숨김 / 보이는 HUD면 숨기지 않음", h1 "|" HideN, "1|1")
HudGui := { Hwnd: 123 }, HudFontNow := 14, HudWidthPct := 100
; edge-2: 왼쪽 끌기는 x와 크기를 한 번에 (HudSetClientSize - 오른쪽 끝 그대로) / 두 모니터 걸침이면 당기지 않음
MStart()
HudEdgeAnchor := { right: 1600, minX: 0 }
HudSetClientSize(700, 148)
nw := Round(700 * sc) + 2, nh := Round(148 * sc) + 2
a1 := MSeqText(), MSeq := []
HudEdgeAnchor := { right: 600, minX: "" }
HudSetClientSize(700, 148)
a2 := MSeqText(), MSeq := []
HudEdgeAnchor := 0
HudSetClientSize(700, 148)
Check("점검 edge-2: 왼쪽 끌기 -> 한 번에 옮김(x = 오른쪽 끝 - 새 바깥 너비) / 걸침(minX 없음) -> 모니터 밖으로도 / 기준 없음 -> 크기만", a1 " / " a2 " / " MSeqText()
    , "Move:" (1600 - nw) ",," nw "," nh " / Move:" (600 - nw) ",," nw "," nh " / Move:,," nw "," nh)
Check("  끄는 중(quiet)에는 화면 안으로 옮기지 않음 (실행 파일 글)", InStr(srcH, "if (!quiet)                                             `; 점검 edge-2") ? 1 : 0, 1)
; edge-3: 왼쪽 한도 = (누를 때 오른쪽 끝 - 그 모니터 작업 영역 왼쪽) 안 / 이미 왼쪽 밖이면 한도 없음
Check("HudEdgeLeftAvail: 모니터 안 / 이미 왼쪽 밖(두 모니터 걸침) -> 0 · HudEdgeLeftX 걸침 -> 당기지 않음", Round(HudEdgeLeftAvail(1600, 1000, 0, 1)) " " HudEdgeLeftAvail(1600, -50, 0, 1) " " HudEdgeLeftX(600, 700, "") " " HudEdgeLeftX(600, 700, 0)
    , "1596 0 -100 0")
HudWidthPct := 100, HudWidthUser := 0, LogLines := []
MStart(1, 1, 1003, 20)
OnHudLButtonDown(1, LP(2, 20), 0x201, 123)
HudPress.leftAvail := 700                               ; (오른쪽 끝에서 모니터 왼쪽까지 700 논리 px라고 둠 -> 115%까지)
MCurX := 1003 - Round(300 * sc)
OnHudMouseMove(1, LP(-300, 20), 0x200, 123)
l1 := HudWidthPct
OnHudLButtonUp(0, LP(-300, 20), 0x202, 123)
Check("점검 edge-3: 왼쪽으로 300 끌어도 모니터 왼쪽까지 드는 115%에서 멈춤", l1 "|" HudPress.on, "115|0")
; edge-4: 움직임 메시지 없이 놓음 -> 놓은 자리로 따라잡아 저장 / 누르는 중 보조 틱도 따라잡음 / 너비만 바뀌면 글꼴 바꾸기 건너뜀
HudWidthPct := 100, HudWidthUser := 0
try IniDelete(HudIniFile, "HUD", "WidthPct")
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(596, 20), 0x201, 123)
MCurX := 1590 + Round(104 * sc)
HudPressTick()
k1 := HudWidthPct
MCurX := 1590 + Round(156 * sc)
OnHudLButtonUp(0, LP(700, 20), 0x202, 123)
Check("점검 edge-4: 보조 틱 따라잡기(120%) / 움직임 없이 놓아도 놓은 자리(130%)로 저장", k1 "|" HudWidthPct "|" IniRead(HudIniFile, "HUD", "WidthPct", "없음"), "120|130|130")
fa := FakeFontCtrl(), fb := FakeFontCtrl()
HudRowCtrls := [[fa, fb, "White", "86A9C1", [], [], false, []]], HudFontNow := 14, HudWidthPct := 100
HudApplySize(14, 120, true)
Check("  너비만 바뀜 -> 글꼴 바꾸기 건너뜀", fa.fonts.Length "|" fb.fonts.Length, "0|0")
HudRowCtrls := []
; edge-5: 끄는 사이 작업이 시작됨 -> 끌기를 끝냄 (그때까지 바뀐 너비 저장)
HudWidthPct := 100, HudWidthUser := 0
try IniDelete(HudIniFile, "HUD", "WidthPct")
MStart(1, 1, 1590, 20)
OnHudLButtonDown(1, LP(596, 20), 0x201, 123)
MCurX := 1590 + Round(52 * sc)
OnHudMouseMove(1, LP(600, 20), 0x200, 123)
IsMacroRunning := true
MCurX := 1590 + Round(104 * sc)
OnHudMouseMove(1, LP(650, 20), 0x200, 123)
IsMacroRunning := false
Check("점검 edge-5: 작업 시작 -> 끌기 끝(누름 끝·더 넓히지 않음) · 110% 저장", HudPress.on "|" HudWidthPct "|" IniRead(HudIniFile, "HUD", "WidthPct", "없음"), "0|110|110")
HudWidthPct := 100, HudWidthUser := 0
try IniDelete(HudIniFile, "HUD", "WidthPct")
; 숨은 HUD (F8) - 누름 / 누른 뒤 숨고 뗌·움직임 (고침 검증 press-1)
MStart(1, 0)
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
Check("숨은 HUD 누름 -> 아무것도 안 함", MSeqText() "|" HudPress.on, "|0")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], HudHiddenByUser := true
OnHudLButtonUp(0, LP(100, 20), 0x202, 123)
Check("  누른 뒤 숨고 뗌 -> 누름 끝·잡기 놓음·복사 없음", MSeqText() "|" HudPress.on, "OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture|0")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 123)
MSeq := [], HudHiddenByUser := true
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
MSeq := [], HudHiddenByUser := true
HudPressTick()
Check("  누르는 중 HUD가 숨음 -> 바로 누름 끝", HudPress.on "|" MSeqText(), "0|OnMsg:0x200:0|Timer:HudPressTick:0|ReleaseCapture")
MStart()
OnHudLButtonDown(1, LP(100, 20), 0x201, 999)
Check("다른 창(팝업·설정 창 단추)의 누름 -> 그대로 넘김", MSeqText() "|" HudPress.on, "|0")
HudGui := "", HudPress := { on: false, cap: false, cx: 0, cy: 0, up: 0 }, MSeq := []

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
; 셋째 점검 sf-2: 재통화 붙여넣기 멈춤 -> 할 일 'Shift+F4로 다시' (F4로 다시 붙이면 문구 줄이 빠짐) · 작업 시작 바로 뒤 'HIST' 한 줄 (글자 수만)
LogLines := [], FakePasteRes := 0, StopCalls := []
RealPasteToWorkWindow("[재통화] 11/10 고객요청`n본문", "이력셋", "", "Shift+F4로", "HIST 재통화 Shift+F4 - 문구 16자 + 이력셋 2자")
FakePasteRes := 1
Check("sf-2 재통화 붙여넣기 확인 안 됨 멈춤 -> 'HIST' 줄은 작업 시작 바로 뒤 · 할 일 'Shift+F4로 다시'", (LogLines.Length >= 2 ? LogLines[1] "|" LogLines[2] : "") "|" (StopCalls.Length ? StopCalls[1].opt.todo : ""), "RUN  [이력셋 붙여넣기] 시작|HIST 재통화 Shift+F4 - 문구 16자 + 이력셋 2자|칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 Shift+F4로 다시)")
LogLines := []
RealPasteToWorkWindow("본문", "이력셋")
hN := 0
for oneLine in LogLines
    hN += InStr(oneLine, "HIST") ? 1 : 0
Check("  F4 이력셋 -> 'HIST' 줄 없음 (로그로 두 키를 가름)", hN, 0)
bk4 := KeysDefaultBind(), bk4["SF4"] := "^+F9", KeysSet(bk4)
Check("  Shift+F4 키를 바꾸면 할 일 글도 그 키 (멈춤 도우미가 KeyText - F4로는 그대로)", KeyText("칸 클릭 뒤 Shift+F4로 다시 · F4로 다시"), "칸 클릭 뒤 Ctrl+Shift+F9로 다시 · F4로 다시")
KeysSet(KeysDefaultBind())

; 7.7.2 HUD 자리가 화면 안인지 (사용자 2026-11-02 '보조 모니터에 둔 HUD가 F12 뒤 처음 자리로' - 저장된 왼쪽 위 점이 어느 모니터 안이면 그대로)
MonitorGet(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
Check("HudPosOnScreen: 주 모니터 안 -> 참 / 오른쪽 아래 끝에 걸침 -> 참 / 멀리 밖 -> 거짓", HudPosOnScreen(ml + 100, mt + 100) "|" HudPosOnScreen(mr - 25, mb - 15) "|" HudPosOnScreen(-99999, -99999) HudPosOnScreen(99999, 99999), "1|1|00")
Loop MonitorGetCount() {   ; 이 PC의 모든 모니터 (보조 모니터 음수 좌표 포함)
    MonitorGet(A_Index, &l, &t, &r, &b)
    Check("  모니터 " A_Index " 안쪽 -> 참", HudPosOnScreen(l + 50, t + 50), 1)
}

; ---------- 12) (0.8.0 한 파일: 판 확인 HKLibFixFile 시험 3개를 뺌 - 판 확인이 없어짐, 원문은 git v0.7.0의 이 자리) ----------

; ---------- 13) 0.6.0 점검 v60-l7: 설정 창 [저장] 뒤 HUD 바로 적용(HudLoadLook(true)) / F3 팝업 '포함 문구' 줄 (ShowSendOptionMenu - 가짜 팝업) ----------
Out("13) HudLoadLook(true)·F3 포함 문구 (0.6.0 점검 v60-l7)")
try FileDelete(HudIniFile)
IniWrite("Alpha=150`nFontSize=18`nWidthPct=120`nClickThrough=1", HudIniFile, "HUD")
HudGui := { Hwnd: 77 }, HudRowCtrls := [], HudFontNow := 14, HudWidthPct := 100, HudAlpha := 225, HudClickThrough := false, UpdateHudN := 0, LogLines := []
HudLoadLook(true)
Check("[HUD] 고친 값 -> 지금 HUD에 바로: 투명도 150·글자 18·너비 120·클릭 통과 켬·다시 그리기 1번", HudAlpha "|" HudFontNow "|" HudWidthPct "|" HudClickThrough "|" UpdateHudN "|" HudAlphaUser HudFontUser HudWidthUser, "150|18|120|1|1|15018120")
try FileDelete(HudIniFile)
HudLoadLook(true)
Check("  [HUD] 지움(기본값) -> 225·14·100·끔", HudAlpha "|" HudFontNow "|" HudWidthPct "|" HudClickThrough "|" HudAlphaUser HudFontUser HudWidthUser, "225|14|100|0|000")
HudLoadLook(true)
Check("  같은 값 다시 -> 다시 그리지 않음", UpdateHudN, 2)
HudGui := "", HudWidth := 616
; F3 팝업 첫 줄 (납부방법 변경 줄 미리 보기 - SendPayLine·{상담사}·26자·'&')
PayLineText := "{제품군} 납부방법 변경 완료 하였습니다.", AgentName := "김드린"
Preview() => (PopupManager.shown := 0, ShowSendOptionMenu(), IsObject(PopupManager.shown) ? PopupManager.shown.rows[1].text : "(팝업 없음)")
CurrentProductGroup := "정수기"
p1 := Preview()
CurrentProductGroup := ""
p2 := Preview()
CurrentProductGroup := "R&D가나다라마바사"
p3 := Preview()
PayLineText := "{제품군} 결제 변경 - 상담사 {상담사}", CurrentProductGroup := "정수기"
p4 := Preview()
Check("포함 문구: 제품군 있음 / 없음 (빠짐) / 7자 자름·'&&'", p1 " / " p2 " / " p3, "포함 문구: 정수기 납부방법 변경 완료 하였습니다. / 포함 문구: 납부방법 변경 완료 하였습니다. / 포함 문구: R&&D가나다… 납부방법 변경 완료 하였습니다.")
Check("  고친 납부 줄의 {상담사}도 이름으로 (실제 본문과 같게)", p4, "포함 문구: 정수기 결제 변경 - 상담사 김드린")
; 0.19.0: Shift+F2 제품군 여럿이 있으면 그것 (SendProdText - 미리 보기는 지금처럼 7자까지)
PayLineText := "{제품군} 납부방법 변경 완료 하였습니다.", CurrentProductGroup := "정수기", CurrentProductGroups := "정수기, 비데"
p5 := Preview(), s5 := SendProdText()
CurrentProductGroups := "  "
Check("0.19.0 F3 제품군 여럿 -> 미리 보기·SendProdText / 빈칸뿐이면 제품군 하나", p5 " / " s5 " / " SendProdText(), "포함 문구: 정수기, 비데 납부방법 변경 완료 하였습니다. / 정수기, 비데 / 정수기")   ; (7자 - 안 잘림)
CurrentProductGroups := ""
; 0.22.0 (사용자 2026-11-23 '어떤 제품군이 포함되는지 팝업에 같이'): 미리 보기 아래 제품군 전체 회색 줄 (SendProdRows - 제품군 사이에서만 나눔·3줄까지)
JoinR(a) {
    s := ""
    for t in a
        s .= (A_Index > 1 ? " | " : "") t
    return s
}
Check("0.22.0 제품군 줄: 하나 / 없음 / 여럿 한 줄", JoinR(SendProdRows("정수기")) " // " JoinR(SendProdRows("")) " // " JoinR(SendProdRows("정수기, 비데"))
    , "제품군 1개: 정수기 // 제품군: 없음 (납부방법 줄에서 빠짐) // 제품군 2개: 정수기, 비데")
many := "정수기, 비데, 공기청정기, 연수기, 식기세척기, 안마의자, 전기레인지, 스타일러, 건조기"
Check("  많으면 제품군 사이에서 줄 나눔 (26자)", JoinR(SendProdRows(many)), "제품군 9개: 정수기, 비데, 공기청정기, | 연수기, 식기세척기, 안마의자, 전기레인지, | 스타일러, 건조기")
Check("  3줄 넘으면 마지막 줄 '외 n개'", JoinR(SendProdRows(many ", 의류관리기, 공기순환기, 제습기")), "제품군 12개: 정수기, 비데, 공기청정기, | 연수기, 식기세척기, 안마의자, 전기레인지, | 스타일러, 건조기, 의류관리기 외 2개")   ; (0.22.0 점검: 마지막 줄은 ' 외 k개' 자리를 남김 - 26 - 5자)
CurrentProductGroup := "정수기", CurrentProductGroups := "R&D, 비데"
PopupManager.shown := 0, ShowSendOptionMenu()
Check("  팝업: 미리 보기 다음 줄이 제품군 줄 ('&&') · F1 줄은 그 다음", PopupManager.shown.rows[2].text " / " PopupManager.shown.rows[3].key, "제품군 2개: R&&D, 비데 / F1")
CurrentProductGroups := ""
PayLineText := "{제품군} 납부방법 변경 완료 하였습니다.", AgentName := "", CurrentProductGroup := ""
try FileDelete(HudIniFile)

; ---------- 14) 0.6.0 HUD 디자인 A·여백 줄임·상태 줄·F7 (사용자 선택 2026-11-07) ----------
Out("14) HUD 디자인 A·상태 줄·F7")
; 이름표 칸: 글자 8~24에서 '이전'(굵게)·'CSMS'(보통)가 이름표 칸 안 (창 없이 화면 DC에 글꼴만 골라 잼 - 개발 PC 배율, 실제 HUD 글 칸도 같은 GDI)
;  - 0.11.0: '선입력' 줄은 HUD에서 빠져(마우스 옆 표시) 재지 않음 - 이름표 칸 너비 규칙(HudDims)은 그대로라 아래 칸 너비 값도 그대로
GdiW(text, pt, bold) {
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    hf := DllCall("CreateFont", "Int", -Round(pt * A_ScreenDPI / 72), "Int", 0, "Int", 0, "Int", 0, "Int", bold ? 700 : 400, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 5, "UInt", 0, "Str", "Malgun Gothic", "Ptr")
    old := DllCall("SelectObject", "Ptr", hdc, "Ptr", hf, "Ptr")
    rc := Buffer(16, 0)
    DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0xC20)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr"), DllCall("DeleteObject", "Ptr", hf), DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    return Ceil(NumGet(rc, 8, "Int") / (A_ScreenDPI / 96))
}
labBad := "", labPts := "", labWs := ""
Loop 17 {
    f := A_Index + 7, d := HudDims(f, 100)
    labPts .= d.labPt " ", labWs .= d.labW " "
    for t in [["이전", 1], ["CSMS", 0], ["인입", 0], ["주소", 0]]
        if (GdiW(t[1], d.labPt, t[2]) > d.labW)
            labBad .= f ":" t[1] " "
}
Check("디자인 A 이름표: 글자 8~24 이름표 글자(Min(글자, Max(9, 글자 x 0.8))) / 이름표 칸 / 잰 너비가 칸을 넘는 것 없음", Trim(labPts) " / " Trim(labWs) " / [" Trim(labBad) "]"
    , "8 9 9 9 10 10 11 12 13 14 14 15 16 17 18 18 19 / 36 40 40 40 44 45 48 52 56 60 62 65 69 72 76 79 82 / []")
d8 := HudDims(8, 100), d24 := HudDims(24, 100), d14 := HudDims(14, 100)
Check("  상태 줄 여백·사이 (글자 8·14·24 - 아래 한도 2·3·4)", d8.stPadT " " d8.stPadB " " d8.stGap " / " d14.stPadT " " d14.stPadB " " d14.stGap " / " d24.stPadT " " d24.stPadB " " d24.stGap, "2 3 4 / 3 4 6 / 5 7 10")
Check("HudStatusH·HudTotalH: 상태 줄 1줄(20) 28 · 2줄 48 / 세 줄 + 상태 줄 1줄 = 95 + 28", HudStatusH(14, 1, 20) " " HudStatusH(14, 2, 20) " " HudTotalH(14, [25, 25, 25], 28), "28 48 123")
; 상태 줄 순수 함수
PT(t) {
    p := HudStatusParts(t)
    return p.sym "|" p.head "|" p.body ((p.body2 != "") ? "/" p.body2 : "")
}
Check("HudStatusParts: 기호·[작업]·글 / 두 줄 안내는 둘째 줄을 따로(body2 - 점검 A4, 셋째 줄부터는 ' · '로) / 기호 없음 / [작업] 없음"
    , PT("⚠️ [F2] 멈춤 (로그 확인)") " # " PT("⚠️ [Shift+F2] 멈춤: 이유 한 줄`n할 일 한 줄`n셋째") " # " PT("그냥 글") " # " PT("✅ HK v0.8.0 준비") " # " PT("🚀 [Shift+F2] 계약 3개 입력 중")
    , "⚠️|[F2]|멈춤 (로그 확인) # ⚠️|[Shift+F2]|멈춤: 이유 한 줄/할 일 한 줄 · 셋째 # ||그냥 글 # ✅||HK v0.8.0 준비 # 🚀|[Shift+F2]|계약 3개 입력 중")
rs := ""
for t in ["✅ 완료", "⚠️ [F2] 멈춤", "❌ 취소", "🚀 [F2] 입력 중", "📞 [F1] 콜대기", "ℹ️ 다시 가동", "📋 전화번호 복사", "글만"]
    rs .= HudStatusIsResult(t) ? "1" : "0"
Check("HudStatusIsResult: 결과(✅·⚠️·❌)만 마지막 결과로 / 진행·콜대기·알림·복사·기호 없음은 아님", rs, "11100000")
Check("HudStatusSymColor: 📞 🚀 ⚠️ ✅ 📋 ❌ ℹ️ 그 밖", HudStatusSymColor("📞") " " HudStatusSymColor("🚀") " " HudStatusSymColor("⚠️") " " HudStatusSymColor("✅") " " HudStatusSymColor("📋") " " HudStatusSymColor("❌") " " HudStatusSymColor("ℹ️") " " HudStatusSymColor("")
    , "80CBC4 4FC3F7 FFD740 69F0AE 69F0AE 9E9E9E 90A4AE 90A4AE")
Check("HudDimColor: 기호 색을 HUD 바탕(16181B)과 7:3 (흐린 마지막 결과)", HudDimColor("69F0AE") " " HudDimColor("FFD740") " " HudDimColor("000000", "FFFFFF"), "50AF82 B99E35 4D4D4D")
FT(f) => f.headX "," f.bodyX "," f.timeX "," f.lines "[" f.l1 "][" f.l2 "]" ((f.l3 != "") ? "[" f.l3 "]" : "") (f.ok ? "" : " 못 잼")
Check("HudStatusFlow: 한 줄 / 넘치면 띄어쓰기에서 둘째 줄(글 자리부터) / 2줄을 넘으면 3줄(사용자 선택 C3) / 시각이 오른쪽에 / 못 잼"
    , FT(HudStatusFlow(20, 40, "가나다", 0, 200, 6, FakeW10)) " # " FT(HudStatusFlow(20, 40, "가나다라 마바사 아자차카타", 0, 200, 6, FakeW10))
    . " # " FT(HudStatusFlow(20, 0, "가나다라마바사아자 차카타파하가나다 라마바사", 0, 120, 6, FakeW10)) " # " FT(HudStatusFlow(20, 40, "가나다라 마바사", 50, 200, 6, FakeW10)) " # " FT(HudStatusFlow(20, 40, "가나다", 0, 200, 6, (t) => 0))
    , "26,72,200,1[가나다][] # 26,72,200,2[가나다라 마바사][아자차카타] # 26,26,120,3[가나다라마바사아자][차카타파하가나다][라마바사] # 26,72,150,2[가나다라][마바사] # 26,72,200,1[가나다][] 못 잼")
Check("  점검 A4: 두 줄 안내(body2) -> 둘째 줄은 할 일 머리부터 · 줄마다 따로 '…' / 시각이 있으면 첫 줄은 시각 앞까지 / HudFitEll"
    , FT(HudStatusFlow(20, 40, "이유가 아주 길어서 넘침", 0, 200, 6, FakeW10, "할 일도 아주 길어서 넘치는 글")) " # " FT(HudStatusFlow(20, 40, "짧은 이유", 50, 200, 6, FakeW10, "할 일"))
    . " # " HudFitEll("가나다", 30, FakeW10) "|" HudFitEll("가나다 라마", 40, FakeW10) "|" HudFitEll("가나", 100, (t) => 0)
    , "26,72,200,3[이유가 아주 길어서…][할 일도 아주 길어서][넘치는 글] # 26,72,150,2[짧은 이유][할 일] # 가나다|가나다…|가나")
Check("  C3: 3줄도 넘으면 끝 '…' / 할 일이 한 줄이면 이유 2줄 + 할 일 1줄 / HudWrapN"
    , FT(HudStatusFlow(20, 0, "가나다라마바사아자 차카타파하가나다 라마바사아자차카타파하 가나다라마바사", 0, 120, 6, FakeW10)) " # " FT(HudStatusFlow(20, 40, "이유가 아주 길어서 둘째 줄로", 0, 200, 6, FakeW10, "할 일"))
    . " # " JoinSplit(HudWrapN("가나 다라 마바", 40, 40, 2, FakeW10)) " # " JoinSplit(HudWrapN("", 40, 40, 3, FakeW10))
    , "26,26,120,3[가나다라마바사아자][차카타파하가나다][라마바사아자차카…] # 26,72,200,3[이유가 아주 길어서][둘째 줄로][할 일] # 가나|다라… # ")
; 길 고르기: HUD가 보이면 HudTip은 상태 줄 (2번 툴팁 없음) -> 끝나면 마지막 결과 흐리게 / 숨으면 2번 툴팁
global StatusLog := []
HudGui := { Hwnd: 5 }, HudHiddenByUser := false, HudTips := [], StatusLog := []
HudStat.last := "✅ [F2] 완료", HudStat.lastTime := "13:05", HudStat.src := ""
HudTip("📋 전화번호 복사", 1200)
r1 := HudStat.src ":" HudStat.text "|" HudTips.Length
HudTipHide()
r2 := HudStat.src ":" HudStat.text
HudStatusShow("✅ 다른 결과", "tip")
HudTipHide()                                 ; 그 사이 Tip이 덮음 -> 상태 줄 그대로
r3 := HudStat.src ":" HudStat.text
HudHiddenByUser := true, StatusLog := []
HudTip("📋 주소 복사", 1200)
r4 := JoinSplit(HudTips) "|" StatusLog.Length
Check("상태 줄 길: HudTip -> 상태 줄(2번 툴팁 없음) / 끝 -> 마지막 결과 흐리게 / Tip이 덮은 뒤 끝 -> 그대로 / HUD 숨음 -> 2번 툴팁"
    , r1 " # " r2 " # " r3 " # " r4, "hud:📋 전화번호 복사|0 # rest:✅ [F2] 완료 # tip:✅ 다른 결과 # 2:📋 주소 복사|0")
HudStatusRemember("🚀 [F2] 입력 중"), r5 := HudStat.last
HudStatusRemember("⚠️ [F2] 멈춤 (로그 확인)")
Check("HudStatusRemember: 진행 글은 남기지 않음 / 결과 글은 남기고 시각 'HH:mm'", r5 "|" HudStat.last "|" RegExMatch(HudStat.lastTime, "^\d\d:\d\d$"), "✅ [F2] 완료|⚠️ [F2] 멈춤 (로그 확인)|1")
HudGui := { Hwnd: 5 }, HudHiddenByUser := false, HudStat.last := "", StatusLog := []
HudStatusRest()
Check("  결과가 없으면 쉬는 상태 줄은 빈 줄 (출처 '')", HudStat.src ":" HudStat.text, ":")
srcS := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Check("상태 줄 실행 파일 글: 줄들 아래 상태 줄 높이 더함 · 글만 바뀌면 그 줄만(HudStatusDraw - 높이가 바뀌면 HudSetClientSize) · 툴팁 길 (Tip·TipBgShow·HideTip·TipHideNow)"
    , (InStr(srcS, "try stH := HudStatusDraw(stTop)") && InStr(srcS, "return HudTotalH(HudFontNow, heights, stH)") && InStr(srcS, "TipShowNow(msg, (ms > 0) ? `"tip`" : `"bg`")") && InStr(srcS, "TipShowNow(KeyText(TipBg.%k%, true), `"bg`")")
    && InStr(srcS, "    ToolTip(), TipBg.shown := `"`"`n    if HudStatusOn()`n        HudStatusRest()") && InStr(srcS, "        HudSetClientSize(HudWidth, total)") && InStr(srcS, "HudKeepOnScreen(ow, oh)")) ? 1 : 0, 1)
; F7·F8 나눔 (가짜 HUD 창 - t4m 블록): F8 다시 켜기가 F7로 끈 HUD를 보이게 하지 않음 / 끈 HUD는 누름·끌기 안 됨(HudHiddenByUser)
global ShowN := 0, TranspN := 0
FakeShow(*) {
    global ShowN
    ShowN += 1
}
FakeWinSetTransparent(*) {
    global TranspN
    TranspN += 1
}
HudGui := { Hwnd: 9, Show: FakeShow, Hide: FakeHide }, HudPaused := false, HudOff := false, HudHiddenByUser := false
ShowN := 0, HideN := 0, SaveHudPosN := 0, UpdateHudN := 0, TipLines := [], LogLines := []
SetHudVisible(false)
fa1 := HudHiddenByUser "|" HideN "|" SaveHudPosN
HudOff := true
SetHudVisible(true)
fa2 := HudHiddenByUser "|" ShowN "|" HudPaused
HudOff := false
HudVisibleApply()
fa3 := HudHiddenByUser "|" ShowN "|" UpdateHudN "|" TranspN
Check("F8 일시정지 숨김(자리 저장) / F7로 끈 채 F8 다시 켜기 -> 계속 숨김 / F7 켬 -> 보임·다시 그림·투명도", fa1 " # " fa2 " # " fa3, "1|1|1 # 1|0|0 # 0|1|1|1")
try FileDelete(HudIniFile)
KeyQ.held := Map(), HudOff := false, HudPaused := false, HudHiddenByUser := false, TipLines := [], LogLines := [], HideN := 0, ShowN := 0
KeyQ.dupMs := 0   ; (아래 두 번 부르기가 '같은 키 짧게 두 번'에 걸리지 않게 - 그 시험은 뒤에 따로)
Thread("NoTimers")   ; (2026-11-12 가끔 실패: 진짜 30ms 타이머 KeyQueueHeldTick이 ft1을 읽기 전에 누른 채 'q'를 지우는 경주 - 재현함)
HudUserToggle()
ft1 :=HudOff "|" IniRead(HudIniFile, "HUD", "Off", "없음") "|" HudHiddenByUser "|" HideN "|" (KeyQ.held.Has("F7") ? KeyQ.held["F7"] : "") "|" TipLines[TipLines.Length] "|" LogLines[LogLines.Length]
Thread("NoTimers", false)
HudUserToggle()
ft2 := HudOff "|" IniRead(HudIniFile, "HUD", "Off", "없음") "|" HudHiddenByUser "|" ShowN "|" TipLines[TipLines.Length] "|" LogLines[LogLines.Length]
Check("F7 HudUserToggle: 끔 -> [HUD] Off=1·숨김·누른 채 'q'·안내·로그 / 켬 -> Off 지움·보임"
    , ft1 " # " ft2, "1|1|1|1|q|ℹ️ HUD 꺼짐 (F7: 켜기)|HUD  F7 끔 # 0|없음|0|1|ℹ️ HUD 켜짐 (F7: 끄기)|HUD  F7 켬")
; 0.11.0 (사용자 2026-11-10 'HUD 숨김 적용 시 그 툴팁도 같이 숨겨줘야 돼'): HUD가 숨으면(F7 끔·F8 일시정지) 마우스 옆 선입력 표시도 숨김 / 다시 보이면 다시 보임
;  - 실제 HudVisibleApply·HudUserToggle·SetHudVisible -> 실제 KeyQTipUpdate (그리기 KeyQTipDraw는 가짜 - 부른 수 QTipDrawN)
QS() => (KeyQTip.shown != "") ? KeyQTip.shown : "-"
KeyQ.list := ["F2", "F4"], KeyQTip.shown := "", KeyQTip.broken := false, QTipDrawN := 0, KeyQ.held := Map(), HudOff := false, HudPaused := false, HudHiddenByUser := false
HudVisibleApply()
q1 := QS() "|" QTipDrawN
HudUserToggle()
q2 := QS() "|" HudOff
KeyQ.held := Map()
HudUserToggle()
q3 := QS() "|" QTipDrawN
SetHudVisible(false)
q4 := QS()
SetHudVisible(true)
q5 := QS() "|" QTipDrawN
HudVisibleApply()
q6 := QTipDrawN
KeyQ.list := []
HudVisibleApply()
Check("0.11.0 선입력 표시 + HUD 숨김: 보임 -> F7 끔 숨김 -> F7 켬 다시 보임 -> F8 일시정지 숨김 -> 다시 켬 보임 -> 같은 상태로 다시 맞춤은 안 그림 -> 줄 빔 숨김"
    , q1 " # " q2 " # " q3 " # " q4 " # " q5 " # " q6 " # " QS(), "⏳ 선입력  F2 → F4|1 # -|1 # ⏳ 선입력  F2 → F4|2 # - # ⏳ 선입력  F2 → F4|3 # 3 # -")
KeyQ.held := Map(), HudOff := false, HudPaused := false, HudHiddenByUser := false
try FileDelete(HudIniFile)
; 점검 A6: F7도 '같은 키 짧게 두 번' 막기 (KeyQueueDup - 같은키간격 0.15초) - 둘째는 버리고 로그 한 줄·누른 채 'q'
KeyQ.dupMs := 150, KeyQ.held := Map(), LogLines := [], HudOff := false, HudHiddenByUser := false
KeyQueueDup("F99")   ; (앞 시험의 F7 누름 기억을 다른 키로 비움)
HudUserToggle(), KeyQ.held := Map()
HudUserToggle()
Check("  점검 A6: F7 짧게 두 번 -> 둘째 버림 (HUD는 첫 누름대로 꺼진 채) · 로그 · 'q'", HudOff "|" LogLines[LogLines.Length] "|" (KeyQ.held.Has("F7") ? KeyQ.held["F7"] : ""), "1|KEY  같은 키 짧게 두 번 - 둘째 F7 버림|q")
KeyQ.dupMs := 150, KeyQ.held := Map()
IniWrite("1", HudIniFile, "HUD", "Off"), HudOff := false
HudLoadLook()
fl1 := HudOff
HudLoadLook(true)   ; ([저장] 뒤 적용은 끈 상태를 건드리지 않음)
IniDelete(HudIniFile, "HUD", "Off")
HudLoadLook(true)
Check("HudLoadLook: 시작 때 [HUD] Off=1 -> 꺼진 채 / [저장] 뒤(apply)는 그대로", fl1 "|" HudOff, "1|1")
HudOff := false, HudPaused := false, HudHiddenByUser := false, HudGui := "", KeyQ.held := Map()
Check("F7 실행 파일 글: HUD 키(기본 $F7)를 조건 HudKeyIdle로 등록 (0.10.0 KeysPlan - Hotkey()는 고정 팝업·자동 반복 묶음 뒤에 만들어짐) · 시작 안내 'HUD 꺼짐 (F7)' · 꺼진 채 만들기(Hide)"
    , (InStr(KeysPlanSig(KeysPlan(KeysDefaultBind())), "$F7|hud|hud||T1 S0`n") && !InStr(srcS, "#HotIf HudF7Idle()") && InStr(srcS, "#HotIf KeyHeldQIdle()") && InStr(srcS, "$F7::  PopupFKey(`"F7`")")   ; (0.6.0 점검 C10: 앞 글이 없으면(0) 거짓)
    && InStr(srcS, "hudOffNote := (HudOff ? `" · HUD 꺼짐 (F7)`" : `"`") KeysNoteTake()") && InStr(srcS, "Tip(`"ℹ️ 다시 가동`" (HudOff ? `" · HUD 꺼짐 (F7)`" : `"`"), 2000)") && InStr(srcS, "(HudOff ? `" Hide`" : `" NoActivate`")")) ? 1 : 0, 1)
try FileDelete(HudIniFile)

Out(Fails ? "실패 " Fails "건" : "모두 통과")
ExitApp(Fails ? 1 : 0)

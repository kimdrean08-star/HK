#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERROR: " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [0.6.0 흉내 실행] 통합 설정 창 (사용자 2026-11-06 '설정 창 하나로 모든 설정 · 파일은 딱 2개 · 이제 설정.txt는 없는 파일')
;  - 실제 원본에서 뗀 블록 (make_t12.ps1 -> tests\생성\t12_blocks.ahk): 한 줄 바꾸기(라이브러리 L7)·기본값·설정 원본·저장 계획·쓰기 확인·검사·옛 상태 파일 옮기기
;  - 창은 띄우지 않음 (설정 창 그리기는 14절 가짜 창 FakeGuiG로 배치만 / 14절 B2·F4 한 곳만 화면에 안 뜨는 숨은 창으로 칸 스타일 읽기) / ini는 tests\생성\의 시험 파일(t12_*.ini - 끝에 지움)
#Include 생성\t12_blocks.ahk
#Include 생성\t12m_blocks.ahk   ; 0.6.0 확인 점검 z60-f2: 창·타이머·확인창 가짜로 바꾼 설정 창 블록 (make_t12.ps1)

global HudIniFile := A_ScriptDir "\생성\t12_cfg.ini", OldHudIniFile := A_ScriptDir "\생성\t12_old.ini", SettingsGen := 1
global HudAlphaDef := 225, HudFontSize := 14
global LogLines := [], Warned := []
Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg)
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
        global Warned
        Warned.Push(label ":" warnings.Length)
    }
}
; 0.6.0 확인 점검 z60-f2: t12m_blocks(창·타이머·확인창을 가짜로 바꾼 실제 블록)가 부르는 것 - 창을 만들거나 앞으로 가져오지 않음
;  MAct = 지금 앞 창 / MChrome = 크롬 창 번호 / MHud = HUD 자리 / HudSeq = HUD 크기·옮김·저장 차례 / MsgConf = 확인창 동안 IsConfirming
global IsMacroRunning := false, IsConfirming := false, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0, HudGui := "", HudAlpha := 225   ; (0.9.0 CSMS 창)
global RegGuide := { active: false, startTick: 0, lastHwnd: 0 }
global MAct := 0, MChrome := Map(), MHud := [0, 0], MRet := "Yes", MsgConf := "", Regs := [], Tips12 := [], LockMenus := [], HudSeq := []
class PopupManager {
    static IsOpen := false
}
FakeWinActive(title := "") {
    global MAct, MChrome
    if (title == "A")
        return MAct
    if InStr(title, "ahk_group SfBrowser")
        return MChrome.Has(MAct) ? MAct : 0
    if RegExMatch(title, "^ahk_id (\d+)$", &m)
        return (Integer(m[1]) == MAct) ? MAct : 0
    return 0
}
FakeWinGetPos(&x := 0, &y := 0, &w := 0, &h := 0, win*) {
    global MHud
    x := MHud[1], y := MHud[2]
}
FakeWinMove(x := "", y := "", w := "", h := "", win*) {
    global MHud, HudSeq
    MHud := [x, y], HudSeq.Push("Move " x "," y)
}
FakeSetTimer(fn, period := "") => 0
FakeMsgBox(text := "", title := "", opt := "") {
    global MsgConf, IsConfirming, MRet
    MsgConf := IsConfirming ? 1 : 0
    return MRet
}
global DeadWins := Map()   ; 0.9.0 점검 docs-5: 닫힌 창 번호 (FakeWinExist가 0 - 등록 번호는 있으나 창 없음)
FakeWinExist(t := "") => (RegExMatch(String(t), "^ahk_id (\d+)$", &m) && DeadWins.Has(Integer(m[1]))) ? 0 : 1
FakeWinActivate(*) => 0
FakeWinSetTransparent(*) => 0
SaveHudPosition() {
    global MHud, HudSeq
    HudSeq.Push("Save " MHud[1] "," MHud[2])
}
HudApplySize(font, pct, quiet := false) {
    global HudSeq
    HudSeq.Push("Size " font "," pct)
}
HudTip(msg, ms := 1500) {
    global Tips12
    Tips12.Push(msg)
}
; (0.9.0 점검 docs-5: RegisterLockedWindow·SettingsRegShow는 실제 블록 (t12m) - 등록은 저장 가짜(SaveSessionState)가 Regs에 '상담·소프트폰·CSMS' 번호를 남김)
SettingsLookApply() => 0
global FakeWins := [], TipsT := [], SaveN := 0   ; 0.9.0 15절: 가짜 크롬 창 목록 (ChromeWinList) · 툴팁 · 저장 수 (11절 안내 틱도 창 목록을 읽음 - 빈 목록)
global MissingFake := "소프트폰"   ; 0.9.0: "auto"면 지금 등록 전역으로 셈 (15절 안내 틱 자동 등록)
MissingRegistrations() => (MissingFake != "auto") ? MissingFake : (!TargetChromeHwnd ? "메인 상담창" : "") ((!TargetChromeHwnd && !SoftphoneChromeHwnd) ? " / " : "") (!SoftphoneChromeHwnd ? "소프트폰" : "")
global StopMsgs := []
StopRegGuide(msg := "") {   ; (0.9.0: 안내 끝 글을 남김 - 15절)
    global StopMsgs
    StopMsgs.Push(msg)
}
ShowWindowLockMenu(hwnd) {
    global LockMenus
    LockMenus.Push(hwnd)
}
global Fails := 0, Passes := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, got, want) {
    global Fails, Passes
    ok := (String(got) == String(want))
    ok ? Passes++ : Fails++
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}
Join(arr, sep := "|") {
    s := ""
    for x in arr
        s .= (A_Index > 1 ? sep : "") x
    return s
}
Clean() {
    global HudIniFile, OldHudIniFile
    for f in [HudIniFile, OldHudIniFile] {
        try FileSetAttrib("-R", f)
        try FileDelete(f)
    }
}
Clean()

; ---------- 1) 한 줄 바꾸기 (라이브러리 L7 IniTextEncode/Decode·IniFieldsPack/Unpack) ----------
Out("1) IniTextEncode / IniTextDecode")
long := ""
Loop 500
    long .= "가나다라마바사아자" A_Index
samples := ["", "a", "줄1`n줄2", "a`r`nb`rc", "탭`t칸", "\n 글자 \\ 끝\", "He said `"hi`"", "it's", "a|b|", "  앞뒤  ", "   ", "=;[x] #`;주석", "한글 {계약번호} {엔터}", long]
bad := "", badChars := ""
for s in samples {
    e := IniTextEncode(s)
    want := StrReplace(StrReplace(s, "`r`n", "`n"), "`r", "`n")
    if (IniTextDecode(e) !== want)
        bad .= A_Index " "
    if (RegExMatch(e, "[\r\n\t`"'|]") || RegExMatch(e, "^ | $"))
        badChars .= A_Index " "
}
Check("왕복 14가지 (빈 값·줄바꿈 CRLF·CR·탭·\·따옴표·'|'·앞뒤 빈칸·모두 빈칸·=;[·한글·5천 자) -> 원래 글 (CR은 LF로)", "[" Trim(bad) "]", "[]")
Check("  바꾼 글에 줄바꿈·탭·따옴표·'|'·앞뒤 빈칸 없음", "[" Trim(badChars) "]", "[]")
Check("  모르는 '\x'는 그대로 / 끝의 '\' 하나도 그대로", IniTextDecode("a\xb\") , "a\xb\")
Check("IniFieldsPack/Unpack: '|' 든 칸·빈 칸 왕복", Join(IniFieldsUnpack(IniFieldsPack(["a|b", "", "c`nd"])), "/"), "a|b//c`nd")
Check("  빈 칸 두 개 = '|' 하나 -> 칸 2개", IniFieldsPack(["", ""]) "/" IniFieldsUnpack("|").Length, "|/2")

; ---------- 2) 실제 ini 쓰기·읽기 (IniWrite가 새 파일을 UTF-16으로 - 한글 그대로 / 값 앞뒤 빈칸·따옴표는 바꾼 글이라 안 잘림) ----------
Out("2) 실제 ini (HK_config.ini 자리 시험 파일)")
bad := ""
for s in samples {
    IniWrite(IniTextEncode(s), HudIniFile, "T", "k" A_Index)
    want := StrReplace(StrReplace(s, "`r`n", "`n"), "`r", "`n")
    if (IniTextDecode(IniRead(HudIniFile, "T", "k" A_Index)) !== want)
        bad .= A_Index " "
}
Check("키 읽기 14가지 왕복 (5천 자 포함)", "[" Trim(bad) "]", "[]")
raw := FileRead(HudIniFile, "RAW")
Check("  새 파일 첫 두 바이트 FF FE (UTF-16 - 한글 그대로)", Format("{:02X}{:02X}", NumGet(raw, 0, "UChar"), NumGet(raw, 1, "UChar")), "FFFE")
Check("  날 글 그대로 쓰면 앞뒤 빈칸·양끝 따옴표가 잘림 (바꾸는 까닭 - Windows INI 함수, 짐작 확인)", (IniWrite("  `"x`"  ", HudIniFile, "T", "raw"), "[" IniRead(HudIniFile, "T", "raw") "]"), "[x]")
IniWrite("N=2`n1=" IniFieldsPack(["가", "나"]) "`n2=" IniFieldsPack(["다|라", ""]), HudIniFile, "Symptom")
kv := SettingsIniSection("Symptom")
Check("구역 통째 쓰기·읽기 (SettingsIniSection)", kv.Count "|" kv["N"] "|" Join(IniFieldsUnpack(kv["2"]), "/"), "3|2|다|라/")
Check("  없는 구역·없는 파일 -> 빈 Map", SettingsIniSection("없음").Count, 0)
Clean()

; ---------- 3) 기본값 (사용자 2026-11-06 '기본값을 실행 파일에' - 개발 PC HK_설정.txt 내용, 발송문구 이름은 {상담사}) ----------
Out("3) SettingsDefault")
p := SettingsDefault("제품매핑"), sy := SettingsDefault("증상목록"), h := SettingsDefault("이력셋"), sd := SettingsDefault("발송문구")
four := true
for r in p
    if (r.Length != 4)
        four := false
Check("제품매핑 31줄·모두 4칸·노트북 끝 줄 / 증상 5 (0.6.0 사용자 요청 2026-11-07: '유지 관리' 뺌) / 이력셋 4 / 경고 0", p.Length "|" four "|" Join(p[31], ",") "|" sy.Length "|" h.Length "|" (ProductRowsParse(p).warnings.Length + SymptomRowsParse(sy).warnings.Length + HistoryRowsParse(h).warnings.Length + SendTextParse(sd).warnings.Length), "31|1|노트북,노트북,1,1|5|4|0")
symHas := false
for r in sy
    if (r[1] == "유지 관리")
        symHas := true
Check("  기본 증상에 '유지 관리' 없음", symHas ? 1 : 0, 0)
Check("  발송문구: 제목 / 첫 줄 {상담사} / 줄 수 10 / 끝 줄", sd.title "|" StrSplit(sd.body, "`n")[1] "|" StrSplit(sd.body, "`n").Length "|" StrSplit(sd.body, "`n")[10], "[LG전자] 고객님, 안녕하세요.|LG전자 고객센터 {상담사}입니다.|10|▶ LG전자 고객센터: 1544-7777 (ARS `"구독`" 선택)")
p[1][1] := "바꿈"
Check("  부를 때마다 새 배열 (받은 쪽이 고쳐도 기본값 그대로)", SettingsDefault("제품매핑")[1][1], "TV")
; (0.8.0 정리 - 사용자 2026-11-09: 개발 PC HK_설정.txt를 지워 그 파일과 기본값 대조 2개를 뺌 - 0.6.0부터 프로그램은 읽지 않던 파일, 원문은 git v0.7.0의 이 자리)

; ---------- 4) 설정 원본 (SettingsSrc / SettingsSaved) ----------
Out("4) SettingsSrc / SettingsSaved")
Check("파일 없음 -> 고친 값 없음 (기본값) / 옵션 글 빔", (SettingsSaved("제품매핑") == "") "|" (SettingsSaved("발송문구") == "") "|[" SettingsOptionText() "]|" SettingsCurrent("이력셋").Length, "1|1|[]|4")
rows := [["가 ", " 검색", "2", "3"], ["다", "", "", "x"]]
IniWrite(SettingsRowsPairs(rows, 4), HudIniFile, "Product")
sv := SettingsSaved("제품매핑")
Check("SettingsRowsPairs -> 쓰고 읽기: 칸 앞뒤 빈칸 지움·빈 칸 그대로", sv.Length "|" Join(sv[1], ",") "|" Join(sv[2], ","), "2|가,검색,2,3|다,,,x")
IniWrite("Title=" IniTextEncode("제목") "`nBody=" IniTextEncode("본문`n둘째"), HudIniFile, "Send")
IniWrite("상담사=" IniTextEncode("`"김`"") "`nCSMS조회=끄기", HudIniFile, "Option")
s1 := SettingsSrc("발송문구"), s2 := SettingsSrc("옵션")
Check("SettingsSrc: 발송문구 고친 값 / 옵션 글은 풀어서 '키 = 값' (따옴표 그대로) / stamp = 세대", s1.text.body "|" ParseOptions(s2.text).data["상담사"] "|" s1.stamp, "본문`n둘째|`"김`"|1")
Check("  0.15.0 0.14.0까지 저장한 'CSMS조회=끄기' 그대로 읽힘 -> 구간 표 'F1CSMS' 꺼짐 (키 이름 그대로 이어 씀 - 사용자 PC ini를 덮어쓰지 않음)", StageOnIn(ParseOptions(s2.text).data, "F1CSMS") ? 1 : 0, 0)
Clean()

; ---------- 5) 저장 계획 (SettingsPlan - 기본값과 같으면 지움) ----------
Out("5) SettingsPlan")
DefState() {
    opt := Map()
    for s in OptionSpecs()
        opt[s.key] := OptionValue(Map(), s.key)
    return { opt: opt, hud: { alpha: 225, font: 14, pct: 100, ct: false }
           , rows: Map("제품매핑", SettingsDefault("제품매핑"), "증상목록", SettingsDefault("증상목록"), "이력셋", SettingsDefault("이력셋")), send: SettingsDefault("발송문구") }
}
PlanText(ops) {
    s := ""
    for op in ops
        s .= op.sec ":" (op.HasOwnProp("key") ? op.key "=" op.val : op.HasOwnProp("del") ? "지움" : "씀") " "
    return Trim(s)
}
st := DefState()
Check("모두 기본값 -> 구역 지움·HUD 키 지움 (8가지 일)", PlanText(SettingsPlan(st)), "Option:지움 Product:지움 Symptom:지움 History:지움 Send:지움 HUD:Alpha= HUD:FontSize= HUD:WidthPct= HUD:ClickThrough=")
st.opt["대기배율"] := "1", st.opt["납부방법줄"] := "  ", st.opt["추천대기초"] := "020", st.opt["CSMS조회"] := true   ; (0.6.0 사용자 요청 2026-11-07: 글 칸 예는 기본검색어 대신 납부방법줄)
Check("  같은 값 다른 글 (대기배율 '1' = 1.0 · 납부방법줄 빈칸 = 기본 · '020' = 20) -> 여전히 지움", SettingsPlan(st)[1].HasOwnProp("del"), 1)
st.opt["팝업투명도"] := 200, st.opt["CSMS조회"] := false, st.opt["상담사"] := " 김드린 ", st.opt["대기배율"] := "1.50"
op1 := SettingsPlan(st)[1]
Check("  고친 옵션만 '키=값' (켜기·끄기 글·앞뒤 빈칸 지움·소수 글 그대로)", op1.HasOwnProp("pairs") ? StrReplace(op1.pairs, "`n", " / ") : "(지움)", "팝업투명도=200 / 대기배율=1.50 / CSMS조회=끄기 / 상담사=김드린")
st := DefState()
st.rows["제품매핑"] := SettingsDefault("제품매핑")
st.rows["제품매핑"][1][2] := " TV "                       ; 앞뒤 빈칸만 다름 -> 같음
st.send := { title: " [LG전자] 고객님, 안녕하세요. ", body: StrReplace(SettingsDefault("발송문구").body, "`n", "`r`n") "`r`n" }   ; CRLF·끝 줄바꿈만 다름
Check("  빈칸·CRLF만 다른 목록·발송문구 -> 기본값으로 봄 (지움)", PlanText(SettingsPlan(st)), "Option:지움 Product:지움 Symptom:지움 History:지움 Send:지움 HUD:Alpha= HUD:FontSize= HUD:WidthPct= HUD:ClickThrough=")
st.rows["이력셋"].Push(["새", "내용"]), st.hud := { alpha: 200, font: 18, pct: 120, ct: true }
pl := SettingsPlan(st)
Check("  이력셋 하나 더함 -> History 씀 (N=5) / HUD 고친 값 키", PlanText(pl) "|" SubStr(pl[4].pairs, 1, 3), "Option:지움 Product:지움 Symptom:지움 History:씀 Send:지움 HUD:Alpha=200 HUD:FontSize=18 HUD:WidthPct=120 HUD:ClickThrough=1|N=5")
Check("  SettingsSig: 같은 값이면 같음 / 다르면 다름", (SettingsSig(DefState()) == SettingsSig(DefState())) "|" (SettingsSig(st) != SettingsSig(DefState())), "1|1")

; ---------- 6) 쓰기·확인 (SettingsWrite - 쓴 뒤 다시 읽어 맞는지) ----------
Out("6) SettingsWrite")
bad := SettingsWrite(pl)
Check("고친 값 쓰기 -> 실패 없음 / 이력셋 5개·HUD 값 읽힘", Join(bad) "|" SettingsCurrent("이력셋").Length "|" IniRead(HudIniFile, "HUD", "Alpha", "") IniRead(HudIniFile, "HUD", "ClickThrough", ""), "|5|2001")
IniWrite("123", HudIniFile, "HUD", "X"), IniWrite("홍길동", HudIniFile, "Session", "CustomerName")
bad := SettingsWrite(SettingsPlan(DefState()))
Check("  모두 기본값으로 쓰기 -> 구역·키 지움 (HUD 자리 X·[Session]은 그대로)", Join(bad) "|" (SettingsSaved("이력셋") == "") "|" IniRead(HudIniFile, "HUD", "Alpha", "없음") "|" IniRead(HudIniFile, "HUD", "X", "") "|" IniRead(HudIniFile, "Session", "CustomerName", ""), "|1|없음|123|홍길동")
FileSetAttrib("+R", HudIniFile)
bad := SettingsWrite(pl)
FileSetAttrib("-R", HudIniFile)
Check("  읽기 전용 파일 -> 쓰기 실패를 이름으로 (확인창 길) / 파일은 그대로", Join(bad, "·") "|" (SettingsSaved("이력셋") == ""), "이력셋·HUD|1")
Clean()

; ---------- 7) 검사 (SettingsCheck - 틀리면 저장하지 않음) ----------
Out("7) SettingsCheck")
ErrsText(st) {
    s := ""
    for e in SettingsCheck(st)
        s .= e.tab ":" e.msg " / "
    return RTrim(s, " /")
}
Check("기본값 -> 틀린 것 없음", "[" ErrsText(DefState()) "]", "[]")
st := DefState()
st.opt["추천대기초"] := "abc", st.opt["같은키간격"] := "5000", st.opt["대기배율"] := "1,5", st.opt["팝업투명도"] := 100
st.opt["처리결과"] := "가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다", st.opt["납부방법줄"] := "a`nb"   ; (0.6.0 사용자 요청 2026-11-07: 기본검색어 칸을 뺌)
Check("숫자·소수·글자 수·한 줄 (탭 번호·이름)", ErrsText(st), "1:선택 팝업 투명도 - 120~255 사이 숫자로 / 2:추천 창 기다림 - 5~120 사이 숫자로 / 2:대기 배율 - 0.5~3.0 사이 숫자로 (예: 1.5) / 2:F3 처리결과 - 30자까지 / 2:같은 F키 두 번 막기 간격 - 0~2000 사이 숫자로 / 6:납부방법 변경 줄 - 한 줄로")
st := DefState()
st.rows["제품매핑"] := [["정수기", "정수기", "1", "1"], ["", "x", "1", "1"], ["정수기", "y", "0", "x"], ["냉장고", "냉장고", "100", "2"]]
Check("제품매핑: 빈 이름·같은 이름·위치 0·글자·100", ErrsText(st), "3:2번째 줄 - 제품군이 비어 있음 / 3:3번째 줄 - 제품군 '정수기'이(가) 1번째 줄과 같음 / 3:3번째 줄 - 제품(중) 위치는 1~99 숫자로 / 3:3번째 줄 - 제품(소) 위치는 1~99 숫자로 / 3:4번째 줄 - 제품(중) 위치는 1~99 숫자로")
st := DefState()
st.rows["제품매핑"] := [], st.rows["증상목록"] := [], st.rows["이력셋"] := []
Check("빈 제품매핑·빈 증상 -> 틀림 / 빈 이력셋은 됨 (F4 팝업 안내 한 줄)", ErrsText(st), "3:제품매핑이 비어 있음 - 한 줄 이상 (비면 F2가 멈춤) / 4:증상이 비어 있음 - 한 줄 이상")
st := DefState()
Loop 7   ; (기본 5개 + 7 = 12개 - 0.6.0 사용자 요청 2026-11-07: 기본 증상 6 -> 5)
    st.rows["증상목록"].Push(["증상" A_Index, ""])
Loop 9
    st.rows["이력셋"].Push([(A_Index == 1) ? " " : "t", "b"])
st.send := { title: "제목`n둘", body: " `n " }
Check("증상 12개·이력셋 13개·빈 제목·발송 제목 두 줄·빈 내용", ErrsText(st), "4:증상은 11개까지 (F1~F11) / 5:이력셋은 12개까지 (F1~F12) / 5:[F5] 제목이 비어 있음 / 6:제목은 한 줄로 / 6:내용이 비어 있음")
st := DefState()
st.send := { title: "제목", body: long long long long long long long }
Check("값 하나 3만 자 넘음 -> 틀림 (발송문구 탭)", ErrsText(st), "6:발송문구 - 글이 너무 김 (한 항목 3만 자까지)")

; ---------- 8) 옛 상태 파일 옮기기 (SettingsMoveOldIni - hud_config.ini -> HK_config.ini, 옛 파일은 그대로) ----------
Out("8) SettingsMoveOldIni")
Clean()
Check("옛 파일도 새 파일도 없음 -> 아무것도 안 함", "[" SettingsMoveOldIni() "]|" FileExist(HudIniFile), "[]|")
IniWrite("X=10`nY=20`nAlpha=150", OldHudIniFile, "HUD")
IniWrite("CustomerName=홍길동`nContractNo=23456789`nTargetChromeHwnd=0", OldHudIniFile, "Session")
IniWrite("File=x.log", OldHudIniFile, "Stop")
IniWrite("Log=0", OldHudIniFile, "Debug")
IniWrite("a=b", OldHudIniFile, "Search")
oldBefore := FileRead(OldHudIniFile, "RAW").Size
note := SettingsMoveOldIni()
Check("옮김: [HUD]·[Session]·[Stop] 통째 + [Debug] Log=0 -> [Option] 로그=끄기 / [Search]는 안 옮김", note, "hud_config.ini -> HK_config.ini 옮겨 담음 (HUD·Session·Stop·Debug) - 옛 파일은 그대로 둠")
Check("  새 파일 값 (한글 그대로)", IniRead(HudIniFile, "HUD", "Alpha", "") "|" IniRead(HudIniFile, "Session", "CustomerName", "") "|" IniRead(HudIniFile, "Stop", "File", "") "|" IniRead(HudIniFile, "Option", "로그", "") "|" IniRead(HudIniFile, "Search", "a", "없음"), "150|홍길동|x.log|끄기|없음")
Check("  옛 파일은 지우지 않고 그대로", FileExist(OldHudIniFile) != "" && FileRead(OldHudIniFile, "RAW").Size == oldBefore, 1)
Check("  두 번째 시작 (새 파일 있음) -> 아무것도 안 함", "[" SettingsMoveOldIni() "]", "[]")
Clean()
if (DllCall("GetACP") == 949) {   ; 옛 파일이 ANSI(CP949)로 저장된 PC 대비 (이 PC 코드 페이지가 949일 때만)
    FileAppend("[Session]`r`nCustomerName=김철수`r`n", OldHudIniFile, "CP949")
    SettingsMoveOldIni()
    Check("  ANSI(CP949) 옛 파일 -> 한글 그대로 옮김", IniRead(HudIniFile, "Session", "CustomerName", ""), "김철수")
    Clean()
} else
    Out("  (이 PC 코드 페이지가 949가 아님 - ANSI 옛 파일 시험 건너뜀)")

; ---------- 9) 작은 순수 함수 ----------
; 0.10.0 단축키 탭 (사용자 2026-11-10 '모든 단축키를 바꿀 수 있게') - 검사·저장 계획·이름
Out("7-k) 0.10.0 단축키 탭 - 검사(탭 8·칸)·저장 계획(바꾼 것만)·이름")
st := DefState()
st.opt["키_F2작업"] := "F1", st.opt["키_팝업9"] := "F9", st.opt["키_비상중지"] := "F9"
ks := SettingsCheck(st), kat := ""
for e in ks
    kat .= e.at.key " "
Check("겹침 -> 저장 안 함 (탭 8·고칠 칸): 기능 키끼리 · 팝업 번호 = 비상 중지", ErrsText(st) "|" Trim(kat), "8:F2 작업 F1 - F1 작업 키와 같음 / 8:팝업 9번 F9 - 비상 중지 키와 같음|키_F2작업 키_팝업9")
st := DefState()
st.opt["키_F2작업"] := "!F4"
Check("막는 키 (Alt+F4) -> 저장 안 함", ErrsText(st), "8:F2 작업 - Alt+F4 = 창 닫기")
st := DefState()
st.opt["키_F2작업"] := "^F2"
Loop 12
    st.opt["키_팝업" A_Index] := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="][A_Index]
Check("옮긴 작업 키·숫자 팝업 번호 키 -> 틀린 것 없음", "[" ErrsText(st) "]", "[]")
op1 := SettingsPlan(st)[1]
Check("  저장 계획: [Option]에 바꾼 단축키만 '키_…=키 글자' (기본과 같은 키는 안 씀)", (op1.HasOwnProp("pairs") && InStr(op1.pairs, "키_F2작업=^F2") && InStr(op1.pairs, "키_팝업1=1") && InStr(op1.pairs, "키_팝업12==") && !InStr(op1.pairs, "키_F1작업")) ? 1 : 0, 1)
Check("  기본 표 -> [Option] 지움 그대로 (0.9.0과 같은 파일)", SettingsPlan(DefState())[1].HasOwnProp("del") ? 1 : 0, 1)
Check("SettingsOptName·SettingsKeySpec: 단축키 이름", SettingsOptName("키_F2작업") "|" SettingsOptName("키_팝업3") "|" SettingsKeySpec("키_비상중지").def, "F2 작업|팝업 3번|Esc")
Check("SettingsKeyModTexts·SettingsKeyBaseTexts (창 등록은 Q · 물결은 ` · 비상 중지는 Esc · 팝업은 숫자·Num)", SettingsKeyModTexts().Length "|" SettingsKeyBaseTexts("REG")[13] "|" SettingsKeyBaseTexts("TILDE")[13] "|" SettingsKeyBaseTexts("STOP")[1] "|" SettingsKeyBaseTexts("P1")[13] "|" SettingsKeyBaseTexts("P1")[34], "7|Q|``|Esc|1|Num0")
r := ParseOptions("키_F2작업 = ^F2`n키_팝업1 = 1`n키_창등록 = ^a")
Check("ParseOptions 단축키: 맞는 키는 그대로 · 고를 수 없는 키는 경고 + 기본 키", r.data["키_F2작업"] "|" r.data["키_팝업1"] "|" r.data["키_창등록"] "|" r.warnings.Length "|" (InStr(r.warnings[1], "키_창등록 값 '^a'은(는) 고를 수 없는 키라 기본값 Alt+Q") ? 1 : 0), "^F2|1|!q|1|1")
; 0.10.0 Shift+F4 재통화 문구 (사용자 2026-11-10 '[재통화] {오늘날자} 고객요청 · 설정에서 바꿀 수 있게')
Out("7-r) 0.10.0 Shift+F4 재통화 문구 - 날짜·붙일 글·빈 문구·저장·읽기")
Check("RecallPasteText: {오늘} = MM/dd (01/05·11/10·12/31) + 줄바꿈 + 이력셋 / 빈 문구·빈칸만 -> 이력셋만"
    , RecallPasteText("[재통화] {오늘} 고객요청", "본문", "20260105") "#" RecallPasteText("{오늘}", "b", "20261110") "#" RecallPasteText("{오늘}", "b", "20261231") "#" RecallPasteText("", "본문") "#" RecallPasteText("  ", "본문")
    , "[재통화] 01/05 고객요청`n본문#11/10`nb#12/31`nb#본문#본문")
st := DefState()
Check("  기본 문구 '[재통화] {오늘} 고객요청' · 기본이면 [Option]에 안 씀 · 이력셋 탭(5)·이름", OptionValue(Map(), "재통화문구") "|" (SettingsPlan(st)[1].HasOwnProp("del") ? 1 : 0) "|" SettingsOptTab("재통화문구") "|" SettingsOptName("재통화문구"), "[재통화] {오늘} 고객요청|1|5|재통화 문구")
Clean()
st.opt["재통화문구"] := ""
op1 := SettingsPlan(st)[1]
bad := SettingsWrite(SettingsPlan(st))
rd := ParseOptions(SettingsOptionText()).data
Check("  비운 문구 -> '재통화문구=' 저장 · 다시 읽어도 빈 값 (Shift+F4 = 이력셋만)", (op1.HasOwnProp("pairs") && InStr(op1.pairs, "재통화문구=") ? 1 : 0) "|" bad.Length "|[" (rd.Has("재통화문구") ? rd["재통화문구"] : "없음") "]", "1|0|[]")
st.opt["재통화문구"] := "[재통화] {오늘} 고객요청 - 지난 상담 뒤 다시 연락 · 처리 결과 확인 · 다음 안내 날짜 정함 (재통화)"
Check("  60자 넘음 -> 저장 안 함 (이력셋 탭)", ErrsText(st), "5:재통화 문구 - 60자까지")
; 셋째 점검 sf-6 ⑤: 따옴표·|·\·=·세미콜론·%·앞뒤 빈칸이 든 문구 -> HK_config.ini에 쓰고 다시 읽어도 같은 글 (앞뒤 빈칸은 지움 - ParseOptions)
rbad := ""
for v in ["[재통화] `"따옴표`" {오늘}", "가|나|다", "C:\경로\a.txt", "끝 \", "  앞뒤 빈칸  ", "a = b = c", "{오늘}" Chr(32) Chr(59) " 세미콜론", "%A_Now% 글자", "[재통화] {오늘} {고객명}"] {
    Clean()
    st.opt["재통화문구"] := v
    bad := SettingsWrite(SettingsPlan(st))
    rv := ParseOptions(SettingsOptionText()).data
    got := rv.Has("재통화문구") ? rv["재통화문구"] : "(없음)"
    if (bad.Length || got !== Trim(v))
        rbad .= "[" v "]->[" got "] "
}
Check("  문구 저장·읽기 왕복 (따옴표·|·\·=·세미콜론·%·앞뒤 빈칸 9가지)", "[" Trim(rbad) "]", "[]")
Clean()
; 점검 set-4 ③: ini 왕복 - [저장] 계획을 HK_config.ini에 쓰고 다시 읽어(SettingsOptionText -> ParseOptions -> KeysFromOpt) 같은 표
Clean()
st := DefState(), want := KeysDefaultBind()
for kv in [["키_F2작업", "J2", "^F2"], ["키_ShiftF1", "SF1", "!+F9"], ["키_물결", "TILDE", "^SC029"], ["키_비상중지", "STOP", "^F10"], ["키_창등록", "REG", "^q"], ["키_팝업11", "P11", "-"], ["키_팝업12", "P12", "="], ["키_팝업1", "P1", "Numpad1"]]
    st.opt[kv[1]] := kv[3], want[kv[2]] := kv[3]
Check("  (왕복 시험 표 검사 통과)", "[" ErrsText(st) "]", "[]")
bad := SettingsWrite(SettingsPlan(st))
rb := KeysFromOpt(ParseOptions(SettingsOptionText()).data), rdiff := ""
for id in KeyIds()
    if (rb[id] != want[id])
        rdiff .= id ":" rb[id] "≠" want[id] " "
Check("ini 왕복: 바꾼 단축키(보조키·`·-·=·Num1)가 쓰고 다시 읽어도 같음 / 쓰기 실패 없음", bad.Length "|[" Trim(rdiff) "]|" KeyTbl.badOpt, "0|[]|")
Clean()
KeysSet(KeysDefaultBind())
Out("9) 창 자리·탭·이름")
XY(a) => a[1] "," a[2]
Check("SettingsWinPos: 1920x1040 가운데 / 영역보다 큼 -> 왼쪽 위 / 보조 모니터", XY(SettingsWinPos(880, 622, 0, 0, 1920, 1040)) " " XY(SettingsWinPos(2000, 1200, 0, 0, 1920, 1040)) " " XY(SettingsWinPos(880, 622, -1920, 0, 0, 1040)), "520,209 0,0 -1400,209")
Check("SettingsOptTab·SettingsTabName", SettingsOptTab("팝업투명도") SettingsOptTab("납부방법줄") SettingsOptTab("상담사") SettingsOptTab("키_F1작업") "|" SettingsTabName(7) "|" SettingsTabName(8) "|" SettingsTabName(9), "1628|창 등록|단축키|구간")   ; (0.10.0: 8번째 단축키 탭 / 0.15.0: 9번째 구간 탭)

; ---------- 10) 0.6.0 점검 고침 (w4iba53q8) ----------
Out("10) 점검 고침")
; v60-a1·l5: 큰 구역 (구역 통째 읽기는 약 6만 5천 자를 넘으면 빈 값 - 키 하나씩 읽어 됨)
Clean()
big := ""
Loop 2000
    big .= "가나다라마바사아자" A_Index   ; 약 2만 자
st := DefState()
st.rows["이력셋"] := [["하나", big], ["둘", big], ["셋", big], ["넷", big]]
Check("v60-a1 큰 이력셋 (4 x 약 2만 자 = 구역 약 8만 자) -> 검사 통과", "[" ErrsText(st) "]", "[]")
bad := SettingsWrite(SettingsPlan(st))
sv := SettingsSaved("이력셋")
Check("  쓰기 실패 없음 · 다시 읽기 4개·내용 그대로 (구역 통째 읽기는 약 6만 5천 자에서 잘림 - 그래서 키 하나씩)", Join(bad) "|" (IsObject(sv) ? sv.Length : 0) "|" (IsObject(sv) && sv[4][2] == big) "|" (SecLen("History") < 65536), "|4|1|1")
bad := SettingsWrite(SettingsPlan(DefState()))
Check("  큰 구역 지움(기본값) -> 실패 없음·고친 값 없음", Join(bad) "|" (SettingsSaved("이력셋") == ""), "|1")
; v60-x1: 파일이 없을 때 지우기만 있는 저장 -> 파일을 만들지 않음 (0바이트 파일 -> 뒤 IniWrite가 ANSI로 쓰던 길) / 처음 쓰기는 UTF-16
Clean()
bad := SettingsWrite(SettingsPlan(DefState()))
Check("v60-x1 파일 없음 + 모두 기본값 저장 -> 파일 안 만듦·실패 없음", "[" FileExist(HudIniFile) "]|" Join(bad), "[]|")
st := DefState(), st.send := { title: "제목 ✅ • –", body: "본문" }
bad := SettingsWrite(SettingsPlan(st))
raw := FileRead(HudIniFile, "RAW")
Check("  그 뒤 첫 쓰기 -> UTF-16 (FF FE)·CP949 밖 글자 그대로", Format("{:02X}{:02X}", NumGet(raw, 0, "UChar"), NumGet(raw, 1, "UChar")) "|" SettingsSaved("발송문구").title "|" Join(bad), "FFFE|제목 ✅ • –|")
Clean()
; v60-g1: 소수 칸 글 / 고급 칸 표시
Check("v60-g1 SettingsDecText: 1.0·1.1·1.25·2.5·0.5·3.0·10", SettingsDecText(1.0) " " SettingsDecText(Float("1.1")) " " SettingsDecText(1.25) " " SettingsDecText(2.5) " " SettingsDecText(0.5) " " SettingsDecText(3.0) " " SettingsDecText(10), "1 1.1 1.25 2.5 0.5 3 10")
st := DefState(), st.opt["대기배율"] := SettingsDecText(Float("1.1"))
Check("  Float 1.1을 칸 글로 -> 검사 통과 (예전 '1.1000000000000001'은 걸림)", "[" ErrsText(st) "]", "[]")
st.opt["대기배율"] := "9", st.opt["추천대기초"] := "999"
advs := ""
for e in SettingsCheck(st)
    advs .= e.adv ? "1" : "0"
Check("  검사 결과 고급 칸 표시: 추천대기초(보이는 칸) 0 · 대기배율(고급) 1", advs, "01")
Check("  SettingsOptAdv: 대기배율·재확인초·로그보관일 고급 / 상담사·추천대기초 아님", SettingsOptAdv("대기배율") SettingsOptAdv("재확인초") SettingsOptAdv("로그보관일") SettingsOptAdv("상담사") SettingsOptAdv("추천대기초"), "11100")
; v60-a4: 옮기기 실패 구역은 로그 줄에 이름
keepCfg := HudIniFile
HudIniFile := A_ScriptDir "\없는_폴더_t12\HK_config.ini"
IniWrite("X=1", OldHudIniFile, "HUD"), IniWrite("CustomerName=a", OldHudIniFile, "Session")
note := SettingsMoveOldIni()
HudIniFile := keepCfg
Check("v60-a4 옮기기 실패 -> '옮기지 못함 (구역)' (다시 시도는 안 함)", note, "hud_config.ini -> HK_config.ini 옮겨 담음 (없음) · 옮기지 못함 (HUD·Session) - 옛 파일은 그대로 둠")
Clean()
; 창이 있어야 하는 고침 (실행 파일 글로 확인 - 창을 띄우지 않음)
src := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8")
Body(head) {
    global src
    i := InStr(src, "`n" head)
    return i ? SubStr(src, i, InStr(src, "`n}", , i) - i) : ""
}
sv := Body("SettingsSave(ctl := 0, info := 0, keep := false) {"), ls := Body("SettingsLvSelect("), td := Body("SettingsTabDefault(*) {"), mb := Body("SettingsMsg("), cl := Body("SettingsClose("), rt := Body("SettingsRegTick() {"), f3 := Body("F3Run(st, includePaymentChange")
Check("v60-g2 [저장]: 남은 선입력도 '작업 중' / 팝업이 떠 있으면 '⚠️ 팝업이 떠 있음 - 닫은 뒤 저장' (검사보다 먼저)", (InStr(sv, "KeyQ.starting > 0 || KeyQ.list.Length) {") && InStr(sv, "if (PopupManager.IsOpen) {") && InStr(sv, "HudTip(`"⚠️ 팝업이 떠 있음 - 닫은 뒤 저장`", 1500)") < InStr(sv, "SettingsCheck(st)")) ? 1 : 0, 1)
Check("  v60-g1 [저장]: 틀린 칸이 고급이면 펼침", (InStr(sv, "if (e.adv && !SetWin.advOn) {") && InStr(sv, "SettingsAdvToggle()")) ? 1 : 0, 1)
Check("0.16.0 [적용]: [저장]과 같은 길(SettingsSave) · 창은 닫지 않고 지금 값을 '연 때'로 · 안내는 설정 창 안내 줄 · 단추 x568 (Alt+A)"
    , (InStr(src, "SettingsApply(*) => SettingsSave(0, 0, true)") && !InStr(src, "SetWin.keep :=")   ; (0.17.0 점검: 공유 깃발 대신 인자)
    && InStr(sv, "if (keep) {") && InStr(sv, "SetWin.open := SettingsSig(st)")   ; (0.17.0 점검: [취소]와 같은 칸 글 기준)
    && InStr(sv, "} else`n        SettingsClose(false)")
    && InStr(sv, "SettingsNote((kn != `"`") ? `"⚠️ 설정 적용`" kn : `"✅ 설정 적용 - 바로 반영`"")
    && InStr(src, "g.Add(`"Button`", `"x568 y520 w96 h30`", `"적용(&A)`").OnEvent(`"Click`", SettingsApply)")) ? 1 : 0, 1)
Check("v60-g3 표 선택 풀림도 아래 칸 맞춤 (selected를 보지 않음)", (InStr(ls, "if (SetWin.filling || !SetWin.le.Has(sec))") && !InStr(ls, "!selected")) ? 1 : 0, 1)
Check("v60-g4 SettingsMsg는 들어올 때 IsConfirming으로 되돌림", (InStr(mb, "was := IsConfirming") && InStr(mb, "finally IsConfirming := was")) ? 1 : 0, 1)
Check("v60-g5 동작 탭 기본값은 상담사 칸을 건드리지 않음", InStr(td, "if (SettingsOptTab(s.key) == 2 && s.key != `"상담사`")") ? 1 : 0, 1)
Check("v60-x3 [취소] 되돌림에 HUD 자리 (옮겨졌으면 WinMove + 자리 저장)", (InStr(cl, "WinMove(h.x, h.y, , , HudGui.Hwnd)") && InStr(cl, "SaveHudPosition()") && InStr(src, "SetWin.hud0 := SettingsHudNow()")) ? 1 : 0, 1)
Check("v60-x4 [다시 등록]: 작업·팝업 끝 직후 앞 창은 건너뜀 / 다른 역할 창은 등록 안 함", (InStr(rt, "r.busy := false, r.skip := act") && InStr(rt, "hwnd == r.skip") && InStr(rt, "if (other && hwnd == other) {") && InStr(rt, "r.skip := hwnd") < InStr(rt, "RegisterLockedWindow(hwnd, r.kind)")) ? 1 : 0, 1)
Check("v60-l1 상담사 빈칸 F3 멈춤은 안내창 + 할 일 글", (InStr(f3, "r.box := true, r.todo := `"물결 메뉴 [F9] 설정 창 > 동작 탭 > 상담사 이름에 넣어 주세요`"") && InStr(src, "box: OptGet(out, `"box`", false), boxTitle: `"알림`"")) ? 1 : 0, 1)
Check("v60-x1 시작 [Stop] 지우기는 읽은 것이 있을 때만 / 가장자리 끌기 100%도 파일이 있을 때만", (InStr(src, "if (stopFile != `"`")   `;@실사용 빼기") && InStr(src, "if FileExist(HudIniFile)   `; 0.6.0 점검 v60-x1")) ? 1 : 0, 1)
Check("v60-a2·x6 안내·로그 글 (예전 '[옵션]' 출처 없음)", (InStr(src, "항목 못 찾음 - 물결(~) 메뉴 [F9] 설정 창 동작 탭 'F3 처리결과' 이름 확인") && !InStr(src, "[옵션] 처리결과 이름 확인") && !InStr(src, "`"[옵션] `" HudAlpha") && InStr(src, "(설정 창 동작 탭 F3 처리결과 비어 있음)")) ? 1 : 0, 1)

SecLen(sec) {   ; 구역 통째 읽기 글 길이 (오류면 -1)
    global HudIniFile
    try return StrLen(IniRead(HudIniFile, sec))
    return -1
}

; ---------- 11) 0.6.0 확인 점검 z60-f2: 창이 있어야 하는 설정 창 갈래를 실제 블록으로 (t12m_blocks - 창·타이머·확인창 가짜, 창을 띄우지 않음) ----------
Out("11) 설정 창 갈래 실제 블록 (가짜 창)")
; x4: [다시 등록] - 작업·팝업 끝 직후 앞 창은 건너뜀 -> 앞 창이 바뀌면 풀림 -> 직접 누른 창 등록 / 다른 역할 창은 툴팁만
SetWin.gui := { Hwnd: 999 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, MAct := 999, MChrome := Map(111, 1, 222, 1), Regs := [], Tips12 := []
SettingsRegStart("softphone")
SettingsRegTick()
IsMacroRunning := true
SettingsRegTick()
b1 := SetWin.reg.busy
IsMacroRunning := false, MAct := 111   ; 작업이 끝나며 HK가 크롬 111을 앞으로 가져옴
SettingsRegTick()
s1 := SetWin.reg.skip "|" Regs.Length
SettingsRegTick()
s2 := Regs.Length
MAct := 999
SettingsRegTick()
s3 := SetWin.reg.skip
MAct := 111                           ; 사용자가 직접 111을 누름
SettingsRegTick()
Check("x4 작업 중 busy -> 끝난 첫 순간 앞 창 111은 건너뜀(skip) -> 그대로면 계속 건너뜀 -> 다른 창으로 바뀌면 풀림 -> 직접 누르면 등록·기다림 끝 (0.9.0 점검 docs-5: 실제 RegisterLockedWindow - 저장 때 상담·소프트폰·CSMS 번호)", b1 "|" s1 "|" s2 "|" s3 "|" Join(Regs) "|" (SetWin.reg == ""), "1|111|0|0|0|m0 s111 c0|1")
TargetChromeHwnd := 222, Regs := [], Tips12 := []
SettingsRegStart("softphone")
MAct := 222
SettingsRegTick()
Check("  다른 역할(메인)로 등록된 222 -> 등록 안 함·툴팁 'Alt+Q' (확인 점검 z60-r3 글)·skip", Regs.Length "|" (Tips12.Length ? Tips12[Tips12.Length] : "") "|" SetWin.reg.skip, "0|⚠️ 이 창은 이미 메인 상담창으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q|222")
SetWin.reg.tick := A_TickCount - 31000
SettingsRegTick()
Check("  30초 지남 -> 기다림 끝·툴팁", (SetWin.reg == "") "|" Tips12[Tips12.Length], "1|❌ 등록 안 함 (30초 지남)")   ; (0.6.0 UI/UX 툴팁 기호: 취소·끝 ❌)
; r2: 설정 창 [다시 등록]을 기다리는 동안 시작 창 등록 안내는 쉼 (등록 팝업 안 띄움)
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, LockMenus := []   ; (0.9.0: x4가 실제 RegisterLockedWindow로 111을 소프트폰에 넣음 - 비움)
SettingsRegStart("main")
MAct := 111
RegGuideTick()
r2a := LockMenus.Length
SetWin.reg := ""
RegGuideTick()
Check("r2 [다시 등록] 기다리는 동안 시작 등록 안내는 팝업 안 띄움 / 기다림이 끝나면 지금처럼 띄움", r2a "|" Join(LockMenus), "0|111")
; g4: 설정 창 확인창 - 끝나면 IsConfirming을 들어올 때 값으로
MsgConf := ""
IsConfirming := true
SettingsMsg("확인?")
g4a := MsgConf "|" IsConfirming
IsConfirming := false
SettingsMsg("확인?")
Check("g4 SettingsMsg: 들어올 때 참 -> 그동안 참·끝나도 참 / 거짓 -> 그동안 참·끝나면 거짓", g4a " / " MsgConf "|" IsConfirming, "1|1 / 1|0")
; x3·f1·r1: [취소] - 미리 보기가 옮긴 HUD 자리는 되돌림 / 설정 창이 열린 동안 손으로 끌어 놓은 자리는 남음
HudGui := { Hwnd: 77 }, HudAlpha := 225, HudSeq := []
OpenWin() {
    global
    SetWin.gui := { Hwnd: 999, Destroy: (*) => 0 }, SetWin.c := Map(), SetWin.hud0 := { alpha: 225, font: 14, pct: 100, x: 500, y: 300 }, SetWin.prev := 0, HudSeq := []
}
OpenWin(), MHud := [500, 250]   ; 미리 보기(글자 키움)가 HudKeepOnScreen으로 위로 옮김
SettingsClose(true)
x3a := MHud[1] "," MHud[2] "|" Join(HudSeq, " ")
OpenWin(), MHud := [500, 300]
SettingsClose(true)
x3b := Join(HudSeq, " ")
OpenWin(), MHud := [800, 100]   ; 사용자가 HUD를 끌어 놓음 (WM_EXITSIZEMOVE)
OnHudExitSizeMove(0, 0, 0x232, 77)
f1a := SetWin.hud0.x "," SetWin.hud0.y
SettingsClose(true)
x3c := MHud[1] "," MHud[2] "|" Join(HudSeq, " ")
OpenWin(), MHud := [500, 250]
SettingsClose(false)
x3d := Join(HudSeq, " ")
Check("x3 미리 보기가 옮긴 자리 -> [취소]가 연 때 자리로 옮기고 저장", x3a, "500,300|Size 14,100 Move 500,300 Save 500,300")
Check("  자리가 그대로 -> 옮기지 않음 / [저장] 뒤 닫기(되돌리지 않음) -> 아무것도 안 함", x3b " / [" x3d "]", "Size 14,100 / []")
Check("z60-f1·r1 설정 창이 열린 동안 손으로 끌어 놓음 -> 되돌릴 자리를 놓은 자리로 -> [취소]가 그 자리를 그대로 둠", f1a "|" x3c, "800,100|800,100|Save 800,100 Size 14,100")
HudGui := "", SetWin.gui := "", SetWin.hud0 := ""
OnHudExitSizeMove(0, 0, 0x232, 77)
Check("  HUD 없음 -> 아무것도 안 함", "[" Join(HudSeq, " ") "]", "[]")
; g3: 표 선택이 풀리면 아래 칸을 비우고 끔
class FakeLv {
    __New(rows) => (this.rows := rows, this.sel := 0)
    GetNext(start := 0) => this.sel
    GetText(r, c) => this.rows[r][c]
}
e1 := { Value: "", Enabled: true }, e2 := { Value: "", Enabled: true }
lvp := FakeLv([["F1", "정수기", "정수기"], ["F2", "냉장고", "냉장고"]])   ; (0.6.0 UI/UX S2: 맨 앞 번호 열 - 데이터 칸은 2번째 열부터)
SetWin.le := Map("증상목록", { sec: "증상목록", lv: lvp, eds: [e1, e2], n: 2, max: 11 }), SetWin.filling := false
lvp.sel := 2
SettingsLvSelect("증상목록", lvp, 2, true)
g3a := e1.Value "|" e2.Value "|" e1.Enabled
lvp.sel := 0
SettingsLvSelect("증상목록", lvp, 2, false)
Check("g3 줄 고름 -> 아래 칸 채우고 켬 / 선택 풀림 -> 칸 비우고 끔", g3a " / [" e1.Value "]|" e1.Enabled e2.Enabled, "냉장고|냉장고|1 / []|00")
SetWin.le := Map()

; ---------- 12) 0.6.0 UI/UX 사용자 선택 (2026-11-07) - 설정 창 S1·S2·S4·S9·S12 (가짜 표·칸 - 창을 띄우지 않음) ----------
Out("12) 설정 창 UI/UX (번호 열·개수·지우기 묻기·오류 칸·진하기)")
global FocusLog := []
FakeSendMessage(msg, wp := 0, lp := 0, ctl := "", *) {
    global FocusLog
    if (msg == 0x00B1)
        FocusLog.Push((IsObject(ctl) && ctl.HasOwnProp("name") ? ctl.name : "?") ":SEL")
    return 0
}
class FakeLv2 {   ; ListView 흉내 - 줄 [열1, 열2 …] / 고른 줄 하나 (Modify 'Select'·'-Select'·'ColN')
    __New() => (this.rows := [], this.sel := 0)
    GetCount() => this.rows.Length
    GetNext(start := 0) => this.sel
    GetText(r, c) => this.rows[r][c]
    Add(opt := "", cols*) {
        r := []
        for v in cols
            r.Push(String(v))
        this.rows.Push(r)
        return this.rows.Length
    }
    Delete(r := 0) {
        if (r == 0) {
            this.rows := [], this.sel := 0
            return
        }
        this.rows.RemoveAt(r)
        this.sel := (this.sel == r) ? 0 : (this.sel > r) ? this.sel - 1 : this.sel
    }
    Modify(r, opt := "", cols*) {
        if InStr(opt, "-Select")
            this.sel := 0
        else if InStr(opt, "Select")
            this.sel := r
        if (r < 1 || !cols.Length)
            return
        start := RegExMatch(opt, "i)Col(\d+)", &m) ? Integer(m[1]) : 1
        for i, v in cols
            this.rows[r][start + i - 1] := String(v)
    }
}
class FakeEd {   ; 편집 칸 흉내 (Focus는 FocusLog에 이름)
    __New(name) => (this.name := name, this.Value := "", this.Enabled := true)
    Focus() {
        global FocusLog
        FocusLog.Push(this.name)
    }
}
KeysOf(lv) {   ; 표 맨 앞 번호 열
    s := ""
    for r in lv.rows
        s .= (A_Index > 1 ? "," : "") r[1]
    return s
}
RowsText(rows) {   ; 줄 배열 -> '칸,칸/칸,칸'
    s := ""
    for r in rows
        s .= (A_Index > 1 ? "/" : "") Join(r, ",")
    return s
}
; 순수 함수
Check("S2 SettingsLvKey: 증상 F키 / 제품매핑 번호", SettingsLvKey("증상목록", 3) "|" SettingsLvKey("제품매핑", 12), "F3|12")
Check("S2 SettingsCountText: 제품매핑 고른 줄·전체 / 고른 줄 없음 / 증상·이력셋 'n개 / 최대 k개'", SettingsCountText("제품매핑", 3, 31, 300) "|" SettingsCountText("제품매핑", 0, 31, 300) "|" SettingsCountText("증상목록", 2, 5, 11) "|" SettingsCountText("이력셋", 1, 4, 12), "고른 줄 3 / 전체 31|전체 31줄|5개 / 최대 11개|4개 / 최대 12개")
Check("S4 SettingsRowBlank: 새 제품매핑 줄(위치 1·1)은 빈 줄 / 이름 있음 / 증상 빈 줄 / 검색어만", SettingsRowBlank(["", " ", "1", "1"], 4) SettingsRowBlank(["정수기", "", "1", "1"], 4) SettingsRowBlank(["", ""], 2) SettingsRowBlank(["", "x"], 2), "1010")
Check("0.24.0 SettingsSlideTail: 투명도 225·255·60 진하기 % / 너비 % / 글자 크기 없음 / 글자 값", SettingsSlideTail("alpha", 225) "|" SettingsSlideTail("o_팝업투명도", 255) "|" SettingsSlideTail("alpha", 60) "|" SettingsSlideTail("pct", 120) "|" SettingsSlideTail("font", 14) "|" SettingsSlideTail("alpha", "x"), "진하기 88%|진하기 100%|진하기 24%|%||")
Check("0.24.0 SettingsSlideRange: 슬라이더 Range와 같음", SettingsSlideRange("alpha")[1] "-" SettingsSlideRange("alpha")[2] " " SettingsSlideRange("font")[1] "-" SettingsSlideRange("font")[2] " " SettingsSlideRange("pct")[1] "-" SettingsSlideRange("pct")[2] " " SettingsSlideRange("o_팝업투명도")[1] "-" SettingsSlideRange("o_팝업투명도")[2], "60-255 8-24 70-200 120-255")
; S1 검사 오류의 고칠 칸
st := DefState()
st.opt["추천대기초"] := "abc", st.opt["납부방법줄"] := "a`nb"
st.rows["제품매핑"] := [["정수기", "정수기", "1", "1"], ["", "x", "1", "1"], ["냉장고", "냉장고", "0", "2"]]
st.rows["이력셋"] := [["a", "b"], [" ", "c"]]
st.send := { title: "", body: "본문" }
errs := SettingsCheck(st), ats := ""
for e in errs
    ats .= e.tab ":" (IsObject(e.at) ? e.at.kind "=" ((e.at.kind == "opt") ? e.at.key : (e.at.kind == "row") ? e.at.sec "," e.at.row "," e.at.col : e.at.i) : "0") " "
Check("S1 검사 오류마다 고칠 칸 (옵션 키·표 줄·칸·이력셋·발송 항목 - 납부방법 줄은 발송 3번째)", Trim(ats), "2:opt=추천대기초 6:send=3 3:row=제품매핑,2,1 3:row=제품매핑,3,3 5:hist=2 6:send=1")
Check("  S1 아래 줄 빨간 글 '⚠ 저장 안 함 n건: [탭] 첫 오류' (56자까지) / 오류 없으면 빈 글", SettingsErrLine(errs) "|" SettingsErrLine([]), "⚠ 저장 안 함 6건: [동작] 추천 창 기다림 - 5~120 사이 숫자로|")
st2 := DefState(), st2.rows["제품매핑"] := []
Check("  탭만 있는 오류(빈 제품매핑)는 고칠 칸 0", IsObject(SettingsCheck(st2)[1].at) ? 1 : 0, 0)
; S2 제품매핑 표 (번호 열 + 데이터 칸 4개) - Lv 함수 여섯 곳
SetWin.gui := { Hwnd: 999 }, SetWin.filling := false, MRet := "Yes", Tips12 := []
edP := [FakeEd("p1"), FakeEd("p2"), FakeEd("p3"), FakeEd("p4")], lvP := FakeLv2(), cntP := { Value: "" }
leP := { sec: "제품매핑", lv: lvP, eds: edP, n: 4, max: 300, cnt: cntP }
SetWin.le := Map("제품매핑", leP)
SettingsLvFill(leP, [["정수기", "정수기", "1", "1"], ["무선청소기", "청소기", "2", "3"], ["냉장고", "", "1", "2"]])
Check("S2 채우기: 번호 열 1·2·3 / SettingsLvRows는 데이터 칸만 그대로 / 아래 칸 = 1번째 줄 / 개수 글", KeysOf(lvP) "|" RowsText(SettingsLvRows(leP)) "|" edP[1].Value "," edP[2].Value "," edP[3].Value "," edP[4].Value "|" cntP.Value
    , "1,2,3|정수기,정수기,1,1/무선청소기,청소기,2,3/냉장고,,1,2|정수기,정수기,1,1|고른 줄 1 / 전체 3")
lvP.sel := 2
SettingsLvSelect("제품매핑", lvP, 2, true)
SettingsLvChange("제품매핑", 2, { Value: "무선" })
Check("  줄 고름 -> 아래 칸 2번째 줄 / 검색단어 칸 고침 -> 그 줄 검색단어만 (번호 열 그대로)", edP[1].Value "," edP[2].Value "|" RowsText(SettingsLvRows(leP)) "|" KeysOf(lvP) "|" cntP.Value
    , "무선청소기,청소기|정수기,정수기,1,1/무선청소기,무선,2,3/냉장고,,1,2|1,2,3|고른 줄 2 / 전체 3")
SettingsLvMove("제품매핑", -1)
Check("  위로 옮김 -> 데이터 칸만 바뀌고 번호 열 1·2·3 그대로 / 고른 줄 1", RowsText(SettingsLvRows(leP)) "|" KeysOf(lvP) "|" lvP.sel, "무선청소기,무선,2,3/정수기,정수기,1,1/냉장고,,1,2|1,2,3|1")
SettingsLvAdd("제품매핑")
Check("  새 줄 -> 번호 4 · 데이터 빈칸·위치 1·1 / 고른 줄 4", KeysOf(lvP) "|" Join(lvP.rows[4], ",") "|" cntP.Value, "1,2,3,4|4,,,1,1|고른 줄 4 / 전체 4")
MsgConf := ""
SettingsLvDel("제품매핑")
Check("S4 빈 새 줄 지우기 -> 묻지 않고 지움 · 번호 다시", "[" MsgConf "]|" KeysOf(lvP), "[]|1,2,3")
lvP.sel := 2, MRet := "No", MsgConf := ""
SettingsLvDel("제품매핑")
c1 := MsgConf "|" lvP.GetCount()
MRet := "Yes"
SettingsLvDel("제품매핑")
Check("  글이 있는 줄 -> 확인창 (아니요 = 그대로 / 예 = 지움·아래 줄 번호 당김)", c1 " / " lvP.GetCount() "|" KeysOf(lvP) "|" RowsText(SettingsLvRows(leP)), "1|3 / 2|1,2|무선청소기,무선,2,3/냉장고,,1,2")
; 저장 왕복 (검증 의견: 열이 하나라도 밀리면 값이 한 칸씩 어긋나 저장됨)
SettingsLvFill(leP, SettingsDefault("제품매핑"))
st := DefState(), st.rows["제품매핑"] := SettingsLvRows(leP)
Check("S2 왕복: 기본 31줄을 표에 넣고 다시 읽음 -> 기본값과 같음 (저장 계획 Product 지움)", (KeysOf(lvP) == "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31") "|" (InStr(PlanText(SettingsPlan(st)), "Product:지움") ? 1 : 0), "1|1")
def5 := SettingsDefault("제품매핑")[5], def6 := SettingsDefault("제품매핑")[6]
lvP.sel := 5
SettingsLvChange("제품매핑", 2, { Value: "바꾼검색" }), SettingsLvChange("제품매핑", 4, { Value: "7" })
st.rows["제품매핑"] := SettingsLvRows(leP)
Clean()
bad := SettingsWrite(SettingsPlan(st))
cur := SettingsCurrent("제품매핑")
Check("  5번째 줄 검색단어·제품(소) 고침 -> 저장 -> 다시 읽기: 그 두 칸만 바뀜 (다른 칸·다른 줄 그대로)", Join(bad) "|" cur.Length "|" Join(cur[5], ",") "|" (Join(cur[6], ",") == Join(def6, ","))
    , "|31|" def5[1] ",바꾼검색," def5[3] ",7|1")
Clean()
; 증상 표 (F키 열 · 한도에서 [새 줄]은 끄지 않고 툴팁)
edS := [FakeEd("s1"), FakeEd("s2")], lvS := FakeLv2(), cntS := { Value: "" }
leS := { sec: "증상목록", lv: lvS, eds: edS, n: 2, max: 11, cnt: cntS }
SetWin.le["증상목록"] := leS
SettingsLvFill(leS, [["두수 불량", "두수"], ["소음", ""]])
SettingsLvAdd("증상목록")
Check("S2 증상: F키 열 F1·F2·F3(새 줄) / 개수 'n개 / 최대 11개' / 새 줄 데이터 빈칸", KeysOf(lvS) "|" cntS.Value "|" RowsText(SettingsLvRows(leS)), "F1,F2,F3|3개 / 최대 11개|두수 불량,두수/소음,/,")
full := []
Loop 11
    full.Push(["증상" A_Index, ""])
SettingsLvFill(leS, full)
Tips12 := []
SettingsLvAdd("증상목록")
Check("  11개에서 [새 줄] -> 더하지 않고 툴팁 그대로 (버튼은 끄지 않음 - 검증 반대 의견)", lvS.GetCount() "|" (Tips12.Length ? Tips12[1] : "") "|" KeysOf(lvS) , "11|⚠️ 증상은 11개까지 (F1~F11)|F1,F2,F3,F4,F5,F6,F7,F8,F9,F10,F11")
; 이력셋: S12 새 항목 제목 전체 선택 · S4 지우기 묻기 · S2 개수
hLv := FakeLv2(), hT := FakeEd("h_title"), hB := FakeEd("h_body"), hC := { Value: "" }
SetWin.c := Map("h_lv", hLv, "h_title", hT, "h_body", hB, "h_cnt", hC)
SetWin.hist := [["해지 안내", "본문"]], SetWin.histSel := 1, FocusLog := []
SettingsHistAdd()
Check("S12 [새 항목] -> 제목 '새 이력셋'에 커서 + 글 전체 선택 / S2 '2개 / 최대 12개'", hT.Value "|" Join(FocusLog, " ") "|" hC.Value "|" Join(hLv.rows[2], ","), "새 이력셋|h_title h_title:SEL|2개 / 최대 12개|[F2] 새 이력셋")
MsgConf := ""
SettingsHistDel()
h1 := "[" MsgConf "]|" SetWin.hist.Length
SetWin.histSel := 1, MRet := "No", MsgConf := ""
SettingsHistDel()
h2 := MsgConf "|" SetWin.hist.Length
MRet := "Yes"
SettingsHistDel()
Check("S4 이력셋 지우기: 빈 새 항목은 묻지 않음 / 글 있는 항목은 확인창 (아니요 = 그대로 / 예 = 지움)", h1 " / " h2 " / " SetWin.hist.Length "|" hC.Value, "[]|1 / 1|1 / 0|0개 / 최대 12개")
; S4 [이 탭 기본값으로] 묻기 (아니요 = 그대로)
SetWin.c := Map("tab", { Value: 3 })
SettingsLvFill(leP, [["가", "", "1", "1"]])
MRet := "No", MsgConf := "", Tips12 := []
SettingsTabDefault()
d1 := MsgConf "|" lvP.GetCount() "|" Tips12.Length
MRet := "Yes"
SettingsTabDefault()
Check("S4 [이 탭 기본값으로] 확인창 (아니요 = 그대로 / 예 = 기본 31줄·툴팁)", d1 " / " lvP.GetCount() "|" (Tips12.Length ? Tips12[Tips12.Length] : ""), "1|1|0 / 31|ℹ️ [제품매핑] 탭을 기본값으로 - [저장]해야 남음")
; S1 오류 칸으로 (확인창을 닫은 뒤 SettingsGoErr)
oEd := FakeEd("o_추천대기초"), sLv := FakeLv2(), sEd := FakeEd("s_edit"), sLb := { Value: "" }
Loop 3
    sLv.Add(, "항목" A_Index)
SetWin.c := Map("o_추천대기초", oEd, "h_lv", hLv, "h_title", hT, "h_body", hB, "h_cnt", hC, "s_lv", sLv, "s_edit", sEd, "s_label", sLb)
SetWin.hist := [["하나", "1"], ["둘", "2"]], SetWin.histSel := 1
SetWin.send := { title: "제목글", body: "내용글", pay: "납부글" }, SetWin.sendSel := 1
SettingsLvFill(leP, [["정수기", "정수기", "1", "1"], ["냉장고", "냉장고", "0", "2"]])
FocusLog := []
SettingsGoErr({ at: { kind: "opt", key: "추천대기초" } })
SettingsGoErr({ at: { kind: "row", sec: "제품매핑", row: 2, col: 3 } })
g1 := lvP.sel "|" edP[3].Value
SettingsGoErr({ at: { kind: "hist", i: 2 } })
g2 := SetWin.histSel "|" hT.Value
SettingsGoErr({ at: { kind: "send", i: 2 } })
SettingsGoErr({ at: 0 })
SettingsGoErr({ at: { kind: "row", sec: "제품매핑", row: 9, col: 1 } })   ; 없는 줄 -> 아무것도 안 함
Check("S1 오류 칸으로: 옵션 칸 전체 선택 / 표 2번째 줄 골라 제품(중) 칸 전체 선택 / 이력셋 [F2] 제목 / 발송 내용 칸(선택 없음) / 칸 없음·없는 줄은 그대로"
    , Join(FocusLog, " ") " | " g1 " | " g2 " | " SetWin.sendSel "|" sEd.Value
    , "o_추천대기초 o_추천대기초:SEL p3 p3:SEL h_title h_title:SEL s_edit | 2|0 | 2|둘 | 2|내용글")
SetWin.gui := "", SetWin.le := Map(), SetWin.c := Map(), SetWin.hist := [], SetWin.send := ""
; 실행 파일 글 확인 (창을 띄우지 않음 - 그리기 함수)
bd := Body("SettingsBuild(g, st, tab) {"), sv := Body("SettingsSave(ctl := 0, info := 0, keep := false) {"), rg :=Body("SettingsRegText(hwnd) {")
Check("S7 일부 [저장] 단추 'Alt+S' (&S) / S10 안내 글 색 이름 / S1 빨간 줄 칸·[저장] 뒤 오류 칸으로 / S8 ✓·✗"
    , (InStr(bd, "`"저장(&S)`"") && InStr(bd, "g.SetFont(`"s9 c`" UiCol.SetHint)") && InStr(bd, "c[`"err`"] := g.Add(`"Text`", `"x186 y527 w374 h20 +0x408C`", `"`")")
    && InStr(sv, "SettingsGoErr(errs[1])") > InStr(sv, "SettingsMsg(msg, `"Icon!`")") && InStr(rg, "`"✓ 등록됨 - `"") && InStr(rg, "`"✗ 미등록 - [다시 등록]을 눌러 주세요`"")) ? 1 : 0, 1)
; (0.6.0 디자인 A: 이름표를 굵은 이름 + 회색 꼬리로 나눔 - 말은 S9 그대로, 괄호만 뺌)
Check("H8·S9 화면 탭 글: HUD 조작법 한 줄 · '글자 칸 폭' · '1000 = 1초' · 클릭 통과 '칸 복사·옮기기·우클릭도 안 됨' · 검색단어 뜻", (InStr(bd, "HUD 조작: 칸을 누르면 그 값 복사 · 가운데를 끌면 자리 · 양쪽 끝을 끌면 너비 · 우클릭하면 이 창")
    && InStr(bd, "Lab(28, 152, `"HUD 너비`", `"글자 칸 폭 70~200% - 넓히면 줄이 덜 바뀜`"") && InStr(bd, "Lab(430, 184, `"같은 F키 두 번 막기`", `"0~2000 - 1000 = 1초, 0 = 끔`"")
    && InStr(bd, "`"켜면 HUD가 마우스를 받지 않음 - 칸 복사·옮기기·우클릭도 안 됨`"") && InStr(bd, "검색단어 = F2가 제품 검색 칸에 넣는 글 (예: 무선청소기 → 청소기, 비면 제품군 이름)")) ? 1 : 0, 1)

; ---------- 13) 0.6.0 상태 줄 - 설정 창 안내 줄 (SettingsNote: 설정 창 안 짧은 안내는 아래 안내 줄에 회색 -> 끝나면 S1 빨간 줄로) ----------
Out("13) 설정 창 안내 줄 (SettingsNote)")
class FakeLine {   ; 아래 안내 줄 흉내 (글·글색)
    __New() => (this.Value := "", this.col := "")
    SetFont(opt, *) => (this.col := RegExReplace(opt, "^c"))
}
noteLn := FakeLine()
SetWin.gui := { Hwnd: 999 }, SetWin.c := Map("err", noteLn), SetWin.errText := "⚠ 저장 안 함 1건: [증상] 증상이 비어 있음 - 한 줄 이상", SetWin.lineCol := UiCol.SetErr, Tips12 := [], MAct := 999   ; (설정 창이 앞)
SettingsNote("⚠️ 증상은 11개까지 (F1~F11)", 2000)
n1 := noteLn.Value "|" noteLn.col "|" Tips12.Length
SettingsNoteEnd()
n2 := noteLn.Value "|" noteLn.col
SetWin.errText := ""
SettingsNote("ℹ️ 등록할 크롬 창을 누르세요 (30초)", 3000), SettingsNoteEnd()
n3 := "[" noteLn.Value "]|" noteLn.col
MAct := 111, noteLn.Value := ""   ; 점검 A2·B1 (사용자 선택 '가려지면 HUD에'): 크롬이 앞(설정 창이 가려짐 - [다시 등록] 중) -> HudTip
SettingsNote("⚠️ 이 창은 이미 소프트폰으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q", 2500)
n4 := "[" noteLn.Value "]"
SetWin.gui := "", SetWin.c := Map(), MAct := 0
SettingsNote("✅ 닫힌 뒤 안내", 1500)
Check("SettingsNote: 설정 창이 앞 -> 안내 줄 회색 (툴팁 없음) / 끝 -> S1 빨간 줄로 / 빨간 줄 없으면 빈 줄 / 크롬이 앞(가려짐) -> HudTip / 창이 닫혀 있으면 HudTip"
    , n1 " # " n2 " # " n3 " # " n4 " # " Join(Tips12), "⚠️ 증상은 11개까지 (F1~F11)|555555|0 # ⚠ 저장 안 함 1건: [증상] 증상이 비어 있음 - 한 줄 이상|D32F2F # []|D32F2F # [] # ⚠️ 이 창은 이미 소프트폰으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q|✅ 닫힌 뒤 안내")
Check("  설정 창 안 짧은 안내 11곳은 SettingsNote (HudTip 아님 - 저장 성공 '✅ 설정 저장'은 창을 닫은 뒤라 HudTip)"
    , (InStr(sv, "SettingsNote(`"⚠️ 작업 중 - 끝난 뒤 저장`", 1500)") && InStr(sv, "HudTip((kn != `"`") ? `"⚠️ 설정 저장`" kn : `"✅ 설정 저장 - 바로 반영`", (kn != `"`") ? 4000 : 1500)") && InStr(sv, "SetWin.errText := SettingsErrLine(errs)")
    && InStr(Body("SettingsLvAdd(sec, *) {"), "SettingsNote(") && InStr(Body("SettingsRegTick() {"), "SettingsNote(`"❌ 등록 안 함 (30초 지남)`", 2000)") && InStr(Body("SettingsKeyBlocked(name) {"), "SettingsNote(")) ? 1 : 0, 1)

; ---------- 14) 0.6.0 설정 창 디자인 A·여백 줄임 - 배치 시험 ----------
;  - 가짜 창(FakeGuiG)으로 실제 SettingsBuild를 돌려 칸 자리만 모음 (창을 만들지 않음) / 글 크기는 창 없이 화면 DC에 맑은 고딕을 골라 잼 (GDI DrawText - 개발 PC 배율)
;  - 본다: 창 크기 · 칸이 탭 본문(머리 24 어림)·창 밖으로 안 나감 · 같은 탭 칸끼리 겹침 없음 · 글이 칸에 듦 (안내 글 줄 수 x 줄 높이 <= 칸 높이 / 이름표 꼬리 한 줄 / 체크 상자·단추·칩 글 너비)
Out("14) 설정 창 배치 (디자인 A·여백 줄임)")
GdiM(text, pt, bold, w := 0) {   ; -> [너비, 높이] (논리 px / w가 있으면 그 너비에서 줄 바꿈)
    sc := A_ScreenDPI / 96
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    hf := DllCall("CreateFont", "Int", -Round(pt * A_ScreenDPI / 72), "Int", 0, "Int", 0, "Int", 0, "Int", bold ? 700 : 400, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 5, "UInt", 0, "Str", "Malgun Gothic", "Ptr")
    old := DllCall("SelectObject", "Ptr", hdc, "Ptr", hf, "Ptr")
    rc := Buffer(16, 0)
    if (w)
        NumPut("Int", Round(w * sc), rc, 8)
    DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", w ? 0xC50 : 0xC20)   ; (점검 F4: DT_NOPREFIX 0x800 - '&'를 글자로 잼, 빨간 안내 줄 칸(SS_NOPREFIX)과 같게 / 단추의 '&S'는 한 글자 더 넓게 잼)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr"), DllCall("DeleteObject", "Ptr", hf), DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    return [Ceil(NumGet(rc, 8, "Int") / sc), Ceil(NumGet(rc, 12, "Int") / sc)]
}
class FakeGuiG {   ; 설정 창 흉내 - Add마다 자리(x·y·w·h)·탭·글꼴을 기억
    __New() => (this.ctls := [], this.tab := 0, this.size := 10, this.bold := false, this.last := 0)
    OnEvent(*) => 0
    SetFont(opt := "", name := "") {
        if RegExMatch(opt, "(?:^|\s)s(\d+)", &m)
            this.size := Integer(m[1])
        if InStr(opt, "bold")
            this.bold := true
        if InStr(opt, "norm")
            this.bold := false
    }
    Add(type, opt := "", text := "") {
        c := FakeCtlG(this, type, opt, text)
        this.ctls.Push(c)
        if (type != "UpDown")
            this.last := c
        return c
    }
}
class FakeCtlG extends FakeLv2 {   ; 칸 흉내 (표 동작은 FakeLv2 그대로)
    __New(g, type, opt, text) {
        super.__New()
        this.g := g, this.type := type, this.opt := opt, this.txt := text, this.tab := g.tab, this.size := g.size, this.bold := g.bold
        this.Hwnd := 0, this.Value := (type == "Tab3") ? 1 : text, this.Visible := true, this.Enabled := true, this.Text := text
        L := g.last, x := 0, y := 0, w := "", h := ""
        for tok in StrSplit(opt, " ") {
            if RegExMatch(tok, "^x\+(\d+)$", &m)
                x := L.x + L.w + Integer(m[1])
            else if RegExMatch(tok, "^x(\d+)$", &m)
                x := Integer(m[1])
            else if RegExMatch(tok, "^yp\+(\d+)$", &m)
                y := L.y + Integer(m[1])
            else if RegExMatch(tok, "^y(\d+)$", &m)
                y := Integer(m[1])
            else if RegExMatch(tok, "^w(\d+)$", &m)
                w := Integer(m[1])
            else if RegExMatch(tok, "^h(\d+)$", &m)
                h := Integer(m[1])
        }
        this.autoW := (w == ""), this.autoH := (h == "")
        if (w == "")
            w := (type == "Text") ? GdiM(String(text), this.size, this.bold)[1] : 100
        if (h == "")
            h := (type == "Edit") ? 25 : (type == "DropDownList") ? 26 : (type == "Text") ? GdiM(String(text), this.size, this.bold, w)[2] : 20   ; (0.10.0 점검 set-4: 드롭다운은 맑은 고딕 s10 높이쯤 26 - 짐작, 예전 20)
        this.x := x, this.y := y, this.w := w, this.h := h
    }
    OnEvent(*) => 0
    ModifyCol(*) => 0
    SetFont(*) => 0
    Focus() => 0
    UseTab(n := 0) => (this.g.tab := n)
}
SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.filling := true
gG := FakeGuiG()
SettingsBuild(gG, DefState(), 1)
SetWin.filling := false
sz := RegExMatch(Body("SettingsOpen(from := `"`", tab := 1) {"), "Hide w(\d+) h(\d+)", &mz) ? [Integer(mz[1]), Integer(mz[2])] : [0, 0]
tabC := 0
for c in gG.ctls
    if (c.type == "Tab3")
        tabC := c
inner := [tabC.x + 2, tabC.y + 24, tabC.x + tabC.w - 2, tabC.y + tabC.h - 2]
outS := "", overS := "", fitS := "", maxY := Map(), bars := 0, chips := 0
for i, a in gG.ctls {
    if (a.type == "UpDown" || a.type == "Tab3")
        continue
    if (a.type == "Text" && a.w == 3)
        bars++
    if (a.type == "Edit" && InStr(a.opt, "Number Center"))   ; (0.24.0: 값 칩 -> 슬라이더 숫자 칸)
        chips++
    if (a.tab > 0) {
        if (a.x < inner[1] || a.y < inner[2] || a.x + a.w > inner[3] || a.y + a.h > inner[4])
            outS .= a.tab ":" a.type "@" a.x "," a.y " "
        maxY[a.tab] := Max(maxY.Has(a.tab) ? maxY[a.tab] : 0, a.y + a.h)
    } else if (a.x < 0 || a.y < tabC.y + tabC.h || a.x + a.w > sz[1] || a.y + a.h > sz[2] - 4)
        outS .= "0:" a.type "@" a.x "," a.y " "
    t := IsObject(a.txt) ? "" : String(a.txt)
    if ((a.type == "Checkbox" && GdiM(t, a.size, a.bold)[1] + 18 > a.w) || (a.type == "Button" && GdiM(t, a.size, a.bold)[1] + 10 > a.w))
        fitS .= a.tab ":" t " "
    else if (a.type == "Text" && t != "" && !a.autoH && GdiM(t, a.size, a.bold, a.w)[2] > a.h)
        fitS .= a.tab ":" SubStr(t, 1, 10) "…(" GdiM(t, a.size, a.bold, a.w)[2] ">" a.h ") "
    else if (a.type == "Text" && t != "" && a.autoH && !a.autoW && GdiM(t, a.size, a.bold, a.w)[2] > GdiM("가", a.size, a.bold)[2])
        fitS .= a.tab ":" SubStr(t, 1, 10) "…(두 줄) "
    for j, b in gG.ctls {
        if (j <= i || b.type == "UpDown" || b.type == "Tab3" || b.tab != a.tab)
            continue
        if (a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h)
            overS .= a.tab ":" a.type "(" a.x "," a.y ")~" b.type "(" b.x "," b.y ") "
    }
}
ys := ""
Loop 9   ; (0.15.0: 9번 구간 탭까지)
    ys .= (A_Index > 1 ? " " : "") (maxY.Has(A_Index) ? maxY[A_Index] : 0)
Out("   탭별 맨 아래 y (탭 본문 끝 " inner[4] "): " ys " / 칸 " gG.ctls.Length "개")
Check("배치: 창 880x558 (예전 880x622 - 약 10% 낮음) · 탭 h504 / 칸이 탭 본문·창 밖으로 안 나감 / 같은 탭 칸 겹침 없음 / 글이 칸에 듦 (GDI 잼)"
    , sz[1] "x" sz[2] "|" tabC.h "|[" Trim(outS) "]|[" Trim(overS) "]|[" Trim(fitS) "]", "880x558|504|[]|[]|[]")
Check("  디자인 A: 안내 띠 10개(탭 1·3·4·6·7 + 이력셋 탭 2 - 셋째 점검 sf-3 재통화 안내 + 0.10.0 단축키 탭 2 + 0.15.0 구간 탭 1 - 이력셋 개수 글·동작 탭 'CSMS 조회는 구간 탭' 한 줄은 띠 없음) · 슬라이더 숫자 칸 4개 (0.24.0 - 예전 값 칩) · 표·목록 Explorer 테마 · [저장] 굵게 · 아래 줄 단추 h30"
    , bars "|" chips "|" ((InStr(bd, "uxtheme\SetWindowTheme") && InStr(bd, "g.SetFont(`"s10 bold`")`n    g.Add(`"Button`", `"x672 y520 w96 h30`", `"저장(&S)`")") && !InStr(bd, " h28`"")) ? 1 : 0), "10|4|1")
; 0.24.0 슬라이더 숫자 칸 (실제 SettingsBuild가 만든 칸 - 가짜 칸은 코드로 바꿔도 Change가 안 불리므로 이벤트 함수를 직접 부름)
sc := SetWin.c, HudGui := "", HudAlpha := 225
sv0 := Map()
for k in ["alpha", "font", "pct", "o_팝업투명도"]   ; (끝나면 되돌림 - 아래 시험이 같은 칸을 씀)
    sv0[k] := [sc[k].Value, sc[k "N"].Value, sc[k "T"].Value]
sn := (sc.Has("alphaN") && sc.Has("fontN") && sc.Has("pctN") && sc.Has("o_팝업투명도N") && sc.Has("alphaT")) ? 1 : 0
sc["pct"].Value := 100, sc["pctN"].Value := "73"
SettingsSlideNumEdit("pct", sc["pctN"])
s1 := sc["pct"].Value "|" sc["pctN"].Value "|" sc["pctT"].Value
SettingsSlideNumLeave("pct", sc["pctN"])
s1 .= " " sc["pct"].Value "|" sc["pctN"].Value
sc["alpha"].Value := 225, sc["alphaN"].Value := "3"
SettingsSlideNumEdit("alpha", sc["alphaN"])
s2 := sc["alpha"].Value "|" sc["alphaN"].Value
sc["alphaN"].Value := "200"
SettingsSlideNumEdit("alpha", sc["alphaN"])
s2 .= " " sc["alpha"].Value "|" HudAlpha "|" sc["alphaT"].Value
sc["alphaN"].Value := "30"
SettingsSlideNumLeave("alpha", sc["alphaN"])
s2 .= " " sc["alpha"].Value "|" sc["alphaN"].Value "|" sc["alphaT"].Value
sc["o_팝업투명도N"].Value := "300"
SettingsSlideNumLeave("o_팝업투명도", sc["o_팝업투명도N"])
s3 := sc["o_팝업투명도"].Value "|" sc["o_팝업투명도N"].Value
sc["fontN"].Value := ""
SettingsSlideNumLeave("font", sc["fontN"])
s3 .= " " sc["fontN"].Value
sc["font"].Value := 20
SettingsFontSlide(sc["font"], 5)
s3 .= " " sc["fontN"].Value
Check("0.24.0 슬라이더 숫자 칸: 칸 4개·꼬리 / 너비 73 -> 슬라이더 75·칸 그대로, 떠나면 75 / 투명도 3(범위 밖) 그대로 -> 200 슬라이더·HUD·꼬리 -> 30 떠나면 60 / 팝업 300 -> 255 / 빈 칸 -> 슬라이더 값 / 슬라이더 끌면 칸"
    , sn " " s1 " / " s2 " / " s3, "1 75|73|% 75|75 / 225|3 200|200|진하기 78% 60|60|진하기 24% / 255|255 14 20")   ; (점검 A1: 기댓값의 ' / ' 하나 더 있던 것 고침)
; 점검 A2: 칸에 200을 써 슬라이더를 옮긴 뒤 슬라이더 홈 누름(220)이 칸 떠남보다 먼저 처리돼도 슬라이더는 220 그대로·칸도 220 / 그 뒤 칸에 30(범위 밖)을 쓰고 떠나면 60
sc["alphaN"].Value := "200"
SettingsSlideNumEdit("alpha", sc["alphaN"])
sc["alpha"].Value := 220
SettingsSlideNumLeave("alpha", sc["alphaN"])
s4 := sc["alpha"].Value "|" sc["alphaN"].Value
sc["alphaN"].Value := "30"
SettingsSlideNumLeave("alpha", sc["alphaN"])
s4 .= " " sc["alpha"].Value "|" sc["alphaN"].Value
Check("  점검 A2: 칸에 쓴 값을 이미 준 뒤 슬라이더가 옮겨졌으면 떠날 때 되돌리지 않음 / 새로 쓴 범위 밖 값은 맞춤", s4, "220|220 60|60")
HudAlpha := 225
for k, a in sv0
    sc[k].Value := a[1], sc[k "N"].Value := a[2], sc[k "T"].Value := a[3]
; 0.24.0 선택 팝업 모니터 - 순수 함수 (모니터 2개: 1번 주 1920x1080 · 2번 그 오른쪽 2560x1440) + 실제 SettingsBuild 칸 왕복
mz := [[0, 0, 1920, 1080], [1920, -200, 4480, 1240]]
Check("0.24.0 PopupMonPick: 주·빈 값·모르는 값 -> 주 / 번호 2 / 없는 번호 3 -> 주 / 상담창·마우스 점 / 점 없음·모니터 밖 -> 주"
    , PopupMonPick("주", mz, 1) PopupMonPick("", mz, 1) PopupMonPick("왼쪽", mz, 1) PopupMonPick("2", mz, 1) PopupMonPick("3", mz, 1)
    . PopupMonPick("상담창", mz, 1, [2500, 500]) PopupMonPick("마우스", mz, 1, 0, [100, 100]) PopupMonPick("상담창", mz, 1) PopupMonPick("마우스", mz, 1, 0, [9000, 0]) PopupMonPick("2", mz, 2), "1112121112")
Check("0.24.0 PopupMonLabel: 주 / 오른쪽 · 크기 / 주가 2번이면 1번은 왼쪽 / 위·아래"
    , PopupMonLabel(1, mz, 1) "|" PopupMonLabel(2, mz, 1) "|" PopupMonLabel(1, mz, 2) "|" PopupMonLabel(2, [[0, 0, 1920, 1080], [0, 1080, 1920, 2160]], 1) "|" PopupMonLabel(2, [[0, 0, 1920, 1080], [0, -1080, 1920, 0]], 1)
    , "1번 모니터 (주 · 1920x1080)|2번 모니터 (주 모니터 오른쪽 · 2560x1440)|1번 모니터 (주 모니터 왼쪽 · 1920x1080)|2번 모니터 (주 모니터 아래 · 1920x1080)|2번 모니터 (주 모니터 위 · 1920x1080)")
mi1 := PopupMonItems("주", mz, 1), mi2 := PopupMonItems("3", mz, 1)
mi3 := PopupMonItems("03", mz, 1), mi4 := PopupMonItems("02", mz, 1)
Check("  점검 C1: 손으로 쓴 '03'(없음) -> 값 '3' 줄 / '02'(있음) -> 덧줄 없음", mi3.items.Length "|" mi3.vals[6] "|" mi4.items.Length, "6|3|5")
Check("0.24.0 PopupMonItems: 자리 규칙 3줄 + 모니터 2줄 / 저장한 3번이 없으면 끝에 그 줄", mi1.items.Length "|" Join(mi1.vals, ",") "|" mi2.items.Length "|" mi2.items[6] "|" mi2.vals[6]
    , "5|주,상담창,마우스,1,2|6|3번 모니터 (지금 없음 - 주 모니터에 뜸)|3")
Check("0.24.0 [옵션] 팝업모니터: 기본 '주' · 화면 탭(1) · 이름", OptionValue(Map(), "팝업모니터") "|" SettingsOptTab("팝업모니터") "|" SettingsOptName("팝업모니터"), "주|1|선택 팝업 모니터")
pm := 0
for x in SetWin.monVals
    if (x == "마우스")
        pm := A_Index
SettingsMonShow("마우스")
pmA := SettingsMonName()
SettingsMonShow("없는값")
pmB := SettingsMonName()
SetWin.c["o_팝업모니터"].Value := pm
SettingsSetOpt("팝업모니터")
pmC := SettingsMonName()
SetWin.c["o_팝업모니터"].Value := pm
pmD := SettingsCollect().opt["팝업모니터"]
SettingsSetOpt("팝업모니터")
Check("0.24.0 화면 탭 팝업 모니터 칸: 값 보이기·고른 값 / 모르는 값 -> 주 / 기본값으로 -> 주 / 칸 값 모으기", (SetWin.c.Has("o_팝업모니터") ? 1 : 0) "|" pmA "|" pmB "|" pmC "|" pmD, "1|마우스|주|주|마우스")
; 0.10.0 점검 set-4: 단축키 탭 칸 왕복 (실제 SettingsBuild가 만든 칸으로 - 보이기 SettingsKeyShow -> 모으기 SettingsKeyCollect)
kr := 0, kbad := ""
for s in OptionSpecs() {
    if (s.kind != "key")
        continue
    mods := RegExMatch(s.act, "^P\d+$") ? [""] : ["", "^", "!", "+", "^!", "^+", "!+"]
    for md in mods
        for bk in KeyChoices(s.act) {
            sp := md bk, kr++
            SettingsKeyShow(s.key, sp)
            if (SettingsKeyCollect(s) != sp)
                kbad .= s.key ":" sp " "
        }
}
Check("단축키 탭 칸 왕복: 기능 키 13개 x 보조키 7 x 키 · 팝업 번호 12개 x 키 34 -> 보이기 뒤 모으기가 같은 키 글자 (" kr "가지)", "[" Trim(kbad) "]", "[]")
SetWin.gui := { Hwnd: 999 }, MAct := 999
SettingsKeyPopSet(2)
kp := ""
Loop 12
    kp .= SettingsKeyCollect(SettingsKeySpec("키_팝업" A_Index)) " "
SettingsKeyPopSet(1)
kp .= "| " SettingsKeyCollect(SettingsKeySpec("키_팝업1")) " " SettingsKeyCollect(SettingsKeySpec("키_팝업12"))
Check("  [숫자 1~0·-·=로]·[F1~F12로] 단추 (SettingsKeyPopSet)", kp, "1 2 3 4 5 6 7 8 9 0 - = | F1 F12")
SettingsKeyShow("키_F2작업", "^F2"), SettingsKeyShow("키_팝업3", "3"), SettingsKeyShow("키_비상중지", "F10")
SetWin.c["tab"].Value := 8, MRet := "Yes"
SettingsTabDefault()
Check("  [이 탭 기본값으로] (단축키 탭 8) -> 모든 칸이 기본 키", SettingsKeyCollect(SettingsKeySpec("키_F2작업")) " " SettingsKeyCollect(SettingsKeySpec("키_팝업3")) " " SettingsKeyCollect(SettingsKeySpec("키_비상중지")), "F2 F3 Esc")
; 0.15.0 구간 탭 (9번 - 사용자 2026-11-13 "새 '구간' 탭 (추천)"): 표 칸 18개 · 'CSMS 조회' 칸은 동작 탭에서 옮김 · 앞 구간을 풀면 뒤 칸 회색 · 모은 값·저장 계획 · [이 탭 기본값으로] · 이어 받기
st9 := 0, st9In := 0, st9Csms2 := 0
for a in gG.ctls {
    if (a.tab == 9 && a.type == "Checkbox")
        st9++
    if (a.tab == 2 && a.type == "Checkbox" && InStr(String(a.txt), "CSMS"))
        st9Csms2++
}
for sp in StageSpecs()
    if (SetWin.c.Has("o_" sp.key) && SetWin.c["o_" sp.key].tab == 9 && SetWin.c["o_" sp.key].Value == 1 && SetWin.c["o_" sp.key].Enabled)
        st9In++
Check("구간 탭: 체크 칸 18개 · 표의 칸이 모두 9번 탭에 켜짐·회색 아님 (기본값) · 동작 탭에 CSMS 체크 칸 없음 · 탭 이름·옵션 키의 탭"
    , st9 "|" st9In "|" st9Csms2 "|" SettingsTabName(9) "|" SettingsOptTab("CSMS조회") SettingsOptTab("구간_F2_저장") SettingsOptTab("상담사"), "18|18|0|구간|992")
SetWin.c["o_구간_F2_제품"].Value := 0, SetWin.c["o_CSMS조회"].Value := 0
SettingsStageGray()
gr9 := ""
for k in ["구간_F2_증상", "구간_F2_저장", "구간_F2_접기", "구간_F2_AI추천", "구간_F2_구독여부", "구간_F2_제품", "구간_F1_실사용자", "구간_F1_청약", "구간_F1_고객줄", "CSMS조회", "구간_F1_고객정보"]
    gr9 .= SetWin.c["o_" k].Enabled ? 1 : 0
co9 := SettingsCollect(), op9 := SettingsPlan(co9)[1]
Check("  제품·CSMS 칸을 풀면 증상·[저장]·접기·AI·실사용자·청약·고객 줄 칸 회색 (구독여부·푼 칸 자신·고객정보 읽기는 그대로) / 모은 값 / 저장 계획은 푼 두 키만 (회색 칸 체크는 켜기로 남아 안 씀)"
    , gr9 "|" (co9.opt["CSMS조회"] ? 1 : 0) (co9.opt["구간_F2_제품"] ? 1 : 0) (co9.opt["구간_F2_증상"] ? 1 : 0) "|" (op9.HasOwnProp("pairs") ? StrReplace(op9.pairs, "`n", " / ") : "(지움)")
    , "00001100011|001|CSMS조회=끄기 / 구간_F2_제품=끄기")
SetWin.c["tab"].Value := 9, MRet := "Yes"
SettingsTabDefault()
dv9 := ""
for sp in StageSpecs()
    dv9 .= (SetWin.c["o_" sp.key].Value == 1 && SetWin.c["o_" sp.key].Enabled) ? 1 : 0
Check("  [이 탭 기본값으로] (구간 탭 9) -> 모든 칸 켜기 · 회색 풀림", dv9, "111111111111111111")
bak9 := [SetWin.c, SetWin.le, SetWin.hist, SetWin.histSel, SetWin.adv, SetWin.advOn]
st9s := DefState(), st9s.opt["CSMS조회"] := false
SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.filling := true
g9 := FakeGuiG()
SettingsBuild(g9, st9s, 9)
SetWin.filling := false
c9 := SetWin.c
r9 := c9["o_CSMS조회"].Value "|" (c9["o_CSMS조회"].Enabled ? 1 : 0) (c9["o_구간_F1_실사용자"].Enabled ? 1 : 0) (c9["o_구간_F1_고객줄"].Enabled ? 1 : 0) (c9["o_구간_F1_고객정보"].Enabled ? 1 : 0)
op9b := SettingsPlan(SettingsCollect())[1]
SetWin.c := bak9[1], SetWin.le := bak9[2], SetWin.hist := bak9[3], SetWin.histSel := bak9[4], SetWin.adv := bak9[5], SetWin.advOn := bak9[6]
Check("  이어 받기: 0.14.0까지 동작 탭에서 끈 'CSMS조회' -> 구간 탭 CSMS 칸 풀림·그 아래 칸 회색 / 그대로 [저장]하면 같은 키 'CSMS조회=끄기'"
    , r9 "|" (op9b.HasOwnProp("pairs") ? op9b.pairs : "(지움)"), "0|1001|CSMS조회=끄기")
; 셋째 점검 sf-6 ④: 이력셋 탭 [이 탭 기본값으로] -> 재통화 문구도 기본 · 고친 이력셋 목록도 기본으로 바뀜 (할일.md hd-3: 문구만 되돌릴 때는 칸을 비우고 기본 문구를 다시 씀)
SetWin.c["o_재통화문구"].Value := "", SetWin.hist := [["바꾼 제목", "바꾼 내용"]], SetWin.histSel := 1
SetWin.c["tab"].Value := 5, MRet := "Yes"
SettingsTabDefault()
Check("  [이 탭 기본값으로] (이력셋 탭 5) -> 재통화 문구 기본 · 이력셋 목록도 기본", SetWin.c["o_재통화문구"].Value "|" ((SetWin.hist.Length == SettingsDefault("이력셋").Length && SetWin.hist[1][1] != "바꾼 제목") ? 1 : 0), "[재통화] {오늘} 고객요청|1")
; 셋째 점검 sf-5: Shift+F4 키를 긴 이름(Ctrl+Shift+F12)으로 바꿔도 이력셋 탭 칸끼리 안 겹침 · 이름표 꼬리 한 줄 · 안내 글이 칸에 듦 · 칸 밑 안내는 그 키 이름
LayoutBad(g, tabN) {
    s := ""
    for i, a in g.ctls {
        if (a.tab != tabN || a.type == "UpDown" || a.type == "Tab3")
            continue
        t := IsObject(a.txt) ? "" : String(a.txt)
        if (a.type == "Text" && t != "" && !a.autoH && GdiM(t, a.size, a.bold, a.w)[2] > a.h)
            s .= "넘침:" SubStr(t, 1, 12) " "
        else if (a.type == "Text" && t != "" && a.autoH && !a.autoW && GdiM(t, a.size, a.bold, a.w)[2] > GdiM("가", a.size, a.bold)[2])
            s .= "두 줄:" SubStr(t, 1, 12) " "
        for j, b in g.ctls
            if (j > i && b.tab == tabN && b.type != "UpDown" && b.type != "Tab3" && a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h)
                s .= "겹침:" a.type "(" a.x "," a.y ")~" b.type "(" b.x "," b.y ") "
    }
    return Trim(s)
}
bakW := [SetWin.c, SetWin.le, SetWin.hist, SetWin.histSel, SetWin.adv, SetWin.advOn]
b5 := KeysDefaultBind(), b5["SF4"] := "^+F12"
KeysSet(b5), SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.filling := true
gL := FakeGuiG()
SettingsBuild(gL, DefState(), 5)
SetWin.filling := false
lb := LayoutBad(gL, 5), rh := 0
for a in gL.ctls
    if (a.tab == 5 && a.type == "Text" && InStr(String(a.txt), "Ctrl+Shift+F12로 고르면 이 한 줄"))
        rh := 1
KeysSet(KeysDefaultBind())
SetWin.c := bakW[1], SetWin.le := bakW[2], SetWin.hist := bakW[3], SetWin.histSel := bakW[4], SetWin.adv := bakW[5], SetWin.advOn := bakW[6]
Check("sf-5 Shift+F4 키 Ctrl+Shift+F12: 이력셋 탭 겹침·넘침·두 줄 없음 · 칸 밑 안내 'Ctrl+Shift+F12로 고르면…'", "[" lb "]|" rh "|" LayoutBad(gG, 5), "[]|1|")
SetWin.gui := "", MAct := 0
Check("  안내 글의 '고를 수 없는 키'가 검사 목록(KeyBlockedList)과 같음 · 목록 키는 모두 막힘 (점검 set-1·txt-9)", (InStr(bd, "KeyBlockedText()") && KeyBlockedText() == "Alt+F4 · Alt+Shift+F4 · Ctrl+F4 · Ctrl+F5 · Shift+F5 · Shift+F10 · Ctrl+Shift+Q · Q · Shift+Q · Shift+`` · 보조키+Esc" && KeyBlockedWhy("!+F4") == "Alt+Shift+F4 = 창 닫기") ? 1 : 0, 1)
; 점검 B2: 아래 빨간 줄은 한 줄·넘치면 끝 '…'·'&' 그대로 (SS_LEFTNOWORDWRAP·SS_ENDELLIPSIS·SS_NOPREFIX) - 긴 오류 글(세 자리 줄 번호·긴 제품군 이름)은 칸보다 넓음
errC := 0
for c in gG.ctls
    if InStr(c.opt, "x186 y527")
        errC := c
stL := DefState(), longRows := []
Loop 120
    longRows.Push(["제품" A_Index, "", "1", "1"])
longRows.Push(["무선청소기물걸레청소기로봇청소기세트&A", "", "1", "1"], ["무선청소기물걸레청소기로봇청소기세트&A", "", "1", "1"])
stL.rows["제품매핑"] := longRows
longErr := SettingsErrLine(SettingsCheck(stL))
lw := GdiM(longErr, 9, false)
; 숨은 창(화면에 안 뜸)에 같은 옵션으로 글 칸을 만들어 실제 스타일 비트를 읽음 (그려진 '…' 모양은 업무 PC 사진으로 - 픽셀은 보지 않음)
hg := Gui("-Caption +ToolWindow"), hc := hg.Add("Text", errC.opt, longErr), hst := DllCall("GetWindowLong", "Ptr", hc.Hwnd, "Int", -16, "Int"), hg.Destroy()
Check("  점검 B2·F4: 아래 안내 줄 칸 옵션 +0x408C / 실제 칸 스타일 = 줄 안 바꿈(0xC)·끝 '…'(0x4000)·'&' 그대로(0x80) / 긴 오류 글('&' 든 이름·세 자리 줄 번호)은 칸 너비(478)보다 넓음 -> 끝이 '…'로 잘림"
    , (IsObject(errC) && InStr(errC.opt, "+0x408C") ? 1 : 0) "|" Format("0x{:X}", hst & 0x40FF) "|" (lw[1] > errC.w ? 1 : 0) "|" (InStr(longErr, "122번째 줄") ? 1 : 0), "1|0x408C|1|1")
SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.hist := [], SetWin.send := ""


; ---------- 15) 0.9.0 창 자동 등록 (사용자 2026-11-10 '추천대로' - 창 등록은 자동, 필요할 때만 수동 / CSMS 창 등록) ----------
;  - 실제 블록: ChromeRoleCands·WinRolePick(라이브러리 L4 순수 함수)·WinRoleHwnd·WinAutoRegister·WinRoleSet·WinRoleWhy·WinRoleFail·WinAutoRegisterMissing·WinRegNow·CsmsRegHwnd
;    ·GetTargetChromeHwnd·GetSoftphoneChromeHwnd·RegisterLockedWindow·SettingsRegShow·SettingsRegText·RegGuideTick·SettingsRegTick
;  - 가짜: 크롬 창 목록 ChromeWinList(FakeWins) · 창 있음(FakeWinExist - DeadWins만 없음) · 저장(SaveSessionState - 수·번호) · 툴팁 Tip(TipsT) · 크롬 확인 SavedBrowserHwnd(그대로)
Out("15) 0.9.0 창 자동 등록·CSMS 창 등록")
W(h, t) => ({ hwnd: h, title: t })
wins := [W(1, "상담 홈 - Salesforce - Chrome"), W(2, "LGE 서비스 Softphone - Salesforce"), W(3, "CSMS - 고객 통합 관리"), W(4, "Gmail - Chrome"), W(5, "")
    , W(6, "AI상담비서 - Salesforce"), W(7, "콜센터 공지"), W(8, "softphone 소문자 - Chrome"), W(9, "CSMS 계약 - Salesforce")]
reg0 := { main: 0, soft: 0, csms: 0 }
Check("후보 조건: 상담 = Salesforce·콜센터 / Softphone·AI상담비서·CSMS·빈 제목 뺌 · 소프트폰 = 'Softphone'(대소문자 구분) · CSMS = 'CSMS'(Softphone 뺌)"
    , Join(ChromeRoleCands(wins, "main", reg0), ",") "|" Join(ChromeRoleCands(wins, "soft", reg0), ",") "|" Join(ChromeRoleCands(wins, "csms", reg0), ","), "1,7|2|3,9")
Check("  다른 역할로 등록된 창은 후보 아님 (상담 7이 CSMS 등록·CSMS 3이 상담 등록·소프트폰 2가 CSMS 등록)"
    , Join(ChromeRoleCands(wins, "main", { main: 0, soft: 0, csms: 7 }), ",") "|" Join(ChromeRoleCands(wins, "csms", { main: 3, soft: 0, csms: 0 }), ",") "|" Join(ChromeRoleCands(wins, "soft", { main: 0, soft: 0, csms: 2 }), ","), "1|9|")
Check("  자기 역할로 등록된 창은 그대로 후보 (부르는 쪽이 등록 창을 먼저 봄)", Join(ChromeRoleCands(wins, "main", { main: 1, soft: 2, csms: 3 }), ","), "1,7")
Check("  빈 목록 -> 후보 0개", ChromeRoleCands([], "main", reg0).Length, 0)
; 0.23.0 엣지 (사용자 선택 2026-12-11 '같은 기준'): 제목 끝이 엣지 꼴(' - 프로필 1 - Microsoft​ Edge', U+200B 포함)이어도 크롬과 같은 규칙 - 크롬·엣지 둘 다 상담 창이면 '여럿'
edgeT := " - 프로필 1 - Microsoft" Chr(0x200B) " Edge"
mix := [W(51, "상담 - Salesforce - Chrome"), W(52, "상담" edgeT " - Salesforce" edgeT), W(53, "LGE Softphone - Salesforce" edgeT), W(54, "CSMS - 고객" edgeT)]
Check("  크롬·엣지 섞임 -> 상담 51,52 · 소프트폰 53(엣지) · CSMS 54(엣지) / 상담 자동 = CSMS 화면 창이 있어 0 · 소프트폰 자동 = 53"
    , Join(ChromeRoleCands(mix, "main", reg0), ",") "|" Join(ChromeRoleCands(mix, "soft", reg0), ",") "|" Join(ChromeRoleCands(mix, "csms", reg0), ",") "|" PickTxt(WinRolePick(mix, "main", reg0)) "|" PickTxt(WinRolePick(mix, "soft", reg0))
    , "51,52|53|54|0|2|csms|53|1|")
Check("  엣지 창 하나만 상담 창 -> 자동 등록 후보 그 창", PickTxt(WinRolePick([W(52, "상담 - Salesforce" edgeT), W(55, "새 탭" edgeT)], "main", reg0)), "52|1|")
; WinRolePick (사용자 선택 2026-11-10 'CSMS 창이 있으면 자동 안 함' - 점검 reg-2·csms-2)
PickTxt(p) => p.hwnd "|" p.n "|" p.why
Check("WinRolePick 상담: 1개·CSMS 창 없음 -> 그 창 / 0개 -> none / 여럿 -> multi", PickTxt(WinRolePick([W(11, "A - Salesforce")], "main", reg0)) " / " PickTxt(WinRolePick([W(4, "Gmail")], "main", reg0)) " / " PickTxt(WinRolePick([W(11, "A - Salesforce"), W(12, "B - Salesforce")], "main", reg0))
    , "11|1| / 0|0|none / 0|2|multi")
Check("  등록 안 된 CSMS 화면인 창이 있으면 -> 0 · csms (상담 후보 1개여도 - CSMS 탭이 앞인 상담 창 + 여분 세일즈포스 창)", PickTxt(WinRolePick([W(41, "CSMS - 고객"), W(45, "다른 - Salesforce")], "main", reg0)), "0|1|csms")
Check("  살아 있는 등록 CSMS 창·소프트폰 창·'Softphone' 제목은 막지 않음 -> 자동", PickTxt(WinRolePick([W(43, "CSMS - 고객"), W(45, "다른 - Salesforce"), W(46, "CSMS Softphone")], "main", { main: 0, soft: 0, csms: 43 })) " / " PickTxt(WinRolePick([W(47, "CSMS 알림"), W(45, "다른 - Salesforce")], "main", { main: 0, soft: 47, csms: 0 }))
    , "45|1| / 45|1|")
Check("  소프트폰은 CSMS 창이 있어도 자동 (조건 없음)", PickTxt(WinRolePick([W(41, "CSMS - 고객"), W(42, "Softphone - Salesforce")], "soft", reg0)), "42|1|")

FakeWins := [], TipsT := [], SaveN := 0
ChromeWinList() => FakeWins
SavedBrowserHwnd(saved) => (saved != "0" && IsInteger(saved) && !DeadWins.Has(Integer(saved))) ? Integer(saved) : 0   ; (가짜: 닫힌 창 말고는 있고 크롬이라고 봄)
SaveSessionState(isEmergencyStopped := false) {   ; (저장 수 + 그때 등록 번호 - 실제 RegisterLockedWindow·WinAutoRegister가 부름)
    global SaveN, Regs
    SaveN += 1
    Regs.Push("m" TargetChromeHwnd " s" SoftphoneChromeHwnd " c" CsmsChromeHwnd)
}
Tip(msg, ms := 2000, bg := "", mem := true) {
    global TipsT
    TipsT.Push(msg)
}
class TipBg {   ; (가짜: 작업 시작 직전 진행 안내 - 실제는 [파트 0])
    static run := ""
}
LastLog() => LogLines.Length ? LogLines[LogLines.Length] : ""
; 1개 -> 자동 등록 + 저장 + 로그 + 툴팁 (살아 있는 등록 CSMS 창 13은 막지 않음)
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 13, IsMacroRunning := false, IsConfirming := false
FakeWins := [W(11, "상담 - Salesforce"), W(12, "Softphone - Salesforce"), W(13, "CSMS - 고객")], LogLines := [], TipsT := [], SaveN := 0
h := GetTargetChromeHwnd()
Check("상담 후보 1개(등록 CSMS 창은 막지 않음) -> 자동 등록·저장 1번·로그 'REG  상담 창 자동 등록 (후보 1개)'·툴팁 '✅ 상담 창 자동 등록' (창 제목 글 없음)"
    , h "|" TargetChromeHwnd "|" SaveN "|" LastLog() "|" (TipsT.Length ? TipsT[1] : ""), "11|11|1|REG  상담 창 자동 등록 (후보 1개)|✅ 상담 창 자동 등록")
CsmsChromeHwnd := 0
FakeWins := [W(21, "다른 - Salesforce")], LogLines := []
Check("  이미 등록한 창이 살아 있으면 그대로 (후보가 바뀌어도 자동으로 바꾸지 않음 - 수동·자동 등록 우선)", GetTargetChromeHwnd() "|" TargetChromeHwnd "|" LogLines.Length, "11|11|0")
; 점검 docs-5: 등록 번호는 있으나 창이 닫힘 -> 후보 1개면 다시 자동 등록
DeadWins := Map(11, 1), FakeWins := [W(21, "다른 - Salesforce")], LogLines := []
Check("  등록 창(11)이 닫힘 -> 후보 1개(21) 다시 자동 등록", GetTargetChromeHwnd() "|" TargetChromeHwnd "|" LastLog(), "21|21|REG  상담 창 자동 등록 (후보 1개)")
DeadWins := Map()
TargetChromeHwnd := 0, FakeWins := [W(21, "A - Salesforce"), W(22, "B - Salesforce")], LogLines := [], TipsT := [], SaveN := 0
h1 := GetTargetChromeHwnd(), l1 := LastLog(), h2 := GetTargetChromeHwnd()
Check("  후보 여럿 -> 0 (자동 고르기 없음 - 예전 '주 모니터 먼저'를 뺌)·등록 안 함·로그 한 줄 (같은 까닭이면 다시 안 적음) · 까닭 multi"
    , h1 "|" h2 "|" TargetChromeHwnd "|" SaveN "|" l1 "|" LogLines.Length "|" TipsT.Length "|" WinRoleWhy("main"), "0|0|0|0|REG  상담 창 후보 2개 - 자동 등록 안 함 (여럿 - Alt+Q로 고름)|1|0|multi")
f := WinRoleFail("main", "F1")
Check("  WinRoleFail 여럿 -> 이유·할 일 '상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록' (40자 안)", f.reason "|" f.todo "|" (StrLen(f.todo) <= 40), "상담 브라우저 창이 여럿 (자동 등록 안 함)|상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록|1")
; 점검 gap-4: 수동 등록 -> 그 창이 닫혀 다시 여럿 -> 같은 줄을 다시 적음
RegisterLockedWindow(21, "main")
DeadWins := Map(21, 1), LogLines := []
GetTargetChromeHwnd()
Check("  수동 등록(Alt+Q) 뒤 그 창이 닫혀 다시 여럿 -> 같은 '후보 2개' 줄을 다시 적음 (등록되면 까닭 기억을 지움 - 점검 gap-4)", LogLines.Length "|" LastLog(), "1|REG  상담 창 후보 2개 - 자동 등록 안 함 (여럿 - Alt+Q로 고름)")
DeadWins := Map(), TargetChromeHwnd := 0
FakeWins := [], LogLines := []
Check("  후보 0개 -> 0 · 로그 '후보 0개' (까닭이 바뀌어 한 줄) · WinRoleFail 0 (호출처는 지금 글)", GetTargetChromeHwnd() "|" LastLog() "|" WinRoleFail("main"), "0|REG  상담 창 후보 0개 - 자동 등록 안 함|0")
; 사용자 선택 'CSMS 창이 있으면 자동 안 함' (reg-2·csms-2): 탭 방식 CSMS 탭이 앞인 상담 창(41) + 여분 세일즈포스 창(45)
FakeWins := [W(41, "CSMS - 고객"), W(45, "다른 - Salesforce")], LogLines := []
h := GetTargetChromeHwnd()
f := WinRoleFail("main", "F1")
Check("CSMS 화면인 창이 있음 -> 자동 안 함(여분 창 45를 잡지 않음) · 로그 · 이유 'CSMS 화면인 창이 있어 …' · 할 일 '쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1'"
    , h "|" TargetChromeHwnd "|" LastLog() "|" f.reason "|" f.todo "|" (StrLen(f.todo) <= 40)
    , "0|0|REG  상담 창 자동 등록 안 함 - CSMS 화면인 창이 있음 (후보 1개 - Alt+Q로 고름)|CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함|쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1|1")
FakeWins := [W(41, "상담 - Salesforce")]   ; 세일즈포스 탭을 앞에 둠 (여분 창이 없을 때)
Check("  탭 방식: 세일즈포스 탭을 앞에 두면 다음 호출에서 자동 등록", GetTargetChromeHwnd() "|" TargetChromeHwnd, "41|41")
TargetChromeHwnd := 0
FakeWins := [W(31, "Softphone - Salesforce")], LogLines := [], TipsT := [], IsMacroRunning := true
h := GetSoftphoneChromeHwnd()
IsMacroRunning := false
Check("  소프트폰 1개 (작업 중) -> 자동 등록·로그만 (툴팁 없음 - 0.13.3 모아 두던 꼬리를 뺌)", h "|" SoftphoneChromeHwnd "|" LastLog() "|" TipsT.Length, "31|31|REG  소프트폰 창 자동 등록 (후보 1개)|0")
SoftphoneChromeHwnd := 0, TipBg.run := "🚀 [F2] 상담 입력 중...", TipsT := []
GetSoftphoneChromeHwnd()
Check("  작업 시작 직전 진행 안내 중(TipBg.run) -> 툴팁 없음 (진행 안내를 지우지 않게 - 점검 reg-5)", TipsT.Length, "0")
TipBg.run := ""
SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 31, FakeWins := [W(31, "Softphone - Salesforce")]
Check("  CSMS 창으로 등록된 창은 소프트폰 후보가 아님 -> 0", GetSoftphoneChromeHwnd() "|" SoftphoneChromeHwnd, "0|0")
FakeWins := [W(31, "Softphone - Salesforce"), W(32, "Softphone 2 - Salesforce")], CsmsChromeHwnd := 0
GetSoftphoneChromeHwnd()
f := WinRoleFail("soft")
Check("  소프트폰 여럿 -> WinRoleFail 이유·할 일 '소프트폰 창이 여럿 - 쓸 창을 누르고 Alt+Q [F2]로 등록' (40자 안)", f.reason "|" f.todo "|" (StrLen(f.todo) <= 40), "소프트폰 창이 여럿 (자동 등록 안 함)|소프트폰 창이 여럿 - 쓸 창을 누르고 Alt+Q [F2]로 등록|1")
; 빈 등록 채우기 (시작·안내 틱) - CSMS는 넣지 않음 / 등록 안 된 CSMS 창(43)이 있으면 상담 창은 자동 안 함
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0, TipsT := []
FakeWins := [W(41, "상담 - Salesforce"), W(42, "Softphone - Salesforce"), W(43, "CSMS - 고객")]
Check("WinAutoRegisterMissing -> 등록 안 된 CSMS 창(43)이 있어 상담 창은 안 함 · 소프트폰만 (quiet - 툴팁 없음) / CSMS 창은 자동 등록 안 함"
    , WinAutoRegisterMissing(true) "|" TargetChromeHwnd "|" SoftphoneChromeHwnd "|" CsmsChromeHwnd "|" TipsT.Length, "소프트폰 창|0|42|0|0")
CsmsChromeHwnd := 43
Check("  43을 CSMS 창으로 등록한 뒤 -> 상담 창 자동", WinAutoRegisterMissing(true) "|" TargetChromeHwnd, "상담 창|41")
Check("  이미 모두 등록 -> 빈 값", WinAutoRegisterMissing(true), "")
; 창 등록 안내 틱 (RegGuideTick)
MissingFake := "auto", StopMsgs := []
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0
FakeWins := [W(41, "상담 - Salesforce"), W(42, "Softphone - Salesforce")]
LockMenus := [], StopMsgs := [], TipsT := [], LogLines := [], MAct := 41, MChrome := Map(41, 1, 42, 1, 43, 1, 44, 1, 45, 1)
RegGuideTick()
Check("안내 틱: 상담·소프트폰 둘 다 1개 -> 자동 등록 -> 안내 끝 '✅ 창 등록 완료 (상담 창·소프트폰 창 자동)' · 메뉴 안 띄움"
    , TargetChromeHwnd "|" SoftphoneChromeHwnd "|" Join(StopMsgs) "|" LockMenus.Length "|" TipsT.Length, "41|42|✅ 창 등록 완료 (상담 창·소프트폰 창 자동)|0|0")
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0
FakeWins := [W(41, "CSMS - 고객"), W(42, "Softphone - Salesforce")], StopMsgs := [], TipsT := [], LockMenus := [], MAct := 41
RegGuideTick()
r1 := TargetChromeHwnd "|" SoftphoneChromeHwnd "|" Join(TipsT) "|" Join(LockMenus)
FakeWins := [W(41, "상담 - Salesforce"), W(42, "Softphone - Salesforce")], TipsT := []   ; 사용자가 메뉴를 Esc로 닫고 세일즈포스 탭을 앞에 둠 (탭 방식에서 켤 때 CSMS 탭이 앞이던 경우)
RegGuideTick()
Check("  탭 방식: 켤 때 CSMS 탭이 앞(CSMS 화면인 창 - 자동 안 함) -> 소프트폰만 자동·툴팁·그 창(41)에 메뉴 / 세일즈포스 탭을 앞에 두면 다음 틱에 상담 창 자동 -> 안내 끝"
    , r1 " / " TargetChromeHwnd "|" Join(StopMsgs), "0|42|✅ 소프트폰 창 자동 등록|41 / 41|✅ 창 등록 완료 (상담 창 자동)")
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0
FakeWins := [W(41, "CSMS - 고객"), W(45, "다른 - Salesforce"), W(42, "Softphone - Salesforce")], StopMsgs := [], LockMenus := [], MAct := 44
RegGuideTick()
Check("  탭 방식 + 여분 세일즈포스 창(45): 상담 창 자동 안 함 (여분 창을 잡지 않음 - 사용자 선택) · 소프트폰은 자동", TargetChromeHwnd "|" SoftphoneChromeHwnd "|" Join(LockMenus), "0|42|44")
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }, TargetChromeHwnd := 0, SoftphoneChromeHwnd := 42, CsmsChromeHwnd := 43
FakeWins := [W(44, "A - Salesforce"), W(45, "B - Salesforce"), W(43, "CSMS - 고객")], LockMenus := [], StopMsgs := [], MAct := 43
RegGuideTick()
l1 := Join(LockMenus)
MAct := 44
RegGuideTick()
Check("  상담 후보 여럿 -> 자동 안 함 / 등록된 CSMS 창(43)이 앞이면 메뉴 안 띄움 / 다른 크롬 창(44)이면 지금처럼 메뉴", TargetChromeHwnd "|" l1 "|" Join(LockMenus) "|" StopMsgs.Length, "0||44|0")
RegGuide := { active: false, startTick: 0, lastHwnd: 0 }, MissingFake := "소프트폰", CsmsChromeHwnd := 0, SoftphoneChromeHwnd := 0, TargetChromeHwnd := 0
; 설정 창 [다시 등록] - CSMS 줄 (한 창은 한 역할: 다른 역할 창이면 등록 안 함·역할 이름 안내) / 실제 RegisterLockedWindow (점검 docs-5)
SetWin.gui := { Hwnd: 999 }, MChrome := Map(111, 1, 222, 1, 333, 1), Regs := [], Tips12 := [], LogLines := [], TipsT := []
TargetChromeHwnd := 222, CsmsChromeHwnd := 333
SettingsRegStart("csms")
MAct := 222
SettingsRegTick()
n1 := Regs.Length "|" (Tips12.Length ? Tips12[Tips12.Length] : "")
SetWin.reg := ""
SettingsRegStart("main")
MAct := 333
SettingsRegTick()
n2 := Regs.Length "|" (Tips12.Length ? Tips12[Tips12.Length] : "")
SetWin.reg := ""
SettingsRegStart("csms")
MAct := 111
SettingsRegTick()
Check("[다시 등록] CSMS: 메인 창(222) -> 안 함·'이미 메인 상담창' / 메인 등록에 CSMS 창(333) -> 안 함·'이미 CSMS 창' / 새 창(111) -> CSMS 등록(저장 1번)·툴팁·로그 'SET  설정 창 다시 등록 (CSMS 창)'"
    , n1 " / " n2 " / " Join(Regs) "|" (TipsT.Length ? TipsT[TipsT.Length] : "") "|" LastLog() "|" (SetWin.reg == "")
    , "0|⚠️ 이 창은 이미 메인 상담창으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q / 0|⚠️ 이 창은 이미 CSMS 창으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q / m222 s0 c111|✅ CSMS 창 등록 완료|SET  설정 창 다시 등록 (CSMS 창)|1")
Regs := []
RegisterLockedWindow(111, "main")
Check("  실제 RegisterLockedWindow: CSMS 창(111)을 상담으로 -> CSMS 비움 (한 창 한 역할) · 툴팁", Join(Regs) "|" TipsT[TipsT.Length], "m111 s0 c0|✅ 메인 상담창 등록 완료")
; 실제 SettingsRegShow: CSMS 미등록은 회색 '– 미등록 - 2번 탭으로 씀 …' (빨강 아님) / 등록되면 초록 (점검 docs-5)
class FakeRegCtl {
    __New() => (this.Value := "", this.col := "")
    SetFont(opt) => (this.col := opt)
}
SetWin.c := Map("r_main", FakeRegCtl(), "r_soft", FakeRegCtl(), "r_csms", FakeRegCtl())
TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0
SettingsRegShow()
s1 := SetWin.c["r_csms"].Value "|" SetWin.c["r_csms"].col "|" SetWin.c["r_main"].col
CsmsChromeHwnd := 333
SettingsRegShow()
Check("  설정 창 CSMS 줄: 미등록 회색(SetHint)·상담 미등록 빨강 / 등록 -> '✓ 등록됨'·초록"
    , s1 " / " (InStr(SetWin.c["r_csms"].Value, "✓ 등록됨") == 1 ? 1 : 0) "|" SetWin.c["r_csms"].col
    , "– 미등록 - 2번 탭으로 씀 (따로 띄운 CSMS 창이면 [다시 등록])|c" UiCol.SetHint "|c" UiCol.SetRegNo " / 1|c" UiCol.SetRegOk)
SetWin.gui := "", SetWin.reg := "", SetWin.c := Map(), TargetChromeHwnd := 0, CsmsChromeHwnd := 0, SoftphoneChromeHwnd := 0
; 원본 글 확인 (창을 띄우지 않고): Alt+Q 메뉴 [F3] 줄·발판·상담 창 표시 / 설정 창 CSMS 줄·[다시 등록]·안내 / 필수 아님(MissingRegistrations에 없음)
mm := Body("ShowWindowLockMenu(hwnd) {"), ms := Body("MissingRegistrations() {"), bd2 := Body("SettingsBuild(g, st, tab) {")
Check("원본: Alt+Q 메뉴 [F3] CSMS 창 줄·'[F1 / F2 / F3] 선택'·대상이 상담 창이면 '(지금 상담 창 - 2번 탭이면 누르지 않음)'(점검 reg-7)·상담 미등록 + 제목 CSMS면 '(상담 창이면 [F1] - 2번 탭이면 누르지 않음)'(재점검 docs-2) / 설정 창 CSMS 줄·[다시 등록](csms)·'닫으세요' 안내 / CSMS는 필수 등록 아님"
    , (InStr(mm, "{ key: `"F3`", text: `"[F3]  🔍 CSMS 창으로 등록  (`" csmsNote `")`"") && InStr(mm, "RegisterLockedWindow(hwnd, `"csms`")") && InStr(mm, "footer: `"[F1 / F2 / F3] 선택   |   [Esc] 닫기`"")
        && InStr(mm, "csmsNote := isMain ? `"지금 상담 창 - 2번 탭이면 누르지 않음`" : mainEmpty ? KeyText(`"상담 창이면 [F1] - 2번 탭이면 누르지 않음`") : csmsState")   ; (0.10.0: [F1] = 팝업 1번 키 이름)
        && InStr(mm, "mainEmpty := (mainState == `"미등록`" && InStr(title, `"CSMS`"))") && InStr(mm, "width: isMain ? 500 : 380")
        && InStr(bd2, "c[`"r_csms`"]") && InStr(bd2, "SettingsRegStart(`"csms`")") && InStr(bd2, "2번 탭으로 쓰면 따로 띄운 CSMS 창은 닫으세요") && !InStr(bd2, "CSMS 창은 비워 둡니다") && !InStr(ms, "Csms")) ? 1 : 0, 1)
; ---------- 13) 0.13.0 통화 끝 알림음 설정 (사용자 2026-11-11 '알람 설정에 넣어줘' -> '켜기 + 소리 고르기 (추천)') ----------
Out("13) 0.13.0 통화 끝 알림음 - [옵션] 통화끝알림음·통화끝소리 · 소리 목록 · 동작 탭 칸")
JoinA(a) {
    s := ""
    for x in a
        s .= ((A_Index > 1) ? "," : "") x
    return s
}
Check("기본값: 켜기 · 'Speech Off.wav' · 동작 탭(2) · 이름", OptionValue(Map(), "통화끝알림음") "|" OptionValue(Map(), "통화끝소리") "|" SettingsOptTab("통화끝알림음") SettingsOptTab("통화끝소리") "|" SettingsOptName("통화끝알림음") "|" SettingsOptName("통화끝소리")
    , "1|Speech Off.wav|22|통화 끝 알림음|통화 끝 알림 소리")
st := DefState()
Check("  기본이면 [Option]에 안 씀 (사용자 ini를 덮어쓰지 않음 - 없으면 기본)", (SettingsPlan(st)[1].HasOwnProp("del") ? 1 : 0), 1)
Clean()
st.opt["통화끝알림음"] := false, st.opt["통화끝소리"] := "Windows Ding.wav"
bad := SettingsWrite(SettingsPlan(st))
rd := ParseOptions(SettingsOptionText()).data
Check("  끄기·다른 소리 -> 저장·다시 읽기 (파일 이름만)", bad.Length "|" (rd.Has("통화끝알림음") ? (rd["통화끝알림음"] ? 1 : 0) : "없음") "|" (rd.Has("통화끝소리") ? rd["통화끝소리"] : "없음"), "0|0|Windows Ding.wav")
long := ""
Loop 81
    long .= "a"
st.opt["통화끝소리"] := long
Check("  81자 이름 -> 저장 안 함 (동작 탭)", ErrsText(st), "2:통화 끝 알림 소리 - 80자까지")
Clean()
Check("SoundListMerge: 이름순(대소문자 무시)·같은 이름 한 번 / 저장한 이름·기본 이름이 없으면 맨 앞 / 빈 이름 = 기본"
    , JoinA(SoundListMerge(["b.wav", "Speech Off.wav", "A.wav", "b.wav"], "Speech Off.wav")) "#" JoinA(SoundListMerge(["b.wav"], "없는.wav")) "#" JoinA(SoundListMerge([], ""))
    , "A.wav,b.wav,Speech Off.wav#없는.wav,Speech Off.wav,b.wav#Speech Off.wav")
mf := SoundMediaFiles(), mfOk := false
for x in mf
    if (x = "Speech Off.wav")
        mfOk := true
Check("SoundMediaFiles: 이 PC의 Windows\Media .wav 이름 (경로 없이 - 읽기만) · 'Speech Off.wav' 있음", (mf.Length > 0 && mfOk && !InStr(mf[1], "\")) ? 1 : 0, 1)
SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.filling := true
gS := FakeGuiG()
stS := DefState(), stS.opt["통화끝소리"] := "다른 PC 소리.wav"
SettingsBuild(gS, stS, 2)
SetWin.filling := false
dd := SetWin.c["o_통화끝소리"]
Check("동작 탭: 소리 목록(저장한 이름이 이 PC에 없어도 맨 앞에 그대로·골라짐) · 켜기 칸 켬 · [들어 보기] 단추 · 모두 동작 탭"
    , dd.type "|" SettingsSoundName() "|" SetWin.sndItems[1] "|" dd.tab "|" SetWin.c["o_통화끝알림음"].Value "|" SetWin.c["o_통화끝알림음"].tab "|" SetWin.c["sndTry"].type "|" SetWin.c["sndTry"].tab
    , "DropDownList|다른 PC 소리.wav|다른 PC 소리.wav|2|1|2|Button|2")
SettingsSetOpt("통화끝소리")
Check("  [이 탭 기본값으로] -> 'Speech Off.wav' 골라짐", SettingsSoundName(), "Speech Off.wav")
dd.Value := 99
Check("  고른 차례가 목록 밖 -> 기본 이름", SettingsSoundName(), "Speech Off.wav")
SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.sndItems := []
Out((Fails == 0) ? "t12_settings: 통과 " Passes " / 실패 0" : "t12_settings: 통과 " Passes " / 실패 " Fails)
ExitApp(Fails ? 1 : 0)

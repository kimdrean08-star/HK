#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [실사용판 흉내 실행] 2026-11-02 (실사용판 점검 gap-1) - 배포본_만들기.ps1 -LiteSource가 만든 '임시 실사용 원본'(표시만 적용)에서 뗀 블록(t11_blocks.ahk)을 돌림
;  - 멈춤 도우미(멈춤·완료·할 일 줄·안내창·reload)·전역 예외 처리·[옵션](StepLogOn 끔·옵션 3키 무시)·FlowScan.Keep·F3Facts·빈 Log
;  - 툴팁·안내창은 가짜가 받아 두기만 함 (출력은 통과·실패 줄만 - run_all '실패 줄' 셈에 걸리지 않게 받은 글은 실패 때만 보임)
#Include %A_ScriptDir%\생성\t11_blocks.ahk
KeysApply(bind) => KeysSet(bind)   ; 0.10.0 가짜 단축키 등록 (진짜는 Hotkey()로 등록 - 시험 중 키를 잡지 않게 / 표만 맞춤)
global IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0, MacroStep := "", BgStopNote := ""
global HudAlpha := 225, HudGui := "", RecommendWaitSec := 20, WaitScale := 1.0, StaleRecheckSec := 10
global CsmsLookupOn := true, F3ResultTarget := "기타_기타", StepLogOn := true, HudFontSize := 14, HudAlphaUser := 0, HudFontUser := 0
global Tips := [], Boxes := [], BoxTitles := [], KQEnds := [], Emerg := [], cleanN := 0, passN := 0, failN := 0
class PopupManager {
    static Alpha := 225
}
P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok, got := "") {
    global passN, failN
    if ok
        passN++, P("통과 " name)
    else
        failN++, P("실패 " name " | 받은 값: " StrReplace(got, "`n", " / "))
}
FakeToolTip(t := "", *) {
    global Tips
    if (t != "")
        Tips.Push(t)
}
FakeMsgBox(t := "", title := "", *) {
    global Boxes, BoxTitles
    Boxes.Push(t), BoxTitles.Push(title)
    return "OK"
}
RefreshScreenLabels() => 0
KeyQueueOnEnd(name, result) {
    global KQEnds
    KQEnds.Push(name "|" result)
}
KeyQueueCancel(why, showTip := true) => 0
KeyQueueErrHoldEnd() => 0
EmergencyStopMacro(cause := "") {
    global Emerg
    Emerg.Push(cause)
}
CleanUpFn() {
    global cleanN
    cleanN += 1
}
Last(a) => a.Length ? a[a.Length] : "(없음)"

; 1) 빈 Log - 아무것도 쓰지 않음 (logs 폴더 없음)
r := Log("시험 줄 010-1234-5678", " | 꼬리")
Check("1 빈 Log: 돌려주는 값 없음·logs 폴더 없음", r == "" && !DirExist(A_ScriptDir "\logs"), r)

; 2) 멈춤 (툴팁 길) - '⚠️ [작업] 멈춤: 이유' + 둘째 줄 할 일 / 정리 1번 / 실행 표시 꺼짐 / 반환 ""
BeginMacro("F2 상담입력 1부")
SetStep("계약번호 입력")
BgStopNote := "구독여부 'Y'는 이미 골랐습니다"
f := StopMacro("구독계약번호 칸 커서 확인 안 됨", { todo: "구독계약번호 칸이 보이게 한 뒤 F2", cleanup: CleanUpFn })
Check("2 멈춤 툴팁 두 줄 (이유 + 할 일)", Last(Tips) == "⚠️ [F2] 멈춤: 구독계약번호 칸 커서 확인 안 됨`n구독계약번호 칸이 보이게 한 뒤 F2", Last(Tips))
Check("2 정리 1번·실행 표시 꺼짐·반환 빈 글", cleanN == 1 && !IsMacroRunning && f == "", cleanN "/" IsMacroRunning "/" f)
Check("2 선입력 끝 처리는 멈춤 결과", Last(KQEnds) == "F2 상담입력 1부|중단 - 구독계약번호 칸 커서 확인 안 됨", Last(KQEnds))

; 3) 할 일이 없으면 둘째 줄 = 이미 끝난 일 / 이유 40자 넘으면 자름
BeginMacro("F3 발송업무")
BgStopNote := "제목만 입력됨"
long := "가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다라마바사아자차카타파하"   ; 42자
StopMacro(long)
Check("3 긴 이유 39자 + '…' / 둘째 줄 이미 끝난 일", StrLen(long) == 42 && Last(Tips) == "⚠️ [F3] 멈춤: " SubStr(long, 1, 39) "…`n제목만 입력됨", Last(Tips))

; 4) 완료 꼴 (결과가 '완료…') - '(로그 확인)' 없이 / 할 일·끝난 일이 없으면 한 줄
BeginMacro("F1 고객정보 추출")
StopMacro("CSMS 결과 확인 못 함", { result: "완료(CSMS 조회 못 함)", tipWord: "CSMS 확인 못 함" })
Check("4 완료 툴팁 한 줄 (0.6.0 UI/UX T3: 할 일이 남은 완료는 ⚠️)", Last(Tips) == "⚠️ [F1] 완료 - CSMS 확인 못 함", Last(Tips))
blk11 := FileRead(A_ScriptDir "\생성\t11_blocks.ahk", "UTF-8")
Check("4 0.6.0 T9 실사용판 멈춤 툴팁은 늘 8초 (로그가 없어 이유·할 일이 툴팁에만)", InStr(blk11, "Tip(tipText, 8000, `"`", true, true, rawTip)") && !InStr(blk11, "Min(OptGet(opt, `"ms`", 4000), 6000)"), "")
Check("4 완료 결과로 끝냄", Last(KQEnds) == "F1 고객정보 추출|완료(CSMS 조회 못 함)", Last(KQEnds))

; 5) 안내창 길 - '[작업] 이유' + 할 일 / 안내창 동안 IsConfirming
BeginMacro("F1 고객정보 추출")
StopMacro("상담 크롬 창을 찾지 못함", { box: true, boxTitle: "알림", done: "아무것도 하지 않았습니다" })
Check("5 안내창 두 줄·제목", Last(Boxes) == "[F1] 상담 크롬 창을 찾지 못함`n아무것도 하지 않았습니다" && Last(BoxTitles) == "알림" && !IsConfirming, Last(Boxes) " | " Last(BoxTitles))

; 6) 되돌릴 수 없는 멈춤 (reload) - 클릭 못 함: 종류 번호를 뺀 이유 + 안내창 뒤 비상 중지
BeginMacro("F2 상담입력 2부")
StopForBgClickFail(0, "찾아 둔 요소(종류 50000)에 누를 동작이 없음")
Check("6 클릭 못 함 안내창 (종류 번호 뺌)", Last(Boxes) == "[F2] 누르지 못함 - 찾아 둔 요소에 누를 동작이 없음`n화면 확인 뒤 남은 일은 직접" && Last(BoxTitles) == "작업 멈춤 - 확인 = 다시 시작", Last(Boxes) " | " Last(BoxTitles))
Check("6 안내창 뒤 비상 중지 (실행 표시는 켠 채)", Last(Emerg) == "누르지 못함 - 찾아 둔 요소에 누를 동작이 없음" && IsMacroRunning, Last(Emerg))
IsMacroRunning := false, MacroName := ""
DetectHiddenWindows(true)   ; 이 스크립트의 숨은 창(A_ScriptHwnd)으로 프로그램 이름 읽기 (창을 띄우지 않음)
BeginMacro("F2 상담입력 1부")
StopForFocusLost(A_ScriptHwnd, true)
Check("6 포커스 잃음 - 앞 창은 프로그램 이름만 (창 종류 이름 없음)", RegExMatch(Last(Boxes), "^\[F2\] 포커스 잃음\(클릭 전\) - 앞 창 AutoHotkey[^ /]*\.exe`n") && !InStr(Last(Boxes), " / "), Last(Boxes))
IsMacroRunning := false, MacroName := ""

; 7) 전역 예외 처리 - 툴팁 '⚠️ [작업] 멈춤'(계속 가능하면 '오류' 낱말) / 작업 끝 / 계속 가능이면 실행 표시 그대로
BeginMacro("F3 발송업무")
r := HandleGlobalError(Error("시험 예외"), "Exit")
Check("7 예외(멈춤) 툴팁·반환 false·실행 표시 꺼짐", Last(Tips) == "⚠️ [F3] 멈춤" && r == false && !IsMacroRunning && Last(KQEnds) == "F3 발송업무|중단 - 오류", Last(Tips) " | " Last(KQEnds))
BeginMacro("이력셋 붙여넣기")
HandleGlobalError(Error("시험 예외"), "Return")
Check("7 계속 가능 예외 -> 툴팁 '[이력셋]' + 실행 표시 그대로", Last(Tips) == "⚠️ [이력셋] " Chr(0xC624) Chr(0xB958) && IsMacroRunning, Last(Tips))
EndMacro("완료")
noLogWord := true
for t in Tips
    if InStr(t, "로그")
        noLogWord := false
for t in Boxes
    if InStr(t, "로그")
        noLogWord := false
Check("7 툴팁·안내창 어디에도 '로그' 글 없음", noLogWord)

; 8) [옵션] - 로그·로그보관일·단계기록 줄은 경고 없이 무시 / 쓸 수 있는 키에 없음 / StepLogOn 늘 끔
r := ParseOptions("로그 = 끄기`n로그 보관일 = 이상한값`n단계기록 = 아니`n대기배율 = 1.5")
Check("8 옵션 3키 경고 없음·값 없음", r.warnings.Length == 0 && !r.data.Has("로그") && !r.data.Has("로그보관일") && !r.data.Has("단계기록") && r.data["대기배율"] == 1.5, r.warnings.Length)
r2 := ParseOptions("없는키 = 1")
w := r2.warnings.Length ? r2.warnings[1] : ""
Check("8 쓸 수 있는 키 목록에 로그·단계기록 없음", InStr(w, "쓸 수 있는 키") && !InStr(w, "로그") && !InStr(w, "단계기록") && InStr(w, "대기배율"), w)
StepLogOn := true
ok := ApplyOptions(r.data)
Check("8 ApplyOptions: 단계기록 끔·대기배율 1.5", ok == true && StepLogOn == false && WaitScale == 1.5, StepLogOn "/" WaitScale)
StepLogOn := true
ApplyOptions(Map())
Check("8 ApplyOptions 빈 [옵션]: 단계기록 끔", StepLogOn == false, StepLogOn)

; 9) FlowScan.Keep은 결과를 그대로 돌려주기만 / MarkRecModal은 recModalSeen만 / KeepTree는 받은 목록 그대로 / F3Facts는 0
res := { ok: true, n: 3 }
Check("9 Keep -> 같은 결과 객체", FlowScan.Keep("ScanResultField", res, { recModalSeen: 1 }) == res)
FlowScan.recModalSeen := false
FlowScan.MarkRecModal()
Check("9 MarkRecModal -> recModalSeen 켬", FlowScan.recModalSeen == true)
rows := ["a", "b"]
Check("9 KeepTree -> 같은 목록", FlowScan.KeepTree(rows) == rows)
Check("9 F3Facts -> 0", F3Facts(0) == 0)
; 10) 0.6.0 통합 설정 창 (사용자 2026-11-06): 실사용판에는 동작 탭 고급의 로그·로그 보관일·단계 기록 칸과 [Debug] 로그 옮기기가 없음
;  - make_t11.ps1이 임시 실사용 원본 글에서 센 것 (LiteSettingsFacts: 있어야 할 4개 '1' + 없어야 할 5개 '0')
Check("10 설정 창·저장 계획·옛 상태 파일 옮기기·검사는 있음 / 로그 칸·단계 기록 칸·[Debug] 옮기기·로그 보관일 이름은 없음", LiteSettingsFacts == "111100000", LiteSettingsFacts)

P("t11_lite: 통과 " passN " / 실패 " failN)
ExitApp(failN ? 1 : 0)

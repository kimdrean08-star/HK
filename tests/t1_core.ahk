#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [1단계 흉내 실행] 실제 salesforce_auto_v7.ahk에서 뗀 블록(t1_blocks.ahk - extract_blocks.ps1 -Fake)으로 멈춤 한 길을 돌려 봄
;  - 안내창·툴팁은 가짜(FakeMsgBox·FakeToolTip)가 출력만 함 / 클립보드·키·창 조작 없음 / 화면 읽기 없음
#Include %A_ScriptDir%\생성\t1_blocks.ahk
class FlowScan {   ; (0.6.0 전반 점검 A7) ErrDecisionLines가 FlowScan.StopFacts를 바로 부름 -> 가짜 (흐름 해석 줄 없음 - 예전 훅 StopFactsFn = 0과 같음)
    static StopFacts() => []
}
; 7.7.0 선입력: EndMacro가 작업의 첫 끝에만 부름 (이름·결과만 적음 - 선입력 시험은 t10_keyq)
global KQEnds := []
KeyQueueOnEnd(name, result) {
    global KQEnds
    KQEnds.Push(name "|" result)
}
global ScriptVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", WaitScale := 1.0, BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\생성\logs_t1", LastPasteTick := 0, TipSeq := 0   ; (TipSeq: 라이브러리 Tip 순번 - 3차 점검 T1)
global Shown := [], MsgHook := 0, HookFile := "", LastBoxTitle := ""
P(s) => FileAppend(s "`n", "*", "UTF-8")
FakeToolTip(t := "", *) {
    global Shown
    if (t != "")
        Shown.Push(t), P("   [툴팁] " StrReplace(t, "`n", " / "))
}
FakeMsgBox(t := "", title := "", *) {
    global Shown, IsConfirming, LastBoxTitle
    Shown.Push(t), LastBoxTitle := title
    P("   [안내창 '" title "' IsConfirming=" IsConfirming "] " StrReplace(t, "`n", " / "))
    global MsgHook
    if IsObject(MsgHook) {   ; 안내창이 떠 있는 동안 끼어든 스레드 흉내 (점검 A3)
        h := MsgHook, MsgHook := 0
        h.Call()
    }
    return "OK"
}
EmergencyStopMacro(cause := "") => P("   [흉내] EmergencyStopMacro(" cause ") / StopRecorded=" StopRecorded " 실행 중=" IsMacroRunning)
AutoLog() => FileExist(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log") ? FileRead(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log", "UTF-8") : ""
CountIn(hay, needle) {
    StrReplace(hay, needle, "", true, &n)
    return n
}
global cleanN := 0
CleanUpFn() {
    global cleanN
    cleanN += 1
}
Check(name, ok, info := "") => P((ok ? "통과 " : "실패 ") name ((!ok && info != "") ? " | " info : ""))   ; (7.4.0 점검: 실패 때 받은 값)
ErrFiles() {
    s := []
    Loop Files LogDir "\오류_*.log"
        s.Push(A_LoopFileName)
    return s
}
try DirDelete(LogDir, true)

; 1) 작업 시작 + 단계 + 로그 모음 가림
BeginMacro("F2 상담입력 1부")
SetStep("계약번호 입력")
Log("F2   시험 줄 전화 010-1234-5678 계약 12345678")
last := RunLog[RunLog.Length]
P("1) RunLog " RunLog.Length "줄: " last)
Check("가림 010-****-5678", InStr(last, "010-****-5678") > 0)
Check("가림 123***78", InStr(last, "123***78") > 0 && !InStr(last, "12345678"))
Check("STEP 줄은 모음에만", InStr(RunLog[2], "STEP 계약번호 입력") > 0 && !InStr(AutoLog(), "STEP 계약번호"))

; 2) WARN 두 번 (같은 초 -> _2) / WARN은 StopRecorded를 켜지 않음
s0 := FormatTime(, "yyyyMMdd_HHmmss")
w1 := StopRecord("확인 안 됨 시험 1", { kind: "WARN" })
w2 := StopRecord("확인 안 됨 시험 2", { kind: "WARN" })
P("2) " w1 " / " w2)
if (FormatTime(, "yyyyMMdd_HHmmss") == s0)
    Check("같은 초 _2", w2 == "오류_" s0 "_v7.0.0_2.log")
else
    P("   (초가 넘어가 _2 판정 건너뜀)")
Check("WARN은 StopRecorded 안 켬", StopRecorded == false)

; 3) 멈춤 도우미 (툴팁 길) - tip의 번호·이름은 로그·파일에 없어야 함
BgStopNote := "구독여부 'Y'는 이미 골랐습니다"
cleanN := 0
f3 := StopMacro("구독계약번호 칸 커서 확인 안 됨", { tip: "⚠️ 계약번호 [87654321] 칸 확인 안 됨 (홍길동)", els: { hwnd: 0, cts: [50004] }, cleanup: CleanUpFn })
P("3) StopMacro -> " f3 " / 실행 중=" IsMacroRunning " / StopRecorded=" StopRecorded " / cleanup " cleanN "번")
Check("멈춤 뒤 실행 표시 꺼짐", IsMacroRunning == false)
Check("cleanup 1번", cleanN == 1)
; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 멈춤 툴팁은 한 줄 '⚠️ [작업] 멈춤 (로그 확인)' - 넘긴 tip 글·오류 파일 이름은 화면에 없음
Check("7.4.0 멈춤 툴팁 한 줄 '⚠️ [F2] 멈춤 (로그 확인)'", Shown[Shown.Length] == "⚠️ [F2] 멈춤 (로그 확인)")
Check("7.4.0 툴팁에 오류 파일 이름·넘긴 tip 글 없음", !InStr(Shown[Shown.Length], f3) && !InStr(Shown[Shown.Length], "87654321") && !InStr(Shown[Shown.Length], "`n"))
EndMacro("중단 - finally 두 번째 (기록 안 돼야 함)")
lg := AutoLog()
Check("RUN 중단 줄 1번", CountIn(lg, "RUN  [F2 상담입력 1부] 중단 - 구독계약번호 칸 커서 확인 안 됨") == 1)
Check("두 번째 EndMacro 무동작", !InStr(lg, "finally 두 번째"))
Check("7.7.0 선입력 KeyQueueOnEnd는 첫 끝에만 (작업 이름·멈춤 결과 / 두 번째 EndMacro는 안 부름)", KQEnds.Length == 1 && KQEnds[1] == "F2 상담입력 1부|중단 - 구독계약번호 칸 커서 확인 안 됨", KQEnds.Length ? KQEnds[KQEnds.Length] : "없음")
Check("STOP 줄에 파일 이름 그대로(날짜 안 가림)", InStr(lg, "| 기록 " f3) > 0)
body := FileRead(LogDir "\" f3, "UTF-8")
Check("tip 번호가 로그에 없음", !InStr(lg, "87654321") && !InStr(lg, "876***21"))
Check("tip 글자가 파일에 없음", !InStr(body, "87654321") && !InStr(body, "홍길동") && !InStr(body, "876***21"))
Check("파일에 단계·이미 끝난 일", InStr(body, "단계: 계약번호 입력") && InStr(body, "이미 끝난 일: 구독여부 'Y'는 이미 골랐습니다"))
Check("파일에 요소 정보 (3단계 DumpEls - hwnd 0이라 스캔 없음)", InStr(body, "---- 멈춘 순간 요소 정보 (기록 때 다시 읽음) ----") > 0 && InStr(body, "요소: 넘겨받은 것 없음") > 0)
; 2026-10-26 결정 읽기 장: 머리 바로 다음 (화면을 읽지 않은 실행 = '없음' / 훅 없음 = 라이브러리 줄만)
Check("결정 읽기 장 (머리 다음·작업 로그 앞)", InStr(body, "`n---- 결정 읽기 (멈추기로 판단할 때 본 화면 = 마지막 화면 읽기) ----`n마지막 화면 읽기: 없음 (이 실행에서 화면을 읽지 않음)`n")
    && InStr(body, "---- 결정 읽기") < InStr(body, "---- 이번 작업 로그") && InStr(body, "창: ") < InStr(body, "---- 결정 읽기"))
P("---- 파일 " f3 " ----")
P(body)
P("---- 끝 ----")

; 4) 실행 중이 아니고 run도 없으면 아무것도 안 함
n0 := ErrFiles().Length
r := StopMacro("이미 멈춘 뒤 다시")
Check("실행 중 아님 + run 없음 -> 무동작", r == "" && ErrFiles().Length == n0)

; 5) 같은 작업에서 두 번째 STOP -> 새 파일 없이 줄만 / run 이름으로 기록 (작업이 끝난 뒤)
BeginMacro("F1 고객정보 추출")
a := StopRecord("첫 멈춤")
b := StopRecord("두 번째 멈춤")
Check("두 번째 STOP 파일 없음", a != "" && b == "" && InStr(AutoLog(), "두 번째 멈춤 | - | (기록은 앞 오류 파일)"))
EndMacro("완료")
BeginMacro("F1 고객정보 추출")
EndMacro("완료")
c := StopMacro("업무.txt 기록 실패", { run: "F1 고객정보 추출", box: true, tip: "⚠️ 업무.txt에 01098765432 기록 실패", boxTitle: "F1 멈춤", todo: "클립보드에 있음 - 맨 위에 Ctrl+V" })
cb := (c != "") ? FileRead(LogDir "\" c, "UTF-8") : ""
Check("run 이름 기록", InStr(cb, "작업: F1 고객정보 추출 (작업이 끝난 뒤 기록)") > 0)
Check("안내창 뒤 IsConfirming 꺼짐", IsConfirming == false)
Check("안내창 번호는 파일에 없음", !InStr(cb, "01098765432") && !InStr(cb, "010***32"))
; 7.4.0: 안내창은 두 줄 '[작업] 이유' + 할 일 (오류 파일 이름·넘긴 tip 글 없음)
Check("7.4.0 안내창 두 줄 '[F1] 이유' + 할 일", Shown[Shown.Length] == "[F1] 업무.txt 기록 실패`n클립보드에 있음 - 맨 위에 Ctrl+V")
Check("7.4.0 안내창에 오류 파일 이름·번호 없음", !InStr(Shown[Shown.Length], c) && !InStr(Shown[Shown.Length], "기록:") && !InStr(Shown[Shown.Length], "01098765432"))
d := StopMacro("한 번 더", { run: "F1 고객정보 추출" })
Check("run 길도 같은 작업 두 번째는 파일 없음", d == "")
; 할 일이 없으면 둘째 줄 = 이미 끝난 일 / 둘 다 없으면 한 줄
BeginMacro("F1 고객정보 추출")
StopMacro("상담 크롬 창을 찾지 못함", { box: true, done: "아무것도 하지 않았습니다" })
Check("7.4.0 할 일 없으면 둘째 줄 = 이미 끝난 일", Shown[Shown.Length] == "[F1] 상담 크롬 창을 찾지 못함`n아무것도 하지 않았습니다")
BeginMacro("상담결과 추천 선택")
StopMacro("추천 창 없음", { box: true })
Check("7.4.0 할 일·끝난 일 없으면 한 줄", Shown[Shown.Length] == "[추천] 추천 창 없음")
; 짧은 이름 표 (MacroShortName)
shortOk := true, shortGot := ""
for pair in [["F1 업무예약·콜대기", "F1"], ["F1 고객정보 추출", "F1"], ["F1 직전 고객 화면 재확인", "F1"], ["F2 상담입력 1부", "F2"], ["F2 상담입력 1부 (Shift+F2)", "Shift+F2"], ["F1 CSMS 결과 읽기 (Shift+F1)", "Shift+F1"], ["F2 상담입력 2부", "F2"]
        , ["F3 발송업무", "F3"], ["상담결과 추천 선택", "추천"], ["이력셋 붙여넣기", "이력셋"], ["변수 붙여넣기", "변수"], ["변수삭제", "변수"]
        , ["빈 변수 안내", "변수"], ["점검 모드", "점검"], ["F4 시험", "F4"], ["한도 시험", "한도"], ["", "HK"]] {
    g := MacroShortName(pair[1]), shortGot .= pair[1] "=" g " / "
    if (g !== pair[2])
        shortOk := false
}
P("   짧은 이름: " shortGot)
Check("7.4.0 작업 짧은 이름 표", shortOk)
; 7.4.0 점검 (사용자 2026-10-27): 할 일(opt.todo)은 STOP 줄 바로 뒤 'TODO [짧은 이름] 할 일' + 오류 파일 머리 '할 일:' / 툴팁은 그대로 한 줄
BeginMacro("F2 상담입력 2부")
SetStep("증상 검색")
td := StopMacro("증상 Search 칸 못 찾음 시험", { todo: "증상 선택과 [저장]은 직접" })
lgT := AutoLog(), stopAt := InStr(lgT, "STOP [F2 상담입력 2부] | 증상 검색 | 증상 Search 칸 못 찾음 시험")
nextLine := stopAt ? SubStr(lgT, InStr(lgT, "`n", , stopAt) + 1) : ""
nextLine := SubStr(nextLine, 1, InStr(nextLine, "`n") ? InStr(nextLine, "`n") - 1 : StrLen(nextLine))
Check("7.4.0 점검 TODO 줄이 STOP 줄 바로 뒤 (시각 + 'TODO [F2] …')", stopAt && RegExMatch(nextLine, "^\d\d:\d\d:\d\d\.\d{3}  TODO \[F2\] 증상 선택과 \[저장\]은 직접\r?$"), nextLine)
tdBody := (td != "") ? FileRead(LogDir "\" td, "UTF-8") : ""
Check("7.4.0 점검 오류 파일 머리 '할 일:' 줄 (이미 끝난 일 다음)", InStr(tdBody, "이미 끝난 일: -`n할 일: 증상 선택과 [저장]은 직접`n창: ") > 0)
Check("7.4.0 점검 할 일이 있어도 툴팁은 한 줄 그대로", Shown[Shown.Length] == "⚠️ [F2] 멈춤 (로그 확인)", Shown[Shown.Length])
ClickRefocusN := 3   ; 0.13.0 점검 C2: 앞 작업에서 크롬을 3번 다시 앞으로 가져온 뒤 (라이브러리 SafeClick의 한 작업 한도)
BeginMacro("F3 발송업무")
Check("0.13.0 BeginMacro가 크롬 다시 앞으로 횟수(ClickRefocusN)를 0으로 (새 작업 F3)", ClickRefocusN == 0, ClickRefocusN)
StopMacro("할 일 없는 멈춤")
Check("7.4.0 점검 할 일이 없으면 TODO 줄 없음", !InStr(AutoLog(), "TODO [F3]"))
ClickRefocusN := 2
BeginMacro("F2 상담입력 2부", true)
Check("0.13.0 keepRunLog 참(F2 2부 - 1부 로그를 이어 씀)도 횟수는 0 (작업마다 새로)", ClickRefocusN == 0, ClickRefocusN)
EndMacro("완료")
; 7.4.0 점검 lib-2·tips-3: 결과가 '완료…'인 멈춤 = 완료 꼴 툴팁 (짧은 낱말 = opt.tipWord)
BeginMacro("F1 고객정보 추출")
StopMacro("CSMS 입력칸 못 찾음 시험", { result: "완료(CSMS 조회 못 함)", tipWord: "CSMS 못 함", todo: "CSMS 조회는 직접" })
Check("7.4.0 점검 완료 꼴 툴팁 '⚠️ [F1] 완료 - CSMS 못 함 (로그 확인)' (0.6.0 UI/UX T3: 할 일이 남은 완료는 ⚠️)", Shown[Shown.Length] == "⚠️ [F1] 완료 - CSMS 못 함 (로그 확인)", Shown[Shown.Length])
Check("  RUN 줄은 넘긴 결과 그대로", InStr(AutoLog(), "RUN  [F1 고객정보 추출] 완료(CSMS 조회 못 함)") > 0)
BeginMacro("F1 고객정보 추출")
StopMacro("낱말 없는 완료 멈춤", { result: "완료(시험)" })
Check("  낱말 없으면 '⚠️ [F1] 완료 (로그 확인)'", Shown[Shown.Length] == "⚠️ [F1] 완료 (로그 확인)", Shown[Shown.Length])

; 6) 전역 오류 (실행 중 -> 표시 꺼짐 / Return -> 그대로)
BeginMacro("F3 발송업무")
SetStep("제목 입력")
r := HandleGlobalError(Error("시험 오류"), "Exit")
Check("전역 오류 반환 false·실행 표시 꺼짐", r == false && IsMacroRunning == false && MacroName == "")
Check("7.4.0 전역 오류 툴팁 한 줄 '⚠️ [F3] 멈춤 (로그 확인)'", Shown[Shown.Length] == "⚠️ [F3] 멈춤 (로그 확인)")
eb := FileRead(LogDir "\" LastStopFile, "UTF-8")
Check("ERR 파일 머리", InStr(eb, "HK 오류 기록") && InStr(eb, "오류 방식: Exit") && InStr(eb, "호출 경로: ") && InStr(eb, "단계: 제목 입력"))
Check("RUN 중단 - 오류 줄", RegExMatch(AutoLog(), "RUN  \[F3 발송업무\] 중단 - 오류 \(\S+ \d+줄\)"))
BeginMacro("F3 발송업무")
HandleGlobalError(Error("계속 가능 오류"), "Return")
Check("Return 오류는 실행 표시 유지", IsMacroRunning == true)
EndMacro("완료")
; 작업 밖 타이머 오류 (앞 작업이 멈춤 기록을 했어도 새 파일)
n1 := ErrFiles().Length
HandleGlobalError(Error("타이머 오류"), "Exit")
Check("작업 밖 오류 새 파일", ErrFiles().Length == n1 + 1)

; 7) 로그 끄기 -> 오류 파일 없음
LogEnabled := false
BeginMacro("F4 시험")
n2 := ErrFiles().Length
z := StopMacro("로그 꺼짐 멈춤")
Check("로그 꺼짐 -> 파일 없음", z == "" && ErrFiles().Length == n2)
; 7.4.0 점검 lib-1: 볼 로그가 없으면 '(로그 확인)' 대신 이유 한 줄 (40자까지)
Check("7.4.0 점검 로그 꺼짐 툴팁 '⚠️ [F4] 멈춤: 이유'", Shown[Shown.Length] == "⚠️ [F4] 멈춤: 로그 꺼짐 멈춤", Shown[Shown.Length])
BeginMacro("F2 상담입력 1부")
StopMacro("가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다라마바사아자차카타파하")   ; 42자
Check("  40자 넘으면 39자 + '…'", Shown[Shown.Length] == "⚠️ [F2] 멈춤: 가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다라마바사아자차카…", Shown[Shown.Length])
BeginMacro("F1 고객정보 추출")
StopMacro("CSMS 못 함 (로그 꺼짐)", { result: "완료(CSMS 조회 못 함)", tipWord: "CSMS 못 함" })
Check("  로그 꺼짐 + 완료 꼴은 '(로그 확인)' 없이", Shown[Shown.Length] == "⚠️ [F1] 완료 - CSMS 못 함", Shown[Shown.Length])
; 7.4.0 점검 fix-2: 로그 꺼짐 툴팁만 둘째 줄에 할 일(없으면 이미 끝난 일, 40자까지)
BeginMacro("변수 붙여넣기")
StopMacro("붙여넣기 확인 안 됨", { done: "붙여넣기 키(^v)는 보냄", todo: "칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 F4로 다시)" })
Check("  fix-2 로그 꺼짐: 둘째 줄 = 할 일 (40자까지)", Shown[Shown.Length] == "⚠️ [변수] 멈춤: 붙여넣기 확인 안 됨`n칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 F4로 다…", Shown[Shown.Length])
BeginMacro("F3 발송업무")
BgStopNote := "제목은 입력됐습니다 (내용은 아직)"
StopMacro("'내용' 칸 커서 확인 안 됨")
Check("  fix-2 로그 꺼짐: 할 일 없으면 둘째 줄 = 이미 끝난 일", Shown[Shown.Length] == "⚠️ [F3] 멈춤: '내용' 칸 커서 확인 안 됨`n제목은 입력됐습니다 (내용은 아직)", Shown[Shown.Length])
BeginMacro("F1 고객정보 추출")
StopMacro("CSMS 못 함 (로그 꺼짐 2)", { result: "완료(CSMS 조회 못 함)", tipWord: "CSMS 못 함", todo: "CSMS 조회는 직접" })
Check("  fix-2 로그 꺼짐 + 완료 꼴도 둘째 줄 할 일", Shown[Shown.Length] == "⚠️ [F1] 완료 - CSMS 못 함`nCSMS 조회는 직접", Shown[Shown.Length])
; 0.6.0 UI/UX T9 (사용자 선택 2026-11-07): 로그 꺼짐이면 전역 오류도 툴팁 ('(로그 확인)' 없이 - 예전: 툴팁 없음) / 멈춤 툴팁은 8초
BeginMacro("F3 발송업무")
HandleGlobalError(Error("로그 꺼짐 오류"), "Exit")
Check("0.6.0 T9 로그 꺼짐 전역 오류 -> '⚠️ [F3] 멈춤' (로그 확인 없이)", Shown[Shown.Length] == "⚠️ [F3] 멈춤", Shown[Shown.Length])
blk1 := FileRead(A_ScriptDir "\생성\t1_blocks.ahk", "UTF-8")
Check("0.6.0 T9 멈춤 툴팁 시간: 로그 꺼짐 8초 · 켜짐 예전대로 (StopMacro 글)", InStr(blk1, "Tip(tipText, LogEnabled ? Min(OptGet(opt, `"ms`", 4000), 6000) : 8000, `"`", true, true, rawTip)") > 0)   ; (0.10.0 점검 txt-1: 다섯째 인자 keyed - 멈춤 도우미가 이미 바꿔 끼운 글)
LogEnabled := true

; 8) reload 길 (SafeClick 실패·포커스 잃음)
BeginMacro("F2 상담입력 2부", true)
SetStep("증상 선택")
BgStopNote := "서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요."
StopForBgClickFail({ cx: 10, cy: 20 }, "찾아 둔 요소가 없음")
Check("reload 길: 실행 표시 켠 채 비상 중지로", IsMacroRunning == true && StopRecorded == true)
; 7.4.0 점검 (사용자 2026-10-27): reload 안내창 = '[작업] 이유' + 이미 끝난 일(없으면 할 일) 두 줄, '확인 = 다시 시작'은 창 제목 끝
Check("7.4.0 점검 reload 안내창 둘째 줄 = 이미 끝난 일", Shown[Shown.Length] == "[F2] 누르지 못함 - 찾아 둔 요소가 없음`n서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요.", Shown[Shown.Length])
Check("7.4.0 점검 reload 안내창 제목 '… - 확인 = 다시 시작'", LastBoxTitle == "작업 멈춤 - 확인 = 다시 시작", LastBoxTitle)
Check("7.4.0 reload 이미 끝난 일은 오류 파일에도", InStr(FileRead(LogDir "\" LastStopFile, "UTF-8"), "이미 끝난 일: 서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요.") > 0)
EndMacro("")
BeginMacro("F3 발송업무")
StopForFocusLost(0, true)
Check("포커스 잃음 기록 (0.6.1: 앞 창 0이면 '없음(앞 창 0)' - 이름을 못 읽은 창의 '알 수 없음'과 구별)", InStr(AutoLog(), "포커스 잃음(클릭 전) - 앞 창 없음(앞 창 0)") > 0 && !InStr(AutoLog(), "앞 창 알 수 없음"))
Check("7.4.0 점검 포커스 잃음 안내창: 이미 끝난 일 없음 -> 둘째 줄 = 할 일", Shown[Shown.Length] == "[F3] 포커스 잃음(클릭 전) - 앞 창 없음(앞 창 0)`n그 창을 옮기거나 닫은 뒤 다시 실행", Shown[Shown.Length])
Check("7.4.0 점검 포커스 잃음 제목", LastBoxTitle == "작업 창 포커스 잃음 - 확인 = 다시 시작", LastBoxTitle)
Check("7.4.0 점검 reload 길도 TODO 로그 줄", InStr(AutoLog(), "TODO [F3] 그 창을 옮기거나 닫은 뒤 다시 실행") > 0)
EndMacro("")

; 9) keepRunLog: 2부가 1부 모음을 이어 씀
BeginMacro("F2 상담입력 1부")
Log("F2   1부 줄")
EndMacro("완료")
BeginMacro("F2 상담입력 2부", true)
Check("2부 모음에 1부 줄", InStr(RunLog[1], "RUN  [F2 상담입력 1부] 시작") && RunLog.Length >= 4)
EndMacro("완료")

; 10) 모음 한도 400줄
BeginMacro("한도 시험")
Loop 405
    Log("줄 " A_Index)
Check("모음 400줄·앞 6줄 뺌", RunLog.Length == 400 && RunLogDrop == 6)
EndMacro("완료")

; 11) 대기배율 (WaitUntil은 곱하지 않음 - 호출부 WaitMs)
WaitScale := 0.5
BeginMacro("시험 대기")
t0 := A_TickCount
WaitUntil(() => 0, WaitMs(1000), 50, 1)
t1 := A_TickCount
WaitUntil(() => 0, 1000, 50, 1)
t2 := A_TickCount
P("11) 대기배율 0.5: WaitMs 곱함 " (t1 - t0) "ms / 안 곱함 " (t2 - t1) "ms")
Check("WaitMs 곱함 약 500ms", (t1 - t0) < 800 && (t2 - t1) >= 950)
EndMacro("완료")   ; (최적화 ENG-7: 부르는 곳이 없던 WaitOrStop을 라이브러리에서 빼며 그 멈춤 시험도 뺌 - 작업은 여기서 끝냄)
WaitScale := 1.0

; 12) 보관일 정리 (오류_ 파일도)
old := LogDir "\오류_20200101_000000_v7.0.0.log"
FileAppend("x", old, "UTF-8")
FileSetTime("20200101000000", old, "M")
CleanupOldLogs(14)
Check("오래된 오류 파일 지움", !FileExist(old))

; 13) 라벨 표시 규칙 (NameShown·LabelOf)
UIAHelper.SetLabels(["저장", "검색 도구", "구독여부 편집"], ["상담 결과 추천", "처리결과"])
for nm in ["저장", "구독 여부 편집", "상담 결과 추천 (3건)", "처리결과기타_기타처리결과 편집", "홍길동 고객님", "", "01012345678"]
    P("13) '" nm "' -> " UIAHelper.NameShown(nm))   ; (7.1.0: 단서 조각 hit 인자를 뺌)

; 14) D5 판정 흉내 (core t14) - WaitUntil·BeginMacro·EndMacro 그대로
class FakeUIA {
    static seq := [], i := 0, recModalSeen := false, lastScanOk := true
    static ScanDrawerTreeColumn(h, col, x, y, s) {
        this.i++
        v := (this.i <= this.seq.Length) ? this.seq[this.i] : this.seq[this.seq.Length]
        this.recModalSeen := (v == "rec"), this.lastScanOk := (v != "fail")
        return (v == "fail" || v == "rec") ? [] : (v ? [1, 2, 3] : [])
    }
}
RunD5(seq) {
    FakeUIA.seq := seq, FakeUIA.i := 0
    BeginMacro("F2 상담입력 2부")
    emptyN := 0, recUp := false
    SaveCleared() {
        items := FakeUIA.ScanDrawerTreeColumn(0, 3, 0, 0, 0)
        if (FakeUIA.recModalSeen)
            return (recUp := true)
        if (!FakeUIA.lastScanOk)
            return (emptyN := 0)
        emptyN := items.Length ? 0 : emptyN + 1
        return (emptyN >= 2)
    }
    saveOk := WaitUntil(SaveCleared, WaitMs(600), 20, 2) && !recUp
    P("14) D5 seq " seq.Length "개 -> saveOk=" saveOk " recUp=" recUp " 스캔 " FakeUIA.i "회")
    EndMacro("완료")
}
RunD5([1, 1, 0, 0])
RunD5([1, 0, "fail", 0, 0])
RunD5([1])
RunD5([1, "rec"])

; 15) 점검 뒤 고침 (2026-10-24)
; A4·X6: 작업 밖 기록에 앞 작업의 단계·끝난 일이 섞이지 않음 / 로그 모음은 '앞 작업 [이름]의 로그'로 표시
BeginMacro("F2 상담입력 2부")
SetStep("저장 확인")
BgStopNote := "서랍 [저장]은 이미 눌렀습니다"
Log("F2   A작업 줄")
EndMacro("완료")
Check("A4 EndMacro가 단계·끝난 일 비움", MacroStep == "" && BgStopNote == "")
tf := StopRecord("오류: 타이머 시험", { kind: "ERR" })
tb := FileRead(LogDir "\" tf, "UTF-8")
Check("A4 작업 밖 기록: 단계·끝난 일 '-'", InStr(tb, "단계: -`n") && InStr(tb, "이미 끝난 일: -`n") && !InStr(tb, "[저장]은 이미"))
Check("X6 작업 밖 기록: 앞 작업 로그로 표시", InStr(tb, "---- 앞 작업 [F2 상담입력 2부]의 로그 (") && !InStr(tb, "---- 이번 작업 로그 ("))
rf := StopMacro("재확인 끝", { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", done: "업무.txt에 기록하지 않았습니다" })
rb := FileRead(LogDir "\" rf, "UTF-8")
Check("B1·X6 run 이름이 다른 작업이면 앞 작업 로그로 표시", InStr(rb, "앞 작업 [F2 상담입력 2부]의 로그") && InStr(rb, "단계: 직전 고객 화면 재확인"))
BeginMacro("F1 고객정보 추출")
Log("F1   같은 작업 줄")
EndMacro("완료")
sf := StopMacro("업무.txt 기록 실패", { run: "F1 고객정보 추출" })
sb := FileRead(LogDir "\" sf, "UTF-8")
Check("X6 같은 작업이 끝난 뒤 기록은 이번 작업 로그", InStr(sb, "---- 이번 작업 로그 (") && InStr(sb, "작업이 끝난 뒤 기록) ----") && InStr(sb, "같은 작업 줄"))
; A4: LastStopFile은 작업마다 새로
Check("A4 앞 기록이 LastStopFile에 있음", LastStopFile == sf)
BeginMacro("F3 발송업무")
Check("A4 BeginMacro가 LastStopFile 비움", LastStopFile == "")
EndMacro("완료")
; X5·C1 -> 7.1.0 (2026-10-26 필요 없는 로직 정리): 멈춤 도우미는 확인 안 된 ^v 직후에도 기다리지 않음 (정리 cleanup이 있어도 - 0.5초 대기는 비상 중지만)
BeginMacro("F3 발송업무")
LastPasteTick := A_TickCount
t0 := A_TickCount
StopMacro("내용 붙여넣기를 확인할 수 없어 보내기 안 누름")
Check("X5·C1 정리 없는 멈춤은 0.5초 안 기다림", (A_TickCount - t0) < 400)
BeginMacro("F2 상담입력 1부")
LastPasteTick := A_TickCount
t0 := A_TickCount
cleanN0 := cleanN
StopMacro("정리 있는 멈춤", { cleanup: CleanUpFn })
Check("7.1.0 정리(cleanup) 있어도 0.5초 안 기다림·정리는 부름", (A_TickCount - t0) < 400 && cleanN == cleanN0 + 1)
LastPasteTick := 0
; A3: 안내창이 떠 있는 동안(멈춤 처리 중) 다른 스레드가 부른 멈춤도 기록은 남음
HookA3() {
    global HookFile, StopRecorded
    StopRecorded := false   ; 실제 StalePhoneRecheckTick처럼 (작업 없는 타이머 - 앞 작업 기록 표시를 비움)
    HookFile := StopMacro("재확인 끝(안내창 중)", { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", done: "업무.txt에 기록하지 않았습니다" })
}
BeginMacro("F1 고객정보 추출")
MsgHook := HookA3
n3 := ErrFiles().Length
StopMacro("상담 창 없음", { box: true, boxTitle: "F1 멈춤" })
Check("A3 안내창 중 끼어든 멈춤도 오류 파일", HookFile != "" && FileExist(LogDir "\" HookFile) && ErrFiles().Length == n3 + 2)
Check("A3 끼어든 멈춤 STOP 줄", InStr(AutoLog(), "STOP [F1 직전 고객 화면 재확인] | 직전 고객 화면 재확인 | 재확인 끝(안내창 중)"))
; 16) 2차 점검 R1·G1·R2 (2026-10-24) - review2\mock\t_r1.ahk를 본뜸
;  작업 밖 멈춤(재확인 끝)이 오류 파일을 쓰는 사이(els.hwnd를 읽을 때) 단축키 작업(F3)이 시작되어 멈춤
global R1Fired := false, R1Inner := ""
R1Getter(this) {
    global R1Fired, R1Inner
    if (!R1Fired) {
        R1Fired := true
        BeginMacro("F3 발송업무")
        R1Inner := StopMacro("내용 붙여넣기 확인 안 됨", { step: "내용 입력", tip: "F3 멈춤 안내" })
        StopMacro("안내 없이 끝남", { step: "끝" })   ; 흐름의 finally가 한 번 더 부르는 것처럼 (이미 끝났으면 아무것도 안 함)
    }
    return 0
}
r1Els := {}
r1Els.DefineProp("hwnd", { get: R1Getter })
Shown := []
StopRecorded := false   ; 실제 StalePhoneRecheckTick처럼 (작업 없는 타이머 - 앞 15) 절 기록 표시를 비움)
Sleep(40)   ; (7.4.0 점검 때 본 흔들림: 끼어든 BeginMacro가 앞 작업과 같은 A_TickCount 칸(약 16ms)이면 B1이 '다른 작업'을 못 가림 - 실제로는 사람 손이라 닿지 않는 간격)
r1Outer := StopMacro("재확인 10초 동안 화면이 직전 고객 번호 그대로", { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", tip: "재확인 멈춤 안내", els: r1Els })
Check("R1 끼어든 작업 멈춤 뒤 실행 표시 꺼짐·새 작업 가능", IsMacroRunning == false && MacroName == "" && CanStartMacro(true))
Check("R1 끼어든 작업 안내 1번 (재확인 안내는 생략 - 덮지 않음)", Shown.Length == 1 && Shown[1] == "⚠️ [F3] 멈춤 (로그 확인)")
lg := AutoLog()
Check("R1 끼어든 작업 RUN 중단 줄", InStr(lg, "RUN  [F3 발송업무] 중단 - 내용 붙여넣기 확인 안 됨") && InStr(lg, "STOP 안내 생략 (기록하는 사이 다른 작업이 돎"))
Check("R2 두 기록이 서로 다른 오류 파일", R1Inner != "" && r1Outer != "" && R1Inner != r1Outer && FileExist(LogDir "\" R1Inner) && FileExist(LogDir "\" r1Outer))
ib := FileRead(LogDir "\" R1Inner, "UTF-8"), ob := FileRead(LogDir "\" r1Outer, "UTF-8")
Check("R2 각 파일에 자기 이유", InStr(ib, "이유: 내용 붙여넣기 확인 안 됨") && InStr(ob, "이유: 재확인 10초 동안"))
;  같은 작업 멈춤 사이(요소 읽기 사이)에 끼어든 작업 밖 멈춤은 기록만 (A3 그대로) - 바깥 작업은 끝까지 정리
global R1bFired := false, R1bFile := ""
R1bGetter(this) {
    global R1bFired, R1bFile, StopRecorded
    if (!R1bFired) {
        R1bFired := true
        R1bFile := StopMacro("타이머 멈춤(작업 중)", { run: "F1 직전 고객 화면 재확인", tip: "타이머 안내" })
    }
    return 0
}
r1bEls := {}
r1bEls.DefineProp("hwnd", { get: R1bGetter })
Shown := []
BeginMacro("F2 상담입력 1부")
StopMacro("계약번호 못 찾음", { tip: "F2 멈춤 안내", els: r1bEls })
Check("A3 같은 작업 처리 중 끼어든 멈춤은 기록(STOP 줄)만 - 바깥 작업은 끝까지 정리·안내 1번", InStr(AutoLog(), "타이머 멈춤(작업 중)") && Shown.Length == 1 && Shown[1] == "⚠️ [F2] 멈춤 (로그 확인)" && IsMacroRunning == false)
; 17) 7.4.0 (사용자 2026-10-27): 작업 밖에서는 로그 파일을 닫아 둠 - 메모장으로 열 수 있게
;  - 메모장처럼 '읽기 공유만 허용'(r-wd)으로 열어 봄: 우리 쓰기 핸들이 열려 있으면 열리지 않음
CanOpenReadShare() {
    try {
        g := FileOpen(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log", "r-wd")
        if !IsObject(g)
            return false
        g.Close()
        return true
    } catch
        return false
}
global BoxReadable := ""
BoxReadHook() {
    global BoxReadable
    BoxReadable := CanOpenReadShare()
}
Log("작업 밖 줄 (로그 닫기 시험)")
Check("7.4.0 작업 밖 Log 뒤 -> 로그 파일 닫힘 (읽기 공유만으로 열림)", CanOpenReadShare())
BeginMacro("F3 발송업무")
Check("7.4.0 작업 중(BeginMacro 뒤) -> 열어 둔 채 (읽기 공유만으로 안 열림)", !CanOpenReadShare())
Log("작업 중 줄 (로그 닫기 시험)")
Check("  작업 중 Log 뒤에도 열어 둔 채", !CanOpenReadShare())
EndMacro("완료")
Check("7.4.0 EndMacro 뒤 -> 닫힘 + 결과 줄은 쓴 뒤", CanOpenReadShare() && InStr(AutoLog(), "작업 중 줄 (로그 닫기 시험)") && RegExMatch(AutoLog(), "RUN  \[F3 발송업무\] 완료 \(\d+ms\)\r?\n?$"))
Log("다시 쓰기 (닫은 뒤)")
Check("  닫은 뒤 다음 Log가 다시 열어 씀 (그리고 다시 닫음)", InStr(AutoLog(), "다시 쓰기 (닫은 뒤)") && CanOpenReadShare())
BeginMacro("F2 상담입력 2부")
MsgHook := BoxReadHook
StopForBgClickFail({ cx: 1, cy: 1 }, "로그 닫기 시험")
Check("7.4.0 reload 안내창이 떠 있는 동안 로그 파일 닫힘 (실행 표시는 켠 채)", BoxReadable == true && IsMacroRunning == true)
EndMacro("")
BeginMacro("F3 발송업무")
Log("계속 가능 오류 앞 줄")
HandleGlobalError(Error("계속 가능 오류 (로그 닫기 시험)"), "Return")
Check("7.4.0 전역 오류(계속 가능) 뒤 로그 파일 닫힘·실행 표시 유지", CanOpenReadShare() && IsMacroRunning == true)
EndMacro("완료")

; 18) 0.6.0 UI/UX T1 (사용자 선택 2026-11-07): 바탕 안내 - ms 0 안내(작업 진행·콜대기·재확인)를 기억 -> 짧은 툴팁이 끝나면(HideTip) 아직 맞는 것을 다시 (TipSeq 그대로)
global IsWaitingCall := false, StaleRecheck := { active: false }
LastShown() => Shown.Length ? Shown[Shown.Length] : ""
Shown := []
IsWaitingCall := true
Tip("📞 콜대기 안내", 0, "wait")
seq0 := TipSeq
Tip("✅ 짧은 안내", 3000)
HideTip()   ; (타이머 대신 바로 - 시간이 끝난 것과 같음)
Check("T1 짧은 툴팁 끝 -> 콜대기 안내 되살림 · TipSeq는 짧은 툴팁만큼만 (되살림은 안 셈 - 소프트폰 경고 되돌리기 판정)", LastShown() == "📞 콜대기 안내" && TipSeq == seq0 + 1 && TipBg.shown == "wait", LastShown() " / " TipSeq - seq0)
BeginMacro("F2 상담입력 2부")
Tip("🚀 진행 안내", 0)
Tip("ℹ️ 짧게", 1500)
HideTip()
c1 := LastShown()
Tip("✅ 완료 안내", 3000)
EndMacro("완료")
c2 := LastShown()
HideTip()
Check("T1 작업 중 짧은 툴팁 끝 -> 진행 안내 / 완료 툴팁이 보이는 채 작업 끝 -> 그대로, 끝나면 콜대기 안내", c1 == "🚀 진행 안내" && c2 == "✅ 완료 안내" && LastShown() == "📞 콜대기 안내", c1 " / " c2 " / " LastShown())
BeginMacro("상담결과 추천 선택")
Tip("🚀 추천 진행", 0)
EndMacro("완료")
Check("T1 진행 안내가 보이는 채 작업 끝 (EndMacro) -> 바로 콜대기 안내", LastShown() == "📞 콜대기 안내" && TipBg.run == "", LastShown())
Tip("🚀 미리 띄운 진행", 0)   ; F2처럼 작업 시작 전 (runTick -1)
BeginMacro("F2 상담입력 1부")
Tip("ℹ️ 짧게", 1000)
HideTip()
c3 := LastShown()
EndMacro("완료")
Tip("🚀 미리 2", 0)
Tip("⚠️ 시작 전 거절", 3000)   ; 작업 밖 짧은 툴팁 -> 미리 띄운 진행 안내 버림
BeginMacro("F3 발송업무")
Tip("ℹ️ 짧게 2", 1000)
HideTip()
c4 := LastShown()
EndMacro("완료")
Check("T1 작업 시작 전 진행 안내는 그 작업이 이어받음 / 시작 전에 거절되면 버림 (다음 작업에 엉뚱한 진행 안내 없음)", c3 == "🚀 미리 띄운 진행" && c4 == "📞 콜대기 안내", c3 " / " c4)
StaleRecheck := { active: true }
Tip("📞 재확인 안내", 0, "recheck")
Tip("ℹ️ 짧게", 1000)
HideTip()
c5 := LastShown()
StaleRecheck.active := false
Tip("ℹ️ 짧게", 1000)
HideTip()
Check("T1 재확인 중 -> 재확인 안내가 콜대기보다 먼저 / 재확인 끝 -> 콜대기", c5 == "📞 재확인 안내" && LastShown() == "📞 콜대기 안내", c5 " / " LastShown())
Suspend(1)
Tip("ℹ️ 일시정지", 1000)
HideTip()
c6 := TipBg.shown
Suspend(0)
Tip("ℹ️ 다시 가동", 1000)
HideTip()
Check("T1 일시정지 중에는 되살리지 않음 (F1 안내가 맞지 않음) / 다시 켜면 되살림", c6 == "" && LastShown() == "📞 콜대기 안내", c6 " / " LastShown())
BeginMacro("F1 고객정보 추출")
StopMacro("안내창 멈춤 (바탕 안내 시험)", { box: true, boxTitle: "알림" })
Check("T1 안내창 멈춤: 안내창 동안 툴팁 없음 -> 닫힌 뒤 콜대기 안내", Shown[Shown.Length - 1] == "[F1] 안내창 멈춤 (바탕 안내 시험)" && LastShown() == "📞 콜대기 안내", Shown[Shown.Length - 1] " / " LastShown())
IsWaitingCall := false, TipBg.wait := ""
Tip("ℹ️ 짧게", 1000)
HideTip()
Check("T1 콜대기 끝(바탕 비움) -> 짧은 툴팁 끝에 아무것도 안 띄움", TipBg.shown == "" && LastShown() == "ℹ️ 짧게", LastShown())
; 0.9.0 점검 reg-1·csms-6·reg-5: 작업 중에 자동 등록한 창 알림(TipBg.autoNote - WinAutoRegister가 모음)은 다음 결과 안내('✅·⚠️·❌ [작업]') 첫 줄 끝에 한 번 (진행·ℹ️ 안내에는 안 붙음)
TipBg.autoNote := "상담 창·CSMS 창"
Tip("🚀 [F1] 읽는 중", 0)
a1 := LastShown()
Tip("ℹ️ 짧게", 1000)
a2 := LastShown()
Tip("⚠️ [F1] 멈춤: 이유`n할 일", 4000)
a3 := LastShown()
Tip("✅ [F1] 완료", 2000)
a4 := LastShown()
HideTip()
got := a1 "#" a2 "#" a3 "#" a4 "#" TipBg.autoNote
Check("0.9.0 자동 등록 알림: 진행·ℹ️ 안내에는 안 붙음 / 첫 결과 안내 첫 줄 끝에 ' · 상담 창·CSMS 창 자동 등록' 한 번 (둘째 줄 할 일은 그대로) / 다음 결과에는 없음"
    , got == "🚀 [F1] 읽는 중#ℹ️ 짧게#⚠️ [F1] 멈춤: 이유 · 상담 창·CSMS 창 자동 등록`n할 일#✅ [F1] 완료#", got)
; 0.9.0 재점검 code-1·code-2·docs-1·docs-5: 실제 Tip·StopMacro·EndMacro·AutoNoteTail·AutoNoteFlush 블록
TipBg.autoNote := "소프트폰 창"
Tip("⚠️ [변수] 값 없음", 2000, , false)
a1 := LastShown() "|" TipBg.autoNote
TipBg.autoNote := ""
Check("재점검: 거절·경고 툴팁(mem 거짓)에는 꼬리 안 붙음·알림은 남음", a1 == "⚠️ [변수] 값 없음|소프트폰 창", a1)
BeginMacro("F1 업무예약·콜대기")
TipBg.autoNote := "소프트폰 창"   ; (작업 중 자동 등록 - WinAutoRegister가 모음)
StopMacro("CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함", { box: true, boxTitle: "상담 창 등록 필요", todo: "쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1" })
b1 := Shown[Shown.Length] "|" TipBg.autoNote "|" HudStat.last
Tip("⚠️ [변수] 값 없음", 2000, , false)
b2 := LastShown()
HideTip()
Check("재점검: 작업 중 알림 -> 안내창 멈춤 첫 줄 끝에 꼬리·마지막 결과에도·알림 비움 / 다음 거절 툴팁에는 꼬리 없음"
    , b1 "#" b2 == "[F1] CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함 · 소프트폰 창 자동 등록`n쓸 상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1||⚠️ [F1] 멈춤 (로그 확인) · 소프트폰 창 자동 등록#⚠️ [변수] 값 없음", b1 " # " b2)
BeginMacro("F1 고객정보 추출")
TipBg.autoNote := "상담 창·CSMS 창"
StopMacro("CSMS 조회 못 함 (시험)", { result: "완료(CSMS 조회 못 함)", tipWord: "CSMS 못 함" })
c1 := LastShown() "|" TipBg.autoNote
HideTip()
Check("재점검: 완료 꼴 멈춤 툴팁 첫 줄에 꼬리 한 번", c1 == "⚠️ [F1] 완료 - CSMS 못 함 (로그 확인) · 상담 창·CSMS 창 자동 등록|", c1)
; 결과 툴팁 없이 끝나는 작업(F1 업무예약·콜대기) -> EndMacro 0.3초 뒤 짧은 툴팁 한 번 -> 끝나면 콜대기 바탕 안내로
IsWaitingCall := true
BeginMacro("F1 업무예약·콜대기")
TipBg.autoNote := "상담 창·소프트폰 창"
EndMacro("완료")
Tip("📞 콜대기 안내", 0, "wait")   ; (StartSoftphoneCallWatcher가 띄우는 바탕 안내)
d0 := LastShown()
Sleep(450)
d1 := LastShown() "|" TipBg.autoNote
HideTip()
d2 := LastShown()
Check("재점검: EndMacro 뒤 남은 알림 -> 0.3초 뒤 짧은 툴팁 '✅ 상담 창·소프트폰 창 자동 등록' 한 번·비움 -> 끝나면 콜대기 안내로 (꼬리 두 번 안 붙음)"
    , d0 "#" d1 "#" d2 == "📞 콜대기 안내#✅ 상담 창·소프트폰 창 자동 등록|#📞 콜대기 안내", d0 " # " d1 " # " d2)
TipBg.autoNote := "상담 창"
IsMacroRunning := true
AutoNoteFlush()
e1 := TipBg.autoNote
IsMacroRunning := false
TipBg.autoNote := ""
Check("재점검: 다음 작업이 이미 돌면 AutoNoteFlush는 띄우지 않고 남김 (그 작업 결과에 붙음)", e1 == "상담 창", e1)
IsWaitingCall := false, TipBg.wait := ""

; 19) 0.6.0 상태 줄 (사용자 선택 2026-11-07 '툴팁 -> HUD 상태 줄'): HUD가 보이면 툴팁 대신 상태 줄 (그리기는 가짜 HudStatusDraw - tests\status_fake.ahk)
;  - 짧은 안내가 끝나면 바탕 안내, 없으면 '마지막 결과 흐리게'(rest) / 진행 안내는 마지막 결과로 남기지 않음 / HUD가 숨으면 예전처럼 툴팁 / TipSeq는 Tip마다 그대로
global HudGui := { Hwnd: 1 }, HudHiddenByUser := false, StatusLog := []
Shown := [], HudStat.last := "", HudStat.src := "", HudStat.text := ""
IsWaitingCall := true
seq1 := TipSeq
Tip("📞 콜대기 안내", 0, "wait")
s1 := HudStat.src ":" HudStat.text
Tip("✅ [F2] 완료", 3000)
s2 := HudStat.src ":" HudStat.text "|" HudStat.last
HideTip()
s3 := HudStat.src ":" HudStat.text "|" (TipSeq - seq1)
got := s1 " # " s2 " # " s3 " # " Shown.Length
Check("상태 줄: 바탕 안내(bg)·짧은 안내(tip) -> 상태 줄 / 끝 -> 콜대기 안내로 / 결과는 마지막 결과로 기억 / TipSeq는 Tip만큼 / 툴팁 없음", got == "bg:📞 콜대기 안내 # tip:✅ [F2] 완료|✅ [F2] 완료 # bg:📞 콜대기 안내|2 # 0", got)
IsWaitingCall := false, TipBg.wait := ""
Tip("ℹ️ 짧게", 1000)
HideTip()
s4 := HudStat.src ":" HudStat.text
BeginMacro("F2 상담입력 2부")
Tip("🚀 [F2] 입력 중", 0)
s5 := HudStat.src ":" HudStat.text
EndMacro("중단 - 시험")
s6 := HudStat.src ":" HudStat.text "|" HudStat.last
got := s4 " # " s5 " # " s6
Check("상태 줄: 바탕 안내 없음 -> 마지막 결과 흐리게(rest) / 진행 안내가 보이는 채 작업 끝 -> 진행 안내를 남기지 않고 마지막 결과", got == "rest:✅ [F2] 완료 # bg:🚀 [F2] 입력 중 # rest:✅ [F2] 완료|✅ [F2] 완료", got)
Tip("⚠️ [F2] 멈춤: 이유`n할 일", 8000)
s7 := HudStat.text "|" HudStat.last
TipHideNow()
s8 := HudStat.src ":" HudStat.text
HudHiddenByUser := true   ; F8 일시정지·F7 끔 -> 툴팁 길 (상태 줄은 그대로)
Tip("ℹ️ 일시정지", 1000)
s9 := LastShown() "|" HudStat.src
HudHiddenByUser := false
got := s7 " # " s8 " # " s9
Check("상태 줄: 두 줄 멈춤 안내도 그대로 넘김(그리기가 둘째 줄을 할 일로) · 결과 기억 / 바로 숨김 -> 마지막 결과 / HUD 숨음 -> 툴팁", got == "⚠️ [F2] 멈춤: 이유`n할 일|⚠️ [F2] 멈춤: 이유`n할 일 # rest:⚠️ [F2] 멈춤: 이유`n할 일 # ℹ️ 일시정지|rest", got)
; 점검 A1: 안내창 멈춤(box)은 Tip을 부르지 않음 -> 그래도 이번 멈춤을 마지막 결과로 (앞 작업 '✅ 완료'가 흐리게 남지 않게)
HudStat.last := "✅ [F1] 완료 - 앞 고객", Shown := []
BeginMacro("F1 고객정보 추출")
StopMacro("인입번호 못 찾음 (A1 시험)", { box: true, boxTitle: "알림" })
got := HudStat.last " # " HudStat.src ":" HudStat.text
Check("점검 A1: 안내창 멈춤 뒤 마지막 결과 = 이번 멈춤 (상태 줄도 그 멈춤 흐리게)", got == "⚠️ [F1] 멈춤 (로그 확인) # rest:⚠️ [F1] 멈춤 (로그 확인)", got)
; 점검 C5·A3: 짧은 안내(Tip)와 HUD 칸 복사 안내(HudTip)가 서로를 일찍 지우지 않음
HudStat.last := "✅ [F2] 완료"
Tip("✅ [F2] 완료", 3000)
HudTip("📋 전화번호 복사", 1200)
HideTip()                                  ; (앞 짧은 안내 타이머가 먼저 끝남 - 복사 안내는 그대로)
c1 := HudStat.src ":" HudStat.text
HudTipHide()                               ; 복사 안내 끝 -> 짧은 안내도 이미 끝 -> 마지막 결과
c2 := HudStat.src ":" HudStat.text
Tip("📞 [F1] 통화 연결 - 열린 창을 닫으면 기록", 4000)
HudTip("📋 전화번호 복사", 1200)
HudTipHide()                               ; 복사 안내가 먼저 끝남 -> 시간이 남은 짧은 안내를 되살림
c3 := HudStat.src ":" HudStat.text
HideTip()
c4 := HudStat.src ":" HudStat.text
SetTimer(HideTip, 0), SetTimer(HudTipHide, 0)
got := c1 " # " c2 " # " c3 " # " c4
Check("점검 C5·A3: 앞 안내 끝이 복사 안내를 안 지움 / 복사 안내 끝 -> 남은 짧은 안내 되살림 -> 그 안내 끝에 마지막 결과", got == "hud:📋 전화번호 복사 # rest:✅ [F2] 완료 # tip:📞 [F1] 통화 연결 - 열린 창을 닫으면 기록 # rest:✅ [F2] 완료", got)
; C7 (사용자 선택 2026-11-07 '작업 결과만 남김'): 거절 안내는 넷째 인자 거짓 -> 정한 시간만 보이고 마지막 결과로 기억하지 않음
HudStat.last := "⚠️ [F2] 완료 - AI 추천은 직접"
Tip("⚠️ [변수] 값 없음", 1500, , false)
r1 := HudStat.src ":" HudStat.text
HideTip()
r2 := HudStat.src ":" HudStat.text
Tip("✅ [변수] 모두 삭제", 2000)
r3 := HudStat.last
SetTimer(HideTip, 0)
got := r1 " # " r2 " # " r3
Check("C7: 거절 안내(기억 안 함)는 보이기만 하고 끝나면 앞 작업 결과 그대로 / 작업 결과는 기억", got == "tip:⚠️ [변수] 값 없음 # rest:⚠️ [F2] 완료 - AI 추천은 직접 # ✅ [변수] 모두 삭제", got)
srcC7 := FileRead(A_ScriptDir "\..\salesforce_auto_v7.ahk", "UTF-8"), c7n := 0
for t in ['Tip("⚠️ 다른 작업 중 - 끝난 뒤 다시", 1500, , false)', 'Tip("⚠️ [변수] 값 없음", 1500, , false)', 'Tip("⚠️ [F2] 다른 작업 중 - 끝난 뒤 F2 다시", 3000, , false)', 'Tip("⚠️ [F2] 1부 결과 만료 - F2 다시", 2000, , false)'
    , 'Tip("⚠️ [추천] 메인 상담창 없음 - Alt+Q로 등록", 2000, , false)', 'Tip("❌ 선입력 취소", 2000, , false)', 'Tip(msg, 3000, , false)', 'hudOffNote, 3000, , false)']
    c7n += InStr(srcC7, t) ? 1 : 0
Check("C7: 실행 파일의 거절·준비(시작 '준비'·창 등록) 안내는 기억 안 함 표시 (8곳 표본) / 작업 결과(StopMacro·F3 끝·Shift+F1 탭 못 가림 - 점검 F1)는 표시 없음 / 비상 중지 뒤 시작 안내는 따로 기억 (점검 F2)"
    , c7n "|" (InStr(srcC7, "Tip(tipText, LogEnabled ? Min(OptGet(opt, `"ms`", 4000), 6000) : 8000, `"`", true, true, rawTip)") ? 1 : 0) "|" (InStr(srcC7, "Tip(msg tail, (tail != `"`") ? Max(ms, 3000) : ms)") ? 1 : 0)
    . "|" (InStr(srcC7, "Tip(`"⚠️ [Shift+F1] 고객 통합 관리 탭에서 Shift+F1`", 3000)") && !InStr(srcC7, "고객 통합 관리 탭에서 Shift+F1`", 3000, , false)") ? 1 : 0) "|" (InStr(srcC7, "if (stopLine != `"`")") && InStr(srcC7, "    HudStatusRemember(stopLine)") ? 1 : 0) == "8|1|1|1|1", c7n)
HudGui := "", StatusLog := []

; 0.10.0 단축키 표 (사용자 2026-11-10): 툴팁·멈춤 할 일의 키 이름을 바뀐 키로 (KeyText - 툴팁 머리 [작업]은 작업 이름이라 그대로)
kb := KeysDefaultBind(), kb["REG"] := "^F9", kb["J2"] := "^F2"
KeysSet(kb)
Shown := []
Tip("⚠️ [F2] 다른 작업 중 - 끝난 뒤 F2 다시 (Alt+Q)", 1000, , false)
Check("0.10.0 Tip: 바뀐 키 이름 (머리 [F2]는 그대로)", Shown.Length && Shown[Shown.Length] == "⚠️ [F2] 다른 작업 중 - 끝난 뒤 Ctrl+F2 다시 (Ctrl+F9)", Shown.Length ? Shown[Shown.Length] : "")
Shown := []
StopMacro("단축키 시험 멈춤", { run: "F2 상담입력 1부", box: true, todo: "Alt+Q로 상담 창 등록 뒤 F2" })
boxT := ""
for x in Shown
    boxT .= x " # "
Check("0.10.0 멈춤 할 일: 바뀐 키 이름 (안내창 둘째 줄)", InStr(boxT, "Ctrl+F9로 상담 창 등록 뒤 Ctrl+F2") > 0, boxT)
KeysSet(KeysDefaultBind())
Shown := []
Tip("⚠️ [F2] 끝난 뒤 F2 다시 (Alt+Q)", 1000, , false)
Check("0.10.0 기본값이면 툴팁 글 그대로", Shown.Length && Shown[Shown.Length] == "⚠️ [F2] 끝난 뒤 F2 다시 (Alt+Q)", Shown.Length ? Shown[Shown.Length] : "")
; 0.10.0 점검 txt-1·txt-2·txt-6: 멈춤 툴팁은 한 번만 바꿔 끼움 · 길어진 키 이름을 자르지 않음 · STOP 줄의 이미 끝난 일도 같은 키
kb := KeysDefaultBind(), kb["J1"] := "F2", kb["J2"] := "F1"
KeysSet(kb), LogEnabled := false, Shown := []
StopMacro("단축키 시험 2", { run: "F1 업무예약·콜대기", todo: "소프트폰의 업무예약 체크·콜대기를 확인한 뒤 F1" })
lastT := Shown.Length ? Shown[Shown.Length] : ""
Check("txt-1 멈춤 툴팁(로그 끔): 맞바꾼 F1->F2가 한 번만 (두 번 바꿔 F1로 되돌아가지 않음)", InStr(lastT, "확인한 뒤 F2") > 0, lastT)
kb := KeysDefaultBind(), kb["REG"] := "^+F11", kb["J1"] := "^+F1"
KeysSet(kb), Shown := []
StopMacro("단축키 시험 3", { run: "F1 직전 고객 화면 재확인", todo: "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 F1" })
lastT := Shown.Length ? Shown[Shown.Length] : ""
Check("txt-2 길어진 키 이름이 둘째 줄에서 잘리지 않음 (한도 = 40 + 늘어난 글자)", InStr(lastT, "Ctrl+Shift+F11로 세일즈포스 창을 상담 창으로 다시 등록 뒤 Ctrl+Shift+F1") && !InStr(lastT, "…"), lastT)
LogEnabled := true
kb := KeysDefaultBind(), kb["J3"] := "^F3"
KeysSet(kb), Shown := []
StopMacro("단축키 시험 4", { run: "F3 발송업무", done: "F3를 다시 눌러 주세요", todo: "발송 내역 확인 뒤 F3" })
al := AutoLog()
Check("txt-6 로그 STOP 줄의 이미 끝난 일·TODO 줄이 같은 키 (조사도 - Ctrl+F3을)", InStr(al, "Ctrl+F3을 다시 눌러 주세요") && InStr(al, "TODO [F3] 발송 내역 확인 뒤 Ctrl+F3"), "")
KeysSet(KeysDefaultBind())
; 재점검 rt-3: HUD 마지막 결과·짧은 안내 되살리기는 바꾸기 전 글을 기억 -> [저장]으로 키를 바꾼 뒤 보일 때 새 키
kb := KeysDefaultBind(), kb["J2"] := "^F2"
KeysSet(kb)
Tip("✅ [F2] 끝 - 다음은 F2", 1000)
lastRaw := HudStat.last
kb := KeysDefaultBind(), kb["J2"] := "!F2"
KeysSet(kb)
Check("rt-3 마지막 결과는 바꾸기 전 글로 기억 -> 키를 바꾼 뒤 보일 때 새 키 (Alt+F2)", lastRaw "|" KeyText(HudStat.last, true), "✅ [F2] 끝 - 다음은 F2|✅ [F2] 끝 - 다음은 Alt+F2")
KeysSet(KeysDefaultBind())
P("---- 오류 파일 목록 ----")
for x in ErrFiles()
    P("   " x)
ExitApp(0)

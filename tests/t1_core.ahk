#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [1단계 흉내 실행] 실제 salesforce_auto_v7.ahk에서 뗀 블록(t1_blocks.ahk - extract_blocks.ps1 -Fake)으로 멈춤 한 길을 돌려 봄
;  - 안내창·툴팁은 가짜(FakeMsgBox·FakeToolTip)가 출력만 함 / 클립보드·키·창 조작 없음 / 화면 읽기 없음
#Include %A_ScriptDir%\t1_blocks.ahk
global ScriptVersion := "7.0.0", HKLibVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", WaitScale := 1.0, BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\logs_t1", LastPasteTick := 0, TipSeq := 0   ; (TipSeq: 라이브러리 Tip 순번 - 3차 점검 T1)
global Shown := [], MsgHook := 0, HookFile := ""
P(s) => FileAppend(s "`n", "*", "UTF-8")
FakeToolTip(t := "", *) {
    global Shown
    if (t != "")
        Shown.Push(t), P("   [툴팁] " StrReplace(t, "`n", " / "))
}
FakeMsgBox(t := "", title := "", *) {
    global Shown, IsConfirming
    Shown.Push(t)
    P("   [안내창 '" title "' IsConfirming=" IsConfirming "] " StrReplace(t, "`n", " / "))
    global MsgHook
    if IsObject(MsgHook) {   ; 안내창이 떠 있는 동안 끼어든 스레드 흉내 (점검 A3)
        h := MsgHook, MsgHook := 0
        h.Call()
    }
    return "OK"
}
LoadOptions() => 0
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
Check(name, ok) => P((ok ? "통과 " : "실패 ") name)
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
Check("안내 끝에 기록 파일", InStr(Shown[Shown.Length], "(기록: " f3 ")") > 0)
EndMacro("중단 - finally 두 번째 (기록 안 돼야 함)")
lg := AutoLog()
Check("RUN 중단 줄 1번", CountIn(lg, "RUN  [F2 상담입력 1부] 중단 - 구독계약번호 칸 커서 확인 안 됨") == 1)
Check("두 번째 EndMacro 무동작", !InStr(lg, "finally 두 번째"))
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
c := StopMacro("업무.txt 기록 실패", { run: "F1 고객정보 추출", box: true, tip: "⚠️ 업무.txt에 01098765432 기록 실패", boxTitle: "F1 멈춤" })
cb := (c != "") ? FileRead(LogDir "\" c, "UTF-8") : ""
Check("run 이름 기록", InStr(cb, "작업: F1 고객정보 추출 (작업이 끝난 뒤 기록)") > 0)
Check("안내창 뒤 IsConfirming 꺼짐", IsConfirming == false)
Check("안내창 번호는 파일에 없음", !InStr(cb, "01098765432") && !InStr(cb, "010***32"))
d := StopMacro("한 번 더", { run: "F1 고객정보 추출" })
Check("run 길도 같은 작업 두 번째는 파일 없음", d == "")

; 6) 전역 오류 (실행 중 -> 표시 꺼짐 / Return -> 그대로)
BeginMacro("F3 발송업무")
SetStep("제목 입력")
r := HandleGlobalError(Error("시험 오류"), "Exit")
Check("전역 오류 반환 false·실행 표시 꺼짐", r == false && IsMacroRunning == false && MacroName == "")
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
LogEnabled := true

; 8) reload 길 (SafeClick 실패·포커스 잃음)
BeginMacro("F2 상담입력 2부", true)
SetStep("증상 선택")
BgStopNote := "서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요."
StopForBgClickFail({ cx: 10, cy: 20 }, "찾아 둔 요소가 없음")
Check("reload 길: 실행 표시 켠 채 비상 중지로", IsMacroRunning == true && StopRecorded == true)
Check("reload 안내창에 이미 끝난 일·기록", InStr(Shown[Shown.Length], "다시 저장하지 마세요") && InStr(Shown[Shown.Length], "(기록: ") && InStr(Shown[Shown.Length], "단계: 증상 선택"))
EndMacro("")
BeginMacro("F3 발송업무")
StopForFocusLost(0, true)
Check("포커스 잃음 기록", InStr(AutoLog(), "포커스 잃음(클릭 전) - 앞 창 알 수 없음") > 0)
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
r1Outer := StopMacro("재확인 10초 동안 화면이 직전 고객 번호 그대로", { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", tip: "재확인 멈춤 안내", els: r1Els })
Check("R1 끼어든 작업 멈춤 뒤 실행 표시 꺼짐·새 작업 가능", IsMacroRunning == false && MacroName == "" && CanStartMacro(true))
Check("R1 끼어든 작업 안내 1번 (재확인 안내는 생략 - 덮지 않음)", Shown.Length == 1 && InStr(Shown[1], "F3 멈춤 안내"))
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
Check("A3 같은 작업 처리 중 끼어든 멈춤은 기록(STOP 줄)만 - 바깥 작업은 끝까지 정리·안내 1번", InStr(AutoLog(), "타이머 멈춤(작업 중)") && Shown.Length == 1 && InStr(Shown[1], "F2 멈춤 안내") && IsMacroRunning == false)
P("---- 오류 파일 목록 ----")
for x in ErrFiles()
    P("   " x)
ExitApp(0)

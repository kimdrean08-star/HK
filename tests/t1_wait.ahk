#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [점검 모드 ② 흉내 실행] 라이브러리 WaitUntil의 단계 통과 기록 'WAIT [작업] 단계 | 통과 Nms / 한도 Mms' · '| 시간 초과 Mms'
;  - 실제 블록 t1_blocks.ahk (make_t1.ps1 - WaitUntil·StepWaitLog·Log·BeginMacro·SetStep·EndMacro) / 창·키·화면 읽기 없음
;  - 적는 경우: 작업 실행 중 + 한도 300ms 이상 + [옵션] 단계기록 켜기 (StepLogOn) / 안 적는 경우: 한도 300ms 미만·작업 밖·끄기·중지로 끝남
#Include %A_ScriptDir%\t1_blocks.ahk
global ScriptVersion := "7.0.0", HKLibVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", WaitScale := 1.0, BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\logs_t1w", LastPasteTick := 0, StepLogOn := true
P(s) => FileAppend(s "`n", "*", "UTF-8")
FakeToolTip(*) => 0
FakeMsgBox(*) => "OK"
LoadOptions() => 0
EmergencyStopMacro(cause := "") => 0
AutoLog() => FileExist(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log") ? FileRead(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log", "UTF-8") : ""
CountIn(hay, needle) {
    StrReplace(hay, needle, "", true, &n)
    return n
}
global PassN := 0, FailN := 0
Check(name, ok, info := "") {
    global PassN, FailN
    if (ok)
        PassN++
    else
        FailN++, P("실패 " name ((info != "") ? " | " info : ""))
}
try DirDelete(LogDir, true)

BeginMacro("F2 상담입력 1부")
SetStep("구독여부 콤보")
global k := 0
Twice() {                                                           ; 두 번째 확인에서 통과
    global k
    k++
    return (k >= 2)
}
r := WaitUntil(Twice, 1500, 10, 1)
Check("1 통과 -> 반환 참", r)
SetStep("Y 반영")
r := WaitUntil(() => false, 300, 20, 2)                             ; 시간 초과 (한도 300 = 적는 한도 그대로)
Check("2 시간 초과 -> 0", !r)
SetStep("짧은 대기")
WaitUntil(() => true, 299, 10, 1)                                   ; 한도 300ms 미만 -> 안 적음
StepLogOn := false
SetStep("끄기")
WaitUntil(() => true, 1000, 10, 1)                                  ; [옵션] 단계기록 = 끄기 -> 안 적음
StepLogOn := true
SetStep("")
WaitUntil(() => true, 1000, 10, 1)                                  ; 단계 이름 없음 -> '-'
EndMacro("완료")
WaitUntil(() => true, 1000, 10, 1)                                  ; 작업 밖 (감시 타이머처럼) -> 안 적음 (실행 중 표시가 꺼져 있으면 바로 0)
BeginMacro("F3 발송업무")
SetStep("제목 입력")
Stopper() {                                                         ; 대기 중 비상 중지 흉내 (실행 중 표시가 꺼짐)
    global IsMacroRunning
    IsMacroRunning := false
    return false
}
WaitUntil(Stopper, 1000, 10, 3)                                     ; 중지로 끝남 -> 안 적음
lg := AutoLog()
Check("3 통과 줄 형식", RegExMatch(lg, "m)WAIT \[F2 상담입력 1부\] 구독여부 콤보 \| 통과 \d+ms / 한도 1500ms$"), lg)
Check("4 시간 초과 줄 형식", RegExMatch(lg, "m)WAIT \[F2 상담입력 1부\] Y 반영 \| 시간 초과 300ms$"))
Check("5 한도 300ms 미만은 안 적음", !InStr(lg, "짧은 대기"))
Check("6 [옵션] 단계기록 끄기면 안 적음", !InStr(lg, "] 끄기 |"))
Check("7 단계 이름 없으면 '-'", InStr(lg, "WAIT [F2 상담입력 1부] - | 통과"))
Check("8 작업 밖·중지로 끝난 대기는 안 적음", CountIn(lg, "WAIT ") == 3 && !InStr(lg, "F3 발송업무] 제목 입력"))
try DirDelete(LogDir, true)
P("t1_wait: 통과 " PassN " / 실패 " FailN)
ExitApp(FailN ? 1 : 0)

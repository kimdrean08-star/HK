#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [점검 모드 ② 흉내 실행] 라이브러리 WaitUntil의 단계 통과 기록 'WAIT [작업] 단계 | 통과 Nms / 한도 Mms' · '| 시간 초과 Mms'
;  - 실제 블록 t1_blocks.ahk (make_t1.ps1 - WaitUntil·StepWaitLog·Log·BeginMacro·SetStep·EndMacro) / 창·키·화면 읽기 없음
;  - 적는 경우: 작업 실행 중 + 한도 300ms 이상 + [옵션] 단계기록 켜기 (StepLogOn) / 안 적는 경우: 한도 300ms 미만·작업 밖·끄기·중지로 끝남
;  - 3차 점검: T3 부른 곳 줄 번호 '@줄'(래퍼 WaitStableRect를 건너뜀 - WaitOrStop은 최적화 ENG-7로 라이브러리에서 뺌) / T4 WaitStableRect는 한 줄(확인 스캔까지 본 결과)·'보완' 대기·기록 끄기 / T7 점검_*.log 보관일 정리
#Include %A_ScriptDir%\생성\t1_blocks.ahk
class FlowScan {   ; (0.6.0 전반 점검 A7) ErrDecisionLines가 FlowScan.StopFacts를 바로 부름 -> 가짜 (흐름 해석 줄 없음 - 예전 훅 StopFactsFn = 0과 같음)
    static StopFacts() => []
}
KeyQueueOnEnd(*) => 0   ; 7.7.0 선입력: EndMacro가 작업의 첫 끝에 부름 (선입력 시험은 t10_keyq)
global ScriptVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", WaitScale := 1.0, BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\생성\logs_t1w", LastPasteTick := 0, StepLogOn := true
P(s) => FileAppend(s "`n", "*", "UTF-8")
FakeToolTip(*) => 0
FakeMsgBox(*) => "OK"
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
ln1 := A_LineNumber + 1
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
Check("3 통과 줄 형식 + 부른 줄 번호 (T3)", RegExMatch(lg, "m)WAIT \[F2 상담입력 1부\] 구독여부 콤보 @" ln1 " \| 통과 \d+ms / 한도 1500ms$"), lg)
Check("4 시간 초과 줄 형식", RegExMatch(lg, "m)WAIT \[F2 상담입력 1부\] Y 반영 @\d+ \| 시간 초과 300ms$"))
Check("5 한도 300ms 미만은 안 적음", !InStr(lg, "짧은 대기"))
Check("6 [옵션] 단계기록 끄기면 안 적음", !InStr(lg, "] 끄기 |"))
Check("7 단계 이름 없으면 '-' (줄 번호로 가림)", RegExMatch(lg, "WAIT \[F2 상담입력 1부\] - @\d+ \| 통과"))
Check("8 작업 밖·중지로 끝난 대기는 안 적음", CountIn(lg, "WAIT ") == 3 && !InStr(lg, "F3 발송업무] 제목 입력"))
; ---- 3차 점검 T3·T4·T7 (같은 로그 파일에 이어 씀 - 쓰는 중에 지우면 Log의 열린 파일이 사라져 못 읽음) ----
BeginMacro("F3 발송업무")
global sx := 0, s0 := A_TickCount
Moving() {                                                          ; 한도(300ms) 끝 무렵 멈추는 대상 - 한도 안·한도 뒤 확인 스캔 중 어디서 통과해도 '통과' 한 줄
    global sx, s0
    sx := (A_TickCount - s0 < 270) ? A_TickCount : 999
    return { x: sx, y: 1, w: 10, h: 10, cx: sx + 5, cy: 6 }
}
SetStep("위치 안정")
ln3 := A_LineNumber + 1
rs := WaitStableRect(Moving, 300, &seen)
SetStep("위치 안 멈춤")
global mv := 0
Never() {
    global mv
    mv += 10                                                        ; 2px 넘게 움직임 (WaitStableRect 같은 위치 허용 2px)
    return { x: mv, y: 1, w: 10, h: 10, cx: mv + 5, cy: 6 }
}
WaitStableRect(Never, 300, &seen2)
SetStep("위치 이어받기")   ; 0.18.0 F2 'Y': 앞에서 찾은 위치(first)를 첫 비교 대상으로 - 스캔 1번 줄임
global fixN := 0
Fixed() {
    global fixN
    fixN += 1
    return { x: 5, y: 1, w: 10, h: 10, cx: 10, cy: 6 }
}
tF := A_TickCount
rsF := WaitStableRect(Fixed, 300, &seenF, 2, { x: 6, y: 1, w: 10, h: 10 })
msF := A_TickCount - tF
fixN1 := fixN, fixN := 0
rsN := WaitStableRect(() => 0, 300, &seenN, 2, { x: 6, y: 1, w: 10, h: 10 })
rsG := WaitStableRect(Fixed, 300, &seenG)
fixN2 := fixN, fixN := 0
rsH := WaitStableRect(Fixed, 300, &seenH, 2, { x: 50, y: 1, w: 10, h: 10 })
fixN3 := fixN
SetStep("보완")
WaitUntil(() => false, 300, 20, 2, "보완")
SetStep("기록 끔")
WaitUntil(() => true, 1000, 10, 1, false)
EndMacro("완료")
lg := AutoLog()
Check("11 WaitStableRect 통과 = '통과' 한 줄, 시간 초과 줄 없음 (T4)", IsObject(rs) && RegExMatch(lg, "m)WAIT \[F3 발송업무\] 위치 안정 @" ln3 " \| 통과 \d+ms / 한도 300ms") && CountIn(lg, "위치 안정 @") == 1 && !InStr(lg, "위치 안정 @" ln3 " | 시간 초과"))
Check("12 WaitStableRect 실패 = '시간 초과' 한 줄", CountIn(lg, "위치 안 멈춤 @") == 1 && InStr(lg, "위치 안 멈춤 @") && RegExMatch(lg, "위치 안 멈춤 @\d+ \| 시간 초과 300ms"))
Check("12b 0.18.0 WaitStableRect first: 2px 안이면 첫 스캔에서 통과(스캔 1번) / 안 넘기면 2번 / 멀면 2번(처음부터 비교)"
    , IsObject(rsF) && fixN1 == 1 && seenF && IsObject(rsG) && fixN2 == 2 && IsObject(rsH) && fixN3 == 2, fixN1 " / " fixN2 " / " fixN3)
Check("12c 0.18.0 점검: first를 넘겨도 그 뒤 한 번도 못 찾으면 seen 거짓 ('못 찾음' 이유 그대로) / 첫 스캔 전 60ms 쉼"
    , !IsObject(rsN) && !seenN && msF >= 55, (seenN ? "seen 참" : "seen 거짓") " / " msF "ms")
Check("13 '보완' 대기 = 보완 대기 끝 (시간 초과 아님)", RegExMatch(lg, "보완 @\d+ \| 보완 대기 끝 300ms") && !RegExMatch(lg, "] 보완 @\d+ \| 시간 초과"))
Check("14 기록 끔(false) = 안 적음", !InStr(lg, "기록 끔"))
; T7: 보관일이 지난 점검 파일도 정리 (오류·실행 로그와 같은 보관일)
DirCreate(LogDir)
FileAppend("x", LogDir "\점검_20200101_000000_v7.0.0.log", "UTF-8"), FileSetTime(DateAdd(A_Now, -30, "Days"), LogDir "\점검_20200101_000000_v7.0.0.log", "M")
FileAppend("x", LogDir "\점검_새것_v7.0.0.log", "UTF-8")
CleanupOldLogs(14)
Check("15 보관일 지난 점검_*.log 지움·새 것은 남김 (T7)", !FileExist(LogDir "\점검_20200101_000000_v7.0.0.log") && FileExist(LogDir "\점검_새것_v7.0.0.log"))
try DirDelete(LogDir, true)
P("t1_wait: 통과 " PassN " / 실패 " FailN)
ExitApp(FailN ? 1 : 0)

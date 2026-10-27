#Requires AutoHotkey v2.0
global HKLibVersion := "7.4.0"
if (Ord("한") != 0xD55C) {
SplitPath(A_LineFile, &hkLibFile)
MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"
. hkLibFile "`n"
. "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
ExitApp()
}
global LogDir              := A_ScriptDir "\logs"
global LogEnabled          := true
global IsMacroRunning      := false
global MacroName           := ""
global MacroStartTick      := 0
global BgStopNote          := ""
global MacroStep           := ""
global RunLog              := []
global RunLogDrop          := 0
global RunLogName          := ""
global StopRecorded        := false
global StopRecordedFor     := ""
global LastStopFile        := ""
global IsConfirming        := false
global LastPasteTick       := 0
global TipSeq              := 0
global TargetChromeHwnd    := 0
global SoftphoneChromeHwnd := 0
global WaitScale           := 1.0
global StepLogOn           := true
global StopFactsFn         := 0
GroupAdd("SfBrowser", "ahk_exe chrome.exe")
Tip(msg, ms := 2000) {
global TipSeq
TipSeq += 1
ToolTip(msg)
SetTimer(HideTip, (ms > 0) ? -ms : 0)
}
HideTip() => ToolTip()
KStr(hex) {
s := ""
Loop StrLen(hex) // 4
s .= Chr(Integer("0x" SubStr(hex, A_Index * 4 - 3, 4)))
return s
}
WaitUntil(fn, timeoutMs, intervalMs := 50, minTries := 3, stepLog := true) {
global IsMacroRunning, StepLogOn
start := A_TickCount
logIt := (stepLog && IsSet(StepLogOn) && StepLogOn && IsMacroRunning && timeoutMs >= 300)
Loop {
if (!IsMacroRunning)
return 0
t0 := A_TickCount
if (r := fn()) {
if (logIt)
StepWaitLog("통과 " (A_TickCount - start) "ms / 한도 " timeoutMs "ms" ((stepLog == "보완") ? " (보완)" : ""))
return r
}
if ((A_TickCount - start) >= timeoutMs && A_Index >= minTries) {
if (logIt)
StepWaitLog((stepLog == "보완") ? "보완 대기 끝 " timeoutMs "ms (결과를 안 써도 되는 대기 - 시간 초과 아님)" : "시간 초과 " timeoutMs "ms")
return 0
}
Sleep(Max(intervalMs, Min(200, (A_TickCount - t0) // 3)))
}
}
StepWaitLog(res) {
global MacroName, MacroStep
at := ""
try {
for ln in StrSplit(Error("").Stack, "`n", "`r") {
if !RegExMatch(ln, "^(.*) \((\d+)\) : \[([^\]]*)\]", &mm)
continue
if (mm[3] ~= "^(StepWaitLog|WaitUntil|WaitFocus|WaitStableRect)$")
continue
at := " @" ((mm[1] = A_LineFile) ? "lib" : "") mm[2]
break
}
}
try Log("WAIT [" MacroName "] " ((MacroStep != "") ? MacroStep : "-"), at " | " res)
}
WaitStableRect(scanFn, timeoutMs, &seen := false, tolPx := 2) {
global IsMacroRunning, StepLogOn
prev := 0, found := false, start := A_TickCount
IsStable() {
rc := scanFn()
if !IsObject(rc) {
prev := 0
return 0
}
found := true
same := (IsObject(prev) && Abs(rc.x - prev.x) <= tolPx && Abs(rc.y - prev.y) <= tolPx
&& Abs(rc.w - prev.w) <= tolPx && Abs(rc.h - prev.h) <= tolPx)
prev := rc
return same ? rc : 0
}
r := WaitUntil(IsStable, timeoutMs, 60, 2, false)
late := false
if (!r && IsObject(prev) && IsMacroRunning) {
Sleep(60)
r := IsStable(), late := r ? true : false
}
seen := found
if (IsSet(StepLogOn) && StepLogOn && IsMacroRunning && timeoutMs >= 300)
StepWaitLog(r ? "통과 " (A_TickCount - start) "ms / 한도 " timeoutMs "ms" (late ? " (한도 뒤 확인 스캔)" : "") : "시간 초과 " timeoutMs "ms")
return r
}
WaitMs(ms) {
global WaitScale
return Round(ms * WaitScale)
}
OptGet(opt, k, d := "") => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d
CanStartMacro(quiet := false) {
global IsMacroRunning, IsConfirming
if (IsMacroRunning || IsConfirming) {
if (!quiet)
Tip("⏳ 다른 작업 진행 중 - 끝난 뒤 다시", 1500)
return false
}
return true
}
MacroShortName(name) {
static table := [["F1", "F1"], ["F2", "F2"], ["F3", "F3"], ["F4", "F4"], ["상담결과 추천", "추천"]
, ["이력셋", "이력셋"], ["변수", "변수"], ["빈 변수", "변수"], ["점검", "점검"]]
for pair in table
if (SubStr(name, 1, StrLen(pair[1])) = pair[1])
return pair[2]
return (Trim(name) != "") ? StrSplit(Trim(name), " ")[1] : "HK"
}
BeginMacro(name, keepRunLog := false) {
global IsMacroRunning, MacroName, MacroStartTick, MacroStep, BgStopNote, StopRecorded, StopRecordedFor, RunLog, RunLogDrop, RunLogName, LastStopFile
IsMacroRunning := true
MacroName      := name
MacroStartTick := A_TickCount
MacroStep      := ""
StopRecorded   := false, StopRecordedFor := ""
BgStopNote     := ""
LastStopFile   := ""
RunLogName     := name
if (!keepRunLog)
RunLog := [], RunLogDrop := 0
Log("RUN  [" name "] 시작")
LoadOptions()
}
SetStep(name) {
global MacroStep
MacroStep := name
RunLogOnly("STEP " name)
}
LogRunEnd(result := "") {
global IsMacroRunning, MacroName, MacroStartTick
if (IsMacroRunning && MacroName != "")
try Log("RUN  [" MacroName "] " (result != "" ? result : "종료") " (" FmtMs(A_TickCount - MacroStartTick) ")")
}
EndMacro(result := "") {
global IsMacroRunning, MacroName, MacroStep, BgStopNote
LogRunEnd(result)
IsMacroRunning := false
MacroName      := ""
MacroStep      := ""
BgStopNote     := ""
LogRelease()
}
FmtMs(ms) {
return (ms >= 1000000) ? Round(ms / 1000) "초" : ms "ms"
}
ErrStackBrief(stack, maxLines := 4) {
out := ""
for line in StrSplit(stack, "`n", "`r") {
if (A_Index > maxLines)
break
if RegExMatch(line, "^.*?\((\d+)\) : \[([^\]]*)\]", &m)
out .= (out != "" ? " < " : "") "[" (m[2] != "" ? m[2] : "-") "] (" m[1] ")"
}
return out
}
HandleGlobalError(thrown, mode) {
global IsMacroRunning, IsConfirming, MacroName, StopRecorded, LastStopFile
ToolTip()
msgPart := "", where := "", stk := ""
if IsObject(thrown) {
try {
fn := ""
try SplitPath(thrown.File, &fn)
where := fn " " thrown.Line "줄"
msgPart := thrown.Message " | " thrown.What
} catch
msgPart := "(오류 객체 아님: " Type(thrown) ")"
if HasProp(thrown, "Stack")
try stk := ErrStackBrief(thrown.Stack, 6)
} else
msgPart := String(thrown)
file := ""
who := "HK"
try who := MacroShortName(MacroName)
try file := StopRecord("오류: " msgPart ((where != "") ? " | " where : ""), { kind: "ERR", extra: ["오류 방식: " mode, "호출 경로: " ((stk != "") ? stk : "-")] })
if (file == "" && StopRecorded)
try file := LastStopFile
if (mode != "Return") {
try EndMacro("중단 - 오류" ((where != "") ? " (" where ")" : ""))
IsMacroRunning := false
MacroName      := ""
IsConfirming   := false
}
try LogRelease()
if (file != "")
try Tip("⚠️ [" who "] " ((mode != "Return") ? "멈춤" : "오류") " (로그 확인)", 5000)
return false
}
Log(msg, rawTail := "") {
global LogEnabled, IsMacroRunning
if (!LogEnabled)
return
line := FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / ")) rawTail
if (IsMacroRunning)
RunLogAdd(line)
LogToFile(line)
if (!IsMacroRunning)
LogRelease()
}
LogToFile(line, release := false) {
global LogDir, ScriptVersion
static f := 0, fDay := ""
if (release) {
if (f)
try f.Close()
f := 0
return
}
try {
day := FormatTime(, "yyyyMMdd")
if (!f || day != fDay) {
try f.Close()
f := 0
if !DirExist(LogDir)
DirCreate(LogDir)
f := FileOpen(LogDir "\auto_" day "_v" ScriptVersion ".log", "a", "UTF-8")
fDay := day
}
f.Seek(0, 2)
f.Write(line "`n")
h := f.Handle
} catch {
f := 0
}
}
LogRelease() => LogToFile("", true)
RunLogOnly(msg) {
global LogEnabled, IsMacroRunning
if (LogEnabled && IsMacroRunning)
RunLogAdd(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(msg))
}
RunLogAdd(line) {
global RunLog, RunLogDrop
static maxLines := 400
buf := RunLog
buf.Push(line)
if (buf.Length > maxLines) {
buf.RemoveAt(1)
RunLogDrop++
}
}
MaskDigits(s) {
s := RegExReplace(s, "(?<!\d)(0\d{1,2})[-. ]\d{3,4}[-. ](\d{4})(?!\d)", "$1-****-$2")
return RegExReplace(s, "(?<!\d)(\d{3})\d{2,}(\d{2})(?!\d)", "$1***$2")
}
CleanupOldLogs(keepDays := 14) {
global LogDir
if !DirExist(LogDir)
return
limit := DateAdd(A_Now, -keepDays, "Days")
for pat in ["auto_*.log", "오류_*.log", "점검_*.log"] {
Loop Files LogDir "\" pat {
if (A_LoopFileTimeModified < limit)
try FileDelete(A_LoopFileFullPath)
}
}
}
ErrorFileName() {
global LogDir, ScriptVersion
static taken := Map()
base := "오류_" FormatTime(, "yyyyMMdd_HHmmss") "_v" ScriptVersion
name := base ".log", n := 1
while (taken.Has(name) || FileExist(LogDir "\" name))
n++, name := base "_" n ".log"
taken[name] := true
return name
}
WinInfoText(hwnd) {
s := "창 정보 없음", dpi := 0
if (hwnd) {
try {
WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
s := WinGetProcessName("ahk_id " hwnd) " " w "x" h " (" x "," y ")" ((WinGetMinMax("ahk_id " hwnd) == -1) ? " 최소화" : "")
}
try dpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
}
return s " / 창 DPI " (dpi ? dpi : "-") " / 시스템 DPI " A_ScreenDPI " / 화면 " A_ScreenWidth "x" A_ScreenHeight
}
WriteErrorFile(name, kind, reason, step, done, runName, opt := 0) {
global LogDir, ScriptVersion, HKLibVersion, MacroName, MacroStartTick, RunLog, RunLogDrop, RunLogName
try {
if !DirExist(LogDir)
DirCreate(LogDir)
els  := OptGet(opt, "els", 0)
hwnd := OptGet(opt, "hwnd", (IsObject(els) && els.HasOwnProp("hwnd") && els.hwnd) ? els.hwnd : WinExist("A"))
head := []
head.Push("HK " ((kind == "WARN") ? "확인 안 됨" : (kind == "ERR") ? "오류" : "멈춤") " 기록 - 고객 이름·전화번호·계약번호·입력값은 넣지 않음 (7자리 이상 숫자는 가림)")
head.Push("판: HK " ScriptVersion " / HK_lib " HKLibVersion " / AutoHotkey " A_AhkVersion)
head.Push("시각: " FormatTime(, "yyyy-MM-dd HH:mm:ss") "." Format("{:03}", A_MSec))
head.Push("작업: " ((MacroName != "") ? MacroName " (시작 뒤 " FmtMs(A_TickCount - MacroStartTick) ")" : (runName != "") ? runName " (작업이 끝난 뒤 기록)" : "(실행 중인 작업 없음)"))
head.Push("단계: " ((step != "") ? step : "-"))
head.Push("이유: " reason)
head.Push("이미 끝난 일: " ((done != "") ? done : "-"))
if ((todo := OptGet(opt, "todo", "")) != "")
head.Push("할 일: " todo)
head.Push("창: " WinInfoText(hwnd))
for x in OptGet(opt, "extra", [])
head.Push(x)
out := ""
for ln in head
out .= MaskDigits(ln) "`n"
decTick := 0
try decTick := UIAHelper.decTick
facts := OptGet(opt, "facts", 0)
hasFacts := (IsObject(facts) && facts.HasOwnProp("lines"))
factsTick := hasFacts ? OptGet(facts, "tick", A_TickCount) : 0
out .= hasFacts ? "`n---- 결정 읽기 (판단한 순간에 받아 둔 줄 - 이 기록 " FmtMs(A_TickCount - factsTick) " 전) ----`n"
: "`n---- 결정 읽기 (멈추기로 판단할 때 본 화면 = 마지막 화면 읽기) ----`n"
try {
if (hasFacts) {
for ln in facts.lines
out .= MaskDigits(ln) "`n"
} else
for ln in ErrDecisionLines(hwnd)
out .= MaskDigits(ln) "`n"
} catch
out .= "(결정 읽기를 적지 못함)`n"
buf := RunLog
cnt := buf.Length "줄" (RunLogDrop ? ", 앞 " RunLogDrop "줄은 한도로 뺌" : "")
if (MacroName != "")
out .= "`n---- 이번 작업 로그 (" cnt ") ----`n"
else if (runName != "" && runName == RunLogName)
out .= "`n---- 이번 작업 로그 (" cnt " - 작업이 끝난 뒤 기록) ----`n"
else if (buf.Length)
out .= "`n---- 앞 작업 [" ((RunLogName != "") ? RunLogName : "-") "]의 로그 (" cnt " - 이 기록은 작업 밖에서 남김: 같은 일이 아닐 수 있음) ----`n"
else
out .= "`n---- 이번 작업 로그 없음 (작업 밖 기록) ----`n"
for ln in buf
out .= ln "`n"
if IsObject(els) {
out .= "`n---- 멈춘 순간 요소 정보 (기록 때 다시 읽음" (hasFacts ? " - 판단 뒤 " FmtMs(A_TickCount - factsTick) : decTick ? " - 마지막 화면 읽기 뒤 " FmtMs(A_TickCount - decTick) : "") ") ----`n"
lines := ["(요소 정보를 읽지 못함)"]
try lines := UIAHelper.DumpEls(els, reason)
for ln in lines
out .= ln "`n"
} else
out .= "`n---- 멈춘 순간 요소 정보 ----`n(이 멈춤은 요소 정보를 넘기지 않음)`n"
f := FileOpen(LogDir "\" name, "w", "UTF-8")
f.Write(out)
f.Close()
return true
} catch {
return false
}
}
ErrDecisionLines(hwnd) {
global StopFactsFn, MacroName, MacroStartTick
lines := []
try {
lt := UIAHelper.decTick
if (lt)
lines.Push("마지막 화면 읽기: 이름표 " UIAHelper.decTag " / " ((UIAHelper.decLen < 0) ? "읽기 실패" : "받은 " UIAHelper.decLen "개")
. " / 멈추기 " FmtMs(A_TickCount - lt) " 전" ((MacroName != "" && lt < MacroStartTick) ? " (이번 작업 전 읽기)" : "")
. " / 창 " ((UIAHelper.decHwnd == hwnd) ? "같음" : "다름"))
else
lines.Push("마지막 화면 읽기: 없음 (이 실행에서 화면을 읽지 않음)")
} catch as e
lines.Push("마지막 화면 읽기: 적지 못함 (" Type(e) ")")
if IsObject(StopFactsFn) {
try {
r := StopFactsFn.Call()
for ln in (IsObject(r) ? r : [r])
if (ln != "")
lines.Push(ln)
} catch as e
lines.Push("(흐름 해석 줄을 만들지 못함 - " Type(e) ")")
}
return lines
}
StopRecord(reason, opt := 0) {
global MacroName, MacroStep, BgStopNote, LogEnabled, StopRecorded, StopRecordedFor, LastStopFile
kind := OptGet(opt, "kind", "STOP"), step := OptGet(opt, "step", (MacroName != "") ? MacroStep : ""), done := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
runName := (MacroName != "") ? MacroName : OptGet(opt, "run", "")
again := (kind != "WARN" && StopRecorded && runName != "" && runName == StopRecordedFor)
file := (LogEnabled && !again) ? ErrorFileName() : ""
Log(Format("{:-4} ", kind) "[" ((runName != "") ? runName : "작업 없음") "] | " ((step != "") ? step : "-") " | " reason " | " ((done != "") ? done : "-")
, (file != "") ? " | 기록 " file : again ? " | (기록은 앞 오류 파일)" : "")
if ((todo := OptGet(opt, "todo", "")) != "")
Log("TODO [" MacroShortName(runName) "] " todo)
if (kind != "WARN")
StopRecorded := true, StopRecordedFor := runName
if (file != "") {
if WriteErrorFile(file, kind, reason, step, done, runName, opt)
LastStopFile := file
else {
Log("STOP 오류 파일을 쓰지 못함")
file := ""
}
}
return file
}
StopMacro(reason, opt := 0) {
global IsMacroRunning, IsConfirming, MacroStartTick, MacroName, BgStopNote, LogEnabled
static busy := false, busyTick := -1
Cut40(s) => (StrLen(s) > 40) ? SubStr(s, 1, 39) "…" : s
if (!IsMacroRunning && OptGet(opt, "run", "") == "")
return ""
if (busy && !(IsMacroRunning && MacroStartTick != busyTick)) {
file := ""
try file := StopRecord(reason, opt)
return file
}
prevBusy := busy, prevTick := busyTick
busy := true, busyTick := IsMacroRunning ? MacroStartTick : -1
try {
runTick := IsMacroRunning ? -1 : MacroStartTick
who := MacroShortName((MacroName != "") ? MacroName : OptGet(opt, "run", ""))
done := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
file := StopRecord(reason, opt)
tw := OptGet(opt, "tipWord", "")
if (SubStr(OptGet(opt, "result", ""), 1, 2) == "완료")
tipText := "✅ [" who "] 완료" ((tw != "") ? " - " tw : "") (LogEnabled ? " (로그 확인)" : "")
else
tipText := "⚠️ [" who "] 멈춤" (LogEnabled ? " (로그 확인)" : ": " Cut40(reason))
if (!LogEnabled) {
tipLine2 := OptGet(opt, "todo", "")
if (tipLine2 == "")
tipLine2 := done
if (tipLine2 != "")
tipText .= "`n" Cut40(tipLine2)
}
boxLine := "[" who "] " reason
if OptGet(opt, "reload", false) {
ToolTip()
LogRelease()
line2 := (done != "") ? done : OptGet(opt, "todo", "")
MsgBox(boxLine ((line2 != "") ? "`n" line2 : ""), OptGet(opt, "boxTitle", "작업 멈춤") " - 확인 = 다시 시작", "Icon! 0x40000")
EmergencyStopMacro(reason)
return file
}
cleanup := OptGet(opt, "cleanup", 0)
if IsObject(cleanup)
try cleanup.Call()
if (runTick != -1 && MacroStartTick != runTick) {
Log("STOP 안내 생략 (기록하는 사이 다른 작업이 돎 - 그 작업 안내를 덮지 않음): " reason)
return file
}
if (IsMacroRunning)
EndMacro(OptGet(opt, "result", "중단 - " reason))
if OptGet(opt, "box", false) {
HideTip()
IsConfirming := true
todo := OptGet(opt, "todo", done)
try MsgBox(boxLine ((todo != "") ? "`n" todo : ""), OptGet(opt, "boxTitle", "HK 멈춤"), "Icon! 0x40000")
finally IsConfirming := false
} else
Tip(tipText, Min(OptGet(opt, "ms", 4000), 6000))
return file
} finally {
busy := prevBusy, busyTick := prevTick
}
}
ReleaseModifiers(relMs := 50, alwaysWait := false) {
touched := false
Loop 11 {
fk := "F" A_Index
if GetKeyState(fk, "P")
KeyWait(fk, "T0.3")
}
if GetKeyState("Alt", "P")
KeyWait("Alt", "T0.5"), touched := true
if GetKeyState("Control", "P")
KeyWait("Control", "T0.3"), touched := true
if GetKeyState("Shift", "P")
KeyWait("Shift", "T0.3"), touched := true
if GetKeyState("Alt") || GetKeyState("Alt", "P")
SendEvent("{Blind}{vkE8}{Alt up}"), touched := true
if GetKeyState("Control") || GetKeyState("Control", "P")
SendEvent("{Blind}{Ctrl up}"), touched := true
if GetKeyState("Shift") || GetKeyState("Shift", "P")
SendEvent("{Blind}{Shift up}"), touched := true
if (touched || alwaysWait)
Sleep(relMs)
}
CopySelection(timeout := 0.4) {
A_Clipboard := ""
Send("^c")
if !ClipWait(timeout)
return ""
return Trim(A_Clipboard, " `t`r`n")
}
SafeRestoreClipboard(clipAll, clipText) {
vals := []
if (IsObject(clipAll) && clipAll.Size > 0)
vals.Push(clipAll)
if (clipText != "")
vals.Push(clipText)
limitMs := vals.Length ? 2000 : 200
if (!vals.Length)
vals.Push("")
for val in vals {
deadline := A_TickCount + limitMs
Loop {
try {
A_Clipboard := val
return true
}
if (A_TickCount >= deadline)
break
Sleep(50)
}
}
return false
}
RestoreClipOrWarn(clipAll, clipText) {
if SafeRestoreClipboard(clipAll, clipText)
return true
Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
Tip("⚠️ 클립보드 못 되돌림 - 붙여넣기 전 확인", 3000)
return false
}
PasteAndConfirm(text, minWaitMs := 350, knownEmpty := false, _old := 0) {
global LastPasteTick, IsMacroRunning, StepLogOn
probe := ""
for ln in StrSplit(text, "`n", "`r") {
if ((probe := Trim(RegExReplace(ln, "\s+", " "))) != "")
break
}
probe := SubStr(probe, 1, 30)
numOnly := RegExMatch(probe, "^[\d\-\s]+$") ? true : false
Norm(s) => numOnly ? RegExReplace(s, "\D") : RegExReplace(s, "\s+", " ")
probe := Norm(probe)
ProbeCount(v) {
cnt := 0
if (probe != "")
StrReplace(Norm(v), probe, "", true, &cnt)
return cnt
}
reader := (probe != "") ? PasteReader() : 0
before := 0, preOk := false, preV := ""
if (reader && knownEmpty)
preOk := true
else if (reader) {
v := ""
if reader(&v)
before := ProbeCount(v), preOk := true, preV := v
}
Send("^v"), LastPasteTick := A_TickCount
pasteTick := A_TickCount
if (!preOk)
Sleep(minWaitMs)
if (!reader)
return -1
t0 := A_TickCount, readOnce := false
limit := WaitMs(2000)
Confirmed() {
global LastPasteTick
v := ""
if reader(&v) {
readOnce := true
if ((c := ProbeCount(v)) > before || (preOk && c >= 1 && v !== preV)) {
LastPasteTick := 0
return 1
}
} else if (!readOnce && (A_TickCount - pasteTick) >= minWaitMs) {
return -1
}
return 0
}
r := WaitUntil(Confirmed, limit, 100, 3, false)
if (IsSet(StepLogOn) && StepLogOn && IsMacroRunning && limit >= 300)
StepWaitLog((r == 1) ? "통과 " (A_TickCount - t0) "ms / 한도 " limit "ms"
: (r == -1) ? "확인할 수 없는 칸 " (A_TickCount - t0) "ms / 한도 " limit "ms (붙여넣기 -1)" : "시간 초과 " limit "ms")
if (r)
return r
Sleep(700)
Log("PASTE 붙여넣기 반영 확인 안 됨 (" StrLen(text) "자, 확인 " (A_TickCount - t0) "ms)")
return 0
}
PasteReader() {
exe := ""
try exe := WinGetProcessName("A")
return IsBrowserExe(exe) ? ChromeFocusValue : 0
}
ChromeFocusValue(&v) {
n := ""
return UIAHelper.GetFocused(&n, &v)
}
FocusCheck(want, wantCt := 50004, &info := "") {
n := "", v := "", ct := 0, nameOk := false
if !UIAHelper.GetFocused(&n, &v, false, &ct, &nameOk) {
info := "커서 요소를 읽지 못함"
return -1
}
if (!nameOk) {
info := "커서 요소 이름을 읽지 못함 (종류 " ct ")"
return -1
}
if (wantCt && !ct) {
info := "커서 요소 종류를 읽지 못함 (이름 " UIAHelper.NameShown(n) ")"
return -1
}
info := "커서 요소 종류 " ct " / 이름 " UIAHelper.NameShown(n)
return (n == want && (!wantCt || ct == wantCt)) ? 1 : 0
}
WaitFocus(want, wantCt := 50004, &info := "", timeoutMs := 1000) {
last := -1, inf := ""
if WaitUntil(() => ((last := FocusCheck(want, wantCt, &inf)) == 1), WaitMs(timeoutMs), 50, 2)
last := 1
info := inf
return last
}
WaitSelectKeysUp() {
Loop 12 {
if GetKeyState("F" A_Index, "P")
KeyWait("F" A_Index, "T1")
}
}
IsBrowserExe(name) => (name = "chrome.exe")
ActivateWin(hwnd, timeout := 1.5) {
global WaitScale
if (!hwnd || !WinExist("ahk_id " hwnd))
return false
if WinActive("ahk_id " hwnd)
return true
try {
if (WinGetMinMax("ahk_id " hwnd) == -1)
WinRestore("ahk_id " hwnd)
WinActivate("ahk_id " hwnd)
return WinWaitActive("ahk_id " hwnd, , timeout * WaitScale) ? true : false
}
return false
}
GetWinRect(hwnd) {
if (hwnd && WinExist("ahk_id " hwnd)) {
try {
WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
if (ww > 400 && wh > 300)
return [wx, wy, wx + ww, wy + wh]
}
}
return [0, 0, A_ScreenWidth, A_ScreenHeight]
}
GetTargetChromeHwnd() {
global TargetChromeHwnd, SoftphoneChromeHwnd
if (TargetChromeHwnd != 0 && WinExist("ahk_id " TargetChromeHwnd))
return TargetChromeHwnd
sfMainWin := 0
pmL := 0, pmT := 0, pmR := A_ScreenWidth, pmB := A_ScreenHeight
try MonitorGet(MonitorGetPrimary(), &pmL, &pmT, &pmR, &pmB)
for hwnd in WinGetList("ahk_group SfBrowser") {
try {
title := WinGetTitle("ahk_id " hwnd)
if (title == "")
continue
if (hwnd == SoftphoneChromeHwnd || InStr(title, "Softphone") || InStr(title, "AI상담비서"))
continue
if !(InStr(title, "콜센터") || InStr(title, "Salesforce"))
continue
if (!sfMainWin)
sfMainWin := hwnd
if (WinGetMinMax("ahk_id " hwnd) == -1)
continue
WinGetPos(&X, &Y, &W, &H, "ahk_id " hwnd)
cX := X + W // 2, cY := Y + H // 2
if (W > 400 && H > 300 && cX >= pmL && cX < pmR && cY >= pmT && cY < pmB)
return hwnd
}
}
return sfMainWin
}
GetSoftphoneChromeHwnd() {
global SoftphoneChromeHwnd
if (SoftphoneChromeHwnd != 0 && WinExist("ahk_id " SoftphoneChromeHwnd))
return SoftphoneChromeHwnd
for h in WinGetList("ahk_group SfBrowser") {
t := ""
try t := WinGetTitle("ahk_id " h)
if InStr(t, "Softphone", true)
return h
}
return 0
}
NotePasted(ctl, hwnd, before, line) {
try {
t := ControlGetText(ctl, "ahk_id " hwnd)
return (t != before && InStr(t, line) == 1
&& (before == "" || (StrLen(t) > StrLen(before) && SubStr(t, -StrLen(before)) == before)))
}
return false
}
NoteEditCtl(noteHwnd) {
hwnds := []
try hwnds := WinGetControlsHwnd("ahk_id " noteHwnd)
for prefix in ["RichEditD2DPT", "Edit"] {
for h in hwnds {
try {
if (SubStr(WinGetClass("ahk_id " h), 1, StrLen(prefix)) != prefix || !DllCall("IsWindowVisible", "Ptr", h))
continue
rc := Buffer(16, 0)
if !DllCall("GetWindowRect", "Ptr", h, "Ptr", rc)
continue
x := NumGet(rc, 0, "Int"), y := NumGet(rc, 4, "Int")
w := NumGet(rc, 8, "Int") - x, hh := NumGet(rc, 12, "Int") - y
if (w > 40 && hh > 30)
return { hwnd: h, x: x, y: y, w: w, h: hh }
}
}
}
return 0
}
NoteBodyIds(eb) => eb ? [eb.hwnd, "RichEditD2DPT1", "Edit1"] : ["RichEditD2DPT1", "Edit1"]
WinTitleChanged(hwnd, t0) {
try return WinGetTitle("ahk_id " hwnd) != t0
return true
}
ReadTextAuto(path) {
buf := FileRead(path, "RAW")
n := buf.Size
if (n == 0)
return ""
if (n >= 3 && NumGet(buf, 0, "UShort") = 0xBBEF && NumGet(buf, 2, "UChar") = 0xBF)
return (n > 3) ? StrGet(buf.Ptr + 3, n - 3, "UTF-8") : ""
if (n >= 2 && NumGet(buf, 0, "UShort") = 0xFEFF)
return (n > 2) ? StrGet(buf.Ptr + 2, (n - 2) // 2, "UTF-16") : ""
if !DllCall("MultiByteToWideChar", "UInt", 65001, "UInt", 8, "Ptr", buf, "Int", n, "Ptr", 0, "Int", 0)
return StrGet(buf, n, "CP949")
return StrGet(buf, n, "UTF-8")
}
SafeGetFileStamp(filePath) {
try {
if FileExist(filePath)
return FileGetTime(filePath, "M") "_" FileGetSize(filePath)
}
return ""
}
ToIndex(v, def := 1) {
v := Trim(v)
return (IsNumber(v) && Integer(v) > 0) ? Integer(v) : def
}
FitOneLine(s, maxLen) {
s := Trim(RegExReplace(String(s), "[\r\n\t]+", " "))
return (StrLen(s) > maxLen) ? RTrim(SubStr(s, 1, maxLen - 1)) "…" : s
}
BindAction(fn, args*) => (*) => fn(args*)
SafeClick(target, postWait := 50) {
global IsMacroRunning
if (!IsMacroRunning)
return false
activeBefore := WinActive("A")
isBrowser := false
try isBrowser := IsBrowserExe(WinGetProcessName("ahk_id " activeBefore))
if (!isBrowser) {
StopForFocusLost(activeBefore, true)
return false
}
if !(IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref)) {
StopForBgClickFail(target, "찾아 둔 요소가 없음")
return false
}
x := 0, y := 0
TargetPoint(target, &x, &y)
why := ""
how := UIAHelper.ClickElement(target.ref, x, y, &why)
if (how == "") {
if (IsMacroRunning)
StopForBgClickFail(target, why)
return false
}
if (postWait > 0)
Sleep(postWait)
if (IsMacroRunning && !WinActive("ahk_id " activeBefore)) {
StopForFocusLost(WinActive("A"))
return false
}
return true
}
TargetPoint(t, &x, &y) {
x := t.HasOwnProp("cx") ? t.cx : 0
y := t.HasOwnProp("cy") ? t.cy : 0
}
StopForBgClickFail(target, why) {
StopMacro("누르지 못함 - " why
, { reload: true, boxTitle: "작업 멈춤", els: { hwnd: WinExist("A"), targets: IsObject(target) ? [target] : [] }, todo: "화면 확인 뒤 남은 일은 직접" })
}
StopForFocusLost(nowHwnd, beforeClick := false) {
info := "알 수 없음"
try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
StopMacro((beforeClick ? "포커스 잃음(클릭 전) - 앞 창 " : "포커스 잃음(클릭 뒤) - 앞 창 ") info
, { reload: true, boxTitle: "작업 창 포커스 잃음", hwnd: nowHwnd, todo: "그 창을 옮기거나 닫은 뒤 다시 실행" })
}
LogOnce(text) {
static done := Map()
if done.Has(text)
return
done[text] := true
Log(text)
}
class UIAEl {
__New(p, sc := false) {
this.Ptr := p, this.sc := sc
}
static Borrow(p, sc := false) {
ObjAddRef(p)
return UIAEl(p, sc)
}
__Delete() {
if (this.Ptr)
ObjRelease(this.Ptr)
}
Name    => UIAHelper.GetName(this)
CT      => UIAHelper.GetControlType(this)
Cls     => UIAHelper.GetClassName(this)
Off     => UIAHelper.GetIsOffscreen(this)
Rect    => UIAHelper.GetRect(this)
Enabled => UIAHelper.GetEnabled(this)
Hwnd    => UIAHelper.GetHwnd(this)
}
class UIAScan {
__New(root := 0, arr := 0, n := -1, sc := false) {
this.root := root, this.arr := arr, this.n := n, this.sc := sc
this.ok := (arr && n > 0) ? true : false
}
__Enum(nv) {
i := 0, arr := this.arr, len := this.ok ? this.n : 0, sc := this.sc
Next(&a, &b := 0) {
while (i < len) {
p := 0
try ComCall(4, arr, "Int", i, "Ptr*", &p)
i++
if (!p)
continue
if (nv == 1)
a := UIAEl(p, sc)
else
a := i, b := UIAEl(p, sc)
return true
}
return false
}
return Next
}
}
class UIAHelper {
static uia       := 0
static creqs     := Map()
static WokenMap  := Map()
static conds     := Map()
static rawWalker := 0
static lastLen   := -1
static lastHwnd  := 0
static decTag    := ""
static decTick   := 0
static decLen    := -1
static decHwnd   := 0
static stateCacheOK := false
static labels   := Map()
static prefixes := []
static Geo(hwnd) {
r := GetWinRect(hwnd)
return { left: r[1], top: r[2], right: r[3], bottom: r[4] }
}
static Init() {
static failLogged := false
if (this.uia)
return true
uia := 0, cr := 0
try {
uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
cr := this.NewCacheReq(uia, "base")
}
if (!cr) {
if (!failLogged)
Log("UIA  화면 읽기 준비 실패 (UIA·캐시 요청)"), failLogged := true
return false
}
Log("UIA  호출 시간 한도 쓰지 않음 (크롬 응답을 끝까지 기다림 - 7.1.0 결정)")
this.creqs["base"] := cr
this.uia := uia
return true
}
static CacheProps(kind) {
static pBase  := [30005, 30003, 30012, 30022, 30001]
static pState := [30010, 30036, 30079, 30041, 30086, 30028, 30070, 30102]
static pDump  := [30031, 30035, 30090, 30043, 30101]
props := pBase.Clone()
if (kind == "state" || kind == "dump")
props.Push(pState*)
if (kind == "dump")
props.Push(pDump*)
return props
}
static NewCacheReq(uia, kind) {
p := 0
try ComCall(20, uia, "Ptr*", &p)
if (!p)
return 0
cr := ComValue(13, p)
try {
for pid in this.CacheProps(kind)
ComCall(3, cr, "Int", pid)
} catch
return 0
return cr
}
static CacheReq(kind := "base") {
if this.creqs.Has(kind)
return this.creqs[kind]
if !this.Init()
return 0
if this.creqs.Has(kind)
return this.creqs[kind]
return this.creqs[kind] := this.NewCacheReq(this.uia, kind)
}
static KindOf(kind) => (kind == "state" && !this.stateCacheOK) ? "base" : kind
static MakePropCond(pid, v) {
c := 0
if (A_PtrSize = 8)
ComCall(23, this.uia, "Int", pid, "Ptr", v, "Ptr*", &c)
else
ComCall(23, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Ptr*", &c)
if (!c)
throw Error("조건을 만들지 못함")
return ComValue(13, c)
}
static CondCT(types*) {
if !this.Init()
return 0
key := "ct"
for t in types
key .= "," t
if this.conds.Has(key)
return this.conds[key]
cond := 0
try {
for t in types {
v := Buffer(24, 0), NumPut("UShort", 3, v, 0), NumPut("Int", t, v, 8)
c := this.MakePropCond(30003, v)
if (!cond) {
cond := c
} else {
o := 0
ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)
if (!o)
throw Error("OR 조건을 만들지 못함")
cond := ComValue(13, o)
}
}
} catch {
cond := 0
}
return this.conds[key] := cond
}
static CondNameNotEmpty() {
if !this.Init()
return 0
if this.conds.Has("name")
return this.conds["name"]
cond := 0
bstr := DllCall("oleaut32\SysAllocString", "WStr", "", "Ptr")
try {
v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)
c := this.MakePropCond(30005, v)
o := 0
ComCall(31, this.uia, "Ptr", c, "Ptr*", &o)
cond := o ? ComValue(13, o) : 0
} catch {
cond := 0
}
DllCall("oleaut32\SysFreeString", "Ptr", bstr)
return this.conds["name"] := cond
}
static HasMatch(el, scope, cond) {
f := 0
if (el && cond)
try ComCall(5, el, "Int", scope, "Ptr", cond, "Ptr*", &f)
if (!f)
return false
found := UIAEl(f)
return true
}
static ElementFromHandle(hwnd) {
p := 0
if (hwnd && this.Init())
try ComCall(6, this.uia, "Ptr", hwnd, "Ptr*", &p)
return p ? UIAEl(p) : 0
}
static ArrLen(arr) {
n := 0
if (arr)
try ComCall(3, arr, "Int*", &n)
return n
}
static FindAllElements(rootEl, cond, kind := "base") {
if (!rootEl || !cond)
return 0
if !(cr := this.CacheReq(this.KindOf(kind)))
return 0
p := 0
try ComCall(8, rootEl, "Int", 4, "Ptr", cond, "Ptr", cr, "Ptr*", &p)
return p ? ComValue(13, p) : 0
}
static WakeChromeAccessibility(chromeHwnd, force := false) {
static oleaccMod := DllCall("LoadLibrary", "Str", "oleacc", "Ptr")
if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
return 0
renderHwnd := 0
try renderHwnd := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd)
targetHwnd := renderHwnd ? renderHwnd : chromeHwnd
last := this.WokenMap.Has(targetHwnd) ? this.WokenMap[targetHwnd] : 0
if (!force && last && (A_TickCount - last) < 3000)
return targetHwnd
try {
res := 0
ok := DllCall("SendMessageTimeoutW", "Ptr", targetHwnd, "UInt", 0x003D, "Ptr", 0, "Ptr", 1, "UInt", 0x0002, "UInt", 150, "Ptr*", &res, "Ptr")
if (!ok) {
this.WokenMap[targetHwnd] := A_TickCount - 2000
Log("UIA  크롬 접근성 깨우기 응답 없음 (1초 뒤 다시 시도)")
} else {
isChrome := false
try isChrome := (WinGetProcessName("ahk_id " chromeHwnd) = "chrome.exe")
if (renderHwnd && isChrome) {
iid := Buffer(16, 0)
DllCall("ole32\CLSIDFromString", "WStr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr", iid)
accObj := 0
if (DllCall("oleacc\AccessibleObjectFromWindow", "Ptr", targetHwnd, "UInt", 0xFFFFFFFC, "Ptr", iid, "Ptr*", &accObj) == 0 && accObj)
ObjRelease(accObj)
}
this.WokenMap[targetHwnd] := A_TickCount
}
if (!last)
Sleep(60)
}
return targetHwnd
}
static Scan(hwnd, cond, tag := "", kind := "base") {
t := (tag != "") ? tag : "기타"
sc := this.ScanInner(hwnd, cond, t, this.KindOf(kind))
if (t == "진단")
this.lastLen := sc.n, this.lastHwnd := hwnd
else
this.lastLen := sc.n, this.lastHwnd := hwnd, this.decLen := sc.n, this.decHwnd := hwnd, this.decTag := t, this.decTick := A_TickCount
return sc
}
static ScanInner(hwnd, cond, tag, kind) {
if !this.Init()
return UIAScan()
if (!cond) {
LogOnce("UIA  조건 필터를 만들지 못해 화면 읽기 실패로 처리")
return UIAScan()
}
targetHwnd := this.WakeChromeAccessibility(hwnd)
if (!targetHwnd)
return UIAScan()
if !(root := this.ElementFromHandle(targetHwnd))
return UIAScan()
if !(arr := this.FindAllElements(root, cond, kind))
return UIAScan()
len := this.ArrLen(arr)
emptyTree := !this.TreeFilled(root, len, cond)
if (emptyTree) {
topHwnd := this.TopOf(hwnd)
renderLen := len
if (targetHwnd != topHwnd && this.UseTopDoc(topHwnd, cond, &root, &arr, &len, kind)) {
emptyTree := false
if !this.TopReadMap.Has(topHwnd) {
this.TopReadMap[topHwnd] := true
Log("UIA  렌더 창이 비어 웹 문서에서 읽음 (" tag ": 렌더 창 " renderLen "개 -> 최상위 창의 웹 문서 " len "개"
. " / 렌더 창이 다시 차면 돌아감)")
}
} else
this.WakeChromeAccessibility(hwnd, true)
} else if (this.TopReadMap.Count) {
topHwnd := this.TopOf(hwnd)
if (targetHwnd != topHwnd && this.TopReadMap.Has(topHwnd))
this.ForgetTopDoc(topHwnd, tag, len)
}
n := (emptyTree && len == 0) ? -1 : len
return (len > 0) ? UIAScan(root, arr, n, kind != "base") : UIAScan(0, 0, n)
}
static TopReadMap := Map()
static TreeFilled(el, n, cond) => (n >= 5) || (cond && this.HasMatch(el, 4, this.CondCT(50000)))
static TopDocOf(topHwnd) {
if !(tEl := this.ElementFromHandle(topHwnd))
return 0
if !(docCond := this.CondCT(50030))
return 0
doc := 0
try {
d := 0
try ComCall(5, tEl, "Int", 4, "Ptr", docCond, "Ptr*", &d)
if (d) {
doc := UIAEl(d)
rc := doc.Rect, wr := GetWinRect(topHwnd)
if (doc.Off || rc.w * rc.h * 2 < (wr[3] - wr[1]) * (wr[4] - wr[2]))
doc := 0
}
if (!doc) {
best := 0
arr := this.FindAllElements(tEl, docCond)
for e in UIAScan(0, arr, this.ArrLen(arr)) {
if (e.CT == 50030 && !e.Off) {
r := e.Rect
if (r.w * r.h > best)
doc := e, best := r.w * r.h
}
}
}
} catch {
doc := 0
}
return doc
}
static UseTopDoc(topHwnd, cond, &root, &arr, &len, kind := "base") {
if !(doc := this.TopDocOf(topHwnd))
return false
dArr := this.FindAllElements(doc, cond, kind), dLen := this.ArrLen(dArr)
if (!dArr || !this.TreeFilled(doc, dLen, cond))
return false
root := doc, arr := dArr, len := dLen
return true
}
static ForgetTopDoc(topHwnd, tag, n) {
try {
this.TopReadMap.Delete(topHwnd)
Log("UIA  렌더 창에서 다시 읽힘 (" tag ": 요소 " n "개 / 이 크롬 창의 웹 문서 읽기 기억 지움)")
}
}
static TopOf(hwnd) {
top := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr")
return top ? top : hwnd
}
static TakeBStr(bstr) {
if (!bstr)
return ""
str := StrGet(bstr, "UTF-16")
DllCall("oleaut32\SysFreeString", "Ptr", bstr)
return str
}
static GetBStrProp(el, vtableIdx) {
bstr := 0
if (el)
try ComCall(vtableIdx, el, "Ptr*", &bstr)
return this.TakeBStr(bstr)
}
static ReadBStr(el, cachedIdx, currentIdx) {
if (!el)
return ""
bstr := 0
try {
ComCall(cachedIdx, el, "Ptr*", &bstr)
} catch {
bstr := 0
try ComCall(currentIdx, el, "Ptr*", &bstr)
}
return this.TakeBStr(bstr)
}
static ReadInt(el, cachedIdx, currentIdx, def := 0) {
if (!el)
return def
v := def
try {
ComCall(cachedIdx, el, "Int*", &v)
} catch {
v := def
try ComCall(currentIdx, el, "Int*", &v)
}
return v
}
static GetName(el)        => this.ReadBStr(el, 55, 23)
static GetControlType(el) => this.ReadInt(el, 53, 21, 0)
static GetClassName(el)   => this.ReadBStr(el, 62, 30)
static GetIsOffscreen(el) {
if (!el)
return true
return this.ReadInt(el, 70, 38, 0) ? true : false
}
static GetHwnd(el) {
hw := 0
if (el)
try ComCall(36, el, "Ptr*", &hw)
return hw
}
static GetRect(el) {
if (!el)
return { x: 0, y: 0, w: 0, h: 0, cx: 0, cy: 0 }
rect := Buffer(16, 0)
try {
ComCall(75, el, "Ptr", rect)
} catch {
try ComCall(43, el, "Ptr", rect)
}
left   := NumGet(rect, 0, "Int")
top    := NumGet(rect, 4, "Int")
right  := NumGet(rect, 8, "Int")
bottom := NumGet(rect, 12, "Int")
w := right - left
h := bottom - top
return { x: left, y: top, w: w, h: h, cx: left + (w // 2), cy: top + (h // 2)
, ref: (el is UIAEl) ? el : UIAEl.Borrow(IsObject(el) ? el.Ptr : el) }
}
static UseState(el) => (this.stateCacheOK && (el is UIAEl) && el.sc)
static VarRead(b, &v) {
v := "", ok := true
switch NumGet(b, 0, "UShort") {
case 11: v := NumGet(b, 8, "Short") ? 1 : 0
case 3:  v := NumGet(b, 8, "Int")
case 8:  v := (p := NumGet(b, 8, "Ptr")) ? StrGet(p, "UTF-16") : ""
default: ok := false
}
DllCall("oleaut32\VariantClear", "Ptr", b)
return ok
}
static CachedProp(el, pid, &v) {
v := ""
b := Buffer(24, 0)
try ComCall(12, el, "Int", pid, "Ptr", b)
catch
return false
return this.VarRead(b, &v)
}
static LiveProp(el, pid, &v) {
v := ""
b := Buffer(24, 0)
try ComCall(10, el, "Int", pid, "Ptr", b)
catch
return false
return this.VarRead(b, &v)
}
static Pat(el, id) {
p := 0
if (el)
try ComCall(16, el, "Int", id, "Ptr*", &p)
return p ? ComValue(13, p) : 0
}
static GetIsSelected(el, live := false) {
if (!el)
return -1
if (!live && this.UseState(el) && this.CachedProp(el, 30036, &has) && (!has || this.CachedProp(el, 30079, &v)))
return has ? v : -1
if !(pat := this.Pat(el, 10010))
return -1
sel := -1
try ComCall(6, pat, "Int*", &sel)
return sel
}
static GetToggleState(el, live := false) {
if (!el)
return -1
if (!live && this.UseState(el) && this.CachedProp(el, 30041, &has) && (!has || this.CachedProp(el, 30086, &v)))
return has ? v : -1
if !(pat := this.Pat(el, 10015))
return -1
state := -1
try ComCall(4, pat, "Int*", &state)
return state
}
static GetAria(el) {
if (this.UseState(el) && this.CachedProp(el, 30102, &a))
return a
return this.GetBStrProp(el, 46)
}
static GetEnabled(el) {
if (!el)
return -1
if (this.UseState(el) && this.CachedProp(el, 30010, &v))
return v
en := -1
try ComCall(28, el, "Int*", &en)
return en
}
static GetSelectedState(el) {
if (!el)
return -1
s := this.GetIsSelected(el)
if (s == 1)
return 1
t := this.GetToggleState(el)
if (t == 1)
return 1
aria := this.GetAria(el)
if RegExMatch(aria, "i)(^|;)\s*(selected|checked)=true")
return 1
if (s == 0 || t == 0 || RegExMatch(aria, "i)(^|;)\s*(selected|checked)=false"))
return 0
return -1
}
static GetValue(el, &hasPat := false) {
hasPat := false
if !(pat := this.Pat(el, 10002))
return ""
hasPat := true
bstr := 0
try ComCall(4, pat, "Ptr*", &bstr)
return this.TakeBStr(bstr)
}
static GetExpandState(el) {
if (!el)
return -1
p := -1
if (this.UseState(el) && this.CachedProp(el, 30028, &has) && (!has || this.CachedProp(el, 30070, &st))) {
p := has ? ((st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1) : -1
} else if (pat := this.Pat(el, 10005)) {
st := -1
try ComCall(5, pat, "Int*", &st)
p := (st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1
}
aria := this.GetAria(el)
a := RegExMatch(aria, "i)(^|;)\s*expanded=true") ? 1 : RegExMatch(aria, "i)(^|;)\s*expanded=false") ? 0 : -1
if ((p == 1 && a == 0) || (p == 0 && a == 1))
return -1
return (p == 1 || a == 1) ? 1 : (p == 0 || a == 0) ? 0 : -1
}
static Focused() {
if !this.Init()
return 0
p := 0
try ComCall(8, this.uia, "Ptr*", &p)
return p ? UIAEl(p) : 0
}
static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
name := "", value := "", ct := 0, nameOk := false
if !(el := this.Focused())
return false
bstr := 0
try {
ComCall(23, el, "Ptr*", &bstr)
nameOk := true
}
name := Trim(this.TakeBStr(bstr)), ok := true
try ComCall(21, el, "Int*", &ct)
if (wantValue)
value := this.GetValue(el, &ok)
return ok
}
static SortByY(arr) {
Loop arr.Length - 1 {
i := A_Index + 1
cur := arr[i]
j := i - 1
while (j >= 1 && arr[j].y > cur.y) {
arr[j + 1] := arr[j]
j--
}
arr[j + 1] := cur
}
return arr
}
static Walker() {
if (!this.rawWalker && this.Init()) {
p := 0
try ComCall(16, this.uia, "Ptr*", &p)
this.rawWalker := p ? ComValue(13, p) : 0
}
return this.rawWalker
}
static Parent(el) {
if (!el || !(w := this.Walker()))
return 0
p := 0
try ComCall(3, w, "Ptr", el, "Ptr*", &p)
return p ? UIAEl(p) : 0
}
static InSubList(el, listName) {
if !(p := this.Parent(el))
return false
ok := false
try ok := (p.CT == 50008 && Trim(p.Name) == listName)
return ok
}
static ScrollToTopFor(chromeHwnd, cond, matchFn, sc := 0) {
if !IsObject(sc)
sc := this.Scan(chromeHwnd, cond, "스크롤")
if !sc.ok
return ""
best := 0, bestPri := 0, bestRc := 0
for el in sc {
name := Trim(el.Name)
if (name == "")
continue
ct := el.CT
rc := el.Rect
pri := (rc.w > 0 && rc.h > 0) ? matchFn(ct, name, rc) : 0
if (pri && (!best || pri < bestPri || (pri == bestPri && rc.cy < bestRc.cy)))
best := el, bestPri := pri, bestRc := rc
}
if (!best)
return ""
n := this.ScrollAncestorsTop(best)
return n ? "맨 위로 " n "곳" : ""
}
static ScrollAncestorsTop(el) {
if (!this.Walker())
return 0
pats := []
cur := el
Loop 100 {
if !(cur := this.Parent(cur))
break
if (cur.Hwnd)
break
if (pat := this.Pat(cur, 10004)) {
vs := 0, vp := -1.0
try ComCall(10, pat, "Int*", &vs)
try ComCall(6, pat, "Double*", &vp)
if (vs && vp > 0)
pats.Push(pat)
}
}
n := 0
Loop pats.Length {
pat := pats[pats.Length - A_Index + 1]
try {
ComCall(4, pat, "Double", -1.0, "Double", 0.0)
n++
}
}
return n
}
static ScrollIntoView(el, &err := "") {
err := ""
if !(pat := this.Pat(el, 10017)) {
err := "스크롤 요청 미지원"
return false
}
try {
ComCall(3, pat)
return true
}
err := "스크롤 요청 실패"
return false
}
static ClickElement(el, x, y, &why := "", dry := false) {
static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
why := ""
if (!el || !this.Init()) {
why := "찾아 둔 요소가 없음"
return ""
}
ct := 0
try ComCall(21, el, "Int*", &ct)
if (!ct) {
why := "찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)"
return ""
}
if (ct == 50003 && (trig := this.SameSizeInvokeParent(el)) && (pat := this.Pat(trig, 10000))) {
if (dry)
return "Invoke(감싼 요소)"
try {
ComCall(3, pat)
return "Invoke"
}
}
if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
how := this.ClickAction(inner, , dry)
if (how != "")
return dry ? "안쪽 종류 " inner.CT ": " how : how
}
how := this.ClickAction(el, &w2, dry)
if (how == "")
why := (w2 != "") ? w2 : "찾아 둔 요소(종류 " ct ")에 누를 동작이 없음"
return how
}
static SameSizeInvokeParent(el) {
r0 := Buffer(16, 0)
try ComCall(43, el, "Ptr", r0)
cur := el
Loop 2 {
if !(cur := this.Parent(cur))
return 0
r := Buffer(16, 0)
try ComCall(43, cur, "Ptr", r)
Loop 4
if (Abs(NumGet(r, (A_Index - 1) * 4, "Int") - NumGet(r0, (A_Index - 1) * 4, "Int")) > 2)
return 0
if this.Pat(cur, 10000)
return cur
}
return 0
}
static InnerTarget(el, x, y) {
if !(cond := this.CondCT(50000, 50002, 50003, 50004, 50005, 50007, 50013, 50019, 50024))
return 0
kind := this.KindOf("state")
if !(arr := this.FindAllElements(el, cond, kind))
return 0
checks := 0, check := 0, best := 0, bestArea := 0
for e in UIAScan(0, arr, this.ArrLen(arr), kind != "base") {
ect := e.CT
if (ect == 50002 || ect == 50013) {
checks++
if (!check)
check := e
}
r := e.Rect
area := r.w * r.h
if (area > 0 && x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h && (!best || area < bestArea))
best := e, bestArea := area
}
return (checks == 1) ? check : best
}
static InnerCheckState(target) {
if (!IsObject(target) || !target.HasOwnProp("ref") || !IsObject(target.ref) || !this.Init())
return -1
if !(inner := this.InnerTarget(target.ref, target.cx, target.cy))
return -1
ct := inner.CT
return (ct == 50002 || ct == 50013) ? this.GetSelectedState(inner) : -1
}
static ClickAction(el, &why := "", dry := false) {
static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
why := ""
ct := 0
try ComCall(21, el, "Int*", &ct)
if (ct == 50004) {
if (dry)
return "포커스"
try {
ComCall(3, el)
return "포커스"
}
return ""
}
Call3(id, name) {
if !(p := UIAHelper.Pat(el, id))
return ""
if (dry)
return name
try {
ComCall(3, p)
return name
}
return ""
}
if ((how := Call3(10000, "Invoke")) != "")
return how
if (p := this.Pat(el, 10018)) {
bstr := 0
try ComCall(15, p, "Ptr*", &bstr)
if (this.TakeBStr(bstr) != "") {
if (dry)
return "기본동작"
try {
ComCall(4, p)
return "기본동작"
}
}
}
if (!items.Has(ct)) {
if ((how := Call3(10015, "Toggle")) != "")
return how
if (p := this.Pat(el, 10005)) {
st := -1
try ComCall(5, p, "Int*", &st)
if (st == 0) {
if (dry)
return "Expand"
try {
ComCall(3, p)
return "Expand"
}
} else if (st == 1 || st == 2) {
if (dry)
return "Collapse"
try {
ComCall(4, p)
return "Collapse"
}
}
}
}
if (this.GetIsSelected(el, true) == 1) {
why := "이미 선택된 항목이라 누르지 않음 (크롬 Select는 이미 선택된 항목에 아무것도 안 함)"
return ""
}
return Call3(10010, "Select")
}
static dumpUntil := 0
static DumpLive() => (A_TickCount < this.dumpUntil)
static slowSeq := 0
static DumpTook(t0) {
if (A_TickCount - t0 > 1000)
this.dumpUntil := 0, this.slowSeq++
}
static CachedCT(el, &ct) {
ct := 0
try {
ComCall(53, el, "Int*", &ct)
return true
}
return false
}
static DumpEls(els, reason := "") {
static budgetMs := 2000
out := [], t0 := A_TickCount
prevUntil := this.dumpUntil, seq0 := this.slowSeq
this.dumpUntil := t0 + budgetMs
try {
hwnd := OptGet(els, "hwnd", 0), cts := OptGet(els, "cts", 0), targets := OptGet(els, "targets", 0), wantFocus := OptGet(els, "focus", false)
cts := IsObject(cts) ? cts : [], targets := IsObject(targets) ? targets : []
win := { x: 0, y: 0, w: 0, h: 0 }
if (hwnd) {
try {
WinGetPos(&px, &py, &pw, &ph, "ahk_id " hwnd)
win := { x: px, y: py, w: pw, h: ph }
}
}
if (hwnd && this.lastLen < 0 && this.lastHwnd == hwnd) {
this.dumpUntil := 0
if (wantFocus || targets.Length)
out.Push("실시간 읽기 생략 (같은 창의 직전 화면 읽기가 실패 - 응답 없는 창에 다시 읽기를 보내지 않음)")
}
if (wantFocus) {
if this.DumpLive() {
tf := A_TickCount
fEl := this.Focused()
this.DumpTook(tf)
out.Push(fEl ? MaskDigits("커서 " this.ElLine(fEl, win.x, win.y)) : "커서: 커서 요소를 읽지 못함")
} else
out.Push("커서: 생략 (시간 한도·응답 느림)")
}
if (targets.Length) {
src := []
for t in targets
if (IsObject(t) && t.HasOwnProp("ref") && IsObject(t.ref))
src.Push(t.ref)
out.Push("요소: 호출부가 넘긴 대상 " src.Length "개")
this.DumpTargets(src, win, out, budgetMs)
} else if (cts.Length && hwnd)
this.DumpByType(hwnd, cts, OptGet(els, "want", 0), reason, win, out, budgetMs)
else
out.Push("요소: 넘겨받은 것 없음")
} catch as e {
out.Push("요소 정보 읽는 중 오류 (건너뜀): " Type(e))
} finally {
this.dumpUntil := (this.slowSeq != seq0) ? 0 : prevUntil
}
if (A_TickCount - t0 > budgetMs)
out.Push("(요소 정보에 " (A_TickCount - t0) "ms - 시간 한도 " budgetMs "ms)")
return out
}
static DumpTargets(src, win, out, budgetMs) {
rows := [], skipped := 0, onN := 0, notRead := 0
for el in src {
cachedEl := this.CachedCT(el, &ct)
if (!cachedEl && !this.DumpLive()) {
notRead++
continue
}
tr := A_TickCount
if (!cachedEl)
ct := el.CT
if (ct == 50020)
continue
name := Trim(el.Name)
if (InStr(name, "콜센터") || InStr(name, "고객님")) {
skipped++
continue
}
lab := this.LabelOf(name)
off := el.Off
if (!cachedEl)
this.DumpTook(tr)
onN += !off
rows.Push({ el: el, rank: ((lab != "") ? 0 : 2) + (off ? 1 : 0) })
}
out.Push("요약: 화면 안 " onN "개 / 고객 정보 우려로 뺌 " skipped "개" (notRead ? " / 시간 한도·응답 느림으로 읽지 않음 " notRead "개" : ""))
picked := 0
while (rows.Length) {
if (picked && !this.DumpLive()) {
out.Push("… (시간 한도 " budgetMs "ms·응답 느림으로 여기서 줄임 - 남은 대상 " rows.Length "개)")
break
}
bi := 1
for i, r in rows
if (r.rank < rows[bi].rank)
bi := i
r := rows.RemoveAt(bi)
picked++
out.Push(MaskDigits("#" picked " " this.ElLine(r.el, win.x, win.y)))
}
}
static DumpByType(hwnd, cts, want, reason, win, out, budgetMs) {
static maxWant := 8, maxShortPer := 3, maxShortAll := 9, maxLongWant := 2, maxLongElse := 3
if (this.lastLen < 0 && this.lastHwnd == hwnd) {
out.Push("요소: 생략 (같은 창의 직전 화면 읽기가 실패 - 응답 없는 창에 다시 읽기를 보내지 않음)")
return
}
types := [], ctText := ""
for t in cts
if (t != 50020)
types.Push(t), ctText .= ((ctText != "") ? "·" : "") t
if (!types.Length) {
out.Push("요소: 넘겨받은 종류가 글자(50020)뿐이라 읽지 않음")
return
}
wants := [], seen := Map(), wantMax := maxWant, autoW := Map()
AddWant(w, auto := false) {
w := Trim(w)
if (w != "" && !seen.Has(w) && wants.Length < wantMax) {
seen[w] := true, wants.Push(w)
if (auto)
autoW[w] := true
}
}
if IsObject(want)
for w in want
AddWant(w)
for w in this.WantFromText(reason)
AddWant(w, true)
ts := A_TickCount
src := this.Scan(hwnd, this.CondCT(types*), "진단", "dump")
scanMs := A_TickCount - ts
if (src.n < 0) {
out.Push(MaskDigits("읽기: 종류 " ctText " / 화면 읽기 실패 / " scanMs " ms"))
return
}
if (this.dumpUntil)
this.dumpUntil := A_TickCount + budgetMs
onN := 0, skipped := 0, notRead := 0
rows := []
hits := []
for w in wants
hits.Push({ n: 0, on: 0, off: 0, items: [] })
byCt := Map()
for el in src {
cachedEl := this.CachedCT(el, &ct)
if (!cachedEl && !this.DumpLive()) {
notRead++
continue
}
tr := A_TickCount
if (!cachedEl)
ct := el.CT
if (ct == 50020)
continue
name := Trim(el.Name)
if (InStr(name, "콜센터") || InStr(name, "고객님")) {
skipped++
continue
}
lab := this.LabelOf(name)
off := el.Off ? 1 : 0
rc := el.Rect
if (!cachedEl)
this.DumpTook(tr)
onN += !off
if !byCt.Has(ct)
byCt[ct] := { n: 0, on: 0, labs: Map(), noN: 0, noOn: 0 }
g := byCt[ct], g.n += 1, g.on += !off
if (lab != "") {
if !g.labs.Has(lab)
g.labs[lab] := [0, 0]
c := g.labs[lab], c[1] += 1, c[2] += !off
} else
g.noN += 1, g.noOn += !off
for i, w in wants
if (lab != "" && (lab == w || lab == w "…")) {
h := hits[i], h.n += 1
if (off)
h.off += 1
else
h.on += 1
h.items.Push({ el: el, ct: ct, rc: rc, off: off })
}
rows.Push({ el: el, rank: ((lab != "") ? 0 : 2) + off })
}
out.Push(MaskDigits("읽기: 종류 " ctText " / 받은 " src.n " (화면 안 " onN ") / 고객 정보 우려로 뺌 " skipped " / 못 읽음 " notRead " / " scanMs " ms"))
if (wants.Length) {
out.Push("찾던 것 (이름마다 개수 - 짧은 줄은 화면 안 먼저 " maxShortPer "개까지, 모두 " maxShortAll "줄까지):")
shortN := 0
for i, w in wants {
h := hits[i]
out.Push(MaskDigits("  '" w "' " (h.n ? h.n " (화면 안 " h.on "·밖 " h.off ")" : "없음" (autoW.Has(w) ? " (읽은 종류 " ctText " 안에서)" : ""))))
k := 0
for pass in [0, 1]
for it in h.items
if (it.off == pass && k < maxShortPer && shortN < maxShortAll) {
out.Push(MaskDigits("    " this.DumpShort(it, win)))
k++, shortN++
}
}
} else
out.Push("찾던 것: (넘겨받은 이름 없음 - 이유 문구에도 라벨 이름 없음)")
out.Push("개수표 (종류마다 - 라벨 이름 개수(괄호 = 화면 안), 많은 순 5개):")
for t in types {
if !byCt.Has(t) {
out.Push("  " t "(" this.CtName(t) ") 0개")
continue
}
g := byCt[t], arr := []
for lab, c in g.labs
arr.Push({ lab: lab, n: c[1], on: c[2] })
s := "", shown := 0, restK := 0, restN := 0, restOn := 0
while (arr.Length) {
bi := 1
for i, a in arr
if (a.n > arr[bi].n)
bi := i
a := arr.RemoveAt(bi)
if (shown < 5)
s .= " · '" a.lab "' " a.n "(" a.on ")", shown++
else
restK++, restN += a.n, restOn += a.on
}
if (restK)
s .= " · 다른 라벨 " restK "종 " restN "(" restOn ")"
s .= " · 라벨 아님 " g.noN "(" g.noOn ")"
out.Push(MaskDigits("  " t "(" this.CtName(t) ") " g.n "개: " SubStr(s, 4)))
}
picked := []
for pass in [0, 1]
for i, w in wants
for it in hits[i].items {
if (it.off != pass || picked.Length >= maxLongWant)
continue
dup := false
for p in picked
if (p == it.el)
dup := true
if (!dup)
picked.Push(it.el)
}
if (picked.Length)
out.Push("자세히 (긴 줄 - 찾던 것 중 화면 안 먼저 " maxLongWant "개까지):")
else {
out.Push("자세히 (긴 줄 - 찾던 것이 없어 라벨·화면 안·문서 순 " maxLongElse "개):")
while (picked.Length < maxLongElse && rows.Length) {
bi := 1
for i, r in rows
if (r.rank < rows[bi].rank)
bi := i
picked.Push(rows.RemoveAt(bi).el)
}
}
for i, el in picked {
if (i > 1 && !this.DumpLive()) {
out.Push("… (시간 한도 " budgetMs "ms·응답 느림으로 여기서 줄임)")
break
}
out.Push(MaskDigits("#" i " " this.ElLine(el, win.x, win.y)))
}
}
static DumpShort(it, win) {
rc := it.rc
s := it.ct "(" this.CtName(it.ct) ") | 창 " (rc.x - win.x) "," (rc.y - win.y) " " rc.w "x" rc.h " | " (it.off ? "화면 밖(" this.OffWhere(rc, win) ")" : "화면 안")
if !this.DumpLive()
return s " | 사용 생략"
tp := A_TickCount
s .= " | 사용 " this.GetEnabled(it.el)
this.DumpTook(tp)
if (it.ct == 50003 || (this.CachedProp(it.el, 30028, &has) && has)) {
if !this.DumpLive()
return s " | 펼침 생략"
tp := A_TickCount
s .= " | 펼침 " this.GetExpandState(it.el)
this.DumpTook(tp)
}
return s
}
static OffWhere(rc, win) {
if (rc.w <= 0 || rc.h <= 0)
return "크기 0"
if (!win.w || !win.h)
return "창 크기 모름"
if (rc.y >= win.y + win.h)
return "창 기준 아래 +" (rc.y - (win.y + win.h))
if (rc.y + rc.h <= win.y)
return "창 기준 위 -" (win.y - (rc.y + rc.h))
if (rc.x + rc.w <= win.x)
return "창 기준 왼쪽"
if (rc.x >= win.x + win.w)
return "창 기준 오른쪽"
return "창 안 - 스크롤 칸 밖"
}
static WantFromText(text) {
out := [], seen := Map()
if (text == "")
return out
pos := 1
while (pos := RegExMatch(text, "'([^'\r\n]{1,40})'|\[([^\]\r\n]{1,40})\]", &m, pos)) {
s := (m[1] != "") ? m[1] : m[2]
pos += m.Len
if (this.labels.Has(s) && !seen.Has(s)) {
seen[s] := true, out.Push(s)
if (out.Length >= 5)
break
}
}
return out
}
static ElLine(el, wx, wy) {
cached := this.CachedCT(el, &ct)
if (!cached) {
if !this.DumpLive()
return "(시간 한도·응답 느림으로 요소 정보 생략)"
th := A_TickCount
ct := el.CT
this.DumpTook(th)
if !this.DumpLive()
return ct "(" this.CtName(ct) ") | (응답 느림 - 나머지 생략)"
th := A_TickCount
}
name := Trim(el.Name), rc := el.Rect, off := el.Off
if (!cached)
this.DumpTook(th)
s := ct "(" this.CtName(ct) ") | 이름 " this.NameShown(name, this.LabelOf(name))
. " | 창 기준 " (rc.x - wx) "," (rc.y - wy) " " rc.w "x" rc.h " | " (off ? "화면 밖" : "화면 안")
s .= " | 역할 " this.DumpText(el, 30101, 30) " | 클래스 " this.DumpText(el, 30012, 60)
Loop 7 {
if !this.DumpLive() {
s .= " | (시간 한도·응답 느림으로 여기부터 생략)"
break
}
tp := A_TickCount
switch A_Index {
case 1: s .= " | 사용가능 " this.GetEnabled(el)
case 2: s .= " | 선택 " this.GetIsSelected(el)
case 3: s .= " 체크 " this.GetToggleState(el)
case 4: s .= " 펼침 " this.GetExpandState(el)
case 5: s .= " aria " this.AriaKeys(el)
case 6: s .= " | 동작 " this.PatternList(el)
case 7: s .= " | 부모 " this.ParentChain(el, 3)
}
if (A_Index <= 5)
this.DumpTook(tp)
}
return s
}
static DumpText(el, pid, lim) {
if !this.CachedProp(el, pid, &v) {
if !this.DumpLive()
return "…생략"
tp := A_TickCount
ok := this.LiveProp(el, pid, &v)
this.DumpTook(tp)
if (!ok)
return "?"
}
return this.ClipText(v, lim)
}
static ClipText(v, lim := 60) {
v := Trim(RegExReplace(v, "\s+", " "))
if (v == "")
return "-"
if (InStr(v, "콜센터") || InStr(v, "고객님"))
return "(가림)"
return (StrLen(v) > lim) ? SubStr(v, 1, lim) "…(" StrLen(v) "자)" : v
}
static SetLabels(exact, prefix := "") {
m := Map()
for s in exact
if (s != "")
m[s] := true
this.labels := m
this.prefixes := IsObject(prefix) ? prefix : []
}
static LabelOf(name) {
if (name != "" && this.labels.Has(name))
return name
for p in this.prefixes
if (p != "" && SubStr(name, 1, StrLen(p)) == p)
return p "…"
return ""
}
static NameShown(name, lab := -1) {
if (name == "")
return "(이름 없음)"
if (InStr(name, "콜센터") || InStr(name, "고객님"))
return "(가림)"
if (lab == -1)
lab := this.LabelOf(name)
if (lab != "")
return "'" lab "'" ((SubStr(lab, -1) == "…") ? "(" StrLen(name) "자)" : "")
return "(이름 " StrLen(name) "자)"
}
static CtName(ct) {
static m := Map(50000, "단추", 50002, "체크", 50003, "콤보", 50004, "편집칸", 50005, "링크", 50007, "목록항목", 50008, "목록"
, 50013, "라디오", 50017, "상태표시", 50018, "탭", 50019, "탭항목", 50020, "글자", 50023, "트리", 50024, "트리항목", 50025, "사용자정의"
, 50026, "묶음", 50029, "데이터항목", 50030, "문서", 50032, "창", 50033, "틀")
return m.Has(ct) ? m[ct] : "?"
}
static AriaKeys(el) {
a := this.GetAria(el), s := "", pos := 1
while (pos := RegExMatch(a, "i)(?:^|;)\s*(selected|checked|expanded|pressed)=(true|false|mixed)", &m, pos)) {
s .= ((s != "") ? "," : "") m[1] "=" m[2]
pos += m.Len
}
return (s != "") ? s : "-"
}
static PatternList(el) {
static pats := [[30031, "Invoke"], [30036, "Select"], [30041, "Toggle"], [30028, "Expand"], [30043, "Value"], [30035, "ScrollItem"], [30090, "Legacy"]]
s := ""
for pp in pats {
if !this.CachedProp(el, pp[1], &v) {
if !this.DumpLive() {
s .= ((s != "") ? "," : "") "…생략"
break
}
tp := A_TickCount
if !this.LiveProp(el, pp[1], &v)
v := 0
this.DumpTook(tp)
}
if (v)
s .= ((s != "") ? "," : "") pp[2]
}
return (s != "") ? s : "-"
}
static ParentChain(el, n := 3) {
if !(w := this.Walker())
return "-"
cr := this.CacheReq("dump"), s := "", cur := el
Loop n {
if !this.DumpLive() {
s .= ((s != "") ? " < " : "") "…생략"
break
}
tp := A_TickCount
p := 0
try {
if (cr)
ComCall(9, w, "Ptr", cur, "Ptr", cr, "Ptr*", &p)
else
ComCall(3, w, "Ptr", cur, "Ptr*", &p)
}
this.DumpTook(tp)
if (!p)
break
cur := UIAEl(p)
nm := Trim(cur.Name)
role := (this.CachedProp(cur, 30101, &rv) && Trim(rv) != "") ? " " this.ClipText(rv, 20) : ""
s .= ((s != "") ? " < " : "") cur.CT role " " this.NameShown(nm, this.LabelOf(nm))
}
return (s != "") ? s : "-"
}
}
class ConfigFile {
__New(path, section, parseFn, applyFn, emptyFn, opts := "") {
SplitPath(path, &fileName)
o := IsObject(opts) ? opts : {}
this.path      := path
this.section   := section
this.label     := fileName " [" section "]"
this.parseFn   := parseFn
this.applyFn   := applyFn
this.emptyFn   := emptyFn
this.optional  := o.HasOwnProp("optional") && o.optional
this.missText  := o.HasOwnProp("missText") ? o.missText : "설정 구역에 '===== [" section "] =====' 줄이 없어 기본값을 사용합니다"
this.missFn    := o.HasOwnProp("missFn") ? o.missFn : ""
this.stamp     := ""
this.loaded    := false
this.warnedKey := ""
}
Load() {
if !FileExist(this.path) {
this.stamp  := ""
this.loaded := false
return false
}
stamp := SafeGetFileStamp(this.path)
if (stamp != "" && stamp == this.stamp && this.loaded)
return false
try text := ReadTextAuto(this.path)
catch
return false
sec := ExtractSettingsSection(text, this.section)
if (sec.found)
res := this.parseFn.Call(sec.text)
else {
res := { data: this.emptyFn.Call(), warnings: [] }
if (!this.optional)
res.warnings.Push(this.missText)
if (this.missFn != "" && (extra := this.missFn.Call(text)) != "")
res.warnings.Push(extra)
}
if (this.applyFn.Call(res.data)) {
this.stamp  := stamp
this.loaded := true
}
if (res.warnings.Length) {
wText := ""
for w in res.warnings
wText .= "|" w
if ((stamp "|" wText) != this.warnedKey) {
this.warnedKey := stamp "|" wText
for w in res.warnings
Log("CFG  " this.label ": " w)
ConfigNotice.AddWarnings(this.label, res.warnings)
}
}
return true
}
}
ExtractSettingsSection(fileText, name) {
inSection := false, found := false, text := "", n := 0
Loop Parse, fileText, "`n", "`r" {
if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$", &m) {
inSection := (m[1] == name)
if (inSection)
found := true
continue
}
if (inSection)
text .= (n++ ? "`n" : "") A_LoopField
}
return { found: found, text: text }
}

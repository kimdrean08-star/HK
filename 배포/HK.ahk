#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook true
A_MenuMaskKey := "vkE8"
ListLines(false)
KeyHistory(0)
ProcessSetPriority("Normal")
SetTitleMatchMode(2)
SendMode("Event")
SetKeyDelay(-1, -1)
SetStoreCapsLockMode(false)
SetControlDelay(10)
SetWinDelay(10)
OnError(HandleGlobalError)
global ScriptVersion        := "0.29.0"
global LogDir              := A_ScriptDir "\logs"
global LogEnabled          := true
global MacroStartTick      := 0
global BgStopNote          := ""
global RunLog              := []
global RunLogDrop          := 0
global RunLogName          := ""
global StopRecorded        := false
global StopRecordedFor     := ""
global LastStopFile        := ""
global IsConfirming        := false
if (Ord("한") != 0xD55C) {
MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"
. A_ScriptName "`n"
. "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
ExitApp()
}
global IsMacroRunning      := false
global MacroName           := ""
global MacroStep           := ""
global LastPasteTick       := 0
global TargetChromeHwnd    := 0
global SoftphoneChromeHwnd := 0
global WaitScale           := 1.0
global StepLogOn           := true
global ClickRefocusN       := 0
GroupAdd("SfBrowser", "ahk_exe chrome.exe")
GroupAdd("SfBrowser", "ahk_exe msedge.exe")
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
at := " @" mm[2]
break
}
}
try Log("WAIT [" MacroName "] " ((MacroStep != "") ? MacroStep : "-"), at " | " res)
}
WaitStableRect(scanFn, timeoutMs, &seen := false, tolPx := 2, first := 0) {
global IsMacroRunning, StepLogOn
prev := IsObject(first) ? first : 0, found := false, start := A_TickCount
if IsObject(first)
Sleep(60)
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
MaskDigits(s) {
s := RegExReplace(s, "(?<!\d)(0\d{1,2})[-. ]\d{3,4}[-. ](\d{4})(?!\d)", "$1-****-$2")
return RegExReplace(s, "(?<!\d)(\d{3})\d{2,}(\d{2})(?!\d)", "$1***$2")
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
try {
A_Clipboard := ""
Send("^c")
if !ClipWait(timeout)
return ""
return Trim(A_Clipboard, " `t`r`n")
} catch
return ""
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
PasteAndConfirm(text, minWaitMs := 350, knownEmpty := false) {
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
info := "커서가 있는 칸을 읽지 못함"
return -1
}
if (!nameOk) {
info := "커서가 있는 칸의 이름을 읽지 못함 (종류 " ct ")"
return -1
}
if (wantCt && !ct) {
info := "커서가 있는 칸의 종류를 읽지 못함 (이름 " UIAHelper.NameShown(n) ")"
return -1
}
info := "커서가 있는 칸: 종류 " ct " / 이름 " UIAHelper.NameShown(n)
return (n == want && (!wantCt || ct == wantCt)) ? 1 : 0
}
WaitFocus(want, wantCt := 50004, &info := "", timeoutMs := 1000) {
last := -1, inf := ""
if WaitUntil(() => ((last := FocusCheck(want, wantCt, &inf)) == 1), WaitMs(timeoutMs), 50, 2)
last := 1
info := inf
return last
}
IsBrowserExe(name) => (name = "chrome.exe" || name = "msedge.exe")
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
WebTopY(hwnd, wr := 0) {
if !IsObject(wr)
wr := GetWinRect(hwnd)
return wr[2] + WebEdgeRead(hwnd, wr).off
}
WebLeftX(hwnd, wr := 0) {
if !IsObject(wr)
wr := GetWinRect(hwnd)
return wr[1] + WebEdgeRead(hwnd, wr).offL
}
WebTopFallback(exe) => (exe = "msedge.exe") ? 90 : 129
WebEdgeRead(hwnd, wr) {
static memo := Map()
w := wr[3] - wr[1], h := wr[4] - wr[2]
prev := memo.Has(hwnd) ? memo[hwnd] : 0
if (prev && prev.w == w && prev.h == h && A_TickCount - prev.tick < (prev.ok ? 30000 : 5000))
return prev
exe := ""
try exe := WinGetProcessName("ahk_id " hwnd)
off := WebTopFallback(exe), offL := 8, ok := false
try {
if (doc := UIAHelper.TopDocOf(hwnd)) {
r := doc.Rect
if (r.w > 0 && r.h > 0 && r.y - wr[2] >= 0 && r.y - wr[2] <= 300)
off := r.y - wr[2], ok := true
if (ok && r.x - wr[1] >= 0 && r.x - wr[1] <= 600)
offL := r.x - wr[1]
}
}
if (!ok && prev && prev.ok && prev.w == w && prev.h == h)
off := prev.off, offL := prev.offL, ok := true
if (!prev)
UIAHelper.PruneGone(memo)
cur := memo[hwnd] := { w: w, h: h, off: off, offL: offL, ok: ok, exe: exe, tick: A_TickCount }
if (!prev || prev.off != off || prev.offL != offL || prev.ok != ok || prev.w != w || prev.h != h)
Log((ok ? "UIA  웹 화면 위 = 창 위 + " off " (창 " w "x" h ") · 왼쪽 + " offL
: "UIA  웹 화면 위를 못 읽음 -> 창 위 + " off "로 (창 " w "x" h ")") ((exe != "") ? " · " exe : ""))
return cur
}
ChromeWinList() {
wins := []
for h in WinGetList("ahk_group SfBrowser") {
t := ""
try t := WinGetTitle("ahk_id " h)
wins.Push({ hwnd: h, title: t })
}
return wins
}
ChromeRoleCands(wins, role, reg) {
out := []
for w in wins {
h := w.hwnd, t := w.title
if (t == "")
continue
if ((role != "main" && h == reg.main) || (role != "soft" && h == reg.soft) || (role != "csms" && h == reg.csms))
continue
if (role == "main")
ok := (InStr(t, "Salesforce") || InStr(t, "콜센터")) && !InStr(t, "Softphone") && !InStr(t, "AI상담비서") && !InStr(t, "CSMS")
else if (role == "soft")
ok := InStr(t, "Softphone", true)
else
ok := InStr(t, "CSMS") && !InStr(t, "Softphone")
if (ok)
out.Push(h)
}
return out
}
WinRolePick(wins, role, reg) {
cands := ChromeRoleCands(wins, role, reg)
n := cands.Length
if (role == "main") {
for h in ChromeRoleCands(wins, "csms", reg)
if (h != reg.csms)
return { hwnd: 0, n: n, why: "csms" }
}
return (n == 1) ? { hwnd: cands[1], n: 1, why: "" } : { hwnd: 0, n: n, why: (n == 0) ? "none" : "multi" }
}
WinTitleChanged(hwnd, t0) {
try return WinGetTitle("ahk_id " hwnd) != t0
return true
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
refExe := ClickFrontExe(ClickTargetWin(target))
exe := ClickFrontExe(activeBefore), fix := ""
if (exe == "") {
fw := ClickFrontWait(activeBefore, 0, refExe)
activeBefore := fw.hwnd, exe := fw.exe, fix := fw.fix
if (!IsMacroRunning)
return false
if (fix == "" && !ClickSameBrowser(exe, refExe)) {
StopForFocusLost(activeBefore, true)
return false
}
} else if !ClickSameBrowser(exe, refExe) {
if ClickOwnWin(activeBefore) {
StopForFocusLost(activeBefore, true)
return false
}
fix := "CLICK 앞 창 " exe " -> "
}
if (fix != "") {
h := ClickRefocus(target, fix)
if (!h) {
if (IsMacroRunning)
StopForFocusLost(activeBefore, true)
return false
}
activeBefore := h
}
if !(IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref)) {
StopForBgClickFail(target, "누를 곳을 찾지 못함")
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
nowHwnd := WinActive("A")
exe := ClickFrontExe(nowHwnd), fix := ""
if (exe == "") {
fw := ClickFrontWait(nowHwnd, activeBefore, refExe)
if (fw.back)
return true
nowHwnd := fw.hwnd, fix := fw.fix
} else if (!ClickSameBrowser(exe, refExe) && !ClickOwnWin(nowHwnd))
fix := "CLICK 누른 뒤 앞 창 " exe " -> "
if (fix != "" && IsMacroRunning && ClickRefocus(target, fix))
return true
if (IsMacroRunning)
StopForFocusLost(nowHwnd)
return false
}
return true
}
ClickFrontExe(hwnd) {
if !hwnd
return ""
try return WinGetProcessName("ahk_id " hwnd)
return ""
}
ClickOwnWin(hwnd) {
if !hwnd
return false
try return (WinGetPID("ahk_id " hwnd) == ProcessExist())
return false
}
ClickFrontIsOther(hwnd, refHwnd := 0) {
exe := ClickFrontExe(hwnd)
return (exe != "" && !ClickSameBrowser(exe, ClickFrontExe(refHwnd)) && !ClickOwnWin(hwnd))
}
ClickSameBrowser(exe, refExe) => (refExe != "") ? (exe = refExe) : IsBrowserExe(exe)
ClickFrontWait(first, backHwnd := 0, refExe := "") {
t0 := A_TickCount, cur := 0, exe := ""
Seen() {
cur := WinActive("A"), exe := ClickFrontExe(cur)
return (exe != "")
}
WaitUntil(Seen, WaitMs(500), 50, 3, false)
if (exe == "")
Seen()
ms := A_TickCount - t0
back := (backHwnd && cur == backHwnd)
head := "CLICK " (backHwnd ? "누른 뒤 " : "") "앞 창 없음(" (first ? "이름 못 읽음" : "0") ") -> "
fix := ""
if (exe == "")
fix := head ms "ms 동안 없음 -> "
else if (backHwnd ? back : ClickSameBrowser(exe, refExe))
Log(head ms "ms 뒤 크롬 다시 앞 - 계속")
else if (ClickSameBrowser(exe, refExe) || ClickOwnWin(cur))
Log(head ms "ms 뒤 다른 창(" exe ") - 멈춤")
else
fix := head ms "ms 뒤 다른 창(" exe ") -> "
return { hwnd: cur, exe: exe, back: back, fix: fix }
}
ClickRefocus(target, head) {
global ClickRefocusN, IsMacroRunning
static maxN := 3
want := ClickTargetWin(target)
if (!want) {
Log(head "누를 요소의 크롬 창을 모름 - 멈춤")
return 0
}
if (ClickRefocusN >= maxN) {
Log(head "한 작업에서 " maxN "번 넘음 - 멈춤")
return 0
}
ClickRefocusN += 1
t0 := A_TickCount
ok := ActivateWin(want, 0.75)
ms := A_TickCount - t0
if (!IsMacroRunning)
return 0
if (ok && WinActive("ahk_id " want)) {
Log(head "크롬 다시 앞으로 (" ms "ms) - 계속")
return want
}
Log(head "크롬을 앞으로 못 가져옴 (" ms "ms) - 멈춤")
return 0
}
ClickTargetWin(target) {
if !(IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref) && target.ref.HasOwnProp("win") && target.ref.win)
return 0
h := UIAHelper.TopOf(target.ref.win)
return (h && WinExist("ahk_id " h) && IsBrowserExe(ClickFrontExe(h))) ? h : 0
}
TargetPoint(t, &x, &y) {
x := t.HasOwnProp("cx") ? t.cx : 0
y := t.HasOwnProp("cy") ? t.cy : 0
}
LogOnce(text) {
static done := Map()
if done.Has(text)
return
done[text] := true
Log(text)
}
class UIAEl {
__New(p, sc := false, win := 0) {
this.Ptr := p, this.sc := sc, this.win := win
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
__New(root := 0, arr := 0, n := -1, sc := false, win := 0) {
this.root := root, this.arr := arr, this.n := n, this.sc := sc, this.win := win
this.ok := (arr && n > 0) ? true : false
}
__Enum(nv) {
i := 0, arr := this.arr, len := this.ok ? this.n : 0, sc := this.sc, win := this.win
Next(&a, &b := 0) {
while (i < len) {
p := 0
try ComCall(4, arr, "Int", i, "Ptr*", &p)
i++
if (!p)
continue
if (nv == 1)
a := UIAEl(p, sc, win)
else
a := i, b := UIAEl(p, sc, win)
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
static fillCond  := 0
static fillN     := -1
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
if (kind == "noOff")
return [30005, 30003, 30012, 30001]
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
static NameHasOK := -1
static SubstrOK() {
if (this.NameHasOK != -1)
return this.NameHasOK
ok := 0
try {
el := this.ElementFromHandle(A_ScriptHwnd)
nm := el ? this.GetBStrProp(el, 23) : ""
if (StrLen(nm) >= 4) {
part := SubStr(nm, 2, StrLen(nm) - 2)
ok := (this.HasMatch(el, 1, this.MakePropCondEx(30005, part, 2))
&& !this.HasMatch(el, 1, this.MakePropCondEx(30005, part, 0))
&& !this.HasMatch(el, 1, this.MakePropCondEx(30005, part "§HK없음§", 2))) ? 1 : 0
}
}
this.NameHasOK := ok
Log("UIA  이름 일부 일치 조건 " (ok ? "씀" : "못 씀 - 지금 조건으로 읽음") " (처음 한 번 HK 숨은 창으로 자가 확인)")
return ok
}
static MakePropCondEx(pid, str, flags) {
bstr := DllCall("oleaut32\SysAllocString", "WStr", str, "Ptr")
c := 0
try {
v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)
if (A_PtrSize = 8)
ComCall(24, this.uia, "Int", pid, "Ptr", v, "Int", flags, "Ptr*", &c)
else
ComCall(24, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Int", flags, "Ptr*", &c)
}
DllCall("oleaut32\SysFreeString", "Ptr", bstr)
if (!c)
throw Error("이름 조건을 만들지 못함")
return ComValue(13, c)
}
static CondNameHas(words*) {
if (!this.Init() || !this.SubstrOK() || !words.Length)
return 0
key := "has"
for w in words
key .= "|" w
if this.conds.Has(key)
return this.conds[key]
cond := 0
try {
for w in words {
c := this.MakePropCondEx(30005, w, 2)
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
static CondAnd(a, b) {
if (!a || !b || !this.Init())
return 0
key := "and|" a.Ptr "|" b.Ptr
if this.conds.Has(key)
return this.conds[key]
o := 0
try ComCall(25, this.uia, "Ptr", a, "Ptr", b, "Ptr*", &o)
return this.conds[key] := (o ? ComValue(13, o) : 0)
}
static CondOr(conds*) {
if (!conds.Length || !this.Init())
return 0
key := "or"
for c in conds {
if (!c)
return 0
key .= "|" c.Ptr
}
if this.conds.Has(key)
return this.conds[key]
cond := 0
try {
for c in conds {
if (!cond) {
cond := c
continue
}
o := 0
ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)
if (!o)
throw Error("OR 조건을 만들지 못함")
cond := ComValue(13, o)
}
} catch {
cond := 0
}
return this.conds[key] := cond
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
if !this.WokenMap.Has(targetHwnd)
this.PruneGone(this.WokenMap)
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
static Scan(hwnd, cond, tag := "", kind := "base", fillCond := 0) {
t := (tag != "") ? tag : "기타"
prevFill := this.fillCond, this.fillCond := fillCond
try
sc := this.ScanInner(hwnd, cond, t, this.KindOf(kind))
finally
this.fillCond := prevFill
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
this.fillN := -1
emptyTree := !this.TreeFilled(root, len, cond)
fullN := this.fillN
if (emptyTree) {
topHwnd := this.TopOf(hwnd)
renderLen := len
if (targetHwnd != topHwnd && this.UseTopDoc(topHwnd, cond, &root, &arr, &len, kind)) {
emptyTree := false
if !this.TopReadMap.Has(topHwnd) {
this.PruneGone(this.TopReadMap)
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
n := (emptyTree && len == 0 && fullN <= 0) ? -1 : len
return (len > 0) ? UIAScan(root, arr, n, (kind == "state" || kind == "dump"), hwnd) : UIAScan(0, 0, n)
}
static TopReadMap := Map()
static PruneGone(m) {
gone := []
for h in m
if !DllCall("IsWindow", "Ptr", h)
gone.Push(h)
for h in gone
try m.Delete(h)
return gone.Length
}
static TreeFilled(el, n, cond) {
if (n >= 5)
return true
if (cond && this.HasMatch(el, 4, this.CondCT(50000)))
return true
if (this.fillCond) {
this.fillN := this.CountOf(el, this.fillCond)
if (this.fillN >= 5)
return true
}
return false
}
static CountOf(el, cond) {
a := 0
if (el && cond)
try ComCall(6, el, "Int", 4, "Ptr", cond, "Ptr*", &a)
if (!a)
return -1
arr := ComValue(13, a)
return this.ArrLen(arr)
}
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
static ClickElement(el, x, y, &why := "") {
static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
why := ""
if (!el || !this.Init()) {
why := "누를 곳을 찾지 못함"
return ""
}
ct := 0
try ComCall(21, el, "Int*", &ct)
if (!ct) {
why := "누를 곳이 화면에서 사라짐 (화면이 다시 그려짐)"
return ""
}
if (ct == 50003 && (trig := this.SameSizeInvokeParent(el)) && (pat := this.Pat(trig, 10000))) {
try {
ComCall(3, pat)
return "Invoke"
}
}
if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
how := this.ClickAction(inner)
if (how != "")
return how
}
how := this.ClickAction(el, &w2)
if (how == "")
why := (w2 != "") ? w2 : "누를 수 없는 곳(종류 " ct ")"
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
static ClickAction(el, &why := "") {
static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
why := ""
ct := 0
try ComCall(21, el, "Int*", &ct)
if (ct == 50004) {
try {
ComCall(3, el)
return "포커스"
}
return ""
}
Call3(id, name) {
if !(p := UIAHelper.Pat(el, id))
return ""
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
try {
ComCall(3, p)
return "Expand"
}
} else if (st == 1 || st == 2) {
try {
ComCall(4, p)
return "Collapse"
}
}
}
}
if (this.GetIsSelected(el, true) == 1) {
why := "이미 골라져 있는 항목이라 누르지 않음"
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
__New(srcFn, section, parseFn, applyFn) {
this.srcFn     := srcFn
this.section   := section
this.label     := "설정 [" section "]"
this.parseFn   := parseFn
this.applyFn   := applyFn
this.stamp     := ""
this.loaded    := false
this.warnedKey := ""
}
Load() {
try src := this.srcFn.Call(this.section)
catch
return false
if !IsObject(src)
return false
stamp := src.HasOwnProp("stamp") ? String(src.stamp) : ""
if (stamp != "" && stamp == this.stamp && this.loaded)
return false
res := this.parseFn.Call(src.text)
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
IniTextEncode(s) {
s := StrReplace(String(s), "\", "\\")
s := StrReplace(s, "`r`n", "`n")
s := StrReplace(s, "`r", "`n")
s := StrReplace(s, "`n", "\n")
s := StrReplace(s, "`t", "\t")
s := StrReplace(s, '"', "\q")
s := StrReplace(s, "'", "\a")
s := StrReplace(s, "|", "\p")
body := Trim(s, " ")
if (body == "") {
out := ""
Loop StrLen(s)
out .= "\s"
return out
}
pre := "", post := ""
Loop StrLen(s) - StrLen(LTrim(s, " "))
pre .= "\s"
Loop StrLen(s) - StrLen(RTrim(s, " "))
post .= "\s"
return pre body post
}
IniTextDecode(s) {
s := String(s)
if !InStr(s, "\")
return s
out := "", i := 1, n := StrLen(s)
while (i <= n) {
c := SubStr(s, i, 1)
if (c == "\" && i < n) {
d := SubStr(s, i + 1, 1)
switch d, true {
case "\": out .= "\"
case "n": out .= "`n"
case "t": out .= "`t"
case "q": out .= '"'
case "a": out .= "'"
case "p": out .= "|"
case "s": out .= " "
default:  out .= c d
}
i += 2
continue
}
out .= c
i++
}
return out
}
IniFieldsPack(fields) {
s := ""
for f in fields
s .= (A_Index > 1 ? "|" : "") IniTextEncode(f)
return s
}
IniFieldsUnpack(s) {
out := []
for f in StrSplit(String(s), "|")
out.Push(IniTextDecode(f))
return out
}
UIAHelper.stateCacheOK := false
global HudIniFile           := A_ScriptDir "\HK_config.ini"
global OldHudIniFile        := A_ScriptDir "\hud_config.ini"
global SettingsGen          := 1
global LogKeepDays          := 14
global ContractNoPattern    := "^[1-9]\d{7}$"
global DummyContractNo      := "12345678"
global ProductMap           := Map()
global HistoryTemplates     := Map()
global Configs              := ""
global OptCurrent           := Map()
global AgentName            := ""
global PayLineText          := "{제품군} 납부방법 변경 완료 하였습니다."
global RecallLine           := "[재통화] {오늘} 고객요청"
global StaleRecheckSec      := 10
global CsmsLookupOn         := true
global F3ResultTarget       := "기타_기타"
global PrevHwnd               := 0
global Step3Context           := {}
global CurrentCustomerName  := ""
global CurrentPhoneNumber   := ""
global CurrentContractNo    := ""
global CurrentProductGroup  := ""
global CurrentProductGroups := ""
global CurrentBirthDate     := ""
global CurrentArsType       := ""
global CurrentCsmsName      := ""
global CurrentCsmsKind      := ""
global CurrentCsmsAddr      := ""
global CurrentCsmsPhone     := ""
global CurrentContractEnd   := ""
global CurrentContractStart := ""
global CurrentArsVerified   := false
global LastRecordedPhone    := ""
global CallWaitBasePhone    := ""
global Step3ClipBak         := ""
global Step3ClipBakAll      := ""
global Step4ClipBakText     := ""
global Step4ClipBakAll      := ""
global PendingRelease       := ""
global HudGui               := ""
global HudRowCtrls          := []
global HudWidth             := 440
global HudFontSize          := 16
global HudFontNow           := 14
global HudAlphaDef          := 178
global HudAlpha             := 178
global HudAlphaUser         := 0
global HudClickThrough      := false
global HudCellMap           := []
global HudInPrev            := false
global HudClickBar          := ""
global HudPress             := { on: false, cap: false, cx: 0, cy: 0, up: 0 }
global HudFontUser          := 0
global HudWidthPct          := 100
global HudWidthUser         := 0
global HudPadNow            := "아주좁게"
global HudHiddenByUser      := false
global HudPaused            := false
global HudOff               := false
global HudEdgeStep          := false
global HudEdgeAnchor        := 0
global IsWaitingCall        := false
global CallDeferNoticed     := false
global CallDeferPending     := false
global CallWaitEscTick      := 0
global CallWaitSoftMissing  := false
global CallWaitSawWait      := false
global CallWaitAfterCnt     := 0
global CallWaitDial         := false
global SoftEndAlarmOn       := true
global SoftEndSound         := "Speech Off.wav"
global SoftLastCell         := ""
global StaleRecheck         := { active: false, hwnd: 0, startTick: 0, checks: 0, kind: "samePhone", sec: 10 }
global F2RecMenuPending     := false
global RecommendWatchStartTick := 0
global RecommendWatchMaxMs     := 20000
global RecommendWaitSec        := 20
global AiClickTick             := 0
global RecShownTick            := 0
global AiClickContract         := ""
global RecommendWatchActive    := false
global LastProdSearch    := { term: "", sig: "" }
global RegGuide          := { active: false, startTick: 0, lastHwnd: 0 }
global CsmsChromeHwnd    := 0
global SymptomList := []
global SendTitleText := ""
global SendContentText := ""
ScreenLabels() {
global ProductMap, SymptomList, F3ResultTarget
static fixed := [
"콜대기", "업무예약", "통화중", "전화끊기", "대기", "후처리"
, "입력하세요.", "조회", "고객 통합 관리", "열기", "닫기", "Open", "Close"
, "구독 청약 내역조회", "YYYY.MM.DD", "입력하세요", "상세검색"
, "계약자연락처", "실사용자연락처"
, "구독고객명", "생년월일/사업자번호", "조회결과가 없습니다", "휴대폰번호", "전화번호", "주소", "계약번호", "실사용자"
, "계약종료일", "계약시작일"
, "구독여부", "구독여부 편집", "구독계약번호", "구독계약번호 편집", "Y"
, "검색 도구", "검색도구", "제품검색", "증상검색", "Search", "저장", "취소", "초기화", "최소화", "AI 추천"
, "처리내용", "무상", "유/무상", "적용"
, "처리결과", "처리결과 편집", "기타_기타", "응대중"
, "발송업무", "제목", "내용", "보내기" ]
out := fixed.Clone()
try {
for k, v in ProductMap {
out.Push(k)
if (IsObject(v) && v.HasOwnProp("mid"))
out.Push(v.mid)
}
}
try {
for s in SymptomList {
if (IsObject(s) && s.HasOwnProp("name"))
out.Push(s.name)
if (IsObject(s) && s.HasOwnProp("keyword"))
out.Push(s.keyword)
}
}
try out.Push(F3ResultTarget)
return out
}
ScreenLabelPrefixes() => ["AI 추천", "상담 결과 추천", "유/무상", "처리결과", "휴대폰번호", "전화번호", "전화하려면 클릭"]
RefreshScreenLabels() {
try UIAHelper.SetLabels(ScreenLabels(), ScreenLabelPrefixes())
}
movedNote := SettingsMoveOldIni()
Configs := {
Option:  ConfigFile(SettingsSrc, "옵션",     ParseOptions,     ApplyOptions),
Product: ConfigFile(SettingsSrc, "제품매핑", ProductRowsParse, ApplyProductMap),
History: ConfigFile(SettingsSrc, "이력셋",   HistoryRowsParse, ApplyHistoryTemplates),
Symptom: ConfigFile(SettingsSrc, "증상목록", SymptomRowsParse, ApplySymptomList),
Send:    ConfigFile(SettingsSrc, "발송문구", SendTextParse,    ApplySendMessage)
}
HudLoadLook()
try Configs.Option.Load()
catch Any as e
try Log("CFG  [옵션] 읽기 오류: " e.Message)
if (!KeyTbl.reg.Length)
KeysApply(KeysDefaultBind())
CleanupOldLogs(LogKeepDays)
Log("==== 스크립트 시작 (v" ScriptVersion ", AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")
if (movedNote != "")
Log("CFG  " movedNote)
for cfg in [Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
cfg.Load()
RefreshScreenLabels()
wasStopped := LoadSessionState()
stopFile := ""
try stopFile := IniRead(HudIniFile, "Stop", "File", "")
if (stopFile != "")
try IniDelete(HudIniFile, "Stop")
CreateHudGui()
stopLine := wasStopped ? "⚠️ 비상 중지 뒤 다시 켜짐" ((stopFile != "") ? " (로그 확인)" : "") : ""
hudOffNote := (HudOff ? " · 정보창 숨김 (F7)" : "") KeysNoteTake()
if (stopLine != "")
HudStatusRemember(stopLine)
autoNote := ""
if !StartupWindowRegistration((stopLine != "") ? stopLine " · " : "", hudOffNote, &autoNote)
Tip((stopLine != "") ? stopLine autoNote hudOffNote : "✅ HK v" ScriptVersion " 준비" autoNote hudOffNote, 3000, , false)
SetTimer(WatchSoftphoneCall, 500)
LockTargetChrome() {
global IsMacroRunning
if (IsMacroRunning)
return
if PopupManager.IsActive("winlock") {
PopupManager.Close()
return
}
if !WinActive("ahk_group SfBrowser") {
Tip("⚠️ 브라우저 창을 누른 뒤 Alt+Q", 2500, , false)
return
}
ShowWindowLockMenu(WinActive("A"))
}
ShowWindowLockMenu(hwnd) {
global TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
title := ""
try title := WinGetTitle("ahk_id " hwnd)
shortTitle := (StrLen(title) > 34) ? SubStr(title, 1, 34) "…" : title
mainState := !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? "등록 안 됨" : (TargetChromeHwnd == hwnd) ? "이 창" : "등록됨"
softState := !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? "등록 안 됨" : (SoftphoneChromeHwnd == hwnd) ? "이 창" : "등록됨"
csmsState := !CsmsRegHwnd() ? "등록 안 됨" : (CsmsChromeHwnd == hwnd) ? "이 창" : "등록됨"
isMain := (TargetChromeHwnd && TargetChromeHwnd == hwnd && WinExist("ahk_id " hwnd))
mainEmpty := (mainState == "등록 안 됨" && InStr(title, "CSMS"))
csmsNote := isMain ? "이 창은 상담 창 - CSMS가 2번 탭이면 누르지 마세요" : mainEmpty ? KeyText("상담 창이면 [F1] - CSMS가 2번 탭이면 누르지 마세요") : csmsState
isMain := isMain || mainEmpty
PopupManager.Show({
id: "winlock",
title: "브라우저 창 등록",
header: "=== 📌 브라우저 창 등록 ===",
width: isMain ? 500 : 380,
footer: "[F1 / F2 / F3] 선택   |   [Esc] 닫기",
rows: [
{ text: "이 창: " shortTitle, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
{ key: "F1", text: "[F1]  📌 상담 창(세일즈포스)으로 등록  (" mainState ")", color: "81C784", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "main") },
{ key: "F2", text: "[F2]  📞 소프트폰 창으로 등록  (" softState ")", color: "4FC3F7", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "softphone") },
{ key: "F3", text: "[F3]  🔍 CSMS 창으로 등록  (" csmsNote ")", color: "FFB74D", stepY: 32, action: (*) => RegisterLockedWindow(hwnd, "csms") }
]
})
}
RegisterLockedWindow(hwnd, kind) {
if (!hwnd || !WinExist("ahk_id " hwnd)) {
Tip("⚠️ 등록할 창이 없음 - 창을 누르고 다시 해 주세요", 2000, , false)
return
}
WinRoleSet(hwnd, kind)
SaveSessionState()
Log("REG  " WinRoleName(kind) " 직접 등록" WinExeTail(hwnd))
Tip((kind == "main") ? "✅ 상담 창 등록 완료" : (kind == "csms") ? "✅ CSMS 창 등록 완료" : "✅ 소프트폰 창 등록 완료", 2000, , false)
}
WinRoleSet(hwnd, kind) {
global TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
if (TargetChromeHwnd == hwnd)
TargetChromeHwnd := 0
if (SoftphoneChromeHwnd == hwnd)
SoftphoneChromeHwnd := 0
if (CsmsChromeHwnd == hwnd)
CsmsChromeHwnd := 0
if (kind == "main")
TargetChromeHwnd := hwnd
else if (kind == "csms")
CsmsChromeHwnd := hwnd
else
SoftphoneChromeHwnd := hwnd
if (kind != "csms")
WinRoleWhy((kind == "main") ? "main" : "soft", "")
}
WinRoleName(role) => (role == "main") ? "상담 창" : (role == "csms") ? "CSMS 창" : "소프트폰 창"
WinExeTail(hwnd) {
exe := ""
try exe := WinGetProcessName("ahk_id " hwnd)
return (exe != "") ? " · " exe : ""
}
GetTargetChromeHwnd() {
return WinRoleHwnd("main")
}
GetSoftphoneChromeHwnd() {
return WinRoleHwnd("soft")
}
CsmsRegHwnd() {
global CsmsChromeHwnd
return CsmsChromeHwnd ? SavedBrowserHwnd(String(CsmsChromeHwnd)) : 0
}
WinRegNow() {
global TargetChromeHwnd, SoftphoneChromeHwnd
return { main: (TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? TargetChromeHwnd : 0
, soft: (SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? SoftphoneChromeHwnd : 0
, csms: CsmsRegHwnd() }
}
WinRoleHwnd(role, quiet := false, &auto := false) {
global TargetChromeHwnd, SoftphoneChromeHwnd
auto := false
h := (role == "main") ? TargetChromeHwnd : SoftphoneChromeHwnd
if (h && WinExist("ahk_id " h)) {
WinRoleWhy(role, "")
return h
}
p := WinRolePick(ChromeWinList(), role, WinRegNow())
WinRoleWhy(role, p.why, p.n)
if (!p.hwnd)
return 0
WinAutoRegister(p.hwnd, role, 1, quiet)
auto := true
return p.hwnd
}
WinAutoRegister(hwnd, role, n, quiet := false) {
global IsMacroRunning, IsConfirming
WinRoleSet(hwnd, role)
SaveSessionState()
Log("REG  " WinRoleName(role) " 자동 등록 (후보 " n "개)" WinExeTail(hwnd))
if (!quiet && !(IsMacroRunning || IsConfirming || TipBg.run != ""))
Tip("✅ " WinRoleName(role) " 자동 등록", 2000, , false)
SettingsRegShow()
}
WinRoleWhy(role, why := "?", n := 0) {
static last := Map(), lastKey := Map()
if (why == "?")
return last.Has(role) ? last[role] : ""
k := (why == "") ? "" : why "|" n
if (k != "" && !(lastKey.Has(role) && lastKey[role] == k))
Log((why == "csms") ? "REG  " WinRoleName(role) " 자동 등록 안 함 - CSMS 화면인 창이 있음 (후보 " n "개 - Alt+Q로 고름)"
: "REG  " WinRoleName(role) " 후보 " n "개 - 자동 등록 안 함" ((why == "multi") ? " (여럿 - Alt+Q로 고름)" : ""))
last[role] := why, lastKey[role] := k
}
WinRoleFail(role, key := "") {
w := WinRoleWhy(role)
if (w == "multi")
return (role == "main") ? { reason: "상담 창이 여러 개라 저절로 등록하지 않음", todo: "쓸 상담 창을 누르고 Alt+Q [F1]로 등록해 주세요" }
: { reason: "소프트폰 창이 여러 개라 저절로 등록하지 않음", todo: "쓸 소프트폰 창을 누르고 Alt+Q [F2]로 등록해 주세요" }
if (w == "csms" && role == "main")
return { reason: "CSMS가 떠 있는 창이 있어 상담 창을 저절로 고르지 못함", todo: "쓸 상담 창을 누르고 Alt+Q [F1]로 등록" ((key != "") ? "한 뒤 " key : "") }
return 0
}
WinAutoRegisterMissing(quiet := true) {
s := ""
for role in ["main", "soft"] {
a := false
WinRoleHwnd(role, quiet, &a)
if (a)
s .= ((s != "") ? "·" : "") WinRoleName(role)
}
return s
}
StartupWindowRegistration(prefix := "", suffix := "", &autoNote := "") {
global RegGuide
auto := WinAutoRegisterMissing(true)
autoNote := (auto != "") ? " · " auto " 자동 등록" : ""
missing := MissingRegistrations()
if (missing == "")
return false
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }
Log("REG  시작 시 창 등록 안내 (미등록: " missing ")")
Tip(prefix "⚠️ 창 등록 필요: " missing " - 그 창을 한 번 눌러 주세요" autoNote suffix, 6000, , false)
SetTimer(RegGuideTick, 500)
return true
}
MissingRegistrations() {
global TargetChromeHwnd, SoftphoneChromeHwnd
s := ""
if !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd))
s .= "상담 창"
if !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd))
s .= (s != "" ? " / " : "") "소프트폰"
return s
}
StopRegGuide(msg := "") {
global RegGuide
SetTimer(RegGuideTick, 0)
RegGuide.active := false
if (msg != "")
Tip(msg, 3000, , false)
}
RegGuideTick() {
global RegGuide, IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
if (!RegGuide.active) {
SetTimer(RegGuideTick, 0)
return
}
if (PopupManager.IsOpen || IsMacroRunning || IsConfirming || A_IsSuspended || IsObject(SetWin.reg))
return
auto := WinAutoRegisterMissing(true)
missing := MissingRegistrations()
if (missing == "") {
Log("REG  창 등록 완료")
StopRegGuide("✅ 창 등록 완료" ((auto != "") ? " (" auto " 자동)" : ""))
return
}
if (auto != "")
Tip("✅ " auto " 자동 등록", 2000, , false)
if ((A_TickCount - RegGuide.startTick) > 300000) {
StopRegGuide("❌ 창 등록 안내 끝 - 필요하면 Alt+Q")
return
}
hwnd := WinActive("ahk_group SfBrowser")
if (!hwnd || hwnd == RegGuide.lastHwnd || hwnd == TargetChromeHwnd || hwnd == SoftphoneChromeHwnd || hwnd == CsmsChromeHwnd)
return
RegGuide.lastHwnd := hwnd
ShowWindowLockMenu(hwnd)
}
#HotIf KeyQueueCapturing()
*F1::
*F2::
*F3::
*F4::
*F5::
*F6::
*F7::
*F8::
*F9::
*F10::
*F11::
*F12:: KeyQueueStar(A_ThisHotkey)
*F1 up::
*F2 up::
*F3 up::
*F4 up::
*F5 up::
*F6 up::
*F7 up::
*F8 up::
*F9 up::
*F10 up::
*F11 up::
*F12 up:: KeyQueueUp(A_ThisHotkey)
#HotIf
#HotIf KeyHeldQIdle()
$F5::
$F6::
$F7::
$F9::
$F10::
$F11:: return
#HotIf KeyHeldQ()
$F5 up:: KeyQueueUp(A_ThisHotkey)
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf
KeyHeldQ(hk := "") {
k := KeyBase((hk != "") ? hk : A_ThisHotkey)
return (KeyQ.held.Has(k) && KeyQ.held[k] == "q")
}
KeyHeldQIdle(hk := "") => (KeyHeldQ(hk) && !KeyQueueCapturing() && !PopupManager.IsOpen)
EmergencyStopMacro(cause := "") {
global IsMacroRunning, Step3Context, Step4ClipBakAll, Step4ClipBakText, LastPasteTick, PendingRelease
global MacroName, StopRecorded, LastStopFile, HudIniFile
static stopping := false
if (stopping)
return
stopping := true
try KeyQueueCancel("비상 중지", false)
IsMacroRunning := true
if (PendingRelease != "") {
try PendingRelease.Call()
PendingRelease := ""
Log("STOP 눌린 채 끊긴 키를 뗌")
}
StopRecommendWatcher()
PopupManager.Close()
StopSoftphoneCallWatcher()
StopStalePhoneRecheck()
if (LastPasteTick && A_TickCount - LastPasteTick < 1500)
Sleep(500)
Step3Context := {}
RestoreStep3Clipboard()
if (IsObject(Step4ClipBakAll) || Step4ClipBakText != "") {
SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText)
Step4ClipBakAll := "", Step4ClipBakText := ""
}
why := (cause != "") ? cause : "원인 미상"
if (!StopRecorded && MacroName != "")
try StopRecord("비상 중지 - " why)
try LogRunEnd("중단 - 비상 중지(" why ")")
if (LastStopFile != "")
try IniWrite(LastStopFile, HudIniFile, "Stop", "File")
SaveSessionState(true)
Reload()
Sleep(10000)
Log("STOP 새로고침 뒤 10초 동안 이 프로세스가 닫히지 않음 (새로고침 실패) -> 종료")
MsgBox("HK를 다시 켜지 못했습니다.`nHK.ahk를 마우스로 두 번 눌러 다시 켜 주세요.", "비상 중지", "Icon! 0x40000")
ExitApp()
}
StopKeyDown(k) {
global IsMacroRunning, IsWaitingCall, IsConfirming, StaleRecheck, RegGuide
if KeyHeldByOther(k)
return
lab := KeyLabel(k)
KeyQueueCancel(lab)
if (IsConfirming)
return
if (IsMacroRunning) {
EmergencyStopMacro(lab)
} else if SettingsWinFront() {
} else if (IsWaitingCall) {
CallWaitEsc(A_TickCount)
} else if (StaleRecheck.active) {
StopStalePhoneRecheck()
Tip("❌ [F1] 재확인 취소", 1500)
} else if (RegGuide.active) {
StopRegGuide("❌ 창 등록 안내 끔 - 필요하면 Alt+Q")
}
}
PauseKeyDown(k) {
global IsMacroRunning, IsConfirming, IsWaitingCall, StaleRecheck, HudOff
if KeyHeldByOther(k)
return
role := KeyQueueRole(k)
if (!A_IsSuspended && role && KeyQueueTake(k))
return
if ((A_IsSuspended || !role) && KeyQueueDup(KeyBase(k)))
return
if (!A_IsSuspended && (IsMacroRunning || IsConfirming))
return
if (!A_IsSuspended && PopupManager.IsOpen) {
if (role)
KeyDispatch(k)
return
}
Suspend(-1)
SetHudVisible(!A_IsSuspended)
if (A_IsSuspended)
Tip(PauseTipText(IsWaitingCall, StaleRecheck.active), (IsWaitingCall || StaleRecheck.active) ? 4000 : 2500)
else
Tip("ℹ️ 일시정지 풀림" (HudOff ? " · 정보창 숨김 (F7)" : ""), 2000)
}
PauseTipText(waiting, recheck) {
return waiting ? "ℹ️ 일시정지 - 콜대기는 계속 (F8: 다시 켜기 / Esc 두 번: 콜대기 취소)"
: recheck ? "ℹ️ 일시정지 - 재확인은 계속 (F8: 다시 켜기 / Esc: 재확인 취소)" : "ℹ️ 일시정지 (F8: 다시 켜기)"
}
ReloadKeyDown(k) {
global IsMacroRunning
slot := KeyPopSlot(k), lab := KeyLabel(k)
if (IsMacroRunning) {
if KeyHeldByOther(k)
return
if (slot != "" && PopupManager.Busy && PopupManager.ActionKey == slot && GetKeyState(KeyBase(k), "P"))
return
EmergencyStopMacro(lab)
return
}
if KeyHeldQ(k)
return
KeyQueueCancel(lab, false)
Tip("ℹ️ HK 다시 켜는 중", 800)
Reload()
}
ReloadKeyUp(k) {
KeyQueueUp(k)
slot := KeyPopSlot(k)
if (slot != "" && PopupManager.ActionKey == slot)
PopupManager.ActionKey := ""
}
#HotIf KeyFixedPopup()
$F5:: FKeyDown("F5")
$F5 up:: KeyQueueUp("F5")
$F6::  PopupFKey("F6")
$F7::  PopupFKey("F7")
$F9::  PopupFKey("F9")
$F10:: PopupFKey("F10")
$F11:: PopupFKey("F11")
#HotIf
ReloadPopupKeyDown(k) {
global IsMacroRunning
if (IsMacroRunning) {
if KeyHeldByOther(k)
return
EmergencyStopMacro(KeyLabel(k) "(팝업 열림)")
return
}
if (KeyPopSlot(k) == "")
return
if KeyHeldQ(k)
return
KeyQueueCancel(KeyLabel(k))
PopupManager.HandleKey(k)
}
StopPopupKeyDown(k) {
global IsMacroRunning, IsConfirming
if KeyHeldByOther(k)
return
if (IsMacroRunning && !IsConfirming) {
EmergencyStopMacro(KeyLabel(k) "(팝업 열림)")
return
}
if SettingsWinFront() {
if (k == "Esc")
SettingsCancel()
return
}
KeyQueueCancel(KeyLabel(k))
PopupManager.Cancel()
}
#HotIf KeyFixedPend()
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf
KeyFixedPopup(hk := "") => (PopupManager.IsOpen && !KeyTbl.popOwn.Has(KeyBase((hk != "") ? hk : A_ThisHotkey)))
KeyFixedPend(hk := "") => (!KeyTbl.popOwn.Has(KeyBase((hk != "") ? hk : A_ThisHotkey)) && PopupFKey("", true, false, (hk != "") ? hk : A_ThisHotkey))
PopupFKey(k, checkUp := false, releaseUp := false, hk := "") {
static pend := Map()
key := KeyBase((hk != "") ? hk : A_ThisHotkey)
if (checkUp)
return (pend.Has(key) && A_TickCount - pend[key] < 3000)
if (releaseUp) {
if pend.Has(key)
pend.Delete(key)
KeyQueueUp(key)
return
}
pend[k] := A_TickCount
if !KeyQueueTake(k)
KeyDispatch(k)
}
Tip(msg, ms := 2000, bg := "", mem := true, keyed := false, rawMsg := "") {
global IsMacroRunning, MacroStartTick
raw := (keyed && rawMsg != "") ? rawMsg : msg
if (!keyed)
msg := KeyText(raw, true)
TipShowNow(msg, (ms > 0) ? "tip" : "bg")
if (ms > 0) {
if (mem)
HudStatusRemember((keyed && rawMsg == "") ? msg : raw)
TipBg.shown := ""
TipBg.tipText := msg, TipBg.tipUntil := A_TickCount + ms
TipBg.tipRaw := (keyed && rawMsg == "") ? "" : raw
if (!IsMacroRunning)
TipBg.run := ""
} else {
TipBg.tipUntil := 0
kind := (bg != "") ? bg : "run"
TipBg.%kind% := keyed ? msg : raw
TipBg.shown := kind
if (kind == "run")
TipBg.runTick := IsMacroRunning ? MacroStartTick : -1
}
SetTimer(HideTip, (ms > 0) ? -ms : 0)
}
HideTip() {
TipBg.tipUntil := 0
if (HudStatusOn() && HudStat.src == "hud") {
ToolTip(), TipBg.shown := ""
return
}
if TipBgShow()
return
ToolTip(), TipBg.shown := ""
if HudStatusOn()
HudStatusRest()
}
TipShowNow(msg, src) {
if HudStatusOn() {
ToolTip()
HudStatusShow(msg, src)
} else
ToolTip(msg)
}
class TipBg {
static run     := ""
static runTick := 0
static wait    := ""
static recheck := ""
static shown   := ""
static tipText := ""
static tipRaw  := ""
static tipUntil := 0
}
TipBgShow() {
global IsMacroRunning, IsWaitingCall, StaleRecheck, MacroStartTick
k := ""
try {
if (A_IsSuspended)
return false
k := (TipBg.run != "" && IsMacroRunning && TipBg.runTick == MacroStartTick) ? "run"
: (TipBg.recheck != "" && StaleRecheck.active) ? "recheck"
: (TipBg.wait != "" && IsWaitingCall) ? "wait" : ""
}
if (k == "")
return false
TipShowNow(KeyText(TipBg.%k%, true), "bg")
TipBg.shown := k
return true
}
TipBgEndRun() {
TipBg.run := ""
if (TipBg.shown == "run" && !TipBgShow() && HudStatusOn()) {
TipBg.shown := ""
HudStatusRest()
}
}
TipHideNow() {
SetTimer(HideTip, 0)
TipBg.tipUntil := 0
ToolTip()
TipBg.shown := ""
if HudStatusOn()
HudStatusRest()
}
CanStartMacro(quiet := false) {
global IsMacroRunning, IsConfirming
if (IsMacroRunning || IsConfirming) {
if (!quiet)
Tip("⚠️ 다른 작업 중 - 끝나면 다시 눌러 주세요", 1500, , false)
return false
}
return true
}
MacroShortName(name) {
static table := [["F1", "F1"], ["F2", "F2"], ["F3", "F3"], ["F4", "F4"], ["상담결과 추천", "추천"]
, ["이력셋", "이력셋"], ["변수", "붙여넣기"], ["빈 변수", "붙여넣기"]]
if InStr(name, "(Shift+F2)")
return "Shift+F2"
if InStr(name, "(Shift+F1)")
return "Shift+F1"
for pair in table
if (SubStr(name, 1, StrLen(pair[1])) = pair[1])
return pair[2]
return (Trim(name) != "") ? StrSplit(Trim(name), " ")[1] : "HK"
}
JobKeyLabel(job) {
static ids := Map("F1", "J1", "F2", "J2", "F3", "J3", "F4", "J4", "Shift+F1", "SF1", "Shift+F2", "SF2")
if !ids.Has(job)
return job
try return (KeyTbl.bind[ids[job]] == KeyAct(ids[job]).def) ? job : KeyLabel(KeyTbl.bind[ids[job]])
return job
}
BeginMacro(name, keepRunLog := false) {
global IsMacroRunning, MacroName, MacroStartTick, MacroStep, BgStopNote, StopRecorded, StopRecordedFor, RunLog, RunLogDrop, RunLogName, LastStopFile
global ClickRefocusN
IsMacroRunning := true
MacroName      := name
MacroStartTick := A_TickCount
MacroStep      := ""
ClickRefocusN  := 0
if (TipBg.runTick == -1)
TipBg.runTick := MacroStartTick
else
TipBg.run := ""
StopRecorded   := false, StopRecordedFor := ""
BgStopNote     := ""
LastStopFile   := ""
RunLogName     := name
if (!keepRunLog)
RunLog := [], RunLogDrop := 0
Log("RUN  [" name "] 시작")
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
first := IsMacroRunning, name := MacroName
LogRunEnd(result)
IsMacroRunning := false
MacroName      := ""
MacroStep      := ""
BgStopNote     := ""
TipBgEndRun()
if (first) {
try KeyQueueOnEnd(name, result)
catch Any as e
try KeyQueueCancel("작업 끝 처리 오류: " e.Message)
}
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
try KeyQueueCancel("오류", false)
try {
KeyQ.errHold := true
SetTimer(KeyQueueErrHoldEnd, -50, -1)
}
if (mode != "Return") {
try EndMacro("중단 - 오류" ((where != "") ? " (" where ")" : ""))
IsMacroRunning := false
MacroName      := ""
IsConfirming   := false
}
try LogRelease()
try Tip("⚠️ [" who "] " ((mode != "Return") ? "멈춤" : "오류") ((file != "") ? " (로그 확인)" : ""), 5000)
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
global LogDir, ScriptVersion, LogKeepDays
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
newDay := (fDay != "" && day != fDay)
try f.Close()
f := 0
if !DirExist(LogDir)
DirCreate(LogDir)
f := FileOpen(LogDir "\auto_" day "_v" ScriptVersion ".log", "a", "UTF-8")
fDay := day
if (newDay)
try CleanupOldLogs(LogKeepDays)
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
global LogDir, ScriptVersion, MacroName, MacroStartTick, RunLog, RunLogDrop, RunLogName
try {
if !DirExist(LogDir)
DirCreate(LogDir)
els  := OptGet(opt, "els", 0)
hwnd := OptGet(opt, "hwnd", (IsObject(els) && els.HasOwnProp("hwnd") && els.hwnd) ? els.hwnd : WinExist("A"))
head := []
head.Push("HK " ((kind == "WARN") ? "확인 안 됨" : (kind == "ERR") ? "오류" : "멈춤") " 기록 - 고객 이름·전화번호·계약번호·입력값은 넣지 않음 (7자리 이상 숫자는 가림)")
head.Push("판: HK " ScriptVersion " / AutoHotkey " A_AhkVersion)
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
global MacroName, MacroStartTick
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
try {
r := FlowScan.StopFacts()
for ln in (IsObject(r) ? r : [r])
if (ln != "")
lines.Push(ln)
} catch as e
lines.Push("(흐름 해석 줄을 만들지 못함 - " Type(e) ")")
return lines
}
StopRecord(reason, opt := 0) {
global MacroName, MacroStep, BgStopNote, LogEnabled, StopRecorded, StopRecordedFor, LastStopFile
kind := OptGet(opt, "kind", "STOP"), step := OptGet(opt, "step", (MacroName != "") ? MacroStep : ""), done := OptGet(opt, "done", (MacroName != "") ? KeyText(BgStopNote) : "")
runName := (MacroName != "") ? MacroName : OptGet(opt, "run", "")
again := (kind != "WARN" && StopRecorded && runName != "" && runName == StopRecordedFor)
file := (LogEnabled && !again) ? ErrorFileName() : ""
Log(Format("{:-4} ", kind) "[" ((runName != "") ? runName : "작업 없음") "] | " ((step != "") ? step : "-") " | " reason " | " ((done != "") ? done : "-")
, (file != "") ? " | 기록 " file : again ? " | (기록은 앞 오류 파일)" : "")
if ((todo := OptGet(opt, "todo", "")) != "")
Log("TODO [" JobKeyLabel(MacroShortName(runName)) "] " todo)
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
CutN(s, n) => (StrLen(s) > n) ? SubStr(s, 1, n - 1) "…" : s
if (!IsMacroRunning && OptGet(opt, "run", "") == "")
return ""
if !IsObject(opt)
opt := {}
rawTodo := OptGet(opt, "todo", ""), rawDone := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
if (rawTodo != "")
opt.todo := KeyText(rawTodo)
opt.done := KeyText(rawDone)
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
done := opt.done
file := StopRecord(reason, opt)
tw := OptGet(opt, "tipWord", "")
if (SubStr(OptGet(opt, "result", ""), 1, 2) == "완료")
tipText := "⚠️ [" who "] 완료" ((tw != "") ? " - " tw : "") (LogEnabled ? " (로그 확인)" : "")
else
tipText := "⚠️ [" who "] 멈춤" (LogEnabled ? " (로그 확인)" : ": " Cut40(reason))
rawTip := tipText
tipText := KeyText(tipText, true)
if (!LogEnabled) {
tipLine2 := OptGet(opt, "todo", ""), raw2 := rawTodo
if (tipLine2 == "")
tipLine2 := done, raw2 := rawDone
if (tipLine2 != "")
tipText .= "`n" CutN(tipLine2, 40 + Max(0, StrLen(tipLine2) - StrLen(raw2))), rawTip .= "`n" Cut40(raw2)
}
boxLine := "[" JobKeyLabel(who) "] " reason
if OptGet(opt, "reload", false) {
HudStatusRemember(rawTip)
TipHideNow()
LogRelease()
line2 := (done != "") ? done : OptGet(opt, "todo", "")
MsgBox(boxLine ((line2 != "") ? "`n" line2 : ""), OptGet(opt, "boxTitle", "작업 멈춤") " - [확인]을 누르면 HK가 다시 켜짐", "Icon! 0x40000")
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
HudStatusRemember(rawTip)
TipBg.shown := ""
if (IsMacroRunning)
EndMacro(OptGet(opt, "result", "중단 - " reason))
if OptGet(opt, "box", false) {
TipHideNow()
IsConfirming := true
todo := OptGet(opt, "todo", done)
try MsgBox(boxLine ((todo != "") ? "`n" todo : ""), OptGet(opt, "boxTitle", "HK 멈춤"), "Icon! 0x40000")
finally IsConfirming := false
TipBgShow()
} else {
Tip(tipText, LogEnabled ? Min(OptGet(opt, "ms", 4000), 6000) : 8000, "", true, true, rawTip)
}
return file
} finally {
busy := prevBusy, busyTick := prevTick
}
}
RestoreClipOrWarn(clipAll, clipText) {
if SafeRestoreClipboard(clipAll, clipText)
return true
Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
KeyQueueCancel("클립보드 못 되돌림", false)
Tip("⚠️ 복사해 둔 글을 되돌리지 못함 - 붙여넣기 전에 확인해 주세요", 3000)
return false
}
WaitSelectKeysUp() {
Loop 12 {
k := KeyBase(KeyPopPhys(A_Index))
if (KeyQ.held.Has(k) && KeyQ.held[k] == "q")
continue
if (GetKeyState(k, "P") && !KeyWait(k, "T1") && GetKeyState(k, "P"))
KeyQueueHeld(k, "q")
}
}
StopForBgClickFail(target, why) {
StopMacro("누르지 못함 - " why
, { reload: true, boxTitle: "작업 멈춤", els: { hwnd: WinExist("A"), targets: IsObject(target) ? [target] : [] }, todo: "화면을 확인하고 남은 일은 직접 해 주세요" })
}
StopForFocusLost(nowHwnd, beforeClick := false) {
info := nowHwnd ? "모름" : "없음(앞 창 0)"
if (nowHwnd) {
try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
}
StopMacro((beforeClick ? "작업 창이 뒤로 감(누르기 전) - 앞에 온 창 " : "작업 창이 뒤로 감(누른 뒤) - 앞에 온 창 ") info
, { reload: true, boxTitle: "작업 창이 뒤로 감", hwnd: nowHwnd, todo: "앞에 온 창을 옮기거나 닫은 뒤 다시 해 주세요" })
}
class KeyQ {
static list    := []
static held    := Map()
static by      := Map()
static expect  := ""
static endTick := 0
static waitMs  := 3000
static starting := 0
static dupMs    := 150
static dupBlock := false
static errHold  := false
}
KeyQueueCapturing() => (IsMacroRunning || PopupManager.Busy || KeyQ.list.Length > 0 || (KeyQ.starting > 0 && !IsConfirming))
FKeyDown(k) {
if !KeyQueueTake(k)
KeyDispatch(k)
}
KeyDispatch(k) {
KeyQ.starting += 1
try {
if PopupManager.IsOpen
PopupManager.HandleKey(k)
else
KeyGlobalAction(k)
} finally
KeyQ.starting -= 1
}
ShiftFKeyDown(k, key := "") {
if (key == "")
key := KeyTbl.bind["SF" SubStr(k, 2)]
b := KeyBase(key), lab := KeyLabel(key)
if KeyQ.held.Has(b)
return
if KeyQueueDup(b) {
Log("KEY  같은 키 짧게 두 번 - 둘째 " lab " 버림")
KeyQueueHeld(b, "q", key)
return
}
if ((why := ShiftFKeyBlockWhy()) != "") {
Log("KEY  " lab " 버림 - " why)
KeyQueueHeld(b, "q", key)
return
}
KeyQ.dupBlock := false
KeyQueueHeld(b, "q", key)
KeyQ.starting += 1
try {
if SettingsKeyBlocked(lab)
return
if (k == "F1")
ShiftF1Read()
else if (k == "F4")
ShowHistoryMenu(true)
else
ProcessStep3_Salesforce("multi")
} finally
KeyQ.starting -= 1
}
ShiftFKeyBlockWhy() {
global IsMacroRunning, IsConfirming
if (KeyQ.errHold)
return "오류 창"
if (IsConfirming)
return "확인창"
if (PopupManager.IsOpen)
return "팝업 열림"
if (IsMacroRunning)
return "작업 중"
if (KeyQ.list.Length > 0)
return "선입력 키 남음"
if (PopupManager.Busy || KeyQ.starting > 0)
return "작업 시작 중"
return ""
}
KeyQueueStar(hk) {
k := SubStr(hk, 2)
if (k == KeyTbl.bind["STOP"]) {
md := (GetKeyState("Ctrl", "P") ? "^" : "") (GetKeyState("Alt", "P") ? "!" : "") (GetKeyState("Shift", "P") ? "+" : "")
if (md != "" && KeyTbl.actOf.Has(md k)) {
KeyQueueHeld(k, "q", md k)
return
}
StopKeyDown(k)
return
}
if !KeyQueueRole(k)
return
if (GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P") || GetKeyState("Shift", "P") || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")) {
if !(KeyQ.held.Has(k) && KeyQ.held[k] == "q")
Log("KEY  수식키와 함께 누른 " k "는 담지 않음")
KeyQueueHeld(k, "q", "*")
return
}
KeyQueueTake(k)
}
KeyQueueDup(k) {
static lastK := "", lastPress := 0
press := KeyPressTick(), d := press - lastPress
dup := (KeyQ.dupMs > 0 && k == lastK && d >= 0 && d < KeyQ.dupMs)
lastK := k, lastPress := press
return dup
}
KeyPressTick() {
now := A_TickCount
try {
age := (DllCall("GetTickCount", "UInt") - DllCall("GetMessageTime", "UInt")) & 0xFFFFFFFF
if (age < 10000)
return now - age
}
return now
}
KeyQueueErrHoldEnd() {
KeyQ.errHold := false
}
KeyQueueUp(hk) {
k := KeyBase(hk)
if KeyQ.held.Has(k)
KeyQ.held.Delete(k)
}
KeyGlobalAction(k) {
j := KeyJobOf(k)
if (j != "" && SettingsKeyBlocked(KeyLabel(k)))
return true
switch j {
case "J1": ProcessFirstChromeData()
case "J2": ProcessStep3_Salesforce()
case "J3": ProcessStep4_SendMessage()
case "J4": ShowHistoryMenu()
default:   return false
}
return true
}
KeyQueueTake(k) {
global IsConfirming
b := KeyBase(k), lab := KeyLabel(k)
prev := KeyQ.held.Has(b) ? KeyQ.held[b] : ""
if (prev == "q")
return true
if (KeyQ.errHold) {
if (prev == "")
Log("KEY  오류 뒤라 버림 " lab)
KeyQueueHeld(b, "q", k)
return true
}
if (KeyQ.dupBlock) {
if KeyQueueCapturing() {
if (prev == "")
Log("KEY  같은 키 두 번 뒤라 버림 " lab)
KeyQueueHeld(b, "q", k)
return true
}
KeyQ.dupBlock := false
}
if (prev == "" && KeyQueueDup(b)) {
Log("KEY  같은 키 짧게 두 번 - 둘째 " lab " 버림")
KeyQueueHeld(b, "q", k)
if KeyQueueCapturing() {
KeyQueueCancel("같은 키 짧게 두 번", false)
KeyQ.dupBlock := true
Log("KEY  같은 키 두 번 -> 이번 작업 동안 미리 누른 키 안 받음")
Tip("❌ 같은 키 두 번 - 미리 누른 키 취소", 2500, , false)
KeyQTipUpdate()
}
return true
}
kind := KeyHasMod(k) ? "q" : "d"
if (IsConfirming) {
KeyQueueCancel("확인창이 떠 있음")
if (prev == "d")
return true
KeyQueueHeld(b, kind, k)
return false
}
if !KeyQueueCapturing() {
KeyQueueHeld(b, kind, k)
return false
}
if (prev != "")
return true
KeyQ.list.Push(k)
KeyQueueHeld(b, "q", k)
Log("KEY  담음 " lab " (줄: " KeyQueueText() ")")
KeyQTipUpdate()
SetTimer(KeyQueueTick, 50, -1)
return true
}
KeyQueueHeld(k, kind, by := "") {
KeyQ.held[k] := kind, KeyQ.by[k] := (by != "") ? by : k
SetTimer(KeyQueueHeldTick, 30)
}
KeyHeldByOther(k) {
b := KeyBase(k)
return (KeyQ.held.Has(b) && KeyQ.held[b] == "q" && KeyQ.by.Has(b) && KeyQ.by[b] != k)
}
KeyQueueHeldTick() {
for k in KeyQ.held.Clone()
if !GetKeyState(k, "P")
KeyQ.held.Delete(k)
if (!KeyQ.held.Count)
SetTimer(KeyQueueHeldTick, 0)
}
KeyQueueText() {
s := ""
for k in KeyQ.list
s .= ((A_Index > 1) ? " → " : "") KeyLabel(k)
return s
}
KeyQueueCancel(why, showTip := true) {
if (!KeyQ.list.Length)
return false
left := KeyQueueText()
KeyQ.list := []
KeyQ.expect := ""
SetTimer(KeyQueueTick, 0)
Log("KEY  선입력 취소 - " why " (버린 키: " left ")")
KeyQTipUpdate()
if (showTip)
Tip("❌ 미리 누른 키 취소", 2000, , false)
return true
}
KeyQueueOnEnd(name, result) {
global RecommendWatchActive, F2RecMenuPending
nx := KeyQueueExpect(name, result, RecommendWatchActive || F2RecMenuPending)
KeyQ.dupBlock := false
if (SubStr(nx, 1, 3) != "취소:" && SubStr(name, 1, 3) == "F1 " && KeyQ.list.Length && KeyJobOf(KeyQ.list[1]) == "J1")
nx := "취소:F1 뒤 F1"
KeyQ.endTick := A_TickCount
if (SubStr(nx, 1, 3) == "취소:") {
KeyQ.expect := ""
KeyQueueCancel(SubStr(nx, 4), false)
return
}
KeyQ.expect := nx
}
KeyQueueExpect(name, result, recWait) {
if (result == "완료(증상 선택 팝업으로)")
return "popup"
if (SubStr(result, 1, 2) == "넘김") {
if InStr(result, "백그라운드 재확인")
return "취소:새 고객 화면을 아직 못 읽음 (백그라운드 재확인)"
return InStr(result, "이력셋 팝업") ? "popup" : ""
}
if (SubStr(result, 1, 2) == "중단")
return "취소:앞 작업 멈춤"
if (result != "완료")
return (result == "") ? "취소:앞 작업 결과 모름" : "취소:앞 작업이 경고 붙은 완료로 끝남"
if (name == "F2 상담입력 2부")
return recWait ? "recommend" : "취소:F2 끝 - 추천 메뉴를 기다리지 않음 (같은 계약)"
if (name == "상담결과 추천 선택")
return "popup"
return ""
}
KeyQueueFlowPopup(id) => (id == "symptom" || id == "recommend" || id == "history" || id == "sendopt")
KeyQueuePopupName(id) {
static names := Map("symptom", "증상", "recommend", "추천", "history", "이력셋", "sendopt", "발송", "winlock", "창 등록", "tilde", "물결 키 메뉴")
return names.Has(id) ? names[id] : id
}
KeyQueueTick() {
popId := "", k := ""
KeyQ.starting += 1
try {
try {
k := KeyQueueNext(&popId)
} catch Any as e {
k := ""
KeyQ.list := [], KeyQ.expect := ""
SetTimer(KeyQueueTick, 0)
try Log("KEY  선입력 오류로 남은 키 버림: " e.Message)
try KeyQTipUpdate()
}
if (k == "")
return
Thread("Priority", 0)
if (popId != "")
PopupManager.HandleKey(k, true)
else
KeyGlobalAction(k)
} finally
KeyQ.starting -= 1
}
KeyQueueNext(&popId) {
global IsMacroRunning, IsConfirming, RecommendWatchActive, RecommendWaitSec
popId := ""
if (!KeyQ.list.Length) {
SetTimer(KeyQueueTick, 0)
return ""
}
if (IsConfirming)
return (KeyQueueCancel("확인창이 떠 있음"), "")
if (A_IsSuspended)
return (KeyQueueCancel("일시정지"), "")
if (IsMacroRunning || PopupManager.Busy)
return ""
if PopupManager.IsOpen {
if !KeyQueueFlowPopup(PopupManager.ActiveId)
return (KeyQueueCancel("흐름에 없는 창 (" KeyQueuePopupName(PopupManager.ActiveId) ")"), "")
popId := PopupManager.ActiveId
slot := KeyPopSlot(KeyQ.list[1])
if (slot == "" || !PopupManager.KeyMap.Has(slot))
return (KeyQueueCancel(KeyLabel(KeyQ.list[1]) " - " KeyQueuePopupName(popId) " 팝업에 없는 키"), "")
} else {
waited := A_TickCount - KeyQ.endTick
if (KeyQ.expect == "recommend") {
if (RecommendWatchActive || waited < KeyQ.waitMs)
return ""
return (KeyQueueCancel("추천 메뉴가 안 뜸 (추천대기초 " RecommendWaitSec "초)"), "")
}
if (KeyQ.expect == "popup") {
if (waited < KeyQ.waitMs)
return ""
return (KeyQueueCancel("다음 창이 " (KeyQ.waitMs // 1000) "초 안에 안 뜸"), "")
}
if (KeyJobOf(KeyQ.list[1]) == "")
return (KeyQueueCancel("팝업이 없을 때 " KeyLabel(KeyQ.list[1]) "는 넣지 않음"), "")
}
k := KeyQ.list.RemoveAt(1)
KeyQ.expect := ""
Log("KEY  꺼냄 " KeyLabel(k) " -> " ((popId != "") ? KeyQueuePopupName(popId) " 팝업" : KeyShortName(KeyJobOf(k))) (KeyQ.list.Length ? " (남은 키: " KeyQueueText() ")" : ""))
KeyQTipUpdate()
if ((PopupManager.IsOpen ? PopupManager.ActiveId : "") != popId) {
KeyQ.list.InsertAt(1, k)
KeyQueueCancel("넣기 직전 창이 바뀜")
popId := ""
return ""
}
return k
}
class KeyQTip {
static gui    := ""
static txt    := ""
static shown  := ""
static w      := 0
static h      := 0
static bw     := 2
static bh     := 2
static mx     := ""
static my     := ""
static broken := false
static ms     := 50
static dx     := 16
static dy     := 20
static back   := 6
static padX   := 8
static padY   := 3
static pt     := 12
static alpha  := 240
}
KeyQTipWant(n, hudHidden, keys) => (n > 0 && !hudHidden) ? "⏳ 미리 누른 키  " keys : ""
KeyQTipUpdate() {
global HudPaused, HudOff
prevCrit := A_IsCritical
Critical
try {
hidden := false
try hidden := (HudPaused || HudOff)
want := KeyQTip.broken ? "" : KeyQTipWant(KeyQ.list.Length, hidden, KeyQueueText())
if (want == KeyQTip.shown)
return
if (want == "")
KeyQTipHide()
else
KeyQTipShow(want)
} finally {
Critical(prevCrit)
}
}
KeyQTipShow(text) {
try {
KeyQTipDraw(text)
} catch Any as e {
KeyQTipBroken(e)
return
}
KeyQTip.shown := text
SetTimer(KeyQTipFollow, KeyQTip.ms)
}
KeyQTipHide() {
SetTimer(KeyQTipFollow, 0)
KeyQTip.shown := ""
if IsObject(KeyQTip.gui)
try KeyQTip.gui.Hide()
}
KeyQTipBroken(e) {
KeyQTip.broken := true
KeyQTipHide()
try Log("KEY  선입력 표시 오류: " e.Message " (이 실행 동안 표시 안 함)")
}
KeyQTipMake() {
if IsObject(KeyQTip.gui)
return KeyQTip.gui
g := Gui("+AlwaysOnTop -Caption +Border +ToolWindow +Owner +E0x08000020", "HK 선입력")
g.BackColor := UiCol.HudBg
g.SetFont("s" KeyQTip.pt " bold c" UiCol.QTipText, "Malgun Gothic")
KeyQTip.txt := g.Add("Text", "x" KeyQTip.padX " y" KeyQTip.padY " w200 +0x80")
g.Show("Hide w100 h30")
WinGetPos(, , &ow, &oh, g.Hwnd)
WinGetClientPos(, , &cw, &ch, g.Hwnd)
KeyQTip.bw := ow - cw, KeyQTip.bh := oh - ch
WinSetTransparent(KeyQTip.alpha, g.Hwnd)
KeyQTip.gui := g
return g
}
KeyQTipDraw(text) {
g := KeyQTipMake()
sz := KeyQTipSize(text)
KeyQTipCursor()
p := KeyQTipAt()
g.Show("x" p[1] " y" p[2] " w" sz[1] " h" sz[2] " NA")
KeyQTipMoveTo(p)
}
KeyQTipSize(text) {
t := KeyQTip.txt, s := A_ScreenDPI / 96
t.Value := text
w := HudTextW(t, text)
if (w <= 0)
w := StrLen(text) * KeyQTip.pt * 4 // 3
w += 4
h := HudTextH(t, "-", 2000, KeyQTip.pt)
t.Move(KeyQTip.padX, KeyQTip.padY, w, h)
cw := w + 2 * KeyQTip.padX, ch := h + 2 * KeyQTip.padY
KeyQTip.w := Round(cw * s) + KeyQTip.bw, KeyQTip.h := Round(ch * s) + KeyQTip.bh
return [cw, ch]
}
KeyQTipFollow() {
if (KeyQTip.shown == "") {
SetTimer(KeyQTipFollow, 0)
return
}
px := KeyQTip.mx, py := KeyQTip.my
if (!KeyQTipCursor() || (KeyQTip.mx == px && KeyQTip.my == py))
return
try KeyQTipMoveTo(KeyQTipAt())
catch Any as e
KeyQTipBroken(e)
}
KeyQTipCursor() {
pt := Buffer(8, 0)
if !DllCall("GetCursorPos", "Ptr", pt)
return false
KeyQTip.mx := NumGet(pt, 0, "Int"), KeyQTip.my := NumGet(pt, 4, "Int")
return true
}
KeyQTipAt() {
mx := KeyQTip.mx, my := KeyQTip.my
if (mx == "" || my == "")
mx := A_ScreenWidth // 2, my := A_ScreenHeight // 2
a := HudMonitorWorkArea(mx, my), s := A_ScreenDPI / 96
return KeyQTipPos(mx, my, KeyQTip.w, KeyQTip.h, a[1], a[2], a[3], a[4], Round(KeyQTip.dx * s), Round(KeyQTip.dy * s), Round(KeyQTip.back * s))
}
KeyQTipPos(mx, my, w, h, l, t, r, b, dx, dy, back) {
x := mx + dx, y := my + dy
if (x + w > r)
x := mx - back - w
if (y + h > b)
y := my - back - h
return [Max(l, Min(x, r - w)), Max(t, Min(y, b - h))]
}
KeyQTipMoveTo(p) {
DllCall("SetWindowPos", "Ptr", KeyQTip.gui.Hwnd, "Ptr", -1, "Int", p[1], "Int", p[2], "Int", 0, "Int", 0, "UInt", 0x211)
}
class KeyTbl {
static bind   := Map()
static slotOf := Map()
static jobOf  := Map()
static def    := true
static actOf  := Map()
static popOwn := Map()
static reg    := []
static sig    := ""
static badOpt := ""
static note   := ""
static __New() => KeysSet(KeysDefaultBind())
}
KeyActs() {
static acts := [
{ id: "J1",     def: "F1",    opt: "키_F1작업",       name: "F1 작업 (콜대기)",    kind: "job" },
{ id: "J2",     def: "F2",    opt: "키_F2작업",       name: "F2 작업 (상담 입력)", kind: "job" },
{ id: "J3",     def: "F3",    opt: "키_F3작업",       name: "F3 작업 (발송)",      kind: "job" },
{ id: "J4",     def: "F4",    opt: "키_F4작업",       name: "F4 작업 (이력셋)",    kind: "job" },
{ id: "SF1",    def: "+F1",   opt: "키_ShiftF1",      name: "Shift+F1 (콜대기 없이)",kind: "shift" },
{ id: "SF2",    def: "+F2",   opt: "키_ShiftF2",      name: "Shift+F2 (여러 계약)", kind: "shift" },
{ id: "SF4",    def: "+F4",   opt: "키_ShiftF4",      name: "Shift+F4 (재통화)",   kind: "shift" },
{ id: "REG",    def: "!q",    opt: "키_창등록",       name: "창 등록 메뉴",        kind: "reg" },
{ id: "TILDE",  def: "SC029", opt: "키_물결",         name: "물결 메뉴",           kind: "tilde" },
{ id: "HUD",    def: "F7",    opt: "키_HUD",          name: "정보창 숨기기·보이기",kind: "hud" },
{ id: "PAUSE",  def: "F8",    opt: "키_일시정지",     name: "일시정지",            kind: "pause" },
{ id: "RELOAD", def: "F12",   opt: "키_다시불러오기", name: "HK 다시 켜기",        kind: "reload" },
{ id: "STOP",   def: "Esc",   opt: "키_비상중지",     name: "비상 중지·고르기 창 닫기", kind: "stop" } ]
return acts
}
KeyAct(id) {
if RegExMatch(id, "^P(\d+)$", &m)
return { id: id, def: "F" m[1], opt: "키_팝업" m[1], name: "고르기 창 " m[1] "번", kind: "pop" }
for a in KeyActs()
if (a.id == id)
return a
return ""
}
KeyIds() {
static ids := 0
if !IsObject(ids) {
ids := []
for a in KeyActs()
ids.Push(a.id)
Loop 12
ids.Push("P" A_Index)
}
return ids
}
KeysDefaultBind() {
m := Map()
for id in KeyIds()
m[id] := KeyAct(id).def
return m
}
KeysSet(bind) {
KeyTbl.bind := bind, KeyTbl.slotOf := Map(), KeyTbl.jobOf := Map(), KeyTbl.popOwn := Map(), KeyTbl.actOf := Map()
def := true
for id in KeyIds() {
a := KeyAct(id), s := bind[id]
if (a.kind == "pop")
KeyTbl.slotOf[s] := "F" SubStr(id, 2)
else if (a.kind == "job")
KeyTbl.jobOf[s] := id
else if (a.kind == "stop" || a.kind == "reload" || a.kind == "reg")
KeyTbl.popOwn[s] := id
if (a.kind != "pop")
KeyTbl.actOf[s] := id
if (s != a.def)
def := false
}
KeyTbl.def := def
}
KeyBase(name) => RegExReplace(name, "i)^[~$*]*[\^!+#<>]*|\s+up$")
KeyHasMod(spec) => RegExMatch(spec, "^[\^!+]") ? true : false
KeySpecParse(spec) {
RegExMatch(spec, "^([\^!+]*)(.*)$", &m)
return { mod: m[1], key: m[2] }
}
KeyLabel(spec) {
p := KeySpecParse(spec), s := ""
Loop Parse, p.mod
s .= (A_LoopField == "^") ? "Ctrl+" : (A_LoopField == "!") ? "Alt+" : "Shift+"
return s KeyBaseLabel(p.key)
}
KeyBaseLabel(b) {
if (b == "q")
return "Q"
if (b == "SC029")
return "``"
if (SubStr(b, 1, 6) == "Numpad")
return "Num" SubStr(b, 7)
return b
}
KeyModList() {
static mods := [["없음", ""], ["Ctrl", "^"], ["Alt", "!"], ["Shift", "+"], ["Ctrl+Alt", "^!"], ["Ctrl+Shift", "^+"], ["Alt+Shift", "!+"]]
return mods
}
KeyChoices(id) {
static fk := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
static pk := 0
if RegExMatch(id, "^P\d+$") {
if !IsObject(pk) {
pk := fk.Clone()
for b in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Numpad1", "Numpad2", "Numpad3", "Numpad4", "Numpad5", "Numpad6", "Numpad7", "Numpad8", "Numpad9", "Numpad0"]
pk.Push(b)
}
return pk
}
arr := fk.Clone()
switch id {
case "REG":   arr.Push("q")
case "TILDE": arr.Push("SC029")
case "STOP":  arr.InsertAt(1, "Esc")
}
return arr
}
KeySpecOk(id, spec) {
p := KeySpecParse(String(spec))
okMod := false
for m in KeyModList()
if (m[2] == p.mod)
okMod := true
if (!okMod || (RegExMatch(id, "^P\d+$") && p.mod != ""))
return false
for b in KeyChoices(id)
if (b == p.key)
return true
return false
}
KeyBlockedList() {
static bad := [["!F4", "창 닫기"], ["!+F4", "창 닫기"], ["^F4", "탭 닫기"], ["^F5", "새로고침"], ["+F5", "새로고침"], ["+F10", "오른쪽 메뉴"]
, ["^+q", "브라우저 끝내기"], ["q", "글자가 입력됨"], ["+q", "글자가 입력됨"], ["+SC029", "물결 글자가 입력됨"]]
return bad
}
KeyBlockedWhy(spec) {
for b in KeyBlockedList()
if (b[1] == spec)
return KeyLabel(spec) " = " b[2]
p := KeySpecParse(spec)
if (p.key == "Esc" && p.mod != "")
return "Esc는 보조키 없이"
return ""
}
KeyBlockedText() {
s := ""
for b in KeyBlockedList()
s .= ((s != "") ? " · " : "") KeyLabel(b[1])
return s " · 보조키+Esc"
}
KeyShortName(id) {
static names := Map("J1", "F1 작업", "J2", "F2 작업", "J3", "F3 작업", "J4", "F4 작업", "SF1", "Shift+F1", "SF2", "Shift+F2", "SF4", "Shift+F4", "REG", "창 등록 메뉴"
, "TILDE", "물결 메뉴", "HUD", "정보창 숨기기·보이기", "PAUSE", "일시정지", "RELOAD", "HK 다시 켜기", "STOP", "비상 중지")
return names.Has(id) ? names[id] : RegExMatch(id, "^P(\d+)$", &m) ? "고르기 창 " m[1] "번" : id
}
KeyBindCheck(bind) {
errs := []
for id in KeyIds() {
s := bind.Has(id) ? String(bind[id]) : ""
if !KeySpecOk(id, s)
errs.Push({ id: id, msg: KeyShortName(id) " - 고를 수 없는 키" })
else if ((w := KeyBlockedWhy(s)) != "")
errs.Push({ id: id, msg: KeyShortName(id) " - " w })
}
if (errs.Length)
return errs
seen := Map(), popSeen := Map()
for a in KeyActs() {
s := bind[a.id]
if seen.Has(s)
errs.Push({ id: a.id, msg: KeyShortName(a.id) " " KeyLabel(s) " - " KeyShortName(seen[s]) " 키와 같음" })
else
seen[s] := a.id
}
Loop 12 {
id := "P" A_Index, s := bind[id]
if popSeen.Has(s) {
errs.Push({ id: id, msg: KeyShortName(id) " " KeyLabel(s) " - " KeyShortName(popSeen[s]) " 키와 같음" })
continue
}
popSeen[s] := id
if (seen.Has(s) && InStr("|SF1|SF2|SF4|REG|TILDE|STOP|", "|" seen[s] "|"))
errs.Push({ id: id, msg: KeyShortName(id) " " KeyLabel(s) " - " KeyShortName(seen[s]) " 키와 같음" })
}
return errs
}
KeysFromOpt(data) {
bind := Map()
for id in KeyIds()
bind[id] := String(OptionValue(data, KeyAct(id).opt))
errs := KeyBindCheck(bind)
if (errs.Length) {
KeyTbl.badOpt := errs[1].msg
return KeysDefaultBind()
}
return bind
}
KeysIsDefault(bind) {
for id in KeyIds()
if (bind[id] != KeyAct(id).def)
return false
return true
}
KeysNoteTake() {
n := KeyTbl.note, KeyTbl.note := ""
return (n != "") ? " · ⚠️ " n " (설정 창 단축키 탭)" : ""
}
KeyPopSlot(spec) => KeyTbl.slotOf.Has(spec) ? KeyTbl.slotOf[spec] : ""
KeyPopPhys(n) => KeyTbl.bind.Has("P" n) ? KeyTbl.bind["P" n] : "F" n
KeyPopLab(n) => KeyLabel(KeyPopPhys(n))
KeyJobOf(spec) => KeyTbl.jobOf.Has(spec) ? KeyTbl.jobOf[spec] : ""
KeyQueueRole(k) => ((KeyPopSlot(k) != "" || KeyJobOf(k) != "") && k != KeyTbl.bind["RELOAD"] && k != KeyTbl.bind["STOP"])
KeysPlan(bind) {
plan := []
Add(name, cond, h, k, a := "", opt := "T1 S0") => plan.Push({ name: name, cond: cond, h: h, k: k, a: a, opt: opt })
owner := Map()
for a in KeyActs()
if InStr("|job|pause|reload|stop|reg|shift|tilde|", "|" a.kind "|")
owner[bind[a.id]] := true
for k in ["F1", "F2", "F3", "F4", "F8", "F12"] {
if owner.Has(k)
continue
slot := KeyTbl_SlotIn(bind, k)
Add("$" k, "idleq", "drop", k)
Add("$" k, "popup", (slot != "") ? "pop" : "drop", k)
if (slot != "") {
Add("$" k " up", "heldq", "poprel", k)
Add("$" k " up", "pendup", "poprel", k)
}
}
Loop 12 {
k := bind["P" A_Index]
if (RegExMatch(k, "^F\d+$") || owner.Has(k))
continue
Add("$" k, "idleq", "drop", k)
Add("$" k, "popup", "pop", k)
Add("$" k, "cap", "take", k)
Add("$" k " up", "heldq", "poprel", k)
Add("$" k " up", "pendup", "poprel", k)
Add("$" k " up", "cap", "up", k)
}
rm := KeySpecParse(bind["SF4"]).mod
if (rm != "") {
actK := Map()
for a in KeyActs()
actK[bind[a.id]] := a.kind
Loop 12 {
k := bind["P" A_Index], s := rm k
if (actK.Has(s) && !InStr("|job|shift|hud|", "|" actK[s] "|"))
continue
Add("$" s, "recall", "recallpop", k)
Add("$" s " up", "pendup", "poprel", k)
}
k := bind["STOP"], s := rm k
if !actK.Has(s)
Add("$" s, "recall", "stoppop", k)
}
for a in KeyActs() {
k := bind[a.id]
switch a.kind {
case "job":
Add("$" k, "", "job", k, a.id, "T2 S0")
Add("$" k " up", "", "up", k)
case "shift":
Add("$" k, "", "shift", k, a.id, "T2 S0")
Add("$" k " up", "", "up", k)
case "reg":
Add("$" k, "", "reg", k)
case "tilde":
Add("$" k, "nosetwin", "tilde", k)
case "hud":
Add("$" k, "hud", "hud", k)
case "pause":
Add("$" k, "", "pause", k, , "T2 S")
Add("$" k " up", "", "up", k)
case "reload":
Add("$" k, "", "reload", k, , "T1 S")
Add("$" k, "popup", "reloadpop", k)
Add("$" k " up", "popup", "up", k)
Add("$" k " up", "", "reloadup", k)
case "stop":
if (k == "Esc") {
Add("~*Esc", "", "stop", k, , "T1 S")
Add("Esc", "popup", "stoppop", k)
} else {
Add("$" k, "", "stop", k, , "T1 S")
Add("$" k, "popup", "stoppop", k)
}
}
if (InStr("|hud|tilde|", "|" a.kind "|") && KeyHasMod(k) && KeyBase(k) == bind["STOP"])
Add("$" k, "cap", "modq", k)
}
return plan
}
KeyTbl_SlotIn(bind, k) {
Loop 12
if (bind["P" A_Index] == k)
return "F" A_Index
return ""
}
KeysPlanSig(plan) {
s := ""
for e in plan
s .= e.name "|" e.cond "|" e.h "|" e.a "|" e.opt "`n"
return s
}
KeyCondFn(cond) {
switch cond {
case "idleq":    return KeyHeldQIdle
case "popup":    return KeyCondPopup
case "cap":      return KeyCondCap
case "heldq":    return KeyHeldQ
case "pendup":   return KeyCondPendUp
case "hud":      return HudKeyIdle
case "nosetwin": return KeyCondNoSetWin
case "recall":   return KeyCondRecall
}
return ""
}
KeyCondPopup(hk) => PopupManager.IsOpen
KeyCondCap(hk) => KeyQueueCapturing()
KeyCondPendUp(hk) => PopupFKey("", true, false, hk)
KeyCondNoSetWin(hk) => !SettingsWinFront()
KeyCondRecall(hk) => ((PopupManager.IsOpen && PopupManager.Recall) || KeyRecallHeld(hk))
KeyRecallHeld(hk) {
b := KeyBase(hk)
return (KeyQ.held.Has(b) && KeyQ.held[b] == "q" && KeyQ.by.Has(b) && KeyQ.by[b] == RegExReplace(hk, "i)^\$|\s+up$"))
}
RecallPopKey(k, hk) {
if !(PopupManager.IsOpen && PopupManager.Recall)
return
b := KeyBase(k)
PopupFKey(k)
if (KeyQ.held.Has(b) && KeyQ.held[b] == "q")
KeyQ.by[b] := RegExReplace(hk, "i)^\$")
}
KeyCb(e) {
k := e.k
switch e.h {
case "job":       return (hk) => FKeyDown(k)
case "up":        return (hk) => KeyQueueUp(hk)
case "shift":     sk := "F" SubStr(e.a, 3)
return (hk) => ShiftFKeyDown(sk, k)
case "reg":       return (hk) => KeyHeldByOther(k) ? 0 : LockTargetChrome()
case "tilde":     return (hk) => KeyHeldByOther(k) ? 0 : ShowTildeMenu()
case "hud":       return (hk) => HudUserToggle(k)
case "pause":     return (hk) => PauseKeyDown(k)
case "reload":    return (hk) => ReloadKeyDown(k)
case "reloadpop": return (hk) => ReloadPopupKeyDown(k)
case "reloadup":  return (hk) => ReloadKeyUp(k)
case "stop":      return (hk) => StopKeyDown(k)
case "stoppop":   return (hk) => StopPopupKeyDown(k)
case "pop":       return (hk) => PopupFKey(k)
case "poprel":    return (hk) => PopupFKey("", false, true, hk)
case "take":      return (hk) => KeyQueueTake(k)
case "recallpop": return (hk) => RecallPopKey(k, hk)
case "modq":      return (hk) => KeyQueueHeld(KeyBase(k), "q", k)
}
return (hk) => 0
}
KeysApply(bind) {
if (KeyTbl.badOpt != "") {
try Log("KEY  단축키 설정이 맞지 않아 기본값으로 - " KeyTbl.badOpt)
KeyTbl.note := "단축키 설정이 맞지 않아 기본 키로", KeyTbl.badOpt := ""
}
plan := KeysPlan(bind)
sig := KeysPlanSig(plan)
KeysSet(bind)
if (sig == KeyTbl.sig)
return
for r in KeyTbl.reg {
try {
HotIf(KeyCondFn(r.cond))
Hotkey(r.name, "Off")
}
}
HotIf()
KeyTbl.reg := [], bad := ""
for e in plan {
try {
HotIf(KeyCondFn(e.cond))
Hotkey(e.name, KeyCb(e), e.opt " B0 P0 I0 On")
KeyTbl.reg.Push({ name: e.name, cond: e.cond })
} catch Any as err {
bad .= ((bad != "") ? " · " : "") e.name
try Log("KEY  단축키 등록 실패 " e.name " - " err.Message)
}
}
HotIf()
KeyTbl.sig := (bad == "") ? sig : ""
if (bad == "") {
if (!KeyTbl.def) {
try Log("KEY  단축키 적용 (바꾼 키: " KeysChangedText(bind) ")")
}
return
}
if (!KeyTbl.def) {
try Log("KEY  단축키 등록 실패 -> 기본 키로 돌림 (바꾸려던 키: " KeysChangedText(bind) ")")
KeysApply(KeysDefaultBind())
KeyTbl.note := (KeyTbl.sig != "") ? "단축키 등록 실패 - 기본 키로" : "단축키 등록 실패"
return
}
KeyTbl.note := "단축키 등록 실패"
}
KeysChangedText(bind) {
s := ""
for id in KeyIds()
if (bind[id] != KeyAct(id).def)
s .= ((s != "") ? " · " : "") KeyShortName(id) " " KeyLabel(bind[id])
return (s != "") ? s : "없음"
}
KeyText(s, skipHead := false) {
if (KeyTbl.def || s == "")
return s
pos := 1
out := ""
if (skipHead && RegExMatch(s, "^(\S{1,3} \[)([^\]\r\n]*)(\])", &h))
pos := h.Len + 1, out := h[1] JobKeyLabel(h[2]) h[3]
pat := "(?<![A-Za-z0-9+])F(1[0-2]|[1-9])(\s*)~\s*F(1[0-2]|[1-9])(?![A-Za-z0-9])"
. "|(?<![A-Za-z0-9+])(Shift\+F(?:1[0-2]|[1-9])|Alt\+Q|Esc|F(?:1[0-2]|[1-9]))(?![A-Za-z0-9])|물결\(~\) 메뉴|물결 키 메뉴|물결 메뉴|물결\(~\)|물결"
while (p := RegExMatch(s, pat, &m, pos)) {
rep := (m[1] != "") ? KeyTextRange(Integer(m[1]), Integer(m[3]), m[2], m[0]) : KeyTextOne(s, m[0], p)
out .= SubStr(s, pos, p - pos) rep
pos := p + m.Len
if (rep != m[0] && SubStr(m[0], 1, 2) != "물결" && RegExMatch(s, "\G(\]?)(으로|을|를|이|가|은|는|과|와|로)(?![가-힣])", &j, pos)) {
out .= j[1] KeyJosa(rep, j[2])
pos += j.Len
}
}
return out SubStr(s, pos)
}
KeyTextRange(a, b, sp, tok) {
if (b < a || b > 12)
return tok
same := true
Loop (b - a + 1)
if (KeyPopPhys(a + A_Index - 1) != "F" (a + A_Index - 1))
same := false
if (same)
return tok
s := "", i := a
while (i <= b) {
j := i
while (j < b && KeyRunNext(KeyPopPhys(j), KeyPopPhys(j + 1)))
j++
part := (j - i >= 2) ? KeyPopLab(i) sp "~" sp KeyPopLab(j) : (j > i) ? KeyPopLab(i) "·" KeyPopLab(j) : KeyPopLab(i)
s .= ((s != "") ? "·" : "") part
i := j + 1
}
return s
}
KeyRunNext(k1, k2) {
if (RegExMatch(k1, "^(F|Numpad)?(\d+)$", &a) && RegExMatch(k2, "^(F|Numpad)?(\d+)$", &b))
return (a[1] == b[1] && b[2] != "0" && Integer(b[2]) == Integer(a[2]) + 1)
return false
}
KeyJosa(label, p) {
c := SubStr(label, -1)
bat := InStr("013678", c) ? true : false
rieul := InStr("178", c) ? true : false
switch p {
case "을", "를": return bat ? "을" : "를"
case "이", "가": return bat ? "이" : "가"
case "은", "는": return bat ? "은" : "는"
case "과", "와": return bat ? "과" : "와"
case "으로", "로": return (bat && !rieul) ? "으로" : "로"
}
return p
}
KeyTextOne(s, tok, p) {
Lab(id, keep) => (KeyTbl.bind[id] == KeyAct(id).def) ? keep : KeyLabel(KeyTbl.bind[id])
if (SubStr(tok, 1, 2) == "물결")
return (KeyTbl.bind["TILDE"] == "SC029") ? tok : KeyLabel(KeyTbl.bind["TILDE"]) " 메뉴"
if (tok == "Alt+Q")
return Lab("REG", tok)
if (tok == "Esc")
return Lab("STOP", tok)
if RegExMatch(tok, "^Shift\+F([124])$", &m)
return Lab("SF" m[1], tok)
if !RegExMatch(tok, "^F(\d+)$", &m)
return tok
n := Integer(m[1])
before := SubStr(s, 1, p - 1), after := SubStr(s, p + StrLen(tok))
inBr := (InStr(before, "[", , -1) > InStr(before, "]", , -1))
isRange := RegExMatch(after, "^\s*~") || RegExMatch(before, "~\s*$")
if (!inBr && !isRange) {
if (n <= 4)
return Lab("J" n, tok)
if (n == 7)
return Lab("HUD", tok)
if (n == 8)
return Lab("PAUSE", tok)
if (n == 12)
return Lab("RELOAD", tok)
}
return Lab("P" n, tok)
}
RestoreStep3Clipboard() {
global Step3ClipBak, Step3ClipBakAll
if (IsObject(Step3ClipBakAll) && Step3ClipBakAll.Size > 0)
SafeRestoreClipboard(Step3ClipBakAll, Step3ClipBak)
else if (Step3ClipBak != "")
SafeRestoreClipboard("", Step3ClipBak)
Step3ClipBak := ""
Step3ClipBakAll := ""
}
IsValidContractNo(no) {
global ContractNoPattern, DummyContractNo, CurrentPhoneNumber
no := Trim(no)
return (no != "" && no != DummyContractNo && no != CurrentPhoneNumber && RegExMatch(no, ContractNoPattern))
}
class ScreenRef {
static WinW    := 1936
static WinH    := 1048
}
SoftReservePlan(hasChk, hasLabel, state) {
if (!hasChk)
return hasLabel ? "'업무예약' 체크 칸이 없고 글자만 보임" : "'업무예약'을 찾지 못함"
if (state == 1)
return "pass"
if (state == 0)
return "press"
return (state == -1) ? "'업무예약' 체크 여부를 읽지 못함" : "'업무예약' 체크 여부를 알 수 없음 (" state ")"
}
CsmsColOf(cc, hdrs, byCenter) {
k := byCenter ? "cy" : "y"
Loop 2 {
ownPass := (A_Index == 1), ownSkip := false, ownSkipSame := false
colSame := 0, colBest := 0, colTie := false
for colH in hdrs {
if (byCenter ? (colH.cy >= cc.cy) : (colH.y >= cc.y + cc.h))
continue
if (ownPass && cc.own != "" && colH.own != "" && cc.own != colH.own) {
ownSkip := true
if (Abs(colH.x - cc.x) <= 2 && Abs(colH.w - cc.w) <= 2)
ownSkipSame := true
continue
}
if (Abs(colH.x - cc.x) <= 2 && Abs(colH.w - cc.w) <= 2) {
if (!colSame || colH.%k% > colSame.%k%)
colSame := colH, colTie := false
else if (colH.%k% == colSame.%k% && colH.t != colSame.t)
colTie := true
}
if (cc.cx >= colH.x - 1 && cc.cx <= colH.x + colH.w + 1 && (!colBest || colH.%k% > colBest.%k%))
colBest := colH
}
if (colSame || (!ownSkipSame && (colBest || !ownSkip)))
break
}
if (colTie)
return 0
return colSame ? colSame : colBest
}
CsmsContractPick(items) {
res := { list: false, total: -1, cons: [], shownN: 0, badN: 0, hiN: 0, hiText: "", hiIn: 0, hiIdx: 0, hiCol: "", hiColText: "" }
label := 0, labels := [], texts := [], hdrs := [], cells := [], rowEls := [], his := []
for it in items {
if (it.w <= 0 || it.h <= 0)
continue
t := Trim(StrReplace(it.t, Chr(0xA0), " "), " `t`r`n")
cls := it.HasOwnProp("cls") ? it.cls : ""
b := { t: t, cls: cls, x: it.x, y: it.y, w: it.w, h: it.h, cx: it.x + it.w // 2, cy: it.y + it.h // 2, own: it.HasOwnProp("own") ? it.own : "" }
if (it.ct == 50020) {
texts.Push(b)
if RegExMatch(t, "^고객\s*계약\s*목록$")
labels.Push(b)
continue
}
if InStr(cls, "rg-header-group-cell")
continue
if InStr(cls, "rg-header-cell") {
if (t != "")
hdrs.Push(b)
} else if InStr(cls, "rg-data-cell") {
cells.Push(b)
if InStr(cls, "rg-focused-cell")
his.Push(b)
} else if InStr(cls, "rg-data-row")
rowEls.Push(b)
else
texts.Push(b)
}
res.hiN := his.Length
if (his.Length == 1)
res.hiText := his[1].t
HdrBelow(lbx) {
belowH := 0
for hdrH in hdrs
if (hdrH.t == "계약번호" && hdrH.y > lbx.y && hdrH.y - lbx.y <= 120 && Abs(hdrH.x - lbx.x) <= 40 && (!belowH || hdrH.y < belowH.y))
belowH := hdrH
return belowH
}
conHdr := 0
for lb in labels {
if (lbHdr := HdrBelow(lb)) {
if (!conHdr || lb.y > label.y)
label := lb, conHdr := lbHdr
} else if (!conHdr && (!label || lb.y < label.y))
label := lb
}
if (!label)
return res
SortBy(arr, key) {
Loop arr.Length - 1 {
si := A_Index + 1, sCur := arr[si], sj := si - 1
while (sj >= 1 && arr[sj].%key% > sCur.%key%)
arr[sj + 1] := arr[sj], sj--
arr[sj + 1] := sCur
}
return arr
}
line := []
for b in texts
if (ObjPtr(b) != ObjPtr(label) && Abs(b.cy - label.cy) <= 8 && b.x >= label.x + label.w - 2 && b.x < label.x + label.w + 400 && b.h <= 40)
line.Push(b)
SortBy(line, "x")
s := ""
for b in line
s .= b.t
if RegExMatch(s, "\(\s*총\s*(\d{1,4})\s*건\s*\)", &mN)
res.total := Integer(mN[1])
if (!conHdr)
return res
res.list := true
band := Map()
for h in hdrs
if (h.y < conHdr.y + conHdr.h - 2 && h.y + h.h > conHdr.y + 2)
band[h] := true
hdrBot := conHdr.y + conHdr.h
VisCy(cc) => (Max(cc.y, hdrBot) + cc.y + cc.h) // 2
noCells := [], prodCells := [], hiIns := []
for c in cells {
if (c.y + c.h <= hdrBot + 1)
continue
if !(h := CsmsColOf(c, hdrs, false))
continue
if !band.Has(h)
continue
if (ObjPtr(h) == ObjPtr(conHdr)) {
if (c.t != "")
noCells.Push(c)
} else if (h.t == "제품군")
prodCells.Push(c)
if InStr(c.cls, "rg-focused-cell")
hiIns.Push({ c: c, h: h })
}
SortBy(noCells, "y")
seen := Map()
for c in noCells {
rec := { no: c.t, valid: IsValidContractNo(c.t) ? true : false, del: InStr(c.cls, "deleted-row") ? true : false
, top: Max(c.y, hdrBot), bot: c.y + c.h, prod: "", cls: c.cls, rowCls: "" }
best := 0
for p in prodCells {
pcy := VisCy(p)
if (p.t != "" && pcy >= rec.top && pcy < rec.bot && (!best || p.y < best.y))
best := p
}
rec.prod := best ? best.t : ""
for r in rowEls {
rc := Trim(r.cls)
if (r.cy >= rec.top && r.cy < rec.bot && c.cx >= r.x && c.cx <= r.x + r.w && !InStr("|" rec.rowCls "|", "|" rc "|"))
rec.rowCls .= ((rec.rowCls != "") ? "|" : "") rc
}
res.cons.Push(rec)
if (!rec.valid)
res.badN++
else if !seen.Has(rec.no)
seen[rec.no] := true, res.shownN++
}
res.hiIn := hiIns.Length
if (hiIns.Length == 1) {
hh := hiIns[1]
res.hiCol := (ObjPtr(hh.h) == ObjPtr(conHdr)) ? "계약번호" : (hh.h.t == "제품군") ? "제품군" : "기타"
res.hiColText := hh.c.t
vcy := VisCy(hh.c)
for i, rec in res.cons
if (vcy >= rec.top && vcy < rec.bot) {
res.hiIdx := i
break
}
}
return res
}
class FlowScan {
static lastScanOk   := false
static treeMixed    := false
static treeScrolled := false
static recModalSeen := false
static kept := 0
static FactsAllow := Map("SoftphoneReserveAndCallWait", ["why"], "ScanCsmsPhoneSearch", ["comboVal"], "ScanInlineSubFields", ["subCombo"], "ScanResultField", ["rowValue", "ambiguous", "row", "combo"], "ScanCsmsContracts", ["hiCol"])
static Keep(name, res, extra := 0) {
snap := this.Snap(name, res)
if (IsObject(extra) && IsObject(snap) && !(snap is Array))
for k, v in extra.OwnProps()
if (v is Number)
snap.%k% := v
this.kept := { name: name, res: snap, tick: A_TickCount, hwnd: UIAHelper.decHwnd }
return res
}
static KeptToRun(name, tag) {
global MacroStartTick
if (IsObject(this.kept) && this.kept.name == name && this.kept.tick < MacroStartTick)
this.kept.tick := MacroStartTick
try {
if (UIAHelper.decTag == tag && UIAHelper.decTick && UIAHelper.decTick < MacroStartTick)
UIAHelper.decTick := MacroStartTick
}
}
static Snap(name, res) {
if !IsObject(res)
return (res is Number) ? res : { _len: StrLen(res) }
if (res is Array) {
a := [], a.Length := res.Length
return a
}
allow := this.FactsAllow.Has(name) ? this.FactsAllow[name] : []
out := {}
for key, v in res.OwnProps() {
if (key = "ref" || key = "el" || key = "sc")
continue
ok := false
for x in allow
if (x = key)
ok := true
if (v is Number)
out.%key% := v
else if (v is String)
out.%key% := ok ? v : { _len: StrLen(v) }
else if (v is Array) {
a := [], a.Length := v.Length
out.%key% := a
} else if (v is ComValue || v is UIAEl || v is UIAScan || v is Func)
continue
else if (v.HasOwnProp("x") && v.HasOwnProp("y") && v.HasOwnProp("w") && v.HasOwnProp("h")) {
r := { x: v.x, y: v.y, w: v.w, h: v.h, _rect: true }
for pk in ["off", "enabled", "selected", "expanded", "hasText"]
if (v.HasOwnProp(pk) && (v.%pk% is Number))
r.%pk% := v.%pk%
if v.HasOwnProp("value")
r.value := ok ? (v.value "") : { _len: StrLen(v.value "") }
out.%key% := r
} else
out.%key% := { _bundle: true }
}
return out
}
static Facts(k) {
if !IsObject(k)
return []
wx := 0, wy := 0
if (k.hwnd)
try {
WinGetPos(&fpx, &fpy, , , "ahk_id " k.hwnd)
wx := fpx, wy := fpy
}
parts := [], res := k.res
if (res is Array)
parts.Push("결과 " res.Length "개")
else if !IsObject(res)
parts.Push("결과 " res)
else if res.HasOwnProp("_len")
parts.Push("결과 (" res._len "자)")
else {
for key, v in res.OwnProps() {
if (v is Number)
parts.Push(key " " v)
else if (v is String)
parts.Push(key " '" this.FactClip(v) "'")
else if (v is Array)
parts.Push(key " " v.Length "개")
else if v.HasOwnProp("_len")
parts.Push(key " (" v._len "자)")
else if v.HasOwnProp("_rect")
parts.Push(this.FactRect(key, v, wx, wy))
else
parts.Push(key " (묶음)")
}
}
lines := [], cur := ""
for p in parts {
if (cur != "" && StrLen(cur) + StrLen(p) + 3 > 300)
lines.Push(cur), cur := ""
cur .= ((cur != "") ? " · " : "") p
}
if (cur != "")
lines.Push(cur)
while (lines.Length > 4) {
last := lines.Pop()
lines[lines.Length] .= " · " last
}
return lines
}
static FactClip(v) => (StrLen(v) > 20) ? SubStr(v, 1, 20) "…" : v
static FactRect(key, v, wx, wy) {
s := key " 있음(" (v.HasOwnProp("off") ? (v.off ? "화면 밖 " : "화면 안 ") : "") (v.x - wx) "," (v.y - wy) " " v.w "x" v.h
for pr in [["enabled", "사용"], ["selected", "선택"], ["expanded", "펼침"], ["hasText", "글 있음"]] {
pk := pr[1]
if (!v.HasOwnProp(pk))
continue
pv := v.%pk%
if !(pk == "expanded" && pv == -1)
s .= ", " pr[2] " " pv
}
if v.HasOwnProp("value")
s .= IsObject(v.value) ? ", 값 (" v.value._len "자)" : ", 값 '" this.FactClip(v.value) "'"
return s ")"
}
static StopFacts() {
global MacroName, MacroStartTick
k := this.kept
if !IsObject(k)
return ["해석: (이 실행에서 흐름 화면 읽기 결과 없음)"]
lines := this.Facts(k)
head := "해석: " k.name " (" FmtMs(A_TickCount - k.tick) " 전)" ((MacroName != "" && k.tick < MacroStartTick) ? " (이번 작업 전 읽기)" : "")
if (!lines.Length)
return [head]
lines[1] := head " | " lines[1]
Loop lines.Length - 1
lines[A_Index + 1] := "  " lines[A_Index + 1]
return lines
}
static MarkRecModal() {
this.recModalSeen := true
this.Keep("IsRecommendModalOpen", { open: 1 }, { recModalSeen: 1 })
}
static KeepTree(items) {
this.Keep("ScanDrawerTreeColumn", { rows: items, scanOk: this.lastScanOk, treeMixed: this.treeMixed, treeScrolled: this.treeScrolled, recModalSeen: this.recModalSeen })
return items
}
static softCell := 0
static softCellWin := 0
static softFindWhy := ""
static softLostN := 0
static IsSoftphoneInCall(softHwnd, &status := "", &cell := "") {
status := "", cell := ""
if (this.SoftStatusRead(softHwnd, &cell) < 0)
return -1
return this.SoftStatusJudge(cell, &status)
}
static SoftStatusJudge(cell, &status) {
status := (cell == "대기" || cell == "후처리") ? cell : ""
return (cell == "통화중" || cell == "발신중") ? 1 : 0
}
static SoftCellTrim(name) => Trim(StrReplace(name, Chr(0xA0), " "), " `t`r`n")
static SoftCellWord(t) => (t == "대기" || t == "통화중" || t == "후처리" || t == "발신중")
static SoftCellKnown(softHwnd) => (IsObject(this.softCell) && this.softCellWin == softHwnd)
static SoftStatusRead(softHwnd, &cell) {
cell := ""
if this.SoftCellKnown(softHwnd) {
t := ""
if (this.SoftCellName(this.softCell, &t) && (t := this.SoftCellTrim(t)) != "") {
cell := t
return 1
}
this.softCell := 0, this.softCellWin := 0, this.softLostN += 1
if (this.softLostN <= 20) {
this.softFindWhy := ""
Log("SOFT 소프트폰 상태 칸을 못 읽음 -> 다시 찾음")
}
} else if IsObject(this.softCell)
this.softCell := 0, this.softCellWin := 0, this.softFindWhy := ""
return this.SoftCellFind(softHwnd, &cell)
}
static SoftCellName(el, &txt) {
txt := "", b := 0
try ComCall(23, el, "Ptr*", &b)
catch
return false
txt := UIAHelper.TakeBStr(b)
return true
}
static SoftCellFind(softHwnd, &cell) {
cell := ""
nc := UIAHelper.CondNameHas("업무예약", "대기", "통화중", "후처리", "발신중")
sc := UIAHelper.Scan(softHwnd, nc ? nc : UIAHelper.CondNameNotEmpty(), "상태칸", "base", nc ? UIAHelper.CondNameNotEmpty() : 0)
if !sc.ok
return (sc.n == 0) ? this.SoftFindNote("상태 글자 없음", 0) : -1
mark := false, cands := [], words := []
for el in sc {
name := el.Name
if (!mark && (InStr(name, "업무예약") || InStr(name, "콜대기")))
mark := true
if (StrLen(name) <= 10) {
t := this.SoftCellTrim(name)
if (this.SoftCellWord(t) && el.CT == 50020 && !el.Off)
cands.Push(el), words.Push(t)
}
}
if (!cands.Length)
return this.SoftFindNote(mark ? "상태 글자 없음" : "소프트폰 표지 없음 - 다른 탭이 앞일 수 있음", 0)
if (cands.Length > 1)
return this.SoftFindNote("상태 글자 " cands.Length "개 - 판정 안 함", -1)
if (!mark && !(words[1] == "통화중" || words[1] == "발신중"))
return this.SoftFindNote("소프트폰 표지 없음 - 다른 탭이 앞일 수 있음", 0)
this.softCell := cands[1], this.softCellWin := softHwnd
cell := words[1]
this.SoftFindNote("찾음 ('" cell "')", 1)
return 1
}
static SoftFindNote(why, r) {
k := (r == 1) ? "찾음" : why
if (k != this.softFindWhy) {
this.softFindWhy := k
Log("SOFT 소프트폰 상태 칸 " why)
}
return r
}
static SoftphoneReserveAndCallWait(softHwnd) {
global IsMacroRunning
res := { r: 0, why: "", reservePressed: false, dial: false }
sc := UIAHelper.Scan(softHwnd, UIAHelper.CondNameNotEmpty(), "소프트폰")
if !sc.ok {
res.why := (sc.n == 0) ? "소프트폰 화면에서 글자를 하나도 찾지 못함" : "소프트폰 화면을 읽지 못함"
Log("F1   소프트폰 상태 '못 읽음' -> 멈춤")
return this.Keep("SoftphoneReserveAndCallWait", res)
}
chk := 0, btn := 0, txtFound := false, seen := ""
for el in sc {
name := el.Name
if (seen == "" && StrLen(name) <= 10 && el.CT == 50020 && !el.Off && this.SoftCellWord(w := this.SoftCellTrim(name)))
seen := w
if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
res.r := 2
Log("F1   소프트폰 상태 '" ((seen != "") ? seen : "통화중") "' -> 업무예약·콜대기 안 누름 (고객정보 추출로)")
return this.Keep("SoftphoneReserveAndCallWait", res)
}
if (StrLen(name) <= 10 && el.CT == 50020 && this.SoftCellTrim(name) == "발신중" && !el.Off) {
res.r := 2, res.dial := true
Log("F1   소프트폰 상태 '발신중' -> 업무예약·콜대기 안 누름 (고객정보 추출로)")
return this.Keep("SoftphoneReserveAndCallWait", res)
}
if InStr(name, "업무예약") {
ct := el.CT
if (ct == 50002 && !chk)
chk := el
else if (ct == 50020)
txtFound := true
} else if (!btn && InStr(name, "콜대기") && el.CT == 50000)
btn := el
}
if (!chk && !txtFound && !btn) {
res.why := this.SoftFrontNotSoft(softHwnd) ? "소프트폰 창 앞 화면이 소프트폰이 아님 (창 제목에 Softphone 없음)"
: "소프트폰에서 '업무예약'·'콜대기'를 찾지 못함"
return this.Keep("SoftphoneReserveAndCallWait", res)
}
Log("F1   소프트폰 상태 '" ((seen != "") ? seen : "그 밖") "' -> 업무예약·콜대기")
plan := SoftReservePlan(chk ? true : false, txtFound, chk ? UIAHelper.GetToggleState(chk, true) : -1)
if (plan == "press" && this.SoftCallingNow(softHwnd, "업무예약", res))
return this.Keep("SoftphoneReserveAndCallWait", res)
if (plan == "press") {
how := UIAHelper.ClickElement(chk, 0, 0)
res.reservePressed := (how != "")
Log("SOFT 업무예약 체크 누름 (" (how != "" ? how : "누를 동작 없음") ")")
if (how == "")
plan := "'업무예약' 체크 칸을 누를 수 없음"
else if WaitUntil(() => UIAHelper.GetToggleState(chk, true) == 1, WaitMs(1500), 100)
plan := "pass"
else
plan := IsMacroRunning ? "'업무예약'을 눌렀지만 체크됐는지 확인 안 됨 (1.5초)" : "중지됨"
}
if (plan != "pass") {
res.why := plan
return this.Keep("SoftphoneReserveAndCallWait", res)
}
if (btn && this.SoftCallingNow(softHwnd, "콜대기", res))
return this.Keep("SoftphoneReserveAndCallWait", res)
if (btn) {
res.r := (UIAHelper.ClickElement(btn, 0, 0) != "") ? 1 : -1
} else
res.r := -1
return this.Keep("SoftphoneReserveAndCallWait", res)
}
static SoftFrontNotSoft(softHwnd) {
t := ""
try t := WinGetTitle("ahk_id " softHwnd)
return (t != "" && !InStr(t, "Softphone", true))
}
static SoftCallingNow(softHwnd, what, res) {
cell := ""
if (this.SoftStatusRead(softHwnd, &cell) != 1 || !(cell == "발신중" || cell == "통화중"))
return false
res.r := 2, res.dial := (cell == "발신중")
Log("F1   소프트폰 상태가 " what " 누르기 직전 '" cell "' -> 누르지 않음 (고객정보 추출로" (res.reservePressed ? " - 업무예약은 누름)" : ")"))
return true
}
static IsArsVerifiedText(txt) {
if !(InStr(txt, "ARS") && InStr(txt, "확인된"))
return false
norm := RegExReplace(txt, "[\s\p{P}\p{S}]")
return RegExMatch(norm, "i)^(?:.{1,20}고객님안녕하세요)?ARS를통해이름및전화번호가확인된고객(?:입니다)?$") ? true : false
}
static ExtractCustomerInfo(chromeHwnd, wantName := 1) {
res := { ok: false, phone: "", name: "", nameSrc: "", nameWhy: "", titleN: 0, valN: 0, ars: "", arsSeen: false, verified: false, arsNameY: false }
nc := UIAHelper.CondNameHas("인입번호", "ARS", "고객명")
sc := UIAHelper.Scan(chromeHwnd, nc ? nc : UIAHelper.CondNameNotEmpty(), "F1정보", "base", nc ? UIAHelper.CondNameNotEmpty() : 0)
if (sc.n < 0)
return res
res.ok := true
titles := []
for el in sc {
txt := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")
if (txt == "")
continue
if (res.phone == "" && InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP)) {
if !el.Off
res.phone := RegExReplace(mP[1], "\D", "")
}
if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*([^\s\r\n:：]+)", &mA)) {
if !el.Off
res.ars := Trim(mA[1])
} else if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*$")) {
if !el.Off
res.arsSeen := true
}
if (!res.verified && this.IsArsVerifiedText(txt) && !el.Off)
res.verified := true
if (!res.arsNameY && InStr(txt, "일치") && RegExMatch(txt, "ARS\s*이름\s*일치\s*여부[^:：]*[:：]\s*(\S*)", &mM)
&& StrUpper(mM[1]) == "Y" && !el.Off)
res.arsNameY := true
if (txt == "고객명" && el.CT == 50020 && !el.Off)
titles.Push(el)
}
if (wantName == 0 || (wantName == 2 && res.phone == "")) {
res.nameWhy := "'고객명' 읽지 않음"
return res
}
res.titleN := titles.Length
cards := [], why := "'고객명' 칸 제목 없음"
for tl in titles {
w := ""
if (p := this.CardParentOf(tl, &w))
cards.Push({ t: tl, p: p })
else
why := w
}
if (cards.Length == 1) {
vn := 0
res.name := this.CardNameIn(cards[1].p, cards[1].t, &why, &vn), res.valN := vn
} else if (cards.Length > 1)
why := "'고객명' 칸 제목이 여럿"
res.nameSrc := (res.name != "") ? "연락처 카드" : "", res.nameWhy := (res.name != "") ? "" : why
return res
}
static CardParentOf(titleEl, &why) {
why := ""
p1 := 0, cls := ""
try p1 := UIAHelper.Parent(titleEl)
if IsObject(p1)
try cls := p1.Cls
if (IsObject(p1) && InStr(cls, "slds-form-element__label")) {
pL := 0, cls := ""
try pL := UIAHelper.Parent(p1)
p1 := pL
if IsObject(p1)
try cls := p1.Cls
}
if (!IsObject(p1) || !InStr(cls, "slds-form-element")) {
why := IsObject(p1) ? "'고객명' 칸이 연락처 카드가 아님" : "'고객명' 칸을 읽지 못함"
return 0
}
cur := p1
Loop 2 {
nx := 0, c2 := ""
try nx := UIAHelper.Parent(cur)
if !IsObject(nx)
break
try c2 := nx.Cls
if InStr(c2, "cSC_ContactCard")
return p1
cur := nx
}
why := "'고객명' 칸이 연락처 카드가 아님"
return 0
}
static CardNameIn(p1, titleEl, &why, &valN) {
why := "", valN := 0
if !(kids := this.CardTexts(p1)) {
why := "'고객명' 칸을 읽지 못함"
return ""
}
tr := titleEl.Rect, vals := []
for e in kids {
t := Trim(StrReplace(e.Name, Chr(0xA0), " "), " `t`r`n")
if (t == "" || t == "고객명" || e.Off)
continue
r := e.Rect
vals.Push({ x: r.x, y: r.y, name: t })
}
valN := vals.Length
pk := ContactCardNamePick({ x: tr.x, y: tr.y, h: tr.h }, vals)
why := pk.why
return pk.name
}
static CardTexts(p1) {
arr := UIAHelper.FindAllElements(p1, UIAHelper.CondCT(50020))
return arr ? UIAScan(0, arr, UIAHelper.ArrLen(arr)) : 0
}
static ScanIncomingPhone(chromeHwnd) {
if !(c := UIAHelper.CondNameHas("인입번호"))
return 0
res := { ok: false, phone: "" }
sc := UIAHelper.Scan(chromeHwnd, c, "재확인번호", "base", UIAHelper.CondNameNotEmpty())
if (sc.n >= 0) {
res.ok := true
for el in sc {
txt := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")
if (InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP) && !el.Off) {
res.phone := RegExReplace(mP[1], "\D", "")
break
}
}
}
return res
}
static ScanContactCardPhone(hwnd) {
titles := [], links := [], offEls := []
full := UIAHelper.CondCT(50005, 50020, 50026, 50025)
nc := UIAHelper.CondAnd(full, UIAHelper.CondNameHas("전화번호1", "전화하려면 클릭"))
sc := UIAHelper.Scan(hwnd, nc ? nc : full, "연락처카드", "base", nc ? full : 0)
if !sc.ok {
this.Keep("ScanContactCardPhone", { ok: false, why: "화면을 읽지 못함", titleN: 0, linkN: 0, pairN: 0, offN: 0 })
return { ok: false, phone: "", why: "화면을 읽지 못함", titleN: 0, linkN: 0, pairN: 0, offN: 0, offEls: [] }
}
for el in sc {
ct := el.CT, nm := Trim(el.Name)
isLink := (ct == 50005 && InStr(nm, "전화하려면 클릭") == 1)
if (!isLink && (ct == 50005 || nm != "전화번호1"))
continue
if (el.Off) {
if (!isLink) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0)
offEls.Push(el)
}
continue
}
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0)
continue
b := { x: rc.x, y: rc.y, w: rc.w, h: rc.h, cx: rc.cx, cy: rc.cy }
if (isLink) {
b.num := RegExReplace(nm, "\D")
if (b.num != "")
links.Push(b)
} else
titles.Push(b)
}
r := ContactCardPick(titles, links)
r.ok := true, r.offN := offEls.Length, r.offEls := offEls
this.Keep("ScanContactCardPhone", { ok: true, found: (r.phone != ""), why: r.why, titleN: r.titleN, linkN: r.linkN, pairN: r.pairN, offN: r.offN })
return r
}
static ContactCardScrollTop(card) {
n := 0
if (IsObject(card) && card.HasOwnProp("offEls"))
for el in card.offEls
n += UIAHelper.ScrollAncestorsTop(el)
return n
}
static ScanCsmsSubscribe(chromeHwnd) {
res := { ok: false, tab: 0, tabSel: -1, mainTab: 0, date: 0, phoneIn: 0, btn: 0, btnN: 0 }
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50019, 50004, 50000, 50020), "CSMS청약")
if !sc.ok
return this.Keep("ScanCsmsSubscribe", res)
res.ok := true
texts := [], edits := [], btns := []
for el in sc {
ct := el.CT
nm := Trim(el.Name)
if (ct == 50020 && (nm == "" || StrLen(nm) > 20))
continue
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0 || el.Off)
continue
if (ct == 50019) {
if (nm == "구독 청약 내역조회" && (!res.tab || rc.cy > res.tab.cy))
res.tab := rc
else if (nm == "고객 통합 관리" && (!res.mainTab || rc.cy > res.mainTab.cy))
res.mainTab := rc
} else if (ct == 50020)
texts.Push({ t: nm, x: rc.x, y: rc.y, w: rc.w, h: rc.h, cx: rc.cx, cy: rc.cy })
else if (ct == 50004)
edits.Push({ t: nm, rc: rc })
else if (ct == 50000 && nm == "조회")
btns.Push(rc)
}
if (res.tab)
res.tabSel := UIAHelper.GetSelectedState(res.tab.ref)
res.btnN := btns.Length
res.btn := (btns.Length == 1) ? btns[1] : 0
SameRowRight(lab, wantName) {
best := 0
for ed in edits
if ((wantName == "" || ed.t == wantName) && Abs(ed.rc.cy - lab.cy) <= 15 && ed.rc.x >= lab.x + lab.w - 2 && (!best || ed.rc.x < best.x))
best := ed.rc
return best
}
for tx in texts {
if (tx.t == "등록일자" && !res.date)
res.date := SameRowRight(tx, "YYYY.MM.DD")
else if (tx.t == "휴대폰번호(계약자)" && !res.phoneIn)
res.phoneIn := SameRowRight(tx, "")
}
return this.Keep("ScanCsmsSubscribe", res)
}
static CondCsmsResult(&full := 0) {
full := 0
h := UIAHelper.CondNameHas("휴대폰번호", "전화번호", "주소")
c := h ? UIAHelper.CondOr(UIAHelper.CondCT(50029), UIAHelper.CondAnd(UIAHelper.CondCT(50026), h)) : 0
if (c)
full := UIAHelper.CondCT(50029, 50026)
return c ? c : UIAHelper.CondCT(50029, 50026)
}
static CondCsmsSearch(&full := 0) {
full := 0
a := UIAHelper.CondNameHas("입력하세요."), b := UIAHelper.CondNameHas("조회"), t := UIAHelper.CondNameHas("고객 통합 관리")
c := (a && b && t) ? UIAHelper.CondOr(UIAHelper.CondAnd(UIAHelper.CondCT(50004), a), UIAHelper.CondAnd(UIAHelper.CondCT(50000), b)
, UIAHelper.CondAnd(UIAHelper.CondCT(50019), t), UIAHelper.CondCT(50003)) : 0
if (c)
full := UIAHelper.CondCT(50004, 50000, 50019, 50003)
return c ? c : UIAHelper.CondCT(50004, 50000, 50019, 50003)
}
static ScanCsmsPhoneSearch(chromeHwnd) {
res := { tab: 0, tabSel: -1, input: 0, button: 0, combo: 0, comboVal: "", pairN: 0, contactN: 0, unreadN: 0, btnOff: false, rowDy: "", rowFar: "" }
sc := UIAHelper.Scan(chromeHwnd, this.CondCsmsSearch(&fc), "CSMS", "base", fc)
if !sc.ok
return this.Keep("ScanCsmsPhoneSearch", res)
inputs := [], buttons := [], combos := [], offs := []
for el in sc {
ct := el.CT
name := Trim(el.Name)
if ((ct == 50004 && name == "입력하세요.") || (ct == 50000 && name == "조회") || (ct == 50019 && name == "고객 통합 관리")) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && !el.Off) {
if (ct == 50004)
inputs.Push(rc)
else if (ct == 50000)
buttons.Push(rc)
else if (!res.tab || rc.cy > res.tab.cy)
res.tab := rc
} else if (ct == 50000 && rc.w > 0 && rc.h > 0)
offs.Push(rc)
} else if (ct == 50003 && InStr(el.Cls, "MuiAutocomplete-input")) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && !el.Off)
combos.Push(rc)
}
}
useOff := (!buttons.Length && offs.Length)
if (useOff)
buttons := offs
if (res.tab)
res.tabSel := UIAHelper.GetSelectedState(res.tab.ref)
ComboOf(inp) {
near := 0
for cc in combos
if (Abs(cc.cy - inp.cy) <= 12 && cc.x + cc.w <= inp.x + 2 && (!near || cc.x + cc.w > near.x + near.w))
near := cc
return near
}
vals := Map()
ValOf(idx, box) {
if !vals.Has(idx)
vals[idx] := Trim(UIAHelper.GetValue(box.ref))
return vals[idx]
}
pick := 0
for i, e in inputs {
btnN := 0, btn := 0
for b in buttons
if (Abs(e.cy - b.cy) <= 12 && e.x + e.w <= b.x + 2)
btnN++, btn := b
if (btnN != 1)
continue
if !(cb := ComboOf(e))
continue
res.pairN++
v := ValOf(i, cb)
if (v == "")
res.unreadN++
if !InStr(v, "연락처")
continue
res.contactN++
if (pick)
continue
pick := { input: e, button: btn, combo: cb, val: v }
}
static RowMax := 100
if (!pick && res.contactN == 0 && buttons.Length == 1) {
b := buttons[1], n := 0, alt := 0
for i, e in inputs {
if !(cb := ComboOf(e))
continue
v := ValOf(i, cb)
if !InStr(v, "연락처")
continue
n++, alt := { input: e, button: b, combo: cb, val: v }
}
if (n == 1) {
dy := Round(b.cy - alt.input.cy)
if (Abs(dy) <= RowMax)
pick := alt, res.contactN := 1, res.rowDy := dy
else
res.rowFar := dy
}
}
if (!pick || res.contactN != 1)
return this.Keep("ScanCsmsPhoneSearch", res)
res.input := pick.input, res.button := pick.button, res.combo := pick.combo, res.comboVal := pick.val
res.btnOff := useOff
return this.Keep("ScanCsmsPhoneSearch", res)
}
static ExtraLabels := ["구독고객번호", "사업자번호", "추가번호조회"]
static ScanCsmsExtraFields(chromeHwnd) {
out := []
for lb in this.ExtraLabels
out.Push({ label: lb, found: false, dup: false, input: 0 })
a := UIAHelper.CondNameHas(this.ExtraLabels*), b := UIAHelper.CondNameHas("입력하세요.")
full := UIAHelper.CondCT(50020, 50004)
c := (a && b) ? UIAHelper.CondOr(UIAHelper.CondAnd(UIAHelper.CondCT(50020), a), UIAHelper.CondAnd(UIAHelper.CondCT(50004), b)) : 0
sc := UIAHelper.Scan(chromeHwnd, c ? c : full, "CSMS", "base", c ? full : 0)
if !sc.ok
return out
labels := [], inputs := []
for el in sc {
ct := el.CT, idx := 0
name := Trim(el.Name)
if (ct == 50004) {
if (name != "입력하세요.")
continue
} else if (ct == 50020) {
for i, lb in this.ExtraLabels
if (name == lb)
idx := i
if !idx
continue
} else
continue
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0 || el.Off)
continue
if (ct == 50004)
inputs.Push(rc)
else
labels.Push({ idx: idx, rc: rc })
}
for i, o in out {
mine := 0, n := 0
for l in labels
if (l.idx == i)
n++, mine := l.rc
if (n == 0)
continue
o.found := true
if (n > 1) {
o.dup := true
continue
}
near := 0
for e in inputs
if (Abs(e.cy - mine.cy) <= 12 && e.x >= mine.x + mine.w - 2 && (!near || e.x < near.x))
near := e
if (near)
for l in labels
if (l.idx != i && Abs(l.rc.cy - mine.cy) <= 12 && l.rc.x > mine.x && l.rc.x < near.x) {
near := 0
break
}
o.input := near
}
return out
}
static ScanCsmsListOption(chromeHwnd, want, combo) {
res := { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50007), "CSMS목록")
if !sc.ok
return this.Keep("ScanCsmsListOption", res)
found := 0, foundHi := false
for el in sc {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && !el.Off
&& rc.x < combo.x + combo.w + 60 && rc.x + rc.w > combo.x - 60
&& Abs(rc.cy - combo.cy) <= 400
&& InStr(cls := el.Cls, "MuiAutocomplete-option")) {
res.any++
hi := InStr(cls, "Mui-focused") ? true : false
if (hi)
res.hiY := rc.cy
if (Trim(StrReplace(el.Name, Chr(0xA0), " ")) == want)
res.n++, found := rc, foundHi := hi
}
}
if (res.n == 1)
res.opt := found, res.hi := foundHi
return this.Keep("ScanCsmsListOption", res)
}
static ScanCsmsResult(chromeHwnd, phone, mode := "", &sig := 0, anyRow := false, &pickCell := 0) {
pickCell := 0
sig := 0
res := { ok: false, found: false, none: false, contractReady: false, groupHit: false, contractHit: false
, hdrN: 0, custHdr: false, userGrp: false, nameCellN: 0, custRowN: 0, contractCellN: 0, addrCellN: 0, noResN: 0, noResCust: 0
, custPhoneGrpN: 0, custPhoneNumN: 0, addrDelSkip: 0, addrAllDel: false
, gridOvHdr: 0, gridFix: 0, gridScr: 0, gridUnk: 0
, rowOnly: false
, multiNoPick: false
, pickNeed: false, pickIdx: 0, pickFocused: false, pickFKnown: false
, endCellN: 0, endHdrN: 0
, startCellN: 0, startHdrN: 0
, conHi: false, conHiN: 0, conHiDel: false
, name: "", birth: "", addr: "", custPhone: "", endDate: "", startDate: "", contractNo: "" }
sc := UIAHelper.Scan(chromeHwnd, this.CondCsmsResult(&fc), "CSMS결과", "noOff", fc)
if (sc.n < 0)
return this.Keep("ScanCsmsResult", res)
res.ok := true
hdrs := [], grps := [], cells := [], noRes := [], rowEls := []
custPhones := Map()
sGrp := ""
for scIdx, el in sc {
name := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")
if (el.CT == 50026) {
if (!res.groupHit && mode != "실사용자" && phone != ""
&& RegExMatch(name, "^(?:휴대폰번호|전화번호)\s*[:：]?\s*(.+)$", &mG) && RegExReplace(mG[1], "\D") == phone)
res.groupHit := true
if RegExMatch(name, "^(?:휴대폰번호|전화번호|주소)")
sGrp .= RegExReplace(name, "\s+", " ") "`n"
if RegExMatch(RegExReplace(name, "\s+", " "), "^휴대폰번호 ?[:：]? ?(.*)$", &mP) {
res.custPhoneGrpN++
pv := Trim(mP[1])
if RegExMatch(pv, "\d") && !custPhones.Has(pd := RegExReplace(pv, "\D"))
custPhones[pd] := pv
}
continue
}
r := el.Rect
if (r.w <= 0 || r.h <= 0)
continue
box := { x: r.x, y: r.y, w: r.w, h: r.h, cx: r.cx, cy: r.cy, t: name, cls: "", idx: scIdx, own: "", rc: r }
if (name == "조회결과가 없습니다") {
noRes.Push(box)
continue
}
cls := el.Cls
box.cls := cls
if InStr(cls, "rg-header-group-cell") {
if (name != "")
grps.Push(box)
} else if InStr(cls, "rg-header-cell") {
if (name != "")
hdrs.Push(box)
} else if InStr(cls, "rg-data-cell")
cells.Push(box)
else if InStr(cls, "rg-data-row")
rowEls.Push(box)
}
gOwn := this.GridOwnerMark(sc, hdrs, cells, rowEls)
res.gridOvHdr := gOwn.ovHdr, res.gridFix := gOwn.fix, res.gridScr := gOwn.scr, res.gridUnk := gOwn.unk
res.hdrN := hdrs.Length, res.noResN := noRes.Length
custHdr := 0, conTop := 0, userGrp := 0
for h in hdrs
if (h.t == "구독고객명" && (!custHdr || h.cy < custHdr.cy))
custHdr := h
res.custHdr := custHdr ? true : false
if (custHdr) {
for h in hdrs
if (h.cy > custHdr.cy + 40 && (!conTop || h.y < conTop))
conTop := h.y
for g in grps
if (g.t == "실사용자" && g.cy > custHdr.cy + 40 && (!userGrp || g.cy < userGrp.cy))
userGrp := g
}
res.userGrp := userGrp ? true : false
IsCust(hd) => (custHdr && Abs(hd.cy - custHdr.cy) <= 40)
IsCon(hd) => (custHdr && hd.cy > custHdr.cy + 40)
InUser(hd) => (!userGrp || (hd.cx >= userGrp.x - 2 && hd.cx <= userGrp.x + userGrp.w + 2))
conNoHdr := 0
for h in hdrs
if (h.t == "계약번호" && IsCon(h) && (!conNoHdr || h.y < conNoHdr.y))
conNoHdr := h
InConHdrRow(hd) => (conNoHdr && hd.y < conNoHdr.y + conNoHdr.h && hd.y + hd.h > conNoHdr.y)
ConHdrCount(hName) {
dHdrs := []
for dh in hdrs {
if (dh.t != hName || !IsCon(dh) || !InConHdrRow(dh))
continue
dSame := false
for dk in dHdrs
if (Abs(dk.x - dh.x) <= 2 && Abs(dk.w - dh.w) <= 2)
dSame := true
if (!dSame)
dHdrs.Push(dh)
}
return dHdrs.Length
}
res.endHdrN := ConHdrCount("계약종료일")
res.startHdrN := ConHdrCount("계약시작일")
rows := [], phoneCells := [], addrCells := [], noCells := [], conCells := [], endCells := [], startCells := [], hiCons := []
RowOf(cc) {
for rowIt in rows
if (Abs(rowIt.cy - cc.cy) <= Max(4, Min(rowIt.h, cc.h) // 3))
return rowIt
rowNew := { y: cc.cy, cy: cc.cy, h: cc.h, name: "", birth: "", focused: false }
rows.Push(rowNew)
return rowNew
}
for c in cells {
if !(h := CsmsColOf(c, hdrs, true))
continue
if IsCust(h) {
if InStr(c.cls, "rg-focused")
RowOf(c).focused := true
if (h.t == "구독고객명")
res.nameCellN++, RowOf(c).name := c.t, RowOf(c).nameBox := c
else if (h.t == "생년월일/사업자번호")
RowOf(c).birth := c.t
} else if IsCon(h) {
res.contractCellN++, conCells.Push(c)
if (anyRow && InStr(c.cls, "rg-focused-cell") && InConHdrRow(h))
hiCons.Push(c)
if ((h.t == "휴대폰번호" || h.t == "전화번호") && InUser(h))
phoneCells.Push(c)
else if (h.t == "주소" && InUser(h))
addrCells.Push(c)
else if (h.t == "계약번호")
noCells.Push(c)
else if (h.t == "계약종료일" && InConHdrRow(h))
endCells.Push(c)
else if (h.t == "계약시작일" && InConHdrRow(h))
startCells.Push(c)
}
}
res.endCellN := endCells.Length, res.startCellN := startCells.Length
noResCon := 0
for b in noRes {
if (!custHdr || (b.cy > custHdr.cy && (!conTop || b.cy < conTop)))
res.noResCust++
else if (conTop && b.cy > conTop)
noResCon++
}
res.contractReady := (res.contractCellN > 0 || noResCon > 0)
res.custRowN := rows.Length, res.addrCellN := addrCells.Length
for re in rowEls
if InStr(re.cls, "rg-focused-row")
for rw in rows
if (rw.cy >= re.y && rw.cy < re.y + re.h)
rw.focused := true
UIAHelper.SortByY(rows)
birthIdx := 0
for rw in rows
if (Trim(rw.birth) != "") {
birthIdx := A_Index
break
}
if (!anyRow && rows.Length >= 2) {
res.pickIdx := birthIdx
if (res.pickIdx) {
bRow := rows[res.pickIdx]
for rw in rows
if (rw.focused)
res.pickFKnown := true
res.pickFocused := bRow.focused
res.pickNeed := res.pickFKnown ? !bRow.focused : (res.pickIdx != 1)
pickCell := bRow.HasOwnProp("nameBox") ? bRow.nameBox.rc : 0
}
}
sCust := ""
for rw in rows
sCust .= rw.name "`t" rw.birth "`n"
sCon := ""
for c in UIAHelper.SortByY(noCells.Length ? noCells.Clone() : conCells.Clone())
sCon .= c.t "`n"
sig := { cust: sCust, con: sCon, conDrawn: (res.contractCellN > 0), conNone: (noResCon > 0 && res.contractCellN == 0), grp: sGrp }
hitCell := 0
if (mode != "계약자" && phone != "")
for c in phoneCells
if (RegExReplace(c.t, "\D") == phone && (!hitCell || c.cy < hitCell.cy))
hitCell := c
res.contractHit := hitCell ? true : false
res.found := ((res.groupHit || res.contractHit) && res.nameCellN >= 1)
if (!res.found && anyRow && res.nameCellN >= 1 && res.custRowN >= 1)
res.found := true, res.rowOnly := true
res.none := (!res.found && res.noResCust >= 1)
res.custPhoneNumN := custPhones.Count
if (!res.found)
return this.Keep("ScanCsmsResult", res)
if (custPhones.Count == 1)
for , pv in custPhones
res.custPhone := pv
pick := birthIdx ? rows[birthIdx] : (rows.Length ? rows[1] : 0)
if (anyRow && rows.Length >= 2) {
fRow := 0, fN := 0
for rw in rows
if (rw.focused)
fRow := rw, fN++
pick := (fN == 1) ? fRow : 0
res.multiNoPick := (fN != 1)
}
if (pick)
res.name := pick.name, res.birth := this.CsmsBirth(pick.birth)
useHit := (hitCell && (mode == "실사용자" || !res.groupHit))
Overlap(ca, cb) => (ca.y < cb.y + cb.h - 2 && ca.y + ca.h > cb.y + 2)
TopIn(tList, bk) {
topA := 0
for ac in tList
if (ac.t != "" && Overlap(ac, bk) && (!topA || ac.y < topA.y))
topA := ac
return topA
}
ConOf(cc) {
for conC in noCells
if (cc.cy >= conC.y && cc.cy < conC.y + conC.h)
return conC
return 0
}
IsDel(delC) => (IsObject(delC) && InStr(delC.cls, "deleted-row"))
blk := 0, pickA := 0, useCell := 0
res.conHiN := hiCons.Length
hiCon := (hiCons.Length == 1) ? ConOf(hiCons[1]) : 0
if (hiCon) {
blk := hiCon, res.conHi := true, res.conHiDel := IsDel(hiCon) ? true : false
} else if (useHit) {
hits := []
for c in phoneCells
if (RegExReplace(c.t, "\D") == phone)
hits.Push(c)
UIAHelper.SortByY(hits)
useCell := 0, skipCons := Map()
for c in hits {
if IsDel(nc := ConOf(c)) {
skipCons[nc] := true
continue
}
useCell := c
break
}
if (!useCell)
useCell := hitCell, res.addrAllDel := true, skipCons := Map()
res.addrDelSkip := skipCons.Count
pickA := TopIn(addrCells, useCell)
blk := (nc := ConOf(useCell)) ? nc : useCell
} else if (noCells.Length) {
for c in UIAHelper.SortByY(noCells.Clone()) {
if IsDel(c) {
res.addrDelSkip++
continue
}
blk := c
break
}
if (!blk) {
for c in noCells
if (!blk || c.y < blk.y)
blk := c
res.addrAllDel := true, res.addrDelSkip := 0
}
} else {
for c in addrCells
if (!blk || c.y < blk.y)
blk := c
}
if (!pickA && blk)
pickA := TopIn(addrCells, blk)
res.addr := pickA ? pickA.t : ""
pickE := (useHit && useCell) ? TopIn(endCells, useCell) : 0
if (!pickE && blk)
pickE := TopIn(endCells, blk)
res.endDate := (pickE && res.endHdrN == 1) ? pickE.t : ""
pickS := (useHit && useCell) ? TopIn(startCells, useCell) : 0
if (!pickS && blk)
pickS := TopIn(startCells, blk)
res.startDate := (pickS && res.startHdrN == 1 && res.endDate != "" && Abs(pickS.cy - pickE.cy) <= 4) ? pickS.t : ""
noC := blk ? ConOf(blk) : 0
res.contractNo := (noC && IsValidContractNo(noC.t)) ? noC.t : ""
return this.Keep("ScanCsmsResult", res)
}
static CsmsBirth(v) {
v := Trim(v)
return RegExMatch(v, "^(\d{8})\s*-\s*\d$", &m) ? m[1] : v
}
static ScanCsmsContracts(chromeHwnd) {
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50029, 50020), "CSMS계약", "noOff")
if (sc.n < 0) {
res := CsmsContractPick([])
res.ok := false
return this.Keep("ScanCsmsContracts", res)
}
items := [], hdrs := [], cells := [], rows := []
for i, el in sc {
ct := el.CT, nm := el.Name
if (ct == 50020 && StrLen(nm) > 40)
continue
r := el.Rect
it := { ct: ct, t: nm, cls: (ct == 50029) ? el.Cls : "", x: r.x, y: r.y, w: r.w, h: r.h, idx: i, own: "" }
items.Push(it)
if (ct != 50029)
continue
if (InStr(it.cls, "rg-header-cell") && !InStr(it.cls, "rg-header-group-cell"))
hdrs.Push(it)
else if InStr(it.cls, "rg-data-cell")
cells.Push(it)
else if InStr(it.cls, "rg-data-row")
rows.Push(it)
}
g := this.GridOwnerMark(sc, hdrs, cells, rows)
res := CsmsContractPick(items)
res.ok := true
res.gridOvHdr := g.ovHdr, res.gridFix := g.fix, res.gridScr := g.scr, res.gridUnk := g.unk
return this.Keep("ScanCsmsContracts", res)
}
static GridOwnerMark(sc, hdrs, cells, rows) {
out := { ovHdr: 0, fix: 0, scr: 0, unk: 0 }
fx1 := "", fx2 := ""
for rw in rows
if (rw.w > 0 && rw.w < 1000)
fx1 := (fx1 == "" || rw.x < fx1) ? rw.x : fx1, fx2 := (fx2 == "" || rw.x + rw.w > fx2) ? rw.x + rw.w : fx2
if (fx1 == "")
return out
InFix(b) => ((b.x + b.w // 2) >= fx1 - 2 && (b.x + b.w // 2) <= fx2 + 2)
hin := []
for h in hdrs
if (h.w > 0 && h.h > 0 && InFix(h))
hin.Push(h)
clash := false
for i, ha in hin {
for j, hb in hin {
if (j <= i || Trim(ha.t) == Trim(hb.t))
continue
if (Abs(ha.x - hb.x) <= 2 && Abs(ha.w - hb.w) <= 2 && Min(ha.y + ha.h, hb.y + hb.h) - Max(ha.y, hb.y) > 0)
clash := true
}
}
if (!clash)
return out
cand := Map()
for h in hin
cand[h.idx] := h
for c in cells
if (c.w > 0 && c.h > 0 && InFix(c))
cand[c.idx] := c
for i, el in sc
if cand.Has(i) {
b := cand[i]
b.own := this.GridOwnerOf(el)
if (b.own == "fixed")
out.fix++
else if (b.own == "scroll")
out.scr++
else
out.unk++
}
for h in hin
if (h.own == "scroll")
out.ovHdr++
return out
}
static GridOwnerOf(el) {
cur := el
Loop 6 {
p := 0
try p := UIAHelper.Parent(cur)
if !IsObject(p)
return ""
pc := "", pw := 0
try pc := p.Cls, pw := p.Rect.w
if InStr(pc, "rg-fixed")
return "fixed"
if RegExMatch(pc, "(^|\s)(rg-table|rg-data-row)(\s|$)")
return (pw >= 1000) ? "scroll" : (pw > 0) ? "fixed" : ""
cur := p
}
return ""
}
static ScanF2Entry(chromeHwnd, minY, maxY) {
res := { pencil: 0, drawer: 0, pencilHidden: false, pencilBelow: 0, sc: 0 }
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50000, 50004, 50019, 50032), "F2시작")
if !sc.ok
return this.Keep("ScanF2Entry", res, { recModalSeen: this.recModalSeen })
res.sc := sc
hidden := false, below := 0
res.pencil := this.PencilFromArray(sc, minY, maxY, &hidden, &below)
res.pencilHidden := (!res.pencil && hidden)
res.pencilBelow := res.pencilHidden ? below : 0
if (res.pencil)
res.drawer := this.DrawerFromArray(sc, UIAHelper.Geo(chromeHwnd))
return this.Keep("ScanF2Entry", res, { recModalSeen: this.recModalSeen })
}
static PencilFromArray(sc, minY, maxY, &hidden := false, &below := 0) {
hidden := false, editingPt := 0, below := 0
for el in sc {
ct := el.CT
if (ct != 50000 && ct != 50004)
continue
name := Trim(el.Name)
if (ct == 50000 && name == "구독여부 편집") {
rc := el.Rect
if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY)
return { alreadyEditing: false, contractEdit: 0, ref: rc.ref }
if (rc.w > 0) {
hidden := true
if (rc.cy > maxY && !below)
below := el
}
} else if (!editingPt && ct == 50004 && name == "구독계약번호") {
rc := el.Rect
if (rc.w > 50 && rc.cy >= minY && rc.cy <= maxY)
editingPt := { alreadyEditing: true, contractEdit: rc, ref: rc.ref }
else if (rc.w > 50) {
hidden := true
if (rc.cy > maxY && !below)
below := el
}
}
}
if (editingPt)
below := 0
return editingPt
}
static ScanInlineSubFields(chromeHwnd, minY, maxY, listY := false) {
res := { subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false, sc: 0 }
ctc := UIAHelper.CondCT(50007, 50004, 50000, 50003, 50032)
nc := UIAHelper.CondAnd(ctc, UIAHelper.CondNameHas("구독", "Y", "상담 결과 추천"))
sc := UIAHelper.Scan(chromeHwnd, nc ? nc : ctc, "편집칸", "base", nc ? ctc : 0)
if !sc.ok
return this.Keep("ScanInlineSubFields", res, { recModalSeen: this.recModalSeen })
res.sc := sc
recSeen := false
yCands := []
for el in sc {
ct := el.CT
if (ct == 50007) {
if (Trim(el.Name) == "Y") {
rc := !el.Off ? el.Rect : 0
if (rc && rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
yCands.Push(rc)
else if (listY && !res.yListOpt && UIAHelper.InSubList(el, "구독여부"))
res.yListOpt := el.Rect
}
} else if (ct == 50004 && !res.contractEdit) {
if (Trim(el.Name) == "구독계약번호") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
res.contractEdit := rc
else if (rc.w > 0 && rc.h > 0)
res.hidden := true
}
} else if ((ct == 50000 || ct == 50003) && !res.subCombo) {
if (Trim(el.Name) == "구독여부") {
rc := el.Rect
if (rc.w > 40 && rc.h > 0 && !(rc.cy >= minY && rc.cy <= maxY))
res.hidden := true
if (rc.w > 40 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
rc.value     := Trim(UIAHelper.GetValue(el))
res.subCombo := rc
}
}
} else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
recSeen := true
}
}
this.recModalSeen := recSeen
if (yCands.Length == 1)
res.yOption := yCands[1]
if (res.yListOpt) {
exp := res.subCombo ? UIAHelper.GetExpandState(res.subCombo.ref) : -1
if (exp != 1)
res.yListOpt := 0
}
return this.Keep("ScanInlineSubFields", res, { recModalSeen: this.recModalSeen })
}
static ScanF2Resume(chromeHwnd, minY, maxY, vals := true, keep := true) {
res := { ok: false, subRow: "", noRow: "", prodRow: "", prodN: 0, sympRow: "", sympN: 0, comboHas: false, comboVal: "", noEditHas: false, noEditVal: "" }
ctc := UIAHelper.CondCT(50007, 50000, 50003, 50004)
nc := UIAHelper.CondAnd(ctc, UIAHelper.CondNameHas("구독", "제품명(소)", "접수증상(소)"))
sc := UIAHelper.Scan(chromeHwnd, nc ? nc : ctc, "F2이어", "base", nc ? ctc : 0)
if !sc.ok
return keep ? this.Keep("ScanF2Resume", res) : res
res.ok := true
subs := [], nos := [], prods := [], symps := [], combos := [], edits := []
OffOf(el, rc) => (el.Off || rc.cy < minY || rc.cy > maxY)
for el in sc {
ct := el.CT
name := Trim(el.Name)
if (ct == 50007) {
bin := RegExMatch(name, "^구독여부(.*구독여부 편집)?$") ? subs
: RegExMatch(name, "^구독계약번호(.*구독계약번호 편집)?$") ? nos
: (SubStr(name, 1, 6) == "제품명(소)") ? prods
: (SubStr(name, 1, 7) == "접수증상(소)") ? symps : 0
if (!bin || !InStr(el.Cls, "label-inline"))
continue
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0)
continue
bin.Push({ name: name, off: OffOf(el, rc) })
} else if ((ct == 50000 || ct == 50003) && name == "구독여부") {
rc := el.Rect
if (rc.w > 40 && rc.h > 0)
combos.Push({ el: el, off: OffOf(el, rc) })
} else if (ct == 50004 && name == "구독계약번호") {
rc := el.Rect
if (rc.w > 50 && rc.h > 0)
edits.Push({ el: el, off: OffOf(el, rc) })
}
}
amb := ""
if (c := this.OnePick(subs, "", &amb, false))
res.subRow := c.name
if (c := this.OnePick(nos, "", &amb, false))
res.noRow := c.name
if (cb := this.OnePick(combos, "", &amb, false))
res.comboHas := true, res.comboVal := vals ? Trim(UIAHelper.GetValue(cb.el)) : ""
if (ed := this.OnePick(edits, "", &amb, false))
res.noEditHas := true, res.noEditVal := vals ? Trim(UIAHelper.GetValue(ed.el)) : ""
subOn := (res.subRow != "" || res.noRow != "" || cb || ed)
if (c := this.OnePick(prods, "", &amb, subOn, &pn))
res.prodRow := c.name
res.prodN := pn
if (c := this.OnePick(symps, "", &amb, subOn, &sn))
res.sympRow := c.name
res.sympN := sn
return keep ? this.Keep("ScanF2Resume", res) : res
}
static ScanResultField(hwnd, optName := "", wantExpand := false) {
res := { ok: false, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: ""
, loading: 0 }
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50007, 50000, 50003, 50032, 50017), "처리결과")
if !sc.ok
return this.Keep("ScanResultField", res)
res.ok := true
saves := [], cancels := [], rows := [], pencils := [], combos := [], opts := []
for el in sc {
ct := el.CT
if (ct == 50032) {
if (!res.recModal && this.IsRecommendDialog(el))
res.recModal := true
continue
}
if (ct == 50017) {
if this.IsLoadingEl(el)
res.loading++
continue
}
name := Trim(el.Name)
if (ct == 50007) {
if RegExMatch(name, "^처리결과(.*)처리결과 편집$", &m) {
rc := el.Rect, rc.value := Trim(m[1]), rc.off := el.Off
rows.Push(rc)
} else if (optName != "" && name == optName && UIAHelper.InSubList(el, "처리결과"))
opts.Push(el.Rect)
} else if (ct == 50000 && name == "처리결과 편집") {
rc := el.Rect, rc.off := el.Off
pencils.Push(rc)
} else if ((ct == 50000 || ct == 50003) && name == "처리결과") {
rc := el.Rect
if (rc.w > 40 && rc.h > 0) {
rc.off      := el.Off
v := UIAHelper.GetValue(el, &hp)
rc.value    := hp ? Trim(v) : "(값 못 읽음)"
rc.expanded := wantExpand ? UIAHelper.GetExpandState(el) : -1
rc.enabled  := el.Enabled
combos.Push(rc)
}
} else if (ct == 50000 && (name == "저장" || name == "취소")) {
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0 || el.Off)
continue
if (name == "저장") {
rc.enabled := el.Enabled
saves.Push(rc)
} else
cancels.Push(rc)
}
}
for sv in saves
for c in cancels
if (Abs(sv.cy - c.cy) <= 15 && Abs(sv.cx - c.cx) <= 200) {
res.pairs++
if (res.pairs == 1)
res.save := sv, res.cancel := c
}
res.opt := (opts.Length == 1) ? opts[1] : 0
res.optCount := opts.Length
anyOn := false
for lst in [rows, pencils, combos]
for c in lst
if (!c.off)
anyOn := true
amb := ""
res.row    := this.OnePick(rows, "줄", &amb, !anyOn)
res.pencil := this.OnePick(pencils, "연필", &amb, !anyOn)
res.combo  := this.OnePick(combos, "콤보", &amb, !anyOn)
res.rowValue  := res.row ? res.row.value : ""
res.ambiguous := amb
return this.Keep("ScanResultField", res)
}
static IsLoadingEl(el) {
if (el.CT != 50017 || Trim(el.Name) != "" || el.Off)
return false
rc := el.Rect
return (rc.w > 0 && rc.h > 0 && rc.w <= 80 && rc.h <= 60)
}
static OnePick(list, what, &amb, allowOff := true, &n := 0) {
on := []
for c in list
if (!c.off)
on.Push(c)
n := 1
if (on.Length == 1)
return on[1]
if (on.Length > 1 || (allowOff && list.Length > 1)) {
amb .= (amb != "" ? " / " : "") what " " (on.Length > 1 ? on.Length : list.Length) "개"
n := (on.Length > 1) ? 2 : 3
return 0
}
if (allowOff && list.Length == 1)
return list[1]
n := list.Length ? 3 : 0
return 0
}
static ScanSearchToolDrawer(chromeHwnd, stateTab := "", aiRgn := 0) {
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50019, 50004, 50000, 50032), (stateTab != "") ? "서랍탭" : "서랍")
if !sc.ok
return this.Keep("ScanSearchToolDrawer", this.DrawerFromArray(0, 0), { recModalSeen: this.recModalSeen })
res := this.DrawerFromArray(sc, UIAHelper.Geo(chromeHwnd), stateTab, aiRgn)
res.sc := sc
return this.Keep("ScanSearchToolDrawer", res, { recModalSeen: this.recModalSeen })
}
static BottomMinY(geo, topOff) => Max(geo.top + 140
, Min(geo.top + topOff, geo.bottom - (ScreenRef.WinH - topOff)))
static DrawerFromArray(sc, geo, stateTab := "", aiRgn := 0) {
static lastWhy := ""
res := { isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, saveN: -1, aiBtn: 0, aiOutside: 0, sc: 0 }
if (!sc)
return res
tabMinY  := this.BottomMinY(geo, 350)
inMinY   := this.BottomMinY(geo, 400)
btnMinY  := this.BottomMinY(geo, 450)
utilMinY := this.BottomMinY(geo, 700)
saves := [], dlgs := [], searches := [], recSeen := false
for el in sc {
name := Trim(el.Name)
if (name == "")
continue
ct := el.CT
if (ct == 50032) {
if (name == "검색 도구") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0)
dlgs.Push(rc)
} else if (this.IsRecommendDialog(el)) {
recSeen := true
}
} else if (ct == 50019 && (name == "제품검색" || name == "증상검색")) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > tabMinY) {
rc.selected := (stateTab == ((name == "제품검색") ? "prodTab" : "sympTab")) ? UIAHelper.GetSelectedState(el) : -1
if (name == "제품검색")
res.prodTab := rc
else
res.sympTab := rc
}
} else if (ct == 50004 && name == "Search") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && !el.Off)
rc.low := (rc.y > inMinY), searches.Push(rc)
} else if (ct == 50000) {
if (name == "검색 도구") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > utilMinY)
res.utilityBtn := rc
} else if (name == "저장") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0)
rc.low := (rc.y > btnMinY), saves.Push(rc)
} else if (aiRgn && !res.aiBtn && InStr(name, "AI 추천")) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.cy >= aiRgn.y1 && rc.cy <= aiRgn.y2 && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2)
res.aiBtn := rc
else
res.aiOutside++
}
}
}
anchor := res.prodTab ? res.prodTab : res.sympTab
InRect(b, r) => (b.cx >= r.x - 2 && b.cx <= r.x + r.w + 2 && b.cy >= r.y - 2 && b.cy <= r.y + r.h + 2)
dlg := 0
if (anchor)
for r in dlgs
if InRect(anchor, r) {
dlg := r
break
}
OnlyOneIn(list, &n := 0) {
hit := 0, n := 0
if (dlg)
for b in list
if (b.low && InRect(b, dlg))
n++, hit := b
return (n == 1) ? hit : 0
}
CountIn(list) {
n := 0
if (dlg)
for b in list
if InRect(b, dlg)
n++
return n
}
if (dlg) {
saveIn := CountIn(saves), searchIn := CountIn(searches)
if !(saveIn || searchIn) {
res.saveN := 0
why := "UIA  서랍 판정: [저장]·Search 사각형 안 0개 (자손 확인 안 함)"
} else if (kids := this.DrawerKids(dlg)) {
res.saveBtn     := (kids.saves.Length == 1) ? kids.saves[1] : 0
res.searchInput := (kids.searches.Length == 1) ? kids.searches[1] : 0
res.saveN := kids.saves.Length
why := "UIA  서랍 판정: [저장] 사각형 안 " saveIn "개 · 서랍 자손 " kids.saves.Length "개 / Search 사각형 안 " searchIn "개 · 서랍 자손 " kids.searches.Length "개"
} else {
res.saveBtn     := OnlyOneIn(saves, &sn)
res.searchInput := OnlyOneIn(searches)
res.saveN := sn
why := "UIA  서랍 판정: 서랍 자손 확인 못 함 -> 사각형 안 + 높이 하한 ([저장] " sn "개)"
}
if (why != lastWhy)
Log(why), lastWhy := why
}
this.recModalSeen := recSeen
res.isSearchOpen := (res.prodTab || res.sympTab) ? true : false
return res
}
static DrawerKids(dlg) {
root := (IsObject(dlg) && dlg.HasOwnProp("ref")) ? dlg.ref : 0
if !(root is UIAEl)
return 0
arr := UIAHelper.FindAllElements(root, UIAHelper.CondCT(50000, 50004))
if (!arr)
return 0
out := { saves: [], searches: [] }
for el in UIAScan(0, arr, UIAHelper.ArrLen(arr), false, root.win) {
ct := el.CT
name := Trim(el.Name)
if !((ct == 50000 && name == "저장") || (ct == 50004 && name == "Search"))
continue
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0 || rc.cx < dlg.x - 2 || rc.cx > dlg.x + dlg.w + 2 || rc.cy < dlg.y - 2 || rc.cy > dlg.y + dlg.h + 2)
continue
if (ct == 50000)
out.saves.Push(rc)
else if (!el.Off)
out.searches.Push(rc)
}
return out
}
static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selIdx := 0) {
wasMixed := this.treeMixed
this.treeMixed := false
wasScrolled := this.treeScrolled
this.treeScrolled := false
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50024, 50032), "목록", selIdx ? "state" : "base")
if !sc.ok {
this.lastScanOk := (sc.n >= 0)
if (this.lastScanOk)
this.recModalSeen := false
return this.KeepTree([])
}
this.lastScanOk := true
return this.KeepTree(this.TreeFromArray(sc, col, drawerLeftX, minY, selIdx, wasMixed, wasScrolled))
}
static TreeFromArray(sc, col, drawerLeftX, minY, selIdx, wasMixed := false, wasScrolled := false) {
xMin := drawerLeftX + ((col == 2) ? 200 : 480)
xMax := drawerLeftX + ((col == 2) ? 480 : 900)
items := [], hidden := []
recSeen := false
for el in sc {
ct := el.CT
if (ct == 50024) {
rc := el.Rect
if (rc.w > 30 && rc.h > 10 && rc.x >= xMin && rc.x < xMax) {
if (rc.y >= minY && !el.Off) {
rc.name     := Trim(el.Name)
rc.selected := -1
items.Push(rc)
} else {
hidden.Push(rc)
}
}
} else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
recSeen := true
}
}
this.recModalSeen := recSeen
UIAHelper.SortByY(items)
if (items.Length >= 2) {
lo := items[1].x, hi := items[1].x
for it in items
lo := Min(lo, it.x), hi := Max(hi, it.x)
if (hi - lo > 150) {
this.treeMixed := true
if (!wasMixed)
Log("UIA  서랍 목록 " col "열 범위에 왼쪽 X가 다른 항목 섞임 (차이 " (hi - lo) "px) -> 선택 안 함")
items := []
}
}
if (items.Length && hidden.Length) {
top := items[1]
pitch := Max(top.h, (items.Length >= 2) ? items[2].y - items[1].y : 0)
for hr in hidden {
d := top.y - hr.y
if (Abs(hr.x - top.x) <= 2 && d > 0 && d <= pitch * 1.5 + 2) {
this.treeScrolled := true
if (!wasScrolled)
Log("UIA  서랍 목록 " col "열이 스크롤되어 위쪽 행이 가려짐 (첫 보이는 행 위 " d "px, 행 간격 " pitch "px) -> 선택 안 함")
items := []
break
}
}
}
for i, it in items {
if (selIdx != -1 && i != selIdx)
continue
it.selected := UIAHelper.GetSelectedState(it.ref)
}
return items
}
static SelectedCount(items) {
n := 0
for it in items
if (it.selected == 1)
n++
return n
}
static TreeSignature(items) {
sig := items.Length ":"
for it in items
sig .= "|" it.name
return sig
}
static WaitDrawerTreeItem(chromeHwnd, col, targetIdx, drawerLeftX, minY, timeoutMs, prevSig := "", keyword := "", staleSig := "", selBefore := 0, sameOk := 0, quick := false) {
global WaitScale
targetIdx := Max(1, targetIdx)
unchangedMs := (WaitScale > 0) ? Round(timeoutMs / WaitScale) // 2 : timeoutMs // 2
sameMs := timeoutMs // 2
candSig := ""
tries := 0
clearSince := -1
clearMs := WaitMs(quick ? 200 : 500)
startTick := A_TickCount
Check() {
tries += 1
goneNow := false
if IsObject(sameOk)
try goneNow := sameOk.Call() ? true : false
items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selBefore ? -1 : targetIdx)
sig := this.TreeSignature(items)
if (this.lastScanOk && items.Length >= targetIdx && (prevSig == "" || sig != prevSig) && (staleSig == "" || sig != staleSig)) {
if (prevSig == "" || keyword == "" || this.KeywordHit(items, keyword) || sig == candSig) {
if (clearSince >= 0)
Log("UIA  " col "열 선택 풀림 뒤 목록 바뀜 -> 새 목록 (풀림 " clearSince "ms · 바뀜 " (A_TickCount - startTick) "ms)")
items[targetIdx].listSig := sig
return items[targetIdx]
}
if (candSig == "")
Log("UIA  목록 갱신: 검색어와 맞지 않는 새 목록 -> 같은 목록인지 한 번 더 확인")
candSig := sig
} else {
candSig := ""
}
elapsed := A_TickCount - startTick
if (selBefore && this.lastScanOk && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
&& this.SelectedCount(items) == 0) {
if (clearSince < 0)
clearSince := elapsed
if (elapsed - clearSince >= clearMs) {
Log("UIA  " col "열 목록 그대로 + 선택 풀림 -> " clearMs "ms 그대로 -> 새 목록으로 인정 (풀림 " clearSince "ms · 인정 " elapsed "ms)")
items[targetIdx].listSig := sig
return items[targetIdx]
}
} else if (candSig == "")
clearSince := -1
if (IsObject(sameOk) && (goneNow || elapsed >= sameMs) && this.lastScanOk && !this.treeMixed && !this.treeScrolled
&& items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)) {
Log("UIA  제품(중)이 검색 전과 같은 행 -> 제품(소) 목록 그대로 인정 (" (goneNow ? "다시 그려짐" : sameMs "ms 그대로") " · " elapsed "ms)")
items[targetIdx].listSig := sig
return items[targetIdx]
}
if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
&& (elapsed >= unchangedMs || (elapsed >= timeoutMs && tries >= 3)) && this.KeywordHit(items, keyword)) {
items[targetIdx].listSig := sig
return items[targetIdx]
}
return 0
}
return WaitUntil(Check, timeoutMs, 50, 3)
}
static KeywordHit(items, keyword) {
if (keyword == "" || items.Length == 0)
return false
hit := 0
for it in items {
if InStr(it.name, keyword)
hit++
}
return (hit * 2 >= items.Length)
}
static IsRecommendModalOpen(chromeHwnd) {
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50004, 50026, 50032), "추천창확인")
if !sc.ok
return -1
yMin := WebTopY(chromeHwnd) + 121
bodies := [], groups := [], dialogs := []
for el in sc {
ct := el.CT
if (ct == 50004 || ct == 50026) {
name := Trim(el.Name)
if ((ct == 50004) ? (name == "처리내용") : InStr(name, "유/무상")) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
(ct == 50004) ? bodies.Push(rc) : groups.Push(rc)
}
} else if (ct == 50032 && this.IsRecommendDialog(el)) {
dialogs.Push(el.Rect)
}
}
return this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs) ? 1 : 0
}
static IsRecommendDialog(el) {
if (InStr(Trim(el.Name), "상담 결과 추천") != 1)
return false
rc := el.Rect
return (rc.w > 0 && rc.h > 0 && !el.Off)
}
static ModalBodyOf(bodies, groups, chromeHwnd, dialogs := [], allowNoGroup := true) {
cands := []
for b in bodies {
inDlg := !dialogs.Length
for d in dialogs {
if (b.cx >= d.x && b.cx <= d.x + d.w && b.cy >= d.y && b.cy <= d.y + d.h) {
inDlg := true
break
}
}
if (inDlg)
cands.Push(b)
}
best := 0, bestD := 0
for b in cands {
for g in groups {
dy := g.cy - b.cy
if (dy <= 0 || dy > 150 || Abs(g.cx - b.cx) > 300)
continue
d := dy + Abs(g.cx - b.cx)
if (!best || d < bestD)
best := b, bestD := d
}
}
if (!best && allowNoGroup && dialogs.Length && cands.Length)
best := cands[1]
return best
}
static ScanRecommendModal(chromeHwnd) {
res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, otherPicked: false, bodyEdit: 0 }
sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50004, 50026, 50013, 50029, 50032), "추천창")
if !sc.ok
return this.Keep("ScanRecommendModal", res)
yMin := WebTopY(chromeHwnd) + 121
bodies := [], groups := [], radios := [], others := [], dialogs := []
for el in sc {
ct := el.CT
if (ct == 50004) {
if (Trim(el.Name) == "처리내용") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
bodies.Push(rc)
}
} else if (ct == 50026) {
if InStr(el.Name, "유/무상") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
groups.Push(rc)
}
} else if (ct == 50013) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off) {
if (Trim(el.Name) == "무상") {
rc.selected := UIAHelper.GetSelectedState(el)
radios.Push(rc)
} else
others.Push(rc)
}
} else if (ct == 50029) {
if InStr(el.Cls, "divTableTRColForGeneralD-No") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0) {
rc.off := (rc.y <= yMin) || el.Off
res.rowCells.Push(rc)
}
}
} else if (ct == 50032 && this.IsRecommendDialog(el)) {
dialogs.Push(el.Rect)
}
}
res.bodyEdit := this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs, false)
res.isOpen   := res.bodyEdit ? true : false
DistToBody(g) => Abs(g.cx - res.bodyEdit.cx) + Abs(g.cy - res.bodyEdit.cy)
for g in groups {
if (!res.radioGroup || !res.bodyEdit || DistToBody(g) < DistToBody(res.radioGroup))
res.radioGroup := g
}
gTol := 3
InGroup(rc) => (res.radioGroup && rc.cx >= res.radioGroup.x - gTol && rc.cx <= res.radioGroup.x + res.radioGroup.w + gTol
&& rc.cy >= res.radioGroup.y - gTol && rc.cy <= res.radioGroup.y + res.radioGroup.h + gTol)
for r in radios {
if InGroup(r) {
res.freeRadio := r
break
}
}
for r in others {
if (InGroup(r) && UIAHelper.GetSelectedState(r.ref) == 1) {
res.otherPicked := true
break
}
}
UIAHelper.SortByY(res.rowCells)
return this.Keep("ScanRecommendModal", res)
}
static ScanRecommendApply(hwnd, wantBtn := true) {
res := { ok: false, open: false, btn: 0, btnCount: 0 }
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50032), "추천적용")
if (sc.n < 0)
return this.Keep("ScanRecommendApply", res)
dialogs := []
for el in sc
if this.IsRecommendDialog(el)
dialogs.Push(el.Rect)
res.ok := true, res.open := (dialogs.Length > 0)
if (!res.open || !wantBtn)
return this.Keep("ScanRecommendApply", res)
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50000), "추천적용")
if (sc.n < 0) {
res.ok := false
return this.Keep("ScanRecommendApply", res)
}
for el in sc {
if (Trim(el.Name) != "적용" || el.Off)
continue
rc := el.Rect
if (rc.w <= 0 || rc.h <= 0)
continue
for d in dialogs
if (rc.cx >= d.x && rc.cx <= d.x + d.w && rc.cy >= d.y && rc.cy <= d.y + d.h) {
rc.enabled := el.Enabled
res.btnCount++, res.btn := rc
break
}
}
if (res.btnCount != 1)
res.btn := 0
return this.Keep("ScanRecommendApply", res)
}
static ScanSendMessageTab(hwnd, minY := "", tabMinY := 0, wantSend := false, wantBtn := -1) {
if (minY == "")
minY := WebTopY(hwnd) + 71
res := { titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, sendBtn: 0, sendBtnCount: 0, drag: 0 }
withBtn := (wantBtn == -1) ? wantSend : wantBtn
cond := withBtn ? UIAHelper.CondCT(50000, 50004, 50019, 50033, 50032) : UIAHelper.CondCT(50004, 50019, 50033, 50032)
sc := UIAHelper.Scan(hwnd, cond, wantSend ? "보내기" : "발송")
if !sc.ok
return this.Keep("ScanSendMessageTab", res)
titles := [], bodies := [], panels := [], sendBtns := []
drag := wantSend ? 0 : this.DragNew()
for el in sc {
ct := el.CT
if (ct == 50004) {
name := Trim(el.Name)
if (name == "제목" || name == "내용") {
rc := el.Rect
this.DragAdd(drag, el, ct, name, rc)
if (rc.w > 100 && rc.h > 0 && rc.cy >= minY && !el.Off) {
if (wantSend) {
v := UIAHelper.GetValue(el, &hp)
rc.hasText := (Trim(v) != "")
rc.readOk  := hp
if (name == "제목")
rc.text := v
}
(name == "제목") ? titles.Push(rc) : bodies.Push(rc)
}
}
} else if (ct == 50000) {
if (Trim(el.Name) == "보내기") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0) {
rc.enabled := el.Enabled
sendBtns.Push(rc)
}
}
} else if (ct == 50033) {
if (Trim(el.Name) == "발송업무") {
rc := el.Rect
this.DragAdd(drag, el, ct, "발송업무", rc)
if (rc.w > 0 && rc.h > 0 && !el.Off)
panels.Push(rc)
}
} else if (ct == 50019) {
name := Trim(el.Name)
if (name == "발송업무") {
rc := el.Rect
this.DragAdd(drag, el, ct, name, rc)
if (rc.w > 0 && rc.cy >= (tabMinY ? tabMinY : minY))
res.sendTab := rc
}
} else if (ct == 50032) {
if (!res.recModal && this.IsRecommendDialog(el))
res.recModal := true
}
}
InPanel(rc, p) => (rc.cx >= p.x && rc.cx <= p.x + p.w && rc.cy >= p.y && rc.cy <= p.y + p.h)
FirstIn(list) {
for rc in list
for p in panels
if InPanel(rc, p)
return rc
return 0
}
res.titleEdit := FirstIn(titles)
res.bodyEdit  := FirstIn(bodies)
inBtns := []
for rc in sendBtns
for p in panels
if InPanel(rc, p) {
inBtns.Push(rc)
break
}
res.sendBtnCount := inBtns.Length
res.sendBtn := (inBtns.Length == 1) ? inBtns[1] : 0
res.drag := drag
return this.Keep("ScanSendMessageTab", res)
}
static ScanSendOverflow(hwnd, minY) {
static anchors := Map("고객상담", 1, "Chatter", 1, "재량권", 1, "Activity 이력", 1)
res := { btn: 0, btnN: 0, anchor: 0, expanded: -1, hidden: false }
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50000, 50019), "추가탭")
if !sc.ok
return this.Keep("ScanSendOverflow", res)
btns := [], hidAnchor := 0
Vis(el, rc) => (!el.Off && rc.cy >= minY)
for el in sc {
name := Trim(el.Name)
if (el.CT == 50019) {
if (!res.anchor && anchors.Has(name)) {
rc := el.Rect
if (rc.w > 0 && rc.h > 0) {
if Vis(el, rc)
res.anchor := rc
else if (!hidAnchor)
hidAnchor := rc
}
}
} else if (name == "추가 탭") {
rc := el.Rect
if (rc.w > 0 && rc.h > 0) {
rc.vis := Vis(el, rc)
btns.Push(rc)
}
}
}
if (!res.anchor)
res.anchor := hidAnchor
if (!res.anchor)
return this.Keep("ScanSendOverflow", res)
hits := []
for b in btns
if (Abs(b.cy - res.anchor.cy) <= 15 && b.x > res.anchor.x)
hits.Push(b)
res.btnN := hits.Length
if (hits.Length == 1) {
res.btn := hits[1]
res.hidden := !res.btn.vis
if (!res.hidden)
res.expanded := UIAHelper.GetExpandState(res.btn.ref)
}
return this.Keep("ScanSendOverflow", res)
}
static ScanSendOverflowItem(hwnd, btn) {
res := { item: 0, n: 0 }
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50011), "추가탭목록")
if !sc.ok
return this.Keep("ScanSendOverflowItem", res)
hits := []
for el in sc {
if (el.Off || Trim(el.Name) != "발송업무")
continue
rc := el.Rect
if (rc.w > 0 && rc.h > 0 && Abs(rc.cy - btn.cy) <= 400 && rc.x + rc.w >= btn.x - 300 && rc.x <= btn.x + btn.w)
hits.Push(rc)
}
res.n := hits.Length
if (hits.Length == 1)
res.item := hits[1]
return this.Keep("ScanSendOverflowItem", res)
}
static DragNew() => { panel: 0, tab: 0, titles: [], bodies: [] }
static DragAdd(d, el, ct, name, rc) {
if (!d || (ct == 50033 && d.panel) || (ct == 50019 && d.tab))
return
if !(rc.w > 0 && rc.h > 0 && (ct != 50004 || rc.w > 100))
return
item := { el: el, rc: rc, off: el.Off }
if (ct == 50033)
d.panel := item
else if (ct == 50019)
d.tab := item
else
(name == "제목") ? d.titles.Push(item) : d.bodies.Push(item)
}
static ScrollSendIntoView(hwnd, s, minY, tabMinY, &err := "") {
err := ""
d := (IsObject(s) && s.HasOwnProp("drag")) ? s.drag : 0
if (!d) {
sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50004, 50019, 50033), "발송스크롤")
if !sc.ok
return ""
d := this.DragNew()
for el in sc {
ct := el.CT
name := (ct == 50004 || ct == 50019 || ct == 50033) ? Trim(el.Name) : ""
if ((ct != 50004 && name == "발송업무") || (ct == 50004 && (name == "제목" || name == "내용")))
this.DragAdd(d, el, ct, name, el.Rect)
}
}
panel := d.panel, tab := d.tab, titles := d.titles, bodies := d.bodies
Hidden(it, lim) => (it.off || it.rc.cy < lim)
InPanel(it) => (it.rc.cx >= panel.rc.x && it.rc.cx <= panel.rc.x + panel.rc.w && it.rc.cy >= panel.rc.y && it.rc.cy <= panel.rc.y + panel.rc.h)
FirstInPanel(list) {
for it in list
if InPanel(it)
return it
return 0
}
target := 0, what := ""
if (panel) {
t := FirstInPanel(titles), b := FirstInPanel(bodies)
if (t && Hidden(t, minY))
target := t, what := "제목 칸"
else if (b && Hidden(b, minY))
target := b, what := "내용 칸"
else if (!t || !b)
target := panel, what := "패널"
} else if (tab && Hidden(tab, tabMinY ? tabMinY : minY)) {
target := tab, what := "탭"
}
if (target && !UIAHelper.ScrollIntoView(target.el, &err))
what := ""
return what
}
}
SaveSessionState(isEmergencyStopped := false) {
global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CurrentBirthDate
global CurrentContractNo, CurrentProductGroup, CurrentProductGroups, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
global CurrentArsType, CurrentArsVerified, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, CurrentContractStart
pairs := ""
for kv in [["CustomerName", CurrentCustomerName], ["PhoneNumber", CurrentPhoneNumber], ["LastPhone", LastRecordedPhone]
, ["BirthDate", CurrentBirthDate]
, ["ContractNo", CurrentContractNo], ["ProductGroup", CurrentProductGroup], ["ProductGroups", CurrentProductGroups]
, ["ArsType", CurrentArsType], ["ArsVerified", CurrentArsVerified ? "1" : "0"]
, ["CsmsName", CurrentCsmsName], ["CsmsKind", CurrentCsmsKind], ["CsmsAddr", CurrentCsmsAddr], ["CsmsPhone", CurrentCsmsPhone]
, ["CsmsEnd", CurrentContractEnd]
, ["CsmsStart", CurrentContractStart]
, ["TargetChromeHwnd", String(TargetChromeHwnd)], ["SoftphoneChromeHwnd", String(SoftphoneChromeHwnd)]
, ["CsmsChromeHwnd", String(CsmsChromeHwnd)]
, ["EmergencyStopped", isEmergencyStopped ? "1" : "0"]]
pairs .= (A_Index > 1 ? "`n" : "") kv[1] "=" RegExReplace(kv[2], "[\r\n]+", " ")
try IniWrite(pairs, HudIniFile, "Session")
catch
NoteWriteFail("세션 상태")
}
NoteWriteFail(what) {
static warned := false
try Log("CFG  " what " 쓰기 실패 (HK_config.ini)")
if (warned)
return
warned := true
Tip("⚠️ HK_config.ini 저장 실패 - 재시작 뒤 등록이 풀릴 수 있음", 4000, , false)
}
LoadSessionState() {
global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CurrentBirthDate
global CurrentContractNo, CurrentProductGroup, CurrentProductGroups, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
global CurrentArsType, CurrentArsVerified, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, CurrentContractStart
wasStopped := false
if !FileExist(HudIniFile)
return false
try {
CurrentCustomerName := IniRead(HudIniFile, "Session", "CustomerName", CurrentCustomerName)
CurrentPhoneNumber  := IniRead(HudIniFile, "Session", "PhoneNumber", CurrentPhoneNumber)
LastRecordedPhone   := IniRead(HudIniFile, "Session", "LastPhone", CurrentPhoneNumber)
CurrentBirthDate    := IniRead(HudIniFile, "Session", "BirthDate", CurrentBirthDate)
CurrentContractNo   := IniRead(HudIniFile, "Session", "ContractNo", CurrentContractNo)
CurrentProductGroup := IniRead(HudIniFile, "Session", "ProductGroup", CurrentProductGroup)
CurrentProductGroups := IniRead(HudIniFile, "Session", "ProductGroups", "")
CurrentArsType      := IniRead(HudIniFile, "Session", "ArsType", CurrentArsType)
CurrentArsVerified  := (IniRead(HudIniFile, "Session", "ArsVerified", "0") == "1")
CurrentCsmsName     := IniRead(HudIniFile, "Session", "CsmsName", CurrentCsmsName)
CurrentCsmsKind     := IniRead(HudIniFile, "Session", "CsmsKind", CurrentCsmsKind)
CurrentCsmsAddr     := IniRead(HudIniFile, "Session", "CsmsAddr", CurrentCsmsAddr)
CurrentCsmsPhone    := IniRead(HudIniFile, "Session", "CsmsPhone", CurrentCsmsPhone)
CurrentContractEnd  := IniRead(HudIniFile, "Session", "CsmsEnd", CurrentContractEnd)
CurrentContractStart := IniRead(HudIniFile, "Session", "CsmsStart", CurrentContractStart)
TargetChromeHwnd    := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "TargetChromeHwnd", "0"))
SoftphoneChromeHwnd := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "0"))
CsmsChromeHwnd      := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "CsmsChromeHwnd", "0"))
if (IniRead(HudIniFile, "Session", "EmergencyStopped", "0") == "1") {
wasStopped := true
IniWrite("0", HudIniFile, "Session", "EmergencyStopped")
}
}
return wasStopped
}
SavedBrowserHwnd(saved) {
try {
if (saved != "0" && IsInteger(saved) && WinExist("ahk_id " saved) && IsBrowserExe(WinGetProcessName("ahk_id " saved)))
return Integer(saved)
}
return 0
}
ResetSessionVariables() {
global CurrentContractNo, CurrentProductGroup, CurrentProductGroups, CurrentCustomerName
global CurrentPhoneNumber, Step3Context, PrevHwnd
global AiClickContract
global CurrentBirthDate
global CurrentArsType, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr
global CurrentCsmsPhone
global CurrentContractEnd
global CurrentContractStart
global CurrentArsVerified
global HudInPrev
AiClickContract     := ""
HudInPrev           := false
CurrentContractNo   := ""
CurrentProductGroup := ""
CurrentProductGroups := ""
CurrentCustomerName := ""
CurrentPhoneNumber  := ""
CurrentBirthDate    := ""
CurrentArsType      := "", CurrentArsVerified := false
CurrentCsmsName     := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentCsmsPhone := "", CurrentContractEnd := "", CurrentContractStart := ""
Step3Context        := {}
PrevHwnd            := 0
SaveSessionState()
UpdateHud()
}
class ConfigNotice {
static AddWarnings(label, warnings) {
if (KeyTbl.note != "")
return
for w in warnings
if RegExMatch(w, "번째 줄: 키_\S+ 값 .*고를 수 없는 키라 기본값") {
KeyTbl.note := "단축키 설정 일부가 맞지 않아 기본 키로"
return
}
}
}
SettingsSrc(section) {
global SettingsGen
if (section == "옵션")
return { text: SettingsOptionText(), stamp: SettingsGen }
return { text: SettingsCurrent(section), stamp: SettingsGen }
}
SettingsCurrent(section) {
v := SettingsSaved(section)
return IsObject(v) ? v : SettingsDefault(section)
}
SettingsSecInfo(section) {
static info := Map("제품매핑", { ini: "Product", n: 4 }, "증상목록", { ini: "Symptom", n: 2 }, "이력셋", { ini: "History", n: 2 })
return info.Has(section) ? info[section] : ""
}
SettingsSaved(section) {
global HudIniFile
static none := Chr(1)
if (section == "발송문구") {
tt := SettingsIniKey("Send", "Title", none), bb := SettingsIniKey("Send", "Body", none)
if (tt == none && bb == none)
return ""
return { title: IniTextDecode((tt == none) ? "" : tt), body: IniTextDecode((bb == none) ? "" : bb) }
}
info := SettingsSecInfo(section)
if !IsObject(info)
return ""
n := SettingsIniKey(info.ini, "N", "")
if !RegExMatch(n, "^\d{1,4}$")
return ""
rows := []
Loop Integer(n) {
f := IniFieldsUnpack(SettingsIniKey(info.ini, A_Index, ""))
while (f.Length < info.n)
f.Push("")
rows.Push(f)
}
return rows
}
SettingsIniKey(sec, key, def := "") {
global HudIniFile
v := def
try v := IniRead(HudIniFile, sec, key, def)
return v
}
SettingsIniSection(sec) {
global HudIniFile
m := Map()
t := ""
try t := IniRead(HudIniFile, sec)
Loop Parse, t, "`n", "`r" {
if (p := InStr(A_LoopField, "="))
m[SubStr(A_LoopField, 1, p - 1)] := SubStr(A_LoopField, p + 1)
}
return m
}
SettingsOptionText() {
s := ""
for k, v in SettingsIniSection("Option")
s .= k " = " IniTextDecode(v) "`n"
return s
}
SettingsDefault(section) {
switch section {
case "제품매핑":
rows := []
for line in StrSplit("
(
            TV|TV|1|1
            건조기|의류건조기|1|1
            공기청정기|공기청정기|1|1
            김치냉장고|김치냉장고|1|1
            무선청소기|청소기|1|1
            복합로봇청소기|청소기|1|2
            상냉장|냉장고|2|1
            스탠바이미|TV|1|7
            안마의자|안마의자|1|1
            얼음정수기냉장고|냉장고|2|3
            워시타워(세탁기)|워시타워|1|1
            전기레인지|전기레인지|1|1
            정수기|정수기|1|1
            통돌이|세탁기|1|2
            광파오븐|광파오븐|1|1
            스탠드에어컨(2in1)|에어컨|2|1
            일반냉장고|냉장고|2|4
            스타일러|스타일러|1|2
            양문형|냉장고|2|1
            벽걸이에어컨|에어컨|2|3
            제습기|제습/가습기|1|1
            가습기|제습/가습기|1|2
            워시콤보|세탁기|1|1
            바스에어시스템|환기시스템|1|1
            세탁기(드럼스팀)|세탁기|1|1
            스탠드에어컨(싱글)|에어컨|2|2
            상업용스탠드에어컨|에어컨|1|3
            워시타워컴팩트|워시타워|1|1
            식기세척기|식기세척기|1|1
            미니워시|세탁기|1|3
            노트북|노트북|1|1
            )", "`n", "`r")
rows.Push(StrSplit(line, "|"))
return rows
case "증상목록":
return [["계약 관련", "계약 관련"], ["결제 방법", "결제 방법"], ["케어십 해지", "케어십 해지"]
, ["계약 해지/반환", "계약 해지/반환"], ["명의 변경/상이", "명의 변경"]]
case "이력셋":
return [["[효성] {계약번호}", "[효성] {계약번호}"]
, ["[효성] 납부정보 변경", "[효성] {계약번호}`n문의내용 : 납부정보 변경`n처리내용 : 변경 완료"]
, ["[효성] 케어십 해지", "[효성] {계약번호}`n문의내용 : 케어십 해지`n처리내용 : 해지 완료"]
, ["★[구독 미완료 양식] (해지)", "★[구독 미완료 양식]`n① 계약자와 관계 (본인 여부) : 본인`n② 계약정보 확인 여부 : Y`n③ 연락처 : 전1`n④ 계약유형 : 구독`n⑤ 업무유형 : 구독해지`n⑥ 문의내용 : {계약번호} /"]]
case "발송문구":
body := "
(
            LG전자 고객센터 {상담사}입니다.

            고객님, 어렵게 연락 주시고도 좋은 말씀해 주셔서 제가 상담을 잘 마칠 수 있었습니다. 어렵게 연결 되었던 만큼, 상담이 도움이 되었길 바랍니다.

            언제든 연락 주시면 늘 최선을 다해 상담 하겠습니다. 언제나 기분 좋은 일들만 가득하시길 바라겠습니다. 감사합니다.

            ※ 가전구독 결제 및 계약 정보 확인/변경은 LGE.COM 앱 또는 홈페이지에서 간편하게 이용하실 수 있습니다.
            ▶ LG전자 가전구독 홈페이지 바로가기 ☞ https://www.lge.co.kr/care-solutions
            ▶ ① 결제정보 변경 (로그인→마이페이지 [구독관리]→계약현황 하단 [납부방법 변경]) *계약자 명의 결제 수단만 변경가능 ② 멤버십포인트 요금 차감신청 (로그인→마이페이지 [구독관리]→계약현황 하단 [멤버십포인트]) ③ 정기방문/자가관리 일정 (로그인→마이페이지 [구독관리]→[방문일정/예약])
            ▶ LG전자 고객센터: 1544-7777 (ARS `"구독`" 선택)
            )"
return { title: "[LG전자] 고객님, 안녕하세요.", body: body }
}
return ""
}
ProductRowsParse(rows) {
result := Map(), warnings := []
for r in rows {
k := Trim(r.Length >= 1 ? r[1] : "")
if (k == "") {
warnings.Push(A_Index "번째 줄: 제품군 이름이 비어 있어 무시했습니다")
continue
}
mid := (r.Length >= 2 && Trim(r[2]) != "") ? Trim(r[2]) : k
if (result.Has(k))
warnings.Push(A_Index "번째 줄: 제품군 '" k "'이(가) 중복되어 아래쪽 값을 사용합니다")
result[k] := { mid: mid, midIndex: ToIndex(r.Length >= 3 ? Trim(r[3]) : "", 1), subIndex: ToIndex(r.Length >= 4 ? Trim(r[4]) : "", 1) }
}
if (result.Count == 0)
warnings.Push("제품매핑이 비어 있습니다 (설정 창 제품매핑 탭에서 넣을 때까지 F2는 세일즈포스 입력 전에 멈춥니다)")
return { data: result, warnings: warnings }
}
ApplyProductMap(data) {
global ProductMap
ProductMap := data
RefreshScreenLabels()
return true
}
SymptomRowsParse(rows) {
parsed := [], warnings := []
for r in rows {
name := Trim(r.Length >= 1 ? r[1] : ""), kw := Trim(r.Length >= 2 ? r[2] : "")
if (name == "") {
warnings.Push(A_Index "번째 줄: 팝업 이름이 비어 있어 무시했습니다")
continue
}
parsed.Push({ name: name, keyword: (kw != "" ? kw : name) })
}
if (parsed.Length == 0) {
warnings.Push("증상 목록이 비어 있어 기본 목록을 씁니다")
for r in SettingsDefault("증상목록")
parsed.Push({ name: r[1], keyword: r[2] })
} else if (parsed.Length > 11)
warnings.Push("증상이 " parsed.Length "개입니다. 팝업에는 F1~F11 (11개)까지만 표시됩니다")
return { data: parsed, warnings: warnings }
}
ApplySymptomList(data) {
global SymptomList
if (data.Length == 0)
return false
SymptomList := data
RefreshScreenLabels()
return true
}
HistoryRowsParse(rows) {
result := Map(), warnings := []
for r in rows {
if (A_Index > 12) {
warnings.Push("이력셋이 " rows.Length "개입니다. F4 팝업에는 F1~F12 (12개)까지만 들어갑니다")
break
}
key := "F" A_Index
title := Trim(r.Length >= 1 ? r[1] : ""), body := Trim(r.Length >= 2 ? r[2] : "", "`r`n")
if (title == "")
title := "항목 " key
result[key] := { title: title, body: (body == "" ? title : body) }
}
return { data: result, warnings: warnings }
}
ApplyHistoryTemplates(data) {
global HistoryTemplates
HistoryTemplates := data
return true
}
SendTextParse(d) {
warnings := []
title := Trim(d.HasOwnProp("title") ? d.title : ""), body := Trim(StrReplace(d.HasOwnProp("body") ? d.body : "", "`r`n", "`n"), "`n")
if (title == "") {
warnings.Push("발송문구 제목이 비어 있어 기본 제목을 씁니다")
title := SettingsDefault("발송문구").title
}
if (Trim(body, " `t`n") == "") {
warnings.Push("발송문구 내용이 비어 있어 기본 내용을 씁니다")
body := SettingsDefault("발송문구").body
}
return { data: { title: title, body: body }, warnings: warnings }
}
ApplySendMessage(d) {
global SendTitleText, SendContentText
SendTitleText := d.title
SendContentText := d.body
return true
}
OptionSpecs() {
static specs := 0
if IsObject(specs)
return specs
specs := [
{ key: "팝업투명도", kind: "num",   def: 178,         min: 120, max: 255 },
{ key: "팝업모니터", kind: "name",  def: "상담창",    maxLen: 10 },
{ key: "추천대기초", kind: "num",   def: 20,          min: 5,   max: 120 },
{ key: "로그",       kind: "onoff", def: true },
{ key: "로그보관일", kind: "num",   def: 14,          min: 1,   max: 365 },
{ key: "대기배율",   kind: "dec",   def: 1.0,         min: 0.5, max: 3.0 },
{ key: "재확인초",   kind: "num",   def: 10,          min: 3,   max: 30 },
{ key: "CSMS조회",   kind: "onoff", def: true },
{ key: "처리결과",   kind: "name",  def: "기타_기타", maxLen: 30 },
{ key: "단계기록",   kind: "onoff", def: true },
{ key: "같은키간격", kind: "num",   def: 150,         min: 0,   max: 2000 },
{ key: "상담사",     kind: "name",  def: "",          maxLen: 20 },
{ key: "납부방법줄", kind: "text",  def: "{제품군} 납부방법 변경 완료 하였습니다." },
{ key: "재통화문구", kind: "name",  def: "[재통화] {오늘} 고객요청", maxLen: 60 },
{ key: "통화끝알림음", kind: "onoff", def: true },
{ key: "통화끝소리", kind: "name",  def: "Speech Off.wav", maxLen: 80 } ]
for g in StageSpecs()
if (g.key != "CSMS조회")
specs.Push({ key: g.key, kind: "onoff", def: true })
for id in KeyIds() {
a := KeyAct(id)
specs.Push({ key: a.opt, kind: "key", def: a.def, act: id })
}
return specs
}
ParseOptions(text) {
data := Map(), warnings := []
lookup := Map(), lookup.CaseSense := "Off"
keyList := ""
for s in OptionSpecs() {
lookup[s.key] := s
if (s.kind != "key" && SubStr(s.key, 1, 3) != "구간_")
keyList .= (keyList != "" ? ", " : "") s.key
}
keyList .= ", 키_…(단축키), 구간_…(구간)"
Short(str) => (StrLen(str) > 20) ? SubStr(str, 1, 20) "…" : str
lineNo := 0
Loop Parse, text, "`n", "`r" {
lineNo++
line := Trim(A_LoopField)
if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
continue
if !(eqPos := InStr(line, "=")) {
warnings.Push(lineNo "번째 줄: '키 = 값' 형식이 아니어서 무시했습니다")
continue
}
k := RegExReplace(Trim(SubStr(line, 1, eqPos - 1)), "\s+")
v := Trim(SubStr(line, eqPos + 1))
if !lookup.Has(k) {
warnings.Push(lineNo "번째 줄: 알 수 없는 옵션 '" Short(k) "'은(는) 무시했습니다 (쓸 수 있는 키: " keyList ")")
continue
}
s := lookup[k]
if data.Has(s.key)
warnings.Push(lineNo "번째 줄: " s.key " 줄이 중복되어 아래쪽 값을 사용합니다")
switch s.kind {
case "num":
if !RegExMatch(v, "^[+-]?\d+$") {
warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'이(가) 정수가 아니어서 기본값 " s.def "을(를) 씁니다")
data[s.key] := s.def
continue
}
n := (StrLen(LTrim(v, "+-")) > 9) ? ((SubStr(v, 1, 1) == "-") ? s.min - 1 : s.max + 1) : Integer(v)
if (n < s.min || n > s.max) {
warnings.Push(lineNo "번째 줄: " s.key " " Short(v) "은(는) 범위(" s.min "~" s.max ") 밖이라 기본값 " s.def "을(를) 씁니다")
n := s.def
}
data[s.key] := n
case "dec":
if !RegExMatch(v, "^\d{1,2}(\.\d{1,2})?$") {
warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'이(가) 숫자(예: 1.5)가 아니어서 기본값 " s.def "을(를) 씁니다")
data[s.key] := s.def
continue
}
n := Float(v)
if (n < s.min || n > s.max) {
warnings.Push(lineNo "번째 줄: " s.key " " Short(v) "은(는) 범위(" s.min "~" s.max ") 밖이라 기본값 " s.def "을(를) 씁니다")
n := s.def
}
data[s.key] := n
case "key":
if KeySpecOk(s.act, v)
data[s.key] := v
else {
warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) 고를 수 없는 키라 기본값 " KeyLabel(s.def) "을(를) 씁니다")
data[s.key] := s.def
}
case "text":
data[s.key] := (v != "") ? v : s.def
case "name":
if (StrLen(v) > s.maxLen) {
warnings.Push(lineNo "번째 줄: " s.key " 값이 " s.maxLen "자를 넘어 기본값 " ((s.def != "") ? s.def : "(빈칸)") "을(를) 씁니다")
data[s.key] := s.def
} else
data[s.key] := v
case "onoff":
if RegExMatch(v, "i)^(켜기|켬|켜짐|on|1|true)$")
data[s.key] := true
else if RegExMatch(v, "i)^(끄기|끔|꺼짐|off|0|false)$")
data[s.key] := false
else {
warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) '켜기'·'끄기'가 아니어서 기본값 " (s.def ? "켜기" : "끄기") "를 씁니다")
data[s.key] := s.def
}
}
}
return { data: data, warnings: warnings }
}
OptionValue(data, key) {
if data.Has(key)
return data[key]
for s in OptionSpecs() {
if (s.key = key)
return s.def
}
return ""
}
StageSpecs() {
static specs := 0
if IsObject(specs)
return specs
specs := [
{ id: "F1콜대기",   act: "F1", name: "업무예약·콜대기 누르기",           key: "구간_F1_콜대기",   par: "" },
{ id: "F1읽기",     act: "F1", name: "세일즈포스 고객정보 읽기",         key: "구간_F1_고객정보", par: "" },
{ id: "F1CSMS",     act: "F1", name: "CSMS 전화번호 조회 (계약자)",      key: "CSMS조회",         par: "F1읽기" },
{ id: "F1실사용자", act: "F1", name: "결과 없으면 실사용자로 다시 조회", key: "구간_F1_실사용자", par: "F1CSMS" },
{ id: "F1청약",     act: "F1", name: "둘 다 없으면 청약 내역 조회",      key: "구간_F1_청약",     par: "F1실사용자" },
{ id: "F1고객줄",   act: "F1", name: "생년월일 있는 고객 줄 고르기",     key: "구간_F1_고객줄",   par: "F1CSMS" },
{ id: "F2읽기",     act: "F2", name: "계약번호·제품군 읽기",             key: "구간_F2_읽기",     par: "" },
{ id: "F2구독여부", act: "F2", name: "구독여부 'Y' 고르기",              key: "구간_F2_구독여부", par: "F2읽기" },
{ id: "F2계약번호", act: "F2", name: "구독계약번호 입력",                key: "구간_F2_계약번호", par: "F2구독여부" },
{ id: "F2제품",     act: "F2", name: "제품 검색·선택 (제품(중)·(소))",   key: "구간_F2_제품",     par: "F2읽기" },
{ id: "F2증상",     act: "F2", name: "증상 검색·선택 (증상 고르기 창)",       key: "구간_F2_증상",     par: "F2제품" },
{ id: "F2저장",     act: "F2", name: "[저장] 누르기",                    key: "구간_F2_저장",     par: "F2증상" },
{ id: "F2접기",     act: "F2", name: "검색 도구 접기",                   key: "구간_F2_접기",     par: "F2저장" },
{ id: "F2AI",       act: "F2", name: "AI 추천 누르기·추천 메뉴",         key: "구간_F2_AI추천",   par: "F2증상" },
{ id: "F3추천",     act: "F3", name: "추천 창 '적용' 누르기",            key: "구간_F3_추천적용", par: "" },
{ id: "F3처리결과", act: "F3", name: "처리결과 바꾸기 ([F3]·[F4])",      key: "구간_F3_처리결과", par: "" },
{ id: "F3입력",     act: "F3", name: "발송업무 제목·내용 입력",          key: "구간_F3_발송입력", par: "" },
{ id: "F3보내기",   act: "F3", name: "보내기 누르기 ([F3]·[F4])",        key: "구간_F3_보내기",   par: "F3입력" } ]
return specs
}
StageSpec(id) {
for s in StageSpecs()
if (s.id == id)
return s
throw ValueError("구간 표에 없는 id: " id)
}
StageOnIn(data, id) {
while (id != "") {
s := StageSpec(id)
if (data.Has(s.key) && !data[s.key])
return false
id := s.par
}
return true
}
StageOn(id) {
global OptCurrent
return StageOnIn(OptCurrent, id)
}
StageSkip(id, tail := "") {
s := StageSpec(id)
Log(s.act "   구간 꺼짐 - " s.name " 건너뜀" tail)
}
ApplyOptions(data) {
global RecommendWaitSec, LogEnabled, LogKeepDays
global WaitScale, StaleRecheckSec, CsmsLookupOn, F3ResultTarget, StepLogOn, OptCurrent, AgentName, PayLineText, RecallLine, SoftEndAlarmOn, SoftEndSound
static lastSummary := ""
OptCurrent := data
popupA := OptionValue(data, "팝업투명도")
recSec := OptionValue(data, "추천대기초")
keep   := OptionValue(data, "로그보관일")
logOn  := OptionValue(data, "로그")
PopupManager.Alpha := popupA
PopupManager.Monitor := Trim(OptionValue(data, "팝업모니터"))
RecommendWaitSec  := recSec
LogKeepDays       := keep
WaitScale         := OptionValue(data, "대기배율")
StaleRecheckSec   := OptionValue(data, "재확인초")
CsmsLookupOn      := OptionValue(data, "CSMS조회")
F3ResultTarget    := OptionValue(data, "처리결과")
StepLogOn         := OptionValue(data, "단계기록")
KeyQ.dupMs        := OptionValue(data, "같은키간격")
AgentName         := OptionValue(data, "상담사")
PayLineText       := OptionValue(data, "납부방법줄")
RecallLine        := OptionValue(data, "재통화문구")
SoftEndAlarmOn    := OptionValue(data, "통화끝알림음")
SoftEndSound      := Trim(OptionValue(data, "통화끝소리"))
kb := KeysFromOpt(data)
RefreshScreenLabels()
stOff := 0
for g in StageSpecs()
if (g.key != "CSMS조회" && data.Has(g.key) && !data[g.key])
stOff++
summary := "팝업투명도 " popupA " · 추천대기초 " recSec
. " · 로그 " (logOn ? "켜기" : "끄기") " · 로그보관일 " keep
. " · 대기배율 " WaitScale " · 재확인초 " StaleRecheckSec " · CSMS조회 " (CsmsLookupOn ? "켜기" : "끄기")
. " · 처리결과 " ((F3ResultTarget != "") ? F3ResultTarget : "(건너뜀)") " · 단계기록 " (StepLogOn ? "켜기" : "끄기")
. " · 같은키간격 " KeyQ.dupMs " · 상담사 " ((AgentName != "") ? StrLen(AgentName) "자" : "(빈칸)")
. " · 납부방법줄 " (data.Has("납부방법줄") ? "고침" : "기본")
. (data.Has("재통화문구") ? " · 재통화문구 " ((RecallLine != "") ? "고침" : "(빈칸)") : "")
. " · 통화끝알림음 " (SoftEndAlarmOn ? "켜기" : "끄기") " · 통화끝소리 " ((SoftEndSound != "") ? SoftEndSound : "(기본)")
. (KeysIsDefault(kb) ? "" : " · 단축키 바꿈")
. (stOff ? " · 구간 끔 " stOff "개" : "")
. ((PopupManager.Monitor != "주") ? " · 팝업모니터 " ((PopupManager.Monitor != "") ? PopupManager.Monitor : "(빈칸)") : "")
first   := (lastSummary == "")
changed := (summary != lastSummary) && (!first || data.Count > 0)
lastSummary := summary
if (changed && logOn)
LogEnabled := true
if (changed && (logOn || !first))
Log("CFG  [옵션] 적용: " summary)
LogEnabled := logOn
KeysApply(kb)
return true
}
SettingsMoveOldIni() {
global HudIniFile, OldHudIniFile
if (FileExist(HudIniFile) || !FileExist(OldHudIniFile))
return ""
moved := "", failed := ""
for sec in ["HUD", "Session", "Stop"] {
t := ""
try t := IniRead(OldHudIniFile, sec)
if (Trim(t, " `t`r`n") == "")
continue
try {
IniWrite(t, HudIniFile, sec)
moved .= (moved != "" ? "·" : "") sec
} catch
failed .= (failed != "" ? "·" : "") sec
}
dbg := ""
try dbg := IniRead(OldHudIniFile, "Debug", "Log", "")
if (Trim(dbg) == "0") {
try {
IniWrite("끄기", HudIniFile, "Option", "로그")
moved .= (moved != "" ? "·" : "") "Debug"
} catch
failed .= (failed != "" ? "·" : "") "Debug"
}
if (moved == "" && failed == "")
return ""
return "hud_config.ini -> HK_config.ini 옮겨 담음 (" ((moved != "") ? moved : "없음") ")" ((failed != "") ? " · 옮기지 못함 (" failed ")" : "") " - 옛 파일은 그대로 둠"
}
SettingsPlan(state) {
global HudAlphaDef, HudFontSize
ops := []
pairs := ""
for s in OptionSpecs() {
if !state.opt.Has(s.key)
continue
v := state.opt[s.key]
if OptSameAsDef(v, s)
continue
pairs .= (pairs != "" ? "`n" : "") s.key "=" IniTextEncode(OptOutText(v, s))
}
ops.Push((pairs == "") ? { what: "옵션", sec: "Option", del: true } : { what: "옵션", sec: "Option", pairs: pairs })
for sec in ["제품매핑", "증상목록", "이력셋"] {
info := SettingsSecInfo(sec)
p := SettingsRowsPairs(state.rows[sec], info.n)
ops.Push((p == SettingsRowsPairs(SettingsDefault(sec), info.n)) ? { what: sec, sec: info.ini, del: true } : { what: sec, sec: info.ini, pairs: p })
}
d := SettingsDefault("발송문구")
t := Trim(SettingsSendNorm(state.send.title)), b := SettingsSendNorm(state.send.body)
ops.Push((t == d.title && b == d.body) ? { what: "발송문구", sec: "Send", del: true } : { what: "발송문구", sec: "Send", pairs: "Title=" IniTextEncode(t) "`nBody=" IniTextEncode(b) })
h := state.hud
ops.Push({ what: "정보창", sec: "HUD", key: "Alpha",        val: (h.alpha == HudAlphaDef) ? "" : String(h.alpha) })
ops.Push({ what: "정보창", sec: "HUD", key: "FontSize",     val: (h.font == HudFontSize) ? "" : String(h.font) })
ops.Push({ what: "정보창", sec: "HUD", key: "WidthPct",     val: (h.pct == 100) ? "" : String(h.pct) })
ops.Push({ what: "정보창", sec: "HUD", key: "ClickThrough", val: h.ct ? "1" : "" })
ops.Push({ what: "정보창", sec: "HUD", key: "Pad",          val: (HudPadNorm(h.pad) == "아주좁게") ? "" : HudPadNorm(h.pad) })
return ops
}
SettingsRowsPairs(rows, n) {
s := "N=" rows.Length
for r in rows {
f := []
Loop n {
v := (A_Index <= r.Length) ? String(r[A_Index]) : ""
v := StrReplace(v, "`r`n", "`n")
f.Push((n == 2 && A_Index == 2) ? Trim(v, "`n") : Trim(v))
}
s .= "`n" A_Index "=" IniFieldsPack(f)
}
return s
}
SettingsSendNorm(s) => Trim(StrReplace(String(s), "`r`n", "`n"), "`n")
OptSameAsDef(v, s) {
switch s.kind {
case "num":   return (RegExMatch(Trim(v), "^\d+$") && Integer(Trim(v)) == s.def) ? true : false
case "dec":   return (RegExMatch(Trim(v), "^\d+(\.\d+)?$") && Abs(Float(Trim(v)) - s.def) < 0.0001) ? true : false
case "onoff": return ((v ? true : false) == (s.def ? true : false))
case "text":  return (Trim(v) == "" || Trim(v) == s.def)
default:      return (Trim(v) == s.def)
}
}
OptOutText(v, s) {
switch s.kind {
case "onoff": return v ? "켜기" : "끄기"
case "num":   return RegExMatch(Trim(v), "^\d+$") ? String(Integer(Trim(v))) : Trim(v)
default:      return Trim(v)
}
}
SettingsWrite(ops) {
global HudIniFile
bad := []
for op in ops {
try {
if op.HasOwnProp("key") {
if (op.val == "") {
if FileExist(HudIniFile)
IniDelete(HudIniFile, op.sec, op.key)
} else
IniWrite(op.val, HudIniFile, op.sec, op.key)
} else if op.HasOwnProp("del") {
if FileExist(HudIniFile)
IniDelete(HudIniFile, op.sec)
} else
IniWrite(op.pairs, HudIniFile, op.sec)
}
if (!SettingsOpDone(op) && !SettingsHas(bad, op.what))
bad.Push(op.what)
}
return bad
}
SettingsOpDone(op) {
static none := Chr(1)
if op.HasOwnProp("key") {
v := SettingsIniKey(op.sec, op.key, none)
return (op.val == "") ? (v == none) : (v == op.val)
}
if op.HasOwnProp("del") {
if (op.sec == "Option")
return (SettingsIniSection("Option").Count == 0)
for k in ((op.sec == "Send") ? ["Title", "Body"] : ["N"])
if (SettingsIniKey(op.sec, k, none) != none)
return false
return true
}
Loop Parse, op.pairs, "`n" {
if !(p := InStr(A_LoopField, "="))
continue
if (SettingsIniKey(op.sec, SubStr(A_LoopField, 1, p - 1), none) !== SubStr(A_LoopField, p + 1))
return false
}
return true
}
SettingsHas(arr, v) {
for x in arr
if (x == v)
return true
return false
}
ApplyTemplateVars(body) {
global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber
static tagMap := Map(
"{계약번호}", "contract", "{contract}", "contract",
"{제품군}",   "product",  "{product}",  "product",
"{고객명}",   "name",     "{이름}",     "name",
"{전화번호}", "phone",    "{인입번호}", "phone")
vals := Map("contract", CurrentContractNo, "product", CurrentProductGroup
, "name", CurrentCustomerName,   "phone",   CurrentPhoneNumber)
for tag, key in tagMap
body := StrReplace(body, tag, vals[key])
for tag in ["{엔터}", "{줄바꿈}", "{enter}", "\n"]
body := StrReplace(body, tag, "`n")
return body
}
GetTemplate(key) {
global HistoryTemplates
keyStr := StrUpper(String(key))
return HistoryTemplates.Has(keyStr) ? ApplyTemplateVars(HistoryTemplates[keyStr].body) : ""
}
GetProductInfo(rawName) {
global ProductMap
rawName := Trim(rawName)
if (rawName != "" && ProductMap.Has(rawName))
return ProductMap[rawName]
return { mid: rawName, midIndex: 1, subIndex: 1, unmapped: true }
}
ProductCellLooksWrong(val) {
val := Trim(val, " `t`r`n")
if (val == "")
return false
info := GetProductInfo(val)
return (info.HasOwnProp("unmapped") && info.unmapped && RegExMatch(val, "^[\d０-９\s\-./:,%₩￦]+$")) ? true : false
}
class PopupManager {
static ActiveId   := ""
static ActiveGui  := ""
static KeyMap     := Map()
static OnCancel   := ""
static HeldKeys   := Map()
static BusyCount  := 0
static ActionKey  := ""
static Recall     := false
static Alpha      := 178
static Monitor    := "상담창"
static IsOpen => (this.ActiveId != "" && this.ActiveGui != "")
static Busy => (this.BusyCount > 0)
static IsActive(id) => (this.IsOpen && this.ActiveId == id)
static Show(config) {
id := config.HasOwnProp("id") ? config.id : "popup"
prevCancel := this.IsOpen ? this.OnCancel : ""
this.Close()
width     := config.HasOwnProp("width")      ? config.width      : 380
title      := config.HasOwnProp("title")      ? config.title      : "Menu"
header     := config.HasOwnProp("header")     ? config.header     : ""
noActivate := config.HasOwnProp("noActivate") ? config.noActivate : true
posOpt     := config.HasOwnProp("posOpt")     ? config.posOpt     : "Center"
footer     := config.HasOwnProp("footer")     ? config.footer     : "[Esc] 취소 / 닫기"
opt := "+AlwaysOnTop -Caption +Border +ToolWindow +E0x20" (noActivate ? " +E0x08000000" : "")
g := Gui(opt, title)
g.OnEvent("Close", (gObj, *) => PopupManager.OnGuiClose(gObj))
g.BackColor := "1E1E1E"
g.SetFont("s11 bold cWhite", "Malgun Gothic")
g.Add("Text", "x15 y12 w" (width - 30) " c4FC3F7 Center", header)
g.SetFont("s10 norm cWhite", "Malgun Gothic")
this.ActiveId   := id
this.ActiveGui  := g
this.KeyMap     := Map()
this.OnCancel   := config.HasOwnProp("onCancel") ? config.onCancel : ""
this.Recall     := config.HasOwnProp("recall") ? !!config.recall : false
this.HeldKeys := Map()
Loop 12 {
if GetKeyState(KeyBase(KeyPopPhys(A_Index)), "P")
this.HeldKeys["F" A_Index] := true
}
if (this.HeldKeys.Count)
SetTimer(PopupHeldKeysTick, 30)
curY := 42
footer := KeyText(footer)
if (config.HasOwnProp("rows")) {
for row in config.rows {
if (row.HasOwnProp("gap")) {
curY += row.gap
continue
}
fontOpt := row.HasOwnProp("fontOpt") ? row.fontOpt : "s10 norm"
color   := row.HasOwnProp("color")   ? row.color   : "White"
align   := row.HasOwnProp("align")   ? (" " row.align) : ""
stepY   := row.HasOwnProp("stepY")   ? row.stepY   : 28
g.SetFont(fontOpt " c" color, "Malgun Gothic")
rowText := row.text
if (RegExMatch(rowText, "^\[F(\d{1,2})\]", &rk) && Integer(rk[1]) >= 1 && Integer(rk[1]) <= 12)
rowText := "[" KeyPopLab(Integer(rk[1])) "]" SubStr(rowText, rk.Len + 1)
g.Add("Text", "x20 y" curY " w" (width - 40) align, rowText)
g.SetFont("s10 norm cWhite", "Malgun Gothic")
curY += stepY
if (row.HasOwnProp("key") && row.key != "" && row.HasOwnProp("action"))
this.KeyMap[StrUpper(String(row.key))] := row.action
}
}
g.SetFont("s9 c888888", "Malgun Gothic")
g.Add("Text", "x15 y" (curY + 6) " w" (width - 30) " Center", footer)
mon := config.HasOwnProp("posOpt") ? 0 : PopupMonWork(this.Monitor)
if IsObject(mon) {
g.Show("Hide w" width " h" (curY + 36))
pos := ""
try {
WinGetPos(, , &pw, &ph, g.Hwnd)
pos := SettingsWinPos(pw, ph, mon[1], mon[2], mon[3], mon[4])
}
g.Show((IsObject(pos) ? "x" pos[1] " y" pos[2] : "Center") (noActivate ? " NA" : ""))
} else
g.Show("w" width " h" (curY + 36) (noActivate ? " NA" : "") " " posOpt)
try WinSetTransparent(this.Alpha, g)
if (prevCancel != "")
prevCancel()
}
static Close() {
g := this.ActiveGui
this.ActiveId   := ""
this.ActiveGui  := ""
this.KeyMap     := Map()
this.OnCancel   := ""
this.HeldKeys   := Map()
this.Recall     := false
if (g != "") {
try g.Destroy()
}
}
static OnGuiClose(gObj) {
if (this.ActiveGui == gObj)
this.Cancel()
else
try gObj.Destroy()
return true
}
static HandleKey(k, fed := false) {
if (!this.IsOpen)
return false
keyStr := KeyPopSlot(String(k))
if (keyStr == "")
return false
if (!fed && this.HeldKeys.Has(keyStr))
return true
if (this.KeyMap.Has(keyStr)) {
fn := this.KeyMap[keyStr]
this.Close()
this.BusyCount += 1
prevKey := this.ActionKey, this.ActionKey := keyStr
try fn()
finally {
if GetKeyState(KeyBase(k), "P")
KeyQueueHeld(KeyBase(k), "q", k)
this.BusyCount -= 1
this.ActionKey := prevKey
}
return true
}
return false
}
static Cancel() {
if (!this.IsOpen)
return
cancelFn := this.OnCancel
this.Close()
if (cancelFn != "")
cancelFn()
}
}
PopupHeldKeysTick() {
held := PopupManager.HeldKeys
for k in held.Clone()
if !GetKeyState(KeyBase(KeyPopPhys(SubStr(k, 2))), "P")
held.Delete(k)
if (!held.Count)
SetTimer(PopupHeldKeysTick, 0)
}
ShowHistoryMenu(recall := false) {
global PrevHwnd, HistoryTemplates, IsMacroRunning, IsConfirming
global CurrentContractNo, CurrentProductGroup
if (IsMacroRunning || IsConfirming)
return
StopRecommendWatcher()
PrevHwnd := ActiveWorkWin()
contract := CurrentContractNo   != "" ? CurrentContractNo   : "(계약번호)"
product  := CurrentProductGroup != "" ? CurrentProductGroup : "(제품군)"
FormatTitle(t) {
t := StrReplace(t, "{계약번호}", contract)
t := StrReplace(t, "{contract}", contract)
t := StrReplace(t, "{제품군}",   product)
t := StrReplace(t, "{product}",  product)
return t
}
rows := []
Loop 12 {
k := "F" A_Index
if !HistoryTemplates.Has(k)
continue
rows.Push({ key: k, text: "[" k "]  " FormatTitle(HistoryTemplates[k].title), action: BindAction(PasteHistoryTemplateKey, k, recall) })
}
if (!rows.Length)
rows.Push({ text: KeyText("이력셋이 없습니다 (물결(~) 메뉴 [F9] 설정 → 이력셋 탭에서 넣기)"), fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 })
PopupManager.Show({
id: "history",
title: "이력셋",
header: recall ? "=== 📋 이력셋 (재통화) ===" : "=== 📋 이력셋 고르기 ===",
width: 380,
footer: "[Esc] 닫기",
rows: rows,
recall: recall
})
}
PasteHistoryTemplateKey(keyStr, recall := false) {
global RecallLine
text := GetTemplate(keyStr)
if (text == "")
return
if (!recall) {
PasteToWorkWindow(text, "이력셋")
return
}
full := RecallPasteText(RecallLine, text)
lineN := (full == text) ? 0 : StrLen(full) - StrLen(text) - 1
PasteToWorkWindow(full, "이력셋", "", "Shift+F4로", "HIST 재통화 " KeyLabel(KeyTbl.bind["SF4"]) " - 문구 " lineN "자 + 이력셋 " StrLen(text) "자")
}
RecallPasteText(line, body, ts := "") {
if (Trim(line) == "")
return body
return StrReplace(line, "{오늘}", FormatTime(ts, "MM/dd")) "`n" body
}
ShowTildeMenu() {
global PrevHwnd, IsMacroRunning, IsConfirming
if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
return
PrevHwnd := ActiveWorkWin()
PopupManager.Show({
id: "tilde",
title: "상담 값 붙여넣기",
header: "=== 📌 상담 값 붙여넣기 ===",
width: 400,
footer: "[F1 ~ F9] 선택   |   [Esc] 닫기",
rows: TildeMenuRows()
})
}
TildeMenuItems() {
static items := [["F1", "name", "인입 이름"], ["F2", "phone", "전화번호"], ["F3", "csms", "CSMS 이름"], ["F4", "csmsPhone", "계약자 전화번호"]
, ["F5", "birth", "생년월일"], ["F6", "contract", "계약번호"], ["F7", "addr", "주소"]]
return items
}
TildeMenuRows() {
rows := []
for it in TildeMenuItems() {
v := SessionVarText(it[2])
lbl := (it[2] == "birth" && (bv := HudBirthView(v)) && bv.name == "사업자번호") ? "사업자번호" : it[3]
if (v != "")
rows.Push({ key: it[1], text: "[" it[1] "]  " lbl " : " StrReplace(FitOneLine(v, 18), "&", "&&"), stepY: 26, action: BindAction(VarPick, it[2]) })
else
rows.Push({ text: "[" it[1] "]  " lbl " : -", color: "666666", stepY: 26 })
}
rows.Push({ gap: 6 })
rows.Push({ key: "F8", text: "[F8]  🧹 고객 정보 지우기 (다음 고객 준비)", color: "FF8A80", stepY: 28, action: BindAction(VarPick, "reset") })
rows.Push({ key: "F9", text: "[F9]  ⚙ 설정 (정보창·문구·제품매핑 등)", color: "90CAF9", stepY: 28, action: (*) => SetTimer(SettingsFromMenu, -30) })
return rows
}
SessionVarText(which) {
global CurrentCustomerName, CurrentPhoneNumber, CurrentCsmsName, CurrentBirthDate, CurrentContractNo, CurrentCsmsAddr, CurrentCsmsPhone
switch which {
case "name":     return CurrentCustomerName
case "phone":    return CurrentPhoneNumber
case "csms":     return CurrentCsmsName
case "csmsPhone": return CurrentCsmsPhone
case "birth":    return CurrentBirthDate
case "contract": return CurrentContractNo
case "addr":     return CurrentCsmsAddr
}
return ""
}
SessionVarLabel(which) {
for it in TildeMenuItems()
if (it[2] == which)
return it[3]
return which
}
VarPick(which) {
if (which == "reset") {
ResetSessionVariables()
Tip("✅ 고객 정보 모두 지움", 2000)
WaitSelectKeysUpAbsorb("변수삭제")
return
}
text := SessionVarText(which)
if (text == "") {
Tip("⚠️ 붙여 넣을 값이 없음", 1500, , false)
WaitSelectKeysUpAbsorb("빈 변수 안내")
return
}
PasteToWorkWindow(text, "변수", SessionVarLabel(which))
}
WaitSelectKeysUpAbsorb(name) {
if !CanStartMacro(true)
return
BeginMacro(name)
try {
WaitSelectKeysUp()
} finally {
EndMacro("완료")
}
}
ShowSendOptionMenu() {
global AgentName
prod := Trim(SendProdText())
prodPreview := StrReplace(FitOneLine(StrReplace(SendPayLine(FitOneLine(prod, 7)), "{상담사}", AgentName), 26), "&", "&&")
rows := [{ text: "납부방법 줄: " prodPreview, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 }]
for t in SendProdRows(prod)
rows.Push({ text: StrReplace(t, "&", "&&"), fontOpt: "s9 norm", color: "AAAAAA", stepY: 22 })
rows.Push({ key: "F1", text: "[F1]  납부방법 줄 없이 (글만 넣기)",   color: "4FC3F7", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, false) })
rows.Push({ key: "F2", text: "[F2]  납부방법 줄 넣기 (글만 넣기)",   color: "81C784", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, false) })
rows.Push({ key: "F3", text: "[F3]  줄 없이 + 보내기·고객 정보 지우기",   color: "FFAB91", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, true, true) })
rows.Push({ key: "F4", text: "[F4]  줄 넣기 + 보내기·고객 정보 지우기",   color: "FF8A80", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, true, true) })
PopupManager.Show({
id: "sendopt",
title: "발송 문구 선택",
header: KeyText("=== 📨 발송 문구 선택 (F3) ==="),
width: 380,
footer: "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기",
onCancel: (*) => Tip("❌ [F3] 취소", 1000),
rows: rows
})
}
SendProdRows(prod, n := 26, maxRows := 3) {
parts := []
for p in StrSplit(prod, ",")
if ((p := Trim(p)) != "")
parts.Push(p)
if !parts.Length
return ["제품군: 없음 (납부방법 줄에서 빠짐)"]
rows := [], cur := "제품군 " parts.Length "개: ", have := 0
for i, p in parts {
lim := (rows.Length + 1 >= maxRows) ? n - 5 : n
if (have && StrLen(cur ", " p) > lim) {
if (rows.Length + 1 >= maxRows)
return (rows.Push(FitOneLine(cur, n) " 외 " (parts.Length - i + 1) "개"), rows)
rows.Push(FitOneLine(cur ",", n + 1)), cur := p, have := 1
continue
}
cur .= (have ? ", " : "") p, have++
}
rows.Push(FitOneLine(cur, n))
return rows
}
ShowSymptomMenu() {
global SymptomList, Step3Context
rows := SymptomMenuInfoRows(Step3Context)
maxItems := Min(SymptomList.Length, 11)
Loop maxItems {
i := A_Index
s := SymptomList[i]
dispKey := "F" i
rows.Push({
key: dispKey,
text: "[" dispKey "]  " s.name,
action: BindAction(SelectSymptom, i)
})
}
PopupManager.Show({
id: "symptom",
title: "증상 선택",
header: "=== 📋 증상 / 처리유형 선택 ===",
width: 360,
noActivate: false,
footer: "[F1 ~ F" maxItems "] 선택   |   [Esc] 취소 / 닫기",
onCancel: SymptomMenuCancel,
rows: rows
})
}
SymptomMenuCancel(*) {
global Step3Context
RestoreStep3Clipboard()
Step3Context := {}
Log("F2   증상 선택 취소")
Tip("❌ [F2] 증상 고르기 취소 - 증상·[저장]은 직접 해 주세요", 3000)
}
SymptomMenuInfoRows(ctx) {
rows := []
if !IsObject(ctx)
return rows
if (ctx.HasOwnProp("sympFirst") && ctx.sympFirst) {
sv := ctx.HasOwnProp("sympVal") ? Trim(ctx.sympVal, " `t`r`n") : ""
if (sv != "")
rows.Push({ text: "지금 저장된 증상: " StrReplace(FitOneLine(sv, 15), "&", "&&"), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 }, { gap: 6 })
return rows
}
midName := ctx.HasOwnProp("midName") ? Trim(ctx.midName) : ""
subName := ctx.HasOwnProp("subName") ? Trim(ctx.subName) : ""
static unsure := " (골랐는지 확인 못 함)"
midUnsure := (ctx.HasOwnProp("midSt") && ctx.midSt != 1)
subUnsure := (ctx.HasOwnProp("subSt") && ctx.subSt != 1)
if (midName != "")
rows.Push({ text: "(중) " StrReplace(FitOneLine(midName, midUnsure ? 12 : 22), "&", "&&") (midUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
if (subName != "")
rows.Push({ text: "(소) " StrReplace(FitOneLine(subName, subUnsure ? 12 : 22), "&", "&&") (subUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
if (rows.Length)
rows.Push({ gap: 6 })
return rows
}
SelectSymptom(num) {
global SymptomList, IsMacroRunning, IsConfirming
if (num < 1 || num > SymptomList.Length)
return
if (IsMacroRunning || IsConfirming) {
Log("F2   증상 고른 순간 다른 작업 중 -> 2부 시작 안 함 (F2 다시)")
Tip("⚠️ [F2] 다른 작업 중 - 끝나면 F2를 다시 눌러 주세요", 3000, , false)
return
}
ProcessStep3_Part2_Symptom(SymptomList[num], num)
}
PasteToWorkWindow(text, what, item := "", again := "", note := "") {
global PrevHwnd, Step4ClipBakText, Step4ClipBakAll
if !CanStartMacro()
return
BeginMacro(what " 붙여넣기")
if (item != "")
Log("VAR  붙일 값: " item " (" StrLen(text) "자)")
if (note != "")
Log(note)
runResult := ""
againKey := (again != "") ? again : (what == "변수") ? "물결 키 메뉴로" : "F4로"
try {
Step4ClipBakText := A_Clipboard
Step4ClipBakAll  := ClipboardAll()
A_Clipboard := text
ClipWait(0.8)
clipTick := A_TickCount
switched := false
if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
Sleep(80)
ActivateWin(PrevHwnd, 1)
switched := true
}
ReleaseModifiers(50, true)
Sleep(Max(0, 100 - (A_TickCount - clipTick)))
if (switched)
WaitWorkFocus(PrevHwnd)
if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
fg := ""
try fg := WinGetProcessName("A")
StopWorkPaste("붙일 창 확인", "붙일 창이 앞에 없음(앞에 온 창 " (fg != "" ? fg : "모름") ")", "", "붙일 칸을 누른 뒤 " againKey " 다시 해 주세요")
return
}
res := PasteAndConfirm(text, 350)
if (res == 0) {
StopWorkPaste("붙여넣기 확인", "붙여 넣었는지 확인하지 못함", "붙여넣기(Ctrl+V)는 눌렀습니다"
, "칸에 이미 들어갔는지 먼저 봐 주세요 (안 들어갔으면 칸을 누른 뒤 " againKey " 다시)")
return
}
runResult := "완료"
RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText)
WaitSelectKeysUp()
} finally {
Step4ClipBakText := "", Step4ClipBakAll := ""
EndMacro(runResult)
}
}
StopWorkPaste(step, reason, done, todo) {
global Step4ClipBakText, Step4ClipBakAll, PrevHwnd
if !SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText) {
Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
todo .= " / 복사해 둔 글을 되돌리지 못함 - 붙여넣기 전에 확인해 주세요"
}
Step4ClipBakText := "", Step4ClipBakAll := ""
WaitSelectKeysUp()
StopMacro(reason, { step: step, done: done, todo: todo, els: { hwnd: PrevHwnd, focus: true } })
}
WaitWorkFocus(hwnd) {
proc := ""
try proc := WinGetProcessName("ahk_id " hwnd)
if IsBrowserExe(proc)
ready := ChromeEditFocused
else if (proc = "notepad.exe")
ready := () => NotepadBodyFocused(hwnd)
else {
Sleep(150)
return -1
}
t0 := A_TickCount
if WaitUntil(ready, WaitMs(1000), 30, 1)
return 1
Log("PASTE 창을 바꾼 뒤 커서 칸 확인 안 됨 (" (A_TickCount - t0) "ms, " (IsBrowserExe(proc) ? "크롬" : "메모장") ") -> 그대로 진행")
return 0
}
ChromeEditFocused() {
n := "", v := "", ct := 0
return (UIAHelper.GetFocused(&n, &v, false, &ct) && ct == 50004) ? 1 : 0
}
NotepadBodyFocused(hwnd) {
try return RegExMatch(WinGetClass("ahk_id " ControlGetFocus("ahk_id " hwnd)), "^(RichEditD2DPT|Edit)") ? 1 : 0
return 0
}
class UiCol {
static HudClickBar  := "9575CD"
static HudPrevLabel := "FFD54F"
static QTipText     := "FFD54F"
static HudPrevValue := "7A8089"
static HudBg        := "16181B"
static HudLabel     := "86A9C1"
static HudSep       := "5F656E"
static HudEmpty     := "7A8089"
static HudNameRed   := "FF6B6B"
static HudNameBiz   := "81D4FA"
static StLine       := "2C3137"
static StText       := "E6E8EB"
static StDim        := "8A9099"
static StCall       := "80CBC4"
static StRun        := "4FC3F7"
static StWarn       := "FFD740"
static StOk         := "69F0AE"
static StEnd        := "9E9E9E"
static StInfo       := "90A4AE"
static SetHint      := "555555"
static SetErr       := "D32F2F"
static SetRegOk     := "2E7D32"
static SetRegNo     := "D32F2F"
static SetAccent    := "0277BD"
}
CreateHudGui() {
global HudGui, HudIniFile, HudAlpha, HudWidth, HudFontSize, HudFontNow, HudAlphaUser, HudClickThrough, HudFontUser, HudWidthPct, HudClickBar, HudOff, HudHiddenByUser, HudPadNow
if (HudGui != "")
return
HudFontNow := HudAlphaPick(HudFontSize, HudFontUser)
HudWidth   := HudDims(HudFontNow, HudWidthPct).width
HudGui := Gui("+AlwaysOnTop -Caption +Border +ToolWindow +Owner +E0x08000000", "CounselingHUD")
HudGui.BackColor := UiCol.HudBg
HudClickBar := HudGui.Add("Text", "x0 y0 w3 h10 Background" UiCol.HudClickBar " Hidden")
OnMessage(0x0201, OnHudLButtonDown)
OnMessage(0x0203, OnHudLButtonDown)
OnMessage(0x0202, OnHudLButtonUp)
OnMessage(0x0215, OnHudCaptureChanged)
OnMessage(0x0205, OnHudRButtonUp)
OnMessage(0x0232, OnHudExitSizeMove)
OnMessage(0x0020, OnHudSetCursor)
hudW := HudWidth
hudH := Round(72 * HudFontNow / 10)
try hudH := HudLayout()
catch Any as e
try Log("HUD  줄 만들기 오류: " e.Message)
try HudClickBar.Move(0, 0, 3, hudH)
hudPxW := Round(hudW * A_ScreenDPI / 96)
posX := A_ScreenWidth - hudPxW - 145
posY := 0
saved := false
try {
if FileExist(HudIniFile) {
savedX := IniRead(HudIniFile, "HUD", "X", "")
savedY := IniRead(HudIniFile, "HUD", "Y", "")
if (IsNumber(savedX) && IsNumber(savedY)) {
posX := Integer(savedX)
posY := Integer(savedY)
saved := true
}
}
}
if (saved) {
if HudPosOnScreen(posX, posY) {
try Log("HUD  위치 되살림 " posX "," posY " (모니터 " MonitorGetCount() "개)")
} else {
try Log("HUD  저장된 위치 " posX "," posY "가 모니터 밖 -> 기본 자리 (모니터 " MonitorGetCount() "개)")
posX := A_ScreenWidth - hudPxW - 145
posY := 0
}
}
HudGui.Show("x" posX " y" posY " w" hudW " h" hudH (HudOff ? " Hide" : " NoActivate"))
HudHiddenByUser := HudOff
WinSetTransparent(HudAlpha, HudGui)
HudApplyClickThrough()
if (HudAlphaUser || HudClickThrough || HudFontUser || HudWidthPct != 100 || HudPadNow != "아주좁게")
try Log("HUD  설정 창 값: 투명도 " (HudAlphaUser ? HudAlphaUser : "기본 " HudAlpha) " · 클릭 통과 " (HudClickThrough ? "켬" : "끔")
. " · 글자 " (HudFontUser ? HudFontUser : "기본 " HudFontNow) " · 너비 " HudWidthPct "%" HudPadLogTail(HudPadNow))
}
OnHudLButtonDown(wParam, lParam, msg, hwnd) {
global HudGui, HudPress, HudFontNow, HudWidthPct, HudHiddenByUser
if (HudGui == "" || hwnd != HudGui.Hwnd)
return
HudPressEnd()
if HudHiddenByUser
return
over := false, mx0 := 0, wr0 := 0, wx0 := 0, wy0 := 0
try {
WinGetPos(&wx, &wy, &ww, &wh, hwnd)
pt := Buffer(8, 0)
DllCall("GetCursorPos", "Ptr", pt)
mx := NumGet(pt, 0, "Int"), my := NumGet(pt, 4, "Int")
over := (mx >= wx && mx < wx + ww && my >= wy && my < wy + wh)
mx0 := mx, wr0 := wx + ww, wx0 := wx, wy0 := wy
}
act := HudPressAccept(GetKeyState("LButton", "P"), over)
if (act == "")
return
p := HudLParamXY(lParam)
side := ""
if (act == "cap") {
try {
WinGetClientPos(, , &ccw, , hwnd)
side := HudEdgeAt(p[1], ccw, HudEdgeZone(HudFontNow, A_ScreenDPI / 96))
}
if (side != "" && !HudEdgeCan()) {
HudTip("⚠️ 작업 중 - 정보창 너비는 끝난 뒤 바꿔 주세요", 1500)
return
}
}
monL := "", leftAvail := 0
if (side == "L") {
try {
mon := HudMonitorWorkArea(wx0 + 20, wy0 + 10)
leftAvail := HudEdgeLeftAvail(wr0, wx0, mon[1], A_ScreenDPI / 96)
monL := leftAvail ? mon[1] : ""
}
}
HudPress := { on: true, cap: (act == "cap"), cx: p[1], cy: p[2], up: 0, edge: side, mx0: mx0, wr0: wr0, pct0: HudWidthPct, last: HudWidthPct, monL: monL, leftAvail: leftAvail, upPending: false }
if (HudPress.cap)
DllCall("SetCapture", "Ptr", hwnd)
OnMessage(0x0200, OnHudMouseMove)
SetTimer(HudPressTick, 50)
}
HudPressAccept(down, over) => down ? (over ? "cap" : "") : "wait"
HudLParamXY(lParam) {
x := lParam & 0xFFFF, y := (lParam >> 16) & 0xFFFF
return [(x >= 0x8000) ? x - 0x10000 : x, (y >= 0x8000) ? y - 0x10000 : y]
}
HudDragDist() {
static d := 0
if !IsObject(d) {
cx := DllCall("GetSystemMetrics", "Int", 68, "Int"), cy := DllCall("GetSystemMetrics", "Int", 69, "Int")
d := [(cx > 0) ? cx : 4, (cy > 0) ? cy : 4]
}
return d
}
OnHudMouseMove(wParam, lParam, msg, hwnd) {
global HudGui, HudPress, HudHiddenByUser
if (!HudPress.on || HudGui == "" || hwnd != HudGui.Hwnd || !(wParam & 1))
return
if HudHiddenByUser {
HudPressEnd()
return
}
if (HudPressEdge() != "") {
if (HudPress.cap)
HudEdgeDrag()
return
}
p := HudLParamXY(lParam), d := HudDragDist()
dx := p[1] - HudPress.cx, dy := p[2] - HudPress.cy
if !HudDragMoved(dx, dy, d[1], d[2])
return
cap := HudPress.cap
HudPressEnd()
if (!cap || !GetKeyState("LButton", "P"))
return
h := HudGui.Hwnd
try {
WinGetPos(&wx, &wy, , , h)
np := HudDragStartPos(wx, wy, dx, dy)
WinMove(np[1], np[2], , , h)
PostMessage(0xA1, 2, 0, , h)
}
}
HudDragStartPos(wx, wy, dx, dy) => [wx + dx, wy + dy]
HudDragMoved(dx, dy, cx, cy) => (Abs(dx) > cx || Abs(dy) > cy)
OnHudLButtonUp(wParam, lParam, msg, hwnd) {
global HudGui, HudPress, HudHiddenByUser
if (!HudPress.on || HudGui == "" || hwnd != HudGui.Hwnd)
return
if HudHiddenByUser {
HudPressEnd()
return
}
if (HudPressEdge() != "") {
if (HudPress.cap)
HudEdgeDrag()
HudPressEnd()
return
}
p := HudLParamXY(lParam), d := HudDragMoved(p[1] - HudPress.cx, p[2] - HudPress.cy, HudDragDist()[1], HudDragDist()[2])
HudPressEnd()
if (d)
return
scale := A_ScreenDPI / 96
SetTimer(HudClickCell.Bind(p[1] / scale, p[2] / scale), -1)
}
OnHudCaptureChanged(wParam, lParam, msg, hwnd) {
global HudGui, HudPress
if (HudPress.on && HudPress.cap && HudGui != "" && hwnd == HudGui.Hwnd)
HudPressEnd()
}
HudPressTick() {
global HudPress, HudGui, HudHiddenByUser, HudEdgeStep
if (!HudPress.on) {
SetTimer(HudPressTick, 0)
return
}
if (HudEdgeStep)
return
if (HudGui == "" || HudHiddenByUser) {
HudPressEnd()
return
}
if GetKeyState("LButton", "P") {
HudPress.up := 0
if (HudPressEdge() != "" && HudPress.cap)
HudEdgeDrag()
return
}
HudPress.up += 1
if (HudPress.up >= 3)
HudPressEnd()
}
HudPressEnd() {
global HudPress, HudGui, HudEdgeStep
if (!HudPress.on)
return
if (HudEdgeStep && HudPressEdge() != "") {
HudPress.upPending := true
return
}
wasCap := HudPress.cap, edge := HudPressEdge(), pct0 := HudPress.HasOwnProp("pct0") ? HudPress.pct0 : 0
HudPress.on := false
OnMessage(0x0200, OnHudMouseMove, 0)
SetTimer(HudPressTick, 0)
if (wasCap && HudGui != "" && DllCall("GetCapture", "Ptr") == HudGui.Hwnd)
DllCall("ReleaseCapture")
if (edge != "")
HudEdgeDone(pct0)
}
HudPressEdge() {
global HudPress
return (HudPress.HasOwnProp("edge") && HudPress.on) ? HudPress.edge : ""
}
HudEdgeZone(font, scale) => Round(Max(6, 6 * font / 14) * scale)
HudEdgeAt(x, cw, zone) => (cw <= zone * 2) ? "" : (x >= 0 && x < zone) ? "L" : (x >= cw - zone && x < cw) ? "R" : ""
HudEdgeCan() {
global IsMacroRunning, IsConfirming, HudClickThrough
return !(HudClickThrough || IsMacroRunning || IsConfirming || PopupManager.Busy || KeyQ.starting > 0 || SetWin.gui != "")
}
OnHudSetCursor(wParam, lParam, msg, hwnd) {
global HudGui, HudFontNow
if (HudGui == "" || hwnd != HudGui.Hwnd || wParam != HudGui.Hwnd || (lParam & 0xFFFF) != 1 || !HudEdgeCan())
return
side := ""
try {
pt := Buffer(8, 0)
DllCall("GetCursorPos", "Ptr", pt)
WinGetClientPos(&cx, , &cw, , HudGui.Hwnd)
side := HudEdgeAt(NumGet(pt, 0, "Int") - cx, cw, HudEdgeZone(HudFontNow, A_ScreenDPI / 96))
}
if (side == "")
return
DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32644, "Ptr"))
return true
}
HudEdgePct(side, dx, font, pct0, maxPct) {
base := HudDims(font, 100).valW
if (base <= 0)
return pct0
newW := HudDims(font, pct0).valW + ((side == "L") ? -dx : dx)
pct := HudSnapPct(newW * 100 / base)
return (maxPct && pct > maxPct) ? maxPct : pct
}
HudEdgeLeftX(right0, newW, monL) => (monL == "") ? right0 - newW : Max(monL, right0 - newW)
HudEdgeLeftAvail(right0, x0, monL, scale) => (x0 < monL) ? 0 : (right0 - monL) / scale - 4
HudEdgeDrag() {
global HudPress, HudGui, HudFontNow, HudEdgeStep, HudEdgeAnchor
if (HudEdgeStep || HudPressEdge() == "")
return
if !HudEdgeCan() {
HudPressEnd()
return
}
HudEdgeStep := true
try {
try DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32644, "Ptr"))
pt := Buffer(8, 0)
if DllCall("GetCursorPos", "Ptr", pt) {
maxPct := HudScreenMaxPct(HudFontNow)
if (HudPress.edge == "L" && HudPress.leftAvail > 0) {
mL := HudMaxPct(HudFontNow, HudPress.leftAvail)
maxPct := maxPct ? Min(maxPct, mL) : mL
}
pct := HudEdgePct(HudPress.edge, (NumGet(pt, 0, "Int") - HudPress.mx0) / (A_ScreenDPI / 96), HudFontNow, HudPress.pct0, maxPct)
if (pct != HudPress.last) {
HudPress.last := pct
HudEdgeAnchor := (HudPress.edge == "L") ? { right: HudPress.wr0, minX: HudPress.monL } : 0
try
HudApplySize(HudFontNow, pct, true)
finally
HudEdgeAnchor := 0
HudTip("ℹ️ 정보창 너비 " pct "%", 1500)
}
}
} finally {
HudEdgeStep := false
}
if (HudPress.on && HudPress.HasOwnProp("upPending") && HudPress.upPending)
HudPressEnd()
}
HudEdgeDone(pct0) {
global HudWidthPct, HudWidthUser, HudIniFile
if (!pct0 || HudWidthPct == pct0)
return
try {
if (HudWidthPct == 100) {
if FileExist(HudIniFile)
IniDelete(HudIniFile, "HUD", "WidthPct")
} else
IniWrite(HudWidthPct, HudIniFile, "HUD", "WidthPct")
HudWidthUser := (HudWidthPct == 100) ? 0 : HudWidthPct
} catch {
NoteWriteFail("HUD 너비")
}
SaveHudPosition()
try Log("HUD  너비 끌어 바꿈 " HudWidthPct "%")
}
HudTip(msg, ms := 1500) {
if HudStatusOn() {
ToolTip(, , , 2)
HudStatusShow(msg, "hud")
} else
ToolTip(msg, , , 2)
SetTimer(HudTipHide, -ms)
}
HudTipHide() {
ToolTip(, , , 2)
if (HudStat.src != "hud" || !HudStatusOn())
return
if (TipBg.tipUntil && A_TickCount < TipBg.tipUntil) {
HudStatusShow((TipBg.tipRaw != "") ? KeyText(TipBg.tipRaw, true) : TipBg.tipText, "tip")
return
}
if !TipBgShow()
HudStatusRest()
}
HudClickCell(x, y) {
global HudCellMap, IsMacroRunning, IsConfirming, Step3Context, Step3ClipBak, Step3ClipBakAll
if (A_IsSuspended)
return
busy := (IsMacroRunning || IsConfirming || PopupManager.Busy || KeyQ.starting > 0)
plan := HudCopyPlan(HudCellMap, HudCellHit(HudCellMap, x, y), busy)
if (plan.log != "")
try Log(plan.log)
if (plan.text == "") {
if (plan.tip != "")
HudTip(plan.tip, 1500)
return
}
ok := false
try {
A_Clipboard := ""
A_Clipboard := plan.text
ok := ClipWait(1)
}
if (ok) {
HudTip(plan.tip, 1200)
try Log("HUD  칸 복사 (" plan.name " · " StrLen(plan.text) "자)")
if (IsObject(Step3Context) && Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd) {
Step3ClipBak := plan.text, Step3ClipBakAll := ""
try Log("HUD  증상 선택 대기 중 - F2 클립보드 백업도 복사한 값으로")
}
} else {
HudTip("⚠️ 복사 못 함", 2000)
try Log("HUD  칸 복사 못 함 (" plan.name " - 클립보드에 넣지 못함)")
}
}
HudCellHit(map, x, y) {
for ri, m in map {
if (y < m.top || y >= m.bottom)
continue
if (x < m.valX || x >= m.valX + m.valW || !m.cells.Length)
return { r: ri, c: 0 }
if (!m.rects.Length)
return { r: ri, c: -1 }
rx := x - m.valX, ry := y - m.top
for rc in m.rects
if (rx >= rc.x1 && rx < rc.x2 && ry >= rc.y1 && ry < rc.y2)
return { r: ri, c: rc.c }
return { r: ri, c: 0 }
}
return { r: 0, c: 0 }
}
HudCopyPlan(map, hit, busy) {
if (hit.c == 0)
return { text: "", tip: "", name: "", log: "" }
label := map[hit.r].label
if (busy)
return { text: "", tip: "⚠️ 작업 중 - 복사 안 함", name: "", log: "HUD  작업 중이라 칸 복사 안 함 (" label " 줄)" }
if (hit.c < 0)
return { text: "", tip: "⚠️ 어느 칸인지 몰라 복사 안 함", name: "", log: "HUD  누른 칸을 알 수 없음 (" label " 줄)" }
cell := map[hit.r].cells[hit.c]
if (cell.copy == "")
return { text: "", tip: "⚠️ " cell.name " 비어 있음 - 복사 안 함", name: cell.name, log: "" }
prev := map[hit.r].HasOwnProp("prev") && map[hit.r].prev
return { text: cell.copy, tip: "📋 " (prev ? "이전 고객 " : "") cell.name " 복사", name: cell.name, log: "" }
}
OnHudRButtonUp(wParam, lParam, msg, hwnd) {
global HudGui
if (HudGui == "" || hwnd != HudGui.Hwnd)
return
SettingsOpen("우클릭", 1)
}
OnHudExitSizeMove(wParam, lParam, msg, hwnd) {
global HudGui
if (HudGui == "" || hwnd != HudGui.Hwnd)
return
SaveHudPosition()
if (SetWin.gui != "" && IsObject(SetWin.hud0)) {
try {
WinGetPos(&x, &y, , , HudGui.Hwnd)
SetWin.hud0.x := x, SetWin.hud0.y := y
}
}
}
SaveHudPosition() {
global HudGui, HudIniFile
if (HudGui == "")
return
try WinGetPos(&currX, &currY, , , HudGui.Hwnd)
catch
return
try {
IniWrite(currX, HudIniFile, "HUD", "X")
IniWrite(currY, HudIniFile, "HUD", "Y")
try Log("HUD  위치 저장 " currX "," currY)
} catch {
NoteWriteFail("HUD 위치")
}
}
HudPosOnScreen(x, y) {
try return DllCall("MonitorFromPoint", "Int64", ((y + 10) << 32) | ((x + 20) & 0xFFFFFFFF), "UInt", 0, "Ptr") != 0
return false
}
UpdateHud() {
global HudGui, HudWidth, HudClickBar
if (HudGui == "")
return
prevCrit := A_IsCritical
Critical
try {
h := HudLayout()
HudSetClientSize(HudWidth, h)
try HudClickBar.Move(0, 0, 3, h)
} catch Any as e {
try Log("HUD  줄 그리기 오류: " e.Message)
} finally {
Critical(prevCrit)
}
}
HudSetClientSize(w, h) {
global HudGui, HudEdgeAnchor
scale := A_ScreenDPI / 96
WinGetPos(, , &ow, &oh, HudGui.Hwnd)
WinGetClientPos(, , &cw, &ch, HudGui.Hwnd)
nw := Round(w * scale) + (ow - cw), nh := Round(h * scale) + (oh - ch)
if IsObject(HudEdgeAnchor)
WinMove(HudEdgeLeftX(HudEdgeAnchor.right, nw, HudEdgeAnchor.minX), , nw, nh, HudGui.Hwnd)
else
WinMove(, , nw, nh, HudGui.Hwnd)
}
ContractTermText(startDate, endDate) {
s := ContractYmd(startDate), e := ContractYmd(endDate)
if (s == "" || e == "")
return ""
try e1 := FormatTime(DateAdd(e "000000", 1, "Days"), "yyyyMMdd")
catch
return ""
mon := (SubStr(e1, 1, 4) - SubStr(s, 1, 4)) * 12 + (SubStr(e1, 5, 2) - SubStr(s, 5, 2))
if (SubStr(e1, 7, 2) < SubStr(s, 7, 2))
mon--
if (mon < 1)
return ""
yy := mon // 12, mm := Mod(mon, 12)
return yy ? (yy "년" (mm ? " " mm "개월" : "")) : (mm "개월")
}
ContractYmd(v) {
if !RegExMatch(Trim(v), "^(\d{4})[-./]?(\d{2})[-./]?(\d{2})$", &m)
return ""
ymd := m[1] m[2] m[3]
return IsTime(ymd) ? ymd : ""
}
HudRows() {
global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType, CurrentArsVerified
global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, HudInPrev
global CurrentContractStart
global CurrentBirthDate
static yellow := "FFD740", green := "69F0AE"
red := UiCol.HudNameRed
name := OneLineText(CurrentCustomerName)
nameShown := (name != "") ? name (CurrentArsVerified ? "(확인)" : "") : (CurrentArsVerified ? "(확인)" : "-")
kind := OneLineText(CurrentCsmsKind)
phoneT := HudVal(HudPhone(CurrentPhoneNumber)), typeT := HudVal(CurrentArsType)
csmsT := HudVal(CurrentCsmsName), cPhoneT := HudVal(HudPhone(CurrentCsmsPhone)), kindT := HudVal(kind), addrT := HudVal(CurrentCsmsAddr)
rows := []
namesSame := HudNamesSame(CurrentCustomerName, CurrentCsmsName), namesDiffer := HudNamesDiffer(CurrentCustomerName, CurrentCsmsName)
inColor := CurrentArsVerified ? red : namesSame ? green : ""
csmsColor := namesDiffer ? yellow : namesSame ? (CurrentArsVerified ? red : green) : ""
if (name == "" && OneLineText(CurrentCsmsName) != "")
csmsColor := yellow
if (OneLineText(CurrentCsmsName) != "" && (bv := HudBirthView(CurrentBirthDate)) && bv.name == "사업자번호")
csmsColor := UiCol.HudNameBiz
r := { label: "인입", filled: HudAnyVal(CurrentCustomerName, CurrentPhoneNumber, CurrentArsType) }
r.cells := [{ t: nameShown, copy: name, name: "인입 이름", color: inColor }
, { t: phoneT, copy: OneLineText(CurrentPhoneNumber), name: "전화번호" }
, { t: typeT, copy: OneLineText(CurrentArsType), name: "인입유형" }]
r.text := HudCellsJoin(r.cells)
if (HudInPrev && r.filled) {
r.label := "이전", r.labelColor := UiCol.HudPrevLabel, r.labelBold := true, r.valColor := UiCol.HudPrevValue, r.prev := true
for c in r.cells
c.color := UiCol.HudPrevValue
}
HudEmptyGray(r.cells)
rows.Push(r)
endT := OneLineText(CurrentContractEnd)
if RegExMatch(endT, "^[-\s]+$")
endT := ""
showPhone := (kind == "실사용자" || HudPhoneShow(CurrentCsmsPhone, CurrentPhoneNumber))
r := { label: "CSMS", filled: HudAnyVal(CurrentCsmsName, CurrentCsmsKind) || (showPhone && HudAnyVal(CurrentCsmsPhone)) }
r.cells := [{ t: csmsT, copy: OneLineText(CurrentCsmsName), name: "CSMS 이름", color: csmsColor }]
if (showPhone)
r.cells.Push({ t: cPhoneT, copy: OneLineText(CurrentCsmsPhone), name: "계약자 전화번호", color: HudPhonesDiffer(CurrentCsmsPhone, CurrentPhoneNumber) ? yellow : "" })
r.cells.Push({ t: kindT, copy: kind, name: "CSMS 구분" })
if (endT != "") {
termT := ContractTermText(CurrentContractStart, endT)
r.cells.Push({ t: endT ((termT != "") ? Chr(0xA0) "(" StrReplace(termT, " ", Chr(0xA0)) ")" : ""), copy: endT, name: "계약종료일" })
}
r.text := HudCellsJoin(r.cells)
HudEmptyGray(r.cells)
rows.Push(r)
r := { label: "주소", text: addrT, filled: HudAnyVal(CurrentCsmsAddr), cells: [{ t: addrT, copy: OneLineText(CurrentCsmsAddr), name: "주소" }] }
HudEmptyGray(r.cells)
rows.Push(r)
return rows
}
HudEmptyGray(cells) {
for c in cells
if (c.t == "-" && (!c.HasOwnProp("color") || c.color == ""))
c.color := UiCol.HudEmpty
}
HudCellsJoin(cells) {
s := ""
for c in cells
s .= ((A_Index > 1) ? " | " : "") c.t
return s
}
HudNamesDiffer(a, b) {
x := RegExReplace(OneLineText(a), "\s"), y := RegExReplace(OneLineText(b), "\s")
return (x != "" && y != "" && x != y)
}
HudPhonesDiffer(csms, inbound) {
x := RegExReplace(String(csms), "\D"), y := RegExReplace(String(inbound), "\D")
return (x != "" && y != "" && x != y)
}
HudPhoneShow(csms, inbound) {
x := RegExReplace(String(csms), "\D"), y := RegExReplace(String(inbound), "\D")
return (x != "" && x != y)
}
HudBirthView(v) {
d := RegExReplace(String(v), "\D")
if (StrLen(d) == 8)
return { t: SubStr(d, 1, 4) "-" SubStr(d, 5, 2) "-" SubStr(d, 7, 2), copy: d, name: "생년월일" }
if (StrLen(d) == 10)
return { t: SubStr(d, 1, 3) "-" SubStr(d, 4, 2) "-" SubStr(d, 6, 5), copy: d, name: "사업자번호" }
return 0
}
HudNamesSame(a, b) {
x := RegExReplace(OneLineText(a), "\s"), y := RegExReplace(OneLineText(b), "\s")
return (x != "" && y != "" && x = y)
}
HudVal(s) {
s := OneLineText(s)
return (s != "") ? s : "-"
}
HudAnyVal(vals*) {
for v in vals
if (OneLineText(v) != "")
return true
return false
}
HudPhone(p) {
d := Trim(String(p))
if !RegExMatch(d, "^\d+$")
return d
n := StrLen(d)
if (SubStr(d, 1, 2) == "02") {
if (n == 9)
return SubStr(d, 1, 2) "-" SubStr(d, 3, 3) "-" SubStr(d, 6)
if (n == 10)
return SubStr(d, 1, 2) "-" SubStr(d, 3, 4) "-" SubStr(d, 7)
return d
}
if RegExMatch(d, "^01\d") {
if (n == 11)
return SubStr(d, 1, 3) "-" SubStr(d, 4, 4) "-" SubStr(d, 8)
if (n == 10)
return SubStr(d, 1, 3) "-" SubStr(d, 4, 3) "-" SubStr(d, 7)
}
return d
}
OneLineText(s) => Trim(RegExReplace(RegExReplace(String(s), "[\r\n\t]+", " "), " {2,}", " "))
HudLayout() {
global HudGui, HudRowCtrls, HudWidth, HudFontNow, HudWidthPct, HudCellMap
static wrapLogged := Map()
cellMap := [], heights := []
d := HudDims(HudFontNow, HudWidthPct)
padX := d.padX, padY := d.padY, labW := d.labW, gap := d.gap, valX := d.valX, valW := d.valW
rows := HudRows()
while (HudRowCtrls.Length < rows.Length) {
HudGui.SetFont("s" d.labPt " norm c" UiCol.HudLabel, "Malgun Gothic")
lab := HudGui.Add("Text", "x" padX " y" padY " w" labW " +0x280")
HudGui.SetFont("s" HudFontNow " bold cWhite", "Malgun Gothic")
val := HudGui.Add("Text", "x" valX " y" padY " w" valW " +0x80")
HudRowCtrls.Push([lab, val, "White", UiCol.HudLabel, [], [], false, []])
}
y := padY
for i, row in rows {
lab := HudRowCtrls[i][1], val := HudRowCtrls[i][2], pcs := HudRowCtrls[i][5], pcols := HudRowCtrls[i][6], pbold := HudRowCtrls[i][8]
lineH := HudTextH(val, "-", valW)
wantLab := row.HasOwnProp("labelColor") ? row.labelColor : UiCol.HudLabel
wantLabBold := row.HasOwnProp("labelBold") && row.labelBold
if (HudRowCtrls[i][4] != wantLab || HudRowCtrls[i][7] != wantLabBold) {
lab.SetFont((wantLabBold ? "bold" : "norm") " c" wantLab)
HudRowCtrls[i][4] := wantLab, HudRowCtrls[i][7] := wantLabBold
}
lab.Value := row.label
want := row.HasOwnProp("valColor") ? row.valColor : (!row.HasOwnProp("filled") || row.filled) ? "White" : UiCol.HudEmpty
cells := row.HasOwnProp("cells") ? row.cells : []
flow := HudFlow(HudRowUnits(row), valW, HudTextW.Bind(val))
if ((logText := HudWrapLogText(row.label, flow.lines, wrapLogged, flow.ok)) != "")
Log(logText)
if (flow.ok) {
segs := flow.segs
while (pcs.Length < segs.Length) {
HudGui.SetFont("s" HudFontNow " bold cWhite", "Malgun Gothic")
pcs.Push(HudGui.Add("Text", "x" valX " y" y " w" valW " +0x8C Hidden"))
pcols.Push("White"), pbold.Push(true)
}
for k, sg in segs {
isSep := (sg.HasOwnProp("sep") && sg.sep > 0)
c := isSep ? UiCol.HudSep : (sg.color != "") ? sg.color : want
b := !isSep
if (pcols[k] != c || pbold[k] != b) {
pcs[k].SetFont((b ? "bold" : "norm") " c" c)
pcols[k] := c, pbold[k] := b
}
lineEnd := (k == segs.Length || segs[k + 1].line != sg.line)
pcs[k].Value := sg.t
pcs[k].Move(valX + sg.x, y + (sg.line - 1) * lineH, lineEnd ? Max(1, valW - sg.x) : Max(1, sg.w), lineH)
pcs[k].Visible := true
}
h := flow.lines * lineH
val.Visible := false
} else {
h := Max(lineH, HudTextH(val, row.text, valW))
if (HudRowCtrls[i][3] != want) {
val.SetFont("c" want)
HudRowCtrls[i][3] := want
}
val.Value := row.text
val.Move(valX, y, valW, h)
val.Visible := true
}
Loop pcs.Length - (flow.ok ? flow.segs.Length : 0)
pcs[pcs.Length - A_Index + 1].Visible := false
lab.Move(padX, y, labW, lineH)
lab.Visible := true
cellMap.Push({ label: row.label, top: y, bottom: y + h, valX: valX, valW: valW, cells: cells
, rects: HudCellRects(flow, valW, lineH, cells.Length, h)
, prev: row.HasOwnProp("prev") && row.prev })
heights.Push(h)
y += h + gap
}
HudCellMap := cellMap
Loop HudRowCtrls.Length - rows.Length {
c := HudRowCtrls[rows.Length + A_Index]
c[1].Visible := false, c[2].Visible := false
for pc in c[5]
pc.Visible := false
}
stTop := HudTotalH(HudFontNow, heights), stH := 0
if !HudStat.broken {
try stH := HudStatusDraw(stTop)
catch Any as e
HudStatusFallback(e)
}
return HudTotalH(HudFontNow, heights, stH)
}
HudDims(font, pct, pad := "") {
global HudPadNow
if (pad == "")
pad := HudPadNow
f := font / 14
labPt := Min(font, Max(9, Round(font * 0.8)))
labW := Max(Round(48 * f), 4 * labPt + 4)
p := HudPadNorm(pad)
if (p == "보통") {
padX := Round(10 * f), padY := Round(6 * f), gap := Round(4 * f), labGap := Round(6 * f), stPadT := Max(2, Round(3 * f)), stPadB := Max(3, Round(4 * f))
} else {
v := (p == "좁게") ? [6, 3, 2, 4, 2, 2] : [4, 2, 1, 3, 1, 1]
padX := Max(1, Round(v[1] * f)), padY := Max(1, Round(v[2] * f)), gap := Max(1, Round(v[3] * f)), labGap := Max(1, Round(v[4] * f))
stPadT := Max(1, Round(v[5] * f)), stPadB := Max(1, Round(v[6] * f))
}
valX := padX + labW + labGap
valW := Round((Round(440 * font / 10) - valX - padX) * pct / 100)
return { padX: padX, padY: padY, labW: labW, gap: gap, valX: valX, valW: valW, width: valX + valW + padX, lineH: Round(18 * font / 10)
, labPt: labPt, stPadT: stPadT, stPadB: stPadB, stGap: Max(4, Round(6 * f)) }
}
HudPadWords() => ["아주좁게", "좁게", "보통"]
HudPadNorm(s) {
s := StrReplace(Trim(String(s)), " ")
for w in HudPadWords()
if (s == w)
return w
return "아주좁게"
}
HudPadLabel(w) => (HudPadNorm(w) == "아주좁게") ? "아주 좁게" : HudPadNorm(w)
HudPadLogTail(w) => (HudPadNorm(w) == "아주좁게") ? "" : " · 여백 " HudPadLabel(w)
HudTotalH(font, heights, statusH := 0, pad := "") {
d := HudDims(font, 100, pad)
h := d.padY * 2 + statusH
for i, rh in heights
h += rh + ((i > 1) ? d.gap : 0)
return h
}
HudStatusH(font, lines, lineH, pad := "") {
d := HudDims(font, 100, pad)
return 1 + d.stPadT + lines * lineH + d.stPadB
}
class HudStat {
static ctl      := ""
static fonts    := Map()
static text     := ""
static src      := ""
static last     := ""
static lastTime := ""
static y        := 0
static h        := 0
static broken   := false
}
HudStatusOn() {
global HudGui, HudHiddenByUser
try return (HudGui != "" && !HudHiddenByUser && !HudStat.broken)
return false
}
HudStatusShow(text, src) {
HudStat.text := text, HudStat.src := src
prevCrit := A_IsCritical
Critical
try {
HudStatusDraw()
} catch Any as e {
HudStatusFallback(e)
} finally {
Critical(prevCrit)
}
}
HudStatusFallback(e) {
HudStatusBroken(e)
t := HudStat.text, src := HudStat.src
if (t == "")
return
if (src == "tip" || src == "bg")
ToolTip(t)
else if (src == "hud")
ToolTip(t, , , 2)
}
HudStatusBroken(e) {
if HudStat.broken
return
HudStat.broken := true
try Log("HUD  상태 줄 그리기 오류: " e.Message " -> 이번 실행은 툴팁으로")
try {
for k in ["line", "sym", "head", "body", "body2", "body3", "time"]
HudStat.ctl.%k%.Visible := false
}
}
HudStatusRest() => HudStatusShow(KeyText(HudStat.last, true), (HudStat.last != "") ? "rest" : "")
HudStatusRefresh() {
if !HudStatusOn()
return
if !TipBgShow() {
ToolTip()
HudStatusRest()
}
}
HudStatusRemember(text) {
if HudStatusIsResult(text)
HudStat.last := text, HudStat.lastTime := FormatTime(, "HH:mm")
}
HudStatusIsResult(text) {
s := HudStatusParts(text).sym
return (s == "✅" || s == "⚠️" || s == "⚠" || s == "❌")
}
HudStatusParts(text) {
t := "", t2 := ""
for ln in StrSplit(StrReplace(String(text), "`r", ""), "`n")
if ((ln := OneLineText(ln)) != "") {
if (t == "")
t := ln
else
t2 .= ((t2 != "") ? " · " : "") ln
}
sym := "", head := ""
for s in ["⚠️", "ℹ️", "✅", "⚠", "🚀", "📞", "❌", "ℹ", "📋"]
if (SubStr(t, 1, StrLen(s)) == s) {
sym := s, t := LTrim(SubStr(t, StrLen(s) + 1))
break
}
if RegExMatch(t, "^\[[^\]\s][^\]]{0,15}\]", &m)
head := m[0], t := LTrim(SubStr(t, StrLen(head) + 1))
return { sym: sym, head: head, body: t, body2: t2 }
}
HudStatusSymColor(sym) {
switch sym {
case "📞": return UiCol.StCall
case "🚀": return UiCol.StRun
case "⚠️", "⚠": return UiCol.StWarn
case "✅", "📋": return UiCol.StOk
case "❌": return UiCol.StEnd
}
return UiCol.StInfo
}
HudDimColor(c, bg := "") {
bg := (bg != "") ? bg : UiCol.HudBg
out := ""
Loop 3 {
a := Integer("0x" SubStr(c, A_Index * 2 - 1, 2)), b := Integer("0x" SubStr(bg, A_Index * 2 - 1, 2))
out .= Format("{:02X}", Round(a * 0.7 + b * 0.3))
}
return out
}
HudStatusFlow(symW, headW, body, timeW, W, gap, measure, body2 := "") {
x := (symW > 0) ? symW + gap : 0
headX := x
x += (headW > 0) ? headW + gap : 0
bodyX := x
right := W - ((timeW > 0) ? timeW + gap : 0)
ok := !((body != "" && measure(body) <= 0) || (body2 != "" && measure(body2) <= 0))
if (body2 != "") {
b2 := HudWrapN(body2, W - bodyX, W - bodyX, 2, measure)
if (b2.Length >= 2)
ls := [HudFitEll(body, right - bodyX, measure), b2[1], b2[2]]
else {
ls := (body != "") ? HudWrapN(body, right - bodyX, W - bodyX, 2, measure) : [""]
ls.Push(b2[1])
}
} else
ls := (body != "") ? HudWrapN(body, right - bodyX, W - bodyX, 3, measure) : [""]
return { headX: headX, bodyX: bodyX, timeX: W - timeW, right: right, l1: ls[1], l2: (ls.Length >= 2) ? ls[2] : "", l3: (ls.Length >= 3) ? ls[3] : "", lines: ls.Length, ok: ok }
}
HudWrapN(t, w1, wN, n, measure) {
out := [], rest := t
while (rest != "" && out.Length < n) {
w := out.Length ? wN : w1
if (measure(rest) <= w || measure(rest) <= 0 || out.Length == n - 1) {
out.Push(HudFitEll(rest, w, measure))
break
}
piece := HudSplitText(rest, w, measure)[1]
out.Push(piece)
rest := LTrim(SubStr(rest, StrLen(piece) + 1))
}
return out.Length ? out : [""]
}
HudFitEll(t, w, measure) {
if (t == "" || measure(t) <= w || measure(t) <= 0)
return t
return HudSplitText(t, Max(1, w - measure("…")), measure)[1] "…"
}
HudStatFont(ctl, pt, bold, color) {
key := pt "|" (bold ? 1 : 0) "|" color
if (HudStat.fonts.Has(ctl.Hwnd) && HudStat.fonts[ctl.Hwnd] == key)
return
ctl.SetFont("s" pt (bold ? " bold" : " norm") " c" color, "Malgun Gothic")
HudStat.fonts[ctl.Hwnd] := key
}
HudStatusDraw(top := "") {
global HudGui, HudFontNow, HudWidthPct, HudWidth, HudClickBar
if (HudGui == "")
return 0
d := HudDims(HudFontNow, HudWidthPct)
if !IsObject(HudStat.ctl) {
HudGui.SetFont("s" d.labPt " norm c" UiCol.StText, "Malgun Gothic")
ctl := { line: HudGui.Add("Text", "x0 y0 w1 h1 Background" UiCol.StLine) }
for k in ["sym", "head", "body", "body2", "body3"]
ctl.%k% := HudGui.Add("Text", "x0 y0 w1 h1 +0x8C Hidden")
ctl.time := HudGui.Add("Text", "x0 y0 w1 h1 +0x28C Hidden")
HudStat.ctl := ctl, HudStat.fonts := Map()
}
c := HudStat.ctl
p := HudStatusParts(HudStat.text)
faded := (HudStat.src == "rest")
warn := (!faded && (p.sym == "⚠️" || p.sym == "⚠"))
symC := HudStatusSymColor(p.sym)
HudStatFont(c.sym, d.labPt, warn, faded ? HudDimColor(symC) : symC)
HudStatFont(c.head, d.labPt, warn, faded ? UiCol.StDim : warn ? UiCol.StWarn : UiCol.StText)
for k in ["body", "body2", "body3"]
HudStatFont(c.%k%, d.labPt, false, faded ? UiCol.StDim : UiCol.StText)
HudStatFont(c.time, Max(8, d.labPt - 1), false, UiCol.StDim)
timeT := (faded && HudStat.lastTime != "") ? HudStat.lastTime : ""
c.sym.Value := p.sym, c.head.Value := p.head, c.time.Value := timeT
symW := (p.sym != "") ? HudTextW(c.sym, p.sym) : 0
headW := (p.head != "") ? HudTextW(c.head, p.head) : 0
timeW := (timeT != "") ? HudTextW(c.time, timeT) : 0
W := HudWidth - d.padX * 2
fl := HudStatusFlow(symW, headW, p.body, timeW, W, d.stGap, HudTextW.Bind(c.body), p.body2)
lineH := HudTextH(c.body, "-", W)
newH := HudStatusH(HudFontNow, fl.lines, lineH)
y0 := (top != "") ? top : HudStat.y
yT := y0 + 1 + d.stPadT, x0 := d.padX
c.line.Move(0, y0, HudWidth, 1)
c.sym.Move(x0, yT, Max(1, symW), lineH), c.sym.Visible := (symW > 0)
c.head.Move(x0 + fl.headX, yT, Max(1, headW), lineH), c.head.Visible := (headW > 0)
c.body.Value := fl.l1
c.body.Move(x0 + fl.bodyX, yT, Max(1, fl.right - fl.bodyX), lineH), c.body.Visible := (fl.l1 != "")
c.body2.Value := fl.l2
c.body2.Move(x0 + fl.bodyX, yT + lineH, Max(1, W - fl.bodyX), lineH), c.body2.Visible := (fl.l2 != "")
c.body3.Value := fl.l3
c.body3.Move(x0 + fl.bodyX, yT + 2 * lineH, Max(1, W - fl.bodyX), lineH), c.body3.Visible := (fl.l3 != "")
c.time.Move(x0 + fl.timeX, yT, Max(1, timeW), lineH), c.time.Visible := (timeW > 0)
if (top != "") {
HudStat.y := top, HudStat.h := newH
return newH
}
if (newH != HudStat.h) {
oldH := HudStat.h, HudStat.h := newH
total := HudStat.y + newH
ow := 0, oh := 0
try WinGetPos(, , &ow, &oh, HudGui.Hwnd)
HudSetClientSize(HudWidth, total)
try HudClickBar.Move(0, 0, 3, total)
if (newH > oldH)
HudKeepOnScreen(ow, oh)
}
return newH
}
HudRowUnits(row) {
units := []
if (row.HasOwnProp("cells") && row.cells.Length) {
for i, c in row.cells
units.Push({ t: c.t, color: c.HasOwnProp("color") ? c.color : "", cell: i })
} else
units.Push({ t: row.text, color: "", cell: 0 })
return units
}
HudFlow(units, valW, measure) {
segs := [], line := 1, x := 0, ok := true
sepW := measure(" | "), barW := measure(" |")
if (sepW <= 0 || barW <= 0)
ok := false
for i, u in units {
last := (i == units.Length)
wT := measure(u.t)
if (wT <= 0)
ok := false
need := wT + (last ? 0 : barW)
if (x > 0 && x + need > valW)
line++, x := 0
if (!ok || wT <= valW) {
segs.Push({ t: u.t, color: u.color, cell: u.cell, x: x, line: line, w: wT })
x += wT
} else {
if (x > 0)
line++, x := 0
for k, piece in HudSplitText(u.t, valW, measure) {
if (k > 1)
line++
pw := measure(piece)
segs.Push({ t: piece, color: u.color, cell: u.cell, x: 0, line: line, w: pw })
x := pw
}
}
if (!last) {
segs.Push({ t: " | ", color: "", cell: 0, x: x, line: line, w: sepW, sep: u.cell })
x += sepW
}
}
return { segs: segs, lines: line, ok: ok }
}
HudSplitText(t, W, measure) {
out := [], cur := ""
for wd in StrSplit(t, " ") {
if (wd == "")
continue
cand := (cur == "") ? wd : cur " " wd
if (measure(cand) <= W) {
cur := cand
continue
}
if (cur != "")
out.Push(cur), cur := ""
if (measure(wd) <= W) {
cur := wd
continue
}
pos := 1
while (pos <= StrLen(wd)) {
a := (SubStr(wd, pos, 4) == "(확인)") ? "(확인)" : SubStr(wd, pos, 1)
pos += StrLen(a)
if (cur != "" && measure(cur a) > W)
out.Push(cur), cur := a
else
cur .= a
}
}
if (cur != "")
out.Push(cur)
return out.Length ? out : [t]
}
HudCellRects(flow, valW, lineH, cellsN, h) {
if (cellsN == 1)
return [{ x1: 0, y1: 0, x2: valW, y2: h, c: 1 }]
rects := []
if (!flow.ok || cellsN == 0)
return rects
segs := flow.segs
for k, sg in segs {
y1 := (sg.line - 1) * lineH, y2 := sg.line * lineH
nx := (k < segs.Length) ? segs[k + 1] : 0
if (sg.cell > 0) {
rects.Push({ x1: sg.x, y1: y1, x2: (nx && nx.line == sg.line) ? sg.x + sg.w : valW, y2: y2, c: sg.cell })
} else if (sg.HasOwnProp("sep") && sg.sep > 0) {
if (nx && nx.line == sg.line && nx.cell > 0) {
mid := sg.x + sg.w // 2
rects.Push({ x1: sg.x, y1: y1, x2: mid, y2: y2, c: sg.sep })
rects.Push({ x1: mid, y1: y1, x2: sg.x + sg.w, y2: y2, c: nx.cell })
} else
rects.Push({ x1: sg.x, y1: y1, x2: valW, y2: y2, c: sg.sep })
}
}
return rects
}
HudWrapLogText(label, lines, mem, ok := true) {
if (ok && lines <= 1) {
if mem.Has(label)
mem.Delete(label)
return ""
}
st := ok ? lines : "못 잼"
if (mem.Has(label) && mem[label] == st)
return ""
mem[label] := st
return ok ? "HUD  줄바꿈 (" label " 줄 " lines "줄)" : "HUD  글 너비 못 잼 (" label " 줄 - 한 칸에 기본색으로)"
}
HudTextH(ctrl, text, w, pt := 0) {
global HudFontNow
scale := A_ScreenDPI / 96
h := 0
hdc := DllCall("GetDC", "Ptr", ctrl.Hwnd, "Ptr")
if (hdc) {
hFont := DllCall("SendMessage", "Ptr", ctrl.Hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")
old := hFont ? DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr") : 0
rc := Buffer(16, 0)
NumPut("Int", Round(w * scale), rc, 8)
if DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0xC50)
h := NumGet(rc, 12, "Int")
if (old)
DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr")
DllCall("ReleaseDC", "Ptr", ctrl.Hwnd, "Ptr", hdc)
}
return (h > 0) ? Ceil(h / scale) : Round(18 * (pt ? pt : HudFontNow) / 10)
}
HudTextW(ctrl, text) {
scale := A_ScreenDPI / 96
w := 0
hdc := DllCall("GetDC", "Ptr", ctrl.Hwnd, "Ptr")
if (hdc) {
hFont := DllCall("SendMessage", "Ptr", ctrl.Hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")
old := hFont ? DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr") : 0
rc := Buffer(16, 0)
if DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0xC20)
w := NumGet(rc, 8, "Int")
if (old)
DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr")
DllCall("ReleaseDC", "Ptr", ctrl.Hwnd, "Ptr", hdc)
}
return (w > 0) ? Ceil(w / scale) : 0
}
SetHudVisible(show) {
global HudPaused
HudPaused := !show
HudVisibleApply()
}
HudVisibleApply() {
global HudGui, HudAlpha, HudHiddenByUser, HudPaused, HudOff
want := (!HudPaused && !HudOff)
if (HudGui == "") {
if (want)
CreateHudGui()
try KeyQTipUpdate()
return
}
if (want) {
HudHiddenByUser := false
HudGui.Show("NoActivate")
WinSetTransparent(HudAlpha, HudGui)
HudApplyClickThrough()
UpdateHud()
HudStatusRefresh()
} else {
if !HudHiddenByUser
SaveHudPosition()
HudHiddenByUser := true
HudGui.Hide()
}
try KeyQTipUpdate()
}
HudKeyIdle(hk := "") => (!KeyQueueCapturing() && !PopupManager.IsOpen && !KeyHeldQ((hk != "") ? hk : KeyTbl.bind["HUD"]))
HudUserToggle(key := "") {
global HudOff, HudIniFile
if (key == "")
key := KeyTbl.bind["HUD"]
b := KeyBase(key)
if KeyQueueDup(b) {
Log("KEY  같은 키 짧게 두 번 - 둘째 " KeyLabel(key) " 버림")
KeyQueueHeld(b, "q", key)
return
}
KeyQueueHeld(b, "q", key)
HudOff := !HudOff
try {
if (HudOff)
IniWrite(1, HudIniFile, "HUD", "Off")
else if FileExist(HudIniFile)
IniDelete(HudIniFile, "HUD", "Off")
} catch {
NoteWriteFail("HUD 끄기")
}
HudVisibleApply()
try Log("HUD  " KeyLabel(key) " " (HudOff ? "끔" : "켬"))
Tip(HudOff ? "ℹ️ 정보창 숨김 (F7: 보이기)" : "ℹ️ 정보창 보임 (F7: 숨기기)", 1500)
}
HudScreenMaxPct(font, pad := "") {
global HudGui
if (HudGui == "")
return 0
try {
WinGetPos(&hx, &hy, , , HudGui.Hwnd)
mon := HudMonitorWorkArea(hx + 20, hy + 10)
return HudMaxPct(font, (mon[3] - mon[1]) / (A_ScreenDPI / 96) - 4, pad)
}
return 0
}
HudMaxPct(font, availW, pad := "") {
pct := 200
while (pct > 70 && HudDims(font, pct, pad).width > availW)
pct -= 5
return pct
}
HudApplySize(font, pct, quiet := false, pad := "") {
global HudGui, HudRowCtrls, HudFontNow, HudWidthPct, HudWidth, HudHiddenByUser, HudPadNow
pad := (pad == "") ? HudPadNow : HudPadNorm(pad)
if (font == HudFontNow && pct == HudWidthPct && pad == HudPadNow)
return
fontChanged := (font != HudFontNow)
HudFontNow := font, HudWidthPct := pct, HudPadNow := pad
HudWidth := HudDims(font, pct).width
if (!quiet)
try Log("HUD  크기 바꿈: 글자 " font " · 너비 " pct "%" HudPadLogTail(pad))
if (HudGui == "")
return
oldW := 0, oldH := 0
try {
WinGetPos(, , &ow, &oh, HudGui.Hwnd)
oldW := ow, oldH := oh
}
noRedraw := !quiet
if (noRedraw)
try SendMessage(0x000B, 0, 0, , HudGui.Hwnd)
if (fontChanged) {
prevCrit := A_IsCritical
Critical
try {
labPt := HudDims(font, pct).labPt
for c in HudRowCtrls {
c[1].SetFont("s" labPt (c[7] ? " bold" : " norm") " c" c[4], "Malgun Gothic")
c[2].SetFont("s" font " bold c" c[3], "Malgun Gothic")
for k, pc in c[5]
pc.SetFont("s" font (c[8][k] ? " bold" : " norm") " c" c[6][k], "Malgun Gothic")
}
} catch Any as e {
try Log("HUD  글꼴 바꾸기 오류: " e.Message)
} finally {
Critical(prevCrit)
}
}
try {
UpdateHud()
if (!quiet)
HudKeepOnScreen(oldW, oldH)
} finally {
if (noRedraw) {
try SendMessage(0x000B, 1, 0, , HudGui.Hwnd)
if (HudHiddenByUser) {
try HudGui.Hide()
} else
try DllCall("RedrawWindow", "Ptr", HudGui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
}
}
}
HudKeepOnScreen(oldW, oldH) {
global HudGui
if (HudGui == "")
return
try {
WinGetPos(&x, &y, &w, &h, HudGui.Hwnd)
rightIn := HudPointOnScreen(x + w - 1, y + 10), bottomIn := HudPointOnScreen(x + 10, y + h - 1)
mon := HudMonitorArea(x + 20, y + 10)
np := HudGrowInside(x, y, w, h, oldW, oldH, rightIn, bottomIn, mon[1], mon[2], mon[3], mon[4])
if (np[1] != x || np[2] != y) {
WinMove(np[1], np[2], , , HudGui.Hwnd)
SaveHudPosition()
try Log("HUD  커져서 화면 밖 -> 안으로 " np[1] "," np[2])
}
}
}
HudGrowInside(x, y, w, h, oldW, oldH, rightIn, bottomIn, l, t, r, b) {
nx := (w > oldW && !rightIn) ? Max(l, Min(x, r - w)) : x
ny := (h > oldH && !bottomIn) ? Max(t, Min(y, b - h)) : y
return [nx, ny]
}
HudPointOnScreen(x, y) {
try return DllCall("MonitorFromPoint", "Int64", (y << 32) | (x & 0xFFFFFFFF), "UInt", 0, "Ptr") != 0
return false
}
HudMonitorArea(x, y) {
Loop MonitorGetCount() {
MonitorGet(A_Index, &ml, &mt, &mr, &mb)
if (x >= ml && x < mr && y >= mt && y < mb)
return [ml, mt, mr, mb]
}
MonitorGet(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
return [ml, mt, mr, mb]
}
HudSnapPct(v) => Max(70, Min(200, Round(v / 5) * 5))
HudApplyClickThrough() {
global HudGui, HudClickThrough, HudClickBar
if (HudGui == "")
return
try WinSetExStyle(HudClickThrough ? "+0x20" : "-0x20", HudGui.Hwnd)
try HudClickBar.Visible := HudClickThrough ? true : false
}
HudMonitorWorkArea(x, y) {
Loop MonitorGetCount() {
MonitorGet(A_Index, &ml, &mt, &mr, &mb)
if (x >= ml && x < mr && y >= mt && y < mb) {
MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
return [l, t, r, b]
}
}
MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
return [l, t, r, b]
}
HudLoadLook(apply := false) {
global HudIniFile, HudAlphaUser, HudClickThrough, HudAlpha, HudAlphaDef, HudFontUser, HudFontSize, HudWidthUser, HudWidthPct, HudGui, HudOff, HudPadNow
a := "", ct := "0", fs := "", wp := "", pd := ""
try a := IniRead(HudIniFile, "HUD", "Alpha", "")
try ct := IniRead(HudIniFile, "HUD", "ClickThrough", "0")
try fs := IniRead(HudIniFile, "HUD", "FontSize", "")
try wp := IniRead(HudIniFile, "HUD", "WidthPct", "")
try pd := IniRead(HudIniFile, "HUD", "Pad", "")
if (!apply) {
off := "0"
try off := IniRead(HudIniFile, "HUD", "Off", "0")
HudOff := (Trim(off) == "1")
}
HudAlphaUser := HudSavedAlphaValue(a)
HudClickThrough := (Trim(ct) == "1")
HudFontUser := HudSavedNum(fs, 8, 24)
HudWidthUser := HudSavedNum(wp, 70, 200)
if (HudWidthUser)
HudWidthUser := HudSnapPct(HudWidthUser)
alpha := HudAlphaPick(HudAlphaDef, HudAlphaUser)
pct := HudWidthUser ? HudWidthUser : 100
pad := HudPadNorm(pd)
if (!apply) {
HudAlpha := alpha
HudWidthPct := pct
HudPadNow := pad
return
}
if (HudAlpha != alpha) {
HudAlpha := alpha
if (HudGui != "")
try WinSetTransparent(HudAlpha, HudGui.Hwnd)
}
HudApplySize(HudAlphaPick(HudFontSize, HudFontUser), pct, false, pad)
HudApplyClickThrough()
}
HudSavedNum(s, lo, hi) {
s := Trim(String(s))
if !RegExMatch(s, "^\d{1,3}$")
return 0
n := Integer(s)
return (n >= lo && n <= hi) ? n : 0
}
HudSavedAlphaValue(s) {
s := Trim(String(s))
if !RegExMatch(s, "^\d{1,3}$")
return 0
n := Integer(s)
return (n >= 60 && n <= 255) ? n : 0
}
HudAlphaPick(optA, userA) => userA ? userA : optA
ActiveWorkWin() => WinActive("A")
class SetWin {
static gui     := ""
static c       := Map()
static le      := Map()
static hist    := []
static histSel := 0
static send    := ""
static sendSel := 1
static adv     := []
static advOn   := false
static numGiven := Map()
static monVals := []
static sndItems := []
static filling := false
static prev    := 0
static open    := ""
static hud0    := ""
static reg     := ""
static errText := ""
static lineCol := ""
}
SettingsFromMenu() => SettingsOpen("물결 메뉴", 1)
SettingsOpen(from := "", tab := 1) {
global IsMacroRunning, IsConfirming, HudAlpha, HudFontNow, HudWidthPct, HudGui, ScriptVersion
if (IsConfirming) {
HudTip("⚠️ 안내창이 떠 있음 - 닫은 뒤 다시 열어 주세요", 2000)
return
}
if (IsMacroRunning || PopupManager.Busy || KeyQ.starting > 0 || KeyQ.list.Length) {
HudTip("⚠️ 작업 중 - 끝나면 다시 열어 주세요", 1500)
return
}
if (PopupManager.IsOpen) {
HudTip("⚠️ 고르기 창이 떠 있음 - 닫은 뒤 다시 열어 주세요", 1500)
return
}
if (SetWin.gui != "") {
try SetWin.c["tab"].Value := tab
SettingsTabChanged()
try WinActivate("ahk_id " SetWin.gui.Hwnd)
return
}
SetWin.prev := WinActive("A")
SetWin.hud0 := SettingsHudNow()
st := SettingsStateNow()
g := Gui("-MinimizeBox -MaximizeBox", "HK 설정 (v" ScriptVersion ")")
SetWin.gui := g, SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.reg := ""
SetWin.filling := true
try {
SettingsBuild(g, st, tab)
} catch Any as e {
SetWin.filling := false, SetWin.gui := ""
try g.Destroy()
throw e
}
SetWin.filling := false
SetWin.open := SettingsSig(SettingsCollect())
g.Show("Hide w880 h558")
pos := ""
try {
WinGetPos(, , &gw, &gh, g.Hwnd)
mon := ""
if (HudGui != "") {
WinGetPos(&hx, &hy, , , HudGui.Hwnd)
mon := HudMonitorWorkArea(hx + 20, hy + 10)
} else {
MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
mon := [l, t, r, b]
}
pos := SettingsWinPos(gw, gh, mon[1], mon[2], mon[3], mon[4])
}
g.Show(IsObject(pos) ? "x" pos[1] " y" pos[2] : "")
try Log("SET  설정 창 엶 (" from ")")
}
SettingsHudNow() {
global HudAlpha, HudFontNow, HudWidthPct, HudGui, HudPadNow
x := "", y := ""
if (HudGui != "")
try WinGetPos(&x, &y, , , HudGui.Hwnd)
return { alpha: HudAlpha, font: HudFontNow, pct: HudWidthPct, pad: HudPadNow, x: x, y: y }
}
SettingsWinPos(w, h, l, t, r, b) => [l + Max(0, (r - l - w) // 2), t + Max(0, (b - t - h) // 2)]
SettingsStateNow() {
global OptCurrent, HudAlpha, HudFontNow, HudWidthPct, HudClickThrough, HudPadNow
opt := Map()
for s in OptionSpecs()
opt[s.key] := (s.kind == "dec") ? SettingsDecText(OptionValue(OptCurrent, s.key))
: (s.kind == "key") ? KeyTbl.bind[s.act]
: OptionValue(OptCurrent, s.key)
rows := Map()
for sec in ["제품매핑", "증상목록", "이력셋"]
rows[sec] := SettingsCurrent(sec)
return { opt: opt, hud: { alpha: HudAlpha, font: HudFontNow, pct: HudWidthPct, ct: HudClickThrough, pad: HudPadNow }, rows: rows, send: SettingsCurrent("발송문구") }
}
SettingsDecText(v) {
try return RTrim(RegExReplace(Format("{:.2f}", v), "0+$"), ".")
return String(v)
}
SettingsBuild(g, st, tab) {
c := SetWin.c
g.OnEvent("Close", SettingsCancelEvt)
g.OnEvent("Escape", SettingsCancelEvt)
g.SetFont("s10", "Malgun Gothic")
c["tab"] := tb := g.Add("Tab3", "x8 y8 w864 h504", ["화면", "동작", "제품매핑", "증상", "이력셋", "발송문구", "창 등록", "단축키", "작업 단계"])
tb.OnEvent("Change", SettingsTabChanged)
Hint(x, y, w, h, text, bar := true) {
if (bar) {
g.Add("Text", "x" x " y" y " w3 h" h " Background" UiCol.SetAccent)
x += 12, w -= 12
}
g.SetFont("s9 c" UiCol.SetHint)
ctl := g.Add("Text", "x" x " y" y " w" w " h" h, KeyText(text))
g.SetFont("s10 norm cDefault")
return ctl
}
Lab(x, y, name, tail := "", tailW := 600) {
g.SetFont("s10 bold")
a := g.Add("Text", "x" x " y" y, KeyText(name))
g.SetFont("s10 norm")
if (tail == "")
return [a]
g.SetFont("s9 c" UiCol.SetHint)
b := g.Add("Text", "x+8 yp+2 w" tailW, KeyText(tail))
g.SetFont("s10 norm cDefault")
return [a, b]
}
SlideNum(sk, y, step := 1) {
r := SettingsSlideRange(sk), v := c[sk].Value
g.SetFont("s11 bold")
c[sk "N"] := g.Add("Edit", "x682 y" y " w80 h26 Number Center", v)
SetWin.numGiven[sk] := String(v)
ud := g.Add("UpDown", "Range" r[1] "-" r[2] " 0x80", v)
if (step != 1) {
acc := Buffer(8, 0), NumPut("UInt", 0, "UInt", step, acc)
try SendMessage(0x046B, 1, acc.Ptr, ud)
}
g.SetFont("s9 norm c" UiCol.SetHint)
c[sk "T"] := g.Add("Text", "x770 y" (y + 5) " w78", SettingsSlideTail(sk, v))
g.SetFont("s10 norm cDefault")
c[sk "N"].OnEvent("Change", SettingsSlideNumEdit.Bind(sk))
c[sk "N"].OnEvent("LoseFocus", SettingsSlideNumLeave.Bind(sk))
ud.OnEvent("Change", SettingsSlideNumLeave.Bind(sk, c[sk "N"]))
}
Line(y) => g.Add("Text", "x28 y" y " w820 h2 0x10")
Num(key, x, y, lo, hi) {
v := st.opt[key]
c["o_" key] := g.Add("Edit", "x" x " y" y " w90 Number", v)
c["u_" key] := g.Add("UpDown", "Range" lo "-" hi " 0x80", RegExMatch(String(v), "^\d+$") ? Integer(v) : lo)
return c["o_" key]
}
Adv(ctrl) => (SetWin.adv.Push(ctrl), ctrl.Visible := false, ctrl)
AdvAll(arr) {
for ctl in arr
Adv(ctl)
}
tb.UseTab(1)
Lab(28, 40, "정보창 투명도", "60~255 - 낮을수록 많이 비침", 500)
c["alpha"] := g.Add("Slider", "x22 y60 w650 h30 Range60-255 AltSubmit NoTicks Line5 Page20", st.hud.alpha)
c["alpha"].OnEvent("Change", SettingsAlphaSlide)
SlideNum("alpha", 62)
Lab(28, 96, "정보창 글자 크기", "8~24 - 정보창 높이는 글자에 맞춰 바뀜", 500)
c["font"] := g.Add("Slider", "x22 y116 w650 h30 Range8-24 AltSubmit NoTicks Line1 Page2", st.hud.font)
c["font"].OnEvent("Change", SettingsFontSlide)
SlideNum("font", 118)
Lab(28, 152, "정보창 너비", "70~200% - 넓히면 줄이 덜 넘어감", 500)
c["pct"] := g.Add("Slider", "x22 y172 w650 h30 Range70-200 AltSubmit NoTicks Line5 Page10", st.hud.pct)
c["pct"].OnEvent("Change", SettingsPctSlide)
SlideNum("pct", 174, 5)
g.SetFont("s10 bold")
c["ct"] := g.Add("Checkbox", "x28 y210 w400", "정보창 마우스 통과")
g.SetFont("s9 norm c" UiCol.SetHint)
g.Add("Text", "x48 y232 w410", "켜면 정보창이 마우스를 받지 않음 - 칸 복사·옮기기·우클릭도 안 됨")
g.SetFont("s10 norm cDefault")
c["ct"].Value := st.hud.ct ? 1 : 0
Lab(470, 212, "정보창 여백")
pads := []
for w in HudPadWords()
pads.Push(HudPadLabel(w))
c["pad"] := g.Add("DropDownList", "x548 y207 w130", pads)
SettingsPadShow(st.hud.pad)
c["pad"].OnEvent("Change", SettingsPadPick)
g.SetFont("s9 norm c" UiCol.SetHint)
g.Add("Text", "x690 y212 w158", "테두리와 글자 사이")
g.SetFont("s10 norm cDefault")
Line(258)
Lab(28, 268, "고르기 창 투명도", "F2 증상·F3 발송·F4 이력셋 고르기 창 - 120~255", 500)
c["o_팝업투명도"] := g.Add("Slider", "x22 y288 w650 h30 Range120-255 AltSubmit NoTicks Line5 Page20", st.opt["팝업투명도"])
c["o_팝업투명도"].OnEvent("Change", SettingsPopupSlide)
SlideNum("o_팝업투명도", 290)
Lab(28, 326, "고르기 창 모니터", "다음 고르기 창부터 · 상담 결과 추천 메뉴는 늘 상담 창 위", 600)
monIt := PopupMonItems(st.opt["팝업모니터"], PopupMonList(), MonitorGetPrimary())
SetWin.monVals := monIt.vals
c["o_팝업모니터"] := g.Add("DropDownList", "x28 y346 w420", monIt.items)
SettingsMonShow(st.opt["팝업모니터"])
Hint(28, 384, 820, 74, "정보창 투명도·글자·너비·여백은 바꾸면 정보창에 바로 보입니다. [저장]을 눌러야 남고, [취소]면 처음 모양으로 돌아갑니다. 고르기 창 투명도는 다음 창부터 바뀝니다."
. "`n정보창 쓰는 법: 칸을 누르면 그 값 복사 · 가운데를 끌면 자리 옮김 · 양쪽 끝을 끌면 너비 · 오른쪽 단추로 누르면 이 창"
. "`n마우스 통과를 켜면 정보창 왼쪽 끝에 보라 띠가 보입니다 (끄기·이 창 열기: 물결(~) 메뉴 [F9])")
tb.UseTab(2)
Lab(28, 40, "상담사 이름", "발송문구의 {상담사} 자리 - 비어 있으면 F3가 입력 전에 멈춤, 20자까지", 700)
c["o_상담사"] := g.Add("Edit", "x28 y60 w240 Limit20", st.opt["상담사"])
Lab(28, 96, "F3 처리결과", "F3 고르기 창 [F3]·[F4]가 고르는 처리결과 이름 - 비우면 건너뜀, 30자까지", 700)
c["o_처리결과"] := g.Add("Edit", "x28 y116 w240 Limit30", st.opt["처리결과"])
Hint(28, 154, 600, 20, "F1의 CSMS 조회 켜기·끄기는 '작업 단계' 탭에 있습니다", false)
Lab(28, 184, "상담 결과 추천 창 기다림", "초, 5~120", 180)
Num("추천대기초", 28, 204, 5, 120)
Lab(430, 184, "같은 F키 두 번 막기", "0~2000 - 1000 = 1초, 0 = 끔", 260)
Num("같은키간격", 430, 204, 0, 2000)
g.SetFont("s10 bold")
c["o_통화끝알림음"] := g.Add("Checkbox", "x28 y246 w300", "통화 끝 알림음")
g.SetFont("s9 norm c" UiCol.SetHint)
g.Add("Text", "x48 y268 w280", "소프트폰 '통화중' → '후처리'로 바뀌면 한 번")
g.SetFont("s10 norm cDefault")
c["o_통화끝알림음"].Value := st.opt["통화끝알림음"] ? 1 : 0
SetWin.sndItems := SoundListMerge(SoundMediaFiles(), st.opt["통화끝소리"])
c["o_통화끝소리"] := g.Add("DropDownList", "x340 y244 w300", SetWin.sndItems)
SettingsSoundShow(st.opt["통화끝소리"])
c["sndTry"] := g.Add("Button", "x650 y242 w120 h30", "▶ 들어 보기")
c["sndTry"].OnEvent("Click", SettingsSoundTry)
Line(290)
c["advBtn"] := g.Add("Button", "x28 y300 w220 h30", "▸ 고급 설정 펼치기")
c["advBtn"].OnEvent("Click", SettingsAdvToggle)
AdvAll(Lab(28, 342, "대기 배율", "0.5~3.0 - 느린 PC는 1.5처럼 크게", 300))
Adv(c["o_대기배율"] := g.Add("Edit", "x28 y362 w90", st.opt["대기배율"]))
AdvAll(Lab(28, 398, "F1 직전 고객 재확인", "초, 3~30", 200))
Adv(Num("재확인초", 28, 418, 3, 30)), Adv(c["u_재확인초"])
Adv(c["o_로그"] := g.Add("Checkbox", "x430 y342 w420", "실행 로그 남기기 (logs 폴더)"))
c["o_로그"].Value := st.opt["로그"] ? 1 : 0
AdvAll(Lab(430, 374, "로그 보관일", "1~365일", 200))
Adv(Num("로그보관일", 430, 394, 1, 365)), Adv(c["u_로그보관일"])
Adv(c["o_단계기록"] := g.Add("Checkbox", "x430 y430 w420", "자세한 기록 (화면을 기다린 시간도 로그에)"))
c["o_단계기록"].Value := st.opt["단계기록"] ? 1 : 0
tb.UseTab(3)
SettingsListBuild(g, "제품매핑", ["제품군", "검색단어", "제품(중) 위치", "제품(소) 위치"], [250, 250, 130, 130], st.rows["제품매핑"], 300)
Hint(22, 462, 836, 46, "줄을 고르면 아래 칸에서 고칩니다. 제품군 = CSMS 계약 목록의 제품군 이름 / 검색단어 = F2가 제품 검색 칸에 넣는 글 (예: 무선청소기 → 청소기, 비면 제품군 이름)"
. "`n위치 = 검색 결과 제품(중)·(소) 목록에서 몇 번째(1부터)")
tb.UseTab(4)
SettingsListBuild(g, "증상목록", ["고르기 창 이름", "검색어 (접수증상(소) 검색)"], [375, 375], st.rows["증상목록"], 11)
Hint(22, 462, 836, 46, "F2 증상 고르기 창에 위에서부터 F1~F11로 나옵니다 (11개까지 - 맨 앞 열이 그 키). 검색어가 비면 고르기 창 이름으로 검색합니다.")
tb.UseTab(5)
c["h_lv"] := lv := g.Add("ListView", "x22 y40 w260 h372 -Multi NoSortHdr", ["단축키 · 제목"])
lv.ModifyCol(1, 236)
lv.OnEvent("ItemSelect", SettingsHistSelect)
lv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(SetWin.c["h_body"]))
Lab(296, 40, "제목", "F4 고르기 창에 보이는 이름", 400)
c["h_title"] := g.Add("Edit", "x296 y60 w562")
c["h_title"].OnEvent("Change", SettingsHistEdit.Bind(1))
Lab(296, 92, "내용", "F4에서 고르면 붙여 넣는 글", 400)
c["h_body"] := g.Add("Edit", "x296 y112 w562 h226 Multi VScroll")
c["h_body"].OnEvent("Change", SettingsHistEdit.Bind(2))
Hint(296, 344, 562, 32, "{계약번호} {제품군} {고객명}/{이름} {전화번호}/{인입번호} = 지금 상담 값으로 바뀜 · {엔터} = 줄바꿈`n단축키는 목록 차례대로 F1~F12 (12개까지 - 위로·아래로 옮기면 단축키도 바뀜)")
Lab(296, 386, "재통화 문구", "이력셋 윗줄에 붙는 한 줄 · 60자까지", 470)
c["o_재통화문구"] := g.Add("Edit", "x296 y406 w562 Limit60", st.opt.Has("재통화문구") ? st.opt["재통화문구"] : "[재통화] {오늘} 고객요청")
Hint(296, 436, 562, 32, "Shift+F4로 고르면 이 한 줄 + 줄바꿈 + 이력셋 내용 · {오늘} = 오늘 월/일(11/10)`n이 칸에서는 {오늘}만 바뀜 (위 태그·{엔터}는 글자 그대로 들어감) · 비우면 이력셋만")
g.Add("Button", "x22 y418 w126 h30", "새 항목").OnEvent("Click", SettingsHistAdd)
g.Add("Button", "x156 y418 w126 h30", "지우기").OnEvent("Click", SettingsHistDel)
g.Add("Button", "x22 y452 w126 h30", "▲ 위로").OnEvent("Click", SettingsHistMove.Bind(-1))
g.Add("Button", "x156 y452 w126 h30", "▼ 아래로").OnEvent("Click", SettingsHistMove.Bind(1))
c["h_cnt"] := Hint(22, 488, 260, 18, "", false)
SetWin.hist := st.rows["이력셋"], SetWin.histSel := 1
SettingsHistFill()
tb.UseTab(6)
c["s_lv"] := slv := g.Add("ListView", "x22 y40 w260 h120 -Multi NoSortHdr -Hdr", ["항목"])
slv.ModifyCol(1, 236)
for t in ["제목", "내용", "납부방법 변경 줄"]
slv.Add(, t)
slv.OnEvent("ItemSelect", SettingsSendSelect)
slv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(SetWin.c["s_edit"]))
c["s_label"] := g.Add("Text", "x296 y40 w560", "")
c["s_edit"] := g.Add("Edit", "x296 y60 w562 h448 Multi VScroll")
c["s_edit"].OnEvent("Change", SettingsSendEdit)
Hint(22, 172, 260, 336, "{상담사} = 동작 탭의 상담사 이름`n`n납부방법 변경 줄: F3 고르기 창 [F2]·[F4]가 본문 첫 줄 뒤에 넣는 한 줄`n{제품군} = 계약 제품군 (비면 빠짐)`n`n제목·납부방법 변경 줄은 한 줄로 씁니다.")
SetWin.send := { title: st.send.title, body: st.send.body, pay: st.opt["납부방법줄"] }, SetWin.sendSel := 1
SettingsSendShow()
tb.UseTab(7)
Lab(28, 44, "상담 창", "세일즈포스", 300)
c["r_main"] := g.Add("Text", "x28 y66 w600", "")
g.Add("Button", "x660 y52 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("main"))
Lab(28, 112, "소프트폰")
c["r_soft"] := g.Add("Text", "x28 y134 w600", "")
g.Add("Button", "x660 y120 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("softphone"))
Lab(28, 180, "CSMS 창", "따로 띄운 CSMS 창일 때만", 300)
c["r_csms"] := g.Add("Text", "x28 y202 w600", "")
g.Add("Button", "x660 y188 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("csms"))
Hint(28, 248, 820, 60, "[다시 등록] 뒤 30초 안에 등록할 브라우저 창을 누르세요. 바로 등록되고 [저장]·[취소]와 상관없이 남습니다.`n(설정 창 밖에서는 브라우저 창을 누르고 Alt+Q) 맞는 창이 하나뿐이면 저절로 등록됩니다.`n2번 탭으로 쓰면 따로 띄운 CSMS 창은 닫으세요 (등록한 창에 CSMS가 없으면 2번 탭을 먼저 씀).")
SettingsRegShow()
tb.UseTab(8)
Lab(28, 40, "기능 키", "보조키 + 키", 300)
y := 64
for a in KeyActs() {
g.Add("Text", "x28 y" (y + 3) " w168", a.name)
c["m_" a.opt] := g.Add("DropDownList", "x198 y" y " w104", SettingsKeyModTexts())
c["o_" a.opt] := g.Add("DropDownList", "x308 y" y " w76", SettingsKeyBaseTexts(a.id))
SettingsKeyShow(a.opt, st.opt.Has(a.opt) ? st.opt[a.opt] : a.def)
y += 28
}
Lab(420, 40, "고르기 창 번호 키", "고르기 창 줄 1~12번", 300)
Loop 12 {
i := A_Index, x := (i <= 6) ? 420 : 562, yy := 64 + Mod(i - 1, 6) * 30
g.Add("Text", "x" x " y" (yy + 3) " w40", i "번")
c["o_키_팝업" i] := g.Add("DropDownList", "x" (x + 42) " y" yy " w84", SettingsKeyBaseTexts("P" i))
SettingsKeyShow("키_팝업" i, st.opt.Has("키_팝업" i) ? st.opt["키_팝업" i] : "F" i)
}
g.Add("Button", "x704 y64 w150 h30", "F1~F12로").OnEvent("Click", (*) => SettingsKeyPopSet(1))
g.Add("Button", "x704 y100 w150 h30", "숫자 1~0·-·=로").OnEvent("Click", (*) => SettingsKeyPopSet(2))
g.SetFont("s9 c" UiCol.SetHint)
g.Add("Text", "x420 y252 w3 h150 Background" UiCol.SetAccent)
g.Add("Text", "x432 y252 w420 h150", "모든 고르기 창(증상·이력셋·발송·추천·물결 메뉴·창 등록 메뉴)의 줄 번호 키입니다. 줄 앞 표시와 이력셋·증상 차례(1번째 줄 = 1번 키)는 그대로 따라갑니다."
. "`n번호 키는 F1~F4 작업·정보창·일시정지·HK 다시 켜기 키와 같아도 됩니다 (고르기 창이 떠 있으면 번호)."
. "`n숫자판(Num) 키는 NumLock이 켜져 있을 때만 됩니다. 숫자 키는 고르기 창이 떠 있을 때·작업 중 미리 누를 때만 HK가 받습니다."
. "`nShift+F4(재통화) 고르기 창은 그 키의 보조키를 쥔 채 누른 번호 키도 그 줄을 고릅니다.")
g.Add("Text", "x28 y432 w3 h70 Background" UiCol.SetAccent)
g.Add("Text", "x40 y432 w812 h70", "[저장]하면 바로 바뀝니다. 작업을 옮긴 원래 키는 HK가 고르기 창이 떠 있을 때·작업 중 미리 누를 때만 받고, 평소에는 다른 프로그램으로 갑니다."
. "`n고를 수 없는 키: 같은 키 두 번 · " KeyBlockedText() " · 번호 키 = Shift+F1·Shift+F2·Shift+F4·창 등록·물결·비상 중지 키"
. "`n설정 창 안 Esc(= [취소])와 확인창의 Enter·Esc는 Windows 키 그대로입니다.")
g.SetFont("s10 norm cDefault")
tb.UseTab(9)
stPos := Map("F1", [28, 40], "F3", [28, 232], "F2", [440, 40])
stTail := Map("F1", "콜대기 → 세일즈포스 → CSMS", "F2", "계약번호 → 상담 화면 → 제품 → 증상", "F3", "발송 고르기 창에서 고른 뒤")
for act in ["F1", "F2", "F3"] {
x := stPos[act][1], y := stPos[act][2]
Lab(x, y, act, stTail[act], 330)
for sp in StageSpecs() {
if (sp.act != act)
continue
dep := 0, par := sp.par
while (par != "")
dep++, par := StageSpec(par).par
y += 26
c["o_" sp.key] := g.Add("Checkbox", "x" (x + dep * 22) " y" y " w" (400 - dep * 22), KeyText(sp.name))
c["o_" sp.key].Value := st.opt[sp.key] ? 1 : 0
c["o_" sp.key].OnEvent("Click", SettingsStageGray)
}
}
Hint(28, 380, 820, 112, "체크를 풀면 그 단계를 하지 않고 건너뜁니다 (실행 로그에 '구간 꺼짐' 한 줄 - 안내 글은 그대로). 앞 단계를 풀면 그 결과가 필요한 아래 칸도 회색이 되어 함께 하지 않습니다."
. "`n[저장]·보내기는 앞 단계가 꺼지면 함께 꺼져 누르지 않습니다. 상담 창 열기·화면 확인·서랍 열기처럼 바탕이 되는 일은 따로 끄지 않습니다 (필요한 단계가 켜져 있으면 함)."
. "`nShift+F1은 F1의 '세일즈포스 고객정보 읽기'부터 같은 칸을 따릅니다 (CSMS 화면에서 누른 Shift+F1은 상관없음). [저장]하면 다음 작업부터 바뀝니다.")
SettingsStageGray()
tb.UseTab()
c["def"] := g.Add("Button", "x8 y520 w170 h30", "이 탭 기본값으로")
c["def"].OnEvent("Click", SettingsTabDefault)
g.SetFont("s9 c" UiCol.SetErr)
c["err"] := g.Add("Text", "x186 y527 w374 h20 +0x408C", "")
g.SetFont("s10 norm cDefault")
SetWin.errText := "", SetWin.lineCol := UiCol.SetErr
g.Add("Button", "x568 y520 w96 h30", "적용(&A)").OnEvent("Click", SettingsApply)
g.SetFont("s10 bold")
g.Add("Button", "x672 y520 w96 h30", "저장(&S)").OnEvent("Click", SettingsSave)
g.SetFont("s10 norm")
g.Add("Button", "x776 y520 w96 h30", "취소").OnEvent("Click", SettingsCancelEvt)
for k in ["h_lv", "s_lv"]
try DllCall("uxtheme\SetWindowTheme", "Ptr", c[k].Hwnd, "Str", "Explorer", "Ptr", 0)
for sec, le in SetWin.le
try DllCall("uxtheme\SetWindowTheme", "Ptr", le.lv.Hwnd, "Str", "Explorer", "Ptr", 0)
tb.Value := tab
SettingsTabChanged()
}
SettingsListBuild(g, sec, cols, widths, rows, maxN) {
n := cols.Length
hdr := [(sec == "증상목록") ? (KeyTbl.def ? "F키" : "키") : "#"]
for col in cols
hdr.Push(col)
lv := g.Add("ListView", "x22 y40 w836 h334 -Multi Grid NoSortHdr", hdr)
lv.ModifyCol(1, 50)
for w in widths
lv.ModifyCol(A_Index + 1, w)
le := { sec: sec, lv: lv, eds: [], n: n, max: maxN, cnt: "" }
SetWin.le[sec] := le
lv.OnEvent("ItemSelect", SettingsLvSelect.Bind(sec))
lv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(le.eds[1]))
x := 22
for col in cols {
i := A_Index
isPos := (n == 4 && i >= 3)
w := isPos ? 100 : (n == 4 ? 250 : 400)
g.Add("Text", "x" x " y380 w" (w + (isPos ? 20 : 10)), col)
ed := g.Add("Edit", "x" x " y398 w" w (isPos ? " Number" : ""))
if (isPos)
g.Add("UpDown", "Range1-99 0x80", 1)
ed.OnEvent("Change", SettingsLvChange.Bind(sec, i))
le.eds.Push(ed)
x += w + (isPos ? 30 : 10)
}
g.Add("Button", "x22 y428 w100 h30", "새 줄").OnEvent("Click", SettingsLvAdd.Bind(sec))
g.Add("Button", "x128 y428 w100 h30", "지우기").OnEvent("Click", SettingsLvDel.Bind(sec))
g.Add("Button", "x234 y428 w100 h30", "▲ 위로").OnEvent("Click", SettingsLvMove.Bind(sec, -1))
g.Add("Button", "x340 y428 w100 h30", "▼ 아래로").OnEvent("Click", SettingsLvMove.Bind(sec, 1))
g.SetFont("s9 c" UiCol.SetHint)
le.cnt := g.Add("Text", "x458 y434 w400 h20 Right", "")
g.SetFont("s10 norm cDefault")
SettingsLvFill(le, rows)
}
SettingsLvKey(sec, i) => (sec == "증상목록") ? KeyPopLab(i) : String(i)
SettingsCountText(sec, sel, total, max) {
if (sec == "증상목록" || sec == "이력셋")
return total "개 / 최대 " max "개"
return sel ? "고른 줄 " sel " / 전체 " total : "전체 " total "줄"
}
SettingsLvRenum(le) {
Loop le.lv.GetCount()
le.lv.Modify(A_Index, "Col1", SettingsLvKey(le.sec, A_Index))
}
SettingsLvFill(le, rows) {
was := SetWin.filling
SetWin.filling := true
try {
le.lv.Delete()
for r in rows {
f := [SettingsLvKey(le.sec, A_Index)]
Loop le.n
f.Push((A_Index <= r.Length) ? String(r[A_Index]) : "")
le.lv.Add(, f*)
}
if (le.lv.GetCount())
le.lv.Modify(1, "Select Focus Vis")
} finally SetWin.filling := was
SettingsLvShow(le)
}
SettingsLvShow(le) {
row := le.lv.GetNext(0)
was := SetWin.filling
SetWin.filling := true
try {
for ed in le.eds {
ed.Value := row ? le.lv.GetText(row, A_Index + 1) : ""
ed.Enabled := row ? true : false
}
if (le.HasOwnProp("cnt") && IsObject(le.cnt))
le.cnt.Value := SettingsCountText(le.sec, row, le.lv.GetCount(), le.max)
} finally SetWin.filling := was
}
SettingsLvSelect(sec, lv, item, selected) {
if (SetWin.filling || !SetWin.le.Has(sec))
return
SettingsLvShow(SetWin.le[sec])
}
SettingsLvChange(sec, col, ctrl, *) {
if (SetWin.filling || !SetWin.le.Has(sec))
return
le := SetWin.le[sec]
if (row := le.lv.GetNext(0))
le.lv.Modify(row, "Col" (col + 1), ctrl.Value)
}
SettingsLvAdd(sec, *) {
le := SetWin.le[sec]
if (le.lv.GetCount() >= le.max) {
SettingsNote((sec == "증상목록") ? "⚠️ 증상은 11개까지 (F1~F11)" : "⚠️ 더 넣을 수 없음 (" le.max "줄까지)", 2000)
return
}
was := SetWin.filling
SetWin.filling := true
try {
key := SettingsLvKey(sec, le.lv.GetCount() + 1)
row := (le.n == 4) ? le.lv.Add(, key, "", "", "1", "1") : le.lv.Add(, key, "", "")
le.lv.Modify(0, "-Select")
le.lv.Modify(row, "Select Focus Vis")
} finally SetWin.filling := was
SettingsLvShow(le)
try le.eds[1].Focus()
}
SettingsLvDel(sec, *) {
le := SetWin.le[sec]
if !(row := le.lv.GetNext(0))
return
vals := []
Loop le.n
vals.Push(le.lv.GetText(row, A_Index + 1))
if !SettingsRowBlank(vals, le.n) {
nm := FitOneLine(vals[1], 20)
where := (sec == "증상목록") ? "[증상] F" row " 줄" : "[제품매핑] " row "번째 줄"
if (SettingsMsg(where ((nm != "") ? " '" nm "'" : "") "을(를) 지울까요?`n([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
return
}
was := SetWin.filling
SetWin.filling := true
try {
le.lv.Delete(row)
SettingsLvRenum(le)
if (n := le.lv.GetCount())
le.lv.Modify(Min(row, n), "Select Focus Vis")
} finally SetWin.filling := was
SettingsLvShow(le)
}
SettingsRowBlank(vals, n) {
for v in vals {
if (n == 4 && A_Index >= 3)
continue
if (Trim(String(v)) != "")
return false
}
return true
}
SettingsLvMove(sec, d, *) {
le := SetWin.le[sec]
if !(row := le.lv.GetNext(0))
return
to := row + d
if (to < 1 || to > le.lv.GetCount())
return
a := [], b := []
Loop le.n
a.Push(le.lv.GetText(row, A_Index + 1)), b.Push(le.lv.GetText(to, A_Index + 1))
was := SetWin.filling
SetWin.filling := true
try {
Loop le.n
le.lv.Modify(row, "Col" (A_Index + 1), b[A_Index]), le.lv.Modify(to, "Col" (A_Index + 1), a[A_Index])
le.lv.Modify(0, "-Select")
le.lv.Modify(to, "Select Focus Vis")
} finally SetWin.filling := was
SettingsLvShow(le)
}
SettingsLvRows(le) {
rows := []
Loop le.lv.GetCount() {
i := A_Index, r := []
Loop le.n
r.Push(le.lv.GetText(i, A_Index + 1))
rows.Push(r)
}
return rows
}
SettingsFocusEdit(ctl, selAll := false) {
try {
if !ctl.Enabled
return
ctl.Focus()
if (selAll)
SendMessage(0x00B1, 0, -1, ctl)
}
}
SettingsHistFill() {
lv := SetWin.c["h_lv"]
was := SetWin.filling
SetWin.filling := true
try {
lv.Delete()
for r in SetWin.hist
lv.Add(, "[" KeyPopLab(A_Index) "] " FitOneLine(r[1], 40))
} finally SetWin.filling := was
n := SetWin.hist.Length
SetWin.histSel := n ? Min(Max(SetWin.histSel, 1), n) : 0
SettingsHistShow()
}
SettingsHistShow() {
c := SetWin.c, i := SetWin.histSel
was := SetWin.filling
SetWin.filling := true
try {
if (i) {
c["h_lv"].Modify(0, "-Select")
c["h_lv"].Modify(i, "Select Focus Vis")
}
c["h_title"].Value := i ? SetWin.hist[i][1] : ""
c["h_body"].Value := i ? SetWin.hist[i][2] : ""
c["h_title"].Enabled := c["h_body"].Enabled := i ? true : false
if c.Has("h_cnt")
c["h_cnt"].Value := SettingsCountText("이력셋", i, SetWin.hist.Length, 12)
} finally SetWin.filling := was
}
SettingsHistSelect(lv, item, selected) {
if (SetWin.filling || !selected)
return
SetWin.histSel := item
SettingsHistShow()
}
SettingsHistEdit(which, ctrl, *) {
if (SetWin.filling || !(i := SetWin.histSel))
return
SetWin.hist[i][which] := ctrl.Value
if (which == 1)
SetWin.c["h_lv"].Modify(i, , "[" KeyPopLab(i) "] " FitOneLine(ctrl.Value, 40))
}
SettingsHistAdd(*) {
if (SetWin.hist.Length >= 12) {
SettingsNote("⚠️ 이력셋은 12개까지 (F1~F12)", 2000)
return
}
SetWin.hist.Push(["새 이력셋", ""])
SetWin.histSel := SetWin.hist.Length
SettingsHistFill()
SettingsFocusEdit(SetWin.c["h_title"], true)
}
SettingsHistDel(*) {
if !(i := SetWin.histSel)
return
r := SetWin.hist[i], t := Trim(r[1])
if !((t == "" || t == "새 이력셋") && Trim(r[2], " `t`r`n") == "") {
if (SettingsMsg("[" KeyPopLab(i) "] " ((t != "") ? FitOneLine(t, 20) : "(제목 없음)") "을(를) 지울까요?`n([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
return
}
SetWin.hist.RemoveAt(i)
SettingsHistFill()
}
SettingsHistMove(d, *) {
i := SetWin.histSel, to := i + d
if (!i || to < 1 || to > SetWin.hist.Length)
return
t := SetWin.hist[i], SetWin.hist[i] := SetWin.hist[to], SetWin.hist[to] := t
SetWin.histSel := to
SettingsHistFill()
}
SettingsSendShow() {
static labels := ["제목 (발송업무 '제목' 칸 - 한 줄)", "내용 (발송업무 '내용' 칸)", "납부방법 변경 줄 (F3 고르기 창 [F2]·[F4] - 본문 첫 줄 뒤에 들어가는 한 줄)"]
c := SetWin.c, i := SetWin.sendSel
was := SetWin.filling
SetWin.filling := true
try {
c["s_lv"].Modify(0, "-Select")
c["s_lv"].Modify(i, "Select Focus")
c["s_label"].Value := KeyText(labels[i])
c["s_edit"].Value := (i == 1) ? SetWin.send.title : (i == 2) ? SetWin.send.body : SetWin.send.pay
} finally SetWin.filling := was
}
SettingsSendSelect(lv, item, selected) {
if (SetWin.filling || !selected)
return
SetWin.sendSel := item
SettingsSendShow()
}
SettingsSendEdit(ctrl, *) {
if SetWin.filling
return
switch SetWin.sendSel {
case 1: SetWin.send.title := ctrl.Value
case 2: SetWin.send.body := ctrl.Value
case 3: SetWin.send.pay := ctrl.Value
}
}
SettingsAlphaSlide(ctrl, info, keepEdit := false) {
global HudAlpha, HudGui
v := ctrl.Value
SettingsSlideNumShow("alpha", keepEdit)
if (v != HudAlpha) {
HudAlpha := v
if (HudGui != "")
try WinSetTransparent(HudAlpha, HudGui.Hwnd)
}
}
SettingsFontSlide(ctrl, info, keepEdit := false) {
SettingsSlideNumShow("font", keepEdit)
if (info != 5)
SetTimer(SettingsLookApply, -150)
}
SettingsPctSlide(ctrl, info, keepEdit := false) {
v := HudSnapPct(ctrl.Value)
if (info != 5) {
if (ctrl.Value != v)
try ctrl.Value := v
SetTimer(SettingsLookApply, -150)
}
SettingsSlideNumShow("pct", keepEdit, v)
}
SettingsPopupSlide(ctrl, info, keepEdit := false) {
SettingsSlideNumShow("o_팝업투명도", keepEdit)
}
SettingsSlideRange(sk) => (sk == "alpha") ? [60, 255] : (sk == "font") ? [8, 24] : (sk == "pct") ? [70, 200] : [120, 255]
SettingsSlideTail(sk, v) {
if (sk == "font")
return ""
if (sk == "pct")
return "%"
try return "진하기 " Round(Integer(v) / 255 * 100) "%"
return ""
}
SettingsSlideNumShow(sk, keepEdit := false, val := "") {
c := SetWin.c
if !(c.Has(sk) && c.Has(sk "N"))
return
v := (val != "") ? val : c[sk].Value
if (!keepEdit) {
SetWin.numGiven[sk] := String(v)
if (String(c[sk "N"].Value) != String(v))
try c[sk "N"].Value := v
}
if c.Has(sk "T")
try c[sk "T"].Value := SettingsSlideTail(sk, v)
}
SettingsSlideNumEdit(sk, ctrl, *) {
if (SetWin.filling || !SetWin.c.Has(sk))
return
t := Trim(ctrl.Value)
if !RegExMatch(t, "^\d{1,4}$")
return
v := Integer(t), r := SettingsSlideRange(sk), s := SetWin.c[sk]
cur := (sk == "pct") ? HudSnapPct(s.Value) : s.Value
if (v < r[1] || v > r[2] || String(cur) == String(v))
return
try s.Value := v
SetWin.numGiven[sk] := String(v)
SettingsSlideFire(sk, true)
}
SettingsSlideNumLeave(sk, ctrl, *) {
if (SetWin.filling || !SetWin.c.Has(sk))
return
s := SetWin.c[sk], r := SettingsSlideRange(sk), t := Trim(ctrl.Value)
if (SetWin.numGiven.Has(sk) && SetWin.numGiven[sk] == t) {
SettingsSlideNumShow(sk)
return
}
v := RegExMatch(t, "^\d{1,4}$") ? Max(r[1], Min(r[2], Integer(t))) : s.Value
if (sk == "pct")
v := HudSnapPct(v)
if (String(s.Value) != String(v)) {
try s.Value := v
SettingsSlideFire(sk, false)
} else
SettingsSlideNumShow(sk)
}
SettingsSlideFire(sk, keepEdit) {
s := SetWin.c[sk]
switch sk {
case "alpha": SettingsAlphaSlide(s, 4, keepEdit)
case "font":  SettingsFontSlide(s, 4, keepEdit)
case "pct":   SettingsPctSlide(s, 4, keepEdit)
default:      SettingsPopupSlide(s, 4, keepEdit)
}
}
SettingsLookApply() {
if (SetWin.gui == "")
return
font := 0, pct := 0
try font := SetWin.c["font"].Value, pct := HudSnapPct(SetWin.c["pct"].Value)
if (font < 8 || font > 24 || !pct)
return
pad := SettingsPadName()
maxPct := HudScreenMaxPct(font, pad)
if (maxPct && pct > maxPct) {
pct := maxPct
try SetWin.c["pct"].Value := pct
SettingsSlideNumShow("pct")
SettingsNote("⚠️ 정보창 너비는 화면 너비까지만 (" pct "%)", 2000)
try Log("HUD  너비 화면 너비까지만 -> " pct "%")
}
HudApplySize(font, pct, false, pad)
}
SettingsPadShow(w) {
w := HudPadNorm(w)
for i, x in HudPadWords()
if (x == w)
try SetWin.c["pad"].Value := i
}
SettingsPadName() {
if !SetWin.c.Has("pad")
return ""
i := 0
try i := SetWin.c["pad"].Value
ws := HudPadWords()
return (IsInteger(i) && i >= 1 && i <= ws.Length) ? ws[i] : "아주좁게"
}
SettingsPadPick(ctrl, *) {
if (SetWin.filling)
return
SettingsLookApply()
}
SettingsAdvToggle(*) {
SetWin.advOn := !SetWin.advOn
for ctl in SetWin.adv
try ctl.Visible := SetWin.advOn
try SetWin.c["advBtn"].Text := SetWin.advOn ? "▾ 고급 설정 접기" : "▸ 고급 설정 펼치기"
}
SettingsTabChanged(*) {
if (SetWin.gui == "")
return
t := 0
try t := SetWin.c["tab"].Value
try SetWin.c["def"].Enabled := (t != 7)
if (t == 7)
SettingsRegShow()
}
SettingsTabName(t) {
static names := ["화면", "동작", "제품매핑", "증상", "이력셋", "발송문구", "창 등록", "단축키", "작업 단계"]
return (t >= 1 && t <= names.Length) ? names[t] : ""
}
SettingsTabDefault(*) {
global HudAlphaDef, HudFontSize
c := SetWin.c
t := c["tab"].Value
if (t == 7)
return
if (SettingsMsg("[" SettingsTabName(t) "] 탭을 기본값으로 바꿀까요?`n지금 칸의 값이 기본값으로 바뀝니다 ([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
return
SetWin.filling := true
try {
switch t {
case 1:
c["alpha"].Value := HudAlphaDef, c["font"].Value := HudFontSize, c["pct"].Value := 100
c["ct"].Value := 0
SettingsPadShow("아주좁게")
SettingsSetOpt("팝업투명도"), SettingsSetOpt("팝업모니터")
for sk in ["alpha", "font", "pct", "o_팝업투명도"]
SettingsSlideNumShow(sk)
case 2:
for s in OptionSpecs()
if (SettingsOptTab(s.key) == 2 && s.key != "상담사")
SettingsSetOpt(s.key)
case 3:
SettingsLvFill(SetWin.le["제품매핑"], SettingsDefault("제품매핑"))
case 4:
SettingsLvFill(SetWin.le["증상목록"], SettingsDefault("증상목록"))
case 5:
SetWin.hist := SettingsDefault("이력셋"), SetWin.histSel := 1
SettingsHistFill()
SettingsSetOpt("재통화문구")
case 6:
d := SettingsDefault("발송문구")
SetWin.send := { title: d.title, body: d.body, pay: OptionValue(Map(), "납부방법줄") }
SettingsSendShow()
case 8:
for s in OptionSpecs()
if (s.kind == "key")
SettingsSetOpt(s.key)
case 9:
for s in OptionSpecs()
if (SettingsOptTab(s.key) == 9)
SettingsSetOpt(s.key)
SettingsStageGray()
}
} finally SetWin.filling := false
if (t == 1) {
SettingsAlphaSlide(c["alpha"], 4)
SettingsLookApply()
}
SettingsNote("ℹ️ [" SettingsTabName(t) "] 탭을 기본값으로 - [저장]해야 남음", 2500)
}
SettingsKeyModTexts() {
arr := []
for m in KeyModList()
arr.Push(m[1])
return arr
}
SettingsKeyBaseTexts(id) {
arr := []
for b in KeyChoices(id)
arr.Push(KeyBaseLabel(b))
return arr
}
SettingsKeySpec(optKey) {
for s in OptionSpecs()
if (s.key == optKey)
return s
return ""
}
SettingsKeyShow(optKey, spec) {
c := SetWin.c, s := SettingsKeySpec(optKey)
if !IsObject(s) || !c.Has("o_" optKey)
return
p := KeySpecParse(String(spec))
if !KeySpecOk(s.act, String(spec))
p := KeySpecParse(s.def)
if c.Has("m_" optKey) {
for m in KeyModList()
if (m[2] == p.mod)
c["m_" optKey].Value := A_Index
}
for b in KeyChoices(s.act)
if (b == p.key)
c["o_" optKey].Value := A_Index
}
SettingsKeyCollect(s) {
c := SetWin.c, d := KeySpecParse(s.def)
mod := d.mod
if c.Has("m_" s.key) {
i := c["m_" s.key].Value, mods := KeyModList()
mod := (i >= 1 && i <= mods.Length) ? mods[i][2] : d.mod
} else
mod := ""
i := c["o_" s.key].Value, ch := KeyChoices(s.act)
return mod ((i >= 1 && i <= ch.Length) ? ch[i] : d.key)
}
SettingsKeyPopSet(which, *) {
static sets := [["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"], ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]]
if (SetWin.gui == "")
return
Loop 12
SettingsKeyShow("키_팝업" A_Index, sets[which][A_Index])
SettingsNote("ℹ️ 고르기 창 번호 키를 " ((which == 1) ? "F1~F12" : "숫자 1~0·-·=") "로 - [저장]해야 남음", 2500, true)
}
SettingsSetOpt(key) {
c := SetWin.c
if !c.Has("o_" key)
return
if (SubStr(key, 1, 2) == "키_") {
if IsObject(s := SettingsKeySpec(key))
SettingsKeyShow(key, s.def)
return
}
v := OptionValue(Map(), key)
if (key == "통화끝소리") {
SettingsSoundShow(v)
return
}
if (key == "팝업모니터") {
SettingsMonShow(v)
return
}
for s in OptionSpecs()
if (s.key == key)
v := (s.kind == "onoff") ? (v ? 1 : 0) : (s.kind == "dec") ? SettingsDecText(v) : v
c["o_" key].Value := v
}
SettingsOptAdv(key) => (key == "대기배율" || key == "재확인초" || key == "로그보관일" || key == "로그" || key == "단계기록")
SettingsOptTab(key) => (key == "팝업투명도" || key == "팝업모니터") ? 1 : (key == "납부방법줄") ? 6 : (key == "재통화문구") ? 5 : (SubStr(key, 1, 2) == "키_") ? 8 : (key == "CSMS조회" || SubStr(key, 1, 3) == "구간_") ? 9 : 2
SettingsStageGray(*) {
c := SetWin.c, now := Map()
for sp in StageSpecs()
if c.Has("o_" sp.key)
now[sp.key] := c["o_" sp.key].Value ? true : false
for sp in StageSpecs()
if c.Has("o_" sp.key)
c["o_" sp.key].Enabled := StageOnIn(now, sp.par)
}
SettingsOptName(key) {
if (SubStr(key, 1, 2) == "키_" && IsObject(s := SettingsKeySpec(key)))
return KeyShortName(s.act)
switch key {
case "팝업투명도": return "고르기 창 투명도"
case "팝업모니터": return "고르기 창 모니터"
case "추천대기초": return "추천 창 기다림"
case "로그보관일": return "로그 보관일"
case "대기배율":   return "대기 배율"
case "재확인초":   return "직전 고객 재확인"
case "처리결과":   return KeyText("F3 처리결과")
case "같은키간격": return "같은 F키 두 번 막기 간격"
case "상담사":     return "상담사 이름"
case "납부방법줄": return "납부방법 변경 줄"
case "재통화문구": return "재통화 문구"
case "통화끝알림음": return "통화 끝 알림음"
case "통화끝소리": return "통화 끝 알림 소리"
}
return key
}
SoundMediaFiles() {
out := []
try {
Loop Files, A_WinDir "\Media\*.wav"
out.Push(A_LoopFileName)
}
return out
}
SoundListMerge(files, cur) {
if (Trim(cur) == "")
cur := "Speech Off.wav"
s := "", seen := Map(), seen.CaseSense := "Off"
for f in files
if !seen.Has(f)
seen[f] := true, s .= ((s != "") ? "`n" : "") f
s := Sort(s, "C0")
out := []
for x in [cur, "Speech Off.wav"]
if !seen.Has(x)
seen[x] := true, out.Push(x)
if (s != "")
for f in StrSplit(s, "`n")
out.Push(f)
return out
}
SettingsSoundShow(name) {
c := SetWin.c
if !c.Has("o_통화끝소리")
return
if (Trim(name) == "")
name := "Speech Off.wav"
for i, it in SetWin.sndItems
if (it = name) {
c["o_통화끝소리"].Value := i
return
}
}
SettingsSoundName() {
i := 0
try i := SetWin.c["o_통화끝소리"].Value
return (IsInteger(i) && i >= 1 && i <= SetWin.sndItems.Length) ? SetWin.sndItems[i] : "Speech Off.wav"
}
SettingsSoundTry(*) {
if (SetWin.gui == "")
return
SoftEndPlay(SettingsSoundName())
}
PopupMonPick(sel, mons, prim, mainPt := 0, mousePt := 0) {
sel := Trim(String(sel))
if RegExMatch(sel, "^\d{1,2}$")
return (Integer(sel) >= 1 && Integer(sel) <= mons.Length) ? Integer(sel) : prim
pt := (sel == "상담창") ? mainPt : (sel == "마우스") ? mousePt : 0
if IsObject(pt)
for i, m in mons
if (pt[1] >= m[1] && pt[1] < m[3] && pt[2] >= m[2] && pt[2] < m[4])
return i
return prim
}
PopupMonLabel(i, mons, prim) {
m := mons[i], where := "주"
if (i != prim && prim >= 1 && prim <= mons.Length) {
p := mons[prim]
where := (m[1] >= p[3]) ? "주 모니터 오른쪽" : (m[3] <= p[1]) ? "주 모니터 왼쪽" : (m[2] >= p[4]) ? "주 모니터 아래" : (m[4] <= p[2]) ? "주 모니터 위" : "주 모니터와 겹침"
}
return i "번 모니터 (" where " · " (m[3] - m[1]) "x" (m[4] - m[2]) ")"
}
PopupMonItems(cur, mons, prim) {
items := ["주 모니터", "상담 창이 있는 모니터 (기본)", "마우스가 있는 모니터"], vals := ["주", "상담창", "마우스"]
for i, m in mons
items.Push(PopupMonLabel(i, mons, prim)), vals.Push(String(i))
cur := Trim(String(cur))
if RegExMatch(cur, "^\d{1,2}$") {
cur := String(Integer(cur))
if (Integer(cur) > mons.Length)
items.Push(cur "번 모니터 (지금 없음 - 주 모니터에 뜸)"), vals.Push(cur)
}
return { items: items, vals: vals }
}
PopupMonList() {
mons := []
Loop MonitorGetCount() {
MonitorGet(A_Index, &ml, &mt, &mr, &mb)
mons.Push([ml, mt, mr, mb])
}
return mons
}
PopupMonWork(sel) {
global TargetChromeHwnd
static lastIdx := 0
try {
sel := Trim(String(sel))
if (sel == "" || sel == "주") {
lastIdx := 0
return 0
}
mons := PopupMonList(), prim := MonitorGetPrimary()
mainPt := 0, mousePt := 0
if (sel == "상담창" && TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) {
rc := GetWinRect(TargetChromeHwnd)
mainPt := [(rc[1] + rc[3]) // 2, (rc[2] + rc[4]) // 2]
} else if (sel == "마우스") {
cp := Buffer(8, 0)
if DllCall("GetCursorPos", "Ptr", cp)
mousePt := [NumGet(cp, 0, "Int"), NumGet(cp, 4, "Int")]
}
i := PopupMonPick(sel, mons, prim, mainPt, mousePt)
if (i != lastIdx) {
lastIdx := i
Log("POP  팝업 모니터 " i "번" ((i == prim) ? " (주)" : "") " - 설정 '" sel "' · 모니터 " mons.Length "개")
}
if (i == prim)
return 0
MonitorGetWorkArea(i, &l, &t, &r, &b)
return [l, t, r, b]
}
return 0
}
SettingsMonShow(v) {
c := SetWin.c
if !c.Has("o_팝업모니터")
return
v := Trim(String(v))
if RegExMatch(v, "^\d{1,2}$")
v := String(Integer(v))
for i, x in SetWin.monVals
if (x == v) {
c["o_팝업모니터"].Value := i
return
}
c["o_팝업모니터"].Value := 1
}
SettingsMonName() {
i := 0
try i := SetWin.c["o_팝업모니터"].Value
return (IsInteger(i) && i >= 1 && i <= SetWin.monVals.Length) ? SetWin.monVals[i] : "주"
}
SettingsRegShow() {
global TargetChromeHwnd, SoftphoneChromeHwnd
if (SetWin.gui == "")
return
for k, h in Map("r_main", TargetChromeHwnd, "r_soft", SoftphoneChromeHwnd, "r_csms", CsmsRegHwnd()) {
opt := (k == "r_csms" && !h)
txt := opt ? "– 등록 안 됨 - 2번 탭으로 씀 (따로 띄운 CSMS 창이면 [다시 등록])" : SettingsRegText(h)
try {
SetWin.c[k].SetFont("c" ((SubStr(txt, 1, 1) == "✓") ? UiCol.SetRegOk : opt ? UiCol.SetHint : UiCol.SetRegNo))
SetWin.c[k].Value := txt
}
}
}
SettingsRegText(hwnd) {
if !(hwnd && WinExist("ahk_id " hwnd))
return "✗ 등록 안 됨 - [다시 등록]을 눌러 주세요"
title := ""
try title := WinGetTitle("ahk_id " hwnd)
return "✓ 등록됨 - " FitOneLine(title, 30)
}
SettingsRegStart(kind) {
SetWin.reg := { kind: kind, tick: A_TickCount, busy: false, skip: 0 }
SettingsNote("ℹ️ 등록할 브라우저 창을 누르세요 (30초)", 3000)
SetTimer(SettingsRegTick, 250)
}
SettingsRegTick() {
global IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
r := SetWin.reg
if (!IsObject(r) || SetWin.gui == "") {
SetTimer(SettingsRegTick, 0)
SetWin.reg := ""
return
}
if (A_TickCount - r.tick > 30000) {
SetTimer(SettingsRegTick, 0)
SetWin.reg := ""
SettingsNote("❌ 등록 안 함 (30초 지남)", 2000)
return
}
if (IsMacroRunning || IsConfirming || PopupManager.IsOpen) {
r.busy := true
return
}
act := WinActive("A")
if (r.busy) {
r.busy := false, r.skip := act
return
}
if (r.skip && act != r.skip)
r.skip := 0
hwnd := WinActive("ahk_group SfBrowser")
if (!hwnd || hwnd == SetWin.gui.Hwnd || hwnd == r.skip)
return
other := 0, otherName := ""
for k, h in Map("main", TargetChromeHwnd, "softphone", SoftphoneChromeHwnd, "csms", CsmsChromeHwnd)
if (k != r.kind && h && hwnd == h)
other := h, otherName := SettingsRegKindName(k)
if (other && hwnd == other) {
r.skip := hwnd
SettingsNote("⚠️ 이 창은 이미 " otherName "으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q", 2500)
return
}
SetTimer(SettingsRegTick, 0)
SetWin.reg := ""
RegisterLockedWindow(hwnd, r.kind)
try Log("SET  설정 창 다시 등록 (" SettingsRegKindName(r.kind) ")")
SettingsRegShow()
}
SettingsRegKindName(kind) => (kind == "main") ? "상담 창" : (kind == "csms") ? "CSMS 창" : "소프트폰"
SettingsCollect() {
c := SetWin.c
opt := Map()
for s in OptionSpecs() {
if (s.key == "납부방법줄") {
opt[s.key] := SetWin.send.pay
continue
}
if !c.Has("o_" s.key)
continue
if (s.kind == "key") {
opt[s.key] := SettingsKeyCollect(s)
continue
}
v := (s.key == "통화끝소리") ? SettingsSoundName() : (s.key == "팝업모니터") ? SettingsMonName() : c["o_" s.key].Value
opt[s.key] := (s.kind == "onoff") ? (v ? true : false) : v
}
rows := Map()
rows["제품매핑"] := SettingsLvRows(SetWin.le["제품매핑"])
rows["증상목록"] := SettingsLvRows(SetWin.le["증상목록"])
h := []
for r in SetWin.hist
h.Push([r[1], r[2]])
rows["이력셋"] := h
return { opt: opt, hud: { alpha: c["alpha"].Value, font: c["font"].Value, pct: HudSnapPct(c["pct"].Value), ct: c["ct"].Value ? true : false, pad: SettingsPadName() }
, rows: rows, send: { title: SetWin.send.title, body: SetWin.send.body } }
}
SettingsSig(st) {
s := ""
for op in SettingsPlan(st)
s .= op.sec "|" (op.HasOwnProp("key") ? op.key "=" op.val : op.HasOwnProp("del") ? "-" : op.pairs) "`n"
return s
}
SettingsCheck(st) {
static tabOf := Map("Option", 2, "Product", 3, "Symptom", 4, "History", 5, "Send", 6)
errs := []
F(r, k) => (k <= r.Length) ? String(r[k]) : ""
E(tab, msg, adv := false, at := 0) => errs.Push({ tab: tab, msg: msg, adv: adv, at: at })
for s in OptionSpecs() {
if !st.opt.Has(s.key)
continue
v := st.opt[s.key], tab := SettingsOptTab(s.key), nm := SettingsOptName(s.key), adv := SettingsOptAdv(s.key)
at := (s.key == "납부방법줄") ? { kind: "send", i: 3 } : { kind: "opt", key: s.key }
t := Trim(String(v))
switch s.kind {
case "num":
if (!RegExMatch(t, "^\d{1,6}$") || Integer(t) < s.min || Integer(t) > s.max)
E(tab, nm " - " s.min "~" s.max " 사이 숫자로", adv, at)
case "dec":
if (!RegExMatch(t, "^\d{1,2}(\.\d{1,2})?$") || Float(t) < s.min || Float(t) > s.max)
E(tab, nm " - " s.min "~" s.max " 사이 숫자로 (예: 1.5)", adv, at)
case "name":
if (StrLen(t) > s.maxLen)
E(tab, nm " - " s.maxLen "자까지", adv, at)
}
if (s.kind != "onoff" && RegExMatch(String(v), "[\r\n]"))
E(tab, nm " - 한 줄로", adv, at)
}
kb := Map()
for s in OptionSpecs()
if (s.kind == "key")
kb[s.act] := st.opt.Has(s.key) ? String(st.opt[s.key]) : s.def
for ke in KeyBindCheck(kb)
E(8, ke.msg, false, { kind: "opt", key: KeyAct(ke.id).opt })
p := st.rows["제품매핑"]
if (p.Length == 0)
E(3, KeyText("제품매핑이 비어 있음 - 한 줄 이상 (비면 F2가 멈춤)"))
seen := Map(), i := 0
for r in p {
i++
n := Trim(F(r, 1))
if (n == "") {
E(3, i "번째 줄 - 제품군이 비어 있음", , { kind: "row", sec: "제품매핑", row: i, col: 1 })
continue
}
if seen.Has(n)
E(3, i "번째 줄 - 제품군 '" FitOneLine(n, 20) "'이(가) " seen[n] "번째 줄과 같음", , { kind: "row", sec: "제품매핑", row: i, col: 1 })
else
seen[n] := i
for k in [3, 4]
if (!RegExMatch(Trim(F(r, k)), "^\d{1,2}$") || Integer(Trim(F(r, k))) < 1)
E(3, i "번째 줄 - " ((k == 3) ? "제품(중)" : "제품(소)") " 위치는 1~99 숫자로", , { kind: "row", sec: "제품매핑", row: i, col: k })
}
sy := st.rows["증상목록"]
if (sy.Length == 0)
E(4, "증상이 비어 있음 - 한 줄 이상")
else if (sy.Length > 11)
E(4, KeyText("증상은 11개까지 (F1~F11)"))
i := 0
for r in sy {
i++
if (Trim(F(r, 1)) == "")
E(4, i "번째 줄 - 고르기 창 이름이 비어 있음", , { kind: "row", sec: "증상목록", row: i, col: 1 })
}
h := st.rows["이력셋"]
if (h.Length > 12)
E(5, KeyText("이력셋은 12개까지 (F1~F12)"))
i := 0
for r in h {
i++
if (Trim(F(r, 1)) == "")
E(5, "[" KeyPopLab(i) "] 제목이 비어 있음", , { kind: "hist", i: i })
}
if (Trim(st.send.title) == "")
E(6, "제목이 비어 있음", , { kind: "send", i: 1 })
else if RegExMatch(st.send.title, "[\r\n]")
E(6, "제목은 한 줄로", , { kind: "send", i: 1 })
if (Trim(st.send.body, " `t`r`n") == "")
E(6, "내용이 비어 있음", , { kind: "send", i: 2 })
if (!errs.Length) {
for op in SettingsPlan(st) {
if !op.HasOwnProp("pairs")
continue
Loop Parse, op.pairs, "`n"
if (StrLen(A_LoopField) > 30000) {
E(tabOf.Has(op.sec) ? tabOf[op.sec] : 2, op.what " - 글이 너무 김 (한 항목 3만 자까지)")
break
}
}
}
return errs
}
SettingsMsg(msg, opt := "") {
global IsConfirming
was := IsConfirming
IsConfirming := true
try r := MsgBox(msg, "HK 설정", opt ((SetWin.gui != "") ? " Owner" SetWin.gui.Hwnd : ""))
finally IsConfirming := was
return IsSet(r) ? r : ""
}
SettingsSave(ctl := 0, info := 0, keep := false) {
global IsMacroRunning, IsConfirming, SettingsGen, Configs, HudAlpha, HudFontNow, HudWidthPct
if (SetWin.gui == "")
return
if (IsConfirming) {
SettingsNote("⚠️ 안내창이 떠 있음 - 닫은 뒤 저장해 주세요", 2000)
return
}
if (IsMacroRunning || PopupManager.Busy || KeyQ.starting > 0 || KeyQ.list.Length) {
SettingsNote("⚠️ 작업 중 - 끝나면 저장해 주세요", 1500)
return
}
if (PopupManager.IsOpen) {
SettingsNote("⚠️ 고르기 창이 떠 있음 - 닫은 뒤 저장해 주세요", 1500)
return
}
SetTimer(SettingsLookApply, 0)
SettingsLookApply()
st := SettingsCollect()
errs := SettingsCheck(st)
if (errs.Length) {
msg := "저장하지 않았습니다. 아래를 고친 뒤 다시 [저장]을 눌러 주세요.`n"
for e in errs {
if (A_Index > 6) {
msg .= "`n - 외 " (errs.Length - 6) "건"
break
}
msg .= "`n - [" SettingsTabName(e.tab) "] " e.msg
}
try SetWin.c["tab"].Value := errs[1].tab
SettingsTabChanged()
for e in errs
if (e.adv && !SetWin.advOn) {
SettingsAdvToggle()
break
}
SetTimer(SettingsNoteEnd, 0)
SetWin.errText := SettingsErrLine(errs)
SettingsLineSet(SetWin.errText, true)
try Log("SET  설정 저장 안 함 - 검사 " errs.Length "건")
SettingsMsg(msg, "Icon!")
SettingsGoErr(errs[1])
return
}
SetTimer(SettingsNoteEnd, 0)
SetWin.errText := ""
SettingsLineSet("", true)
ops := SettingsPlan(st)
bad := SettingsWrite(ops)
SettingsGen += 1
for cfg in [Configs.Option, Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
try cfg.Load()
HudLoadLook(true)
mine := ""
for op in ops
if ((op.HasOwnProp("pairs") || (op.HasOwnProp("key") && op.val != "")) && !InStr("·" mine "·", "·" op.what "·"))
mine .= (mine != "" ? "·" : "") op.what
try Log("SET  설정 " (keep ? "적용" : "저장") " (고친 값: " ((mine != "") ? mine : "없음 - 모두 기본값") ")" (bad.Length ? " - 쓰기 실패: " SettingsJoin(bad) : ""))
if (bad.Length) {
SetWin.hud0 := SettingsHudNow()
SetWin.open := SettingsSig(SettingsStateNow())
SettingsMsg("HK_config.ini에 저장하지 못한 것이 있습니다: " SettingsJoin(bad) "`n`n파일이 읽기 전용이거나 보안 프로그램이 막는지 확인해 주세요.`n창에 고친 값은 그대로 있습니다.", "Iconx")
return
}
kn := KeysNoteTake()
if (keep) {
SetWin.hud0 := SettingsHudNow()
SetWin.open := SettingsSig(st)
} else
SettingsClose(false)
if (TipBg.shown != "")
TipBgShow()
if (keep)
SettingsNote((kn != "") ? "⚠️ 설정 적용" kn : "✅ 설정 적용 - 바로 반영", (kn != "") ? 4000 : 2000, true)
else
HudTip((kn != "") ? "⚠️ 설정 저장" kn : "✅ 설정 저장 - 바로 반영", (kn != "") ? 4000 : 1500)
}
SettingsApply(*) => SettingsSave(0, 0, true)
SettingsJoin(arr) {
s := ""
for x in arr
s .= (A_Index > 1 ? "·" : "") x
return s
}
SettingsNote(msg, ms := 2000, raw := false) {
if (!raw)
msg := KeyText(msg)
if (SetWin.gui == "" || !SetWin.c.Has("err") || !SettingsWinFront()) {
HudTip(msg, ms)
return
}
SettingsLineSet(msg, false)
SetTimer(SettingsNoteEnd, -ms)
}
SettingsNoteEnd() {
if (SetWin.gui == "" || !SetWin.c.Has("err"))
return
SettingsLineSet(SetWin.errText, true)
}
SettingsLineSet(text, isErr) {
try {
ctl := SetWin.c["err"], col := isErr ? UiCol.SetErr : UiCol.SetHint
if (SetWin.lineCol != col) {
ctl.SetFont("c" col)
SetWin.lineCol := col
}
ctl.Value := text
}
}
SettingsErrLine(errs) => errs.Length ? FitOneLine("⚠ 저장 안 함 " errs.Length "건: [" SettingsTabName(errs[1].tab) "] " errs[1].msg, 56) : ""
SettingsGoErr(e) {
if (SetWin.gui == "" || !IsObject(e) || !e.HasOwnProp("at") || !IsObject(e.at))
return
c := SetWin.c, at := e.at
try {
switch at.kind {
case "opt":
if c.Has("o_" at.key)
SettingsFocusEdit(c["o_" at.key], true)
case "row":
le := SetWin.le[at.sec]
if (at.row < 1 || at.row > le.lv.GetCount())
return
was := SetWin.filling
SetWin.filling := true
try {
le.lv.Modify(0, "-Select")
le.lv.Modify(at.row, "Select Focus Vis")
} finally SetWin.filling := was
SettingsLvShow(le)
SettingsFocusEdit(le.eds[at.col], true)
case "hist":
if (at.i < 1 || at.i > SetWin.hist.Length)
return
SetWin.histSel := at.i
SettingsHistShow()
SettingsFocusEdit(c["h_title"], true)
case "send":
SetWin.sendSel := at.i
SettingsSendShow()
SettingsFocusEdit(c["s_edit"])
}
}
}
SettingsCancelEvt(*) {
SettingsCancel()
return 1
}
SettingsCancel() {
if (SetWin.gui == "")
return
if (SettingsSig(SettingsCollect()) != SetWin.open) {
if (SettingsMsg("바꾼 것을 저장하지 않고 닫을까요?", "YesNo Icon? Default2") != "Yes")
return
}
SettingsClose(true)
}
SettingsClose(revert := false) {
global HudAlpha, HudGui, IsMacroRunning, IsConfirming
if (SetWin.gui == "")
return
SetTimer(SettingsLookApply, 0)
SetTimer(SettingsRegTick, 0)
SetTimer(SettingsNoteEnd, 0)
g := SetWin.gui
if (revert && IsObject(h := SetWin.hud0)) {
if (HudAlpha != h.alpha) {
HudAlpha := h.alpha
if (HudGui != "")
try WinSetTransparent(HudAlpha, HudGui.Hwnd)
}
HudApplySize(h.font, h.pct, false, h.pad)
if (HudGui != "" && h.x != "") {
try {
WinGetPos(&cx, &cy, , , HudGui.Hwnd)
if (cx != h.x || cy != h.y) {
WinMove(h.x, h.y, , , HudGui.Hwnd)
SaveHudPosition()
}
}
}
}
wasFront := WinActive("ahk_id " g.Hwnd) ? true : false
SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.reg := "", SetWin.hist := [], SetWin.send := ""
try g.Destroy()
prev := SetWin.prev, SetWin.prev := 0
if (wasFront && prev && WinExist("ahk_id " prev) && !(IsMacroRunning || IsConfirming))
try WinActivate("ahk_id " prev)
try Log("SET  설정 창 닫음" (revert ? " (저장 안 함)" : ""))
}
SettingsWinFront() => (SetWin.gui != "" && WinActive("ahk_id " SetWin.gui.Hwnd)) ? true : false
SettingsKeyBlocked(name) {
if !SettingsWinFront()
return false
SettingsNote("⚠️ 설정 창이 앞에 있음 - 닫거나 다른 창을 누른 뒤 " name, 2000, true)
return true
}
ProcessFirstChromeData() {
global IsWaitingCall, StaleRecheck, CallWaitBasePhone
if !CanStartMacro()
return
StopRecommendWatcher()
if (StaleRecheck.active) {
StopStalePhoneRecheck()
softNow := GetSoftphoneChromeHwnd()
if (softNow && IsSoftphoneInCall(softNow) == 1) {
ExtractCustomerInfo(false)
return
}
}
if (IsWaitingCall) {
StopSoftphoneCallWatcher()
ExtractCustomerInfo(true)
return
}
BeginMacro("F1 업무예약·콜대기")
runResult := "", sr := 0
try {
SetStep("소프트폰 창 찾기")
softHwnd := GetSoftphoneChromeHwnd()
if (!softHwnd) {
f := WinRoleFail("soft")
StopMacro(f ? f.reason : "소프트폰 창을 찾지 못함", { step: "소프트폰 창 찾기", box: true, boxTitle: "소프트폰 등록 필요"
, todo: f ? f.todo : "소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1을 눌러 주세요" })
return
}
SetStep("상담 창 찾기")
sfHwnd := GetTargetChromeHwnd()
if (!sfHwnd) {
f := WinRoleFail("main", "F1")
StopMacro(f ? f.reason : "상담 창을 찾지 못함", { step: "상담 창 찾기", box: true, boxTitle: "상담 창 등록 필요"
, done: "아무것도 누르지 않았습니다 (업무예약·콜대기 안 누름)"
, todo: f ? f.todo : "상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1을 눌러 주세요" })
return
}
Tip("🚀 [F1] 업무예약·콜대기 누르는 중...", 5000)
Sleep(-1)
CallWaitBasePhone := ""
minMax := -1, sfTitle := ""
if (sfHwnd) {
try minMax := WinGetMinMax("ahk_id " sfHwnd)
try sfTitle := WinGetTitle("ahk_id " sfHwnd)
}
if (minMax != -1 && !InStr(sfTitle, "CSMS"))
CallWaitBasePhone := FlowScan.ExtractCustomerInfo(sfHwnd, 0).phone
SetStep("소프트폰 업무예약·콜대기")
if StageOn("F1콜대기")
sr := FlowScan.SoftphoneReserveAndCallWait(softHwnd)
else {
StageSkip("F1콜대기", " (누르지 않고 통화만 기다림)")
cell := ""
sr := (IsSoftphoneInCall(softHwnd, , &cell) == 1) ? { r: 2, dial: (cell == "발신중") } : { r: 1 }
}
if (sr.r == 0) {
StopMacro(sr.why, { step: "소프트폰 업무예약·콜대기"
, done: sr.reservePressed ? "업무예약 체크 칸을 1번 눌렀습니다 (체크됐는지 몰라 콜대기는 안 누름)" : "아무것도 누르지 않았습니다"
, els: { hwnd: softHwnd, cts: [50002, 50000] }
, todo: InStr(sr.why, "앞 화면이 소프트폰이 아님") ? "소프트폰 화면을 앞에 두거나 Alt+Q [F2]로 다시 등록한 뒤 F1"
: "소프트폰의 업무예약 체크·콜대기를 확인한 뒤 F1을 눌러 주세요" })
return
}
runResult := (sr.r == 2) ? ((sr.HasOwnProp("dial") && sr.dial) ? "넘김 - 발신중이라 연락처 카드 번호로 고객정보 추출" : "넘김 - 이미 통화중이라 고객정보 추출로")
: (sr.r == -1) ? "완료(콜대기 단추 실행 못 함)" : "완료"
} finally {
EndMacro(runResult)
}
if (sr.r != 1)
CallWaitBasePhone := ""
if (sr.r == 2) {
if (sr.HasOwnProp("dial") && sr.dial)
ShiftF1Read()
else
ExtractCustomerInfo(false)
return
}
StartSoftphoneCallWatcher(sr.r == -1 ? CallWaitTipText(true) : "")
}
ShiftF1Read(auto := false) {
global IsWaitingCall, StaleRecheck
global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType, CurrentArsVerified
if !CanStartMacro()
return
if (csmsH := F2CsmsFrontHwnd()) {
ShiftF1CsmsRead(csmsH)
return
}
StopRecommendWatcher()
how := "업무예약·콜대기 안 건드림"
if (StaleRecheck.active) {
StopStalePhoneRecheck()
how := "직전 고객 재확인 멈춤"
}
if (IsWaitingCall) {
StopSoftphoneCallWatcher()
how := "콜대기 감시 멈춤"
}
if StageOn("F1읽기") {
ForgetPrevContract()
CurrentCustomerName := "", CurrentPhoneNumber := "", CurrentArsType := "", CurrentArsVerified := false
how .= " · 이전 내역 지움"
}
ExtractCustomerInfo(false, false, 0, 0, "Shift+F1", "F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (" how ")", !auto)
}
ShiftF1CsmsRead(h) {
global CurrentCsmsName, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, CurrentContractStart, IsMacroRunning
BeginMacro("F1 CSMS 결과 읽기 (Shift+F1)")
runResult := ""
try {
Log("F1   Shift+F1 -> CSMS 화면이 앞 - 화면의 CSMS 결과만 읽음 (조회 안 함 · 인입 줄 그대로)")
ForgetPrevContract(), ForgetCsmsInfo()
Log("F1   Shift+F1 CSMS -> 인입만 남기고 지우고 진행")
SetStep("CSMS 결과 읽기")
tr := CsmsMainTabReady(h, "F1   Shift+F1 CSMS")
s := tr.s, tabbed := tr.tabbed
if (tr.stage == "click")
return
if (tr.stage == "settle") {
if (!IsMacroRunning)
return
Log("F1   Shift+F1 CSMS 하단 탭 상태를 못 가림 (탭 찾음 " (s.tab ? 1 : 0) " · 선택 " s.tabSel " · 번호 칸 " (s.input ? 1 : 0) ") - CSMS 값 지운 채")
Tip("⚠️ [Shift+F1] '고객 통합 관리' 탭에서 다시 눌러 주세요", 3000)
runResult := "완료(CSMS 하단 탭 못 가림)"
return
}
if (tr.stage == "switch") {
if (!IsMacroRunning)
return
Log("F1   Shift+F1 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함 - CSMS 값 지운 채")
Tip("⚠️ [Shift+F1] '고객 통합 관리' 탭에서 다시 눌러 주세요", 3000)
runResult := "완료(고객 통합 관리 탭 못 돌아감)"
return
}
phone := ""
if (IsObject(s.input) && s.input.HasOwnProp("ref"))
try phone := RegExReplace(UIAHelper.GetValue(s.input.ref), "\D")
mode := CsmsKindMode(s.comboVal)
w := ShiftF1CsmsWait(h, phone, mode, tabbed)
if (!IsMacroRunning)
return
res := w.res
if (!IsObject(res) || !res.ok || !res.found) {
Log("F1   Shift+F1 CSMS 결과 없음 - CSMS 값 지운 채 (" CsmsResultCounts(res) ")")
Tip("⚠️ [Shift+F1] CSMS 결과 없음 - 조회한 뒤 다시 눌러 주세요", 3000)
runResult := "완료(CSMS 결과 없음)"
return
}
kind := ShiftF1CsmsKind(mode, res)
CsmsSetInfo(res.birth, res.name, kind, res.addr, res.custPhone, res.endDate, res.contractNo, res.startDate)
Log("F1   Shift+F1 CSMS 결과 읽음 (" kind (res.rowOnly ? " - 번호로 못 가려 계약자로 봄" : " 조회") " · 연락처 종류 " ((mode != "") ? mode : "모름") " · 번호 칸 " StrLen(phone) "자리"
. " · 고객 줄 " res.custRowN "개 · 이름 " StrLen(CurrentCsmsName) "자 · 생년월일 " StrLen(res.birth) "자 · 주소 " StrLen(CurrentCsmsAddr) "자 · 휴대폰 " StrLen(CurrentCsmsPhone) "자"
. " · 종료일 " StrLen(CurrentContractEnd) "자"
. ((res.endHdrN >= 2) ? " · 종료일 머리글 " res.endHdrN "개 - 빈 값" : "")
. ((CurrentContractEnd != "" && CurrentContractStart == "") ? " · 시작일 못 읽음" ((res.startHdrN >= 2) ? " (머리글 " res.startHdrN "개)" : "") : "")
. (res.addrDelSkip ? " · 주소 해지·만기 " res.addrDelSkip "줄 건너뜀" : "") (w.stable ? "" : " · 안정 확인 못 함 - 마지막 읽기")
. (res.multiNoPick ? " · 고객 여러 명 - 고른 줄 못 가림 (이름·생년월일 빈 값)" : "")
. ((res.contractNo == "") ? " · 계약번호 못 읽음" : " · 계약번호 기억 (주소 계약)")
. (res.conHi ? " · 클릭한 계약 줄" (res.conHiDel ? " (해지·만기 - 그대로)" : "")
: res.conHiN ? " · 클릭한 칸 " res.conHiN "개 - 지금 규칙" : " · 클릭한 줄 없음 - 지금 규칙") ")")
Tip((res.multiNoPick ? "⚠️" : "✅") " [Shift+F1] CSMS " kind " 읽음" (res.multiNoPick ? " · 고객 여러 명 - 이름 확인" : ""), res.multiNoPick ? 4000 : 2500)
runResult := "완료"
} finally {
EndMacro(runResult)
}
}
ShiftF1CsmsWait(h, phone, mode, tabbed := false) {
last := 0, lastSig := 0
lastPhone := "", prevNone := false
Check() {
sg := 0
r := FlowScan.ScanCsmsResult(h, phone, mode, &sg, true)
prevSig := lastSig, prevPhone := lastPhone
last := r, lastSig := sg, lastPhone := r.HasOwnProp("custPhone") ? r.custPhone : ""
nowNone := (tabbed && r.ok && r.none), wasNone := prevNone, prevNone := nowNone
if (nowNone && wasNone)
return 1
return (r.ok && r.found && ShiftF1CsmsSame(prevSig, sg, prevPhone, lastPhone)) ? 1 : 0
}
stable := WaitUntil(Check, WaitMs(tabbed ? 3000 : 1000), 150, 2) ? true : false
return { res: last, stable: stable }
}
ShiftF1CsmsSame(a, b, pa := "", pb := "") => (IsObject(a) && IsObject(b) && a.cust == b.cust && a.con == b.con && pa == pb)
ShiftF1CsmsKind(mode, res) => res.rowOnly ? "계약자" : (mode != "") ? mode : (res.groupHit ? "계약자" : "실사용자")
IsSoftphoneInCall(softHwnd, &status := "", &cell := "") {
status := "", cell := ""
if (!softHwnd || !WinExist("ahk_id " softHwnd))
return 0
return FlowScan.IsSoftphoneInCall(softHwnd, &status, &cell)
}
StartSoftphoneCallWatcher(notice := "") {
global IsWaitingCall, CallDeferNoticed, CallDeferPending
global CallWaitEscTick, CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, CallWaitDial
IsWaitingCall := true
CallDeferNoticed := false, CallDeferPending := false
CallWaitEscTick := 0, CallWaitSoftMissing := false
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitDial := false
SetTimer(WatchSoftphoneCall, 500)
Tip((notice != "") ? notice : CallWaitTipText(), 0, "wait")
}
StopSoftphoneCallWatcher() {
global IsWaitingCall, CallWaitEscTick, CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, CallWaitDial
IsWaitingCall := false
CallWaitEscTick := 0, CallWaitSoftMissing := false
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitDial := false
TipBg.wait := ""
}
CallWaitCancelStep(sawWait, afterCnt, status) {
if (status == "대기")
return { sawWait: true, afterCnt: 0, stop: false }
if (status == "후처리" && sawWait)
return { sawWait: true, afterCnt: afterCnt + 1, stop: (afterCnt + 1 >= 2) }
return { sawWait: sawWait, afterCnt: 0, stop: false }
}
SoftEndAlarmStep(cell) {
global SoftLastCell, SoftEndAlarmOn, SoftEndSound
if (cell == "")
return false
prev := SoftLastCell, SoftLastCell := cell
if (!SoftEndAlarmOn || !SoftEndAlarmDue(prev, cell))
return false
SoftEndPlay(SoftEndSound)
Log("SOFT 통화 끝 ('" prev "' -> '" cell "') - 알림음")
return true
}
SoftEndAlarmDue(prev, cell) => (prev == "통화중" && cell != "" && cell != "통화중")
SoftEndPlay(name) {
static warned := false
if (name == "")
name := "Speech Off.wav"
f := A_WinDir "\Media\" name
if FileExist(f) {
try {
SoundPlay(f)
return "file"
}
}
if (!warned) {
warned := true
Log("SOFT 알림 소리 파일 없음·못 냄 (" name ") - 짧은 삑 두 번으로 대신")
}
SoundBeep(1000, 80)
SoundBeep(1000, 80)
return "beep"
}
CallWaitTipText(missed := false) => (missed ? "⚠️ [F1] 콜대기 못 누름·전화는 기다리는 중" : "📞 [F1] 콜대기 중") " (F1: 바로 읽기 / Esc 두 번: 취소)"
CallWaitEscOnceText() => "ℹ️ [F1] 콜대기를 취소하려면 Esc를 바로 한 번 더"
CallWaitEsc(now) {
global CallWaitEscTick, CallDeferPending
if (CallDeferPending) {
CallWaitEscTick := 0
Tip("ℹ️ [F1] 기다리는 통화가 있어 취소 안 함 (창을 닫으면 고객 정보 읽기)", 3000)
return false
}
if (IsEscDoublePress(CallWaitEscTick, now)) {
CallWaitEscTick := 0
StopSoftphoneCallWatcher()
Tip("❌ [F1] 콜대기 취소", 1500)
return true
}
CallWaitEscTick := now
Tip(CallWaitEscOnceText(), 2000)
return false
}
IsEscDoublePress(prevTick, nowTick, windowMs := 500) {
return (prevTick != 0 && nowTick >= prevTick && nowTick - prevTick <= windowMs)
}
WatchSoftphoneCall() {
global IsWaitingCall, IsMacroRunning, IsConfirming, CallDeferNoticed, CallDeferPending
global CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, SoftEndAlarmOn, SoftLastCell, SoftphoneChromeHwnd, CallWaitDial
static findTick := 0, noRegLogged := false
if (IsMacroRunning)
return
if (!IsWaitingCall && !SoftEndAlarmOn) {
SoftLastCell := ""
return
}
if (IsWaitingCall)
softHwnd := GetSoftphoneChromeHwnd()
else
softHwnd := (SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? SoftphoneChromeHwnd : 0
if (!softHwnd) {
if (!IsWaitingCall) {
if (!noRegLogged) {
noRegLogged := true
Log("SOFT 소프트폰 창이 등록돼 있지 않아 통화 끝 알림음 감시를 쉼 (HK를 켤 때 저절로 / F1 한 번 / Alt+Q [F2]로 등록)")
}
return
}
if (!CallWaitSoftMissing) {
CallWaitSoftMissing := true
CallWaitAfterCnt := 0
Log("F1   소프트폰 창을 찾지 못함 -> 콜대기 감시는 계속")
Tip((WinRoleWhy("soft") == "multi") ? "⚠️ [F1] 소프트폰 창이 여러 개 - 쓸 창에서 Alt+Q [F2] (전화 기다림은 계속)" : "⚠️ [F1] 소프트폰 창 없음 - 전화 기다림은 계속", 4000, , false)
}
return
}
if (CallWaitSoftMissing) {
CallWaitSoftMissing := false
Log("F1   소프트폰 창을 다시 찾음 -> 콜대기 감시를 이어 감")
}
if (!IsWaitingCall && !FlowScan.SoftCellKnown(softHwnd)) {
if (A_TickCount - findTick < 2000)
return
findTick := A_TickCount
}
softStatus := "", cell := ""
inCall := IsSoftphoneInCall(softHwnd, &softStatus, &cell)
SoftEndAlarmStep(cell)
if (!IsWaitingCall)
return
busy := (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
if (inCall == 1) {
if (cell == "발신중")
CallWaitDial := true
if (busy) {
if (!CallDeferPending)
Log("F1   통화 연결 감지 - " (IsMacroRunning ? "다른 작업 진행 중" : "선택 팝업·확인창이 열려 있음") "이라 고객정보 기록을 미룸")
CallDeferPending := true
if (!CallDeferNoticed && !IsMacroRunning) {
CallDeferNoticed := true
Tip("📞 [F1] 통화 연결 - 열린 창을 닫으면 고객 정보 읽기", 4000)
}
return
}
dial := CallWaitDial
StopSoftphoneCallWatcher()
if (dial) {
Log("F1   콜대기 중 발신중으로 잡힘 -> 연락처 카드 번호로 고객정보 추출")
ShiftF1Read(true)
} else
ExtractCustomerInfo(true, true)
return
}
if (CallDeferPending && inCall == 0 && !busy) {
if (IsSoftphoneInCall(softHwnd) != 0 || !IsWaitingCall
|| IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
return
CallDeferPending := false
StopSoftphoneCallWatcher()
Tip("❌ [F1] 콜대기 끝 (기다리던 통화가 끝나 고객 정보 안 읽음)", 3000)
Log("F1   미룬 통화가 끝남 -> 기록 없이 콜대기 끝")
return
}
r := CallWaitCancelStep(CallWaitSawWait, CallWaitAfterCnt, softStatus)
CallWaitSawWait := r.sawWait, CallWaitAfterCnt := r.afterCnt
if (r.stop) {
if (!IsWaitingCall)
return
StopSoftphoneCallWatcher()
Tip("❌ [F1] 콜대기 끝 (소프트폰 '후처리')", 2000)
Log("F1   소프트폰 상태 글자 '대기' -> '후처리' -> 콜대기 감시 끝")
}
}
StartStalePhoneRecheck(targetHwnd, kind := "samePhone") {
global StaleRecheck, StaleRecheckSec
sec := StaleRecheckSec
StaleRecheck := { active: true, hwnd: targetHwnd, startTick: A_TickCount, checks: 0, kind: kind, sec: sec }
SetTimer(StalePhoneRecheckTick, 500)
Tip((kind == "noPhone") ? "📞 [F1] 새 번호 기다림 약 " sec "초 (F1: 바로 읽기 / Esc: 취소)" : "📞 [F1] 화면이 아직 앞 고객 번호 (같은 고객이면 F1 / Esc: 취소)", 0, "recheck")
}
RecheckDone(elMs, checks, sec) => (elMs > sec * 1000 && checks >= Round(sec * 1.2)) || elMs > sec * 3000
IsOldCustomerPhone(phone) {
global LastRecordedPhone, CallWaitBasePhone
return (phone != "" && (phone == LastRecordedPhone || phone == CallWaitBasePhone))
}
StopStalePhoneRecheck() {
global StaleRecheck
SetTimer(StalePhoneRecheckTick, 0)
StaleRecheck.active := false
TipBg.recheck := ""
}
StalePhoneRecheckTick() {
global StaleRecheck, IsMacroRunning, IsConfirming
rc := StaleRecheck
if (!rc.active) {
SetTimer(StalePhoneRecheckTick, 0)
return
}
if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy) {
rc.checks += 1
return
}
if (A_TimeIdle < 800)
return
rc.checks += 1
el := A_TickCount - rc.startTick
if RecheckDone(el, rc.checks, rc.sec) {
StopStalePhoneRecheck()
StopMacro((rc.kind == "noPhone") ? "재확인 " rc.sec "초 동안 인입번호가 보이지 않음" : "재확인 " rc.sec "초 동안 화면이 직전 고객 번호 그대로"
, { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", done: "고객정보를 정보창에 넣지 않았습니다"
, els: { hwnd: rc.hwnd, cts: [50007, 50019] }
, todo: (rc.kind != "noPhone") ? "같은 고객이 다시 건 전화면 F1을 눌러 주세요" : "1번 탭 화면을 확인한 뒤 F1을 눌러 주세요" })
return
}
StillMine() => (rc.active && rc == StaleRecheck && !IsMacroRunning && !IsConfirming && !PopupManager.IsOpen && !PopupManager.Busy)
softHwnd := GetSoftphoneChromeHwnd()
inCall := softHwnd ? IsSoftphoneInCall(softHwnd) : 0
if !StillMine()
return
if (inCall == -1 && WinExist("ahk_id " rc.hwnd))
return
if (!WinExist("ahk_id " rc.hwnd) || !softHwnd || inCall != 1) {
StopStalePhoneRecheck()
Tip("❌ [F1] 통화 끝 - 고객 정보 안 읽음 (재확인 끝)", 2000)
return
}
np := FlowScan.ScanIncomingPhone(rc.hwnd)
if IsObject(np) {
if !StillMine()
return
if (np.phone == "" || IsOldCustomerPhone(np.phone))
return
}
info := FlowScan.ExtractCustomerInfo(rc.hwnd, 2)
if !StillMine()
return
if (info.phone != "" && !IsOldCustomerPhone(info.phone)) {
recheckHwnd := rc.hwnd
StopStalePhoneRecheck()
ExtractCustomerInfo(true, false, info, recheckHwnd)
}
}
ForgetPrevContract() {
global CurrentContractNo, CurrentProductGroup, CurrentProductGroups, AiClickContract, CurrentBirthDate
CurrentContractNo := "", CurrentProductGroup := "", CurrentProductGroups := "", AiClickContract := "", CurrentBirthDate := ""
}
ForgetCsmsInfo() {
global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentBirthDate, CurrentContractEnd, CurrentContractStart
CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentCsmsPhone := ""
CurrentContractEnd := "", CurrentContractStart := ""
CurrentBirthDate := ""
SaveSessionState()
UpdateHud()
}
CsmsSetInfo(birth, name, kind, addr, phone, endDate, conNo, startDate := "") {
global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentBirthDate, CurrentContractEnd, CurrentContractStart
global CurrentContractNo
CurrentBirthDate := birth
CurrentCsmsName := OneLineText(name), CurrentCsmsKind := kind, CurrentCsmsAddr := OneLineText(addr)
CurrentCsmsPhone := RegExReplace(phone, "\D")
CurrentContractEnd := OneLineText(endDate)
CurrentContractStart := OneLineText(startDate)
CurrentContractNo := conNo
UpdateHud()
SaveSessionState()
}
ExtractCustomerInfo(fast := false, fromWatcher := false, preInfo := 0, preHwnd := 0, keyName := "F1", startNote := "", cardScroll := false) {
global CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CallWaitBasePhone
global IsMacroRunning, BgStopNote, CsmsLookupOn
global CurrentArsType, CurrentArsVerified
global HudInPrev
if !CanStartMacro(true)
return
if (fromWatcher || IsObject(preInfo))
KeyQueueCancel("통화 자동 기록")
BeginMacro("F1 고객정보 추출")
if (startNote != "")
Log(startNote)
runResult := ""
try {
if !StageOn("F1읽기") {
StageSkip("F1읽기", " (CSMS 조회도)")
Tip("✅ [F1] 완료 (고객정보 읽기 끔)", 2000)
runResult := "완료"
return
}
HudInPrev := true
ForgetCsmsInfo()
ReleaseModifiers(fast ? 10 : 30)
Tip("🚀 [F1] 고객정보 읽는 중...", 0)
SetStep("상담 창 찾기")
targetHwnd := GetTargetChromeHwnd()
if (!targetHwnd || !WinExist("ahk_id " targetHwnd)) {
f := targetHwnd ? 0 : WinRoleFail("main", keyName)
StopMacro(f ? f.reason : "상담 창을 찾지 못함", { step: "상담 창 찾기", box: true, boxTitle: "알림"
, todo: f ? f.todo : "상담 창을 누르고 Alt+Q로 등록한 뒤 " keyName "을 다시 눌러 주세요" })
return
}
cardMode := (keyName == "Shift+F1")
SetStep(cardMode ? "연락처 카드 번호 읽기" : "인입번호 읽기")
phoneNum := "", custName := "", nameSrc := "", arsType := ""
nameWhy := "", nameTN := 0, nameVN := 0
inPhone := "", lastCard := 0
topDone := false, offN0 := 0, scrollN := 0
arsSeen := false
verified := false, arsNameY := false
TakeName(x) {
custName := x.name, nameSrc := x.nameSrc
nameWhy := x.HasOwnProp("nameWhy") ? x.nameWhy : "", nameTN := x.HasOwnProp("titleN") ? x.titleN : 0, nameVN := x.HasOwnProp("valN") ? x.valN : 0
}
NameRead(x) => x.HasOwnProp("nameWhy") ? (x.nameWhy != "'고객명' 읽지 않음") : (x.name != "")
NameWait() => (custName == "" && (nameWhy == "" || nameWhy == "'고객명' 칸 제목 없음" || nameWhy == "'고객명' 짝 값 없음" || nameWhy == "'고객명' 읽지 않음"))
CardTop(card) {
if (topDone || card.titleN > 0 || !card.HasOwnProp("offN") || card.offN <= 0)
return
topDone := true, offN0 := card.offN
if (!cardScroll) {
Log("F1   Shift+F1 연락처 카드 '전화번호1'이 화면 밖 (" offN0 "개) -> 콜대기 감시가 부른 길이라 맨 위로 올리지 않음")
return
}
scrollN := FlowScan.ContactCardScrollTop(card)
Log("F1   Shift+F1 연락처 카드 '전화번호1'이 화면 밖 (" offN0 "개) -> " ((scrollN > 0) ? "화면 맨 위로 " scrollN "곳 -> 다시 읽음" : "올릴 스크롤 없음 (이미 맨 위·스크롤 칸 없음)"))
}
TakeInfo(info) {
if (cardMode) {
if !(info.HasOwnProp("ok") && info.ok)
return false
lastCard := FlowScan.ScanContactCardPhone(targetHwnd)
if (lastCard.phone == "") {
CardTop(lastCard)
return false
}
phoneNum := lastCard.phone, inPhone := info.phone, TakeName(info)
if (inPhone == "")
arsType := "", arsSeen := true, verified := false, arsNameY := false
else
arsType := info.ars, arsSeen := info.arsSeen, verified := info.verified, arsNameY := info.arsNameY
return true
}
if !(info.phone != "" && (!fast || !IsOldCustomerPhone(info.phone)))
return false
phoneNum := info.phone, inPhone := info.phone, arsType := info.ars, TakeName(info)
arsSeen := info.arsSeen, verified := info.verified, arsNameY := info.arsNameY
return true
}
csmsTitle := ""
sent1 := false
SfTabGone() {
if (!sent1)
return false
t := ""
try t := WinGetTitle("ahk_id " targetHwnd)
if !InStr(t, "CSMS")
return false
Log("F1   ^1 뒤에도 상담 창 제목에 CSMS - 세일즈포스 탭이 이 창에 없을 수 있음 (할 일: Alt+Q로 다시 등록)")
return true
}
if (IsObject(preInfo) && preHwnd == targetHwnd) {
uiaInfo := preInfo
} else {
try csmsTitle := WinGetTitle("ahk_id " targetHwnd)
if !InStr(csmsTitle, "CSMS")
csmsTitle := ""
uiaInfo := (csmsTitle != "") ? { phone: "" } : FlowScan.ExtractCustomerInfo(targetHwnd, cardMode ? 1 : 2)
}
TakeInfo(uiaInfo)
if (phoneNum == "") {
wasActive := WinActive("ahk_id " targetHwnd)
if !ActivateWin(targetHwnd) {
StopMacro("상담 창을 앞으로 가져오지 못함", { step: "상담 창 앞으로", box: true, boxTitle: "알림"
, todo: "상담 창을 확인한 뒤 " keyName "을 다시 누르세요" })
return
}
Sleep(wasActive ? 20 : 50)
Send("^1")
sent1 := true
if (csmsTitle != "")
WaitUntil(() => WinTitleChanged(targetHwnd, csmsTitle), 60, 10, 1)
WaitUntil(() => TakeInfo(uiaInfo := FlowScan.ExtractCustomerInfo(targetHwnd, cardMode ? 1 : 2)), WaitMs(fast ? 4000 : 1600), 200, fast ? 10 : 4)
if (!IsMacroRunning)
return
}
if (phoneNum == "" && cardMode) {
card := IsObject(lastCard) ? lastCard : FlowScan.ScanContactCardPhone(targetHwnd)
cWhy := (card.why != "") ? card.why : "상담 화면을 읽지 못함"
offTail := (offN0 > 0) ? " · 화면 밖 " offN0 "개 · 맨 위로 " (cardScroll ? scrollN "곳" : "안 함") : ""
Log("F1   Shift+F1 연락처 카드 번호 못 찾음 - " cWhy " (제목 " card.titleN "개 · 링크 " card.linkN "개 · 짝 " card.pairN "개" offTail ")")
StopMacro("연락처 카드 번호 못 찾음 (" cWhy ")", { step: "연락처 카드 번호 읽기", box: true, boxTitle: "알림"
, els: { hwnd: targetHwnd, cts: [50005], want: ["전화하려면 클릭"] }
, todo: SfTabGone() ? "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록한 뒤 Shift+F1" : "세일즈포스 연락처 카드를 확인한 뒤 Shift+F1을 눌러 주세요" })
return
}
if (phoneNum == "") {
if (fast) {
ForgetPrevContract()
SaveSessionState()
UpdateHud()
}
same := (fast && IsOldCustomerPhone(uiaInfo.phone))
if (fromWatcher) {
runResult := same ? "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)" : "넘김 - 백그라운드 재확인(인입번호 아직 안 보임)"
StartStalePhoneRecheck(targetHwnd, same ? "samePhone" : "noPhone")
return
}
why := same ? "화면이 직전 고객 번호(기록 안 함)" : "1번 탭 인입번호 못 찾음(기록 안 함)"
opt := { step: "인입번호 읽기", done: fast ? "직전 고객 계약번호·제품군 기억을 지웠습니다" : "", els: { hwnd: targetHwnd, cts: [50007, 50019] } }
if (same)
opt.todo := "같은 고객이 다시 건 전화면 F1을 한 번 더"
else
opt.box := true, opt.boxTitle := "알림", opt.todo := SfTabGone() ? "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록한 뒤 " keyName : "1번 탭 화면을 확인한 뒤 " keyName "을 다시 누르세요"
StopMacro(why, opt)
return
}
NeedMore() => !(cardMode && inPhone == "") && (NameWait() || (arsType == "" && !arsSeen) || (!verified && arsNameY))
supFirst := true
Sup() {
if (supFirst) {
supFirst := false
return false
}
more := FlowScan.ExtractCustomerInfo(targetHwnd, NameWait() ? 1 : 0)
if (more.phone == "")
return false
if (more.phone != inPhone)
return true
if (custName == "" && NameRead(more))
TakeName(more)
if (arsType == "")
arsType := more.ars
if (!arsSeen)
arsSeen := more.arsSeen
if (!verified)
verified := more.verified
if (!arsNameY)
arsNameY := more.arsNameY
return !NeedMore()
}
if NeedMore() {
WaitUntil(Sup, WaitMs(3000), 200, 1 + 7, "보완")
if (!IsMacroRunning)
return
}
if (cardMode)
Log("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회 (" StrLen(phoneNum) "자리 · 인입번호 " ((inPhone == "") ? "없음" : (phoneNum == inPhone) ? "같음" : "다름") " · 제목 " lastCard.titleN "개 · 링크 " lastCard.linkN "개)")
Log("F1   고객명 출처 " (nameSrc != "" ? nameSrc : "없음 (" ((nameWhy != "") ? nameWhy : "까닭 모름") " · 제목 " nameTN "개 · 값 " nameVN "개)"))
CurrentCustomerName := custName
CurrentPhoneNumber  := phoneNum
CurrentArsType      := arsType
CurrentArsVerified  := verified ? true : false
if (inPhone != "")
LastRecordedPhone := inPhone
CallWaitBasePhone   := ""
ForgetPrevContract()
HudInPrev           := false
SaveSessionState()
UpdateHud()
phoneClip := true
try A_Clipboard := phoneNum
catch {
phoneClip := false
Log("CLIP F1 고객정보 추출 뒤 전화번호를 클립보드에 넣지 못함 (다른 프로그램이 클립보드를 잡고 있음)")
}
BgStopNote := CsmsLookupOn ? "고객정보는 정보창에 넣었습니다. CSMS 조회만 직접 해 주세요." (phoneClip ? " (전화번호는 클립보드에 있습니다)" : "")
: "고객정보는 정보창에 넣었습니다 (2번 탭 이동만 남음" (phoneClip ? " - 전화번호는 클립보드에 있습니다)" : ")")
SetStep(CsmsLookupOn ? "CSMS 조회" : "2번 탭 이동")
if (!CsmsLookupOn)
StageSkip("F1CSMS", " (2번 탭 이동만)")
csmsErr := "", csmsNote := ""
csms := 0
go := CsmsGoTo(targetHwnd)
csmsHwnd := go.hwnd ? go.hwnd : targetHwnd
if (!go.hwnd)
csmsErr := go.err
else if (CsmsLookupOn)
csmsErr := CsmsSearchPhone(csmsHwnd, phoneNum, &csmsNote, &csms)
if (csmsErr != "") {
if (csmsErr == "중지됨")
return
pressed := IsObject(csms) && csms.pressed
opt := { result: !CsmsLookupOn ? "완료(2번 탭 이동 못 함)" : pressed ? "완료(CSMS 결과 확인 못 함)" : "완료(CSMS 조회 못 함)"
, done: pressed ? BgStopNote : "고객정보는 정보창에 넣었습니다" (phoneClip ? " (전화번호는 클립보드에)" : "")
, els: pressed ? { hwnd: csmsHwnd, cts: [50029, 50026, 50004, 50000, 50003], want: ["구독고객명", "생년월일/사업자번호", "조회결과가 없습니다"] }
: { hwnd: csmsHwnd, cts: [50019, 50004, 50000, 50003, 50007] }
, tipWord: (!CsmsLookupOn ? "2번 탭 이동 못 함" : pressed ? "CSMS 결과 확인 못 함" : "CSMS 못 함") (phoneClip ? "" : " · 클립보드 확인")
, todo: (!CsmsLookupOn ? "2번 탭 이동은 직접" : pressed ? "CSMS 결과 확인은 직접" : "CSMS 조회는 직접" (phoneClip ? " (번호는 클립보드에)" : ""))
. (phoneClip ? "" : " - 클립보드 확인") " - 고객정보는 정보창에 넣음" }
if (!go.hwnd && go.todo != "")
opt.todo := go.todo
if (!pressed)
opt.step := CsmsLookupOn ? "CSMS 조회" : "2번 탭 이동"
StopMacro(csmsErr, opt)
return
}
cState := IsObject(csms) ? csms.state : ""
if (CsmsLookupOn && cState == "found") {
CsmsSetInfo(csms.birth, csms.name, csms.kind, csms.addr, csms.phone, csms.endDate, csms.contractNo, csms.startDate)
}
cTail := (cState == "found") ? "CSMS " csms.kind : (cState == "none") ? "CSMS 결과 없음" : "CSMS 조회"
DoneTip(msg, ms) {
warn := (!phoneClip || custName == "")
Tip((warn ? StrReplace(msg, "✅", "⚠️", , , 1) : msg) ((custName == "") ? " · 이름 못 읽음" : "") (phoneClip ? "" : " · 클립보드 확인"), warn ? Max(ms, 4000) : ms)
}
if (!CsmsLookupOn) {
runResult := "완료"
DoneTip("✅ [F1] 완료 (CSMS 조회 끔)", 2000)
} else if (IsObject(csms) && csms.HasOwnProp("pickNote")) {
runResult := InStr(csms.pickNote, "선택 못 함") ? "완료(아래 고객 선택 못 함)" : "완료(아래 고객 주소 못 읽음)"
DoneTip("⚠️ [F1] 완료 - " cTail " · " csms.pickNote ((csmsNote != "") ? " · 종류 못 바꿈" : ""), 4000)
} else if (csmsNote != "") {
runResult := "완료(CSMS 연락처 종류 못 바꿈)"
DoneTip("⚠️ [F1] 완료 - " cTail " · 종류 못 바꿈", 4000)
} else if (cState == "none") {
runResult := "완료(CSMS 결과 없음)"
sub := (IsObject(csms) && csms.HasOwnProp("sub") && IsObject(csms.sub)) ? csms.sub : 0
if (sub && sub.state == "done") {
DoneTip("✅ [F1] 완료 - CSMS 결과 없음 · 청약 내역 조회함", 3000)
} else if (sub && sub.state == "fail") {
StopMacro("구독 청약 내역조회 못 함 - " sub.why, { result: "완료(청약 조회 못 함)", step: "CSMS 청약 내역조회"
, done: "고객정보는 정보창에 넣었고 CSMS 조회(계약자·실사용자 모두 결과 없음)는 끝났습니다"
, els: { hwnd: csmsHwnd, cts: [50019, 50004, 50000], want: ["구독 청약 내역조회", "YYYY.MM.DD", "입력하세요", "조회"] }
, tipWord: "청약 조회 못 함 - 직접 확인" (phoneClip ? "" : " · 클립보드 확인")
, todo: "구독 청약 내역조회는 직접 확인" (phoneClip ? " (전화번호는 클립보드에)" : " - 클립보드 확인") })
return
} else
DoneTip("✅ [F1] 완료 - " cTail, 3000)
} else {
runResult := "완료"
DoneTip("✅ [F1] 완료 - " cTail, 2500)
}
if (!phoneClip && runResult == "완료")
runResult := "완료(클립보드 못 넣음)"
} finally {
EndMacro(runResult)
}
}
CsmsGoTo(targetHwnd) {
global IsMacroRunning, CsmsLookupOn
Fail(err, todo := "") => ({ hwnd: 0, err: err, todo: todo })
TitleCsms(h) {
t := ""
try t := WinGetTitle("ahk_id " h)
return InStr(t, "CSMS") ? true : false
}
stale := false
if (h := CsmsRegHwnd()) {
if TitleCsms(h) {
if !ActivateWin(h)
return Fail("등록한 CSMS 창을 앞으로 가져오지 못함")
Log("F1   CSMS 위치: 등록한 창")
return { hwnd: h, err: "", todo: "" }
}
stale := true
Log("F1   CSMS 위치: 등록한 창에 CSMS 화면 없음 -> 2번 탭 먼저")
}
if !ActivateWin(targetHwnd)
return Fail("상담 창을 앞으로 가져오지 못함")
Sleep(80)
Send("^2")
t0 := A_TickCount
ok := WaitUntil(() => TitleCsms(targetHwnd), WaitMs(1500), 50)
ms := A_TickCount - t0
if (!IsMacroRunning)
return Fail("중지됨")
if (ok) {
Log("F1   CSMS 위치: 2번 탭 (" ms "ms)")
return { hwnd: targetHwnd, err: "", todo: "" }
}
reg := WinRegNow()
reg.main := targetHwnd, reg.csms := 0
cands := ChromeRoleCands(ChromeWinList(), "csms", reg)
n := cands.Length
Log("F1   CSMS 위치: 2번 탭 아님 (" ms "ms) -> 따로 띄운 CSMS 창 후보 " n "개")
if (n == 0 && !CsmsLookupOn) {
Log("F1   CSMS 위치: CSMS조회 끔 - 2번 탭에 둠 (따로 띄운 CSMS 창 없음)")
return { hwnd: targetHwnd, err: "", todo: "" }
}
if WinActive("ahk_id " targetHwnd)
Send("^1")
else
Log("F1   CSMS 위치: 상담 창이 앞이 아니라 ^1 안 보냄")
if (n == 1) {
WinAutoRegister(cands[1], "csms", 1)
if !ActivateWin(cands[1])
return Fail("자동 등록한 CSMS 창을 앞으로 가져오지 못함")
Log("F1   CSMS 위치: 따로 창 자동 등록" (stale ? " (등록 창을 바꿈)" : ""))
return { hwnd: cands[1], err: "", todo: "" }
}
if (n > 1)
return Fail("2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창이 " n "개 (어느 창인지 모름)", CsmsLookupOn ? "CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1" : "CSMS 창 Alt+Q [F3] 등록 (이동은 직접)")
return Fail("2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창도 없음")
}
CsmsSearchPhone(targetHwnd, phoneNum, &note := "", &out := 0) {
global IsMacroRunning, BgStopNote
note := ""
out := { pressed: false, again: false, state: "", kind: "", name: "", birth: "", addr: "", phone: "", endDate: "", startDate: "", contractNo: "", sub: 0 }
IsCsmsTab() {
t := ""
try t := WinGetTitle("ahk_id " targetHwnd)
return InStr(t, "CSMS")
}
tr := CsmsMainTabReady(targetHwnd, "F1   CSMS", IsCsmsTab)
sc := tr.s
if (tr.stage == "settle") {
if (!IsMacroRunning)
return "중지됨"
if !IsCsmsTab()
return "CSMS 화면이 아님 (창 제목에 CSMS 없음)"
if (!IsObject(sc) || !sc.tab)
return "하단 '고객 통합 관리' 탭을 찾지 못함"
if (sc.tabSel != 1)
return "하단 '고객 통합 관리' 탭의 선택 상태를 확인하지 못함"
if (IsObject(sc) && sc.HasOwnProp("rowFar") && sc.rowFar != "")
return "전화번호 칸과 '조회' 단추가 세로로 너무 떨어짐 (" sc.rowFar "px - 100px까지)"
if (IsObject(sc) && sc.HasOwnProp("pairN") && sc.pairN > 0)
return "전화번호 칸을 고르지 못함 (연락처 종류 칸이 붙은 입력칸 " sc.pairN "개 중 값에 '연락처'가 든 것 " sc.contactN "개 · 값을 못 읽음 " sc.unreadN "개 - 1개여야 함)"
return "전화번호 입력칸·조회 단추를 찾지 못함"
}
if (tr.stage == "click")
return "중지됨"
if (tr.stage == "switch")
return IsMacroRunning ? "하단 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함" : "중지됨"
pair := sc
cleared := false
if ((r := CsmsClearExtra(targetHwnd, IsCsmsTab, &cleared)) != "")
return SubStr(r, 2)
if (cleared) {
s0 := 0
if !WaitUntil(() => (IsCsmsTab() && (s0 := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input) ? s0 : 0, WaitMs(1500), 100)
return IsMacroRunning ? (IsCsmsTab() ? "칸 비우기 뒤 전화번호 입력칸·조회 단추를 다시 찾지 못함" : "CSMS 화면이 아님 (창 제목에 CSMS 없음)") : "중지됨"
pair := s0
}
kindVal := "", pre := 0, preSig := 0
if ((r := CsmsKindAndSearch(targetHwnd, phoneNum, pair, "계약자연락처", false, IsCsmsTab, &note, &kindVal, &pre, &preSig)) != "")
return r
out.pressed := true
clipTail := ""
try clipTail := (A_Clipboard == phoneNum) ? " (전화번호는 클립보드에 있습니다)" : ""
BgStopNote := "고객정보 추출·CSMS 조회는 끝났습니다. 결과 확인은 직접 해 주세요" clipTail
mode := CsmsKindMode(kindVal)
SetStep("CSMS 결과 기다림")
w := CsmsWaitResult(targetHwnd, phoneNum, mode, pre, preSig)
if (!IsMacroRunning)
return "중지됨"
if (w.state == "")
return "'조회' 뒤 결과 있음·없음을 가리지 못함 (" CsmsResultCounts(w.res) ")"
redo := (w.state == "none" && kindVal == "계약자연락처")
if (redo && !StageOn("F1실사용자"))
StageSkip("F1실사용자", " (청약 내역 조회도)"), redo := false
if (redo) {
Log("F1   CSMS '계약자연락처' 조회 결과 없음 -> '실사용자연락처'로 다시 조회")
SetStep("CSMS 실사용자 다시 조회")
out.again := true
BgStopNote := "고객정보 추출·CSMS 계약자연락처 조회(결과 없음)는 끝났습니다. 실사용자연락처 조회·결과 확인은 직접 해 주세요" clipTail
s := 0
if !WaitUntil(() => (IsCsmsTab() && (s := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input) ? s : 0, WaitMs(1500), 100)
return IsMacroRunning ? (IsCsmsTab() ? "다시 조회할 전화번호 입력칸·조회 단추를 찾지 못함" : "CSMS 화면이 아님 (창 제목에 CSMS 없음)") : "중지됨"
note2 := ""
if ((r := CsmsKindAndSearch(targetHwnd, phoneNum, s, "실사용자연락처", true, IsCsmsTab, &note2, &kindVal, &pre, &preSig)) != "")
return (r == "중지됨") ? r : "'계약자연락처' 결과 없음 -> 다시 조회 못 함: " r
BgStopNote := "고객정보 추출·CSMS 조회(계약자연락처 결과 없음 -> 실사용자연락처)는 끝났습니다. 결과 확인은 직접 해 주세요" clipTail
mode := "실사용자"
SetStep("CSMS 실사용자 결과 기다림")
w := CsmsWaitResult(targetHwnd, phoneNum, mode, pre, preSig)
if (!IsMacroRunning)
return "중지됨"
if (w.state == "")
return "'실사용자연락처'로 다시 조회한 뒤 결과 있음·없음을 가리지 못함 (" CsmsResultCounts(w.res) ")"
}
out.state := w.state
if (w.state == "found") {
preAddrOk := w.addrOk
pickNeed := (IsObject(w.res) && w.res.HasOwnProp("pickNeed") && w.res.pickNeed)
if (pickNeed && !StageOn("F1고객줄")) {
StageSkip("F1고객줄", " (이름·생년월일만)")
sel := { res: 0, nameOnly: true, note: "아래 고객 선택 못 함 - 직접 눌러 주세요", err: "", picked: false, conOk: true, grpOk: true }
} else
sel := pickNeed ? CsmsPickRow(targetHwnd, phoneNum, mode, w)
: { res: 0, nameOnly: false, note: "", err: "", picked: false, conOk: true, grpOk: true }
if (sel.err != "")
return sel.err
pickPhoneOk := true
if (IsObject(sel.res) && !sel.nameOnly) {
w.res := sel.res, w.stale := false
w.addrOk := (preAddrOk && sel.conOk)
pickPhoneOk := sel.grpOk
}
out.kind := (mode != "") ? mode : (w.res.groupHit ? "계약자" : "실사용자")
out.name := w.res.name, out.birth := w.res.birth, out.addr := w.addrOk ? w.res.addr : ""
out.endDate := w.addrOk ? w.res.endDate : ""
out.startDate := w.addrOk ? w.res.startDate : ""
out.contractNo := w.addrOk ? w.res.contractNo : ""
phoneSure := (w.res.groupHit || out.again)
out.phone := (phoneSure && pickPhoneOk) ? w.res.custPhone : ""
if (sel.nameOnly)
out.addr := "", out.phone := "", out.endDate := "", out.startDate := "", out.contractNo := "", out.pickNote := sel.note
else if (sel.picked && !w.addrOk)
out.pickNote := "아래 고객 주소 못 읽음 - 직접 확인"
if (!preAddrOk)
Log("F1   CSMS 계약 목록이 조회 뒤 바뀌지 않음 -> 주소 빈 값 (한도 " WaitMs(5000) "ms)")
Log("F1   CSMS 결과 있음 (" out.kind " 조회 · 고객 줄 " w.res.custRowN "개 · 이름 " StrLen(out.name) "자 · 생년월일 " StrLen(out.birth) "자 · 주소 " StrLen(out.addr) "자"
. " · 휴대폰 " StrLen(out.phone) "자(묶음 " w.res.custPhoneGrpN "개 · 번호 " w.res.custPhoneNumN "가지"
. (!phoneSure ? " - 앞 고객 것일 수 있어 안 넣음" : !pickPhoneOk ? " - 고른 뒤 묶음 안 바뀜 (빈 값)" : (w.res.custPhoneNumN >= 2) ? " - 빈 값" : "") ")"
. " · 종료일 " StrLen(out.endDate) "자"
. ((w.res.endHdrN >= 2) ? " · 종료일 머리글 " w.res.endHdrN "개 - 빈 값" : "")
. ((out.endDate != "" && out.startDate == "") ? " · 시작일 못 읽음" ((w.res.startHdrN >= 2) ? " (머리글 " w.res.startHdrN "개)" : "") : "")
. ((w.addrOk && w.res.addrDelSkip) ? " · 주소 해지·만기 " w.res.addrDelSkip "줄 건너뜀" : "")
. (w.stale ? " · 고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음" : "")
. ((out.contractNo != "") ? " · 계약번호 기억 (주소 계약)" : " · 계약번호 못 읽음") ")")
if (w.addrOk && w.res.addrAllDel)
Log("F1   CSMS 주소 고를 계약이 모두 해지·만기 -> 맨 위 계약 주소 (그대로)")
} else
Log("F1   CSMS 결과 없음" (out.again ? " (계약자연락처·실사용자연락처 모두)" : " (" ((mode != "") ? mode : "연락처 종류 모름") " 조회)"))
if (w.state == "none" && out.again && !StageOn("F1청약"))
StageSkip("F1청약")
else if (w.state == "none" && out.again) {
SetStep("CSMS 청약 내역조회")
BgStopNote := "고객정보 추출·CSMS 조회(계약자·실사용자 모두 결과 없음)는 끝났습니다. 구독 청약 내역조회는 직접 해 주세요" clipTail
out.sub := CsmsSubscribeLookup(targetHwnd, phoneNum)
if (!IsMacroRunning)
return "중지됨"
}
return ""
}
CsmsMainTabReady(h, logHead, titleOk := 0) {
s := 0
Ok() => !IsObject(titleOk) || titleOk.Call()
Done(r, tabbed) {
if (r.HasOwnProp("btnOff") && r.btnOff)
Log(logHead " '조회' 단추가 창 밖 (CSMS 창이 좁음) -> 화면 밖 '조회'로 짝 지음")
if (r.HasOwnProp("rowDy") && r.rowDy != "")
Log(logHead " '조회' 단추가 전화번호 칸과 다른 줄 (CSMS 창이 좁음) -> 하나뿐인 '조회'로 짝 지음 (세로 " r.rowDy "px)")
return { s: r, stage: "ok", tabbed: tabbed }
}
if !WaitUntil(() => (Ok() && (s := FlowScan.ScanCsmsPhoneSearch(h)).tab && (s.tabSel == 0 || (s.tabSel == 1 && s.input))) ? s : 0, WaitMs(3000), 100)
return { s: s, stage: "settle", tabbed: false }
if (s.tabSel == 1)
return Done(s, false)
Log(logHead " 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름")
if !SafeClick(s.tab, 50)
return { s: s, stage: "click", tabbed: false }
s2 := 0
if !WaitUntil(() => (Ok() && (s2 := FlowScan.ScanCsmsPhoneSearch(h)).tab && s2.tabSel == 1 && s2.input) ? s2 : 0, WaitMs(3000), 100)
return { s: s2, stage: "switch", tabbed: false }
return Done(s2, true)
}
CsmsSubscribeLookup(targetHwnd, phoneNum) {
global IsMacroRunning
Fail(why) {
Log("F1   CSMS 청약 내역조회 못 함 - " why)
return { state: "fail", why: why }
}
Ready(s) => (s.ok && s.tab && s.tabSel == 1 && s.date && s.phoneIn && s.btn)
s := FlowScan.ScanCsmsSubscribe(targetHwnd)
if (!s.ok)
return Fail("화면을 읽지 못함")
if (!s.tab)
return Fail("하단 '구독 청약 내역조회' 탭을 찾지 못함")
if !Ready(s) {
if (s.tabSel != 1) {
Log("F1   CSMS 결과 없음 -> 하단 '구독 청약 내역조회' 탭 누름")
if !SafeClick(s.tab, 50)
return Fail("중지됨")
}
if !WaitUntil(() => Ready(s := FlowScan.ScanCsmsSubscribe(targetHwnd)), WaitMs(3000), 100)
return IsMacroRunning ? Fail("청약 탭으로 바뀌거나 등록일자·휴대폰번호(계약자) 칸·조회 단추가 보이는 것을 확인하지 못함 (탭 선택 " s.tabSel " · 등록일자 칸 " (s.date ? 1 : 0) " · 휴대폰번호 칸 " (s.phoneIn ? 1 : 0) " · 조회 단추 " s.btnN "개" (s.ok ? "" : " · 화면 읽기 실패") ")") : Fail("중지됨")
}
dv := ""
try dv := UIAHelper.GetValue(s.date.ref)
if (RegExReplace(dv, "\D") == "20260101") {
Log("F1   CSMS 청약 등록일자 시작이 이미 기준일 -> 그대로")
} else {
if !SafeClick(s.date, 50)
return Fail("중지됨")
fi := ""
if ((fr := WaitFocus("YYYY.MM.DD", 50004, &fi)) != 1)
return IsMacroRunning ? Fail("등록일자 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") " - " fi ") - 입력하지 않음") : Fail("중지됨")
Send("^a")
Sleep(50)
SendText("2026.01.01")
fn := "", fv := ""
if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == "20260101"), WaitMs(1000), 50, 2)
return IsMacroRunning ? Fail("등록일자 입력 확인 안 됨 (" ((fn == "YYYY.MM.DD") ? "읽은 값 모양 '" SubStr(RegExReplace(RegExReplace(fv, "\d", "9"), "[^9.\-/]", "?"), 1, 20) "'" : "커서가 등록일자 칸 밖") ")") : Fail("중지됨")
Log("F1   CSMS 청약 등록일자 시작을 기준일로 바꿈")
}
if !SafeClick(s.phoneIn, 50)
return Fail("중지됨")
fi := ""
if ((fr := WaitFocus("입력하세요", 50004, &fi)) != 1)
return IsMacroRunning ? Fail("휴대폰번호(계약자) 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") " - " fi ") - 입력하지 않음") : Fail("중지됨")
Send("^a")
Sleep(50)
SendText(phoneNum)
fn := "", fv := ""
if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), WaitMs(1000), 50, 2)
return IsMacroRunning ? Fail("휴대폰번호(계약자) 입력 확인 안 됨 (" ((fn == "입력하세요") ? "읽은 값 " StrLen(RegExReplace(fv, "\D")) "자리" : "커서가 휴대폰번호 칸 밖") ")") : Fail("중지됨")
pre := FlowScan.ScanCsmsSubscribe(targetHwnd)
btn := (pre.ok && pre.btn) ? pre.btn : s.btn
if !(pre.ok && pre.btn)
Log("F1   CSMS 청약 '조회' 전 다시 읽기 " (pre.ok ? "단추 " pre.btnN "개" : "실패") " - 처음 찾은 단추로 누름")
if !SafeClick(btn, 50)
return Fail("중지됨")
Log("F1   CSMS 청약 내역 '조회' 누름 - 결과는 보지 않음(사용자 2026-11-09)")
return { state: "done", why: "" }
}
ContactCardPick(titles, links) {
out := { phone: "", why: "", titleN: titles.Length, linkN: links.Length, pairN: 0 }
if (!titles.Length) {
out.why := "'전화번호1' 칸 제목 없음"
return out
}
perTitle := []
for t in titles {
tb := 0, tie := false
for l in links {
if (l.y - t.y < 10 || l.y - t.y > 30 || Abs(l.x - t.x) > 10)
continue
d := (l.y - t.y) + Abs(l.x - t.x)
out.pairN++
if (!tb || d < tb.d)
tb := { d: d, num: l.num }, tie := false
else if (d == tb.d && l.num != tb.num)
tie := true
}
if (tb)
perTitle.Push({ num: tb.num, tie: tie })
}
if (!perTitle.Length) {
out.why := "'전화번호1' 짝 링크 없음"
return out
}
nums := Map()
for pt in perTitle {
if (pt.tie) {
out.why := "'전화번호1' 짝이 여럿이라 애매"
return out
}
nums[pt.num] := true
}
if (nums.Count > 1) {
out.why := "'전화번호1' 짝이 여럿이라 애매"
return out
}
out.phone := perTitle[1].num
return out
}
ContactCardNamePick(title, vals) {
out := { name: "", why: "", valN: vals.Length, pairN: 0 }
best := 0, tie := false
h := (title.HasOwnProp("h") && title.h > 0) ? title.h : 17
for v in vals {
dy := v.y - title.y
if (dy < 0.5 * h || dy > 2 * h || Abs(v.x - title.x) > h)
continue
d := dy + Abs(v.x - title.x)
out.pairN++
if (!best || d < best.d)
best := { d: d, name: v.name }, tie := false
else if (d == best.d && v.name != best.name)
tie := true
}
if (!best)
out.why := "'고객명' 짝 값 없음"
else if (tie)
out.why := "'고객명' 짝이 여럿이라 애매"
else
out.name := best.name
return out
}
CsmsPickRow(targetHwnd, phoneNum, mode, w := 0) {
global IsMacroRunning
out := { res: 0, nameOnly: false, note: "", err: "", picked: false, conOk: true, grpOk: true }
NameOnly(why, note := "아래 고객 선택 못 함 - 직접 눌러 주세요") {
Log("F1   CSMS " why " - 이름·생년월일만 (주소·휴대폰 빈 값)")
out.nameOnly := true, out.note := note
return out
}
SigPart(sgx, k) => (IsObject(sgx) && sgx.HasOwnProp(k)) ? sgx.%k% : ""
r0 := 0, sg0 := 0, cell := 0, prevSg := 0, r0Ok := false
preHit := (IsObject(w) && w.HasOwnProp("preHit") && w.preHit)
holdLeft := preHit ? Max(0, WaitMs(1000) - (A_TickCount - w.t0)) : 0, holdEnd := A_TickCount + holdLeft
Stable0() {
s0 := 0, c0 := 0
r0 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode, &s0, false, &c0)
r0Ok := (r0.ok && r0.found && IsObject(s0))
same := (r0Ok && IsObject(prevSg) && SigPart(prevSg, "cust") == SigPart(s0, "cust") && SigPart(prevSg, "con") == SigPart(s0, "con") && SigPart(prevSg, "grp") == SigPart(s0, "grp"))
if (A_TickCount < holdEnd)
same := false, prevSg := 0
else
prevSg := r0Ok ? s0 : 0
sg0 := s0, cell := c0
return same ? 1 : 0
}
stable := WaitUntil(Stable0, WaitMs(500) + holdLeft, 100, 3)
if (preHit)
Log("F1   CSMS 같은 번호 다시 조회 - 고르기 전 '조회' 뒤 " WaitMs(1000) "ms 기다린 뒤 두 번 읽음")
if (!IsMacroRunning) {
out.err := "중지됨"
return out
}
if (!r0Ok)
return NameOnly("고르기 전 다시 읽기 실패 (결과 있음 아님)")
if (!stable)
return NameOnly("고르기 전 화면이 그려지는 중 (두 번 읽기 다름)")
sg := 0, r2 := 0, noneSince := 0, conOk := false, grpOk := false, base := 0
noneMs := WaitMs(1500)
ConChanged() {
s2 := 0
r2 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode, &s2)
sg := s2
if !(r2.ok && IsObject(s2))
return 0
if (s2.conNone) {
if (!noneSince)
noneSince := A_TickCount
conOk := (A_TickCount - noneSince >= noneMs)
} else {
noneSince := 0
conOk := (s2.conDrawn && s2.con != base.con)
}
grpOk := (SigPart(s2, "grp") != SigPart(base, "grp") || (phoneNum != "" && RegExReplace(r2.custPhone, "\D") == phoneNum))
return (conOk && grpOk) ? 1 : 0
}
if (!r0.pickNeed)
return NameOnly("다시 읽으니 쓸 줄이 이미 골라짐", "아래 고객 주소·번호 못 읽음 - 직접 확인")
SetStep("CSMS 고객 줄 고르기")
Log("F1   CSMS 고객 줄 " r0.custRowN "개 - 생년월일 있는 " r0.pickIdx "째 줄이 " (r0.pickFKnown ? "골라져 있지 않음" : "맨 위 줄이 아님 (골라진 줄 못 가림)") " -> 그 줄 이름 칸 누름")
if !IsObject(cell)
return NameOnly("고를 줄 이름 칸을 못 찾음")
if (!WinActive("ahk_id " targetHwnd) && !ClickFrontIsOther(WinActive("A"), targetHwnd))
return NameOnly("앞 창이 상담 크롬 창이 아니라 고객 줄을 누르지 않음")
if !SafeClick(cell, 50) {
out.err := "중지됨"
return out
}
out.picked := true
r1 := 0, goneN := 0, lastOk := true
Picked() {
r1 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode)
lastOk := r1.ok
goneN := (r1.ok && !r1.custHdr) ? goneN + 1 : 0
return (goneN >= 3 || (r1.ok && r1.pickFocused)) ? 1 : 0
}
ok := WaitUntil(Picked, WaitMs(1500), 100, 2)
if (!IsMacroRunning) {
out.err := "중지됨"
return out
}
if (goneN >= 3 || (!ok && goneN > 0)) {
out.err := "고객 줄을 누른 뒤 고객 목록이 보이지 않음 (다른 화면·창이 뜬 것으로 봄)"
return out
}
if (!ok && !lastOk) {
out.err := "고객 줄을 누른 뒤 고객 목록을 읽지 못함 (다른 화면·창이 뜬 것으로 봄)"
return out
}
if (!ok)
return NameOnly("아래 고객 줄 고르기 확인 안 됨")
base := sg0, noneSince := 0
WaitUntil(ConChanged, WaitMs(3000), 100, 2)
if (!IsMacroRunning) {
out.err := "중지됨"
return out
}
if (!IsObject(r2) || !r2.ok || !r2.custHdr) {
out.err := "고객 줄을 누른 뒤 고객 목록을 읽지 못함 (다른 화면·창이 뜬 것으로 봄)"
return out
}
tail := (conOk ? "바뀜" : "안 바뀜 (한도 " WaitMs(3000) "ms) -> 주소 빈 값") (grpOk ? "" : " · 오른쪽 묶음 안 바뀜 -> 휴대폰 빈 값")
if (!r2.found)
return NameOnly("아래 고객 줄 고름 -> 계약 목록 " tail " · 번호가 맞는 칸·묶음 없음", "아래 고객 주소·번호 못 읽음 - 직접 확인")
Log("F1   CSMS 아래 고객 줄 고름 -> 계약 목록 " tail " (계약 칸 " r2.contractCellN "개)")
out.res := r2, out.conOk := conOk, out.grpOk := grpOk
return out
}
CsmsKindMode(val) => (val == "계약자연락처") ? "계약자" : (val == "실사용자연락처") ? "실사용자" : ""
CsmsResultCounts(r) {
if !IsObject(r)
return "읽기 없음"
if (!r.ok)
return "화면 읽기 실패"
return "머리글 " r.hdrN "개 · '구독고객명' 머리글 " (r.custHdr ? "있음" : "없음") " · 이름 칸 " r.nameCellN "개 · 번호 일치 "
. ((r.groupHit || r.contractHit) ? "있음" : "없음") " · '조회결과가 없습니다' " r.noResN "개(고객 목록 " r.noResCust ")"
}
CsmsWaitResult(targetHwnd, phone, mode, pre, preSig) {
known := (IsObject(pre) && pre.ok && IsObject(preSig))
start := A_TickCount, hold := WaitMs(1500), noneHold := WaitMs(1000), last := 0
preHit := (known && pre.found)
custOk := false, conOk := false, noneSince := 0, byPre := false
preCon := ""
Check() {
chkSig := 0
last := FlowScan.ScanCsmsResult(targetHwnd, phone, mode, &chkSig)
sig := chkSig
if (!last.found) {
custOk := false, conOk := false, noneSince := 0, preCon := ""
return (last.none && A_TickCount - start >= noneHold)
}
if (preHit) {
custOk := true, byPre := true
if (sig.conDrawn) {
noneSince := 0
conOk := (preCon != "" && sig.con == preCon)
} else if (sig.conNone) {
if (!noneSince)
noneSince := A_TickCount
conOk := (A_TickCount - noneSince >= hold)
} else {
conOk := false, noneSince := 0
}
preCon := sig.conDrawn ? sig.con : ""
return conOk
}
custOk := (!known || sig.cust !== preSig.cust)
if (sig.conDrawn) {
noneSince := 0
conOk := (!known || sig.con !== preSig.con)
} else if (sig.conNone && custOk) {
if (!noneSince)
noneSince := A_TickCount
conOk := (A_TickCount - noneSince >= hold)
} else {
conOk := false, noneSince := 0
}
return (custOk && conOk)
}
WaitUntil(Check, WaitMs(5000), 150, 2)
st := "", stale := false
if IsObject(last) {
if (last.found) {
st := "found"
stale := !custOk
} else if (last.none && A_TickCount - start >= noneHold)
st := "none"
}
return { state: st, res: last, addrOk: (st == "found" && conOk), stale: stale, preHit: (st == "found" && byPre), t0: start }
}
CsmsKindAndSearch(targetHwnd, phoneNum, pair, want, again, isCsms, &note := "", &kindVal := "", &pre := 0, &preSig := 0) {
global IsMacroRunning
note := "", kindVal := "", pre := 0, preSig := 0
IsCsmsTab() => isCsms()
kindWhy := "", touched := false
KindText(v) => (v == "") ? "(빈 값)" : (v == "실사용자연락처" || v == "계약자연락처") ? "'" v "'" : "(다른 값 " StrLen(v) "자)"
Loop 1 {
if (pair.comboVal == want)
break
Log("F1   CSMS 연락처 종류 " KindText(pair.comboVal) " -> 키보드로 '" want "' 고름")
s2 := 0
Changed() => (IsCsmsTab() && (s2 := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input && s2.comboVal == want) ? s2 : 0
if !IsCsmsTab()
return "CSMS 화면이 아님 (창 제목에 CSMS 없음)"
touched := true
r := CsmsKeyPick(targetHwnd, want, pair.combo, pair.comboVal, IsCsmsTab)
if (SubStr(r, 1, 1) == "!")
return SubStr(r, 2)
if (r != "") {
kindWhy := r
break
}
if !WaitUntil(Changed, WaitMs(1500), 100) {
if (!IsMacroRunning)
return "중지됨"
kindWhy := "키보드로 골랐는데도 연락처 종류가 '" want "'로 바뀐 것을 확인하지 못함"
break
}
pair := s2, touched := false
Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (키보드)")
}
if (kindWhy != "") {
if (touched) {
s3 := 0
if !WaitUntil(() => (IsCsmsTab() && (s3 := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input) ? s3 : 0, WaitMs(1500), 100)
return IsMacroRunning ? (IsCsmsTab() ? "연락처 종류를 못 바꾼 뒤 전화번호 입력칸·조회 단추를 다시 찾지 못함" : "CSMS 화면이 아님 (창 제목에 CSMS 없음)") : "중지됨"
pair := s3
}
if (pair.combo && pair.comboVal == want) {
Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (늦게 확인 - 앞 단계: " kindWhy ")")
kindWhy := ""
} else if (again) {
Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 다시 조회하지 않음 (지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "): " kindWhy)
return "연락처 종류를 '" want "'로 바꾸지 못함 (" kindWhy ")"
} else {
Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "로 조회: " kindWhy)
note := "연락처 종류를 '" want "'로 바꾸지 못해 지금 선택된 종류"
. ((pair.combo && pair.comboVal != "") ? "('" pair.comboVal "')" : "") "로 조회했습니다 (" kindWhy ")"
}
}
kindVal := pair.combo ? pair.comboVal : ""
if (again) {
inVal := ""
try inVal := UIAHelper.GetValue(pair.input.ref)
if (RegExReplace(inVal, "\D") == phoneNum) {
Log("F1   CSMS 입력칸 번호가 인입번호와 같음 -> 다시 입력하지 않고 '조회'")
ps := 0
pre := CsmsPreRead(targetHwnd, phoneNum, kindVal, &ps)
preSig := ps
if !SafeClick(pair.button, 50)
return "중지됨"
return ""
}
Log("F1   CSMS 입력칸 번호가 인입번호와 다름 (" StrLen(RegExReplace(inVal, "\D")) "자리) -> 다시 입력")
}
if !SafeClick(pair.input, 50)
return "중지됨"
fi := ""
if ((fr := WaitFocus("입력하세요.", 0, &fi)) != 1) {
if (!IsMacroRunning)
return "중지됨"
Log("F1   CSMS 입력칸 커서 확인 안 됨 - " fi)
return (fr == -1) ? "입력칸에 커서가 있는지 확인할 수 없어 입력하지 않음" : "입력칸에 커서가 들어가지 않아 입력하지 않음"
}
fn := "", fv := ""
Send("^a")
Sleep(50)
SendText(phoneNum)
if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), WaitMs(1000), 50, 2)
return IsMacroRunning ? "입력된 번호를 확인하지 못해 '조회'는 누르지 않음" : "중지됨"
ps := 0
pre := CsmsPreRead(targetHwnd, phoneNum, kindVal, &ps)
preSig := ps
if !SafeClick(pair.button, 50)
return "중지됨"
return ""
}
CsmsClearExtra(targetHwnd, isCsms, &changed := false) {
global IsMacroRunning
changed := false
fields := FlowScan.ScanCsmsExtraFields(targetHwnd)
parts := [], anyFound := false
for f in fields {
if !f.found {
parts.Push(f.label " 없음")
continue
}
anyFound := true
if (f.dup) {
parts.Push(f.label " 이름표 2개 이상 - 건드리지 않음")
continue
}
if !f.input {
parts.Push(f.label " 칸 못 찾음")
continue
}
v := ""
try v := UIAHelper.GetValue(f.input.ref)
if (Trim(v) == "") {
parts.Push(f.label " 빈 칸")
continue
}
if (!IsMacroRunning)
return "!중지됨"
if !isCsms()
return "!CSMS 화면이 아님 (창 제목에 CSMS 없음)"
SetStep("CSMS 조회 전 칸 비우기")
changed := true
if !SafeClick(f.input, 50)
return "!중지됨"
fi := ""
if ((fr := WaitFocus("입력하세요.", 50004, &fi)) != 1) {
if (!IsMacroRunning)
return "!중지됨"
parts.Push(f.label " 못 비움 (커서 확인 안 됨 - " fi ")")
continue
}
fn := "", fv := ""
if (!UIAHelper.GetFocused(&fn, &fv, true) || fv != v) {
parts.Push(f.label " 못 비움 (커서가 다른 칸)")
continue
}
Send("^a")
Sleep(50)
Send("{Delete}")
ref := f.input.ref
if WaitUntil(() => (Trim(UIAHelper.GetValue(ref)) == ""), WaitMs(1000), 50, 2)
parts.Push(f.label " 비움")
else {
if (!IsMacroRunning)
return "!중지됨"
parts.Push(f.label " 못 비움 (값이 남음)")
}
}
if !anyFound
Log("F1   CSMS 조회 전 칸 비우기 - 구독고객번호·사업자번호·추가번호조회 칸 없음 (접힘) -> 넘어감")
else {
s := ""
for p in parts
s .= (A_Index > 1 ? " · " : "") p
Log("F1   CSMS 조회 전 칸 비우기 - " s)
}
return ""
}
CsmsPreRead(targetHwnd, phoneNum, kindVal, &preSig := 0) {
global IsMacroRunning
preSig := 0
got := 0, gotSig := 0
PreTry() {
trySig := 0
got := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, CsmsKindMode(kindVal), &trySig)
gotSig := trySig
return got.ok
}
if (!WaitUntil(PreTry, WaitMs(500), 100, 1, false) && IsMacroRunning)
Log("F1   CSMS 조회 전 결과 표를 읽지 못함 -> 조회 뒤 결과를 조회 전과 비교하지 않음")
preSig := gotSig
return got
}
CsmsKeyPick(targetHwnd, want, combo, curVal, isCsms) {
global IsMacroRunning
FocusOk() {
n := "", v := "", c := 0
if !UIAHelper.GetFocused(&n, &v, false, &c)
return false
if (c == 50007)
return (n == "계약자연락처" || n == "실사용자연락처")
return (c == 50003 && UIAHelper.GetFocused(&n, &v, true, &c) && c == 50003 && Trim(v) == curVal)
}
KeyCheck() => !IsMacroRunning ? "!중지됨"
: (!WinActive("ahk_id " targetHwnd) || !isCsms()) ? "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
: !FocusOk() ? "연락처 종류 칸에서 커서가 벗어나 키보드로 고르지 않음" : ""
Scan() => FlowScan.ScanCsmsListOption(targetHwnd, want, combo)
if (!isCsms() || (!WinActive("ahk_id " targetHwnd) && !ClickFrontIsOther(WinActive("A"), targetHwnd)))
return "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
if !FocusOk() {
if !SafeClick(combo, 50)
return "!중지됨"
if !WaitUntil(FocusOk, WaitMs(1000), 50, 2)
return IsMacroRunning ? "연락처 종류 칸에 커서가 들어가지 않아 키보드로 고르지 않음" : "!중지됨"
}
lo := Scan()
if (!lo.any) {
if ((why := KeyCheck()) != "")
return why
Send("{Down}")
lo := WaitUntil(() => (o := Scan()).any ? o : 0, WaitMs(1500), 50)
if (!lo)
return IsMacroRunning ? "아래 화살표로도 연락처 종류 목록이 열리지 않음" : "!중지됨"
}
Loop 4 {
if (lo.hi)
break
if (!lo.opt)
return "연락처 종류 목록에서 '" want "' 항목을 찾지 못함 (맞는 항목 " lo.n "개 / 키보드)"
if ((why := KeyCheck()) != "")
return why
prevY := lo.hiY
Send((prevY >= 0 && lo.opt.cy < prevY) ? "{Up}" : "{Down}")
lo := WaitUntil(() => ((o := Scan()).hi || o.hiY != prevY) ? o : 0, WaitMs(600), 50)
if (!lo) {
if (!IsMacroRunning)
return "!중지됨"
lo := Scan()
}
}
if (!lo.hi)
return "'" want "' 항목을 화살표로 강조하지 못함"
if ((why := KeyCheck()) != "")
return why
Send("{Enter}")
return ""
}
F2Step(name) => SetStep(name)
F2Stop(reason, todo := "", cts := 0, focus := false) {
global IsMacroRunning, MacroName, BgStopNote
if (!IsMacroRunning)
return
if (todo == "" && InStr(MacroName, "2부") && BgStopNote == "")
todo := "증상 고르기와 [저장]은 직접 해 주세요"
if (todo != "" && InStr(MacroName, "(Shift+F2)"))
todo := RegExReplace(todo, "(?<![\w+])F2(?!\w)", "Shift+F2")
StopMacro(reason, { todo: todo, cleanup: F2StopCleanup, els: { hwnd: GetTargetChromeHwnd(), cts: (cts ? cts : 0), focus: focus } })
}
F2StopCleanup() {
global Step3Context
RestoreStep3Clipboard()
Step3Context := {}
}
F2AfterRun() {
global F2RecMenuPending
if (F2RecMenuPending) {
F2RecMenuPending := false
SetTimer(ShowRecommendMenuIfIdle, -1)
}
}
TreeCause() => (FlowScan.treeMixed ? " (목록이 섞여 보임)" : FlowScan.treeScrolled ? " (목록이 밀려 있음)" : "")
F2SympStopWhy(st) {
return (st == 1) ? "" : (st == 0) ? "증상 줄이 골라지지 않음 (다시 눌러도)" : (st == -1) ? "증상 줄이 골라졌는지 읽지 못함"
: (st == -2) ? "증상 줄 이름이 바뀜" : "증상 줄이 골라졌는지 확인 못 함 (" st ")"
}
F2ListCleared(rows) => (FlowScan.lastScanOk && !FlowScan.treeMixed && !FlowScan.treeScrolled && rows.Length == 0)
F2ProductUnmapped(rawName) {
info := GetProductInfo(rawName)
return (info.HasOwnProp("unmapped") && info.unmapped) ? true : false
}
AiReclickSkipOk(contractNo, aiContract, aiTick, recTick) {
return (contractNo != "" && aiContract != "" && contractNo == aiContract && aiTick > 0 && recTick > aiTick) ? true : false
}
F2CsmsFrontHwnd() {
global SoftphoneChromeHwnd
h := WinActive("ahk_group SfBrowser")
if (!h || (SoftphoneChromeHwnd && h == SoftphoneChromeHwnd))
return 0
t := ""
try t := WinGetTitle("ahk_id " h)
return (InStr(t, "CSMS") && !InStr(t, "Softphone")) ? h : 0
}
F2CsmsPlan(pk, multi) {
out := { way: "", why: "", todo: "", no: "", prod: "", prods: "", prodN: 0, n: 0, delOut: 0, delIn: 0, badOut: 0, hidden: false
, shown: pk.shownN, total: pk.total, delHi: false, col: pk.hiCol, src: "" }
keyName := multi ? "Shift+F2" : "F2"
if (!pk.ok) {
out.way := multi ? "refuse" : "copy", out.why := "CSMS 화면을 읽지 못함", out.src := "CSMS 화면 읽기 실패"
return out
}
if (pk.hiIn == 0) {
if (multi) {
out.way := "refuse", out.why := pk.list ? "CSMS 계약 목록에서 고른 계약이 없음" : "CSMS 계약 목록 못 찾음"
return out
}
if (pk.hiN == 1 && pk.hiText != "" && !RegExMatch(pk.hiText, "[\r\n]") && !F2ProductUnmapped(pk.hiText)) {
out.way := "prodOnly", out.prod := pk.hiText, out.src := "CSMS 계약 목록 밖 하이라이트 칸 1개가 제품군"
return out
}
out.way := "copy"
out.src := (pk.list ? "CSMS 계약 목록 하이라이트 없음" : "CSMS 계약 목록 없음") " (하이라이트 칸 " pk.hiN "개"
. ((pk.hiN == 1) ? " - 제품매핑 제품군 아님" : "") ")"
return out
}
out.way := "stop", out.todo := "CSMS 계약 목록에서 계약을 누른 뒤 " keyName
if (pk.hiIn > 1) {
out.why := "CSMS 계약 목록에서 고른 칸이 여러 개 (" pk.hiIn "개)"
return out
}
if (!pk.hiIdx) {
out.why := "CSMS 계약 목록에서 고른 줄의 계약번호 칸을 못 찾음"
return out
}
con := pk.cons[pk.hiIdx]
out.delHi := con.del
if (!multi && pk.hiCol == "제품군") {
if (pk.hiColText == "" || RegExMatch(pk.hiColText, "[\r\n]")) {
out.why := "CSMS 계약 목록에서 고른 제품군 칸이 비어 있음"
return out
}
out.way := "prodOnly", out.prod := pk.hiColText, out.todo := "", out.src := "CSMS 계약 목록 하이라이트가 제품군 열"
return out
}
if (!con.valid) {
out.why := "CSMS 계약 목록에서 고른 계약의 계약번호 모양이 아님"
return out
}
if (con.prod == "") {
out.why := "CSMS 계약 목록에서 고른 계약의 제품군 칸이 비어 있음"
return out
}
out.prod := con.prod
if (!multi) {
out.way := "screen", out.no := con.no, out.n := 1, out.todo := ""
return out
}
if (pk.total >= 0 && pk.shownN > pk.total) {
out.why := "계약 목록을 잘못 읽음 - 보이는 계약 " pk.shownN "개가 총 " pk.total "건보다 많음"
out.todo := "CSMS 계약 목록을 확인한 뒤 Shift+F2"
return out
}
inclDel := con.del ? true : false
seen := Map(), nos := "", pSeen := Map()
Loop pk.cons.Length - pk.hiIdx + 1 {
rec := pk.cons[pk.hiIdx + A_Index - 1]
if (!rec.valid) {
out.badOut++
continue
}
if seen.Has(rec.no)
continue
seen[rec.no] := true
if (rec.del) {
if (!inclDel) {
out.delOut++
continue
}
out.delIn++
}
nos .= ((nos != "") ? " " : "") rec.no, out.n++
p := Trim(rec.prod, " `t`r`n")
if (p != "" && !pSeen.Has(p))
pSeen[p] := true, out.prods .= ((out.prods != "") ? ", " : "") p, out.prodN++
}
if (!out.n) {
out.why := "넣을 계약 없음 - 모두 해지·만기", out.todo := "해지·만기가 아닌 계약을 누른 뒤 Shift+F2"
return out
}
out.way := "screen", out.no := nos, out.todo := ""
out.hidden := (pk.total >= 0 && pk.total > pk.shownN)
return out
}
F2SubSameOk(midBefore, midName, midIdx, keyword, midSt, subSelCnt, subLen, subIdx, subBeforeOk) {
if (midSt != 1 || subSelCnt != 0 || !subBeforeOk || subLen < Max(1, subIdx) || !IsObject(midBefore) || midBefore.Length == 0)
return false
selN := 0, selName := "", selIdx := 0, kwHit := 0
for i, it in midBefore {
if (it.HasOwnProp("selected") && it.selected == 1)
selN++, selName := it.name, selIdx := i
if (keyword != "" && InStr(it.name, keyword))
kwHit++
}
if (keyword == "" || kwHit * 2 < midBefore.Length)
return false
return (selN == 1 && selName == midName && selIdx == Max(1, midIdx)) ? true : false
}
F2MidReclick(midBefore, midName, midIdx) {
selN := 0, selName := "", selIdx := 0
if IsObject(midBefore)
for i, it in midBefore
if (it.HasOwnProp("selected") && it.selected == 1)
selN++, selName := it.name, selIdx := i
return (selN == 1 && selName == midName && selIdx == Max(1, midIdx)) ? true : false
}
F2ResumePlan(rs, no, prod, on, csms := false, noStIn := "") {
out := { way: "go", why: "", todo: "", yDone: -1, noSt: "unknown", saved: -1, sympSaved: -1, prodMemo: false, editing: false
, doY: false, doNo: false, doProd: false, doSymp: false, redo: false, desc: "", sympVal: "", sympFirst: false }
RowWhy(n) => (n == 2) ? "여럿" : (n == 3) ? "화면 밖" : "없음"
Stop(why, todo) => (out.way := "stop", out.why := why, out.todo := todo, out)
hasNo := (no != ""), hasProd := (prod != "")
sympStage := !on.HasOwnProp("symp") || on.symp
ok := IsObject(rs) && rs.ok
out.editing := ok && (rs.comboHas || rs.noEditHas)
if (ok) {
if (rs.comboHas)
out.yDone := (rs.comboVal == "Y") ? 1 : 0
else if (rs.subRow != "")
out.yDone := (rs.subRow == "구독여부Y구독여부 편집") ? 1 : 0
d := "", got := false
if (rs.noEditHas)
d := RegExReplace(rs.noEditVal, "\D"), got := true
else if (!out.editing && RegExMatch(rs.noRow, "^구독계약번호(.*?)(?:구독계약번호 편집)?$", &m))
d := RegExReplace(m[1], "\D"), got := true
if (got)
out.noSt := F2NoState(d, no)
r := F2RowsRead(rs)
out.saved := r.prod
out.prodMemo := (r.prodMemo && out.saved == 0)
out.sympSaved := r.symp
out.sympVal := r.sympVal
}
if (noStIn != "")
out.noSt := noStIn
yOn := hasNo && on.y, numOn := yOn && on.num, prodOn := hasProd && on.prod, sympOn := prodOn && sympStage
out.doY := yOn && out.yDone != 1
out.doNo := numOn && out.noSt != "same"
ps := out.saved, ss := out.sympSaved
if (csms && (ps == -1 || ss == -1))
ps := 0, ss := 0
otherRedo := (csms && numOn && out.noSt == "other")
if (otherRedo)
ps := 0, ss := 0
out.redo := otherRedo
out.doProd := prodOn && ps != 1
out.doSymp := sympOn
out.sympFirst := (out.doSymp && !out.doProd && !otherRedo && out.saved == 1 && out.sympSaved == 1)
p1 := !hasNo ? "계약번호 기억 없음" : !on.y ? "구독여부 구간 꺼짐" : (out.yDone == 1) ? "구독여부 됨" : "구독여부 넣음"
p2 := !yOn ? "" : !on.num ? "계약번호 구간 꺼짐" : (out.noSt == "same") ? "계약번호 됨"
: (out.noSt == "other") ? (csms ? "계약번호 칸 다른 번호 - 덮어씀" : "계약번호 칸에 다른 번호") : "계약번호 넣음"
p3 := !hasProd ? "제품군 기억 없음" : !on.prod ? "제품 구간 꺼짐" : (out.saved == 1) ? "제품 저장 끝" : (out.saved == 0) ? "제품 저장 전" : "제품 저장 여부 못 읽음"
p4 := !prodOn ? "" : !sympStage ? "증상 구간 꺼짐" : (out.sympSaved == 1) ? "증상 저장 끝 - 다시 고름" : (out.sympSaved == 0) ? "증상 저장 전" : "증상 저장 여부 못 읽음 - 다시 고름"
out.desc := p1 ((p2 != "") ? " · " p2 : "") " · " p3 ((p4 != "") ? " · " p4 : "") ((otherRedo && prodOn) ? " · 다른 계약 - 제품·증상 다시" : "")
if (!csms && numOn && out.noSt == "other")
return Stop("구독계약번호 칸에 다른 번호 있음", "칸의 번호를 확인해 주세요 - 바꾸려면 직접")
if (!csms && prodOn && out.saved == -1)
return Stop("제품이 저장됐는지 읽지 못함 (제품명(소) 줄 " (ok ? RowWhy(rs.prodN) : "화면을 읽지 못함") ")", "제품·증상은 직접 (저장됐는지 화면 확인)")
if (!out.doY && !out.doNo && !out.doProd && !out.doSymp)
out.way := "none"
return out
}
F2NoState(digits, no) {
return (digits == "") ? "empty" : (digits == no) ? "same" : "other"
}
F2RowsRead(rs) {
pm := false, sm := false, sv := ""
p := F2RowSaved(rs.prodRow, rs.prodN, "제품명(소)", &pm)
s := F2RowSaved(rs.sympRow, rs.sympN, "접수증상(소)", &sm, &sv)
return { prod: p, prodMemo: pm, symp: s, sympMemo: sm, sympVal: sv }
}
F2RowSaved(row, n, label, &memo := false, &val := "") {
static note := "저장 시 이 필드가 계산됨"
memo := false, val := ""
if (n != 1 || SubStr(row, 1, StrLen(label)) != label)
return -1
rest := Trim(SubStr(row, StrLen(label) + 1), " `t`r`n")
if (StrLen(rest) >= StrLen(note) && SubStr(rest, -StrLen(note)) == note)
rest := Trim(SubStr(rest, 1, StrLen(rest) - StrLen(note)), " `t`r`n"), memo := true
val := rest
return (rest != "") ? 1 : 0
}
F2SympSame(saved, keyword) {
kw := Trim(keyword, " `t`r`n"), sv := Trim(saved, " `t`r`n")
return (kw != "" && sv != "" && InStr(sv, kw)) ? true : false
}
F2PreSaveCheck(rs) {
out := { memo: false }
if !(IsObject(rs) && rs.ok)
return out
r := F2RowsRead(rs)
out.memo := (r.prodMemo || r.sympMemo)
return out
}
F2SaveRowsDone(memoBefore, rs) {
if (!memoBefore || !(IsObject(rs) && rs.ok))
return false
r := F2RowsRead(rs)
return ((r.prod == 1 && !r.prodMemo) || (r.symp == 1 && !r.sympMemo))
}
F2ResumeDrawerOk(tabSel, searchVal, keyword, mids, subs, midIdx, subIdx) {
if (tabSel != 1 || keyword == "" || Trim(searchVal, " `t`r`n") != keyword || !IsObject(mids) || !IsObject(subs))
return 0
OnlySel(items) {
n := 0, at := 0
for i, it in items
if (it.HasOwnProp("selected") && it.selected == 1)
n++, at := i
return (n == 1) ? at : 0
}
mi := OnlySel(mids), si := OnlySel(subs)
if (!mi || !si || mi != Max(1, midIdx) || si != Max(1, subIdx))
return 0
return { midName: mids[mi].name, subName: subs[si].name }
}
F2ResumeDrawerRead(chromeHwnd, prodInfo) {
d := FlowScan.ScanSearchToolDrawer(chromeHwnd, "prodTab")
if (!d.prodTab || !d.searchInput || d.prodTab.selected != 1)
return 0
sv := Trim(UIAHelper.GetValue(d.searchInput.ref), " `t`r`n")
if (sv != prodInfo.mid)
return 0
x := d.searchInput.x, y := d.searchInput.y + 25
mids := ScanTreeBaseline(chromeHwnd, 2, x, y, true)
subs := IsObject(mids) ? ScanTreeBaseline(chromeHwnd, 3, x, y, true) : 0
return F2ResumeDrawerOk(d.prodTab.selected, sv, prodInfo.mid, mids, subs, prodInfo.midIndex, prodInfo.subIndex)
}
F2ProductStage(chromeHwnd, drawer, numDone, prodInfo) {
global LastProdSearch, IsMacroRunning
F2Step("검색 도구 열기")
drawerJustOpened := false
if (!drawer.isSearchOpen) {
if (!drawer.utilityBtn) {
F2Stop("하단 '검색 도구' 단추 못 찾음 (서랍 열기)", "검색 도구 서랍을 직접 연 뒤 F2", [50000])
return
}
if (!numDone && RecModalBlocks("검색 도구 열기"))
return
if !SafeClick(drawer.utilityBtn, 60)
return
tabSeen := false
if !WaitStableRect(() => (drawer := FlowScan.ScanSearchToolDrawer(chromeHwnd, "prodTab")).prodTab, WaitMs(3000), &tabSeen) {
if RecModalBlocks("검색 도구 열기")
return
F2Stop(tabSeen ? "검색 도구 서랍이 계속 움직임 ('제품검색' 탭 위치)" : "'제품검색' 탭 못 찾음 (서랍 연 뒤)", "서랍이 다 열려 '제품검색' 탭이 보이게 한 뒤 F2", [50019, 50032])
return
}
drawerJustOpened := true
}
F2Step("제품검색 탭 선택")
if (!drawer.prodTab) {
F2Stop("'제품검색' 탭 못 찾음", "서랍이 다 열려 '제품검색' 탭이 보이게 한 뒤 F2", [50019])
return
}
tabPre := drawerJustOpened ? drawer : FlowScan.ScanSearchToolDrawer(chromeHwnd, "prodTab")
if RecModalBlocks("제품검색 탭 선택")
return
clickTick := A_TickCount
if (tabPre.prodTab && tabPre.prodTab.selected == 1)
Log("F2   '제품검색' 탭이 이미 선택됨 -> 누르지 않고 전환 확인")
else if !SafeClick(tabPre.prodTab ? tabPre.prodTab : drawer.prodTab, 60)
return
if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick, WaitMs(3000))) {
if RecModalBlocks("제품검색 탭 선택")
return
F2Stop("'제품검색' 탭으로 바뀌었는지 확인 안 됨", "'제품검색' 탭을 직접 누른 뒤 F2", [50019, 50004])
return
}
drawer := drawerNow
if (!drawer.searchInput) {
F2Stop("제품검색 'Search' 칸 못 찾음", "'제품검색' 화면이 다 보이게 한 뒤 F2", [50004])
return
}
drawerLeftX := drawer.searchInput.x
treeMinY    := drawer.searchInput.y + 25
F2Step("제품 검색")
if !IsObject(midBefore := ScanTreeBaseline(chromeHwnd, 2, drawerLeftX, treeMinY, true)) {
F2Stop("제품(중) 목록을 읽지 못함 (검색 전)", "잠시 뒤 F2를 다시 눌러 주세요", [50024])
return
}
midBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
if RecModalBlocks("제품 검색")
return
midSigBefore := FlowScan.TreeSignature(midBefore)
midSelCnt := FlowScan.SelectedCount(midBefore)
if !SafeClick(drawer.searchInput, 50)
return
fi := ""
if ((fr := WaitFocus("Search", 50004, &fi)) != 1) {
if (!IsMacroRunning)
return
F2Stop("제품 Search 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") ")", "검색어를 넣기 전에 멈춤 - F2를 다시 눌러 주세요", [50004], true)
return
}
Send("^a{Backspace}")
Sleep(60)
SendText(prodInfo.mid)
Sleep(60)
Send("{Enter}")
Sleep(100)
F2Step("제품(중) 선택")
midStale := (LastProdSearch.term != prodInfo.mid) ? LastProdSearch.sig : ""
midQuick := (LastProdSearch.term == prodInfo.mid && LastProdSearch.sig != "" && LastProdSearch.sig == midSigBefore)
midItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, WaitMs(5000), midSigBefore, prodInfo.mid, midStale, midSelCnt, 0, midQuick)
if RecModalBlocks("제품(중) 선택")
return
if (!midItem) {
midEnd  := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY, 0)
midSame := (FlowScan.lastScanOk && !FlowScan.treeMixed && !FlowScan.treeScrolled && midBeforeOk
&& FlowScan.TreeSignature(midEnd) == midSigBefore)
if (midSame && midEnd.Length >= prodInfo.midIndex)
F2Stop("제품(중) 목록이 검색 전과 같음 (새 결과인지 모름)", (midSelCnt ? "제품(중)·(소)는 직접 골라 주세요" : "제품(중)·(소)를 직접 고른 뒤 F2를 다시 눌러 주세요"), [50024])
else
F2Stop("제품(중) " prodInfo.midIndex "번째 항목 못 찾음" TreeCause(), "제품(중)·(소)를 직접 골라 주세요 (검색어 '" prodInfo.mid "')", [50024])
return
}
LastProdSearch := { term: prodInfo.mid, sig: midItem.listSig }
if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
F2Stop("제품(소) 목록을 읽지 못함 (누르기 전)", "잠시 뒤 F2를 다시 눌러 주세요", [50024])
return
}
subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
if TreeElGone(midItem) {
if !(midItem := TreeRowForClick(chromeHwnd, 2, prodInfo.midIndex, midItem, midItem, drawerLeftX, treeMinY)) {
RecModalBlocks("제품(중) 선택")
return
}
if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
F2Stop("제품(소) 목록을 읽지 못함 (누르기 전)", "잠시 뒤 F2를 다시 눌러 주세요", [50024])
return
}
subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
Log("UIA  제품(중) 행이 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (" subBefore.Length "행 · 선택 " FlowScan.SelectedCount(subBefore) "개)")
}
subPrevSig := FlowScan.TreeSignature(subBefore)
subSelCnt  := FlowScan.SelectedCount(subBefore)
subRowBefore := (subBefore.Length >= Max(1, prodInfo.subIndex)) ? subBefore[Max(1, prodInfo.subIndex)] : 0
if RecModalBlocks("제품(중) 선택")
return
if TreeElGone(subRowBefore) {
if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
F2Stop("제품(소) 목록을 읽지 못함 (누르기 전)", "잠시 뒤 F2를 다시 눌러 주세요", [50024])
return
}
subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
subPrevSig := FlowScan.TreeSignature(subBefore)
subSelCnt  := FlowScan.SelectedCount(subBefore)
subRowBefore := (subBefore.Length >= Max(1, prodInfo.subIndex)) ? subBefore[Max(1, prodInfo.subIndex)] : 0
Log("UIA  제품(소) 행이 제품(중) 누르기 전에 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (" subBefore.Length "행 · 선택 " subSelCnt "개)")
if RecModalBlocks("제품(중) 선택")
return
}
midRedo := false
midSt := ClickTreeItemVerified(chromeHwnd, 2, prodInfo.midIndex, midItem, drawerLeftX, treeMinY, &midRedo)
if (midSt == -3)
return
if (midSt == -4) {
RecModalBlocks("제품(중) 선택")
return
}
if (midSt == 0) {
F2Stop("제품(중)이 골라졌는지 확인 안 됨 (다시 눌러도)", "제품(중)·(소)를 직접 고른 뒤 F2를 다시 눌러 주세요", [50024])
return
}
F2Step("제품(소) 선택")
subSameOk := F2SubSameOk(midBefore, midItem.name, prodInfo.midIndex, prodInfo.mid, midSt, subSelCnt, subBefore.Length, prodInfo.subIndex, subBeforeOk)
subGone := 0
if (subSameOk && midRedo) {
subGone := () => false
Log("UIA  제품(중)을 새 행으로 누르거나 다시 누름 -> 제품(소) 목록 그대로 인정은 한도의 절반 뒤에만")
} else if (subSameOk)
subGone := () => TreeElGone(subRowBefore)
subItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, WaitMs(4000), subPrevSig, "", "", subSelCnt, subGone, F2MidReclick(midBefore, midItem.name, prodInfo.midIndex))
if RecModalBlocks("제품(소) 선택")
return
if (!subItem) {
subEnd := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, 0)
sameAsBefore := (FlowScan.lastScanOk && subPrevSig != "" && FlowScan.TreeSignature(subEnd) == subPrevSig)
if (sameAsBefore && midSt == 1)
F2Stop("제품(소) 목록이 누르기 전과 같음", (subSelCnt ? "제품(소)는 직접 골라 주세요" : "제품(중)·(소)를 직접 고른 뒤 F2를 다시 눌러 주세요"), [50024])
else
F2Stop("제품(소) " prodInfo.subIndex "번째 항목 못 찾음" TreeCause(), "제품(소)를 직접 골라 주세요", [50024])
return
}
subSt := ClickTreeItemVerified(chromeHwnd, 3, prodInfo.subIndex, subItem, drawerLeftX, treeMinY)
if (subSt == -3)
return
if (subSt == -4) {
RecModalBlocks("제품(소) 선택")
return
}
if (subSt == 0) {
F2Stop("제품(소)가 골라졌는지 확인 안 됨 (다시 눌러도)", "제품(소)를 직접 고른 뒤 F2를 다시 눌러 주세요", [50024])
return
}
return { prodInfo: prodInfo, midName: midItem.name, subName: subItem.name, midSt: midSt, subSt: subSt }
}
ProcessStep3_Salesforce(mode := "") {
global CurrentContractNo, CurrentProductGroup, CurrentProductGroups, Step3Context, Step3ClipBak, Step3ClipBakAll
global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
global LastProdSearch, PendingRelease, IsWaitingCall, ProductMap, F2RecMenuPending
multi := (mode == "multi")
keyName := multi ? "Shift+F2" : "F2"
if !CanStartMacro()
return
readOn := StageOn("F2읽기"), productOnly := false
StageEnd(id) {
StageSkip(id, " -> 1부에서 끝 (증상 팝업 없음)")
RestoreStep3Clipboard()
EndMacro("완료(구간 꺼짐)")
Tip("✅ [" keyName "] 완료" (productOnly ? " - 제품군만" : ""), 3000)
}
csmsHwnd := F2CsmsFrontHwnd()
if (multi && !csmsHwnd) {
Log("F2   Shift+F2 - CSMS 화면(탭·창)이 앞이 아님 -> 시작 전 거절")
KeyQueueCancel("Shift+F2 시작 전 거절", false)
KeyQ.dupBlock := false
Tip("⚠️ [Shift+F2] CSMS 계약 목록에서 계약을 누른 뒤 Shift+F2", 3000, , false)
return
}
sfFront := false, resNo := ""
if (!csmsHwnd && !multi) {
sfH := GetTargetChromeHwnd()
sfFront := (sfH && WinActive("A") == sfH)
if (sfFront && CurrentContractNo != "") {
n1 := Trim(StrSplit(CurrentContractNo, " ")[1])
resNo := IsValidContractNo(n1) ? n1 : ""
}
}
Tip("🚀 [" keyName "] 상담 입력 중...", 0)
Sleep(-1)
if (!csmsHwnd) {
chkHwnd := GetTargetChromeHwnd()
recOpen := false
if (chkHwnd) {
k0 := FlowScan.kept, st0 := MacroStartTick
recOpen := FlowScan.ScanRecommendApply(chkHwnd, false).open
if (MacroStartTick == st0)
FlowScan.kept := k0
}
if (recOpen) {
TipBg.run := "", TipBg.runTick := 0
HideTip()
ShowRecommendMenu()
return
}
}
csmsPlan := 0
if (csmsHwnd && readOn) {
csmsPlan := F2CsmsPlan(FlowScan.ScanCsmsContracts(csmsHwnd), multi)
if (csmsPlan.way == "refuse") {
Log("F2   Shift+F2 - " csmsPlan.why " -> 시작 전 거절")
KeyQueueCancel("Shift+F2 시작 전 거절", false)
KeyQ.dupBlock := false
Tip("⚠️ [Shift+F2] CSMS 계약 목록에서 계약을 누른 뒤 Shift+F2", 3000, , false)
return
}
}
if (!sfFront)
StopRecommendWatcher()
if (sfFront && resNo == "" && CurrentProductGroup == "") {
Log("F2   세일즈포스 화면 F2 - 계약번호·제품군 기억 없음 -> 할 일 없음 (시작 전 끝)")
KeyQueueCancel("F2 할 일 없음", false)
KeyQ.dupBlock := false
Tip("ℹ️ [F2] 기억한 계약 없음 - CSMS 계약 목록에서 계약을 누르고 F2", 3000, , false)
return
}
if (ProductMap.Count == 0) {
Log("F2   제품매핑 0개 -> 시작 전 거절")
Tip("⚠️ [" keyName "] 제품매핑이 비어 있음 - 물결(~) [F9] 설정 창에서 넣어 주세요", 4000, , false)
return
}
Tip("🚀 [" keyName "] 상담 입력 중...", 0)
PopupManager.Close()
if (Step3Context.HasOwnProp("chromeHwnd"))
RestoreStep3Clipboard()
Step3Context := {}
BeginMacro(multi ? "F2 상담입력 1부 (Shift+F2)" : "F2 상담입력 1부")
IsObject(csmsPlan) && FlowScan.KeptToRun("ScanCsmsContracts", "CSMS계약")
F2RecMenuPending := false
F2Step("계약번호·제품군 읽기")
try {
clipRead := false
if (sfFront)
clipRead := true, Step3ClipBak := "", Step3ClipBakAll := ""
else {
try {
Step3ClipBak := A_Clipboard
Step3ClipBakAll := (Step3ClipBak == "" || DllCall("IsClipboardFormatAvailable", "UInt", 15)) ? ClipboardAll() : ""
clipRead := true
}
}
if (!clipRead) {
Step3ClipBak := "", Step3ClipBakAll := ""
F2Stop("작업 전 클립보드를 읽지 못함", "잠시 뒤 F2를 다시 눌러 주세요")
return
}
ReleaseModifiers(50)
extractedNo := "", extractedProduct := "", needConfirm := false, sourceLabel := "", productOnly := false
noRx := "(?<!\d)(\d{8})(?!\d)"
viaScreen := false, cellProd := ""
if (sfFront || !readOn) {
if (sfFront)
productOnly := (resNo == "")
if (!readOn)
StageSkip("F2읽기", " (구독여부·계약번호·제품 검색도)")
} else if (IsObject(csmsPlan) && csmsPlan.way != "copy") {
cp := csmsPlan
viaScreen := true
if (cp.way == "stop") {
F2Stop(cp.why, cp.todo)
return
}
if (cp.way == "prodOnly") {
productOnly := true, cellProd := cp.prod
Log("F2   " cp.src " -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)")
} else {
extractedNo := cp.no
totTxt := (cp.total >= 0) ? "총 " cp.total "건" : "총 건수 못 읽음"
if (multi)
Log("F2   Shift+F2 계약 목록 화면 읽기 - 하이라이트 열 " cp.col " · 넣을 계약 " cp.n "개"
. (cp.delOut ? " · 해지·만기 " cp.delOut "개 뺌" : "") (cp.delIn ? " · 해지·만기 " cp.delIn "개 포함(하이라이트가 해지·만기)" : "") (cp.badOut ? " · 계약번호 꼴 아님 " cp.badOut "개 뺌" : "")
. " · 보이는 계약 " cp.shown "개 · " totTxt " · 제품군 " cp.prodN "개")
else
Log("F2   CSMS 계약 목록 화면 읽기 - 하이라이트 열 " cp.col " · 보이는 계약 " cp.shown "개 · " totTxt)
if (!multi && cp.delHi)
Log("F2   하이라이트 계약 해지·만기 표시 - 그대로 넣음")
if (cp.hidden)
Log("F2   가려진 계약 있음 (목록 " cp.total "건 중 화면 " cp.shown "건)")
if (multi && cp.n > 1)
Log("F2   Shift+F2 - 구독계약번호 칸에는 첫 번호만 (번호 모두는 이력셋 {계약번호}·물결 메뉴 계약번호)")
if (multi)
Tip("🚀 [Shift+F2] 계약 " cp.n "개 입력 중" (cp.hidden ? " (가려진 계약 있음 - 목록 확인)" : ""), 0)
}
} else {
if IsObject(csmsPlan)
Log("F2   " csmsPlan.src " -> 복사로")
v := CopySelection(0.4)
if (v != "" && RegExMatch(v, noRx, &mCell) && IsValidContractNo(mCell[1]))
extractedNo := mCell[1]
cellProd := Trim(v, " `t`r`n")
if (extractedNo == "" && cellProd != "" && !RegExMatch(cellProd, "[\r\n]") && !F2ProductUnmapped(cellProd))
productOnly := true
}
if (sfFront || !readOn) {
} else if (productOnly) {
CurrentContractNo := "", CurrentProductGroup := cellProd, CurrentProductGroups := ""
if (!viaScreen)
Log("F2   선택 셀이 제품군 -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)")
Tip("🚀 [F2] 계약번호 없이 제품군만 넣는 중", 0)
} else if (viaScreen) {
if ProductCellLooksWrong(cp.prod) {
F2Stop("제품군 칸에 숫자·날짜가 있음", "CSMS 계약 목록의 제품군 칸을 확인한 뒤 " keyName)
return
}
CurrentContractNo := cp.no, CurrentProductGroup := cp.prod, CurrentProductGroups := cp.prods
} else if (extractedNo != "") {
newProduct := (extractedNo == CurrentContractNo) ? CurrentProductGroup : ""
PendingRelease := () => SendEvent("{Right up}")
SendEvent("{Right down}")
Sleep(40)
SendEvent("{Right up}")
PendingRelease := ""
Sleep(40)
p := "", copyN := 0
CellCopied() {
copyN += 1
p := CopySelection((copyN == 1) ? 0.4 : 1.0)
if (p != "" && p != v)
return true
if (copyN == 1)
Log("F2   제품군 셀 " ((p == "") ? "복사 응답 없음/빈 값" : "이동 미반영") " -> 다시 복사")
return false
}
WaitUntil(CellCopied, 1500, 120, 3)
if (p != "" && p != v)
newProduct := Trim(p, " `t`r`n")
if (newProduct == "") {
if GetKeyState("ScrollLock", "T")
Log("F2   Scroll Lock이 켜져 있음 - 오른쪽 셀로 이동하지 않았을 수 있음")
F2Stop("제품군 칸을 읽지 못함 (" ((p == v) ? "칸이 옮겨지지 않음" : "빈 값이거나 복사가 안 됨") ")", "제품군 칸 값을 확인한 뒤 계약번호 칸을 고르고 F2")
return
}
if (p != "" && p != v) {
if ProductCellLooksWrong(newProduct) {
F2Stop("제품군 칸에 숫자·날짜가 있음", "계약번호 칸을 골랐는지 확인한 뒤 F2")
return
}
}
CurrentContractNo := extractedNo, CurrentProductGroup := newProduct, CurrentProductGroups := ""
} else {
labeledBothRx := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{8})\s*/\s*([^\r\n/]+)"
labeledRx     := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{8})(?!\d)"
if (Step3ClipBak != "") {
if (RegExMatch(Step3ClipBak, labeledBothRx, &mBoth) && IsValidContractNo(mBoth[1])) {
extractedNo := mBoth[1], extractedProduct := Trim(mBoth[2], " `t`r`n")
} else if (RegExMatch(Step3ClipBak, labeledRx, &mClip) && IsValidContractNo(mClip[1])) {
extractedNo := mClip[1]
} else if (StrLen(Step3ClipBak) <= 40 && RegExMatch(Step3ClipBak, noRx, &mClip) && IsValidContractNo(mClip[1])) {
extractedNo := mClip[1]
}
if (extractedNo != "")
sourceLabel := "클립보드"
}
if (extractedNo == "") {
F2Stop("계약번호를 찾지 못함 (칸·클립보드)", "CSMS 계약 목록에서 계약을 누른 뒤 F2")
return
}
sameNo := (extractedNo == CurrentContractNo)
if (extractedProduct == "" && !(sameNo && CurrentProductGroup != "")) {
F2Stop("제품군 못 읽음 (" (sameNo ? "같은 계약번호 - 기억한 제품군 없음" : "클립보드에 계약번호만") ")", "CSMS 계약 목록에서 계약을 누른 뒤 F2")
return
}
if (sameNo) {
if (extractedProduct != "" && CurrentProductGroup == "")
CurrentProductGroup := extractedProduct, CurrentProductGroups := ""
} else
needConfirm := true
}
if (needConfirm) {
msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
. "계약번호 : " extractedNo
. "`n제품군   : " extractedProduct
. (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
KeyQueueCancel("계약번호 확인창")
IsConfirming := true
answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")
IsConfirming := false
if (answer != "OK") {
RestoreStep3Clipboard()
EndMacro("중단 - 계약번호 확인창에서 취소")
Tip("❌ [F2] 취소", 1500)
return
}
CurrentContractNo   := extractedNo
CurrentProductGroup := extractedProduct
CurrentProductGroups := ""
}
SaveSessionState()
UpdateHud()
if (StageOn("F2제품") && !(sfFront && CurrentProductGroup == "") && F2ProductUnmapped(CurrentProductGroup)) {
F2Stop("제품매핑에 없는 제품군", "물결 [F9] 설정 → 제품매핑에 넣고 저장한 뒤 F2")
return
}
F2Step("상담 창 열기")
chromeHwnd := GetTargetChromeHwnd()
if !ActivateWin(chromeHwnd) {
f := chromeHwnd ? 0 : WinRoleFail("main")
if (f)
F2Stop(f.reason, f.todo)
else
F2Stop("상담 창을 앞으로 가져오지 못함", "Alt+Q로 상담 창을 등록한 뒤 F2")
return
}
Sleep(50)
tabTitle0 := ""
try tabTitle0 := WinGetTitle("ahk_id " chromeHwnd)
Send("^1")
WaitUntil(() => WinTitleChanged(chromeHwnd, tabTitle0), 60, 10, 1)
rect := GetWinRect(chromeHwnd)
F2Step("상담 화면 확인")
sfY1 := WebTopY(chromeHwnd, rect) + 61
sfY2 := rect[4]
entry := 0, pencilScrolls := 0
PencilMatch(ct, name, rc) => (ct == 50000 && name == "구독여부 편집") ? 1 : (ct == 50004 && name == "구독계약번호" && rc.w > 50) ? 2 : 0
PencilScan() {
entry := FlowScan.ScanF2Entry(chromeHwnd, sfY1, sfY2)
if (!entry.pencil && entry.pencilHidden && pencilScrolls < 2 && IsMacroRunning) {
pencilScrolls += 1
if (entry.HasOwnProp("pencilBelow") && entry.pencilBelow) {
sErr := ""
UIAHelper.ScrollIntoView(entry.pencilBelow, &sErr)
Log("F2   구독여부 편집 단추가 창 아래 밖 -> " (sErr == "" ? "보이도록 스크롤 요청" : sErr))
} else {
scrollHow := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50004), PencilMatch, entry.sc)
Log("F2   구독여부 편집 단추가 기준 범위 밖(스크롤됨) -> " (scrollHow != "" ? "스크롤 영역 " scrollHow : "움직일 스크롤 영역 없음"))
}
}
return entry.pencil
}
uiaPencil := WaitUntil(PencilScan, WaitMs(3000), 100)
if (!uiaPencil) {
pt := ""
try pt := WinGetTitle("ahk_id " chromeHwnd)
if InStr(pt, "CSMS") {
Log("F2   ^1 뒤에도 상담 창 제목에 CSMS - 세일즈포스 탭이 이 창에 없을 수 있음 (할 일: Alt+Q로 다시 등록)")
F2Stop("'구독여부 편집' 단추 못 찾음", "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록해 주세요", [50000, 50004])
} else
F2Stop("'구독여부 편집' 단추 못 찾음", "1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2", [50000, 50004])
return
}
drawer := entry.drawer
F2Step(sfFront ? "안 된 단계 읽기" : "상담 화면 읽기")
planNo := sfFront ? resNo : (productOnly || CurrentContractNo == "") ? "" : Trim(StrSplit(CurrentContractNo, " ")[1])
resumeRs := FlowScan.ScanF2Resume(chromeHwnd, sfY1, rect[4])
resumeOn := { y: StageOn("F2구독여부"), num: StageOn("F2계약번호"), prod: StageOn("F2제품"), symp: StageOn("F2증상") }
resume := F2ResumePlan(resumeRs, planNo, CurrentProductGroup, resumeOn, !sfFront)
sympSel := 0, drawerWord := "", prodInfo := 0
prodFirst := (resume.way == "go" && !resume.doProd && resume.doSymp && !resume.sympFirst)
if (prodFirst || (sfFront && resume.way == "go" && resume.doProd && resume.editing && resume.prodMemo)) {
if (drawer.isSearchOpen) {
prodInfo := GetProductInfo(CurrentProductGroup)
sympSel := F2ResumeDrawerRead(chromeHwnd, prodInfo)
drawerWord := sympSel ? " · 서랍 고른 그대로" : " · 서랍 고른 것 다름"
} else
drawerWord := " · 서랍 닫힘"
if (prodFirst && !sympSel)
resume.doProd := true, prodFirst := false
}
startWord := (resume.way == "stop") ? "멈춤" : (resume.way == "none") ? "할 일 없음"
: resume.doY ? "구독여부부터" : resume.doNo ? "계약번호부터" : resume.sympFirst ? "증상 팝업 먼저" : sympSel ? "증상 팝업부터" : resume.doProd ? "제품 검색부터" : "할 일 없음"
Log((sfFront ? "F2   세일즈포스 화면 F2 - 안 된 곳부터 (" : "F2   상담 화면 - 된 것 건너뜀 (") resume.desc drawerWord " -> " startWord ")")
if (resume.way == "stop") {
F2Stop(resume.why, resume.todo, [50007, 50004])
return
}
F2ResumeEnd(input := false, opened := false) {
RestoreStep3Clipboard()
if (input && resume.saved == 1)
e := ["제품 저장 끝 - 구독여부·계약번호만 넣음 (할 일: 상담 화면 [저장]은 직접)", "완료(상담 화면 [저장]은 직접)", "✅ [" keyName "] 완료 - 상담 화면 [저장]은 직접", 4000]
else if !StageOn("F2제품") {
StageEnd("F2제품")
return
} else if (input)
e := ["제품 할 일 없음 - 구독여부·계약번호까지 하고 끝 (할 일: 상담 화면 [저장]은 직접)", "완료(구독여부·계약번호까지)", "✅ [" keyName "] 완료 - 구독여부·계약번호까지 · [저장]은 직접", 4000]
else if (opened)
e := ["넣은 것 없음 - 편집 칸만 열림 (할 일: 편집 칸 취소는 직접)", "완료(할 일 없음 - 편집 칸 열림)", "ℹ️ [" keyName "] 할 일 없음 - 고치는 칸 취소는 직접 해 주세요", 4000]
else if (resume.editing)
e := ["할 일 없음 - 편집 칸이 열려 있음 (할 일: 상담 화면 [저장]·취소는 직접)", "완료(할 일 없음 - 편집 칸 열림)", "ℹ️ [" keyName "] 할 일 없음 - [저장]·취소는 직접 해 주세요", 4000]
else
e := ["할 일 없음 -> 끝", "완료(할 일 없음)", "ℹ️ [" keyName "] 할 일 없음", 3000]
Log("F2   " e[1])
EndMacro(e[2])
Tip(e[3], e[4])
}
if (resume.way == "none") {
F2ResumeEnd()
return
}
if (sfFront)
StopRecommendWatcher()
if (StageOn("F2제품") && (resume.doProd || resume.doSymp) && !drawer.isSearchOpen && !drawer.utilityBtn) {
drawer := WaitUntil(() => ((d := FlowScan.ScanSearchToolDrawer(chromeHwnd)).isSearchOpen || d.utilityBtn) ? d : 0, WaitMs(2000), 100, 2)
if (!drawer) {
F2Stop("하단 '검색 도구' 단추 못 찾음 (입력 전)", "화면 맨 아래 '검색 도구' 단추가 보이게 한 뒤 F2", [50000])
return
}
}
inputOn := (resume.doY || resume.doNo), numDone := false
doY := resume.doY
pencilClicked := false, noTyped := false
redoNow := false
if (!productOnly && !StageOn("F2구독여부") && readOn)
StageSkip("F2구독여부", " (구독계약번호 입력도)")
if (inputOn) {
F2Step(doY ? "구독여부 'Y' 선택" : "구독계약번호 편집 칸 열기")
inline := { subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }
if RecModalBlocks("연필 누르기")
return
if (!uiaPencil.alreadyEditing) {
if !SafeClick(uiaPencil, 60)
return
pencilClicked := true
}
inlineScrolled := false
InlineMatch(ct, name, rc) => ((ct == 50000 || ct == 50003) && name == "구독여부" && rc.w > 40) ? 1 : (ct == 50004 && name == "구독계약번호") ? 2 : 0
InlineReady() {
inline := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])
if (!(inline.subCombo || inline.contractEdit) && inline.hidden && !inlineScrolled && IsMacroRunning) {
inlineScrolled := true
inlineScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50003, 50004), InlineMatch, inline.sc)
Log("F2   구독여부 편집칸이 범위 밖(편집 모드가 열리며 스크롤됨) -> " (inlineScroll != "" ? "스크롤 영역 " inlineScroll : "움직일 스크롤 영역 없음"))
}
return !doY ? inline.contractEdit : pencilClicked ? inline.subCombo : (inline.subCombo || inline.contractEdit)
}
WaitUntil(InlineReady, WaitMs(3000))
if (!inline.contractEdit && uiaPencil.contractEdit)
inline.contractEdit := uiaPencil.contractEdit
if RecModalBlocks(doY ? "구독여부 'Y' 선택" : "계약번호 입력")
return
if (doY) {
if (!inline.subCombo) {
if (inline.contractEdit)
F2Stop("구독여부 고르는 칸을 못 찾음 (계약번호 칸만 보임)", "고치는 칸이 열려 있음 - 구독여부 'Y'·계약번호를 직접 넣거나 취소해 주세요", [50000, 50003, 50004])
else
F2Stop("구독여부 고치는 칸이 안 열림", "구독여부 칸을 확인한 뒤 F2", [50000, 50003, 50004])
return
}
comboX := inline.subCombo.cx
IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)
yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0
ySeen := false
if (!yOpt) {
if !SafeClick(inline.subCombo, 60)
return
ScanSubYOption() {
s := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true)
if (s.contractEdit)
inline.contractEdit := s.contractEdit
if (s.subCombo)
inline.subCombo := s.subCombo
if !IsSubYOption(s.yOption)
return s.yListOpt ? s.yListOpt : 0
return s.yOption
}
ComboExp() => inline.subCombo ? UIAHelper.GetExpandState(inline.subCombo.ref) : -1
reClicked := false
if !(yFirst := WaitUntil(ScanSubYOption, WaitMs(300), 50, 2, false)) {
expLast := -1, expN := 0
ExpNotFolded() => (expN++, (expLast := ComboExp()) != 0)
WaitUntil(ExpNotFolded, WaitMs(150), 50, 1, false)
if (expLast == 0 && IsMacroRunning) {
if RecModalBlocks("구독여부 'Y' 선택")
return
Log("RETRY 구독여부 콤보 다시 누름 (누른 뒤 " WaitMs(300) "ms 동안 'Y' 안 보임 · 펼침 상태 " WaitMs(150) "ms 동안 0 - " expN "번 읽음)")
if !SafeClick(inline.subCombo, 60)
return
reClicked := true
}
}
if (IsMacroRunning)
yOpt := WaitStableRect(ScanSubYOption, WaitMs(reClicked ? 3000 : 2700), &ySeen, 2, reClicked ? 0 : yFirst)
}
if RecModalBlocks("구독여부 'Y' 선택")
return
if (!yOpt) {
F2Stop(ySeen ? "구독여부 'Y' 항목이 계속 움직임" : "구독여부 'Y' 항목 못 찾음", "구독여부를 직접 'Y'로 고른 뒤 F2", [50007, 50003, 50000])
return
}
if !SafeClick(yOpt, 60)
return
yAfter := 0
WaitUntil(() => ((yAfter := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])).subCombo && yAfter.subCombo.value == "Y"), WaitMs(1000), 100, 2)
if !IsObject(yAfter)
return
if (yAfter.contractEdit)
inline.contractEdit := yAfter.contractEdit
yVal := yAfter.subCombo ? yAfter.subCombo.value : ""
if (yVal != "" && yVal != "Y") {
F2Stop("구독여부가 'Y'로 바뀌지 않음 (값 '" yVal "')", "구독여부를 직접 'Y'로 고른 뒤 F2", [50003, 50000])
return
}
if (yVal == "")
Log("F2   'Y' 반영 확인 못 함 (구독여부 값 못 읽음) -> 진행")
}
numOn := StageOn("F2계약번호")
if (!numOn)
StageSkip("F2계약번호")
else if (!resume.doNo) {
} else {
F2Step("계약번호 입력")
if (!inline.contractEdit) {
F2Stop("구독계약번호 칸 못 찾음", doY ? "'Y'까지 하고 멈춤 - 계약번호는 직접 넣어 주세요" : "계약번호는 직접 넣어 주세요", [50004])
return
}
if RecModalBlocks("계약번호 입력")
return
if !SafeClick(inline.contractEdit, 50)
return
fi := ""
if ((fr := WaitFocus("구독계약번호", 0, &fi)) != 1) {
if (!IsMacroRunning)
return
F2Stop("계약번호 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") ")", "계약번호 넣기 전 멈춤 - 구독계약번호 칸이 보이게 한 뒤 F2", [50004], true)
return
}
typedNo := planNo
sameNow := false
fn0 := "", fv0 := ""
if UIAHelper.GetFocused(&fn0, &fv0, true) {
st0 := F2NoState(RegExReplace(fv0, "\D"), typedNo)
if (sfFront && st0 == "other") {
F2Stop("구독계약번호 칸에 다른 번호 있음", "칸의 번호를 확인해 주세요 - 바꾸려면 직접", [50004], true)
return
}
sameNow := (st0 == "same")
if (!sfFront && !resume.redo && st0 == "other") {
redoNow := true
Log("F2   구독계약번호 칸에 다른 번호 - 덮어씀 (제품·증상 다시)")
}
}
if (sameNow) {
Log("F2   구독계약번호 칸에 이미 같은 번호 -> 넣지 않음")
numDone := true
} else {
Send("^a")
Sleep(80)
SendText(typedNo)
focName := "", focVal := ""
if !WaitUntil(() => (UIAHelper.GetFocused(&focName, &focVal, true) && focName == "구독계약번호" && RegExReplace(focVal, "\D") == typedNo), WaitMs(1000), 50, 2) {
F2Stop("계약번호 입력 확인 안 됨 (칸 값이 계약번호와 다름·못 읽음)", "구독계약번호 칸 값을 확인해 주세요", [50004], true)
return
}
numDone := true, noTyped := true
}
}
}
if (redoNow)
resume := F2ResumePlan(resumeRs, planNo, CurrentProductGroup, resumeOn, true, "other"), sympSel := 0
if (!resume.doProd && !resume.doSymp) {
F2ResumeEnd(doY || noTyped, pencilClicked)
return
}
if !StageOn("F2제품") {
StageEnd("F2제품")
return
}
if (resume.sympFirst) {
Log("F2   제품·증상 저장 끝 -> 증상 팝업 먼저")
prodInfo := GetProductInfo(CurrentProductGroup)
GoSymptom("", "", 1, 1, { val: resume.sympVal, recSave: (doY || noTyped || pencilClicked || resume.editing) })
return
}
if (sympSel) {
GoSymptom(sympSel.midName, sympSel.subName, 1, 1)
return
}
if !IsObject(pr := F2ProductStage(chromeHwnd, drawer, numDone, GetProductInfo(CurrentProductGroup)))
return
prodInfo := pr.prodInfo
GoSymptom(pr.midName, pr.subName, pr.midSt, pr.subSt)
GoSymptom(midName, subName, mSt, sSt, first := 0) {
global Step3Context
if !StageOn("F2증상") {
StageEnd("F2증상")
return
}
F2Step("증상 선택 (팝업)")
Step3Context := {
chromeHwnd: chromeHwnd,
prodInfo:   prodInfo,
midName:    midName,
subName:    subName,
midSt:      mSt,
subSt:      sSt,
productOnly: productOnly
}
if IsObject(first)
Step3Context.sympFirst := true, Step3Context.sympVal := first.val, Step3Context.recSave := first.recSave
Tip("ℹ️ [" keyName "] 증상을 골라 주세요" (productOnly ? " (제품군만)" : ""), 2000)
ShowSymptomMenu()
}
}
finally {
if PopupManager.IsActive("symptom") {
EndMacro("완료(증상 선택 팝업으로)")
} else {
if (IsMacroRunning)
F2Stop("안내 없이 끝남")
RestoreStep3Clipboard()
Step3Context := {}
IsConfirming := false
}
F2AfterRun()
}
}
ProcessStep3_Part2_Symptom(symptomInfo, num := 0) {
global Step3Context, CurrentContractNo, IsMacroRunning, AiClickTick
global AiClickContract, RecShownTick, BgStopNote, F2RecMenuPending
if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
Tip("⚠️ [F2] 시간이 지나 처음부터 - F2를 다시 눌러 주세요", 2000, , false)
return
}
BeginMacro("F2 상담입력 2부", true)
F2RecMenuPending := false
Tip("🚀 [F2] 증상 입력 중...", 0)
chromeHwnd := Step3Context.chromeHwnd
prodInfo   := Step3Context.prodInfo
noContract := Step3Context.HasOwnProp("productOnly") && Step3Context.productOnly
finished   := false
doneResult := "완료"
aiResumed  := false
aiSkipped  := false
aiOff      := !StageOn("F2AI")
noWatch    := aiOff
sympFirst  := Step3Context.HasOwnProp("sympFirst") && Step3Context.sympFirst
aiOnly     := sympFirst && F2SympSame(Step3Context.HasOwnProp("sympVal") ? Step3Context.sympVal : "", symptomInfo.keyword)
recSave    := aiOnly && Step3Context.HasOwnProp("recSave") && Step3Context.recSave
if (sympFirst)
Log("F2   고른 증상(" num "번)이 저장된 증상과 " (aiOnly ? "같음 -> AI 추천만" : "다름 -> 제품·증상 다시"))
DoneTip() {
s := (aiOnly ? " · 같은 증상 그대로" : "") (noContract ? " · 제품군만" : "") (aiSkipped ? " · AI 추천은 직접" : "") (recSave ? " · 상담 화면 [저장]은 직접" : "")
Tip((aiSkipped ? "⚠️" : "✅") " [F2] 완료" ((s != "") ? " - " SubStr(s, 4) : ""), 3000)
}
F2Step("크롬 창 다시 열기")
if !ActivateWin(chromeHwnd) {
F2Stop("상담 창을 다시 앞으로 가져오지 못함")
return
}
try {
rect := GetWinRect(chromeHwnd)
wr := (rect[3] - rect[1]) / ScreenRef.WinW
webY := WebTopY(chromeHwnd, rect)
webX0 := WebLeftX(chromeHwnd, rect) - 8
aiRgn := { x1: webX0 + Min(340, Round(340 * wr)), x2: webX0 + Max(960, Round(960 * wr))
, y1: webY + 61, y2: webY + 481 }
if (sympFirst && !aiOnly) {
drawerP := WaitUntil(() => ((d := FlowScan.ScanSearchToolDrawer(chromeHwnd)).isSearchOpen || d.utilityBtn) ? d : 0, WaitMs(2000), 100, 2)
if (!IsMacroRunning)
return
if !IsObject(pr := F2ProductStage(chromeHwnd, IsObject(drawerP) ? drawerP : { isSearchOpen: false, utilityBtn: 0 }, false, prodInfo))
return
if (pr.midSt != 1 || pr.subSt != 1) {
F2Stop("제품 선택 확인 못 함 (증상 바꾸는 중) - [저장] 전 멈춤", "제품(중)·(소)를 확인한 뒤 증상·[저장]은 직접 해 주세요", [50024])
return
}
}
F2Step("검색 도구 확인")
drawerNow := 0
WaitUntil(() => ((drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab", aiRgn)).isSearchOpen || drawerNow.utilityBtn), WaitMs(2000), 100, 2)
if !IsObject(drawerNow)
return
if RecModalBlocks("AI 추천 누르기")
return
aiResumed := !aiOff && AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick)
noWatch := (aiOff || aiResumed)
AiMatch(ct, name, rc) => (ct == 50000 && InStr(name, "AI 추천") && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) ? 1 : 0
if (!aiOff && !aiResumed && !drawerNow.aiBtn && drawerNow.aiOutside && IsMacroRunning) {
aiScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000), AiMatch, drawerNow.sc)
Log("F2   AI 추천 단추가 영역 밖 -> " (aiScroll != "" ? "스크롤 영역 " aiScroll : "움직일 스크롤 영역 없음"))
if (aiScroll != "") {
WaitUntil(() => (drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab", aiRgn)).aiBtn, WaitMs(1000), 50, 2)
if RecModalBlocks("AI 추천 누르기")
return
}
}
if (aiOff) {
StageSkip("F2AI", " (추천 창 기다리기도)")
} else if (aiResumed) {
Log("F2   2부: 같은 계약 추천 창이 이미 떴음 -> AI 추천 생략")
F2Step("AI 추천 생략 (같은 계약)")
} else if (drawerNow.aiBtn) {
F2Step("AI 추천")
if !SafeClick(drawerNow.aiBtn, 120)
return
AiClickTick := A_TickCount
AiClickContract := CurrentContractNo
drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab")
} else {
aiSkipped := true
Log("F2   AI 추천 단추 못 찾음 -> 건너뜀 (영역 밖 같은 이름 단추 " drawerNow.aiOutside "개)")
}
if (aiOnly) {
Log("F2   AI 추천만 하고 끝 (서랍·증상·[저장] 안 함" (recSave ? " · 할 일: 상담 화면 [저장]은 직접)" : ")"))
DoneTip()
if (!noWatch)
StartRecommendWatcher()
if (recSave)
doneResult := "완료(AI 추천만 - 상담 화면 [저장]은 직접)"
finished := true
return
}
F2Step("검색 도구 열기")
if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
if RecModalBlocks("검색 도구 열기")
return
if !SafeClick(drawerNow.utilityBtn, 60)
return
tabSeen := false
if (!WaitStableRect(() => (drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab")).sympTab, WaitMs(3000), &tabSeen) && tabSeen) {
F2Stop("검색 도구 서랍이 계속 움직임 ('증상검색' 탭 위치)", "", [50019, 50032])
return
}
}
if (!drawerNow.sympTab) {
F2Stop("검색 도구 서랍('증상검색' 탭) 못 찾음", "", [50000, 50019])
return
}
F2Step("증상검색 탭 선택")
tabPre := drawerNow
if RecModalBlocks("증상검색 탭 선택")
return
clickTick := A_TickCount
if (tabPre.sympTab && tabPre.sympTab.selected == 1)
Log("F2   '증상검색' 탭이 이미 선택됨 -> 누르지 않고 전환 확인")
else if !SafeClick(tabPre.sympTab ? tabPre.sympTab : drawerNow.sympTab, 60)
return
if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick, WaitMs(3000))) {
if RecModalBlocks("증상검색 탭 선택")
return
F2Stop("'증상검색' 탭으로 바뀌었는지 확인 안 됨", "", [50019, 50004])
return
}
drawerNow := drawerTab
if (!drawerNow.searchInput) {
F2Stop("증상검색 'Search' 칸 못 찾음", "", [50004])
return
}
drawerLeftX := drawerNow.searchInput.x
treeMinY    := drawerNow.searchInput.y + 25
F2Step("증상 검색")
if !IsObject(sympBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY)) {
F2Stop("증상 목록을 읽지 못함 (검색 전)", "", [50024])
return
}
if RecModalBlocks("증상 검색")
return
sympPrevSig := FlowScan.TreeSignature(sympBefore)
if !SafeClick(drawerNow.searchInput, 50)
return
fi := ""
if ((fr := WaitFocus("Search", 50004, &fi)) != 1) {
if (!IsMacroRunning)
return
if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1) {
FlowScan.MarkRecModal()
RecModalBlocks("증상 검색")
return
}
F2Stop("증상 Search 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") ")", "", [50004], true)
return
}
Send("^a{Backspace}")
Sleep(60)
SendText(symptomInfo.keyword)
Sleep(60)
Send("{Enter}")
Sleep(100)
F2Step("증상 선택")
sympItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, WaitMs(5000), sympPrevSig, symptomInfo.keyword)
if RecModalBlocks("증상 선택")
return
if (!sympItem) {
F2Stop("증상 목록 1번째 항목 못 찾음" TreeCause(), "증상 고르기와 [저장]은 직접 해 주세요 (검색어 '" symptomInfo.keyword "')", [50024])
return
}
sympSt := ClickTreeItemVerified(chromeHwnd, 3, 1, sympItem, drawerLeftX, treeMinY)
if (sympSt == -3)
return
if (sympSt == -4) {
RecModalBlocks("증상 선택")
return
}
if ((why := F2SympStopWhy(sympSt)) != "") {
F2Stop(why " - [저장] 전 멈춤", "증상을 확인한 뒤 [저장]은 직접 해 주세요", [50024])
if (!noWatch)
StartRecommendWatcher()
return
}
if !StageOn("F2저장") {
StageSkip("F2저장", " (검색 도구 접기도)")
DoneTip()
if (!noWatch)
StartRecommendWatcher()
finished := true
return
}
F2Step("저장 클릭")
if (!drawerNow.saveBtn) {
sn := drawerNow.HasOwnProp("saveN") ? drawerNow.saveN : -2
F2Stop("[저장] 단추 못 찾음" ((sn == 0) ? " (서랍 안 0개)" : (sn >= 2) ? " (서랍 안 2개 이상)" : (sn == -1) ? " (서랍 창 못 찾음)" : "")
. " - 저장 안 함", "증상은 골랐음 - [저장]은 직접 눌러 주세요", [50000])
if (!noWatch)
StartRecommendWatcher()
return
}
pre := F2PreSaveCheck(FlowScan.ScanF2Resume(chromeHwnd, webY + 61, rect[4], false))
if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1)
FlowScan.MarkRecModal()
if RecModalBlocks("[저장] 누르기")
return
BgStopNote := "서랍 [저장]이 눌렸는지(서랍 검색 목록이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. 눌렸으면 다시 저장하지 마세요."
if !SafeClick(drawerNow.saveBtn, 80)
return
saveTick := A_TickCount
BgStopNote := "서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요."
F2Step("저장 확인")
clearedN := 0, rowsDone := false, rowN := 0, rowMs := 0
SaveCleared() {
rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, 0)
clearedN := F2ListCleared(rows) ? clearedN + 1 : 0
if (clearedN >= 2)
return true
if (clearedN == 0 && pre.memo) {
t0 := A_TickCount
rs := FlowScan.ScanF2Resume(chromeHwnd, webY + 61, rect[4], false, false)
rowN++, rowMs += A_TickCount - t0
if F2SaveRowsDone(true, rs)
return (rowsDone := true)
}
return false
}
saveOk := WaitUntil(SaveCleared, WaitMs(2000), 100, 2)
if (!saveOk && clearedN == 1 && IsMacroRunning)
saveOk := SaveCleared()
if (!IsMacroRunning)
return
rowTxt := rowN ? " · 칸 읽기 " rowN "번 " rowMs "ms" : ""
if (saveOk && rowsDone)
Log("F2   [저장] 뒤 상담 화면 칸 저장 확인 (안내 글 없어짐 - " (A_TickCount - saveTick) "ms" rowTxt ")")
else if (saveOk)
Log("F2   [저장] 뒤 서랍 목록 비워짐 확인 (" (A_TickCount - saveTick) "ms" rowTxt ")")
else if (rowN)
Log("F2   [저장] 뒤 칸 읽기 " rowN "번 " rowMs "ms (저장 확인 못 함)")
modalUp := (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1)
if (!saveOk) {
BgStopNote := "서랍 [저장]은 눌렀지만 저장 반영은 확인하지 못했습니다. 다시 저장하기 전에 화면을 확인하세요."
if (modalUp)
F2RecMenuPending := true
F2Stop("[저장] 뒤 저장 반영 확인 안 됨 (증상 목록이 " WaitMs(2000) "ms 안에 안 비워짐" (modalUp ? ", 추천 창 떠 있음" : "") ")", "저장됐는지 화면을 확인해 주세요 (안 됐으면 [저장]을 직접 - 서랍은 그대로)", [50024, 50000])
if (!modalUp && !noWatch)
StartRecommendWatcher()
return
}
F2Step("검색 도구 접기")
if (modalUp) {
F2RecMenuPending := true
Log("F2   저장 확인 뒤 추천 창이 이미 떠 있어 서랍 접기 생략")
} else if !StageOn("F2접기") {
StageSkip("F2접기")
} else if (drawerNow.utilityBtn) {
if (SafeClick(drawerNow.utilityBtn, 60)
&& !WaitUntil(() => !FlowScan.ScanSearchToolDrawer(chromeHwnd).isSearchOpen, WaitMs(1500), 100, 2) && IsMacroRunning)
Log("F2   서랍 접기 눌렀지만 접힘 확인 안 됨")
} else {
Log("F2   '검색 도구' 단추를 찾지 못해 서랍을 그대로 둠")
}
if (!IsMacroRunning)
return
DoneTip()
if (!noWatch && !modalUp)
StartRecommendWatcher()
AiClickContract := ""
finished := true
}
finally {
if (IsMacroRunning) {
if (finished)
EndMacro(doneResult)
else
F2Stop("안내 없이 끝남")
}
RestoreStep3Clipboard()
Step3Context := {}
F2AfterRun()
}
}
StartRecommendWatcher() {
global RecommendWatchStartTick, RecommendWatchActive, RecommendWatchMaxMs, RecommendWaitSec
RecommendWatchMaxMs     := RecommendWaitSec * 1000
RecommendWatchStartTick := A_TickCount
RecommendWatchActive    := true
SetTimer(WatchRecommendModal, 500)
}
StopRecommendWatcher() {
global RecommendWatchActive
RecommendWatchActive := false
SetTimer(WatchRecommendModal, 0)
}
WatchRecommendModal() {
global IsMacroRunning, RecommendWatchStartTick, RecommendWatchActive, RecommendWatchMaxMs
if (!RecommendWatchActive) {
SetTimer(WatchRecommendModal, 0)
return
}
if ((A_TickCount - RecommendWatchStartTick) > RecommendWatchMaxMs) {
StopRecommendWatcher()
Log("F2   상담 결과 추천 창이 " (RecommendWatchMaxMs // 1000) "초 동안 안 뜸 -> 기다리기 끝 (안내 없음)")
return
}
if (IsMacroRunning || PopupManager.IsOpen || A_IsSuspended)
return
chromeHwnd := GetTargetChromeHwnd()
if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
return
st0 := RecommendWatchStartTick
k0 := FlowScan.kept, mt0 := MacroStartTick
recOpen := FlowScan.ScanRecommendApply(chromeHwnd, false).open
if (MacroStartTick == mt0)
FlowScan.kept := k0
if (recOpen) {
if (!RecommendWatchActive || IsMacroRunning || PopupManager.IsOpen || A_IsSuspended || RecommendWatchStartTick != st0)
return
StopRecommendWatcher()
ShowRecommendMenu()
}
}
ShowRecommendMenu() {
global TargetChromeHwnd, RecShownTick
StopRecommendWatcher()
if PopupManager.IsActive("recommend")
return
RecShownTick := A_TickCount
chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("A")
width := 380
posOpt := "Center"
if (chromeHwnd && WinExist("ahk_id " chromeHwnd)) {
rect := GetWinRect(chromeHwnd)
wX := (rect[1] >= -10 && rect[1] < 0) ? 0 : rect[1]
wY := (rect[2] >= -10 && rect[2] < 0) ? 0 : rect[2]
winW := rect[3] - rect[1]
posOpt := "x" (wX + (winW - width) // 2) " y" (wY + 45)
}
PopupManager.Show({
id: "recommend",
title: "상담 결과 추천",
header: "=== 📋 상담 결과 추천 선택 ===",
width: width,
posOpt: posOpt,
footer: "[F1 ~ F4] 선택   |   [Esc] 취소",
onCancel: (*) => Tip("❌ [추천] 취소", 1000),
rows: [
{ key: "F1", text: "[F1]  1번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(1) },
{ key: "F2", text: "[F2]  2번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(2) },
{ key: "F3", text: "[F3]  3번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(3) },
{ key: "F4", text: "[F4]  추천 안 고름 (무상 ➔ 처리내용으로)", fontOpt: "s10 bold", color: "FFD54F", stepY: 32, action: (*) => ProcessRecommendSelect(4) },
{ text: KeyText("고르면: 유형 체크 ➔ 무상 ➔ 처리내용 칸 ➔ 이력셋(F4) 창"), fontOpt: "s9 norm", color: "81C784", align: "Center", stepY: 22 }
]
})
}
RecDialogGone(hwnd, &why := "") {
why := ""
mm := 0, t := ""
try mm := WinGetMinMax("ahk_id " hwnd)
try t := WinGetTitle("ahk_id " hwnd)
why := (mm == -1) ? "최소화" : InStr(t, "CSMS") ? "창 제목: CSMS 있음" : !(InStr(t, "Salesforce") || InStr(t, "콜센터")) ? "창 제목: Salesforce·콜센터 낱말 없음" : ""
if (why != "")
return -1
a := FlowScan.ScanRecommendApply(hwnd, false)
if (!a.ok)
why := "화면 읽기 실패"
return !a.ok ? -1 : a.open ? 0 : 1
}
ProcessRecommendSelect(choice) {
global IsMacroRunning
PopupManager.Close()
if !CanStartMacro()
return
chromeHwnd := GetTargetChromeHwnd()
if (!chromeHwnd) {
Tip("⚠️ [추천] 상담 창이 등록 안 됨 - Alt+Q로 등록해 주세요", 2000, , false)
return
}
BeginMacro("상담결과 추천 선택")
freeMissing := false, ok := false
try {
F2Step("추천 창 확인")
mm := 0, why := ""
try mm := WinGetMinMax("ahk_id " chromeHwnd)
g := RecDialogGone(chromeHwnd, &why)
if (g == 1) {
RecNoDialogEnd(choice)
return
}
if (g == -1 && mm != -1)
Log("REC  추천 창 없음 판정 못 함 (" why ")")
F2Step("세일즈포스 창 열기")
if !ActivateWin(chromeHwnd, 2) {
RecStop("세일즈포스 창을 앞으로 가져오지 못함")
return
}
if (mm == -1) {
F2Step("추천 창 확인")
g := RecDialogGone(chromeHwnd, &why)
if (g == 1) {
RecNoDialogEnd(choice)
return
}
if (g == -1)
Log("REC  추천 창 없음 판정 못 함 (" why ")")
}
F2Step("추천 창 읽기")
need := (choice >= 1 && choice <= 3) ? choice : 0
modal := 0
Ready() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.rowCells.Length >= need)
WaitUntil(Ready, WaitMs(2000), 100, 2)
if (!IsObject(modal) || !modal.bodyEdit) {
RecStop("추천 창 '처리내용' 칸 못 찾음", "", [50004, 50026])
return
}
if (need) {
F2Step("추천 " need "번 유형 체크")
row := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
if (!row || row.off) {
RecStop("추천 " need "번 줄을 못 찾음 (읽은 줄 " modal.rowCells.Length "개)", "추천 창에서 유형을 직접 고른 뒤 무상·처리내용을 넣고, 이력셋은 F4로", [50029])
return
}
rowBefore := -1, checkedN := 0
for i, rc in modal.rowCells {
cs := UIAHelper.InnerCheckState(rc)
if (i == need)
rowBefore := cs
if (cs == 1)
checkedN += 1
}
if (checkedN > 0)
Log("REC  유형이 이미 체크돼 있음(" ((rowBefore == 1) ? need "번" : "다른 행") ") -> 유형 체크 건너뜀 (손으로 고른 것으로 봄)")
}
if (need && checkedN == 0) {
Tip("🚀 [추천] 입력 중...", 0)
if !SafeClick(row, 60)
return
if !WaitUntil(() => (modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit, WaitMs(2000), 50, 1) {
RecStop("유형 체크 뒤 추천 창을 다시 못 찾음", "무상·처리내용은 직접 넣고, 이력셋은 F4로", [50004])
return
}
RowCheckNow() {
r2 := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
return r2 ? UIAHelper.InnerCheckState(r2) : -1
}
rowAfter := RowCheckNow()
if (rowAfter == 0)
WaitUntil(() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && (rowAfter := RowCheckNow()) != 0), WaitMs(1000), 100, 2)
if (rowAfter == 0) {
RecStop("추천 " need "번 유형 체크 " (rowBefore == 1 ? "풀림" : "안 됨"), "추천 창에서 유형 체크를 확인한 뒤 무상·처리내용을 넣고, 이력셋은 F4로", [50029])
return
}
if (rowAfter == -1)
Log("REC  추천 " need "번 체크 상태 판정 불가 -> 진행")
}
F2Step("'무상' 선택")
if (modal.freeRadio && modal.freeRadio.selected == 1)
Log("REC  '무상' 이미 골라져 있음 -> 누르지 않음")
else if (OptGet(modal, "otherPicked", false))
Log("REC  유/무상이 이미 다른 값으로 골라져 있음 -> '무상' 건너뜀 (손으로 고른 것으로 봄)")
else if (modal.freeRadio) {
Tip("🚀 [추천] 입력 중...", 0)
if !SafeClick(modal.freeRadio, 60)
return
freeSt := -1
if !WaitUntil(() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.freeRadio && (freeSt := modal.freeRadio.selected) == 1), WaitMs(1000), 100, 2) {
RecStop("'무상'이 골라졌는지 확인 안 됨 (상태 " freeSt ")", "추천 창에서 '무상'을 확인한 뒤 처리내용을 넣고, 이력셋은 F4로", [50013, 50026])
return
}
} else {
freeMissing := true
Log("REC  '무상' 라디오 못 찾음 -> 누르지 않음 (이력셋 팝업 뒤 안내)")
StopRecord("'무상' 라디오 못 찾음 - 누르지 않음", { kind: "WARN", els: { hwnd: chromeHwnd, cts: [50013, 50026] } })
}
F2Step("처리내용 커서")
Tip("🚀 [추천] 입력 중...", 0)
if !SafeClick(modal.bodyEdit, 60)
return
fi := ""
if ((fr := WaitFocus("처리내용", 0, &fi)) != 1) {
RecStop("처리내용 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") ") - 이력셋 창 안 띄움", "처리내용 칸을 누른 뒤 F4로 이력셋", [50004], true)
return
}
ok := true
ToolTip()
if HudStatusOn()
HudStatusRest()
} finally {
if (IsMacroRunning) {
if (ok)
EndMacro(freeMissing ? "완료(무상 못 찾음)" : "완료")
else
RecStop("안내 없이 끝남")
}
}
if (!ok)
return
ShowHistoryMenu()
if (freeMissing)
Tip("⚠️ [추천] '무상'을 못 찾음 - 직접 골라 주세요", 4000)
}
RecNoDialogEnd(choice) {
Log("REC  추천 창 없음 -> " ((choice == 4) ? "[F4] 이력셋 팝업을 엶" : "[F" choice "] 추천 메뉴만 닫음") " (멈추지 않음)")
if (choice == 4) {
EndMacro("넘김 - 추천 창 없음(이력셋 팝업)")
ShowHistoryMenu()
return
}
WaitSelectKeysUp()
EndMacro("완료(추천 창 없음 - 메뉴만 닫음)")
Tip("ℹ️ [추천] 추천 창이 없어 메뉴만 닫음", 2000)
}
RecStop(reason, todo := "", cts := 0, focus := false) {
global IsMacroRunning
if (!IsMacroRunning)
return
StopMacro(reason, { todo: (todo != "") ? todo : "추천 창의 유형·무상·처리내용은 직접 넣고, 이력셋은 F4로"
, els: { hwnd: GetTargetChromeHwnd(), cts: (cts ? cts : 0), focus: focus } })
}
ScanTreeBaseline(chromeHwnd, col, drawerLeftX, treeMinY, allSel := false) {
items := []
ok := WaitUntil(() => ((items := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, allSel ? -1 : 0)), FlowScan.lastScanOk), WaitMs(1500), 50, 2)
return ok ? items : 0
}
ClickTreeItemVerified(chromeHwnd, col, idx, item, drawerLeftX, treeMinY, &redo := 0) {
global IsMacroRunning
redo := false
if !(target := TreeRowForClick(chromeHwnd, col, idx, item, item, drawerLeftX, treeMinY))
return -4
if (target != item)
redo := true
if !SafeClick(target, 60)
return -3
st := "", fresh := 0
Check() {
rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, idx)
if (!FlowScan.lastScanOk)
return 0
same := (rows.Length >= idx && rows[idx].name == item.name)
if (same)
fresh := rows[idx]
st := same ? rows[idx].selected : -2
return (st == 1 || st == -1) ? 1 : 0
}
WaitUntil(Check, WaitMs(1500), 50, 2)
if (FlowScan.recModalSeen)
return -4
if (st == 0 && IsMacroRunning) {
Log("UIA  목록 행 선택 미반영 -> 1회 다시 누름 (" col "열 " idx "번)")
redo := true
again := fresh ? fresh : item
if !(again := TreeRowForClick(chromeHwnd, col, idx, again, item, drawerLeftX, treeMinY))
return -4
if !SafeClick(again, 60)
return -3
st := ""
WaitUntil(Check, WaitMs(1500), 50, 2)
}
if (st == "")
st := -1
if (st == -1 || st == -2)
Log("UIA  목록 행 선택 확인 불가 (" ((st == -2) ? "행 이름이 바뀜" : "선택 상태를 읽을 수 없음") ") (" col "열 " idx "번)")
else if (st == 0)
Log("UIA  목록 행 선택 확인 안 됨 (다시 눌러도 선택 안 됨) (" col "열 " idx "번)")
return st
}
TreeRowForClick(chromeHwnd, col, idx, target, want, drawerLeftX, treeMinY) {
if !TreeElGone(target)
return target
rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, 0)
if (FlowScan.recModalSeen) {
Log("UIA  목록 행이 다시 그려짐 -> 다시 읽는 동안 추천 창이 서랍을 덮음 -> 누르지 않음 (" col "열 " idx "번)")
return 0
}
if (!FlowScan.lastScanOk)
why := "다시 읽기 실패"
else if (rows.Length < idx)
why := "다시 읽은 목록 " rows.Length "행" TreeCause()
else if !(rows[idx].name == want.name)
why := "다시 읽은 " idx "번 행 이름이 다름"
else {
Log("UIA  목록 행이 다시 그려짐 -> 다시 읽은 같은 행을 누름 (" col "열 " idx "번)")
return rows[idx]
}
Log("UIA  목록 행이 다시 그려짐 -> " why " -> 찾아 둔 요소로 누름 (" col "열 " idx "번)")
return target
}
TreeElGone(t) {
if !(IsObject(t) && t.HasOwnProp("ref") && IsObject(t.ref))
return false
ct := 0
try ComCall(21, t.ref, "Int*", &ct)
return !ct
}
RecModalBlocks(stage) {
global F2RecMenuPending, IsMacroRunning, MacroName
if !FlowScan.recModalSeen
return false
if (IsMacroRunning)
F2RecMenuPending := true
F2Stop("상담 결과 추천 창이 떠 있어 '" stage "' 전에 멈춤", (InStr(MacroName, "2부") ? "추천 메뉴(F1~F4)로 추천 창을 처리한 뒤 증상·[저장]은 직접" : "추천 메뉴(F1~F4)로 추천 창을 처리한 뒤 F2를 다시"), [50032])
return true
}
ShowRecommendMenuIfIdle() {
global IsMacroRunning
if (IsMacroRunning)
return
if PopupManager.IsActive("recommend")
return
if (PopupManager.IsOpen || A_IsSuspended) {
StartRecommendWatcher()
return
}
ShowRecommendMenu()
}
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 3000) {
global IsMacroRunning
last := 0
IsSwitched() {
last := FlowScan.ScanSearchToolDrawer(chromeHwnd, tabKey)
tab := last.%tabKey%
if (!tab || !last.searchInput)
return 0
if (tab.selected == 1)
return last
if (tab.selected == -1 && (A_TickCount - clickTick) >= 350)
return last
return 0
}
if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
Log("UIA  검색 도구 탭 전환 확인: " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
return r
}
if (IsMacroRunning && !FlowScan.recModalSeen && last && last.%tabKey% && last.%tabKey%.selected == 0) {
Log("RETRY 검색 도구 탭 재클릭: " tabKey " (선택 안 됨 확인)")
if SafeClick(last.%tabKey%, 60) {
clickTick := A_TickCount
if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
Log("UIA  검색 도구 탭 전환 확인 (재클릭 뒤): " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
return r
}
}
}
Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
return 0
}
F3TitleNorm(t) => Trim(RegExReplace(t, "\s+", " "))
ProcessStep4_SendMessage() {
if !CanStartMacro()
return
ShowSendOptionMenu()
}
BuildSendContentText(includePaymentChange := false) {
global SendContentText, AgentName
body := StrReplace(SendContentText, "{상담사}", AgentName)
if (!includePaymentChange)
return body
paymentLine := StrReplace(SendPayLine(SendProdText()), "{상담사}", AgentName)
if (nlPos := InStr(body, "`n")) {
firstLine := RTrim(SubStr(body, 1, nlPos - 1), "`r")
restBody  := LTrim(SubStr(body, nlPos + 1), "`r`n")
return firstLine "`n`n" paymentLine "`n`n" restBody
}
return body "`n`n" paymentLine
}
SendProdText() {
global CurrentProductGroup, CurrentProductGroups
return (Trim(CurrentProductGroups) != "") ? CurrentProductGroups : CurrentProductGroup
}
SendPayLine(prod) {
global PayLineText
prod := Trim(prod)
if (prod != "")
return StrReplace(PayLineText, "{제품군}", prod)
return Trim(RegExReplace(RegExReplace(PayLineText, "\s*\{제품군\}\s*", " "), " {2,}", " "))
}
SendTitleFinal() {
global SendTitleText, AgentName
return StrReplace(SendTitleText, "{상담사}", AgentName)
}
SendAgentMissing(includePaymentChange := false) {
global SendTitleText, SendContentText, AgentName, PayLineText
if (Trim(AgentName) != "")
return false
return (InStr(SendTitleText, "{상담사}") || InStr(SendContentText, "{상담사}") || (includePaymentChange && InStr(PayLineText, "{상담사}"))) ? true : false
}
ExecuteStep4_SendMessage(includePaymentChange := false, resetVars := false, pressSend := false) {
if !CanStartMacro()
return
BeginMacro("F3 발송업무")
st := { clip: false, paste: "", warn: "", recs: [] }
out := 0
try {
out := F3Run(st, includePaymentChange, resetVars, pressSend)
} finally {
F3Finish(st, out)
}
}
F3Stop(stage, why, done := "", hint := 0) {
return { act: "stop", stage: stage, why: why, done: done, hint: hint }
}
F3Facts(hwnd) => { lines: ErrDecisionLines(hwnd), tick: A_TickCount }
F3Hint(kind) {
switch kind {
case "처리결과":
return { types: [50007, 50000, 50003, 50008, 50032, 50017], want: ["저장", "취소", "처리결과", "처리결과 편집"] }
case "발송":
return { types: [50004, 50019, 50033, 50032], want: ["발송업무", "제목", "내용"] }
case "보내기":
return { types: [50000, 50004, 50033, 50032], want: ["보내기", "제목", "내용"] }
case "추천적용":
return { types: [50000, 50032], want: ["적용", "상담 결과 추천", "닫기"] }
}
return 0
}
F3Run(st, includePaymentChange, resetVars, pressSend) {
global Step4ClipBakText, Step4ClipBakAll, BgStopNote
if (StageOn("F3입력") && SendAgentMissing(includePaymentChange)) {
r := F3Stop("시작", "상담사 이름이 비어 있음", "입력·보내기 안 함")
r.box := true, r.todo := "물결 메뉴 [F9] 설정 창 > 동작 탭 > 상담사 이름에 넣어 주세요"
return r
}
body := BuildSendContentText(includePaymentChange)
title := SendTitleFinal()
hwnd := GetTargetChromeHwnd()
if (!hwnd)
return F3Stop("시작", "상담 창이 등록되지 않음 - Alt+Q로 먼저 등록해 주세요")
if !ActivateWin(hwnd)
return F3Stop("시작", "상담 창을 앞으로 가져오지 못함")
StopRecommendWatcher()
Step4ClipBakText := A_Clipboard
Step4ClipBakAll  := ClipboardAll()
st.clip := true
ReleaseModifiers(15)
Tip("🚀 [F3] 발송업무 진행 중...", 0)
if !StageOn("F3추천")
StageSkip("F3추천")
else {
ap := F3ApplyRecommend(hwnd)
if (ap.act == "stop" || ap.act == "handled")
return ap
}
if (pressSend && !StageOn("F3처리결과")) {
StageSkip("F3처리결과")
} else if (pressSend) {
r := F3SetResult(hwnd)
if (r.act == "stop" || r.act == "handled")
return r
st.warn .= r.warn
if r.HasOwnProp("rec")
st.recs.Push(r.rec)
} else
Log("F3   처리결과 단계 건너뜀 (팝업 [F1]·[F2] - 처리결과는 손대지 않음)")
if !StageOn("F3입력") {
StageSkip("F3입력", " (보내기도)")
return { act: "done", sent: false, reset: false, unconfSend: false }
}
f := F3FindSendFields(hwnd)
if (f.act != "ok")
return f
s := f.scan, hint := F3Hint("발송")
if !SafeClick(s.titleEdit, 50)
return { act: "handled" }
fi := ""
if ((fr := WaitFocus("제목", 50004, &fi)) != 1)
return F3Stop("제목 입력", "'제목' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") " - " fi ")", "", hint)
Send("^a{Backspace}")
SendText(title)
titleName := "", titleVal := ""
if !WaitUntil(() => (UIAHelper.GetFocused(&titleName, &titleVal, true) && titleName == "제목" && F3TitleNorm(titleVal) == F3TitleNorm(title)), WaitMs(1000), 30, 2)
return F3Stop("제목 입력", "제목 입력 확인 안 됨 ('제목' 칸 값이 넣은 제목과 다름·못 읽음)", "제목 칸에 입력함 - 내용은 아직", hint)
BgStopNote := "제목은 입력됐습니다 (내용은 아직)"
if !SafeClick(s.bodyEdit, 0)
return { act: "handled" }
if ((fr := WaitFocus("내용", 50004, &fi)) != 1)
return F3Stop("내용 입력", "'내용' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 칸" : "확인할 수 없음") " - " fi ")", "제목만 입력됨", hint)
Send("^a{Backspace}")
BodyEmpty() {
n := "", v := "", ct := 0
return UIAHelper.GetFocused(&n, &v, true, &ct) && ct == 50004 && n == "내용" && Trim(v, " `t`r`n") == ""
}
if !WaitUntil(BodyEmpty, WaitMs(1000), 50)
return F3Stop("내용 입력", "'내용' 칸을 비운 것을 확인하지 못함", "제목만 입력됨", hint)
clipOk := false
try {
A_Clipboard := ""
A_Clipboard := body
clipOk := ClipWait(1)
}
if !clipOk
return F3Stop("내용 입력", "클립보드에 내용을 넣지 못함", "제목만 입력됨")
Sleep(80)
st.paste := PasteAndConfirm(body, 100, true)
if (st.paste == 0)
return F3Stop("내용 입력", "내용 붙여넣기 확인 안 됨", "제목 입력됨 - 내용 칸을 확인해 주세요", hint)
if (pressSend && !StageOn("F3보내기")) {
StageSkip("F3보내기", " (변수삭제도)")
pressSend := false
}
if (!pressSend) {
if (st.paste == -1)
st.recs.Push({ stage: "내용 입력", why: "붙여 넣었는지 확인할 수 없는 칸", done: "제목·내용 입력(내용은 확인 안 됨)", hint: hint, facts: F3Facts(hwnd) })
return { act: "done", sent: false, reset: false, unconfSend: false }
}
if (st.paste != 1)
return F3Stop("보내기", "내용 붙여넣기를 확인할 수 없어 보내기 안 누름", "제목·내용 입력됨, 보내기·고객 정보 지우기 안 함 - 확인한 뒤 직접 해 주세요", hint)
p := F3PressSend(hwnd, f.startY, f.tabMinY)
if (p.act == "sent")
return { act: "done", sent: true, reset: resetVars, unconfSend: false }
if (p.act == "unconf") {
st.recs.Push(p.rec)
return { act: "done", sent: false, reset: false, unconfSend: true }
}
return p
}
F3Finish(st, out) {
global Step4ClipBakAll, Step4ClipBakText, BgStopNote
if (st.paste == -1)
Sleep(150)
clipFail := false
if (st.clip && IsObject(Step4ClipBakAll)) {
if !SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText) {
Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
clipFail := true
}
Step4ClipBakAll := "", Step4ClipBakText := ""
}
if (!IsObject(out)) {
EndMacro("중단 - 오류")
return
}
if (out.act == "handled")
return
if (out.act == "stop") {
done := (out.done != "") ? out.done : BgStopNote
for rec in st.recs
done .= ((done != "") ? " / " : "") rec.stage " - " rec.why " (" rec.done ")"
StopMacro(out.why, { step: out.stage, done: done
, todo: clipFail ? "복사해 둔 글을 되돌리지 못함 - 붙여넣기 전에 확인해 주세요" : OptGet(out, "todo", "")
, box: OptGet(out, "box", false), boxTitle: "알림"
, els: IsObject(out.hint) ? { hwnd: GetTargetChromeHwnd(), cts: out.hint.types, want: OptGet(out.hint, "want", 0) } : 0 })
return
}
for rec in st.recs
StopRecord(rec.why, { kind: "WARN", step: rec.stage, done: KeyText(rec.done)
, facts: OptGet(rec, "facts", 0), els: IsObject(rec.hint) ? { hwnd: GetTargetChromeHwnd(), cts: rec.hint.types, want: OptGet(rec.hint, "want", 0) } : 0 })
TipBg.shown := ""
EndMacro(st.recs.Length ? "완료(확인 안 됨)" : "완료")
if (out.reset)
ResetSessionVariables()
if (out.unconfSend)
msg := "⚠️ [F3] 보내기는 눌렀지만 발송 확인 안 됨 - 다시 보내기 전에 발송 내역을 확인해 주세요", ms := 6000
else if (st.paste == -1)
msg := "⚠️ [F3] 내용이 들어갔는지 확인 안 됨 - 화면을 확인해 주세요", ms := 3500
else
msg := "✅ [F3] 완료" (out.sent ? " - 보내기" (out.reset ? "·고객 정보 지우기" : "") : ""), ms := out.sent ? 2000 : 1500
tail := ((st.warn != "") ? " · " st.warn : "") (clipFail ? " · 클립보드 확인" : "")
if (tail != "")
msg := StrReplace(msg, "✅", "⚠️", , , 1)
if (tail != "")
KeyQueueCancel("F3 끝 안내에 경고", false)
Tip(msg tail, (tail != "") ? Max(ms, 3000) : ms)
}
F3ApplyRecommend(hwnd) {
global BgStopNote
a := FlowScan.ScanRecommendApply(hwnd, false)
if (!a.ok || !a.open)
return { act: "none" }
hint := F3Hint("추천적용")
a := FlowScan.ScanRecommendApply(hwnd)
if (!a.btn || a.btn.enabled == 0)
return F3Stop("추천 창 적용", !a.ok ? "화면을 읽지 못함" : (a.btnCount > 1) ? "'적용' 단추 " a.btnCount "개(여럿 - 누르지 않음)"
: a.btn ? "'적용' 단추를 누를 수 없음" : "추천 창 안 '적용' 단추 못 찾음", "", hint)
Log("F3   추천 창이 떠 있음 -> '적용' 누름")
BgStopNote := "추천 창 '적용'이 눌렸는지(추천 창이 닫혔는지) 화면을 확인한 뒤, 안 눌렸으면 직접 누르고 F3를 다시 눌러 주세요"
if !SafeClick(a.btn, 60)
return { act: "handled" }
BgStopNote := ""
t0 := A_TickCount
if !WaitUntil(() => ((a := FlowScan.ScanRecommendApply(hwnd, false)).ok && !a.open), WaitMs(10000), 100)
return F3Stop("추천 창 적용", "'적용'을 눌렀지만 추천 창이 닫히지 않음 (다시 누르지 않음)", "추천 창 '적용' 1번 누름 - 추천 창에 빠진 값·오류 문구가 있는지 확인", hint)
Log("F3   추천 창 '적용' -> 닫힘 확인 (" (A_TickCount - t0) "ms)")
return { act: "ok" }
}
F3ResultKept(v, target) => (v == target || !(v == "" || v == "--없음--" || v == "재통화" || v == "응대중" || v == "독촉"))
F3ResultKnown(v, target) {
static names := ["", "--없음--", "완료", "재통화", "수리접수", "응대중", "독촉", "기타_기타", "기타_부재", "기타_기접수", "기타_고객직접해결/타사"]
if (v == target)
return true
for n in names
if (v == n)
return true
return false
}
F3ValText(v, target) => F3ResultKnown(v, target) ? "'" SubStr(v, 1, 20) "'" : (v == "(값 못 읽음)") ? v : "(목록 밖 값 " StrLen(v) "자)"
F3SetResult(hwnd) {
global F3ResultTarget, BgStopNote
target := Trim(F3ResultTarget)
if (target == "") {
Log("F3   처리결과 단계 건너뜀 (설정 창 동작 탭 F3 처리결과 비어 있음)")
return { act: "off", warn: "" }
}
pressed := false
want := target
hint := F3Hint("처리결과")
editDone := "처리결과 고치는 칸이 열려 있음 - 직접 고르고 [저장]하거나 [취소]해 주세요"
Block(why) {
if (!pressed) {
Log("F3   처리결과 못 바꿈 -> 발송업무 계속: " why)
return { act: "warn", warn: "처리결과 못 바꿈" }
}
return F3Stop("처리결과", why, editDone, hint)
}
F3RecStop(stage) {
return F3Stop("처리결과", "추천 창이 떠 있음(" stage ") - 추천 창을 먼저 처리", pressed ? editDone : "", hint)
}
s := FlowScan.ScanResultField(hwnd)
if (!s.ok)
return Block("화면을 읽지 못함")
if (s.recModal)
return F3RecStop("시작")
if (s.ambiguous != "")
return Block("처리결과 칸이 여럿(" s.ambiguous ") - 다른 고객 화면이 열려 있는지 확인")
if (!s.combo && s.row && F3ResultKept(s.rowValue, target)) {
Log("F3   처리결과 이미 '" s.rowValue "'" ((s.rowValue == target) ? "" : " (그대로 두는 항목)") " -> 건너뜀")
return { act: "ok", warn: "" }
}
fromVal := s.combo ? s.combo.value : s.rowValue
if (!s.combo) {
if (!s.pencil)
return Block("처리결과 칸 못 찾음 - '고객상담' 탭인지 확인")
if !SafeClick(s.pencil, 60)
return { act: "handled" }
pressed := true
if !WaitUntil(() => ((s := FlowScan.ScanResultField(hwnd)).combo || s.recModal || s.ambiguous != ""), WaitMs(3000), 50)
return Block("고치는 칸이 안 열림")
if (s.recModal)
return F3RecStop("연필 뒤")
if (s.ambiguous != "")
return Block("처리결과 칸이 여럿(" s.ambiguous ")")
}
ComboReady(x) => (x.ok && x.ambiguous == "" && x.combo && OptGet(x.combo, "enabled", -1) != 0 && F3ResultKnown(x.combo.value, target))
WaitComboReady() {
first := s, t0 := A_TickCount, readN := 0
prevOk := ComboReady(s), prevVal := s.combo ? s.combo.value : ""
Stable() {
readN += 1
s := FlowScan.ScanResultField(hwnd)
if (s.ok && s.recModal)
return 1
okNow := ComboReady(s)
same := (okNow && prevOk && s.combo.value == prevVal)
prevOk := okNow, prevVal := (s.ok && s.combo) ? s.combo.value : ""
return same
}
done := WaitUntil(Stable, WaitMs(3000), 100, 1)
ms := A_TickCount - t0
if (!s.ok)
return Block("화면을 읽지 못함")
if (s.recModal)
return F3RecStop("편집 칸 준비")
if (s.ambiguous != "")
return Block("처리결과 칸이 여럿(" s.ambiguous ")")
if (!s.combo)
return Block("고르는 칸을 기다리는 사이 고치는 칸이 닫힘")
en := OptGet(s.combo, "enabled", "-")
if (!done) {
if !ComboReady(s)
return Block("고르는 칸이 준비되지 않음 (" ((en == 0) ? "누를 수 없음" : (s.combo.value == "(값 못 읽음)") ? "값 못 읽음" : "목록 밖 값 " StrLen(s.combo.value) "자") " - " ms "ms 기다림)")
Log("F3   처리결과 콤보 준비 기다림 한도 넘김 " ms "ms -> 마지막 읽기로 판정 (콤보 사용가능 " en " / 값 " F3ValText(s.combo.value, target) ")")
} else if (readN > 1 || !ComboReady(first))
Log("F3   처리결과 콤보 준비 기다림 " ms "ms (읽기 " readN "번 / 처음 콤보 사용가능 " OptGet(first.combo, "enabled", "-") " / 값 " F3ValText(first.combo.value, target) ")")
return ""
}
if IsObject(w := WaitComboReady())
return w
if (!pressed)
fromVal := s.combo.value
Log("F3   처리결과 편집 칸 - 보기 '" SubStr(fromVal, 1, 20) "' / 콤보 '" SubStr(s.combo.value, 1, 20) "' 사용가능 " OptGet(s.combo, "enabled", "-")
. " / 짝 " s.pairs " / 로딩 " OptGet(s, "loading", 0)
. " -> " (F3ResultKept(s.combo.value, target) ? "그대로 [저장]만" : "바꿈"))
if F3ResultKept(s.combo.value, target)
want := s.combo.value
else {
if !SafeClick(s.combo, 60)
return { act: "handled" }
pressed := true
PickOpt() {
s := FlowScan.ScanResultField(hwnd, target, true)
if (s.recModal)
return "REC"
return (s.opt && s.combo && s.combo.expanded == 1) ? s.opt : 0
}
if !(opt := WaitUntil(PickOpt, WaitMs(3000), 50))
return Block((s.optCount > 1) ? "'" target "' 항목 " s.optCount "개(여럿 - 고르지 않음)" : "'" target "' 항목 못 찾음 - 물결(~) 메뉴 [F9] 설정 창 동작 탭 'F3 처리결과' 이름 확인")
if !IsObject(opt)
return F3RecStop("목록 연 뒤")
if !SafeClick(opt, 60)
return { act: "handled" }
if !WaitUntil(() => (((s := FlowScan.ScanResultField(hwnd)).combo && s.combo.value == target) || s.recModal), WaitMs(1500), 50)
return Block("값이 안 바뀜")
}
if (!s.recModal && (s.pairs == 0 || (s.pairs == 1 && s.save && s.save.enabled == 0))) {
t0 := A_TickCount
WaitUntil(() => ((s := FlowScan.ScanResultField(hwnd)).ok && (s.recModal || s.pairs > 1
|| (s.combo && s.ambiguous == "" && s.pairs == 1 && s.save && s.save.enabled != 0))), WaitMs(3000), 100)
waitedMs := A_TickCount - t0
Log("F3   처리결과 [저장] 기다림 " waitedMs "ms -> 짝 " s.pairs " / 로딩 " s.loading)
if (!s.ok)
return Block("화면을 읽지 못함")
if (s.recModal)
return F3RecStop("저장 전")
if (s.ambiguous != "")
return Block("처리결과 칸이 여럿(" s.ambiguous ")")
if (!s.combo)
return Block("[저장]을 기다리는 사이 고치는 칸이 닫힘")
if (s.combo.value != want)
return Block("기다리는 사이 처리결과 값이 바뀜")
} else
waitedMs := -1
if (s.recModal)
return F3RecStop("저장 전")
if (s.pairs != 1 || !s.save || s.save.enabled == 0)
return Block((s.pairs == 0) ? "고치는 칸 아래 [저장]을 못 찾음" ((waitedMs >= 0) ? " (" waitedMs " ms 기다림)" : "")
: (s.pairs > 1) ? "고치는 칸 아래 [취소]·[저장] 짝이 " s.pairs "개" : "[저장]을 누를 수 없음")
loadBase := OptGet(s, "loading", 0)
BgStopNote := "처리결과는 '" want "'로 골라 두었습니다. [저장]이 눌렸는지(고치는 칸이 닫혔는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요"
if !SafeClick(s.save, 60)
return { act: "handled" }
BgStopNote := ""
sawLoading := false, how := ""
SaveConfirmed() {
s := FlowScan.ScanResultField(hwnd)
if (!s.ok)
return 0
if (!s.combo && s.row && s.rowValue == want) {
how := "보기 값"
return 1
}
if (s.loading > loadBase) {
sawLoading := true
return 0
}
if (sawLoading) {
if (!s.row && !s.combo)
return 0
if ((s.row && s.rowValue != want) || (s.combo && s.combo.value != want))
return 0
how := "로딩 끝"
return 1
}
return 0
}
t0 := A_TickCount
if WaitUntil(SaveConfirmed, WaitMs(10000), 100) {
Log("F3   처리결과 '" fromVal "' -> '" want "' 저장 확인 (" how " - " (A_TickCount - t0) "ms / 로딩 기준 " loadBase ")")
return { act: "ok", warn: "" }
}
Log("F3   처리결과 [저장] 누름 -> 저장 확인 안 됨 (다시 누르지 않음 - 로딩 " (sawLoading ? "늘어난 것 봤음" : "늘어난 것 못 봄") " / 로딩 기준 " loadBase ")")
return { act: "unconf"
, warn: "처리결과 [저장]은 눌렀음 - 다시 저장하지 말고 확인"
, rec: { stage: "처리결과", why: "[저장] 누름 -> 저장 확인 안 됨", done: "[저장] 1번 누름(다시 누르지 않음)", hint: hint, facts: F3Facts(hwnd) } }
}
F3FindSendFields(hwnd) {
rect := GetWinRect(hwnd)
webY    := WebTopY(hwnd, rect)
startY  := webY + 71
tabMinY := webY + 56
hint := F3Hint("발송")
scrollErr := ""
Scan() => FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY)
ScrollToSend(from) {
what := FlowScan.ScrollSendIntoView(hwnd, from, startY, tabMinY, &scrollErr)
if (what == "")
return 0
Log("F3   발송업무 " what "이 화면 밖 -> 보이도록 스크롤 요청")
got := 0
WaitUntil(() => ((got := Scan()).titleEdit && got.bodyEdit) || (what == "탭" && got.sendTab), WaitMs(3000), 50)
return got
}
s := Scan()
if (s.recModal)
return F3Stop("발송업무", "추천 창이 떠 있음 - 추천 창을 먼저 처리", "", hint)
if (!(s.titleEdit && s.bodyEdit) && (moved := ScrollToSend(s)))
s := moved
tabClicked := false
if (!s.titleEdit && !s.sendTab) {
ov := F3OpenOverflowSend(hwnd, tabMinY)
if (ov.act == "handled")
return { act: "handled" }
if (ov.act == "fail")
return F3Stop("발송업무", ov.why, "", hint)
if (ov.act == "ok") {
tabClicked := true
WaitUntil(() => (s := Scan()).titleEdit, WaitMs(3000), 100)
}
}
if (!s.titleEdit && s.sendTab) {
if (UIAHelper.GetSelectedState(s.sendTab.ref) == 1)
Log("F3   '발송업무' 탭이 이미 선택됨 -> 누르지 않고 '제목' 칸 대기")
else if !SafeClick(s.sendTab, 60)
return { act: "handled" }
tabClicked := true
WaitUntil(() => (s := Scan()).titleEdit, WaitMs(3000), 100)
}
if (tabClicked && !(s.titleEdit && s.bodyEdit)) {
if (moved := ScrollToSend(s))
s := moved
else if (s.titleEdit)
WaitUntil(() => ((s := Scan()).titleEdit && s.bodyEdit), WaitMs(3000), 100)
}
sErr := (scrollErr != "") ? " (" scrollErr ")" : ""
if (!s.titleEdit)
return F3Stop("발송업무", "'제목' 칸 못 찾음" sErr " - 발송업무 화면인지 확인", "", hint)
if (!s.bodyEdit)
return F3Stop("발송업무", "'내용' 칸 못 찾음" sErr " - 발송업무 화면인지 확인", "", hint)
return { act: "ok", scan: s, startY: startY, tabMinY: tabMinY }
}
F3OpenOverflowSend(hwnd, minY) {
o := FlowScan.ScanSendOverflow(hwnd, minY)
if (!o.btn) {
if (o.btnN > 1)
Log("F3   상담 탭 줄 '추가 탭' 단추가 " o.btnN "개 -> 누르지 않음")
return { act: "none", why: "" }
}
if (o.HasOwnProp("hidden") && o.hidden) {
sErr := ""
UIAHelper.ScrollIntoView(o.btn.ref, &sErr)
Log("F3   '발송업무' 탭이 '추가 탭'에 접힘 - 단추가 화면 밖 -> " (sErr == "" ? "보이도록 스크롤 요청" : sErr))
o2 := 0
if !WaitUntil(() => ((o2 := FlowScan.ScanSendOverflow(hwnd, minY)).btn && !o2.hidden), WaitMs(3000), 100)
return { act: "fail", why: "'추가 탭' 단추가 화면 밖이라 누르지 못함" (sErr != "" ? " (" sErr ")" : "") }
o := o2
}
if (o.expanded == 1)
Log("F3   '발송업무' 탭이 '추가 탭'에 접힘 - 목록이 이미 펼쳐짐 -> '발송업무' 찾음")
else {
Log("F3   '발송업무' 탭이 '추가 탭'에 접힘 -> '추가 탭' 누름")
if !SafeClick(o.btn, 60)
return { act: "handled", why: "" }
}
it := 0
if !WaitUntil(() => (it := FlowScan.ScanSendOverflowItem(hwnd, o.btn)).item, WaitMs(2000), 100)
return { act: "fail", why: "'추가 탭' 목록에서 '발송업무'를 찾지 못함 (" (IsObject(it) ? it.n : 0) "개 - 1개여야 함)" }
Log("F3   '추가 탭' 목록의 '발송업무' 누름")
if !SafeClick(it.item, 60)
return { act: "handled", why: "" }
return { act: "ok", why: "" }
}
F3PressSend(hwnd, startY, tabMinY) {
global BgStopNote
hint := F3Hint("보내기")
sendTitle := SendTitleFinal()
done := "제목·내용 입력됨, 보내기·고객 정보 지우기 안 함 - 확인한 뒤 직접 '보내기'"
if (F3TitleNorm(sendTitle) == "")
return F3Stop("보내기", "발송 제목(설정 창 발송문구 탭)이 비어 있어 보내기 안 누름", done)
s := 0
WaitUntil(() => (s := FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY, true)).recModal || (s.sendBtn && s.sendBtn.enabled != 0), WaitMs(1000), 100)
if !IsObject(s)
return { act: "handled" }
if (s.recModal)
return F3Stop("보내기", "추천 창이 떠 있어 보내기 안 누름", done, hint)
if (!s.titleEdit || !s.bodyEdit)
return F3Stop("보내기", "제목·내용 칸을 다시 찾지 못해 보내기 안 누름", done, hint)
if (F3TitleNorm(s.titleEdit.text) !== F3TitleNorm(sendTitle))
return F3Stop("보내기", "'제목' 칸 값이 발송 제목과 달라 보내기 안 누름", done, hint)
if (!s.bodyEdit.hasText)
return F3Stop("보내기", "'내용' 칸이 비어 있어 보내기 안 누름", done, hint)
if (!s.sendBtn)
return F3Stop("보내기", "'보내기' 단추 " (s.sendBtnCount ? s.sendBtnCount "개(여럿)" : "못 찾음"), done, hint)
if (s.sendBtn.enabled == 0)
return F3Stop("보내기", "'보내기' 단추를 누를 수 없음", done, hint)
BgStopNote := "제목·내용 입력은 끝났습니다. '보내기'가 눌렸는지(제목·내용 칸이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. (고객 정보는 지우지 않았습니다)"
Log("F3   보내기 누름")
if !SafeClick(s.sendBtn, 60)
return { act: "handled" }
e := 0, emptyN := 0
SentEmpty() {
e := FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY, true, false)
ok := e.titleEdit && e.bodyEdit && e.titleEdit.readOk && e.bodyEdit.readOk && !e.titleEdit.hasText && !e.bodyEdit.hasText
emptyN := ok ? emptyN + 1 : 0
return (emptyN >= 2)
}
if WaitUntil(SentEmpty, WaitMs(6000), 150) {
Log("F3   발송 확인 (제목·내용 칸 비워짐)")
return { act: "sent" }
}
Log("F3   보내기 뒤 발송 확인 안 됨 (다시 누르지 않음)")
return { act: "unconf", rec: { stage: "보내기", why: "보내기 누름 -> 제목·내용 칸 비워짐 확인 안 됨", done: "보내기 1번 누름(다시 누르지 않음), 고객 정보 지우기 안 함", hint: hint, facts: F3Facts(hwnd) } }
}

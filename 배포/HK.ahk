#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook true
A_MenuMaskKey := "vkE8"
ListLines(false)
KeyHistory(0)
ProcessSetPriority("Normal")
SetTitleMatchMode(2)
CoordMode("Mouse", "Screen")
SendMode("Event")
SetKeyDelay(-1, -1)
SetStoreCapsLockMode(false)
SetDefaultMouseSpeed(0)
SetControlDelay(10)
SetWinDelay(10)
OnError(HandleGlobalError)
HandleGlobalError(thrown, mode) {
global IsMacroRunning, IsConfirming, SessionDirty, MacroName, F2Prog
try BlockInput("MouseMoveOff")
ToolTip()
errFile := ""
try SplitPath(thrown.File, &errFile)
ctx := "", stk := ""
try ctx := MacroCtxText(IsMacroRunning ? MacroName : "", (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : "")
if (IsObject(thrown) && HasProp(thrown, "Stack"))
try stk := ErrStackBrief(thrown.Stack, 4)
msgPart := ""
if IsObject(thrown) {
try msgPart := thrown.Message " | " thrown.What " | " errFile " " thrown.Line "줄"
catch
msgPart := "(오류 객체 아님: " Type(thrown) ")"
} else
msgPart := String(thrown)
try Log("ERR  " msgPart " (mode=" mode ")" (ctx != "" ? " / " ctx : "") (stk != "" ? " / 스택 " stk : ""))
if (mode != "Return") {
IsMacroRunning := false
IsConfirming   := false
if (IsSet(SessionDirty) && SessionDirty)
SessionDirty := false, SaveSessionState()
}
return false
}
global ScriptVersion        := "6.3.0"
global WorkFilePath         := A_Desktop "\업무.txt"
global SettingsFile         := A_ScriptDir "\HK_설정.txt"
global HudIniFile           := A_ScriptDir "\hud_config.ini"
global LogDir               := A_ScriptDir "\logs"
global LogEnabled           := true
global LogEnabledIni        := true
global LogKeepDays          := 14
SplitPath(WorkFilePath, &WorkFileName, , , &WorkFileNameNoExt)
global ContractNoPattern    := "^[1-9]\d{6,9}$"
global DummyContractNo      := "12345678"
global ProductMap           := Map()
global HistoryTemplates     := Map()
global DefaultSearchTerm    := "정수기"
global Configs              := ""
global PrevHwnd               := 0
global Step3Context           := {}
global CurrentCustomerName  := ""
global CurrentPhoneNumber   := ""
global CurrentArsType       := ""
global CurrentContractNo    := ""
global CurrentProductGroup  := ""
global LastRecordedPhone    := ""
global CallWaitBasePhone    := ""
global Step3ClipBak         := ""
global Step3ClipBakAll      := ""
global Step4ClipBakText     := ""
global Step4ClipBakAll      := ""
global LastPasteTick        := 0
global PendingRelease       := ""
global HudGui               := ""
global HudTextCtrl          := ""
global HudAlpha             := 170
global TargetChromeHwnd     := 0
global SoftphoneChromeHwnd  := 0
global IsWaitingCall        := false
global WaitCallStartTick    := 0
global WatchCallPeriod      := 200
global CallDeferNoticed     := false
global CallDeferPending     := false
global CallWaitEscTick      := 0
global CallWaitSoftMissing  := false
global CallWaitSoftMissTick := 0
global CallWaitSoftHwnd     := 0
global CallWaitSawWait      := false
global CallWaitAfterCnt     := 0
global CallWaitStatusLogged := false
global EscHeldTick          := 0
global StaleRecheck         := { active: false, hwnd: 0, shownPhone: "", startTick: 0, checks: 0, kind: "samePhone" }
global IsMacroRunning       := false
global MacroName            := ""
global MacroStartTick       := 0
global SessionDirty         := false
global BgStopNote           := ""
global StopCausePending     := ""
global IsConfirming         := false
global LastTip              := { msg: "", ms: 0 }
global F2Prog               := { done: [], cur: "", work: false, note: "" }
global RecommendWatchStartTick := 0
global RecommendWatchMaxMs     := 20000
global RecommendWaitSec        := 20
global AiClickTick             := 0
global RecShownTick            := 0
global AiClickContract         := ""
global RecommendWatchActive    := false
global RecommendWatchPeriod    := 350
global LastProdSearch    := { term: "", sig: "" }
global LastSympSearch    := { term: "", sig: "" }
global RegGuide          := { active: false, startTick: 0, lastHwnd: 0, lastMissing: "" }
global SymptomList := [
{ name: "계약 관련",      keyword: "계약 관련" },
{ name: "결제 방법",      keyword: "결제 방법" },
{ name: "케어십 해지",    keyword: "케어십 해지" },
{ name: "계약 해지/반환", keyword: "계약 해지/반환" },
{ name: "명의 변경/상이", keyword: "명의 변경" },
{ name: "유지 관리",      keyword: "유지 관리" }
]
global SendTitleText := "[LG전자] 고객님, 안녕하세요."
global SendContentText :=
(
"LG전자 고객센터 김드린입니다.

고객님, 어렵게 연락 주시고도 좋은 말씀해 주셔서 제가 상담을 잘 마칠 수 있었습니다. 어렵게 연결 되었던 만큼, 상담이 도움이 되었길 바랍니다.

언제든 연락 주시면 늘 최선을 다해 상담 하겠습니다. 언제나 기분 좋은 일들만 가득하시길 바라겠습니다. 감사합니다.

※ 가전구독 결제 및 계약 정보 확인/변경은 LGE.COM 앱 또는 홈페이지에서 간편하게 이용하실 수 있습니다.
▶ LG전자 가전구독 홈페이지 바로가기 ☞ https://www.lge.co.kr/care-solutions
▶ ① 결제정보 변경 (로그인→마이페이지 [구독관리]→계약현황 하단 [납부방법 변경]) *계약자 명의 결제 수단만 변경가능 ② 멤버십포인트 요금 차감신청 (로그인→마이페이지 [구독관리]→계약현황 하단 [멤버십포인트]) ③ 정기방문/자가관리 일정 (로그인→마이페이지 [구독관리]→[방문일정/예약])
▶ LG전자 고객센터: 1544-7777 (ARS `"구독`" 선택)"
)
global SendMsgProblem := ""
if (Ord("한") != 0xD55C) {
MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"
. A_ScriptName "`n"
. "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
ExitApp()
}
OtherVersionRunning() {
prevDHW := A_DetectHiddenWindows
DetectHiddenWindows(true)
found := ""
try {
for v in [["v4", "\HK_v2.ahk - AutoHotkey"], ["v4", "\salesforce_auto_v4.ahk - AutoHotkey"]
, ["v5", "\HK_v5.ahk - AutoHotkey"], ["v5", "\salesforce_auto_v5.ahk - AutoHotkey"]] {
for hw in WinGetList(v[2] " ahk_class AutoHotkey") {
if (hw != A_ScriptHwnd) {
found := v[1]
break 2
}
}
}
}
DetectHiddenWindows(prevDHW)
return found
}
if ((otherVer := OtherVersionRunning()) != "") {
Suspend(true)
for hk in ["$F8", "$F12"]
try Hotkey(hk, "Off")
MsgBox(otherVer " 스크립트(" (otherVer == "v4" ? "HK_v2.ahk" : "HK_v5.ahk") ")가 실행 중입니다.`n두 버전을 함께 켜면 단축키·통화 감시·창 등록이 겹칩니다.`n`n"
. "작업 표시줄 오른쪽 트레이의 " otherVer " 아이콘(H)을 오른쪽 클릭 -> Exit 로 끈 뒤 v6를 다시 실행해 주세요.`n"
. "(" otherVer "로 돌아갈 때도 v6를 먼저 꺼 주세요)", "v6 시작 중단", "Icon! 0x40000")
ExitApp()
}
GroupAdd("SfBrowser", "ahk_exe chrome.exe")
stateDirOk := EnsureWritableStateDir()
try LogEnabledIni := (IniRead(HudIniFile, "Debug", "Log", "1") != "0")
LogEnabled := LogEnabledIni
Configs := {
Option:  ConfigFile(SettingsFile, "옵션",     ParseOptions,          ApplyOptions,          () => Map(), true),
Product: ConfigFile(SettingsFile, "제품매핑", ParseProductMap,       ApplyProductMap,       () => Map()),
History: ConfigFile(SettingsFile, "이력셋",   ParseHistoryTemplates, ApplyHistoryTemplates, () => Map()),
Symptom: ConfigFile(SettingsFile, "증상목록", ParseSymptomList,      ApplySymptomList,      () => []),
Send:    ConfigFile(SettingsFile, "발송문구", ParseSendMessage,      ApplySendMessage,      () => ({ title: "", body: "" }))
}
LoadOptions()
CleanupOldLogs(LogKeepDays)
Log("==== 스크립트 시작 (v" ScriptVersion ", AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")
if (!stateDirOk)
Log("CFG  스크립트 폴더에 쓸 수 없어 상태 파일·로그를 AppData에 저장 (%AppData%\SalesforceAuto)")
for cfg in [Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
cfg.Load()
if !FileExist(SettingsFile) {
Log("CFG  설정 파일(HK_설정.txt) 없음 -> 기본값으로 동작")
ConfigNotice.SetMissing()
}
wasStopped := LoadSessionState()
CreateHudGui()
if (wasStopped)
Tip("🛑 [비상 중지] 매크로가 즉시 중단되었습니다!", 2000)
else if (A_ScreenDPI != 96)
Tip("ℹ️ [v" ScriptVersion "] 디스플레이 배율 " Round(A_ScreenDPI / 96 * 100) "% PC입니다. 화면 기준을 배율에 맞춰 환산해 동작합니다.`n(처음 몇 번은 결과를 직접 확인해 주세요)", 6000)
else
Tip("✅ [v" ScriptVersion "] 가동 준비 완료 (F1:인입추출, F2:상담입력, F3:발송업무, F4:이력셋/변수, F8:일시정지+HUD, F12:새로고침, Alt+Q:창등록)", 3000)
SetTimer(StartupWindowRegistration, -(wasStopped ? 2200 : 3200))
LockTargetChrome() {
global IsMacroRunning
if (IsMacroRunning)
return
if PopupManager.IsActive("winlock") {
PopupManager.Close()
return
}
if !WinActive("ahk_group SfBrowser") {
Tip("⚠️ 등록할 크롬(Chrome) 창을 클릭한 상태에서 Alt+Q를 눌러주세요.", 2500)
return
}
ShowWindowLockMenu(WinActive("A"))
}
ShowWindowLockMenu(hwnd) {
global TargetChromeHwnd, SoftphoneChromeHwnd
title := ""
try title := WinGetTitle("ahk_id " hwnd)
shortTitle := (StrLen(title) > 34) ? SubStr(title, 1, 34) "…" : title
mainState := !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? "미등록" : (TargetChromeHwnd == hwnd) ? "현재 창" : "등록됨"
softState := !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? "미등록" : (SoftphoneChromeHwnd == hwnd) ? "현재 창" : "등록됨"
PopupManager.Show({
id: "winlock",
title: "크롬 창 등록",
header: "=== 📌 크롬 창 등록 ===",
width: 380,
footer: "[F1 / F2] 선택   |   [Esc] 닫기",
rows: [
{ text: "대상: " shortTitle, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
{ key: "F1", text: "[F1]  📌 메인 상담창으로 등록  (" mainState ")", color: "81C784", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "main") },
{ key: "F2", text: "[F2]  📞 소프트폰 창으로 등록  (" softState ")", color: "4FC3F7", stepY: 32, action: (*) => RegisterLockedWindow(hwnd, "softphone") }
]
})
}
RegisterLockedWindow(hwnd, kind) {
global TargetChromeHwnd, SoftphoneChromeHwnd
if (!hwnd || !WinExist("ahk_id " hwnd)) {
Tip("⚠️ 등록할 창을 찾을 수 없습니다. 다시 시도해주세요.", 2000)
return
}
if (kind == "main") {
TargetChromeHwnd := hwnd
if (SoftphoneChromeHwnd == hwnd)
SoftphoneChromeHwnd := 0
SaveSessionState()
Tip("📌 [메인 상담창 등록 완료] F1~F4 상담 작업이 이 창에서 실행됩니다.", 2000)
} else {
SoftphoneChromeHwnd := hwnd
if (TargetChromeHwnd == hwnd)
TargetChromeHwnd := 0
SaveSessionState()
Tip("📞 [소프트폰 창 등록 완료] F1 실행 시 업무예약 체크 & 콜대기가 백그라운드에서 진행됩니다.", 2500)
}
}
StartupWindowRegistration() {
global RegGuide
missing := MissingRegistrations()
if (missing == "")
return
RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0, lastMissing: missing }
Log("REG  시작 시 창 등록 안내 (미등록: " missing ")")
Tip("📌 [창 등록 필요] " missing " 창이 등록되지 않았습니다.`n등록할 크롬 창을 클릭하면 등록 메뉴가 열립니다.`n(Esc: 나중에 Alt+Q로 직접 등록)", 8000)
SetTimer(RegGuideTick, 300)
}
MissingRegistrations() {
global TargetChromeHwnd, SoftphoneChromeHwnd
s := ""
if !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd))
s .= "메인 상담창"
if !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd))
s .= (s != "" ? " / " : "") "소프트폰"
return s
}
StopRegGuide(msg := "") {
global RegGuide
SetTimer(RegGuideTick, 0)
RegGuide.active := false
if (msg != "")
Tip(msg, 3000)
}
RegGuideTick() {
global RegGuide, IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd
if (!RegGuide.active) {
SetTimer(RegGuideTick, 0)
return
}
if (PopupManager.IsOpen || IsMacroRunning || IsConfirming || A_IsSuspended)
return
missing := MissingRegistrations()
if (missing == "") {
Log("REG  창 등록 완료")
StopRegGuide("✅ [창 등록 완료] 메인 상담창과 소프트폰 창이 모두 등록되었습니다.")
return
}
if ((A_TickCount - RegGuide.startTick) > 300000) {
StopRegGuide("ℹ️ 창 등록 안내를 마칩니다. 필요하면 크롬 창을 클릭하고 Alt+Q를 눌러 등록하세요.")
return
}
if (missing != RegGuide.lastMissing) {
RegGuide.lastMissing := missing
Tip("📌 [창 등록] 이제 " missing " 창을 클릭하면 등록 메뉴가 열립니다. (Esc: 나중에)", 6000)
}
hwnd := WinActive("ahk_group SfBrowser")
if (!hwnd || hwnd == RegGuide.lastHwnd || hwnd == TargetChromeHwnd || hwnd == SoftphoneChromeHwnd)
return
RegGuide.lastHwnd := hwnd
ShowWindowLockMenu(hwnd)
}
#HotIf IsMacroRunning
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
*F12::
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
*F12 up:: return
#HotIf
$F1::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F1")  : ProcessFirstChromeData()
$F2::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F2")  : ProcessStep3_Salesforce()
$F3::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F3")  : ProcessStep4_SendMessage()
$F4::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F4")  : ShowHistoryMenu()
$F1 up::
$F2 up::
$F3 up::
$F4 up::
$F8 up:: return
$F12 up:: {
if (PopupManager.ActionKey == "F12")
PopupManager.ActionKey := ""
}
!q::      LockTargetChrome()
#SuspendExempt
EmergencyStopMacro(cause := "") {
global IsMacroRunning, Step3Context, Step4ClipBakAll, Step4ClipBakText, LastPasteTick, PendingRelease
global MacroName, MacroStartTick, F2Prog, StopCausePending
static stopping := false
if (stopping)
return
stopping := true
if (StopCausePending != "" && cause != StopCausePending)
cause := StopCausePending " (안내창 표시 중 " (cause != "" ? cause : "다른 중지") ")"
stopCtx := ""
try stopCtx := MacroCtxText(MacroName, (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : ""
, (MacroName != "" && MacroStartTick) ? A_TickCount - MacroStartTick : -1)
IsMacroRunning := true
if (PendingRelease != "") {
try PendingRelease.Call()
PendingRelease := ""
Log("STOP 눌린 채 끊긴 마우스 버튼·키를 뗌")
}
try BlockInput("MouseMoveOff")
Log("STOP 비상 중지 (진행 중 매크로 강제 종료 후 리로드) - 원인 " (cause != "" ? cause : "미상") " / " (stopCtx != "" ? stopCtx : "작업 이름 없음"))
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
SaveSessionState(true)
Reload()
Sleep(10000)
Log("STOP 새로고침 뒤 10초 동안 이 프로세스가 닫히지 않음 (새로고침 실패) -> 종료")
MsgBox("스크립트 새로고침에 실패했습니다.`n스크립트를 다시 실행해 주세요.", "비상 중지", "Icon! 0x40000")
ExitApp()
}
~*Esc:: {
global IsMacroRunning, IsWaitingCall, IsConfirming, StaleRecheck, RegGuide, EscHeldTick
escRepeat := (EscHeldTick != 0 && A_TickCount - EscHeldTick < 1500)
EscHeldTick := A_TickCount
if (IsConfirming)
return
if (IsMacroRunning) {
EmergencyStopMacro("Esc")
} else if (IsWaitingCall) {
if (!escRepeat)
CallWaitEsc(A_TickCount)
} else if (StaleRecheck.active) {
StopStalePhoneRecheck()
Tip("❌ [F1] 직전 고객 화면 재확인이 취소되었습니다.", 1500)
} else if (RegGuide.active) {
StopRegGuide("ℹ️ 창 등록 안내를 껐습니다. 필요하면 크롬 창을 클릭하고 Alt+Q를 눌러 등록하세요.")
}
}
~*Esc up:: {
global EscHeldTick
EscHeldTick := 0
}
$F8:: {
global IsMacroRunning, IsConfirming
if (!A_IsSuspended && (IsMacroRunning || IsConfirming))
return
if (!A_IsSuspended && PopupManager.IsOpen) {
PopupManager.HandleKey("F8")
return
}
Suspend(-1)
SetHudVisible(!A_IsSuspended)
if (A_IsSuspended)
Tip("⏸️ [자동화 일시정지] 단축키가 잠시 중단되고 HUD를 숨겼습니다.`n(다시 켜려면 F8을 누르세요)", 2500)
else
Tip("▶️ [자동화 가동] 단축키가 다시 정상 작동합니다! (HUD 표시)", 2000)
}
$F12:: {
global IsMacroRunning
if (IsMacroRunning) {
if (PopupManager.Busy && PopupManager.ActionKey == "F12" && GetKeyState("F12", "P"))
return
EmergencyStopMacro("F12")
return
}
Tip("🔄 스크립트 새로고침", 800)
Reload()
}
#SuspendExempt false
#HotIf PopupManager.IsOpen
$F5:: PopupManager.HandleKey("F5")
$F5 up:: return
$F6::  PopupFKey("F6")
$F7::  PopupFKey("F7")
$F9::  PopupFKey("F9")
$F10:: PopupFKey("F10")
$F11:: PopupFKey("F11")
$F12:: (IsMacroRunning) ? EmergencyStopMacro("F12(팝업 열림)") : PopupManager.HandleKey("F12")
$F12 up:: return
Esc:: (IsMacroRunning && !IsConfirming) ? EmergencyStopMacro("Esc(팝업 열림)") : PopupManager.Cancel()
#HotIf PopupFKey("", true)
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf
PopupFKey(k, checkUp := false, releaseUp := false) {
static pend := Map()
key := RegExReplace(A_ThisHotkey, "i)^\$|\s+up$")
if (checkUp)
return (pend.Has(key) && A_TickCount - pend[key] < 3000)
if (releaseUp) {
if pend.Has(key)
pend.Delete(key)
return
}
pend[k] := A_TickCount
PopupManager.HandleKey(k)
}
Tip(msg, ms := 2000, logMsg := "") {
global LastTip
LastTip := { msg: msg, ms: ms }
ToolTip(msg)
SetTimer(HideTip, (ms > 0) ? -ms : 0)
if (logMsg != "")
Log("TIP  " logMsg)
else if (SubStr(msg, 1, 1) != "✅")
Log("TIP  " msg)
}
HideTip() => ToolTip()
KStr(hex) {
s := ""
Loop StrLen(hex) // 4
s .= Chr(Integer("0x" SubStr(hex, A_Index * 4 - 3, 4)))
return s
}
WaitUntil(fn, timeoutMs, intervalMs := 50, minTries := 3) {
global IsMacroRunning
start := A_TickCount
Loop {
if (!IsMacroRunning)
return 0
t0 := A_TickCount
if (r := fn())
return r
if ((A_TickCount - start) >= timeoutMs && A_Index >= minTries)
return 0
Sleep(Max(intervalMs, Min(200, (A_TickCount - t0) // 3)))
}
}
WaitStableRect(scanFn, timeoutMs, &seen := false, tolPx := 2) {
global IsMacroRunning
prev := 0, found := false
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
r := WaitUntil(IsStable, timeoutMs, 60, 2)
if (!r && IsObject(prev) && IsMacroRunning) {
Sleep(60)
r := IsStable()
}
seen := found
if (!r && found && IsMacroRunning)
Log("UIA  대상 위치가 " timeoutMs "ms 안에 멈추지 않음 (마지막 위치 x" (IsObject(prev) ? prev.x : "?") " y" (IsObject(prev) ? prev.y : "?") ")")
return r
}
CanStartMacro(quiet := false) {
global IsMacroRunning, IsConfirming
if (IsMacroRunning || IsConfirming) {
if (!quiet)
Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
return false
}
return true
}
BeginMacro(name) {
global IsMacroRunning, MacroName, MacroStartTick, BgStopNote
IsMacroRunning := true
MacroName      := name
MacroStartTick := A_TickCount
BgStopNote     := ""
UIAHelper.scanCount := 0, UIAHelper.scanMsTotal := 0
UIAHelper.scanTags  := Map()
UIAHelper.nearMissDone := Map()
Log("RUN  [" name "] 시작")
LoadOptions()
}
EndMacro(result := "") {
global IsMacroRunning, MacroName, MacroStartTick, SessionDirty
if (IsMacroRunning && MacroName != "") {
try Log(RunEndLine(MacroName, result, A_TickCount - MacroStartTick, UIAHelper.scanCount, UIAHelper.scanMsTotal))
tagLine := ""
try tagLine := ScanTagSummary(UIAHelper.scanTags)
if (tagLine != "")
Log("RUN  스캔: " tagLine)
}
IsMacroRunning := false
MacroName      := ""
if (SessionDirty)
SessionDirty := false, SaveSessionState()
}
FmtMs(ms) {
return (ms >= 1000000) ? Round(ms / 1000) "초" : ms "ms"
}
RunEndLine(name, result, ms, scanN, scanMs) {
return "RUN  [" name "] " (result != "" ? result : "종료") " (" FmtMs(ms) " / 스캔 " scanN "회 " FmtMs(scanMs) ")"
}
ScanTagSummary(tags) {
list := []
for tag, st in tags {
i := list.Length + 1
while (i > 1 && list[i - 1].ms < st.ms)
i--
list.InsertAt(i, { tag: tag, n: st.n, ms: st.ms, maxLen: st.maxLen })
}
s := ""
for it in list
s .= (A_Index > 1 ? " / " : "") it.tag " " it.n "회 " FmtMs(it.ms) "(최대 " it.maxLen ")"
return s
}
MacroCtxText(name, f2cur := "", elapsedMs := -1) {
if (name == "")
return ""
return "작업 [" name "]" ((InStr(name, "F2") == 1 && f2cur != "") ? " / 단계 '" f2cur "'" : "")
. ((elapsedMs >= 0) ? " / 경과 " FmtMs(elapsedMs) : "")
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
Log(msg) {
global LogEnabled, LogDir, ScriptVersion
static f := 0, fDay := ""
if (!LogEnabled)
return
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
f.Write(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / ")) "`n")
h := f.Handle
} catch {
f := 0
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
Loop Files LogDir "\auto_*.log" {
if (A_LoopFileTimeModified < limit)
try FileDelete(A_LoopFileFullPath)
}
}
ReleaseModifiers(waitMs := 50, alwaysWait := false) {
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
Sleep(waitMs)
}
CopySelection(timeout := 0.4) {
A_Clipboard := ""
Send("^c")
if !ClipWait(timeout) {
Send("{Ctrl down}c{Ctrl up}")
if !ClipWait(0.2)
return ""
}
return Trim(A_Clipboard, " `t`r`n")
}
SafeRestoreClipboard(clipAll, clipText) {
if ((!IsObject(clipAll) || clipAll.Size == 0) && clipText == "") {
Loop 5 {
try {
A_Clipboard := ""
return true
} catch {
Sleep(40)
}
}
return false
}
if (IsObject(clipAll) && clipAll.Size > 0) {
deadline := A_TickCount + 2000
while (A_TickCount < deadline) {
try {
A_Clipboard := clipAll
return true
} catch {
Sleep(50)
}
}
}
if (clipText != "") {
deadline := A_TickCount + 2000
while (A_TickCount < deadline) {
try {
A_Clipboard := clipText
return true
} catch {
Sleep(50)
}
}
}
return false
}
RestoreClipOrWarn(clipAll, clipText, notice := "", noticeMs := 3000) {
if SafeRestoreClipboard(clipAll, clipText) {
if (notice != "")
Tip(notice, noticeMs)
return true
}
Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
Tip((notice != "" ? notice "`n" : "") "⚠️ 원래 클립보드를 되돌리지 못했습니다. 다음 붙여넣기 내용을 확인해주세요.", Max(noticeMs, 3000))
return false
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
PasteAndConfirm(text, minWaitMs := 350, preRead := true, fastMinMs := 0) {
global LastPasteTick, IsMacroRunning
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
isChrome := false
try isChrome := IsBrowserExe(WinGetProcessName("A"))
before := 0
preOk := false, preV := ""
if (isChrome && probe != "" && preRead) {
n := "", v := ""
if UIAHelper.GetFocused(&n, &v)
before := ProbeCount(v), preOk := true, preV := v
}
waitMs := PasteMinWait(preOk, minWaitMs, fastMinMs)
Send("^v"), LastPasteTick := A_TickCount
pasteTick := A_TickCount
Sleep(waitMs)
if (!isChrome || probe == "")
return -1
t0 := A_TickCount, readOnce := false
Loop {
n := "", v := ""
if UIAHelper.GetFocused(&n, &v) {
readOnce := true
if ((c := ProbeCount(v)) > before || (preOk && c >= 1 && v !== preV))
return 1
} else if (!readOnce) {
rem := minWaitMs - (A_TickCount - pasteTick)
if (preOk && rem > 0) {
Sleep(rem)
continue
}
if (rem > 0)
Sleep(rem)
return -1
}
if (!IsMacroRunning || ((A_TickCount - t0) >= 2000 && A_Index >= 3))
break
Sleep(100)
}
Sleep(700)
Log("PASTE 붙여넣기 반영 확인 안 됨 (" StrLen(text) "자, 확인 " (A_TickCount - t0) "ms)")
return 0
}
PasteMinWait(preOk, minWaitMs, fastMinMs) {
if (preOk && fastMinMs > 0)
return Min(fastMinMs, minWaitMs)
return minWaitMs
}
FocusIsOtherEdit(want, &ctOut := 0) {
n := "", v := "", ct := 0
r := (UIAHelper.GetFocused(&n, &v, false, &ct) && ct == 50004 && n != "" && n != want)
ctOut := ct
return r
}
LogSearchFocusKind(tag, ct) {
if (ct == 50004)
return
Log(tag " Search 칸 클릭 뒤 포커스가 편집칸 아님 (" (ct ? "종류 " ct : "포커스 읽기 실패") ") -> 그대로 진행 (측정용)")
}
IsValidContractNo(no) {
global ContractNoPattern, DummyContractNo, CurrentPhoneNumber
no := Trim(no)
return (no != "" && no != DummyContractNo && no != CurrentPhoneNumber && RegExMatch(no, ContractNoPattern))
}
GetWorkNotepadHwnd() {
global WorkFileName, WorkFileNameNoExt
titleRx := "^[*●]?\s*(?:\Q" WorkFileName "\E|\Q" WorkFileNameNoExt "\E)\s+-\s+(?:Windows\s+)?(?:메모장|Notepad)$"
for hwnd in WinGetList("ahk_exe notepad.exe") {
try {
if RegExMatch(WinGetTitle("ahk_id " hwnd), titleRx)
return hwnd
}
}
return 0
}
SelectWorkNotepadTab() {
global WorkFileName, WorkFileNameNoExt
if !UIAHelper.Init()
return 0
nameRx := "^[*●•]?\s*(?:\Q" WorkFileName "\E(?:$|\.\s|[\s,:;•●*(\-])|\Q" WorkFileNameNoExt "\E(?:$|\.\s))"
cond := UIAHelper.CondCT(50019)
selected := false
for hwnd in WinGetList("ahk_exe notepad.exe") {
rootEl := 0, arr := 0, len := 0
try ComCall(6, UIAHelper.uia, "Ptr", hwnd, "Ptr*", &rootEl)
if (!rootEl)
continue
try ComCall(6, rootEl, "Int", 4, "Ptr", cond ? cond : UIAHelper.trueCond, "Ptr*", &arr)
ObjRelease(rootEl)
if (!arr)
continue
try ComCall(3, arr, "Int*", &len)
Loop len {
el := 0
try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
if (!selected && UIAHelper.GetControlType(el) == 50019 && RegExMatch(Trim(UIAHelper.GetName(el)), nameRx)) {
pat := 0
try ComCall(16, el, "Int", 10010, "Ptr*", &pat)
if (pat) {
try {
ComCall(3, pat)
selected := true
}
ObjRelease(pat)
}
}
ObjRelease(el)
}
ObjRelease(arr)
if (selected)
break
}
if (!selected)
return 0
t0 := A_TickCount
while ((A_TickCount - t0) < 1500) {
if (h := GetWorkNotepadHwnd())
return h
Sleep(50)
}
Log("NOTE 업무.txt 탭을 선택했지만 메모장 제목이 바뀌지 않음 -> 기존처럼 파일 열기")
return 0
}
GetWorkText() {
global WorkFilePath
if (hwnd := GetWorkNotepadHwnd()) {
for ctrl in NoteBodyIds(NoteEditCtl(hwnd)) {
try {
t := ControlGetText(ctrl, "ahk_id " hwnd)
if (t != "")
return t
}
}
}
try return ReadTextAuto(WorkFilePath)
return ""
}
ReadTextAuto(path, &enc := "") {
enc := "UTF-8"
buf := FileRead(path, "RAW")
n := buf.Size
if (n == 0)
return ""
if (n >= 3 && NumGet(buf, 0, "UShort") = 0xBBEF && NumGet(buf, 2, "UChar") = 0xBF) {
enc := "UTF-8 BOM"
return (n > 3) ? StrGet(buf.Ptr + 3, n - 3, "UTF-8") : ""
}
if (n >= 2 && NumGet(buf, 0, "UShort") = 0xFEFF) {
enc := "UTF-16"
return (n > 2) ? StrGet(buf.Ptr + 2, (n - 2) // 2, "UTF-16") : ""
}
if !DllCall("MultiByteToWideChar", "UInt", 65001, "UInt", 8, "Ptr", buf, "Int", n, "Ptr", 0, "Int", 0) {
enc := "CP949"
return StrGet(buf, n, "CP949")
}
return StrGet(buf, n, "UTF-8")
}
ExtractCurrentWorkBlock(text, phone) {
if (text == "" || phone == "")
return ""
if !(startPos := InStr(text, phone))
return ""
nl := InStr(text, "`n", , startPos)
if (!nl)
return SubStr(text, startPos)
if RegExMatch(text, "m)^0\d{8,10}(?=\s|$)", &mNext, nl + 1)
return SubStr(text, startPos, mNext.Pos - startPos)
return SubStr(text, startPos)
}
IsBrowserExe(name) => (name = "chrome.exe")
ActivateWin(hwnd, timeout := 1.5) {
if (!hwnd || !WinExist("ahk_id " hwnd))
return false
if WinActive("ahk_id " hwnd)
return true
try {
if (WinGetMinMax("ahk_id " hwnd) == -1)
WinRestore("ahk_id " hwnd)
WinActivate("ahk_id " hwnd)
if WinWaitActive("ahk_id " hwnd, , timeout)
return true
Log("WIN  창 활성화 지연 -> 1회 재시도")
WinActivate("ahk_id " hwnd)
return WinWaitActive("ahk_id " hwnd, , timeout) ? true : false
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
class ScreenRef {
static WinW    := 1936
static WinH    := 1048
}
WinDpi(hwnd) {
dpi := 0
try dpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
return dpi ? dpi : A_ScreenDPI
}
SnapScale(s) => (Abs(s - 1) < 0.05) ? 1.0 : Round(s, 3)
CheckClickEnv(hwnd) {
dpi := WinDpi(hwnd)
if (dpi != A_ScreenDPI) {
Log("ENV  크롬 모니터 DPI " dpi " / 시스템 DPI " A_ScreenDPI " -> 중단")
return "크롬 창이 있는 모니터 배율(" Round(dpi / 96 * 100) "%)이 주 모니터 배율(" Round(A_ScreenDPI / 96 * 100) "%)과 달라 클릭 위치가 어긋날 수 있습니다.`n"
. "크롬 창을 주 모니터로 옮기거나 두 모니터 배율을 같게 맞춰 주세요. (배율을 바꿨다면 로그아웃 후 다시 로그인)"
}
s := UIAHelper.ScaleOf(hwnd)
if (s < 0.75 || s > 2.0) {
Log("ENV  웹 화면 배율 " s " -> 지원 범위 밖, 중단")
return "웹 화면 배율이 " Round(s * 100) "%로 지원 범위(75~200%)를 벗어났습니다.`n"
. "디스플레이 배율과 크롬 확대(Ctrl+0 = 100%)를 확인한 뒤 다시 실행해 주세요."
}
return ""
}
SafeClick(x, y, holdMs := 85, postWait := 120, target := 0) {
global IsMacroRunning
if (!IsMacroRunning || (x == 0 && y == 0))
return false
activeBefore := WinActive("A")
isBrowser := false
try isBrowser := IsBrowserExe(WinGetProcessName("ahk_id " activeBefore))
if (!isBrowser) {
StopForFocusLost(activeBefore, true)
return false
}
hudHidden := HideHudIfCovers(x, y)
pid := 0
try pid := WinGetPID("ahk_id " activeBefore)
why := "", via := "", gone := false, t0 := A_TickCount
if (IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref)) {
how := UIAHelper.ClickElement(target.ref.p, x, y, &why, &via, &gone)
if (how == "" && gone && IsMacroRunning && (fresh := UIAHelper.RefindSame(activeBefore, target))) {
how := UIAHelper.ClickElement(fresh.ref.p, x, y, &why, &via)
via .= " 다시 찾음"
}
} else
how := UIAHelper.ClickAt(x, y, pid, activeBefore, &why, &via)
ShowHudAgain(&hudHidden)
if (how == "") {
if (IsMacroRunning)
StopForBgClickFail(x, y, activeBefore, why)
return false
}
Log("CLICK 백그라운드 " how " (" via " " (A_TickCount - t0) "ms)")
Sleep(postWait)
if (activeBefore && IsMacroRunning && !WinActive("ahk_id " activeBefore)) {
StopForFocusLost(WinActive("A"))
return false
}
return true
}
HideHudIfCovers(x, y) {
global HudGui
if !IsObject(HudGui)
return false
try {
if !DllCall("IsWindowVisible", "Ptr", HudGui.Hwnd)
return false
WinGetPos(&hx, &hy, &hw, &hh, "ahk_id " HudGui.Hwnd)
if (x >= hx - 2 && x < hx + hw + 2 && y >= hy - 2 && y < hy + hh + 2) {
HudGui.Hide()
return true
}
}
return false
}
ShowHudAgain(&hudHidden) {
global HudGui
if (hudHidden && IsObject(HudGui))
try HudGui.Show("NoActivate")
hudHidden := false
}
StopForBgClickFail(x, y, hwnd, why) {
global MacroName, F2Prog, BgStopNote, StopCausePending
wx := 0, wy := 0
try WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
stage := MacroName
if (InStr(MacroName, "F2") == 1 && IsObject(F2Prog) && F2Prog.HasOwnProp("cur") && F2Prog.cur != "")
stage .= " / " F2Prog.cur
done := ""
if (InStr(MacroName, "F2") == 1 && IsObject(F2Prog)) {
saved := false
for d in F2Prog.done
if InStr(d, "저장 클릭")
saved := true
done := "`n`n" F2ProgText() (saved ? "`n⚠️ 서랍 [저장] 단추는 이미 눌렀습니다. 다시 저장하지 마세요. (추천 창이 뜨면 F2로 추천 메뉴를 열 수 있습니다)" : "")
} else if (BgStopNote != "")
done := "`n`nℹ️ " BgStopNote
Log("STOP 백그라운드 클릭 못 함: " stage " / 창 기준 " (x - wx) "," (y - wy) " / " why (done != "" ? " / " StrReplace(Trim(done, "`n"), "`n", " / ") : ""))
ToolTip()
stopCause := "백그라운드 클릭 실패"
StopCausePending := stopCause
MsgBox("⚠️ 백그라운드 클릭(마우스를 움직이지 않는 클릭)을 하지 못해 작업을 멈췄습니다.`n`n"
. "작업: " stage "`n위치: 크롬 창 기준 " (x - wx) ", " (y - wy) "`n이유: " why done "`n`n"
. "이 안내 내용을 알려 주시면 그 단계를 고치겠습니다. 남은 부분은 직접 진행해 주세요.`n(확인을 누르면 스크립트가 다시 시작됩니다)", "백그라운드 클릭 확인", "Icon! 0x40000")
EmergencyStopMacro(stopCause)
}
StopForFocusLost(nowHwnd, beforeClick := false) {
global StopCausePending
info := "알 수 없음"
try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
Log("STOP " (beforeClick ? "클릭 전 앞 창이 크롬이 아님(" : "클릭 뒤 다른 창(") info ")" (beforeClick ? " - 중지" : "이 앞으로 나와 중지"))
ToolTip()
stopCause := beforeClick ? "포커스 잃음(클릭 전)" : "포커스 잃음(클릭 뒤)"
StopCausePending := stopCause
MsgBox("⚠️ " (beforeClick ? "누르기 전에 작업 창이 아닌 다른 창(" info ")이 앞에 있어" : "클릭한 뒤 다른 창(" info ")이 앞으로 나와") " 작업을 멈췄습니다.`n"
. (beforeClick ? "(진행 중 다른 창을 누르면 이어지는 입력이 그 창에 들어갈 수 있음)" : "(다른 창이 클릭 위치를 가렸거나 포커스를 가져감)") "`n`n"
. "그 창을 옮기거나 닫은 뒤 다시 실행해 주세요.`n(확인을 누르면 스크립트가 다시 시작됩니다)", "작업 창 포커스 잃음", "Icon! 0x40000")
EmergencyStopMacro(stopCause)
}
class UIAHelper {
static uia      := 0
static trueCond := 0
static cacheReq := 0
static WokenMap := Map()
static conds    := Map()
static filterOK := -1
static scanCount := 0, scanMsTotal := 0
static scanTags := Map()
static lastLen    := -1
static lastHwnd   := 0
static lastScanOk := false
static treeMixed  := false
static treeScrolled := false
static treeClippedBelow := false
static lastReserveOk := true
static softStatusCnt := ""
static recModalSeen := false
static rawWalker  := 0
static ScaleOf(hwnd) => SnapScale(WinDpi(hwnd) / 96)
static Geo(hwnd) {
r := GetWinRect(hwnd)
return { left: r[1], top: r[2], right: r[3], bottom: r[4], s: this.ScaleOf(hwnd) }
}
static Init() {
if (this.uia)
return true
try {
this.uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
cond := 0
ComCall(21, this.uia, "Ptr*", &cond)
this.trueCond := cond
} catch {
this.uia := 0
return false
}
try {
u2 := ComObjQuery(this.uia, "{34723AFF-0C9D-49D0-9896-7AB52DF8CD8A}")
ComCall(61, u2, "UInt", 3000)
ComCall(63, u2, "UInt", 5000)
Log("UIA  호출 시간 한도 설정 (연결 3초 / 요청 5초)")
} catch {
Log("UIA  호출 시간 한도 미지원 (기본값 유지)")
}
try {
cr := 0
ComCall(20, this.uia, "Ptr*", &cr)
for pid in [30005, 30003, 30012, 30022, 30001]
ComCall(3, cr, "Int", pid)
this.cacheReq := cr
} catch {
this.cacheReq := 0
}
this.filterOK := this.CondSelfTest()
Log("UIA  조건 필터 스캔 " (this.filterOK ? "사용" : "미사용 (전체 스캔 유지)"))
return true
}
static MakePropCond(pid, v) {
c := 0
if (A_PtrSize = 8)
ComCall(23, this.uia, "Int", pid, "Ptr", v, "Ptr*", &c)
else
ComCall(23, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Ptr*", &c)
return c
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
ObjRelease(cond), ObjRelease(c), cond := o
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
cond := 0, c := 0
bstr := DllCall("oleaut32\SysAllocString", "WStr", "", "Ptr")
try {
v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)
c := this.MakePropCond(30005, v)
ComCall(31, this.uia, "Ptr", c, "Ptr*", &cond)
} catch {
cond := 0
}
if (c)
ObjRelease(c)
DllCall("oleaut32\SysFreeString", "Ptr", bstr)
return this.conds["name"] := cond
}
static HasMatch(el, scope, cond) {
found := 0
if (el && cond)
try ComCall(5, el, "Int", scope, "Ptr", cond, "Ptr*", &found)
if (found)
ObjRelease(found)
return found ? true : false
}
static CondSelfTest() {
ok := false, root := 0
try {
ComCall(5, this.uia, "Ptr*", &root)
ok := this.HasMatch(root, 1, this.CondCT(50033, 50032))
&& !this.HasMatch(root, 1, this.CondCT(50000))
&& this.CondNameNotEmpty()
}
if (root)
ObjRelease(root)
return ok ? true : false
}
static FindAllElements(rootEl, cond := 0) {
c := cond ? cond : this.trueCond
arr := 0
if (this.cacheReq)
try ComCall(8, rootEl, "Int", 4, "Ptr", c, "Ptr", this.cacheReq, "Ptr*", &arr)
if (!arr)
try ComCall(6, rootEl, "Int", 4, "Ptr", c, "Ptr*", &arr)
return arr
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
static GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond := 0, tag := "") {
global IsMacroRunning
rootEl := 0, arr := 0, len := 0
this.lastLen := -1
this.lastHwnd := chromeHwnd
if (tag == "")
tag := "기타"
if !this.Init()
return false
if (this.filterOK != true)
cond := 0
callStart := A_TickCount
ok := this.GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond, tag)
this.lastHwnd := chromeHwnd
callMs := A_TickCount - callStart
this.scanCount++, this.scanMsTotal += callMs
if (IsMacroRunning)
this.AddScanTag(tag, callMs, len)
return ok
}
static AddScanTag(tag, ms, n) {
tags := this.scanTags
if !tags.Has(tag)
tags[tag] := { n: 0, ms: 0, maxLen: 0 }
st := tags[tag]
st.n += 1, st.ms += ms
if (n > st.maxLen)
st.maxLen := n
}
static nearMissDone := Map()
static LogNearMiss(hwnd, label, cts, hints) {
global IsMacroRunning
if (!IsMacroRunning || !hwnd)
return
rootEl := 0, arr := 0, len := 0
try {
done := this.nearMissDone
if done.Has(label)
return
done[label] := true
if (this.lastLen < 0 && this.lastHwnd == hwnd) {
Log("MISS " label " 진단 생략 (화면 읽기 실패)")
return
}
hintText := "", ctText := ""
for h in hints
hintText .= (A_Index > 1 ? "·" : "") "'" h "'"
want := Map()
for t in cts {
if (t != 50020)
want[t] := true
ctText .= (A_Index > 1 ? "·" : "") t
}
if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(cts*), "진단") {
Log("MISS " label " 후보 " ((this.lastLen == 0) ? "없음 (종류 " ctText " 요소가 하나도 없음)" : "확인 못 함 (화면 스캔 실패)"))
return
}
wx := 0, wy := 0
try {
WinGetPos(&px, &py, , , "ahk_id " hwnd)
wx := px, wy := py
}
found := [], more := 0, offN := 0
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if want.Has(ct) {
name := Trim(this.GetName(el))
hit := false
for h in hints {
if InStr(name, h) {
hit := true
break
}
}
if (hit && !InStr(name, "콜센터") && !InStr(name, "고객님")) {
if this.GetIsOffscreen(el)
offN++
else if (found.Length >= 6)
more++
else {
rc := this.GetRect(el)
name := MaskDigits(name)
short := (StrLen(name) > 24) ? SubStr(name, 1, 24) "…" : name
found.Push('"' short '"(' ct ", " rc.w "x" rc.h ", 창 기준 " (rc.cx - wx) "," (rc.cy - wy) ")")
}
}
}
ObjRelease(el)
}
list := ""
for f in found
list .= (A_Index > 1 ? " / " : "") f
Log("MISS " label " 후보" (found.Length ? ": " list (more ? " / 외 " more "개" : "") : " 없음")
. " (단서 " hintText " / 종류 " ctText " 요소 " len "개" (offN ? " / 화면 밖 같은 단서 " offN "개" : "") ")")
} catch {
Log("MISS " label " 후보 기록 중 오류 (건너뜀)")
} finally {
if (arr)
ObjRelease(arr)
if (rootEl)
ObjRelease(rootEl)
}
}
static TopReadMap := Map()
static TreeFilled(el, n, cond) => (n >= 5) || (cond && this.HasMatch(el, 4, this.CondCT(50000)))
static TopDocOf(topHwnd) {
tEl := 0, doc := 0, arr := 0, n := 0
try ComCall(6, this.uia, "Ptr", topHwnd, "Ptr*", &tEl)
if (!tEl)
return 0
try {
docCond := this.CondCT(50030)
if (docCond) {
try ComCall(5, tEl, "Int", 4, "Ptr", docCond, "Ptr*", &doc)
if (doc) {
rc := this.GetRect(doc), wr := GetWinRect(topHwnd)
if (this.GetIsOffscreen(doc) || rc.w * rc.h * 2 < (wr[3] - wr[1]) * (wr[4] - wr[2]))
ObjRelease(doc), doc := 0
}
}
if (!doc) {
best := 0
arr := this.FindAllElements(tEl, docCond)
if (arr)
ComCall(3, arr, "Int*", &n)
Loop n {
e := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
if (!e)
continue
if (this.GetControlType(e) == 50030 && !this.GetIsOffscreen(e)) {
r := this.GetRect(e)
if (r.w * r.h > best) {
if (doc)
ObjRelease(doc)
doc := e, e := 0, best := r.w * r.h
}
}
if (e)
ObjRelease(e)
}
}
} catch {
if (doc)
ObjRelease(doc), doc := 0
}
if (arr)
ObjRelease(arr)
ObjRelease(tEl)
return doc
}
static UseTopDoc(topHwnd, cond, &rootEl, &arr, &len) {
doc := this.TopDocOf(topHwnd)
if (!doc)
return false
dArr := this.FindAllElements(doc, cond), dLen := 0
if (dArr)
try ComCall(3, dArr, "Int*", &dLen)
if (!dArr || !this.TreeFilled(doc, dLen, cond)) {
if (dArr)
ObjRelease(dArr)
ObjRelease(doc)
return false
}
if (arr)
ObjRelease(arr)
if (rootEl)
ObjRelease(rootEl)
rootEl := doc, arr := dArr, len := dLen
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
static GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond, tag := "기타") {
this.lastLen := -1
targetHwnd := this.WakeChromeAccessibility(chromeHwnd)
if (!targetHwnd)
return false
rootHwnd := targetHwnd
try ComCall(6, this.uia, "Ptr", targetHwnd, "Ptr*", &rootEl)
if (!rootEl && targetHwnd != chromeHwnd) {
try ComCall(6, this.uia, "Ptr", chromeHwnd, "Ptr*", &rootEl)
rootHwnd := chromeHwnd
}
if (!rootEl)
return false
scanStart := A_TickCount
arr := this.FindAllElements(rootEl, cond)
if (!arr && cond) {
cond := 0
arr := this.FindAllElements(rootEl)
}
if (!arr) {
ObjRelease(rootEl), rootEl := 0
return false
}
try ComCall(3, arr, "Int*", &len)
emptyTree := !this.TreeFilled(rootEl, len, cond)
if (emptyTree) {
topHwnd := this.TopOf(chromeHwnd)
docOk := (rootHwnd != topHwnd)
remembered := docOk && this.TopReadMap.Has(topHwnd)
adopted := remembered && this.UseTopDoc(topHwnd, cond, &rootEl, &arr, &len)
if (!adopted) {
ObjRelease(arr), arr := 0
this.WakeChromeAccessibility(chromeHwnd, true)
Sleep(120)
scanStart := A_TickCount
arr := this.FindAllElements(rootEl, cond)
if (arr)
try ComCall(3, arr, "Int*", &len)
if (arr && this.TreeFilled(rootEl, len, cond)) {
emptyTree := false
if (remembered)
this.ForgetTopDoc(topHwnd, tag, len)
} else if (docOk) {
renderLen := arr ? len : 0
adopted := this.UseTopDoc(topHwnd, cond, &rootEl, &arr, &len)
if (adopted && !this.TopReadMap.Has(topHwnd)) {
this.TopReadMap[topHwnd] := true
Log("UIA  렌더 창이 비어 웹 문서에서 읽음 (" tag ": 렌더 창 " renderLen "개 -> 최상위 창의 웹 문서 " len "개"
. " / 렌더 창이 빈 동안은 깨우기·대기 없이 웹 문서에서 읽고, 다시 차면 돌아감)")
}
}
}
if (adopted)
emptyTree := false
} else if (this.TopReadMap.Count) {
topHwnd := this.TopOf(chromeHwnd)
if (rootHwnd != topHwnd && this.TopReadMap.Has(topHwnd))
this.ForgetTopDoc(topHwnd, tag, len)
}
scanMs := A_TickCount - scanStart
if (scanMs >= 300)
Log("UIA  느린 화면 스캔 (" tag "): 요소 " len "개 / " scanMs "ms" (this.cacheReq ? " (캐시)" : " (실시간)") (cond ? " 필터" : ""))
this.lastLen := (arr && !(emptyTree && len == 0)) ? len : -1
if (!arr || len <= 0) {
if (arr)
ObjRelease(arr), arr := 0
ObjRelease(rootEl), rootEl := 0
return false
}
return true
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
return { x: left, y: top, w: w, h: h, cx: left + (w // 2), cy: top + (h // 2), ref: this.ElRef(el, this.GetControlType(el)) }
}
class ElRef {
__New(p, ct := 0) {
this.p := p, this.ct := ct
ObjAddRef(p)
}
__Delete() {
if (this.p)
ObjRelease(this.p)
}
}
static GetToggleState(el) {
if (!el)
return -1
pat := 0
try ComCall(16, el, "Int", 10015, "Ptr*", &pat)
if (!pat)
return -1
state := -1
try ComCall(4, pat, "Int*", &state)
ObjRelease(pat)
return state
}
static GetIsOffscreen(el) {
if (!el)
return true
return this.ReadInt(el, 70, 38, 0) ? true : false
}
static GetIsSelected(el) {
if (!el)
return -1
pat := 0
try ComCall(16, el, "Int", 10010, "Ptr*", &pat)
if (!pat)
return -1
sel := -1
try ComCall(6, pat, "Int*", &sel)
ObjRelease(pat)
return sel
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
aria := this.GetBStrProp(el, 46)
if RegExMatch(aria, "i)(^|;)\s*(selected|checked)=true")
return 1
if (s == 0 || t == 0 || RegExMatch(aria, "i)(^|;)\s*(selected|checked)=false"))
return 0
return -1
}
static GetValue(el, &hasPat := false) {
hasPat := false
if (!el)
return ""
pat := 0
try ComCall(16, el, "Int", 10002, "Ptr*", &pat)
if (!pat)
return ""
hasPat := true
bstr := 0
try ComCall(4, pat, "Ptr*", &bstr)
ObjRelease(pat)
return this.TakeBStr(bstr)
}
static GetExpandState(el, &p := -1, &a := -1) {
p := -1, a := -1
if (!el)
return -1
pat := 0
try ComCall(16, el, "Int", 10005, "Ptr*", &pat)
if (pat) {
st := -1
try ComCall(5, pat, "Int*", &st)
ObjRelease(pat)
p := (st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1
}
aria := this.GetBStrProp(el, 46)
a := RegExMatch(aria, "i)(^|;)\s*expanded=true") ? 1 : RegExMatch(aria, "i)(^|;)\s*expanded=false") ? 0 : -1
if ((p == 1 && a == 0) || (p == 0 && a == 1))
return -1
return (p == 1 || a == 1) ? 1 : (p == 0 || a == 0) ? 0 : -1
}
static GetFocused(&name, &value, wantValue := true, &ct := 0) {
name := "", value := "", ct := 0
if !this.Init()
return false
el := 0
try ComCall(8, this.uia, "Ptr*", &el)
if (!el)
return false
name := Trim(this.GetBStrProp(el, 23)), ok := true
try ComCall(21, el, "Int*", &ct)
if (wantValue)
value := this.GetValue(el, &ok)
ObjRelease(el)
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
static Toggle(el) {
if (!el)
return false
pat := 0
try ComCall(16, el, "Int", 10015, "Ptr*", &pat)
if (!pat)
return false
ok := false
try {
ComCall(3, pat)
ok := true
}
ObjRelease(pat)
return ok
}
static Invoke(el) {
if (!el)
return false
pat := 0
try ComCall(16, el, "Int", 10000, "Ptr*", &pat)
if (pat) {
ok := false
try {
ComCall(3, pat)
ok := true
}
ObjRelease(pat)
if (ok)
return true
}
leg := 0
try ComCall(16, el, "Int", 10018, "Ptr*", &leg)
if (leg) {
ok := false
try {
ComCall(4, leg)
ok := true
}
ObjRelease(leg)
if (ok)
return true
}
return false
}
static IsSoftphoneInCall(softHwnd, &status := "") {
status := ""
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "통화확인") {
this.softStatusCnt := (this.lastLen == 0) ? "이름 있는 요소 없음" : "스캔 실패"
return (this.lastLen == 0) ? 0 : -1
}
inCall := 0, waitN := 0, afterN := 0, softMark := false
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
name := this.GetName(el)
if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
inCall := 1
ObjRelease(el)
break
}
if (!softMark && (InStr(name, "업무예약") || InStr(name, "콜대기")))
softMark := true
if (StrLen(name) <= 10) {
st := Trim(StrReplace(name, Chr(0xA0), " "), " `t`r`n")
if ((st == "대기" || st == "후처리") && this.GetControlType(el) == 50020 && !this.GetIsOffscreen(el))
(st == "대기") ? waitN++ : afterN++
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
this.softStatusCnt := "대기 " waitN "개 / 후처리 " afterN "개 / 소프트폰 표지 " (softMark ? "있음" : "없음")
if (!inCall && softMark)
status := (waitN && !afterN) ? "대기" : (afterN && !waitN) ? "후처리" : ""
return inCall
}
static SoftphoneReserveAndCallWait(softHwnd) {
this.lastReserveOk := true
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "소프트폰")
return false
reserveChkEl := 0
reserveTxtEl := 0
waitBtnEl    := 0
inCall       := false
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
name := this.GetName(el)
if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
inCall := true
ObjRelease(el)
break
}
ct   := this.GetControlType(el)
if InStr(name, "업무예약") {
if (ct == 50002 && !reserveChkEl) {
reserveChkEl := el, el := 0
} else if (ct == 50020 && !reserveTxtEl) {
reserveTxtEl := el, el := 0
}
} else if (!waitBtnEl && InStr(name, "콜대기") && ct == 50000) {
waitBtnEl := el, el := 0
}
if (el)
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
if (inCall) {
for e in [reserveChkEl, reserveTxtEl, waitBtnEl]
if (e)
ObjRelease(e)
return 2
}
if (!reserveChkEl && !reserveTxtEl && !waitBtnEl)
return false
if (reserveChkEl) {
tState := this.GetToggleState(reserveChkEl)
if (tState == -1) {
Sleep(200)
tState := this.GetToggleState(reserveChkEl)
}
if (tState == 0) {
if !this.Toggle(reserveChkEl)
this.Invoke(reserveChkEl)
t0 := A_TickCount
while ((st := this.GetToggleState(reserveChkEl)) != 1 && (A_TickCount - t0) < 1500)
Sleep(100)
if (st == 0 && reserveTxtEl) {
Log("SOFT 업무예약 체크 반영 확인 안 됨 (1.5초) -> 라벨로 1회 재시도")
this.Invoke(reserveTxtEl)
Sleep(300)
t0 := A_TickCount
while ((st := this.GetToggleState(reserveChkEl)) != 1 && (A_TickCount - t0) < 1000)
Sleep(100)
Sleep(200)
st := this.GetToggleState(reserveChkEl)
}
this.lastReserveOk := (st == 1)
if (st != 1)
Log("SOFT 업무예약 체크 최종 확인 안 됨 (상태 " st ")" (st == -1 ? " - 판정 불가라 라벨 누르지 않음" : ""))
} else if (tState != 1) {
this.lastReserveOk := false
Log("SOFT 업무예약 체크 상태 " tState " -> 누르지 않음")
}
ObjRelease(reserveChkEl)
} else if (reserveTxtEl) {
this.Invoke(reserveTxtEl)
Sleep(80)
this.lastReserveOk := false
Log("SOFT 업무예약 체크박스 없음 -> 라벨만 실행 (상태 확인 불가)")
} else {
this.lastReserveOk := false
Log("SOFT 업무예약 요소 미발견 (콜대기만 실행)")
}
if (reserveTxtEl)
ObjRelease(reserveTxtEl)
waitOk := false
if (waitBtnEl) {
waitOk := this.Invoke(waitBtnEl)
ObjRelease(waitBtnEl)
}
return waitOk ? 1 : -1
}
static IsArsVerifiedText(txt) {
if !(InStr(txt, "ARS") && InStr(txt, "확인된"))
return false
norm := RegExReplace(txt, "[\s\p{P}\p{S}]")
return RegExMatch(norm, "i)^(?:.{1,20}고객님안녕하세요)?ARS를통해이름및전화번호가확인된고객(?:입니다)?$") ? true : false
}
static ExtractCustomerInfo(chromeHwnd) {
res := { phone: "", name: "", ars: "", arsSeen: false, phoneFromOff: false, verified: false, verifiedOffOnly: false, arsNameY: false }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "F1정보")
return res
fallbackName := ""
off := { phone: "", name: "", ars: "", arsSeen: false, verified: false }
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
txt := Trim(StrReplace(this.GetName(el), Chr(0xA0), " "), " `t`r`n")
if (txt != "") {
if (res.phone == "" && InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP)) {
if !this.GetIsOffscreen(el)
res.phone := RegExReplace(mP[1], "\D", "")
else if (off.phone == "")
off.phone := RegExReplace(mP[1], "\D", "")
}
if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*([^\s\r\n:：]+)", &mA)) {
if !this.GetIsOffscreen(el)
res.ars := Trim(mA[1])
else if (off.ars == "")
off.ars := Trim(mA[1])
} else if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*$")) {
if !this.GetIsOffscreen(el)
res.arsSeen := true
else
off.arsSeen := true
}
if (!res.verified && this.IsArsVerifiedText(txt)) {
if !this.GetIsOffscreen(el)
res.verified := true
else
off.verified := true
}
if (!res.arsNameY && InStr(txt, "일치") && RegExMatch(txt, "ARS\s*이름\s*일치\s*여부[^:：]*[:：]\s*(\S*)", &mM)
&& StrUpper(mM[1]) == "Y" && !this.GetIsOffscreen(el))
res.arsNameY := true
if (res.name == "" && InStr(txt, "고객님") && this.GetControlType(el) == 50020) {
cand := ""
if RegExMatch(txt, "^([^\s\r\n,*]+)\s+고객님(?:\s*안녕하세요)?$", &mN)
cand := Trim(mN[1])
else if (InStr(txt, "안녕하세요") && RegExMatch(txt, "([^\s\r\n,*]+)\s*고객님\s*안녕하세요", &mN2))
cand := Trim(mN2[1])
if (cand != "") {
if !this.GetIsOffscreen(el)
res.name := cand
else if (off.name == "")
off.name := cand
}
}
if (fallbackName == "" && InStr(txt, "콜센터")) {
if (InStr(txt, "콜센터-") && RegExMatch(txt, "콜센터-([^\s|/]+)", &mTab)) {
if (this.GetControlType(el) == 50019 && this.GetSelectedState(el) == 1)
fallbackName := Trim(mTab[1])
} else if (InStr(txt, "콜센터 |") && RegExMatch(txt, "콜센터\s*\|\s*([^\s|]+)", &mTitleItem)) {
if !this.GetIsOffscreen(el)
fallbackName := Trim(mTitleItem[1])
}
}
if (res.phone != "" && (res.ars != "" || res.arsSeen) && res.name != "" && res.verified) {
ObjRelease(el)
break
}
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
phoneFromOff := (res.phone == "" && off.phone != "")
res.phoneFromOff := phoneFromOff
if (phoneFromOff)
res.phone := off.phone
if (res.ars == "" && phoneFromOff)
res.ars := off.ars
if (res.ars == "" && !res.arsSeen && phoneFromOff)
res.arsSeen := off.arsSeen
res.verifiedOffOnly := (!res.verified && off.verified)
if (res.name == "" && fallbackName != "")
res.name := fallbackName
if (res.name == "") {
try {
winTitle := WinGetTitle("ahk_id " chromeHwnd)
if RegExMatch(winTitle, "콜센터-([^\s|]+)", &mT)
res.name := Trim(mT[1])
}
}
if (res.name == "" && phoneFromOff)
res.name := off.name
return res
}
static ScanCsmsPhoneSearch(chromeHwnd) {
res := { tab: 0, tabSel: -1, input: 0, button: 0, count: 0, dx: 0, combo: 0, comboVal: "", comboN: 0, opener: 0 }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50000, 50019, 50003), "CSMS")
return res
inputs := [], buttons := [], tabEl := 0, combos := [], openers := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
keep := false
ct := this.GetControlType(el)
if (ct == 50004 || ct == 50000 || ct == 50019 || ct == 50003) {
name := Trim(this.GetName(el))
if ((ct == 50004 && name == "입력하세요.") || (ct == 50000 && name == "조회") || (ct == 50019 && name == "고객 통합 관리")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)) {
if (ct == 50004)
inputs.Push(rc)
else if (ct == 50000)
buttons.Push(rc)
else if (!res.tab || rc.cy > res.tab.cy) {
if (tabEl)
ObjRelease(tabEl)
res.tab := rc, tabEl := el, keep := true
}
}
} else if ((ct == 50003 && InStr(this.GetClassName(el), "MuiAutocomplete-input"))
|| (ct == 50000 && (name == "Open" || name == "열기"
|| (InStr(cls0 := this.GetClassName(el), "MuiAutocomplete-popupIndicator") && !InStr(cls0, "popupIndicatorOpen") && name != "Close" && name != "닫기")))) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)) {
if (ct == 50003)
combos.Push(rc)
else
openers.Push(rc)
}
}
}
if (!keep)
ObjRelease(el)
}
if (tabEl) {
res.tabSel := this.GetSelectedState(tabEl)
ObjRelease(tabEl)
}
ObjRelease(arr)
ObjRelease(rootEl)
s := this.ScaleOf(chromeHwnd)
bestScore := 0
for b in buttons {
for e in inputs {
if (Abs(e.cy - b.cy) > Round(12 * s) || e.x + e.w > b.x + 2)
continue
res.count++
score := Abs((b.cx - e.cx) - Round(449 * s))
if (!res.input || score < bestScore)
res.input := e, res.button := b, bestScore := score
}
}
if (res.input) {
res.dx := res.button.cx - res.input.cx
for c in combos {
if (Abs(c.cy - res.input.cy) > Round(12 * s) || c.x + c.w > res.input.x + 2)
continue
res.comboN++
if (!res.combo || c.x + c.w > res.combo.x + res.combo.w)
res.combo := c
}
if (res.combo) {
res.comboVal := Trim(this.GetValue(res.combo.ref.p))
for o in openers
if (Abs(o.cy - res.combo.cy) <= Round(12 * s) && o.cx >= res.combo.x + res.combo.w - 2 && o.cx < res.input.x
&& (!res.opener || o.cx < res.opener.cx))
res.opener := o
}
}
return res
}
static ScanCsmsListOption(chromeHwnd, want, combo) {
res := { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50007), "CSMS목록")
return res
s := this.ScaleOf(chromeHwnd)
found := 0, foundHi := false
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
rc := this.GetRect(el)
cls := ""
if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)
&& rc.x < combo.x + combo.w + Round(60 * s) && rc.x + rc.w > combo.x - Round(60 * s)
&& Abs(rc.cy - combo.cy) <= Round(400 * s)
&& InStr(cls := this.GetClassName(el), "MuiAutocomplete-option")) {
res.any++
hi := InStr(cls, "Mui-focused") ? true : false
if (hi)
res.hiY := rc.cy
if (Trim(StrReplace(this.GetName(el), Chr(0xA0), " ")) == want)
res.n++, found := rc, foundHi := hi
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
if (res.n == 1)
res.opt := found, res.hi := foundHi
return res
}
static ScanF2Entry(chromeHwnd, minY, maxY, full := false) {
res := { pencil: 0, drawer: 0, pencilHidden: false }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, full ? this.CondNameNotEmpty() : this.CondCT(50000, 50004, 50019, 50032), "F2시작")
return res
hidden := false
pt := this.PencilFromArray(arr, len, minY, maxY, &hidden)
if (pt && (full || pt.source == "UIA_구독여부편집" || pt.source == "UIA_이미편집모드"))
res.pencil := pt
res.pencilHidden := (!res.pencil && hidden)
if (res.pencil)
res.drawer := this.DrawerFromArray(arr, len, this.Geo(chromeHwnd))
ObjRelease(arr)
ObjRelease(rootEl)
return res
}
static PencilFromArray(arr, len, minY, maxY, &hidden := false) {
hidden     := false
pencilPt   := 0
editingPt  := 0
btnPt      := 0
rows := [], editBtns := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
name := Trim(this.GetName(el))
if (name != "") {
ct := this.GetControlType(el)
if (ct == 50000 && name == "구독여부 편집") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY) {
pencilPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부편집", ref: rc.ref }
ObjRelease(el)
break
}
if (rc.w > 0)
hidden := true
}
if (!editingPt && ct == 50004 && name == "구독계약번호") {
rc := this.GetRect(el)
if (rc.w > 50 && rc.cy >= minY && rc.cy <= maxY) {
editingPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: true, contractEdit: rc, source: "UIA_이미편집모드", ref: rc.ref }
} else if (rc.w > 50)
hidden := true
}
if (ct == 50007 && RegExMatch(name, "^구독여부.*편집$")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.h <= 80 && rc.cy >= minY && rc.cy <= maxY)
rows.Push(rc)
} else if (ct == 50000 && InStr(name, "편집")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.w <= 60 && rc.h <= 60)
editBtns.Push(rc)
}
if (!btnPt && ct == 50000 && name == "구독계약번호 편집") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY)
btnPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: false, contractEdit: 0, source: "UIA_계약번호편집", ref: rc.ref }
}
}
ObjRelease(el)
}
if (pencilPt)
return pencilPt
if (editingPt)
return editingPt
for r in rows {
for b in editBtns {
if (b.cx >= r.x && b.cx <= r.x + r.w && b.cy >= r.y && b.cy <= r.y + r.h)
return { x: b.cx, y: b.cy, h: b.h, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부줄편집", ref: b.ref }
}
}
return btnPt
}
static ScanInlineSubFields(chromeHwnd, minY, maxY, wantExpand := false, wantValue := false, listY := false) {
res := { isReady: false, subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50007, 50004, 50000, 50003, 50032), "편집칸")
return res
recSeen := false
yCands := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50007) {
name := Trim(this.GetName(el))
if (name == "Y") {
rc := !this.GetIsOffscreen(el) ? this.GetRect(el) : 0
if (rc && rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
yCands.Push(rc)
else if (listY && !res.yListOpt && this.InSubList(el))
res.yListOpt := this.GetRect(el)
}
} else if (ct == 50004 && !res.contractEdit) {
name := Trim(this.GetName(el))
if (name == "구독계약번호") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
if (wantValue)
rc.value := Trim(this.GetValue(el))
res.contractEdit := rc
res.isReady      := true
} else if (rc.w > 0 && rc.h > 0)
res.hidden := true
}
} else if ((ct == 50000 || ct == 50003) && !res.subCombo) {
name := Trim(this.GetName(el))
if (name == "구독여부") {
rc := this.GetRect(el)
if (rc.w > 40 && rc.h > 0 && !(rc.cy >= minY && rc.cy <= maxY))
res.hidden := true
if (rc.w > 40 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
rc.value     := Trim(this.GetValue(el))
ep := -1, ea := -1
rc.expanded  := wantExpand ? this.GetExpandState(el, &ep, &ea) : -1
rc.expP      := ep
rc.expA      := ea
res.subCombo := rc
res.isReady  := true
}
}
} else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
recSeen := true
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
this.recModalSeen := recSeen
if (res.yOption := this.NearestRect(yCands, res.subCombo))
res.isReady := true
if (res.yListOpt) {
sc := res.subCombo
exp := !sc ? -1 : (sc.expanded == 1) ? 1 : this.GetExpandState(sc.ref.p)
if (exp != 1)
res.yListOpt := 0
}
return res
}
static InSubList(el, listName := "구독여부") {
if !(w := this.Walker())
return false
p := 0
try ComCall(3, w, "Ptr", el, "Ptr*", &p)
if (!p)
return false
ok := false
try ok := (this.GetControlType(p) == 50008 && Trim(this.GetName(p)) == listName)
ObjRelease(p)
return ok
}
static NearestRect(cands, near) {
best := 0, bestD := 0
for c in cands {
d := near ? Abs(c.cx - near.cx) + Abs(c.cy - near.cy) : 0
if (!best || d < bestD)
best := c, bestD := d
}
return best
}
static ScanResultField(hwnd, optName := "", wantExpand := false) {
res := { ok: false, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: "" }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(50007, 50000, 50003, 50032), "처리결과")
return res
res.ok := true
saves := [], cancels := [], rows := [], pencils := [], combos := [], opts := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50032) {
if (!res.recModal && this.IsRecommendDialog(el))
res.recModal := true
} else {
name := Trim(this.GetName(el))
if (ct == 50007) {
if RegExMatch(name, "^처리결과(.*)처리결과 편집$", &m) {
rc := this.GetRect(el), rc.value := Trim(m[1]), rc.off := this.GetIsOffscreen(el)
rows.Push(rc)
} else if (optName != "" && name == optName && this.InSubList(el, "처리결과"))
opts.Push(this.GetRect(el))
} else if (ct == 50000 && name == "처리결과 편집") {
rc := this.GetRect(el), rc.off := this.GetIsOffscreen(el)
pencils.Push(rc)
} else if ((ct == 50000 || ct == 50003) && name == "처리결과") {
rc := this.GetRect(el)
if (rc.w > 40 && rc.h > 0) {
rc.off      := this.GetIsOffscreen(el)
rc.value    := Trim(this.GetValue(el))
rc.expanded := wantExpand ? this.GetExpandState(el) : -1
combos.Push(rc)
}
} else if (ct == 50000 && (name == "저장" || name == "취소") && !this.GetIsOffscreen(el)) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0) {
if (name == "저장") {
en := -1
try ComCall(28, el, "Int*", &en)
rc.enabled := en
saves.Push(rc)
} else
cancels.Push(rc)
}
}
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
for s in saves
for c in cancels
if (Abs(s.cy - c.cy) <= 15 && Abs(s.cx - c.cx) <= 200) {
res.pairs++
if (res.pairs == 1)
res.save := s, res.cancel := c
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
if (!res.pencil && res.row) {
inRow := []
for c in pencils
if (c.off && c.cx >= res.row.x && c.cx <= res.row.x + res.row.w && c.cy >= res.row.y && c.cy <= res.row.y + res.row.h)
inRow.Push(c)
if (inRow.Length == 1)
res.pencil := inRow[1]
}
res.rowValue  := res.row ? res.row.value : ""
res.ambiguous := amb
return res
}
static OnePick(list, what, &amb, allowOff := true) {
on := []
for c in list
if (!c.off)
on.Push(c)
if (on.Length == 1)
return on[1]
if (on.Length > 1 || (allowOff && list.Length > 1)) {
amb .= (amb != "" ? " / " : "") what " " (on.Length > 1 ? on.Length : list.Length) "개"
return 0
}
return (allowOff && list.Length == 1) ? list[1] : 0
}
static ScanSearchToolDrawer(chromeHwnd, stateTab := "", aiRgn := 0) {
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50019, 50004, 50000, 50032), stateTab != "" ? "서랍탭" : "서랍")
return this.DrawerFromArray(0, 0, 0)
res := this.DrawerFromArray(arr, len, this.Geo(chromeHwnd), stateTab, aiRgn)
ObjRelease(arr)
ObjRelease(rootEl)
return res
}
static BottomMinY(geo, topOff) => Max(geo.top + Round(140 * geo.s)
, Min(geo.top + Round(topOff * geo.s), geo.bottom - Round((ScreenRef.WinH - topOff) * geo.s)))
static DrawerFromArray(arr, len, geo, stateTab := "", aiRgn := 0) {
res := { isOpen: false, isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, resetBtn: 0, saveBtn: 0, minBtn: 0, aiBtn: 0, aiOutside: 0, aiOutsidePos: [] }
if (!arr)
return res
tabMinY  := this.BottomMinY(geo, 350)
inMinY   := this.BottomMinY(geo, 400)
btnMinY  := this.BottomMinY(geo, 450)
utilMinY := this.BottomMinY(geo, 700)
mins := [], saves := [], resets := [], dlgs := [], searches := [], recSeen := false
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
name := Trim(this.GetName(el))
if (name != "") {
ct := this.GetControlType(el)
if (ct == 50032) {
if (name == "검색 도구") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0)
dlgs.Push(rc)
} else if (this.IsRecommendDialog(el)) {
recSeen := true
}
} else if (ct == 50019 && (name == "제품검색" || name == "증상검색")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > tabMinY) {
rc.selected := (stateTab == ((name == "제품검색") ? "prodTab" : "sympTab")) ? this.GetSelectedState(el) : -1
if (name == "제품검색")
res.prodTab := rc
else
res.sympTab := rc
}
} else if (ct == 50004 && name == "Search") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > inMinY && !this.GetIsOffscreen(el)) {
rc.value := (stateTab != "") ? Trim(this.GetValue(el)) : ""
searches.Push(rc)
}
} else if (ct == 50000) {
if (name == "검색 도구") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > utilMinY)
res.utilityBtn := rc
} else if (name == "최소화" || name == "저장" || name == "초기화") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > btnMinY)
(name == "최소화") ? mins.Push(rc) : (name == "저장") ? saves.Push(rc) : resets.Push(rc)
} else if (aiRgn && !res.aiBtn && InStr(name, "AI 추천")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.cy >= aiRgn.y1 && rc.cy <= aiRgn.y2 && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) {
en := -1
try ComCall(28, el, "Int*", &en)
rc.enabled := en
res.aiBtn := rc
} else {
res.aiOutside++
if (res.aiOutsidePos.Length < 6)
res.aiOutsidePos.Push((rc.cx - geo.left) "," (rc.cy - geo.top))
}
}
}
}
ObjRelease(el)
}
anchor := res.prodTab ? res.prodTab : res.sympTab
InRect(b, r) => (b.cx >= r.x - 2 && b.cx <= r.x + r.w + 2 && b.cy >= r.y - 2 && b.cy <= r.y + r.h + 2)
dlg := 0
if (anchor) {
for r in dlgs {
if InRect(anchor, r) {
dlg := r
break
}
}
}
Nearest(list) {
best := 0, bestD := 0
for b in list {
if (dlg && !InRect(b, dlg))
continue
d := anchor ? (Abs(b.cx - anchor.cx) + Abs(b.cy - anchor.cy)) : 0
if (!best || !anchor || d < bestD)
best := b, bestD := d
}
return best
}
res.minBtn   := Nearest(mins)
res.saveBtn  := Nearest(saves)
res.resetBtn := Nearest(resets)
for sIn in searches
if (!dlg || InRect(sIn, dlg))
res.searchInput := sIn
this.recModalSeen := recSeen
res.isSearchOpen := (res.prodTab || res.sympTab) ? true : false
res.isOpen       := (res.isSearchOpen || res.minBtn) ? true : false
return res
}
static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selIdx := 0, otherCol := 0, &otherList := 0) {
s := this.ScaleOf(chromeHwnd)
wasMixed := this.treeMixed
this.treeMixed := false
wasScrolled := this.treeScrolled
this.treeScrolled := false
this.treeClippedBelow := false
otherList := 0
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50024, 50032), "목록") {
this.lastScanOk := (this.lastLen >= 0)
if (this.lastScanOk)
this.recModalSeen := false
if (this.lastScanOk && otherCol)
otherList := []
return []
}
this.lastScanOk := true
items := this.TreeFromArray(arr, len, col, drawerLeftX, minY, selIdx, s, true, wasMixed, wasScrolled)
if (otherCol)
otherList := this.TreeFromArray(arr, len, otherCol, drawerLeftX, minY, 0, s, false)
ObjRelease(arr)
ObjRelease(rootEl)
return items
}
static TreeFromArray(arr, len, col, drawerLeftX, minY, selIdx, s, updateState := true, wasMixed := false, wasScrolled := false) {
xMin := drawerLeftX + Round(((col == 2) ? 200 : 480) * s)
xMax := drawerLeftX + Round(((col == 2) ? 480 : 900) * s)
items := [], hidden := []
recSeen := false
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50024) {
rc := this.GetRect(el)
if (rc.w > 30 && rc.h > 10 && rc.x >= xMin && rc.x < xMax) {
if (rc.y >= minY && !this.GetIsOffscreen(el)) {
rc.name     := Trim(this.GetName(el))
rc.selected := -1
rc.arrIdx   := A_Index - 1
items.Push(rc)
} else {
hidden.Push(rc)
}
}
} else if (updateState && ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
recSeen := true
}
ObjRelease(el)
}
if (updateState)
this.recModalSeen := recSeen
this.SortByY(items)
if (items.Length >= 2) {
lo := items[1].x, hi := items[1].x
for it in items
lo := Min(lo, it.x), hi := Max(hi, it.x)
if (hi - lo > Round(150 * s)) {
if (updateState) {
this.treeMixed := true
if (!wasMixed)
Log("UIA  서랍 목록 " col "열 범위에 왼쪽 X가 다른 항목 섞임 (차이 " (hi - lo) "px, 배율 " s ") -> 선택 안 함")
}
items := []
}
}
if (items.Length && hidden.Length) {
top := items[1]
pitch := Max(top.h, (items.Length >= 2) ? items[2].y - items[1].y : 0)
for hr in hidden {
d := top.y - hr.y
if (Abs(hr.x - top.x) <= 2 && d > 0 && d <= pitch * 1.5 + 2) {
if (updateState) {
this.treeScrolled := true
if (!wasScrolled)
Log("UIA  서랍 목록 " col "열이 스크롤되어 위쪽 행이 가려짐 (첫 보이는 행 위 " d "px, 행 간격 " pitch "px) -> 선택 안 함")
}
items := []
break
}
}
}
if (updateState && items.Length && hidden.Length) {
last := items[items.Length]
for hr in hidden {
if (Abs(hr.x - items[1].x) <= 2 && hr.y > last.y) {
this.treeClippedBelow := true
break
}
}
}
for i, it in items {
if (selIdx != -1 && i != selIdx)
continue
el := 0
try ComCall(4, arr, "Int", it.arrIdx, "Ptr*", &el)
if (el) {
it.selected := this.GetSelectedState(el)
ObjRelease(el)
}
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
static WaitDrawerTreeItem(chromeHwnd, col, targetIdx, drawerLeftX, minY, timeoutMs := 1500, prevSig := "", keyword := "", acceptUnchanged := false, staleSig := "", unchangedAtMs := 0, otherCol := 0, selBefore := 0) {
global IsMacroRunning
targetIdx := Max(1, targetIdx)
startTick := A_TickCount
unchangedMs := unchangedAtMs ? unchangedAtMs : timeoutMs // 2
items := []
sig := ""
candSig := ""
otherItems := 0
AddOther(it) {
if (otherCol && IsObject(otherItems))
it.otherSig := UIAHelper.TreeSignature(otherItems), it.otherRows := otherItems.Length
return it
}
Loop {
if (!IsMacroRunning)
return 0
scanTick := A_TickCount
items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selBefore ? -1 : targetIdx, otherCol, &otherItems)
sig := this.TreeSignature(items)
if (this.lastScanOk && items.Length >= targetIdx && (prevSig == "" || sig != prevSig) && (staleSig == "" || sig != staleSig)) {
if (prevSig == "" || keyword == "" || this.KeywordHit(items, keyword) || sig == candSig) {
items[targetIdx].listSig := sig
return AddOther(items[targetIdx])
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
unk := 0
for row in items
if (row.selected == -1)
unk++
Log("UIA  " col "열 목록 그대로 + 선택 풀림 -> 새 목록으로 인정 (" elapsed "ms" (unk ? ", 선택 판정 불가 " unk "행" : "") ")")
items[targetIdx].listSig := sig
return AddOther(items[targetIdx])
}
if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
&& elapsed >= unchangedMs && (acceptUnchanged || this.KeywordHit(items, keyword)))
break
if (elapsed >= timeoutMs && A_Index >= 3)
break
Sleep(Max(50, Min(200, (A_TickCount - scanTick) // 3)))
}
if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
&& (acceptUnchanged || this.KeywordHit(items, keyword))) {
items[targetIdx].listSig := sig
return AddOther(items[targetIdx])
}
return 0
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
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50026, 50032), "추천창확인")
return -1
yMin := GetWinRect(chromeHwnd)[2] + 250
bodies := [], groups := [], dialogs := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50004 || ct == 50026) {
name := Trim(this.GetName(el))
if ((ct == 50004) ? (name == "처리내용") : InStr(name, "유/무상")) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
(ct == 50004) ? bodies.Push(rc) : groups.Push(rc)
}
} else if (ct == 50032 && this.IsRecommendDialog(el)) {
dialogs.Push(this.GetRect(el))
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
return this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs) ? 1 : 0
}
static IsRecommendDialog(el) {
if (InStr(Trim(this.GetName(el)), "상담 결과 추천") != 1)
return false
rc := this.GetRect(el)
return (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el))
}
static ModalBodyOf(bodies, groups, chromeHwnd, dialogs := [], allowNoGroup := true) {
s := this.ScaleOf(chromeHwnd)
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
if (dy <= 0 || dy > Round(150 * s) || Abs(g.cx - b.cx) > Round(300 * s))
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
res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, freeLabel: 0, bodyEdit: 0 }
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50026, 50013, 50020, 50029, 50032), "추천창")
return res
yMin := GetWinRect(chromeHwnd)[2] + 250
bodies := [], groups := [], radios := [], labels := [], dialogs := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50004) {
name := Trim(this.GetName(el))
if (name == "처리내용") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
bodies.Push(rc)
}
} else if (ct == 50026) {
name := this.GetName(el)
if InStr(name, "유/무상") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
groups.Push(rc)
}
} else if (ct == 50013 || ct == 50020) {
name := Trim(this.GetName(el))
if (name == "무상") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el)) {
if (ct == 50013) {
rc.selected := this.GetSelectedState(el)
radios.Push(rc)
} else {
labels.Push(rc)
}
}
}
} else if (ct == 50029) {
cls := this.GetClassName(el)
if InStr(cls, "divTableTRColForGeneralD-No") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0) {
rc.off := (rc.y <= yMin) || this.GetIsOffscreen(el)
res.rowCells.Push(rc)
}
}
} else if (ct == 50032 && this.IsRecommendDialog(el)) {
dialogs.Push(this.GetRect(el))
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
res.bodyEdit := this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs, false)
res.isOpen   := res.bodyEdit ? true : false
DistToBody(g) => Abs(g.cx - res.bodyEdit.cx) + Abs(g.cy - res.bodyEdit.cy)
for g in groups {
if (!res.radioGroup || !res.bodyEdit || DistToBody(g) < DistToBody(res.radioGroup))
res.radioGroup := g
}
gTol := Round(3 * this.ScaleOf(chromeHwnd))
InGroup(rc) => (res.radioGroup && rc.cx >= res.radioGroup.x - gTol && rc.cx <= res.radioGroup.x + res.radioGroup.w + gTol
&& rc.cy >= res.radioGroup.y - gTol && rc.cy <= res.radioGroup.y + res.radioGroup.h + gTol)
for r in radios {
if InGroup(r) {
res.freeRadio := r
break
}
}
for l in labels {
if InGroup(l) {
res.freeLabel := l
break
}
}
this.SortByY(res.rowCells)
return res
}
static ScanSendMessageTab(chromeHwnd, minY := 200, wantTabState := false, tabMinY := 0, wantSend := false) {
res := { titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, drawerRc: 0, sendBtn: 0, sendBtnCount: 0 }
rootEl := 0, arr := 0, len := 0
cond := wantSend ? this.CondCT(50000, 50004, 50019, 50033, 50032) : this.CondCT(50004, 50019, 50033, 50032)
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond, wantSend ? "보내기" : "발송")
return res
titles := [], bodies := [], panels := [], dlgs := [], dTabs := [], sendBtns := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
ct := this.GetControlType(el)
if (ct == 50004) {
name := Trim(this.GetName(el))
if (name == "제목" || name == "내용") {
rc := this.GetRect(el)
if (rc.w > 100 && rc.h > 0 && rc.cy >= minY && !this.GetIsOffscreen(el)) {
if (name == "내용")
rc.hasText := (Trim(this.GetValue(el)) != "")
else if (wantSend)
rc.text := this.GetValue(el), rc.hasText := (Trim(rc.text) != "")
(name == "제목") ? titles.Push(rc) : bodies.Push(rc)
}
}
} else if (ct == 50000) {
if (Trim(this.GetName(el)) == "보내기") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0) {
en := -1
try ComCall(28, el, "Int*", &en)
rc.enabled := en
sendBtns.Push(rc)
}
}
} else if (ct == 50033) {
if (Trim(this.GetName(el)) == "발송업무") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el))
panels.Push(rc)
}
} else if (ct == 50019) {
name := Trim(this.GetName(el))
if (name == "발송업무") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.cy >= (tabMinY ? tabMinY : minY)) {
if (wantTabState)
rc.selected := this.GetSelectedState(el)
res.sendTab := rc
}
} else if ((name == "제품검색" || name == "증상검색") && !this.GetIsOffscreen(el)) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0)
dTabs.Push(rc)
}
} else if (ct == 50032) {
if (!res.recModal && this.IsRecommendDialog(el)) {
res.recModal := true
} else if (Trim(this.GetName(el)) == "검색 도구") {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0)
dlgs.Push(rc)
}
}
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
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
for d in dlgs
for t in dTabs
if (t.cx >= d.x && t.cx <= d.x + d.w && t.cy >= d.y && t.cy <= d.y + d.h)
res.drawerRc := d
return res
}
static ScrollSendIntoView(chromeHwnd, minY, tabMinY) {
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50019, 50033), "발송스크롤")
return ""
panel := 0, tab := 0, titles := [], bodies := []
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
keep := false
ct := this.GetControlType(el)
name := (ct == 50004 || ct == 50019 || ct == 50033) ? Trim(this.GetName(el)) : ""
if ((ct == 50033 && name == "발송업무" && !panel) || (ct == 50019 && name == "발송업무" && !tab)
|| (ct == 50004 && (name == "제목" || name == "내용"))) {
rc := this.GetRect(el)
if (rc.w > 0 && rc.h > 0 && (ct != 50004 || rc.w > 100)) {
item := { el: el, rc: rc, off: this.GetIsOffscreen(el) }, keep := true
if (ct == 50033)
panel := item
else if (ct == 50019)
tab := item
else
(name == "제목") ? titles.Push(item) : bodies.Push(item)
}
}
if (!keep)
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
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
if (target) {
pat := 0
try ComCall(16, target.el, "Int", 10017, "Ptr*", &pat)
if (!pat) {
Log("UIA  발송업무 " what " 스크롤 요청 미지원 (ScrollItemPattern 없음)")
what := ""
} else {
try {
ComCall(3, pat)
} catch {
Log("UIA  발송업무 " what " 스크롤 요청 실패")
what := ""
}
ObjRelease(pat)
}
}
for it in [panel, tab]
if (it)
ObjRelease(it.el)
for list in [titles, bodies]
for it in list
ObjRelease(it.el)
return what
}
static ScrollToTopFor(chromeHwnd, cond, matchFn, tag := "스크롤") {
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond, tag)
return ""
best := 0, bestPri := 0, bestRc := 0
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
keep := false
name := Trim(this.GetName(el))
if (name != "") {
ct := this.GetControlType(el)
rc := this.GetRect(el)
pri := (rc.w > 0 && rc.h > 0) ? matchFn(ct, name, rc) : 0
if (pri && (!best || pri < bestPri || (pri == bestPri && rc.cy < bestRc.cy))) {
if (best)
ObjRelease(best)
best := el, bestPri := pri, bestRc := rc, keep := true
}
}
if (!keep)
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
if (!best)
return ""
n := this.ScrollAncestorsTop(best)
what := n ? "맨 위로 " n "곳" : ""
if (!n && this.GetIsOffscreen(best)) {
pat := 0
try ComCall(16, best, "Int", 10017, "Ptr*", &pat)
if (pat) {
try {
ComCall(3, pat)
what := "가운데로"
}
ObjRelease(pat)
}
}
ObjRelease(best)
return what
}
static Walker() {
if (!this.rawWalker && this.Init()) {
w := 0
try ComCall(16, this.uia, "Ptr*", &w)
this.rawWalker := w
}
return this.rawWalker
}
static ClickAt(x, y, pid, hwnd, &why := "", &via := "") {
why := "", via := "좌표"
if !this.Init() {
why := "화면 읽기(UIA) 초기화 실패"
return ""
}
el := 0, ct0 := 0
pt := (y << 32) | (x & 0xFFFFFFFF)
wfp := DllCall("WindowFromPoint", "Int64", pt, "Ptr")
if (hwnd && (!wfp || DllCall("GetAncestor", "Ptr", wfp, "UInt", 2, "Ptr") != hwnd)) {
why := "그 좌표를 다른 창이 덮고 있음 (좌표로만 찾는 예비 경로)"
return ""
}
try ComCall(7, this.uia, "Int64", pt, "Ptr*", &el)
if (!el) {
why := "그 좌표의 요소를 찾지 못함 (좌표로만 찾는 예비 경로)"
return ""
}
epid := 0
try ComCall(20, el, "Int*", &epid)
if (pid && epid != pid) {
ObjRelease(el)
why := "그 좌표에 다른 프로그램 창이 있음 (화면 워터마크 등 투명 창 - 좌표로만 찾는 예비 경로)"
return ""
}
try ComCall(21, el, "Int*", &ct0)
how := this.ClickAction(el)
ObjRelease(el)
if (how == "")
why := "그 좌표의 요소(종류 " ct0 ")에 누를 동작이 없음 (좌표로만 찾는 예비 경로)"
return how
}
static ClickElement(el, x, y, &why := "", &via := "", &gone := false) {
static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
why := "", via := "요소", gone := false
if (!el || !this.Init()) {
why := "찾아 둔 요소가 없음"
return ""
}
ct := 0
try ComCall(21, el, "Int*", &ct)
if (!ct) {
gone := true
why := "찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)"
return ""
}
if (ct == 50003 && (trig := this.SameSizeInvokeParent(el))) {
ok := false
pat := 0
try ComCall(16, trig, "Int", 10000, "Ptr*", &pat)
if (pat) {
try {
ComCall(3, pat)
ok := true
}
ObjRelease(pat)
}
ObjRelease(trig)
if (ok) {
via := "요소(감싼 단추)"
return "Invoke"
}
}
if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
how := this.ClickAction(inner)
ObjRelease(inner)
if (how != "") {
via := "요소 안쪽"
return how
}
}
how := this.ClickAction(el)
if (how == "")
why := "찾아 둔 요소(종류 " ct ")에 누를 동작이 없음"
return how
}
static RefindSame(hwnd, target) {
if (!hwnd || !IsObject(target) || !target.HasOwnProp("ref") || !target.ref.ct || !target.HasOwnProp("w") || !target.HasOwnProp("h"))
return 0
rootEl := 0, arr := 0, len := 0
if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(target.ref.ct), "다시찾기")
return 0
found := 0, n := 0
Loop len {
el := 0
ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
if (!el)
continue
rc := this.GetRect(el)
if (Abs(rc.x - target.x) <= 2 && Abs(rc.y - target.y) <= 2 && Abs(rc.w - target.w) <= 2 && Abs(rc.h - target.h) <= 2
&& !this.GetIsOffscreen(el))
n++, found := rc
ObjRelease(el)
}
ObjRelease(arr)
ObjRelease(rootEl)
return (n == 1) ? found : 0
}
static SameSizeInvokeParent(el) {
if !(w := this.Walker())
return 0
r0 := Buffer(16, 0)
try ComCall(43, el, "Ptr", r0)
cur := el
ObjAddRef(cur)
Loop 2 {
p := 0
try ComCall(3, w, "Ptr", cur, "Ptr*", &p)
ObjRelease(cur), cur := p
if (!cur)
return 0
r := Buffer(16, 0)
try ComCall(43, cur, "Ptr", r)
same := true
Loop 4
if (Abs(NumGet(r, (A_Index - 1) * 4, "Int") - NumGet(r0, (A_Index - 1) * 4, "Int")) > 2)
same := false
if (!same)
break
pat := 0
try ComCall(16, cur, "Int", 10000, "Ptr*", &pat)
if (pat) {
ObjRelease(pat)
return cur
}
}
if (cur)
ObjRelease(cur)
return 0
}
static InnerTarget(el, x, y) {
arr := 0
try ComCall(6, el, "Int", 4, "Ptr", this.CondCT(50000, 50002, 50003, 50004, 50005, 50007, 50013, 50019, 50024), "Ptr*", &arr)
if (!arr)
return 0
len := 0
try ComCall(3, arr, "Int*", &len)
checks := 0, check := 0, best := 0, bestArea := 0
Loop len {
e := 0
try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
if (!e)
continue
ect := 0
try ComCall(21, e, "Int*", &ect)
if (ect == 50002 || ect == 50013) {
checks++
if (!check)
check := e, ObjAddRef(e)
}
r := this.GetRect(e)
area := r.w * r.h
if (area > 0 && x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h && (!best || area < bestArea)) {
if (best)
ObjRelease(best)
best := e, bestArea := area
ObjAddRef(e)
}
ObjRelease(e)
}
ObjRelease(arr)
if (checks == 1) {
if (best)
ObjRelease(best)
return check
}
if (check)
ObjRelease(check)
return best
}
static InnerCheckState(target) {
if (!IsObject(target) || !target.HasOwnProp("ref") || !this.Init())
return -1
inner := this.InnerTarget(target.ref.p, target.cx, target.cy)
if (!inner)
return -1
ct := 0
try ComCall(21, inner, "Int*", &ct)
st := (ct == 50002 || ct == 50013) ? this.GetSelectedState(inner) : -1
ObjRelease(inner)
return st
}
static ClickAction(el) {
static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
ct := 0
try ComCall(21, el, "Int*", &ct)
if (ct == 50004) {
try {
ComCall(3, el)
return "포커스"
}
return ""
}
Pat(id) {
p := 0
try ComCall(16, el, "Int", id, "Ptr*", &p)
return p
}
Call3(id, name) {
if !(p := Pat(id))
return ""
ok := false
try {
ComCall(3, p)
ok := true
}
ObjRelease(p)
return ok ? name : ""
}
if ((how := Call3(10000, "Invoke")) != "")
return how
if (p := Pat(10018)) {
bstr := 0, how := ""
try ComCall(15, p, "Ptr*", &bstr)
if (this.TakeBStr(bstr) != "")
try {
ComCall(4, p)
how := "기본동작"
}
ObjRelease(p)
if (how != "")
return how
}
if (!items.Has(ct)) {
if ((how := Call3(10015, "Toggle")) != "")
return how
if (p := Pat(10005)) {
st := -1, how := ""
try ComCall(5, p, "Int*", &st)
if (st == 0) {
try {
ComCall(3, p)
how := "Expand"
}
} else if (st == 1 || st == 2) {
try {
ComCall(4, p)
how := "Collapse"
}
}
ObjRelease(p)
if (how != "")
return how
}
}
if (this.GetIsSelected(el) == 1) {
if (p := Pat(10018)) {
ok := false
try {
ComCall(4, p)
ok := true
}
ObjRelease(p)
if (ok)
return "기본동작(이미 선택됨)"
}
return ""
}
return Call3(10010, "Select")
}
static ScrollAncestorsTop(el) {
if (!this.Walker())
return 0
n := 0
Loop 3 {
if (A_Index > 1)
Sleep(50)
pats := []
cur := el
ObjAddRef(cur)
Loop 100 {
parent := 0
try ComCall(3, this.rawWalker, "Ptr", cur, "Ptr*", &parent)
ObjRelease(cur), cur := parent
if (!cur)
break
hw := 0
try ComCall(36, cur, "Ptr*", &hw)
if (hw)
break
pat := 0
try ComCall(16, cur, "Int", 10004, "Ptr*", &pat)
if (pat) {
vs := 0, vp := -1.0
try ComCall(10, pat, "Int*", &vs)
try ComCall(6, pat, "Double*", &vp)
if (vs && vp > 0)
pats.Push(pat)
else
ObjRelease(pat)
}
}
if (cur)
ObjRelease(cur)
if (!pats.Length)
break
Loop pats.Length {
pat := pats[pats.Length - A_Index + 1]
try {
ComCall(4, pat, "Double", -1.0, "Double", 0.0)
n++
}
ObjRelease(pat)
}
}
return n
}
}
SafeGetFileStamp(filePath) {
try {
if FileExist(filePath)
return FileGetTime(filePath, "M") "_" FileGetSize(filePath)
}
return ""
}
SaveSessionState(isEmergencyStopped := false) {
global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
global IsMacroRunning, SessionDirty, LastRecordedPhone
static written := Map()
if (IsMacroRunning && !isEmergencyStopped) {
SessionDirty := true
return
}
try {
cNo := (CurrentContractNo == "12345678") ? "" : CurrentContractNo
exists := FileExist(HudIniFile)
for kv in [["CustomerName", CurrentCustomerName], ["PhoneNumber", CurrentPhoneNumber], ["LastPhone", LastRecordedPhone], ["ArsType", CurrentArsType]
, ["ContractNo", cNo], ["ProductGroup", CurrentProductGroup]
, ["TargetChromeHwnd", String(TargetChromeHwnd)], ["SoftphoneChromeHwnd", String(SoftphoneChromeHwnd)]] {
if (exists && written.Has(kv[1]) && written[kv[1]] == kv[2])
continue
IniWrite(kv[2], HudIniFile, "Session", kv[1])
written[kv[1]] := kv[2]
}
if (isEmergencyStopped)
IniWrite("1", HudIniFile, "Session", "EmergencyStopped")
} catch {
NoteWriteFail("세션 상태")
}
}
EnsureWritableStateDir() {
global HudIniFile, LogDir
test := A_ScriptDir "\~write_test.tmp"
ok := true
try FileAppend("", test)
catch
ok := false
try FileDelete(test)
if (ok)
return true
alt := A_AppData "\SalesforceAuto"
try DirCreate(alt)
HudIniFile := alt "\hud_config.ini"
LogDir     := alt "\logs"
return false
}
NoteWriteFail(what) {
static warned := false
try Log("CFG  " what " 쓰기 실패 (hud_config.ini)")
if (warned)
return
warned := true
Tip("⚠️ 상태 저장 파일(hud_config.ini)에 쓰지 못했습니다.`n비상 중지·새로고침 뒤 창 등록과 직전 검색 기억이 풀릴 수 있습니다.", 4000)
}
SaveLastSearch(kind, last) {
global HudIniFile
try {
IniWrite(last.term, HudIniFile, "Search", kind "Term")
IniWrite(last.sig,  HudIniFile, "Search", kind "Sig")
} catch {
NoteWriteFail("검색 기억")
}
}
LoadSessionState() {
global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
global LastProdSearch, LastSympSearch, LastRecordedPhone
wasEmergencyStopped := false
try {
if FileExist(HudIniFile) {
LastProdSearch := { term: IniRead(HudIniFile, "Search", "ProdTerm", ""), sig: IniRead(HudIniFile, "Search", "ProdSig", "") }
LastSympSearch := { term: IniRead(HudIniFile, "Search", "SympTerm", ""), sig: IniRead(HudIniFile, "Search", "SympSig", "") }
CurrentCustomerName  := IniRead(HudIniFile, "Session", "CustomerName", CurrentCustomerName)
CurrentPhoneNumber   := IniRead(HudIniFile, "Session", "PhoneNumber", CurrentPhoneNumber)
LastRecordedPhone    := IniRead(HudIniFile, "Session", "LastPhone", CurrentPhoneNumber)
CurrentArsType       := IniRead(HudIniFile, "Session", "ArsType", CurrentArsType)
CurrentContractNo    := IniRead(HudIniFile, "Session", "ContractNo", CurrentContractNo)
if (CurrentContractNo == "12345678")
CurrentContractNo := ""
CurrentProductGroup  := IniRead(HudIniFile, "Session", "ProductGroup", CurrentProductGroup)
savedHwnd := IniRead(HudIniFile, "Session", "TargetChromeHwnd", "0")
if (savedHwnd != "0" && IsInteger(savedHwnd) && WinExist("ahk_id " savedHwnd)) {
try {
if IsBrowserExe(WinGetProcessName("ahk_id " savedHwnd))
TargetChromeHwnd := Integer(savedHwnd)
}
}
savedSoft := IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "0")
if (savedSoft != "0" && IsInteger(savedSoft) && WinExist("ahk_id " savedSoft)) {
try {
if IsBrowserExe(WinGetProcessName("ahk_id " savedSoft))
SoftphoneChromeHwnd := Integer(savedSoft)
}
}
stoppedFlag := IniRead(HudIniFile, "Session", "EmergencyStopped", "0")
if (stoppedFlag == "1") {
wasEmergencyStopped := true
IniWrite("0", HudIniFile, "Session", "EmergencyStopped")
}
}
}
return wasEmergencyStopped
}
ResetSessionVariables() {
global CurrentContractNo, CurrentProductGroup, CurrentCustomerName
global CurrentPhoneNumber, CurrentArsType, Step3Context, PrevHwnd
global AiClickContract
AiClickContract     := ""
CurrentContractNo   := ""
CurrentProductGroup := ""
CurrentCustomerName := ""
CurrentPhoneNumber  := ""
CurrentArsType      := ""
Step3Context        := {}
PrevHwnd            := 0
SaveSessionState()
UpdateHud()
}
class ConfigFile {
static ansiLoggedStamp := ""
static codeNoticeKey   := ""
static mainSections    := ["제품매핑", "증상목록", "이력셋", "발송문구"]
__New(path, section, parseFn, applyFn, emptyFn, optional := false) {
SplitPath(path, &fileName)
this.path      := path
this.fileName  := fileName
this.section   := section
this.label     := fileName " [" section "]"
this.parseFn   := parseFn
this.applyFn   := applyFn
this.emptyFn   := emptyFn
this.optional  := optional
this.stamp     := ""
this.loaded    := false
this.warnedKey := ""
}
static LooksLikeCode(text) {
if !InStr(text, "#Requires AutoHotkey")
return false
names := SettingsSectionNames(text)
for s in ConfigFile.mainSections {
if names.Has(s)
return false
}
return true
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
enc := ""
try text := ReadTextAuto(this.path, &enc)
catch
return false
ansiNote := false
if (enc == "CP949" && ConfigFile.ansiLoggedStamp != stamp) {
ConfigFile.ansiLoggedStamp := stamp
ansiNote := true
}
sec := ExtractSettingsSection(text, this.section)
if (sec.found)
res := this.parseFn.Call(sec.text)
else if (this.optional) {
res := { data: this.emptyFn.Call(), warnings: [] }
if (this.section == "옵션" && !ConfigFile.LooksLikeCode(text) && (strayNote := StrayOptionLinesNote(text)) != "")
res.warnings.Push(strayNote)
} else {
missText := (this.section == "제품매핑")
? "설정 구역에 '===== [제품매핑] =====' 줄이 없습니다 (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)"
: "설정 구역에 '===== [" this.section "] =====' 줄이 없어 기본값을 사용합니다"
res := { data: this.emptyFn.Call(), warnings: [missText] }
if ConfigFile.LooksLikeCode(text) {
res.warnings := []
if (ConfigFile.codeNoticeKey != "code|" stamp) {
ConfigFile.codeNoticeKey := "code|" stamp
Log("CFG  " this.fileName ": 스크립트 코드가 들어 있음 ('#Requires AutoHotkey' 있음 + 설정 구역 4개 모두 없음) -> 기본값으로 동작 (F2는 제품매핑이 없어 멈춤), 안내 1건")
ConfigNotice.AddWarnings(this.fileName, [this.fileName "에 스크립트 코드가 들어 있습니다. 메모장 Ctrl+Z로 되돌리거나 설정 내용을 다시 붙여넣어 주세요. (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)"])
}
}
}
if (this.applyFn.Call(res.data)) {
this.stamp  := stamp
this.loaded := true
}
if (ansiNote)
Log("CFG  설정 파일이 ANSI(CP949)로 저장되어 있어 형식을 자동 판별해 읽음 (메모장에서 UTF-8로 다시 저장 권장)")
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
class ConfigNotice {
static items   := []
static missing := false
static AddWarnings(label, warnings) {
this.items.Push({ label: label, warnings: warnings })
SetTimer(ShowConfigNotice, -300)
}
static SetMissing() {
this.missing := true
SetTimer(ShowConfigNotice, -300)
}
}
ShowConfigNotice() {
global IsMacroRunning, IsConfirming, SettingsFile, IsWaitingCall, StaleRecheck, RecommendWatchActive, CallWaitSoftMissing
if (!ConfigNotice.items.Length && !ConfigNotice.missing)
return
if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || (IsWaitingCall && !CallWaitSoftMissing) || StaleRecheck.active || RecommendWatchActive) {
SetTimer(ShowConfigNotice, -500)
return
}
items := ConfigNotice.items, missing := ConfigNotice.missing
ConfigNotice.items := [], ConfigNotice.missing := false
SplitPath(SettingsFile, &cfgName)
msg := ""
if (missing) {
msg .= "설정 파일(" cfgName ")을 찾지 못했습니다.`n"
. "기본값으로 계속 동작합니다.`n"
. " - 제품매핑 없음: 엑셀 제품군 이름 그대로 검색해 제품(중)/(소) 1번째 항목 선택`n"
. " - 증상목록·이력셋·발송문구: 스크립트 기본 내용`n`n"
. "이 스크립트와 같은 폴더에 " cfgName " 를 두면 다음 사용 때 반영됩니다 (F12 새로고침으로 바로 반영)."
}
if (items.Length) {
total := 0
for it in items
total += it.warnings.Length
msg .= (msg != "" ? "`n`n" : "") "⚠️ 설정 파일 형식 확인이 필요합니다. (경고 " total "건)`n"
for it in items {
msg .= "`n[" it.label "]"
for w in it.warnings {
if (A_Index > 5) {
msg .= "`n - 외 " (it.warnings.Length - 5) "건"
break
}
msg .= "`n - " w
}
}
msg .= "`n`n잘못된 줄은 무시하거나 기본값으로 처리했습니다. ('멈춥니다'라고 적힌 항목은 고칠 때까지 그 작업이 멈춥니다)"
. "`n설정 파일을 고쳐 저장하면 다음 사용 때 반영됩니다. (전체 목록: logs 폴더의 실행 로그)"
}
IsConfirming := true
try MsgBox(msg, missing ? "설정 파일 없음" : "설정 파일 형식 확인", "Icon! 0x40000")
finally IsConfirming := false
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
SettingsSectionNames(fileText) {
names := Map()
Loop Parse, fileText, "`n", "`r" {
if !InStr(A_LoopField, "=====")
continue
if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$", &m)
names[m[1]] := true
}
return names
}
ParseSymptomList(text) {
parsed := [], warnings := []
lineNo := 0
Loop Parse, text, "`n", "`r" {
lineNo++
line := Trim(A_LoopField)
if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
continue
if (eqPos := InStr(line, "=")) {
dispName := Trim(SubStr(line, 1, eqPos - 1))
kw       := Trim(SubStr(line, eqPos + 1))
if (dispName != "")
parsed.Push({ name: dispName, keyword: (kw != "" ? kw : dispName) })
else
warnings.Push(lineNo "번째 줄: '=' 앞의 표시명이 비어 있어 무시했습니다")
} else {
parsed.Push({ name: line, keyword: line })
}
}
if (parsed.Length == 0)
warnings.Push("읽을 수 있는 증상이 없어 기존 목록을 그대로 사용합니다")
else if (parsed.Length > 11)
warnings.Push("증상이 " parsed.Length "개입니다. 팝업에는 F1~F11 (11개)까지만 표시됩니다")
return { data: parsed, warnings: warnings }
}
ApplySymptomList(data) {
global SymptomList
if (data.Length == 0)
return false
SymptomList := data
return true
}
ParseSendMessage(raw) {
mode := "", newTitle := "", newBody := "", isFirstBody := true
hasTitleHeader := false, hasBodyHeader := false
optLineCnt := 0, optLineFirst := "", codeLineFirst := "", secLineNo := 0
Loop Parse, raw, "`n", "`r" {
line := A_LoopField
trimmed := Trim(line)
secLineNo++
if (codeLineFirst == "" && (codeKind := SettingsCodeTrace(trimmed)) != "")
codeLineFirst := secLineNo "번째 줄(" codeKind ")"
else if ((optKey := OptionLineKey(trimmed)) != "") {
if (optLineCnt++ == 0)
optLineFirst := secLineNo "번째 줄 '" optKey "'"
}
if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
continue
if (trimmed == "[제목]") {
mode := "title", hasTitleHeader := true
continue
}
if (trimmed == "[내용]") {
mode := "body", hasBodyHeader := true
isFirstBody := true
continue
}
if (mode == "title" && trimmed != "" && newTitle == "") {
newTitle := trimmed
} else if (mode == "body") {
if (isFirstBody) {
if (trimmed == "")
continue
newBody := line
isFirstBody := false
} else {
newBody .= "`n" line
}
}
}
warnings := []
problem := ""
if (optLineCnt) {
warnings.Push("[옵션] 줄 " optLineCnt "개가 발송문구에 섞여 있습니다 (처음: " optLineFirst ") - '===== [옵션] =====' 줄이 빠졌거나 틀린 것 같습니다."
. " 옵션 줄을 '===== [옵션] =====' 줄과 함께 파일 맨 위(첫 '===== [제품매핑] =====' 줄 위)로 옮겨 주세요. (고칠 때까지 F3는 제목·내용을 입력하지 않고 멈춥니다)")
problem := "옵션 줄"
}
if (codeLineFirst != "") {
warnings.Push("스크립트 코드 줄이 발송문구에 섞여 있습니다 (처음: " codeLineFirst ") - 코드를 설정 파일에 붙여 넣은 것 같습니다."
. " 메모장 Ctrl+Z로 되돌리거나 덧붙은 코드를 지워 주세요. (고칠 때까지 F3는 제목·내용을 입력하지 않고 멈춥니다)")
problem .= (problem != "" ? "·" : "") "스크립트 코드"
}
if (!hasTitleHeader || newTitle == "")
warnings.Push("[제목] 아래 제목이 없어 기존 제목을 사용합니다")
if (!hasBodyHeader || Trim(newBody, " `t`r`n") == "")
warnings.Push("[내용] 아래 본문이 없어 기존 본문을 사용합니다")
return { data: { title: newTitle, body: newBody, problem: problem }, warnings: warnings }
}
ApplySendMessage(d) {
global SendTitleText, SendContentText, SendMsgProblem
if (d.title != "")
SendTitleText := d.title
if (Trim(d.body, " `t`r`n") != "")
SendContentText := RTrim(d.body, "`r`n")
SendMsgProblem := d.HasOwnProp("problem") ? d.problem : ""
return true
}
SettingsCodeTrace(line) {
if (line == "")
return ""
c1 := SubStr(line, 1, 1)
if (c1 == "#" && RegExMatch(line, "i)^#Requires\s+AutoHotkey"))
return "#Requires AutoHotkey"
if (c1 == ";" && RegExMatch(line, "^;\s*={20,}\s*$"))
return "'; =====' 구분 주석"
if (c1 == "g" && RegExMatch(line, "^global\s+[A-Za-z_]\w*\s*(?::=|,|$)"))
return "global 선언"
if (InStr(line, "::") && RegExMatch(line, "^[~*$!^+#<>]*[A-Za-z0-9_]+(?:\s+&\s+[~*$]*[A-Za-z0-9_]+)?(?:\s+up)?::"))
return "단축키 줄"
return ""
}
ParseHistoryTemplates(fileText) {
result := Map(), warnings := []
currentKey := "", currentTitle := "", currentBody := "", isFirstBodyLine := true
lineNo := 0, orphanWarned := false
tplNo := 0
Loop Parse, fileText, "`n", "`r" {
lineNo++
line := A_LoopField
trimmed := Trim(line)
if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
continue
if (SubStr(trimmed, 1, 1) == "[" && (closeIdx := InStr(trimmed, "]"))) {
keyPart := StrUpper(Trim(SubStr(trimmed, 2, closeIdx - 2)))
if (StrLen(keyPart) <= 3 && !RegExMatch(keyPart, "[\x{AC00}-\x{D7A3}]")) {
if (currentKey != "") {
b := Trim(currentBody, "`r`n")
result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
if ((tw := TemplateTagWarning(tplNo, currentKey, result[currentKey].body)) != "")
warnings.Push(tw)
}
tplNo++
if (result.Has(keyPart))
warnings.Push(lineNo "번째 줄: [" keyPart "] 단축키가 중복되어 아래쪽 내용을 사용합니다")
if !RegExMatch(keyPart, "^F([1-9]|1[0-2])$")
warnings.Push(lineNo "번째 줄: [" keyPart "] 는 팝업에서 선택할 수 없는 단축키입니다 (F1~F12만 가능)")
currentKey   := keyPart
currentTitle := Trim(SubStr(trimmed, closeIdx + 1))
if (currentTitle == "")
currentTitle := "항목 " currentKey
currentBody := ""
isFirstBodyLine := true
continue
}
}
if (currentKey != "") {
if (isFirstBodyLine) {
currentBody := line
isFirstBodyLine := false
} else {
currentBody .= "`n" line
}
} else if (trimmed != "" && !orphanWarned) {
warnings.Push(lineNo "번째 줄: [F1] 같은 단축키 머리줄보다 앞에 있는 내용은 무시됩니다")
orphanWarned := true
}
}
if (currentKey != "") {
b := Trim(currentBody, "`r`n")
result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
if ((tw := TemplateTagWarning(tplNo, currentKey, result[currentKey].body)) != "")
warnings.Push(tw)
}
return { data: result, warnings: warnings }
}
ApplyHistoryTemplates(data) {
global HistoryTemplates
HistoryTemplates := data
return true
}
ParseProductMap(text) {
result := Map(), warnings := []
lineNo := 0
Loop Parse, text, "`n", "`r" {
lineNo++
line := Trim(A_LoopField)
if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
continue
if (InStr(line, "제품군") && InStr(line, "검색단어"))
continue
if InStr(line, "`t")
parts := StrSplit(RTrim(LTrim(A_LoopField), " "), "`t")
else if InStr(line, "=")
parts := StrSplit(line, "=")
else if InStr(line, ",")
parts := StrSplit(line, ",")
else
parts := StrSplit(RegExReplace(line, "[\t\s]+", " "), " ")
k := Trim(parts[1])
if (k == "") {
warnings.Push(lineNo "번째 줄: 제품군 이름이 비어 있어 무시했습니다")
continue
}
midCat := (parts.Length >= 2 && Trim(parts[2]) != "") ? Trim(parts[2]) : k
midIdx := 1
subIdx := 1
PosCol(i, label) {
v := Trim(parts[i])
if (v != "" && !ToIndex(v, 0))
warnings.Push(lineNo "번째 줄(" k "): " label " '" v "'가 1 이상의 숫자가 아니어서 1로 처리합니다")
return ToIndex(v, 1)
}
if (parts.Length >= 4) {
midIdx := PosCol(3, "제품중위치")
subIdx := PosCol(4, "제품소위치")
} else if (parts.Length == 3) {
subIdx := PosCol(3, "제품소위치")
}
if (result.Has(k))
warnings.Push(lineNo "번째 줄: 제품군 '" k "'이(가) 중복되어 아래쪽 값을 사용합니다")
result[k] := { mid: midCat, midIndex: midIdx, subIndex: subIdx }
}
if (result.Count == 0)
warnings.Push("읽을 수 있는 매핑이 없습니다 (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)")
return { data: result, warnings: warnings }
}
ApplyProductMap(data) {
global ProductMap
ProductMap := data
return true
}
OptionSpecs() {
static specs := [
{ key: "팝업투명도", kind: "num",   def: 225,      min: 120, max: 255 },
{ key: "HUD투명도",  kind: "num",   def: 170,      min: 60,  max: 255 },
{ key: "추천대기초", kind: "num",   def: 20,       min: 5,   max: 120 },
{ key: "기본검색어", kind: "text",  def: "정수기" },
{ key: "로그",       kind: "onoff", def: "" },
{ key: "로그보관일", kind: "num",   def: 14,       min: 1,   max: 365 } ]
return specs
}
ParseOptions(text) {
data := Map(), warnings := []
lookup := Map(), lookup.CaseSense := "Off"
keyList := ""
for s in OptionSpecs() {
lookup[s.key] := s
keyList .= (keyList != "" ? ", " : "") s.key
}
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
case "text":
data[s.key] := (v != "") ? v : s.def
case "onoff":
if RegExMatch(v, "i)^(켜기|켬|켜짐|on|1|true)$")
data[s.key] := true
else if RegExMatch(v, "i)^(끄기|끔|꺼짐|off|0|false)$")
data[s.key] := false
else {
warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) '켜기'·'끄기'가 아니어서 무시하고 hud_config.ini 설정을 따릅니다")
if data.Has(s.key)
data.Delete(s.key)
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
OptionLineKey(line) {
line := Trim(line)
if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
return ""
if !(eqPos := InStr(line, "="))
return ""
k := RegExReplace(Trim(SubStr(line, 1, eqPos - 1)), "\s+")
if (k == "")
return ""
for s in OptionSpecs() {
if (s.key = k)
return s.key
}
return ""
}
StrayOptionLinesNote(fileText) {
seenSection := false, inSecCnt := 0, topCnt := 0, firstKey := ""
Loop Parse, fileText, "`n", "`r" {
if !InStr(A_LoopField, "=")
continue
if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$") {
seenSection := true
continue
}
if ((k := OptionLineKey(A_LoopField)) == "")
continue
if (firstKey == "")
firstKey := k
if (seenSection)
inSecCnt++
else
topCnt++
}
total := inSecCnt + topCnt
if (!total)
return ""
fix := " 옵션 줄들 바로 위에 '===== [옵션] =====' 줄을 넣어 주세요 (파일 맨 위, 첫 '===== [제품매핑] =====' 줄 위 / 줄 맨 앞 ';'와 '=' 개수 확인)."
if (inSecCnt)
return "'===== [옵션] =====' 줄이 없어 옵션 줄(" firstKey " 등 " total "줄)이 다른 구역에 들어갔습니다. 옵션은 기본값으로 동작합니다." fix
return "'===== [옵션] =====' 줄이 없어 맨 위의 옵션 줄(" firstKey " 등 " total "줄)이 적용되지 않았습니다. 옵션은 기본값으로 동작합니다." fix
}
ApplyOptions(data) {
global HudAlpha, HudGui, DefaultSearchTerm, RecommendWaitSec, LogEnabled, LogEnabledIni, LogKeepDays
static lastSummary := ""
popupA := OptionValue(data, "팝업투명도")
hudA   := OptionValue(data, "HUD투명도")
recSec := OptionValue(data, "추천대기초")
term   := OptionValue(data, "기본검색어")
keep   := OptionValue(data, "로그보관일")
logOn  := data.Has("로그") ? data["로그"] : LogEnabledIni
PopupManager.Alpha := popupA
if (hudA != HudAlpha) {
HudAlpha := hudA
if (HudGui != "")
try WinSetTransparent(HudAlpha, HudGui)
}
RecommendWaitSec  := recSec
DefaultSearchTerm := term
LogKeepDays       := keep
summary := "팝업투명도 " popupA " · HUD투명도 " hudA " · 추천대기초 " recSec " · 기본검색어 " term
. " · 로그 " (logOn ? "켜기" : "끄기") (data.Has("로그") ? "" : "(hud_config)") " · 로그보관일 " keep
first   := (lastSummary == "")
changed := (summary != lastSummary) && (!first || data.Count > 0)
lastSummary := summary
if (changed && logOn)
LogEnabled := true
if (changed && (logOn || !first))
Log("CFG  [옵션] 적용: " summary)
LogEnabled := logOn
return true
}
LoadOptions() {
global Configs
if (!IsObject(Configs) || !Configs.HasOwnProp("Option"))
return
try Configs.Option.Load()
catch Any as e
try Log("CFG  [옵션] 읽기 오류: " e.Message)
}
TemplateValueTags() {
static tagMap := Map(
"{계약번호}", "contract", "{contract}", "contract",
"{제품군}",   "product",  "{product}",  "product",
"{고객명}",   "name",     "{이름}",     "name",
"{전화번호}", "phone",    "{인입번호}", "phone")
return tagMap
}
TemplateEnterTags() {
static tags := ["{엔터}", "{줄바꿈}", "{enter}", "\n"]
return tags
}
ApplyTemplateVars(body) {
global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber
vals := Map("contract", CurrentContractNo, "product", CurrentProductGroup
, "name", CurrentCustomerName,   "phone",   CurrentPhoneNumber)
for tag, key in TemplateValueTags()
body := StrReplace(body, tag, vals[key])
for tag in TemplateEnterTags()
body := StrReplace(body, tag, "`n")
return body
}
UnknownTemplateTags(text) {
static known := 0
if !known {
known := Map()
for tag in TemplateValueTags()
known[StrLower(tag)] := true
for tag in TemplateEnterTags()
known[StrLower(tag)] := true
}
out := [], seen := Map(), pos := 1
while (pos := RegExMatch(text, "\{([A-Za-z\x{AC00}-\x{D7A3}]+)\}", &m, pos)) {
low := StrLower(m[0])
if (!known.Has(low) && !seen.Has(low)) {
seen[low] := true
out.Push(m[0])
}
pos += m.Len[0]
}
return out
}
TemplateTagHelp() {
static help := ""
if (help == "") {
ko := "", en := "", nl := ""
for tag in TemplateValueTags() {
if RegExMatch(tag, "[\x{AC00}-\x{D7A3}]")
ko .= " " tag
else
en .= " " tag
}
for tag in TemplateEnterTags()
nl .= " " tag
help := Trim(ko) " " Trim(en) " / 줄바꿈:" nl
}
return help
}
TemplateTagWarning(no, key, body) {
unknown := UnknownTemplateTags(body)
if !unknown.Length
return ""
list := ""
for t in unknown {
if (A_Index > 3) {
list .= " 외 " (unknown.Length - 3) "개"
break
}
list .= (A_Index > 1 ? ", " : "") t
}
lastCh := SubStr(list, -1)
c := Ord((lastCh == "}") ? SubStr(list, -2, 1) : lastCh)
josa := (c >= 0xAC00 && c <= 0xD7A3) ? (Mod(c - 0xAC00, 28) ? "은" : "는") : "은(는)"
return no "번째 이력셋 [" key "]: " list josa " 알 수 없는 태그라 글자 그대로 붙습니다 (쓸 수 있는 태그: " TemplateTagHelp() ")"
}
GetTemplate(key) {
global HistoryTemplates, CurrentContractNo, CurrentProductGroup
Configs.History.Load()
keyStr := StrUpper(String(key))
if HistoryTemplates.Has(keyStr)
return ApplyTemplateVars(HistoryTemplates[keyStr].body)
contract := CurrentContractNo
product  := CurrentProductGroup
Switch keyStr {
Case "F1": return "[효성] " contract
Case "F2": return "[효성] " contract "`n문의내용 : 납부정보 변경`n처리내용 : 변경 완료"
Case "F3": return "[효성] " contract "`n문의내용 : 케어십 해지`n처리내용 : 해지 완료"
Case "F4": return (product != "" ? product " " : "") "납부변경 완료하였습니다."
Case "F5": return "★[구독 미완료 양식]`n① 계약자와 관계 (본인 여부) : 본인`n② 계약정보 확인 여부 : Y`n③ 연락처 : 전1`n④ 계약유형 : 구독`n⑤ 업무유형 : 구독해지`n⑥ 문의내용 : " contract " / "
Default:   return ""
}
}
ToIndex(v, def := 1) {
v := Trim(v)
return (IsNumber(v) && Integer(v) > 0) ? Integer(v) : def
}
GetProductInfo(rawName) {
global ProductMap, DefaultSearchTerm
rawName := Trim(rawName)
if (rawName != "" && ProductMap.Has(rawName))
return ProductMap[rawName]
return { mid: (rawName != "" ? rawName : DefaultSearchTerm), midIndex: 1, subIndex: 1, unmapped: (rawName != "") }
}
ProductLogLabel(prodInfo) => (prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) ? "(매핑 없는 제품군)" : prodInfo.mid
ProductMapName(rawName) {
global ProductMap
rawName := Trim(rawName)
return (rawName != "" && ProductMap.Has(rawName)) ? rawName : ""
}
ProductCellLooksWrong(val) {
val := Trim(val, " `t`r`n")
if (val == "")
return false
info := GetProductInfo(val)
return (info.HasOwnProp("unmapped") && info.unmapped && RegExMatch(val, "^[\d０-９\s\-./:,%₩￦]+$")) ? true : false
}
ProductPosHint(groupName, pos, rows, fresh := true) {
if (groupName == "" || !fresh)
return ""
if !(UIAHelper.lastScanOk && !UIAHelper.treeMixed && !UIAHelper.treeScrolled && !UIAHelper.treeClippedBelow && rows > 0 && rows < pos)
return ""
return "`n제품군 「" groupName "」의 위치값(" pos ")이 지금 목록 행 수(" rows ")보다 큽니다."
. "`n세일즈포스 목록이 바뀌었으면 HK_설정.txt [제품매핑]의 그 줄을 고쳐 주세요."
}
class PopupManager {
static ActiveId   := ""
static ActiveGui  := ""
static KeyMap     := Map()
static ToggleKeys := Map()
static OnCancel   := ""
static HeldKeys   := Map()
static BusyCount  := 0
static ActionKey  := ""
static Alpha      := 225
static ShownTick  := 0
static IsOpen => (this.ActiveId != "" && this.ActiveGui != "")
static Busy => (this.BusyCount > 0)
static IsActive(id) => (this.IsOpen && this.ActiveId == id)
static Show(config) {
id := config.HasOwnProp("id") ? config.id : "popup"
if (this.IsActive(id)) {
this.Cancel()
return false
}
prevCancel := this.IsOpen ? this.OnCancel : ""
this.Close()
LoadOptions()
width      := config.HasOwnProp("width")      ? config.width      : 380
title      := config.HasOwnProp("title")      ? config.title      : "Menu"
header     := config.HasOwnProp("header")     ? config.header     : ""
noActivate := config.HasOwnProp("noActivate") ? config.noActivate : true
posOpt     := config.HasOwnProp("posOpt")     ? config.posOpt     : "Center"
footer     := config.HasOwnProp("footer")     ? config.footer     : "[Esc] 취소 / 닫기"
opt := "+AlwaysOnTop -Caption +Border +ToolWindow" (noActivate ? " +E0x08000000" : "")
g := Gui(opt, title)
g.OnEvent("Close", (gObj, *) => PopupManager.OnGuiClose(gObj))
g.BackColor := "1E1E1E"
g.SetFont("s11 bold cWhite", "Malgun Gothic")
g.Add("Text", "x15 y12 w" (width - 30) " c4FC3F7 Center", header)
g.SetFont("s10 norm cWhite", "Malgun Gothic")
this.ActiveId   := id
this.ActiveGui  := g
this.KeyMap     := Map()
this.ToggleKeys := Map()
this.OnCancel   := config.HasOwnProp("onCancel") ? config.onCancel : ""
if (config.HasOwnProp("toggleKey") && config.toggleKey != "")
this.ToggleKeys[StrUpper(String(config.toggleKey))] := true
this.HeldKeys := Map()
Loop 12 {
if GetKeyState("F" A_Index, "P")
this.HeldKeys["F" A_Index] := true
}
if (this.HeldKeys.Count)
SetTimer(PopupHeldKeysTick, 30)
curY := 42
if (config.HasOwnProp("rows")) {
for row in config.rows {
if (row.HasOwnProp("gap")) {
curY += row.gap
continue
}
if (row.HasOwnProp("section")) {
g.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
g.Add("Text", "x15 y" curY " w" (width - 30) " Center", row.section)
g.SetFont("s10 norm cWhite", "Malgun Gothic")
curY += (row.HasOwnProp("stepY") ? row.stepY : 26)
continue
}
fontOpt := row.HasOwnProp("fontOpt") ? row.fontOpt : "s10 norm"
color   := row.HasOwnProp("color")   ? row.color   : "White"
indent  := row.HasOwnProp("indent")  ? row.indent  : 20
align   := row.HasOwnProp("align")   ? (" " row.align) : ""
stepY   := row.HasOwnProp("stepY")   ? row.stepY   : 28
ctrlW   := width - indent - 20
g.SetFont(fontOpt " c" color, "Malgun Gothic")
g.Add("Text", "x" indent " y" curY " w" ctrlW align, row.text)
g.SetFont("s10 norm cWhite", "Malgun Gothic")
curY += stepY
if (row.HasOwnProp("key") && row.key != "" && row.HasOwnProp("action"))
this.KeyMap[StrUpper(String(row.key))] := row.action
}
}
g.SetFont("s9 c888888", "Malgun Gothic")
g.Add("Text", "x15 y" (curY + 6) " w" (width - 30) " Center", footer)
g.Show("w" width " h" (curY + 36) (noActivate ? " NA" : "") " " posOpt)
this.ShownTick := A_TickCount
try WinSetTransparent(this.Alpha, g)
if (prevCancel != "")
prevCancel()
return true
}
static Close() {
g := this.ActiveGui
this.ActiveId   := ""
this.ActiveGui  := ""
this.KeyMap     := Map()
this.ToggleKeys := Map()
this.OnCancel   := ""
this.HeldKeys   := Map()
this.ShownTick  := 0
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
static HandleKey(k) {
if (!this.IsOpen)
return false
keyStr := StrUpper(String(k))
if (this.HeldKeys.Has(keyStr))
return true
if (this.KeyMap.Has(keyStr)) {
fn := this.KeyMap[keyStr]
popId := this.ActiveId
popAge := this.ShownTick ? ("뜬 뒤 " FmtMs(A_TickCount - this.ShownTick)) : "뜬 시각 모름"
this.Close()
this.BusyCount += 1
prevKey := this.ActionKey, this.ActionKey := keyStr
try {
Log("POP  팝업 키 " keyStr " (id=" popId ", " popAge ")")
fn()
} finally {
this.BusyCount -= 1
this.ActionKey := prevKey
}
return true
}
if (this.ToggleKeys.Has(keyStr)) {
this.Close()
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
if !GetKeyState(k, "P")
held.Delete(k)
if (!held.Count)
SetTimer(PopupHeldKeysTick, 0)
}
BindAction(fn, args*) => (*) => fn(args*)
ShowHistoryMenu() {
global PrevHwnd, HistoryTemplates, IsMacroRunning, IsConfirming
global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber
if (IsMacroRunning || IsConfirming)
return
if PopupManager.IsActive("history") {
PopupManager.Close()
return
}
Configs.History.Load()
PrevHwnd := WinActive("A")
contract := CurrentContractNo   != "" ? CurrentContractNo   : "(계약번호)"
product  := CurrentProductGroup != "" ? CurrentProductGroup : "(제품군)"
FormatTitle(t) {
t := StrReplace(t, "{계약번호}", contract)
t := StrReplace(t, "{contract}", contract)
t := StrReplace(t, "{제품군}",   product)
t := StrReplace(t, "{product}",  product)
return t
}
orderedKeys := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
shown := Map()
rows  := []
for k in orderedKeys {
if HistoryTemplates.Has(k) {
rows.Push({
key: k,
text: "[" k "]  " FormatTitle(HistoryTemplates[k].title),
action: BindAction(PasteHistoryTemplateKey, k)
})
shown[k] := true
}
}
for k, v in HistoryTemplates {
if !shown.Has(k) {
rows.Push({
key: k,
text: "[" k "]  " FormatTitle(v.title),
action: BindAction(PasteHistoryTemplateKey, k)
})
shown[k] := true
}
}
if (shown.Count == 0 && HistoryTemplates.Count == 0) {
fallbackItems := [
{ k: "F1", label: "[F1]  [효성] " contract },
{ k: "F2", label: "[F2]  [효성] 납부정보 변경" },
{ k: "F3", label: "[F3]  [효성] 케어십 해지" },
{ k: "F4", label: "[F4]  " product " 납부변경 완료" }
]
for item in fallbackItems {
rows.Push({
key: item.k,
text: item.label,
action: BindAction(PasteHistoryTemplateKey, item.k)
})
shown[item.k] := true
}
}
maxTplNum := 0
for k in shown {
if RegExMatch(k, "^F(\d+)$", &m) {
n := Integer(m[1])
if (n > maxTplNum)
maxTplNum := n
}
}
if (shown.Count > maxTplNum)
maxTplNum := shown.Count
varActions := ["name", "phone", "no", "reset"]
freeKeys := []
for pass in [1, 2] {
Loop 12 {
n := A_Index
if ((pass == 1) ? (n > maxTplNum) : (n <= maxTplNum)) && !shown.Has("F" n)
freeKeys.Push("F" n)
}
}
rows.Push({ gap: 6 })
rows.Push({ section: "=== 📌 상담 세션 변수 입력 / 초기화 ===", stepY: 26 })
dispName  := CurrentCustomerName != "" ? CurrentCustomerName : "(비어있음)"
dispPhone := CurrentPhoneNumber  != "" ? CurrentPhoneNumber  : "(비어있음)"
dispNo    := CurrentContractNo   != "" ? CurrentContractNo   : "(비어있음)"
varKeys := []
for idx, act in varActions {
k := (idx <= freeKeys.Length) ? freeKeys[idx] : ""
label := (k != "") ? "[" k "]" : "[ - ]"
if (k != "")
varKeys.Push(k)
Switch act {
Case "name":
rows.Push({ key: k, text: label "   이름     : " dispName,  stepY: 26, action: BindAction(VarPick, "name") })
Case "phone":
rows.Push({ key: k, text: label "   전화번호 : " dispPhone, stepY: 26, action: BindAction(VarPick, "phone") })
Case "no":
rows.Push({ key: k, text: label "   계약번호 : " dispNo,    stepY: 26, action: BindAction(VarPick, "no") })
Case "reset":
rows.Push({ key: k, text: label "  🧹 변수삭제 (전체 초기화)", color: "FF8A80", stepY: 26, action: BindAction(VarPick, "reset") })
}
}
tplKeys := []
Loop 12 {
if shown.Has("F" A_Index)
tplKeys.Push("F" A_Index)
}
footerTpl := (tplKeys.Length) ? "[" FKeyListText(tplKeys) "] 이력셋" : ""
footerVar := (varKeys.Length) ? "[" FKeyListText(varKeys) "] 변수" : ""
footerStr := (footerTpl != "" ? footerTpl "  |  " : "") (footerVar != "" ? footerVar "  |  " : "") "[Esc] 닫기"
PopupManager.Show({
id: "history",
title: "이력셋 & 상담 변수",
header: "=== 📋 이력셋 템플릿 선택 ===",
width: 380,
footer: footerStr,
rows: rows
})
}
FKeyListText(keys) {
isRun := (keys.Length >= 2)
for i, k in keys
if (i > 1 && Integer(SubStr(k, 2)) != Integer(SubStr(keys[i - 1], 2)) + 1)
isRun := false
if (isRun)
return keys[1] "~" keys[keys.Length]
s := ""
for k in keys
s .= (A_Index > 1 ? "·" : "") k
return s
}
PasteHistoryTemplateKey(keyStr) {
text := GetTemplate(keyStr)
if (text != "")
PasteToWorkWindow(text, "이력셋", 50, 100, 150, 80)
}
VarPick(which) {
global CurrentCustomerName, CurrentPhoneNumber, CurrentContractNo
if (which == "reset") {
ResetSessionVariables()
Tip("🧹 상담 세션 변수가 모두 삭제되었습니다!", 2000)
WaitSelectKeysUpAbsorb("변수삭제")
return
}
text := (which == "name") ? CurrentCustomerName : (which == "phone") ? CurrentPhoneNumber : CurrentContractNo
if (text == "") {
Tip("⚠️ 저장된 변수 값이 없습니다.", 1500)
WaitSelectKeysUpAbsorb("빈 변수 안내")
return
}
PasteToWorkWindow(text, "변수", 30, 50, 80, 0)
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
global CurrentProductGroup
prod := Trim(CurrentProductGroup)
prodPreview := (prod != "" ? StrReplace(FitOneLine(prod, 7), "&", "&&") " " : "") "납부방법 변경 완료 하였습니다."
PopupManager.Show({
id: "sendopt",
title: "발송 문구 선택",
header: "=== 📨 발송 문구 선택 (F3) ===",
width: 380,
footer: "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기",
onCancel: (*) => Tip("❌ 발송업무 취소됨", 1000),
rows: [
{ text: "포함 문구: " prodPreview, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
{ key: "F1", text: "[F1]  미포함",                                 color: "4FC3F7", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, false) },
{ key: "F2", text: "[F2]  납부방법 변경 포함",                     color: "81C784", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, false) },
{ key: "F3", text: "[F3]  미포함 (보내기 + 변수삭제)",             color: "FFAB91", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, true, true) },
{ key: "F4", text: "[F4]  납부방법 변경 포함 (보내기 + 변수삭제)", color: "FF8A80", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, true, true) }
]
})
}
ShowSymptomMenu(ownerHwnd := 0) {
global SymptomList, Step3Context
Configs.Symptom.Load()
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
onCancel: (*) => (RestoreStep3Clipboard(), Step3Context := {}, Tip("❌ 취소됨 (증상 선택)`n`n" F2ProgText(), 3000)),
rows: rows
})
}
SymptomMenuInfoRows(ctx) {
rows := []
if !IsObject(ctx)
return rows
midName := ctx.HasOwnProp("midName") ? Trim(ctx.midName) : ""
subName := ctx.HasOwnProp("subName") ? Trim(ctx.subName) : ""
static unsure := " (선택 확인 못 함)"
midUnsure := (ctx.HasOwnProp("midSt") && ctx.midSt != 1)
subUnsure := (ctx.HasOwnProp("subSt") && ctx.subSt != 1)
if (midName != "")
rows.Push({ text: "(중) " StrReplace(FitOneLine(midName, midUnsure ? 12 : 22), "&", "&&") (midUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
if (subName != "")
rows.Push({ text: "(소) " StrReplace(FitOneLine(subName, subUnsure ? 12 : 22), "&", "&&") (subUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
prodInfo := (ctx.HasOwnProp("prodInfo") && IsObject(ctx.prodInfo)) ? ctx.prodInfo : 0
if (prodInfo && prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) {
warnLines := [
"⚠ 「" StrReplace(FitOneLine(prodInfo.HasOwnProp("mid") ? prodInfo.mid : "", 20), "&", "&&") "」",
"제품군은 [제품매핑]에 없어 1번째 항목을 골랐습니다.",
"다르면 Esc 후 직접 선택하세요.",
"설정 예: 제품군<탭>검색단어<탭>1<탭>1"
]
warnText := ""
for ln in warnLines
warnText .= (A_Index > 1 ? "`n" : "") ln
if (rows.Length)
rows.Push({ gap: 4 })
rows.Push({ text: warnText, fontOpt: "s9 norm", color: "FFD54F", stepY: warnLines.Length * 16 + 8 })
}
if (rows.Length)
rows.Push({ gap: 6 })
return rows
}
FitOneLine(s, maxLen) {
s := Trim(RegExReplace(String(s), "[\r\n\t]+", " "))
return (StrLen(s) > maxLen) ? RTrim(SubStr(s, 1, maxLen - 1)) "…" : s
}
SelectSymptom(num) {
global SymptomList, Step3Context, IsMacroRunning, IsConfirming
if (num < 1 || num > SymptomList.Length)
return
selected := SymptomList[num]
if !(Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
return
if (IsMacroRunning || IsConfirming) {
Log("F2   다른 자동화 진행 중 -> 증상 입력(2부)을 미루고 끝난 뒤 증상 선택 창 다시 열기")
Tip("⏳ 다른 자동화가 진행 중이라 증상 입력을 미뤘습니다.`n끝나면 증상 선택 창이 다시 열립니다.", 2500)
SetTimer(ReopenSymptomMenuWhenIdle, -300)
return
}
ProcessStep3_Part2_Symptom(selected)
}
ReopenSymptomMenuWhenIdle() {
global IsMacroRunning, IsConfirming, Step3Context
if !(Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
return
if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || A_IsSuspended) {
SetTimer(ReopenSymptomMenuWhenIdle, -300)
return
}
ShowSymptomMenu(Step3Context.chromeHwnd)
}
PasteToWorkWindow(text, what, relMs, clipMs, actMs, preMs) {
global PrevHwnd, Step4ClipBakText, Step4ClipBakAll
if !CanStartMacro()
return
BeginMacro(what " 붙여넣기")
runResult := ""
try {
Step4ClipBakText := A_Clipboard
Step4ClipBakAll  := ClipboardAll()
A_Clipboard := text
ClipWait(0.8)
clipTick := A_TickCount
actTick := 0
if !WinActive("ahk_id " PrevHwnd) {
if (preMs)
Sleep(preMs)
ActivateWin(PrevHwnd, 1)
actTick := A_TickCount
}
ReleaseModifiers(relMs, true)
Sleep(Max(0, clipMs - (A_TickCount - clipTick)))
if (actTick)
Sleep(Max(0, actMs - (A_TickCount - actTick)))
if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
Log("PASTE 작업 창이 활성 창이 아니어서 " what " 붙여넣기 생략")
runResult := "중단 - 작업 창이 앞에 없어 붙여넣지 않음"
RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText, "⚠️ 작업 창이 앞에 있지 않아 붙여넣지 않았습니다.`n붙여넣을 칸을 클릭한 뒤 F4로 다시 선택해주세요.", 3000)
WaitSelectKeysUp()
return
}
res := PasteAndConfirm(text, 350, true, 100)
runResult := (res == 0) ? "완료(붙여넣기 확인 안 됨)" : "완료"
RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText, (res == 0) ? "⚠️ 붙여넣기가 확인되지 않았습니다. 입력칸 내용을 확인해주세요." : "", 3000)
WaitSelectKeysUp()
} finally {
Step4ClipBakText := "", Step4ClipBakAll := ""
EndMacro(runResult)
}
}
WaitSelectKeysUp() {
Loop 12 {
if GetKeyState("F" A_Index, "P")
KeyWait("F" A_Index, "T1")
}
}
CreateHudGui() {
global HudGui, HudTextCtrl, HudIniFile, HudAlpha
if (HudGui != "")
return
HudGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner +E0x08000000", "CounselingHUD")
HudGui.BackColor := "141414"
HudGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
HudTextCtrl := HudGui.Add("Text", "x8 y6 w424 cWhite Center", "📌 [대기] 상담 정보 없음 (드래그로 이동 가능)")
OnMessage(0x0201, OnHudLButtonDown)
OnMessage(0x0232, OnHudExitSizeMove)
hudW := 440
hudH := 32
hudPxW := Round(hudW * A_ScreenDPI / 96)
hudPxH := Round(hudH * A_ScreenDPI / 96)
posX := A_ScreenWidth - hudPxW - 145
posY := 0
try {
if FileExist(HudIniFile) {
savedX := IniRead(HudIniFile, "HUD", "X", posX)
savedY := IniRead(HudIniFile, "HUD", "Y", posY)
if (IsNumber(savedX) && IsNumber(savedY)) {
posX := Integer(savedX)
posY := Integer(savedY)
}
}
}
onScreen := false
try {
Loop MonitorGetCount() {
MonitorGet(A_Index, &ml, &mt, &mr, &mb)
if (posX >= ml && posX + hudPxW <= mr && posY >= mt && posY + hudPxH <= mb) {
onScreen := true
break
}
}
}
if (!onScreen) {
if (posX < 0 || posX > A_ScreenWidth - hudPxW)
posX := A_ScreenWidth - hudPxW - 145
if (posY < 0 || posY > A_ScreenHeight - hudPxH)
posY := 0
}
HudGui.Show("x" posX " y" posY " w" hudW " h" hudH " NoActivate")
WinSetTransparent(HudAlpha, HudGui)
UpdateHud()
}
OnHudLButtonDown(wParam, lParam, msg, hwnd) {
global HudGui
if (HudGui != "" && hwnd == HudGui.Hwnd)
PostMessage(0xA1, 2, 0, , "ahk_id " HudGui.Hwnd)
}
OnHudExitSizeMove(wParam, lParam, msg, hwnd) {
global HudGui
if (HudGui != "" && hwnd == HudGui.Hwnd)
SaveHudPosition()
}
SaveHudPosition() {
global HudGui, HudIniFile
if (HudGui == "")
return
try WinGetPos(&currX, &currY, , , "ahk_id " HudGui.Hwnd)
catch
return
try {
IniWrite(currX, HudIniFile, "HUD", "X")
IniWrite(currY, HudIniFile, "HUD", "Y")
} catch {
NoteWriteFail("HUD 위치")
}
}
UpdateHud() {
global HudGui, HudTextCtrl
global CurrentCustomerName, CurrentPhoneNumber, CurrentContractNo, CurrentProductGroup
if (HudGui == "" || HudTextCtrl == "")
return
HudTextCtrl.Value := Format("👤 {1}  |  📞 {2}  |  📋 {3} ({4})"
, CurrentCustomerName != "" ? CurrentCustomerName : "미입력"
, CurrentPhoneNumber  != "" ? CurrentPhoneNumber  : "미입력"
, CurrentContractNo   != "" ? CurrentContractNo   : "미입력"
, CurrentProductGroup != "" ? CurrentProductGroup : "미선택")
}
SetHudVisible(show) {
global HudGui, HudAlpha
if (HudGui == "") {
if (show)
CreateHudGui()
} else if (show) {
HudGui.Show("NoActivate")
WinSetTransparent(HudAlpha, HudGui)
UpdateHud()
} else {
SaveHudPosition()
HudGui.Hide()
}
}
ProcessFirstChromeData() {
global IsMacroRunning, IsWaitingCall, StaleRecheck, CallWaitBasePhone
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
ExtractCustomerInfo(true, false, 0, 0, false, true)
return
}
softHwnd := GetSoftphoneChromeHwnd()
if (!softHwnd) {
MsgBox("⚠️ 소프트폰 창을 찾을 수 없습니다.`n`n[소프트폰 등록 방법]`n1. 소프트폰 크롬 창을 마우스로 클릭하여 활성화`n2. Alt+Q 누름`n3. [F2] 소프트폰 창으로 등록 선택`n`n등록 후 F1을 다시 눌러주세요.", "소프트폰 등록 필요", "Icon!")
return
}
BeginMacro("F1 업무예약·콜대기")
Tip("⏳ [F1] 업무예약·콜대기 누르는 중...", 5000)
runResult := ""
try {
CallWaitBasePhone := ""
sfHwnd := GetTargetChromeHwnd()
minMax := -1, sfTitle := ""
if (sfHwnd) {
try minMax := WinGetMinMax("ahk_id " sfHwnd)
try sfTitle := WinGetTitle("ahk_id " sfHwnd)
}
if (minMax != -1 && !InStr(sfTitle, "CSMS"))
CallWaitBasePhone := UIAHelper.ExtractCustomerInfo(sfHwnd).phone
callWaitRes := UIAHelper.SoftphoneReserveAndCallWait(softHwnd)
if (!callWaitRes && IsMacroRunning) {
Log("RETRY 소프트폰 요소 미발견 -> 0.3초 뒤 1회 다시 스캔")
Sleep(300)
callWaitRes := UIAHelper.SoftphoneReserveAndCallWait(softHwnd)
}
if (!callWaitRes)
UIAHelper.LogNearMiss(softHwnd, "소프트폰 단추", [50000, 50002], ["콜대기", "업무예약"])
runNote := (callWaitRes < 0) ? "콜대기 단추 실행 못 함" : ""
if (callWaitRes && callWaitRes != 2 && !UIAHelper.lastReserveOk)
runNote .= (runNote != "" ? ", " : "") "업무예약 체크 확인 안 됨"
runResult := (callWaitRes == 2) ? "넘김 - 이미 통화중이라 고객정보 추출로"
: (!callWaitRes) ? "중단 - 소프트폰 요소 못 찾음"
: "완료" (runNote != "" ? "(" runNote ")" : "")
} finally {
EndMacro(runResult)
}
if (callWaitRes != 1)
CallWaitBasePhone := ""
if (callWaitRes == 2) {
ExtractCustomerInfo(false)
return
}
if (!callWaitRes) {
Tip("⚠️ 소프트폰 UIA 요소를 찾지 못했습니다. (소프트폰 화면인지 확인해주세요)", 2500)
return
}
StartSoftphoneCallWatcher((callWaitRes < 0 ? "⚠️ '콜대기' 단추를 실행하지 못했습니다. 소프트폰이 콜대기 상태인지 확인해주세요.`n" : "")
. (!UIAHelper.lastReserveOk ? "⚠️ 업무예약 체크가 확인되지 않았습니다. 소프트폰에서 직접 확인해주세요.`n" : ""), softHwnd)
}
IsSoftphoneInCall(softHwnd, &status := "") {
status := ""
if (!softHwnd || !WinExist("ahk_id " softHwnd))
return 0
return UIAHelper.IsSoftphoneInCall(softHwnd, &status)
}
StartSoftphoneCallWatcher(notice := "", startSoftHwnd := 0) {
global IsWaitingCall, WaitCallStartTick, WatchCallPeriod, CallDeferNoticed, CallDeferPending
global CallWaitEscTick, CallWaitSoftMissing, CallWaitSoftMissTick, CallWaitSoftHwnd
global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
IsWaitingCall := true
WaitCallStartTick := A_TickCount
WatchCallPeriod := 200
CallDeferNoticed := false, CallDeferPending := false
CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftMissTick := 0, CallWaitSoftHwnd := startSoftHwnd
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := false
SetTimer(WatchSoftphoneCall, 200)
Tip(notice CallWaitTipText(), 0)
}
StopSoftphoneCallWatcher() {
global IsWaitingCall, CallWaitEscTick, CallWaitSoftMissing, CallWaitSoftHwnd
global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
if (IsWaitingCall)
SetTimer(WatchSoftphoneCall, 0)
IsWaitingCall := false
CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftHwnd := 0
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := false
}
CallWaitCancelStep(sawWait, afterCnt, status) {
if (status == "대기")
return { sawWait: true, afterCnt: 0, stop: false }
if (status == "후처리" && sawWait)
return { sawWait: true, afterCnt: afterCnt + 1, stop: (afterCnt + 1 >= 2) }
return { sawWait: sawWait, afterCnt: 0, stop: false }
}
CallWaitTipText(softMissing := false) {
if (softMissing)
return "⚠️ 소프트폰 창을 찾지 못했습니다. 창이 다시 보이면 계속 감시합니다`n(F1: 즉시 수동 추출 / Esc 두 번: 대기 취소 - 콜대기를 다시 누르려면 Esc 두 번 뒤 F1)"
return "📞 [F1] 콜대기 중... 통화 연결 시 고객정보 자동 추출`n(F1: 즉시 수동 추출 / Esc 두 번: 대기 취소)"
}
CallWaitEsc(now) {
global CallWaitEscTick, CallWaitSoftMissing
if (IsEscDoublePress(CallWaitEscTick, now)) {
CallWaitEscTick := 0
StopSoftphoneCallWatcher()
Tip("❌ [F1] 통화 연결 대기가 취소되었습니다.", 1500)
return true
}
CallWaitEscTick := now
Tip("ℹ️ 콜대기 취소: Esc를 빠르게 두 번 누르세요`n" CallWaitTipText(CallWaitSoftMissing), 0
, "ℹ️ 콜대기 중 Esc 1번 -> 취소하지 않음 (Esc 두 번 안내)")
return false
}
IsEscDoublePress(prevTick, nowTick, windowMs := 500) {
return (prevTick != 0 && nowTick >= prevTick && nowTick - prevTick <= windowMs)
}
CallWaitSoftStep(wasMissing, found) {
if (found)
return wasMissing ? "back" : "ok"
return wasMissing ? "missing" : "lost"
}
WatchSoftphoneCall() {
global IsWaitingCall, IsMacroRunning, IsConfirming, WaitCallStartTick, WatchCallPeriod, CallDeferNoticed, CallDeferPending
global CallWaitSoftMissing, CallWaitSoftMissTick, CallWaitSoftHwnd, LastTip
global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
if (!IsWaitingCall) {
SetTimer(WatchSoftphoneCall, 0)
return
}
if (IsMacroRunning)
return
softHwnd := GetSoftphoneChromeHwnd()
if (!IsWaitingCall)
return
softStep := CallWaitSoftStep(CallWaitSoftMissing, softHwnd != 0)
if (softStep == "lost") {
CallWaitSoftMissing := true, CallWaitSoftMissTick := A_TickCount
CallWaitAfterCnt := 0
Log("F1   소프트폰 창을 찾지 못함 -> 콜대기 감시를 끝내지 않고 창이 다시 보일 때까지 1초마다 확인")
if (!IsWaitingCall)
return
Tip(CallWaitTipText(true), 0)
WatchCallPeriod := 1000, SetTimer(WatchSoftphoneCall, 1000)
return
}
if (softStep == "missing")
return
if (softStep == "back") {
CallWaitSoftMissing := false
softChanged := (CallWaitSoftHwnd != 0 && softHwnd != CallWaitSoftHwnd)
Log("F1   소프트폰 창을 다시 찾음 -> 콜대기 감시를 이어 감 (못 찾은 시간 약 " Round((A_TickCount - CallWaitSoftMissTick) / 1000) "초"
. (softChanged ? " / 새 소프트폰 창(핸들 바뀜) -> 콜대기·업무예약 상태 확인 안내" : "") ")")
if (!IsWaitingCall)
return
CallWaitSoftHwnd := softHwnd
if (softChanged)
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := true
if (softChanged) {
Tip("⚠️ 소프트폰 창이 바뀌었습니다 - 콜대기·업무예약 상태를 확인해 주세요 (다시 누르려면 Esc 두 번 뒤 F1)`n" CallWaitTipText(), 0
, "⚠️ 소프트폰 창 바뀜 -> 콜대기·업무예약 상태 확인 안내")
} else if (IsObject(LastTip) && LastTip.HasOwnProp("msg") && InStr(LastTip.msg, CallWaitTipText(true))) {
Tip(CallWaitTipText(), 0)
}
} else if (!CallWaitSoftHwnd) {
CallWaitSoftHwnd := softHwnd
}
t0 := A_TickCount
softStatus := ""
inCall := IsSoftphoneInCall(softHwnd, &softStatus)
if (!IsWaitingCall)
return
p := Max(200, Min(1000, (A_TickCount - t0) * 2), ((A_TickCount - WaitCallStartTick) > 60000) ? 500 : 0)
if (Abs(p - WatchCallPeriod) >= 100)
WatchCallPeriod := p, SetTimer(WatchSoftphoneCall, p)
busy := (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
if (inCall == 1) {
if (busy) {
if (!CallDeferPending)
Log("F1   통화 연결 감지 - " (IsMacroRunning ? "다른 작업 진행 중" : "선택 팝업·확인창이 열려 있음") "이라 고객정보 기록을 미룸")
CallDeferPending := true
if (!CallDeferNoticed && !IsMacroRunning) {
CallDeferNoticed := true
Tip("📞 통화가 연결되었습니다. 열려 있는 선택 창을 처리(선택 또는 Esc)하면 고객정보를 기록합니다.", 4000)
}
return
}
StopSoftphoneCallWatcher()
ExtractCustomerInfo(true, true)
return
}
if (CallDeferPending && inCall == 0 && !busy) {
if (IsSoftphoneInCall(softHwnd) != 0 || !IsWaitingCall
|| IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
return
StopSoftphoneCallWatcher()
Log("F1   미뤘던 통화가 그 사이 끝남 -> 지금 화면 기준으로 고객정보 1회 기록")
ExtractCustomerInfo(true, false, 0, 0, true)
return
}
if (CallDeferPending)
return
if (CallWaitSoftHwnd && softHwnd != CallWaitSoftHwnd)
CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := true
r := CallWaitCancelStep(CallWaitSawWait, CallWaitAfterCnt, softStatus)
sawNow := (r.sawWait && !CallWaitSawWait)
CallWaitSawWait := r.sawWait, CallWaitAfterCnt := r.afterCnt
if (r.stop) {
if (!IsWaitingCall)
return
StopSoftphoneCallWatcher()
Tip("❌ [F1] 소프트폰이 '후처리'로 바뀌어 콜대기 감시를 끝냈습니다.", 2000)
Log("F1   소프트폰 상태 글자 '대기' -> '후처리' -> 콜대기 감시 끝")
return
}
if (sawNow)
Log("F1   소프트폰 상태 글자 '대기' 확인 -> 소프트폰에서 대기를 취소하면 감시도 끝냄")
else if (!CallWaitSawWait && !CallWaitStatusLogged && (A_TickCount - WaitCallStartTick) > 5000) {
CallWaitStatusLogged := true
Log("F1   소프트폰 상태 글자 '대기'를 5초 동안 확인하지 못함 (" UIAHelper.softStatusCnt ") -> 직접 대기 취소 감지 안 됨")
}
}
ConfirmCallScanTick() {
global IsWaitingCall, IsConfirming, CallDeferPending
if (!IsWaitingCall || !IsConfirming) {
SetTimer(ConfirmCallScanTick, 0)
return
}
if (CallDeferPending)
return
softHwnd := GetSoftphoneChromeHwnd()
t0 := A_TickCount
if (softHwnd && IsSoftphoneInCall(softHwnd) == 1 && IsWaitingCall && IsConfirming) {
CallDeferPending := true
Log("F1   통화 연결 감지 - F2 확인창이 떠 있어 고객정보 기록을 미룸")
return
}
if (IsWaitingCall && IsConfirming)
SetTimer(ConfirmCallScanTick, Max(300, Min(1000, (A_TickCount - t0) * 2)))
}
StartStalePhoneRecheck(targetHwnd, shownPhone, kind := "samePhone") {
global StaleRecheck
StaleRecheck := { active: true, hwnd: targetHwnd, shownPhone: shownPhone, startTick: A_TickCount, checks: 0, kind: kind }
SetTimer(StalePhoneRecheckTick, 500)
if (kind == "noPhone")
Tip("⏳ 상담 화면에 인입번호가 아직 보이지 않습니다. 약 10초간 화면 갱신을 확인합니다.`n(F1: 지금 수동 기록 / Esc: 확인 취소)", 0)
else
Tip("⏳ 화면이 아직 직전 고객(" shownPhone ") 정보입니다. 약 10초간 화면 갱신을 확인합니다.`n(F1: 지금 수동 기록 / Esc: 확인 취소)", 0
, "⏳ 화면이 아직 직전 고객 정보 -> 약 10초간 화면 갱신 확인")
}
IsOldCustomerPhone(phone) {
global CurrentPhoneNumber, LastRecordedPhone, CallWaitBasePhone
return (phone != "" && (phone == CurrentPhoneNumber || phone == LastRecordedPhone || phone == CallWaitBasePhone))
}
StopStalePhoneRecheck() {
global StaleRecheck
SetTimer(StalePhoneRecheckTick, 0)
StaleRecheck.active := false
}
StalePhoneRecheckTick() {
global StaleRecheck, IsMacroRunning
rc := StaleRecheck
if (!rc.active) {
SetTimer(StalePhoneRecheckTick, 0)
return
}
if (IsMacroRunning || PopupManager.IsOpen || PopupManager.Busy) {
rc.checks += 1
return
}
if (A_TimeIdle < 800)
return
rc.checks += 1
el := A_TickCount - rc.startTick
if ((el > 10000 && rc.checks >= 12) || el > 30000) {
StopStalePhoneRecheck()
if (rc.kind == "noPhone")
Tip("⚠️ 상담 화면에 인입번호가 보이지 않아 기록하지 않았습니다.`n메인 상담창 1번 탭 화면을 확인한 뒤 F1을 눌러주세요.", 4000)
else
Tip("⚠️ 화면의 인입번호가 직전 고객(" rc.shownPhone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 눌러주세요.", 4000
, "⚠️ 화면의 인입번호가 직전 고객과 같아 기록하지 않음 (재확인 종료)")
return
}
StillMine() => (rc.active && rc == StaleRecheck && !IsMacroRunning && !PopupManager.IsOpen && !PopupManager.Busy)
softHwnd := GetSoftphoneChromeHwnd()
inCall := softHwnd ? IsSoftphoneInCall(softHwnd) : 0
if !StillMine()
return
if (inCall == -1 && WinExist("ahk_id " rc.hwnd))
return
if (!WinExist("ahk_id " rc.hwnd) || !softHwnd || inCall != 1) {
StopStalePhoneRecheck()
Tip("ℹ️ 통화가 끝나 직전 고객 화면 재확인을 중단했습니다.", 2000)
return
}
info := UIAHelper.ExtractCustomerInfo(rc.hwnd)
if !StillMine()
return
if (info.phone != "" && !info.phoneFromOff && !IsOldCustomerPhone(info.phone)) {
recheckHwnd := rc.hwnd
StopStalePhoneRecheck()
ExtractCustomerInfo(true, false, info, recheckHwnd)
}
}
ExtractCustomerInfo(fast := false, fromWatcher := false, preInfo := 0, preHwnd := 0, callEnded := false, manualWait := false) {
global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType, LastRecordedPhone, CallWaitBasePhone
global CurrentContractNo, CurrentProductGroup, IsMacroRunning, IsConfirming, BgStopNote
global AiClickContract
if !CanStartMacro(true)
return
BeginMacro("F1 고객정보 추출")
runResult := ""
try {
ReleaseModifiers(fast ? 10 : 30)
Tip("🚀 [F1] 고객정보 UIA 추출 중...", 0)
targetHwnd := GetTargetChromeHwnd()
if (!targetHwnd || !WinExist("ahk_id " targetHwnd)) {
EndMacro("중단 - 상담 크롬 창 없음(안내창)")
HideTip()
MsgBox("실행 중인 크롬 브라우저를 찾을 수 없습니다.`n(Alt+Q로 메인 상담창을 먼저 등록해주세요)", "알림", "Icon!")
return
}
phoneNum := "", custName := "", arsType := ""
arsSeen := false
verified := false, arsNameY := false
bannerOffOnly := false
TakeInfo(info) {
if !(info.phone != "" && (!fast || (!IsOldCustomerPhone(info.phone) && !info.phoneFromOff)))
return false
phoneNum := info.phone, custName := info.name, arsType := info.ars, arsSeen := info.arsSeen
verified := info.verified, arsNameY := info.arsNameY, bannerOffOnly := info.verifiedOffOnly
return true
}
uiaInfo := (IsObject(preInfo) && preHwnd == targetHwnd) ? preInfo : UIAHelper.ExtractCustomerInfo(targetHwnd)
TakeInfo(uiaInfo)
if (phoneNum == "") {
wasActive := WinActive("ahk_id " targetHwnd)
if !ActivateWin(targetHwnd) {
EndMacro("중단 - 상담 크롬 창 활성화 실패(안내창)")
HideTip()
MsgBox("실행 중인 크롬 브라우저를 활성화하지 못했습니다.", "알림", "Icon!")
return
}
Sleep(wasActive ? 20 : 50)
Send("^1")
Sleep(fast ? 120 : 180)
tryStart  := A_TickCount
tryWindow := fast ? 4000 : 1600
Loop {
if (!IsMacroRunning)
return
scanTick := A_TickCount
uiaInfo := UIAHelper.ExtractCustomerInfo(targetHwnd)
if TakeInfo(uiaInfo)
break
if ((A_TickCount - tryStart) >= tryWindow && A_Index >= (fast ? 10 : 4))
break
Sleep(Max(100, 200 - (A_TickCount - scanTick)))
}
}
if (phoneNum == "") {
if (fast && IsOldCustomerPhone(uiaInfo.phone)) {
CurrentContractNo   := ""
CurrentProductGroup := ""
AiClickContract     := ""
SaveSessionState()
UpdateHud()
if (fromWatcher) {
runResult := "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)"
StartStalePhoneRecheck(targetHwnd, uiaInfo.phone, "samePhone")
return
}
if (callEnded) {
runResult := "중단 - 미뤘던 통화가 끝났고 화면이 직전 고객 번호(기록 안 함)"
Tip("⚠️ 미뤘던 통화가 이미 끝났고, 화면의 인입번호가 직전 고객(" uiaInfo.phone ")과 같아 기록하지 않았습니다.`n"
. "같은 고객의 재인입이었다면 업무.txt에 직접 기록해 주세요. (지금 F1을 누르면 콜대기가 시작됩니다)", 6000
, "⚠️ 미뤘던 통화가 끝난 뒤 화면 인입번호가 직전 고객과 같아 기록하지 않음")
return
}
runResult := "중단 - 화면이 직전 고객 번호(기록 안 함)"
Tip("⚠️ 화면의 인입번호가 직전 고객(" uiaInfo.phone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 한 번 더 눌러주세요.", 4000
, "⚠️ 화면의 인입번호가 직전 고객과 같아 기록하지 않음")
return
}
if (fast) {
CurrentContractNo   := ""
CurrentProductGroup := ""
AiClickContract     := ""
SaveSessionState()
UpdateHud()
}
if (fromWatcher) {
runResult := "넘김 - 백그라운드 재확인(인입번호 아직 안 보임)"
StartStalePhoneRecheck(targetHwnd, "", "noPhone")
return
}
if (callEnded) {
runResult := "중단 - 미뤘던 통화가 끝났고 인입번호 못 찾음(기록 안 함)"
Tip("⚠️ 미뤘던 통화가 이미 끝났고, 세일즈포스 1번 탭에서 인입번호를 찾지 못해 기록하지 않았습니다.`n"
. "필요하면 업무.txt에 직접 기록해 주세요. (지금 F1을 누르면 콜대기가 시작됩니다)", 6000)
return
}
EndMacro("중단 - 1번 탭 인입번호 못 찾음(안내창)")
HideTip()
MsgBox("세일즈포스 1번 탭에서 인입번호를 찾을 수 없습니다.`n메인 상담창 1번 탭 화면을 확인해주세요.", "알림", "Icon!")
return
}
supStart := 0
if (custName == "" || (arsType == "" && !arsSeen) || (!verified && arsNameY)) {
supStart := A_TickCount
scanTick := supStart
Loop {
if (!IsMacroRunning)
return
Sleep(Max(100, 200 - (A_TickCount - scanTick)))
scanTick := A_TickCount
more := UIAHelper.ExtractCustomerInfo(targetHwnd)
if (more.phone == "") {
if (A_TickCount - supStart >= 3000)
break
continue
}
if (more.phone != phoneNum)
break
if (custName == "")
custName := more.name
if (arsType == "")
arsType := more.ars
if (!arsSeen)
arsSeen := more.arsSeen
if (!verified)
verified := more.verified
bannerOffOnly := (!verified && (bannerOffOnly || more.verifiedOffOnly))
if (!arsNameY)
arsNameY := more.arsNameY
el := A_TickCount - supStart
if (!verified && arsNameY) {
if (el >= 3000 && A_Index >= 8)
break
continue
}
if ((custName != "" && (arsType != "" || arsSeen)) || (el >= 1500 && A_Index >= 5))
break
}
}
recName := verified ? custName "(확인)" : custName
Log("F1   ARS 확인 문구 " (verified ? "있음 -> (확인) 표기" : (bannerOffOnly ? "화면 밖에만 있음(스크롤/숨은 화면)" : "없음") " -> 표기 없음")
. " / ARS 이름 일치여부 " (arsNameY ? "Y" : "Y 아님") " / 보완 " (supStart ? A_TickCount - supStart : 0) "ms")
CurrentCustomerName := custName
CurrentPhoneNumber  := phoneNum
LastRecordedPhone   := phoneNum
CallWaitBasePhone   := ""
CurrentArsType      := arsType
CurrentContractNo   := ""
CurrentProductGroup := ""
AiClickContract     := ""
SaveSessionState()
UpdateHud()
pasteResult := phoneNum . (recName != "" ? " " recName : "") . (arsType != "" ? " " arsType : "")
pasteSent := false
if ((noteErr := WriteToNotepad(phoneNum, recName, arsType, &pasteSent)) != "") {
if (!pasteSent)
A_Clipboard := pasteResult
EndMacro(pasteSent ? "중단 - 업무.txt 기록 확인 안 됨(안내창)" : "중단 - 업무.txt 기록 실패(안내창)")
HideTip()
IsConfirming := true
try {
if (pasteSent)
MsgBox(noteErr "`n`n업무.txt 맨 위를 확인해 주세요.`n- 기록이 없으면: 메모장 맨 위에서 Ctrl+V (기록할 내용은 클립보드에 있습니다)`n- 다른 위치에 들어갔으면: 그 줄을 맨 위로 옮겨 주세요.`n`n" pasteResult, "업무.txt 기록 확인 필요", "Icon! 0x40000")
else
MsgBox(noteErr "`n`n기록할 내용은 클립보드에 복사해 두었습니다. 업무.txt에 직접 붙여넣어 주세요.`n`n" pasteResult, "업무.txt 기록 실패", "Icon! 0x40000")
} finally {
IsConfirming := false
}
return
}
A_Clipboard := phoneNum
BgStopNote := "업무.txt 기록은 이미 끝났습니다. CSMS 전화번호 조회만 직접 해 주세요. (전화번호는 클립보드에 있습니다)"
csmsNote := ""
if ActivateWin(targetHwnd) {
Sleep(80)
t0 := ""
try t0 := WinGetTitle("ahk_id " targetHwnd)
Send("^2")
if !WaitUntil(() => WinTitleChanged(targetHwnd, t0), 200, 15)
Log("F1   2번 탭 이동(창 제목 변화) 확인 안 됨")
csmsErr := CsmsSearchPhone(targetHwnd, phoneNum, &csmsNote)
} else
csmsErr := "상담 창 활성화 실패"
if (csmsErr != "") {
Log("F1   CSMS 전화번호 조회 안 함: " csmsErr)
runResult := "완료(CSMS 조회 못 함)"
Tip("✅ [F1 완료] " pasteResult "`n⚠️ CSMS 조회는 하지 못했습니다 (" csmsErr ")`n전화번호는 클립보드에 있습니다.", 4000)
} else if (csmsNote != "") {
runResult := "완료(CSMS 연락처 종류 못 바꿈)"
Tip("✅ [F1 완료] " pasteResult " / CSMS 조회`n⚠️ " csmsNote, 4000)
} else {
runResult := "완료"
Tip("✅ [F1 완료] " pasteResult " / CSMS 조회", 2000)
}
}
finally {
if (manualWait)
try UIAHelper.LogNearMiss(GetSoftphoneChromeHwnd(), "소프트폰 통화 표지", [50000, 50005], ["통화", "끊기"])
EndMacro(runResult)
}
}
CsmsSearchPhone(targetHwnd, phoneNum, &note := "") {
global IsMacroRunning
note := ""
IsCsmsTab() {
t := ""
try t := WinGetTitle("ahk_id " targetHwnd)
return InStr(t, "CSMS")
}
if (CheckClickEnv(targetHwnd) != "")
return "화면 배율이 업무 PC와 달라 누르지 않음"
Tip("🔎 [F1] CSMS 전화번호 조회 중...", 0)
sc := 0
Settled(s) => s.tab && (s.tabSel == 0 || (s.tabSel == 1 && s.input))
Switched(s) => s.tab && s.tabSel == 1 && s.input
if !WaitUntil(() => (IsCsmsTab() && Settled(sc := UIAHelper.ScanCsmsPhoneSearch(targetHwnd))) ? sc : 0, 3000, 100) {
if (!IsMacroRunning)
return "중지됨"
if !IsCsmsTab()
return "2번 탭이 CSMS가 아님"
if (!IsObject(sc) || !sc.tab)
return "하단 '고객 통합 관리' 탭을 찾지 못함"
if (sc.tabSel != 1)
return "하단 '고객 통합 관리' 탭의 선택 상태를 확인하지 못함"
return "전화번호 입력칸·조회 단추를 찾지 못함"
}
if (sc.tabSel != 1) {
Log("F1   CSMS 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름")
if !SafeClick(sc.tab.cx, sc.tab.cy, 65, 50, sc.tab)
return IsMacroRunning ? "하단 탭 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
if !WaitUntil(() => (IsCsmsTab() && Switched(sc := UIAHelper.ScanCsmsPhoneSearch(targetHwnd))) ? sc : 0, 3000, 100)
return IsMacroRunning ? "하단 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함" : "중지됨"
}
pair := sc
Log("F1   CSMS 입력칸·조회 짝 " pair.count "개 / 중심 거리 " pair.dx "px (업무 PC 실측 449)")
want := "계약자연락처", kindWhy := "", touched := false
KindText(v) => (v == "") ? "(빈 값)" : (v == "실사용자연락처" || v == "계약자연락처") ? "'" v "'" : "(다른 값 " StrLen(v) "자)"
Loop 1 {
if (!pair.combo) {
kindWhy := "전화번호 칸 왼쪽 연락처 종류 칸을 찾지 못함"
break
}
if (pair.comboVal == want)
break
Log("F1   CSMS 연락처 종류 " KindText(pair.comboVal)
. " -> '" want "'로 바꿈 (콤보 후보 " pair.comboN "개 / 열기 단추 " (pair.opener ? "있음" : "없음") ")")
combo := pair.combo, s2 := 0, how := "", pick := ""
Changed() => (IsCsmsTab() && (s2 := UIAHelper.ScanCsmsPhoneSearch(targetHwnd)).input && s2.comboVal == want) ? s2 : 0
if (pair.opener) {
touched := true
if !SafeClick(pair.opener.cx, pair.opener.cy, 65, 50, pair.opener)
return IsMacroRunning ? "연락처 종류 열기 단추 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
if (o := WaitUntil(() => (x := UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)).opt ? x : 0, 1500, 50)) {
how := "열기 단추"
if !SafeClick(o.opt.cx, o.opt.cy, 65, 50, o.opt)
return IsMacroRunning ? "연락처 종류 항목 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
if WaitUntil(Changed, 1000, 100)
pick := "항목 누름"
else {
if (!IsMacroRunning)
return "중지됨"
if !IsCsmsTab()
return "2번 탭이 CSMS가 아님"
lo := UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)
Log("F1   CSMS 항목을 눌렀는데 값이 그대로 (목록 " (lo.any ? "열린 채 - 누름이 목록 선택으로 안 이어짐" : "닫힘") ") -> 키보드(화살표·Enter)로 다시 고름")
}
} else {
if (!IsMacroRunning)
return "중지됨"
if !IsCsmsTab()
return "2번 탭이 CSMS가 아님"
Log("F1   CSMS 열기 단추를 눌렀는데 목록에 '" want "' 항목이 안 보임 -> 키보드(화살표·Enter)로 고름")
}
}
if (pick == "") {
if !IsCsmsTab()
return "2번 탭이 CSMS가 아님"
touched := true
curVal := (IsObject(s2) && s2.combo) ? s2.comboVal : pair.comboVal
kc := (IsObject(s2) && s2.combo) ? s2.combo : combo
r := CsmsKeyPick(targetHwnd, want, kc, curVal, IsCsmsTab)
if (SubStr(r, 1, 1) == "!")
return SubStr(r, 2)
if (r != "") {
kindWhy := r
break
}
if !WaitUntil(Changed, 1500, 100) {
if (!IsMacroRunning)
return "중지됨"
kindWhy := "키보드로 골랐는데도 연락처 종류가 '" want "'로 바뀐 것을 확인하지 못함"
break
}
pick := "키보드"
}
pair := s2, touched := false
Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (" (how != "" ? "목록 열기: " how " / " : "") "고르기: " pick ")")
}
if (kindWhy != "") {
if (touched) {
s3 := 0
if !WaitUntil(() => (IsCsmsTab() && (s3 := UIAHelper.ScanCsmsPhoneSearch(targetHwnd)).input) ? s3 : 0, 1500, 100)
return IsMacroRunning ? (IsCsmsTab() ? "연락처 종류를 못 바꾼 뒤 전화번호 입력칸·조회 단추를 다시 찾지 못함" : "2번 탭이 CSMS가 아님") : "중지됨"
pair := s3
}
if (pair.combo && pair.comboVal == want) {
Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (늦게 확인 - 앞 단계: " kindWhy ")")
kindWhy := ""
} else {
Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "로 조회: " kindWhy)
note := "연락처 종류를 '" want "'로 바꾸지 못해 지금 선택된 종류"
. ((pair.combo && pair.comboVal != "") ? "('" pair.comboVal "')" : "") "로 조회했습니다 (" kindWhy ")"
}
}
if !SafeClick(pair.input.cx, pair.input.cy, 65, 50, pair.input)
return IsMacroRunning ? "입력칸 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
fn := "", fv := ""
if !WaitUntil(() => (!UIAHelper.GetFocused(&fn, &fv, false) || fn == "입력하세요."), 1000, 50, 2)
return IsMacroRunning ? "입력칸에 커서가 들어가지 않음" : "중지됨"
Send("^a")
Sleep(50)
SendText(phoneNum)
if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), 1000, 50, 2)
return IsMacroRunning ? "입력된 번호를 확인하지 못해 '조회'는 누르지 않음" : "중지됨"
if !SafeClick(pair.button.cx, pair.button.cy, 65, 50, pair.button)
return IsMacroRunning ? "'조회' 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
return ""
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
Scan() => UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)
if (!WinActive("ahk_id " targetHwnd) || !isCsms())
return "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
if !FocusOk() {
if !SafeClick(combo.cx, combo.cy, 65, 50, combo)
return IsMacroRunning ? "!연락처 종류 칸 클릭 뒤 다른 창이 앞으로 나옴" : "!중지됨"
if !WaitUntil(FocusOk, 1000, 50, 2)
return IsMacroRunning ? "연락처 종류 칸에 커서가 들어가지 않아 키보드로 고르지 않음" : "!중지됨"
}
lo := Scan()
if (!lo.any) {
if ((why := KeyCheck()) != "")
return why
Send("{Down}")
lo := WaitUntil(() => (o := Scan()).any ? o : 0, 1500, 50)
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
lo := WaitUntil(() => ((o := Scan()).hi || o.hiY != prevY) ? o : 0, 600, 50)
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
WriteToNotepad(phone, name, ars, &pasteSent := false) {
global WorkFilePath, IsMacroRunning, LastPasteTick
pasteSent := false
lineText := phone . (name != "" ? " " name : "") . (ars != "" ? " " ars : "")
noteHwnd := GetWorkNotepadHwnd()
if (!noteHwnd && (noteHwnd := SelectWorkNotepadTab()))
Log("NOTE 다른 탭 뒤에 있던 업무.txt 탭을 앞으로 가져옴")
if (!noteHwnd) {
if !FileExist(WorkFilePath)
try FileAppend("", WorkFilePath, "UTF-8")
try Run('notepad.exe "' WorkFilePath '"')
catch
return "메모장(notepad.exe)을 실행하지 못해 고객 정보를 기록하지 못했습니다."
startNote := A_TickCount
while (!(noteHwnd := GetWorkNotepadHwnd()) && (A_TickCount - startNote) < 8000)
Sleep(100)
if (!noteHwnd || !ActivateWin(noteHwnd, 2))
return "업무.txt 메모장을 열 수 없어 고객 정보를 기록하지 못했습니다."
} else if !ActivateWin(noteHwnd, 2) {
return "업무.txt 메모장을 활성화하지 못해 고객 정보를 기록하지 못했습니다."
}
Sleep(80)
A_Clipboard := lineText "`r`n"
ClipWait(1)
eb := NoteEditCtl(noteHwnd)
bodyFocused := false
try SendMessage(0x001F, 0, 0, , "ahk_id " noteHwnd)
for c in NoteBodyIds(eb) {
try {
ControlFocus(c, "ahk_id " noteHwnd)
if (bodyFocused := (ControlGetFocus("ahk_id " noteHwnd) == ControlGetHwnd(c, "ahk_id " noteHwnd)))
break
}
}
Log("NOTE 본문 포커스 " (bodyFocused ? "확인 (클릭 없이)" : "확인 안 됨 (백그라운드) -> 기록하지 않음"))
if (!bodyFocused) {
return "업무.txt 메모장 본문에 커서를 넣지 못했습니다. (백그라운드 포커스 확인 안 됨 - 마우스 클릭 없이 시험 중)`n이 안내를 알려 주시면 고치겠습니다."
}
Sleep(80)
if !WinActive("ahk_id " noteHwnd) {
lostTo := "알 수 없음"
try lostTo := WinGetProcessName("A") " / " WinGetClass("A")
Log("NOTE 본문 클릭 뒤 다른 창(" lostTo ")이 앞으로 나옴 -> 메모장 다시 활성화")
if !(ActivateWin(noteHwnd, 1) && WinActive("ahk_id " noteHwnd)) {
Log("NOTE 메모장이 활성 창이 아니어서 기록하지 않음")
return "업무.txt 메모장이 앞으로 나오지 않아(다른 창이 포커스를 가져감) 고객 정보를 기록하지 않았습니다."
}
for c in NoteBodyIds(eb) {
try {
ControlFocus(c, "ahk_id " noteHwnd)
break
}
}
Sleep(80)
}
SendInput("^{Home}")
Sleep(80)
ctl := "", before := ""
for c in NoteBodyIds(eb) {
try {
before := ControlGetText(c, "ahk_id " noteHwnd)
ctl := c
break
}
}
SendInput("^v"), pasteSent := true, LastPasteTick := A_TickCount
if (ctl == "") {
Sleep(140)
Log("NOTE 업무.txt 본문을 읽을 수 없어 붙여넣기 확인 불가")
return "업무.txt 메모장 본문을 읽을 수 없어 기록된 것을 확인하지 못했습니다."
}
if WaitUntil(() => NotePasted(ctl, noteHwnd, before, lineText), 1500, 30)
return ""
if (!IsMacroRunning)
return "기록 도중 중지되어 업무.txt 기록을 확인하지 못했습니다."
if NotePasted(ctl, noteHwnd, before, lineText)
return ""
changed := false
try changed := (ControlGetText(ctl, "ahk_id " noteHwnd) != before)
if (changed) {
Log("NOTE 업무.txt 붙여넣기 위치 확인 실패 (본문은 바뀜 - 맨 앞이 기록 줄이 아님)")
return "업무.txt 맨 윗줄에 기록된 것을 확인하지 못했습니다.`n(본문은 바뀌었습니다 - 다른 위치에 들어갔을 수 있습니다)"
}
Log("NOTE 업무.txt 붙여넣기 확인 안 됨 (1.5초 동안 본문 변화 없음)")
return "업무.txt에 기록된 것을 확인하지 못했습니다.`n(1.5초 동안 메모장 본문이 바뀌지 않았습니다)"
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
F2ProgReset() {
global F2Prog
F2Prog := { done: [], cur: "", work: false, note: "" }
}
F2Step(name, work := true) {
global F2Prog
F2ProgCommit()
F2Prog.cur := name, F2Prog.work := work
}
F2StepNote(note) {
global F2Prog
F2Prog.note := note
}
F2ProgCommit() {
global F2Prog
if (F2Prog.cur != "" && F2Prog.work)
F2Prog.done.Push(F2Prog.cur F2Prog.note)
F2Prog.cur := "", F2Prog.work := false, F2Prog.note := ""
}
F2ProgText() {
global F2Prog
s := ""
for d in F2Prog.done
s .= (A_Index > 1 ? " → " : "") d
return "📍 완료: " (s != "" ? s : "없음 (화면에 입력한 항목 없음)")
. "`n📍 중단: " (F2Prog.cur != "" ? F2Prog.cur : "-")
}
F2ProgLine(prog := "") {
global F2Prog
if !IsObject(prog)
prog := F2Prog
s := ""
for d in prog.done
s .= (A_Index > 1 ? "→" : "") F2StepShort(d)
return "📍 완료: " (s != "" ? s : "없음 (화면 입력 없음)")
. " | 멈춤: " (prog.cur != "" ? F2StepShort(prog.cur) prog.note : "-")
}
F2StepShort(s) {
static short := [["구독여부 'Y' 선택", "구독Y"], ["계약번호 입력", "계약번호"], ["제품(중) 선택", "제품(중)"], ["제품(소) 선택", "제품(소)"], ["저장 클릭", "저장"]]
for pair in short {
n := StrLen(pair[1])
if (SubStr(s, 1, n) == pair[1] && (StrLen(s) == n || SubStr(s, n + 1, 2) == " ("))
return pair[2] SubStr(s, n + 1)
}
return s
}
F2ResumeAtProductWhy(inline, contractNo, recSeen) {
if (!IsObject(inline) || !inline.HasOwnProp("subCombo"))
return "편집칸 읽기 실패"
if (recSeen)
return "추천 창이 떠 있음"
sc := inline.subCombo
if (!sc)
return "구독여부 칸 못 찾음"
if !(sc.HasOwnProp("value") && sc.value == "Y")
return "구독여부 값이 'Y' 아님(또는 못 읽음)"
if (inline.HasOwnProp("yOption") && inline.yOption)
return "'Y' 목록이 열려 있음"
ce := inline.HasOwnProp("contractEdit") ? inline.contractEdit : 0
if (!ce)
return "계약번호 칸 못 찾음"
cv := ce.HasOwnProp("value") ? ce.value : ""
if !(contractNo != "" && cv != "" && RegExMatch(cv, "^[\d\s\-]+$") && RegExReplace(cv, "\D") == contractNo)
return "계약번호 칸 값이 이번 계약번호와 다름(또는 못 읽음)"
return ""
}
AiReclickSkipOk(contractNo, aiContract, aiTick, recTick) {
return (contractNo != "" && aiContract != "" && contractNo == aiContract && aiTick > 0 && recTick > aiTick) ? true : false
}
F2Part2NextHint(aiClickedNow) {
global CurrentContractNo, AiClickContract, AiClickTick, RecShownTick
return F2Part2NextText(aiClickedNow, AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick))
}
F2Part2NextText(aiClickedNow, skipOk) {
if (aiClickedNow && !skipOk)
return "`n👉 AI 추천은 이미 눌렀습니다. 증상 선택과 [저장]은 직접 해 주세요. (추천 창이 뜨면 F2로 추천 메뉴를 열 수 있습니다)"
return "`n👉 증상 선택과 [저장]은 직접 하거나 F2를 다시 눌러 주세요."
. (skipOk ? " (같은 계약은 추천 창이 이미 떠서 AI 추천은 다시 누르지 않습니다)" : "")
}
F2AbortResult() {
global F2Prog
cur := (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : ""
return "중단 - " (cur != "" ? "'" cur "' 단계" : "단계 기록 없음")
}
F2ShowAbortNotice(noRetryHint := false) {
global F2Prog, LastTip
base := LastTip.msg, ms := LastTip.ms
if (ms == 0 || base == "")
base := "⚠️ [F2 중단] 작업을 멈췄습니다.", ms := 3000
hint := ""
for d in (noRetryHint ? [] : F2Prog.done) {
if (InStr(d, "구독여부") || InStr(d, "계약번호")) {
hint := "`nℹ️ F2를 다시 누르면 화면에서 이미 확인되는 구독여부 'Y'·계약번호 입력은 건너뜁니다."
break
}
}
prog := F2ProgText()
Tip(base "`n`n" F2ProgLine() hint, Max(ms + 1500, 4500), "F2   진행 단계 - " StrReplace(prog, "`n", " / "))
}
ScrollLockStopMsg() {
return "⚠️ Scroll Lock이 켜져 있어 F2를 중단합니다.`n"
. "(Scroll Lock이 켜진 엑셀은 화살표 키가 셀 대신 화면을 움직여 오른쪽 제품군 셀을 읽지 못합니다)`n"
. "Scroll Lock(ScrLk) 키를 눌러 끈 뒤 계약번호 셀을 선택하고 F2를 다시 눌러주세요.`n"
. "(키보드에 키가 없으면 화상 키보드(osk)의 ScrLk 사용)"
}
ProcessStep3_Salesforce() {
global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak, Step3ClipBakAll
global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
global LastProdSearch, PendingRelease, IsWaitingCall
global SettingsFile, ProductMap
global MacroName, F2Prog
if !CanStartMacro()
return
chkHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
if (chkHwnd) {
modalState := UIAHelper.IsRecommendModalOpen(chkHwnd)
if (modalState == -1) {
Sleep(100)
modalState := UIAHelper.IsRecommendModalOpen(chkHwnd)
}
if (modalState == 1) {
ShowRecommendMenu()
return
}
}
preHwnd := GetTargetChromeHwnd()
if (preHwnd && WinDpi(preHwnd) != A_ScreenDPI && (envErr := CheckClickEnv(preHwnd)) != "") {
Tip("⚠️ [F2 중단] " envErr, 6000)
return
}
if (GetKeyState("ScrollLock", "T") && WinActive("ahk_exe EXCEL.EXE")) {
Log("F2   Scroll Lock 켜짐 (엑셀 창) -> 셀 복사 전 중단")
Tip(ScrollLockStopMsg(), 5000)
return
}
Configs.Product.Load()
if (FileExist(SettingsFile) && ProductMap.Count == 0) {
Log("F2   제품매핑 0개 (설정 파일은 있음 - [제품매핑] 구역 없음·비어 있음·읽기 실패) -> 셀 복사 전 중단")
Tip("⚠️ 제품매핑을 읽지 못해 F2를 멈췄습니다. HK_설정.txt [제품매핑] 구역을 확인해 주세요.", 4000)
return
}
Tip("🚀 [F2 가동] 계약정보 확인 및 세일즈포스 준비 중...", 0)
PopupManager.Close()
if (Step3Context.HasOwnProp("chromeHwnd"))
RestoreStep3Clipboard()
Step3Context := {}
BeginMacro("F2 상담입력 1부")
F2ProgReset()
try {
Step3ClipBak := A_Clipboard
Step3ClipBakAll := (Step3ClipBak == "" || DllCall("IsClipboardFormatAvailable", "UInt", 15)) ? ClipboardAll() : ""
ReleaseModifiers(50)
extractedNo := ""
extractedProduct := ""
needConfirm := false
sourceLabel := ""
contractSrc := ""
noRx := "(?<!\d)(\d{7,10})(?!\d)"
Tip("🚀 [F2 가동] 1. 계약번호 복사 중...", 0)
v := CopySelection(0.4)
if (v != "" && RegExMatch(v, noRx, &mCell) && IsValidContractNo(mCell[1]))
extractedNo := mCell[1]
if (extractedNo != "") {
if GetKeyState("ScrollLock", "T") {
Log("F2   Scroll Lock 켜짐 -> 오른쪽 셀(제품군) 이동 전 중단")
EndMacro("중단 - Scroll Lock 켜짐")
RestoreStep3Clipboard()
Tip(ScrollLockStopMsg(), 5000)
return
}
newProduct := (extractedNo == CurrentContractNo) ? CurrentProductGroup : ""
Tip("🚀 [F2 가동] 2. 오른쪽 셀(제품군)로 이동 중...", 0)
PendingRelease := () => SendEvent("{Right up}")
SendEvent("{Right down}")
Sleep(40)
SendEvent("{Right up}")
PendingRelease := ""
Sleep(40)
Tip("🚀 [F2 가동] 3. 제품군 복사 중...", 0)
p := "", t0 := A_TickCount
Loop {
p := CopySelection((A_Index == 1) ? 0.4 : 1.0)
if (p != "" && p != v)
break
if ((A_TickCount - t0) >= 1500 && A_Index >= 3)
break
if (A_Index == 1)
Log("F2   제품군 셀 " ((p == "") ? "복사 응답 없음/빈 값" : "이동 미반영") " -> 다시 복사")
Sleep(120)
}
if (p != "" && p != v) {
newProduct := Trim(p, " `t`r`n")
} else if (newProduct == "") {
Log("F2   제품군 셀 읽기 실패 (" ((p == v) ? "셀 이동 미반영" : "빈 값/복사 응답 없음") ") -> 중단")
hint := GetKeyState("ScrollLock", "T") ? "`n(Scroll Lock이 켜져 있어 오른쪽 셀로 이동하지 않았을 수 있습니다)" : ""
EndMacro("중단 - 제품군 셀 읽기 실패")
RestoreStep3Clipboard()
Tip("⚠️ 엑셀 오른쪽 셀(제품군)을 읽지 못해 F2를 중단합니다." hint
. "`n(제품군 셀에 값이 있는지 확인한 뒤 계약번호 셀을 다시 선택하고 F2를 눌러주세요)", 4000)
return
}
if (p != "" && p != v) {
Configs.Product.Load()
if ProductCellLooksWrong(newProduct) {
Log("F2   제품군 칸 숫자·날짜 모양 - 중단")
EndMacro("중단 - 제품군 칸 숫자·날짜 모양")
RestoreStep3Clipboard()
Tip("⚠️ 계약번호 오른쪽 칸 값이 제품군이 아닙니다(숫자·날짜 모양)."
. "`n계약번호 셀을 선택했는지 확인한 뒤 F2를 다시 눌러 주세요.", 4000)
return
}
}
CurrentContractNo := extractedNo, CurrentProductGroup := newProduct
contractSrc := "엑셀 셀"
} else {
labeledBothRx := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{7,10})\s*/\s*([^\r\n/]+)"
labeledRx     := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{7,10})(?!\d)"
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
block := ExtractCurrentWorkBlock(GetWorkText(), CurrentPhoneNumber)
if (block != "") {
if (RegExMatch(block, labeledBothRx, &mBothFile) && IsValidContractNo(mBothFile[1])) {
extractedNo := mBothFile[1], extractedProduct := Trim(mBothFile[2], " `t`r`n")
} else if (RegExMatch(block, labeledRx, &mFile) && IsValidContractNo(mFile[1])) {
extractedNo := mFile[1]
}
if (extractedNo != "")
sourceLabel := "업무.txt"
}
}
if (extractedNo != "" && extractedNo == CurrentContractNo) {
if (extractedProduct != "" && CurrentProductGroup == "")
CurrentProductGroup := extractedProduct
} else if (extractedNo != "") {
needConfirm := true
}
contractSrc := (extractedNo != "") ? sourceLabel : "이전 값"
}
if (needConfirm) {
msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
. "계약번호 : " extractedNo
. "`n제품군   : " (extractedProduct != "" ? extractedProduct : "(미확인 - 기본 '" GetProductInfo("").mid "'로 검색)")
. (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
IsConfirming := true
if (IsWaitingCall)
SetTimer(ConfirmCallScanTick, 300)
answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")
SetTimer(ConfirmCallScanTick, 0)
IsConfirming := false
if (answer != "OK") {
EndMacro("중단 - 계약번호 확인창에서 취소")
RestoreStep3Clipboard()
Tip("❌ F2 취소됨 (계약번호 미확인)", 1500)
return
}
CurrentContractNo   := extractedNo
CurrentProductGroup := extractedProduct
}
if !IsValidContractNo(CurrentContractNo) {
CurrentContractNo := ""
EndMacro("중단 - 계약번호 확인 불가")
RestoreStep3Clipboard()
Tip("⚠️ 계약번호를 확인할 수 없습니다.`n(엑셀 셀을 선택하거나 클립보드에 계약번호 복사 후 F2를 눌러주세요)", 3500)
return
}
Log("F2   계약번호 출처: " contractSrc)
SaveSessionState()
UpdateHud()
Configs.Product.Load()
if (FileExist(SettingsFile) && ProductMap.Count == 0) {
Log("F2   제품매핑 0개 (설정 파일은 있음 - [제품매핑] 구역 없음·비어 있음·읽기 실패) -> 세일즈포스 입력 전 중단")
EndMacro("중단 - 제품매핑 없음")
RestoreStep3Clipboard()
Tip("⚠️ 제품매핑을 읽지 못해 F2를 멈췄습니다. HK_설정.txt [제품매핑] 구역을 확인해 주세요.", 4000)
return
}
prevNote := (contractSrc == "이전 값") ? " (이전 F2 값)" : ""
prevLine    := (prevNote != "") ? "`n📋 계약번호 [" CurrentContractNo "] (이전 F2 값 이어서)" : ""
prevLineLog := (prevNote != "") ? " / 계약번호 (" StrLen(CurrentContractNo) "자리, 이전 F2 값 이어서)" : ""
Tip("🔄 [F2] 세일즈포스 상담 창으로 이동 중..." prevLine, 0, "🔄 [F2] 세일즈포스 상담 창으로 이동 중..." prevLineLog)
chromeHwnd := GetTargetChromeHwnd()
if !ActivateWin(chromeHwnd) {
EndMacro("중단 - 상담 크롬 창 없음")
RestoreStep3Clipboard()
Tip("⚠️ 상담 크롬 창 없음 (Alt+Q로 상담창을 먼저 고정해주세요)", 2500)
return
}
Sleep(50)
tabTitle0 := ""
try tabTitle0 := WinGetTitle("ahk_id " chromeHwnd)
tabTick := A_TickCount
Send("^1")
tabChanged := WaitUntil(() => WinTitleChanged(chromeHwnd, tabTitle0), 60, 10, 1)
Log("F2   ^1 뒤 창 제목 " (tabChanged ? "바뀜 (" (A_TickCount - tabTick) "ms)" : "그대로 (" (A_TickCount - tabTick) "ms 대기 - 이미 1번 탭이거나 두 탭 제목이 같음)"))
} catch Any as gapErr {
gapCtx := ""
try gapCtx := MacroCtxText(MacroName, (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : "")
EndMacro("중단 - 오류(사전 단계)")
IsConfirming   := false
RestoreStep3Clipboard()
if (gapCtx != "")
try Log("ERR  사전 단계 오류 맥락 / " gapCtx)
throw gapErr
}
try {
rect := GetWinRect(chromeHwnd)
Tip("🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중..." prevLine, 0, "🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중..." prevLineLog)
F2Step("상담 화면 확인", false)
sfY1 := rect[2] + Round(190 * UIAHelper.ScaleOf(chromeHwnd))
sfY2 := rect[4] - 100
entry := 0
entryFull := false
pencilScrolls := 0
PencilMatch(ct, name, rc) => (ct == 50000 && name == "구독여부 편집") ? 1 : (ct == 50004 && name == "구독계약번호" && rc.w > 50) ? 2 : 0
PencilScan(full) {
entry := UIAHelper.ScanF2Entry(chromeHwnd, sfY1, sfY2, full)
if (!entry.pencil && entry.pencilHidden && pencilScrolls < 2 && IsMacroRunning) {
pencilScrolls += 1
scrollHow := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50004), PencilMatch, "연필스크롤")
Log("F2   구독여부 편집 단추가 기준 범위 밖(스크롤됨) -> " (scrollHow != "" ? "스크롤 영역 " scrollHow : "움직일 스크롤 영역 없음"))
}
return entry.pencil
}
uiaPencil := WaitUntil(() => PencilScan(false), 3000, 100)
if (!uiaPencil && IsMacroRunning) {
if (uiaPencil := PencilScan(true))
entryFull := true
}
if (!uiaPencil && IsMacroRunning && WinActive("ahk_id " chromeHwnd)) {
Log("RETRY ^1 재전송 ('구독여부 편집' 단추 미발견)")
Send("^1")
uiaPencil := WaitUntil(() => PencilScan(true), 3000, 100)
entryFull := uiaPencil ? true : false
}
if (!uiaPencil) {
Tip("❌ '구독여부 편집' 단추 미발견으로 F2 취소됨"
. "`n👉 세일즈포스 1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2를 다시 눌러 주세요.", 2000)
UIAHelper.LogNearMiss(chromeHwnd, "연필", [50000, 50004], ["구독"])
return
}
pencilX := uiaPencil.x
pencilY := uiaPencil.y
vpTop := "?"
try {
WinGetPos(, &vy, , , "ahk_id " ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd))
vpTop := vy - rect[2]
}
Log("ENV  창 " (rect[3] - rect[1]) "x" (rect[4] - rect[2]) " @" rect[1] "," rect[2]
. " / 모니터 DPI " WinDpi(chromeHwnd) "(시스템 " A_ScreenDPI ") / 웹 배율 " UIAHelper.ScaleOf(chromeHwnd)
. " / 기준 " uiaPencil.source " h=" (uiaPencil.HasOwnProp("h") ? uiaPencil.h : "?") " / 웹 화면 시작 y+" vpTop)
if ((envErr := CheckClickEnv(chromeHwnd)) != "") {
Tip("⚠️ [F2 중단] " envErr, 6000)
return
}
drawer := entry.drawer
if (!drawer.isSearchOpen && !drawer.utilityBtn) {
drawer := WaitUntil(() => ((d := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).isSearchOpen || d.utilityBtn) ? d : 0, 2000, 100, 2)
if (!drawer) {
Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못해 F2를 입력 전에 중단합니다."
. "`n👉 세일즈포스 화면 맨 아래 '검색 도구' 단추가 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])
return
}
}
searchToolX := drawer.utilityBtn ? drawer.utilityBtn.cx : 0
searchToolY := drawer.utilityBtn ? drawer.utilityBtn.cy : 0
resumeAtProd := false
if (drawer.isSearchOpen && uiaPencil.alreadyEditing && !UIAHelper.recModalSeen) {
resumeInline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true, true)
resumeWhy := F2ResumeAtProductWhy(resumeInline, CurrentContractNo, UIAHelper.recModalSeen)
resumeDrawer := 0, resumeTabSeen := false
if (resumeWhy == "") {
if !WaitStableRect(() => (resumeDrawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 1000, &resumeTabSeen)
resumeWhy := !IsMacroRunning ? "중지됨" : resumeTabSeen ? "제품검색 탭 위치가 멈추지 않음" : "제품검색 탭 못 찾음"
else if (UIAHelper.recModalSeen)
resumeWhy := "추천 창이 떠 있음"
}
if (resumeWhy == "") {
resumeAtProd := true
drawer := resumeDrawer
if (drawer.utilityBtn)
searchToolX := drawer.utilityBtn.cx, searchToolY := drawer.utilityBtn.cy
Log("F2   이어서 하기: 서랍 열린 채 제품 단계부터 (구독여부 'Y'·같은 계약번호 확인 -> 서랍 접기·연필·Y·계약번호·서랍 열기 생략)"
. ((prevNote != "") ? " / 계약번호 출처 이전 값" : ""))
} else
Log("F2   이어서 하기(서랍 열린 채) 안 함: " resumeWhy " -> 서랍 접기부터 지금 경로")
}
if (drawer.isSearchOpen && !resumeAtProd) {
Tip("🔽 [F2] 열려 있는 검색 도구 서랍 최소화 중...", 0)
F2Step("검색 도구 서랍 접기", false)
if RecModalBlocks("검색 도구 서랍 접기", false)
return
clicked := (searchToolX || searchToolY) ? SafeClick(searchToolX, searchToolY, 65, 60, drawer.utilityBtn)
: drawer.minBtn ? SafeClick(drawer.minBtn.cx, drawer.minBtn.cy, 65, 60, drawer.minBtn) : false
closedEntry := 0
DrawerFolded() {
scanE := UIAHelper.ScanF2Entry(chromeHwnd, sfY1, sfY2, entryFull)
return (scanE.pencil && scanE.drawer.utilityBtn && !scanE.drawer.isSearchOpen) ? (closedEntry := scanE) : 0
}
if (!clicked || !WaitUntil(DrawerFolded, 3000, 50, 2)) {
if RecModalBlocks("검색 도구 서랍 접기", false)
return
Tip("⚠️ 검색 도구 서랍이 접히지 않아 F2를 중단합니다.`n(서랍을 직접 최소화한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
uiaPencil := closedEntry.pencil
pencilX := uiaPencil.x
pencilY := uiaPencil.y
drawer := closedEntry.drawer
searchToolX := drawer.utilityBtn.cx
searchToolY := drawer.utilityBtn.cy
}
if (!resumeAtProd) {
Tip("✏️ [F2] 구독여부 'Y' 선택", 0)
F2Step("구독여부 'Y' 선택")
inline := { isReady: false, subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }
if RecModalBlocks("연필 클릭", false)
return
if (!uiaPencil.alreadyEditing) {
if !SafeClick(pencilX, pencilY, 65, 200, uiaPencil)
return
}
inlineStat := { n: 0, t0: A_TickCount }
inlineScrolled := false
InlineMatch(ct, name, rc) => ((ct == 50000 || ct == 50003) && name == "구독여부" && rc.w > 40) ? 1 : (ct == 50004 && name == "구독계약번호") ? 2 : 0
InlineReady() {
inlineStat.n += 1
inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true, true)
if (!(inline.subCombo || inline.contractEdit) && inline.hidden && !inlineScrolled && IsMacroRunning) {
inlineScrolled := true
inlineScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50003, 50004), InlineMatch, "편집칸스크롤")
Log("F2   구독여부 편집칸이 범위 밖(편집 모드가 열리며 스크롤됨) -> " (inlineScroll != "" ? "스크롤 영역 " inlineScroll : "움직일 스크롤 영역 없음"))
}
return (inline.subCombo || inline.contractEdit)
}
WaitUntil(InlineReady, 3000)
inlineStat.ms := A_TickCount - inlineStat.t0
if (!inline.contractEdit && uiaPencil.contractEdit)
inline.contractEdit := uiaPencil.contractEdit
if RecModalBlocks("구독여부 'Y' 선택", false)
return
contractVal := (inline.contractEdit && inline.contractEdit.HasOwnProp("value")) ? inline.contractEdit.value : ""
if (inline.subCombo) {
comboX := inline.subCombo.cx
comboY := inline.subCombo.cy
} else if (inline.contractEdit) {
Log("F2   구독여부 콤보 미발견 (계약번호 칸만 보임) -> 중단")
Tip("⚠️ 구독여부 드롭다운을 찾지 못해 F2를 중단합니다.`n(편집 모드가 열린 상태입니다. 구독여부 'Y'와 계약번호를 직접 입력하거나 편집을 취소해 주세요)", 4000)
return
} else {
Log("F2   구독여부 편집칸 미발견 -> 중단")
Tip("⚠️ 구독여부 편집칸이 열리지 않아 F2를 중단합니다.`n(화면의 구독여부 편집 상태를 확인한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)
yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0
ySeen := false
yAlready := (!yOpt && inline.subCombo.value == "Y")
if (yAlready) {
Log("F2   구독여부 값이 이미 'Y' -> 드롭다운 선택 생략 (이어서 하기)")
F2StepNote(" (이미 Y)")
} else if (!yOpt) {
contractVal := ""
sc0 := inline.subCombo
Log("F2   구독여부 콤보 첫 클릭: 편집칸 대기 " inlineStat.n "회 " inlineStat.ms "ms / 콤보 " comboX "," comboY
. (sc0 ? " " sc0.w "x" sc0.h " / 펼침 패턴 " sc0.expP " aria " sc0.expA " / 값 '" sc0.value "'" : ""))
firstX := comboX, firstY := comboY
if !SafeClick(comboX, comboY, 65, 60, inline.subCombo)
return
yStat := { n: 0, t0: A_TickCount, logged: false }
ScanSubYOption() {
yStat.n += 1
s := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], false, false, true)
if (s.contractEdit)
inline.contractEdit := s.contractEdit
if (s.subCombo)
inline.subCombo := s.subCombo
if !IsSubYOption(s.yOption) {
if (s.yListOpt) {
s.yListOpt.listY := true
return s.yListOpt
}
return 0
}
if (!yStat.logged) {
yStat.logged := true
Log("F2   'Y' 옵션 처음 보임: 콤보 클릭 뒤 " (A_TickCount - yStat.t0) "ms (대기 스캔 " yStat.n "회째)")
}
return s.yOption
}
ReadComboState() {
chk := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true)
if (chk.contractEdit)
inline.contractEdit := chk.contractEdit
if (!chk.subCombo)
return -1
inline.subCombo := chk.subCombo
return IsSubYOption(chk.yOption) ? 2 : chk.subCombo.expanded
}
ReclickCombo(why) {
if RecModalBlocks("구독여부 'Y' 선택", false)
return false
comboX := inline.subCombo.cx, comboY := inline.subCombo.cy
Log("RETRY 구독여부 콤보 재클릭 (" why ", 첫 클릭 대비 dx " (comboX - firstX) " dy " (comboY - firstY) ")")
if !SafeClick(comboX, comboY, 65, 60, inline.subCombo)
return false
yStat.t0 := A_TickCount
return true
}
NotYValue() => !(inline.subCombo && inline.subCombo.value == "Y")
retried := false
yOpt := WaitStableRect(ScanSubYOption, 1000, &ySeen)
if (!yOpt && !ySeen && IsMacroRunning && NotYValue()) {
st1 := ReadComboState(), st2 := ""
if (st1 == 0) {
Sleep(200)
st2 := ReadComboState()
}
Log("F2   'Y' 옵션 1초 미표시 -> 구독여부 콤보 펼침 상태 " st1 (st2 != "" ? " / 0.2초 뒤 " st2 : "") " (2 Y 보임 / 1 펼침 / 0 접힘 / -1 판정 불가)")
if (st1 == 0 && st2 == 0 && NotYValue()) {
if !ReclickCombo("1초 시점 접힘 2회 확인")
return
retried := true
}
}
if (!yOpt && IsMacroRunning) {
ySeen2 := false
yOpt := WaitStableRect(ScanSubYOption, retried ? 3000 : 2000, &ySeen2)
ySeen := (ySeen || ySeen2)
}
if (!yOpt && !ySeen && !retried && IsMacroRunning && NotYValue()) {
expandSt := ReadComboState()
Log("F2   'Y' 옵션 미표시 -> 구독여부 콤보 펼침 상태 " expandSt " (2 Y 보임 / 1 펼침 / 0 접힘 / -1 판정 불가)")
if (expandSt == 0 && NotYValue()) {
if !ReclickCombo("접힘 확인")
return
ySeen3 := false
yOpt := WaitStableRect(ScanSubYOption, 3000, &ySeen3)
ySeen := (ySeen || ySeen3)
} else if (expandSt == 2) {
ySeen4 := false
yOpt := WaitStableRect(ScanSubYOption, 1500, &ySeen4)
ySeen := true
}
}
}
if RecModalBlocks("구독여부 'Y' 선택", false)
return
if (yAlready) {
} else if (yOpt) {
yPreEditY := (inline.contractEdit && inline.contractEdit.HasOwnProp("cy")) ? inline.contractEdit.cy : ""
if (yOpt.HasOwnProp("listY"))
Log("F2   'Y' 옵션 위치가 화면 밖·범위 밖으로 잡힘 (창 기준 " (yOpt.x - rect[1]) "," (yOpt.y - rect[2]) " " yOpt.w "x" yOpt.h
. ") -> 구독여부 목록 안·콤보 펼침 확인, 그 항목을 바로 누름: 콤보 클릭 뒤 " (A_TickCount - yStat.t0) "ms")
yClickTick := A_TickCount
if !SafeClick(yOpt.cx, yOpt.cy, 65, 200, yOpt)
return
yAfter := 0
WaitUntil(() => ((yAfter := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], false, true)).subCombo && yAfter.subCombo.value == "Y"), 1000, 100, 2)
if !IsObject(yAfter)
return
yPostEditY := (yAfter.contractEdit && yAfter.contractEdit.HasOwnProp("cy")) ? yAfter.contractEdit.cy : ""
Log("F2   Y 뒤 계약번호 칸 dy=" ((yPreEditY != "" && yPostEditY != "") ? (yPostEditY - yPreEditY)
: "? (클릭 전 칸 " (yPreEditY != "" ? "있음" : "없음") " / 뒤 칸 " (yPostEditY != "" ? "있음" : "없음") ")")
. " (클릭 뒤 " (A_TickCount - yClickTick) "ms 스캔 기준)")
if (yAfter.contractEdit)
inline.contractEdit := yAfter.contractEdit
contractVal := (yAfter.contractEdit && yAfter.contractEdit.HasOwnProp("value")) ? yAfter.contractEdit.value : ""
yVal := yAfter.subCombo ? yAfter.subCombo.value : ""
Log("F2   Y 선택 뒤 구독여부 값='" (yAfter.subCombo ? yVal : "(콤보 없음)") "'")
if (yVal != "" && yVal != "Y") {
Log("F2   구독여부 'Y' 반영 안 됨 -> 계약번호 입력 전 중단")
Tip("⚠️ 구독여부 'Y'를 눌렀지만 값이 '" yVal "'로 남아 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 4000)
return
}
} else if (inline.subCombo && inline.subCombo.value == "Y") {
} else if (ySeen) {
Tip("⚠️ 구독여부 'Y' 옵션 위치가 멈추지 않아 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
return
} else {
Tip("⚠️ 구독여부 'Y' 옵션을 찾지 못해 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
Tip("📋 [F2] 계약번호 [" CurrentContractNo "] 입력" prevNote, 0, "📋 [F2] 계약번호 입력 (" StrLen(CurrentContractNo) "자리)" prevNote)
F2Step("계약번호 입력")
F2StepNote(prevNote)
if (!inline.contractEdit) {
Log("F2   구독계약번호 칸 미발견 -> 중단")
Tip("⚠️ '구독계약번호' 입력칸을 찾지 못해 F2를 중단합니다.`n(구독여부 선택 뒤 멈췄습니다. 계약번호는 직접 입력해 주세요)", 3500)
return
}
if (contractVal != "" && RegExMatch(contractVal, "^[\d\s\-]+$") && RegExReplace(contractVal, "\D") == CurrentContractNo) {
Log("F2   구독계약번호 칸에 이미 같은 계약번호 -> 입력 생략 (이어서 하기)")
F2StepNote(" (이미 입력됨" ((prevNote != "") ? ", 이전 F2 값" : "") ")")
} else {
if RecModalBlocks("계약번호 입력", false)
return
if !SafeClick(inline.contractEdit.cx, inline.contractEdit.cy, 65, 50, inline.contractEdit)
return
fn := "", fv := ""
if !WaitUntil(() => (!UIAHelper.GetFocused(&fn, &fv, false) || fn == "구독계약번호"), 1000, 50, 2) {
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
UIAHelper.recModalSeen := true
RecModalBlocks("계약번호 입력", false)
return
}
Log("F2   계약번호 칸 클릭 뒤 포커스가 다른 요소 -> 입력 전 중단")
Tip("⚠️ 구독계약번호 칸에 커서가 들어가지 않아 F2를 중단합니다.`n(화면을 스크롤해 구독계약번호 칸이 보이게 한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
Send("^a")
Sleep(80)
SendText(CurrentContractNo)
Sleep(250)
}
} else {
F2Step("구독여부 'Y' 선택")
F2StepNote(" (이미 Y)")
F2Step("계약번호 입력")
F2StepNote(" (이미 입력됨" ((prevNote != "") ? ", 이전 F2 값" : "") ")")
}
Tip("🔍 [F2] 검색 도구 감지 중...", 0)
F2Step("검색 도구 열기", false)
if (resumeAtProd)
F2StepNote(" (서랍 열린 채)")
if (!drawer.isSearchOpen) {
if (searchToolX == 0 && searchToolY == 0) {
Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못했습니다."
. "`n👉 검색 도구 서랍을 직접 연 뒤 F2를 다시 눌러 주세요.", 3000)
UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])
return
}
if RecModalBlocks("검색 도구 열기", false)
return
if !SafeClick(searchToolX, searchToolY, 65, 60, drawer.utilityBtn)
return
tabSeen := false
if !WaitStableRect(() => (drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 3000, &tabSeen) {
if RecModalBlocks("검색 도구 열기", false)
return
Tip((tabSeen ? "⚠️ 검색 도구 서랍이 움직임을 멈추지 않아('제품검색' 탭 위치 확인 실패) F2를 중단합니다."
: "⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다.")
. "`n👉 검색 도구 서랍이 다 열려 '제품검색' 탭이 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
if (!tabSeen)
UIAHelper.LogNearMiss(chromeHwnd, "제품검색 탭", [50019], ["제품검색"])
return
}
}
Tip("📂 [F2] 제품검색 탭 선택", 0)
if (!drawer.prodTab) {
Tip("⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다."
. "`n👉 검색 도구 서랍이 다 열려 '제품검색' 탭이 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
UIAHelper.LogNearMiss(chromeHwnd, "제품검색 탭", [50019], ["제품검색"])
return
}
prodTabX := drawer.prodTab.cx
prodTabY := drawer.prodTab.cy
if RecModalBlocks("제품검색 탭 선택", false)
return
clickTick := A_TickCount
SafeClick(prodTabX, prodTabY, 65, 60, drawer.prodTab)
if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick)) {
if RecModalBlocks("제품검색 탭 선택", false)
return
Tip("⚠️ 검색 도구가 '제품검색' 탭으로 전환된 것을 확인하지 못해 F2를 중단합니다."
. "`n👉 검색 도구에서 '제품검색' 탭을 직접 누른 뒤 F2를 다시 눌러 주세요.", 3000)
return
}
drawer := drawerNow
if (!drawer.searchInput) {
Tip("⚠️ 제품검색 'Search' 입력창을 찾지 못해 F2를 중단합니다."
. "`n👉 검색 도구 서랍의 '제품검색' 화면(Search 칸)이 다 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])
return
}
inputX := drawer.searchInput.cx
inputY := drawer.searchInput.cy
drawerLeftX  := drawer.searchInput.x
treeMinY     := drawer.searchInput.y + 25
F2Step("제품 검색", false)
prodInfo := GetProductInfo(CurrentProductGroup)
if !IsObject(midBefore := ScanTreeBaseline(chromeHwnd, 2, drawerLeftX, treeMinY, true)) {
Tip("⚠️ 제품 목록 화면을 읽지 못해 F2를 중단합니다. (화면 스캔 실패 - 잠시 뒤 F2를 다시 눌러주세요)", 3000)
return
}
midBeforeOk := (!UIAHelper.treeMixed && !UIAHelper.treeScrolled)
if RecModalBlocks("제품 검색", false)
return
midSigBefore := UIAHelper.TreeSignature(midBefore)
mapNote := (prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) ? "`n(제품매핑에 없음 → 이름 그대로 검색, 1번째 항목)" : ""
midSelCnt := UIAHelper.SelectedCount(midBefore)
Tip("✍️ [F2] 제품 검색: " prodInfo.mid mapNote, 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo))
midPrevSig := midSigBefore
if !SafeClick(inputX, inputY, 65, 50, drawer.searchInput)
return
searchFocusCt := 0
if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
UIAHelper.recModalSeen := true
RecModalBlocks("제품 검색", false)
return
}
Log("F2   제품 Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단")
Tip("⚠️ 제품검색 'Search' 칸에 커서가 들어가지 않아 F2를 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 검색어 입력 전에 멈췄습니다. 검색 도구 서랍을 확인한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
LogSearchFocusKind("F2   제품", searchFocusCt)
Send("^a{Backspace}")
Sleep(60)
SendText(prodInfo.mid)
Sleep(60)
Send("{Enter}")
Sleep(100)
Tip("📦 [F2] 제품(중) 선택", 0)
F2Step("제품(중) 선택")
midStale := (LastProdSearch.term != prodInfo.mid) ? LastProdSearch.sig : ""
midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 5000, midPrevSig, prodInfo.mid, false, midStale, 0, 3, midSelCnt)
midRerunStop := false
if (!midItem && midPrevSig != "" && RerunDrawerSearch(chromeHwnd, "prodTab", prodInfo.mid, &midRerunStop))
midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 5000, midPrevSig, prodInfo.mid, false, midStale, 0, 3, midSelCnt)
if (midRerunStop) {
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
UIAHelper.recModalSeen := true
RecModalBlocks("제품 검색", false)
return
}
Tip("⚠️ 제품 검색을 다시 하려고 'Search' 칸을 눌렀지만 커서가 들어가지 않아 F2를 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 멈췄습니다. 검색 도구 서랍을 확인한 뒤 F2를 다시 눌러주세요)", 3500)
return
}
if RecModalBlocks("제품(중) 선택", false)
return
if (!midItem) {
midEnd    := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY, -1)
midEndOk  := UIAHelper.lastScanOk
midEndSig := UIAHelper.TreeSignature(midEnd)
midRowsOk := (midEndOk && !UIAHelper.treeMixed && !UIAHelper.treeScrolled)
midFresh  := (midEndSig != midSigBefore || UIAHelper.KeywordHit(midEnd, prodInfo.mid)) && (midStale == "" || midEndSig != midStale)
midClip := (midRowsOk && UIAHelper.treeClippedBelow)
midSame    := (midRowsOk && midBeforeOk && midEndSig == midSigBefore)
midIsStale := (midRowsOk && midStale != "" && midEndSig == midStale)
Log("UIA  제품(중) 못 고름: 목록 " (!midEndOk ? "스캔 실패" : !midRowsOk ? "열 섞임·스크롤로 행 수 모름" : midEnd.Length "행 (필요 " prodInfo.midIndex "번째)")
. (midClip ? " / 아래쪽 화면 밖 행 있음" : "")
. (midEndOk ? ((midRowsOk && midBeforeOk) ? " / 검색 전 목록과 " (midSame ? "같음" : "다름") : " / 검색 전 목록과 비교 못 함")
. (midIsStale ? " / 직전 다른 검색어 목록과 같음" : "")
. (midRowsOk ? " / 선택된 행 " UIAHelper.SelectedCount(midEnd) : " / 선택 상태 모름")
. " (검색 전 " (midBeforeOk ? midSelCnt : "모름") ")" : ""))
if (midIsStale) {
Tip("⚠️ 제품 검색 결과가 나오지 않아(직전 검색 목록 그대로) F2를 멈췄습니다. (검색어: " prodInfo.mid ")`n"
. "검색 도구에서 검색어로 검색되는지 확인한 뒤 F2를 다시 눌러 주세요.", 5000
, "⚠️ 제품 검색 결과가 나오지 않아(직전 검색 목록 그대로) F2 중단 (검색어: " ProductLogLabel(prodInfo) ")")
return
}
if (midSame && midEnd.Length >= prodInfo.midIndex) {
Tip("⚠️ 제품(중) 목록이 검색 전과 같아 새 검색 결과인지 알 수 없어 F2를 멈췄습니다.`n"
. (midSelCnt ? "제품(중)·제품(소)를 직접 선택해 주세요." : "제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요."), 5000)
return
}
midRowsText := !midRowsOk ? "" : midClip ? " / 보이는 행 " midEnd.Length : " / 지금 목록 " midEnd.Length "행"
posHint := ProductPosHint(ProductMapName(CurrentProductGroup), prodInfo.midIndex, midEnd.Length, midFresh)
Tip("⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2를 중단합니다. (검색어: " prodInfo.mid midRowsText ")" TreeMixedHint() posHint, 3500
, "⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2 중단 (검색어: " ProductLogLabel(prodInfo) midRowsText ")" TreeMixedHint() posHint)
return
}
newLast := { term: prodInfo.mid, sig: midItem.listSig }
if (newLast.term != LastProdSearch.term || newLast.sig != LastProdSearch.sig)
SaveLastSearch("Prod", newLast)
LastProdSearch := newLast
Log("UIA  제품(중) '" midItem.name "' 선택상태=" midItem.selected " / 열 x+" (midItem.x - drawerLeftX))
if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
Tip("⚠️ 제품(소) 목록 화면을 읽지 못해 F2를 중단합니다. (화면 스캔 실패 - 잠시 뒤 F2를 다시 눌러주세요)", 3000)
return
}
subPrevSig := UIAHelper.TreeSignature(subBefore)
subSelCnt  := UIAHelper.SelectedCount(subBefore)
if (midItem.HasOwnProp("otherSig"))
Log("F2   3열 기준 비교: " ((midItem.otherSig == subPrevSig) ? "같음" : "다름") " (행 " midItem.otherRows "/" subBefore.Length ")")
if RecModalBlocks("제품(중) 선택", false)
return
midSt := ClickTreeItemVerified(chromeHwnd, 2, prodInfo.midIndex, midItem, drawerLeftX, treeMinY, 80)
if (midSt == -3 || (midSt == -4 && RecModalBlocks("제품(중) 선택", false)))
return
if (midSt == 0) {
Tip("⚠️ 제품(중) '" midItem.name "' 선택이 확인되지 않아 F2를 중단합니다.`n제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요.", 3500)
return
}
Tip("🎯 [F2] 제품(소) 선택", 0)
F2Step("제품(소) 선택")
subItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, 4000, subPrevSig, "", false, "", 0, 0, subSelCnt)
if RecModalBlocks("제품(소) 선택", false)
return
if (!subItem) {
subEnd := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, -1)
endOk  := UIAHelper.lastScanOk
endSig := UIAHelper.TreeSignature(subEnd)
sameAsBefore := (endOk && subPrevSig != "" && endSig == subPrevSig)
Log("UIA  제품(소) 못 고름: 목록 " (!endOk ? "스캔 실패"
: sameAsBefore ? "클릭 전과 같음(" subEnd.Length "행, 선택된 행 " UIAHelper.SelectedCount(subEnd) " / 클릭 전 " subSelCnt ")"
: subEnd.Length "행 (필요 " prodInfo.subIndex "번째)")
. ((endOk && UIAHelper.treeClippedBelow) ? " / 아래쪽 화면 밖 행 있음" : "")
. " / 제품(중) '" midItem.name "' 클릭 뒤 선택상태 " midSt)
if (sameAsBefore && midSt == 1)
Tip("⚠️ 제품(중) '" midItem.name "'을 눌렀는데 제품(소) 목록이 누르기 전과 같아 F2를 멈췄습니다.`n"
. (subSelCnt ? "제품(소)를 직접 선택해 주세요." : "제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요."), 5000)
else
Tip("⚠️ 제품(소) 목록에서 " prodInfo.subIndex "번째 항목을 찾지 못해 F2를 중단합니다." TreeMixedHint()
. ProductPosHint(ProductMapName(CurrentProductGroup), prodInfo.subIndex, subEnd.Length, !sameAsBefore), 3500)
return
}
Log("UIA  제품(소) 선택상태=" subItem.selected " / 열 x+" (subItem.x - drawerLeftX))
subSt := ClickTreeItemVerified(chromeHwnd, 3, prodInfo.subIndex, subItem, drawerLeftX, treeMinY, 220)
if (subSt == -3 || (subSt == -4 && RecModalBlocks("제품(소) 선택", false)))
return
if (subSt == 0) {
Tip("⚠️ 제품(소) '" subItem.name "' 선택이 확인되지 않아 F2를 중단합니다.`n제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요.", 3500)
return
}
F2Step("증상 선택 (팝업)", false)
Step3Context := {
chromeHwnd:  chromeHwnd,
searchToolX: searchToolX,
searchToolY: searchToolY,
prodTabX:    prodTabX,
prodTabY:    prodTabY,
drawerLeftX: drawerLeftX,
treeMinY:    treeMinY,
saveBtnX:    drawer.saveBtn     ? drawer.saveBtn.cx     : 0,
saveBtnY:    drawer.saveBtn     ? drawer.saveBtn.cy     : 0,
minBtnX:     drawer.minBtn      ? drawer.minBtn.cx      : 0,
minBtnY:     drawer.minBtn      ? drawer.minBtn.cy      : 0,
prodInfo:    prodInfo,
midName:     midItem.name,
subName:     subItem.name,
midSt:       midSt,
subSt:       subSt
}
Tip("📋 [F2] 증상 선택", 2000)
ShowSymptomMenu(chromeHwnd)
}
finally {
EndMacro(PopupManager.IsActive("symptom") ? "완료(증상 선택 팝업으로)" : F2AbortResult())
if (!PopupManager.IsActive("symptom")) {
RestoreStep3Clipboard()
Step3Context := {}
F2ShowAbortNotice()
}
}
}
ProcessStep3_Part2_Symptom(symptomInfo) {
global Step3Context, Step3ClipBak, CurrentContractNo, IsMacroRunning, LastSympSearch, AiClickTick
global AiClickContract, RecShownTick
if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
Tip("⚠️ 실행 컨텍스트가 만료되었습니다. F2를 다시 눌러주세요.", 2000)
return
}
BeginMacro("F2 상담입력 2부")
chromeHwnd := Step3Context.chromeHwnd
prodInfo   := Step3Context.prodInfo
modalUp    := false
finished   := false
runResult  := ""
aiResumed  := false
aiClicked  := false
wasMin := false
try wasMin := (WinGetMinMax("ahk_id " chromeHwnd) == -1)
if !ActivateWin(chromeHwnd) {
EndMacro("중단 - 크롬 창 재활성화 실패")
RestoreStep3Clipboard()
Step3Context := {}
Tip("⚠️ 크롬 창 재활성화에 실패했습니다. F2를 다시 눌러주세요.", 2000)
return
}
actTick := A_TickCount
if (wasMin)
Sleep(120)
FocusSettle() => Sleep(Max(0, 120 - (A_TickCount - actTick)))
try {
rect := GetWinRect(chromeHwnd)
sc := UIAHelper.ScaleOf(chromeHwnd)
wr := (rect[3] - rect[1]) / ScreenRef.WinW
aiRgn := { x1: rect[1] + Min(Round(340 * sc), Round(340 * wr)), x2: rect[1] + Max(Round(960 * sc), Round(960 * wr))
, y1: rect[2] + Round(190 * sc), y2: rect[2] + Round(610 * sc) }
F2Step("검색 도구 확인", false)
drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)
if RecModalBlocks("AI 추천 클릭")
return
aiResumed := AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick)
AiMatch(ct, name, rc) => (ct == 50000 && InStr(name, "AI 추천") && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) ? 1 : 0
if (!aiResumed && !drawerNow.aiBtn && drawerNow.aiOutside && IsMacroRunning) {
aiScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000), AiMatch, "AI추천스크롤")
Log("F2   AI 추천 단추가 영역 밖 -> " (aiScroll != "" ? "스크롤 영역 " aiScroll : "움직일 스크롤 영역 없음"))
if (aiScroll != "") {
WaitUntil(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)).aiBtn, 1000, 50, 2)
if RecModalBlocks("AI 추천 클릭")
return
}
}
aiSkipped := (!aiResumed && !drawerNow.aiBtn)
if (aiResumed) {
Log("F2   2부: 같은 계약 추천 창이 이미 떴음 → AI 추천 생략")
F2Step("AI 추천")
F2StepNote(" (이미 누름)")
} else if (drawerNow.aiBtn) {
Tip("💡 [F2] AI 추천 적용 중...", 0)
F2Step("AI 추천")
FocusSettle()
aiEnBefore := drawerNow.aiBtn.enabled
if !SafeClick(drawerNow.aiBtn.cx, drawerNow.aiBtn.cy, 65, 120, drawerNow.aiBtn)
return
AiClickTick := A_TickCount
AiClickContract := CurrentContractNo
aiClicked := true
drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)
Log("F2   AI 추천 단추 사용가능: 클릭 전 " aiEnBefore " -> 클릭 뒤 " (drawerNow.aiBtn ? drawerNow.aiBtn.enabled : "안 보임") " (1 가능 / 0 불가 / -1 판정 불가)")
} else {
aiPos := ""
for p in drawerNow.aiOutsidePos
aiPos .= (A_Index > 1 ? " / " : "") p
Log("F2   AI 추천 단추 미발견 -> 건너뜀 (영역 밖 같은 이름 단추 " drawerNow.aiOutside "개"
. (aiPos != "" ? ": 창 기준 " aiPos " / 지정 영역 창 기준 x " (aiRgn.x1 - rect[1]) "~" (aiRgn.x2 - rect[1]) ", y " (aiRgn.y1 - rect[2]) "~" (aiRgn.y2 - rect[2]) : "") ")")
Tip("ℹ️ [F2] AI 추천 단추를 찾지 못해 건너뜁니다." (drawerNow.aiOutside ? "`n(단추가 화면 위쪽 머리글에 가려졌을 수 있습니다)" : ""), 1500)
}
F2Step("검색 도구 열기", false)
if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
FocusSettle()
if RecModalBlocks("검색 도구 열기")
return
if !SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 60, drawerNow.utilityBtn)
return
tabSeen := false
if (!WaitStableRect(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).sympTab, 3000, &tabSeen) && tabSeen) {
Tip("⚠️ 검색 도구 서랍이 움직임을 멈추지 않아('증상검색' 탭 위치 확인 실패) 저장 전에 중단합니다." F2Part2NextHint(aiClicked), 3000)
return
}
}
if (!drawerNow.sympTab) {
Tip("⚠️ 검색 도구 서랍을 찾지 못해 F2 2부(증상 입력)를 중단합니다." F2Part2NextHint(aiClicked), 3000)
if (!drawerNow.isSearchOpen && !drawerNow.utilityBtn)
UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])
else
UIAHelper.LogNearMiss(chromeHwnd, "증상검색 탭", [50019], ["증상검색"])
return
}
Tip("🔍 [F2] 증상검색 탭 선택", 0)
F2Step("증상검색 탭 선택", false)
FocusSettle()
if RecModalBlocks("증상검색 탭 선택")
return
clickTick := A_TickCount
SafeClick(drawerNow.sympTab.cx, drawerNow.sympTab.cy, 65, 60, drawerNow.sympTab)
if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick)) {
if RecModalBlocks("증상검색 탭 선택")
return
Tip("⚠️ 검색 도구가 '증상검색' 탭으로 전환된 것을 확인하지 못해 저장 전에 중단합니다." F2Part2NextHint(aiClicked), 3000)
return
}
drawerNow := drawerTab
if (!drawerNow.searchInput) {
Tip("⚠️ 증상검색 'Search' 입력창을 찾지 못해 F2 2부(증상 입력)를 중단합니다." F2Part2NextHint(aiClicked), 3000)
UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])
return
}
drawerLeftX   := drawerNow.searchInput.x
treeMinY      := drawerNow.searchInput.y + 25
F2Step("증상 검색", false)
if !IsObject(sympBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY)) {
Tip("⚠️ 증상 목록 화면을 읽지 못해 저장 전에 중단합니다. (화면 스캔 실패 - 증상은 직접 선택해 주세요)", 3000)
return
}
if RecModalBlocks("증상 검색")
return
sympSigBefore := UIAHelper.TreeSignature(sympBefore)
if (drawerNow.searchInput.value == symptomInfo.keyword && LastSympSearch.term == symptomInfo.keyword
&& LastSympSearch.sig == sympSigBefore && sympBefore.Length >= 1) {
Tip("✍️ [F2] 증상 검색: " symptomInfo.name " (기존 검색 결과 사용)", 0)
sympPrevSig := ""
} else {
Tip("✍️ [F2] 증상 검색: " symptomInfo.name, 0)
sympPrevSig := sympSigBefore
if !SafeClick(drawerNow.searchInput.cx, drawerNow.searchInput.cy, 65, 50, drawerNow.searchInput)
return
searchFocusCt := 0
if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
UIAHelper.recModalSeen := true
RecModalBlocks("증상 검색")
return
}
Log("F2   증상 Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단")
Tip("⚠️ 증상검색 'Search' 칸에 커서가 들어가지 않아 저장 전에 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 검색어 입력 전에 멈췄습니다. 증상은 직접 선택해 주세요)", 3500)
return
}
LogSearchFocusKind("F2   증상", searchFocusCt)
Send("^a{Backspace}")
Sleep(60)
SendText(symptomInfo.keyword)
Sleep(60)
Send("{Enter}")
Sleep(100)
}
Tip("🎯 [F2] 소분류 선택", 0)
F2Step("증상 선택")
sympStale := (LastSympSearch.term != symptomInfo.keyword) ? LastSympSearch.sig : ""
sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 5000, sympPrevSig, symptomInfo.keyword, false, sympStale)
sympRerunStop := false
if (!sympItem && sympPrevSig != "" && RerunDrawerSearch(chromeHwnd, "sympTab", symptomInfo.keyword, &sympRerunStop))
sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 5000, sympPrevSig, symptomInfo.keyword, false, sympStale)
if (sympRerunStop) {
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
UIAHelper.recModalSeen := true
RecModalBlocks("증상 검색")
return
}
Tip("⚠️ 증상 검색을 다시 하려고 'Search' 칸을 눌렀지만 커서가 들어가지 않아 저장 전에 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 멈췄습니다. 증상은 직접 선택해 주세요)", 3500)
return
}
if RecModalBlocks("증상 선택")
return
if (!sympItem) {
Tip("⚠️ 증상 소분류 목록을 찾지 못해 저장 전에 중단합니다. (검색어: " symptomInfo.keyword ")" TreeMixedHint() F2Part2NextHint(aiClicked), 3500)
return
}
newLast := { term: symptomInfo.keyword, sig: sympItem.listSig }
if (newLast.term != LastSympSearch.term || newLast.sig != LastSympSearch.sig)
SaveLastSearch("Symp", newLast)
LastSympSearch := newLast
Log("UIA  증상 소분류 선택상태=" sympItem.selected)
sympSt := ClickTreeItemVerified(chromeHwnd, 3, 1, sympItem, drawerLeftX, treeMinY, 250)
if (sympSt == -3 || (sympSt == -4 && RecModalBlocks("증상 선택")))
return
if (sympSt == 0) {
Tip("⚠️ 증상 소분류 '" sympItem.name "' 선택이 확인되지 않아 저장 전에 중단합니다.`n증상을 직접 선택한 뒤 [저장]을 눌러 주세요."
. (aiResumed ? "" : "`n(저장하면 상담 결과 추천 창은 자동으로 감지합니다)"), 3500)
if (!aiResumed)
StartRecommendWatcher()
return
}
Tip("💾 [F2] 상담 내용 저장 중...", 0)
F2Step("저장 클릭")
if (drawerNow.saveBtn) {
saveX := drawerNow.saveBtn.cx, saveY := drawerNow.saveBtn.cy
} else if (Step3Context.saveBtnX && drawerNow.prodTab
&& Abs(drawerNow.prodTab.cx - Step3Context.prodTabX) <= 3 && Abs(drawerNow.prodTab.cy - Step3Context.prodTabY) <= 3) {
saveX := Step3Context.saveBtnX, saveY := Step3Context.saveBtnY
Log("F2   저장 단추: 1부 UIA 좌표 사용 (서랍 위치가 1부와 같음)")
} else {
Log("F2   저장 단추 미발견 -> 저장하지 않고 중단")
Tip("⚠️ 검색 도구의 [저장] 단추를 찾지 못해 저장하지 않았습니다.`n증상까지 선택된 상태이니 화면에서 직접 [저장]을 눌러 주세요."
. (aiResumed ? "" : "`n(저장하면 상담 결과 추천 창은 자동으로 감지합니다)"), 6000)
UIAHelper.LogNearMiss(chromeHwnd, "저장 단추", [50000], ["저장"])
if (!aiResumed)
StartRecommendWatcher()
return
}
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1)
UIAHelper.recModalSeen := true
if RecModalBlocks("[저장] 클릭")
return
saveTick := A_TickCount
if !SafeClick(saveX, saveY, 65, 80, drawerNow.saveBtn)
return
finished := true
F2ProgCommit()
Tip("🔽 [F2] 검색 도구 최소화...", 0)
F2Step("검색 도구 최소화", false)
minSkipped := false
modalUp := (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1)
minClicked := false
if (modalUp) {
minSkipped := true
Log("F2   저장 직후 추천 창이 이미 떠 있어 서랍 최소화 생략")
} else if (drawerNow.utilityBtn)
minClicked := SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 60, drawerNow.utilityBtn)
else if (Step3Context.searchToolX)
minClicked := SafeClick(Step3Context.searchToolX, Step3Context.searchToolY, 65, 60)
else if (drawerNow.minBtn)
minClicked := SafeClick(drawerNow.minBtn.cx, drawerNow.minBtn.cy, 65, 60, drawerNow.minBtn)
else if (Step3Context.minBtnX)
minClicked := SafeClick(Step3Context.minBtnX, Step3Context.minBtnY, 65, 60)
else {
minSkipped := true
Log("F2   최소화·검색 도구 단추를 찾지 못해 서랍을 그대로 둠")
}
if (minClicked && !WaitUntil(() => !UIAHelper.ScanSearchToolDrawer(chromeHwnd).isSearchOpen, 1500, 100, 2) && IsMacroRunning) {
minSkipped := true
Log("F2   서랍 접기 눌렀지만 접힘 확인 안 됨 -> 완료 안내에 '직접 접어 주세요'")
}
Log("F2   저장 뒤 추천 창 " (modalUp ? "클릭 직후 이미 떠 있음 (저장 반영 미확인)" : "아직 없음 -> 감시로 넘김 (저장 클릭 뒤 " (A_TickCount - saveTick) "ms)"))
doneNote := (minSkipped ? (modalUp ? "`n(추천 창이 먼저 떠서 검색 도구 서랍은 그대로 두었습니다)" : "`n(검색 도구 서랍은 직접 접어 주세요)") : "")
. (aiSkipped ? "`nℹ️ AI 추천 단추가 보이지 않아 AI 추천은 건너뛰었습니다." : "")
. (aiResumed ? "`nℹ️ 같은 계약의 추천 창이 이미 떠서 AI 추천은 다시 누르지 않았습니다." : "")
logNote  := (minSkipped ? " / 서랍 최소화 생략" : "") (aiSkipped ? " / AI 추천 건너뜀" : "") (aiResumed ? " / AI 추천 생략(같은 계약)" : "")
runNote  := (modalUp ? "추천 창이 먼저 떠 저장 반영 미확인" : "")
if (minSkipped)
runNote .= (runNote != "" ? ", " : "") "서랍 최소화 생략"
if (aiSkipped)
runNote .= (runNote != "" ? ", " : "") "AI 추천 건너뜀"
if (aiResumed)
runNote .= (runNote != "" ? ", " : "") "AI 추천 생략(같은 계약)"
runResult := "완료" (runNote != "" ? "(" runNote ")" : "")
if (modalUp) {
Tip("⚠️ [F2] [저장]을 누른 직후 상담 결과 추천 창이 이미 떠 있어, 서랍 [저장]이 눌렸는지 확인하지 못했습니다.`n"
. "추천 창을 처리한 뒤 검색 도구에서 증상 선택과 [저장]을 확인해 주세요." doneNote, 5000
, "⚠️ [F2] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 직후 추천 창 (저장 반영 미확인)" logNote)
} else {
Tip("🎉 [F2 완료] " prodInfo.mid " / " symptomInfo.name " 저장 단추를 눌렀습니다." doneNote
. (aiResumed ? "" : "`n⏳ 상담 결과 추천 창이 뜨면 메뉴를 띄웁니다 (안 뜨는 경우도 있음)"), 3000
, "🎉 [F2 완료] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 단추 누름" logNote)
if (!aiResumed)
StartRecommendWatcher()
AiClickContract := ""
}
}
finally {
EndMacro(finished ? (runResult != "" ? runResult : "완료") : F2AbortResult())
RestoreStep3Clipboard()
Step3Context := {}
if (!finished)
F2ShowAbortNotice(aiClicked && !AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick))
}
if (modalUp)
SetTimer(ShowRecommendMenuIfIdle, -1)
}
StartRecommendWatcher() {
global RecommendWatchStartTick, RecommendWatchActive, RecommendWatchPeriod, RecommendWatchMaxMs, RecommendWaitSec
RecommendWatchMaxMs     := RecommendWaitSec * 1000
RecommendWatchStartTick := A_TickCount
RecommendWatchActive    := true
RecommendWatchPeriod    := 350
SetTimer(WatchRecommendModal, 350)
}
StopRecommendWatcher() {
global RecommendWatchActive
RecommendWatchActive := false
SetTimer(WatchRecommendModal, 0)
}
WatchRecommendModal() {
global TargetChromeHwnd, IsMacroRunning, RecommendWatchStartTick, RecommendWatchActive, RecommendWatchPeriod, RecommendWatchMaxMs
if (!RecommendWatchActive) {
SetTimer(WatchRecommendModal, 0)
return
}
if ((A_TickCount - RecommendWatchStartTick) > RecommendWatchMaxMs) {
StopRecommendWatcher()
if (IsMacroRunning || PopupManager.IsOpen)
return
if (A_IsSuspended) {
Tip("ℹ️ 일시정지 중이라 상담 결과 추천 창 감시를 멈췄습니다.`n추천 창이 떠 있으면 F8로 다시 켠 뒤 F2를 눌러 추천 메뉴를 열어 주세요.", 3000)
return
}
lastHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
lastOpen := lastHwnd ? UIAHelper.IsRecommendModalOpen(lastHwnd) : 0
if (IsMacroRunning || PopupManager.IsOpen || RecommendWatchActive)
return
if (A_IsSuspended) {
Tip("ℹ️ 일시정지 중이라 상담 결과 추천 창 감시를 멈췄습니다.`n추천 창이 떠 있으면 F8로 다시 켠 뒤 F2를 눌러 추천 메뉴를 열어 주세요.", 3000)
return
}
if (lastOpen == 1) {
ShowRecommendMenu()
return
}
Tip("ℹ️ 상담 결과 추천 창이 " (RecommendWatchMaxMs // 1000) "초 동안 뜨지 않아 기다리기를 멈췄습니다.`n나중에 뜨면 F2를 눌러 추천 메뉴를 열 수 있습니다.", 3000)
return
}
if (IsMacroRunning || PopupManager.IsOpen || A_IsSuspended)
return
chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
return
t0 := A_TickCount, st0 := RecommendWatchStartTick
if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {
if (!RecommendWatchActive || IsMacroRunning || PopupManager.IsOpen || A_IsSuspended || RecommendWatchStartTick != st0)
return
StopRecommendWatcher()
ShowRecommendMenu()
return
}
if (RecommendWatchActive && RecommendWatchStartTick == st0) {
p := Max(((A_TickCount - RecommendWatchStartTick) < 10000) ? 350 : 1000, Min(3000, (A_TickCount - t0) * 2))
if (Abs(p - RecommendWatchPeriod) >= 100)
RecommendWatchPeriod := p, SetTimer(WatchRecommendModal, p)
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
onCancel: (*) => Tip("❌ 추천 선택 취소됨", 1000),
rows: [
{ key: "F1", text: "[F1]  1번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(1) },
{ key: "F2", text: "[F2]  2번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(2) },
{ key: "F3", text: "[F3]  3번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(3) },
{ key: "F4", text: "[F4]  선택안함 (무상 ➔ 처리내용 직행)", fontOpt: "s10 bold", color: "FFD54F", stepY: 32, action: (*) => ProcessRecommendSelect(4) },
{ text: "선택 시: (유형체크) ➔ 무상선택 ➔ 처리내용 포커스 ➔ 이력셋(F4) 실행", fontOpt: "s9 norm", color: "81C784", align: "Center", stepY: 22 }
]
})
}
ProcessRecommendSelect(choice) {
global TargetChromeHwnd, IsMacroRunning
PopupManager.Close()
if !CanStartMacro()
return
chromeHwnd := GetTargetChromeHwnd()
if (!chromeHwnd) {
Tip("⚠️ 세일즈포스 창을 찾을 수 없습니다.", 2000)
return
}
if ((envErr := CheckClickEnv(chromeHwnd)) != "") {
Tip("⚠️ [상담결과 중단] " envErr, 6000)
return
}
BeginMacro("상담결과 추천 선택")
needFreeCheck := false, freeMissing := false, focusOk := -1
runResult := ""
try {
if (!ActivateWin(chromeHwnd, 2)) {
runResult := "중단 - 세일즈포스 창 활성화 실패"
Tip("⚠️ 세일즈포스 창 활성화에 실패했습니다.", 2000)
return
}
need := (choice >= 1 && choice <= 3) ? choice : 0
modal := 0
Ready() => ((modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.rowCells.Length >= need)
WaitUntil(Ready, 2000, 100, 2)
if (!IsObject(modal) || !modal.bodyEdit) {
runResult := "중단 - 추천 창 요소 못 찾음"
Tip("⚠️ 상담 결과 추천 모달 요소를 찾을 수 없습니다.", 2000)
UIAHelper.LogNearMiss(chromeHwnd, "추천 창 처리내용", [50004], ["처리"])
return
}
if (need) {
row := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
if (row && !row.off) {
cbX := row.cx, cbY := row.cy
} else {
Log("REC  추천 " need "번 행 미발견/화면 밖 (잡힌 행 " modal.rowCells.Length "개) -> 클릭 없이 중단")
runResult := "중단 - 추천 " need "번 행 못 찾음"
Tip("⚠️ 추천 " need "번 행을 화면에서 찾지 못했습니다 (보이는 행 " modal.rowCells.Length "개).`n"
. "상담 결과 추천 창에서 유형을 직접 선택한 뒤, 무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 4500)
return
}
Tip("📌 [상담결과] " need "번 상담유형 선택 중...", 0)
rowBefore := UIAHelper.InnerCheckState(row)
if !SafeClick(cbX, cbY, 85, 60, row)
return
if !WaitUntil(() => (modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit, 2000, 50, 1) {
runResult := "중단 - 유형 체크 뒤 추천 창 다시 못 찾음"
Tip("⚠️ 추천 유형 체크 뒤 상담 결과 추천 창을 다시 찾지 못해 중단했습니다.`n무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 3500)
return
}
RowCheckNow() {
r2 := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
return r2 ? UIAHelper.InnerCheckState(r2) : -1
}
rowAfter := RowCheckNow()
if (rowAfter == 0)
WaitUntil(() => ((modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit && (rowAfter := RowCheckNow()) != 0), 1000, 100, 2)
Log("REC  추천 " need "번 체크 상태: 누르기 전 " rowBefore " -> 누른 뒤 " rowAfter " (1 체크 / 0 아님 / -1 판정 불가)")
if (rowAfter == 0) {
runResult := "중단 - 추천 " need "번 유형 체크 " (rowBefore == 1 ? "풀림" : "반영 안 됨")
Tip("⚠️ 추천 " need "번 유형 " (rowBefore == 1 ? "체크가 이미 돼 있어 누른 결과 체크가 풀렸습니다." : "체크가 반영되지 않았습니다.") "`n"
. "상담 결과 추천 창에서 유형 체크를 직접 확인한 뒤, 무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 5000)
return
}
}
muT := modal.freeRadio ? modal.freeRadio : modal.freeLabel
if (muT) {
muX := muT.cx
muY := muT.cy
} else {
muX := 0, muY := 0
freeMissing := true
Log("REC  '무상' 단추 미발견 -> 선택하지 않음")
UIAHelper.LogNearMiss(chromeHwnd, "무상", [50013, 50026], ["무상"])
}
if (muT) {
Tip("📌 [상담결과] '무상' 선택 중...", 0)
if !SafeClick(muX, muY, 85, 120, muT)
return
needFreeCheck := (modal.freeRadio ? true : false)
}
Tip("✍️ [상담결과] '처리내용' 포커스 ➔ 이력셋(F4) 실행...", 0)
if !SafeClick(modal.bodyEdit.x + 80, modal.bodyEdit.cy, 85, 60, modal.bodyEdit)
return
n := "", v := "", ct := 0
focusOk := WaitUntil(() => (!UIAHelper.GetFocused(&n, &v, false, &ct) ? -1 : (n == "처리내용") ? 1 : (ct == 50004 && n != "") ? 0 : -1), 1000, 50, 2)
if (focusOk != 1)
Log("REC  처리내용 포커스 " ((focusOk == 0) ? "확인 안 됨 (다른 편집칸)" : "판정 불가") " (포커스 이름 길이 " StrLen(n) " / 종류 " ct ")")
runResult := (focusOk == 0) ? "중단 - 처리내용 커서 확인 안 됨(이력셋 팝업 안 띄움)"
: freeMissing ? "완료(무상 못 찾음)" : "완료"
ToolTip()
} finally {
EndMacro(runResult)
}
if (focusOk == 0) {
Tip("⚠️ '처리내용' 칸에 커서가 있는지 확인되지 않았습니다.`n칸을 클릭한 뒤 F4로 이력셋을 선택해주세요.", 3500)
return
}
ShowHistoryMenu()
if (needFreeCheck)
SetTimer(CheckFreeRadioAfterPopup.Bind(chromeHwnd, 1), -500)
else if (freeMissing)
SetTimer(() => Tip("⚠️ '무상' 단추를 찾지 못해 선택하지 않았습니다. 상담 결과 추천 창에서 직접 선택해 주세요.", 4000), -300)
}
CheckFreeRadioAfterPopup(chromeHwnd, n := 1) {
global IsMacroRunning
if (IsMacroRunning)
return
check := UIAHelper.ScanRecommendModal(chromeHwnd)
if !(check.freeRadio && check.freeRadio.selected == 0)
return
if (n < 3) {
SetTimer(CheckFreeRadioAfterPopup.Bind(chromeHwnd, n + 1), -500)
return
}
Tip("⚠️ '무상' 선택이 확인되지 않았습니다. 상담 결과 추천 창에서 직접 확인해주세요.", 3500)
}
ScanTreeBaseline(chromeHwnd, col, drawerLeftX, treeMinY, allSel := false) {
items := []
ok := WaitUntil(() => ((items := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, allSel ? -1 : 0)), UIAHelper.lastScanOk), 1500, 50, 2)
if (!ok)
Log("UIA  서랍 목록 기준 스캔 실패 (" col "열)")
return ok ? items : 0
}
ClickTreeItemVerified(chromeHwnd, col, idx, item, drawerLeftX, treeMinY, postWait) {
global IsMacroRunning
if (UIAHelper.recModalSeen)
return -4
if !SafeClick(item.cx, item.cy, 65, 60, item)
return -3
st := "", fresh := 0
Check() {
rows := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, idx)
if (!UIAHelper.lastScanOk)
return 0
same := (rows.Length >= idx && rows[idx].name == item.name)
if (same)
fresh := rows[idx]
st := same ? rows[idx].selected : -2
return (st == 1 || st == -1) ? 1 : 0
}
WaitUntil(Check, 1500, 50, 2)
if (UIAHelper.recModalSeen)
return -4
if (st == 0 && IsMacroRunning) {
Log("UIA  목록 행 선택 미반영 -> 1회 다시 누름 (" col "열 " idx "번)")
again := fresh ? fresh : item
if !SafeClick(again.cx, again.cy, 65, 120, again)
return -3
st := ""
WaitUntil(Check, 1500, 50, 2)
}
if (st == "")
st := -1
if (st != 1) {
Log("UIA  목록 행 선택 확인 " ((st == 0) ? "안 됨 (다시 눌러도 선택 안 됨)" : (st == -2) ? "불가 (행 이름이 바뀜)" : "불가 (선택 상태를 읽을 수 없음)") " (" col "열 " idx "번)")
if (st != 0)
Sleep(Max(0, postWait - 60))
}
return st
}
RecModalBlocks(stage, part2 := true) {
if !UIAHelper.recModalSeen
return false
Log("F2   상담 결과 추천 창이 떠 있어 '" stage "' 전에 중단")
Tip(part2 ? "⚠️ AI 추천 결과(상담 결과 추천 창)가 먼저 떠서 " stage " 전에 멈췄습니다.`n잠시 뒤 뜨는 추천 메뉴(F1~F4)로 추천 창을 처리한 뒤, 검색 도구의 증상 선택과 [저장]은 직접 해 주세요.`n(메뉴가 안 뜨면 F2)"
: "⚠️ 상담 결과 추천 창이 떠 있어 " stage " 전에 F2를 멈췄습니다.`n잠시 뒤 뜨는 추천 메뉴(F1~F4)로 추천 창을 처리한 뒤 F2를 다시 눌러 주세요.", 5000)
SetTimer(ShowRecommendMenuIfIdle, -800)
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
TreeMixedHint() => (UIAHelper.treeMixed ? "`n(목록 열 구분이 화면과 맞지 않습니다. 크롬 확대 100%(Ctrl+0)인지 확인해 주세요)" : "")
. (UIAHelper.treeScrolled ? "`n(목록이 아래로 스크롤되어 있어 몇 번째 항목인지 알 수 없습니다. 목록을 맨 위로 올려 주세요)" : "")
RerunDrawerSearch(chromeHwnd, tabKey, term, &focusStop := false) {
global IsMacroRunning
focusStop := false
if (!IsMacroRunning)
return false
d := UIAHelper.ScanSearchToolDrawer(chromeHwnd, tabKey)
if (UIAHelper.recModalSeen) {
Log("RETRY 추천 창이 서랍을 덮어 검색 재실행 생략 (" tabKey ")")
return false
}
tab := d.%tabKey%
if (!d.searchInput || !tab || tab.selected == 0) {
Log("RETRY 검색 재실행 생략 (" tabKey " " (tab ? "선택상태 " tab.selected : "탭 없음") " / 입력칸 " (d.searchInput ? "있음" : "없음") ")")
return false
}
Log("RETRY 목록 갱신 확인 안 됨 -> 검색 1회 다시 실행 (" tabKey ")")
if !SafeClick(d.searchInput.cx, d.searchInput.cy, 65, 50, d.searchInput)
return false
searchFocusCt := 0
if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
focusStop := true
Log("RETRY 검색 재실행: Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단 (" tabKey ")")
return false
}
LogSearchFocusKind("RETRY 검색 재실행 (" tabKey ")", searchFocusCt)
if (d.searchInput.value != term) {
Send("^a{Backspace}")
Sleep(60)
SendText(term)
Sleep(60)
}
Send("{Enter}")
Sleep(100)
return true
}
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 3000) {
global IsMacroRunning
last := 0
IsSwitched() {
last := UIAHelper.ScanSearchToolDrawer(chromeHwnd, tabKey)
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
if (IsMacroRunning && !UIAHelper.recModalSeen && last && last.%tabKey% && last.%tabKey%.selected == 0) {
Log("RETRY 검색 도구 탭 재클릭: " tabKey " (선택 안 됨 확인)")
if SafeClick(last.%tabKey%.cx, last.%tabKey%.cy, 65, 60, last.%tabKey%) {
clickTick := A_TickCount
if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
Log("UIA  검색 도구 탭 전환 확인 (재클릭 뒤): " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
return r
}
}
}
Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
if (last && last.%tabKey% && last.%tabKey%.selected != 0 && !last.searchInput)
UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])
return 0
}
ProcessStep4_SendMessage() {
global IsMacroRunning
if !CanStartMacro()
return
ShowSendOptionMenu()
}
BuildSendContentText(includePaymentChange := false) {
global SendContentText, CurrentProductGroup
if (!includePaymentChange)
return SendContentText
prod := Trim(CurrentProductGroup)
paymentLine := (prod != "" ? prod " " : "") "납부방법 변경 완료 하였습니다."
if (nlPos := InStr(SendContentText, "`n")) {
firstLine := RTrim(SubStr(SendContentText, 1, nlPos - 1), "`r")
restBody  := LTrim(SubStr(SendContentText, nlPos + 1), "`r`n")
return firstLine "`n`n" paymentLine "`n`n" restBody
}
return SendContentText "`n`n" paymentLine
}
F3ResultToGita(hwnd) {
global IsMacroRunning, BgStopNote
target := "기타_기타"
t0 := A_TickCount
editOpened := false
Skip(why, what) {
Log("F3   처리결과 못 바꿈 -> 저장 안 하고 발송업무 계속: " why)
return { stop: false, note: "처리결과 못 바꿈(" why ")", warn: "`n⚠️ " what " 처리결과를 '" target "'로 바꾸지 못했습니다. 직접 바꿔 주세요." }
}
RecSkip(stage) {
Log("F3   처리결과 멈춤: 추천 창이 떠 있음 (" stage ") -> 더 누르지 않음")
return { stop: false, note: "처리결과 건너뜀(추천 창)"
, warn: "`n⚠️ 추천 창이 떠 있어 처리결과를 '" target "'로 저장하지 않았습니다." (editOpened ? " (편집 모드가 열려 있음 - 직접 [저장]하거나 [취소]해 주세요)" : "") }
}
NoRect(r) => (r.cx == 0 && r.cy == 0)
Tip("🗂️ [F3] 처리결과 '" target "'로 바꾸는 중...", 0)
s := UIAHelper.ScanResultField(hwnd)
if (!s.ok)
return Skip("화면 읽기 실패", "처리결과 칸을 읽지 못해")
if (s.recModal)
return RecSkip("시작")
if (s.ambiguous != "")
return Skip("처리결과 칸이 여럿(" s.ambiguous ")", "상담 화면에 처리결과 칸이 여럿 보여 (다른 고객 화면이 열려 있는지 확인)")
if (!s.combo && s.row && s.rowValue == target) {
Log("F3   처리결과 이미 '" target "' -> 건너뜀")
return { stop: false, note: "처리결과 이미 " target, warn: "" }
}
fromVal := s.combo ? s.combo.value : s.rowValue
if (!s.combo) {
if (!s.pencil || NoRect(s.pencil))
return Skip("처리결과 칸 못 찾음", "상담 화면에서 처리결과 칸을 찾지 못해 ('고객상담' 탭인지 확인)")
BgStopNote := "처리결과는 아직 바꾸지 않았습니다 (연필 누르기 전)"
if !SafeClick(s.pencil.cx, s.pencil.cy, 50, 60, s.pencil)
return { stop: true, note: "처리결과 연필 누르지 못함", warn: "" }
editOpened := true
if !WaitUntil(() => ((s := UIAHelper.ScanResultField(hwnd)).combo || s.recModal || s.ambiguous != ""), 3000, 50)
return Skip("편집 칸 안 열림", "연필을 눌렀지만 편집 칸이 열리지 않아")
if (s.recModal)
return RecSkip("연필 뒤")
if (s.ambiguous != "")
return Skip("처리결과 칸이 여럿(" s.ambiguous ")", "상담 화면에 처리결과 칸이 여럿 보여 (편집 모드가 열려 있으면 직접 [취소]해 주세요)")
}
editNote := " (편집 모드가 열려 있으면 직접 고르고 [저장]하거나 [취소]해 주세요)"
if (s.combo.value != target) {
if NoRect(s.combo)
return Skip("콤보 위치 못 읽음", "처리결과 편집 칸의 위치를 읽지 못해" editNote)
BgStopNote := "처리결과 편집 모드가 열려 있습니다 (값은 아직 안 바꿈 - 직접 바꾸고 [저장]하거나 [취소]해 주세요)"
if !SafeClick(s.combo.cx, s.combo.cy, 50, 60, s.combo)
return { stop: true, note: "처리결과 콤보 누르지 못함", warn: "" }
PickOpt() {
s := UIAHelper.ScanResultField(hwnd, target, true)
if (s.recModal)
return "REC"
return (s.opt && !NoRect(s.opt) && s.combo && s.combo.expanded == 1) ? s.opt : 0
}
if !(opt := WaitUntil(PickOpt, 3000, 50))
return (s.optCount > 1)
? Skip("'" target "' 항목 " s.optCount "개(여럿 - 고르지 않음)", "목록에 '" target "' 항목이 여럿 보여" editNote)
: Skip("'" target "' 항목 못 찾음", "목록에서 '" target "' 항목을 찾지 못해" editNote)
if !IsObject(opt)
return RecSkip("목록 연 뒤")
if !SafeClick(opt.cx, opt.cy, 50, 60, opt)
return { stop: true, note: "처리결과 '" target "' 누르지 못함", warn: "" }
if !WaitUntil(() => (((s := UIAHelper.ScanResultField(hwnd)).combo && s.combo.value == target) || s.recModal), 1500, 50)
return Skip("값이 안 바뀜", "'" target "'를 눌렀지만 값이 바뀐 것을 확인하지 못해" editNote)
if (s.recModal)
return RecSkip("값 확인 뒤")
}
if (s.recModal)
return RecSkip("저장 전")
if (s.pairs != 1 || !s.save || s.save.enabled == 0 || NoRect(s.save)) {
why := (s.pairs == 0) ? "편집 아래 [저장] 못 찾음" : (s.pairs > 1) ? "편집 아래 [취소]·[저장] 짝이 " s.pairs "개" : "[저장] 사용 불가"
Log("F3   처리결과 저장 못 함 -> 발송업무 계속: " why)
return { stop: false, note: "처리결과 저장 못 함(" why ")"
, warn: "`n⚠️ 편집 아래 [저장]을 정할 수 없어 처리결과를 '" target "'로 골라만 두고 저장하지 않았습니다. [저장]을 직접 눌러 주세요." }
}
BgStopNote := "처리결과는 '" target "'로 골라 두었고 [저장]은 누르지 못했습니다 - 화면에서 [저장]을 직접 눌러 주세요"
saveTick := A_TickCount
if !SafeClick(s.save.cx, s.save.cy, 50, 60, s.save)
return { stop: true, note: "처리결과 [저장] 누르지 못함", warn: "" }
BgStopNote := ""
if WaitUntil(() => ((s := UIAHelper.ScanResultField(hwnd)).ok && !s.combo && s.row && s.rowValue == target), 5000, 100) {
Log("F3   처리결과 '" fromVal "' -> '" target "' 저장 확인 (저장 클릭 뒤 " (A_TickCount - saveTick) "ms / 전체 " (A_TickCount - t0) "ms)")
return { stop: false, note: "처리결과 " target " 저장", warn: "" }
}
Log("F3   처리결과 [저장] 누름 -> 저장 확인 안 됨 (편집 칸 " (s.combo ? "남아 있음" : "닫힘") " / 보기 화면 값 '" s.rowValue "') -> 다시 누르지 않고 발송업무 계속")
return { stop: false, note: "처리결과 저장 확인 안 됨", warn: "`n⚠️ 처리결과 [저장]을 눌렀지만 저장이 확인되지 않았습니다. 화면에서 처리결과를 확인해 주세요." }
}
ExecuteStep4_SendMessage(includePaymentChange := false, resetVars := false, pressSend := false) {
global SendTitleText, SendContentText, IsMacroRunning
global Step4ClipBakText, Step4ClipBakAll, AiClickTick, RecShownTick, BgStopNote
global SendMsgProblem
if !CanStartMacro()
return
Configs.Send.Load()
if (SendMsgProblem != "") {
Log("F3   발송문구 설정에 " SendMsgProblem " 섞임 -> 제목·내용 입력 전 중단 (크롬 창 건드리기 전)")
Tip("⚠️ HK_설정.txt [발송문구]에 " SendMsgProblem "이(가) 섞여 있어 F3를 멈췄습니다. (고객 문자에 들어가지 않도록 - 입력·보내기 안 함)"
. "`n설정 파일의 [발송문구] 구역 끝을 확인해 고친 뒤 저장하고 F3를 다시 눌러 주세요.", 6000)
return
}
finalContentText := BuildSendContentText(includePaymentChange)
targetHwnd := GetTargetChromeHwnd()
wasMin := false
try wasMin := (targetHwnd && WinGetMinMax("ahk_id " targetHwnd) == -1)
if (!targetHwnd || !ActivateWin(targetHwnd)) {
Tip("⚠️ 세일즈포스 상담 창을 찾을 수 없습니다. (Alt+Q로 먼저 고정해주세요)", 2500)
return
}
if ((envErr := CheckClickEnv(targetHwnd)) != "") {
Tip("⚠️ [F3 중단] " envErr, 6000)
return
}
actTick := A_TickCount
if (wasMin)
Sleep(80)
FocusSettle() => Sleep(Max(0, 80 - (A_TickCount - actTick)))
BeginMacro("F3 발송업무")
StopRecommendWatcher()
clipBackedUp := false
bodyWasEmpty := false
runResult    := ""
resNote      := ""
resWarn      := ""
try {
Step4ClipBakText := A_Clipboard
Step4ClipBakAll  := ClipboardAll()
clipBackedUp := true
ReleaseModifiers(15)
resStep := F3ResultToGita(targetHwnd)
resNote := resStep.stop ? "" : resStep.note
resWarn := resStep.warn
if (resStep.stop) {
runResult := "중단 - " resStep.note
return
}
BgStopNote := ""
Tip("🚀 [F3] 제목 & 내용 입력칸 UIA 탐색 중...", 0)
rect := GetWinRect(targetHwnd)
startY := rect[2] + 200
tabMinY := rect[2] + Round(185 * UIAHelper.ScaleOf(targetHwnd))
titleBoxX := 0
titleBoxY := 0
bodyBoxX  := 0
bodyBoxY  := 0
RecModalStop(stage) {
runResult := "중단 - 추천 창이 떠 있음(" stage " 전)"
Tip("⚠️ 상담 결과 추천 창이 떠 있어 " stage " 전에 F3를 멈췄습니다.`n추천 창을 먼저 처리(저장/닫기)한 뒤 F3를 다시 눌러 주세요.", 4000)
return true
}
sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)
if (sendUIA.recModal && RecModalStop("발송업무 입력"))
return
ScrollToSend() {
scrollWhat := UIAHelper.ScrollSendIntoView(targetHwnd, startY, tabMinY)
if (scrollWhat == "")
return 0
Log("F3   발송업무 " scrollWhat "이 화면 밖 -> 보이도록 스크롤 요청")
scrollScan := 0
WaitUntil(() => ((scrollScan := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit && scrollScan.bodyEdit)
|| (scrollWhat == "탭" && scrollScan.sendTab) || scrollScan.recModal, 3000, 50)
return scrollScan
}
tabOnly := (sendUIA.sendTab && !sendUIA.titleEdit && !sendUIA.bodyEdit)
if (!(sendUIA.titleEdit && sendUIA.bodyEdit) && !tabOnly && (scrolled := ScrollToSend()))
sendUIA := scrolled
if (sendUIA.recModal && RecModalStop("발송업무 입력"))
return
tabClicked := false
if (!sendUIA.titleEdit && sendUIA.sendTab) {
FocusSettle()
tabClicked := SafeClick(sendUIA.sendTab.cx, sendUIA.sendTab.cy, 50, 60, sendUIA.sendTab)
if (!WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit, 3000, 100) && IsMacroRunning) {
sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, true, tabMinY)
if (!sendUIA.recModal && !sendUIA.titleEdit && sendUIA.sendTab && sendUIA.sendTab.selected == 0) {
Log("RETRY 발송업무 탭 재클릭 (선택 안 됨 확인)")
if SafeClick(sendUIA.sendTab.cx, sendUIA.sendTab.cy, 50, 60, sendUIA.sendTab)
WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit, 3000, 100)
}
}
}
if (tabClicked && IsMacroRunning && !sendUIA.recModal && !(sendUIA.titleEdit && sendUIA.bodyEdit)) {
if (scrolled := ScrollToSend())
sendUIA := scrolled
else if (sendUIA.titleEdit)
WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit && sendUIA.bodyEdit, 3000, 100)
}
if (sendUIA.recModal && RecModalStop("제목 입력"))
return
if (sendUIA.titleEdit) {
titleBoxX := sendUIA.titleEdit.x + Min(120, sendUIA.titleEdit.w // 2)
titleBoxY := sendUIA.titleEdit.cy
}
if (sendUIA.bodyEdit) {
bodyBoxX := sendUIA.bodyEdit.x + Min(120, sendUIA.bodyEdit.w // 2)
bodyBoxY := sendUIA.bodyEdit.y + Min(45, sendUIA.bodyEdit.h // 2)
}
if (titleBoxY < startY) {
titleBoxX := 0
titleBoxY := 0
}
if (titleBoxX == 0 && titleBoxY == 0) {
runResult := "중단 - '제목' 칸 못 찾음"
Tip("⚠️ '제목' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
UIAHelper.LogNearMiss(targetHwnd, "F3 제목·내용 칸", [50004], ["제목", "내용"])
return
}
if !(bodyBoxX != 0 && bodyBoxY >= startY) {
runResult := "중단 - '내용' 칸 못 찾음"
Tip("⚠️ '내용' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
UIAHelper.LogNearMiss(targetHwnd, "F3 제목·내용 칸", [50004], ["제목", "내용"])
return
}
InDrawer(x, y) => (sendUIA.drawerRc && x >= sendUIA.drawerRc.x && x <= sendUIA.drawerRc.x + sendUIA.drawerRc.w
&& y >= sendUIA.drawerRc.y && y <= sendUIA.drawerRc.y + sendUIA.drawerRc.h)
if (InDrawer(titleBoxX, titleBoxY) || InDrawer(bodyBoxX, bodyBoxY)) {
runResult := "중단 - 검색 도구 서랍이 제목·내용 칸을 가림"
Tip("⚠️ 검색 도구 서랍이 발송업무 '제목'·'내용' 칸을 가리고 있어 F3를 멈췄습니다.`n서랍을 최소화한 뒤 F3를 다시 눌러 주세요.", 4000)
return
}
bodyWasEmpty := (sendUIA.bodyEdit && sendUIA.bodyEdit.HasOwnProp("hasText") && !sendUIA.bodyEdit.hasText)
FocusSettle()
if !SafeClick(titleBoxX, titleBoxY, 50, 50, sendUIA.titleEdit)
return
if !WaitUntil(() => !FocusIsOtherEdit("제목"), 1000, 50, 2) {
runResult := "중단 - '제목' 칸 커서 확인 안 됨"
Tip("⚠️ '제목' 칸에 커서가 들어간 것을 확인하지 못해 중단했습니다.", 3500)
return
}
Send("^a{Backspace}")
Sleep(50)
SendText(SendTitleText)
titleTick := A_TickCount
A_Clipboard := ""
A_Clipboard := finalContentText
ClipWait(1.0)
clipTick := A_TickCount
Sleep(Max(0, 50 - (A_TickCount - titleTick)))
recPending := (AiClickTick && (A_TickCount - AiClickTick) < 15000 && RecShownTick < AiClickTick)
if (recPending && UIAHelper.IsRecommendModalOpen(targetHwnd) == 1) {
runResult := "중단 - 추천 창이 뜸('내용' 입력 전, 제목만 입력됨)"
Tip("⚠️ 상담 결과 추천 창이 떠서 '내용' 입력 전에 F3를 멈췄습니다. (제목은 입력됨)`n추천 창을 먼저 처리한 뒤 F3를 다시 눌러 주세요.", 4000)
return
}
if !SafeClick(bodyBoxX, bodyBoxY, 50, 50, sendUIA.bodyEdit)
return
if !WaitUntil(() => !FocusIsOtherEdit("내용"), 1000, 50, 2) {
runResult := "중단 - '내용' 칸 커서 확인 안 됨(제목만 입력됨)"
Tip("⚠️ '내용' 칸에 커서가 들어간 것을 확인하지 못해 중단했습니다. (제목은 입력됨)", 3500)
return
}
Send("^a{Backspace}")
Sleep(60)
Sleep(Max(0, 80 - (A_TickCount - clipTick)))
pasteRes := PasteAndConfirm(finalContentText, 100, false)
okDone := (pasteRes != 0)
if (pressSend && okDone && IsMacroRunning)
sendRes := F3PressSend(targetHwnd, startY, tabMinY, pasteRes)
if (pasteRes == 0)
runResult := pressSend ? "중단 - 내용 붙여넣기 확인 안 됨(보내기 안 누름)" : "완료(내용 붙여넣기 확인 안 됨)"
else if (!pressSend)
runResult := "완료" (resetVars ? "(변수삭제)" : "")
else if (!IsSet(sendRes))
runResult := "중단 - 보내기 전에 멈춤"
else
runResult := (sendRes.state == "sent") ? "완료(보내기 발송 확인" (resetVars ? " + 변수삭제" : "") ")"
: (sendRes.state == "skip") ? "중단 - 보내기 안 누름(확인 조건 불충족)"
: (sendRes.state == "unconfirmed") ? "완료(보내기 누름 - 발송 확인 안 됨)"
: "중단 - 보내기 단계에서 멈춤"
}
finally {
EndMacro(runResult . ((runResult != "" && resNote != "") ? " / " resNote : ""))
if !(IsSet(pasteRes) && (pasteRes == 0 || (pasteRes == 1 && bodyWasEmpty)))
Sleep(150)
if (clipBackedUp)
clipRestored := RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText)
Step4ClipBakAll := "", Step4ClipBakText := ""
}
clipWarn := (IsSet(clipRestored) && !clipRestored) ? "`n⚠️ 원래 클립보드를 되돌리지 못했습니다. 다음 붙여넣기 내용을 확인해주세요." : ""
clipWarn .= resWarn
if (IsSet(pasteRes) && pasteRes == 0) {
Tip("⚠️ 발송 내용이 붙은 것을 확인하지 못했습니다. 내용칸을 확인해주세요."
. (pressSend ? "`n('보내기'는 누르지 않았고 변수삭제도 하지 않았습니다)" : resetVars ? "`n(변수삭제는 하지 않았습니다)" : "") clipWarn, 3500)
return
}
if (IsSet(okDone) && okDone) {
if (pressSend) {
if (!IsSet(sendRes) || sendRes.state == "stopped")
return
if (sendRes.state != "sent") {
Tip(sendRes.msg clipWarn, 6000)
return
}
if (resetVars)
ResetSessionVariables()
Tip("🎉 [F3 완료] 제목 & 내용 입력 + 📨 보내기" (resetVars ? " + 🧹 변수삭제" : "") " 완료!" clipWarn, clipWarn != "" ? 3000 : 2000)
} else if (resetVars) {
ResetSessionVariables()
Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 + 🧹 변수삭제 완료!" clipWarn, clipWarn != "" ? 3000 : 2000)
} else {
Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 완료!" clipWarn, clipWarn != "" ? 3000 : 1500)
}
}
}
F3PressSend(hwnd, startY, tabMinY, pasteRes) {
global SendTitleText, BgStopNote
Norm(s) => Trim(RegExReplace(s, "\s+", " "))
keep := "`n(제목·내용은 입력돼 있습니다 / 변수삭제는 하지 않았습니다)"
Skip(why, logWhy) {
Log("F3   보내기 안 누름: " logWhy)
return { state: "skip", msg: "⚠️ " why "`n확인한 뒤 '보내기'를 직접 눌러 주세요." keep }
}
if (pasteRes != 1)
return Skip("내용이 들어간 것을 확인할 수 없어 '보내기'는 누르지 않았습니다.", "내용 붙여넣기 확인 불가(" pasteRes ")")
if (Norm(SendTitleText) == "")
return Skip("발송 제목(설정 [발송문구])이 비어 있어 '보내기'는 누르지 않았습니다.", "발송 제목 빈 값")
s := 0
WaitUntil(() => (s := UIAHelper.ScanSendMessageTab(hwnd, startY, false, tabMinY, true)).recModal
|| (s.sendBtn && s.sendBtn.enabled != 0), 1000, 100)
if (!IsObject(s))
return { state: "stopped", msg: "" }
if (s.recModal)
return Skip("상담 결과 추천 창이 떠 있어 '보내기'는 누르지 않았습니다. 추천 창을 먼저 처리해 주세요.", "추천 창 열림")
if (!s.titleEdit || !s.bodyEdit)
return Skip("제목·내용 칸을 다시 확인하지 못해 '보내기'는 누르지 않았습니다.", "제목·내용 칸 다시 찾기 실패")
if (Norm(s.titleEdit.text) !== Norm(SendTitleText))
return Skip("'제목' 칸 값이 발송 제목과 달라 '보내기'는 누르지 않았습니다.", "제목 값 다름(" StrLen(s.titleEdit.text) "자)")
if (!s.bodyEdit.hasText)
return Skip("'내용' 칸이 비어 있어 '보내기'는 누르지 않았습니다.", "내용 칸 빈 값")
if (!s.sendBtn) {
res := Skip("'보내기' 단추를 " (s.sendBtnCount ? "여러 개(" s.sendBtnCount ") 찾아" : "찾지 못해") " 누르지 않았습니다.", "보내기 단추 " s.sendBtnCount "개")
if (!s.sendBtnCount)
UIAHelper.LogNearMiss(hwnd, "F3 보내기 단추", [50000], ["보내기"])
return res
}
if (s.sendBtn.enabled == 0)
return Skip("'보내기' 단추가 눌리지 않는 상태(사용 불가)라 누르지 않았습니다.", "보내기 단추 사용 불가")
BgStopNote := "제목·내용 입력은 끝났습니다. '보내기'가 눌렸는지(제목·내용 칸이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. (변수삭제는 하지 않았습니다)"
WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
Log("F3   보내기 클릭 (창 기준 " (s.sendBtn.cx - wx) "," (s.sendBtn.cy - wy) " / 사용 가능 " s.sendBtn.enabled ")")
Tip("📨 [F3] '보내기' 누르고 발송 확인 중...", 0)
if !SafeClick(s.sendBtn.cx, s.sendBtn.cy, 50, 60, s.sendBtn)
return { state: "stopped", msg: "" }
t0 := A_TickCount, e := 0
emptied := WaitUntil(() => ((e := UIAHelper.ScanSendMessageTab(hwnd, startY, false, tabMinY, true)).titleEdit && e.bodyEdit
&& !e.titleEdit.hasText && !e.bodyEdit.hasText), 6000, 150)
if (emptied) {
Log("F3   보내기 뒤 제목·내용 칸 비워짐 확인 (" (A_TickCount - t0) "ms)")
return { state: "sent", msg: "" }
}
Log("F3   보내기 뒤 " (A_TickCount - t0) "ms 안에 칸 비워짐 확인 안 됨 ("
. (!IsObject(e) ? "확인 전 중지" : "제목 " (e.titleEdit ? (e.titleEdit.hasText ? "남음" : "빔") : "못 찾음")
. " / 내용 " (e.bodyEdit ? (e.bodyEdit.hasText ? "남음" : "빔") : "못 찾음")) ")")
return { state: "unconfirmed"
, msg: "⚠️ '보내기'를 눌렀지만 제목·내용 칸이 비워지는 것을 확인하지 못했습니다.`n발송됐는지 화면을 확인해 주세요. (다시 누르지 않았습니다 / 변수삭제는 하지 않았습니다)" }
}

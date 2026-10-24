#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [점검 A1·B1 흉내 실행] 라이브러리 DumpEls 시간 한도·생략 규칙 / 작업 밖 멈춤 안내 생략 - make_t1d.ps1이 만든 t1d_blocks.ahk (가짜 화면 읽기)
;  - 느린 크롬은 가짜 읽기의 Sleep으로 흉내 (창·키·클릭·실제 화면 읽기 없음)
#Include %A_ScriptDir%\t1d_blocks.ahk
global ScriptVersion := "7.0.0", HKLibVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\logs_t1d", LastPasteTick := 0, TipSeq := 0   ; (TipSeq: 라이브러리 Tip 순번 - 3차 점검 T1)
global LiveMs := 0, SlowFirstMs := 0, HookOnce := 0, LiveCalls := 0, FocusEl := 0, Tips := []
global FakeCls := "slds-input", FakeRole := "textbox", SlowPid := 0     ; 8) 가짜 클래스 이름(30012)·ARIA 역할(30101) / 그 속성 읽기만 느리게
P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok) => P((ok ? "통과 " : "실패 ") name)
FakeToolTip(t := "", *) {
    global Tips
    if (t != "")
        Tips.Push(t)
}
FakeMsgBox(*) => "OK"
LoadOptions() => 0
EmergencyStopMacro(cause := "") => 0
AutoLog() => FileExist(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log") ? FileRead(LogDir "\auto_" FormatTime(, "yyyyMMdd") "_v" ScriptVersion ".log", "UTF-8") : ""
; 캐시 없는 가짜 요소 (커서 요소처럼 - 머리 읽기도 실시간)
class FakeEl {
    __New(ct, nm) {
        this._ct := ct, this._nm := nm
    }
    CT => (UIAHelper.Live("ct"), this._ct)
    Name => this._nm
    Rect => { x: 110, y: 220, w: 30, h: 40, cx: 125, cy: 240 }
    Off => false
}
Join(a) {
    s := ""
    for x in a
        s .= x " // "
    return s
}
Dump(name, els) {
    global LiveCalls
    LiveCalls := 0
    t0 := A_TickCount
    out := UIAHelper.DumpEls(els)
    ms := A_TickCount - t0
    P(name " (" ms "ms, 실시간 읽기 " LiveCalls "번): " Join(out))
    return { ms: ms, s: Join(out) }
}
try DirDelete(LogDir, true)
UIAHelper.SetLabels(["Search", "저장"])
el := FakeEl(50004, "Search")

; 1) 보통 (빠른 크롬): 한 줄에 상태·동작·부모까지
LiveMs := 0
r := Dump("1 보통", { hwnd: 0, targets: [{ ref: el }] })
Check("A1 보통이면 모두 적음", InStr(r.s, "사용가능 1") && InStr(r.s, "동작 Invoke") && InStr(r.s, "부모 -") && !InStr(r.s, "생략"))

; 2) 실시간 읽기마다 0.3초 (응답이 느린 크롬) - 한도 2초 안팎에서 '생략' (예전에는 요소마다 읽기 13~16번 x 0.3초 = 요소 3개에 10초 넘음)
LiveMs := 300
r := Dump("2 느림 0.3초", { hwnd: 0, targets: [{ ref: el }, { ref: FakeEl(50000, "저장") }, { ref: FakeEl(50000, "저장") }] })
Check("A1 느리면 한도 근처에서 생략 (2.6초 안)", r.ms < 2600 && InStr(r.s, "생략"))
LiveMs := 0

; 3) 실시간 읽기 한 번이 1초 넘음 (요청 한도까지 기다림) -> 그 뒤 실시간 읽기를 모두 그만
SlowFirstMs := 1200
r := Dump("3 한 번 1.2초", { hwnd: 0, targets: [{ ref: el }, { ref: FakeEl(50000, "저장") }] })
Check("A1 한 번이 1초 넘으면 나머지 생략 (1.5초 안)", r.ms < 1500 && InStr(r.s, "생략"))

; 4) 생략 규칙: 같은 창의 직전 화면 읽기가 실패 -> targets·focus 경로도 실시간 읽기 없이
UIAHelper.lastLen := -1, UIAHelper.lastHwnd := 123, FocusEl := el, LiveMs := 300
r := Dump("4 직전 읽기 실패", { hwnd: 123, targets: [{ ref: el }], focus: true })
Check("A1 생략 규칙: 실시간 읽기 0번·커서 생략", r.ms < 200 && InStr(r.s, "실시간 읽기 생략") && InStr(r.s, "커서: 생략") && !InStr(r.s, "사용가능"))
UIAHelper.lastLen := 5, LiveMs := 0

; 5) 커서 줄 (보통)
r := Dump("5 커서", { hwnd: 0, focus: true })
Check("A1 커서 줄", InStr(r.s, "커서 50004(편집칸) | 이름 'Search'"))

; 6) B1: 작업 밖(run) 멈춤을 기록하는 사이 다른 작업(F1)이 돌면 안내 툴팁을 띄우지 않음 (기록은 남음)
HookB1() {
    BeginMacro("F1 고객정보 추출")   ; 단축키 스레드가 기록 사이에 끼어들어 끝까지 돈 것처럼
    EndMacro("완료")
}
Tips := []
HookOnce := HookB1
f := StopMacro("재확인 10초 동안 화면이 직전 고객 번호 그대로", { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", done: "업무.txt에 기록하지 않았습니다"
    , els: { hwnd: 0, targets: [{ ref: el }] }, tip: "⚠️ 기록하지 않았습니다" })
Check("B1 기록은 남음", f != "" && FileExist(LogDir "\" f))
Check("B1 그 사이 다른 작업이 돌면 안내 생략", Tips.Length == 0 && InStr(AutoLog(), "STOP 안내 생략 (기록하는 사이 다른 작업이 돎"))
Tips := []
f2 := StopMacro("재확인 끝 (끼어듦 없음)", { run: "F1 직전 고객 화면 재확인", tip: "⚠️ 기록하지 않았습니다" })
Check("B1 끼어듦이 없으면 안내", Tips.Length == 1 && InStr(Tips[1], "기록하지 않았습니다"))
; 7) 2차 점검 R2: DumpEls는 들어올 때의 한도를 끝에서 되돌림 (바깥 DumpEls 안에서 끼어든 기록이 바깥 한도를 0으로 만들지 않게)
UIAHelper.dumpUntil := A_TickCount + 60000
keep := UIAHelper.dumpUntil
Dump("7 중첩(바깥 한도 있음)", { hwnd: 0, targets: [{ ref: el }] })
Check("R2 끝나면 바깥 한도 그대로", UIAHelper.dumpUntil == keep)
UIAHelper.dumpUntil := 0
Dump("7 중첩 아님", { hwnd: 0, cts: [50000], focus: false })
Check("R2 중첩 아니면 끝나면 0 (일찍 return한 길도)", UIAHelper.dumpUntil == 0)
; 8) 사용자 요청 (2026-10-24): 요소 줄에 ARIA 역할·클래스 이름 - 캐시 먼저(가짜 요소는 캐시 없음 -> 실시간 1회), 한도 안, 자르기, 개인정보 규칙
r := Dump("8-1 역할·클래스", { hwnd: 0, targets: [{ ref: el }] })
Check("8-1 역할·클래스 적음 (위치 뒤, 사용가능 앞)", InStr(r.s, "화면 안 | 역할 textbox | 클래스 slds-input | 사용가능 1"))
FakeCls := "slds-button   slds-button_neutral`n  slds-button_stretch forceActionButton runtime_platform_actionsQuickActionButton x"
r := Dump("8-2 긴 클래스", { hwnd: 0, targets: [{ ref: el }] })
Check("8-2 빈칸 묶음 한 칸·60자에서 자르고 전체 길이", InStr(r.s, "클래스 slds-button slds-button_neutral slds-button_stretch forceAct…(") && !InStr(r.s, "`n"))
Check("8-2 ClipText 규칙", UIAHelper.ClipText("  a   b  ", 60) == "a b" && UIAHelper.ClipText("", 60) == "-" && UIAHelper.ClipText("abcdef", 3) == "abc…(6자)")
FakeCls := "row 홍길동 고객님 card", FakeRole := "콜센터 dialog"
r := Dump("8-3 가림", { hwnd: 0, targets: [{ ref: el }] })
Check("8-3 '고객님'·'콜센터'가 든 클래스·역할은 (가림)", InStr(r.s, "역할 (가림) | 클래스 (가림)") && !InStr(r.s, "홍길동"))
FakeCls := "rec-12345678-row", FakeRole := "treeitem"
r := Dump("8-4 숫자", { hwnd: 0, targets: [{ ref: el }] })
Check("8-4 클래스의 7자리 이상 숫자는 MaskDigits로 가림", InStr(r.s, "클래스 rec-") && !InStr(r.s, "12345678"))
FakeCls := "slds-input", FakeRole := "textbox", SlowPid := 30101
r := Dump("8-5 역할 읽기 1.2초", { hwnd: 0, targets: [{ ref: el }, { ref: FakeEl(50000, "저장") }] })
Check("8-5 역할 읽기가 1초 넘으면 클래스·나머지 생략 (1.6초 안)", r.ms < 1600 && InStr(r.s, "역할 textbox | 클래스 …생략 | (시간 한도·응답 느림으로 여기부터 생략)"))
SlowPid := 0
FocusEl := FakeEl(50004, "Search")
r := Dump("8-6 커서", { hwnd: 0, focus: true })
Check("8-6 커서 줄에도 역할·클래스", InStr(r.s, "커서 50004(편집칸) | 이름 'Search'") && InStr(r.s, "| 역할 textbox | 클래스 slds-input |"))
UIAHelper.dumpUntil := 0
Check("8-7 DumpEls 밖에서는 실시간으로 읽지 않음 (…생략)", UIAHelper.DumpText(el, 30101, 30) == "…생략")
; 9) 3차 점검 T5: 끼어든 DumpEls가 응답 느린 창(실시간 읽기 1초 넘음)을 보면 끝날 때 바깥 한도를 되돌리지 않고 0 (바깥이 같은 창에 또 읽기를 보내지 않게)
UIAHelper.dumpUntil := A_TickCount + 60000
SlowFirstMs := 1200
Dump("9 중첩 + 느림", { hwnd: 0, targets: [{ ref: FakeEl(50000, "저장") }] })
Check("T5 느린 창을 봤으면 바깥 한도 0", UIAHelper.dumpUntil == 0)
SlowFirstMs := 0
UIAHelper.dumpUntil := A_TickCount + 60000
keep := UIAHelper.dumpUntil
Dump("9 중첩 + 보통", { hwnd: 0, targets: [{ ref: el }] })
Check("T5 느림이 없으면 바깥 한도 그대로 (R2)", UIAHelper.dumpUntil == keep)
UIAHelper.dumpUntil := 0
try DirDelete(LogDir, true)
ExitApp(0)

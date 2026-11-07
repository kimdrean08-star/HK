#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [점검 A1·B1 흉내 실행] 라이브러리 DumpEls 시간 한도·생략 규칙 / 작업 밖 멈춤 안내 생략 - make_t1d.ps1이 만든 t1d_blocks.ahk (가짜 화면 읽기)
;  - 느린 크롬은 가짜 읽기의 Sleep으로 흉내 (창·키·클릭·실제 화면 읽기 없음)
#Include %A_ScriptDir%\t1d_blocks.ahk
global FakeFactsFn := 0   ; (0.6.0 전반 점검 A7) 예전 훅 전역 StopFactsFn 자리 - 0이면 흐름 해석 줄 없음
class FlowScan {   ; ErrDecisionLines가 FlowScan.StopFacts를 바로 부름 -> 가짜 (시험이 FakeFactsFn에 넣은 함수를 부름)
    static StopFacts() => IsObject(FakeFactsFn) ? FakeFactsFn.Call() : []
}
KeyQueueOnEnd(*) => 0   ; 7.7.0 선입력: EndMacro가 작업의 첫 끝에 부름 (선입력 시험은 t10_keyq)
global ScriptVersion := "7.0.0", HKLibVersion := "7.0.0", IsMacroRunning := false, IsConfirming := false, MacroName := "", MacroStartTick := 0
global MacroStep := "", RunLog := [], RunLogDrop := 0, RunLogName := "", StopRecorded := false, StopRecordedFor := "", LastStopFile := "", BgStopNote := ""
global LogEnabled := true, LogDir := A_ScriptDir "\logs_t1d", LastPasteTick := 0, TipSeq := 0   ; (TipSeq: 라이브러리 Tip 순번 - 3차 점검 T1)
global LiveMs := 0, SlowFirstMs := 0, HookOnce := 0, LiveCalls := 0, FocusEl := 0, Tips := []
global FakeCls := "slds-input", FakeRole := "textbox", SlowPid := 0     ; 8) 가짜 클래스 이름(30012)·ARIA 역할(30101) / 그 속성 읽기만 느리게
global FakeScanRes := 0, FakeWin := 0   ; (2026-10-26) 종류 스캔 길 가짜 목록 / 가짜 창 위치·크기 (0 = 창 못 읽음)
P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok) => P((ok ? "통과 " : "실패 ") name)
FakeToolTip(t := "", *) {
    global Tips
    if (t != "")
        Tips.Push(t)
}
FakeMsgBox(*) => "OK"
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
Dump(name, els, reason := "") {
    global LiveCalls
    LiveCalls := 0
    t0 := A_TickCount
    out := UIAHelper.DumpEls(els, reason)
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
    , els: { hwnd: 0, targets: [{ ref: el }] } })
Check("B1 기록은 남음", f != "" && FileExist(LogDir "\" f))
Check("B1 그 사이 다른 작업이 돌면 안내 생략", Tips.Length == 0 && InStr(AutoLog(), "STOP 안내 생략 (기록하는 사이 다른 작업이 돎"))
Tips := []
f2 := StopMacro("재확인 끝 (끼어듦 없음)", { run: "F1 직전 고객 화면 재확인" })
Check("B1 끼어듦이 없으면 안내 (7.4.0 한 줄 '⚠️ [F1] 멈춤 (로그 확인)')", Tips.Length == 1 && Tips[1] == "⚠️ [F1] 멈춤 (로그 확인)")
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

; 10) 2026-10-26 요소 정보 장 다시 씀 (찾던 것·개수표·자세히 / '외 n개' 없음) + 결정 읽기 장
FakeWinGetPos(&x := 0, &y := 0, &w := 0, &h := 0, title := "", *) {
    global FakeWin
    if !IsObject(FakeWin)
        throw Error("창 없음 (가짜)")
    x := FakeWin.x, y := FakeWin.y, w := FakeWin.w, h := FakeWin.h
}
class FakeEl2 {   ; 캐시 없는 가짜 요소 (종류·이름·위치는 실시간 읽기 흉내 없이 바로 - 사용·펼침·긴 줄만 가짜 실시간)
    __New(ct, nm, x, y, w, h, off := false) {
        this.CT := ct, this.Name := nm, this.Off := off, this._r := { x: x, y: y, w: w, h: h, cx: x + w // 2, cy: y + h // 2 }
    }
    Rect => this._r
}
class FS {
    __New(a) {
        this.a := a, this.n := a.Length, this.ok := (a.Length > 0)
    }
    __Enum(nv) => this.a.__Enum(nv)
}
UIAHelper.SetLabels(["Search", "저장", "취소", "처리결과", "처리결과 편집", "Y", "적용"], ["처리결과", "상담 결과 추천"])
FakeWin := { x: -8, y: -8, w: 1936, h: 1048 }
els1 := [FakeEl2(50000, "저장", 966, 952, 52, 32)              ; 화면 안 (창 기준 974,960)
    , FakeEl2(50000, "저장", 300, 1500, 52, 32, true)          ; 화면 밖 - 창 아래 (1500 - 1040 = +460)
    , FakeEl2(50000, "취소", 300, -200, 52, 32, true)          ; 화면 밖 - 창 위 (-8 - (-168) = -160)
    , FakeEl2(50000, "취소", 500, 500, 52, 32, true)           ; 화면 밖 - 창 안 (스크롤 칸 밖)
    , FakeEl2(50000, "저장", 8, 8, 0, 0, true)                 ; 크기 0
    , FakeEl2(50003, "처리결과", 100, 500, 300, 30)             ; 콤보 (펼침)
    , FakeEl2(50007, "처리결과응대중처리결과 편집", 100, 450, 400, 30)   ; 앞부분 라벨 '처리결과…'
    , FakeEl2(50000, "홍길동", 700, 300, 60, 30)               ; 라벨 아님 (이름 글자가 나오면 안 됨)
    , FakeEl2(50000, "콜센터 고객님", 700, 350, 60, 30)         ; 고객 정보 우려로 뺌
    , FakeEl2(50000, "처리결과 편집", 480, 455, 16, 16)
    , FakeEl2(50000, "왼쪽것", -500, 300, 60, 30, true)]
UIAHelper.lastLen := 5, UIAHelper.lastHwnd := 777, FakeScanRes := FS(els1), LiveMs := 0, SlowFirstMs := 0
r := Dump("10-1 찾던 것", { hwnd: 777, cts: [50000, 50003, 50007, 50020], want: ["저장", "취소", "처리결과", "적용"] })
Check("10-1 읽기 줄 (글자 50020 뺌·받은 개수·뺌·못 읽음)", InStr(r.s, "읽기: 종류 50000·50003·50007 / 받은 11 (화면 안 5) / 고객 정보 우려로 뺌 1 / 못 읽음 0 / "))
Check("10-1 찾던 것 머리 줄 (화면 안·밖 / 없음 - 넘겨받은 이름은 범위를 안 붙임)", InStr(r.s, "  '저장' 3 (화면 안 1·밖 2)") && InStr(r.s, "  '취소' 2 (화면 안 0·밖 2)") && InStr(r.s, "  '처리결과' 2 (화면 안 2·밖 0)") && InStr(r.s, "  '적용' 없음 // "))
Check("10-1 짧은 줄: 화면 안 먼저·창 기준 위치·사용", InStr(r.s, "'저장' 3 (화면 안 1·밖 2) //     50000(단추) | 창 974,960 52x32 | 화면 안 | 사용 1 //"))
Check("10-1 짧은 줄: 화면 밖 방향 (아래 +·위 -·창 안·크기 0)", InStr(r.s, "화면 밖(창 기준 아래 +460) | 사용 1") && InStr(r.s, "화면 밖(창 기준 위 -160)") && InStr(r.s, "화면 밖(창 안 - 스크롤 칸 밖)") && InStr(r.s, "52x32 | 화면 밖(크기 0)") == 0 && InStr(r.s, "0x0 | 화면 밖(크기 0)"))
Check("10-1 짧은 줄: 콤보는 펼침도", InStr(r.s, "50003(콤보) | 창 108,508 300x30 | 화면 안 | 사용 1 | 펼침 -1"))
Check("10-1 개수표: 라벨별 많은 순 + 라벨 아님 (캐시 값)", InStr(r.s, "  50000(단추) 8개: '저장' 3(1) · '취소' 2(0) · '처리결과 편집' 1(1) · 라벨 아님 2(1)")
    && InStr(r.s, "  50003(콤보) 1개: '처리결과' 1(1) · 라벨 아님 0(0)") && InStr(r.s, "  50007(목록항목) 1개: '처리결과…' 1(1) · 라벨 아님 0(0)"))
Check("10-1 라벨 아닌 이름·뺀 이름 글자는 어디에도 없음", !InStr(r.s, "홍길동") && !InStr(r.s, "콜센터") && !InStr(r.s, "고객님") && !InStr(r.s, "왼쪽것"))
Check("10-1 긴 줄 = 찾던 것 중 화면 안 먼저 2개 / '외 n개' 줄 없음", InStr(r.s, "자세히 (긴 줄 - 찾던 것 중 화면 안 먼저 2개까지)") && InStr(r.s, "#1 50000(단추) | 이름 '저장'") && InStr(r.s, "#2 50003(콤보) | 이름 '처리결과'")
    && !InStr(r.s, "#3 ") && !RegExMatch(r.s, "외 \d+개"))
; 이유 문구에서 저절로 뽑기 (라벨 목록에 정확히 있을 때만 - 'Y' 한 글자도, 부분 글자는 안 뽑음)
r := Dump("10-2 이유에서 뽑기", { hwnd: 777, cts: [50000] }, "편집 아래 [저장] 못 찾음 - 'Y' 없음 / '저장 확인' / [처리결과 편] / [발송문구] / [저장]")
Check("10-2 이유의 [저장]·'Y' -> 찾던 것 (중복 없이) / 저절로 뽑은 이름의 없음은 읽은 종류를 붙임 (점검 L2)", InStr(r.s, "  '저장' 3 (화면 안 1·밖 2)") && InStr(r.s, "  'Y' 없음 (읽은 종류 50000 안에서) // ") && (StrReplace(r.s, "'저장' 3 (", "", , &cnt2), cnt2 == 1))
Check("10-2 부분 글자·라벨 아님은 안 뽑음", !InStr(r.s, "'저장 확인'") && !InStr(r.s, "'처리결과 편'") && !InStr(r.s, "'발송문구'"))
w5 := UIAHelper.WantFromText("'저장' '취소' 'Y' '적용' '처리결과' 'Search' '처리결과 편집'")
Check("10-2b 최대 5개 (앞에서부터)", w5.Length == 5 && w5[1] == "저장" && w5[5] == "처리결과")
Check("10-2c 따옴표·대괄호 없으면 0 / 붙은 글자 안 뽑음 / 중복 1번", UIAHelper.WantFromText("저장 못 찾음").Length == 0 && UIAHelper.WantFromText("'저장확인'").Length == 0
    && UIAHelper.WantFromText("[저장]을 [저장] 다시").Length == 1 && UIAHelper.WantFromText("").Length == 0)
; 찾던 것이 없으면 라벨·화면 안·문서 순 3개
r := Dump("10-3 찾던 것 없음", { hwnd: 777, cts: [50000], want: ["적용"] })
Check("10-3 찾던 것 없음 -> 긴 줄 3개 (라벨·화면 안·문서 순)", InStr(r.s, "  '적용' 없음") && InStr(r.s, "찾던 것이 없어 라벨·화면 안·문서 순 3개") && InStr(r.s, "#1 50000(단추) | 이름 '저장'") && InStr(r.s, "#3 ") && !InStr(r.s, "#4 "))
r := Dump("10-3b 넘겨받은 이름 없음", { hwnd: 777, cts: [50000] })
Check("10-3b want·이유 없음 = '넘겨받은 이름 없음' 줄", InStr(r.s, "찾던 것: (넘겨받은 이름 없음"))
; 시간 한도: 실시간 읽기 한 번이 1초 넘음 -> 남은 사용·펼침은 '생략'
SlowFirstMs := 1200
r := Dump("10-4 느림", { hwnd: 777, cts: [50000, 50003, 50007], want: ["저장", "취소", "처리결과"] })
Check("10-4 한 번 1초 넘으면 남은 사용은 '생략' (1.7초 안)", r.ms < 1700 && InStr(r.s, "| 사용 생략") && InStr(r.s, "'처리결과' 2 (화면 안 2·밖 0)"))
SlowFirstMs := 0, LiveMs := 300
r := Dump("10-4b 매번 0.3초", { hwnd: 777, cts: [50000, 50003, 50007], want: ["저장", "취소", "처리결과"] })
Check("10-4b 매번 느리면 한도 근처에서 '생략' (2.8초 안)", r.ms < 2800 && InStr(r.s, "생략"))
LiveMs := 0
Check("10-5 화면 밖 방향 (왼쪽·오른쪽·창 크기 모름)", UIAHelper.OffWhere({ x: -500, y: 300, w: 60, h: 30 }, FakeWin) == "창 기준 왼쪽"
    && UIAHelper.OffWhere({ x: 1930, y: 300, w: 60, h: 30 }, FakeWin) == "창 기준 오른쪽" && UIAHelper.OffWhere({ x: 0, y: 0, w: 5, h: 5 }, { x: 0, y: 0, w: 0, h: 0 }) == "창 크기 모름")
FakeScanRes := FS([])
FakeScanRes.n := -1
r := Dump("10-6 진단 읽기 실패", { hwnd: 777, cts: [50000] })
Check("10-6 진단 읽기 실패 한 줄", InStr(r.s, "읽기: 종류 50000 / 화면 읽기 실패"))
FakeScanRes := FS(els1)
; 결정 읽기 장 (WriteErrorFile): 라이브러리 줄 + 흐름 훅 줄 (가림) / 훅 없음 / 훅 오류 / 읽기 없음·창 다름
HookFacts() => ["해석: 시험 (5ms 전) | ok 1 · 번호 01012345678", "  둘째 줄"]
HookBad() {
    throw Error("훅 오류 시험")
}
ReadRec(reason, els, facts := 0) {
    f := StopRecord(reason, { kind: "WARN", run: "F3 시험", els: els, facts: facts })
    return (f != "" && FileExist(LogDir "\" f)) ? FileRead(LogDir "\" f, "UTF-8") : ""
}
; (점검 G1 2026-10-26: 결정 읽기 값은 decTag·decTick·decLen·decHwnd - '진단' 다시 읽기는 바꾸지 않음 / lastLen·lastHwnd는 '직전 읽기 실패면 생략' 규칙용)
UIAHelper.decTick := A_TickCount - 50, UIAHelper.decTag := "처리결과", UIAHelper.decLen := 12, UIAHelper.decHwnd := 777, UIAHelper.lastLen := 5, UIAHelper.lastHwnd := 777
FakeFactsFn := 0
b := ReadRec("편집 아래 [저장] 못 찾음", { hwnd: 777, cts: [50000], want: ["취소"] })
Check("11-1 결정 읽기 장 (훅 없음 = 라이브러리 줄만 / 경과 FmtMs)", InStr(b, "`n---- 결정 읽기 (멈추기로 판단할 때 본 화면 = 마지막 화면 읽기) ----`n마지막 화면 읽기: 이름표 처리결과 / 받은 12개 / 멈추기 ")
    && RegExMatch(b, "멈추기 \d+ms 전 / 창 같음`n`n---- ") && !InStr(b, "해석:") && !InStr(b, "이번 작업 전"))
Check("11-1b 요소 정보 장 제목 (마지막 화면 읽기 뒤 n) + 이유의 [저장]도 찾던 것", RegExMatch(b, "---- 멈춘 순간 요소 정보 \(기록 때 다시 읽음 - 마지막 화면 읽기 뒤 \d+ms\) ----")
    && InStr(b, "  '취소' 2 (") && InStr(b, "  '저장' 3 (") && InStr(b, "---- 결정 읽기") < InStr(b, "---- 멈춘 순간 요소 정보"))
; 점검 G1: 첫 기록의 '진단' 다시 읽기(가짜 Scan 이름표 '진단')는 결정 읽기 값을 바꾸지 않음 -> 같은 작업의 둘째 기록도 '처리결과'
Check("11-1c 진단 읽기는 lastLen만 바꾸고 결정 읽기 값은 그대로", UIAHelper.lastLen == 11 && UIAHelper.decTag == "처리결과" && UIAHelper.decLen == 12)
b := ReadRec("둘째 기록 시험", { hwnd: 777, cts: [50000] })
Check("11-1d 둘째 기록의 결정 읽기가 첫 기록의 진단 읽기가 아님", InStr(b, "마지막 화면 읽기: 이름표 처리결과 / 받은 12개") && !InStr(b, "이름표 진단"))
UIAHelper.Scan(777, 0, "발송")
Check("11-1e 진단이 아닌 읽기는 결정 읽기 값을 바꿈", UIAHelper.decTag == "발송" && UIAHelper.decLen == 11 && UIAHelper.decTick >= A_TickCount - 100)
UIAHelper.decTick := A_TickCount - 50, UIAHelper.decTag := "처리결과", UIAHelper.decLen := 12
FakeFactsFn := HookFacts
b := ReadRec("훅 시험", { hwnd: 777, cts: [50000] })
Check("11-2 훅 줄 (숫자 가림)", InStr(b, "`n해석: 시험 (5ms 전) | ok 1 · 번호 010***78`n  둘째 줄`n") && !InStr(b, "01012345678"))
FakeFactsFn := HookBad
b := ReadRec("훅 오류 시험", { hwnd: 777, cts: [50000] })
Check("11-3 훅 오류여도 기록은 남음", b != "" && InStr(b, "(흐름 해석 줄을 만들지 못함 - Error)") && InStr(b, "---- 멈춘 순간 요소 정보"))
FakeFactsFn := 0, UIAHelper.decTick := 0
b := ReadRec("읽기 없음 시험", 0)
Check("11-4 읽기 없음 + 요소 정보 안 넘김", InStr(b, "마지막 화면 읽기: 없음 (이 실행에서 화면을 읽지 않음)") && InStr(b, "---- 멈춘 순간 요소 정보 ----`n(이 멈춤은 요소 정보를 넘기지 않음)"))
UIAHelper.decTick := A_TickCount, UIAHelper.decHwnd := 555, UIAHelper.decLen := -1
b := ReadRec("창 다름 시험", { hwnd: 777, cts: [50000] })
Check("11-5 읽기 실패·창 다름", InStr(b, "/ 읽기 실패 / 멈추기 ") && RegExMatch(b, "ms 전 / 창 다름"))
; 점검 L1·D1: 오래된 읽기는 FmtMs('초' - 7자리 ms가 가려지지 않게) / 실행 중 작업 시작 전 읽기면 '(이번 작업 전 읽기)' / 작업 밖 기록이면 안 붙임
UIAHelper.decTick := A_TickCount - 1234567, UIAHelper.decHwnd := 777, UIAHelper.decLen := 12
MacroName := "F2 시험", MacroStartTick := A_TickCount - 1000
b := ReadRec("오래된 읽기 시험", 0)
; (요소 정보를 안 넘겨 머리 창 = 앞 창 - 창 같음·다름은 안 봄)
Check("11-6 오래된 읽기 = '초'로 (가림 없음) + 이번 작업 전 읽기", RegExMatch(b, "멈추기 123[45]초 전 \(이번 작업 전 읽기\) / 창 ") && !RegExMatch(b, "멈추기 [^/]*\*\*\*"))
UIAHelper.decTick := A_TickCount - 10
b := ReadRec("이번 작업 읽기 시험", 0)
Check("11-6b 이번 작업 시작 뒤 읽기면 표시 없음", InStr(b, "이름표 처리결과 / 받은 12개 / 멈추기 ") && !InStr(b, "이번 작업 전"))
MacroName := "", UIAHelper.decTick := A_TickCount - 5000
b := ReadRec("작업 밖 시험", 0)
Check("11-6c 작업 밖 기록이면 표시 없음", InStr(b, "이름표 처리결과") && !InStr(b, "이번 작업 전"))
; 점검 D2: 판단한 순간에 받아 둔 줄(opt.facts)이 있으면 그 줄을 적고 훅을 부르지 않음
FakeFactsFn := HookFacts, UIAHelper.decTick := A_TickCount, UIAHelper.decTag := "보내기"
fx := { lines: ["마지막 화면 읽기: 이름표 처리결과 / 받은 3개 / 멈추기 10ms 전 / 창 같음", "해석: ScanResultField (10ms 전) | loading 0 · 번호 01012345678"], tick: A_TickCount - 2000 }
b := ReadRec("받아 둔 줄 시험", 0, fx)
Check("11-7 받아 둔 줄 = 결정 읽기 (가림) / 지금 읽기·훅 줄 없음 / 장 머리는 '판단한 순간에 받아 둔 줄' (점검 N2)", RegExMatch(b, "---- 결정 읽기 \(판단한 순간에 받아 둔 줄 - 이 기록 20\d\dms 전\) ----`n마지막 화면 읽기: 이름표 처리결과 / 받은 3개")
    && InStr(b, "해석: ScanResultField (10ms 전) | loading 0 · 번호 010***78") && !InStr(b, "01012345678") && !InStr(b, "이름표 보내기") && !InStr(b, "해석: 시험")
    && !InStr(b, "멈추기로 판단할 때 본 화면 = 마지막 화면 읽기"))
; 점검 N2: 받아 둔 줄이 있으면 요소 정보 장 제목도 '판단 뒤 n' (지금의 마지막 화면 읽기 기준이 아님)
fx.tick := A_TickCount - 3000
b := ReadRec("받아 둔 줄 + 요소 정보 시험", { hwnd: 777, cts: [50000] }, fx)
Check("11-7b 요소 정보 장 제목 = '판단 뒤 n' (마지막 화면 읽기 뒤 아님)", RegExMatch(b, "---- 멈춘 순간 요소 정보 \(기록 때 다시 읽음 - 판단 뒤 30\d\dms\) ----") && !InStr(b, "마지막 화면 읽기 뒤"))
b := ReadRec("받아 둔 줄 없음 대조", { hwnd: 777, cts: [50000] })
Check("11-7c (대조) 받아 둔 줄이 없으면 지금처럼 '마지막 화면 읽기 뒤 n'", RegExMatch(b, "---- 멈춘 순간 요소 정보 \(기록 때 다시 읽음 - 마지막 화면 읽기 뒤 \d+ms\) ----") && InStr(b, "---- 결정 읽기 (멈추기로 판단할 때 본 화면 = 마지막 화면 읽기) ----"))
FakeFactsFn := 0
FakeScanRes := 0, FakeWin := 0, UIAHelper.decTick := 0, UIAHelper.lastLen := 5
try DirDelete(LogDir, true)
ExitApp(0)

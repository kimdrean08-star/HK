#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line " " e.What "`n", "*", "UTF-8"), ExitApp(2)))
#SingleInstance Off
; ==========================================================
; [10단계 크롬 비교 시험 - 읽기만] 설계 때 시험 v7_work\uia_cache_test.ahk를 v7 라이브러리 이름으로 맞춘 것 (2026-10-24, 엔진)
;  - 라이브러리를 그대로 불러와 실제 v7 코드로 읽음: UIAHelper.Scan(…, "state")·CacheReq·UIAEl·stateCacheOK
;    (스위치 stateCacheOK는 이 시험 안에서만 켬 - 원본은 바꾸지 않음)
;    · 0.8.0 (한 파일): 라이브러리가 원본 salesforce_auto_v7.ahk [라이브러리 구역]이 되어, 먼저 tests\make_uia_cache.ps1로 그 구역을
;      tests\생성\uia_cache_blocks.ahk에 떼어 둔 뒤 그 파일을 불러옴 (본 파일을 통째로 불러오면 단축키·HUD가 시작됨 - 0.7.0까지는 hk_lib_v7.ahk를 통째로 #Include)
;  - 창: 제목에 '콜센터'·'Salesforce'가 든 크롬 창 중 첫 창 (창 등록 없이 - 소프트폰·AI상담비서·CSMS 제외 / 0.9.0: 라이브러리 구역의 ChromeRoleCands - GetTargetChromeHwnd는 구역 밖으로 옮김)
;  - (1) 상태 캐시 값 vs 실시간 값: 같은 요소를 캐시 길(상태 캐시 스캔의 감싸개 + 스위치 켬)과
;        실시간 길(UIAEl.Borrow로 같은 포인터를 sc 없이 감쌈)로 각각 읽어 비교
;        · 서랍 목록 행: ScanDrawerTreeColumn과 같은 조건(50024+50032)의 종류 50024 - stateCacheOK를 정하는 기준 (상태 캐시를 쓰는 곳)
;        · 넓은 묶음 9종(앞 700개) - 참고 (다른 종류에서도 캐시 = 실시간인지)
;        · 항목: 선택 GetIsSelected / 체크 GetToggleState / 펼침 GetExpandState / aria GetAria(같음·다름과 길이만) / 사용 가능 GetEnabled / 종합 GetSelectedState
;        · '캐시 못 받음': '패턴 있음'·aria·사용 가능 캐시 값(30036·30041·30028·30102·30010)을 하나라도 못 읽은 요소 (그 요소는 캐시 길도 실시간으로 읽어 비교가 무의미)
;  - (2) 스캔 시간: 같은 조건을 base / state 캐시로 3번씩 번갈아 (가장 짧은 값, ms)
;  - (3) 행 상태 읽기 시간: 서랍 목록 행 전체의 GetSelectedState - 캐시 길 vs 실시간 길
;  - (4) 감싸개 비용: 이름 있는 요소 목록을 맨 포인터 Loop vs UIAScan 열거(UIAEl)로 이름·종류 읽기 (이름은 길이 합이 같은지만)
;  - 하지 않는 것: 클릭·키·포커스·스크롤·창 앞으로 가져오기·창 띄우기 / 창 제목·요소 이름·값·aria 글 출력 (개수·시간·종류 번호·숫자 상태만)
;    (크롬 접근성 깨우기 WM_GETOBJECT는 본 스크립트 스캔과 같음 - 화면은 바뀌지 않음)
;  - 판정: 서랍 목록 행 1개 이상 + 캐시 못 받음 0 + 행·넓은 묶음 다름 0 -> 'stateCacheOK := true' / 그 밖은 false 그대로 (명세 2장 5) - 켤 자리는 실행 파일 [엔진 스위치] 줄 (실행 파일만 다시 붙임, 최적화 ENG-7 2026-10-24)
;  - 실행 (IMPL에서): powershell -ExecutionPolicy Bypass -File tests\make_uia_cache.ps1   (블록 다시 떼기 - 원본을 고쳤으면 꼭)
;                     powershell -ExecutionPolicy Bypass -File tools\run_test.ps1 -Test tests\uia_cache_test_v7.ahk -TimeoutSec 120
;    준비: 크롬 상담 화면을 가리지 않게 두고, 검색 도구 서랍을 열어 목록이 보이게 둠 (시험 중 화면을 바꾸면 그 사이 값이 달라져 다름이 생길 수 있음)
; ==========================================================
SetTimer(() => (Out("TIMEOUT 100초"), ExitApp(3)), -100000)
Out(s) => FileAppend(s "`n", "*", "UTF-8")

; 라이브러리 구역이 부르는 구역 밖 함수 4개 (시험용 빈 것 - 0.7.0까지 라이브러리 [약속] 이름, tests\lib_stub_test.ahk와 같았음)
;  - Log는 아무것도 안 함 = 실행 로그 파일을 쓰지 않음 (7.4.x까지는 라이브러리 Log + LogEnabled := false)
;  - Log는 꼭 인자 둘로 (없으면 AutoHotkey 내장 Log로 잡혀 불러오기 오류 - ahk-dev.md 함정)
Log(msg, rawTail := "") {
}
StopForBgClickFail(target, why) {
}
StopForFocusLost(nowHwnd, beforeClick := false) {
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
    }
}
#Include %A_ScriptDir%\생성\uia_cache_blocks.ahk

Qpc() {                          ; ms (소수)
    static f := 0
    if (!f)
        DllCall("QueryPerformanceFrequency", "Int64*", &f)
    c := 0
    DllCall("QueryPerformanceCounter", "Int64*", &c)
    return c * 1000 / f
}
Ms(x) => Format("{:.1f}", x)

global Keys := ["sel", "toggle", "expand", "aria", "enabled", "selstate"]
NewStat() {
    st := { n: 0, miss: 0, m: Map() }
    for k in Keys
        st.m[k] := { same: 0, diff: 0 }
    return st
}
; 이 요소가 상태 캐시 값을 모두 받았는지 (하나라도 못 읽으면 false)
CacheGot(el) {
    for pid in [30036, 30041, 30028, 30102, 30010]
        if !UIAHelper.CachedProp(el, pid, &v)
            return false
    return true
}
; 캐시 길(el) vs 실시간 길(같은 포인터를 sc 없이) - 캐시 값(스캔 순간)을 먼저 읽고 실시간을 읽음
Compare(el, st, diffs) {
    st.n++
    if !CacheGot(el)
        st.miss++
    lv := UIAEl.Borrow(el.Ptr)
    c := [UIAHelper.GetIsSelected(el), UIAHelper.GetToggleState(el), UIAHelper.GetExpandState(el), UIAHelper.GetAria(el), UIAHelper.GetEnabled(el), UIAHelper.GetSelectedState(el)]
    l := [UIAHelper.GetIsSelected(lv), UIAHelper.GetToggleState(lv), UIAHelper.GetExpandState(lv), UIAHelper.GetAria(lv), UIAHelper.GetEnabled(lv), UIAHelper.GetSelectedState(lv)]
    for i, k in Keys {
        if (c[i] == l[i]) {
            st.m[k].same++
        } else {
            st.m[k].diff++
            if (diffs.Length < 20)
                diffs.Push(k " 종류=" el.CT " 캐시=" ((k == "aria") ? StrLen(c[i]) "자" : c[i]) " 실시간=" ((k == "aria") ? StrLen(l[i]) "자" : l[i]))
        }
    }
}
DiffSum(st) {
    d := 0
    for k in Keys
        d += st.m[k].diff
    return d
}
PrintStat(label, st, diffs) {
    line := label ": 비교 " st.n "개 / 캐시 못 받음 " st.miss " / 다름 " DiffSum(st) " ("
    for k in Keys
        line .= k " " st.m[k].diff (A_Index < Keys.Length ? " · " : "")
    Out(line ")")
    for d in diffs
        Out("  다름: " d)
}

; ---------------- 창 ----------------
; 인자 'taskbar' = 크롬 없이 코드 길만 확인 (작업 표시줄 창을 같은 방식으로 읽음 - 서랍 목록 행이 없으므로 판정은 늘 false)
selfTest := (A_Args.Length && A_Args[1] = "taskbar")
cands := selfTest ? [] : ChromeRoleCands(ChromeWinList(), "main", { main: 0, soft: 0, csms: 0 })   ; (0.9.0 - 자동 등록 없이 후보만)
hwnd := selfTest ? WinExist("ahk_class Shell_TrayWnd") : (cands.Length ? cands[1] : 0)
if (selfTest)
    Out("[자체 확인] 작업 표시줄 창으로 코드 길만 확인 - 판정에 쓰지 않음")
if (!hwnd) {
    Out("결과: 못 함 - 상담 크롬 창 없음 (제목에 '콜센터'·'Salesforce'가 든 크롬 창) / stateCacheOK는 false 그대로")
    ExitApp(0)
}
mm := 0
try mm := WinGetMinMax("ahk_id " hwnd)
Out((selfTest ? "작업 표시줄 창" : "상담 크롬 창") " 찾음 (최소화 " ((mm == -1) ? "예" : "아니오") ")")
if !UIAHelper.Init() {
    Out("결과: 못 함 - UIA 준비 실패 / stateCacheOK는 false 그대로")
    ExitApp(0)
}
UIAHelper.stateCacheOK := true

; ---------------- (1) 캐시 vs 실시간 ----------------
condRows := UIAHelper.CondCT(50024, 50032)
t0 := Qpc()
scR := UIAHelper.Scan(hwnd, condRows, "t10목록", "state")
Out("서랍 목록 조건(50024+50032) 상태 캐시 스캔: n=" scR.n " / 상태 캐시 요소=" (scR.sc ? "예" : "아니오") " / " Ms(Qpc() - t0) "ms")
rows := []
for el in scR
    if (el.CT == 50024)
        rows.Push(el)
stR := NewStat(), dR := []
for el in rows
    Compare(el, stR, dR)
PrintStat("서랍 목록 행(50024)", stR, dR)

condWide := UIAHelper.CondCT(50000, 50002, 50003, 50004, 50007, 50013, 50019, 50024, 50026)
scW := UIAHelper.Scan(hwnd, condWide, "t10넓음", "state")
stW := NewStat(), dW := [], ctN := Map()
for el in scW {
    if (stW.n >= 700)
        break
    ct := el.CT
    ctN[ct] := (ctN.Has(ct) ? ctN[ct] : 0) + 1
    Compare(el, stW, dW)
}
Out("넓은 묶음 9종 상태 캐시 스캔: n=" scW.n)
PrintStat("넓은 묶음(앞 700개)", stW, dW)
ctl := ""
for ct, n in ctN
    ctl .= ct ":" n " "
Out("  종류별 개수: " ctl)

; ---------------- (2) 스캔 시간 ----------------
TimeScan(cond, kind) {
    global hwnd
    best := 999999, n := -1
    Loop 3 {
        t0 := Qpc()
        sc := UIAHelper.Scan(hwnd, cond, "t10시간", kind)
        best := Min(best, Qpc() - t0), n := sc.n
        sc := 0
    }
    return { ms: best, n: n }
}
for item in [["서랍 목록 50024+50032", condRows], ["넓은 묶음 9종", condWide], ["탭 50019", UIAHelper.CondCT(50019)]] {
    b := TimeScan(item[2], "base"), s := TimeScan(item[2], "state")
    Out("스캔 시간 " item[1] ": 요소 " b.n "개 / base " Ms(b.ms) "ms / state " Ms(s.ms) "ms")
}

; ---------------- (3) 행 상태 읽기 시간 ----------------
t0 := Qpc()
for el in rows
    UIAHelper.GetSelectedState(el)
tC := Qpc() - t0
t0 := Qpc()
for el in rows {
    lv := UIAEl.Borrow(el.Ptr)
    UIAHelper.GetSelectedState(lv)
}
tL := Qpc() - t0
Out("행 " rows.Length "개 종합 선택 상태 읽기: 캐시 길 " Ms(tC) "ms / 실시간 길 " Ms(tL) "ms")

; ---------------- (4) 감싸개 비용 ----------------
scN := UIAHelper.Scan(hwnd, UIAHelper.CondNameNotEmpty(), "t10이름")
sumA := 0, sumB := 0, nA := 0
t0 := Qpc()
Loop (scN.ok ? scN.n : 0) {
    p := 0
    try ComCall(4, scN.arr, "Int", A_Index - 1, "Ptr*", &p)
    if (!p)
        continue
    b := 0, c := 0
    try ComCall(55, p, "Ptr*", &b)
    sumA += StrLen(UIAHelper.TakeBStr(b))
    try ComCall(53, p, "Int*", &c)
    ObjRelease(p), nA++
}
tRaw := Qpc() - t0
t0 := Qpc()
for el in scN {
    sumB += StrLen(el.Name)
    c := el.CT
}
tWrap := Qpc() - t0
Out("감싸개 비용: 이름 있는 요소 " nA "개 / 맨 포인터 " Ms(tRaw) "ms / UIAEl " Ms(tWrap) "ms / 이름 길이 합 같음=" ((sumA == sumB) ? "예" : "아니오"))

; ---------------- 판정 ----------------
UIAHelper.stateCacheOK := false
why := (rows.Length == 0) ? "서랍 목록 행 없음 (서랍이 열려 있지 않거나 세일즈포스 화면이 아님)"
    : (stR.miss + stW.miss) ? "캐시 못 받은 요소 " (stR.miss + stW.miss) "개"
    : (DiffSum(stR) + DiffSum(stW)) ? "다름 " (DiffSum(stR) + DiffSum(stW)) "개"
    : ""
Out("결과: " ((why == "") ? "다름 0 -> stateCacheOK := true 가능 (실행 파일 [엔진 스위치] 줄)" : "false 그대로 - " why))
ExitApp(0)

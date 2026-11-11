#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERROR: " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [0.12.0 무게 측정 흉내 실행] 실제 [파트 0-3] 블록 (make_t14.ps1) + 가짜 UIAHelper·Log·전역·PopupManager
;  - 크롬에는 아무것도 보내지 않음: 크롬 응답 묻기(WM_NULL)는 이 시험 프로세스의 숨은 창(A_ScriptHwnd)에만 / 메모리는 이 시험 프로세스만 엶
;  - 본다: ① 감싸기(입구 수·이름표·&변수 넘김·안쪽 입구는 바깥 몫·끼어듦·로그 끄기) ② 틱(__Delete로 잼·밀림·다시 켜기·작업 끼어듦)
;    ③ 요약 줄 글자 그대로 ④ 메모리 줄 ⑤ 크롬 묻기 묶음 ⑥ 1초 타이머(HK 늦음·1분 요약·끝낼 때) ⑦ 측정 무게(µs - 출력만, 넉넉한 한도로 확인)
#Include 생성\t14_blocks.ahk

global LogEnabled := true, IsMacroRunning := false, MacroName := "", MacroStep := "", MacroStartTick := 0
global TargetChromeHwnd := 0, SoftphoneChromeHwnd := 0, CsmsChromeHwnd := 0
global IsWaitingCall := false, StaleRecheck := { active: false }, RecommendWatchActive := false, RegGuide := { active: false }
global Logs := [], LogCalls := 0
Log(msg, rawTail := "") {   ; (Log를 부른 수 - PERF 줄은 Log가 아니라 PerfLog로 가야 함, 점검 g-2)
    global LogCalls
    LogCalls += 1
    global Logs
    Logs.Push(msg rawTail)
}
; PerfLog(점검 g-2 - 작업 로그 모음에 넣지 않음)가 부르는 파일 쓰기 가짜: 시각 머리('HH:mm:ss.mmm  ')를 떼고 Logs에 (같은 Logs로 봄)
global FileLines := 0
LogToFile(line, release := false) {
    global Logs, FileLines
    if (release)
        return
    FileLines += 1
    Logs.Push(RegExReplace(line, "^\S+  ", ""))
}
LogRelease() => LogToFile("", true)
MaskDigits(s) => s
global RunLogAdds := 0   ; (Log가 작업 중 로그 모음에 넣는 자리 흉내 - PERF 줄은 여기로 오지 않아야 함)
class PopupManager {
    static IsOpen := false
}
; 가짜 엔진 (실제처럼 this.X로 서로 부름 - 감싼 자리로 가는지)
class UIAHelper {
    static scanN := 0, inner := 0, lastWay := 0, nextWay := 0, sleepMs := 0   ; lastWay: 0.12.0 엔진이 간 길 흉내 (nextWay를 읽을 때 넣음) / sleepMs: 크롬 응답이 느린 읽기 흉내 (DllCall Sleep - 그동안 HK가 묶임)
    static Scan(hwnd, cond, tag := "", kind := "base", fill := 0) {
        this.scanN += 1, this.lastWay := this.nextWay
        if (this.sleepMs)
            DllCall("Sleep", "UInt", this.sleepMs)
        if IsObject(this.inner) {         ; 스캔 도중 다른 스레드가 끼어든 흉내 (그 사이 다른 읽기)
            f := this.inner, this.inner := 0
            f()
        }
        return { n: (hwnd == 0) ? -1 : 7, ok: hwnd != 0 }
    }
    static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
        name := "칸", ct := 50004, nameOk := true, ok := false
        value := wantValue ? this.GetValue(1, &ok) : ""
        return ok
    }
    static GetValue(el, &hasPat := false) {
        hasPat := true
        return "값"
    }
    static GetSelectedState(el) => this.GetIsSelected(el)
    static GetIsSelected(el, live := false) => 1
    static Other() => 5
}
class Plain {   ; 감싸지 않은 같은 모양 (무게 비교)
    static Scan(hwnd, cond, tag := "", kind := "base", fill := 0) => { n: 7, ok: true }
}
global Fails := 0, Passes := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, got, want) {
    global Fails, Passes
    ok := (String(got) == String(want))
    ok ? Passes++ : Fails++
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}
RdOf(key) => Perf.pWin.reads.Has(key) ? Perf.pWin.reads[key] : { n: 0, sum: 0, max: 0, els: 0, elsN: 0, elMax: 0, fail: 0, taint: 0 }
TkOf(name) => Perf.pWin.ticks.Has(name) ? Perf.pWin.ticks[name] : { n: 0, sum: 0, max: 0, late: 0, gapMax: 0, taint: 0 }
LogHas(sub) {
    for s in Logs
        if InStr(s, sub)
            return 1
    return 0
}
LogRx(rx) {
    for s in Logs
        if RegExMatch(s, rx)
            return 1
    return 0
}

Out("1) 감싸기 - PerfWrapUIA·PerfRead")
Perf.pWin := PerfWinNew(), Perf.pMem0 := PerfMemRead(), Perf.pTimerTick := A_TickCount, Perf.pMemTick := A_TickCount, Perf.pStarted := true   ; (PerfStart가 하는 일 - 타이머·OnExit는 켜지 않음)
Check("입구 감싸기: 가짜 엔진에 있는 5곳만 (없는 이름은 건너뜀) · 감싸지 않은 이름은 그대로", PerfWrapUIA() "|" UIAHelper.Other(), "5|5")
Loop 3
    UIAHelper.Scan(1, 1, "통화확인")
UIAHelper.Scan(0, 1, "통화확인")
s := RdOf("0|통화확인")
Check("Scan 이름표별: 4번 · 실패 1(읽기 실패 n -1) · 요소는 읽은 3번만 평균 7 최대 7 · 원래 결과 그대로", s.n "|" s.fail "|" s.elsN "|" Round(s.els / s.elsN) "|" s.elMax "|" UIAHelper.Scan(1, 1, "통화확인").n, "4|1|3|7|7|7")
UIAHelper.Scan(1, 1)
Check("이름표 없는 Scan -> '기타'", RdOf("0|기타").n, 1)
ok := UIAHelper.GetFocused(&nm, &val, true, &ct)
Check("GetFocused: &변수 그대로 넘어감 · 결과 그대로 · '커서확인' 1번 / 안의 GetValue는 바깥 몫 (값읽기 0)", ok "|" nm "|" val "|" ct "|" RdOf("0|커서확인").n "|" RdOf("0|값읽기").n, "1|칸|값|50004|1|0")
v := UIAHelper.GetValue(1, &hp)
Check("GetValue를 바로 부르면 '값읽기' 1번 · &변수", v "|" hp "|" RdOf("0|값읽기").n, "값|1|1")
Check("GetSelectedState 안의 GetIsSelected는 바깥 몫 ('상태읽기' 1번)", UIAHelper.GetSelectedState(1) "|" RdOf("0|상태읽기").n, "1|1")
IsMacroRunning := true
UIAHelper.Scan(1, 1, "편집칸")
IsMacroRunning := false
Check("작업 중 읽기는 따로 ('1|편집칸') · 작업 밖 편집칸 없음", RdOf("1|편집칸").n "|" RdOf("0|편집칸").n, "1|0")
UIAHelper.inner := () => UIAHelper.Scan(1, 1, "끼어든읽기")
UIAHelper.Scan(1, 1, "추천적용")
Check("스캔 도중 끼어든 읽기: 끼어든 쪽은 따로 1번 · 끼어들린 쪽도 끼어듦 아님 (점검 pf-1 - 끼어든 시간만 뺌) · 틀 스택 빔"
    , RdOf("0|끼어든읽기").n "|" RdOf("0|끼어든읽기").taint "|" RdOf("0|추천적용").n "|" RdOf("0|추천적용").taint "|" Perf.pStack.Length, "1|0|1|0|0")
ErrScan() {
    UIAHelper.inner := () => (x := 1, x.y)   ; 원래 메서드 안에서 오류
    try UIAHelper.Scan(1, 1, "오류읽기")
    catch
        return 1
    return 0
}
Check("원래 메서드의 오류는 그대로 밖으로 · 그래도 1번 셈·틀 빠짐", ErrScan() "|" RdOf("0|오류읽기").n "|" Perf.pStack.Length, "1|1|0")
UIAHelper.nextWay := 2
UIAHelper.Scan(1, 1, "웹문서길")
UIAHelper.nextWay := 0
Check("감싼 Scan이 엔진이 간 길(lastWay)을 받아 셈", RdOf("0|웹문서길").small "|" RdOf("0|웹문서길").doc, "1|1")
LogEnabled := false
n0 := UIAHelper.scanN
UIAHelper.Scan(1, 1, "통화확인")
Check("로그 끄기: 읽기는 그대로 (가짜 엔진 1번) · 세지 않음 · 틱 틀 없음", (UIAHelper.scanN - n0) "|" RdOf("0|통화확인").n "|" (PerfTick("콜대기", 500) == "" ? 1 : 0), "1|5|1")
LogEnabled := true

Out("2) 감시 틱 - PerfTick (함수가 끝나며 잼)·밀림·다시 켜기")
W1() {
    perfT := PerfTick("콜대기", 500)
    UIAHelper.Scan(1, 1, "통화확인")
    return 1
}
W2(early) {
    perfT := PerfTick("추천대기", 500)
    if (early)
        return 0
    Sleep(40)
}
W3() {
    global MacroStartTick
    perfT := PerfTick("재확인", 500)
    MacroStartTick += 1      ; 틱 도중 작업이 시작된 흉내
}
Perf.pWin := PerfWinNew()
W1()
Check("틱 1번 · 틱 안 읽기는 읽기로 셈 · 틀 스택 빔", TkOf("콜대기").n "|" RdOf("0|통화확인").n "|" Perf.pStack.Length, "1|1|0")
W2(true), W2(false)
Check("일찍 return한 틱도 셈 · 40ms 쉰 틱이 최대 (어느 return이든 끝 시각)", TkOf("추천대기").n "|" (TkOf("추천대기").max >= 30 ? 1 : 0), "2|1")
W1()
Sleep(800)
W1()
W1()
Check("밀림: 앞 틱 시작부터 0.8초(간격 0.5초 x 1.5 넘음) 1번 · 바로 뒤 틱은 아님 · 밀림 최대 0.8초쯤", TkOf("콜대기").late "|" (TkOf("콜대기").gapMax >= 750 && TkOf("콜대기").gapMax < 1500 ? 1 : 0), "1|1")
PerfTickRun("콜대기")
Sleep(800)
W1()
Check("다시 켬(PerfTickRun) 뒤 첫 틱은 밀림으로 안 셈", TkOf("콜대기").late, 1)
PerfTickRun("없는이름")
W3()
Check("틱 도중 작업 시작(MacroStartTick 바뀜) -> 끼어듦 (시간 안 셈)", TkOf("재확인").n "|" TkOf("재확인").taint "|" TkOf("재확인").sum, "1|1|0")
W4() {
    perfT := PerfTick("창등록", 500)
    UIAHelper.inner := () => W1()          ; 틱의 스캔 도중 다른 타이머 틱이 끼어든 흉내
    UIAHelper.Scan(1, 1, "창목록")
}
W4()
Check("스캔 도중 끼어든 틱: 끼어들린 스캔·틱도 끼어듦 아님 (점검 pf-1 - 끼어든 틱 시간만 뺌) · 끼어든 틱은 제대로", RdOf("0|창목록").taint "|" TkOf("창등록").taint "|" (TkOf("콜대기").n == 6 && TkOf("콜대기").taint == 0 ? 1 : 0) "|" Perf.pStack.Length, "0|0|1|0")
; 점검 pf-1 (t_taint 꼴): 크롬 응답이 느린 읽기(300ms) 도중 1초 측정 타이머·작업 중 감시 틱(100ms)이 끼어도 그 읽기는 최대·합에 남고, 틱 시간만 빠짐
TkSlow() {
    perfT := PerfTick("측정", 1000)
    Sleep(100)
}
MacroBump() {
    global MacroStartTick
    MacroStartTick += 1
}
Perf.pWin := PerfWinNew()
UIAHelper.sleepMs := 300, UIAHelper.inner := TkSlow
UIAHelper.Scan(1, 1, "느린읽기")
UIAHelper.sleepMs := 0
s := RdOf("0|느린읽기")
Check("느린 읽기 300ms 도중 100ms 틱이 끼어듦 -> 끼어듦 아님 · 걸린 시간 약 300ms(틱 100ms를 뺌) · 최대·합에 남음 · 측정 틱 1번", s.taint "|" ((s.max >= 280 && s.max < 380 && s.sum == s.max) ? 1 : 0) "|" TkOf("측정").n "|" ((TkOf("측정").max >= 90) ? 1 : 0), "0|1|1|1")
Perf.pWin := PerfWinNew()
IsMacroRunning := true
UIAHelper.sleepMs := 300, UIAHelper.inner := TkSlow
UIAHelper.Scan(1, 1, "작업느린읽기")
UIAHelper.sleepMs := 0, IsMacroRunning := false
L := PerfLines(Perf.pWin, "1분")
Check("작업 중 느린 읽기도 '작업 중' 합·최대에 남음 (예전: 끼어듦으로 0ms)", RegExMatch(L[1], "작업 중: 1번 합 (\d+)ms 최대 (\d+)ms\(작업느린읽기\)", &mw) && mw[1] >= 280 && mw[1] < 380 ? 1 : 0, 1)
Perf.pWin := PerfWinNew()
UIAHelper.inner := MacroBump
UIAHelper.Scan(1, 1, "작업이끼어든읽기")
Check("읽는 사이 단축키 작업이 시작됨(MacroStartTick 바뀜) -> 그 읽기만 끼어듦 (작업의 쉬는 시간까지 섞여 시간을 안 셈)", RdOf("0|작업이끼어든읽기").taint "|" RdOf("0|작업이끼어든읽기").sum, "1|0")

Out("3) 요약 줄 - PerfLines (글자 그대로)")
w := PerfWinNew()
PerfAddRead(w, false, "통화확인", 40, 800), PerfAddRead(w, false, "통화확인", 50, 820), PerfAddRead(w, false, "통화확인", 210, 900)
PerfAddRead(w, false, "추천적용", 12, 3)
PerfAddRead(w, true, "편집칸", 450, 300), PerfAddRead(w, true, "서랍", 100, -1, true)
PerfAddTick(w, "콜대기", 500, -1, 46), PerfAddTick(w, "콜대기", 500, 900, 212), PerfAddTick(w, "측정", 1000, 1000, 0.1)
p1 := PerfProbeAdd(w, 0.2), p2 := PerfProbeAdd(w, 120), p3 := PerfProbeAdd(w, -1, true)
p4 := PerfProbeAdd(PerfWinNew(), -1, false)
Check("크롬 응답 한 번 글: 빠름 '' / 늦음 / 응답 없음 둘", p1 "|" p2 "|" p3 "|" p4, "|늦음 120ms|응답 없음 - 창이 '응답 없음' 상태|응답 없음 - 100ms 넘게 기다림")
L := PerfLines(w, "1분")
Check("줄 2개", L.Length, 2)
Check("읽기 줄", L[1], "PERF 1분 읽기 | 작업 밖: 통화확인 3번 평균 100ms 최대 210ms 요소 평균 840 최대 900 · 추천적용 1번 평균 12ms 최대 12ms 요소 평균 3 최대 3"
    . " | 작업 중: 2번 합 550ms 최대 450ms(편집칸) 실패 1 - 많이 쓴 곳 편집칸 1번 450ms, 서랍 1번 100ms")
Check("감시 줄", L[2], "PERF 1분 감시 | 콜대기 2틱 평균 129ms 최대 212ms 밀림 1(최대 900ms) · 측정 1틱 평균 0.1ms 최대 0.1ms | 크롬 물음 3번 늦음 1번 응답 없음 1번 최대 120ms | HK 늦음 0번")
wq2 := PerfWinNew()
Check("빈 몫 -> 줄 없음", PerfLines(wq2, "1분").Length, 0)
PerfAddTick(wq2, "측정", 1000, 1000, 0.1)
PerfProbeAdd(wq2, 1)
Check("'측정' 틱·빠른 크롬 응답뿐 -> 줄 없음 (쉬는 1분)", PerfLines(wq2, "1분").Length, 0)
wq2.hk.n := 1, wq2.hk.max := 3200
Check("HK 늦음만 -> 감시 줄 (감시 이름은 '측정'뿐)", PerfLines(wq2, "1분")[1], "PERF 1분 감시 | 측정 1틱 평균 0.1ms 최대 0.1ms | 크롬 물음 1번 늦음 0번 응답 없음 0번 최대 1.0ms | HK 늦음 1번 최대 3200ms")
wq3 := PerfWinNew()
for i, lab in ["가", "나", "다", "라", "마", "바", "사", "아"]
    PerfAddRead(wq3, false, lab, 9 - i)
PerfAddRead(wq3, false, "끼임", 5, 1, false, true)
L3 := PerfLines(wq3, "37초")
Check("작업 밖 7가지 넘으면 합 큰 6가지 + '그 밖' · 작업 중 없음 · 끼어듦 표시 (평균은 끼어든 것 빼고 0)"
    , L3[1], "PERF 37초 읽기 | 작업 밖: 가 1번 평균 8.0ms 최대 8.0ms · 나 1번 평균 7.0ms 최대 7.0ms · 다 1번 평균 6.0ms 최대 6.0ms · 라 1번 평균 5.0ms 최대 5.0ms"
    . " · 마 1번 평균 4.0ms 최대 4.0ms · 바 1번 평균 3.0ms 최대 3.0ms · 그 밖 3가지 3번 합 3ms | 작업 중: 없음")
Check("끼어듦만 있는 이름표 글", PerfReadText(wq3.reads["0|끼임"]), "끼임 1번 평균 0.0ms 최대 0.0ms 요소 평균 1 최대 1 끼어듦 1")
Check("늦음 글: 1분 밑 ms / 1분 넘으면 초 + 절전 안내 (7자리 숫자 없음)", PerfGapText(3200) "|" PerfGapText(3600000), "3200ms|3600초 (1분 넘음 - 절전·잠금일 수 있음)")
Check("끝낼 까닭 낱말", PerfExitWord("Reload") "|" PerfExitWord("Single") "|" PerfExitWord("Exit") "|" PerfExitWord("Shutdown") "|" PerfExitWord("Close"), "끝(새로고침)|끝(다시 실행)|끝(끝냄)|끝(로그오프·끄기)|끝(닫힘)")
wq4 := PerfWinNew()
PerfAddRead(wq4, false, "통화확인", 5, 3, false, false, 1), PerfAddRead(wq4, false, "통화확인", 7, 2, false, false, 2), PerfAddRead(wq4, false, "통화확인", 3, 9, false, false, 0)
PerfAddRead(wq4, false, "통화확인", 1, 0, false, false, 3), PerfAddRead(wq4, false, "통화확인", 4, 0, false, false, 4)
Check("0.12.0 엔진이 간 길: 5개 밑 단추 확인 4(1·2·3·4) · 다시 셈 1(4) · 웹 문서 1(2) · 깨우기 1(3 - 점검 nr-2) -> 이름표 글 꼬리", PerfReadText(wq4.reads["0|통화확인"]), "통화확인 5번 평균 4.0ms 최대 7.0ms 요소 평균 3 최대 9 단추확인 4 다시셈 1 웹문서 1 깨우기 1")
Check("누가 도는지 글", PerfWhoText(true, "F2 상담 입력", "서랍 열기", ["콜대기", "추천대기"], true) "|" PerfWhoText(false, "", "", [], false)
    , "작업 [F2 상담 입력] 단계 '서랍 열기' · 감시 콜대기·추천대기 · 팝업 열림|작업 밖 · 감시 없음")

Out("4) 메모리 줄 - PerfMemLine·PerfMemRead·PerfChromeMem")
MB := 1048576
cur := { priv: 42 * MB, ws: 30 * MB, handles: 310, gdi: 85, user: 40 }, base := { priv: 39 * MB, ws: 29 * MB, handles: 310, gdi: 86, user: 40 }
cm := { pid: 7, priv: 350 * MB, ws: 280 * MB }
Check("차이 줄", PerfMemLine("", cur, base, cm, { pid: 7, priv: 338 * MB }), "PERF 메모리 | HK 개인 42MB(+3) 작업집합 30MB(+1) 핸들 310(+0) GDI 85(-1) USER 40(+0) | 크롬(상담 창 프로세스) 개인 350MB(+12) 작업집합 280MB")
Check("시작 줄 (차이 없음) · 상담 창 없음", PerfMemLine(" 시작", cur, 0, 0, 0), "PERF 메모리 시작 | HK 개인 42MB 작업집합 30MB 핸들 310 GDI 85 USER 40 | 크롬(상담 창 프로세스) 상담 창 없음")
Check("크롬 pid가 바뀜 -> 크롬 차이 없음 / 못 엶", PerfMemLine(" 끝", cur, base, cm, { pid: 8, priv: 1 }) "|" PerfMemLine("", cur, base, { pid: 7, fail: true }, 0)
    , "PERF 메모리 끝 | HK 개인 42MB(+3) 작업집합 30MB(+1) 핸들 310(+0) GDI 85(-1) USER 40(+0) | 크롬(상담 창 프로세스) 개인 350MB 작업집합 280MB"
    . "|PERF 메모리 | HK 개인 42MB(+3) 작업집합 30MB(+1) 핸들 310(+0) GDI 85(-1) USER 40(+0) | 크롬(상담 창 프로세스) 못 잼 (프로세스를 열지 못함)")
m := PerfMemRead()
Check("이 시험 프로세스 메모리 실제로 읽음 (개인·작업집합 > 1MB · 핸들 > 10 · GDI·USER 0 이상)", (m.priv > MB && m.ws > MB && m.handles > 10 && m.gdi >= 0 && m.user >= 0) ? 1 : 0, 1)
c := PerfChromeMem(A_ScriptHwnd)
Check("창 주인 프로세스 메모리 (이 시험의 숨은 창 = 이 프로세스 - 크롬은 열지 않음) · 창 없음 0", ((IsObject(c) && c.pid == ProcessExist() && c.priv > MB) ? 1 : 0) "|" PerfChromeMem(0), "1|0")

Out("5) 크롬 묻기 묶음 - PerfProbeGroups·PerfProbe")
G := PerfProbeGroups([["상담", 1], ["소프트폰", 2], ["CSMS", 3], ["없음", 0], ["닫힘", 5]], (h) => (h == 5) ? 0 : (h <= 2) ? 100 : 200)
Check("같은 창 스레드는 한 묶음 (첫 창에 물음) · 0·닫힌 창 뺌", G.Length "|" G[1].hwnd "|" G[1].kinds "|" G[2].hwnd "|" G[2].kinds, "2|1|상담·소프트폰|3|CSMS")
Check("창 스레드: 이 시험의 숨은 창 = 이 스레드 / 없는 창 0", (PerfWinThread(A_ScriptHwnd) == DllCall("GetCurrentThreadId", "UInt") ? 1 : 0) "|" PerfWinThread(0), "1|0")
Perf.pWin := PerfWinNew(), Logs := []
TargetChromeHwnd := A_ScriptHwnd, SoftphoneChromeHwnd := A_ScriptHwnd, CsmsChromeHwnd := 0
PerfProbe()
Check("실제 묻기 (이 프로세스 숨은 창에 WM_NULL): 같은 스레드라 1번 · 바로 답 (줄 없음)", Perf.pWin.probe.asks "|" Perf.pWin.probe.late "|" Perf.pWin.probe.none "|" LogHas("PERF 크롬"), "1|0|0|0")

Out("6) 1초 타이머 - PerfTimerTick·PerfFlush·PerfOnExit")
Perf.pWin := PerfWinNew(), Logs := [], Perf.pEvents := 0, Perf.pLastTick := Map()
UIAHelper.Scan(1, 1, "통화확인")
Perf.pTimerTick := A_TickCount - 3000, Perf.pWin.t0 := A_TickCount - 61000, IsWaitingCall := true
PerfTimerTick()
IsWaitingCall := false
Check("2.5초 넘게 늦음 -> 'HK 늦음' 한 줄 (누가 돌던지)", LogRx("^PERF HK 늦음 30\d\dms \(1초 측정 타이머가 늦게 돎 - 그동안 HK가 한 가지 일에 묶임\) \| 작업 밖 · 감시 콜대기$"), 1)
Check("1분 지남 -> 읽기 줄·감시 줄(HK 늦음 1번)·메모리 줄 / 새 몫", LogRx("^PERF 1분 읽기 \| 작업 밖: 통화확인 1번 평균 ") "|" LogRx("^PERF 1분 감시 \| .*\| HK 늦음 1번 최대 30\d\dms$") "|" LogRx("^PERF 메모리 \| HK 개인 \d+MB\([+-]\d+\) ") "|" Perf.pWin.reads.Count, "1|1|1|0")
Check("이 틱의 '측정' 틱은 새 몫에 들어감", TkOf("측정").n, 1)
Logs := [], LogCalls := 0, IsMacroRunning := true
UIAHelper.Scan(1, 1, "편집칸")
Perf.pWin.t0 := A_TickCount - 61000, Perf.pTimerTick := A_TickCount - 3000
PerfTimerTick()
IsMacroRunning := false
Check("점검 g-2: 작업 중에 나온 PERF 줄(1분 요약·메모리·HK 늦음)도 로그 파일에만 (Log를 거치지 않음 = 작업 로그 모음·오류 파일에 안 섞임)", LogCalls "|" LogRx("^PERF 1분 읽기 \| 작업 밖: 없음 \| 작업 중: 1번") "|" LogRx("^PERF HK 늦음 ") "|" LogRx("^PERF 메모리 \| "), "0|1|1|1")
Check("점검 pf-3: 오류 호출 경로에서 측정 감싸개 [PerfRead] 칸은 건너뛰고 셈 (바깥 칸이 잘리지 않음)"
    , ErrStackBrief("C:\a.ahk (10) : [UIAHelper.ScanInner] x`nC:\a.ahk (5) : [UIAHelper.Scan] x`nC:\a.ahk (6055) : [PerfRead] x`nC:\a.ahk (20) : [Flow1] x`nC:\a.ahk (30) : [Flow2] x", 4)
    , "[UIAHelper.ScanInner] (10) < [UIAHelper.Scan] (5) < [Flow1] (20) < [Flow2] (30)")
n1 := Logs.Length
PerfTimerTick()
Check("다음 틱 (늦음·1분 아님) -> 줄 없음", Logs.Length - n1, 0)
Logs := []
UIAHelper.Scan(1, 1, "통화확인")
r := PerfOnExit("Reload", 0)
Check("끝낼 때(새로고침): 남은 몫 줄 + 메모리 끝 줄 · 끝내기를 막지 않음(값 없음)", LogRx("^PERF 끝\(새로고침\) \d+초 읽기 \| 작업 밖: 통화확인 1번 ") "|" LogRx("^PERF 메모리 끝 \| ") "|" (r == "" ? 1 : 0), "1|1|1")
Logs := []
Perf.pWin := PerfWinNew()
PerfOnExit("Exit", 0)
Check("끝낼 때 읽기·감시가 없어도 한 줄", Logs.Length ? Logs[1] : "", "PERF 끝(끝냄) 0초 | 읽기·감시 없음")
Logs := [], LogEnabled := false
PerfTimerTick()
r2 := PerfOnExit("Reload", 0)
Check("로그 끄기: 타이머·끝낼 때 아무것도 안 씀 · 쉬는 표시", Logs.Length "|" (Perf.pOff ? 1 : 0), "0|1")
LogEnabled := true
PerfTimerTick()
Check("다시 켜면 새 몫부터 (쉬는 표시 풂)", (Perf.pOff ? 1 : 0) "|" Perf.pWin.reads.Count, "0|0")

Out("7) 측정 무게 (개발 PC - 출력은 참고, 확인은 넉넉한 한도)")
N := 20000
t0 := PerfNow()
Loop N
    Plain.Scan(1, 1, "통화확인")
base := (PerfNow() - t0) * 1000 / N
t0 := PerfNow()
Loop N
    UIAHelper.Scan(1, 1, "통화확인")
wrapped := (PerfNow() - t0) * 1000 / N
LogEnabled := false
t0 := PerfNow()
Loop N
    UIAHelper.Scan(1, 1, "통화확인")
offUs := (PerfNow() - t0) * 1000 / N
LogEnabled := true
Out(Format("  참고: 읽기 한 번 감싸지 않음 {:.2f}µs / 감싸 셈 {:.2f}µs (+{:.2f}µs) / 로그 끄기 {:.2f}µs", base, wrapped, wrapped - base, offUs))
Check("감싸 세는 몫이 읽기 한 번에 50µs 밑 (크롬 읽기 한 번은 보통 수~수백 ms)", (wrapped - base < 50) ? 1 : 0, 1)
TargetChromeHwnd := A_ScriptHwnd, SoftphoneChromeHwnd := 0
Perf.pWin := PerfWinNew(), Logs := []
t0 := PerfNow()
Loop 200 {
    Perf.pTimerTick := A_TickCount
    PerfTimerTick()
}
tickMs := (PerfNow() - t0) / 200
Out(Format("  참고: 1초 타이머 한 번 (크롬 묻기 1번 포함 - 이 프로세스 창) {:.3f}ms", tickMs))
Check("1초 타이머 한 번 2ms 밑", (tickMs < 2) ? 1 : 0, 1)
wbig := PerfWinNew()
Loop 30
    PerfAddRead(wbig, Mod(A_Index, 2), "이름" A_Index, A_Index, 100)
Loop 5
    PerfAddTick(wbig, "감시" A_Index, 500, 600, 3)
t0 := PerfNow()
Loop 100
    PerfLines(wbig, "1분")
linesMs := (PerfNow() - t0) / 100
Out(Format("  참고: 요약 줄 만들기 (이름표 30·감시 5) {:.3f}ms", linesMs))
Check("요약 줄 만들기 5ms 밑", (linesMs < 5) ? 1 : 0, 1)
Check("끝: 열린 틀 없음", Perf.pStack.Length, 0)

Out("== 합계: 통과 " Passes " / 실패 " Fails " ==")
ExitApp(Fails ? 1 : 0)

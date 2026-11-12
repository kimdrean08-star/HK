#NoTrayIcon
#SingleInstance Off
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [6단계 흉내 실행 - w139] 실제 FlowScan.WaitDrawerTreeItem: 목록이 그대로 + 검색어 포함일 때 인정 시점 = 대기배율을 곱하기 전 한도의 절반 (design_review B6)
#Include 생성\t6w_blocks.ahk
Out(s) => FileAppend(s "`n", "*", "UTF-8")
global IsMacroRunning := true, WaitScale := 1.0
Log(*) => 0
class TestScan extends FlowScan {
    static lastScanOk := true, treeMixed := false, treeScrolled := false
    static scans := 0, slowMs := 0   ; 최적화 F2-3 시험: 스캔 횟수 / 스캔 1번에 걸리는 시간 흉내
    static ScanDrawerTreeColumn(h, col, x, y, sel := 0) {
        this.scans++
        if (this.slowMs)
            Sleep(this.slowMs)
        this.lastScanOk := true
        return [{ name: "계약 관련 문의", selected: 0 }, { name: "계약 관련 변경", selected: 0 }]
    }
}
same := TestScan.TreeSignature(TestScan.ScanDrawerTreeColumn(1, 3, 0, 0))
fails := 0
for sc in [1.0, 2.0] {
    WaitScale := sc
    t0 := A_TickCount
    it := TestScan.WaitDrawerTreeItem(1, 3, 1, 0, 0, WaitMs(5000), same, "계약 관련", "")
    el := A_TickCount - t0
    ok := IsObject(it) && el >= 2400 && el < 3300
    fails += !ok
    Out((ok ? "ok   " : "FAIL ") "w139 대기배율 " sc ": 한도 " WaitMs(5000) "ms 중 " el "ms에 인정 (기대 약 2500ms - 곱하기 전 한도의 절반)")
}
; 검색어가 없는 같은 목록은 한도까지 기다린 뒤 0 (대기배율 2.0 -> 한도 10초는 길어 0.2로 짧게)
WaitScale := 0.2, t0 := A_TickCount
it := TestScan.WaitDrawerTreeItem(1, 3, 1, 0, 0, WaitMs(5000), same, "다른말", "")
el := A_TickCount - t0
ok := (it == 0) && el >= 950
fails += !ok
Out((ok ? "ok   " : "FAIL ") "w139 검색어가 없으면 한도(" WaitMs(5000) "ms)까지 보고 0 (" el "ms)")
; 최적화 F2-3 (2026-10-24, WaitUntil 위로): 한도(1초)가 인정 시점(2.5초)보다 짧으면 한도와 3회를 다 채운 회차에 인정 (예전 '반복 끝 한 번 더 판정'과 같음)
WaitScale := 0.2, TestScan.scans := 0, t0 := A_TickCount
it := TestScan.WaitDrawerTreeItem(1, 3, 1, 0, 0, WaitMs(5000), same, "계약 관련", "")
el := A_TickCount - t0
ok := IsObject(it) && el >= 950 && el < 1600 && TestScan.scans >= 3
fails += !ok
Out((ok ? "ok   " : "FAIL ") "F2-3 한도 " WaitMs(5000) "ms < 인정 시점 2500ms -> 한도에서 인정 (" el "ms, 스캔 " TestScan.scans "번)")
; 스캔이 느려 한도 안에 2번만 되어도 3번째 스캔까지 본 뒤 인정 (3회 전에 끝내지 않음)
TestScan.scans := 0, TestScan.slowMs := 450, t0 := A_TickCount
it := TestScan.WaitDrawerTreeItem(1, 3, 1, 0, 0, WaitMs(5000), same, "계약 관련", "")
el := A_TickCount - t0, TestScan.slowMs := 0
ok := IsObject(it) && TestScan.scans == 3 && el >= 1300
fails += !ok
Out((ok ? "ok   " : "FAIL ") "F2-3 느린 스캔(450ms) -> 3번째 스캔에서 인정 (" el "ms, 스캔 " TestScan.scans "번)")
; 같은 목록 + 검색어 없음 + 느린 스캔 -> 3회를 채운 뒤 0
TestScan.scans := 0, TestScan.slowMs := 450
it := TestScan.WaitDrawerTreeItem(1, 3, 1, 0, 0, WaitMs(5000), same, "다른말", "")
TestScan.slowMs := 0
ok := (it == 0) && TestScan.scans == 3
fails += !ok
Out((ok ? "ok   " : "FAIL ") "F2-3 느린 스캔 + 검색어 없음 -> 3회 뒤 0 (스캔 " TestScan.scans "번)")
Out("== 합계: 실패 " fails " ==")
ExitApp(fails ? 1 : 0)
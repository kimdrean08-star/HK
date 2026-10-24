#NoTrayIcon
#Warn All, Off
#Requires AutoHotkey v2.0
OnError(ErrOut)
ErrOut(e, mode) {
    FileAppend("ERROR: " e.Message " | " e.What " | line " e.Line "`n", "*", "UTF-8")
    ExitApp(2)
}
; [6단계 흉내 실행 - w139] 실제 FlowScan.WaitDrawerTreeItem: 목록이 그대로 + 검색어 포함일 때 인정 시점 = 대기배율을 곱하기 전 한도의 절반 (design_review B6)
#Include t6w_blocks.ahk
Out(s) => FileAppend(s "`n", "*", "UTF-8")
global IsMacroRunning := true, WaitScale := 1.0
Log(*) => 0
class TestScan extends FlowScan {
    static lastScanOk := true, treeMixed := false, treeScrolled := false
    static ScanDrawerTreeColumn(h, col, x, y, sel := 0) {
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
Out("== 합계: 실패 " fails " ==")
ExitApp(fails ? 1 : 0)
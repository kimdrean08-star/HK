#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERROR: " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [0.6.0 점검 C4 흉내 실행] HUD 상태 줄을 가짜 없이 그림 - 실제 HudStatusDraw·글 너비·높이 재기·HUD 안쪽 크기 맞추기
;  - 창: 화면에 띄우지 않는 숨은 Gui (Show 하지 않음 - 'Hide'로 크기만) / 툴팁은 가짜(FakeToolTip - 기록만) / 로그·자리 저장은 가짜
;  - 본다: 처음 그리면 글 칸 6개 · 기호·[작업]·글 · 한 줄 높이 · 긴 글 2줄 -> HUD 높이 · 두 줄 안내(할 일 따로) · 흐린 결과의 시각 칸이 글 칸과 안 겹침(A5) · ⚠️ 노랑 굵게 · 오류면 툴팁으로·고장 표시(C4)
#Include %A_ScriptDir%\생성\t13_blocks.ahk

global HudGui := "", HudHiddenByUser := false, HudFontNow := 14, HudWidthPct := 100, HudWidth := 616, HudClickBar := "", HudEdgeAnchor := 0
global LogLines := [], Tips := [], SaveN := 0
Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg)
}
SaveHudPosition() {
    global SaveN
    SaveN += 1
}
FakeToolTip(t := "", x := "", y := "", n := 1) {
    global Tips
    if (t != "")
        Tips.Push(n ":" t)
}
global Fails := 0, Passes := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, got, want) {
    global Fails, Passes
    ok := (String(got) == String(want))
    ok ? Passes++ : Fails++
    Out((ok ? "  ok   " : "  FAIL ") name " -> [" got "]" (ok ? "" : " (기대 [" want "])"))
}
CtlRect(c) {
    c.GetPos(&x, &y, &w, &h)   ; (Gui 칸 자리는 배율 전 논리 px)
    return [x, y, w, h]
}

; 숨은 HUD 창 (화면에 안 뜸 - Show('Hide')로 크기만)
HudGui := Gui("+AlwaysOnTop -Caption +Border +ToolWindow +E0x08000000", "t13 숨은 HUD")
HudGui.BackColor := UiCol.HudBg
HudClickBar := HudGui.Add("Text", "x0 y0 w3 h10 Hidden")
HudWidth := HudDims(HudFontNow, HudWidthPct).width
HudGui.Show("Hide x-3000 y-3000 w" HudWidth " h120")
Check("숨은 창 (화면에 안 보임)", DllCall("IsWindowVisible", "Ptr", HudGui.Hwnd), 0)

; 1) 처음 그리기 (HudLayout이 넘기는 자리 top=100)
HudStat.text := "✅ [F2] 완료", HudStat.src := "tip"
h1 := HudStatusDraw(100)
c := HudStat.ctl
lineH := HudTextH(c.body, "-", 500)
Check("1) 글 칸 6개 만듦 · 기호·[작업]·글 · 한 줄 높이 = 1 + 3 + 줄 높이 + 4", (IsObject(c) ? 1 : 0) "|" c.sym.Value "|" c.head.Value "|" c.body.Value "|" c.body.Visible "|" c.body2.Visible "|" (h1 == 1 + 3 + lineH + 4 ? 1 : 0) "|" HudStat.y "|" HudStat.h
    , "1|✅|[F2]|완료|1|0|1|100|" h1)
r := CtlRect(c.sym), rh := CtlRect(c.head), rb := CtlRect(c.body)
Check("  자리: 기호 x10(양옆 여백) · [작업]은 기호 뒤 · 글은 [작업] 뒤 · 위 선 y100", r[1] "|" (rh[1] > r[1] + r[3] ? 1 : 0) "|" (rb[1] > rh[1] + rh[3] ? 1 : 0) "|" CtlRect(c.line)[2], "10|1|1|100")
; 2) 글만 바꿈 -> 2줄 -> HUD 안쪽 높이 = y + 새 높이 (HudSetClientSize - 숨은 창에도)
HudStatusShow("⚠️ [F2] 멈춤: 계약 목록 읽기 이상 - 화면 계약 수가 총 건수보다 많음 · CSMS 계약 목록을 확인한 뒤 Shift+F2 다시 눌러 주세요 - 그래도 같으면 로그 확인", "tip")
WinGetClientPos(, , , &chh, HudGui.Hwnd)
Check("2) 긴 글 -> 2줄 (둘째 줄 보임) · HUD 안쪽 높이 = 100 + 2줄 높이", c.body2.Visible "|" HudStat.h "|" (Abs(Round(chh / (A_ScreenDPI / 96)) - (100 + HudStat.h)) <= 1 ? 1 : 0), "1|" (1 + 3 + 2 * lineH + 4) "|1")
Check("  ⚠️ 줄: 기호·[작업] 노랑 굵게 (글은 보통 E6E8EB)", HudStat.fonts[c.sym.Hwnd] "|" HudStat.fonts[c.head.Hwnd] "|" HudStat.fonts[c.body.Hwnd], "11|1|FFD740|11|1|FFD740|11|0|E6E8EB")
; 3) 두 줄 안내 (A4): 둘째 줄은 할 일 머리부터
HudStatusShow("⚠️ [F1] 멈춤: 소프트폰 창을 찾지 못함`n소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1", "tip")
Check("3) 점검 A4: 두 줄 안내 -> 첫 줄 이유 · 둘째 줄 할 일 머리부터", c.body.Value " / " c.body2.Value, "멈춤: 소프트폰 창을 찾지 못함 / 소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1")
; 4) 흐린 마지막 결과 2줄 + 시각 (A5): 첫 줄 글 칸이 시각 칸과 안 겹침
HudStat.last := "⚠️ [F1] 완료 - CSMS 못 함 · 이유가 아주 길어서 첫 줄에 다 들어가지 않는 글이 이어집니다 · 둘째 줄까지 넘어가는지 봅니다", HudStat.lastTime := "13:05"
HudStatusRest()
rb := CtlRect(c.body), rt := CtlRect(c.time)
Check("4) 점검 A5: 흐린 결과 - 시각 '13:05' 보임 · 2줄 · 첫 줄 글 칸 끝 <= 시각 칸 앞 · 흐린 색", c.time.Visible "|" c.time.Value "|" c.body2.Visible "|" (rb[1] + rb[3] <= rt[1] ? 1 : 0) "|" HudStat.fonts[c.body.Hwnd], "1|13:05|1|1|11|0|8A9099")
; 5) 짧은 글로 돌아오면 1줄 -> HUD 높이도 줄어듦
HudStatusShow("📋 전화번호 복사", "hud")
WinGetClientPos(, , , &chh, HudGui.Hwnd)
Check("5) 짧은 글 -> 1줄 · 시각 숨김 · HUD 안쪽 높이 줄어듦", c.body2.Visible "|" c.time.Visible "|" (Abs(Round(chh / (A_ScreenDPI / 96)) - (100 + h1)) <= 1 ? 1 : 0), "0|0|1")
; 5b) C3 (사용자 선택 '필요할 때만 3줄'): 2줄을 넘으면 3줄 -> HUD 높이 한 줄 더 / 두 줄 안내는 할 일이 먼저 살아남음
HudStatusShow("⚠️ [F3] 보내기 누름·발송 확인 안 됨 - 다시 보내기 전 발송 내역 확인 · 처리결과 [저장] 누름 - 다시 저장 말고 확인 · 클립보드 확인 · 이 글은 세 줄이 되도록 일부러 길게 이어 쓴 시험 글입니다 · 끝 부분은 잘릴 수 있습니다 · 더 이어서 씁니다", "tip")
WinGetClientPos(, , , &chh, HudGui.Hwnd)
Check("5b) C3: 긴 글 -> 3줄 · 셋째 줄 보임 · HUD 안쪽 높이 = 100 + 3줄 높이", c.body3.Visible "|" HudStat.h "|" (Abs(Round(chh / (A_ScreenDPI / 96)) - (100 + HudStat.h)) <= 1 ? 1 : 0), "1|" (1 + 3 + 3 * lineH + 4) "|1")
HudStatusShow("⚠️ [F1] 멈춤: 소프트폰 창을 찾지 못함`n소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1을 다시 누릅니다 - 그래도 안 되면 소프트폰 창을 새로 고친 뒤 다시 등록하고 F1 · 또 안 되면 로그를 보내 주세요 · 이어지는 할 일 글", "tip")
Check("  C3·A4: 할 일이 한 줄을 넘으면 이유 1줄 + 할 일 2줄 (할 일 머리가 둘째 줄 맨 앞)", c.body.Value " / " (SubStr(c.body2.Value, 1, 11)) " / " c.body3.Visible, "멈춤: 소프트폰 창을 찾지 못함 / 소프트폰 창을 누르고 / 1")
; 6) 점검 C4: 그리기 오류 -> 그 안내는 툴팁으로 대신 + 고장 표시(이 실행 동안 툴팁 길) + 로그 한 줄 + 상태 줄 칸 숨김
okCtl := HudStat.ctl
HudStat.ctl := { line: okCtl.line }   ; (글 칸을 빼서 그리기가 오류 나게)
Tips := [], LogLines := []
HudStatusShow("⚠️ [F2] 멈춤 (로그 확인)", "tip")
HudStatusShow("📋 주소 복사", "hud")
Check("6) 점검 C4: 그리기 오류 -> 1번 툴팁으로 대신 · 고장 표시 · 그 뒤 HudStatusOn 거짓 · 로그 한 줄",
    (Tips.Length ? Tips[1] : "") "|" HudStat.broken "|" (HudStatusOn() ? 1 : 0) "|" LogLines.Length "|" (InStr(LogLines.Length ? LogLines[1] : "", "HUD  상태 줄 그리기 오류: ") == 1 ? 1 : 0)
    , "1:⚠️ [F2] 멈춤 (로그 확인)|1|0|1|1")
Check("  HUD 안내(hud)는 2번 툴팁으로 대신", (Tips.Length >= 2 ? Tips[2] : ""), "2:📋 주소 복사")
; 7) 점검 F3: HUD 줄 전체 다시 그리기(HudLayout) 길에서 상태 줄 그리기가 오류여도 HUD 줄은 그대로 + 그때 보이던 바탕 안내는 1번 툴팁으로 + 고장 표시
global CurrentCustomerName := "홍길동", CurrentPhoneNumber := "01012345678", CurrentArsType := "", CurrentArsVerified := false
global CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentCsmsPhone := "", CurrentBirthDate := "", CurrentContractEnd := "", HudInPrev := false, HudRowCtrls := [], HudCellMap := []
HudStat.broken := false, HudStat.ctl := { line: okCtl.line }, HudStat.text := "📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)", HudStat.src := "bg"
Tips := [], LogLines := []
hL := HudLayout()
d14 := HudDims(14, 100)
Check("7) 점검 F3: HudLayout 길 오류 -> 바탕 안내를 1번 툴팁으로 · 고장 표시 · HUD 줄 3개는 그림 · 높이에 상태 줄 몫 없음",
    (Tips.Length ? Tips[1] : "") "|" HudStat.broken "|" HudRowCtrls.Length "|" HudCellMap.Length "|" (hL == HudTotalH(14, [rl := HudTextH(HudRowCtrls[1][2], "-", 500), rl, rl]) ? 1 : 0) "|" (InStr(LogLines.Length ? LogLines[LogLines.Length] : "", "HUD  상태 줄 그리기 오류: ") ? 1 : 0)
    , "1:📞 [F1] 콜대기 중 (F1: 기록 / Esc 두 번: 취소)|1|3|3|1|1")
HudGui.Destroy()
Out((Fails == 0) ? "t13_status: 통과 " Passes " / 실패 0" : "t13_status: 통과 " Passes " / 실패 " Fails)
ExitApp(Fails ? 1 : 0)

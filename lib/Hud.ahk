; ==========================================================
; [lib\Hud.ahk] 실시간 미니 HUD
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

; ==========================================================
; [실시간 미니 HUD] 드래그 가능한 반투명 플로팅 위젯 (위치 자동 기억)
; ==========================================================
CreateHudGui() {
    global HudGui, HudTextCtrl, HudIniFile
    if (HudGui != "")
        return

    HudGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner", "CounselingHUD")
    HudGui.BackColor := "141414"
    HudGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")

    HudTextCtrl := HudGui.Add("Text", "x8 y6 w424 cWhite Center", "📌 [대기] 상담 정보 없음 (드래그로 이동 가능)")

    ; 드래그 이동(WM_LBUTTONDOWN) & 드래그 완료 시 위치 자동 저장(WM_EXITSIZEMOVE)
    OnMessage(0x0201, OnHudLButtonDown)
    OnMessage(0x0232, OnHudExitSizeMove)

    hudW := 440
    hudH := 32
    posX := A_ScreenWidth - hudW - 145   ; 기본 위치: 화면 우측 상단 윈도우 버튼 왼쪽
    posY := 0                            ; 기본 위치: 화면 최상단 밀착

    ; 이전에 드래그하여 옮겨둔 위치가 있으면 그대로 복원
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

    ; 화면 범위 내 안착 검증 (해상도 변경/모니터 분리로 인한 오프스크린 증발 방지)
    if (posX < 0 || posX > A_ScreenWidth - hudW)
        posX := A_ScreenWidth - hudW - 145
    if (posY < 0 || posY > A_ScreenHeight - hudH)
        posY := 0

    HudGui.Show("x" posX " y" posY " w" hudW " h" hudH " NoActivate")
    WinSetTransparent(170, HudGui)   ; 반투명 다크 글래스 효과
    UpdateHud()
}

OnHudLButtonDown(wParam, lParam, msg, hwnd) {
    global HudGui
    if (HudGui != "" && hwnd == HudGui.Hwnd)
        PostMessage(0xA1, 2, 0, , "ahk_id " HudGui.Hwnd)   ; WM_NCLBUTTONDOWN + HTCAPTION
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
    try {
        WinGetPos(&currX, &currY, , , "ahk_id " HudGui.Hwnd)
        IniWrite(currX, HudIniFile, "HUD", "X")
        IniWrite(currY, HudIniFile, "HUD", "Y")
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

ToggleHud() {
    global IsHudVisible, HudGui
    if (HudGui == "") {
        CreateHudGui()
        IsHudVisible := true
        Tip("📊 [HUD] 켜짐 (드래그로 원하는 위치로 이동 가능)", 1500)
        return
    }

    IsHudVisible := !IsHudVisible
    if (IsHudVisible) {
        HudGui.Show("NoActivate")
        WinSetTransparent(170, HudGui)
        UpdateHud()
        Tip("📊 [HUD] 켜짐", 1500)
    } else {
        SaveHudPosition()
        HudGui.Hide()
        Tip("📊 [HUD] 숨김", 1500)
    }
}

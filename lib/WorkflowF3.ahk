; ==========================================================
; [lib\WorkflowF3.ahk] F3: 발송업무 제목/내용 자동 입력
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

; ==========================================================
; [3번 기능 (F3)] 발송업무 팝업 ([F1] 납부방법 변경 포함 / [F2] 미포함) -> 제목/내용 자동 입력 (순수 UIA)
; ==========================================================
ProcessStep4_SendMessage() {
    global IsMacroRunning

    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ShowSendOptionMenu()
}

; 발송문구 본문 생성 (includePaymentChange := true 시 3번째 줄에 '[제품군] 납부방법 변경 완료 하였습니다.' 삽입)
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

ExecuteStep4_SendMessage(includePaymentChange := false, resetVars := false) {
    global SendTitleText, SendContentText, IsMacroRunning
    global Step4ClipBakText, Step4ClipBakAll

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    LoadSendMessageTemplate()   ; 발송문구.txt 변경 시에만 재파싱 (미변경 시 0ms)
    finalContentText := BuildSendContentText(includePaymentChange)

    ; [🚨 치명적 결함 방어] 세일즈포스 전담 상담 창 필수 활성화 (타 문서 데이터 파괴 방지)
    targetHwnd := GetTargetChromeHwnd()
    if (!targetHwnd || !ActivateWin(targetHwnd)) {
        Tip("⚠️ 세일즈포스 상담 창을 찾을 수 없습니다. (F6 또는 Alt+Q로 먼저 고정해주세요)", 2500)
        return
    }
    Sleep(80)

    BeginMacro("F3 발송업무")
    MouseGetPos(&origX, &origY)
    clipBackedUp := false

    try {
        ; [하이브리드 듀얼 백업: 텍스트 + 바이너리 무손실 동시 기억] (try 안에서 수행 -> 예외 시에도 finally에서 플래그 해제)
        Step4ClipBakText := A_Clipboard
        Step4ClipBakAll  := ClipboardAll()
        clipBackedUp := true        ; 백업 성공 시에만 finally에서 복원 (백업 실패 시 빈 값으로 클립보드를 지우지 않음)
        ReleaseModifiers(15)        ; 물리적 보조키 간섭 해제 대기

        Tip("🚀 [F3] 제목 & 내용 입력칸 UIA 탐색 중...", 0)

        rect := GetWinRect(targetHwnd)
        startY := rect[2] + 200

        titleBoxX := 0
        titleBoxY := 0
        bodyBoxX  := 0
        bodyBoxY  := 0

        ; 순수 UIA: '발송업무' 탭 내부 [편집] "제목" (slds-input) & [편집] "내용" (slds-textarea) 직접 스캔
        sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY)

        ; 만약 '발송업무' 탭이 아직 열려있지 않아 '제목' 입력칸이 안 보이면 UIA로 '발송업무' 탭을 먼저 자동 클릭 후
        ; '제목' 입력칸이 나타날 때까지 최대 1.5초 폴링 (탭 내용 지연 렌더링 대응)
        if (!sendUIA.titleEdit && sendUIA.sendTab) {
            SafeClick(sendUIA.sendTab.cx, sendUIA.sendTab.cy, 50, 200)
            WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY)).titleEdit, 1500, 100)
        }

        ; '제목' 입력칸은 UIA 좌표 필수 (추정 좌표로 클릭 후 ^a{Backspace}를 보내 다른 칸을 지우는 사고 방지)
        if (sendUIA.titleEdit) {
            titleBoxX := sendUIA.titleEdit.x + 120
            titleBoxY := sendUIA.titleEdit.cy
        }
        if (sendUIA.bodyEdit) {
            bodyBoxX := sendUIA.bodyEdit.x + 120
            bodyBoxY := sendUIA.bodyEdit.y + 45
        }

        ; [절대 방어 안전장치 1] 상단 바 영역(주소표시줄/탭) 좌표가 잡힌 경우 즉시 차단
        if (titleBoxY < startY) {
            titleBoxX := 0
            titleBoxY := 0
        }

        ; [안전장치 2] 미발견 시 즉시 중단
        if (titleBoxX == 0 && titleBoxY == 0) {
            Tip("⚠️ '제목' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
            return
        }

        ; ---------------------------------------------------------
        ; [1단계] 제목 입력칸 자동 클릭 및 제목 텍스트 입력
        ; ---------------------------------------------------------
        if !SafeClick(titleBoxX, titleBoxY, 50, 100)   ; 클릭이 거부되면(중지 등) 뒤따르는 ^a{Backspace} 입력도 보내지 않음
            return

        Send("^a{Backspace}")
        Sleep(50)
        SendText(SendTitleText) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(100)

        ; ---------------------------------------------------------
        ; [2단계] 내용 입력칸 포커스 진입 (UIA '내용' slds-textarea 직접 클릭 1순위 + Tab 2순위) & 내용 전문 입력
        ; ---------------------------------------------------------
        if (bodyBoxX != 0 && bodyBoxY >= startY) {
            if !SafeClick(bodyBoxX, bodyBoxY, 50, 100)
                return
        } else {
            Send("{Tab}")
            Sleep(100) ; 내용 입력칸 포커스 안착 대기
        }

        Send("^a{Backspace}")
        Sleep(60)

        A_Clipboard := ""
        A_Clipboard := finalContentText
        ClipWait(1.0)
        Sleep(80)  ; 클립보드 시스템 체인 안착 대기
        Send("^v")
        Sleep(100)

        okDone := true
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 원래 마우스 위치 복귀 & 이전 클립보드 무손실 복원
        ; ---------------------------------------------------------
        EndMacro()
        MouseMove(origX, origY, 0)
        Sleep(150)                ; 브라우저의 클립보드 핸들 닫힘 및 렌더링 안정화 대기
        if (clipBackedUp)
            SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText) ; [이전 클립보드 무손실 다중 복원]
        Step4ClipBakAll := "", Step4ClipBakText := ""          ; 1회성 백업 소각 (Esc 시 과거 백업 오복원 방지)
    }

    if (IsSet(okDone) && okDone) {
        if (resetVars) {
            ResetSessionVariables()
            Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 + 🧹 변수삭제 완료!", 2000)
        } else {
            Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 완료!", 1500)
        }
    }
}


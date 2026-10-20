; ==========================================================
; [lib\WorkflowF1.ahk] F1: 소프트폰 업무예약/콜대기 -> 통화 감지 -> 고객정보 추출 -> 업무.txt 기록
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

; ==========================================================
; [1번 기능 (F1)] 순수 UIA 백그라운드 소프트폰 업무예약 체크 + 콜대기
;                -> 소프트폰 '통화중' UIA 감지 즉시 고객정보 무클립보드 추출 & 메모장 기록
; ==========================================================
ProcessFirstChromeData() {
    global IsMacroRunning, IsWaitingCall, StaleRecheck

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ; [직전 고객 화면 재확인 중 F1] 재확인을 멈추고, 아직 통화중이면 현재 화면 그대로 즉시 수동 기록 (같은 고객 재인입 포함)
    ;  통화가 이미 끝났으면 아래 일반 경로(업무예약 + 콜대기)로 그대로 진행
    if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        softNow := GetSoftphoneChromeHwnd()
        if (softNow && IsSoftphoneInCall(softNow)) {
            ExtractCustomerInfo(false)
            return
        }
    }

    ; [콜 대기 중 F1 재입력] 자동 감지를 기다리지 않고 즉시 수동 추출 (수동 오버라이드)
    if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true)
        return
    }

    ; 소프트폰 창이 없으면 명확히 안내 후 중단
    softHwnd := GetSoftphoneChromeHwnd()
    if (!softHwnd) {
        MsgBox("⚠️ 소프트폰 창을 찾을 수 없습니다.`n`n[소프트폰 등록 방법]`n1. 소프트폰 크롬 창을 마우스로 클릭하여 활성화`n2. F6 (또는 Alt+Q) 누름`n3. [F2] 소프트폰 창으로 등록 선택`n`n등록 후 F1을 다시 눌러주세요.", "소프트폰 등록 필요", "Icon!")
        return
    }

    ; [통화중 여부 우선 체크] 이미 통화중 상태라면 소프트폰 제어 없이 즉시 고객정보 추출 진행
    if IsSoftphoneInCall(softHwnd) {
        ExtractCustomerInfo(false)
        return
    }

    ; 통화중이 아닐 때: 창 활성화(ActivateWin)나 마우스 이동을 일절 하지 않고 100% 백그라운드 UIA로 업무예약 체크 + 콜대기 실행
    ;  (반환값 1 = 콜대기 실행 성공 / -1 = 콜대기 단추 미발견·실행 실패 / 0 = 소프트폰 요소 없음)
    callWaitRes := SoftphoneReserveAndCallWait(softHwnd)
    if (!callWaitRes) {
        Tip("⚠️ 소프트폰 UIA 요소를 찾지 못했습니다. (소프트폰 화면인지 확인해주세요)", 2500)
        return
    }

    ; 통화 연결 UIA 감시 시작 (콜대기 단추를 실행하지 못했으면 감시는 하되 확인 안내 표시 - 이미 콜대기 중일 수 있음)
    StartSoftphoneCallWatcher(callWaitRes < 0 ? "⚠️ '콜대기' 단추를 실행하지 못했습니다. 소프트폰이 콜대기 상태인지 확인해주세요.`n" : "")
}

; ==========================================================
; [F1 보조] 소프트폰 '업무예약' 체크 + '콜대기' 버튼 클릭 (100% 순수 UIA 무활성화 백그라운드 제어)
; ==========================================================
SoftphoneReserveAndCallWait(softHwnd) {
    return UIAHelper.SoftphoneReserveAndCallWait(softHwnd)
}

; 소프트폰이 '통화중' 상태인지 순수 UIA DOM 텍스트("통화중" / "전화끊기")로 판별 (창 활성화 불필요)
IsSoftphoneInCall(softHwnd) {
    if (!softHwnd || !WinExist("ahk_id " softHwnd))
        return false
    return UIAHelper.IsSoftphoneInCall(softHwnd)
}

; ==========================================================
; [F1 보조] 콜대기 후 통화 연결 감시 타이머 (200ms 주기, 시간제한 없음)
; F1 재입력: 즉시 수동 추출 / Esc: 대기 취소
; ==========================================================
StartSoftphoneCallWatcher(notice := "") {
    global IsWaitingCall, WaitCallStartTick
    IsWaitingCall := true
    WaitCallStartTick := A_TickCount
    SetTimer(WatchSoftphoneCall, 200)
    Tip(notice "📞 [F1] 콜대기 중... 통화 연결 시 고객정보 자동 추출`n(F1: 즉시 수동 추출 / Esc: 대기 취소)", 0)
}

StopSoftphoneCallWatcher() {
    global IsWaitingCall
    if (IsWaitingCall)
        SetTimer(WatchSoftphoneCall, 0)
    IsWaitingCall := false
}

WatchSoftphoneCall() {
    global IsWaitingCall, IsMacroRunning
    if (!IsWaitingCall) {
        SetTimer(WatchSoftphoneCall, 0)
        return
    }
    if (IsMacroRunning)   ; 다른 자동화 진행 중이면 다음 주기에 재확인
        return

    softHwnd := GetSoftphoneChromeHwnd()
    if (!softHwnd) {
        StopSoftphoneCallWatcher()
        Tip("⚠️ 소프트폰 창이 닫혀 통화 연결 대기를 종료합니다.", 2000)
        return
    }
    if IsSoftphoneInCall(softHwnd) {
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true, true)   ; 자동 감지: 화면이 직전 고객이면 백그라운드 재확인 허용
    }
}

; ==========================================================
; [F1 보조] 통화 연결 감지 후 화면이 아직 직전 고객일 때 백그라운드 재확인
;  - 창 활성화/탭 전환/키 입력 없이 UIA로 인입번호만 1초마다 읽음 (최대 10초)
;  - 다른 매크로 진행 중이거나 팝업(증상 선택 등)이 열려 있으면 그 주기는 건너뜀
;  - 새 인입번호가 보이면 고객정보 추출(F1 본작업) 1회 실행 / F1: 즉시 수동 진행, Esc: 취소
; ==========================================================
StartStalePhoneRecheck(targetHwnd, prevPhone) {
    global StaleRecheck
    StaleRecheck := { active: true, hwnd: targetHwnd, prevPhone: prevPhone, startTick: A_TickCount }
    SetTimer(StalePhoneRecheckTick, 1000)
    Tip("⏳ 화면이 아직 직전 고객(" prevPhone ") 정보입니다. 최대 10초간 화면 갱신을 확인합니다.`n(F1: 지금 수동 기록 / Esc: 확인 취소)", 0)
}

StopStalePhoneRecheck() {
    global StaleRecheck
    SetTimer(StalePhoneRecheckTick, 0)
    StaleRecheck.active := false
}

StalePhoneRecheckTick() {
    global StaleRecheck, IsMacroRunning
    if (!StaleRecheck.active) {
        SetTimer(StalePhoneRecheckTick, 0)
        return
    }
    ; 다른 매크로 진행 중 / 팝업 열림 / 사용자가 방금 키보드·마우스를 조작한 경우(0.8초 이내)는 이번 주기 건너뜀
    ; (진행 중인 작업이나 사용자 입력 사이에 메모장 기록·탭 이동이 끼어들지 않도록)
    if (IsMacroRunning || PopupManager.IsOpen || A_TimeIdlePhysical < 800)
        return
    if ((A_TickCount - StaleRecheck.startTick) > 10000) {
        StopStalePhoneRecheck()
        Tip("⚠️ 화면의 인입번호가 직전 고객(" StaleRecheck.prevPhone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 눌러주세요.", 4000)
        return
    }
    ; 상담 창이 닫혔거나 통화가 이미 끝났으면 재확인 중단 (끊긴 콜 뒤 다른 고객 화면이 자동 기록되는 사고 방지)
    softHwnd := GetSoftphoneChromeHwnd()
    if (!WinExist("ahk_id " StaleRecheck.hwnd) || !softHwnd || !IsSoftphoneInCall(softHwnd)) {
        StopStalePhoneRecheck()
        Tip("ℹ️ 통화가 끝나 직전 고객 화면 재확인을 중단했습니다.", 2000)
        return
    }
    ; 화면에 보이는 요소의 새 인입번호일 때만 자동 기록 (숨은 이전 워크스페이스 번호 제외)
    info := UIAHelper.ExtractCustomerInfo(StaleRecheck.hwnd)
    if (info.phone != "" && !info.phoneFromOff && info.phone != StaleRecheck.prevPhone) {
        StopStalePhoneRecheck()
        ExtractCustomerInfo(true)
    }
}

; ==========================================================
; [F1 본작업] 메인 상담창 1번 탭 고객정보 순수 UIA 추출 -> 메모장 기록 -> 2번 탭 이동
;  - 1차 (UIA 백그라운드): 창 활성화(ActivateWin) 및 키 입력 없이 DOM에서 직접 추출 시도
;  - 2차 (탭 전환 후 UIA 폴링): 1번 탭이 아니거나 콜 인입 화면 로딩 중일 때만 창 활성화 + Ctrl+1 후 UIA 재추출
;  - (Ctrl+A / Ctrl+C 전체 복사 및 여백 클릭 선택해제 작업 완전 제거됨)
; ==========================================================
ExtractCustomerInfo(fast := false, fromWatcher := false) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, IsMacroRunning

    if !CanStartMacro(true)   ; 다른 매크로 진행 중이면 조용히 무시 (통화 감지/재확인 타이머에서도 호출됨)
        return
    BeginMacro("F1 고객정보 추출")

    try {
        ReleaseModifiers(fast ? 10 : 30)   ; 물리적 보조키 간섭 100% 해제 대기

        Tip("🚀 [F1] 고객정보 UIA 추출 중...", 0)

        targetHwnd := GetTargetChromeHwnd()
        if (!targetHwnd || !WinExist("ahk_id " targetHwnd)) {
            EndMacro()   ; 안내창 표시 중 F6 등록·Esc가 정상 동작하도록 해제 (곧바로 종료)
            MsgBox("실행 중인 크롬 브라우저를 찾을 수 없습니다.`n(F6 또는 Alt+Q로 메인 상담창을 먼저 등록해주세요)", "알림", "Icon!")
            return
        }

        prevPhone := CurrentPhoneNumber
        phoneNum := "", custName := "", arsType := ""

        ; ---------------------------------------------------------
        ; [1차 시도: 창 활성화(ActivateWin) 및 키 입력 없이 백그라운드 UIA 즉시 추출]
        ; 메인 상담창이 이미 1번 탭에 있으면 창 전환조차 없이 0.02초 만에 추출 완료!
        ; ---------------------------------------------------------
        uiaInfo := UIAHelper.ExtractCustomerInfo(targetHwnd)
        if (uiaInfo.phone != "" && (!fast || (uiaInfo.phone != prevPhone && !uiaInfo.phoneFromOff))) {   ; 빠른 모드: 화면 밖(이전 워크스페이스일 수 있는) 번호는 자동 기록 안 함
            phoneNum := uiaInfo.phone
            custName := uiaInfo.name
            arsType  := uiaInfo.ars
        }

        ; ---------------------------------------------------------
        ; [2차 시도: 다른 탭에 있었거나 콜 인입 탭 렌더링 대기 중인 경우 창 활성화 + Ctrl+1 후 UIA 폴링]
        ; ---------------------------------------------------------
        if (phoneNum == "") {
            wasActive := WinActive("ahk_id " targetHwnd)
            if !ActivateWin(targetHwnd) {
                EndMacro()
                MsgBox("실행 중인 크롬 브라우저를 활성화하지 못했습니다.", "알림", "Icon!")
                return
            }
            Sleep(wasActive ? 20 : 50)
            Send("^1")
            Sleep(fast ? 120 : 180)

            maxTry := fast ? 10 : 4
            Loop maxTry {
                if (!IsMacroRunning)
                    return
                uiaInfo := UIAHelper.ExtractCustomerInfo(targetHwnd)
                if (uiaInfo.phone != "" && (!fast || (uiaInfo.phone != prevPhone && !uiaInfo.phoneFromOff))) {
                    phoneNum := uiaInfo.phone
                    custName := uiaInfo.name
                    arsType  := uiaInfo.ars
                    break
                }
                if (A_Index < maxTry)
                    Sleep(200)
            }
        }

        if (phoneNum == "") {
            ; 빠른 모드(통화 연결 자동 감지 / 콜대기 중 F1)에서 화면이 아직 직전 고객 번호 그대로면 이전 고객 정보를 다시 기록하지 않음
            ; (같은 고객 재인입은 F1을 다시 누르면 일반 모드로 그대로 기록됨)
            if (fast && uiaInfo.phone != "" && uiaInfo.phone == prevPhone) {
                ; 새 통화가 연결된 상태이므로 직전 고객의 계약번호/제품군은 더 이상 사용하지 않음 (F2에서 이전 계약번호 오입력 방지)
                ; (인입번호는 다음 확인 때 '직전 고객' 비교 기준으로 유지)
                CurrentContractNo   := ""
                CurrentProductGroup := ""
                SaveSessionState()
                UpdateHud()
                ; 통화 연결 자동 감지에서 온 경우: 창 활성화/키 입력 없이 백그라운드로 화면 갱신을 최대 10초간 재확인
                if (fromWatcher) {
                    StartStalePhoneRecheck(targetHwnd, prevPhone)
                    return
                }
                Tip("⚠️ 화면의 인입번호가 직전 고객(" prevPhone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 한 번 더 눌러주세요.", 4000)
                return
            }
            EndMacro()
            MsgBox("세일즈포스 1번 탭에서 인입번호를 찾을 수 없습니다.`n메인 상담창 1번 탭 화면을 확인해주세요.", "알림", "Icon!")
            return
        }

        ; [고객명 / ARS 구분 누락 보완] 인입번호는 먼저 렌더링됐지만 이름·ARS 표시가 늦는 경우 최대 1초 추가 확인
        if (custName == "" || arsType == "") {
            Loop 5 {
                if (!IsMacroRunning)
                    return
                Sleep(200)
                more := UIAHelper.ExtractCustomerInfo(targetHwnd)
                if (more.phone != phoneNum)   ; 화면이 다른 고객으로 바뀌었으면 보완 중단
                    break
                if (custName == "")
                    custName := more.name
                if (arsType == "")
                    arsType := more.ars
                if (custName != "" && arsType != "")
                    break
            }
        }

        ; [세션 전역 변수에 할당]
        CurrentCustomerName := custName
        CurrentPhoneNumber  := phoneNum
        CurrentArsType      := arsType
        CurrentContractNo   := ""   ; 신규 상담 시작 시 이전 계약번호 잔여 초기화
        CurrentProductGroup := ""   ; 신규 상담 시작 시 이전 제품군 잔여 초기화

        SaveSessionState()
        UpdateHud()
        pasteResult := phoneNum . (custName != "" ? " " custName : "") . (arsType != "" ? " " arsType : "")

        if ((noteErr := WriteToNotepad(phoneNum, custName, arsType)) != "") {
            ; 기록 실패 시 완료로 표시하지 않고 안내 (기록할 한 줄은 클립보드에 넣어 직접 붙여넣기 가능하게)
            A_Clipboard := pasteResult
            EndMacro()
            MsgBox(noteErr "`n`n기록할 내용은 클립보드에 복사해 두었습니다. 업무.txt에 직접 붙여넣어 주세요.`n`n" pasteResult, "업무.txt 기록 실패", "Icon! 0x40000")
            return
        }

        ; 3) 상담 크롬 창 다시 활성화 -> 2번 탭으로 이동 (Ctrl + 2)
        ;    (상담 창 활성화에 실패하면 소프트폰 등 다른 크롬 창에 Ctrl+2가 들어가지 않도록 탭 이동 생략)
        if ActivateWin(targetHwnd) {
            Sleep(80)
            Send("^2")
            Sleep(150)
        }

        ; [최종 클립보드에 전화번호(인입번호) 보존]
        A_Clipboard := phoneNum

        Tip("✅ [F1 완료] " pasteResult, 2000)
    }
    finally {
        EndMacro()
    }
}

; ==========================================================
; [공통 함수] 세일즈포스 상담 전담 크롬 창 스마트 탐색 & 고정(Lock-on)
; (오직 Alt+Q / F6 키로만 TargetChromeHwnd가 등록/변경됩니다)
; ==========================================================
GetTargetChromeHwnd() {
    global TargetChromeHwnd, SoftphoneChromeHwnd

    ; 1) Alt+Q / F6으로 사용자가 명시적으로 고정한 상담창이 있으면 무조건 1순위 반환
    if (TargetChromeHwnd != 0 && WinExist("ahk_id " TargetChromeHwnd))
        return TargetChromeHwnd

    ; 2) 미고정 시 임시 탐색 (TargetChromeHwnd 변수는 임의로 변경하지 않음)
    ;    창 제목에 '콜센터' 또는 'Salesforce'가 포함된 크롬 창만 후보 (Softphone/AI상담비서 제외)
    ;    -> Gmail 등 무관한 크롬 창에 F2/F3 입력이 들어가는 사고 방지 (조건에 맞는 창이 없으면 0 반환 -> 호출부에서 F6 등록 안내)
    ;   2-0) 정상 크기 + 메인(오른쪽) 모니터의 상담창 최우선
    ;   2-1) 그 외 첫 번째 상담창 (최소화 상태 포함 - 복원은 ActivateWin이 담당)
    sfMainWin := 0
    for hwnd in WinGetList("ahk_exe chrome.exe") {
        try {
            title := WinGetTitle("ahk_id " hwnd)
            if (title == "")
                continue
            ; 소프트폰 및 AI상담비서 창은 메인 상담창 후보에서 제외
            if (hwnd == SoftphoneChromeHwnd || InStr(title, "Softphone") || InStr(title, "AI상담비서"))
                continue
            if !(InStr(title, "콜센터") || InStr(title, "Salesforce"))
                continue
            if (!sfMainWin)
                sfMainWin := hwnd
            if (WinGetMinMax("ahk_id " hwnd) == -1)
                continue
            WinGetPos(&X, &Y, &W, &H, "ahk_id " hwnd)
            if (X >= -10 && W > 400 && H > 300)
                return hwnd
        }
    }
    return sfMainWin
}

; ==========================================================
; [공통 함수] 소프트폰 크롬 창 탐색
; 1순위: F6 -> [F2]로 등록한 창 / 2순위: 제목에 'Softphone'이 포함된 크롬 창 (변수는 임의 변경하지 않음)
; ==========================================================
GetSoftphoneChromeHwnd() {
    global SoftphoneChromeHwnd
    if (SoftphoneChromeHwnd != 0 && WinExist("ahk_id " SoftphoneChromeHwnd))
        return SoftphoneChromeHwnd
    return WinExist("Softphone ahk_exe chrome.exe")
}

; ==========================================================
; [메모장 기록] 업무.txt 최상단에 인입 정보 1줄 추가
; ==========================================================
WriteToNotepad(phone, name, ars) {
    global WorkFilePath

    lineText := phone . (name != "" ? " " name : "") . (ars != "" ? " " ars : "")

    noteHwnd := GetWorkNotepadHwnd()
    if (!noteHwnd) {
        if !FileExist(WorkFilePath)
            try FileAppend("", WorkFilePath, "UTF-8")
        try Run('notepad.exe "' WorkFilePath '"')
        catch
            return "메모장(notepad.exe)을 실행하지 못해 고객 정보를 기록하지 못했습니다."
        ; 제목이 정확히 업무.txt인 메모장 창이 뜰 때까지 최대 8초 대기 (로그인 직후 메모장 첫 실행 지연 대응)
        ; (다른 메모장 문서가 활성 상태여도 그 창에는 기록하지 않음)
        startNote := A_TickCount
        while (!(noteHwnd := GetWorkNotepadHwnd()) && (A_TickCount - startNote) < 8000)
            Sleep(100)
        if (!noteHwnd || !ActivateWin(noteHwnd, 2))
            return "업무.txt 메모장을 열 수 없어 고객 정보를 기록하지 못했습니다."
    } else if !ActivateWin(noteHwnd, 2) {
        return "업무.txt 메모장을 활성화하지 못해 고객 정보를 기록하지 못했습니다."
    }

    Sleep(80)
    A_Clipboard := lineText
    ClipWait(1)

    ; WinActivate 전환 시 메모장 상단 메뉴바(Alt 모드: 파일/편집/보기)로 포커스가 빠지는 현상을 해제하기 위해
    ; 메모장 본문 텍스트 영역 내부를 1회 직접 클릭하여 입력 커서(Caret)를 본문에 확실히 고정
    MouseGetPos(&mOrigX, &mOrigY)
    try {
        WinGetPos(&nwX, &nwY, &nwW, &nwH, "ahk_id " noteHwnd)
        clickX := nwX + Max(80, Min(150, nwW // 2))
        clickY := nwY + Max(115, Min(160, nwH // 2))
        Click(clickX, clickY)
        MouseMove(mOrigX, mOrigY, 0)
    }
    Sleep(80)

    SendInput("^{Home}")
    Sleep(80)
    SendInput("^v")
    Sleep(60)
    SendInput("{Enter}")
    Sleep(80)
    return ""   ; 성공 (실패 시 오류 문구 반환 -> 호출부에서 안내)
}


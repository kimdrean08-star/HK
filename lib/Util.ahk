; ==========================================================
; [lib\Util.ahk] 공통 도우미: 툴팁/실행 로그/조건 대기/매크로 실행 상태/클립보드/창·메모장/SafeClick
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

; ==========================================================
; [공통 유틸리티 헬퍼]
; ==========================================================

; 툴팁 표시 (단일 타이머 재사용 -> 타이머 누적 방지)
; ms = 0 이면 자동 숨김 없이 계속 표시 (진행 상황 안내용)
; -> 이전에 예약된 숨김 타이머를 반드시 취소해 진행 툴팁이 도중에 사라지지 않도록 함
Tip(msg, ms := 2000, logMsg := "") {
    ToolTip(msg)
    SetTimer(HideTip, (ms > 0) ? -ms : 0)
    ; 진행/경고 문구는 실행 로그에도 기록 (고객명이 포함되는 완료 문구 ✅ 는 제외)
    ;  - logMsg를 주면 화면 문구 대신 그 문구를 기록 (엑셀 셀 등 임의 문구가 섞인 툴팁의 개인정보 보호용)
    if (logMsg != "")
        Log("TIP  " logMsg)
    else if (SubStr(msg, 1, 1) != "✅")
        Log("TIP  " msg)
}
HideTip() => ToolTip()

; ==========================================================
; [조건 대기] 고정 Sleep 대신 화면 조건이 만족되는 즉시 다음 단계로 진행
;  - fn()이 참 값(0 / "" 아님)을 돌려줄 때까지 intervalMs 간격으로 확인, 최대 timeoutMs
;  - 반환: fn()이 돌려준 참 값 / 시간 초과 또는 매크로 중지(IsMacroRunning=false) 시 0
;  - fn 안에서 바깥 변수에 스캔 결과를 담아두면(클로저) 대기 후에도 그 결과를 그대로 사용 가능
; ==========================================================
WaitUntil(fn, timeoutMs, intervalMs := 50) {
    global IsMacroRunning
    start := A_TickCount
    Loop {
        if (!IsMacroRunning)
            return 0
        if (r := fn())
            return r
        if ((A_TickCount - start) >= timeoutMs)
            return 0
        Sleep(intervalMs)
    }
}

; ==========================================================
; [매크로 실행 상태 관리] 시작 가능 여부 확인 / 시작 / 종료를 한 곳에서 처리
;  - 실행 플래그(IsMacroRunning)는 이 함수들로만 켜고 끔 (비상 중지·전역 오류 처리 제외)
;  - 시작/종료와 소요시간을 실행 로그에 기록 (중단 사유는 직전 경고 툴팁 로그로 확인)
; ==========================================================
CanStartMacro(quiet := false) {
    global IsMacroRunning, IsConfirming
    if (IsMacroRunning || IsConfirming) {
        if (!quiet)
            Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
        return false
    }
    return true
}

BeginMacro(name) {
    global IsMacroRunning, MacroName, MacroStartTick
    IsMacroRunning := true
    MacroName      := name
    MacroStartTick := A_TickCount
    Log("RUN  [" name "] 시작")
}

EndMacro() {
    global IsMacroRunning, MacroName, MacroStartTick
    if (IsMacroRunning && MacroName != "")
        Log("RUN  [" MacroName "] 종료 (" (A_TickCount - MacroStartTick) "ms)")
    IsMacroRunning := false
    MacroName      := ""
}

; ==========================================================
; [단계별 실행 로그] 실환경 오동작 원인 파악용 (어느 단계에서 무엇을 찾았고 얼마나 걸렸는지)
;  - 개인정보 보호: 7자리 이상 숫자(전화번호/계약번호)는 가운데를 *** 로 가림, 고객명은 기록하지 않음
; ==========================================================
Log(msg) {
    global LogEnabled, LogDir
    if (!LogEnabled)
        return
    try {
        if !DirExist(LogDir)
            DirCreate(LogDir)
        line := FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / "))
        FileAppend(line "`n", LogDir "\auto_" FormatTime(, "yyyyMMdd") ".log", "UTF-8")
    }
}

; 전화번호/계약번호 가림
;  - 하이픈·점·공백으로 구분된 전화번호: 010-1234-5678 -> 010-****-5678
;  - 7자리 이상 연속 숫자: 01092858012 -> 010***12
MaskDigits(s) {
    s := RegExReplace(s, "(?<!\d)(0\d{1,2})[-. ]\d{3,4}[-. ](\d{4})(?!\d)", "$1-****-$2")
    return RegExReplace(s, "(?<!\d)(\d{3})\d{2,}(\d{2})(?!\d)", "$1***$2")
}

; 보관 기간이 지난 로그 파일 정리
CleanupOldLogs(keepDays := 14) {
    global LogDir
    if !DirExist(LogDir)
        return
    limit := DateAdd(A_Now, -keepDays, "Days")
    Loop Files LogDir "\auto_*.log" {
        if (A_LoopFileTimeModified < limit)
            try FileDelete(A_LoopFileFullPath)
    }
}

; 물리 보조키(Alt/Ctrl/Shift) 및 F1~F11 실행키 간섭 100% 해제 (손을 떼는 순간 0ms 즉시 통과)
ReleaseModifiers(waitMs := 50) {
    Loop 11 {
        fk := "F" A_Index
        if GetKeyState(fk, "P")
            KeyWait(fk, "T0.3")
    }
    if GetKeyState("Alt", "P")
        KeyWait("Alt", "T0.5")
    if GetKeyState("Control", "P")
        KeyWait("Control", "T0.3")
    if GetKeyState("Shift", "P")
        KeyWait("Shift", "T0.3")

    ; 실제로 눌려있는 보조키만 해제하며, Alt 해제 시 반드시 vkE8 마스크를 붙여 메모장 메뉴바(Alt 모드) 활성화 원천 차단
    if GetKeyState("Alt") || GetKeyState("Alt", "P")
        SendEvent("{Blind}{vkE8}{Alt up}")
    if GetKeyState("Control") || GetKeyState("Control", "P")
        SendEvent("{Blind}{Ctrl up}")
    if GetKeyState("Shift") || GetKeyState("Shift", "P")
        SendEvent("{Blind}{Shift up}")
    Sleep(waitMs)
}

; 선택 영역 복사 (1차 실패 시 물리 키 방식으로 1회 재시도, 안정적 타임아웃)
CopySelection(timeout := 0.4) {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(timeout) {
        Send("{Ctrl down}c{Ctrl up}")
        if !ClipWait(0.2)
            return ""
    }
    return Trim(A_Clipboard, " `t`r`n")
}

; ==========================================================
; [클립보드 무손실 안전 복원 함수]
; 브라우저/에디터의 클립보드 핸들 점유 및 보안 모니터링 잠금 지연을 완벽 극복하는 10회 재시도 알고리즘
; 1차: ClipboardAll 바이너리(서식/이미지/객체) 무손실 복원
; 2차: 순수 텍스트 백업 복원 (바이너리 실패 또는 텍스트 전용)
; ==========================================================
SafeRestoreClipboard(clipAll, clipText) {
    ; 케이스 1: 작업 전 원래 클립보드가 비어있었던 경우 -> 원래대로 비움 복원
    if ((!IsObject(clipAll) || clipAll.Size == 0) && clipText == "") {
        Loop 5 {
            try {
                A_Clipboard := ""
                return true
            } catch {
                Sleep(40)
            }
        }
        return false
    }

    ; 케이스 2: 1차 무손실 바이너리(서식/이미지/객체) 복원 시도 (최대 10회 재시도)
    if (IsObject(clipAll) && clipAll.Size > 0) {
        Loop 10 {
            try {
                A_Clipboard := clipAll
                return true
            } catch {
                Sleep(50)
            }
        }
    }

    ; 케이스 3: 2차 순수 텍스트 백업 복원 시도 (바이너리 실패 또는 일반 텍스트, 최대 10회 재시도)
    if (clipText != "") {
        Loop 10 {
            try {
                A_Clipboard := clipText
                return true
            } catch {
                Sleep(50)
            }
        }
    }

    return false
}

; [Alt+1 클립보드 백업 1회성 복원] 복원 후 백업을 즉시 비워, 이후 다른 매크로(Esc 등)에서 과거 백업이 재복원되는 사고 방지
;  - 텍스트 백업 우선 / 텍스트가 없던 클립보드(이미지 등)는 바이너리 백업(Step3ClipBakAll)으로 복원
RestoreStep3Clipboard() {
    global Step3ClipBak, Step3ClipBakAll
    if (Step3ClipBak != "")
        SafeRestoreClipboard("", Step3ClipBak)
    else if (IsObject(Step3ClipBakAll) && Step3ClipBakAll.Size > 0)
        SafeRestoreClipboard(Step3ClipBakAll, "")
    Step3ClipBak := ""
    Step3ClipBakAll := ""
}

; ==========================================================
; [계약번호 유효성 검사] 모든 추출 단계(셀/클립보드/업무.txt) 공통 기준
; 형식 패턴(ContractNoPattern) 충족 + 더미 번호 아님 + 현재 인입 전화번호 아님
; ==========================================================
IsValidContractNo(no) {
    global ContractNoPattern, DummyContractNo, CurrentPhoneNumber
    no := Trim(no)
    return (no != "" && no != DummyContractNo && no != CurrentPhoneNumber && RegExMatch(no, ContractNoPattern))
}

; ==========================================================
; [업무.txt 실시간 본문 읽기]
; Alt+` 기록은 메모장에 붙여넣기만 하고 저장하지 않으므로, 열려 있는 메모장 창의 실제 내용을 우선 읽고
; 실패 시에만 디스크 파일로 폴백 (저장 안 된 최신 기록 누락 방지)
; ==========================================================
GetWorkNotepadHwnd() {
    global WorkFileName, WorkFileNameNoExt
    ; 제목이 정확히 "업무.txt - 메모장" / "업무 - 메모장" (미저장 시 앞에 * 또는 ●) 형태인 창만 인정
    ; -> 다른 메모장 문서(또는 Win11 메모장의 다른 탭)에 고객 정보가 붙여넣어지는 사고 방지 (없으면 호출부에서 업무.txt를 새로 엶)
    titleRx := "^[*●]?\s*(?:\Q" WorkFileName "\E|\Q" WorkFileNameNoExt "\E)\s+-\s+(?:Windows\s+)?(?:메모장|Notepad)$"
    for hwnd in WinGetList("ahk_exe notepad.exe") {
        try {
            if RegExMatch(WinGetTitle("ahk_id " hwnd), titleRx)
                return hwnd
        }
    }
    return 0
}

GetWorkText() {
    global WorkFilePath
    if (hwnd := GetWorkNotepadHwnd()) {
        for ctrl in ["RichEditD2DPT1", "Edit1"] {   ; Win11 신형 메모장 / 구형 메모장
            try {
                t := ControlGetText(ctrl, "ahk_id " hwnd)
                if (t != "")
                    return t
            }
        }
    }
    try return FileRead(WorkFilePath, "UTF-8")
    return ""
}

; ==========================================================
; [업무.txt 현재 고객 블록 추출]
; 현재 인입번호 줄부터 다음 고객 인입번호 줄 직전까지만 반환 -> 직전 고객 계약번호 오입력 원천 차단
; 현재 인입번호가 업무.txt에 없으면 안전을 위해 빈 문자열 반환
; ==========================================================
ExtractCurrentWorkBlock(text, phone) {
    if (text == "" || phone == "")
        return ""
    if !(startPos := InStr(text, phone))
        return ""
    nl := InStr(text, "`n", , startPos)
    if (!nl)
        return SubStr(text, startPos)
    ; 다음 고객 줄: 0으로 시작하는 9~11자리 전화번호로 시작하는 줄
    if RegExMatch(text, "m)^0\d{8,10}(?=\s|$)", &mNext, nl + 1)
        return SubStr(text, startPos, mNext.Pos - startPos)
    return SubStr(text, startPos)
}

; 창 활성화 (최소화 자동 복원 + 대기 포함)
ActivateWin(hwnd, timeout := 1.5) {
    if (!hwnd || !WinExist("ahk_id " hwnd))
        return false
    if WinActive("ahk_id " hwnd)
        return true
    ; WinExist 확인 직후 창이 닫히면 TargetError가 발생하므로 try로 감쌈 (매크로 실행 플래그 고착 방지)
    try {
        if (WinGetMinMax("ahk_id " hwnd) == -1)
            WinRestore("ahk_id " hwnd)
        WinActivate("ahk_id " hwnd)
        return WinWaitActive("ahk_id " hwnd, , timeout) ? true : false
    }
    return false
}

; 전담 크롬 창의 화면 영역 반환 (실패 시 전체 화면)
GetWinRect(hwnd) {
    if (hwnd && WinExist("ahk_id " hwnd)) {
        try {
            WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
            if (ww > 400 && wh > 300)
                return [wx, wy, wx + ww, wy + wh]
        }
    }
    return [0, 0, A_ScreenWidth, A_ScreenHeight]
}

; ==========================================================
; [세일즈포스 LWC 전용 무결점 초강력 정밀 클릭 함수 (Ultra-Robust SafeClick)]
; 1) 하드웨어 OS 커서 및 AHK 커서 동시 순간 이동 (DllCall SetCursorPos + MouseMove)
; 2) Hover 50ms 대기로 브라우저/LWC 가상 DOM의 MouseOver/Focus 이벤트 100% 트리거
; 3) 클릭 순간(Down~Up) 미세 마우스 잠금(BlockInput)으로 사용자 마우스 흔들림에 의한 드래그 변질/좌표 이탈 원천 차단
; 4) Click(x, y, "down") 좌표 명시적 누름 + 85ms 깊은 물리 홀드 유지 + Click(x, y, "up")
; 5) 마우스 잠금 즉시 해제 및 컴포넌트 렌더링 안착 대기 (postWait)
; ==========================================================
SafeClick(x, y, holdMs := 85, postWait := 120) {
    global IsMacroRunning
    if (!IsMacroRunning || (x == 0 && y == 0))   ; 매크로 중단 또는 좌표 미확보(탐색 실패) 시 즉시 탈출
        return false

    ; 1) 하드웨어 커서 및 AHK 마우스 동시 정밀 이동 (오차 0px 보장)
    DllCall("SetCursorPos", "int", x, "int", y)
    MouseMove(x, y, 0)
    Sleep(50)               ; 2) 브라우저 LWC 컴포넌트에 pointerenter/mouseover 상태 확실히 전달

    if (!IsMacroRunning)
        return false

    actualHold := Max(holdMs, 85) ; 최소 85ms 이상 깊은 누름 보장 (LWC 클릭 씹힘 0% 방어)

    ; 3) 클릭 구간(약 0.08초) 동안 사용자 손 떨림/마우스 이동에 의한 드래그 변질 방지
    try BlockInput("MouseMove")
    try {
        Click(x, y, "down") ; 4) 명시적 목표 좌표(x, y)에 마우스 버튼 누름
        Sleep(actualHold)   ; 5) 깊은 물리 누름 유지
        Click(x, y, "up")   ; 6) 명시적 목표 좌표(x, y)에 마우스 버튼 뗌
    } finally {
        try BlockInput("MouseMoveOff") ; 마우스 제어권 즉각 복귀 (사용자 마우스 이동 보장)
    }

    Sleep(postWait)         ; 7) 컴포넌트 렌더링 안정화 대기
    return true
}


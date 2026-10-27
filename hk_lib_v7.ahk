#Requires AutoHotkey v2.0
; ==========================================================
; [HK 라이브러리] 원본 hk_lib_v7.ahk -> 배포본 배포\HK_lib.ahk -> 업무 PC HK_lib.ahk  (v7 2026-10-24, design_split 4장·6-1 + design_review B11)
;  - 잘 안 바뀌는 것만 둠: 툴팁·조건 대기·작업 시작/끝·전역 오류·실행 로그·오류 파일·멈춤 도우미·키/클립보드·붙여넣기 확인·커서 확인
;    ·창/파일/글자 도구·상담 창/소프트폰 창 찾기·SafeClick·화면 읽기 엔진(UIAHelper)·설정 파일 틀(ConfigFile)
;  - 화면 요소 이름·실측 위치·업무 규칙·흐름·팝업·HUD·단축키는 실행 파일(HK.ahk)에 둠
;  - 혼자 실행하지 않음: 실행 파일이 맨 위에서 #Include로 불러옴 (이 파일 맨 위 코드는 그 #Include 줄 자리에서 실행됨)
;  - Ctrl+F: '## [라이브러리 L' 로 구역 이동 (L1 툴팁·대기·작업 / L2 로그·오류 파일·멈춤 / L3 키·클립보드·붙여넣기·커서 / L4 창·파일·글자
;    / L5 SafeClick / L6 화면 읽기 엔진 / L7 설정 파일 틀) - 실행 파일은 '## [파트'
;  - [약속] 이 파일이 실행 파일에 기대는 이름 - 실행 파일에 꼭 있어야 함 (이름·인자를 바꾸면 이 목록과 실행 파일을 함께 고침)
;     · ScriptVersion (전역)                     : 실행 파일이 #Include 위에서 정함 - 실행 로그 파일 이름·오류 파일 이름·오류 파일 머리
;     · EmergencyStopMacro(cause)                 : 클릭 실패·포커스 잃음 멈춤(StopMacro reload) 뒤 정리·새로고침 (감시·팝업 끄기는 실행 파일만 앎)
;     · LoadOptions()                             : BeginMacro가 작업을 시작할 때 [옵션] 다시 읽기
;     · ConfigNotice.AddWarnings(label, warnings) : ConfigFile.Load의 설정 형식 경고 확인창
;  - [약속] 실행 파일이 값을 넣는 이 파일의 전역 (실행 파일 함수 안에서 'global 이름'으로 선언하고 값만 바꿈 - 초기값은 여기서만):
;     LogEnabled(시작·ApplyOptions) · WaitScale·StepLogOn(ApplyOptions) · IsConfirming(F2 확인창·설정 확인창 등) · BgStopNote(F1·F2·F3)
;     · TargetChromeHwnd·SoftphoneChromeHwnd(창 등록·LoadSessionState) · LastPasteTick(EmergencyStopMacro가 읽고 비움)
;     · IsMacroRunning·MacroName(EmergencyStopMacro·흐름이 읽음 - 켜고 끄기는 BeginMacro·EndMacro·전역 오류·비상 중지만)
;     · StopFactsFn(시작 코드 - 오류 파일 '결정 읽기' 장의 흐름 해석 줄 함수, 2026-10-26 / 없으면 0 그대로 = 라이브러리 줄만)
;  - 이 파일의 함수·클래스와 같은 이름을 실행 파일에 다시 만들지 않음 (불러오기 오류)
;    / 아래 전역에 실행 파일에서 'global 이름 := 값'을 다시 쓰지 않음 (오류 없이 나중 값이 조용히 이김 - 개발 PC 시험 2026-10-23 t12)
;  - 단축키·#HotIf·타이머 시작 코드를 두지 않음 (맨 위 실행 코드는 판·인코딩 점검·전역 초기값·GroupAdd뿐)
; ==========================================================
global HKLibVersion := "7.4.0"   ; 이 라이브러리의 판 - 이 파일을 고치면 올리고, 실행 파일 HKLibWant도 같은 값으로 올림 (오류 파일 머리·시작 로그·시작 툴팁에 찍힘)

; ---------- [파일 인코딩 점검] c4 두기 - 이 파일도 따로 점검 (두 파일은 따로 저장되므로 - 원자료 notes base) ----------
;  - ANSI로 저장하면 한글이 깨져 화면 요소 이름 비교가 모두 실패 -> 원인을 알리고 끝냄 (실행 파일의 판 확인보다 먼저 돎)
;  - 안내 문구는 깨지지 않게 ASCII로 (KStr - 이 파일 L1, 불러올 때 이미 만들어짐) / 파일 이름은 A_LineFile(= 이 파일)에서
;  - 개발 PC 시험(2026-10-23 t14): CP949로 저장한 시험 라이브러리에서 이 점검이 걸려 끝나는 것을 확인
if (Ord("한") != 0xD55C) {
    SplitPath(A_LineFile, &hkLibFile)
    MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"   ; '파일 인코딩 오류'
        . hkLibFile "`n"
        . "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
    ExitApp()
}

; ---------- [라이브러리 전역] 라이브러리 함수가 쓰는 값 - 초기값은 여기서만 (실행 파일은 함수 안 'global 이름'으로 값만 바꿈) ----------
; [단계별 실행 로그] logs\auto_YYYYMMDD_v버전.log (보관 일수는 실행 파일 LogKeepDays -> CleanupOldLogs 인자 / hud_config.ini [Debug] Log=0·[옵션] 로그 = 끄기로 끔)
;  - 파일 이름에 버전(ScriptVersion)을 넣음 (2026-10-22 사용자 요청 - 버전별로 로그를 나눠 어느 판의 기록인지 바로 보이게)
global LogDir              := A_ScriptDir "\logs"   ; A_ScriptDir = 실행 파일 폴더 (#Include한 파일 안에서도 같음)
global LogEnabled          := true                   ; 실행 파일 시작 코드·ApplyOptions가 hud_config.ini [Debug] Log / [옵션] '로그' 값으로 바꿈
; 매크로 동작 실행 상태 플래그 (Esc 비상 중지용) - BeginMacro / EndMacro로만 켜고 끔 (전역 오류·비상 중지 제외)
global IsMacroRunning      := false
global MacroName           := ""                     ; 실행 중 매크로 이름 (로그·오류 파일용)
global MacroStartTick      := 0                      ; 실행 시작 시각 (소요시간 로그용)
global BgStopNote          := ""                     ; 멈출 때 안내·오류 파일에 덧붙일 '이미 끝난 일' (흐름이 넣음 - 예: F1 업무.txt 기록 끝남 / BeginMacro에서 지움)
; [멈춤 한 길] v7 (2026-10-23, 명세 2장 1 / design_review 2장 A·B1)
;  - v6의 '안내창 뒤 비상 중지의 원래 원인' 전역은 결정 c2로 지움 -> StopRecorded가 대신함
;    (안내창이 떠 있는 동안 Esc·F12로 EmergencyStopMacro가 먼저 불려도 StopRecorded가 참이면 기록을 다시 쓰지 않아 원래 이유가 남음)
global MacroStep           := ""                     ; 지금 단계 이름 (SetStep - 멈춤 기록·오류 파일의 '단계')
global RunLog              := []                     ; 이번 작업(BeginMacro부터)의 로그 줄 - 가린 뒤 그대로 (오류 파일에 씀, 최대 400줄)
global RunLogDrop          := 0                      ; 한도(400줄)를 넘어 앞에서 뺀 줄 수
global RunLogName          := ""                     ; RunLog를 모은 작업 이름 (BeginMacro) - 작업 밖 기록이면 오류 파일에 '앞 작업 [이름]의 로그'로 표시 (점검 X6·A4·B1 2026-10-24)
global StopRecorded        := false                  ; 이번 작업에서 STOP·ERR 기록(오류 파일)을 했는지 (BeginMacro에서 false - WARN은 켜지 않음)
global StopRecordedFor     := ""                     ; 그 기록을 한 작업 이름 (실행 중 작업 또는 run 이름) - 같은 이름일 때만 두 번째 파일을 안 씀 (점검 A4 2026-10-24)
global LastStopFile        := ""                     ; 마지막으로 쓴 오류 파일 이름 (비상 중지 뒤 새로 시작한 툴팁·전역 오류 안내에 '(로그 확인)'을 붙일지 - 7.4.0부터 이름은 화면에 안 냄)
; F2 계약번호 확인창(MsgBox)·설정 안내 확인창 표시 중 플래그 (매크로 실행 상태는 유지한 채 Esc만 확인창 취소로 통과 - CanStartMacro·전역 오류가 봄)
global IsConfirming        := false
global LastPasteTick       := 0                      ; 마지막 붙여넣기(^v)를 보낸 시각 - ^v 직후 비상 중지면 크롬·메모장이 클립보드를 읽을 때까지 복원을 잠시 미룸 (w23)
global TipSeq              := 0                      ; Tip을 띄울 때마다 +1 (3차 점검 T1 2026-10-24 - 실행 파일 F1이 '내 안내 뒤 다른 안내가 떴는지' 비교용, v6 LastTip 비교 대신)
global TargetChromeHwnd    := 0                      ; 전담 상담 세일즈포스 크롬 창 고정 ID (Lock-on - 실행 파일 창 등록·LoadSessionState가 넣음)
global SoftphoneChromeHwnd := 0                      ; 소프트폰(LGE 서비스 Softphone) 전용 크롬 창 고정 ID (같음)
global WaitScale           := 1.0                    ; [옵션] 대기배율 (0.5~3.0) - 화면 준비를 기다리는 조건 대기 한도에 곱함 (호출부가 WaitMs로 / 실행 파일 ApplyOptions가 넣음)
; [단계 통과 기록] 사용자 요청 (2026-10-24 - 점검 모드 ② '서브 로직이 필요한 곳 가리기'): 작업 중 WaitUntil이 끝날 때 'WAIT' 한 줄 (WaitUntil 설명)
;  - 결정 c10(흩어진 측정 로그 빼기)과 다른 점: 공통 대기 한 곳에서만, 서브 로직 판단용으로 사용자가 정함 / [옵션] '단계기록' (실행 파일 ApplyOptions가 넣음)
global StepLogOn           := true                   ; [옵션] 단계기록 (켜기 = true 기본 / 끄기 = false)
; [결정 읽기 훅] 2026-10-26 (사용자 결정: 모든 멈춤 오류 파일에 '멈추기로 판단할 때 본 화면'의 요약 - 자동 동작은 바꾸지 않음)
;  - 실행 파일이 시작 때 넣는 함수 (인자 없음 -> 줄 배열 또는 글 한 줄) / 0이면 라이브러리 줄(마지막 화면 읽기)만 (ErrDecisionLines)
;  - 라이브러리는 실행 파일 이름을 직접 부르지 않음 (이 전역만 봄 - 라이브러리 단독 스텁 검사 유지)
global StopFactsFn         := 0

; 허용 브라우저(크롬) 창 조건 "ahk_group SfBrowser" - 창 찾기(GetTargetChromeHwnd·GetSoftphoneChromeHwnd)와 실행 파일 창 등록이 씀 (IsBrowserExe와 같은 기준)
GroupAdd("SfBrowser", "ahk_exe chrome.exe")

; ##########################################################
; ## [라이브러리 L1] 툴팁 · 조건 대기 · 작업 시작/끝 · 전역 오류
; ##########################################################

; 툴팁 표시 (단일 타이머 재사용 -> 타이머 누적 방지)
; ms = 0 이면 자동 숨김 없이 계속 표시 (진행 상황 안내용)
; -> 이전에 예약된 숨김 타이머를 반드시 취소해 진행 툴팁이 도중에 사라지지 않도록 함
;  - v7 (2026-10-23, 결정 c11 빼기): 툴팁 문구를 실행 로그에 남기던 'TIP' 줄과 셋째 인자(로그 문구)를 없앰
;    -> 멈춘 이유는 멈춤 도우미(StopMacro)가 로그 한 줄·오류 파일로 남김 / 완료·진행 안내는 화면에만
Tip(msg, ms := 2000) {
    global TipSeq
    TipSeq += 1   ; 툴팁 순번 (3차 점검 T1 - 모양·동작은 그대로, 순번만 셈)
    ToolTip(msg)
    SetTimer(HideTip, (ms > 0) ? -ms : 0)
}

HideTip() => ToolTip()

; 4자리 16진수 글자 코드 묶음 -> 글자 (파일 인코딩이 깨져 한글 문자열을 쓸 수 없을 때의 안내용, 이 함수는 ASCII만 사용)
KStr(hex) {
    s := ""
    Loop StrLen(hex) // 4
        s .= Chr(Integer("0x" SubStr(hex, A_Index * 4 - 3, 4)))
    return s
}

; ==========================================================
; [조건 대기] 고정 Sleep 대신 화면 조건이 만족되는 즉시 다음 단계로 진행
;  - fn()이 참 값(0 / "" 아님)을 돌려줄 때까지 반복 확인, 최대 timeoutMs
;  - 시간(timeoutMs)과 횟수(minTries)를 둘 다 채운 뒤에만 포기 (스캔이 느려져 1~2회 만에 끝나는 것 방지, F1 화면 갱신 대기와 같은 기준)
;  - 확인 사이 휴식: intervalMs 이상, 확인(스캔)이 길면 그 1/3(최대 200ms)만큼 -> 화면을 그리는 동안 크롬 접근성 점유를 줄임
;  - 한도는 넉넉하게 잡음 (조건이 맞는 즉시 진행하므로 평소 속도는 같고, 느린 날에만 더 기다림)
;  - 반환: fn()이 돌려준 참 값 / 시간 초과 또는 매크로 중지(IsMacroRunning=false) 시 0
;  - fn 안에서 바깥 변수에 스캔 결과를 담아두면(클로저) 대기 후에도 그 결과를 그대로 사용 가능
;  - [단계 통과 기록] 사용자 요청 (2026-10-24, 점검 모드 ②): 작업 실행 중(IsMacroRunning)이고 한도가 300ms 이상인 대기만, 끝날 때 실행 로그 한 줄
;    'WAIT [작업] 단계 @줄 | 통과 Nms / 한도 Mms' 또는 'WAIT [작업] 단계 @줄 | 시간 초과 Mms' (한도는 호출부가 대기배율을 곱한 값 / 단계 = MacroStep 고정 낱말 / @줄 = 대기를 부른 줄, 라이브러리면 @lib줄 - 점검 T3)
;    · 작업 밖(감시 타이머 - 실행 중 표시가 꺼져 있음)의 대기와 중지로 끝난 대기는 적지 않음 / [옵션] 단계기록 = 끄기면 적지 않음 (StepLogOn)
;    · IsSet: 이 함수만 떼어 쓰는 흉내 시험에 StepLogOn이 없어도 오류 없이 '안 적음'
;    · 3차 점검 T3: 줄에 대기를 부른 원본 줄 번호 '@줄'(라이브러리면 '@lib줄')을 붙임 - StepWaitLog
;    · 3차 점검 T4 stepLog: true = 적음(기본) / false = 안 적음(WaitStableRect처럼 부른 쪽이 최종 결과로 한 줄) / "보완" = 결과를 안 써도 되는 대기
;      ('보완'은 한도에 닿아도 '시간 초과'가 아니라 '보완 대기 끝'으로 - 예: F1 인입번호 읽기 뒤 고객명·ARS 보완 3초)
; ==========================================================
WaitUntil(fn, timeoutMs, intervalMs := 50, minTries := 3, stepLog := true) {
    global IsMacroRunning, StepLogOn
    start := A_TickCount
    logIt := (stepLog && IsSet(StepLogOn) && StepLogOn && IsMacroRunning && timeoutMs >= 300)
    Loop {
        if (!IsMacroRunning)
            return 0
        t0 := A_TickCount
        if (r := fn()) {
            if (logIt)
                StepWaitLog("통과 " (A_TickCount - start) "ms / 한도 " timeoutMs "ms" ((stepLog == "보완") ? " (보완)" : ""))
            return r
        }
        if ((A_TickCount - start) >= timeoutMs && A_Index >= minTries) {
            if (logIt)
                StepWaitLog((stepLog == "보완") ? "보완 대기 끝 " timeoutMs "ms (결과를 안 써도 되는 대기 - 시간 초과 아님)" : "시간 초과 " timeoutMs "ms")
            return 0
        }
        Sleep(Max(intervalMs, Min(200, (A_TickCount - t0) // 3)))
    }
}

; 단계 통과 기록 한 줄 (WaitUntil 설명) - 'WAIT [작업] 단계 @줄 | 결과' (작업·단계 이름은 고정 낱말 - Log가 MaskDigits / '@줄 | 결과'는 고정 숫자라 rawTail로 가리지 않음)
;  - 3차 점검 T3 (2026-10-24): F3처럼 단계 이름을 안 넣는 흐름·한 단계 안 여러 대기(F1 CSMS 11곳)도 가리게 대기를 부른 원본 줄 번호를 붙임
;    · 줄 번호 = 호출 스택(Error().Stack '파일 (줄) : [함수] …')에서 이 함수·WaitUntil·WaitFocus·WaitStableRect가 아닌 첫 줄 (WaitOrStop은 ENG-7로 뺌)
;    · 라이브러리 파일 줄이면 '@lib줄' / 업무 PC 줄 번호는 배포본 기준 -> 개발 PC 배포본_만들기.ps1 -Line N (-Lib)으로 원본 줄 (코드 글은 읽지 않음)
StepWaitLog(res) {
    global MacroName, MacroStep
    at := ""
    try {
        for ln in StrSplit(Error("").Stack, "`n", "`r") {
            if !RegExMatch(ln, "^(.*) \((\d+)\) : \[([^\]]*)\]", &mm)
                continue
            if (mm[3] ~= "^(StepWaitLog|WaitUntil|WaitFocus|WaitStableRect)$")
                continue
            at := " @" ((mm[1] = A_LineFile) ? "lib" : "") mm[2]
            break
        }
    }
    try Log("WAIT [" MacroName "] " ((MacroStep != "") ? MacroStep : "-"), at " | " res)
}

; ==========================================================
; [위치 안정 대기] 서랍 열림·드롭다운 펼침 애니메이션이 끝나 대상이 '움직임을 멈춘 뒤' 좌표 사용 (고정 안착 대기 뒤 좌표 클릭 대신)
;  - scanFn(): 화면을 스캔해 대상 요소 rect({x, y, w, h, cx, cy}) 또는 0 반환
;  - 연속 두 번 스캔한 대상의 위치·크기가 tolPx(2px) 이내로 같으면 그 rect 반환 (평소 스캔 2회, 약 0.2~0.3초)
;  - 대상이 사라졌다 다시 보이면 처음부터 다시 비교 / 시간 초과·매크로 중지 시 0 (호출부에서 안내 후 중단)
;  - seen: 대상을 한 번이라도 찾았는지 ('못 찾음'과 '위치가 계속 바뀜' 안내 구분용)
; ==========================================================
WaitStableRect(scanFn, timeoutMs, &seen := false, tolPx := 2) {
    global IsMacroRunning, StepLogOn
    prev := 0, found := false, start := A_TickCount
    IsStable() {
        rc := scanFn()
        if !IsObject(rc) {
            prev := 0
            return 0
        }
        found := true
        same := (IsObject(prev) && Abs(rc.x - prev.x) <= tolPx && Abs(rc.y - prev.y) <= tolPx
                && Abs(rc.w - prev.w) <= tolPx && Abs(rc.h - prev.h) <= tolPx)
        prev := rc
        return same ? rc : 0
    }
    r := WaitUntil(IsStable, timeoutMs, 60, 2, false)   ; 스캔 사이 최소 60ms (두 번의 위치 확인이 너무 붙지 않도록) / 단계 기록은 아래 확인 스캔까지 본 결과로 한 줄 (3차 점검 T4)
    late := false
    ; 한도에 닿은 마지막 스캔에서 대상을 (처음 / 움직인 뒤 다시) 찾았으면 비교할 확인 스캔 1회 더
    ;  (스캔이 느린 날 '이미 멈춘 대상'을 '움직임을 멈추지 않음'으로 보고 중단하는 것 방지 - 한도 + 스캔 1회로 끝)
    if (!r && IsObject(prev) && IsMacroRunning) {
        Sleep(60)
        r := IsStable(), late := r ? true : false
    }
    seen := found   ; (v7: '위치가 멈추지 않음' 측정 로그 줄은 뺌 - 결정 c10·c12, 멈추면 호출부가 기록)
    if (IsSet(StepLogOn) && StepLogOn && IsMacroRunning && timeoutMs >= 300)   ; 단계 통과 기록 (WaitUntil과 같은 조건 - 한도 뒤 확인 스캔으로 통과해도 '통과')
        StepWaitLog(r ? "통과 " (A_TickCount - start) "ms / 한도 " timeoutMs "ms" (late ? " (한도 뒤 확인 스캔)" : "") : "시간 초과 " timeoutMs "ms")
    return r
}

; ==========================================================
; [대기배율] [옵션] 대기배율(WaitScale)을 곱한 한도 (ms)
;  - 곱하는 곳은 호출부가 정함 (design_review B6): 화면 준비를 기다리는 조건 대기 한도만 'WaitUntil(…, WaitMs(3000))'처럼
;  - 곱하지 않음: 감시 주기·짧은 쉼(Sleep·postWait)·사람 입력 기다림·추천대기초·재확인초·클립보드 잠금 재시도·보호 대기
;  - WaitUntil은 곱하지 않음 (두 번 곱하지 않게 - v6 그대로)
; ==========================================================
WaitMs(ms) {
    global WaitScale
    return Round(ms * WaitScale)
}

; ==========================================================
; [멈춤 한 길] v7 (2026-10-23, 명세 2장 1 / design_review 2장 A·B1·B3) - 모든 멈춤이 같은 순서로 끝남
;   1. 로그 한 줄   STOP [작업] | 단계 | 이유 | 이미 끝난 일 | 기록 오류_….log
;   2. 오류 파일    logs\오류_YYYYMMDD_HHMMSS_v버전.log (같은 초에 둘이면 _2) - EndMacro 전 (작업 이름·로그 모음이 남아 있을 때)
;   3. 흐름 정리    opt.cleanup (흐름이 넘긴 함수 - 클립보드 되돌리기 등. 멈춤 도우미는 클립보드를 직접 만지지 않음)
;   4. 실행 결과    EndMacro("중단 - 이유")
;   5. 안내         툴팁(기본) 또는 안내창(box)
;   (reload 멈춤 = SafeClick 실패·포커스 잃음: 1·2 -> 안내창 -> EmergencyStopMacro(이유)가 클립보드·RUN 줄·새로고침)
;  - 이유·단계·이미 끝난 일은 코드에 적은 고정 문구만 (고객 이름·전화번호·계약번호·입력값 금지)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27 - '어차피 로그로 볼 것이니 짧게'):
;    · 툴팁은 늘 한 줄 '⚠️ [작업] 멈춤 (로그 확인)' (작업 = MacroShortName 짧은 이름) - 이유·할 일·오류 파일 이름은 로그·오류 파일에만
;      (7.4.0 점검: 결과가 '완료…'면 '✅ [작업] 완료 - 낱말 (로그 확인)' / 로그 끄기면 '(로그 확인)' 대신 ': 이유' 40자)
;    · 할 일(opt.todo)은 STOP 줄 뒤 'TODO [작업] 할 일' 한 줄 + 오류 파일 머리 '할 일:' 줄 (7.4.0 점검 - '로그 확인'을 보면 할 일까지 보이게)
;    · 안내창은 두 줄: '[작업] 이유' + 할 일 한 줄 (opt.todo / 없으면 이미 끝난 일)
;      / reload는 둘째 줄 = 이미 끝난 일(없으면 할 일), '확인 = 다시 시작'은 창 제목 끝 (7.4.0 점검)
;      - 오류 파일 이름 줄은 넣지 않음 / 할 일에는 고객 정보를 넣지 않음 (붙일 줄은 호출부가 클립보드에 두고 '클립보드에 있음')
;    · 예전 화면 안내 문구 opt.tip은 뺌 (호출부도 넘기지 않음)
;  - [옵션] 로그 = 끄기면 오류 파일도 쓰지 않음
; ==========================================================
OptGet(opt, k, d := "") => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d

; ==========================================================
; [매크로 실행 상태 관리] 시작 가능 여부 확인 / 시작 / 단계 / 종료를 한 곳에서 처리
;  - 실행 플래그(IsMacroRunning)는 이 함수들로만 켜고 끔 (비상 중지·전역 오류 처리 제외)
;  - 시작/종료와 소요시간을 실행 로그에 기록 / 중간에 멈춘 이유는 멈춤 도우미(StopMacro)가 'STOP' 줄·오류 파일로 남김
;  - [완료·중단 결과] 개선사항 5번 ② (2026-10-22 사용자 요청: 추천대로) - EndMacro(result)로 호출부가 결과를 직접 넘김
;    · "완료"             : 맡은 일을 끝까지 함
;    · "완료(…)"          : 끝까지 했지만 일부를 건너뛰었거나 확인하지 못함 (예: 완료(CSMS 조회 못 함) / 완료(보내기 누름 - 발송 확인 안 됨))
;    · "중단 - 사유"      : 도중에 멈춤 (남은 일은 직접) - 메모장에서 '중단'으로 검색하면 문제가 된 실행만 골라 볼 수 있음
;    · "넘김 - …"         : 다른 처리로 넘김 (예: F1 통화 감지 뒤 화면이 아직 직전 고객 -> 백그라운드 재확인)
;    · "" (결과를 안 넘김) : "종료"
;    - 사유 문구는 코드에 적은 고정 문구만 (고객 이름·전화번호·계약번호·입력값을 넣지 않음)
;  - v7 (2026-10-23, 결정 c10 빼기): RUN 줄의 '스캔 n회 합계'와 스캔 종류별 집계 줄을 뺌 -> 'RUN [이름] 결과 (소요)' 한 줄
; ==========================================================
CanStartMacro(quiet := false) {
    global IsMacroRunning, IsConfirming
    if (IsMacroRunning || IsConfirming) {
        if (!quiet)
            Tip("⏳ 다른 작업 진행 중 - 끝난 뒤 다시", 1500)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return false
    }
    return true
}

; [작업 짧은 이름] 7.4.0 툴팁 간소화 (사용자 2026-10-27) - 툴팁·안내창의 '[작업]' 자리에 쓰는 짧은 이름 표 (로그·오류 파일은 긴 이름 그대로)
;  - name: 작업 이름 (BeginMacro 이름 또는 StopMacro opt.run) - 앞부분이 표의 왼쪽 글과 같으면 오른쪽 짧은 이름
;  - 표에 없으면 첫 낱말 / 빈 이름(작업 밖)은 'HK'
MacroShortName(name) {
    static table := [["F1", "F1"], ["F2", "F2"], ["F3", "F3"], ["F4", "F4"], ["상담결과 추천", "추천"]
        , ["이력셋", "이력셋"], ["변수", "변수"], ["빈 변수", "변수"], ["점검", "점검"]]
    for pair in table
        if (SubStr(name, 1, StrLen(pair[1])) = pair[1])
            return pair[2]
    return (Trim(name) != "") ? StrSplit(Trim(name), " ")[1] : "HK"
}

; [작업 시작] keepRunLog = true: 앞 작업의 로그 모음을 이어 씀 (F2 2부 - 1부 기록이 2부 오류 파일에 남게 / '이미 끝난 일'은 새로)
;  - 단계·멈춤 기록 표시(StopRecorded)·'이미 끝난 일'(BgStopNote)은 작업마다 새로
;  - [옵션 다시 읽기] 개선사항 2-3 - 작업을 시작할 때마다 HK_설정.txt [옵션]이 바뀌었는지 확인 (실행 파일 약속 함수 LoadOptions)
;    (바뀌지 않았으면 파일 시각·크기만 보고 끝 - 0ms / 형식 경고 확인창은 작업이 끝난 뒤에 뜸)
;  - 점검 A4 (2026-10-24): 마지막 오류 파일 이름(LastStopFile)도 작업마다 새로 (이번 작업에서 파일을 못 쓴 채 Esc면 앞 작업 파일 이름을 안내하지 않게)
BeginMacro(name, keepRunLog := false) {
    global IsMacroRunning, MacroName, MacroStartTick, MacroStep, BgStopNote, StopRecorded, StopRecordedFor, RunLog, RunLogDrop, RunLogName, LastStopFile
    IsMacroRunning := true
    MacroName      := name
    MacroStartTick := A_TickCount
    MacroStep      := ""
    StopRecorded   := false, StopRecordedFor := ""
    BgStopNote     := ""
    LastStopFile   := ""
    RunLogName     := name
    if (!keepRunLog)
        RunLog := [], RunLogDrop := 0
    Log("RUN  [" name "] 시작")
    LoadOptions()
}

; [단계 이름] 멈춤 기록·오류 파일의 '단계' (메모리 모음에만 'STEP 이름' 한 줄 - 전체 로그 파일에는 쓰지 않음)
SetStep(name) {
    global MacroStep
    MacroStep := name
    RunLogOnly("STEP " name)
}

; 'RUN [이름] 결과 (소요)' 한 줄 - 실행 중일 때만 (실행 표시는 그대로 - 비상 중지가 새로고침 전에도 씀)
LogRunEnd(result := "") {
    global IsMacroRunning, MacroName, MacroStartTick
    if (IsMacroRunning && MacroName != "")
        try Log("RUN  [" MacroName "] " (result != "" ? result : "종료") " (" FmtMs(A_TickCount - MacroStartTick) ")")
}

; result: 완료·중단 결과 (위 [완료·중단 결과] 설명 참고)
;  - 이미 끝낸 뒤 다시 불리면(멈춤 도우미가 먼저 끝낸 뒤 흐름의 finally가 또 부르는 경로) 아무것도 기록하지 않음 -> 먼저 넘긴 결과가 남음
;  - v7: 미뤄 둔 세션 상태 기록은 여기서 하지 않음 (결정 c60 - 설정 담당 4단계에서 미루기 자체를 뺌)
;  - 점검 A4 (2026-10-24): 단계 이름·'이미 끝난 일'도 비움 -> 작업 밖에서 생긴 기록(타이머 오류 등)에 앞 작업의 단계·끝난 일이 지금 일처럼 찍히지 않게
;    (로그 모음 RunLog는 그대로 둠 - 작업 밖 기록이면 오류 파일이 '앞 작업 [이름]의 로그'로 표시, WriteErrorFile)
EndMacro(result := "") {
    global IsMacroRunning, MacroName, MacroStep, BgStopNote
    LogRunEnd(result)
    IsMacroRunning := false
    MacroName      := ""
    MacroStep      := ""
    BgStopNote     := ""
    LogRelease()   ; 7.4.0 (사용자 2026-10-27): 작업이 끝나면 로그 파일을 닫아 둠 - 메모장으로 열 수 있게 (결과 줄을 쓴 뒤)
}

; 경과 ms 표기: 1,000,000ms(약 16.7분) 이상이면 초 단위 (7자리 숫자는 Log의 MaskDigits가 전화번호처럼 가려 읽을 수 없게 됨)
;  - 예: 820 -> "820ms" / 1234567 -> "1235초" (계약번호 확인창이 오래 떠 있던 F2 1부 등)
FmtMs(ms) {
    return (ms >= 1000000) ? Round(ms / 1000) "초" : ms "ms"
}

; 오류 스택(thrown.Stack) 앞 maxLines줄에서 '[함수 이름] (줄 번호)'만 뽑아 " < "로 이음 (안쪽 함수부터) - 오류 파일 '호출 경로' 줄용
;  - AHK v2 스택 한 줄 형식(실측): '파일 경로 (줄) : [함수 이름] 코드 내용' / 맨 끝 '> 스레드 이름' 줄은 형식이 달라 건너뜀
;  - 파일 경로·코드 내용은 버림 (코드 줄에 값이 들어갈 수 있음) / 최상위 코드는 함수 이름이 비어 '[-]'
;  - 예: "[Inner] (10) < [K.M] (6) < [Outer] (13) < [-] (15)"
ErrStackBrief(stack, maxLines := 4) {
    out := ""
    for line in StrSplit(stack, "`n", "`r") {
        if (A_Index > maxLines)
            break
        if RegExMatch(line, "^.*?\((\d+)\) : \[([^\]]*)\]", &m)   ; 경로에 괄호가 있어도 첫 '(줄) : [' 에서 끊음
            out .= (out != "" ? " < " : "") "[" (m[2] != "" ? m[2] : "-") "] (" m[1] ")"
    }
    return out
}

; ==========================================================
; [전역 에러 트랩 안전장치] (등록은 실행 파일 맨 위 OnError(HandleGlobalError) - #Include보다 위)
; 예외 발생 시 진행 툴팁 정리, 실행 플래그 해제
; (try 밖에서 예외가 나도 IsMacroRunning이 true로 고착되어 모든 단축키가 "진행 중"으로 막히는 사고 방지)
;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 마우스 잠금 풀기 BlockInput("MouseMoveOff")를 뺌 - 두 파일 어디서도 마우스를 잠그지 않음, 실행 파일 쪽은 7.0.3에서 뺌)
;  - v7 (2026-10-23, 결정 c2 빼기 + 명세 2장 1 '멈춤 한 길'): 맥락 문구(작업·F2 단계·경과)를 ERR 줄에 붙이던 것을 빼고
;    오류 파일(StopRecord kind "ERR")에 작업·단계·이번 작업 로그·호출 경로를 남김 -> ERR 줄은 '오류: 메시지 | What | 파일 n줄'
;  - AHK는 이 함수를 흐름의 finally보다 먼저 부름 (개발 PC 시험 2026-10-23 core t10) -> 이때 작업 이름·로그 모음이 아직 남아 있음
;    (흐름의 finally는 그 뒤에 돌아 EndMacro·클립보드 복원이 두 번째 호출이 됨 - EndMacro는 아무것도 안 함)
;  - 계속 진행 가능한 오류(mode = "Return": 오류창에서 '계속' 선택 시 매크로가 이어서 실행됨)는 실행 표시를 그대로 둠 (v6 그대로)
;    (표시를 풀면 실행 중인 매크로의 SafeClick만 거부되고 뒤따르는 키 입력은 그대로 나가는 사고 위험)
;  - 호출 경로: thrown.Stack 앞 6줄에서 '[함수 이름] (줄 번호)'만 (ErrStackBrief - 파일 경로·코드 내용·Extra는 넣지 않음: 값이 들어갈 수 있음)
;  - 오류 객체가 아닌 객체(Message 등이 없음)를 던졌을 때 메시지 부분을 읽다 실패해 기록이 통째로 빠지지 않도록 따로 처리
;  - 반환 false: AHK 기본 오류 창은 그대로 (줄 번호 확인용)
; ==========================================================
HandleGlobalError(thrown, mode) {
    global IsMacroRunning, IsConfirming, MacroName, StopRecorded, LastStopFile
    ToolTip()
    msgPart := "", where := "", stk := ""
    if IsObject(thrown) {
        try {
            fn := ""
            try SplitPath(thrown.File, &fn)
            where := fn " " thrown.Line "줄"
            msgPart := thrown.Message " | " thrown.What
        } catch
            msgPart := "(오류 객체 아님: " Type(thrown) ")"
        if HasProp(thrown, "Stack")
            try stk := ErrStackBrief(thrown.Stack, 6)
    } else
        msgPart := String(thrown)
    file := ""
    who := "HK"
    try who := MacroShortName(MacroName)   ; 7.4.0 툴팁 간소화: 안내의 짧은 작업 이름 (아래 EndMacro가 이름을 지우기 전에)
    try file := StopRecord("오류: " msgPart ((where != "") ? " | " where : ""), { kind: "ERR", extra: ["오류 방식: " mode, "호출 경로: " ((stk != "") ? stk : "-")] })
    if (file == "" && StopRecorded)        ; 이번 작업에서 이미 기록한 파일 (기록이 있으면 안내)
        try file := LastStopFile
    if (mode != "Return") {
        try EndMacro("중단 - 오류" ((where != "") ? " (" where ")" : ""))
        IsMacroRunning := false            ; EndMacro가 실패해도 실행 표시는 반드시 끔 (v6 그대로)
        MacroName      := ""
        IsConfirming   := false
    }
    try LogRelease()                       ; 7.4.0 (사용자 2026-10-27): 오류 창이 떠 있는 동안에도 로그 파일을 메모장으로 열 수 있게 (계속 가능 오류면 다음 Log가 다시 엶)
    ; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '⚠️ [작업] 멈춤 (로그 확인)' - 오류 파일 이름은 로그·오류 파일에만 (예전 '(기록: 파일)' 8초)
    if (file != "")
        try Tip("⚠️ [" who "] " ((mode != "Return") ? "멈춤" : "오류") " (로그 확인)", 5000)
    return false
}

; ##########################################################
; ## [라이브러리 L2] 실행 로그 · 고객 정보 가림 · 오류 파일 · 멈춤 도우미
; ##########################################################

; ==========================================================
; [단계별 실행 로그] 실환경 오동작 원인 파악용 (어느 단계에서 무엇을 찾았고 얼마나 걸렸는지)
;  - 개인정보 보호: 7자리 이상 숫자(전화번호/계약번호)는 가운데를 *** 로 가림, 고객명은 기록하지 않음
;  - 작업 중에는 파일을 열어 둔 채 이어서 기록 (줄마다 열고 닫으면 보안 프로그램 검사로 느려질 수 있음 - 7.4.0부터 작업 밖은 아래처럼 닫음)
;  - 파일 이름: auto_날짜_v버전.log (버전별로 나눔 - 2026-10-22 사용자 요청 / 보관 기간 정리는 CleanupOldLogs)
;  - v7 (2026-10-23, 명세 2장 1): 작업 중(IsMacroRunning)에 쓴 줄은 메모리 모음(RunLog)에도 넣음 -> 멈추면 오류 파일에 그 작업의 로그를 그대로 씀
;    · rawTail: 가리지 않고 그대로 붙일 꼬리 (코드가 만든 오류 파일 이름만 - 이름 안 날짜 8자리가 MaskDigits에 가려지지 않게)
;  - 7.4.0 (사용자 2026-10-27): 작업 밖에서는 로그 파일을 닫아 둠 - 메모장으로 열 수 있게
;    (업무 PC: 열어 둔 채면 메모장이 '열 수 있는 권한이 없습니다' - 개발 PC 시험: 읽기 공유만 허용해 여는 프로그램이 막힘)
;    · 작업 중(IsMacroRunning)에는 지금처럼 열어 둔 채 씀 / 작업 밖 줄(감시 타이머·시작 로그 등)은 쓰고 바로 닫음
;    · 작업이 끝나면 EndMacro가 결과 줄 뒤에 닫음 (LogRelease) / 닫기 실패는 조용히 넘기고 다음 Log가 다시 엶
; ==========================================================
Log(msg, rawTail := "") {
    global LogEnabled, IsMacroRunning
    if (!LogEnabled)
        return
    line := FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / ")) rawTail
    if (IsMacroRunning)
        RunLogAdd(line)
    LogToFile(line)
    if (!IsMacroRunning)                            ; 7.4.0: 작업 밖 줄은 쓰고 바로 닫음
        LogRelease()
}

; [로그 파일 쓰기·닫기] Log·LogRelease만 부름 - 열어 둔 파일(f)을 이 함수 안에만 둠
;  - release = true: 닫기만 (열려 있지 않으면 아무것도 안 함 / 실패는 조용히)
;  - 날짜가 바뀌면 새 파일로 다시 엶 / 쓴 뒤 f.Handle로 내부 버퍼를 바로 OS로 넘김 (지금 그대로)
LogToFile(line, release := false) {
    global LogDir, ScriptVersion
    static f := 0, fDay := ""
    if (release) {
        if (f)
            try f.Close()
        f := 0
        return
    }
    try {
        day := FormatTime(, "yyyyMMdd")
        if (!f || day != fDay) {                    ; 첫 기록·닫은 뒤이거나 날짜가 바뀌면 새로 엶
            try f.Close()
            f := 0
            if !DirExist(LogDir)
                DirCreate(LogDir)
            f := FileOpen(LogDir "\auto_" day "_v" ScriptVersion ".log", "a", "UTF-8")
            fDay := day
        }
        f.Seek(0, 2)                                ; 실행 중 파일이 바뀌었어도 항상 끝에 덧붙임
        f.Write(line "`n")
        h := f.Handle                               ; 내부 버퍼를 즉시 OS로 넘김 (비정상 종료 시에도 줄 유실 없음)
    } catch {
        f := 0                                      ; 실패하면 다음 호출에서 다시 엶
    }
}

; [로그 파일 닫기] 7.4.0 (사용자 2026-10-27): 작업 밖에서는 닫아 둠 - 메모장으로 열 수 있게 (다음 Log가 다시 엶)
LogRelease() => LogToFile("", true)

; 메모리 모음에만 한 줄 (전체 로그 파일에는 쓰지 않음 - 단계 표시 'STEP' 줄)
RunLogOnly(msg) {
    global LogEnabled, IsMacroRunning
    if (LogEnabled && IsMacroRunning)
        RunLogAdd(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(msg))
}

; 메모리 모음에 넣기 (한도 400줄 - 넘으면 앞에서 빼고 RunLogDrop을 셈)
;  - 배열을 지역으로 받아 둠 (끼어든 BeginMacro가 새 배열로 바꿔도 꺼내기 오류 없음)
RunLogAdd(line) {
    global RunLog, RunLogDrop
    static maxLines := 400
    buf := RunLog
    buf.Push(line)
    if (buf.Length > maxLines) {
        buf.RemoveAt(1)
        RunLogDrop++
    }
}

; 전화번호/계약번호 가림
;  - 하이픈·점·공백으로 구분된 전화번호: 010-1234-5678 -> 010-****-5678
;  - 7자리 이상 연속 숫자: 01092858012 -> 010***12
MaskDigits(s) {
    s := RegExReplace(s, "(?<!\d)(0\d{1,2})[-. ]\d{3,4}[-. ](\d{4})(?!\d)", "$1-****-$2")
    return RegExReplace(s, "(?<!\d)(\d{3})\d{2,}(\d{2})(?!\d)", "$1***$2")
}

; 보관 기간이 지난 로그 파일 정리 (v7: 실행 로그 auto_*.log + 오류 파일 오류_*.log - 같은 보관일, 명세 2장 1)
CleanupOldLogs(keepDays := 14) {
    global LogDir
    if !DirExist(LogDir)
        return
    limit := DateAdd(A_Now, -keepDays, "Days")
    for pat in ["auto_*.log", "오류_*.log", "점검_*.log"] {   ; 점검_: 점검 모드 파일 (3차 점검 T7 - 점검 모드를 빼도 남은 파일이 정리되게 남겨 둠)
        Loop Files LogDir "\" pat {
            if (A_LoopFileTimeModified < limit)
                try FileDelete(A_LoopFileFullPath)
        }
    }
}

; 오류 파일 이름 (같은 초에 이미 있으면 _2, _3…)
;  - 2차 점검 R2 (2026-10-24): 고른 이름을 이 실행 안에서 바로 예약 (파일은 요소 정보까지 다 모은 뒤에야 만들어지므로,
;    그 사이 끼어든 다른 기록이 같은 이름을 골라 서로 덮어쓰지 않게 - 디스크에는 아무것도 미리 만들지 않음)
ErrorFileName() {
    global LogDir, ScriptVersion
    static taken := Map()
    base := "오류_" FormatTime(, "yyyyMMdd_HHmmss") "_v" ScriptVersion
    name := base ".log", n := 1
    while (taken.Has(name) || FileExist(LogDir "\" name))
        n++, name := base "_" n ".log"
    taken[name] := true
    return name
}

; 오류 파일 머리의 '창' 줄 (창 제목은 쓰지 않음 - 고객 정보가 있을 수 있음)
WinInfoText(hwnd) {
    s := "창 정보 없음", dpi := 0
    if (hwnd) {
        try {
            WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
            s := WinGetProcessName("ahk_id " hwnd) " " w "x" h " (" x "," y ")" ((WinGetMinMax("ahk_id " hwnd) == -1) ? " 최소화" : "")
        }
        try dpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
    }
    return s " / 창 DPI " (dpi ? dpi : "-") " / 시스템 DPI " A_ScreenDPI " / 화면 " A_ScreenWidth "x" A_ScreenHeight
}

; 오류 파일 쓰기 -> 성공 true (머리 + 이번 작업 로그 + 멈춘 순간 요소 정보)
;  - 머리 줄·요소 줄은 MaskDigits / 로그 모음 줄은 Log가 이미 가렸으므로 다시 가리지 않음 (꼬리의 파일 이름 보존)
;  - 인코딩: UTF-8 (BOM 있음 - 메모장에서 바로 열림)
;  - 로그 모음 제목 (점검 X6·A4·B1 2026-10-24): 실행 중 작업 = '이번 작업 로그' / 끝난 같은 작업(run 이름 = 모은 작업) = '이번 작업 로그 (작업이 끝난 뒤 기록)'
;    / 그 밖(작업 밖 타이머·전역 오류 등) = '앞 작업 [이름]의 로그 (이 기록과 같은 일이 아닐 수 있음)' - 엉뚱한 작업 로그를 이번 일로 읽지 않게
;  - 2026-10-26 (사용자 결정 - 결정 읽기): 머리 바로 다음에 '결정 읽기' 장 = 멈추기로 판단할 때 본 화면(마지막 화면 읽기)의 요약 (ErrDecisionLines)
;    -> 아래 '멈춘 순간 요소 정보'는 기록할 때 새로 읽은 화면이라 판단에 쓴 화면과 다를 수 있음 (그 장 제목에 마지막 화면 읽기 뒤 몇 ms인지 적음)
;  - 요소 정보에 이유 문구를 함께 넘김: 이유의 '…'·[…] 안 글자가 라벨 목록에 정확히 있으면 그 이름을 '찾던 것'으로 셈 (UIAHelper.WantFromText)
;  - opt.facts가 있으면 결정 읽기 장은 그 줄 (판단한 순간에 받아 둔 것 - 점검 D2: F3 '확인 안 됨' 기록은 발송업무를 마친 뒤 써서 그때의 마지막 읽기는 판단과 다름)
WriteErrorFile(name, kind, reason, step, done, runName, opt := 0) {
    global LogDir, ScriptVersion, HKLibVersion, MacroName, MacroStartTick, RunLog, RunLogDrop, RunLogName
    try {
        if !DirExist(LogDir)
            DirCreate(LogDir)
        els  := OptGet(opt, "els", 0)
        hwnd := OptGet(opt, "hwnd", (IsObject(els) && els.HasOwnProp("hwnd") && els.hwnd) ? els.hwnd : WinExist("A"))
        head := []
        head.Push("HK " ((kind == "WARN") ? "확인 안 됨" : (kind == "ERR") ? "오류" : "멈춤") " 기록 - 고객 이름·전화번호·계약번호·입력값은 넣지 않음 (7자리 이상 숫자는 가림)")
        head.Push("판: HK " ScriptVersion " / HK_lib " HKLibVersion " / AutoHotkey " A_AhkVersion)
        head.Push("시각: " FormatTime(, "yyyy-MM-dd HH:mm:ss") "." Format("{:03}", A_MSec))
        head.Push("작업: " ((MacroName != "") ? MacroName " (시작 뒤 " FmtMs(A_TickCount - MacroStartTick) ")" : (runName != "") ? runName " (작업이 끝난 뒤 기록)" : "(실행 중인 작업 없음)"))
        head.Push("단계: " ((step != "") ? step : "-"))
        head.Push("이유: " reason)
        head.Push("이미 끝난 일: " ((done != "") ? done : "-"))
        if ((todo := OptGet(opt, "todo", "")) != "")   ; 7.4.0 점검 (사용자 2026-10-27): 툴팁에서 뺀 '직접 할 일' (고정 낱말·설정 값만)
            head.Push("할 일: " todo)
        head.Push("창: " WinInfoText(hwnd))
        for x in OptGet(opt, "extra", [])
            head.Push(x)
        out := ""
        for ln in head
            out .= MaskDigits(ln) "`n"
        decTick := 0    ; 결정 읽기용 마지막 화면 읽기 시각 (요소 정보 장 제목 - 진단 다시 읽기는 이 값을 바꾸지 않음, 점검 G1)
        try decTick := UIAHelper.decTick
        ; 점검 D2 (2026-10-26): 판단한 순간에 받아 둔 줄 (예: F3 처리결과 [저장] 확인 안 됨 - 기록은 발송업무를 마친 뒤)
        ;  - 점검 N2: 받아 둔 줄이면 장 머리를 '판단한 순간에 받아 둔 줄'로, 요소 정보 장 제목은 '판단 뒤 n'으로 (지금의 마지막 화면 읽기와 섞지 않게)
        facts := OptGet(opt, "facts", 0)
        hasFacts := (IsObject(facts) && facts.HasOwnProp("lines"))
        factsTick := hasFacts ? OptGet(facts, "tick", A_TickCount) : 0
        out .= hasFacts ? "`n---- 결정 읽기 (판단한 순간에 받아 둔 줄 - 이 기록 " FmtMs(A_TickCount - factsTick) " 전) ----`n"
                        : "`n---- 결정 읽기 (멈추기로 판단할 때 본 화면 = 마지막 화면 읽기) ----`n"
        try {
            if (hasFacts) {
                for ln in facts.lines
                    out .= MaskDigits(ln) "`n"
            } else
                for ln in ErrDecisionLines(hwnd)
                    out .= MaskDigits(ln) "`n"
        } catch
            out .= "(결정 읽기를 적지 못함)`n"
        buf := RunLog
        cnt := buf.Length "줄" (RunLogDrop ? ", 앞 " RunLogDrop "줄은 한도로 뺌" : "")
        if (MacroName != "")
            out .= "`n---- 이번 작업 로그 (" cnt ") ----`n"
        else if (runName != "" && runName == RunLogName)
            out .= "`n---- 이번 작업 로그 (" cnt " - 작업이 끝난 뒤 기록) ----`n"
        else if (buf.Length)
            out .= "`n---- 앞 작업 [" ((RunLogName != "") ? RunLogName : "-") "]의 로그 (" cnt " - 이 기록은 작업 밖에서 남김: 같은 일이 아닐 수 있음) ----`n"
        else
            out .= "`n---- 이번 작업 로그 없음 (작업 밖 기록) ----`n"
        for ln in buf
            out .= ln "`n"
        if IsObject(els) {
            out .= "`n---- 멈춘 순간 요소 정보 (기록 때 다시 읽음" (hasFacts ? " - 판단 뒤 " FmtMs(A_TickCount - factsTick) : decTick ? " - 마지막 화면 읽기 뒤 " FmtMs(A_TickCount - decTick) : "") ") ----`n"
            lines := ["(요소 정보를 읽지 못함)"]
            try lines := UIAHelper.DumpEls(els, reason)
            for ln in lines
                out .= ln "`n"                     ; DumpEls가 가린 줄
        } else
            out .= "`n---- 멈춘 순간 요소 정보 ----`n(이 멈춤은 요소 정보를 넘기지 않음)`n"
        f := FileOpen(LogDir "\" name, "w", "UTF-8")
        f.Write(out)
        f.Close()
        return true
    } catch {
        return false
    }
}

; [결정 읽기] 오류 파일 '결정 읽기' 장의 줄 (2026-10-26 사용자 결정 - 멈추기로 판단할 때 본 화면 = 마지막 화면 읽기의 요약 / 자동 동작은 바꾸지 않음)
;  - 라이브러리 줄: 마지막 화면 읽기(UIAHelper.Scan - 이름표 '진단' 다시 읽기는 빼고)의 이름표·받은 개수(또는 읽기 실패)·멈추기 얼마 전·오류 파일 창과 같은 창인지
;    (기억한 값만 - 새로 읽지 않음 / 점검 G1: 진단 읽기는 decTag·decTick·decLen·decHwnd를 바꾸지 않음)
;  - 흐름 줄: 전역 훅 StopFactsFn(실행 파일이 시작 때 넣음 - 흐름 화면 읽기 결과의 해석)이 있으면 그 줄들 (오류가 나도 기록은 계속 - try)
;  - 점검 L1·D1 (2026-10-26): 경과 시간은 FmtMs (16분 40초가 넘는 7자리 ms를 MaskDigits가 가려 읽을 수 없게 되던 것)
;    / 실행 중 작업이 있는데 그 작업 시작(MacroStartTick) 전의 읽기면 '(이번 작업 전 읽기)' - 작업 밖 기록이면 붙이지 않음
;  - 줄 가리기(MaskDigits)는 부르는 쪽(WriteErrorFile) / 실행 파일도 판단한 순간의 줄을 받아 두려고 부름 (F3 '확인 안 됨' 기록 - 점검 D2)
;  - 한계: 마지막 화면 읽기는 모든 읽기가 함께 쓰는 값 - 그 사이 끼어든 감시 타이머의 읽기일 수 있음 (이름표·얼마 전으로 가림)
ErrDecisionLines(hwnd) {
    global StopFactsFn, MacroName, MacroStartTick
    lines := []
    try {
        lt := UIAHelper.decTick
        if (lt)
            lines.Push("마지막 화면 읽기: 이름표 " UIAHelper.decTag " / " ((UIAHelper.decLen < 0) ? "읽기 실패" : "받은 " UIAHelper.decLen "개")
                . " / 멈추기 " FmtMs(A_TickCount - lt) " 전" ((MacroName != "" && lt < MacroStartTick) ? " (이번 작업 전 읽기)" : "")
                . " / 창 " ((UIAHelper.decHwnd == hwnd) ? "같음" : "다름"))
        else
            lines.Push("마지막 화면 읽기: 없음 (이 실행에서 화면을 읽지 않음)")
    } catch as e
        lines.Push("마지막 화면 읽기: 적지 못함 (" Type(e) ")")
    if IsObject(StopFactsFn) {
        try {
            r := StopFactsFn.Call()
            for ln in (IsObject(r) ? r : [r])
                if (ln != "")
                    lines.Push(ln)
        } catch as e
            lines.Push("(흐름 해석 줄을 만들지 못함 - " Type(e) ")")
    }
    return lines
}

; [멈춤 기록] 로그 한 줄 + 오류 파일 (멈추지는 않음) - 반환: 오류 파일 이름 ("" = 쓰지 않음·실패·로그 꺼짐·이번 작업에서 이미 씀)
;  opt (모두 선택): kind("STOP"|"WARN"|"ERR" - 기본 STOP) / step(기본 MacroStep) / done(기본 BgStopNote)
;                   / els: { hwnd, cts: [종류…], targets: [rc…], focus, want: [라벨 이름…] } (멈춘 순간 요소 정보)
;                     · want (2026-10-26): 그 멈춤에서 찾던 화면 라벨 이름 (예: 처리결과 단계 '저장'·'취소') -> 요소 정보 '찾던 것'에 이름마다 개수(0개까지)
;                       + 이유 문구의 '…'·[…] 안 라벨 이름을 저절로 더함 (UIAHelper.WantFromText)
;                   / facts: { lines, tick } - 판단한 순간에 받아 둔 결정 읽기 줄 (ErrDecisionLines 결과 - 있으면 기록 때 다시 만들지 않음, 점검 D2 2026-10-26)
;                   / hwnd(머리 '창' 줄 - 기본 els.hwnd 또는 앞 창) / extra: [머리에 덧붙일 줄…] / run: 실행 중 작업이 없을 때 쓸 작업 이름
;                   / todo (7.4.0 점검): 사용자가 직접 할 일 - STOP 줄 뒤 'TODO [짧은 이름] …' 한 줄 + 오류 파일 머리 '할 일:' 줄
;  - 이번 작업에서 이미 STOP·ERR 기록을 했으면(StopRecorded) 새 파일 없이 줄만 (전역 오류 뒤 finally·안내창 중 비상 중지가 두 번 쓰지 않게)
;    실행 중 작업도 run도 없으면(작업 밖 타이머 오류 등) 늘 새 파일
;    점검 A4 (2026-10-24): '같은 작업'은 기록한 작업 이름(StopRecordedFor)이 같을 때만 - 앞 작업·다른 타이머의 기록 표시 때문에 새 기록이 빠지지 않게
;  - WARN('확인 안 됨'으로 끝까지 가는 기록)은 StopRecorded를 켜지 않음
StopRecord(reason, opt := 0) {
    global MacroName, MacroStep, BgStopNote, LogEnabled, StopRecorded, StopRecordedFor, LastStopFile
    ; 단계·이미 끝난 일의 기본값은 실행 중인 작업 것만 (작업 밖 기록이면 opt로 넘긴 값만 - 점검 A4 2026-10-24)
    kind := OptGet(opt, "kind", "STOP"), step := OptGet(opt, "step", (MacroName != "") ? MacroStep : ""), done := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
    runName := (MacroName != "") ? MacroName : OptGet(opt, "run", "")
    again := (kind != "WARN" && StopRecorded && runName != "" && runName == StopRecordedFor)
    file := (LogEnabled && !again) ? ErrorFileName() : ""
    Log(Format("{:-4} ", kind) "[" ((runName != "") ? runName : "작업 없음") "] | " ((step != "") ? step : "-") " | " reason " | " ((done != "") ? done : "-")
        , (file != "") ? " | 기록 " file : again ? " | (기록은 앞 오류 파일)" : "")
    ; [할 일 줄] 7.4.0 점검 (사용자 2026-10-27 - 툴팁은 짧게 두고 빠진 '직접 할 일'은 로그·오류 파일로): STOP 줄 바로 뒤 'TODO [짧은 이름] 할 일'
    ;  - opt.todo (호출부가 넘긴 고정 낱말·설정 값만 - 고객 정보 금지) / 없으면 줄 없음 / 오류 파일 머리에도 '할 일:' 줄 (WriteErrorFile)
    if ((todo := OptGet(opt, "todo", "")) != "")
        Log("TODO [" MacroShortName(runName) "] " todo)
    if (kind != "WARN")
        StopRecorded := true, StopRecordedFor := runName
    if (file != "") {
        if WriteErrorFile(file, kind, reason, step, done, runName, opt)
            LastStopFile := file
        else {
            Log("STOP 오류 파일을 쓰지 못함")
            file := ""
        }
    }
    return file
}

; [멈춤 공통 도우미] 로그 한 줄 -> 오류 파일 -> 흐름 정리(cleanup) -> 실행 결과(EndMacro) -> 안내 (7.4.0: 툴팁 한 줄 / 안내창 두 줄)
;  opt (모두 선택): StopRecord의 것(todo 포함 - TODO 로그 줄) + { ms: 툴팁 시간(기본 4000, 6초까지) / box: 안내창으로 / boxTitle
;                   / todo: 안내창 둘째 줄 짧은 할 일 (7.4.0) / tipWord: 결과가 '완료…'일 때 완료 툴팁 짧은 낱말 (7.4.0 점검)
;                   / result: EndMacro 결과(기본 '중단 - ' 이유) / cleanup: 정리 함수 / reload: 안내창 뒤 비상 중지(새로고침) }
;  - 실행 중이 아니고 opt.run도 없으면 아무것도 안 함 (Esc·전역 오류 등으로 이미 멈춤) -> ""
;  - 반환: 오류 파일 이름 ("" = 못 씀) - 흐름은 'return StopMacro(…)'로 바로 끝냄
;  - 순서는 CLAUDE.md '클립보드 복원 -> EndMacro -> 안내'와 명세 '오류 파일은 EndMacro 전'을 함께 지킴
;    (안내창이 EndMacro 뒤여야 안내창이 떠 있는 동안 Alt+Q·Esc가 정상 - v6 F1 안내창 경로와 같음)
;  - 점검 A3 (2026-10-24): 다른 멈춤을 처리하는 중(안내창이 떠 있는 동안 등)에 불리면 안내·정리는 앞 멈춤에 맡기고 기록(로그 한 줄·오류 파일)만 남김
;    (예전: 조용히 버려 타이머의 멈춤이 기록 없이 사라짐)
;  - 점검 B1 (2026-10-24): 작업 밖(run) 멈춤은 기록하는 사이에 다른 작업이 시작됐으면 안내 툴팁을 띄우지 않음 (그 작업의 안내를 덮지 않게 - 기록은 남음)
;  - 2차 점검 R1·G1 (2026-10-24): '기록만' 길(A3)은 앞 멈춤과 **같은 작업**일 때만
;    (앞 멈춤이 처리 중인 작업, 또는 작업 밖 멈춤끼리 - 안내창 중 타이머·같은 작업 요소 읽기 사이 끼어든 스레드)
;    -> 앞 멈춤이 작업 밖 기록(재확인 끝 등)을 하는 사이 단축키로 시작된 **다른 작업**의 멈춤은 정리·EndMacro·안내(·reload)를 모두 함
;       (예전: 기록만 하고 돌아가 그 작업의 실행 표시가 켜진 채 남아 F키가 모두 막혔음)
;    / 같은 static을 쓰므로 안쪽 멈춤이 끝나면 앞 멈춤의 상태(busy·작업 기준)를 되돌림
StopMacro(reason, opt := 0) {
    global IsMacroRunning, IsConfirming, MacroStartTick, MacroName, BgStopNote, LogEnabled
    static busy := false, busyTick := -1
    Cut40(s) => (StrLen(s) > 40) ? SubStr(s, 1, 39) "…" : s   ; 로그 끄기 툴팁 줄 자르기 (7.4.0 점검)
    if (!IsMacroRunning && OptGet(opt, "run", "") == "")
        return ""
    if (busy && !(IsMacroRunning && MacroStartTick != busyTick)) {   ; 같은 작업의 멈춤 처리 중 다시 들어옴 -> 기록만 (A3)
        file := ""
        try file := StopRecord(reason, opt)
        return file
    }
    prevBusy := busy, prevTick := busyTick                         ; 다른 작업의 멈춤이 끼어든 경우를 위해 앞 상태를 받아 둠
    busy := true, busyTick := IsMacroRunning ? MacroStartTick : -1
    try {
        runTick := IsMacroRunning ? -1 : MacroStartTick   ; 작업 밖 멈춤: 기록 뒤 다른 작업이 시작됐는지 볼 기준 (B1)
        ; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 짧은 작업 이름·이미 끝난 일은 EndMacro가 지우기 전에 (StopRecord와 같은 기본값)
        who := MacroShortName((MacroName != "") ? MacroName : OptGet(opt, "run", ""))
        done := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
        file := StopRecord(reason, opt)
        ; 툴팁 한 줄 (지역 이름을 tip으로 하면 Tip() 부르기가 실행 중 오류 - AHK 함정)
        ;  - 7.4.0 점검 lib-2·tips-3 (사용자 2026-10-27): 결과(opt.result)가 '완료…'인 멈춤(F1 업무.txt 기록은 끝나고 CSMS만 실패 등)은
        ;    완료 꼴 '✅ [작업] 완료 - 짧은 낱말 (로그 확인)' (짧은 낱말 = opt.tipWord, 호출부가 넘김) - '멈춤'을 보고 F1을 다시 눌러 같은 줄을 또 적지 않게
        ;  - 7.4.0 점검 lib-1: [옵션] 로그 = 끄기(LogEnabled 거짓 - 볼 로그가 없음)면 '(로그 확인)' 대신 이유 한 줄(40자까지) '⚠️ [작업] 멈춤: 이유'
        ;    + 점검 fix-2: 로그 끄기 툴팁만 둘째 줄에 할 일(opt.todo - 없으면 이미 끝난 일, 40자까지) - 로그·오류 파일이 없어 그 둘이 어디에도 안 남으므로
        ;      (로그가 켜져 있으면 지금처럼 한 줄 - 할 일·끝난 일은 TODO·STOP 줄)
        tw := OptGet(opt, "tipWord", "")
        if (SubStr(OptGet(opt, "result", ""), 1, 2) == "완료")
            tipText := "✅ [" who "] 완료" ((tw != "") ? " - " tw : "") (LogEnabled ? " (로그 확인)" : "")
        else
            tipText := "⚠️ [" who "] 멈춤" (LogEnabled ? " (로그 확인)" : ": " Cut40(reason))
        if (!LogEnabled) {
            tipLine2 := OptGet(opt, "todo", "")
            if (tipLine2 == "")
                tipLine2 := done
            if (tipLine2 != "")
                tipText .= "`n" Cut40(tipLine2)
        }
        boxLine := "[" who "] " reason                ; 안내창 첫 줄 = 이유 (고정 문구 - 고객 정보 없음)
        if OptGet(opt, "reload", false) {
            ; 되돌릴 수 없는 멈춤(백그라운드 클릭 실패·포커스 잃음): 실행 표시를 켠 채 안내창 -> 확인 뒤 비상 중지(클립보드 복원·새로고침)
            ;  (안내창이 떠 있는 동안 Esc·F12도 비상 중지 - 기록은 StopRecorded라 다시 쓰지 않음)
            ;  7.4.0 점검 (사용자 2026-10-27): 둘째 줄 = 이미 끝난 일(예: F2 '[저장] 이미 누름 - 다시 저장하지 마세요'), 없으면 할 일(opt.todo)
            ;   / '확인 = 다시 시작'은 창 제목 끝에 (예: '작업 멈춤 - 확인 = 다시 시작') - 오류 파일 이름은 로그·오류 파일에
            ToolTip()
            LogRelease()                        ; 7.4.0 (사용자 2026-10-27): 안내창이 떠 있는 동안 로그 파일을 메모장으로 열 수 있게 (실행 중 표시는 켠 채 - 다음 Log가 다시 엶)
            line2 := (done != "") ? done : OptGet(opt, "todo", "")
            MsgBox(boxLine ((line2 != "") ? "`n" line2 : ""), OptGet(opt, "boxTitle", "작업 멈춤") " - 확인 = 다시 시작", "Icon! 0x40000")
            EmergencyStopMacro(reason)          ; 실행 파일 약속 함수 - 새로고침하므로 돌아오지 않음
            return file
        }
        ; (7.1.0 2026-10-26 - 필요 없는 로직 정리: 정리(cleanup) 앞 '확인 안 된 ^v 직후 0.5초 대기'를 뺌 - cleanup을 넘기는 곳은 F2 멈춤 하나이고 F2는 ^v를 보내지 않음
        ;  / ^v를 보내는 F1·F3·F4는 cleanup을 넘기지 않음(F3·F4는 스스로 클립보드를 되돌린 뒤 멈춤) / 비상 중지의 같은 대기는 그대로)
        cleanup := OptGet(opt, "cleanup", 0)
        if IsObject(cleanup)
            try cleanup.Call()
        if (runTick != -1 && MacroStartTick != runTick) {   ; B1: 작업 밖 멈춤을 기록하는 사이에 다른 작업이 돎 -> 안내 생략
            ; (7.1.0 2026-10-26 - 필요 없는 로직 정리: 2차 점검 R1 '안전망'(멈춤 기록만 남기고 실행 표시가 켜진 작업을 여기서 끝냄)을 뺌
            ;  - 위 busy 고침으로 끼어든 다른 작업의 멈춤은 스스로 EndMacro까지 하고, AHK는 끼어든 스레드가 끝나야 이 스레드를 이으므로 닿지 않음 / 남아도 Esc로 풀림)
            Log("STOP 안내 생략 (기록하는 사이 다른 작업이 돎 - 그 작업 안내를 덮지 않음): " reason)
            return file
        }
        if (IsMacroRunning)
            EndMacro(OptGet(opt, "result", "중단 - " reason))
        if OptGet(opt, "box", false) {
            HideTip()
            IsConfirming := true                ; 안내창 동안 F1~F4 시작 막음, Esc는 안내창 닫기로만
            todo := OptGet(opt, "todo", done)   ; 7.4.0: 둘째 줄 = 짧은 할 일 (없으면 이미 끝난 일, 둘 다 없으면 한 줄)
            try MsgBox(boxLine ((todo != "") ? "`n" todo : ""), OptGet(opt, "boxTitle", "HK 멈춤"), "Icon! 0x40000")
            finally IsConfirming := false
        } else
            Tip(tipText, Min(OptGet(opt, "ms", 4000), 6000))
        return file
    } finally {
        busy := prevBusy, busyTick := prevTick
    }
}

; (최적화 ENG-7 2026-10-24: 부르는 곳이 없던 '조건 대기 + 멈춤' 도우미 WaitOrStop을 뺌 - 멈춤은 호출부가 WaitUntil 결과로 StopMacro)

; ##########################################################
; ## [라이브러리 L3] 키 · 클립보드 · 붙여넣기 반영 확인 · 키 입력 전 커서 확인
; ##########################################################

; 물리 보조키(Alt/Ctrl/Shift) 및 F1~F11 실행키 간섭 100% 해제 (손을 떼는 순간 0ms 즉시 통과)
;  - 안착 대기(relMs)는 보조키를 기다렸거나 해제 신호를 보낸 경우에만 (F키 단독 실행은 대기 없음)
;  - alwaysWait: 창 전환 직후 포커스 안착 대기를 겸하는 호출부(붙여넣기)는 항상 대기
;  - v7: 매개변수 이름 waitMs -> relMs (새 함수 WaitMs와 이름이 겹치면 이 함수 안에서 WaitMs()를 부를 때 실행 중 오류 - design_review B6)
ReleaseModifiers(relMs := 50, alwaysWait := false) {
    touched := false
    Loop 11 {
        fk := "F" A_Index
        if GetKeyState(fk, "P")
            KeyWait(fk, "T0.3")
    }
    if GetKeyState("Alt", "P")
        KeyWait("Alt", "T0.5"), touched := true
    if GetKeyState("Control", "P")
        KeyWait("Control", "T0.3"), touched := true
    if GetKeyState("Shift", "P")
        KeyWait("Shift", "T0.3"), touched := true

    ; 실제로 눌려있는 보조키만 해제하며, Alt 해제 시 반드시 vkE8 마스크를 붙여 메모장 메뉴바(Alt 모드) 활성화 원천 차단
    if GetKeyState("Alt") || GetKeyState("Alt", "P")
        SendEvent("{Blind}{vkE8}{Alt up}"), touched := true
    if GetKeyState("Control") || GetKeyState("Control", "P")
        SendEvent("{Blind}{Ctrl up}"), touched := true
    if GetKeyState("Shift") || GetKeyState("Shift", "P")
        SendEvent("{Blind}{Shift up}"), touched := true
    if (touched || alwaysWait)
        Sleep(relMs)
}

; 선택 영역 복사 (한 번만 - 안 되면 "" -> 호출부가 멈춤)
;  - v7 (2026-10-23, 결정 c13 빼기): 1차 실패 시 물리 키 방식으로 다시 복사하던 1회 재시도를 뺌 (왜 안 됐는지는 오류 파일로 보고 고침)
;  - ClipWait는 대기배율을 곱하지 않음 (클립보드 응답 - 화면 준비 대기가 아님)
CopySelection(timeout := 0.4) {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(timeout)
        return ""
    return Trim(A_Clipboard, " `t`r`n")
}

; ==========================================================
; [클립보드 무손실 안전 복원 함수]
; 브라우저/에디터의 클립보드 핸들 점유 및 보안 모니터링 잠금 지연 대응: 열리지 않으면 최대 2초 동안 50ms마다 재시도
; 1차: ClipboardAll 바이너리(서식/이미지/객체) 무손실 복원
; 2차: 순수 텍스트 백업 복원 (바이너리 실패 또는 텍스트 전용)
; 원래 비어 있었으면 비움 (최대 0.2초 재시도 - v6 5회 x 40ms와 비슷)
;  - v7 (2026-10-23, 결정 c14 두기 - 반복문 하나로 줄임 / design_base 3.14): 동작은 같음 (각 형식 최대 2초, 50ms 간격)
;    (재시도는 남김 - 보안 프로그램이 잠깐 잡은 순간 실패하면 다음 붙여넣기에 고객 정보가 들어갈 수 있음)
;  - 반환: 복원 성공 true / 끝내 실패 false (안내가 필요한 호출부는 RestoreClipOrWarn 사용)
; ==========================================================
SafeRestoreClipboard(clipAll, clipText) {
    vals := []
    if (IsObject(clipAll) && clipAll.Size > 0)
        vals.Push(clipAll)                 ; 1) 서식·이미지까지
    if (clipText != "")
        vals.Push(clipText)                ; 2) 글자만
    limitMs := vals.Length ? 2000 : 200    ; 원래 비어 있었으면 비움
    if (!vals.Length)
        vals.Push("")
    for val in vals {
        deadline := A_TickCount + limitMs
        Loop {
            try {
                A_Clipboard := val
                return true
            }
            if (A_TickCount >= deadline)
                break
            Sleep(50)
        }
    }
    return false
}

; [클립보드 복원 + 실패 안내] 원래 클립보드를 끝내 되돌리지 못하면 로그와 안내를 남김 (조용히 실패하면 다음 붙여넣기에 엉뚱한 내용이 들어감)
;  - 반환: 복원 성공 true / 실패 false
;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 함께 보여줄 안내 notice·noticeMs 인자를 뺌 - 넘기는 곳이 없어 늘 빈 안내였음, 실패 안내는 3초 그대로)
RestoreClipOrWarn(clipAll, clipText) {
    if SafeRestoreClipboard(clipAll, clipText)
        return true
    Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
    Tip("⚠️ 클립보드 못 되돌림 - 붙여넣기 전 확인", 3000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
    return false
}

; ==========================================================
; [붙여넣기 + 반영 확인] 클립보드(text)를 ^v로 붙여넣고, 크롬 입력칸이면 커서가 있는 칸의 값에 text 첫 줄이 들어간 것을 확인
;  - 이력셋·변수(F4)·F3 내용 공통 / 클립보드는 호출부가 '이 함수가 끝난 뒤' 복원 (확인 전에 복원하면 늦게 처리된 ^v가 이전 클립보드를 붙임)
;  - v7 (2026-10-23, 결정 c15 빼기·w25·w26 신호 대기로·w23 줄이기·w27 멈춤으로 / design_base 3.12 + design_review B5): 규칙 하나
;    1. 반영을 읽는 방법(PasteReader): 크롬 = 커서 칸 값(UIA) / 그 밖의 창(메모장 포함) = 없음 (메모장 신호는 실측 전 - B5)
;    2. 붙이기 전 값을 읽었으면(preOk) 고정 대기 없이 바로 확인 (w25) / 못 읽었거나 읽을 방법이 없으면 minWaitMs를 기다림
;       (신호 없음 - 붙이기 전 값을 모르면 칸에 같은 첫 줄이 이미 있을 때 거짓 확인이 될 수 있어 지금처럼 최소 대기, 원자료 #15)
;    3. 읽을 방법이 없으면 -1 (이미 minWaitMs를 기다림)
;    4. 100ms마다 읽음. ^v 직후 잠깐 못 읽는 것은 다시 읽음 (w26) - ^v 뒤 minWaitMs까지 한 번도 못 읽으면 -1 (v6 검토 지적 #13과 같은 시점·판정)
;    5. 확인됨 -> LastPasteTick := 0 (w23 - 비상 중지가 0.5초 기다리지 않음) -> 1
;       한도(2초 x 대기배율, 최소 3회)까지 안 되면 0.7초 보호 대기(w27 - 늦게 처리되는 ^v가 되돌린 클립보드를 읽지 않게, 신호 없음 - 유지) -> 0
;    (옛 F4 '빠른 최소 대기 100ms' 넷째 인자와 그 고르기 함수는 뺌 - c15)
;  - 비교: 첫 줄 앞 30자, 공백 차이 무시 / 숫자만인 값(전화번호·계약번호)은 숫자만 비교 (입력칸이 하이픈 서식을 넣어도 확인되도록)
;  - [이미 같은 줄이 있던 칸] 붙여넣기 전 칸 값에 같은 첫 줄이 몇 번 있는지 세어 두고, 붙여넣기 뒤 그 횟수가 늘었을 때만 확인됨
;    (칸에 원래 같은 첫 줄이 있으면 ^v가 처리되기 전에 '확인됨'으로 보고 클립보드를 일찍 되돌리던 문제 방지 - v6 그대로)
;  - knownEmpty = true: 호출부가 칸이 비었음을 이미 확인함 (F3 내용 칸 - 지운 뒤 빈 칸 확인) -> 붙이기 전 값 = "" 로 보고 읽지 않고 최소 대기 없이 확인 (B5)
;    (7.1.0 2026-10-26 - 필요 없는 로직 정리: '붙이기 전 값 읽기 생략' preRead 인자를 뺌 - 생략을 넘기던 F3는 knownEmpty가 먼저 걸려 그 값을 보지 않았음)
;  - 반환: 1 = 확인됨 / 0 = 한도까지 확인 안 됨 / -1 = 확인할 수 없는 칸·창 (크롬이 아님, 값 읽기 미지원 -> 최소 대기만)
; ==========================================================
;  - _old: 쓰지 않음 - 7.0.3 실행 파일이 인자 4개로 부르므로, 새 라이브러리에 옛 실행 파일만 붙였을 때 불러오기 오류 창 대신
;    판 확인 안내가 뜨도록 한 판만 남김 (7.1.0 점검 L6 - 다음 라이브러리 판에서 뺌)
PasteAndConfirm(text, minWaitMs := 350, knownEmpty := false, _old := 0) {
    global LastPasteTick, IsMacroRunning, StepLogOn
    probe := ""
    for ln in StrSplit(text, "`n", "`r") {
        if ((probe := Trim(RegExReplace(ln, "\s+", " "))) != "")
            break
    }
    probe := SubStr(probe, 1, 30)
    numOnly := RegExMatch(probe, "^[\d\-\s]+$") ? true : false
    Norm(s) => numOnly ? RegExReplace(s, "\D") : RegExReplace(s, "\s+", " ")
    probe := Norm(probe)
    ProbeCount(v) {                         ; 칸 값에 첫 줄(probe)이 들어 있는 횟수
        cnt := 0
        if (probe != "")
            StrReplace(Norm(v), probe, "", true, &cnt)
        return cnt
    }
    reader := (probe != "") ? PasteReader() : 0
    before := 0, preOk := false, preV := ""  ; 붙여넣기 전 칸에 이미 있던 첫 줄 횟수 / 붙이기 전 값을 아는지 / 그 값
    if (reader && knownEmpty)
        preOk := true                        ; 호출부가 빈 칸을 확인함 (before 0, preV "")
    else if (reader) {
        v := ""
        if reader(&v)
            before := ProbeCount(v), preOk := true, preV := v
    }
    Send("^v"), LastPasteTick := A_TickCount
    pasteTick := A_TickCount                 ; ^v를 보낸 시각 (-1 판정의 minWaitMs 기준)
    if (!preOk)
        Sleep(minWaitMs)                     ; 붙이기 전 값을 모름 -> 신호 없는 최소 대기 (F4 350 / F3 100)
    if (!reader)
        return -1                            ; 확인할 수 없는 창 (이미 minWaitMs를 기다림)
    t0 := A_TickCount, readOnce := false
    limit := WaitMs(2000)                    ; 확인 한도 2초 x 대기배율 (최소 3회)
    ; 최적화 GAP-5 (2026-10-24): 손수 만든 반복을 조건 대기(WaitUntil) 위로 (한도·최소 3회·첫 확인 시점·결과 1/0/-1은 예전과 같음)
    ;  - 한 번 확인 = Confirmed: 1 = 확인됨 / -1 = ^v 뒤 minWaitMs까지 한 번도 못 읽음 / 0 = 아직 (WaitUntil은 0이 아닌 값에서 끝남 -> 반환값으로 1·-1 구분)
    ;  - 쉼은 WaitUntil 규칙(100ms 이상, 읽기가 길면 그 1/3·최대 200ms)이라 칸 값 읽기가 0.3초보다 오래 걸린 회차 뒤에만 100ms보다 조금 길어짐
    ;  - 중지(실행 중 표시 꺼짐)는 확인 전에 봄 (예전: 그 회차 읽기 뒤 - 중지된 뒤 마지막 읽기 1번만 다름, 멈춘 뒤 0.7초 보호 대기 뒤 0은 같음)
    Confirmed() {
        global LastPasteTick
        v := ""
        if reader(&v) {
            readOnce := true
            ; 확인됨: 첫 줄 횟수가 늘었거나, (선택 영역을 같은 첫 줄의 글로 바꿔 붙여 횟수가 그대로인 경우) 값이 바뀌었고 첫 줄이 들어 있음
            ;  - 값 비교는 대소문자까지 구분 (!==) / 한계: 칸의 글을 '완전히 같은 글'로 바꿔 붙이면 바뀐 것을 알 수 없어 확인 안 됨으로 남음
            if ((c := ProbeCount(v)) > before || (preOk && c >= 1 && v !== preV)) {
                LastPasteTick := 0           ; w23: 반영 확인 -> 비상 중지가 0.5초 기다리지 않음
                return 1
            }
        } else if (!readOnce && (A_TickCount - pasteTick) >= minWaitMs) {
            return -1                        ; w26: ^v 뒤 minWaitMs까지 한 번도 못 읽음 = 확인할 수 없는 칸
        }                                    ; (한 번 읽은 뒤의 실패는 크롬이 바쁜 일시적 실패 -> 한도까지 다시 확인)
        return 0
    }
    r := WaitUntil(Confirmed, limit, 100, 3, false)   ; 확인 간격 100ms (반영되는 즉시 다음 확인에서 통과)
    ; 단계 통과 기록은 WaitStableRect처럼 여기서 결과대로 한 줄 (-1 '확인할 수 없는 칸'을 '통과'로 적지 않게 - w25~27 판정 자료, WaitUntil과 같은 조건)
    if (IsSet(StepLogOn) && StepLogOn && IsMacroRunning && limit >= 300)
        StepWaitLog((r == 1) ? "통과 " (A_TickCount - t0) "ms / 한도 " limit "ms"
            : (r == -1) ? "확인할 수 없는 칸 " (A_TickCount - t0) "ms / 한도 " limit "ms (붙여넣기 -1)" : "시간 초과 " limit "ms")
    if (r)
        return r
    Sleep(700)                               ; w27: 늦게 처리되는 ^v가 복원된 이전 클립보드를 읽지 않도록 마지막 여유 (신호 없음 - 유지)
    Log("PASTE 붙여넣기 반영 확인 안 됨 (" StrLen(text) "자, 확인 " (A_TickCount - t0) "ms)")
    return 0
}

; 반영을 읽는 방법 -> (&v) => 읽기 성공 여부 / 0 = 읽을 방법 없음
;  - 크롬만 (design_review B5: 메모장은 신호 실측 전이라 v6처럼 최소 대기 뒤 -1 - 업무 PC 실측 M8 뒤 다시 봄)
PasteReader() {
    exe := ""
    try exe := WinGetProcessName("A")
    return IsBrowserExe(exe) ? ChromeFocusValue : 0
}

; 크롬 커서 칸의 값 (UIA - 값 패턴이 없으면 false)
ChromeFocusValue(&v) {
    n := ""
    return UIAHelper.GetFocused(&n, &v)
}

; ==========================================================
; [키 입력 전 커서 확인] 결정 d1 = 명세 D1 (2026-10-23 Claude 결정 - 판정 불가도 멈춤 / '원하는 칸으로 확인될 때만 입력')
;  - v6의 '다른 편집칸이 확실할 때만 멈춤, 못 읽으면 진행' 확인과 Search 칸 포커스 측정 로그를 대신함 (design_base 4.1 + design_review B4)
;  - 반환: 1 = 원하는 칸 (이름 want + 종류 wantCt) / 0 = 다른 요소가 확실 (이름·종류를 읽었는데 다름) / -1 = 판정 불가 (커서·종류를 못 읽음)
;  - wantCt = 0: 이름만 봄 (v6가 이름만 보던 칸 - CSMS 입력칸·구독계약번호·처리내용, 새 멈춤을 줄이려고)
;  - info: 마지막으로 읽은 커서 요소 '종류 n / 이름 …' (이름은 라벨이면 그대로, 아니면 '(이름 n자)' - UIAHelper.NameShown / 로그·오류 파일용)
;  - 이름·종류만 읽음 (값 읽기는 입력 직후 크롬이 느림 - GetFocused 설명)
; ==========================================================
;  - 점검 A5 (2026-10-24): 커서 요소는 받았지만 이름을 읽지 못하면(크롬이 바쁨) '다른 요소(0)'가 아니라 '판정 불가(-1)'
;    (멈추는 것은 같음 - 오류 파일·로그의 이유만 정확히: '판정 불가가 잦으면 원인 고침' 판단용)
FocusCheck(want, wantCt := 50004, &info := "") {
    n := "", v := "", ct := 0, nameOk := false
    if !UIAHelper.GetFocused(&n, &v, false, &ct, &nameOk) {
        info := "커서 요소를 읽지 못함"
        return -1
    }
    if (!nameOk) {
        info := "커서 요소 이름을 읽지 못함 (종류 " ct ")"
        return -1
    }
    if (wantCt && !ct) {
        info := "커서 요소 종류를 읽지 못함 (이름 " UIAHelper.NameShown(n) ")"
        return -1
    }
    info := "커서 요소 종류 " ct " / 이름 " UIAHelper.NameShown(n)
    return (n == want && (!wantCt || ct == wantCt)) ? 1 : 0
}

; 클릭 뒤 커서가 원하는 칸으로 확인될 때까지 기다림 (최대 timeoutMs x 대기배율, 최소 2회 - v6와 같은 1초·50ms) -> 1 / 0 / -1 (마지막 판정)
;  - 호출부 규칙 (design_base 4.2): 1이 아니면 키(^a·지우기·입력)를 하나도 보내지 않고 기록하고 멈춤 (0·-1 모두 - D1)
WaitFocus(want, wantCt := 50004, &info := "", timeoutMs := 1000) {
    last := -1, inf := ""
    if WaitUntil(() => ((last := FocusCheck(want, wantCt, &inf)) == 1), WaitMs(timeoutMs), 50, 2)
        last := 1
    info := inf
    return last
}

; 팝업 선택용 F1~F12를 누르고 있으면 뗄 때까지 대기 (최대 1초씩)
;  - 붙여넣기 스레드가 끝난 뒤에도 키를 계속 누르고 있으면 키 자동 반복이 팝업이 닫힌 상태의 F키 기능(F1 = 고객정보 추출 등)을 실행할 수 있음
WaitSelectKeysUp() {
    Loop 12 {
        if GetKeyState("F" A_Index, "P")
            KeyWait("F" A_Index, "T1")
    }
}

; ##########################################################
; ## [라이브러리 L4] 창 · 파일 · 글자 도구 (상담 창·소프트폰 창 찾기 · 메모장 본문 · 창 제목 바뀜)
; ##########################################################

; ==========================================================
; [허용 브라우저] 세일즈포스·소프트폰을 여는 브라우저 = 크롬만
;  - 창 등록(Alt+Q·시작 시 안내)·등록 창 복원·상담창/소프트폰 자동 탐색·붙여넣기 확인의 창 조건을 크롬 하나로 통일
;    (창 조건 "ahk_group SfBrowser"는 시작 초기화에서 GroupAdd로 등록 / 프로세스 이름 비교는 아래 IsBrowserExe)
;  - 다른 브라우저(엣지·웨일 등)는 화면 스캔과 접근성 깨우기 경로가 검증되지 않아 넣지 않음
;  - v5의 허용 목록 클래스(BrowserCfg, 항목이 크롬 하나뿐)는 v6에서 이 함수 하나로 줄임 (동작 같음)
; ==========================================================
IsBrowserExe(name) => (name = "chrome.exe")   ; 프로세스 이름이 크롬인지 (대소문자 무시)

; 창 활성화 (최소화 자동 복원 + 대기 포함)
;  - v7 (2026-10-23, 결정 c13 빼기): 한도 안에 앞으로 나오지 않으면 1회 다시 활성화하던 재시도를 뺌 -> 한 번만 (호출부가 false면 멈추거나 안내)
;  - 한도 = timeout(초) x 대기배율 (창이 앞으로 나오기를 기다리는 화면 준비 대기 - design_review B6)
ActivateWin(hwnd, timeout := 1.5) {
    global WaitScale
    if (!hwnd || !WinExist("ahk_id " hwnd))
        return false
    if WinActive("ahk_id " hwnd)
        return true
    ; WinExist 확인 직후 창이 닫히면 TargetError가 발생하므로 try로 감쌈 (매크로 실행 플래그 고착 방지)
    try {
        if (WinGetMinMax("ahk_id " hwnd) == -1)
            WinRestore("ahk_id " hwnd)
        WinActivate("ahk_id " hwnd)
        return WinWaitActive("ahk_id " hwnd, , timeout * WaitScale) ? true : false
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
; [공통 함수] 세일즈포스 상담 전담 크롬 창 스마트 탐색 & 고정(Lock-on)
; (오직 Alt+Q / 시작 시 창 등록 안내로만 TargetChromeHwnd가 등록/변경됩니다)
; ==========================================================
GetTargetChromeHwnd() {
    global TargetChromeHwnd, SoftphoneChromeHwnd

    ; 1) Alt+Q / 시작 시 창 등록 안내로 사용자가 명시적으로 고정한 상담창이 있으면 무조건 1순위 반환
    if (TargetChromeHwnd != 0 && WinExist("ahk_id " TargetChromeHwnd))
        return TargetChromeHwnd

    ; 2) 미고정 시 임시 탐색 (TargetChromeHwnd 변수는 임의로 변경하지 않음)
    ;    창 제목에 '콜센터' 또는 'Salesforce'가 포함된 크롬 창만 후보 (Softphone/AI상담비서 제외)
    ;    -> Gmail 등 무관한 크롬 창에 F2/F3 입력이 들어가는 사고 방지 (조건에 맞는 창이 없으면 0 반환 -> 호출부에서 Alt+Q 등록 안내)
    ;   2-0) 정상 크기 + 주 모니터(창 중심 기준)의 상담창 최우선 (기존: X >= -10 = '보조 모니터는 왼쪽' 가정 -> 보조 모니터가 오른쪽인 PC에서도 동작)
    ;   2-1) 그 외 첫 번째 상담창 (최소화 상태 포함 - 복원은 ActivateWin이 담당)
    sfMainWin := 0
    pmL := 0, pmT := 0, pmR := A_ScreenWidth, pmB := A_ScreenHeight   ; 주 모니터 영역 (못 읽으면 주 화면 크기)
    try MonitorGet(MonitorGetPrimary(), &pmL, &pmT, &pmR, &pmB)
    for hwnd in WinGetList("ahk_group SfBrowser") {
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
            cX := X + W // 2, cY := Y + H // 2
            if (W > 400 && H > 300 && cX >= pmL && cX < pmR && cY >= pmT && cY < pmB)
                return hwnd
        }
    }
    return sfMainWin
}

; ==========================================================
; [공통 함수] 소프트폰 크롬 창 탐색
; 1순위: 창 등록 메뉴(Alt+Q·시작 시 안내) [F2]로 등록한 창 / 2순위: 제목에 'Softphone'이 포함된 크롬 창 (변수는 임의 변경하지 않음)
; ==========================================================
GetSoftphoneChromeHwnd() {
    global SoftphoneChromeHwnd
    if (SoftphoneChromeHwnd != 0 && WinExist("ahk_id " SoftphoneChromeHwnd))
        return SoftphoneChromeHwnd
    ; 허용 브라우저 창 목록을 Z 순서 위쪽부터 확인 (= 기존 WinExist("Softphone ahk_exe chrome.exe")와 같은 우선순위)
    ;  - 제목 조건과 ahk_group을 한 조건에 섞지 않음 (ahk_group은 조건을 넓히는 용도라 좁히는 동작이 보장되지 않음)
    for h in WinGetList("ahk_group SfBrowser") {
        t := ""
        try t := WinGetTitle("ahk_id " h)
        if InStr(t, "Softphone", true)       ; 기존 제목 조건처럼 대소문자 구분
            return h
    }
    return 0
}

; 메모장 본문이 붙여넣기 전과 달라졌고, 맨 앞이 기록한 줄이며, 나머지가 붙여넣기 전 본문 그대로인지 (= 맨 위에 끼워 넣어짐)
;  - 맨 윗줄이 이미 같은 기록 줄(같은 고객 재인입)일 때 커서가 본문 중간에 남아 다른 위치에 붙은 것을 '성공'으로 보지 않도록
;  - ctl: 본문 컨트롤 HWND 또는 이름 / before·t는 같은 방식(ControlGetText)으로 읽어 줄바꿈 표현 차이 없음
NotePasted(ctl, hwnd, before, line) {
    try {
        t := ControlGetText(ctl, "ahk_id " hwnd)
        return (t != before && InStr(t, line) == 1
            && (before == "" || (StrLen(t) > StrLen(before) && SubStr(t, -StrLen(before)) == before)))
    }
    return false
}

; 메모장 본문 컨트롤 중 화면에 보이는 것의 HWND와 화면 영역 (Win11 신형 RichEditD2DPT / 구형 Edit, 크기가 작거나 숨은 탭 컨트롤 제외)
;  - 못 찾으면 0 (호출부는 기존 클릭 지점·기존 컨트롤 이름 사용) / 예외를 밖으로 내지 않음
NoteEditCtl(noteHwnd) {
    hwnds := []
    try hwnds := WinGetControlsHwnd("ahk_id " noteHwnd)
    for prefix in ["RichEditD2DPT", "Edit"] {
        for h in hwnds {
            try {
                if (SubStr(WinGetClass("ahk_id " h), 1, StrLen(prefix)) != prefix || !DllCall("IsWindowVisible", "Ptr", h))
                    continue
                rc := Buffer(16, 0)
                if !DllCall("GetWindowRect", "Ptr", h, "Ptr", rc)
                    continue
                x := NumGet(rc, 0, "Int"), y := NumGet(rc, 4, "Int")
                w := NumGet(rc, 8, "Int") - x, hh := NumGet(rc, 12, "Int") - y
                if (w > 40 && hh > 30)
                    return { hwnd: h, x: x, y: y, w: w, h: hh }
            }
        }
    }
    return 0
}

; 본문 컨트롤 식별 순서: 화면에 보이는 본문(HWND) -> Win11 신형 메모장 -> 구형 메모장
NoteBodyIds(eb) => eb ? [eb.hwnd, "RichEditD2DPT1", "Edit1"] : ["RichEditD2DPT1", "Edit1"]

; 창 제목이 t0와 달라졌는지 (창이 사라졌으면 true -> 대기 종료)
WinTitleChanged(hwnd, t0) {
    try return WinGetTitle("ahk_id " hwnd) != t0
    return true
}

; 텍스트 파일 읽기: BOM이 있으면 그 형식 / BOM 없는 UTF-8로 읽을 수 없으면 ANSI(CP949) (예전 메모장 기본 저장 형식 대비)
;  - UTF-8 파일은 기존 FileRead(..., "UTF-8")과 같은 내용을 돌려줌
;  - v7 (2026-10-23): 판별한 형식을 돌려주던 &enc 인자를 뺌 (ANSI 저장 기록 줄 - 결정 c58로 빠짐) / 업무.txt 디스크 읽기(c17)도 빠져 쓰는 곳은 ConfigFile 하나
ReadTextAuto(path) {
    buf := FileRead(path, "RAW")
    n := buf.Size
    if (n == 0)
        return ""
    if (n >= 3 && NumGet(buf, 0, "UShort") = 0xBBEF && NumGet(buf, 2, "UChar") = 0xBF)    ; UTF-8 BOM (EF BB BF)
        return (n > 3) ? StrGet(buf.Ptr + 3, n - 3, "UTF-8") : ""
    if (n >= 2 && NumGet(buf, 0, "UShort") = 0xFEFF)                                      ; UTF-16 LE BOM (FF FE)
        return (n > 2) ? StrGet(buf.Ptr + 2, (n - 2) // 2, "UTF-16") : ""
    ; MB_ERR_INVALID_CHARS(8): UTF-8로 맞지 않는 바이트가 있으면 0 -> ANSI(CP949)로 읽음
    if !DllCall("MultiByteToWideChar", "UInt", 65001, "UInt", 8, "Ptr", buf, "Int", n, "Ptr", 0, "Int", 0)
        return StrGet(buf, n, "CP949")
    return StrGet(buf, n, "UTF-8")
}

; 외부 파일 I/O 락 충돌 방지 안전 스탬프 확인 (파일 수정 시각+크기 - 파일이 없거나 못 읽으면 "")
SafeGetFileStamp(filePath) {
    try {
        if FileExist(filePath)
            return FileGetTime(filePath, "M") "_" FileGetSize(filePath)
    }
    return ""
}

; 숫자 문자열 -> 1 이상의 정수 (실패 시 기본값)
ToIndex(v, def := 1) {
    v := Trim(v)
    return (IsNumber(v) && Integer(v) > 0) ? Integer(v) : def
}

; [한 줄 표시용 자르기] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 팝업 행 글이 두 줄로 접혀 아래 행과 겹치지 않도록
;  - 줄바꿈·탭은 빈칸으로 바꾸고(엑셀 셀 안 줄바꿈 등), maxLen자를 넘으면 (maxLen - 1)자 + '…' (잘린 끝 빈칸은 지움 - '870L …' 대신 '870L…')
;  - 글자 수 기준: 한글 1자(맑은 고딕 s9 약 12px)가 영문·숫자보다 넓으므로 한글 기준으로 잡은 maxLen이면 영문이 섞여도 넘치지 않음
FitOneLine(s, maxLen) {
    s := Trim(RegExReplace(String(s), "[\r\n\t]+", " "))
    return (StrLen(s) > maxLen) ? RTrim(SubStr(s, 1, maxLen - 1)) "…" : s
}

; 루프 변수 캡처 방지용 클로저 바인딩 헬퍼
BindAction(fn, args*) => (*) => fn(args*)

; ##########################################################
; ## [라이브러리 L5] 클릭 (SafeClick - 찾아 둔 요소에만 백그라운드 동작) · 클릭 멈춤
; ##########################################################

; ==========================================================
; [세일즈포스 LWC 클릭 함수 (SafeClick)] - 화면에서 찾아 둔 요소에만 백그라운드 동작을 보냄 (좌표로 찾지 않음)
;  [백그라운드 클릭] (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않음)
;   - 찾아 둔 요소에 UIA 동작을 보냄 (UIAHelper.ClickElement: 입력칸 = 커서 넣기 / 그 밖 = 크롬의 클릭 동작)
;   - 못 하면 마우스 클릭으로 대신하지 않고 안내창 + 비상 중지 (StopForBgClickFail - 멈춤 한 길, 오류 파일에 누르려던 요소)
;  - v7 (2026-10-23, 결정 c19 빼기·c13 빼기·c20 두기·w28 / design_base 2.3 + design_review B16):
;    · 모양 SafeClick(target, postWait := 50) - 옛 (x, y, holdMs, postWait, target)에서 좌표·누름 시간(holdMs) 인자를 뺌
;    · 요소가 없으면(target에 ref 없음) 좌표로 찾지 않고 멈춤 (옛 '좌표로 요소 찾기' ClickAt 길 뺌)
;    · 그 요소가 다시 그려져 사라졌어도 다시 찾지 않고 멈춤 (옛 '같은 자리 다시 찾기' 1회 뺌 - c13)
;    · HUD 숨기기 뺌 (요소 동작은 좌표 판정을 안 하므로 HUD가 가려도 상관없음) / CLICK 측정 로그 뺌 (c10)
;  - target: 스캔 결과 영역 (ref에 요소 - UIAHelper.GetRect) 또는 ref만 담은 대상 (F2 연필 판정 결과 - 점을 쓰지 않는 종류)
;  - postWait: 누른 뒤 짧은 쉼 (기본 50 / 대기배율 곱하지 않음 - 짧은 쉼)
;  - 누를 점: 요소 가운데(TargetPoint) - 요소 안쪽 고르기(UIAHelper.InnerTarget)에만 씀 (안쪽에 체크·라디오가 있는 칸 - 추천 행)
;    (7.1.0 2026-10-26 - 필요 없는 로직 정리: 점을 따로 넘기는 x·y 인자를 뺌 - 넘기는 곳이 없음, 추천 행도 7.0.3부터 가운데)
;  - 앞 창 확인 (c20 두기): 누르기 전에 앞 창이 크롬이 아니면 / 누른 뒤 다른 창이 앞으로 나오면 -> 포커스 잃음 멈춤 (뒤따르는 키 입력이 그 창에 들어가지 않게)
;  - 반환: 누름 true / 못 누름 false (그때는 이미 안내창 + 비상 중지로 감)
; ==========================================================
SafeClick(target, postWait := 50) {
    global IsMacroRunning
    if (!IsMacroRunning)            ; 매크로 중단 시 즉시 탈출
        return false
    activeBefore := WinActive("A")
    ; [앞 창 확인] 누르기 전에 앞 창이 크롬인지 확인 (진행 중 사용자가 엑셀 등을 눌러 앞 창이 바뀐 경우)
    ;  -> 다른 프로그램 화면을 훑지 않고 바로 '다른 창이 앞에 있음'으로 멈춤 (검토 확정 지적 2026-10-22)
    isBrowser := false
    try isBrowser := IsBrowserExe(WinGetProcessName("ahk_id " activeBefore))
    if (!isBrowser) {
        StopForFocusLost(activeBefore, true)
        return false
    }
    if !(IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref)) {   ; c19: 요소가 없으면 좌표로 찾지 않고 멈춤
        StopForBgClickFail(target, "찾아 둔 요소가 없음")
        return false
    }
    x := 0, y := 0
    TargetPoint(target, &x, &y)
    why := ""
    how := UIAHelper.ClickElement(target.ref, x, y, &why)   ; 찾아 둔 그 요소(감싸개 UIAEl - v7 UIA-v2 ②)에 바로 (좌표 판정 없음)
    if (how == "") {
        if (IsMacroRunning)
            StopForBgClickFail(target, why)
        return false
    }
    if (postWait > 0)
        Sleep(postWait)             ; 컴포넌트 렌더링 안정화 짧은 쉼
    ; [포커스 확인] 클릭 뒤 다른 창이 앞으로 나왔으면(그 창이 클릭을 받음) 뒤따르는 입력이 그 창에 들어가기 전에 중지
    if (IsMacroRunning && !WinActive("ahk_id " activeBefore)) {
        StopForFocusLost(WinActive("A"))
        return false
    }
    return true
}

; 대상의 누를 점: 스캔 영역의 가운데(cx, cy) / 가운데가 없는 대상(F2 연필 판정 결과 - ref만)은 0, 0 (연필은 점을 쓰지 않는 종류)
;  - SafeClick과 점검 모드 누르기 판정(실행 파일 Diag.Press)이 같이 씀
;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 가운데 대신 x·y를 읽던 갈래를 뺌 - 연필 판정 결과가 7.0.3부터 x·y를 담지 않아 닿지 않음)
TargetPoint(t, &x, &y) {
    x := t.HasOwnProp("cx") ? t.cx : 0
    y := t.HasOwnProp("cy") ? t.cy : 0
}

; [검증 단계] 백그라운드 클릭을 못 했을 때: 안내창 후 비상 중지 (클립보드 복원 + 리로드)
;  - 마우스 클릭으로 대신하지 않음 (업무 PC에서 백그라운드 클릭이 모든 단계에서 되는지 확인하기 위함 - 2026-10-22 사용자 요청)
;  - v7 (2026-10-23, 결정 c21 빼기 + 명세 2장 1): 좌표·F2 단계 목록·'알려 주시면 고치겠습니다'는 뺌 (오류 파일에 작업 로그·누르려던 요소 정보가 남음)
;    · '이미 끝난 일'은 흐름이 BgStopNote에 넣음 (F2 '[저장] 이미 누름 - 다시 저장하지 마세요'·F1 '업무.txt 기록 끝남' 등) -> STOP 줄·오류 파일에 남음
;  - target: 누르려던 스캔 결과 영역 (오류 파일 '멈춘 순간 요소 정보'에 그 요소 - els.targets)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 안내창은 멈춤 도우미가 '[작업] 이유' + 이미 끝난 일(BgStopNote) 두 줄, 제목 끝 '확인 = 다시 시작' (단계는 로그·오류 파일에)
StopForBgClickFail(target, why) {
    StopMacro("누르지 못함 - " why
        , { reload: true, boxTitle: "작업 멈춤", els: { hwnd: WinExist("A"), targets: IsObject(target) ? [target] : [] }, todo: "화면 확인 뒤 남은 일은 직접" })
}

; 클릭 앞뒤로 다른 창이 앞에 있을 때: 그 창에 입력이 들어가지 않도록 안내창 후 비상 중지 (클립보드 복원 + 리로드)
;  - 기록에는 그 창의 프로그램/종류만 (창 제목은 고객 정보가 있을 수 있어 남기지 않음 - v6 그대로)
;  - beforeClick = true: 누르기 전에 이미 크롬이 아닌 창이 앞에 있음 (백그라운드 클릭 전 확인 - SafeClick)
;  - v7 (2026-10-23, 결정 c20 두기 + 명세 2장 1): 멈춤 한 길(StopMacro reload)로
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 안내창은 '[작업] 이유(앞 창 프로그램)' + 이미 끝난 일(없으면 할 일 '그 창을 옮기거나 닫은 뒤 다시') 두 줄,
;    제목 끝 '확인 = 다시 시작' (멈춤 도우미 - 7.4.0 점검)
StopForFocusLost(nowHwnd, beforeClick := false) {
    info := "알 수 없음"
    try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
    StopMacro((beforeClick ? "포커스 잃음(클릭 전) - 앞 창 " : "포커스 잃음(클릭 뒤) - 앞 창 ") info
        , { reload: true, boxTitle: "작업 창 포커스 잃음", hwnd: nowHwnd, todo: "그 창을 옮기거나 닫은 뒤 다시 실행" })
}

; ##########################################################
; ## [라이브러리 L6] 크롬 UIAutomation 화면 읽기·누르기 엔진 (LogOnce · UIAEl · UIAScan · UIAHelper)
; ##########################################################
;  - v7 (2026-10-23, 3단계 - design_review 2장 B7·B8 / design_uia 2장 / design_core 1.6·5장):
;    · 화면 이름·업무 실측 위치가 없는 범용 엔진만 둠 (2026-10-24 8단계에서 실행 파일 [파트 2]를 통째로 이 라이브러리로 옮김)
;    · 화면 이름·실측 위치가 든 흐름 전용 스캔은 실행 파일 [파트 2] 화면별 스캔 클래스 (design_split 7장)
;    · 엔진은 실행 파일 쪽 이름(화면별 스캔 클래스·흐름 전역)을 쓰지 않음 (Log·MaskDigits·OptGet·GetWinRect 등 라이브러리 공통 함수만)
;  - UIA-v2(Descolada)에서 가져온 것 (명세 2장 5 - 사용자 '추천대로'):
;    ① 상태 값을 목록과 한 번에 받기: 캐시 요청 종류(CacheReq "base"/"state"/"dump") - '패턴 있음' 속성까지 함께 받아 v6의 '패턴 없음 = -1' 판정이 그대로
;       (스위치 stateCacheOK - 개발 PC 크롬 비교 시험(10단계) 전에는 false = 모든 상태 읽기가 실시간, v6와 같음)
;    ② 요소 감싸개(UIAEl)·스캔 결과(UIAScan)·조건/패턴/목록은 ComValue: 다 쓰면 저절로 놓임 (손으로 놓는 ObjRelease 줄이 없음 - 해제 두 번·빠짐 막기)
;       남는 손 해제는 UIAEl.__Delete·UIAEl.Borrow·WakeChromeAccessibility(oleacc 객체 - 검토 지적 #35)뿐
;  - 가져오지 않음: UIA-v2 Click() 순서(실측으로 정한 ClickAction 순서 유지), 기본 시간 한도(우리 3초·5초), 크롬 깨우기(우리 150ms 한도)

; 같은 글은 실행 동안 1번만 로그 (조건 필터를 못 만듦 등 - 매 스캔 같은 줄이 쌓이지 않게, design_review B22-5)
LogOnce(text) {
    static done := Map()
    if done.Has(text)
        return
    done[text] := true
    Log(text)
}

; ==========================================================
; [요소 감싸개 UIAEl] UIA-v2 ② (design_core 5.3 + design_review B7)
;  - 화면 요소 포인터 1개를 쥐고, 이 객체가 사라질 때 저절로 놓음 (ObjRelease 1번)
;  - UIAEl(p): "Ptr*"로 새로 받은 포인터를 넘겨받음 (AddRef 안 함) / UIAEl.Borrow(p): 남의 포인터를 오래 쥘 때만 (AddRef 한 뒤 감쌈)
;  - Ptr 속성이 있어 ComCall의 대상·"Ptr" 인자로 객체를 그대로 넘김 (예: ComCall(21, el, "Int*", &ct))
;  - 이름으로 읽기: el.Name·el.CT(종류)·el.Cls(클래스)·el.Off(화면 밖)·el.Rect(영역 + ref = 이 감싸개)·el.Enabled·el.Hwnd
;    (Name·CT·Cls·Off·Rect는 스캔 캐시 값 우선, 없으면 실시간 - v6 GetName 등과 같음 / Enabled·Hwnd는 실시간·상태 캐시)
;  - sc: 상태 캐시 요청(CacheReq "state"·"dump")으로 받은 요소 (UIA-v2 ① - stateCacheOK일 때만 그 캐시 상태를 읽음)
;  - 규칙: 감싸개는 늘 참 -> '없음'은 0으로 돌려줌 / 감싸개의 Ptr을 숫자로 꺼내 따로 쥐지 않음 (결과에는 감싸개 자체를 담음)
; ==========================================================
class UIAEl {
    __New(p, sc := false) {
        this.Ptr := p, this.sc := sc
    }
    static Borrow(p, sc := false) {
        ObjAddRef(p)
        return UIAEl(p, sc)
    }
    __Delete() {
        if (this.Ptr)
            ObjRelease(this.Ptr)
    }
    Name    => UIAHelper.GetName(this)
    CT      => UIAHelper.GetControlType(this)
    Cls     => UIAHelper.GetClassName(this)
    Off     => UIAHelper.GetIsOffscreen(this)
    Rect    => UIAHelper.GetRect(this)
    Enabled => UIAHelper.GetEnabled(this)
    Hwnd    => UIAHelper.GetHwnd(this)
}

; ==========================================================
; [스캔 결과 UIAScan] UIA-v2 ② - UIAHelper.Scan이 돌려줌
;  - sc.ok: 요소 1개 이상 받음 / sc.n: -1 읽기 실패 / 0 정상 스캔인데 조건에 맞는 요소 없음 / 받은 개수 (c48 - '읽기 실패'와 '없음' 구분)
;  - for el in sc / for i, el in sc: 열거할 때마다 그 칸의 요소를 UIAEl로 감싸 줌 (다 쓴 요소는 저절로 놓이고, 변수·결과에 담은 요소는 쥔 동안 살아 있음)
;    · 같은 sc를 두 번 열거해도 됨 (목록을 쥐고 있음 - 예: ScanF2Entry의 연필 판정 + 서랍 판정)
;  - 루트·목록은 ComValue로 쥐어 sc가 사라질 때 저절로 놓임
;  - UIAScan(0, 목록, 개수, sc): 스캔이 아닌 곳(웹 문서 고르기·안쪽 요소)에서 받은 목록도 같은 방식으로 열거 (목록에서 꺼내는 곳은 여기 한 곳뿐)
; ==========================================================
class UIAScan {
    __New(root := 0, arr := 0, n := -1, sc := false) {
        this.root := root, this.arr := arr, this.n := n, this.sc := sc
        this.ok := (arr && n > 0) ? true : false
    }
    __Enum(nv) {
        i := 0, arr := this.arr, len := this.ok ? this.n : 0, sc := this.sc
        Next(&a, &b := 0) {
            while (i < len) {
                p := 0
                try ComCall(4, arr, "Int", i, "Ptr*", &p)           ; IUIAutomationElementArray::GetElement (새 참조 -> 감싸개가 놓음)
                i++
                if (!p)
                    continue
                if (nv == 1)
                    a := UIAEl(p, sc)
                else
                    a := i, b := UIAEl(p, sc)
                return true
            }
            return false
        }
        return Next
    }
}

; ==========================================================
; [UIAHelper] Chrome UIAutomation (IUIAutomation COM) 순수 직접 제어 엔진 (v4 핵심)
;  - 별도 크롬 실행 옵션이나 이미지(FindText)/픽셀(PixelSearch) 없이 DOM 접근성 트리로 100% 직접 제어
;  - 소프트폰 무활성화 백그라운드 제어, 무클립보드 고객정보 추출, 전 화면 요소 실시간 스캔
;  - v7: 화면 읽기(Scan)·값/상태 읽기·누르기(ClickElement)·스크롤 요청·오류 파일 요소 정보(DumpEls)만 (흐름 전용 스캔은 실행 파일의 화면별 스캔 클래스)
; ==========================================================
class UIAHelper {
    static uia       := 0        ; IUIAutomation (ComObject - 스크립트가 끝날 때까지 쥠)
    static creqs     := Map()    ; 캐시 요청 kind -> ComValue (CacheReq - 처음 쓸 때 만듦, 끝날 때까지 쥠)
    static WokenMap  := Map()
    static conds     := Map()    ; 조건 필터 캐시 (ControlType 조합 / 이름 있음) -> ComValue (끝날 때까지 쥠)
    static rawWalker := 0        ; 부모 요소를 거슬러 올라가는 트리 탐색기 (RawViewWalker - ComValue, 처음 쓸 때 받음)
    static lastLen   := -1       ; 마지막 Scan의 n (-1 = 읽기 실패 / 0 = 정상 스캔인데 조건에 맞는 요소 없음 / 받은 개수)
    static lastHwnd  := 0        ; 마지막 Scan에 넘긴 창 (DumpEls '같은 창의 직전 스캔이 읽기 실패면 덤프 생략' 규칙 - 검토 지적 #15·#40, design_uia 2.9 규칙 7)
                                 ;  (한계: 모든 스캔이 함께 쓰는 값이라 그 사이 끼어든 타이머 스캔 결과로 판단할 수 있음 - v6 못 찾음 후보 기록과 같음)
    ; [결정 읽기용 마지막 화면 읽기] 2026-10-26 오류 파일 '결정 읽기' 장 (ErrDecisionLines) - 멈추기로 판단할 때 본 화면이 어느 읽기였는지
    ;  - 이름표 '진단'(오류 파일 요소 정보의 다시 읽기 - DumpByType)은 이 값을 바꾸지 않음 (점검 G1: 같은 작업의 다음 기록이 앞 기록의 진단 읽기를
    ;    판단 화면으로 적지 않게) / 위 lastLen·lastHwnd는 진단 읽기도 채움 ('같은 창 직전 읽기 실패면 생략' 규칙 그대로)
    static decTag    := ""       ; 이름표 (Scan 셋째 인자)
    static decTick   := 0        ; 읽기가 끝난 시각 (A_TickCount - 0 = 이 실행에서 아직 읽지 않음)
    static decLen    := -1       ; 받은 개수 (lastLen과 같은 뜻)
    static decHwnd   := 0        ; 넘긴 창
    ; [UIA-v2 ① 스위치] 상태 캐시 값을 읽을지 (false = 모든 상태 읽기가 실시간 - v6와 같음)
    ;  - 10단계 개발 PC 크롬 읽기 전용 비교 시험(캐시 값 vs 실시간 값)에서 '다름 0'일 때만 true로 바꿈 (명세 2장 5: 다르거나 못 받으면 실시간)
    ;  - false인 동안은 "state" 스캔도 기본 캐시("base")로 받음 (쓰지 않는 상태 값을 받느라 스캔이 느려지지 않게 - KindOf)
    ;  - 2026-10-24 10단계: 개발 PC 크롬이 꺼져 있어 비교 시험을 못 함 -> false 그대로 (시험 파일은 v7 작업 폴더 tests\uia_cache_test_v7.ahk - 서랍을 연 상담 화면에서 돌림)
    ;  - 최적화 ENG-7 (2026-10-24): 여기는 기본값(false)만 - 실제 값은 실행 파일 시작부 '[엔진 스위치]'에서 정함
    ;    (켜거나 되돌릴 때 실행 파일만 다시 붙이면 됨 - 이 줄은 고치지 않음)
    static stateCacheOK := false
    ; [오류 파일 라벨 허용 목록] v7 (2026-10-23, 명세 2장 1) - 오류 파일 요소 정보·커서 확인 기록에서 이름을 그대로 적어도 되는 화면 라벨
    ;  - 실행 파일이 시작 때·설정을 다시 읽을 때 SetLabels(ScreenLabels(), ScreenLabelPrefixes())로 넘김 (화면 이름이 바뀌면 실행 파일만 고침)
    static labels   := Map()     ; 정확히 같은 이름 -> true
    static prefixes := []        ; 앞부분 이름 (그 뒤는 길이만)

    ; 창 영역 묶음 (서랍 판정 기준선용) - v7: 웹 배율(s)을 뺌 (결정 c18 - 업무 PC 배율 1.0 상수)
    ;  (v6는 여기에 웹 화면 배율 계산과 그 배율을 담은 영역 묶음이 있었음)
    static Geo(hwnd) {
        r := GetWinRect(hwnd)
        return { left: r[1], top: r[2], right: r[3], bottom: r[4] }
    }

    ; ----------------------------------------------------------
    ; [준비] UIA 객체 + 기본 캐시 요청 + 호출 시간 한도 (design_uia 2.1)
    ;  - v7 (결정 c33 빼기): 캐시 요청을 못 만들면 캐시 없는 느린 스캔으로 몰래 돌지 않고 '화면 읽기 준비 실패' (로그 1번)
    ;    -> 모든 스캔이 읽기 실패(-1) -> 호출부가 그 단계에서 멈춤 (멈춤 이유·오류 파일에 남음) / 다음 호출 때 다시 시도
    ;    (v6의 조건 필터 자체 점검·전체 스캔(True 조건) 대체 길도 뺌 - 조건을 못 만들면 그 스캔이 읽기 실패)
    ;  - uia는 마지막에 넣음 (도중에 실패하면 반쯤 준비된 상태로 남지 않게)
    ; ----------------------------------------------------------
    static Init() {
        static failLogged := false
        if (this.uia)
            return true
        uia := 0, cr := 0
        try {
            ; CLSID_CUIAutomation = {FF48DBA4-60EF-4201-AA87-54103EEF594E} / IID_IUIAutomation = {30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}
            ;  [7.1.0 결정 - 사용자 '추천'(2026-10-26)] 예전 CUIAutomation 객체 그대로 = 호출 시간 한도 없음 (크롬 응답을 끝까지 기다림)
            ;  - 이 객체는 IUIAutomation2를 주지 않아 v6부터 '연결 3초·요청 5초' 한도(c48)가 한 번도 걸리지 않았음(업무 PC 점검 모드 E0-1)
            ;  - CUIAutomation8 {E22AD333-B25F-460C-83D0-0581107395C9}로 한도를 켜 보았으나(개발 PC에서 3초·5초 걸림 확인) 고친 부분 점검에서,
            ;    이 코드는 '요청은 답이 올 때까지 기다린다'는 전제라 시간 초과 실패를 '없음·빈 값·안 눌림'으로 읽는 곳이 확인됨
            ;    (붙여넣기 확인이 곧바로 '확인할 수 없는 칸'이 되어 클립보드를 일찍 되돌림 / 누름 시간 초과 뒤 다음 동작을 또 보내 두 번 눌림 /
            ;     값 읽기 실패가 빈 값으로) -> 한도를 켜려면 시간 초과(0x80131505)를 따로 가려 '응답 없음 - 기록하고 멈춤'으로 보내는 엔진 고침이 먼저
            ;  - 한도가 없어도 크롬이 멈추면 오래 기다릴 뿐 잘못 누르지는 않음 (멈추는 일은 드묾)
            uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
            ; [c34 속도] 기본 캐시 요청: 이름·종류·클래스·화면밖·영역을 목록 요청 1번에 함께 받음
            ;  (업무 PC 상담 화면 요소 약 3천 개 - 없으면 스캔 1회가 수백 ms~수 초로 늘어 모든 조건 대기가 느려짐 / 실측 검증: 개수·값 100% 일치)
            cr := this.NewCacheReq(uia, "base")
        }
        if (!cr) {
            if (!failLogged)
                Log("UIA  화면 읽기 준비 실패 (UIA·캐시 요청)"), failLogged := true
            return false
        }
        ; [c48 호출 시간 한도] 7.1.0: 쓰지 않음 (위 객체 설명 - 시간 초과를 따로 가리는 엔진 고침 전에는 켜지 않음)
        ;  (예전 코드는 IUIAutomation2로 연결 3초·요청 5초를 넣으려 했지만 이 객체에서는 늘 '미지원'이었음 - 같은 동작이라 줄만 정리)
        Log("UIA  호출 시간 한도 쓰지 않음 (크롬 응답을 끝까지 기다림 - 7.1.0 결정)")
        this.creqs["base"] := cr
        this.uia := uia
        return true
    }

    ; ----------------------------------------------------------
    ; [캐시 요청 종류] UIA-v2 ① (design_core 5.2 + design_review B7)
    ;  - "base" : 30005 이름, 30003 종류, 30012 클래스, 30022 화면밖, 30001 영역 (v6 그대로 - 모든 스캔)
    ;  - "state": base + 30010 사용가능, 30036+30079 선택, 30041+30086 체크, 30028+30070 펼침, 30102 aria
    ;            ('패턴 있음' 속성(30036·30041·30028)을 함께 받아야 v6의 '패턴 없음 = -1'과 같은 판정 - core 시험 t9:
    ;             패턴이 없는 요소도 상태 값은 '기본값'(선택 거짓·토글 2·펼침 3)으로 옴)
    ;            쓰는 곳: 서랍 목록 행(실행 파일 ScanDrawerTreeColumn) / 추천 창 체크 칸(InnerTarget) - 좁은 스캔에서 여러 요소의 상태를 읽는 곳만
    ;  - "dump" : state + 30031·30035·30090·30043 '패턴 있음' + 30101 ARIA 역할 (오류 파일 요소 정보 - 값 30045는 넣지 않음: 칸 값은 고객 정보)
    ;            (30101은 사용자 요청 2026-10-24: 요소 줄·부모 줄에 역할을 적어 무엇을 잘못 잡았는지 가림 - 부모도 이 캐시로 받아 왕복이 늘지 않음)
    ;  - 값(30045) 캐시 종류는 두지 않음 (GetValue는 늘 실시간 - 값 칸은 고객 정보, design_review B7)
    ; ----------------------------------------------------------
    static CacheProps(kind) {
        static pBase  := [30005, 30003, 30012, 30022, 30001]
        static pState := [30010, 30036, 30079, 30041, 30086, 30028, 30070, 30102]
        static pDump  := [30031, 30035, 30090, 30043, 30101]
        props := pBase.Clone()
        if (kind == "state" || kind == "dump")
            props.Push(pState*)
        if (kind == "dump")
            props.Push(pDump*)
        return props
    }
    static NewCacheReq(uia, kind) {
        p := 0
        try ComCall(20, uia, "Ptr*", &p)                            ; IUIAutomation::CreateCacheRequest
        if (!p)
            return 0
        cr := ComValue(13, p)
        try {
            for pid in this.CacheProps(kind)
                ComCall(3, cr, "Int", pid)                          ; IUIAutomationCacheRequest::AddProperty
        } catch
            return 0                                                ; cr은 저절로 놓임
        return cr
    }
    static CacheReq(kind := "base") {
        if this.creqs.Has(kind)
            return this.creqs[kind]
        if !this.Init()
            return 0
        if this.creqs.Has(kind)                                     ; Init이 방금 "base"를 만듦
            return this.creqs[kind]
        return this.creqs[kind] := this.NewCacheReq(this.uia, kind)
    }
    ; 실제로 쓸 캐시 종류 - 스위치(stateCacheOK)가 꺼져 있으면 "state"도 "base" (읽지 않을 상태 값을 받지 않음)
    static KindOf(kind) => (kind == "state" && !this.stateCacheOK) ? "base" : kind

    ; ----------------------------------------------------------
    ; [조건 필터 스캔] 각 스캔 함수가 실제로 쓰는 종류(ControlType)나 '이름 있는 요소'만 크롬에서 받아옴 (c34 두기)
    ;  - 크롬이 조건에 맞지 않는 요소의 이름/좌표 계산·전송을 건너뛰어 스캔 1회가 짧아짐
    ;  - 각 함수의 판정 루프는 그대로 두므로 결과·순서(문서 순서)·첫 일치 항목이 기존과 같음
    ;  - 조건을 만들지 못하면 0 -> Scan이 읽기 실패로 처리 (v7 결정 c33: 전체 스캔으로 대신하지 않음)
    ;  - 조건은 ComValue로 conds에 쥠 (스크립트가 끝날 때까지 - 손으로 놓지 않음)
    ; ----------------------------------------------------------
    static MakePropCond(pid, v) {          ; v = VARIANT 24바이트 버퍼 / 반환 ComValue (실패하면 예외)
        c := 0
        if (A_PtrSize = 8)
            ComCall(23, this.uia, "Int", pid, "Ptr", v, "Ptr*", &c)      ; CreatePropertyCondition (64비트: VARIANT 주소 전달)
        else
            ComCall(23, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Ptr*", &c)
        if (!c)
            throw Error("조건을 만들지 못함")
        return ComValue(13, c)
    }

    ; ControlType(30003) 조건 (여러 개면 OR). 실패하면 0 (그 스캔은 읽기 실패)
    static CondCT(types*) {
        if !this.Init()                    ; 인자 계산이 Init보다 먼저 실행되는 첫 스캔에서 0이 영구 저장되는 것 방지
            return 0
        key := "ct"
        for t in types
            key .= "," t
        if this.conds.Has(key)
            return this.conds[key]
        cond := 0
        try {
            for t in types {
                v := Buffer(24, 0), NumPut("UShort", 3, v, 0), NumPut("Int", t, v, 8)   ; VT_I4
                c := this.MakePropCond(30003, v)
                if (!cond) {
                    cond := c
                } else {
                    o := 0
                    ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)          ; CreateOrCondition (앞 조건·c는 저절로 놓임)
                    if (!o)
                        throw Error("OR 조건을 만들지 못함")
                    cond := ComValue(13, o)
                }
            }
        } catch {
            cond := 0
        }
        return this.conds[key] := cond
    }

    ; NOT(Name == "") : 이름이 있는 요소만
    static CondNameNotEmpty() {
        if !this.Init()
            return 0
        if this.conds.Has("name")
            return this.conds["name"]
        cond := 0
        bstr := DllCall("oleaut32\SysAllocString", "WStr", "", "Ptr")
        try {
            v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)   ; VT_BSTR
            c := this.MakePropCond(30005, v)
            o := 0
            ComCall(31, this.uia, "Ptr", c, "Ptr*", &o)                             ; CreateNotCondition
            cond := o ? ComValue(13, o) : 0
        } catch {
            cond := 0
        }
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return this.conds["name"] := cond
    }

    ; FindFirst로 조건에 맞는 요소가 있는지만 확인 (scope 1 = 요소 자신 / 4 = 하위 전체) - 찾은 요소는 감싸 바로 놓음
    static HasMatch(el, scope, cond) {
        f := 0
        if (el && cond)
            try ComCall(5, el, "Int", scope, "Ptr", cond, "Ptr*", &f)
        if (!f)
            return false
        found := UIAEl(f)                  ; 있는지만 봄 (함수가 끝나며 놓임)
        return true
    }

    ; 창 핸들의 루트 요소 (IUIAutomation::ElementFromHandle = vtable 6) -> UIAEl 또는 0
    static ElementFromHandle(hwnd) {
        p := 0
        if (hwnd && this.Init())
            try ComCall(6, this.uia, "Ptr", hwnd, "Ptr*", &p)
        return p ? UIAEl(p) : 0
    }
    ; 요소 목록의 개수 (IUIAutomationElementArray::get_Length = vtable 3) - 목록이 0이거나 못 읽으면 0
    static ArrLen(arr) {
        n := 0
        if (arr)
            try ComCall(3, arr, "Int*", &n)
        return n
    }

    ; 하위 요소 목록 (캐시 요청과 함께 1번에 - FindAllBuildCache) / 반환 ComValue 목록 또는 0
    ;  - cond: 조건 필터 (0이면 받지 않음 - c33: 전체 스캔으로 대신하지 않음)
    ;  - kind: 캐시 종류 (CacheReq) - v7 (c33): 캐시 FindAll이 실패하면 캐시 없는 FindAll로 다시 받지 않음
    ;          (덤으로 응답 없는 크롬에서 요청 한도 5초를 두 번 기다리던 일이 없어짐)
    static FindAllElements(rootEl, cond, kind := "base") {
        if (!rootEl || !cond)
            return 0
        if !(cr := this.CacheReq(this.KindOf(kind)))
            return 0
        p := 0
        try ComCall(8, rootEl, "Int", 4, "Ptr", cond, "Ptr", cr, "Ptr*", &p)   ; FindAllBuildCache(TreeScope_Descendants=4)
        return p ? ComValue(13, p) : 0
    }

    ; 크롬 접근성 깨우기 (같은 렌더 화면은 3초에 1회만 / force = 트리가 비어 보일 때 즉시 다시 깨움) - c48 두기 (v6 그대로)
    ;  - 스캔 자체(ElementFromHandle + FindAll)도 접근성 사용이라 크롬이 접근성을 켠 상태로 유지됨
    ;    -> 매 스캔마다 창 메시지·COM 왕복을 반복하던 비용 제거
    ;  - [강제 종료 방지] 검토 지적 #35 (2026-10-22): oleacc.dll을 처음 한 번 LoadLibrary로 올려 두고 내리지 않음 (static - 첫 호출 때 1번만)
    ;    DllCall은 미리 올라와 있지 않은 DLL을 호출 뒤 바로 내림 -> 아래 AccessibleObjectFromWindow가 돌려준 객체의 코드가 사라져
    ;    그 객체를 해제(ObjRelease)하는 순간 try로도 못 막는 메모리 오류로 스크립트가 꺼짐
    ;    (개발 PC 시험: UIA를 초기화하지 않고 부르면 재현 / uia_test Wake와 같은 방식)
    ;  - 이 함수의 accObj 해제(ObjRelease)는 감싸개로 바꾸지 않음 (oleacc 모듈 수명 문제 - design_core 5.3 규칙 10)
    static WakeChromeAccessibility(chromeHwnd, force := false) {
        static oleaccMod := DllCall("LoadLibrary", "Str", "oleacc", "Ptr")   ; 검토 지적 #35 - 올려 두기만 함 (FreeLibrary 하지 않음)
        if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
            return 0
        renderHwnd := 0
        try renderHwnd := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd)   ; 활성 탭마다 다를 수 있어 매번 확인
        targetHwnd := renderHwnd ? renderHwnd : chromeHwnd
        last := this.WokenMap.Has(targetHwnd) ? this.WokenMap[targetHwnd] : 0
        if (!force && last && (A_TickCount - last) < 3000)
            return targetHwnd
        try {
            res := 0
            ok := DllCall("SendMessageTimeoutW", "Ptr", targetHwnd, "UInt", 0x003D, "Ptr", 0, "Ptr", 1, "UInt", 0x0002, "UInt", 150, "Ptr*", &res, "Ptr")
            if (!ok) {
                ; 크롬이 150ms 안에 응답하지 않음(바쁨/멈춤) -> 시간 한도 없는 접근성 객체 요청은 건너뛰고 1초 뒤 다시 깨움
                ;  (실패를 '깨움'으로 기록해 3초 동안 깨우기 없이 빈 스캔이 반복되던 것 방지 / 매 스캔 반복 깨우기는 피함)
                this.WokenMap[targetHwnd] := A_TickCount - 2000
                Log("UIA  크롬 접근성 깨우기 응답 없음 (1초 뒤 다시 시도)")
            } else {
                ; IAccessible 객체 요청은 '크롬(chrome.exe)'의 렌더 화면(Chrome_RenderWidgetHostHWND)에만 수행
                ;  - 다른 크롬 엔진 앱(Electron 등)이나 렌더 화면이 아닌 창에서는 돌려받은 객체 해제 시
                ;    메모리 접근 오류로 스크립트 전체가 강제 종료될 수 있음 (try로도 막을 수 없는 치명적 오류, 실측 확인)
                ;  - 나중에 허용 브라우저(IsBrowserExe)를 넓히더라도 이 요청은 크롬 전용으로 둠
                isChrome := false
                try isChrome := (WinGetProcessName("ahk_id " chromeHwnd) = "chrome.exe")
                if (renderHwnd && isChrome) {
                    iid := Buffer(16, 0)
                    DllCall("ole32\CLSIDFromString", "WStr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr", iid)
                    accObj := 0
                    if (DllCall("oleacc\AccessibleObjectFromWindow", "Ptr", targetHwnd, "UInt", 0xFFFFFFFC, "Ptr", iid, "Ptr*", &accObj) == 0 && accObj)
                        ObjRelease(accObj)
                }
                this.WokenMap[targetHwnd] := A_TickCount   ; 마지막으로 깨운 시각
            }
            if (!last)
                Sleep(60)                                ; 처음 1회 대기는 기존과 같음 (100ms 이하 - 고정 대기 결정 대상 아님)
        }
        return targetHwnd
    }

    ; ----------------------------------------------------------
    ; [화면 스캔 1회] 모든 흐름 스캔(실행 파일 화면별 스캔)이 부름 - 읽기만 함 (클릭·포커스·스크롤 없음)  (design_uia 2.5 + design_review B7)
    ;  - cond: 조건 필터 (CondCT / CondNameNotEmpty 결과 - 0이면 읽기 실패로 처리, c33)
    ;  - tag : 스캔 이름 (웹 문서 전환 로그에만 씀 - v7 결정 c10으로 스캔 종류별 집계·느린 스캔 줄은 없어짐)
    ;  - kind: 캐시 종류 (CacheReq - "base" 기본 / "state" 좁은 스캔에서 여러 요소의 상태를 읽을 때 / "dump" 오류 파일)
    ;  - 반환 UIAScan: sc.ok / sc.n (-1 읽기 실패 / 0 정상 스캔인데 조건에 맞는 요소 없음 / 받은 개수 - c48) / for el in sc
    ;  - lastLen·lastHwnd를 매번 채움 (DumpEls의 '같은 창 직전 스캔 실패면 덤프 생략' 규칙)
    ;    + decTag·decTick·decLen·decHwnd (2026-10-26 오류 파일 '결정 읽기' 장 - ErrDecisionLines / 이름표 '진단'이면 그대로 둠 - 점검 G1)
    ;    (네 값은 한 문장에서 함께 - 점검 L3: 문장 사이에 끼어든 타이머 읽기와 섞이지 않게)
    ;  - v7에서 달라진 가지 (design_uia 2.5 표 - c32·c33·w49):
    ;    · 렌더 창 루트를 못 받으면 크롬 창 전체로 대신 읽지 않음 / 조건 검색이 실패하면 전체 스캔으로 대신하지 않음 (c33)
    ;    · 렌더 창이 비어 보이면 그 자리에서 120ms 쉬고 다시 읽지 않음 (c32·w49) -> 바로 웹 문서(c31 두기), 못 쓰면 깨우기만 하고 -1
    ;      (다시 읽기는 호출부 조건 대기의 다음 회차가 맡음 / 감시 타이머는 다음 틱이 다시 읽음)
    ; ----------------------------------------------------------
    static Scan(hwnd, cond, tag := "", kind := "base") {
        t := (tag != "") ? tag : "기타"
        sc := this.ScanInner(hwnd, cond, t, this.KindOf(kind))
        if (t == "진단")                                  ; 오류 파일 요소 정보의 다시 읽기 - 결정 읽기 값은 그대로 (G1)
            this.lastLen := sc.n, this.lastHwnd := hwnd  ; 끝에서 한 번에 (도중에 끼어든 다른 스캔이 바꿨어도 이번 결과와 짝을 맞춤)
        else
            this.lastLen := sc.n, this.lastHwnd := hwnd, this.decLen := sc.n, this.decHwnd := hwnd, this.decTag := t, this.decTick := A_TickCount
        return sc
    }
    static ScanInner(hwnd, cond, tag, kind) {
        if !this.Init()
            return UIAScan()                                     ; ok false, n -1
        if (!cond) {                                             ; [c33] 조건을 못 만들었으면 전체 스캔으로 대신하지 않음
            LogOnce("UIA  조건 필터를 만들지 못해 화면 읽기 실패로 처리")
            return UIAScan()
        }
        targetHwnd := this.WakeChromeAccessibility(hwnd)         ; 렌더 창 (없으면 넘겨받은 창) - 웹 문서로 읽던 창이어도 깨우기는 그대로 (3초에 1회)
        if (!targetHwnd)
            return UIAScan()
        if !(root := this.ElementFromHandle(targetHwnd))        ; [c33] 렌더 창 루트를 못 받으면 크롬 창 전체로 대신 읽지 않음
            return UIAScan()
        if !(arr := this.FindAllElements(root, cond, kind))     ; [c33] 조건 검색이 실패하면 전체 스캔으로 대신하지 않음
            return UIAScan()
        len := this.ArrLen(arr)
        ; 트리가 비어 보임(크롬 접근성 꺼짐/탭 전환 직후) - 필터 스캔은 결과가 적은 게 정상일 수 있어 단추가 하나라도 있으면 '켜짐' (TreeFilled)
        emptyTree := !this.TreeFilled(root, len, cond)
        if (emptyTree) {
            ; [c31 두기] 렌더 창이 비었으면 최상위 창 안의 웹 문서를 같은 조건으로 읽음 (빈 트리 기준을 통과할 때만 채택)
            ;  - 렌더 창을 읽은 경우만 (렌더 창이 없어 넘겨받은 창을 읽었으면 최상위 창 = 그 창이라 생략)
            topHwnd := this.TopOf(hwnd)
            renderLen := len
            if (targetHwnd != topHwnd && this.UseTopDoc(topHwnd, cond, &root, &arr, &len, kind)) {
                emptyTree := false                               ; 실제로 읽은 루트(웹 문서)가 빈 트리 기준을 통과함 -> 정상 스캔
                if !this.TopReadMap.Has(topHwnd) {
                    this.TopReadMap[topHwnd] := true             ; 바뀔 때만 로그 (같은 상태가 이어지는 동안은 다시 남기지 않음)
                    Log("UIA  렌더 창이 비어 웹 문서에서 읽음 (" tag ": 렌더 창 " renderLen "개 -> 최상위 창의 웹 문서 " len "개"
                        . " / 렌더 창이 다시 차면 돌아감)")
                }
            } else
                this.WakeChromeAccessibility(hwnd, true)         ; 다음 읽기가 깨운 화면을 보도록 깨우기만 (기다리지 않음 - c32·w49)
        } else if (this.TopReadMap.Count) {
            ; [c31 자가 회복] 웹 문서로 읽던 창의 렌더 창이 다시 참 -> 렌더 창 결과를 쓰고 기억을 지움 (기억된 창이 없으면 GetAncestor도 안 부름)
            topHwnd := this.TopOf(hwnd)
            if (targetHwnd != topHwnd && this.TopReadMap.Has(topHwnd))
                this.ForgetTopDoc(topHwnd, tag, len)
        }
        ; [c48 스캔 실패와 빈 목록 구분] 깨워도 비었고 0개 = 읽기 실패(-1) / 단추가 있는 정상 화면의 0개 = 0 (통화 감시가 1회 실패를 '통화 끝'으로 보지 않게)
        n := (emptyTree && len == 0) ? -1 : len
        return (len > 0) ? UIAScan(root, arr, n, kind != "base") : UIAScan(0, 0, n)
    }

    ; ----------------------------------------------------------
    ; [렌더 창이 빈 크롬 -> 최상위 창 안의 웹 문서에서 읽기] 개선사항 2-1 (2026-10-22 사용자 요청 / 검토 지적 #30·#31·#33) - 결정 c31 두기 (실측 뒤 다시 정함)
    ;  - 배경: 개발 PC 크롬(버전 155)은 안쪽 화면 창(Chrome_RenderWidgetHostHWND)을 루트로 읽으면 화면 요소가 0개이고,
    ;    크롬 창 전체(최상위 창)를 루트로 읽어야만 웹 화면이 읽히는 경우가 있었음 -> 업무 PC 크롬이 이렇게 업데이트되면 F1~F4가 화면을 전혀 못 읽음
    ;  - [검토 지적 #30·#33] 최상위 창에서는 창 전체가 아니라 '웹 문서(종류 50030)' 하위만 읽음
    ;    (창 전체를 읽으면 웹 화면이 잠깐 빈 순간에도 크롬 자체 화면(제목줄 단추·주소창·탭·북마크)만으로 '정상 스캔'이 됐음)
    ;    -> 웹 문서 하위는 렌더 창에서 읽은 것과 같은 범위 (개발 PC 실측: 서랍 조건 문서 하위 114개 = 렌더 창 114개)
    ;  - [검토 지적 #31] 이 Map(최상위 창 hwnd -> true)은 '웹 문서로 읽고 있음' 표시 (로그를 바뀔 때·돌아올 때만 남기는 데 씀)
    ;    · 기억된 창도 매 스캔 먼저 렌더 창을 읽음 (빈 렌더 창 읽기는 실측 0ms) -> 차 있으면 그 결과를 쓰고 기억을 지움 (자가 회복)
    ;    · 계기 예: 개발 PC 크롬은 창이 보일 때 렌더 창이 정상이고 '최소화'하면 렌더 창이 0개로 빔 (실측) -> 최소화된 동안만 웹 문서에서 읽음
    ;  - 크롬을 다시 띄우거나 새 창이 열려 최상위 창 핸들이 바뀌면 Map에 없으므로 자연히 처음부터 다시 판정 (닫힌 창 항목은 지우지 않음 - 작음)
    ;  - 지금 두 길 유지. '한 길로'(처음부터 웹 문서만 읽기, 약 120줄 줄어듦)는 업무 PC 실측(design_uia 7장 M1) 뒤 다시 정함
    ; ----------------------------------------------------------
    static TopReadMap := Map()

    ; 받은 목록이 '비지 않았는지' (= 빈 트리가 아님 - 기존 판정 기준 그대로, 검토 지적 #30·#31에 함수로 묶음)
    ;  - 요소 5개 이상이면 찼음 / 5개 미만이면: 조건 스캔은 그 루트(el) 하위에 단추(50000)가 하나라도 있으면 찼음
    ;    (필터 스캔은 결과가 적은 게 정상일 수 있음 -> 단추가 있으면 '접근성 켜짐'으로 봄)
    ;  - el은 실제로 읽은 루트 (렌더 루트 또는 웹 문서) -> 최상위 창 루트의 크롬 자체 단추에 속지 않음
    static TreeFilled(el, n, cond) => (n >= 5) || (cond && this.HasMatch(el, 4, this.CondCT(50000)))

    ; 최상위 창 안의 '웹 문서' = 화면 안의 가장 큰 문서(종류 50030) 요소 (검토 지적 #30 / 반환 UIAEl 또는 0)
    ;  - 빠른 길: FindFirst(문서 종류, 하위 전체) = 트리 순서 첫 문서 (개발 PC 실측 15ms에 본문 문서 1920x911을 바로 찾음)
    ;  - 그 문서가 화면 밖이거나 창 넓이의 절반 미만이면(다른 작은 문서가 먼저 나온 경우) 목록에서 '화면 안의 가장 큰 문서'를 고름
    ;    (실측 31~109ms - 페이지 안 iframe 문서는 본문 문서보다 크지 않으므로 같은 크기면 먼저 나온 바깥 문서를 씀)
    ;    / 최소화된 창은 GetWinRect가 화면 전체 크기를 돌려주므로 본문 문서(복원 크기)가 그대로 통과 (개발 PC 실측)
    ;  - v7 (c33 방향): 문서 종류 조건을 못 만들면 하위 전체를 보지 않고 0 (웹 문서 읽기 안 함)
    ;  - 어떤 오류도 밖으로 넘기지 않음 / 읽기만 함 (클릭·포커스·스크롤 없음)
    static TopDocOf(topHwnd) {
        if !(tEl := this.ElementFromHandle(topHwnd))                       ; 최상위 창
            return 0
        if !(docCond := this.CondCT(50030))
            return 0
        doc := 0
        try {
            d := 0
            try ComCall(5, tEl, "Int", 4, "Ptr", docCond, "Ptr*", &d)      ; FindFirst(TreeScope_Descendants=4)
            if (d) {
                doc := UIAEl(d)
                rc := doc.Rect, wr := GetWinRect(topHwnd)
                if (doc.Off || rc.w * rc.h * 2 < (wr[3] - wr[1]) * (wr[4] - wr[2]))
                    doc := 0                                               ; 화면 밖 / 창의 절반 미만 -> 아래에서 가장 큰 문서를 고름
            }
            if (!doc) {
                best := 0
                arr := this.FindAllElements(tEl, docCond)
                for e in UIAScan(0, arr, this.ArrLen(arr)) {
                    if (e.CT == 50030 && !e.Off) {
                        r := e.Rect
                        if (r.w * r.h > best)
                            doc := e, best := r.w * r.h
                    }
                }
            }
        } catch {
            doc := 0
        }
        return doc
    }

    ; 웹 문서를 루트로 같은 조건(cond)으로 읽어, 빈 트리 기준(TreeFilled)을 통과할 때만 root·arr·len을 그 결과로 바꿈 (검토 지적 #30·#31)
    ;  - 바꿀 때 원래 root·arr(렌더 창 쪽)은 저절로 놓임 / 통과 못 하면 원래 값 그대로 -> false
    static UseTopDoc(topHwnd, cond, &root, &arr, &len, kind := "base") {
        if !(doc := this.TopDocOf(topHwnd))
            return false
        dArr := this.FindAllElements(doc, cond, kind), dLen := this.ArrLen(dArr)
        if (!dArr || !this.TreeFilled(doc, dLen, cond))
            return false
        root := doc, arr := dArr, len := dLen
        return true
    }

    ; 렌더 창이 다시 찼음 -> 웹 문서 읽기 기억을 지움 (자가 회복 - 검토 지적 #31 / 돌아올 때만 로그 1줄)
    ;  - Has 확인과 지우기 사이에 다른 스레드가 먼저 지웠을 수 있어 try (Map.Delete는 없는 키면 오류)
    static ForgetTopDoc(topHwnd, tag, n) {
        try {
            this.TopReadMap.Delete(topHwnd)
            Log("UIA  렌더 창에서 다시 읽힘 (" tag ": 요소 " n "개 / 이 크롬 창의 웹 문서 읽기 기억 지움)")
        }
    }

    ; 최상위 창 (GetAncestor GA_ROOT = 2) - 실패하면 넘겨받은 창 그대로 (개선사항 2-1)
    static TopOf(hwnd) {
        top := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr")
        return top ? top : hwnd
    }

    ; ----------------------------------------------------------
    ; [값 읽기] el은 UIAEl·ComValue·맨 포인터 모두 됨 (ComCall이 Ptr 속성을 읽음)
    ; ----------------------------------------------------------
    ; BSTR -> 문자열 + 해제 (DllCall/ComCall은 "BStr" 타입 미지원 -> Ptr*로 받아 StrGet 후 SysFreeString 해제) / 0이면 ""
    static TakeBStr(bstr) {
        if (!bstr)
            return ""
        str := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return str
    }

    ; BSTR 속성 읽기 (실시간 Current* 값)
    static GetBStrProp(el, vtableIdx) {
        bstr := 0
        if (el)
            try ComCall(vtableIdx, el, "Ptr*", &bstr)
        return this.TakeBStr(bstr)
    }

    ; [캐시 우선 읽기] FindAllBuildCache로 받은 요소는 Cached* 값(프로세스 내부)을 읽고,
    ;  캐시되지 않은 요소(부모·포커스·안쪽 요소처럼 캐시 없이 받은 요소)는 Current* 실시간 값으로 (원자료 #33 - 이 대체는 남김)
    ;  vtable: Cached Name 55 / ControlType 53 / ClassName 62 / IsOffscreen 70 / BoundingRectangle 75
    ;          Current Name 23 / ControlType 21 / ClassName 30 / IsOffscreen 38 / BoundingRectangle 43
    static ReadBStr(el, cachedIdx, currentIdx) {
        if (!el)
            return ""
        bstr := 0
        try {
            ComCall(cachedIdx, el, "Ptr*", &bstr)
        } catch {
            bstr := 0
            try ComCall(currentIdx, el, "Ptr*", &bstr)
        }
        return this.TakeBStr(bstr)
    }

    static ReadInt(el, cachedIdx, currentIdx, def := 0) {
        if (!el)
            return def
        v := def
        try {
            ComCall(cachedIdx, el, "Int*", &v)
        } catch {
            v := def
            try ComCall(currentIdx, el, "Int*", &v)
        }
        return v
    }

    static GetName(el)        => this.ReadBStr(el, 55, 23)        ; Name
    static GetControlType(el) => this.ReadInt(el, 53, 21, 0)      ; ControlType
    static GetClassName(el)   => this.ReadBStr(el, 62, 30)        ; ClassName

    ; 화면 밖(스크롤/숨김) 요소 여부 (IsOffscreen, 캐시 우선)
    static GetIsOffscreen(el) {
        if (!el)
            return true
        return this.ReadInt(el, 70, 38, 0) ? true : false
    }

    ; 창 핸들 (get_CurrentNativeWindowHandle = vtable 36 - 크롬 화면 창·브라우저 창 요소만 0이 아님, 실시간)
    static GetHwnd(el) {
        hw := 0
        if (el)
            try ComCall(36, el, "Ptr*", &hw)
        return hw
    }

    ; 요소 영역 { x, y, w, h, cx, cy, ref }
    ;  - ref: 그 요소 (v7 UIA-v2 ②: UIAEl이면 그 감싸개 자신 - AHK 객체 참조로 살아 있음 / 맨 포인터면 AddRef 해서 감쌈 = v6 요소 참조 객체와 같은 수명)
    ;    -> 이 영역을 SafeClick의 target으로 넘기면 좌표로 다시 찾지 않고 그 요소에 바로 누름 동작을 보냄 (백그라운드 클릭 - ClickElement)
    ;    (v6의 요소 참조 객체(p·ct)는 없앰 - 종류가 필요하면 rc.ref.CT)
    static GetRect(el) {
        if (!el)
            return { x: 0, y: 0, w: 0, h: 0, cx: 0, cy: 0 }
        rect := Buffer(16, 0)
        try {
            ComCall(75, el, "Ptr", rect)  ; get_CachedBoundingRectangle
        } catch {
            try ComCall(43, el, "Ptr", rect) ; get_CurrentBoundingRectangle
        }
        left   := NumGet(rect, 0, "Int")
        top    := NumGet(rect, 4, "Int")
        right  := NumGet(rect, 8, "Int")
        bottom := NumGet(rect, 12, "Int")
        w := right - left
        h := bottom - top
        return { x: left, y: top, w: w, h: h, cx: left + (w // 2), cy: top + (h // 2)
               , ref: (el is UIAEl) ? el : UIAEl.Borrow(IsObject(el) ? el.Ptr : el) }
    }

    ; ----------------------------------------------------------
    ; [상태 읽기] UIA-v2 ① (design_core 5.2 초안) - 상태 캐시 스캔에서 온 요소면 캐시 먼저, 아니면 v6 실시간 코드 그대로
    ;  실시간 읽기로 가는 조건 (하나라도): 스위치 stateCacheOK 꺼짐 / 상태 캐시 스캔에서 온 요소가 아님(맨 포인터·base 스캔·부모·포커스)
    ;   / GetCachedPropertyValue 실패(캐시에 없음 E_INVALIDARG·요소 사라짐) / 값 형식이 BOOL·I4·BSTR이 아님(VT_UNKNOWN '지원 안 함'·VT_EMPTY)
    ;  - 캐시 값은 스캔한 순간의 값 -> 누른 뒤 같은 요소를 다시 확인하는 곳은 live = true (반드시 실시간 - 소프트폰 체크·ClickAction '이미 선택됨')
    ; ----------------------------------------------------------
    static UseState(el) => (this.stateCacheOK && (el is UIAEl) && el.sc)
    ; VARIANT 하나 읽기 -> 성공 true (v: VT_BOOL 1/0 · VT_I4 숫자 · VT_BSTR 글자) / 그 밖은 false / 읽은 뒤 VariantClear (BSTR·IUnknown 해제)
    static VarRead(b, &v) {
        v := "", ok := true
        switch NumGet(b, 0, "UShort") {
            case 11: v := NumGet(b, 8, "Short") ? 1 : 0          ; VARIANT_TRUE = -1
            case 3:  v := NumGet(b, 8, "Int")
            case 8:  v := (p := NumGet(b, 8, "Ptr")) ? StrGet(p, "UTF-16") : ""
            default: ok := false
        }
        DllCall("oleaut32\VariantClear", "Ptr", b)
        return ok
    }
    ; 캐시된 속성 (캐시 요청에 없으면 E_INVALIDARG로 실패 -> false = 호출부가 실시간으로)
    static CachedProp(el, pid, &v) {
        v := ""
        b := Buffer(24, 0)
        try ComCall(12, el, "Int", pid, "Ptr", b)                   ; IUIAutomationElement::GetCachedPropertyValue
        catch
            return false
        return this.VarRead(b, &v)
    }
    static LiveProp(el, pid, &v) {
        v := ""
        b := Buffer(24, 0)
        try ComCall(10, el, "Int", pid, "Ptr", b)                   ; IUIAutomationElement::GetCurrentPropertyValue
        catch
            return false
        return this.VarRead(b, &v)
    }
    ; (최적화 ENG-7 2026-10-24: 부르는 곳이 없던 Prop(캐시 먼저, 없으면 실시간)을 뺌 - 읽는 곳은 CachedProp·LiveProp를 직접 부름)

    ; 패턴 하나 (GetCurrentPattern = vtable 16) -> ComValue (놓을 것 없음) 또는 0
    static Pat(el, id) {
        p := 0
        if (el)
            try ComCall(16, el, "Int", id, "Ptr*", &p)
        return p ? ComValue(13, p) : 0
    }

    ; 선택 상태 (탭/라디오 등 SelectionItemPattern) 1/0, 패턴 미지원 -1 - 캐시(30036 패턴 있음 + 30079) 우선 / live = true면 늘 실시간
    static GetIsSelected(el, live := false) {
        if (!el)
            return -1
        if (!live && this.UseState(el) && this.CachedProp(el, 30036, &has) && (!has || this.CachedProp(el, 30079, &v)))
            return has ? v : -1
        if !(pat := this.Pat(el, 10010))                            ; UIA_SelectionItemPatternId = 10010
            return -1
        sel := -1
        try ComCall(6, pat, "Int*", &sel)                           ; get_CurrentIsSelected
        return sel
    }
    ; 체크 상태 (TogglePattern) 0 꺼짐 / 1 켜짐 / 2 혼합, 패턴 미지원 -1 - 캐시(30041 + 30086) 우선 / live = true면 늘 실시간
    static GetToggleState(el, live := false) {
        if (!el)
            return -1
        if (!live && this.UseState(el) && this.CachedProp(el, 30041, &has) && (!has || this.CachedProp(el, 30086, &v)))
            return has ? v : -1
        if !(pat := this.Pat(el, 10015))                            ; UIA_TogglePatternId = 10015
            return -1
        state := -1
        try ComCall(4, pat, "Int*", &state)                         ; get_CurrentToggleState
        return state
    }
    ; ARIA 속성 글 (예: "selected=true;level=1") - 캐시(30102) 우선
    static GetAria(el) {
        if (this.UseState(el) && this.CachedProp(el, 30102, &a))
            return a
        return this.GetBStrProp(el, 46)                             ; get_CurrentAriaProperties
    }
    ; 사용 가능 1 / 0 (못 읽음 -1) - 캐시(30010) 우선 (v6 흩어진 get_CurrentIsEnabled 코드를 하나로)
    static GetEnabled(el) {
        if (!el)
            return -1
        if (this.UseState(el) && this.CachedProp(el, 30010, &v))
            return v
        en := -1
        try ComCall(28, el, "Int*", &en)                            ; get_CurrentIsEnabled
        return en
    }

    ; 종합 선택 상태: 1 = 선택됨 / 0 = 선택 안 됨(확실) / -1 = 판정 불가
    ;  - 선택 항목 방식(SelectionItem) / 체크 방식(Toggle) / ARIA 속성(selected=true 등) 중 하나라도 선택이면 1
    ;  - 화면 강조(분홍 배경 등)만 있고 UIA로 노출되지 않는 목록은 -1 -> 호출부에서 보조 판단 사용
    ;  - 위 세 읽기를 부르므로 상태 캐시 요소면 저절로 캐시 (UIA-v2 ①)
    static GetSelectedState(el) {
        if (!el)
            return -1
        s := this.GetIsSelected(el)
        if (s == 1)
            return 1
        t := this.GetToggleState(el)
        if (t == 1)
            return 1
        aria := this.GetAria(el)
        if RegExMatch(aria, "i)(^|;)\s*(selected|checked)=true")
            return 1
        if (s == 0 || t == 0 || RegExMatch(aria, "i)(^|;)\s*(selected|checked)=false"))
            return 0
        return -1
    }

    ; 현재 값 (입력칸/콤보 등 ValuePattern: get_CurrentValue) / 패턴 미지원 시 "" (hasPat = false)
    ;  - 늘 실시간 (값 칸은 고객 정보 - 목록 전체의 값을 캐시로 받아 두지 않음, design_review B7)
    static GetValue(el, &hasPat := false) {
        hasPat := false
        if !(pat := this.Pat(el, 10002))                            ; UIA_ValuePatternId = 10002
            return ""
        hasPat := true
        bstr := 0
        try ComCall(4, pat, "Ptr*", &bstr)
        return this.TakeBStr(bstr)
    }

    ; 펼침 상태 (드롭다운/콤보): 1 = 펼쳐짐 / 0 = 접힘(확실) / -1 = 판정 불가
    ;  - 펼침/접힘 방식(ExpandCollapsePattern: 0 접힘 / 1 펼침 / 2 일부 펼침 / 3 하위 없음)과 ARIA 속성(expanded=true/false)을 함께 봄
    ;  - 두 값이 서로 다르면 판정 불가 (접힘이 확실할 때만 다시 누르도록 - 열려 있는 드롭다운을 누르면 닫혀 버림)
    ;  - v7 (결정 c35): 진단용 출력(p·a 따로)을 뺌 - 인자 하나 / 캐시(30028 + 30070) 우선
    static GetExpandState(el) {
        if (!el)
            return -1
        p := -1
        if (this.UseState(el) && this.CachedProp(el, 30028, &has) && (!has || this.CachedProp(el, 30070, &st))) {
            p := has ? ((st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1) : -1
        } else if (pat := this.Pat(el, 10005)) {                    ; UIA_ExpandCollapsePatternId = 10005
            st := -1
            try ComCall(5, pat, "Int*", &st)                        ; get_CurrentExpandCollapseState
            p := (st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1
        }
        aria := this.GetAria(el)                                    ; (예: "expanded=false;haspopup=listbox")
        a := RegExMatch(aria, "i)(^|;)\s*expanded=true") ? 1 : RegExMatch(aria, "i)(^|;)\s*expanded=false") ? 0 : -1
        if ((p == 1 && a == 0) || (p == 0 && a == 1))
            return -1
        return (p == 1 || a == 1) ? 1 : (p == 0 || a == 0) ? 0 : -1
    }

    ; 지금 커서(키보드 포커스)가 있는 요소 (IUIAutomation::GetFocusedElement = vtable 8) -> UIAEl 또는 0 (실시간)
    static Focused() {
        if !this.Init()
            return 0
        p := 0
        try ComCall(8, this.uia, "Ptr*", &p)
        return p ? UIAEl(p) : 0
    }

    ; 포커스 요소의 이름·값·종류 읽기 - 반환: 읽기 성공 여부 (D1 키 입력 전 커서 확인 재료 - 안전장치 #46)
    ;  - wantValue = false 이면 이름·종류만 (값 읽기는 입력 직후 크롬 응답이 느려 300ms 이상 걸린 실측이 있음 -> 꼭 필요할 때만)
    ;  - ct: ControlType (50004 = 편집칸) / 값 패턴이 없는 요소에서 값을 요청하면 false
    ;  - nameOk: 이름 읽기(get_CurrentName)가 성공했는지 (빈 이름도 성공) - 점검 A5 2026-10-24: FocusCheck가 '판정 불가'를 가르는 데 씀
    static GetFocused(&name, &value, wantValue := true, &ct := 0, &nameOk := false) {
        name := "", value := "", ct := 0, nameOk := false
        if !(el := this.Focused())
            return false
        bstr := 0
        try {
            ComCall(23, el, "Ptr*", &bstr)                          ; get_CurrentName
            nameOk := true
        }
        name := Trim(this.TakeBStr(bstr)), ok := true
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType
        if (wantValue)
            value := this.GetValue(el, &ok)                         ; 값 패턴이 없으면 ok = false
        return ok
    }

    ; Rect 배열을 Y좌표 오름차순으로 정렬 (삽입 정렬, 제자리)
    static SortByY(arr) {
        Loop arr.Length - 1 {
            i := A_Index + 1
            cur := arr[i]
            j := i - 1
            while (j >= 1 && arr[j].y > cur.y) {
                arr[j + 1] := arr[j]
                j--
            }
            arr[j + 1] := cur
        }
        return arr
    }

    ; 부모 요소를 거슬러 올라가는 트리 탐색기 (처음 쓸 때 한 번 받음 / 못 받으면 0)
    static Walker() {
        if (!this.rawWalker && this.Init()) {
            p := 0
            try ComCall(16, this.uia, "Ptr*", &p)                   ; IUIAutomation::get_RawViewWalker
            this.rawWalker := p ? ComValue(13, p) : 0
        }
        return this.rawWalker
    }
    ; 부모 요소 (RawViewWalker::GetParentElement - 캐시 없음, 값은 실시간으로 읽힘) -> UIAEl 또는 0
    static Parent(el) {
        if (!el || !(w := this.Walker()))
            return 0
        p := 0
        try ComCall(3, w, "Ptr", el, "Ptr*", &p)
        return p ? UIAEl(p) : 0
    }

    ; [6.2.0] 목록 항목이 그 이름의 목록 안 것인지: 바로 위 부모가 이름이 listName인 목록(50008)
    ;  (업무 PC uia_test F10 실측 2026-10-23: 'Y' 50007 -> 부모 50008 '구독여부' slds-listbox -> 50026 감싼 단추(slds-dropdown-trigger)
    ;   / 6.3.0 F3 처리결과: 개발 PC 실제 세일즈포스 시험 2026-10-23 - 항목 50007 -> 부모 50008 '처리결과')
    ;  - v7: 목록 이름을 꼭 받음 (예전 기본값 '구독여부'를 뺌 - 원자료 library, design_review B22-12)
    ;  - 부모는 스캔 캐시에 없으므로 종류·이름을 바로 읽음 (왕복 2~3회) / 어떤 오류도 밖으로 넘기지 않음 (못 읽으면 false)
    static InSubList(el, listName) {
        if !(p := this.Parent(el))
            return false
        ok := false
        try ok := (p.CT == 50008 && Trim(p.Name) == listName)
        return ok
    }

    ; ----------------------------------------------------------
    ; [스크롤] F2: 대상 요소를 담은 스크롤 영역을 맨 위로 (2026-10-22 사용자 요청 - 페이지를 내린 채 F2를 눌러도 구독여부·AI 추천을 찾도록)
    ;    - F2의 위치 기준(연필 창 상단+190 ~ 하단-100 / AI 추천 영역 x 340~960·y 190~610)은 모두 페이지 '맨 위' 화면에서 실측한 값
    ;      -> 요소를 화면 가운데로 끌어오지 않고(가운데는 AI 추천 영역 아래일 수 있음) 실측 때와 같은 '맨 위'로 되돌린 뒤 기존 기준 그대로 다시 찾음
    ;    - 머리글 밑에 가려진 요소도 처리: 연필을 누르면 페이지가 122px 내려가 'AI 추천'이 머리글 밑(y 121)에 들어간 실측이 있는데,
    ;      크롬은 고정 머리글에 가려진 요소를 '보임'으로 봐서 ScrollIntoView(F3 방식)로는 움직이지 않음
    ;    - 방법: 대상의 조상 중 아래로 스크롤돼 있는 영역(UIA ScrollPattern)을 모두 맨 위로 (SetScrollPercent - 클릭·키 입력 없음)
    ;    - v7 (결정 c42 빼기): 스크롤 영역을 하나도 못 움직였을 때 화면 밖 대상을 ScrollIntoView(가운데로)로 대신하던 길을 뺌
    ;      -> 맨 위로 1번만 요청, 그래도 범위 밖이면 호출부가 멈춤
    ;    - cond: 스캔 조건 필터 / matchFn(ct, name, rc) => 우선순위 (0 = 대상 아님, 작을수록 먼저 - 같으면 가장 위 요소)
    ;    - sc: 호출부가 방금 받은 스캔 결과 (0 = 기본, cond로 새로 스캔)
    ;      최적화 ENG-5 (2026-10-24): 그 스캔 조건이 cond를 모두 포함하고 스캔 뒤 클릭·스크롤이 없을 때만 넘김 -> 같은 화면을 다시 스캔하지 않음
    ;      (matchFn이 종류를 보므로 더 넓은 조건의 결과를 열거해도 고르는 요소는 같음 / 같은 sc를 두 번 열거해도 됨 - UIAScan)
    ;    - 반환: "맨 위로 n곳" / "" (대상 없음·이미 맨 위·스크롤 못 함)
    ;    - v7 (결정 c10): 스캔 종류 태그 매개변수를 뺌 (집계가 없어짐 - design_split 7-5)
    ; ----------------------------------------------------------
    static ScrollToTopFor(chromeHwnd, cond, matchFn, sc := 0) {
        if !IsObject(sc)
            sc := this.Scan(chromeHwnd, cond, "스크롤")
        if !sc.ok
            return ""
        best := 0, bestPri := 0, bestRc := 0
        for el in sc {
            name := Trim(el.Name)
            if (name == "")
                continue
            ct := el.CT
            rc := el.Rect
            pri := (rc.w > 0 && rc.h > 0) ? matchFn(ct, name, rc) : 0
            if (pri && (!best || pri < bestPri || (pri == bestPri && rc.cy < bestRc.cy)))
                best := el, bestPri := pri, bestRc := rc                ; 담아 두기만 (놓는 줄 없음)
        }
        if (!best)
            return ""
        n := this.ScrollAncestorsTop(best)
        return n ? "맨 위로 " n "곳" : ""
    }

    ; 요소의 조상을 거슬러 올라가며 아래로 스크롤돼 있는 영역을 맨 위로 (반환: 맨 위로 요청한 영역 수)
    ;  - ScrollPattern(10004): get_CurrentVerticallyScrollable = vtable 10 / get_CurrentVerticalScrollPercent = 6 / SetScrollPercent = 4
    ;    (가로는 그대로: UIA_ScrollPatternNoScroll = -1)
    ;  - 바깥 영역부터 요청 (개발 PC 크롬 시험: 페이지 전체와 안쪽 영역이 둘 다 내려가 있을 때 안쪽부터 요청하면 바깥 요청이 반영되지 않음 - 이 순서는 남김)
    ;  - v7 (결정 c42 빼기): 요청 뒤 다시 확인해 한 번 더 올리던 반복(최대 3회, 사이 50ms)을 뺌 -> 1번만 요청
    ;  - 창 핸들이 있는 요소(크롬 화면 창·브라우저 창)에 닿으면 멈춤 = 웹 화면 안의 영역만 / 최대 100단계
    static ScrollAncestorsTop(el) {
        if (!this.Walker())
            return 0
        pats := []                                                  ; 아래로 스크롤돼 있는 조상 영역 (안쪽 -> 바깥 순)
        cur := el
        Loop 100 {
            if !(cur := this.Parent(cur))
                break
            if (cur.Hwnd)
                break
            if (pat := this.Pat(cur, 10004)) {                      ; UIA_ScrollPatternId = 10004
                vs := 0, vp := -1.0
                try ComCall(10, pat, "Int*", &vs)
                try ComCall(6, pat, "Double*", &vp)
                if (vs && vp > 0)
                    pats.Push(pat)
            }
        }
        n := 0
        Loop pats.Length {                                          ; 바깥 영역부터
            pat := pats[pats.Length - A_Index + 1]
            try {
                ComCall(4, pat, "Double", -1.0, "Double", 0.0)      ; SetScrollPercent(가로 그대로, 세로 0%)
                n++
            }
        }
        return n                                                    ; pats·cur은 함수가 끝나며 저절로 놓임
    }

    ; 요소가 보이도록 크롬에 스크롤 요청 (ScrollItemPattern.ScrollIntoView - 클릭·키 없음, 크롬은 안 보이면 화면 가운데로 옮기고 이미 보이면 그대로)
    ;  - v7 (design_f3 7-6, 원자료 library f3): v6에 두 곳(F3 발송업무 끌어오기·F2 맨 위로의 대체)에 있던 같은 코드를 하나로
    ;  - 반환: true = 요청함 / false = 못 함 (err: '스크롤 요청 미지원'(패턴 없음) / '스크롤 요청 실패'(호출 오류))
    static ScrollIntoView(el, &err := "") {
        err := ""
        if !(pat := this.Pat(el, 10017)) {                          ; UIA_ScrollItemPatternId = 10017
            err := "스크롤 요청 미지원"
            return false
        }
        try {
            ComCall(3, pat)                                         ; IUIAutomationScrollItemPattern::ScrollIntoView
            return true
        }
        err := "스크롤 요청 실패"
        return false
    }

    ; ----------------------------------------------------------
    ; [백그라운드 클릭] (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않고 누름 / SafeClick이 모든 크롬 클릭에 사용, F1 소프트폰도 같은 입구)
    ;    - 요소에 '누름'에 해당하는 UIA 동작을 보냄 -> 크롬이 그 요소에 클릭 동작(가상 클릭: focus·pointerdown·mousedown·mouseup·click)이나 포커스를 실행
    ;    - v7 (결정 c19 빼기·c13 빼기): 좌표로 요소를 찾아 누르던 길과 사라진 요소를 같은 자리에서 다시 찾던 길을 뺌
    ;      -> 찾아 둔 요소에만 누름 (못 하면 이유를 돌려주고 호출부가 멈춤)
    ; ----------------------------------------------------------
    ; 찾아 둔 요소에 바로 누름 동작 (SafeClick의 target = 스캔 결과 영역 rc.ref - 2026-10-22)
    ;    - 좌표로 다시 찾지 않음 (좌표 판정이 엉뚱한 요소를 고른 업무 PC 실측: 펼친 목록의 'Y' 옵션 대신 다른 요소를 눌러 값이 안 바뀜 /
    ;      추천 창의 체크·무상·처리내용 대신 다른 곳이 체크됨)
    ;    - 대상이 단추·입력칸·콤보·목록/트리 항목·탭·체크·라디오·링크(direct)면 그 요소 자체
    ;    - 그 밖(추천 행 체크박스 칸 50029·라벨 글자 50020·묶음 등)이면 실제 클릭이 닿는 안쪽 요소부터 (InnerTarget)
    ;      -> 없으면 대상 자체 (라벨 글자는 크롬 기본 동작이 '감싼 라벨 클릭' - 라디오가 선택됨)
    ;    - x, y: 안쪽 요소를 고를 점 (InnerTarget - SafeClick·점검 모드 모두 요소 가운데 TargetPoint)
    ;    - 반환: 보낸 동작 이름 / "" = 못 함 (why: 못 한 이유 - 요소 종류 번호만, 이름·값 없음)
    ;    - v7: via(어느 길로 눌렀는지)·gone(사라짐 - 다시 찾기용) 출력을 뺌 (쓰던 곳이 없어짐 - c10·c13)
    ;    - dry = true: 누르지 않고 '보낼 동작 이름'만 (점검 모드 나4 - 사용자 요청 2026-10-24, 실행 파일 [파트 9])
    ;      · 같은 순서로 패턴이 있는지만 봄 (감싼 요소 Invoke면 'Invoke(감싼 요소)', 안쪽 요소면 '안쪽 종류 n: 동작')
    ;      · 한계: 실제로는 동작 호출이 실패(예외)하면 다음 동작으로 넘어가는데, dry는 호출하지 않으므로 '첫 번째로 있는 동작'을 돌려줌
    static ClickElement(el, x, y, &why := "", dry := false) {
        static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
        why := ""
        if (!el || !this.Init()) {
            why := "찾아 둔 요소가 없음"
            return ""
        }
        ct := 0
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType (요소가 사라졌으면 실패 -> 0)
        if (!ct) {
            why := "찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)"
            return ""
        }
        ; [콤보] 세일즈포스 콤보 칸(slds-combobox__input, 50003)은 Invoke가 없고 기본 동작이 '확장'이라 크롬 155에서는 목록이 안 열림
        ;  -> 같은 크기로 감싼 바깥 요소(slds-dropdown-trigger, Invoke 있음 - 실제 클릭이 처리되는 곳)를 누름
        ;  (개발 PC 실제 세일즈포스 시험 2026-10-22: 콤보 칸에 Expand·기본 동작 -> 목록 안 열림 / 업무 PC는 기본 동작으로 열렸음 - 크롬 버전 차이로 봄)
        if (ct == 50003 && (trig := this.SameSizeInvokeParent(el)) && (pat := this.Pat(trig, 10000))) {
            if (dry)
                return "Invoke(감싼 요소)"
            try {
                ComCall(3, pat)                                     ; Invoke
                return "Invoke"
            }
        }
        if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
            how := this.ClickAction(inner, , dry)
            if (how != "")
                return dry ? "안쪽 종류 " inner.CT ": " how : how
        }
        how := this.ClickAction(el, &w2, dry)
        if (how == "")
            why := (w2 != "") ? w2 : "찾아 둔 요소(종류 " ct ")에 누를 동작이 없음"
        return how
    }

    ; 같은 크기(±2px)로 감싼 바깥 요소 중 Invoke가 있는 것 (부모 2단계까지 / 반환 UIAEl 또는 0)
    ;  - 크기가 같은 바깥 요소만 인정 -> 같은 칸을 감싼 클릭 처리 요소만 (큰 영역·다른 기능의 조상은 아님)
    static SameSizeInvokeParent(el) {
        r0 := Buffer(16, 0)
        try ComCall(43, el, "Ptr", r0)                              ; get_CurrentBoundingRectangle
        cur := el
        Loop 2 {
            if !(cur := this.Parent(cur))
                return 0
            r := Buffer(16, 0)
            try ComCall(43, cur, "Ptr", r)
            Loop 4
                if (Abs(NumGet(r, (A_Index - 1) * 4, "Int") - NumGet(r0, (A_Index - 1) * 4, "Int")) > 2)
                    return 0
            if this.Pat(cur, 10000)                                 ; UIA_InvokePatternId = 10000
                return cur
        }
        return 0
    }

    ; 대상 안쪽에서 실제 클릭이 닿을 요소 (반환 UIAEl 또는 0)
    ;  - 안쪽 체크박스·라디오가 딱 하나면 그것 (SLDS는 실제 input을 1x1로 숨겨 좌표로는 안 잡힘 - 칸을 누르면 그 체크가 바뀌는 것과 같은 결과)
    ;  - 아니면 안쪽 클릭 대상(9종) 중 그 좌표를 담은 가장 작은 것 (대상 안쪽만 보므로 덮개 창 아래 요소는 후보가 아님)
    ;  - v7 UIA-v2 ①: 안쪽 목록을 캐시 없는 FindAll 대신 FindAllBuildCache로 받음 (종류·영역(+ 스위치가 켜지면 선택 상태)을 같은 1번에 - 그 순간 새로 받는 작은 목록)
    static InnerTarget(el, x, y) {
        if !(cond := this.CondCT(50000, 50002, 50003, 50004, 50005, 50007, 50013, 50019, 50024))
            return 0
        kind := this.KindOf("state")
        if !(arr := this.FindAllElements(el, cond, kind))
            return 0
        checks := 0, check := 0, best := 0, bestArea := 0
        for e in UIAScan(0, arr, this.ArrLen(arr), kind != "base") {
            ect := e.CT
            if (ect == 50002 || ect == 50013) {
                checks++
                if (!check)
                    check := e
            }
            r := e.Rect
            area := r.w * r.h
            if (area > 0 && x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h && (!best || area < bestArea))
                best := e, bestArea := area
        }
        return (checks == 1) ? check : best
    }

    ; 안쪽 체크박스·라디오의 선택 상태 (추천 행 체크 확인용 - 1 선택 / 0 아님 / -1 판정 불가·안쪽 체크 없음)
    ;  - 부를 때마다 안쪽 목록을 새로 받으므로 상태 캐시(①)도 그 순간 값
    static InnerCheckState(target) {
        if (!IsObject(target) || !target.HasOwnProp("ref") || !IsObject(target.ref) || !this.Init())
            return -1
        if !(inner := this.InnerTarget(target.ref, target.cx, target.cy))
            return -1
        ct := inner.CT
        return (ct == 50002 || ct == 50013) ? this.GetSelectedState(inner) : -1
    }

    ; 요소 하나에 '누름' 동작 보내기 (반환: 동작 이름 / "" = 이 요소에는 맞는 동작 없음 - why: 이유)
    ;  - 입력칸(50004): SetFocus (클릭처럼 커서를 넣음 - 이어지는 ^a·입력은 기존처럼 키보드로)
    ;  - 목록/트리 항목·탭·라디오(item): Invoke -> 기본 동작 -> Select (업무 PC 실측: 트리 항목은 Select로 선택됨)
    ;    (펼침 패턴을 먼저 쓰지 않음 - 하위 목록이 있는 트리 항목을 누르면 선택 대신 펼침/접힘이 될 수 있어서)
    ;  - 그 밖(단추·콤보·체크 등): Invoke -> 기본 동작 -> Toggle -> 펼침/접힘(현재 상태의 반대 - 실제 클릭과 같은 토글) -> Select
    ;    (개발 PC 실제 세일즈포스 시험 2026-10-22: 구독여부 콤보(Invoke 없음)는 펼치기(Expand)로는 목록이 안 열리고 기본 동작으로 열림
    ;     (업무 PC 2차 시험도 기본 동작으로 열림) -> 기본 동작을 펼침/접힘보다 먼저 / 세일즈포스 '검색 도구' 단추는 Invoke가 있어 열기·접기 됨)
    ;    (검토 시험 페이지에서는 aria-pressed·aria-expanded 단추에 기본 동작이 안 먹고 Toggle·Collapse가 먹었음 -> 기본 동작이 실패(예외)하면 그다음으로 시도)
    ;  - 크롬은 Invoke·기본 동작·Toggle·펼침/접힘을 '그 요소 클릭'으로 처리 / Select는 이미 선택된 항목이면 아무것도 안 함
    ;  - 동작은 늘 1개만 보냄 (Toggle 직후 Invoke를 연달아 보내면 체크가 다시 해제됨 - v6 소프트폰 실측)
    ;  - vtable: 패턴 동작 3 (Invoke / Toggle / Select / Expand), Collapse 4, 펼침 상태 5, 기본 동작 4, 기본 동작 이름 15
    ;  - dry = true: 누르지 않고 같은 순서로 '보낼 동작 이름'만 (점검 모드 - ClickElement 설명)
    static ClickAction(el, &why := "", dry := false) {
        static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
        why := ""
        ct := 0
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType
        if (ct == 50004) {
            if (dry)
                return "포커스"
            try {
                ComCall(3, el)                                      ; IUIAutomationElement::SetFocus
                return "포커스"
            }
            return ""
        }
        Call3(id, name) {                                           ; 패턴 메서드 vtable 3 하나 부르기
            if !(p := UIAHelper.Pat(el, id))
                return ""
            if (dry)
                return name
            try {
                ComCall(3, p)
                return name
            }
            return ""
        }
        if ((how := Call3(10000, "Invoke")) != "")
            return how
        if (p := this.Pat(el, 10018)) {                             ; LegacyIAccessible 기본 동작 (이름이 있을 때만)
            bstr := 0
            try ComCall(15, p, "Ptr*", &bstr)
            if (this.TakeBStr(bstr) != "") {
                if (dry)
                    return "기본동작"
                try {
                    ComCall(4, p)
                    return "기본동작"
                }
            }
        }
        if (!items.Has(ct)) {
            if ((how := Call3(10015, "Toggle")) != "")
                return how
            if (p := this.Pat(el, 10005)) {                         ; ExpandCollapse: 펼쳐져 있으면 접고, 접혀 있으면 펼침
                st := -1
                try ComCall(5, p, "Int*", &st)                      ; 0 접힘 / 1 펼침 / 2 일부 펼침 / 3 하위 없음
                if (st == 0) {
                    if (dry)
                        return "Expand"
                    try {
                        ComCall(3, p)
                        return "Expand"
                    }
                } else if (st == 1 || st == 2) {
                    if (dry)
                        return "Collapse"
                    try {
                        ComCall(4, p)
                        return "Collapse"
                    }
                }
            }
        }
        ; [이미 선택된 항목은 누르지 않음] v7 (결정 c19 ③ - design_uia 0장·design_base, 검증 FIX)
        ;  - 크롬의 Select는 이미 선택된 항목이면 아무것도 하지 않고 '성공'만 돌려줌
        ;    (크롬 소스 AXPlatformNodeWin::Select -> ISelectionItemProviderSetSelected: 선택 상태가 같으면 바로 S_OK)
        ;  - 업무 PC 사례 (2026-10-22·23): 이미 선택된 제품(소)를 Select·기본 동작으로 '눌렀지만' 세일즈포스가 받지 않아 2부 증상 검색 결과가 0개
        ;    -> v6는 기본 동작을 이름이 비어 있어도 보냈음 / v7은 확인(실시간 선택 = 1)은 남기고 누르지 않음("") -> SafeClick이 이유를 안내하고 멈춤
        ;       (조용히 넘어가 다음 단계에서 헛대기하지 않도록 / F2는 6.3.0부터 목록이 새로 그려져 선택이 풀린 뒤에 고름)
        if (this.GetIsSelected(el, true) == 1) {                    ; 반드시 실시간 (누르기 바로 전 상태 - 캐시 값이 아님)
            why := "이미 선택된 항목이라 누르지 않음 (크롬 Select는 이미 선택된 항목에 아무것도 안 함)"
            return ""
        }
        return Call3(10010, "Select")
    }

    ; ----------------------------------------------------------
    ; [멈춘 순간 요소 정보] 오류 파일용 (명세 2장 1 / design_core 1.6 + design_review B7) - 화면을 읽기만 함 (클릭·포커스·스크롤 없음)
    ;  els: { hwnd, cts: [종류…], targets: [rc…], focus: true/false, want: [라벨 이름…] } + reason(멈춘 이유 글) -> 줄 배열 (어떤 오류도 밖으로 넘기지 않음)
    ;   (7.1.0 2026-10-26 - 필요 없는 로직 정리: 이름 단서 hints·가까운 점 near를 뺌 - 넘기는 곳이 없어 줄 순서가 늘 라벨·화면 안·문서 순이었음)
    ;   [2026-10-26 다시 씀 - 사용자 결정] 업무 PC F3 오류 파일에서 종류로 넓게 읽은 173개 중 8개만 긴 줄로 적고 '… 외 161개'로 버려,
    ;    멈춘 원인인 [저장]·[취소]가 그때 있었는지 알 수 없었음 -> 찾던 이름(want)마다 개수(0개까지)·짧은 줄 + 종류별 개수표로 버리는 것을 없앰
    ;    · 7.1.0에서 뺀 hints와 다른 점: hints는 줄 순서만 바꾸는 단서(넘기는 곳 없음)였고, want는 '찾던 것' 머리 줄에 그 이름이 몇 개(없음까지)인지 늘 적음
    ;      (호출부가 넘기는 곳: F3 처리결과·발송·보내기·추천적용 - F3Hint / 넘기지 않아도 이유 문구의 '…'·[…] 라벨 이름을 저절로 셈 - WantFromText)
    ;  대상 고르기
    ;   1. targets(rc 배열 - rc.ref가 있는 것)가 있으면 스캔 없이 그 요소만 (SafeClick 실패 - 누르려던 요소)
    ;   2. 아니면 cts 종류로 좁힌 스캔 1회 (태그 '진단', 캐시 "dump") - 글자 50020은 넘겨받아도 뺌
    ;      [진단 생략] 같은 창의 직전 화면 읽기가 실패(lastLen < 0 && lastHwnd == hwnd)면 스캔하지 않고 '생략' 한 줄
    ;      (응답 없는 크롬에 요청 한도 5초짜리 스캔을 다시 보내 멈춤 안내·클립보드 복원이 늦어지지 않게 - 검토 지적 #15·#40)
    ;   3. 둘 다 없으면 '넘겨받은 것 없음'
    ;   + focus: 지금 커서가 있는 요소를 맨 앞에 한 줄 (F2 - 키 입력 전 커서 확인에서 멈춤, design_review B7)
    ;  종류 스캔 길의 모양 (2026-10-26 - DumpByType):
    ;   읽기 줄: 종류 / 받은 n (화면 안 m) / 고객 정보 우려로 뺌 k / 못 읽음 j / 읽기 n ms
    ;   찾던 것: 이름마다 머리 줄 "'저장' 2 (화면 안 1·밖 1)" 또는 "'저장' 없음" + 아래 짧은 줄 최대 3개(화면 안 먼저, 장 전체 9줄)
    ;            (이유 문구에서 저절로 뽑은 이름이 0개면 "'저장' 없음 (읽은 종류 50024 안에서)" - 점검 L2: 넘겨받은 종류 밖이면 처음부터 안 읽은 것)
    ;            짧은 줄 = 종류 | 창 x,y wxh | 화면 안 / 화면 밖(창 기준 아래 +n·위 -n·왼쪽·오른쪽 / 창 안이면 스크롤 칸 밖 / 크기 0) | 사용 n | (콤보·펼침 지원이면) 펼침 n
    ;            (사용·펼침은 실시간 읽기라 시간 한도 안에서만 - 넘으면 '생략' / 위치·화면 밖은 캐시 값)
    ;   개수표: 종류마다 한 줄 - 라벨 이름별 개수(괄호 = 화면 안) 많은 순 5개 + 다른 라벨 k종 + '라벨 아님 n(m)' (캐시 값만 - 라벨 아닌 이름은 글자를 적지 않음)
    ;   자세히: 긴 줄(ElLine) - 찾던 것 중 화면 안 먼저 2개 / 찾던 것이 하나도 없으면 라벨·화면 안·문서 순 3개 ('… 외 n개' 줄은 없앰 - 개수는 위 표에)
    ;  targets 길(누르려던 요소): 지금처럼 라벨·화면 안·문서 순으로 긴 줄 (보통 1개 - 시간 한도까지 모두, '외 n개' 줄 없음)
    ;  [시간 한도·응답 느림] 점검 A1 (2026-10-24) - 응답 없는 크롬에서 멈춤 안내가 수십 초 늦어지지 않게
    ;   - 한도(시작 + 2초)는 요소 사이뿐 아니라 실시간 읽기마다 봄 (DumpLive) -> 넘으면 캐시 값(종류·이름·위치·화면 밖)만 적고 나머지는 '생략'
    ;   - 실시간 읽기 한 번이 1초를 넘으면 응답이 느린 창으로 보고 남은 실시간 읽기를 모두 그만 (DumpTook)
    ;   - targets·focus 경로도 '같은 창의 직전 화면 읽기 실패면 생략' 규칙: 실시간 읽기 없이 캐시 값만 (커서 요소는 실시간뿐이라 생략)
    ;  한 요소 줄: 종류(번호 + 짧은 이름), 이름(아래 규칙), 창 기준 위치·크기, 화면 안/밖, ARIA 역할, 클래스 이름, 사용가능, 선택·체크·펼침, aria 4키, 지원 동작, 부모 3단계(종류·역할·이름)
    ;   - ARIA 역할(30101)·클래스 이름(30012): 사용자 요청 (2026-10-24) - 세일즈포스 화면에서 무엇을 잘못 잡았는지 가리려고
    ;     (캐시 값 먼저 - 클래스 이름은 모든 캐시 종류, 역할은 "dump" 캐시 / 없으면 한도 안에서만 실시간 1회 / 역할 30자·클래스 60자에서 자름 - ClipText)
    ;  개인정보 규칙 (v6 못 찾음 후보 기록(MISS 줄)의 규칙을 옮김 + 명세의 라벨 규칙):
    ;   - 텍스트 요소(50020)는 읽지 않음 (조건에서 빼고, 받은 요소도 종류를 보고 건너뜀) / 값(ValuePattern 30045)은 읽지 않음
    ;   - 이름에 '콜센터'·'고객님'이 들면 그 요소를 뺌 (요약 줄에 개수만, 부모 이름이면 '(가림)')
    ;   - 이름은 라벨 목록에 있을 때만 그대로 (앞부분 라벨이면 앞부분과 길이만) / 그 밖은 '(이름 n자)' - NameShown (개수표에서는 '라벨 아님' 개수로만)
    ;   - 찾던 이름(want)은 코드에 적은 화면 라벨 / 이유 문구에서 뽑는 이름도 라벨 목록에 정확히 있는 것만 (WantFromText)
    ;   - aria는 selected·checked·expanded·pressed 네 키만 / 모든 줄은 마지막에 MaskDigits (7자리 이상 숫자·전화번호 모양 가림)
    ; ----------------------------------------------------------
    static dumpUntil := 0        ; DumpEls 실시간 읽기 한도 (A_TickCount) - 0 = 실시간 읽기 안 함 (DumpEls 밖에서는 늘 0)
    static DumpLive() => (A_TickCount < this.dumpUntil)
    ; 실시간 읽기 한 번(t0부터)이 1초를 넘었으면 남은 실시간 읽기를 모두 그만 (응답 없는 창 - 호출마다 요청 한도 5초까지 기다릴 수 있음)
    static slowSeq := 0          ; DumpTook이 응답 느린 창을 본 횟수 (3차 점검 T5 - 끼어든 DumpEls가 본 느림을 바깥에도 남김 / 시각은 같은 틱에 겹칠 수 있어 횟수로)
    static DumpTook(t0) {
        if (A_TickCount - t0 > 1000)
            this.dumpUntil := 0, this.slowSeq++
    }
    ; 캐시된 종류 읽기 -> 캐시 있는 요소(스캔에서 받은 요소)면 true / 캐시 없는 요소(커서 요소 등 - 머리 읽기도 실시간)면 false
    static CachedCT(el, &ct) {
        ct := 0
        try {
            ComCall(53, el, "Int*", &ct)                            ; get_CachedControlType
            return true
        }
        return false
    }
    ;  - 2차 점검 R2 (2026-10-24): 들어올 때 한도(dumpUntil)를 받아 두었다가 끝(모든 return 길 - finally)에서 되돌림
    ;    (바깥 기록이 요소 정보를 모으는 사이 끼어든 기록의 DumpEls가 바깥 한도를 0으로 만들어 바깥 나머지가 '생략'되지 않게)
    static DumpEls(els, reason := "") {
        static budgetMs := 2000
        out := [], t0 := A_TickCount
        prevUntil := this.dumpUntil, seq0 := this.slowSeq
        this.dumpUntil := t0 + budgetMs
        try {
            hwnd := OptGet(els, "hwnd", 0), cts := OptGet(els, "cts", 0), targets := OptGet(els, "targets", 0), wantFocus := OptGet(els, "focus", false)
            cts := IsObject(cts) ? cts : [], targets := IsObject(targets) ? targets : []
            win := { x: 0, y: 0, w: 0, h: 0 }                     ; 창 위치·크기 (못 읽으면 0 = 화면 기준 / 화면 밖 방향은 '창 크기 모름')
            if (hwnd) {
                try {
                    WinGetPos(&px, &py, &pw, &ph, "ahk_id " hwnd)
                    win := { x: px, y: py, w: pw, h: ph }
                }
            }
            if (hwnd && this.lastLen < 0 && this.lastHwnd == hwnd) {   ; [생략 규칙] 같은 창의 직전 화면 읽기가 실패 -> 실시간 읽기 없이 (A1)
                this.dumpUntil := 0
                if (wantFocus || targets.Length)                    ; (종류 스캔 길은 DumpByType이 '요소: 생략' 한 줄로 알림)
                    out.Push("실시간 읽기 생략 (같은 창의 직전 화면 읽기가 실패 - 응답 없는 창에 다시 읽기를 보내지 않음)")
            }
            if (wantFocus) {
                if this.DumpLive() {
                    tf := A_TickCount
                    fEl := this.Focused()
                    this.DumpTook(tf)
                    out.Push(fEl ? MaskDigits("커서 " this.ElLine(fEl, win.x, win.y)) : "커서: 커서 요소를 읽지 못함")
                } else
                    out.Push("커서: 생략 (시간 한도·응답 느림)")
            }
            if (targets.Length) {
                src := []
                for t in targets
                    if (IsObject(t) && t.HasOwnProp("ref") && IsObject(t.ref))
                        src.Push(t.ref)
                out.Push("요소: 호출부가 넘긴 대상 " src.Length "개")
                this.DumpTargets(src, win, out, budgetMs)
            } else if (cts.Length && hwnd)
                this.DumpByType(hwnd, cts, OptGet(els, "want", 0), reason, win, out, budgetMs)
            else
                out.Push("요소: 넘겨받은 것 없음")
        } catch as e {
            out.Push("요소 정보 읽는 중 오류 (건너뜀): " Type(e))
        } finally {
            this.dumpUntil := (this.slowSeq != seq0) ? 0 : prevUntil   ; 중첩이 아니면 0 (DumpEls 밖에서는 늘 0) / 이번에 응답 느린 창을 봤으면 바깥도 0 (3차 점검 T5 - 바깥이 같은 창에 실시간 읽기를 또 보내지 않게)
        }
        if (A_TickCount - t0 > budgetMs)
            out.Push("(요소 정보에 " (A_TickCount - t0) "ms - 시간 한도 " budgetMs "ms)")
        return out
    }
    ; [targets 길] 호출부가 넘긴 요소(누르려던 요소)를 라벨 -> 그 밖 / 화면 안 -> 문서 순으로 긴 줄 (DumpEls - 보통 1개)
    ;  - 시간 한도를 넘으면 첫 요소 뒤에서 줄임 (첫 요소는 캐시 값만이라도 - ElLine이 실시간 부분을 생략) / '외 n개' 줄은 없음 (2026-10-26)
    static DumpTargets(src, win, out, budgetMs) {
        rows := [], skipped := 0, onN := 0, notRead := 0
        for el in src {
            cachedEl := this.CachedCT(el, &ct)
            if (!cachedEl && !this.DumpLive()) {               ; 캐시 없는 요소(실시간 읽기)는 한도 안에서만 (점검 A1)
                notRead++
                continue
            }
            tr := A_TickCount
            if (!cachedEl)
                ct := el.CT
            if (ct == 50020)
                continue
            name := Trim(el.Name)
            if (InStr(name, "콜센터") || InStr(name, "고객님")) {
                skipped++
                continue
            }
            lab := this.LabelOf(name)
            off := el.Off
            if (!cachedEl)
                this.DumpTook(tr)
            onN += !off
            rows.Push({ el: el, rank: ((lab != "") ? 0 : 2) + (off ? 1 : 0) })   ; 라벨 -> 그 밖 / 같으면 화면 안 먼저
        }
        out.Push("요약: 화면 안 " onN "개 / 고객 정보 우려로 뺌 " skipped "개" (notRead ? " / 시간 한도·응답 느림으로 읽지 않음 " notRead "개" : ""))
        picked := 0
        while (rows.Length) {
            if (picked && !this.DumpLive()) {
                out.Push("… (시간 한도 " budgetMs "ms·응답 느림으로 여기서 줄임 - 남은 대상 " rows.Length "개)")
                break
            }
            bi := 1                                             ; 반복 최소 고르기 (같으면 문서 순)
            for i, r in rows
                if (r.rank < rows[bi].rank)
                    bi := i
            r := rows.RemoveAt(bi)
            picked++
            out.Push(MaskDigits("#" picked " " this.ElLine(r.el, win.x, win.y)))
        }
    }
    ; [종류 스캔 길] cts 종류로 좁힌 스캔 1회 -> 읽기 줄 / 찾던 것 / 개수표 / 자세히 (DumpEls 설명 - 2026-10-26)
    ;  - 개수·위치·화면 밖·이름은 스캔 캐시 값만 (요소 수백 개여도 가벼움) / 실시간 읽기는 짧은 줄의 사용·펼침과 긴 줄만 (시간 한도 안)
    static DumpByType(hwnd, cts, want, reason, win, out, budgetMs) {
        static maxWant := 8, maxShortPer := 3, maxShortAll := 9, maxLongWant := 2, maxLongElse := 3
        if (this.lastLen < 0 && this.lastHwnd == hwnd) {
            out.Push("요소: 생략 (같은 창의 직전 화면 읽기가 실패 - 응답 없는 창에 다시 읽기를 보내지 않음)")
            return
        }
        types := [], ctText := ""
        for t in cts
            if (t != 50020)                                     ; 글자 요소는 읽지 않음 (고객 정보)
                types.Push(t), ctText .= ((ctText != "") ? "·" : "") t
        if (!types.Length) {
            out.Push("요소: 넘겨받은 종류가 글자(50020)뿐이라 읽지 않음")
            return
        }
        ; 찾던 것 = 호출부 want + 이유 문구의 라벨 이름 (중복 없이, 최대 maxWant개)
        wants := [], seen := Map(), wantMax := maxWant, autoW := Map()   ; (중첩 함수는 지역 사본을 봄) / autoW: 이유 문구에서 저절로 뽑은 이름
        AddWant(w, auto := false) {
            w := Trim(w)
            if (w != "" && !seen.Has(w) && wants.Length < wantMax) {
                seen[w] := true, wants.Push(w)
                if (auto)
                    autoW[w] := true
            }
        }
        if IsObject(want)
            for w in want
                AddWant(w)
        for w in this.WantFromText(reason)
            AddWant(w, true)
        ts := A_TickCount
        src := this.Scan(hwnd, this.CondCT(types*), "진단", "dump")
        scanMs := A_TickCount - ts
        if (src.n < 0) {
            out.Push(MaskDigits("읽기: 종류 " ctText " / 화면 읽기 실패 / " scanMs " ms"))
            return
        }
        if (this.dumpUntil)                                     ; 시간 한도는 스캔 뒤부터 (스캔은 UIA 요청 한도 5초가 따로 막음 - design_core 1.6)
            this.dumpUntil := A_TickCount + budgetMs
        onN := 0, skipped := 0, notRead := 0
        rows := []                                              ; 긴 줄 후보 (찾던 것이 없을 때 - 라벨·화면 안·문서 순)
        hits := []                                              ; 찾던 이름마다 { n, on, off, items: [{ el, ct, rc, off }] }
        for w in wants
            hits.Push({ n: 0, on: 0, off: 0, items: [] })
        byCt := Map()                                           ; 종류 -> { n, on, labs: Map(라벨 -> [개수, 화면 안]), noN, noOn }
        for el in src {
            cachedEl := this.CachedCT(el, &ct)
            if (!cachedEl && !this.DumpLive()) {
                notRead++
                continue
            }
            tr := A_TickCount
            if (!cachedEl)
                ct := el.CT
            if (ct == 50020)
                continue
            name := Trim(el.Name)
            if (InStr(name, "콜센터") || InStr(name, "고객님")) {
                skipped++
                continue
            }
            lab := this.LabelOf(name)
            off := el.Off ? 1 : 0
            rc := el.Rect
            if (!cachedEl)
                this.DumpTook(tr)
            onN += !off
            if !byCt.Has(ct)
                byCt[ct] := { n: 0, on: 0, labs: Map(), noN: 0, noOn: 0 }
            g := byCt[ct], g.n += 1, g.on += !off
            if (lab != "") {
                if !g.labs.Has(lab)
                    g.labs[lab] := [0, 0]
                c := g.labs[lab], c[1] += 1, c[2] += !off
            } else
                g.noN += 1, g.noOn += !off
            for i, w in wants                                    ; 라벨이 정확히 그 이름이거나 그 이름으로 시작하는 앞부분 라벨('처리결과…')
                if (lab != "" && (lab == w || lab == w "…")) {
                    h := hits[i], h.n += 1
                    if (off)
                        h.off += 1
                    else
                        h.on += 1
                    h.items.Push({ el: el, ct: ct, rc: rc, off: off })
                }
            rows.Push({ el: el, rank: ((lab != "") ? 0 : 2) + off })
        }
        out.Push(MaskDigits("읽기: 종류 " ctText " / 받은 " src.n " (화면 안 " onN ") / 고객 정보 우려로 뺌 " skipped " / 못 읽음 " notRead " / " scanMs " ms"))
        ; 찾던 것
        if (wants.Length) {
            out.Push("찾던 것 (이름마다 개수 - 짧은 줄은 화면 안 먼저 " maxShortPer "개까지, 모두 " maxShortAll "줄까지):")
            shortN := 0
            for i, w in wants {
                h := hits[i]
                out.Push(MaskDigits("  '" w "' " (h.n ? h.n " (화면 안 " h.on "·밖 " h.off ")" : "없음" (autoW.Has(w) ? " (읽은 종류 " ctText " 안에서)" : ""))))   ; 저절로 뽑은 이름은 읽은 범위를 붙임 (점검 L2 - 처음부터 안 읽은 종류를 '화면에 없었다'로 읽지 않게)
                k := 0
                for pass in [0, 1]                              ; 화면 안(0) 먼저, 같으면 문서 순
                    for it in h.items
                        if (it.off == pass && k < maxShortPer && shortN < maxShortAll) {
                            out.Push(MaskDigits("    " this.DumpShort(it, win)))
                            k++, shortN++
                        }
            }
        } else
            out.Push("찾던 것: (넘겨받은 이름 없음 - 이유 문구에도 라벨 이름 없음)")
        ; 개수표 (캐시 값만)
        out.Push("개수표 (종류마다 - 라벨 이름 개수(괄호 = 화면 안), 많은 순 5개):")
        for t in types {
            if !byCt.Has(t) {
                out.Push("  " t "(" this.CtName(t) ") 0개")
                continue
            }
            g := byCt[t], arr := []
            for lab, c in g.labs
                arr.Push({ lab: lab, n: c[1], on: c[2] })
            s := "", shown := 0, restK := 0, restN := 0, restOn := 0
            while (arr.Length) {                                ; 많은 순 (같으면 이름 순 - Map 순서)
                bi := 1
                for i, a in arr
                    if (a.n > arr[bi].n)
                        bi := i
                a := arr.RemoveAt(bi)
                if (shown < 5)
                    s .= " · '" a.lab "' " a.n "(" a.on ")", shown++
                else
                    restK++, restN += a.n, restOn += a.on
            }
            if (restK)
                s .= " · 다른 라벨 " restK "종 " restN "(" restOn ")"
            s .= " · 라벨 아님 " g.noN "(" g.noOn ")"
            out.Push(MaskDigits("  " t "(" this.CtName(t) ") " g.n "개: " SubStr(s, 4)))
        }
        ; 자세히 (긴 줄): 찾던 것 중 화면 안 먼저 / 없으면 라벨·화면 안·문서 순
        picked := []
        for pass in [0, 1]
            for i, w in wants
                for it in hits[i].items {
                    if (it.off != pass || picked.Length >= maxLongWant)
                        continue
                    dup := false
                    for p in picked
                        if (p == it.el)
                            dup := true
                    if (!dup)
                        picked.Push(it.el)
                }
        if (picked.Length)
            out.Push("자세히 (긴 줄 - 찾던 것 중 화면 안 먼저 " maxLongWant "개까지):")
        else {
            out.Push("자세히 (긴 줄 - 찾던 것이 없어 라벨·화면 안·문서 순 " maxLongElse "개):")
            while (picked.Length < maxLongElse && rows.Length) {
                bi := 1
                for i, r in rows
                    if (r.rank < rows[bi].rank)
                        bi := i
                picked.Push(rows.RemoveAt(bi).el)
            }
        }
        for i, el in picked {
            if (i > 1 && !this.DumpLive()) {                    ; 첫 요소는 캐시 값만이라도 적음 (ElLine이 실시간 부분을 생략)
                out.Push("… (시간 한도 " budgetMs "ms·응답 느림으로 여기서 줄임)")
                break
            }
            out.Push(MaskDigits("#" i " " this.ElLine(el, win.x, win.y)))
        }
    }
    ; 짧은 줄 (찾던 것) - 종류 | 창 기준 위치·크기 | 화면 안/밖(방향) | 사용 | 펼침 (콤보·펼침 지원일 때만) - 이름·값은 적지 않음 (머리 줄에 라벨 이름)
    ;  - 위치·화면 밖은 캐시 값 / 사용·펼침은 실시간이라 한도 안에서만 (넘으면 '생략' - DumpLive·DumpTook)
    static DumpShort(it, win) {
        rc := it.rc
        s := it.ct "(" this.CtName(it.ct) ") | 창 " (rc.x - win.x) "," (rc.y - win.y) " " rc.w "x" rc.h " | " (it.off ? "화면 밖(" this.OffWhere(rc, win) ")" : "화면 안")
        if !this.DumpLive()
            return s " | 사용 생략"
        tp := A_TickCount
        s .= " | 사용 " this.GetEnabled(it.el)
        this.DumpTook(tp)
        if (it.ct == 50003 || (this.CachedProp(it.el, 30028, &has) && has)) {   ; 30028 = 펼침 지원 (dump 캐시 값)
            if !this.DumpLive()
                return s " | 펼침 생략"
            tp := A_TickCount
            s .= " | 펼침 " this.GetExpandState(it.el)
            this.DumpTook(tp)
        }
        return s
    }
    ; 화면 밖 요소가 창 기준 어디인지 (짧은 줄) - 아래 +n / 위 -n / 왼쪽 / 오른쪽 / 창 안이면 '스크롤 칸 밖' / 크기 0
    static OffWhere(rc, win) {
        if (rc.w <= 0 || rc.h <= 0)
            return "크기 0"
        if (!win.w || !win.h)
            return "창 크기 모름"
        if (rc.y >= win.y + win.h)
            return "창 기준 아래 +" (rc.y - (win.y + win.h))
        if (rc.y + rc.h <= win.y)
            return "창 기준 위 -" (win.y - (rc.y + rc.h))
        if (rc.x + rc.w <= win.x)
            return "창 기준 왼쪽"
        if (rc.x >= win.x + win.w)
            return "창 기준 오른쪽"
        return "창 안 - 스크롤 칸 밖"
    }
    ; 이유 문구에서 '찾던 것' 이름 뽑기 (2026-10-26) - 작은따옴표 '…'·대괄호 […] 안 글자가 라벨 목록(정확히 같은 이름)에 있을 때만
    ;  - 'Y'처럼 한 글자도 / 부분 맞추기 없음 ('저장 확인'은 '저장'이 아님) / 앞부분 라벨은 쓰지 않음 / 중복 없이 최대 5개
    static WantFromText(text) {
        out := [], seen := Map()
        if (text == "")
            return out
        pos := 1
        while (pos := RegExMatch(text, "'([^'\r\n]{1,40})'|\[([^\]\r\n]{1,40})\]", &m, pos)) {
            s := (m[1] != "") ? m[1] : m[2]
            pos += m.Len
            if (this.labels.Has(s) && !seen.Has(s)) {
                seen[s] := true, out.Push(s)
                if (out.Length >= 5)
                    break
            }
        }
        return out
    }
    ; 요소 한 줄 (DumpEls) - 이름은 NameShown 규칙, 값은 읽지 않음 (MaskDigits는 부르는 쪽)
    ;  - 머리(종류·이름·위치·화면 밖): 스캔에서 받은 요소는 캐시 값이라 빠름 / 캐시 없는 요소(커서 요소)는 실시간이라 한도 안에서만
    ;  - 상태·aria·동작·부모는 실시간 읽기가 섞임 -> 부분마다 한도를 보고 넘으면 '생략' (점검 A1 2026-10-24)
    static ElLine(el, wx, wy) {
        cached := this.CachedCT(el, &ct)                            ; 캐시 있는 요소인지 (스캔 요소 = 캐시)
        if (!cached) {
            if !this.DumpLive()
                return "(시간 한도·응답 느림으로 요소 정보 생략)"
            th := A_TickCount
            ct := el.CT
            this.DumpTook(th)
            if !this.DumpLive()
                return ct "(" this.CtName(ct) ") | (응답 느림 - 나머지 생략)"
            th := A_TickCount
        }
        name := Trim(el.Name), rc := el.Rect, off := el.Off
        if (!cached)
            this.DumpTook(th)
        s := ct "(" this.CtName(ct) ") | 이름 " this.NameShown(name, this.LabelOf(name))
           . " | 창 기준 " (rc.x - wx) "," (rc.y - wy) " " rc.w "x" rc.h " | " (off ? "화면 밖" : "화면 안")
        s .= " | 역할 " this.DumpText(el, 30101, 30) " | 클래스 " this.DumpText(el, 30012, 60)   ; 사용자 요청 2026-10-24 (캐시 먼저, 실시간은 한도 안 1회)
        Loop 7 {
            if !this.DumpLive() {
                s .= " | (시간 한도·응답 느림으로 여기부터 생략)"
                break
            }
            tp := A_TickCount
            switch A_Index {
                case 1: s .= " | 사용가능 " this.GetEnabled(el)
                case 2: s .= " | 선택 " this.GetIsSelected(el)
                case 3: s .= " 체크 " this.GetToggleState(el)
                case 4: s .= " 펼침 " this.GetExpandState(el)
                case 5: s .= " aria " this.AriaKeys(el)
                case 6: s .= " | 동작 " this.PatternList(el)
                case 7: s .= " | 부모 " this.ParentChain(el, 3)
            }
            if (A_Index <= 5)                                       ; 6·7은 안에서 읽기마다 봄
                this.DumpTook(tp)
        }
        return s
    }
    ; 요소 정보의 짧은 글 속성 (ARIA 역할 30101·클래스 이름 30012 - 사용자 요청 2026-10-24) -> ClipText 글 / '…생략' / '?'(못 읽음)
    ;  - 캐시 값 먼저 (스캔 요소: 클래스 이름은 모든 캐시 종류, 역할은 "dump") / 캐시에 없으면 한도 안에서만 실시간 1회 (DumpLive·DumpTook - 점검 A1 규칙)
    ;  - DumpEls 안에서만 씀 (밖에서는 한도가 0이라 캐시 값만)
    static DumpText(el, pid, lim) {
        if !this.CachedProp(el, pid, &v) {
            if !this.DumpLive()
                return "…생략"
            tp := A_TickCount
            ok := this.LiveProp(el, pid, &v)
            this.DumpTook(tp)
            if (!ok)
                return "?"
        }
        return this.ClipText(v, lim)
    }
    ; 기록용 짧은 글: 빈칸 묶음을 한 칸으로 -> lim자를 넘으면 앞 lim자 + '…(전체 n자)' / 빈 글 '-'
    ;  - '콜센터'·'고객님'이 들면 '(가림)' (이름 규칙과 같게 - 역할·클래스 이름에는 보통 없음) / 숫자는 줄 전체 MaskDigits가 가림
    static ClipText(v, lim := 60) {
        v := Trim(RegExReplace(v, "\s+", " "))
        if (v == "")
            return "-"
        if (InStr(v, "콜센터") || InStr(v, "고객님"))
            return "(가림)"
        return (StrLen(v) > lim) ? SubStr(v, 1, lim) "…(" StrLen(v) "자)" : v
    }
    static SetLabels(exact, prefix := "") {
        m := Map()
        for s in exact
            if (s != "")
                m[s] := true
        this.labels := m
        this.prefixes := IsObject(prefix) ? prefix : []
    }
    ; 라벨 목록에 있는 이름이면 그 라벨 (앞부분 라벨이면 '앞부분…'), 아니면 ""
    static LabelOf(name) {
        if (name != "" && this.labels.Has(name))
            return name
        for p in this.prefixes
            if (p != "" && SubStr(name, 1, StrLen(p)) == p)
                return p "…"
        return ""
    }
    ; 기록에 적을 이름: 라벨이면 그대로('앞부분…'(n자)), 아니면 '(이름 n자)' / '콜센터'·'고객님'이 들면 '(가림)' (고객 이름 - v6 후보 기록 규칙)
    ;  - lab을 생략하면 LabelOf로 찾음
    ;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 단서 조각 hit 인자('…' 포함 표시)를 뺌 - DumpEls의 hints와 함께, 넘기는 곳이 없었음)
    static NameShown(name, lab := -1) {
        if (name == "")
            return "(이름 없음)"
        if (InStr(name, "콜센터") || InStr(name, "고객님"))
            return "(가림)"
        if (lab == -1)
            lab := this.LabelOf(name)
        if (lab != "")
            return "'" lab "'" ((SubStr(lab, -1) == "…") ? "(" StrLen(name) "자)" : "")
        return "(이름 " StrLen(name) "자)"
    }
    static CtName(ct) {
        static m := Map(50000, "단추", 50002, "체크", 50003, "콤보", 50004, "편집칸", 50005, "링크", 50007, "목록항목", 50008, "목록"
            , 50013, "라디오", 50017, "상태표시", 50018, "탭", 50019, "탭항목", 50020, "글자", 50023, "트리", 50024, "트리항목", 50025, "사용자정의"
            , 50026, "묶음", 50029, "데이터항목", 50030, "문서", 50032, "창", 50033, "틀")
        return m.Has(ct) ? m[ct] : "?"
    }
    ; aria 중 selected·checked·expanded·pressed 네 키만 (다른 키에 값이 들어갈 수 있어서)
    static AriaKeys(el) {
        a := this.GetAria(el), s := "", pos := 1
        while (pos := RegExMatch(a, "i)(?:^|;)\s*(selected|checked|expanded|pressed)=(true|false|mixed)", &m, pos)) {
            s .= ((s != "") ? "," : "") m[1] "=" m[2]
            pos += m.Len
        }
        return (s != "") ? s : "-"
    }
    ; 지원 동작 - 패턴을 하나씩 받지 않고 '패턴 있음' 속성을 캐시로 (캐시에 없으면 실시간 속성 읽기 1회씩)
    ;  - DumpEls 안에서만 씀: 실시간 읽기마다 한도를 보고 넘으면 '…생략' (점검 A1)
    static PatternList(el) {
        static pats := [[30031, "Invoke"], [30036, "Select"], [30041, "Toggle"], [30028, "Expand"], [30043, "Value"], [30035, "ScrollItem"], [30090, "Legacy"]]
        s := ""
        for pp in pats {
            if !this.CachedProp(el, pp[1], &v) {
                if !this.DumpLive() {
                    s .= ((s != "") ? "," : "") "…생략"
                    break
                }
                tp := A_TickCount
                if !this.LiveProp(el, pp[1], &v)
                    v := 0
                this.DumpTook(tp)
            }
            if (v)
                s .= ((s != "") ? "," : "") pp[2]
        }
        return (s != "") ? s : "-"
    }
    ; 부모 n단계 (종류 + ARIA 역할 + 라벨 이름) - GetParentElementBuildCache(트리 탐색기 9번)로 "dump" 캐시와 함께 받아 단계마다 왕복 1회
    ;  - 역할은 그 캐시 값만 (실시간으로 더 읽지 않음 - 못 받으면 적지 않음) / 20자에서 자름 (사용자 요청 2026-10-24)
    static ParentChain(el, n := 3) {
        if !(w := this.Walker())
            return "-"
        cr := this.CacheReq("dump"), s := "", cur := el
        Loop n {
            if !this.DumpLive() {                                   ; DumpEls 안에서만 씀 - 단계마다 한도 (점검 A1)
                s .= ((s != "") ? " < " : "") "…생략"
                break
            }
            tp := A_TickCount
            p := 0
            try {
                if (cr)
                    ComCall(9, w, "Ptr", cur, "Ptr", cr, "Ptr*", &p)   ; GetParentElementBuildCache
                else
                    ComCall(3, w, "Ptr", cur, "Ptr*", &p)              ; GetParentElement
            }
            this.DumpTook(tp)
            if (!p)
                break
            cur := UIAEl(p)
            nm := Trim(cur.Name)
            role := (this.CachedProp(cur, 30101, &rv) && Trim(rv) != "") ? " " this.ClipText(rv, 20) : ""
            s .= ((s != "") ? " < " : "") cur.CT role " " this.NameShown(nm, this.LabelOf(nm))
        }
        return (s != "") ? s : "-"
    }
}

; ##########################################################
; ## [라이브러리 L7] 설정 파일 읽기 틀 (ConfigFile - 바뀐 때만 읽기 · 구역 잘라내기)
; ##########################################################

; ==========================================================
; [설정 관리 (ConfigFile)] 제품매핑 / 이력셋 / 증상목록 / 발송문구 / [옵션](선택 구역) 공통 처리
;  - 설정 원본: 같은 폴더의 HK_설정.txt (일반 텍스트, "===== [구역이름] =====" 줄로 구역이 나뉨)
;  - 수정시각+크기 스탬프가 바뀐 경우에만 다시 읽음 -> 설정 구역을 저장하면 다시 실행하지 않아도 다음 사용 때 반영
;  - 구역 내용을 parseFn에 넘김 -> { data, warnings } 반환, applyFn이 전역 변수에 반영 (true면 '읽음'으로 기억 / false면 다음 호출에 다시 읽음 - 예: 증상목록이 비어 있음)
;    (구역 줄이 없으면 parseFn 대신 emptyFn() 빈 값 + 경고 -> applyFn이 기본값 유지 여부를 정함)
;  - 형식이 잘못된 줄은 실행 로그에 기록하고 확인창으로 안내 (ConfigNotice.AddWarnings - 실행 파일 약속 함수 / 내용이 바뀔 때까지 1회, 매크로 실행 중이면 끝난 뒤)
;  - 사용: Configs.Product.Load() 등 (파일 변경 시에만 재파싱, 미변경 시 0ms)
;  - opts (선택 - 객체, v7 design_cfg 2.1): 구역 이름에 따른 갈래(v6 '옵션'·'제품매핑' 비교)를 등록 때 넘기는 값으로 옮김 -> 이 틀은 구역 이름을 모름
;     · optional: true = 구역 줄이 없어도 경고하지 않음 ([옵션] - 개선사항 2-3)
;     · missText: 구역 줄이 없을 때 경고 문구 (생략하면 "… 줄이 없어 기본값을 사용합니다")
;     · missFn  : 구역 줄이 없을 때 파일 전체 글을 받아 덧붙일 경고 1건(없으면 "")을 돌려주는 함수 ([옵션]의 StrayOptionLinesNote - 검토 지적 #16)
;  - v7 결정 (2026-10-23): c54 '코드가 붙여넣어진 설정' 감지(정적 표시·구역 이름 목록 함수)를 뺌 / c58 ANSI 저장 기록 줄을 뺌 (형식 자동 판별 읽기는 그대로)
;  ※ hud_config.ini는 사용자가 편집하는 설정이 아니라 세션 상태 저장소이므로 별도 관리 (SaveSessionState / LoadSessionState)
; ==========================================================
class ConfigFile {
    __New(path, section, parseFn, applyFn, emptyFn, opts := "") {
        SplitPath(path, &fileName)
        o := IsObject(opts) ? opts : {}
        this.path      := path
        this.section   := section      ; 설정 파일 안의 구역 이름 (예: "제품매핑")
        this.label     := fileName " [" section "]"   ; 로그·안내용 이름 (예: "HK_설정.txt [제품매핑]")
        this.parseFn   := parseFn
        this.applyFn   := applyFn
        this.emptyFn   := emptyFn      ; 구역이 없을 때 넘길 빈 값을 만드는 함수 (호출마다 새 객체)
        this.optional  := o.HasOwnProp("optional") && o.optional
        this.missText  := o.HasOwnProp("missText") ? o.missText : "설정 구역에 '===== [" section "] =====' 줄이 없어 기본값을 사용합니다"
        this.missFn    := o.HasOwnProp("missFn") ? o.missFn : ""
        this.stamp     := ""
        this.loaded    := false
        this.warnedKey := ""           ; 마지막으로 경고 확인창을 띄운 '스탬프 + 경고 내용' (같은 내용이면 다시 알리지 않음)
    }

    ; 반환: 이번 호출에서 파일을 다시 읽었으면 true (변경 없음·파일 없음은 false, 0ms)
    Load() {
        if !FileExist(this.path) {     ; 파일이 없으면 기본값 그대로 (시작 시 ConfigNotice.SetMissing으로 1회 안내)
            this.stamp  := ""
            this.loaded := false
            return false
        }
        stamp := SafeGetFileStamp(this.path)
        if (stamp != "" && stamp == this.stamp && this.loaded)
            return false
        ; 형식 자동 판별: UTF-8(권장) / 예전 메모장 기본값 ANSI(CP949)로 저장해도 한글 구역 이름이 깨지지 않음
        try text := ReadTextAuto(this.path)
        catch
            return false
        sec := ExtractSettingsSection(text, this.section)
        if (sec.found)
            res := this.parseFn.Call(sec.text)
        else {
            res := { data: this.emptyFn.Call(), warnings: [] }
            if (!this.optional)
                res.warnings.Push(this.missText)
            if (this.missFn != "" && (extra := this.missFn.Call(text)) != "")
                res.warnings.Push(extra)
        }
        if (this.applyFn.Call(res.data)) {
            this.stamp  := stamp
            this.loaded := true
        }
        ; 적용 실패(예: 증상목록이 비어 있음)로 매 호출마다 다시 읽더라도 알림은 내용이 바뀔 때까지 1회만
        ;  - 기준: 파일 스탬프 + 경고 내용 (스탬프를 못 읽는 경우("")에도 같은 경고로 확인창이 반복해서 뜨지 않도록)
        if (res.warnings.Length) {
            wText := ""
            for w in res.warnings
                wText .= "|" w
            if ((stamp "|" wText) != this.warnedKey) {
                this.warnedKey := stamp "|" wText
                for w in res.warnings
                    Log("CFG  " this.label ": " w)
                ConfigNotice.AddWarnings(this.label, res.warnings)   ; 실행 파일 약속 함수 (확인창)
            }
        }
        return true
    }
}

; ----------------------------------------------------------
; [설정 구역 읽기] 설정 파일(HK_설정.txt) 전체에서 "===== [구역이름] =====" 줄부터 다음 구역 표시 줄 직전까지의 내용을 반환
;  반환: { found: 구역 존재 여부, text: 구역 내용 }
;  (v4 형식(.ahk 안 "/* ===== 설정 시작" ~ "*/" 주석 구역) 지원은 v6에서 뺌 - HK_설정.txt는 파일 전체가 설정인 일반 텍스트)
; ----------------------------------------------------------
ExtractSettingsSection(fileText, name) {
    inSection := false, found := false, text := "", n := 0
    Loop Parse, fileText, "`n", "`r" {
        if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$", &m) {
            inSection := (m[1] == name)
            if (inSection)
                found := true
            continue
        }
        if (inSection)
            text .= (n++ ? "`n" : "") A_LoopField   ; 줄 사이만 줄바꿈 (v5의 줄 배열 -> 합치기와 같은 결과)
    }
    return { found: found, text: text }
}

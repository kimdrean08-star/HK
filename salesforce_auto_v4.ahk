#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [구성]  업무 PC에는 아래 두 파일을 같은 폴더에 둡니다 (각각 전체 복사 -> 붙여넣기)
;  - 이 파일(HK_v2.ahk) : 기본 설정 / 전역 변수 / 시작 초기화 / 모든 단축키 / 비상 중지 / 창 등록
;  - HK_설정.ahk         : 맨 위 [설정 구역](제품매핑/증상목록/이력셋/발송문구) + 공통 코드 파트 1~8
;                          (Ctrl+F 로 "## [파트" 검색하면 각 파트로 이동)
;  ※ hud_config.ini 는 실행 중 자동으로 만들어지는 상태 저장 파일이라 옮길 필요 없음
; ==========================================================


; ==========================================================
; [기본 환경 및 마우스/키보드 훅 최적화 설정 (v4 순수 UIA 에디션)]
; ==========================================================
#UseHook true                ; 모든 핫키에 저수준 키보드 훅(WH_KEYBOARD_LL) 강제 적용 (기본 F1~F12 기능 원천 차단)
A_MenuMaskKey := "vkE8"      ; Alt/Win 핫키 및 창 전환 시 상단 메뉴바(Alt 모드) 활성화 원천 차단
ListLines(false)             ; 실행 로그 기록 중단 (인터프리터 오버헤드 제거)
KeyHistory(0)                ; 키 히스토리 버퍼 해제
ProcessSetPriority("Normal") ; 크롬 렌더러와 CPU 경쟁 방지 (크롬 프리징/먹통 해결)
SetTitleMatchMode(2)
CoordMode("Mouse", "Screen")
SendMode("Event")            ; SendInput 실행 중 키보드 훅이 일시 해제되어 F1(도움말)/F5(새로고침)가 새어나가는 현상 원천 차단
SetKeyDelay(-1, -1)          ; Event 모드에서도 0ms 딜레이로 초고속 키 전송 유지
SetStoreCapsLockMode(false)  ; 키 전송 때 CapsLock을 껐다 켜지 않음 (기본값은 전송마다 토글 -> 표시등 깜빡임/복원 누락)
                             ;  - 글자 입력(SendText)은 유니코드 문자로 직접 보내 CapsLock 영향 없음
                             ;  - Ctrl+C/V/A, Enter, Tab 같은 단축키는 CapsLock과 무관
SetDefaultMouseSpeed(0)      ; 마우스 순간이동 (딜레이 0ms)
SetControlDelay(10)          ; 크롬 프로세스 메시지 펌프 데드락 방지 (10ms 안정 딜레이)
SetWinDelay(10)              ; WinActivate 창 전환 메시지 안정화 대기

; ==========================================================
; [전역 에러 트랩 안전장치]
; 예외 발생 시 마우스 제어권 즉시 복구, 진행 툴팁 정리, 실행 플래그 해제
; (try 밖에서 예외가 나도 IsMacroRunning이 true로 고착되어 모든 단축키가 "진행 중"으로 막히는 사고 방지)
; ==========================================================
OnError(HandleGlobalError)
HandleGlobalError(thrown, mode) {
    global IsMacroRunning, IsConfirming
    try BlockInput("MouseMoveOff")
    ToolTip()
    ; 오류 위치: 파일 분리(lib\*.ahk) 이후 줄 번호만으로는 위치를 알 수 없으므로 파일 이름도 함께 기록
    errFile := ""
    try SplitPath(thrown.File, &errFile)
    try Log("ERR  " (IsObject(thrown) ? (thrown.Message " | " thrown.What " | " errFile " " thrown.Line "줄") : String(thrown)) " (mode=" mode ")")
    ; 계속 진행 가능한 오류(mode = "Return": 오류창에서 '계속' 선택 시 매크로가 이어서 실행됨)는 플래그 유지
    ; (플래그를 풀면 실행 중인 매크로의 SafeClick만 거부되고 뒤따르는 키 입력은 그대로 나가는 사고 위험)
    if (mode != "Return") {
        IsMacroRunning := false
        IsConfirming   := false
    }
    return false
}

; ==========================================================
; [전역 변수 - 최상단 일괄 선언 (슈퍼글로벌)]
; ==========================================================
; 외부 데이터 파일 경로 (Rule 6: 데이터와 로직의 철저한 분리)
global WorkFilePath         := A_Desktop "\업무.txt"
global SettingsFile         := A_ScriptDir "\HK_설정.ahk"      ; 설정 구역(제품매핑/이력셋/증상목록/발송문구) + 공통 코드 (#Include 대상과 동일)
global HudIniFile           := A_ScriptDir "\hud_config.ini"

; [단계별 실행 로그] logs\auto_YYYYMMDD.log (14일 보관 / hud_config.ini [Debug] Log=0 으로 끄기)
global LogDir               := A_ScriptDir "\logs"
global LogEnabled           := true

; [업무.txt 전용 메모장 창 식별] 파일명 기준 (GetWorkNotepadHwnd에서 "업무.txt - 메모장" / "업무 - 메모장" 제목만 정확히 매칭)
SplitPath(WorkFilePath, &WorkFileName, , , &WorkFileNameNoExt)

; [계약번호 유효성 패턴] 7~10자리 숫자 + 0으로 시작 불가 (국내 전화번호는 항상 0으로 시작하므로 원천 배제)
;  -> 계약번호가 항상 8자리라면 "^[1-9]\d{7}$" 로 더 엄격하게 조정 가능
global ContractNoPattern    := "^[1-9]\d{6,9}$"
global DummyContractNo      := "12345678"

; 외부 설정 파일 파싱 결과 (ConfigFile이 파일 변경 시에만 다시 읽어 갱신)
global ProductMap           := Map()
global HistoryTemplates     := Map()
global Configs              := ""   ; 시작 초기화에서 ConfigFile 4개 등록 (Product / History / Symptom / Send)

; 팝업 및 워크플로우 컨텍스트 (단일 PopupManager 클래스로 팝업 상태 통합 관리)
global PrevHwnd               := 0
global VarPrevHwnd            := 0
global Step3Context           := {}

; [상담 세션 전역 변수]
global CurrentCustomerName  := ""  ; 고객명
global CurrentPhoneNumber   := ""  ; 인입번호
global CurrentArsType       := ""  ; ARS 구분
global CurrentContractNo    := ""  ; 계약번호
global CurrentProductGroup  := ""  ; 제품군

; 클립보드 원본 백업 (F2 1부 -> 2부 구간 유지 및 F3 무손실 복원용)
global Step3ClipBak         := ""
global Step3ClipBakAll      := ""   ; 텍스트가 없는 클립보드(이미지 등)일 때만 바이너리 백업
global Step4ClipBakText     := ""
global Step4ClipBakAll      := ""

; 실시간 미니 HUD
global IsHudVisible         := true
global HudGui               := ""
global HudTextCtrl          := ""

; 전담 상담 세일즈포스 크롬 창 고정 ID (Lock-on)
global TargetChromeHwnd     := 0

; 소프트폰(LGE 서비스 Softphone) 전용 크롬 창 고정 ID (F6 -> [F2]로 등록)
global SoftphoneChromeHwnd  := 0

; F1 콜 대기 -> 통화중 감시 상태
global IsWaitingCall        := false
global WaitCallStartTick    := 0
; 통화 연결 감지 후 화면이 아직 직전 고객일 때 백그라운드 재확인 상태 (최대 10초)
global StaleRecheck         := { active: false, hwnd: 0, prevPhone: "", startTick: 0 }

; 매크로 동작 실행 상태 플래그 (Esc 비상 중지용) - BeginMacro / EndMacro로만 켜고 끔
global IsMacroRunning       := false
global MacroName            := ""   ; 실행 중 매크로 이름 (로그용)
global MacroStartTick       := 0    ; 실행 시작 시각 (소요시간 로그용)

; F2 계약번호 확인창(MsgBox) 표시 중 플래그 (매크로 실행 상태는 유지한 채 Esc만 확인창 취소로 통과)
global IsConfirming         := false

; 상담 결과 추천 모달 감시 시작 시각 (최대 120초 후 자동 종료)
global RecommendWatchStartTick := 0

; 검색 도구 서랍의 직전 성공 검색 기록 (같은 검색어 + 같은 목록일 때만 재검색 생략)
global LastProdSearch    := { term: "", sig: "" }
global LastSympSearch    := { term: "", sig: "" }
global RegGuide          := { active: false, startTick: 0, lastHwnd: 0, lastMissing: "" }   ; 시작 시 창 등록(F6) 안내 상태

; 증상 매핑 목록 (HK_설정.ahk [증상목록] 구역과 실시간 동기화, 기본 6종 fallback)
global SymptomList := [
    { name: "계약 관련",      keyword: "계약 관련" },
    { name: "결제 방법",      keyword: "결제 방법" },
    { name: "케어십 해지",    keyword: "케어십 해지" },
    { name: "계약 해지/반환", keyword: "계약 해지/반환" },
    { name: "명의 변경/상이", keyword: "명의 변경" },
    { name: "유지 관리",      keyword: "유지 관리" }
]

; [F3 발송업무 자동 입력 제목 & 본문 (HK_설정.ahk [발송문구] 구역과 실시간 동기화)]
global SendTitleText := "[LG전자] 고객님, 안녕하세요."
global SendContentText :=
(
"LG전자 고객센터 김드린입니다.

고객님, 어렵게 연락 주시고도 좋은 말씀해 주셔서 제가 상담을 잘 마칠 수 있었습니다. 어렵게 연결 되었던 만큼, 상담이 도움이 되었길 바랍니다.

언제든 연락 주시면 늘 최선을 다해 상담 하겠습니다. 언제나 기분 좋은 일들만 가득하시길 바라겠습니다. 감사합니다.

※ 가전구독 결제 및 계약 정보 확인/변경은 LGE.COM 앱 또는 홈페이지에서 간편하게 이용하실 수 있습니다.
▶ LG전자 가전구독 홈페이지 바로가기 ☞ https://www.lge.co.kr/care-solutions
▶ ① 결제정보 변경 (로그인→마이페이지 [구독관리]→계약현황 하단 [납부방법 변경]) *계약자 명의 결제 수단만 변경가능 ② 멤버십포인트 요금 차감신청 (로그인→마이페이지 [구독관리]→계약현황 하단 [멤버십포인트]) ③ 정기방문/자가관리 일정 (로그인→마이페이지 [구독관리]→[방문일정/예약])
▶ LG전자 고객센터: 1544-7777 (ARS `"구독`" 선택)"
)

; ==========================================================
; [스크립트 시작 초기화]
; ==========================================================
try LogEnabled := (IniRead(HudIniFile, "Debug", "Log", "1") != "0")
CleanupOldLogs(14)
Log("==== 스크립트 시작 (v4, AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")
; 설정 4종은 모두 HK_설정.ahk 맨 위 [설정 구역]에서 읽음 (파일이 없을 수는 없으므로 기본 파일 생성 없음)
Configs := {
    Product: ConfigFile(SettingsFile, "HK_설정.ahk [제품매핑]", ParseProductMapSection,       ApplyProductMap),
    History: ConfigFile(SettingsFile, "HK_설정.ahk [이력셋]",   ParseHistoryTemplatesSection, ApplyHistoryTemplates),
    Symptom: ConfigFile(SettingsFile, "HK_설정.ahk [증상목록]", ParseSymptomListSection,      ApplySymptomList),
    Send:    ConfigFile(SettingsFile, "HK_설정.ahk [발송문구]", ParseSendMessageSection,      ApplySendMessage)
}
LoadProductMap()
LoadHistoryTemplates()
LoadSymptomList()
LoadSendMessageTemplate()
wasStopped := LoadSessionState()
CreateHudGui()
if (wasStopped)
    Tip("🛑 [비상 중지] 매크로가 즉시 중단되었습니다!", 2000)
else if (A_ScreenDPI != 96)
    ; 일부 보정 좌표(드롭다운/라디오/목록 행 간격 등)는 1920x1080 / 배율 100%(96 DPI) 기준 -> 배율이 다르면 클릭 위치가 어긋날 수 있음
    Tip("⚠️ 디스플레이 배율이 100%가 아닙니다 (현재 " Round(A_ScreenDPI / 96 * 100) "%).`n일부 보정 좌표가 어긋날 수 있으니 배율 100%로 설정해주세요.", 5000)
else
    Tip("✅ [v4 순수 UIA] 가동 준비 완료 (F1:인입추출, F2:상담입력, F3:발송업무, F4:이력셋/변수, F6:창등록, F7:HUD, F8:일시정지, F12:새로고침)", 3000)
; 메인 상담창/소프트폰 창 등록이 빠져 있으면(재부팅·크롬 재시작 후) 시작 직후 F6 등록 안내 자동 진행
SetTimer(StartupWindowRegistration, -(wasStopped ? 2200 : 3200))

; ==========================================================
; [메인 단축키 (F1 ~ F8 단독 실행 + 팝업 오픈 시 F1 ~ F11 선택 자동 전환)]
; F1  (Alt+`)   : [1단계] 고객정보 추출 -> 메모장 기록 -> 2번 탭 이동
; F2  (Alt+1)   : [2단계] 세일즈포스 상담 입력 12단계 완결
; F3  (Alt+3)   : [3단계] 발송 제목 & 내용 초고속 자동 입력
; F4  (Alt+2/4) : [4단계] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업
; F5            : (기본 기능 유지 - 브라우저/시스템 새로고침)
; F9 ~ F11      : (기본 기능 유지 - 엑셀 F9 다시 계산 / F10 메뉴 / 크롬 F11 전체 화면 등, 선택 팝업이 열려 있을 때만 9~11번 항목 선택)
;                 (F5·F9~F11 포함 모든 F키는 자동화 진행 중에만 막음 - 진행 중 새로 고침·메뉴 열림 방지)
; F6  (Alt+Q)   : 크롬 창 등록 팝업 ([F1] 메인 상담창 / [F2] 소프트폰 창)
; F7            : HUD 온/오프 토글 (드래그로 위치 이동)
; F8            : 자동화 일시정지 / 활성화 토글
; F12           : 스크립트 새로고침 (Reload)
; Esc           : [비상정지] 매크로 동작 중 즉시 강제 올스톱 & 스크립트 리셋
; ==========================================================
LockTargetChrome() {
    global IsMacroRunning
    if (IsMacroRunning)   ; 매크로 진행 중 창 등록 팝업 차단 (입력 꼬임 방지)
        return
    if PopupManager.IsActive("winlock") {
        PopupManager.Close()
        return
    }
    if !WinActive("ahk_exe chrome.exe") {
        Tip("⚠️ 등록할 크롬(Chrome) 창을 클릭한 상태에서 F6 또는 Alt+Q를 눌러주세요.", 2500)
        return
    }
    ShowWindowLockMenu(WinActive("A"))
}

; ==========================================================
; [F6 창 등록 팝업] 현재 활성 크롬 창을 메인 상담창 또는 소프트폰 창으로 등록
; ==========================================================
ShowWindowLockMenu(hwnd) {
    global TargetChromeHwnd, SoftphoneChromeHwnd

    title := ""
    try title := WinGetTitle("ahk_id " hwnd)
    shortTitle := (StrLen(title) > 34) ? SubStr(title, 1, 34) "…" : title

    mainState := !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? "미등록" : (TargetChromeHwnd == hwnd) ? "현재 창" : "등록됨"
    softState := !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? "미등록" : (SoftphoneChromeHwnd == hwnd) ? "현재 창" : "등록됨"

    PopupManager.Show({
        id: "winlock",
        title: "크롬 창 등록",
        header: "=== 📌 크롬 창 등록 ===",
        width: 380,
        toggleKey: "F6",
        footer: "[F1 / F2] 선택   |   [Esc] 닫기",
        rows: [
            { text: "대상: " shortTitle, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
            { key: "F1", text: "[F1]  📌 메인 상담창으로 등록  (" mainState ")", color: "81C784", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "main") },
            { key: "F2", text: "[F2]  📞 소프트폰 창으로 등록  (" softState ")", color: "4FC3F7", stepY: 32, action: (*) => RegisterLockedWindow(hwnd, "softphone") }
        ]
    })
}

; kind: "main" = 메인 상담창 / "softphone" = 소프트폰 창
RegisterLockedWindow(hwnd, kind) {
    global TargetChromeHwnd, SoftphoneChromeHwnd
    if (!hwnd || !WinExist("ahk_id " hwnd)) {
        Tip("⚠️ 등록할 창을 찾을 수 없습니다. 다시 시도해주세요.", 2000)
        return
    }
    if (kind == "main") {
        TargetChromeHwnd := hwnd
        if (SoftphoneChromeHwnd == hwnd)   ; 같은 창을 두 역할로 중복 등록 방지
            SoftphoneChromeHwnd := 0
        SaveSessionState()
        Tip("📌 [메인 상담창 등록 완료] F1~F4 상담 작업이 이 창에서 실행됩니다.", 2000)
    } else {
        SoftphoneChromeHwnd := hwnd
        if (TargetChromeHwnd == hwnd)
            TargetChromeHwnd := 0
        SaveSessionState()
        Tip("📞 [소프트폰 창 등록 완료] F1 실행 시 업무예약 체크 & 콜대기가 백그라운드에서 진행됩니다.", 2500)
    }
}

; ==========================================================
; [시작 시 창 등록(F6) 안내] 등록은 창 고유 번호(핸들)로 저장되므로 재부팅·크롬 재시작 후에는 다시 등록해야 함
;  - 메인 상담창 / 소프트폰 창 중 등록이 빠진 것이 있으면 스크립트 시작 직후 안내 시작
;  - 크롬 창을 클릭(활성화)하는 즉시 F6 등록 메뉴를 띄움 (F1: 메인 상담창 / F2: 소프트폰)
;  - 둘 다 등록되면 자동 종료 / Esc: 안내 끄기(나중에 F6으로 직접 등록) / 5분이 지나면 자동 종료
;  - 같은 창에서 메뉴를 Esc로 닫으면 그 창은 다시 묻지 않음 (다른 크롬 창을 클릭하면 다시 안내)
;  - F12 새로고침·비상 중지처럼 창이 그대로면 등록이 복원되므로 묻지 않음
; ==========================================================
StartupWindowRegistration() {
    global RegGuide
    missing := MissingRegistrations()
    if (missing == "")
        return
    RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0, lastMissing: missing }
    Log("REG  시작 시 창 등록 안내 (미등록: " missing ")")
    Tip("📌 [창 등록 필요] " missing " 창이 등록되지 않았습니다.`n등록할 크롬 창을 클릭하면 등록 메뉴가 열립니다.`n(Esc: 나중에 F6으로 직접 등록)", 8000)
    SetTimer(RegGuideTick, 300)
}

; 등록이 빠진 창 이름 ("" = 모두 등록됨) - 제목으로 찾는 예비 경로는 등록으로 치지 않음
MissingRegistrations() {
    global TargetChromeHwnd, SoftphoneChromeHwnd
    s := ""
    if !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd))
        s .= "메인 상담창"
    if !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd))
        s .= (s != "" ? " / " : "") "소프트폰"
    return s
}

StopRegGuide(msg := "") {
    global RegGuide
    SetTimer(RegGuideTick, 0)
    RegGuide.active := false
    if (msg != "")
        Tip(msg, 3000)
}

RegGuideTick() {
    global RegGuide, IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd
    if (!RegGuide.active) {
        SetTimer(RegGuideTick, 0)
        return
    }
    if (PopupManager.IsOpen || IsMacroRunning || IsConfirming)   ; 등록 메뉴(또는 다른 팝업/작업) 진행 중이면 대기
        return
    missing := MissingRegistrations()
    if (missing == "") {
        Log("REG  창 등록 완료")
        StopRegGuide("✅ [창 등록 완료] 메인 상담창과 소프트폰 창이 모두 등록되었습니다.")
        return
    }
    if ((A_TickCount - RegGuide.startTick) > 300000) {
        StopRegGuide("ℹ️ 창 등록 안내를 마칩니다. 필요하면 크롬 창을 클릭하고 F6을 눌러 등록하세요.")
        return
    }
    if (missing != RegGuide.lastMissing) {   ; 하나 등록됨 -> 남은 창 안내
        RegGuide.lastMissing := missing
        Tip("📌 [창 등록] 이제 " missing " 창을 클릭하면 등록 메뉴가 열립니다. (Esc: 나중에)", 6000)
    }
    hwnd := WinActive("ahk_exe chrome.exe")
    if (!hwnd || hwnd == RegGuide.lastHwnd || hwnd == TargetChromeHwnd || hwnd == SoftphoneChromeHwnd)
        return
    RegGuide.lastHwnd := hwnd
    ShowWindowLockMenu(hwnd)
}


; [매크로 실행 중 기존 F1~F12 기능(F1 도움말, F3 검색, F5 새로고침, F10 메뉴, F11 전체화면, F12 개발자도구) 100% 원천 차단]
; Send("^c") 등 가상 Ctrl/Alt/Shift 조작 중에 F키 연타/키업이 겹쳐도 와일드카드(*)로 전부 흡수
#HotIf IsMacroRunning
*F1::
*F2::
*F3::
*F4::
*F5::
*F6::
*F7::
*F8::
*F9::
*F10::
*F11::
*F12::
*F1 up::
*F2 up::
*F3 up::
*F4 up::
*F5 up::
*F6 up::
*F7 up::
*F8 up::
*F9 up::
*F10 up::
*F11 up::
*F12 up:: return
#HotIf

$F1::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F1")  : ProcessFirstChromeData()
$F2::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F2")  : ProcessStep3_Salesforce()
$F3::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F3")  : ProcessStep4_SendMessage()
$F4::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F4")  : ShowHistoryMenu()
$F6::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F6")  : LockTargetChrome()
$F7::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F7")  : ToggleHud()

; 스크립트가 쓰는 F키(F1~F4·F6~F8·F12)의 KeyUp 이벤트도 OS/브라우저로 전달되지 않도록 전역 흡수 (F1 도움말 등 원천 차단)
;  (쓰지 않는 F5·F9~F11은 풀어 둠 - 아래 '팝업 오픈 시 보조 핫키'에서 팝업이 열려 있을 때만 사용, 사용자 요청)
$F1 up::
$F2 up::
$F3 up::
$F4 up::
$F6 up::
$F7 up::
$F8 up::
$F12 up:: return

; 기존 Alt 조합 단축키도 보조 호환 유지
!q::      LockTargetChrome()
!SC029::  ProcessFirstChromeData()
!1::      ProcessStep3_Salesforce()
!2::      ShowHistoryMenu()
!3::      ProcessStep4_SendMessage()
!4::      ShowHistoryMenu()

#SuspendExempt
; ==========================================================
; [Esc] 비상 중지 (Emergency Kill Switch)
; 매크로 동작 중에 Esc를 누르면 진행 중인 모든 동작 즉시 올스톱 & 스크립트 리셋
; (세션 변수 및 HUD 정보는 안전 보존, 평상시에는 100% 정상 작동)
; ==========================================================
EmergencyStopMacro() {
    global IsMacroRunning, Step3Context, Step4ClipBakAll, Step4ClipBakText
    try BlockInput("MouseMoveOff")
    Log("STOP 비상 중지 (진행 중 매크로 강제 종료 후 리로드)")
    IsMacroRunning := false
    Step3Context := {}
    StopRecommendWatcher()
    PopupManager.Close()
    StopSoftphoneCallWatcher()
    StopStalePhoneRecheck()
    ; [클립보드 복원] 현재 진행 중인 매크로의 백업만 복원 (각 매크로 종료 시 백업이 비워지므로 과거 백업 오복원 없음)
    ;  - F2(Alt+1) 진행 중: Step3ClipBak / F3(Alt+3) 진행 중: Step4ClipBak* / F1(Alt+`) 진행 중: 백업 없음 -> 복원 생략
    RestoreStep3Clipboard()
    if (IsObject(Step4ClipBakAll) || Step4ClipBakText != "") {
        SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText)
        Step4ClipBakAll := "", Step4ClipBakText := ""
    }
    SaveSessionState(true)
    Reload()
}

~*Esc:: {
    global IsMacroRunning, IsWaitingCall, IsConfirming, StaleRecheck, RegGuide
    if (IsConfirming)     ; F2 계약번호 확인창의 Esc는 확인창 취소로만 동작 (비상 중지 / 콜대기 취소 X)
        return
    if (IsMacroRunning) {
        EmergencyStopMacro()
    } else if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        Tip("❌ [F1] 통화 연결 대기가 취소되었습니다.", 1500)
    } else if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        Tip("❌ [F1] 직전 고객 화면 재확인이 취소되었습니다.", 1500)
    } else if (RegGuide.active) {
        StopRegGuide("ℹ️ 창 등록 안내를 껐습니다. 필요하면 크롬 창을 클릭하고 F6을 눌러 등록하세요.")
    }
}

$F8:: {
    if (!A_IsSuspended && PopupManager.IsOpen) {
        PopupManager.HandleKey("F8")
        return
    }
    Suspend(-1)
    if (A_IsSuspended)
        Tip("⏸️ [자동화 일시정지] 단축키가 잠시 중단되었습니다.`n(다시 켜려면 F8을 누르세요)", 2500)
    else
        Tip("▶️ [자동화 가동] 단축키가 다시 정상 작동합니다!", 2000)
}

$F12:: {
    global IsMacroRunning
    if (IsMacroRunning) {   ; 매크로 진행 중 새로고침은 비상 중지 경로로 처리 (클립보드 백업 복원 후 리로드)
        EmergencyStopMacro()
        return
    }
    Tip("🔄 스크립트 새로고침", 800)
    Reload()
}
#SuspendExempt false

; ==========================================================
; [팝업 오픈 시 보조 핫키 (F5 / F9 ~ F12 / Esc)]
;  - F9·F10·F11: 스크립트는 선택 팝업(증상 등 9~11번 항목)이 열려 있을 때만 사용 -> 평소에는 다른 프로그램의 원래 기능 그대로
;    팝업에서 누른 키는 뗄 때 신호도 흡수 (누르는 순간 팝업이 닫혀도 떼는 신호만 프로그램에 가서 F10 메뉴줄이 열리지 않도록)
; ==========================================================
#HotIf PopupManager.IsOpen
$F5:: PopupManager.HandleKey("F5")
$F5 up:: return
$F9::  PopupFKey("F9")
$F10:: PopupFKey("F10")
$F11:: PopupFKey("F11")
$F12:: PopupManager.HandleKey("F12")
$F12 up:: return
Esc:: PopupManager.Cancel()
#HotIf PopupFKey("", true)
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf

; 팝업에서 F9~F11을 누름(k) / 그 키를 뗄 때 흡수할지 확인(checkUp) / 뗀 뒤 정리(releaseUp)
;  - #HotIf 판정 중의 A_ThisHotkey = 판정 중인 단축키 이름 ("$F9 up" 등)
;  - 눌린 기록은 3초 뒤 무효 (자동화 진행 중 차단 단축키가 대신 뗌 신호를 받아 기록이 남은 경우, 다음 평소 F키를 막지 않도록)
PopupFKey(k, checkUp := false, releaseUp := false) {
    static pend := Map()
    key := RegExReplace(A_ThisHotkey, "i)^\$|\s+up$")
    if (checkUp)
        return (pend.Has(key) && A_TickCount - pend[key] < 3000)
    if (releaseUp) {
        if pend.Has(key)
            pend.Delete(key)
        return
    }
    pend[k] := A_TickCount
    PopupManager.HandleKey(k)
}

; ==========================================================
; [설정 + 공통 코드] 같은 폴더의 HK_설정.ahk (설정 구역 + 함수/클래스 정의, 자동 실행 코드 없음)
; ==========================================================
#Include %A_ScriptDir%\HK_설정.ahk

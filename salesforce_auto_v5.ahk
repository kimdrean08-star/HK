#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [구성]  업무 PC에는 아래 두 파일을 같은 폴더에 둡니다 (각각 전체 복사 -> 붙여넣기)
;  - 이 파일(HK_v5.ahk)   : 모든 코드 (기본 설정 / 단축키 / 공통 코드 파트 1~8)
;                          -> 코드를 업데이트할 때는 이 파일만 바꾸면 됨 (Ctrl+F 로 "## [파트" 검색하면 각 파트로 이동)
;  - HK_설정_v5.txt       : 설정 (제품매핑/증상목록/이력셋/발송문구) - 일반 텍스트, 코드 업데이트 때 그대로 둠
;  ※ hud_config.ini 는 실행 중 자동으로 만들어지는 상태 저장 파일 (v4와 같은 폴더면 창 등록·세션 정보 공유)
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
global SettingsFile         := A_ScriptDir "\HK_설정_v5.txt"   ; 설정 파일(제품매핑/이력셋/증상목록/발송문구, 일반 텍스트 - #Include 하지 않고 읽기만)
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

; 증상 매핑 목록 (HK_설정_v5.txt [증상목록] 구역과 실시간 동기화, 기본 6종 fallback)
global SymptomList := [
    { name: "계약 관련",      keyword: "계약 관련" },
    { name: "결제 방법",      keyword: "결제 방법" },
    { name: "케어십 해지",    keyword: "케어십 해지" },
    { name: "계약 해지/반환", keyword: "계약 해지/반환" },
    { name: "명의 변경/상이", keyword: "명의 변경" },
    { name: "유지 관리",      keyword: "유지 관리" }
]

; [F3 발송업무 자동 입력 제목 & 본문 (HK_설정_v5.txt [발송문구] 구역과 실시간 동기화)]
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
Log("==== 스크립트 시작 (v5, AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")
; 설정 4종은 모두 HK_설정_v5.txt 에서 읽음 (파일이 없으면 기본값 + 시작 시 안내)
Configs := {
    Product: ConfigFile(SettingsFile, "HK_설정_v5.txt [제품매핑]", ParseProductMapSection,       ApplyProductMap),
    History: ConfigFile(SettingsFile, "HK_설정_v5.txt [이력셋]",   ParseHistoryTemplatesSection, ApplyHistoryTemplates),
    Symptom: ConfigFile(SettingsFile, "HK_설정_v5.txt [증상목록]", ParseSymptomListSection,      ApplySymptomList),
    Send:    ConfigFile(SettingsFile, "HK_설정_v5.txt [발송문구]", ParseSendMessageSection,      ApplySendMessage)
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
    Tip("✅ [v5] 가동 준비 완료 (F1:인입추출, F2:상담입력, F3:발송업무, F4:이력셋/변수, F6:창등록, F7:HUD, F8:일시정지, F12:새로고침)", 3000)
; 메인 상담창/소프트폰 창 등록이 빠져 있으면(재부팅·크롬 재시작 후) 시작 직후 F6 등록 안내 자동 진행
SetTimer(StartupWindowRegistration, -(wasStopped ? 2200 : 3200))

; ==========================================================
; [메인 단축키 (F1 ~ F8 단독 실행 + 팝업 오픈 시 F1 ~ F11 선택 자동 전환)]
; F1  (Alt+`)   : [1단계] 고객정보 추출 -> 메모장 기록 -> 2번 탭 이동
; F2  (Alt+1)   : [2단계] 세일즈포스 상담 입력 12단계 완결
; F3  (Alt+3)   : [3단계] 발송 제목 & 내용 초고속 자동 입력
; F4  (Alt+2/4) : [4단계] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업
; F5            : (기본 기능 유지 - 브라우저/시스템 새로고침)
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
$F9::  (PopupManager.IsOpen) ? PopupManager.HandleKey("F9")  : ""
$F10:: (PopupManager.IsOpen) ? PopupManager.HandleKey("F10") : ""
$F11:: (PopupManager.IsOpen) ? PopupManager.HandleKey("F11") : ""

; F1~F12 KeyUp 이벤트도 OS/브라우저로 전달되지 않도록 전역 흡수 (F10 메뉴바 호출, F1 도움말 등 원천 차단 / F5는 기본 새로고침 허용)
$F1 up::
$F2 up::
$F3 up::
$F4 up::
$F6 up::
$F7 up::
$F8 up::
$F9 up::
$F10 up::
$F11 up::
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
; [팝업 오픈 시 보조 핫키 (F5 / F12 / Esc)]
; ==========================================================
#HotIf PopupManager.IsOpen
$F5:: PopupManager.HandleKey("F5")
$F5 up:: return
$F12:: PopupManager.HandleKey("F12")
$F12 up:: return
Esc:: PopupManager.Cancel()
#HotIf

; ==========================================================
; ## 이하 공통 코드 (v4의 HK_설정.ahk 코드 부분을 이 파일에 합침, 자동 실행 코드 없음)

; ##########################################################
; ## [파트 1] 공통 도우미: 툴팁 / 실행 로그 / 조건 대기(WaitUntil) / 매크로 실행 상태 / 클립보드 / 창·메모장 / SafeClick
; ##########################################################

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
    UIAHelper.scanCount := 0, UIAHelper.scanMsTotal := 0
    Log("RUN  [" name "] 시작")
}

EndMacro() {
    global IsMacroRunning, MacroName, MacroStartTick
    if (IsMacroRunning && MacroName != "")   ; 소요시간 + 그중 화면 스캔 횟수/합계 (속도 개선 판단용)
        Log("RUN  [" MacroName "] 종료 (" (A_TickCount - MacroStartTick) "ms / 스캔 " UIAHelper.scanCount "회 " UIAHelper.scanMsTotal "ms)")
    IsMacroRunning := false
    MacroName      := ""
}

; ==========================================================
; [단계별 실행 로그] 실환경 오동작 원인 파악용 (어느 단계에서 무엇을 찾았고 얼마나 걸렸는지)
;  - 개인정보 보호: 7자리 이상 숫자(전화번호/계약번호)는 가운데를 *** 로 가림, 고객명은 기록하지 않음
; ==========================================================
;  - 파일은 날짜별로 한 번만 열어 두고 이어서 기록 (줄마다 열고 닫으면 보안 프로그램 검사로 느려질 수 있음)
Log(msg) {
    global LogEnabled, LogDir
    static f := 0, fDay := ""
    if (!LogEnabled)
        return
    try {
        day := FormatTime(, "yyyyMMdd")
        if (!f || day != fDay) {                    ; 첫 기록이거나 날짜가 바뀌면 새로 엶
            try f.Close()
            f := 0
            if !DirExist(LogDir)
                DirCreate(LogDir)
            f := FileOpen(LogDir "\auto_" day ".log", "a", "UTF-8")
            fDay := day
        }
        f.Seek(0, 2)                                ; 실행 중 파일이 바뀌었어도 항상 끝에 덧붙임
        f.Write(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / ")) "`n")
        h := f.Handle                               ; 내부 버퍼를 즉시 OS로 넘김 (비정상 종료 시에도 줄 유실 없음)
    } catch {
        f := 0                                      ; 실패하면 다음 호출에서 다시 엶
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
;  - 안착 대기(waitMs)는 보조키를 기다렸거나 해제 신호를 보낸 경우에만 (F키 단독 실행은 대기 없음)
;  - alwaysWait: 창 전환 직후 포커스 안착 대기를 겸하는 호출부(붙여넣기)는 항상 대기
ReleaseModifiers(waitMs := 50, alwaysWait := false) {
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

    ; 0) [가림 방지] 항상 위 HUD가 클릭 지점을 가리면 클릭하는 동안만 숨김 (HUD가 클릭을 받아 포커스를 가져가는 사고 방지)
    ;    + 클릭 뒤 활성 창이 바뀌었는지 확인 (아래 8단계) - 다른 창이 클릭을 받아 앞으로 나왔으면 뒤따르는 입력 전에 중지
    ;    (화면 워터마크 등 투명 오버레이 창 때문에 '그 지점의 창' 판별은 PC마다 틀릴 수 있어 쓰지 않음)
    activeBefore := WinActive("A")
    hudHidden := HideHudIfCovers(x, y)

    ; 1) 하드웨어 커서 및 AHK 마우스 동시 정밀 이동 (오차 0px 보장)
    DllCall("SetCursorPos", "int", x, "int", y)
    MouseMove(x, y, 0)
    Sleep(50)               ; 2) 브라우저 LWC 컴포넌트에 pointerenter/mouseover 상태 확실히 전달

    if (!IsMacroRunning) {
        ShowHudAgain(&hudHidden)
        return false
    }

    actualHold := Max(holdMs, 85) ; 최소 85ms 이상 깊은 누름 보장 (LWC 클릭 씹힘 0% 방어)

    ; 3) 클릭 구간(약 0.08초) 동안 사용자 손 떨림/마우스 이동에 의한 드래그 변질 방지
    try BlockInput("MouseMove")
    try {
        Click(x, y, "down") ; 4) 명시적 목표 좌표(x, y)에 마우스 버튼 누름
        Sleep(actualHold)   ; 5) 깊은 물리 누름 유지
        Click(x, y, "up")   ; 6) 명시적 목표 좌표(x, y)에 마우스 버튼 뗌
    } finally {
        try BlockInput("MouseMoveOff") ; 마우스 제어권 즉각 복귀 (사용자 마우스 이동 보장)
        ShowHudAgain(&hudHidden)       ; 클릭 동안 숨긴 HUD 다시 표시 (포커스 이동 없음)
    }

    Sleep(postWait)         ; 7) 컴포넌트 렌더링 안정화 대기

    ; 8) [포커스 확인] 클릭 뒤 다른 창이 앞으로 나왔으면(그 창이 클릭을 받음) 뒤따르는 입력이 그 창에 들어가기 전에 중지
    if (activeBefore && IsMacroRunning && !WinActive("ahk_id " activeBefore)) {
        StopForFocusLost(WinActive("A"))
        return false
    }
    return true
}

; 항상 위 HUD가 (x, y)를 가리면 숨기고 true 반환 (클릭 후 ShowHudAgain으로 복구)
;  - HUD 위치는 스크립트가 직접 알 수 있으므로 화면 판별 없이 정확함
HideHudIfCovers(x, y) {
    global HudGui
    if !IsObject(HudGui)
        return false
    try {
        if !DllCall("IsWindowVisible", "Ptr", HudGui.Hwnd)
            return false
        WinGetPos(&hx, &hy, &hw, &hh, "ahk_id " HudGui.Hwnd)
        if (x >= hx - 2 && x < hx + hw + 2 && y >= hy - 2 && y < hy + hh + 2) {
            HudGui.Hide()
            return true
        }
    }
    return false
}

; HideHudIfCovers가 숨긴 HUD 다시 표시 (NoActivate: 작업 창 포커스 유지)
ShowHudAgain(&hudHidden) {
    global HudGui
    if (hudHidden && IsObject(HudGui))
        try HudGui.Show("NoActivate")
    hudHidden := false
}

; 클릭 뒤 다른 창이 앞으로 나왔을 때: 그 창에 입력이 들어가지 않도록 안내 후 비상 중지 (클립보드 복원 + 리로드)
;  - 로그에는 그 창의 프로그램/종류만 기록 (창 제목은 고객 정보가 있을 수 있어 기록하지 않음)
StopForFocusLost(nowHwnd) {
    info := "알 수 없음"
    try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
    Log("STOP 클릭 뒤 다른 창(" info ")이 앞으로 나와 중지")
    ToolTip()
    MsgBox("⚠️ 클릭한 뒤 다른 창(" info ")이 앞으로 나와 작업을 멈췄습니다.`n(다른 창이 클릭 위치를 가렸거나 포커스를 가져감)`n`n"
        . "그 창을 옮기거나 닫은 뒤 다시 실행해 주세요.`n(확인을 누르면 스크립트가 다시 시작됩니다)", "작업 창 포커스 잃음", "Icon! 0x40000")
    EmergencyStopMacro()
}

; ##########################################################
; ## [파트 2] 크롬 UIAutomation 제어 엔진 (UIAHelper)
; ##########################################################

; ==========================================================
; [UIAHelper] Chrome UIAutomation (IUIAutomation COM) 순수 직접 제어 엔진 (v4 핵심)
;  - 별도 크롬 실행 옵션이나 이미지(FindText)/픽셀(PixelSearch) 없이 DOM 접근성 트리로 100% 직접 제어
;  - 소프트폰 무활성화 백그라운드 제어, 무클립보드 고객정보 추출, 전 화면 요소 실시간 스캔
; ==========================================================
class UIAHelper {
    static uia      := 0
    static trueCond := 0
    static cacheReq := 0
    static WokenMap := Map()
    static conds    := Map()     ; 조건 필터 캐시 (ControlType 조합 / 이름 있음)
    static filterOK := -1        ; 조건 필터 자체 점검 결과 (true = 사용 / false = 기존 전체 스캔)
    static scanCount := 0, scanMsTotal := 0   ; 매크로 1회 동안의 화면 스캔 횟수/합계 ms (BeginMacro에서 초기화, EndMacro에서 기록)

    static Init() {
        if (this.uia)
            return true
        try {
            ; CLSID_CUIAutomation = {FF48DBA4-60EF-4201-AA87-54103EEF594E}
            ; IID_IUIAutomation   = {30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}
            this.uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
            ; IUIAutomation::CreateTrueCondition (vtable index 21)
            cond := 0
            ComCall(21, this.uia, "Ptr*", &cond)
            this.trueCond := cond
        } catch {
            this.uia := 0
            return false
        }
        ; [속도 개선] 캐시 요청: 요소 목록을 받을 때 이름/종류/클래스/화면밖 여부/좌표를 한 번의 호출로 함께 받아옴
        ;  - 기존: 요소마다 크롬 프로세스에 3~5회 왕복 호출 (수천 개 요소 x 수회 = 수백 ms ~ 수 초)
        ;  - 캐시: 목록 요청 1회 + 이후 값 읽기는 프로세스 내부 처리
        ;  - TreeFilter는 기본값(Control View) 유지 -> 기존 FindAll과 동일한 요소 집합 (실측 검증: 개수/값 100% 일치)
        try {
            cr := 0
            ComCall(20, this.uia, "Ptr*", &cr)                    ; IUIAutomation::CreateCacheRequest
            for pid in [30005, 30003, 30012, 30022, 30001]        ; Name, ControlType, ClassName, IsOffscreen, BoundingRectangle
                ComCall(3, cr, "Int", pid)                        ; IUIAutomationCacheRequest::AddProperty
            this.cacheReq := cr
        } catch {
            this.cacheReq := 0                                    ; 캐시 미지원 시 기존 실시간 방식으로 자동 동작
        }
        ; [속도 개선] 조건 필터 스캔 자체 점검 -> 실패하면 기존 전체 스캔(TrueCondition) 그대로 사용
        this.filterOK := this.CondSelfTest()
        Log("UIA  조건 필터 스캔 " (this.filterOK ? "사용" : "미사용 (전체 스캔 유지)"))
        return true
    }

    ; ----------------------------------------------------------
    ; [조건 필터 스캔] 각 스캔 함수가 실제로 쓰는 종류(ControlType)나 '이름 있는 요소'만 크롬에서 받아옴
    ;  - 크롬이 조건에 맞지 않는 요소의 이름/좌표 계산·전송을 건너뛰어 스캔 1회가 짧아짐
    ;  - 각 함수의 판정 루프는 그대로 두므로 결과·순서(문서 순서)·첫 일치 항목이 기존과 같음
    ;  - 조건 생성/자체 점검이 실패하면 0을 돌려 기존 전체 스캔으로 자동 복귀
    ; ----------------------------------------------------------
    static MakePropCond(pid, v) {          ; v = VARIANT 24바이트 버퍼
        c := 0
        if (A_PtrSize = 8)
            ComCall(23, this.uia, "Int", pid, "Ptr", v, "Ptr*", &c)      ; CreatePropertyCondition (64비트: VARIANT 주소 전달)
        else
            ComCall(23, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Ptr*", &c)
        return c
    }

    ; ControlType(30003) 조건 (여러 개면 OR). 실패하면 0 = 기존 전체 스캔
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
                    ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)          ; CreateOrCondition
                    ObjRelease(cond), ObjRelease(c), cond := o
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
        cond := 0, c := 0
        bstr := DllCall("oleaut32\SysAllocString", "WStr", "", "Ptr")
        try {
            v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)   ; VT_BSTR
            c := this.MakePropCond(30005, v)
            ComCall(31, this.uia, "Ptr", c, "Ptr*", &cond)                          ; CreateNotCondition
        } catch {
            cond := 0
        }
        if (c)
            ObjRelease(c)
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return this.conds["name"] := cond
    }

    ; FindFirst로 조건에 맞는 요소가 있는지만 확인 (scope 1 = 요소 자신 / 4 = 하위 전체)
    static HasMatch(el, scope, cond) {
        found := 0
        if (el && cond)
            try ComCall(5, el, "Int", scope, "Ptr", cond, "Ptr*", &found)
        if (found)
            ObjRelease(found)
        return found ? true : false
    }

    ; 자체 점검: 바탕화면 루트 '자신'만 검사 (다른 프로그램 창에 질의하지 않으므로 응답 없는 창이 있어도 멈추지 않음)
    ;  - 바탕화면(Pane/Window) 조건에는 걸리고, 단추 조건에는 걸리지 않아야 조건 값이 실제로 비교되는 것
    static CondSelfTest() {
        ok := false, root := 0
        try {
            ComCall(5, this.uia, "Ptr*", &root)                       ; IUIAutomation::GetRootElement
            ok := this.HasMatch(root, 1, this.CondCT(50033, 50032))
               && !this.HasMatch(root, 1, this.CondCT(50000))
               && this.CondNameNotEmpty()
        }
        if (root)
            ObjRelease(root)
        return ok ? true : false
    }

    ; 하위 요소 목록 (캐시 요청 사용 가능 시 FindAllBuildCache, 아니면 FindAll) / cond: 조건 필터 (0 = 전체)
    static FindAllElements(rootEl, cond := 0) {
        c := cond ? cond : this.trueCond
        arr := 0
        if (this.cacheReq)
            try ComCall(8, rootEl, "Int", 4, "Ptr", c, "Ptr", this.cacheReq, "Ptr*", &arr) ; FindAllBuildCache(TreeScope_Descendants=4)
        if (!arr)
            try ComCall(6, rootEl, "Int", 4, "Ptr", c, "Ptr*", &arr)                       ; FindAll(TreeScope_Descendants=4)
        return arr
    }

    ; 크롬 접근성 깨우기 (같은 렌더 화면은 3초에 1회만 / force = 트리가 비어 보일 때 즉시 다시 깨움)
    ;  - 스캔 자체(ElementFromHandle + FindAll)도 접근성 사용이라 크롬이 접근성을 켠 상태로 유지됨
    ;    -> 매 스캔마다 창 메시지·COM 왕복을 반복하던 비용 제거
    static WakeChromeAccessibility(chromeHwnd, force := false) {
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
            DllCall("SendMessageTimeoutW", "Ptr", targetHwnd, "UInt", 0x003D, "Ptr", 0, "Ptr", 1, "UInt", 0x0002, "UInt", 150, "Ptr*", &res)
            ; IAccessible 객체 요청은 '크롬(chrome.exe)'의 렌더 화면(Chrome_RenderWidgetHostHWND)에만 수행
            ;  - 다른 크롬 엔진 앱(Electron 등)이나 렌더 화면이 아닌 창에서는 돌려받은 객체 해제 시
            ;    메모리 접근 오류로 스크립트 전체가 강제 종료될 수 있음 (try로도 막을 수 없는 치명적 오류, 실측 확인)
            ;  - 크롬에서는 기존과 동일하게 동작 (업무 환경에서 검증된 경로 유지)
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
            if (!last)
                Sleep(60)                                ; 처음 1회 대기는 기존과 같음
        }
        return targetHwnd
    }

    ; cond: 조건 필터 (CondCT / CondNameNotEmpty 결과, 0 = 전체 스캔)
    static GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond := 0) {
        rootEl := 0, arr := 0, len := 0
        if !this.Init()
            return false
        if (this.filterOK != true)
            cond := 0
        callStart := A_TickCount
        ok := this.GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond)
        this.scanCount++, this.scanMsTotal += A_TickCount - callStart   ; 깨우기 + 루트 + 목록 받기 전체 시간 (실행 로그용)
        return ok
    }

    static GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond) {
        targetHwnd := this.WakeChromeAccessibility(chromeHwnd)
        if (!targetHwnd)
            return false
        try ComCall(6, this.uia, "Ptr", targetHwnd, "Ptr*", &rootEl) ; ElementFromHandle
        if (!rootEl && targetHwnd != chromeHwnd)
            try ComCall(6, this.uia, "Ptr", chromeHwnd, "Ptr*", &rootEl)
        if (!rootEl)
            return false
        scanStart := A_TickCount
        arr := this.FindAllElements(rootEl, cond)
        if (!arr && cond) {                ; 조건 검색 자체가 실패하면 기존 전체 스캔으로
            cond := 0
            arr := this.FindAllElements(rootEl)
        }
        if (!arr) {
            ObjRelease(rootEl), rootEl := 0
            return false
        }
        try ComCall(3, arr, "Int*", &len)
        ; 트리가 비어 보이면(크롬 접근성 꺼짐/탭 전환 직후) 다시 깨운 뒤 120ms 후 재스캔
        ;  - 필터 스캔은 결과가 적은 게 정상일 수 있음 -> 단추가 하나라도 있으면 '접근성 켜짐'으로 보고 재시도 생략
        emptyTree := (len < 5)
        if (emptyTree && cond)
            emptyTree := !this.HasMatch(rootEl, 4, this.CondCT(50000))
        if (emptyTree) {
            ObjRelease(arr), arr := 0
            this.WakeChromeAccessibility(chromeHwnd, true)
            Sleep(120)
            scanStart := A_TickCount
            arr := this.FindAllElements(rootEl, cond)
            if (arr)
                try ComCall(3, arr, "Int*", &len)
        }
        scanMs := A_TickCount - scanStart
        if (scanMs >= 300)   ; 느린 스캔만 기록 (실환경 속도 확인용)
            Log("UIA  느린 화면 스캔: 요소 " len "개 / " scanMs "ms" (this.cacheReq ? " (캐시)" : " (실시간)") (cond ? " 필터" : ""))
        if (!arr || len <= 0) {
            if (arr)
                ObjRelease(arr), arr := 0
            ObjRelease(rootEl), rootEl := 0
            return false
        }
        return true
    }

    ; BSTR 속성 읽기 (DllCall/ComCall은 "BStr" 타입 미지원 -> Ptr*로 받아 StrGet 후 SysFreeString 해제)
    static GetBStrProp(el, vtableIdx) {
        if (!el)
            return ""
        bstr := 0
        try ComCall(vtableIdx, el, "Ptr*", &bstr)
        if (!bstr)
            return ""
        str := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return str
    }

    ; ----------------------------------------------------------
    ; [캐시 우선 읽기] FindAllBuildCache로 받은 요소는 Cached* 값(프로세스 내부)을 읽고,
    ;  캐시되지 않은 요소(캐시 미지원 등)는 Current* 실시간 값으로 자동 대체
    ;  vtable: Cached Name 55 / ControlType 53 / ClassName 62 / IsOffscreen 70 / BoundingRectangle 75
    ;          Current Name 23 / ControlType 21 / ClassName 30 / IsOffscreen 38 / BoundingRectangle 43
    ; ----------------------------------------------------------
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
        if (!bstr)
            return ""
        str := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return str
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
        return { x: left, y: top, w: w, h: h, cx: left + (w // 2), cy: top + (h // 2) }
    }

    static GetToggleState(el) {
        if (!el)
            return -1
        pat := 0
        try ComCall(16, el, "Int", 10015, "Ptr*", &pat) ; UIA_TogglePatternId = 10015
        if (!pat)
            return -1
        state := -1
        try ComCall(4, pat, "Int*", &state) ; 0=Off, 1=On
        ObjRelease(pat)
        return state
    }

    ; 화면 밖(스크롤/숨김) 요소 여부 (IsOffscreen, 캐시 우선)
    static GetIsOffscreen(el) {
        if (!el)
            return true
        return this.ReadInt(el, 70, 38, 0) ? true : false
    }

    ; 선택 상태 (탭/라디오 등 SelectionItemPattern: get_CurrentIsSelected) / 패턴 미지원 시 -1
    static GetIsSelected(el) {
        if (!el)
            return -1
        pat := 0
        try ComCall(16, el, "Int", 10010, "Ptr*", &pat) ; UIA_SelectionItemPatternId = 10010
        if (!pat)
            return -1
        sel := -1
        try ComCall(6, pat, "Int*", &sel)
        ObjRelease(pat)
        return sel
    }

    ; 종합 선택 상태: 1 = 선택됨 / 0 = 선택 안 됨(확실) / -1 = 판정 불가
    ;  - 선택 항목 방식(SelectionItem) / 체크 방식(Toggle) / ARIA 속성(selected=true 등) 중 하나라도 선택이면 1
    ;  - 화면 강조(분홍 배경 등)만 있고 UIA로 노출되지 않는 목록은 -1 -> 호출부에서 보조 판단 사용
    static GetSelectedState(el) {
        if (!el)
            return -1
        s := this.GetIsSelected(el)
        if (s == 1)
            return 1
        t := this.GetToggleState(el)
        if (t == 1)
            return 1
        aria := this.GetBStrProp(el, 46)   ; get_CurrentAriaProperties (예: "selected=true;level=1")
        if RegExMatch(aria, "i)(^|;)\s*(selected|checked)=true")
            return 1
        if (s == 0 || t == 0 || RegExMatch(aria, "i)(^|;)\s*(selected|checked)=false"))
            return 0
        return -1
    }

    ; 현재 값 (입력칸/콤보 등 ValuePattern: get_CurrentValue) / 패턴 미지원 시 ""
    static GetValue(el) {
        if (!el)
            return ""
        pat := 0
        try ComCall(16, el, "Int", 10002, "Ptr*", &pat) ; UIA_ValuePatternId = 10002
        if (!pat)
            return ""
        bstr := 0
        try ComCall(4, pat, "Ptr*", &bstr)
        ObjRelease(pat)
        if (!bstr)
            return ""
        str := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return str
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

    static Toggle(el) {
        if (!el)
            return false
        pat := 0
        try ComCall(16, el, "Int", 10015, "Ptr*", &pat) ; UIA_TogglePatternId = 10015
        if (!pat)
            return false
        ok := false
        try {
            ComCall(3, pat) ; Toggle()
            ok := true
        }
        ObjRelease(pat)
        return ok
    }

    static Invoke(el) {
        if (!el)
            return false
        pat := 0
        try ComCall(16, el, "Int", 10000, "Ptr*", &pat) ; UIA_InvokePatternId = 10000
        if (pat) {
            ok := false
            try {
                ComCall(3, pat) ; Invoke()
                ok := true
            }
            ObjRelease(pat)
            if (ok)
                return true
        }
        leg := 0
        try ComCall(16, el, "Int", 10018, "Ptr*", &leg) ; UIA_LegacyIAccessiblePatternId = 10018
        if (leg) {
            ok := false
            try {
                ComCall(4, leg) ; DoDefaultAction()
                ok := true
            }
            ObjRelease(leg)
            if (ok)
                return true
        }
        return false
    }

    ; 1) 특정 이름 및 ControlType을 가진 요소를 1회 탐색하여 좌표/속성 반환
    static FindElement(chromeHwnd, targetName, reqControlType := 0, exact := false, minY := -99999, maxY := 99999, minX := -99999, maxX := 99999) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, reqControlType ? this.CondCT(reqControlType) : this.CondNameNotEmpty())
            return 0

        found := 0
        targetTrim := Trim(targetName)
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := Trim(this.GetName(el))
            if (name != "") {
                isMatch := exact ? (name == targetTrim) : InStr(name, targetTrim)
                if (isMatch) {
                    ct := this.GetControlType(el)
                    if (!reqControlType || ct == reqControlType) {
                        rc := this.GetRect(el)
                        if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY && rc.cx >= minX && rc.cx <= maxX) {
                            found := { x: rc.x, y: rc.y, w: rc.w, h: rc.h, cx: rc.cx, cy: rc.cy, ct: ct, name: name }
                            ObjRelease(el)
                            break
                        }
                    }
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return found
    }

    ; 2) 소프트폰 통화중 여부 순수 UIA 판별 (창이 가려져 있어도 DOM 텍스트로 즉시 감지)
    static IsSoftphoneInCall(softHwnd) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty())
            return false

        inCall := false
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := this.GetName(el)
            if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
                inCall := true
                ObjRelease(el)
                break
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return inCall
    }

    ; 3) 소프트폰 '업무예약' 체크상태 확인 후 ON 전환 + '콜대기' 실행
    ;    - 창 활성화(ActivateWin), 마우스 클릭(Click/ControlClick)을 일절 하지 않고 100% 순수 UIA 패턴(Toggle/Invoke)으로만 백그라운드 제어
    ;    - 같은 스캔에서 통화중 여부도 판정 (IsSoftphoneInCall과 같은 기준) -> 통화중이면 업무예약/콜대기를 건드리지 않고 2 반환
    ;      (통화중 표시는 요소 종류가 정해져 있지 않으므로 '이름 있는 요소' 조건으로 받음)
    static SoftphoneReserveAndCallWait(softHwnd) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty())
            return false

        reserveChkEl := 0
        reserveTxtEl := 0
        waitBtnEl    := 0
        inCall       := false

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := this.GetName(el)
            if (InStr(name, "통화중") || InStr(name, "전화끊기")) {   ; 통화중 -> 소프트폰 제어 없이 즉시 종료
                inCall := true
                ObjRelease(el)
                break
            }
            ct   := this.GetControlType(el)

            if InStr(name, "업무예약") {
                if (ct == 50002 && !reserveChkEl) { ; CheckBox
                    reserveChkEl := el, el := 0
                } else if (ct == 50020 && !reserveTxtEl) { ; Text Label
                    reserveTxtEl := el, el := 0
                }
            } else if (!waitBtnEl && InStr(name, "콜대기") && ct == 50000) { ; Button
                waitBtnEl := el, el := 0
            }
            if (el)
                ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        if (inCall) {
            for e in [reserveChkEl, reserveTxtEl, waitBtnEl]
                if (e)
                    ObjRelease(e)
            return 2                          ; 2 = 이미 통화중
        }

        if (!reserveChkEl && !reserveTxtEl && !waitBtnEl)
            return false

        ; (1) 업무예약 체크 처리 (이미 체크상태==1 이면 아무 동작도 하지 않고 통과!)
        ;     주의: Toggle() 직후 Invoke()를 연속 호출하면 체크됐다가 다시 해제되므로 단 1회만 호출!
        if (reserveChkEl) {
            tState := this.GetToggleState(reserveChkEl)
            if (tState != 1) {
                if !this.Toggle(reserveChkEl)
                    this.Invoke(reserveChkEl)
                ; 크롬 접근성 상태 반영 지연 대비: 최대 400ms까지 체크 상태 재확인 후에만 라벨 Invoke (이중 토글로 체크 해제 방지)
                Loop 8 {
                    Sleep(50)
                    if (this.GetToggleState(reserveChkEl) == 1)
                        break
                }
                if (this.GetToggleState(reserveChkEl) != 1 && reserveTxtEl) {
                    this.Invoke(reserveTxtEl)
                    Sleep(80)
                }
            }
            ObjRelease(reserveChkEl)
        } else if (reserveTxtEl) {
            this.Invoke(reserveTxtEl)
            Sleep(80)
        }
        if (reserveTxtEl)
            ObjRelease(reserveTxtEl)

        ; (2) 콜대기 단추 실행 (순수 UIA Invoke)
        ;     반환값: 1 = 콜대기 실행 성공 / -1 = 업무예약만 처리되고 콜대기 단추 미발견 또는 실행 실패 / 2 = 이미 통화중(위)
        ;     (실행 뒤 고정 대기 없음: 이후 동작은 200ms 주기의 통화 연결 감시뿐)
        waitOk := false
        if (waitBtnEl) {
            waitOk := this.Invoke(waitBtnEl)
            ObjRelease(waitBtnEl)
        }
        return waitOk ? 1 : -1
    }

    ; ARS 본인확인 안내 문구인지 ("ARS를 통해 이름 및 전화번호가 확인된 고객입니다.")
    ;  - 띄어쓰기·문장부호·기호 차이만 무시하고 '문구 한 문장 전체'일 때만 인정 (앞에 "OO 고객님 안녕하세요."가 붙은 경우 허용)
    ;  - 공지·지식 문서·상담요약 속 인용문이나 부정문("...확인된 고객이 아닌 경우")은 제외 -> 애매하면 미확인
    static IsArsVerifiedText(txt) {
        if !(InStr(txt, "ARS") && InStr(txt, "확인된"))
            return false
        norm := RegExReplace(txt, "[\s\p{P}\p{S}]")
        return RegExMatch(norm, "i)^(?:.{1,20}고객님안녕하세요)?ARS를통해이름및전화번호가확인된고객(?:입니다)?$") ? true : false
    }

    ; 4) 세일즈포스 1번 탭 고객정보(인입번호/고객명/ARS구분) 무클립보드 초고속 UIA 추출
    ;    - 웹페이지 전체 복사(Ctrl+A -> Ctrl+C) 없이 UIA DOM 요소들에서 직접 추출
    ;    - verified: 고객명 위 빨간 안내 문구 "ARS를 통해 이름 및 전화번호가 확인된 고객입니다." 가 '화면에 보이면' true
    ;      (화면 밖 문구는 콘솔에 숨은 다른 고객 워크스페이스 것일 수 있어 인정하지 않음 -> verifiedOffOnly 로 로그만 남김)
    ;    - arsNameY: 화면에 보이는 인입정보 "ARS 이름 일치여부(인입) : Y" 이면 true (안내 문구가 늦게 뜰 때 기다릴지 판단용)
    static ExtractCustomerInfo(chromeHwnd) {
        res := { phone: "", name: "", ars: "", phoneFromOff: false, verified: false, verifiedOffOnly: false, arsNameY: false }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty())
            return res

        ; 화면에 보이는 요소 우선 (콘솔에 남아 있는 이전 고객 워크스페이스의 숨은 요소는 보이는 후보가 없을 때만 사용)
        fallbackName := ""
        off := { phone: "", name: "", ars: "", verified: false }
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            txt := Trim(StrReplace(this.GetName(el), Chr(0xA0), " "), " `t`r`n")   ; NBSP(&nbsp;)를 일반 공백으로 정규화
            if (txt != "") {
                ; (1) 인입번호: [목록 항목] " 인입번호 : 010-9285-8012 "
                if (res.phone == "" && InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP)) {
                    if !this.GetIsOffscreen(el)
                        res.phone := RegExReplace(mP[1], "\D", "")
                    else if (off.phone == "")
                        off.phone := RegExReplace(mP[1], "\D", "")
                }

                ; (2) ARS 구분: [목록 항목] " ARS 구분 : 렌탈해지 "
                if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*([^\s\r\n]+)", &mA)) {
                    if !this.GetIsOffscreen(el)
                        res.ars := Trim(mA[1])
                    else if (off.ars == "")
                        off.ars := Trim(mA[1])
                }

                ; (2-1) ARS 본인확인 안내 문구: [텍스트] "ARS를 통해 이름 및 전화번호가 확인된 고객입니다."
                ;       (확인된 고객만 이 문구가 보임 -> F1 기록 시 '이름(확인)' / 확인되지 않은 고객은 이름만)
                if (!res.verified && this.IsArsVerifiedText(txt)) {
                    if !this.GetIsOffscreen(el)
                        res.verified := true
                    else
                        off.verified := true
                }

                ; (2-2) ARS 이름 일치여부: [목록 항목] " ARS 이름 일치여부(인입) : Y " (확인되지 않은 고객은 값이 비어 있음)
                if (!res.arsNameY && InStr(txt, "일치") && RegExMatch(txt, "ARS\s*이름\s*일치\s*여부[^:：]*[:：]\s*(\S*)", &mM)
                    && StrUpper(mM[1]) == "Y" && !this.GetIsOffscreen(el))
                    res.arsNameY := true

                ; (3) 고객명 1순위: [텍스트(50020)] "김지원 고객님 " (또는 "김지원 고객님 안녕하세요") - 텍스트 요소만 인정
                if (res.name == "" && InStr(txt, "고객님") && this.GetControlType(el) == 50020) {
                    cand := ""
                    if RegExMatch(txt, "^([^\s\r\n,*]+)\s+고객님(?:\s*안녕하세요)?$", &mN)
                        cand := Trim(mN[1])
                    else if (InStr(txt, "안녕하세요") && RegExMatch(txt, "([^\s\r\n,*]+)\s*고객님\s*안녕하세요", &mN2))
                        cand := Trim(mN2[1])
                    if (cand != "") {
                        if !this.GetIsOffscreen(el)
                            res.name := cand
                        else if (off.name == "")
                            off.name := cand
                    }
                }

                ; (4) 고객명 2순위(DOM 백업): '현재 선택된' 워크스페이스 탭 항목(50019) "콜센터-김춘우" 또는 화면에 보이는 제목 항목("콜센터 | 김춘우 |")
                ;     (선택되지 않은 이전 고객 탭 및 그 하위 텍스트/닫기 단추 등은 사용하지 않음)
                if (fallbackName == "" && InStr(txt, "콜센터")) {
                    if (InStr(txt, "콜센터-") && RegExMatch(txt, "콜센터-([^\s|/]+)", &mTab)) {
                        if (this.GetControlType(el) == 50019 && this.GetSelectedState(el) == 1)
                            fallbackName := Trim(mTab[1])
                    } else if (InStr(txt, "콜센터 |") && RegExMatch(txt, "콜센터\s*\|\s*([^\s|]+)", &mTitleItem)) {
                        if !this.GetIsOffscreen(el)
                            fallbackName := Trim(mTitleItem[1])
                    }
                }

                ; 안내 문구까지 찾았을 때만 조기 종료 (미확인 고객은 문구가 없으므로 끝까지 확인)
                if (res.phone != "" && res.ars != "" && res.name != "" && res.verified) {
                    ObjRelease(el)
                    break
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        ; 보이는 요소에서 못 찾은 항목만 보조값으로 채움
        ;  - 인입번호를 화면에 보이는 요소에서 찾았다면 화면 밖(이전 고객 워크스페이스일 수 있는) 고객명/ARS는 섞지 않음
        ;    -> 비워 두면 호출부가 1초간 재확인 (서로 다른 고객의 번호와 이름이 한 줄로 기록되는 사고 방지)
        phoneFromOff := (res.phone == "" && off.phone != "")
        res.phoneFromOff := phoneFromOff   ; 인입번호를 화면 밖 요소에서 가져왔는지 (호출부에서 자동 기록 여부 판단용)
        if (phoneFromOff)
            res.phone := off.phone
        if (res.ars == "" && phoneFromOff)
            res.ars := off.ars
        ; ARS 확인 문구는 화면에 보이는 것만 인정 (인입번호를 화면 밖에서 가져온 경우에도 합치지 않음)
        ;  - 화면 밖 문구는 스크롤로 가려진 현재 고객 것인지, 콘솔에 숨은 다른 고객 워크스페이스 것인지 구분할 수 없음
        ;    -> 애매하면 '(확인)'을 붙이지 않음 (확인된 고객에 표기가 빠지는 쪽이 본인확인을 건너뛰는 쪽보다 안전)
        res.verifiedOffOnly := (!res.verified && off.verified)
        if (res.name == "" && fallbackName != "")
            res.name := fallbackName

        ; (5) 고객명 3순위: 창 제목에서 보조 추출 (콘솔에서 '콜센터-OOO' 워크스페이스 탭이 활성일 때만 제목이 "콜센터-김춘우 | Salesforce" 형식)
        if (res.name == "") {
            try {
                winTitle := WinGetTitle("ahk_id " chromeHwnd)
                if RegExMatch(winTitle, "콜센터-([^\s|]+)", &mT)
                    res.name := Trim(mT[1])
            }
        }

        ; (6) 고객명 최종 보조: 화면 밖 인사말 (인입번호도 화면 밖 요소에서 가져온 경우에만 - 같은 워크스페이스로 간주)
        if (res.name == "" && phoneFromOff)
            res.name := off.name
        return res
    }

    ; 5) F2 1단계: '구독여부 편집' 연필 단추 또는 이미 열린 '구독계약번호' 입력칸(50004) 단 1회 즉시 탐색
    static FindSubPencil(chromeHwnd, minY, maxY) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty())
            return 0
        pt := this.PencilFromArray(arr, len, minY, maxY)
        ObjRelease(arr)
        ObjRelease(rootEl)
        return pt
    }

    ; 5-0) F2 진입: 연필 단추 확인 + 검색 도구 서랍 상태를 같은 스캔 1회로 판정 (두 판정 사이에 클릭·입력 없음)
    ;      반환: { pencil: 연필 결과(없으면 0), drawer: 서랍 결과(연필을 찾았을 때만) }
    static ScanF2Entry(chromeHwnd, minY, maxY) {
        res := { pencil: 0, drawer: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty())   ; 두 판정 모두 이름 있는 요소만 사용
            return res
        if (res.pencil := this.PencilFromArray(arr, len, minY, maxY))
            res.drawer := this.DrawerFromArray(arr, len, GetWinRect(chromeHwnd)[2])
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }

    ; 연필 판정 (스캔 결과 배열에서) - 배열과 루트 해제는 호출부 담당
    static PencilFromArray(arr, len, minY, maxY) {
        pencilPt   := 0
        editingPt  := 0
        fallbackPt := 0
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := Trim(this.GetName(el))
            if (name != "") {
                ct := this.GetControlType(el)
                ; 1순위: [단추(50000)] "구독여부 편집" (정확히 연필 아이콘 자체!)
                if (ct == 50000 && name == "구독여부 편집") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        pencilPt := { x: rc.cx, y: rc.cy, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부편집" }
                        ObjRelease(el)
                        break
                    }
                }
                ; 1-2순위: 이미 연필이 눌려 인라인 편집 모드가 열려 있는 상태 ([편집(50004)] "구독계약번호")
                if (!editingPt && ct == 50004 && name == "구독계약번호") {
                    rc := this.GetRect(el)
                    if (rc.w > 50 && rc.cy >= minY && rc.cy <= maxY) {
                        editingPt := { x: rc.x - 263, y: rc.cy, alreadyEditing: true, contractEdit: rc, source: "UIA_이미편집모드" }
                    }
                }
                ; 2순위 백업: [텍스트] "구독여부" 또는 [단추] "구독계약번호 편집"
                if (!fallbackPt && (name == "구독여부" || name == "구독계약번호 편집")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        if (name == "구독여부")
                            fallbackPt := { x: rc.cx + 326, y: rc.cy - 3, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부텍스트" }
                        else
                            fallbackPt := { x: rc.cx - 388, y: rc.cy, alreadyEditing: false, contractEdit: 0, source: "UIA_계약번호편집" }
                    }
                }
            }
            ObjRelease(el)
        }
        return pencilPt ? pencilPt : (editingPt ? editingPt : fallbackPt)
    }

    ; 5-1) F2 2~3단계: '구독여부 편집' 클릭 후 열리는 인라인 편집 요소(구독여부 콤보단추 / 'Y' 옵션(50007) / 구독계약번호 입력칸(50004)) 스캔
    static ScanInlineSubFields(chromeHwnd, minY, maxY) {
        res := { isReady: false, subCombo: 0, yOption: 0, contractEdit: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50007, 50004, 50000, 50003))
            return res

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50007 && !res.yOption) { ; ListItem / 옵션 ("Y" - slds-listbox__option) - 화면에 보이는 첫 번째 항목만
                name := Trim(this.GetName(el))
                if (name == "Y" && !this.GetIsOffscreen(el)) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        res.yOption := rc
                        res.isReady := true
                    }
                }
            } else if (ct == 50004 && !res.contractEdit) { ; Edit ("구독계약번호" 입력칸) - 이름 정확히 일치하는 첫 번째 항목만
                name := Trim(this.GetName(el))
                if (name == "구독계약번호") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        res.contractEdit := rc
                        res.isReady      := true
                    }
                }
            } else if ((ct == 50000 || ct == 50003) && !res.subCombo) { ; Button / ComboBox ("구독여부" 드롭다운 단추)
                name := Trim(this.GetName(el))
                if (name == "구독여부") {
                    rc := this.GetRect(el)
                    if (rc.w > 40 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        rc.value     := Trim(this.GetValue(el))   ; 현재 선택값 (예: "Y" / "--없음--")
                        res.subCombo := rc
                        res.isReady  := true
                    }
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }

    ; 6) F2 검색 도구 유틸리티 바 단추 및 서랍 내부 핵심 요소 일괄 스캔
    ;    (검색 도구 단추 / 제품검색 탭 / 증상검색 탭 / Search 입력창 / 초기화 / 저장 / 최소화)
    ;    - stateTab("prodTab"/"sympTab"): 탭 전환 확인용 -> 그 탭의 선택 상태와 Search 입력값만 추가로 읽음
    ;      (선택 상태·입력값은 캐시되지 않는 크롬 왕복 호출이라 실제로 쓰는 호출에서만 계산, 그 외에는 -1 / "")
    ;    - aiRgn({x1,x2,y1,y2}): 같은 스캔에서 이 영역 안의 'AI 추천' 단추도 함께 찾음 (res.aiBtn)
    static ScanSearchToolDrawer(chromeHwnd, stateTab := "", aiRgn := 0) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50019, 50004, 50000))
            return this.DrawerFromArray(0, 0, 0)
        res := this.DrawerFromArray(arr, len, GetWinRect(chromeHwnd)[2], stateTab, aiRgn)
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }

    ; 서랍 판정 (스캔 결과 배열에서) - 배열과 루트 해제는 호출부 담당 / top: 창 상단 Y
    static DrawerFromArray(arr, len, top, stateTab := "", aiRgn := 0) {
        res := { isOpen: false, isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, resetBtn: 0, saveBtn: 0, minBtn: 0, aiBtn: 0 }
        if (!arr)
            return res

        ; Y 하한은 창 상단 기준 상대값 (창이 위쪽 보조 모니터 등에 있어도 동일하게 판정)
        mins := [], saves := [], resets := []

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := Trim(this.GetName(el))
            if (name != "") {
                ct := this.GetControlType(el)
                if (ct == 50019 && (name == "제품검색" || name == "증상검색")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > top + 350) {
                        ; 탭 선택 상태 (탭 전환 완료 확인용, -1 = 판정 불가/미계산) - 확인 대상 탭만 계산
                        rc.selected := (stateTab == ((name == "제품검색") ? "prodTab" : "sympTab")) ? this.GetSelectedState(el) : -1
                        if (name == "제품검색")
                            res.prodTab := rc
                        else
                            res.sympTab := rc
                    }
                } else if (ct == 50004 && name == "Search") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > top + 400 && !this.GetIsOffscreen(el)) {
                        ; 현재 입력되어 있는 검색어 (같은 검색어 재검색 생략 판정용) - 탭 전환 확인 스캔에서만 계산
                        rc.value := (stateTab != "") ? Trim(this.GetValue(el)) : ""
                        res.searchInput := rc
                    }
                } else if (ct == 50000) {
                    if (name == "검색 도구") {
                        rc := this.GetRect(el)
                        if (rc.w > 0 && rc.h > 0 && rc.y > top + 700)
                            res.utilityBtn := rc
                    } else if (name == "최소화" || name == "저장" || name == "초기화") {
                        rc := this.GetRect(el)
                        if (rc.w > 0 && rc.h > 0 && rc.y > top + 450)
                            (name == "최소화") ? mins.Push(rc) : (name == "저장") ? saves.Push(rc) : resets.Push(rc)
                    } else if (aiRgn && !res.aiBtn && InStr(name, "AI 추천")) {
                        rc := this.GetRect(el)   ; 상담 창 지정 영역 안의 첫 번째 'AI 추천' 단추만 (다른 패널의 같은 이름 단추 오클릭 방지)
                        if (rc.w > 0 && rc.h > 0 && rc.cy >= aiRgn.y1 && rc.cy <= aiRgn.y2 && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2)
                            res.aiBtn := rc
                    }
                }
            }
            ObjRelease(el)
        }

        ; 다른 유틸리티 패널(메모 등)의 '최소화/저장/초기화' 단추와 구분: 검색 도구 탭(제품검색/증상검색)과 가장 가까운 단추 선택
        anchor := res.prodTab ? res.prodTab : res.sympTab
        Nearest(list) {
            best := 0, bestD := 0
            for b in list {
                d := anchor ? (Abs(b.cx - anchor.cx) + Abs(b.cy - anchor.cy)) : 0
                if (!best || !anchor || d < bestD)
                    best := b, bestD := d
            }
            return best
        }
        res.minBtn   := Nearest(mins)
        res.saveBtn  := Nearest(saves)
        res.resetBtn := Nearest(resets)

        res.isSearchOpen := (res.prodTab || res.sympTab) ? true : false   ; 검색 도구 서랍 자체가 열려 있음
        res.isOpen       := (res.isSearchOpen || res.minBtn) ? true : false
        return res
    }

    ; 6-1) 검색 도구 서랍 내 '콘솔 트리(50024)' 결과 목록(2열: 제품중 / 3열: 제품소·증상소) 1회 스캔 (Y 오름차순)
    ;      col: 2 = 중분류(X≈313), 3 = 소분류(X≈584)
    ;      selIdx: 선택 상태를 계산할 행 번호 (0 = 계산 안 함, 모든 행 selected = -1)
    ;              (선택 상태는 캐시되지 않는 크롬 왕복 호출이라 호출부가 실제로 쓰는 1개 행만 계산)
    static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selIdx := 0) {
        xMin := (col == 2) ? (drawerLeftX + 200) : (drawerLeftX + 480)
        xMax := (col == 2) ? (drawerLeftX + 480) : (drawerLeftX + 900)
        items := []
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50024))
            return items
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            if (this.GetControlType(el) == 50024) { ; TreeItem (콘솔 트리)
                rc := this.GetRect(el)
                if (rc.w > 30 && rc.h > 10 && rc.x >= xMin && rc.x < xMax && rc.y >= minY && !this.GetIsOffscreen(el)) {
                    rc.name     := Trim(this.GetName(el))
                    rc.selected := -1                  ; 1 = 이미 선택된 항목 / 0 = 선택 안 됨 / -1 = 판정 불가·미계산
                    rc.arrIdx   := A_Index - 1         ; 정렬 후 대상 행의 요소를 배열에서 다시 꺼내기 위한 위치
                    items.Push(rc)
                }
            }
            ObjRelease(el)
        }
        this.SortByY(items)
        if (selIdx >= 1 && items.Length >= selIdx) {   ; 배열 해제 전에 대상 행 1개만 선택 상태 판정
            el := 0
            try ComCall(4, arr, "Int", items[selIdx].arrIdx, "Ptr*", &el)
            if (el) {
                items[selIdx].selected := this.GetSelectedState(el)
                ObjRelease(el)
            }
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return items
    }

    ; 목록 내용 서명 (행 수 + 첫 행 Y + 항목 이름) -> 검색/클릭 전후 목록 갱신 여부 판정용
    ; (화면 절대 좌표는 넣지 않음 -> 크롬 창 이동/크기 변경만으로 '목록이 바뀐 것'으로 오판하지 않도록)
    static TreeSignature(items) {
        sig := items.Length ":"
        for it in items
            sig .= "|" it.name
        return sig
    }

    ; 6-2) 콘솔 트리 결과 목록이 '새로 갱신된 뒤' 지정 행 반환 (갱신 전 이전 검색 결과 오선택 방지)
    ;      prevSig: 검색(Enter)/상위 항목 클릭 직전 TreeSignature ("" = 갱신 확인 생략)
    ;      제한 시간까지 목록이 검색/클릭 전과 '완전히 동일'할 때는 아래 경우에만 그 목록을 인정, 그 외(미갱신 / 행 부족)는 0 반환
    ;        - acceptUnchanged = true : 호출부가 '같은 결과가 다시 그려진 것'으로 판단한 경우 (예: 이미 표시 중인 중분류의 소분류)
    ;        - keyword : 목록 행의 절반 이상이 검색어를 포함하는 경우 (같은 검색어 재검색으로 같은 목록이 다시 그려짐)
    ;      반환 항목에는 listSig(그 시점 목록 서명)를 함께 기록 -> 다음 F2에서 '같은 검색 결과 재사용' 판정에 사용
    static WaitDrawerTreeItem(chromeHwnd, col, targetIdx, drawerLeftX, minY, timeoutMs := 1500, prevSig := "", keyword := "", acceptUnchanged := false) {
        global IsMacroRunning
        targetIdx := Max(1, targetIdx)
        startTick := A_TickCount
        items := []
        sig := ""

        Loop {
            if (!IsMacroRunning)
                return 0
            items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, targetIdx)   ; 반환할 대상 행만 선택 상태 계산
            sig := this.TreeSignature(items)
            if (items.Length >= targetIdx && (prevSig == "" || sig != prevSig)) {
                items[targetIdx].listSig := sig
                return items[targetIdx]
            }

            if ((A_TickCount - startTick) >= timeoutMs)
                break
            Sleep(50)
        }

        if (items.Length >= targetIdx && sig == prevSig) {
            ; 같은 검색어 재검색으로 똑같은 목록이 다시 그려진 경우 판정:
            ; 목록 행의 절반 이상이 검색어를 포함하면 이번 검색어의 결과로 인정 (예: '청소기' -> 무선청소기/로봇청소기)
            ; (다른 검색어의 이전 목록은 대부분의 행이 이번 검색어를 포함하지 않으므로 거부됨)
            ok := acceptUnchanged
            if (!ok && keyword != "") {
                hit := 0
                for it in items {
                    if InStr(it.name, keyword)
                        hit++
                }
                ok := (hit * 2 >= items.Length)
            }
            if (ok) {
                items[targetIdx].listSig := sig
                return items[targetIdx]
            }
        }
        return 0
    }

    ; 7-0) '상담 결과 추천' 모달 열림 여부만 판정 (편집칸만 받는 가벼운 스캔 - F2 시작 확인 / 배경 감시용)
    ;      판정 기준은 ScanRecommendModal의 isOpen과 동일 (이름 '처리내용' 편집칸, 창 상단+250 아래, 화면 안)
    static IsRecommendModalOpen(chromeHwnd) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004))
            return false
        yMin := GetWinRect(chromeHwnd)[2] + 250
        found := false
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            if (this.GetControlType(el) == 50004 && Trim(this.GetName(el)) == "처리내용") {   ; 필터가 꺼져도 종류를 다시 확인
                rc := this.GetRect(el)
                found := (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
            }
            ObjRelease(el)
            if (found)
                break
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return found
    }

    ; 7) '상담 결과 추천' 모달 내부 요소 일괄 스캔
    ;    (1~3번 체크박스 셀 divTableTRColForGeneralD-No / '유/무상' 라디오 그룹 & '무상' 라디오 단추·라벨 / '처리내용' slds-textarea)
    ;    - 배경 상담 화면에도 같은 이름의 요소가 있을 수 있으므로 '처리내용'과 가장 가까운 '유/무상' 그룹을 모달 그룹으로 보고,
    ;      '무상' 라디오/라벨은 그 그룹 영역 안에 있는 것만 인정
    static ScanRecommendModal(chromeHwnd) {
        res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, freeLabel: 0, bodyEdit: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50026, 50013, 50020, 50029))
            return res

        yMin := GetWinRect(chromeHwnd)[2] + 250   ; 창 상단 기준 상대값
        groups := [], radios := [], labels := []
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50004 && !res.bodyEdit) { ; Edit (처리내용 slds-textarea)
                name := Trim(this.GetName(el))
                if (name == "처리내용") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el)) {
                        res.bodyEdit := rc
                        res.isOpen   := true
                    }
                }
            } else if (ct == 50026) { ; RadioGroup (유/무상)
                name := this.GetName(el)
                if InStr(name, "유/무상") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
                        groups.Push(rc)
                }
            } else if (ct == 50013 || ct == 50020) { ; RadioButton / Text 라벨 (무상)
                name := Trim(this.GetName(el))
                if (name == "무상") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el)) {
                        if (ct == 50013) {
                            rc.selected := this.GetSelectedState(el)
                            radios.Push(rc)
                        } else {
                            labels.Push(rc)
                        }
                    }
                }
            } else if (ct == 50029) { ; Item (체크박스 열 셀: divTableTRColForGeneralD-No)
                cls := this.GetClassName(el)
                if InStr(cls, "divTableTRColForGeneralD-No") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin)
                        res.rowCells.Push(rc)
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        ; '유/무상' 그룹: '처리내용'과 (가로+세로) 거리가 가장 가까운 그룹 (처리내용 미발견 시 마지막 그룹)
        DistToBody(g) => Abs(g.cx - res.bodyEdit.cx) + Abs(g.cy - res.bodyEdit.cy)
        for g in groups {
            if (!res.radioGroup || !res.bodyEdit || DistToBody(g) < DistToBody(res.radioGroup))
                res.radioGroup := g
        }

        ; '무상' 라디오/라벨: 모달 그룹 영역 안의 첫 번째 항목 (그룹 미발견 시 첫 번째 항목)
        InGroup(rc) => (!res.radioGroup || (rc.cx >= res.radioGroup.x && rc.cx <= res.radioGroup.x + res.radioGroup.w
                                          && rc.cy >= res.radioGroup.y && rc.cy <= res.radioGroup.y + res.radioGroup.h))
        for r in radios {
            if InGroup(r) {
                res.freeRadio := r
                break
            }
        }
        for l in labels {
            if InGroup(l) {
                res.freeLabel := l
                break
            }
        }

        ; 체크박스 행(1~3번)을 Y좌표 오름차순으로 정렬
        this.SortByY(res.rowCells)
        return res
    }

    ; 8) F3 '발송업무' 탭 내부 입력칸 일괄 스캔 ([편집] "제목" slds-input / [편집] "내용" slds-textarea / [탭 항목] "발송업무")
    static ScanSendMessageTab(chromeHwnd, minY := 200) {
        res := { titleEdit: 0, bodyEdit: 0, sendTab: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50019))
            return res

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50004) { ; Edit
                name := Trim(this.GetName(el))
                if (name == "제목" || name == "내용") {
                    rc := this.GetRect(el)
                    if (rc.w > 100 && rc.h > 0 && rc.cy >= minY) {
                        if (name == "제목")
                            res.titleEdit := rc
                        else
                            res.bodyEdit := rc
                    }
                }
            } else if (ct == 50019) { ; TabItem
                name := Trim(this.GetName(el))
                if (name == "발송업무") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.cy >= minY)
                        res.sendTab := rc
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }
}

; ##########################################################
; ## [파트 3] 외부 설정 파일(ConfigFile: 제품매핑/이력셋/증상목록/발송문구) 및 세션 상태 저장(hud_config.ini)
; ##########################################################


; 외부 파일 I/O 락 충돌 방지 안전 스탬프 확인
SafeGetFileStamp(filePath) {
    try {
        if FileExist(filePath)
            return FileGetTime(filePath, "M") "_" FileGetSize(filePath)
    }
    return ""
}

; ==========================================================
; [세션 상태 영구 보존 및 비상 복구]
; Reload(비상 중지) 시에도 고객명, 인입번호, 계약번호, 고정창 핸들이 증발하지 않도록 INI 동기화
; ==========================================================
;  - 값이 바뀐 항목만 기록 (IniWrite는 1회마다 ini 파일 전체를 읽고 다시 씀 -> F1/F2 진행 중 파일 쓰기 최소화)
SaveSessionState(isEmergencyStopped := false) {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
    static written := Map()   ; 이 실행에서 마지막으로 기록한 값 (리로드 직후 첫 저장은 전부 기록)
    try {
        cNo := (CurrentContractNo == "12345678") ? "" : CurrentContractNo
        exists := FileExist(HudIniFile)   ; 파일이 지워졌으면 전부 다시 기록
        for kv in [["CustomerName", CurrentCustomerName], ["PhoneNumber", CurrentPhoneNumber], ["ArsType", CurrentArsType]
                 , ["ContractNo", cNo], ["ProductGroup", CurrentProductGroup]
                 , ["TargetChromeHwnd", String(TargetChromeHwnd)], ["SoftphoneChromeHwnd", String(SoftphoneChromeHwnd)]] {
            if (exists && written.Has(kv[1]) && written[kv[1]] == kv[2])
                continue
            IniWrite(kv[2], HudIniFile, "Session", kv[1])
            written[kv[1]] := kv[2]
        }
        if (isEmergencyStopped)
            IniWrite("1", HudIniFile, "Session", "EmergencyStopped")
    }
}

; [직전 검색 결과 기억 저장] F2 '같은 검색 결과 재사용' 판정 기준을 스크립트 재시작 후에도 유지
;  - kind: "Prod"(제품 검색) / "Symp"(증상 검색), last: { term: 검색어, sig: 목록 서명(행 수 + 항목 이름) }
;  - 재사용 조건(입력칸 검색어 + 화면 목록이 이 기록과 완전히 같을 때만)은 그대로 -> 재시작 직후 같은 검색어 재검색으로
;    목록이 안 바뀌어 갱신 확인 대기(제품(중) 2.5초 + 제품(소) 2초)를 끝까지 채우던 지연 제거
;  - 제품명/증상명만 기록 (고객 정보 없음)
SaveLastSearch(kind, last) {
    global HudIniFile
    try {
        IniWrite(last.term, HudIniFile, "Search", kind "Term")
        IniWrite(last.sig,  HudIniFile, "Search", kind "Sig")
    }
}

LoadSessionState() {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
    global LastProdSearch, LastSympSearch
    wasEmergencyStopped := false
    try {
        if FileExist(HudIniFile) {
            LastProdSearch := { term: IniRead(HudIniFile, "Search", "ProdTerm", ""), sig: IniRead(HudIniFile, "Search", "ProdSig", "") }
            LastSympSearch := { term: IniRead(HudIniFile, "Search", "SympTerm", ""), sig: IniRead(HudIniFile, "Search", "SympSig", "") }

            CurrentCustomerName  := IniRead(HudIniFile, "Session", "CustomerName", CurrentCustomerName)
            CurrentPhoneNumber   := IniRead(HudIniFile, "Session", "PhoneNumber", CurrentPhoneNumber)
            CurrentArsType       := IniRead(HudIniFile, "Session", "ArsType", CurrentArsType)
            CurrentContractNo    := IniRead(HudIniFile, "Session", "ContractNo", CurrentContractNo)
            if (CurrentContractNo == "12345678")
                CurrentContractNo := ""
            CurrentProductGroup  := IniRead(HudIniFile, "Session", "ProductGroup", CurrentProductGroup)

            savedHwnd := IniRead(HudIniFile, "Session", "TargetChromeHwnd", "0")
            if (savedHwnd != "0" && IsInteger(savedHwnd) && WinExist("ahk_id " savedHwnd)) {
                try {
                    ; [HWND 재사용 방어] 크롬 재시작 후 다른 프로세스 창이 같은 HWND를 부여받은 경우 배제
                    if (WinGetProcessName("ahk_id " savedHwnd) = "chrome.exe")
                        TargetChromeHwnd := Integer(savedHwnd)
                }
            }

            savedSoft := IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "0")
            if (savedSoft != "0" && IsInteger(savedSoft) && WinExist("ahk_id " savedSoft)) {
                try {
                    if (WinGetProcessName("ahk_id " savedSoft) = "chrome.exe")
                        SoftphoneChromeHwnd := Integer(savedSoft)
                }
            }

            stoppedFlag := IniRead(HudIniFile, "Session", "EmergencyStopped", "0")
            if (stoppedFlag == "1") {
                wasEmergencyStopped := true
                IniWrite("0", HudIniFile, "Session", "EmergencyStopped")
            }
        }
    }
    return wasEmergencyStopped
}

; ==========================================================
; [세션 변수 초기화 함수]
; ==========================================================
ResetSessionVariables() {
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName
    global CurrentPhoneNumber, CurrentArsType, Step3Context, PrevHwnd
    CurrentContractNo   := ""
    CurrentProductGroup := ""
    CurrentCustomerName := ""
    CurrentPhoneNumber  := ""
    CurrentArsType      := ""
    Step3Context        := {}
    PrevHwnd            := 0
    SaveSessionState()
    UpdateHud()
}

; ==========================================================
; [설정 관리 (ConfigFile)] 제품매핑 / 이력셋 / 증상목록 / 발송문구 공통 처리
;  - 설정 원본: 같은 폴더의 HK_설정_v5.txt (일반 텍스트, 구역별로 나뉨)
;  - 수정시각+크기 스탬프가 바뀐 경우에만 다시 읽음 -> 설정 구역을 저장하면 다시 실행하지 않아도 다음 사용 때 반영
;  - 구역별 Parse 함수는 { data, warnings } 반환, Apply 함수가 전역 변수에 반영
;  - 형식이 잘못된 줄은 실행 로그에 기록하고 Windows 알림으로 안내 (조용히 기본값으로 처리되던 문제 개선)
;  ※ hud_config.ini는 사용자가 편집하는 설정이 아니라 세션 상태 저장소이므로 별도 관리 (SaveSessionState / LoadSessionState)
; ==========================================================
class ConfigFile {
    __New(path, label, parseFn, applyFn, defaultFn := "", missingFn := "") {
        this.path      := path
        this.label     := label
        this.parseFn   := parseFn
        this.applyFn   := applyFn
        this.defaultFn := defaultFn    ; 파일이 없을 때 생성할 기본 내용 (없으면 생성하지 않음)
        this.missingFn := missingFn    ; 파일이 없을 때 실행할 처리 (예: 빈 값으로 초기화)
        this.stamp     := ""
        this.loaded    := false
        this.warnedStamp := ""         ; 마지막으로 경고 알림을 띄운 시점의 스탬프 (같은 내용이면 다시 알리지 않음)
    }

    ; 반환: 이번 호출에서 파일을 다시 읽었으면 true (변경 없으면 false, 0ms)
    Load() {
        if !FileExist(this.path) {
            if (this.defaultFn) {
                try FileAppend(this.defaultFn.Call(), this.path, "UTF-8")
            } else {
                if (this.missingFn)
                    this.missingFn.Call()
                this.stamp  := ""
                this.loaded := false
                return false
            }
        }

        stamp := SafeGetFileStamp(this.path)
        if (stamp != "" && stamp == this.stamp && this.loaded)
            return false

        try text := FileRead(this.path, "UTF-8")
        catch
            return false

        res := this.parseFn.Call(text)
        if (this.applyFn.Call(res.data)) {
            this.stamp  := stamp
            this.loaded := true
        }
        ; 적용 실패(예: 증상목록이 비어 있음)로 매 호출마다 다시 읽더라도 알림은 내용이 바뀔 때까지 1회만
        if (res.warnings.Length && (stamp == "" || stamp != this.warnedStamp)) {
            this.warnedStamp := stamp
            for w in res.warnings
                Log("CFG  " this.label ": " w)
            ; 툴팁은 곧바로 다음 진행 툴팁에 덮이므로 Windows 알림(TrayTip)으로 안내 (파일이 다시 바뀔 때까지 1회)
            try TrayTip(res.warnings[1]
                . (res.warnings.Length > 1 ? "`n외 " (res.warnings.Length - 1) "건은 logs 폴더의 실행 로그 참고" : "")
                , "⚠️ " this.label " 형식 확인 필요 (" res.warnings.Length "건)", "Icon! 0x10")
        }
        return true
    }
}

; 기존 호출부 호환용 (파일 변경 시에만 재파싱, 미변경 시 0ms)
LoadProductMap() {
    global Configs
    return Configs.Product.Load()
}
LoadHistoryTemplates() {
    global Configs
    return Configs.History.Load()
}
LoadSymptomList() {
    global Configs
    return Configs.Symptom.Load()
}
LoadSendMessageTemplate() {
    global Configs
    return Configs.Send.Load()
}

; 숫자 문자열이 1 이상의 정수인지
IsPositiveIntText(v) => (IsNumber(Trim(v)) && Integer(Trim(v)) > 0)

; ----------------------------------------------------------
; [설정 구역 읽기] 설정 파일(HK_설정_v5.txt) 전체에서 (v4 형식처럼 "/* ===== 설정 시작 =====" ~ "*/" 구역이 있으면 그 안에서만)
;  "===== [구역이름] =====" 줄부터 다음 구역 표시 줄 직전까지의 내용을 반환
;  반환: { found: 구역 존재 여부, text: 구역 내용 }
; ----------------------------------------------------------
ExtractSettingsSection(fileText, name) {
    ; v5 설정 파일(일반 텍스트)은 파일 전체가 설정 / v4 형식(.ahk 안 주석 구역)이면 "/* ===== 설정 시작" ~ "*/" 안에서만
    hasBlock := RegExMatch(fileText, "m)^\s*/\*.*설정 시작") ? true : false
    inBlock := !hasBlock, inSection := false, found := false
    out := []
    Loop Parse, fileText, "`n", "`r" {
        line := A_LoopField
        if (!inBlock) {
            if RegExMatch(line, "^\s*/\*.*설정 시작")
                inBlock := true
            continue
        }
        if (hasBlock && RegExMatch(line, "^\s*\*/"))      ; 설정 구역 끝 (v4 형식만)
            break
        if RegExMatch(line, "^\s*=====\s*\[(.+?)\]\s*=====\s*$", &m) {
            inSection := (m[1] == name)
            if (inSection)
                found := true
            continue
        }
        if (inSection)
            out.Push(line)
    }
    text := ""
    for l in out
        text .= (A_Index > 1 ? "`n" : "") l
    return { found: found, text: text }
}

; 설정 구역별 읽기 (구역이 없으면 경고 후 기본값 유지)
MissingSectionResult(name, emptyData) => { data: emptyData, warnings: ["설정 구역에 '===== [" name "] =====' 줄이 없어 기본값을 사용합니다"] }

ParseProductMapSection(fileText) {
    sec := ExtractSettingsSection(fileText, "제품매핑")
    return sec.found ? ParseProductMap(sec.text) : MissingSectionResult("제품매핑", Map())
}
ParseSymptomListSection(fileText) {
    sec := ExtractSettingsSection(fileText, "증상목록")
    return sec.found ? ParseSymptomList(sec.text) : MissingSectionResult("증상목록", [])
}
ParseHistoryTemplatesSection(fileText) {
    sec := ExtractSettingsSection(fileText, "이력셋")
    return sec.found ? ParseHistoryTemplates(sec.text) : MissingSectionResult("이력셋", Map())
}
ParseSendMessageSection(fileText) {
    sec := ExtractSettingsSection(fileText, "발송문구")
    return sec.found ? ParseSendMessage(sec.text) : MissingSectionResult("발송문구", { title: "", body: "" })
}

; ---------- [증상목록] ----------
ParseSymptomList(text) {
    parsed := [], warnings := []
    lineNo := 0
    Loop Parse, text, "`n", "`r" {
        lineNo++
        line := Trim(A_LoopField)
        if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
            continue
        if (eqPos := InStr(line, "=")) {
            dispName := Trim(SubStr(line, 1, eqPos - 1))
            kw       := Trim(SubStr(line, eqPos + 1))
            if (dispName != "")
                parsed.Push({ name: dispName, keyword: (kw != "" ? kw : dispName) })
            else
                warnings.Push(lineNo "번째 줄: '=' 앞의 표시명이 비어 있어 무시했습니다")
        } else {
            parsed.Push({ name: line, keyword: line })
        }
    }
    if (parsed.Length == 0)
        warnings.Push("읽을 수 있는 증상이 없어 기존 목록을 그대로 사용합니다")
    else if (parsed.Length > 11)
        warnings.Push("증상이 " parsed.Length "개입니다. 팝업에는 F1~F11 (11개)까지만 표시됩니다")
    return { data: parsed, warnings: warnings }
}

ApplySymptomList(data) {
    global SymptomList
    if (data.Length == 0)
        return false          ; 비어 있으면 기존(기본) 목록 유지 -> 다음 호출 때 다시 읽음
    SymptomList := data
    return true
}

; ---------- [발송문구] ----------
ParseSendMessage(raw) {
    mode := "", newTitle := "", newBody := "", isFirstBody := true
    hasTitleHeader := false, hasBodyHeader := false
    Loop Parse, raw, "`n", "`r" {
        line := A_LoopField
        trimmed := Trim(line)
        if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
            continue
        if (trimmed == "[제목]") {
            mode := "title", hasTitleHeader := true
            continue
        }
        if (trimmed == "[내용]") {
            mode := "body", hasBodyHeader := true
            isFirstBody := true
            continue
        }

        if (mode == "title" && trimmed != "" && newTitle == "") {
            newTitle := trimmed
        } else if (mode == "body") {
            if (isFirstBody) {
                if (trimmed == "")
                    continue
                newBody := line
                isFirstBody := false
            } else {
                newBody .= "`n" line
            }
        }
    }
    warnings := []
    if (!hasTitleHeader || newTitle == "")
        warnings.Push("[제목] 아래 제목이 없어 기존 제목을 사용합니다")
    if (!hasBodyHeader || Trim(newBody, " `t`r`n") == "")
        warnings.Push("[내용] 아래 본문이 없어 기존 본문을 사용합니다")
    return { data: { title: newTitle, body: newBody }, warnings: warnings }
}

ApplySendMessage(d) {
    global SendTitleText, SendContentText
    if (d.title != "")
        SendTitleText := d.title
    if (Trim(d.body, " `t`r`n") != "")
        SendContentText := RTrim(d.body, "`r`n")
    return true
}

; ---------- [이력셋] (구역이 비어 있으면 기본 템플릿 사용) ----------
ParseHistoryTemplates(fileText) {
    static legacyKeyMap := Map(
        "1", "F1", "2", "F2", "3", "F3", "4", "F4", "5", "F5", "6", "F6",
        "7", "F7", "8", "F8", "9", "F9", "10", "F10", "11", "F11", "12", "F12"
    )

    result := Map(), warnings := []
    currentKey := "", currentTitle := "", currentBody := "", isFirstBodyLine := true
    lineNo := 0, orphanWarned := false

    Loop Parse, fileText, "`n", "`r" {
        lineNo++
        line := A_LoopField
        trimmed := Trim(line)

        ; 주석 라인만 건너뜀 (빈 줄은 사용자 줄바꿈 의도이므로 유지)
        if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
            continue

        ; [F1], [F2], [1], [`] 등의 단축키 헤더 라인 파싱
        if (SubStr(trimmed, 1, 1) == "[" && (closeIdx := InStr(trimmed, "]"))) {
            keyPart := StrUpper(Trim(SubStr(trimmed, 2, closeIdx - 2)))

            ; 단축키가 1~3자이고 한글이 없을 때만 헤더로 판별 (본문 내 [효성] 등 오인식 방지)
            if (StrLen(keyPart) <= 3 && !RegExMatch(keyPart, "[\x{AC00}-\x{D7A3}]")) {
                if (legacyKeyMap.Has(keyPart))
                    keyPart := legacyKeyMap[keyPart]
                if (currentKey != "") {
                    b := Trim(currentBody, "`r`n")
                    result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
                }
                if (result.Has(keyPart))
                    warnings.Push(lineNo "번째 줄: [" keyPart "] 단축키가 중복되어 아래쪽 내용을 사용합니다")
                if !RegExMatch(keyPart, "^F([1-9]|1[0-2])$")
                    warnings.Push(lineNo "번째 줄: [" keyPart "] 는 팝업에서 선택할 수 없는 단축키입니다 (F1~F12만 가능)")
                currentKey   := keyPart
                currentTitle := Trim(SubStr(trimmed, closeIdx + 1))
                if (currentTitle == "")
                    currentTitle := "항목 " currentKey
                currentBody := ""
                isFirstBodyLine := true
                continue
            }
        }

        ; 본문 라인 누적
        if (currentKey != "") {
            if (isFirstBodyLine) {
                currentBody := line
                isFirstBodyLine := false
            } else {
                currentBody .= "`n" line
            }
        } else if (trimmed != "" && !orphanWarned) {
            warnings.Push(lineNo "번째 줄: [F1] 같은 단축키 머리줄보다 앞에 있는 내용은 무시됩니다")
            orphanWarned := true
        }
    }

    if (currentKey != "") {
        b := Trim(currentBody, "`r`n")
        result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
    }
    return { data: result, warnings: warnings }
}

ApplyHistoryTemplates(data) {
    global HistoryTemplates
    HistoryTemplates := data
    return true
}

; ---------- [제품매핑] ----------
ParseProductMap(text) {
    result := Map(), warnings := []
    lineNo := 0
    Loop Parse, text, "`n", "`r" {
        lineNo++
        line := Trim(A_LoopField)
        if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
            continue

        ; 헤더 컬럼 라인 스킵
        if (InStr(line, "제품군") && InStr(line, "검색단어"))
            continue

        if InStr(line, "`t")
            parts := StrSplit(line, "`t")
        else if InStr(line, "=")
            parts := StrSplit(line, "=")
        else if InStr(line, ",")
            parts := StrSplit(line, ",")
        else
            parts := StrSplit(RegExReplace(line, "[\t\s]+", " "), " ")

        k := Trim(parts[1])
        if (k == "") {
            warnings.Push(lineNo "번째 줄: 제품군 이름이 비어 있어 무시했습니다")
            continue
        }

        midCat := (parts.Length >= 2 && Trim(parts[2]) != "") ? Trim(parts[2]) : k
        midIdx := 1
        subIdx := 1

        if (parts.Length >= 4) {
            ; 4열: 제품군, 검색단어, 제품중위치, 제품소위치
            midIdx := ToIndex(parts[3], 1)
            subIdx := ToIndex(parts[4], 1)
            if (Trim(parts[3]) != "" && !IsPositiveIntText(parts[3]))
                warnings.Push(lineNo "번째 줄(" k "): 제품중위치 '" Trim(parts[3]) "'가 1 이상의 숫자가 아니어서 1로 처리합니다")
            if (Trim(parts[4]) != "" && !IsPositiveIntText(parts[4]))
                warnings.Push(lineNo "번째 줄(" k "): 제품소위치 '" Trim(parts[4]) "'가 1 이상의 숫자가 아니어서 1로 처리합니다")
        } else if (parts.Length == 3) {
            ; 3열: 제품군, 검색단어, 제품소위치
            subIdx := ToIndex(parts[3], 1)
            if (Trim(parts[3]) != "" && !IsPositiveIntText(parts[3]))
                warnings.Push(lineNo "번째 줄(" k "): 제품소위치 '" Trim(parts[3]) "'가 1 이상의 숫자가 아니어서 1로 처리합니다")
        }

        if (result.Has(k))
            warnings.Push(lineNo "번째 줄: 제품군 '" k "'이(가) 중복되어 아래쪽 값을 사용합니다")
        result[k] := { mid: midCat, midIndex: midIdx, subIndex: subIdx }
    }
    if (result.Count == 0)
        warnings.Push("읽을 수 있는 매핑이 없습니다 (제품군이 없으면 기본 '정수기'로 검색됩니다)")
    return { data: result, warnings: warnings }
}

ApplyProductMap(data) {
    global ProductMap
    ProductMap := data
    return true
}

; 템플릿 본문의 치환 태그를 현재 세션 값으로 변환
ApplyTemplateVars(body) {
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber

    static tagMap := Map(
        "{계약번호}", "contract", "{contract}", "contract",
        "{제품군}",   "product",  "{product}",  "product",
        "{고객명}",   "name",     "{이름}",     "name",
        "{전화번호}", "phone",    "{인입번호}", "phone")

    vals := Map("contract", CurrentContractNo, "product", CurrentProductGroup
              , "name", CurrentCustomerName,   "phone",   CurrentPhoneNumber)

    for tag, key in tagMap
        body := StrReplace(body, tag, vals[key])

    ; 명시적 엔터/줄바꿈 태그 치환 지원
    for tag in ["{엔터}", "{줄바꿈}", "{enter}", "\n"]
        body := StrReplace(body, tag, "`n")

    return body
}

GetTemplate(key) {
    global HistoryTemplates, CurrentContractNo, CurrentProductGroup
    LoadHistoryTemplates()   ; 파일 변경 시에만 재파싱

    keyStr := StrUpper(String(key))
    if HistoryTemplates.Has(keyStr)
        return ApplyTemplateVars(HistoryTemplates[keyStr].body)

    ; 기본 fallback (설정 구역 [이력셋]에 해당 키가 없을 때)
    contract := CurrentContractNo
    product  := CurrentProductGroup
    Switch keyStr {
        Case "F1": return "[효성] " contract
        Case "F2": return "[효성] " contract "`n문의내용 : 납부정보 변경`n처리내용 : 변경 완료"
        Case "F3": return "[효성] " contract "`n문의내용 : 케어십 해지`n처리내용 : 해지 완료"
        Case "F4": return (product != "" ? product " " : "") "납부변경 완료하였습니다."
        Case "F5": return "★[구독 미완료 양식]`n① 계약자와 관계 (본인 여부) : 본인`n② 계약정보 확인 여부 : Y`n③ 연락처 : 전1`n④ 계약유형 : 구독`n⑤ 업무유형 : 구독해지`n⑥ 문의내용 : " contract " / "
        Default:   return ""
    }
}



; 숫자 문자열 -> 1 이상의 정수 (실패 시 기본값)
ToIndex(v, def := 1) {
    v := Trim(v)
    return (IsNumber(v) && Integer(v) > 0) ? Integer(v) : def
}

GetProductInfo(rawName) {
    global ProductMap
    rawName := Trim(rawName)
    if (rawName != "" && ProductMap.Has(rawName))
        return ProductMap[rawName]
    ; 매핑에 없는 제품군: 엑셀 셀/클립보드의 임의 문구일 수 있으므로 unmapped 표시 (로그에는 원문 대신 안내 문구 기록)
    return { mid: (rawName != "" ? rawName : "정수기"), midIndex: 1, subIndex: 1, unmapped: (rawName != "") }
}

; 실행 로그용 제품군 표기 (매핑에 없는 임의 문구는 기록하지 않음)
ProductLogLabel(prodInfo) => (prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) ? "(매핑 없는 제품군)" : prodInfo.mid

; ##########################################################
; ## [파트 4] 다크 팝업 엔진(PopupManager) 및 이력셋/변수/발송문구/증상 선택 메뉴
; ##########################################################

; ==========================================================
; [PopupManager] 단일 객체지향 다크 팝업 엔진 (개선사항 #2 적용)
;  - 모든 팝업(창등록, 증상선택, 상담결과추천, 발송문구, 이력셋/변수)의
;    렌더링, 단일 팝업 보장, 단축키 바인딩(F1~F12), 토글 닫기, Esc 취소를 한 곳에서 일괄 처리
; ==========================================================
class PopupManager {
    static ActiveId   := ""
    static ActiveGui  := ""
    static KeyMap     := Map()
    static ToggleKeys := Map()
    static OnCancel   := ""

    static IsOpen => (this.ActiveId != "" && this.ActiveGui != "")

    static IsActive(id) => (this.IsOpen && this.ActiveId == id)

    static Show(config) {
        id := config.HasOwnProp("id") ? config.id : "popup"

        ; 같은 팝업이 이미 열려 있으면 토글 닫기
        if (this.IsActive(id)) {
            this.Close()
            return false
        }

        ; 다른 팝업이 열려 있으면 자동 닫기 (단일 활성 팝업 보장)
        this.Close()

        width      := config.HasOwnProp("width")      ? config.width      : 380
        title      := config.HasOwnProp("title")      ? config.title      : "Menu"
        header     := config.HasOwnProp("header")     ? config.header     : ""
        noActivate := config.HasOwnProp("noActivate") ? config.noActivate : true
        posOpt     := config.HasOwnProp("posOpt")     ? config.posOpt     : "Center"
        footer     := config.HasOwnProp("footer")     ? config.footer     : "[Esc] 취소 / 닫기"

        opt := "+AlwaysOnTop -Caption +Border +ToolWindow" (noActivate ? " +E0x08000000" : "")
        g := Gui(opt, title)
        g.BackColor := "1E1E1E"
        g.SetFont("s11 bold cWhite", "Malgun Gothic")
        g.Add("Text", "x15 y12 w" (width - 30) " c4FC3F7 Center", header)
        g.SetFont("s10 norm cWhite", "Malgun Gothic")

        this.ActiveId   := id
        this.ActiveGui  := g
        this.KeyMap     := Map()
        this.ToggleKeys := Map()
        this.OnCancel   := config.HasOwnProp("onCancel") ? config.onCancel : ""

        if (config.HasOwnProp("toggleKey") && config.toggleKey != "")
            this.ToggleKeys[StrUpper(String(config.toggleKey))] := true

        curY := 42
        if (config.HasOwnProp("rows")) {
            for row in config.rows {
                if (row.HasOwnProp("gap")) {
                    curY += row.gap
                    continue
                }
                if (row.HasOwnProp("section")) {
                    g.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
                    g.Add("Text", "x15 y" curY " w" (width - 30) " Center", row.section)
                    g.SetFont("s10 norm cWhite", "Malgun Gothic")
                    curY += (row.HasOwnProp("stepY") ? row.stepY : 26)
                    continue
                }

                fontOpt := row.HasOwnProp("fontOpt") ? row.fontOpt : "s10 norm"
                color   := row.HasOwnProp("color")   ? row.color   : "White"
                indent  := row.HasOwnProp("indent")  ? row.indent  : 20
                align   := row.HasOwnProp("align")   ? (" " row.align) : ""
                stepY   := row.HasOwnProp("stepY")   ? row.stepY   : 28
                ctrlW   := width - indent - 20

                g.SetFont(fontOpt " c" color, "Malgun Gothic")
                g.Add("Text", "x" indent " y" curY " w" ctrlW align, row.text)
                g.SetFont("s10 norm cWhite", "Malgun Gothic")
                curY += stepY

                if (row.HasOwnProp("key") && row.key != "" && row.HasOwnProp("action"))
                    this.KeyMap[StrUpper(String(row.key))] := row.action
            }
        }

        g.SetFont("s9 c888888", "Malgun Gothic")
        g.Add("Text", "x15 y" (curY + 6) " w" (width - 30) " Center", footer)
        g.Show("w" width " h" (curY + 36) (noActivate ? " NA" : "") " " posOpt)
        return true
    }

    static Close() {
        g := this.ActiveGui
        this.ActiveId   := ""
        this.ActiveGui  := ""
        this.KeyMap     := Map()
        this.ToggleKeys := Map()
        this.OnCancel   := ""
        if (g != "") {
            try g.Destroy()
        }
    }

    static HandleKey(k) {
        if (!this.IsOpen)
            return false
        keyStr := StrUpper(String(k))

        if (this.KeyMap.Has(keyStr)) {
            fn := this.KeyMap[keyStr]
            this.Close()
            fn()
            return true
        }
        if (this.ToggleKeys.Has(keyStr)) {
            this.Close()
            return true
        }
        return false
    }

    static Cancel() {
        if (!this.IsOpen)
            return
        cancelFn := this.OnCancel
        this.Close()
        if (cancelFn != "")
            cancelFn()
    }
}

; 루프 변수 캡처 방지용 클로저 바인딩 헬퍼
BindAction(fn, args*) => (*) => fn(args*)

; ==========================================================
; [4번 기능 (F4)] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업 (F1 ~ F12 지원)
; ==========================================================
ShowHistoryMenu() {
    global PrevHwnd, VarPrevHwnd, HistoryTemplates, IsMacroRunning
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber

    ; 매크로 진행 중(F4 / Alt+2 / Alt+4) 이력셋 팝업 차단 -> 다음 F키가 세일즈포스에 템플릿을 붙여넣는 사고 방지
    if (IsMacroRunning)
        return

    if PopupManager.IsActive("history") {
        PopupManager.Close()
        return
    }

    LoadHistoryTemplates()   ; 파일 변경 시에만 재파싱 (미변경 시 0ms)

    PrevHwnd := WinActive("A")
    VarPrevHwnd := PrevHwnd

    contract := CurrentContractNo   != "" ? CurrentContractNo   : "(계약번호)"
    product  := CurrentProductGroup != "" ? CurrentProductGroup : "(제품군)"

    FormatTitle(t) {
        t := StrReplace(t, "{계약번호}", contract)
        t := StrReplace(t, "{contract}", contract)
        t := StrReplace(t, "{제품군}",   product)
        t := StrReplace(t, "{product}",  product)
        return t
    }

    orderedKeys := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
    shown := Map()
    rows  := []

    for k in orderedKeys {
        if HistoryTemplates.Has(k) {
            rows.Push({
                key: k,
                text: "[" k "]  " FormatTitle(HistoryTemplates[k].title),
                action: BindAction(PasteHistoryTemplateKey, k)
            })
            shown[k] := true
        }
    }

    for k, v in HistoryTemplates {
        if !shown.Has(k) {
            rows.Push({
                key: k,
                text: "[" k "]  " FormatTitle(v.title),
                action: BindAction(PasteHistoryTemplateKey, k)
            })
            shown[k] := true
        }
    }

    ; 파일에 아무 항목도 없을 때 기본 fallback 안내
    if (shown.Count == 0 && HistoryTemplates.Count == 0) {
        fallbackItems := [
            { k: "F1", label: "[F1]  [효성] " contract },
            { k: "F2", label: "[F2]  [효성] 납부정보 변경" },
            { k: "F3", label: "[F3]  [효성] 케어십 해지" },
            { k: "F4", label: "[F4]  " product " 납부변경 완료" }
        ]
        for item in fallbackItems {
            rows.Push({
                key: item.k,
                text: item.label,
                action: BindAction(PasteHistoryTemplateKey, item.k)
            })
            shown[item.k] := true
        }
    }

    ; --- [동적 밀림 배정] 이력셋 템플릿 중 가장 큰 번호(maxTplNum) 다음 번호부터 변수 자동 할당 ---
    maxTplNum := 0
    for k in shown {
        if RegExMatch(k, "^F(\d+)$", &m) {
            n := Integer(m[1])
            if (n > maxTplNum)
                maxTplNum := n
        }
    }
    if (shown.Count > maxTplNum)
        maxTplNum := shown.Count

    varActions := ["name", "phone", "no", "reset"]
    startNum   := maxTplNum + 1

    rows.Push({ gap: 6 })
    rows.Push({ section: "=== 📌 상담 세션 변수 입력 / 초기화 ===", stepY: 26 })

    dispName  := CurrentCustomerName != "" ? CurrentCustomerName : "(비어있음)"
    dispPhone := CurrentPhoneNumber  != "" ? CurrentPhoneNumber  : "(비어있음)"
    dispNo    := CurrentContractNo   != "" ? CurrentContractNo   : "(비어있음)"

    for idx, act in varActions {
        k := "F" (startNum + idx - 1)
        Switch act {
            Case "name":
                rows.Push({ key: k, text: "[" k "]   이름     : " dispName,  stepY: 26, action: BindAction(VarPick, "name") })
            Case "phone":
                rows.Push({ key: k, text: "[" k "]   전화번호 : " dispPhone, stepY: 26, action: BindAction(VarPick, "phone") })
            Case "no":
                rows.Push({ key: k, text: "[" k "]   계약번호 : " dispNo,    stepY: 26, action: BindAction(VarPick, "no") })
            Case "reset":
                rows.Push({ key: k, text: "[" k "]  🧹 변수삭제 (전체 초기화)", color: "FF8A80", stepY: 26, action: BindAction(VarPick, "reset") })
        }
    }

    endNum    := startNum + varActions.Length - 1
    footerTpl := (maxTplNum > 0) ? ("[F1" (maxTplNum > 1 ? ("~F" maxTplNum) : "") "] 이력셋") : ""
    footerVar := "[F" startNum "~F" endNum "] 변수"
    footerStr := (footerTpl != "" ? footerTpl "  |  " : "") footerVar "  |  [Esc] 닫기"

    PopupManager.Show({
        id: "history",
        title: "이력셋 & 상담 변수",
        header: "=== 📋 이력셋 템플릿 선택 ===",
        width: 380,
        footer: footerStr,
        rows: rows
    })
}

PasteHistoryTemplateKey(keyStr) {
    PasteTemplateText(GetTemplate(keyStr))
}

; ==========================================================
; [상담 세션 변수 헬퍼 (F4 통합 팝업 연동)]
; ==========================================================
PasteVarText(text) {
    global VarPrevHwnd
    if (text == "") {
        Tip("⚠️ 저장된 변수 값이 없습니다.", 1500)
        return
    }

    clipBakText := A_Clipboard
    clipBakAll  := ClipboardAll()   ; 붙여넣기 전 클립보드 듀얼 백업 (이력셋 붙여넣기와 동일)

    A_Clipboard := text             ; 클립보드 먼저 주입 -> 등록 여유 대기(50ms)를 창 전환/보조키 정리 시간과 겹침
    ClipWait(0.8)
    clipTick := A_TickCount

    wasActive := WinActive("ahk_id " VarPrevHwnd)
    ActivateWin(VarPrevHwnd, 1)
    actTick := A_TickCount
    ReleaseModifiers(30, true)   ; 창 전환 직후 포커스 안착 대기를 겸하므로 항상 대기
    Sleep(Max(0, 50 - (A_TickCount - clipTick)))   ; 클립보드 주입 후 ^v까지 최소 50ms (기존과 동일)
    if (!wasActive)                                ; 창을 실제로 전환한 경우 활성화 후 ^v까지 기존과 같은 최소 80ms
        Sleep(Max(0, 80 - (A_TickCount - actTick)))

    ; [안전장치] 붙여넣기 직전 원래 작업 창이 활성인지 확인 (다른 창/스크립트 창에 붙여넣기 방지)
    if (VarPrevHwnd && !WinActive("ahk_id " VarPrevHwnd)) {
        SafeRestoreClipboard(clipBakAll, clipBakText)
        Log("PASTE 작업 창이 활성 창이 아니어서 변수 붙여넣기 생략")
        Tip("⚠️ 작업 창이 앞에 있지 않아 붙여넣지 않았습니다.`n붙여넣을 칸을 클릭한 뒤 F4로 다시 선택해주세요.", 3000)
        WaitSelectKeysUp()
        return
    }

    Send("^v")
    Sleep(350) ; 브라우저/에디터가 클립보드 내용을 읽어들일 때까지 대기 후 복원

    SafeRestoreClipboard(clipBakAll, clipBakText)
    WaitSelectKeysUp()   ; 선택 F키를 아직 누르고 있으면 뗄 때까지 대기 (자동 반복으로 F키 본래 기능 재실행 방지)
}

VarPick(which) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentContractNo, PrevHwnd, VarPrevHwnd
    VarPrevHwnd := PrevHwnd
    Switch which {
        Case "name":  PasteVarText(CurrentCustomerName)
        Case "phone": PasteVarText(CurrentPhoneNumber)
        Case "no":    PasteVarText(CurrentContractNo)
        Case "reset":
            ResetSessionVariables()
            Tip("🧹 상담 세션 변수가 모두 삭제되었습니다!", 2000)
    }
}

; ==========================================================
; [F3(Alt+3) 실행 시] 납부방법 변경 포함 여부 & 변수삭제 통합 선택 팝업 (F1 ~ F4)
; ==========================================================
ShowSendOptionMenu() {
    global CurrentProductGroup

    prod := Trim(CurrentProductGroup)
    prodPreview := (prod != "" ? prod " " : "") "납부방법 변경 완료 하였습니다."

    PopupManager.Show({
        id: "sendopt",
        title: "발송 문구 선택",
        header: "=== 📨 발송 문구 선택 (F3) ===",
        width: 380,
        footer: "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기",
        onCancel: (*) => Tip("❌ 발송업무 취소됨", 1000),
        rows: [
            { text: "포함 문구: " prodPreview, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
            { key: "F1", text: "[F1]  미포함",                        color: "4FC3F7", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, false) },
            { key: "F2", text: "[F2]  납부방법 변경 포함",            color: "81C784", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, false) },
            { key: "F3", text: "[F3]  미포함 (변수삭제)",             color: "FFAB91", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, true) },
            { key: "F4", text: "[F4]  납부방법 변경 포함 (변수삭제)", color: "FF8A80", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, true) }
        ]
    })
}

; ==========================================================
; [증상 선택 다크테마 메뉴 팝업 (F1 ~ F11)]
; 설정 구역 [증상목록] (SymptomList 배열)에서 항목을 자동 생성
; ==========================================================
ShowSymptomMenu(ownerHwnd := 0) {
    global SymptomList, Step3Context

    LoadSymptomList()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)

    rows := []
    maxItems := Min(SymptomList.Length, 11)
    Loop maxItems {
        i := A_Index
        s := SymptomList[i]
        dispKey := "F" i
        rows.Push({
            key: dispKey,
            text: "[" dispKey "]  " s.name,
            action: BindAction(SelectSymptom, i)
        })
    }

    PopupManager.Show({
        id: "symptom",
        title: "증상 선택",
        header: "=== 📋 증상 / 처리유형 선택 ===",
        width: 300,
        noActivate: false,
        footer: "[F1 ~ F" maxItems "] 선택   |   [Esc] 취소 / 닫기",
        onCancel: (*) => (RestoreStep3Clipboard(), Step3Context := {}, Tip("❌ 취소됨", 1000)),
        rows: rows
    })
}

SelectSymptom(num) {
    global SymptomList, Step3Context
    if (num < 1 || num > SymptomList.Length)
        return

    selected := SymptomList[num]
    if (Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
        ProcessStep3_Part2_Symptom(selected)
}

PasteTemplateText(text) {
    global PrevHwnd
    if (text == "")
        return

    clipBakText := A_Clipboard
    clipBakAll  := ClipboardAll() ; 1) 붙여넣기 전 클립보드 듀얼 백업

    A_Clipboard := text         ; 2) 클립보드 먼저 주입 -> 등록 여유 대기(100ms)를 포커스/보조키 정리 시간과 겹침
    ClipWait(0.8)
    clipTick := A_TickCount

    actTick := 0
    if !WinActive("ahk_id " PrevHwnd) {   ; 3) 이력셋 팝업은 포커스를 가져가지 않음(NA) -> 작업창이 이미 활성이면 안착 대기 불필요
        Sleep(80)               ;    팝업 닫힘 후 작업창 포커스 안착 여유 대기
        ActivateWin(PrevHwnd, 1)
        actTick := A_TickCount
    }

    ReleaseModifiers(50, true)  ; 4) 물리 보조키 완전 해제 (창 전환 직후 포커스 안착 대기를 겸하므로 항상 대기)
    Sleep(Max(0, 100 - (A_TickCount - clipTick)))   ;    클립보드 주입 후 ^v까지 최소 100ms (기존과 동일)
    if (actTick)                                     ;    창을 실제로 전환한 경우 활성화 후 ^v까지 기존과 같은 최소 150ms
        Sleep(Max(0, 150 - (A_TickCount - actTick)))

    ; [안전장치] 붙여넣기 직전 원래 작업 창이 활성인지 확인 (다른 창/스크립트 창에 붙여넣기 방지)
    if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
        SafeRestoreClipboard(clipBakAll, clipBakText)
        Log("PASTE 작업 창이 활성 창이 아니어서 이력셋 붙여넣기 생략")
        Tip("⚠️ 작업 창이 앞에 있지 않아 붙여넣지 않았습니다.`n붙여넣을 칸을 클릭한 뒤 F4로 다시 선택해주세요.", 3000)
        WaitSelectKeysUp()
        return
    }

    Send("^v")                  ; 5) 확실하고 깊은 붙여넣기
    Sleep(350) ; [여유 대기] 브라우저/에디터가 클립보드 본문을 100% 읽어들일 때까지 대기 (350ms)

    SafeRestoreClipboard(clipBakAll, clipBakText) ; 6) 이전 클립보드 무손실 안전 복구
    WaitSelectKeysUp()                            ; 7) 선택 F키를 아직 누르고 있으면 뗄 때까지 대기 (자동 반복으로 F키 본래 기능 재실행 방지)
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
; ## [파트 5] 실시간 미니 HUD
; ##########################################################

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

; ##########################################################
; ## [파트 6] F1 흐름: 소프트폰 업무예약/콜대기 -> 통화 감지 -> 고객정보 추출 -> 업무.txt 기록
; ##########################################################

; ==========================================================
; [1번 기능 (F1)] 순수 UIA 백그라운드 소프트폰 업무예약 체크 + 콜대기
;                -> 소프트폰 '통화중' UIA 감지 즉시 고객정보 무클립보드 추출 & 메모장 기록
; ==========================================================
ProcessFirstChromeData() {
    global IsMacroRunning, IsWaitingCall, StaleRecheck

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ; 새 고객 응대 시작 -> 이전 고객의 상담 결과 추천 창 감시 중지 (배경 화면 스캔 부하 제거)
    StopRecommendWatcher()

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

    ; 창 활성화(ActivateWin)나 마우스 이동을 일절 하지 않고 100% 백그라운드 UIA로 업무예약 체크 + 콜대기 실행
    ;  - 통화중 여부도 같은 스캔 1회에서 판정 (통화중이면 소프트폰 제어 없이 즉시 고객정보 추출)
    ;  (반환값 1 = 콜대기 실행 성공 / -1 = 콜대기 단추 미발견·실행 실패 / 0 = 소프트폰 요소 없음 / 2 = 이미 통화중)
    callWaitRes := SoftphoneReserveAndCallWait(softHwnd)
    if (callWaitRes == 2) {
        ExtractCustomerInfo(false)
        return
    }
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
;  - 창 활성화/탭 전환/키 입력 없이 UIA로 인입번호만 0.5초마다 읽음 (최대 10초)
;  - 다른 매크로 진행 중이거나 팝업(증상 선택 등)이 열려 있으면 그 주기는 건너뜀
;  - 새 인입번호가 보이면 고객정보 추출(F1 본작업) 1회 실행 / F1: 즉시 수동 진행, Esc: 취소
; ==========================================================
StartStalePhoneRecheck(targetHwnd, prevPhone) {
    global StaleRecheck
    StaleRecheck := { active: true, hwnd: targetHwnd, prevPhone: prevPhone, startTick: A_TickCount }
    SetTimer(StalePhoneRecheckTick, 500)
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
        recheckHwnd := StaleRecheck.hwnd
        StopStalePhoneRecheck()
        ExtractCustomerInfo(true, false, info, recheckHwnd)   ; 방금 읽은 화면으로 1차 추출을 대신함 (1차 조건은 그대로 다시 검사)
    }
}

; ==========================================================
; [F1 본작업] 메인 상담창 1번 탭 고객정보 순수 UIA 추출 -> 메모장 기록 -> 2번 탭 이동
;  - 1차 (UIA 백그라운드): 창 활성화(ActivateWin) 및 키 입력 없이 DOM에서 직접 추출 시도
;  - 2차 (탭 전환 후 UIA 폴링): 1번 탭이 아니거나 콜 인입 화면 로딩 중일 때만 창 활성화 + Ctrl+1 후 UIA 재추출
;  - (Ctrl+A / Ctrl+C 전체 복사 및 여백 클릭 선택해제 작업 완전 제거됨)
; ==========================================================
;  - preInfo/preHwnd: 직전 고객 화면 재확인 틱이 방금 읽은 화면 정보 (같은 창이면 1차 스캔 대신 사용, 1차 조건은 그대로 검사)
ExtractCustomerInfo(fast := false, fromWatcher := false, preInfo := 0, preHwnd := 0) {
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
        verified := false, arsNameY := false   ; ARS 본인확인 안내 문구 표시 여부 / ARS 이름 일치여부 Y
        bannerOffOnly := false                 ; 문구가 화면 밖에만 있었는지 (실행 로그 안내용)

        ; ---------------------------------------------------------
        ; [1차 시도: 창 활성화(ActivateWin) 및 키 입력 없이 백그라운드 UIA 즉시 추출]
        ; 메인 상담창이 이미 1번 탭에 있으면 창 전환조차 없이 0.02초 만에 추출 완료!
        ; ---------------------------------------------------------
        uiaInfo := (IsObject(preInfo) && preHwnd == targetHwnd) ? preInfo : UIAHelper.ExtractCustomerInfo(targetHwnd)
        if (uiaInfo.phone != "" && (!fast || (uiaInfo.phone != prevPhone && !uiaInfo.phoneFromOff))) {   ; 빠른 모드: 화면 밖(이전 워크스페이스일 수 있는) 번호는 자동 기록 안 함
            phoneNum := uiaInfo.phone
            custName := uiaInfo.name
            arsType  := uiaInfo.ars
            verified := uiaInfo.verified
            arsNameY := uiaInfo.arsNameY
            bannerOffOnly := uiaInfo.verifiedOffOnly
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

            ; 화면 갱신 대기는 '시간'과 '기존 반복 횟수'를 둘 다 채울 때까지 (스캔이 빨라져도, 느려져도 기존보다 덜 기다리지 않도록)
            ;  - 빠른 모드 4초 + 10회 / 일반 모드 1.6초 + 4회
            ;  - 스캔 '시작' 기준 200ms 주기, 단 크롬 부하 방지를 위해 스캔 사이 최소 100ms 휴식
            tryStart  := A_TickCount
            tryWindow := fast ? 4000 : 1600
            Loop {
                if (!IsMacroRunning)
                    return
                scanTick := A_TickCount
                uiaInfo := UIAHelper.ExtractCustomerInfo(targetHwnd)
                if (uiaInfo.phone != "" && (!fast || (uiaInfo.phone != prevPhone && !uiaInfo.phoneFromOff))) {
                    phoneNum := uiaInfo.phone
                    custName := uiaInfo.name
                    arsType  := uiaInfo.ars
                    verified := uiaInfo.verified
                    arsNameY := uiaInfo.arsNameY
                    bannerOffOnly := uiaInfo.verifiedOffOnly
                    break
                }
                if ((A_TickCount - tryStart) >= tryWindow && A_Index >= (fast ? 10 : 4))
                    break
                Sleep(Max(100, 200 - (A_TickCount - scanTick)))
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

        ; [고객명 / ARS 구분 / ARS 확인 문구 누락 보완] 인입번호는 먼저 렌더링됐지만 나머지 표시가 늦는 경우 추가 확인
        ;  - '시간'과 '기존 반복 횟수'를 둘 다 채울 때까지 (스캔이 빨라져도, 느려져도 기존보다 덜 기다리지 않도록)
        ;  - 고객명·ARS 구분: 1.5초 + 5회
        ;  - ARS 확인 문구: 'ARS 이름 일치여부'가 Y인데 문구가 아직 안 보이면 3초 + 8회 (늦게 뜨는 확인 고객의 '(확인)' 누락 방지)
        ;    (Y가 아니면 문구가 뜨지 않는 고객이므로 기다리지 않음 -> 미확인 고객 기록이 느려지지 않도록)
        supStart := 0
        if (custName == "" || arsType == "" || (!verified && arsNameY)) {
            supStart := A_TickCount
            scanTick := supStart
            Loop {
                if (!IsMacroRunning)
                    return
                Sleep(Max(100, 200 - (A_TickCount - scanTick)))   ; 스캔 '시작' 기준 200ms 주기 (최소 100ms 휴식)
                scanTick := A_TickCount
                more := UIAHelper.ExtractCustomerInfo(targetHwnd)
                if (more.phone != phoneNum)   ; 화면이 다른 고객으로 바뀌었으면 보완 중단
                    break
                if (custName == "")
                    custName := more.name
                if (arsType == "")
                    arsType := more.ars
                if (!verified)
                    verified := more.verified
                bannerOffOnly := (!verified && (bannerOffOnly || more.verifiedOffOnly))
                if (!arsNameY)
                    arsNameY := more.arsNameY
                el := A_TickCount - supStart
                if (!verified && arsNameY) {   ; 문구를 기다리는 중이면 3초 + 8회까지 계속
                    if (el >= 3000 && A_Index >= 8)
                        break
                    continue
                }
                if ((custName != "" && arsType != "") || (el >= 1500 && A_Index >= 5))
                    break
            }
        }

        ; [ARS 본인확인 표기] 안내 문구("ARS를 통해 이름 및 전화번호가 확인된 고객입니다")가 보이면 업무.txt에 '이름(확인)'으로 기록
        ;  - 문구가 없거나 화면 밖에만 있으면(애매하면) 이름만 기록 (확인 표기 없음)
        ;  - 세션 변수(CurrentCustomerName)에는 이름만 저장 -> HUD / 이력셋 {고객명} 치환 / F4 변수 붙여넣기에는 (확인)이 붙지 않음
        ;  - 실행 로그에는 고객명 없이 확인 여부만 기록
        recName := FormatRecordName(custName, verified)
        Log("F1   ARS 확인 문구 " (verified ? "있음 -> (확인) 표기" : (bannerOffOnly ? "화면 밖에만 있음(스크롤/숨은 화면)" : "없음") " -> 표기 없음")
            . " / ARS 이름 일치여부 " (arsNameY ? "Y" : "Y 아님") " / 보완 " (supStart ? A_TickCount - supStart : 0) "ms")

        ; [세션 전역 변수에 할당]
        CurrentCustomerName := custName
        CurrentPhoneNumber  := phoneNum
        CurrentArsType      := arsType
        CurrentContractNo   := ""   ; 신규 상담 시작 시 이전 계약번호 잔여 초기화
        CurrentProductGroup := ""   ; 신규 상담 시작 시 이전 제품군 잔여 초기화

        SaveSessionState()
        UpdateHud()
        pasteResult := phoneNum . (recName != "" ? " " recName : "") . (arsType != "" ? " " arsType : "")

        if ((noteErr := WriteToNotepad(phoneNum, recName, arsType)) != "") {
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
            t0 := ""
            try t0 := WinGetTitle("ahk_id " targetHwnd)
            Send("^2")
            WaitUntil(() => WinTitleChanged(targetHwnd, t0), 200, 15)   ; 2번 탭으로 바뀌어 창 제목이 달라지는 즉시 진행 (기존 고정 150ms)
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

; 업무.txt에 기록할 고객명: ARS 확인 문구가 있으면 "이름(확인)", 없으면 이름만 (표기 없음)
;  (애매하면 확인 표기를 붙이지 않음 / 확인됐는데 이름을 못 읽은 경우는 "(확인)"만)
FormatRecordName(name, verified) {
    return verified ? name "(확인)" : name
}

; ==========================================================
; [메모장 기록] 업무.txt 최상단에 인입 정보 1줄 추가
; ==========================================================
WriteToNotepad(phone, name, ars) {
    global WorkFilePath, IsMacroRunning
    static pasteCheck := true   ; 이 PC 메모장에서 붙여넣기 완료를 본문으로 확인할 수 있는지 (확인 불가가 확실하면 이후 고정 대기)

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
    A_Clipboard := lineText "`r`n"   ; 줄바꿈까지 한 번에 붙여넣기 ({Enter}와 앞뒤 대기 생략, Enter가 붙여넣기보다 먼저 처리돼 줄 순서가 꼬이는 위험 제거)
    ClipWait(1)

    ; WinActivate 전환 시 메모장 상단 메뉴바(Alt 모드: 파일/편집/보기)로 포커스가 빠지는 현상을 해제하기 위해
    ; 메모장 본문 텍스트 영역 내부를 1회 직접 클릭하여 입력 커서(Caret)를 본문에 확실히 고정
    ;  - 항상 위 HUD가 클릭 지점을 가리면 클릭하는 동안만 숨김 (HUD가 클릭을 받으면 포커스를 가져가
    ;    Ctrl+Home/붙여넣기가 스크립트 창으로 들어가고, Ctrl+V가 오토핫키 '변수 보기' 창을 띄움 - 실제 발생)
    MouseGetPos(&mOrigX, &mOrigY)
    try {
        WinGetPos(&nwX, &nwY, &nwW, &nwH, "ahk_id " noteHwnd)
        clickX := nwX + Max(80, Min(150, nwW // 2))
        clickY := nwY + Max(115, Min(160, nwH // 2))
        hudHidden := HideHudIfCovers(clickX, clickY)
        Click(clickX, clickY)
        ShowHudAgain(&hudHidden)
        MouseMove(mOrigX, mOrigY, 0)
    }
    Sleep(80)

    ; [안전장치] 키 입력 직전 메모장이 실제 활성 창인지 확인 (다른 창이 클릭을 받아 앞으로 나왔으면 그 창에 입력하지 않음)
    ;  -> 메모장을 다시 앞으로 꺼내 본문으로 포커스를 옮긴 뒤 기록, 그래도 안 되면 기록하지 않고 안내 (기록할 줄은 클립보드에)
    if !WinActive("ahk_id " noteHwnd) {
        lostTo := "알 수 없음"
        try lostTo := WinGetProcessName("A") " / " WinGetClass("A")
        Log("NOTE 본문 클릭 뒤 다른 창(" lostTo ")이 앞으로 나옴 -> 메모장 다시 활성화")
        if !(ActivateWin(noteHwnd, 1) && WinActive("ahk_id " noteHwnd)) {
            Log("NOTE 메모장이 활성 창이 아니어서 기록하지 않음")
            return "업무.txt 메모장이 앞으로 나오지 않아(다른 창이 포커스를 가져감) 고객 정보를 기록하지 않았습니다."
        }
        for c in ["RichEditD2DPT1", "Edit1"] {   ; 클릭 없이 본문으로 포커스 이동 (Win11 신형 / 구형 메모장)
            try {
                ControlFocus(c, "ahk_id " noteHwnd)
                break
            }
        }
        Sleep(80)
    }

    SendInput("^{Home}")
    Sleep(80)                            ; 유지: 커서가 맨 앞으로 간 뒤 붙여넣기 (어긋나면 기존 기록 중간에 끼어듦)

    ; [붙여넣기 완료 확인] 메모장 본문 맨 앞이 기록한 줄로 바뀌면 즉시 진행 (확인할 수 없는 환경은 기존과 같은 고정 대기)
    ctl := "", before := ""
    if (pasteCheck) {
        for c in ["RichEditD2DPT1", "Edit1"] {   ; Win11 신형 메모장 / 구형 메모장
            try {
                before := ControlGetText(c, "ahk_id " noteHwnd)
                ctl := c
                break
            }
        }
    }
    SendInput("^v")
    if (ctl != "") {
        if WaitUntil(() => NotePasted(ctl, noteHwnd, before, lineText), 300, 15)
            return ""                    ; 성공 (실패 시 오류 문구 반환 -> 호출부에서 안내)
        Sleep(140)                       ; 확인이 늦으면 기존과 같은 대기 후 한 번 더 확인
        if (IsMacroRunning && !NotePasted(ctl, noteHwnd, before, lineText)) {
            pasteCheck := false          ; 이 메모장에서는 본문 확인 불가(탭이 여러 개인 메모장 등) -> 이후 고정 대기
            Log("NOTE 업무.txt 붙여넣기 확인 불가 -> 이후 고정 대기")
        }
        return ""
    }
    Sleep(140)                           ; 확인 불가 환경: 기존(60 + 80)과 같은 대기
    return ""
}

; 메모장 본문이 붙여넣기 전과 달라졌고 맨 앞이 기록한 줄인지
NotePasted(ctl, hwnd, before, line) {
    try {
        t := ControlGetText(ctl, "ahk_id " hwnd)
        return (t != before && InStr(t, line) == 1)
    }
    return false
}

; 창 제목이 t0와 달라졌는지 (창이 사라졌으면 true -> 대기 종료)
WinTitleChanged(hwnd, t0) {
    try return WinGetTitle("ahk_id " hwnd) != t0
    return true
}

; ##########################################################
; ## [파트 7] F2 흐름: 세일즈포스 상담 입력(1부/2부) 및 상담 결과 추천
; ##########################################################

; ==========================================================
; [2번 기능] 세일즈포스 상담 입력 12단계 완결 (순수 UIA 제어 + 마우스 자동 복귀)
; ==========================================================
ProcessStep3_Salesforce() {
    global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak, Step3ClipBakAll
    global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
    global LastProdSearch

    ; [중복 실행 방지] 다른 매크로(Alt+`/Alt+3 등)가 진행 중이면 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ; [상담 결과 추천 모달 즉시 감지 (순수 UIA)] 모달이 이미 떠 있는 상태라면 추천 메뉴로 직행
    chkHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_exe chrome.exe")
    if (chkHwnd && UIAHelper.IsRecommendModalOpen(chkHwnd)) {   ; 열림 여부만 보는 가벼운 스캔 (편집칸만)
        ShowRecommendMenu()
        return
    }

    ; -------------------------------------------------------------
    ; 1) [시작 즉시 툴팁 표시] 사용자가 F2(Alt+1)를 누르자마자 1ms 만에 즉각 반응
    ; -------------------------------------------------------------
    Tip("🚀 [F2 가동] 계약정보 확인 및 세일즈포스 준비 중...", 0)

    ; -------------------------------------------------------------
    ; 2) 잔여 팝업 클린 초기화 (이전 작업 꼬임 완벽 차단)
    ;    증상 선택 대기 중이던 이전 작업이 있으면 그 클립보드 원본부터 복원 후 새로 시작
    ; -------------------------------------------------------------
    PopupManager.Close()
    if (Step3Context.HasOwnProp("chromeHwnd"))
        RestoreStep3Clipboard()
    Step3Context := {}

    BeginMacro("F2 상담입력 1부")
    ; [사전 단계 예외 안전장치] 계약번호 추출 ~ 상담 창 전환 중 예외 발생 시 실행 플래그 해제 & 클립보드 원본 복원 후 오류 전파
    try {
        Step3ClipBak := A_Clipboard      ; 작업 전 순수 텍스트 백업 (대용량 메모리/클립보드 지연 완벽 방지)
        Step3ClipBakAll := (Step3ClipBak == "") ? ClipboardAll() : ""   ; 텍스트가 없는 클립보드(이미지 등)만 바이너리 백업
        ReleaseModifiers(50)             ; 물리적 보조키 간섭 100% 해제 대기

        ; =============================================================
        ; [계약번호 & 제품군 지능형 다중 추출 (Multi-Source Fallback)]
        ; 1차: 활성 셀(엑셀/테이블) 직접 복사 시도
        ; 2차: 직전 클립보드(양식/단일번호) 정규식 자동 감지
        ; 3차: 업무.txt의 "현재 고객 블록"(현재 인입번호 줄 ~ 다음 고객 줄 직전)에서만 추출
        ; 방어: 모든 단계 IsValidContractNo() 공통 검증 (더미/전화번호/형식 불일치 차단)
        ;       2차·3차(간접 추출)는 오입력 방지를 위해 사용자 확인 후 진행
        ; =============================================================
        extractedNo := ""
        extractedProduct := ""
        needConfirm := false
        sourceLabel := ""
        noRx := "(?<!\d)(\d{7,10})(?!\d)"   ; 앞뒤가 숫자가 아닌 7~10자리 숫자열

        ; [1차 시도: 현재 선택 셀 복사]
        Tip("🚀 [F2 가동] 1. 계약번호 복사 중...", 0)
        v := CopySelection(0.4)
        if (v != "" && RegExMatch(v, noRx, &mCell) && IsValidContractNo(mCell[1]))
            extractedNo := mCell[1]

        ; 셀에서 유효한 계약번호가 복사된 경우 -> 우측 셀(제품군) 이동 및 복사
        if (extractedNo != "") {
            if (extractedNo != CurrentContractNo)   ; 다른 계약번호 -> 이전 계약의 제품군 잔여값 제거 (오른쪽 셀 복사 실패 시 이전 제품 오검색 방지)
                CurrentProductGroup := ""
            CurrentContractNo := extractedNo
            Tip("🚀 [F2 가동] 2. 오른쪽 셀(제품군)로 이동 중...", 0)
            SendEvent("{Right down}")
            Sleep(40)
            SendEvent("{Right up}")
            Sleep(40)

            ; 셀 이동은 복사 값으로 확인: 아직 계약번호 셀이 복사되면(이동 미반영) 기존 대기(120ms)만큼 더 기다려 1회 재복사
            ;  (그래도 같으면 계약번호를 제품군으로 쓰지 않음)
            Tip("🚀 [F2 가동] 3. 제품군 복사 중...", 0)
            p := CopySelection(0.4)
            if (p != "" && p == v) {
                Log("F2   셀 이동 미반영 -> 재복사")
                Sleep(120)
                p := CopySelection(0.4)
            }
            if (p != "" && p != v)
                CurrentProductGroup := Trim(p, " `t`r`n")
        } else {
            labeledBothRx := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{7,10})\s*/\s*([^\r\n/]+)"
            labeledRx     := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{7,10})(?!\d)"

            ; [2차 시도: 직전 클립보드(Step3ClipBak) 자동 분석]
            if (Step3ClipBak != "") {
                if (RegExMatch(Step3ClipBak, labeledBothRx, &mBoth) && IsValidContractNo(mBoth[1])) {
                    ; 2-1) 계약번호와 제품군이 함께 있는 경우 (예: 문의내용 : 12345678 / 정수기)
                    extractedNo := mBoth[1], extractedProduct := Trim(mBoth[2], " `t`r`n")
                } else if (RegExMatch(Step3ClipBak, labeledRx, &mClip) && IsValidContractNo(mClip[1])) {
                    ; 2-2) 라벨(문의내용/계약번호)이 붙은 번호
                    extractedNo := mClip[1]
                } else if (StrLen(Step3ClipBak) <= 40 && RegExMatch(Step3ClipBak, noRx, &mClip) && IsValidContractNo(mClip[1])) {
                    ; 2-3) 짧은 클립보드(단일 번호 등)에서만 라벨 없는 번호 허용 -> 장문 속 금액/주문번호 오인식 차단
                    extractedNo := mClip[1]
                }
                if (extractedNo != "")
                    sourceLabel := "클립보드"
            }

            ; [3차 시도: 업무.txt 현재 고객 블록에서만 탐색 (직전 고객 계약번호 오입력 원천 차단)]
            if (extractedNo == "") {
                block := ExtractCurrentWorkBlock(GetWorkText(), CurrentPhoneNumber)
                if (block != "") {
                    if (RegExMatch(block, labeledBothRx, &mBothFile) && IsValidContractNo(mBothFile[1])) {
                        extractedNo := mBothFile[1], extractedProduct := Trim(mBothFile[2], " `t`r`n")
                    } else if (RegExMatch(block, labeledRx, &mFile) && IsValidContractNo(mFile[1])) {
                        extractedNo := mFile[1]
                    }
                    if (extractedNo != "")
                        sourceLabel := "업무.txt"
                }
            }

            ; 이미 현재 세션에서 사용 중인 계약번호와 같으면 재확인 생략 (같은 고객 F2 재실행 시 불필요한 팝업 방지)
            if (extractedNo != "" && extractedNo == CurrentContractNo) {
                if (extractedProduct != "" && CurrentProductGroup == "")
                    CurrentProductGroup := extractedProduct
            } else if (extractedNo != "") {
                needConfirm := true
            }
        }

        ; [간접 추출 확인] 클립보드/업무.txt에서 찾은 번호는 실제 입력 전 사용자 확인 (시간제한 없음)
        if (needConfirm) {
            ; 확인창 표시 중에도 IsMacroRunning은 유지 (F2 재진입 / 콜 감시 타이머 끼어들기 차단)
            ; Esc는 IsConfirming 플래그로 비상 중지 대신 확인창 취소로만 동작
            msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
                 . "계약번호 : " extractedNo
                 . "`n제품군   : " (extractedProduct != "" ? extractedProduct : "(미확인 - 기본 '" GetProductInfo("").mid "'로 검색)")
                 . (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
            IsConfirming := true
            answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")   ; 0x40000 = 항상 위 (다른 창 뒤로 숨어 단축키가 막힌 채 방치되는 것 방지)
            IsConfirming := false
            if (answer != "OK") {
                EndMacro()
                RestoreStep3Clipboard()
                Tip("❌ F2 취소됨 (계약번호 미확인)", 1500)
                return
            }
            ; 새 계약번호 확정 -> 제품군도 이번에 찾은 값으로 교체 (이전 계약의 제품군 잔여값으로 오검색 방지)
            CurrentContractNo   := extractedNo
            CurrentProductGroup := extractedProduct
        }

        ; [최종 방어 가드] 계약번호가 비어있거나 유효하지 않으면(더미/전화번호 등) 세일즈포스 조작 즉시 차단
        if !IsValidContractNo(CurrentContractNo) {
            CurrentContractNo := ""
            EndMacro()
            RestoreStep3Clipboard()
            Tip("⚠️ 계약번호를 확인할 수 없습니다.`n(엑셀 셀을 선택하거나 클립보드에 계약번호 복사 후 F2를 눌러주세요)", 3500)
            return
        }

        SaveSessionState()
        UpdateHud()

        LoadProductMap()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)

        ; 1) 전담 상담 크롬 창 활성화 및 1번 탭(Ctrl + 1) 이동
        Tip("🔄 [F2] 세일즈포스 상담 창으로 이동 중...", 0)
        chromeHwnd := GetTargetChromeHwnd()
        if !ActivateWin(chromeHwnd) {
            EndMacro()
            RestoreStep3Clipboard()
            Tip("⚠️ 상담 크롬 창 없음 (F6 또는 Alt+Q로 상담창을 먼저 고정해주세요)", 2500)
            return
        }
        Sleep(50)

        Send("^1")
        Sleep(60) ; 1번 탭 전환 시작 대기 (이후 '구독여부 편집' 단추가 보일 때까지 조건 대기)
    } catch Any as gapErr {
        EndMacro()
        IsConfirming   := false
        RestoreStep3Clipboard()
        throw gapErr
    }

    ; -------------------------------------------------------------
    ; [마우스 위치 기억 (마우스 잠금 제거됨)] 현재 마우스 위치 기억
    ; -------------------------------------------------------------
    MouseGetPos(&origX, &origY)

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [1단계] UIA로 [단추] "구독여부 편집" 연필 단추 탐색 (1번 탭 전환 완료 확인을 겸함)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중...", 0)
        sfY1 := rect[2] + 140
        sfY2 := rect[4] - 100

        ; 1번 탭 렌더링이 끝나 단추가 보이는 즉시 진행 (최대 1.5초)
        ;  - 같은 스캔에서 검색 도구 서랍 상태도 함께 판정 (1-1단계 재스캔 생략)
        entry := 0
        uiaPencil := WaitUntil(() => (entry := UIAHelper.ScanF2Entry(chromeHwnd, sfY1, sfY2)).pencil, 1500, 100)
        if (!uiaPencil) {
            Tip("❌ '구독여부 편집' 단추 미발견으로 F2 취소됨", 2000)
            return
        }
        pencilX := uiaPencil.x
        pencilY := uiaPencil.y

        ; ---------------------------------------------------------
        ; [1-1단계] 검색 도구 서랍 상태 확인 (1번 탭 전환이 확인된 뒤에 스캔 -> 전환 중 화면을 잘못 읽지 않도록)
        ;  - 서랍이 열려 있으면 구독여부 연필/드롭다운 영역을 가려 클릭이 서랍으로 들어가므로 먼저 최소화
        ;  - 닫혀 있으면 이 스캔 결과('검색 도구' 단추 좌표)를 4단계에서 그대로 재사용 (추가 스캔 없음)
        ;  - 상담 화면이 아니면(연필 단추 없음) 위에서 이미 중단되므로 서랍을 괜히 접지 않음
        ;  - 연필을 찾은 스캔과 같은 스캔 결과 사용 (1번 탭 전환이 반영된 화면, 두 판정 사이 클릭·입력 없음)
        ; ---------------------------------------------------------
        drawer := entry.drawer
        searchToolX := drawer.utilityBtn ? drawer.utilityBtn.cx : 0
        searchToolY := drawer.utilityBtn ? drawer.utilityBtn.cy : 0
        drawerNeedRescan := false
        if (drawer.isSearchOpen) {
            Tip("🔽 [F2] 열려 있는 검색 도구 서랍 최소화 중...", 0)
            if (drawer.minBtn)
                SafeClick(drawer.minBtn.cx, drawer.minBtn.cy, 65, 250)
            else if (searchToolX != 0 || searchToolY != 0)
                SafeClick(searchToolX, searchToolY, 65, 250)
            drawerNeedRescan := true
        }

        ; ---------------------------------------------------------
        ; [2단계] 구독여부 연필 클릭 -> 인라인 편집창 UIA 감지 -> 'Y' 옵션(50007) 직접 선택
        ;  - 'Y' 옵션은 필드 아래로 펼쳐지므로 탐색 하한을 창 하단(rect[4])까지 확장
        ;  - 'Y' 옵션을 끝내 못 찾으면 상대 이동({Down}{Enter})으로 엉뚱한 값을 고르지 않도록 F2 중단
        ; ---------------------------------------------------------
        Tip("✏️ [F2] 구독여부 'Y' 선택", 0)
        inline := { isReady: false, subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }

        if (!uiaPencil.alreadyEditing) {
            SafeClick(pencilX, pencilY, 65, 200) ; 1) 연필 클릭 후 UIA로 인라인 편집 모드(구독여부 콤보 / 구독계약번호 50004) 진입 감지
            WaitUntil(() => ((inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])).subCombo || inline.contractEdit), 1200)
        } else {
            inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])
        }
        if (!inline.contractEdit && uiaPencil.contractEdit)
            inline.contractEdit := uiaPencil.contractEdit

        ; 구독여부 콤보 위치 (1순위: UIA 구독여부 콤보단추 / 2순위: 구독계약번호(1095,615) 좌측 콤보박스 중심(832,615) / 3순위: 연필 위치)
        if (inline.subCombo) {
            comboX := inline.subCombo.cx
            comboY := inline.subCombo.cy
        } else if (inline.contractEdit) {
            comboX := inline.contractEdit.x - 263
            comboY := inline.contractEdit.cy
        } else {
            comboX := pencilX
            comboY := pencilY
        }
        ; 'Y' 옵션은 구독여부 콤보 바로 아래에 펼쳐진 것만 인정 (가로 200px 이내 - 다른 Y/N 드롭다운의 'Y' 오선택 방지)
        IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)

        ; 드롭다운이 이미 열려 있으면('Y' 옵션이 보이면) 콤보 클릭 생략 (재클릭 시 드롭다운이 닫혀 버림)
        yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0
        if (!yOpt) {
            SafeClick(comboX, comboY, 65, 160)

            ; 드롭다운 내부 'Y' 옵션(ControlType: 50007, slds-listbox__option, 중심: 832, 689)이 나타날 때까지 조건 대기 (최대 800ms)
            ScanSubYOption() {
                s := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])
                if (s.contractEdit)
                    inline.contractEdit := s.contractEdit
                if (s.subCombo)
                    inline.subCombo := s.subCombo
                return IsSubYOption(s.yOption) ? s.yOption : 0
            }
            yOpt := WaitUntil(ScanSubYOption, 800)
        }
        if (yOpt) {
            SafeClick(yOpt.cx, yOpt.cy, 65, 200)
        } else if (inline.subCombo && inline.subCombo.value == "Y") {
            ; 'Y' 옵션은 못 찾았지만 콤보 현재 값이 이미 'Y' -> 그대로 진행 (수동으로 Y 선택 후 F2 재실행한 경우 등)
        } else {
            Tip("⚠️ 구독여부 'Y' 옵션을 찾지 못해 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
            return
        }

        ; ---------------------------------------------------------
        ; [3단계] 구독계약번호 입력칸(ControlType: 50004, slds-input, 중심: 1212, 615) UIA 직접 클릭 -> 계약번호 입력
        ; ---------------------------------------------------------
        Tip("📋 [F2] 계약번호 [" CurrentContractNo "] 입력", 0)
        if (inline.contractEdit) {
            if !SafeClick(inline.contractEdit.cx, inline.contractEdit.cy, 65, 120)   ; 클릭 거부 시 ^a + 계약번호 입력도 보내지 않음
                return
        } else {
            Send("{Tab}")
            Sleep(150)
        }

        Send("^a")
        Sleep(80)
        SendText(CurrentContractNo)
        ; [여유 대기] 계약번호 입력 완료 대기 (250ms)
        ;  (입력칸 값 확인으로 바꿔 봤으나 입력 직후 크롬 조회가 느려 실측 375ms로 오히려 길어져 고정 대기 유지)
        Sleep(250)

        ; ---------------------------------------------------------
        ; [4단계] 하단 유틸리티 바 '검색 도구' 순수 UIA 제어
        ;  - 0단계에서 서랍을 최소화했다면 상태 재확인, 닫혀 있었다면 0단계 스캔 결과 그대로 사용
        ;  - 서랍을 연 뒤 '제품검색' 탭이 나타날 때까지 최대 1.5초 폴링 (고정 대기 X)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 검색 도구 감지 중...", 0)
        if (drawerNeedRescan) {
            drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
            if (drawer.utilityBtn) {
                searchToolX := drawer.utilityBtn.cx
                searchToolY := drawer.utilityBtn.cy
            }
        }

        if (!drawer.isSearchOpen) {
            if (searchToolX == 0 && searchToolY == 0) {
                Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못했습니다.", 3000)
                return
            }

            SafeClick(searchToolX, searchToolY, 65, 300) ; 검색 도구 서랍 열기 (300ms: 서랍 애니메이션 안착 - 확인할 조건 없음)
            WaitUntil(() => (drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 1500, 50)   ; '제품검색' 탭이 보이는 즉시 진행
        }

        ; ---------------------------------------------------------
        ; [5단계] '제품검색' 탭(SRH_Prod__item) 클릭 (UIA 좌표 필수 - 미발견 시 추정 좌표로 클릭/입력하지 않고 중단)
        ; ---------------------------------------------------------
        Tip("📂 [F2] 제품검색 탭 선택", 0)
        if (!drawer.prodTab) {
            Tip("⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다.", 3000)
            return
        }
        prodTabX := drawer.prodTab.cx
        prodTabY := drawer.prodTab.cy

        clickTick := A_TickCount
        SafeClick(prodTabX, prodTabY, 65, 120)

        ; 탭이 실제로 '제품검색'으로 전환된 뒤의 패널('Search' 입력창 / 저장 / 최소화 단추) 좌표 사용
        ; (전환 전 증상검색 패널을 제품검색 패널로 착각해 이전 고객 목록을 고르는 사고 방지)
        if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick)) {
            Tip("⚠️ 검색 도구가 '제품검색' 탭으로 전환된 것을 확인하지 못해 F2를 중단합니다.", 3000)
            return
        }
        drawer := drawerNow

        ; ---------------------------------------------------------
        ; [6단계] 'Search' (제품명(중) 검색) 입력창 클릭 -> 기존 내용 삭제 후 제품군 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (추정 좌표 클릭 후 ^a{Backspace}로 다른 칸(계약번호 등)을 지우는 사고 방지)
        ;  - 입력창에 이미 같은 검색어가 있고 결과 목록이 있으면 재검색 생략 (같은 제품 연속 상담 시 갱신 대기 불필요)
        ; ---------------------------------------------------------
        if (!drawer.searchInput) {
            Tip("⚠️ 제품검색 'Search' 입력창을 찾지 못해 F2를 중단합니다.", 3000)
            return
        }
        inputX := drawer.searchInput.cx
        inputY := drawer.searchInput.cy
        drawerLeftX  := drawer.searchInput.x
        treeMinY     := drawer.searchInput.y + 25

        prodInfo := GetProductInfo(CurrentProductGroup)

        midBefore := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY)
        midSigBefore := UIAHelper.TreeSignature(midBefore)
        ; 재검색 생략 조건: 입력창 검색어가 같고, 화면 목록이 '직전 F2에서 같은 검색어로 성공했던 목록'과 완전히 동일할 때만
        ; (검색이 실패/지연되어 입력창 글자만 바뀌고 목록은 이전 고객 것인 상태에서 재사용하는 사고 방지)
        if (drawer.searchInput.value == prodInfo.mid && LastProdSearch.term == prodInfo.mid
            && LastProdSearch.sig == midSigBefore && midBefore.Length >= prodInfo.midIndex) {
            Tip("✍️ [F2] 제품 검색: " prodInfo.mid " (기존 검색 결과 사용)", 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo) " (기존 검색 결과 사용)")
            midPrevSig := ""
        } else {
            Tip("✍️ [F2] 제품 검색: " prodInfo.mid, 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo))
            ; 검색 전 제품(중) 목록 서명 기록 -> 검색 결과가 실제로 갱신된 뒤에만 행 선택 (이전 고객 검색 결과 오선택 방지)
            midPrevSig := midSigBefore

            if !SafeClick(inputX, inputY, 65, 120) ; 입력창 포커스 대기
                return

            Send("^a{Backspace}")
            Sleep(60)
            SendText(prodInfo.mid) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
            Sleep(60)
            Send("{Enter}")        ; 검색 실행
            Sleep(200)             ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지
        }

        ; ---------------------------------------------------------
        ; [7단계] 2번 영역: '제품명(중)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("📦 [F2] 제품(중) 선택", 0)
        midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 2500, midPrevSig, prodInfo.mid)
        if (!midItem) {
            Tip("⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2를 중단합니다. (검색어: " prodInfo.mid ")", 3500, "⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2 중단 (검색어: " ProductLogLabel(prodInfo) ")")
            return
        }
        newLast := { term: prodInfo.mid, sig: midItem.listSig }   ; 이번 검색어로 확정된 목록 기록 (다음 F2 재사용 판정)
        if (newLast.term != LastProdSearch.term || newLast.sig != LastProdSearch.sig)
            SaveLastSearch("Prod", newLast)                       ; 바뀐 경우에만 파일에 기록 (재시작 후에도 유지)
        LastProdSearch := newLast

        ; 이미 '선택됨' 상태인 중분류면 재클릭 생략 + 소분류 목록 갱신 확인 생략 (소분류 목록이 이미 해당 중분류 기준)
        ; 그 외에는 클릭 전 제품(소) 목록 서명 기록 -> 클릭한 중분류의 소분류 목록으로 갱신된 뒤에만 선택
        ;  - 같은 중분류를 다시 눌러 소분류가 똑같이 다시 그려진 경우: 클릭 후 그 중분류가 '선택됨'으로 확인되면 현재 목록 인정
        ;  (실측: 검색 도구 목록(slds-tree)은 선택 항목을 UIA 선택 상태 / aria-selected=true 로 정확히 노출)
        Log("UIA  제품(중) '" midItem.name "' 선택상태=" midItem.selected)
        if (midItem.selected == 1) {
            subPrevSig := ""   ; 이미 선택된 중분류 -> 소분류 목록이 이미 해당 기준이므로 사전 스캔 생략
        } else {
            subPrevSig := UIAHelper.TreeSignature(UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY))   ; 클릭 직전에만 기록
            SafeClick(midItem.cx, midItem.cy, 65, 200)
        }

        ; ---------------------------------------------------------
        ; [7단계] 3번 영역: '제품명(소)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 제품(소) 선택", 0)
        subItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, 2000, subPrevSig)
        if (!subItem && subPrevSig != "") {
            ; 소분류 목록이 그대로 -> 방금 클릭한 중분류가 '선택됨'으로 확인될 때만 현재 목록 인정 (클릭 미반영 시 이전 목록 오선택 방지)
            midNow := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY, prodInfo.midIndex)   ; 확인할 중분류 행만 선택 상태 계산
            if (midNow.Length >= prodInfo.midIndex && midNow[prodInfo.midIndex].name == midItem.name && midNow[prodInfo.midIndex].selected == 1) {
                subNow := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY)
                if (subNow.Length >= prodInfo.subIndex)
                    subItem := subNow[prodInfo.subIndex]
            }
        }
        if (!subItem) {
            Tip("⚠️ 제품(소) 목록에서 " prodInfo.subIndex "번째 항목을 찾지 못해 F2를 중단합니다.", 3500)
            return
        }
        SafeClick(subItem.cx, subItem.cy, 65, 220)

        ; [제품 선택 완료] 2부(증상 선택)로 넘기기 위한 컨텍스트 보관 (UIA 서랍 요소 좌표 포함)
        Step3Context := {
            chromeHwnd:  chromeHwnd,
            origX:       origX,
            origY:       origY,
            searchToolX: searchToolX,
            searchToolY: searchToolY,
            prodTabX:    prodTabX,
            prodTabY:    prodTabY,
            drawerLeftX: drawerLeftX,
            treeMinY:    treeMinY,
            sympTabX:    drawer.sympTab     ? drawer.sympTab.cx     : (prodTabX + 83),
            sympTabY:    drawer.sympTab     ? drawer.sympTab.cy     : prodTabY,
            searchBoxX:  drawer.searchInput ? drawer.searchInput.cx : inputX,
            searchBoxY:  drawer.searchInput ? drawer.searchInput.cy : inputY,
            saveBtnX:    drawer.saveBtn     ? drawer.saveBtn.cx     : (inputX + 720),
            saveBtnY:    drawer.saveBtn     ? drawer.saveBtn.cy     : inputY,
            minBtnX:     drawer.minBtn      ? drawer.minBtn.cx      : 0,
            minBtnY:     drawer.minBtn      ? drawer.minBtn.cy      : 0,
            prodInfo:    prodInfo
        }

        ; 마우스 원래 위치 복귀 (사용자가 자유롭게 메뉴 선택 가능)
        MouseMove(origX, origY, 0)

        ; [중간 안내 & 증상 선택 다크 팝업 표시]
        Tip("📋 [F2] 증상 선택 (F1 ~ F6)", 2000)
        ShowSymptomMenu(chromeHwnd)
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 증상 선택 대기 상태가 아니면(중단/실패) 마우스 복귀 & 클립보드 원본 복구
        ; ---------------------------------------------------------
        EndMacro()
        if (!PopupManager.IsActive("symptom")) {
            MouseMove(origX, origY, 0)
            RestoreStep3Clipboard()
            Step3Context := {}
        }
    }
}

; ==========================================================
; [2번 기능 - 2부] 증상 선택 후 AI추천 클릭 -> 증상검색 -> 소분류1번 -> 저장 -> 최소화
; ==========================================================
ProcessStep3_Part2_Symptom(symptomInfo) {
    global Step3Context, Step3ClipBak, CurrentContractNo, IsMacroRunning, LastSympSearch

    if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
        Tip("⚠️ 실행 컨텍스트가 만료되었습니다. F2를 다시 눌러주세요.", 2000)
        return
    }

    BeginMacro("F2 상담입력 2부")

    chromeHwnd := Step3Context.chromeHwnd
    origX      := Step3Context.origX
    origY      := Step3Context.origY
    prodTabX   := Step3Context.prodTabX
    prodTabY   := Step3Context.prodTabY
    prodInfo   := Step3Context.prodInfo

    ; 1) 크롬 창 다시 활성화 (실패 시 컨텍스트/클립보드 정리 후 종료)
    wasMin := false
    try wasMin := (WinGetMinMax("ahk_id " chromeHwnd) == -1)
    if !ActivateWin(chromeHwnd) {
        EndMacro()
        RestoreStep3Clipboard()
        Step3Context := {}
        Tip("⚠️ 크롬 창 재활성화에 실패했습니다. F2를 다시 눌러주세요.", 2000)
        return
    }
    ; [포커스 안정화] 활성화 후 '첫 클릭'까지 최소 120ms 보장 (그 사이 UIA 스캔은 포커스와 무관하므로 겹쳐서 진행)
    ;  - 최소화 복원 시에는 레이아웃 재계산 대비 기존처럼 바로 120ms 대기
    actTick := A_TickCount
    if (wasMin)
        Sleep(120)
    FocusSettle() => Sleep(Max(0, 120 - (A_TickCount - actTick)))

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [8단계] AI 추천 단추 + 검색 도구 서랍 좌표를 스캔 1회로 확인 (AI 추천 미발견 시 즉시 스킵)
        ;  - AI 추천은 상담 창 좌상단 기준 X +340~+960 / Y +140~+610 범위만 인정 (다른 패널의 'AI 추천' 단추 오클릭 방지)
        ;  - 증상 선택 대기(시간제한 없음) 중 스크롤/창 이동 대비 -> 새 좌표 우선, 미발견 항목만 1부 좌표 사용
        ;  - AI 추천을 누른 경우에만 레이아웃 변경 대비 서랍 재스캔 (누르지 않았으면 같은 스캔 결과 사용)
        ;  - 그 사이 서랍이 닫혔으면 다시 열고, 끝내 못 찾으면 엉뚱한 곳 클릭 없이 중단
        ; ---------------------------------------------------------
        aiRgn := { x1: rect[1] + 340, x2: rect[1] + 960, y1: rect[2] + 140, y2: rect[2] + 610 }
        drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)
        if (drawerNow.aiBtn) {
            Tip("💡 [F2] AI 추천 적용 중...", 0)
            FocusSettle()
            SafeClick(drawerNow.aiBtn.cx, drawerNow.aiBtn.cy, 65, 500) ; [여유 대기] AI 추천 클릭 및 로딩 대기 (500ms)
            drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
        }
        if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
            FocusSettle()
            SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 300)
            WaitUntil(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).sympTab, 1500, 50)   ; '증상검색' 탭이 보이는 즉시 진행
        }
        if (!drawerNow.sympTab) {
            Tip("⚠️ 검색 도구 서랍을 찾지 못해 F2 2부(증상 입력)를 중단합니다.", 3000)
            return
        }
        if (drawerNow.prodTab) {
            prodTabX := drawerNow.prodTab.cx
            prodTabY := drawerNow.prodTab.cy
        }

        ; ---------------------------------------------------------
        ; [9단계] '증상검색' 탭(SRH_Symp__item) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 증상검색 탭 선택", 0)
        FocusSettle()
        clickTick := A_TickCount
        SafeClick(drawerNow.sympTab.cx, drawerNow.sympTab.cy, 65, 120)

        ; 탭이 실제로 '증상검색'으로 전환된 뒤의 패널 좌표 사용 (전환 전 제품검색 패널을 착각해 이전 고객 증상을 고르는 사고 방지)
        if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick)) {
            Tip("⚠️ 검색 도구가 '증상검색' 탭으로 전환된 것을 확인하지 못해 저장 전에 중단합니다.", 3000)
            return
        }
        drawerNow := drawerTab

        ; ---------------------------------------------------------
        ; [10단계] 접수증상(소) 'Search' 입력창 클릭 -> 내용 삭제 -> 선택 키워드 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (1부 좌표로 클릭 후 ^a{Backspace}를 보내 상담 화면의 다른 칸을 지우는 사고 방지)
        ;  - 입력창에 이미 같은 키워드가 있고 결과 목록이 있으면 재검색 생략
        ; ---------------------------------------------------------
        if (!drawerNow.searchInput) {
            Tip("⚠️ 증상검색 'Search' 입력창을 찾지 못해 F2 2부(증상 입력)를 중단합니다.", 3000)
            return
        }
        symptomInputX := prodTabX + 40
        symptomInputY := prodTabY + 50
        drawerLeftX   := drawerNow.searchInput.x
        treeMinY      := drawerNow.searchInput.y + 25

        sympBefore := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY)
        sympSigBefore := UIAHelper.TreeSignature(sympBefore)
        ; 재검색 생략 조건: 입력창 키워드가 같고, 화면 목록이 '직전 F2에서 같은 키워드로 성공했던 목록'과 완전히 동일할 때만
        if (drawerNow.searchInput.value == symptomInfo.keyword && LastSympSearch.term == symptomInfo.keyword
            && LastSympSearch.sig == sympSigBefore && sympBefore.Length >= 1) {
            Tip("✍️ [F2] 증상 검색: " symptomInfo.name " (기존 검색 결과 사용)", 0)
            sympPrevSig := ""
        } else {
            Tip("✍️ [F2] 증상 검색: " symptomInfo.name, 0)
            ; 검색 전 증상(소) 목록 서명 기록 -> 이번 검색 결과로 갱신된 뒤에만 선택 (이전 고객 증상 결과 오선택 방지)
            sympPrevSig := sympSigBefore

            if !SafeClick(drawerNow.searchInput.cx, drawerNow.searchInput.cy, 65, 120) ; 입력창 포커스 대기
                return

            Send("^a{Backspace}")
            Sleep(60)
            SendText(symptomInfo.keyword) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
            Sleep(60)
            Send("{Enter}")                ; 검색 실행 (단 1회의 쿼리만 발생)
            Sleep(200)                     ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지
        }

        ; ---------------------------------------------------------
        ; [11단계] 소분류 1번 선택 (3번 영역 '콘솔 트리(50024)' 1번째 행 UIA 직접 선택 - 목록 갱신 확인 후)
        ;          미발견 시 저장(12단계) 전에 중단 -> 엉뚱한 증상으로 저장되는 사고 방지
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 소분류 선택", 0)
        sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 2500, sympPrevSig, symptomInfo.keyword)
        if (!sympItem) {
            Tip("⚠️ 증상 소분류 목록을 찾지 못해 저장 전에 중단합니다. (검색어: " symptomInfo.keyword ")", 3500)
            return
        }
        newLast := { term: symptomInfo.keyword, sig: sympItem.listSig }   ; 이번 키워드로 확정된 목록 기록
        if (newLast.term != LastSympSearch.term || newLast.sig != LastSympSearch.sig)
            SaveLastSearch("Symp", newLast)                               ; 바뀐 경우에만 파일에 기록 (재시작 후에도 유지)
        LastSympSearch := newLast
        SafeClick(sympItem.cx, sympItem.cy, 65, 250)

        ; ---------------------------------------------------------
        ; [12단계] 상담 내용 [저장] 버튼(slds-button_brand) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("💾 [F2] 상담 내용 저장 중...", 0)
        saveX := drawerNow.saveBtn ? drawerNow.saveBtn.cx : Step3Context.saveBtnX
        saveY := drawerNow.saveBtn ? drawerNow.saveBtn.cy : Step3Context.saveBtnY
        SafeClick(saveX, saveY, 65, 550)

        ; ---------------------------------------------------------
        ; [13단계] 검색 도구 팝업창 [최소화] 버튼(minButton) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("🔽 [F2] 검색 도구 최소화...", 0)
        if (drawerNow.minBtn)
            SafeClick(drawerNow.minBtn.cx, drawerNow.minBtn.cy, 65, 200)
        else if (Step3Context.minBtnX)
            SafeClick(Step3Context.minBtnX, Step3Context.minBtnY, 65, 200)
        else if (drawerNow.utilityBtn)
            SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 200)
        else if (Step3Context.searchToolX)
            SafeClick(Step3Context.searchToolX, Step3Context.searchToolY, 65, 200)
        else
            SafeClick(symptomInputX + 675, symptomInputY - 100, 65, 200)   ; (최소화 클릭 뒤 200ms 안착 대기 포함 - 이후에는 클릭/입력 없음)

        Tip("🎉 [F2 완료] " prodInfo.mid " / " symptomInfo.name " 저장 완료!`n⏳ 상담 결과 추천 모달 대기 중...", 2500, "🎉 [F2 완료] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 완료")
        StartRecommendWatcher()
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 원래 마우스 위치로 0ms 복귀 & 이전 클립보드 원본 완전 복구
        ; ---------------------------------------------------------
        EndMacro()
        MouseMove(origX, origY, 0)
        RestoreStep3Clipboard()
        Step3Context := {}
    }
}

; ==========================================================
; [상담 결과 추천 모달 감시 및 처리 엔진 (순수 UIA)]
;  - 1단계: F2(Alt+1) 완료 후 백그라운드에서 UIA로 '상담 결과 추천' 모달('처리내용' slds-textarea) 자동 감지
;  - 2단계: 모달 감지 시 키보드 F1 ~ F4 선택 팝업 표시 (크롬 포커스 비간섭)
;  - 3단계: [F1 ~ F3] 선택 시 해당 행 체크박스(divTableTRColForGeneralD-No) 클릭 / [F4] 선택안함
;  - 4단계: '유/무상' 라디오 그룹 내 '무상' 라디오 버튼 클릭
;  - 5단계: '처리내용' 텍스트 영역 클릭하여 포커스 진입
;  - 6단계: 이력셋 선택 메뉴(F4) 자동 실행
; ==========================================================
StartRecommendWatcher() {
    global RecommendWatchStartTick
    RecommendWatchStartTick := A_TickCount
    SetTimer(WatchRecommendModal, 350)
}

StopRecommendWatcher() {
    SetTimer(WatchRecommendModal, 0)
}

WatchRecommendModal() {
    global TargetChromeHwnd, IsMacroRunning, RecommendWatchStartTick

    ; 최대 120초 감시 후 자동 종료 (전체 트리 스캔 무한 반복으로 인한 크롬 부하 방지 / 이후에는 F2로 수동 호출)
    if ((A_TickCount - RecommendWatchStartTick) > 120000) {
        StopRecommendWatcher()
        return
    }

    if (IsMacroRunning || PopupManager.IsActive("recommend"))
        return

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_exe chrome.exe")
    if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
        return

    if UIAHelper.IsRecommendModalOpen(chromeHwnd) {   ; 열림 여부만 보는 가벼운 스캔 (편집칸만)
        StopRecommendWatcher()
        ShowRecommendMenu()
    }
}

ShowRecommendMenu() {
    global TargetChromeHwnd

    ; F2 수동 호출로 메뉴를 띄운 경우에도 감시 중지 (감시가 계속 돌면 추천 선택 후 열린 이력셋 팝업을
    ;  추천 메뉴로 다시 덮어써, F1 입력 시 체크박스를 다시 클릭하는 오입력이 생길 수 있음)
    StopRecommendWatcher()

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("A")

    width := 380
    posOpt := "Center"
    if (chromeHwnd && WinExist("ahk_id " chromeHwnd)) {
        rect := GetWinRect(chromeHwnd)
        wX := (rect[1] >= -10 && rect[1] < 0) ? 0 : rect[1]
        wY := (rect[2] >= -10 && rect[2] < 0) ? 0 : rect[2]
        winW := rect[3] - rect[1]
        posOpt := "x" (wX + (winW - width) // 2) " y" (wY + 45)
    }

    PopupManager.Show({
        id: "recommend",
        title: "상담 결과 추천",
        header: "=== 📋 상담 결과 추천 선택 ===",
        width: width,
        posOpt: posOpt,
        footer: "[F1 ~ F4] 선택   |   [Esc] 취소",
        onCancel: (*) => Tip("❌ 추천 선택 취소됨", 1000),
        rows: [
            { key: "F1", text: "[F1]  1번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(1) },
            { key: "F2", text: "[F2]  2번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(2) },
            { key: "F3", text: "[F3]  3번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(3) },
            { key: "F4", text: "[F4]  선택안함 (무상 ➔ 처리내용 직행)", fontOpt: "s10 bold", color: "FFD54F", stepY: 32, action: (*) => ProcessRecommendSelect(4) },
            { text: "선택 시: (유형체크) ➔ 무상선택 ➔ 처리내용 포커스 ➔ 이력셋(F4) 실행", fontOpt: "s9 norm", color: "81C784", align: "Center", stepY: 22 }
        ]
    })
}

ProcessRecommendSelect(choice) {
    global TargetChromeHwnd, IsMacroRunning
    PopupManager.Close()

    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd) {
        Tip("⚠️ 세일즈포스 창을 찾을 수 없습니다.", 2000)
        return
    }

    if (!ActivateWin(chromeHwnd, 2)) {
        Tip("⚠️ 세일즈포스 창 활성화에 실패했습니다.", 2000)
        return
    }

    ; [순수 UIA 스캔] 체크박스 열(divTableTRColForGeneralD-No), '유/무상' 라디오 그룹, '처리내용' slds-textarea
    modal := UIAHelper.ScanRecommendModal(chromeHwnd)
    if (!modal.bodyEdit && !modal.radioGroup) {
        Tip("⚠️ 상담 결과 추천 모달 요소를 찾을 수 없습니다.", 2000)
        return
    }

    ; 1) 추천 상담유형 체크박스 (UIA 행 셀 중심: 681, 409)
    cbX := 0, cbY := 0
    if (choice >= 1 && choice <= 3) {
        if (modal.rowCells.Length >= choice) {
            cbX := modal.rowCells[choice].cx
            cbY := modal.rowCells[choice].cy
        } else if (modal.rowCells.Length >= 1) {
            cbX := modal.rowCells[1].cx
            cbY := modal.rowCells[1].cy + (choice - 1) * 41
        }
    }

    ; 2) '무상' 라디오 선택 (모달 '유/무상' 그룹 안의 요소만 사용)
    ;    1순위: 실제 크기로 보이는 '무상' 라디오 단추 / 2순위: '무상' 라벨 텍스트 (SLDS는 실제 라디오 input을 1x1로 숨기므로 라벨 클릭이 확실)
    ;    3순위: '유/무상' 라디오그룹 X+145, cy=686
    if (modal.freeRadio && modal.freeRadio.w >= 8 && modal.freeRadio.h >= 8) {
        muX := modal.freeRadio.cx
        muY := modal.freeRadio.cy
    } else if (modal.freeLabel) {
        muX := modal.freeLabel.cx
        muY := modal.freeLabel.cy
    } else if (modal.radioGroup) {
        muX := modal.radioGroup.x + 145
        muY := modal.radioGroup.cy
    } else {
        muX := 0, muY := 0
    }

    ; 3) '처리내용' 텍스트 영역 (UIA '처리내용' slds-textarea X+80=788, cy=644)
    bodyX := modal.bodyEdit ? (modal.bodyEdit.x + 80) : 0
    bodyY := modal.bodyEdit ? modal.bodyEdit.cy       : 0

    needFreeCheck := false
    BeginMacro("상담결과 추천 선택")
    try {
        if (cbX != 0 && cbY != 0) {
            Tip("📌 [상담결과] " choice "번 상담유형 선택 중...", 0)
            SafeClick(cbX, cbY, 85, 120)
        }

        if (muX != 0 && muY != 0) {
            Tip("📌 [상담결과] '무상' 선택 중...", 0)
            SafeClick(muX, muY, 85, 120)
            ; 선택 결과 재확인은 안내용이라 이력셋 팝업을 먼저 띄운 뒤 수행 (라디오 선택 상태를 읽을 수 있을 때만)
            needFreeCheck := (modal.freeRadio ? true : false)
        }

        if (bodyX != 0 && bodyY != 0) {
            Tip("✍️ [상담결과] '처리내용' 포커스 ➔ 이력셋(F4) 실행...", 0)
            SafeClick(bodyX, bodyY, 85, 150)
        }

        ToolTip()
    } finally {
        EndMacro()
    }

    ; 4) 처리내용에 이력셋 팝업 메뉴 즉시 실행
    ShowHistoryMenu()
    ; '무상' 재확인은 별도 스레드에서 (이 핫키 스레드가 스캔 동안 붙잡혀 있으면 이력셋 팝업의 F키 입력이 버려짐)
    if (needFreeCheck)
        SetTimer(CheckFreeRadioAfterPopup.Bind(chromeHwnd), -1)
}

; '무상' 라디오 선택 재확인 (안내용, 읽기 전용) - 0 = 미선택이 확실할 때만 안내
CheckFreeRadioAfterPopup(chromeHwnd) {
    global IsMacroRunning
    if (IsMacroRunning)   ; 이미 이력셋 붙여넣기 등이 진행 중이면 생략
        return
    check := UIAHelper.ScanRecommendModal(chromeHwnd)
    if (check.freeRadio && check.freeRadio.selected == 0)
        Tip("⚠️ '무상' 선택이 확인되지 않았습니다. 상담 결과 추천 창에서 직접 확인해주세요.", 3500)
}

; ==========================================================
; [검색 도구 탭 전환 대기] tabKey: "prodTab"(제품검색) / "sympTab"(증상검색)
;  - 탭 선택 상태를 읽을 수 있으면 그 탭이 '선택됨(1)'이 될 때까지 대기
;  - 선택 상태를 읽을 수 없으면(-1) 클릭 후 최소 350ms(기존 고정 대기)가 지난 뒤의 새 스캔을 사용
;  - 반환: 전환이 확인된 서랍 스캔 결과 / 선택 상태를 읽을 수 있는데 끝내 선택되지 않으면 0 (호출부에서 중단)
; ==========================================================
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 1500) {
    last := 0
    IsSwitched() {
        last := UIAHelper.ScanSearchToolDrawer(chromeHwnd, tabKey)   ; 확인 대상 탭의 선택 상태와 입력값만 추가로 읽음
        tab := last.%tabKey%
        if (!tab || !last.searchInput)
            return 0
        if (tab.selected == 1)
            return last
        if (tab.selected == -1 && (A_TickCount - clickTick) >= 350)
            return last
        return 0
    }
    if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
        Log("UIA  검색 도구 탭 전환 확인: " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
        return r
    }
    ; 시간 초과: 선택 상태를 판정할 수 없는 탭이었다면 마지막 스캔 사용(기존 동작), 선택 안 됨이 확실하면 실패
    if (last && last.%tabKey% && last.%tabKey%.selected == -1 && last.searchInput)
        return last
    Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
    return 0
}

; ##########################################################
; ## [파트 8] F3 흐름: 발송업무 제목/내용 자동 입력
; ##########################################################

; ==========================================================
; [3번 기능 (F3)] 발송업무 팝업 ([F1] 미포함 / [F2] 납부방법 변경 포함 / [F3]·[F4] 같은 순서 + 변수삭제) -> 제목/내용 자동 입력 (순수 UIA)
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

    LoadSendMessageTemplate()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)
    finalContentText := BuildSendContentText(includePaymentChange)

    ; [🚨 치명적 결함 방어] 세일즈포스 전담 상담 창 필수 활성화 (타 문서 데이터 파괴 방지)
    targetHwnd := GetTargetChromeHwnd()
    wasMin := false
    try wasMin := (targetHwnd && WinGetMinMax("ahk_id " targetHwnd) == -1)
    if (!targetHwnd || !ActivateWin(targetHwnd)) {
        Tip("⚠️ 세일즈포스 상담 창을 찾을 수 없습니다. (F6 또는 Alt+Q로 먼저 고정해주세요)", 2500)
        return
    }
    ; [포커스 안정화] 활성화 후 '첫 클릭'까지 최소 80ms 보장 (그 사이 UIA 스캔은 포커스와 무관하므로 겹쳐서 진행)
    ;  - 최소화 복원 시에는 기존처럼 바로 80ms 대기
    actTick := A_TickCount
    if (wasMin)
        Sleep(80)
    FocusSettle() => Sleep(Max(0, 80 - (A_TickCount - actTick)))

    BeginMacro("F3 발송업무")
    StopRecommendWatcher()   ; 발송업무 단계 -> 상담 결과 추천 창 감시 중지 (필요하면 F2로 추천 메뉴 수동 호출)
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
            FocusSettle()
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
        FocusSettle()
        if !SafeClick(titleBoxX, titleBoxY, 50, 100)   ; 클릭이 거부되면(중지 등) 뒤따르는 ^a{Backspace} 입력도 보내지 않음
            return

        Send("^a{Backspace}")
        Sleep(50)
        SendText(SendTitleText) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(100)

        ; ---------------------------------------------------------
        ; [2단계] 내용 입력칸 포커스 진입 (UIA '내용' slds-textarea 직접 클릭 1순위 + Tab 2순위) & 내용 전문 입력
        ;  - 내용 문구는 클릭 전에 클립보드에 먼저 넣어 두어, 클립보드 안착 대기(80ms)를 클릭·지우기 시간과 겹침
        ;    (클릭·Tab·^a{Backspace}는 클립보드를 읽지 않음 / ^v까지 최소 80ms는 그대로 보장)
        ; ---------------------------------------------------------
        A_Clipboard := ""
        A_Clipboard := finalContentText
        ClipWait(1.0)
        clipTick := A_TickCount

        if (bodyBoxX != 0 && bodyBoxY >= startY) {
            if !SafeClick(bodyBoxX, bodyBoxY, 50, 100)
                return
        } else {
            Send("{Tab}")
            Sleep(100) ; 내용 입력칸 포커스 안착 대기
        }

        Send("^a{Backspace}")
        Sleep(60)

        Sleep(Max(0, 80 - (A_TickCount - clipTick)))  ; 클립보드 시스템 체인 안착 대기 (주입 후 최소 80ms)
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

#Requires AutoHotkey v2.0
#SingleInstance Force

; FeiYue 공식 FindText v10.2 라이브러리 로드
#Include FindText.ahk

; ==========================================================
; [기본 환경 및 마우스/키보드 훅 최적화 설정]
; ==========================================================
#UseHook true                ; 모든 핫키에 저수준 키보드 훅(WH_KEYBOARD_LL) 강제 적용 (기본 F1~F12 기능 원천 차단)
A_MenuMaskKey := "vkE8"      ; Alt/Win 핫키 및 창 전환 시 상단 메뉴바(Alt 모드) 활성화 원천 차단
ListLines(false)             ; 실행 로그 기록 중단 (인터프리터 오버헤드 제거)
KeyHistory(0)                ; 키 히스토리 버퍼 해제
ProcessSetPriority("Normal") ; 크롬 렌더러와 CPU 경쟁 방지 (크롬 프리징/먹통 해결)
SetTitleMatchMode(2)
CoordMode("Mouse", "Screen")
CoordMode("Pixel", "Screen")
SendMode("Event")            ; SendInput 실행 중 키보드 훅이 일시 해제되어 F1(도움말)/F5(새로고침)가 새어나가는 현상 원천 차단
SetKeyDelay(-1, -1)          ; Event 모드에서도 0ms 딜레이로 초고속 키 전송 유지
SetDefaultMouseSpeed(0)      ; 마우스 순간이동 (딜레이 0ms)
SetControlDelay(10)          ; 크롬 프로세스 메시지 펌프 데드락 방지 (10ms 안정 딜레이)
SetWinDelay(10)              ; WinActivate 창 전환 메시지 안정화 대기

; ==========================================================
; [전역 에러 트랩 안전장치]
; 예외 발생 시 마우스 제어권 즉시 복구 및 진행 툴팁 정리
; ==========================================================
OnError(HandleGlobalError)
HandleGlobalError(thrown, mode) {
    try BlockInput("MouseMoveOff")
    ToolTip()
    return false
}

; ==========================================================
; [전역 변수 - 최상단 일괄 선언 (슈퍼글로벌)]
; ==========================================================
; 외부 데이터 파일 경로 (Rule 6: 데이터와 로직의 철저한 분리)
global WorkFilePath         := A_Desktop "\업무.txt"
global ProductMapFile       := A_ScriptDir "\제품매핑.txt"
global HistoryTemplateFile  := A_ScriptDir "\이력셋.txt"
global SymptomListFile      := A_ScriptDir "\증상목록.txt"
global SendMessageFile      := A_ScriptDir "\발송문구.txt"
global HudIniFile           := A_ScriptDir "\hud_config.ini"

; [업무.txt 전용 메모장 창 식별자] 확장자 숨김("업무 - 메모장") 및 표시("업무.txt - 메모장") 모두 매칭
SplitPath(WorkFilePath, &WorkFileName, , , &WorkFileNameNoExt)
global WorkNotepadWin       := WorkFileNameNoExt " ahk_exe notepad.exe"

; [계약번호 유효성 패턴] 7~10자리 숫자 + 0으로 시작 불가 (국내 전화번호는 항상 0으로 시작하므로 원천 배제)
;  -> 계약번호가 항상 8자리라면 "^[1-9]\d{7}$" 로 더 엄격하게 조정 가능
global ContractNoPattern    := "^[1-9]\d{6,9}$"
global DummyContractNo      := "12345678"

; 외부 파일 캐시 (파일 수정시각 비교 -> 변경된 경우에만 재파싱)
global ProductMap           := Map()
global ProductMapStamp      := ""
global HistoryTemplates     := Map()
global HistoryTemplateStamp := ""
global SymptomListStamp     := ""
global SendMessageStamp     := ""

; 메뉴 상태 (단일 활성 팝업 보장 체계)
global IsMenuOpen             := false
global MenuGui                := ""
global PrevHwnd               := 0
global VarPrevHwnd            := 0
global DynamicVarKeys         := Map()

global IsSymptomMenuOpen      := false
global SymptomMenuGui         := ""
global Step3Context           := {}

global IsResetConfirmMenuOpen := false
global ResetConfirmMenuGui    := ""

global IsSendOptionMenuOpen   := false
global SendOptionMenuGui      := ""

global IsRecommendMenuOpen    := false
global RecommendMenuGui       := ""
global RecommendOwnerHwnd     := 0
global RecommendModalAncX     := 0
global RecommendModalAncY     := 0

; [WH_KEYBOARD_LL 초고속 평가용 단일 플래그]
global IsAnyPopupOpen         := false

; [팝업 소유 창]
global SymptomOwnerHwnd       := 0
global ResetOwnerHwnd         := 0

; [상담 세션 전역 변수]
global CurrentCustomerName  := ""  ; 고객명
global CurrentPhoneNumber   := ""  ; 인입번호
global CurrentArsType       := ""  ; ARS 구분
global CurrentContractNo    := ""  ; 계약번호
global CurrentProductGroup  := ""  ; 제품군

; 클립보드 원본 백업 (F2 1부 -> 2부 구간 유지 및 F3 무손실 복원용)
global Step3ClipBak         := ""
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

; F6 창 등록 팝업 상태
global IsWinLockMenuOpen    := false
global WinLockMenuGui       := ""
global WinLockTargetHwnd    := 0

; F1 콜 대기 -> 통화중(5.png) 감시 상태
global IsWaitingCall        := false
global WaitCallStartTick    := 0

; 매크로 동작 실행 상태 플래그 (Esc 비상 중지용)
global IsMacroRunning       := false

; FindText 앵커 좌표 캐시 (직전 성공 좌표 주변 소범위 재탐색용)
global AnchorCache          := Map()

; 증상 매핑 목록 (외부 '증상목록.txt'와 실시간 동기화, 기본 6종 fallback)
global SymptomList := [
    { name: "계약 관련",      keyword: "계약 관련" },
    { name: "결제 방법",      keyword: "결제 방법" },
    { name: "케어십 해지",    keyword: "케어십 해지" },
    { name: "계약 해지/반환", keyword: "계약 해지/반환" },
    { name: "명의 변경/상이", keyword: "명의 변경" },
    { name: "유지 관리",      keyword: "유지 관리" }
]

; [F3 발송업무 자동 입력 제목 & 본문 (외부 '발송문구.txt'와 실시간 동기화)]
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

; --- [1.png, 2.png 무손실 원본 추출 FindText 패턴 DB] ---
; 1) '구독여부' 4글자 무손실 패턴
global FT_구독여부 := "|<구독여부>*180$41.0000101zX07W841409wTs6DwVMUEA312Fzzxzu4U06006T00A3z7W1UM020430k040861U080EAE"

; 2) '구독계약번호' 6글자 무손실 패턴
global FT_구독계약번호 := "|<구독계약번호>*180$64.00005060411z60DISMWEA04E05H5m9000lzUx8KDw7U30k2InQWEVjyzw9EtXt226001R0004CkM7y8ITs0E41U081E1V00E600U50640TwM02040MTs08"

; 2-1) 구독여부 + 구독계약번호 통합 앵커 (1회 스캔으로 둘 중 먼저 발견되는 라벨 사용)
global FT_구독앵커 := FT_구독여부 "|" FT_구독계약번호

; 3) 하단 유틸리티 바 '검색 도구' 전용 무손실 패턴 DB (글자 우선 + 통합 백업)
global FT_검색도구_글자 := "|<검색도구_글자>*140$51.020200001wEEE7y7y0W220U00EDklk4002126+0U00EkF8E400282020zlzsTU00000U627y00040UE0E0k0U42021zs40zk0E000U000000004"
global FT_검색도구_통합 := "|<검색도구>*140$71.DU000U0U0000lU07l110TsTv0U00W220U00I1U03wAQ1000c30048Mc2001E600kF8E4002k8020U0UDwTyUk01y0000020zk0627y00040Nk084040A0801k0E8087zUE01U0zk0E000U"
global FT_검색도구      := FT_검색도구_글자 "|" FT_검색도구_통합

; 4) 상단 'AI 추천' 버튼 전용 순수 무손실 패턴 DB (외부 텍스트 일체 배제)
global FT_AI추천_글자 := "|<AI추천_글자>*150$37.00080VU00A0En30ztzNlU304Bsk3s7SqM7D3nnA21bRsa3zu0s"
global FT_AI추천_버튼 := "|<AI추천_버튼>*140$71.000000000000DzzzzzzzzzzVzzzzzzzzzzz3zzzzzzzzzzyDzzzzzzzzzzwTzzzzzzzzzzszzzzzzzzzzzlzzzzzzzzzzzXzzzzzzzzzzz7zzzzzzzzzzyDzzzzzzzzzzwTzzzzzDywzzszzzzzk1U9zzlzzySTU30HzzXzzwQzszW7zz7zzktzUz4DzyDzzYns8Q6TzwTzyNbtwl4zzszzwnDU0b9zzlzzs2T01nnzzXzzbYztzbzzz7zzD1znz0DzyDzzzzzby0TzwE"
global FT_AI추천      := FT_AI추천_글자 "|" FT_AI추천_버튼

; 5) '발송업무' 탭 전용 무손실 패턴 DB (일반/선택 상태 통합 DB)
global FT_발송업무_일반 := "|<발송업무_일반>*180$53.Tl070El10lXUn1Uy21V473l1A43680k368DnwE1U3sE0001zz00U07z000417y020z0820ATw33UTw0Ek0A10k80V00M610E13zkTs3zU2U"
global FT_발송업무_선택 := "|<발송업무_선택>*180$53.MnU60D3Vylb0C0zb7xzD0w3bCC3yT7y77wQ6AsyDCDszjtkn6DtlzTnVzwDXU03yDzw0200zy7zkMCTsTw3w0zwzs"
global FT_발송업무      := FT_발송업무_일반 "|" FT_발송업무_선택

; 6) '* 제목' 라벨 전용 무손실 패턴 DB (1.png 실무 화면 기반 정밀 추출)
;    - 워터마크 투과율 변화 및 글자/별표 상태 대응 (180 / 170 듀얼 임계값 복합 구성)
global FT_제목_별표180 := "|<제목_별표180>*180$28.006000xNlj1Za2M6KTsETsA01ZUs06K000bMzU05U600K0800M0c"
global FT_제목_별표170 := "|<제목_별표170>*170$28.004000xFVj1Z42M4ITs0TE401Z0k02I000bEzU050600I0800E0c"
global FT_제목_글자180 := "|<제목_글자180>*180$21.0A03pb6AgkFZbyDw61ZUsAg02RXy0g0k5U20A0I"
global FT_제목_글자170 := "|<제목_글자170>*170$21.0803p66AcUF57yDc21Z0k4c02R3y0c0k502080I"
global FT_제목         := FT_제목_별표180 "|" FT_제목_별표170 "|" FT_제목_글자180 "|" FT_제목_글자170

; 7) '상담 결과 추천' 모달 창 전용 무손실 패턴 DB (3.png 원본 추출)
global FT_상담결과추천 := "|<상담결과추천>*150$119.00E00E000800E008000821U00U0Tkk00U00E030MA31zV01zVUzl000U060kM6302003z3zm01zz3zlUkA604006601Y00200M31UTA0D00MA02800C00k67UwM0E01kM04E00y01XwBVUk0U07Dk08U03a03UMlX1zt01s1UAFs0w7UBUr1a1y203030MX01U30lVU0A00400000l4000071X00000003zw1U80Dzy0063z07zk000M30E0zzy00AC30A0U000lzyU00E060Mk30M100TzVs1000U0A01U60k200k000200100M01UA1U401U000400200k01zk3zs03zy00800401zy0M0000000000E0080001"
global FT_상담유형추천 := "|<상담유형추천>*150$95.000000402000U00E00000A8T43w11U0U00000MEU88ATn0Ts00000kV0Ek86C02000001Vm0VUEmA0CE0U004W411z16M0qk3000NYDm002DkC2kA0000804003lU00kk00060Tszy000zsn0001nUUE8k7w020w0002110UFUMA040k00062210X0kE08000007s7y160z00F"
global FT_추천모달앵커 := FT_상담결과추천 "|" FT_상담유형추천

; 8) '무상' 라디오 버튼 전용 무손실 패턴 DB (3.png 원본 추출)
global FT_무상_라디오 := "|<무상_라디오>*160$46.0000000000000000000000000000000f000000210000000000000000000010080fY240000wg8g010210xM040c47400g000Cg01000410000v/0000w020vM000081100000w44"
global FT_무상_글자   := "|<무상_글자>*160$25.000000000000w/M8gg8488427623y002p0020x/Y0010fU0w440g220"
global FT_무상        := FT_무상_라디오 "|" FT_무상_글자

; 9) 소프트폰 창(1501x222) 전용 정밀 픽셀 기준 DB (4.png 콜대기전 / 5.png 통화중 원본 분석)
;    - 체크박스(777, 138): 미체크(#FFFFFF 흰색) / 체크완료(#84BDEA 하늘색)
;    - 콜대기 버튼(1206, 138): #0176D3 (세일즈포스 블루)
;    - 통화중 감지: 상태 뱃지(260~300, 130~146) 및 버튼(1180~1240, 125~145)의 버건디 레드(#BA0517) 픽셀 검출

; ==========================================================
; [스크립트 시작 초기화]
; ==========================================================
LoadProductMap()
LoadHistoryTemplates()
LoadSymptomList()
LoadSendMessageTemplate()
wasStopped := LoadSessionState()
CreateHudGui()
if (wasStopped)
    Tip("🛑 [비상 중지] 매크로가 즉시 중단되었습니다!", 2000)
else if (A_ScreenDPI != 96)
    ; FindText 비트맵 DB와 상대좌표는 1920x1080 / 배율 100%(96 DPI) 기준 -> 배율이 다르면 앵커 미발견 위험
    Tip("⚠️ 디스플레이 배율이 100%가 아닙니다 (현재 " Round(A_ScreenDPI / 96 * 100) "%).`n자동화 앵커 인식이 실패할 수 있으니 배율 100%로 설정해주세요.", 5000)
else
    Tip("✅ 자동화 가동 준비 완료 (F1:인입추출, F2:상담입력, F3:발송업무, F4:이력셋/변수, F6:창등록(메인/소프트폰), F7:HUD, F8:일시정지, F12:새로고침)", 3000)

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
    global IsWinLockMenuOpen, WinLockMenuGui
    if (IsWinLockMenuOpen && WinLockMenuGui != "") {
        CloseWinLockMenu()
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
    global IsWinLockMenuOpen, WinLockMenuGui, WinLockTargetHwnd
    global TargetChromeHwnd, SoftphoneChromeHwnd

    CloseAllPopups("winlock")
    WinLockTargetHwnd := hwnd
    IsWinLockMenuOpen := true
    SyncPopupState()

    title := ""
    try title := WinGetTitle("ahk_id " hwnd)
    shortTitle := (StrLen(title) > 34) ? SubStr(title, 1, 34) "…" : title

    mainState := !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? "미등록" : (TargetChromeHwnd == hwnd) ? "현재 창" : "등록됨"
    softState := !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? "미등록" : (SoftphoneChromeHwnd == hwnd) ? "현재 창" : "등록됨"

    WinLockMenuGui := CreateDarkGui("크롬 창 등록", "=== 📌 크롬 창 등록 ===", 380, true)
    WinLockMenuGui.SetFont("s9 cAAAAAA", "Malgun Gothic")
    WinLockMenuGui.Add("Text", "x20 y42 w340", "대상: " shortTitle)
    WinLockMenuGui.SetFont("s10 norm cWhite", "Malgun Gothic")
    WinLockMenuGui.Add("Text", "x20 y68 c81C784", "[F1]  📌 메인 상담창으로 등록  (" mainState ")")
    WinLockMenuGui.Add("Text", "x20 y98 c4FC3F7", "[F2]  📞 소프트폰 창으로 등록  (" softState ")")

    ShowDarkGui(WinLockMenuGui, 380, 130, "[F1 / F2] 선택   |   [Esc] 닫기", true)
}

CloseWinLockMenu() {
    global IsWinLockMenuOpen, WinLockMenuGui, WinLockTargetHwnd
    WinLockTargetHwnd := 0
    IsWinLockMenuOpen := false
    SyncPopupState()
    if (WinLockMenuGui != "") {
        WinLockMenuGui.Destroy()
        WinLockMenuGui := ""
    }
}

; kind: "main" = 메인 상담창 / "softphone" = 소프트폰 창
RegisterLockedWindow(kind) {
    global WinLockTargetHwnd, TargetChromeHwnd, SoftphoneChromeHwnd, AnchorCache
    hwnd := WinLockTargetHwnd
    CloseWinLockMenu()
    if (!hwnd || !WinExist("ahk_id " hwnd)) {
        Tip("⚠️ 등록할 창을 찾을 수 없습니다. 다시 시도해주세요.", 2000)
        return
    }
    if (kind == "main") {
        TargetChromeHwnd := hwnd
        if (SoftphoneChromeHwnd == hwnd)   ; 같은 창을 두 역할로 중복 등록 방지
            SoftphoneChromeHwnd := 0
        AnchorCache.Clear()   ; 전담 창이 바뀌면 앵커 좌표 캐시 무효화
        SaveSessionState()
        Tip("📌 [메인 상담창 등록 완료] F1~F4 상담 작업이 이 창에서 실행됩니다.", 2000)
    } else {
        SoftphoneChromeHwnd := hwnd
        if (TargetChromeHwnd == hwnd)
            TargetChromeHwnd := 0
        if AnchorCache.Has("업무예약")
            AnchorCache.Delete("업무예약")
        SaveSessionState()
        Tip("📞 [소프트폰 창 등록 완료] F1 실행 시 업무예약 체크 & 콜대기가 이 창에서 진행됩니다.", 2500)
    }
}


; [매크로 실행 중 기존 F1~F12 기능(F1 도움말, F3 검색, F5 새로고침, F10 메뉴, F11 전체화면, F12 개발자도구) 100% 원천 차단]
; Send("^c") 등 가상 Ctrl/Alt/Shift 조작 중에 F키 연타/키업이 겹쳐도 와일드카드(*)로 전부 흡수
#HotIf IsMacroRunning
*F1::
*F2::
*F3::
*F4::
*F6::
*F7::
*F8::
*F9::
*F10::
*F11::
*F1 up::
*F2 up::
*F3 up::
*F4 up::
*F6 up::
*F7 up::
*F8 up::
*F9 up::
*F10 up::
*F11 up::
*F12 up:: return
#HotIf

$F1:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F1")
    else
        ProcessFirstChromeData()
}
$F2:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F2")
    else
        ProcessStep3_Salesforce()
}
$F3:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F3")
    else
        ProcessStep4_SendMessage()
}
$F4:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F4")
    else
        ShowHistoryMenu()
}
$F6:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F6")
    else
        LockTargetChrome()
}
$F7:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F7")
    else
        ToggleHud()
}
$F9:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F9")
}
$F10:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F10")
}
$F11:: {
    if IsPopupHotKeyAllowed()
        RoutePopupKey("F11")
}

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
    IsMacroRunning := false
    Step3Context := {}
    StopRecommendWatcher()
    CloseRecommendMenu()
    CloseSymptomMenu()
    CloseHistoryMenu()
    CloseVariableMenu()
    CloseResetConfirmMenu()
    CloseSendOptionMenu()
    CloseWinLockMenu()
    StopSoftphoneCallWatcher()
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
    global IsMacroRunning, IsWaitingCall
    if (IsMacroRunning) {
        EmergencyStopMacro()
    } else if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        Tip("❌ [F1] 통화 연결 대기가 취소되었습니다.", 1500)
    }
}

$F8:: {
    if (!A_IsSuspended && IsPopupHotKeyAllowed()) {
        RoutePopupKey("F8")
        return
    }
    Suspend(-1)
    if (A_IsSuspended)
        Tip("⏸️ [자동화 일시정지] 단축키가 잠시 중단되었습니다.`n(다시 켜려면 F8을 누르세요)", 2500)
    else
        Tip("▶️ [자동화 가동] 단축키가 다시 정상 작동합니다!", 2000)
}

$F12:: {
    Tip("🔄 스크립트 새로고침", 800)
    Reload()
}
#SuspendExempt false

; ==========================================================
; [공통 유틸리티 헬퍼]
; ==========================================================

; 툴팁 표시 (단일 타이머 재사용 -> 타이머 누적 방지)
; ms = 0 이면 자동 숨김 없이 계속 표시 (진행 상황 안내용)
; -> 이전에 예약된 숨김 타이머를 반드시 취소해 진행 툴팁이 도중에 사라지지 않도록 함
Tip(msg, ms := 2000) {
    ToolTip(msg)
    SetTimer(HideTip, (ms > 0) ? -ms : 0)
}
HideTip() => ToolTip()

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
RestoreStep3Clipboard() {
    global Step3ClipBak
    if (Step3ClipBak != "")
        SafeRestoreClipboard("", Step3ClipBak)
    Step3ClipBak := ""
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
    global WorkNotepadWin
    if (hwnd := WinExist(WorkNotepadWin))
        return hwnd
    for hwnd in WinGetList("ahk_exe notepad.exe") {
        try {
            t := WinGetTitle("ahk_id " hwnd)
            if !(InStr(t, "이력셋") || InStr(t, "제품매핑") || InStr(t, "증상목록") || InStr(t, "발송문구") || InStr(t, "salesforce_auto"))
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
    if (WinGetMinMax("ahk_id " hwnd) == -1)
        WinRestore("ahk_id " hwnd)
    try WinActivate("ahk_id " hwnd)
    return WinWaitActive("ahk_id " hwnd, , timeout) ? true : false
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
; [FindText 3단 계층 탐색 - 앵커 좌표 캐시 적용]
;  1차) 직전 성공 좌표 ±pad 소범위 초고속 재탐색 (2회차부터 대폭 단축)
;  2차) 지정한 관심 영역(ROI) 탐색
;  3차) 전체 화면 확장 탐색 (오차 완화) - wideFallback:=false 이면 생략하고 즉시 실패 반환
; 반환: 성공 시 FindText 결과 객체({x, y, id}), 실패 시 0
; ==========================================================
FindAnchor(name, pat, x1, y1, x2, y2, err := 0.25, pad := 160, wideFallback := true, keepCacheOnFail := false) {
    global AnchorCache

    if AnchorCache.Has(name) {
        c := AnchorCache[name]
        ; [주소표시줄 캐시 오염 방어] 캐시된 Y좌표가 지정된 최소 검색 높이(y1)보다 위쪽이면 무효화
        if (c.y < y1) {
            AnchorCache.Delete(name)
        } else {
            ; 1-1) 캐시 ID에 기반한 단일 서브패턴 우선 초고속 검사 (연산량 50% 절감)
            searchPat := pat
            if (c.HasProp("id") && c.id != "" && InStr(pat, c.id)) {
                for sub in StrSplit(pat, "|") {
                    if (sub != "" && InStr(sub, c.id)) {
                        searchPat := "|" sub
                        break
                    }
                }
            }
            if (ok := FindText(&fx, &fy, c.x - pad, c.y - pad, c.x + pad, c.y + pad, err, err, searchPat)) {
                AnchorCache[name] := { x: ok[1].x, y: ok[1].y, id: ok[1].id }
                return ok[1]
            } else if (searchPat != pat && (ok := FindText(&fx, &fy, c.x - pad, c.y - pad, c.x + pad, c.y + pad, err, err, pat))) {
                ; 단일 패턴 실패 시 복합 패턴으로 캐시 주변 2차 확인
                AnchorCache[name] := { x: ok[1].x, y: ok[1].y, id: ok[1].id }
                return ok[1]
            } else if (!keepCacheOnFail) {
                ; 렌더링 대기 루프가 아닐 때에만 캐시 삭제
                AnchorCache.Delete(name)
            }
        }
    }

    if (ok := FindText(&fx, &fy, x1, y1, x2, y2, err, err, pat)) {
        AnchorCache[name] := { x: ok[1].x, y: ok[1].y, id: ok[1].id }
        return ok[1]
    }

    if (wideFallback && (x1 != 0 || y1 != 0 || x2 != A_ScreenWidth || y2 != A_ScreenHeight)) {
        fallbackY1 := Max(0, y1)
        fallbackX1 := (x1 != 0 || x2 != A_ScreenWidth) ? Min(x1, 0) : 0
        fallbackX2 := Max(x2, A_ScreenWidth)
        if (ok := FindText(&fx, &fy, fallbackX1, fallbackY1, fallbackX2, A_ScreenHeight, err + 0.05, err + 0.05, pat)) {
            AnchorCache[name] := { x: ok[1].x, y: ok[1].y, id: ok[1].id }
            return ok[1]
        }
    }

    ; 3단계 모두 실패 시 (루프 대기 중이 아닐 때만 삭제)
    if (!keepCacheOnFail && AnchorCache.Has(name))
        AnchorCache.Delete(name)
    return 0
}

; 외부 파일 I/O 락 충돌 방지 안전 스탬프 확인
SafeGetFileStamp(filePath) {
    try {
        if FileExist(filePath)
            return FileGetTime(filePath, "M") "_" FileGetSize(filePath)
    }
    return ""
}

; ==========================================================
; [WaitAnchor: 앵커가 화면에 렌더링될 때까지 초고속 반응 대기]
; 캐시가 유효한 경우 캐시 위치(±pad)를 35ms 초고속 주기로 우선 감시하여 화면 표시 즉시(0.05초대) 통과
; 루프 중 캐시 보존(keepCacheOnFail), 타임아웃 시에만 ROI 확장 및 와이드 폴백 수행
; ==========================================================
WaitAnchor(name, pat, x1, y1, x2, y2, err := 0.25, pad := 160, wideFallback := true, timeoutMs := 2000, stepMs := 50) {
    global IsMacroRunning, AnchorCache
    if (!IsMacroRunning)
        return 0
    startTime := A_TickCount

    hasCache := AnchorCache.Has(name) && (AnchorCache[name].y >= y1)
    loopStep := hasCache ? 35 : stepMs

    Loop {
        if (!IsMacroRunning)
            return 0

        elapsed := A_TickCount - startTime

        ; 1) 캐시가 있는 경우: 초반 400ms 동안은 캐시 주변(±pad)만 2~3ms 초고속 검사 (무거운 전체화면 스캔 생략)
        ;    브라우저 탭 전환 렌더링(50~200ms)이 끝나는 즉시 1ms 만에 초고속 통과
        if (hasCache && elapsed < 400) {
            c := AnchorCache[name]
            searchPat := pat
            if (c.HasProp("id") && c.id != "" && InStr(pat, c.id)) {
                for sub in StrSplit(pat, "|") {
                    if (sub != "" && InStr(sub, c.id)) {
                        searchPat := "|" sub
                        break
                    }
                }
            }
            if (ok := FindText(&fx, &fy, c.x - pad, c.y - pad, c.x + pad, c.y + pad, err, err, searchPat)) {
                AnchorCache[name] := { x: ok[1].x, y: ok[1].y, id: ok[1].id }
                return ok[1]
            }
        } else {
            ; 2) 캐시가 없거나, 400ms 동안 캐시 위치에 안 뜬 경우 -> 지정 ROI 영역 정밀 탐색 (캐시 보존)
            if (ok := FindAnchor(name, pat, x1, y1, x2, y2, err, pad, false, true))
                return ok
        }

        if (elapsed >= timeoutMs)
            break
        Sleep(loopStep)
    }

    ; 타임아웃 시 마지막 1회 광역 폴백 (실패 시 캐시 최종 삭제)
    if (wideFallback)
        return FindAnchor(name, pat, x1, y1, x2, y2, err, pad, true, false)

    if AnchorCache.Has(name)
        AnchorCache.Delete(name)
    return 0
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

; ==========================================================
; [2번 기능] 세일즈포스 상담 입력 12단계 완결 (마우스 자동 복귀)
; ==========================================================
ProcessStep3_Salesforce() {
    global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak
    global IsSymptomMenuOpen, IsMacroRunning, CurrentPhoneNumber
    global FT_구독앵커, FT_검색도구

    ; [중복 실행 방지] 다른 매크로(Alt+`/Alt+3 등)가 진행 중이면 동시 실행으로 인한 입력 꼬임 차단
    if (IsMacroRunning) {
        Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
        return
    }

    ; [상담 결과 추천 모달 즉시 감지] 모달이 이미 떠 있는 상태라면 추천 메뉴로 직행
    chkHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_exe chrome.exe")
    if (chkHwnd && WinActive("ahk_id " chkHwnd)) {
        rectChk := GetWinRect(chkHwnd)
        x1 := rectChk[1] + (rectChk[3] - rectChk[1]) // 2 - 250
        y1 := rectChk[2] + 150
        x2 := rectChk[1] + (rectChk[3] - rectChk[1]) // 2 + 250
        y2 := rectChk[2] + 450
        if (ok := FindAnchor("상담결과추천", FT_추천모달앵커, x1, y1, x2, y2, 0.25, 80, false)) {
            ancX := (ok.id == "상담유형추천") ? (ok.x + 228) : ok.x
            ancY := (ok.id == "상담유형추천") ? (ok.y - 44) : ok.y
            ShowRecommendMenu(ancX, ancY)
            return
        }
    }

    ; -------------------------------------------------------------
    ; 1) [시작 즉시 툴팁 표시] 사용자가 F2(Alt+1)를 누르자마자 1ms 만에 즉각 반응
    ; -------------------------------------------------------------
    Tip("🚀 [F2 가동] 계약정보 확인 및 세일즈포스 준비 중...", 0)

    ; -------------------------------------------------------------
    ; 2) 잔여 팝업 클린 초기화 (이전 작업 꼬임 완벽 차단)
    ;    증상 선택 대기 중이던 이전 작업이 있으면 그 클립보드 원본부터 복원 후 새로 시작
    ; -------------------------------------------------------------
    CloseSymptomMenu()
    CloseHistoryMenu()
    CloseVariableMenu()
    CloseResetConfirmMenu()
    CloseSendOptionMenu()
    if (Step3Context.HasOwnProp("chromeHwnd"))
        RestoreStep3Clipboard()
    Step3Context := {}

    IsMacroRunning := true
    Step3ClipBak := A_Clipboard      ; 작업 전 순수 텍스트 백업 (대용량 메모리/클립보드 지연 완벽 방지)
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
        CurrentContractNo := extractedNo
        Sleep(60)
        Tip("🚀 [F2 가동] 2. 오른쪽 셀(제품군)로 이동 중...", 0)
        SendEvent("{Right down}")
        Sleep(40)
        SendEvent("{Right up}")
        Sleep(120) ; 엑셀 등에서 셀 이동 렌더링 및 선택 안정화 대기

        Tip("🚀 [F2 가동] 3. 제품군 복사 중...", 0)
        if ((p := CopySelection(0.4)) != "")
            CurrentProductGroup := Trim(p, " `t`r`n")
        Sleep(60)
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
        IsMacroRunning := false   ; 확인창의 Esc가 비상 중지(Reload)로 오인되지 않도록 일시 해제
        msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
             . "계약번호 : " extractedNo
             . (extractedProduct != "" ? "`n제품군   : " extractedProduct : "")
             . (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
        answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1")
        IsMacroRunning := true
        if (answer != "OK") {
            IsMacroRunning := false
            RestoreStep3Clipboard()
            Tip("❌ F2 취소됨 (계약번호 미확인)", 1500)
            return
        }
        CurrentContractNo := extractedNo
        if (extractedProduct != "" && CurrentProductGroup == "")
            CurrentProductGroup := extractedProduct
    }

    ; [최종 방어 가드] 계약번호가 비어있거나 유효하지 않으면(더미/전화번호 등) 세일즈포스 조작 즉시 차단
    if !IsValidContractNo(CurrentContractNo) {
        CurrentContractNo := ""
        IsMacroRunning := false
        RestoreStep3Clipboard()
        Tip("⚠️ 계약번호를 확인할 수 없습니다.`n(엑셀 셀을 선택하거나 클립보드에 계약번호 복사 후 F2를 눌러주세요)", 3500)
        return
    }

    SaveSessionState()
    UpdateHud()

    LoadProductMap()   ; 제품매핑.txt 변경 시에만 재파싱 (미변경 시 0ms)

    ; 1) 전담 상담 크롬 창 활성화 및 1번 탭(Ctrl + 1) 이동
    Tip("🔄 [F2] 세일즈포스 상담 창으로 이동 중...", 0)
    chromeHwnd := GetTargetChromeHwnd()
    if !ActivateWin(chromeHwnd) {
        IsMacroRunning := false
        RestoreStep3Clipboard()
        Tip("⚠️ 상담 크롬 창 없음 (F7 또는 Alt+Q로 상담창을 먼저 고정해주세요)", 2500)
        return
    }
    Sleep(50)

    Send("^1")
    Sleep(120) ; 1번 탭 전환 렌더링 대기

    ; -------------------------------------------------------------
    ; [마우스 위치 기억 (마우스 잠금 제거됨)] 현재 마우스 위치 기억
    ; -------------------------------------------------------------
    MouseGetPos(&origX, &origY)

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [1단계] '구독여부' / '구독계약번호' 라벨 단 1회 즉시 탐색 (대기 및 전체화면 재탐색 없음)
        ;         브라우저 상단(탭/주소표시줄 +140px) 및 하단(-100px) 제외 정밀 ROI
        ;         미발견 시 기다리지 않고 즉시 F2 취소
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 세일즈포스 화면(구독여부) 확인 중...", 0)
        cnoX := 0, cnoY := 0, pencilX := 0, pencilY := 0

        sfY1 := rect[2] + 140
        sfY2 := rect[4] - 100

        anchor := FindAnchor("구독앵커", FT_구독앵커, rect[1], sfY1, rect[3], sfY2, 0.25, 160, false)
        if (anchor) {
            if InStr(anchor.id, "구독계약번호") {
                ; '구독계약번호' 라벨이 앵커인 경우 (연필: dx -73 / dy -3)
                cnoX := anchor.x,     cnoY := anchor.y
                pencilX := cnoX - 73, pencilY := cnoY - 3
            } else {
                ; '구독여부' 라벨이 앵커인 경우 (연필: dx +326 / 계약번호: dx +399)
                pencilX := anchor.x + 326, pencilY := anchor.y - 3
                cnoX := anchor.x + 399,    cnoY := anchor.y
            }
        }

        if (pencilX == 0 && pencilY == 0) {
            Tip("❌ '구독여부/계약번호' 미발견으로 F2 취소됨", 2000)
            return
        }

        ; ---------------------------------------------------------
        ; [2단계] 구독여부 연필 클릭 -> 같은 자리 재클릭 -> {Down}{Enter}로 'Y' 선택
        ; ---------------------------------------------------------
        Tip("✏️ [F2] 구독여부 'Y' 선택", 0)
        SafeClick(pencilX, pencilY, 65, 800) ; 1) 연필 클릭 (편집 모드 진입 대기: 800ms)
        SafeClick(pencilX, pencilY, 65, 200) ; 2) 그 자리 한 번 더 클릭 (드롭다운 목록 오픈: 200ms)

        Send("{Down}")
        Sleep(120)
        Send("{Enter}")
        Sleep(250) ; Y 선택 확정 안정화 대기

        ; ---------------------------------------------------------
        ; [3단계] Tab 1회로 구독계약번호 입력칸 이동 -> 계약번호 직접 입력 (엔터X)
        ; ---------------------------------------------------------
        Tip("📋 [F2] 계약번호 [" CurrentContractNo "] 입력", 0)
        Send("{Tab}")
        Sleep(150) ; 입력칸 포커스 안착 대기

        Send("^a")
        Sleep(80)
        SendText(CurrentContractNo)
        Sleep(250) ; [여유 대기] 계약번호 입력 완료 대기 (250ms)

        ; ---------------------------------------------------------
        ; [4단계] 하단 유틸리티 바 '검색 도구' FindText 동적 탐색 및 클릭 (최대 2.0초 대기)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 검색 도구 감지 중...", 0)

        ; [Rule 1] 주 모니터 화면 기준이 아닌 전담 크롬 창(rect) 하단 160px 기준 탐색 (보조 모니터/비최대화 창 대응)
        okSearch := WaitAnchor("검색도구", FT_검색도구
            , rect[1], rect[4] - 160, rect[3], rect[4], 0.25, 160, true, 2000, 50)
        if (!okSearch) {
            Tip("⚠️ '검색 도구' 미발견", 3000)
            return
        }
        searchToolX := okSearch.x
        searchToolY := okSearch.y

        SafeClick(searchToolX, searchToolY, 65, 450) ; [여유 대기] 검색 도구 서랍 팝업 열림 렌더링 대기 (450ms)

        ; ---------------------------------------------------------
        ; [5단계] '검색 도구' 앵커 기준 상대좌표(dx: -480, dy: -430)로 '제품검색' 탭 클릭
        ; ---------------------------------------------------------
        Tip("📂 [F2] 제품검색 탭 선택", 0)

        prodTabX := searchToolX - 480
        prodTabY := searchToolY - 430

        SafeClick(prodTabX, prodTabY, 65, 350) ; [여유 대기] 제품검색 탭 렌더링 대기 (350ms)

        ; ---------------------------------------------------------
        ; [6단계] '제품명(중) 검색' 입력창 기존 내용 삭제 후 제품군 입력 & Enter
        ; ---------------------------------------------------------
        inputX := prodTabX + 40
        inputY := prodTabY + 50

        prodInfo := GetProductInfo(CurrentProductGroup)
        Tip("✍️ [F2] 제품 검색: " prodInfo.mid, 0)

        SafeClick(inputX, inputY, 65, 120) ; 입력창 포커스 대기

        Send("^a{Backspace}")
        Sleep(60)
        SendText(prodInfo.mid) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(60)
        Send("{Enter}")        ; 검색 실행
        Sleep(450)             ; [여유 대기] 검색 결과 목록 렌더링 안정화 대기 (450ms)

        ; ---------------------------------------------------------
        ; [7단계] 2번 영역: '제품명(중)' 목록 선택
        ; ---------------------------------------------------------
        Tip("📦 [F2] 제품(중) 선택", 0)
        SafeClick(inputX + 310, inputY + 48 + (prodInfo.midIndex - 1) * 31, 65, 350)

        ; ---------------------------------------------------------
        ; [7단계] 3번 영역: '제품명(소)' 목록 선택
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 제품(소) 선택 완료", 0)
        SafeClick(inputX + 580, inputY + 48 + (prodInfo.subIndex - 1) * 31, 65, 250)

        ; [제품 선택 완료] 2부(증상 선택)로 넘기기 위한 컨텍스트 보관
        Step3Context := {
            chromeHwnd:  chromeHwnd,
            origX:       origX,
            origY:       origY,
            searchToolX: searchToolX,
            searchToolY: searchToolY,
            prodTabX:    prodTabX,
            prodTabY:    prodTabY,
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
        IsMacroRunning := false
        if (!IsSymptomMenuOpen) {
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
    global Step3Context, Step3ClipBak, CurrentContractNo, FT_AI추천, IsMacroRunning

    if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
        Tip("⚠️ 실행 컨텍스트가 만료되었습니다. F2를 다시 눌러주세요.", 2000)
        return
    }

    IsMacroRunning := true

    chromeHwnd := Step3Context.chromeHwnd
    origX      := Step3Context.origX
    origY      := Step3Context.origY
    prodTabX   := Step3Context.prodTabX
    prodTabY   := Step3Context.prodTabY
    prodInfo   := Step3Context.prodInfo

    ; 1) 크롬 창 다시 활성화 (실패 시 컨텍스트/클립보드 정리 후 종료)
    if !ActivateWin(chromeHwnd) {
        IsMacroRunning := false
        RestoreStep3Clipboard()
        Step3Context := {}
        Tip("⚠️ 크롬 창 재활성화에 실패했습니다. F2를 다시 눌러주세요.", 2000)
        return
    }
    Sleep(120) ; [보수적 안전 딜레이] 크롬 창 포커스 안정화 (120ms)

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [8단계] AI 추천 버튼 핀포인트 탐색
        ;         [Rule 1] 크롬 창 좌상단 기준 상대 관심 영역(+340~+960, +140~+610)만 탐색
        ;         미발견 시 전체화면 재탐색 없이 즉시 스킵
        ; ---------------------------------------------------------
        if (okAi := FindAnchor("AI추천", FT_AI추천, rect[1] + 340, rect[2] + 140, rect[1] + 960, rect[2] + 610, 0.25, 160, false)) {
            Tip("💡 [F2] AI 추천 적용 중...", 0)
            SafeClick(okAi.x, okAi.y, 65, 500) ; [여유 대기] AI 추천 클릭 및 로딩 대기 (500ms)
        }

        ; ---------------------------------------------------------
        ; [9단계] '증상검색' 탭 클릭 (제품검색 탭 기준 dx: +83, dy: 0)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 증상검색 탭 선택", 0)
        SafeClick(prodTabX + 83, prodTabY, 65, 350) ; [여유 대기] 증상검색 탭 렌더링 대기 (350ms)

        ; ---------------------------------------------------------
        ; [10단계] 접수증상(소) 검색창 클릭 -> 내용 삭제 -> 선택 키워드 입력 & Enter
        ; ---------------------------------------------------------
        symptomInputX := prodTabX + 40
        symptomInputY := prodTabY + 50
        Tip("✍️ [F2] 증상 검색: " symptomInfo.name, 0)
        SafeClick(symptomInputX, symptomInputY, 65, 120) ; 입력창 포커스 대기

        Send("^a{Backspace}")
        Sleep(60)
        SendText(symptomInfo.keyword) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(60)
        Send("{Enter}")                ; 검색 실행 (단 1회의 쿼리만 발생)
        Sleep(450)                     ; [여유 대기] 검색 결과 목록 렌더링 안정화 대기 (450ms)

        ; ---------------------------------------------------------
        ; [11단계] 소분류 1번 선택 (3번 영역 1번째 행)
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 소분류 선택", 0)
        SafeClick(symptomInputX + 580, symptomInputY + 48, 65, 300)

        ; ---------------------------------------------------------
        ; [12단계] 상담 내용 [저장] 버튼 클릭 (550ms로 안정화하여 저장 트랜잭션 보호)
        ; ---------------------------------------------------------
        Tip("💾 [F2] 상담 내용 저장 중...", 0)
        SafeClick(symptomInputX + 720, symptomInputY, 65, 550)

        ; ---------------------------------------------------------
        ; [13단계] 검색 도구 팝업창 최소화/닫기 (유틸리티 바 앵커 재클릭으로 100% 안전 토글 닫기)
        ; ---------------------------------------------------------
        Tip("🔽 [F2] 검색 도구 최소화...", 0)
        if (Step3Context.HasOwnProp("searchToolX") && Step3Context.searchToolX)
            SafeClick(Step3Context.searchToolX, Step3Context.searchToolY, 65, 200)
        else
            SafeClick(symptomInputX + 675, symptomInputY - 100, 65, 200)
        Sleep(250) ; [안착 딜레이]

        Tip("🎉 [F2 완료] " prodInfo.mid " / " symptomInfo.name " 저장 완료!`n⏳ 상담 결과 추천 모달 대기 중...", 2500)
        StartRecommendWatcher()
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 원래 마우스 위치로 0ms 복귀 & 이전 클립보드 원본 완전 복구
        ; ---------------------------------------------------------
        IsMacroRunning := false
        MouseMove(origX, origY, 0)
        RestoreStep3Clipboard()
        Step3Context := {}
    }
}

; ==========================================================
; [상담 결과 추천 모달 감시 및 처리 엔진 (3.png 원본 기반)]
;  - 1단계: F2(Alt+1) 완료 후 백그라운드에서 '상담 결과 추천' 모달 자동 감지
;  - 2단계: 모달 감지 시 키보드 F1 ~ F4 선택 팝업 표시 (크롬 포커스 비간섭)
;  - 3단계: [F1 ~ F3] 선택 시 해당 행 체크박스 클릭 / [F4] 선택안함
;  - 4단계: '무상' 앞 동그라미(라디오 버튼) 클릭
;  - 5단계: '처리내용' 텍스트 영역 클릭하여 포커스 진입
;  - 6단계: F3 (이력셋 선택 메뉴) 자동 실행
; ==========================================================
StartRecommendWatcher() {
    SetTimer(WatchRecommendModal, 400)
}

StopRecommendWatcher() {
    SetTimer(WatchRecommendModal, 0)
}

WatchRecommendModal() {
    global TargetChromeHwnd, FT_추천모달앵커
    global IsRecommendMenuOpen, IsMacroRunning

    if (IsMacroRunning || IsRecommendMenuOpen)
        return

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("A")
    if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
        return

    if (WinActive("ahk_id " chromeHwnd)) {
        rect := GetWinRect(chromeHwnd)
        x1 := rect[1] + (rect[3] - rect[1]) // 2 - 250
        y1 := rect[2] + 150
        x2 := rect[1] + (rect[3] - rect[1]) // 2 + 250
        y2 := rect[2] + 450

        if (ok := FindAnchor("상담결과추천", FT_추천모달앵커, x1, y1, x2, y2, 0.25, 80, false)) {
            StopRecommendWatcher()
            ancX := (ok.id == "상담유형추천") ? (ok.x + 228) : ok.x
            ancY := (ok.id == "상담유형추천") ? (ok.y - 44) : ok.y
            ShowRecommendMenu(ancX, ancY)
        }
    }
}

ShowRecommendMenu(ancX := 0, ancY := 0) {
    global IsRecommendMenuOpen, RecommendMenuGui, RecommendOwnerHwnd
    global RecommendModalAncX, RecommendModalAncY, TargetChromeHwnd

    if (IsRecommendMenuOpen && RecommendMenuGui != "") {
        CloseRecommendMenu()
        return
    }
    CloseAllPopups("recommend")

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("A")
    RecommendOwnerHwnd := chromeHwnd

    ; [수동 호출 시(F5) 앵커 자동 탐색 보강]
    if (ancX == 0 || ancY == 0) {
        if (chromeHwnd && WinActive("ahk_id " chromeHwnd)) {
            rect := GetWinRect(chromeHwnd)
            x1 := rect[1] + (rect[3] - rect[1]) // 2 - 250
            y1 := rect[2] + 150
            x2 := rect[1] + (rect[3] - rect[1]) // 2 + 250
            y2 := rect[2] + 450
            if (ok := FindAnchor("상담결과추천", FT_추천모달앵커, x1, y1, x2, y2, 0.25, 80, false)) {
                ancX := (ok.id == "상담유형추천") ? (ok.x + 228) : ok.x
                ancY := (ok.id == "상담유형추천") ? (ok.y - 44) : ok.y
            }
        }
    }

    RecommendModalAncX := ancX
    RecommendModalAncY := ancY
    IsRecommendMenuOpen := true
    SyncPopupState()

    width := 380
    RecommendMenuGui := CreateDarkGui("상담 결과 추천", "=== 📋 상담 결과 추천 선택 ===", width, true)

    curY := 45
    RecommendMenuGui.SetFont("s10 bold cWhite", "Malgun Gothic")
    RecommendMenuGui.Add("Text", "x20 y" curY " w" (width - 40), "[F1]  1번 추천 상담유형 선택")
    curY += 28
    RecommendMenuGui.Add("Text", "x20 y" curY " w" (width - 40), "[F2]  2번 추천 상담유형 선택")
    curY += 28
    RecommendMenuGui.Add("Text", "x20 y" curY " w" (width - 40), "[F3]  3번 추천 상담유형 선택")
    curY += 28
    RecommendMenuGui.SetFont("s10 bold cFFD54F", "Malgun Gothic")
    RecommendMenuGui.Add("Text", "x20 y" curY " w" (width - 40), "[F4]  선택안함 (무상 ➔ 처리내용 직행)")
    curY += 32

    RecommendMenuGui.SetFont("s9 c81C784", "Malgun Gothic")
    RecommendMenuGui.Add("Text", "x20 y" curY " w" (width - 40) " Center", "선택 시: (유형체크) ➔ 무상선택 ➔ 처리내용 포커스 ➔ 이력셋(F4) 실행")
    curY += 22

    ; [팝업 위치 최적화 - 문제 1 해결]
    ; 기존 모달 화면(Y: 265~)을 가려 어떤 항목인지 못 보는 문제를 방지하기 위해 창 상단 바(Y: 45)에 위치
    posOpt := "Center"
    if (chromeHwnd && WinExist("ahk_id " chromeHwnd)) {
        rect := GetWinRect(chromeHwnd)
        wX := (rect[1] >= -10 && rect[1] < 0) ? 0 : rect[1]
        wY := (rect[2] >= -10 && rect[2] < 0) ? 0 : rect[2]
        winW := rect[3] - rect[1]
        posX := wX + (winW - width) // 2
        posY := wY + 45
        posOpt := "x" posX " y" posY
    }

    ShowDarkGui(RecommendMenuGui, width, curY, "[F1 ~ F4] 선택   |   [Esc] 취소", true, posOpt)
}

CloseRecommendMenu() {
    global IsRecommendMenuOpen, RecommendMenuGui, RecommendOwnerHwnd
    IsRecommendMenuOpen := false
    RecommendOwnerHwnd := 0
    SyncPopupState()
    if (RecommendMenuGui != "") {
        try RecommendMenuGui.Destroy()
        RecommendMenuGui := ""
    }
}

ProcessRecommendSelect(choice) {
    global TargetChromeHwnd, RecommendModalAncX, RecommendModalAncY, IsMacroRunning, FT_무상
    CloseRecommendMenu()

    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd) {
        Tip("⚠️ 세일즈포스 창을 찾을 수 없습니다.", 2000)
        return
    }

    if (!ActivateWin(chromeHwnd, 2)) {
        Tip("⚠️ 세일즈포스 창 활성화에 실패했습니다.", 2000)
        return
    }

    rect := GetWinRect(chromeHwnd)
    baseX := (rect[1] < 0 && rect[1] >= -10) ? 0 : rect[1]
    baseY := (rect[2] < 0 && rect[2] >= -10) ? 0 : rect[2]

    ; 3.png 기준 앵커 좌표 (기준 타이틀 '상담 결과 추천' 중심: 952, 295)
    ancX := RecommendModalAncX ? RecommendModalAncX : (baseX + 952)
    ancY := RecommendModalAncY ? RecommendModalAncY : (baseY + 295)

    ; 1) 추천 상담유형 체크박스 (Row 1: +115, Row 2: +155, Row 3: +195)
    cbX := ancX - 277
    cbY := ancY + 115 + (choice - 1) * 40

    ; 2) '무상' 앞 동그라미 라디오 버튼 (FindText 동적 핀포인트 + 수학적 상대좌표 2중 체계)
    ;    (3.png 기준 '무상' 원형 버튼 중심: 802, 681 / dx: -148, dy: +386)
    muX := ancX - 148
    muY := ancY + 386
    if (okMu := FindText(&mx, &my, ancX - 190, ancY + 360, ancX - 90, ancY + 415, 0.25, 0.25, FT_무상)) {
        if (okMu[1].id == "무상_글자")
            muX := okMu[1].x - 23, muY := okMu[1].y
        else
            muX := okMu[1].x - 13, muY := okMu[1].y
    }

    ; 3) '처리내용' 텍스트 영역 (X: 800, Y: 630 / dx: -152, dy: +335)
    bodyX := ancX - 152
    bodyY := ancY + 335

    IsMacroRunning := true
    try {
        if (choice >= 1 && choice <= 3) {
            Tip("📌 [상담결과] " choice "번 상담유형 선택 중...", 0)
            SafeClick(cbX, cbY, 85, 120)
        }

        Tip("📌 [상담결과] '무상' 선택 중...", 0)
        SafeClick(muX, muY, 85, 120)

        Tip("✍️ [상담결과] '처리내용' 포커스 ➔ 이력셋(F4) 실행...", 0)
        SafeClick(bodyX, bodyY, 85, 150)

        ToolTip()
    } finally {
        IsMacroRunning := false
    }

    ; 4) 처리내용에 이력셋 팝업 메뉴 즉시 실행
    ShowHistoryMenu()
}

; ==========================================================
; [3번 기능 (F3)] 발송업무 팝업 ([F1] 납부방법 변경 포함 / [F2] 미포함) -> 제목/내용 자동 입력
; ==========================================================
ProcessStep4_SendMessage() {
    global IsMacroRunning

    if (IsMacroRunning) {
        Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
        return
    }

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
    global FT_제목, FT_발송업무, SendTitleText, SendContentText, IsMacroRunning, AnchorCache
    global Step4ClipBakText, Step4ClipBakAll

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if (IsMacroRunning) {
        Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
        return
    }

    LoadSendMessageTemplate()   ; 발송문구.txt 변경 시에만 재파싱 (미변경 시 0ms)
    finalContentText := BuildSendContentText(includePaymentChange)

    ; [🚨 치명적 결함 방어] 세일즈포스 전담 상담 창 필수 활성화 (타 문서 데이터 파괴 방지)
    targetHwnd := GetTargetChromeHwnd()
    if (!targetHwnd || !ActivateWin(targetHwnd)) {
        Tip("⚠️ 세일즈포스 상담 창을 찾을 수 없습니다. (F6 또는 Alt+Q로 먼저 고정해주세요)", 2500)
        return
    }
    Sleep(80)

    IsMacroRunning := true
    ; [하이브리드 듀얼 백업: 텍스트 + 바이너리 무손실 동시 기억]
    Step4ClipBakText := A_Clipboard
    Step4ClipBakAll  := ClipboardAll()
    ReleaseModifiers(15)        ; 물리적 보조키 간섭 해제 대기

    Tip("🚀 [F3] 제목 & 내용 입력칸 자동 탐색 중...", 0)

    ; -------------------------------------------------------------
    ; [마우스 위치 기억 (마우스 잠금 제거됨)] 현재 마우스 위치 기억
    ; -------------------------------------------------------------
    MouseGetPos(&origX, &origY)

    try {
        rect := GetWinRect(targetHwnd)

        ; [🚨 크롬 주소표시줄/탭 오탐지 100% 원천 차단]
        ; 크롬 탭/주소표시줄/북마크바/헤더 영역(창 상단 0~200px)을 검색 대상에서 물리적으로 제외
        ; 세일즈포스 본문 업무 영역(Y >= 200px)만 정밀 탐색하여 워터마크 또는 상단 UI 오탐지를 원천 차단
        startY := rect[2] + 200

        ; [이전 오탐지 캐시 오염 방어] 혹시라도 상단 주소표시줄 영역(y < startY)에 저장된 캐시 즉시 파기
        if (AnchorCache.Has("제목") && AnchorCache["제목"].y < startY)
            AnchorCache.Delete("제목")
        if (AnchorCache.Has("발송업무") && AnchorCache["발송업무"].y < startY)
            AnchorCache.Delete("발송업무")

        titleBoxX := 0
        titleBoxY := 0

        ; 1차: 화면 본문 내 '* 제목' / '제목' 라벨 FindText 동적 탐색 (wideFallback 배제로 전체화면 오탐지 방지)
        if (okTitle := FindAnchor("제목", FT_제목, rect[1], startY, rect[3], rect[4], 0.20, 160, false)) {
            ; 제목 라벨 기준 바로 아래 입력칸 정중앙 위치 (dx: +40, dy: +26)
            titleBoxX := okTitle.x + 40
            titleBoxY := okTitle.y + 26
        }
        ; 2차 백업: 워터마크 등으로 제목 미발견 시 '발송업무' 탭 앵커 기준 상대좌표 직행 (dx: -350, dy: +190)
        else if (okSend := FindAnchor("발송업무", FT_발송업무, rect[1], startY, rect[3], rect[4], 0.25, 160, false)) {
            titleBoxX := okSend.x - 350
            titleBoxY := okSend.y + 190
        }

        ; [절대 방어 안전장치 1] 상단 바 영역(주소표시줄/탭) 좌표가 잡힌 경우 즉시 차단
        if (titleBoxY < startY) {
            titleBoxX := 0
            titleBoxY := 0
        }

        ; [안전장치 2] 앵커 미발견 시 즉시 중단
        ; (엉뚱한 입력칸에 Ctrl+A -> Backspace가 적용되어 원본이 지워지는 사고 방지)
        if (titleBoxX == 0 && titleBoxY == 0) {
            Tip("⚠️ '제목' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
            return
        }

        ; ---------------------------------------------------------
        ; [1단계] 제목 입력칸 자동 클릭 및 제목 텍스트 입력
        ; ---------------------------------------------------------
        SafeClick(titleBoxX, titleBoxY, 50, 100)

        Send("^a{Backspace}")
        Sleep(50)
        SendText(SendTitleText) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(100)

        ; ---------------------------------------------------------
        ; [2단계] Tab 키로 내용 입력칸 직행 이동 & 내용 전문 입력
        ; ---------------------------------------------------------
        Send("{Tab}")
        Sleep(100) ; 내용 입력칸 포커스 안착 대기

        Send("^a{Backspace}")
        Sleep(60)

        A_Clipboard := ""
        A_Clipboard := finalContentText
        ClipWait(1.0)
        Sleep(80)  ; 클립보드 시스템 체인 안착 대기
        Send("^v")
        Sleep(100) ; [여유 대기] 브라우저가 장문 내용을 읽어들일 때까지 대기 (450ms -> 100ms로 단축)

        okDone := true
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 원래 마우스 위치 복귀 & 이전 클립보드 무손실 복원
        ; ---------------------------------------------------------
        IsMacroRunning := false
        MouseMove(origX, origY, 0)
        Sleep(150)                ; 브라우저의 클립보드 핸들 닫힘 및 렌더링 안정화 대기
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

; ==========================================================
; [세션 상태 영구 보존 및 비상 복구]
; Reload(비상 중지) 시에도 고객명, 인입번호, 계약번호, 고정창 핸들이 증발하지 않도록 INI 동기화
; ==========================================================
SaveSessionState(isEmergencyStopped := false) {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, AnchorCache, SoftphoneChromeHwnd
    try {
        cNo := (CurrentContractNo == "12345678") ? "" : CurrentContractNo
        IniWrite(CurrentCustomerName,      HudIniFile, "Session", "CustomerName")
        IniWrite(CurrentPhoneNumber,       HudIniFile, "Session", "PhoneNumber")
        IniWrite(CurrentArsType,           HudIniFile, "Session", "ArsType")
        IniWrite(cNo,                      HudIniFile, "Session", "ContractNo")
        IniWrite(CurrentProductGroup,      HudIniFile, "Session", "ProductGroup")
        IniWrite(String(TargetChromeHwnd), HudIniFile, "Session", "TargetChromeHwnd")
        IniWrite(String(SoftphoneChromeHwnd), HudIniFile, "Session", "SoftphoneChromeHwnd")
        if (isEmergencyStopped)
            IniWrite("1", HudIniFile, "Session", "EmergencyStopped")

        ; [구독앵커 캐시 영구 보존] 스크립트 리로드(F12) 후 첫 실행 시에도 0.05초 초고속 매칭 보장
        if (AnchorCache.Has("구독앵커")) {
            IniWrite(String(AnchorCache["구독앵커"].x), HudIniFile, "AnchorCache", "구독앵커_X")
            IniWrite(String(AnchorCache["구독앵커"].y), HudIniFile, "AnchorCache", "구독앵커_Y")
            if (AnchorCache["구독앵커"].HasProp("id"))
                IniWrite(AnchorCache["구독앵커"].id, HudIniFile, "AnchorCache", "구독앵커_ID")
        }
    }
}

LoadSessionState() {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, AnchorCache, SoftphoneChromeHwnd
    wasEmergencyStopped := false
    try {
        if FileExist(HudIniFile) {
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

            ; [구독앵커 사전 복원] 직전 세션에서 학습된 앵커 좌표 자동 프리워밍
            try {
                cx := IniRead(HudIniFile, "AnchorCache", "구독앵커_X", "")
                cy := IniRead(HudIniFile, "AnchorCache", "구독앵커_Y", "")
                cid := IniRead(HudIniFile, "AnchorCache", "구독앵커_ID", "")
                if (cx != "" && cy != "" && IsInteger(cx) && IsInteger(cy) && Integer(cy) > 140) {
                    AnchorCache["구독앵커"] := { x: Integer(cx), y: Integer(cy), id: cid }
                }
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
; [1번 기능 (F1)] 소프트폰 업무예약 체크 + 콜대기 -> 메인 상담창 1번 탭 선이동
;                -> 소프트폰 '통화중'(5.png) 감지 즉시 고객정보 고속 추출 & 메모장 기록
; ==========================================================
ProcessFirstChromeData() {
    global IsMacroRunning, IsWaitingCall

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if (IsMacroRunning) {
        Tip("⏳ 다른 자동화가 진행 중입니다. 완료 후 다시 시도해주세요.", 1500)
        return
    }

    ; [콜 대기 중 F1 재입력] 자동 감지를 기다리지 않고 즉시 수동 추출 (감지 실패 대비 수동 오버라이드)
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

    ; [통화중 여부 우선 체크] 이미 통화중 상태라면 소프트폰 클릭 없이 즉시 메인 크롬 활성화 & 복사 진행
    if IsSoftphoneInCall(softHwnd) {
        ExtractCustomerInfo(false)
        return
    }

    IsMacroRunning := true
    ready := false
    alreadyInCall := false
    try {
        ReleaseModifiers()   ; 물리적 보조키 간섭 100% 해제 대기
        MouseGetPos(&origX, &origY)

        ; 1) 소프트폰 창 활성화
        if !ActivateWin(softHwnd) {
            MsgBox("소프트폰 창을 활성화하지 못했습니다.`n(F6 -> [F2]로 소프트폰 창을 다시 등록해주세요)", "알림", "Icon!")
            return
        }
        Sleep(120)

        ; 소프트폰 창이 다른 창에 가려져 있었을 경우를 대비해 활성화 후 한 번 더 통화중 여부 확인
        if IsSoftphoneInCall(softHwnd) {
            alreadyInCall := true
        } else {
            ; 2) 통화중이 아닐 때만 업무예약 체크 + 콜대기 클릭
            SoftphoneReserveAndCallWait(softHwnd)
            MouseMove(origX, origY, 0)   ; 마우스 원위치 복원

            ; 3) 메인 상담창 활성화 -> 1번 탭 미리 이동
            targetHwnd := GetTargetChromeHwnd()
            if (targetHwnd && ActivateWin(targetHwnd)) {
                Sleep(80)
                Send("^1")
            }
            ready := true
        }
    }
    finally {
        IsMacroRunning := false
    }

    ; 활성화 후 통화중으로 확인된 경우 즉시 메인 크롬 활성화 & 복사 진행
    if (alreadyInCall) {
        ExtractCustomerInfo(false)
        return
    }

    if (!ready)
        return

    ; 4) 통화 연결(5.png) 감시 시작
    StartSoftphoneCallWatcher()
}

; ==========================================================
; [F1 보조] 소프트폰 '업무예약' 체크 + '콜대기' 버튼 클릭
; 색상 검증 없이 안정적인 클릭 대기시간(120~150ms)을 거쳐 확실하게 체크
; ==========================================================
SoftphoneReserveAndCallWait(softHwnd) {
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " softHwnd)
    cbX := wx + 780, cbY := wy + 138    ; 체크박스 네모
    btnX := wx + 1206, btnY := wy + 138  ; 콜대기 버튼

    ; 1) 체크박스 네모 클릭 -> 브라우저 체크박스 이벤트 소화 대기
    Click(cbX, cbY)
    Sleep(120)

    ; 2) 콜대기 버튼 클릭 -> 상태 반영 대기
    Click(btnX, btnY)
    Sleep(150)
}

; 소프트폰이 '통화중'(5.png: 현재상태 통화중 붉은 뱃지 / 전화끊기 붉은 버튼) 상태인지 초고속 판별 (< 1ms)
; 기존 GetPixel 133회 루프(DWM 동기화로 약 2초 소요)를 제거하고,
; 영역 전체를 단 1회 BitBlt로 메모리 캡처해 검사하는 PixelSearch로 교체하여 0.001초 내 즉시 판별
IsSoftphoneInCall(softHwnd) {
    if (!softHwnd || !WinExist("ahk_id " softHwnd))
        return false
    try {
        if (WinGetMinMax("ahk_id " softHwnd) == -1)
            return false
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " softHwnd)

        ; 1) 좌측 '통화중' 붉은 뱃지 영역 검사 (X: 260~300, Y: 130~146, 색상 #BA0517 ±50)
        if PixelSearch(&px, &py, wx + 260, wy + 130, wx + 300, wy + 146, 0xBA0517, 50)
            return true

        ; 2) 우측 '전화끊기' 붉은 버튼 영역 검사 (X: 1180~1240, Y: 125~145, 색상 #BA0517 ±50)
        if PixelSearch(&px, &py, wx + 1180, wy + 125, wx + 1240, wy + 145, 0xBA0517, 50)
            return true
    }
    return false
}



; ==========================================================
; [F1 보조] 콜대기 후 통화 연결(5.png) 감시 타이머 (200ms 주기, 시간제한 없음)
; F1 재입력: 즉시 수동 추출 / Esc: 대기 취소
; ==========================================================
StartSoftphoneCallWatcher() {
    global IsWaitingCall, WaitCallStartTick
    IsWaitingCall := true
    WaitCallStartTick := A_TickCount
    SetTimer(WatchSoftphoneCall, 200)
    Tip("📞 [F1] 콜대기 중... 통화 연결 시 고객정보 자동 추출`n(F1: 즉시 수동 추출 / Esc: 대기 취소)", 0)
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
        ExtractCustomerInfo(true)
    }
}

; ==========================================================
; [F1 본작업] 메인 상담창 1번 탭 고객정보 추출 -> 메모장 기록 -> 2번 탭 이동
; fast := true : 1번 탭 선이동 완료 상태 -> 활성화/렌더링 대기 단축 + 재시도 루프
; ==========================================================
ExtractCustomerInfo(fast := false) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, IsMacroRunning

    if (IsMacroRunning)
        return
    IsMacroRunning := true

    try {
        ReleaseModifiers(fast ? 10 : 30)   ; 물리적 보조키 간섭 100% 해제 대기

        Tip("🚀 [F1] 고객정보 추출 중...", 0)

        ; 1) 전담 상담 크롬 창 활성화 (이미 활성 상태면 대기 최소화)
        targetHwnd := GetTargetChromeHwnd()
        wasActive := targetHwnd && WinActive("ahk_id " targetHwnd)
        if !ActivateWin(targetHwnd) {
            MsgBox("실행 중인 크롬 브라우저를 찾을 수 없습니다.`n(F6 또는 Alt+Q로 메인 상담창을 먼저 등록해주세요)", "알림", "Icon!")
            return
        }
        Sleep(wasActive ? 20 : 50)

        ; 2) 1번 탭 이동 (Ctrl + 1) - fast 모드는 이미 1번 탭 선이동 상태라 대기 단축
        Send("^1")
        Sleep(fast ? 100 : 180)

        MouseGetPos(&origX, &origY)   ; 현재 마우스 위치 기억

        ; 3) 전체 복사 -> 인입번호 확인 (렌더링 지연 대비 재시도)
        ;    fast 모드: 직전 고객 인입번호가 그대로 보이면(화면 갱신 전) 잠시 후 재확인
        prevPhone := CurrentPhoneNumber
        maxTry := fast ? 8 : 3
        pageText := "", phoneNum := ""
        Loop maxTry {
            if (!IsMacroRunning)
                return
            A_Clipboard := ""
            Send("^a")
            Sleep(80)
            Send("^c")
            if ClipWait(1.0) {
                pageText := A_Clipboard
                A_Clipboard := "" ; 대용량 데이터 즉시 비워 클립보드 지연 차단
                if RegExMatch(pageText, "인입번호\s*[:：]?\s*([0-9\-]+)", &matchPhone) {
                    phoneNum := RegExReplace(matchPhone[1], "\D", "")
                    if (!fast || phoneNum != prevPhone)
                        break
                }
            }
            if (A_Index < maxTry)
                Sleep(300)
        }

        ; [선택 영역 완전 해제] 세일즈포스 웹 본문 여백 클릭으로 전체 선택 블록 해제 (크롬 렌더러 프리징 원천 차단)
        try {
            WinGetPos(&winX, &winY, , , "ahk_id " targetHwnd)
            SafeClick(winX + 250, winY + 550, 40, 60)
            MouseMove(origX, origY, 0)
        }

        if (pageText == "") {
            MsgBox("화면 내용을 복사하지 못했습니다.`n웹 페이지 상태를 확인해주세요.", "복사 실패", "Icon!")
            return
        }
        if (phoneNum == "") {
            MsgBox("인입번호를 찾을 수 없습니다.", "알림", "Icon!")
            return
        }

        custName := ""
        if RegExMatch(pageText, "([^\s\r\n]+)\s*고객님\s*안녕하세요", &matchName)
            custName := matchName[1]

        arsType := ""
        if RegExMatch(pageText, "ARS\s*구분\s*[:：]?\s*([^\s\r\n]+)", &matchArs)
            arsType := matchArs[1]
        pageText := "" ; 대용량 문자열 메모리 즉시 반환

        ; [세션 전역 변수에 할당]
        CurrentCustomerName := custName
        CurrentPhoneNumber  := phoneNum
        CurrentArsType      := arsType
        CurrentContractNo   := ""   ; 신규 상담 시작 시 이전 계약번호 잔여 초기화
        CurrentProductGroup := ""   ; 신규 상담 시작 시 이전 제품군 잔여 초기화

        SaveSessionState()
        UpdateHud()
        WriteToNotepad(phoneNum, custName, arsType)

        ; 3) 크롬 브라우저 다시 활성화 -> 2번 탭으로 이동 (Ctrl + 2)
        if !ActivateWin(targetHwnd)
            ActivateWin(WinExist("ahk_exe chrome.exe"))
        Sleep(80)
        Send("^2")
        Sleep(150)

        ; [최종 클립보드에 전화번호(인입번호) 보존]
        A_Clipboard := phoneNum

        pasteResult := phoneNum . (custName != "" ? " " custName : "") . (arsType != "" ? " " arsType : "")
        Tip("✅ [F1 완료] " pasteResult, 2000)
    }
    finally {
        IsMacroRunning := false
    }
}

; ==========================================================
; [공통 함수] 세일즈포스 상담 전담 크롬 창 스마트 탐색 & 고정(Lock-on)
; (오직 Alt+Q / F1 키로만 TargetChromeHwnd가 등록/변경됩니다)
; ==========================================================
GetTargetChromeHwnd() {
    global TargetChromeHwnd, SoftphoneChromeHwnd

    ; 1) Alt+Q / F1으로 사용자가 명시적으로 고정한 상담창이 있으면 무조건 1순위 반환
    if (TargetChromeHwnd != 0 && WinExist("ahk_id " TargetChromeHwnd))
        return TargetChromeHwnd

    ; 2) 미고정 시 임시 탐색 (TargetChromeHwnd 변수는 임의로 변경하지 않음)
    chromeList := WinGetList("ahk_exe chrome.exe")
    if (chromeList.Length == 0)
        return 0

    ; 단일 순회로 3순위를 동시에 수집 (기존 3중 루프 -> 1중 루프)
    ;   2-1) 메인(오른쪽) 모니터의 정상 크기 창       = 최우선
    ;   2-2) 최소화되어 있지 않은 제목 있는 첫 번째 창 = 차선
    ;   2-3) 그 외 첫 번째 크롬 창(최소화 시 복원)     = 최종 백업
    normalWin := 0
    backup := 0
    for hwnd in chromeList {
        try {
            title := WinGetTitle("ahk_id " hwnd)
            if (title == "")
                continue
            ; 소프트폰 창은 메인 상담창 후보에서 제외
            if (hwnd == SoftphoneChromeHwnd || InStr(title, "Softphone"))
                continue
            if (!backup)
                backup := hwnd
            if (WinGetMinMax("ahk_id " hwnd) == -1)
                continue
            WinGetPos(&X, &Y, &W, &H, "ahk_id " hwnd)
            if (X >= -10 && W > 400 && H > 300)
                return hwnd
            if (!normalWin)
                normalWin := hwnd
        }
    }
    if (normalWin)
        return normalWin

    if (!backup)
        return 0
    if (WinGetMinMax("ahk_id " backup) == -1)
        WinRestore("ahk_id " backup)
    return backup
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
    global WorkFilePath, WorkNotepadWin

    lineText := phone . (name != "" ? " " name : "") . (ars != "" ? " " ars : "")

    noteHwnd := GetWorkNotepadHwnd()
    if (!noteHwnd) {
        if !FileExist(WorkFilePath)
            FileAppend("", WorkFilePath, "UTF-8")
        Run('notepad.exe "' WorkFilePath '"')
        if WinWaitActive(WorkNotepadWin, , 3) {
            noteHwnd := WinExist(WorkNotepadWin)
        } else if WinWaitActive("ahk_exe notepad.exe", , 1) {
            noteHwnd := WinActive("A")
        } else {
            MsgBox("메모장을 열 수 없습니다.", "오류", "Icon!")
            return
        }
    } else if !ActivateWin(noteHwnd, 2) {
        MsgBox("업무 메모장을 활성화하지 못했습니다.", "오류", "Icon!")
        return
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
}

; ==========================================================
; [다크테마 팝업 공통 생성기]
; 모든 팝업의 배경/폰트/테두리 스타일을 한 곳에서 관리
; noActivate: true 이면 웹 브라우저의 입력 커서(포커스)를 절대 빼앗지 않음
; ==========================================================
CreateDarkGui(title, headerText, width, noActivate := false) {
    opt := "+AlwaysOnTop -Caption +Border +ToolWindow" (noActivate ? " +E0x08000000" : "")
    g := Gui(opt, title)
    g.BackColor := "1E1E1E"
    g.SetFont("s11 bold cWhite", "Malgun Gothic")
    g.Add("Text", "x15 y12 w" (width - 30) " c4FC3F7 Center", headerText)
    g.SetFont("s10 norm cWhite", "Malgun Gothic")
    return g
}

; 팝업 하단 안내문 추가 후 화면 표시
ShowDarkGui(g, width, curY, footer := "[Esc] 취소 / 닫기", noActivate := false, posOpt := "Center") {
    g.SetFont("s9 c888888", "Malgun Gothic")
    g.Add("Text", "x15 y" (curY + 6) " w" (width - 30) " Center", footer)
    g.Show("w" width " h" (curY + 36) (noActivate ? " NA" : "") " " posOpt)
}

; [팝업 표시 상태 초고속 동기화 및 단일 팝업 보장 헬퍼]
SyncPopupState() {
    global IsAnyPopupOpen, IsMenuOpen, IsResetConfirmMenuOpen, IsSymptomMenuOpen, IsRecommendMenuOpen, IsWinLockMenuOpen, IsSendOptionMenuOpen
    IsAnyPopupOpen := (IsMenuOpen || IsResetConfirmMenuOpen || IsSymptomMenuOpen || IsRecommendMenuOpen || IsWinLockMenuOpen || IsSendOptionMenuOpen)
}

CloseAllPopups(except := "") {
    if (except != "history")
        CloseHistoryMenu()
    if (except != "symptom")
        CloseSymptomMenu()
    if (except != "recommend")
        CloseRecommendMenu()
    if (except != "reset")
        CloseResetConfirmMenu()
    if (except != "winlock")
        CloseWinLockMenu()
    if (except != "sendopt")
        CloseSendOptionMenu()
}

; ==========================================================
; [4번 기능 (F4)] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업 (F1 ~ F11 지원)
; ==========================================================
ShowHistoryMenu() {
    global IsMenuOpen, MenuGui, PrevHwnd, VarPrevHwnd, HistoryTemplates
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber
    global DynamicVarKeys

    LoadHistoryTemplates()   ; 파일 변경 시에만 재파싱 (미변경 시 0ms)

    if (IsMenuOpen && MenuGui != "") {
        CloseHistoryMenu()
        return
    }
    CloseAllPopups("history")

    PrevHwnd := WinActive("A")
    VarPrevHwnd := PrevHwnd
    IsMenuOpen := true
    SyncPopupState()

    ; +E0x08000000 (WS_EX_NOACTIVATE): 팝업이 떠도 브라우저/에디터의 입력 커서를 뺏지 않음
    MenuGui := CreateDarkGui("이력셋 & 상담 변수", "=== 📋 이력셋 템플릿 선택 ===", 380, true)

    contract := CurrentContractNo   != "" ? CurrentContractNo   : "(계약번호)"
    product  := CurrentProductGroup != "" ? CurrentProductGroup : "(제품군)"

    FormatTitle(t) {
        t := StrReplace(t, "{계약번호}", contract)
        t := StrReplace(t, "{contract}", contract)
        t := StrReplace(t, "{제품군}",   product)
        t := StrReplace(t, "{product}",  product)
        return t
    }

    ; 순서대로 정렬하여 동적 렌더링 (이력셋 템플릿)
    orderedKeys := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
    shown := Map()
    curY := 42

    for k in orderedKeys {
        if HistoryTemplates.Has(k) {
            MenuGui.Add("Text", "x20 y" curY " w340", "[" k "]  " FormatTitle(HistoryTemplates[k].title))
            curY += 28
            shown[k] := true
        }
    }

    ; 그 외 기타 키가 있다면 추가 표시
    for k, v in HistoryTemplates {
        if !shown.Has(k) {
            MenuGui.Add("Text", "x20 y" curY " w340", "[" k "]  " FormatTitle(v.title))
            curY += 28
            shown[k] := true
        }
    }

    ; 파일에 아무 항목도 없을 때 기본 fallback 안내
    if (shown.Count == 0 && HistoryTemplates.Count == 0) {
        for line in ["[F1]  [효성] " contract
                   , "[F2]  [효성] 납부정보 변경"
                   , "[F3]  [효성] 케어십 해지"
                   , "[F4]  " product " 납부변경 완료"] {
            MenuGui.Add("Text", "x20 y" curY, line)
            curY += 28
        }
        shown["F1"] := true, shown["F2"] := true, shown["F3"] := true, shown["F4"] := true
    }

    ; --- [동적 밀림 배정] 이력셋 템플릿 중 가장 큰 번호(maxTplNum)를 찾아, 그 다음 번호부터 변수 자동 할당 ---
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

    DynamicVarKeys := Map()
    varActions := ["name", "phone", "no", "reset"]
    startNum := maxTplNum + 1

    for idx, act in varActions {
        varKey := "F" (startNum + idx - 1)
        DynamicVarKeys[varKey] := act
    }

    curY += 6
    MenuGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
    MenuGui.Add("Text", "x15 y" curY " w350 Center", "=== 📌 상담 세션 변수 입력 / 초기화 ===")
    curY += 26

    dispName  := CurrentCustomerName != "" ? CurrentCustomerName : "(비어있음)"
    dispPhone := CurrentPhoneNumber  != "" ? CurrentPhoneNumber  : "(비어있음)"
    dispNo    := CurrentContractNo   != "" ? CurrentContractNo   : "(비어있음)"

    MenuGui.SetFont("s10 norm cWhite", "Malgun Gothic")
    for idx, act in varActions {
        k := "F" (startNum + idx - 1)
        Switch act {
            Case "name":
                MenuGui.Add("Text", "x20 y" curY " w340", "[" k "]   이름     : " dispName)
                curY += 26
            Case "phone":
                MenuGui.Add("Text", "x20 y" curY " w340", "[" k "]   전화번호 : " dispPhone)
                curY += 26
            Case "no":
                MenuGui.Add("Text", "x20 y" curY " w340", "[" k "]   계약번호 : " dispNo)
                curY += 26
            Case "reset":
                MenuGui.Add("Text", "x20 y" curY " w340 cFF8A80", "[" k "]  🧹 변수삭제 (전체 초기화)")
                curY += 26
        }
    }

    ; 하단 상태바 안내 동적 생성 (예: 템플릿 4개 -> [F1~F4] 이력셋 | [F5~F8] 변수, 템플릿 6개 -> [F1~F6] 이력셋 | [F7~F10] 변수)
    endNum := startNum + varActions.Length - 1
    footerTpl := (maxTplNum > 0) ? ("[F1" (maxTplNum > 1 ? ("~F" maxTplNum) : "") "] 이력셋") : ""
    footerVar := "[F" startNum "~F" endNum "] 변수"
    footerStr := (footerTpl != "" ? footerTpl "  |  " : "") footerVar "  |  [Esc] 닫기"

    ShowDarkGui(MenuGui, 380, curY, footerStr, true)
}

CloseHistoryMenu() {
    global IsMenuOpen, MenuGui
    IsMenuOpen := false
    SyncPopupState()
    if (MenuGui != "") {
        MenuGui.Destroy()
        MenuGui := ""
    }
}

; 이력셋 & 통합 변수 항목 선택 -> 팝업 닫기 -> 실행
HistoryPick(key) {
    global HistoryTemplates, DynamicVarKeys, PrevHwnd, VarPrevHwnd
    VarPrevHwnd := PrevHwnd
    CloseHistoryMenu()

    keyStr := StrUpper(String(key))
    if DynamicVarKeys.Has(keyStr) {
        VarPick(DynamicVarKeys[keyStr])
        return
    }

    if HistoryTemplates.Has(keyStr)
        PasteTemplateText(GetTemplate(keyStr))
}


; ==========================================================
; [상담 세션 변수 헬퍼 (F4 통합 팝업 연동)]
; ==========================================================
ShowVariableMenu() => ShowHistoryMenu()
CloseVariableMenu() => CloseHistoryMenu()

PasteVarText(text) {
    global VarPrevHwnd
    if (text == "") {
        Tip("⚠️ 저장된 변수 값이 없습니다.", 1500)
        return
    }

    ActivateWin(VarPrevHwnd, 1)
    ReleaseModifiers(30)

    ; [선택된 변수를 클립보드에 주입 및 최종 보존]
    A_Clipboard := text
    Sleep(50)

    Send("^v")
    Sleep(100)
}

; 변수 팝업 항목 선택
VarPick(which) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentContractNo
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
    global IsSendOptionMenuOpen, SendOptionMenuGui, CurrentProductGroup

    if (IsSendOptionMenuOpen && SendOptionMenuGui != "") {
        CloseSendOptionMenu()
        return
    }
    CloseAllPopups("sendopt")

    IsSendOptionMenuOpen := true
    SyncPopupState()

    prod := Trim(CurrentProductGroup)
    prodPreview := (prod != "" ? prod " " : "") "납부방법 변경 완료 하였습니다."

    SendOptionMenuGui := CreateDarkGui("발송 문구 선택", "=== 📨 발송 문구 선택 (F3) ===", 380, true)
    SendOptionMenuGui.SetFont("s9 cAAAAAA", "Malgun Gothic")
    SendOptionMenuGui.Add("Text", "x20 y42 w340", "포함 문구: " prodPreview)

    SendOptionMenuGui.SetFont("s10 norm cWhite", "Malgun Gothic")
    SendOptionMenuGui.Add("Text", "x20 y68 w340 c81C784",  "[F1]  납부방법 변경 포함")
    SendOptionMenuGui.Add("Text", "x20 y96 w340 c4FC3F7",  "[F2]  미포함")
    SendOptionMenuGui.Add("Text", "x20 y128 w340 cFF8A80", "[F3]  납부방법 변경 포함 (변수삭제)")
    SendOptionMenuGui.Add("Text", "x20 y156 w340 cFFAB91", "[F4]  미포함 (변수삭제)")

    ShowDarkGui(SendOptionMenuGui, 380, 188, "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기", true)
}

CloseSendOptionMenu() {
    global IsSendOptionMenuOpen, SendOptionMenuGui
    IsSendOptionMenuOpen := false
    SyncPopupState()
    if (SendOptionMenuGui != "") {
        SendOptionMenuGui.Destroy()
        SendOptionMenuGui := ""
    }
}

; ==========================================================
; [F3(Alt+3) 완료 후] 변수 초기화 확인 팝업 (F1: 삭제 / F2: 유지)
; ==========================================================
ShowResetConfirmMenu(ownerHwnd := 0) {
    global IsResetConfirmMenuOpen, ResetConfirmMenuGui, ResetOwnerHwnd

    if (IsResetConfirmMenuOpen && ResetConfirmMenuGui != "") {
        CloseResetConfirmMenu()
        return
    }
    CloseAllPopups("reset")

    ResetOwnerHwnd := ownerHwnd ? ownerHwnd : WinActive("A")
    IsResetConfirmMenuOpen := true
    SyncPopupState()
    ResetConfirmMenuGui := CreateDarkGui("상담 변수 초기화", "=== 📨 발송 완료 : 변수 관리 ===", 320)

    ResetConfirmMenuGui.Add("Text", "x20 y45 cFF8A80", "[F1]  🧹 변수삭제 (전체 초기화)")
    ResetConfirmMenuGui.Add("Text", "x20 y75 c81C784", "[F2]  💾 변수유지 (다음 작업에 계속 사용)")

    ShowDarkGui(ResetConfirmMenuGui, 320, 109, "[F1 / F2] 선택   |   [Esc] 닫기 (변수 유지)")
}

CloseResetConfirmMenu() {
    global IsResetConfirmMenuOpen, ResetConfirmMenuGui, ResetOwnerHwnd
    ResetOwnerHwnd := 0
    IsResetConfirmMenuOpen := false
    SyncPopupState()
    if (ResetConfirmMenuGui != "") {
        ResetConfirmMenuGui.Destroy()
        ResetConfirmMenuGui := ""
    }
}


; ==========================================================
; [증상 선택 다크테마 메뉴 팝업 (F1 ~ F11)]
; 외부 '증상목록.txt' (SymptomList 배열)에서 항목을 자동 생성
; ==========================================================
ShowSymptomMenu(ownerHwnd := 0) {
    global IsSymptomMenuOpen, SymptomMenuGui, SymptomList, SymptomOwnerHwnd

    LoadSymptomList()   ; 증상목록.txt 변경 시에만 재파싱 (미변경 시 0ms)

    if (IsSymptomMenuOpen && SymptomMenuGui != "") {
        CloseSymptomMenu()
        return
    }
    CloseAllPopups("symptom")

    SymptomOwnerHwnd := ownerHwnd ? ownerHwnd : WinActive("A")
    IsSymptomMenuOpen := true
    SyncPopupState()
    SymptomMenuGui := CreateDarkGui("증상 선택", "=== 📋 증상 / 처리유형 선택 ===", 300)

    curY := 42
    maxItems := Min(SymptomList.Length, 11)
    Loop maxItems {
        i := A_Index
        s := SymptomList[i]
        dispKey := "F" i
        SymptomMenuGui.Add("Text", "x20 y" curY, "[" dispKey "]  " s.name)
        curY += 28
    }

    ShowDarkGui(SymptomMenuGui, 300, curY, "[F1 ~ F" maxItems "] 선택   |   [Esc] 취소 / 닫기")
}

CloseSymptomMenu() {
    global IsSymptomMenuOpen, SymptomMenuGui, SymptomOwnerHwnd
    SymptomOwnerHwnd := 0
    IsSymptomMenuOpen := false
    SyncPopupState()
    if (SymptomMenuGui != "") {
        SymptomMenuGui.Destroy()
        SymptomMenuGui := ""
    }
}

SelectSymptom(num) {
    global SymptomList, Step3Context
    if (num < 1 || num > SymptomList.Length)
        return

    selected := SymptomList[num]
    CloseSymptomMenu()

    if (Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
        ProcessStep3_Part2_Symptom(selected)
}

; ==========================================================
; [팝업 단축키 허용 여부 판별 및 통합 라우터]
; F1~F11은 상단 메인 핫키($F1~$F11)에서 단일 경로로 RoutePopupKey()에 직결되며,
; 팝업이 열려 있을 때의 Esc 닫기만 #HotIf로 깔끔하게 처리 (중복 핫키 정의 0건)
; ==========================================================
IsPopupHotKeyAllowed() {
    global IsAnyPopupOpen
    return IsAnyPopupOpen
}

#HotIf IsPopupHotKeyAllowed()
$F5:: RoutePopupKey("F5")
$F5 up:: return
$F12:: RoutePopupKey("F12")
$F12 up:: return
Esc:: RoutePopupEsc()
#HotIf

RoutePopupKey(k) {
    if (IsWinLockMenuOpen) {
        Switch k {
            Case "F1": RegisterLockedWindow("main")
            Case "F2": RegisterLockedWindow("softphone")
            Case "F6": CloseWinLockMenu()
        }
    } else if (IsSendOptionMenuOpen) {
        Switch k {
            Case "F1":
                CloseSendOptionMenu()
                ExecuteStep4_SendMessage(true, false)
            Case "F2":
                CloseSendOptionMenu()
                ExecuteStep4_SendMessage(false, false)
            Case "F3":
                CloseSendOptionMenu()
                ExecuteStep4_SendMessage(true, true)
            Case "F4":
                CloseSendOptionMenu()
                ExecuteStep4_SendMessage(false, true)
        }
    } else if (IsRecommendMenuOpen) {
        Switch k {
            Case "F1": ProcessRecommendSelect(1)
            Case "F2": ProcessRecommendSelect(2)
            Case "F3": ProcessRecommendSelect(3)
            Case "F4": ProcessRecommendSelect(4)
        }
    } else if (IsSymptomMenuOpen) {
        if RegExMatch(k, "^F(\d+)$", &mIdx)
            SelectSymptom(Integer(mIdx[1]))
    } else if (IsMenuOpen) {
        HistoryPick(k)
    } else if (IsResetConfirmMenuOpen) {
        Switch k {
            Case "F1":
                CloseResetConfirmMenu()
                ResetSessionVariables()
                Tip("🧹 [변수 삭제] 상담 데이터가 초기화되었습니다!", 2000)
            Case "F2":
                CloseResetConfirmMenu()
                Tip("💾 [변수 유지] 현재 상담 데이터가 보존됩니다.", 1500)
        }
    }
}

RoutePopupEsc() {
    if (IsWinLockMenuOpen) {
        CloseWinLockMenu()
    } else if (IsSendOptionMenuOpen) {
        CloseSendOptionMenu()
        Tip("❌ 발송업무 취소됨", 1000)
    } else if (IsRecommendMenuOpen) {
        CloseRecommendMenu()
        Tip("❌ 추천 선택 취소됨", 1000)
    } else if (IsSymptomMenuOpen) {
        global Step3Context
        CloseSymptomMenu()
        RestoreStep3Clipboard()
        Step3Context := {}
        Tip("❌ 취소됨", 1000)
    } else if (IsMenuOpen) {
        CloseHistoryMenu()
    } else if (IsResetConfirmMenuOpen) {
        CloseResetConfirmMenu()
    }
}

; ==========================================================
; [증상 목록 및 발송 문구 관리] 외부 '증상목록.txt' & '발송문구.txt' 실시간 동기화
; ==========================================================
LoadSymptomList() {
    global SymptomList, SymptomListFile, SymptomListStamp

    if !FileExist(SymptomListFile) {
        defaultSymptoms :=
        (
        "# ==========================================================
# [세일즈포스 접수증상(소) 선택 목록]
# 형식: 팝업표시명 = 검색키워드
# (F2 실행 후 증상 선택 팝업의 [F1] ~ [F11] 항목으로 자동 반영됩니다)
# ==========================================================
계약 관련 = 계약 관련
결제 방법 = 결제 방법
케어십 해지 = 케어십 해지
계약 해지/반환 = 계약 해지/반환
명의 변경/상이 = 명의 변경
유지 관리 = 유지 관리
"
        )
        try FileAppend(defaultSymptoms, SymptomListFile, "UTF-8")
    }

    stamp := SafeGetFileStamp(SymptomListFile)
    if (stamp != "" && stamp == SymptomListStamp && SymptomList.Length > 0)
        return

    parsed := []
    try {
        Loop Parse, FileRead(SymptomListFile, "UTF-8"), "`n", "`r" {
            line := Trim(A_LoopField)
            if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
                continue
            if (eqPos := InStr(line, "=")) {
                dispName := Trim(SubStr(line, 1, eqPos - 1))
                kw       := Trim(SubStr(line, eqPos + 1))
                if (dispName != "")
                    parsed.Push({ name: dispName, keyword: (kw != "" ? kw : dispName) })
            } else {
                parsed.Push({ name: line, keyword: line })
            }
        }
    }

    if (parsed.Length > 0) {
        SymptomList := parsed
        SymptomListStamp := stamp
    }
}

LoadSendMessageTemplate() {
    global SendTitleText, SendContentText, SendMessageFile, SendMessageStamp

    if !FileExist(SendMessageFile) {
        defaultMsg := "# ==========================================================`n"
                    . "# [F3 발송업무 자동 입력 제목 & 본문 설정 파일]`n"
                    . "# ==========================================================`n"
                    . "[제목]`n" SendTitleText "`n`n[내용]`n" SendContentText "`n"
        try FileAppend(defaultMsg, SendMessageFile, "UTF-8")
    }

    stamp := SafeGetFileStamp(SendMessageFile)
    if (stamp != "" && stamp == SendMessageStamp)
        return

    try {
        raw := FileRead(SendMessageFile, "UTF-8")
        mode := ""
        newTitle := ""
        newBody  := ""
        isFirstBody := true

        Loop Parse, raw, "`n", "`r" {
            line := A_LoopField
            trimmed := Trim(line)
            if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
                continue
            if (trimmed == "[제목]") {
                mode := "title"
                continue
            }
            if (trimmed == "[내용]") {
                mode := "body"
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

        if (newTitle != "")
            SendTitleText := newTitle
        if (Trim(newBody, " `t`r`n") != "")
            SendContentText := RTrim(newBody, "`r`n")
        SendMessageStamp := stamp
    }
}

; ==========================================================
; [이력셋 템플릿 관리] 외부 '이력셋.txt' 파싱 & 파일 변경 감지 캐싱
; ==========================================================
LoadHistoryTemplates() {
    global HistoryTemplates, HistoryTemplateFile, HistoryTemplateStamp

    if !FileExist(HistoryTemplateFile) {
        HistoryTemplates := Map()
        HistoryTemplateStamp := ""
        return
    }

    ; [캐시] 파일 수정 시각이 그대로면 재파싱 생략
    stamp := SafeGetFileStamp(HistoryTemplateFile)
    if (stamp != "" && stamp == HistoryTemplateStamp && HistoryTemplates.Count > 0)
        return

    static legacyKeyMap := Map(
        "1", "F1", "2", "F2", "3", "F3", "4", "F4", "5", "F5", "6", "F6",
        "7", "F7", "8", "F8", "9", "F9", "10", "F10", "11", "F11", "12", "F12"
    )

    result := Map()
    try {
        fileText := FileRead(HistoryTemplateFile, "UTF-8")
        currentKey := "", currentTitle := "", currentBody := "", isFirstBodyLine := true

        Loop Parse, fileText, "`n", "`r" {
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
            }
        }

        if (currentKey != "") {
            b := Trim(currentBody, "`r`n")
            result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
        }
    }

    HistoryTemplates := result
    HistoryTemplateStamp := stamp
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

    ; 기본 fallback (이력셋.txt에 해당 키가 없을 때)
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

PasteTemplateText(text) {
    global PrevHwnd
    if (text == "")
        return

    clipBakText := A_Clipboard
    clipBakAll  := ClipboardAll() ; 1) 붙여넣기 전 클립보드 듀얼 백업

    Sleep(80)                   ; 2) 팝업 닫힘 후 작업창 포커스 안착 여유 대기
    ActivateWin(PrevHwnd, 1)

    ReleaseModifiers(50)        ; 3) 물리 보조키 완전 해제

    A_Clipboard := text         ; 4) 클립보드 주입 & 시스템 체인 등록 여유 대기
    ClipWait(0.8)
    Sleep(100)

    Send("^v")                  ; 5) 확실하고 깊은 붙여넣기
    Sleep(350) ; [여유 대기] 브라우저/에디터가 클립보드 본문을 100% 읽어들일 때까지 대기 (350ms)

    SafeRestoreClipboard(clipBakAll, clipBakText) ; 6) 이전 클립보드 무손실 안전 복구
}

; ==========================================================
; [제품군 매핑 테이블 관리] 외부 '제품매핑.txt' 파싱 & 파일 변경 감지 캐싱
; ==========================================================
LoadProductMap() {
    global ProductMap, ProductMapFile, ProductMapStamp

    ; 매핑 파일이 없으면 기본 파일 자동 생성
    if !FileExist(ProductMapFile) {
        defaultContent :=
(
"# ==========================================================
# [세일즈포스 제품군 검색 매핑 테이블]
# 형식: 제품군	검색단어	제품중위치	제품소위치
# (구분자는 탭, 공백, '=', ',' 모두 지원합니다. 순번 미입력시 기본 1)
# ==========================================================
TV	TV	1	1
건조기	의류건조기	1	1
공기청정기	공기청정기	1	1
김치냉장고	김치냉장고	1	1
무선청소기	청소기	1	1
복합로봇청소기	청소기	1	2
상냉장	냉장고	2	1
스탠바이미	TV	1	7
안마의자	안마의자	1	1
얼음정수기냉장고	냉장고	2	3
워시타워(세탁기)	워시타워	1	1
전기레인지	전기레인지	1	1
정수기	정수기	1	1
통돌이	세탁기	1	2
광파오븐	광파오븐	1	1
"
)
        FileAppend(defaultContent, ProductMapFile, "UTF-8")
    }

    ; [캐시] 파일 수정 시각이 그대로면 재파싱 생략
    stamp := SafeGetFileStamp(ProductMapFile)
    if (stamp != "" && stamp == ProductMapStamp && ProductMap.Count > 0)
        return

    result := Map()
    try {
        Loop Parse, FileRead(ProductMapFile, "UTF-8"), "`n", "`r" {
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
            if (k == "")
                continue

            midCat := (parts.Length >= 2 && Trim(parts[2]) != "") ? Trim(parts[2]) : k
            midIdx := 1
            subIdx := 1

            if (parts.Length >= 4) {
                ; 4열: 제품군, 검색단어, 제품중위치, 제품소위치
                midIdx := ToIndex(parts[3], 1)
                subIdx := ToIndex(parts[4], 1)
            } else if (parts.Length == 3) {
                ; 3열: 제품군, 검색단어, 제품소위치
                subIdx := ToIndex(parts[3], 1)
            }

            result[k] := { mid: midCat, midIndex: midIdx, subIndex: subIdx }
        }
    }

    ProductMap := result
    ProductMapStamp := stamp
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
    return { mid: (rawName != "" ? rawName : "정수기"), midIndex: 1, subIndex: 1 }
}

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

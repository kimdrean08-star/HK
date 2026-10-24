#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [구성]  업무 PC에는 아래 두 파일을 같은 폴더에 둡니다 (각각 전체 복사 -> 붙여넣기)
;  - HK.ahk               : 모든 코드 (기본 설정 / 단축키 / 공통 코드 파트 1~8)
;                          (업무 PC 파일 이름 HK.ahk - 2026-10-22 사용자 확인 / 개발 PC 원본 이름은 salesforce_auto_v6.ahk = 이 파일)
;                          -> 6.3.0부터 업무 PC로는 이 원본이 아니라 주석·빈 줄·들여쓰기를 뺀 배포본 '배포\HK.ahk'를 전체 복사 (2026-10-23 사용자 요청 -
;                             원본이 커서 복사가 무거움 / 개발 PC에서 배포본_만들기.ps1로 만듦 / 업무 PC 오류 창의 줄 번호는 배포본 기준)
;                          -> 코드는 이 원본에서만 고침 (Ctrl+F 로 "## [파트" 검색하면 각 파트로 이동)
;  - HK_설정.txt          : 설정 (제품매핑/증상목록/이력셋/발송문구) - 일반 텍스트, 코드 업데이트 때 그대로 둠
;  ※ 버전: 아래 [전역 변수]의 ScriptVersion (세 자리 '판.기능.수정') - 시작 툴팁·로그 파일 이름에 찍힘 (2026-10-22 사용자 요청)
;                          (v5의 HK_설정_v5.txt 와 내용·형식이 같음 - 그 내용을 이 이름으로 복사해 두면 됨)
;  ※ hud_config.ini 는 실행 중 자동으로 만들어지는 상태 저장 파일 (v4·v5와 같은 폴더면 창 등록·세션 정보 공유)
;     (이 폴더에 쓸 수 없으면 hud_config.ini 와 logs 는 %AppData%\SalesforceAuto 에 만들어짐)
;  ※ v6 정리 (v5 대비): 추정 좌표 보조 클릭 4곳 제거(찾지 못하면 안내 후 중단) / Ctrl+F6 자가 진단 제거
;     / 옛 Alt 단축키(Alt+` · Alt+1~4) 제거 (Alt+Q 창 등록은 유지) / 쓰지 않는 함수·옛 설정 형식 호환 코드 제거
;  ※ HK_설정.txt [옵션] 구역 (선택 - 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로))
;     - 없어도 됨 (구역이 없으면 경고 없이 아래 기본값 = 예전 코드 값 그대로)
;       (단, 구역 줄 없이 옵션 줄만 있으면 확인창으로 알림 - 아래 '구역 줄은 반드시 함께' 참고)
;     - (6.3.0부터 업무 PC의 배포본 HK.ahk에는 이 안내와 아래 견본 줄이 없음 - 견본은 개발 PC의 이 원본에서 받아 붙임 - 예전 v6_개선사항.md 2-3은 git 기록에)
;     - 쓰려면 업무 PC의 HK_설정.txt 맨 위, 첫 '===== [제품매핑] =====' 줄 바로 위에 아래 줄들을
;       '===== [옵션] =====' 줄과 함께 직접 붙여 넣고 '줄 맨 앞의 ;'를 지운 뒤 값만 고침 (앞 공백은 있어도 됨)
;       (위치·구역 줄 안내 고침 - 검토 지적 #16 2026-10-22 / 예전 안내: 'HK_설정.txt 맨 아래에 붙여 넣기')
;       ※ '===== [옵션] =====' 줄은 반드시 함께 (빼거나 ;를 못 지우거나 '=' 개수를 틀리면 옵션 줄이 적용되지 않음)
;         - 맨 아래(발송문구 뒤)에 붙이면 구역 줄이 틀렸을 때 옵션 줄이 발송문구 본문에 섞여 고객 문자에 들어갈 수 있었음
;         - 맨 위(첫 구역 줄 위)면 구역 줄이 틀려도 그 줄들은 무시될 뿐 다른 구역으로 새지 않음
;         - 어느 쪽이든 구역 줄 없이 옵션 줄이 보이면 확인창으로 알리고, 발송문구에 옵션 줄·코드가 섞이면 F3는 입력 전에 멈춤
;       (바꾸지 않을 줄은 넣지 않아도 됨 - 빠진 키는 기본값 / 구역 줄은 빼면 안 됨)
;       (설정 파일 전체를 개발 PC 사본으로 덮어쓰지 않음 - 업무 PC에서 고친 매핑이 사라짐)
;     - 형식: '키 = 값' 한 줄에 하나 / # 으로 시작하는 줄과 빈 줄은 무시 / 저장하면 다음 사용 때 반영 (F12 새로고침 없이)
;     - 다시 읽는 때: 스크립트 시작(F12 새로고침 포함) · F1~F4 작업 시작 · 선택 팝업이 뜰 때 (검토 지적 #21 2026-10-22)
;       (저장한 순간에 바로 바뀌지 않음 - 저장 뒤 F8로 HUD를 다시 켜는 것만으로도 다시 읽지 않음 / 다음 F키 작업·팝업 때 바뀜)
;     - 모르는 키·숫자가 아닌 값·범위 밖 숫자는 확인창으로 알리고 기본값
;       (범위 밖 숫자도 기본값 - 개선사항 2-3 '값이 이상하면 기본값'대로, 검토 지적 #22 2026-10-22 / 예전: 범위 끝 값으로 맞춤)
;     ===== [옵션] =====
;     # 선택 팝업 불투명도 (120~255, 기본 225 / 낮을수록 뒤 화면이 더 비침) - 다음 팝업부터
;     팝업투명도 = 225
;     # HUD 불투명도 (60~255, 기본 170) - 다음 F키 작업·팝업 때 적용 (F12 없이)
;     HUD투명도 = 170
;     # F2 저장 뒤 '상담 결과 추천' 창을 기다리는 시간 (초, 5~120, 기본 20) - 다음 감시부터
;     추천대기초 = 20
;     # 제품군을 못 읽었을 때 쓰는 제품 검색어 (기본 정수기 / 비워 두면 기본) - 다음 F2부터
;     기본검색어 = 정수기
;     # 실행 로그 (켜기 / 끄기 - 이 줄이 있으면 hud_config.ini [Debug] Log보다 우선, 없으면 hud_config.ini 값) - 다음 F키 작업·팝업 때 적용 (F12 없이)
;     #  (끄기면 스크립트 시작 때도 로그 파일에 쓰지 않음)
;     로그 = 켜기
;     # 실행 로그 보관 일수 (1~365, 기본 14) - 다음 정리(스크립트 시작·F12 새로고침) 때
;     로그보관일 = 14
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
    global IsMacroRunning, IsConfirming, SessionDirty, MacroName, F2Prog
    try BlockInput("MouseMoveOff")
    ToolTip()
    ; 오류 위치: 파일 분리(lib\*.ahk) 이후 줄 번호만으로는 위치를 알 수 없으므로 파일 이름도 함께 기록
    errFile := ""
    try SplitPath(thrown.File, &errFile)
    ; [오류 맥락] 개선사항 5번 ⑤ (2026-10-22 사용자 요청: 추천대로) - 어느 작업·단계에서, 어떤 함수 호출 경로로 난 오류인지 한 줄로
    ;  - 작업: 실행 중 매크로 이름 (IsMacroRunning일 때만 - 끝난 매크로 이름이 남아 있어도 섞지 않음)
    ;    ※ 매크로 진행 중 끼어든 타이머 스레드의 오류면 '작업'은 그 매크로 이름 -> 실제 위치는 아래 스택으로 확인
    ;    ※ F2 1부 사전 단계 오류는 catch에서 EndMacro 뒤 다시 던져 여기서는 작업이 비어 있음
    ;      -> 바로 앞 'ERR  사전 단계 오류 맥락 / 작업 [..]' 줄에 남김 (ProcessStep3_Salesforce - 검토 지적 #25·#39 2026-10-22)
    ;  - 단계: 매크로 이름이 F2로 시작할 때만 F2Prog.cur (F1·F3에서 난 오류에 이전 F2의 단계가 섞이지 않도록)
    ;  - 스택: thrown.Stack 앞 4줄에서 '[함수 이름] (줄 번호)'만 (ErrStackBrief - 파일 경로·코드 내용·Extra는 넣지 않음: 값이 들어갈 수 있음)
    ;  - thrown이 객체가 아니면(throw "문자열" 등) Stack이 없으므로 맥락(작업·단계)만 붙임
    ;  - 오류 객체가 아닌 객체(Message 등이 없음)를 던졌을 때 메시지 부분을 읽다 실패해 ERR 줄이 통째로 빠지지 않도록 따로 처리
    ctx := "", stk := ""
    try ctx := MacroCtxText(IsMacroRunning ? MacroName : "", (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : "")
    if (IsObject(thrown) && HasProp(thrown, "Stack"))
        try stk := ErrStackBrief(thrown.Stack, 4)
    msgPart := ""
    if IsObject(thrown) {
        try msgPart := thrown.Message " | " thrown.What " | " errFile " " thrown.Line "줄"
        catch
            msgPart := "(오류 객체 아님: " Type(thrown) ")"
    } else
        msgPart := String(thrown)
    try Log("ERR  " msgPart " (mode=" mode ")" (ctx != "" ? " / " ctx : "") (stk != "" ? " / 스택 " stk : ""))
    ; 계속 진행 가능한 오류(mode = "Return": 오류창에서 '계속' 선택 시 매크로가 이어서 실행됨)는 플래그 유지
    ; (플래그를 풀면 실행 중인 매크로의 SafeClick만 거부되고 뒤따르는 키 입력은 그대로 나가는 사고 위험)
    if (mode != "Return") {
        IsMacroRunning := false
        IsConfirming   := false
        if (IsSet(SessionDirty) && SessionDirty)   ; 매크로 진행 중 미뤄 둔 세션 상태 기록 (EndMacro 없이 끝나는 경로)
            SessionDirty := false, SaveSessionState()
    }
    return false
}

; ==========================================================
; [전역 변수 - 최상단 일괄 선언 (슈퍼글로벌)]
; ==========================================================
; [버전] 2026-10-22 사용자 요청 - 업무 PC로 넘기는 코드를 바꿀 때마다 올림 (세 자리 '판.기능.수정', 사용자 선택)
;  - 판: v6 -> v7 같은 새 판 / 기능: 기능 추가·동작 변경 / 수정: 작은 고침 (동작은 같음)
;  - 바꿀 곳은 이 한 줄뿐: 시작 안내 툴팁·로그 시작 줄·로그 파일 이름(logs\auto_날짜_v버전.log)에 함께 찍힘
;    -> 업무 PC에서 F12 뒤 툴팁·로그로 '지금 도는 코드가 어느 판인지' 바로 확인
;  - 버전마다 바뀐 것과 업무 PC에서 확인할 로그 줄은 개발 PC의 버전기록.md에 (업무 PC에는 두지 않음)
;  - [배포본] 2026-10-23 사용자 요청 - 업무 PC로는 이 파일 대신 주석·빈 줄·들여쓰기를 뺀 배포\HK.ahk를 옮김 (같은 버전 번호)
;    -> 이 파일을 고친 뒤 개발 PC에서 배포본_만들기.ps1로 다시 만듦 (배포본은 직접 고치지 않음)
global ScriptVersion        := "6.3.0"

; 외부 데이터 파일 경로 (Rule 6: 데이터와 로직의 철저한 분리)
global WorkFilePath         := A_Desktop "\업무.txt"
global SettingsFile         := A_ScriptDir "\HK_설정.txt"   ; 설정 파일(제품매핑/이력셋/증상목록/발송문구, 일반 텍스트 - #Include 하지 않고 읽기만)
global HudIniFile           := A_ScriptDir "\hud_config.ini"

; [단계별 실행 로그] logs\auto_YYYYMMDD_v버전.log (14일 보관 / hud_config.ini [Debug] Log=0 으로 끄기)
;  - 파일 이름에 버전(ScriptVersion)을 넣음 (2026-10-22 사용자 요청 - 버전별로 로그를 나눠 어느 판의 기록인지 바로 보이게)
;  - HK_설정.txt [옵션] 구역에 '로그'·'로그보관일' 줄이 있으면 그 값이 우선 (개선사항 2-3 - ApplyOptions)
global LogDir               := A_ScriptDir "\logs"
global LogEnabled           := true
global LogEnabledIni        := true   ; hud_config.ini [Debug] Log 값 ([옵션] '로그' 줄이 없을 때 쓰는 값 - 시작할 때 1번 읽음)
global LogKeepDays          := 14     ; 로그 보관 일수 (기본 14 - [옵션] 로그보관일 / 시작할 때 CleanupOldLogs가 씀)

; [업무.txt 전용 메모장 창 식별] 파일명 기준 (GetWorkNotepadHwnd에서 "업무.txt - 메모장" / "업무 - 메모장" 제목만 정확히 매칭)
SplitPath(WorkFilePath, &WorkFileName, , , &WorkFileNameNoExt)

; [계약번호 유효성 패턴] 7~10자리 숫자 + 0으로 시작 불가 (국내 전화번호는 항상 0으로 시작하므로 원천 배제)
;  -> 계약번호가 항상 8자리라면 "^[1-9]\d{7}$" 로 더 엄격하게 조정 가능
global ContractNoPattern    := "^[1-9]\d{6,9}$"
global DummyContractNo      := "12345678"

; 외부 설정 파일 파싱 결과 (ConfigFile이 파일 변경 시에만 다시 읽어 갱신)
global ProductMap           := Map()
global HistoryTemplates     := Map()
global DefaultSearchTerm    := "정수기"   ; 제품군을 못 읽었을 때 쓰는 제품 검색어 (기본 '정수기' - [옵션] 기본검색어 / GetProductInfo)
global Configs              := ""   ; 시작 초기화에서 ConfigFile 5개 등록 (Option(선택 구역 [옵션]) / Product / History / Symptom / Send)

; 팝업 및 워크플로우 컨텍스트 (단일 PopupManager 클래스로 팝업 상태 통합 관리)
global PrevHwnd               := 0    ; F4 이력셋/변수 팝업을 열 때의 작업 창 (이력셋·변수 붙여넣기 공통 - v5의 VarPrevHwnd는 항상 같은 값이라 합침)
global Step3Context           := {}

; [상담 세션 전역 변수]
global CurrentCustomerName  := ""  ; 고객명
global CurrentPhoneNumber   := ""  ; 인입번호
global CurrentArsType       := ""  ; ARS 구분
global CurrentContractNo    := ""  ; 계약번호
global CurrentProductGroup  := ""  ; 제품군
; [통화 연결 때 '이전 고객 화면' 판단 기준] (빠른 모드 F1에서 화면 번호가 이 값들과 같으면 아직 이전 고객으로 보고 기록하지 않음)
;  - LastRecordedPhone: 마지막으로 F1이 기록한 인입번호 - 변수삭제(ResetSessionVariables)로 지우지 않음 (상태 파일에 유지)
;  - CallWaitBasePhone: F1 콜대기를 누르기 직전 상담 창에 보이던 인입번호 (1번 탭이 앞에 있을 때만 읽힘 / 기록 성공 시 비움)
global LastRecordedPhone    := ""
global CallWaitBasePhone    := ""

; 클립보드 원본 백업 (F2 1부 -> 2부 구간 유지 및 F3 무손실 복원용)
global Step3ClipBak         := ""
global Step3ClipBakAll      := ""   ; 텍스트가 없는 클립보드(이미지 등)일 때만 바이너리 백업
global Step4ClipBakText     := ""
global Step4ClipBakAll      := ""
global LastPasteTick        := 0    ; 마지막 붙여넣기(^v)를 보낸 시각 - ^v 직후 비상 중지면 크롬·메모장이 클립보드를 읽을 때까지 복원을 잠시 미룸
; [눌러 둔 키 떼기] 스크립트가 키를 누른 채 잠깐 기다리는 동안(F2 엑셀 오른쪽 셀 이동 40ms) 그것을 떼는 함수
;  (예전 SafeClick 마우스 누름 85ms에도 썼으나 백그라운드 클릭으로 바꾸며 마우스 누름은 없어짐)
;  - 그 사이 비상 중지되면 끊긴 스레드가 다시 실행되지 않아(새로고침 대기) 떼는 입력이 영영 안 나감 -> EmergencyStopMacro가 새로고침 전에 대신 실행
;  - 평소에는 "" (누르기 직전에 넣고 뗀 직후 비움)
global PendingRelease       := ""

; 실시간 미니 HUD
global HudGui               := ""
global HudTextCtrl          := ""
global HudAlpha             := 170   ; HUD 불투명도 (기본 170 - [옵션] HUD투명도 / CreateHudGui·SetHudVisible·ApplyOptions)

; 전담 상담 세일즈포스 크롬 창 고정 ID (Lock-on)
global TargetChromeHwnd     := 0

; 소프트폰(LGE 서비스 Softphone) 전용 크롬 창 고정 ID (시작 시 등록 안내 또는 Alt+Q -> [F2]로 등록)
global SoftphoneChromeHwnd  := 0

; F1 콜 대기 -> 통화중 감시 상태
global IsWaitingCall        := false
global WaitCallStartTick    := 0
global WatchCallPeriod      := 200  ; 통화 연결 감시 현재 주기(ms) - 소프트폰 스캔 시간에 맞춰 조정 (StartSoftphoneCallWatcher에서 200으로 되돌림)
global CallDeferNoticed     := false ; 통화 연결을 감지했지만 선택 팝업·확인창 때문에 기록을 미룬다는 안내를 이번 콜대기에서 이미 했는지
global CallDeferPending     := false ; 이번 콜대기에서 통화 연결 기록을 미룬 적이 있는지 (미루는 사이 통화가 끝나도 팝업이 닫히면 화면 기준으로 1회 기록)
; [콜대기 Esc 두 번 취소 · 소프트폰 계속 대기] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A + 소프트폰 계속 대기)
;  - CallWaitEscTick: 콜대기 중(매크로 진행 중 아님) 마지막으로 누른 Esc 1번의 시각(A_TickCount) / 0 = 없음
;    -> 0.5초 안에 두 번째 Esc가 오면 대기 취소 (CallWaitEsc / IsEscDoublePress) / 감시 시작·끝(Start/StopSoftphoneCallWatcher)에서 0으로 비움
;       (길게 누를 때의 키 반복은 첫 Esc도 두 번째 Esc도 아님 - 아래 EscHeldTick, 검토 지적 #5)
;  - CallWaitSoftMissing: 감시 중 소프트폰 창을 못 찾는 상태인지 (못 찾아도 감시를 끝내지 않고 창이 다시 보일 때까지 1초마다 확인 - WatchSoftphoneCall)
;  - CallWaitSoftMissTick: 이번에 못 찾기 시작한 시각 (다시 찾았을 때 로그에 '못 찾은 시간(초)'만 남김)
;  - CallWaitSoftHwnd: [소프트폰 창 바뀜 안내] 검토 지적 #9 (2026-10-22) - 이번 콜대기에서 감시하던 소프트폰 창의 핸들 / 0 = 아직 없음
;    -> 못 찾았다가 다시 찾은 창의 핸들이 이것과 다르면(새로 연 창 등) '콜대기·업무예약 상태를 확인해 주세요' 툴팁만 띄움 (클릭 없음)
;    -> 감시 시작(StartSoftphoneCallWatcher)에서 콜대기를 누른 창으로, 끝(Stop)에서 0으로 / 그 밖에는 다시 찾은 창으로만 바꿈
;       (시작 때 0이면 첫 감시 틱에서 찾은 창으로 - WatchSoftphoneCall)
;  - EscHeldTick: [Esc 키 반복 구분] 검토 지적 #5 (2026-10-22) - Esc를 누른 채인 동안 마지막으로 들어온 Esc 누름 신호의 시각(A_TickCount) / 0 = 뗀 상태
;    -> Esc를 떼지 않고 누르고 있을 때 Windows가 보내는 키 반복 입력을 콜대기 '두 번째 Esc'로 세지 않도록 (~*Esc에서 기록 / ~*Esc up에서 0으로)
; [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 소프트폰 아래쪽 상태 글자: 평소 '후처리' -> 콜대기를 누르면 '대기' -> 전화가 오면 '통화중'
;  (업무 PC uia_test F10 실측 2026-10-22: 상태 글자는 글자 요소(50020) 하나, 화면 안, 부모 slds-size_1-of-12 칸(132x39)
;   - '후처리' 3자 창 기준 205,124 37x17 / '대기' 2자 같은 자리 205,124 25x17 (왼쪽 맞춤) / 사용자가 소프트폰에서 대기를 취소하면 '후처리'로 돌아감)
;  - CallWaitSawWait: 이번 콜대기에서 상태 글자 '대기'를 본 적이 있는지 (콜대기를 누른 직후 아직 '후처리'인 동안을 취소로 보지 않도록)
;  - CallWaitAfterCnt: '대기'를 본 뒤 '후처리'만 보인 감시 횟수 (연달아 2번이면 대기가 취소된 것으로 보고 감시 끝 - CallWaitCancelStep)
;  - CallWaitStatusLogged: '대기'를 5초 동안 못 봤다는 로그를 이번 콜대기에서 이미 남겼는지 (1번만 - 이 감지가 동작하지 않는 화면인지 업무 PC 로그로 확인)
;  -> 셋 다 감시 시작·끝(Start/StopSoftphoneCallWatcher)에서 비움
global CallWaitEscTick      := 0
global CallWaitSoftMissing  := false
global CallWaitSoftMissTick := 0
global CallWaitSoftHwnd     := 0
global CallWaitSawWait      := false
global CallWaitAfterCnt     := 0
global CallWaitStatusLogged := false
global EscHeldTick          := 0
; 통화 연결 감지 후 화면이 아직 직전 고객이거나(kind "samePhone") 인입번호가 아직 안 보일 때(kind "noPhone") 백그라운드 재확인 상태 (약 10초)
global StaleRecheck         := { active: false, hwnd: 0, shownPhone: "", startTick: 0, checks: 0, kind: "samePhone" }

; 매크로 동작 실행 상태 플래그 (Esc 비상 중지용) - BeginMacro / EndMacro로만 켜고 끔
global IsMacroRunning       := false
global MacroName            := ""   ; 실행 중 매크로 이름 (로그용)
global MacroStartTick       := 0    ; 실행 시작 시각 (소요시간 로그용)
global SessionDirty         := false ; 매크로 진행 중 미뤄 둔 세션 상태(hud_config.ini) 기록이 있음 -> EndMacro에서 한 번에 기록
global BgStopNote           := ""    ; 백그라운드 클릭 실패로 멈출 때 안내에 덧붙일 '이미 끝난 일' (예: F1 업무.txt 기록 끝남 - BeginMacro에서 지움)
; [안내창 뒤 비상 중지의 원래 원인] 검토 지적 #23 (2026-10-22) - 로그(STOP 줄)만 바꿈, 중지 동작·순서는 그대로
;  - StopForFocusLost·StopForBgClickFail이 안내창(MsgBox)을 띄우기 직전에 넣음 ('포커스 잃음(클릭 뒤)' 등)
;  - 안내창이 떠 있는 동안 Esc·F12를 누르면 그 단축키가 먼저 EmergencyStopMacro("Esc")를 불러 STOP 줄 원인이 'Esc'로 남고,
;    원래 원인을 넘기는 호출은 새로고침 대기 때문에 끝내 실행되지 않음 -> EmergencyStopMacro가 이 값을 보고 원래 원인을 기록
;  - 비상 중지는 언제나 새로고침으로 끝나므로 따로 지우지 않음 (다음 실행은 "" 에서 시작)
global StopCausePending     := ""

; [클릭 방식] 백그라운드 클릭 (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않음)
;  - 크롬: 그 좌표의 화면 요소에 UIA 동작(크롬의 클릭 동작·입력칸 포커스)을 보냄 (SafeClick -> UIAHelper.ClickAt)
;  - 업무.txt 메모장: 본문을 누르지 않고 본문 칸에 포커스 (WriteToNotepad)
;  - [검증 단계] 못 하면 마우스로 대신하지 않고 안내 후 멈춤 / 예전 마우스 클릭 코드는 지움 (사용자 요청 2026-10-22 - 필요하면 커밋 c695e9e 참고)
;    (작업 단위 마우스 위치 기억·복귀(커밋 c695e9e의 RememberMouseHome)는 포인터를 움직이지 않으므로 뺌)

; F2 계약번호 확인창(MsgBox) 표시 중 플래그 (매크로 실행 상태는 유지한 채 Esc만 확인창 취소로 통과)
global IsConfirming         := false

; 마지막 툴팁 문구·표시 시간 (Tip에서 기록 - F2 중단 안내에 진행 단계를 덧붙일 때 사용)
global LastTip              := { msg: "", ms: 0 }
; F2 진행 단계 기록 (1부 시작 때 초기화, 2부는 이어서 기록 / 단계 이름만 - 개인정보 없음) -> F2Step / F2ShowAbortNotice
global F2Prog               := { done: [], cur: "", work: false, note: "" }

; 상담 결과 추천 모달 감시 시작 시각 / 최대 감시 시간 (넘으면 자동 종료)
;  - 추천 창은 'AI 추천'을 누르고 약 6.7초 뒤 뜸(실측) / 안 뜰 때도 있음 -> 감시는 저장 뒤 20초까지만 (사용자 요청: 120초는 너무 김)
;  - [옵션] 추천대기초로 바꿀 수 있음 (개선사항 2-3) -> RecommendWaitSec에 두고 감시를 시작할 때(StartRecommendWatcher) RecommendWatchMaxMs로 옮김
;    (진행 중인 감시의 한도는 그대로 - 다음 감시부터 적용)
global RecommendWatchStartTick := 0
global RecommendWatchMaxMs     := 20000
global RecommendWaitSec        := 20      ; 추천 창 대기 (초, 기본 20 - [옵션] 추천대기초)
global AiClickTick             := 0       ; F2 2부가 'AI 추천'을 마지막으로 누른 시각 (F3 도중 추천 창이 뜰 수 있는 때 판정용)
global RecShownTick            := 0       ; 추천 메뉴를 마지막으로 띄운 시각 (AI 추천 뒤 추천 창이 이미 처리 단계로 넘어갔는지)
; F2 2부가 'AI 추천'을 마지막으로 누른 계약번호 - 개선사항 12번 ② 대안 (2026-10-22 사용자 요청: 추천대로)
;  - 멈춘 뒤 다시 누른 F2가 같은 계약이고 그 클릭 뒤 추천 창이 이미 떴으면(RecShownTick > AiClickTick) 2부에서 'AI 추천'을 다시 누르지 않음 (AiReclickSkipOk)
;  - 메모리에만 둠 (상태 파일 저장 안 함 - 재시작·비상 중지 뒤에는 지금처럼 누름)
;  - 새 통화(F1이 계약번호를 지우는 곳)·변수삭제(ResetSessionVariables)·저장까지 평소처럼 끝난 2부에서 지움
global AiClickContract         := ""
global RecommendWatchActive    := false   ; 감시 중 여부 (감시를 끈 뒤 진행 중이던 틱이 주기를 다시 켜는 것 방지)
global RecommendWatchPeriod    := 350     ; 감시 현재 주기(ms) - 스캔 시간에 맞춰 조정 (StartRecommendWatcher에서 350으로 되돌림)

; 검색 도구 서랍의 직전 성공 검색 기록 (증상: 같은 검색어 + 같은 목록일 때만 재검색 생략 / 제품: 6.3.0부터 매번 검색 - 직전 다른 검색어의 목록을 새 결과로 받지 않는 데만 씀)
;  (6.3.0: 제품(중)마다 제품(소) 목록을 기억하던 SubListMemo·[SubLists]는 '이전 선택 참조 로직을 쓰지 마'(사용자 요청 2026-10-23)로 뺌 - 상태 파일의 옛 [SubLists] 구역은 읽지 않고 그대로 둠)
global LastProdSearch    := { term: "", sig: "" }
global LastSympSearch    := { term: "", sig: "" }
global RegGuide          := { active: false, startTick: 0, lastHwnd: 0, lastMissing: "" }   ; 시작 시 창 등록 안내 상태

; 증상 매핑 목록 (HK_설정.txt [증상목록] 구역과 실시간 동기화, 기본 6종 fallback)
global SymptomList := [
    { name: "계약 관련",      keyword: "계약 관련" },
    { name: "결제 방법",      keyword: "결제 방법" },
    { name: "케어십 해지",    keyword: "케어십 해지" },
    { name: "계약 해지/반환", keyword: "계약 해지/반환" },
    { name: "명의 변경/상이", keyword: "명의 변경" },
    { name: "유지 관리",      keyword: "유지 관리" }
]

; [F3 발송업무 자동 입력 제목 & 본문 (HK_설정.txt [발송문구] 구역과 실시간 동기화)]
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
; [발송문구 섞임 표시] 검토 지적 #16·#17 (2026-10-22) - HK_설정.txt [발송문구] 구역에 [옵션] 줄('팝업투명도 = …')이나 스크립트 코드 줄이 섞여 있으면
;  그 이유 글자("옵션 줄" / "스크립트 코드" / 둘 다), 없으면 "" (ParseSendMessage가 찾고 ApplySendMessage가 넣음)
;  - "" 가 아니면 F3는 크롬 창을 건드리기 전에 안내하고 멈춤 (팝업 [F1]~[F4] 모두 - 섞인 문구가 고객 문자로 나가지 않도록 / ExecuteStep4_SendMessage)
;  - 설정 파일을 고쳐 저장하면 다음 F3에서 다시 읽어 풀림
global SendMsgProblem := ""

; ==========================================================
; [스크립트 시작 초기화]
; ==========================================================
; [파일 인코딩 점검] 이 파일은 UTF-8로 저장해야 함
;  (Win10 1809 이하 메모장 기본값 ANSI로 저장하면 한글이 깨져 화면 요소 이름 비교가 모두 실패) -> 원인을 알리고 종료
;  - 안내 문구는 인코딩이 깨져도 읽히도록 ASCII(16진수 글자 코드)로 만듦 (KStr) / 설정 파일(HK_설정.txt)은 읽을 때 형식 자동 판별
if (Ord("한") != 0xD55C) {
    MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"   ; '파일 인코딩 오류'
        . A_ScriptName "`n"
        . "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
    ExitApp()
}
; [다른 버전 동시 실행 방지] v4(업무 PC 이름 HK_v2.ahk)·v5(HK_v5.ahk)가 켜져 있으면 안내 후 종료
;  (#SingleInstance는 같은 파일 이름만 정리 -> 두 버전이 단축키·Esc·통화 감시·hud_config.ini를 함께 쓰게 됨)
;  - 반환: 켜져 있는 다른 버전 이름 ("v4" / "v5") / 없으면 ""
OtherVersionRunning() {
    prevDHW := A_DetectHiddenWindows
    DetectHiddenWindows(true)                      ; 스크립트 주 창은 숨은 창
    found := ""
    try {
        for v in [["v4", "\HK_v2.ahk - AutoHotkey"], ["v4", "\salesforce_auto_v4.ahk - AutoHotkey"]      ; 업무 PC v4 / 개발 PC v4
                , ["v5", "\HK_v5.ahk - AutoHotkey"], ["v5", "\salesforce_auto_v5.ahk - AutoHotkey"]] {  ; 업무 PC v5 / 개발 PC v5
            for hw in WinGetList(v[2] " ahk_class AutoHotkey") {
                if (hw != A_ScriptHwnd) {          ; 자기 창 제외 (v6를 예전 이름으로 저장한 경우 자기 자신을 다른 버전으로 보지 않도록)
                    found := v[1]
                    break 2
                }
            }
        }
    }
    DetectHiddenWindows(prevDHW)                   ; 자동 실행 스레드 기본값이 되므로 반드시 되돌림
    return found
}
if ((otherVer := OtherVersionRunning()) != "") {
    Suspend(true)   ; 안내창이 떠 있는 동안 초기화 전 v6 단축키(나중에 설치된 훅)가 다른 버전보다 먼저 F1~F4를 가로채지 않도록
    ; 일시정지 예외(#SuspendExempt) 단축키도 끔 -> F8·F12가 v6에 먹히지 않고 다른 버전으로 전달됨 (F8이 v6 일시정지를 풀어 F1~F4를 다시 가로채지 않도록)
    ;  (~*Esc·~*Esc up은 '~'로 그대로 전달되고 이 시점에는 할 일이 없어 둠 - ~*Esc up은 Esc 눌림 표시만 지움, 검토 지적 #5)
    for hk in ["$F8", "$F12"]
        try Hotkey(hk, "Off")
    MsgBox(otherVer " 스크립트(" (otherVer == "v4" ? "HK_v2.ahk" : "HK_v5.ahk") ")가 실행 중입니다.`n두 버전을 함께 켜면 단축키·통화 감시·창 등록이 겹칩니다.`n`n"
        . "작업 표시줄 오른쪽 트레이의 " otherVer " 아이콘(H)을 오른쪽 클릭 -> Exit 로 끈 뒤 v6를 다시 실행해 주세요.`n"
        . "(" otherVer "로 돌아갈 때도 v6를 먼저 꺼 주세요)", "v6 시작 중단", "Icon! 0x40000")
    ExitApp()
}
GroupAdd("SfBrowser", "ahk_exe chrome.exe")   ; 허용 브라우저(크롬) 창 조건 "ahk_group SfBrowser" (창 등록·자동 탐색 공통 - IsBrowserExe와 같은 기준)
stateDirOk := EnsureWritableStateDir()   ; 스크립트 폴더에 쓸 수 없으면 상태 파일(hud_config.ini)·로그를 AppData로 옮김
try LogEnabledIni := (IniRead(HudIniFile, "Debug", "Log", "1") != "0")
LogEnabled := LogEnabledIni   ; [옵션] '로그' 줄이 있으면 아래 LoadOptions(ApplyOptions)가 그 값으로 바꿈
; 설정 5종(제품매핑/이력셋/증상목록/발송문구 + 선택 구역 [옵션])은 모두 HK_설정.txt 의 각 구역에서 읽음 (파일이 없으면 기본값 + 시작 시 안내)
;  (예전 '설정 4종' 문구를 [옵션]을 더한 지금에 맞게 고침 - 검토 지적 #21 2026-10-22)
;  - ConfigFile(파일, 구역 이름, 구역 읽기, 적용, 구역이 없을 때 빈 값[, 선택 구역])
;  - [옵션]은 선택 구역 (개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - 구역이 없으면 경고 없이 기본값)
;  - 여기서는 만들기만 함 (파일은 아래 Load에서 읽음 - [옵션]을 로그 정리·시작 기록보다 먼저 읽으려고 이 블록을 위로 옮김)
Configs := {
    Option:  ConfigFile(SettingsFile, "옵션",     ParseOptions,          ApplyOptions,          () => Map(), true),
    Product: ConfigFile(SettingsFile, "제품매핑", ParseProductMap,       ApplyProductMap,       () => Map()),
    History: ConfigFile(SettingsFile, "이력셋",   ParseHistoryTemplates, ApplyHistoryTemplates, () => Map()),
    Symptom: ConfigFile(SettingsFile, "증상목록", ParseSymptomList,      ApplySymptomList,      () => []),
    Send:    ConfigFile(SettingsFile, "발송문구", ParseSendMessage,      ApplySendMessage,      () => ({ title: "", body: "" }))
}
; [옵션] 먼저 읽음: 로그 켜기/끄기·보관 일수가 바로 아래 로그 정리·'스크립트 시작' 기록에 쓰이도록
;  (그래서 [옵션] 구역 형식 경고·'[옵션] 적용'·ANSI 저장 기록의 CFG 줄은 '스크립트 시작' 줄보다 앞에 남음)
;  - [옵션] '로그 = 끄기'면 시작할 때 아무 줄도 쓰지 않음 ('[옵션] 적용' 줄·ANSI 저장 기록 줄 포함 - 검토 지적 #20 2026-10-22)
;    (예전: 첫 적용 때 hud_config.ini 값(기본 켜기)으로 '적용' 줄을 먼저 쓴 뒤 꺼서, 끄기로 둬도 시작·새로고침마다 로그 파일이 생김
;     -> ApplyOptions는 처음 적용에서 끄는 경우 적용 줄을 남기지 않고, ConfigFile.Load는 ANSI 기록을 적용 뒤로 옮김)
LoadOptions()
CleanupOldLogs(LogKeepDays)   ; 보관 일수: 기본 14 ([옵션] 로그보관일) - 정리는 시작할 때(F12 새로고침 포함)만
Log("==== 스크립트 시작 (v" ScriptVersion ", AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")
if (!stateDirOk)
    Log("CFG  스크립트 폴더에 쓸 수 없어 상태 파일·로그를 AppData에 저장 (%AppData%\SalesforceAuto)")   ; 사용자 폴더 경로는 기록하지 않음
for cfg in [Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
    cfg.Load()
if !FileExist(SettingsFile) {           ; 설정 파일이 없으면 기본값으로 계속 + 시작 직후 확인창으로 안내 (타이머로 띄워 시작 초기화는 멈추지 않음)
    Log("CFG  설정 파일(HK_설정.txt) 없음 -> 기본값으로 동작")
    ConfigNotice.SetMissing()
}
wasStopped := LoadSessionState()
CreateHudGui()
if (wasStopped)
    Tip("🛑 [비상 중지] 매크로가 즉시 중단되었습니다!", 2000)
else if (A_ScreenDPI != 96)
    ; 화면 기준(서랍 판정·목록 열 범위·AI 추천 영역)은 배율로 환산 / v6는 위치를 추정해 누르는 보조 클릭이 없음 (화면에서 찾은 요소만 누름)
    ;  - 크롬 창이 시스템 배율과 다른 모니터에 있거나 웹 화면 배율이 지원 범위 밖이면 클릭 전에 안내 후 중단 (CheckClickEnv)
    Tip("ℹ️ [v" ScriptVersion "] 디스플레이 배율 " Round(A_ScreenDPI / 96 * 100) "% PC입니다. 화면 기준을 배율에 맞춰 환산해 동작합니다.`n(처음 몇 번은 결과를 직접 확인해 주세요)", 6000)
else
    Tip("✅ [v" ScriptVersion "] 가동 준비 완료 (F1:인입추출, F2:상담입력, F3:발송업무, F4:이력셋/변수, F8:일시정지+HUD, F12:새로고침, Alt+Q:창등록)", 3000)
; 메인 상담창/소프트폰 창 등록이 빠져 있으면(재부팅·크롬 재시작 후) 시작 직후 창 등록 안내 자동 진행
SetTimer(StartupWindowRegistration, -(wasStopped ? 2200 : 3200))

; ==========================================================
; [메인 단축키 (F1 ~ F4 · F8 단독 실행 + 팝업 오픈 시 F1 ~ F12 선택 자동 전환)]
; F1            : [1단계] 고객정보 추출 -> 메모장 기록 -> 2번 탭 이동
; F2            : [2단계] 세일즈포스 상담 입력 12단계 완결
; F3            : [3단계] 발송 제목 & 내용 초고속 자동 입력 (팝업 [F3]·[F4]는 '보내기'까지 누르고 발송 확인 뒤 변수삭제)
; F4            : [4단계] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업
;                 (v5까지의 옛 Alt 단축키 Alt+` / Alt+1~4 는 v6에서 없앰 - F1~F4 사용)
; F5            : (기본 기능 유지 - 브라우저/시스템 새로고침)
; F6 · F7       : (기본 기능 유지 - 선택 팝업이 열려 있을 때만 6·7번 항목 선택)
; F9 ~ F11      : (기본 기능 유지 - 엑셀 F9 다시 계산 / F10 메뉴 / 크롬 F11 전체 화면 등, 선택 팝업이 열려 있을 때만 9~11번 항목 선택)
;                 (F5~F7·F9~F11 포함 모든 F키는 자동화 진행 중에만 막음 - 진행 중 새로 고침·메뉴 열림 방지)
; Alt+Q         : 크롬 창 등록 팝업 ([F1] 메인 상담창 / [F2] 소프트폰 창) - 평소에는 시작 시 등록 안내로 등록 (F6 단축키는 없앰)
; F8            : 자동화 일시정지 / 활성화 토글 + HUD 숨김 / 표시 (기존 F7 HUD 토글을 합침, HUD는 드래그로 위치 이동)
; F12           : 스크립트 새로고침 (Reload)
; Esc           : [비상정지] 매크로 동작 중 즉시 강제 올스톱 & 스크립트 리셋
;                 (F1 콜대기 중(매크로 진행 중 아님)에는 0.5초 안에 두 번 눌러야 대기 취소, 한 번이면 안내만 - 개선사항 2-2)
;                 (길게 누를 때의 키 반복은 두 번째 Esc로 세지 않음 - 한 번 떼고 다시 눌러야 취소, 검토 지적 #5)
;  (v5의 Ctrl+F6 자가 진단 점검표는 v6에서 없앰 - 동작 기록은 logs 폴더 실행 로그로 확인)
; ==========================================================
LockTargetChrome() {
    global IsMacroRunning
    if (IsMacroRunning)   ; 매크로 진행 중 창 등록 팝업 차단 (입력 꼬임 방지)
        return
    if PopupManager.IsActive("winlock") {
        PopupManager.Close()
        return
    }
    if !WinActive("ahk_group SfBrowser") {   ; 허용 브라우저(크롬) 창만 등록
        Tip("⚠️ 등록할 크롬(Chrome) 창을 클릭한 상태에서 Alt+Q를 눌러주세요.", 2500)
        return
    }
    ShowWindowLockMenu(WinActive("A"))
}

; ==========================================================
; [창 등록 팝업 (Alt+Q / 시작 시 등록 안내)] 현재 활성 크롬 창을 메인 상담창 또는 소프트폰 창으로 등록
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
; [시작 시 창 등록 안내] 등록은 창 고유 번호(핸들)로 저장되므로 재부팅·크롬 재시작 후에는 다시 등록해야 함
;  - 메인 상담창 / 소프트폰 창 중 등록이 빠진 것이 있으면 스크립트 시작 직후 안내 시작
;  - 크롬 창을 클릭(활성화)하는 즉시 창 등록 메뉴를 띄움 (F1: 메인 상담창 / F2: 소프트폰)
;  - 둘 다 등록되면 자동 종료 / Esc: 안내 끄기(나중에 Alt+Q로 직접 등록) / 5분이 지나면 자동 종료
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
    Tip("📌 [창 등록 필요] " missing " 창이 등록되지 않았습니다.`n등록할 크롬 창을 클릭하면 등록 메뉴가 열립니다.`n(Esc: 나중에 Alt+Q로 직접 등록)", 8000)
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
    ; 등록 메뉴(또는 다른 팝업/작업) 진행 중이거나 F8 일시정지 중이면 대기
    ;  (일시정지 중에는 팝업 단축키(Esc·F1~F12 선택)가 꺼져 있어, 이때 띄운 메뉴는 조작도 닫기도 안 됨)
    if (PopupManager.IsOpen || IsMacroRunning || IsConfirming || A_IsSuspended)
        return
    missing := MissingRegistrations()
    if (missing == "") {
        Log("REG  창 등록 완료")
        StopRegGuide("✅ [창 등록 완료] 메인 상담창과 소프트폰 창이 모두 등록되었습니다.")
        return
    }
    if ((A_TickCount - RegGuide.startTick) > 300000) {
        StopRegGuide("ℹ️ 창 등록 안내를 마칩니다. 필요하면 크롬 창을 클릭하고 Alt+Q를 눌러 등록하세요.")
        return
    }
    if (missing != RegGuide.lastMissing) {   ; 하나 등록됨 -> 남은 창 안내
        RegGuide.lastMissing := missing
        Tip("📌 [창 등록] 이제 " missing " 창을 클릭하면 등록 메뉴가 열립니다. (Esc: 나중에)", 6000)
    }
    hwnd := WinActive("ahk_group SfBrowser")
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

; 스크립트가 쓰는 F키(F1~F4·F8·F12)의 KeyUp 이벤트도 OS/브라우저로 전달되지 않도록 전역 흡수 (F1 도움말 등 원천 차단)
;  (쓰지 않는 F5·F6·F7·F9~F11은 풀어 둠 - 아래 '팝업 오픈 시 보조 핫키'에서 팝업이 열려 있을 때만 사용, 사용자 요청)
;  - F6(창 등록)은 시작 시 등록 안내 + Alt+Q로 대신 / F7(HUD)은 F8(일시정지)에 합침 (2026-10-21 사용자 요청)
$F1 up::
$F2 up::
$F3 up::
$F4 up::
$F8 up:: return
; F12를 뗌: F12로 고른 팝업 작업이 진행 중이면 '고른 키'를 지움 -> 그 뒤 다시 누른 F12는 자동 반복이 아니므로 비상 중지로 (아래 $F12 참고)
$F12 up:: {
    if (PopupManager.ActionKey == "F12")
        PopupManager.ActionKey := ""
}

; 크롬 창 등록 (옛 Alt 조합 단축키 중 Alt+Q만 유지 - Alt+` / Alt+1~4는 v6에서 없앰)
!q::      LockTargetChrome()

#SuspendExempt
; ==========================================================
; [Esc] 비상 중지 (Emergency Kill Switch)
; 매크로 동작 중에 Esc를 누르면 진행 중인 모든 동작 즉시 올스톱 & 스크립트 리셋
; (세션 변수 및 HUD 정보는 안전 보존, 평상시에는 100% 정상 작동)
; ==========================================================
;  - cause: 멈춘 원인 (개선사항 5번 ⑤ 2026-10-22 사용자 요청: 추천대로 - 'Esc' / 'F12' / '포커스 잃음(…)' / '백그라운드 클릭 실패' 등)
;    -> STOP 줄에 원인 + 끊긴 작업(MacroName) + F2 단계(F2일 때만) + 경과 시간을 함께 남김 (Esc와 F12로 멈춘 것을 로그로 구분)
EmergencyStopMacro(cause := "") {
    global IsMacroRunning, Step3Context, Step4ClipBakAll, Step4ClipBakText, LastPasteTick, PendingRelease
    global MacroName, MacroStartTick, F2Prog, StopCausePending
    static stopping := false
    if (stopping)          ; 새로고침을 기다리는 동안 다시 들어온 Esc·F12·포커스 잃음 중지는 무시 (새로고침을 두 번 하지 않음)
        return
    stopping := true
    ; [안내창 표시 중 Esc·F12] 검토 지적 #23 (2026-10-22) - 포커스 잃음·백그라운드 클릭 실패 안내창이 떠 있는 동안 누른 Esc·F12로 불렸으면
    ;  원인을 원래 원인으로 기록하고 누른 키는 괄호로 덧붙임 (예: '원인 포커스 잃음(클릭 뒤) (안내창 표시 중 Esc)')
    ;  - 안내창을 확인으로 닫아 원래 호출로 들어온 경우(cause == StopCausePending)는 그대로
    if (StopCausePending != "" && cause != StopCausePending)
        cause := StopCausePending " (안내창 표시 중 " (cause != "" ? cause : "다른 중지") ")"
    ; [끊긴 작업 맥락] 아래 정리(복원·기록)를 하기 전에 먼저 읽어 둠 (개선사항 5번 ⑤)
    ;  - 경과: 작업 시작(BeginMacro)부터 지금까지 (포커스 잃음·백그라운드 클릭 실패는 안내창을 보고 확인을 누른 시간까지 포함)
    ;  - F2 단계: 매크로 이름이 F2로 시작할 때만 (F1·F3를 멈췄을 때 이전 F2의 단계가 섞이지 않도록)
    ;  - 로그 문구 만들기가 어떤 이유로든 실패해도 비상 중지는 그대로 진행 (try)
    stopCtx := ""
    try stopCtx := MacroCtxText(MacroName, (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : ""
                              , (MacroName != "" && MacroStartTick) ? A_TickCount - MacroStartTick : -1)
    ; 실행 중 표시는 중지 처리 내내 켜 둠 (복원·기록·새로고침 대기 사이에 F1~F4 새 매크로가 시작되지 않도록 - 시작되면 위 stopping 때문에 Esc로 멈출 수 없음)
    IsMacroRunning := true
    ; [눌러 둔 버튼·키 떼기] 끊긴 매크로가 마우스 버튼·키를 누른 채였으면(SafeClick 누름 85ms 등) 새로고침 전에 대신 뗌
    ;  (끊긴 스레드는 새로고침 대기 때문에 다시 실행되지 않음 -> 떼지 않으면 버튼이 눌린 채 남아 마우스를 움직이면 끌기가 됨)
    ;  - 커서가 아직 클릭 지점에 있을 때(마우스 잠금 해제 전) 실행
    if (PendingRelease != "") {
        try PendingRelease.Call()
        PendingRelease := ""
        Log("STOP 눌린 채 끊긴 마우스 버튼·키를 뗌")
    }
    try BlockInput("MouseMoveOff")
    Log("STOP 비상 중지 (진행 중 매크로 강제 종료 후 리로드) - 원인 " (cause != "" ? cause : "미상") " / " (stopCtx != "" ? stopCtx : "작업 이름 없음"))
    StopRecommendWatcher()
    PopupManager.Close()
    StopSoftphoneCallWatcher()
    StopStalePhoneRecheck()
    ; [클립보드 복원] 현재 진행 중인 매크로의 백업만 복원 (각 매크로 종료 시 백업이 비워지므로 과거 백업 오복원 없음)
    ;  - F2 진행 중: Step3ClipBak / F3·이력셋·변수 붙여넣기 진행 중: Step4ClipBak* / F1 진행 중: 백업 없음 -> 복원 생략
    ;  - ^v를 보낸 직후(1.5초 이내) 중지면 크롬·메모장이 아직 클립보드를 읽기 전일 수 있음 -> 0.5초 뒤 복원 (이전 클립보드가 대신 붙는 것 방지)
    ;  - 이 대기는 실행 중 표시를 켠 채로 함 (대기 중 새 매크로 시작·F키 누출 차단 / 중단된 매크로 스레드는 이 스레드가 끝날 때까지 재개되지 않음)
    if (LastPasteTick && A_TickCount - LastPasteTick < 1500)
        Sleep(500)
    Step3Context := {}
    RestoreStep3Clipboard()
    if (IsObject(Step4ClipBakAll) || Step4ClipBakText != "") {
        SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText)
        Step4ClipBakAll := "", Step4ClipBakText := ""
    }
    SaveSessionState(true)
    ; [새로고침 대기] Reload()는 새 인스턴스를 띄우고 바로 돌아옴 -> 이 스레드가 바로 끝나면, 이 프로세스가 닫히기 전 수십 ms 동안
    ;  끊겼던 매크로 스레드(F3·이력셋 붙여넣기 등)가 이어서 실행돼 방금 되돌린 원래 클립보드를 붙이거나 덮어쓸 수 있음 (v6 리뷰에서 실측 재현)
    ;  -> 이 스레드에서 기다림 (끊긴 스레드는 이 스레드가 끝날 때까지 재개되지 않음 / 새 인스턴스가 기다리는 동안 이 프로세스를 닫음 - 실측 확인)
    ;  - 기다리는 동안도 실행 중 표시가 켜져 있음(위에서 켬): 타이머(창 등록 안내·설정 안내 등)·새 매크로가 끼어들지 않음
    ;  - 10초가 지나도 닫히지 않으면(새로고침 실패) 끊긴 작업이 이어지지 않도록 안내 후 종료
    Reload()
    Sleep(10000)
    Log("STOP 새로고침 뒤 10초 동안 이 프로세스가 닫히지 않음 (새로고침 실패) -> 종료")
    MsgBox("스크립트 새로고침에 실패했습니다.`n스크립트를 다시 실행해 주세요.", "비상 중지", "Icon! 0x40000")
    ExitApp()
}

~*Esc:: {
    global IsMacroRunning, IsWaitingCall, IsConfirming, StaleRecheck, RegGuide, EscHeldTick
    ; [Esc 키 반복 구분] 검토 지적 #5 (2026-10-22) - 이번 Esc 누름 신호가 '떼지 않고 누르고 있어 들어온 키 반복'인지 먼저 판정
    ;  - Windows는 키를 누르고 있으면 재입력 지연(약 0.25~1초) 뒤 약 33ms마다 누름 신호를 다시 보냄 -> 예전에는 이것이 '0.5초 안의 두 번째 Esc'로 세어져
    ;    Esc를 한 번만 길게 눌러도 콜대기가 취소됐음 (개선사항 2-2 안 A가 막으려던 실수 취소가 남음)
    ;  - 뗌 신호(~*Esc up)가 오기 전에 다시 들어온 누름 = 키 반복 -> 아래 콜대기 분기에서만 무시 (매크로 진행 중 비상 중지·재확인 취소·창 등록 안내 끄기는 지금 그대로)
    ;  - 뗌 신호를 어떤 이유로 놓쳐도(관리자 권한 창에서 뗌 등) 다음 누름이 영영 반복으로 세어지지 않도록 1.5초가 지난 기록은 무시
    ;    (키 반복 간격은 재입력 지연 최대 1초·반복 간격 최대 약 0.4초라 1.5초 안에 반드시 다음 반복이 옴)
    ;  - 확인창(IsConfirming) 중의 Esc도 기록은 함 (확인창을 닫은 뒤 이어지는 반복을 첫 Esc로 세지 않도록) - 아래 return보다 먼저
    ;  - 선택 팝업이 열려 있으면 Esc 첫 누름은 팝업 단축키(#HotIf PopupManager.IsOpen 의 Esc::)가 먼저 받음 (팝업 Esc 동작은 그대로)
    ;    -> 이 단축키가 그 첫 누름을 받지 못해도, 팝업을 닫은 뒤 이어지는 반복 중 첫 1번만 '첫 Esc'(안내만)로 세고 나머지는 반복으로 무시
    ;       -> 팝업을 Esc로 길게 눌러 닫아도 콜대기는 취소되지 않음 (미뤄 둔 통화 기록 CallDeferPending이 버려지지 않음)
    ;       (단, 계속 누르고 있는 사이 자동 기록이 시작되면 그 반복이 매크로 진행 중 Esc라 비상 중지되는 것은 예전 그대로)
    escRepeat := (EscHeldTick != 0 && A_TickCount - EscHeldTick < 1500)
    EscHeldTick := A_TickCount
    if (IsConfirming)     ; F2 계약번호 확인창의 Esc는 확인창 취소로만 동작 (비상 중지 / 콜대기 취소 X)
        return
    if (IsMacroRunning) {
        EmergencyStopMacro("Esc")
    } else if (IsWaitingCall) {
        ; [콜대기 취소는 Esc 두 번] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A)
        ;  - 이 단축키(~*Esc)는 모든 창의 Esc를 받으므로, 다른 프로그램에서 대화상자를 닫으려고 누른 Esc 한 번에 콜대기가 끝나던 문제 방지
        ;  - Esc 한 번 = 취소하지 않고 안내만 / 0.5초 안에 두 번째 Esc = 지금처럼 대기 취소 (CallWaitEsc)
        ;  - Esc는 '~'라 지금처럼 다른 프로그램에도 그대로 전달 / 매크로 진행 중 비상 중지(위)·확인창·팝업 열림 중 Esc는 그대로
        ;  - 키 반복(escRepeat)은 첫 Esc도 두 번째 Esc도 아님 -> 아무것도 하지 않음 (검토 지적 #5 - 한 번 떼고 다시 눌러야 두 번째 Esc)
        if (!escRepeat)
            CallWaitEsc(A_TickCount)
    } else if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        Tip("❌ [F1] 직전 고객 화면 재확인이 취소되었습니다.", 1500)
    } else if (RegGuide.active) {
        StopRegGuide("ℹ️ 창 등록 안내를 껐습니다. 필요하면 크롬 창을 클릭하고 Alt+Q를 눌러 등록하세요.")
    }
}

; [Esc를 뗌] 검토 지적 #5 (2026-10-22) - Esc 눌림 표시(EscHeldTick)를 지움 -> 다음 Esc 누름은 키 반복이 아닌 새 누름으로 셈 (~*Esc 참고)
;  - '~': 뗌 신호도 다른 프로그램에 그대로 전달 (Esc 본래 동작 그대로 - '~' 없는 뗌 단축키는 그 키를 가로챔)
;  - 일시정지(F8) 중에도 뗌을 받아야 눌림 표시가 남지 않으므로 이 #SuspendExempt 구역 안에 둠 (~*Esc와 같은 구역)
;  - 표시만 지우고 다른 일은 하지 않음 (비상 중지·콜대기·팝업 Esc 동작은 그대로)
~*Esc up:: {
    global EscHeldTick
    EscHeldTick := 0
}

; F8: 자동화 일시정지 / 가동 + HUD 숨김 / 표시 (기존 F7 HUD 토글을 합침 - HUD가 보이면 가동 중, 안 보이면 일시정지)
;  - 자동화 진행 중(실행 중 표시)에는 무시: 이 단축키($F8)가 진행 중 F키 흡수(*F8)보다 먼저 실행되어, 진행 도중 누르면 일시정지가 켜지고
;    진행 중 F키 차단 단축키까지 함께 꺼지던 문제 방지 (멈추려면 Esc) - 확인창(IsConfirming)이 떠 있는 동안도 같음
$F8:: {
    global IsMacroRunning, IsConfirming
    if (!A_IsSuspended && (IsMacroRunning || IsConfirming))
        return
    if (!A_IsSuspended && PopupManager.IsOpen) {
        PopupManager.HandleKey("F8")
        return
    }
    Suspend(-1)
    SetHudVisible(!A_IsSuspended)
    if (A_IsSuspended)
        Tip("⏸️ [자동화 일시정지] 단축키가 잠시 중단되고 HUD를 숨겼습니다.`n(다시 켜려면 F8을 누르세요)", 2500)
    else
        Tip("▶️ [자동화 가동] 단축키가 다시 정상 작동합니다! (HUD 표시)", 2000)
}

$F12:: {
    global IsMacroRunning
    if (IsMacroRunning) {   ; 매크로 진행 중 새로고침은 비상 중지 경로로 처리 (클립보드 백업 복원 후 리로드)
        ; 팝업에서 F12로 고른 작업(F12 이력셋·변수 붙여넣기 등)이 진행 중이고 F12를 처음 누른 채 그대로면 그 키의 자동 반복 -> 무시
        ;  (비상 중지로 이어지던 문제 방지 / 한 번 뗀 뒤 다시 누르면 $F12 up이 '고른 키'를 지워 비상 중지됨 - Esc는 언제나 비상 중지)
        if (PopupManager.Busy && PopupManager.ActionKey == "F12" && GetKeyState("F12", "P"))
            return
        EmergencyStopMacro("F12")
        return
    }
    Tip("🔄 스크립트 새로고침", 800)
    Reload()
}
#SuspendExempt false

; ==========================================================
; [팝업 오픈 시 보조 핫키 (F5 / F6 / F7 / F9 ~ F12 / Esc)]
;  - F6·F7·F9·F10·F11: 스크립트는 선택 팝업(6·7·9~11번 항목)이 열려 있을 때만 사용 -> 평소에는 다른 프로그램의 원래 기능 그대로
;    팝업에서 누른 키는 뗄 때 신호도 흡수 (누르는 순간 팝업이 닫혀도 떼는 신호만 프로그램에 가서 F10 메뉴줄이 열리지 않도록)
; ==========================================================
#HotIf PopupManager.IsOpen
$F5:: PopupManager.HandleKey("F5")
$F5 up:: return
$F6::  PopupFKey("F6")
$F7::  PopupFKey("F7")
$F9::  PopupFKey("F9")
$F10:: PopupFKey("F10")
$F11:: PopupFKey("F11")
; Esc·F12: 팝업이 열린 채 자동화가 진행 중이면(드묾) 비상 중지가 우선 (이 단축키가 전역 Esc·F12보다 먼저 실행되어, 팝업 닫기·선택만 되고 비상 중지가 안 되던 문제 방지)
;  - 확인창(IsConfirming)이 떠 있으면 Esc는 기존처럼 팝업 취소 (비상 중지 대상 아님)
;  - 비상 중지 원인 인자(개선사항 5번 ⑤): 팝업이 열린 채 누른 경우를 '(팝업 열림)'으로 구분
$F12:: (IsMacroRunning) ? EmergencyStopMacro("F12(팝업 열림)") : PopupManager.HandleKey("F12")
$F12 up:: return
Esc:: (IsMacroRunning && !IsConfirming) ? EmergencyStopMacro("Esc(팝업 열림)") : PopupManager.Cancel()
#HotIf PopupFKey("", true)
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf

; 팝업에서 F6·F7·F9~F11을 누름(k) / 그 키를 뗄 때 흡수할지 확인(checkUp) / 뗀 뒤 정리(releaseUp)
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
;  - 마지막으로 띄운 문구·시간은 LastTip에 보관 (F2 중단 안내에 진행 단계를 덧붙여 다시 띄우는 용도 - F2ShowAbortNotice)
Tip(msg, ms := 2000, logMsg := "") {
    global LastTip
    LastTip := { msg: msg, ms: ms }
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
; ==========================================================
WaitUntil(fn, timeoutMs, intervalMs := 50, minTries := 3) {
    global IsMacroRunning
    start := A_TickCount
    Loop {
        if (!IsMacroRunning)
            return 0
        t0 := A_TickCount
        if (r := fn())
            return r
        if ((A_TickCount - start) >= timeoutMs && A_Index >= minTries)
            return 0
        Sleep(Max(intervalMs, Min(200, (A_TickCount - t0) // 3)))
    }
}

; ==========================================================
; [위치 안정 대기] 서랍 열림·드롭다운 펼침 애니메이션이 끝나 대상이 '움직임을 멈춘 뒤' 좌표 사용 (고정 안착 대기 뒤 좌표 클릭 대신)
;  - scanFn(): 화면을 스캔해 대상 요소 rect({x, y, w, h, cx, cy}) 또는 0 반환
;  - 연속 두 번 스캔한 대상의 위치·크기가 tolPx(2px) 이내로 같으면 그 rect 반환 (평소 스캔 2회, 약 0.2~0.3초)
;  - 대상이 사라졌다 다시 보이면 처음부터 다시 비교 / 시간 초과·매크로 중지 시 0 (호출부에서 안내 후 중단)
;  - seen: 대상을 한 번이라도 찾았는지 ('못 찾음'과 '위치가 계속 바뀜' 안내 구분용)
; ==========================================================
WaitStableRect(scanFn, timeoutMs, &seen := false, tolPx := 2) {
    global IsMacroRunning
    prev := 0, found := false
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
    r := WaitUntil(IsStable, timeoutMs, 60, 2)   ; 스캔 사이 최소 60ms (두 번의 위치 확인이 너무 붙지 않도록)
    ; 한도에 닿은 마지막 스캔에서 대상을 (처음 / 움직인 뒤 다시) 찾았으면 비교할 확인 스캔 1회 더
    ;  (스캔이 느린 날 '이미 멈춘 대상'을 '움직임을 멈추지 않음'으로 보고 중단하는 것 방지 - 한도 + 스캔 1회로 끝)
    if (!r && IsObject(prev) && IsMacroRunning) {
        Sleep(60)
        r := IsStable()
    }
    seen := found
    if (!r && found && IsMacroRunning)
        Log("UIA  대상 위치가 " timeoutMs "ms 안에 멈추지 않음 (마지막 위치 x" (IsObject(prev) ? prev.x : "?") " y" (IsObject(prev) ? prev.y : "?") ")")
    return r
}

; ==========================================================
; [매크로 실행 상태 관리] 시작 가능 여부 확인 / 시작 / 종료를 한 곳에서 처리
;  - 실행 플래그(IsMacroRunning)는 이 함수들로만 켜고 끔 (비상 중지·전역 오류 처리 제외)
;  - 시작/종료와 소요시간을 실행 로그에 기록 (중단 사유의 자세한 내용은 직전 경고 툴팁 로그로 확인)
;  - [완료·중단 결과] 개선사항 5번 ② (2026-10-22 사용자 요청: 추천대로) - EndMacro(result)로 호출부가 결과를 직접 넘김
;    (툴팁 문구를 가로채 판정하지 않음: 경고 툴팁보다 EndMacro를 먼저 부르는 중단 경로, MsgBox로 알리는 F1 중단, 완료 뒤 경고 툴팁 등이 있어 틀림)
;    · "완료"             : 맡은 일을 끝까지 함
;    · "완료(…)"          : 끝까지 했지만 일부를 건너뛰었거나 확인하지 못함 (예: 완료(CSMS 조회 못 함) / 완료(보내기 누름 - 발송 확인 안 됨))
;    · "중단 - 사유"      : 도중에 멈춤 (남은 일은 직접) - 메모장에서 '중단'으로 검색하면 문제가 된 실행만 골라 볼 수 있음
;                           (F3 팝업 [F3]·[F4]에서 '보내기'를 누르지 않고 끝난 경우도 여기 - 예: 중단 - 보내기 안 누름(확인 조건 불충족) / 검토 지적 #24)
;    · "넘김 - …"         : 다른 처리로 넘김 (예: F1 통화 감지 뒤 화면이 아직 직전 고객 -> 백그라운드 재확인)
;    · "" (결과를 안 넘김) : 예전처럼 "종료" (결과를 정하지 못한 경로 - 예: 오류로 끝남)
;    - 사유 문구는 코드에 적은 고정 문구만 (고객 이름·전화번호·계약번호·입력값을 넣지 않음)
;    - 비상 중지(Esc·F12·포커스 잃음·백그라운드 클릭 실패)는 새로고침으로 끝나 RUN 줄 대신 STOP 줄에 원인·작업·단계·경과를 남김 (EmergencyStopMacro)
;  - [스캔 종류별 집계] 개선사항 5번 ③ - 실행 중 화면 스캔을 종류(태그)별 횟수·합계 ms·최대 요소 수로 모아 RUN 줄 다음에 한 줄 (UIAHelper.scanTags)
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
    global IsMacroRunning, MacroName, MacroStartTick, BgStopNote
    IsMacroRunning := true
    MacroName      := name
    MacroStartTick := A_TickCount
    BgStopNote     := ""   ; 백그라운드 클릭 실패 안내에 덧붙일 '이미 끝난 일' 메모 (작업마다 새로)
    UIAHelper.scanCount := 0, UIAHelper.scanMsTotal := 0
    UIAHelper.scanTags  := Map()   ; 스캔 종류(태그)별 집계도 작업마다 새로 (개선사항 5번 ③)
    UIAHelper.nearMissDone := Map()   ; '못 찾음' 후보 기록(LogNearMiss)은 같은 이름표를 작업마다 1번만 (개선사항 7번 ①)
    Log("RUN  [" name "] 시작")
    ; [옵션 다시 읽기] 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - 작업을 시작할 때마다 HK_설정.txt [옵션]이 바뀌었는지 확인
    ;  (바뀌지 않았으면 파일 시각·크기만 보고 끝 - 0ms / 바뀌었으면 다시 읽어 적용: 기본 검색어는 이번 F2부터, 로그 켜기/끄기는 바로)
    ;  - 형식 경고 확인창은 작업이 끝난 뒤에 뜸 (ShowConfigNotice가 실행 중에는 미룸)
    LoadOptions()
}

; result: 완료·중단 결과 (위 [완료·중단 결과] 설명 참고 - "" 이면 예전처럼 '종료')
;  - 이미 끝낸 뒤 다시 불리면(안내창 전에 먼저 EndMacro(결과)를 부르고 finally에서 또 부르는 경로) 아무것도 기록하지 않음 -> 먼저 넘긴 결과가 남음
EndMacro(result := "") {
    global IsMacroRunning, MacroName, MacroStartTick, SessionDirty
    if (IsMacroRunning && MacroName != "") {   ; 결과 + 소요시간 + 그중 화면 스캔 횟수/합계 (속도 개선 판단용)
        ;  (로그 문구 만들기가 실패해도 아래 실행 표시 해제는 반드시 하도록 try - 해제가 안 되면 모든 단축키가 '진행 중'으로 막힘)
        try Log(RunEndLine(MacroName, result, A_TickCount - MacroStartTick, UIAHelper.scanCount, UIAHelper.scanMsTotal))
        ; [스캔 종류별 집계] 'RUN [..] 완료' 줄 다음에 한 줄 (스캔이 없었으면 생략) - 예: 스캔: 서랍 5회 820ms(최대 612) / 목록 9회 ...
        ;  (기존 '스캔 N회 Xms' 합계는 위 줄에 그대로 / 한계: 벽시계 시간이라 끼어든 타이머 스캔 시간이 섞일 수 있음 - UIAHelper.GetRootAndArray 설명)
        tagLine := ""
        try tagLine := ScanTagSummary(UIAHelper.scanTags)
        if (tagLine != "")
            Log("RUN  스캔: " tagLine)
    }
    IsMacroRunning := false
    MacroName      := ""
    if (SessionDirty)   ; 진행 중 미뤄 둔 세션 상태(hud_config.ini)를 끝난 뒤 한 번에 기록
        SessionDirty := false, SaveSessionState()
}

; ==========================================================
; [실행 로그 문자열 도우미] 개선사항 5번 (2026-10-22 사용자 요청: 추천대로) - 화면·전역 상태를 건드리지 않는 순수 함수 (화면 없는 시험으로 확인)
; ==========================================================
; 경과 ms 표기: 1,000,000ms(약 16.7분) 이상이면 초 단위 (7자리 숫자는 Log의 MaskDigits가 전화번호처럼 가려 읽을 수 없게 됨)
;  - 예: 820 -> "820ms" / 1234567 -> "1235초" (계약번호 확인창이 오래 떠 있던 F2 1부 등)
FmtMs(ms) {
    return (ms >= 1000000) ? Round(ms / 1000) "초" : ms "ms"
}

; 'RUN [이름] 결과 (소요 / 스캔 N회 합계)' 한 줄 (EndMacro) - 결과가 없으면 예전 형식처럼 '종료'
;  - 예: RUN  [F1 고객정보 추출] 완료(CSMS 조회 못 함) (2310ms / 스캔 12회 640ms)
;        RUN  [F2 상담입력 2부] 중단 - '증상 선택' 단계 (5120ms / 스캔 20회 2100ms)
RunEndLine(name, result, ms, scanN, scanMs) {
    return "RUN  [" name "] " (result != "" ? result : "종료") " (" FmtMs(ms) " / 스캔 " scanN "회 " FmtMs(scanMs) ")"
}

; 스캔 종류(태그)별 집계 한 줄: tags = Map(태그 -> { n: 횟수, ms: 합계 ms, maxLen: 최대 요소 수 }) -> "서랍 5회 820ms(최대 612) / 목록 9회 ..."
;  - 합계 ms가 큰 종류부터 (같으면 태그 이름 순 - Map 순서) / 비어 있으면 ""
ScanTagSummary(tags) {
    list := []
    for tag, st in tags {
        i := list.Length + 1
        while (i > 1 && list[i - 1].ms < st.ms)   ; 합계 ms 내림차순 자리 찾기 (종류가 10개 안팎이라 단순 삽입)
            i--
        list.InsertAt(i, { tag: tag, n: st.n, ms: st.ms, maxLen: st.maxLen })
    }
    s := ""
    for it in list
        s .= (A_Index > 1 ? " / " : "") it.tag " " it.n "회 " FmtMs(it.ms) "(최대 " it.maxLen ")"
    return s
}

; 끊긴·실행 중 작업 맥락 (STOP·ERR 줄용): "작업 [이름] / 단계 '…' / 경과 …"
;  - name이 ""이면 "" (실행 중 작업 없음) / 단계는 이름이 F2로 시작할 때만 (F1·F3에 이전 F2 단계가 섞이지 않도록) / elapsedMs < 0 이면 경과 생략
MacroCtxText(name, f2cur := "", elapsedMs := -1) {
    if (name == "")
        return ""
    return "작업 [" name "]" ((InStr(name, "F2") == 1 && f2cur != "") ? " / 단계 '" f2cur "'" : "")
         . ((elapsedMs >= 0) ? " / 경과 " FmtMs(elapsedMs) : "")
}

; 오류 스택(thrown.Stack) 앞 maxLines줄에서 '[함수 이름] (줄 번호)'만 뽑아 " < "로 이음 (안쪽 함수부터)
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
; [단계별 실행 로그] 실환경 오동작 원인 파악용 (어느 단계에서 무엇을 찾았고 얼마나 걸렸는지)
;  - 개인정보 보호: 7자리 이상 숫자(전화번호/계약번호)는 가운데를 *** 로 가림, 고객명은 기록하지 않음
; ==========================================================
;  - 파일은 날짜별로 한 번만 열어 두고 이어서 기록 (줄마다 열고 닫으면 보안 프로그램 검사로 느려질 수 있음)
;  - 파일 이름: auto_날짜_v버전.log (버전별로 나눔 - 2026-10-22 사용자 요청 / 보관 기간 정리는 CleanupOldLogs의 auto_*.log 그대로)
Log(msg) {
    global LogEnabled, LogDir, ScriptVersion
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
            f := FileOpen(LogDir "\auto_" day "_v" ScriptVersion ".log", "a", "UTF-8")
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
; 브라우저/에디터의 클립보드 핸들 점유 및 보안 모니터링 잠금 지연 대응: 열리지 않으면 최대 2초 동안 50ms마다 재시도
; 1차: ClipboardAll 바이너리(서식/이미지/객체) 무손실 복원
; 2차: 순수 텍스트 백업 복원 (바이너리 실패 또는 텍스트 전용)
;  - 반환: 복원 성공 true / 끝내 실패 false (안내가 필요한 호출부는 RestoreClipOrWarn 사용)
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

    ; 케이스 2: 1차 무손실 바이너리(서식/이미지/객체) 복원 시도 (다른 프로그램이 클립보드를 잡고 있으면 최대 2초 재시도)
    if (IsObject(clipAll) && clipAll.Size > 0) {
        deadline := A_TickCount + 2000
        while (A_TickCount < deadline) {
            try {
                A_Clipboard := clipAll
                return true
            } catch {
                Sleep(50)
            }
        }
    }

    ; 케이스 3: 2차 순수 텍스트 백업 복원 시도 (바이너리 실패 또는 일반 텍스트, 최대 2초 재시도)
    if (clipText != "") {
        deadline := A_TickCount + 2000
        while (A_TickCount < deadline) {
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

; [클립보드 복원 + 실패 안내] 원래 클립보드를 끝내 되돌리지 못하면 로그와 안내를 남김 (조용히 실패하면 다음 붙여넣기에 엉뚱한 내용이 들어감)
;  - notice: 함께 보여줄 안내 (예: 붙여넣기 생략 안내) -> 복원에 실패하면 그 아래에 복원 실패 안내를 덧붙여 한 번에 표시
;  - 반환: 복원 성공 true / 실패 false
RestoreClipOrWarn(clipAll, clipText, notice := "", noticeMs := 3000) {
    if SafeRestoreClipboard(clipAll, clipText) {
        if (notice != "")
            Tip(notice, noticeMs)
        return true
    }
    Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
    Tip((notice != "" ? notice "`n" : "") "⚠️ 원래 클립보드를 되돌리지 못했습니다. 다음 붙여넣기 내용을 확인해주세요.", Max(noticeMs, 3000))
    return false
}

; [F2 클립보드 백업 1회성 복원] 복원 후 백업을 즉시 비워, 이후 다른 매크로(Esc 등)에서 과거 백업이 재복원되는 사고 방지
;  - 바이너리 백업(Step3ClipBakAll - 텍스트가 없던 클립보드(이미지 등)·탐색기 파일 복사일 때만 있음)이 있으면 그것으로, 없으면 텍스트 백업으로 복원
RestoreStep3Clipboard() {
    global Step3ClipBak, Step3ClipBakAll
    if (IsObject(Step3ClipBakAll) && Step3ClipBakAll.Size > 0)   ; 바이너리 백업이 있으면(이미지·파일 복사) 그것으로 (실패하면 텍스트)
        SafeRestoreClipboard(Step3ClipBakAll, Step3ClipBak)
    else if (Step3ClipBak != "")
        SafeRestoreClipboard("", Step3ClipBak)
    Step3ClipBak := ""
    Step3ClipBakAll := ""
}

; ==========================================================
; [붙여넣기 + 반영 확인] 클립보드(text)를 ^v로 붙여넣고, 크롬 입력칸이면 커서가 있는 칸의 값에 text 첫 줄이 들어간 것을 확인
;  - 이력셋·변수(F4)·F3 내용 공통 / 클립보드는 호출부가 '이 함수가 끝난 뒤' 복원 (확인 전에 복원하면 늦게 처리된 ^v가 이전 클립보드를 붙임)
;  - minWaitMs: 기존 고정 대기 (최소값으로 그대로 유지 -> 복원이 지금보다 빨라지지 않음)
;    (예외: 아래 fastMinMs를 넘기고 붙여넣기 전 값을 읽은(preOk) 경우만 그 짧은 값으로 - 그 밖에는 지금처럼 minWaitMs)
;  - fastMinMs: 빠른 최소 대기 - 개선사항 4번 B-3 (2026-10-22 사용자 요청: 추천대로) / 0(기본) = 쓰지 않음 (minWaitMs 그대로)
;    · 붙여넣기 전 칸 값 읽기에 성공(preOk)했을 때만 최소 대기로 씀 (PasteMinWait) - 지금은 F4 이력셋·변수 붙여넣기만 100을 넘김 (F3 등은 그대로)
;    · 이유: preOk면 확인 조건이 '붙여넣기 전 값과 달라짐'을 요구해, 확인됐다 = 크롬이 ^v를 처리했다가 확실 -> 고정 350ms를 다 기다릴 필요 없음
;      preOk 없이 줄이면: 붙여넣기 전 값을 못 읽어 before=0인데 칸에 같은 첫 줄이 이미 있으면 첫 확인에서 바로 '확인됨'(거짓 확인)이 되고,
;      호출부가 클립보드를 먼저 복원한 뒤 늦게 처리된 ^v가 이전 클립보드 내용을 칸에 붙일 수 있음 (지금은 350ms 최소 대기가 이 거짓 확인을 덮어 줌)
;    · 값을 못 읽는 -1 경로(크롬 아님·값 읽기 미지원)와 preOk가 거짓인 경로는 minWaitMs 그대로
;      (preOk인데 붙여넣기 뒤 첫 읽기에 실패하면 ^v 뒤 minWaitMs까지 기다려 한 번 더 읽음 - 그래도 못 읽을 때만 -1 / 검토 지적 #13 2026-10-22)
;    · 확인 안 됨(0) 때의 마지막 0.7초 여유는 그대로
;  - 비교: 첫 줄 앞 30자, 공백 차이 무시 / 숫자만인 값(전화번호·계약번호)은 숫자만 비교 (입력칸이 하이픈 서식을 넣어도 확인되도록)
;  - 확인 한도는 넉넉하게 2초 + 3회 (평소에는 첫 확인에서 바로 통과) / 확인 안 되면 늦은 ^v를 위해 0.7초 더 클립보드 유지
;  - [이미 같은 줄이 있던 칸] 붙여넣기 전 칸 값에 같은 첫 줄이 몇 번 있는지 세어 두고, 붙여넣기 뒤 그 횟수가 늘었을 때만 확인됨
;    (칸에 원래 같은 첫 줄이 있으면 ^v가 처리되기 전에 '확인됨'으로 보고 클립보드를 일찍 되돌려, 늦게 처리된 ^v가 이전 클립보드를 붙이던 문제 방지)
;    - preRead = false: 호출부가 칸을 방금 비운 경우 (붙여넣기 전 값 읽기 생략 - 입력 직후 값 읽기는 크롬 응답이 느려 300ms 이상 걸린 실측)
;  - 반환: 1 = 확인됨 / 0 = 한도까지 확인 안 됨 / -1 = 확인할 수 없는 칸·창 (크롬이 아님, 값 읽기 미지원 -> 기존처럼 고정 대기만)
; ==========================================================
PasteAndConfirm(text, minWaitMs := 350, preRead := true, fastMinMs := 0) {
    global LastPasteTick, IsMacroRunning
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
    isChrome := false
    try isChrome := IsBrowserExe(WinGetProcessName("A"))

    before := 0                             ; 붙여넣기 전 칸에 이미 있던 첫 줄 횟수 (읽지 못하면 0 = 기존 판정과 같음)
    preOk := false, preV := ""              ; 붙여넣기 전 값을 읽었는지 / 그 값
    if (isChrome && probe != "" && preRead) {
        n := "", v := ""
        if UIAHelper.GetFocused(&n, &v)
            before := ProbeCount(v), preOk := true, preV := v
    }
    ; 최소 대기: preOk(붙여넣기 전 값을 읽음) + fastMinMs를 넘긴 호출만 짧게, 그 밖에는 기존 고정 대기(minWaitMs) 그대로 (개선사항 4번 B-3)
    waitMs := PasteMinWait(preOk, minWaitMs, fastMinMs)
    Send("^v"), LastPasteTick := A_TickCount
    pasteTick := A_TickCount                ; ^v를 보낸 시각 (-1로 끝날 때 minWaitMs를 다 채웠는지 계산용)
    Sleep(waitMs)                           ; 기존 고정 대기는 최소값으로 유지 (preOk + fastMinMs일 때만 그 값)
    if (!isChrome || probe == "")
        return -1                           ; (이 경로는 preOk가 늘 거짓 -> 위에서 이미 minWaitMs를 다 기다림)
    t0 := A_TickCount, readOnce := false
    Loop {
        n := "", v := ""
        if UIAHelper.GetFocused(&n, &v) {
            readOnce := true
            ; 확인됨: 첫 줄 횟수가 늘었거나, (선택 영역을 같은 첫 줄의 글로 바꿔 붙여 횟수가 그대로인 경우) 값이 바뀌었고 첫 줄이 들어 있음
            ;  - 늦게 처리되는 ^v는 값이 아직 그대로라 확인되지 않음 (위 보호 유지)
            ;  - 값 비교는 대소문자까지 구분 (!==) / 한계: 칸의 글을 '완전히 같은 글'로 바꿔 붙이면 바뀐 것을 알 수 없어 확인 안 됨으로 남음 (내용은 그대로라 피해 없음)
            if ((c := ProbeCount(v)) > before || (preOk && c >= 1 && v !== preV))
                return 1
        } else if (!readOnce) {
            ; 빠른 최소 대기(fastMinMs)를 썼어도 -1로 끝날 때는 ^v 뒤 기존 고정 대기(minWaitMs)를 다 채운 뒤 돌아감 (개선사항 4번 B-3)
            ;  (확인할 수 없으니 늦은 ^v 보호는 고정 대기뿐 - waitMs가 minWaitMs와 같으면 남은 시간이 0이라 기존과 같음)
            ; [preOk면 minWaitMs 시점에 한 번 더 읽음] 검토 지적 #13 (2026-10-22)
            ;  - preOk(붙여넣기 전 읽기 성공) + fastMinMs 경로는 ^v 뒤 첫 읽기가 100ms로 당겨져, ^v 직후의 일시적 읽기 실패를
            ;    '처음부터 읽을 수 없는 칸(-1)'으로 판정하고 확인 없이 돌아갔음 (호출부가 클립보드를 복원한 뒤 늦게 처리된 ^v가 이전 내용을 붙일 수 있음)
            ;  -> minWaitMs(예전 첫 읽기 시점 350ms)까지 남은 시간을 채운 뒤 한 번 더 읽음: 읽히면 예전처럼 확인될 때까지(한도 2초) 클립보드 유지,
            ;     그래도 못 읽으면 -1 (예전과 같은 시점의 같은 판정)
            ;  - preOk가 거짓인 경로는 이미 minWaitMs를 기다려 남은 시간이 0 -> 지금처럼 바로 -1 (남은 시간이 0이면 Sleep도 부르지 않음)
            rem := minWaitMs - (A_TickCount - pasteTick)
            if (preOk && rem > 0) {
                Sleep(rem)
                continue                    ; 다음 바퀴에서 다시 읽음 (그때는 rem <= 0 -> 못 읽으면 아래 -1)
            }
            if (rem > 0)
                Sleep(rem)
            return -1                       ; 처음부터 값을 읽을 수 없는 칸: 기존과 같이 고정 대기로 끝
        }                                   ; (한 번 읽은 뒤의 실패는 크롬이 바쁜 일시적 실패 -> 한도까지 다시 확인)
        if (!IsMacroRunning || ((A_TickCount - t0) >= 2000 && A_Index >= 3))
            break
        Sleep(100)                          ; 확인 간격 (기존 150ms - 반영되는 즉시 다음 확인에서 통과)
    }
    Sleep(700)                              ; 늦게 처리되는 ^v가 복원된 이전 클립보드를 읽지 않도록 마지막 여유
    Log("PASTE 붙여넣기 반영 확인 안 됨 (" StrLen(text) "자, 확인 " (A_TickCount - t0) "ms)")
    return 0
}

; [붙여넣기 최소 대기 고르기] 개선사항 4번 B-3 (2026-10-22 사용자 요청: 추천대로) - PasteAndConfirm의 ^v 뒤 최소 대기(ms)
;  - preOk(붙여넣기 전 칸 값을 읽음)이고 fastMinMs > 0일 때만 fastMinMs (minWaitMs보다 길게는 하지 않음)
;  - 그 밖(preOk 거짓 = 값 못 읽음·읽기 생략 / fastMinMs 0 = 안 씀)은 minWaitMs 그대로 (이유는 PasteAndConfirm 머리 주석)
;  - 화면·키 입력 없는 계산만 (화면 없는 시험에서 따로 확인할 수 있게 떼어 둠)
PasteMinWait(preOk, minWaitMs, fastMinMs) {
    if (preOk && fastMinMs > 0)
        return Min(fastMinMs, minWaitMs)
    return minWaitMs
}

; [포커스 확인] 커서가 want 칸이 아닌 '이름 있는 다른 편집칸'에 있는 것이 확실한지 (이름·종류만 읽음 - 값은 읽지 않아 빠름)
;  - true = 다른 편집칸이 확실 (클릭이 유실돼 직전 칸에 커서가 남은 경우 -> 호출부는 지우기·입력 전에 중단)
;  - false = want 칸이거나, 편집칸이 아니거나, 판정 불가 (호출부는 그대로 진행 - 아직 화면 확인 전이라 막지 않음)
;  - ctOut (선택): 이번 확인에서 읽은 포커스 요소 종류 (0 = 포커스 읽기 실패 / 50004 = 편집칸) - 판정은 그대로, 측정 로그용 (검토 지적 #11 2026-10-22)
FocusIsOtherEdit(want, &ctOut := 0) {
    n := "", v := "", ct := 0
    r := (UIAHelper.GetFocused(&n, &v, false, &ct) && ct == 50004 && n != "" && n != want)
    ctOut := ct
    return r
}

; [Search 칸 포커스 종류 기록] 검토 지적 #11 (2026-10-22) - 측정용 로그 1줄만 (동작은 그대로)
;  - Search 칸 커서 확인(FocusIsOtherEdit)은 '확실히 다른 편집칸'일 때만 멈추므로, 포커스가 탭·단추 등 편집칸이 아니면 첫 확인에서 바로 진행함
;    -> 클릭 뒤 50ms에 커서가 아직 Search 칸에 안 들어간 경우가 업무 PC에서 얼마나 되는지 보려고, 그렇게 진행한 때만 종류를 남김
;  - ct: FocusIsOtherEdit가 마지막으로 읽은 종류 (50004 편집칸이면 기록 안 함 / 0 = 포커스 읽기 실패) / 이름·값은 남기지 않음
;  - tag: 로그 머리 (예: "F2   제품", "F2   증상", "RETRY 검색 재실행 (prodTab)")
LogSearchFocusKind(tag, ct) {
    if (ct == 50004)
        return
    Log(tag " Search 칸 클릭 뒤 포커스가 편집칸 아님 (" (ct ? "종류 " ct : "포커스 읽기 실패") ") -> 그대로 진행 (측정용)")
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
; F1 기록은 메모장에 붙여넣기만 하고 저장하지 않으므로, 열려 있는 메모장 창의 실제 내용을 우선 읽고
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

; [탭 메모장] 업무.txt가 메모장의 다른 탭 뒤에 열려 있으면 그 탭을 앞으로 가져옴 (Win11 탭 메모장 - 창 제목은 앞에 있는 탭 이름만 보여 줌)
;  - 창 제목으로 못 찾았을 때만 호출 / 메모장 탭 머리(TabItem 50019) 중 이름이 업무.txt인 탭을 UIA '선택'으로 앞으로 (클릭 없음)
;  - 선택 뒤 창 제목이 업무.txt로 바뀌면(최대 1.5초) 그 창 반환, 못 찾거나 바뀌지 않으면 0 (호출부는 기존처럼 업무.txt를 엶)
;  - 이미 열린 업무.txt를 새 탭으로 한 번 더 열어 기록이 두 탭으로 갈라지는 것 방지 (탭 이름은 로그에 남기지 않음)
SelectWorkNotepadTab() {
    global WorkFileName, WorkFileNameNoExt
    if !UIAHelper.Init()
        return 0
    ; 탭 이름 형식(Win11 메모장 실측): '파일명. 상태 설명.' (파일명 바로 뒤 마침표+공백) -> 파일명 뒤는 끝 / '. ' / 공백·기호만 인정
    ;  ('업무.txt.bak' 같은 다른 파일은 제외)
    ;  - 기호 허용은 전체 파일명('업무.txt') 뒤에만, 확장자 없는 이름('업무') 뒤는 끝 또는 '. '만 ('업무 - 복사본.txt' / '업무(1).txt' 제외)
    nameRx := "^[*●•]?\s*(?:\Q" WorkFileName "\E(?:$|\.\s|[\s,:;•●*(\-])|\Q" WorkFileNameNoExt "\E(?:$|\.\s))"
    cond := UIAHelper.CondCT(50019)
    selected := false
    for hwnd in WinGetList("ahk_exe notepad.exe") {
        rootEl := 0, arr := 0, len := 0
        try ComCall(6, UIAHelper.uia, "Ptr", hwnd, "Ptr*", &rootEl)                           ; ElementFromHandle
        if (!rootEl)
            continue
        try ComCall(6, rootEl, "Int", 4, "Ptr", cond ? cond : UIAHelper.trueCond, "Ptr*", &arr) ; FindAll (메모장 창은 요소가 적음)
        ObjRelease(rootEl)
        if (!arr)
            continue
        try ComCall(3, arr, "Int*", &len)
        Loop len {
            el := 0
            try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            if (!selected && UIAHelper.GetControlType(el) == 50019 && RegExMatch(Trim(UIAHelper.GetName(el)), nameRx)) {
                pat := 0
                try ComCall(16, el, "Int", 10010, "Ptr*", &pat)   ; SelectionItem 패턴
                if (pat) {
                    try {
                        ComCall(3, pat)                            ; Select (탭 전환)
                        selected := true
                    }
                    ObjRelease(pat)
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        if (selected)
            break
    }
    if (!selected)
        return 0
    t0 := A_TickCount
    while ((A_TickCount - t0) < 1500) {
        if (h := GetWorkNotepadHwnd())
            return h
        Sleep(50)
    }
    Log("NOTE 업무.txt 탭을 선택했지만 메모장 제목이 바뀌지 않음 -> 기존처럼 파일 열기")
    return 0
}

GetWorkText() {
    global WorkFilePath
    if (hwnd := GetWorkNotepadHwnd()) {
        ; 화면에 보이는 본문 컨트롤 먼저 (탭 메모장은 탭마다 본문 컨트롤이 있어 RichEditD2DPT1이 숨은 다른 탭일 수 있음) -> Win11 신형 / 구형
        for ctrl in NoteBodyIds(NoteEditCtl(hwnd)) {
            try {
                t := ControlGetText(ctrl, "ahk_id " hwnd)
                if (t != "")
                    return t
            }
        }
    }
    try return ReadTextAuto(WorkFilePath)   ; 메모장 창을 못 읽으면 디스크 파일 (예전 메모장의 ANSI 저장도 한글이 깨지지 않게 형식 자동 판별)
    return ""
}

; 텍스트 파일 읽기: BOM이 있으면 그 형식 / BOM 없는 UTF-8로 읽을 수 없으면 ANSI(CP949) (예전 메모장 기본 저장 형식 대비)
;  - UTF-8 파일은 기존 FileRead(..., "UTF-8")과 같은 내용을 돌려줌
;  - enc: 판별한 형식 ("UTF-8" / "UTF-8 BOM" / "UTF-16" / "CP949") - 설정 파일이 ANSI로 저장된 것을 기록하는 용도
ReadTextAuto(path, &enc := "") {
    enc := "UTF-8"
    buf := FileRead(path, "RAW")
    n := buf.Size
    if (n == 0)
        return ""
    if (n >= 3 && NumGet(buf, 0, "UShort") = 0xBBEF && NumGet(buf, 2, "UChar") = 0xBF) {      ; UTF-8 BOM (EF BB BF)
        enc := "UTF-8 BOM"
        return (n > 3) ? StrGet(buf.Ptr + 3, n - 3, "UTF-8") : ""
    }
    if (n >= 2 && NumGet(buf, 0, "UShort") = 0xFEFF) {                                        ; UTF-16 LE BOM (FF FE)
        enc := "UTF-16"
        return (n > 2) ? StrGet(buf.Ptr + 2, (n - 2) // 2, "UTF-16") : ""
    }
    ; MB_ERR_INVALID_CHARS(8): UTF-8로 맞지 않는 바이트가 있으면 0 -> ANSI(CP949)로 읽음
    if !DllCall("MultiByteToWideChar", "UInt", 65001, "UInt", 8, "Ptr", buf, "Int", n, "Ptr", 0, "Int", 0) {
        enc := "CP949"
        return StrGet(buf, n, "CP949")
    }
    return StrGet(buf, n, "UTF-8")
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

; ==========================================================
; [허용 브라우저] 세일즈포스·소프트폰을 여는 브라우저 = 크롬만
;  - 창 등록(Alt+Q·시작 시 안내)·등록 창 복원·상담창/소프트폰 자동 탐색·붙여넣기 확인의 창 조건을 크롬 하나로 통일
;    (창 조건 "ahk_group SfBrowser"는 시작 초기화에서 GroupAdd로 등록 / 프로세스 이름 비교는 아래 IsBrowserExe)
;  - 다른 브라우저(엣지·웨일 등)는 화면 스캔과 접근성 깨우기 경로가 검증되지 않아 넣지 않음
;  - v5의 허용 목록 클래스(BrowserCfg, 항목이 크롬 하나뿐)는 v6에서 이 함수 하나로 줄임 (동작 같음)
; ==========================================================
IsBrowserExe(name) => (name = "chrome.exe")   ; 프로세스 이름이 크롬인지 (대소문자 무시)

; 창 활성화 (최소화 자동 복원 + 대기 포함)
;  - timeout(초) 안에 앞으로 나오지 않으면 1회 다시 활성화 (창 전환 요청이 한 번 무시되는 경우 대비, 최대 timeout x 2)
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
        if WinWaitActive("ahk_id " hwnd, , timeout)
            return true
        Log("WIN  창 활성화 지연 -> 1회 재시도")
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
; [화면 기준값] 업무 PC(1920x1080 / 배율 100% / 크롬 확대 100% / 최대화)에서 잰 값
;  - 다른 PC의 '웹 화면 배율'(= 크롬 창이 있는 모니터 배율, UIAHelper.ScaleOf)을 픽셀 상수에 곱함 (업무 PC = 항상 1.0)
;  - 실측 값: F2를 실행하면 실행 로그(logs\auto_날짜_v버전.log)에 'ENV  창 WxH ... / 기준 UIA_구독여부편집 h=..' 줄이 남음
;  - v5의 크롬 확대 감지 기준값(PencilH / EditH)은 실측 전이라 항상 0(= 모니터 배율만 사용)이어서 v6에서 뺌 (동작 같음)
;    (나중에 크롬 확대까지 반영하려면 v5의 UIAHelper.MeasureWebScale 참고 - 연필 단추 실측 17px / 계약번호 칸 33px)
; ==========================================================
class ScreenRef {
    static WinW    := 1936   ; 업무 PC 최대화 크롬 창 너비 (GetWinRect: -8 ~ 1928) - AI 추천 영역 가로 비율 계산용
    static WinH    := 1048   ; 업무 PC 최대화 크롬 창 높이 (실측 2026-10-21: 창 -8,-8 1936x1048, 웹 화면 1920x911)
}
WinDpi(hwnd) {                       ; 창이 있는 모니터 DPI (실패하면 시스템 DPI)
    dpi := 0
    try dpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
    return dpi ? dpi : A_ScreenDPI
}
SnapScale(s) => (Abs(s - 1) < 0.05) ? 1.0 : Round(s, 3)   ; 5% 이내는 정확히 1.0 (업무 PC 상수 보존)

; (v5의 AllowGuessClick - 위치를 추정해 누르는 보조 경로 허용 판정 - 은 v6에서 보조 경로와 함께 없앰:
;  연필 = 구독여부 라벨 x+326 / 구독여부 콤보 = 계약번호 칸 x-263 / 추천 n번 행 = 1행 + 40px / 무상 = 유/무상 그룹 x+145
;  -> 화면에서 그 요소를 찾지 못하면 누르지 않고 안내 후 중단)

; ==========================================================
; [클릭 전 화면 환경 점검] "" = 통과 / 그 외 = 중단 안내 문구 (호출부가 첫 클릭 전에 안내 후 중단)
;  - 크롬이 있는 모니터 배율 ≠ 시스템 배율: 배율이 다른 다중 모니터, 또는 배율을 바꾸고 로그아웃하지 않음
;    -> 이 스크립트는 시스템 배율 기준이라 화면 요소 좌표(UIA)와 클릭 좌표의 기준이 달라 클릭이 비례로 빗나갈 수 있음
;  - 웹 화면 배율(UIAHelper.ScaleOf)이 지원 범위(75~200%) 밖 (ScreenRef 기준값 실측 전에는 모니터 배율만 반영)
;  - 업무 PC(두 모니터 모두 100%, 웹 배율 1.0)는 항상 통과 (DllCall 1회, 화면 스캔 없음)
; ==========================================================
CheckClickEnv(hwnd) {
    dpi := WinDpi(hwnd)
    if (dpi != A_ScreenDPI) {
        Log("ENV  크롬 모니터 DPI " dpi " / 시스템 DPI " A_ScreenDPI " -> 중단")
        return "크롬 창이 있는 모니터 배율(" Round(dpi / 96 * 100) "%)이 주 모니터 배율(" Round(A_ScreenDPI / 96 * 100) "%)과 달라 클릭 위치가 어긋날 수 있습니다.`n"
            . "크롬 창을 주 모니터로 옮기거나 두 모니터 배율을 같게 맞춰 주세요. (배율을 바꿨다면 로그아웃 후 다시 로그인)"
    }
    s := UIAHelper.ScaleOf(hwnd)
    if (s < 0.75 || s > 2.0) {
        Log("ENV  웹 화면 배율 " s " -> 지원 범위 밖, 중단")
        return "웹 화면 배율이 " Round(s * 100) "%로 지원 범위(75~200%)를 벗어났습니다.`n"
            . "디스플레이 배율과 크롬 확대(Ctrl+0 = 100%)를 확인한 뒤 다시 실행해 주세요."
    }
    return ""
}

; ==========================================================
; [세일즈포스 LWC 클릭 함수 (SafeClick)] - 화면에서 찾은 요소의 좌표(x, y)를 누름
;  [백그라운드 클릭] (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않음)
;   - 찾아 둔 요소에 UIA 동작을 보냄 (UIAHelper.ClickElement: 입력칸 = 커서 넣기 / 그 밖 = 크롬의 클릭 동작)
;   - [검증 단계] 백그라운드 클릭을 못 하면 마우스 클릭으로 대신하지 않고, 어느 작업·단계·요소인지 안내한 뒤 멈춤 (StopForBgClickFail)
;     -> 업무 PC에서 백그라운드 클릭이 모든 단계에서 되는지 확인하기 위함 (마우스로 몰래 대신하면 확인이 안 됨)
;   - 예전 마우스 클릭 코드는 지움 (사용자 요청 2026-10-22 - 필요하면 커밋 c695e9e의 SafeClick 참고)
;     (holdMs는 예전 마우스 클릭 누름 시간이라 지금은 쓰지 않음 - 호출부 인자는 그대로 둠)
;  공통: 항상 위 HUD가 그 좌표를 가리면 동안만 숨김 / 누른 뒤 postWait 대기 / 다른 창이 앞으로 나왔으면 중지(false)
;  target: 그 좌표를 얻은 스캔 결과 영역(rc - ref에 요소 참조) -> 좌표로 다시 찾지 않고 그 요소에 바로 동작 (UIAHelper.ClickElement)
;          (없으면 좌표로 찾음 - UIAHelper.ClickAt: 1부에서 숫자로만 넘겨받은 2부의 서랍 최소화·저장 예비 좌표)
; ==========================================================
SafeClick(x, y, holdMs := 85, postWait := 120, target := 0) {
    global IsMacroRunning
    if (!IsMacroRunning || (x == 0 && y == 0))   ; 매크로 중단 또는 좌표 미확보(탐색 실패) 시 즉시 탈출
        return false

    ; 0) [가림 방지] 항상 위 HUD가 클릭 지점을 가리면 클릭하는 동안만 숨김 (HUD 요소가 그 좌표의 요소로 잡히지 않도록)
    ;    + 클릭 뒤 활성 창이 바뀌었는지 확인 (아래 8단계) - 다른 창이 앞으로 나왔으면 뒤따르는 입력 전에 중지
    ;    (화면 워터마크 등 투명 오버레이 창 때문에 '그 지점의 창' 판별은 PC마다 틀릴 수 있어 쓰지 않음 - 백그라운드 클릭은 크롬 요소인지 따로 확인)
    activeBefore := WinActive("A")
    ; [앞 창 확인] 누르기 전에 앞 창이 크롬인지 확인 (진행 중 사용자가 엑셀 등을 눌러 앞 창이 바뀐 경우)
    ;  -> 다른 프로그램 화면을 훑지 않고 바로 '다른 창이 앞에 있음'으로 멈춤 (뒤따르는 키 입력이 그 창에 들어가지 않도록 - 예전 클릭 뒤 확인과 같은 목적)
    ;  (검토 확정 지적 2026-10-22: 그대로 두면 다른 프로그램 화면 전체를 스캔한 뒤 '누를 요소를 찾지 못함'이라는 엉뚱한 이유로 멈춤)
    isBrowser := false
    try isBrowser := IsBrowserExe(WinGetProcessName("ahk_id " activeBefore))
    if (!isBrowser) {
        StopForFocusLost(activeBefore, true)
        return false
    }
    hudHidden := HideHudIfCovers(x, y)

    ; [백그라운드 클릭] 찾아 둔 요소(target)가 있으면 그 요소에 바로 / 없으면(숫자 좌표 예비 경로) 그 좌표의 요소가 확실할 때만
    pid := 0
    try pid := WinGetPID("ahk_id " activeBefore)
    why := "", via := "", gone := false, t0 := A_TickCount
    if (IsObject(target) && target.HasOwnProp("ref") && IsObject(target.ref)) {
        how := UIAHelper.ClickElement(target.ref.p, x, y, &why, &via, &gone)   ; 찾아 둔 그 요소에 바로 (좌표 판정 없음)
        ; [다시 그려짐 대비] 그 요소가 사라졌으면 같은 종류·같은 자리(±2px) 요소를 한 번만 다시 찾아 누름 (검토 지적 2026-10-22 -
        ;  검색 결과 목록이 한 번 더 그려지는 경우 등 / 못 찾거나 여럿이면 멈춤 - 추정 클릭 아님)
        if (how == "" && gone && IsMacroRunning && (fresh := UIAHelper.RefindSame(activeBefore, target))) {
            how := UIAHelper.ClickElement(fresh.ref.p, x, y, &why, &via)
            via .= " 다시 찾음"
        }
    } else
        how := UIAHelper.ClickAt(x, y, pid, activeBefore, &why, &via)
    ShowHudAgain(&hudHidden)       ; 클릭 동안 숨긴 HUD 다시 표시 (포커스 이동 없음)
    if (how == "") {
        if (IsMacroRunning)
            StopForBgClickFail(x, y, activeBefore, why)
        return false
    }
    Log("CLICK 백그라운드 " how " (" via " " (A_TickCount - t0) "ms)")   ; 검증용: 동작 종류 / 요소를 찾은 단계 / 걸린 시간 (이름·값 없음)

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

; [검증 단계] 백그라운드 클릭을 못 했을 때: 어느 작업·단계·좌표·이유인지 안내 후 비상 중지 (클립보드 복원 + 리로드)
;  - 마우스 클릭으로 대신하지 않음 (업무 PC에서 백그라운드 클릭이 모든 단계에서 되는지 확인하기 위함 - 2026-10-22 사용자 요청)
;  - 안내 내용을 그대로 알려 주면 그 단계만 고칠 수 있음 / 좌표는 크롬 창 기준 (고객 정보 없음)
;  - 이미 끝난 일도 함께 안내 (검토 지적 2026-10-22: 저장·기록이 끝난 뒤 멈추면 다시 저장·기록해 중복될 수 있음)
;    F2: 완료·중단 단계 목록(F2ProgText) + 저장 단추를 이미 눌렀으면 '다시 저장하지 마세요' / F1 등: 작업이 남긴 메모(BgStopNote - 예: 업무.txt 기록 끝남)
StopForBgClickFail(x, y, hwnd, why) {
    global MacroName, F2Prog, BgStopNote, StopCausePending
    wx := 0, wy := 0
    try WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    stage := MacroName
    if (InStr(MacroName, "F2") == 1 && IsObject(F2Prog) && F2Prog.HasOwnProp("cur") && F2Prog.cur != "")
        stage .= " / " F2Prog.cur
    done := ""
    if (InStr(MacroName, "F2") == 1 && IsObject(F2Prog)) {
        saved := false
        for d in F2Prog.done
            if InStr(d, "저장 클릭")
                saved := true
        done := "`n`n" F2ProgText() (saved ? "`n⚠️ 서랍 [저장] 단추는 이미 눌렀습니다. 다시 저장하지 마세요. (추천 창이 뜨면 F2로 추천 메뉴를 열 수 있습니다)" : "")
    } else if (BgStopNote != "")
        done := "`n`nℹ️ " BgStopNote
    Log("STOP 백그라운드 클릭 못 함: " stage " / 창 기준 " (x - wx) "," (y - wy) " / " why (done != "" ? " / " StrReplace(Trim(done, "`n"), "`n", " / ") : ""))
    ToolTip()
    ; 안내창이 떠 있는 동안 Esc·F12를 눌러도 STOP 줄 원인이 '백그라운드 클릭 실패'로 남도록 안내창 전에 넣어 둠 (검토 지적 #23 2026-10-22)
    stopCause := "백그라운드 클릭 실패"
    StopCausePending := stopCause
    MsgBox("⚠️ 백그라운드 클릭(마우스를 움직이지 않는 클릭)을 하지 못해 작업을 멈췄습니다.`n`n"
        . "작업: " stage "`n위치: 크롬 창 기준 " (x - wx) ", " (y - wy) "`n이유: " why done "`n`n"
        . "이 안내 내용을 알려 주시면 그 단계를 고치겠습니다. 남은 부분은 직접 진행해 주세요.`n(확인을 누르면 스크립트가 다시 시작됩니다)", "백그라운드 클릭 확인", "Icon! 0x40000")
    EmergencyStopMacro(stopCause)
}

; 클릭 뒤 다른 창이 앞으로 나왔을 때: 그 창에 입력이 들어가지 않도록 안내 후 비상 중지 (클립보드 복원 + 리로드)
;  - 로그에는 그 창의 프로그램/종류만 기록 (창 제목은 고객 정보가 있을 수 있어 기록하지 않음)
;  - beforeClick = true: 누르기 전에 이미 크롬이 아닌 창이 앞에 있음 (백그라운드 클릭 전 확인 - SafeClick)
StopForFocusLost(nowHwnd, beforeClick := false) {
    global StopCausePending
    info := "알 수 없음"
    try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)
    Log("STOP " (beforeClick ? "클릭 전 앞 창이 크롬이 아님(" : "클릭 뒤 다른 창(") info ")" (beforeClick ? " - 중지" : "이 앞으로 나와 중지"))
    ToolTip()
    ; 안내창이 떠 있는 동안 Esc·F12를 눌러도 STOP 줄 원인이 '포커스 잃음(…)'으로 남도록 안내창 전에 넣어 둠 (검토 지적 #23 2026-10-22)
    stopCause := beforeClick ? "포커스 잃음(클릭 전)" : "포커스 잃음(클릭 뒤)"
    StopCausePending := stopCause
    MsgBox("⚠️ " (beforeClick ? "누르기 전에 작업 창이 아닌 다른 창(" info ")이 앞에 있어" : "클릭한 뒤 다른 창(" info ")이 앞으로 나와") " 작업을 멈췄습니다.`n"
        . (beforeClick ? "(진행 중 다른 창을 누르면 이어지는 입력이 그 창에 들어갈 수 있음)" : "(다른 창이 클릭 위치를 가렸거나 포커스를 가져감)") "`n`n"
        . "그 창을 옮기거나 닫은 뒤 다시 실행해 주세요.`n(확인을 누르면 스크립트가 다시 시작됩니다)", "작업 창 포커스 잃음", "Icon! 0x40000")
    EmergencyStopMacro(stopCause)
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
    ; [스캔 종류별 집계] 개선사항 5번 ③ (2026-10-22 사용자 요청: 추천대로) - 태그 -> { n: 횟수, ms: 합계 ms, maxLen: 최대 요소 수 }
    ;  - 매크로 실행 중(IsMacroRunning)에 끝난 스캔만 모음 (BeginMacro에서 비움, EndMacro가 'RUN  스캔: …' 한 줄로 기록 - ScanTagSummary)
    ;  - 태그는 GetRootAndArray의 매개변수로 받음 (정적 변수에 '지금 스캔 종류'를 적어 두는 방식은 쓰지 않음:
    ;    단축키 스레드가 타이머 스캔 도중에 끼어드는 것이 실측돼, 끼어든 쪽이 바꾼 종류로 잘못 집계될 수 있음)
    static scanTags := Map()
    static lastLen    := -1      ; 마지막 화면 스캔(GetRootAndArray)이 받은 요소 수 (-1 = 스캔 실패 / 0 = 정상 스캔인데 조건에 맞는 요소 없음)
    static lastHwnd   := 0       ; 마지막 화면 스캔(GetRootAndArray)에 넘겨받은 창 (검토 지적 #15·#40 2026-10-22 - LogNearMiss가 '같은 창의 직전 스캔 실패'인지 볼 때)
    static lastScanOk := false   ; 마지막 서랍 목록 스캔(ScanDrawerTreeColumn) 성공 여부 ('빈 목록'과 '스캔 실패' 구분)
    static treeMixed  := false   ; 마지막 서랍 목록 스캔에서 한 열 범위에 다른 열 항목이 섞였는지 (크롬 확대 등)
    static treeScrolled := false ; 마지막 서랍 목록 스캔에서 목록이 아래로 스크롤되어 위쪽 행이 가려졌는지 (행 번호가 밀려 선택 안 함)
    static treeClippedBelow := false ; 마지막 서랍 목록 스캔에서 마지막 보이는 행 아래에 같은 열의 가려진(화면 밖) 행이 있는지
                                     ;  (읽기만 - 목록은 그대로 / 행 수가 '보이는 행'뿐이라 위치값 안내(ProductPosHint)를 내지 않는 데만 씀, 검토 지적 #2 2026-10-22)
    static lastReserveOk := true ; 마지막 SoftphoneReserveAndCallWait의 업무예약 체크 확인 결과 (false = 체크 상태를 확인하지 못함 -> 안내)
    static softStatusCnt := ""   ; 마지막 IsSoftphoneInCall에서 센 상태 글자 개수 ("대기 n개 / 후처리 m개" - 콜대기 감시 로그용, 소프트폰에서 직접 대기 취소)
    static recModalSeen := false ; 마지막 서랍·목록 스캔에서 '상담 결과 추천' 창(화면 전체 대화상자)이 보였는지 (F2 클릭 전 가림 확인용, RecModalBlocks)
    static rawWalker  := 0       ; 부모 요소를 거슬러 올라가는 트리 탐색기 (IUIAutomation::get_RawViewWalker - F2 스크롤 영역 맨 위로, 처음 쓸 때 받음)

    ; 웹 화면 배율 = 크롬 창이 있는 모니터 배율 (5% 이내는 1.0 - 업무 PC = 1.0) / 창 영역 + 배율 묶음 (서랍 판정 기준선 환산용)
    ;  - v5는 F2 시작 때 잰 값을 창별로 기억했지만, 크롬 확대 기준값이 실측 전(0)이라 그 값도 늘 모니터 배율과 같았음 -> v6는 바로 계산
    static ScaleOf(hwnd) => SnapScale(WinDpi(hwnd) / 96)
    static Geo(hwnd) {
        r := GetWinRect(hwnd)
        return { left: r[1], top: r[2], right: r[3], bottom: r[4], s: this.ScaleOf(hwnd) }
    }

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
        ; [멈춤 방지] UIA 호출 시간 한도: 크롬이 응답하지 않을 때 요청 1건이 기본값(연결 2초 / 요청 20초)만큼 스크립트를 붙잡지 않도록
        ;  - 연결 3초 / 요청 5초 -> 시간 초과는 스캔 실패로 처리되어 기존 재시도·중단 경로를 탐 (정상 응답 0.1~0.5초에는 영향 없음)
        ;  - IUIAutomation2 = {34723AFF-0C9D-49D0-9896-7AB52DF8CD8A}: put_ConnectionTimeout = vtable 61 / put_TransactionTimeout = 63
        ;  - 지금 객체(CUIAutomation)가 IUIAutomation2를 지원하지 않으면 로그만 남기고 기본값 그대로 (CUIAutomation8로 바꾸지 않음)
        try {
            u2 := ComObjQuery(this.uia, "{34723AFF-0C9D-49D0-9896-7AB52DF8CD8A}")
            ComCall(61, u2, "UInt", 3000)
            ComCall(63, u2, "UInt", 5000)
            Log("UIA  호출 시간 한도 설정 (연결 3초 / 요청 5초)")
        } catch {
            Log("UIA  호출 시간 한도 미지원 (기본값 유지)")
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
    ;  - [강제 종료 방지] 검토 지적 #35 (2026-10-22): oleacc.dll을 처음 한 번 LoadLibrary로 올려 두고 내리지 않음 (static - 첫 호출 때 1번만)
    ;    DllCall은 미리 올라와 있지 않은 DLL을 호출 뒤 바로 내림 -> 아래 AccessibleObjectFromWindow가 돌려준 객체의 코드가 사라져
    ;    그 객체를 해제(ObjRelease)하는 순간 try로도 못 막는 메모리 오류로 스크립트가 꺼짐
    ;    (개발 PC 시험: UIA를 초기화하지 않고 부르면 재현 / 지금은 Init의 GetRootElement가 oleacc를 먼저 올려 두어 우연히 안전했을 뿐
    ;     - 업무 PC의 Windows 빌드에서도 그런지는 모름 -> 그 우연에 기대지 않도록 직접 올려 둠 / uia_test Wake와 같은 방식, 동작은 같음)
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
                ;  - 크롬에서는 기존과 동일하게 동작 (업무 환경에서 검증된 경로 유지)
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
                Sleep(60)                                ; 처음 1회 대기는 기존과 같음
        }
        return targetHwnd
    }

    ; cond: 조건 필터 (CondCT / CondNameNotEmpty 결과, 0 = 전체 스캔)
    ; tag : 스캔 종류 이름 (개선사항 5번 ③ - 'F1정보' / '소프트폰' / '통화확인' / 'CSMS' / 'F2시작' / '편집칸' / '서랍' / '서랍탭' / '목록'
    ;       / '추천창' / '추천창확인' / '발송' / '보내기' / '발송스크롤' / '…스크롤' / '다시찾기' - 각 Scan* 함수가 넘김, 안 넘기면 '기타'
    ;       / '진단' - 개선사항 7번 ①: '못 찾음' 분기(대부분 멈추는 실패 분기 - 예외는 LogNearMiss 설명)에서 도는 후보 기록 스캔 LogNearMiss)
    ;  - 실행 중(IsMacroRunning) 스캔만 종류별 횟수·합계 ms·최대 요소 수를 모음 (scanTags -> EndMacro가 한 줄 기록)
    ;  - [한계] 시간은 벽시계 시간(A_TickCount 차이): 스캔 도중 Sleep·COM 대기 사이에 다른 스레드(타이머 스캔·단축키)가 끼어들면
    ;    그 시간까지 섞임 (기존 scanMsTotal과 같은 한계) / 매크로 진행 중 끼어든 타이머 스캔(통화확인·추천창확인 등)도 그 종류로 함께 집계됨
    ;    / 시작할 때 실행 중이 아니던 타이머 스캔도 끝날 때 실행 중이면 집계됨 (끝난 시점 기준)
    static GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond := 0, tag := "") {
        global IsMacroRunning
        rootEl := 0, arr := 0, len := 0
        this.lastLen := -1
        this.lastHwnd := chromeHwnd        ; 검토 지적 #15·#40 - LogNearMiss의 '진단 생략' 판단용 (lastLen과 짝)
        if (tag == "")
            tag := "기타"
        if !this.Init()
            return false
        if (this.filterOK != true)
            cond := 0
        callStart := A_TickCount
        ok := this.GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond, tag)
        this.lastHwnd := chromeHwnd        ; 검토 지적 #15·#40 - 도중(대기·COM 호출 사이)에 끼어든 다른 스캔이 바꿨을 수 있어 방금 정한 lastLen과 다시 짝을 맞춤
        callMs := A_TickCount - callStart
        this.scanCount++, this.scanMsTotal += callMs   ; 깨우기 + 루트 + 목록 받기 전체 시간 (실행 로그용)
        if (IsMacroRunning)
            this.AddScanTag(tag, callMs, len)
        return ok
    }

    ; 스캔 종류별 집계에 1회 더함 (개선사항 5번 ③) - n: 받은 요소 수 (실패 = 0)
    ;  - 집계 Map을 먼저 지역 변수로 받아 둠: 이 함수 도중에 단축키 스레드가 끼어들어 BeginMacro가 새 Map으로 바꿔도
    ;    '있는지 확인 -> 꺼내기' 사이에 Map이 바뀌어 꺼내기 오류가 나지 않도록 (이번 1회는 이전 Map에 더해지고 끝)
    static AddScanTag(tag, ms, n) {
        tags := this.scanTags
        if !tags.Has(tag)
            tags[tag] := { n: 0, ms: 0, maxLen: 0 }
        st := tags[tag]
        st.n += 1, st.ms += ms
        if (n > st.maxLen)
            st.maxLen := n
    }

    ; ----------------------------------------------------------
    ; [못 찾음 후보 기록] 개선사항 7번 ① (2026-10-22 사용자 요청: 추천대로) - '못 찾음'으로 멈추는 실패 분기에서 부름 (평소 속도는 같음)
    ;    (예외 2곳 - 검토 지적 #40 2026-10-22 주석 바로잡음: ① 콜대기 중 수동 F1은 실패가 아니어도 끝날 때마다 소프트폰 스캔 1회
    ;     - 사용자가 고른 대안 / ② 추천 창 '무상' 못 찾음은 멈추지 않고 이어지는 분기라 그 스캔만큼 다음 '처리내용' 클릭이 늦어짐)
    ;  - [진단 생략] 검토 지적 #15·#40 (2026-10-22): 같은 창(hwnd)의 직전 화면 스캔 자체가 실패(lastLen = -1 - 크롬·소프트폰 응답 없음,
    ;    접근성 꺼짐 등 '읽기 실패')였으면 진단 스캔을 하지 않고 'MISS … 진단 생략 (화면 읽기 실패)' 1줄만 남김
    ;    -> 응답 없는 창에 스캔을 한 번 더 보내 UIA 요청 한도(최대 5초)까지 실행 중 표시·클립보드 복원·EndMacro가 늦어지지 않도록
    ;       (그런 스캔은 어차피 '확인 못 함'만 남겨 진단 가치가 없음) / 정상 '못 찾음'(lastLen ≥ 0)은 지금처럼 기록
    ;    / 직전 실패가 다른 창이면(예: 수동 F1 끝의 소프트폰 진단인데 직전 실패는 상담 창 스캔) 지금처럼 진단 스캔 (lastHwnd로 구분)
    ;    (한계: lastLen·lastHwnd는 모든 스캔이 함께 쓰는 값이라, 실패 뒤 그 사이에 끼어든 타이머 스캔이 있으면 그 스캔 결과로 판단함)
    ;  - 그 종류(cts) 요소만 1회 스캔(태그 '진단')해, 이름에 단서 조각(hints 중 하나)이 든 '화면 안' 요소를 최대 6개까지 한 줄로 기록
    ;    예: MISS 연필 후보: "구독여부 편집"(50000, 17x17, 창 기준 1230,560)
    ;    (종류, 너비x높이, 요소 가운데의 창 기준 위치 / 6개를 넘으면 '외 N개' / 화면 밖(IsOffscreen)에만 있는 같은 단서 요소는 개수만)
    ;  - 목적: 업무 PC 화면(요소 이름·위치)이 바뀌어 멈췄을 때 그 순간의 후보를 로그로 남겨, 개발 PC에서 uia_test로 같은 상황을 다시 만들지 않아도 되게
    ;    (한계: 같은 종류(cts)에 단서 조각이 남아 있을 때만 잡음 - 단추가 링크로 바뀌거나 이름이 완전히 바뀌면 '후보 없음'
    ;     / 이름을 고치려면 지금처럼 코드 상수를 고치고 코드 전체를 다시 붙여넣어야 함 - 설정 파일에는 화면 요소 이름 설정이 없음)
    ;  - 개인정보: 텍스트(50020) 요소는 읽지 않음(cts에 넣지 않고, 조건 필터가 꺼져 전체 스캔이 돼도 종류를 다시 보고 건너뜀)
    ;    / 값(ValuePattern)은 읽지 않음 / 이름에 '콜센터'·'고객님'이 들어간 요소는 뺌
    ;    / 이름은 숫자를 먼저 MaskDigits(Log와 같은 규칙)로 가린 뒤 24자로 자름 (검토 지적 #14 2026-10-22: 예전처럼 자른 뒤 Log가 가리면
    ;      24자 경계에 걸린 전화번호가 '끝 4자리'·'7자리 이상' 규칙에 모두 안 맞아 가운데 자리가 그대로 남았음)
    ;    -> 단서는 호출부에서 좁게 (고객 이름이 섞일 수 있는 '편집'·'고객' 같은 넓은 단서는 쓰지 않음)
    ;  - 같은 label은 매크로 실행당 1번만 (BeginMacro에서 nearMissDone을 새 Map으로 비움)
    ;    / 실행 중이 아니면(IsMacroRunning = false - Esc 뒤·EndMacro 뒤) 스캔하지 않음
    ;  - 화면을 읽기만 함 (클릭·포커스·스크롤·키 입력·툴팁 없음) / 어떤 오류도 호출부로 넘기지 않음 (실패 분기의 정리 순서를 바꾸지 않도록)
    ;  - 좌표는 창 기준 (WinGetPos - 소프트폰처럼 작은 창도 화면 전체로 바꾸지 않음 / 창 위치를 못 읽으면 화면 기준 그대로)
    ; ----------------------------------------------------------
    static nearMissDone := Map()
    static LogNearMiss(hwnd, label, cts, hints) {
        global IsMacroRunning
        if (!IsMacroRunning || !hwnd)
            return
        rootEl := 0, arr := 0, len := 0
        try {
            done := this.nearMissDone      ; 지역 변수로 받아 둠 (도중에 BeginMacro가 새 Map으로 바꿔도 이번 확인·표시는 같은 Map - AddScanTag와 같은 방식)
            if done.Has(label)
                return
            done[label] := true
            ; [진단 생략] 검토 지적 #15·#40 - 같은 창의 직전 스캔이 '읽기 실패'면 다시 스캔하지 않음 (실행당 1번 표시는 위에서 이미 함)
            if (this.lastLen < 0 && this.lastHwnd == hwnd) {
                Log("MISS " label " 진단 생략 (화면 읽기 실패)")
                return
            }
            hintText := "", ctText := ""
            for h in hints
                hintText .= (A_Index > 1 ? "·" : "") "'" h "'"
            want := Map()                  ; 기록할 종류 (텍스트 50020은 넘겨받아도 빼고 셈)
            for t in cts {
                if (t != 50020)
                    want[t] := true
                ctText .= (A_Index > 1 ? "·" : "") t
            }
            if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(cts*), "진단") {
                Log("MISS " label " 후보 " ((this.lastLen == 0) ? "없음 (종류 " ctText " 요소가 하나도 없음)" : "확인 못 함 (화면 스캔 실패)"))
                return
            }
            ; 창 위치 (못 읽으면 0,0 = 화면 기준) - 실패하면 출력 변수가 '값 없음'이 되므로 따로 받아 성공했을 때만 옮김 (화면 없는 시험에서 확인)
            wx := 0, wy := 0
            try {
                WinGetPos(&px, &py, , , "ahk_id " hwnd)
                wx := px, wy := py
            }
            found := [], more := 0, offN := 0
            Loop len {
                el := 0
                ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
                if (!el)
                    continue
                ct := this.GetControlType(el)
                if want.Has(ct) {
                    name := Trim(this.GetName(el))
                    hit := false
                    for h in hints {
                        if InStr(name, h) {
                            hit := true
                            break
                        }
                    }
                    if (hit && !InStr(name, "콜센터") && !InStr(name, "고객님")) {
                        if this.GetIsOffscreen(el)
                            offN++                 ; 화면 밖(스크롤·숨김) 같은 단서 요소는 개수만
                        else if (found.Length >= 6)
                            more++
                        else {
                            rc := this.GetRect(el)
                            name := MaskDigits(name)   ; 검토 지적 #14 - 숫자를 먼저 가린 뒤 자름 (자른 뒤 가리면 경계에 걸린 번호가 남음)
                            short := (StrLen(name) > 24) ? SubStr(name, 1, 24) "…" : name
                            found.Push('"' short '"(' ct ", " rc.w "x" rc.h ", 창 기준 " (rc.cx - wx) "," (rc.cy - wy) ")")
                        }
                    }
                }
                ObjRelease(el)
            }
            list := ""
            for f in found
                list .= (A_Index > 1 ? " / " : "") f
            Log("MISS " label " 후보" (found.Length ? ": " list (more ? " / 외 " more "개" : "") : " 없음")
                . " (단서 " hintText " / 종류 " ctText " 요소 " len "개" (offN ? " / 화면 밖 같은 단서 " offN "개" : "") ")")
        } catch {
            Log("MISS " label " 후보 기록 중 오류 (건너뜀)")
        } finally {
            if (arr)
                ObjRelease(arr)
            if (rootEl)
                ObjRelease(rootEl)
        }
    }

    ; ----------------------------------------------------------
    ; [렌더 창이 빈 크롬 -> 최상위 창 안의 웹 문서에서 읽기] 개선사항 2-1 (2026-10-22 사용자 요청: 추천대로 / 검토 지적 #30·#31·#33 2026-10-22 고침)
    ;  - 배경: 개발 PC 크롬(버전 155)은 안쪽 화면 창(Chrome_RenderWidgetHostHWND)을 루트로 읽으면 화면 요소가 0개이고,
    ;    크롬 창 전체(최상위 창)를 루트로 읽어야만 웹 화면이 읽히는 경우가 있었음 (렌더 창 루트는 정상으로 받아지므로
    ;    기존 '루트를 못 받으면 최상위 창' 대체 경로로는 넘어가지 않음) -> 업무 PC 크롬이 이렇게 업데이트되면 F1~F4가 화면을 전혀 못 읽음
    ;  - 동작: GetRootAndArrayInner가 렌더 창을 깨우고(force) 120ms 뒤 다시 읽었는데도 '빈 트리'(기존 판정 기준 그대로:
    ;    요소 5개 미만 + 조건 스캔이면 단추도 없음 = TreeFilled가 거짓)이면, 최상위 창(GA_ROOT) 안의 '웹 문서'(TopDocOf)를 루트로
    ;    '같은 조건(cond)'으로 한 번 더 읽고, 그 결과도 같은 빈 트리 기준을 통과할 때만 그 결과를 씀
    ;  - [검토 지적 #30·#33 2026-10-22] 최상위 창에서는 창 전체가 아니라 '웹 문서(종류 50030)' 하위만 읽음
    ;    (예전: 창 전체를 읽고 '요소 1개 이상'이면 채택 -> 웹 화면이 잠깐 빈 순간(탭 전환 직후·로딩·접근성 꺼짐)에도
    ;     크롬 자체 화면(제목줄 최소화·닫기 단추, 주소창, 탭, 북마크 - 개발 PC 실측 서랍 조건 32개)만으로 채택되어
    ;     스캔 실패(-1)가 '정상 스캔'으로 바뀌고(통화 확인 '판정 불가' -> '아님' 등) 그 창이 영구히 기억됐음
    ;     / 못 찾음 후보 기록(LogNearMiss)에 주소창·'탭 검색' 단추·북마크가 섞였음)
    ;    -> 웹 문서 하위는 렌더 창에서 읽은 것과 같은 범위 (개발 PC 실측: 서랍 조건 문서 하위 114개 = 렌더 창 114개)
    ;  - [검토 지적 #31 2026-10-22] 이 Map(최상위 창 hwnd -> true)의 기억은 '깨우기+120ms 대기를 건너뛰라는 표시'로만 씀
    ;    · 기억된 창도 매 스캔 먼저 렌더 창을 (깨우기·대기 없이) 1회 읽음 - 빈 렌더 창 읽기는 실측 0ms
    ;      -> 빈 트리 기준을 통과하면 그 결과를 쓰고 기억을 지움 (자가 회복 - 예전에는 크롬을 다시 띄울 때까지 렌더 창을 다시 보지 않았음)
    ;      -> 비어 있으면 바로 웹 문서를 읽음 (기억이 있어 깨우기·대기를 건너뜀) / 웹 문서도 비면 예전처럼 깨우기+120ms 뒤 다시 읽음
    ;    · 빈 트리 판정은 실제로 읽은 루트(렌더 루트 또는 웹 문서)에 대해 함 (최상위 창 루트에는 크롬 단추가 늘 있어 속지 않도록)
    ;    · 계기 예: 개발 PC 크롬은 창이 보일 때 렌더 창이 정상이고 '최소화'하면 렌더 창이 0개로 빔 (실측) -> 최소화된 동안만 웹 문서에서 읽음
    ;  - 로그는 바뀔 때(기억할 때)와 돌아올 때(기억을 지울 때)만 1줄씩 (같은 상태가 이어지는 동안은 다시 남기지 않음)
    ;  - 크롬을 다시 띄우거나 새 창이 열려 최상위 창 핸들이 바뀌면 Map에 없으므로 자연히 처음부터 다시 판정
    ;    (닫힌 창의 항목은 지우지 않음 - 창 몇 개분이라 작음)
    ;  - 렌더 창이 정상이면(처음 스캔에서 빈 트리가 아니면) 기존과 완전히 같음 (추가 스캔·대기 없음 / 기억된 창이 하나도 없으면 GetAncestor도 안 부름
    ;    - 기억된 창이 있을 때만 GetAncestor 1번 + Map 확인, 스캔은 아님)
    ;    / 처음 스캔이 비어 깨운 뒤 재확인한 경우만: 결과가 5개 미만인 조건 스캔이면 단추 확인(FindFirst) 1회가 더해짐 (빈 트리 판정용)
    ; ----------------------------------------------------------
    static TopReadMap := Map()

    ; 받은 목록이 '비지 않았는지' (= 빈 트리가 아님 - 기존 판정 기준 그대로, 검토 지적 #30·#31 2026-10-22에 함수로 묶음)
    ;  - 요소 5개 이상이면 찼음 / 5개 미만이면: 전체 스캔(cond 0)은 빈 것 / 조건 스캔은 그 루트(el) 하위에 단추(50000)가 하나라도 있으면 찼음
    ;    (필터 스캔은 결과가 적은 게 정상일 수 있음 -> 단추가 있으면 '접근성 켜짐'으로 봄)
    ;  - el은 실제로 읽은 루트 (렌더 루트 또는 웹 문서) -> 최상위 창 루트의 크롬 자체 단추에 속지 않음
    static TreeFilled(el, n, cond) => (n >= 5) || (cond && this.HasMatch(el, 4, this.CondCT(50000)))

    ; 최상위 창 안의 '웹 문서' = 화면 안의 가장 큰 문서(종류 50030) 요소 (검토 지적 #30 2026-10-22 / 돌려준 요소는 호출부가 해제, 없으면 0)
    ;  - 빠른 길: FindFirst(문서 종류, 하위 전체) = 트리 순서 첫 문서 (개발 PC 실측 15ms에 본문 문서 1920x911을 바로 찾음)
    ;  - 그 문서가 화면 밖(IsOffscreen)이거나 창 넓이의 절반 미만이면(다른 작은 문서가 먼저 나온 경우) FindAll로 '화면 안의 가장 큰 문서'를 고름
    ;    (실측 31~109ms - 페이지 안 iframe 문서는 본문 문서보다 크지 않으므로 같은 크기면 먼저 나온 바깥 문서를 씀)
    ;    / 최소화된 창은 GetWinRect가 화면 전체 크기를 돌려주므로 본문 문서(복원 크기)가 그대로 통과 (개발 PC 실측: 최소화 중에도 문서는 화면 안)
    ;  - 문서 종류 조건을 못 만들면(0) 하위 전체에서 종류를 보고 고름 / 어떤 오류도 밖으로 넘기지 않음 (못 찾으면 0 = 웹 문서 읽기 안 함)
    ;  - 읽기만 함 (클릭·포커스·스크롤 없음)
    static TopDocOf(topHwnd) {
        tEl := 0, doc := 0, arr := 0, n := 0
        try ComCall(6, this.uia, "Ptr", topHwnd, "Ptr*", &tEl)               ; ElementFromHandle (최상위 창)
        if (!tEl)
            return 0
        try {
            docCond := this.CondCT(50030)
            if (docCond) {
                try ComCall(5, tEl, "Int", 4, "Ptr", docCond, "Ptr*", &doc)  ; FindFirst(TreeScope_Descendants=4)
                if (doc) {
                    rc := this.GetRect(doc), wr := GetWinRect(topHwnd)
                    if (this.GetIsOffscreen(doc) || rc.w * rc.h * 2 < (wr[3] - wr[1]) * (wr[4] - wr[2]))
                        ObjRelease(doc), doc := 0                            ; 화면 밖 / 창의 절반 미만 -> 아래에서 가장 큰 문서를 고름
                }
            }
            if (!doc) {
                best := 0
                arr := this.FindAllElements(tEl, docCond)                    ; docCond 0 = 하위 전체 (종류는 아래에서 다시 봄)
                if (arr)
                    ComCall(3, arr, "Int*", &n)
                Loop n {
                    e := 0
                    ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
                    if (!e)
                        continue
                    if (this.GetControlType(e) == 50030 && !this.GetIsOffscreen(e)) {
                        r := this.GetRect(e)
                        if (r.w * r.h > best) {
                            if (doc)
                                ObjRelease(doc)
                            doc := e, e := 0, best := r.w * r.h
                        }
                    }
                    if (e)
                        ObjRelease(e)
                }
            }
        } catch {
            if (doc)
                ObjRelease(doc), doc := 0
        }
        if (arr)
            ObjRelease(arr)
        ObjRelease(tEl)
        return doc
    }

    ; 웹 문서를 루트로 같은 조건(cond)으로 읽어, 빈 트리 기준(TreeFilled)을 통과할 때만 rootEl·arr·len을 그 결과로 바꿈 (검토 지적 #30·#31 2026-10-22)
    ;  - 바꿀 때 원래 rootEl·arr(렌더 창 쪽)은 여기서 해제 / 통과 못 하면 원래 값은 그대로 두고 읽은 것만 해제 -> false
    static UseTopDoc(topHwnd, cond, &rootEl, &arr, &len) {
        doc := this.TopDocOf(topHwnd)
        if (!doc)
            return false
        dArr := this.FindAllElements(doc, cond), dLen := 0
        if (dArr)
            try ComCall(3, dArr, "Int*", &dLen)
        if (!dArr || !this.TreeFilled(doc, dLen, cond)) {
            if (dArr)
                ObjRelease(dArr)
            ObjRelease(doc)
            return false
        }
        if (arr)
            ObjRelease(arr)
        if (rootEl)
            ObjRelease(rootEl)
        rootEl := doc, arr := dArr, len := dLen
        return true
    }

    ; 렌더 창이 다시 찼음 -> 웹 문서 읽기 기억을 지움 (자가 회복 - 검토 지적 #31 2026-10-22 / 돌아올 때만 로그 1줄)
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

    static GetRootAndArrayInner(chromeHwnd, &rootEl, &arr, &len, cond, tag := "기타") {
        this.lastLen := -1                 ; 아래에서 정상 스캔이 확인될 때만 요소 수로 바꿈
        targetHwnd := this.WakeChromeAccessibility(chromeHwnd)   ; 깨우기는 웹 문서 읽기로 기억된 창이어도 그대로 (렌더 창 접근성 유지 - 3초에 1회)
        if (!targetHwnd)
            return false
        ; [개선사항 2-1 / 검토 지적 #31 2026-10-22] 웹 문서 읽기로 기억된 창이어도 언제나 렌더 창부터 읽음 (자가 회복용 - 빈 렌더 창 읽기는 실측 0ms)
        ;  (예전: 기억된 창은 처음부터 최상위 창 전체를 읽어 렌더 창을 다시 보지 않았음)
        rootHwnd := targetHwnd             ; 루트를 실제로 받은 창 (아래 웹 문서 읽기 판단용 - 개선사항 2-1)
        try ComCall(6, this.uia, "Ptr", targetHwnd, "Ptr*", &rootEl) ; ElementFromHandle
        if (!rootEl && targetHwnd != chromeHwnd) {
            try ComCall(6, this.uia, "Ptr", chromeHwnd, "Ptr*", &rootEl)
            rootHwnd := chromeHwnd
        }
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
        ;  - 필터 스캔은 결과가 적은 게 정상일 수 있음 -> 단추가 하나라도 있으면 '접근성 켜짐'으로 보고 재시도 생략 (TreeFilled - 판정 기준은 기존 그대로)
        emptyTree := !this.TreeFilled(rootEl, len, cond)
        if (emptyTree) {
            ; [개선사항 2-1 / 검토 지적 #30·#31·#33 2026-10-22] 렌더 창이 비면 최상위 창 안의 웹 문서(TopDocOf)를 루트로 읽음
            ;  - docOk: 렌더 창(최상위 창의 안쪽 창)을 읽은 경우만 (렌더 창이 없음 / 렌더 창 루트를 못 받아 넘겨받은 창 전체를 읽은 경우는 기존처럼 생략)
            ;  - remembered: 지난 스캔에서 웹 문서로 읽은 창 -> 깨우기+120ms 대기 없이 바로 웹 문서를 읽음 (기억은 이 '건너뛰기 표시'로만 씀)
            ;  - 웹 문서 결과도 빈 트리 기준(TreeFilled)을 통과할 때만 씀 -> 크롬 자체 화면만 있는 순간을 '정상 스캔'으로 잘못 받지 않음
            topHwnd := this.TopOf(chromeHwnd)
            docOk := (rootHwnd != topHwnd)
            remembered := docOk && this.TopReadMap.Has(topHwnd)
            adopted := remembered && this.UseTopDoc(topHwnd, cond, &rootEl, &arr, &len)
            if (!adopted) {
                ObjRelease(arr), arr := 0
                this.WakeChromeAccessibility(chromeHwnd, true)
                Sleep(120)
                scanStart := A_TickCount
                arr := this.FindAllElements(rootEl, cond)
                if (arr)
                    try ComCall(3, arr, "Int*", &len)
                if (arr && this.TreeFilled(rootEl, len, cond)) {
                    ; 깨운 뒤 다시 읽은 렌더 창이 참 -> 정상 스캔 (기억된 창이면 기억을 지움 = 돌아옴)
                    ;  (예전에는 여기서도 emptyTree를 그대로 둬, 요소 0개 + 단추 있음이면 실패(-1)로 셌음 - 처음 스캔에서 같은 상태면 '정상 0개'였던 것과 맞춤)
                    emptyTree := false
                    if (remembered)
                        this.ForgetTopDoc(topHwnd, tag, len)
                } else if (docOk) {
                    ; 깨우고 다시 읽었는데도 비어 있음 -> 웹 문서를 같은 조건(cond)으로 읽음 (목록을 못 받았어도 빈 것으로 봄)
                    ;  - 통과하면 그 결과(루트·목록·개수)로 바꾸고 이 창을 기억 (바뀔 때만 로그) / 못 하면 렌더 창 결과 그대로 (빈 트리 -> 아래에서 실패 -1)
                    renderLen := arr ? len : 0
                    adopted := this.UseTopDoc(topHwnd, cond, &rootEl, &arr, &len)
                    if (adopted && !this.TopReadMap.Has(topHwnd)) {
                        this.TopReadMap[topHwnd] := true
                        Log("UIA  렌더 창이 비어 웹 문서에서 읽음 (" tag ": 렌더 창 " renderLen "개 -> 최상위 창의 웹 문서 " len "개"
                            . " / 렌더 창이 빈 동안은 깨우기·대기 없이 웹 문서에서 읽고, 다시 차면 돌아감)")
                    }
                }
            }
            if (adopted)
                emptyTree := false             ; 실제로 읽은 루트(웹 문서)가 빈 트리 기준을 통과함 -> 정상 스캔
        } else if (this.TopReadMap.Count) {
            ; [검토 지적 #31 자가 회복] 기억된 창의 렌더 창이 처음 읽기에서 바로 참 -> 렌더 창 결과를 그대로 쓰고 기억을 지움
            ;  (기억된 창이 하나도 없으면 GetAncestor도 부르지 않음 -> 평소 경로는 기존과 같음)
            topHwnd := this.TopOf(chromeHwnd)
            if (rootHwnd != topHwnd && this.TopReadMap.Has(topHwnd))
                this.ForgetTopDoc(topHwnd, tag, len)
        }
        scanMs := A_TickCount - scanStart
        if (scanMs >= 300)   ; 느린 스캔만 기록 (실환경 속도 확인용) - 스캔 종류(tag)도 함께 (개선사항 5번 ③)
            Log("UIA  느린 화면 스캔 (" tag "): 요소 " len "개 / " scanMs "ms" (this.cacheReq ? " (캐시)" : " (실시간)") (cond ? " 필터" : ""))
        ; [스캔 실패와 빈 목록 구분] 조건 필터로 맞는 요소가 0개여도 화면에 단추가 있으면(접근성 켜짐) '정상 스캔 + 0개'
        ;  -> 깨운 뒤에도 트리가 비어 있거나 목록 자체를 못 받은 경우만 실패(-1) (반환값은 기존과 같음: 0개면 false)
        this.lastLen := (arr && !(emptyTree && len == 0)) ? len : -1
        if (!arr || len <= 0) {
            if (arr)
                ObjRelease(arr), arr := 0
            ObjRelease(rootEl), rootEl := 0
            return false
        }
        return true
    }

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

    ; 요소 영역 { x, y, w, h, cx, cy, ref }
    ;  - ref: 그 요소 참조 (ElRef - 영역 객체가 사라지면 자동 해제) -> 이 영역을 SafeClick의 target으로 넘기면 좌표로 다시 찾지 않고
    ;         그 요소에 바로 누름 동작을 보냄 (백그라운드 클릭 - 2026-10-22, UIAHelper.ClickElement)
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
        return { x: left, y: top, w: w, h: h, cx: left + (w // 2), cy: top + (h // 2), ref: this.ElRef(el, this.GetControlType(el)) }
    }

    ; 화면 요소 참조 하나 (만들 때 AddRef, 객체가 사라질 때 Release - 스캔 배열을 해제한 뒤에도 그 요소에 동작을 보낼 수 있게)
    ;  - ct: 그 요소의 종류 (다시 그려져 사라졌을 때 같은 종류만 다시 찾기 - UIAHelper.RefindSame)
    class ElRef {
        __New(p, ct := 0) {
            this.p := p, this.ct := ct
            ObjAddRef(p)
        }
        __Delete() {
            if (this.p)
                ObjRelease(this.p)
        }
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

    ; 현재 값 (입력칸/콤보 등 ValuePattern: get_CurrentValue) / 패턴 미지원 시 "" (hasPat = false)
    static GetValue(el, &hasPat := false) {
        hasPat := false
        if (!el)
            return ""
        pat := 0
        try ComCall(16, el, "Int", 10002, "Ptr*", &pat) ; UIA_ValuePatternId = 10002
        if (!pat)
            return ""
        hasPat := true
        bstr := 0
        try ComCall(4, pat, "Ptr*", &bstr)
        ObjRelease(pat)
        return this.TakeBStr(bstr)
    }

    ; 펼침 상태 (드롭다운/콤보): 1 = 펼쳐짐 / 0 = 접힘(확실) / -1 = 판정 불가
    ;  - 펼침/접힘 방식(ExpandCollapsePattern: 0 접힘 / 1 펼침 / 2 일부 펼침 / 3 하위 없음)과 ARIA 속성(expanded=true/false)을 함께 봄
    ;  - 두 값이 서로 다르면 판정 불가 (접힘이 확실할 때만 다시 누르도록 - 열려 있는 드롭다운을 누르면 닫혀 버림)
    ;  - 캐시되지 않는 크롬 왕복 호출이라 필요한 경우(드롭다운 옵션이 끝내 안 보일 때 / 첫 클릭 전 진단 기록)에만 호출
    ;  - p·a: 두 방식 각각의 값 (1 / 0 / -1, 실행 로그 진단용)
    static GetExpandState(el, &p := -1, &a := -1) {
        p := -1, a := -1
        if (!el)
            return -1
        pat := 0
        try ComCall(16, el, "Int", 10005, "Ptr*", &pat)   ; UIA_ExpandCollapsePatternId = 10005
        if (pat) {
            st := -1
            try ComCall(5, pat, "Int*", &st)              ; get_CurrentExpandCollapseState
            ObjRelease(pat)
            p := (st == 0) ? 0 : (st == 1 || st == 2) ? 1 : -1
        }
        aria := this.GetBStrProp(el, 46)                  ; get_CurrentAriaProperties (예: "expanded=false;haspopup=listbox")
        a := RegExMatch(aria, "i)(^|;)\s*expanded=true") ? 1 : RegExMatch(aria, "i)(^|;)\s*expanded=false") ? 0 : -1
        if ((p == 1 && a == 0) || (p == 0 && a == 1))
            return -1
        return (p == 1 || a == 1) ? 1 : (p == 0 || a == 0) ? 0 : -1
    }

    ; 포커스 요소의 이름·값·종류 읽기 (IUIAutomation::GetFocusedElement = vtable 8) - 반환: 읽기 성공 여부
    ;  - wantValue = false 이면 이름·종류만 (값 읽기는 입력 직후 크롬 응답이 느려 300ms 이상 걸린 실측이 있음 -> 꼭 필요할 때만)
    ;  - ct: ControlType (50004 = 편집칸) / 값 패턴이 없는 요소에서 값을 요청하면 false
    static GetFocused(&name, &value, wantValue := true, &ct := 0) {
        name := "", value := "", ct := 0
        if !this.Init()
            return false
        el := 0
        try ComCall(8, this.uia, "Ptr*", &el)
        if (!el)
            return false
        name := Trim(this.GetBStrProp(el, 23)), ok := true
        try ComCall(21, el, "Int*", &ct)                  ; get_CurrentControlType
        if (wantValue)
            value := this.GetValue(el, &ok)               ; 값 패턴이 없으면 ok = false
        ObjRelease(el)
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

    ; 2) 소프트폰 통화중 여부 순수 UIA 판별 (창이 가려져 있어도 DOM 텍스트로 즉시 감지)
    ;    반환: 1 = 통화중 / 0 = 아님 / -1 = 판정 불가 (스캔 실패 - 1회 실패를 '통화 끝'으로 보지 않도록 구분)
    ;    - status (선택): [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 같은 스캔에서 읽은 상태 글자
    ;      "대기" / "후처리" / "" (통화중·스캔 실패·못 찾음·애매함)
    ;      · 이름이 정확히 '대기' 또는 '후처리'인 글자 요소(50020)이면서 화면 안인 것만 셈 ('콜대기' 단추처럼 이름에 '대기'가 든 요소는 제외)
    ;      · 둘 중 하나만 보일 때만 그 값 (둘 다 보이면 상태 목록 등 다른 글자가 섞인 것일 수 있어 "" - 애매하면 판정하지 않음)
    ;      · 같은 스캔에 소프트폰 표지(이름에 '업무예약' 또는 '콜대기')가 있을 때만 그 값 (검토 지적 2026-10-22)
    ;        -> 소프트폰 창에 다른 탭(세일즈포스 등)이 앞에 있으면 그 페이지의 '후처리' 글자를 소프트폰 상태로 보지 않음 (크롬은 앞 탭만 읽힘)
    ;      · 센 개수는 softStatusCnt에 남김 (감시 로그용 - 고정 낱말 개수뿐이라 고객 정보 없음)
    static IsSoftphoneInCall(softHwnd, &status := "") {
        status := ""
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "통화확인") {   ; 스캔 종류 태그 (개선사항 5번 ③ - 통화 감시 타이머·F1 재확인 등)
            this.softStatusCnt := (this.lastLen == 0) ? "이름 있는 요소 없음" : "스캔 실패"
            return (this.lastLen == 0) ? 0 : -1   ; 정상 스캔인데 이름 있는 요소가 없으면 '아님', 스캔 자체 실패면 판정 불가
        }

        inCall := 0, waitN := 0, afterN := 0, softMark := false
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := this.GetName(el)
            if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
                inCall := 1
                ObjRelease(el)
                break
            }
            if (!softMark && (InStr(name, "업무예약") || InStr(name, "콜대기")))
                softMark := true
            if (StrLen(name) <= 10) {   ; 상태 글자 후보만 정리해 비교 (긴 이름은 건너뜀 - 스캔 시간 그대로)
                st := Trim(StrReplace(name, Chr(0xA0), " "), " `t`r`n")
                if ((st == "대기" || st == "후처리") && this.GetControlType(el) == 50020 && !this.GetIsOffscreen(el))
                    (st == "대기") ? waitN++ : afterN++
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        this.softStatusCnt := "대기 " waitN "개 / 후처리 " afterN "개 / 소프트폰 표지 " (softMark ? "있음" : "없음")
        if (!inCall && softMark)
            status := (waitN && !afterN) ? "대기" : (afterN && !waitN) ? "후처리" : ""
        return inCall
    }

    ; 3) 소프트폰 '업무예약' 체크상태 확인 후 ON 전환 + '콜대기' 실행
    ;    - 창 활성화(ActivateWin), 마우스 클릭(Click/ControlClick)을 일절 하지 않고 100% 순수 UIA 패턴(Toggle/Invoke)으로만 백그라운드 제어
    ;    - 같은 스캔에서 통화중 여부도 판정 (IsSoftphoneInCall과 같은 기준) -> 통화중이면 업무예약/콜대기를 건드리지 않고 2 반환
    ;      (통화중 표시는 요소 종류가 정해져 있지 않으므로 '이름 있는 요소' 조건으로 받음)
    static SoftphoneReserveAndCallWait(softHwnd) {
        this.lastReserveOk := true            ; 업무예약 체크 확인 결과 (아래 (1)에서 확인하지 못하면 false)
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "소프트폰")   ; 스캔 종류 태그 (개선사항 5번 ③)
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
        ;     - 체크 상태를 읽을 수 없으면(-1) 0.2초 뒤 한 번 더 읽고, 그래도 모르면 누르지 않음 (이미 체크된 것을 해제할 수 있음)
        ;     - 반영 확인은 넉넉하게 1.5초 (평소에는 바로 반영되어 즉시 통과) -> 그래도 미반영일 때만 라벨로 1회
        ;     - 라벨을 누른 뒤에는 마지막 값으로 확정 (첫 체크가 늦게 반영되고 라벨이 다시 해제한 경우를 '확인됨'으로 보지 않도록)
        ;     - 결과는 lastReserveOk (false면 호출부가 '업무예약 체크 확인 안 됨' 안내)
        if (reserveChkEl) {
            tState := this.GetToggleState(reserveChkEl)
            if (tState == -1) {
                Sleep(200)
                tState := this.GetToggleState(reserveChkEl)
            }
            if (tState == 0) {
                if !this.Toggle(reserveChkEl)
                    this.Invoke(reserveChkEl)
                t0 := A_TickCount
                while ((st := this.GetToggleState(reserveChkEl)) != 1 && (A_TickCount - t0) < 1500)
                    Sleep(100)
                ; 미반영(0)이 확실할 때만 라벨로 1회 (-1 = 판정 불가면 누르지 않음: 이미 반영된 체크를 라벨이 다시 해제할 수 있음 -> 안내만)
                if (st == 0 && reserveTxtEl) {
                    Log("SOFT 업무예약 체크 반영 확인 안 됨 (1.5초) -> 라벨로 1회 재시도")
                    this.Invoke(reserveTxtEl)
                    Sleep(300)
                    t0 := A_TickCount
                    while ((st := this.GetToggleState(reserveChkEl)) != 1 && (A_TickCount - t0) < 1000)
                        Sleep(100)
                    Sleep(200)
                    st := this.GetToggleState(reserveChkEl)
                }
                this.lastReserveOk := (st == 1)
                if (st != 1)
                    Log("SOFT 업무예약 체크 최종 확인 안 됨 (상태 " st ")" (st == -1 ? " - 판정 불가라 라벨 누르지 않음" : ""))
            } else if (tState != 1) {
                ; -1(판정 불가)·2(혼합 상태) 등 1이 아닌 값 -> 누르지 않고 안내 (모르면 누르지 않음)
                this.lastReserveOk := false
                Log("SOFT 업무예약 체크 상태 " tState " -> 누르지 않음")
            }
            ObjRelease(reserveChkEl)
        } else if (reserveTxtEl) {
            ; 체크박스 요소 없이 라벨만 보이는 화면: 기존처럼 라벨 1회 (상태는 확인할 수 없으므로 확인 안내)
            this.Invoke(reserveTxtEl)
            Sleep(80)
            this.lastReserveOk := false
            Log("SOFT 업무예약 체크박스 없음 -> 라벨만 실행 (상태 확인 불가)")
        } else {
            ; 업무예약 체크박스·라벨 모두 못 찾음 -> 콜대기만 실행하고 '업무예약 확인 안 됨' 안내
            this.lastReserveOk := false
            Log("SOFT 업무예약 요소 미발견 (콜대기만 실행)")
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
        ; arsSeen: 'ARS 구분' 항목은 있는데 값이 원래 비어 있음 - 화면에 보이는 항목 기준 (인입번호를 화면 밖에서 가져온 경우에만 화면 밖 항목도 인정)
        ;          (값이 아직 안 그려진 것과 구분 - F1이 ARS 구분을 기다리지 않도록)
        res := { phone: "", name: "", ars: "", arsSeen: false, phoneFromOff: false, verified: false, verifiedOffOnly: false, arsNameY: false }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondNameNotEmpty(), "F1정보")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return res

        ; 화면에 보이는 요소 우선 (콘솔에 남아 있는 이전 고객 워크스페이스의 숨은 요소는 보이는 후보가 없을 때만 사용)
        fallbackName := ""
        off := { phone: "", name: "", ars: "", arsSeen: false, verified: false }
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
                ;     (값 글자에서 콜론 제외 - 값이 비어 있는 " ARS 구분 : "에서 ':'를 ARS 구분으로 읽던 문제 방지)
                if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*([^\s\r\n:：]+)", &mA)) {
                    if !this.GetIsOffscreen(el)
                        res.ars := Trim(mA[1])
                    else if (off.ars == "")
                        off.ars := Trim(mA[1])
                } else if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*$")) {
                    ; 'ARS 구분' 항목은 있는데 값이 비어 있음 (원래 빈 고객) - 화면 밖 항목은 인입번호도 화면 밖에서 가져온 경우에만 아래에서 합침 (off.ars와 같은 기준)
                    if !this.GetIsOffscreen(el)
                        res.arsSeen := true
                    else
                        off.arsSeen := true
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
                if (res.phone != "" && (res.ars != "" || res.arsSeen) && res.name != "" && res.verified) {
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
        if (res.ars == "" && !res.arsSeen && phoneFromOff)
            res.arsSeen := off.arsSeen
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

    ; 4-1) F1 마무리: 2번 탭(CSMS) 화면에서 하단 '고객 통합 관리' 탭 + 전화번호 입력칸 + '조회' 단추 찾기 (화면에 보이는 것만)
    ;      - 하단 탭: 이름 '고객 통합 관리' 탭(50019, MUI 탭) - 여럿이면 가장 아래 것 / 선택 상태(1 선택 / 0 아님 / -1 판정 불가)도 읽음
    ;        (업무 PC 실측 2026-10-21: -1,1000 127x32 화면 맨 아래, 선택=1 + aria selected=true)
    ;      - 입력칸: 이름 '입력하세요.' 편집칸(50004, MUI 입력칸) / 단추: 이름 '조회'(50000)
    ;      - 입력칸·단추 짝: 같은 줄(세로 중심 차 12px x 웹 배율 이내) + 입력칸이 단추 왼쪽
    ;        (업무 PC 실측 2026-10-21: 입력칸 1346,224 110x18 / 조회 1822,217 56x32 -> 중심 거리 449px)
    ;        짝이 여럿이면 실측 거리(449px x 웹 배율)에 가장 가까운 짝
    ;      - [연락처 종류 콤보] 2026-10-22 사용자 요청 - 전화번호 입력칸 왼쪽 드롭다운 (값 '계약자연락처' / '실사용자연락처')
    ;        (업무 PC uia_test F10 실측 2026-10-22: 콤보 상자 50003, 이름 없음, 클래스 'MuiAutocomplete-input …', 값 '계약자연락처',
    ;         화면 1199,219 99x28 = 입력칸(1346,224) 바로 왼쪽 같은 줄 / 펼침·값 패턴, 기본 동작 '확장' / 부모 MuiAutocomplete-root 140x32)
    ;        · 콤보: 클래스에 'MuiAutocomplete-input'이 든 콤보 상자 중 고른 입력칸과 같은 줄 + 입력칸 왼쪽, 입력칸에 가장 가까운 것
    ;        · 열기 단추: 이름이 'Open'·'열기'이거나 클래스에 'MuiAutocomplete-popupIndicator'가 든 단추 중
    ;          콤보와 같은 줄 + 콤보 칸 오른쪽 ~ 입력칸 왼쪽 사이 (MUI 콤보의 ▼, 못 찾으면 0)
    ;          (업무 PC uia_test F10 실측 2026-10-22: 단추 50000 이름 'Open', Invoke 있음, 20x21, 중심 약 1311,233
    ;           클래스 'MuiButtonBase-root MuiIconButton-root MuiIconButto…'(뒤는 잘려 확인 못 함) / 그 안의 ▼ 그림(50006 MuiSvgIcon-root)은 누를 동작 없음
    ;           -> 그림이 아니라 단추 자체를 찾아 누름 / 목록이 열리면 이름이 'Close'로 바뀌므로 'Close'는 넣지 않음(누르면 닫힘))
    ;      - 반환: { tab, tabSel, input, button, count(짝 개수), dx(중심 거리), combo, comboVal(콤보 값), comboN(콤보 후보 수), opener(열기 단추) }
    ;        - 못 찾은 항목은 0 (comboVal은 "") (값·이름 외 개인정보 없음 - 콤보 값은 고정 낱말)
    ;        - 콤보 값(캐시 안 되는 왕복 호출)은 고른 콤보 1개만 읽음 (검토 지적 2026-10-22 - 화면의 다른 MUI 콤보까지 매 스캔 읽지 않도록)
    static ScanCsmsPhoneSearch(chromeHwnd) {
        res := { tab: 0, tabSel: -1, input: 0, button: 0, count: 0, dx: 0, combo: 0, comboVal: "", comboN: 0, opener: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50000, 50019, 50003), "CSMS")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return res
        inputs := [], buttons := [], tabEl := 0, combos := [], openers := []
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            keep := false
            ct := this.GetControlType(el)
            if (ct == 50004 || ct == 50000 || ct == 50019 || ct == 50003) {
                name := Trim(this.GetName(el))
                if ((ct == 50004 && name == "입력하세요.") || (ct == 50000 && name == "조회") || (ct == 50019 && name == "고객 통합 관리")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)) {
                        if (ct == 50004)
                            inputs.Push(rc)
                        else if (ct == 50000)
                            buttons.Push(rc)
                        else if (!res.tab || rc.cy > res.tab.cy) {   ; 하단 탭 = 가장 아래 것 (선택 상태는 고른 탭만 아래에서 읽음)
                            if (tabEl)
                                ObjRelease(tabEl)
                            res.tab := rc, tabEl := el, keep := true
                        }
                    }
                } else if ((ct == 50003 && InStr(this.GetClassName(el), "MuiAutocomplete-input"))
                        || (ct == 50000 && (name == "Open" || name == "열기"
                            || (InStr(cls0 := this.GetClassName(el), "MuiAutocomplete-popupIndicator") && !InStr(cls0, "popupIndicatorOpen") && name != "Close" && name != "닫기")))) {   ; 연락처 종류 콤보·열기 단추 후보 (목록이 열린 상태의 ▼('Close' / popupIndicatorOpen)는 누르면 닫히므로 뺌 - 검토 지적)
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)) {
                        if (ct == 50003)
                            combos.Push(rc)   ; 값은 아래에서 고른 콤보만 읽음
                        else
                            openers.Push(rc)
                    }
                }
            }
            if (!keep)
                ObjRelease(el)
        }
        if (tabEl) {
            res.tabSel := this.GetSelectedState(tabEl)
            ObjRelease(tabEl)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        s := this.ScaleOf(chromeHwnd)
        bestScore := 0
        for b in buttons {
            for e in inputs {
                if (Abs(e.cy - b.cy) > Round(12 * s) || e.x + e.w > b.x + 2)
                    continue
                res.count++
                score := Abs((b.cx - e.cx) - Round(449 * s))
                if (!res.input || score < bestScore)
                    res.input := e, res.button := b, bestScore := score
            }
        }
        if (res.input) {
            res.dx := res.button.cx - res.input.cx
            ; 연락처 종류 콤보: 고른 입력칸과 같은 줄 + 입력칸 왼쪽(콤보 오른쪽 끝 <= 입력칸 왼쪽 + 2) 중 오른쪽 끝이 입력칸에 가장 가까운 것
            for c in combos {
                if (Abs(c.cy - res.input.cy) > Round(12 * s) || c.x + c.w > res.input.x + 2)
                    continue
                res.comboN++
                if (!res.combo || c.x + c.w > res.combo.x + res.combo.w)
                    res.combo := c
            }
            if (res.combo) {
                res.comboVal := Trim(this.GetValue(res.combo.ref.p))   ; 요소 참조(ElRef)가 잡고 있어 목록을 해제한 뒤에도 읽힘
                for o in openers   ; 콤보 칸 오른쪽 ~ 입력칸 왼쪽 사이, 같은 줄 - 여럿이면 콤보에 가장 가까운 것
                    if (Abs(o.cy - res.combo.cy) <= Round(12 * s) && o.cx >= res.combo.x + res.combo.w - 2 && o.cx < res.input.x
                        && (!res.opener || o.cx < res.opener.cx))
                        res.opener := o
            }
        }
        return res
    }

    ; 4-2) F1 마무리: CSMS 연락처 종류 목록(콤보를 펼친 목록)에서 이름이 정확히 want인 항목 찾기 (2026-10-22 사용자 요청)
    ;      - 항목: 목록 항목(50007 - MUI 목록 옵션 role=option) / 화면 안 / 콤보(combo) 좌우 60px(x 배율) 안에 걸치고 세로 400px(x 배율) 이내
    ;        (목록은 콤보를 감싼 칸(MuiInputBase-root, 140px - 콤보 칸 99px보다 넓음) 폭으로 바로 아래(공간이 없으면 위)에 뜸
    ;         - 화면의 다른 목록에 같은 낱말이 있어도 섞이지 않도록)
    ;        (업무 PC uia_test F10 실측 2026-10-22: 항목 50007 이름 '계약자연락처', 클래스 'MuiButtonBase-root MuiMenuItem-root … MuiAutocomplete-option',
    ;         화면 1191,250 126x32 (콤보 1199,219 99x28 바로 아래 - 세로 중심 차 33px), Invoke·SelectionItem 있음 -> v6는 Invoke로 누름
    ;         / 부모 목록 MuiAutocomplete-listbox 136x64 = 항목 2개)
    ;      - 드롭다운 항목만: 클래스에 'MuiAutocomplete-option'이 든 것 (6.1.1 검토 지적 - CSMS 화면의 다른 목록 줄도 50007이라 섞이지 않게)
    ;      - 반환: { opt: 항목 영역(1개일 때만, 아니면 0), n: 조건에 맞는 항목 수,
    ;                any: 콤보 근처(같은 위치 조건)에 보이는 드롭다운 항목 수 (0 = 목록이 닫힘 - 이름과 상관없이 셈),
    ;                hi: opt가 강조돼 있는지, hiY: 강조된 항목의 세로 중심 (-1 = 강조 없음) }
    ;        (강조 = 클래스에 'Mui-focused' - MUI가 키보드·마우스로 고른 항목에 붙임, 업무 PC F10 실측 2026-10-22
    ;         / 키보드로 고르기(CsmsKeyPick)에서 Enter 전에 확인 - 2026-10-22 6.1.1)
    static ScanCsmsListOption(chromeHwnd, want, combo) {
        res := { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50007), "CSMS목록")
            return res
        s := this.ScaleOf(chromeHwnd)
        found := 0, foundHi := false
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            rc := this.GetRect(el)
            cls := ""
            if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el)
                && rc.x < combo.x + combo.w + Round(60 * s) && rc.x + rc.w > combo.x - Round(60 * s)
                && Abs(rc.cy - combo.cy) <= Round(400 * s)
                && InStr(cls := this.GetClassName(el), "MuiAutocomplete-option")) {   ; 드롭다운 항목만 (근처의 다른 목록 줄(50007)은 세지 않음 - 검토 지적 2026-10-22)
                res.any++
                hi := InStr(cls, "Mui-focused") ? true : false              ; 클래스는 캐시 값 (같은 스캔에서 읽음)
                if (hi)
                    res.hiY := rc.cy
                if (Trim(StrReplace(this.GetName(el), Chr(0xA0), " ")) == want)
                    res.n++, found := rc, foundHi := hi
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        if (res.n == 1)
            res.opt := found, res.hi := foundHi
        return res
    }

    ; 5) F2 진입: 연필 단추 확인 + 검색 도구 서랍 상태를 같은 스캔 1회로 판정 (두 판정 사이에 클릭·입력 없음)
    ;      반환: { pencil: 연필 결과(없으면 0), drawer: 서랍 결과(연필을 찾았을 때만) }
    ;      full = false(기본): 단추·입력칸·탭·대화상자만 읽음 -> '구독여부 편집' 단추 / 이미 편집 중인 계약번호 칸만 인정
    ;                          (오른쪽 상담 대화 목록 줄·글 수천 개를 빼서 가볍게 - 업무 PC 실측 ⑤ 요소 3083개 / 서랍 판정에 필요한 종류는 모두 포함)
    ;      full = true : 이름 있는 요소 전부 (줄 안 편집 단추·'구독계약번호 편집' 같은 보조 단추 포함 - 기존과 같은 판정)
    ;      (v5의 단독 연필 탐색 FindSubPencil은 쓰는 곳이 없어 v6에서 뺌)
    ;      pencilHidden: 연필을 못 찾았지만 '구독여부 편집' 단추·'구독계약번호' 칸이 기준 범위 밖(위로 스크롤됨·머리글 밑·화면 밖)에 있음
    ;                    -> 호출부가 그 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음 (2026-10-22 사용자 요청 - UIAHelper.ScrollToTopFor)
    static ScanF2Entry(chromeHwnd, minY, maxY, full := false) {
        res := { pencil: 0, drawer: 0, pencilHidden: false }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, full ? this.CondNameNotEmpty() : this.CondCT(50000, 50004, 50019, 50032), "F2시작")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return res
        hidden := false
        pt := this.PencilFromArray(arr, len, minY, maxY, &hidden)
        if (pt && (full || pt.source == "UIA_구독여부편집" || pt.source == "UIA_이미편집모드"))   ; 가벼운 읽기는 1순위 결과만 (보조 단추 우선순위는 full에서 기존대로)
            res.pencil := pt
        res.pencilHidden := (!res.pencil && hidden)
        if (res.pencil)
            res.drawer := this.DrawerFromArray(arr, len, this.Geo(chromeHwnd))
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }

    ; 연필 판정 (스캔 결과 배열에서) - 배열과 루트 해제는 호출부 담당
    ;  - 순서: '구독여부 편집' 단추 > 이미 편집 중(계약번호 칸) > '구독여부' 줄 안의 편집 단추 > '구독계약번호 편집' 단추
    ;    (업무 PC 실측: 구독여부 줄 50007 '구독여부Y구독여부 편집' 365x29 안 오른쪽 끝에 연필 17x17, 같은 줄 오른쪽에 '구독계약번호 편집' 17x17
    ;     -> 라이트닝은 어느 연필을 눌러도 레코드 전체가 편집 모드로 열리므로 화면에서 찾은 실제 단추만 누름)
    ;  - v5의 마지막 보조 경로('구독여부' 라벨 +326 추정 좌표)는 v6에서 뺌 -> 실제 단추를 못 찾으면 0 (호출부가 안내 후 중단)
    ;  - 이미 편집 중이면 x·y는 계약번호 칸 중심 (연필은 누르지 않음 - 호출부가 alreadyEditing으로 건너뜀)
    ;  - hidden: '구독여부 편집' 단추나 '구독계약번호' 칸이 있지만 기준 범위(minY~maxY) 밖 (화면 밖 요소도 실제 위치로 읽힘)
    static PencilFromArray(arr, len, minY, maxY, &hidden := false) {
        hidden     := false
        pencilPt   := 0
        editingPt  := 0
        btnPt      := 0   ; '구독계약번호 편집' 실제 단추
        rows := [], editBtns := []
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
                        pencilPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부편집", ref: rc.ref }
                        ObjRelease(el)
                        break
                    }
                    if (rc.w > 0)
                        hidden := true
                }
                ; 1-2순위: 이미 연필이 눌려 인라인 편집 모드가 열려 있는 상태 ([편집(50004)] "구독계약번호")
                if (!editingPt && ct == 50004 && name == "구독계약번호") {
                    rc := this.GetRect(el)
                    if (rc.w > 50 && rc.cy >= minY && rc.cy <= maxY) {
                        editingPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: true, contractEdit: rc, source: "UIA_이미편집모드", ref: rc.ref }
                    } else if (rc.w > 50)
                        hidden := true
                }
                ; 2순위 재료: [그룹(50007)] '구독여부'로 시작하고 '편집'으로 끝나는 한 줄 컨테이너 + 그 안의 '편집' 단추 (단추 이름이 달라진 경우 대비)
                if (ct == 50007 && RegExMatch(name, "^구독여부.*편집$")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.h <= 80 && rc.cy >= minY && rc.cy <= maxY)
                        rows.Push(rc)
                } else if (ct == 50000 && InStr(name, "편집")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.w <= 60 && rc.h <= 60)
                        editBtns.Push(rc)
                }
                ; 3순위: [단추] "구독계약번호 편집" 그 자체 (기존 -388 추정 대신 실제 단추 중심)
                if (!btnPt && ct == 50000 && name == "구독계약번호 편집") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY)
                        btnPt := { x: rc.cx, y: rc.cy, h: rc.h, alreadyEditing: false, contractEdit: 0, source: "UIA_계약번호편집", ref: rc.ref }
                }
            }
            ObjRelease(el)
        }
        if (pencilPt)
            return pencilPt
        if (editingPt)
            return editingPt
        for r in rows {
            for b in editBtns {
                if (b.cx >= r.x && b.cx <= r.x + r.w && b.cy >= r.y && b.cy <= r.y + r.h)
                    return { x: b.cx, y: b.cy, h: b.h, alreadyEditing: false, contractEdit: 0, source: "UIA_구독여부줄편집", ref: b.ref }
            }
        }
        return btnPt
    }

    ; 5-1) F2 2~3단계: '구독여부 편집' 클릭 후 열리는 인라인 편집 요소(구독여부 콤보단추 / 'Y' 옵션(50007) / 구독계약번호 입력칸(50004)) 스캔
    ;      wantExpand = true : 구독여부 콤보의 펼침 상태도 읽음 (subCombo.expanded: 1 펼침 / 0 접힘 / -1 판정 불가, 그 외에는 -1)
    ;                          (캐시되지 않는 크롬 왕복 호출이라 'Y' 옵션이 끝내 안 보일 때만 요청)
    ;      wantValue  = true : 구독계약번호 칸의 현재 값도 읽음 (contractEdit.value, F2 이어서 하기 - 같은 계약번호면 입력 생략 판정용)
    ;                          (요소 1개의 값만 읽음 / 편집 모드가 열린 직후·'Y' 선택 직후 스캔에서만 요청, 반복 대기 스캔에서는 읽지 않음)
    ;      hidden: 구독여부 콤보·구독계약번호 칸이 있는데 범위(minY~maxY) 밖 -> 호출부가 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음
    ;              (개발 PC 실제 세일즈포스 시험 2026-10-22: 연필을 누르자 편집 모드가 열리며 페이지가 크게 스크롤돼 칸이 화면 위 밖(y -13)에 있었음)
    ;      yOption: 화면에 보이는 'Y' 항목(50007) 중 구독여부 콤보에 가장 가까운 것 1개 (콤보 가까이에 있는지는 호출부가 가로 200px로 확인)
    ;               (6.1.2 - 예전에는 처음 만난 'Y' 하나만 봤음. 그때 원인으로 본 '화면의 다른 Y'는 틀렸지만(업무 PC 6.1.2 로그 2026-10-23 09:40)
    ;                가장 가까운 것을 고르는 편이 안전해 그대로 둠 / 진짜 원인은 아래 listY 설명)
    ;      listY = true : [6.2.0] 위치와 상관없이 '구독여부' 목록 안의 'Y'도 찾음 (yListOpt - 콤보가 펼쳐져 있을 때만, 아니면 0)
    ;                     (업무 PC 6.1.3 진단 로그 2026-10-23 10:30: 편집 모드를 연 직후 목록을 처음 열면 크롬이 약 5초 동안
    ;                      'Y' 위치를 화면 왼쪽 밖(창 기준 x -9275, 화면밖 1)으로 알려 줌 -> 화면 안 'Y'만 보던 F2가 3초 뒤 멈춤
    ;                      / 항목·이름은 처음부터 있고 화면에도 목록이 제대로 보임 / 다시 열면 처음부터 제자리)
    ;                     -> 업무 PC 6.2.0 로그 2026-10-23 11:44: 화면 밖 'Y'를 바로 눌러 값 'Y' 확인 (고쳐짐 - 6.1.3 진단 코드는 6.3.0에서 지움)
    ;                     -> 목록을 연 직후의 'Y' 대기 스캔에서만 요청 (목록을 열기 전 판정·이어서 하기 판정은 지금처럼 화면 안 'Y'만)
    ;                     / 비용: 화면밖·크기 0·범위 밖이라 뺀 'Y'마다 부모 확인 왕복 2~3회 (목록 안 'Y'를 하나 찾으면 그만 - 화면 안 'Y'가 있어도 함)
    ;                       + 목록 안 'Y'를 찾았는데 이 스캔에서 펼침을 안 읽었으면 콤보 펼침 읽기 1번 (왕복 약 3회)
    static ScanInlineSubFields(chromeHwnd, minY, maxY, wantExpand := false, wantValue := false, listY := false) {
        res := { isReady: false, subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false }
        rootEl := 0, arr := 0, len := 0
        ; 50032: 같은 스캔에서 '상담 결과 추천' 창이 떠 있는지도 확인 (recModalSeen - 1부 콤보·Y·계약번호 클릭 전 가림 확인용, 추가 스캔 없음)
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50007, 50004, 50000, 50003, 50032), "편집칸")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return res                     ; 스캔 실패: recModalSeen은 그대로 둠
        recSeen := false
        yCands := []                       ; 화면에 보이는 'Y' 항목 전부 (루프 뒤 콤보에 가장 가까운 것을 고름)

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50007) { ; ListItem / 옵션 ("Y" - slds-listbox__option) - 화면에 보이는 것 모두 후보
                name := Trim(this.GetName(el))
                if (name == "Y") {
                    rc := !this.GetIsOffscreen(el) ? this.GetRect(el) : 0
                    if (rc && rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
                        yCands.Push(rc)
                    else if (listY && !res.yListOpt && this.InSubList(el))   ; 화면밖·크기 0·범위 밖으로 잡힌 목록 안 'Y' (펼침은 루프 뒤 확인)
                        res.yListOpt := this.GetRect(el)
                }
            } else if (ct == 50004 && !res.contractEdit) { ; Edit ("구독계약번호" 입력칸) - 이름 정확히 일치하는 첫 번째 항목만
                name := Trim(this.GetName(el))
                if (name == "구독계약번호") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        if (wantValue)
                            rc.value := Trim(this.GetValue(el))   ; 현재 입력값 (값을 못 읽으면 "" -> 호출부는 '확인 안 됨'으로 보고 입력)
                        res.contractEdit := rc
                        res.isReady      := true
                    } else if (rc.w > 0 && rc.h > 0)
                        res.hidden := true                        ; 칸은 있는데 범위 밖 (편집 모드가 열리며 페이지가 스크롤됨)
                }
            } else if ((ct == 50000 || ct == 50003) && !res.subCombo) { ; Button / ComboBox ("구독여부" 드롭다운 단추)
                name := Trim(this.GetName(el))
                if (name == "구독여부") {
                    rc := this.GetRect(el)
                    if (rc.w > 40 && rc.h > 0 && !(rc.cy >= minY && rc.cy <= maxY))
                        res.hidden := true                        ; 콤보는 있는데 범위 밖
                    if (rc.w > 40 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        rc.value     := Trim(this.GetValue(el))   ; 현재 선택값 (예: "Y" / "--없음--")
                        ep := -1, ea := -1
                        rc.expanded  := wantExpand ? this.GetExpandState(el, &ep, &ea) : -1
                        rc.expP      := ep   ; 펼침 방식(패턴) 값 / ARIA 값 따로 (진단 로그용, 안 읽었으면 -1)
                        rc.expA      := ea
                        res.subCombo := rc
                        res.isReady  := true
                    }
                }
            } else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
                recSeen := true
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        this.recModalSeen := recSeen
        ; 'Y' 항목: 콤보에 가장 가까운 것 (콤보를 못 찾았으면 첫 번째 - 콤보 가까이에 있는지는 호출부가 가로 200px로 확인)
        if (res.yOption := this.NearestRect(yCands, res.subCombo))
            res.isReady := true
        ; [6.2.0] 목록 안 'Y'는 구독여부 콤보가 펼쳐져 있을 때만 (닫힌 목록에 남은 항목을 누르지 않도록 - 콤보를 못 찾았거나 판정 불가면 버림)
        ;  - 펼침 상태는 이 스캔에서 이미 읽었으면 그 값, 아니면 콤보 1개만 따로 읽음 (캐시되지 않는 왕복 - 목록 안 'Y'가 있을 때만)
        if (res.yListOpt) {
            sc := res.subCombo
            exp := !sc ? -1 : (sc.expanded == 1) ? 1 : this.GetExpandState(sc.ref.p)
            if (exp != 1)
                res.yListOpt := 0
        }
        return res
    }

    ; [6.2.0] 목록 항목이 그 이름의 목록 안 것인지: 바로 위 부모가 이름이 listName인 목록(50008)
    ;  (업무 PC uia_test F10 실측 2026-10-23: 'Y' 50007 -> 부모 50008 '구독여부' slds-listbox -> 50026 감싼 단추(slds-dropdown-trigger)
    ;   / 6.3.0 F3 처리결과: 개발 PC 실제 세일즈포스 시험 2026-10-23 - 항목 50007 -> 부모 50008 '처리결과')
    ;  - 부모는 스캔 캐시에 없으므로 종류·이름을 바로 읽음 (왕복 2~3회) / 어떤 오류도 밖으로 넘기지 않음 (못 읽으면 false)
    static InSubList(el, listName := "구독여부") {
        if !(w := this.Walker())
            return false
        p := 0
        try ComCall(3, w, "Ptr", el, "Ptr*", &p)                    ; IUIAutomationTreeWalker::GetParentElement
        if (!p)
            return false
        ok := false
        try ok := (this.GetControlType(p) == 50008 && Trim(this.GetName(p)) == listName)
        ObjRelease(p)
        return ok
    }

    ; 후보 영역 중 기준 영역(near)의 가운데에 가장 가까운 것 (가로·세로 거리 합) / near가 없으면 첫 번째 / 후보가 없으면 0
    ;  - 거리가 같으면 앞의 것 (화면 순서)
    static NearestRect(cands, near) {
        best := 0, bestD := 0
        for c in cands {
            d := near ? Abs(c.cx - near.cx) + Abs(c.cy - near.cy) : 0
            if (!best || d < bestD)
                best := c, bestD := d
        }
        return best
    }

    ; 5-2) [6.3.0 F3 처리결과] 상담 화면 '처리결과' 칸 읽기 (2026-10-23 사용자 요청 - F3가 발송업무 전에 '기타_기타'로 바꾸고 저장)
    ;  (개발 PC 실제 세일즈포스 시험 2026-10-23 - CLAUDE.md '처리결과': 연필·콤보(감싼 단추)·목록 항목 Invoke 모두 됨, [저장]은 시험에서 안 누름)
    ;  - row / rowValue: 보기 화면 필드 줄 50007 '처리결과<값>처리결과 편집'과 그 <값> (예: '응대중', '재통화' - 목록 값이라 로그에 남겨도 됨)
    ;  - pencil: 50000 '처리결과 편집' (누름 동작은 위치와 상관없음 - 화면 밖 연필은 아래 OnePick 규칙대로, 또는 고른 줄 영역 안에 든 1개면 받음)
    ;  - combo: 편집 모드의 50003(또는 50000) '처리결과' (너비 40 초과 - 구독여부 콤보와 같은 조건) + value + expanded(wantExpand일 때만, 아니면 -1)
    ;  - opt: optName이 있으면 그 이름의 목록 항목(50007) 중 부모가 '처리결과' 목록(50008)인 것 (위치와 상관없이 -
    ;         처음 열 때 약 0.3~0.6초 동안 화면 왼쪽 밖(x 약 -8900)으로 잡힘, 개발 PC 실측)
    ;  - save / cancel / pairs: 화면 안에서 나란한(세로 15px·가로 200px 안) [취소]·[저장] 짝 = 편집 아래 단추 (연필을 누르기 전에는 없음)
    ;         pairs = 그런 짝의 수 (2개 이상이면 어느 것이 편집 저장인지 애매) / save.enabled = 사용 가능 1 / 0 / -1 판정 불가
    ;         (화면 밖에도 [취소]·[저장] 짝이 하나 더 있고 위쪽 머리글 옆에도 [저장]이 있음 - 개발 PC 실측 -> 화면 안 짝만 봄)
    ;  - recModal: 같은 스캔에서 '상담 결과 추천' 창이 보임 (recModalSeen은 바꾸지 않음 - F3 흐름 안에서만 씀)
    ;  - ambiguous: 줄·연필·콤보 중 하나라도 후보가 여럿이라 어느 것인지 정할 수 없음 -> 호출부는 누르지 않음 (검토 지적 2026-10-23:
    ;    닫지 않은 이전 고객 워크스페이스의 처리결과 칸을 먼저 잡을 수 있음 - 실측 전이라 안전하게 '여럿이면 멈춤')
    ;    고르는 법(OnePick): 화면 안 후보가 1개면 그것 / 화면 안이 2개 이상이면 애매 / 화면 안이 없으면 화면 밖 후보가 1개일 때만 그것(스크롤로 밀린 칸)
    ;    단, 화면 밖 후보는 줄·연필·콤보 셋 다 화면 안 후보가 없을 때만 씀 (3차 점검 지적 2026-10-23: 종류마다 따로 고르면
    ;    '이 고객 보기 줄은 화면 안 + 다른 칸의 콤보는 화면 밖'처럼 서로 다른 칸이 섞여 그 콤보를 누를 수 있었음 -> 하나라도 화면 안에 있으면
    ;    화면 밖에만 있는 종류는 없는 것으로 봄 / 다른 고객 탭의 칸이 화면 밖 요소로 읽히는지는 업무 PC 실측 전)
    ;  - opt도 '처리결과' 목록 안 그 이름 항목이 정확히 1개일 때만 (2개 이상이면 0 - 고르지 않음, 같은 점검 지적)
    ;  - ok: 스캔 성공 여부 / 읽기만 함 (클릭·포커스·스크롤 없음)
    static ScanResultField(hwnd, optName := "", wantExpand := false) {
        res := { ok: false, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: "" }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(50007, 50000, 50003, 50032), "처리결과")
            return res
        res.ok := true
        saves := [], cancels := [], rows := [], pencils := [], combos := [], opts := []
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50032) {
                if (!res.recModal && this.IsRecommendDialog(el))
                    res.recModal := true
            } else {
                name := Trim(this.GetName(el))
                if (ct == 50007) {
                    if RegExMatch(name, "^처리결과(.*)처리결과 편집$", &m) {
                        rc := this.GetRect(el), rc.value := Trim(m[1]), rc.off := this.GetIsOffscreen(el)
                        rows.Push(rc)
                    } else if (optName != "" && name == optName && this.InSubList(el, "처리결과"))
                        opts.Push(this.GetRect(el))
                } else if (ct == 50000 && name == "처리결과 편집") {
                    rc := this.GetRect(el), rc.off := this.GetIsOffscreen(el)
                    pencils.Push(rc)
                } else if ((ct == 50000 || ct == 50003) && name == "처리결과") {   ; 단추·콤보만 (전체 스캔이어도 라벨 글자를 콤보로 잡지 않도록 - 검토 지적 2026-10-23)
                    rc := this.GetRect(el)
                    if (rc.w > 40 && rc.h > 0) {
                        rc.off      := this.GetIsOffscreen(el)
                        rc.value    := Trim(this.GetValue(el))
                        rc.expanded := wantExpand ? this.GetExpandState(el) : -1
                        combos.Push(rc)
                    }
                } else if (ct == 50000 && (name == "저장" || name == "취소") && !this.GetIsOffscreen(el)) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0) {
                        if (name == "저장") {
                            en := -1
                            try ComCall(28, el, "Int*", &en)   ; get_CurrentIsEnabled (1 사용 가능 / 0 사용 불가 / -1 판정 불가)
                            rc.enabled := en
                            saves.Push(rc)
                        } else
                            cancels.Push(rc)
                    }
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        for s in saves
            for c in cancels
                if (Abs(s.cy - c.cy) <= 15 && Abs(s.cx - c.cx) <= 200) {
                    res.pairs++
                    if (res.pairs == 1)
                        res.save := s, res.cancel := c
                }
        res.opt := (opts.Length == 1) ? opts[1] : 0
        res.optCount := opts.Length   ; 2 이상이면 호출부가 '못 찾음' 대신 '여럿이라 고르지 않음'으로 남김 (4차 점검 지적)
        anyOn := false   ; 줄·연필·콤보 중 화면 안 후보가 하나라도 있음 -> 화면 밖 후보는 쓰지 않음 (위 설명)
        for lst in [rows, pencils, combos]
            for c in lst
                if (!c.off)
                    anyOn := true
        amb := ""
        res.row    := this.OnePick(rows, "줄", &amb, !anyOn)
        res.pencil := this.OnePick(pencils, "연필", &amb, !anyOn)
        res.combo  := this.OnePick(combos, "콤보", &amb, !anyOn)
        ; 연필은 고른 줄 영역 안에 든 것이면 화면 밖이어도 받음 (같은 칸이라 섞일 걱정 없음 - 4차 점검 지적 2026-10-23:
        ;  칸이 화면 아래 가장자리에 걸려 줄은 일부 보이고 연필만 잘리면 위 규칙으로 연필을 버려 '칸 못 찾음'이 됐음)
        if (!res.pencil && res.row) {
            inRow := []
            for c in pencils
                if (c.off && c.cx >= res.row.x && c.cx <= res.row.x + res.row.w && c.cy >= res.row.y && c.cy <= res.row.y + res.row.h)
                    inRow.Push(c)
            if (inRow.Length == 1)
                res.pencil := inRow[1]
        }
        res.rowValue  := res.row ? res.row.value : ""
        res.ambiguous := amb
        return res
    }

    ; 후보 중 하나 고르기 (ScanResultField 설명) - 애매하면 0을 돌려주고 amb에 '무엇이 몇 개'를 덧붙임
    ;  - allowOff = false: 화면 밖 후보는 없는 것으로 봄 (다른 종류가 화면 안에 있을 때)
    static OnePick(list, what, &amb, allowOff := true) {
        on := []
        for c in list
            if (!c.off)
                on.Push(c)
        if (on.Length == 1)
            return on[1]
        if (on.Length > 1 || (allowOff && list.Length > 1)) {
            amb .= (amb != "" ? " / " : "") what " " (on.Length > 1 ? on.Length : list.Length) "개"
            return 0
        }
        return (allowOff && list.Length == 1) ? list[1] : 0
    }

    ; 6) F2 검색 도구 유틸리티 바 단추 및 서랍 내부 핵심 요소 일괄 스캔
    ;    (검색 도구 단추 / 제품검색 탭 / 증상검색 탭 / Search 입력창 / 초기화 / 저장 / 최소화)
    ;    - stateTab("prodTab"/"sympTab"): 탭 전환 확인용 -> 그 탭의 선택 상태와 Search 입력값만 추가로 읽음
    ;      (선택 상태·입력값은 캐시되지 않는 크롬 왕복 호출이라 실제로 쓰는 호출에서만 계산, 그 외에는 -1 / "")
    ;    - aiRgn({x1,x2,y1,y2}): 같은 스캔에서 이 영역 안의 'AI 추천' 단추도 함께 찾음 (res.aiBtn)
    static ScanSearchToolDrawer(chromeHwnd, stateTab := "", aiRgn := 0) {
        rootEl := 0, arr := 0, len := 0
        ; 스캔 종류 태그 (개선사항 5번 ③): 탭 전환 확인(stateTab)은 '서랍탭', 그 밖은 '서랍'
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50019, 50004, 50000, 50032), stateTab != "" ? "서랍탭" : "서랍")   ; 50032 = 서랍 창 영역 (단추 한정용)
            return this.DrawerFromArray(0, 0, 0)
        res := this.DrawerFromArray(arr, len, this.Geo(chromeHwnd), stateTab, aiRgn)
        ObjRelease(arr)
        ObjRelease(rootEl)
        return res
    }

    ; [서랍 판정 기준선] 업무 PC '창 상단 + topOff' -> '창 하단 - (업무 PC 창 높이 - topOff) x 웹 배율'
    ;  - 서랍은 화면 아래에 붙어 있고 높이가 웹 px로 고정 -> 창 높이·해상도·배율이 달라도 같은 요소에 같은 판정
    ;  - 기존 상단 기준(창 상단 + topOff x 배율)보다 엄격해지지 않게 둘 중 작은 값 사용
    ;    (업무 PC: 배율 1.0이고 창 높이가 ScreenRef.WinH 이상이면 기존 top+350/400/450/700과 같음, 짧은 창에서만 느슨해짐)
    ;  - 창 상단 + 140 x 배율(크롬 탭·주소줄·세일즈포스 머리글)보다 위는 항상 제외
    static BottomMinY(geo, topOff) => Max(geo.top + Round(140 * geo.s)
        , Min(geo.top + Round(topOff * geo.s), geo.bottom - Round((ScreenRef.WinH - topOff) * geo.s)))

    ; 서랍 판정 (스캔 결과 배열에서) - 배열과 루트 해제는 호출부 담당 / geo: 창 영역 + 웹 배율 (UIAHelper.Geo)
    static DrawerFromArray(arr, len, geo, stateTab := "", aiRgn := 0) {
        ; aiOutsidePos: 영역 밖 같은 이름 'AI 추천' 단추의 창 기준 가운데 "x,y" (최대 6개 - 개선사항 7번 ②, 건너뛸 때 로그용 / 같은 스캔에서 모음)
        res := { isOpen: false, isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, resetBtn: 0, saveBtn: 0, minBtn: 0, aiBtn: 0, aiOutside: 0, aiOutsidePos: [] }
        if (!arr)
            return res

        ; Y 하한은 창 하단·배율 기준으로 환산 (창이 위쪽 보조 모니터 등에 있어도, 창 높이가 달라도 동일하게 판정)
        tabMinY  := this.BottomMinY(geo, 350)   ; 제품검색/증상검색 탭  (업무 PC: 창 상단 + 350)
        inMinY   := this.BottomMinY(geo, 400)   ; 'Search' 입력칸       (업무 PC: 창 상단 + 400)
        btnMinY  := this.BottomMinY(geo, 450)   ; 최소화/저장/초기화    (업무 PC: 창 상단 + 450)
        utilMinY := this.BottomMinY(geo, 700)   ; 하단 '검색 도구' 단추 (업무 PC: 창 상단 + 700)
        mins := [], saves := [], resets := [], dlgs := [], searches := [], recSeen := false

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := Trim(this.GetName(el))
            if (name != "") {
                ct := this.GetControlType(el)
                if (ct == 50032) {
                    if (name == "검색 도구") {
                        rc := this.GetRect(el)   ; 검색 도구 서랍 창(role=dialog) 영역 - 아래에서 단추를 이 영역 안의 것으로 한정
                        if (rc.w > 0 && rc.h > 0)
                            dlgs.Push(rc)
                    } else if (this.IsRecommendDialog(el)) {
                        recSeen := true          ; '상담 결과 추천' 창이 서랍을 덮고 있음 (F2 클릭 전 가림 확인용)
                    }
                } else if (ct == 50019 && (name == "제품검색" || name == "증상검색")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > tabMinY) {
                        ; 탭 선택 상태 (탭 전환 완료 확인용, -1 = 판정 불가/미계산) - 확인 대상 탭만 계산
                        rc.selected := (stateTab == ((name == "제품검색") ? "prodTab" : "sympTab")) ? this.GetSelectedState(el) : -1
                        if (name == "제품검색")
                            res.prodTab := rc
                        else
                            res.sympTab := rc
                    }
                } else if (ct == 50004 && name == "Search") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > inMinY && !this.GetIsOffscreen(el)) {
                        ; 현재 입력되어 있는 검색어 (증상 검색의 같은 검색어 재검색 생략 판정용 + 검색 다시 실행(RerunDrawerSearch)에서
                        ;  Enter만 칠지 다시 입력할지 정하는 데 씀 - 제품·증상 모두 / 제품 첫 검색은 6.3.0부터 매번) - 탭 전환 확인 스캔에서만 계산
                        rc.value := (stateTab != "") ? Trim(this.GetValue(el)) : ""
                        searches.Push(rc)                  ; 서랍 창을 찾으면 그 안의 칸만 (아래에서 결정)
                    }
                } else if (ct == 50000) {
                    if (name == "검색 도구") {
                        rc := this.GetRect(el)
                        if (rc.w > 0 && rc.h > 0 && rc.y > utilMinY)
                            res.utilityBtn := rc
                    } else if (name == "최소화" || name == "저장" || name == "초기화") {
                        rc := this.GetRect(el)
                        if (rc.w > 0 && rc.h > 0 && rc.y > btnMinY)
                            (name == "최소화") ? mins.Push(rc) : (name == "저장") ? saves.Push(rc) : resets.Push(rc)
                    } else if (aiRgn && !res.aiBtn && InStr(name, "AI 추천")) {
                        rc := this.GetRect(el)   ; 상담 창 지정 영역 안의 첫 번째 'AI 추천' 단추만 (다른 패널의 같은 이름 단추 오클릭 방지)
                        if (rc.w > 0 && rc.h > 0 && rc.cy >= aiRgn.y1 && rc.cy <= aiRgn.y2 && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) {
                            ; 사용 가능 여부 (AI 추천 로딩 중 단추 상태 실측용 로그 - 1 사용 가능 / 0 사용 불가 / -1 판정 불가)
                            en := -1
                            try ComCall(28, el, "Int*", &en)   ; get_CurrentIsEnabled
                            rc.enabled := en
                            res.aiBtn := rc
                        } else {
                            res.aiOutside++                    ; 영역 밖 같은 이름 단추 수 (못 찾았을 때 원인 확인용 로그)
                            ; [위치 기록] 개선사항 7번 ② (2026-10-22 사용자 요청: 추천대로) - 그 단추의 창 기준 가운데 x·y도 같은 스캔에서 (새 스캔 없음, 최대 6개)
                            if (res.aiOutsidePos.Length < 6)
                                res.aiOutsidePos.Push((rc.cx - geo.left) "," (rc.cy - geo.top))
                        }
                    }
                }
            }
            ObjRelease(el)
        }

        ; 다른 유틸리티 패널(메모 등)의 '최소화/저장/초기화' 단추와 구분: 검색 도구 탭(제품검색/증상검색)과 가장 가까운 단추 선택
        ;  + [서랍 창 영역 한정] 탭이 들어 있는 '검색 도구' 서랍 창(50032)을 찾으면 그 영역 안의 단추만 인정
        ;    (업무 PC 실측: 서랍 창 840x480 안에 탭·Search·초기화·저장·최소화가 모두 있고, 편집 모드 '저장'과 상단 '저장'은 영역 밖
        ;     -> 상담 화면의 저장 단추를 서랍 저장으로 누르지 않음 / 서랍 창을 못 찾으면 기존처럼 탭과 가장 가까운 단추)
        anchor := res.prodTab ? res.prodTab : res.sympTab
        InRect(b, r) => (b.cx >= r.x - 2 && b.cx <= r.x + r.w + 2 && b.cy >= r.y - 2 && b.cy <= r.y + r.h + 2)
        dlg := 0
        if (anchor) {
            for r in dlgs {
                if InRect(anchor, r) {
                    dlg := r
                    break
                }
            }
        }
        Nearest(list) {
            best := 0, bestD := 0
            for b in list {
                if (dlg && !InRect(b, dlg))
                    continue
                d := anchor ? (Abs(b.cx - anchor.cx) + Abs(b.cy - anchor.cy)) : 0
                if (!best || !anchor || d < bestD)
                    best := b, bestD := d
            }
            return best
        }
        res.minBtn   := Nearest(mins)
        res.saveBtn  := Nearest(saves)
        res.resetBtn := Nearest(resets)
        ; 'Search' 입력칸: 서랍 창을 찾았으면 그 안의 칸만 (마지막 일치 항목 규칙은 기존과 같음 / 업무 PC 실측: Search (38,626)는 서랍 창 안)
        for sIn in searches
            if (!dlg || InRect(sIn, dlg))
                res.searchInput := sIn
        this.recModalSeen := recSeen

        res.isSearchOpen := (res.prodTab || res.sympTab) ? true : false   ; 검색 도구 서랍 자체가 열려 있음
        res.isOpen       := (res.isSearchOpen || res.minBtn) ? true : false
        return res
    }

    ; 6-1) 검색 도구 서랍 내 '콘솔 트리(50024)' 결과 목록(2열: 제품중 / 3열: 제품소·증상소) 1회 스캔 (Y 오름차순)
    ;      col: 2 = 중분류(X≈313), 3 = 소분류(X≈584)
    ;      selIdx: 선택 상태를 계산할 행 번호 (0 = 계산 안 함, 모든 행 selected = -1 / -1 = 모든 행 계산 - 6.3.0)
    ;              (선택 상태는 캐시되지 않는 크롬 왕복 호출이라 호출부가 실제로 쓰는 행만 계산)
    ;      lastScanOk: 이번 스캔 성공 여부 (조건에 맞는 트리 항목 0개 = 성공 + 빈 목록 / 스캔 자체 실패 = false)
    ;      열 X 범위는 웹 배율로 환산 (업무 PC = 1.0 -> +200~480 / +480~900 그대로)
    ;      [열 섞임 검사] 한 열 항목은 왼쪽 X가 같아야 함 -> 차이가 150 x 배율을 넘으면(크롬 확대 등으로 두 열이 한 범위에 들어옴)
    ;       목록을 비워 '못 찾음'으로 처리 (Y 정렬 뒤 다른 열 행을 고르는 오입력 방지, treeMixed = true)
    ;      [스크롤 검사] 화면 밖(스크롤로 가려짐)이거나 목록 위쪽 경계(minY) 밖인 행은 목록에서 빠지므로, 목록이 아래로 스크롤돼 있으면
    ;       행 번호가 '보이는 첫 행' 기준으로 밀려 n번째가 아닌 다른 행을 고르게 됨 (v6 리뷰에서 확인)
    ;       -> 첫 보이는 행 바로 위(행 간격의 1.5배 이내)에 같은 열(왼쪽 X ±2px)의 가려진 행이 있으면 스크롤된 목록으로 보고
    ;          목록을 비워 '못 찾음'으로 처리 (treeScrolled = true - 호출부 안내에 '목록을 맨 위로 올려 달라'를 덧붙임, 추정 선택은 하지 않음)
    ;      [판정 분리] 개선사항 3번 ① (2026-10-22 사용자 요청: 추천대로) - 스캔 1회(이 함수)와 배열에서 목록을 만드는 판정(TreeFromArray)을 나눔
    ;       (판정 내용·순서·상태 변화·로그는 예전 이 함수와 같음 - 순수 이동)
    ;      otherCol / otherList: 같은 스캔 배열에서 다른 열(예: 3열) 목록도 함께 만들어 돌려줌 (0 = 안 함, 기본)
    ;       - 그 열은 '마지막 스캔' 상태(lastScanOk/treeMixed/treeScrolled/recModalSeen)와 상태 변화 로그를 건드리지 않음 (updateState = false)
    ;         -> 2열 실패 안내(TreeMixedHint)에 3열 상태가 섞이지 않음 (개선사항 3번 검증 의견 4)
    ;       - 스캔 실패면 0 (정상 스캔인데 요소가 0개면 빈 목록) / 선택 상태는 계산하지 않음 (selected = -1)
    static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selIdx := 0, otherCol := 0, &otherList := 0) {
        s := this.ScaleOf(chromeHwnd)
        wasMixed := this.treeMixed
        this.treeMixed := false
        wasScrolled := this.treeScrolled
        this.treeScrolled := false
        this.treeClippedBelow := false   ; 아래쪽 잘림 표시도 스캔마다 새로 (검토 지적 #2 - TreeFromArray가 updateState일 때만 켬)
        otherList := 0
        rootEl := 0, arr := 0, len := 0
        ; 50032: 같은 스캔에서 '상담 결과 추천' 창(AI 추천 결과, 화면 전체 대화상자)이 서랍을 덮었는지도 확인 (recModalSeen)
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50024, 50032), "목록") {   ; 스캔 종류 태그 (개선사항 5번 ③)
            this.lastScanOk := (this.lastLen >= 0)   ; 조건에 맞는 항목 0개(빈 목록)는 정상 스캔
            if (this.lastScanOk)
                this.recModalSeen := false
            if (this.lastScanOk && otherCol)
                otherList := []                      ; 정상 스캔인데 요소 0개 -> 다른 열도 빈 목록 (스캔 실패만 0)
            return []
        }
        this.lastScanOk := true
        items := this.TreeFromArray(arr, len, col, drawerLeftX, minY, selIdx, s, true, wasMixed, wasScrolled)
        if (otherCol)   ; 같은 배열에서 다른 열 목록 (배열 해제 전 / '마지막 스캔' 상태는 위 col 기준 그대로)
            otherList := this.TreeFromArray(arr, len, otherCol, drawerLeftX, minY, 0, s, false)
        ObjRelease(arr)
        ObjRelease(rootEl)
        return items
    }

    ; 6-1-1) [서랍 목록 판정] 개선사항 3번 ① (2026-10-22 사용자 요청: 추천대로) - 스캔 결과 배열에서 한 열의 목록 만들기 (배열·루트 해제는 호출부 담당)
    ;      - 예전 ScanDrawerTreeColumn의 판정 부분을 그대로 옮김 (열 X 범위·Y 하한·화면 밖 제외·Y 정렬·열 섞임·스크롤 검사·대상 행 선택 상태)
    ;      - s: 웹 배율 (호출부가 스캔 전에 계산 - 예전과 같은 시점)
    ;      - updateState = true  : 예전과 똑같이 '마지막 스캔' 상태를 바꿈 (recModalSeen / treeMixed / treeScrolled + 상태가 바뀔 때만 남기는 로그)
    ;                              wasMixed·wasScrolled = 이번 스캔 전 상태 (호출부가 스캔 전에 읽고 false로 되돌린 값 - 같은 줄 반복 기록 방지용)
    ;                              (lastScanOk는 스캔 자체의 성공 여부라 호출부(ScanDrawerTreeColumn)가 정함)
    ;      - updateState = false : 같은 배열에서 다른 열 목록만 더 만들 때 (상태·로그를 건드리지 않음, '상담 결과 추천' 창 확인도 생략)
    ;                              -> 열 섞임·스크롤이면 예전처럼 빈 목록(행을 고르지 않음)만 돌려줌
    static TreeFromArray(arr, len, col, drawerLeftX, minY, selIdx, s, updateState := true, wasMixed := false, wasScrolled := false) {
        xMin := drawerLeftX + Round(((col == 2) ? 200 : 480) * s)
        xMax := drawerLeftX + Round(((col == 2) ? 480 : 900) * s)
        items := [], hidden := []
        recSeen := false
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50024) { ; TreeItem (콘솔 트리)
                rc := this.GetRect(el)
                if (rc.w > 30 && rc.h > 10 && rc.x >= xMin && rc.x < xMax) {
                    if (rc.y >= minY && !this.GetIsOffscreen(el)) {
                        rc.name     := Trim(this.GetName(el))
                        rc.selected := -1                  ; 1 = 이미 선택된 항목 / 0 = 선택 안 됨 / -1 = 판정 불가·미계산
                        rc.arrIdx   := A_Index - 1         ; 정렬 후 대상 행의 요소를 배열에서 다시 꺼내기 위한 위치
                        items.Push(rc)
                    } else {
                        hidden.Push(rc)                    ; 같은 열 범위의 가려진 행 (아래 스크롤 검사용 - 위치만)
                    }
                }
            } else if (updateState && ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {   ; 추천 창 확인은 상태를 바꾸는 쪽에서만
                recSeen := true
            }
            ObjRelease(el)
        }
        if (updateState)
            this.recModalSeen := recSeen
        this.SortByY(items)
        if (items.Length >= 2) {   ; [열 섞임 검사]
            lo := items[1].x, hi := items[1].x
            for it in items
                lo := Min(lo, it.x), hi := Max(hi, it.x)
            if (hi - lo > Round(150 * s)) {
                if (updateState) {
                    this.treeMixed := true
                    if (!wasMixed)     ; 상태가 바뀔 때만 기록 (대기 중 같은 줄이 반복해서 쌓이지 않도록)
                        Log("UIA  서랍 목록 " col "열 범위에 왼쪽 X가 다른 항목 섞임 (차이 " (hi - lo) "px, 배율 " s ") -> 선택 안 함")
                }
                items := []
            }
        }
        if (items.Length && hidden.Length) {   ; [스크롤 검사]
            top := items[1]
            pitch := Max(top.h, (items.Length >= 2) ? items[2].y - items[1].y : 0)   ; 행 간격 (행이 하나면 행 높이)
            for hr in hidden {
                d := top.y - hr.y
                if (Abs(hr.x - top.x) <= 2 && d > 0 && d <= pitch * 1.5 + 2) {
                    if (updateState) {
                        this.treeScrolled := true
                        if (!wasScrolled)  ; 상태가 바뀔 때만 기록
                            Log("UIA  서랍 목록 " col "열이 스크롤되어 위쪽 행이 가려짐 (첫 보이는 행 위 " d "px, 행 간격 " pitch "px) -> 선택 안 함")
                    }
                    items := []
                    break
                }
            }
        }
        ; [아래쪽 잘림 표시] 검토 지적 #2 (2026-10-22) - 읽기만 (목록·선택·로그는 그대로)
        ;  - 서랍 목록 아래쪽이 화면 밖으로 잘리면 그 행은 위 '화면 밖 제외'로 빠져 행 수가 '보이는 행'만큼 줄어듦 (위쪽 스크롤 검사는 첫 행 위만 봄)
        ;    -> 마지막 보이는 행보다 아래(y가 더 큼)에 같은 열(왼쪽 X ±2px - 스크롤 검사와 같은 기준)의 가려진 행이 있으면 treeClippedBelow = true
        ;  - 이 표시는 위치값 안내(ProductPosHint)를 내지 않는 데만 씀 (보이는 행 수로 'HK_설정.txt를 고치라'고 잘못 안내하지 않도록)
        ;  - 다른 열 목록(updateState = false)은 상태를 건드리지 않음 (예전과 같은 규칙)
        if (updateState && items.Length && hidden.Length) {
            last := items[items.Length]
            for hr in hidden {
                if (Abs(hr.x - items[1].x) <= 2 && hr.y > last.y) {
                    this.treeClippedBelow := true
                    break
                }
            }
        }
        ; 배열 해제 전에 선택 상태 판정: selIdx >= 1 = 대상 행 1개만 / -1 = 모든 행 ([6.3.0] '선택이 풀리면 새 목록' 판정용 - WaitDrawerTreeItem selBefore 설명,
        ;  서랍 목록은 몇 행뿐이라 행마다 왕복 몇 번이 더해지는 정도)
        for i, it in items {
            if (selIdx != -1 && i != selIdx)
                continue
            el := 0
            try ComCall(4, arr, "Int", it.arrIdx, "Ptr*", &el)
            if (el) {
                it.selected := this.GetSelectedState(el)
                ObjRelease(el)
            }
        }
        return items
    }

    ; 목록에서 '선택됨(1)'인 행 수 (selected를 계산한 행만 셈 - ScanDrawerTreeColumn selIdx -1로 받은 목록에 씀)
    static SelectedCount(items) {
        n := 0
        for it in items
            if (it.selected == 1)
                n++
        return n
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
    ;        - acceptUnchanged = true : 호출부가 '같은 결과가 다시 그려진 것'으로 판단한 경우 (6.3.0부터 true를 넘기는 호출부 없음 -
    ;                                   예전 '같은 제품(중)의 제품(소) 목록 기억' 인정을 뺌)
    ;        - keyword : 목록 행의 절반 이상이 검색어를 포함하는 경우 (같은 검색어 재검색으로 같은 목록이 다시 그려짐)
    ;        -> 이 두 경우는 한도의 절반(한도를 넉넉히 올리기 전 원래 한도)에서 인정 (원래 목록이 바뀌지 않는 경우까지 늦어지지 않도록)
    ;      대기는 시간(timeoutMs)과 횟수(3회)를 둘 다 채운 뒤에만 포기, 스캔 사이 휴식은 스캔 시간의 1/3(50~200ms)
    ;      반환 항목에는 listSig(그 시점 목록 서명)를 함께 기록 -> 다음 F2에서 증상 '같은 검색 결과 재사용' 판정 / 제품은 직전 다른 검색어 목록 거부(staleSig)에 사용
    ;      [갱신 판정 강화]
    ;        - staleSig : 직전 '다른 검색어'로 성공했던 목록 서명 -> 그 목록은 이번 결과로 채택하지 않음
    ;                     (탭 패널 교체·검색이 늦어 이전 고객 목록이 화면에 남은 경우 오선택 방지)
    ;        - 바뀐 목록이 검색어와 맞지 않으면(예: '제습/가습기' -> 제습기/가습기) 같은 목록이 2회 연속 보일 때만 채택
    ;          (목록을 그리는 중간 상태 배제 / 검색어가 행 이름에 들어 있거나 검색어가 없는 목록은 지금처럼 즉시 채택)
    ;      unchangedAtMs : '변경 없음' 인정 시점을 따로 줄 때 (0 = 한도의 절반) - 6.3.0부터 따로 주는 호출부 없음 (예전 제품(소) 0.6초 인정을 뺌)
    ;                      (목록이 다시 그려지는 중이면 인정 시점이 지나도 새 목록을 한도까지 기다림)
    ;      otherCol : [3열 기준 비교 기록] 개선사항 3번 ② (2026-10-22 사용자 요청: 추천대로 - 기록만) - 0 = 안 함 (기본)
    ;                 제품(중)(2열) 대기만 3을 넘김 -> 항목을 채택한 '그 스캔 배열'에서(배열 해제 전) 3열 목록도 만들어
    ;                 반환 항목에 otherSig(3열 목록 서명)·otherRows(3열 행 수)를 함께 기록 (3열은 '마지막 스캔' 상태를 건드리지 않음)
    ;                 -> F2 1부가 제품(중) 클릭 전 3열 기준 스캔(ScanTreeBaseline) 서명과 같은지 로그로만 비교 (스캔·클릭 횟수와 순서는 그대로)
    ;                 (증상 등 다른 열 대기는 넘기지 않음 / 매 대기 스캔마다 같은 배열을 한 번 더 훑는 비용만 듦 - 추가 화면 스캔 없음)
    ;      selBefore : [6.3.0] 검색·클릭 전 목록에서 '선택됨'이던 행 수 (0 = 안 씀, 기본) - 이전 선택을 참조하지 않고 화면 신호로 새 목록을 판단
    ;                  (사용자 확인 2026-10-23: 검색하면 제품(중) 목록만 새로 그려지며 선택이 풀리고, 제품(중)을 고르면 제품(소) 목록이 새로 그려지며 선택이 풀림)
    ;                  -> 1 이상이면: 목록이 그대로여도 선택된 행이 하나도 없게 되는 즉시 새 목록으로 인정 / 선택이 남아 있으면 한도까지 기다리고
    ;                     검색어 포함·호출부 인정(acceptUnchanged)으로는 인정하지 않음 (아직 옛 목록이므로) -> 한도를 넘기면 0
    ;                  / 매 스캔에서 모든 행의 선택 상태를 읽음 (ScanDrawerTreeColumn selIdx -1)
    static WaitDrawerTreeItem(chromeHwnd, col, targetIdx, drawerLeftX, minY, timeoutMs := 1500, prevSig := "", keyword := "", acceptUnchanged := false, staleSig := "", unchangedAtMs := 0, otherCol := 0, selBefore := 0) {
        global IsMacroRunning
        targetIdx := Max(1, targetIdx)
        startTick := A_TickCount
        unchangedMs := unchangedAtMs ? unchangedAtMs : timeoutMs // 2   ; '변경 없음' 인정 시점 (기본: 상향 전 원래 한도 - 제품(중)·증상 2.5초)
        items := []
        sig := ""
        candSig := ""                   ; 검색어와 맞지 않는 새 목록 서명 (다음 스캔에서 같으면 채택)
        otherItems := 0                 ; 같은 스캔의 다른 열 목록 (otherCol을 넘겼을 때만 / 아래 채택 때 서명으로 기록)
        ; 채택하는 항목에 같은 스캔의 다른 열 서명·행 수를 붙임 (otherCol이 없거나 그 스캔이 실패했으면 붙이지 않음)
        AddOther(it) {
            if (otherCol && IsObject(otherItems))
                it.otherSig := UIAHelper.TreeSignature(otherItems), it.otherRows := otherItems.Length
            return it
        }

        Loop {
            if (!IsMacroRunning)
                return 0
            scanTick := A_TickCount
            items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selBefore ? -1 : targetIdx, otherCol, &otherItems)   ; 반환할 대상 행만 선택 상태 계산 (selBefore면 모든 행)
            sig := this.TreeSignature(items)
            if (this.lastScanOk && items.Length >= targetIdx && (prevSig == "" || sig != prevSig) && (staleSig == "" || sig != staleSig)) {
                if (prevSig == "" || keyword == "" || this.KeywordHit(items, keyword) || sig == candSig) {
                    items[targetIdx].listSig := sig
                    return AddOther(items[targetIdx])
                }
                if (candSig == "")
                    Log("UIA  목록 갱신: 검색어와 맞지 않는 새 목록 -> 같은 목록인지 한 번 더 확인")
                candSig := sig
            } else {
                candSig := ""
            }

            elapsed := A_TickCount - startTick
            ; [6.3.0 선택이 풀리면 새 목록] 목록이 그대로여도 선택된 행이 하나도 없게 되면 새로 그려진 것 -> 바로 인정 (selBefore 설명)
            ;  - 3차 점검 지적 (2026-10-23): 세일즈포스가 '선택 지우기'를 먼저 하고 새 목록을 조금 뒤에 그리면 그 틈의 옛 목록을 고를 수 있음
            ;    (순서는 업무 PC 실측 전 / 사용자 선택: 지금처럼 바로 인정하고 실측 뒤 정함) -> 판정 불가(-1) 행 수를 로그에 남김 (실측 참고용)
            if (selBefore && this.lastScanOk && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
                && this.SelectedCount(items) == 0) {
                unk := 0
                for row in items
                    if (row.selected == -1)
                        unk++
                Log("UIA  " col "열 목록 그대로 + 선택 풀림 -> 새 목록으로 인정 (" elapsed "ms" (unk ? ", 선택 판정 불가 " unk "행" : "") ")")
                items[targetIdx].listSig := sig
                return AddOther(items[targetIdx])
            }
            ; 목록이 그대로여도 '같은 결과가 다시 그려진 것'으로 볼 수 있으면 원래 한도 시점에 아래 인정 판정으로 (selBefore면 쓰지 않음 - 위 신호만)
            if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
                && elapsed >= unchangedMs && (acceptUnchanged || this.KeywordHit(items, keyword)))
                break
            if (elapsed >= timeoutMs && A_Index >= 3)
                break
            Sleep(Max(50, Min(200, (A_TickCount - scanTick) // 3)))
        }

        ; 같은 검색어 재검색으로 똑같은 목록이 다시 그려진 경우 판정 (호출부 인정 또는 검색어 포함 행이 절반 이상)
        ;  - 직전 다른 검색어의 목록(staleSig)이 그대로 남은 경우는 인정하지 않음
        if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
            && (acceptUnchanged || this.KeywordHit(items, keyword))) {
            items[targetIdx].listSig := sig
            return AddOther(items[targetIdx])   ; items·otherItems 모두 마지막 대기 스캔(같은 배열) 결과
        }
        return 0
    }

    ; 목록 행의 절반 이상이 검색어를 포함하는지 (예: '청소기' -> 무선청소기/로봇청소기)
    ;  - 다른 검색어의 이전 목록은 대부분의 행이 이번 검색어를 포함하지 않으므로 거부됨 / 검색어가 없으면 false
    static KeywordHit(items, keyword) {
        if (keyword == "" || items.Length == 0)
            return false
        hit := 0
        for it in items {
            if InStr(it.name, keyword)
                hit++
        }
        return (hit * 2 >= items.Length)
    }

    ; 7-0) '상담 결과 추천' 모달 열림 여부만 판정 (편집칸만 받는 가벼운 스캔 - F2 시작 확인 / 배경 감시용)
    ;      판정 기준은 ScanRecommendModal의 isOpen과 동일 (ModalBodyOf: '상담 결과 추천' 대화상자 / '처리내용' 바로 아래 '유/무상' 라디오 그룹)
    ;      반환: 1 = 열림 / 0 = 열리지 않음 / -1 = 스캔 실패(판정 불가) -> 호출부는 == 1 로 비교
    static IsRecommendModalOpen(chromeHwnd) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50026, 50032), "추천창확인")   ; 스캔 종류 태그 (개선사항 5번 ③ - 열림 여부만 보는 가벼운 스캔, 감시 타이머 포함)
            return -1
        yMin := GetWinRect(chromeHwnd)[2] + 250
        bodies := [], groups := [], dialogs := []
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)   ; 필터가 꺼져도 종류를 다시 확인
            if (ct == 50004 || ct == 50026) {
                name := Trim(this.GetName(el))
                if ((ct == 50004) ? (name == "처리내용") : InStr(name, "유/무상")) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
                        (ct == 50004) ? bodies.Push(rc) : groups.Push(rc)
                }
            } else if (ct == 50032 && this.IsRecommendDialog(el)) {
                dialogs.Push(this.GetRect(el))
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs) ? 1 : 0
    }

    ; '상담 결과 추천' 대화상자(50032)인지 (화면 안, 크기 있음) - 업무 PC 실측: 추천 창 전체가 이 이름의 대화상자, 저장·닫기 하면 통째로 사라짐
    static IsRecommendDialog(el) {
        if (InStr(Trim(this.GetName(el)), "상담 결과 추천") != 1)
            return false
        rc := this.GetRect(el)
        return (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el))
    }

    ; [추천 창 '처리내용' 칸 고르기] 반환 0 = 추천 창 칸 없음(추천 창이 아님)
    ;  - '상담 결과 추천' 대화상자를 찾았으면 그 영역 안의 칸만 후보 (못 찾았으면 화면의 모든 '처리내용' 칸이 후보)
    ;  - 후보 중 바로 아래(세로 150 x 배율, 가로 300 x 배율 이내)에 '유/무상' 라디오 그룹이 있는 가장 가까운 칸
    ;  - 라디오 그룹이 없어도 대화상자를 찾았으면 대화상자 안 첫 칸 (화면 구조 순서상 추천 창 칸이 뒤쪽 상담 화면 칸보다 먼저 - 실측)
    ;  - 업무 PC 실측: 추천 창 '처리내용'(541x53) 3~4px 아래에 '유/무상' 라디오 그룹(50026)
    ;    / 뒤쪽 상담 화면(편집 모드)의 같은 이름 '처리내용' 칸(614x53)은 추천 창이 떠 있을 때도, 닫힌 직후에도 화면 안에 보일 수 있음
    ;      (그 화면의 유/무상은 드롭다운(50003)이라 라디오 그룹이 없음) -> 대화상자·라디오 둘 다 없으면 추천 창으로 보지 않음
    ;  - allowNoGroup = false: 클릭·붙여넣기 대상 고르기 (ScanRecommendModal) -> 라디오 그룹 바로 위 칸만 (대화상자 영역이 화면 전체라 '대화상자 안'만으로는 뒤쪽 칸과 구분 안 됨, ⑩)
    static ModalBodyOf(bodies, groups, chromeHwnd, dialogs := [], allowNoGroup := true) {
        s := this.ScaleOf(chromeHwnd)
        cands := []
        for b in bodies {
            inDlg := !dialogs.Length
            for d in dialogs {
                if (b.cx >= d.x && b.cx <= d.x + d.w && b.cy >= d.y && b.cy <= d.y + d.h) {
                    inDlg := true
                    break
                }
            }
            if (inDlg)
                cands.Push(b)
        }
        best := 0, bestD := 0
        for b in cands {
            for g in groups {
                dy := g.cy - b.cy
                if (dy <= 0 || dy > Round(150 * s) || Abs(g.cx - b.cx) > Round(300 * s))
                    continue
                d := dy + Abs(g.cx - b.cx)
                if (!best || d < bestD)
                    best := b, bestD := d
            }
        }
        if (!best && allowNoGroup && dialogs.Length && cands.Length)   ; 열림 판정용만 (클릭 대상 고르기에는 쓰지 않음)
            best := cands[1]
        return best
    }

    ; 7) '상담 결과 추천' 모달 내부 요소 일괄 스캔
    ;    (1~3번 체크박스 셀 divTableTRColForGeneralD-No / '유/무상' 라디오 그룹 & '무상' 라디오 단추·라벨 / '처리내용' slds-textarea)
    ;    - 배경 상담 화면에도 같은 이름의 요소가 있을 수 있으므로 '처리내용'과 가장 가까운 '유/무상' 그룹을 모달 그룹으로 보고,
    ;      '무상' 라디오/라벨은 그 그룹 영역 안에 있는 것만 인정
    static ScanRecommendModal(chromeHwnd) {
        res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, freeLabel: 0, bodyEdit: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50026, 50013, 50020, 50029, 50032), "추천창")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return res

        yMin := GetWinRect(chromeHwnd)[2] + 250   ; 창 상단 기준 상대값
        bodies := [], groups := [], radios := [], labels := [], dialogs := []
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            ct := this.GetControlType(el)
            if (ct == 50004) { ; Edit (처리내용 slds-textarea) - 뒤쪽 상담 화면의 같은 이름 칸과는 아래에서 구분
                name := Trim(this.GetName(el))
                if (name == "처리내용") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !this.GetIsOffscreen(el))
                        bodies.Push(rc)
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
                    if (rc.w > 0 && rc.h > 0) {
                        ; 기준선(창 상단+250) 위로 올라간 행도 버리지 않고 '가려짐'으로 표시 -> 행 번호(1~3) 유지, 고른 행이 가려졌으면 클릭 없이 안내
                        ;  (버리면 추천 창 안을 스크롤했을 때 번호가 한 칸씩 밀려 F1이 2번 행을 누름)
                        rc.off := (rc.y <= yMin) || this.GetIsOffscreen(el)   ; 화면 밖 판정은 캐시 값이라 추가 왕복 없음
                        res.rowCells.Push(rc)
                    }
                }
            } else if (ct == 50032 && this.IsRecommendDialog(el)) { ; '상담 결과 추천' 대화상자 (처리내용 칸 후보 한정용)
                dialogs.Push(this.GetRect(el))
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        ; '처리내용': 바로 아래 '유/무상' 라디오 그룹이 있는 칸만 추천 창 칸으로 인정 (없으면 추천 창 아님)
        res.bodyEdit := this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs, false)   ; 클릭 대상 = '유/무상' 라디오 그룹 바로 위 칸만
        res.isOpen   := res.bodyEdit ? true : false
        ; '유/무상' 그룹: '처리내용'과 (가로+세로) 거리가 가장 가까운 그룹 (처리내용 미발견 시 마지막 그룹)
        DistToBody(g) => Abs(g.cx - res.bodyEdit.cx) + Abs(g.cy - res.bodyEdit.cy)
        for g in groups {
            if (!res.radioGroup || !res.bodyEdit || DistToBody(g) < DistToBody(res.radioGroup))
                res.radioGroup := g
        }

        ; '무상' 라디오/라벨: 모달 그룹 영역 안의 첫 번째 항목 (그룹 미발견 시 첫 번째 항목)
        ;  - 경계 여유 3px: SLDS 숨김 라디오(2x1)는 그룹 위쪽 경계보다 1px 위에 놓임 (업무 PC 실측: 라디오 y 598 / 그룹 y 599)
        ;    -> 여유가 없으면 라디오를 못 찾아 '무상' 선택 재확인이 빠짐 (라벨 클릭은 그대로)
        gTol := Round(3 * this.ScaleOf(chromeHwnd))
        ;  - 그룹이 없으면 '무상'을 고르지 않음 (뒤쪽 상담 화면 유/무상 값 글자 '무상'을 누르지 않도록)
        InGroup(rc) => (res.radioGroup && rc.cx >= res.radioGroup.x - gTol && rc.cx <= res.radioGroup.x + res.radioGroup.w + gTol
                                       && rc.cy >= res.radioGroup.y - gTol && rc.cy <= res.radioGroup.y + res.radioGroup.h + gTol)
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
    ;    - wantTabState: '발송업무' 탭의 선택 상태도 읽음 (sendTab.selected: 1 / 0 / -1, 탭 재클릭 판단용 - 크롬 왕복이 늘어 필요할 때만)
    ;    - [탭 패널 한정] '발송업무' 탭 패널(50033)을 찾으면 제목·내용은 그 패널 안의 칸만 인정 (업무 PC 실측: 패널 777x433 안에 제목·내용)
    ;      + 화면 밖 칸은 제외 (상담 화면 편집 모드의 다른 '제목' 칸 등 - 화면 밖 좌표를 누르지 않도록)
    ;      패널을 못 찾으면 0 (호출부가 '발송업무' 탭을 눌러 다시 확인, 그래도 없으면 안내 후 중단 - 상담 화면의 같은 이름 칸을 덮어쓰지 않음)
    ;    - tabMinY: '발송업무' 탭만 따로 쓰는 위쪽 한계 (0 = minY) - 편집 모드에서 페이지가 올라가 탭이 머리글 바로 아래(창 기준 cy 191)에 있는 실측 대응
    ;    - recModal: 같은 스캔에서 '상담 결과 추천' 창(화면 전체 대화상자)이 보였는지 (F3 클릭 전 가림 확인용, 추가 스캔 없음)
    ;    - wantSend: F3 '보내기' 단계용 (F3PressSend) - 패널 안 [단추] "보내기"(sendBtn, 사용 가능 여부 enabled)와 '제목' 칸 값(titleEdit.text·hasText)도 읽음
    ;      (단추까지 받아 와 요소가 늘어나므로 그 단계에서만 / sendBtnCount: 패널 안 '보내기' 단추 수 - 정확히 1개일 때만 sendBtn)
    static ScanSendMessageTab(chromeHwnd, minY := 200, wantTabState := false, tabMinY := 0, wantSend := false) {
        res := { titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, drawerRc: 0, sendBtn: 0, sendBtnCount: 0 }
        rootEl := 0, arr := 0, len := 0
        cond := wantSend ? this.CondCT(50000, 50004, 50019, 50033, 50032) : this.CondCT(50004, 50019, 50033, 50032)
        ; 스캔 종류 태그 (개선사항 5번 ③): '보내기' 단계(단추까지 읽음)는 '보내기', 그 밖은 '발송'
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond, wantSend ? "보내기" : "발송")
            return res

        titles := [], bodies := [], panels := [], dlgs := [], dTabs := [], sendBtns := []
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
                    if (rc.w > 100 && rc.h > 0 && rc.cy >= minY && !this.GetIsOffscreen(el)) {
                        if (name == "내용")   ; 내용 칸이 처음부터 비어 있었는지 (F3 끝 '붙여넣기 확인'을 믿을 수 있는지 판정 - 값 자체는 쓰지 않음)
                            rc.hasText := (Trim(this.GetValue(el)) != "")
                        else if (wantSend)    ; '보내기' 전 제목 확인 / 보낸 뒤 칸이 비워졌는지 확인용
                            rc.text := this.GetValue(el), rc.hasText := (Trim(rc.text) != "")
                        (name == "제목") ? titles.Push(rc) : bodies.Push(rc)
                    }
                }
            } else if (ct == 50000) { ; Button (wantSend일 때만 받아 옴)
                if (Trim(this.GetName(el)) == "보내기") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0) {
                        en := -1
                        try ComCall(28, el, "Int*", &en)   ; get_CurrentIsEnabled (1 사용 가능 / 0 사용 불가 / -1 판정 불가)
                        rc.enabled := en
                        sendBtns.Push(rc)
                    }
                }
            } else if (ct == 50033) { ; TabPanel ('발송업무' 탭 내용 영역)
                if (Trim(this.GetName(el)) == "발송업무") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && !this.GetIsOffscreen(el))
                        panels.Push(rc)
                }
            } else if (ct == 50019) { ; TabItem
                name := Trim(this.GetName(el))
                if (name == "발송업무") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.cy >= (tabMinY ? tabMinY : minY)) {
                        if (wantTabState)
                            rc.selected := this.GetSelectedState(el)
                        res.sendTab := rc
                    }
                } else if ((name == "제품검색" || name == "증상검색") && !this.GetIsOffscreen(el)) {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0)
                        dTabs.Push(rc)          ; 열린 '검색 도구' 서랍의 탭 (서랍이 열려 있는지 판정용)
                }
            } else if (ct == 50032) {
                if (!res.recModal && this.IsRecommendDialog(el)) {
                    res.recModal := true      ; '상담 결과 추천' 창(웹 화면 전체 대화상자)이 발송업무 칸을 덮음
                } else if (Trim(this.GetName(el)) == "검색 도구") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0)
                        dlgs.Push(rc)           ; 검색 도구 서랍 창 영역 (탭이 들어 있으면 열린 서랍)
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        InPanel(rc, p) => (rc.cx >= p.x && rc.cx <= p.x + p.w && rc.cy >= p.y && rc.cy <= p.y + p.h)
        FirstIn(list) {
            for rc in list
                for p in panels
                    if InPanel(rc, p)
                        return rc
            return 0      ; '발송업무' 탭 패널 밖(또는 패널 미발견)의 같은 이름 칸은 쓰지 않음 -> 호출부가 탭 클릭 후 재확인, 없으면 안내 후 중단
        }
        res.titleEdit := FirstIn(titles)
        res.bodyEdit  := FirstIn(bodies)
        ; '보내기' 단추: '발송업무' 패널 안의 것만, 정확히 1개일 때만 (화면 밖이어도 요소에 바로 동작을 보내므로 위치는 따지지 않음)
        inBtns := []
        for rc in sendBtns
            for p in panels
                if InPanel(rc, p) {
                    inBtns.Push(rc)
                    break
                }
        res.sendBtnCount := inBtns.Length
        res.sendBtn := (inBtns.Length == 1) ? inBtns[1] : 0
        for d in dlgs                         ; 탭이 들어 있는 서랍 창 = 열린 '검색 도구' 서랍 영역 (F3 클릭 지점 가림 확인용)
            for t in dTabs
                if (t.cx >= d.x && t.cx <= d.x + d.w && t.cy >= d.y && t.cy <= d.y + d.h)
                    res.drawerRc := d
        return res
    }

    ; 8-1) F3: 스크롤 때문에 화면 밖(위·아래)에 있는 '발송업무'를 화면 안으로 (2026-10-22 사용자 요청 - 보통 페이지를 아래로 내린 채 F3를 누름)
    ;    - 크롬에 '이 요소가 보이도록 스크롤' 요청만 함 (UIA ScrollItemPattern.ScrollIntoView - 클릭·키 입력 없음, 안쪽 스크롤 영역도 크롬이 함께 움직임)
    ;      크롬은 요소가 이미 보이면 움직이지 않고, 안 보이면 화면 가운데로 옮김
    ;    - 대상 고르기 (minY·tabMinY는 ScanSendMessageTab과 같은 기준 - 그 아래에 보여야 '보임'):
    ;      · '발송업무' 탭 패널(50033 - 탭이 선택돼 있을 때만 있음)이 있으면 그 안의 '제목' 칸 -> 보이면 '내용' 칸 중 안 보이는 것
    ;        (칸 하나를 가운데로 옮기면 패널 높이(업무 PC 실측 433px) 안의 다른 칸도 함께 보임 / 패널 안 칸을 못 찾으면 패널 자체)
    ;        (패널 밖 같은 이름 칸 = 상담 화면 편집 모드의 다른 '제목' 칸 등은 대상이 아님 - 좌표는 화면 밖이어도 실제 위치로 읽힘)
    ;      · 패널이 없으면(탭 선택 안 됨) '발송업무' 탭이 안 보일 때 그 탭 -> 호출부가 기존처럼 탭을 누르고, 필요하면 다시 호출
    ;    - 반환: 스크롤을 요청한 대상 이름("제목 칸" / "내용 칸" / "패널" / "탭") / "" = 할 것 없음·못 찾음·요청 실패
    static ScrollSendIntoView(chromeHwnd, minY, tabMinY) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, this.CondCT(50004, 50019, 50033), "발송스크롤")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return ""
        panel := 0, tab := 0, titles := [], bodies := []   ; 각 항목 = { el, rc, off }
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            keep := false
            ct := this.GetControlType(el)
            name := (ct == 50004 || ct == 50019 || ct == 50033) ? Trim(this.GetName(el)) : ""
            if ((ct == 50033 && name == "발송업무" && !panel) || (ct == 50019 && name == "발송업무" && !tab)
                || (ct == 50004 && (name == "제목" || name == "내용"))) {
                rc := this.GetRect(el)
                if (rc.w > 0 && rc.h > 0 && (ct != 50004 || rc.w > 100)) {   ; 편집칸은 ScanSendMessageTab과 같은 너비 기준
                    item := { el: el, rc: rc, off: this.GetIsOffscreen(el) }, keep := true
                    if (ct == 50033)
                        panel := item
                    else if (ct == 50019)
                        tab := item
                    else
                        (name == "제목") ? titles.Push(item) : bodies.Push(item)
                }
            }
            if (!keep)
                ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

        Hidden(it, lim) => (it.off || it.rc.cy < lim)
        InPanel(it) => (it.rc.cx >= panel.rc.x && it.rc.cx <= panel.rc.x + panel.rc.w && it.rc.cy >= panel.rc.y && it.rc.cy <= panel.rc.y + panel.rc.h)
        FirstInPanel(list) {
            for it in list
                if InPanel(it)
                    return it
            return 0
        }
        target := 0, what := ""
        if (panel) {
            t := FirstInPanel(titles), b := FirstInPanel(bodies)
            if (t && Hidden(t, minY))
                target := t, what := "제목 칸"
            else if (b && Hidden(b, minY))
                target := b, what := "내용 칸"
            else if (!t || !b)
                target := panel, what := "패널"
        } else if (tab && Hidden(tab, tabMinY ? tabMinY : minY)) {
            target := tab, what := "탭"
        }
        if (target) {
            pat := 0
            try ComCall(16, target.el, "Int", 10017, "Ptr*", &pat)   ; UIA_ScrollItemPatternId = 10017
            if (!pat) {
                Log("UIA  발송업무 " what " 스크롤 요청 미지원 (ScrollItemPattern 없음)")
                what := ""
            } else {
                try {
                    ComCall(3, pat)                                    ; IUIAutomationScrollItemPattern::ScrollIntoView
                } catch {
                    Log("UIA  발송업무 " what " 스크롤 요청 실패")
                    what := ""
                }
                ObjRelease(pat)
            }
        }
        for it in [panel, tab]
            if (it)
                ObjRelease(it.el)
        for list in [titles, bodies]
            for it in list
                ObjRelease(it.el)
        return what
    }

    ; 8-2) F2: 대상 요소를 담은 스크롤 영역을 맨 위로 (2026-10-22 사용자 요청 - 페이지를 내린 채 F2를 눌러도 구독여부·AI 추천을 찾도록)
    ;    - F2의 위치 기준(연필 창 상단+190 ~ 하단-100 / AI 추천 영역 x 340~960·y 190~610)은 모두 페이지 '맨 위' 화면에서 실측한 값
    ;      -> 요소를 화면 가운데로 끌어오지 않고(가운데는 AI 추천 영역 아래일 수 있음) 실측 때와 같은 '맨 위'로 되돌린 뒤 기존 기준 그대로 다시 찾음
    ;    - 머리글 밑에 가려진 요소도 처리: 연필을 누르면 페이지가 122px 내려가 'AI 추천'이 머리글 밑(y 121)에 들어간 실측이 있는데,
    ;      크롬은 고정 머리글에 가려진 요소를 '보임'으로 봐서 ScrollIntoView(F3 방식)로는 움직이지 않음
    ;    - 방법: 대상의 조상 중 아래로 스크롤돼 있는 영역(UIA ScrollPattern)을 모두 맨 위로 (SetScrollPercent - 클릭·키 입력 없음)
    ;      스크롤 영역을 하나도 못 움직였으면(크롬이 노출하지 않음 등) 대상이 화면 밖일 때만 ScrollIntoView(화면 가운데로)로 대신함
    ;    - cond: 스캔 조건 필터 / matchFn(ct, name, rc) => 우선순위 (0 = 대상 아님, 작을수록 먼저 - 같으면 가장 위 요소)
    ;    - 반환: "맨 위로 n곳" / "가운데로" / "" (대상 없음·이미 맨 위·스크롤 못 함)
    ;    - tag: 스캔 종류 태그 (개선사항 5번 ③ - 호출부가 대상에 맞춰 '연필스크롤' / '편집칸스크롤' / 'AI추천스크롤'을 넘김)
    static ScrollToTopFor(chromeHwnd, cond, matchFn, tag := "스크롤") {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len, cond, tag)
            return ""
        best := 0, bestPri := 0, bestRc := 0
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            keep := false
            name := Trim(this.GetName(el))
            if (name != "") {
                ct := this.GetControlType(el)
                rc := this.GetRect(el)
                pri := (rc.w > 0 && rc.h > 0) ? matchFn(ct, name, rc) : 0
                if (pri && (!best || pri < bestPri || (pri == bestPri && rc.cy < bestRc.cy))) {
                    if (best)
                        ObjRelease(best)
                    best := el, bestPri := pri, bestRc := rc, keep := true
                }
            }
            if (!keep)
                ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        if (!best)
            return ""
        n := this.ScrollAncestorsTop(best)
        what := n ? "맨 위로 " n "곳" : ""
        if (!n && this.GetIsOffscreen(best)) {
            pat := 0
            try ComCall(16, best, "Int", 10017, "Ptr*", &pat)   ; UIA_ScrollItemPatternId = 10017
            if (pat) {
                try {
                    ComCall(3, pat)                                ; ScrollIntoView
                    what := "가운데로"
                }
                ObjRelease(pat)
            }
        }
        ObjRelease(best)
        return what
    }

    ; 부모 요소를 거슬러 올라가는 트리 탐색기 (처음 쓸 때 한 번 받음 / 못 받으면 0)
    static Walker() {
        if (!this.rawWalker && this.Init()) {
            w := 0
            try ComCall(16, this.uia, "Ptr*", &w)                   ; IUIAutomation::get_RawViewWalker
            this.rawWalker := w
        }
        return this.rawWalker
    }

    ; 9) 백그라운드 클릭 (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않고 누름 / SafeClick이 모든 클릭에 사용)
    ;    - 요소에 '누름'에 해당하는 UIA 동작을 보냄 -> 크롬이 그 요소에 클릭 동작(가상 클릭: focus·pointerdown·mousedown·mouseup·click)이나 포커스를 실행
    ;    - 기본은 찾아 둔 요소에 바로 (ClickElement - SafeClick의 target) / 좌표로 찾는 ClickAt은 숫자 좌표만 남은 예비 경로에서만
    ;
    ; 9-0) 좌표로 찾아 누르기 (SafeClick에 target이 없을 때만 - F2 2부의 1부 숫자 좌표 예비 경로: 서랍 최소화·저장 단추)
    ;    - 그 좌표의 요소를 바로 물음(ElementFromPoint) -> 그 좌표의 창이 대상 창이고, 크롬 요소이고, 그 요소 자체에 누를 동작이 있을 때만 누름
    ;      (소프트폰 등 다른 크롬 창이 그 좌표를 덮으면 프로그램 번호가 같아 pid로는 못 거르므로 그 좌표의 최상위 창(WindowFromPoint)도 확인)
    ;    - 그 밖이면 누르지 않고 실패 (부모로 올라가거나 '좌표를 담은 가장 작은 요소'를 찾지 않음 - 둘 다 다른 요소를 누른 업무 PC 실측·검토 지적:
    ;      크롬은 좌표 판정을 대략으로 해서 펼친 목록·덮개 창 아래 요소를 돌려줄 수 있고, 화면 검색은 추천 창 아래 상담 화면 요소까지 후보로 봄)
    ;    - 반환: 보낸 동작 이름 / "" = 못 함 / why: 못 했을 때 이유 (요소 종류 번호만, 이름·값 없음) / via: "좌표"
    static ClickAt(x, y, pid, hwnd, &why := "", &via := "") {
        why := "", via := "좌표"
        if !this.Init() {
            why := "화면 읽기(UIA) 초기화 실패"
            return ""
        }
        el := 0, ct0 := 0
        pt := (y << 32) | (x & 0xFFFFFFFF)
        wfp := DllCall("WindowFromPoint", "Int64", pt, "Ptr")
        if (hwnd && (!wfp || DllCall("GetAncestor", "Ptr", wfp, "UInt", 2, "Ptr") != hwnd)) {   ; GA_ROOT = 2
            why := "그 좌표를 다른 창이 덮고 있음 (좌표로만 찾는 예비 경로)"
            return ""
        }
        try ComCall(7, this.uia, "Int64", pt, "Ptr*", &el)         ; IUIAutomation::ElementFromPoint (POINT를 값으로)
        if (!el) {
            why := "그 좌표의 요소를 찾지 못함 (좌표로만 찾는 예비 경로)"
            return ""
        }
        epid := 0
        try ComCall(20, el, "Int*", &epid)                          ; get_CurrentProcessId
        if (pid && epid != pid) {
            ObjRelease(el)
            why := "그 좌표에 다른 프로그램 창이 있음 (화면 워터마크 등 투명 창 - 좌표로만 찾는 예비 경로)"
            return ""
        }
        try ComCall(21, el, "Int*", &ct0)
        how := this.ClickAction(el)
        ObjRelease(el)
        if (how == "")
            why := "그 좌표의 요소(종류 " ct0 ")에 누를 동작이 없음 (좌표로만 찾는 예비 경로)"
        return how
    }

    ; 9-1) 찾아 둔 요소에 바로 누름 동작 (SafeClick의 target = 스캔 결과 영역 rc.ref - 2026-10-22)
    ;    - 좌표로 다시 찾지 않음 (좌표 판정이 엉뚱한 요소를 고른 업무 PC 실측: 펼친 목록의 'Y' 옵션 대신 다른 요소를 눌러 값이 안 바뀜 /
    ;      추천 창의 체크·무상·처리내용 대신 다른 곳이 체크됨)
    ;    - 대상이 단추·입력칸·콤보·목록/트리 항목·탭·체크·라디오·링크(direct)면 그 요소 자체
    ;    - 그 밖(추천 행 체크박스 칸 50029·라벨 글자 50020·묶음 등)이면 실제 클릭이 닿는 안쪽 요소부터 (InnerTarget)
    ;      -> 없으면 대상 자체 (라벨 글자는 크롬 기본 동작이 '감싼 라벨 클릭' - 라디오가 선택됨)
    ;    - gone: 찾아 둔 요소가 화면에서 사라짐(다시 그려짐 - 종류를 읽지 못함) -> SafeClick이 같은 종류·같은 자리 요소를 한 번 다시 찾음
    ;    - 반환·why는 ClickAt과 같음 / via: "요소" / "요소 안쪽"
    static ClickElement(el, x, y, &why := "", &via := "", &gone := false) {
        static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
        why := "", via := "요소", gone := false
        if (!el || !this.Init()) {
            why := "찾아 둔 요소가 없음"
            return ""
        }
        ct := 0
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType (요소가 사라졌으면 실패 -> 0)
        if (!ct) {
            gone := true
            why := "찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)"
            return ""
        }
        ; [콤보] 세일즈포스 콤보 칸(slds-combobox__input, 50003)은 Invoke가 없고 기본 동작이 '확장'이라 크롬 155에서는 목록이 안 열림
        ;  -> 같은 크기로 감싼 바깥 요소(slds-dropdown-trigger, Invoke 있음 - 실제 클릭이 처리되는 곳)를 누름
        ;  (개발 PC 실제 세일즈포스 시험 2026-10-22: 콤보 칸에 Expand·기본 동작 -> 목록 안 열림 / 업무 PC는 기본 동작으로 열렸음 - 크롬 버전 차이로 봄)
        if (ct == 50003 && (trig := this.SameSizeInvokeParent(el))) {
            ok := false
            pat := 0
            try ComCall(16, trig, "Int", 10000, "Ptr*", &pat)
            if (pat) {
                try {
                    ComCall(3, pat)                                 ; Invoke
                    ok := true
                }
                ObjRelease(pat)
            }
            ObjRelease(trig)
            if (ok) {
                via := "요소(감싼 단추)"
                return "Invoke"
            }
        }
        if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
            how := this.ClickAction(inner)
            ObjRelease(inner)
            if (how != "") {
                via := "요소 안쪽"
                return how
            }
        }
        how := this.ClickAction(el)
        if (how == "")
            why := "찾아 둔 요소(종류 " ct ")에 누를 동작이 없음"
        return how
    }

    ; 9-2) 다시 그려져 사라진 요소 대신 같은 요소 다시 찾기 (SafeClick이 ClickElement의 gone일 때 1회)
    ;    - 같은 종류(rc.ref.ct)이고 영역이 ±2px 안에서 같은 요소가 화면에 딱 하나일 때만 그 영역(새 ref 포함)을 돌려줌 / 아니면 0
    ;      (좌표를 담은 아무 요소가 아니라 '같은 종류 + 같은 크기·위치'만 인정 - 다시 그려진 같은 칸·행·단추)
    ;    - 영역(x·y·w·h)이 있는 대상만 (연필 판정 결과처럼 중심 좌표만 담은 대상은 다시 찾지 않음 -> 멈춤 안내)
    static RefindSame(hwnd, target) {
        if (!hwnd || !IsObject(target) || !target.HasOwnProp("ref") || !target.ref.ct || !target.HasOwnProp("w") || !target.HasOwnProp("h"))
            return 0
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(hwnd, &rootEl, &arr, &len, this.CondCT(target.ref.ct), "다시찾기")   ; 스캔 종류 태그 (개선사항 5번 ③)
            return 0
        found := 0, n := 0
        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            rc := this.GetRect(el)
            if (Abs(rc.x - target.x) <= 2 && Abs(rc.y - target.y) <= 2 && Abs(rc.w - target.w) <= 2 && Abs(rc.h - target.h) <= 2
                && !this.GetIsOffscreen(el))
                n++, found := rc
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return (n == 1) ? found : 0
    }

    ; 같은 크기(±2px)로 감싼 바깥 요소 중 Invoke가 있는 것 (부모 2단계까지 / 못 찾으면 0 - 돌려준 요소는 호출부가 해제)
    ;  - 크기가 같은 바깥 요소만 인정 -> 같은 칸을 감싼 클릭 처리 요소만 (큰 영역·다른 기능의 조상은 아님)
    static SameSizeInvokeParent(el) {
        if !(w := this.Walker())
            return 0
        r0 := Buffer(16, 0)
        try ComCall(43, el, "Ptr", r0)                              ; get_CurrentBoundingRectangle
        cur := el
        ObjAddRef(cur)
        Loop 2 {
            p := 0
            try ComCall(3, w, "Ptr", cur, "Ptr*", &p)
            ObjRelease(cur), cur := p
            if (!cur)
                return 0
            r := Buffer(16, 0)
            try ComCall(43, cur, "Ptr", r)
            same := true
            Loop 4
                if (Abs(NumGet(r, (A_Index - 1) * 4, "Int") - NumGet(r0, (A_Index - 1) * 4, "Int")) > 2)
                    same := false
            if (!same)
                break
            pat := 0
            try ComCall(16, cur, "Int", 10000, "Ptr*", &pat)
            if (pat) {
                ObjRelease(pat)
                return cur
            }
        }
        if (cur)
            ObjRelease(cur)
        return 0
    }

    ; 대상 안쪽에서 실제 클릭이 닿을 요소 (못 찾으면 0 - 돌려준 요소는 호출부가 해제)
    ;  - 안쪽 체크박스·라디오가 딱 하나면 그것 (SLDS는 실제 input을 1x1로 숨겨 좌표로는 안 잡힘 - 칸을 누르면 그 체크가 바뀌는 것과 같은 결과)
    ;  - 아니면 안쪽 클릭 대상(9종) 중 그 좌표를 담은 가장 작은 것 (대상 안쪽만 보므로 덮개 창 아래 요소는 후보가 아님)
    static InnerTarget(el, x, y) {
        arr := 0
        try ComCall(6, el, "Int", 4, "Ptr", this.CondCT(50000, 50002, 50003, 50004, 50005, 50007, 50013, 50019, 50024), "Ptr*", &arr)   ; FindAll(TreeScope_Descendants)
        if (!arr)
            return 0
        len := 0
        try ComCall(3, arr, "Int*", &len)
        checks := 0, check := 0, best := 0, bestArea := 0
        Loop len {
            e := 0
            try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
            if (!e)
                continue
            ect := 0
            try ComCall(21, e, "Int*", &ect)
            if (ect == 50002 || ect == 50013) {
                checks++
                if (!check)
                    check := e, ObjAddRef(e)
            }
            r := this.GetRect(e)
            area := r.w * r.h
            if (area > 0 && x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h && (!best || area < bestArea)) {
                if (best)
                    ObjRelease(best)
                best := e, bestArea := area
                ObjAddRef(e)
            }
            ObjRelease(e)
        }
        ObjRelease(arr)
        if (checks == 1) {
            if (best)
                ObjRelease(best)
            return check
        }
        if (check)
            ObjRelease(check)
        return best
    }

    ; 안쪽 체크박스·라디오의 선택 상태 (추천 행 체크 확인용 - 1 선택 / 0 아님 / -1 판정 불가·안쪽 체크 없음)
    static InnerCheckState(target) {
        if (!IsObject(target) || !target.HasOwnProp("ref") || !this.Init())
            return -1
        inner := this.InnerTarget(target.ref.p, target.cx, target.cy)
        if (!inner)
            return -1
        ct := 0
        try ComCall(21, inner, "Int*", &ct)
        st := (ct == 50002 || ct == 50013) ? this.GetSelectedState(inner) : -1
        ObjRelease(inner)
        return st
    }

    ; 요소 하나에 '누름' 동작 보내기 (반환: 동작 이름 / "" = 이 요소에는 맞는 동작 없음)
    ;  - 입력칸(50004): SetFocus (클릭처럼 커서를 넣음 - 이어지는 ^a·입력은 기존처럼 키보드로)
    ;  - 목록/트리 항목·탭·라디오(item): Invoke -> 기본 동작 -> Select (업무 PC 실측: 트리 항목은 Select로 선택됨)
    ;    (펼침 패턴을 먼저 쓰지 않음 - 하위 목록이 있는 트리 항목을 누르면 선택 대신 펼침/접힘이 될 수 있어서)
    ;  - 그 밖(단추·콤보·체크 등): Invoke -> 기본 동작 -> Toggle -> 펼침/접힘(현재 상태의 반대 - 실제 클릭과 같은 토글) -> Select
    ;    (개발 PC 실제 세일즈포스 시험 2026-10-22: 구독여부 콤보(Invoke 없음)는 펼치기(Expand)로는 목록이 안 열리고 기본 동작으로 열림
    ;     (업무 PC 2차 시험도 기본 동작으로 열림) -> 기본 동작을 펼침/접힘보다 먼저 / 세일즈포스 '검색 도구' 단추는 Invoke가 있어 열기·접기 됨)
    ;    (검토 시험 페이지에서는 aria-pressed·aria-expanded 단추에 기본 동작이 안 먹고 Toggle·Collapse가 먹었음 -> 기본 동작이 실패(예외)하면 그다음으로 시도)
    ;  - 크롬은 Invoke·기본 동작·Toggle·펼침/접힘을 '그 요소 클릭'으로 처리 / Select는 이미 선택된 항목이면 아무것도 안 함
    ;    -> [이미 선택된 항목] Select 대신 기본 동작을 이름이 비어 있어도 보냄 (아래 맨 끝 설명 - 2026-10-22 업무 PC 제품(소) 사례)
    ;  - vtable: 패턴 동작 3 (Invoke / Toggle / Select / Expand), Collapse 4, 펼침 상태 5, 기본 동작 4, 기본 동작 이름 15
    static ClickAction(el) {
        static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
        ct := 0
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType
        if (ct == 50004) {
            try {
                ComCall(3, el)                                      ; IUIAutomationElement::SetFocus
                return "포커스"
            }
            return ""
        }
        Pat(id) {
            p := 0
            try ComCall(16, el, "Int", id, "Ptr*", &p)
            return p
        }
        Call3(id, name) {                                           ; 패턴 메서드 vtable 3 하나 부르기
            if !(p := Pat(id))
                return ""
            ok := false
            try {
                ComCall(3, p)
                ok := true
            }
            ObjRelease(p)
            return ok ? name : ""
        }
        if ((how := Call3(10000, "Invoke")) != "")
            return how
        if (p := Pat(10018)) {                                      ; LegacyIAccessible 기본 동작 (이름이 있을 때만)
            bstr := 0, how := ""
            try ComCall(15, p, "Ptr*", &bstr)
            if (this.TakeBStr(bstr) != "")
                try {
                    ComCall(4, p)
                    how := "기본동작"
                }
            ObjRelease(p)
            if (how != "")
                return how
        }
        if (!items.Has(ct)) {
            if ((how := Call3(10015, "Toggle")) != "")
                return how
            if (p := Pat(10005)) {                                  ; ExpandCollapse: 펼쳐져 있으면 접고, 접혀 있으면 펼침
                st := -1, how := ""
                try ComCall(5, p, "Int*", &st)                      ; 0 접힘 / 1 펼침 / 2 일부 펼침 / 3 하위 없음
                if (st == 0) {
                    try {
                        ComCall(3, p)
                        how := "Expand"
                    }
                } else if (st == 1 || st == 2) {
                    try {
                        ComCall(4, p)
                        how := "Collapse"
                    }
                }
                ObjRelease(p)
                if (how != "")
                    return how
            }
        }
        ; [이미 선택된 항목은 Select로 누르지 않음] (2026-10-22 업무 PC 로그 - 사용자 보고)
        ;  - 크롬의 Select는 이미 선택된 항목이면 아무것도 하지 않고 '성공'만 돌려줌
        ;    (크롬 소스 AXPlatformNodeWin::Select -> ISelectionItemProviderSetSelected: 선택 상태가 같으면 바로 S_OK,
        ;     다르면 kDoDefault = 그 요소 클릭 / 기본 동작(accDoDefaultAction)도 같은 kDoDefault지만 '이미 선택됨' 건너뛰기가 없음)
        ;  - 업무 PC 사례: 서랍에 제품(소)가 이미 선택돼 있으면 F2가 그 행을 Select로 '눌렀지만' 실제 클릭이 가지 않아
        ;    세일즈포스가 제품(소)를 받지 못했고, 2부 증상 검색 결과가 나오지 않아 멈춤 (예전 마우스 클릭은 늘 실제 클릭이라 문제없었음)
        ;  -> 이미 선택된 항목(SelectionItem 선택 = 1)은 기본 동작을 '이름이 비어 있어도' 보냄 (트리 항목은 기본 동작 이름이 비어 위에서 건너뜀)
        ;  - [한계] 업무 PC 6.2.0 로그 2026-10-23 11:44: 이미 선택된 제품(소)에 보낸 '기본동작(이미 선택됨)'도 세일즈포스가 받지 않음(증상 검색 0개)
        ;    -> 6.3.0부터 F2는 제품 목록이 새로 그려져 선택이 풀린 뒤에 고름 (WaitDrawerTreeItem selBefore) - 이 경로는 다른 목록용으로 그대로 둠
        ;  -> 기본 동작도 못 보내면 "" (누르지 못함 -> SafeClick이 이유를 안내하고 멈춤 - 조용히 넘어가 다음 단계에서 헛대기하지 않도록)
        ;  - 선택 안 된 항목은 기존처럼 Select (크롬이 kDoDefault 클릭으로 처리 - 업무 PC에서 제품·증상 행 선택이 되던 경로 그대로)
        if (this.GetIsSelected(el) == 1) {
            if (p := Pat(10018)) {
                ok := false
                try {
                    ComCall(4, p)                                   ; IUIAutomationLegacyIAccessiblePattern::DoDefaultAction
                    ok := true
                }
                ObjRelease(p)
                if (ok)
                    return "기본동작(이미 선택됨)"
            }
            return ""
        }
        return Call3(10010, "Select")
    }

    ; 요소의 조상을 거슬러 올라가며 아래로 스크롤돼 있는 영역을 맨 위로 (반환: 맨 위로 요청한 영역 수 - 같은 영역을 다시 요청한 것도 셈)
    ;  - ScrollPattern(10004): get_CurrentVerticallyScrollable = vtable 10 / get_CurrentVerticalScrollPercent = 6 / SetScrollPercent = 4
    ;    (가로는 그대로: UIA_ScrollPatternNoScroll = -1)
    ;  - 바깥 영역부터 요청 (개발 PC 크롬 시험: 페이지 전체와 안쪽 영역이 둘 다 내려가 있을 때 안쪽부터 요청하면 바깥 요청이 반영되지 않음)
    ;    + 요청 뒤 다시 확인해 아직 내려가 있는 영역이 있으면 한 번 더 (최대 3회, 사이 50ms)
    ;  - 창 핸들이 있는 요소(크롬 화면 창·브라우저 창)에 닿으면 멈춤 = 웹 화면 안의 영역만 / 최대 100단계
    ;  - 대상 요소(el)는 호출부가 해제
    static ScrollAncestorsTop(el) {
        if (!this.Walker())
            return 0
        n := 0
        Loop 3 {
            if (A_Index > 1)
                Sleep(50)
            pats := []                                              ; 아래로 스크롤돼 있는 조상 영역 (안쪽 -> 바깥 순)
            cur := el
            ObjAddRef(cur)
            Loop 100 {
                parent := 0
                try ComCall(3, this.rawWalker, "Ptr", cur, "Ptr*", &parent)   ; IUIAutomationTreeWalker::GetParentElement
                ObjRelease(cur), cur := parent
                if (!cur)
                    break
                hw := 0
                try ComCall(36, cur, "Ptr*", &hw)                   ; get_CurrentNativeWindowHandle
                if (hw)
                    break
                pat := 0
                try ComCall(16, cur, "Int", 10004, "Ptr*", &pat)    ; UIA_ScrollPatternId = 10004
                if (pat) {
                    vs := 0, vp := -1.0
                    try ComCall(10, pat, "Int*", &vs)
                    try ComCall(6, pat, "Double*", &vp)
                    if (vs && vp > 0)
                        pats.Push(pat)
                    else
                        ObjRelease(pat)
                }
            }
            if (cur)
                ObjRelease(cur)
            if (!pats.Length)
                break
            Loop pats.Length {                                      ; 바깥 영역부터
                pat := pats[pats.Length - A_Index + 1]
                try {
                    ComCall(4, pat, "Double", -1.0, "Double", 0.0)
                    n++
                }
                ObjRelease(pat)
            }
        }
        return n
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
;  - 매크로 진행 중에는 기록을 미루고(SessionDirty) 끝날 때(EndMacro / 전역 오류 처리) 한 번에 기록
;    (보안 검사 PC에서 파일 쓰기 1회에 수십~수백 ms -> 진행 중 키 입력 사이가 늘어나지 않도록)
;    비상 중지(isEmergencyStopped)는 리로드 직전이므로 즉시 기록
SaveSessionState(isEmergencyStopped := false) {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
    global IsMacroRunning, SessionDirty, LastRecordedPhone
    static written := Map()   ; 이 실행에서 마지막으로 기록한 값 (리로드 직후 첫 저장은 전부 기록)
    if (IsMacroRunning && !isEmergencyStopped) {
        SessionDirty := true
        return
    }
    try {
        cNo := (CurrentContractNo == "12345678") ? "" : CurrentContractNo
        exists := FileExist(HudIniFile)   ; 파일이 지워졌으면 전부 다시 기록
        for kv in [["CustomerName", CurrentCustomerName], ["PhoneNumber", CurrentPhoneNumber], ["LastPhone", LastRecordedPhone], ["ArsType", CurrentArsType]
                 , ["ContractNo", cNo], ["ProductGroup", CurrentProductGroup]
                 , ["TargetChromeHwnd", String(TargetChromeHwnd)], ["SoftphoneChromeHwnd", String(SoftphoneChromeHwnd)]] {
            if (exists && written.Has(kv[1]) && written[kv[1]] == kv[2])
                continue
            IniWrite(kv[2], HudIniFile, "Session", kv[1])
            written[kv[1]] := kv[2]
        }
        if (isEmergencyStopped)
            IniWrite("1", HudIniFile, "Session", "EmergencyStopped")
    } catch {
        NoteWriteFail("세션 상태")
    }
}

; [상태 파일 폴더 확인] 스크립트 폴더에 쓸 수 없으면(읽기 전용·보안 프로그램) 상태 파일(hud_config.ini)·로그를 사용자 AppData로 옮김
;  - 쓰기 판정은 임시 파일 만들기 성공 여부로만 (지우기 실패 - 백신 일시 잠금 등 - 는 쓰기 가능으로 봄)
;  - 업무 PC처럼 스크립트 폴더에 쓸 수 있으면 경로는 그대로 (임시 파일 1개를 만들고 지우는 것만 더해짐)
EnsureWritableStateDir() {
    global HudIniFile, LogDir
    test := A_ScriptDir "\~write_test.tmp"
    ok := true
    try FileAppend("", test)
    catch
        ok := false
    try FileDelete(test)
    if (ok)
        return true
    alt := A_AppData "\SalesforceAuto"
    try DirCreate(alt)
    HudIniFile := alt "\hud_config.ini"
    LogDir     := alt "\logs"
    return false
}

; [상태 저장 실패 알림] 실행당 1회 안내 + 실패할 때마다 로그 (조용히 실패하면 비상 중지·새로고침 뒤 창 등록·검색 기억이 사라진 이유를 알 수 없음)
NoteWriteFail(what) {
    static warned := false
    try Log("CFG  " what " 쓰기 실패 (hud_config.ini)")
    if (warned)
        return
    warned := true
    Tip("⚠️ 상태 저장 파일(hud_config.ini)에 쓰지 못했습니다.`n비상 중지·새로고침 뒤 창 등록과 직전 검색 기억이 풀릴 수 있습니다.", 4000)
}

; [직전 검색 결과 기억 저장] F2 검색 결과 기록을 스크립트 재시작 후에도 유지
;  - kind: "Prod"(제품 검색) / "Symp"(증상 검색), last: { term: 검색어, sig: 목록 서명(행 수 + 항목 이름) }
;  - 증상: '같은 검색 결과 재사용'(입력칸 검색어 + 화면 목록이 이 기록과 완전히 같을 때만 재검색 생략) - 재시작 직후 같은 검색어 재검색으로
;    목록이 안 바뀌어 갱신 확인 대기를 끝까지 채우던 지연 제거
;  - 제품: 6.3.0부터 매번 검색 -> 직전 '다른 검색어'의 목록을 이번 결과로 받지 않는 데(midStale)만 씀
;  - 제품명/증상명만 기록 (고객 정보 없음)
SaveLastSearch(kind, last) {
    global HudIniFile
    try {
        IniWrite(last.term, HudIniFile, "Search", kind "Term")
        IniWrite(last.sig,  HudIniFile, "Search", kind "Sig")
    } catch {
        NoteWriteFail("검색 기억")
    }
}

LoadSessionState() {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
    global LastProdSearch, LastSympSearch, LastRecordedPhone
    wasEmergencyStopped := false
    try {
        if FileExist(HudIniFile) {
            LastProdSearch := { term: IniRead(HudIniFile, "Search", "ProdTerm", ""), sig: IniRead(HudIniFile, "Search", "ProdSig", "") }
            LastSympSearch := { term: IniRead(HudIniFile, "Search", "SympTerm", ""), sig: IniRead(HudIniFile, "Search", "SympSig", "") }

            CurrentCustomerName  := IniRead(HudIniFile, "Session", "CustomerName", CurrentCustomerName)
            CurrentPhoneNumber   := IniRead(HudIniFile, "Session", "PhoneNumber", CurrentPhoneNumber)
            LastRecordedPhone    := IniRead(HudIniFile, "Session", "LastPhone", CurrentPhoneNumber)   ; 예전 상태 파일(항목 없음)은 현재 인입번호로 시작
            CurrentArsType       := IniRead(HudIniFile, "Session", "ArsType", CurrentArsType)
            CurrentContractNo    := IniRead(HudIniFile, "Session", "ContractNo", CurrentContractNo)
            if (CurrentContractNo == "12345678")
                CurrentContractNo := ""
            CurrentProductGroup  := IniRead(HudIniFile, "Session", "ProductGroup", CurrentProductGroup)

            savedHwnd := IniRead(HudIniFile, "Session", "TargetChromeHwnd", "0")
            if (savedHwnd != "0" && IsInteger(savedHwnd) && WinExist("ahk_id " savedHwnd)) {
                try {
                    ; [HWND 재사용 방어] 크롬 재시작 후 다른 프로세스 창이 같은 HWND를 부여받은 경우 배제 (허용 브라우저 창만)
                    if IsBrowserExe(WinGetProcessName("ahk_id " savedHwnd))
                        TargetChromeHwnd := Integer(savedHwnd)
                }
            }

            savedSoft := IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "0")
            if (savedSoft != "0" && IsInteger(savedSoft) && WinExist("ahk_id " savedSoft)) {
                try {
                    if IsBrowserExe(WinGetProcessName("ahk_id " savedSoft))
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
;  - 마지막 F1 기록 번호(LastRecordedPhone)는 지우지 않음
;    (변수삭제 뒤 다음 통화 연결 때 화면에 남은 이전 고객을 새 고객으로 기록하는 것 방지)
; ==========================================================
ResetSessionVariables() {
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName
    global CurrentPhoneNumber, CurrentArsType, Step3Context, PrevHwnd
    global AiClickContract   ; 같은 계약 AI 추천 생략 기억 (개선사항 12번 ② - 변수삭제 때 함께 지움, 메모리만이라 저장할 것 없음)
    AiClickContract     := ""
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
; [설정 관리 (ConfigFile)] 제품매핑 / 이력셋 / 증상목록 / 발송문구 / [옵션](선택 구역) 공통 처리 ([옵션] 더함 - 검토 지적 #21 2026-10-22)
;  - 설정 원본: 같은 폴더의 HK_설정.txt (일반 텍스트, "===== [구역이름] =====" 줄로 구역이 나뉨)
;  - 수정시각+크기 스탬프가 바뀐 경우에만 다시 읽음 -> 설정 구역을 저장하면 다시 실행하지 않아도 다음 사용 때 반영
;  - 구역 내용을 Parse 함수에 넘김 -> { data, warnings } 반환, Apply 함수가 전역 변수에 반영
;    (구역 줄이 없으면 Parse 대신 emptyFn() 빈 값 + 경고 -> Apply가 기본값 유지 여부를 정함)
;  - 형식이 잘못된 줄은 실행 로그에 기록하고 확인창으로 안내 (ConfigNotice - 내용이 바뀔 때까지 1회, 매크로 실행 중이면 끝난 뒤)
;  - 사용: Configs.Product.Load() 등 (파일 변경 시에만 재파싱, 미변경 시 0ms)
;    v5의 LoadProductMap() 같은 한 줄짜리 감싸기 함수 4개와 구역별 ParseXxxSection 함수 4개, 쓰지 않던 '파일 없을 때 기본 파일 만들기' 옵션은 v6에서 뺌
;  - [선택 구역] 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - optional = true인 구역([옵션])은 구역 줄이 없어도 경고하지 않고 emptyFn() 빈 값(= 기본값)
;    (다른 4개 구역은 지금처럼 구역 줄이 없으면 '기본값을 사용합니다' 경고)
;    - 단, [옵션] 구역 줄이 없는데 파일에 옵션 키로 시작하는 '키 = 값' 줄이 있으면 경고 1건 (검토 지적 #16 2026-10-22 - StrayOptionLinesNote)
;      ('===== [옵션] =====' 줄을 빼거나 ;를 못 지우거나 '=' 개수를 틀리면 옵션 줄이 다른 구역(대개 발송문구 본문)에 들어가 조용히 섞이던 문제)
;    - [제품매핑] 구역 줄이 없을 때의 경고는 '기본값을 사용합니다'가 아니라 'F2는 세일즈포스 입력 전에 멈춥니다' (개선사항 9번 ②와 맞춤 - 검토 지적 #19·#38 2026-10-22)
;  - [코드가 붙여넣어진 설정 감지] 개선사항 9번 ① (2026-10-22 사용자 요청: 추천대로)
;    업데이트할 때 코드와 설정을 둘 다 메모장으로 다루므로 HK_설정.txt에 스크립트 코드를 붙여 넣는 실수가 생길 수 있음
;    -> 필수 4개 구역(제품매핑·증상목록·이력셋·발송문구)이 모두 없고 파일에 '#Requires AutoHotkey'가 있으면
;       구역마다 뜨던 '기본값을 사용합니다' 경고 4건 대신 원인을 알려 주는 안내 1건만 (같은 파일을 4개 ConfigFile이 읽으므로 정적 표시 codeNoticeKey로 1건)
;    - 데이터 처리는 그대로 (구역이 없을 때와 같은 빈 값) / 파일을 고쳐 저장하면(스탬프가 바뀜) 평소처럼 다시 판단
;  ※ hud_config.ini는 사용자가 편집하는 설정이 아니라 세션 상태 저장소이므로 별도 관리 (SaveSessionState / LoadSessionState)
; ==========================================================
class ConfigFile {
    static ansiLoggedStamp := ""   ; ANSI 저장 기록을 남긴 설정 파일 스탬프 (같은 내용이면 다시 기록하지 않음)
    static codeNoticeKey   := ""   ; '코드가 붙여넣어짐' 안내를 낸 설정 파일 "code|스탬프" (같은 내용이면 4개 구역 중 처음 1번만 - 개선사항 9번 ①)
    static mainSections    := ["제품매핑", "증상목록", "이력셋", "발송문구"]   ; 필수 구역 (이 넷이 모두 없을 때만 '코드 붙여넣기'로 봄)

    __New(path, section, parseFn, applyFn, emptyFn, optional := false) {
        SplitPath(path, &fileName)
        this.path      := path
        this.fileName  := fileName     ; 안내용 파일 이름 (예: "HK_설정.txt")
        this.section   := section      ; 설정 파일 안의 구역 이름 (예: "제품매핑")
        this.label     := fileName " [" section "]"   ; 로그·안내용 이름 (예: "HK_설정.txt [제품매핑]")
        this.parseFn   := parseFn
        this.applyFn   := applyFn
        this.emptyFn   := emptyFn      ; 구역이 없을 때 넘길 빈 값을 만드는 함수 (호출마다 새 객체)
        this.optional  := optional     ; 선택 구역 ([옵션]) - 구역 줄이 없어도 경고 없이 빈 값(기본값)
        this.stamp     := ""
        this.loaded    := false
        this.warnedKey := ""           ; 마지막으로 경고 확인창을 띄운 '스탬프 + 경고 내용' (같은 내용이면 다시 알리지 않음)
    }

    ; [코드가 붙여넣어진 설정인지] 개선사항 9번 ① - 필수 4개 구역이 모두 없고 '#Requires AutoHotkey' 글자가 있음
    ;  - 구역 표시 줄 판정은 ExtractSettingsSection과 같은 기준 (SettingsSectionNames - 코드 안 주석·문자열의 '====='는 줄 맨 앞이 아니라 해당 없음)
    ;  - 필수 구역이 하나라도 없을 때만 불림 (평소에는 부르지 않음)
    static LooksLikeCode(text) {
        if !InStr(text, "#Requires AutoHotkey")
            return false
        names := SettingsSectionNames(text)
        for s in ConfigFile.mainSections {
            if names.Has(s)
                return false
        }
        return true
    }

    ; 반환: 이번 호출에서 파일을 다시 읽었으면 true (변경 없으면 false, 0ms)
    Load() {
        if !FileExist(this.path) {     ; 파일이 없으면 기본값 그대로 (시작 시 ConfigNotice로 1회 안내)
            this.stamp  := ""
            this.loaded := false
            return false
        }

        stamp := SafeGetFileStamp(this.path)
        if (stamp != "" && stamp == this.stamp && this.loaded)
            return false

        ; 형식 자동 판별: UTF-8(권장)은 기존 FileRead(..., "UTF-8")과 같은 내용 / 예전 메모장 기본값 ANSI(CP949)로 저장해도 한글 구역 이름이 깨지지 않음
        enc := ""
        try text := ReadTextAuto(this.path, &enc)
        catch
            return false
        ; ANSI 저장 기록: 같은 파일을 읽는 5개 구역 중 처음 1번만 (실제 기록은 아래 적용(applyFn) 뒤 - 검토 지적 #20 2026-10-22)
        ;  - [옵션]이 맨 먼저 읽히므로, 적용 뒤에 기록해야 '로그 = 끄기'가 시작 때부터 지켜짐 (예전: 적용 전에 기록해 끄기여도 1줄 남음)
        ;  - 다른 4개 구역의 적용 함수는 로그를 쓰지 않아 순서만 바뀜 (내용 같음)
        ansiNote := false
        if (enc == "CP949" && ConfigFile.ansiLoggedStamp != stamp) {
            ConfigFile.ansiLoggedStamp := stamp
            ansiNote := true
        }

        sec := ExtractSettingsSection(text, this.section)
        if (sec.found)
            res := this.parseFn.Call(sec.text)
        else if (this.optional) {   ; 선택 구역([옵션])이 없음 -> 경고 없이 빈 값 (Apply가 기본값으로) - 개선사항 2-3
            res := { data: this.emptyFn.Call(), warnings: [] }
            ; [구역 줄 없이 옵션 줄만 있음] 검토 지적 #16 (2026-10-22) - 구역 줄이 빠지거나 틀려 옵션 줄이 다른 구역에 들어갔거나 무시된 경우 경고 1건
            ;  - 데이터 처리는 그대로 (옵션은 기본값) / 경고만 / 파일 전체가 코드면(9번 ①) 아래 코드 안내 1건으로 충분해 건너뜀
            ;  - 같은 내용이면 다시 알리지 않음 (아래 warnedKey - 스탬프 + 경고 내용)
            if (this.section == "옵션" && !ConfigFile.LooksLikeCode(text) && (strayNote := StrayOptionLinesNote(text)) != "")
                res.warnings.Push(strayNote)
        } else {
            ; [제품매핑] 구역 줄이 없으면 F2가 세일즈포스 입력 전에 멈추므로(개선사항 9번 ②) '기본값을 사용합니다'가 아니라 실제 동작대로 안내
            ;  (검토 지적 #19·#38 2026-10-22 - 매핑 0개일 때 문구(ParseProductMap)와 같은 끝말 / 다른 3개 구역은 예전 문구 그대로)
            missText := (this.section == "제품매핑")
                ? "설정 구역에 '===== [제품매핑] =====' 줄이 없습니다 (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)"
                : "설정 구역에 '===== [" this.section "] =====' 줄이 없어 기본값을 사용합니다"
            res := { data: this.emptyFn.Call(), warnings: [missText] }
            ; [코드 붙여넣기 감지] 개선사항 9번 ① - 구역별 경고 대신 원인 안내 1건 (같은 파일 내용이면 4개 구역 중 처음 1번만)
            if ConfigFile.LooksLikeCode(text) {
                res.warnings := []
                if (ConfigFile.codeNoticeKey != "code|" stamp) {
                    ConfigFile.codeNoticeKey := "code|" stamp
                    ; 끝말 '(F2는 … 멈춤)': [제품매핑]도 없어 개선사항 9번 ②로 F2가 멈추므로 '기본값으로 동작'만 적지 않음 (검토 지적 #38 2026-10-22)
                    Log("CFG  " this.fileName ": 스크립트 코드가 들어 있음 ('#Requires AutoHotkey' 있음 + 설정 구역 4개 모두 없음) -> 기본값으로 동작 (F2는 제품매핑이 없어 멈춤), 안내 1건")
                    ConfigNotice.AddWarnings(this.fileName, [this.fileName "에 스크립트 코드가 들어 있습니다. 메모장 Ctrl+Z로 되돌리거나 설정 내용을 다시 붙여넣어 주세요. (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)"])
                }
            }
        }
        if (this.applyFn.Call(res.data)) {
            this.stamp  := stamp
            this.loaded := true
        }
        if (ansiNote)   ; 위 ANSI 저장 기록 (적용 뒤 - [옵션] 로그 켜기/끄기가 반영된 뒤에 씀)
            Log("CFG  설정 파일이 ANSI(CP949)로 저장되어 있어 형식을 자동 판별해 읽음 (메모장에서 UTF-8로 다시 저장 권장)")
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
                ; 툴팁은 곧바로 다음 진행 툴팁에 덮이고, Windows 알림(TrayTip)은 집중 지원·알림 끄기 PC에서 보이지 않음 -> 확인창으로 안내
                ConfigNotice.AddWarnings(this.label, res.warnings)
            }
        }
        return true
    }
}

; ==========================================================
; [설정 안내 확인창] 설정 파일 형식 경고 / 설정 파일 없음 안내를 확인창(MsgBox)으로 표시
;  - 경고는 내용이 바뀔 때까지 1회 (ConfigFile.warnedKey) / 같은 파일 4개 구역의 경고는 모아서 확인창 1개로
;  - 타이머로 띄움 -> 시작 초기화·설정을 읽은 매크로 흐름은 멈추지 않고 그대로 진행
;  - 매크로 실행 중(F2가 진행 중 설정을 다시 읽은 경우 등)·확인창·팝업이 열려 있으면 끝난 뒤 표시
;    (진행 중 확인창이 뜨면 포커스를 가져가 뒤따르는 키 입력이 확인창으로 들어감)
;  - 설정 파일 없음: 시작 시 1회 안내 (기본값으로 계속 동작)
;  - 설정 파일에 스크립트 코드가 붙여넣어짐: 구역별 '기본값 사용' 경고 4건 대신 원인 안내 1건 (ConfigFile.Load - 개선사항 9번 ①)
; ==========================================================
class ConfigNotice {
    static items   := []      ; { label, warnings } - 아직 보여주지 않은 경고
    static missing := false   ; 시작 시 설정 파일 없음 안내 대기

    static AddWarnings(label, warnings) {
        this.items.Push({ label: label, warnings: warnings })
        SetTimer(ShowConfigNotice, -300)
    }
    static SetMissing() {
        this.missing := true
        SetTimer(ShowConfigNotice, -300)
    }
}

ShowConfigNotice() {
    global IsMacroRunning, IsConfirming, SettingsFile, IsWaitingCall, StaleRecheck, RecommendWatchActive, CallWaitSoftMissing
    if (!ConfigNotice.items.Length && !ConfigNotice.missing)
        return
    ; 매크로·확인창·팝업(증상 선택 대기 등)·F1 통화 대기·추천 창 감시가 끝난 뒤 표시
    ;  (곧 자동으로 이어지는 작업이 있으면 그 사이 항상 위 확인창이 클릭 지점을 가리거나 포커스를 가져가지 않도록)
    ;  - [소프트폰을 못 찾는 콜대기는 기다리지 않음] 검토 지적 #7·#41 (2026-10-22)
    ;    콜대기는 소프트폰 창을 못 찾아도 끝나지 않으므로(개선사항 2-2) 점심·퇴근 때 소프트폰을 닫아 두면 IsWaitingCall이 계속 켜져
    ;    이 확인창이 0.5초마다 미뤄지기만 하고 끝내 뜨지 않았음 -> 못 찾는 동안(CallWaitSoftMissing)은 통화 감지·자동 기록이 없으므로 미루지 않고 표시
    ;    (확인창이 떠 있는 동안 소프트폰이 돌아와 통화가 연결되면 감시가 IsConfirming 때문에 기록을 미뤘다가 확인창을 닫은 뒤 기록 - WatchSoftphoneCall의 busy)
    if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || (IsWaitingCall && !CallWaitSoftMissing) || StaleRecheck.active || RecommendWatchActive) {
        SetTimer(ShowConfigNotice, -500)
        return
    }
    items := ConfigNotice.items, missing := ConfigNotice.missing
    ConfigNotice.items := [], ConfigNotice.missing := false
    SplitPath(SettingsFile, &cfgName)
    msg := ""
    if (missing) {
        msg .= "설정 파일(" cfgName ")을 찾지 못했습니다.`n"
             . "기본값으로 계속 동작합니다.`n"
             . " - 제품매핑 없음: 엑셀 제품군 이름 그대로 검색해 제품(중)/(소) 1번째 항목 선택`n"
             . " - 증상목록·이력셋·발송문구: 스크립트 기본 내용`n`n"
             . "이 스크립트와 같은 폴더에 " cfgName " 를 두면 다음 사용 때 반영됩니다 (F12 새로고침으로 바로 반영)."
    }
    if (items.Length) {
        total := 0
        for it in items
            total += it.warnings.Length
        msg .= (msg != "" ? "`n`n" : "") "⚠️ 설정 파일 형식 확인이 필요합니다. (경고 " total "건)`n"
        for it in items {
            msg .= "`n[" it.label "]"
            for w in it.warnings {
                if (A_Index > 5) {
                    msg .= "`n - 외 " (it.warnings.Length - 5) "건"
                    break
                }
                msg .= "`n - " w
            }
        }
        ; 끝 문구: '멈춥니다'로 안내한 항목(제품매핑 없음 -> F2 / 발송문구에 옵션 줄·코드 섞임 -> F3)은 기본값으로 처리하지 않고 멈추므로 함께 적음
        ;  (검토 지적 #38 2026-10-22 - 예전: '무시하거나 기본값으로 처리했습니다'만 있어 실제로 멈추는 항목과 어긋남)
        msg .= "`n`n잘못된 줄은 무시하거나 기본값으로 처리했습니다. ('멈춥니다'라고 적힌 항목은 고칠 때까지 그 작업이 멈춥니다)"
             . "`n설정 파일을 고쳐 저장하면 다음 사용 때 반영됩니다. (전체 목록: logs 폴더의 실행 로그)"
    }
    ; 확인창이 떠 있는 동안 F1~F4 시작 차단, Esc는 확인창 닫기로만 동작 (F2 계약번호 확인창과 같은 방식)
    ;  - 위 조건 때문에 콜대기(소프트폰 창을 못 찾는 중은 예외 - 검토 지적 #7·#41)·재확인·추천 감시가 모두 꺼져 있을 때만 뜸 -> 자동 기록이 이 표시에 막혀 버려지는 일 없음
    ;    (소프트폰을 못 찾는 콜대기 중에 떴다가 그 사이 통화가 연결되면 기록은 이 확인창을 닫을 때까지 미뤄질 뿐 버려지지 않음 - WatchSoftphoneCall의 busy·CallDeferPending)
    IsConfirming := true
    try MsgBox(msg, missing ? "설정 파일 없음" : "설정 파일 형식 확인", "Icon! 0x40000")   ; 0x40000 = 항상 위 (다른 창 뒤로 숨지 않도록)
    finally IsConfirming := false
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

; [설정 파일의 구역 이름 목록] 개선사항 9번 ① (2026-10-22 사용자 요청: 추천대로) - 파일 전체를 한 번 훑어 "===== [이름] =====" 줄의 이름을 모음
;  - 구역 표시 줄 판정은 ExtractSettingsSection과 같은 정규식 / 반환: Map(이름 -> true)
;  - '코드가 붙여넣어진 설정' 판정(ConfigFile.LooksLikeCode)용 - 코드 파일은 8천 줄이 넘어 구역마다 따로 훑지 않고 한 번에
SettingsSectionNames(fileText) {
    names := Map()
    Loop Parse, fileText, "`n", "`r" {
        if !InStr(A_LoopField, "=====")   ; 빠른 거르기 (대부분의 줄)
            continue
        if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$", &m)
            names[m[1]] := true
    }
    return names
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
;  - [옵션 줄·코드 섞임 감지] 검토 지적 #16·#17 (2026-10-22)
;    [발송문구]는 파일의 마지막 구역이라, 맨 아래에 덧붙인 내용이 구역 줄 없이 들어오면 모두 발송 본문이 됨
;    · [옵션] 줄: '===== [옵션] =====' 줄이 빠지거나 틀린 채 맨 아래에 붙인 '팝업투명도 = 225' 같은 줄 (OptionLineKey - [옵션] 키로 시작하는 '키 = 값' 줄만)
;    · 스크립트 코드: Ctrl+A 없이 코드를 설정 파일 끝에 덧붙인 경우 (SettingsCodeTrace - 코드에만 나오는 모양의 줄만 봐서 오탐을 줄임)
;    -> 경고(확인창)를 내고 data.problem에 이유를 넣음 -> ApplySendMessage가 SendMsgProblem으로 옮기고 F3는 제목·내용 입력 전에 멈춤
;    - 구역 안 모든 줄을 봄 ('#Requires'·'; ====' 줄은 주석 모양이라 본문에는 안 들어가지만 코드가 붙었다는 확실한 표시라 주석 건너뛰기보다 먼저 확인)
;    - 제목·본문을 만드는 방법은 그대로 (F3를 멈추므로 섞인 문구가 쓰이지 않음 / 고쳐 저장하면 다시 읽어 풀림)
;    - 경고에는 줄 번호(구역 안 몇 번째 줄 - 다른 구역 경고와 같은 기준)와 옵션 키 이름·코드 종류만 (줄 내용·값은 넣지 않음)
ParseSendMessage(raw) {
    mode := "", newTitle := "", newBody := "", isFirstBody := true
    hasTitleHeader := false, hasBodyHeader := false
    optLineCnt := 0, optLineFirst := "", codeLineFirst := "", secLineNo := 0   ; 섞임 감지 (검토 지적 #16·#17)
    Loop Parse, raw, "`n", "`r" {
        line := A_LoopField
        trimmed := Trim(line)
        secLineNo++
        ; [섞임 감지] 코드 흔적(처음 1줄만 기록) / [옵션] 줄(개수 + 처음 줄) - 아래 제목·본문 처리와 상관없이 확인만
        if (codeLineFirst == "" && (codeKind := SettingsCodeTrace(trimmed)) != "")
            codeLineFirst := secLineNo "번째 줄(" codeKind ")"
        else if ((optKey := OptionLineKey(trimmed)) != "") {
            if (optLineCnt++ == 0)
                optLineFirst := secLineNo "번째 줄 '" optKey "'"
        }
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
    ; [섞임 경고] 검토 지적 #16·#17 - 확인창은 구역마다 5건까지만 보이므로 이 둘을 먼저 넣음
    problem := ""
    if (optLineCnt) {
        warnings.Push("[옵션] 줄 " optLineCnt "개가 발송문구에 섞여 있습니다 (처음: " optLineFirst ") - '===== [옵션] =====' 줄이 빠졌거나 틀린 것 같습니다."
            . " 옵션 줄을 '===== [옵션] =====' 줄과 함께 파일 맨 위(첫 '===== [제품매핑] =====' 줄 위)로 옮겨 주세요. (고칠 때까지 F3는 제목·내용을 입력하지 않고 멈춥니다)")
        problem := "옵션 줄"
    }
    if (codeLineFirst != "") {
        warnings.Push("스크립트 코드 줄이 발송문구에 섞여 있습니다 (처음: " codeLineFirst ") - 코드를 설정 파일에 붙여 넣은 것 같습니다."
            . " 메모장 Ctrl+Z로 되돌리거나 덧붙은 코드를 지워 주세요. (고칠 때까지 F3는 제목·내용을 입력하지 않고 멈춥니다)")
        problem .= (problem != "" ? "·" : "") "스크립트 코드"
    }
    if (!hasTitleHeader || newTitle == "")
        warnings.Push("[제목] 아래 제목이 없어 기존 제목을 사용합니다")
    if (!hasBodyHeader || Trim(newBody, " `t`r`n") == "")
        warnings.Push("[내용] 아래 본문이 없어 기존 본문을 사용합니다")
    return { data: { title: newTitle, body: newBody, problem: problem }, warnings: warnings }
}

ApplySendMessage(d) {
    global SendTitleText, SendContentText, SendMsgProblem
    if (d.title != "")
        SendTitleText := d.title
    if (Trim(d.body, " `t`r`n") != "")
        SendContentText := RTrim(d.body, "`r`n")
    ; [섞임 표시] 검토 지적 #16·#17 - 구역이 없을 때의 빈 값(emptyFn)에는 problem이 없으므로 HasOwnProp로 확인 (없으면 "" = 섞임 없음)
    SendMsgProblem := d.HasOwnProp("problem") ? d.problem : ""
    return true
}

; [스크립트 코드 흔적인 줄인지] 검토 지적 #17 (2026-10-22) - ParseSendMessage가 [발송문구] 구역의 줄마다 부름 (줄은 앞뒤 공백을 지운 것)
;  반환: 코드 종류 이름 (경고 문구용) / 아니면 ""
;  - 오탐을 줄이려고 코드에만 나오는 모양만 봄 (한글 안내 문구·URL·전화번호 줄은 해당 없음):
;    · '#Requires AutoHotkey' 줄 (코드 파일 첫 줄)
;    · ';' 뒤에 '='만 20개 이상인 구분 주석 줄 (코드의 '; ======…' - [옵션] 안내의 ';  ===== [옵션] =====' 같은 짧은 줄은 해당 없음)
;    · 'global 이름' 다음에 ':=' / ',' / 줄 끝 (전역 변수 선언 - 영문 소문자 global + 영문 이름일 때만)
;    · 영문·숫자 키 이름(앞에 ~ * $ ! ^ + # < > 붙을 수 있음) 바로 뒤 '::' 로 시작하는 단축키 줄 (예: F1:: / $F8:: / ~*Esc::)
SettingsCodeTrace(line) {
    if (line == "")
        return ""
    c1 := SubStr(line, 1, 1)
    if (c1 == "#" && RegExMatch(line, "i)^#Requires\s+AutoHotkey"))
        return "#Requires AutoHotkey"
    if (c1 == ";" && RegExMatch(line, "^;\s*={20,}\s*$"))
        return "'; =====' 구분 주석"
    if (c1 == "g" && RegExMatch(line, "^global\s+[A-Za-z_]\w*\s*(?::=|,|$)"))
        return "global 선언"
    if (InStr(line, "::") && RegExMatch(line, "^[~*$!^+#<>]*[A-Za-z0-9_]+(?:\s+&\s+[~*$]*[A-Za-z0-9_]+)?(?:\s+up)?::"))
        return "단축키 줄"
    return ""
}

; ---------- [이력셋] (구역이 비어 있으면 기본 템플릿 사용) ----------
;  (v6: 옛 숫자 머리줄 [1]~[12] -> [F1]~[F12] 자동 변환은 뺌 - 설정 파일은 [F1] 형식만 사용, 숫자 머리줄은 '선택할 수 없는 단축키' 경고)
;  - [알 수 없는 태그 경고] 개선사항 9번 ③ (2026-10-22 사용자 요청: 추천대로) - 이력셋 하나를 다 읽을 때마다 붙여 넣을 본문의 {…} 태그를 검사
;    ApplyTemplateVars가 바꾸지 않는 태그({고객} 같은 오타)는 'n번째 이력셋 [F3]: {고객}은 알 수 없는 태그라 글자 그대로 붙습니다 (쓸 수 있는 태그: …)'
;    (기존: 경고 없이 이력에 '{고객}' 글자가 그대로 붙음 / 확인창 안내 - ConfigNotice)
;    - 한글·영문 글자만 든 태그만 검사 (일반 중괄호 문구 {1}·{ 예시 }·{a-b} 등 오탐 줄임 - TemplateTagWarning)
;    - 붙여 넣는 동작은 그대로 / 붙인 뒤 '값이 비어 있음' 툴팁은 넣지 않음 (팝업이 이미 (계약번호)/(비어있음)을 보여 줌)
ParseHistoryTemplates(fileText) {
    result := Map(), warnings := []
    currentKey := "", currentTitle := "", currentBody := "", isFirstBodyLine := true
    lineNo := 0, orphanWarned := false
    tplNo := 0   ; 몇 번째 이력셋인지 (머리줄 순서 - 태그 경고 안내용)

    Loop Parse, fileText, "`n", "`r" {
        lineNo++
        line := A_LoopField
        trimmed := Trim(line)

        ; 주석 라인만 건너뜀 (빈 줄은 사용자 줄바꿈 의도이므로 유지)
        if (SubStr(trimmed, 1, 1) == "#" || SubStr(trimmed, 1, 1) == ";")
            continue

        ; [F1], [F2] 등의 단축키 헤더 라인 파싱
        if (SubStr(trimmed, 1, 1) == "[" && (closeIdx := InStr(trimmed, "]"))) {
            keyPart := StrUpper(Trim(SubStr(trimmed, 2, closeIdx - 2)))

            ; 단축키가 1~3자이고 한글이 없을 때만 헤더로 판별 (본문 내 [효성] 등 오인식 방지)
            if (StrLen(keyPart) <= 3 && !RegExMatch(keyPart, "[\x{AC00}-\x{D7A3}]")) {
                if (currentKey != "") {
                    b := Trim(currentBody, "`r`n")
                    result[currentKey] := { title: currentTitle, body: (b == "" ? currentTitle : b) }
                    if ((tw := TemplateTagWarning(tplNo, currentKey, result[currentKey].body)) != "")   ; 알 수 없는 태그 (개선사항 9번 ③)
                        warnings.Push(tw)
                }
                tplNo++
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
        if ((tw := TemplateTagWarning(tplNo, currentKey, result[currentKey].body)) != "")   ; 알 수 없는 태그 (개선사항 9번 ③)
            warnings.Push(tw)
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

        ; 탭 구분은 줄 끝 탭을 지우지 않은 줄로 나눔 (Trim이 끝 탭까지 지우면 마지막 칸(제품소위치)을 비운 줄의 열이 밀려
        ;  제품중위치 값이 제품소위치로 읽히던 문제 방지 - 예: "상냉장<탭>냉장고<탭>2<탭>" = 제품중위치 2, 제품소위치 빈 칸(1))
        if InStr(line, "`t")
            parts := StrSplit(RTrim(LTrim(A_LoopField), " "), "`t")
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

        ; 위치 열 읽기: 1 이상의 숫자가 아니면 1로 처리 + 경고 (빈 칸은 경고 없이 1)
        PosCol(i, label) {
            v := Trim(parts[i])
            if (v != "" && !ToIndex(v, 0))
                warnings.Push(lineNo "번째 줄(" k "): " label " '" v "'가 1 이상의 숫자가 아니어서 1로 처리합니다")
            return ToIndex(v, 1)
        }
        if (parts.Length >= 4) {
            ; 4열: 제품군, 검색단어, 제품중위치, 제품소위치
            midIdx := PosCol(3, "제품중위치")
            subIdx := PosCol(4, "제품소위치")
        } else if (parts.Length == 3) {
            ; 3열: 제품군, 검색단어, 제품소위치
            subIdx := PosCol(3, "제품소위치")
        }

        if (result.Has(k))
            warnings.Push(lineNo "번째 줄: 제품군 '" k "'이(가) 중복되어 아래쪽 값을 사용합니다")
        result[k] := { mid: midCat, midIndex: midIdx, subIndex: subIdx }
    }
    if (result.Count == 0)   ; 문구 고침: 개선사항 9번 ② - 매핑이 0개면 F2가 세일즈포스 입력 전에 멈춤 (예전: '기본 정수기로 검색됩니다')
        warnings.Push("읽을 수 있는 매핑이 없습니다 (고칠 때까지 F2는 세일즈포스 입력 전에 멈춥니다)")
    return { data: result, warnings: warnings }
}

ApplyProductMap(data) {
    global ProductMap
    ProductMap := data
    return true
}

; ---------- [옵션] (선택 구역 - 없으면 경고 없이 기본값) ----------
; 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - 사용자가 바꿔 볼 만한 값만 HK_설정.txt [옵션] 구역의 '키 = 값' 줄로 조정
;  - 키 목록·기본값·범위는 OptionSpecs 한 곳 (기본값 = 예전 코드 값 그대로 / 전역 변수의 처음 값과 같게 둘 것)
;  - 서랍 판정 기준선·AI 추천 영역·위치 기준은 업무 PC 실측 안전 기준이라 옵션으로 빼지 않음 (잘못 바꾸면 엉뚱한 곳을 누르거나 매번 멈춤)
;  - 업무.txt 위치('업무파일')는 넣지 않음: 경로에서 만든 파일 이름(WorkFileName)으로 메모장 창·탭을 찾고 안내 문구도 '업무.txt'로 고정이라
;    실행 중 바꾸면 기록이 두 파일로 갈라지거나 메모장을 못 찾을 수 있음
;  - hud_config.ini는 합치지 않음 (스크립트가 자주 쓰는 상태 파일 - 로그 켜기/끄기만 [옵션] 줄이 있으면 우선)
;  - 적용 시점 (파일을 다시 읽을 때 - 시작·작업 시작(BeginMacro)·팝업 띄울 때(PopupManager.Show)):
;    팝업 투명도 = 다음 팝업부터 / HUD 투명도 = 바로 HUD에 / 추천 대기 = 다음 감시부터 / 기본 검색어 = 다음 F2부터
;    / 로그 켜기·끄기 = 바로 / 로그 보관일 = 다음 정리(스크립트 시작·F12 새로고침) 때
;    ※ '바로'는 다시 읽은 그때 바로라는 뜻 - 파일을 저장한 순간이 아님 (타이머로 감시하지 않고, F8로 HUD를 다시 켤 때(SetHudVisible)도 다시 읽지 않음)
;      -> 저장 뒤 다음 F키 작업·팝업 때 바뀜 (머리말 [옵션] 설명도 이 기준으로 고침 - 검토 지적 #21 2026-10-22)
;  - kind: "num" (정수, min~max 범위 - 밖이면 경고 후 기본값) / "text" (빈 값이면 기본) / "onoff" (켜기·끄기)
;    (범위 밖 숫자: 예전엔 범위 끝 값으로 맞춤 -> 개선사항 2-3 '값이 이상하면 기본값'대로 기본값 - 검토 지적 #22 2026-10-22)
OptionSpecs() {
    static specs := [
        { key: "팝업투명도", kind: "num",   def: 225,      min: 120, max: 255 },   ; PopupManager.Alpha
        { key: "HUD투명도",  kind: "num",   def: 170,      min: 60,  max: 255 },   ; HudAlpha
        { key: "추천대기초", kind: "num",   def: 20,       min: 5,   max: 120 },   ; RecommendWaitSec (초)
        { key: "기본검색어", kind: "text",  def: "정수기" },                        ; DefaultSearchTerm
        { key: "로그",       kind: "onoff", def: "" },                              ; LogEnabled (줄이 없으면 hud_config.ini [Debug] Log)
        { key: "로그보관일", kind: "num",   def: 14,       min: 1,   max: 365 } ]  ; LogKeepDays (일)
    return specs
}

; [옵션] 구역 읽기 -> { data: Map(키 -> 값), warnings }
;  - '# '·';'로 시작하는 줄과 빈 줄은 무시 / 키는 띄어 쓰기·영문 대소문자를 무시 ('팝업 투명도'·'hud투명도'도 같은 키)
;  - 모르는 키·'=' 없는 줄은 무시하고 경고 / 숫자가 아닌 값은 경고 후 기본값 / 범위 밖 숫자도 경고 후 기본값 (검토 지적 #22 2026-10-22 - 예전: 범위 끝 값)
;  - '로그' 값이 켜기·끄기가 아니면 경고 후 그 줄이 없는 것처럼 (hud_config.ini 값)
;  - 경고 문구의 값은 20자까지만 (설정 파일 글자 - 고객 정보 아님)
ParseOptions(text) {
    data := Map(), warnings := []
    lookup := Map(), lookup.CaseSense := "Off"   ; 'hud투명도'처럼 영문 대소문자를 달리 써도 같은 키
    keyList := ""
    for s in OptionSpecs() {
        lookup[s.key] := s
        keyList .= (keyList != "" ? ", " : "") s.key
    }
    Short(str) => (StrLen(str) > 20) ? SubStr(str, 1, 20) "…" : str   ; 경고에 넣을 값은 20자까지
    lineNo := 0
    Loop Parse, text, "`n", "`r" {
        lineNo++
        line := Trim(A_LoopField)
        if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
            continue
        if !(eqPos := InStr(line, "=")) {
            warnings.Push(lineNo "번째 줄: '키 = 값' 형식이 아니어서 무시했습니다")
            continue
        }
        k := RegExReplace(Trim(SubStr(line, 1, eqPos - 1)), "\s+")   ; 띄어 쓰기 무시
        v := Trim(SubStr(line, eqPos + 1))
        if !lookup.Has(k) {
            warnings.Push(lineNo "번째 줄: 알 수 없는 옵션 '" Short(k) "'은(는) 무시했습니다 (쓸 수 있는 키: " keyList ")")
            continue
        }
        s := lookup[k]
        if data.Has(s.key)
            warnings.Push(lineNo "번째 줄: " s.key " 줄이 중복되어 아래쪽 값을 사용합니다")
        switch s.kind {
            case "num":
                if !RegExMatch(v, "^[+-]?\d+$") {   ; 정수만 (예: '20초'·'0.5'·빈 값 -> 기본값)
                    warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'이(가) 정수가 아니어서 기본값 " s.def "을(를) 씁니다")
                    data[s.key] := s.def
                    continue
                }
                ; 자릿수가 아주 많은 수는 Integer()가 넘쳐 엉뚱한 값이 될 수 있어 부호 쪽 범위 밖으로 봄
                n := (StrLen(LTrim(v, "+-")) > 9) ? ((SubStr(v, 1, 1) == "-") ? s.min - 1 : s.max + 1) : Integer(v)
                ; 범위 밖이면 기본값 (검토 지적 #22 2026-10-22 - 문서 2-3 '값이 이상하면 기본값'대로 / 예전: 범위 끝 값으로 맞춤 - 예: 팝업투명도 50 -> 120)
                ;  - 숫자가 아닌 값과 같은 처리 (기본값 + 경고) / 아주 큰 수(위 9자리 넘음)도 범위 밖이라 기본값
                if (n < s.min || n > s.max) {
                    warnings.Push(lineNo "번째 줄: " s.key " " Short(v) "은(는) 범위(" s.min "~" s.max ") 밖이라 기본값 " s.def "을(를) 씁니다")
                    n := s.def
                }
                data[s.key] := n
            case "text":
                data[s.key] := (v != "") ? v : s.def   ; 빈 값이면 기본값 (경고 없음)
            case "onoff":
                if RegExMatch(v, "i)^(켜기|켬|켜짐|on|1|true)$")
                    data[s.key] := true
                else if RegExMatch(v, "i)^(끄기|끔|꺼짐|off|0|false)$")
                    data[s.key] := false
                else {
                    warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) '켜기'·'끄기'가 아니어서 무시하고 hud_config.ini 설정을 따릅니다")
                    if data.Has(s.key)
                        data.Delete(s.key)
                }
        }
    }
    return { data: data, warnings: warnings }
}

; [옵션] 값 하나: 구역에 있으면 그 값, 없으면 OptionSpecs의 기본값 ('로그'의 기본값 ""은 ApplyOptions가 hud_config.ini 값으로 처리)
OptionValue(data, key) {
    if data.Has(key)
        return data[key]
    for s in OptionSpecs() {
        if (s.key = key)
            return s.def
    }
    return ""
}

; [옵션 키 줄인지] 검토 지적 #16 (2026-10-22) - 한 줄이 [옵션] 키로 시작하는 '키 = 값' 줄이면 그 키 이름(OptionSpecs의 표기), 아니면 ""
;  - 키 비교는 ParseOptions와 같은 기준 ('=' 앞 글자에서 띄어 쓰기를 지우고, 영문 대소문자 무시 - '팝업 투명도 = 225'·'hud투명도=170'도 해당)
;  - '#'·';'로 시작하는 줄(주석 - 머리말 예시처럼 ;를 못 지운 줄 포함)·빈 줄·'=' 없는 줄은 해당 없음 (그런 줄은 어느 구역에서도 쓰이지 않음)
;  - 쓰는 곳: ParseSendMessage(발송문구에 섞인 옵션 줄) / StrayOptionLinesNote([옵션] 구역 줄 없이 옵션 줄만 있음)
OptionLineKey(line) {
    line := Trim(line)
    if (line == "" || SubStr(line, 1, 1) == "#" || SubStr(line, 1, 1) == ";")
        return ""
    if !(eqPos := InStr(line, "="))
        return ""
    k := RegExReplace(Trim(SubStr(line, 1, eqPos - 1)), "\s+")
    if (k == "")
        return ""
    for s in OptionSpecs() {
        if (s.key = k)   ; '=' 비교는 영문 대소문자 무시 (ParseOptions의 lookup.CaseSense "Off"와 같음)
            return s.key
    }
    return ""
}

; [구역 줄 없이 옵션 줄만 있음 경고] 검토 지적 #16 (2026-10-22) - ConfigFile.Load가 [옵션] 구역을 못 찾았을 때만 부름 (파일이 바뀌었을 때만 - 평소 0ms)
;  반환: 경고 문구 1건 / 옵션 키 줄이 없으면 ""
;  - 구역 표시 줄 판정은 ExtractSettingsSection과 같은 정규식 (첫 구역 줄 앞인지 뒤인지 나누려고)
;  - 첫 구역 줄 뒤에 있으면: 다른 구역(대개 발송문구 본문 - 그쪽은 ParseSendMessage가 따로 경고하고 F3를 멈춤)에 들어감
;  - 모두 첫 구역 줄 앞에 있으면: 어느 구역에도 들어가지 않고 무시됨 (머리말 안내대로 맨 위에 붙였는데 구역 줄만 틀린 경우)
;  - 어느 쪽이든 옵션은 기본값으로 동작 (데이터 처리는 그대로 - 경고만) / 문구에는 첫 키 이름과 줄 수만 (값은 넣지 않음)
StrayOptionLinesNote(fileText) {
    seenSection := false, inSecCnt := 0, topCnt := 0, firstKey := ""
    Loop Parse, fileText, "`n", "`r" {
        if !InStr(A_LoopField, "=")   ; 빠른 거르기 ('='가 없는 줄은 구역 줄도 옵션 줄도 아님)
            continue
        if RegExMatch(A_LoopField, "^\s*=====\s*\[(.+?)\]\s*=====\s*$") {
            seenSection := true
            continue
        }
        if ((k := OptionLineKey(A_LoopField)) == "")
            continue
        if (firstKey == "")
            firstKey := k
        if (seenSection)
            inSecCnt++
        else
            topCnt++
    }
    total := inSecCnt + topCnt
    if (!total)
        return ""
    fix := " 옵션 줄들 바로 위에 '===== [옵션] =====' 줄을 넣어 주세요 (파일 맨 위, 첫 '===== [제품매핑] =====' 줄 위 / 줄 맨 앞 ';'와 '=' 개수 확인)."
    if (inSecCnt)
        return "'===== [옵션] =====' 줄이 없어 옵션 줄(" firstKey " 등 " total "줄)이 다른 구역에 들어갔습니다. 옵션은 기본값으로 동작합니다." fix
    return "'===== [옵션] =====' 줄이 없어 맨 위의 옵션 줄(" firstKey " 등 " total "줄)이 적용되지 않았습니다. 옵션은 기본값으로 동작합니다." fix
}

; [옵션] 적용 (ConfigFile.Load가 [옵션] 구역을 다시 읽을 때마다 - 구역이 없으면 빈 Map = 모두 기본값)
;  - 값이 바뀌었을 때만 실행 로그 1줄 'CFG  [옵션] 적용: …' (처음 읽을 때 구역이 없거나 비어 있으면 기록 생략 - 평소 시작 로그를 늘리지 않음)
;  - 로그를 끄는 경우: 적용 줄을 먼저 남기고 끔 / 켜는 경우: 켠 뒤 남김
;    단, 처음 적용(스크립트 시작·F12 새로고침·비상 중지 뒤 새로고침)에서 끄는 경우는 적용 줄도 남기지 않음 (검토 지적 #20 2026-10-22)
;    (예전: 시작할 때 아직 hud_config.ini 값(기본 켜기)이라 '[옵션] 적용 … 로그 끄기' 줄을 쓴 뒤 꺼서, 끄기로 둬도 날마다 로그 파일이 생김)
ApplyOptions(data) {
    global HudAlpha, HudGui, DefaultSearchTerm, RecommendWaitSec, LogEnabled, LogEnabledIni, LogKeepDays
    static lastSummary := ""
    popupA := OptionValue(data, "팝업투명도")
    hudA   := OptionValue(data, "HUD투명도")
    recSec := OptionValue(data, "추천대기초")
    term   := OptionValue(data, "기본검색어")
    keep   := OptionValue(data, "로그보관일")
    logOn  := data.Has("로그") ? data["로그"] : LogEnabledIni   ; '로그' 줄이 없으면 hud_config.ini [Debug] Log 값 (예전처럼)

    PopupManager.Alpha := popupA        ; 다음 팝업부터 (지금 떠 있는 팝업은 그대로 - Show가 띄울 때 적용)
    if (hudA != HudAlpha) {
        HudAlpha := hudA
        if (HudGui != "")               ; HUD에 바로 (숨겨져 있어도 값만 바뀜 - 다시 보일 때 SetHudVisible이 이 값으로)
            try WinSetTransparent(HudAlpha, HudGui)
    }
    RecommendWaitSec  := recSec         ; 다음 감시부터 (StartRecommendWatcher가 RecommendWatchMaxMs로 옮김)
    DefaultSearchTerm := term           ; 다음 F2부터 (GetProductInfo)
    LogKeepDays       := keep           ; 다음 정리 때 (스크립트 시작 시 CleanupOldLogs)

    summary := "팝업투명도 " popupA " · HUD투명도 " hudA " · 추천대기초 " recSec " · 기본검색어 " term
             . " · 로그 " (logOn ? "켜기" : "끄기") (data.Has("로그") ? "" : "(hud_config)") " · 로그보관일 " keep
    first   := (lastSummary == "")      ; 이번이 처음 적용인지 (갱신 전에 잡아 둠 - 검토 지적 #20)
    changed := (summary != lastSummary) && (!first || data.Count > 0)
    lastSummary := summary
    if (changed && logOn)
        LogEnabled := true
    if (changed && (logOn || !first))   ; 처음 적용에서 끄는 경우는 기록하지 않음 (실행 중에 끄는 경우만 지금처럼 적용 줄을 남기고 끔)
        Log("CFG  [옵션] 적용: " summary)
    LogEnabled := logOn                 ; 로그 켜기/끄기는 바로
    return true
}

; [옵션 다시 읽기] 개선사항 2-3 - 시작·작업 시작(BeginMacro)·팝업 띄울 때(PopupManager.Show) 호출
;  - 파일이 바뀌지 않았으면 0ms (ConfigFile 스탬프) / 시작 초기화 전(Configs 미등록)이면 아무것도 안 함
;  - 읽다가 오류가 나도 작업 시작·팝업은 막지 않음 (로그만 - 옵션은 직전 값 그대로)
LoadOptions() {
    global Configs
    if (!IsObject(Configs) || !Configs.HasOwnProp("Option"))
        return
    try Configs.Option.Load()
    catch Any as e
        try Log("CFG  [옵션] 읽기 오류: " e.Message)
}

; [이력셋 치환 태그 목록] 개선사항 9번 ③ (2026-10-22 사용자 요청: 추천대로) - 치환(ApplyTemplateVars)과 알 수 없는 태그 경고(TemplateTagWarning)가 같은 목록을 씀
;  (예전 ApplyTemplateVars 안의 static tagMap·줄바꿈 목록을 그대로 옮김 - 치환 순서·결과 같음)
;  - 값 태그: 태그 -> 세션 값 종류 (contract / product / name / phone)
TemplateValueTags() {
    static tagMap := Map(
        "{계약번호}", "contract", "{contract}", "contract",
        "{제품군}",   "product",  "{product}",  "product",
        "{고객명}",   "name",     "{이름}",     "name",
        "{전화번호}", "phone",    "{인입번호}", "phone")
    return tagMap
}
;  - 줄바꿈 태그 (모두 줄바꿈으로 바뀜)
TemplateEnterTags() {
    static tags := ["{엔터}", "{줄바꿈}", "{enter}", "\n"]
    return tags
}

; 템플릿 본문의 치환 태그를 현재 세션 값으로 변환
ApplyTemplateVars(body) {
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber

    ; 태그 목록은 TemplateValueTags / TemplateEnterTags (개선사항 9번 ③ - 알 수 없는 태그 경고와 같은 목록)
    vals := Map("contract", CurrentContractNo, "product", CurrentProductGroup
              , "name", CurrentCustomerName,   "phone",   CurrentPhoneNumber)

    for tag, key in TemplateValueTags()
        body := StrReplace(body, tag, vals[key])

    ; 명시적 엔터/줄바꿈 태그 치환 지원
    for tag in TemplateEnterTags()
        body := StrReplace(body, tag, "`n")

    return body
}

; [알 수 없는 태그 찾기] 개선사항 9번 ③ - 본문의 {…} 가운데 ApplyTemplateVars가 바꾸지 않는 태그 (처음 나온 순서, 같은 태그는 1번)
;  - 한글·영문 글자만 든 태그만 검사 ({고객}·{Name}) -> {1}·{ 예시 }·{a-b}·{고객 이름} 같은 일반 중괄호 문구는 건너뜀 (오탐 줄임)
;  - 대소문자 무시 (치환의 StrReplace가 대소문자를 가리지 않아 {Contract}도 바뀜)
UnknownTemplateTags(text) {
    static known := 0
    if !known {
        known := Map()
        for tag in TemplateValueTags()
            known[StrLower(tag)] := true
        for tag in TemplateEnterTags()
            known[StrLower(tag)] := true
    }
    out := [], seen := Map(), pos := 1
    while (pos := RegExMatch(text, "\{([A-Za-z\x{AC00}-\x{D7A3}]+)\}", &m, pos)) {
        low := StrLower(m[0])
        if (!known.Has(low) && !seen.Has(low)) {
            seen[low] := true
            out.Push(m[0])
        }
        pos += m.Len[0]
    }
    return out
}

; [쓸 수 있는 태그 안내 문구] 실제 치환 목록에서 만듦 - 예: "{계약번호} {고객명} … {product} / 줄바꿈: {엔터} {줄바꿈} {enter} \n"
TemplateTagHelp() {
    static help := ""
    if (help == "") {
        ko := "", en := "", nl := ""
        for tag in TemplateValueTags() {   ; 한글 태그 먼저, 영문 태그 뒤
            if RegExMatch(tag, "[\x{AC00}-\x{D7A3}]")
                ko .= " " tag
            else
                en .= " " tag
        }
        for tag in TemplateEnterTags()
            nl .= " " tag
        help := Trim(ko) " " Trim(en) " / 줄바꿈:" nl
    }
    return help
}

; [알 수 없는 태그 경고 문구] no번째 이력셋(머리줄 순서) [key]의 붙여 넣을 본문 body에 알 수 없는 태그가 있으면 경고 1줄, 없으면 ""
;  - 예: "2번째 이력셋 [F2]: {고객}은 알 수 없는 태그라 글자 그대로 붙습니다 (쓸 수 있는 태그: …)"
;  - 태그는 3개까지 보이고 나머지는 '외 n개' / 조사(은·는)는 끝 글자 받침으로 (영문이면 '은(는)')
TemplateTagWarning(no, key, body) {
    unknown := UnknownTemplateTags(body)
    if !unknown.Length
        return ""
    list := ""
    for t in unknown {
        if (A_Index > 3) {
            list .= " 외 " (unknown.Length - 3) "개"
            break
        }
        list .= (A_Index > 1 ? ", " : "") t
    }
    lastCh := SubStr(list, -1)
    c := Ord((lastCh == "}") ? SubStr(list, -2, 1) : lastCh)
    josa := (c >= 0xAC00 && c <= 0xD7A3) ? (Mod(c - 0xAC00, 28) ? "은" : "는") : "은(는)"
    return no "번째 이력셋 [" key "]: " list josa " 알 수 없는 태그라 글자 그대로 붙습니다 (쓸 수 있는 태그: " TemplateTagHelp() ")"
}

GetTemplate(key) {
    global HistoryTemplates, CurrentContractNo, CurrentProductGroup
    Configs.History.Load()   ; 파일 변경 시에만 재파싱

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
    global ProductMap, DefaultSearchTerm
    rawName := Trim(rawName)
    if (rawName != "" && ProductMap.Has(rawName))
        return ProductMap[rawName]
    ; 매핑에 없는 제품군: 엑셀 셀/클립보드의 임의 문구일 수 있으므로 unmapped 표시 (로그에는 원문 대신 안내 문구 기록)
    ;  - 제품군이 비었으면 기본 검색어 (기본 '정수기' - [옵션] 기본검색어, 개선사항 2-3)
    return { mid: (rawName != "" ? rawName : DefaultSearchTerm), midIndex: 1, subIndex: 1, unmapped: (rawName != "") }
}

; 실행 로그용 제품군 표기 (매핑에 없는 임의 문구는 기록하지 않음)
ProductLogLabel(prodInfo) => (prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) ? "(매핑 없는 제품군)" : prodInfo.mid

; [제품매핑 이름] 개선사항 6번 ③ (2026-10-22 사용자 요청: 추천대로) - 제품군이 [제품매핑]에 있으면 그 이름(설정 파일의 제품군 칸 그대로), 없으면 ""
;  - GetProductInfo와 같은 찾기 (앞뒤 빈칸 무시) / 엑셀 셀·클립보드의 임의 문구(매핑에 없음)는 돌려주지 않음 -> 안내·로그에 원문이 들어가지 않도록
ProductMapName(rawName) {
    global ProductMap
    rawName := Trim(rawName)
    return (rawName != "" && ProductMap.Has(rawName)) ? rawName : ""
}

; [제품군 칸 점검] 개선사항 6번 ① (2026-10-22 사용자 요청: 넣음 - 숫자·날짜 모양 멈춤만) - F2가 계약번호 셀 오른쪽 칸에서 읽은 값이 제품군이 아닌 것이 확실한지
;  - [제품매핑]에 없고(GetProductInfo의 unmapped) 숫자·공백·하이픈·점·슬래시·콜론만으로 된 값이면 true (예: 20261022 / 2026-10-22 / 010-1234-5678 / 12:30)
;  - 매핑에 있는 이름이면 숫자 모양이어도 false (설정에 적힌 제품군) / 빈 값·매핑에 없는 글자는 false (지금처럼 이름 그대로 검색)
;  - 화면·전역 상태를 바꾸지 않음 (ProductMap만 읽음 - 호출부가 먼저 Configs.Product.Load()) -> 화면 없는 시험으로 확인
;  - [숫자 모양 넓힘] 검토 지적 #29 (2026-10-22) - 쉼표 금액(32,900 / 1,234,000)·퍼센트(12%)·원 표시(₩32,900 / ￦32,900)·전각 숫자(２０２６１０２２)도
;    숫자 모양으로 봄 (예전 정규식은 이 값들을 '제품군'으로 보고 틀린 계약번호 입력 + 약 10초 헛대기 뒤 멈췄음)
;    · 더한 글자: 쉼표(,) / 퍼센트(%) / 원 기호 두 가지(₩ U+20A9, ￦ U+FFE6 - 엑셀 통화 서식을 복사하면 붙음) / 전각 숫자(０-９)
;    · 오탐 방지: 글자(한글·영문)나 다른 기호가 하나라도 있으면 지금처럼 제품군으로 봄 (예: '870L'·'1+1'은 멈추지 않음) / 매핑에 있는 이름은 그대로 제외
;      ('32,900원'처럼 글자가 붙은 금액도 멈추지 않음 - 지금과 같음, 이번 범위 밖)
ProductCellLooksWrong(val) {
    val := Trim(val, " `t`r`n")
    if (val == "")
        return false
    info := GetProductInfo(val)
    return (info.HasOwnProp("unmapped") && info.unmapped && RegExMatch(val, "^[\d０-９\s\-./:,%₩￦]+$")) ? true : false
}

; [제품매핑 위치값 안내] 개선사항 6번 ③ (2026-10-22 사용자 요청: 추천대로) - 제품(중)·(소)를 못 골라 멈출 때 덧붙일 설정 수정 안내
;  - 매핑의 위치값(제품중위치·제품소위치)이 지금 목록 행 수보다 크면 'HK_설정.txt [제품매핑]의 그 줄을 고쳐 주세요' (세일즈포스 목록이 바뀐 경우)
;    (기존: 로그에만 '목록 3행 (필요 7번째)'가 남고 화면 안내는 'N번째 항목을 찾지 못함'뿐이라 설정을 고쳐야 하는지 알 수 없었음)
;  - groupName: ProductMapName 결과 (매핑에 없는 제품군이면 "" -> 안내 없음 / 그때는 위치값이 1이라 이 경우가 생기지 않음)
;  - pos: 매핑의 위치값 / rows: 멈출 때 마지막 목록 스캔(ScanDrawerTreeColumn)의 행 수
;  - fresh: 그 목록이 이번 검색·클릭의 결과로 보이는지 (호출부 판단 - 아니면 다른 제품(직전 고객)의 목록일 수 있어 안내하지 않음)
;  - [조건을 좁힘] 검증 의견 4): 마지막 목록 스캔 성공(lastScanOk) + 열 섞임·스크롤 아님(treeMixed/treeScrolled - 이때는 목록을 비워 행 수가 0)
;    + 0 < 행 수 < 위치값일 때만 -> 스크롤로 0행이 된 경우·스캔 실패·서랍 아래쪽이 잘린 0행에 'HK_설정.txt를 고치라'고 잘못 안내하지 않음
;    (화면 밖 행은 세지 않으므로(ScanDrawerTreeColumn) 문구도 '목록이 바뀌었으면'처럼 조건부)
;  - 「」에는 매핑에 있는 이름만 (설정 파일 값) / 반환: 덧붙일 안내("`n…" 두 줄) 또는 ""
;  - [아래쪽 잘림] 검토 지적 #2 (2026-10-22): 서랍 목록 아래쪽이 화면 밖으로 잘려 일부 행만 보이면(UIAHelper.treeClippedBelow) 안내하지 않음
;    (예전: 9행 중 5행만 보여도 '위치값(7)이 지금 목록 행 수(5)보다 큽니다 … 그 줄을 고쳐 주세요'가 나와,
;     그대로 고치면 이후 F2가 다른 제품을 고를 수 있었음 - 위 주석의 '아래쪽이 잘린 0행'만 막고 일부만 잘린 경우는 못 막았음)
ProductPosHint(groupName, pos, rows, fresh := true) {
    if (groupName == "" || !fresh)
        return ""
    if !(UIAHelper.lastScanOk && !UIAHelper.treeMixed && !UIAHelper.treeScrolled && !UIAHelper.treeClippedBelow && rows > 0 && rows < pos)
        return ""
    return "`n제품군 「" groupName "」의 위치값(" pos ")이 지금 목록 행 수(" rows ")보다 큽니다."
         . "`n세일즈포스 목록이 바뀌었으면 HK_설정.txt [제품매핑]의 그 줄을 고쳐 주세요."
}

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
    static HeldKeys   := Map()   ; 팝업이 뜰 때 이미 누르고 있던 F키 (뗄 때까지 그 키의 자동 반복 입력은 선택으로 쓰지 않음 - PopupHeldKeysTick)
    static BusyCount  := 0       ; 팝업에서 고른 작업이 실행 중인 수 (HandleKey가 fn을 실행하는 동안 1 이상)
    static ActionKey  := ""      ; 그 작업을 고른 키 (예: "F12" - 작업 중 그 키의 자동 반복이 전역 F12(비상 중지)로 가지 않도록)
    static Alpha      := 225     ; 팝업 불투명도 (0 = 완전 투명 ~ 255 = 불투명 / 225 ≈ 88%, 뒤 화면이 살짝 비침 - HUD는 170) - 더 비치게 하려면 숫자를 낮춤
                                 ;  (HK_설정.txt [옵션] 팝업투명도로 바꿀 수 있음 (120~255) - ApplyOptions가 이 값을 바꾸고 다음 팝업부터 적용, 개선사항 2-3)
    ; [팝업이 뜬 시각] 개선사항 1번 검증 의견 2-(c) (2026-10-22 사용자 요청: 추천대로) - 동작은 바꾸지 않고 로그만
    ;  - Show가 팝업 창을 화면에 띄운 직후의 A_TickCount (0 = 지금 열린 팝업 없음 - Close에서 지움)
    ;  - HandleKey가 선택 키를 처리할 때 'POP  팝업 키 F3 (id=recommend, 뜬 뒤 312ms)'처럼 팝업 id와 뜬 뒤 경과만 한 줄 기록
    ;    -> 업무 PC에서 '팝업이 뜨고 몇 ms 만에 키를 누르는지' 분포를 본 뒤 짧은 입력 유예(0.3~0.5초)와 대상 팝업을 정함 (유예·입력 무시는 아직 넣지 않음)
    ;  - 같은 팝업을 다시 띄우면(ReopenSymptomMenuWhenIdle의 증상 선택 창 다시 열기, 감시·ShowRecommendMenuIfIdle의 추천 메뉴 등)
    ;    Show가 다시 불려 ShownTick도 새로 잡힘 -> 경과는 '마지막으로 뜬 뒤' 기준
    static ShownTick  := 0

    static IsOpen => (this.ActiveId != "" && this.ActiveGui != "")
    ; 팝업에서 고른 작업이 실행 중인지 (팝업은 이미 닫혔지만 그 작업이 창 활성화 등으로 매크로 시작(BeginMacro) 전인 구간 포함)
    ;  -> 통화 연결 기록(WatchSoftphoneCall)·직전 고객 재확인이 그 사이에 끼어들지 않도록
    static Busy => (this.BusyCount > 0)

    static IsActive(id) => (this.IsOpen && this.ActiveId == id)

    static Show(config) {
        id := config.HasOwnProp("id") ? config.id : "popup"

        ; 같은 팝업이 이미 열려 있으면 토글 닫기 (Esc 취소와 같게 onCancel 실행)
        if (this.IsActive(id)) {
            this.Cancel()
            return false
        }

        ; 다른 팝업이 열려 있으면 자동 닫기 (단일 활성 팝업 보장)
        ;  - Esc 취소와 같게 그 팝업의 onCancel을 실행 (예: 증상 선택 팝업 대기 중 Alt+Q -> F2 클립보드 백업 복원·1부 결과 정리
        ;    / 기존: onCancel 없이 닫혀 백업이 남고, 다음 F2가 그사이 복사한 클립보드를 옛 백업으로 덮어씀)
        ;  - onCancel은 새 팝업을 띄운 뒤에 실행 (onCancel의 클립보드 복원이 늦어지는 사이 '팝업 없음'을 보고 타이머가 다른 팝업을 띄우면
        ;    그 창이 정리되지 않고 화면에 남던 문제 방지 - 새 팝업이 떠 있으면 타이머는 기다림)
        prevCancel := this.IsOpen ? this.OnCancel : ""
        this.Close()

        ; [옵션 다시 읽기] 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - [옵션] 팝업투명도를 바꿔 저장했으면 이번 팝업부터 그 값으로
        ;  (파일이 바뀌지 않았으면 0ms / 형식 경고 확인창은 팝업이 닫힌 뒤 - ShowConfigNotice)
        LoadOptions()

        width      := config.HasOwnProp("width")      ? config.width      : 380
        title      := config.HasOwnProp("title")      ? config.title      : "Menu"
        header     := config.HasOwnProp("header")     ? config.header     : ""
        noActivate := config.HasOwnProp("noActivate") ? config.noActivate : true
        posOpt     := config.HasOwnProp("posOpt")     ? config.posOpt     : "Center"
        footer     := config.HasOwnProp("footer")     ? config.footer     : "[Esc] 취소 / 닫기"

        opt := "+AlwaysOnTop -Caption +Border +ToolWindow" (noActivate ? " +E0x08000000" : "")
        g := Gui(opt, title)
        ; [창 닫기 = 취소] Alt+F4 등으로 팝업 창을 닫으면 Esc 취소와 같게 처리 (OnGuiClose)
        ;  - 기본 동작은 창만 숨겨, 보이지 않는 팝업이 '열림'으로 남아 다음 F1~F4가 그 팝업의 선택으로 실행되던 문제 방지
        ;    (포커스를 받는 증상 선택 팝업(noActivate: false)에서 실제로 생김 - 이전 고객 정보로 F2 2부가 실행될 수 있었음)
        g.OnEvent("Close", (gObj, *) => PopupManager.OnGuiClose(gObj))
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

        ; [누르고 있던 F키 무시] 팝업을 연 F키(또는 팝업이 뜰 때 이미 누르고 있던 F키)는 뗄 때까지 선택으로 쓰지 않음
        ;  - 키를 길게 누르면 자동 반복 입력이 방금 열린 팝업의 같은 번호 항목을 바로 실행하던 문제 방지
        ;    (예: F3 길게 -> 발송 문구 [F3] '미포함(보내기 + 변수삭제)' 입력·발송 / F4 길게 -> 이력셋 [F4] 붙여넣기 / 추천 선택 F1 길게 -> 이력셋 [F1] 붙여넣기)
        ;  - 30ms마다 실제 키 상태를 확인해 뗀 키는 목록에서 뺌 (PopupHeldKeysTick) -> 한 번 뗐다 다시 누르면 평소처럼 선택
        this.HeldKeys := Map()
        Loop 12 {
            if GetKeyState("F" A_Index, "P")
                this.HeldKeys["F" A_Index] := true
        }
        if (this.HeldKeys.Count)
            SetTimer(PopupHeldKeysTick, 30)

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
        this.ShownTick := A_TickCount          ; 팝업이 화면에 뜬 시각 (개선사항 1번 2-(c) - HandleKey 로그용, 동작에는 쓰지 않음)
        try WinSetTransparent(this.Alpha, g)   ; 반투명 (Alpha - 255면 기존과 같은 불투명 / 실패해도 팝업은 그대로 동작)
        if (prevCancel != "")      ; 바꾼(닫은) 팝업의 onCancel (위 설명)
            prevCancel()
        return true
    }

    static Close() {
        g := this.ActiveGui
        this.ActiveId   := ""
        this.ActiveGui  := ""
        this.KeyMap     := Map()
        this.ToggleKeys := Map()
        this.OnCancel   := ""
        this.HeldKeys   := Map()
        this.ShownTick  := 0            ; 뜬 시각도 지움 (개선사항 1번 2-(c) - 다음 팝업의 경과에 옛 시각이 쓰이지 않도록)
        if (g != "") {
            try g.Destroy()
        }
    }

    ; 팝업 창이 닫힘(Alt+F4 등) -> 지금 열려 있는 팝업이면 Esc 취소와 같게 처리 (onCancel 실행 + 창 없앰)
    static OnGuiClose(gObj) {
        if (this.ActiveGui == gObj)
            this.Cancel()
        else
            try gObj.Destroy()        ; 이미 바뀐 예전 팝업 창 (보통 없음)
        return true                   ; 기본 동작(창 숨기기) 생략 - 창은 위에서 없앰
    }

    static HandleKey(k) {
        if (!this.IsOpen)
            return false
        keyStr := StrUpper(String(k))

        if (this.HeldKeys.Has(keyStr))   ; 팝업이 뜰 때부터 누르고 있던 키의 자동 반복 입력 -> 무시 (키를 뗀 뒤 다시 눌러야 선택)
            return true

        if (this.KeyMap.Has(keyStr)) {
            fn := this.KeyMap[keyStr]
            ; [선택 키 로그] 개선사항 1번 검증 의견 2-(c) (2026-10-22 사용자 요청: 추천대로) - 동작은 바꾸지 않고 로그 1줄만
            ;  - 팝업 id와 뜬 뒤 경과 ms만 기록 (항목 이름·고객 정보는 남기지 않음) - 예: POP  팝업 키 F3 (id=recommend, 뜬 뒤 312ms)
            ;  - 경과는 키를 받은 지금 계산 (Close가 ShownTick을 지우고 창을 없애는 시간이 섞이지 않도록 닫기 전에) / 기록은 닫은 뒤
            ;  - 경과가 1,000,000ms 이상이면 초 단위 (FmtMs - 7자리 숫자는 Log의 MaskDigits가 가림)
            ;  - ShownTick이 0이면(Show가 창을 띄우기 전에 끼어든 키) '뜬 시각 모름'
            ;  - 팝업을 뜨게 한 키를 누르고 있어 무시된 자동 반복(HeldKeys)·토글 닫기 키는 선택이 아니므로 기록하지 않음
            ;  - [기록 위치] 검토 지적 #34 (2026-10-22): 기록(파일 쓰기)은 Busy를 켠 뒤 try 안에서
            ;    (예전: 닫기 -> 기록 -> Busy 순서라, 보안 프로그램 검사로 쓰기가 15ms를 넘기면 '팝업 닫힘 + Busy 아님' 틈에
            ;     통화 연결 기록·직전 고객 재확인 타이머가 끼어들 수 있었음 -> 닫기 바로 다음에 Busy를 켜 틈을 예전처럼 좁게)
            ;    try 안: 기록에서 어떤 일이 생겨도 finally가 Busy를 되돌림 (Busy가 켜진 채 남으면 통화 연결 기록이 계속 미뤄짐)
            popId := this.ActiveId
            popAge := this.ShownTick ? ("뜬 뒤 " FmtMs(A_TickCount - this.ShownTick)) : "뜬 시각 모름"
            this.Close()
            this.BusyCount += 1   ; 고른 작업이 끝날 때까지 '작업 중' 표시 (Busy)
            prevKey := this.ActionKey, this.ActionKey := keyStr
            try {
                Log("POP  팝업 키 " keyStr " (id=" popId ", " popAge ")")   ; 닫은 뒤 기록 (내용·순서 같음 - 위치만 Busy 뒤로)
                fn()
            } finally {
                this.BusyCount -= 1
                this.ActionKey := prevKey
            }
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

; [팝업을 연 F키 떼기 확인] PopupManager.HeldKeys에서 실제로 뗀 키를 뺌 (30ms 주기, 모두 떼면 멈춤)
;  - 팝업이 닫히거나 다른 팝업으로 바뀌면 HeldKeys가 새 목록이 되므로 그 목록 기준으로 계속 확인
PopupHeldKeysTick() {
    held := PopupManager.HeldKeys
    for k in held.Clone()
        if !GetKeyState(k, "P")
            held.Delete(k)
    if (!held.Count)
        SetTimer(PopupHeldKeysTick, 0)
}

; 루프 변수 캡처 방지용 클로저 바인딩 헬퍼
BindAction(fn, args*) => (*) => fn(args*)

; ==========================================================
; [4번 기능 (F4)] 이력셋 템플릿 & 상담 세션 변수 통합 다크 팝업 (F1 ~ F12 지원)
; ==========================================================
ShowHistoryMenu() {
    global PrevHwnd, HistoryTemplates, IsMacroRunning, IsConfirming
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName, CurrentPhoneNumber

    ; 매크로 진행 중(F4) 이력셋 팝업 차단 -> 다음 F키가 세일즈포스에 템플릿을 붙여넣는 사고 방지
    ;  (확인창·안내창이 떠 있는 동안도 차단)
    if (IsMacroRunning || IsConfirming)
        return

    if PopupManager.IsActive("history") {
        PopupManager.Close()
        return
    }

    Configs.History.Load()   ; 파일 변경 시에만 재파싱 (미변경 시 0ms)

    PrevHwnd := WinActive("A")   ; 이력셋·변수 붙여넣기 대상 작업 창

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
    ; 변수 단축키: F1~F12 중 이력셋이 쓰지 않는 키를 가장 큰 이력셋 번호 다음부터 차례로, 모자라면 앞쪽 빈 번호로 배정
    ;  (기존: 가장 큰 번호 다음부터 무조건 이어 붙여, 이력셋이 9개 이상이거나 F10~F12를 쓰면 변수 키가 F13 이후로 밀려 누를 수 없었음)
    ;  - 이력셋이 F1~F4뿐인 평소 설정은 기존과 같은 F5~F8 / 빈 키가 4개보다 적으면 남는 변수는 단축키 없이 표시만
    freeKeys := []
    for pass in [1, 2] {
        Loop 12 {
            n := A_Index
            if ((pass == 1) ? (n > maxTplNum) : (n <= maxTplNum)) && !shown.Has("F" n)
                freeKeys.Push("F" n)
        }
    }

    rows.Push({ gap: 6 })
    rows.Push({ section: "=== 📌 상담 세션 변수 입력 / 초기화 ===", stepY: 26 })

    dispName  := CurrentCustomerName != "" ? CurrentCustomerName : "(비어있음)"
    dispPhone := CurrentPhoneNumber  != "" ? CurrentPhoneNumber  : "(비어있음)"
    dispNo    := CurrentContractNo   != "" ? CurrentContractNo   : "(비어있음)"

    varKeys := []
    for idx, act in varActions {
        k := (idx <= freeKeys.Length) ? freeKeys[idx] : ""
        label := (k != "") ? "[" k "]" : "[ - ]"   ; 빈 키가 없으면 단축키 없이 표시만 (선택 불가)
        if (k != "")
            varKeys.Push(k)
        Switch act {
            Case "name":
                rows.Push({ key: k, text: label "   이름     : " dispName,  stepY: 26, action: BindAction(VarPick, "name") })
            Case "phone":
                rows.Push({ key: k, text: label "   전화번호 : " dispPhone, stepY: 26, action: BindAction(VarPick, "phone") })
            Case "no":
                rows.Push({ key: k, text: label "   계약번호 : " dispNo,    stepY: 26, action: BindAction(VarPick, "no") })
            Case "reset":
                rows.Push({ key: k, text: label "  🧹 변수삭제 (전체 초기화)", color: "FF8A80", stepY: 26, action: BindAction(VarPick, "reset") })
        }
    }

    ; 바닥글: 이력셋·변수 모두 실제로 배정된 키로 표시 (이어진 번호면 "F5~F8", 아니면 "F1·F2·F10"처럼 나열, 없으면 생략)
    ;  (기존: 이력셋을 'F1~가장 큰 번호' 범위로 표시 -> 사이 빈 번호를 변수가 쓰면 두 범위가 겹쳐 보였음 / 평소 설정 F1~F4 + F5~F8은 기존과 같은 표시)
    tplKeys := []
    Loop 12 {
        if shown.Has("F" A_Index)
            tplKeys.Push("F" A_Index)
    }
    footerTpl := (tplKeys.Length) ? "[" FKeyListText(tplKeys) "] 이력셋" : ""
    footerVar := (varKeys.Length) ? "[" FKeyListText(varKeys) "] 변수" : ""
    footerStr := (footerTpl != "" ? footerTpl "  |  " : "") (footerVar != "" ? footerVar "  |  " : "") "[Esc] 닫기"

    PopupManager.Show({
        id: "history",
        title: "이력셋 & 상담 변수",
        header: "=== 📋 이력셋 템플릿 선택 ===",
        width: 380,
        footer: footerStr,
        rows: rows
    })
}

; F키 목록 표시 글자 ("F5","F6","F7","F8" -> "F5~F8" / "F1","F2","F10" -> "F1·F2·F10" / 하나면 그대로) - 이력셋 팝업 바닥글용
FKeyListText(keys) {
    isRun := (keys.Length >= 2)
    for i, k in keys
        if (i > 1 && Integer(SubStr(k, 2)) != Integer(SubStr(keys[i - 1], 2)) + 1)
            isRun := false
    if (isRun)
        return keys[1] "~" keys[keys.Length]
    s := ""
    for k in keys
        s .= (A_Index > 1 ? "·" : "") k
    return s
}

; 이력셋 붙여넣기 (빈 템플릿이면 아무것도 하지 않음) - 대기 시간은 v5 이력셋 붙여넣기와 같음 (아래 PasteToWorkWindow 참고)
PasteHistoryTemplateKey(keyStr) {
    text := GetTemplate(keyStr)
    if (text != "")
        PasteToWorkWindow(text, "이력셋", 50, 100, 150, 80)
}

; ==========================================================
; [상담 세션 변수 헬퍼 (F4 통합 팝업 연동)]
;  - 이름/전화번호/계약번호 붙여넣기 (값이 비어 있으면 안내만) / 변수삭제
;  - 대기 시간은 v5 변수 붙여넣기와 같음 (아래 PasteToWorkWindow 참고)
; ==========================================================
VarPick(which) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentContractNo
    if (which == "reset") {
        ResetSessionVariables()
        Tip("🧹 상담 세션 변수가 모두 삭제되었습니다!", 2000)
        WaitSelectKeysUpAbsorb("변수삭제")
        return
    }
    text := (which == "name") ? CurrentCustomerName : (which == "phone") ? CurrentPhoneNumber : CurrentContractNo
    if (text == "") {
        Tip("⚠️ 저장된 변수 값이 없습니다.", 1500)
        WaitSelectKeysUpAbsorb("빈 변수 안내")
        return
    }
    PasteToWorkWindow(text, "변수", 30, 50, 80, 0)
}

; [선택 키 떼기 대기 - 붙여넣기 없는 경로] 변수삭제·빈 변수 안내처럼 바로 끝나는 선택에서도 선택 F키를 뗄 때까지 실행 중으로 표시하고 기다림
;  - 붙여넣기 경로(PasteToWorkWindow)와 같은 처리: 키를 계속 누르면 자동 반복이 팝업이 닫힌 상태의 F키(F5 새로고침·F8 일시정지 등)로 이어지던 문제 방지
;    (실행 중 표시 동안 F5~F7·F9~F11은 진행 중 흡수 단축키가, F8은 '진행 중 무시'가, F12는 '고른 키 자동 반복 무시'가 받음)
;  - 다른 작업이 진행 중이면 그냥 끝냄 (그 작업이 이미 실행 중 표시를 켜 둠)
WaitSelectKeysUpAbsorb(name) {
    if !CanStartMacro(true)
        return
    BeginMacro(name)
    try {
        WaitSelectKeysUp()
    } finally {
        EndMacro("완료")   ; 키를 뗄 때까지 기다리기만 하는 작업 (개선사항 5번 ② - 결과 명시)
    }
}

; ==========================================================
; [F3 실행 시] 납부방법 변경 포함 여부 & 변수삭제 통합 선택 팝업 (F1 ~ F4)
;  - [F3]·[F4]는 제목·내용 입력 뒤 '보내기' 단추까지 누르고, 발송이 확인되면 변수삭제 (2026-10-22 사용자 요청 - F3PressSend)
;  - [F1]·[F2]는 기존처럼 입력만 (보내기는 직접)
; ==========================================================
ShowSendOptionMenu() {
    global CurrentProductGroup

    prod := Trim(CurrentProductGroup)
    ; [첫 회색 행 한 줄 유지] 개선사항 2번 검증 의견 1) (2026-10-22 사용자 요청: 추천대로) - 제품군이 길면 잘라 '…'을 붙임
    ;  - PopupManager는 행 높이를 stepY로 고정 -> 글이 두 줄로 접히면 아래 [F1] 행과 겹침
    ;    (글자 칸 340px = 너비 380 - 들여쓰기 20 - 오른쪽 20 / 맑은 고딕 s9 한글 12px: 제품군 없는 문구 약 230px -> 제품군은 7자까지(6자 + '…' 약 315px))
    ;  - 화면 미리보기만 자름 - 실제 발송 문구는 BuildSendContentText가 CurrentProductGroup 원래 값(자르지 않음)으로 만듦
    ;  - [& 표시] 검토 지적 #1 (2026-10-22): 팝업 글 칸(Text)은 '&'를 단축키 밑줄 표시로 먹어 'R&D'가 'RD'로 보임 -> 화면 미리보기만 '&&'로 바꿈
    ;    (자른 뒤에 바꾸므로 글자 수·폭 계산은 그대로 / 실제 발송 문구는 그대로)
    prodPreview := (prod != "" ? StrReplace(FitOneLine(prod, 7), "&", "&&") " " : "") "납부방법 변경 완료 하였습니다."

    PopupManager.Show({
        id: "sendopt",
        title: "발송 문구 선택",
        header: "=== 📨 발송 문구 선택 (F3) ===",
        width: 380,
        footer: "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기",
        onCancel: (*) => Tip("❌ 발송업무 취소됨", 1000),
        rows: [
            { text: "포함 문구: " prodPreview, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
            { key: "F1", text: "[F1]  미포함",                                 color: "4FC3F7", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, false) },
            { key: "F2", text: "[F2]  납부방법 변경 포함",                     color: "81C784", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, false) },
            { key: "F3", text: "[F3]  미포함 (보내기 + 변수삭제)",             color: "FFAB91", stepY: 28, action: (*) => ExecuteStep4_SendMessage(false, true, true) },
            { key: "F4", text: "[F4]  납부방법 변경 포함 (보내기 + 변수삭제)", color: "FF8A80", stepY: 32, action: (*) => ExecuteStep4_SendMessage(true, true, true) }
        ]
    })
}

; ==========================================================
; [증상 선택 다크테마 메뉴 팝업 (F1 ~ F11)]
; 설정 구역 [증상목록] (SymptomList 배열)에서 항목을 자동 생성
;  - 맨 위에 F2 1부 결과 안내 행(고른 제품(중)·(소) 이름 / 매핑 없는 제품군 경고)을 키 없이 표시 (개선사항 2번 - SymptomMenuInfoRows)
;    -> 너비 300 -> 360 (안내 행이 한 줄에 들어가도록 / 증상 행·단축키·바닥글은 그대로)
; ==========================================================
ShowSymptomMenu(ownerHwnd := 0) {
    global SymptomList, Step3Context

    Configs.Symptom.Load()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)

    ; [1부 결과 안내 행] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 키 없는 행이라 F키 배정·선택 동작은 그대로
    ;  - ReopenSymptomMenuWhenIdle(다시 열기)도 같은 Step3Context로 이 함수를 부르므로 다시 열 때도 같은 행이 나옴
    rows := SymptomMenuInfoRows(Step3Context)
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
        width: 360,          ; 개선사항 2번: 300 -> 360 (안내 행 글자 칸 320px = 360 - 들여쓰기 20 - 오른쪽 20)
        noActivate: false,
        footer: "[F1 ~ F" maxItems "] 선택   |   [Esc] 취소 / 닫기",
        onCancel: (*) => (RestoreStep3Clipboard(), Step3Context := {}, Tip("❌ 취소됨 (증상 선택)`n`n" F2ProgText(), 3000)),   ; F2 1부에서 끝낸 단계 함께 표시
        rows: rows
    })
}

; ==========================================================
; [증상 선택 팝업 맨 위 안내 행] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로)
;  - F2 1부가 실제로 고른 제품(중)·(소) 행 이름 + 매핑 없는 제품군 경고를 증상 선택 팝업 맨 위에 키 없는 행으로 보여 줌
;    (증상을 고르면 2부가 AI 추천 -> 증상 검색 -> [저장]까지 확인 없이 진행 -> 저장 전 마지막 결정 지점에서 무엇이 골라졌는지 알아챌 기회를 하나 더 줌
;     / 서랍 제품검색 탭에도 '선택됨'으로 보이지만 팝업만 보고도 알 수 있도록 - 틀리면 Esc로 멈춤)
;  - ctx: Step3Context (1부 결과) - midName·subName(1부가 고른 행 이름), prodInfo(GetProductInfo 결과 - 매핑에 없으면 unmapped = true)
;  - 반환: ShowSymptomMenu가 증상 행 앞에 넣을 행 배열 (모두 key·action 없음 -> KeyMap에 들어가지 않음 / 넣을 행이 없으면 빈 배열)
;  - 회색 행은 ShowSendOptionMenu 첫 행(포함 문구)과 같은 s9 회색(AAAAAA) / 경고는 s9 노란색(FFD54F)
;  - [한 줄 유지] PopupManager는 행마다 글자 칸 너비만 주고(높이 없음) curY를 stepY만큼만 올림 -> 글이 두 줄로 접히면 아래 행과 겹침
;    -> 이름은 FitOneLine으로 잘라 '…'을 붙이고, 여러 줄 경고는 `n으로 직접 나눠 줄 수만큼 stepY를 키움 (줄당 16px + 여유 8px)
;    (팝업 너비 360 -> 글자 칸 320px / 맑은 고딕 s9: 한글 12px, 줄 높이 15px (개발 PC GDI 측정) -> 한 줄 약 25자
;     '(중) ' + 이름 22자(21자 + '…') 약 285px, 경고 첫 줄 '⚠ 「원문 20자」' 약 270px, 둘째 줄 약 290px)
;  - 이름이 없으면(1부 결과에 없음) 그 행은 넣지 않음
;  - 화면 표시만 (로그에는 남기지 않음 - 매핑 없는 제품군 원문은 엑셀 셀·클립보드의 임의 문구일 수 있음)
;  - 원문은 20자까지만 표시 (클립보드·업무.txt에서 온 임의 문구일 수 있음 - 검증 의견 2)
;  - '서랍에서 제품(소)를 직접 고친 뒤 증상 키'는 업무 PC에서 시험한 적이 없어 안내하지 않음 (검증 의견 4) -> 'Esc 후 직접 선택'만
; ==========================================================
;  - [& 표시] 검토 지적 #1 (2026-10-22): 팝업 글 칸(Text)은 '&'를 단축키 밑줄 표시로 먹음 ('R&D'가 'RD'로 보임)
;    -> (중)·(소) 이름과 경고 첫 줄 원문은 FitOneLine으로 자른 뒤 '&'를 '&&'로 바꿈 (자르기는 원래 글자 수 기준 -> 폭 계산 그대로)
;  - [선택 확인 표시] 검토 지적 #3 (2026-10-22): 1부의 행 선택 확인 결과(ctx.midSt·subSt - ClickTreeItemVerified)가
;    1(선택 확인)이 아니면(-1 선택 상태를 읽을 수 없음 / -2 같은 번호 행의 이름이 바뀜) 그 행 끝에 ' (선택 확인 못 함)'
;    (클릭 전에 읽은 이름이라 실제로 그 행이 골라졌는지 확인하지 못한 것 -> 확정된 것처럼 보이지 않도록 / 화면 표시만, 동작은 그대로)
;    · 한 줄 유지: 표시가 붙는 행은 이름을 12자(11자 + '…')까지만 (' (선택 확인 못 함)' 약 100px + '(중) ' + 12자 약 160px < 글자 칸 320px)
;    · 값이 없으면(예전 1부 결과·시험) 표시하지 않음
SymptomMenuInfoRows(ctx) {
    rows := []
    if !IsObject(ctx)
        return rows
    midName := ctx.HasOwnProp("midName") ? Trim(ctx.midName) : ""
    subName := ctx.HasOwnProp("subName") ? Trim(ctx.subName) : ""
    static unsure := " (선택 확인 못 함)"
    midUnsure := (ctx.HasOwnProp("midSt") && ctx.midSt != 1)
    subUnsure := (ctx.HasOwnProp("subSt") && ctx.subSt != 1)
    if (midName != "")
        rows.Push({ text: "(중) " StrReplace(FitOneLine(midName, midUnsure ? 12 : 22), "&", "&&") (midUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
    if (subName != "")
        rows.Push({ text: "(소) " StrReplace(FitOneLine(subName, subUnsure ? 12 : 22), "&", "&&") (subUnsure ? unsure : ""), fontOpt: "s9 norm", color: "AAAAAA", stepY: 20 })
    ; [매핑 없는 제품군 경고] GetProductInfo가 (중)·(소) 모두 1번째 항목을 고른 경우 - 이유와 설정에 넣을 줄 형식을 함께 보여 줌
    ;  - 매핑에 없는 제품군은 prodInfo.mid가 원문 그대로 (검색어로 쓴 값)
    prodInfo := (ctx.HasOwnProp("prodInfo") && IsObject(ctx.prodInfo)) ? ctx.prodInfo : 0
    if (prodInfo && prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) {
        warnLines := [
            "⚠ 「" StrReplace(FitOneLine(prodInfo.HasOwnProp("mid") ? prodInfo.mid : "", 20), "&", "&&") "」",   ; '&' 표시 (검토 지적 #1)
            "제품군은 [제품매핑]에 없어 1번째 항목을 골랐습니다.",
            "다르면 Esc 후 직접 선택하세요.",
            "설정 예: 제품군<탭>검색단어<탭>1<탭>1"
        ]
        warnText := ""
        for ln in warnLines
            warnText .= (A_Index > 1 ? "`n" : "") ln
        if (rows.Length)
            rows.Push({ gap: 4 })
        rows.Push({ text: warnText, fontOpt: "s9 norm", color: "FFD54F", stepY: warnLines.Length * 16 + 8 })
    }
    if (rows.Length)
        rows.Push({ gap: 6 })   ; 안내 행과 아래 증상 행 사이 띄우기
    return rows
}

; [한 줄 표시용 자르기] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 팝업 행 글이 두 줄로 접혀 아래 행과 겹치지 않도록
;  - 줄바꿈·탭은 빈칸으로 바꾸고(엑셀 셀 안 줄바꿈 등), maxLen자를 넘으면 (maxLen - 1)자 + '…' (잘린 끝 빈칸은 지움 - '870L …' 대신 '870L…')
;  - 글자 수 기준: 한글 1자(맑은 고딕 s9 약 12px)가 영문·숫자보다 넓으므로 한글 기준으로 잡은 maxLen이면 영문이 섞여도 넘치지 않음
FitOneLine(s, maxLen) {
    s := Trim(RegExReplace(String(s), "[\r\n\t]+", " "))
    return (StrLen(s) > maxLen) ? RTrim(SubStr(s, 1, maxLen - 1)) "…" : s
}

SelectSymptom(num) {
    global SymptomList, Step3Context, IsMacroRunning, IsConfirming
    if (num < 1 || num > SymptomList.Length)
        return

    selected := SymptomList[num]
    if !(Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
        return
    ; [겹침 방지] 다른 자동화(통화 연결 자동 기록 등)가 진행 중이면 2부를 겹쳐 시작하지 않음
    ;  (2부가 진행 중인 F1을 끊고 창 활성화·클릭·저장을 하면 F1 기록이 빠지거나 엉뚱한 클립보드가 기록될 수 있음)
    ;  -> 증상 선택은 그대로 두고(F2 1부 결과·클립보드 백업 유지) 진행 중인 작업이 끝나면 증상 선택 창을 다시 엶
    if (IsMacroRunning || IsConfirming) {
        Log("F2   다른 자동화 진행 중 -> 증상 입력(2부)을 미루고 끝난 뒤 증상 선택 창 다시 열기")
        Tip("⏳ 다른 자동화가 진행 중이라 증상 입력을 미뤘습니다.`n끝나면 증상 선택 창이 다시 열립니다.", 2500)
        SetTimer(ReopenSymptomMenuWhenIdle, -300)
        return
    }
    ProcessStep3_Part2_Symptom(selected)
}

; [증상 선택 창 다시 열기] SelectSymptom이 미룬 경우 - 진행 중인 작업·다른 팝업·확인창이 끝나면 F2 1부 결과(Step3Context)로 다시 엶
;  - 그 사이 F2를 다시 시작했거나 취소(비상 중지 등)되어 1부 결과가 없어졌으면 열지 않음
ReopenSymptomMenuWhenIdle() {
    global IsMacroRunning, IsConfirming, Step3Context
    if !(Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd)
        return
    if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || A_IsSuspended) {   ; F8 일시정지 중에도 대기 (팝업을 조작할 수 없음)
        SetTimer(ReopenSymptomMenuWhenIdle, -300)
        return
    }
    ShowSymptomMenu(Step3Context.chromeHwnd)
}

; ==========================================================
; [작업 창 붙여넣기] 이력셋·변수 공통 (v5의 PasteTemplateText / PasteVarText를 하나로 합침 - 순서·대기 시간은 그대로)
;  - what: 로그·실행 이름 ("이력셋" / "변수")
;  - relMs: 보조키 해제 뒤 대기 (창 전환 직후 포커스 안착 대기를 겸하므로 항상 대기) - 이력셋 50 / 변수 30
;  - clipMs: 클립보드 주입 후 ^v까지 최소 대기 - 이력셋 100 / 변수 50
;  - actMs: 창을 실제로 전환한 경우 활성화 후 ^v까지 최소 대기 - 이력셋 150 / 변수 80
;  - preMs: 창 전환 전 대기 (팝업 닫힘 후 작업창 포커스 안착 여유) - 이력셋 80 / 변수 0
;  - 대상 창은 F4 팝업을 열 때 기억한 PrevHwnd
; ==========================================================
PasteToWorkWindow(text, what, relMs, clipMs, actMs, preMs) {
    global PrevHwnd, Step4ClipBakText, Step4ClipBakAll
    ; 붙여넣는 동안 실행 중으로 표시 -> 통화 감지 F1(클립보드 사용)이 끼어들지 못하고, Esc 비상 중지 시 원래 클립보드를 되돌림
    if !CanStartMacro()
        return
    BeginMacro(what " 붙여넣기")
    runResult := ""   ; 완료·중단 결과 (개선사항 5번 ② - 멈추는 곳마다 채우고 finally의 EndMacro로 넘김)

    try {
        ; 1) 붙여넣기 전 클립보드 듀얼 백업 (비상 중지가 되돌릴 수 있도록 Step4 백업 변수에 둠)
        Step4ClipBakText := A_Clipboard
        Step4ClipBakAll  := ClipboardAll()

        A_Clipboard := text         ; 2) 클립보드 먼저 주입 -> 등록 여유 대기(clipMs)를 포커스/보조키 정리 시간과 겹침
        ClipWait(0.8)
        clipTick := A_TickCount

        actTick := 0
        if !WinActive("ahk_id " PrevHwnd) {   ; 3) 이력셋 팝업은 포커스를 가져가지 않음(NA) -> 작업창이 이미 활성이면 안착 대기 불필요
            if (preMs)
                Sleep(preMs)        ;    팝업 닫힘 후 작업창 포커스 안착 여유 대기
            ActivateWin(PrevHwnd, 1)
            actTick := A_TickCount
        }

        ReleaseModifiers(relMs, true)                      ; 4) 물리 보조키 완전 해제 (창 전환 직후 포커스 안착 대기를 겸하므로 항상 대기)
        Sleep(Max(0, clipMs - (A_TickCount - clipTick)))   ;    클립보드 주입 후 ^v까지 최소 대기
        if (actTick)                                       ;    창을 실제로 전환한 경우 활성화 후 ^v까지 최소 대기
            Sleep(Max(0, actMs - (A_TickCount - actTick)))

        ; [안전장치] 붙여넣기 직전 원래 작업 창이 활성인지 확인 (다른 창/스크립트 창에 붙여넣기 방지)
        if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
            Log("PASTE 작업 창이 활성 창이 아니어서 " what " 붙여넣기 생략")
            runResult := "중단 - 작업 창이 앞에 없어 붙여넣지 않음"
            RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText, "⚠️ 작업 창이 앞에 있지 않아 붙여넣지 않았습니다.`n붙여넣을 칸을 클릭한 뒤 F4로 다시 선택해주세요.", 3000)
            WaitSelectKeysUp()
            return
        }

        ; 5) 붙여넣기 + 반영 확인 (입력칸 값에 첫 줄이 들어간 것을 확인한 다음 복원 / 기존 고정 350ms는 최소 대기로 유지)
        ;  - [빠른 최소 대기 100ms] 개선사항 4번 B-3 (2026-10-22 사용자 요청: 추천대로): 붙여넣기 전 칸 값을 읽은 경우(preOk)만 최소 대기 100ms
        ;    (확인되는 즉시 끝나 '실행 중' 표시가 빨리 풀림 -> 이어 누른 F3·F4가 '진행 중' 안내로 막히는 일이 줄어듦)
        ;    값을 못 읽은 경우·확인할 수 없는 칸(-1, 메모장 등)은 지금처럼 350ms / 확인 안 됨 때의 0.7초 여유도 그대로
        ;    (preOk 없이 줄이면 거짓 확인 뒤 클립보드가 먼저 복원되고 늦은 ^v가 이전 클립보드를 붙일 수 있음 - PasteAndConfirm 머리 주석)
        res := PasteAndConfirm(text, 350, true, 100)
        ;  - 실행 결과: 확인 안 됨(0)은 '완료(붙여넣기 확인 안 됨)' / 확인할 수 없는 칸(-1, 메모장 등)은 지금처럼 정상 완료로 봄
        runResult := (res == 0) ? "완료(붙여넣기 확인 안 됨)" : "완료"
        ; 6) 이전 클립보드 무손실 안전 복구 (끝내 못 되돌리면 안내)
        RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText, (res == 0) ? "⚠️ 붙여넣기가 확인되지 않았습니다. 입력칸 내용을 확인해주세요." : "", 3000)
        ; 7) 선택 F키를 아직 누르고 있으면 뗄 때까지 대기 (실행 중 표시가 켜진 동안 기다려야 F키 자동 반복이 흡수됨 -> F1 등 본래 기능 재실행 방지)
        WaitSelectKeysUp()
    } finally {
        Step4ClipBakText := "", Step4ClipBakAll := ""   ; 1회성 백업 소각 (Esc 시 과거 백업 오복원 방지)
        EndMacro(runResult)
    }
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
; [실시간 미니 HUD] 드래그 가능한 반투명 플로팅 위젯 (위치 자동 기억 / 포커스를 가져가지 않음)
; ==========================================================
CreateHudGui() {
    global HudGui, HudTextCtrl, HudIniFile, HudAlpha
    if (HudGui != "")
        return

    ; +E0x08000000 (WS_EX_NOACTIVATE): HUD를 클릭·끌어도 HUD가 활성 창이 되지 않음 -> 작업 창(크롬·메모장) 포커스 유지
    ;  (팝업 메뉴와 같은 방식 / 끌어서 옮기기(WM_NCLBUTTONDOWN)와 끝난 뒤 위치 저장(WM_EXITSIZEMOVE)은 그대로)
    HudGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner +E0x08000000", "CounselingHUD")
    HudGui.BackColor := "141414"
    HudGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")

    HudTextCtrl := HudGui.Add("Text", "x8 y6 w424 cWhite Center", "📌 [대기] 상담 정보 없음 (드래그로 이동 가능)")

    ; 드래그 이동(WM_LBUTTONDOWN) & 드래그 완료 시 위치 자동 저장(WM_EXITSIZEMOVE)
    OnMessage(0x0201, OnHudLButtonDown)
    OnMessage(0x0232, OnHudExitSizeMove)

    hudW := 440
    hudH := 32
    hudPxW := Round(hudW * A_ScreenDPI / 96)   ; 실제 표시 크기 (창 크기는 배율만큼 커짐, 배율 100%면 440 x 32)
    hudPxH := Round(hudH * A_ScreenDPI / 96)
    posX := A_ScreenWidth - hudPxW - 145 ; 기본 위치: 화면 우측 상단 윈도우 버튼 왼쪽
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
    ;  - 연결된 모니터 중 하나의 안에 HUD 전체가 들어가면 그대로 (왼쪽 보조 모니터 등 음수 좌표 포함 - 기존: 주 모니터 밖이면 매번 기본 위치로)
    ;  - 어느 모니터에도 다 들어가지 않으면 기존 판정 그대로 (주 모니터 기준으로 가로/세로를 각각 기본 위치로)
    onScreen := false
    try {
        Loop MonitorGetCount() {
            MonitorGet(A_Index, &ml, &mt, &mr, &mb)
            if (posX >= ml && posX + hudPxW <= mr && posY >= mt && posY + hudPxH <= mb) {
                onScreen := true
                break
            }
        }
    }
    if (!onScreen) {
        if (posX < 0 || posX > A_ScreenWidth - hudPxW)
            posX := A_ScreenWidth - hudPxW - 145
        if (posY < 0 || posY > A_ScreenHeight - hudPxH)
            posY := 0
    }

    HudGui.Show("x" posX " y" posY " w" hudW " h" hudH " NoActivate")
    WinSetTransparent(HudAlpha, HudGui)   ; 반투명 다크 글래스 효과 (기본 170 - [옵션] HUD투명도, 개선사항 2-3)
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
    try WinGetPos(&currX, &currY, , , "ahk_id " HudGui.Hwnd)
    catch
        return
    try {
        IniWrite(currX, HudIniFile, "HUD", "X")
        IniWrite(currY, HudIniFile, "HUD", "Y")
    } catch {
        NoteWriteFail("HUD 위치")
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

; [HUD 표시 / 숨김] F8 일시정지와 함께 바뀜 (기존 F7 HUD 토글을 F8에 합침 - 2026-10-21 사용자 요청)
;  - 일시정지 = HUD 숨김 / 가동 = HUD 표시 -> HUD가 보이는지로 자동화 상태를 알 수 있음
;  - 숨길 때 현재 위치 저장 / 다시 보일 때 최신 상담 정보로 갱신 (안내 문구는 F8이 표시)
SetHudVisible(show) {
    global HudGui, HudAlpha
    if (HudGui == "") {
        if (show)
            CreateHudGui()
    } else if (show) {
        HudGui.Show("NoActivate")
        WinSetTransparent(HudAlpha, HudGui)   ; 기본 170 - [옵션] HUD투명도 (개선사항 2-3)
        UpdateHud()
    } else {
        SaveHudPosition()
        HudGui.Hide()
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
    global IsMacroRunning, IsWaitingCall, StaleRecheck, CallWaitBasePhone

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
        if (softNow && IsSoftphoneInCall(softNow) == 1) {   ; 판정 불가(-1)는 아래 일반 경로에서 같은 스캔으로 '통화중'을 다시 판정
            ExtractCustomerInfo(false)
            return
        }
    }

    ; [콜 대기 중 F1 재입력] 자동 감지를 기다리지 않고 즉시 수동 추출 (수동 오버라이드)
    ;  - 마지막 인자 true: 통화 감지를 놓쳤을 수 있는 확실한 신호 -> 추출이 끝날 때 소프트폰 '통화' 표지 후보를 로그에 1번 남김
    ;    (개선사항 7번 ③ 대안 2026-10-22 사용자 요청: 추천대로 - 툴팁 없음, 읽기만 / ExtractCustomerInfo의 manualWait 참고)
    if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true, false, 0, 0, false, true)
        return
    }

    ; 소프트폰 창이 없으면 명확히 안내 후 중단
    softHwnd := GetSoftphoneChromeHwnd()
    if (!softHwnd) {
        MsgBox("⚠️ 소프트폰 창을 찾을 수 없습니다.`n`n[소프트폰 등록 방법]`n1. 소프트폰 크롬 창을 마우스로 클릭하여 활성화`n2. Alt+Q 누름`n3. [F2] 소프트폰 창으로 등록 선택`n`n등록 후 F1을 다시 눌러주세요.", "소프트폰 등록 필요", "Icon!")
        return
    }

    ; 창 활성화(ActivateWin)나 마우스 이동을 일절 하지 않고 100% 백그라운드 UIA로 업무예약 체크 + 콜대기 실행
    ;  - 통화중 여부도 같은 스캔 1회에서 판정 (통화중이면 소프트폰 제어 없이 즉시 고객정보 추출)
    ;  (반환값 1 = 콜대기 실행 성공 / -1 = 콜대기 단추 미발견·실행 실패 / 0 = 소프트폰 요소 없음 / 2 = 이미 통화중)
    ;  - 업무예약 체크 반영 확인으로 최대 약 3초 걸릴 수 있으므로 실행 중으로 표시
    ;    (그동안 F키 흡수 / F2·F3·F4 붙여넣기·통화 감지가 끼어들지 못함 / Esc 비상 중지 동작)
    BeginMacro("F1 업무예약·콜대기")
    ; [바로 보이는 안내] 2026-10-22 사용자 보고 - F1을 누르고 툴팁이 늦게 뜸
    ;  (콜대기 안내는 아래 화면 읽기 2번(상담 창·소프트폰) + 업무예약·콜대기 처리가 끝난 뒤에야 뜸 -> 그동안 아무 표시가 없었음)
    ;  -> 누르자마자 진행 안내를 먼저 띄움 (끝나면 콜대기 안내·통화중 추출 안내·실패 경고로 바뀜 / 5초 뒤 저절로 사라짐)
    Tip("⏳ [F1] 업무예약·콜대기 누르는 중...", 5000)
    runResult := ""   ; 완료·중단 결과 (개선사항 5번 ② - 아래 콜대기 결과로 채우고 finally의 EndMacro로 넘김)
    try {
        ; [이전 고객 화면 기준] 콜대기를 누르기 '전'에 상담 창에 보이는 인입번호를 기억 (창 활성화·키 입력 없이 읽기만)
        ;  - 콜대기 전이라 새 통화가 배정되지 않은 화면 -> 통화 연결 때 화면 번호가 이 값 그대로면 아직 이전 고객
        ;    (F1 없이 처리한 이전 고객도 걸러짐 / 마지막 F1 기록 번호는 LastRecordedPhone으로 따로 비교)
        ;  - 크롬은 앞에 있는 탭만 읽히므로 2번 탭(CSMS)이 앞에 있으면 비어 있음 / 최소화된 창은 읽지 않음 (콜대기가 늦어지지 않도록)
        ;  - [CSMS 탭이면 읽지 않음] 2026-10-22 사용자 보고(F1 툴팁이 늦게 뜸) - 창 제목에 CSMS가 있으면(2번 탭이 앞) 읽어도 인입번호가 없으므로
        ;    화면 전체 읽기를 건너뜀 (결과는 예전과 같은 빈 값 / F1이 끝날 때 CSMS 탭을 앞에 두므로 F2 없이 다음 F1을 누르면 이 경우)
        CallWaitBasePhone := ""
        sfHwnd := GetTargetChromeHwnd()
        minMax := -1, sfTitle := ""
        if (sfHwnd) {
            try minMax := WinGetMinMax("ahk_id " sfHwnd)
            try sfTitle := WinGetTitle("ahk_id " sfHwnd)
        }
        if (minMax != -1 && !InStr(sfTitle, "CSMS"))
            CallWaitBasePhone := UIAHelper.ExtractCustomerInfo(sfHwnd).phone
        ; 소프트폰 '업무예약' 체크 + '콜대기' 버튼 실행 (100% 순수 UIA 무활성화 백그라운드 제어)
        callWaitRes := UIAHelper.SoftphoneReserveAndCallWait(softHwnd)
        ; 소프트폰 요소를 하나도 못 찾음(스캔 실패 포함) = 아무것도 누르지 않은 상태 -> 0.3초 뒤 1회만 다시 스캔 (지연 대비)
        if (!callWaitRes && IsMacroRunning) {
            Log("RETRY 소프트폰 요소 미발견 -> 0.3초 뒤 1회 다시 스캔")
            Sleep(300)
            callWaitRes := UIAHelper.SoftphoneReserveAndCallWait(softHwnd)
        }
        ; [못 찾음 후보 기록] 개선사항 7번 ① (2026-10-22 사용자 요청: 추천대로, 로그만) - 다시 스캔해도 소프트폰 요소를 못 찾아 멈추는 경우만
        ;  (아래 안내는 EndMacro 뒤에 뜨므로 실행 중인 지금 기록 / 이름에 '콜대기'·'업무예약'이 든 단추·체크박스 - 라벨 글자(50020)는 읽지 않음)
        if (!callWaitRes)
            UIAHelper.LogNearMiss(softHwnd, "소프트폰 단추", [50000, 50002], ["콜대기", "업무예약"])
        ; [실행 결과] (개선사항 5번 ②) 2 = 이미 통화중 -> 고객정보 추출(따로 기록되는 'F1 고객정보 추출' 실행)로 넘김
        ;  / 0 = 소프트폰 요소 못 찾음(아래에서 안내 후 끝) / -1 = 콜대기 단추 실행 못 함·업무예약 체크 확인 안 됨은 감시는 시작하므로 '완료(…)'
        runNote := (callWaitRes < 0) ? "콜대기 단추 실행 못 함" : ""
        if (callWaitRes && callWaitRes != 2 && !UIAHelper.lastReserveOk)
            runNote .= (runNote != "" ? ", " : "") "업무예약 체크 확인 안 됨"
        runResult := (callWaitRes == 2) ? "넘김 - 이미 통화중이라 고객정보 추출로"
                   : (!callWaitRes) ? "중단 - 소프트폰 요소 못 찾음"
                   : "완료" (runNote != "" ? "(" runNote ")" : "")
    } finally {
        EndMacro(runResult)
    }
    ; 콜대기를 직접 누르지 못했으면(이미 통화중 / 이미 콜대기 중이었을 수 있음) 위 기준 번호는 새 고객 화면일 수 있어 쓰지 않음
    if (callWaitRes != 1)
        CallWaitBasePhone := ""
    if (callWaitRes == 2) {
        ExtractCustomerInfo(false)
        return
    }
    if (!callWaitRes) {
        Tip("⚠️ 소프트폰 UIA 요소를 찾지 못했습니다. (소프트폰 화면인지 확인해주세요)", 2500)
        return
    }

    ; 통화 연결 UIA 감시 시작 (콜대기 단추를 실행하지 못했으면 감시는 하되 확인 안내 표시 - 이미 콜대기 중일 수 있음)
    ;  - 업무예약 체크가 끝내 확인되지 않았으면(상태를 못 읽음 / 반영 안 됨) 함께 안내
    ;  - 두 번째 인자: 콜대기를 누른 소프트폰 창 -> 감시 중 못 찾았다가 다른 창(핸들 바뀜)을 다시 찾으면 상태 확인 안내 (검토 지적 #9)
    StartSoftphoneCallWatcher((callWaitRes < 0 ? "⚠️ '콜대기' 단추를 실행하지 못했습니다. 소프트폰이 콜대기 상태인지 확인해주세요.`n" : "")
        . (!UIAHelper.lastReserveOk ? "⚠️ 업무예약 체크가 확인되지 않았습니다. 소프트폰에서 직접 확인해주세요.`n" : ""), softHwnd)
}

; 소프트폰이 '통화중' 상태인지 순수 UIA DOM 텍스트("통화중" / "전화끊기")로 판별 (창 활성화 불필요)
;  - 반환: 1 = 통화중 / 0 = 아님(창 없음 포함) / -1 = 판정 불가(스캔 실패) -> 호출부는 반드시 == 1 / == 0 으로 비교
;  - status (선택): 같은 스캔에서 읽은 상태 글자 "대기" / "후처리" / "" (UIAHelper.IsSoftphoneInCall 참고 - 콜대기 감시만 씀)
IsSoftphoneInCall(softHwnd, &status := "") {
    status := ""
    if (!softHwnd || !WinExist("ahk_id " softHwnd))
        return 0
    return UIAHelper.IsSoftphoneInCall(softHwnd, &status)
}

; ==========================================================
; [F1 보조] 콜대기 후 통화 연결 감시 타이머 (200ms 주기에서 시작, 시간제한 없음)
;  - 주기는 소프트폰 스캔 시간의 2배 이상 / 콜대기 1분이 지나면 최소 500ms (WatchSoftphoneCall에서 조정)
; F1 재입력: 즉시 수동 추출 / Esc 두 번(0.5초 안): 대기 취소 (한 번이면 안내만 - 개선사항 2-2)
;  - 소프트폰에서 대기를 직접 취소(상태 글자 '대기' -> '후처리')해도 감시를 끝냄 (2026-10-22 사용자 요청 - CallWaitCancelStep)
;  - 소프트폰 창을 못 찾아도 감시를 끝내지 않음: 경고 1번 + 로그 1번 뒤 1초마다 창만 다시 찾다가, 찾으면 감시를 이어 감 (개선사항 2-2)
;    · 다시 찾은 창이 감시하던 창과 다른 창(핸들 바뀜)이면 '콜대기·업무예약 상태를 확인해 주세요' 툴팁만 띄움 (검토 지적 #9 - 클릭 없음)
;    · 못 찾는 동안에는 설정 안내 확인창(ShowConfigNotice)을 미루지 않음 (검토 지적 #7·#41 - 통화 감지가 없어 미룰 이유가 없음)
; ==========================================================
;  - startSoftHwnd: 콜대기를 누른 소프트폰 창 (검토 지적 #9 - 다시 찾은 창이 이 창과 다르면 상태 확인 안내 / 0이면 첫 감시 틱에서 찾은 창을 기준으로)
StartSoftphoneCallWatcher(notice := "", startSoftHwnd := 0) {
    global IsWaitingCall, WaitCallStartTick, WatchCallPeriod, CallDeferNoticed, CallDeferPending
    global CallWaitEscTick, CallWaitSoftMissing, CallWaitSoftMissTick, CallWaitSoftHwnd
    global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
    IsWaitingCall := true
    WaitCallStartTick := A_TickCount
    WatchCallPeriod := 200
    CallDeferNoticed := false, CallDeferPending := false
    ; 개선사항 2-2: 이번 콜대기 시작 전에 누른 Esc가 두 번째 Esc로 세어지지 않도록 / 소프트폰 못 찾음 상태도 새로 시작
    ;  - 감시하던 소프트폰 창 기억(CallWaitSoftHwnd)은 콜대기를 누른 창으로 새로 시작 (검토 지적 #9 - 지난 콜대기의 창이 남지 않도록)
    CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftMissTick := 0, CallWaitSoftHwnd := startSoftHwnd
    ; 소프트폰에서 직접 대기 취소 감지도 새로 시작 ('대기'를 이번 콜대기에서 다시 봐야 취소를 셈)
    CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := false
    SetTimer(WatchSoftphoneCall, 200)
    ; 안내 문구는 CallWaitTipText에 한 곳으로 모음 (취소 방법을 'Esc 두 번'으로 - 개선사항 2-2)
    Tip(notice CallWaitTipText(), 0)
}

StopSoftphoneCallWatcher() {
    global IsWaitingCall, CallWaitEscTick, CallWaitSoftMissing, CallWaitSoftHwnd
    global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
    if (IsWaitingCall)
        SetTimer(WatchSoftphoneCall, 0)
    IsWaitingCall := false
    ; 개선사항 2-2: 감시가 끝나면 Esc 1번 기억·소프트폰 못 찾음 상태도 비움 (다음 콜대기에 남지 않도록)
    ;  - 감시하던 소프트폰 창 기억도 비움 (검토 지적 #9)
    CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftHwnd := 0
    CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := false   ; 소프트폰에서 직접 대기 취소 감지
}

; [소프트폰에서 직접 대기 취소 판정] 2026-10-22 사용자 요청 - 사용자가 소프트폰에서 대기를 직접 취소하면(상태 글자 '대기' -> '후처리') 콜대기 감시도 끝냄
;  - sawWait: 이번 콜대기에서 '대기'를 본 적이 있는지 / afterCnt: 그 뒤 '후처리'만 연달아 보인 횟수 / status: 이번 스캔의 상태 글자 ("대기" / "후처리" / "")
;  - 반환 { sawWait, afterCnt, stop }: stop = true면 감시를 끝냄
;    · '대기'를 보기 전의 '후처리'는 세지 않음 (콜대기를 누른 직후 아직 바뀌기 전 / 콜대기 단추를 못 눌러 그대로인 경우 = 예전처럼 계속 대기)
;    · '후처리'가 연달아 2번(감시 주기 0.2~1초 x 2)일 때만 끝냄 - 사이에 '대기'·애매함("")이 끼면 처음부터 다시 셈 (화면이 잠깐 바뀌는 순간을 취소로 보지 않도록)
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
CallWaitCancelStep(sawWait, afterCnt, status) {
    if (status == "대기")
        return { sawWait: true, afterCnt: 0, stop: false }
    if (status == "후처리" && sawWait)
        return { sawWait: true, afterCnt: afterCnt + 1, stop: (afterCnt + 1 >= 2) }
    return { sawWait: sawWait, afterCnt: 0, stop: false }
}

; [콜대기 안내 문구] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로) - 감시 시작·Esc 1번 안내·소프트폰 다시 찾음이 같은 문구를 쓰도록 한 곳에 둠
;  - softMissing: true = 소프트폰 창을 못 찾는 중의 경고 문구 / false = 평소 콜대기 안내 (취소 방법은 'Esc 두 번')
;  - 소프트폰을 다시 찾았을 때 이 경고가 아직 떠 있는지(InStr) 비교하는 데도 씀 -> 문구를 바꾸면 비교도 함께 바뀜
;  - [못 찾는 동안의 F1 안내] 검토 지적 #8 (2026-10-22) - 못 찾는 동안에도 콜대기가 켜져 있어 F1은 '콜대기 다시 누르기'가 아니라
;    '즉시 수동 추출'(지금 화면 기록 - ProcessFirstChromeData)이므로 경고 문구에도 평소 안내처럼 함께 적음
;    + 소프트폰을 새로 고친 뒤 콜대기를 다시 누르려면 Esc 두 번(대기 취소) 뒤 F1임을 덧붙임 (문구만 - 동작은 그대로)
CallWaitTipText(softMissing := false) {
    if (softMissing)
        return "⚠️ 소프트폰 창을 찾지 못했습니다. 창이 다시 보이면 계속 감시합니다`n(F1: 즉시 수동 추출 / Esc 두 번: 대기 취소 - 콜대기를 다시 누르려면 Esc 두 번 뒤 F1)"
    return "📞 [F1] 콜대기 중... 통화 연결 시 고객정보 자동 추출`n(F1: 즉시 수동 추출 / Esc 두 번: 대기 취소)"
}

; [콜대기 중 Esc] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A) - ~*Esc 단축키에서 콜대기 중(매크로 진행 중·확인창 아님)일 때만 부름
;  - 0.5초 안에 누른 두 번째 Esc면 지금처럼 대기 취소 (감시 중지 + 취소 안내) -> true 반환
;  - 첫 번째 Esc(또는 0.5초가 지난 Esc)면 취소하지 않고 시각만 기억 + 안내 -> false 반환
;    안내는 지금 떠 있던 콜대기 안내(또는 소프트폰 못 찾음 경고) 위에 한 줄 덧붙여 계속 표시 (짧게 띄우고 사라지면 콜대기가 끝난 것처럼 보이므로)
;    로그에는 화면 문구 대신 짧은 문구만 (Esc를 누를 때마다 긴 안내가 로그에 쌓이지 않도록)
;  - now: 누른 시각(A_TickCount) - 시험에서 시각을 직접 넘길 수 있도록 인자로 받음
;  - Esc를 길게 누를 때의 키 반복 입력은 ~*Esc 단축키에서 걸러 이 함수를 부르지 않음 -> 한 번 길게 눌러도 취소되지 않음
;    (검토 지적 #5 2026-10-22 - 예전 '알아 둘 점: 길게 누르면 키 반복이 두 번째 Esc로 세어져 취소될 수 있음'을 막음 / 판정은 EscHeldTick·~*Esc up)
CallWaitEsc(now) {
    global CallWaitEscTick, CallWaitSoftMissing
    if (IsEscDoublePress(CallWaitEscTick, now)) {
        CallWaitEscTick := 0
        StopSoftphoneCallWatcher()
        Tip("❌ [F1] 통화 연결 대기가 취소되었습니다.", 1500)
        return true
    }
    CallWaitEscTick := now
    Tip("ℹ️ 콜대기 취소: Esc를 빠르게 두 번 누르세요`n" CallWaitTipText(CallWaitSoftMissing), 0
        , "ℹ️ 콜대기 중 Esc 1번 -> 취소하지 않음 (Esc 두 번 안내)")
    return false
}

; [Esc 두 번 판정] 개선사항 2-2 - 앞선 Esc 시각(prevTick, 0 = 없음)과 이번 시각(nowTick)의 차이가 windowMs(0.5초) 이내면 true
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
IsEscDoublePress(prevTick, nowTick, windowMs := 500) {
    return (prevTick != 0 && nowTick >= prevTick && nowTick - prevTick <= windowMs)
}

; [소프트폰 창 못 찾음 상태 전이] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 소프트폰 계속 대기)
;  - wasMissing: 앞 주기에 못 찾은 상태였는지 / found: 이번 주기에 창을 찾았는지
;  - 반환: "ok" = 평소대로 감시 / "lost" = 이번에 처음 못 찾음(경고 툴팁·로그 1번 + 1초 주기로) / "missing" = 계속 못 찾음(아무것도 안 함)
;          "back" = 다시 찾음(로그 후 이번 주기부터 감시를 이어 감)
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
CallWaitSoftStep(wasMissing, found) {
    if (found)
        return wasMissing ? "back" : "ok"
    return wasMissing ? "missing" : "lost"
}

WatchSoftphoneCall() {
    global IsWaitingCall, IsMacroRunning, IsConfirming, WaitCallStartTick, WatchCallPeriod, CallDeferNoticed, CallDeferPending
    global CallWaitSoftMissing, CallWaitSoftMissTick, CallWaitSoftHwnd, LastTip
    global CallWaitSawWait, CallWaitAfterCnt, CallWaitStatusLogged
    if (!IsWaitingCall) {
        SetTimer(WatchSoftphoneCall, 0)
        return
    }
    ; 다른 자동화 진행 중이면 다음 주기에 재확인
    ;  - F2 계약번호 확인창(시간제한 없음)이 떠 있는 동안의 통화 연결은 별도 타이머 ConfirmCallScanTick이 기억해 둠
    ;    (이 감시 틱은 스캔 도중 F2에 끊기면 F2가 끝날 때까지 다시 돌지 못해, 여기서 확인창 동안 스캔하는 방식은 일부 경우 동작하지 않음 - v6 검증에서 재현)
    if (IsMacroRunning)
        return

    softHwnd := GetSoftphoneChromeHwnd()
    ; [소프트폰 창을 못 찾음] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 소프트폰 계속 대기)
    ;  - 예전: 한 번만 못 찾아도 감시를 끝냄 -> Alt+Q로 등록하지 않았으면 창 제목의 'Softphone'으로 찾으므로,
    ;    소프트폰 화면을 새로 고치거나 그 창에서 다른 탭을 보기만 해도 콜대기가 끝났음
    ;  - 지금: 끝내지 않고 경고 툴팁 1번 + 로그 1번 뒤, 1초마다 창만 다시 찾음 (창 찾기 기준은 그대로 - GetSoftphoneChromeHwnd)
    ;    못 찾는 동안에는 스캔·클릭·자동 추출을 하지 않음 / 시간 한도는 지금처럼 없음
    ;    Esc 두 번 취소(CallWaitEsc)·F1 수동 추출(ProcessFirstChromeData)은 IsWaitingCall이 켜져 있으므로 그대로 동작
    ;  - 다시 찾으면 로그를 남기고 이번 주기부터 감시를 이어 감 (주기는 아래 스캔 시간 기준으로 다시 맞춰짐)
    ;  - [끼어들기 재확인] 검토 지적 #6 (2026-10-22) - 이 틱이 창 찾기·로그 쓰기 도중 끊기고 그 사이 Esc 두 번(대기 취소)·F1(수동 추출)이 먼저 실행되면
    ;    대기가 이미 끝났는데도 '찾지 못했습니다' 경고(시간제한 없음)가 취소·F1 완료 안내를 덮고 타이머를 다시 켰음
    ;    -> 창 찾기 직후와 로그를 쓴 직후(느린 PC에서 로그 쓰기가 길어질 수 있음)에 대기가 아직 켜져 있는지 다시 확인하고, 끝났으면 경고·타이머 없이 끝
    ;       (타이머는 대기를 끝낸 StopSoftphoneCallWatcher가 이미 끔 / 스캔 뒤 재확인(아래 inCall 다음)과 같은 방식)
    if (!IsWaitingCall)
        return
    softStep := CallWaitSoftStep(CallWaitSoftMissing, softHwnd != 0)
    if (softStep == "lost") {
        CallWaitSoftMissing := true, CallWaitSoftMissTick := A_TickCount
        CallWaitAfterCnt := 0   ; 직접 대기 취소: 못 찾는 틈이 끼면 '후처리' 연속 횟수를 처음부터 (다시 찾은 뒤 연달아 2번이어야 끝 - 검토 지적 2026-10-22)
        Log("F1   소프트폰 창을 찾지 못함 -> 콜대기 감시를 끝내지 않고 창이 다시 보일 때까지 1초마다 확인")
        if (!IsWaitingCall)   ; 로그를 쓰는 사이 Esc 두 번·F1이 끼어들어 대기가 끝남 -> 경고·타이머 없이 끝 (검토 지적 #6)
            return
        Tip(CallWaitTipText(true), 0)
        WatchCallPeriod := 1000, SetTimer(WatchSoftphoneCall, 1000)   ; 창만 찾는 동안은 너무 잦지 않게 1초 주기
        return
    }
    if (softStep == "missing")   ; 계속 못 찾음 -> 경고·로그는 이미 1번 남김, 다음 주기(1초 뒤)에 다시 찾기만
        return
    if (softStep == "back") {
        CallWaitSoftMissing := false
        ; [창이 바뀌었는지] 검토 지적 #9 (2026-10-22) - 다시 찾은 창의 핸들이 못 찾기 전에 감시하던 창(CallWaitSoftHwnd)과 다르면 새로 연 창
        ;  (등록 창이 닫혀 제목 'Softphone'으로 다른 창을 찾은 경우 등) -> 그 창이 콜대기·업무예약 상태인지 코드로는 알 수 없으므로 안내만 함
        ;  - 클릭·다시 누르기는 하지 않음 (추정 클릭 금지 - 다시 누르려면 사용자가 Esc 두 번 뒤 F1)
        ;  - 같은 핸들(탭만 돌아옴·같은 창에서 새로 고침)은 지금처럼 평소 콜대기 안내로만 되돌림
        softChanged := (CallWaitSoftHwnd != 0 && softHwnd != CallWaitSoftHwnd)
        Log("F1   소프트폰 창을 다시 찾음 -> 콜대기 감시를 이어 감 (못 찾은 시간 약 " Round((A_TickCount - CallWaitSoftMissTick) / 1000) "초"
            . (softChanged ? " / 새 소프트폰 창(핸들 바뀜) -> 콜대기·업무예약 상태 확인 안내" : "") ")")
        if (!IsWaitingCall)   ; 로그를 쓰는 사이 Esc 두 번·F1이 끼어들어 대기가 끝남 -> 안내 없이 끝 (검토 지적 #6)
            return
        CallWaitSoftHwnd := softHwnd   ; 이제부터 이 창을 기준으로 비교 (같은 새 창을 다시 찾을 때 안내를 되풀이하지 않도록)
        ; 새 창이면 직접 대기 취소 감지를 처음부터 (앞 창에서 본 '대기'로 새 창의 '후처리'를 취소로 보지 않음 - 새 창에서 '대기'를 다시 봐야 셈)
        ;  - '5초 동안 대기 못 봄' 로그는 새 창에서 남기지 않음 (콜대기 시작부터 센 5초라 새 창을 찾자마자 찍혀 '상태 글자를 못 읽는 화면'으로 잘못 보임)
        if (softChanged)
            CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := true
        if (softChanged) {
            ; 새 창 안내는 다른 안내가 떠 있어도 띄움 (모르고 지나가면 '콜대기 중'으로 보이는데 전화가 오지 않을 수 있음) / 로그에는 짧은 문구만
            Tip("⚠️ 소프트폰 창이 바뀌었습니다 - 콜대기·업무예약 상태를 확인해 주세요 (다시 누르려면 Esc 두 번 뒤 F1)`n" CallWaitTipText(), 0
                , "⚠️ 소프트폰 창 바뀜 -> 콜대기·업무예약 상태 확인 안내")
        } else if (IsObject(LastTip) && LastTip.HasOwnProp("msg") && InStr(LastTip.msg, CallWaitTipText(true))) {
            ; 못 찾음 경고(또는 그 위에 덧붙인 Esc 안내)가 아직 떠 있을 때만 평소 콜대기 안내로 바꿈 (다른 작업 안내가 떠 있으면 건드리지 않음)
            ;  - 그대로 두면 창을 다시 찾았는데도 '찾지 못했습니다' 경고가 계속 보임
            Tip(CallWaitTipText(), 0)
        }
    } else if (!CallWaitSoftHwnd) {
        ; 시작 때 기준 창을 받지 못했으면(0) 이번 콜대기의 첫 감시 틱에서 찾은 창을 기준으로 기억 (검토 지적 #9 - 보통 콜대기를 누른 그 창)
        ;  - 평소 감시('ok') 틱마다 바꾸지 않고 다시 찾았을 때(back)만 비교·갱신:
        ;    못 찾는 틈 없이 창이 바뀐 경우(등록 창이 닫히자마자 제목으로 다른 창을 찾음)도 나중에 다시 찾을 때 '바뀜'으로 알 수 있도록
        CallWaitSoftHwnd := softHwnd
    }
    t0 := A_TickCount
    softStatus := ""
    inCall := IsSoftphoneInCall(softHwnd, &softStatus)   ; 같은 스캔에서 상태 글자('대기'/'후처리')도 읽음 - 소프트폰에서 직접 대기 취소 (아래 끝부분)
    if (!IsWaitingCall)   ; 스캔 도중 F1(수동 추출)·Esc(대기 취소)가 끼어든 경우 -> 자동 추출하지 않음 (타이머는 이미 꺼짐)
        return
    ; [감시 주기] 스캔 시간의 2배 이상(최소 200ms), 콜대기 1분이 지나면 최소 500ms
    ;  -> 스캔이 느린 PC에서 크롬을 쉬지 않고 붙잡지 않도록 (평소 소프트폰 스캔은 100ms 미만이라 첫 1분은 지금과 같은 200ms)
    ;  - 100ms 이상 달라질 때만 타이머를 다시 맞춤 (아래에서 기록을 시작하면 감시는 바로 꺼짐)
    ;  - 기록을 미루는 동안에도 같은 주기 적용 (스캔 직후에 맞춤 - 미루는 분기가 먼저 돌아가 200ms로 계속 스캔하던 것 방지)
    ;  - '스캔 시간의 2배'는 최대 1초까지만: 스캔 도중 다른 작업이 끼어들면 그 시간까지 스캔 시간에 섞여 주기가 수 초~수십 초로 늘어나
    ;    통화 연결 감지가 그만큼 늦어지던 문제 방지 (추천 창 감시의 최대 3초 상한과 같은 방식)
    p := Max(200, Min(1000, (A_TickCount - t0) * 2), ((A_TickCount - WaitCallStartTick) > 60000) ? 500 : 0)
    if (Abs(p - WatchCallPeriod) >= 100)
        WatchCallPeriod := p, SetTimer(WatchSoftphoneCall, p)
    ; [지금 기록을 시작하면 안 되는 때] 매크로 진행 중(스캔 도중 시작된 작업) / 확인창 /
    ;  선택 팝업(증상 선택·이력셋/변수·추천 선택 등)이 열려 있음 / 팝업에서 고른 작업이 시작되는 중(PopupManager.Busy - 팝업은 닫혔지만 매크로 시작 전)
    ;  -> 고객정보 추출(창 활성화·탭 이동·메모장 기록)과 그 작업이 겹쳐 클립보드·기록·입력 창이 꼬이던 문제 방지
    busy := (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
    if (inCall == 1) {
        ; [기록을 미룸] 감시를 계속하다가 위 상태가 끝나면 다음 주기에 바로 기록 / 이번 콜대기에서 화면 안내는 1회만 (매크로 진행 중에는 그 작업 안내를 가리지 않도록 로그만)
        if (busy) {
            if (!CallDeferPending)
                Log("F1   통화 연결 감지 - " (IsMacroRunning ? "다른 작업 진행 중" : "선택 팝업·확인창이 열려 있음") "이라 고객정보 기록을 미룸")
            CallDeferPending := true
            if (!CallDeferNoticed && !IsMacroRunning) {
                CallDeferNoticed := true
                Tip("📞 통화가 연결되었습니다. 열려 있는 선택 창을 처리(선택 또는 Esc)하면 고객정보를 기록합니다.", 4000)
            }
            return
        }
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true, true)   ; 자동 감지: 화면이 직전 고객이면 백그라운드 재확인 허용
        return
    }
    ; [미룬 통화가 그 사이 끝남] 기록을 미루는 동안 연결됐다가 끝난 통화 -> 위 상태가 모두 끝나면 지금 화면 기준으로 1회 기록
    ;  (기록하지 않고 콜대기만 이어 가면 그 통화가 조용히 빠짐 / 상담 화면에는 보통 그 고객이 아직 남아 있음)
    ;  - 빠른 모드라 화면이 직전 고객 번호면 기록하지 않고 안내 / 통화가 끝났으므로 백그라운드 재확인은 하지 않음(fromWatcher = false)
    ;  - callEnded: 기록하지 못했을 때 'F1을 다시 누르라'고 안내하지 않음 (통화가 끝나 F1은 기록 대신 콜대기를 누르므로)
    ;  - 판정 불가(-1, 스캔 실패)는 '통화 끝'으로 보지 않음
    if (CallDeferPending && inCall == 0 && !busy) {
        ; 한 번 더 확인: 이 틱이 스캔 도중 다른 작업(F2 등)에 끊겼다가 돌아온 경우 위 inCall은 그 작업 전의 오래된 값일 수 있음
        ;  (그 사이 연결돼 아직 통화중이면 다음 주기에 일반 기록으로)
        if (IsSoftphoneInCall(softHwnd) != 0 || !IsWaitingCall
            || IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
            return
        StopSoftphoneCallWatcher()
        Log("F1   미뤘던 통화가 그 사이 끝남 -> 지금 화면 기준으로 고객정보 1회 기록")
        ExtractCustomerInfo(true, false, 0, 0, true)
        return
    }
    ; [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 상태 글자가 '대기'였다가 '후처리'로 돌아가면(연달아 2번) 콜대기 감시를 끝냄
    ;  - 기록을 미룬 통화가 있으면(CallDeferPending) 판정하지 않음: 미룬 통화가 끝나도 '후처리'가 되므로, 위 1회 기록이 먼저
    ;  - 클릭·키 입력 없음 (감시만 끝냄 - Esc 두 번 취소와 같음) / 선택 팝업·확인창이 열려 있어도 감시만 끝내므로 판정함
    ;  - 알아 둘 점: 다른 작업(F2 등) 중이라 감시가 쉬는 사이 통화가 연결됐다가 끝나 '후처리'가 된 경우도 같은 모양이라 감시가 끝남
    ;    (예전에도 그 통화는 감지하지 못하고 대기만 이어졌음 -> 지금은 소프트폰이 실제로 대기가 아니므로 끝내는 쪽)
    ;  - 판정 불가(-1, 스캔 실패)는 상태 글자가 ""라 '후처리' 연속 횟수를 처음부터 다시 셈 (CallWaitCancelStep)
    if (CallDeferPending)
        return
    ;  - 감시하던 창(CallWaitSoftHwnd)과 다른 창을 읽었으면(못 찾는 틈 없이 등록 창이 닫히고 제목으로 다른 창을 찾음 등) 감지를 처음부터
    ;    (검토 지적 2026-10-22 - 앞 창에서 본 '대기'로 다른 창의 '후처리'를 취소로 보지 않음 / 이 경우는 예전처럼 계속 대기하는 쪽)
    if (CallWaitSoftHwnd && softHwnd != CallWaitSoftHwnd)
        CallWaitSawWait := false, CallWaitAfterCnt := 0, CallWaitStatusLogged := true   ; '5초 못 봄' 로그도 생략 (다른 창이라 진단이 헷갈림)
    r := CallWaitCancelStep(CallWaitSawWait, CallWaitAfterCnt, softStatus)
    sawNow := (r.sawWait && !CallWaitSawWait)
    CallWaitSawWait := r.sawWait, CallWaitAfterCnt := r.afterCnt
    if (r.stop) {
        if (!IsWaitingCall)   ; 그 사이 F1·Esc 두 번이 끼어들어 이미 끝남 -> 그 안내를 덮지 않음
            return
        StopSoftphoneCallWatcher()
        ; 문구는 사실만 ('후처리'로 바뀜) - 사용자가 취소한 경우 말고도 감시가 쉬는 사이 통화가 끝난 경우 등이 같은 모양 (검토 지적 2026-10-22)
        Tip("❌ [F1] 소프트폰이 '후처리'로 바뀌어 콜대기 감시를 끝냈습니다.", 2000)
        Log("F1   소프트폰 상태 글자 '대기' -> '후처리' -> 콜대기 감시 끝")
        return
    }
    if (sawNow)   ; 업무 PC 확인용 1번 (이 줄이 있으면 대기 취소 감지가 동작하는 화면)
        Log("F1   소프트폰 상태 글자 '대기' 확인 -> 소프트폰에서 대기를 취소하면 감시도 끝냄")
    else if (!CallWaitSawWait && !CallWaitStatusLogged && (A_TickCount - WaitCallStartTick) > 5000) {
        CallWaitStatusLogged := true   ; 업무 PC 확인용 1번 (이 줄이 있으면 상태 글자를 못 찾는 화면 -> 대기를 취소해도 예전처럼 계속 대기)
        Log("F1   소프트폰 상태 글자 '대기'를 5초 동안 확인하지 못함 (" UIAHelper.softStatusCnt ") -> 직접 대기 취소 감지 안 됨")
    }
}

; [확인창 대기 중 통화 연결 기억] F2 계약번호 확인창이 떠 있는 동안(콜대기 중일 때만, 300ms 주기) 소프트폰 통화 상태만 읽어
;  통화가 연결되면 CallDeferPending을 켜 둠 -> 확인창·F2가 끝나면 WatchSoftphoneCall이 기록 (그때도 통화중이면 일반 기록, 끝났으면 1회 기록)
;  - WatchSoftphoneCall과 다른 타이머 함수라, 감시 틱이 스캔 도중 F2에 끊겨 묻혀 있어도 동작
;  - 읽기만 함 (클릭·키 입력 없음) / 확인창이 닫히면(F2가 SetTimer로 끔) 또는 콜대기가 끝나면 멈춤
ConfirmCallScanTick() {
    global IsWaitingCall, IsConfirming, CallDeferPending
    if (!IsWaitingCall || !IsConfirming) {
        SetTimer(ConfirmCallScanTick, 0)
        return
    }
    if (CallDeferPending)                   ; 이미 기억함
        return
    softHwnd := GetSoftphoneChromeHwnd()
    t0 := A_TickCount
    if (softHwnd && IsSoftphoneInCall(softHwnd) == 1 && IsWaitingCall && IsConfirming) {
        CallDeferPending := true
        Log("F1   통화 연결 감지 - F2 확인창이 떠 있어 고객정보 기록을 미룸")
        return
    }
    ; 주기: 스캔 시간의 2배 이상(최소 300ms, 최대 1초) - 스캔이 느린 PC에서 확인창 동안 소프트폰(크롬)을 쉬지 않고 붙잡지 않도록 (통화 감시와 같은 방식)
    if (IsWaitingCall && IsConfirming)
        SetTimer(ConfirmCallScanTick, Max(300, Min(1000, (A_TickCount - t0) * 2)))
}

; ==========================================================
; [F1 보조] 통화 연결 감지 후 화면이 아직 직전 고객이거나 인입번호가 아직 안 보일 때 백그라운드 재확인
;  - 창 활성화/탭 전환/키 입력 없이 UIA로 인입번호만 0.5초마다 읽음 (약 10초)
;  - kind: "samePhone" = 화면이 아직 직전 고객 번호 / "noPhone" = 인입번호가 아직 보이지 않음 (상담 화면 로딩 중)
;  - 다른 매크로 진행 중이거나 팝업(증상 선택 등)이 열려 있으면 그 주기는 건너뜀
;  - 끝내는 기준: 10초가 지나고 실제로 12회 이상 확인했을 때 (건너뛴 주기는 세지 않음, 최대 30초)
;  - 새 인입번호가 보이면 고객정보 추출(F1 본작업) 1회 실행 / F1: 즉시 수동 진행, Esc: 취소
; ==========================================================
;  - shownPhone: 화면에 남아 있는 이전 고객 번호 (안내 표시용 / "noPhone"은 빈 값)
StartStalePhoneRecheck(targetHwnd, shownPhone, kind := "samePhone") {
    global StaleRecheck
    StaleRecheck := { active: true, hwnd: targetHwnd, shownPhone: shownPhone, startTick: A_TickCount, checks: 0, kind: kind }
    SetTimer(StalePhoneRecheckTick, 500)
    if (kind == "noPhone")
        Tip("⏳ 상담 화면에 인입번호가 아직 보이지 않습니다. 약 10초간 화면 갱신을 확인합니다.`n(F1: 지금 수동 기록 / Esc: 확인 취소)", 0)
    else
        Tip("⏳ 화면이 아직 직전 고객(" shownPhone ") 정보입니다. 약 10초간 화면 갱신을 확인합니다.`n(F1: 지금 수동 기록 / Esc: 확인 취소)", 0
            , "⏳ 화면이 아직 직전 고객 정보 -> 약 10초간 화면 갱신 확인")   ; 로그에는 전화번호를 남기지 않음
}

; [통화 연결 때 '이전 고객 화면' 번호인지] 빠른 모드(새 통화) F1과 직전 고객 화면 재확인이 같은 기준으로 판단
;  - 현재 인입번호 / 마지막 F1 기록 번호(변수삭제로 지우지 않음) / 콜대기 직전 화면 번호 중 하나와 같으면 이전 고객
IsOldCustomerPhone(phone) {
    global CurrentPhoneNumber, LastRecordedPhone, CallWaitBasePhone
    return (phone != "" && (phone == CurrentPhoneNumber || phone == LastRecordedPhone || phone == CallWaitBasePhone))
}

StopStalePhoneRecheck() {
    global StaleRecheck
    SetTimer(StalePhoneRecheckTick, 0)
    StaleRecheck.active := false
}

StalePhoneRecheckTick() {
    global StaleRecheck, IsMacroRunning
    rc := StaleRecheck          ; 이번 주기의 재확인 (스캔 도중 Esc·F1로 끝나거나 새 재확인으로 바뀌었는지 아래에서 비교)
    if (!rc.active) {
        SetTimer(StalePhoneRecheckTick, 0)
        return
    }
    ; 다른 매크로 진행 중 / 팝업 열림 / 사용자가 방금 키보드·마우스를 조작한 경우(0.8초 이내)는 이번 주기 건너뜀
    ; (진행 중인 작업이나 사용자 입력 사이에 메모장 기록·탭 이동이 끼어들지 않도록)
    ;  - 다른 작업(F2 진행·증상 팝업)에 양보한 주기는 확인 횟수에 셈 -> 그 작업이 10초를 넘기면 끝난 뒤 첫 주기에 기록 없이 종료 (v4와 같음)
    ;  - 사용자가 방금 조작한 주기만 세지 않음 (타이핑 중 몇 번 못 보고 끝나는 것 방지)
    ;  - 팝업에서 고른 작업이 시작되는 중(PopupManager.Busy - 팝업은 닫혔지만 매크로 시작 전)도 양보
    if (IsMacroRunning || PopupManager.IsOpen || PopupManager.Busy) {
        rc.checks += 1
        return
    }
    ; 사용자 조작 판정은 A_TimeIdle (Windows 마지막 입력 시각 - 키보드·마우스 모두)
    ;  - A_TimeIdlePhysical은 마우스 훅이 없는 이 스크립트에서 마우스 조작을 보지 못해, 마우스로 작업하는 중에도 기록·탭 이동이 끼어들 수 있었음
    ;  - 스크립트 자신의 입력도 포함되지만, 이 확인은 다른 작업이 없을 때만 하므로 방금 끝난 작업 뒤 한 주기만 더 기다리는 정도
    if (A_TimeIdle < 800)
        return
    rc.checks += 1
    el := A_TickCount - rc.startTick
    if ((el > 10000 && rc.checks >= 12) || el > 30000) {
        StopStalePhoneRecheck()
        if (rc.kind == "noPhone")
            Tip("⚠️ 상담 화면에 인입번호가 보이지 않아 기록하지 않았습니다.`n메인 상담창 1번 탭 화면을 확인한 뒤 F1을 눌러주세요.", 4000)
        else
            Tip("⚠️ 화면의 인입번호가 직전 고객(" rc.shownPhone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 눌러주세요.", 4000
                , "⚠️ 화면의 인입번호가 직전 고객과 같아 기록하지 않음 (재확인 종료)")   ; 로그에는 전화번호를 남기지 않음
        return
    }
    ; 스캔 도중 끼어든 Esc(취소)·F1(수동 기록)·다른 작업이 재확인을 끝냈거나 바꿨으면 이 주기는 그냥 끝냄
    ;  (취소했는데 자동 기록 / 수동 기록 직후 1번 탭으로 되돌아가 중복 기록을 유도하는 것 방지)
    StillMine() => (rc.active && rc == StaleRecheck && !IsMacroRunning && !PopupManager.IsOpen && !PopupManager.Busy)
    ; 상담 창이 닫혔거나 통화가 이미 끝났으면 재확인 중단 (끊긴 콜 뒤 다른 고객 화면이 자동 기록되는 사고 방지)
    ;  - 소프트폰 스캔 실패(판정 불가 -1)는 '통화 끝'으로 보지 않고 다음 주기에 다시 확인
    softHwnd := GetSoftphoneChromeHwnd()
    inCall := softHwnd ? IsSoftphoneInCall(softHwnd) : 0
    if !StillMine()
        return
    if (inCall == -1 && WinExist("ahk_id " rc.hwnd))
        return
    if (!WinExist("ahk_id " rc.hwnd) || !softHwnd || inCall != 1) {
        StopStalePhoneRecheck()
        Tip("ℹ️ 통화가 끝나 직전 고객 화면 재확인을 중단했습니다.", 2000)
        return
    }
    ; 화면에 보이는 요소의 새 인입번호일 때만 자동 기록 (숨은 이전 워크스페이스 번호 제외)
    info := UIAHelper.ExtractCustomerInfo(rc.hwnd)
    if !StillMine()
        return
    if (info.phone != "" && !info.phoneFromOff && !IsOldCustomerPhone(info.phone)) {
        recheckHwnd := rc.hwnd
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
;  - callEnded: 선택 팝업 때문에 미뤘던 통화가 이미 끝난 뒤의 1회 기록 (WatchSoftphoneCall)
;               -> 기록하지 못했을 때 'F1을 다시 누르라'고 안내하지 않음 (통화가 끝나 F1은 기록 대신 콜대기를 누르므로 - 업무.txt 직접 기록 안내)
;  - manualWait: 콜대기 중 사용자가 F1을 직접 눌러 수동 추출함 (ProcessFirstChromeData) - 개선사항 7번 ③ 대안 (2026-10-22 사용자 요청: 추천대로)
;               -> 통화 감지(소프트폰 이름 '통화중'·'전화끊기')를 놓쳤을 수 있는 확실한 신호라, 작업이 끝날 때(finally, EndMacro 전)
;                  소프트폰 창에서 이름에 '통화'·'끊기'가 든 단추·링크 후보를 로그에 1번 남김 (UIAHelper.LogNearMiss - 툴팁 없음, 읽기만)
;                  (추출을 늦추지 않도록 끝날 때 / 안내창(MsgBox) 전에 EndMacro를 먼저 부른 경로는 실행 중이 아니라 기록하지 않음)
ExtractCustomerInfo(fast := false, fromWatcher := false, preInfo := 0, preHwnd := 0, callEnded := false, manualWait := false) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType, LastRecordedPhone, CallWaitBasePhone
    global CurrentContractNo, CurrentProductGroup, IsMacroRunning, IsConfirming, BgStopNote
    global AiClickContract   ; 새 통화로 계약번호를 지울 때 같은 계약 AI 추천 생략 기억도 함께 지움 (개선사항 12번 ②)

    if !CanStartMacro(true)   ; 다른 매크로 진행 중이면 조용히 무시 (통화 감지/재확인 타이머에서도 호출됨)
        return
    BeginMacro("F1 고객정보 추출")
    ; 완료·중단 결과 (개선사항 5번 ② 2026-10-22 사용자 요청: 추천대로 - 멈추는 곳마다 채우고 finally의 EndMacro로 넘김)
    ;  - 안내창(MsgBox) 전에 먼저 EndMacro를 부르는 경로는 그 자리에서 결과를 넘김 (finally의 EndMacro는 이미 끝나 아무것도 기록하지 않음)
    ;  - 사유 문구에 고객 정보(번호·이름)를 넣지 않음
    runResult := ""

    try {
        ReleaseModifiers(fast ? 10 : 30)   ; 물리적 보조키 간섭 100% 해제 대기

        Tip("🚀 [F1] 고객정보 UIA 추출 중...", 0)

        targetHwnd := GetTargetChromeHwnd()
        if (!targetHwnd || !WinExist("ahk_id " targetHwnd)) {
            EndMacro("중단 - 상담 크롬 창 없음(안내창)")   ; 안내창 표시 중 Alt+Q 등록·Esc가 정상 동작하도록 해제 (곧바로 종료)
            HideTip()   ; 진행 툴팁(추출 중) 지우기 - 안내창 뒤에 남지 않도록
            MsgBox("실행 중인 크롬 브라우저를 찾을 수 없습니다.`n(Alt+Q로 메인 상담창을 먼저 등록해주세요)", "알림", "Icon!")
            return
        }

        ; 빠른 모드(새 통화)에서는 화면 번호가 이전 고객 번호(IsOldCustomerPhone)면 받지 않음
        ;  - 변수삭제로 현재 인입번호가 비어 있어도 마지막 F1 기록 번호·콜대기 직전 화면 번호로 비교
        phoneNum := "", custName := "", arsType := ""
        arsSeen := false                       ; 'ARS 구분' 항목은 있는데 값이 원래 비어 있음 (UIAHelper.ExtractCustomerInfo의 arsSeen - 아래 보완 대기에서 기다리지 않음)
        verified := false, arsNameY := false   ; ARS 본인확인 안내 문구 표시 여부 / ARS 이름 일치여부 Y
        bannerOffOnly := false                 ; 문구가 화면 밖에만 있었는지 (실행 로그 안내용)
        ; 화면에서 읽은 정보를 받을지 판정 후 받음 (1차·2차 공통) - 빠른 모드: 이전 고객 번호·화면 밖(이전 워크스페이스일 수 있는) 번호는 자동 기록 안 함
        TakeInfo(info) {
            if !(info.phone != "" && (!fast || (!IsOldCustomerPhone(info.phone) && !info.phoneFromOff)))
                return false
            phoneNum := info.phone, custName := info.name, arsType := info.ars, arsSeen := info.arsSeen
            verified := info.verified, arsNameY := info.arsNameY, bannerOffOnly := info.verifiedOffOnly
            return true
        }

        ; ---------------------------------------------------------
        ; [1차 시도: 창 활성화(ActivateWin) 및 키 입력 없이 백그라운드 UIA 즉시 추출]
        ; 메인 상담창이 이미 1번 탭에 있으면 창 전환조차 없이 0.02초 만에 추출 완료!
        ; ---------------------------------------------------------
        uiaInfo := (IsObject(preInfo) && preHwnd == targetHwnd) ? preInfo : UIAHelper.ExtractCustomerInfo(targetHwnd)
        TakeInfo(uiaInfo)

        ; ---------------------------------------------------------
        ; [2차 시도: 다른 탭에 있었거나 콜 인입 탭 렌더링 대기 중인 경우 창 활성화 + Ctrl+1 후 UIA 폴링]
        ; ---------------------------------------------------------
        if (phoneNum == "") {
            wasActive := WinActive("ahk_id " targetHwnd)
            if !ActivateWin(targetHwnd) {
                EndMacro("중단 - 상담 크롬 창 활성화 실패(안내창)")
                HideTip()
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
                if TakeInfo(uiaInfo)
                    break
                if ((A_TickCount - tryStart) >= tryWindow && A_Index >= (fast ? 10 : 4))
                    break
                Sleep(Max(100, 200 - (A_TickCount - scanTick)))
            }
        }

        if (phoneNum == "") {
            ; 빠른 모드(통화 연결 자동 감지 / 콜대기 중 F1)에서 화면이 아직 직전 고객 번호 그대로면 이전 고객 정보를 다시 기록하지 않음
            ; (같은 고객 재인입은 F1을 다시 누르면 일반 모드로 그대로 기록됨)
            if (fast && IsOldCustomerPhone(uiaInfo.phone)) {
                ; 새 통화가 연결된 상태이므로 직전 고객의 계약번호/제품군은 더 이상 사용하지 않음 (F2에서 이전 계약번호 오입력 방지)
                ; (인입번호는 다음 확인 때 '직전 고객' 비교 기준으로 유지)
                CurrentContractNo   := ""
                CurrentProductGroup := ""
                AiClickContract     := ""   ; 같은 계약 AI 추천 생략 기억도 새 통화에서 지움 (개선사항 12번 ②)
                SaveSessionState()
                UpdateHud()
                ; 통화 연결 자동 감지에서 온 경우: 창 활성화/키 입력 없이 백그라운드로 화면 갱신을 최대 10초간 재확인
                if (fromWatcher) {
                    runResult := "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)"
                    StartStalePhoneRecheck(targetHwnd, uiaInfo.phone, "samePhone")
                    return
                }
                if (callEnded) {   ; 미뤘던 통화가 이미 끝남 -> F1은 이제 콜대기를 누르므로 다시 누르라고 하지 않음
                    runResult := "중단 - 미뤘던 통화가 끝났고 화면이 직전 고객 번호(기록 안 함)"
                    Tip("⚠️ 미뤘던 통화가 이미 끝났고, 화면의 인입번호가 직전 고객(" uiaInfo.phone ")과 같아 기록하지 않았습니다.`n"
                        . "같은 고객의 재인입이었다면 업무.txt에 직접 기록해 주세요. (지금 F1을 누르면 콜대기가 시작됩니다)", 6000
                        , "⚠️ 미뤘던 통화가 끝난 뒤 화면 인입번호가 직전 고객과 같아 기록하지 않음")
                    return
                }
                runResult := "중단 - 화면이 직전 고객 번호(기록 안 함)"
                Tip("⚠️ 화면의 인입번호가 직전 고객(" uiaInfo.phone ")과 같아 기록하지 않았습니다.`n같은 고객의 재인입이면 F1을 한 번 더 눌러주세요.", 4000
                    , "⚠️ 화면의 인입번호가 직전 고객과 같아 기록하지 않음")   ; 로그에는 전화번호를 남기지 않음
                return
            }
            ; 빠른 모드(통화 연결 자동 감지 / 콜대기 중 F1) = 새 통화 -> 번호를 못 찾아도 직전 고객 계약번호/제품군 폐기
            ;  (위 '직전 고객과 같음'과 같은 기준 - F2가 직전 고객 계약번호를 확인 없이 넣지 않도록 / 인입번호는 재확인의 비교 기준으로 유지)
            if (fast) {
                CurrentContractNo   := ""
                CurrentProductGroup := ""
                AiClickContract     := ""   ; 같은 계약 AI 추천 생략 기억도 새 통화에서 지움 (개선사항 12번 ②)
                SaveSessionState()
                UpdateHud()
            }
            ; 통화 연결 자동 감지인데 인입번호가 아직 안 보임(상담 화면 로딩 중) -> 안내창 대신 창 조작 없이 백그라운드 재확인
            if (fromWatcher) {
                runResult := "넘김 - 백그라운드 재확인(인입번호 아직 안 보임)"
                StartStalePhoneRecheck(targetHwnd, "", "noPhone")
                return
            }
            if (callEnded) {   ; 미뤘던 통화가 이미 끝남 -> 안내창 대신 안내만 (F1은 이제 콜대기를 누르므로 다시 누르라고 하지 않음)
                runResult := "중단 - 미뤘던 통화가 끝났고 인입번호 못 찾음(기록 안 함)"
                Tip("⚠️ 미뤘던 통화가 이미 끝났고, 세일즈포스 1번 탭에서 인입번호를 찾지 못해 기록하지 않았습니다.`n"
                    . "필요하면 업무.txt에 직접 기록해 주세요. (지금 F1을 누르면 콜대기가 시작됩니다)", 6000)
                return
            }
            EndMacro("중단 - 1번 탭 인입번호 못 찾음(안내창)")
            HideTip()
            MsgBox("세일즈포스 1번 탭에서 인입번호를 찾을 수 없습니다.`n메인 상담창 1번 탭 화면을 확인해주세요.", "알림", "Icon!")
            return
        }

        ; [고객명 / ARS 구분 / ARS 확인 문구 누락 보완] 인입번호는 먼저 렌더링됐지만 나머지 표시가 늦는 경우 추가 확인
        ;  - '시간'과 '기존 반복 횟수'를 둘 다 채울 때까지 (스캔이 빨라져도, 느려져도 기존보다 덜 기다리지 않도록)
        ;  - 고객명·ARS 구분: 1.5초 + 5회
        ;  - ARS 확인 문구: 'ARS 이름 일치여부'가 Y인데 문구가 아직 안 보이면 3초 + 8회 (늦게 뜨는 확인 고객의 '(확인)' 누락 방지)
        ;    (Y가 아니면 문구가 뜨지 않는 고객이므로 기다리지 않음 -> 미확인 고객 기록이 느려지지 않도록)
        ;  - ARS 구분 값이 원래 비어 있는 고객(arsSeen - 'ARS 구분' 항목은 있는데 값이 빈 칸)은 ARS 구분을 기다리지 않음 (기록마다 1.5초 늦어지지 않도록)
        supStart := 0
        if (custName == "" || (arsType == "" && !arsSeen) || (!verified && arsNameY)) {
            supStart := A_TickCount
            scanTick := supStart
            Loop {
                if (!IsMacroRunning)
                    return
                Sleep(Max(100, 200 - (A_TickCount - scanTick)))   ; 스캔 '시작' 기준 200ms 주기 (최소 100ms 휴식)
                scanTick := A_TickCount
                more := UIAHelper.ExtractCustomerInfo(targetHwnd)
                if (more.phone == "") {       ; 스캔 실패·번호 미표시는 '다른 고객'으로 보지 않고 이번 회차만 무효 (3초까지 다시 봄)
                    if (A_TickCount - supStart >= 3000)
                        break
                    continue
                }
                if (more.phone != phoneNum)   ; 화면의 번호가 다른 값으로 바뀐 경우에만 보완 중단 (다른 고객)
                    break
                if (custName == "")
                    custName := more.name
                if (arsType == "")
                    arsType := more.ars
                if (!arsSeen)
                    arsSeen := more.arsSeen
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
                if ((custName != "" && (arsType != "" || arsSeen)) || (el >= 1500 && A_Index >= 5))
                    break
            }
        }

        ; [ARS 본인확인 표기] 안내 문구("ARS를 통해 이름 및 전화번호가 확인된 고객입니다")가 보이면 업무.txt에 '이름(확인)'으로 기록
        ;  - 문구가 없거나 화면 밖에만 있으면(애매하면) 이름만 기록 (확인 표기 없음)
        ;  - 세션 변수(CurrentCustomerName)에는 이름만 저장 -> HUD / 이력셋 {고객명} 치환 / F4 변수 붙여넣기에는 (확인)이 붙지 않음
        ;  - 실행 로그에는 고객명 없이 확인 여부만 기록
        ;  - 확인됐는데 이름을 못 읽은 경우는 "(확인)"만
        recName := verified ? custName "(확인)" : custName
        Log("F1   ARS 확인 문구 " (verified ? "있음 -> (확인) 표기" : (bannerOffOnly ? "화면 밖에만 있음(스크롤/숨은 화면)" : "없음") " -> 표기 없음")
            . " / ARS 이름 일치여부 " (arsNameY ? "Y" : "Y 아님") " / 보완 " (supStart ? A_TickCount - supStart : 0) "ms")

        ; [세션 전역 변수에 할당]
        CurrentCustomerName := custName
        CurrentPhoneNumber  := phoneNum
        LastRecordedPhone   := phoneNum   ; 다음 통화 연결 때 '이전 고객 화면' 비교 기준 (변수삭제로 지우지 않음)
        CallWaitBasePhone   := ""         ; 이번 콜대기의 기준 화면 번호는 기록이 끝났으므로 더 쓰지 않음
        CurrentArsType      := arsType
        CurrentContractNo   := ""   ; 신규 상담 시작 시 이전 계약번호 잔여 초기화
        CurrentProductGroup := ""   ; 신규 상담 시작 시 이전 제품군 잔여 초기화
        AiClickContract     := ""   ; 신규 상담 시작 시 같은 계약 AI 추천 생략 기억도 초기화 (개선사항 12번 ②)

        SaveSessionState()
        UpdateHud()
        pasteResult := phoneNum . (recName != "" ? " " recName : "") . (arsType != "" ? " " arsType : "")

        pasteSent := false
        if ((noteErr := WriteToNotepad(phoneNum, recName, arsType, &pasteSent)) != "") {
            ; 기록 실패·기록 확인 안 됨: 완료로 표시하지 않고 안내창으로 멈춤 (2번 탭 이동·전화번호 클립보드 보존도 하지 않음)
            ;  - ^v를 보내기 전 실패: 기록할 한 줄을 클립보드에 넣어 직접 붙여넣기 가능하게
            ;  - ^v를 이미 보냄: 클립보드는 '기록할 줄 + 줄바꿈' 그대로 둠 (메모장이 늦게 붙여도 올바른 한 줄이 들어감)
            if (!pasteSent)
                A_Clipboard := pasteResult
            EndMacro(pasteSent ? "중단 - 업무.txt 기록 확인 안 됨(안내창)" : "중단 - 업무.txt 기록 실패(안내창)")
            ; 안내창이 떠 있는 동안 F1~F4 시작 차단, Esc는 안내창 닫기로만 (설정 안내와 같은 방식 - 항상 위 안내창이 F2·추천 선택 클릭 지점을 가리지 않도록)
            ;  - 이 시점에는 통화 감시·재확인이 이미 꺼져 있어 자동 기록이 막혀 버려지는 일 없음
            HideTip()   ; 진행 툴팁 지우기 - 안내창 뒤에 남지 않도록
            IsConfirming := true
            try {
                if (pasteSent)
                    MsgBox(noteErr "`n`n업무.txt 맨 위를 확인해 주세요.`n- 기록이 없으면: 메모장 맨 위에서 Ctrl+V (기록할 내용은 클립보드에 있습니다)`n- 다른 위치에 들어갔으면: 그 줄을 맨 위로 옮겨 주세요.`n`n" pasteResult, "업무.txt 기록 확인 필요", "Icon! 0x40000")
                else
                    MsgBox(noteErr "`n`n기록할 내용은 클립보드에 복사해 두었습니다. 업무.txt에 직접 붙여넣어 주세요.`n`n" pasteResult, "업무.txt 기록 실패", "Icon! 0x40000")
            } finally {
                IsConfirming := false
            }
            return
        }

        ; [최종 클립보드에 전화번호(인입번호) 보존] 업무.txt 기록 확인 직후 바로 (기록 줄에는 고객 이름이 있음)
        ;  - 아래 CSMS 단계(최대 수 초) 중 Esc·포커스 잃음으로 멈춰도 클립보드에 이름이 든 기록 줄이 남지 않도록
        ;  - CSMS 입력은 SendText라 클립보드를 쓰지 않음
        A_Clipboard := phoneNum
        ; 아래 CSMS 클릭이 백그라운드로 안 돼 멈출 때 안내에 덧붙임 (기록이 끝났는지 몰라 다시 기록하는 일 방지)
        BgStopNote := "업무.txt 기록은 이미 끝났습니다. CSMS 전화번호 조회만 직접 해 주세요. (전화번호는 클립보드에 있습니다)"

        ; 3) 상담 크롬 창 다시 활성화 -> 2번 탭으로 이동 (Ctrl + 2)
        ;    (상담 창 활성화에 실패하면 소프트폰 등 다른 크롬 창에 Ctrl+2가 들어가지 않도록 탭 이동 생략)
        csmsNote := ""   ; 아래 활성화 실패 경로에서도 읽으므로 먼저 비움 (AHK v2는 값 없는 변수를 읽으면 오류)
        if ActivateWin(targetHwnd) {
            Sleep(80)
            t0 := ""
            try t0 := WinGetTitle("ahk_id " targetHwnd)
            Send("^2")
            ; 2번 탭으로 바뀌어 창 제목이 달라지는 즉시 진행 (기존 고정 150ms)
            ;  - 한도는 200ms 유지: 1번·2번 탭 제목이 같은 화면이면 조건이 끝내 맞지 않아 F1마다 한도만큼 늦어지므로 기록만 남김
            if !WaitUntil(() => WinTitleChanged(targetHwnd, t0), 200, 15)
                Log("F1   2번 탭 이동(창 제목 변화) 확인 안 됨")
            ; 4) 2번 탭(CSMS) 전화번호 입력칸에 인입번호 입력 -> '조회' 클릭 (못 하면 안내만 - 업무.txt 기록은 이미 끝남)
            ;    csmsNote: 조회는 했지만 연락처 종류를 '계약자연락처'로 못 바꾼 경우의 안내 (2026-10-22 사용자 선택: 그래도 조회)
            csmsErr := CsmsSearchPhone(targetHwnd, phoneNum, &csmsNote)
        } else
            csmsErr := "상담 창 활성화 실패"

        if (csmsErr != "") {
            Log("F1   CSMS 전화번호 조회 안 함: " csmsErr)   ; 번호는 남기지 않음
            runResult := "완료(CSMS 조회 못 함)"   ; 업무.txt 기록은 끝남 - 부분 실패 (이유는 바로 위 로그 줄)
            Tip("✅ [F1 완료] " pasteResult "`n⚠️ CSMS 조회는 하지 못했습니다 (" csmsErr ")`n전화번호는 클립보드에 있습니다.", 4000)
        } else if (csmsNote != "") {
            runResult := "완료(CSMS 연락처 종류 못 바꿈)"   ; 조회는 함 - 이유는 CsmsSearchPhone의 '못 바꿈' 로그 줄
            Tip("✅ [F1 완료] " pasteResult " / CSMS 조회`n⚠️ " csmsNote, 4000)
        } else {
            runResult := "완료"
            Tip("✅ [F1 완료] " pasteResult " / CSMS 조회", 2000)
        }
    }
    finally {
        ; [소프트폰 통화 표지 후보] 개선사항 7번 ③ 대안 (2026-10-22 사용자 요청: 추천대로) - 콜대기 중 수동 F1일 때만, 실행 중일 때만(LogNearMiss가 확인)
        ;  - 이름에 '통화'·'끊기'가 든 단추·링크 (텍스트 요소·값은 읽지 않음, '콜센터'·'고객님'이 든 이름은 뺌, 24자로 자름 - LogNearMiss)
        ;  - 문구가 바뀌어 통화 감지('통화중'·'전화끊기')를 놓쳤는지 로그로 확인하는 용도 (툴팁·클릭 없음 / 오류는 LogNearMiss가 삼킴)
        ;  - try: 어떤 경우에도 아래 EndMacro(실행 표시 해제)가 반드시 돌도록 (해제가 안 되면 모든 단축키가 '진행 중'으로 막힘)
        if (manualWait)
            try UIAHelper.LogNearMiss(GetSoftphoneChromeHwnd(), "소프트폰 통화 표지", [50000, 50005], ["통화", "끊기"])
        EndMacro(runResult)
    }
}

; ==========================================================
; [F1 마무리] 2번 탭(CSMS) 전화번호 입력칸에 인입번호 입력 -> '조회' 단추 클릭 (2026-10-21 사용자 요청)
;  - 화면 읽기(UIA)로 찾은 탭·칸·단추만 누름 (UIAHelper.ScanCsmsPhoneSearch)
;  - 창 제목에 CSMS가 있을 때만 (2번 탭으로 바뀌지 않았으면 다른 화면에 입력하지 않음)
;  - 클릭 전 화면 환경 점검(CheckClickEnv - F2·F3·상담결과와 같은 기준): 배율이 다른 모니터 등이면 누르지 않음
;  - 하단 탭이 '고객 통합 관리'로 선택돼 있는지 먼저 확인 -> 다른 하단 탭이 선택돼 있으면 '고객 통합 관리' 탭을 눌러 옮긴 뒤 진행
;    (2026-10-22 사용자 요청 - v5·v6 처음에는 확인만 하고 안내 후 멈췄음 / 탭이 닫혀 있거나 화면에 안 보이면 누르지 않고 안내)
;  - 입력칸 왼쪽 연락처 종류 드롭다운을 '계약자연락처'로 맞춤 (2026-10-22 사용자 요청 - 못 맞추면 지금 종류 그대로 조회, 아래 [연락처 종류])
;  - 입력칸('입력하세요.' + 같은 줄 오른쪽 '조회')에 커서가 들어갔는지 확인한 뒤 ^a + 번호 입력 (기존 값은 덮어씀)
;  - 입력칸 값(숫자만 비교)이 인입번호와 같은 것을 확인한 뒤에만 '조회' 클릭 (확인 못 하면 누르지 않음)
;  - 반환: "" = '조회' 누름 / 그 외 = 건너뛴 이유 (안내·로그용, 번호 없음)
;  - note: '조회'는 눌렀지만 연락처 종류를 '계약자연락처'로 못 바꿨을 때 그 안내 문구 (아니면 "" - 호출부가 완료 안내에 덧붙임)
; ==========================================================
CsmsSearchPhone(targetHwnd, phoneNum, &note := "") {
    global IsMacroRunning
    note := ""
    IsCsmsTab() {
        t := ""
        try t := WinGetTitle("ahk_id " targetHwnd)
        return InStr(t, "CSMS")
    }
    ; [클릭 전 화면 환경 점검] 배율이 다른 다중 모니터 / 웹 화면 배율 지원 범위 밖이면 누르지 않음 (CheckClickEnv가 ENV 로그를 남김)
    if (CheckClickEnv(targetHwnd) != "")
        return "화면 배율이 업무 PC와 달라 누르지 않음"
    Tip("🔎 [F1] CSMS 전화번호 조회 중...", 0)
    ; 2번 탭 화면 읽기가 준비되어 '고객 통합 관리' 탭(선택됨) + 입력칸·조회 단추가 보이는 즉시 진행
    ;  - 그 탭이 '선택 안 됨'이 확실(0)하면 바로 다음 단계(탭 누르기)로 / 선택 상태를 아직 못 읽으면(-1) 계속 확인
    ;  (최대 3초 - 탭 전환 직후 크롬 화면 읽기가 늦게 열리는 경우 대비)
    sc := 0
    Settled(s) => s.tab && (s.tabSel == 0 || (s.tabSel == 1 && s.input))
    Switched(s) => s.tab && s.tabSel == 1 && s.input   ; 아래 [하단 탭 이동] 뒤 확인용
    if !WaitUntil(() => (IsCsmsTab() && Settled(sc := UIAHelper.ScanCsmsPhoneSearch(targetHwnd))) ? sc : 0, 3000, 100) {
        if (!IsMacroRunning)
            return "중지됨"
        if !IsCsmsTab()
            return "2번 탭이 CSMS가 아님"
        if (!IsObject(sc) || !sc.tab)
            return "하단 '고객 통합 관리' 탭을 찾지 못함"
        if (sc.tabSel != 1)
            return "하단 '고객 통합 관리' 탭의 선택 상태를 확인하지 못함"
        return "전화번호 입력칸·조회 단추를 찾지 못함"
    }
    ; [하단 탭 이동] 다른 하단 탭이 선택돼 있으면 '고객 통합 관리' 탭을 눌러 옮김 (2026-10-22 사용자 요청)
    ;  - 화면 읽기로 찾은 탭(화면에 보이는 것 중 가장 아래)만 누름 - 다른 하단 탭은 닫지 않고 선택만 바뀜
    ;  - 누른 뒤 그 탭이 '선택됨' + 입력칸·조회 단추가 보일 때까지 확인 (최대 3초) -> 확인 못 하면 입력하지 않고 안내
    ;    (안 보이는 탭 화면의 입력칸은 읽히지 않으므로, 바뀐 뒤 찾은 입력칸·조회 단추는 '고객 통합 관리' 화면 것)
    if (sc.tabSel != 1) {
        Log("F1   CSMS 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름")
        if !SafeClick(sc.tab.cx, sc.tab.cy, 65, 50, sc.tab)
            return IsMacroRunning ? "하단 탭 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
        if !WaitUntil(() => (IsCsmsTab() && Switched(sc := UIAHelper.ScanCsmsPhoneSearch(targetHwnd))) ? sc : 0, 3000, 100)
            return IsMacroRunning ? "하단 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함" : "중지됨"
    }
    pair := sc
    Log("F1   CSMS 입력칸·조회 짝 " pair.count "개 / 중심 거리 " pair.dx "px (업무 PC 실측 449)")
    ; [연락처 종류] 2026-10-22 사용자 요청 - 전화번호 칸 왼쪽 드롭다운(계약자연락처 / 실사용자연락처)을 '계약자연락처'로 맞춘 뒤 입력·조회
    ;  - 이미 '계약자연락처'면 건드리지 않음 (평소 1번 스캔에 콤보 값까지 읽으므로 추가 시간 거의 없음)
    ;  - 아니면 (1) 콤보 오른쪽 ▼ 열기 단추로 목록을 열고 '계약자연락처' 항목을 누름(Invoke) -> 1초 안에 값이 바뀌면 끝
    ;    (2) 안 되면(열기 단추 없음 / 목록에 항목이 안 보임 / 값 그대로) 키보드로 고름 (CsmsKeyPick - 화살표로 강조 확인 뒤 Enter) -> 1.5초 안에 값 확인
    ;    (6.1.1 - 업무 PC 6.1.0 로그: 열기 단추·항목 Invoke는 성공으로 돌아왔는데 값이 그대로
    ;     / 6.1.0의 '콤보 칸 누름 + 아래 화살표 + 항목 누름' 대체 경로는 항목 누름이 안 먹으므로 키보드 고르기로 합침)
    ;  - [못 바꾸면 그래도 조회] 2026-10-22 사용자 선택 - 콤보를 못 찾거나 바꾸지 못하면 지금 선택된 종류 그대로 번호 입력·조회하고,
    ;    note(호출부 완료 안내에 덧붙일 문구)에 이유를 남김 (예전 검토 때는 '조회하지 않음'이었음)
    ;    · 다만 클릭이 안 되거나(다른 창이 앞) 중지됐거나 창·탭이 바뀐 경우는 예전처럼 조회하지 않고 이유를 돌려줌 (입력할 곳이 확실하지 않음)
    ;    · 목록을 건드렸으면(열기 단추·콤보 칸·화살표·항목 클릭) 화면을 다시 읽어 입력칸·조회 단추를 새로 받은 뒤 조회 (목록이 열린 채면 입력칸을 누를 때 닫힘)
    ;    · 다시 읽은 값이 이미 '계약자연락처'면(값이 늦게 반영됨) 바뀐 것으로 봄 (검토 지적 2026-10-22 - '못 바꿈'으로 잘못 안내하지 않도록)
    ;  - 로그에는 콤보 값을 고정 낱말('실사용자연락처'·'계약자연락처')일 때만 남김 (그 밖의 값은 글자 수만)
    want := "계약자연락처", kindWhy := "", touched := false
    KindText(v) => (v == "") ? "(빈 값)" : (v == "실사용자연락처" || v == "계약자연락처") ? "'" v "'" : "(다른 값 " StrLen(v) "자)"
    Loop 1 {   ; 바꾸지 못하는 경우(kindWhy)는 break로 빠져나와 그대로 조회
        if (!pair.combo) {
            kindWhy := "전화번호 칸 왼쪽 연락처 종류 칸을 찾지 못함"
            break
        }
        if (pair.comboVal == want)
            break
        Log("F1   CSMS 연락처 종류 " KindText(pair.comboVal)
            . " -> '" want "'로 바꿈 (콤보 후보 " pair.comboN "개 / 열기 단추 " (pair.opener ? "있음" : "없음") ")")
        combo := pair.combo, s2 := 0, how := "", pick := ""
        ; 값이 바뀌었는지 (입력칸·조회 단추도 새로 읽음 - 목록이 닫히며 다시 그려졌을 수 있음)
        Changed() => (IsCsmsTab() && (s2 := UIAHelper.ScanCsmsPhoneSearch(targetHwnd)).input && s2.comboVal == want) ? s2 : 0
        ; (1) 열기 단추 -> '계약자연락처' 항목 누름
        if (pair.opener) {
            touched := true
            if !SafeClick(pair.opener.cx, pair.opener.cy, 65, 50, pair.opener)
                return IsMacroRunning ? "연락처 종류 열기 단추 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
            if (o := WaitUntil(() => (x := UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)).opt ? x : 0, 1500, 50)) {
                how := "열기 단추"
                if !SafeClick(o.opt.cx, o.opt.cy, 65, 50, o.opt)
                    return IsMacroRunning ? "연락처 종류 항목 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
                if WaitUntil(Changed, 1000, 100)
                    pick := "항목 누름"
                else {
                    if (!IsMacroRunning)
                        return "중지됨"
                    if !IsCsmsTab()                                    ; 탭이 바뀌어 못 읽은 것 -> 진단 로그 없이 멈춤 (검토 지적: 'Invoke 효과 없음'으로 잘못 읽히지 않도록)
                        return "2번 탭이 CSMS가 아님"
                    ; 원인 확인용: 항목을 누른 뒤에도 목록이 열려 있으면 '누름이 목록에 닿지 않음', 닫혔으면 '닫혔는데 값이 안 바뀜' (다음 업무 PC 로그로 판단)
                    lo := UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)
                    Log("F1   CSMS 항목을 눌렀는데 값이 그대로 (목록 " (lo.any ? "열린 채 - 누름이 목록 선택으로 안 이어짐" : "닫힘") ") -> 키보드(화살표·Enter)로 다시 고름")
                }
            } else {
                if (!IsMacroRunning)
                    return "중지됨"
                if !IsCsmsTab()                                        ; 탭이 바뀌어 못 본 것 -> 진단 로그 없이 멈춤
                    return "2번 탭이 CSMS가 아님"
                Log("F1   CSMS 열기 단추를 눌렀는데 목록에 '" want "' 항목이 안 보임 -> 키보드(화살표·Enter)로 고름")
            }
        }
        ; (2) 키보드로 고르기 (열기 단추가 없거나 위에서 못 바꿈)
        if (pick == "") {
            if !IsCsmsTab()                                            ; 그 사이 탭이 바뀜 -> 다른 탭 콤보를 누르지 않고 멈춤 (검토 지적 2026-10-22 - 6.1.0과 같게)
                return "2번 탭이 CSMS가 아님"
            touched := true
            curVal := (IsObject(s2) && s2.combo) ? s2.comboVal : pair.comboVal   ; 마지막으로 읽은 콤보 값 (커서 확인용)
            kc := (IsObject(s2) && s2.combo) ? s2.combo : combo
            r := CsmsKeyPick(targetHwnd, want, kc, curVal, IsCsmsTab)
            if (SubStr(r, 1, 1) == "!")                                ; 클릭 실패·중지·창 바뀜 -> 조회하지 않음
                return SubStr(r, 2)
            if (r != "") {
                kindWhy := r
                break
            }
            if !WaitUntil(Changed, 1500, 100) {
                if (!IsMacroRunning)
                    return "중지됨"
                kindWhy := "키보드로 골랐는데도 연락처 종류가 '" want "'로 바뀐 것을 확인하지 못함"
                break
            }
            pick := "키보드"
        }
        pair := s2, touched := false   ; 방금 새로 읽은 화면이라 아래에서 다시 읽지 않음
        Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (" (how != "" ? "목록 열기: " how " / " : "") "고르기: " pick ")")
    }
    if (kindWhy != "") {
        ; [그래도 조회] 목록을 건드렸으면 화면을 다시 읽어 입력칸·조회 단추를 새로 받음 (2번 탭(CSMS)이 아니면 입력하지 않음)
        if (touched) {
            s3 := 0
            if !WaitUntil(() => (IsCsmsTab() && (s3 := UIAHelper.ScanCsmsPhoneSearch(targetHwnd)).input) ? s3 : 0, 1500, 100)
                return IsMacroRunning ? (IsCsmsTab() ? "연락처 종류를 못 바꾼 뒤 전화번호 입력칸·조회 단추를 다시 찾지 못함" : "2번 탭이 CSMS가 아님") : "중지됨"
            pair := s3
        }
        if (pair.combo && pair.comboVal == want) {                     ; 값이 늦게 반영됨 -> 바뀐 것으로 봄
            Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (늦게 확인 - 앞 단계: " kindWhy ")")
            kindWhy := ""
        } else {
            Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "로 조회: " kindWhy)
            note := "연락처 종류를 '" want "'로 바꾸지 못해 지금 선택된 종류"
                . ((pair.combo && pair.comboVal != "") ? "('" pair.comboVal "')" : "") "로 조회했습니다 (" kindWhy ")"
        }
    }
    if !SafeClick(pair.input.cx, pair.input.cy, 65, 50, pair.input)
        return IsMacroRunning ? "입력칸 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
    ; [포커스 확인] 커서가 그 입력칸이면 바로 진행 / 포커스를 읽을 수 없으면 기존(F2 계약번호 칸)처럼 진행 / 최대 1초
    fn := "", fv := ""
    if !WaitUntil(() => (!UIAHelper.GetFocused(&fn, &fv, false) || fn == "입력하세요."), 1000, 50, 2)
        return IsMacroRunning ? "입력칸에 커서가 들어가지 않음" : "중지됨"
    Send("^a")
    Sleep(50)
    SendText(phoneNum)
    ; [입력 확인] 커서가 있는 칸의 값이 인입번호와 같을 때만 '조회' (하이픈 등 서식은 무시하고 숫자만 비교)
    if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), 1000, 50, 2)
        return IsMacroRunning ? "입력된 번호를 확인하지 못해 '조회'는 누르지 않음" : "중지됨"
    if !SafeClick(pair.button.cx, pair.button.cy, 65, 50, pair.button)
        return IsMacroRunning ? "'조회' 클릭 뒤 다른 창이 앞으로 나옴" : "중지됨"
    return ""
}

; ==========================================================
; [CSMS 연락처 종류를 키보드로 고르기] 6.1.1 (2026-10-22) - CsmsSearchPhone [연락처 종류]에서
;  열기 단추가 없거나, 목록에 항목이 안 보이거나, 항목 누름(Invoke)으로 값이 안 바뀔 때 (6.1.1부터 이 셋의 유일한 경로)
;  - 배경: 업무 PC 6.1.0 로그 - 열기 단추·'계약자연락처' 항목 Invoke는 성공으로 돌아왔는데 2초 동안 값이 '실사용자연락처' 그대로
;  - 사람이 키보드로 고르는 것과 같은 길 (MUI 콤보가 정식으로 받는 키):
;    콤보 칸에 커서 -> (목록이 닫혀 있으면 아래 화살표로 열기) -> 위·아래 화살표로 want 항목을 강조 -> 강조된 것을 확인한 뒤 Enter
;    (강조 = 항목 클래스 'Mui-focused' - UIAHelper.ScanCsmsListOption의 hi·hiY / 목록 항목은 화면 위에서 아래 순서)
;  - 키를 보내기 직전마다 확인: 상담 크롬 창이 앞 + 2번 탭(CSMS) + 커서가 그 콤보(50003, 값 = curVal)이거나
;    그 목록 항목(50007, 이름 '계약자연락처'·'실사용자연락처' - 목록이 열리면 크롬은 강조된 항목을 커서 위치로 알려 줌)
;  - Enter는 want가 강조된 것을 본 뒤에만 (목록이 닫힌 채 Enter면 검색 폼이 실행될 수 있음) / 화살표는 목록 열기 ↓ 1번 + 강조 이동 최대 4번 (항목 2개)
;  - 값이 바뀌었는지는 호출부가 확인 (Enter 뒤 화면을 다시 읽음)
;  - isCsms: 2번 탭(CSMS)인지 보는 함수 (CsmsSearchPhone의 IsCsmsTab)
;  - 반환: "" = Enter까지 보냄 / "!"로 시작 = 조회하지 말고 멈출 이유 (클릭 실패·중지·창 바뀜) / 그 밖 = 못 고른 이유 (호출부는 그래도 조회)
; ==========================================================
CsmsKeyPick(targetHwnd, want, combo, curVal, isCsms) {
    global IsMacroRunning
    FocusOk() {                                                        ; 커서가 그 콤보 또는 그 목록 항목인지
        n := "", v := "", c := 0
        if !UIAHelper.GetFocused(&n, &v, false, &c)
            return false
        if (c == 50007)
            return (n == "계약자연락처" || n == "실사용자연락처")
        return (c == 50003 && UIAHelper.GetFocused(&n, &v, true, &c) && c == 50003 && Trim(v) == curVal)
    }
    ; 키 보내기 직전 확인 -> "" = 보내도 됨 / 그 밖 = 이유 ("!" = 멈춤)
    KeyCheck() => !IsMacroRunning ? "!중지됨"
        : (!WinActive("ahk_id " targetHwnd) || !isCsms()) ? "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
        : !FocusOk() ? "연락처 종류 칸에서 커서가 벗어나 키보드로 고르지 않음" : ""
    Scan() => UIAHelper.ScanCsmsListOption(targetHwnd, want, combo)

    ; 시작 전 확인: 상담 크롬 창이 앞 + CSMS 탭 (아니면 다른 탭 콤보를 누르지 않고 멈춤 - 검토 지적 2026-10-22)
    if (!WinActive("ahk_id " targetHwnd) || !isCsms())
        return "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
    ; 커서가 이미 그 콤보·목록 항목이면 다시 누르지 않음 (열린 목록이 다시 누름에 닫힐 수 있음 - 검토 지적 2026-10-22)
    if !FocusOk() {
        if !SafeClick(combo.cx, combo.cy, 65, 50, combo)
            return IsMacroRunning ? "!연락처 종류 칸 클릭 뒤 다른 창이 앞으로 나옴" : "!중지됨"
        if !WaitUntil(FocusOk, 1000, 50, 2)
            return IsMacroRunning ? "연락처 종류 칸에 커서가 들어가지 않아 키보드로 고르지 않음" : "!중지됨"
    }
    lo := Scan()
    if (!lo.any) {                                                     ; 목록이 닫혀 있음 -> 아래 화살표로 열기
        if ((why := KeyCheck()) != "")
            return why
        Send("{Down}")
        lo := WaitUntil(() => (o := Scan()).any ? o : 0, 1500, 50)
        if (!lo)
            return IsMacroRunning ? "아래 화살표로도 연락처 종류 목록이 열리지 않음" : "!중지됨"
    }
    Loop 4 {                                                           ; want가 강조될 때까지 위·아래 화살표 (강조가 위에 있으면 아래로, 아래에 있으면 위로)
        if (lo.hi)
            break
        if (!lo.opt)
            return "연락처 종류 목록에서 '" want "' 항목을 찾지 못함 (맞는 항목 " lo.n "개 / 키보드)"
        if ((why := KeyCheck()) != "")
            return why
        prevY := lo.hiY
        Send((prevY >= 0 && lo.opt.cy < prevY) ? "{Up}" : "{Down}")
        lo := WaitUntil(() => ((o := Scan()).hi || o.hiY != prevY) ? o : 0, 600, 50)
        if (!lo) {
            if (!IsMacroRunning)
                return "!중지됨"
            lo := Scan()                                               ; 강조가 안 움직였어도 한 번 더 읽고 다음 화살표
        }
    }
    if (!lo.hi)
        return "'" want "' 항목을 화살표로 강조하지 못함"
    if ((why := KeyCheck()) != "")
        return why
    Send("{Enter}")
    return ""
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

; ==========================================================
; [메모장 기록] 업무.txt 최상단에 인입 정보 1줄 추가
;  - 반환: "" = 맨 윗줄에 기록된 것을 확인함 / 그 밖 = 안내 문구 (호출부가 완료로 표시하지 않고 안내창으로 멈춤)
;  - pasteSent: ^v를 이미 보냈는지 -> 보냈으면 호출부는 클립보드('기록할 줄 + 줄바꿈')를 그대로 둠
;    (메모장이 늦게 붙여도 올바른 한 줄이 들어가고, 기록이 없으면 사용자가 Ctrl+V로 바로 붙일 수 있음)
;  - 기록 확인은 매번 시도 (한 번 늦었다고 이후 확인을 끄지 않음 / 확인되지 않으면 '성공'으로 넘기지 않음)
; ==========================================================
WriteToNotepad(phone, name, ars, &pasteSent := false) {
    global WorkFilePath, IsMacroRunning, LastPasteTick
    pasteSent := false

    lineText := phone . (name != "" ? " " name : "") . (ars != "" ? " " ars : "")

    noteHwnd := GetWorkNotepadHwnd()
    if (!noteHwnd && (noteHwnd := SelectWorkNotepadTab()))   ; 탭 메모장: 다른 탭 뒤에 있던 업무.txt 탭을 앞으로 (새로 열지 않음)
        Log("NOTE 다른 탭 뒤에 있던 업무.txt 탭을 앞으로 가져옴")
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

    ; WinActivate 전환 시 메모장 상단 메뉴바(Alt 모드: 파일/편집/보기)로 포커스가 빠지는 현상을 해제하고 입력 커서(Caret)를 본문에 고정
    ;  [백그라운드] (2026-10-22 사용자 요청 - 마우스 포인터를 움직이지 않음, 예전: 본문 안 한 곳을 마우스로 클릭)
    ;   - 메뉴 모드 취소(WM_CANCELMODE - 메뉴 처리를 끝냄, 메뉴 모드가 아니면 영향 없음) -> 본문 컨트롤에 포커스(ControlFocus)
    ;     -> 실제로 본문 컨트롤에 포커스가 간 것을 확인한 뒤 진행 (기존 '다른 창이 앞으로 나옴' 복구 경로와 같은 포커스 방식)
    ;     (보이는 본문 컨트롤 -> Win11 신형 -> 구형 메모장 순서로, 포커스가 확인되는 것까지 시도)
    ;   - [검증 단계] 확인되지 않으면 마우스로 대신 누르지 않고 기록하지 않음 -> 호출부가 '업무.txt 기록 실패' 안내 (기록할 줄은 클립보드에)
    eb := NoteEditCtl(noteHwnd)          ; 화면에 보이는 본문 컨트롤 (못 찾으면 0 -> 기존 컨트롤 이름 사용)
    bodyFocused := false
    try SendMessage(0x001F, 0, 0, , "ahk_id " noteHwnd)   ; WM_CANCELMODE
    for c in NoteBodyIds(eb) {
        try {
            ControlFocus(c, "ahk_id " noteHwnd)
            if (bodyFocused := (ControlGetFocus("ahk_id " noteHwnd) == ControlGetHwnd(c, "ahk_id " noteHwnd)))
                break
        }
    }
    Log("NOTE 본문 포커스 " (bodyFocused ? "확인 (클릭 없이)" : "확인 안 됨 (백그라운드) -> 기록하지 않음"))   ; 검증용
    if (!bodyFocused) {
        return "업무.txt 메모장 본문에 커서를 넣지 못했습니다. (백그라운드 포커스 확인 안 됨 - 마우스 클릭 없이 시험 중)`n이 안내를 알려 주시면 고치겠습니다."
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
        ; 클릭 없이 본문으로 포커스 이동 (보이는 본문 컨트롤 우선 / Win11 신형 / 구형 메모장)
        for c in NoteBodyIds(eb) {
            try {
                ControlFocus(c, "ahk_id " noteHwnd)
                break
            }
        }
        Sleep(80)
    }

    SendInput("^{Home}")
    Sleep(80)                            ; 유지: 커서가 맨 앞으로 간 뒤 붙여넣기 (어긋나면 기존 기록 중간에 끼어듦)

    ; [붙여넣기 완료 확인] 메모장 본문 맨 앞이 기록한 줄로 바뀌면 즉시 진행
    ;  - 화면에 보이는 본문 컨트롤을 먼저 읽음 (탭 메모장에서 숨은 다른 탭 본문을 읽어 '변화 없음'으로 보는 것 방지)
    ctl := "", before := ""
    for c in NoteBodyIds(eb) {
        try {
            before := ControlGetText(c, "ahk_id " noteHwnd)
            ctl := c
            break
        }
    }
    SendInput("^v"), pasteSent := true, LastPasteTick := A_TickCount
    if (ctl == "") {                     ; 본문을 읽을 수 없는 메모장: 기존과 같은 고정 대기 뒤 '확인 못 함'으로 안내
        Sleep(140)
        Log("NOTE 업무.txt 본문을 읽을 수 없어 붙여넣기 확인 불가")
        return "업무.txt 메모장 본문을 읽을 수 없어 기록된 것을 확인하지 못했습니다."
    }
    ; 확인 한도는 넉넉하게 1.5초 (평소에는 수십 ms 안에 바로 통과) / 큰 업무.txt를 너무 자주 읽지 않도록 30ms 이상 간격
    if WaitUntil(() => NotePasted(ctl, noteHwnd, before, lineText), 1500, 30)
        return ""                        ; 성공
    if (!IsMacroRunning)                 ; 비상 중지
        return "기록 도중 중지되어 업무.txt 기록을 확인하지 못했습니다."
    if NotePasted(ctl, noteHwnd, before, lineText)   ; 한도 직후에 반영된 경우
        return ""
    changed := false
    try changed := (ControlGetText(ctl, "ahk_id " noteHwnd) != before)
    if (changed) {     ; 본문은 바뀌었는데 맨 앞이 기록 줄이 아님 = ^{Home}이 반영되지 않아 다른 위치에 들어감 (실제 실패)
        Log("NOTE 업무.txt 붙여넣기 위치 확인 실패 (본문은 바뀜 - 맨 앞이 기록 줄이 아님)")
        return "업무.txt 맨 윗줄에 기록된 것을 확인하지 못했습니다.`n(본문은 바뀌었습니다 - 다른 위치에 들어갔을 수 있습니다)"
    }
    Log("NOTE 업무.txt 붙여넣기 확인 안 됨 (1.5초 동안 본문 변화 없음)")
    return "업무.txt에 기록된 것을 확인하지 못했습니다.`n(1.5초 동안 메모장 본문이 바뀌지 않았습니다)"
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

; ##########################################################
; ## [파트 7] F2 흐름: 세일즈포스 상담 입력(1부/2부) 및 상담 결과 추천
; ##########################################################

; ==========================================================
; [F2 진행 단계 기록] 중단 안내에 '어디까지 완료 / 어디서 중단'을 함께 표시
;  - F2Step(name, work): 지금부터 할 단계 표시 (앞 단계는 끝난 것 -> 화면에 값을 넣은 단계(work)면 완료 목록에 추가)
;    work = false: 화면 확인·서랍 열기·검색어 입력 같은 준비 단계 (완료 목록에는 넣지 않고 '중단 단계'로만 표시)
;  - F2StepNote(note): 지금 단계의 완료 표기 덧붙임 (예: " (이미 Y)" - 이어서 하기로 건너뛴 단계)
;    (준비 단계(work = false)의 표기는 완료 목록에 들어가지 않고, 그 단계에서 멈추면 중단 안내 1줄의 '멈춤'에만 보임 - F2ProgLine
;     예: 개선사항 12번 ①의 '검색 도구 열기 (서랍 열린 채)')
;  - 1부 시작(BeginMacro 직후) 때 초기화 / 2부는 1부 기록에 이어서 기록 (증상 선택 팝업 대기 동안 유지)
;  - 단계 이름만 기록 (계약번호·고객명 등 개인정보 없음 -> 실행 로그에도 그대로 남김)
;  ※ '이어서 하기'(다시 F2를 누르면 끝난 단계 건너뛰기)는 이 기록이 아니라 화면에서 확인한 값으로만 판정
;     (구독여부 콤보 값이 이미 'Y' / 구독계약번호 칸 값이 이미 같은 번호 - 1부 2·3단계
;      + 개선사항 12번 ①: 편집 모드·서랍이 열린 채 위 두 값이 확인되면 1-1~4단계를 건너뛰고 5단계부터 - F2ResumeAtProductWhy
;      / 2부 'AI 추천' 생략(개선사항 12번 ②)은 화면 값이 아니라 같은 계약·추천 창 표시 기록으로 판정 - AiReclickSkipOk)
; ==========================================================
F2ProgReset() {
    global F2Prog
    F2Prog := { done: [], cur: "", work: false, note: "" }
}
F2Step(name, work := true) {
    global F2Prog
    F2ProgCommit()
    F2Prog.cur := name, F2Prog.work := work
}
F2StepNote(note) {
    global F2Prog
    F2Prog.note := note
}
F2ProgCommit() {   ; 지금 단계를 끝난 것으로 처리 (화면에 값을 넣은 단계만 완료 목록에)
    global F2Prog
    if (F2Prog.cur != "" && F2Prog.work)
        F2Prog.done.Push(F2Prog.cur F2Prog.note)
    F2Prog.cur := "", F2Prog.work := false, F2Prog.note := ""
}
F2ProgText() {
    global F2Prog
    s := ""
    for d in F2Prog.done
        s .= (A_Index > 1 ? " → " : "") d
    return "📍 완료: " (s != "" ? s : "없음 (화면에 입력한 항목 없음)")
         . "`n📍 중단: " (F2Prog.cur != "" ? F2Prog.cur : "-")
}
; [F2 진행 단계 1줄] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로) - F2 중단 안내(F2ShowAbortNotice) 화면 표시용
;  - 예: '📍 완료: 구독Y→계약번호→제품(중) | 멈춤: 제품(소)' (기존 2줄 '📍 완료: …' / '📍 중단: …'을 1줄로 - 툴팁 높이를 줄임)
;  - 단계 이름은 화면에서만 짧게 (F2StepShort) / 멈춘 단계에 표기(F2StepNote)가 있으면 함께 (예: '검색 도구 열기 (서랍 열린 채)')
;  - 실행 로그·백그라운드 클릭 실패 안내·증상 선택 취소 안내는 지금처럼 F2ProgText (원래 단계 이름, 2줄)
;  - prog를 주면 그 기록으로 만듦 (화면 없는 시험용 - 생략하면 F2Prog)
F2ProgLine(prog := "") {
    global F2Prog
    if !IsObject(prog)
        prog := F2Prog
    s := ""
    for d in prog.done
        s .= (A_Index > 1 ? "→" : "") F2StepShort(d)
    return "📍 완료: " (s != "" ? s : "없음 (화면 입력 없음)")
         . " | 멈춤: " (prog.cur != "" ? F2StepShort(prog.cur) prog.note : "-")
}
; [단계 이름 줄임] F2ProgLine 화면 표시용 - 단계 이름(+ 표기)의 앞부분이 아래 이름이면 짧은 이름으로 (그 밖은 그대로)
;  - '구독여부 'Y' 선택' -> '구독Y' / '계약번호 입력' -> '계약번호' / '제품(중) 선택' -> '제품(중)' / '제품(소) 선택' -> '제품(소)' / '저장 클릭' -> '저장'
;  - 표기는 그대로 둠 (예: '구독여부 'Y' 선택 (이미 Y)' -> '구독Y (이미 Y)')
F2StepShort(s) {
    static short := [["구독여부 'Y' 선택", "구독Y"], ["계약번호 입력", "계약번호"], ["제품(중) 선택", "제품(중)"], ["제품(소) 선택", "제품(소)"], ["저장 클릭", "저장"]]
    for pair in short {
        n := StrLen(pair[1])
        if (SubStr(s, 1, n) == pair[1] && (StrLen(s) == n || SubStr(s, n + 1, 2) == " ("))
            return pair[2] SubStr(s, n + 1)
    }
    return s
}

; [이어서 하기 - 서랍 열린 채 제품 단계부터 판정] 개선사항 12번 ① (2026-10-22 사용자 요청: 추천대로)
;  - inline: 1-1단계에서 서랍을 접기 전에 읽은 편집칸 스캔 결과 (UIAHelper.ScanInlineSubFields(…, wantExpand, wantValue = true))
;  - contractNo: 이번 F2에서 확정한 계약번호 / recSeen: 그 스캔에서 '상담 결과 추천' 창이 보였는지 (UIAHelper.recModalSeen)
;  - 반환: "" = 건너뛰어도 됨 / 그 밖 = 지금 경로로 가는 이유 (로그용 고정 문구 - 칸 값·계약번호는 넣지 않음)
;  - 조건은 2단계 yAlready·3단계 '이미 같은 계약번호'와 같음 (더 엄격: 'Y' 목록 항목이 어디든 보이면 애매함으로 봄)
;  - 화면·전역 상태를 바꾸지 않음 -> 화면 없는 시험으로 참/거짓 확인
F2ResumeAtProductWhy(inline, contractNo, recSeen) {
    if (!IsObject(inline) || !inline.HasOwnProp("subCombo"))
        return "편집칸 읽기 실패"
    if (recSeen)
        return "추천 창이 떠 있음"
    sc := inline.subCombo
    if (!sc)
        return "구독여부 칸 못 찾음"
    if !(sc.HasOwnProp("value") && sc.value == "Y")   ; 정확히 'Y' (대소문자 구분 - 2단계 yAlready와 같음 / 못 읽음("")·'--없음--' 등은 지금 경로)
        return "구독여부 값이 'Y' 아님(또는 못 읽음)"
    if (inline.HasOwnProp("yOption") && inline.yOption)
        return "'Y' 목록이 열려 있음"
    ce := inline.HasOwnProp("contractEdit") ? inline.contractEdit : 0
    if (!ce)
        return "계약번호 칸 못 찾음"
    cv := ce.HasOwnProp("value") ? ce.value : ""
    ; 3단계와 같은 비교: 숫자·공백·하이픈만인 값의 숫자가 이번 계약번호와 같음 (값을 못 읽음("")·다른 글자가 섞임 = 애매함)
    if !(contractNo != "" && cv != "" && RegExMatch(cv, "^[\d\s\-]+$") && RegExReplace(cv, "\D") == contractNo)
        return "계약번호 칸 값이 이번 계약번호와 다름(또는 못 읽음)"
    return ""
}

; [같은 계약 AI 추천 생략 판정] 개선사항 12번 ② 대안 (2026-10-22 사용자 요청: 추천대로)
;  - 이번 F2에서 확정한 계약번호(contractNo) == 마지막으로 'AI 추천'을 누른 계약번호(aiContract)
;    + 그 클릭 뒤 추천 창이 실제로 떠 추천 메뉴까지 띄웠음(recTick = RecShownTick > aiTick = AiClickTick) 이면 true
;  - 하나라도 애매하면(번호 없음·다른 계약·누른 기록 없음·추천 창이 아직 안 뜸) false -> 지금처럼 'AI 추천'을 누름
;  - 화면·전역 상태를 바꾸지 않음 -> 화면 없는 시험으로 참/거짓 확인
AiReclickSkipOk(contractNo, aiContract, aiTick, recTick) {
    return (contractNo != "" && aiContract != "" && contractNo == aiContract && aiTick > 0 && recTick > aiTick) ? true : false
}

; [F2 2부 중단 - 다음 행동 한 줄] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로)
;  - 2부에서 'AI 추천'을 이미 누른 뒤 멈춘 경우 'F2 다시'를 권하면 AI 추천을 또 눌러 새 추천 창이 뜰 수 있음 (검증 의견)
;    -> 이번 2부에서 눌렀고(aiClickedNow) 아직 같은 계약 생략 조건(AiReclickSkipOk - 추천 창이 떠 메뉴를 띄움)이 아니면: 증상·[저장]은 직접
;  - 누르지 않았거나(단추 없음·같은 계약 생략) 다시 눌러도 생략되는 상태면: 직접 하거나 F2 다시 (같은 계약 생략이면 그 사실을 함께)
;  - 반환: 안내 끝에 붙일 "`n👉 …" 한 줄
F2Part2NextHint(aiClickedNow) {
    global CurrentContractNo, AiClickContract, AiClickTick, RecShownTick
    return F2Part2NextText(aiClickedNow, AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick))
}
; 문구만 만드는 부분 (전역 상태를 읽지 않음 -> 화면 없는 시험으로 확인)
F2Part2NextText(aiClickedNow, skipOk) {
    if (aiClickedNow && !skipOk)
        return "`n👉 AI 추천은 이미 눌렀습니다. 증상 선택과 [저장]은 직접 해 주세요. (추천 창이 뜨면 F2로 추천 메뉴를 열 수 있습니다)"
    return "`n👉 증상 선택과 [저장]은 직접 하거나 F2를 다시 눌러 주세요."
         . (skipOk ? " (같은 계약은 추천 창이 이미 떠서 AI 추천은 다시 누르지 않습니다)" : "")
}
; [F2 실행 결과 - 중단] 개선사항 5번 ② (2026-10-22 사용자 요청: 추천대로) - 1부·2부 finally의 EndMacro에 넘길 '중단 - … 단계'
;  - 멈춘 단계 = F2Prog.cur (단계 이름만 - 개인정보 없음 / 자세한 사유는 바로 앞 경고 TIP 줄, 완료 목록은 'F2 진행 단계' TIP 줄)
F2AbortResult() {
    global F2Prog
    cur := (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : ""
    return "중단 - " (cur != "" ? "'" cur "' 단계" : "단계 기록 없음")
}

; [F2 중단 안내] 마지막 안내(중단 사유)에 진행 단계를 덧붙여 다시 표시 (1부·2부 finally에서 저장 단추 전에 멈춘 경우만)
;  - 마지막 툴팁이 진행 표시(시간 제한 없음 = 조용히 멈춘 경우)면 '[F2 중단]' 머리말로 바꿈 (진행 문구의 계약번호를 다시 띄우지 않음)
;  - 구독여부·계약번호를 마쳤으면 다시 F2를 눌렀을 때 화면에서 확인되는 그 단계는 건너뛴다는 안내를 덧붙임
;  - 실행 로그에는 진행 단계만 기록 (중단 사유는 처음 안내 때 이미 기록됨)
;  - [진행 단계 1줄] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로) - 화면은 '📍 완료: … | 멈춤: …' 1줄(F2ProgLine)
;    / 로그는 지금처럼 F2ProgText의 2줄을 ' / '로 이은 한 줄 (원래 단계 이름)
;  - noRetryHint = true: 'F2를 다시 누르면 …' 줄(ℹ️)을 붙이지 않음 - 검토 지적 #27·#36 (2026-10-22)
;    · 2부에서 'AI 추천'을 이번에 누른 뒤 멈췄는데 아직 같은 계약 생략 조건(AiReclickSkipOk - 그 클릭 뒤 추천 창이 떠 메뉴를 띄움)이 아니면
;      F2를 다시 누를 때 AI 추천을 또 눌러 새 추천 창이 뜰 수 있음 -> 원인 안내의 '👉 AI 추천은 이미 눌렀습니다. 증상 선택과 [저장]은 직접'(F2Part2NextText)과
;      같은 화면에 'F2 다시' 안내가 함께 나오지 않도록 (2부 finally가 F2Part2NextHint와 같은 판정으로 넘김 - 두 안내가 늘 같은 쪽을 가리킴)
;    · 같은 계약 생략 조건이면(추천 창이 이미 떠서 F2 다시 때 AI 추천을 누르지 않음) 지금처럼 붙임 ('직접 하거나 F2 다시' 안내와 같은 쪽)
;    · 1부·그 밖은 생략(false) -> 지금 그대로
F2ShowAbortNotice(noRetryHint := false) {
    global F2Prog, LastTip
    base := LastTip.msg, ms := LastTip.ms
    if (ms == 0 || base == "")
        base := "⚠️ [F2 중단] 작업을 멈췄습니다.", ms := 3000
    hint := ""
    for d in (noRetryHint ? [] : F2Prog.done) {
        if (InStr(d, "구독여부") || InStr(d, "계약번호")) {
            hint := "`nℹ️ F2를 다시 누르면 화면에서 이미 확인되는 구독여부 'Y'·계약번호 입력은 건너뜁니다."
            break
        }
    }
    prog := F2ProgText()   ; 로그용 (지금 형식 그대로)
    Tip(base "`n`n" F2ProgLine() hint, Max(ms + 1500, 4500), "F2   진행 단계 - " StrReplace(prog, "`n", " / "))
}

; Scroll Lock 켜짐 중단 안내 (F2 엑셀 셀 복사·오른쪽 셀 이동 전 공통)
ScrollLockStopMsg() {
    return "⚠️ Scroll Lock이 켜져 있어 F2를 중단합니다.`n"
         . "(Scroll Lock이 켜진 엑셀은 화살표 키가 셀 대신 화면을 움직여 오른쪽 제품군 셀을 읽지 못합니다)`n"
         . "Scroll Lock(ScrLk) 키를 눌러 끈 뒤 계약번호 셀을 선택하고 F2를 다시 눌러주세요.`n"
         . "(키보드에 키가 없으면 화상 키보드(osk)의 ScrLk 사용)"
}

; ==========================================================
; [2번 기능] 세일즈포스 상담 입력 12단계 완결 (순수 UIA 제어 + 마우스 자동 복귀)
; ==========================================================
ProcessStep3_Salesforce() {
    global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak, Step3ClipBakAll
    global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
    global LastProdSearch, PendingRelease, IsWaitingCall
    global SettingsFile, ProductMap   ; 제품매핑 없음 멈춤 판정 (개선사항 9번 ②)
    global MacroName, F2Prog          ; 사전 단계 오류 맥락 기록 (검토 지적 #25·#39 - 읽기만)

    ; [중복 실행 방지] 다른 매크로(F1/F3 등)가 진행 중이면 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ; [상담 결과 추천 모달 즉시 감지 (순수 UIA)] 모달이 이미 떠 있는 상태라면 추천 메뉴로 직행
    chkHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
    if (chkHwnd) {
        modalState := UIAHelper.IsRecommendModalOpen(chkHwnd)   ; 열림 여부만 보는 가벼운 스캔 (편집칸만)
        if (modalState == -1) {                                ; 스캔 실패(판정 불가)는 '모달 없음'으로 보지 않고 1회 다시 확인
            Sleep(100)
            modalState := UIAHelper.IsRecommendModalOpen(chkHwnd)
        }
        if (modalState == 1) {
            ShowRecommendMenu()
            return
        }
    }

    ; [화면 환경 사전 점검] 상담 크롬 창이 시스템 배율과 다른 모니터에 있으면 엑셀 셀 복사·오른쪽 이동 전에 중단
    ;  (클릭 위치가 비례로 어긋날 수 있음 / 창 핸들만으로 판정, 화면 스캔 없음 - 웹 배율 범위는 연필을 찾은 뒤 1단계에서 점검)
    preHwnd := GetTargetChromeHwnd()
    if (preHwnd && WinDpi(preHwnd) != A_ScreenDPI && (envErr := CheckClickEnv(preHwnd)) != "") {
        Tip("⚠️ [F2 중단] " envErr, 6000)
        return
    }

    ; [Scroll Lock 사전 점검] 엑셀은 Scroll Lock이 켜져 있으면 화살표 키가 셀 대신 화면을 움직여 오른쪽 셀(제품군)로 이동하지 않음
    ;  -> 엑셀 창이 앞에 있으면 셀 복사(계약번호/제품군) 전에 안내 후 중단 (제품군 셀을 못 읽으면 확인창 없이 중단하는 것과 같은 성격)
    ;  - 클립보드를 건드리기 전이라 복원할 것 없음 / 다른 프로그램의 셀에서 계약번호를 읽은 경우는 오른쪽 이동 직전에 한 번 더 확인
    ;  - 클립보드·업무.txt에서 계약번호를 찾는 경로(엑셀이 앞에 없음, 오른쪽 이동 없음)는 막지 않음
    if (GetKeyState("ScrollLock", "T") && WinActive("ahk_exe EXCEL.EXE")) {
        Log("F2   Scroll Lock 켜짐 (엑셀 창) -> 셀 복사 전 중단")
        Tip(ScrollLockStopMsg(), 5000)
        return
    }

    ; [제품매핑 없음 -> 멈춤 (시작 직후)] 개선사항 9번 ② 판정 위치 옮김 - 검토 지적 #18 (2026-10-22)
    ;  - 매핑이 비었는지는 이번 F2에서 읽는 계약번호·제품군과 상관없으므로 엑셀 셀 복사·오른쪽 셀 이동·계약번호 확인창·기억값 확정보다 먼저 판정
    ;    (예전: 1부 끝(상담 창 전환 직전)에서 판정 -> 확인창에서 [확인]을 누른 뒤에야 멈추거나, 엑셀 선택이 제품군 칸으로 옮겨진 채 멈춰
    ;     고친 뒤 다시 F2를 누르면 첫 시도와 경로가 달라짐)
    ;  - 정리: 바로 위 Scroll Lock 사전 점검과 같음 (실행 표시(BeginMacro)·클립보드 백업 전이라 EndMacro·복원할 것 없음 -> 로그 + 안내 툴팁)
    ;  - 조건·문구는 아래 1부 끝의 기존 판정과 같음 (설정 파일 자체가 없을 때는 예전처럼 진행 - 그 이유는 아래 기존 판정 주석)
    ;  - 아래 기존 판정은 그대로 둠: 계약번호 확인창이 떠 있는 동안 설정 파일을 고쳐 매핑이 비게 된 경우 대비 (평소에는 여기서 걸러져 통과)
    Configs.Product.Load()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms) - 형식 경고 확인창은 여기서 멈추면 0.3초 뒤, 이어서 진행하면 작업이 끝난 뒤 뜸
    if (FileExist(SettingsFile) && ProductMap.Count == 0) {
        Log("F2   제품매핑 0개 (설정 파일은 있음 - [제품매핑] 구역 없음·비어 있음·읽기 실패) -> 셀 복사 전 중단")
        Tip("⚠️ 제품매핑을 읽지 못해 F2를 멈췄습니다. HK_설정.txt [제품매핑] 구역을 확인해 주세요.", 4000)
        return
    }

    ; -------------------------------------------------------------
    ; 1) [시작 즉시 툴팁 표시] 사용자가 F2를 누르자마자 1ms 만에 즉각 반응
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
    F2ProgReset()                        ; 진행 단계 기록 새로 시작 (중단 안내의 '어디까지 완료 / 어디서 중단')
    ; [사전 단계 예외 안전장치] 계약번호 추출 ~ 상담 창 전환 중 예외 발생 시 실행 플래그 해제 & 클립보드 원본 복원 후 오류 전파
    try {
        Step3ClipBak := A_Clipboard      ; 작업 전 순수 텍스트 백업 (대용량 메모리/클립보드 지연 완벽 방지)
        ; 바이너리 백업: 텍스트가 없는 클립보드(이미지 등) + 탐색기에서 복사한 파일(CF_HDROP = 15)
        ;  (파일 복사는 텍스트로 읽으면 경로 글자가 되어, 텍스트로 되돌리면 F2 뒤 파일 붙여넣기가 안 되던 문제 방지
        ;   / 엑셀 셀 복사 등 일반 텍스트는 기존처럼 텍스트만 - 큰 바이너리 백업으로 느려지지 않도록)
        Step3ClipBakAll := (Step3ClipBak == "" || DllCall("IsClipboardFormatAvailable", "UInt", 15)) ? ClipboardAll() : ""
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
        ; [계약번호 출처] 개선사항 8번 ① (2026-10-22 사용자 요청: 추천대로) - 이번 F2가 쓰는 계약번호를 어디서 정했는지
        ;  - "엑셀 셀" / "클립보드" / "업무.txt" / "이전 값"(어디서도 못 찾아 기억해 둔 CurrentContractNo를 그대로 씀 - '이어서 하기' 경로)
        ;  - 로그에는 출처만 (번호 없이) / '이전 값'이면 3단계 계약번호 입력 툴팁에 '(이전 F2 값)'을 붙임 (직전 고객 번호가 이어지는지 알아챌 수 있도록)
        ;    + 검토 지적 #4·#26·#37 (2026-10-22): 첫 진행 툴팁 두 개에도 '계약번호 [번호] (이전 F2 값 이어서)' 한 줄 (아래 prevLine)
        ;      / 계약번호 단계의 완료 표기(F2StepNote - 중단 안내의 완료 목록)에도 '이전 F2 값' (이어서 하기 경로 포함)
        ;    ('이전 값'이어도 12번 ① 이어서 하기는 그대로 판정 - 화면 칸 값이 이번 번호와 같은지는 F2ResumeAtProductWhy가 확인)
        contractSrc := ""
        noRx := "(?<!\d)(\d{7,10})(?!\d)"   ; 앞뒤가 숫자가 아닌 7~10자리 숫자열

        ; [1차 시도: 현재 선택 셀 복사]
        Tip("🚀 [F2 가동] 1. 계약번호 복사 중...", 0)
        v := CopySelection(0.4)
        if (v != "" && RegExMatch(v, noRx, &mCell) && IsValidContractNo(mCell[1]))
            extractedNo := mCell[1]

        ; 셀에서 유효한 계약번호가 복사된 경우 -> 우측 셀(제품군) 이동 및 복사
        if (extractedNo != "") {
            ; [Scroll Lock 확인] 엑셀 외 표 프로그램에서 계약번호 셀을 읽은 경우도 오른쪽 이동 전에 확인 (계약번호·제품군 기억값은 바꾸기 전)
            if GetKeyState("ScrollLock", "T") {
                Log("F2   Scroll Lock 켜짐 -> 오른쪽 셀(제품군) 이동 전 중단")
                EndMacro("중단 - Scroll Lock 켜짐")   ; 결과 명시 (개선사항 5번 ②)
                RestoreStep3Clipboard()
                Tip(ScrollLockStopMsg(), 5000)
                return
            }
            ; 계약번호·제품군 기억값은 제품군까지 읽은 뒤에 한 번에 바꿈 (아래)
            ;  (기존: 계약번호를 먼저 바꾸고 제품군을 비운 뒤 복사 -> 그 사이 비상 중지되면 '새 계약번호 + 빈 제품군'이 저장되어
            ;   다음 F2가 클립보드·업무.txt에서 같은 계약번호를 찾았을 때 확인 없이 기본 '정수기'로 진행하던 문제 방지)
            ;  - 같은 계약번호면 이전에 읽은 제품군을 이어 씀 / 다른 계약번호면 이전 계약의 제품군은 쓰지 않음 (오른쪽 셀 복사 실패 시 이전 제품 오검색 방지)
            newProduct := (extractedNo == CurrentContractNo) ? CurrentProductGroup : ""
            Tip("🚀 [F2 가동] 2. 오른쪽 셀(제품군)로 이동 중...", 0)
            PendingRelease := () => SendEvent("{Right up}")   ; 누른 채 비상 중지되면 EmergencyStopMacro가 대신 뗌
            SendEvent("{Right down}")
            Sleep(40)
            SendEvent("{Right up}")
            PendingRelease := ""
            Sleep(40)

            ; 셀 이동은 복사 값으로 확인: 값이 나올 때까지 '시간+횟수'(최대 1.5초, 3회 이상)로 다시 복사
            ;  - 아직 계약번호 셀이 복사되면(이동 미반영) 또는 복사 응답이 없으면 120ms 쉬고 다시 복사 (오른쪽 이동은 다시 보내지 않음 -> 두 칸 이동 없음)
            ;  - 첫 복사는 기존과 같은 0.4초, 다시 복사할 때는 1초까지 기다림 (보안(DLP)·클립보드 관리 프로그램·큰 통합문서로 복사가 늦는 PC)
            ;  - 평소(첫 복사에 제품군이 나옴)는 기존과 같음 / 끝내 같은 값이면 계약번호를 제품군으로 쓰지 않음
            Tip("🚀 [F2 가동] 3. 제품군 복사 중...", 0)
            p := "", t0 := A_TickCount
            Loop {
                p := CopySelection((A_Index == 1) ? 0.4 : 1.0)
                if (p != "" && p != v)
                    break
                if ((A_TickCount - t0) >= 1500 && A_Index >= 3)
                    break
                if (A_Index == 1)
                    Log("F2   제품군 셀 " ((p == "") ? "복사 응답 없음/빈 값" : "이동 미반영") " -> 다시 복사")
                Sleep(120)
            }
            if (p != "" && p != v) {
                newProduct := Trim(p, " `t`r`n")
            } else if (newProduct == "") {
                ; [제품군 미확인 -> 중단] 계약번호는 읽었는데 오른쪽 셀(제품군)을 못 읽으면 기본 제품('정수기')으로 조용히 검색·저장하지 않음
                ;  - 확인창 없이 안내 후 바로 중단 (계약번호·제품군 기억값은 아직 바꾸지 않았으므로 F2 전 상태 그대로)
                ;  - 같은 계약을 다시 F2 하는 경우(이전에 읽은 제품군이 남아 있음)는 기존처럼 그 제품군으로 진행
                Log("F2   제품군 셀 읽기 실패 (" ((p == v) ? "셀 이동 미반영" : "빈 값/복사 응답 없음") ") -> 중단")
                hint := GetKeyState("ScrollLock", "T") ? "`n(Scroll Lock이 켜져 있어 오른쪽 셀로 이동하지 않았을 수 있습니다)" : ""
                EndMacro("중단 - 제품군 셀 읽기 실패")
                RestoreStep3Clipboard()
                Tip("⚠️ 엑셀 오른쪽 셀(제품군)을 읽지 못해 F2를 중단합니다." hint
                    . "`n(제품군 셀에 값이 있는지 확인한 뒤 계약번호 셀을 다시 선택하고 F2를 눌러주세요)", 4000)
                return
            }
            ; [제품군 칸 점검 - 숫자·날짜 모양이면 입력 전에 멈춤] 개선사항 6번 ① (2026-10-22 사용자 요청: 넣음 - 숫자·날짜 모양 멈춤만)
            ;  - 계약번호처럼 생긴 숫자가 있는 다른 열(다른 번호 열·yyyymmdd 날짜 등)에서 F2를 누르면 오른쪽 칸(날짜·번호 등)이 제품군이 되고
            ;    틀린 계약번호까지 입력된 뒤 제품 검색에서 약 10초 헛대기 후 멈추던 문제 -> 세일즈포스를 건드리기 전에 안내 후 중단
            ;  - 이번에 셀에서 읽은 값만 점검 (같은 계약을 다시 F2 해 기억해 둔 제품군을 이어 쓰는 경우는 그대로)
            ;  - [제품매핑]에 없는 값이고 숫자·공백·하이픈·점·슬래시·콜론만으로 된 값(숫자·날짜·전화번호 모양)일 때만 멈춤 (ProductCellLooksWrong)
            ;    (+ 쉼표 금액·퍼센트·원 기호·전각 숫자도 숫자 모양으로 봄 - 검토 지적 #29 2026-10-22)
            ;    · 매핑에 없는 '글자'는 지금처럼 '이름 그대로 검색, 1번째 항목' (확인창은 넣지 않음 - 사용자 선택)
            ;  - 매핑은 점검 전에 다시 읽음 (F2를 쓰는 도중에 고친 [제품매핑]도 반영 - 미변경이면 0ms / 아래 기존 읽기는 그대로 둠)
            ;  - 정리는 바로 위 '제품군 셀 읽기 실패' 중단과 같음 (로그 -> EndMacro -> 클립보드 백업 복원 -> 안내) / 계약번호·제품군 기억값은 아직 바꾸기 전
            ;  - 로그에는 셀 값(원문)을 남기지 않음 (안내 문구에도 값은 넣지 않음)
            if (p != "" && p != v) {
                Configs.Product.Load()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)
                if ProductCellLooksWrong(newProduct) {
                    Log("F2   제품군 칸 숫자·날짜 모양 - 중단")
                    EndMacro("중단 - 제품군 칸 숫자·날짜 모양")
                    RestoreStep3Clipboard()
                    Tip("⚠️ 계약번호 오른쪽 칸 값이 제품군이 아닙니다(숫자·날짜 모양)."
                        . "`n계약번호 셀을 선택했는지 확인한 뒤 F2를 다시 눌러 주세요.", 4000)
                    return
                }
            }
            CurrentContractNo := extractedNo, CurrentProductGroup := newProduct   ; 계약번호·제품군을 함께 확정
            contractSrc := "엑셀 셀"   ; 개선사항 8번 ① - 선택한 셀에서 복사 (엑셀 외 표 프로그램 셀 포함)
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
            ; [계약번호 출처] 개선사항 8번 ① - 클립보드·업무.txt에서 찾았으면 그곳 (기억값과 같아 확인을 건너뛴 경우 포함)
            ;  / 못 찾았으면 기억해 둔 계약번호(이전 값)를 그대로 씀 (비어 있으면 아래 최종 방어 가드에서 중단)
            contractSrc := (extractedNo != "") ? sourceLabel : "이전 값"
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
            ; 콜대기 중이면 확인창이 떠 있는 동안 통화 연결만 따로 확인해 기억 (ConfirmCallScanTick - 확인창은 시간제한이 없어 그 사이 연결됐다 끝난 통화가 빠지지 않도록)
            if (IsWaitingCall)
                SetTimer(ConfirmCallScanTick, 300)
            answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")   ; 0x40000 = 항상 위 (다른 창 뒤로 숨어 단축키가 막힌 채 방치되는 것 방지)
            SetTimer(ConfirmCallScanTick, 0)
            IsConfirming := false
            if (answer != "OK") {
                EndMacro("중단 - 계약번호 확인창에서 취소")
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
            EndMacro("중단 - 계약번호 확인 불가")
            RestoreStep3Clipboard()
            Tip("⚠️ 계약번호를 확인할 수 없습니다.`n(엑셀 셀을 선택하거나 클립보드에 계약번호 복사 후 F2를 눌러주세요)", 3500)
            return
        }
        Log("F2   계약번호 출처: " contractSrc)   ; 개선사항 8번 ① - 출처만 기록 (계약번호는 남기지 않음)

        SaveSessionState()
        UpdateHud()

        Configs.Product.Load()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)

        ; [제품매핑 없음 -> 멈춤] 개선사항 9번 ② (2026-10-22 사용자 요청: 넣음 - 검증 의견의 대안)
        ;  ※ 주된 판정은 F2 시작 직후(Scroll Lock 사전 점검 바로 뒤)로 옮김 - 검토 지적 #18 (2026-10-22)
        ;    여기는 그 뒤 실행 중(계약번호 확인창이 떠 있는 동안 등)에 설정 파일을 고쳐 매핑이 비게 된 경우만 걸리는 대비 판정 (평소에는 통과)
        ;  - 설정 파일은 있는데 [제품매핑] 구역이 없거나(코드를 붙여 넣는 등) 읽을 수 있는 매핑이 0개면 세일즈포스를 건드리기 전에 안내하고 멈춤
        ;    (기존: 빈 매핑으로 엑셀 제품군 원문을 그대로 검색해 1번째 제품(중)/(소)를 고를 수 있었고, 형식 경고 확인창은 F2가 끝난 뒤에야 뜸)
        ;  - 실행 중 직전 매핑을 메모리에 남겨 쓰는 방식은 하지 않음 (F12·비상 중지 새로고침 뒤와 동작이 갈림) -> 재시작 여부와 상관없이 같은 동작
        ;  - 설정 파일 자체가 없을 때는 예전처럼 진행 (시작할 때 '설정 파일 없음 - 기본값으로 동작' 안내를 이미 함 / 매핑 없이 쓰는 것도 안내된 동작)
        ;  - 정리는 바로 아래 '상담 크롬 창 없음' 중단과 같은 순서 (EndMacro -> 클립보드 백업 복원 -> 안내 툴팁)
        if (FileExist(SettingsFile) && ProductMap.Count == 0) {
            Log("F2   제품매핑 0개 (설정 파일은 있음 - [제품매핑] 구역 없음·비어 있음·읽기 실패) -> 세일즈포스 입력 전 중단")
            EndMacro("중단 - 제품매핑 없음")
            RestoreStep3Clipboard()
            Tip("⚠️ 제품매핑을 읽지 못해 F2를 멈췄습니다. HK_설정.txt [제품매핑] 구역을 확인해 주세요.", 4000)
            return
        }

        ; [이전 값 표시 - 첫 진행 툴팁부터] 검토 지적 #4·#26·#37 (2026-10-22) - 개선사항 8번 ① 제안대로 '첫 진행 툴팁'에도 표시
        ;  - 예전에는 3단계 계약번호 입력 툴팁(시간 제한 없음)에만 '(이전 F2 값)'을 붙여, 곧바로 다음 툴팁에 덮여 사실상 보이지 않았고
        ;    '이어서 하기'(12번 ① - 서랍 열린 채 제품 단계부터)로 3단계를 건너뛰면 아예 나오지 않았음
        ;  -> 출처가 '이전 값'이면 첫 클릭 전 툴팁 두 개(상담 창으로 이동 / 구독여부 편집 확인)에 '계약번호 [번호] (이전 F2 값 이어서)' 한 줄을 덧붙임
        ;     (화면에만 번호 - 로그(logMsg)에는 자리 수만 / 3단계 툴팁과 중단 안내의 완료 목록(F2StepNote)에도 그대로 표시)
        ;  - 화면 안내만 바뀌고 동작은 그대로
        prevNote := (contractSrc == "이전 값") ? " (이전 F2 값)" : ""
        prevLine    := (prevNote != "") ? "`n📋 계약번호 [" CurrentContractNo "] (이전 F2 값 이어서)" : ""
        prevLineLog := (prevNote != "") ? " / 계약번호 (" StrLen(CurrentContractNo) "자리, 이전 F2 값 이어서)" : ""

        ; 1) 전담 상담 크롬 창 활성화 및 1번 탭(Ctrl + 1) 이동
        Tip("🔄 [F2] 세일즈포스 상담 창으로 이동 중..." prevLine, 0, "🔄 [F2] 세일즈포스 상담 창으로 이동 중..." prevLineLog)
        chromeHwnd := GetTargetChromeHwnd()
        if !ActivateWin(chromeHwnd) {
            EndMacro("중단 - 상담 크롬 창 없음")
            RestoreStep3Clipboard()
            Tip("⚠️ 상담 크롬 창 없음 (Alt+Q로 상담창을 먼저 고정해주세요)", 2500)
            return
        }
        Sleep(50)   ; 활성화 뒤 ^1 키 입력이 들어갈 준비 대기 (그대로 - 개선사항 4번 A 검증 의견: 조건 대기와 겹치는 대기가 아님)

        ; [^1 뒤 탭 전환 대기 - 창 제목이 바뀔 때까지 최대 60ms] 검토 지적 #10 (2026-10-22)
        ;  - 개선사항 4번 A에서 ^1 뒤 고정 Sleep(60)을 뺐더니, 크롬이 ^1을 처리하기 전(탭이 바뀌기 전)에 아래 [1단계] 첫 스캔이 돌 수 있었음
        ;    · 평소 F1이 끝에 2번 탭(CSMS)으로 옮겨 두므로 F2의 ^1은 대개 실제 탭 전환 -> 첫 스캔이 CSMS 화면을 읽고 헛돌면
        ;      WaitUntil이 100ms 이상 쉬고 다시 스캔해 빼려던 60ms보다 오히려 늦어짐
        ;    · 드물게 이전 탭도 세일즈포스 레코드면 그 탭의 연필·서랍 스캔 결과를 채택해 다른 탭 요소를 누를 수 있음
        ;  -> ^1 전에 창 제목을 받아 두고, ^1 뒤 제목이 바뀌는 즉시 진행 (탭 전환이 반영된 뒤에 스캔 - 이전 탭 화면을 읽지 않음)
        ;     이미 1번 탭이거나 두 탭 제목이 같아 바뀌지 않으면 60ms(예전 고정 대기와 같음)만 기다리고 진행 -> 예전보다 느려지지 않음
        ;  - 제목은 비교만 하고 로그에는 남기지 않음 (고객 이름이 들어 있을 수 있음) / 로그는 바뀌었는지와 걸린 시간만 (업무 PC 측정용)
        ;  - 못 찾으면 ^1 재전송 1회 뒤 안내 후 중단하는 아래 [1단계]는 그대로
        tabTitle0 := ""
        try tabTitle0 := WinGetTitle("ahk_id " chromeHwnd)
        tabTick := A_TickCount
        Send("^1")
        tabChanged := WaitUntil(() => WinTitleChanged(chromeHwnd, tabTitle0), 60, 10, 1)
        Log("F2   ^1 뒤 창 제목 " (tabChanged ? "바뀜 (" (A_TickCount - tabTick) "ms)" : "그대로 (" (A_TickCount - tabTick) "ms 대기 - 이미 1번 탭이거나 두 탭 제목이 같음)"))
    } catch Any as gapErr {
        ; [오류 맥락 보관] 검토 지적 #25·#39 (2026-10-22) - 로그만 (정리 순서·다시 던지기는 그대로)
        ;  - 아래 EndMacro가 실행 표시와 작업 이름(MacroName)을 먼저 지우므로, 다시 던진 오류의 ERR 줄(HandleGlobalError)에는 '작업 [..]'이 빠짐
        ;    (try/finally로 끝나는 다른 작업은 OnError가 finally보다 먼저 불려 맥락이 붙음 - 이 catch만 해당)
        ;  -> 지우기 전에 맥락(작업 이름 + F2 단계 이름만 - 고객 정보 없음)을 만들어 두고, 다시 던지기 바로 전에 ERR 줄 1개로 남김
        ;     (바로 다음 줄이 그 오류의 ERR 줄 - 예: 'ERR  사전 단계 오류 맥락 / 작업 [F2 상담입력 1부] / 단계 '…'')
        gapCtx := ""
        try gapCtx := MacroCtxText(MacroName, (IsObject(F2Prog) && F2Prog.HasOwnProp("cur")) ? F2Prog.cur : "")
        EndMacro("중단 - 오류(사전 단계)")   ; 오류 내용은 이어서 ERR 줄로 기록됨
        IsConfirming   := false
        RestoreStep3Clipboard()
        if (gapCtx != "")
            try Log("ERR  사전 단계 오류 맥락 / " gapCtx)
        throw gapErr
    }

    ; [마우스 위치] 따로 기억·복귀하지 않음 - 클릭은 백그라운드(포인터 그대로), 마우스로 대신 누를 때는 SafeClick이 그 클릭 뒤 바로 제자리로

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [1단계] UIA로 [단추] "구독여부 편집" 연필 단추 탐색 (1번 탭 전환 완료 확인을 겸함)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중..." prevLine, 0, "🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중..." prevLineLog)   ; prevLine: 위 [이전 값 표시] (검토 지적 #4)
        F2Step("상담 화면 확인", false)   ; 준비 단계 (화면 입력 없음 -> 완료 목록에는 넣지 않고 '중단 단계'로만 표시)
        ; 연필·편집칸 탐색 위쪽 한계: 상단 고정 머리글(업무 PC 실측 창 기준 y 129~179) 아래만 - 8단계 aiRgn과 같은 기준
        ;  (머리글 밑으로 스크롤된 칸 좌표를 누르면 머리글(전역 검색 등)이 눌림 -> '못 찾음'으로 안내 후 중단 / 업무 PC 기본 위치 cy 545~757은 그대로)
        sfY1 := rect[2] + Round(190 * UIAHelper.ScaleOf(chromeHwnd))
        sfY2 := rect[4] - 100

        ; 1번 탭 렌더링이 끝나 단추가 보이는 즉시 진행 (최대 3초 - 평소엔 첫 스캔에서 통과, 느린 날에만 더 기다림)
        ;  - 같은 스캔에서 검색 도구 서랍 상태도 함께 판정 (1-1단계 재스캔 생략)
        entry := 0
        ;  - 평소에는 가벼운 읽기(단추·입력칸·탭·대화상자만)로 대기 / 끝내 못 찾으면 이름 있는 요소 전부로 1회 (보조 경로 - 단추 이름이 다른 화면 대비)
        entryFull := false   ; 보조 경로로 찾았으면 이후 서랍 접힘 확인도 같은 읽기로
        ; [스크롤된 화면 대응] (2026-10-22 사용자 요청 - 페이지를 내린 채 F2를 눌러도 구독여부를 찾도록)
        ;  - '구독여부 편집' 단추(또는 이미 열린 '구독계약번호' 칸)가 있는데 기준 범위 밖(위로 스크롤됨·머리글 밑·화면 밖)이면
        ;    그 단추를 담은 스크롤 영역을 맨 위로 되돌림(UIAHelper.ScrollToTopFor - 클릭·키 입력 없음) -> 다음 확인에서 기준 범위 그대로 찾음
        ;    (sfY1~sfY2는 맨 위 화면 실측 기준: 업무 PC 기본 위치 cy 545~757)
        ;  - 최대 2회: 두 번째는 이미 맨 위인데도 범위 밖(창이 낮음 등)이고 화면 밖이면 단추를 화면 가운데로 끌어옴
        ;  - 단추가 아예 없으면(탭 전환 중·다른 화면) 스크롤하지 않음 -> 기존처럼 기다린 뒤 '미발견' 안내
        pencilScrolls := 0
        PencilMatch(ct, name, rc) => (ct == 50000 && name == "구독여부 편집") ? 1 : (ct == 50004 && name == "구독계약번호" && rc.w > 50) ? 2 : 0
        PencilScan(full) {
            entry := UIAHelper.ScanF2Entry(chromeHwnd, sfY1, sfY2, full)
            if (!entry.pencil && entry.pencilHidden && pencilScrolls < 2 && IsMacroRunning) {
                pencilScrolls += 1
                scrollHow := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50004), PencilMatch, "연필스크롤")
                Log("F2   구독여부 편집 단추가 기준 범위 밖(스크롤됨) -> " (scrollHow != "" ? "스크롤 영역 " scrollHow : "움직일 스크롤 영역 없음"))
            }
            return entry.pencil
        }
        uiaPencil := WaitUntil(() => PencilScan(false), 3000, 100)
        if (!uiaPencil && IsMacroRunning) {
            if (uiaPencil := PencilScan(true))
                entryFull := true
        }
        if (!uiaPencil && IsMacroRunning && WinActive("ahk_id " chromeHwnd)) {
            ; [재시도 1회] Ctrl+1(1번 탭 이동)은 다시 보내도 결과가 같은 동작 -> 탭 전환 키가 한 번 무시된 경우 대비
            ;  (상담 창이 앞에 있을 때만 / 클릭·토글 동작은 다시 하지 않음 / 드문 경로라 보조 경로까지 포함한 읽기로)
            Log("RETRY ^1 재전송 ('구독여부 편집' 단추 미발견)")
            Send("^1")
            uiaPencil := WaitUntil(() => PencilScan(true), 3000, 100)
            entryFull := uiaPencil ? true : false
        }
        if (!uiaPencil) {
            ; [다음 행동 안내] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로) - 아직 화면에 입력한 것이 없음
            Tip("❌ '구독여부 편집' 단추 미발견으로 F2 취소됨"
                . "`n👉 세일즈포스 1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2를 다시 눌러 주세요.", 2000)
            ; [못 찾음 후보 기록] 개선사항 7번 ① (2026-10-22 사용자 요청: 추천대로) - 이름에 '구독'이 든 단추·편집칸 후보를 로그로만 (스캔 1회, 읽기만)
            UIAHelper.LogNearMiss(chromeHwnd, "연필", [50000, 50004], ["구독"])
            return
        }
        pencilX := uiaPencil.x
        pencilY := uiaPencil.y

        ; [화면 환경 기록] 창 크기·위치 / 모니터 DPI / 웹 배율 / 기준 요소와 높이 / 웹 화면 시작 y (개인정보 없음, 실행 로그 1줄)
        ;  - 다른 PC 동작 확인과 ScreenRef 기준값(WinH / PencilH / EditH) 실측용
        vpTop := "?"
        try {
            WinGetPos(, &vy, , , "ahk_id " ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd))
            vpTop := vy - rect[2]
        }
        Log("ENV  창 " (rect[3] - rect[1]) "x" (rect[4] - rect[2]) " @" rect[1] "," rect[2]
            . " / 모니터 DPI " WinDpi(chromeHwnd) "(시스템 " A_ScreenDPI ") / 웹 배율 " UIAHelper.ScaleOf(chromeHwnd)
            . " / 기준 " uiaPencil.source " h=" (uiaPencil.HasOwnProp("h") ? uiaPencil.h : "?") " / 웹 화면 시작 y+" vpTop)
        ; [클릭 전 화면 환경 점검] 배율이 다른 다중 모니터 / 웹 화면 배율 지원 범위 밖이면 첫 클릭(서랍 최소화·연필) 전에 중단
        if ((envErr := CheckClickEnv(chromeHwnd)) != "") {
            Tip("⚠️ [F2 중단] " envErr, 6000)
            return
        }
        ; (v5의 '구독여부' 라벨 +326 추정 연필은 v6에서 뺌 - 연필은 화면에서 찾은 실제 편집 단추만 / 못 찾으면 위에서 이미 중단)

        ; ---------------------------------------------------------
        ; [1-1단계] 검색 도구 서랍 상태 확인 (1번 탭 전환이 확인된 뒤에 스캔 -> 전환 중 화면을 잘못 읽지 않도록)
        ;  - 서랍이 열려 있으면 구독여부 연필/드롭다운 영역을 가려 클릭이 서랍으로 들어가므로 먼저 최소화
        ;    (개선사항 12번 ①: 편집 모드가 이미 열려 있고 구독여부 'Y'·같은 계약번호가 화면에서 확인되면 접지 않고 5단계로 - 아래 '이어서 하기')
        ;  - 닫혀 있으면 이 스캔 결과('검색 도구' 단추 좌표)를 4단계에서 그대로 재사용 (추가 스캔 없음)
        ;  - 상담 화면이 아니면(연필 단추 없음) 위에서 이미 중단되므로 서랍을 괜히 접지 않음
        ;  - 연필을 찾은 스캔과 같은 스캔 결과 사용 (1번 탭 전환이 반영된 화면, 두 판정 사이 클릭·입력 없음)
        ; ---------------------------------------------------------
        drawer := entry.drawer
        ; [입력 전 조기 중단] 서랍이 닫혀 있는데 하단 '검색 도구' 단추가 없으면 4단계에서 반드시 중단됨
        ;  -> 구독여부 Y·계약번호를 입력하기 전에 확인 (반쯤 입력된 화면이 남지 않도록)
        ;  - 하단 막대가 늦게 그려진 경우 대비: 단추나 열린 서랍이 보이는 즉시 진행 (최대 2초, 평소엔 위 스캔에서 이미 보여 대기 없음)
        if (!drawer.isSearchOpen && !drawer.utilityBtn) {
            drawer := WaitUntil(() => ((d := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).isSearchOpen || d.utilityBtn) ? d : 0, 2000, 100, 2)
            if (!drawer) {
                ; [다음 행동 안내] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로) - 다음 행동이 빠져 있던 중단 안내에 그 상황에 맞는 한 줄(👉)만 덧붙임
                ;  (아직 화면에 입력한 것이 없음 -> 단추가 보이게 한 뒤 F2 다시)
                Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못해 F2를 입력 전에 중단합니다."
                    . "`n👉 세일즈포스 화면 맨 아래 '검색 도구' 단추가 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
                UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
                return
            }
        }
        searchToolX := drawer.utilityBtn ? drawer.utilityBtn.cx : 0
        searchToolY := drawer.utilityBtn ? drawer.utilityBtn.cy : 0

        ; [이어서 하기 - 서랍 열린 채 제품 단계부터] 개선사항 12번 ① (2026-10-22 사용자 요청: 추천대로)
        ;  - 멈춘 뒤 다시 누른 F2에서 편집 모드가 이미 열려 있고(alreadyEditing) 서랍도 열려 있으면, 서랍을 접기 전에
        ;    2단계 편집칸 확인(InlineReady)과 같은 읽기 1회(구독여부 콤보 값·'Y' 목록·계약번호 칸 값 - 읽기만, 클릭 없음)를 먼저 함
        ;  - 아래를 모두 만족하면 1-1(서랍 접기)·2~3단계(연필·'Y'·계약번호)·4단계(서랍 열기)를 건너뛰고 5단계 '제품검색 탭'으로 바로 감
        ;    · 구독여부 값이 정확히 'Y'이고 'Y' 목록이 닫혀 있음 (2단계 yAlready와 같은 조건 - 'Y' 항목이 하나라도 보이면 애매함으로 봄)
        ;    · 계약번호 칸 값(숫자만)이 이번 계약번호와 같음 (3단계 '이미 같은 계약번호' 조건 그대로)
        ;    · 추천 창이 없음 (시작 스캔·이 읽기·아래 서랍 읽기 모두)
        ;    · (계약번호 출처는 따지지 않음 - 엑셀 셀·클립보드·업무.txt·이전 값 모두) 검토 지적 #26·#37 (2026-10-22)
        ;      예전에는 '이전 값'이면 지금 경로로 갔음(3단계의 '(이전 F2 값)' 안내가 보이도록) -> 사양(12번 ①)에 없던 조건이었고,
        ;      멈춘 뒤 크롬에서 바로 누른 F2는 셀 복사가 비고 클립보드도 F2 전 값으로 되돌려져 대부분 '이전 값'이라 12번 ①이 거의 적용되지 않았음
        ;      (그 안내도 3단계 툴팁이 곧바로 덮여 사실상 보이지 않았음) -> 조건을 빼고 '(이전 F2 값)'은 첫 진행 툴팁·완료 표기로 알림 (위 prevLine / 아래 else)
        ;      안전 확인은 그대로: 화면 계약번호 칸 값이 이번 번호와 같을 때만 (F2ResumeAtProductWhy - 지금 경로의 3단계 '이미 같은 계약번호'와 같은 조건)
        ;    · 서랍을 다시 읽어 '제품검색' 탭 위치가 멈춘 것을 확인 (최대 1초 - 4단계 서랍 열기 확인과 같은 방식)
        ;      -> 5단계에는 이 새로 읽은 서랍 결과를 넘김 (시작 스캔 결과는 편집칸 읽기 전 것이라 쓰지 않음 / 평소 경로도 5단계 직전에 새로 읽은 서랍을 씀)
        ;  - 하나라도 애매하면(값을 못 읽음·칸을 못 찾음 등) 지금 경로 그대로 (서랍 접기부터 - 아래 if)
        ;  - 서랍을 접는 이유는 '서랍이 연필·드롭다운 영역을 가림'뿐 -> 2~3단계에서 누를 것이 없으면 접을 필요가 없음
        ;    (5단계 뒤 탭 전환 확인(WaitDrawerTabSwitch)·목록 갱신 확인은 그대로 / 멈출 수 있는 지점 2곳(서랍 접힘 실패·다시 열기)도 이 경로에서 빠짐)
        ;  - 건너뛴 단계는 2~3단계 else와 4단계에서 F2Step·F2StepNote로 기록 (중단 안내의 '완료 | 멈춤'이 평소 이어서 하기와 같게)
        ;  - 로그에는 판정 결과·이유만 (계약번호·칸 값은 남기지 않음)
        resumeAtProd := false
        if (drawer.isSearchOpen && uiaPencil.alreadyEditing && !UIAHelper.recModalSeen) {   ; 출처 조건 뺌 (검토 지적 #26·#37 - 위 설명)
            resumeInline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true, true)   ; 2단계 InlineReady와 같은 읽기 (값 포함)
            resumeWhy := F2ResumeAtProductWhy(resumeInline, CurrentContractNo, UIAHelper.recModalSeen)
            resumeDrawer := 0, resumeTabSeen := false
            if (resumeWhy == "") {
                if !WaitStableRect(() => (resumeDrawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 1000, &resumeTabSeen)
                    resumeWhy := !IsMacroRunning ? "중지됨" : resumeTabSeen ? "제품검색 탭 위치가 멈추지 않음" : "제품검색 탭 못 찾음"
                else if (UIAHelper.recModalSeen)
                    resumeWhy := "추천 창이 떠 있음"   ; 아래 1-1단계의 RecModalBlocks가 이 읽기 결과로 원인 안내 후 멈춤
            }
            if (resumeWhy == "") {
                resumeAtProd := true
                drawer := resumeDrawer   ; 5단계에 넘길 서랍 = 방금 새로 읽은 결과 (제품검색 탭 위치가 멈춘 것을 확인한 스캔)
                if (drawer.utilityBtn)   ; 하단 '검색 도구' 단추 좌표도 새 결과로 (2부 서랍 최소화 예비 좌표 - Step3Context)
                    searchToolX := drawer.utilityBtn.cx, searchToolY := drawer.utilityBtn.cy
                Log("F2   이어서 하기: 서랍 열린 채 제품 단계부터 (구독여부 'Y'·같은 계약번호 확인 -> 서랍 접기·연필·Y·계약번호·서랍 열기 생략)"
                    . ((prevNote != "") ? " / 계약번호 출처 이전 값" : ""))   ; 출처만 (번호 없음) - 검토 지적 #26·#37
            } else
                Log("F2   이어서 하기(서랍 열린 채) 안 함: " resumeWhy " -> 서랍 접기부터 지금 경로")
        }
        if (drawer.isSearchOpen && !resumeAtProd) {
            Tip("🔽 [F2] 열려 있는 검색 도구 서랍 최소화 중...", 0)
            F2Step("검색 도구 서랍 접기", false)
            if RecModalBlocks("검색 도구 서랍 접기", false)   ; 시작 스캔에서 추천 창이 보임 -> 추천 창 위의 '최소화' 자리를 누르지 않음
                return
            ; 하단 '검색 도구' 단추(서랍 여닫기 토글)를 먼저 씀 - 없을 때만 서랍 머리글 '최소화'
            ;  (개발 PC 실제 세일즈포스 시험 2026-10-22: 백그라운드 클릭으로 '최소화'는 Invoke가 성공으로 답해도 서랍이 접히지 않았고,
            ;   '검색 도구' 단추는 열기·접기 모두 됨)
            clicked := (searchToolX || searchToolY) ? SafeClick(searchToolX, searchToolY, 65, 60, drawer.utilityBtn)
                     : drawer.minBtn ? SafeClick(drawer.minBtn.cx, drawer.minBtn.cy, 65, 60, drawer.minBtn) : false
            ; 서랍이 실제로 접힌 것을 확인한 뒤에만 연필 클릭 (고정 250ms 뒤 클릭하면 접히는 중인 서랍 안으로 클릭이 들어갈 수 있음)
            ;  - 스캔 실패도 '닫힘'처럼 보이므로 하단 '검색 도구' 단추와 연필이 다시 보일 때만 '접힘'으로 판정
            ;  - 연필 좌표도 접힌 뒤 화면에서 새로 받음 (서랍을 연 채 시작한 경우 = 처음부터 닫혀 있던 경우와 같은 상태에서 진행)
            ;  - 최소화는 토글 단추라 다시 누르지 않음 (접히지 않으면 안내 후 중단)
            closedEntry := 0
            DrawerFolded() {
                scanE := UIAHelper.ScanF2Entry(chromeHwnd, sfY1, sfY2, entryFull)   ; 처음 연필을 찾은 것과 같은 읽기
                return (scanE.pencil && scanE.drawer.utilityBtn && !scanE.drawer.isSearchOpen) ? (closedEntry := scanE) : 0
            }
            if (!clicked || !WaitUntil(DrawerFolded, 3000, 50, 2)) {
                if RecModalBlocks("검색 도구 서랍 접기", false)   ; 접힘 대기 중 추천 창이 뜬 경우 (원인 안내 + 추천 메뉴)
                    return
                Tip("⚠️ 검색 도구 서랍이 접히지 않아 F2를 중단합니다.`n(서랍을 직접 최소화한 뒤 F2를 다시 눌러주세요)", 3500)
                return
            }
            uiaPencil := closedEntry.pencil
            pencilX := uiaPencil.x
            pencilY := uiaPencil.y
            drawer := closedEntry.drawer
            searchToolX := drawer.utilityBtn.cx
            searchToolY := drawer.utilityBtn.cy
        }

        ; [2~3단계 건너뛰기] 개선사항 12번 ① (2026-10-22 사용자 요청: 추천대로) - 위 1-1단계에서 '이어서 하기'(resumeAtProd)로 정했으면
        ;  연필·구독여부 'Y'·계약번호 입력을 하지 않고 4단계(서랍이 이미 열려 있어 열기 생략) -> 5단계 '제품검색 탭'으로 바로 감
        ;  (아래 2~3단계 코드는 그대로 - 이 if 블록으로 감싸 들여쓰기만 한 칸 들어감 / 건너뛴 단계는 else에서 진행 기록만)
        if (!resumeAtProd) {
            ; ---------------------------------------------------------
            ; [2단계] 구독여부 연필 클릭 -> 인라인 편집창 UIA 감지 -> 'Y' 옵션(50007) 직접 선택
            ;  - 'Y' 옵션은 필드 아래로 펼쳐지므로 탐색 하한을 창 하단(rect[4])까지 확장
            ;  - 'Y' 옵션을 끝내 못 찾으면 상대 이동({Down}{Enter})으로 엉뚱한 값을 고르지 않도록 F2 중단
            ; ---------------------------------------------------------
            Tip("✏️ [F2] 구독여부 'Y' 선택", 0)
            F2Step("구독여부 'Y' 선택")
            inline := { isReady: false, subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }

            ; 인라인 편집 모드(구독여부 콤보 / 구독계약번호 50004)가 보이는 즉시 진행 (최대 3초)
            ;  - 이미 편집 중인 화면에서 시작한 경우도 같은 조건으로 대기 (편집칸이 아직 다 그려지지 않은 경우 대비)
            ;  - 이 스캔에서 구독계약번호 칸의 현재 값도 읽음 (이어서 하기: 이미 같은 계약번호면 입력 생략 - 3단계)
            if RecModalBlocks("연필 클릭", false)   ; F2 전에 직접 누른 'AI 추천'의 결과 창이 떠 있음 (시작 스캔 기준)
                return
            if (!uiaPencil.alreadyEditing) {
                if !SafeClick(pencilX, pencilY, 65, 200, uiaPencil) ; 1) 연필 클릭 (클릭 거부 시 이후 입력도 보내지 않음)
                    return
            }
            ; 편집칸 대기 스캔 횟수·시간 (아래 첫 콤보 클릭 진단 기록용) / 콤보 펼침 상태도 함께 읽음 (콤보 1개만 크롬 왕복 3회 - 진단 기록용)
            inlineStat := { n: 0, t0: A_TickCount }
            ; [편집칸이 화면 밖으로 밀린 경우] 연필을 누르자 편집 모드가 열리며 페이지가 크게 스크롤돼 편집칸이 범위 밖에 있으면(hidden)
            ;  그 칸을 담은 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음 (1회 - 연필 찾기 [스크롤된 화면 대응]과 같은 방식, 클릭·키 입력 없음)
            ;  (개발 PC 실제 세일즈포스 시험 2026-10-22: 백그라운드로 연필을 누르자 편집칸이 화면 위 밖(y -13)으로 밀려 '편집칸 미발견'이 될 뻔함)
            inlineScrolled := false
            InlineMatch(ct, name, rc) => ((ct == 50000 || ct == 50003) && name == "구독여부" && rc.w > 40) ? 1 : (ct == 50004 && name == "구독계약번호") ? 2 : 0
            InlineReady() {
                inlineStat.n += 1
                inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true, true)
                if (!(inline.subCombo || inline.contractEdit) && inline.hidden && !inlineScrolled && IsMacroRunning) {
                    inlineScrolled := true
                    inlineScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50003, 50004), InlineMatch, "편집칸스크롤")
                    Log("F2   구독여부 편집칸이 범위 밖(편집 모드가 열리며 스크롤됨) -> " (inlineScroll != "" ? "스크롤 영역 " inlineScroll : "움직일 스크롤 영역 없음"))
                }
                return (inline.subCombo || inline.contractEdit)
            }
            WaitUntil(InlineReady, 3000)
            inlineStat.ms := A_TickCount - inlineStat.t0
            if (!inline.contractEdit && uiaPencil.contractEdit)
                inline.contractEdit := uiaPencil.contractEdit
            ; 편집칸 대기 스캔에서 추천 창이 보임 -> 콤보를 누르지 않음 (편집칸을 못 찾은 경우도 추천 창 안내 우선)
            ;  (이하 1부 클릭 전 확인은 모두 바로 앞 ScanInlineSubFields·서랍 스캔 결과를 씀 - 추가 스캔 없음)
            if RecModalBlocks("구독여부 'Y' 선택", false)
                return
            ; 계약번호 칸 현재 값 (이 스캔에서 읽은 값만 인정 / 'Y'를 새로 고르면 그 뒤 스캔 값으로 바꿈, 못 읽으면 "" = 확인 안 됨 -> 입력)
            contractVal := (inline.contractEdit && inline.contractEdit.HasOwnProp("value")) ? inline.contractEdit.value : ""

            ; 구독여부 콤보 위치: 화면에서 찾은 구독여부 콤보단추만
            ;  - 계약번호 칸만 보이고 콤보를 못 찾음: 중단 (v5의 '계약번호 칸 x-263' 추정 좌표 클릭은 v6에서 뺌)
            ;  - 편집칸이 안 보임: 중단 (기존 '연필 자리를 콤보로 보고 다시 누르기'는 근처 다른 드롭다운의 'Y'를 고를 수 있어 제거)
            if (inline.subCombo) {
                comboX := inline.subCombo.cx
                comboY := inline.subCombo.cy
            } else if (inline.contractEdit) {
                Log("F2   구독여부 콤보 미발견 (계약번호 칸만 보임) -> 중단")
                Tip("⚠️ 구독여부 드롭다운을 찾지 못해 F2를 중단합니다.`n(편집 모드가 열린 상태입니다. 구독여부 'Y'와 계약번호를 직접 입력하거나 편집을 취소해 주세요)", 4000)
                return
            } else {
                Log("F2   구독여부 편집칸 미발견 -> 중단")
                Tip("⚠️ 구독여부 편집칸이 열리지 않아 F2를 중단합니다.`n(화면의 구독여부 편집 상태를 확인한 뒤 F2를 다시 눌러주세요)", 3500)
                return
            }
            ; 'Y' 옵션은 구독여부 콤보 바로 아래에 펼쳐진 것만 인정 (가로 200px 이내 - 다른 Y/N 드롭다운의 'Y' 오선택 방지)
            ;  (스캔이 화면의 'Y' 항목 중 콤보에 가장 가까운 것을 돌려줌 - 6.1.2부터, 예전에는 처음 만난 것)
            IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)

            ; 드롭다운이 이미 열려 있으면('Y' 옵션이 보이면) 콤보 클릭 생략 (재클릭 시 드롭다운이 닫혀 버림)
            yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0
            ySeen := false
            ; [이어서 하기] UIA로 찾은 실제 구독여부 콤보의 현재 값이 정확히 'Y'이고 드롭다운이 닫혀 있으면('Y' 옵션 안 보임) 드롭다운 선택 생략
            ;  - 중단 뒤 다시 F2를 누른 경우 (이미 고른 'Y'를 다시 열고 고르지 않음)
            ;  - 애매하면 건너뛰지 않음: 값을 못 읽음("") / 다른 값('--없음--' 등) / 드롭다운이 열려 있음 -> 기존처럼 선택
            yAlready := (!yOpt && inline.subCombo.value == "Y")
            if (yAlready) {
                Log("F2   구독여부 값이 이미 'Y' -> 드롭다운 선택 생략 (이어서 하기)")
                F2StepNote(" (이미 Y)")
            } else if (!yOpt) {
                contractVal := ""                       ; 콤보를 열었다 -> 계약번호 칸 값은 다시 확인한 값만 인정 ('Y'를 고르면 아래에서 다시 읽음)
                ; [진단 기록] 첫 콤보 클릭 직전 상태 (첫 클릭이 먹지 않는 일이 다시 생기면 원인 구분용: 무시 / 위치 어긋남 / 이미 펼쳐짐, 개인정보 없음)
                sc0 := inline.subCombo
                Log("F2   구독여부 콤보 첫 클릭: 편집칸 대기 " inlineStat.n "회 " inlineStat.ms "ms / 콤보 " comboX "," comboY
                    . (sc0 ? " " sc0.w "x" sc0.h " / 펼침 패턴 " sc0.expP " aria " sc0.expA " / 값 '" sc0.value "'" : ""))
                firstX := comboX, firstY := comboY
                if !SafeClick(comboX, comboY, 65, 60, inline.subCombo)   ; 펼침 안착 고정 대기 대신 아래에서 'Y' 옵션 위치가 멈출 때까지 확인
                    return
                yStat := { n: 0, t0: A_TickCount, logged: false }   ; 'Y' 대기 스캔 횟수 / 마지막 콤보 클릭 시각 ('Y'가 처음 보인 시점 기록용)

                ; 드롭다운 내부 'Y' 옵션(ControlType: 50007, slds-listbox__option, 중심: 832, 689)이 나타나고
                ; 펼침 애니메이션이 끝나 위치가 멈출 때까지 조건 대기 (연속 두 번 스캔한 위치가 2px 이내로 같으면 그 좌표)
                ; [6.2.0 목록 안 'Y'] (2026-10-23 사용자 선택: 목록 안 'Y' 바로 누르기)
                ;  - 편집 모드를 연 직후 목록을 처음 열면 크롬이 약 5초 동안 'Y' 위치를 화면 밖으로 알려 줌 (업무 PC 6.1.3 진단 로그 10:30
                ;    - UIAHelper.ScanInlineSubFields의 listY 설명) -> 예전에는 3초 기다린 뒤 멈춤 (고객마다 첫 F2에서 가끔, 다시 누르면 됨)
                ;  - 화면 안 'Y'가 콤보 가까이에 없을 때만: 부모가 '구독여부' 목록(50008)이고 콤보가 펼쳐진 'Y'를 그대로 씀 (listY 표시를 붙여 돌려줌)
                ;    -> 아래 SafeClick은 찾아 둔 그 요소에 바로 누름 동작(Invoke)을 보내므로 좌표가 틀려도 됨 (좌표로 다시 찾지 않음)
                ;    -> 로그는 WaitStableRect가 실제로 고른 뒤, 누르기 바로 앞에서 1줄 (검토 지적 2026-10-23: 고르기 전에 찍으면 누른 것과 다를 수 있음)
                ;  - 누른 뒤 구독여부 값이 'Y'가 됐는지 확인(아래 [Y 반영 확인])은 그대로 -> 안 되면 계약번호 입력 전에 멈춤
                ;  - 업무 PC 6.2.0 로그 2026-10-23 11:44: 콤보 클릭 뒤 171ms에 화면 밖 'Y'(창 기준 -9275,691)를 골라 눌렀고 값 'Y' 확인
                ScanSubYOption() {
                    yStat.n += 1
                    s := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], false, false, true)
                    if (s.contractEdit)
                        inline.contractEdit := s.contractEdit
                    if (s.subCombo)
                        inline.subCombo := s.subCombo
                    if !IsSubYOption(s.yOption) {
                        if (s.yListOpt) {
                            s.yListOpt.listY := true
                            return s.yListOpt
                        }
                        return 0
                    }
                    if (!yStat.logged) {   ; 'Y'가 처음 보인 시점 (아래 1초 확인 기준이 맞는지 실측용)
                        yStat.logged := true
                        Log("F2   'Y' 옵션 처음 보임: 콤보 클릭 뒤 " (A_TickCount - yStat.t0) "ms (대기 스캔 " yStat.n "회째)")
                    }
                    return s.yOption
                }
                ; [펼침 상태 확인] 콤보·계약번호 칸 좌표도 함께 갱신 -> 반환: 2 = 'Y' 보임 / 1 펼침 / 0 접힘(확실) / -1 판정 불가(콤보 없음 포함)
                ReadComboState() {
                    chk := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true)
                    if (chk.contractEdit)
                        inline.contractEdit := chk.contractEdit
                    if (!chk.subCombo)
                        return -1
                    inline.subCombo := chk.subCombo
                    return IsSubYOption(chk.yOption) ? 2 : chk.subCombo.expanded
                }
                ; [재클릭 1회] 콤보가 '접힘'으로 확인됐을 때만 (펼침 확인 스캔에서 새로 받은 콤보 좌표로)
                ;  - 반환: true = 다시 누름 / false = 중단 (호출부는 바로 return)
                ReclickCombo(why) {
                    if RecModalBlocks("구독여부 'Y' 선택", false)   ; 재클릭 전 (펼침 확인 스캔 결과 - 'Y'가 안 보인 원인이 추천 창일 수 있음)
                        return false
                    comboX := inline.subCombo.cx, comboY := inline.subCombo.cy   ; 'Y' 옵션 인정 기준도 새 콤보 위치 기준으로
                    Log("RETRY 구독여부 콤보 재클릭 (" why ", 첫 클릭 대비 dx " (comboX - firstX) " dy " (comboY - firstY) ")")
                    if !SafeClick(comboX, comboY, 65, 60, inline.subCombo)
                        return false
                    yStat.t0 := A_TickCount
                    return true
                }
                NotYValue() => !(inline.subCombo && inline.subCombo.value == "Y")

                ; [1단계] 클릭 뒤 1초 동안 'Y' 대기 (평소 0.3~0.5초에 보임)
                retried := false
                yOpt := WaitStableRect(ScanSubYOption, 1000, &ySeen)
                ; [헛대기 줄이기] 1초 동안 'Y'가 한 번도 안 보이면 바로 펼침 상태 확인 (기존: 3초를 다 기다린 뒤 확인)
                ;  - 0.2초 간격으로 2회 연속 '접힘(0)'일 때만 1회 다시 누름 (첫 클릭이 늦게 처리되는 중이면 두 클릭이 겹쳐 닫힐 수 있어 한 번 더 확인)
                ;  - '펼침'·판정 불가·'Y' 보임이면 다시 누르지 않고 기존처럼 3초까지 기다림
                if (!yOpt && !ySeen && IsMacroRunning && NotYValue()) {
                    st1 := ReadComboState(), st2 := ""
                    if (st1 == 0) {
                        Sleep(200)
                        st2 := ReadComboState()
                    }
                    Log("F2   'Y' 옵션 1초 미표시 -> 구독여부 콤보 펼침 상태 " st1 (st2 != "" ? " / 0.2초 뒤 " st2 : "") " (2 Y 보임 / 1 펼침 / 0 접힘 / -1 판정 불가)")
                    if (st1 == 0 && st2 == 0 && NotYValue()) {
                        if !ReclickCombo("1초 시점 접힘 2회 확인")
                            return
                        retried := true
                    }
                }
                ; [2단계] 남은 대기: 다시 눌렀으면 그때부터 3초 / 아니면 첫 클릭 기준 3초가 되도록 2초 더 (기존 한도)
                if (!yOpt && IsMacroRunning) {
                    ySeen2 := false
                    yOpt := WaitStableRect(ScanSubYOption, retried ? 3000 : 2000, &ySeen2)
                    ySeen := (ySeen || ySeen2)
                }
                ; [최종 확인] 1초 시점에 다시 누르지 않았고 3초 동안 'Y'가 한 번도 안 보였으면 기존처럼 펼침 상태를 읽어 '접힘'일 때만 1회 다시 누름
                if (!yOpt && !ySeen && !retried && IsMacroRunning && NotYValue()) {
                    expandSt := ReadComboState()
                    Log("F2   'Y' 옵션 미표시 -> 구독여부 콤보 펼침 상태 " expandSt " (2 Y 보임 / 1 펼침 / 0 접힘 / -1 판정 불가)")
                    if (expandSt == 0 && NotYValue()) {
                        if !ReclickCombo("접힘 확인")
                            return
                        ySeen3 := false
                        yOpt := WaitStableRect(ScanSubYOption, 3000, &ySeen3)
                        ySeen := (ySeen || ySeen3)
                    } else if (expandSt == 2) {   ; 확인하는 사이 'Y'가 보임 -> 위치가 멈출 때까지 한 번 더 대기
                        ySeen4 := false
                        yOpt := WaitStableRect(ScanSubYOption, 1500, &ySeen4)
                        ySeen := true
                    }
                }
            }
            if RecModalBlocks("구독여부 'Y' 선택", false)   ; 'Y' 옵션 대기 스캔에서 추천 창이 보임 ('Y'를 못 찾은 경우도 추천 창 안내 우선)
                return
            if (yAlready) {
                ; 위에서 드롭다운 선택 생략 (계약번호 칸 좌표·값은 편집 모드 확인 스캔 결과 그대로)
            } else if (yOpt) {
                ; [Y 전후 계약번호 칸 위치 기록] 개선사항 4번 B-1 (2026-10-22 사용자 요청: 추천대로) - 'Y' 클릭 뒤 대기(200ms)는 줄이지 않고 로그만
                ;  - 'Y' 클릭 직전 계약번호 칸 y(위 'Y' 대기 스캔·편집칸 스캔이 갱신한 inline.contractEdit)와
                ;    아래 'Y' 반영 확인(최대 1초) 루프의 마지막 스캔에서 받은 계약번호 칸 y의 차이(dy)를 1줄로 남김
                ;  - 목적: 'Y'를 고른 뒤 종속 필드가 나타나 계약번호 칸이 실제로 밀리는지·얼마나 밀리는지 실측
                ;    (대기를 줄이려면 위치 안정 확인(WaitStableRect)을 더해야 하는지 이 로그를 본 뒤 결정 - 지금은 동작 변경 없음)
                ;  - 추가 스캔 없음 (이미 하는 스캔 결과 재사용) / 좌표 차이와 경과 ms만 (칸 이름·값 없음)
                yPreEditY := (inline.contractEdit && inline.contractEdit.HasOwnProp("cy")) ? inline.contractEdit.cy : ""
                ; [6.2.0 목록 안 'Y'] 고른 'Y'가 화면밖·크기 0·범위 밖으로 잡힌 목록 안 항목이면 누르기 직전에 1줄 (위치는 창 기준 - 화면 밖이면 음수)
                if (yOpt.HasOwnProp("listY"))
                    Log("F2   'Y' 옵션 위치가 화면 밖·범위 밖으로 잡힘 (창 기준 " (yOpt.x - rect[1]) "," (yOpt.y - rect[2]) " " yOpt.w "x" yOpt.h
                        . ") -> 구독여부 목록 안·콤보 펼침 확인, 그 항목을 바로 누름: 콤보 클릭 뒤 " (A_TickCount - yStat.t0) "ms")
                yClickTick := A_TickCount
                if !SafeClick(yOpt.cx, yOpt.cy, 65, 200, yOpt)
                    return
                ; [Y 선택 뒤 좌표 갱신] 'Y' 선택 뒤 종속 필드가 나타나 화면이 밀릴 수 있어 계약번호칸 좌표를 새로 받음 (못 찾으면 기존 좌표)
                ;  - 같은 스캔에서 계약번호 칸 값도 다시 읽음 ('Y' 선택 뒤 값만 인정 / 칸을 못 찾으면 "" = 확인 안 됨 -> 입력)
                ; [Y 반영 확인] (검토 확정 지적 2026-10-22 - 백그라운드 클릭은 '동작을 보냄 = 성공'이라 값이 안 바뀌어도 그대로 진행할 수 있음:
                ;  업무 PC 1차 시험에서 'Y'를 눌렀는데 값이 '--없음--'으로 남은 채 계약번호 입력으로 넘어간 실측)
                ;  - 최대 1초 동안 구독여부 값이 'Y'가 되는지 확인 (되는 즉시 진행)
                ;  - 값을 읽었는데 'Y'가 아니면(예: '--없음--') 계약번호 입력 전에 안내 후 중단 / 값을 못 읽으면("" - 콤보 못 찾음 포함) 기존처럼 로그만 남기고 진행
                yAfter := 0
                WaitUntil(() => ((yAfter := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], false, true)).subCombo && yAfter.subCombo.value == "Y"), 1000, 100, 2)
                if !IsObject(yAfter)   ; 대기 시작 전에 중지됨 (Esc 등)
                    return
                ; [Y 전후 계약번호 칸 위치 기록] (위 B-1 주석) - 이 확인 루프의 마지막 스캔(yAfter) 기준, 칸을 한쪽이라도 못 찾았으면 dy=? + 어느 쪽인지
                yPostEditY := (yAfter.contractEdit && yAfter.contractEdit.HasOwnProp("cy")) ? yAfter.contractEdit.cy : ""
                Log("F2   Y 뒤 계약번호 칸 dy=" ((yPreEditY != "" && yPostEditY != "") ? (yPostEditY - yPreEditY)
                        : "? (클릭 전 칸 " (yPreEditY != "" ? "있음" : "없음") " / 뒤 칸 " (yPostEditY != "" ? "있음" : "없음") ")")
                    . " (클릭 뒤 " (A_TickCount - yClickTick) "ms 스캔 기준)")
                if (yAfter.contractEdit)
                    inline.contractEdit := yAfter.contractEdit
                contractVal := (yAfter.contractEdit && yAfter.contractEdit.HasOwnProp("value")) ? yAfter.contractEdit.value : ""
                yVal := yAfter.subCombo ? yAfter.subCombo.value : ""
                Log("F2   Y 선택 뒤 구독여부 값='" (yAfter.subCombo ? yVal : "(콤보 없음)") "'")
                if (yVal != "" && yVal != "Y") {
                    Log("F2   구독여부 'Y' 반영 안 됨 -> 계약번호 입력 전 중단")
                    Tip("⚠️ 구독여부 'Y'를 눌렀지만 값이 '" yVal "'로 남아 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 4000)
                    return
                }
            } else if (inline.subCombo && inline.subCombo.value == "Y") {
                ; 'Y' 옵션은 못 찾았지만 콤보 현재 값이 이미 'Y' -> 그대로 진행 (수동으로 Y 선택 후 F2 재실행한 경우 등)
            } else if (ySeen) {
                ; 'Y' 옵션은 보였지만 위치가 계속 바뀜 -> 움직이는 목록을 누르면 다른 값이 선택될 수 있어 중단
                Tip("⚠️ 구독여부 'Y' 옵션 위치가 멈추지 않아 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
                return
            } else {
                Tip("⚠️ 구독여부 'Y' 옵션을 찾지 못해 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
                return
            }

            ; ---------------------------------------------------------
            ; [3단계] 구독계약번호 입력칸(ControlType: 50004, slds-input, 중심: 1212, 615) UIA 직접 클릭 -> 계약번호 입력
            ; ---------------------------------------------------------
            ; [이전 값 표시] 개선사항 8번 ① (2026-10-22 사용자 요청: 추천대로) - 엑셀 셀·클립보드·업무.txt 어디서도 못 찾아 기억해 둔 번호를 쓰면 '(이전 F2 값)'
            ;  (직전 고객 번호가 새 고객 화면에 이어지는 것을 알아챌 수 있도록 - 동작은 그대로, 안내만)
            ;  - prevNote는 1) 상담 창 이동 직전에 정함 (검토 지적 #4: 첫 진행 툴팁에도 같은 표시 - 여기서 다시 정하지 않음)
            ;  - 검토 지적 #26·#37 (2026-10-22): 완료 표기(F2StepNote - 중단 안내의 완료 목록)에도 '이전 F2 값'을 남김 (이어서 하기 경로와 같은 표기)
            Tip("📋 [F2] 계약번호 [" CurrentContractNo "] 입력" prevNote, 0, "📋 [F2] 계약번호 입력 (" StrLen(CurrentContractNo) "자리)" prevNote)   ; 로그에는 번호를 남기지 않음
            F2Step("계약번호 입력")
            F2StepNote(prevNote)   ; '이전 값'이 아니면 "" (표기 없음 - 예전과 같음)
            ; 입력칸은 UIA 좌표 필수 (기존 Tab 대체는 어느 칸으로 옮겨 갔는지 모른 채 ^a + 계약번호를 보내 다른 칸을 덮어쓸 수 있어 제거)
            if (!inline.contractEdit) {
                Log("F2   구독계약번호 칸 미발견 -> 중단")
                Tip("⚠️ '구독계약번호' 입력칸을 찾지 못해 F2를 중단합니다.`n(구독여부 선택 뒤 멈췄습니다. 계약번호는 직접 입력해 주세요)", 3500)
                return
            }
            ; [이어서 하기] 스캔으로 읽은 계약번호 칸 값이 이미 같은 계약번호(숫자만 비교)면 클릭·입력 생략
            ;  - 값을 못 읽었거나("") 다른 번호(직전 고객 번호 등)면 기존처럼 ^a + 입력으로 덮어씀
            ;  - 숫자·공백·하이픈 외 글자가 섞인 값은 애매하므로 건너뛰지 않음 (덮어씀)
            if (contractVal != "" && RegExMatch(contractVal, "^[\d\s\-]+$") && RegExReplace(contractVal, "\D") == CurrentContractNo) {
                Log("F2   구독계약번호 칸에 이미 같은 계약번호 -> 입력 생략 (이어서 하기)")
                F2StepNote(" (이미 입력됨" ((prevNote != "") ? ", 이전 F2 값" : "") ")")   ; 출처 '이전 값' 표기 (검토 지적 #26·#37)
            } else {
                if RecModalBlocks("계약번호 입력", false)   ; 'Y' 선택 뒤 스캔(또는 직전 스캔)에서 추천 창이 보임
                    return
                if !SafeClick(inline.contractEdit.cx, inline.contractEdit.cy, 65, 50, inline.contractEdit)   ; 클릭 거부 시 ^a + 계약번호 입력도 보내지 않음
                    return
                ; [포커스 확인] 클릭이 고정 머리글 등 다른 곳에 들어갔으면 ^a + 계약번호를 보내지 않음 (잘못된 칸 입력 방지)
                ;  - 커서가 '구독계약번호'이면 바로 진행 / 포커스를 읽을 수 없으면 기존처럼 진행 / 크롬 반영이 늦을 수 있어 최대 1초
                fn := "", fv := ""
                if !WaitUntil(() => (!UIAHelper.GetFocused(&fn, &fv, false) || fn == "구독계약번호"), 1000, 50, 2) {
                    if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 실패한 경우에만 스캔 1회: 클릭 사이에 추천 창이 떴으면 그 원인으로 안내
                        UIAHelper.recModalSeen := true
                        RecModalBlocks("계약번호 입력", false)
                        return
                    }
                    Log("F2   계약번호 칸 클릭 뒤 포커스가 다른 요소 -> 입력 전 중단")   ; 요소 이름은 남기지 않음
                    Tip("⚠️ 구독계약번호 칸에 커서가 들어가지 않아 F2를 중단합니다.`n(화면을 스크롤해 구독계약번호 칸이 보이게 한 뒤 F2를 다시 눌러주세요)", 3500)
                    return
                }

                Send("^a")
                Sleep(80)
                SendText(CurrentContractNo)
                ; [여유 대기] 계약번호 입력 완료 대기 (250ms)
                ;  (입력칸 값 확인으로 바꿔 봤으나 입력 직후 크롬 조회가 느려 실측 375ms로 오히려 길어져 고정 대기 유지)
                Sleep(250)
            }
        } else {
            ; [건너뛴 단계 기록] 개선사항 12번 ① - 중단 안내(F2ShowAbortNotice)의 '완료' 목록이 평소 이어서 하기(2·3단계 안의 건너뛰기)와 같게
            ;  (화면 입력 없음 - 1-1단계의 편집칸 스캔으로 구독여부 'Y'·같은 계약번호를 이미 확인함)
            ;  - 계약번호 출처가 '이전 값'이면 표기에 함께 (검토 지적 #26·#37 2026-10-22 - 이 경로는 3단계 툴팁이 없으므로
            ;    화면에는 첫 진행 툴팁 두 개(prevLine)와 중단 안내의 완료 목록에 나옴 / 위 3단계 '이미 입력됨'과 같은 표기)
            F2Step("구독여부 'Y' 선택")
            F2StepNote(" (이미 Y)")
            F2Step("계약번호 입력")
            F2StepNote(" (이미 입력됨" ((prevNote != "") ? ", 이전 F2 값" : "") ")")
        }

        ; ---------------------------------------------------------
        ; [4단계] 하단 유틸리티 바 '검색 도구' 순수 UIA 제어
        ;  - 1-1단계 스캔 결과(서랍을 접었다면 접힘을 확인한 스캔 결과)를 그대로 사용 (재스캔 없음)
        ;    (개선사항 12번 ① 이어서 하기면 1-1단계에서 새로 읽은 '열린 서랍' 결과 -> 아래 열기를 건너뛰고 5단계로)
        ;  - 서랍을 연 뒤 '제품검색' 탭이 나타나고 서랍이 올라오는 움직임이 멈출 때까지 조건 대기 (최대 3초, 고정 안착 대기 X)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 검색 도구 감지 중...", 0)
        F2Step("검색 도구 열기", false)
        if (resumeAtProd)   ; 개선사항 12번 ① - 서랍이 열린 채 이어서 함 (아래 열기 생략 - drawer는 1-1단계에서 새로 읽은 열린 서랍)
            F2StepNote(" (서랍 열린 채)")
        if (!drawer.isSearchOpen) {
            if (searchToolX == 0 && searchToolY == 0) {
                ; [다음 행동 안내] 개선사항 11번 ① 축소판 - 구독여부·계약번호는 이미 넣은 뒤 (F2를 다시 누르면 화면에서 확인되는 그 단계는 건너뜀)
                Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못했습니다."
                    . "`n👉 검색 도구 서랍을 직접 연 뒤 F2를 다시 눌러 주세요.", 3000)
                UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
                return
            }
            if RecModalBlocks("검색 도구 열기", false)
                return

            if !SafeClick(searchToolX, searchToolY, 65, 60, drawer.utilityBtn)   ; 검색 도구 서랍 열기 (애니메이션 안착은 아래 위치 안정 확인으로)
                return
            ; '제품검색' 탭이 보이고, 연속 두 번 스캔한 탭 위치가 2px 이내로 같을 때(서랍이 다 올라옴)의 스캔 결과 사용
            tabSeen := false
            if !WaitStableRect(() => (drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 3000, &tabSeen) {
                if RecModalBlocks("검색 도구 열기", false)   ; 서랍 대기 중 추천 창이 뜬 경우 (원인 안내 + 추천 메뉴)
                    return
                ; [다음 행동 안내] 개선사항 11번 ① 축소판 - 두 경우 모두 같은 한 줄 (서랍이 다 열린 것을 눈으로 확인한 뒤 F2 다시)
                Tip((tabSeen ? "⚠️ 검색 도구 서랍이 움직임을 멈추지 않아('제품검색' 탭 위치 확인 실패) F2를 중단합니다."
                             : "⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다.")
                    . "`n👉 검색 도구 서랍이 다 열려 '제품검색' 탭이 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
                ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만) - 탭을 한 번도 못 본 경우만 (위치가 멈추지 않은 경우는 WaitStableRect가 마지막 위치를 이미 기록)
                if (!tabSeen)
                    UIAHelper.LogNearMiss(chromeHwnd, "제품검색 탭", [50019], ["제품검색"])
                return
            }
        }

        ; ---------------------------------------------------------
        ; [5단계] '제품검색' 탭(SRH_Prod__item) 클릭 (UIA 좌표 필수 - 미발견 시 추정 좌표로 클릭/입력하지 않고 중단)
        ; ---------------------------------------------------------
        Tip("📂 [F2] 제품검색 탭 선택", 0)
        if (!drawer.prodTab) {
            ; [다음 행동 안내] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로)
            Tip("⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다."
                . "`n👉 검색 도구 서랍이 다 열려 '제품검색' 탭이 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
            UIAHelper.LogNearMiss(chromeHwnd, "제품검색 탭", [50019], ["제품검색"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
            return
        }
        prodTabX := drawer.prodTab.cx
        prodTabY := drawer.prodTab.cy
        if RecModalBlocks("제품검색 탭 선택", false)
            return

        clickTick := A_TickCount
        SafeClick(prodTabX, prodTabY, 65, 60, drawer.prodTab)

        ; 탭이 실제로 '제품검색'으로 전환된 뒤의 패널('Search' 입력창 / 저장 / 최소화 단추) 좌표 사용
        ; (전환 전 증상검색 패널을 제품검색 패널로 착각해 이전 고객 목록을 고르는 사고 방지)
        if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick)) {
            if RecModalBlocks("제품검색 탭 선택", false)
                return
            ; [다음 행동 안내] 개선사항 11번 ① 축소판 - 탭을 직접 눌러 둔 뒤 F2 다시 (같은 탭을 다시 눌러도 결과가 같은 동작)
            Tip("⚠️ 검색 도구가 '제품검색' 탭으로 전환된 것을 확인하지 못해 F2를 중단합니다."
                . "`n👉 검색 도구에서 '제품검색' 탭을 직접 누른 뒤 F2를 다시 눌러 주세요.", 3000)
            return
        }
        drawer := drawerNow

        ; ---------------------------------------------------------
        ; [6단계] 'Search' (제품명(중) 검색) 입력창 클릭 -> 기존 내용 삭제 후 제품군 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (추정 좌표 클릭 후 ^a{Backspace}로 다른 칸(계약번호 등)을 지우는 사고 방지)
        ;  - 6.3.0부터 매번 검색 (예전의 같은 검색어 재검색 생략은 뺌 - 아래 [제품 검색은 매번 + 새로 하는 것처럼])
        ; ---------------------------------------------------------
        if (!drawer.searchInput) {
            ; [다음 행동 안내] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로)
            Tip("⚠️ 제품검색 'Search' 입력창을 찾지 못해 F2를 중단합니다."
                . "`n👉 검색 도구 서랍의 '제품검색' 화면(Search 칸)이 다 보이는지 확인한 뒤 F2를 다시 눌러 주세요.", 3000)
            UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
            return
        }
        inputX := drawer.searchInput.cx
        inputY := drawer.searchInput.cy
        drawerLeftX  := drawer.searchInput.x
        treeMinY     := drawer.searchInput.y + 25
        F2Step("제품 검색", false)   ; 검색 도구 입력칸 (상담 기록 값이 아님 -> 완료 목록에는 넣지 않음)

        prodInfo := GetProductInfo(CurrentProductGroup)

        ; 검색 전 목록 기준: 스캔 실패를 '빈 목록'으로 보지 않음 (실패 기준이면 화면에 남은 이전 고객 목록도 '갱신됨'으로 채택될 수 있음)
        if !IsObject(midBefore := ScanTreeBaseline(chromeHwnd, 2, drawerLeftX, treeMinY, true)) {   ; 모든 행 선택 상태도 (아래 midSelCnt)
            Tip("⚠️ 제품 목록 화면을 읽지 못해 F2를 중단합니다. (화면 스캔 실패 - 잠시 뒤 F2를 다시 눌러주세요)", 3000)
            return
        }
        midBeforeOk := (!UIAHelper.treeMixed && !UIAHelper.treeScrolled)   ; 검색 전 목록을 제대로 읽었는지 (열 섞임·스크롤이면 비운 목록 - 멈춤 로그에서 '모름', 5차 점검 지적)
        if RecModalBlocks("제품 검색", false)
            return
        midSigBefore := UIAHelper.TreeSignature(midBefore)
        ; [매핑 없음 표시] 개선사항 6번 ② (2026-10-22 사용자 요청: 추천대로) - 제품군이 [제품매핑]에 없으면 진행 툴팁(화면)에 그 사실을 덧붙임
        ;  - 화면 툴팁에는 원문 검색어가 이미 나오지만 '매핑에 없어 이름 그대로 검색하고 1번째 항목을 고른다'는 사실은 보이지 않았음
        ;  - 로그(logMsg)는 지금처럼 ProductLogLabel('(매핑 없는 제품군)' - 원문 금지)만 (이 꼬리표는 화면에만)
        mapNote := (prodInfo.HasOwnProp("unmapped") && prodInfo.unmapped) ? "`n(제품매핑에 없음 → 이름 그대로 검색, 1번째 항목)" : ""
        ; [제품 검색은 매번 + 새로 하는 것처럼] 6.3.0 (2026-10-23 사용자 요청)
        ;  - 예전: 입력창 검색어가 같고 화면 목록이 직전 F2에서 같은 검색어로 성공한 목록과 같으면 재검색을 생략 (같은 제품 연속 상담 때 빠르게)
        ;  - 업무 PC 6.2.0 로그 2026-10-23 11:44: 그 생략 경로에서 제품(중)·(소)가 이미 선택된 채였음 -> 제품(중)은 '이미 선택됨'으로 건너뛰고
        ;    제품(소)는 '기본동작(이미 선택됨)'으로 눌렀지만 세일즈포스가 받지 않아 증상 검색 결과가 0개
        ;    (업무 PC uia_test F10: 그 제품(소) 행 50024 선택=1, 패턴 ExpandCollapse·SelectionItem·LegacyIAccessible - Invoke 없음
        ;     / 사용자 확인: 손으로 한 번 더 누르면 증상이 나옴 / 선택 안 된 행을 고르는 평소 방식은 업무 PC에서 계속 됨)
        ;  - 그래서 매번 검색하고, 이전 선택을 참조하는 로직(이미 선택됨이면 건너뛰기·같은 제품(중)의 제품(소) 목록 기억·직전 결과와 같으면 인정)을 모두 뺌
        ;    (사용자 요청: "새로 하는 것처럼 그냥 하면 됨, 이전 선택된 내용에 대해 참조하는 로직을 쓰지 마")
        ;  - 새 목록 신호 = 그 목록의 선택이 풀림 (사용자 확인 2026-10-23: 검색하면 제품(중)만 새로 그려지며 선택이 풀리고,
        ;    제품(중)을 고르면 제품(소)가 새로 그려지며 선택이 풀림 - 업무 PC 스크린샷: 검색 직후 제품(중) 선택 풀림, 제품(소) '트롬'은 선택된 채)
        ;    -> midSelCnt: 검색 전 제품(중) 목록에서 선택된 행 수 (1 이상이면 아래 대기가 '선택이 모두 풀린 목록'만 새 결과로 인정 - WaitDrawerTreeItem selBefore)
        midSelCnt := UIAHelper.SelectedCount(midBefore)
        Tip("✍️ [F2] 제품 검색: " prodInfo.mid mapNote, 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo))
        ; 검색 전 제품(중) 목록 서명 기록 -> 검색 결과가 실제로 갱신된 뒤에만 행 선택 (이전 고객 검색 결과 오선택 방지)
        midPrevSig := midSigBefore

        ; [Search 칸 커서 확인] 개선사항 4번 B-2 (2026-10-22 사용자 요청: 추천대로)
        ;  - 클릭 뒤 고정 대기 120 -> 50ms + 커서 확인 조건 대기
        ;    (검토 지적 #11 2026-10-22 바로잡음: 예전 주석의 '계약번호 칸과 같은 방식'은 틀림 - 계약번호 칸은 포커스 이름이 '구독계약번호'인 것을
        ;     확인해야 진행하지만, 여기는 '확실히 다른 편집칸'일 때만 멈추는 느슨한 확인 -> 포커스가 탭·단추 등 편집칸이 아니면 첫 확인에서 바로 진행)
        ;  - 판정은 F3 제목·내용 칸과 같은 FocusIsOtherEdit: 커서가 'Search'가 아닌 '이름 있는 다른 편집칸'에 있는 것이 확실할 때만 멈춤
        ;    (클릭이 유실돼 직전 칸(방금 입력한 구독계약번호 등)에 커서가 남으면 아래 ^a{Backspace}가 그 칸을 지움 -> 지우기 전에 안내 후 중단)
        ;  - 'Search'이거나, 편집칸이 아니거나(단추 등), 판정 불가면 그대로 진행
        ;    (업무 PC에서 포커스 이름이 'Search'로 읽히는지 아직 모름 -> 이름이 달라도 매번 멈추지 않도록 '확실히 다른 칸'일 때만)
        ;  - 크롬 반영이 늦을 수 있어 최대 1초 (평소에는 첫 확인에서 통과) / 정리는 이 단계의 다른 중단과 같음 (finally: 클립보드 복원·진행 단계 안내)
        ;  - [측정 로그] 검토 지적 #11 (2026-10-22) - 동작은 그대로, 진행할 때 포커스가 편집칸이 아니었으면(탭·단추·읽기 실패) 종류만 1줄 (LogSearchFocusKind)
        ;    -> 업무 PC에서 '클릭 뒤 50ms에 아직 Search 칸이 아닌' 경우가 얼마나 되는지 보고 확인 방식을 정함 (이름·값은 남기지 않음)
        ;  - [추천 창 원인 안내] 검토 지적 #12 (2026-10-22) - 커서 확인 실패로 멈출 때 계약번호 칸 실패 분기와 같게 추천 창을 1회 확인
        ;    ('상담 결과 추천' 창이 떠서 그 편집칸(처리내용 등)이 커서를 가져간 경우 -> RecModalBlocks로 원인 안내 + 추천 메뉴 예약 / 실패할 때만 스캔 1회)
        if !SafeClick(inputX, inputY, 65, 50, drawer.searchInput) ; 입력창 포커스 대기 (짧게 - 아래 커서 확인이 이어짐)
            return
        searchFocusCt := 0   ; 마지막 커서 확인에서 읽은 포커스 요소 종류 (0 = 읽기 실패 / 50004 = 편집칸 - 측정 로그용)
        if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
            if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 검토 지적 #12 - 클릭 사이에 추천 창이 떴으면 그 원인으로 안내
                UIAHelper.recModalSeen := true
                RecModalBlocks("제품 검색", false)
                return
            }
            Log("F2   제품 Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단")   ; 요소 이름은 남기지 않음
            Tip("⚠️ 제품검색 'Search' 칸에 커서가 들어가지 않아 F2를 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 검색어 입력 전에 멈췄습니다. 검색 도구 서랍을 확인한 뒤 F2를 다시 눌러주세요)", 3500)
            return
        }
        LogSearchFocusKind("F2   제품", searchFocusCt)   ; 검토 지적 #11 - 편집칸이 아닐 때만 1줄 (측정용)

        Send("^a{Backspace}")
        Sleep(60)
        SendText(prodInfo.mid) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        Sleep(60)
        Send("{Enter}")        ; 검색 실행
        Sleep(100)             ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지 (갱신은 아래에서 목록이 바뀐 것을 확인하며 기다림, 기존 200ms)

        ; ---------------------------------------------------------
        ; [7단계] 2번 영역: '제품명(중)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("📦 [F2] 제품(중) 선택", 0)
        F2Step("제품(중) 선택")
        ; 서버 검색 결과 대기는 최대 5초 (갱신되는 즉시 진행 / 목록이 그대로면: 검색 전 선택이 있었으면 선택이 풀리는 즉시 인정,
        ;  없었으면 검색어가 든 행이 절반 이상일 때 2.5초에 인정 - WaitDrawerTreeItem selBefore 설명)
        ;  - 직전 F2가 '다른 검색어'였으면 그때의 결과 목록은 이번 결과로 채택하지 않음 (검색이 늦어 이전 고객 목록이 남은 경우)
        ;  - 갱신이 끝내 확인되지 않으면 검색만 1회 다시 실행 (검색은 다시 해도 결과가 같은 동작)
        midStale := (LastProdSearch.term != prodInfo.mid) ? LastProdSearch.sig : ""
        ;  - 마지막 인자 3: 제품(중)을 채택한 그 스캔에서 3열(제품(소)) 목록 서명도 함께 받음 (아래 '3열 기준 비교' 기록용 - 개선사항 3번 ②, 동작은 그대로)
        midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 5000, midPrevSig, prodInfo.mid, false, midStale, 0, 3, midSelCnt)
        midRerunStop := false   ; 검색 재실행에서 Search 칸 커서 확인 실패 (개선사항 4번 B-2 - RerunDrawerSearch가 지우기 전에 멈춤)
        if (!midItem && midPrevSig != "" && RerunDrawerSearch(chromeHwnd, "prodTab", prodInfo.mid, &midRerunStop))
            midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 5000, midPrevSig, prodInfo.mid, false, midStale, 0, 3, midSelCnt)
        if (midRerunStop) {   ; '목록을 못 찾음' 안내 대신 원인 안내 (정리는 이 단계의 다른 중단과 같음 - finally)
            if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 검토 지적 #12 (2026-10-22) - 첫 검색과 같게 추천 창이 커서를 가져갔는지 1회 확인
                UIAHelper.recModalSeen := true
                RecModalBlocks("제품 검색", false)
                return
            }
            Tip("⚠️ 제품 검색을 다시 하려고 'Search' 칸을 눌렀지만 커서가 들어가지 않아 F2를 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 멈췄습니다. 검색 도구 서랍을 확인한 뒤 F2를 다시 눌러주세요)", 3500)
            return
        }
        if RecModalBlocks("제품(중) 선택", false)   ; 목록 대기 스캔에서 추천 창이 보임 (목록을 못 찾은 경우도 추천 창 안내 우선)
            return
        if (!midItem) {
            ; [멈춘 이유 기록·안내] 개선사항 6번 ③ (2026-10-22 사용자 요청: 추천대로) - 제품(소)처럼 제품(중)도 멈출 때의 목록 행 수를 로그·안내에 남김
            ;  - 목록을 한 번 더 읽음 (읽기만 - 클릭·입력 없음 / 멈추는 경로에서만 약 0.1초) -> 아래 TreeMixedHint도 이 스캔 기준
            ;  - 행 수는 스캔 성공 + 열 섞임·스크롤 아님일 때만 표시 (그때는 목록을 비우므로 0행이 실제 행 수가 아님 - TreeMixedHint가 따로 안내)
            ;  - 로그에는 검색어 원문 대신 ProductLogLabel (매핑 없는 제품군 원문 금지 규칙 그대로), 행 이름은 남기지 않음
            ;  - 위치값 안내(ProductPosHint)는 이번 검색 결과로 보이는 목록일 때만 (midFresh):
            ;    검색 전 목록과 다르거나(갱신됨) 검색어가 든 행이 절반 이상(같은 검색어 결과가 다시 그려짐) + 직전 다른 검색어의 목록(midStale)이 아님
            ;    (검색이 늦어 이전 고객 목록이 남은 경우 그 행 수로 '설정을 고치라'고 잘못 안내하지 않도록)
            ;  - 3차 점검 지적 (2026-10-23): 6.3.0부터 목록이 그대로이면 '선택이 풀림'(검색 전 선택이 있었을 때)이나 검색어 포함(없었을 때)만 인정
            ;    -> 그래서 행이 충분한데도 멈출 수 있음 -> 로그에 선택된 행 수(지금 / 검색 전)를 남기고, 안내도 '못 찾음' 대신 '목록이 검색 전과 같음'으로
            midEnd    := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY, -1)   ; 모든 행 선택 상태도 (아래 로그)
            midEndOk  := UIAHelper.lastScanOk
            midEndSig := UIAHelper.TreeSignature(midEnd)
            midRowsOk := (midEndOk && !UIAHelper.treeMixed && !UIAHelper.treeScrolled)
            midFresh  := (midEndSig != midSigBefore || UIAHelper.KeywordHit(midEnd, prodInfo.mid)) && (midStale == "" || midEndSig != midStale)
            ;  - [아래쪽 잘림] 검토 지적 #2 (2026-10-22): 목록 아래쪽이 화면 밖으로 잘렸으면(treeClippedBelow) 행 수는 '보이는 행'뿐
            ;    -> 로그에 '아래쪽 화면 밖 행 있음'을 덧붙이고, 안내의 행 수도 '보이는 행 N'으로 (위치값 안내는 ProductPosHint가 내지 않음)
            midClip := (midRowsOk && UIAHelper.treeClippedBelow)
            ;  - 열 섞임·스크롤이면 목록을 비워 0행으로 보이므로 비교·선택 수는 '모름' (4·5차 점검 지적 - 검색 전 목록도 같은 기준)
            midSame    := (midRowsOk && midBeforeOk && midEndSig == midSigBefore)
            midIsStale := (midRowsOk && midStale != "" && midEndSig == midStale)   ; 직전 다른 검색어의 목록이 그대로 = 검색이 먹지 않음
            Log("UIA  제품(중) 못 고름: 목록 " (!midEndOk ? "스캔 실패" : !midRowsOk ? "열 섞임·스크롤로 행 수 모름" : midEnd.Length "행 (필요 " prodInfo.midIndex "번째)")
                . (midClip ? " / 아래쪽 화면 밖 행 있음" : "")
                . (midEndOk ? ((midRowsOk && midBeforeOk) ? " / 검색 전 목록과 " (midSame ? "같음" : "다름") : " / 검색 전 목록과 비교 못 함")
                    . (midIsStale ? " / 직전 다른 검색어 목록과 같음" : "")
                    . (midRowsOk ? " / 선택된 행 " UIAHelper.SelectedCount(midEnd) : " / 선택 상태 모름")
                    . " (검색 전 " (midBeforeOk ? midSelCnt : "모름") ")" : ""))
            ; [검색 결과가 안 나옴] 직전 다른 검색어의 목록이 그대로 -> '못 찾음 / 지금 목록 M행' 대신 이유를 안내 (5차 점검 지적: M이 충분해도 '못 찾음'으로 보였음)
            if (midIsStale) {
                Tip("⚠️ 제품 검색 결과가 나오지 않아(직전 검색 목록 그대로) F2를 멈췄습니다. (검색어: " prodInfo.mid ")`n"
                    . "검색 도구에서 검색어로 검색되는지 확인한 뒤 F2를 다시 눌러 주세요.", 5000
                    , "⚠️ 제품 검색 결과가 나오지 않아(직전 검색 목록 그대로) F2 중단 (검색어: " ProductLogLabel(prodInfo) ")")
                return
            }
            ; [목록이 검색 전과 같아 멈춤] 행은 충분한데 새 결과인지 알 수 없음 (검색 전 선택이 없었거나, 선택이 끝내 안 풀림)
            ;  - 선택이 없었으면: 제품(중)·제품(소)를 손으로 고른 뒤 F2를 다시 누르면 선택이 풀리는 것을 신호로 진행됨 (사용자 선택 2026-10-23: 멈추고 안내 바꾸기)
            ;  - 선택이 남아 있었으면: '검색하면 선택이 풀림'(사용자 확인)과 다른 상황 -> 다시 눌러도 같을 수 있어 직접 선택만 안내
            if (midSame && midEnd.Length >= prodInfo.midIndex) {
                Tip("⚠️ 제품(중) 목록이 검색 전과 같아 새 검색 결과인지 알 수 없어 F2를 멈췄습니다.`n"
                    . (midSelCnt ? "제품(중)·제품(소)를 직접 선택해 주세요." : "제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요."), 5000)
                return
            }
            midRowsText := !midRowsOk ? "" : midClip ? " / 보이는 행 " midEnd.Length : " / 지금 목록 " midEnd.Length "행"
            posHint := ProductPosHint(ProductMapName(CurrentProductGroup), prodInfo.midIndex, midEnd.Length, midFresh)
            Tip("⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2를 중단합니다. (검색어: " prodInfo.mid midRowsText ")" TreeMixedHint() posHint, 3500
                , "⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2 중단 (검색어: " ProductLogLabel(prodInfo) midRowsText ")" TreeMixedHint() posHint)
            return
        }
        newLast := { term: prodInfo.mid, sig: midItem.listSig }   ; 이번 검색어로 확정된 목록 기록 (다음 F2에서 다른 검색어일 때 이 목록을 새 결과로 받지 않도록 - midStale)
        if (newLast.term != LastProdSearch.term || newLast.sig != LastProdSearch.sig)
            SaveLastSearch("Prod", newLast)                       ; 바뀐 경우에만 파일에 기록 (재시작 후에도 유지)
        LastProdSearch := newLast

        ; [제품(중) 누르기] 6.3.0 - 선택 상태와 상관없이 늘 누름 (사용자 요청 2026-10-23: '이미 선택됨이면 다시 누르지 않기'를 뺌 - 새로 하는 것처럼)
        ;  - 누르기 전 제품(소) 목록(모든 행의 선택 상태 포함)을 기록 -> 누른 뒤 제품(소) 목록이 새로 그려진 것(목록이 바뀜 / 선택이 모두 풀림)을 보고 고름
        ;  (실측: 검색 도구 목록(slds-tree)은 선택 항목을 UIA 선택 상태 / aria-selected=true 로 정확히 노출)
        Log("UIA  제품(중) '" midItem.name "' 선택상태=" midItem.selected " / 열 x+" (midItem.x - drawerLeftX))
        ; 클릭 직전에만 기록 (스캔 실패를 '빈 목록' 기준으로 쓰지 않음)
        if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
            Tip("⚠️ 제품(소) 목록 화면을 읽지 못해 F2를 중단합니다. (화면 스캔 실패 - 잠시 뒤 F2를 다시 눌러주세요)", 3000)
            return
        }
        subPrevSig := UIAHelper.TreeSignature(subBefore)
        subSelCnt  := UIAHelper.SelectedCount(subBefore)   ; 누르기 전 선택돼 있던 제품(소) 행 수 (1 이상이면 아래 대기가 '선택이 모두 풀림'을 새 목록 신호로 씀)
        ; [3열 기준 비교 기록] 개선사항 3번 '권장 진행 방식' (2026-10-22 사용자 요청: 추천대로) - 기록만, 스캔·클릭 횟수와 순서는 그대로
        ;  - 제품(중)을 채택한 스캔에서 함께 만든 3열 목록 서명(midItem.otherSig)과 지금 기준 스캔 서명(subPrevSig)이 같은지만 남김
        ;  - 행 a/b = 제품(중) 채택 스캔의 3열 행 수 / 지금 기준 스캔의 3열 행 수 (행 이름·제품 이름은 남기지 않음)
        ;  - 업무 PC에서 며칠 동안 늘 '같음'이고 '목록 행 선택 미반영 -> 1회 다시 누름 (2열' 로그가 늘지 않을 때만 이 기준 스캔을 대체할지 판단
        ;    (문서 검증 의견: 검색 뒤 3열이 따로 늦게 다시 그려지거나 비워지는지는 업무 PC에서만 알 수 있음)
        if (midItem.HasOwnProp("otherSig"))
            Log("F2   3열 기준 비교: " ((midItem.otherSig == subPrevSig) ? "같음" : "다름") " (행 " midItem.otherRows "/" subBefore.Length ")")
        if RecModalBlocks("제품(중) 선택", false)
            return
        ; [중분류 선택 확인] 클릭 뒤 그 행이 '선택됨'으로 바뀌었는지 확인 -> 안 바뀌면 1회 다시 누름 (제품(소)·증상 행과 같은 방식)
        ;  - 검색 결과가 막 다시 그려진 직후의 클릭이 먹지 않아 제품(소) 목록이 끝내 안 바뀌고 멈추던 경우 대비
        ;  - 평소에는 선택이 바로 확인되어 스캔 1~2회(약 0.1~0.3초)만 더함
        midSt := ClickTreeItemVerified(chromeHwnd, 2, prodInfo.midIndex, midItem, drawerLeftX, treeMinY, 80)
        if (midSt == -3 || (midSt == -4 && RecModalBlocks("제품(중) 선택", false)))
            return
        if (midSt == 0) {
            Tip("⚠️ 제품(중) '" midItem.name "' 선택이 확인되지 않아 F2를 중단합니다.`n제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요.", 3500)
            return
        }

        ; ---------------------------------------------------------
        ; [7단계] 3번 영역: '제품명(소)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 제품(소) 선택", 0)
        F2Step("제품(소) 선택")
        ; [제품(소) 새 목록 확인] 6.3.0 - 제품(중)을 누른 뒤 제품(소) 목록이 바뀌거나(다른 제품), 그대로여도 선택이 모두 풀리면(같은 제품 - 새로 그려짐) 그 목록에서 고름
        ;  (사용자 확인 2026-10-23: 제품(중)을 고르면 제품(소)가 새로 그려지며 선택이 없어짐 / 예전의 '같은 제품(중)의 제품(소) 목록 기억'과
        ;   '클릭 전 선택 상태를 몰랐던 제품(중)만 대체 판정'은 이전 선택을 참조하는 로직이라 뺌 - 사용자 요청)
        ;  - 둘 다 아니면 4초 뒤 멈춤 (이전 제품의 목록일 수 있어 고르지 않음)
        subItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, 4000, subPrevSig, "", false, "", 0, 0, subSelCnt)   ; 갱신되는 즉시 진행
        if RecModalBlocks("제품(소) 선택", false)
            return
        if (!subItem) {
            ; [멈춘 이유 기록] 다음 원인 확인용 (제품 이름만, 고객 정보 없음)
            ;  - 목록이 끝까지 클릭 전과 같았는지(그때 선택된 행 수) / 바뀌었지만 행이 모자랐는지 / 스캔 실패인지 + 제품(중) 클릭 뒤 선택 상태
            subEnd := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, -1)
            endOk  := UIAHelper.lastScanOk
            endSig := UIAHelper.TreeSignature(subEnd)
            sameAsBefore := (endOk && subPrevSig != "" && endSig == subPrevSig)
            Log("UIA  제품(소) 못 고름: 목록 " (!endOk ? "스캔 실패"
                    : sameAsBefore ? "클릭 전과 같음(" subEnd.Length "행, 선택된 행 " UIAHelper.SelectedCount(subEnd) " / 클릭 전 " subSelCnt ")"
                    : subEnd.Length "행 (필요 " prodInfo.subIndex "번째)")
                . ((endOk && UIAHelper.treeClippedBelow) ? " / 아래쪽 화면 밖 행 있음" : "")   ; 검토 지적 #2 - 이때 행 수는 보이는 행뿐 (위치값 안내 안 함)
                . " / 제품(중) '" midItem.name "' 클릭 뒤 선택상태 " midSt)
            ; [멈춤 안내] 제품(중)은 선택됐는데 제품(소) 목록이 누르기 전과 같음 = 이전 제품의 목록일 수 있어 자동으로 고르지 않음
            ;  - 누르기 전 선택이 없었으면(subSelCnt 0 - 앞 F2가 제품(소) 전에 멈춘 뒤 다시 누른 경우 등) 같은 목록이 다시 그려져도 알 수 없음
            ;    -> 손으로 고른 뒤 F2를 다시 누르면 '선택이 풀림'을 신호로 진행됨 (3차 점검 지적 + 사용자 선택 2026-10-23: 멈추고 안내 바꾸기)
            if (sameAsBefore && midSt == 1)
                Tip("⚠️ 제품(중) '" midItem.name "'을 눌렀는데 제품(소) 목록이 누르기 전과 같아 F2를 멈췄습니다.`n"
                    . (subSelCnt ? "제품(소)를 직접 선택해 주세요." : "제품(중)·제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요."), 5000)
            else
                ; [위치값 안내] 개선사항 6번 ③ (2026-10-22 사용자 요청: 추천대로) - 마지막 목록 스캔(subEnd) 기준으로 위치값이 행 수보다 크면 설정 수정 방법을 덧붙임
                ;  - 조건은 ProductPosHint 참고 (스캔 성공 + 열 섞임·스크롤 아님 + 0 < 행 수 < 위치값 + 매핑에 있는 제품군)
                ;    (+ 목록 아래쪽이 화면 밖으로 잘리지 않음 - 검토 지적 #2 2026-10-22)
                ;  - 제품(중)을 눌렀는데 목록이 클릭 전 그대로(sameAsBefore)면 다른 제품(중)(직전 고객)의 목록일 수 있어 덧붙이지 않음
                Tip("⚠️ 제품(소) 목록에서 " prodInfo.subIndex "번째 항목을 찾지 못해 F2를 중단합니다." TreeMixedHint()
                    . ProductPosHint(ProductMapName(CurrentProductGroup), prodInfo.subIndex, subEnd.Length, !sameAsBefore), 3500)
            return
        }
        Log("UIA  제품(소) 선택상태=" subItem.selected " / 열 x+" (subItem.x - drawerLeftX))
        ; 클릭 뒤 그 행이 '선택됨'으로 바뀐 것을 확인 (다시 눌러도 선택 안 됨이 확실하면 증상 단계로 넘어가지 않음)
        subSt := ClickTreeItemVerified(chromeHwnd, 3, prodInfo.subIndex, subItem, drawerLeftX, treeMinY, 220)
        if (subSt == -3 || (subSt == -4 && RecModalBlocks("제품(소) 선택", false)))
            return
        if (subSt == 0) {
            Tip("⚠️ 제품(소) '" subItem.name "' 선택이 확인되지 않아 F2를 중단합니다.`n제품(소)를 직접 선택한 뒤 F2를 다시 눌러 주세요.", 3500)
            return
        }
        F2Step("증상 선택 (팝업)", false)   ; 제품(소)까지 완료 -> 2부는 이 기록에 이어서 진행 단계를 남김

        ; [제품 선택 완료] 2부(증상 선택)로 넘기기 위한 컨텍스트 보관 (UIA 서랍 요소 좌표 포함)
        Step3Context := {
            chromeHwnd:  chromeHwnd,
            searchToolX: searchToolX,
            searchToolY: searchToolY,
            prodTabX:    prodTabX,
            prodTabY:    prodTabY,
            drawerLeftX: drawerLeftX,
            treeMinY:    treeMinY,
            saveBtnX:    drawer.saveBtn     ? drawer.saveBtn.cx     : 0,   ; 0 = 1부에서 UIA로 못 찾음 (기존 Search 칸 +720 추정 좌표 제거)
            saveBtnY:    drawer.saveBtn     ? drawer.saveBtn.cy     : 0,
            minBtnX:     drawer.minBtn      ? drawer.minBtn.cx      : 0,
            minBtnY:     drawer.minBtn      ? drawer.minBtn.cy      : 0,
            prodInfo:    prodInfo,
            ; [1부가 실제로 고른 행 이름] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 증상 선택 팝업 맨 위 회색 안내 행 '(중) …' / '(소) …'에만 씀
            ;  (화면 표시용 - 로그에는 남기지 않음 / 다시 열기(ReopenSymptomMenuWhenIdle)도 이 값 그대로)
            midName:     midItem.name,
            subName:     subItem.name,
            ; [행 선택 확인 결과] 검토 지적 #3 (2026-10-22) - 위 이름 행 끝에 '(선택 확인 못 함)'을 붙일지 (SymptomMenuInfoRows, 화면 표시만)
            ;  - 1 = 선택 확인 / -1 = 선택 상태를 읽을 수 없음 / -2 = 같은 번호 행의 이름이 바뀜 (ClickTreeItemVerified)
            ;    (0·-3·-4는 위에서 이미 멈춤 - 여기까지 오지 않음)
            midSt:       midSt,
            subSt:       subSt
        }

        ; (마우스 복귀 없음 - 백그라운드 클릭이라 포인터는 처음 자리 그대로 / 마우스로 대신 누른 클릭은 SafeClick이 바로 제자리로)

        ; [중간 안내 & 증상 선택 다크 팝업 표시]
        ;  - 개선사항 2번 검증 의견 5) (2026-10-22 사용자 요청: 추천대로): 고정 문구 '(F1 ~ F6)'를 뺌
        ;    (실제 항목 수는 설정에 따라 최대 11개 / 이 Tip은 ShowSymptomMenu 안의 Configs.Symptom.Load()보다 먼저라 설정을 바꾼 직후엔 옛 수가 나옴
        ;     -> 팝업 바닥글 '[F1 ~ Fn] 선택'이 이미 항목 수에 맞으므로 여기서는 키 범위를 쓰지 않음)
        Tip("📋 [F2] 증상 선택", 2000)
        ShowSymptomMenu(chromeHwnd)
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 증상 선택 대기 상태가 아니면(중단/실패) 마우스 복귀 & 클립보드 원본 복구
        ;  + 중단 안내에 '어디까지 완료 / 어디서 중단' 덧붙임 (F2ShowAbortNotice)
        ;  + 실행 결과 (개선사항 5번 ②): 증상 선택 팝업이 떠 있으면 1부 완료 / 아니면 멈춘 단계(F2Prog.cur)로 '중단 - … 단계' (F2AbortResult)
        ; ---------------------------------------------------------
        EndMacro(PopupManager.IsActive("symptom") ? "완료(증상 선택 팝업으로)" : F2AbortResult())
        if (!PopupManager.IsActive("symptom")) {
            RestoreStep3Clipboard()
            Step3Context := {}
            F2ShowAbortNotice()
        }
    }
}

; ==========================================================
; [2번 기능 - 2부] 증상 선택 후 AI추천 클릭 -> 증상검색 -> 소분류1번 -> 저장 -> 최소화
; ==========================================================
ProcessStep3_Part2_Symptom(symptomInfo) {
    global Step3Context, Step3ClipBak, CurrentContractNo, IsMacroRunning, LastSympSearch, AiClickTick
    global AiClickContract, RecShownTick   ; 같은 계약 AI 추천 생략 판정 (개선사항 12번 ② 대안)

    if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
        Tip("⚠️ 실행 컨텍스트가 만료되었습니다. F2를 다시 눌러주세요.", 2000)
        return
    }

    BeginMacro("F2 상담입력 2부")

    chromeHwnd := Step3Context.chromeHwnd
    prodInfo   := Step3Context.prodInfo
    modalUp    := false   ; [저장] 클릭 직후 추천 창이 이미 떠 있었는지 (저장 반영 미확인 안내 + 추천 메뉴 표시)
    finished   := false   ; 저장 단추까지 누르고 끝까지 진행했는지 (아니면 finally에서 중단 안내에 진행 단계를 덧붙임)
    runResult  := ""      ; 저장까지 끝났을 때의 완료 결과 (개선사항 5번 ② - 건너뛴 일 표시) / 끝나지 않았으면 finally에서 F2Prog.cur로 '중단 - … 단계'
    ; [AI 추천 상태] 개선사항 12번 ② 대안·11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로)
    ;  - aiResumed: 같은 계약의 추천 창이 이미 떠서 이번 2부는 'AI 추천'을 누르지 않음 (아래 8단계 판정)
    ;  - aiClicked: 이번 2부에서 'AI 추천'을 실제로 누름 -> 저장 전에 멈추면 'F2 다시' 대신 '증상·[저장]은 직접'을 안내 (F2Part2NextHint)
    aiResumed  := false
    aiClicked  := false

    ; 1) 크롬 창 다시 활성화 (실패 시 컨텍스트/클립보드 정리 후 종료)
    wasMin := false
    try wasMin := (WinGetMinMax("ahk_id " chromeHwnd) == -1)
    if !ActivateWin(chromeHwnd) {
        EndMacro("중단 - 크롬 창 재활성화 실패")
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
        ;  - AI 추천은 상담 창 좌상단 기준 X +340~+960 / Y +190~+610 범위만 인정 (다른 패널의 'AI 추천' 단추 오클릭 방지)
        ;    -> 웹 배율로 환산하고, 창 너비가 업무 PC와 다르면 너비 비율만큼 넓힘 (업무 PC: 배율 1.0, 창 너비 1936 -> 기존과 같은 영역)
        ;  - 증상 선택 대기(시간제한 없음) 중 스크롤/창 이동 대비 -> 새 좌표 우선, 미발견 항목만 1부 좌표 사용
        ;  - AI 추천을 누른 경우에만 레이아웃 변경 대비 서랍 재스캔 (누르지 않았으면 같은 스캔 결과 사용)
        ;  - AI 추천 단추를 못 찾으면 기록하고 완료 안내에 '건너뜀'을 표시 (기존: 조용히 건너뜀)
        ;  - 그 사이 서랍이 닫혔으면 다시 열고, 끝내 못 찾으면 엉뚱한 곳 클릭 없이 중단
        ; ---------------------------------------------------------
        sc := UIAHelper.ScaleOf(chromeHwnd)
        wr := (rect[3] - rect[1]) / ScreenRef.WinW
        ;  - 위쪽 한계 +190: 세일즈포스 상단 고정 머리글(업무 PC 실측 창 기준 y 129~179, 검색창·알림·프로필) 아래만
        ;    (연필을 누르면 페이지가 위로 122px 스크롤되어 'AI 추천'이 머리글 밑(y 121)으로 들어간 실측 -> 그 자리를 누르면 머리글이 눌림)
        aiRgn := { x1: rect[1] + Min(Round(340 * sc), Round(340 * wr)), x2: rect[1] + Max(Round(960 * sc), Round(960 * wr))
                 , y1: rect[2] + Round(190 * sc), y2: rect[2] + Round(610 * sc) }
        F2Step("검색 도구 확인", false)
        drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)
        if RecModalBlocks("AI 추천 클릭")   ; 이미 추천 창(= AI 추천 결과)이 떠 있음 -> AI 추천을 다시 누르지 않고 추천 메뉴로
            return
        ; [같은 계약 AI 추천 생략] 개선사항 12번 ② 대안 (2026-10-22 사용자 요청: 추천대로)
        ;  - 멈춘 뒤 F2를 다시 눌렀을 때 2부가 'AI 추천'을 또 눌러 새 추천 창이 뜨고, 느린 날 다시 막히던 문제
        ;  - 이번 F2에서 확정한 계약번호가 마지막으로 'AI 추천'을 누른 계약번호(AiClickContract)와 같고,
        ;    그 클릭 뒤 추천 창이 실제로 떠서 추천 메뉴까지 띄웠으면(RecShownTick > AiClickTick) 이번에는 누르지 않음 (AiReclickSkipOk)
        ;  - 하나라도 애매하면(번호 없음·다른 계약·추천 창이 아직 안 뜸) 지금처럼 누름
        ;  - 건너뛰면 추천 창 감시도 새로 켜지 않음 (새 추천 창이 뜨지 않으므로) / 1부는 지금처럼 전부 화면에서 다시 확인 (서랍·탭·검색·선택 확인·저장도 그대로)
        ;  - AiClickContract는 메모리에만 (상태 파일 저장 안 함 - 재시작·비상 중지 뒤에는 지금처럼 누름) / 새 통화(F1)·변수삭제·저장까지 끝난 2부에서 지움
        aiResumed := AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick)
        ; [스크롤된 화면 대응] (2026-10-22 사용자 요청 - 페이지를 내린 채여도 AI 추천을 누르도록)
        ;  - 영역 밖에 'AI 추천' 단추가 있으면 그 단추를 담은 스크롤 영역을 맨 위로 되돌린 뒤 같은 영역 기준으로 다시 찾음 (최대 1초)
        ;    (영역은 맨 위 화면 실측값이라 기준은 그대로 / 가로 범위 안의 단추만 대상 - 다른 패널 스크롤은 건드리지 않음)
        ;  - 연필을 누르면 세일즈포스가 페이지를 122px 내려 'AI 추천'이 머리글 밑(y 121)에 들어가 건너뛰던 실측 경우도 여기서 처리
        ;  - 되돌려도 영역 밖이면 기존처럼 건너뜀 (가운데로 끌어오지 않음 - 영역 밖 단추를 누르지 않는 안전 기준 유지)
        ;  - 같은 계약 AI 추천 생략(aiResumed)이면 누르지 않으므로 스크롤도 되돌리지 않음 (개선사항 12번 ②)
        AiMatch(ct, name, rc) => (ct == 50000 && InStr(name, "AI 추천") && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) ? 1 : 0
        if (!aiResumed && !drawerNow.aiBtn && drawerNow.aiOutside && IsMacroRunning) {
            aiScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000), AiMatch, "AI추천스크롤")
            Log("F2   AI 추천 단추가 영역 밖 -> " (aiScroll != "" ? "스크롤 영역 " aiScroll : "움직일 스크롤 영역 없음"))
            if (aiScroll != "") {
                WaitUntil(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)).aiBtn, 1000, 50, 2)
                if RecModalBlocks("AI 추천 클릭")   ; 다시 확인하는 동안 추천 창이 뜸
                    return
            }
        }
        aiSkipped := (!aiResumed && !drawerNow.aiBtn)   ; 단추를 못 찾아 건너뜀 (같은 계약 생략은 따로 표시 - aiResumed)
        if (aiResumed) {
            ; (같은 계약 AI 추천 생략 - 위 설명) 진행 기록은 'AI 추천 (이미 누름)'으로 남김 (중단 안내의 '완료' 목록)
            Log("F2   2부: 같은 계약 추천 창이 이미 떴음 → AI 추천 생략")
            F2Step("AI 추천")
            F2StepNote(" (이미 누름)")
        } else if (drawerNow.aiBtn) {
            Tip("💡 [F2] AI 추천 적용 중...", 0)
            F2Step("AI 추천")
            FocusSettle()
            aiEnBefore := drawerNow.aiBtn.enabled
            ; [클릭 뒤 대기 120ms] AI 추천 결과(상담 결과 추천 창)는 약 6.7초 뒤에 뜨고 그 사이 화면 변화가 없음(업무 PC 실측 ⑩)
            ;  -> 결과를 기다리지 않고 증상 입력을 먼저 진행하는 흐름이라 클릭 반영 여유만 둠 (기존 500ms)
            if !SafeClick(drawerNow.aiBtn.cx, drawerNow.aiBtn.cy, 65, 120, drawerNow.aiBtn)
                return
            AiClickTick := A_TickCount   ; F3가 '추천 창이 곧 뜰 수 있는 때'인지 판정 (이 뒤 약 6.7초에 추천 창)
            AiClickContract := CurrentContractNo   ; 이 'AI 추천'을 누른 계약번호 (다음 F2의 같은 계약 AI 추천 생략 판정 - 개선사항 12번 ②, 메모리만)
            aiClicked := true
            drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd, "", aiRgn)   ; 같은 재스캔에 AI 영역만 더함 (단추 상태 기록용, 추가 스캔 없음)
            ; [AI 추천 실측 기록] 누르기 전·후 단추 상태 (로딩 중 '사용 불가'로 바뀌는지 / 사라지는지 확인한 뒤 완료 대기 조건으로 사용)
            Log("F2   AI 추천 단추 사용가능: 클릭 전 " aiEnBefore " -> 클릭 뒤 " (drawerNow.aiBtn ? drawerNow.aiBtn.enabled : "안 보임") " (1 가능 / 0 불가 / -1 판정 불가)")
        } else {
            ; [영역 밖 단추 위치] 개선사항 7번 ② (2026-10-22 사용자 요청: 추천대로) - 이미 세는 영역 밖 같은 이름 단추의 창 기준 가운데 x,y를 같은 스캔에서 함께
            ;  (+ 비교용 지정 영역의 창 기준 범위 / 새 스캔 없음 - drawerNow는 위 스캔(되돌린 뒤 다시 찾았으면 그 마지막 스캔) 결과)
            aiPos := ""
            for p in drawerNow.aiOutsidePos
                aiPos .= (A_Index > 1 ? " / " : "") p
            Log("F2   AI 추천 단추 미발견 -> 건너뜀 (영역 밖 같은 이름 단추 " drawerNow.aiOutside "개"
                . (aiPos != "" ? ": 창 기준 " aiPos " / 지정 영역 창 기준 x " (aiRgn.x1 - rect[1]) "~" (aiRgn.x2 - rect[1]) ", y " (aiRgn.y1 - rect[2]) "~" (aiRgn.y2 - rect[2]) : "") ")")
            Tip("ℹ️ [F2] AI 추천 단추를 찾지 못해 건너뜁니다." (drawerNow.aiOutside ? "`n(단추가 화면 위쪽 머리글에 가려졌을 수 있습니다)" : ""), 1500)
        }
        F2Step("검색 도구 열기", false)
        if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
            FocusSettle()
            if RecModalBlocks("검색 도구 열기")
                return
            if !SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 60, drawerNow.utilityBtn)   ; 서랍 다시 열기 (애니메이션 안착은 아래 위치 안정 확인으로)
                return
            ; '증상검색' 탭이 보이고, 연속 두 번 스캔한 탭 위치가 2px 이내로 같을 때(서랍이 다 올라옴)의 스캔 결과 사용 (최대 3초)
            tabSeen := false
            if (!WaitStableRect(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).sympTab, 3000, &tabSeen) && tabSeen) {
                ; [다음 행동 안내] 개선사항 11번 ① 축소판 (2026-10-22 사용자 요청: 추천대로) - 2부는 'AI 추천'을 이미 눌렀는지에 따라 다름 (F2Part2NextHint)
                Tip("⚠️ 검색 도구 서랍이 움직임을 멈추지 않아('증상검색' 탭 위치 확인 실패) 저장 전에 중단합니다." F2Part2NextHint(aiClicked), 3000)
                return
            }
        }
        if (!drawerNow.sympTab) {
            Tip("⚠️ 검색 도구 서랍을 찾지 못해 F2 2부(증상 입력)를 중단합니다." F2Part2NextHint(aiClicked), 3000)   ; 다음 행동 안내 (개선사항 11번 ①)
            ; 못 찾음 후보 기록 (개선사항 7번 ① 2026-10-22 사용자 요청: 추천대로, 로그만) - 서랍이 닫혀 있고 하단 '검색 도구' 단추도 없었으면 그 단추,
            ;  그 밖(서랍은 열렸거나 단추를 눌렀는데 탭을 한 번도 못 봄)은 '증상검색' 탭 후보 (위치가 멈추지 않은 경우는 위에서 이미 멈춤)
            if (!drawerNow.isSearchOpen && !drawerNow.utilityBtn)
                UIAHelper.LogNearMiss(chromeHwnd, "검색 도구 단추", [50000], ["검색 도구", "검색도구"])
            else
                UIAHelper.LogNearMiss(chromeHwnd, "증상검색 탭", [50019], ["증상검색"])
            return
        }

        ; ---------------------------------------------------------
        ; [9단계] '증상검색' 탭(SRH_Symp__item) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 증상검색 탭 선택", 0)
        F2Step("증상검색 탭 선택", false)
        FocusSettle()
        if RecModalBlocks("증상검색 탭 선택")   ; 'AI 추천' 결과 창이 먼저 떠 서랍을 덮음 (이하 2부 클릭 전마다 같은 확인 - 바로 앞 스캔 결과 사용)
            return
        clickTick := A_TickCount
        SafeClick(drawerNow.sympTab.cx, drawerNow.sympTab.cy, 65, 60, drawerNow.sympTab)

        ; 탭이 실제로 '증상검색'으로 전환된 뒤의 패널 좌표 사용 (전환 전 제품검색 패널을 착각해 이전 고객 증상을 고르는 사고 방지)
        if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick)) {
            if RecModalBlocks("증상검색 탭 선택")   ; 탭 전환 대기 중 추천 창이 떠서 서랍을 덮은 경우 (원인 안내 + 추천 메뉴)
                return
            Tip("⚠️ 검색 도구가 '증상검색' 탭으로 전환된 것을 확인하지 못해 저장 전에 중단합니다." F2Part2NextHint(aiClicked), 3000)   ; 다음 행동 안내 (개선사항 11번 ①)
            return
        }
        drawerNow := drawerTab

        ; ---------------------------------------------------------
        ; [10단계] 접수증상(소) 'Search' 입력창 클릭 -> 내용 삭제 -> 선택 키워드 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (1부 좌표로 클릭 후 ^a{Backspace}를 보내 상담 화면의 다른 칸을 지우는 사고 방지)
        ;  - 입력창에 이미 같은 키워드가 있고 결과 목록이 있으면 재검색 생략
        ; ---------------------------------------------------------
        if (!drawerNow.searchInput) {
            Tip("⚠️ 증상검색 'Search' 입력창을 찾지 못해 F2 2부(증상 입력)를 중단합니다." F2Part2NextHint(aiClicked), 3000)   ; 다음 행동 안내 (개선사항 11번 ①)
            UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
            return
        }
        drawerLeftX   := drawerNow.searchInput.x
        treeMinY      := drawerNow.searchInput.y + 25
        F2Step("증상 검색", false)   ; 검색 도구 입력칸 (상담 기록 값이 아님 -> 완료 목록에는 넣지 않음)

        ; 검색 전 목록 기준: 스캔 실패를 '빈 목록'으로 보지 않음 (실패 기준이면 화면에 남은 이전 고객 증상 목록도 '갱신됨'으로 채택될 수 있음)
        if !IsObject(sympBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY)) {
            Tip("⚠️ 증상 목록 화면을 읽지 못해 저장 전에 중단합니다. (화면 스캔 실패 - 증상은 직접 선택해 주세요)", 3000)
            return
        }
        if RecModalBlocks("증상 검색")
            return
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

            ; [Search 칸 커서 확인] 개선사항 4번 B-2 (2026-10-22 사용자 요청: 추천대로) - 1부 제품 검색과 같은 방식
            ;  - 클릭 뒤 고정 대기 120 -> 50ms + FocusIsOtherEdit 조건 대기 (최대 1초): 커서가 '이름 있는 다른 편집칸'에 있는 것이 확실할 때만
            ;    ^a{Backspace} 전에 안내 후 중단 / 'Search'·편집칸 아님·판정 불가는 그대로 진행
            ;  - 정리는 이 단계의 다른 중단과 같음 (finally: 클립보드 복원·컨텍스트 비움·진행 단계 안내)
            ;  - [측정 로그] 검토 지적 #11 / [추천 창 원인 안내] 검토 지적 #12 (2026-10-22) - 1부 제품 Search 칸과 같음
            ;    (2부는 'AI 추천'을 누른 지 몇 초 뒤(업무 PC 실측 약 6.7초) 추천 창이 떠서, 전산이 느린 날 이 단계와 겹쳐 커서를 가져갈 수 있음
            ;     -> 커서 확인 실패로 멈출 때만 추천 창을 1회 확인해 RecModalBlocks로 원인 안내 + 추천 메뉴 예약)
            if !SafeClick(drawerNow.searchInput.cx, drawerNow.searchInput.cy, 65, 50, drawerNow.searchInput) ; 입력창 포커스 대기 (짧게 - 아래 커서 확인이 이어짐)
                return
            searchFocusCt := 0   ; 마지막 커서 확인에서 읽은 포커스 요소 종류 (측정 로그용 - 1부와 같음)
            if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
                if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 검토 지적 #12 - 클릭 사이에 추천 창이 떴으면 그 원인으로 안내
                    UIAHelper.recModalSeen := true
                    RecModalBlocks("증상 검색")
                    return
                }
                Log("F2   증상 Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단")   ; 요소 이름은 남기지 않음
                Tip("⚠️ 증상검색 'Search' 칸에 커서가 들어가지 않아 저장 전에 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 검색어 입력 전에 멈췄습니다. 증상은 직접 선택해 주세요)", 3500)
                return
            }
            LogSearchFocusKind("F2   증상", searchFocusCt)   ; 검토 지적 #11 - 편집칸이 아닐 때만 1줄 (측정용)

            Send("^a{Backspace}")
            Sleep(60)
            SendText(symptomInfo.keyword) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
            Sleep(60)
            Send("{Enter}")                ; 검색 실행 (단 1회의 쿼리만 발생)
            Sleep(100)                     ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지 (갱신은 아래에서 목록이 바뀐 것을 확인하며 기다림, 기존 200ms)
        }

        ; ---------------------------------------------------------
        ; [11단계] 소분류 1번 선택 (3번 영역 '콘솔 트리(50024)' 1번째 행 UIA 직접 선택 - 목록 갱신 확인 후)
        ;          미발견 시 저장(12단계) 전에 중단 -> 엉뚱한 증상으로 저장되는 사고 방지
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 소분류 선택", 0)
        F2Step("증상 선택")
        ; 서버 검색 결과 대기는 최대 5초 (갱신되는 즉시 진행 / 목록이 그대로인 같은 키워드 재검색은 지금과 같은 2.5초에 인정)
        ;  - 직전 F2가 '다른 키워드'였으면 그때의 결과 목록은 이번 결과로 채택하지 않음 / 갱신이 끝내 확인되지 않으면 검색만 1회 다시 실행
        sympStale := (LastSympSearch.term != symptomInfo.keyword) ? LastSympSearch.sig : ""
        sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 5000, sympPrevSig, symptomInfo.keyword, false, sympStale)
        sympRerunStop := false   ; 검색 재실행에서 Search 칸 커서 확인 실패 (개선사항 4번 B-2 - RerunDrawerSearch가 지우기 전에 멈춤)
        if (!sympItem && sympPrevSig != "" && RerunDrawerSearch(chromeHwnd, "sympTab", symptomInfo.keyword, &sympRerunStop))
            sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 5000, sympPrevSig, symptomInfo.keyword, false, sympStale)
        if (sympRerunStop) {   ; '목록을 못 찾음' 안내 대신 원인 안내 (정리는 이 단계의 다른 중단과 같음 - finally)
            if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 검토 지적 #12 (2026-10-22) - 첫 검색과 같게 추천 창이 커서를 가져갔는지 1회 확인
                UIAHelper.recModalSeen := true
                RecModalBlocks("증상 검색")
                return
            }
            Tip("⚠️ 증상 검색을 다시 하려고 'Search' 칸을 눌렀지만 커서가 들어가지 않아 저장 전에 중단합니다.`n(다른 입력칸 내용을 지우지 않도록 멈췄습니다. 증상은 직접 선택해 주세요)", 3500)
            return
        }
        if RecModalBlocks("증상 선택")   ; 목록 대기 스캔에서 추천 창이 보임 (목록을 못 찾은 경우도 추천 창 안내 우선)
            return
        if (!sympItem) {
            Tip("⚠️ 증상 소분류 목록을 찾지 못해 저장 전에 중단합니다. (검색어: " symptomInfo.keyword ")" TreeMixedHint() F2Part2NextHint(aiClicked), 3500)   ; 다음 행동 안내 (개선사항 11번 ①)
            return
        }
        newLast := { term: symptomInfo.keyword, sig: sympItem.listSig }   ; 이번 키워드로 확정된 목록 기록
        if (newLast.term != LastSympSearch.term || newLast.sig != LastSympSearch.sig)
            SaveLastSearch("Symp", newLast)                               ; 바뀐 경우에만 파일에 기록 (재시작 후에도 유지)
        LastSympSearch := newLast
        ; 클릭 뒤 그 행이 '선택됨'으로 바뀐 것을 확인 (클릭 거부 / 다시 눌러도 선택 안 됨이 확실하면 저장하지 않음)
        Log("UIA  증상 소분류 선택상태=" sympItem.selected)
        sympSt := ClickTreeItemVerified(chromeHwnd, 3, 1, sympItem, drawerLeftX, treeMinY, 250)
        if (sympSt == -3 || (sympSt == -4 && RecModalBlocks("증상 선택")))
            return
        if (sympSt == 0) {
            ; 같은 계약 AI 추천 생략(aiResumed - 개선사항 12번 ②)이면 새 추천 창이 뜨지 않으므로 감시를 켜지 않고 '자동 감지' 문구도 뺌
            Tip("⚠️ 증상 소분류 '" sympItem.name "' 선택이 확인되지 않아 저장 전에 중단합니다.`n증상을 직접 선택한 뒤 [저장]을 눌러 주세요."
                . (aiResumed ? "" : "`n(저장하면 상담 결과 추천 창은 자동으로 감지합니다)"), 3500)
            if (!aiResumed)
                StartRecommendWatcher()   ; 직접 저장한 뒤에도 추천 메뉴 자동 표시 ('저장 단추 미발견' 경로와 같음, 20초 뒤 자동 종료)
            return
        }

        ; ---------------------------------------------------------
        ; [12단계] 상담 내용 [저장] 버튼(slds-button_brand) 클릭 (UIA 직접 좌표)
        ;  - 2부 스캔에서 못 찾으면 1부 UIA 좌표는 서랍 위치가 1부와 같을 때(제품검색 탭 3px 이내)만 사용
        ;  - 끝내 못 찾으면 저장하지 않고 중단 (기존: Search 칸 +720 추정 클릭 후 무조건 '저장 완료' 표시 -> 다른 행 클릭·거짓 완료 위험)
        ; ---------------------------------------------------------
        Tip("💾 [F2] 상담 내용 저장 중...", 0)
        F2Step("저장 클릭")
        if (drawerNow.saveBtn) {
            saveX := drawerNow.saveBtn.cx, saveY := drawerNow.saveBtn.cy
        } else if (Step3Context.saveBtnX && drawerNow.prodTab
                && Abs(drawerNow.prodTab.cx - Step3Context.prodTabX) <= 3 && Abs(drawerNow.prodTab.cy - Step3Context.prodTabY) <= 3) {
            saveX := Step3Context.saveBtnX, saveY := Step3Context.saveBtnY
            Log("F2   저장 단추: 1부 UIA 좌표 사용 (서랍 위치가 1부와 같음)")
        } else {
            Log("F2   저장 단추 미발견 -> 저장하지 않고 중단")
            ; 같은 계약 AI 추천 생략(aiResumed - 개선사항 12번 ②)이면 새 추천 창이 뜨지 않으므로 감시를 켜지 않고 '자동 감지' 문구도 뺌
            Tip("⚠️ 검색 도구의 [저장] 단추를 찾지 못해 저장하지 않았습니다.`n증상까지 선택된 상태이니 화면에서 직접 [저장]을 눌러 주세요."
                . (aiResumed ? "" : "`n(저장하면 상담 결과 추천 창은 자동으로 감지합니다)"), 6000)
            UIAHelper.LogNearMiss(chromeHwnd, "저장 단추", [50000], ["저장"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만 - 감시 시작 전에 읽기 1회)
            if (!aiResumed)
                StartRecommendWatcher()   ; 직접 저장한 뒤에도 평소처럼 추천 메뉴 자동 표시 (창이 뜰 때만 반응, 20초 뒤 자동 종료)
            return
        }
        ; [저장] 직전 새로 확인: 마지막 목록 스캔 뒤 추천 창이 떴으면 서랍 [저장] 자리가 추천 창 '처리내용' 칸에 가려짐 (스캔 1회 0.1~0.3초)
        if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1)
            UIAHelper.recModalSeen := true
        if RecModalBlocks("[저장] 클릭")
            return
        saveTick := A_TickCount
        ; [클릭 뒤 대기 80ms] 저장은 세일즈포스가 따로(병렬로) 처리하므로 바로 서랍을 접어도 됨 (사용자 확인, 기존 550ms)
        ;  (업무 PC 실측 ⑪: 저장 뒤 약 1~1.5초에 서랍 검색 목록이 비워짐 - 그 전에 접어도 저장은 그대로 진행)
        if !SafeClick(saveX, saveY, 65, 80, drawerNow.saveBtn)   ; 1부 좌표로 누를 때는 요소 없음(0) -> 좌표로 찾음
            return
        finished := true   ; 저장 단추까지 누름 -> 이후 결과는 아래 완료/미확인 안내가 알려 줌 (중단 안내 대상 아님)
        F2ProgCommit()

        ; ---------------------------------------------------------
        ; [13단계] 검색 도구 팝업창 [최소화] 버튼(minButton) 클릭 (UIA 직접 좌표)
        ;  - 단추를 하나도 못 찾으면 서랍을 그대로 둠 (기존 마지막 대체: 제품검색 탭 기준 추정 좌표 -> 상담 본문을 누를 수 있어 제거)
        ; ---------------------------------------------------------
        Tip("🔽 [F2] 검색 도구 최소화...", 0)
        F2Step("검색 도구 최소화", false)   ; 백그라운드 클릭 실패 안내의 '작업' 단계 표시용 (저장 클릭은 위에서 완료 목록에 들어감)
        minSkipped := false
        ; 저장 직후 이미 추천 창('AI 추천' 결과, 화면 전체 대화상자)이 떴으면 그 아래 서랍 최소화 자리를 누르지 않음 (추천 창이 클릭을 받음)
        ;  - 평소에는 'AI 추천' 클릭 뒤 약 6.7초에 떠서 이 시점(약 4초)에는 없음 -> 스캔 1회(0.1~0.3초)만 추가
        ;  - 하단 '검색 도구' 단추(서랍 여닫기 토글)를 먼저 씀 - 없을 때만 서랍 머리글 '최소화'
        ;    (개발 PC 실제 세일즈포스 시험 2026-10-22: 백그라운드 클릭으로 '최소화'는 Invoke가 성공으로 답해도 서랍이 접히지 않았고,
        ;     '검색 도구' 단추는 열기·접기 모두 됨)
        ;  - 누른 뒤 실제로 접혔는지 확인 (최대 1.5초) -> 안 접혔으면 완료 안내에 '서랍은 직접 접어 주세요' (예전에는 확인 없이 완료)
        modalUp := (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1)
        minClicked := false
        if (modalUp) {
            minSkipped := true
            Log("F2   저장 직후 추천 창이 이미 떠 있어 서랍 최소화 생략")
        } else if (drawerNow.utilityBtn)
            minClicked := SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 60, drawerNow.utilityBtn)
        else if (Step3Context.searchToolX)
            minClicked := SafeClick(Step3Context.searchToolX, Step3Context.searchToolY, 65, 60)
        else if (drawerNow.minBtn)
            minClicked := SafeClick(drawerNow.minBtn.cx, drawerNow.minBtn.cy, 65, 60, drawerNow.minBtn)
        else if (Step3Context.minBtnX)
            minClicked := SafeClick(Step3Context.minBtnX, Step3Context.minBtnY, 65, 60)
        else {
            minSkipped := true
            Log("F2   최소화·검색 도구 단추를 찾지 못해 서랍을 그대로 둠")
        }
        if (minClicked && !WaitUntil(() => !UIAHelper.ScanSearchToolDrawer(chromeHwnd).isSearchOpen, 1500, 100, 2) && IsMacroRunning) {
            minSkipped := true
            Log("F2   서랍 접기 눌렀지만 접힘 확인 안 됨 -> 완료 안내에 '직접 접어 주세요'")
        }

        ; [추천 창 확인] '상담 결과 추천' 창은 저장이 아니라 'AI 추천'의 결과로 뜸 (업무 PC 실측: AI 추천 클릭 뒤 약 6.7초)
        ;  - 저장 뒤 고정 대기 없이 바로 감시(350ms, 20초까지)로 넘김 -> 뜨는 순간 추천 메뉴 표시 (v4와 같은 종료 시점)
        ;    (평소 저장은 AI 추천 뒤 약 3.5초라 1.5초를 기다려도 거의 안 떠서, 기다림이 매번 헛되이 매크로를 붙잡았음)
        ;  - 클릭 직후 이미 떠 있던 경우(modalUp, 위 최소화 전 확인)는 클릭 전·후 어느 쪽에 떴는지 알 수 없음 -> 확인 안내 + 메뉴 바로 표시
        Log("F2   저장 뒤 추천 창 " (modalUp ? "클릭 직후 이미 떠 있음 (저장 반영 미확인)" : "아직 없음 -> 감시로 넘김 (저장 클릭 뒤 " (A_TickCount - saveTick) "ms)"))

        doneNote := (minSkipped ? (modalUp ? "`n(추천 창이 먼저 떠서 검색 도구 서랍은 그대로 두었습니다)" : "`n(검색 도구 서랍은 직접 접어 주세요)") : "")
                  . (aiSkipped ? "`nℹ️ AI 추천 단추가 보이지 않아 AI 추천은 건너뛰었습니다." : "")
                  . (aiResumed ? "`nℹ️ 같은 계약의 추천 창이 이미 떠서 AI 추천은 다시 누르지 않았습니다." : "")   ; 개선사항 12번 ②
        logNote  := (minSkipped ? " / 서랍 최소화 생략" : "") (aiSkipped ? " / AI 추천 건너뜀" : "") (aiResumed ? " / AI 추천 생략(같은 계약)" : "")
        ; [실행 결과] (개선사항 5번 ②) 저장 단추까지 누름 = 완료 / 건너뛰었거나 확인 못 한 일은 괄호로 (제품·증상 이름은 넣지 않음 - 위 TIP 줄에 있음)
        runNote  := (modalUp ? "추천 창이 먼저 떠 저장 반영 미확인" : "")
        if (minSkipped)
            runNote .= (runNote != "" ? ", " : "") "서랍 최소화 생략"
        if (aiSkipped)
            runNote .= (runNote != "" ? ", " : "") "AI 추천 건너뜀"
        if (aiResumed)   ; 개선사항 12번 ② - 같은 계약 추천 창이 이미 떠서 누르지 않음 (단추를 못 찾은 '건너뜀'과 구분)
            runNote .= (runNote != "" ? ", " : "") "AI 추천 생략(같은 계약)"
        runResult := "완료" (runNote != "" ? "(" runNote ")" : "")
        if (modalUp) {
            Tip("⚠️ [F2] [저장]을 누른 직후 상담 결과 추천 창이 이미 떠 있어, 서랍 [저장]이 눌렸는지 확인하지 못했습니다.`n"
                . "추천 창을 처리한 뒤 검색 도구에서 증상 선택과 [저장]을 확인해 주세요." doneNote, 5000
                , "⚠️ [F2] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 직후 추천 창 (저장 반영 미확인)" logNote)
        } else {
            ; 추천 창은 'AI 추천' 결과라 저장 뒤 몇 초 늦게 뜨거나(실측 6.7초) 안 뜰 때도 있음(사용자 확인) -> 경고 없이 감시만 이어 감
            ;  - 같은 계약 AI 추천 생략(aiResumed - 개선사항 12번 ②)이면 새 추천 창이 뜨지 않으므로 감시를 켜지 않고 '⏳ 추천 창' 줄도 뺌
            Tip("🎉 [F2 완료] " prodInfo.mid " / " symptomInfo.name " 저장 단추를 눌렀습니다." doneNote
                . (aiResumed ? "" : "`n⏳ 상담 결과 추천 창이 뜨면 메뉴를 띄웁니다 (안 뜨는 경우도 있음)"), 3000
                , "🎉 [F2 완료] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 단추 누름" logNote)
            if (!aiResumed)
                StartRecommendWatcher()
            ; [같은 계약 AI 추천 생략 기억 지움] 개선사항 12번 ② - 저장까지 평소처럼 끝났으면 다음 F2는 '다시 누르기'가 아니라 새 상담 입력일 수 있음
            ;  -> 같은 계약이라도 지금처럼 'AI 추천'을 누름 (애매하면 지금처럼) / 저장 직후 추천 창이 이미 떠 있던 경우(위 modalUp - 저장 반영 미확인)는
            ;     다시 누르기가 이어질 수 있어 기억을 남김
            ;  - 검토 지적 #28 (2026-10-22) 확인 - 고치지 않음 (사용자 결정 범위: '저장이 확인된 완료'만 기억을 지움 -> 지금 동작 유지)
            ;    modalUp 완료는 '저장 반영 미확인'이라 지우지 않음 -> 같은 계약으로 다시 F2를 누르면 추천 창이 이미 떠 메뉴를 띄웠으므로(RecShownTick > AiClickTick)
            ;    AI 추천을 다시 누르지 않음 (그 사실은 2부 완료 안내의 ℹ️ 줄로 알림 / F1 새 통화·변수삭제 때는 지금처럼 지움)
            AiClickContract := ""
        }
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 이전 클립보드 원본 완전 복구 (마우스는 백그라운드 클릭이라 복귀 없음)
        ;  + 저장 단추 전에 멈췄으면 중단 안내에 '어디까지 완료 / 어디서 중단' 덧붙임 (1부 기록에 이어서)
        ;  + 실행 결과 (개선사항 5번 ②): 저장 단추까지 눌렀으면(finished) 완료 결과 / 아니면 멈춘 단계(F2Prog.cur)로 '중단 - … 단계'
        ;    (저장 단추를 누른 뒤 완료 결과를 채우기 전에 오류로 끝난 드문 경우는 그냥 '완료')
        ; ---------------------------------------------------------
        EndMacro(finished ? (runResult != "" ? runResult : "완료") : F2AbortResult())
        RestoreStep3Clipboard()
        Step3Context := {}
        ; [AI 추천을 이번에 누른 뒤 멈춤] 검토 지적 #27·#36 (2026-10-22) - 원인 안내의 👉 줄(F2Part2NextHint)과 같은 판정으로
        ;  'F2 다시' 안내(ℹ️)를 뺄지 정함 -> AI 추천을 이번에 눌렀고 아직 같은 계약 생략 조건이 아니면 '증상·[저장]은 직접'만 안내
        ;  (F2를 다시 누르면 AI 추천을 또 눌러 새 추천 창이 뜰 수 있음 - 개선사항 11번 ① 검증 의견 / 같은 계약 생략 조건이면 지금처럼 'F2 다시'도 안내)
        if (!finished)
            F2ShowAbortNotice(aiClicked && !AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick))
    }
    ; 저장 뒤 추천 창이 이미 떠 있으면 감시 첫 주기를 기다리지 않고 추천 메뉴 바로 표시 (마우스·클립보드 복귀 뒤)
    ;  - ShowRecommendMenuIfIdle: 그 사이 F8 일시정지가 켜졌거나 다른 작업·팝업이 시작됐으면 띄우지 않음 (그때는 F2로 열 수 있음 - 위 안내 참고)
    if (modalUp)
        SetTimer(ShowRecommendMenuIfIdle, -1)
}

; ==========================================================
; [상담 결과 추천 모달 감시 및 처리 엔진 (순수 UIA)]
;  - 1단계: F2 완료 후 백그라운드에서 UIA로 '상담 결과 추천' 모달('처리내용' slds-textarea) 자동 감지
;  - 2단계: 모달 감지 시 키보드 F1 ~ F4 선택 팝업 표시 (크롬 포커스 비간섭)
;  - 3단계: [F1 ~ F3] 선택 시 해당 행 체크박스(divTableTRColForGeneralD-No) 클릭 / [F4] 선택안함
;  - 4단계: '유/무상' 라디오 그룹 내 '무상' 라디오 버튼 클릭
;  - 5단계: '처리내용' 텍스트 영역 클릭하여 포커스 진입
;  - 6단계: 이력셋 선택 메뉴(F4) 자동 실행
; ==========================================================
;  - 감시 주기: 350ms에서 시작, 스캔 시간의 2배 이상 / 저장 뒤 10초가 지나면 최소 1초 (WatchRecommendModal에서 조정)
StartRecommendWatcher() {
    global RecommendWatchStartTick, RecommendWatchActive, RecommendWatchPeriod, RecommendWatchMaxMs, RecommendWaitSec
    RecommendWatchMaxMs     := RecommendWaitSec * 1000   ; 이번 감시의 한도 (기본 20초 - [옵션] 추천대기초, 개선사항 2-3 / 감시 도중 옵션이 바뀌어도 이번 감시는 그대로)
    RecommendWatchStartTick := A_TickCount
    RecommendWatchActive    := true
    RecommendWatchPeriod    := 350
    SetTimer(WatchRecommendModal, 350)
}

StopRecommendWatcher() {
    global RecommendWatchActive
    RecommendWatchActive := false
    SetTimer(WatchRecommendModal, 0)
}

WatchRecommendModal() {
    global TargetChromeHwnd, IsMacroRunning, RecommendWatchStartTick, RecommendWatchActive, RecommendWatchPeriod, RecommendWatchMaxMs

    if (!RecommendWatchActive) {   ; 이미 꺼진 감시의 남은 틱
        SetTimer(WatchRecommendModal, 0)
        return
    }

    ; 최대 20초 감시 후 자동 종료 (추천 창이 안 뜨는 경우 오래 붙잡지 않도록 / 이후에는 F2로 수동 호출 - F2 시작 때 추천 창이 떠 있으면 메뉴를 띄움)
    ;  (20초는 기본값 - HK_설정.txt [옵션] 추천대기초로 5~120초, 감시 시작 때 RecommendWatchMaxMs로 정해짐 - 개선사항 2-3)
    if ((A_TickCount - RecommendWatchStartTick) > RecommendWatchMaxMs) {
        StopRecommendWatcher()
        if (IsMacroRunning || PopupManager.IsOpen)   ; 다른 작업·팝업 중에는 기존처럼 안내 생략
            return
        if (A_IsSuspended) {  ; 일시정지 중에는 화면을 확인하지 않았으므로 '뜨지 않았다'고 단정하지 않음
            Tip("ℹ️ 일시정지 중이라 상담 결과 추천 창 감시를 멈췄습니다.`n추천 창이 떠 있으면 F8로 다시 켠 뒤 F2를 눌러 추천 메뉴를 열어 주세요.", 3000)
            return
        }
        ; 끝내기 전에 마지막으로 1회 확인 (감시 대부분을 일시정지로 보내고 한도 직전에 풀었으면 화면을 거의 보지 못했으므로)
        lastHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
        lastOpen := lastHwnd ? UIAHelper.IsRecommendModalOpen(lastHwnd) : 0
        ; 스캔하는 동안 끼어든 입력에 맞춰 다시 판단 (F2·F4 등 다른 작업·팝업 시작 / 다른 곳에서 감시를 다시 켬 -> 안내 없이 끝 / F8 일시정지 -> 일시정지 안내)
        if (IsMacroRunning || PopupManager.IsOpen || RecommendWatchActive)
            return
        if (A_IsSuspended) {
            Tip("ℹ️ 일시정지 중이라 상담 결과 추천 창 감시를 멈췄습니다.`n추천 창이 떠 있으면 F8로 다시 켠 뒤 F2를 눌러 추천 메뉴를 열어 주세요.", 3000)
            return
        }
        if (lastOpen == 1) {
            ShowRecommendMenu()
            return
        }
        Tip("ℹ️ 상담 결과 추천 창이 " (RecommendWatchMaxMs // 1000) "초 동안 뜨지 않아 기다리기를 멈췄습니다.`n나중에 뜨면 F2를 눌러 추천 메뉴를 열 수 있습니다.", 3000)
        return
    }

    ; 다른 팝업(이력셋·변수·증상 선택 등, 추천 메뉴 자신 포함)이 열려 있으면 바꾸지 않음 (닫힌 뒤 다음 주기에 표시)
    ;  (열린 이력셋 팝업이 추천 메뉴로 바뀌는 순간 누른 F키가 '추천 n번 행 체크'로 실행되는 것 방지)
    ;  - F8 일시정지 중에도 띄우지 않음 (팝업 단축키가 꺼져 있어 조작도 닫기도 안 됨 - 일시정지를 풀면 다음 주기에 표시, 20초 한도 안에서)
    if (IsMacroRunning || PopupManager.IsOpen || A_IsSuspended)
        return

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_group SfBrowser")
    if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
        return

    t0 := A_TickCount, st0 := RecommendWatchStartTick
    if (UIAHelper.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 열림 여부만 보는 가벼운 스캔 (편집칸만, 판정 불가 -1은 '아님'으로 보고 다음 주기에)
        ; 스캔 도중 감시가 꺼졌거나 / 다른 스레드(F2 2부 등)가 감시를 다시 시작했거나 / 매크로·팝업이 시작됨 -> 메뉴를 띄우지 않음
        if (!RecommendWatchActive || IsMacroRunning || PopupManager.IsOpen || A_IsSuspended || RecommendWatchStartTick != st0)
            return
        StopRecommendWatcher()
        ShowRecommendMenu()
        return
    }
    ; [감시 주기] 스캔 시간의 2배 이상 (저장 뒤 10초까지 최소 350ms, 그 뒤 최소 1초, 최대 3초) -> 느린 PC에서 크롬을 쉬지 않고 붙잡지 않도록
    ;  - 100ms 이상 달라질 때만 타이머를 다시 맞춤 / 스캔 도중 F1·F3가 감시를 껐거나 다른 스레드가 다시 시작했으면 주기를 건드리지 않음
    ;    (스캔 도중 끼어든 스레드의 실행 시간이 섞여 주기가 수십 초로 늘어나지 않도록 최대 3초)
    if (RecommendWatchActive && RecommendWatchStartTick == st0) {
        p := Max(((A_TickCount - RecommendWatchStartTick) < 10000) ? 350 : 1000, Min(3000, (A_TickCount - t0) * 2))
        if (Abs(p - RecommendWatchPeriod) >= 100)
            RecommendWatchPeriod := p, SetTimer(WatchRecommendModal, p)
    }
}

ShowRecommendMenu() {
    global TargetChromeHwnd, RecShownTick

    ; F2 수동 호출로 메뉴를 띄운 경우에도 감시 중지 (감시가 계속 돌면 추천 선택 후 열린 이력셋 팝업을
    ;  추천 메뉴로 다시 덮어써, F1 입력 시 체크박스를 다시 클릭하는 오입력이 생길 수 있음)
    StopRecommendWatcher()
    ; 감시와 저장 직후 타이머가 겹쳐 두 번 불려도 이미 떠 있는 메뉴가 Show의 '같은 팝업이면 닫기'로 사라지지 않게
    if PopupManager.IsActive("recommend")
        return
    RecShownTick := A_TickCount   ; 추천 창이 처리 단계로 넘어감 (F3가 '곧 뜰 추천 창' 확인을 생략하는 근거)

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
    if !CanStartMacro()   ; 다른 자동화 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd) {
        Tip("⚠️ 세일즈포스 창을 찾을 수 없습니다.", 2000)
        return
    }
    ; [클릭 전 화면 환경 점검] 배율이 다른 다중 모니터 / 웹 화면 배율 지원 범위 밖이면 체크·무상 클릭 전에 중단 (실행 표시 전이라 정리할 상태 없음)
    if ((envErr := CheckClickEnv(chromeHwnd)) != "") {
        Tip("⚠️ [상담결과 중단] " envErr, 6000)
        return
    }

    ; 창 활성화·화면 스캔부터 실행 중으로 표시 (F키 흡수 / Esc 비상 중지 / 통화 감지 F1 끼어들기 차단)
    BeginMacro("상담결과 추천 선택")
    needFreeCheck := false, freeMissing := false, focusOk := -1
    runResult := ""   ; 완료·중단 결과 (개선사항 5번 ② - 멈추는 곳마다 채우고 finally의 EndMacro로 넘김)
    try {
        if (!ActivateWin(chromeHwnd, 2)) {
            runResult := "중단 - 세일즈포스 창 활성화 실패"
            Tip("⚠️ 세일즈포스 창 활성화에 실패했습니다.", 2000)
            return
        }

        ; [순수 UIA 스캔] 체크박스 열(divTableTRColForGeneralD-No), '유/무상' 라디오 그룹, '처리내용' slds-textarea
        ;  - 고른 번호(1~3)의 추천 행까지 보일 때까지 대기 (추천 행이 늦게 그려지는 경우 대비, 보이는 즉시 진행, 최대 2초)
        ;    (추천이 고른 번호보다 적은 경우에도 끝나도록 한도는 2초 - 창 자체는 감시가 이미 확인한 상태)
        need := (choice >= 1 && choice <= 3) ? choice : 0
        modal := 0
        Ready() => ((modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.rowCells.Length >= need)
        WaitUntil(Ready, 2000, 100, 2)
        if (!IsObject(modal) || !modal.bodyEdit) {
            runResult := "중단 - 추천 창 요소 못 찾음"
            Tip("⚠️ 상담 결과 추천 모달 요소를 찾을 수 없습니다.", 2000)
            ; 못 찾음 후보 기록 (개선사항 7번 ① 2026-10-22 사용자 요청: 추천대로, 로그만) - 빠진 것은 '처리내용' 칸이므로 단서는 '처리' (편집칸만)
            UIAHelper.LogNearMiss(chromeHwnd, "추천 창 처리내용", [50004], ["처리"])
            return
        }

        ; 1) 추천 상담유형 체크박스 (UIA 행 셀 중심: 681, 409)
        ;  - 고른 행이 화면 밖(모달 스크롤로 가려짐)이거나 화면에서 찾지 못했으면 클릭 없이 중단
        ;    (v5의 '1행 + 40px 간격' 추정 클릭은 v6에서 뺌)
        ;    (기존: 행을 하나도 못 잡으면 유형 체크를 조용히 건너뛰고 무상·처리내용·이력셋까지 진행 -> 고른 유형이 선택된 줄 알게 됨)
        if (need) {
            row := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
            if (row && !row.off) {
                cbX := row.cx, cbY := row.cy
            } else {
                Log("REC  추천 " need "번 행 미발견/화면 밖 (잡힌 행 " modal.rowCells.Length "개) -> 클릭 없이 중단")
                runResult := "중단 - 추천 " need "번 행 못 찾음"
                Tip("⚠️ 추천 " need "번 행을 화면에서 찾지 못했습니다 (보이는 행 " modal.rowCells.Length "개).`n"
                    . "상담 결과 추천 창에서 유형을 직접 선택한 뒤, 무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 4500)
                return
            }
            Tip("📌 [상담결과] " need "번 상담유형 선택 중...", 0)
            rowBefore := UIAHelper.InnerCheckState(row)   ; 누르기 전 그 행 체크 상태 (1 체크 / 0 아님 / -1 판정 불가)
            if !SafeClick(cbX, cbY, 85, 60, row)   ; 체크박스 칸 -> 안의 체크박스에 동작 (UIAHelper.ClickElement)
                return
            ; 체크 뒤 모달이 다시 그려질 수 있으므로 무상·처리내용은 새 스캔 좌표로 누름 (보이는 즉시 진행, 최대 2초)
            if !WaitUntil(() => (modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit, 2000, 50, 1) {
                runResult := "중단 - 유형 체크 뒤 추천 창 다시 못 찾음"
                Tip("⚠️ 추천 유형 체크 뒤 상담 결과 추천 창을 다시 찾지 못해 중단했습니다.`n무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 3500)
                return
            }
            ; [체크 반영 확인] (검토 확정 지적 2026-10-22 - 백그라운드 클릭은 '동작을 보냄 = 성공'이라 체크가 안 돼도 무상·처리내용까지 진행할 수 있음:
            ;  업무 PC 2차 시험에서 추천 체크가 안 된 채 진행된 실측)
            ;  - 새로 읽은 그 행의 체크 상태가 '체크 안 됨(0)'이면 최대 1초 더 확인 -> 그래도 0이면 무상·처리내용으로 넘어가지 않고 안내 후 중단
            ;  - 상태를 읽지 못하면(-1) 로그만 남기고 진행 (기존과 같음)
            ;  - 누르기 전에 이미 체크돼 있었으면 누른 결과 체크가 풀림(0) -> 같은 안내로 멈춤 (예전 마우스 클릭도 풀렸음 - 이제는 알려 줌)
            RowCheckNow() {
                r2 := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
                return r2 ? UIAHelper.InnerCheckState(r2) : -1
            }
            rowAfter := RowCheckNow()
            if (rowAfter == 0)
                WaitUntil(() => ((modal := UIAHelper.ScanRecommendModal(chromeHwnd)).bodyEdit && (rowAfter := RowCheckNow()) != 0), 1000, 100, 2)
            Log("REC  추천 " need "번 체크 상태: 누르기 전 " rowBefore " -> 누른 뒤 " rowAfter " (1 체크 / 0 아님 / -1 판정 불가)")
            if (rowAfter == 0) {
                runResult := "중단 - 추천 " need "번 유형 체크 " (rowBefore == 1 ? "풀림" : "반영 안 됨")
                Tip("⚠️ 추천 " need "번 유형 " (rowBefore == 1 ? "체크가 이미 돼 있어 누른 결과 체크가 풀렸습니다." : "체크가 반영되지 않았습니다.") "`n"
                    . "상담 결과 추천 창에서 유형 체크를 직접 확인한 뒤, 무상·처리내용은 직접 입력하고 이력셋은 F4로 붙여 주세요.", 5000)
                return
            }
        }

        ; 2) '무상' 라디오 선택 (모달 '유/무상' 그룹 안의 요소만 사용)
        ;    1순위: '무상' 라디오 단추 자체 / 2순위: '무상' 라벨 텍스트
        ;    (백그라운드 클릭 2026-10-22: 찾아 둔 요소에 바로 동작을 보내므로 SLDS가 1x1로 숨긴 라디오 input도 그대로 누를 수 있음
        ;     -> 예전 마우스 클릭의 '8x8 이상일 때만 라디오' 조건은 뺌. 라벨은 라디오를 못 찾았을 때만 - 라벨 글자의 기본 동작 = 감싼 라벨 클릭)
        ;    못 찾으면 누르지 않고 이력셋 팝업 뒤 안내
        ;    (v5의 3순위 '유/무상 그룹 x+145' 추정 클릭은 v6에서 뺌 - 과거 16px 어긋남으로 '1개월이내' 오선택 기록 있음)
        muT := modal.freeRadio ? modal.freeRadio : modal.freeLabel
        if (muT) {
            muX := muT.cx
            muY := muT.cy
        } else {
            muX := 0, muY := 0
            freeMissing := true
            Log("REC  '무상' 단추 미발견 -> 선택하지 않음")
            ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만) - '무상' 라디오와 '유/무상' 라디오 그룹 (라벨 글자(50020)는 읽지 않음)
            UIAHelper.LogNearMiss(chromeHwnd, "무상", [50013, 50026], ["무상"])
        }
        if (muT) {
            Tip("📌 [상담결과] '무상' 선택 중...", 0)
            if !SafeClick(muX, muY, 85, 120, muT)
                return
            ; 선택 결과 재확인은 안내용이라 이력셋 팝업을 먼저 띄운 뒤 수행 (라디오 선택 상태를 읽을 수 있을 때만)
            needFreeCheck := (modal.freeRadio ? true : false)
        }

        ; 3) '처리내용' 텍스트 영역 (UIA '처리내용' slds-textarea X+80=788, cy=644)
        Tip("✍️ [상담결과] '처리내용' 포커스 ➔ 이력셋(F4) 실행...", 0)
        if !SafeClick(modal.bodyEdit.x + 80, modal.bodyEdit.cy, 85, 60, modal.bodyEdit)
            return

        ; [처리내용 포커스 확인] 이력셋이 다른 편집칸에 붙지 않도록 커서 위치 확인 (값은 읽지 않음 - 이름·종류만)
        ;  - 1 = '처리내용' / 0 = 이름 있는 다른 편집칸에 커서가 있음이 확실 (한도까지 다시 봄) / -1 = 판정 불가 (지금처럼 진행)
        n := "", v := "", ct := 0
        focusOk := WaitUntil(() => (!UIAHelper.GetFocused(&n, &v, false, &ct) ? -1 : (n == "처리내용") ? 1 : (ct == 50004 && n != "") ? 0 : -1), 1000, 50, 2)
        if (focusOk != 1)
            Log("REC  처리내용 포커스 " ((focusOk == 0) ? "확인 안 됨 (다른 편집칸)" : "판정 불가") " (포커스 이름 길이 " StrLen(n) " / 종류 " ct ")")
        ; [실행 결과] (개선사항 5번 ②) 처리내용 커서 확인 안 됨(0)이면 아래에서 이력셋 팝업을 띄우지 않고 안내만 -> 중단
        ;  / '무상'을 못 찾아 누르지 않았으면 '완료(무상 못 찾음)' (이력셋 팝업 뒤 안내)
        runResult := (focusOk == 0) ? "중단 - 처리내용 커서 확인 안 됨(이력셋 팝업 안 띄움)"
                   : freeMissing ? "완료(무상 못 찾음)" : "완료"

        ToolTip()
    } finally {
        EndMacro(runResult)
    }

    if (focusOk == 0) {
        Tip("⚠️ '처리내용' 칸에 커서가 있는지 확인되지 않았습니다.`n칸을 클릭한 뒤 F4로 이력셋을 선택해주세요.", 3500)
        return
    }

    ; 4) 처리내용에 이력셋 팝업 메뉴 즉시 실행
    ShowHistoryMenu()
    ; '무상' 재확인은 별도 스레드에서 (이 핫키 스레드가 스캔 동안 붙잡혀 있으면 이력셋 팝업의 F키 입력이 버려짐)
    if (needFreeCheck)
        SetTimer(CheckFreeRadioAfterPopup.Bind(chromeHwnd, 1), -500)
    else if (freeMissing)   ; '무상'을 찾지 못해 누르지 않은 경우 안내 (이력셋 팝업 뒤)
        SetTimer(() => Tip("⚠️ '무상' 단추를 찾지 못해 선택하지 않았습니다. 상담 결과 추천 창에서 직접 선택해 주세요.", 4000), -300)
}

; '무상' 라디오 선택 재확인 (안내용, 읽기 전용) - 0.5초 간격 최대 3회, 끝까지 '선택 안 됨(0)'이 확실할 때만 안내
;  - 반영이 늦은 PC에서 잘못된 경고를 줄이고, 한 번에 길게 붙잡지 않도록 회차마다 타이머로 다시 확인
CheckFreeRadioAfterPopup(chromeHwnd, n := 1) {
    global IsMacroRunning
    if (IsMacroRunning)   ; 이미 이력셋 붙여넣기 등이 진행 중이면 생략
        return
    check := UIAHelper.ScanRecommendModal(chromeHwnd)
    if !(check.freeRadio && check.freeRadio.selected == 0)
        return
    if (n < 3) {
        SetTimer(CheckFreeRadioAfterPopup.Bind(chromeHwnd, n + 1), -500)
        return
    }
    Tip("⚠️ '무상' 선택이 확인되지 않았습니다. 상담 결과 추천 창에서 직접 확인해주세요.", 3500)
}

; ==========================================================
; [서랍 목록 기준 스캔] 검색·클릭 직전 목록(갱신 판정 기준) - 스캔 실패와 '빈 목록' 구분
;  - 스캔이 실패하면 다시 스캔 (성공하는 즉시 진행, 최대 1.5초·2회 이상) -> 끝내 실패하면 0 (호출부에서 중단)
;    (기존: 스캔 1회 실패 = 빈 목록 "0:" 기준 -> 화면에 남아 있던 직전 고객 목록도 '갱신됨'으로 채택될 수 있었음)
;  - 반환: 목록 배열(빈 목록 포함) / 0 = 스캔 실패
; ==========================================================
;  - allSel = true: [6.3.0] 모든 행의 선택 상태도 읽음 (그 목록에서 선택된 행 수 -> WaitDrawerTreeItem selBefore - '선택이 풀리면 새 목록' 판정용)
ScanTreeBaseline(chromeHwnd, col, drawerLeftX, treeMinY, allSel := false) {
    items := []
    ok := WaitUntil(() => ((items := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, allSel ? -1 : 0)), UIAHelper.lastScanOk), 1500, 50, 2)
    if (!ok)
        Log("UIA  서랍 목록 기준 스캔 실패 (" col "열)")
    return ok ? items : 0
}

; ==========================================================
; [목록 행 선택 확인] 제품(소)·증상 소분류 행 클릭 뒤 그 행이 '선택됨'으로 바뀌었는지 확인
;  - 업무 PC 실측: 서랍 목록 3열 항목도 선택 상태(aria-selected)를 노출 (직전에 고른 항목 selected=true)
;  - 클릭 뒤 고정 대기 대신 선택 상태가 확인되는 즉시 진행 (클릭 뒤 최소 120ms는 그대로)
;  - '선택 안 됨(0)'이 한도(1.5초·2회)까지 계속될 때만 1회 다시 누름 (트리 행은 다시 눌러도 선택이 풀리지 않음)
;  - 스캔 실패는 판정 보류(다시 누르지 않음) / 행 이름이 바뀌었거나(-2) 상태를 읽을 수 없으면(-1) 기존처럼 남은 고정 대기 후 진행
;  - 반환: 1 = 선택 확인 / -1 = 판정 불가(진행) / -2 = 행이 바뀜(진행, 로그) / 0 = 다시 눌러도 선택 안 됨(호출부가 저장 전 중단) / -3 = 클릭 거부
;          -4 = '상담 결과 추천' 창이 서랍을 덮고 있음 (누르지 않음 / 확인 중에 떴으면 다시 누르지 않음 -> 호출부가 RecModalBlocks로 중단)
; ==========================================================
ClickTreeItemVerified(chromeHwnd, col, idx, item, drawerLeftX, treeMinY, postWait) {
    global IsMacroRunning
    if (UIAHelper.recModalSeen)        ; 바로 앞 목록 스캔에서 '상담 결과 추천' 창이 서랍을 덮음 -> 누르지 않음 (-4)
        return -4
    if !SafeClick(item.cx, item.cy, 65, 60, item)   ; 클릭 뒤 고정 대기는 짧게 (아래에서 선택 상태가 바뀐 것을 확인하며 기다림, 기존 120ms)
        return -3
    st := "", fresh := 0
    Check() {
        rows := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, idx)   ; 확인할 행만 선택 상태 계산
        if (!UIAHelper.lastScanOk)
            return 0                                     ; 스캔 실패: 판정 보류 (st 그대로)
        same := (rows.Length >= idx && rows[idx].name == item.name)
        if (same)
            fresh := rows[idx]                           ; 방금 새로 읽은 같은 행 (다시 누를 때 이 요소로 - 목록이 다시 그려져 옛 요소가 사라진 경우 대비)
        st := same ? rows[idx].selected : -2
        return (st == 1 || st == -1) ? 1 : 0             ; 0(선택 안 됨)·-2(행 바뀜)는 한도까지 다시 봄
    }
    WaitUntil(Check, 1500, 50, 2)
    if (UIAHelper.recModalSeen)        ; 확인하는 동안 추천 창이 떠서 서랍을 덮음 -> 다시 누르지 않음 (첫 클릭이 추천 창에 들어갔을 수 있음)
        return -4
    if (st == 0 && IsMacroRunning) {
        Log("UIA  목록 행 선택 미반영 -> 1회 다시 누름 (" col "열 " idx "번)")
        ; 다시 누를 때는 확인 스캔에서 새로 읽은 같은 행(이름 같음)을 누름 (검토 지적 2026-10-22: 첫 클릭 전 옛 요소는 다시 그려져 사라졌을 수 있음)
        again := fresh ? fresh : item
        if !SafeClick(again.cx, again.cy, 65, 120, again)
            return -3
        st := ""
        WaitUntil(Check, 1500, 50, 2)
    }
    if (st == "")
        st := -1
    if (st != 1) {
        Log("UIA  목록 행 선택 확인 " ((st == 0) ? "안 됨 (다시 눌러도 선택 안 됨)" : (st == -2) ? "불가 (행 이름이 바뀜)" : "불가 (선택 상태를 읽을 수 없음)") " (" col "열 " idx "번)")
        if (st != 0)
            Sleep(Max(0, postWait - 60))                 ; 판정 불가: 기존 고정 대기만큼 채운 뒤 진행 (클릭 뒤 60ms 포함)
    }
    return st
}

; ==========================================================
; [추천 창 가림 확인] 'AI 추천' 결과인 '상담 결과 추천' 창(웹 화면 전체를 덮는 대화상자)이 떠 있으면 그 아래 서랍을 누르지 않고 멈춤
;  - 업무 PC 실측: 'AI 추천'을 누르고 약 6.7초 뒤 화면 전체 크기 대화상자로 뜸 -> 그 뒤의 서랍 클릭은 추천 창(유/무상 라디오 등)에 들어감
;    (평소 2부는 'AI 추천' 클릭 뒤 약 3.5초 만에 저장까지 끝나 해당 없음 / 전산이 느린 날, 또는 F2 전에 'AI 추천'을 직접 눌러 둔 경우)
;  - 판정은 바로 앞 서랍·목록 스캔이 함께 읽은 결과(UIAHelper.recModalSeen) -> 추가 스캔 없음
;  - 멈추면 추천 메뉴를 바로 띄움 (추천 창부터 처리하도록) / part2 = 2부(증상·저장 남음) 안내 문구
;  - 반환: true = 추천 창이 떠 있어 멈춤 (호출부는 바로 return)
; ==========================================================
RecModalBlocks(stage, part2 := true) {
    if !UIAHelper.recModalSeen
        return false
    Log("F2   상담 결과 추천 창이 떠 있어 '" stage "' 전에 중단")
    Tip(part2 ? "⚠️ AI 추천 결과(상담 결과 추천 창)가 먼저 떠서 " stage " 전에 멈췄습니다.`n잠시 뒤 뜨는 추천 메뉴(F1~F4)로 추천 창을 처리한 뒤, 검색 도구의 증상 선택과 [저장]은 직접 해 주세요.`n(메뉴가 안 뜨면 F2)"
              : "⚠️ 상담 결과 추천 창이 떠 있어 " stage " 전에 F2를 멈췄습니다.`n잠시 뒤 뜨는 추천 메뉴(F1~F4)로 추천 창을 처리한 뒤 F2를 다시 눌러 주세요.", 5000)
    SetTimer(ShowRecommendMenuIfIdle, -800)   ; F2 정리(마우스·클립보드 복원, 중단 안내) 뒤 추천 메뉴 표시
    return true
}

; 0.8초 사이 시작된 작업·열린 팝업(이력셋 등)은 바꾸지 않음 (추천 감시와 같은 기준) - 그때는 F2로 언제든 메뉴를 열 수 있음 (F2 시작 확인)
;  - F8 일시정지 중에도 띄우지 않음 (팝업을 조작할 수 없음)
;  - 다른 팝업이 열려 있거나 일시정지 중이라 지금 못 띄우면 추천 창 감시로 넘김 (닫히거나 일시정지를 풀면 띄움, 20초 한도 - 안내 없이 끝나지 않도록)
;    (다른 작업이 진행 중이면 넘기지 않음 - F3 등은 감시를 일부러 끄므로 / 그때는 F2로 열면 됨)
ShowRecommendMenuIfIdle() {
    global IsMacroRunning
    if (IsMacroRunning)
        return
    ; 추천 메뉴가 이미 떠 있으면 아무것도 하지 않음 (감시를 다시 켜면 취소·처리 뒤 추천 메뉴가 또 떠서 체크박스를 다시 누를 수 있음
    ;  - ShowRecommendMenu가 감시를 끄는 이유와 같음 / 이전 감시나 F2 시작 확인이 이 타이머보다 먼저 메뉴를 띄운 경우)
    if PopupManager.IsActive("recommend")
        return
    if (PopupManager.IsOpen || A_IsSuspended) {
        StartRecommendWatcher()
        return
    }
    ShowRecommendMenu()
}

; [서랍 목록 열 섞임·스크롤 안내] 마지막 목록 스캔에서 열 구분이 화면과 맞지 않았거나 목록이 스크롤돼 있었으면 중단 안내 끝에 덧붙임
TreeMixedHint() => (UIAHelper.treeMixed ? "`n(목록 열 구분이 화면과 맞지 않습니다. 크롬 확대 100%(Ctrl+0)인지 확인해 주세요)" : "")
    . (UIAHelper.treeScrolled ? "`n(목록이 아래로 스크롤되어 있어 몇 번째 항목인지 알 수 없습니다. 목록을 맨 위로 올려 주세요)" : "")

; ==========================================================
; [검색 재실행 1회] 검색 뒤 목록 갱신이 끝내 확인되지 않았을 때만 (검색은 다시 해도 결과가 같은 동작 - 토글 아님)
;  - 서랍을 다시 스캔해 그 탭이 '선택 안 됨'이 아니고(선택됨 또는 판정 불가) 'Search' 입력칸이 보일 때만 입력칸을 눌러 다시 검색
;  - 입력칸 값이 검색어와 같으면 Enter만, 다르면 지우고 다시 입력
;  - 반환: 다시 검색했으면 true / 조건이 맞지 않아 하지 않았으면 false (호출부는 기존처럼 안내 후 중단)
;  - focusStop: [Search 칸 커서 확인] 개선사항 4번 B-2 (2026-10-22 사용자 요청: 추천대로)
;    입력칸을 누른 뒤 커서가 '이름 있는 다른 편집칸'에 있는 것이 확실하면 지우기·Enter 전에 멈추고 true (반환은 false)
;    -> 호출부는 '목록을 못 찾음' 안내 대신 '커서가 들어가지 않음' 안내 후 중단 (1부 제품 검색·2부 증상 검색의 첫 검색과 같은 판정)
; ==========================================================
RerunDrawerSearch(chromeHwnd, tabKey, term, &focusStop := false) {
    global IsMacroRunning
    focusStop := false
    if (!IsMacroRunning)
        return false
    d := UIAHelper.ScanSearchToolDrawer(chromeHwnd, tabKey)   ; 그 탭의 선택 상태와 입력칸 값까지 읽음
    if (UIAHelper.recModalSeen) {   ; 추천 창이 서랍을 덮음 -> 누르지 않음 (호출부의 RecModalBlocks가 안내·추천 메뉴)
        Log("RETRY 추천 창이 서랍을 덮어 검색 재실행 생략 (" tabKey ")")
        return false
    }
    tab := d.%tabKey%
    if (!d.searchInput || !tab || tab.selected == 0) {
        Log("RETRY 검색 재실행 생략 (" tabKey " " (tab ? "선택상태 " tab.selected : "탭 없음") " / 입력칸 " (d.searchInput ? "있음" : "없음") ")")
        return false
    }
    Log("RETRY 목록 갱신 확인 안 됨 -> 검색 1회 다시 실행 (" tabKey ")")
    ; [Search 칸 커서 확인] 개선사항 4번 B-2 - 클릭 뒤 고정 대기 120 -> 50ms + FocusIsOtherEdit 조건 대기 (최대 1초, 첫 검색과 같은 방식)
    ;  - 확실히 다른 편집칸에 커서가 있으면 ^a{Backspace}(검색어가 다를 때)·Enter 전에 멈춤 / 'Search'·편집칸 아님·판정 불가는 그대로 진행
    ;  - [측정 로그] 검토 지적 #11 (2026-10-22) - 진행할 때 포커스가 편집칸이 아니었으면 종류만 1줄 (첫 검색과 같음, 동작은 그대로)
    ;  - 멈출 때의 추천 창 확인(검토 지적 #12)은 호출부가 안내 직전에 함 (여기서는 focusStop만 알림)
    if !SafeClick(d.searchInput.cx, d.searchInput.cy, 65, 50, d.searchInput)
        return false
    searchFocusCt := 0
    if !WaitUntil(() => !FocusIsOtherEdit("Search", &searchFocusCt), 1000, 50, 2) {
        focusStop := true
        Log("RETRY 검색 재실행: Search 칸 클릭 뒤 커서가 다른 편집칸 -> 지우기 전 중단 (" tabKey ")")   ; 요소 이름은 남기지 않음
        return false
    }
    LogSearchFocusKind("RETRY 검색 재실행 (" tabKey ")", searchFocusCt)
    if (d.searchInput.value != term) {
        Send("^a{Backspace}")
        Sleep(60)
        SendText(term)
        Sleep(60)
    }
    Send("{Enter}")
    Sleep(100)   ; 검색 쿼리 반영 최소 대기 (첫 검색과 같음) 후 호출부에서 목록 갱신 대기
    return true
}

; ==========================================================
; [검색 도구 탭 전환 대기] tabKey: "prodTab"(제품검색) / "sympTab"(증상검색)
;  - 탭 선택 상태를 읽을 수 있으면 그 탭이 '선택됨(1)'이 될 때까지 대기 (최대 3초, 선택되는 즉시 진행)
;  - 선택 상태를 읽을 수 없으면(-1) 클릭 후 최소 350ms(기존 고정 대기)가 지난 뒤의 새 스캔을 사용
;  - [재시도 1회] 한도 안에 전환되지 않았고 마지막 스캔에서 그 탭이 '선택 안 됨(0)'으로 확실할 때만 탭을 한 번 더 누르고 다시 대기
;    (탭 선택은 다시 눌러도 결과가 같은 동작 / 선택 상태를 읽을 수 없거나 탭이 안 보이면 다시 누르지 않음 -> 선택된 탭을 건드리지 않음)
;  - 반환: 전환이 확인된 서랍 스캔 결과 / 끝내 전환이 확인되지 않으면 0 (호출부에서 중단)
; ==========================================================
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 3000) {
    global IsMacroRunning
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
    ; (선택 상태를 판정할 수 없는 탭은 IsSwitched가 클릭 350ms 뒤 스캔을 이미 돌려주므로 시간 초과 뒤 마지막 스캔 대체는 두지 않음)
    if (IsMacroRunning && !UIAHelper.recModalSeen && last && last.%tabKey% && last.%tabKey%.selected == 0) {   ; 추천 창이 서랍을 덮었으면 다시 누르지 않음
        Log("RETRY 검색 도구 탭 재클릭: " tabKey " (선택 안 됨 확인)")
        if SafeClick(last.%tabKey%.cx, last.%tabKey%.cy, 65, 60, last.%tabKey%) {
            clickTick := A_TickCount
            if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
                Log("UIA  검색 도구 탭 전환 확인 (재클릭 뒤): " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
                return r
            }
        }
    }
    Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
    ; [못 찾음 후보 기록] 개선사항 7번 ① (2026-10-22 사용자 요청: 추천대로, 로그만) - 탭 전환(상태) 실패는 대상이 아니지만,
    ;  마지막 스캔에서 탭은 '선택 안 됨(0)'이 아닌데(선택됨·판정 불가) 'Search' 칸만 없어서 실패한 경우는 실제로는 'Search 칸 못 찾음'
    ;  (IsSwitched가 Search 칸을 함께 요구하므로 호출부의 'Search 입력창을 찾지 못해' 분기까지 가지 않음) -> 그 경우만 Search 칸 후보 기록
    if (last && last.%tabKey% && last.%tabKey%.selected != 0 && !last.searchInput)
        UIAHelper.LogNearMiss(chromeHwnd, "Search 칸", [50004], ["Search", "검색"])
    return 0
}

; ##########################################################
; ## [파트 8] F3 흐름: 발송업무 제목/내용 자동 입력
; ##########################################################

; ==========================================================
; [3번 기능 (F3)] 발송업무 팝업 ([F1] 미포함 / [F2] 납부방법 변경 포함 / [F3]·[F4] 같은 순서 + 보내기 + 변수삭제) -> 제목/내용 자동 입력 (순수 UIA)
;  - [F1]~[F4] 모두: 발송업무 전에 상담 화면 '처리결과'를 '기타_기타'로 바꾸고 [저장] (6.3.0 - F3ResultToGita)
;  - [F3]·[F4]: 입력 뒤 '보내기' 단추까지 누르고 발송(제목·내용 칸 비워짐)이 확인되면 변수삭제 (F3PressSend)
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

; ==========================================================
; [F3 처리결과 '기타_기타' + 저장] 6.3.0 (2026-10-23 사용자 요청 - 발송업무 전에, 발송 문구 팝업 [F1]~[F4] 모두)
;  - 상담 화면 '처리결과'(평소 '응대중')를 '기타_기타'로 바꾸고 편집 아래 [저장]을 누른 뒤 발송업무로 감
;  - 순서: 처리결과 줄·연필 찾기 -> 연필(편집 모드) -> 콤보 -> 목록에서 '기타_기타' -> 값 확인 -> 화면 안 나란한 [취소]·[저장] 짝의 [저장] -> 저장 확인
;    (개발 PC 실제 세일즈포스 시험 2026-10-23: 연필 Invoke 0.3초 뒤 콤보 / 콤보는 감싼 단추 Invoke로 열림 / 항목 Invoke 0.26초 뒤 값 반영
;     / 편집 아래 [취소]·[저장] 짝 창 기준 912,960·974,960 / 첫 판 함수로 [저장] 바로 앞까지 0.66초 / [저장]은 시험에서 누르지 않고 [취소] - 업무 PC에서 처음 누름)
;    (지금 함수(후보 모으기·OnePick, 펼침 확인)는 실제 화면에서 보기 화면 읽기만 확인 - 편집 모드에서의 읽기는 흉내 실행으로만 확인, 실측 전)
;  - 사용자 선택 (2026-10-23):
;    · 저장된 값(보기 화면 줄)이 이미 '기타_기타'면 연필·저장 없이 건너뜀
;    · 이미 편집 모드(다른 칸 편집 중)여도 처리결과만 바꾸고 저장 (그 칸들도 함께 저장됨)
;    · 편집 모드에서 '기타_기타'가 골라져만 있고 저장 전이면 고르기 없이 [저장]만 누름 (앞 F3가 저장 직전에 멈춘 뒤 다시 누른 경우 등)
;    · 저장을 누른 뒤 확인이 안 되면 다시 누르지 않고 안내만, 발송업무는 계속
;    · 경고(warn)는 발송업무가 끝까지 가서 마지막 안내가 뜰 때만 보임 - 중간에 멈추면 로그·실행 결과에만 남음 (사용자 선택: 지금처럼 두기)
;  - 개발자 결정 (2026-10-23, 보고함 - 사용자가 따로 고르지는 않음):
;    · 저장 전에 막히면(칸·연필·편집 칸·'기타_기타' 항목을 못 찾음 / 칸이 여럿 / 값이 안 바뀜 / 편집 아래 [저장]이 없거나 둘 이상·사용 불가):
;      저장하지 않고 경고만 남긴 채 발송업무는 계속 ('저장 확인이 안 되면 계속'에 맞춤 - 상담 화면에서 발송업무 탭이 앞이라 처리결과 칸이
;      안 읽혀도 F3가 막히지 않도록) / 연필을 이미 눌렀으면 편집 모드가 열린 채 남음 -> 경고에 '직접' 문구
;    · 추천 창이 보이면(처음이든 중간이든) 아무것도 더 누르지 않고 넘김 - [저장]은 누르지 않음 (곧이어 발송업무 첫 스캔이 '추천 창' 안내로 F3를 멈춤)
;      (검토 지적 2026-10-23: 예전에는 연필 뒤에 뜬 추천 창을 보지 않고 항목·[저장]을 누를 수 있었음)
;  - 누르기를 거부당하면 F3도 멈춤 (stop): 백그라운드 클릭 실패면 SafeClick 안내에 BgStopNote('어디까지 했는지')가 붙고,
;    다른 창이 앞에 나와 멈춘 경우는 붙지 않음 (StopForFocusLost는 BgStopNote를 쓰지 않음)
;  - 반환: { stop: true면 F3 멈춤, note: 실행 결과(EndMacro)에 덧붙일 말, warn: 마지막 안내에 덧붙일 경고("" = 없음) }
;  - 로그에는 처리결과 값(목록 값)·시간·단계만 (고객 정보 없음)
; ==========================================================
F3ResultToGita(hwnd) {
    global IsMacroRunning, BgStopNote
    target := "기타_기타"
    t0 := A_TickCount
    editOpened := false   ; 이 함수가 연필을 눌러 편집 모드를 열었는지 (경고 문구용)
    ; 저장 전에 막힘 -> 저장하지 않고 발송업무 계속 (로그 1줄 + 마지막 안내에 덧붙일 경고)
    Skip(why, what) {
        Log("F3   처리결과 못 바꿈 -> 저장 안 하고 발송업무 계속: " why)
        return { stop: false, note: "처리결과 못 바꿈(" why ")", warn: "`n⚠️ " what " 처리결과를 '" target "'로 바꾸지 못했습니다. 직접 바꿔 주세요." }
    }
    ; 추천 창이 보임 -> 더 누르지 않고 넘김 (stage: 어느 단계에서 봤는지 - 로그용)
    RecSkip(stage) {
        Log("F3   처리결과 멈춤: 추천 창이 떠 있음 (" stage ") -> 더 누르지 않음")
        return { stop: false, note: "처리결과 건너뜀(추천 창)"
            , warn: "`n⚠️ 추천 창이 떠 있어 처리결과를 '" target "'로 저장하지 않았습니다." (editOpened ? " (편집 모드가 열려 있음 - 직접 [저장]하거나 [취소]해 주세요)" : "") }
    }
    NoRect(r) => (r.cx == 0 && r.cy == 0)   ; 위치를 못 읽은 요소 (SafeClick이 안내 없이 거부함 -> 누르지 않음)
    Tip("🗂️ [F3] 처리결과 '" target "'로 바꾸는 중...", 0)
    s := UIAHelper.ScanResultField(hwnd)
    if (!s.ok)
        return Skip("화면 읽기 실패", "처리결과 칸을 읽지 못해")
    if (s.recModal)
        return RecSkip("시작")
    if (s.ambiguous != "")
        return Skip("처리결과 칸이 여럿(" s.ambiguous ")", "상담 화면에 처리결과 칸이 여럿 보여 (다른 고객 화면이 열려 있는지 확인)")
    ; [이미 기타_기타] 저장된 값(보기 화면 줄)만 봄 - 편집 모드의 콤보 값은 저장 전일 수 있어 아래에서 [저장]까지 함 (사용자 선택)
    if (!s.combo && s.row && s.rowValue == target) {
        Log("F3   처리결과 이미 '" target "' -> 건너뜀")
        return { stop: false, note: "처리결과 이미 " target, warn: "" }
    }
    fromVal := s.combo ? s.combo.value : s.rowValue

    ; 1) 편집 모드가 아니면 연필 -> 편집 칸 콤보가 보일 때까지 (개발 PC 실측 0.3초, 최대 3초)
    if (!s.combo) {
        if (!s.pencil || NoRect(s.pencil))
            return Skip("처리결과 칸 못 찾음", "상담 화면에서 처리결과 칸을 찾지 못해 ('고객상담' 탭인지 확인)")
        BgStopNote := "처리결과는 아직 바꾸지 않았습니다 (연필 누르기 전)"
        if !SafeClick(s.pencil.cx, s.pencil.cy, 50, 60, s.pencil)
            return { stop: true, note: "처리결과 연필 누르지 못함", warn: "" }
        editOpened := true
        if !WaitUntil(() => ((s := UIAHelper.ScanResultField(hwnd)).combo || s.recModal || s.ambiguous != ""), 3000, 50)
            return Skip("편집 칸 안 열림", "연필을 눌렀지만 편집 칸이 열리지 않아")
        if (s.recModal)
            return RecSkip("연필 뒤")
        if (s.ambiguous != "")
            return Skip("처리결과 칸이 여럿(" s.ambiguous ")", "상담 화면에 처리결과 칸이 여럿 보여 (편집 모드가 열려 있으면 직접 [취소]해 주세요)")
    }

    ; 2) 콤보 -> 목록 안 '기타_기타' -> 값 확인 (편집 모드에서 이미 '기타_기타'가 골라져 있으면 고르기 생략하고 [저장]만 - 사용자 선택)
    ;  - 항목은 부모가 '처리결과' 목록이고 콤보가 펼쳐진 것만 (처음 열 때 위치가 화면 밖으로 잡혀도 그 항목에 바로 누름 - 구독여부 6.2.0과 같은 방식)
    editNote := " (편집 모드가 열려 있으면 직접 고르고 [저장]하거나 [취소]해 주세요)"
    if (s.combo.value != target) {
        if NoRect(s.combo)
            return Skip("콤보 위치 못 읽음", "처리결과 편집 칸의 위치를 읽지 못해" editNote)
        BgStopNote := "처리결과 편집 모드가 열려 있습니다 (값은 아직 안 바꿈 - 직접 바꾸고 [저장]하거나 [취소]해 주세요)"
        if !SafeClick(s.combo.cx, s.combo.cy, 50, 60, s.combo)
            return { stop: true, note: "처리결과 콤보 누르지 못함", warn: "" }
        PickOpt() {   ; 반환: 고를 항목 / "REC" = 추천 창이 보임 / 0 = 아직 (위치를 못 읽은 항목은 다음 스캔을 기다림)
            s := UIAHelper.ScanResultField(hwnd, target, true)
            if (s.recModal)
                return "REC"
            return (s.opt && !NoRect(s.opt) && s.combo && s.combo.expanded == 1) ? s.opt : 0
        }
        if !(opt := WaitUntil(PickOpt, 3000, 50))   ; 못 받으면 s = 마지막 스캔 (항목이 여럿이었는지 구분 - 4차 점검 지적)
            return (s.optCount > 1)
                ? Skip("'" target "' 항목 " s.optCount "개(여럿 - 고르지 않음)", "목록에 '" target "' 항목이 여럿 보여" editNote)
                : Skip("'" target "' 항목 못 찾음", "목록에서 '" target "' 항목을 찾지 못해" editNote)
        if !IsObject(opt)
            return RecSkip("목록 연 뒤")
        if !SafeClick(opt.cx, opt.cy, 50, 60, opt)
            return { stop: true, note: "처리결과 '" target "' 누르지 못함", warn: "" }
        if !WaitUntil(() => (((s := UIAHelper.ScanResultField(hwnd)).combo && s.combo.value == target) || s.recModal), 1500, 50)   ; 개발 PC 실측 0.26초
            return Skip("값이 안 바뀜", "'" target "'를 눌렀지만 값이 바뀐 것을 확인하지 못해" editNote)
        if (s.recModal)
            return RecSkip("값 확인 뒤")
    }

    ; 3) [저장] - 누르기 전 확인 (바로 앞 스캔 기준): 추천 창 없음 / 값 '기타_기타' / 화면 안 나란한 [취소]·[저장] 짝이 정확히 1개 / [저장] 사용 가능(판정 불가는 그대로)
    if (s.recModal)
        return RecSkip("저장 전")
    if (s.pairs != 1 || !s.save || s.save.enabled == 0 || NoRect(s.save)) {
        why := (s.pairs == 0) ? "편집 아래 [저장] 못 찾음" : (s.pairs > 1) ? "편집 아래 [취소]·[저장] 짝이 " s.pairs "개" : "[저장] 사용 불가"
        Log("F3   처리결과 저장 못 함 -> 발송업무 계속: " why)
        return { stop: false, note: "처리결과 저장 못 함(" why ")"
            , warn: "`n⚠️ 편집 아래 [저장]을 정할 수 없어 처리결과를 '" target "'로 골라만 두고 저장하지 않았습니다. [저장]을 직접 눌러 주세요." }
    }
    BgStopNote := "처리결과는 '" target "'로 골라 두었고 [저장]은 누르지 못했습니다 - 화면에서 [저장]을 직접 눌러 주세요"
    saveTick := A_TickCount
    if !SafeClick(s.save.cx, s.save.cy, 50, 60, s.save)
        return { stop: true, note: "처리결과 [저장] 누르지 못함", warn: "" }
    BgStopNote := ""

    ; 4) 저장 확인: 편집 칸이 닫히고 보기 화면 줄 값이 '기타_기타' (최대 5초, 확인되는 즉시) - 안 되면 다시 누르지 않음 (사용자 선택: 안내만 하고 계속)
    if WaitUntil(() => ((s := UIAHelper.ScanResultField(hwnd)).ok && !s.combo && s.row && s.rowValue == target), 5000, 100) {
        Log("F3   처리결과 '" fromVal "' -> '" target "' 저장 확인 (저장 클릭 뒤 " (A_TickCount - saveTick) "ms / 전체 " (A_TickCount - t0) "ms)")
        return { stop: false, note: "처리결과 " target " 저장", warn: "" }
    }
    Log("F3   처리결과 [저장] 누름 -> 저장 확인 안 됨 (편집 칸 " (s.combo ? "남아 있음" : "닫힘") " / 보기 화면 값 '" s.rowValue "') -> 다시 누르지 않고 발송업무 계속")
    return { stop: false, note: "처리결과 저장 확인 안 됨", warn: "`n⚠️ 처리결과 [저장]을 눌렀지만 저장이 확인되지 않았습니다. 화면에서 처리결과를 확인해 주세요." }
}

; pressSend: 입력 뒤 '보내기'까지 누름 (팝업 [F3]·[F4]) - 발송이 확인될 때만 변수삭제, 아니면 안내만 하고 변수는 그대로
ExecuteStep4_SendMessage(includePaymentChange := false, resetVars := false, pressSend := false) {
    global SendTitleText, SendContentText, IsMacroRunning
    global Step4ClipBakText, Step4ClipBakAll, AiClickTick, RecShownTick, BgStopNote
    global SendMsgProblem   ; 발송문구에 옵션 줄·코드 섞임 (검토 지적 #16·#17 - 읽기만)

    ; [중복 실행 방지] 다른 매크로 진행 중 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    Configs.Send.Load()   ; 설정 구역 변경 시에만 재파싱 (미변경 시 0ms)
    ; [발송문구 섞임 -> 입력 전 멈춤] 검토 지적 #16·#17 (2026-10-22) - 팝업 [F1]~[F4] 모두
    ;  - [발송문구]에 [옵션] 줄('팝업투명도 = …')이나 스크립트 코드 줄이 섞여 있으면 그 줄이 고객 문자 '내용'에 들어가고
    ;    [F3]·[F4]는 '보내기'까지 누름 (F3PressSend는 제목 일치·내용 칸이 비어 있지 않은지만 봐서 막지 못함) -> 크롬 창을 건드리기 전에 안내하고 멈춤
    ;  - 정리: 바로 아래 '상담 창을 찾을 수 없음' 중단처럼 실행 표시(BeginMacro) 전이라 EndMacro·클립보드 복원할 것 없음 -> 로그 + 안내 툴팁만
    ;  - 자세한 줄 위치는 설정 경고 확인창(ConfigNotice - 파일이 바뀐 뒤 처음 읽을 때 1번)과 실행 로그 'CFG  … [발송문구]' 줄
    ;  - 설정 파일을 고쳐 저장하면 위 Load가 다시 읽어 풀림
    if (SendMsgProblem != "") {
        Log("F3   발송문구 설정에 " SendMsgProblem " 섞임 -> 제목·내용 입력 전 중단 (크롬 창 건드리기 전)")
        Tip("⚠️ HK_설정.txt [발송문구]에 " SendMsgProblem "이(가) 섞여 있어 F3를 멈췄습니다. (고객 문자에 들어가지 않도록 - 입력·보내기 안 함)"
            . "`n설정 파일의 [발송문구] 구역 끝을 확인해 고친 뒤 저장하고 F3를 다시 눌러 주세요.", 6000)
        return
    }
    finalContentText := BuildSendContentText(includePaymentChange)

    ; [🚨 치명적 결함 방어] 세일즈포스 전담 상담 창 필수 활성화 (타 문서 데이터 파괴 방지)
    targetHwnd := GetTargetChromeHwnd()
    wasMin := false
    try wasMin := (targetHwnd && WinGetMinMax("ahk_id " targetHwnd) == -1)
    if (!targetHwnd || !ActivateWin(targetHwnd)) {
        Tip("⚠️ 세일즈포스 상담 창을 찾을 수 없습니다. (Alt+Q로 먼저 고정해주세요)", 2500)
        return
    }
    ; [클릭 전 화면 환경 점검] 배율이 다른 다중 모니터 / 웹 화면 배율 지원 범위 밖이면 제목·내용 클릭 전에 중단 (실행 표시 전이라 정리할 상태 없음)
    ;  - 창을 앞으로 가져온 뒤 판정 (최소화에서 복원된 창도 실제로 놓인 모니터 기준)
    if ((envErr := CheckClickEnv(targetHwnd)) != "") {
        Tip("⚠️ [F3 중단] " envErr, 6000)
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
    ; [마우스 위치] 따로 기억·복귀하지 않음 (백그라운드 클릭 / 마우스로 대신 누를 때는 SafeClick이 그 클릭 뒤 바로 제자리로)
    clipBackedUp := false
    bodyWasEmpty := false   ; 내용 칸이 시작할 때 비어 있었는지 (그래야 '붙여넣기 확인됨'이 지우기 전 내용이 아닌 새 붙여넣기임을 보장)
    runResult    := ""      ; 완료·중단 결과 (개선사항 5번 ② - 멈추는 곳마다 채우고 finally의 EndMacro로 넘김 / '보내기' 결과 sent·skip·unconfirmed 반영)
    resNote      := ""      ; [6.3.0] 처리결과 단계 결과 (실행 결과 줄에 ' / …'로 덧붙임 - F3ResultToGita)
    resWarn      := ""      ; [6.3.0] 처리결과를 못 바꿨거나 저장 확인이 안 됐을 때 마지막 안내에 덧붙일 경고

    try {
        ; [하이브리드 듀얼 백업: 텍스트 + 바이너리 무손실 동시 기억] (try 안에서 수행 -> 예외 시에도 finally에서 플래그 해제)
        Step4ClipBakText := A_Clipboard
        Step4ClipBakAll  := ClipboardAll()
        clipBackedUp := true        ; 백업 성공 시에만 finally에서 복원 (백업 실패 시 빈 값으로 클립보드를 지우지 않음)
        ReleaseModifiers(15)        ; 물리적 보조키 간섭 해제 대기

        ; [6.3.0 처리결과 '기타_기타' + 저장] 발송업무 전에 (팝업 [F1]~[F4] 모두 - 2026-10-23 사용자 요청, 자세한 것은 F3ResultToGita)
        ;  - 저장 전에 막히거나 저장 확인이 안 되면 경고만 남기고 발송업무는 계속 / 누르기 거부(다른 창이 앞 등)면 F3도 멈춤
        ;  - 경고(resWarn)는 발송업무가 끝까지 가서 마지막 안내가 뜰 때만 보임 - 발송업무 단계에서 멈추면 로그·실행 결과에만 (사용자 선택 2026-10-23: 지금처럼)
        resStep := F3ResultToGita(targetHwnd)
        resNote := resStep.stop ? "" : resStep.note   ; 멈춤이면 사유는 runResult에만 (실행 결과 줄에 두 번 들어가지 않도록 - 검토 지적 2026-10-23)
        resWarn := resStep.warn
        if (resStep.stop) {
            runResult := "중단 - " resStep.note
            return
        }
        BgStopNote := ""   ; 처리결과 단계의 '어디까지 했는지' 메모는 여기서 끝 (발송업무 단계의 멈춤 안내에 섞이지 않도록)

        Tip("🚀 [F3] 제목 & 내용 입력칸 UIA 탐색 중...", 0)

        rect := GetWinRect(targetHwnd)
        startY := rect[2] + 200
        ; '발송업무' 탭만: 상단 고정 머리글(업무 PC 실측 창 기준 y 129~179) 아래면 인정 (편집 모드로 페이지가 올라가 탭 cy가 창 기준 191인 실측 대응)
        tabMinY := rect[2] + Round(185 * UIAHelper.ScaleOf(targetHwnd))

        titleBoxX := 0
        titleBoxY := 0
        bodyBoxX  := 0
        bodyBoxY  := 0

        ; [추천 창 가림 확인] '상담 결과 추천' 창(화면 전체 대화상자)이 떠 있으면 탭·제목·내용 클릭이 모두 추천 창에 들어감 -> 누르지 않고 중단
        RecModalStop(stage) {
            runResult := "중단 - 추천 창이 떠 있음(" stage " 전)"   ; 바깥 함수의 runResult (실행 결과 - 개선사항 5번 ②)
            Tip("⚠️ 상담 결과 추천 창이 떠 있어 " stage " 전에 F3를 멈췄습니다.`n추천 창을 먼저 처리(저장/닫기)한 뒤 F3를 다시 눌러 주세요.", 4000)
            return true
        }

        ; 순수 UIA: '발송업무' 탭 내부 [편집] "제목" (slds-input) & [편집] "내용" (slds-textarea) 직접 스캔
        sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)
        if (sendUIA.recModal && RecModalStop("발송업무 입력"))
            return

        ; [화면 밖 발송업무 끌어오기] (2026-10-22 사용자 요청 - 보통 페이지를 아래로 내린 채 F3를 눌러 '발송업무' 탭·칸이 화면 위로 밀려나 있음)
        ;  - 제목·내용 칸이 둘 다 보이지 않으면 크롬에 '보이도록 스크롤'을 요청(UIAHelper.ScrollSendIntoView)한 뒤 다시 확인
        ;    (최대 3초 - 보이는 즉시 진행 / 클릭·키 입력 없음 / 이미 보이는 것은 크롬이 움직이지 않음)
        ;  - 탭이 선택 안 된 상태면 탭만 보이게 함 -> 아래 기존 단계가 탭을 누름 -> 그 뒤에도 칸이 화면 밖(대개 '내용' 칸이 아래로 잘림)이면 한 번 더
        ;  - 요청을 지원하지 않거나 대상을 못 찾으면 기존처럼 진행 (칸을 못 찾으면 안내 후 중단)
        ScrollToSend() {
            scrollWhat := UIAHelper.ScrollSendIntoView(targetHwnd, startY, tabMinY)
            if (scrollWhat == "")
                return 0
            Log("F3   발송업무 " scrollWhat "이 화면 밖 -> 보이도록 스크롤 요청")
            scrollScan := 0
            WaitUntil(() => ((scrollScan := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit && scrollScan.bodyEdit)
                || (scrollWhat == "탭" && scrollScan.sendTab) || scrollScan.recModal, 3000, 50)
            return scrollScan
        }
        ;  - 탭은 보이는데 칸이 하나도 안 보이면(탭 선택 안 됨 - 예전부터 되던 경우) 끌어오지 않고 바로 아래 단계가 탭을 누름 (화면 읽기 1회 절약)
        tabOnly := (sendUIA.sendTab && !sendUIA.titleEdit && !sendUIA.bodyEdit)
        if (!(sendUIA.titleEdit && sendUIA.bodyEdit) && !tabOnly && (scrolled := ScrollToSend()))
            sendUIA := scrolled
        if (sendUIA.recModal && RecModalStop("발송업무 입력"))   ; 스크롤 뒤 확인하는 동안 추천 창이 뜸
            return

        ; 만약 '발송업무' 탭이 아직 열려있지 않아 '제목' 입력칸이 안 보이면 UIA로 '발송업무' 탭을 먼저 자동 클릭 후
        ; '제목' 입력칸이 나타날 때까지 최대 3초 폴링 (탭 내용 지연 렌더링 대응, 보이는 즉시 진행)
        ;  - '제목' 칸만 보여도 기다림을 끝냄: 탭을 화면 가운데로 끌어온 뒤 누르면 '내용' 칸이 화면 아래로 잘릴 수 있어
        ;    둘 다 기다리면 3초를 다 채움 -> 아래 [한 번 더 끌어오기]가 '내용' 칸을 보이게 하거나 그려질 때까지 기다림
        ;  - [재시도 1회] 그래도 안 보이고 '발송업무' 탭이 '선택 안 됨(0)'으로 확실할 때만 한 번 더 누름
        ;    (탭 선택은 다시 눌러도 결과가 같은 동작 / 선택 상태를 읽을 수 없으면 누르지 않음)
        tabClicked := false
        if (!sendUIA.titleEdit && sendUIA.sendTab) {
            FocusSettle()
            tabClicked := SafeClick(sendUIA.sendTab.cx, sendUIA.sendTab.cy, 50, 60, sendUIA.sendTab)
            if (!WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit, 3000, 100) && IsMacroRunning) {   ; '제목' 칸이 보일 때
                sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, true, tabMinY)
                if (!sendUIA.recModal && !sendUIA.titleEdit && sendUIA.sendTab && sendUIA.sendTab.selected == 0) {
                    Log("RETRY 발송업무 탭 재클릭 (선택 안 됨 확인)")
                    if SafeClick(sendUIA.sendTab.cx, sendUIA.sendTab.cy, 50, 60, sendUIA.sendTab)
                        WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit, 3000, 100)
                }
            }
        }
        ; [한 번 더 끌어오기] 탭을 누른 뒤에도 제목·내용 칸이 둘 다 보이지 않으면 (탭 패널이 생긴 뒤라 이번에는 칸 자체를 보이게 함)
        ;  - '내용' 칸이 아직 그려지지 않았으면 패널을 대상으로 요청하고(보이면 움직이지 않음) 최대 3초 기다림 (기존 '둘 다 보일 때까지 3초'와 같은 한도)
        ;  - 스크롤 요청을 못 했으면(지원 안 함 등) '제목' 칸이 보일 때만 기존처럼 둘 다 보일 때까지 최대 3초 기다림
        if (tabClicked && IsMacroRunning && !sendUIA.recModal && !(sendUIA.titleEdit && sendUIA.bodyEdit)) {
            if (scrolled := ScrollToSend())
                sendUIA := scrolled
            else if (sendUIA.titleEdit)
                WaitUntil(() => (sendUIA := UIAHelper.ScanSendMessageTab(targetHwnd, startY, false, tabMinY)).titleEdit && sendUIA.bodyEdit, 3000, 100)
        }
        if (sendUIA.recModal && RecModalStop("제목 입력"))   ; 탭을 누른 뒤 대기하는 동안 추천 창이 뜸
            return

        ; '제목' 입력칸은 UIA 좌표 필수 (추정 좌표로 클릭 후 ^a{Backspace}를 보내 다른 칸을 지우는 사고 방지)
        ;  - 칸 왼쪽 끝 +120 / 내용 칸 위쪽 +45 는 칸 크기의 절반을 넘지 않게 (크롬 축소·낮은 창에서 칸 밖 클릭 방지)
        ;    (업무 PC처럼 제목 칸 너비 240px·내용 칸 높이 90px 이상이면 기존 +120 / +45 그대로)
        if (sendUIA.titleEdit) {
            titleBoxX := sendUIA.titleEdit.x + Min(120, sendUIA.titleEdit.w // 2)
            titleBoxY := sendUIA.titleEdit.cy
        }
        if (sendUIA.bodyEdit) {
            bodyBoxX := sendUIA.bodyEdit.x + Min(120, sendUIA.bodyEdit.w // 2)
            bodyBoxY := sendUIA.bodyEdit.y + Min(45, sendUIA.bodyEdit.h // 2)
        }

        ; [절대 방어 안전장치 1] 상단 바 영역(주소표시줄/탭) 좌표가 잡힌 경우 즉시 차단
        if (titleBoxY < startY) {
            titleBoxX := 0
            titleBoxY := 0
        }

        ; [안전장치 2] 미발견 시 즉시 중단
        if (titleBoxX == 0 && titleBoxY == 0) {
            runResult := "중단 - '제목' 칸 못 찾음"
            Tip("⚠️ '제목' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
            ; 못 찾음 후보 기록 (개선사항 7번 ① 2026-10-22 사용자 요청: 추천대로, 로그만) - 이름에 '제목'·'내용'이 든 편집칸 (값은 읽지 않음)
            UIAHelper.LogNearMiss(targetHwnd, "F3 제목·내용 칸", [50004], ["제목", "내용"])
            return
        }
        ; [안전장치 3] '내용' 입력칸도 제목을 넣기 전에 확인 ('반쯤 된' 화면을 남기지 않음 / 기존 Tab 대체 경로는 다른 칸을 지울 수 있어 제거)
        if !(bodyBoxX != 0 && bodyBoxY >= startY) {
            runResult := "중단 - '내용' 칸 못 찾음"
            Tip("⚠️ '내용' 입력칸을 찾지 못했습니다. 발송업무 화면인지 확인해주세요.", 3000)
            UIAHelper.LogNearMiss(targetHwnd, "F3 제목·내용 칸", [50004], ["제목", "내용"])   ; 못 찾음 후보 기록 (개선사항 7번 ①, 로그만)
            return
        }
        ; [안전장치 4] 열린 '검색 도구' 서랍(화면 아래 고정, 실측 840x480)이 제목·내용 클릭 지점을 덮으면 누르지 않음
        ;  (F2가 중단·최소화 생략으로 서랍을 열어 둔 채 F3를 누른 경우 - 서랍 위를 눌러 '완료'로 끝나는 것 방지 / 마지막 탭 스캔 기준, 추가 스캔 없음)
        InDrawer(x, y) => (sendUIA.drawerRc && x >= sendUIA.drawerRc.x && x <= sendUIA.drawerRc.x + sendUIA.drawerRc.w
                                            && y >= sendUIA.drawerRc.y && y <= sendUIA.drawerRc.y + sendUIA.drawerRc.h)
        if (InDrawer(titleBoxX, titleBoxY) || InDrawer(bodyBoxX, bodyBoxY)) {
            runResult := "중단 - 검색 도구 서랍이 제목·내용 칸을 가림"
            Tip("⚠️ 검색 도구 서랍이 발송업무 '제목'·'내용' 칸을 가리고 있어 F3를 멈췄습니다.`n서랍을 최소화한 뒤 F3를 다시 눌러 주세요.", 4000)
            return
        }

        bodyWasEmpty := (sendUIA.bodyEdit && sendUIA.bodyEdit.HasOwnProp("hasText") && !sendUIA.bodyEdit.hasText)

        ; ---------------------------------------------------------
        ; [1단계] 제목 입력칸 자동 클릭 및 제목 텍스트 입력
        ; ---------------------------------------------------------
        FocusSettle()
        if !SafeClick(titleBoxX, titleBoxY, 50, 50, sendUIA.titleEdit)   ; 클릭이 거부되면(중지 등) 뒤따르는 ^a{Backspace} 입력도 보내지 않음
            return
        ; [포커스 확인] 클릭이 유실돼 커서가 다른 편집칸(대개 이력셋을 막 붙인 '처리내용')에 남아 있으면 ^a{Backspace}로 그 칸을 지우게 됨 -> 중단
        ;  (이름·종류만 읽음 / '제목'이거나 편집칸이 아니거나 판정 불가면 그대로 진행)
        if !WaitUntil(() => !FocusIsOtherEdit("제목"), 1000, 50, 2) {
            runResult := "중단 - '제목' 칸 커서 확인 안 됨"
            Tip("⚠️ '제목' 칸에 커서가 들어간 것을 확인하지 못해 중단했습니다.", 3500)
            return
        }

        Send("^a{Backspace}")
        Sleep(50)
        SendText(SendTitleText) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
        titleTick := A_TickCount

        ; ---------------------------------------------------------
        ; [2단계] 내용 입력칸 포커스 진입 (UIA '내용' slds-textarea 직접 클릭) & 내용 전문 입력
        ;  - 내용 문구는 클릭 전에 클립보드에 먼저 넣어 두어, 클립보드 안착 대기(80ms)를 클릭·지우기 시간과 겹침
        ;    (클릭·^a{Backspace}는 클립보드를 읽지 않음 / ^v까지 최소 80ms는 그대로 보장)
        ;  - 제목 입력 뒤 내용 칸 클릭까지 최소 50ms (기존 고정 100ms - 클립보드 넣는 시간과 겹침)
        ; ---------------------------------------------------------
        A_Clipboard := ""
        A_Clipboard := finalContentText
        ClipWait(1.0)
        clipTick := A_TickCount
        Sleep(Max(0, 50 - (A_TickCount - titleTick)))

        ; F2 직후 바로 F3를 눌러 F3 도중 추천 창('AI 추천' 결과, 약 6.7초)이 뜰 수 있는 때에만 확인 (스캔 1회 0.1~0.3초)
        ;  - 그때 = F2의 'AI 추천' 클릭 뒤 15초 안이고, 그 뒤 추천 메뉴가 아직 안 뜸 (그 밖에는 추천 창이 이미 처리됐거나 뜨지 않는 상황)
        ;  - 시작할 때 이미 떠 있는 추천 창은 위 첫 스캔이 따로 막음
        recPending := (AiClickTick && (A_TickCount - AiClickTick) < 15000 && RecShownTick < AiClickTick)
        if (recPending && UIAHelper.IsRecommendModalOpen(targetHwnd) == 1) {
            runResult := "중단 - 추천 창이 뜸('내용' 입력 전, 제목만 입력됨)"
            Tip("⚠️ 상담 결과 추천 창이 떠서 '내용' 입력 전에 F3를 멈췄습니다. (제목은 입력됨)`n추천 창을 먼저 처리한 뒤 F3를 다시 눌러 주세요.", 4000)
            return
        }
        if !SafeClick(bodyBoxX, bodyBoxY, 50, 50, sendUIA.bodyEdit)
            return
        ; [포커스 확인] 커서가 '제목' 칸에 남아 있으면 ^a{Backspace}가 방금 넣은 제목을 지우고 본문이 제목칸에 붙음 -> 중단
        if !WaitUntil(() => !FocusIsOtherEdit("내용"), 1000, 50, 2) {
            runResult := "중단 - '내용' 칸 커서 확인 안 됨(제목만 입력됨)"
            Tip("⚠️ '내용' 칸에 커서가 들어간 것을 확인하지 못해 중단했습니다. (제목은 입력됨)", 3500)
            return
        }

        Send("^a{Backspace}")
        Sleep(60)

        Sleep(Max(0, 80 - (A_TickCount - clipTick)))  ; 클립보드 시스템 체인 안착 대기 (주입 후 최소 80ms)
        ; 붙여넣기 + 반영 확인 (내용칸 값에 본문 첫 줄이 들어간 것을 확인한 다음 finally에서 복원 / 기존 고정 100ms는 최소 대기로 유지)
        pasteRes := PasteAndConfirm(finalContentText, 100, false)   ; 칸을 방금 비웠으므로 붙여넣기 전 값 읽기 생략 (기존과 같은 판정)
        okDone := (pasteRes != 0)   ; 확인 안 됨(0)이면 완료 표시와 변수삭제를 하지 않음 (확인할 수 없는 칸(-1)은 기존처럼 완료)

        ; ---------------------------------------------------------
        ; [3단계] '보내기' 단추 (팝업 [F3]·[F4]만 - 2026-10-22 사용자 요청)
        ;  - 실제로 고객에게 보내는 되돌릴 수 없는 동작이라 누르기 전 확인을 모두 통과할 때만, 한 번만 누름 (F3PressSend)
        ;  - 클립보드는 기존처럼 finally에서 복원 (보내기 확인까지 1~2초 늦어짐 - 내용 붙여넣기는 위에서 확인 끝남)
        ; ---------------------------------------------------------
        if (pressSend && okDone && IsMacroRunning)
            sendRes := F3PressSend(targetHwnd, startY, tabMinY, pasteRes)

        ; [실행 결과] (개선사항 5번 ②) 입력까지 끝났으면 '완료', 보내기·붙여넣기 확인에서 못 한 일은 괄호로
        ;  - 붙여넣기 확인 안 됨(0): 아래에서 완료 표시·보내기·변수삭제를 하지 않고 안내만
        ;  - 보내기([F3]·[F4]): sent = 발송 확인(+ 변수삭제는 이 함수 끝에서) / skip = 확인 조건이 안 맞아 안 누름 / unconfirmed = 눌렀지만 칸 비워짐 확인 안 됨
        ;    / stopped = 클릭 실패·중지 (대개 비상 중지로 새로고침되어 이 줄은 기록되지 않음)
        ;  - [보내기 안 누름 = 중단] 검토 지적 #24 (2026-10-22): 팝업 [F3]·[F4](pressSend)에서 '보내기'를 누르지 않고 끝난 경우
        ;    (skip / 내용 붙여넣기 확인 안 됨)는 사용자가 고른 보내기·변수삭제를 하지 못해 남은 일을 직접 해야 함 -> '중단 - …'
        ;    (메모장에서 '중단'으로 검색할 때 함께 보이도록 / skip의 자세한 이유는 바로 앞 'F3   보내기 안 누름: …' 줄)
        ;    - 안내 툴팁·변수 처리(변수삭제 안 함)는 그대로 - 로그의 결과 분류만 바뀜
        ;    팝업 [F1]·[F2](보내기를 하지 않는 항목)의 붙여넣기 확인 안 됨, 눌렀지만 발송 확인 안 됨(unconfirmed)은 예전처럼 '완료(…)'
        if (pasteRes == 0)
            runResult := pressSend ? "중단 - 내용 붙여넣기 확인 안 됨(보내기 안 누름)" : "완료(내용 붙여넣기 확인 안 됨)"
        else if (!pressSend)
            runResult := "완료" (resetVars ? "(변수삭제)" : "")
        else if (!IsSet(sendRes))
            runResult := "중단 - 보내기 전에 멈춤"
        else
            runResult := (sendRes.state == "sent") ? "완료(보내기 발송 확인" (resetVars ? " + 변수삭제" : "") ")"
                       : (sendRes.state == "skip") ? "중단 - 보내기 안 누름(확인 조건 불충족)"
                       : (sendRes.state == "unconfirmed") ? "완료(보내기 누름 - 발송 확인 안 됨)"
                       : "중단 - 보내기 단계에서 멈춤"
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 이전 클립보드 무손실 복원 (마우스는 백그라운드 클릭이라 복귀 없음)
        ; ---------------------------------------------------------
        EndMacro(runResult . ((runResult != "" && resNote != "") ? " / " resNote : ""))   ; [6.3.0] 처리결과 단계 결과를 덧붙임
        ; 브라우저의 클립보드 핸들 닫힘 및 렌더링 안정화 대기 150ms -> 붙여넣기가 끝난 것이 확실하면 생략
        ;  - 0 = 확인 안 됨(이미 0.7초 여유를 둠) / 1 + 내용 칸이 처음에 비어 있었음 = 새 붙여넣기가 들어간 것이 확실 -> 바로 복원
        ;  - 1인데 내용 칸에 처음부터 글이 있었음(다시 실행 등) = 지우기 전 내용을 본 것일 수 있음 / -1 / 붙여넣기 전에 끝남 -> 기존처럼 150ms
        if !(IsSet(pasteRes) && (pasteRes == 0 || (pasteRes == 1 && bodyWasEmpty)))
            Sleep(150)
        if (clipBackedUp)
            clipRestored := RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText) ; [이전 클립보드 무손실 다중 복원] 끝내 못 되돌리면 안내
        Step4ClipBakAll := "", Step4ClipBakText := ""          ; 1회성 백업 소각 (Esc 시 과거 백업 오복원 방지)
    }

    ; 클립보드 복원 실패 안내가 완료(또는 확인 안 됨) 문구에 덮여 사라지지 않도록 함께 표시
    clipWarn := (IsSet(clipRestored) && !clipRestored) ? "`n⚠️ 원래 클립보드를 되돌리지 못했습니다. 다음 붙여넣기 내용을 확인해주세요." : ""
    clipWarn .= resWarn   ; [6.3.0] 처리결과를 못 바꿨거나 저장 확인이 안 됐으면 마지막 안내에 함께 (아래 마지막 안내 툴팁들이 모두 clipWarn을 붙임 - 앞에서 멈춘 경로는 해당 없음)
    if (IsSet(pasteRes) && pasteRes == 0) {
        Tip("⚠️ 발송 내용이 붙은 것을 확인하지 못했습니다. 내용칸을 확인해주세요."
            . (pressSend ? "`n('보내기'는 누르지 않았고 변수삭제도 하지 않았습니다)" : resetVars ? "`n(변수삭제는 하지 않았습니다)" : "") clipWarn, 3500)
        return
    }
    if (IsSet(okDone) && okDone) {
        if (pressSend) {
            ; 보내기 단계: 클릭을 못 해 멈췄으면(안내창은 SafeClick이 띄움) 또는 그 전에 중지됐으면 그대로 끝 / 안 눌렀거나 발송 확인이 안 되면 안내만 (변수 그대로)
            if (!IsSet(sendRes) || sendRes.state == "stopped")
                return
            if (sendRes.state != "sent") {
                Tip(sendRes.msg clipWarn, 6000)
                return
            }
            if (resetVars)
                ResetSessionVariables()
            Tip("🎉 [F3 완료] 제목 & 내용 입력 + 📨 보내기" (resetVars ? " + 🧹 변수삭제" : "") " 완료!" clipWarn, clipWarn != "" ? 3000 : 2000)
        } else if (resetVars) {
            ResetSessionVariables()
            Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 + 🧹 변수삭제 완료!" clipWarn, clipWarn != "" ? 3000 : 2000)
        } else {
            Tip("🎉 [F3 완료] 제목 & 내용 자동 입력 완료!" clipWarn, clipWarn != "" ? 3000 : 1500)
        }
    }
}

; ==========================================================
; [F3 보내기] 제목·내용 입력이 끝난 '발송업무' 탭의 '보내기' 단추를 누르고, 제목·내용 칸이 비워지는 것으로 발송을 확인
;  (2026-10-22 사용자 요청 - 발송 문구 팝업 [F3]·[F4]만)
;  - 단추: '발송업무' 탭 패널 안 [단추] "보내기" (slds-button slds-button_brand, 사용자 PC 실측 71x33 - 부모가 '발송업무' 패널)
;  - 실제로 고객에게 보내는 되돌릴 수 없는 동작이라 누르기 전에 아래를 모두 확인하고, 하나라도 아니면 누르지 않고 안내만 함:
;    · 내용 붙여넣기가 확인됨 (PasteAndConfirm 1 - 확인할 수 없는 칸(-1)이면 누르지 않음)
;    · 다시 읽은 '제목' 칸 값이 발송 제목(설정 [발송문구])과 같고, '내용' 칸에 글이 있음
;    · 상담 결과 추천 창이 떠 있지 않음 (떠 있으면 클릭이 그 창에 들어갈 수 있음)
;    · 패널 안 '보내기' 단추가 정확히 1개이고 사용 가능 (그려지는 중·사용 불가면 1초까지 기다림)
;  - 성공 확인: 누른 뒤 제목·내용 칸이 둘 다 비워질 때까지 최대 6초 (사용자 확인 2026-10-22: 보내면 두 칸이 비워짐 / 비워지는 즉시 진행)
;  - 한 번만 누름: 확인이 안 돼도 다시 누르지 않음 (두 번 발송 방지) -> 화면을 확인하라는 안내만
;  - 클릭을 못 하면 SafeClick이 멈춤 안내창을 띄움 (BgStopNote: 제목·내용 입력은 끝났다는 것 + 보내기가 됐는지 확인 후 직접)
;  - 반환: { state, msg }  state = "sent" 발송 확인 / "skip" 누르지 않음 / "unconfirmed" 눌렀지만 확인 안 됨 / "stopped" 클릭 실패·중지로 멈춤
;          msg = 안내 문구 (skip·unconfirmed - 호출부가 표시, 변수삭제는 하지 않음)
; ==========================================================
F3PressSend(hwnd, startY, tabMinY, pasteRes) {
    global SendTitleText, BgStopNote
    Norm(s) => Trim(RegExReplace(s, "\s+", " "))
    keep := "`n(제목·내용은 입력돼 있습니다 / 변수삭제는 하지 않았습니다)"
    Skip(why, logWhy) {
        Log("F3   보내기 안 누름: " logWhy)
        return { state: "skip", msg: "⚠️ " why "`n확인한 뒤 '보내기'를 직접 눌러 주세요." keep }
    }
    if (pasteRes != 1)
        return Skip("내용이 들어간 것을 확인할 수 없어 '보내기'는 누르지 않았습니다.", "내용 붙여넣기 확인 불가(" pasteRes ")")
    if (Norm(SendTitleText) == "")
        return Skip("발송 제목(설정 [발송문구])이 비어 있어 '보내기'는 누르지 않았습니다.", "발송 제목 빈 값")

    ; 누르기 전 다시 읽기: 추천 창이 떴거나, 단추가 사용 가능해질 때까지 (최대 1초 - 평소 첫 확인에서 바로 통과)
    s := 0
    WaitUntil(() => (s := UIAHelper.ScanSendMessageTab(hwnd, startY, false, tabMinY, true)).recModal
                    || (s.sendBtn && s.sendBtn.enabled != 0), 1000, 100)
    if (!IsObject(s))
        return { state: "stopped", msg: "" }     ; 첫 확인 전에 중지됨 (Esc 등)
    if (s.recModal)
        return Skip("상담 결과 추천 창이 떠 있어 '보내기'는 누르지 않았습니다. 추천 창을 먼저 처리해 주세요.", "추천 창 열림")
    if (!s.titleEdit || !s.bodyEdit)
        return Skip("제목·내용 칸을 다시 확인하지 못해 '보내기'는 누르지 않았습니다.", "제목·내용 칸 다시 찾기 실패")
    if (Norm(s.titleEdit.text) !== Norm(SendTitleText))
        return Skip("'제목' 칸 값이 발송 제목과 달라 '보내기'는 누르지 않았습니다.", "제목 값 다름(" StrLen(s.titleEdit.text) "자)")
    if (!s.bodyEdit.hasText)
        return Skip("'내용' 칸이 비어 있어 '보내기'는 누르지 않았습니다.", "내용 칸 빈 값")
    if (!s.sendBtn) {
        ; 못 찾음 후보 기록 (개선사항 7번 ① 2026-10-22 사용자 요청: 추천대로, 로그만) - '발송업무' 패널 안에서 하나도 못 찾은 경우만 (여러 개는 '못 찾음'이 아님)
        ;  (안 누르는 결과·안내는 그대로 - 아래 Skip이 로그를 먼저 남기도록 후보 기록은 그 뒤에)
        res := Skip("'보내기' 단추를 " (s.sendBtnCount ? "여러 개(" s.sendBtnCount ") 찾아" : "찾지 못해") " 누르지 않았습니다.", "보내기 단추 " s.sendBtnCount "개")
        if (!s.sendBtnCount)
            UIAHelper.LogNearMiss(hwnd, "F3 보내기 단추", [50000], ["보내기"])
        return res
    }
    if (s.sendBtn.enabled == 0)
        return Skip("'보내기' 단추가 눌리지 않는 상태(사용 불가)라 누르지 않았습니다.", "보내기 단추 사용 불가")

    ; 누름 (한 번만) - 클릭을 못 하면 SafeClick이 아래 메모를 붙여 멈춤 안내
    BgStopNote := "제목·내용 입력은 끝났습니다. '보내기'가 눌렸는지(제목·내용 칸이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. (변수삭제는 하지 않았습니다)"
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    Log("F3   보내기 클릭 (창 기준 " (s.sendBtn.cx - wx) "," (s.sendBtn.cy - wy) " / 사용 가능 " s.sendBtn.enabled ")")
    Tip("📨 [F3] '보내기' 누르고 발송 확인 중...", 0)
    if !SafeClick(s.sendBtn.cx, s.sendBtn.cy, 50, 60, s.sendBtn)
        return { state: "stopped", msg: "" }

    ; 발송 확인: 제목·내용 칸이 둘 다 비워짐 (칸을 잠깐 못 찾는 다시 그리기 중에는 계속 기다림)
    t0 := A_TickCount, e := 0
    emptied := WaitUntil(() => ((e := UIAHelper.ScanSendMessageTab(hwnd, startY, false, tabMinY, true)).titleEdit && e.bodyEdit
                               && !e.titleEdit.hasText && !e.bodyEdit.hasText), 6000, 150)
    if (emptied) {
        Log("F3   보내기 뒤 제목·내용 칸 비워짐 확인 (" (A_TickCount - t0) "ms)")
        return { state: "sent", msg: "" }
    }
    Log("F3   보내기 뒤 " (A_TickCount - t0) "ms 안에 칸 비워짐 확인 안 됨 ("
        . (!IsObject(e) ? "확인 전 중지" : "제목 " (e.titleEdit ? (e.titleEdit.hasText ? "남음" : "빔") : "못 찾음")
        . " / 내용 " (e.bodyEdit ? (e.bodyEdit.hasText ? "남음" : "빔") : "못 찾음")) ")")
    return { state: "unconfirmed"
           , msg: "⚠️ '보내기'를 눌렀지만 제목·내용 칸이 비워지는 것을 확인하지 못했습니다.`n발송됐는지 화면을 확인해 주세요. (다시 누르지 않았습니다 / 변수삭제는 하지 않았습니다)" }
}

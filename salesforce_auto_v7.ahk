#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [구성] v7 (2026-10-24, 사용자 결정 2026-10-23) / 0.8.0 (사용자 2026-11-09 '하나로 합치기'): 업무 PC에는 이 파일 하나 (전체 복사 -> 붙여넣기 - 설정 파일·라이브러리 파일 없음)
;  - HK.ahk : 이 파일 - 단축키·F1~F4 흐름·팝업·HUD·설정 창·설정 기본값·화면별 스캔(FlowScan)·계약번호 규칙
;             + 화면 글·기록(툴팁·작업 시작/끝·전역 오류·실행 로그·오류 파일·멈춤 도우미 - [파트 0], 7.5.0 라이브러리에서 옮김)
;             + [라이브러리 구역] 거의 안 고치는 기반 (조건 대기·키/클립보드·붙여넣기 확인·창 도구·SafeClick·화면 읽기 엔진(UIAHelper)·설정 읽기 틀)
;             개발 PC 원본 salesforce_auto_v7.ahk -> 배포본 배포\HK.ahk (주석·빈 줄·들여쓰기를 뺀 것 - 0.8.0 정리 전 이름 배포\HK_v7.ahk) -> 업무 PC HK.ahk
;  - 0.7.0까지는 라이브러리가 따로 파일(원본 hk_lib_v7.ahk -> 업무 PC HK_lib.ahk, #Include로 불러옴)이었음 -> 0.8.0에서 그 #Include 줄 자리에 그대로 합침
;    (업무 PC에 남은 HK_lib.ahk는 0.8.0부터 읽지 않음 / 두 파일이라 있던 판 확인·HKLibVersion·HKLibWant는 뺌 - 아래 [라이브러리 구역] 머리)
;  - 0.6.0 (사용자 2026-11-06 '설정 창 하나로 · 파일은 딱 2개 · 이제 설정.txt는 없는 파일'): 설정 기본값은 이 파일 안(SettingsDefault·OptionSpecs),
;    고친 값은 설정 창(HUD 우클릭·물결 메뉴 [F9] - [파트 5-1])이 HK_config.ini에 저장 / HK_설정.txt는 어디서도 읽지 않음
;  ※ 코드는 개발 PC 원본에서만 고침 (Ctrl+F: "## [파트", 라이브러리 구역은 "## [라이브러리") / 업무 PC 오류 창의 줄 번호는 배포본 기준
;     (배포본_만들기.ps1 -Line N 으로 원본 줄을 찾음 - 0.7.0 이하 판의 HK_lib.ahk 오류 줄이면 그 판 라이브러리를 꺼내 -Line N -Lib -From)
;  ※ 판: ScriptVersion 하나 (시작 툴팁 '✅ HK v판 준비'·로그 시작 줄·로그 파일 이름·오류 파일에 찍힘)
;  ※ 단축키 (0.10.0 - 사용자 2026-11-10 '모든 단축키를 바꿀 수 있게'): 기능 키 13개·팝업 번호 키 1~12를 설정 창 '단축키' 탭에서 바꿈
;     -> 단축키 표 [파트 0-2] (KeyTbl·KeysPlan·KeysApply - Hotkey()로 등록) / 기본값이면 0.9.0 고정 단축키와 같게 등록됨
;  ※ 업무 PC: HK.ahk에 배포본을 붙여 넣어 저장한 뒤 F12 (메모장 저장: 파일 형식 '모든 파일', 인코딩 'UTF-8')
;  ※ HK_config.ini 는 실행 중 자동으로 만들어지는 설정·상태 저장 파일 (logs 폴더와 함께 이 스크립트 폴더에 만들어짐 - 0.5.0까지는 hud_config.ini)
;     - 설정 창에서 고친 값·HUD 자리·창 등록·상담 기억값(고객 이름·번호)이 함께 있음 -> 다른 사람에게 보내지 않음
;  ※ v6 정리 (v5 대비): 추정 좌표 보조 클릭 4곳 제거(찾지 못하면 안내 후 중단) / Ctrl+F6 자가 진단 제거
;     / 옛 Alt 단축키(Alt+` · Alt+1~4) 제거 (Alt+Q 창 등록은 유지) / 쓰지 않는 함수·옛 설정 형식 호환 코드 제거
;  ※ 0.6.0 전의 'HK_설정.txt [옵션] 구역' 안내(키 = 값 견본)는 뺌 - 같은 값을 설정 창 화면·동작 탭에서 고침 (키 목록·기본값·범위는 OptionSpecs)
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
; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: 마우스 좌표 기준·마우스 속도 설정을 뺌 - v7은 마우스를 쓰지 않고 찾아 둔 요소에 바로 누름)
SendMode("Event")            ; SendInput 실행 중 키보드 훅이 일시 해제되어 F1(도움말)/F5(새로고침)가 새어나가는 현상 원천 차단
SetKeyDelay(-1, -1)          ; Event 모드에서도 0ms 딜레이로 초고속 키 전송 유지
SetStoreCapsLockMode(false)  ; 키 전송 때 CapsLock을 껐다 켜지 않음 (기본값은 전송마다 토글 -> 표시등 깜빡임/복원 누락)
                             ;  - 글자 입력(SendText)은 유니코드 문자로 직접 보내 CapsLock 영향 없음
                             ;  - Ctrl+C/V/A, Enter, Tab 같은 단축키는 CapsLock과 무관
SetControlDelay(10)          ; 크롬 프로세스 메시지 펌프 데드락 방지 (10ms 안정 딜레이)
SetWinDelay(10)              ; WinActivate 창 전환 메시지 안정화 대기

; ---------- [전역 오류] ----------
;  - HandleGlobalError는 이 파일 [파트 0]에 있음 (7.5.0 라이브러리 L1에서 옮김 - 함수는 파일을 불러올 때 이미 만들어지므로 맨 위에서 등록해도 됨)
;  - 라이브러리 구역 맨 위 코드(전역 초기값·GroupAdd)보다 위에서 등록해야 그 코드에서 난 오류도 잡음 (design_split 3장 - 0.7.0까지는 #Include보다 위)
OnError(HandleGlobalError)

; ---------- [판] ----------
; [버전] 2026-10-22 사용자 요청 - 업무 PC로 넘기는 코드를 바꿀 때마다 올림 (세 자리 '판.기능.수정', 사용자 선택)
;  - (2026-11-02 전 규칙) 판: v6 -> v7 같은 새 판 / 기능: 기능 추가·동작 변경 / 수정: 작은 고침 (동작은 같음)
;  - 2026-11-02 (사용자 '0.0.1부터 다시'): 7.8.0 다음 판이 0.0.1 - 고침 = 끝자리 / 새 기능·동작 변경 = 가운데 자리 / 앞자리는 사용자가 정할 때만
;    · (0.6.0 전반 점검 A9: [판 확인] HKLibFixFile의 옛 번호(앞자리 6 이상 - 7.x) 갈래를 뺌 - 업무 PC에 옛 7.x 라이브러리가 남을 일이 없어짐 -> 앞자리 제한 없음)
;  - 시작 안내 툴팁·로그 시작 줄·로그 파일 이름(logs\auto_날짜_v버전.log)·오류 파일 이름에 함께 찍힘
;    -> 업무 PC에서 F12 뒤 툴팁·로그로 '지금 도는 코드가 어느 판인지' 바로 확인
;  - 버전마다 바뀐 것과 업무 PC에서 확인할 로그 줄은 개발 PC의 버전기록.md에 (업무 PC에는 두지 않음)
;  - [배포본] 2026-10-23 사용자 요청 - 업무 PC로는 이 파일 대신 주석·빈 줄·들여쓰기를 뺀 배포본을 옮김 (같은 버전 번호)
;    -> 이 파일을 고친 뒤 개발 PC에서 배포본_만들기.ps1로 다시 만듦 (배포본은 직접 고치지 않음)
;  - v7 (2026-10-24, design_split 3장) ~ 0.7.0: 실행 파일 판 ScriptVersion + 이 파일이 원하는 라이브러리 판 HKLibWant
;    (라이브러리를 고치면 라이브러리 HKLibVersion과 HKLibWant를 함께 올림 - 다르면 [판 확인]이 시작하지 않고 안내) -> 0.8.0부터 한 파일이라 ScriptVersion 하나
;  - 7.3.0 (사용자 2026-10-27): 실행 파일만 올림 (F1 CSMS 결과 기다림·실사용자 다시 조회·업무.txt 둘째 줄 / F4 변수 '생년월일' / 추천 메뉴 고침) - 라이브러리는 7.2.0 그대로
;    + 7.2.1(F3 처리결과 로딩 판정 고침 - 다른 세션 브랜치 fix/7.2.1-loading a7babd6)을 합침 (사용자 결정 2026-10-27: 합친 뒤 배포본 한 번)
;  - 7.3.1 (사용자 2026-10-27): 실행 파일만 (업무 PC 7.3.0 결과 - 주소가 두 번 들어감 -> 주소 칸 하나만 / 둘째 줄 '이름 종류' + 셋째 줄 주소, 쉼표 없음)
;  - 7.4.0 (사용자 2026-10-27): 실행 파일 + 라이브러리 (툴팁 간소화 - 멈춤 툴팁 '⚠️ [작업] 멈춤 (로그 확인)' 한 줄, 완료·진행·안내 툴팁 한 줄·고객 정보 없음,
;    멈춤 안내창 '이유 + 할 일' 두 줄 / 로그·오류 파일은 그대로)
;  - 7.4.1 (업무 PC 2026-10-27 14:41): 실행 파일만 (F3 처리결과 - 편집 칸 콤보가 준비될 때까지 기다린 뒤 판정 / [저장] 기다림 뒤 값이 바뀌면 콤보를 안 눌렀을 때만 한 번 다시 판정)
;    - 라이브러리는 7.4.0 그대로
;  - 7.5.0 (사용자 2026-10-27): 실행 파일 + 라이브러리 (동작은 그대로) - 라이브러리의 화면 글·기록(툴팁·작업 시작/끝·전역 오류·실행 로그·오류 파일·멈춤 도우미)을
;    이 파일 [파트 0]으로 옮김 (앞으로 그 부분을 고쳐도 HK.ahk만 옮김) + 점검 모드(Ctrl+Alt+F9, 옛 [파트 9])를 뺌
;  - 7.6.0 (사용자 2026-10-27): 실행 파일만 (HUD 3줄 '인입·CSMS·주소' / 물결 키(`) 상담 값 붙여넣기 메뉴 / F4 팝업은 이력셋만 / 변수삭제가 새 값도 지움)
;    - 라이브러리는 7.5.0 그대로
;  - 7.7.0 (사용자 2026-10-27): 실행 파일만 (조작키 선입력 - 작업 중 누른 F키를 순서대로 담아 다음 단계가 준비되면 하나씩 넣음, HUD 아래 '선입력' 줄 - [파트 0-1])
;    - 라이브러리는 7.5.0 그대로
;  - 7.8.0 (사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어'): 실행 파일만 (F1 업무.txt(메모장) 기록을 모두 뺌 - 고객정보·CSMS 결과는 HUD에만
;    / F2 계약번호 3차(업무.txt 지금 고객 묶음) 찾기도 뺌 - 1차 선택한 표 칸·2차 클립보드만) - 라이브러리는 7.5.0 그대로 (라이브러리의 메모장 도구는 안 쓰여도 남김)
;  - [판 번호 새로 시작] 2026-11-02 (사용자 '버전이 너무 올라간다, 0.0.1부터 다시'): 7.8.0 다음 판이 0.0.1 (실행 파일·라이브러리 모두 - 7.9.0이라는 판은 없음)
;    · 앞으로: 고침 = 끝자리(0.0.1 -> 0.0.2) / 새 기능 = 가운데 자리(0.0.2 -> 0.1.0) / 앞자리는 사용자가 정할 때만 (파일 이름의 'v7'은 그대로)
;  - 0.0.1 (사용자 2026-11-02): 실행 파일 (HUD 색 글자 - 확인된 고객 인입 이름 빨강·CSMS 이름이 다르면 주황 / CSMS 줄 계약번호·제품군 뺌·실사용자면 휴대폰번호
;    / 계약자 전화번호(CSMS '휴대폰번호') 값 + 물결 메뉴 [F4] - 변수삭제 F7 -> F8) + 라이브러리 0.0.1 (내용은 7.5.0과 같음 - 판 번호만 새로 시작)
;  - 0.0.2 (업무 PC 2026-11-02 15:15, 사용자 '다시 읽어 같은 행이면 누름'): 실행 파일만 (F2 목록 행이 누르기 직전 다시 그려져 사라졌으면
;    같은 열을 한 번 다시 읽어 같은 번호·이름 행을 누름 - ClickTreeItemVerified·TreeRowForClick) - 라이브러리는 0.0.1 그대로
;  - 0.1.0 (사용자 2026-11-02 'HUD 칸을 누르면 클립보드로 · 투명도 슬라이드 · 클릭이 되게/안 되게 단추'): 실행 파일만 (HUD 칸을 누르면 그 칸 글을 클립보드에
;    - 끌면 지금처럼 옮김 / HUD 우클릭·물결 메뉴 [F9] = HUD 설정 창(투명도 슬라이더·클릭 통과) - hud_config.ini에 기억, [파트 5] HUD) - 라이브러리는 0.0.1 그대로
;  - 0.2.0 (사용자 2026-11-04): 실행 파일만 (Shift+F1 = 업무예약·콜대기 없이 고객정보 읽기·CSMS 조회 / F2가 CSMS 탭이면 계약 목록 하이라이트를 화면 읽기
;    / Shift+F2 = 하이라이트 계약부터 아래로 보이는 계약번호(해지·만기 뺌)를 띄어쓰기로 이어 넣음 / F1 CSMS 주소는 해지·만기 계약을 건너뜀 / '엑셀' 말 고침)
;    - 라이브러리는 0.0.1 그대로
;  - 0.2.1 (점검 2026-11-06 고침): 실행 파일만 (증상검색 탭 진단이 추천 창 가림 값을 되돌리고·서랍에 덮인 상담 칸을 따로 세고·직전 읽기 실패면 다시 읽지 않음
;    / Shift+F2 제품매핑 멈춤 할 일 'CSMS 탭에서 Shift+F2' / Shift+F2 시작 전 거절 때 같은 키 두 번 막음을 풂
;    / 사용자 2026-11-06: Shift+F2도 구독계약번호 칸에는 첫 번호만 - 번호 모두는 이력셋 {계약번호}·물결 메뉴
;    / 사용자 선택 2026-11-06: 제품(중)이 F2 전에 이미 같은 행으로 선택돼 있으면 그대로인 제품(소) 목록에서 고름
;    / 사용자 2026-11-06: Shift+F2 하이라이트 계약이 해지·만기면 해지·만기 계약도 넣음(첫 번호는 늘 하이라이트 계약) - 아니면 지금처럼 뺌
;    / CSMS 표: 고정 열 자리에 x·너비가 같고 세로로 겹치는 다른 머리글이 있을 때만 칸마다 고정·스크롤 열을 나눔 - 업무 PC 10:17 멈춤 대비, 원인은 짐작) - 라이브러리는 0.0.1 그대로
;  - 0.2.2 (사용자 2026-11-06 'CSMS 이름이 인입 이름과 같고 인입이 빨간색인 경우 CSMS도 빨간색으로'): 실행 파일만 (HUD 이름 색 표
;    + '주황은 빨강과 차이가 적어 시인성 좋게'·'확인 안 됨 + 같음을 둘 다 초록으로': 확인+같음 둘 다 빨강 / 확인+다름 인입 빨강·CSMS 노랑 /
;    미확인+같음 둘 다 초록 / 미확인+다름 CSMS 노랑 / 한쪽 빔 지금처럼 - HudRows 색 표·HudNamesSame) - 라이브러리는 0.0.1 그대로
;  - 0.3.0 (사용자 2026-11-06 'HUD 크기 조절이나 글자 크기 변경' - 선택 'HUD 설정 창 슬라이더' + '글자 + HUD 너비 따로' / '높이는 글자 크기에 맞춰 자동으로'
;    / '줄였을 때 줄바꿈도 자동으로' / '이름이 아주 긴 외국인 - 필요하면 자동 줄바꿈'): 실행 파일만 (HUD 설정 창 글자 크기 8~24·너비 70~200% 슬라이더·[기본값]
;    - hud_config.ini [HUD] FontSize·WidthPct / HUD 값 칸을 칸 단위로 흘려 놓고 넘치면 다음 줄·긴 칸은 칸 안에서 나눔(색 그대로 - HudFlow) / 높이는 글자 크기로) - 라이브러리는 0.0.1 그대로
;  - 0.4.0 (사용자 2026-11-06 'Shift+F1을 메인 창으로 등록된 곳에서 누르면 메인 창 내용 수집 + CSMS 입력까지, CSMS 창에서 시작하면 CSMS 창을 수집만'):
;    실행 파일만 (Shift+F1: 상담 크롬 창의 CSMS 탭이 앞이면 조회 없이 화면의 CSMS 결과만 읽어 HUD CSMS·주소 줄 - ShiftF1CsmsRead / 그 밖은 지금 Shift+F1) - 라이브러리는 0.0.1 그대로
;  - 0.5.0 (사용자 2026-11-06 'CSMS 조회 내역이 없을 때 다른 탭에서 하나 더 조회'): 실행 파일만 (F1·Shift+F1 메인 길 CSMS 계약자·실사용자 모두 결과 없음 ->
;    하단 '구독 청약 내역조회'에서 등록일자 2026.01.01~·휴대폰번호(계약자)로 조회 - 못 하면 CSMS에 두고 안내 - CsmsSubscribeLookup / 0.7.0부터 결과는 보지 않음(아래)
;    / 0.4.0 점검 고침: Shift+F1 CSMS 읽기 고객 여러 명이면 고른 줄만·F1 시작 때 생년월일도 지움·두 번 읽기 비교에 휴대폰번호) - 라이브러리는 0.0.1 그대로
;  - 0.6.0 (사용자 2026-11-06 '설정 창 하나로 모든 설정 · 파일은 딱 2개 · 이제 설정.txt는 없는 파일'): 실행 파일 + 라이브러리 0.1.0 (두 파일 함께)
;    · 통합 설정 창 7탭(화면·동작·제품매핑·증상·이력셋·발송문구·창 등록 - [파트 5-1]) / 작은 HUD 설정 창을 없애고 HUD 우클릭·물결 메뉴 [F9]가 이 창을 엶
;    · 설정 = 이 파일 안 기본값 + HK_config.ini에 저장한 고친 값 (hud_config.ini는 한 번 옮겨 담음, HK_설정.txt는 읽지 않음) / 발송문구 {상담사}·[옵션] 상담사·납부방법줄
;    · 라이브러리 0.1.0: ConfigFile이 원본 함수를 받음 + 설정 값 한 줄 바꾸기 (옛 설정 텍스트 읽기 도우미를 뺌)
;  - 0.6.1 (사용자 선택 2026-11-09 '잠깐 기다렸다 다시 확인' - 업무 PC 오류 파일 2026-11-09 09:01:53 청약 탭 누르기 직전 앞 창 0 멈춤): 실행 파일 + 라이브러리 0.1.1 (두 파일 함께)
;    · 라이브러리 SafeClick: 누르기 전·뒤 앞 창이 '없음'이면 최대 0.5초 x 대기배율 기다려 다시 확인 (크롬이 다시 앞이면 계속) + 로그 'CLICK 앞 창 없음(0) -> …'
;    · StopForFocusLost: 앞 창이 0이면 기록 '앞 창 없음(앞 창 0)' (예전 '알 수 없음' - 이름을 못 읽은 창과 구별)
;  - 0.7.0 (사용자 2026-11-09 '청약 정보 조회까지만 하고 다른 거는 하지 말자 … 조회만 하고 뜨는지 안 뜨는지까지는 하지 마' - 업무 PC 오류 파일 2026-11-09 11:31:21
;    '조회' 뒤 결과를 가리지 못함 멈춤): 실행 파일만 (청약 내역조회는 '조회'를 누르면 바로 끝 - 결과 판정·n건 안내·0건이면 1번 탭 이동을 뺌, 화면은 CSMS 청약 화면 그대로)
;    - 라이브러리는 0.1.1 그대로
;  - 0.8.0 (사용자 2026-11-09 '하나로 합치기'): 라이브러리 0.1.1(hk_lib_v7.ahk)을 이 파일 [라이브러리 구역]에 그대로 합침 - 동작은 그대로, 업무 PC에는 HK.ahk 하나
;    · 두 파일이라 있던 것을 뺌: [판 확인]·HKLibWant·HKLibVersion·라이브러리 인코딩 점검·[약속] 목록·WAIT 줄 '@lib' 표시 / 시작 툴팁 '✅ HK v0.8.0 준비'·로그 시작 줄·오류 파일 머리에서 라이브러리 판을 뺌
;  - 0.9.0 (사용자 2026-11-10 '추천대로' - CSMS가 상담 창 2번 탭이어도, 따로 띄운 크롬 창이어도 같게 / 창 등록은 자동, 필요할 때만 수동):
;    · 창 자동 등록: 상담·소프트폰 등록이 비었을 때 맞는 창이 딱 하나면 자동 등록 (0개·여럿이면 지금처럼 '⚠️ 창 등록 필요'·Alt+Q) - '[창 자동 등록]'
;      (GetTargetChromeHwnd·GetSoftphoneChromeHwnd를 라이브러리 L4에서 구역 밖으로 옮김 - 구역에는 크롬 창 목록·역할별 후보(순수 함수)만 / 여럿일 때 자동 고르기를 뺌)
;    · CSMS 창 등록(CsmsChromeHwnd - 필수 아님): Alt+Q [F3]·설정 창 '창 등록' 탭 CSMS 줄·상태 저장 / F1·Shift+F1 CSMS 조회는 '탭 먼저' 차례 (CsmsGoTo -
;      ① 등록한 CSMS 창 ② 상담 창 2번 탭 ③ 따로 띄운 CSMS 창 1개면 자동 등록) / F2·Shift+F2·Shift+F1의 CSMS 화면 읽기는 앞에 있는 CSMS 크롬 창이면 어느 것이든
;    · 세일즈포스 탭을 끌어내 상담 창에 CSMS만 남으면 F1·Shift+F1 멈춤 할 일을 'Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록'으로 (재확인 멈춤·F2 연필 멈춤도)
;    · 점검 뒤 사용자 선택 (2026-11-10): 등록 안 된 CSMS 화면인 창이 있으면 상담 창은 자동 등록 안 함 (WinRolePick) / F1은 상담 창을 못 정하면 콜대기 전에 멈춤
;    · 점검 고침: 작업 중 자동 등록 알림은 결과 안내 끝 꼬리(TipBg.autoNote) / ① 등록 창에 CSMS 없으면 ② / ③ ^1은 상담 창이 앞일 때만 / 못 정한 까닭별 안내(WinRoleFail)
;  - 0.11.0 (사용자 2026-11-10 '그 선입력은 … 마우스 툴팁에다 표시를 해 줘' · 'HUD 숨김 적용 시 그 툴팁도 같이 숨겨줘야 돼' · 'HUD에 종료 글자는 빼자'):
;    · 남은 선입력 키를 HUD 줄 대신 마우스 커서 오른쪽 아래 노랑 표시 '⏳ 선입력  F2 → F4 → F3'로 (따라다님·마우스 통과·HUD가 숨으면 함께 숨음 - [파트 0-1] [선입력 표시] KeyQTip)
;    · HUD CSMS 줄 맨 끝 계약종료일은 날짜만 ('종료 ' 뺌 - 복사 값·칸 이름 그대로, HudRows)
;  - 0.12.0 (사용자 2026-11-10 "스크립트가 무거워진 것 같아. 크롬도 간헐적으로 멈추고" -> "측정판부터 시작하자" · "메모리 누수는 없는지도" · "추천메뉴 저절로닫기는 삭제" · "모니터링하는 건 전부 0.5로 늘리자 csms도"):
;    · 무게 측정 로그 (전체판만 - 'PERF' 줄, [파트 0-3]): 화면 읽기 입구별 횟수·시간·요소 수 / 감시 틱 / 크롬 응답(1초마다 WM_NULL 100ms) / HK 늦음 / 메모리 - 동작은 그대로
;    · 추천 메뉴 저절로 닫기(7.3.0 StartRecMenuAutoClose·RecMenuAutoCloseTick)를 뺌 - 추천 창이 닫혀도 메뉴는 Esc·고르기 전까지 남음 (고른 키는 ProcessRecommendSelect [추천 창 없음]이 받음)
;    · 감시 간격 0.5초: 콜대기 0.2 -> 0.5 · 추천대기 0.35 -> 0.5 · 창 등록 안내 0.3 -> 0.5 · CSMS 결과 기다림 0.15 -> 0.5 · Shift+F1 CSMS 결과 기다림 0.05 -> 0.5 (재확인은 이미 0.5)
;    · 누수 점검 고침: UIAHelper.WokenMap·TopReadMap에서 닫힌 창 칸 지움(PruneGone - 라이브러리 L6) / 켜 둔 채 날짜가 바뀌면 옛 로그 정리도 한 번(LogToFile)
;  - [실사용판] 2026-11-02 (사용자 '실사용에 필요 없는 것을 뺀 실사용판도 - 다른 사람이 씀, 로그도 필요 없음'): 같은 판 번호로 배포본_만들기.ps1이
;    배포\실사용\HK.ahk를 함께 만듦 (0.7.0까지는 HK_lib.ahk도) - 이 파일의 실사용판 표시 주석(@실사용 빼기·대신·넣기)대로 줄을 빼거나 바꿈
;    (표시 규칙은 그 스크립트 머리 [실사용판] / 전체판에서는 그냥 주석 / 설명 주석에 세미콜론 바로 뒤 '@실사용'을 쓰지 않음 - 표시로 읽힘 / 라이브러리 구역에는 쓰지 않음)
global ScriptVersion        := "0.12.0"   ; 실행 로그 파일 이름·오류 파일 이름·시작 툴팁 (라이브러리 구역보다 위 - 전역 오류 처리가 라이브러리 구역 맨 위 코드에서 난 오류도 기록하므로)

; ---------- [화면 글·기록 전역] 7.5.0 라이브러리 맨 위에서 옮김 - [파트 0](툴팁·작업 시작/끝·전역 오류·실행 로그·오류 파일·멈춤 도우미)이 쓰는 값 ----------
;  - 라이브러리 구역보다 위: 전역 오류 처리(맨 위 OnError)가 라이브러리 구역 맨 위 코드에서 난 오류도 잡으므로 그 전에 초기값을 둠
;  - 초기값은 여기서만 (다른 곳은 함수 안 'global 이름'으로 값만 바꿈) / 라이브러리 함수도 쓰는 전역(IsMacroRunning·MacroName·MacroStep 등)은 라이브러리 맨 위
; [단계별 실행 로그] logs\auto_YYYYMMDD_v버전.log (보관 일수는 실행 파일 LogKeepDays -> CleanupOldLogs 인자 / 설정 창 동작 탭 고급 로그 끄기 = [옵션] 로그 = 끄기로 끔)
;  - 파일 이름에 버전(ScriptVersion)을 넣음 (2026-10-22 사용자 요청 - 버전별로 로그를 나눠 어느 판의 기록인지 바로 보이게)
global LogDir              := A_ScriptDir "\logs"   ;@실사용 빼기 - A_ScriptDir = 이 파일(HK.ahk) 폴더
global LogEnabled          := true   ;@실사용 빼기 - 실행 파일 시작 코드·ApplyOptions가 [옵션] '로그' 값으로 바꿈 (0.6.0: 기본 켜기)
global MacroStartTick      := 0                      ; 실행 시작 시각 (소요시간 로그용)
global BgStopNote          := ""                     ; 멈출 때 안내·오류 파일에 덧붙일 '이미 끝난 일' (흐름이 넣음 - 예: F1 고객정보 HUD에 넣음 / F2 [저장] 누름 / BeginMacro에서 지움)
; [멈춤 한 길] v7 (2026-10-23, 명세 2장 1 / design_review 2장 A·B1)
;  - v6의 '안내창 뒤 비상 중지의 원래 원인' 전역은 결정 c2로 지움 -> StopRecorded가 대신함
;    (안내창이 떠 있는 동안 Esc·F12로 EmergencyStopMacro가 먼저 불려도 StopRecorded가 참이면 기록을 다시 쓰지 않아 원래 이유가 남음)
global RunLog              := []   ;@실사용 빼기 - 이번 작업(BeginMacro부터)의 로그 줄 - 가린 뒤 그대로 (오류 파일에 씀, 최대 400줄)
global RunLogDrop          := 0   ;@실사용 빼기 - 한도(400줄)를 넘어 앞에서 뺀 줄 수
global RunLogName          := ""   ;@실사용 빼기 - RunLog를 모은 작업 이름 (BeginMacro) - 작업 밖 기록이면 오류 파일에 '앞 작업 [이름]의 로그'로 표시 (점검 X6·A4·B1 2026-10-24)
global StopRecorded        := false   ;@실사용 빼기 - 이번 작업에서 STOP·ERR 기록(오류 파일)을 했는지 (BeginMacro에서 false - WARN은 켜지 않음)
global StopRecordedFor     := ""   ;@실사용 빼기 - 그 기록을 한 작업 이름 (실행 중 작업 또는 run 이름) - 같은 이름일 때만 두 번째 파일을 안 씀 (점검 A4 2026-10-24)
global LastStopFile        := ""   ;@실사용 빼기 - 마지막으로 쓴 오류 파일 이름 (비상 중지 뒤 새로 시작한 툴팁·전역 오류 안내에 '(로그 확인)'을 붙일지 - 7.4.0부터 이름은 화면에 안 냄)
; F2 계약번호 확인창(MsgBox)·안내창 표시 중 플래그 (0.6.0: 설정 안내 확인창은 뺌) (매크로 실행 상태는 유지한 채 Esc만 확인창 취소로 통과 - CanStartMacro·전역 오류가 봄)
global IsConfirming        := false
global TipSeq              := 0                      ; Tip을 띄울 때마다 +1 (3차 점검 T1 2026-10-24 - 실행 파일 F1이 '내 안내 뒤 다른 안내가 떴는지' 비교용, v6 LastTip 비교 대신)
; (0.6.0 전반 점검 A7: 결정 읽기 훅 전역 StopFactsFn을 뺌 - [파트 0] ErrDecisionLines가 FlowScan.StopFacts를 바로 부름)

; ---------- [파일 인코딩 점검] c4 두기 - 이 파일은 UTF-8로 저장해야 함 ----------
;  (Win10 1809 이하 메모장 기본값 ANSI로 저장하면 한글이 깨져 화면 요소 이름 비교가 모두 실패) -> 원인을 알리고 종료
;  - 안내 문구는 인코딩이 깨져도 읽히도록 ASCII(16진수 글자 코드)로 만듦 (KStr - 아래 라이브러리 구역 L1 함수, 그 구역 코드가 돌기 전이지만 함수는 불러올 때 이미 있음 - 시험 make_t8)
;  - 0.8.0: 한 파일이라 이 점검 하나 (0.7.0까지는 라이브러리 파일도 맨 위에서 자기 파일을 따로 점검함) / 0.6.0: 설정 텍스트 파일은 없음 - HK_config.ini는 IniWrite가 UTF-16으로 만듦
if (Ord("한") != 0xD55C) {
    MsgBox(KStr("D30CC77C0020C778CF54B5290020C624B958") " (file encoding error)`n`n"   ; '파일 인코딩 오류'
        . A_ScriptName "`n"
        . "Notepad: File > Save As > Encoding = UTF-8", "AutoHotkey", "Iconx 0x40000")
    ExitApp()
}

; ##########################################################
; ## [라이브러리 구역] 0.8.0 (2026-11-09, 사용자 '하나로 합치기'): 예전 라이브러리 파일 hk_lib_v7.ahk(업무 PC HK_lib.ahk)를 이 자리에 그대로 합침
;  - 예전 '#Include %A_ScriptDir%\hk_lib_v7.ahk' 줄 자리 - 이 구역 맨 위 코드(라이브러리 전역 초기값·GroupAdd)가 예전과 같은 차례에 돎
;    (위 OnError 등록·[화면 글·기록 전역]·[파일 인코딩 점검] 뒤, 아래 [엔진 스위치] 앞 - 시험 t12)
;  - 두 파일이라 있던 것은 뺌: 판 확인(HKLibWant·HKLibVersion·HKLibFixFile)·이 구역 인코딩 점검(위 점검 하나로)·[약속] 목록·WAIT 줄 '@lib' 표시 (원문은 git v0.7.0)
;  - 배포본_만들기.ps1이 이 머리 줄과 끝 줄('; ## [라이브러리 구역 끝]')로 구역을 앎 - 두 줄의 머리 글자를 바꾸지 말 것
;    (이 구역에는 실사용판 표시를 쓰지 않음 - 두 판이 같은 구역 / 실사용판 기계 검사의 '라이브러리 진단 이름'은 이 구역 밖에서만 봄)
; ##########################################################
; [HK 라이브러리] (v7 2026-10-24, design_split 4장·6-1 + design_review B11 / 0.7.0까지 원본 hk_lib_v7.ahk -> 배포본 배포\HK_lib.ahk -> 업무 PC HK_lib.ahk)
;  - 한 번 세팅하고 거의 안 고치는 기반만 둠: 조건 대기·대기배율·고객 정보 가림·키/클립보드·붙여넣기 확인·커서 확인
;    ·창/파일/글자 도구·크롬 창 목록·역할별 후보(0.9.0 - 예전 상담 창/소프트폰 창 찾기)·SafeClick·화면 읽기 엔진(UIAHelper)·설정 읽기 틀(ConfigFile)·설정 값 한 줄 바꾸기(IniTextEncode/Decode)
;  - 7.5.0 (사용자 2026-10-27): 자주 고치는 화면 글·기록(툴팁·작업 시작/끝·전역 오류·실행 로그·오류 파일·멈춤 도우미)은 실행 파일 [파트 0]으로 옮김
;    -> (0.7.0까지) 툴팁·멈춤 안내·로그를 고쳐도 HK.ahk만 옮기면 됐음 (라이브러리는 L3~L7·조건 대기를 고칠 때만 판을 올림)
;  - 0.0.1 (2026-11-02 사용자 '0.0.1부터 다시'): 7.5.0과 내용 같음 - 판 번호만 새로 시작 (실행 파일과 함께 0.0.1)
;  - 0.1.0 (2026-11-06 사용자 '설정 창 하나로 모든 설정' - 실행 파일 0.6.0): L7 ConfigFile이 파일 경로 대신 원본 함수(srcFn)를 받음 + 설정 값 한 줄 바꾸기 IniTextEncode/Decode
;  - 0.1.1 (2026-11-09 사용자 선택 '잠깐 기다렸다 다시 확인' - 실행 파일 0.6.1): L5 SafeClick이 앞 창 '없음'(0·이름 못 읽음)이면 최대 0.5초 기다려 다시 확인 (ClickFrontExe·ClickFrontWait)
;  - 화면 요소 이름·실측 위치·업무 규칙·흐름·팝업·HUD·단축키는 이 구역 밖('## [파트')에 둠
;  - Ctrl+F: '## [라이브러리 L' 로 구역 이동 (L1 조건 대기·대기배율 / L2 고객 정보 가림 / L3 키·클립보드·붙여넣기·커서 / L4 창·파일·글자
;    / L5 SafeClick / L6 화면 읽기 엔진 / L7 설정 읽기 틀·한 줄 바꾸기) - 구역 밖은 '## [파트'
;  - 아래 [라이브러리 전역]에 구역 밖에서 'global 이름 := 값'을 다시 쓰지 않음 (오류 없이 나중 값이 조용히 이김 - 개발 PC 시험 2026-10-23 t12
;    / 배포본_만들기.ps1이 한 파일 안 두 번을 막음)
;  - 단축키·#HotIf·타이머 시작 코드를 두지 않음 (맨 위 실행 코드는 전역 초기값·GroupAdd뿐)
; ==========================================================

; ---------- [라이브러리 전역] 라이브러리 함수가 쓰는 값 - 초기값은 여기서만 (실행 파일은 함수 안 'global 이름'으로 값만 바꿈) ----------
; 매크로 동작 실행 상태 플래그 (Esc 비상 중지용) - BeginMacro / EndMacro로만 켜고 끔 (전역 오류·비상 중지 제외)
global IsMacroRunning      := false
global MacroName           := ""                     ; 실행 중 매크로 이름 (로그·오류 파일용)
global MacroStep           := ""                     ; 지금 단계 이름 (SetStep - 멈춤 기록·오류 파일의 '단계')
global LastPasteTick       := 0                      ; 마지막 붙여넣기(^v)를 보낸 시각 - ^v 직후 비상 중지면 크롬·메모장이 클립보드를 읽을 때까지 복원을 잠시 미룸 (w23)
global TargetChromeHwnd    := 0                      ; 전담 상담 세일즈포스 크롬 창 고정 ID (Lock-on - 실행 파일 창 등록·자동 등록(0.9.0)·LoadSessionState가 넣음)
global SoftphoneChromeHwnd := 0                      ; 소프트폰(LGE 서비스 Softphone) 전용 크롬 창 고정 ID (같음)
;  (0.9.0: 이 구역 안에서는 두 값을 쓰지 않음 - 창 찾기·자동 등록은 구역 밖 '[창 자동 등록]' / 초기값 자리만 예전 그대로 / CSMS 창 CsmsChromeHwnd는 구역 밖 전역)
global WaitScale           := 1.0                    ; [옵션] 대기배율 (0.5~3.0) - 화면 준비를 기다리는 조건 대기 한도에 곱함 (호출부가 WaitMs로 / 실행 파일 ApplyOptions가 넣음)
; [단계 통과 기록] 사용자 요청 (2026-10-24 - 점검 모드 ② '서브 로직이 필요한 곳 가리기'): 작업 중 WaitUntil이 끝날 때 'WAIT' 한 줄 (WaitUntil 설명)
;  - 결정 c10(흩어진 측정 로그 빼기)과 다른 점: 공통 대기 한 곳에서만, 서브 로직 판단용으로 사용자가 정함 / [옵션] '단계기록' (실행 파일 ApplyOptions가 넣음)
global StepLogOn           := true                   ; [옵션] 단계기록 (켜기 = true 기본 / 끄기 = false)

; 허용 브라우저(크롬) 창 조건 "ahk_group SfBrowser" - 크롬 창 목록(ChromeWinList - 0.9.0, 예전 GetTargetChromeHwnd·GetSoftphoneChromeHwnd)과 실행 파일 창 등록이 씀 (IsBrowserExe와 같은 기준)
GroupAdd("SfBrowser", "ahk_exe chrome.exe")

; ##########################################################
; ## [라이브러리 L1] 조건 대기 · 대기배율 · 인코딩 안내 글자(KStr) · 옵션 꺼내기(OptGet)  (툴팁·작업 시작/끝·전역 오류는 7.5.0부터 실행 파일 [파트 0])
; ##########################################################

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
;    'WAIT [작업] 단계 @줄 | 통과 Nms / 한도 Mms' 또는 'WAIT [작업] 단계 @줄 | 시간 초과 Mms' (한도는 호출부가 대기배율을 곱한 값 / 단계 = MacroStep 고정 낱말 / @줄 = 대기를 부른 줄 - 점검 T3, 0.8.0부터 '@lib' 표시 없음)
;    · 작업 밖(감시 타이머 - 실행 중 표시가 꺼져 있음)의 대기와 중지로 끝난 대기는 적지 않음 / [옵션] 단계기록 = 끄기면 적지 않음 (StepLogOn)
;    · IsSet: 이 함수만 떼어 쓰는 흉내 시험에 StepLogOn이 없어도 오류 없이 '안 적음'
;    · 3차 점검 T3: 줄에 대기를 부른 원본 줄 번호 '@줄'을 붙임 - StepWaitLog (0.7.0까지는 라이브러리면 '@lib줄')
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
;    · 업무 PC 줄 번호는 배포본 기준 -> 개발 PC 배포본_만들기.ps1 -Line N으로 원본 줄 (코드 글은 읽지 않음)
;    · 0.8.0 (한 파일): '@lib' 표시를 뺌 - 0.7.0까지는 라이브러리 파일 줄이면 '@lib줄'(A_LineFile 비교 - 한 파일이 되면 늘 같은 파일이라 모든 줄이 'lib'가 됨)
StepWaitLog(res) {
    global MacroName, MacroStep
    at := ""
    try {
        for ln in StrSplit(Error("").Stack, "`n", "`r") {
            if !RegExMatch(ln, "^(.*) \((\d+)\) : \[([^\]]*)\]", &mm)
                continue
            if (mm[3] ~= "^(StepWaitLog|WaitUntil|WaitFocus|WaitStableRect)$")
                continue
            at := " @" mm[2]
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

; [옵션 꺼내기] opt 객체에 k가 있으면 그 값, 없으면 d (멈춤 도우미·오류 파일·화면 읽기 엔진·흐름 공통 - 7.5.0: 그 위 [멈춤 한 길] 설명은 실행 파일 [파트 0]으로 옮김)
OptGet(opt, k, d := "") => (IsObject(opt) && opt.HasOwnProp(k)) ? opt.%k% : d

; ##########################################################
; ## [라이브러리 L2] 고객 정보 가림 (MaskDigits)  (실행 로그·오류 파일·멈춤 도우미는 7.5.0부터 실행 파일 [파트 0])
; ##########################################################

; 전화번호/계약번호 가림
;  - 하이픈·점·공백으로 구분된 전화번호: 010-1234-5678 -> 010-****-5678
;  - 7자리 이상 연속 숫자: 01092858012 -> 010***12
MaskDigits(s) {
    s := RegExReplace(s, "(?<!\d)(0\d{1,2})[-. ]\d{3,4}[-. ](\d{4})(?!\d)", "$1-****-$2")
    return RegExReplace(s, "(?<!\d)(\d{3})\d{2,}(\d{2})(?!\d)", "$1***$2")
}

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
;  - 0.1.0 사용자 선택 D5 (2026-11-07 '추천대로'): 클립보드를 열지 못하는 등 오류가 나면 "" (예전: AutoHotkey 오류 창 - 보안 프로그램이 클립보드를 잡은 순간)
;    -> 호출부는 '복사 응답 없음'과 같은 길 (F2 계약번호 셀 = 2차 클립보드 분석·#106 멈춤 / 제품군 셀 = '제품군 셀 읽기 실패' 멈춤)
CopySelection(timeout := 0.4) {
    try {
        A_Clipboard := ""
        Send("^c")
        if !ClipWait(timeout)
            return ""
        return Trim(A_Clipboard, " `t`r`n")
    } catch
        return ""
}

; ==========================================================
; [클립보드 무손실 안전 복원 함수]
; 브라우저/에디터의 클립보드 핸들 점유 및 보안 모니터링 잠금 지연 대응: 열리지 않으면 최대 2초 동안 50ms마다 재시도
; 1차: ClipboardAll 바이너리(서식/이미지/객체) 무손실 복원
; 2차: 순수 텍스트 백업 복원 (바이너리 실패 또는 텍스트 전용)
; 원래 비어 있었으면 비움 (최대 0.2초 재시도 - v6 5회 x 40ms와 비슷)
;  - v7 (2026-10-23, 결정 c14 두기 - 반복문 하나로 줄임 / design_base 3.14): 동작은 같음 (각 형식 최대 2초, 50ms 간격)
;    (재시도는 남김 - 보안 프로그램이 잠깐 잡은 순간 실패하면 다음 붙여넣기에 고객 정보가 들어갈 수 있음)
;  - 반환: 복원 성공 true / 끝내 실패 false (안내가 필요한 호출부는 실행 파일 RestoreClipOrWarn 사용 - 7.5.0)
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

; ==========================================================
; [붙여넣기 + 반영 확인] 클립보드(text)를 ^v로 붙여넣고, 크롬 입력칸이면 커서가 있는 칸의 값에 text 첫 줄이 들어간 것을 확인
;  - 이력셋(F4)·변수(물결 키 메뉴)·F3 내용 공통 / 클립보드는 호출부가 '이 함수가 끝난 뒤' 복원 (확인 전에 복원하면 늦게 처리된 ^v가 이전 클립보드를 붙임)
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
;  - (7.5.0: 7.0.3 실행 파일 호환용으로 남겼던 쓰지 않는 넷째 인자 _old를 뺌 - 7.1.0 점검 L6)
PasteAndConfirm(text, minWaitMs := 350, knownEmpty := false) {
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

; ##########################################################
; ## [라이브러리 L4] 창 · 파일 · 글자 도구 (크롬 창 목록·역할별 후보 · 창 제목 바뀜 - 0.9.0: 상담 창·소프트폰 창 찾기는 구역 밖 [창 자동 등록])  (0.1.0 전반 점검 D3: 안 쓰이던 메모장 본문 도구 NotePasted·NoteEditCtl·NoteBodyIds를 뺌)
; ##########################################################

; ==========================================================
; [허용 브라우저] 세일즈포스·소프트폰을 여는 브라우저 = 크롬만
;  - 창 등록(Alt+Q·시작 시 안내)·등록 창 복원·상담창/소프트폰/CSMS 자동 등록(0.9.0)·붙여넣기 확인의 창 조건을 크롬 하나로 통일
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
; [공통 함수] 크롬 창 목록 · 역할별 후보 (0.9.0 - 사용자 2026-11-10 '창 등록은 자동, 필요할 때만 수동')
;  - 0.8.0까지 이 자리의 GetTargetChromeHwnd·GetSoftphoneChromeHwnd(등록 창 / 없으면 제목으로 임시 탐색)는 자동 등록(상태 저장·툴팁 - 구역 밖 함수)을
;    해야 해서 구역 밖 창 등록 자리('[창 자동 등록]')로 옮김 - 이 구역에는 후보를 세는 일만 남김 (구역 안에서 두 함수를 부르는 곳은 없었음)
;  - 예전 임시 탐색의 '주 모니터 보통 크기 창 먼저'(2-0)·'그 외 첫 창'(2-1) 고르기는 뺌 (사용자 결정 2026-11-10: 후보가 여럿이면 자동으로 고르지 않음)
; ==========================================================
; [크롬 창 목록] 허용 브라우저(ahk_group SfBrowser) 창을 Z 순서 위쪽부터 [{ hwnd, title }] (제목을 못 읽으면 "")
;  - 제목은 고르기에만 씀 - 로그에 남기지 않음 (고객 이름이 들 수 있음)
ChromeWinList() {
    wins := []
    for h in WinGetList("ahk_group SfBrowser") {
        t := ""
        try t := WinGetTitle("ahk_id " h)
        wins.Push({ hwnd: h, title: t })
    }
    return wins
}

; [역할별 후보] 순수 함수 (창·전역을 건드리지 않음 - 흉내 시험 t12) - wins: ChromeWinList 꼴 / role: "main" 상담 · "soft" 소프트폰 · "csms" CSMS
;  - reg: { main, soft, csms } 지금 살아 있는 등록 창 번호 (없으면 0) - 다른 역할로 등록된 창은 후보에서 뺌 (한 창은 한 역할 - RegisterLockedWindow와 같음)
;  - 반환: 조건에 맞는 창 번호 배열 (Z 순서) - 몇 개인지로 자동 등록을 정하는 것은 부르는 쪽 (WinRolePick - 1개일 때만 / CsmsGoTo ③)
;  - 조건 (사용자 사실 2026-11-10 업무 PC: 상담 창 제목 'Salesforce'만 / 소프트폰 창 'Salesforce'와 'Softphone' 둘 다 / CSMS 창 'CSMS')
;    · main: 제목 있음 + 'Salesforce' 또는 '콜센터' + 'Softphone'·'AI상담비서'·'CSMS' 없음 (최소화된 창도 후보 - 예전 임시 탐색처럼, 앞으로 가져오기는 ActivateWin이 복원)
;      ('Softphone'·'콜센터'·'Salesforce'는 예전처럼 대소문자 무시 / 'CSMS' 뺌은 0.9.0 - CSMS 탭이 앞인 상담 창·따로 띄운 CSMS 창을 상담 창으로 잡지 않게)
;    · soft: 제목에 'Softphone' (예전 GetSoftphoneChromeHwnd처럼 대소문자 구분)
;    · csms: 제목에 'CSMS' + 'Softphone' 없음 (F1 CSMS 조회 ③ 따로 띄운 CSMS 창 - 상담 창은 부르는 쪽이 reg.main으로 뺌)
ChromeRoleCands(wins, role, reg) {
    out := []
    for w in wins {
        h := w.hwnd, t := w.title
        if (t == "")
            continue
        if ((role != "main" && h == reg.main) || (role != "soft" && h == reg.soft) || (role != "csms" && h == reg.csms))
            continue
        if (role == "main")
            ok := (InStr(t, "Salesforce") || InStr(t, "콜센터")) && !InStr(t, "Softphone") && !InStr(t, "AI상담비서") && !InStr(t, "CSMS")
        else if (role == "soft")
            ok := InStr(t, "Softphone", true)
        else
            ok := InStr(t, "CSMS") && !InStr(t, "Softphone")
        if (ok)
            out.Push(h)
    }
    return out
}

; [역할 창 자동 고르기] 순수 함수 (흉내 시험 t12) - 자동 등록할 창 하나와 못 정한 까닭
;  - 반환 { hwnd: 자동 등록할 창 (0 = 못 정함), n: 후보 수, why: "" 정함 / "none" 후보 없음 / "multi" 여럿 / "csms" CSMS 화면인 창이 있음 }
;  - 0.9.0 사용자 선택 (2026-11-10 'CSMS 창이 있으면 자동 안 함' - 점검 reg-2·csms-2): 상담 창(main)은 등록 안 된 크롬 창 가운데
;    제목에 'CSMS'가 든 창이 있으면 자동으로 정하지 않음 ('여럿'과 같게 0 - 안내로 직접 고름)
;    · 등록 안 된 창 = 살아 있는 등록 CSMS 창(reg.csms)도 소프트폰 창(reg.soft)도 아닌 창 (제목 'Softphone'도 뺌 - csms 후보 조건)
;    · 까닭: 탭 방식에서 CSMS 탭이 앞인 상담 창이 '여분 세일즈포스 창' 대신 등록 대상이어야 함 -> 세일즈포스 탭을 앞에 두면 그때 자동 등록
;    · 소프트폰(soft)에는 이 조건을 넣지 않음
WinRolePick(wins, role, reg) {
    cands := ChromeRoleCands(wins, role, reg)
    n := cands.Length
    if (role == "main") {
        for h in ChromeRoleCands(wins, "csms", reg)
            if (h != reg.csms)
                return { hwnd: 0, n: n, why: "csms" }
    }
    return (n == 1) ? { hwnd: cands[1], n: 1, why: "" } : { hwnd: 0, n: n, why: (n == 0) ? "none" : "multi" }
}

; 창 제목이 t0와 달라졌는지 (창이 사라졌으면 true -> 대기 종료)
WinTitleChanged(hwnd, t0) {
    try return WinGetTitle("ahk_id " hwnd) != t0
    return true
}

; (0.1.0 2026-11-06: 설정 텍스트 파일 읽기(ReadTextAuto)·파일 스탬프(SafeGetFileStamp)를 뺌 - 실행 파일 0.6.0부터 HK_설정.txt를 읽지 않음, 설정은 HK_config.ini + 스크립트 기본값)

; 숫자 문자열 -> 1 이상의 정수 (실패 시 기본값)
ToIndex(v, def := 1) {
    v := Trim(v)
    return (IsNumber(v) && Integer(v) > 0) ? Integer(v) : def
}

; [한 줄 표시용 자르기] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 팝업 행 글이 두 줄로 접혀 아래 행과 겹치지 않도록
;  - 줄바꿈·탭은 빈칸으로 바꾸고(표 칸 안 줄바꿈 등), maxLen자를 넘으면 (maxLen - 1)자 + '…' (잘린 끝 빈칸은 지움 - '870L …' 대신 '870L…')
;  - 글자 수 기준: 한글 1자(맑은 고딕 s9 약 12px)가 영문·숫자보다 넓으므로 한글 기준으로 잡은 maxLen이면 영문이 섞여도 넘치지 않음
FitOneLine(s, maxLen) {
    s := Trim(RegExReplace(String(s), "[\r\n\t]+", " "))
    return (StrLen(s) > maxLen) ? RTrim(SubStr(s, 1, maxLen - 1)) "…" : s
}

; 루프 변수 캡처 방지용 클로저 바인딩 헬퍼
BindAction(fn, args*) => (*) => fn(args*)

; ##########################################################
; ## [라이브러리 L5] 클릭 (SafeClick - 찾아 둔 요소에만 백그라운드 동작)  (클릭 멈춤 안내 StopForBgClickFail·StopForFocusLost는 7.5.0부터 [파트 0])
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
;  - 0.1.1 (사용자 선택 2026-11-09 '잠깐 기다렸다 다시 확인' - 업무 PC 오류 파일 2026-11-09 09:01:53: 청약 탭 누르기 직전 WinActive("A") 0 -> 멈춤):
;    · 앞 창이 '없음'(0 또는 프로그램 이름을 못 읽음 - 방금 닫힌 창)이면 최대 0.5초 x 대기배율(WaitMs(500)) 기다려 다시 판정 (ClickFrontWait)
;      -> 크롬이 다시 앞이면 그대로 누름 / 다른 프로그램이면 지금처럼 멈춤 / 끝까지 없으면 멈춤 (StopForFocusLost(0, true))
;    · 누른 뒤 앞 창이 '없음'이면 같은 방식으로 최대 0.5초 기다려 누르기 전 크롬이 다시 앞인지 봄 (아니면 지금처럼 멈춤)
;    · 앞 창이 크롬이 아닌 다른 프로그램으로 바로 읽히면 기다리지 않고 지금처럼 바로 멈춤 / 키 입력은 크롬이 앞일 때만 (그대로)
;    · 기다린 때마다 로그 한 줄 'CLICK 앞 창 없음(0) -> 120ms 뒤 크롬 다시 앞 - 계속' 등 (프로그램 이름만 - 창 제목은 남기지 않음)
;  - 반환: 누름 true / 못 누름 false (그때는 이미 안내창 + 비상 중지로 감)
; ==========================================================
SafeClick(target, postWait := 50) {
    global IsMacroRunning
    if (!IsMacroRunning)            ; 매크로 중단 시 즉시 탈출
        return false
    activeBefore := WinActive("A")
    ; [앞 창 확인] 누르기 전에 앞 창이 크롬인지 확인 (진행 중 사용자가 다른 프로그램을 눌러 앞 창이 바뀐 경우)
    ;  -> 다른 프로그램 화면을 훑지 않고 바로 '다른 창이 앞에 있음'으로 멈춤 (검토 확정 지적 2026-10-22)
    ;  - 0.1.1: 앞 창이 '없음'이면 먼저 최대 0.5초 기다려 다시 읽음 (위 머리 주석)
    exe := ClickFrontExe(activeBefore)
    if (exe == "") {
        fw := ClickFrontWait(activeBefore, 0)
        activeBefore := fw.hwnd, exe := fw.exe
        if (!IsMacroRunning)        ; 기다리는 동안 작업이 멈춤(Esc 등) -> 누르지 않음
            return false
        if (exe == "") {
            StopForFocusLost(0, true)
            return false
        }
    }
    if !IsBrowserExe(exe) {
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
    ;  - 0.1.1: 앞 창이 '없음'이면 최대 0.5초 기다려 누르기 전 크롬(activeBefore)이 다시 앞인지 봄 (ClickFrontWait)
    if (IsMacroRunning && !WinActive("ahk_id " activeBefore)) {
        nowHwnd := WinActive("A")
        if (ClickFrontExe(nowHwnd) == "") {
            fw := ClickFrontWait(nowHwnd, activeBefore)
            if (fw.back)
                return true
            nowHwnd := fw.hwnd
        }
        if (IsMacroRunning)
            StopForFocusLost(nowHwnd)
        return false
    }
    return true
}

; [앞 창 프로그램 이름] 0.1.1 - 창 번호 -> 프로그램 이름 (0이거나 못 읽으면 "" = '앞 창 없음' - 방금 닫힌 창 등)
ClickFrontExe(hwnd) {
    if !hwnd
        return ""
    try return WinGetProcessName("ahk_id " hwnd)
    return ""
}

; [앞 창 없음 - 잠깐 기다림] 0.1.1 (사용자 선택 2026-11-09) - SafeClick이 앞 창 '없음'을 봤을 때 최대 WaitMs(500)(50ms마다) 기다려 다시 읽음
;  - first: 처음 읽은 앞 창 (0 또는 이름을 못 읽은 창) / backHwnd: 누른 뒤 확인이면 누르기 전 크롬 (0 = 누르기 전 확인)
;  - 끝나는 때: 이름이 읽히는 앞 창이 생김 (누른 뒤 확인이면 그 창이 backHwnd인지로 판정) / 한도 / 작업이 멈춤
;  - 반환 { hwnd, exe, back } - back = 누른 뒤 확인에서 누르기 전 크롬이 다시 앞 / 로그 한 줄 (프로그램 이름만 - 창 제목 없음)
;    · 'CLICK 앞 창 없음(0) -> 120ms 뒤 크롬 다시 앞 - 계속' / '… -> 500ms 동안 없음 - 멈춤' / '… -> 80ms 뒤 다른 창(EXCEL.EXE) - 멈춤'
;    · 누른 뒤 확인은 머리가 'CLICK 누른 뒤 앞 창 없음(0)' / 처음 창이 0이 아니고 이름만 못 읽었으면 '(0)' 대신 '(이름 못 읽음)'
;  - WaitUntil의 단계 통과 기록(WAIT 줄)은 남기지 않음 (위 CLICK 줄 하나로)
ClickFrontWait(first, backHwnd := 0) {
    t0 := A_TickCount, cur := 0, exe := ""
    Seen() {
        cur := WinActive("A"), exe := ClickFrontExe(cur)
        return (exe != "")
    }
    WaitUntil(Seen, WaitMs(500), 50, 3, false)
    if (exe == "")   ; (한도에 닿았거나 작업이 멈춤 - 마지막으로 한 번 더 읽음)
        Seen()
    ms := A_TickCount - t0
    back := (backHwnd && cur == backHwnd)
    head := "CLICK " (backHwnd ? "누른 뒤 " : "") "앞 창 없음(" (first ? "이름 못 읽음" : "0") ") -> "
    if (exe == "")
        Log(head ms "ms 동안 없음 - 멈춤")
    else if (backHwnd ? back : IsBrowserExe(exe))
        Log(head ms "ms 뒤 크롬 다시 앞 - 계속")
    else
        Log(head ms "ms 뒤 다른 창(" exe ") - 멈춤")
    return { hwnd: cur, exe: exe, back: back }
}

; 대상의 누를 점: 스캔 영역의 가운데(cx, cy) / 가운데가 없는 대상(F2 연필 판정 결과 - ref만)은 0, 0 (연필은 점을 쓰지 않는 종류)
;  - SafeClick이 씀 (점검 모드 누르기 판정 Diag.Press도 쓰던 것은 7.5.0에서 점검 모드와 함께 빠짐)
;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 가운데 대신 x·y를 읽던 갈래를 뺌 - 연필 판정 결과가 7.0.3부터 x·y를 담지 않아 닿지 않음)
TargetPoint(t, &x, &y) {
    x := t.HasOwnProp("cx") ? t.cx : 0
    y := t.HasOwnProp("cy") ? t.cy : 0
}

; ##########################################################
; ## [라이브러리 L6] 크롬 UIAutomation 화면 읽기·누르기 엔진 (LogOnce · UIAEl · UIAScan · UIAHelper)
; ##########################################################
;  - v7 (2026-10-23, 3단계 - design_review 2장 B7·B8 / design_uia 2장 / design_core 1.6·5장):
;    · 화면 이름·업무 실측 위치가 없는 범용 엔진만 둠 (2026-10-24 8단계에서 실행 파일 [파트 2]를 통째로 이 라이브러리로 옮김)
;    · 화면 이름·실측 위치가 든 흐름 전용 스캔은 실행 파일 [파트 2] 화면별 스캔 클래스 (design_split 7장)
;    · 엔진은 실행 파일 쪽 이름(화면별 스캔 클래스·흐름 전역)을 쓰지 않음 (MaskDigits·OptGet·GetWinRect 등 라이브러리 공통 함수 + [파트 0] Log만 - Log는 7.5.0부터 실행 파일 쪽)
;  - UIA-v2(Descolada)에서 가져온 것 (명세 2장 5 - 사용자 '추천대로'):
;    ① 상태 값을 목록과 한 번에 받기: 캐시 요청 종류(CacheReq "base"/"state"/"dump") - '패턴 있음' 속성까지 함께 받아 v6의 '패턴 없음 = -1' 판정이 그대로
;       (스위치 stateCacheOK - 개발 PC 크롬 비교 시험(10단계) 전에는 false = 모든 상태 읽기가 실시간, v6와 같음)
;    ② 요소 감싸개(UIAEl)·스캔 결과(UIAScan)·조건/패턴/목록은 ComValue: 다 쓰면 저절로 놓임 (손으로 놓는 ObjRelease 줄이 없음 - 해제 두 번·빠짐 막기)
;       남는 손 해제는 UIAEl.__Delete·UIAEl.Borrow·WakeChromeAccessibility(oleacc 객체 - 검토 지적 #35)뿐
;  - 가져오지 않음: UIA-v2 Click() 순서(실측으로 정한 ClickAction 순서 유지), 기본 시간 한도(옛 3초·5초 - 7.1.0부터 한도 없음), 크롬 깨우기(우리 150ms 한도)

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
    static lastWay   := -1       ; 0.12.0 마지막 Scan이 간 길 (ScanInner·TreeFilled): -1 트리를 읽기 전에 끝남 / 0 받은 요소 5개 이상 / 1 5개 밑이라 단추 확인(FindFirst)으로 찬 화면
                                 ;  / 4 단추가 없어 '찬 화면 판정 조건'으로 다시 세어 찬 화면 (좁힌 조건 - 점검 nr-1) / 2 빈 화면이라 웹 문서에서 읽음 / 3 빈 화면(깨우기만)
                                 ;  - 좁힌 조건 비교·무게 측정이 셈 (값은 lastLen과 같은 한계 - 끼어든 다른 스캔이 바꿀 수 있음)
    static fillCond  := 0        ; 0.12.0 점검 nr-1: 지금 Scan의 '찬 화면 판정 조건' (Scan 다섯째 인자 - 좁힌 조건으로 읽을 때 지금 조건을 넘김 / 0 = 없음) - TreeFilled
    static fillWay   := 0        ;  TreeFilled가 정한 길 (위 lastWay 값 0·1·4·3) / fillN: 그때 센 지금 조건 요소 수 (-1 = 세지 않음·못 셈)
    static fillN     := -1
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
    ;  - "noOff": base에서 30022 화면밖을 뺀 것 - 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 c-1-1)
    ;            요소마다 크롬이 하던 '화면 밖' 계산을 덜음 / 받은 요소의 .Off를 읽지 않는 스캔만 씀 (실행 파일 ScanCsmsResult·ScanCsmsContracts)
    ;            (그래도 .Off를 읽으면 캐시에 없어 실시간으로 넘어감 - 느려질 뿐 값은 맞음, ReadInt)
    ; ----------------------------------------------------------
    static CacheProps(kind) {
        static pBase  := [30005, 30003, 30012, 30022, 30001]
        static pState := [30010, 30036, 30079, 30041, 30086, 30028, 30070, 30102]
        static pDump  := [30031, 30035, 30090, 30043, 30101]
        if (kind == "noOff")
            return [30005, 30003, 30012, 30001]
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

    ; ----------------------------------------------------------
    ; [이름 일부 일치 조건] 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 w-1 B·w-3 A·c-1-2·c-6-1)
    ;  - CondNameHas(낱말*): '이름에 낱말 가운데 하나가 든 요소'만 받는 조건 (CreatePropertyConditionEx = vtable 24, 플래그 2 MatchSubstring을 OR로 묶음 - 대소문자는 가림)
    ;    · 훑는 범위는 같고 크롬이 돌려주는 요소(캐시 값 계산·전달)와 AHK 열거만 줆 / 호출부의 판정 루프는 그대로 (조건은 그 루프가 보는 이름의 상위 집합만)
    ;  - [자가 확인 - 꼭] 처음 쓸 때 HK 자신의 숨은 창(A_ScriptHwnd - 크롬이 아님, 이 프로세스 안)에서 한 번 확인 (SubstrOK):
    ;    창 이름의 가운데 부분으로 '일부 일치'는 맞고 '정확히 같음'·'없는 낱말'은 안 맞아야 통과
    ;    (Windows 10 1809 전처럼 플래그를 모르는 Windows가 조용히 '정확히 같음'으로 돌면 '콜대기'가 '대기'에 안 걸리는 식으로 판정이 조용히 틀어지므로)
    ;  - 확인이 안 되거나 조건을 못 만들면 0 -> 호출부가 지금 조건(CondNameNotEmpty·CondCT)으로 읽음
    ;    = 결정 c33('조건을 못 만들면 전체 스캔으로 대신하지 않음')의 예외 - 메인이 정함 (2026-11-10: 지금 조건은 이미 쓰던 조건이라 결과가 같음, 좁히는 것만 못 함)
    ;  - CondAnd(a, b)·CondOr(조건*): 만든 조건을 묶음 (넘긴 것 중 0이 있으면 0) / 모두 conds에 쥐어 다시 만들지 않음 (열쇠 = 조건 포인터 - 쥔 조건이라 바뀌지 않음)
    ; ----------------------------------------------------------
    static NameHasOK := -1       ; 자가 확인 결과 (-1 아직 / 1 됨 / 0 안 됨 - 이 실행 동안 그대로)
    static SubstrOK() {
        if (this.NameHasOK != -1)
            return this.NameHasOK
        ok := 0
        try {
            el := this.ElementFromHandle(A_ScriptHwnd)
            nm := el ? this.GetBStrProp(el, 23) : ""              ; get_CurrentName (숨은 창 제목 - 'HK.ahk 경로 - AutoHotkey v…')
            if (StrLen(nm) >= 4) {
                part := SubStr(nm, 2, StrLen(nm) - 2)              ; 앞뒤 한 글자씩 뺀 가운데 = 이름의 일부 (이름 전체와는 다름)
                ok := (this.HasMatch(el, 1, this.MakePropCondEx(30005, part, 2))
                    && !this.HasMatch(el, 1, this.MakePropCondEx(30005, part, 0))
                    && !this.HasMatch(el, 1, this.MakePropCondEx(30005, part "§HK없음§", 2))) ? 1 : 0
            }
        }
        this.NameHasOK := ok
        Log("UIA  이름 일부 일치 조건 " (ok ? "씀" : "못 씀 - 지금 조건으로 읽음") " (처음 한 번 HK 숨은 창으로 자가 확인)")
        return ok
    }
    ; 문자열 속성 조건 (CreatePropertyConditionEx - flags 0 정확히 같음 / 2 일부 일치) -> ComValue (실패하면 예외)
    static MakePropCondEx(pid, str, flags) {
        bstr := DllCall("oleaut32\SysAllocString", "WStr", str, "Ptr")
        c := 0
        try {
            v := Buffer(24, 0), NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)   ; VT_BSTR (조건이 값을 베껴 둠 - 아래에서 놓음, CondNameNotEmpty와 같음)
            if (A_PtrSize = 8)
                ComCall(24, this.uia, "Int", pid, "Ptr", v, "Int", flags, "Ptr*", &c)
            else
                ComCall(24, this.uia, "Int", pid, "Int64", NumGet(v, 0, "Int64"), "Int64", NumGet(v, 8, "Int64"), "Int", flags, "Ptr*", &c)
        }
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        if (!c)
            throw Error("이름 조건을 만들지 못함")
        return ComValue(13, c)
    }
    static CondNameHas(words*) {
        if (!this.Init() || !this.SubstrOK() || !words.Length)
            return 0
        key := "has"
        for w in words
            key .= "|" w
        if this.conds.Has(key)
            return this.conds[key]
        cond := 0
        try {
            for w in words {
                c := this.MakePropCondEx(30005, w, 2)
                if (!cond) {
                    cond := c
                } else {
                    o := 0
                    ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)          ; CreateOrCondition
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
    static CondAnd(a, b) {
        if (!a || !b || !this.Init())
            return 0
        key := "and|" a.Ptr "|" b.Ptr
        if this.conds.Has(key)
            return this.conds[key]
        o := 0
        try ComCall(25, this.uia, "Ptr", a, "Ptr", b, "Ptr*", &o)                   ; CreateAndCondition
        return this.conds[key] := (o ? ComValue(13, o) : 0)
    }
    static CondOr(conds*) {
        if (!conds.Length || !this.Init())
            return 0
        key := "or"
        for c in conds {
            if (!c)
                return 0
            key .= "|" c.Ptr
        }
        if this.conds.Has(key)
            return this.conds[key]
        cond := 0
        try {
            for c in conds {
                if (!cond) {
                    cond := c
                    continue
                }
                o := 0
                ComCall(28, this.uia, "Ptr", cond, "Ptr", c, "Ptr*", &o)              ; CreateOrCondition
                if (!o)
                    throw Error("OR 조건을 만들지 못함")
                cond := ComValue(13, o)
            }
        } catch {
            cond := 0
        }
        return this.conds[key] := cond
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
    ;          (덤으로 응답 없는 크롬에 같은 요청을 두 번 보내 기다리던 일이 없어짐 - 0.6.0 전반 점검 D7: 예전 '요청 한도 5초'는 7.1.0부터 없음, 응답이 올 때까지 기다림)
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
        if !this.WokenMap.Has(targetHwnd)                          ; 0.12.0 누수 점검 com-1: 새 화면 창을 적기 전에 이미 없어진 창의 칸을 지움
            this.PruneGone(this.WokenMap)                          ;  (렌더 창은 탭·창이 바뀔 때마다 새 번호라 한 칸씩 늘고 지워지지 않았음)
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
    ;  - fillCond (0.12.0 점검 nr-1): 좁힌 조건(CondNameHas 등)으로 읽을 때 넘기는 '지금 조건' - 받은 요소가 5개 밑이고 단추도 없으면 이 조건으로
    ;    요소가 5개 이상인지 세어 찬 화면인지 정함 (TreeFilled) -> 빈 화면 판정(-1·웹 문서·깨우기)이 지금 조건으로 읽던 0.11.0과 같음
    ;    (앞뒤 값을 쥐었다 되돌림 - 끼어든 다른 스캔이 제 값을 쓰고 끝에 되돌려 놓음)
    ; ----------------------------------------------------------
    static Scan(hwnd, cond, tag := "", kind := "base", fillCond := 0) {
        t := (tag != "") ? tag : "기타"
        prevFill := this.fillCond, this.fillCond := fillCond
        try
            sc := this.ScanInner(hwnd, cond, t, this.KindOf(kind))
        finally
            this.fillCond := prevFill
        if (t == "진단")                                  ; 오류 파일 요소 정보의 다시 읽기 - 결정 읽기 값은 그대로 (G1)
            this.lastLen := sc.n, this.lastHwnd := hwnd  ; 끝에서 한 번에 (도중에 끼어든 다른 스캔이 바꿨어도 이번 결과와 짝을 맞춤)
        else
            this.lastLen := sc.n, this.lastHwnd := hwnd, this.decLen := sc.n, this.decHwnd := hwnd, this.decTag := t, this.decTick := A_TickCount
        return sc
    }
    static ScanInner(hwnd, cond, tag, kind) {
        this.lastWay := -1                                       ; 0.12.0: 트리를 읽기 전에 끝나면 -1 (아래 way)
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
        this.fillWay := (len >= 5) ? 0 : 1, this.fillN := -1
        emptyTree := !this.TreeFilled(root, len, cond)
        way := emptyTree ? 3 : this.fillWay, fullN := this.fillN  ; 0.12.0 lastWay: 0 5개 이상 / 1 단추 확인 / 4 다시 셈 / 3 빈 화면 (2는 아래 웹 문서) / fullN: 렌더 창에서 센 지금 조건 수 (nr-1)
        if (emptyTree) {
            ; [c31 두기] 렌더 창이 비었으면 최상위 창 안의 웹 문서를 같은 조건으로 읽음 (빈 트리 기준을 통과할 때만 채택)
            ;  - 렌더 창을 읽은 경우만 (렌더 창이 없어 넘겨받은 창을 읽었으면 최상위 창 = 그 창이라 생략)
            topHwnd := this.TopOf(hwnd)
            renderLen := len
            if (targetHwnd != topHwnd && this.UseTopDoc(topHwnd, cond, &root, &arr, &len, kind)) {
                emptyTree := false                               ; 실제로 읽은 루트(웹 문서)가 빈 트리 기준을 통과함 -> 정상 스캔
                way := 2
                if !this.TopReadMap.Has(topHwnd) {
                    this.PruneGone(this.TopReadMap)              ; 0.12.0 누수 점검 tm-1: 새 칸을 넣기 전에 이미 닫힌 창의 칸을 지움 (닫힌 크롬 창마다 한 칸씩 남던 것)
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
        n := (emptyTree && len == 0 && fullN <= 0) ? -1 : len   ; (0.12.0 nr-1: 좁힌 조건 읽기에서 지금 조건 요소가 1~4개면 0 - 0.11.0도 그 요소를 읽어 판정함)
        this.lastWay := way
        return (len > 0) ? UIAScan(root, arr, n, (kind == "state" || kind == "dump")) : UIAScan(0, 0, n)   ; (0.12.0 c-1-1: 상태 캐시 표시는 state·dump만 - noOff는 base처럼)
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
    ;  - 크롬을 다시 띄우거나 새 창이 열려 최상위 창 핸들이 바뀌면 Map에 없으므로 자연히 처음부터 다시 판정 (0.12.0부터 새 칸을 넣기 전에 닫힌 창 칸을 지움 - PruneGone, 누수 점검 tm-1 · 점검 g-3)
    ;  - 지금 두 길 유지. '한 길로'(처음부터 웹 문서만 읽기, 약 120줄 줄어듦)는 업무 PC 실측(design_uia 7장 M1) 뒤 다시 정함
    ; ----------------------------------------------------------
    static TopReadMap := Map()

    ; [없어진 창 칸 지우기] 0.12.0 (누수 점검 com-1·tm-1 - 메인 2026-11-10): 창 번호를 열쇠로 쥔 Map(WokenMap·TopReadMap)에서 이미 닫힌 창(IsWindow 거짓)의 칸을 지움 -> 지운 수
    ;  - 새 칸을 넣기 전에만 부름 (보통 칸이 몇 개라 IsWindow 몇 번 - 가벼움) / 열거하는 동안 지우지 않고 모아 둔 뒤 지움
    ;  - 다른 스레드가 먼저 지웠을 수 있어 try (ForgetTopDoc과 같음) / 닫힌 창 번호를 Windows가 새 창에 다시 주면 그 칸은 남음 (작음 - 다음 새 칸 때 다시 봄)
    static PruneGone(m) {
        gone := []
        for h in m
            if !DllCall("IsWindow", "Ptr", h)
                gone.Push(h)
        for h in gone
            try m.Delete(h)
        return gone.Length
    }

    ; 받은 목록이 '비지 않았는지' (= 빈 트리가 아님 - 기존 판정 기준 그대로, 검토 지적 #30·#31에 함수로 묶음)
    ;  - 요소 5개 이상이면 찼음 / 5개 미만이면: 조건 스캔은 그 루트(el) 하위에 단추(50000)가 하나라도 있으면 찼음
    ;    (필터 스캔은 결과가 적은 게 정상일 수 있음 -> 단추가 있으면 '접근성 켜짐'으로 봄)
    ;  - el은 실제로 읽은 루트 (렌더 루트 또는 웹 문서) -> 최상위 창 루트의 크롬 자체 단추에 속지 않음
    ;  - 0.12.0 점검 nr-1: 좁힌 조건으로 읽은 스캔(Scan 다섯째 인자 fillCond)은 단추도 없으면 '지금 조건'으로 요소 수를 셈 (CountOf -> fillN)
    ;    -> 찬 화면 = '지금 조건 5개 이상 또는 단추 있음' = 지금 조건으로 읽던 0.11.0의 판정과 같음 (좁힌 결과 ⊂ 지금 조건 결과라 '좁힌 5개 이상'은 이미 그 안)
    ;    · 빈 화면이어도 지금 조건 요소가 1~4개면 ScanInner가 -1(판정 불가) 대신 0(정상인데 맞는 요소 없음) - 0.11.0도 그 1~4개를 읽어 판정했음
    ;    · 단추가 있는 보통 화면은 예전처럼 FindFirst 한 번 / 단추가 없는 드문 화면만 개수 세기(캐시 없는 FindAll) 한 번 더
    ;    · ('이름 있는 요소가 하나라도'(FindFirst)만 보면 1~4개뿐인 거의 빈 화면(로딩 중)을 찬 화면으로 봐 0.11.0과 달라짐 - 그래서 개수를 셈)
    ;  - fillWay: 정한 길 (lastWay 값 - 1 단추로 찬 화면 / 4 다시 세어 찬 화면 / 3 빈 화면 / 0 5개 이상 - 부르는 쪽 ScanInner가 먼저 0·1로 둠)
    static TreeFilled(el, n, cond) {
        if (n >= 5)
            return true
        if (cond && this.HasMatch(el, 4, this.CondCT(50000)))
            return true
        if (this.fillCond) {
            this.fillWay := 4, this.fillN := this.CountOf(el, this.fillCond)
            if (this.fillN >= 5)
                return true
        }
        this.fillWay := 3
        return false
    }
    ; 조건에 맞는 하위 요소 수 (FindAll = vtable 6 - 캐시 없이 개수만 / 못 읽으면 -1)
    static CountOf(el, cond) {
        a := 0
        if (el && cond)
            try ComCall(6, el, "Int", 4, "Ptr", cond, "Ptr*", &a)          ; FindAll(TreeScope_Descendants=4)
        if (!a)
            return -1
        arr := ComValue(13, a)
        return this.ArrLen(arr)
    }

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
    ;    - x, y: 안쪽 요소를 고를 점 (InnerTarget - SafeClick이 요소 가운데 TargetPoint)
    ;    - 반환: 보낸 동작 이름 / "" = 못 함 (why: 못 한 이유 - 요소 종류 번호만, 이름·값 없음)
    ;    - v7: via(어느 길로 눌렀는지)·gone(사라짐 - 다시 찾기용) 출력을 뺌 (쓰던 곳이 없어짐 - c10·c13)
    ;    - (7.5.0: 점검 모드용 dry 인자('누르지 않고 동작 이름만')를 점검 모드와 함께 뺌)
    static ClickElement(el, x, y, &why := "") {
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
            try {
                ComCall(3, pat)                                     ; Invoke
                return "Invoke"
            }
        }
        if (!direct.Has(ct) && (inner := this.InnerTarget(el, x, y))) {
            how := this.ClickAction(inner)
            if (how != "")
                return how
        }
        how := this.ClickAction(el, &w2)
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
    static ClickAction(el, &why := "") {
        static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
        why := ""
        ct := 0
        try ComCall(21, el, "Int*", &ct)                            ; get_CurrentControlType
        if (ct == 50004) {
            try {
                ComCall(3, el)                                      ; IUIAutomationElement::SetFocus
                return "포커스"
            }
            return ""
        }
        Call3(id, name) {                                           ; 패턴 메서드 vtable 3 하나 부르기
            if !(p := UIAHelper.Pat(el, id))
                return ""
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
                    try {
                        ComCall(3, p)
                        return "Expand"
                    }
                } else if (st == 1 || st == 2) {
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
    ;      (응답 없는 크롬에 스캔을 다시 보내 멈춤 안내·클립보드 복원이 늦어지지 않게 - 검토 지적 #15·#40 / 0.6.0 전반 점검 D7: UIA 호출 시간 한도는 7.1.0부터 없음 -
    ;       응답 없는 크롬이면 끝날 때까지 기다리므로, 이 '직전 읽기가 실패면 생략' 규칙만 진단 스캔을 막음)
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
    ; 실시간 읽기 한 번(t0부터)이 1초를 넘었으면 남은 실시간 읽기를 모두 그만 (응답 없는 창 - 호출마다 응답이 올 때까지 기다림, 7.1.0부터 호출 시간 한도 없음 - 0.6.0 전반 점검 D7)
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
        if (this.dumpUntil)                                     ; 시간 한도는 스캔 뒤부터 (0.6.0 전반 점검 D7: 스캔 자체에는 시간 한도가 없음 - 7.1.0부터 UIA 호출 한도를 쓰지 않아 응답 없는 크롬이면 끝날 때까지 기다림 / 직전 읽기 실패면 위 '진단 생략')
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
; ## [라이브러리 L7] 설정 읽기 틀 (ConfigFile - 바뀐 때만 읽기) · 설정 값 한 줄 바꾸기 (IniTextEncode/Decode · IniFieldsPack/Unpack)
; ##########################################################

; ==========================================================
; [설정 관리 (ConfigFile)] 제품매핑 / 이력셋 / 증상목록 / 발송문구 / [옵션] 공통 처리
;  - 0.1.0 (2026-11-06 사용자 '설정 창 하나로 모든 설정 · 설정.txt는 없는 파일' - 실행 파일 0.6.0): 설정 원본을 파일 경로 대신 '원본 함수(srcFn)'로 받음
;    · srcFn.Call(구역 이름) -> { text: 구역 값(글 또는 줄 배열 - parseFn이 아는 모양), stamp: 바뀜 표시 글 }
;      (실행 파일: HK_config.ini에 설정 창에서 고친 값이 있으면 그 값, 없으면 스크립트 안 기본값 / stamp = 설정 세대 번호 - 저장 때만 바뀜)
;    · 예전(0.0.1): 같은 폴더 HK_설정.txt를 파일 수정 시각+크기로 다시 읽음 (0.1.0: 그 파일은 어디서도 읽지 않음 - 읽기 도우미 ReadTextAuto·SafeGetFileStamp·ExtractSettingsSection을 뺌)
;    · 0.1.0 전반 점검 A5 (사용자 2026-11-07 '추천대로'): '구역 없음' 갈래(found·emptyFn·optional·missText)와 opts를 뺌
;      (원본이 스크립트 안 기본값이라 구역이 빠질 수 없음 - 쓰이지 않던 틀 / 로그·안내 이름은 늘 "설정 [구역 이름]")
;  - stamp가 지난번과 같으면 해석·적용을 하지 않음 (원본 함수는 먼저 부름) / srcFn이 오류를 내면 false (직전 값 그대로)
;  - 구역 값을 parseFn에 넘김 -> { data, warnings } 반환, applyFn이 전역 변수에 반영 (true면 '읽음'으로 기억 / false면 다음 호출에 다시 읽음 - 예: 증상목록이 비어 있음)
;  - 형식이 잘못된 값은 실행 로그에 기록 (내용이 바뀔 때까지 1회) + ConfigNotice.AddWarnings ([파트 3] 함수 - 0.6.0부터 확인창 없이 할 일 없음)
;  - 사용: Configs.Product.Load() 등 (실행 파일은 시작 때와 설정 창 [저장] 때만 부름)
; ==========================================================
class ConfigFile {
    __New(srcFn, section, parseFn, applyFn) {
        this.srcFn     := srcFn
        this.section   := section      ; 구역 이름 (예: "제품매핑")
        this.label     := "설정 [" section "]"   ; 로그·안내용 이름
        this.parseFn   := parseFn
        this.applyFn   := applyFn
        this.stamp     := ""
        this.loaded    := false
        this.warnedKey := ""           ; 마지막으로 경고를 알린(로그) '스탬프 + 경고 내용' (같은 내용이면 다시 알리지 않음)
    }

    ; 반환: 이번 호출에서 다시 읽었으면 true (바뀜 없음·원본 오류는 false)
    Load() {
        try src := this.srcFn.Call(this.section)
        catch
            return false
        if !IsObject(src)
            return false
        stamp := src.HasOwnProp("stamp") ? String(src.stamp) : ""
        if (stamp != "" && stamp == this.stamp && this.loaded)
            return false
        res := this.parseFn.Call(src.text)
        if (this.applyFn.Call(res.data)) {
            this.stamp  := stamp
            this.loaded := true
        }
        ; 적용 실패(예: 증상목록이 비어 있음)로 매 호출마다 다시 읽더라도 알림은 내용이 바뀔 때까지 1회만 (기준: 스탬프 + 경고 내용)
        if (res.warnings.Length) {
            wText := ""
            for w in res.warnings
                wText .= "|" w
            if ((stamp "|" wText) != this.warnedKey) {
                this.warnedKey := stamp "|" wText
                for w in res.warnings
                    Log("CFG  " this.label ": " w)
                ConfigNotice.AddWarnings(this.label, res.warnings)   ; [파트 3] 함수 (0.6.0부터 할 일 없음 - 예전 확인창)
            }
        }
        return true
    }
}

; ----------------------------------------------------------
; [설정 값 한 줄로 바꾸기] 0.1.0 - 여러 줄 문구(이력셋·발송문구 등)를 설정 파일(ini)의 'key=값' 한 줄에 넣을 수 있게 (순수 함수 - 시험 t12)
;  - \ -> \\ / 줄바꿈(CRLF·CR·LF) -> \n / 탭 -> \t / " -> \q / ' -> \a / | -> \p (IniFieldsPack 칸 나눔) / 맨 앞·맨 끝 빈칸 -> \s (빈칸마다)
;  - 까닭: ini 읽기(IniRead)가 값의 앞뒤 빈칸과 양 끝 따옴표를 지움 (Windows INI 함수 동작 - 개발 PC t12에서 확인) / 줄바꿈은 줄 형식을 깸
; ----------------------------------------------------------
IniTextEncode(s) {
    s := StrReplace(String(s), "\", "\\")
    s := StrReplace(s, "`r`n", "`n")
    s := StrReplace(s, "`r", "`n")
    s := StrReplace(s, "`n", "\n")
    s := StrReplace(s, "`t", "\t")
    s := StrReplace(s, '"', "\q")
    s := StrReplace(s, "'", "\a")
    s := StrReplace(s, "|", "\p")
    body := Trim(s, " ")
    if (body == "") {                         ; 모두 빈칸 (또는 빈 값)
        out := ""
        Loop StrLen(s)
            out .= "\s"
        return out
    }
    pre := "", post := ""
    Loop StrLen(s) - StrLen(LTrim(s, " "))
        pre .= "\s"
    Loop StrLen(s) - StrLen(RTrim(s, " "))
        post .= "\s"
    return pre body post
}

; [설정 값 풀기] 0.1.0 - IniTextEncode의 반대 (줄바꿈은 LF 하나 `n) / 모르는 '\글자'는 그대로 둠 (순수 함수 - 시험 t12)
IniTextDecode(s) {
    s := String(s)
    if !InStr(s, "\")
        return s
    out := "", i := 1, n := StrLen(s)
    while (i <= n) {
        c := SubStr(s, i, 1)
        if (c == "\" && i < n) {
            d := SubStr(s, i + 1, 1)
            switch d, true {
                case "\": out .= "\"
                case "n": out .= "`n"
                case "t": out .= "`t"
                case "q": out .= '"'
                case "a": out .= "'"
                case "p": out .= "|"
                case "s": out .= " "
                default:  out .= c d
            }
            i += 2
            continue
        }
        out .= c
        i++
    }
    return out
}

; [여러 칸을 한 값으로] 0.1.0 - 칸 배열 -> 칸마다 IniTextEncode 후 '|'로 이음 (칸 안의 '|'는 \p라 나눔과 섞이지 않음 / 순수 함수 - 시험 t12)
IniFieldsPack(fields) {
    s := ""
    for f in fields
        s .= (A_Index > 1 ? "|" : "") IniTextEncode(f)
    return s
}

; [한 값을 여러 칸으로] 0.1.0 - IniFieldsPack의 반대 -> 칸 배열 (빈 값이면 빈 칸 1개)
IniFieldsUnpack(s) {
    out := []
    for f in StrSplit(String(s), "|")
        out.Push(IniTextDecode(f))
    return out
}

; ##########################################################
; ## [라이브러리 구역 끝] 0.8.0 - 여기까지 예전 hk_lib_v7.ahk (위 '## [라이브러리 구역]' 머리 참고)
;  - 예전 #Include 바로 뒤의 [판 확인](라이브러리 판이 HKLibWant와 다르면 시작하지 않고 다시 붙일 파일 안내 - HKLibFixFile)은 뺌 (두 파일이라 있던 장치 - 원문은 git v0.7.0의 이 자리)
; ##########################################################

; ---------- [엔진 스위치] (라이브러리 구역 뒤 - 엔진의 스위치 값을 구역 밖 여기서 정함) ----------
;  - 최적화 ENG-7 (2026-10-24): 상태 캐시 스위치(UIA-v2 ① - 서랍 목록 행 선택 상태를 스캔 캐시에서 읽음)는 여기 한 곳에서만 정함 (라이브러리 기본값 false)
;    · 켜려면 여기만 true로 (라이브러리 구역의 기본값 줄은 그대로)
;    · ① 상태 캐시 비교 시험(tests\uia_cache_test_v7.ahk - 점검 모드 E0-3은 7.5.0에서 점검 모드와 함께 빠짐)이 '다름 0'일 때만 켬
UIAHelper.stateCacheOK := false

; ==========================================================
; [전역 변수 - 최상단 일괄 선언 (슈퍼글로벌)]
;  - 라이브러리 함수가 쓰는 전역(IsMacroRunning·MacroName·MacroStep·LastPasteTick·WaitScale·StepLogOn)과 초기값 자리만 구역에 있는 TargetChromeHwnd·SoftphoneChromeHwnd(0.9.0부터 구역은 쓰지 않음 - 창 찾기는 구역 밖 [창 자동 등록])는
;    라이브러리 구역 맨 위에서 초기값을 줌 -> 구역 밖에서 'global 이름 := 값'으로 다시 쓰지 않음 (함수 안 'global 이름'으로 값만 바꿈)
;  - [파트 0]이 쓰는 전역(LogDir·LogEnabled·BgStopNote·IsConfirming·TipSeq 등 12개 - 0.6.0 A7에서 StopFactsFn을 뺌)은 맨 위 [화면 글·기록 전역] (7.5.0 - 라이브러리 구역 위)
; ==========================================================

; 외부 데이터 파일 경로 (Rule 6: 데이터와 로직의 철저한 분리)
;  - 7.8.0 (사용자 2026-11-02): 업무.txt 경로(WorkFilePath)·파일 이름(WorkFileName·WorkFileNameNoExt) 전역을 뺌 (F1 메모장 기록·F2 3차 찾기를 뺌)
;  - 0.6.0 (사용자 2026-11-06 '설정 창 하나로 모든 설정 · 설정 파일을 많이 만들지 않게 · 이제 설정.txt는 없는 파일'):
;    설정은 '스크립트 안 기본값 + 설정 창에서 고친 값(HK_config.ini)'뿐 - HK_설정.txt는 어디서도 읽지 않음 (옛 SettingsFile 전역을 뺌)
;    · HK_config.ini 하나에 모두: [HUD] 모양·위치 / [Option] 화면·동작 값 / [Product]·[Symptom]·[History]·[Send] 고친 목록·문구 / [Session] 상담 기억값 / [Stop]
;    · 전역 이름 HudIniFile은 그대로 둠 (배포본_만들기.ps1 실사용판 기계 검사가 'IniWrite·IniDelete 대상 HudIniFile'만 받음 - 예전 hud_config.ini)
;    · 옛 hud_config.ini는 HK_config.ini가 없을 때 시작에서 한 번 옮겨 담고 지우지 않음 (SettingsMoveOldIni - [파트 3])
global HudIniFile           := A_ScriptDir "\HK_config.ini"   ; 0.6.0: 모든 설정·상태 파일 (IniWrite가 처음 만들 때 UTF-16 - 한글 그대로)
global OldHudIniFile        := A_ScriptDir "\hud_config.ini"  ; 0.5.0까지의 상태 파일 (읽기만 - 옮겨 담을 때)
global SettingsGen          := 1      ; 0.6.0 설정 세대 번호 - 설정 창 [저장] 때 +1 (ConfigFile이 이 값이 바뀌었을 때만 다시 읽음 - 세션 저장으로 파일이 바뀌어도 다시 읽지 않음)

; [단계별 실행 로그] logs\auto_YYYYMMDD_v버전.log (14일 보관 - 로그 폴더·켜기 표시 LogDir·LogEnabled는 맨 위 [화면 글·기록 전역] - 7.5.0)
;  - 파일 이름에 버전(ScriptVersion)을 넣음 (2026-10-22 사용자 요청 - 버전별로 로그를 나눠 어느 판의 기록인지 바로 보이게)
;  - 켜기·끄기·보관일은 설정 창 동작 탭 고급 ([Option] 로그·로그보관일 - ApplyOptions / 0.6.0: 옛 hud_config.ini [Debug] Log=0은 옮길 때 [Option] 로그=끄기로)
global LogKeepDays          := 14   ;@실사용 빼기 - 로그 보관 일수 (기본 14 - [옵션] 로그보관일 / 시작할 때와 켜 둔 채 날짜가 바뀔 때 CleanupOldLogs가 씀 - 0.12.0 LogToFile)

; [계약번호 유효성 패턴] 정확히 8자리 숫자 + 0으로 시작 불가 (국내 전화번호는 항상 0으로 시작하므로 원천 배제)
;  - 7.0.3 (사용자 2026-10-26 '계약번호는 꼭 8자리'): 예전 7~10자리("^[1-9]\d{6,9}$")에서 8자리로 좁힘 (F2 셀·클립보드 찾기도 8자리)
global ContractNoPattern    := "^[1-9]\d{7}$"
global DummyContractNo      := "12345678"

; 설정 읽은 결과 (ConfigFile이 설정 세대가 바뀌었을 때만 다시 읽어 갱신 - 시작 때 기본값 또는 HK_config.ini 고친 값)
global ProductMap           := Map()
global HistoryTemplates     := Map()
; (0.6.0 사용자 요청 2026-11-07 '기본 검색어 항목 삭제. 못 읽으면 오류 표시': 제품군을 못 읽었을 때 쓰던 검색어 전역 DefaultSearchTerm·[옵션] 기본검색어를 뺌 - F2가 '제품군 못 읽음'으로 멈춤)
global Configs              := ""   ; 시작 초기화에서 ConfigFile 5개 등록 (Option / Product / History / Symptom / Send - 원본은 SettingsSrc)
global OptCurrent           := Map()  ; 0.6.0 지금 적용된 [옵션] 값 (ApplyOptions가 넣음 - 설정 창이 열 때 칸 값으로 씀, 없는 키 = 기본값)
global AgentName            := ""     ; 0.6.0 상담사 이름 ([옵션] 상담사 - 발송문구 {상담사} 자리 / 비어 있는데 {상담사}가 있으면 F3가 입력 전에 멈춤)
global PayLineText          := "{제품군} 납부방법 변경 완료 하였습니다."   ; 0.6.0 F3 [F2]·[F4]가 본문 첫 줄 뒤에 넣는 줄 ([옵션] 납부방법줄 - {제품군} = 제품군)
global RecallLine           := "[재통화] {오늘} 고객요청"   ; 0.10.0 Shift+F4 재통화 문구 ([옵션] 재통화문구 - 이력셋 윗줄, {오늘} = MM/dd / 빈 값 = 이력셋만 - RecallPasteText)
; [옵션] v7 새 키 (2026-10-23 사용자 답 - 결정 c1 '두기 + 새 키 4개' / 처음 값 = 지금 동작 = OptionSpecs 기본값과 같게 둘 것)
;  - 대기배율(WaitScale)은 조건 대기 도우미가 쓰므로 라이브러리 전역 (라이브러리 구역 맨 위)
global StaleRecheckSec      := 10            ; [옵션] 재확인초 - F1 통화 뒤 직전 고객 화면 재확인 시간 (초, 3~30 / 쓰는 곳은 F1 5단계)
global CsmsLookupOn         := true          ; [옵션] CSMS조회 - F1 끝 CSMS 전화번호 조회 (끄기 = 2번 탭 이동까지만 / 쓰는 곳은 F1 5단계)
global F3ResultTarget       := "기타_기타"   ; [옵션] 처리결과 - F3가 고르는 처리결과 항목 이름 ("" = 그 단계 건너뜀 / 쓰는 곳은 F3 7단계)

; 팝업 및 워크플로우 컨텍스트 (단일 PopupManager 클래스로 팝업 상태 통합 관리)
global PrevHwnd               := 0    ; F4 이력셋 팝업·물결 키 메뉴(7.6.0 변수)를 열 때의 작업 창 (이력셋·변수 붙여넣기 공통 - v5의 VarPrevHwnd는 항상 같은 값이라 합침)
global Step3Context           := {}

; [상담 세션 전역 변수]
global CurrentCustomerName  := ""  ; 고객명
global CurrentPhoneNumber   := ""  ; 인입번호
; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: ARS 구분 전역(CurrentArsType)을 뺌 - 저장만 하고 읽는 곳이 없었음)
;  -> 7.6.0 (사용자 2026-10-27): HUD 첫 줄 '인입유형'으로 다시 둠 (아래 [HUD 새 값])
global CurrentContractNo    := ""  ; 계약번호
global CurrentProductGroup  := ""  ; 제품군
; 생년월일 - 7.3.0 (사용자 2026-10-27): F1이 CSMS 고객 목록에서 읽은 '생년월일/사업자번호' (사업자번호일 수 있음 - 물결 키 메뉴 '생년월일' 줄이 붙임, 7.5.0까지는 F4 변수 줄)
;  - 이름·전화번호처럼 HK_config.ini [Session] (0.6.0 전 hud_config.ini)에 저장·복원 / 새 통화(ForgetPrevContract)·변수삭제(ResetSessionVariables) 때 지움
;  - 로그·오류 파일에 남기지 않음
;  - 0.10.0 (사용자 2026-11-10): HUD 칸에는 안 보임 (CSMS 줄 맨 끝은 계약종료일) - 10자리(사업자번호)면 HUD CSMS 이름을 사업자 하늘색으로 (HudRows·HudBirthView) / 물결 메뉴 [F5]는 그대로
global CurrentBirthDate     := ""
; [HUD 새 값] 7.6.0 (사용자 2026-10-27) - HUD 3줄·물결 키 메뉴가 보여 주고 붙이는 값 (7.8.0부터 업무.txt 기록은 뺌 - 고객정보는 HUD에만)
;  - HK_config.ini [Session]에 저장 (7.8.0 점검 f11부터 - 7.7.x까지는 저장하지 않아 F12·비상 중지 뒤 빈칸 '-') / 변수삭제(ResetSessionVariables)로 지움
;  - 로그·툴팁·오류 파일에는 값 대신 항목 이름·글자 수만
;  - CurrentArsType: F1이 1번 탭에서 이름·전화번호와 함께 읽는 'ARS 구분' (예: 렌탈해지) -> HUD '인입' 줄 셋째 칸
;      F1 고객정보 추출이 성공할 때 이름·전화번호와 함께 넣음
;  - CurrentCsmsName·CurrentCsmsKind·CurrentCsmsAddr: F1 CSMS 결과의 이름 / 결과가 나온 연락처 종류('계약자'·'실사용자') / 주소(계약 목록 '실사용자' 묶음의 '주소' 칸)
;      (이름·주소는 한 줄로 고른 값 - OneLineText) -> HUD 'CSMS' 줄·'주소' 줄, 물결 메뉴 [F3] CSMS 이름·[F7] 주소 (0.0.1 전 [F6])
;      F1 고객정보 추출을 시작할 때 비움(ForgetCsmsInfo - 앞 고객 값이 새 인입 줄과 함께 보이지 않게) -> CSMS 결과가 나오면 넣음
;  - CurrentCsmsPhone: 0.0.1 (사용자 2026-11-02) F1 CSMS 결과가 나오면 CSMS 화면 오른쪽 고객 정보 '휴대폰번호' 묶음의 번호 = 계약자 전화번호 (숫자만 - CurrentPhoneNumber와 같게)
;      (사용자 '그게 계약자 전화번호야' - 계약자·실사용자 어느 쪽으로 찾았든 넣어 둠 / 결과 없음·라벨만·서로 다른 번호 2개 이상이면 빈 값
;       / 점검 gap-1: 묶음이 이 고객 것이 확실한 길(묶음 번호 = 조회 번호, 또는 계약자 결과 없음 뒤 실사용자 다시 조회)에서만 - CsmsSearchPhone)
;      -> HUD 'CSMS' 줄 이름 옆에 하이픈 모양(HudPhone)으로 - '실사용자' 결과이거나, 0.10.0부터 계약자·종류 모름이라도 인입번호와 다르거나 인입번호가 비었으면 보임
;         (같으면 계약자는 숨김 / 두 번호가 모두 있고 다르면 노랑 - HudRows·HudPhoneShow·HudPhonesDiffer) / 물결 메뉴 [F4] 계약자 전화번호 (숫자 그대로 붙임)
;      CurrentCsmsAddr와 같은 때 비우고·저장함 (ForgetCsmsInfo·변수삭제·상태 파일 'CsmsPhone')
;  - CurrentContractEnd: 0.10.0 (사용자 2026-11-10 'HUD 생년월일·사업자번호 자리에 계약종료일' · '주소와 같은 계약') F1 CSMS 결과·Shift+F1 CSMS 읽기의 계약 목록 '계약종료일'
;      (주소를 고른 계약과 같은 계약 - FlowScan.ScanCsmsResult endDate, 보이는 그대로 예 2027-03-31) -> HUD 'CSMS' 줄 맨 끝 '2027-03-31' (HudRows - 0.11.0부터 앞 글자 '종료 ' 없음)
;      CurrentCsmsAddr와 같은 때 넣고(CsmsSetInfo)·비우고(ForgetCsmsInfo·변수삭제)·저장함 (상태 파일 'CsmsEnd') / 물결 메뉴 줄은 없음 (HUD 칸을 누르면 복사)
global CurrentArsType       := ""
global CurrentCsmsName      := ""
global CurrentCsmsKind      := ""
global CurrentCsmsAddr      := ""
global CurrentCsmsPhone     := ""
global CurrentContractEnd   := ""
;  - CurrentArsVerified: 7.6.0 H7 (사용자 2026-10-27) - F1이 ARS 본인확인 문구를 본 고객이면 true -> HUD '인입' 줄 이름 뒤 '(확인)'
;      (0.0.1 사용자 2026-11-02: 인입 이름 부분을 빨간 글자로 - HudRows 칸(cells)의 color·HudLayout / 0.6.0 B5: 옛 색 조각 parts는 뺌)
;      (ExtractCustomerInfo의 verified - ARS 본인확인 문구가 보였는지) / F1 추출 성공 때 이름과 함께 정함 / HUD 표시만 (물결 메뉴 [F1]로 붙는 이름은 이름만)
global CurrentArsVerified   := false
; [통화 연결 때 '이전 고객 화면' 판단 기준] (빠른 모드 F1에서 화면 번호가 이 값들과 같으면 아직 이전 고객으로 보고 추출하지 않음)
;  - LastRecordedPhone: 마지막으로 F1이 추출한 인입번호 - 변수삭제(ResetSessionVariables)로 지우지 않음 (상태 파일에 유지)
;      (이름은 업무.txt에 기록하던 때(7.7.x까지) 그대로 둠 - 7.8.0부터 뜻은 '마지막으로 추출해 HUD에 넣은 번호')
;  - CallWaitBasePhone: F1 콜대기를 누르기 직전 상담 창에 보이던 인입번호 (1번 탭이 앞에 있을 때만 읽힘 / 추출 성공 시 비움)
global LastRecordedPhone    := ""
global CallWaitBasePhone    := ""

; 클립보드 원본 백업 (F2 1부 -> 2부 구간 유지 및 F3 무손실 복원용)
global Step3ClipBak         := ""
global Step3ClipBakAll      := ""   ; 텍스트가 없는 클립보드(이미지 등)일 때만 바이너리 백업
global Step4ClipBakText     := ""
global Step4ClipBakAll      := ""
; [눌러 둔 키 떼기] 스크립트가 키를 누른 채 잠깐 기다리는 동안(F2 CSMS 표 오른쪽 칸 이동 40ms) 그것을 떼는 함수
;  (예전 SafeClick 마우스 누름 85ms에도 썼으나 백그라운드 클릭으로 바꾸며 마우스 누름은 없어짐)
;  - 그 사이 비상 중지되면 끊긴 스레드가 다시 실행되지 않아(새로고침 대기) 떼는 입력이 영영 안 나감 -> EmergencyStopMacro가 새로고침 전에 대신 실행
;  - 평소에는 "" (누르기 직전에 넣고 뗀 직후 비움)
global PendingRelease       := ""

; 실시간 미니 HUD
global HudGui               := ""
global HudRowCtrls          := []    ; 7.6.0: HUD 줄마다 [라벨 글 칸, 값 글 칸, 값 칸 글색(H3), 라벨 글색(7.7.0), 색 조각 글 칸 배열·그 글색 배열(0.0.1)] (HudLayout이 줄 수만큼 만듦 - 예전 글 칸 하나 HudTextCtrl 대신)
global HudWidth             := 440   ; 7.6.0: HUD 너비 (논리 px - 높이는 줄 수·주소 줄 바꿈에 따라 HudLayout이 정함) / 7.7.2: 글자 크기 10 기준 440 -> CreateHudGui가 글자 크기 비율로 정함
global HudFontSize          := 14    ; 7.7.2 (사용자 2026-11-02 'HUD 크기·글자 크기 키움' - 1.4배): HUD 글자 크기 기본값 (예전 10 / 0.6.0: 설정 창 화면 탭 값(HudFontUser)이 있으면 그 값)
global HudFontNow           := 14    ; 지금 HUD를 만든 글자 크기 (HudLayout이 글꼴·여백·라벨 칸을 이 비율로 - 설정 창 미리 보기·[저장]·[취소]가 HudApplySize로 바꿈)
global HudAlphaDef          := 225   ; 0.6.0 HUD 불투명도 기본값 (7.6.0 H1 사용자 2026-10-27: 170 -> 225, 팝업과 같음 - 흰 글이 덜 비쳐 진하게 보이게)
global HudAlpha             := 225   ; 지금 HUD 불투명도 (CreateHudGui·SetHudVisible / 0.6.0: 설정 창 화면 탭 값(HudAlphaUser)이 있으면 그 값 - 예전 [옵션] HUD투명도는 뺌)
; 0.1.0 (사용자 2026-11-02 'HUD 칸을 누르면 클립보드로 · 투명도 슬라이드 · 클릭 통과 단추'): HUD 칸 복사 ([파트 5] 머리 주석) / 0.6.0: 설정은 통합 설정 창 화면 탭 ([파트 5-1])
global HudAlphaUser         := 0     ; 설정 창에서 고른 투명도 (HK_config.ini [HUD] Alpha, 60~255 - 0 = 없음 -> 기본 225)
global HudClickThrough      := false ; HUD 클릭 통과 (켜면 HUD를 눌러도 뒤 창이 눌림 - HK_config.ini [HUD] ClickThrough, 기본 꺼짐)
global HudCellMap           := []    ; HUD 줄마다 칸 자리 (HudLayout이 그릴 때 기억 - 누른 칸 찾기 HudCellHit)
global HudInPrev            := false ; 0.6.0 UI/UX H1 (사용자 선택 2026-11-07): '인입' 줄 값이 앞 고객 것 (F1 시작에 켜고 기록 성공·변수삭제에 끔 - 저장하지 않아 F12·다시 켜면 꺼짐)
global HudClickBar          := ""    ; 0.6.0 UI/UX H3: 클릭 통과일 때 HUD 왼쪽 끝 세로 띠 (CreateHudGui가 만듦)
global HudPress             := { on: false, cap: false, cx: 0, cy: 0, up: 0 }   ; HUD를 누른 채인지·잡았는지(SetCapture)·누른 자리(HUD 안쪽 실제 px)·뗐는데 뗌 메시지가 안 온 횟수 (OnHudLButtonDown·HudPressTick)
; 0.3.0 (사용자 2026-11-06 'HUD 크기 조절이나 글자 크기 변경' - '글자 + HUD 너비 따로'): 글자 크기·너비 (0.6.0부터 설정 창 화면 탭)
global HudFontUser          := 0     ; 설정 창에서 고른 글자 크기 (HK_config.ini [HUD] FontSize, 8~24 - 0 = 없음 -> 기본 14)
global HudWidthPct          := 100   ; 지금 HUD 값 칸 너비 배율 % (70~200 - 100 = 그 글자 크기의 7.7.2 너비)
global HudWidthUser         := 0     ; 설정 창에서 고른 너비 배율 (HK_config.ini [HUD] WidthPct, 70~200 - 0 = 없음 -> 100)
global HudHiddenByUser      := false ; 0.3.0 점검 edge-1: HUD가 숨었는지 (F8 일시정지 또는 0.6.0 F7 끔 - HudVisibleApply) - 누름 판정의 '숨음'을 IsWindowVisible 대신 이 값으로 (WM_SETREDRAW 0이 보임 표시를 지우므로)
global HudPaused            := false ; 0.6.0: F8 일시정지로 숨김 (SetHudVisible - 다시 켜면 풀림)
global HudOff               := false ; 0.6.0 F7 (사용자 2026-11-07): 사용자가 HUD를 끔 (HK_config.ini [HUD] Off=1 - F12·다시 켜도 그대로, F8 다시 켜기로는 안 보임)
global HudEdgeStep          := false ; 0.3.0 점검 edge-1: 가장자리 끌기 한 걸음(다시 배치) 중 - 그 사이 온 뗌·잡기 잃음·보조 틱은 걸음이 끝난 뒤 처리
global HudEdgeAnchor        := 0     ; 0.3.0 점검 edge-2: 왼쪽 가장자리 끌기 중 { right, minX } - HudSetClientSize가 x와 크기를 한 번에 (오른쪽 끝 그대로)


; F1 콜 대기 -> 통화중 감시 상태
;  - v7 (2026-10-23): 감시 시작 시각·현재 주기(c83 주기 자동 조절)·못 찾은 시각(c84)·감시하던 창 번호(c85)·'대기' 5초 기록 표시(c82)·Esc 눌림 표시(c94) 전역을 뺌
global IsWaitingCall        := false
global CallDeferNoticed     := false ; 통화 연결을 감지했지만 선택 팝업·확인창 때문에 기록을 미룬다는 안내를 이번 콜대기에서 이미 했는지
global CallDeferPending     := false ; 이번 콜대기에서 통화 연결 기록을 미룬 적이 있는지 (팝업·확인창이 닫힌 뒤 아직 통화중이면 기록 / 0.6.0 사용자 선택 H1-3: 그 사이 끝난 통화의 1회 기록(c86)은 뺌 - '후처리'를 보면 콜대기 끝)
; [콜대기 Esc 두 번 취소 · 소프트폰 계속 대기] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A + 소프트폰 계속 대기)
;  - CallWaitEscTick: 콜대기 중(매크로 진행 중 아님) 마지막으로 누른 Esc 1번의 시각(A_TickCount) / 0 = 없음
;    -> 0.5초 안에 두 번째 Esc가 오면 대기 취소 (CallWaitEsc / IsEscDoublePress) / 감시 시작·끝(Start/StopSoftphoneCallWatcher)에서 0으로 비움
;    -> [Q1 답 (나)] 미뤄 둔 통화 기록(CallDeferPending)이 있으면 Esc로 취소하지 않고 안내만 (v7 c94로 키 반복 구분을 뺀 대신)
;  - CallWaitSoftMissing: 감시 중 소프트폰 창을 못 찾는 상태인지 (#84 단순안 - 못 찾아도 감시를 끝내지 않고 0.5초마다(0.12.0 - 예전 0.2초) 창만 다시 찾음, 경고 4초 툴팁 1번)
; [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 소프트폰 아래쪽 상태 글자: 평소 '후처리' -> 콜대기를 누르면 '대기' -> 전화가 오면 '통화중'
;  (업무 PC uia_test F10 실측 2026-10-22: 상태 글자는 글자 요소(50020) 하나, 화면 안, 부모 slds-size_1-of-12 칸(132x39)
;   - '후처리' 3자 창 기준 205,124 37x17 / '대기' 2자 같은 자리 205,124 25x17 (왼쪽 맞춤) / 사용자가 소프트폰에서 대기를 취소하면 '후처리'로 돌아감)
;  - CallWaitSawWait: 이번 콜대기에서 상태 글자 '대기'를 본 적이 있는지 (콜대기를 누른 직후 아직 '후처리'인 동안을 취소로 보지 않도록)
;  - CallWaitAfterCnt: '대기'를 본 뒤 '후처리'만 보인 감시 횟수 (연달아 2번이면 대기가 취소된 것으로 보고 감시 끝 - CallWaitCancelStep)
;  -> 둘 다 감시 시작·끝(Start/StopSoftphoneCallWatcher)에서 비움
global CallWaitEscTick      := 0
global CallWaitSoftMissing  := false
global CallWaitSawWait      := false
global CallWaitAfterCnt     := 0
; [못 찾음 경고가 아직 떠 있는지] 2차 점검 R3·G2 (2026-10-24) - 소프트폰 창을 다시 찾았을 때 콜대기 안내로 되돌릴지 판단 (v6 LastTip 비교 대신)
;  - tick: 못 찾음 경고(4초 툴팁)를 띄운 시각 (0 = 되돌릴 기록 없음 - 감시 시작·끝·Esc 안내·되돌림 판단 뒤 비움) / run: 그때의 MacroStartTick (그 뒤 다른 작업이 시작됐는지 비교)
;  - seq: 경고를 띄운 직후의 TipSeq ([파트 0] Tip 순번 - 3차 점검 T1 - 그 뒤 다른 Tip이 떴는지 비교, 4초 시간 비교 대신)
global CallWaitSoftWarn     := { tick: 0, run: 0, seq: 0 }
; 통화 연결 감지 후 화면이 아직 직전 고객이거나(kind "samePhone") 인입번호가 아직 안 보일 때(kind "noPhone") 백그라운드 재확인 상태 (약 재확인초 - sec: 시작할 때 담은 [옵션] 재확인초)
;  (7.4.0 툴팁 간소화: 화면 안내에 보이던 직전 고객 번호 shownPhone은 뺌 - 안내에 고객 번호를 넣지 않음)
global StaleRecheck         := { active: false, hwnd: 0, startTick: 0, checks: 0, kind: "samePhone", sec: 10 }


; (v6의 '마지막 툴팁 문구 기억' 전역은 결정 c11로 지움: Tip은 툴팁만, 멈춘 이유는 StopMacro가 기록)
; (v6의 F2 진행 단계 기록 전역은 결정 c103으로 지움: 단계 이름은 MacroStep(SetStep), '[저장] 누름'은 BgStopNote - design_f2 3.1)
; [작업 정리 뒤 추천 메뉴] w141 (2026-10-23 신호 대기로) - RecModalBlocks·2부 저장 확인이 표시만 해 두면 1부·2부 finally 끝(F2AfterRun)에서 띄움
global F2RecMenuPending     := false
; (0.12.0 사용자 2026-11-10 '추천메뉴 저절로닫기는 삭제': 7.3.0 추천 메뉴 저절로 닫기의 센 수 RecMenuGoneN·이유 로그 표시 RecMenuWhyLogged를 뺌 - 원문은 git v0.11.0)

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
; (v7 결정 c120: 감시 주기 조정을 빼서 '감시 현재 주기' 전역을 지움 - 고정 주기 0.5초 (0.12.0 사용자 2026-11-10 '모니터링하는 건 전부 0.5로' - 0.11.0까지 0.35초))

; 검색 도구 서랍의 직전 성공 제품 검색 기록 (6.3.0부터 매번 검색 - 직전 다른 검색어의 목록을 새 결과로 받지 않는 데만 씀, 메모리만 - 결정 c61)
;  (v7 결정 c115·c61: 증상 쪽 검색 기록은 지움 - 증상도 매번 검색하고, '직전 목록 거부'는 결정 note대로 제품 쪽만 남김)
;  (6.3.0: 제품(중)마다 제품(소) 목록을 기억하던 SubListMemo·[SubLists]는 '이전 선택 참조 로직을 쓰지 마'(사용자 요청 2026-10-23)로 뺌 - 상태 파일의 옛 [SubLists] 구역은 읽지 않고 그대로 둠)
global LastProdSearch    := { term: "", sig: "" }
global RegGuide          := { active: false, startTick: 0, lastHwnd: 0 }   ; 시작 시 창 등록 안내 상태 (v7: 남은 창 안내 기억은 뺌 - c8)
; [CSMS 창 등록] 0.9.0 (사용자 2026-11-10 - CSMS를 상담 창 2번 탭이 아니라 따로 띄운 크롬 창으로도 씀): Alt+Q [F3]·설정 창 '창 등록' 탭·F1 CSMS 조회 ③ 자동 등록이 넣음
;  - 상태 파일 [Session] CsmsChromeHwnd로 저장·복원 (SaveSessionState·LoadSessionState - 상담·소프트폰 창과 같은 방식) / 필수 아님 (탭으로 쓰면 0 그대로)
global CsmsChromeHwnd    := 0

; 증상 목록 (F2 증상 선택 팝업 F1~F11 - 설정 창 증상 탭 / 기본 6종은 SettingsDefault - 시작 때 Configs.Symptom.Load가 넣음)
global SymptomList := []

; [F3 발송업무 자동 입력 제목 & 본문] (설정 창 발송문구 탭 / 기본값은 SettingsDefault - 시작 때 Configs.Send.Load가 넣음)
;  - 0.6.0: 본문·제목의 {상담사}는 F3가 넣을 때 [옵션] 상담사로 바꿈 (BuildSendContentText·SendTitleFinal)
;  - (0.6.0: 예전 'HK_설정.txt [발송문구]에 옵션 줄·코드가 섞임' 감지(SendMsgProblem·SettingsCodeTrace)를 뺌 - 설정 파일을 직접 고치지 않아 생기지 않는 일)
global SendTitleText := ""
global SendContentText := ""

; ==========================================================
; [오류 파일 라벨 허용 목록] v7 (2026-10-23, 명세 2장 1 / design_core 1.7 + design_review B22-18 + q_answers Q2)
;  - 오류 파일 '멈춘 순간 요소 정보'·커서 확인 기록에서 이름을 그대로 적어도 되는 화면 라벨 (그 밖의 이름은 '(이름 n자)')
;  - 코드가 이름으로 찾는 화면 요소의 이름 (화면 이름이 바뀌면 여기와 찾는 코드를 함께 고침 - 실행 파일에 둠)
;  - [Q2 답 (나)] 설정에 적은 업무 이름(제품매핑 제품군·검색어, 증상 이름·키워드, [옵션] 처리결과)도 그대로 - 고객 정보 아님 (0.6.0: 기본검색어는 뺌)
;    (그래도 '콜센터'·'고객님'이 든 이름은 빼고 7자리 이상 숫자는 가림 - UIAHelper.NameShown·MaskDigits)
;  - 넣지 않는 것: 글자 요소(50020)에서만 읽는 낱말(인입번호·ARS·안녕하세요 등 - 글자 요소는 읽지 않음), 클래스 이름
; ==========================================================
ScreenLabels() {
    global ProductMap, SymptomList, F3ResultTarget
    static fixed := [
        "콜대기", "업무예약", "통화중", "전화끊기", "대기", "후처리"                                   ; 소프트폰
      , "입력하세요.", "조회", "고객 통합 관리", "열기", "닫기", "Open", "Close"                     ; CSMS 전화번호 칸·단추·하단 탭·목록 단추
      , "구독 청약 내역조회", "YYYY.MM.DD", "입력하세요", "상세검색"                                       ; 0.5.0 CSMS 청약 탭·등록일자 칸·휴대폰번호(계약자) 칸(마침표 없음)·단추 (점검 v50-s3·d1)
      , "계약자연락처", "실사용자연락처"                                                             ; CSMS 연락처 종류
      , "구독고객명", "생년월일/사업자번호", "조회결과가 없습니다", "휴대폰번호", "전화번호", "주소", "계약번호", "실사용자"   ; CSMS 결과 표 머리글·결과 없음 칸 (7.3.0)
      , "계약종료일"                                                                                  ; 0.10.0 CSMS 계약 목록 머리글 (HUD CSMS 줄 끝 - ScanCsmsResult endDate)
      , "구독여부", "구독여부 편집", "구독계약번호", "구독계약번호 편집", "Y"                           ; F2 편집칸·연필·'Y'
      , "검색 도구", "검색도구", "제품검색", "증상검색", "Search", "저장", "취소", "초기화", "최소화", "AI 추천"   ; 서랍·편집 아래 단추
      , "처리내용", "무상", "유/무상", "적용"                                                        ; 추천 창 (적용 = 7.1.4 F3 시작)
      , "처리결과", "처리결과 편집", "기타_기타", "응대중"                                            ; F3 처리결과
      , "발송업무", "제목", "내용", "보내기" ]                                                        ; F3 발송업무
    out := fixed.Clone()
    try {
        for k, v in ProductMap {
            out.Push(k)
            if (IsObject(v) && v.HasOwnProp("mid"))
                out.Push(v.mid)
        }
    }
    try {
        for s in SymptomList {
            if (IsObject(s) && s.HasOwnProp("name"))
                out.Push(s.name)
            if (IsObject(s) && s.HasOwnProp("keyword"))
                out.Push(s.keyword)
        }
    }
    try out.Push(F3ResultTarget)
    return out
}
; 앞부분 이름 (그 뒤는 길이만 - 예: '상담 결과 추천…'(13자) / '처리결과…'(16자): 줄 이름 가운데가 처리결과 값)
;  - 7.3.0: CSMS 오른쪽 고객 정보 묶음 '휴대폰번호 …'·'전화번호 …' (뒤 번호는 길이만)
;  - 0.5.0 점검 v50-d1·k3: 연락처 카드 링크 '전화하려면 클릭 …' (뒤 번호는 길이만 - 번호 글자는 남지 않음)
ScreenLabelPrefixes() => ["AI 추천", "상담 결과 추천", "유/무상", "처리결과", "휴대폰번호", "전화번호", "전화하려면 클릭"]
; 라벨 목록을 엔진에 넘김 (시작 때 + [옵션]·제품매핑·증상목록을 다시 읽을 때 - 설정 이름이 바뀌면 함께)
RefreshScreenLabels() {
    try UIAHelper.SetLabels(ScreenLabels(), ScreenLabelPrefixes())
}

; ==========================================================
; [스크립트 시작 초기화]
; ==========================================================
; (v7 2026-10-23, 결정 c3 빼기: 옛 v4·v5 동시 실행 검사를 뺌 - 업무 PC 파일 이름이 HK.ahk 그대로라 #SingleInstance Force가 v6를 꺼 줌, 명세 L1)
; (v7 결정 c59: 쓸 수 없는 폴더면 상태 파일·로그를 AppData로 옮기던 확인을 뺌 - 쓰기 실패는 NoteWriteFail이 실행당 1번 툴팁으로 알림)
; [실사용판] 2026-11-02 (사용자 요청 - 다른 사람이 쓰는 판, 로그·오류 파일 없음): 단계기록을 처음부터 끔
;@실사용 넣기: StepLogOn := false
; 0.6.0 (사용자 2026-11-06): 옛 hud_config.ini -> HK_config.ini 한 번 옮겨 담기 (HK_config.ini가 없을 때만 - 로그 줄은 '스크립트 시작' 뒤에 남김)
movedNote := SettingsMoveOldIni()
; 설정 5종(제품매핑/이력셋/증상목록/발송문구 + [옵션]) - 0.6.0: 원본은 SettingsSrc (HK_config.ini에 고친 값이 있으면 그 값, 없으면 스크립트 기본값 SettingsDefault)
;  - ConfigFile(원본 함수, 구역 이름, 읽기, 적용) - 라이브러리 L7 (0.6.0 전반 점검 A5: 쓰이지 않던 '구역이 없을 때 빈 값'·opts 인자를 뺌 - 원본은 늘 있음)
;  - 여기서는 만들기만 함 ([옵션]을 로그 정리·시작 기록보다 먼저 읽으려고 이 블록을 위로 옮김)
Configs := {
    Option:  ConfigFile(SettingsSrc, "옵션",     ParseOptions,     ApplyOptions),
    Product: ConfigFile(SettingsSrc, "제품매핑", ProductRowsParse, ApplyProductMap),
    History: ConfigFile(SettingsSrc, "이력셋",   HistoryRowsParse, ApplyHistoryTemplates),
    Symptom: ConfigFile(SettingsSrc, "증상목록", SymptomRowsParse, ApplySymptomList),
    Send:    ConfigFile(SettingsSrc, "발송문구", SendTextParse,    ApplySendMessage)
}
; [옵션] 먼저 읽음: 로그 켜기/끄기·보관 일수가 바로 아래 로그 정리·'스크립트 시작' 기록에 쓰이도록
;  (그래서 [옵션] 형식 경고·'[옵션] 적용'의 CFG 줄은 '스크립트 시작' 줄보다 앞에 남음)
;  - [옵션] '로그 = 끄기'면 시작할 때 아무 줄도 쓰지 않음 ('[옵션] 적용' 줄 포함 - 검토 지적 #20 2026-10-22 / ApplyOptions는 처음 적용에서 끄는 경우 적용 줄을 남기지 않음)
HudLoadLook()   ; 0.1.0: HUD 모양 값(투명도·클릭 통과·글자·너비 - [HUD])을 HUD 만들기 전에 읽음
;  - 읽다가 오류가 나도 시작은 이어 감 (로그만 - 옵션은 전역 처음 값 그대로)
;  - 0.6.0 전반 점검 A1 (사용자 2026-11-07 '추천대로'): 옛 LoadOptions 몸통을 이 자리로 옮김 - 설정은 이제 시작 때와 설정 창 [저장] 때만 읽음
;    (작업 시작·팝업·이력셋·증상·F2 제품매핑·F3 발송문구 앞에서 다시 읽던 10곳은 설정 세대가 늘 같아 하는 일이 없었음 - HK_config.ini만 읽고 버림)
try Configs.Option.Load()
catch Any as e
    try Log("CFG  [옵션] 읽기 오류: " e.Message)
; 0.10.0 (단축키 표): [옵션] 읽기가 단축키 등록(ApplyOptions -> KeysApply)까지 못 갔으면 기본 키로 등록 (단축키 없이 시작하지 않게 - [파트 0-2])
if (!KeyTbl.reg.Length)
    KeysApply(KeysDefaultBind())
CleanupOldLogs(LogKeepDays)   ;@실사용 빼기 - 보관 일수: 기본 14 ([옵션] 로그보관일) - 정리는 시작할 때(F12 새로고침 포함) + 켜 둔 채 날짜가 바뀌어 새 로그 파일을 열 때(0.12.0 - LogToFile)
Log("==== 스크립트 시작 (v" ScriptVersion ", AHK " A_AhkVersion ", DPI " A_ScreenDPI ", 화면 " A_ScreenWidth "x" A_ScreenHeight ") ====")   ;@실사용 빼기
if (movedNote != "")
    Log("CFG  " movedNote)
for cfg in [Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
    cfg.Load()
RefreshScreenLabels()                   ; v7: 오류 파일 라벨 허용 목록 (설정 이름 포함 - 위 Load 뒤)
wasStopped := LoadSessionState()
; [비상 중지 기록 파일] v7 (2026-10-23, design_review B3): 새로고침 전 EmergencyStopMacro가 HK_config.ini [Stop] File에 둔 오류 파일 이름 -> 읽고 지움
stopFile := ""   ;@실사용 빼기
try stopFile := IniRead(HudIniFile, "Stop", "File", "")   ;@실사용 빼기
if (stopFile != "")   ;@실사용 빼기 - 0.6.0 점검 v60-x1: 읽은 것이 있을 때만 지움 (없는 파일에 IniDelete = 0바이트 파일 -> 뒤 IniWrite가 UTF-16이 아닌 ANSI로 씀)
    try IniDelete(HudIniFile, "Stop")   ;@실사용 빼기
CreateHudGui()
; [시작 안내] v7 (2026-10-23, 결정 w22 빼기·c8 두기·c18 빼기 / design_base 5장):
;  - 메인 상담창·소프트폰 창 등록이 빠져 있으면(재부팅·크롬 재시작 후) 시작 툴팁 대신 바로 창 등록 안내 (고정 2.2·3.2초 대기 없음 - 툴팁이 겹치지 않게 한 개만)
;  - 비상 중지 뒤 다시 시작이면 그 안내를 앞에 붙임 / 디스플레이 배율 안내 갈래는 뺌 (c18)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄씩 - 시작 '✅ HK v판 · lib 판 준비'(판 확인은 남김) / 비상 중지 뒤 '⚠️ 비상 중지 - 다시 시작' (0.6.0 UI/UX 기호 정리: 🛑 -> ⚠️)
;    (0.8.0 한 파일: 시작은 '✅ HK v판 준비' - 라이브러리 판을 뺌)
;    (오류 파일 이름은 뺌 - 기록이 있으면 '(로그 확인)'만 / 창 등록 안내와 함께면 ' · '로 이어 한 줄)
;  - 0.6.0 F7 (사용자 2026-11-07): HUD를 끈 채 시작하면 안내 끝에 ' · HUD 꺼짐 (F7)' (HUD가 숨어 툴팁으로 보임)
;  - 0.9.0 (사용자 2026-11-10 '창 등록은 자동, 필요할 때만 수동'): StartupWindowRegistration이 빈 상담·소프트폰 등록을 먼저 자동으로 채워 봄 (후보 1개일 때만)
;    -> 자동 등록한 것이 있으면 안내 끝(HUD 꺼짐 안내 앞)에 ' · 상담 창·소프트폰 창 자동 등록' 꼴 (autoNote - 창 등록 안내에도 같은 꼬리)
stopLine := wasStopped ? "⚠️ 비상 중지 - 다시 시작" ((stopFile != "") ? " (로그 확인)" : "") : ""   ;@실사용 대신: stopLine := wasStopped ? "⚠️ 비상 중지 - 다시 시작" : ""
hudOffNote := (HudOff ? " · HUD 꺼짐 (F7)" : "") KeysNoteTake()   ; (0.10.0 점검 set-3: 단축키가 기본 키로 돌아갔거나 등록 실패면 그 안내도 - 시작 안내·창 등록 안내 끝)
if (stopLine != "")   ; (점검 F2 - 사용자 선택 C7: 비상 중지는 멈춤 결과 -> 마지막 결과로 기억 / '준비'·'창 등록' 안내는 기억 안 함)
    HudStatusRemember(stopLine)
autoNote := ""
if !StartupWindowRegistration((stopLine != "") ? stopLine " · " : "", hudOffNote, &autoNote)
    Tip((stopLine != "") ? stopLine autoNote hudOffNote : "✅ HK v" ScriptVersion " 준비" autoNote hudOffNote, 3000, , false)   ;@실사용 대신: Tip((stopLine != "") ? stopLine autoNote hudOffNote : "✅ HK v" ScriptVersion " 실사용 준비" autoNote hudOffNote, 3000, , false)
PerfStart()   ;@실사용 빼기 - 0.12.0 무게 측정 시작 (화면 읽기 입구 감싸기·1초 타이머·끝낼 때 남은 몫 - [파트 0-3] / 창 등록을 되살린 뒤라 크롬 메모리도 잼)

; ==========================================================
; [메인 단축키 (F1 ~ F4 · F8 단독 실행 + 팝업 오픈 시 F1 ~ F12 선택 자동 전환)]
; F1            : [1단계] 고객정보 추출 -> HUD -> 2번 탭 이동·CSMS 조회 (7.8.0: 메모장(업무.txt) 기록 뺌)
; Shift+F1      : (0.2.0) F1에서 업무예약·콜대기를 빼고 고객정보 읽기 -> HUD -> CSMS 조회만 (콜대기 감시 중이면 멈추고 바로)
; F2            : [2단계] 세일즈포스 상담 입력 12단계 완결 (0.2.0: CSMS 탭이 앞이면 계약 목록 하이라이트 계약을 화면 읽기 - 없으면 지금처럼 복사)
; Shift+F2      : (0.2.0) CSMS 계약 목록 하이라이트 계약부터 아래로 보이는 계약번호(해지·만기 뺌 - 0.2.1: 하이라이트가 해지·만기면 해지·만기도 넣음, 첫 번호는 늘 하이라이트 계약)를 '번호 번호 …'로 기억하는 F2 (CSMS 탭이 앞일 때만 - 0.2.1: 구독계약번호 칸에는 첫 번호만, 번호 모두는 이력셋 {계약번호}·물결 메뉴)
;                 (Shift+F1·Shift+F2는 작업 중·선입력 키가 남음·팝업·확인창 때 누르면 버림 - 줄에 담지 않음)
; F3            : [3단계] 발송 제목 & 내용 초고속 자동 입력 (팝업 [F3]·[F4]는 '보내기'까지 누르고 발송 확인 뒤 변수삭제)
; F4            : [4단계] 이력셋 템플릿 다크 팝업 (7.6.0: 상담 변수 줄·변수삭제 줄은 아래 ` 키 메뉴로 옮김)
;                 (v5까지의 옛 Alt 단축키 Alt+` / Alt+1~4 는 v6에서 없앰 - F1~F4 사용)
; `             : 상담 값 붙여넣기 메뉴 (7.6.0 - Shift 없이 누른 ` 키, ShowTildeMenu) - 인입 이름·전화번호·CSMS 이름·생년월일·계약번호·주소·변수삭제
;                 (사용자 키 규칙 2026-10-27: 모든 키는 F키, 이 키만 예외 / Shift+`(물결표 ~)는 그대로 글자)
; F5            : (기본 기능 유지 - 브라우저/시스템 새로고침)
; F6            : (기본 기능 유지 - 선택 팝업이 열려 있을 때만 6번 항목 선택)
; F7            : (0.6.0 사용자 2026-11-07) 평소 = HUD 끄기·켜기 (자동화는 그대로 - 끈 상태는 HK_config.ini [HUD] Off, F12·다시 켜도 유지)
;                 / 선택 팝업이 열려 있으면 7번 항목 / 작업 중·선입력으로 담는 때는 지금처럼 담음 (예전 평소 F7은 크롬 캐럿 브라우징으로 감)
; F9 ~ F11      : (기본 기능 유지 - F10 메뉴 / 크롬 F11 전체 화면 등, 선택 팝업이 열려 있을 때만 9~11번 항목 선택)
;                 (F5~F7·F9~F11 포함 모든 F키는 자동화 진행 중에만 막음 - 진행 중 새로 고침·메뉴 열림 방지)
;                 (7.7.0 선입력: 막는 동안 누른 F키는 줄에 담아 다음 단계에 넣음 - 남은 키가 있는 동안(추천 기다림 최대 추천대기초 포함)도 막고 담음)
; Alt+Q         : 크롬 창 등록 팝업 ([F1] 메인 상담창 / [F2] 소프트폰 창 / [F3] CSMS 창 - 0.9.0) - 평소에는 자동 등록(0.9.0 - 맞는 창이 하나일 때)·시작 시 등록 안내로 등록 (F6 단축키는 없앰)
; F8            : 자동화 일시정지 / 활성화 토글 + HUD 숨김 / 표시 (기존 F7 HUD 토글을 합침, HUD는 드래그로 위치 이동)
;                 (0.6.0: F7로 끈 HUD는 F8 다시 켜기로 보이지 않음 - F7로 켬)
; F12           : 스크립트 새로고침 (Reload)
; Esc           : [비상정지] 매크로 동작 중 즉시 강제 올스톱 & 스크립트 리셋
;                 (F1 콜대기 중(매크로 진행 중 아님)에는 0.5초 안에 두 번 눌러야 대기 취소, 한 번이면 안내만 - 개선사항 2-2)
;                 (v7 c94: 키 반복 구분을 뺌 - 미룬 통화가 없으면 Esc를 0.5초 넘게 누르고 있어도 취소될 수 있음
;                  / 기록을 미룬 통화가 있으면 두 번 눌러도 취소하지 않고 안내만 - Q1 답 (나))
; 선입력        : 7.7.0 (사용자 2026-10-27) - 작업이 도는 동안 누른 F키(F12 빼고)는 버리지 않고 누른 순서대로 담아 두었다가
;                 다음 단계(팝업이 뜨거나 앞 작업이 끝남)가 준비될 때마다 하나씩 그때 누른 것과 똑같이 넣음 ([파트 0-1] / 0.11.0: 남은 키는 마우스 옆 노랑 표시
;                 '⏳ 선입력  F2 → F4' - HUD가 보일 때만, 0.10.0까지 HUD 아래 '선입력' 줄)
;                 F12·Esc는 지금처럼 + 남은 키 취소 / F8은 담음 (점검 뒤 사용자 2026-10-27 - 남은 키가 있는 동안 일시정지는 먼저 Esc)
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
        Tip("⚠️ 크롬 창을 누른 뒤 Alt+Q", 2500, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return
    }
    ShowWindowLockMenu(WinActive("A"))
}

; ==========================================================
; [창 등록 팝업 (Alt+Q / 시작 시 등록 안내)] 현재 활성 크롬 창을 메인 상담창·소프트폰 창·CSMS 창으로 등록
;  - 0.9.0 (사용자 2026-11-10): [F3] CSMS 창 줄을 더함 (CSMS를 따로 띄운 크롬 창으로 쓸 때 - 상담 창 2번 탭으로 쓰면 등록하지 않아도 됨)
; ==========================================================
ShowWindowLockMenu(hwnd) {
    global TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd

    title := ""
    try title := WinGetTitle("ahk_id " hwnd)
    shortTitle := (StrLen(title) > 34) ? SubStr(title, 1, 34) "…" : title

    mainState := !(TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? "미등록" : (TargetChromeHwnd == hwnd) ? "현재 창" : "등록됨"
    softState := !(SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? "미등록" : (SoftphoneChromeHwnd == hwnd) ? "현재 창" : "등록됨"
    csmsState := !CsmsRegHwnd() ? "미등록" : (CsmsChromeHwnd == hwnd) ? "현재 창" : "등록됨"
    ; 0.9.0 점검 reg-7: 메뉴 대상이 지금 등록된 상담 창이면 [F3] 줄에 표시 (탭 방식에서 CSMS 탭이 앞인 상담 창을 CSMS 창으로 잘못 등록하면 상담 창 등록이 빠짐)
    ;  - 막지는 않음 (상담 창 안에 CSMS만 남은 경우 등 그 창을 CSMS 창으로 쓰려는 때가 있음) / 글이 길어 이때만 팝업을 넓힘 (한 줄에 들게)
    isMain := (TargetChromeHwnd && TargetChromeHwnd == hwnd && WinExist("ahk_id " hwnd))
    ;  - 0.9.0 재점검 docs-2: 상담 창 등록이 비어 있는데 대상 창 제목에 'CSMS'가 있으면(창 등록 안내 중 CSMS 탭이 앞인 상담 창 - 자동 등록이 막힘)
    ;    '(상담 창이면 [F1] - 2번 탭이면 누르지 않음)' (그 창을 CSMS 창으로 등록하면 상담 후보에서 빠지고 안내 틱도 메뉴를 다시 띄우지 않음)
    mainEmpty := (mainState == "미등록" && InStr(title, "CSMS"))
    csmsNote := isMain ? "지금 상담 창 - 2번 탭이면 누르지 않음" : mainEmpty ? KeyText("상담 창이면 [F1] - 2번 탭이면 누르지 않음") : csmsState   ; (0.10.0: [F1] = 팝업 1번 키 이름)
    isMain := isMain || mainEmpty   ; (팝업 너비 - 긴 표시가 한 줄에 들게)

    PopupManager.Show({
        id: "winlock",
        title: "크롬 창 등록",
        header: "=== 📌 크롬 창 등록 ===",
        width: isMain ? 500 : 380,
        footer: "[F1 / F2 / F3] 선택   |   [Esc] 닫기",
        rows: [
            { text: "대상: " shortTitle, fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 },
            { key: "F1", text: "[F1]  📌 메인 상담창으로 등록  (" mainState ")", color: "81C784", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "main") },
            { key: "F2", text: "[F2]  📞 소프트폰 창으로 등록  (" softState ")", color: "4FC3F7", stepY: 30, action: (*) => RegisterLockedWindow(hwnd, "softphone") },
            { key: "F3", text: "[F3]  🔍 CSMS 창으로 등록  (" csmsNote ")", color: "FFB74D", stepY: 32, action: (*) => RegisterLockedWindow(hwnd, "csms") }
        ]
    })
}

; kind: "main" = 메인 상담창 / "softphone" = 소프트폰 창 / "csms" = CSMS 창 (0.9.0)
RegisterLockedWindow(hwnd, kind) {
    if (!hwnd || !WinExist("ahk_id " hwnd)) {
        Tip("⚠️ 등록할 창 없음 - 다시 시도", 2000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27 - 이 함수의 툴팁 3개 / 0.9.0 CSMS 하나 더)
        return
    }
    WinRoleSet(hwnd, kind)   ; 같은 창을 두 역할로 중복 등록 방지 (그 창의 다른 역할은 비움 - WinRoleSet)
    SaveSessionState()
    Tip((kind == "main") ? "✅ 메인 상담창 등록 완료" : (kind == "csms") ? "✅ CSMS 창 등록 완료" : "✅ 소프트폰 창 등록 완료", 2000, , false)   ; (0.6.0 UI/UX 기호 정리: 📌 -> ✅)
}

; [역할 넣기] 0.9.0 - 수동 등록(RegisterLockedWindow)·자동 등록(WinAutoRegister) 공통: 한 창은 한 역할
;  - 이 창이 다른 역할로 등록돼 있으면 그 역할을 비운 뒤(예전 RegisterLockedWindow의 중복 막기와 같음) 이 역할에 넣음 / 저장은 부르는 쪽
;  - kind: "main" / "softphone"("soft"도 같음) / "csms"
WinRoleSet(hwnd, kind) {
    global TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    if (TargetChromeHwnd == hwnd)
        TargetChromeHwnd := 0
    if (SoftphoneChromeHwnd == hwnd)
        SoftphoneChromeHwnd := 0
    if (CsmsChromeHwnd == hwnd)
        CsmsChromeHwnd := 0
    if (kind == "main")
        TargetChromeHwnd := hwnd
    else if (kind == "csms")
        CsmsChromeHwnd := hwnd
    else
        SoftphoneChromeHwnd := hwnd
    if (kind != "csms")   ; 0.9.0 점검 gap-4: 그 역할이 등록됨 -> 못 정한 까닭 기억을 지움 (다음에 등록이 비면 같은 까닭이어도 로그를 다시 적음)
        WinRoleWhy((kind == "main") ? "main" : "soft", "")
}

; [역할 이름] 로그·툴팁용 고정 낱말 (0.9.0) - role: "main" / "soft"·"softphone" / "csms"
WinRoleName(role) => (role == "main") ? "상담 창" : (role == "csms") ? "CSMS 창" : "소프트폰 창"

; ==========================================================
; [창 자동 등록] 0.9.0 (사용자 2026-11-10 '추천대로' - 창 등록은 자동, 필요할 때만 수동)
;  - 등록이 비어 있을 때(처음·창이 닫혀 번호가 없어짐) 맞는 창이 딱 하나면 그 창을 등록 / 0개·여럿이면 등록하지 않음
;    -> 지금처럼 '⚠️ 창 등록 필요' 안내·Alt+Q로 사용자가 직접 고름
;       (여럿일 때 '주 모니터 보통 크기 창 먼저' 같은 자동 고르기는 하지 않음 - 0.8.0까지 GetTargetChromeHwnd 임시 탐색의 2-0·2-1을 뺌)
;    · 수동(Alt+Q·설정 창)·자동으로 이미 등록한 창이 살아 있는 동안은 바꾸지 않음
;    · 후보 조건은 ChromeRoleCands (라이브러리 L4 - 순수 함수) / 다른 역할로 등록된 창은 후보가 아님 (한 창은 한 역할)
;  - 언제: 상담·소프트폰 = 창이 필요할 때(GetTargetChromeHwnd·GetSoftphoneChromeHwnd)·시작(StartupWindowRegistration - 먼저 자동 시도)·창 등록 안내 중(RegGuideTick 틱마다)
;          CSMS = F1·Shift+F1 CSMS 조회 ③에서만 (CsmsGoTo - 켤 때·안내 중에는 하지 않음: 탭으로 쓰는 중 생긴 여분 CSMS 창을 잡지 않게)
;  - 알림: 늘 로그 'REG  상담 창 자동 등록 (후보 1개)' 꼴 (창 제목은 남기지 않음 - 고객 이름이 들 수 있음)
;          + 작업·확인창 중이 아니고 quiet가 아니면 툴팁 '✅ 상담 창 자동 등록'
;          + 0.9.0 점검 reg-1·csms-6·reg-5: 작업 중·확인창 중·작업 시작 직전 진행 안내 중(TipBg.run)이면 툴팁을 바로 띄우지 않고 모아 두었다가(TipBg.autoNote)
;            그 뒤 첫 결과 안내(완료·멈춤 - '✅·⚠️·❌ [작업] …') 첫 줄 끝에 ' · 상담 창 자동 등록' 꼴로 한 번 붙임 (Tip - 실사용판도 보임 / 결과 안내를 가리지 않게)
;            (재점검 code-1·code-2: 결과로 기억하는 툴팁(mem 참)·StopMacro 안내창·새로고침 안내창 첫 줄에도 / 결과 안내 없이 끝난 작업은 EndMacro 0.3초 뒤 짧은 툴팁 - AutoNoteTail·AutoNoteFlush)
;  - 0.9.0 사용자 선택 (2026-11-10 'CSMS 창이 있으면 자동 안 함'): 상담 창은 등록 안 된 크롬 창 가운데 제목에 'CSMS'가 든 창이 있으면 자동 등록하지 않음
;    (WinRolePick - 까닭 'csms' / 소프트폰은 이 조건 없음) / 못 정한 까닭(없음·여럿·CSMS 화면인 창 있음)은 WinRoleWhy가 기억 -> 호출처 안내(WinRoleFail)·로그
;  - 상태 파일에 바로 저장 (SaveSessionState - Alt+Q 등록과 같음) / 설정 창이 열려 있으면 창 등록 탭 글도 바꿈 (SettingsRegShow)
;  - 0.8.0까지 GetTargetChromeHwnd·GetSoftphoneChromeHwnd는 라이브러리 L4에 있었음 (등록 창 / 없으면 등록하지 않고 제목으로 임시 탐색)
;    -> 자동 등록(상태 저장·툴팁 - 구역 밖 함수)을 해야 해서 이 자리로 옮김 (라이브러리 구역 안에서 두 함수를 부르는 곳은 없었음)
; ==========================================================
; [상담 창] 살아 있는 등록 창 / 없으면 후보 1개를 자동 등록 / 아니면 0 (호출부가 'Alt+Q로 등록' 안내)
GetTargetChromeHwnd() {
    return WinRoleHwnd("main")
}

; [소프트폰 창] 같음 (후보 = 제목에 'Softphone' - 대소문자 구분, 예전 2순위 탐색과 같은 조건)
GetSoftphoneChromeHwnd() {
    return WinRoleHwnd("soft")
}

; [등록한 CSMS 창] 등록 번호의 창이 있고 크롬일 때만 그 번호 (SavedBrowserHwnd와 같은 확인 - 크롬을 다시 켠 뒤 같은 번호를 받은 다른 창 막기) / 아니면 0
;  - 자동 등록은 하지 않음 (F1 CSMS 조회 ③ CsmsGoTo에서만)
CsmsRegHwnd() {
    global CsmsChromeHwnd
    return CsmsChromeHwnd ? SavedBrowserHwnd(String(CsmsChromeHwnd)) : 0
}

; [지금 살아 있는 등록 창] { main, soft, csms } (없거나 닫힌 역할은 0) - 후보 고르기(ChromeRoleCands)에 넘김
WinRegNow() {
    global TargetChromeHwnd, SoftphoneChromeHwnd
    return { main: (TargetChromeHwnd && WinExist("ahk_id " TargetChromeHwnd)) ? TargetChromeHwnd : 0
           , soft: (SoftphoneChromeHwnd && WinExist("ahk_id " SoftphoneChromeHwnd)) ? SoftphoneChromeHwnd : 0
           , csms: CsmsRegHwnd() }
}

; [역할 창 찾기·자동 등록] role: "main" / "soft" (CSMS는 CsmsRegHwnd·CsmsGoTo)
;  - 반환: 살아 있는 등록 창 번호 / 등록이 비었고 후보가 딱 1개면 그 창을 자동 등록하고 그 번호 / 아니면 0
;  - quiet: 툴팁 없이 (시작 안내·창 등록 안내가 한 줄로 모아 알림) / &auto: 이번에 자동 등록했으면 참
WinRoleHwnd(role, quiet := false, &auto := false) {
    global TargetChromeHwnd, SoftphoneChromeHwnd
    auto := false
    h := (role == "main") ? TargetChromeHwnd : SoftphoneChromeHwnd
    if (h && WinExist("ahk_id " h)) {   ; 등록 창이 살아 있으면 그대로 (바꾸지 않음 - 예전 1순위와 같음)
        WinRoleWhy(role, "")            ; (0.9.0 점검 gap-4: 살아 있는 등록 -> 못 정한 까닭 기억을 지움)
        return h
    }
    p := WinRolePick(ChromeWinList(), role, WinRegNow())   ; (0.9.0 사용자 선택: 상담 창은 CSMS 화면인 창이 있으면 자동 안 함)
    WinRoleWhy(role, p.why, p.n)
    if (!p.hwnd)
        return 0
    WinAutoRegister(p.hwnd, role, 1, quiet)
    auto := true
    return p.hwnd
}

; [자동 등록] 역할 넣기 + 상태 저장 + 로그 한 줄 (+ 알림) - 위 [창 자동 등록] 설명 / n: 후보 수 (로그용 - 늘 1)
;  - 알림: quiet면 없음 (부른 쪽이 모아 알림) / 작업 중·확인창 중·작업 시작 직전 진행 안내 중이면 모아 둠(TipBg.autoNote - 그 작업 결과 안내 끝에 붙음, 없으면 작업 끝 뒤 짧은 툴팁 - AutoNoteFlush) / 그 밖은 바로 툴팁
WinAutoRegister(hwnd, role, n, quiet := false) {
    global IsMacroRunning, IsConfirming
    WinRoleSet(hwnd, role)
    SaveSessionState()
    Log("REG  " WinRoleName(role) " 자동 등록 (후보 " n "개)")
    if (!quiet) {
        nm := WinRoleName(role)
        if (IsMacroRunning || IsConfirming || TipBg.run != "") {   ; (0.9.0 점검 reg-1·csms-6·reg-5: 결과 안내·진행 안내를 가리지 않게 미룸)
            if !InStr("·" TipBg.autoNote "·", "·" nm "·")
                TipBg.autoNote .= ((TipBg.autoNote != "") ? "·" : "") nm
        } else
            Tip("✅ " nm " 자동 등록", 2000, , false)
    }
    SettingsRegShow()   ; (설정 창이 닫혀 있으면 아무것도 안 함)
}

; [못 정한 까닭] 0.9.0 (점검 reg-6·gap-4 + 사용자 선택 2026-11-10) - 역할(main·soft)마다 마지막 까닭 기억
;  - 읽기: WinRoleWhy(role) -> "" (등록됨·자동 등록함·아직 모름) / "none" 후보 없음 / "multi" 여럿 / "csms" CSMS 화면인 창이 있음(상담 창만)
;  - 쓰기: WinRoleWhy(role, why, n) - 까닭(또는 후보 수)이 바뀔 때만 로그 한 줄 (감시 타이머도 자주 부름 - 같은 줄이 쌓이지 않게)
;    · 그 역할이 등록되면(수동·자동 - WinRoleSet / 살아 있는 등록 - WinRoleHwnd) "" -> 다음에 등록이 비면 같은 까닭이어도 다시 적음 (점검 gap-4)
;  - 로그 (고정 낱말·수만): 'REG  상담 창 후보 0개 - 자동 등록 안 함' / '… 후보 2개 - 자동 등록 안 함 (여럿 - Alt+Q로 고름)'
;    / 'REG  상담 창 자동 등록 안 함 - CSMS 화면인 창이 있음 (후보 n개 - Alt+Q로 고름)'
WinRoleWhy(role, why := "?", n := 0) {
    static last := Map(), lastKey := Map()
    if (why == "?")
        return last.Has(role) ? last[role] : ""
    k := (why == "") ? "" : why "|" n
    if (k != "" && !(lastKey.Has(role) && lastKey[role] == k))
        Log((why == "csms") ? "REG  " WinRoleName(role) " 자동 등록 안 함 - CSMS 화면인 창이 있음 (후보 " n "개 - Alt+Q로 고름)"
            : "REG  " WinRoleName(role) " 후보 " n "개 - 자동 등록 안 함" ((why == "multi") ? " (여럿 - Alt+Q로 고름)" : ""))
    last[role] := why, lastKey[role] := k
}

; [못 정함 안내] 0.9.0 점검 reg-6 + 사용자 선택 (2026-11-10) - GetTargetChromeHwnd·GetSoftphoneChromeHwnd가 0일 때 까닭에 맞는 멈춤 이유·할 일 (고정 낱말)
;  - 반환: 여럿·CSMS 화면인 창이면 { reason, todo } / 없음·모름이면 0 (호출처가 지금 글 그대로 - '…창을 찾지 못함')
;  - key: 할 일 끝 '…등록한 뒤 키' (CSMS 갈래만 - 여럿은 키 없이: 실사용판 툴팁 둘째 줄 40자 안)
WinRoleFail(role, key := "") {
    w := WinRoleWhy(role)
    if (w == "multi")
        return (role == "main") ? { reason: "상담 크롬 창이 여럿 (자동 등록 안 함)", todo: "상담 창이 여럿 - 쓸 창을 누르고 Alt+Q [F1]로 등록" }
                                : { reason: "소프트폰 창이 여럿 (자동 등록 안 함)", todo: "소프트폰 창이 여럿 - 쓸 창을 누르고 Alt+Q [F2]로 등록" }
    if (w == "csms" && role == "main")
        return { reason: "CSMS 화면인 창이 있어 상담 창을 자동으로 못 정함", todo: "쓸 상담 창을 누르고 Alt+Q [F1]로 등록" ((key != "") ? "한 뒤 " key : "") }
    return 0
}

; [빈 등록 자동 채우기] 상담·소프트폰 (CSMS는 넣지 않음 - F1 CSMS 조회 ③에서만) - 시작·창 등록 안내 틱이 부름
;  - 반환: 이번에 자동 등록한 역할 이름 ('상담 창' / '소프트폰 창' / '상담 창·소프트폰 창' / "")
WinAutoRegisterMissing(quiet := true) {
    s := ""
    for role in ["main", "soft"] {
        a := false
        WinRoleHwnd(role, quiet, &a)
        if (a)
            s .= ((s != "") ? "·" : "") WinRoleName(role)
    }
    return s
}

; ==========================================================
; [시작 시 창 등록 안내] 등록은 창 고유 번호(핸들)로 저장되므로 재부팅·크롬 재시작 후에는 다시 등록해야 함
;  - 메인 상담창 / 소프트폰 창 중 등록이 빠진 것이 있으면 스크립트 시작 직후 안내 시작
;  - 크롬 창을 클릭(활성화)하는 즉시 창 등록 메뉴를 띄움 (F1: 메인 상담창 / F2: 소프트폰 / F3: CSMS 창 - 0.9.0)
;  - 둘 다 등록되면 자동 종료 / Esc: 안내 끄기(나중에 Alt+Q로 직접 등록) / 5분이 지나면 자동 종료
;  - 같은 창에서 메뉴를 Esc로 닫으면 그 창은 다시 묻지 않음 (다른 크롬 창을 클릭하면 다시 안내)
;  - F12 새로고침·비상 중지처럼 창이 그대로면 등록이 복원되므로 묻지 않음
;  - 0.9.0 (사용자 2026-11-10 '창 등록은 자동, 필요할 때만 수동'): 안내 전에 빈 상담·소프트폰 등록을 자동으로 채워 봄 (WinAutoRegisterMissing - 후보 1개일 때만, 툴팁 없이)
;    -> 그래도 빠진 것만 안내 / CSMS 창은 필수가 아님 (MissingRegistrations에 넣지 않음 - 탭으로 쓰면 CSMS 창이 없음)
; ==========================================================
;  - v7 (2026-10-23, 결정 c8 두기·w22 빼기 / design_base 3.8): 시작 코드가 타이머 없이 바로 부름 -> 반환 true = 안내를 띄움 / false = 모두 등록됨
;    · prefix: 안내 툴팁 앞에 붙일 글 (비상 중지 뒤 다시 시작 안내 - 툴팁이 겹치지 않게 한 개로)
;    · '하나 등록되면 남은 창 안내'는 뺌 (c8 note '세부 안내는 줄임')
;    · 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '⚠️ 창 등록 필요: 빠진 창 - 크롬 창 클릭' (8초 -> 6초 / 0.6.0 UI/UX 기호 📌 -> ⚠️)
;    · suffix: 안내 끝에 붙일 글 (0.6.0 F7 - HUD를 끈 채 시작하면 ' · HUD 꺼짐 (F7)')
;    · &autoNote (0.9.0): 자동 등록한 것이 있으면 ' · 상담 창·소프트폰 창 자동 등록' 꼴 (없으면 "") - 안내 툴팁에는 suffix 앞에 붙이고, 시작 코드가 '준비' 툴팁에 붙임
StartupWindowRegistration(prefix := "", suffix := "", &autoNote := "") {
    global RegGuide
    auto := WinAutoRegisterMissing(true)
    autoNote := (auto != "") ? " · " auto " 자동 등록" : ""
    missing := MissingRegistrations()
    if (missing == "")
        return false
    RegGuide := { active: true, startTick: A_TickCount, lastHwnd: 0 }
    Log("REG  시작 시 창 등록 안내 (미등록: " missing ")")
    Tip(prefix "⚠️ 창 등록 필요: " missing " - 크롬 창 클릭" autoNote suffix, 6000, , false)
    PerfTickRun("창등록")   ;@실사용 빼기 - 0.12.0 무게 측정: 감시를 (다시) 켬 - 앞 틱과의 사이를 밀림으로 세지 않음 ([파트 0-3])
    SetTimer(RegGuideTick, 500)   ; 0.12.0 (사용자 2026-11-10 "모니터링하는 건 전부 0.5로"): 0.5초 (0.11.0까지 0.3초 - 크롬 창을 누른 뒤 등록 메뉴가 뜨기까지 최대 0.2초 더)
    return true
}

; 등록이 빠진 창 이름 ("" = 모두 등록됨) - 제목으로 찾는 예비 경로는 등록으로 치지 않음
;  (0.9.0: CSMS 창은 넣지 않음 - 필수 아님 / 자동 등록은 WinAutoRegisterMissing이 먼저 해 봄)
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
        Tip(msg, 3000, , false)
}

;  - 0.9.0 (사용자 2026-11-10): 틱마다 빈 상담·소프트폰 등록을 자동으로 채워 봄 (탭 방식에서 켤 때 CSMS 탭이 앞이라 상담 창을 못 알아봐도, 세일즈포스 탭을 앞에 두면 그때 등록됨)
;    · 자동 등록되면 툴팁 '✅ 상담 창 자동 등록' (모두 등록돼 안내가 끝나면 '✅ 창 등록 완료 (상담 창 자동)' 한 줄)
;    · 자동·수동으로 등록된 창(CSMS 창 포함)을 앞에 두어도 메뉴를 띄우지 않음
RegGuideTick() {
    global RegGuide, IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    perfT := PerfTick("창등록", 500)   ;@실사용 빼기 - 0.12.0 무게 측정: 이 틱의 시간·밀림 (함수가 끝나 perfT가 사라질 때 잼 - [파트 0-3])
    if (!RegGuide.active) {
        SetTimer(RegGuideTick, 0)
        return
    }
    ; 등록 메뉴(또는 다른 팝업/작업) 진행 중이거나 F8 일시정지 중이면 대기
    ;  (일시정지 중에는 팝업 단축키(Esc·F1~F12 선택)가 꺼져 있어, 이때 띄운 메뉴는 조작도 닫기도 안 됨)
    ;  - 0.6.0 확인 점검 z60-r2 (개발 결정): 설정 창 [다시 등록]을 기다리는 동안(SetWin.reg)도 쉼 - 두 등록 길이 부딪혀 창이 안 받아지는 길 막기 (5분 시간은 그대로 감)
    if (PopupManager.IsOpen || IsMacroRunning || IsConfirming || A_IsSuspended || IsObject(SetWin.reg))
        return
    auto := WinAutoRegisterMissing(true)   ; (툴팁은 아래에서 한 번 - 모두 끝났으면 '창 등록 완료'에 붙임)
    missing := MissingRegistrations()
    if (missing == "") {
        Log("REG  창 등록 완료")
        StopRegGuide("✅ 창 등록 완료" ((auto != "") ? " (" auto " 자동)" : ""))   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return
    }
    if (auto != "")
        Tip("✅ " auto " 자동 등록", 2000, , false)
    if ((A_TickCount - RegGuide.startTick) > 300000) {
        StopRegGuide("❌ 창 등록 안내 끝 - 필요하면 Alt+Q")
        return
    }
    hwnd := WinActive("ahk_group SfBrowser")
    if (!hwnd || hwnd == RegGuide.lastHwnd || hwnd == TargetChromeHwnd || hwnd == SoftphoneChromeHwnd || hwnd == CsmsChromeHwnd)
        return
    RegGuide.lastHwnd := hwnd
    ShowWindowLockMenu(hwnd)
}

; [매크로 실행 중 기존 F1~F12 기능(F1 도움말, F3 검색, F5 새로고침, F10 메뉴, F11 전체화면, F12 개발자도구) 100% 원천 차단]
; Send("^c") 등 가상 Ctrl/Alt/Shift 조작 중에 F키 연타/키업이 겹쳐도 와일드카드(*)로 전부 흡수
;  - 7.7.0 선입력 (사용자 2026-10-27): 버리던 누름(F12 빼고)을 선입력 줄에 담음 (KeyQueueTake - [파트 0-1])
;    · 조건에 '팝업에서 고른 작업이 시작되는 중(Busy)'·'남은 선입력 키가 있음'·'키를 넣는 중(KeyQ.starting)'을 더함 (KeyQueueCapturing)
;      (작업과 작업 사이 틈에 누른 F5~F11도 순서대로 담고 앱으로 새지 않게)
;    · 수식키 없이 누른 F1~F4·F8·F12는 아래 $F1~$F4·$F8·$F12가 먼저 받음 (수식키가 없는 쪽이 먼저 - 그 단축키들도 선입력을 봄)
;    · 7.7.0 점검 cap3 (2026-10-27): 수식키(Ctrl·Alt·Shift·Win)를 함께 누른 F키는 담지 않고 예전처럼 흡수만 (KeyQueueStar - Alt+F4가 F4로 담겨 발송 [F4]에 들어가지 않게)
;    · 7.7.0 점검 cap5: 뗌은 '누른 채' 기억을 바로 지움 (KeyQueueUp - 긴 화면 읽기 동안 '뗌 -> 다시 누름'이 한꺼번에 들어와도 둘째 누름을 자동 반복으로 버리지 않게)
#HotIf KeyQueueCapturing()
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
*F12:: KeyQueueStar(A_ThisHotkey)   ; (담지 않는 때 - 확인창 등 - 는 지금처럼 버림 / *F8: 스크립트 가상 수식키 순간의 맨 F8 - 점검 hk4)
;  - 0.10.0 (단축키 표): *F12도 KeyQueueStar - 다시 불러오기·비상 중지 키·역할 없는 F키는 담지 않고 흡수만 (KeyQueueRole - 기본값 F12는 0.9.0 '*F12:: return'과 같음)
;    / 팝업 번호를 옮겨도 이 묶음은 작업 중 F키를 늘 흡수 (크롬 F1 도움말·F5 새로고침 등이 작업 화면에 가지 않게 - 0.9.0 그대로)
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
*F12 up:: KeyQueueUp(A_ThisHotkey)
#HotIf

; [고른 키를 계속 누름 - 자동 반복 버림] 0.0.1 점검 key-1 (2026-11-02, 사용자 선택 '모든 팝업에서 버림')
;  - 팝업에서 고른 키를 작업이 끝날 때까지 누르고 있으면 KeyQ.held가 'q'가 됨 (WaitSelectKeysUp 1초 한도 넘김 / PopupManager.HandleKey 끝)
;    -> 그 키의 자동 반복을 뗄 때까지 버림 - 누가 버리는지 (갈래):
;    · 작업 밖 + 팝업 닫힘 = 아래 누름 묶음 (#HotIf KeyHeldQIdle - F5~F7·F9~F11)
;    · 팝업 열림 = 팝업 단축키($F5 FKeyDown·$F6~$F11 PopupFKey)의 KeyQueueTake / 담는 때 = *F5~*F11의 KeyQueueStar -> KeyQueueTake
;    · F1~F4·F8은 이 묶음에 없음 - 늘 $F1~$F4·$F8이 KeyQueueTake로 버림 / F12는 전역·팝업 $F12가 작업 밖 갈래 맨 앞에서 'q'를 봄
;    (예전: F5 = 세일즈포스 새로고침(편집 내용 잃음)·F11 전체화면·F10 메뉴줄·F7 캐럿 브라우징으로 감)
;  - 누름 묶음이 켜지는 때(KeyHeldQIdle): 'q'인 키 + 담는 때가 아님(KeyQueueCapturing 거짓) + 팝업이 닫힘 - 그 밖에는 꺼짐 ('q'가 아닌 키는 프로그램으로 감)
;    (다시 점검 key-1 퇴행 2026-11-02: 담는 때에도 켜 두면, 담은 누름도 'q'라 긴 화면 읽기 동안 '첫 F6 뗌 -> 둘째 F6 누름'이 함께 들어올 때
;     #HotIf는 키 신호가 온 순간 판정하고 'q'를 지우는 KeyQueueUp은 뗌 스레드가 돌 때라, 둘째 누름을 여기서 로그 없이 버려 뒤 키가 한 칸씩 당겨졌음
;     - 담는 때·팝업이 열린 때는 위 갈래가 뗌·누름을 차례로 처리하며 'q' 자동 반복만 버림 (7.7.0 점검 cap5)
;    · 한계 (고치지 않음 - 드묾): 작업 밖·팝업 닫힘에서 스크립트가 긴 읽기로 막힌 동안 'q' 키를 뗐다 곧 다시 누르면 새 누름 하나가 버려질 수 있음
;      (같은 까닭 - 그 키는 스크립트 기능이 없는 크롬 키(F5 새로고침 등)라 한 번 안 먹는 정도)
;  - 뗌 묶음(#HotIf KeyHeldQ - 'q'면 늘 켜짐): 뗌은 'q'·뗌 흡수 기록(pend)을 지우기만 해 위 퇴행 원인이 아님 -> 담는 때·팝업 열림에도 받아 차례대로 지움
;    · F6·F7·F9~F11 = PopupFKey("", false, true) (pend 지움 + KeyQueueUp - 다시 점검 key-2: KeyQueueUp만 하면 pend가 남아 3초 안의 다른 프로그램 뗌이 흡수됨)
;      / F5 = KeyQueueUp (PopupFKey가 다루지 않는 키) / 떼는 신호는 프로그램에 가지 않음
;    · 담는 때 이 묶음이 *F6 up(KeyQueueUp만 함)보다 먼저 받아도 같은 KeyQueueUp을 같은 차례(그 뗌 스레드)로 함 + pend 지움 (코드 확인 2026-11-02)
;      / 팝업 열림의 뗌 변형($F5 up = KeyQueueUp, PopupFKey("", true) 뗌 = PopupFKey("", false, true))과도 하는 일이 같음
;  - 자리: 두 묶음 모두 팝업 단축키(#HotIf PopupManager.IsOpen·PopupFKey 뗌)보다 먼저 정의 - 같은 키의 #HotIf 변형이 여럿 맞으면 먼저 정의된 것이 받음
#HotIf KeyHeldQIdle()
$F5::
$F6::
$F7::
$F9::
$F10::
$F11:: return
#HotIf KeyHeldQ()
$F5 up:: KeyQueueUp(A_ThisHotkey)
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf

; [고른 키 'q'인지] 단축키 이름(hk - 빈 값이면 판정 중인 단축키 A_ThisHotkey)의 F키가 '누른 채 버림'(KeyQ.held 'q')인지 - 위 #HotIf (t10 시험)
;  - 0.10.0 (단축키 표): 바탕 키로 봄 (KeyBase - '$^F5 up' -> 'F5' / 예전 이름 '$F5'·'F12'는 같은 결과) / Hotkey() 조건 함수로도 씀 (hk = 단축키 이름)
KeyHeldQ(hk := "") {
    k := KeyBase((hk != "") ? hk : A_ThisHotkey)
    return (KeyQ.held.Has(k) && KeyQ.held[k] == "q")
}
; [위 묶음이 켜지는 때] 'q'인 키 + 담는 때가 아님 + 팝업이 닫힘 (다시 점검 key-1 - 위 묶음 머리 주석 / t10 시험)
KeyHeldQIdle(hk := "") => (KeyHeldQ(hk) && !KeyQueueCapturing() && !PopupManager.IsOpen)

; 7.7.0 (사용자 2026-10-27): F1~F4는 FKeyDown 한 곳으로 - 작업 중·선입력 키가 남았으면 줄에 담고, 아니면 지금처럼 (팝업이 열려 있으면 팝업 키, 아니면 그 작업)
;  - 7.7.0 점검 cap1 (2026-10-27): 같은 키 스레드를 2개까지 - 직접 누른 F2(1부)·증상 [F1](2부)이 그 단축키 안에서 도는 동안 같은 키를 다시 누르면
;    AHK 기본(1개)이 그 누름을 버려 담긴 키 순서가 한 칸씩 밀렸음 -> 둘째 누름은 FKeyDown이 줄에 담고 바로 끝남 (작업은 두 번 돌지 않음 - KeyQ.starting)
;  -> 0.10.0 (단축키 표): 등록은 KeysPlan [파트 0-2] - 작업 키 4개(기본 F1~F4)를 스레드 2개(T2)로 FKeyDown(키 글자) (0.9.0 $F1~$F4와 같음)

; [Shift+F1 · Shift+F2] 0.2.0 (사용자 2026-11-04) - ShiftFKeyDown
;  - Shift+F1: F1에서 업무예약·콜대기를 빼고 상담 화면 고객정보 읽기 -> HUD -> CSMS 조회만 (ShiftF1Read)
;  - Shift+F2: CSMS 계약 목록에서 하이라이트한 계약부터 아래로 보이는 계약번호를 모두 기억하는 F2 (ProcessStep3_Salesforce("multi") - 0.2.1: 구독계약번호 칸에는 첫 번호만)
;  - 단축키 우선순위 (2026-11-04 확인): 위 '#HotIf KeyQueueCapturing()' 아래 *F1·*F2(수식키를 함께 눌러도 걸림)와 이 +F1·+F2가 함께 있음
;    · AHK 도움말(#HotIf): '*F1과 F1은 따로 변형 묶음' - 어느 쪽이 이기는지는 적혀 있지 않음
;    · AHK v2 소스 hook.cpp(ChangeHookState·sort_most_general_before_least): 와일드카드(*) 단축키를 먼저 표에 넣고,
;      더 구체적인(와일드카드 없는) 단축키가 같은 키+수식키 칸을 나중에 덮어씀 -> Shift만 누른 F1은 늘 +F1이 받음 (Ctrl+Shift+F1 등은 지금처럼 *F1)
;    · 그래서 +F1·+F2는 #HotIf 없이 전역에 두고, 버릴 때(작업 중·선입력 키 남음·팝업·확인창·오류 창)를 ShiftFKeyDown이 스스로 판정
;      (작업 중 Shift+F1을 예전처럼 *F1의 KeyQueueStar가 흡수하던 것과 결과가 같음 - 담지 않고 버림 / 키를 실제로 눌러 본 시험은 하지 않음)
;  - 뗌: Shift를 누른 채 F1을 떼면 아래 +F1 up이, Shift를 먼저 떼면 $F1 up이 받음 - 둘 다 '누른 채' 기억(KeyQ.held "F1")을 지움
;  - 0.2.0 점검 key-2: 누름은 같은 키 스레드 2개 ($F1~$F4와 같음 - 점검 cap1) - Shift+F1 읽기·Shift+F2 1부는 이 단축키 스레드 안에서 돌므로
;    스레드 1개면 작업 중 다시 누른 Shift+F키를 AHK가 로그 없이 버리고('q'도 안 남음) 끝까지 누르고 있으면 끝난 뒤 다시 시작했음
;    -> 둘째 누름은 ShiftFKeyDown의 '작업 중'·'작업 시작 중' 갈래가 로그 한 줄 + 'q'로 버림 (작업은 두 번 돌지 않음)
;  -> 0.10.0 (단축키 표): 등록은 KeysPlan - Shift+F1·Shift+F2 키(기본 +F1·+F2)를 T2로 ShiftFKeyDown("F1"/"F2", 키 글자) + 뗌 KeyQueueUp (0.9.0과 같음)
;     (바꾼 키도 버리는 때는 같음 - 누른 채 기억·두 번 막기는 바탕 키 KeyBase)

; 스크립트가 쓰는 F키(F1~F4·F8·F12)의 KeyUp 이벤트도 OS/브라우저로 전달되지 않도록 전역 흡수 (F1 도움말 등 원천 차단)
;  (쓰지 않는 F5·F6·F7·F9~F11은 풀어 둠 - 아래 '팝업 오픈 시 보조 핫키'에서 팝업이 열려 있을 때만 사용, 사용자 요청)
;  - F6(창 등록)은 시작 시 등록 안내 + Alt+Q로 대신 / F7(HUD)은 F8(일시정지)에 합침 (2026-10-21 사용자 요청)
;    -> 0.6.0 (사용자 2026-11-07): 평소 F7 = HUD 끄기·켜기로 다시 둠 ([팝업 오픈 시 보조 핫키] 아래 - 0.10.0부터 KeysPlan이 조건 HudKeyIdle로 등록)
;  (7.7.0 점검 cap5: 뗌은 선입력의 '누른 채' 기억도 지움 - KeyQueueUp)
;  -> 0.10.0 (단축키 표): 이 뗌들은 KeysPlan이 등록 - 작업 키·일시정지 키 뗌 = KeyQueueUp / 다시 불러오기 키 뗌 = ReloadKeyUp (아래 [F12] 쪽)
;     (작업을 옮긴 원래 F키의 뗌은, 팝업 번호 키이면 0.9.0 F6처럼 누른 채 버림·팝업 흡수 기록이 있을 때만 받음 - 평소 뗌은 다른 프로그램으로)

; 크롬 창 등록 (옛 Alt 조합 단축키 중 Alt+Q만 유지 - Alt+` / Alt+1~4는 v6에서 없앰)
;  -> 0.10.0 (단축키 표): 등록은 KeysPlan - 창 등록 키(기본 $!q - 훅)로 LockTargetChrome

; [물결 키 메뉴] 7.6.0 (사용자 2026-10-27) - ` 키(물결표 ~가 적힌 키, 스캔 코드 029)를 Shift 없이 누르면 상담 값 붙여넣기 메뉴 (ShowTildeMenu)
;  - 수식키(Shift·Ctrl·Alt·Win)를 함께 누르면 이 단축키가 걸리지 않아 원래대로 (Shift+` = 물결표 ~ 글자 / '*' 없는 단축키는 다른 수식키가 눌려 있으면 안 걸림)
;  - 이 키를 누르면 ` 글자는 어느 창에도 들어가지 않음 (작업 중·확인창·팝업이 떠 있어 메뉴를 안 여는 때도 - 작업 중인 입력칸에 ` 글자가 끼지 않게)
;  - F8 일시정지 중에는 다른 단축키처럼 꺼짐 (그때는 ` 글자가 그대로 들어감)
;  - 0.6.0 (사용자 2026-11-06 Q5): 설정 창이 앞이면 이 단축키가 걸리지 않아 ` 글자가 설정 창 칸에 들어감
;  -> 0.10.0 (단축키 표): 등록은 KeysPlan - 물결 메뉴 키(기본 $SC029)를 조건 KeyCondNoSetWin(설정 창이 앞이 아님)으로 ShowTildeMenu

; ==========================================================
; [Esc] 비상 중지 (Emergency Kill Switch)
; 매크로 동작 중에 Esc를 누르면 진행 중인 모든 동작 즉시 올스톱 & 스크립트 리셋
; (세션 변수 및 HUD 정보는 안전 보존, 평상시에는 100% 정상 작동)
; ==========================================================
;  - cause: 멈춘 원인 ('Esc' / 'F12' / 멈춤 도우미가 넘긴 이유 '누르지 못함 - …' · '포커스 잃음(…)' 등)
;  - v7 (2026-10-23, 결정 c2 빼기·c5·c6 두기·w23 줄이기·w24 두기 + 명세 2장 1 '멈춤 한 길' / design_review B3 = base 3.6 초안):
;    · 맥락 문구(작업·F2 단계·경과)와 '안내창 뒤 원래 원인' 보정을 뺌 -> 기록은 멈춤 기록(StopRecord)·오류 파일 한 길로
;      (SafeClick 실패·포커스 잃음은 StopMacro가 안내창 전에 이미 기록함 = StopRecorded -> 안내창 중 Esc·F12로 불려도 다시 쓰지 않아 원래 이유가 남음)
;    · Esc·F12로 직접 멈추면 여기서 'STOP … 비상 중지 - 원인' + 오류 파일 / 'RUN [작업] 중단 - 비상 중지(원인)' 줄도 남김 ('중단'으로 찾을 수 있게)
;    · 새로고침 전에는 안내를 띄울 수 없으므로 마지막 오류 파일 이름은 HK_config.ini [Stop] File에 두고 새로 시작한 툴팁이 봄
;      (7.4.0 툴팁 간소화: 이름은 보이지 않고 기록이 있으면 '(로그 확인)'만)
;      ([Session] 구역은 SaveSessionState가 통째로 다시 쓸 수 있어 다른 구역에 둠)
EmergencyStopMacro(cause := "") {
    global IsMacroRunning, Step3Context, Step4ClipBakAll, Step4ClipBakText, LastPasteTick, PendingRelease
    global MacroName, StopRecorded, LastStopFile, HudIniFile   ;@실사용 대신: global MacroName, HudIniFile
    static stopping := false
    if (stopping)          ; 새로고침을 기다리는 동안 다시 들어온 Esc·F12·포커스 잃음 중지는 무시 (새로고침을 두 번 하지 않음)
        return
    stopping := true
    try KeyQueueCancel("비상 중지", false)   ; 7.7.0 선입력: 남은 키 취소 (로그 한 줄 - 새로고침하므로 툴팁 없음)
    ; 실행 중 표시는 중지 처리 내내 켜 둠 (복원·기록·새로고침 대기 사이에 F1~F4 새 매크로가 시작되지 않도록 - 시작되면 위 stopping 때문에 Esc로 멈출 수 없음)
    IsMacroRunning := true
    ; [눌러 둔 키 떼기] c5 두기 - 끊긴 매크로가 키를 누른 채였으면(F2 CSMS 표 오른쪽 칸 이동 40ms) 새로고침 전에 대신 뗌
    ;  (끊긴 스레드는 새로고침 대기 때문에 다시 실행되지 않음)
    if (PendingRelease != "") {
        try PendingRelease.Call()
        PendingRelease := ""
        Log("STOP 눌린 채 끊긴 키를 뗌")
    }
    StopRecommendWatcher()   ; (7.0.3 정리: 마우스 잠금 풀기를 뺌 - 잠그는 곳이 없음)
    PopupManager.Close()
    StopSoftphoneCallWatcher()
    StopStalePhoneRecheck()
    ; [클립보드 복원] 현재 진행 중인 매크로의 백업만 복원 (각 매크로 종료 시 백업이 비워지므로 과거 백업 오복원 없음)
    ;  - F2 진행 중: Step3ClipBak / F3·이력셋·변수 붙여넣기 진행 중: Step4ClipBak* / F1 진행 중: 백업 없음 -> 복원 생략
    ;  - [w23] ^v를 보낸 직후(1.5초 이내)이고 반영이 확인되지 않았으면 크롬·메모장이 아직 클립보드를 읽기 전일 수 있음 -> 0.5초 뒤 복원
    ;    (PasteAndConfirm이 반영을 확인하면 LastPasteTick을 0으로 비움 -> 확인된 붙여넣기 뒤에는 기다리지 않음)
    ;  - 이 대기는 실행 중 표시를 켠 채로 함 (대기 중 새 매크로 시작·F키 누출 차단 / 중단된 매크로 스레드는 이 스레드가 끝날 때까지 재개되지 않음)
    if (LastPasteTick && A_TickCount - LastPasteTick < 1500)
        Sleep(500)
    Step3Context := {}
    RestoreStep3Clipboard()
    if (IsObject(Step4ClipBakAll) || Step4ClipBakText != "") {
        SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText)
        Step4ClipBakAll := "", Step4ClipBakText := ""
    }
    why := (cause != "") ? cause : "원인 미상"   ;@실사용 빼기
    if (!StopRecorded && MacroName != "")   ;@실사용 빼기 - 안내창 경로(StopFor*)는 이미 기록함
        try StopRecord("비상 중지 - " why)   ;@실사용 빼기
    try LogRunEnd("중단 - 비상 중지(" why ")")   ;@실사용 빼기 - '중단'으로 찾을 수 있게 RUN 줄도 (실행 표시는 켠 채)
    if (LastStopFile != "")   ;@실사용 빼기
        try IniWrite(LastStopFile, HudIniFile, "Stop", "File")   ;@실사용 빼기 - 새로 시작한 뒤 툴팁 '(로그 확인)' (7.4.0: 이름은 안 보임)
    SaveSessionState(true)
    ; [새로고침 대기] w24 두기 - Reload()는 새 인스턴스를 띄우고 바로 돌아옴 -> 이 스레드가 바로 끝나면, 이 프로세스가 닫히기 전 수십 ms 동안
    ;  끊겼던 매크로 스레드(F3·이력셋 붙여넣기 등)가 이어서 실행돼 방금 되돌린 원래 클립보드를 붙이거나 덮어쓸 수 있음 (v6 리뷰에서 실측 재현)
    ;  -> 이 스레드에서 기다림 (끊긴 스레드는 이 스레드가 끝날 때까지 재개되지 않음 / 새 인스턴스가 기다리는 동안 이 프로세스를 닫음 - 실측 확인)
    ;  - 10초가 지나도 닫히지 않으면(새로고침 실패) 끊긴 작업이 이어지지 않도록 안내 후 종료
    Reload()
    Sleep(10000)
    Log("STOP 새로고침 뒤 10초 동안 이 프로세스가 닫히지 않음 (새로고침 실패) -> 종료")
    MsgBox("스크립트 새로고침에 실패했습니다.`n스크립트를 다시 실행해 주세요.", "비상 중지", "Icon! 0x40000")
    ExitApp()
}

; [비상 중지 키] 0.10.0 (단축키 표 - 예전 고정 '~*Esc::' 몸통): k = 비상 중지 키 (기본 "Esc" -> KeysPlan이 '~*Esc'(일시정지 예외 S)로 등록 - 0.9.0과 같음)
;  - 바꾼 키(사용자 2026-11-10 '비상 중지·팝업 닫기·콜대기 취소가 한 키'): 다른 프로그램으로 넘기지 않음($) / 콜대기 취소는 그 키 빠르게 두 번 그대로
;    / 설정 창 안의 Esc = [취소]는 창 관례라 그대로 Esc (바꾼 키는 설정 창이 앞이면 아무 일 없음) / 확인창(MsgBox)의 Esc·Enter도 Windows 그대로
StopKeyDown(k) {
    global IsMacroRunning, IsWaitingCall, IsConfirming, StaleRecheck, RegGuide
    ; v7 결정 c94 (2026-10-23): Esc 키 반복 구분(눌림 표시·~*Esc up)을 뺌
    ;  - 그 대신 [Q1 답 (나)] 미뤄 둔 통화 기록이 있으면(CallDeferPending) Esc로 콜대기를 취소하지 않고 안내만 (CallWaitEsc)
    ;    (선택 팝업을 Esc를 길게 눌러 닫을 때 키 반복이 'Esc 두 번'으로 세어져 미룬 통화 기록(#96·c96 - 핵심 기능)이 사라지지 않게)
    ;  - 미룬 통화가 없을 때 Esc를 0.5초 넘게 누르면 키 반복으로 콜대기가 취소될 수 있음 (원자료 #94 받아들인 동작)
    ;  - 선택 팝업이 열려 있으면 Esc 첫 누름은 팝업 쪽 변형(StopPopupKeyDown - KeysPlan 'popup')이 먼저 받음 (팝업 Esc 동작은 그대로)
    if KeyHeldByOther(k)   ; 0.10.0 재점검 rk-3: 같은 F키에 보조키를 붙인 작업 키(Ctrl+F11 등)로 시작한 뒤 보조키를 먼저 떼고 계속 누른 자동 반복 -> 비상 중지 아님 (기본 Esc는 해당 없음)
        return
    lab := KeyLabel(k)
    KeyQueueCancel(lab)   ; 7.7.0 선입력 (사용자 2026-10-27): Esc는 지금처럼 + 남은 키 취소 (남은 키가 없으면 아무것도 안 함)
    if (IsConfirming)     ; F2 계약번호 확인창·안내창의 Esc는 그 창 닫기로만 동작 (비상 중지 / 콜대기 취소 X)
        return
    if (IsMacroRunning) {
        EmergencyStopMacro(lab)
    } else if SettingsWinFront() {
        ; 0.1.0 점검 settings-3 (0.6.0 통합 설정 창): 설정 창이 앞이면 Esc는 설정 창 [취소]만 (창의 Escape 이벤트 - '~'라 창에도 감)
        ;  -> 아래 콜대기 취소·재확인 취소·창 등록 안내 끄기는 건너뜀 (작업 중 비상 중지는 위 그대로)
    } else if (IsWaitingCall) {
        ; [콜대기 취소는 Esc 두 번] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A) - c7 두기
        ;  - 이 단축키(~*Esc)는 모든 창의 Esc를 받으므로, 다른 프로그램에서 대화상자를 닫으려고 누른 Esc 한 번에 콜대기가 끝나던 문제 방지
        ;  - Esc 한 번 = 취소하지 않고 안내만 / 0.5초 안에 두 번째 Esc = 대기 취소 (CallWaitEsc)
        ;  - Esc는 '~'라 지금처럼 다른 프로그램에도 그대로 전달
        CallWaitEsc(A_TickCount)
    } else if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        Tip("❌ [F1] 재확인 취소", 1500)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27 - 이 단축키의 툴팁 2개)
    } else if (RegGuide.active) {
        StopRegGuide("❌ 창 등록 안내 끔 - 필요하면 Alt+Q")
    }
}

; F8: 자동화 일시정지 / 가동 + HUD 숨김 / 표시 (기존 F7 HUD 토글을 합침 - HUD가 보이면 가동 중, 안 보이면 일시정지)
;  - 0.6.0 (사용자 2026-11-07 F7): F7로 HUD를 끈 동안은 HUD가 안 보여도 가동 중일 수 있음 - F8 다시 켜기 안내 끝에 ' · HUD 꺼짐 (F7)' (점검 C6)
;  - 자동화 진행 중(실행 중 표시)에는 무시: 이 단축키($F8)가 진행 중 F키 흡수(*F8)보다 먼저 실행되어, 진행 도중 누르면 일시정지가 켜지고
;    진행 중 F키 차단 단축키까지 함께 꺼지던 문제 방지 (멈추려면 Esc) - 확인창(IsConfirming)이 떠 있는 동안도 같음
;  - 7.7.0 선입력 (사용자 2026-10-27 점검 뒤 'F8도 다른 키처럼 담음'): 작업 중·남은 키가 있으면 줄에 담음 (증상·이력셋 8번을 미리 고름)
;    -> 그때는 일시정지가 아님 (작업 중에는 원래 무시 / 남은 키가 있는 동안 일시정지하려면 먼저 Esc로 남은 키 취소)
;    · 같은 키 스레드 2개 (팝업에서 직접 고른 [F8] 작업이 도는 동안 다시 누른 F8도 담음 - 위 $F1~$F4와 같은 이유 cap1)
;  - 0.10.0 (단축키 표 - 예전 고정 '$F8::' 몸통): k = 일시정지 키 (기본 "F8" -> KeysPlan이 '$F8'을 T2·일시정지 예외(S)로 등록, 뗌 KeyQueueUp - 0.9.0과 같음)
;    · 담기·팝업 번호는 그 키가 팝업 번호 키일 때만 (KeyQueueRole - 기본 F8 = 8번) / 팝업 번호가 아닌 키는 팝업이 열려 있으면 아무 일 없음 (개발 결정 -
;      일시정지 중에는 팝업 키가 꺼져 팝업을 닫을 수 없음, 위 RegGuideTick 주석) + 짧게 두 번 막기는 그 키로 직접
PauseKeyDown(k) {
    global IsMacroRunning, IsConfirming, IsWaitingCall, StaleRecheck, HudOff
    if KeyHeldByOther(k)   ; 0.10.0 재점검 rk-2: 다른 키(보조키 있는 작업 키 등)가 남긴 'q' 자동 반복 -> 일시정지를 켜고 끄지 않음 (기본 F8은 KeyQueueTake가 같은 'q'를 버림)
        return
    role := KeyQueueRole(k)
    if (!A_IsSuspended && role && KeyQueueTake(k))
        return
    if ((A_IsSuspended || !role) && KeyQueueDup(KeyBase(k)))   ; 7.7.1 확인: 일시정지 중에도 F8 짧게 두 번 -> 둘째 무시 (일시정지가 바로 풀리지 않게 - 작업 밖은 KeyQueueTake가 봄)
        return
    if (!A_IsSuspended && (IsMacroRunning || IsConfirming))
        return
    if (!A_IsSuspended && PopupManager.IsOpen) {
        if (role)
            KeyDispatch(k)
        return
    }
    Suspend(-1)
    SetHudVisible(!A_IsSuspended)
    ; 7.4.0 툴팁 간소화 (사용자 2026-10-27) / 0.6.0 UI/UX T4 (사용자 선택 2026-11-07): 일시정지는 단축키만 끔 - 콜대기·재확인 감시가 계속 돌면 그렇게 알림 (4초)
    ;  (Esc는 #SuspendExempt 안이라 일시정지 중에도 콜대기·재확인 취소가 됨 / 일시정지 동안은 콜대기 안내를 되살리지 않음 - TipBgShow, 다시 켜면 되살아남)
    if (A_IsSuspended)
        Tip(PauseTipText(IsWaitingCall, StaleRecheck.active), (IsWaitingCall || StaleRecheck.active) ? 4000 : 2500)
    else
        Tip("ℹ️ 다시 가동" (HudOff ? " · HUD 꺼짐 (F7)" : ""), 2000)   ; (0.6.0 점검 C6: F7로 끈 HUD는 다시 켜도 숨어 있음 - 시작 안내와 같은 꼬리 / 0.10.0: F7은 Tip이 바뀐 HUD 키로 - KeyText)
}

; [일시정지 툴팁 글] 0.6.0 UI/UX T4 - 콜대기 중·재확인 중이면 감시가 계속 돎을 알림 (순수 함수 - t5)
PauseTipText(waiting, recheck) {
    return waiting ? "ℹ️ 일시정지 - 콜대기는 계속 (F8: 다시 켜기 / Esc 두 번: 콜대기 취소)"
         : recheck ? "ℹ️ 일시정지 - 재확인은 계속 (F8: 다시 켜기 / Esc: 재확인 취소)" : "ℹ️ 일시정지 (F8: 다시 켜기)"
}

; [다시 불러오기 키] 0.10.0 (단축키 표 - 예전 고정 '$F12::' 몸통): k = 다시 불러오기 키 (기본 "F12" -> KeysPlan이 '$F12'를 일시정지 예외(S)로 - 0.9.0과 같음)
;  - 작업 중이면 비상 중지 / 팝업이 열려 있으면 ReloadPopupKeyDown / 뗌 ReloadKeyUp
;  - '고른 키' 자동 반복 무시는 그 키가 팝업 번호 키일 때만 (ActionKey = 팝업 번호 이름 - KeyPopSlot)
ReloadKeyDown(k) {
    global IsMacroRunning
    slot := KeyPopSlot(k), lab := KeyLabel(k)
    if (IsMacroRunning) {   ; 매크로 진행 중 새로고침은 비상 중지 경로로 처리 (클립보드 백업 복원 후 리로드)
        if KeyHeldByOther(k)   ; 0.10.0 재점검 rk-3: Ctrl+F12 같은 작업 키로 시작한 뒤 보조키를 먼저 뗀 F12 자동 반복 -> 비상 중지 아님
            return
        ; 팝업에서 F12로 고른 작업(F12 이력셋·변수 붙여넣기 등)이 진행 중이고 F12를 처음 누른 채 그대로면 그 키의 자동 반복 -> 무시
        ;  (비상 중지로 이어지던 문제 방지 / 한 번 뗀 뒤 다시 누르면 $F12 up이 '고른 키'를 지워 비상 중지됨 - Esc는 언제나 비상 중지)
        if (slot != "" && PopupManager.Busy && PopupManager.ActionKey == slot && GetKeyState(KeyBase(k), "P"))
            return
        EmergencyStopMacro(lab)   ; (7.7.0: 남은 선입력 키는 비상 중지가 취소)
        return
    }
    ; 0.0.1 점검 key-1 (사용자 선택 '모든 팝업에서 버림'): 팝업에서 F12를 고르고 작업이 끝날 때까지 누르고 있던 키(KeyQ.held 'q')의 자동 반복 -> 새로고침하지 않음
    ;  (뗀 뒤 다시 누르면 $F12 up이 'q'를 지워 지금처럼 새로고침 / 작업 중 갈래(비상 중지)는 그대로)
    if KeyHeldQ(k)
        return
    KeyQueueCancel(lab, false)   ; 7.7.0 선입력: 새로고침 전 남은 키 취소 (로그 한 줄 - 툴팁은 아래 새로고침 안내)
    Tip("ℹ️ 스크립트 새로고침", 800)
    Reload()
}

; [다시 불러오기 키 뗌] F12로 고른 팝업 작업이 진행 중이면 '고른 키'를 지움 -> 그 뒤 다시 누른 F12는 자동 반복이 아니므로 비상 중지로 (위 ReloadKeyDown)
;  - 0.10.0: 예전 고정 '$F12 up::' 몸통 (팝업이 열려 있으면 KeysPlan 'popup' 뗌 변형이 KeyQueueUp만 - 0.9.0 팝업 '$F12 up'과 같음)
ReloadKeyUp(k) {
    KeyQueueUp(k)
    slot := KeyPopSlot(k)
    if (slot != "" && PopupManager.ActionKey == slot)
        PopupManager.ActionKey := ""
}

; ==========================================================
; [팝업 오픈 시 보조 핫키 (F5 / F6 / F7 / F9 ~ F12 / Esc)]
;  - F6·F7·F9·F10·F11: 스크립트는 선택 팝업(6·7·9~11번 항목)이 열려 있을 때만 사용 -> 평소에는 다른 프로그램의 원래 기능 그대로
;    팝업에서 누른 키는 뗄 때 신호도 흡수 (누르는 순간 팝업이 닫혀도 떼는 신호만 프로그램에 가서 F10 메뉴줄이 열리지 않도록)
; ==========================================================
#HotIf KeyFixedPopup()   ; (0.10.0 점검 key-1·2·3: 팝업 열림 + 비상 중지·다시 불러오기·창 등록 키가 아닌 F키 - 그 키들은 KeysPlan 변형이 받음 / 기본값이면 0.9.0 'PopupManager.IsOpen'과 같음)
$F5:: FKeyDown("F5")   ; 7.7.0: 선입력 키가 남았으면 줄에 담음, 아니면 지금처럼 팝업 5번 (FKeyDown)
$F5 up:: KeyQueueUp("F5")
$F6::  PopupFKey("F6")
$F7::  PopupFKey("F7")
$F9::  PopupFKey("F9")
$F10:: PopupFKey("F10")
$F11:: PopupFKey("F11")
; Esc·F12: 팝업이 열린 채 자동화가 진행 중이면(드묾) 비상 중지가 우선 (이 단축키가 전역 Esc·F12보다 먼저 실행되어, 팝업 닫기·선택만 되고 비상 중지가 안 되던 문제 방지)
;  - 확인창(IsConfirming)이 떠 있으면 Esc는 기존처럼 팝업 취소 (비상 중지 대상 아님)
;  - 비상 중지 원인 인자(개선사항 5번 ⑤): 팝업이 열린 채 누른 경우를 '(팝업 열림)'으로 구분
;  - 7.7.0 선입력 (사용자 2026-10-27): 팝업 닫기·팝업 [F12]도 지금처럼 + 남은 키 취소 (비상 중지 쪽은 비상 중지가 취소)
;  - 0.10.0 (단축키 표): 팝업이 열렸을 때의 다시 불러오기 키·비상 중지 키는 아래 두 함수 (KeysPlan 'popup' 변형 - 기본 '$F12'·'Esc', 일시정지 예외 아님 - 0.9.0과 같음)
#HotIf

; [팝업이 열렸을 때 다시 불러오기 키] 예전 팝업 '$F12::' 몸통 - 팝업 번호 키가 아니면(번호를 옮김) 흡수만 (개발 결정 - 팝업이 떠 있는 동안 새로고침하지 않음)
ReloadPopupKeyDown(k) {
    global IsMacroRunning
    if (IsMacroRunning) {
        if KeyHeldByOther(k)   ; (재점검 rk-3 - 위 ReloadKeyDown과 같음)
            return
        EmergencyStopMacro(KeyLabel(k) "(팝업 열림)")
        return
    }
    if (KeyPopSlot(k) == "")
        return
    if KeyHeldQ(k)   ; 0.0.1 점검 key-1: 앞 팝업에서 고르고 계속 누르던 F12의 자동 반복 -> 새 팝업에서 고르지 않음 (전역 $F12와 같게)
        return
    KeyQueueCancel(KeyLabel(k))
    PopupManager.HandleKey(k)
}
; [팝업이 열렸을 때 비상 중지 키] 예전 팝업 'Esc::' 몸통 (Esc는 막음 - 팝업 닫기)
;  - 설정 창이 앞이면: Esc면 설정 창 [취소] (이 단축키가 Esc를 먹어 창의 Escape 이벤트가 오지 않으므로 직접) / 바꾼 키면 아무 일 없음 (창 [취소]는 Esc 그대로 - 사용자 2026-11-10)
StopPopupKeyDown(k) {
    global IsMacroRunning, IsConfirming
    if KeyHeldByOther(k)   ; (재점검 rk-3 - 위 StopKeyDown과 같음)
        return
    if (IsMacroRunning && !IsConfirming) {
        EmergencyStopMacro(KeyLabel(k) "(팝업 열림)")
        return
    }
    if SettingsWinFront() {   ; 0.1.0 점검 settings-3 (0.6.0 통합 설정 창): 설정 창이 앞이면 설정 창 [취소]만 (팝업은 그대로)
        if (k == "Esc")
            SettingsCancel()
        return
    }
    KeyQueueCancel(KeyLabel(k))
    PopupManager.Cancel()
}

#HotIf KeyFixedPend()   ; (0.10.0 점검 key-2: 예전 PopupFKey("", true) + 비상 중지·다시 불러오기·창 등록 키는 뺌 - 그 키의 뗌은 KeysPlan ReloadKeyUp 등)
$F6 up::
$F7 up::
$F9 up::
$F10 up::
$F11 up:: PopupFKey("", false, true)
#HotIf

; [F7 = HUD 끄기·켜기] 0.6.0 (사용자 2026-11-07) - 평소(작업 밖·담는 때 아님·팝업 닫힘)만 (HudKeyIdle - 위 [파트 5] HudUserToggle 머리 주석)
;  - 같은 $F7의 다른 묶음(KeyHeldQIdle 자동 반복 버림·팝업 7번)이 먼저 정의되어 먼저 받음 / 담는 때는 이 묶음이 꺼져 *F7(KeyQueueStar)이 지금처럼 담음
;  - 뗌은 KeyHeldQ 뗌 묶음이 받음 (받은 누름을 'q'로 기억 - 뗌 신호도 크롬으로 가지 않음)
;  - 0.10.0 (단축키 표): 등록은 KeysPlan - HUD 키(기본 $F7)를 조건 HudKeyIdle로 HudUserToggle(키 글자) (Hotkey()는 고정 라벨 뒤에 만들어져 차례도 0.9.0과 같음)

; 팝업에서 F6·F7·F9~F11을 누름(k) / 그 키를 뗄 때 흡수할지 확인(checkUp) / 뗀 뒤 정리(releaseUp)
;  - #HotIf 판정 중의 A_ThisHotkey = 판정 중인 단축키 이름 ("$F9 up" 등)
;  - 눌린 기록은 3초 뒤 무효 (자동화 진행 중 차단 단축키가 대신 뗌 신호를 받아 기록이 남은 경우, 다음 평소 F키를 막지 않도록)
;  - 7.7.0 선입력 (사용자 2026-10-27): 선입력 줄에 담는 누름이면(KeyQueueTake) 팝업 키로 쓰지 않음 - 뗄 때 흡수 기록은 그대로 남김
;  - 0.10.0 (단축키 표): hk = 단축키 이름 (Hotkey()로 등록한 변형·조건 함수가 넘김 - "" 이면 지금처럼 A_ThisHotkey) / k = 키 글자 (숫자 "1" 등 팝업 번호 키도)
; [고정 팝업 라벨이 받을지] 0.10.0 점검 key-1·2·3 (2026-11-10) - 위 '#HotIf KeyFixedPopup()'·'#HotIf KeyFixedPend()' 묶음 ($F5~$F11)
;  - 팝업 열림(뗌은 흡수 기록) + 그 키가 비상 중지·다시 불러오기·창 등록 키가 아님 (KeyTbl.popOwn)
;    -> 그 세 키를 F5~F11로 옮기면 팝업이 떠 있어도 KeysPlan 변형(비상 중지·팝업 닫기 / 다시 불러오기·작업 중 비상 중지 / 창 등록 메뉴 바꾸기·닫기)이 받음
;    (같은 키에 맞는 비전역 변형이 여럿이면 먼저 만든 고정 라벨이 받아 그 기능이 막혔음 - 기본값이면 세 키가 F12·Esc·Alt+Q라 0.9.0과 같음)
;  - hk: 판정 중인 단축키 이름 ("" = A_ThisHotkey - #HotIf 판정 중 / 시험이 넘김)
KeyFixedPopup(hk := "") => (PopupManager.IsOpen && !KeyTbl.popOwn.Has(KeyBase((hk != "") ? hk : A_ThisHotkey)))
KeyFixedPend(hk := "") => (!KeyTbl.popOwn.Has(KeyBase((hk != "") ? hk : A_ThisHotkey)) && PopupFKey("", true, false, (hk != "") ? hk : A_ThisHotkey))

PopupFKey(k, checkUp := false, releaseUp := false, hk := "") {
    static pend := Map()
    key := KeyBase((hk != "") ? hk : A_ThisHotkey)   ; (셋째 점검 sf-1: 바탕 키 - 재통화 팝업 '$+F5 up'도 'F5' / 예전 이름 '$F9 up'은 같은 'F9')
    if (checkUp)
        return (pend.Has(key) && A_TickCount - pend[key] < 3000)
    if (releaseUp) {
        if pend.Has(key)
            pend.Delete(key)
        KeyQueueUp(key)   ; 7.7.0 점검 cap5
        return
    }
    pend[k] := A_TickCount
    if !KeyQueueTake(k)
        KeyDispatch(k)
}

; ##########################################################
; ## [파트 0] 화면 글·기록 - 툴팁 · 작업 시작/끝 · 전역 오류 · 실행 로그 · 오류 파일 · 멈춤 도우미 (7.5.0 라이브러리에서 옮김)
; ##########################################################
;  - 7.5.0 (사용자 2026-10-27): 자주 고치는 화면 글·기록을 라이브러리 L1·L2(+ L3·L5 일부)에서 이 파일로 옮김
;    -> 툴팁·멈춤 안내·로그·오류 파일·작업 끝 처리(EndMacro)를 고쳐도 업무 PC에서 HK.ahk 하나만 옮기면 됨
;    · 동작·문구는 그대로 (옮기기만) / 전역 초기값은 맨 위 [화면 글·기록 전역] (라이브러리 구역 위)
;  - 라이브러리 구역이 부르는 이 파트 함수: Log · StopForBgClickFail · StopForFocusLost (0.7.0까지 라이브러리 머리 [약속] 이름 - 0.8.0 한 파일이 되어 약속 목록은 뺌)
;  - 라이브러리 구역에 남은 기반: KStr · WaitUntil · StepWaitLog · WaitStableRect · WaitMs · OptGet (L1) · MaskDigits (L2) + L3~L7

; (7.5.0 라이브러리 L1에서 옮김 - 툴팁)
; 툴팁 표시 (단일 타이머 재사용 -> 타이머 누적 방지)
; ms = 0 이면 자동 숨김 없이 계속 표시 (진행 상황 안내용)
; -> 이전에 예약된 숨김 타이머를 반드시 취소해 진행 툴팁이 도중에 사라지지 않도록 함
;  - v7 (2026-10-23, 결정 c11 빼기): 툴팁 문구를 실행 로그에 남기던 'TIP' 줄과 셋째 인자(로그 문구)를 없앰
;    -> 멈춘 이유는 멈춤 도우미(StopMacro)가 로그 한 줄·오류 파일로 남김 / 완료·진행 안내는 화면에만
;  - 0.6.0 UI/UX T1 (사용자 선택 2026-11-07 '바탕 안내 되살리기'): ms = 0으로 띄운 안내(작업 진행·콜대기·재확인)를 바탕 안내로 기억 (TipBg)
;    · 셋째 인자 bg: 바탕 종류 'run'(작업 진행 - 기본) / 'wait'(콜대기 안내 - 이름 'call'은 클래스의 Call 메서드와 겹쳐 실행 중 오류가 나서 'wait') / 'recheck'(직전 고객 재확인 안내) - 부르는 곳이 넘김
;      (작업 안에서 띄우는 재확인 안내·콜대기 중 F2 진행 안내처럼 IsMacroRunning만으로는 종류를 가를 수 없어서 - 검증 의견)
;    · 짧은 툴팁(ms > 0)이 끝나면 HideTip이 바로 지우는 대신 바탕 안내가 아직 맞는지 보고 다시 띄움 (TipBgShow - TipSeq를 올리지 않음)
;    · 작업 밖에서 띄운 짧은 툴팁(작업 전 거절·작업 뒤 안내)은 작업 시작 전에 미리 띄운 진행 안내를 버림 (그 작업이 시작되지 않음)
;  - 툴팁 꼴 (0.6.0 UI/UX 사용자 2026-11-07 '모든 툴팁은 일관성 있고 간결하고 명료하게'): '기호 [작업] 핵심 한 마디 (할 일)' 한 줄
;    · 기호: ✅ 다 끝남 / ⚠️ 할 일 있음·멈춤·못 함·거절 / 🚀 작업 중 / 📞 콜대기·통화 / ❌ 취소·끝 / ℹ️ 알림 / 📋 복사함만
;    · 개수·열 이름·판정 이유 같은 내부 사정은 로그에만 / 직접 할 일이 남은 '완료'는 ⚠️
;  - 0.6.0 상태 줄 (사용자 선택 2026-11-07 '툴팁 -> HUD 상태 줄'): HUD가 보이면(HudStatusOn) 툴팁 대신 HUD 맨 아래 상태 줄에 씀 (남은 툴팁은 지움)
;    · ms가 있으면 그만큼 보인 뒤 HideTip이 바탕 안내(TipBg)로, 없으면 '마지막 결과 흐리게'로 (HudStatusRest) / HUD가 안 보이면(F8·F7·HUD 없음) 예전처럼 툴팁
;    · 결과 글(✅·⚠️·❌ + ms > 0)은 HUD가 안 보여도 마지막 결과로 기억 (HudStatusRemember) / TipSeq는 예전처럼 Tip마다 +1 (콜대기 경고 되돌리기 판정 그대로)
;    · 0.6.0 사용자 선택 (2026-11-07 상태 줄 점검 뒤 C7 '작업 결과만 남김'): 넷째 인자 mem 거짓 = 마지막 결과로 기억하지 않음
;      (거절·준비·등록 안내 - '⚠️ 다른 작업 중'·'⚠️ [변수] 값 없음'·시작 안내 등은 정한 시간만 보임 / 작업 결과(완료·멈춤·취소·콜대기 끝)만 기억)
;  - 0.9.0 점검 reg-1·csms-6·reg-5: 작업 중에 자동 등록한 창 알림(TipBg.autoNote)이 있으면 결과 안내(짧은 툴팁 + '✅·⚠️·❌ [작업]'으로 시작)
;    첫 줄 끝에 ' · 상담 창 자동 등록' 꼴로 한 번 붙이고 비움 (완료·멈춤 안내를 가리지 않게 - 실사용판 멈춤 둘째 줄(할 일)은 그대로 둘째 줄 - AutoNoteTail)
;    · 재점검 code-1·docs-1: 결과로 기억하는 툴팁(mem 참)에만 - 거절·경고(mem 거짓 - '⚠️ [변수] 값 없음'·콜대기 소프트폰 경고 등)에는 붙이지 않음
;  - 0.10.0 (단축키 표): 글 안 키 이름을 바뀐 키로 (KeyText - 머리 '[작업]'은 작업 이름이라 그대로 / 모두 기본값이면 글 그대로)
;    · keyed: 이미 바꿔 끼운 글 (멈춤 도우미 - 두 번 바꾸면 맞바꾼 키가 되돌아감, 점검 txt-1)
;    · 바탕 안내(ms 0)는 바꾸기 전 글을 기억하고 보일 때마다 바꿔 끼움 (TipBgShow - [저장]으로 키를 바꾸면 다음에 보일 때 새 키, 점검 txt-7)
;    · 재점검 rt-3: rawMsg = keyed 글의 바꾸기 전 글 (멈춤 도우미) - HUD 마지막 결과·짧은 안내 되살리기는 바꾸기 전 글을 기억하고 보일 때마다 지금 키로 (HudStatusRest·HudTipHide)
Tip(msg, ms := 2000, bg := "", mem := true, keyed := false, rawMsg := "") {
    global TipSeq, IsMacroRunning, MacroStartTick
    raw := (keyed && rawMsg != "") ? rawMsg : msg
    if (ms > 0 && mem && TipBg.autoNote != "" && RegExMatch(raw, "^(✅|⚠️|❌) \[")) {
        raw := AutoNoteTail(raw, &nt)
        if (keyed)
            msg := (p := InStr(msg, "`n")) ? SubStr(msg, 1, p - 1) nt SubStr(msg, p) : msg nt
    }
    if (!keyed)
        msg := KeyText(raw, true)
    TipSeq += 1   ; 툴팁 순번 (3차 점검 T1 - 모양·동작은 그대로, 순번만 셈)
    TipShowNow(msg, (ms > 0) ? "tip" : "bg")
    if (ms > 0) {
        if (mem)
            HudStatusRemember((keyed && rawMsg == "") ? msg : raw)   ; 0.6.0 상태 줄: 마지막 결과 (C7: 작업 결과만) / 0.10.0 rt-3: 바꾸기 전 글
        TipBg.shown := ""
        TipBg.tipText := msg, TipBg.tipUntil := A_TickCount + ms   ; 0.6.0 점검 A3: 짧은 안내 글·끝 시각 (HUD 칸 복사 안내가 덮었다 끝나면 남은 시간만큼 되살림 - HudTipHide)
        TipBg.tipRaw := (keyed && rawMsg == "") ? "" : raw            ; (0.10.0 rt-3: 바꾸기 전 글 - "" 이면 tipText 그대로)
        if (!IsMacroRunning)   ; T1: 작업 밖 짧은 툴팁 -> 작업 시작 전에 띄운 진행 안내는 버림 (작업이 시작되지 않았거나 이미 끝남)
            TipBg.run := ""
    } else {
        TipBg.tipUntil := 0   ; (바탕 안내가 오면 짧은 안내는 끝 - 아래 HideTip 타이머도 끔)
        kind := (bg != "") ? bg : "run"
        TipBg.%kind% := keyed ? msg : raw   ; (0.10.0 점검 txt-7: 바꾸기 전 글 - TipBgShow가 보일 때 바꿔 끼움 / 기본값이면 같은 글)
        TipBg.shown := kind
        if (kind == "run")   ; 어느 작업의 진행 안내인지 (-1 = 작업 시작 전에 미리 띄움 - F2 '누르자마자' 진행 안내, BeginMacro가 이어받음)
            TipBg.runTick := IsMacroRunning ? MacroStartTick : -1
    }
    SetTimer(HideTip, (ms > 0) ? -ms : 0)
}

; [툴팁 숨김] 짧은 툴팁 시간이 끝남(타이머) 또는 바로 숨김 - 0.6.0 T1: 맞는 바탕 안내가 있으면 지우지 않고 그것을 다시 띄움
;  - 0.6.0 상태 줄: 바탕 안내가 없으면 툴팁을 지우고, HUD가 보이면 상태 줄은 '마지막 결과 흐리게'로
;  - 0.6.0 점검 C5: 상태 줄에 HUD 칸 복사 안내(src 'hud')가 보이는 중이면 상태 줄은 건드리지 않음 (그 안내가 일찍 지워지지 않게 - 끝나면 HudTipHide가 바탕 안내·마지막 결과로)
HideTip() {
    TipBg.tipUntil := 0
    if (HudStatusOn() && HudStat.src == "hud") {
        ToolTip(), TipBg.shown := ""
        return
    }
    if TipBgShow()
        return
    ToolTip(), TipBg.shown := ""
    if HudStatusOn()
        HudStatusRest()
}

; [안내 글 보이기] 0.6.0 상태 줄 - HUD가 보이면 상태 줄(src: "tip" 짧은 안내 / "bg" 바탕 안내) + 남은 툴팁 지움, 안 보이면 툴팁 (Tip·TipBgShow 공통)
TipShowNow(msg, src) {
    if HudStatusOn() {
        ToolTip()
        HudStatusShow(msg, src)
    } else
        ToolTip(msg)
}

; [바탕 안내] 0.6.0 UI/UX T1 (사용자 선택 2026-11-07) - 계속 떠 있어야 하는 안내 글을 종류별로 기억 (TipBg.shown = 지금 보이는 바탕 종류, "" = 짧은 툴팁이거나 없음)
class TipBg {
    static run     := ""   ; 작업 진행 안내 (그 작업 중일 때만 맞음 - EndMacro가 비움)
    static runTick := 0    ; 그 진행 안내를 띄운 작업 (MacroStartTick / -1 = 작업 시작 전 - BeginMacro가 이어받거나 버림)
    static wait    := ""   ; 콜대기 안내 (IsWaitingCall일 때만 - StopSoftphoneCallWatcher가 비움)
    static recheck := ""   ; 직전 고객 재확인 안내 (StaleRecheck.active일 때만 - StopStalePhoneRecheck가 비움)
    static shown   := ""
    static tipText := ""   ; 0.6.0 점검 A3: 지금 짧은 안내 글 (Tip(글, ms > 0))
    static tipRaw  := ""   ; 0.10.0 재점검 rt-3: 그 글의 바꾸기 전 글 (HudTipHide가 지금 키로 바꿔 끼움 / "" = tipText 그대로)
    static tipUntil := 0   ;  그 안내가 끝날 시각 (A_TickCount / 0 = 없음 - HideTip·TipHideNow·바탕 안내가 0으로)
    static autoNote := ""  ; 0.9.0 점검 reg-1·csms-6·reg-5: 작업 중에 자동 등록한 창 이름 ('상담 창·CSMS 창' 꼴 - WinAutoRegister가 모음, 다음 결과 안내에 Tip이 붙이고 비움)
}

; [자동 등록 알림 꼬리] 0.9.0 재점검 code-1·docs-1 (공통 도우미 - Tip·StopMacro 안내창·새로고침 길·AutoNoteFlush)
;  - 모아 둔 알림(TipBg.autoNote)이 있으면 msg 첫 줄 끝에 ' · 상담 창·CSMS 창 자동 등록' 꼴을 붙이고 알림을 비움 (없으면 msg 그대로)
;  - &tail: 붙인 꼬리 (없으면 "") - StopMacro가 안내창 첫 줄에도 같은 꼬리를 붙임 / 둘째 줄(실사용판 할 일 40자)은 건드리지 않음
AutoNoteTail(msg, &tail := "") {
    tail := ""
    if (TipBg.autoNote == "")
        return msg
    tail := " · " TipBg.autoNote " 자동 등록"
    TipBg.autoNote := ""
    p := InStr(msg, "`n")
    return p ? SubStr(msg, 1, p - 1) tail SubStr(msg, p) : msg tail
}

; [남은 자동 등록 알림] 0.9.0 재점검 code-2·docs-1 - 작업이 결과 툴팁 없이 끝났을 때(F1 업무예약·콜대기 -> 콜대기 바탕 안내, F2 1부 -> 증상 팝업 등)
;  EndMacro가 0.3초 뒤로 걸어 둠 -> 그사이 결과 안내가 알림을 가져가지 않았으면 짧은 툴팁 '✅ 상담 창 자동 등록' 꼴 2초 한 번 (끝나면 HideTip이 콜대기 등 바탕 안내로 되돌림)
;  - 다음 작업이 이미 돌면 그 작업 결과 안내에 붙도록 둠 / 확인창·안내창이 떠 있으면 0.5초 뒤 다시 봄
AutoNoteFlush() {
    global IsMacroRunning, IsConfirming
    if (TipBg.autoNote == "" || IsMacroRunning)
        return
    if (IsConfirming) {
        SetTimer(AutoNoteFlush, -500)
        return
    }
    note := TipBg.autoNote
    TipBg.autoNote := ""
    Tip("✅ " note " 자동 등록", 2000, , false)
}

; [맞는 바탕 안내 다시 띄우기] 작업 진행 > 재확인 > 콜대기 차례로 지금도 맞는 것 하나를 ToolTip으로 (Tip을 거치지 않아 TipSeq가 그대로 -> 콜대기 소프트폰 경고 되돌리기 판정과 부딪히지 않음)
;  - F8 일시정지 중이면 띄우지 않음 (F1 등 단축키가 꺼져 안내 글의 'F1: 기록'이 맞지 않음 - 다시 켜면 '다시 가동' 툴팁이 끝난 뒤 되살아남)
;  - 콜대기 소프트폰 창 못 찾음 경고(4초)가 끝난 뒤에도 콜대기 안내가 되살아남 (감시는 계속 돎 - 창을 다시 찾으면 WatchSoftphoneCall이 한 번 더 띄움)
;  - 반환 true = 띄움 / 읽다 오류(시험처럼 전역이 없음)면 false
TipBgShow() {
    global IsMacroRunning, IsWaitingCall, StaleRecheck, MacroStartTick
    k := ""
    try {
        if (A_IsSuspended)
            return false
        k := (TipBg.run != "" && IsMacroRunning && TipBg.runTick == MacroStartTick) ? "run"
           : (TipBg.recheck != "" && StaleRecheck.active) ? "recheck"
           : (TipBg.wait != "" && IsWaitingCall) ? "wait" : ""
    }
    if (k == "")
        return false
    TipShowNow(KeyText(TipBg.%k%, true), "bg")   ; 0.6.0 상태 줄: HUD가 보이면 상태 줄 (TipSeq는 그대로) / 0.10.0 점검 txt-7: 지금 키 이름으로
    TipBg.shown := k
    return true
}

; [작업 끝 바탕 안내] EndMacro가 부름 - 작업 진행 안내를 비우고, 그 진행 안내가 아직 보이는 채면(짧은 툴팁이 덮지 않음) 콜대기·재확인 안내로 바꿈
;  - 짧은 툴팁(완료·멈춤 안내)이 떠 있으면 그대로 둠 (그 툴팁이 끝날 때 HideTip이 되살림) / 맞는 바탕 안내가 없으면 보이는 글 그대로 (예전과 같음)
;  - 0.6.0 상태 줄: 상태 줄에 보이던 진행 안내('🚀 … 중')는 남기지 않고 '마지막 결과 흐리게'로 (툴팁 길은 예전처럼 그대로)
TipBgEndRun() {
    TipBg.run := ""
    if (TipBg.shown == "run" && !TipBgShow() && HudStatusOn()) {
        TipBg.shown := ""
        HudStatusRest()
    }
}

; [바로 숨김] 안내창을 띄우기 전 등 - 짧은 툴팁 타이머도 끄고 지움 (바탕 안내 기억은 그대로 - 안내창이 닫힌 뒤 TipBgShow로 되살림)
;  - 0.6.0 상태 줄: 상태 줄은 '마지막 결과 흐리게'로 (진행 안내가 안내창 동안 남지 않게)
TipHideNow() {
    SetTimer(HideTip, 0)
    TipBg.tipUntil := 0
    ToolTip()
    TipBg.shown := ""
    if HudStatusOn()
        HudStatusRest()
}

; (7.5.0 라이브러리 L1에서 옮김 - 멈춤 한 길 설명 / 옵션 꺼내기 OptGet은 라이브러리 L1에 남음)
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
;      (7.4.0 점검: 결과가 '완료…'면 '✅ [작업] 완료 - 낱말 (로그 확인)' -> 0.6.0 T3: '⚠️ [작업] 완료 - …' / 로그 끄기면 '(로그 확인)' 대신 ': 이유' 40자)
;    · 할 일(opt.todo)은 STOP 줄 뒤 'TODO [작업] 할 일' 한 줄 + 오류 파일 머리 '할 일:' 줄 (7.4.0 점검 - '로그 확인'을 보면 할 일까지 보이게)
;    · 안내창은 두 줄: '[작업] 이유' + 할 일 한 줄 (opt.todo / 없으면 이미 끝난 일)
;      / reload는 둘째 줄 = 이미 끝난 일(없으면 할 일), '확인 = 다시 시작'은 창 제목 끝 (7.4.0 점검)
;      - 오류 파일 이름 줄은 넣지 않음 / 할 일에는 고객 정보를 넣지 않음 (붙일 줄은 호출부가 클립보드에 두고 '클립보드에 있음')
;    · 예전 화면 안내 문구 opt.tip은 뺌 (호출부도 넘기지 않음)
;  - [옵션] 로그 = 끄기면 오류 파일도 쓰지 않음
; ==========================================================

; (7.5.0 라이브러리 L1에서 옮김 - 작업 시작/끝)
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
            Tip("⚠️ 다른 작업 중 - 끝난 뒤 다시", 1500, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return false
    }
    return true
}

; [작업 짧은 이름] 7.4.0 툴팁 간소화 (사용자 2026-10-27) - 툴팁·안내창의 '[작업]' 자리에 쓰는 짧은 이름 표 (로그·오류 파일은 긴 이름 그대로)
;  - name: 작업 이름 (BeginMacro 이름 또는 StopMacro opt.run) - 앞부분이 표의 왼쪽 글과 같으면 오른쪽 짧은 이름
;  - 표에 없으면 첫 낱말 / 빈 이름(작업 밖)은 'HK'
;  - 0.2.0 점검 csms-2: Shift+F2로 시작한 F2 1부(작업 이름 끝 '(Shift+F2)')는 'Shift+F2' (멈춤 툴팁 '[Shift+F2] 멈춤' - 다시 누를 키와 같게)
MacroShortName(name) {
    static table := [["F1", "F1"], ["F2", "F2"], ["F3", "F3"], ["F4", "F4"], ["상담결과 추천", "추천"]
        , ["이력셋", "이력셋"], ["변수", "변수"], ["빈 변수", "변수"]]   ; (0.6.0 전반 점검 A8: 7.5.0에 뺀 점검 모드의 ["점검","점검"]을 뺌)
    if InStr(name, "(Shift+F2)")
        return "Shift+F2"
    if InStr(name, "(Shift+F1)")   ; 0.4.0 'F1 CSMS 결과 읽기 (Shift+F1)'
        return "Shift+F1"
    for pair in table
        if (SubStr(name, 1, StrLen(pair[1])) = pair[1])
            return pair[2]
    return (Trim(name) != "") ? StrSplit(Trim(name), " ")[1] : "HK"
}

; [작업 시작] keepRunLog = true: 앞 작업의 로그 모음을 이어 씀 (F2 2부 - 1부 기록이 2부 오류 파일에 남게 / '이미 끝난 일'은 새로)
;  - 단계·멈춤 기록 표시(StopRecorded)·'이미 끝난 일'(BgStopNote)은 작업마다 새로
;  - 0.6.0 전반 점검 A1 (사용자 2026-11-07 '추천대로'): 작업 시작마다 [옵션]을 다시 읽던 일(LoadOptions)을 뺌
;    (설정은 시작 때와 설정 창 [저장] 때만 바뀜 - [저장]이 바로 다섯 구역을 다시 읽으므로 여기서는 늘 '안 바뀜'이었음)
;  - 점검 A4 (2026-10-24): 마지막 오류 파일 이름(LastStopFile)도 작업마다 새로 (이번 작업에서 파일을 못 쓴 채 Esc면 앞 작업 파일 이름을 안내하지 않게)
BeginMacro(name, keepRunLog := false) {
    global IsMacroRunning, MacroName, MacroStartTick, MacroStep, BgStopNote, StopRecorded, StopRecordedFor, RunLog, RunLogDrop, RunLogName, LastStopFile   ;@실사용 대신: global IsMacroRunning, MacroName, MacroStartTick, MacroStep, BgStopNote
    IsMacroRunning := true
    MacroName      := name
    MacroStartTick := A_TickCount
    MacroStep      := ""
    ; 0.6.0 UI/UX T1: 작업 시작 전에 미리 띄운 진행 안내(-1 - F2 '누르자마자')는 이 작업 것으로 이어받고, 그 밖의 남은 진행 안내는 버림
    if (TipBg.runTick == -1)
        TipBg.runTick := MacroStartTick
    else
        TipBg.run := ""
    StopRecorded   := false, StopRecordedFor := ""   ;@실사용 빼기
    BgStopNote     := ""
    LastStopFile   := ""   ;@실사용 빼기
    RunLogName     := name   ;@실사용 빼기
    if (!keepRunLog)   ;@실사용 빼기
        RunLog := [], RunLogDrop := 0   ;@실사용 빼기
    Log("RUN  [" name "] 시작")
}

; [단계 이름] 멈춤 기록·오류 파일의 '단계' (메모리 모음에만 'STEP 이름' 한 줄 - 전체 로그 파일에는 쓰지 않음)
SetStep(name) {
    global MacroStep
    MacroStep := name
    RunLogOnly("STEP " name)   ;@실사용 빼기
}

;@실사용 빼기 시작 - 실사용판(2026-11-02 사용자 요청 '로그·오류 기록 없는 판'): 결과 로그 줄 함수 (부르는 EndMacro·비상 중지 줄도 실사용판에서 뺌)
; 'RUN [이름] 결과 (소요)' 한 줄 - 실행 중일 때만 (실행 표시는 그대로 - 비상 중지가 새로고침 전에도 씀)
LogRunEnd(result := "") {
    global IsMacroRunning, MacroName, MacroStartTick
    if (IsMacroRunning && MacroName != "")
        try Log("RUN  [" MacroName "] " (result != "" ? result : "종료") " (" FmtMs(A_TickCount - MacroStartTick) ")")
}
;@실사용 빼기 끝

; result: 완료·중단 결과 (위 [완료·중단 결과] 설명 참고)
;  - 이미 끝낸 뒤 다시 불리면(멈춤 도우미가 먼저 끝낸 뒤 흐름의 finally가 또 부르는 경로) 아무것도 기록하지 않음 -> 먼저 넘긴 결과가 남음
;  - v7: 미뤄 둔 세션 상태 기록은 여기서 하지 않음 (결정 c60 - 설정 담당 4단계에서 미루기 자체를 뺌)
;  - 점검 A4 (2026-10-24): 단계 이름·'이미 끝난 일'도 비움 -> 작업 밖에서 생긴 기록(타이머 오류 등)에 앞 작업의 단계·끝난 일이 지금 일처럼 찍히지 않게
;    (로그 모음 RunLog는 그대로 둠 - 작업 밖 기록이면 오류 파일이 '앞 작업 [이름]의 로그'로 표시, WriteErrorFile)
;  - 7.7.0 선입력 (사용자 2026-10-27): 이 작업의 '첫 끝'(실행 중이던 때 - 두 번째 부름은 IsMacroRunning이 이미 거짓)에만 KeyQueueOnEnd
;    -> 다음 단계(팝업·추천 메뉴·다음 키)를 정해 두기만 함 / 멈춤·경고 붙은 완료면 남은 키 취소
;    (꺼내기는 여기서 하지 않음 - EndMacro 뒤에도 이력셋 팝업 띄우기·변수삭제 등이 이어지므로 타이머 KeyQueueTick이 그 스레드가 끝난 뒤에 꺼냄)
EndMacro(result := "") {
    global IsMacroRunning, MacroName, MacroStep, BgStopNote
    first := IsMacroRunning, name := MacroName   ; 7.7.0: 첫 끝인지·작업 이름 (아래에서 지우기 전에)
    LogRunEnd(result)   ;@실사용 빼기
    IsMacroRunning := false
    MacroName      := ""
    MacroStep      := ""
    BgStopNote     := ""
    TipBgEndRun()   ; 0.6.0 UI/UX T1: 작업 진행 바탕 안내를 비움 (진행 안내가 그대로 보이면 콜대기·재확인 안내로)
    if (TipBg.autoNote != "")   ; 0.9.0 재점검 code-2: 결과 안내가 아직 가져가지 않은 자동 등록 알림 -> 0.3초 뒤 남아 있으면 짧은 툴팁 (AutoNoteFlush)
        SetTimer(AutoNoteFlush, -300)
    if (first) {   ; 7.7.0 선입력 (오류가 나면 남은 키를 버림 - 작업 끝 처리는 그대로)
        try KeyQueueOnEnd(name, result)
        catch Any as e
            try KeyQueueCancel("작업 끝 처리 오류: " e.Message)
    }
    LogRelease()   ;@실사용 빼기 - 7.4.0 (사용자 2026-10-27): 작업이 끝나면 로그 파일을 닫아 둠 - 메모장으로 열 수 있게 (결과 줄을 쓴 뒤)
}

;@실사용 빼기 시작 - 실사용판: 경과 표기(FmtMs)·호출 경로(ErrStackBrief)는 로그·오류 파일에만 씀 (실사용판에서 부르는 곳이 모두 빠짐)
; 경과 ms 표기: 1,000,000ms(약 16.7분) 이상이면 초 단위 (7자리 숫자는 Log의 MaskDigits가 전화번호처럼 가려 읽을 수 없게 됨)
;  - 예: 820 -> "820ms" / 1234567 -> "1235초" (계약번호 확인창이 오래 떠 있던 F2 1부 등)
FmtMs(ms) {
    return (ms >= 1000000) ? Round(ms / 1000) "초" : ms "ms"
}

; 오류 스택(thrown.Stack) 앞 maxLines줄에서 '[함수 이름] (줄 번호)'만 뽑아 " < "로 이음 (안쪽 함수부터) - 오류 파일 '호출 경로' 줄용
;  - AHK v2 스택 한 줄 형식(실측): '파일 경로 (줄) : [함수 이름] 코드 내용' / 맨 끝 '> 스레드 이름' 줄은 형식이 달라 건너뜀
;  - 파일 경로·코드 내용은 버림 (코드 줄에 값이 들어갈 수 있음) / 최상위 코드는 함수 이름이 비어 '[-]'
;  - 예: "[Inner] (10) < [K.M] (6) < [Outer] (13) < [-] (15)"
;  - 0.12.0 점검 pf-3: 무게 측정 감싸개 [PerfRead] 칸은 건너뛰고 나머지로 maxLines칸을 셈 (화면 읽기 입구 안 오류에서 실제로 부른 바깥 칸이 잘리지 않게)
ErrStackBrief(stack, maxLines := 4) {
    out := "", kept := 0
    for line in StrSplit(stack, "`n", "`r") {
        if (kept >= maxLines)
            break
        if RegExMatch(line, "^.*?\((\d+)\) : \[([^\]]*)\]", &m) {   ; 경로에 괄호가 있어도 첫 '(줄) : [' 에서 끊음
            if (m[2] == "PerfRead")
                continue
            out .= (out != "" ? " < " : "") "[" (m[2] != "" ? m[2] : "-") "] (" m[1] ")", kept += 1
        }
    }
    return out
}
;@실사용 빼기 끝

; (7.5.0 라이브러리 L1에서 옮김 - 전역 오류)
; ==========================================================
; [전역 에러 트랩 안전장치] (등록은 이 파일 맨 위 OnError(HandleGlobalError) - 라이브러리 구역보다 위)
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
    global IsMacroRunning, IsConfirming, MacroName, StopRecorded, LastStopFile   ;@실사용 대신: global IsMacroRunning, IsConfirming, MacroName
    ToolTip()
    ; [실사용판] 2026-11-02 (사용자 '실사용판은 로그·오류 파일 없음'): 오류 파일·로그만 빼고 보이는 처리(툴팁 정리·남은 키 취소·작업 끝·안내 툴팁)는 같음
    ;  - 안내 툴팁은 기록 파일이 없어도 늘 '⚠️ [작업] 멈춤'(계속 가능 오류면 '오류') - AutoHotkey 오류 창은 전체판처럼 뜸 (return false)
    ;@실사용 빼기 시작 - 오류 파일에 적을 메시지·자리·호출 경로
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
    ;@실사용 빼기 끝
    who := "HK"
    try who := MacroShortName(MacroName)   ; 7.4.0 툴팁 간소화: 안내의 짧은 작업 이름 (아래 EndMacro가 이름을 지우기 전에)
    try file := StopRecord("오류: " msgPart ((where != "") ? " | " where : ""), { kind: "ERR", extra: ["오류 방식: " mode, "호출 경로: " ((stk != "") ? stk : "-")] })   ;@실사용 빼기
    if (file == "" && StopRecorded)   ;@실사용 빼기 - 이번 작업에서 이미 기록한 파일 (기록이 있으면 안내)
        try file := LastStopFile   ;@실사용 빼기
    try KeyQueueCancel("오류", false)   ; 7.7.0 점검 gap4: 작업 밖 오류(팝업에서 고른 작업의 시작 전 등)에도 남은 키 취소 (툴팁은 아래 오류 안내)
    try {   ; 7.7.0 점검 q1: 오류 창이 떠 있는 동안 누른 F키도 담지 않음 - 이 스레드(오류 창)가 끝난 뒤 우선순위 -1 타이머가 풂
        KeyQ.errHold := true
        SetTimer(KeyQueueErrHoldEnd, -50, -1)
    }
    if (mode != "Return") {
        try EndMacro("중단 - 오류" ((where != "") ? " (" where ")" : ""))   ;@실사용 대신: try EndMacro("중단 - 오류")
        IsMacroRunning := false            ; EndMacro가 실패해도 실행 표시는 반드시 끔 (v6 그대로)
        MacroName      := ""
        IsConfirming   := false
    }
    try LogRelease()   ;@실사용 빼기 - 7.4.0 (사용자 2026-10-27): 오류 창이 떠 있는 동안에도 로그 파일을 메모장으로 열 수 있게 (계속 가능 오류면 다음 Log가 다시 엶)
    ; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '⚠️ [작업] 멈춤 (로그 확인)' - 오류 파일 이름은 로그·오류 파일에만 (예전 '(기록: 파일)' 8초)
    ;  - 0.6.0 UI/UX T9 (사용자 선택 2026-11-07): 툴팁은 늘 띄움 (예전: 오류 파일이 없으면(로그 끄기) 툴팁도 없었음) / '(로그 확인)'은 오류 파일이 있을 때만
    try Tip("⚠️ [" who "] " ((mode != "Return") ? "멈춤" : "오류") ((file != "") ? " (로그 확인)" : ""), 5000)   ;@실사용 대신: try Tip("⚠️ [" who "] " ((mode != "Return") ? "멈춤" : "오류"), 5000)
    return false
}

; (7.5.0 라이브러리 L2에서 옮김 - 실행 로그 / 고객 정보 가림 MaskDigits는 라이브러리 L2에 남음)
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
;  - [실사용판] 2026-11-02 (사용자 '실사용판은 실행 로그도 모두 뺌'): 몸통이 빈 Log (이름·인자는 그대로 - 이 파일(라이브러리 구역 포함)의 Log 부르기 130여 곳이 그대로 돎, 아무것도 쓰지 않음)
;    · 부르는 줄은 남김 (인자는 글자 잇기·짧은 계산뿐 - 줄마다 빼면 원본이 너무 어지러움) / 배포본_만들기.ps1 기계 검사가 빈 몸통인지 봄
; ==========================================================
Log(msg, rawTail := "") {
    ;@실사용 빼기 시작
    global LogEnabled, IsMacroRunning
    if (!LogEnabled)
        return
    line := FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(StrReplace(StrReplace(msg, "`r"), "`n", " / ")) rawTail
    if (IsMacroRunning)
        RunLogAdd(line)
    LogToFile(line)
    if (!IsMacroRunning)                            ; 7.4.0: 작업 밖 줄은 쓰고 바로 닫음
        LogRelease()
    ;@실사용 빼기 끝
}

;@실사용 빼기 시작 - 실사용판: 로그 파일 쓰기·메모리 모음·로그 정리·오류 파일·결정 읽기·멈춤 기록(StopRecord)을 모두 뺌 (부르는 줄도 실사용판에서 뺌)

; [로그 파일 쓰기·닫기] Log·LogRelease만 부름 - 열어 둔 파일(f)을 이 함수 안에만 둠
;  - release = true: 닫기만 (열려 있지 않으면 아무것도 안 함 / 실패는 조용히)
;  - 날짜가 바뀌면 새 파일로 다시 엶 / 쓴 뒤 f.Handle로 내부 버퍼를 바로 OS로 넘김 (지금 그대로)
;  - 0.12.0 (누수 점검 tm-4 - 메인 2026-11-10): 켜 둔 채 날짜가 바뀌어 새 날 파일을 열 때 보관일 지난 로그 정리(CleanupOldLogs)도 한 번
;    (예전: 시작할 때(F12 포함)만 - 며칠 켜 둔 채 쓰면 옛 로그가 남았음 / 첫 기록·닫았다 다시 연 같은 날은 정리하지 않음 / 실사용판은 이 함수째 없음)
LogToFile(line, release := false) {
    global LogDir, ScriptVersion, LogKeepDays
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
            newDay := (fDay != "" && day != fDay)   ; 0.12.0 tm-4: 켜 둔 채 날짜가 바뀜 (첫 기록은 시작 코드가 이미 정리함)
            try f.Close()
            f := 0
            if !DirExist(LogDir)
                DirCreate(LogDir)
            f := FileOpen(LogDir "\auto_" day "_v" ScriptVersion ".log", "a", "UTF-8")
            fDay := day
            if (newDay)
                try CleanupOldLogs(LogKeepDays)     ; 보관일(기본 14일) 지난 auto_·오류_ 파일 정리 - 날마다 한 번 (오늘 파일은 지우지 않음)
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

; (7.5.0 라이브러리 L2에서 옮김 - 로그 정리·오류 파일·멈춤 도우미)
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
    global LogDir, ScriptVersion, MacroName, MacroStartTick, RunLog, RunLogDrop, RunLogName
    try {
        if !DirExist(LogDir)
            DirCreate(LogDir)
        els  := OptGet(opt, "els", 0)
        hwnd := OptGet(opt, "hwnd", (IsObject(els) && els.HasOwnProp("hwnd") && els.hwnd) ? els.hwnd : WinExist("A"))
        head := []
        head.Push("HK " ((kind == "WARN") ? "확인 안 됨" : (kind == "ERR") ? "오류" : "멈춤") " 기록 - 고객 이름·전화번호·계약번호·입력값은 넣지 않음 (7자리 이상 숫자는 가림)")
        head.Push("판: HK " ScriptVersion " / AutoHotkey " A_AhkVersion)   ; (0.8.0 한 파일: ' / HK_lib 판'을 뺌)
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
;  - 엔진 줄: 마지막 화면 읽기(라이브러리 UIAHelper.Scan - 이름표 '진단' 다시 읽기는 빼고)의 이름표·받은 개수(또는 읽기 실패)·멈추기 얼마 전·오류 파일 창과 같은 창인지
;    (기억한 값만 - 새로 읽지 않음 / 점검 G1: 진단 읽기는 decTag·decTick·decLen·decHwnd를 바꾸지 않음)
;  - 흐름 줄: FlowScan.StopFacts(흐름 화면 읽기 결과의 해석)의 줄들 (오류가 나도 기록은 계속 - try)
;    (0.6.0 전반 점검 A7: 예전에는 전역 훅 StopFactsFn을 거쳐 불렀음 - 7.5.0부터 이 함수가 실행 파일에 있어 바로 부름, 평소 동작 같음
;     / 다른 점 하나 (고친 부분 점검 A2): 예전 훅은 [판 확인] 뒤에 등록돼, 그보다 앞(OnError 등록 ~ #Include 라이브러리 맨 위 코드)에서 난 시작 초기 오류의
;       오류 파일에는 흐름 줄이 없었음 -> 지금은 그때도 '해석: (이 실행에서 흐름 화면 읽기 결과 없음)' 한 줄이 붙음 - 코드는 그대로 둠)
;  - 점검 L1·D1 (2026-10-26): 경과 시간은 FmtMs (16분 40초가 넘는 7자리 ms를 MaskDigits가 가려 읽을 수 없게 되던 것)
;    / 실행 중 작업이 있는데 그 작업 시작(MacroStartTick) 전의 읽기면 '(이번 작업 전 읽기)' - 작업 밖 기록이면 붙이지 않음
;  - 줄 가리기(MaskDigits)는 부르는 쪽(WriteErrorFile) / 흐름도 판단한 순간의 줄을 받아 두려고 부름 (F3 '확인 안 됨' 기록 - 점검 D2)
;  - 한계: 마지막 화면 읽기는 모든 읽기가 함께 쓰는 값 - 그 사이 끼어든 감시 타이머의 읽기일 수 있음 (이름표·얼마 전으로 가림)
ErrDecisionLines(hwnd) {
    global MacroName, MacroStartTick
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
    try {
        r := FlowScan.StopFacts()
        for ln in (IsObject(r) ? r : [r])
            if (ln != "")
                lines.Push(ln)
    } catch as e
        lines.Push("(흐름 해석 줄을 만들지 못함 - " Type(e) ")")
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
    kind := OptGet(opt, "kind", "STOP"), step := OptGet(opt, "step", (MacroName != "") ? MacroStep : ""), done := OptGet(opt, "done", (MacroName != "") ? KeyText(BgStopNote) : "")   ; (0.10.0 점검 txt-6: StopMacro는 바꿔 끼운 opt.done을 넘김 - 기본 BgStopNote만 여기서)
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
;@실사용 빼기 끝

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
;  - [실사용판] 2026-11-02 (사용자 요청): 로그 한 줄·오류 파일(StopRecord)을 빼고 늘 '로그 끄기' 툴팁 꼴 ('⚠️ [작업] 멈춤: 이유' + 둘째 줄 할 일 - 7.4.0 점검 lib-1·fix-2)
;    / 정리·EndMacro·안내창·reload 흐름은 같음 (반환은 늘 "" - 부르는 곳은 반환을 쓰지 않음)
StopMacro(reason, opt := 0) {
    global IsMacroRunning, IsConfirming, MacroStartTick, MacroName, BgStopNote, LogEnabled   ;@실사용 대신: global IsMacroRunning, IsConfirming, MacroStartTick, MacroName, BgStopNote
    static busy := false, busyTick := -1
    Cut40(s) => (StrLen(s) > 40) ? SubStr(s, 1, 39) "…" : s   ; 로그 끄기 툴팁 줄 자르기 (7.4.0 점검)
    CutN(s, n) => (StrLen(s) > n) ? SubStr(s, 1, n - 1) "…" : s   ; (0.10.0 점검 txt-2 - 한도를 늘린 자르기)
    Line1Add(s, tail) => (p := InStr(s, "`n")) ? SubStr(s, 1, p - 1) tail SubStr(s, p) : s tail   ; (재점검 rt-3: 바꾸기 전 글에도 자동 등록 꼬리 - AutoNoteTail과 같은 자리)
    if (!IsMacroRunning && OptGet(opt, "run", "") == "")
        return ""
    ; 0.10.0 (단축키 표 - 사용자 2026-11-10 '멈춤 할 일은 바뀐 키 이름으로'): 할 일·이미 끝난 일 글의 키 이름을 여기서 한 번만 바꿔 끼움 (KeyText - 모두 기본값이면 그대로)
    ;  - 점검 txt-6: 이미 끝난 일(BgStopNote 기본값 포함)도 opt.done에 넣어 STOP 줄·오류 파일·안내창이 같은 글 / TODO 줄·오류 파일 '할 일:'·안내창·툴팁 둘째 줄도
    ;  - 점검 txt-1: 툴팁은 Tip이 다시 바꾸지 않게 keyed로 (두 번 바꾸면 맞바꾼 키가 되돌아감) / rawTodo·rawDone = 자르기 한도 늘림 기준 (txt-2)
    if !IsObject(opt)
        opt := {}
    rawTodo := OptGet(opt, "todo", ""), rawDone := OptGet(opt, "done", (MacroName != "") ? BgStopNote : "")
    if (rawTodo != "")
        opt.todo := KeyText(rawTodo)
    opt.done := KeyText(rawDone)
    if (busy && !(IsMacroRunning && MacroStartTick != busyTick)) {   ; 같은 작업의 멈춤 처리 중 다시 들어옴 -> 기록만 (A3)
        file := ""
        try file := StopRecord(reason, opt)   ;@실사용 빼기
        return file
    }
    prevBusy := busy, prevTick := busyTick                         ; 다른 작업의 멈춤이 끼어든 경우를 위해 앞 상태를 받아 둠
    busy := true, busyTick := IsMacroRunning ? MacroStartTick : -1
    try {
        runTick := IsMacroRunning ? -1 : MacroStartTick   ; 작업 밖 멈춤: 기록 뒤 다른 작업이 시작됐는지 볼 기준 (B1)
        ; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 짧은 작업 이름·이미 끝난 일은 EndMacro가 지우기 전에 (StopRecord와 같은 기본값)
        who := MacroShortName((MacroName != "") ? MacroName : OptGet(opt, "run", ""))
        done := opt.done   ; (0.10.0: 위에서 바꿔 끼운 글 - 'F3를 다시 눌러' 같은 키 이름)
        file := StopRecord(reason, opt)   ;@실사용 대신: file := ""
        ; 툴팁 한 줄 (지역 이름을 tip으로 하면 Tip() 부르기가 실행 중 오류 - AHK 함정)
        ;  - 7.4.0 점검 lib-2·tips-3 (사용자 2026-10-27): 결과(opt.result)가 '완료…'인 멈춤(F1 고객정보 추출은 끝나고 CSMS만 실패 등)은
        ;    완료 꼴 '✅ [작업] 완료 - 짧은 낱말 (로그 확인)' (짧은 낱말 = opt.tipWord, 호출부가 넘김) - 끝난 일이 있음을 보이게
        ;    (7.7.x까지는 '멈춤'을 보고 F1을 다시 눌러 업무.txt에 같은 줄을 또 적지 않게 - 7.8.0에서 업무.txt 기록을 뺌)
        ;    · 0.6.0 UI/UX T3 (사용자 선택 2026-11-07 - 7.4.0 꼴을 바꿈): 완료 꼴 멈춤은 늘 직접 할 일(CSMS 조회 등)이 남으므로 기호 ⚠️
        ;      ('직접 할 일이 남은 완료는 ⚠️, 다 끝났으면 ✅' - 낱말 '완료'는 그대로 두어 끝난 부분이 있음을 보임)
        ;  - 7.4.0 점검 lib-1: [옵션] 로그 = 끄기(LogEnabled 거짓 - 볼 로그가 없음)면 '(로그 확인)' 대신 이유 한 줄(40자까지) '⚠️ [작업] 멈춤: 이유'
        ;    + 점검 fix-2: 로그 끄기 툴팁만 둘째 줄에 할 일(opt.todo - 없으면 이미 끝난 일, 40자까지) - 로그·오류 파일이 없어 그 둘이 어디에도 안 남으므로
        ;      (로그가 켜져 있으면 지금처럼 한 줄 - 할 일·끝난 일은 TODO·STOP 줄)
        tw := OptGet(opt, "tipWord", "")
        if (SubStr(OptGet(opt, "result", ""), 1, 2) == "완료")
            tipText := "⚠️ [" who "] 완료" ((tw != "") ? " - " tw : "") (LogEnabled ? " (로그 확인)" : "")   ;@실사용 대신: tipText := "⚠️ [" who "] 완료" ((tw != "") ? " - " tw : "")
        else
            tipText := "⚠️ [" who "] 멈춤" (LogEnabled ? " (로그 확인)" : ": " Cut40(reason))   ;@실사용 대신: tipText := "⚠️ [" who "] 멈춤: " Cut40(reason)
        rawTip := tipText                   ; (0.10.0 재점검 rt-3: 바꾸기 전 글 - HUD 마지막 결과는 이 글을 기억하고 보일 때마다 지금 키로 바꿔 끼움)
        tipText := KeyText(tipText, true)   ; (0.10.0: 첫 줄도 여기서 바꿔 끼우고 Tip은 keyed - 점검 txt-1)
        if (!LogEnabled) {   ;@실사용 빼기
            tipLine2 := OptGet(opt, "todo", ""), raw2 := rawTodo
            if (tipLine2 == "")
                tipLine2 := done, raw2 := rawDone
            if (tipLine2 != "")   ; 점검 txt-2: 키 이름이 길어진 만큼 자르는 한도를 늘림 (0.9.0이 40자 안으로 맞춘 글 - 키 이름이 잘리지 않게)
                tipText .= "`n" CutN(tipLine2, 40 + Max(0, StrLen(tipLine2) - StrLen(raw2))), rawTip .= "`n" Cut40(raw2)
        }   ;@실사용 빼기
        boxLine := "[" who "] " reason                ; 안내창 첫 줄 = 이유 (고정 문구 - 고객 정보 없음)
        if OptGet(opt, "reload", false) {
            ; 되돌릴 수 없는 멈춤(백그라운드 클릭 실패·포커스 잃음): 실행 표시를 켠 채 안내창 -> 확인 뒤 비상 중지(클립보드 복원·새로고침)
            ;  (안내창이 떠 있는 동안 Esc·F12도 비상 중지 - 기록은 StopRecorded라 다시 쓰지 않음)
            ;  7.4.0 점검 (사용자 2026-10-27): 둘째 줄 = 이미 끝난 일(예: F2 '[저장] 이미 누름 - 다시 저장하지 마세요'), 없으면 할 일(opt.todo)
            ;   / '확인 = 다시 시작'은 창 제목 끝에 (예: '작업 멈춤 - 확인 = 다시 시작') - 오류 파일 이름은 로그·오류 파일에
            tipText := AutoNoteTail(tipText, &nt), boxLine .= nt, rawTip := Line1Add(rawTip, nt)   ; 0.9.0 재점검 code-1: 작업 중 자동 등록 알림을 안내창 첫 줄·마지막 결과에 (새로고침으로 사라지지 않게)
            HudStatusRemember(rawTip)   ; (0.6.0 점검 A1: 툴팁을 띄우지 않는 길 - 이번 멈춤을 마지막 결과로, 앞 작업 '✅ 완료'가 남지 않게)
            TipHideNow()   ; (0.6.0 상태 줄: 툴팁과 상태 줄의 진행 안내를 함께 지움 - 예전 ToolTip())
            LogRelease()   ;@실사용 빼기 - 7.4.0 (사용자 2026-10-27): 안내창이 떠 있는 동안 로그 파일을 메모장으로 열 수 있게 (실행 중 표시는 켠 채 - 다음 Log가 다시 엶)
            line2 := (done != "") ? done : OptGet(opt, "todo", "")
            MsgBox(boxLine ((line2 != "") ? "`n" line2 : ""), OptGet(opt, "boxTitle", "작업 멈춤") " - 확인 = 다시 시작", "Icon! 0x40000")
            EmergencyStopMacro(reason)          ; 비상 중지 (이 파일 [Esc] 쪽) - 새로고침하므로 돌아오지 않음
            return file
        }
        ; (7.1.0 2026-10-26 - 필요 없는 로직 정리: 정리(cleanup) 앞 '확인 안 된 ^v 직후 0.5초 대기'를 뺌 - cleanup을 넘기는 곳은 F2 멈춤 하나이고 F2는 ^v를 보내지 않음
        ;  / ^v를 보내는 F3·F4는 cleanup을 넘기지 않음(스스로 클립보드를 되돌린 뒤 멈춤 - F1은 7.8.0부터 ^v를 보내지 않음) / 비상 중지의 같은 대기는 그대로)
        cleanup := OptGet(opt, "cleanup", 0)
        if IsObject(cleanup)
            try cleanup.Call()
        if (runTick != -1 && MacroStartTick != runTick) {   ; B1: 작업 밖 멈춤을 기록하는 사이에 다른 작업이 돎 -> 안내 생략
            ; (7.1.0 2026-10-26 - 필요 없는 로직 정리: 2차 점검 R1 '안전망'(멈춤 기록만 남기고 실행 표시가 켜진 작업을 여기서 끝냄)을 뺌
            ;  - 위 busy 고침으로 끼어든 다른 작업의 멈춤은 스스로 EndMacro까지 하고, AHK는 끼어든 스레드가 끝나야 이 스레드를 이으므로 닿지 않음 / 남아도 Esc로 풀림)
            Log("STOP 안내 생략 (기록하는 사이 다른 작업이 돎 - 그 작업 안내를 덮지 않음): " reason)
            return file
        }
        ; 0.6.0 점검 A1·C8: 이번 멈춤을 마지막 결과로 먼저 기억 (안내창 길은 Tip을 부르지 않음) + 작업 끝(EndMacro)이 진행 안내 자리에 옛 결과를 한 번 그리지 않게
        ;  (곧 이 멈춤 안내가 덮음 - 옛 결과가 2줄이면 HUD가 커졌다 줄며 화면 안으로 옮겨질 수 있었음)
        ; 0.9.0 재점검 code-1·docs-1: 작업 중 자동 등록 알림을 이번 멈춤 안내에 붙이고 비움 (툴팁·안내창 첫 줄·마지막 결과 - EndMacro 앞이라 AutoNoteFlush가 따로 띄우지 않음)
        ;  - 예: 13번 '상담 창 등록 필요' 안내창에 ' · 소프트폰 창 자동 등록' (소프트폰은 이미 등록됐음을 바로 알게)
        tipText := AutoNoteTail(tipText, &nt), boxLine .= nt, rawTip := Line1Add(rawTip, nt)
        HudStatusRemember(rawTip)   ; (재점검 rt-3: 바꾸기 전 글)
        TipBg.shown := ""
        if (IsMacroRunning)
            EndMacro(OptGet(opt, "result", "중단 - " reason))
        if OptGet(opt, "box", false) {
            TipHideNow()                        ; 0.6.0 T1: 안내창 동안은 툴팁 없음 (짧은 툴팁 타이머가 바탕 안내를 안내창 위에 되살리지 않게) / 상태 줄은 이번 멈춤 흐리게 (A1)
            IsConfirming := true                ; 안내창 동안 F1~F4 시작 막음, Esc는 안내창 닫기로만
            todo := OptGet(opt, "todo", done)   ; 7.4.0: 둘째 줄 = 짧은 할 일 (없으면 이미 끝난 일, 둘 다 없으면 한 줄)
            try MsgBox(boxLine ((todo != "") ? "`n" todo : ""), OptGet(opt, "boxTitle", "HK 멈춤"), "Icon! 0x40000")
            finally IsConfirming := false
            TipBgShow()                         ; 0.6.0 T1: 안내창이 닫히면 콜대기·재확인 안내가 아직 맞을 때 다시
        } else {
            ; 0.6.0 UI/UX T9 (사용자 선택 2026-11-07): 로그 끄기·실사용판(이유·할 일이 툴팁에만 보임)은 8초 / 로그가 있으면 예전처럼 (기본 4초, 6초까지)
            ;  (실사용판 줄 바꿈 표시는 중괄호 안에 - 중괄호 없는 else 바로 아래 줄은 바꾸지 않음, 배포 스크립트 검사 ⑤)
            Tip(tipText, LogEnabled ? Min(OptGet(opt, "ms", 4000), 6000) : 8000, "", true, true, rawTip)   ;@실사용 대신: Tip(tipText, 8000, "", true, true, rawTip)
        }
        return file
    } finally {
        busy := prevBusy, busyTick := prevTick
    }
}

; (최적화 ENG-7 2026-10-24: 부르는 곳이 없던 '조건 대기 + 멈춤' 도우미 WaitOrStop을 뺌 - 멈춤은 호출부가 WaitUntil 결과로 StopMacro)

; (7.5.0 라이브러리 L3에서 옮김 - 클립보드 복원 실패 안내)
; [클립보드 복원 + 실패 안내] 원래 클립보드를 끝내 되돌리지 못하면 로그와 안내를 남김 (조용히 실패하면 다음 붙여넣기에 엉뚱한 내용이 들어감)
;  - 반환: 복원 성공 true / 실패 false
;  - (7.1.0 2026-10-26 - 필요 없는 로직 정리: 함께 보여줄 안내 notice·noticeMs 인자를 뺌 - 넘기는 곳이 없어 늘 빈 안내였음, 실패 안내는 3초 그대로)
RestoreClipOrWarn(clipAll, clipText) {
    if SafeRestoreClipboard(clipAll, clipText)
        return true
    Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
    KeyQueueCancel("클립보드 못 되돌림", false)   ; 7.7.0 점검 q2: 이력셋 붙여넣기 등이 '완료'로 끝나도 남은 키 취소 (이 경고를 다음 작업 툴팁이 덮지 않게)
    Tip("⚠️ 클립보드 못 되돌림 - 붙여넣기 전 확인", 3000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
    return false
}

; (7.5.0 라이브러리 L3에서 옮김 - 팝업 선택 키 떼기 기다림)
; 팝업 선택용 F1~F12를 누르고 있으면 뗄 때까지 대기 (최대 1초씩)
;  - 붙여넣기 스레드가 끝난 뒤에도 키를 계속 누르고 있으면 키 자동 반복이 팝업이 닫힌 상태의 F키 기능(F1 = 고객정보 추출 등)을 실행할 수 있음
;  - 7.7.0 선입력 (사용자 2026-10-27): 선입력 줄에 담은 누름(KeyQ.held 'q')은 기다리지 않음
;    (그 키의 자동 반복은 뗄 때까지 선입력이 늘 버림 - 다음 키를 미리 누르는 동안 붙여넣기 끝이 1초씩 늦어지지 않게)
;  - 0.0.1 점검 (사용자 2026-11-02 선택 '모든 팝업에서 버림'): 1초가 지나도 아직 누르고 있는 키는 'q'(KeyQueueHeld)로 바꿔 뗄 때까지 자동 반복을 버림
;    (예: 물결 메뉴 [F8] 변수삭제를 고르고 F8을 1초 넘게 누르면, 작업이 끝난 뒤 자동 반복이 $F8 일시정지로 가 켜짐·풀림이 되풀이되고 일시정지로 끝났음
;     / 뗄 때 KeyQueueUp·30ms 확인(KeyQueueHeldTick)이 풀어 다음 누름은 지금처럼)
;  - 0.10.0 (단축키 표): 팝업 번호 1~12번의 지금 키 (KeyPopPhys - 기본 F1~F12)
WaitSelectKeysUp() {
    Loop 12 {
        k := KeyBase(KeyPopPhys(A_Index))
        if (KeyQ.held.Has(k) && KeyQ.held[k] == "q")
            continue
        if (GetKeyState(k, "P") && !KeyWait(k, "T1") && GetKeyState(k, "P"))
            KeyQueueHeld(k, "q")
    }
}

; (7.5.0 라이브러리 L5에서 옮김 - 클릭 멈춤 안내: 라이브러리 구역 SafeClick이 부름)
; [검증 단계] 백그라운드 클릭을 못 했을 때: 안내창 후 비상 중지 (클립보드 복원 + 리로드)
;  - 마우스 클릭으로 대신하지 않음 (업무 PC에서 백그라운드 클릭이 모든 단계에서 되는지 확인하기 위함 - 2026-10-22 사용자 요청)
;  - v7 (2026-10-23, 결정 c21 빼기 + 명세 2장 1): 좌표·F2 단계 목록·'알려 주시면 고치겠습니다'는 뺌 (오류 파일에 작업 로그·누르려던 요소 정보가 남음)
;    · '이미 끝난 일'은 흐름이 BgStopNote에 넣음 (F2 '[저장] 이미 누름 - 다시 저장하지 마세요'·F1 '고객정보는 HUD에 넣었습니다' 등) -> STOP 줄·오류 파일에 남음
;  - target: 누르려던 스캔 결과 영역 (오류 파일 '멈춘 순간 요소 정보'에 그 요소 - els.targets)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 안내창은 멈춤 도우미가 '[작업] 이유' + 이미 끝난 일(BgStopNote) 두 줄, 제목 끝 '확인 = 다시 시작' (단계는 로그·오류 파일에)
;  - 실사용판(2026-11-02 점검 text-4): 이유에서 라이브러리가 붙인 화면 요소 종류 번호 '(종류 50000)'를 뺌 (개발용 값)
StopForBgClickFail(target, why) {
    StopMacro("누르지 못함 - " why   ;@실사용 대신: StopMacro("누르지 못함 - " RegExReplace(why, "\s*\(종류 \d+\)")
        , { reload: true, boxTitle: "작업 멈춤", els: { hwnd: WinExist("A"), targets: IsObject(target) ? [target] : [] }, todo: "화면 확인 뒤 남은 일은 직접" })
}

; 클릭 앞뒤로 다른 창이 앞에 있을 때: 그 창에 입력이 들어가지 않도록 안내창 후 비상 중지 (클립보드 복원 + 리로드)
;  - 기록에는 그 창의 프로그램/종류만 (창 제목은 고객 정보가 있을 수 있어 남기지 않음 - v6 그대로)
;  - beforeClick = true: 누르기 전에 이미 크롬이 아닌 창이 앞에 있음 (백그라운드 클릭 전 확인 - SafeClick)
;  - v7 (2026-10-23, 결정 c20 두기 + 명세 2장 1): 멈춤 한 길(StopMacro reload)로
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 안내창은 '[작업] 이유(앞 창 프로그램)' + 이미 끝난 일(없으면 할 일 '그 창을 옮기거나 닫은 뒤 다시') 두 줄,
;    제목 끝 '확인 = 다시 시작' (멈춤 도우미 - 7.4.0 점검)
;  - 실사용판(2026-11-02 점검 text-4): 앞 창은 프로그램 이름만 (창 종류 이름 'Chrome_WidgetWin_1' 같은 개발용 값은 뺌)
;  - 0.6.1 (2026-11-09): 앞 창이 0(앞 창 없음 - SafeClick이 0.5초 기다려도 없음)이면 '없음(앞 창 0)' - 창은 있는데 이름을 못 읽은 '알 수 없음'과 구별
StopForFocusLost(nowHwnd, beforeClick := false) {
    info := nowHwnd ? "알 수 없음" : "없음(앞 창 0)"
    if (nowHwnd) {   ; (0.6.1: 0이면 읽지 않음 - 'ahk_id 0'은 창이 아님 / 실사용판 대신 줄도 이 안)
        try info := WinGetProcessName("ahk_id " nowHwnd) " / " WinGetClass("ahk_id " nowHwnd)   ;@실사용 대신: try info := WinGetProcessName("ahk_id " nowHwnd)
    }
    StopMacro((beforeClick ? "포커스 잃음(클릭 전) - 앞 창 " : "포커스 잃음(클릭 뒤) - 앞 창 ") info
        , { reload: true, boxTitle: "작업 창 포커스 잃음", hwnd: nowHwnd, todo: "그 창을 옮기거나 닫은 뒤 다시 실행" })
}

; ##########################################################
; ## [파트 0-1] 조작키 선입력 (7.7.0 - 사용자 2026-10-27 정함 / 정한 내용·점검은 버전기록.md 7.7.0)
; ##########################################################
;  - 무엇: 작업이 도는 동안 누른 F키를 누른 순서대로 줄(KeyQ.list)에 담아 두고, 다음 단계가 준비될 때마다(팝업이 뜨거나 앞 작업이 끝남)
;    하나씩 꺼내 그때 직접 누른 것과 똑같이 넣음 - 순서표는 따로 없음 (사용자: 화면에 나오는 순서대로 누르면 됨)
;    · 평소 흐름: F2 -> 증상 팝업 -> (추천 메뉴 - 뜰 수도 안 뜰 수도) -> 이력셋 팝업(추천을 고르면 저절로) -> F3 -> 발송 팝업
;  - 담기 (KeyQueueTake - F1~F11 단축키가 부름): 작업 중 / 팝업에서 고른 작업이 시작되는 중(Busy) / 남은 키가 있을 때 / 키를 넣는 중(KeyQ.starting)
;    (작업 사이 틈·작업 시작 전 화면 읽기 동안 누른 키도 순서대로 - 7.7.0 점검 cap2·cap4)
;    · 누른 채 자동 반복되는 키는 한 번으로 셈 (뗀 뒤 새로 누른 것만 - KeyQ.held, 뗌 단축키 KeyQueueUp + 30ms 대비 타이머)
;    · 같은 키를 이어 눌러도 담음 ($F1~$F4·$F8은 같은 키 스레드 2개 - 점검 cap1) / 수식키와 함께 누른 F키는 담지 않음 (점검 cap3)
;    · 확인창·안내창(IsConfirming)이 떠 있으면 담지 않고 남은 키 취소 / F12·Esc·물결 키는 담지 않음 (F8은 담음 - 사용자 2026-10-27 점검 뒤)
;  - 꺼내기 (KeyQueueTick - 우선순위 -1 타이머 50ms): 우선순위 0 스레드(작업·단축키·추천 감시 등)가 모두 끝난 틈에만 돎
;    -> EndMacro 뒤에 이어지는 일(이력셋 팝업 띄우기·변수삭제·F1 고객정보 추출로 넘김 등)이 끝난 다음에 봄 (EndMacro 안에서 바로 꺼내지 않음)
;    · 평소 흐름 팝업(증상·추천·이력셋·발송)이 떠 있으면 그 팝업 키로 넣음 / 그 밖의 팝업(창 등록·물결 키 메뉴)이면 취소
;    · 작업·팝업이 없으면 앞 작업 끝(KeyQueueOnEnd -> KeyQueueExpect)이 정한 다음 단계대로:
;      'popup' = 3초 안에 팝업이 떠야 함 / 'recommend' = 추천 창 기다리기(추천대기초)가 도는 동안 기다림 / '' = F1~F4 작업으로 바로 (F5~F11은 취소)
;  - 남은 키 모두 취소 (KeyQueueCancel - 툴팁 '❌ 선입력 취소'(0.6.0 - 예전 '⏹ 선입력 취소됨') 한 줄 + 로그 'KEY  선입력 취소 - 이유'):
;    (작업 끝·F3 끝 경고·오류로 취소할 때는 툴팁 없음 - 작업이 띄운 완료·경고·멈춤 안내를 덮지 않게, 점검 deq8)
;    추천 메뉴가 추천대기초 안에 안 뜸 / 그 밖의 다음 창이 앞 작업 끝 뒤 3초 안에 안 뜸 / 흐름에 없는 창(창 등록·물결 키 메뉴·계약번호 확인창 - 0.6.0: 설정 확인창은 뺌)·
;    통화 자동 기록 / 앞 작업이 멈춤·경고 붙은 완료로 끝남('완료(증상 선택 팝업으로)'는 이어감) / F1이 백그라운드 재확인으로 넘김 / F3 끝 안내에 경고 /
;    꺼낸 키가 그 팝업에 없음 / F12·Esc·비상 중지·작업 밖 오류 / 팝업 없이 F5~F11
;    (애매하면 취소 - 사용자 2026-10-27 '안전하고 단순')
;  - 되돌릴 수 없는 선택(증상 [Fn] = 서랍 [저장]까지, 발송 [F3]·[F4] = 처리결과 [저장]·보내기·변수삭제)도 미리 눌러 둘 수 있음 (사용자 선택)
;    -> 그래서 키는 평소 흐름 팝업이 실제로 떠 있을 때나 작업·팝업·확인창이 없을 때만 넣음 (F3 안의 [저장]·보내기 앞뒤 확인은 그대로)
;  - 로그 'KEY  담음 / 꺼냄 / 선입력 취소' - 키 이름만 (고객 값 없음)
;  - 0.11.0 (사용자 2026-11-10): 남은 키는 마우스 옆 노랑 표시 '⏳ 선입력  F2 → F4 → F3' (아래 [선입력 표시] KeyQTip - HUD가 보일 때만)
;    / 7.7.0~0.10.0의 HUD 맨 아래 '선입력' 줄(HudRows)은 뺌 - 줄이 바뀌는 곳은 UpdateHud 대신 KeyQTipUpdate를 부름
class KeyQ {
    static list    := []      ; 담은 키 (누른 순서) - "F1" 꼴
    static held    := Map()   ; 아직 안 뗀 키 -> "q" (줄에 담은 누름) / "d" (지금처럼 바로 쓴 누름) - 뗄 때까지 같은 키 누름은 자동 반복
    static by      := Map()   ; 0.10.0 재점검 rk-2·rk-3: held를 남긴 키 글자 (KeyQueueHeld - 다른 키가 남긴 'q'는 KeyHeldByOther)
    static expect  := ""      ; 앞 작업 끝이 정한 다음 단계: "" 다음 키를 바로 / "popup" 팝업이 떠야 함 / "recommend" 추천 메뉴를 기다림
    static endTick := 0       ; 앞 작업이 끝난 시각 (3초 한도 기준)
    static waitMs  := 3000    ; '다음 창' 한도 (사용자 2026-10-27: 3초 - [옵션]으로 두지 않음)
    static starting := 0      ; 키를 넣는 중인 수 (KeyDispatch·KeyQueueTick) - 1 이상이면 다른 F키를 담음 (작업 시작 전·꺼낸 뒤 넣기 전 틈 - 점검 cap2·cap4)
    static dupMs    := 150    ; 같은 F키를 이 ms 안에 두 번 = 둘째 버림 (7.7.1 사용자 2026-10-30 - [옵션] 같은키간격, 0 = 끔 / KeyQueueDup / 7.8.0 사용자 2026-11-02 "너무 길다" 500 -> 300 / 0.0.1 사용자 2026-11-02 "0.3초도 거슬림" 300 -> 150)
    static dupBlock := false  ; 작업 중 같은 키 두 번이 걸림 -> 담는 때가 끝날 때까지 미리 누른 키 안 받음 (KeyQueueTake / 작업 끝 KeyQueueOnEnd에서도 풂)
    static errHold  := false  ; 오류 창이 떠 있음 (HandleGlobalError가 켜고, 그 스레드가 끝나면 KeyQueueErrHoldEnd가 끔) - 그동안 F키는 담지도 쓰지도 않음 (점검 q1)
                              ;  (계속 가능 오류에서 '계속'을 고르면 그 작업이 끝날 때까지 켜져 있음 - 버린 키는 로그 'KEY  오류 뒤라 버림 F1')
}

; [담는 때] 작업 중 / 팝업에서 고른 작업이 시작되는 중(Busy) / 남은 선입력 키가 있음 / 키를 넣는 중(KeyQ.starting) (작업 중 F키 단축키의 #HotIf도 이 함수)
;  - 넣는 중이어도 확인창·안내창(IsConfirming)이 떠 있으면 담는 때가 아님 (점검 hk5: 직접 누른 작업의 멈춤 안내창이 떠 있는 동안
;    다른 창의 F5 새로고침 등이 막히던 것 - 7.6.0처럼 / 작업 중 확인창은 IsMacroRunning이라 지금처럼 흡수)
;  - 오류 창이 떠 있는 동안(KeyQ.errHold)은 담지 않음 (점검 q1 - KeyQueueTake가 버림)
KeyQueueCapturing() => (IsMacroRunning || PopupManager.Busy || KeyQ.list.Length > 0 || (KeyQ.starting > 0 && !IsConfirming))

; [F1~F5 누름] $F1~$F4·팝업 $F5 단축키가 부름 - 선입력이 받지 않으면 지금처럼: 팝업이 열려 있으면 팝업 키, 아니면 그 작업 (KeyDispatch)
FKeyDown(k) {
    if !KeyQueueTake(k)
        KeyDispatch(k)
}

; [키 넣기] 팝업이 열려 있으면 팝업 키, 아니면 F1~F4 작업 - 넣는 동안은 KeyQ.starting을 올려 다른 F키를 줄에 담음
;  - 7.7.0 점검 cap2 (2026-10-27): 직접 누른 F2는 작업 시작(BeginMacro) 전에 추천 창 확인(크롬 창 전체 읽기, 업무 PC 약 1.25초)을 함
;    -> 그 틈에 누른 증상 키가 담기지 않고 크롬(F5 새로고침 등)이나 F1 작업으로 가던 문제 막음
;  - 0.6.0 (사용자 2026-11-06 Q5): 통합 설정 창이 앞 창이면 팝업 밖 F1~F4 작업을 하지 않고 툴팁만 (KeyGlobalAction -> SettingsKeyBlocked - 예전 0.1.0: 작은 HUD 설정 창을 닫고 넣음)
KeyDispatch(k) {
    KeyQ.starting += 1
    try {
        if PopupManager.IsOpen
            PopupManager.HandleKey(k)
        else
            KeyGlobalAction(k)
    } finally
        KeyQ.starting -= 1
}

; [Shift+F1·Shift+F2 누름] 0.2.0 (사용자 2026-11-04) - $+F1·$+F2 단축키가 부름 (k = "F1" / "F2")
;  - 버림 (줄에 담지 않음 - 사용자 2026-11-04 '작업 중·팝업이 열려 있을 때 누른 Shift+F1·F2는 버림'): ShiftFKeyBlockWhy가 이유를 주면 로그 한 줄 + 뗄 때까지 'q'
;    (작업 중 Shift+F키를 예전 *F1의 KeyQueueStar가 '수식키와 함께 누른 키는 담지 않음'으로 흡수하던 것과 같은 결과 - 툴팁 없음: 작업·팝업·확인창 안내를 덮지 않게)
;  - 누른 채 자동 반복: 그 키를 뗄 때까지(KeyQ.held "F1"·"F2") 버림 - 작업이 끝난 뒤에도 다시 시작하지 않음 (F1~F4의 'd' 자동 반복과 달리 - 새 단축키라 늘 버림)
;    · 0.2.0 점검 key-1: 받아들인 누름도 'q'로 기억 (예전 'd') - Shift를 먼저 떼고 F키를 계속 누르면 자동 반복이 수식키 없는 F1·F2로 들어오는데,
;      'd'면 KeyQueueTake가 작업 밖에서 '지금처럼'으로 보내 보통 F1(업무예약·콜대기)·F2(복사 길)가 돌았음 -> 'q'는 뗄 때까지 늘 버림
;  - 0.2.0 점검 key-3: 맨 앞(단축키 스레드 첫머리 - 누른 때가 맞음)에서 '같은 키 짧게 두 번' 기록(KeyQueueDup)에 남김
;    -> 바로 뒤(같은키간격 안) 보통 F2·Shift+F2가 둘째로 걸려 버려짐 (예전: Shift+F2 바로 뒤 튄 F2가 증상 2번으로 담겼음) / 둘째 Shift 누름이면 로그 한 줄 + 'q'
;  - 넣는 동안은 KeyQ.starting을 올려 그사이 누른 다른 F키를 줄에 담음 (KeyDispatch와 같음) + 0.6.0: 설정 창이 앞이면 툴팁만 (F1~F4와 같음 - SettingsKeyBlocked)
;  - 누른 Shift: 두 작업 모두 키를 보내기 전에 ReleaseModifiers(보조키를 뗄 때까지 0.3초 기다린 뒤 아직 눌려 있으면 떼는 신호)를 지남
;    (Shift+F1 = ExtractCustomerInfo 맨 앞 / Shift+F2 = F2 1부 BeginMacro 바로 뒤 - 그 전 CSMS 계약 목록 읽기는 키를 보내지 않음)
;  - 0.10.0 (단축키 표): key = 누른 키 글자 (기본 "+F1"·"+F2" - KeysPlan이 넘김, "" 이면 지금 표의 키) / k = 어느 작업("F1"·"F2")
;    · 누른 채 기억·두 번 막기 이름은 바탕 키 (KeyBase - 기본 "F1"·"F2"로 0.9.0과 같음) / 로그·툴팁 이름은 KeyLabel (기본 'Shift+F1')
ShiftFKeyDown(k, key := "") {
    if (key == "")
        key := KeyTbl.bind["SF" SubStr(k, 2)]
    b := KeyBase(key), lab := KeyLabel(key)
    if KeyQ.held.Has(b)   ; 누른 채 자동 반복 (또는 앞 누름을 아직 안 뗌)
        return
    if KeyQueueDup(b) {   ; (KeyPressTick이 이 단축키 메시지 시각을 읽도록 맨 앞 - Map 확인은 메시지를 꺼내지 않음)
        Log("KEY  같은 키 짧게 두 번 - 둘째 " lab " 버림")
        KeyQueueHeld(b, "q", key)
        return
    }
    if ((why := ShiftFKeyBlockWhy()) != "") {
        Log("KEY  " lab " 버림 - " why)
        KeyQueueHeld(b, "q", key)
        return
    }
    ; 0.2.0 재점검 keyfix-1: 받는 때(위 이유 없음 = 담는 때가 아님)는 '같은 키 두 번 뒤 미리 누른 키 안 받음'을 풂 (KeyQueueTake '담는 때가 아니면 풂'과 같은 규칙)
    ;  - Shift+F2 시작 전 거절은 작업 끝(KeyQueueOnEnd)을 거치지 않아, 거절 전 튄 F2가 켠 dupBlock이 다음 Shift+F키 작업 중 미리 누른 키를 버리게 남았음
    KeyQ.dupBlock := false
    KeyQueueHeld(b, "q", key)
    KeyQ.starting += 1
    try {
        if SettingsKeyBlocked(lab)   ; 0.6.0 Q5: 설정 창이 앞이면 툴팁만
            return
        if (k == "F1")
            ShiftF1Read()
        else if (k == "F4")   ; 0.10.0 (사용자 2026-11-10): Shift+F4 = 재통화 이력셋 팝업 (고르면 재통화 문구 + 줄바꿈 + 이력셋 / 셋째 점검 sf-1: Shift를 쥔 채 누른 번호 키도 그 줄 - KeysPlan 1-2))
            ShowHistoryMenu(true)
        else
            ProcessStep3_Salesforce("multi")
    } finally
        KeyQ.starting -= 1
}
; [Shift+F키를 버릴 이유] "" = 받음 / 오류 창(KeyQ.errHold) · 확인창(IsConfirming) · 팝업 열림 · 작업 중 · 선입력 키 남음 · 작업 시작 중 (고정 낱말 - t10 시험)
ShiftFKeyBlockWhy() {
    global IsMacroRunning, IsConfirming
    if (KeyQ.errHold)
        return "오류 창"
    if (IsConfirming)
        return "확인창"
    if (PopupManager.IsOpen)
        return "팝업 열림"
    if (IsMacroRunning)
        return "작업 중"
    if (KeyQ.list.Length > 0)
        return "선입력 키 남음"
    if (PopupManager.Busy || KeyQ.starting > 0)
        return "작업 시작 중"
    return ""
}

; [작업 중 F키 단축키 *F1~*F11] 수식키(Ctrl·Alt·Shift·Win)를 실제로 함께 누른 F키는 담지 않고 흡수만 (7.6.0처럼) - 점검 cap3
;  - 실제 누름('P')으로 봄: 스크립트가 보내는 가상 Ctrl(Send("^c") 등) 중에 누른 맨 F키는 담음
;  - 흡수한 누름도 뗄 때까지 'q'로 기억 (점검 gap1 - 수식키를 먼저 떼고 F키를 계속 누르면 자동 반복이 새 누름으로 담기고 로그가 쌓이던 것)
;  - (짐작 - 점검 hk1: 긴 화면 읽기 뒤에 이 스레드가 늦게 돌면 그사이 뗀 수식키를 못 봄. 업무 PC에서 Alt+F4 뒤 'KEY  담음 F4'가 보이면 고침)
;  - 0.10.0 (단축키 표): 팝업 번호·작업 키가 아닌 F키(다시 불러오기·비상 중지 키 - 기본 F12 / 팝업 번호를 옮겨 역할이 없어진 F키)는 담지 않고 흡수만 (KeyQueueRole)
KeyQueueStar(hk) {
    k := SubStr(hk, 2)   ; '*F10' -> 'F10'
    if (k == KeyTbl.bind["STOP"]) {   ; 0.10.0 점검 key-4: 비상 중지 키를 이 F키로 옮겼으면 보조키가 함께여도 비상 중지 (0.9.0 '~*Esc'와 같게 - 기본 Esc는 여기 안 옴)
        ;  - 재점검 rk-1: 지금 눌린 보조키 조합이 다른 기능 키(예: HUD Shift+F11 - 작업 중이라 그 변형이 꺼져 여기로 옴)면 비상 중지하지 않고 흡수만
        ;    / 다른 키가 남긴 'q'(보조키 있는 작업 키의 자동 반복 - 보조키를 먼저 뗌)도 비상 중지하지 않음 (재점검 rk-3 - StopKeyDown이 봄)
        md := (GetKeyState("Ctrl", "P") ? "^" : "") (GetKeyState("Alt", "P") ? "!" : "") (GetKeyState("Shift", "P") ? "+" : "")
        if (md != "" && KeyTbl.actOf.Has(md k)) {
            KeyQueueHeld(k, "q", md k)
            return
        }
        StopKeyDown(k)
        return
    }
    if !KeyQueueRole(k)   ; (기본값 F12 = 0.9.0 '*F12:: return'과 같음 - 기록·'q' 없음)
        return
    if (GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P") || GetKeyState("Shift", "P") || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")) {
        if !(KeyQ.held.Has(k) && KeyQ.held[k] == "q")
            Log("KEY  수식키와 함께 누른 " k "는 담지 않음")
        KeyQueueHeld(k, "q", "*")   ; (재점검 rk-3: 보조키와 함께 흡수한 누름 - 비상 중지·다시 불러오기 키 몸통이 그 자동 반복을 받지 않게)
        return
    }
    KeyQueueTake(k)
}

; [같은 키 짧게 두 번] 7.7.1 (사용자 2026-10-30: '같은 키를 실수로 두 번 눌렀을 때 방지' - 0.5초 / 7.8.0 사용자 2026-11-02 '너무 길다' 0.3초 / 0.0.1 사용자 2026-11-02 '0.3초도 거슬림' 0.15초, [옵션] 같은키간격)
;  - 반환 true = 바로 앞 새 누름과 같은 키를 KeyQ.dupMs 안에 다시 누름 -> 부른 쪽(KeyQueueTake)이 그 누름을 버림
;  - 누른 때 = KeyPressTick (단축키 메시지가 큐에 들어온 때) -> 긴 화면 읽기 동안 밀려 한꺼번에 처리되거나, 첫 누름은 바로 처리되고 둘째는
;    읽기 뒤에 처리돼도 실제로 누른 간격으로 봄 (7.7.1 확인 2026-10-30: 예전 '처리한 간격도 짧을 때만' 조건은 F2 -> 1.25초 읽기 동안 튄 F2를 못 걸렀음)
;  - 간격이 음수(누른 때를 한쪽만 '지금'으로 잡은 드문 때)면 두 번으로 보지 않음
;  - 새 누름만 셈 (누른 채 자동 반복은 KeyQ.held가 따로 버림) / 버린 누름도 '앞 누름'으로 셈 (빠른 세 번도 하나만)
KeyQueueDup(k) {
    static lastK := "", lastPress := 0
    press := KeyPressTick(), d := press - lastPress
    dup := (KeyQ.dupMs > 0 && k == lastK && d >= 0 && d < KeyQ.dupMs)
    lastK := k, lastPress := press
    return dup
}

; [누른 때] 지금 도는 단축키 메시지가 큐에 들어온 때 (GetMessageTime - 훅이 키를 받은 때, A_TickCount 기준) / 못 믿으면(10초 넘게 전) 지금
;  - 단축키 스레드 맨 앞에서만 부름 (그 사이 다른 메시지를 꺼내면 그 시각이 됨) - KeyQueueTake 부르는 곳 모두 단축키 맨 앞 (7.7.1 확인: 스크래치 시험으로
;    막혀 늦게 처리될 때·Critical 동안에도 그 단축키 메시지 시각이 나옴 / F1~F4·F8은 #HotIf 없는 단축키라 훅이 누를 때 바로 메시지를 올림)
KeyPressTick() {
    now := A_TickCount
    try {
        age := (DllCall("GetTickCount", "UInt") - DllCall("GetMessageTime", "UInt")) & 0xFFFFFFFF
        if (age < 10000)
            return now - age
    }
    return now
}

; [오류 창 끝] HandleGlobalError가 우선순위 -1 한 번짜리 타이머로 부름 - 오류 창을 띄운 스레드가 끝난 뒤에야 돎 (점검 q1)
KeyQueueErrHoldEnd() {
    KeyQ.errHold := false
}

; [키 뗌] F키 뗌 단축키가 부름 - '누른 채' 기억(KeyQ.held)을 바로 지움 (30ms 타이머 KeyQueueHeldTick은 뗌 단축키가 안 걸린 때의 대비) - 점검 cap5
;  - 긴 화면 읽기 동안에는 타이머가 못 돌고 '누름 -> 뗌 -> 다시 누름'이 한꺼번에 들어옴 -> 뗌을 차례대로 처리해야 둘째 누름을 자동 반복으로 버리지 않음
KeyQueueUp(hk) {
    k := KeyBase(hk)   ; '*F1 up' -> 'F1' (0.2.0: '$+F1 up' -> 'F1'도 / 0.10.0: 바탕 키 KeyBase - '$^!F5 up' -> 'F5')
    if KeyQ.held.Has(k)
        KeyQ.held.Delete(k)
}

; [팝업 밖 F1~F4 작업] 단축키와 같은 함수 (FKeyDown·꺼내기 공통) / 반환: 그 키의 작업이 있으면 true (F5~는 팝업 밖에서 스크립트가 쓰지 않는 키 - false)
;  - 0.6.0 (사용자 2026-11-06 Q5): F1~F4면 통합 설정 창이 앞일 때 작업하지 않고 툴팁만 (선입력에서 꺼낸 키도 - KeyQueueTick은 KeyDispatch를 거치지 않음 / 그 키는 쓴 것으로 봄)
;  - 0.10.0 (단축키 표): k = 키 글자 -> 작업 키 표(KeyJobOf)에서 찾음 (기본 F1~F4 = 0.9.0과 같음 / 맞바꾼 키·옮긴 키도 / 작업 키가 아니면 false)
KeyGlobalAction(k) {
    j := KeyJobOf(k)
    if (j != "" && SettingsKeyBlocked(KeyLabel(k)))
        return true
    switch j {
        case "J1": ProcessFirstChromeData()
        case "J2": ProcessStep3_Salesforce()
        case "J3": ProcessStep4_SendMessage()
        case "J4": ShowHistoryMenu()
        default:   return false
    }
    return true
}

; [담기] F키 누름 단축키가 부름 - 반환 true = 선입력이 받음(줄에 담음 / 자동 반복이라 버림 -> 부른 단축키는 아무것도 안 함) / false = 지금처럼
;  - 줄에 담은 누름('q')의 자동 반복은 담는 때가 아니어도 버림 (줄을 다 쓴 뒤 같은 누름이 F1 작업 등으로 새지 않게)
;  - 확인창·안내창(IsConfirming)이면 담지 않고 남은 키 취소 -> 지금처럼 (작업 키는 '다른 작업 진행 중' 안내 / 작업 중 F5~는 버림)
;  - 담지 않는 때(작업 밖·줄 빔)는 뗄 때까지 'd'로 기억만 -> 그 키로 시작한 작업 도중의 자동 반복은 버림 (새 누름으로 담지 않게)
;    / 작업이 끝난 뒤의 'd' 자동 반복은 지금처럼 그 키 동작으로 (예전 그대로 - 바꾸지 않음)
;  - 7.7.0 점검 (2026-10-28):
;    · 오류 창이 떠 있는 동안(KeyQ.errHold)은 담지도 쓰지도 않고 버림 (q1 - 오류 창을 닫는 순간 그동안 누른 키로 작업·발송이 이어지지 않게)
;    · 확인창 중 같은 누름의 자동 반복('d')은 조용히 버림 (gap3 - 같은 키 스레드 2개라 7.6.0처럼 버려지지 않고 '다른 작업 진행 중' 툴팁이 되풀이되던 것)
;  - 0.10.0 (단축키 표): k = 키 글자 (줄에 그대로 담음 - 꺼낼 때 팝업이면 번호 표, 아니면 작업 표) / 누른 채 기억·두 번 막기는 바탕 키 b (기본 F키는 k와 같음)
;    · 보조키가 있는 키(옮긴 작업 키 Ctrl+F2 등)는 담지 않는 때도 'q' (Shift+F1과 같은 까닭 - 보조키를 먼저 떼면 자동 반복이 맨 F키로 들어와 F5 새로고침 등으로 가지 않게)
KeyQueueTake(k) {
    global IsConfirming
    b := KeyBase(k), lab := KeyLabel(k)
    prev := KeyQ.held.Has(b) ? KeyQ.held[b] : ""
    if (prev == "q")
        return true
    if (KeyQ.errHold) {   ; (뗄 때까지 'q' - 누른 채 오류 창을 닫아도 자동 반복이 작업으로 가지 않게 / 키마다 로그 한 줄 - 2차 확인)
        if (prev == "")
            Log("KEY  오류 뒤라 버림 " lab)
        KeyQueueHeld(b, "q", k)
        return true
    }
    if (KeyQ.dupBlock) {   ; 7.7.1 같은 키 두 번 뒤 '이번 작업 동안 미리 누른 키 안 받음' (사용자 2026-10-30) - 담는 때가 끝나면 풂
        if KeyQueueCapturing() {
            if (prev == "")
                Log("KEY  같은 키 두 번 뒤라 버림 " lab)
            KeyQueueHeld(b, "q", k)
            return true
        }
        KeyQ.dupBlock := false
    }
    if (prev == "" && KeyQueueDup(b)) {   ; 7.7.1 같은 키를 짧게 두 번 (실수) -> 둘째는 담지도 쓰지도 않음 (작업 중이든 아니든 - 사용자 2026-10-30)
        Log("KEY  같은 키 짧게 두 번 - 둘째 " lab " 버림")
        KeyQueueHeld(b, "q", k)              ; (뗄 때까지 그 누름의 자동 반복도 버림)
        ; 작업 중(담는 때)이면 둘째가 실수였는지 일부러였는지 모름 -> 남은 키 취소 + 이번 작업이 끝날 때까지 미리 누른 키 안 받음
        ;  (둘째만 버리면 뒤 키가 한 칸씩 밀려 엉뚱한 증상·추천으로 [저장] - 사용자 2026-10-30 '이번 작업 동안 미리 누른 키 안 받음')
        if KeyQueueCapturing() {
            KeyQueueCancel("같은 키 짧게 두 번", false)
            KeyQ.dupBlock := true
            Log("KEY  같은 키 두 번 -> 이번 작업 동안 미리 누른 키 안 받음")
            Tip("❌ 같은 키 두 번 - 선입력 멈춤", 2500, , false)
            KeyQTipUpdate()   ; (0.11.0: 예전 UpdateHud - 선입력 줄은 마우스 옆 표시로)
        }
        return true
    }
    kind := KeyHasMod(k) ? "q" : "d"   ; (0.10.0 - 위 머리 주석 / 기본 키는 늘 'd' = 0.9.0)
    if (IsConfirming) {
        KeyQueueCancel("확인창이 떠 있음")
        if (prev == "d")
            return true
        KeyQueueHeld(b, kind, k)
        return false
    }
    if !KeyQueueCapturing() {
        KeyQueueHeld(b, kind, k)
        return false
    }
    if (prev != "")          ; 바로 쓴 누름('d')을 아직 안 뗌 = 자동 반복 -> 버림
        return true
    KeyQ.list.Push(k)
    KeyQueueHeld(b, "q", k)
    Log("KEY  담음 " lab " (줄: " KeyQueueText() ")")
    KeyQTipUpdate()   ; 0.11.0 마우스 옆 선입력 표시 (예전 UpdateHud - HUD 선입력 줄)
    SetTimer(KeyQueueTick, 50, -1)   ; 우선순위 -1 (꺼내기 - 위 설명)
    return true
}

; [누른 키 기억] 뗄 때까지 (30ms마다 실제 키 상태 - 팝업 HeldKeys와 같은 방식)
;  - 0.10.0 재점검 rk-2·rk-3: by = 그 기억을 남긴 키 글자 (보조키 있는 작업 키 Ctrl+F2·Shift+F1 등 - 없으면 바탕 키 그대로, '*' = 보조키와 함께 흡수한 누름)
;    -> 비상 중지·다시 불러오기·일시정지·창 등록·물결 키 몸통은 '다른 키가 남긴 q'(KeyHeldByOther)의 자동 반복을 받지 않음 (보조키를 먼저 떼고 계속 누른 때)
KeyQueueHeld(k, kind, by := "") {
    KeyQ.held[k] := kind, KeyQ.by[k] := (by != "") ? by : k
    SetTimer(KeyQueueHeldTick, 30)
}
; [다른 키가 남긴 'q'인지] 키 글자 k의 바탕 키가 'q'이고 그 기억을 남긴 키가 k가 아님 (기본값이면 그런 'q'는 Shift+F1·Shift+F2·작업 중 수식키 흡수뿐 - 그 바탕 키 F1·F2·F키는 비상 중지 등 키가 아님)
KeyHeldByOther(k) {
    b := KeyBase(k)
    return (KeyQ.held.Has(b) && KeyQ.held[b] == "q" && KeyQ.by.Has(b) && KeyQ.by[b] != k)
}
KeyQueueHeldTick() {
    for k in KeyQ.held.Clone()
        if !GetKeyState(k, "P")
            KeyQ.held.Delete(k)
    if (!KeyQ.held.Count)
        SetTimer(KeyQueueHeldTick, 0)
}

; [남은 키 글] 'F1 → F4 → F3' (선입력 표시·로그 공통 - 0.10.0: 키 화면 이름 KeyLabel, 기본 F키는 같은 글 / 0.11.0: 예전 HUD 줄 대신 마우스 옆 표시 KeyQTipWant)
KeyQueueText() {
    s := ""
    for k in KeyQ.list
        s .= ((A_Index > 1) ? " → " : "") KeyLabel(k)
    return s
}

; [남은 키 모두 취소] why: 로그 이유 (고정 낱말·키 이름만) / showTip: 툴팁 '❌ 선입력 취소'(0.6.0 - 예전 '⏹ 선입력 취소됨') (새로고침 직전 등은 false)
;  - 남은 키가 없으면 아무것도 안 함 (false) / 뗄 때까지 기억(KeyQ.held)은 그대로 - 담았던 누름의 자동 반복은 계속 버림
;  - 작업 끝(멈춤·경고 붙은 완료 - KeyQueueOnEnd)·F3 끝 경고·클립보드 못 되돌림·전역 오류에서 부를 때는 showTip false
;    (그 작업의 완료·경고·멈춤 안내를 덮지 않게 - 점검 deq8 / 취소는 로그·마우스 옆 선입력 표시가 사라지는 것으로 앎 - 0.10.0까지 HUD 줄)
KeyQueueCancel(why, showTip := true) {
    if (!KeyQ.list.Length)
        return false
    left := KeyQueueText()
    KeyQ.list := []
    KeyQ.expect := ""
    SetTimer(KeyQueueTick, 0)
    Log("KEY  선입력 취소 - " why " (버린 키: " left ")")
    KeyQTipUpdate()   ; 0.11.0 선입력 표시 숨김 (예전 UpdateHud)
    if (showTip)   ; (인자 이름을 tip으로 하면 Tip() 부르기가 실행 중 오류 - AHK 함정)
        Tip("❌ 선입력 취소", 2000, , false)
    return true
}

; [앞 작업 끝] EndMacro가 그 작업의 첫 끝에만 부름 - 다음 단계를 정해 두기만 함 (남은 키가 없어도 정함: 끝난 뒤 Busy 틈에 담기는 키가 있음)
;  - 추천 기다림: 추천 창 기다리기가 켜졌거나(RecommendWatchActive) 작업 정리 뒤 추천 메뉴를 바로 띄울 표시(F2RecMenuPending)
KeyQueueOnEnd(name, result) {
    global RecommendWatchActive, F2RecMenuPending
    nx := KeyQueueExpect(name, result, RecommendWatchActive || F2RecMenuPending)
    KeyQ.dupBlock := false   ; 7.7.1: 같은 키 두 번 뒤 '이번 작업 동안 안 받음'은 그 작업 끝까지
    ; 7.7.1 F1 점검 note1 (사용자 2026-10-30 'F1 뒤 바로 잇는 F1은 취소'): F1 작업(콜대기·고객정보 기록) 끝 다음 키가 F1이면 취소
    ;  (추출 중에 한 번 더 누른 F1 - 이어서 돌면 같은 고객을 다시 추출·CSMS 조회하거나(7.7.x까지는 업무.txt에 다시 적음), 콜대기 중이면 통화 감지를 끔 / 7.6.0은 그 누름을 버렸음)
    ;  - 0.10.0 (단축키 표): '다음 키가 F1 작업 키' (KeyJobOf - 기본 F1 = 0.9.0 / 작업 이름 'F1 …'은 키와 상관없는 이름)
    if (SubStr(nx, 1, 3) != "취소:" && SubStr(name, 1, 3) == "F1 " && KeyQ.list.Length && KeyJobOf(KeyQ.list[1]) == "J1")
        nx := "취소:F1 뒤 F1"
    KeyQ.endTick := A_TickCount
    if (SubStr(nx, 1, 3) == "취소:") {
        KeyQ.expect := ""
        KeyQueueCancel(SubStr(nx, 4), false)   ; 점검 deq8: 취소 툴팁 없음 - 작업이 띄운 완료·경고 툴팁을 덮지 않게 (취소는 로그·선입력 표시가 사라지는 것으로)
        return
    }
    KeyQ.expect := nx
}

; [앞 작업 끝 -> 다음 단계] 순수 함수 (화면 없이 시험 - t10) - 코드에서 확인한 것만 정하고 모르면 취소
;  - '완료(증상 선택 팝업으로)' (F2 1부): 증상 팝업이 이미 떠 있음 -> "popup"
;  - '넘김 - 추천 창 없음(이력셋 팝업)': 이력셋 팝업이 곧 뜸 -> "popup" / '넘김 - 백그라운드 재확인(…)' -> 취소 / 그 밖의 '넘김'(F1 고객정보 추출로) -> "" (다음 키)
;    (점검 deq1 2026-10-27: 백그라운드 재확인은 새 고객 화면을 아직 못 읽고 기록도 안 끝난 상태 - 미리 누른 F2가 직전 고객 화면에서 돌지 않게)
;  - '중단 - …' -> 취소 (앞 작업 멈춤) / '완료(…)'·결과 없음 -> 취소 (경고 붙은 완료 - 사용자가 화면을 볼 일이 있음)
;  - '완료': F2 2부 -> 추천 기다림이면 "recommend" / 아니면 취소 (같은 계약이라 AI 추천을 건너뜀 - 추천 메뉴가 안 오는데 미리 누른 키가 무엇을 위한 것인지 모름)
;           상담결과 추천 선택 -> 이력셋 팝업이 곧 뜸 "popup" / 그 밖(이력셋 붙여넣기·F3·F1 등) -> "" (다음 키를 바로)
;  - 반환: "" / "popup" / "recommend" / "취소:이유"
KeyQueueExpect(name, result, recWait) {
    if (result == "완료(증상 선택 팝업으로)")
        return "popup"
    if (SubStr(result, 1, 2) == "넘김") {
        if InStr(result, "백그라운드 재확인")
            return "취소:새 고객 화면을 아직 못 읽음 (백그라운드 재확인)"
        return InStr(result, "이력셋 팝업") ? "popup" : ""
    }
    if (SubStr(result, 1, 2) == "중단")
        return "취소:앞 작업 멈춤"
    if (result != "완료")
        return (result == "") ? "취소:앞 작업 결과 모름" : "취소:앞 작업이 경고 붙은 완료로 끝남"
    if (name == "F2 상담입력 2부")
        return recWait ? "recommend" : "취소:F2 끝 - 추천 메뉴를 기다리지 않음 (같은 계약)"
    if (name == "상담결과 추천 선택")
        return "popup"
    return ""
}

; [평소 흐름 팝업] 증상·추천·이력셋·발송 (창 등록 winlock·물결 키 메뉴 tilde는 흐름 밖 -> 취소)
KeyQueueFlowPopup(id) => (id == "symptom" || id == "recommend" || id == "history" || id == "sendopt")

; [팝업 이름] 로그용 짧은 이름
KeyQueuePopupName(id) {
    static names := Map("symptom", "증상", "recommend", "추천", "history", "이력셋", "sendopt", "발송", "winlock", "창 등록", "tilde", "물결 키 메뉴")
    return names.Has(id) ? names[id] : id
}

; [꺼내기 타이머] 우선순위 -1, 50ms (남은 키가 있는 동안만 - 줄이 비면 스스로 끔) - 위 머리 설명
;  - 무엇을 넣을지는 KeyQueueNext가 정함 (기다림·취소면 "") -> 넣는 일(팝업 키·작업)은 이 함수 끝에서 try 밖으로
;    (정하는 쪽에서 오류가 나면 남은 키를 버리고 타이머를 끔 - 50ms마다 오류 창이 되풀이되지 않게 / 넣은 작업의 오류는 평소처럼 전역 오류 처리)
;  - 넣는 일은 평소 단축키와 같은 우선순위 0으로 (이 타이머는 -1 - 다른 스레드가 도는 동안 끼어들지 않으려고)
;  - 점검 cap4 (2026-10-27): 처음부터 끝까지 KeyQ.starting을 올려 둠 -> 마지막 키를 줄에서 뺀 뒤 넣기 전 틈에 누른 키도 줄에 담음
;    (그 틈에 누른 다음 키가 지금 팝업에 바로 들어가 순서가 바뀌던 문제)
KeyQueueTick() {
    popId := "", k := ""
    KeyQ.starting += 1
    try {
        try {
            k := KeyQueueNext(&popId)
        } catch Any as e {
            k := ""
            KeyQ.list := [], KeyQ.expect := ""
            SetTimer(KeyQueueTick, 0)
            try Log("KEY  선입력 오류로 남은 키 버림: " e.Message)
            try KeyQTipUpdate()   ; (0.11.0: 예전 UpdateHud)
        }
        if (k == "")
            return
        Thread("Priority", 0)
        if (popId != "")
            PopupManager.HandleKey(k, true)   ; 셋째 뜻 fed: 팝업이 뜰 때 눌려 있던 키 무시(HeldKeys)를 거치지 않음
        else
            KeyGlobalAction(k)
    } finally
        KeyQ.starting -= 1
}

; [꺼낼 키 정하기] 반환: 지금 넣을 키 ("" = 기다림 또는 취소함) / popId: 넣을 팝업 ("" = 팝업 밖 F1~F4 작업)
;  - 확인창·일시정지 -> 취소 / 작업·팝업에서 고른 작업이 도는 중 -> 기다림 (끝나면 EndMacro가 다음 단계를 정함)
;  - 평소 흐름 팝업이 떠 있음 -> 그 팝업에 / 흐름 밖 팝업(창 등록·물결 키 메뉴) -> 취소
;  - 작업·팝업 없음 -> 앞 작업 끝이 정한 다음 단계: 'recommend' 추천 감시가 도는 동안 기다림(한도 = [옵션] 추천대기초, 끝났는데 메뉴가 없으면 취소)
;    / 'popup' 3초 안에 팝업이 안 뜨면 취소 / '' F1~F4 작업으로 (F5~F11은 팝업 밖에서 넣지 않고 취소 - 앱으로 보내지 않음)
;  - 꺼낸 키는 로그('KEY  꺼냄')·선입력 표시(0.11.0 - 예전 HUD 줄)를 고친 뒤 넣기 직전에 팝업을 다시 보고, 그 사이 바뀌었으면(다른 스레드가 끼어든 드문 때) 넣지 않고 취소
KeyQueueNext(&popId) {
    global IsMacroRunning, IsConfirming, RecommendWatchActive, RecommendWaitSec
    popId := ""
    if (!KeyQ.list.Length) {
        SetTimer(KeyQueueTick, 0)
        return ""
    }
    if (IsConfirming)
        return (KeyQueueCancel("확인창이 떠 있음"), "")
    if (A_IsSuspended)            ; 일시정지 (남은 키가 있으면 F8은 담기므로 트레이 메뉴 등으로 켠 경우)
        return (KeyQueueCancel("일시정지"), "")
    if (IsMacroRunning || PopupManager.Busy)
        return ""
    if PopupManager.IsOpen {
        if !KeyQueueFlowPopup(PopupManager.ActiveId)
            return (KeyQueueCancel("흐름에 없는 창 (" KeyQueuePopupName(PopupManager.ActiveId) ")"), "")
        popId := PopupManager.ActiveId
        ;  - 0.10.0 (단축키 표): 꺼낸 키 글자 -> 팝업 번호 (KeyPopSlot - 팝업 번호 키가 아니면(옮긴 작업 키 Ctrl+F2 등) 그 팝업에 없는 키로 봄)
        slot := KeyPopSlot(KeyQ.list[1])
        if (slot == "" || !PopupManager.KeyMap.Has(slot))   ; 점검 deq2: 그 팝업에 없는 키 (예: 증상이 5개인데 F7) -> 다음 키가 같은 팝업에 들어가지 않게 모두 취소
            return (KeyQueueCancel(KeyLabel(KeyQ.list[1]) " - " KeyQueuePopupName(popId) " 팝업에 없는 키"), "")
    } else {
        waited := A_TickCount - KeyQ.endTick
        if (KeyQ.expect == "recommend") {
            if (RecommendWatchActive || waited < KeyQ.waitMs)
                return ""
            return (KeyQueueCancel("추천 메뉴가 안 뜸 (추천대기초 " RecommendWaitSec "초)"), "")
        }
        if (KeyQ.expect == "popup") {
            if (waited < KeyQ.waitMs)
                return ""
            return (KeyQueueCancel("다음 창이 " (KeyQ.waitMs // 1000) "초 안에 안 뜸"), "")
        }
        if (KeyJobOf(KeyQ.list[1]) == "")   ; (0.10.0: 작업 키 표 - 기본 F1~F4 = 0.9.0 / 팝업 번호만인 키는 넣지 않음)
            return (KeyQueueCancel("팝업이 없을 때 " KeyLabel(KeyQ.list[1]) "는 넣지 않음"), "")
    }
    k := KeyQ.list.RemoveAt(1)
    KeyQ.expect := ""
    Log("KEY  꺼냄 " KeyLabel(k) " -> " ((popId != "") ? KeyQueuePopupName(popId) " 팝업" : KeyShortName(KeyJobOf(k))) (KeyQ.list.Length ? " (남은 키: " KeyQueueText() ")" : ""))
    KeyQTipUpdate()   ; 0.11.0 선입력 표시 (남은 키 글로 / 다 썼으면 숨김 - 예전 UpdateHud)
    if ((PopupManager.IsOpen ? PopupManager.ActiveId : "") != popId) {
        KeyQ.list.InsertAt(1, k)
        KeyQueueCancel("넣기 직전 창이 바뀜")
        popId := ""
        return ""
    }
    return k
}

; ==========================================================
; [선입력 표시] 0.11.0 (사용자 2026-11-10 '그 선입력은 좀 더 시인성이 좋은 곳에 … 선입력 해 놓은 거는 마우스 툴팁에다 표시를 해 줘'
;  -> 선택 '마우스 옆으로 옮김' · '마우스를 따라다님' · '어두운 바탕 노랑 글' / 이어서 'HUD 숨김 적용 시 그 툴팁도 같이 숨겨줘야 돼')
;  - 무엇: 남은 선입력 키(KeyQ.list)를 마우스 커서 오른쪽 아래 작은 창에 '⏳ 선입력  F2 → F4 → F3' (글 KeyQTipWant - 키 이름은 KeyQueueText, 0.10.0 바뀐 키 이름)
;    · 7.7.0~0.10.0의 HUD 맨 아래 '선입력' 줄(키가 남았을 때만 생기던 4번째 줄)을 대신함 - HUD 높이가 선입력 때문에 바뀌지 않음
;    · 모양: HUD 바탕 UiCol.HudBg + 노랑 굵은 글 UiCol.QTipText (FFD54F - 예전 선입력 줄 이름표 노랑) · 맑은 고딕 12 굵게 · 얇은 테두리 · 불투명도 240
;      (12 까닭: 커서 옆에 붙어 다니므로 HUD 기본 글자 14보다 조금 작게, 보통 툴팁 9보다 크게 - 개발 결정, 설정으로 두지 않음)
;  - 보이는 때: 남은 키가 있고 HUD가 보일 때 (F8 일시정지 HudPaused·F7 끔 HudOff면 숨김 = HudVisibleApply의 HUD 보임과 같은 조건 - 예전 HUD 줄이 보이던 때)
;    · 다시 맞추는 곳 (KeyQTipUpdate): 줄이 바뀌는 곳(담기 KeyQueueTake·꺼내기 KeyQueueNext·취소 KeyQueueCancel·꺼내기 오류 KeyQueueTick - 예전 그 자리의 UpdateHud)
;      + HUD 보임이 바뀌는 곳(HudVisibleApply - F7·F8) / 보일 글이 지금과 같으면(숨음 포함) 아무것도 안 함 - 깜박임 없음
;  - 따라다니기 (KeyQTipFollow): 보이는 동안만 50ms 타이머 (숨으면 끔 - HUD 숨김 동안도 쉼)
;    · 50ms 까닭: 초당 20번이면 따라오는 것이 끊겨 보이지 않고(100ms는 늦게 따라옴), 커서가 그대로면 커서 자리만 읽고 끝나 작업을 거의 늦추지 않음
;      (작업 중에 보이는 표시라 우선순위 0 - 꺼내기 타이머처럼 -1이면 작업이 도는 동안 따라가지 않음)
;    · 옮기기는 SetWindowPos (KeyQTipMoveTo - WinMove의 창 대기 SetWinDelay 10ms를 타지 않게, 작업 스레드를 늦추지 않음)
;    · 자리 (KeyQTipPos - 순수 함수, t10): 커서에서 오른쪽 16·아래 20 (논리 px x 화면 배율 - 화살표·글자 커서를 가리지 않는 거리, 개발 결정)
;      / 커서가 있는 모니터 작업 영역(HudMonitorWorkArea)의 오른쪽을 넘으면 커서 왼쪽으로, 아래를 넘으면 커서 위로 접음 (6 떨어짐) + 그래도 넘으면 영역 안으로
;      / 점검 qt-1: 상태 줄을 못 써 작업 안내가 마우스 옆 툴팁(커서 오른쪽 아래)으로 뜨는 길이면 커서 오른쪽 위에 둠 (KeyQTipNearTip - 겹쳐 가리지 않게)
;    · 마우스를 못 읽으면(보안 화면 등 GetCursorPos 실패) 마지막 자리 그대로 (한 번도 못 읽었으면 주 모니터 가운데)
;    · 표시는 늘 커서 끝점에서 떨어져 따라다녀 보통 누르는 자리에 오지 않음 - 마우스 통과는 표시가 늦게 따라올 때(작업이 바빠 타이머가 늦음)를 위한 것
;  - 클릭을 막지 않음: 마우스 통과(WS_EX_TRANSPARENT 0x20 + 반투명 창 WinSetTransparent - HUD 클릭 통과와 같은 방법) · 눌러도 활성 창이 되지 않음(WS_EX_NOACTIVATE) · 보일 때 NA
;    · 늘 위(AlwaysOnTop) + 보일 때·글이 바뀔 때·옮길 때 맨 위로 (나중에 뜬 팝업·설정 창·확인창 위에도 보임 - 마우스 통과라 그 창을 누르는 것은 막지 않음)
;  - Tip(HUD 상태 줄·툴팁)과 따로 놂 (Windows ToolTip 번호를 쓰지 않는 작은 Gui 창) / 로그 없음 - 만들기·그리기 오류만 'KEY  선입력 표시 오류: …' 한 줄
;    (그 실행 동안 표시 안 함 - KeyQTip.broken, F12로 다시 / 선입력 담기·꺼내기·취소는 그대로)
;  - 짐작 (업무 PC 사진으로 확인): ⏳ 기호는 글 칸(GDI)이 글꼴 대체로 한 색으로 그림 (HUD 상태 줄 기호와 같은 방식) / 잰 너비에 4px 여유 (기호 너비가 1~2px 다를 수 있음)
; ==========================================================
class KeyQTip {
    static gui    := ""      ; 표시 창 (처음 보일 때 한 번 만듦 - KeyQTipMake)
    static txt    := ""      ; 글 칸
    static shown  := ""      ; 지금 보이는 글 ("" = 숨음)
    static w      := 0       ; 창 바깥 크기 (실제 px - 자리 계산 KeyQTipAt)
    static h      := 0
    static bw     := 2       ; 테두리 몫 (바깥 - 안쪽, 실제 px - 만들 때 잼)
    static bh     := 2
    static mx     := ""      ; 마지막으로 읽은 커서 자리 (실제 px / "" = 아직 못 읽음)
    static my     := ""
    static broken := false   ; 만들기·그리기 오류가 한 번 남 -> 이 실행 동안 표시 안 함
    static ms     := 50      ; 따라다니기 타이머 간격 (위 까닭)
    static dx     := 16      ; 커서에서 오른쪽 (논리 px)
    static dy     := 20      ; 커서에서 아래 (논리 px)
    static back   := 6       ; 접을 때 커서와 떨어짐 (논리 px)
    static padX   := 8       ; 글 둘레 여백 (논리 px)
    static padY   := 3
    static pt     := 12      ; 글자 크기 (맑은 고딕 굵게)
    static alpha  := 240     ; 불투명도 (마우스 통과에 반투명 창이 필요 - 거의 불투명)
}

; [보일 글] 순수 함수 (t10) - n: 남은 키 수 / hudHidden: HUD가 숨음(F7·F8) / keys: KeyQueueText -> 보일 글 ("" = 숨김)
KeyQTipWant(n, hudHidden, keys) => (n > 0 && !hudHidden) ? "⏳ 선입력  " keys : ""

; [표시 맞추기] 지금 줄·HUD 보임으로 보일 글을 정해 보이거나 숨김 - 같으면 아무것도 안 함 (위 머리 '다시 맞추는 곳')
;  - 맞추는 동안 Critical (다른 스레드의 담기·꺼내기가 끼어들어 옛 글을 그리지 않게 - UpdateHud와 같은 방법, 부른 스레드의 원래 값으로 되돌림)
KeyQTipUpdate() {
    global HudPaused, HudOff
    prevCrit := A_IsCritical
    Critical
    try {
        hidden := false
        try hidden := (HudPaused || HudOff)
        want := KeyQTip.broken ? "" : KeyQTipWant(KeyQ.list.Length, hidden, KeyQueueText())
        if (want == KeyQTip.shown)
            return
        if (want == "")
            KeyQTipHide()
        else
            KeyQTipShow(want)
    } finally {
        Critical(prevCrit)
    }
}

; [보이기] 글을 그리고(KeyQTipDraw - 창·크기·자리) 따라다니기 타이머를 켬 / 그리다 오류면 KeyQTipBroken (표시만 끔)
KeyQTipShow(text) {
    try {
        KeyQTipDraw(text)
    } catch Any as e {
        KeyQTipBroken(e)
        return
    }
    KeyQTip.shown := text
    SetTimer(KeyQTipFollow, KeyQTip.ms)
}

; [숨기기] 타이머를 끄고 창을 숨김 (창을 아직 안 만들었으면 표시만)
KeyQTipHide() {
    SetTimer(KeyQTipFollow, 0)
    KeyQTip.shown := ""
    if IsObject(KeyQTip.gui)
        try KeyQTip.gui.Hide()
}

; [그리기 오류] 이 실행 동안 표시 안 함 + 로그 한 줄 (오류 글만 - 고객 값 없음) / 선입력 자체는 그대로
KeyQTipBroken(e) {
    KeyQTip.broken := true
    KeyQTipHide()
    try Log("KEY  선입력 표시 오류: " e.Message " (이 실행 동안 표시 안 함)")
}

; [창 만들기] 처음 보일 때 한 번 - HUD와 같은 꼴(+AlwaysOnTop -Caption +Border +ToolWindow +Owner) + 마우스 통과 0x20 + 활성 안 됨 0x08000000
KeyQTipMake() {
    if IsObject(KeyQTip.gui)
        return KeyQTip.gui
    g := Gui("+AlwaysOnTop -Caption +Border +ToolWindow +Owner +E0x08000020", "HK 선입력")   ; E0x08000020 = WS_EX_NOACTIVATE | WS_EX_TRANSPARENT
    g.BackColor := UiCol.HudBg
    g.SetFont("s" KeyQTip.pt " bold c" UiCol.QTipText, "Malgun Gothic")
    KeyQTip.txt := g.Add("Text", "x" KeyQTip.padX " y" KeyQTip.padY " w200 +0x80")   ; SS_NOPREFIX ('&' 그대로) / SS_NOTIFY 없음
    g.Show("Hide w100 h30")   ; (숨은 채 크기만 - 테두리 몫을 재려고)
    WinGetPos(, , &ow, &oh, g.Hwnd)
    WinGetClientPos(, , &cw, &ch, g.Hwnd)
    KeyQTip.bw := ow - cw, KeyQTip.bh := oh - ch
    WinSetTransparent(KeyQTip.alpha, g.Hwnd)   ; 반투명(layered) 창이어야 0x20이 누름을 뒤 창으로 보냄
    KeyQTip.gui := g
    return g
}

; [그리기] 글 -> 크기 맞추기(KeyQTipSize) -> 커서 옆 자리에 NA로 보이고 맨 위로
;  - 이 함수만 창을 보이게 함 (시험은 가짜 - 창을 띄우지 않으려고 / 크기·창 옵션·옮기기는 t13이 숨은 창으로 실제로 돌림, 점검 hd-3)
KeyQTipDraw(text) {
    g := KeyQTipMake()
    sz := KeyQTipSize(text)
    KeyQTipCursor()
    p := KeyQTipAt()
    g.Show("x" p[1] " y" p[2] " w" sz[1] " h" sz[2] " NA")
    KeyQTipMoveTo(p)
}

; [크기 맞추기] 글 칸에 글을 넣고 잰 크기로 칸을 옮김 -> [안쪽 너비, 안쪽 높이] (논리 px - Show의 w·h) + KeyQTip.w·h (바깥 실제 px - 자리 계산)
;  - 너비 = 잰 너비 + 4 여유 (못 재면(HudTextW 0) 글자 수 x 글자 크기 x 4/3 어림 - 잘리지 않게 넉넉히)
;  - 높이 = 한 줄 높이 (못 재면 표시 글자 크기로 어림 18 x 12 / 10 - 점검 g-1: 예전 HUD 글자 크기로 어림해 HUD 글자 8이면 잘림)
;  - 창은 보이게 하지 않음 (숨은 창이면 그대로 숨음)
KeyQTipSize(text) {
    t := KeyQTip.txt, s := A_ScreenDPI / 96
    t.Value := text
    w := HudTextW(t, text)
    if (w <= 0)
        w := StrLen(text) * KeyQTip.pt * 4 // 3
    w += 4
    h := HudTextH(t, "-", 2000, KeyQTip.pt)
    t.Move(KeyQTip.padX, KeyQTip.padY, w, h)
    cw := w + 2 * KeyQTip.padX, ch := h + 2 * KeyQTip.padY
    KeyQTip.w := Round(cw * s) + KeyQTip.bw, KeyQTip.h := Round(ch * s) + KeyQTip.bh
    return [cw, ch]
}

; [따라다니기 타이머] 50ms (보이는 동안만) - 커서가 움직였을 때만 옮김 / 못 읽으면 그대로 / 옮기다 오류면 KeyQTipBroken
KeyQTipFollow() {
    if (KeyQTip.shown == "") {
        SetTimer(KeyQTipFollow, 0)
        return
    }
    px := KeyQTip.mx, py := KeyQTip.my
    if (!KeyQTipCursor() || (KeyQTip.mx == px && KeyQTip.my == py))
        return
    try KeyQTipMoveTo(KeyQTipAt())
    catch Any as e
        KeyQTipBroken(e)
}

; [커서 자리 읽기] GetCursorPos (실제 px - WinGetPos·MonitorGet과 같은 기준) -> KeyQTip.mx·my / 못 읽으면 false (마지막 자리 그대로)
KeyQTipCursor() {
    pt := Buffer(8, 0)
    if !DllCall("GetCursorPos", "Ptr", pt)
        return false
    KeyQTip.mx := NumGet(pt, 0, "Int"), KeyQTip.my := NumGet(pt, 4, "Int")
    return true
}

; [지금 둘 자리] 마지막 커서 자리(없으면 주 모니터 가운데)·창 크기·그 모니터 작업 영역 -> KeyQTipPos (떨어짐은 화면 배율을 곱함)
;  - 점검 qt-1: 작업 안내가 마우스 옆 툴팁으로 뜨는 길(KeyQTipNearTip)이면 커서 위로 (툴팁은 커서 오른쪽 아래에 뜸 - 겹쳐 가리지 않게)
KeyQTipAt() {
    mx := KeyQTip.mx, my := KeyQTip.my
    if (mx == "" || my == "")
        mx := A_ScreenWidth // 2, my := A_ScreenHeight // 2
    a := HudMonitorWorkArea(mx, my), s := A_ScreenDPI / 96
    return KeyQTipPos(mx, my, KeyQTip.w, KeyQTip.h, a[1], a[2], a[3], a[4], Round(KeyQTip.dx * s), Round(KeyQTip.dy * s), Round(KeyQTip.back * s), KeyQTipNearTip())
}

; [툴팁 길인지] 점검 qt-1 (2026-11-10) - HUD 상태 줄을 쓸 수 없음(HudStatusOn 거짓)이면 Tip·HudTip 안내가 마우스 옆 Windows 툴팁(커서 오른쪽 아래)으로 뜸
;  - 표시가 보이는 동안 이 길은 상태 줄 그리기 오류(HudStat.broken - 그 실행 동안)뿐 (F7·F8로 HUD가 숨으면 표시도 숨음 / HudGui는 시작 때 만듦) - 드문 길이라 자리만 바꿈
;    (숨기지 않음: 선입력을 볼 곳이 없어지므로 - 점검 반박 의견)
KeyQTipNearTip() => !HudStatusOn()

; [표시 자리] 순수 함수 (t10) - 커서(mx, my)·창 바깥 크기(w, h)·모니터 작업 영역(l, t, r, b)·떨어짐(dx 오른쪽 · dy 아래 · back 접을 때)·above -> [x, y] (모두 실제 px)
;  - 보통 커서 오른쪽 아래 (mx + dx, my + dy) / 오른쪽 끝 r을 넘으면 커서 왼쪽 (mx - back - w) / 아래 끝 b를 넘으면 커서 위 (my - back - h)
;  - above 참(점검 qt-1 툴팁 길): 처음부터 커서 오른쪽 위 (my - back - h) - 위 끝 t를 넘으면 오른쪽 아래로 (툴팁과 겹쳐도 보이는 쪽)
;  - 접어도 영역 밖이면(창이 영역보다 큼·커서가 영역 밖) 영역 안으로 (영역보다 크면 왼쪽·위 끝을 맞춤 - HudGrowInside와 같은 규칙)
KeyQTipPos(mx, my, w, h, l, t, r, b, dx, dy, back, above := false) {
    x := mx + dx, y := above ? my - back - h : my + dy
    if (x + w > r)
        x := mx - back - w
    if (above && y < t)
        y := my + dy
    if (y + h > b)
        y := my - back - h
    return [Max(l, Min(x, r - w)), Max(t, Min(y, b - h))]
}

; [옮기기·맨 위로] SetWindowPos HWND_TOPMOST(-1) · 크기 그대로 0x1 · 활성 안 함 0x10 · 주인 창 순서 그대로 0x200 (창 대기 없음 - 위 머리 '따라다니기')
KeyQTipMoveTo(p) {
    DllCall("SetWindowPos", "Ptr", KeyQTip.gui.Hwnd, "Ptr", -1, "Int", p[1], "Int", p[2], "Int", 0, "Int", 0, "UInt", 0x211)
}

; ##########################################################
; ## [파트 0-2] 단축키 표 (0.10.0 - 사용자 2026-11-10 '모든 단축키를 바꿀 수 있게' · '원래 키는 다른 프로그램에 넘김' · '팝업 번호 키도 바꿈')
; ##########################################################
;  - 무엇: 단축키 이름을 이 표 한 곳에 모음 - 설정 창 '단축키' 탭에서 고친 값([옵션] '키_…' - HK_config.ini [Option])을 시작·[저장] 때 읽어 Hotkey()로 등록 (KeysApply)
;    · 기능 키 13개 (KeyActs): F1~F4 작업 · Shift+F1 · Shift+F2 · Shift+F4(재통화) · 창 등록 메뉴(Alt+Q) · 물결 메뉴(`) · HUD 끄기·켜기(F7) · 일시정지(F8) · 다시 불러오기(F12) · 비상 중지(Esc)
;    · 팝업 번호 키 12개 (P1~P12): 모든 팝업의 줄 1~12번 (기본 F1~F12) - 팝업 안 번호 이름은 그대로 "F1"~"F12"
;      (이력셋·증상 차례와 HK_config.ini 저장 형식 그대로 - 1번째 줄 = 1번 키 / 누른 키 -> 번호는 KeyPopSlot, 번호 -> 키는 KeyPopPhys)
;  - 키 글자(spec): AutoHotkey 단축키 이름 꼴 = 보조키 ^(Ctrl) !(Alt) +(Shift) 차례 + 바탕 키
;    (예: "F1" "+F1" "^!F5" "!q" "SC029"(물결 `) "Esc" "1" "Numpad1" "-" "=") - 누른 채 기억·두 번 막기는 바탕 키(KeyBase - 물리 키 하나)로 셈
;  - 기본값이면 0.9.0 고정 단축키와 이름·조건(#HotIf)·옵션(스레드 수·일시정지 예외)이 같게 등록 (KeysPlan - 시험 t10)
;    · 0.9.0 고정 라벨 중 남긴 것: 작업 중 F키 담기 *F1~*F12 · 누른 채 버림 $F5~$F11 · 팝업 $F5~$F11 (그 키들은 지금처럼 - 팝업 번호가 아니게 되면 흡수만)
;  - 원래 키 놓아주기 (사용자 2026-11-10): 작업을 옮긴 F키는 팝업 번호 키이면 팝업이 열렸을 때·선입력으로 담는 때·누른 채 자동 반복만 받고(0.9.0 F6과 같은 길)
;    평소에는 등록하지 않아 다른 프로그램으로 감 / 팝업 번호도 아니면 담는 때·팝업이 열린 때 흡수만 (개발 결정 - 작업 중 크롬 F1 도움말·F5 새로고침 막기)
;  - 개발 PC 확인 (2026-11-10, 스크래치 시험 - 키를 보내지 않고 등록·끄기만): Hotkey 옵션 'T2 S0 B0 P0 I0 On'·'S T1' 됨 / '~*F22'를 '*F22'로 끌 수 있음(~ 무시)
;    / 없는 단축키를 끄면 TargetError / HotIf 조건 함수는 인자 1개를 받아야 함(인자 없는 함수 = ValueError) / 고정 #HotIf 키에 Hotkey()로 전역 변형을 더할 수 있음
;    / 이름 $1 $- $= $Numpad1 $SC029 !q Esc ~*Esc 됨 / GetKeyState SC029·q·-·=·Numpad1·Esc 됨
;    · 짐작 (도움말 기준, 키를 눌러 본 시험 없음): 같은 키 변형이 여럿 맞으면 먼저 만든 것, 전역 변형은 맨 나중 / 비전역 변형이 다 안 맞으면 *키가 받음(0.9.0 F5~F11이 이 길)
class KeyTbl {
    static bind   := Map()   ; 기능 이름(J1·SF1·…·P1~P12) -> 키 글자 (지금 적용된 값)
    static slotOf := Map()   ; 키 글자 -> 팝업 번호 이름 "F1"~"F12"
    static jobOf  := Map()   ; 키 글자 -> 작업 J1~J4
    static def    := true    ; 모두 기본값인지 (안내 글 바꿔 끼우기 KeyText가 봄 - 참이면 글을 그대로 둠)
    static actOf  := Map()   ; 재점검 rk-1: 기능 키 글자 -> id (팝업 번호 키 빼고)
    static popOwn := Map()   ; 점검 key-1·2·3: 비상 중지·다시 불러오기·창 등록 키 -> 고정 팝업 라벨($F5~$F11)이 받지 않음 (KeyFixedPopup - 팝업이 떠 있어도 제 기능)
    static reg    := []      ; 등록한 단축키 [{ name, cond }] (다시 적용할 때 끔)
    static sig    := ""      ; 등록한 계획 글 (같으면 다시 등록하지 않음 - 등록에 실패하면 비움, 다음 [저장]에 다시 해 봄)
    static badOpt := ""      ; 점검 set-3: [옵션] 표가 틀려 기본값으로 돌린 까닭 (KeysFromOpt가 남기고 KeysApply가 로그 - 로그 끄기 뒤에 쓰려고, 점검 gap-2)
    static note   := ""      ; 점검 set-3: 화면 안내 (기본 키로 돌아감·등록 실패) - 시작 안내 꼬리·설정 창 [저장] 안내가 한 번 보이고 지움 (KeysNoteTake)
    static __New() => KeysSet(KeysDefaultBind())
}

; [기능 키 목록] id · 기본 키 · [옵션] 이름 · 설정 창 이름 · 종류 (차례 = 설정 창 줄 차례)
KeyActs() {
    static acts := [
        { id: "J1",     def: "F1",    opt: "키_F1작업",       name: "F1 작업 (콜대기)",    kind: "job" },
        { id: "J2",     def: "F2",    opt: "키_F2작업",       name: "F2 작업 (상담 입력)", kind: "job" },
        { id: "J3",     def: "F3",    opt: "키_F3작업",       name: "F3 작업 (발송)",      kind: "job" },
        { id: "J4",     def: "F4",    opt: "키_F4작업",       name: "F4 작업 (이력셋)",    kind: "job" },
        { id: "SF1",    def: "+F1",   opt: "키_ShiftF1",      name: "Shift+F1 (읽기만)",   kind: "shift" },
        { id: "SF2",    def: "+F2",   opt: "키_ShiftF2",      name: "Shift+F2 (여러 계약)", kind: "shift" },
        { id: "SF4",    def: "+F4",   opt: "키_ShiftF4",      name: "Shift+F4 (재통화)",   kind: "shift" },   ; 0.10.0 (사용자 2026-11-10 'Shift F4 재통화 이력셋')
        { id: "REG",    def: "!q",    opt: "키_창등록",       name: "창 등록 메뉴",        kind: "reg" },
        { id: "TILDE",  def: "SC029", opt: "키_물결",         name: "물결 메뉴",           kind: "tilde" },
        { id: "HUD",    def: "F7",    opt: "키_HUD",          name: "HUD 끄기·켜기",       kind: "hud" },
        { id: "PAUSE",  def: "F8",    opt: "키_일시정지",     name: "일시정지",            kind: "pause" },
        { id: "RELOAD", def: "F12",   opt: "키_다시불러오기", name: "다시 불러오기",       kind: "reload" },
        { id: "STOP",   def: "Esc",   opt: "키_비상중지",     name: "비상 중지·팝업 닫기", kind: "stop" } ]
    return acts
}

; [기능 하나] id -> KeyActs 줄 (팝업 번호 P1~P12면 { id, def, opt, name, kind: "pop" })
KeyAct(id) {
    if RegExMatch(id, "^P(\d+)$", &m)
        return { id: id, def: "F" m[1], opt: "키_팝업" m[1], name: "팝업 " m[1] "번", kind: "pop" }
    for a in KeyActs()
        if (a.id == id)
            return a
    return ""
}

; [모든 id] 기능 13개 + 팝업 번호 12개 (차례 고정)
KeyIds() {
    static ids := 0
    if !IsObject(ids) {
        ids := []
        for a in KeyActs()
            ids.Push(a.id)
        Loop 12
            ids.Push("P" A_Index)
    }
    return ids
}

; [기본 표] 새 Map (받는 쪽이 고쳐도 기본값이 바뀌지 않게)
KeysDefaultBind() {
    m := Map()
    for id in KeyIds()
        m[id] := KeyAct(id).def
    return m
}

; [표 적용] 지금 표·찾기 표(번호·작업)·기본값인지를 바꿈 (단축키 등록은 KeysApply)
KeysSet(bind) {
    KeyTbl.bind := bind, KeyTbl.slotOf := Map(), KeyTbl.jobOf := Map(), KeyTbl.popOwn := Map(), KeyTbl.actOf := Map()
    def := true
    for id in KeyIds() {
        a := KeyAct(id), s := bind[id]
        if (a.kind == "pop")
            KeyTbl.slotOf[s] := "F" SubStr(id, 2)
        else if (a.kind == "job")
            KeyTbl.jobOf[s] := id
        else if (a.kind == "stop" || a.kind == "reload" || a.kind == "reg")
            KeyTbl.popOwn[s] := id
        if (a.kind != "pop")
            KeyTbl.actOf[s] := id   ; (재점검 rk-1: 기능 키 글자 -> id - KeyQueueStar가 '그 보조키 조합이 다른 기능 키인지' 봄)
        if (s != a.def)
            def := false
    }
    KeyTbl.def := def
}

; [바탕 키] 단축키 이름·키 글자 -> 물리 키 하나 ('$+F1 up' -> 'F1' / '~*Esc' -> 'Esc' / '!q' -> 'q' / '$=' -> '=') - 누른 채 기억(KeyQ.held)·두 번 막기 이름
KeyBase(name) => RegExReplace(name, "i)^[~$*]*[\^!+#<>]*|\s+up$")
; [보조키가 있는지] 키 글자 앞 ^ ! +
KeyHasMod(spec) => RegExMatch(spec, "^[\^!+]") ? true : false
; [키 글자 나누기] -> { mod: "^!+" 차례 보조키 글자, key: 바탕 키 }
KeySpecParse(spec) {
    RegExMatch(spec, "^([\^!+]*)(.*)$", &m)
    return { mod: m[1], key: m[2] }   ; (바탕 키 이름은 key - 객체 글의 'base'는 AHK가 부모 객체로 봄: 'Invalid base' 실행 오류, /validate로는 안 잡힘 - 2026-11-10)
}

; [화면 이름] 키 글자 -> 'Ctrl+Alt+F5' · 'Alt+Q' · 'Shift+F1' · '`' · 'Num1' (기본 키 이름은 0.9.0 글과 같음: F1·Shift+F1·Alt+Q·Esc)
KeyLabel(spec) {
    p := KeySpecParse(spec), s := ""
    Loop Parse, p.mod
        s .= (A_LoopField == "^") ? "Ctrl+" : (A_LoopField == "!") ? "Alt+" : "Shift+"
    return s KeyBaseLabel(p.key)
}
KeyBaseLabel(b) {
    if (b == "q")
        return "Q"
    if (b == "SC029")
        return "``"
    if (SubStr(b, 1, 6) == "Numpad")
        return "Num" SubStr(b, 7)
    return b
}

; [보조키 목록] 설정 창 보조키 칸 [화면 글, 키 글자] (Win 키는 없음 - 보조키 떼기 ReleaseModifiers가 다루지 않음)
KeyModList() {
    static mods := [["없음", ""], ["Ctrl", "^"], ["Alt", "!"], ["Shift", "+"], ["Ctrl+Alt", "^!"], ["Ctrl+Shift", "^+"], ["Alt+Shift", "!+"]]
    return mods
}

; [고를 수 있는 바탕 키] 설정 창 키 칸 목록 (키 글자)
;  - 기능 키: F1~F12만 (사용자 2026-11-10 '글자 키 문제는 목록 구성으로 피함' - 글자·숫자 키는 보조키를 먼저 떼면 그 글자가 입력칸에 들어감)
;    + 그 기능의 기본 키(창 등록 Q · 물결 ` · 비상 중지 Esc - 되돌릴 수 있게)
;  - 팝업 번호 키: 보조키 없이 F1~F12 · 숫자 1~0 · - · = · 숫자판 1~0 (팝업이 열렸을 때·담는 때만 HK가 받음 - 평소에는 글자 그대로)
KeyChoices(id) {
    static fk := ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
    static pk := 0
    if RegExMatch(id, "^P\d+$") {
        if !IsObject(pk) {
            pk := fk.Clone()
            for b in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Numpad1", "Numpad2", "Numpad3", "Numpad4", "Numpad5", "Numpad6", "Numpad7", "Numpad8", "Numpad9", "Numpad0"]
                pk.Push(b)
        }
        return pk
    }
    arr := fk.Clone()
    switch id {
        case "REG":   arr.Push("q")
        case "TILDE": arr.Push("SC029")
        case "STOP":  arr.InsertAt(1, "Esc")
    }
    return arr
}

; [고를 수 있는 키인지] 그 기능의 목록에 있는 바탕 키 + 보조키 목록의 꼴 (팝업 번호는 보조키 없이)
KeySpecOk(id, spec) {
    p := KeySpecParse(String(spec))
    okMod := false
    for m in KeyModList()
        if (m[2] == p.mod)
            okMod := true
    if (!okMod || (RegExMatch(id, "^P\d+$") && p.mod != ""))
        return false
    for b in KeyChoices(id)
        if (b == p.key)
            return true
    return false
}

; [막는 키] 크롬·윈도우가 쓰는 조합·글자가 들어가는 키 -> 까닭 ("" = 됨)
;  - 점검 set-1·set-2·txt-9 (2026-11-10): 막는 목록은 KeyBlockedList 하나 (설정 창 단축키 탭 안내 KeyBlockedText도 이 목록으로 - 글과 검사가 어긋나지 않게)
;    / Alt+Shift+F4도 막음 (Windows는 Alt가 눌린 F4를 Shift와 상관없이 창 닫기로 봄 - 짐작, 눌러 보지 않음)
KeyBlockedList() {
    static bad := [["!F4", "창 닫기"], ["!+F4", "창 닫기"], ["^F4", "탭 닫기"], ["^F5", "새로고침"], ["+F5", "새로고침"], ["+F10", "오른쪽 메뉴"]
                 , ["^+q", "크롬 끝내기"], ["q", "글자가 입력됨"], ["+q", "글자가 입력됨"], ["+SC029", "물결 글자가 입력됨"]]
    return bad
}
KeyBlockedWhy(spec) {
    for b in KeyBlockedList()
        if (b[1] == spec)
            return KeyLabel(spec) " = " b[2]
    p := KeySpecParse(spec)
    if (p.key == "Esc" && p.mod != "")
        return "Esc는 보조키 없이"
    return ""
}
; [막는 키 글] 설정 창 단축키 탭 안내 'Alt+F4 · Alt+Shift+F4 · … · Shift+` · 보조키+Esc' (KeyBlockedList 차례 - 시험 t12)
KeyBlockedText() {
    s := ""
    for b in KeyBlockedList()
        s .= ((s != "") ? " · " : "") KeyLabel(b[1])
    return s " · 보조키+Esc"
}

; [설정 창 짧은 이름] 겹침·검사 글에 (예: 'F2 작업' · '팝업 3번')
KeyShortName(id) {
    static names := Map("J1", "F1 작업", "J2", "F2 작업", "J3", "F3 작업", "J4", "F4 작업", "SF1", "Shift+F1", "SF2", "Shift+F2", "SF4", "Shift+F4", "REG", "창 등록 메뉴"
                      , "TILDE", "물결 메뉴", "HUD", "HUD 끄기·켜기", "PAUSE", "일시정지", "RELOAD", "다시 불러오기", "STOP", "비상 중지")
    return names.Has(id) ? names[id] : RegExMatch(id, "^P(\d+)$", &m) ? "팝업 " m[1] "번" : id
}

; [표 검사] bind -> 틀린 것 [{ id, msg }] (빈 배열 = 됨 - 순수 함수, t10·t12)
;  - 고를 수 없는 키 / 막는 키 / 기능 키 13개끼리 같음 / 팝업 번호 키끼리 같음
;  - 팝업 번호 키 = Shift+F1·Shift+F2·Shift+F4·창 등록·물결·비상 중지 키 -> 막음 (사용자 2026-11-10: 팝업 번호와 비상 중지가 같으면 막음)
;    / 작업·HUD·일시정지·다시 불러오기 키와는 같아도 됨 (기본값이 F1~F4·F7·F8·F12 - 팝업이 열려 있으면 번호, 0.9.0 규칙)
KeyBindCheck(bind) {
    errs := []
    for id in KeyIds() {
        s := bind.Has(id) ? String(bind[id]) : ""
        if !KeySpecOk(id, s)
            errs.Push({ id: id, msg: KeyShortName(id) " - 고를 수 없는 키" })
        else if ((w := KeyBlockedWhy(s)) != "")
            errs.Push({ id: id, msg: KeyShortName(id) " - " w })
    }
    if (errs.Length)
        return errs
    seen := Map(), popSeen := Map()
    for a in KeyActs() {
        s := bind[a.id]
        if seen.Has(s)
            errs.Push({ id: a.id, msg: KeyShortName(a.id) " " KeyLabel(s) " - " KeyShortName(seen[s]) " 키와 같음" })
        else
            seen[s] := a.id
    }
    Loop 12 {
        id := "P" A_Index, s := bind[id]
        if popSeen.Has(s) {
            errs.Push({ id: id, msg: KeyShortName(id) " " KeyLabel(s) " - " KeyShortName(popSeen[s]) " 키와 같음" })
            continue
        }
        popSeen[s] := id
        if (seen.Has(s) && InStr("|SF1|SF2|SF4|REG|TILDE|STOP|", "|" seen[s] "|"))
            errs.Push({ id: id, msg: KeyShortName(id) " " KeyLabel(s) " - " KeyShortName(seen[s]) " 키와 같음" })
    }
    return errs
}

; [[옵션] 값 -> 표] 틀린 표(손으로 고친 HK_config.ini 등)면 모두 기본값 + 까닭을 KeyTbl.badOpt에 (로그 한 줄·화면 안내는 KeysApply가 - 점검 gap-2·set-3)
KeysFromOpt(data) {
    bind := Map()
    for id in KeyIds()
        bind[id] := String(OptionValue(data, KeyAct(id).opt))
    errs := KeyBindCheck(bind)
    if (errs.Length) {
        KeyTbl.badOpt := errs[1].msg
        return KeysDefaultBind()
    }
    return bind
}
; [모두 기본값인 표인지] (ApplyOptions 요약 줄이 KeysApply 전에 봄)
KeysIsDefault(bind) {
    for id in KeyIds()
        if (bind[id] != KeyAct(id).def)
            return false
    return true
}
; [화면 안내 꼬리] 기본 키로 돌아감·등록 실패가 있으면 ' · ⚠️ …' 한 번 (꺼내면 지움 - 시작 안내·설정 창 [저장] 안내가 붙임 / 점검 set-3)
KeysNoteTake() {
    n := KeyTbl.note, KeyTbl.note := ""
    return (n != "") ? " · ⚠️ " n " (설정 창 단축키 탭)" : ""
}

; [팝업 번호] 누른 키 글자 -> "F1"~"F12" ("" = 팝업 번호 키가 아님) / 번호 n(1~12) -> 키 글자 · 화면 이름
KeyPopSlot(spec) => KeyTbl.slotOf.Has(spec) ? KeyTbl.slotOf[spec] : ""
KeyPopPhys(n) => KeyTbl.bind.Has("P" n) ? KeyTbl.bind["P" n] : "F" n   ; (13번 이상 - 표에 없는 줄 - 은 F이름 그대로)
KeyPopLab(n) => KeyLabel(KeyPopPhys(n))
; [작업] 키 글자 -> J1~J4 ("" = 작업 키 아님)
KeyJobOf(spec) => KeyTbl.jobOf.Has(spec) ? KeyTbl.jobOf[spec] : ""
; [담을 키인지] 팝업 번호·작업 키 (다시 불러오기·비상 중지 키는 담지 않음 - 0.9.0 'F12·Esc는 담지 않음') - 작업 중 *F키·일시정지 키가 봄
KeyQueueRole(k) => ((KeyPopSlot(k) != "" || KeyJobOf(k) != "") && k != KeyTbl.bind["RELOAD"] && k != KeyTbl.bind["STOP"])

; [등록 계획] bind -> [{ name, cond, h, k, a, opt }] (순수 함수 - t10)
;  - name: Hotkey 이름 / cond: 조건("" 전역 · idleq 누른 채 버림 · popup 팝업 열림 · cap 담는 때 · heldq · pendup · hud · nosetwin) / h: 할 일 (KeyCb)
;  - 기본값이면 0.9.0 고정 라벨과 같음: $F1~$F4(T2)+뗌 · $+F1·$+F2(T2)+뗌 · $!q · $SC029(설정 창 앞 아님) · $F7(HUD 평소) · $F8(S T2)+뗌
;    · $F12(S)·팝업 $F12·팝업 $F12 뗌·$F12 뗌 · ~*Esc(S)·팝업 Esc (같은 키의 비전역 변형 차례도 0.9.0과 같음 - $F7 HUD 변형은 고정 변형 뒤)
;  - 팝업 번호 키: F5~F11은 고정 라벨이 받음 / F1~F4·F8·F12가 다른 기능(작업·일시정지·다시 불러오기)에 안 쓰이면 0.9.0 F6과 같은 꼴
;    (누른 채 버림·팝업 열림·뗌 2개 - 담는 때는 고정 *F키) / F키가 아닌 키(숫자 등)는 여기에 담는 때(cap)와 그 뗌을 더함
;  - 아무 역할 없는 F1~F4·F8·F12: 누른 채 버림·팝업 열림 흡수만 (개발 결정 - 팝업이 떠 있는 동안 크롬 F1 도움말 등 막기)
KeysPlan(bind) {
    plan := []
    Add(name, cond, h, k, a := "", opt := "T1 S0") => plan.Push({ name: name, cond: cond, h: h, k: k, a: a, opt: opt })
    owner := Map()   ; 그 기능 단축키가 늘 받는 키 (작업·일시정지·다시 불러오기 - 팝업 번호 처리를 그 단축키가 함)
    for a in KeyActs()   ; 점검 key-3: 비상 중지·창 등록·Shift+F1·Shift+F2·물결 키도 - 팝업이 떠 있을 때 아래 '팝업 열림 흡수'가 먼저 받아 그 기능이 막히지 않게
        if InStr("|job|pause|reload|stop|reg|shift|tilde|", "|" a.kind "|")   ;  (HUD 키만 남김 - HUD는 평소에만 받아 팝업이 떠 있으면 흡수가 필요)
            owner[bind[a.id]] := true
    ; 1) 팝업 번호 키 + 역할 없는 F1~F4·F8·F12 (기능 단축키보다 먼저 - 같은 키의 HUD 변형이 뒤에 오게, 0.9.0 F7처럼)
    for k in ["F1", "F2", "F3", "F4", "F8", "F12"] {
        if owner.Has(k)
            continue
        slot := KeyTbl_SlotIn(bind, k)
        Add("$" k, "idleq", "drop", k)
        Add("$" k, "popup", (slot != "") ? "pop" : "drop", k)
        if (slot != "") {
            Add("$" k " up", "heldq", "poprel", k)
            Add("$" k " up", "pendup", "poprel", k)
        }
    }
    Loop 12 {
        k := bind["P" A_Index]
        if (RegExMatch(k, "^F\d+$") || owner.Has(k))   ; F키는 위·고정 라벨
            continue
        Add("$" k, "idleq", "drop", k)
        Add("$" k, "popup", "pop", k)
        Add("$" k, "cap", "take", k)
        Add("$" k " up", "heldq", "poprel", k)
        Add("$" k " up", "pendup", "poprel", k)
        Add("$" k " up", "cap", "up", k)
    }
    ; 1-2) 재통화 팝업 (셋째 점검 sf-1, 2026-11-10): Shift+F4 키의 보조키(기본 Shift)를 쥔 채 누른 팝업 번호 키 = 그 줄 · 쥔 채 누른 비상 중지 키 = 팝업 닫기
    ;  - 까닭: Shift+F4는 Shift를 쥔 채 여는 첫 팝업이라, F4만 떼고 Shift를 쥔 채 번호를 누르기 쉬움. 그 누름은 보조키 없는 팝업 키($F5 등)에 걸리지 않아
    ;    Shift+F1·F2·F4 = 버림('팝업 열림')·Shift+F5 = 크롬 새로고침(입력 중이던 처리내용을 잃음)·Shift+F10 = 오른쪽 메뉴·Shift+Esc = 크롬 작업 관리자로 갔음
    ;  - 고른 방식 = '그 팝업에서만 보조키를 무시하고 줄로' (다른 방식 '보조키를 뗄 때까지 팝업을 늦게 띄움'은 쥔 채 누른 키를 고르지 못하고, 늦게 뜨는 동안 숫자 팝업 키는 글자로 들어감)
    ;  - 조건 recall = 재통화 팝업이 떠 있음 (PopupManager.Recall) 또는 이 변형으로 고른 키를 계속 누름 (KeyRecallHeld - 고른 뒤 자동 반복이 크롬으로 가지 않게)
    ;    · F4 이력셋 팝업·다른 팝업에서는 꺼짐 (0.9.0 그대로 - 보조키와 누른 키는 다른 프로그램으로) / 작업 중(담는 때)에는 꺼져 고정 '*F키'가 지금처럼 받음 (0.9.0 F5~F11과 같은 길)
    ;    · 그 조합이 다른 기능 키면(일시정지·다시 불러오기·비상 중지·창 등록·물결 - 팝업이 떠 있어도 그 기능이 받음) 넣지 않음
    ;      / Shift+F1·Shift+F2·Shift+F4(팝업이 떠 있으면 버림)·작업 키(팝업에서 할 일 없음)·HUD(팝업이 떠 있으면 꺼짐)는 이 변형이 먼저 받음 (조건 있는 변형이 전역 변형보다 먼저)
    ;    · 뗌: 누를 때 PopupFKey가 남긴 흡수 기록(pend)으로 흡수 (0.9.0 팝업 F10 뗌처럼 메뉴줄이 열리지 않게 - PopupFKey가 바탕 키로 봄)
    ;  - Shift+F4 키에 보조키가 없으면(예: F9) 넣지 않음 / 숫자판 키는 NumLock이 켜져 있으면 Shift와 함께 다른 키(NumpadEnd 등)로 와서 걸리지 않음 (짐작 - 고치지 않음)
    rm := KeySpecParse(bind["SF4"]).mod
    if (rm != "") {
        actK := Map()
        for a in KeyActs()
            actK[bind[a.id]] := a.kind
        Loop 12 {
            k := bind["P" A_Index], s := rm k
            if (actK.Has(s) && !InStr("|job|shift|hud|", "|" actK[s] "|"))
                continue
            Add("$" s, "recall", "recallpop", k)
            Add("$" s " up", "pendup", "poprel", k)
        }
        k := bind["STOP"], s := rm k
        if !actK.Has(s)
            Add("$" s, "recall", "stoppop", k)
    }
    ; 2) 기능 키 (0.9.0 고정 라벨 차례)
    for a in KeyActs() {
        k := bind[a.id]
        switch a.kind {
            case "job":
                Add("$" k, "", "job", k, a.id, "T2 S0")
                Add("$" k " up", "", "up", k)
            case "shift":
                Add("$" k, "", "shift", k, a.id, "T2 S0")
                Add("$" k " up", "", "up", k)
            case "reg":
                Add("$" k, "", "reg", k)   ; (0.9.0 '!q::' - 그때도 #UseHook true라 훅 단축키 -> Hotkey()는 $로 훅을 분명히)
            case "tilde":
                Add("$" k, "nosetwin", "tilde", k)
            case "hud":
                Add("$" k, "hud", "hud", k)
            case "pause":
                Add("$" k, "", "pause", k, , "T2 S")
                Add("$" k " up", "", "up", k)
            case "reload":
                Add("$" k, "", "reload", k, , "T1 S")
                Add("$" k, "popup", "reloadpop", k)
                Add("$" k " up", "popup", "up", k)
                Add("$" k " up", "", "reloadup", k)
            case "stop":
                if (k == "Esc") {   ; (0.9.0 '~*Esc' - 다른 프로그램에도 가고 보조키와 함께여도 / 팝업 'Esc'는 막음)
                    Add("~*Esc", "", "stop", k, , "T1 S")
                    Add("Esc", "popup", "stoppop", k)
                } else {            ; 바꾼 키는 늘 막음 (그 키를 HK 키로 고름)
                    Add("$" k, "", "stop", k, , "T1 S")
                    Add("$" k, "popup", "stoppop", k)
                    ; 점검 key-4: 작업 중 다른 보조키가 함께 눌린 순간(사람 손·스크립트가 보내는 ^c·^v 순간)은 고정 '*F키' 담기 묶음의 KeyQueueStar가 비상 중지로 보냄
                    ;  - 재점검 rk-1 (2026-11-10): 1차의 전역 '*키' 변형은 뺌 - 평소 Alt+F4·Ctrl+F4·Ctrl+F5·Shift+F10 등 보조키 조합을 막아 창·탭이 안 닫혔음
                    ;    (0.9.0 '~*Esc'처럼 평소 조합은 그대로 다른 프로그램으로 감 - 평소에는 비상 중지할 작업이 없음)
                }
        }
        ; 셋째 점검 rk3-2 (2026-11-10): 조건 있는 기능 키(HUD·물결)가 비상 중지 키와 바탕 키가 같은 보조키 조합이면(예: 비상 중지 F11 · HUD Shift+F11)
        ;  담는 때 그 조합을 흡수만 하는 변형 (훅이 누른 순간의 보조키로 가름)
        ;  - 그 기능 변형이 꺼지는 때(작업 중 HUD · 설정 창이 앞인 물결) 그 누름은 고정 '*F키'로 가는데, 긴 화면 읽기 뒤 늦게 도는 KeyQueueStar는
        ;    그사이 뗀 보조키를 못 봐 비상 중지로 보냈음 (재점검 rk-1의 보조키 확인은 스레드가 바로 돌 때만 맞음) / 흡수 = KeyQueueStar rk-1 갈래와 같음 ('q' - 남긴 키 그 조합)
        ;  - 전역 변형인 기능(작업·Shift+F키·일시정지·다시 불러오기·창 등록)은 늘 그 변형이 받아 필요 없음 / 기본값이면 이런 조합이 없음 (0.9.0 그대로)
        if (InStr("|hud|tilde|", "|" a.kind "|") && KeyHasMod(k) && KeyBase(k) == bind["STOP"])
            Add("$" k, "cap", "modq", k)
    }
    return plan
}
; [bind에서 키 -> 팝업 번호] (KeysPlan용 - KeyTbl에 넣기 전 표로)
KeyTbl_SlotIn(bind, k) {
    Loop 12
        if (bind["P" A_Index] == k)
            return "F" A_Index
    return ""
}

; [계획 글] 같은 계획이면 다시 등록하지 않음 / 시험 비교
KeysPlanSig(plan) {
    s := ""
    for e in plan
        s .= e.name "|" e.cond "|" e.h "|" e.a "|" e.opt "`n"
    return s
}

; [조건 함수] HotIf에 넘길 함수 (같은 이름 = 같은 함수 - 끌 때 같은 변형을 찾음 / 인자 1개 = 단축키 이름)
KeyCondFn(cond) {
    switch cond {
        case "idleq":    return KeyHeldQIdle
        case "popup":    return KeyCondPopup
        case "cap":      return KeyCondCap
        case "heldq":    return KeyHeldQ
        case "pendup":   return KeyCondPendUp
        case "hud":      return HudKeyIdle
        case "nosetwin": return KeyCondNoSetWin
        case "recall":   return KeyCondRecall
    }
    return ""
}
KeyCondPopup(hk) => PopupManager.IsOpen
KeyCondCap(hk) => KeyQueueCapturing()
KeyCondPendUp(hk) => PopupFKey("", true, false, hk)
KeyCondNoSetWin(hk) => !SettingsWinFront()   ; (0.9.0 '#HotIf !SettingsWinFront()' - 설정 창이 앞이면 물결 키가 글자로 들어감)
; [재통화 팝업 변형이 받을지] 셋째 점검 sf-1 - 재통화 팝업이 떠 있음 또는 이 변형으로 고른 키를 아직 누름 (KeysPlan 1-2) 머리 주석)
KeyCondRecall(hk) => ((PopupManager.IsOpen && PopupManager.Recall) || KeyRecallHeld(hk))
; [이 변형으로 고른 키를 계속 누르는지] 바탕 키가 'q'이고 그 기억을 남긴 키가 이 조합 ('$+F5' -> '+F5' - RecallPopKey가 남김)
KeyRecallHeld(hk) {
    b := KeyBase(hk)
    return (KeyQ.held.Has(b) && KeyQ.held[b] == "q" && KeyQ.by.Has(b) && KeyQ.by[b] == RegExReplace(hk, "i)^\$|\s+up$"))
}
; [재통화 팝업 - 보조키를 쥔 채 누른 번호 키] k = 팝업 번호 키 글자 (기본 "F5") / hk = 단축키 이름 ('$+F5')
;  - 보조키 없는 같은 키와 같은 길 (PopupFKey: 뗌 흡수 기록 + 선입력 KeyQueueTake / 아니면 팝업 줄 KeyDispatch -> HandleKey - 팝업이 뜰 때 누르고 있던 키 무시도 같음)
;  - 고른 뒤에도 누르고 있으면('q') 그 기억을 이 조합으로 남김 -> 작업이 끝난 뒤 자동 반복도 이 변형이 버림 (KeyRecallHeld - 예전: Shift+F5 자동 반복이 크롬 새로고침으로)
;  - 팝업이 닫혀 있으면(고른 뒤 자동 반복) 버림
RecallPopKey(k, hk) {
    if !(PopupManager.IsOpen && PopupManager.Recall)
        return
    b := KeyBase(k)
    PopupFKey(k)
    if (KeyQ.held.Has(b) && KeyQ.held[b] == "q")
        KeyQ.by[b] := RegExReplace(hk, "i)^\$")
}

; [할 일 함수] 계획 한 줄 -> Hotkey 콜백 (인자 = 단축키 이름)
KeyCb(e) {
    k := e.k
    switch e.h {
        case "job":       return (hk) => FKeyDown(k)
        case "up":        return (hk) => KeyQueueUp(hk)
        case "shift":     sk := "F" SubStr(e.a, 3)   ; (SF1 -> F1 · SF2 -> F2 · SF4 -> F4)
                          return (hk) => ShiftFKeyDown(sk, k)
        case "reg":       return (hk) => KeyHeldByOther(k) ? 0 : LockTargetChrome()   ; (재점검 rk-2: 다른 키가 남긴 'q' 자동 반복은 버림)
        case "tilde":     return (hk) => KeyHeldByOther(k) ? 0 : ShowTildeMenu()
        case "hud":       return (hk) => HudUserToggle(k)
        case "pause":     return (hk) => PauseKeyDown(k)
        case "reload":    return (hk) => ReloadKeyDown(k)
        case "reloadpop": return (hk) => ReloadPopupKeyDown(k)
        case "reloadup":  return (hk) => ReloadKeyUp(k)
        case "stop":      return (hk) => StopKeyDown(k)
        case "stoppop":   return (hk) => StopPopupKeyDown(k)
        case "pop":       return (hk) => PopupFKey(k)
        case "poprel":    return (hk) => PopupFKey("", false, true, hk)
        case "take":      return (hk) => KeyQueueTake(k)
        case "recallpop": return (hk) => RecallPopKey(k, hk)   ; (셋째 점검 sf-1 - 재통화 팝업에서 보조키를 쥔 채 누른 번호 키)
        case "modq":      return (hk) => KeyQueueHeld(KeyBase(k), "q", k)   ; (셋째 점검 rk3-2 - 담는 때 비상 중지 키와 바탕 키가 같은 HUD·물결 조합: 흡수만)
    }
    return (hk) => 0   ; drop (누른 채 버림·흡수)
}

; [단축키 등록] 표 -> 앞서 등록한 것을 끄고 새 계획대로 등록 (시작 때 [옵션] 읽기·설정 창 [저장] - ApplyOptions 끝, 로그 켜기·끄기 뒤 - 점검 gap-2)
;  - 계획이 같으면 표만 맞춤 (다시 등록하지 않음) / 등록 실패는 로그 한 줄씩
;  - 점검 set-3 (2026-11-10): [옵션] 표가 틀려 기본값으로 돌렸거나(KeyTbl.badOpt) 바꾼 표의 등록이 실패하면 화면 안내(KeyTbl.note -> 시작 안내 꼬리·[저장] 안내)
;    · 바꾼 표가 실패하면 기본 표로 다시 등록 (빠진 키가 남지 않게 - 비상 중지 키가 빠지면 멈출 수 없음) / 실패하면 계획 글을 비워 다음 [저장]에 다시 해 봄
KeysApply(bind) {
    if (KeyTbl.badOpt != "") {
        try Log("KEY  단축키 설정이 맞지 않아 기본값으로 - " KeyTbl.badOpt)   ;@실사용 빼기
        KeyTbl.note := "단축키 설정이 맞지 않아 기본 키로", KeyTbl.badOpt := ""
    }
    plan := KeysPlan(bind)
    sig := KeysPlanSig(plan)
    KeysSet(bind)
    if (sig == KeyTbl.sig)
        return
    for r in KeyTbl.reg {
        try {
            HotIf(KeyCondFn(r.cond))
            Hotkey(r.name, "Off")
        }
    }
    HotIf()
    KeyTbl.reg := [], bad := ""
    for e in plan {
        try {
            HotIf(KeyCondFn(e.cond))
            Hotkey(e.name, KeyCb(e), e.opt " B0 P0 I0 On")
            KeyTbl.reg.Push({ name: e.name, cond: e.cond })
        } catch Any as err {
            bad .= ((bad != "") ? " · " : "") e.name
            try Log("KEY  단축키 등록 실패 " e.name " - " err.Message)   ;@실사용 빼기
        }
    }
    HotIf()
    KeyTbl.sig := (bad == "") ? sig : ""
    if (bad == "") {
        if (!KeyTbl.def) {   ;@실사용 빼기
            try Log("KEY  단축키 적용 (바꾼 키: " KeysChangedText(bind) ")")   ;@실사용 빼기
        }   ;@실사용 빼기
        return
    }
    if (!KeyTbl.def) {   ; 바꾼 표가 실패 -> 기본 표로 다시 (기본 표도 실패하면 계획 글이 비어 있음)
        try Log("KEY  단축키 등록 실패 -> 기본 키로 돌림 (바꾸려던 키: " KeysChangedText(bind) ")")   ;@실사용 빼기 - 재점검 rk-5: '적용' 줄 대신 (로그만 보고 바꾼 키가 적용된 줄 알지 않게)
        KeysApply(KeysDefaultBind())
        KeyTbl.note := (KeyTbl.sig != "") ? "단축키 등록 실패 - 기본 키로" : "단축키 등록 실패"
        return
    }
    KeyTbl.note := "단축키 등록 실패"
}

; [바꾼 키 글] 로그용 'F2 작업 Ctrl+F2 · 팝업 1번 1' (기본값과 다른 것만 - 키 이름뿐, 고객 정보 없음)
KeysChangedText(bind) {
    s := ""
    for id in KeyIds()
        if (bind[id] != KeyAct(id).def)
            s .= ((s != "") ? " · " : "") KeyShortName(id) " " KeyLabel(bind[id])
    return (s != "") ? s : "없음"
}

; [안내 글 키 이름 바꿔 끼우기] 0.10.0 (사용자 2026-11-10: 할 일·일시정지·창 등록·물결 메뉴 안내와 팝업 키 글도 바뀐 키로) - 모두 기본값이면 글 그대로
;  - 대괄호 안([F1]·[F1 ~ F9]·[F1 / F2 / F3])·범위(F1~F11) F키 = 팝업 번호 키 / 대괄호 밖 F1~F4 = 작업 · F7 = HUD · F8 = 일시정지 · F12 = 다시 불러오기 (그 밖 F키 = 팝업 번호)
;  - Shift+F1·Shift+F2 / Alt+Q / Esc / '물결(~) 메뉴'·'물결 키 메뉴'·'물결 메뉴'·'물결(~)'·'물결' = 그 기능 키 (물결은 '<키> 메뉴')
;  - 바꾸지 않은 키의 글자는 그대로 / skipHead: 툴팁 머리 '[작업]'(앞 기호 뒤 첫 대괄호 - 작업 이름, 사용자 2026-11-10)은 건너뜀
;  - 고객 값이 든 글(팝업 줄 내용·이력셋 제목 등)에는 쓰지 않음 (팝업 줄은 머리 '[F1]'만 - PopupManager.Show)
;  - 점검 txt-5: 범위 'F1 ~ F9'·'F1~F11'은 한 덩어리로 (KeyTextRange - 이어진 키는 '처음~끝', 아닌 키는 '·'로: '1~9·0·-' · 'F1 ~ F8·9')
;  - 점검 txt-11: 바뀐 키 바로 뒤 조사(을/를·이/가·은/는·과/와·으로/로)를 새 키 끝 글자에 맞춤 (KeyJosa - 숫자는 한국어로 읽음 일·이·삼…)
;  - 한 글에 한 번만 (두 번 바꾸면 맞바꾼 키가 되돌아감 - Tip keyed·SettingsNote raw, 점검 txt-1)
KeyText(s, skipHead := false) {
    if (KeyTbl.def || s == "")
        return s
    pos := 1
    if (skipHead && RegExMatch(s, "^\S{1,3} \[[^\]\r\n]*\]", &h))
        pos := h.Len + 1
    out := SubStr(s, 1, pos - 1)
    pat := "(?<![A-Za-z0-9+])F(1[0-2]|[1-9])(\s*)~\s*F(1[0-2]|[1-9])(?![A-Za-z0-9])"   ; (1·2·3 = 범위)
         . "|(?<![A-Za-z0-9+])(Shift\+F(?:1[0-2]|[1-9])|Alt\+Q|Esc|F(?:1[0-2]|[1-9]))(?![A-Za-z0-9])|물결\(~\) 메뉴|물결 키 메뉴|물결 메뉴|물결\(~\)|물결"
    while (p := RegExMatch(s, pat, &m, pos)) {
        rep := (m[1] != "") ? KeyTextRange(Integer(m[1]), Integer(m[3]), m[2], m[0]) : KeyTextOne(s, m[0], p)   ; (m[1] = 범위)
        out .= SubStr(s, pos, p - pos) rep
        pos := p + m.Len
        ; 점검 txt-11 조사 / 재점검 rt-2: 대괄호 키 '[F1]로'·범위 'F1~F11로' 뒤 조사도 (닫는 ']' 다음 - 범위는 끝 키 이름으로)
        if (rep != m[0] && SubStr(m[0], 1, 2) != "물결" && RegExMatch(s, "\G(\]?)(으로|을|를|이|가|은|는|과|와|로)(?![가-힣])", &j, pos)) {
            out .= j[1] KeyJosa(rep, j[2])
            pos += j.Len
        }
    }
    return out SubStr(s, pos)
}
; [범위 글] 팝업 번호 a~b (sp = '~' 앞 빈칸 - 원래 글 꼴) / 모두 기본 키면 원래 글 그대로
;  - 이어진 키(F5->F6 · 3->4 · Num3->Num4 - 0·-·=는 앞과 잇지 않음) 3개 이상은 '처음~끝', 2개는 '·', 나머지는 하나씩 '·'
KeyTextRange(a, b, sp, tok) {
    if (b < a || b > 12)
        return tok
    same := true
    Loop (b - a + 1)
        if (KeyPopPhys(a + A_Index - 1) != "F" (a + A_Index - 1))
            same := false
    if (same)
        return tok
    s := "", i := a
    while (i <= b) {
        j := i
        while (j < b && KeyRunNext(KeyPopPhys(j), KeyPopPhys(j + 1)))
            j++
        part := (j - i >= 2) ? KeyPopLab(i) sp "~" sp KeyPopLab(j) : (j > i) ? KeyPopLab(i) "·" KeyPopLab(j) : KeyPopLab(i)
        s .= ((s != "") ? "·" : "") part
        i := j + 1
    }
    return s
}
; [이어진 키] k2가 k1 바로 다음 키인지 (같은 무리 F키·숫자·숫자판 + 번호 +1 / 0은 앞과 잇지 않음 - '1~0'으로 읽히지 않게)
KeyRunNext(k1, k2) {
    if (RegExMatch(k1, "^(F|Numpad)?(\d+)$", &a) && RegExMatch(k2, "^(F|Numpad)?(\d+)$", &b))
        return (a[1] == b[1] && b[2] != "0" && Integer(b[2]) == Integer(a[2]) + 1)
    return false
}
; [조사 맞추기] 점검 txt-11 - 키 이름 끝 글자를 한국어로 읽어 받침에 맞는 조사 (숫자 = 영·일·이·삼·사·오·육·칠·팔·구, 글자·기호 = 받침 없음으로 봄)
;  - 원래 글은 기본 키 이름에 맞춰 둔 조사 (바꾸지 않은 키는 건드리지 않음) / 예: 'F3를' -> F1이면 'F1을', 'F3가' -> F7이면 'F7이', 'F4로' -> Ctrl+F6이면 'Ctrl+F6으로'
KeyJosa(label, p) {
    c := SubStr(label, -1)
    bat := InStr("013678", c) ? true : false   ; 영·일·삼·육·칠·팔 = 받침
    rieul := InStr("178", c) ? true : false     ; 일·칠·팔 = ㄹ 받침 ('으로' 대신 '로')
    switch p {
        case "을", "를": return bat ? "을" : "를"
        case "이", "가": return bat ? "이" : "가"
        case "은", "는": return bat ? "은" : "는"
        case "과", "와": return bat ? "과" : "와"
        case "으로", "로": return (bat && !rieul) ? "으로" : "로"
    }
    return p
}
; [낱말 하나] tok = 찾은 글 / p = 자리 (대괄호 안·범위인지 보려고)
KeyTextOne(s, tok, p) {
    Lab(id, keep) => (KeyTbl.bind[id] == KeyAct(id).def) ? keep : KeyLabel(KeyTbl.bind[id])
    if (SubStr(tok, 1, 2) == "물결")
        return (KeyTbl.bind["TILDE"] == "SC029") ? tok : KeyLabel(KeyTbl.bind["TILDE"]) " 메뉴"
    if (tok == "Alt+Q")
        return Lab("REG", tok)
    if (tok == "Esc")
        return Lab("STOP", tok)
    if RegExMatch(tok, "^Shift\+F([124])$", &m)   ; (0.10.0: Shift+F4 재통화)
        return Lab("SF" m[1], tok)
    if !RegExMatch(tok, "^F(\d+)$", &m)
        return tok
    n := Integer(m[1])
    before := SubStr(s, 1, p - 1), after := SubStr(s, p + StrLen(tok))
    inBr := (InStr(before, "[", , -1) > InStr(before, "]", , -1))
    isRange := RegExMatch(after, "^\s*~") || RegExMatch(before, "~\s*$")
    if (!inBr && !isRange) {
        if (n <= 4)
            return Lab("J" n, tok)
        if (n == 7)
            return Lab("HUD", tok)
        if (n == 8)
            return Lab("PAUSE", tok)
        if (n == 12)
            return Lab("RELOAD", tok)
    }
    return Lab("P" n, tok)
}

; ##########################################################
; ## [파트 0-3] 무게 측정 (0.12.0 - 전체판만 / 사용자 2026-11-10 "지금 스크립트가 무거워진 것 같아. 크롬도 간헐적으로 멈추고" -> "측정판부터 시작하자" · "메모리 누수는 없는지도 확인해 봐야 할 것 같아")
; ##########################################################
;  - 동작은 바꾸지 않음: 로그 'PERF' 줄만 늘어남 (간격·판정·화면 그대로) / 이 파트 전체가 실사용판 빼기 구역 + 부르는 줄도 실사용판에서 뺌
;  - [옵션] 로그 = 끄기: 아무것도 쓰지 않고 세지 않음 (감싼 화면 읽기는 켜짐 확인 한 번 뒤 원래 메서드를 그대로 부름 · 감시 틱은 재기 틀을 만들지 않음 · 1초 타이머는 확인만)
;  - 재는 것 (줄 보는 법·글자 그대로는 버전기록.md 0.12.0):
;    ① 화면 읽기 - UIAHelper 입구별 횟수·걸린 시간(합·평균·최대)·받은 요소 수(평균·최대)·읽기 실패 수 / 작업 중(IsMacroRunning)과 작업 밖을 나눔
;       · 입구 12곳: Scan(이름표 그대로 - '통화확인'·'추천적용' 등) / GetFocused '커서확인' / GetValue '값읽기' / GetSelectedState·GetIsSelected·GetToggleState·
;         GetExpandState·GetEnabled·InnerCheckState '상태읽기' / InSubList·Parent '부모' / ClickElement '누름'
;       · 못 셈: 요소 하나씩 읽는 이름·종류·영역(el.Name·el.Rect 등 - 대부분 스캔 캐시 값이라 크롬에 묻지 않고, 스캔마다 수천 번이라 재면 무거움)
;         / 스크롤 요청(ScrollAncestorsTop의 스크롤 패턴 - 그 안 Parent는 '부모'로 셈) / Focused를 바로 부르는 곳(오류 파일 요소 정보뿐) / 창 제목·창 목록(크롬 화면 읽기가 아님)
;       · 라이브러리 구역은 고치지 않음: 시작 때 PerfWrapUIA가 UIAHelper의 그 메서드 자리를 재는 함수(PerfRead)로 바꿔 끼움
;         (구역 안 'this.Scan(…)' 부르기도 바뀐 자리로 감 - 개발 PC 시험 t14 / &변수 인자도 그대로 넘어감)
;       · 입구 안에서 부른 다른 입구(GetFocused 안 GetValue 등 - 스캔이 아닌 입구끼리)는 바깥 입구 몫으로만 셈
;         / Scan은 다른 입구를 부르지 않으므로, 스캔이 열린 채 다른 읽기가 오면 다른 스레드(단축키 작업·다른 타이머)가 끼어든 것
;           -> 끼어든 읽기·틱은 따로 세고, 그 스레드가 걸린 시간은 끼어들린 틀의 걸린 시간에서 뺌 (PerfSubBelow - 점검 pf-1: 느린 읽기가 최대·합에 그대로 남게)
;           / 틀이 열린 사이 작업이 시작됐을 때만(그 작업의 쉬는 시간까지 섞임) 그 몫을 '끼어듦'으로 시간을 안 셈
;       · 스캔 꼬리 '단추확인 n'·'다시셈 n'·'웹문서 n'·'깨우기 n': 받은 요소가 5개 밑이라 엔진이 단추 확인(FindFirst)을 한 수 / 그중 단추가 없어 지금 조건으로 다시 센 수
;         (좁힌 조건 - 0.11.0과 같은 판정) / 렌더 창이 비어 웹 문서로 읽은 수 / 빈 화면이라 깨우기만 한 수 (UIAHelper.lastWay - 점검 nr-2)
;         (0.12.0 좁힌 조건은 받는 요소가 적어 이 길이 늘 수 있음 - 단추가 없는 화면이면 오히려 무거워질 수 있어 셈, 메인 조사 검증 지적)
;    ② 감시 틱 - 콜대기(WatchSoftphoneCall)·재확인(StalePhoneRecheckTick)·추천대기(WatchRecommendModal)·창등록(RegGuideTick)·측정(이 파트 1초 타이머)
;       · 1분 틱 수·한 번 걸린 시간 평균·최대(읽기 포함)·밀림(앞 틱 시작부터 정한 간격 x 1.5보다 늦게 시작 - 감시를 다시 켠 첫 틱은 안 셈, PerfTickRun)
;       · 함수 첫 줄 'perfT := PerfTick(이름, 간격)' - 함수가 끝나며 perfT가 사라질 때(어느 return이든) 끝 시각을 잼 (PerfTickEnd.__Delete - 개발 PC 시험 t14)
;       · 틱 도중 작업이 시작됐으면(MacroStartTick 바뀜 - 감시가 고객정보 기록 작업을 시작한 틱 등) 그 틱 시간은 끼어듦으로 셈
;    ③ 크롬 응답 - 1초마다, 작업 밖일 때만 등록된 상담·소프트폰·CSMS 창에 WM_NULL을 SendMessageTimeout(SMTO_ABORTIFHUNG, 한도 100ms)으로 물음
;       · 늦음(50ms 이상)·응답 없음(한도 넘김·Windows가 '응답 없음'으로 본 창)일 때만 한 줄 (1분에 'HK 늦음'과 합쳐 10줄까지 - 넘으면 요약 줄의 수만)
;       · 같은 크롬 프로세스의 창들은 같은 UI 스레드가 받음 -> 창 스레드(GetWindowThreadProcessId)가 같으면 한 번만 물음
;         (사용자 데이터 폴더를 달리해 따로 띄운 크롬이면 따로 - 같은 폴더의 다른 프로필은 같은 프로세스, 점검 pf-4)
;       · 간격·한도 까닭: 바로 답하는 크롬은 1ms도 안 걸려 1초마다여도 HK 부담이 거의 0 / 바쁜 크롬에 막히면 HK는 묶음마다 최대 100ms
;         (보통 크롬 프로세스 하나 = 묶음 하나라 1초에 최대 100ms - 묶음이 셋이면 최대 300ms, 점검 pf-4)
;         / Windows가 '응답 없음'으로 본 창(5초 넘게 메시지를 안 받음)은 ABORTIFHUNG로 바로 돌아옴 / 작업 중에는 묻지 않음 (작업 시간에 끼어들지 않게 - 작업의 화면 읽기 시간이 대신 보여 줌)
;       · 렌더 창(Chrome_RenderWidgetHostHWND)도 같은 크롬 본 프로세스 UI 스레드 것이라 최상위 창에 물음 (탭 화면 프로세스의 멈춤은 이 물음으로 보이지 않음 - 짐작, 화면 읽기 시간으로 봄)
;    ④ HK 늦음 - 이 1초 타이머가 2.5초 넘게 늦게 돌면 한 줄 (그 사이 HK가 한 가지 일에 묶임 - 보통 답이 늦은 크롬 화면 읽기 / 1분 넘으면 절전·잠금일 수 있음)
;    ⑤ 메모리 - HK 개인 바이트·작업 집합(K32GetProcessMemoryInfo)·핸들 수(GetProcessHandleCount)·GDI·USER 개체 수(GetGuiResources) - 시작 값과의 차이
;       + 상담 창 크롬 프로세스(창 주인 = 크롬 본 프로세스 - 화면 읽기 답을 만드는 곳) 개인 바이트·작업 집합 (처음 잰 값과의 차이 - 크롬을 다시 켜 pid가 바뀌면 처음부터)
;       · 탭 화면 프로세스(세일즈포스 페이지)는 창이 없어 찾으려면 모든 크롬 프로세스를 훑어야 하고, 샌드박스라 열리지 않을 수 있어 뺌 (짐작)
;  - 줄: 1분마다 그 1분에 읽기·감시가 있었을 때만 'PERF 1분 읽기 | …'·'PERF 1분 감시 | …' + 'PERF 메모리 | …' / 메모리 줄은 쉬는 동안에도 5분마다 한 번
;    / 끝낼 때·F12(새로고침)·비상 중지 새로고침 때 남은 몫 'PERF 끝(…) n초 …' (OnExit) / 숫자·이름표만 (고객 정보·창 제목·화면 글자 없음)
;    / 7자리 넘는 수는 쓰지 않음 (Log가 7자리 이상 숫자를 고객 번호로 보고 가림 - 1분 넘는 늦음은 초로)
;  - 측정 자체 무게 (개발 PC 시험 t14): 감싼 읽기 한 번에 몇 µs · 1초 타이머 한 번 0.1ms 안팎 (요약 줄 '측정' 틱이 업무 PC 값을 보여 줌)
; ==========================================================
;@실사용 빼기 시작 - 실사용판: 무게 측정 파트 전체 (부르는 줄 - 시작 PerfStart·감시 함수 첫 줄 PerfTick·감시 시작 PerfTickRun - 도 실사용판에서 뺌)
class Perf {
    static pWin       := 0          ; 지금 몫 (PerfWinNew - 1분마다·끝낼 때 새로)
    static pStack     := []         ; 열린 재기 틀 { k: "r"(읽기)·"t"(틱), kind, taint } - 끼어듦 가리기 (PerfRead 머리)
    static pLastTick  := Map()      ; 감시 이름 -> 지난 틱 시작 (PerfNow ms) - 밀림 / PerfTickRun이 지움
    static pMem0      := 0          ; 시작 때 HK 메모리 (PerfMemRead)
    static pChrome0   := 0          ; 처음 잰 크롬 메모리 { pid, priv } (pid가 바뀌면 다시)
    static pMemTick   := 0          ; 마지막 메모리 줄 시각 (A_TickCount)
    static pTimerTick := 0          ; 1초 타이머가 지난번 돈 시각 (A_TickCount - HK 늦음)
    static pEvents    := 0          ; 이번 몫에 남긴 '크롬'·'HK 늦음' 줄 수 (10줄까지)
    static pOff       := false      ; [옵션] 로그 끄기로 쉬는 중
    static pStarted   := false
}

; [시작] 실행 파일 시작 코드 끝에서 한 번 (F12 새로고침은 새 프로세스라 다시 처음부터)
PerfStart() {
    global LogEnabled
    if (Perf.pStarted)
        return
    Perf.pStarted := true
    Perf.pWin := PerfWinNew()
    Perf.pMem0 := PerfMemRead()
    Perf.pTimerTick := A_TickCount
    Perf.pOff := !LogEnabled
    n := PerfWrapUIA()
    SetTimer(PerfTimerTick, 1000)
    OnExit(PerfOnExit)
    PerfLog("PERF 측정 시작 (화면 읽기 입구 " n "곳 · 1분 요약 · 크롬 응답 1초마다 한도 100ms · 메모리 5분마다)")
    PerfMemLog(" 시작")
}

; [PERF 줄 쓰기] 0.12.0 점검 g-2: 실행 로그 파일에만 씀 - 작업 중이어도 그 작업의 로그 모음(RunLog)에 넣지 않음
;  (넣으면 멈춘 작업의 오류 파일 '이번 작업 로그'에 작업 전 감시까지 합친 1분 요약·메모리 줄이 섞임) / 글 꼴·가림·로그 끄기·작업 밖이면 닫기는 Log와 같음
PerfLog(msg) {
    global LogEnabled, IsMacroRunning
    if (!LogEnabled)
        return
    LogToFile(FormatTime(, "HH:mm:ss") "." Format("{:03}", A_MSec) "  " MaskDigits(msg))
    if (!IsMacroRunning)
        LogRelease()
}

; [화면 읽기 입구 감싸기] UIAHelper 메서드 자리를 PerfRead로 바꿔 끼움 -> 바꾼 수 (없는 이름은 건너뜀)
PerfWrapUIA() {
    static kinds := [["Scan", "scan"], ["GetFocused", "커서확인"], ["GetValue", "값읽기"]
        , ["GetSelectedState", "상태읽기"], ["GetIsSelected", "상태읽기"], ["GetToggleState", "상태읽기"], ["GetExpandState", "상태읽기"]
        , ["GetEnabled", "상태읽기"], ["InnerCheckState", "상태읽기"], ["InSubList", "부모"], ["Parent", "부모"], ["ClickElement", "누름"]]
    n := 0
    for p in kinds {
        if !UIAHelper.HasOwnProp(p[1])
            continue
        d := UIAHelper.GetOwnPropDesc(p[1])
        if !d.HasProp("Call")
            continue
        UIAHelper.DefineProp(p[1], { Call: PerfRead.Bind(d.Call, p[2]) })
        n += 1
    }
    return n
}

; [화면 읽기 재기] orig: 원래 메서드 / kind: "scan"(이름표는 셋째 인자) 또는 이름표 / me: UIAHelper / args: 원래 인자 그대로 (&변수도)
;  - 결과·오류는 원래 그대로 돌려줌 (재는 줄의 오류는 try로 삼킴 - 동작에 닿지 않게)
;  - [끼어든 시간 빼기] 0.12.0 점검 pf-1 (2026-11-10): 열린 틀 위에서 다른 스레드(감시·측정 타이머 틱, 스캔 도중의 다른 읽기)가 돌면
;    그 스레드가 걸린 시간을 열린 틀마다 '뺄 시간'(sub)에 더하고, 틀이 끝날 때 걸린 시간에서 뺌 -> 느린 읽기가 평균·최대·합에 그대로 남음
;    (예전: 열린 틀을 통째로 '끼어듦'으로 빼서, 1초 측정 타이머가 거의 늘 끼는 0.5~2.5초 읽기가 최대·합에서 사라졌음)
;    · 그래도 틀이 열린 사이 작업이 시작됐으면(MacroStartTick 바뀜 - 단축키 작업이 끼어듦, 그 작업의 쉬는 시간까지 섞임) 그 몫만 '끼어듦'으로 시간을 안 셈
PerfRead(orig, kind, me, args*) {
    global LogEnabled, IsMacroRunning, MacroStartTick
    if (!LogEnabled || !IsObject(Perf.pWin))
        return orig(me, args*)
    st := Perf.pStack
    intr := false
    if (st.Length) {
        top := st[st.Length]
        if (top.k == "r") {
            if (top.kind != "scan" && kind != "scan")       ; 스캔이 아닌 입구 안에서 부른 입구 = 바깥 몫 (따로 세지 않음)
                return orig(me, args*)
            intr := true                                    ; 스캔이 열린 채 다른 읽기 = 다른 스레드가 끼어듦 (Scan은 다른 입구를 부르지 않음) -> 끝나면 아래 틀에서 뺌
        }
    }
    inRun := IsMacroRunning
    fr := { k: "r", kind: kind, sub: 0, intr: intr, below: st.Length, mt: MacroStartTick }
    st.Push(fr)
    t0 := PerfNow()
    try {
        r := orig(me, args*)
    } finally {
        try {
            self := PerfNow() - t0 - fr.sub
            PerfPop(fr)
            if (fr.intr)
                PerfSubBelow(fr.below, self)
            n := -1, way := 0
            if (kind == "scan" && IsSet(r) && IsObject(r) && r.HasOwnProp("n"))
                n := r.n, way := UIAHelper.HasOwnProp("lastWay") ? UIAHelper.lastWay : 0   ; (way: 0.12.0 엔진이 간 길 - UIAHelper.lastWay 머리)
            lab := (kind == "scan") ? ((args.Length >= 3 && args[3] != "") ? args[3] : "기타") : kind
            PerfAddRead(Perf.pWin, inRun, lab, self, (n >= 0) ? n : -1, (kind == "scan" && n < 0), MacroStartTick != fr.mt, way)
        }
    }
    return r
}

; 열린 틀 빼기 (그 틀 위에 끝나지 못하고 남은 틀이 있으면 함께 - 보통은 맨 위)
PerfPop(fr) {
    st := Perf.pStack
    i := st.Length
    while (i >= 1) {
        if (st[i] == fr) {
            st.RemoveAt(i, st.Length - i + 1)
            return
        }
        i -= 1
    }
}
; 끼어든 스레드가 걸린 시간(ms)을 그 스레드가 시작할 때 열려 있던 아래 틀 n개에 '뺄 시간'으로 더함 (pf-1)
;  - 끼어든 틀 자신도 그 안에 또 끼어든 몫을 이미 뺀 '제 시간'만 넘김 (겹쳐 빼지 않게 - 더 위 틀은 끝날 때 이미 이 아래 틀에 더했음)
PerfSubBelow(n, ms) {
    st := Perf.pStack
    Loop Min(n, st.Length)
        st[A_Index].sub += ms
}

; [감시 틱 재기] 감시 함수 첫 줄 'perfT := PerfTick(이름, 간격)' - 로그 끄기면 "" (틀 없음)
PerfTick(name, period) {
    global LogEnabled
    return (LogEnabled && IsObject(Perf.pWin)) ? PerfTickEnd(name, period) : ""
}
; [감시를 (다시) 켤 때] 앞 틱과의 사이를 밀림으로 세지 않게 (감시 시작 함수가 부름)
PerfTickRun(name) {
    try Perf.pLastTick.Delete(name)
}
; 틱 한 번의 틀 - 감시 함수가 끝나며 지역 변수가 사라질 때 __Delete가 끝 시각을 잼 (스택에는 따로 만든 틀 fr만 둠 - 이 객체를 쥐면 사라지지 않음)
;  - 다른 틀이 열린 채 시작한 틱(= 그 일에 끼어든 타이머 - 측정 틱·작업 중 바로 돌아가는 감시 틱 포함)은 끝날 때 제 시간을 아래 틀에서 뺌 (pf-1 - 흐리지 않음)
;  - 틱 도중 작업이 시작됐으면(MacroStartTick 바뀜 - 감시가 고객정보 기록 작업을 시작한 틱 등) 그 틱 시간은 '끼어듦'으로 안 셈 (작업 시간이 섞임)
class PerfTickEnd {
    __New(name, period) {
        global MacroStartTick
        st := Perf.pStack
        now := PerfNow()
        this.tName := name, this.tPeriod := period, this.tRun := MacroStartTick
        this.tGap := Perf.pLastTick.Has(name) ? now - Perf.pLastTick[name] : -1
        Perf.pLastTick[name] := now
        this.fr := { k: "t", kind: name, sub: 0, intr: st.Length > 0, below: st.Length }
        st.Push(this.fr)
        this.t0 := now
    }
    __Delete() {
        global MacroStartTick
        try {
            self := PerfNow() - this.t0 - this.fr.sub
            PerfPop(this.fr)
            if (this.fr.intr)
                PerfSubBelow(this.fr.below, self)
            PerfAddTick(Perf.pWin, this.tName, this.tPeriod, this.tGap, self, MacroStartTick != this.tRun)
        }
    }
}

; [1초 타이머] HK 늦음 · 크롬 응답(작업 밖) · 1분 요약 · 5분 메모리
PerfTimerTick() {
    global LogEnabled, IsMacroRunning
    if (!LogEnabled) {                                      ; [옵션] 로그 = 끄기: 쉼 (몫·밀림 기억을 한 번 비우고 확인만)
        if (!Perf.pOff)
            Perf.pOff := true, Perf.pWin := PerfWinNew(), Perf.pLastTick := Map(), Perf.pStack := []
        Perf.pTimerTick := A_TickCount
        return
    }
    if (Perf.pOff)                                          ; 다시 켜짐 -> 새 몫부터
        Perf.pOff := false, Perf.pWin := PerfWinNew(), Perf.pEvents := 0, Perf.pMemTick := A_TickCount, Perf.pTimerTick := A_TickCount
    perfT := PerfTick("측정", 1000)
    now := A_TickCount
    gap := now - Perf.pTimerTick, Perf.pTimerTick := now
    if (gap > 2500) {
        h := Perf.pWin.hk
        h.n += 1
        if (gap > h.max)
            h.max := gap
        if (Perf.pEvents < 10)
            Perf.pEvents += 1, PerfLog("PERF HK 늦음 " PerfGapText(gap) " (1초 측정 타이머가 늦게 돎 - 그동안 HK가 한 가지 일에 묶임) | " PerfWho())
    }
    if (!IsMacroRunning)
        PerfProbe()
    if (now - Perf.pWin.t0 >= 60000)
        PerfFlush()
    else if (now - Perf.pMemTick >= 300000)
        PerfMemLog()
}

; [크롬 응답 묻기] 작업 밖에서만 (PerfTimerTick) - 창 스레드가 같은 창은 한 번 / 늦음·응답 없음만 한 줄
PerfProbe() {
    global TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    for g in PerfProbeGroups([["상담", TargetChromeHwnd], ["소프트폰", SoftphoneChromeHwnd], ["CSMS", CsmsChromeHwnd]], PerfWinThread) {
        res := 0
        t0 := PerfNow()
        ok := DllCall("SendMessageTimeoutW", "Ptr", g.hwnd, "UInt", 0, "Ptr", 0, "Ptr", 0, "UInt", 0x0002, "UInt", 100, "Ptr*", &res, "Ptr")   ; WM_NULL · SMTO_ABORTIFHUNG · 100ms
        ms := PerfNow() - t0
        if (!ok && A_LastError == 1400)                     ; 그 사이 창이 닫힘 (ERROR_INVALID_WINDOW_HANDLE) - 세지 않음
            continue
        what := PerfProbeAdd(Perf.pWin, ok ? ms : -1, !ok && DllCall("IsHungAppWindow", "Ptr", g.hwnd))
        if (what != "" && Perf.pEvents < 10)
            Perf.pEvents += 1, PerfLog("PERF 크롬 " what " (" g.kinds ") | " PerfWho())
    }
}
PerfWinThread(h) => DllCall("IsWindow", "Ptr", h) ? DllCall("GetWindowThreadProcessId", "Ptr", h, "Ptr", 0, "UInt") : 0

; [요약 내보내기] 지금 몫을 줄로 쓰고 새 몫 / endWord: 끝낼 때 '끝(새로고침)' 꼴 ("" = 1분 요약)
PerfFlush(endWord := "") {
    w := Perf.pWin
    Perf.pWin := PerfWinNew(), Perf.pEvents := 0
    sec := Round((A_TickCount - w.t0) / 1000)
    title := (endWord != "") ? endWord " " sec "초" : (sec >= 58 && sec <= 62) ? "1분" : sec "초"
    outLines := PerfLines(w, title)
    if (!outLines.Length && endWord != "")
        outLines.Push("PERF " title " | 읽기·감시 없음")
    for oneLine in outLines
        PerfLog(oneLine)
    if (outLines.Length || A_TickCount - Perf.pMemTick >= 300000)
        PerfMemLog((endWord != "") ? " 끝" : "")
}

; [끝낼 때] OnExit - 남은 몫 (값을 돌려주지 않음 = 끝내기를 막지 않음)
PerfOnExit(reason, code) {
    global LogEnabled
    if (!LogEnabled || !Perf.pStarted || !IsObject(Perf.pWin))
        return
    try PerfFlush(PerfExitWord(reason))
}
PerfExitWord(r) {   ; OnExit 까닭 -> 줄 머리 낱말 (순수 함수 - t14)
    static words := Map("Reload", "끝(새로고침)", "Single", "끝(다시 실행)", "Exit", "끝(끝냄)", "Menu", "끝(트레이 메뉴)", "Logoff", "끝(로그오프·끄기)", "Shutdown", "끝(로그오프·끄기)", "Error", "끝(오류)")
    return words.Has(r) ? words[r] : "끝(닫힘)"
}

; [메모리 줄 쓰기] head: "" / " 시작" / " 끝"
PerfMemLog(head := "") {
    global TargetChromeHwnd
    cur := PerfMemRead()
    cm := PerfChromeMem(TargetChromeHwnd)
    if (IsObject(cm) && !cm.HasOwnProp("fail") && !(IsObject(Perf.pChrome0) && Perf.pChrome0.pid == cm.pid))
        Perf.pChrome0 := { pid: cm.pid, priv: cm.priv }
    Perf.pMemTick := A_TickCount
    PerfLog(PerfMemLine(head, cur, (head == " 시작") ? 0 : Perf.pMem0, cm, Perf.pChrome0))
}
; 프로세스 메모리 { priv, ws, handles, gdi, user } (h = -1: HK 자신 - 핸들·GDI·USER도 / 다른 프로세스는 메모리만) 또는 0
;  - PROCESS_MEMORY_COUNTERS_EX: cb·PageFaultCount(4+4) 뒤 SIZE_T 9개 - WorkingSetSize = 둘째, PrivateUsage = 아홉째
PerfMemRead(h := -1) {
    pmc := Buffer(8 + 9 * A_PtrSize, 0)
    NumPut("UInt", pmc.Size, pmc, 0)
    if !DllCall("K32GetProcessMemoryInfo", "Ptr", h, "Ptr", pmc, "UInt", pmc.Size)
        return 0
    m := { ws: NumGet(pmc, 8 + A_PtrSize, "UPtr"), priv: NumGet(pmc, 8 + 8 * A_PtrSize, "UPtr"), handles: -1, gdi: -1, user: -1 }
    if (h == -1) {
        hc := 0
        if DllCall("GetProcessHandleCount", "Ptr", h, "UInt*", &hc)
            m.handles := hc
        m.gdi := DllCall("GetGuiResources", "Ptr", h, "UInt", 0, "UInt")
        m.user := DllCall("GetGuiResources", "Ptr", h, "UInt", 1, "UInt")
    }
    return m
}
; 창 주인 프로세스 메모리 { pid, priv, ws } / 열지 못함 { pid, fail } / 창 없음 0 (읽기 권한만 - 아래, 바로 닫음)
;  - 0.12.0 점검 pf-2: 읽기 권한 QUERY_LIMITED(0x1000)만으로 먼저 열어 읽음 (Windows 8 뒤로는 이것만으로 메모리 값이 나옴 - 개발 PC 시험, 값은 0x1010과 같음)
;    -> 열기·읽기가 안 될 때만 문서대로 VM_READ를 더해(0x1010) 한 번 더 (보안 프로그램이 브라우저를 VM_READ로 여는 것을 싫어할 수 있어 뒤로 미룸 - 짐작)
PerfChromeMem(hwnd) {
    if !(hwnd && DllCall("IsWindow", "Ptr", hwnd))
        return 0
    pid := 0
    DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "UInt*", &pid)
    if (!pid)
        return 0
    for acc in [0x1000, 0x1010] {
        if !(hp := DllCall("OpenProcess", "UInt", acc, "Int", 0, "UInt", pid, "Ptr"))
            continue
        m := PerfMemRead(hp)
        DllCall("CloseHandle", "Ptr", hp)
        if IsObject(m) {
            m.pid := pid
            return m
        }
    }
    return { pid: pid, fail: true }
}

; [지금 누가 도는지] 작업 이름·단계(고정 낱말)·돌던 감시·팝업 (PERF 늦음 줄 꼬리)
PerfWho() {
    global IsMacroRunning, MacroName, MacroStep, IsWaitingCall, StaleRecheck, RecommendWatchActive, RegGuide
    watches := [], pop := false
    try {
        if (IsWaitingCall)
            watches.Push("콜대기")
        if (StaleRecheck.active)
            watches.Push("재확인")
        if (RecommendWatchActive)
            watches.Push("추천대기")
        if (RegGuide.active)
            watches.Push("창등록")
        pop := PopupManager.IsOpen
    }
    return PerfWhoText(IsMacroRunning, MacroName, MacroStep, watches, pop)
}

; ---------- 아래는 순수 함수 (화면·전역 없음 - 시험 t14) ----------
PerfNow() {   ; 지금 ms (QueryPerformanceCounter - 소수 / 주소는 한 번만 찾음)
    static f := 0, q := 0
    if (!f) {
        DllCall("QueryPerformanceFrequency", "Int64*", &f)
        q := DllCall("GetProcAddress", "Ptr", DllCall("GetModuleHandle", "Str", "kernel32", "Ptr"), "AStr", "QueryPerformanceCounter", "Ptr")
    }
    c := 0
    DllCall(q, "Int64*", &c)
    return c * 1000 / f
}
PerfWinNew() => { t0: A_TickCount, reads: Map(), ticks: Map(), probe: { asks: 0, late: 0, none: 0, max: 0 }, hk: { n: 0, max: 0 } }

; 읽기 한 번 더하기 - inRun: 작업 중 / lab: 이름표 / ms: 걸린 시간 / n: 받은 요소 수 (-1 = 셀 수 없음) / fail: 읽기 실패 / taint: 끼어들림 (시간은 안 셈)
PerfAddRead(win, inRun, lab, ms, n := -1, fail := false, taint := false, way := 0) {   ; way: 엔진이 간 길 (UIAHelper.lastWay - 1~4 단추 확인 · 2 웹 문서 · 3 깨우기 · 4 지금 조건으로 다시 셈)
    k := (inRun ? "1|" : "0|") lab
    if !win.reads.Has(k)
        win.reads[k] := { inRun: inRun, lab: lab, n: 0, sum: 0, max: 0, els: 0, elsN: 0, elMax: 0, fail: 0, taint: 0, small: 0, doc: 0, wake: 0, recount: 0 }
    s := win.reads[k]
    s.n += 1
    if (fail)
        s.fail += 1
    if (taint) {
        s.taint += 1
    } else {
        s.sum += ms
        if (ms > s.max)
            s.max := ms
    }
    if (n >= 0) {
        s.els += n, s.elsN += 1
        if (n > s.elMax)
            s.elMax := n
    }
    if (way >= 1 && way <= 4)
        s.small += 1
    if (way == 2)
        s.doc += 1
    if (way == 3)
        s.wake += 1
    if (way == 4)
        s.recount += 1
}
; 틱 한 번 더하기 - gap: 앞 틱 시작부터 이번 시작까지 ms (-1 = 첫 틱) / dur: 걸린 시간 / 밀림 = gap이 period x 1.5보다 큼
PerfAddTick(win, name, period, gap, dur, taint := false) {
    if !win.ticks.Has(name)
        win.ticks[name] := { n: 0, sum: 0, max: 0, late: 0, gapMax: 0, taint: 0 }
    s := win.ticks[name]
    s.n += 1
    if (taint) {
        s.taint += 1
    } else {
        s.sum += dur
        if (dur > s.max)
            s.max := dur
    }
    if (gap > period * 1.5) {
        s.late += 1
        if (gap > s.gapMax)
            s.gapMax := gap
    }
}
; 크롬 응답 한 번 더하기 - ms: 답이 온 시간 (-1 = 응답 없음) / hung: '응답 없음' 창 -> 남길 글 ("" = 남기지 않음 - 50ms 밑)
PerfProbeAdd(win, ms, hung := false) {
    p := win.probe
    p.asks += 1
    if (ms < 0) {
        p.none += 1
        return hung ? "응답 없음 - 창이 '응답 없음' 상태" : "응답 없음 - 100ms 넘게 기다림"
    }
    if (ms > p.max)
        p.max := ms
    if (ms >= 50) {
        p.late += 1
        return "늦음 " Round(ms) "ms"
    }
    return ""
}
; 물을 창 묶기 - wins: [[종류, 창], …] / tidFn(창) -> 창 스레드 (0 = 창 없음) -> [{ hwnd, kinds: '상담·소프트폰' }, …] (스레드가 같으면 한 묶음 - 첫 창에 물음)
PerfProbeGroups(wins, tidFn) {
    out := [], at := Map()
    for w in wins {
        if (!w[2] || !(tid := tidFn(w[2])))
            continue
        if at.Has(tid)
            at[tid].kinds .= "·" w[1]
        else
            out.Push(at[tid] := { hwnd: w[2], kinds: w[1] })
    }
    return out
}
PerfWhoText(inRun, name, step, watches, pop) {
    w := ""
    for x in watches
        w .= ((w != "") ? "·" : "") x
    return (inRun ? "작업 [" name "]" ((step != "") ? " 단계 '" step "'" : "") : "작업 밖") " · 감시 " ((w != "") ? w : "없음") (pop ? " · 팝업 열림" : "")
}
PerfFmtMs(ms) => (ms < 10) ? Format("{:.1f}", ms) : String(Round(ms))
PerfGapText(ms) => (ms >= 60000) ? Round(ms / 1000) "초 (1분 넘음 - 절전·잠금일 수 있음)" : Round(ms) "ms"
PerfMB(b) => Round(b / 1048576)
PerfSigned(n) => (n >= 0) ? "+" n : String(n)
PerfSortSum(arr) {   ; 걸린 시간 합이 큰 차례 (제자리)
    Loop arr.Length - 1 {
        i := A_Index + 1, cur := arr[i], j := i - 1
        while (j >= 1 && arr[j].sum < cur.sum) {
            arr[j + 1] := arr[j]
            j -= 1
        }
        arr[j + 1] := cur
    }
    return arr
}
PerfReadText(s) {
    okN := s.n - s.taint
    return s.lab " " s.n "번 평균 " PerfFmtMs(okN ? s.sum / okN : 0) "ms 최대 " PerfFmtMs(s.max) "ms"
        . (s.elsN ? " 요소 평균 " Round(s.els / s.elsN) " 최대 " s.elMax : "") (s.small ? " 단추확인 " s.small : "") (s.recount ? " 다시셈 " s.recount : "") (s.doc ? " 웹문서 " s.doc : "") (s.wake ? " 깨우기 " s.wake : "")
        . (s.fail ? " 실패 " s.fail : "") (s.taint ? " 끼어듦 " s.taint : "")
}
PerfTickText(name, s) {
    okN := s.n - s.taint
    return name " " s.n "틱 평균 " PerfFmtMs(okN ? s.sum / okN : 0) "ms 최대 " PerfFmtMs(s.max) "ms"
        . (s.late ? " 밀림 " s.late "(최대 " PerfGapText(s.gapMax) ")" : "") (s.taint ? " 끼어듦 " s.taint : "")
}
; 요약 줄 - win 한 몫 -> 줄 배열 (읽기가 없고 '측정' 말고 감시·크롬 늦음·HK 늦음도 없으면 빈 배열) / title: '1분' · 'n초' · '끝(새로고침) n초'
PerfLines(win, title) {
    outLines := []
    outA := [], inA := [], inN := 0, inSum := 0, inMax := 0, inMaxLab := "", inFail := 0, inTaint := 0
    for k, s in win.reads {
        if (s.inRun) {
            inA.Push(s), inN += s.n, inSum += s.sum, inFail += s.fail, inTaint += s.taint
            if (s.max > inMax)
                inMax := s.max, inMaxLab := s.lab
        } else
            outA.Push(s)
    }
    PerfSortSum(outA), PerfSortSum(inA)
    if (outA.Length || inA.Length) {
        o := ""
        for i, s in outA {
            if (i > 6) {
                restN := 0, restSum := 0
                Loop outA.Length - 6
                    restN += outA[6 + A_Index].n, restSum += outA[6 + A_Index].sum
                o .= " · 그 밖 " (outA.Length - 6) "가지 " restN "번 합 " Round(restSum) "ms"
                break
            }
            o .= ((i > 1) ? " · " : "") PerfReadText(s)
        }
        t := ""
        if (inN) {
            t := inN "번 합 " Round(inSum) "ms 최대 " PerfFmtMs(inMax) "ms(" inMaxLab ")" (inFail ? " 실패 " inFail : "") (inTaint ? " 끼어듦 " inTaint : "") " - 많이 쓴 곳 "
            Loop Min(3, inA.Length)
                t .= ((A_Index > 1) ? ", " : "") inA[A_Index].lab " " inA[A_Index].n "번 " Round(inA[A_Index].sum) "ms"
        }
        outLines.Push("PERF " title " 읽기 | 작업 밖: " ((o != "") ? o : "없음") " | 작업 중: " ((t != "") ? t : "없음"))
    }
    hasWatch := false
    for name in win.ticks
        if (name != "측정")
            hasWatch := true
    p := win.probe, h := win.hk
    if (hasWatch || p.late || p.none || h.n) {
        tt := "", order := ["콜대기", "재확인", "추천대기", "창등록"]
        for name in order
            if win.ticks.Has(name)
                tt .= ((tt != "") ? " · " : "") PerfTickText(name, win.ticks[name])
        for name, s in win.ticks
            if (name != "측정" && name != "콜대기" && name != "재확인" && name != "추천대기" && name != "창등록")
                tt .= ((tt != "") ? " · " : "") PerfTickText(name, s)
        if win.ticks.Has("측정")
            tt .= ((tt != "") ? " · " : "") PerfTickText("측정", win.ticks["측정"])
        pp := p.asks ? "크롬 물음 " p.asks "번 늦음 " p.late "번 응답 없음 " p.none "번 최대 " PerfFmtMs(p.max) "ms" : "크롬 물음 없음"
        outLines.Push("PERF " title " 감시 | " tt " | " pp " | HK 늦음 " h.n "번" (h.n ? " 최대 " PerfGapText(h.max) : ""))
    }
    return outLines
}
; 메모리 줄 - head: "" · " 시작" · " 끝" / cur·base: PerfMemRead (base 0 = 차이 없음) / cm: PerfChromeMem (0 = 상담 창 없음) / chrBase: { pid, priv } (pid가 같을 때만 차이)
PerfMemLine(head, cur, base, cm, chrBase) {
    d := IsObject(base)
    Dif(a, b) => d ? "(" PerfSigned(a - b) ")" : ""
    if !IsObject(cur)
        s := "PERF 메모리" head " | HK 못 잼"
    else
        s := "PERF 메모리" head " | HK 개인 " PerfMB(cur.priv) "MB" (d ? Dif(Round((cur.priv - base.priv) / 1048576), 0) : "")
            . " 작업집합 " PerfMB(cur.ws) "MB" (d ? Dif(Round((cur.ws - base.ws) / 1048576), 0) : "")
            . " 핸들 " cur.handles (d ? Dif(cur.handles, base.handles) : "") " GDI " cur.gdi (d ? Dif(cur.gdi, base.gdi) : "") " USER " cur.user (d ? Dif(cur.user, base.user) : "")
    s .= " | 크롬(상담 창 프로세스) "
    if !IsObject(cm)
        s .= "상담 창 없음"
    else if cm.HasOwnProp("fail")
        s .= "못 잼 (프로세스를 열지 못함)"
    else
        s .= "개인 " PerfMB(cm.priv) "MB" ((IsObject(chrBase) && chrBase.pid == cm.pid && head != " 시작") ? "(" PerfSigned(Round((cm.priv - chrBase.priv) / 1048576)) ")" : "") " 작업집합 " PerfMB(cm.ws) "MB"
    return s
}
;@실사용 빼기 끝

; ##########################################################
; ## [파트 1] 계약번호 규칙 · F2 클립보드 되돌리기 (실행 파일)
; ##########################################################
;  - v7 (2026-10-24, 8단계): 공통 도우미(툴팁·로그·조건 대기·작업 시작/끝·클립보드·붙여넣기·창 도구·SafeClick)는 라이브러리 HK_lib.ahk L1~L5로 옮김 (7.5.0: 툴팁·로그·작업 시작/끝은 다시 이 파일 [파트 0]으로 / 0.8.0: 라이브러리는 이 파일 [라이브러리 구역])
;    -> 이 파트에는 업무 규칙이 든 것만 남음 (design_review B11: 업무.txt 함수는 실행 파일 - 7.8.0에서 업무.txt 함수는 뺌)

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
; [계약번호 유효성 검사] 모든 추출 단계(셀/클립보드) 공통 기준
; 형식 패턴(ContractNoPattern) 충족 + 더미 번호 아님 + 현재 인입 전화번호 아님
; ==========================================================
IsValidContractNo(no) {
    global ContractNoPattern, DummyContractNo, CurrentPhoneNumber
    no := Trim(no)
    return (no != "" && no != DummyContractNo && no != CurrentPhoneNumber && RegExMatch(no, ContractNoPattern))
}

; (7.8.0 사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어': 업무.txt 함수 4개를 뺌
;  - GetWorkNotepadHwnd(업무.txt 메모장 창 찾기)·SelectWorkNotepadTab(Win11 탭 메모장 업무.txt 탭 앞으로)·GetWorkText(본문 읽기)·ExtractCurrentWorkBlock(지금 고객 묶음)
;  - F1은 업무.txt에 쓰지 않고, F2는 계약번호를 1차 선택한 표 칸·2차 클립보드에서만 찾음 / 원문은 git v7.7.2의 이 자리)

; (v5의 AllowGuessClick - 위치를 추정해 누르는 보조 경로 허용 판정 - 은 v6에서 보조 경로와 함께 없앰:
;  연필 = 구독여부 라벨 x+326 / 구독여부 콤보 = 계약번호 칸 x-263 / 추천 n번 행 = 1행 + 40px / 무상 = 유/무상 그룹 x+145
;  -> 화면에서 그 요소를 찾지 못하면 누르지 않고 안내 후 중단)

; ##########################################################
; ## [파트 2] 화면별 스캔 (ScreenRef · SoftReservePlan · FlowScan) - 실행 파일에 남음 (화면이 바뀌면 고칠 곳)
; ##########################################################
;  - 화면 요소 이름('구독여부 편집'·'처리결과'·'발송업무'·'보내기'·'상담 결과 추천' 등)과 업무 PC 실측 위치가 든 읽기 함수
;    (v6 UIAHelper 2532-4097에서 떼어 옴 - v7 2026-10-23, design_split 7장 + design_review B8)
;  - 화면 읽기 엔진(UIAHelper: 준비·스캔·값/상태 읽기·누르기)은 라이브러리 구역 [라이브러리 L6]
;    -> 이 클래스 안에서 엔진은 UIAHelper.X, 이 클래스의 함수·상태 값은 this.X
;  - AHK v2는 한 클래스를 두 파일에 나눌 수 없어 새 클래스로 뗌 (v7 두 파일 때 - 0.8.0 한 파일이 된 뒤에도 나눈 그대로 둠). 'extends UIAHelper'로 잇지 않음
;    (이어 붙이면 FlowScan을 통해 부른 엔진 함수의 'this.값 := …'이 FlowScan 쪽에 따로 생겨 엔진 상태가 두 벌로 갈라짐 - 개발 PC 시험 2026-10-23)
;  - v7 (UIA-v2 ②): 모든 스캔이 'sc := UIAHelper.Scan(…)' + 'for el in sc' + 감싸개(el.Name·el.CT·el.Rect·el.Off …) 뼈대
;    (요소·목록·루트를 손으로 놓는 ObjRelease 줄이 없음 - 다 쓰면 저절로 놓이고, 결과의 rc.ref는 그 요소 감싸개)
;  - 판정 조건(이름·종류·너비·화면 안·패널 안·짝 거리)은 v6 그대로, 결정표로 바뀐 곳만 [c..] 표시

; ==========================================================
; [화면 기준값] 업무 PC(1920x1080 / 배율 100% / 크롬 확대 100% / 최대화)에서 잰 값  (실행 파일 - 화면이 바뀌면 고칠 곳)
;  - v7 (2026-10-23, 결정 c18 빼기): 다른 PC의 배율을 픽셀 상수에 곱하던 환산(모니터 DPI·웹 배율)과 클릭 전 배율 점검·시작 배율 안내를 뺌
;    -> 업무 PC(100%)는 그대로 / 배율이 다른 PC에서는 화면 요소를 '못 찾음'으로 멈춤 (업무 PC 한 대에서만 씀)
;  - 남김: 창 크기 기준값(배율이 아니라 업무 PC 창 크기 - 서랍 판정 기준선 FlowScan.BottomMinY·AI 추천 영역 가로 비율에서 씀)
;  - v5의 크롬 확대 감지 기준값(PencilH / EditH)은 실측 전이라 항상 0이어서 v6에서 뺌 (동작 같음)
;  - v7 3단계: [파트 1]에서 FlowScan 바로 위로 옮김 (design_split 7-1)
; ==========================================================
class ScreenRef {
    static WinW    := 1936   ; 업무 PC 최대화 크롬 창 너비 (GetWinRect: -8 ~ 1928) - AI 추천 영역 가로 비율 계산용
    static WinH    := 1048   ; 업무 PC 최대화 크롬 창 높이 (실측 2026-10-21: 창 -8,-8 1936x1048, 웹 화면 1920x911)
}

; [업무예약 처리 정하기] #36·#36b (2026-10-23 결정 - design_f1 3-2, design_review B9) - 화면·전역 없는 계산 (흉내 시험용)
;  hasChk: 업무예약 체크 칸(50002)을 찾음 / hasLabel: 업무예약 글자(50020)만 찾음 / state: 체크 상태 (1 켜짐 / 0 꺼짐 / -1 못 읽음 / 2 혼합)
;  반환: "pass" = 이미 켜짐 / "press" = 체크 칸을 1번 누름 / 그 밖 = 멈출 이유 (아무것도 누르지 않음 - 고정 낱말, 고객 정보 없음)
SoftReservePlan(hasChk, hasLabel, state) {
    if (!hasChk)
        return hasLabel ? "'업무예약' 체크 칸이 없고 글자만 보임" : "'업무예약'을 찾지 못함"
    if (state == 1)
        return "pass"
    if (state == 0)
        return "press"
    return (state == -1) ? "'업무예약' 체크 상태를 읽지 못함" : "'업무예약' 체크 상태가 애매함 (" state ")"
}

; ==========================================================
; [CSMS 고객 계약 목록 읽기 - 요소 목록 -> 결과] 0.2.0 (사용자 2026-11-04 - F2·Shift+F2 화면 읽기 'F1 CSMS 조회처럼 똑같은 방식으로')
;  - 화면·전역 상태를 바꾸지 않는 계산 (흉내 시험 t3·t6) - 요소는 FlowScan.ScanCsmsContracts가 베껴 넘김
;  - items: { ct(50029 표 칸·줄 / 50020 글), t(이름), cls(클래스 - 50029만), x, y, w, h } (화면 좌표)
;  - 업무 PC 실측 (2026-11-04 uia_test Ctrl+F9·F10, 창 기준 좌표):
;    · '고객 계약 목록' 글 [50020] @68,619 / 같은 줄 오른쪽 '(총 N건)'은 낱글자 요소로 나뉨: '(' @217 · '총' @222 · ' ' @232 · 숫자 @235 · '건' @243 · ')' @253 (y 617~620)
;      그 사이 @139에 10자리 숫자 글이 따로 있음 (건수 아님) / N = 계약 수 (사용자 확인 - 계약 2개·줄 4개 화면에서 2 / 해지·만기(취소선) 계약도 셈 - 사용자 확인 2026-11-04)
;      (짐작: 낱글자 요소의 종류도 글[50020] - 실측은 위치·글자만. 표 칸[50029]이 같은 줄에 있어도 함께 이음)
;    · 표는 RealGrid (.rg-*) - 고객 목록 표(머리글 '구독고객명' y≈330)와 계약 목록 표가 한 화면에 둘 다 있음
;    · 머리글 [50029] 'rg-header-cell': '계약번호' @67,652 100x42 · '제품군' @167,652 · '모델명' @267,652 = 왼쪽 고정 열 (가로 스크롤과 상관없이 보임)
;      / 나머지 열은 가로 스크롤 쪽 (화면 밖이면 x가 음수 등 - 화면밖=1)
;    · 계약번호 칸 [50029] 'rg-data-cell rg-merged-cell rg-data-readonly-cell' 100x76 (계약마다 두 줄 38px을 합친 한 칸), 이름 = 계약번호 8자리 (값 패턴 없음)
;      / 해지·만기 계약(취소선 줄): 'rg-data-cell deleted-row-transparent rg-data-readonly-cell' 100x38 (한 줄 - rg-merged-cell 없음, 예 @67,846)
;      -> 계약은 '계약번호' 열의 데이터 칸 하나 = 계약 하나 (높이 38·76 모두 받음, rg-merged-cell에 기대지 않음)
;    · 제품군 칸 @167 줄마다 100x38 (계약마다 두 줄 같은 글자) - [제품매핑] 왼쪽 이름과 같은 글자 (사용자 확인)
;    · 하이라이트(클릭한 칸): 칸 클래스에 'rg-focused-cell'이 더 붙음 + 부모 줄 'rg-data-row rg-focused-row'
;      (계약 목록에서는 계약번호 칸만 실측 - 다른 열 칸을 눌러도 그 칸에 붙는다는 것은 짐작: 같은 RealGrid라 거의 확실)
;      / CSMS 다른 화면(F2를 누르는 다른 탭 - 고정 열 없는 표)의 제품군 칸 하이라이트도 'rg-data-cell rg-data-readonly-cell rg-focused-cell' (2026-11-04 업무 PC 실측)
;    · 세로 스크롤로 가린 줄은 화면 읽기 목록에 아예 없음 (2026-10-26 실측) / 두 줄 합친 계약번호 칸은 한 줄만 보여도 읽힘
;  - 판정:
;    · 계약 목록 = '고객 계약 목록' 글 아래 120px 안의 '계약번호' 머리글 (개발 결정: 글이 없으면 계약 목록 없음 - 다른 CSMS 화면의 '계약번호' 열과 섞지 않게)
;      (0.2.0 점검 gap-3: 그 글이 여럿이면(화면 제목·탭 이름 등 - 짐작) 아래 120px 안·왼쪽 x ±40px에 '계약번호' 머리글이 짝지어지는 글 가운데 머리글에 가장 가까운 것(재점검 csmsfix-2) / 짝이 없으면 맨 위 글 - 총 건수만 읽음)
;    · 계약 목록 머리글 줄 = 그 '계약번호' 머리글과 세로로 겹치는 머리글 (두 단 머리글 포함)
;    · 칸의 열 (CsmsColOf - ScanCsmsResult와 같은 규칙, 잣대만 다름): 칸 아래 끝보다 위에서 시작하는 머리글 가운데
;      ① 왼쪽 x(±2)·너비(±2)가 같은 가장 아래 머리글 ② 없으면 칸 가운데 x를 품은 가장 아래 머리글 (아래 다른 표의 머리글이 있으면 그 표 칸으로 봄)
;        (0.2.0 점검 csms-4: ①에서 같은 높이·다른 이름 머리글이 비기면 정하지 않음 - 0, 그 칸은 버림)
;        (0.2.1: 칸·머리글에 고정·스크롤 열 표시(own)가 둘 다 있고 다르면 그 머리글은 보지 않음 - FlowScan.GridOwnerMark가 고정 열 자리에 x·너비가 같고 세로로 겹치는 다른 머리글이 있을 때만 채움,
;         업무 PC 10:17 멈춤 대비 / 점검 csms-1·fix-2: 거른 뒤 ①이 비었는데 ① 후보를 걸렀거나 ①·② 모두 없으면 거르지 않은 지금 규칙으로 다시 고름)
;    · 계약 = 계약 목록 '계약번호' 열의 빈칸 아닌 칸 (y 순) - 범위 [칸 y(머리글 아래로 자름), 칸 y+h)
;      / 꼴(IsValidContractNo - 8자리 등) 아닌 칸도 범위는 남김 (하이라이트가 그 줄이면 F2가 멈춤)
;      / 해지·만기(del) = 계약번호 칸 클래스에 'deleted-row' (같은 줄 다른 칸은 실측 안 함 - 계약번호 칸만 봄)
;    · 제품군 = 그 계약 범위에 세로 가운데가 드는 '제품군' 열 칸 가운데 맨 위의 빈칸 아닌 글
;    · 하이라이트 = 'rg-focused-cell' 데이터 칸 / 계약 목록 안 = 그 칸의 열이 계약 목록 머리글 줄 (고객 목록 표의 하이라이트는 빠짐)
;      / 속한 계약 = 칸의 보이는 부분(머리글 아래) 세로 가운데가 든 계약 범위
;  - 반환 { list(계약 목록 찾음), total('(총 N건)' N - 못 읽으면 -1)
;          , cons[] { no, valid, del, top, bot, prod, cls(계약번호 칸 클래스), rowCls(그 범위 줄 요소 클래스들 '|' - 빗금 계약 대비, 로그에 남기지 않음) } (y 순)
;          , shownN(보이는 계약 수 - 꼴 맞는 번호만, 같은 번호는 하나로, 해지·만기 포함), badN(꼴 아닌 칸 수)
;          , hiN(화면 전체 하이라이트 칸 수), hiText(hiN 1일 때 그 칸 글), hiIn(계약 목록 안 하이라이트 수), hiIdx(그 칸이 든 cons 번호 - 0 = 없음)
;          , hiCol('계약번호'·'제품군'·'기타' - hiIn 1일 때), hiColText(그 칸 글) }
;  - 글자 값(no·prod·hiText·hiColText)은 고객 정보일 수 있어 로그에 넣지 않음 (결정 읽기 Keep은 글자 수·배열 길이만)
; ==========================================================
; [CSMS 표 칸의 열 머리글] 0.6.0 전반 점검 A2 (사용자 2026-11-07 '추천대로'): CsmsContractPick(계약 목록)·FlowScan.ScanCsmsResult(F1 결과)의 안쪽 ColOf 두 벌을 하나로 (순수 함수 - t3·t6)
;  - 그 칸(cc)의 열 머리글 (없으면 0): ① 왼쪽 x(±2)·너비(±2)가 같은 머리글 ② 없으면 칸 가운데 x를 품은 머리글 (둘 다 칸 위의 것 가운데 가장 아래)
;  - byCenter: 칸 '위'와 '가장 아래'를 재는 잣대 (두 곳이 달랐던 잣대를 그대로 둠 - 동작 같음)
;     · 거짓 (CsmsContractPick): 머리글 위 끝(y)이 칸 아래 끝(y+h)보다 위 / 가장 아래 = 위 끝(y)이 가장 큰 것
;     · 참 (ScanCsmsResult): 머리글 세로 가운데(cy)가 칸 세로 가운데보다 위 / 가장 아래 = 세로 가운데(cy)가 가장 큰 것
;  - 0.2.1 점검 csms-1·fix-2: 첫 바퀴 = 고정·스크롤 거름 (칸·머리글에 고정·스크롤 열 표시 own이 둘 다 있고 다르면 그 머리글은 보지 않음 - GridOwnerMark)
;    / 둘째 바퀴 = 거르지 않은 규칙 - 첫 바퀴 ①이 비었는데 ① 후보(x·너비 같음)를 걸렀거나, 거른 뒤 ①·② 모두 없을 때
;    (예: 고정 '계약번호' 머리글이 스크롤로 잘못 정해지면 첫 바퀴에 ②로 위 고객 목록 '구독고객명'(같은 x)이 남아 계약번호 칸을 잃음 -> 0.2.0 규칙으로)
;  - 0.2.0 점검 csms-4: ①에서 같은 높이·다른 이름 머리글이 비기면 정하지 않음 (0 - 그 칸은 어느 열에도 안 셈)
;    (가로 스크롤로 고정 열 뒤에 반쯤 숨은 스크롤 쪽 열 - 예 '계약일' 20251103 - 이 x·너비가 같아 계약번호·제품군 열로 잘못 잡히지 않게 / 짐작 장면)
;    -> 계약 목록 계약번호 열이 비면 F2는 복사 길·Shift+F2는 거절·멈춤 쪽 / F1은 그 칸의 이름·생년월일·번호·주소가 빈 값 쪽 (잘못된 값을 넣지 않음 - 안전 쪽)
;    / 같은 이름 겹침(같은 머리글 두 번 읽힘)은 그대로
CsmsColOf(cc, hdrs, byCenter) {
    k := byCenter ? "cy" : "y"
    Loop 2 {
        ownPass := (A_Index == 1), ownSkip := false, ownSkipSame := false
        colSame := 0, colBest := 0, colTie := false
        for colH in hdrs {
            if (byCenter ? (colH.cy >= cc.cy) : (colH.y >= cc.y + cc.h))
                continue
            if (ownPass && cc.own != "" && colH.own != "" && cc.own != colH.own) {   ; 0.2.1: 고정 칸은 고정 머리글로만·스크롤 칸은 스크롤 머리글로만 (둘 다 정해졌을 때만)
                ownSkip := true
                if (Abs(colH.x - cc.x) <= 2 && Abs(colH.w - cc.w) <= 2)
                    ownSkipSame := true                      ; 거른 머리글이 ① 후보 (x·너비 같음)
                continue
            }
            if (Abs(colH.x - cc.x) <= 2 && Abs(colH.w - cc.w) <= 2) {
                if (!colSame || colH.%k% > colSame.%k%)
                    colSame := colH, colTie := false
                else if (colH.%k% == colSame.%k% && colH.t != colSame.t)
                    colTie := true
            }
            if (cc.cx >= colH.x - 1 && cc.cx <= colH.x + colH.w + 1 && (!colBest || colH.%k% > colBest.%k%))
                colBest := colH
        }
        if (colSame || (!ownSkipSame && (colBest || !ownSkip)))   ; 둘째 바퀴로 가는 때 (위 설명)
            break
    }
    if (colTie)
        return 0
    return colSame ? colSame : colBest
}

CsmsContractPick(items) {
    res := { list: false, total: -1, cons: [], shownN: 0, badN: 0, hiN: 0, hiText: "", hiIn: 0, hiIdx: 0, hiCol: "", hiColText: "" }
    label := 0, labels := [], texts := [], hdrs := [], cells := [], rowEls := [], his := []
    for it in items {
        if (it.w <= 0 || it.h <= 0)
            continue
        t := Trim(StrReplace(it.t, Chr(0xA0), " "), " `t`r`n")
        cls := it.HasOwnProp("cls") ? it.cls : ""
        b := { t: t, cls: cls, x: it.x, y: it.y, w: it.w, h: it.h, cx: it.x + it.w // 2, cy: it.y + it.h // 2, own: it.HasOwnProp("own") ? it.own : "" }   ; own: 0.2.1 고정·스크롤 열 (FlowScan.GridOwnerMark - 고정 열 자리에 x·너비가 같고 세로로 겹치는 다른 머리글이 있을 때만, 그 밖 "")
        if (it.ct == 50020) {
            texts.Push(b)
            if RegExMatch(t, "^고객\s*계약\s*목록$")
                labels.Push(b)
            continue
        }
        if InStr(cls, "rg-header-group-cell")                ; 묶음 머리글 (열로 쓰지 않음)
            continue
        if InStr(cls, "rg-header-cell") {
            if (t != "")
                hdrs.Push(b)
        } else if InStr(cls, "rg-data-cell") {
            cells.Push(b)
            if InStr(cls, "rg-focused-cell")
                his.Push(b)
        } else if InStr(cls, "rg-data-row")
            rowEls.Push(b)
        else
            texts.Push(b)                                    ; 그 밖의 표 칸 (건수 줄 낱글자가 50029로 읽히는 경우 대비 - 짐작)
    }
    res.hiN := his.Length
    if (his.Length == 1)
        res.hiText := his[1].t
    ; ['고객 계약 목록' 글 고르기] 0.2.0 점검 gap-3: 같은 글이 여럿이면(화면 제목·탭 이름 등 - 짐작) 아래 120px 안에 '계약번호' 머리글이 짝지어지는 글
    ;  / 짝이 없으면 맨 위 글 (총 건수만 읽고 계약 목록은 없음 - 예전과 같음)
    ;  - 0.2.0 재점검 csmsfix-2: 짝지어지는 글이 여럿이면 머리글에 가장 가까운 글(가장 아래 = 머리글 바로 위 표 제목 - '(총 N건)'이 그 줄에 있음)
    ;    + 머리글 왼쪽 x가 글 왼쪽 x ±40px 안일 때만 짝 (실측: 글 @68 · 머리글 @67 - 옆에 놓인 다른 표의 글·머리글과 짝짓지 않게)
    HdrBelow(lbx) {                                          ; 그 글 아래 120px 안의 맨 위 '계약번호' 머리글 (없으면 0) - 안쪽 변수 이름은 바깥과 겹치지 않게
        belowH := 0
        for hdrH in hdrs
            if (hdrH.t == "계약번호" && hdrH.y > lbx.y && hdrH.y - lbx.y <= 120 && Abs(hdrH.x - lbx.x) <= 40 && (!belowH || hdrH.y < belowH.y))
                belowH := hdrH
        return belowH
    }
    conHdr := 0
    for lb in labels {
        if (lbHdr := HdrBelow(lb)) {
            if (!conHdr || lb.y > label.y)
                label := lb, conHdr := lbHdr
        } else if (!conHdr && (!label || lb.y < label.y))
            label := lb
    }
    if (!label)
        return res
    ; [총 건수] '고객 계약 목록' 글과 같은 줄(세로 가운데 ±8) 오른쪽 400px 안의 작은 요소 글을 x 순으로 이어 '(총 N건)'을 찾음 (사이의 10자리 숫자 글은 괄호 밖이라 걸리지 않음)
    SortBy(arr, key) {                                       ; 제자리 삽입 정렬 (몇십 개뿐 - 엔진 UIAHelper.SortByY에 기대지 않아 흉내 시험에서 그대로 돎)
        Loop arr.Length - 1 {
            si := A_Index + 1, sCur := arr[si], sj := si - 1
            while (sj >= 1 && arr[sj].%key% > sCur.%key%)
                arr[sj + 1] := arr[sj], sj--
            arr[sj + 1] := sCur
        }
        return arr
    }
    line := []
    for b in texts
        if (ObjPtr(b) != ObjPtr(label) && Abs(b.cy - label.cy) <= 8 && b.x >= label.x + label.w - 2 && b.x < label.x + label.w + 400 && b.h <= 40)
            line.Push(b)
    SortBy(line, "x")
    s := ""
    for b in line
        s .= b.t
    if RegExMatch(s, "\(\s*총\s*(\d{1,4})\s*건\s*\)", &mN)
        res.total := Integer(mN[1])
    ; [계약 목록 머리글] (위 글 고르기에서 짝지은 것)
    if (!conHdr)
        return res
    res.list := true
    band := Map()                                            ; 계약 목록 머리글 줄 (머리글 객체 -> 참)
    for h in hdrs
        if (h.y < conHdr.y + conHdr.h - 2 && h.y + h.h > conHdr.y + 2)
            band[h] := true
    hdrBot := conHdr.y + conHdr.h
    VisCy(cc) => (Max(cc.y, hdrBot) + cc.y + cc.h) // 2      ; 머리글 아래 보이는 부분의 세로 가운데
    noCells := [], prodCells := [], hiIns := []
    for c in cells {
        if (c.y + c.h <= hdrBot + 1)                         ; 머리글 줄보다 위 (고객 목록 등) / 머리글 밑으로 다 가린 칸
            continue
        if !(h := CsmsColOf(c, hdrs, false))   ; (0.6.0 전반 점검 A2: 안쪽 ColOf 대신 공통 함수 - 잣대 '위 끝')
            continue
        if !band.Has(h)
            continue
        if (ObjPtr(h) == ObjPtr(conHdr)) {
            if (c.t != "")
                noCells.Push(c)
        } else if (h.t == "제품군")
            prodCells.Push(c)
        if InStr(c.cls, "rg-focused-cell")
            hiIns.Push({ c: c, h: h })
    }
    SortBy(noCells, "y")
    seen := Map()
    for c in noCells {
        rec := { no: c.t, valid: IsValidContractNo(c.t) ? true : false, del: InStr(c.cls, "deleted-row") ? true : false
               , top: Max(c.y, hdrBot), bot: c.y + c.h, prod: "", cls: c.cls, rowCls: "" }
        best := 0
        for p in prodCells {
            pcy := VisCy(p)
            if (p.t != "" && pcy >= rec.top && pcy < rec.bot && (!best || p.y < best.y))
                best := p
        }
        rec.prod := best ? best.t : ""
        for r in rowEls {
            rc := Trim(r.cls)
            if (r.cy >= rec.top && r.cy < rec.bot && c.cx >= r.x && c.cx <= r.x + r.w && !InStr("|" rec.rowCls "|", "|" rc "|"))
                rec.rowCls .= ((rec.rowCls != "") ? "|" : "") rc
        }
        res.cons.Push(rec)
        if (!rec.valid)
            res.badN++
        else if !seen.Has(rec.no)
            seen[rec.no] := true, res.shownN++
    }
    res.hiIn := hiIns.Length
    if (hiIns.Length == 1) {
        hh := hiIns[1]
        res.hiCol := (ObjPtr(hh.h) == ObjPtr(conHdr)) ? "계약번호" : (hh.h.t == "제품군") ? "제품군" : "기타"
        res.hiColText := hh.c.t
        vcy := VisCy(hh.c)
        for i, rec in res.cons
            if (vcy >= rec.top && vcy < rec.bot) {
                res.hiIdx := i
                break
            }
    }
    return res
}

class FlowScan {
    ; '마지막 스캔' 상태 (v6 UIAHelper 정적 값 - 흐름 스캔이 정하고 흐름이 읽음 / 한계: 타이머 스레드가 끼어들면 섞임, v6와 같음)
    ;  - v7: 업무예약 확인 결과 정적 값은 지움 -> SoftphoneReserveAndCallWait 반환 객체 (design_review B9)
    static lastScanOk   := false   ; 마지막 서랍 목록 스캔(ScanDrawerTreeColumn) 성공 여부 ('빈 목록'과 '스캔 실패' 구분)
    static treeMixed    := false   ; 마지막 서랍 목록 스캔에서 한 열 범위에 다른 열 항목이 섞였는지 (크롬 확대 등 - c47)
    static treeScrolled := false   ; 마지막 서랍 목록 스캔에서 목록이 아래로 스크롤되어 위쪽 행이 가려졌는지 (행 번호가 밀려 선택 안 함 - c47)
    static recModalSeen := false   ; 마지막 서랍·목록 스캔에서 '상담 결과 추천' 창(화면 전체 대화상자)이 보였는지 (F2 클릭 전 가림 확인용 - #45, RecModalBlocks)

    ; ==========================================================
    ; [결정 읽기] 2026-10-26 (사용자 결정) - 모든 멈춤(F1~F4) 오류 파일 '결정 읽기' 장에 '멈추기로 판단할 때 본 흐름 화면 읽기'의 해석 줄
    ;  - 화면별 읽기 함수가 결과를 돌려주기 직전(모든 return 길)에 Keep(함수 이름, 결과)로 마지막 결과 하나만 기억 (새로 읽지 않음)
    ;    대상: SoftphoneReserveAndCallWait(F1 업무예약·콜대기 - 점검 G2)·ScanCsmsPhoneSearch·ScanCsmsListOption·ScanCsmsResult(7.3.0)·ScanCsmsContracts(0.2.0)·ScanF2Entry·ScanInlineSubFields·ScanResultField·ScanSearchToolDrawer
    ;          ·ScanDrawerTreeColumn·ScanRecommendModal·ScanRecommendApply·ScanSendMessageTab
    ;    (넣지 않음: IsRecommendModalOpen(F2 흐름 안 가림 확인 - 열림을 본 자리만 아래 MarkRecModal이 따로 Keep)·감시 타이머도 부르는 IsSoftphoneInCall / 값이 고객 정보인 ExtractCustomerInfo)
    ;    + extra로 결과 밖 판정 값: recModalSeen (ScanInlineSubFields·ScanSearchToolDrawer·ScanF2Entry·ScanDrawerTreeColumn - 점검 D3)
    ;  - 기억은 베낀 값만 (Snap): 숫자·허용 글자·위치·상태 값 / 요소 감싸개(ref·el)·스캔 목록(sc)·COM 값은 쥐지 않음
    ;    (결과를 쥐면 화면 요소 참조가 다음 읽기까지 남음 - t3_real 참조 수 시험) / 허용 안 된 글자는 길이만 남김
    ;  - 멈출 때 WriteErrorFile([파트 0]) -> ErrDecisionLines([파트 0])가 StopFacts를 바로 부름 -> 기억한 값을 Facts로 요약 ('해석: 이름 (얼마 전) | …' - 경과는 FmtMs, 작업 시작 전 읽기면 '(이번 작업 전 읽기)')
    ;  - 멈춤 자리는 고치지 않음 (60여 곳 모두 저절로 들어감) / 자동 동작은 바꾸지 않음
    ;  - 개인정보: 글자 값은 함수마다 정한 허용 목록(FactsAllow) 키만 그대로 - 처리결과 목록 값·연락처 종류·'Y'·애매함 설명 같은 고정 낱말만
    ;    (전화번호·이름·계약번호·입력값·발송 제목·목록 항목 이름은 허용하지 않음 -> '키 (n자)'만) / 줄 가리기(MaskDigits)는 라이브러리
    ;  - 한계: 마지막 결과 하나만 - 판단이 그보다 앞의 읽기로 내려졌으면 그 뒤 읽기가 남음 (함수 이름·몇 ms 전으로 가림)
    ;  - [실사용판] 2026-11-02 (사용자 요청 - 오류 파일 없음): 기억(kept·Snap·Facts·StopFacts)을 모두 빼고 Keep은 결과를 그대로 돌려주기만
    ;    (화면 읽기 함수의 'return this.Keep(…)' 30여 곳은 그대로 - 판정 값 recModalSeen 등은 흐름이 직접 정하므로 같음)
    ; ==========================================================
    ;@실사용 빼기 시작 - 실사용판: 오류 파일 '결정 읽기'용 기억
    static kept := 0               ; { name, res(베낀 값 - Snap), tick, hwnd } (Keep - 다음 Keep이 바꿀 때까지)
    ; 글자 값을 그대로 적어도 되는 키 (함수마다 직접 읽고 정함 - 2026-10-26)
    ;  · SoftphoneReserveAndCallWait: why = 멈출 이유 (코드 고정 낱말 - SoftReservePlan·찾지 못함 문구, 고객 정보 없음 - 점검 G2)
    ;  · ScanCsmsPhoneSearch: comboVal = 연락처 종류 콤보 값('계약자연락처'·'실사용자연락처' - 고정 낱말) / 전화번호 칸 값은 결과에 없음
    ;  · ScanInlineSubFields: subCombo의 값 = 구독여부 콤보 값('Y'·'--없음--') / 계약번호 칸 값은 결과에 없음
    ;  · ScanResultField    : rowValue·row·combo의 값 = 처리결과 목록 값(6371 규칙 - 로그에도 남김) / ambiguous = '줄 2개' 같은 코드 낱말
    ;                         / loadingInfo = 로딩 후보 '가로x세로@x,y 클래스' (7.2.1 - 위치·CSS 클래스만, 고객 정보 없음 - 길어서 260자까지)
    ;  · 나머지 함수: 글자 값 없음 또는 허용 안 함 (ScanSendMessageTab 제목 칸 text = 발송 제목, ScanDrawerTreeColumn 행 이름 = 목록 항목 -> 적지 않음)
    ;  · ScanCsmsResult(7.3.0): 허용 키 없음 - 판정은 개수·참거짓뿐 / name·birth·addr·custPhone·endDate(고객 이름·생년월일·주소·휴대폰번호 0.0.1·계약종료일 0.10.0)는 글자 수만 (절대 허용 목록에 넣지 않음)
    ;  · ScanCsmsContracts(0.2.0): hiCol = 하이라이트 칸의 열 ('계약번호'·'제품군'·'기타'·'' - 코드 고정 낱말) / hiText·hiColText(칸 글)는 글자 수만, cons(계약번호·제품군 목록)는 개수만
    static FactsAllow := Map("SoftphoneReserveAndCallWait", ["why"], "ScanCsmsPhoneSearch", ["comboVal"], "ScanInlineSubFields", ["subCombo"], "ScanResultField", ["rowValue", "ambiguous", "row", "combo", "loadingInfo"], "ScanCsmsContracts", ["hiCol"])
    ;  - extra (선택): 결과 객체 밖의 판정 값(숫자)을 함께 기억 - 예: { recModalSeen } (점검 D3 2026-10-26: F2 추천 창 가림 멈춤 RecModalBlocks는
    ;    결과가 아니라 이 클래스의 recModalSeen으로 판정 -> ScanInlineSubFields·ScanSearchToolDrawer·ScanF2Entry가 Keep 앞에서 정한 값을 같이 남김)
    ;@실사용 빼기 끝
    static Keep(name, res, extra := 0) {
        ;@실사용 빼기 시작
        snap := this.Snap(name, res)
        if (IsObject(extra) && IsObject(snap) && !(snap is Array))
            for k, v in extra.OwnProps()
                if (v is Number)
                    snap.%k% := v
        this.kept := { name: name, res: snap, tick: A_TickCount, hwnd: UIAHelper.decHwnd }
        ;@실사용 빼기 끝
        return res
    }
    ;@실사용 빼기 시작 - 실사용판: 기억한 값 베끼기·요약 줄(KeptToRun·Snap·Facts·FactClip·FactRect·StopFacts)
    ; [작업 시작 직전 읽기를 이번 작업 읽기로] 0.2.0 점검 csms-3 - F2 1부가 작업 시작(BeginMacro) 바로 뒤에 부름
    ;  - F2·Shift+F2는 CSMS 계약 목록을 작업 시작 직전에 읽어(시작 전 거절 때문) 0차 판정·멈춤에 그 읽기를 씀
    ;    -> 마지막 기억(kept)이 그 함수(name)면 시각을 작업 시작 시각으로, 엔진의 마지막 화면 읽기(이름표 tag)도 같게
    ;    -> 오류 파일 결정 읽기에 '(이번 작업 전 읽기)'가 붙지 않음 (그 표시는 앞 작업의 읽기가 남은 것을 가리려고 만든 것)
    ;  - 경과 '… 전'은 작업 시작부터로 보임 (실제 읽기는 시작 직전 - 차이는 시작 앞 화면 읽기 시간만큼) / 그 사이 다른 읽기가 있었으면 바꾸지 않음
    static KeptToRun(name, tag) {
        global MacroStartTick
        if (IsObject(this.kept) && this.kept.name == name && this.kept.tick < MacroStartTick)
            this.kept.tick := MacroStartTick
        try {
            if (UIAHelper.decTag == tag && UIAHelper.decTick && UIAHelper.decTick < MacroStartTick)
                UIAHelper.decTick := MacroStartTick
        }
    }
    ; 결과에서 요약에 쓸 값만 베낌 (Keep) - 읽기마다 부르므로 가볍게 (맨 위 값 + 위치 객체의 몇 값만, 화면 읽기 없음)
    ;  - 숫자·참거짓 -> 그대로 / 글자 -> 허용 키만 그대로, 나머지 { _len } / 배열 -> 같은 길이의 빈 배열 (항목은 베끼지 않음)
    ;  - 위치 객체(x,y,w,h) -> { x, y, w, h, _rect } + off·enabled·selected·expanded·hasText + value(허용 키만 그대로, 나머지 { _len }) - text 등 다른 칸은 베끼지 않음
    ;  - 요소 감싸개(ref·el)·스캔 목록(sc)·COM 값·함수 -> 건너뜀 / 그 밖 객체 -> { _bundle }
    static Snap(name, res) {
        if !IsObject(res)
            return (res is Number) ? res : { _len: StrLen(res) }
        if (res is Array) {
            a := [], a.Length := res.Length
            return a
        }
        allow := this.FactsAllow.Has(name) ? this.FactsAllow[name] : []
        out := {}
        for key, v in res.OwnProps() {
            if (key = "ref" || key = "el" || key = "sc")
                continue
            ok := false
            for x in allow
                if (x = key)
                    ok := true
            if (v is Number)
                out.%key% := v
            else if (v is String)
                out.%key% := ok ? v : { _len: StrLen(v) }
            else if (v is Array) {
                a := [], a.Length := v.Length
                out.%key% := a
            } else if (v is ComValue || v is UIAEl || v is UIAScan || v is Func)
                continue
            else if (v.HasOwnProp("x") && v.HasOwnProp("y") && v.HasOwnProp("w") && v.HasOwnProp("h")) {
                r := { x: v.x, y: v.y, w: v.w, h: v.h, _rect: true }
                for pk in ["off", "enabled", "selected", "expanded", "hasText"]
                    if (v.HasOwnProp(pk) && (v.%pk% is Number))
                        r.%pk% := v.%pk%
                if v.HasOwnProp("value")
                    r.value := ok ? (v.value "") : { _len: StrLen(v.value "") }
                out.%key% := r
            } else
                out.%key% := { _bundle: true }
        }
        return out
    }
    ; 요약 줄 (k = Keep 기록) -> 줄 배열 (한 줄 300자 안팎, 최대 4줄 - 넘치면 4번째 줄 뒤에 붙임)
    ;  - 숫자·참거짓 -> '키 n' / 위치 -> '키 있음(화면 안|밖 x,y wxh[, 사용 n][, 선택 n][, 펼침 n][, 글 있음 n][, 값 '…' 또는 값 (n자)])' (창 기준)
    ;  - 배열 -> '키 n개' / 그 밖 객체 -> '키 (묶음)' / 허용 글자 -> '키 '값''(20자에서 자름) / 허용 안 된 글자 -> '키 (n자)'
    static Facts(k) {
        if !IsObject(k)
            return []
        wx := 0, wy := 0   ; (창이 닫혔으면 0 - WinGetPos가 실패하면 출력 변수를 비우므로 따로 받아 넣음, 7.2.1)
        if (k.hwnd)
            try {
                WinGetPos(&fpx, &fpy, , , "ahk_id " k.hwnd)
                wx := fpx, wy := fpy
            }
        parts := [], res := k.res
        if (res is Array)
            parts.Push("결과 " res.Length "개")
        else if !IsObject(res)
            parts.Push("결과 " res)
        else if res.HasOwnProp("_len")
            parts.Push("결과 (" res._len "자)")
        else {
            for key, v in res.OwnProps() {
                if (v is Number)
                    parts.Push(key " " v)
                else if (v is String)
                    parts.Push(key " '" this.FactClip(v, (key = "loadingInfo") ? 260 : 20) "'")   ; loadingInfo는 후보 4개(하나 약 53자 + 구분)가 잘리지 않게 260자까지 (7.2.1 점검 R3)
                else if (v is Array)
                    parts.Push(key " " v.Length "개")
                else if v.HasOwnProp("_len")
                    parts.Push(key " (" v._len "자)")
                else if v.HasOwnProp("_rect")
                    parts.Push(this.FactRect(key, v, wx, wy))
                else
                    parts.Push(key " (묶음)")
            }
        }
        lines := [], cur := ""
        for p in parts {
            if (cur != "" && StrLen(cur) + StrLen(p) + 3 > 300)
                lines.Push(cur), cur := ""
            cur .= ((cur != "") ? " · " : "") p
        }
        if (cur != "")
            lines.Push(cur)
        while (lines.Length > 4) {
            last := lines.Pop()
            lines[lines.Length] .= " · " last
        }
        return lines
    }
    static FactClip(v, lim := 20) => (StrLen(v) > lim) ? SubStr(v, 1, lim) "…" : v
    static FactRect(key, v, wx, wy) {
        s := key " 있음(" (v.HasOwnProp("off") ? (v.off ? "화면 밖 " : "화면 안 ") : "") (v.x - wx) "," (v.y - wy) " " v.w "x" v.h
        for pr in [["enabled", "사용"], ["selected", "선택"], ["expanded", "펼침"], ["hasText", "글 있음"]] {
            pk := pr[1]
            if (!v.HasOwnProp(pk))
                continue
            pv := v.%pk%
            if !(pk == "expanded" && pv == -1)                  ; 펼침 -1 = 읽지 않음 (wantExpand 아님)
                s .= ", " pr[2] " " pv
        }
        if v.HasOwnProp("value")
            s .= IsObject(v.value) ? ", 값 (" v.value._len "자)" : ", 값 '" this.FactClip(v.value) "'"
        return s ")"
    }
    ; [파트 0] ErrDecisionLines가 바로 부름 (0.6.0 전반 점검 A7 - 예전 전역 훅 StopFactsFn) -> '해석: 이름 (얼마 전)[ (이번 작업 전 읽기)] | …' 줄 배열
    ;  - 점검 D1 (2026-10-26): 경과 시간은 FmtMs (7자리 ms는 MaskDigits에 가려짐) / 실행 중 작업의 시작 전 읽기면 '(이번 작업 전 읽기)'
    ;    (kept는 작업이 바뀌어도 지우지 않음 - F4처럼 Keep하는 읽기가 없는 작업의 멈춤에 앞 작업 읽기가 남는 것을 이 표시로 가림 / 작업 밖 기록이면 안 붙임)
    static StopFacts() {
        global MacroName, MacroStartTick
        k := this.kept
        if !IsObject(k)
            return ["해석: (이 실행에서 흐름 화면 읽기 결과 없음)"]
        lines := this.Facts(k)
        head := "해석: " k.name " (" FmtMs(A_TickCount - k.tick) " 전)" ((MacroName != "" && k.tick < MacroStartTick) ? " (이번 작업 전 읽기)" : "")
        if (!lines.Length)
            return [head]
        lines[1] := head " | " lines[1]
        Loop lines.Length - 1
            lines[A_Index + 1] := "  " lines[A_Index + 1]
        return lines
    }
    ;@실사용 빼기 끝
    ; [흐름이 추천 창을 직접 확인한 자리] F2 흐름이 IsRecommendModalOpen() == 1을 보고 recModalSeen을 켠 뒤 RecModalBlocks로 멈추는 곳 (점검 N1 2026-10-26)
    ;  - IsRecommendModalOpen은 Keep하지 않음 (예전에는 감시 타이머도 불렀음 - 0.6.0부터 F2 흐름 안에서만) -> 그대로 두면 해석 줄에 앞 Keep의 recModalSeen 0이 남아 멈춤 이유와 어긋남
    ;  - 흐름 자리에서만 이 함수로 켜고 그 판단을 한 번 기억 (타이머 길은 그대로 Keep하지 않음)
    static MarkRecModal() {
        this.recModalSeen := true
        this.Keep("IsRecommendModalOpen", { open: 1 }, { recModalSeen: 1 })   ;@실사용 빼기
    }
    ; 서랍 목록 결과(배열)는 상태 값과 함께 묶어 기억 (ScanDrawerTreeColumn - 행은 개수만, 이름은 적지 않음)
    static KeepTree(items) {
        this.Keep("ScanDrawerTreeColumn", { rows: items, scanOk: this.lastScanOk, treeMixed: this.treeMixed, treeScrolled: this.treeScrolled, recModalSeen: this.recModalSeen })   ;@실사용 빼기
        return items
    }

    ; ==========================================================
    ; F1: 소프트폰·고객 정보·CSMS
    ; ==========================================================
    ; [소프트폰 통화중 여부] 순수 UIA 판별 (창이 가려져 있어도 DOM 텍스트로 즉시 감지)
    ;    반환: 1 = 통화중 / 0 = 아님 / -1 = 판정 불가 (스캔 실패 - 1회 실패를 '통화 끝'으로 보지 않도록 구분, c48)
    ;    - status (선택): [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 같은 스캔에서 읽은 상태 글자
    ;      "대기" / "후처리" / "" (통화중·스캔 실패·못 찾음·애매함)
    ;      · 이름이 정확히 '대기' 또는 '후처리'인 글자 요소(50020)이면서 화면 안인 것만 셈 ('콜대기' 단추처럼 이름에 '대기'가 든 요소는 제외)
    ;      · 둘 중 하나만 보일 때만 그 값 (둘 다 보이면 상태 목록 등 다른 글자가 섞인 것일 수 있어 "" - 애매하면 판정하지 않음)
    ;      · 같은 스캔에 소프트폰 표지(이름에 '업무예약' 또는 '콜대기')가 있을 때만 그 값 (검토 지적 2026-10-22)
    ;        -> 소프트폰 창에 다른 탭(세일즈포스 등)이 앞에 있으면 그 페이지의 '후처리' 글자를 소프트폰 상태로 보지 않음 (크롬은 앞 탭만 읽힘)
    ;    - v7 (결정 c35 빼기): 센 개수를 로그용 정적 값에 남기던 것을 뺌
    ;    - 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 w-1 B): 조건을 '이름 있는 요소 전부' 대신
    ;      '이름에 통화중·전화끊기·업무예약·대기·후처리가 든 요소'로 (UIAHelper.CondNameHas - '콜대기'는 '대기'에 듦) / 판정 루프(SoftCallJudge)는 그대로
    ;      · 판정에 쓰는 요소는 모두 이 다섯 낱말 중 하나를 품음 (통화중·전화끊기 -> 1 / 업무예약·콜대기 -> 표지 / 다듬은 이름 '대기'·'후처리' -> 상태) + 문서 순서 그대로 -> 판정이 같음
    ;      · 받는 요소가 보통 5개 밑이라 엔진이 단추 확인(FindFirst)을 한 번 더 함 / 단추도 없으면 지금 조건(이름 있는 요소)으로 수를 세어
    ;        찬 화면·빈 화면(-1)을 지금 조건으로 읽던 0.11.0과 같게 정함 (Scan 다섯째 인자 - 점검 nr-1: 예전 초안은 그 화면에서 0이 -1로 바뀌었음)
    ;      · 이름 일부 일치를 못 쓰면 지금 조건 (c33 예외 - 메인이 정함, UIAHelper.CondNameHas 머리)
    ;      · [견주기 - 두 판 모두] 작업 밖에서 ① 처음 20번 ② 좁힌 판정·상태 글자가 바뀐 틱(대기 -> 통화중·후처리 등) ③ 좁힌 읽기 120번마다(콜대기 약 1분) 한 번
    ;        지금 조건으로도 읽어 견줌 -> 다르면 이 실행 동안 지금 조건 (SoftNarrowCompare - 점검 g-1: 실사용판에도 되돌리기를 남기고 로그만 뺌)
    ;        무게: 견준 틱만 읽기 2번 (콜대기 한 번에 처음 20번 + 판정이 바뀔 때 3~4번 + 1분에 1번 - 나머지 틱은 좁힌 읽기 1번)
    static softNarrowOff := false   ; 0.12.0 좁힌 읽기를 끔 (견주기에서 판정이 다름 - 이 실행 동안)
    static softCmp := { n: 0, calls: 0, last: "", same: 0, diff: 0, el: 0, elN: 0, elMax: 0, fail: 0, small: 0, recount: 0, doc: 0, wake: 0, full: 0, fullN: 0 }   ; 견주기 셈 (숫자만 - NarrowCmpAdd)
    static IsSoftphoneInCall(softHwnd, &status := "") {
        global IsMacroRunning
        status := ""
        nc := this.softNarrowOff ? 0 : UIAHelper.CondNameHas("통화중", "전화끊기", "업무예약", "대기", "후처리")
        sc := UIAHelper.Scan(softHwnd, nc ? nc : UIAHelper.CondNameNotEmpty(), "통화확인", "base", nc ? UIAHelper.CondNameNotEmpty() : 0)   ; (다섯째: 찬 화면 판정은 지금 조건으로 - 점검 nr-1)
        r := this.SoftCallJudge(sc, &status)
        if (nc && !IsMacroRunning) {
            c := this.softCmp, c.calls += 1, key := r "|" status
            if (c.n < 20 || key != c.last || Mod(c.calls, 120) == 0)
                r := this.SoftNarrowCompare(softHwnd, r, &status, sc.n, UIAHelper.lastWay)
            c.last := key
        }
        return r
    }
    ; [통화중 판정 루프] 0.12.0: IsSoftphoneInCall에서 뗌 (글자 그대로 - 좁힌 읽기·지금 조건 읽기가 함께 씀)
    static SoftCallJudge(sc, &status) {
        status := ""
        if !sc.ok
            return (sc.n == 0) ? 0 : -1                           ; [c48] 정상인데 이름 있는 요소 없음 = 아님 / 읽기 실패 = 판정 불가
        waitN := 0, afterN := 0, softMark := false
        for el in sc {
            name := el.Name
            if (InStr(name, "통화중") || InStr(name, "전화끊기"))
                return 1                                         ; status는 "" 그대로 (v6와 같음)
            if (!softMark && (InStr(name, "업무예약") || InStr(name, "콜대기")))
                softMark := true
            if (StrLen(name) <= 10) {   ; 상태 글자 후보만 정리해 비교 (긴 이름은 건너뜀 - 스캔 시간 그대로)
                st := Trim(StrReplace(name, Chr(0xA0), " "), " `t`r`n")
                if ((st == "대기" || st == "후처리") && el.CT == 50020 && !el.Off)
                    (st == "대기") ? waitN++ : afterN++
            }
        }
        if (softMark)
            status := (waitN && !afterN) ? "대기" : (afterN && !waitN) ? "후처리" : ""
        return 0
    }
    ; [통화확인 견주기] 같은 틱에 지금 조건으로 한 번 더 읽어(이름표 '통화확인(비교)') 판정·상태 글자가 같은지 셈 -> 다르면 이 실행 동안 지금 조건 + 이번은 지금 조건 판정을 씀
    ;  - 두 읽기 사이에 화면이 바뀌어도 '다름'이 됨 (그러면 좁힌 읽기를 끌 뿐 - 안전한 쪽) / 로그는 판정 숫자·고정 낱말·개수만 (전체판만 - 실사용판은 로그 줄만 빠짐)
    static SoftNarrowCompare(softHwnd, rN, &status, nN, wayN) {
        stN := status, stF := ""
        scF := UIAHelper.Scan(softHwnd, UIAHelper.CondNameNotEmpty(), "통화확인(비교)")
        rF := this.SoftCallJudge(scF, &stF)
        same := (rN == rF && stN == stF)
        c := this.NarrowCmpAdd(this.softCmp, same, nN, wayN, scF.n)
        if (!same) {
            this.softNarrowOff := true
            Log("UIA  통화확인 좁힌 읽기 판정이 지금 조건과 다름 (" c.n "번째 견주기 - 좁힘 " rN "·'" stN "' / 지금 " rF "·'" stF "') -> 이 실행 동안 지금 조건으로 읽음")   ;@실사용 빼기
            status := stF
            return rF
        }
        if (c.n == 20)   ;@실사용 빼기
            Log("UIA  통화확인 좁힌 읽기 견주기 20번 (처음 20번 두 조건으로 함께 읽음 - 그 뒤는 판정이 바뀐 틱·1분에 한 번): " this.NarrowCmpText(c))   ;@실사용 빼기
        return rN
    }
    ; [견주기 한 번 더하기] 순수 (t3 NR) - same: 판정 같음 / nN: 좁힌 읽기 요소 수(-1 읽기 실패) / wayN: 그 읽기가 간 길(UIAHelper.lastWay) / nF: 지금 조건 읽기 요소 수
    static NarrowCmpAdd(c, same, nN, wayN, nF) {
        c.n += 1
        if (same)
            c.same += 1
        else
            c.diff += 1
        if (nN >= 0) {
            c.el += nN, c.elN += 1
            if (nN > c.elMax)
                c.elMax := nN
        } else
            c.fail += 1
        if (wayN >= 1 && wayN <= 4)
            c.small += 1
        if (wayN == 4)
            c.recount += 1
        if (wayN == 2)
            c.doc += 1
        if (wayN == 3)
            c.wake += 1
        if (nF >= 0)
            c.full += nF, c.fullN += 1
        return c
    }
    static NarrowCmpText(c) {
        return "같음 " c.same " · 다름 " c.diff " · 좁힌 읽기 요소 평균 " (c.elN ? Round(c.el / c.elN) : "-") " 최대 " c.elMax " · 읽기 실패 " c.fail "번"
            . " (5개 밑이라 단추 확인 " c.small "번 · 그중 다시 셈 " c.recount "번 · 웹 문서 " c.doc "번 · 깨우기 " c.wake "번) · 지금 조건 요소 평균 " (c.fullN ? Round(c.full / c.fullN) : "-")
    }

    ; [소프트폰 업무예약 확인 + 콜대기 누르기] (design_review B9 합친 초안 - 반환은 f1 객체, 뼈대는 UIA-v2 ②, 누르기는 엔진 ClickElement 하나로)
    ;  - 창 활성화·마우스 없이 백그라운드 (SafeClick의 '앞 창이 크롬' 확인은 안 탐 - F1은 사용자가 다른 창을 보던 중에도 소프트폰을 누르는 기능)
    ;    누르는 동작 자체는 SafeClick과 같은 엔진 입구(UIAHelper.ClickElement -> ClickAction, 동작 1개만 - c36 note '클릭 엔진 하나로')
    ;  - 같은 스캔에서 '통화중'·'전화끊기'가 보이면 아무것도 누르지 않음 (r 2 - 안전장치 #48)
    ;  - #36b (2026-10-23 결정): 업무예약 체크 칸이 없으면(글자만 보여도) 콜대기를 누르기 전에 멈춤 (예전: 라벨만 누름 / 콜대기만 누르고 계속)
    ;  - #36 (2026-10-23 결정): 1번 누른 뒤 1.5초(x 대기배율) 안에 체크가 확인 안 되면 다시 누르지 않고 멈춤
    ;    (예전: 판정 불가면 0.2초 뒤 다시 읽기(w50) / Toggle 실패면 Invoke / 라벨 다시 누르기 + 0.3초·1초·0.2초(w51·w52) - 모두 뺌)
    ;    (Toggle 직후 Invoke를 연달아 보내면 다시 해제됨 - v6 실측 / ClickAction은 동작 1개만 보냄)
    ;  - 체크 상태는 실시간으로 읽음 (누른 뒤 같은 요소를 다시 확인 - UIA-v2 ① 캐시를 쓰지 않음)
    ;  - 반환 { r, why, reservePressed }
    ;    r: 2 통화중 / 1 업무예약 켜짐 + 콜대기 누름 / -1 업무예약 켜짐, 콜대기 단추 없음·못 누름 / 0 멈춤 (why - 고정 낱말, 고객 정보 없음)
    ;    reservePressed: 업무예약 체크 칸을 눌렀는지 (멈춤 안내의 '이미 끝난 일')
    ;  - 첫 읽기 재시도 없음 (결정 c80 - 아무것도 누르기 전이라 F1을 다시 누르면 됨) / 콜대기를 누른 뒤 고정 대기 없음 (이후는 통화 연결 감시뿐)
    static SoftphoneReserveAndCallWait(softHwnd) {
        global IsMacroRunning
        res := { r: 0, why: "", reservePressed: false }
        sc := UIAHelper.Scan(softHwnd, UIAHelper.CondNameNotEmpty(), "소프트폰")
        if !sc.ok {
            res.why := (sc.n == 0) ? "소프트폰에서 이름 있는 요소를 찾지 못함" : "소프트폰 화면을 읽지 못함"
            return this.Keep("SoftphoneReserveAndCallWait", res)
        }
        chk := 0, btn := 0, txtFound := false
        for el in sc {
            name := el.Name
            if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
                res.r := 2                                       ; 통화중 -> 아무것도 누르지 않음 (c48 안전장치)
                return this.Keep("SoftphoneReserveAndCallWait", res)
            }
            if InStr(name, "업무예약") {
                ct := el.CT
                if (ct == 50002 && !chk)
                    chk := el                                    ; 체크박스
                else if (ct == 50020)
                    txtFound := true                             ; 라벨 글자 (누르지 않음 - 멈춤 이유 구분용)
            } else if (!btn && InStr(name, "콜대기") && el.CT == 50000)
                btn := el                                        ; 콜대기 단추
        }
        if (!chk && !txtFound && !btn) {
            res.why := "소프트폰에서 '업무예약'·'콜대기'를 찾지 못함"
            return this.Keep("SoftphoneReserveAndCallWait", res)
        }
        ; (1) 업무예약: 켜져 있으면 그대로 / 꺼져 있으면 1번 누르고 1.5초 안에 켜졌는지 확인 / 그 밖은 멈춤 (SoftReservePlan)
        plan := SoftReservePlan(chk ? true : false, txtFound, chk ? UIAHelper.GetToggleState(chk, true) : -1)
        if (plan == "press") {
            how := UIAHelper.ClickElement(chk, 0, 0)   ; (7.0.3 정리: 체크 칸·단추는 그 요소에 바로 누르는 종류라 점·이유 값을 쓰지 않음 - 영역 읽기 뺌)
            res.reservePressed := (how != "")
            Log("SOFT 업무예약 체크 누름 (" (how != "" ? how : "누를 동작 없음") ")")   ; 업무 PC 확인용: 어느 동작으로 눌렀는지 (이름·값 없음 - design_uia 7장 M3)
            if (how == "")
                plan := "'업무예약' 체크 칸에 누를 동작이 없음"
            else if WaitUntil(() => UIAHelper.GetToggleState(chk, true) == 1, WaitMs(1500), 100)   ; 누른 뒤 확인은 반드시 실시간
                plan := "pass"
            else
                plan := IsMacroRunning ? "'업무예약' 체크 확인 안 됨 (누른 뒤 1.5초)" : "중지됨"
        }
        if (plan != "pass") {
            res.why := plan
            return this.Keep("SoftphoneReserveAndCallWait", res)
        }
        ; (2) 콜대기 단추 (누른 뒤 대기 없음 - 이후는 0.5초 주기 감시뿐 - 0.12.0, 예전 0.2초)
        if (btn) {
            res.r := (UIAHelper.ClickElement(btn, 0, 0) != "") ? 1 : -1
        } else
            res.r := -1
        return this.Keep("SoftphoneReserveAndCallWait", res)   ; chk·btn·sc는 함수가 끝나며 저절로 놓임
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

    ; [F1 고객정보 읽기] 세일즈포스 1번 탭 고객정보(인입번호/고객명/ARS구분) 무클립보드 초고속 UIA 추출
    ;    - 웹페이지 전체 복사(Ctrl+A -> Ctrl+C) 없이 UIA DOM 요소들에서 직접 추출
    ;    - v7 (결정 c37 - 2026-10-23, design_uia 3.3 + design_f1 3-8 + q_answers Q4): 화면 안 요소만 씀
    ;      (예전: 화면 밖 값·창 제목을 보조값으로 씀 - 콘솔에 숨은 이전 고객 워크스페이스 값이 섞일 수 있었음 / 화면 밖 번호·문구 표시 필드 뺌)
    ;      고객명 2순위는 '선택된' 워크스페이스 탭 '콜센터-이름' 또는 화면 안 제목 항목 '콜센터 | 이름 |' (Q4 답 (나): 화면 안 값이라 남김)
    ;    - verified: 고객명 위 빨간 안내 문구 "ARS를 통해 이름 및 전화번호가 확인된 고객입니다." 가 '화면에 보이면' true
    ;    - arsNameY: 화면에 보이는 인입정보 "ARS 이름 일치여부(인입) : Y" 이면 true (안내 문구가 늦게 뜰 때 기다릴지 판단용)
    ;    - arsSeen: 'ARS 구분' 항목은 있는데 값이 원래 비어 있음 (값이 아직 안 그려진 것과 구분 - F1이 ARS 구분을 기다리지 않도록)
    ;    - nameSrc: 고객명을 어디서 읽었는지 "인사말" / "탭" / "제목" / "" (로그용 고정 낱말 - design_f1 3-8, 제목은 Q4로 더함)
    ;    - 반환 { phone, name, nameSrc, ars, arsSeen, verified, arsNameY }
    static ExtractCustomerInfo(chromeHwnd) {
        res := { ok: false, phone: "", name: "", nameSrc: "", ars: "", arsSeen: false, verified: false, arsNameY: false }   ; ok: 0.5.0 점검 v50-k2 (읽기 성공 - Shift+F1 카드 모드)
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondNameNotEmpty(), "F1정보")
        if !sc.ok
            return res
        res.ok := true
        fallbackName := "", fallbackSrc := ""
        for el in sc {
            txt := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")   ; NBSP(&nbsp;)를 일반 공백으로 정규화
            if (txt == "")
                continue
            ; [c37] 화면 밖(IsOffscreen) 요소의 값은 쓰지 않음 - 화면밖 확인은 v6처럼 글이 맞은 요소에서만 (캐시 값이라 추가 왕복 없음)
            ; (1) 인입번호: [목록 항목] " 인입번호 : 010-9285-8012 "
            if (res.phone == "" && InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP)) {
                if !el.Off
                    res.phone := RegExReplace(mP[1], "\D", "")
            }
            ; (2) ARS 구분: [목록 항목] " ARS 구분 : 렌탈해지 " (값 글자에서 콜론 제외 - 값이 비어 있는 " ARS 구분 : "에서 ':'를 읽던 문제 방지)
            if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*([^\s\r\n:：]+)", &mA)) {
                if !el.Off
                    res.ars := Trim(mA[1])
            } else if (res.ars == "" && InStr(txt, "ARS") && RegExMatch(txt, "ARS\s*구분\s*[:：]?\s*$")) {
                if !el.Off
                    res.arsSeen := true                          ; 'ARS 구분' 항목은 있는데 값이 비어 있음 (원래 빈 고객)
            }
            ; (2-1) ARS 본인확인 안내 문구: [텍스트] (확인된 고객만 이 문구가 보임 -> HUD 인입 줄 '이름(확인)' / 확인되지 않은 고객은 이름만 - 7.7.x까지는 업무.txt 첫 줄에도)
            if (!res.verified && this.IsArsVerifiedText(txt) && !el.Off)
                res.verified := true
            ; (2-2) ARS 이름 일치여부: [목록 항목] " ARS 이름 일치여부(인입) : Y " (확인되지 않은 고객은 값이 비어 있음)
            if (!res.arsNameY && InStr(txt, "일치") && RegExMatch(txt, "ARS\s*이름\s*일치\s*여부[^:：]*[:：]\s*(\S*)", &mM)
                && StrUpper(mM[1]) == "Y" && !el.Off)
                res.arsNameY := true
            ; (3) 고객명 1순위: [텍스트(50020)] "김지원 고객님 " (또는 "김지원 고객님 안녕하세요") - 텍스트 요소만 인정
            if (res.name == "" && InStr(txt, "고객님") && el.CT == 50020) {
                cand := ""
                if RegExMatch(txt, "^([^\s\r\n,*]+)\s+고객님(?:\s*안녕하세요)?$", &mN)
                    cand := Trim(mN[1])
                else if (InStr(txt, "안녕하세요") && RegExMatch(txt, "([^\s\r\n,*]+)\s*고객님\s*안녕하세요", &mN2))
                    cand := Trim(mN2[1])
                if (cand != "" && !el.Off)
                    res.name := cand, res.nameSrc := "인사말"
            }
            ; (4) 고객명 2순위(DOM 백업): '현재 선택된' 워크스페이스 탭 항목(50019) "콜센터-김춘우" 또는 화면에 보이는 제목 항목("콜센터 | 김춘우 |")
            ;     (선택되지 않은 이전 고객 탭 및 그 하위 텍스트/닫기 단추 등은 사용하지 않음 / 탭 선택 상태는 실시간 - 이 이름의 탭에서만 읽어 몇 개뿐)
            if (fallbackName == "" && InStr(txt, "콜센터")) {
                if (InStr(txt, "콜센터-") && RegExMatch(txt, "콜센터-([^\s|/]+)", &mTab)) {
                    if (el.CT == 50019 && UIAHelper.GetSelectedState(el) == 1)
                        fallbackName := Trim(mTab[1]), fallbackSrc := "탭"
                } else if (InStr(txt, "콜센터 |") && RegExMatch(txt, "콜센터\s*\|\s*([^\s|]+)", &mTitleItem)) {
                    if !el.Off
                        fallbackName := Trim(mTitleItem[1]), fallbackSrc := "제목"
                }
            }
            ; 안내 문구까지 찾았을 때만 조기 종료 (미확인 고객은 문구가 없으므로 끝까지 확인)
            if (res.phone != "" && (res.ars != "" || res.arsSeen) && res.name != "" && res.verified)
                break
        }
        ; [c37] 화면 밖 값·창 제목(3순위)으로 채우던 보조 길은 뺌 (예전: 인입번호를 화면 밖에서 가져오면 화면 밖 이름·ARS도 합침)
        if (res.name == "" && fallbackName != "")
            res.name := fallbackName, res.nameSrc := fallbackSrc
        return res
    }

    ; [재확인용 인입번호만 읽기] 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 w-3 A)
    ;  - 직전 고객 화면 재확인(StalePhoneRecheckTick)이 틱마다 부름: 이름에 '인입번호'가 든 요소만 받아(UIAHelper.CondNameHas) 번호만 봄
    ;    (예전: 틱마다 상담 화면의 이름 있는 요소 전부를 읽는 ExtractCustomerInfo - 새 번호가 보인 틱에만 그것을 한 번 더 읽어 preInfo로 넘김)
    ;  - 번호 규칙은 ExtractCustomerInfo (1) 그대로: 글 다듬기(NBSP·앞뒤 빈칸) · 정규식 · 문서 순서 첫 일치 · 화면 밖이면 다음 일치로
    ;  - 반환 { ok, phone, full } / 0 = 좁힌 조건을 못 씀 (이름 일부 일치를 못 씀·끔 - 호출부가 지금처럼 전체 읽기, c33 예외 - 메인이 정함)
    ;    · full: 견주기(PhoneNarrowCompare)에서 읽은 ExtractCustomerInfo 결과 (그 밖 0) - 번호가 다르면 전체 읽기 번호를 phone에 씀
    ;  - [견주기 - 두 판 모두] 작업 밖에서 ① 처음 20번 ② 좁힌 번호가 바뀐 틱 ③ 좁힌 읽기 10번마다(재확인 약 5초) 한 번 ExtractCustomerInfo로도 읽어 번호를 견줌
    ;    -> 다르면 이 실행 동안 지금 조건 (점검 g-1: 실사용판에도 되돌리기를 남기고 로그만 뺌 / 무게: 견준 틱만 전체 읽기 1번 더 - 그 결과는 preInfo로 다시 씀)
    static phoneNarrowOff := false   ; 0.12.0 좁힌 읽기를 끔 (견주기에서 번호가 다름 - 이 실행 동안)
    static phoneCmp := { n: 0, calls: 0, last: "", same: 0, diff: 0, el: 0, elN: 0, elMax: 0, fail: 0, small: 0, recount: 0, doc: 0, wake: 0, full: 0, fullN: 0 }   ; 견주기 셈 (숫자만)
    static ScanIncomingPhone(chromeHwnd) {
        global IsMacroRunning
        if (this.phoneNarrowOff || !(c := UIAHelper.CondNameHas("인입번호")))
            return 0
        res := { ok: false, phone: "", full: 0 }
        sc := UIAHelper.Scan(chromeHwnd, c, "재확인번호", "base", UIAHelper.CondNameNotEmpty())   ; (다섯째: 찬 화면 판정은 ExtractCustomerInfo의 지금 조건으로 - 점검 nr-1)
        if (sc.n >= 0) {
            res.ok := true
            for el in sc {
                txt := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")   ; (ExtractCustomerInfo와 같은 다듬기)
                if (InStr(txt, "인입번호") && RegExMatch(txt, "인입번호\s*[:：]?\s*([0-9\-]+)", &mP) && !el.Off) {
                    res.phone := RegExReplace(mP[1], "\D", "")
                    break
                }
            }
        }
        if (!IsMacroRunning) {
            pc := this.phoneCmp, pc.calls += 1, key := res.phone
            if (pc.n < 20 || key != pc.last || Mod(pc.calls, 10) == 0)
                this.PhoneNarrowCompare(chromeHwnd, res, sc.n, UIAHelper.lastWay)
            pc.last := key
        }
        return res
    }
    ; [재확인번호 견주기] 같은 틱에 ExtractCustomerInfo로도 읽어 번호가 같은지 셈 (res.full에 담아 호출부가 다시 읽지 않게) -> 다르면 이 실행 동안 지금 조건 + 이번은 전체 읽기 번호
    ;  - 로그는 같음·다름 수와 자리 수만 (번호 글자는 남기지 않음 - 전체판만, 실사용판은 로그 줄만 빠짐)
    static PhoneNarrowCompare(chromeHwnd, res, nN, wayN) {
        full := this.ExtractCustomerInfo(chromeHwnd)
        res.full := full
        same := (res.phone == full.phone)
        pc := this.NarrowCmpAdd(this.phoneCmp, same, nN, wayN, UIAHelper.lastLen)
        if (!same) {
            this.phoneNarrowOff := true
            Log("UIA  재확인번호 좁힌 읽기 번호가 지금 조건과 다름 (" pc.n "번째 견주기 - 좁힘 " StrLen(res.phone) "자리 / 지금 " StrLen(full.phone) "자리) -> 이 실행 동안 지금 조건으로 읽음")   ;@실사용 빼기
            res.phone := full.phone
        }
        if (same && pc.n == 20)   ;@실사용 빼기
            Log("UIA  재확인번호 좁힌 읽기 견주기 20번 (처음 20번 두 조건으로 함께 읽음 - 그 뒤는 번호가 바뀐 틱·10번에 한 번): " this.NarrowCmpText(pc))   ;@실사용 빼기
    }

    ; [연락처 카드 '전화번호1' 번호] 0.5.0 D (사용자 2026-11-06 '다른 곳에서 Shift+F1을 하면 셀포스 창으로 가서 지금 보내준 곳에 있는 전화번호 기준으로 HUD에 입력하고 CSMS도 그 번호로 조회'
    ;   / '전화번호1 전화번호2 이렇게 있는데 전화번호1로 조회하면 됨') - 상담 화면(1번 탭) 한 번 읽어 판정 (ContactCardPick)
    ;  - 실측 업무 PC 2026-11-06 15:18:50 uia_test F10: 하이퍼링크 [50005] 이름 '전화하려면 클릭 ***-****-****'(하이픈 꼴 번호) 창 기준 49,539 110x20, 화면 밖 0
    ;    / 패턴 Invoke·Value·LegacyIAccessible (기본 동작 '점프'), 값 'javascript:void(*)'
    ;    / 15:30:27·15:30:39 (다른 고객, 카드 536x414): 전화번호1 링크 화면 41,463 110x20 · 다른 번호 308,463 109x20 (두 칸 배치 - 같은 줄 왼쪽·오른쪽 칸, 부모2 244x42·243x42)
    ;    / 부모 1단계 slds-form-element__static 220x20 > 2단계 slds-form-element slds-form-element_readonly 244x42 > 3단계 'slds-card cSC_ContactCard' 536x394
    ;  - 이 링크는 절대 누르거나 Invoke하지 않음 (누르면 전화가 걸림) - 이름에서 번호(숫자)만 읽음
    ;  - 칸 제목('전화번호1') = 텍스트 [50020] (업무 PC 실측 2026-11-06 15:36:40 - ContactCardPick 머리) / 찾기는 종류를 묶지 않고 이름으로 (링크·단추는 뺌)
    ;  - 반환 ContactCardPick 결과 + ok (읽기 실패면 why '화면 읽기 실패') / 결정 읽기에는 개수·이유만 (번호는 Keep에 넣지 않음)
    static ScanContactCardPhone(hwnd) {
        titles := [], links := []
        sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50005, 50020, 50026, 50025), "연락처카드")
        if !sc.ok {
            this.Keep("ScanContactCardPhone", { ok: false, why: "화면 읽기 실패", titleN: 0, linkN: 0, pairN: 0 })
            return { ok: false, phone: "", why: "화면 읽기 실패", titleN: 0, linkN: 0, pairN: 0 }
        }
        for el in sc {
            ct := el.CT, nm := Trim(el.Name)
            isLink := (ct == 50005 && InStr(nm, "전화하려면 클릭") == 1)
            if (!isLink && (ct == 50005 || nm != "전화번호1"))
                continue
            if (el.Off)
                continue
            rc := el.Rect
            if (rc.w <= 0 || rc.h <= 0)
                continue
            b := { x: rc.x, y: rc.y, w: rc.w, h: rc.h, cx: rc.cx, cy: rc.cy }
            if (isLink) {
                b.num := RegExReplace(nm, "\D")
                if (b.num != "")
                    links.Push(b)
            } else
                titles.Push(b)
        }
        r := ContactCardPick(titles, links)
        r.ok := true
        this.Keep("ScanContactCardPhone", { ok: true, found: (r.phone != ""), why: r.why, titleN: r.titleN, linkN: r.linkN, pairN: r.pairN })
        return r
    }
    ; [CSMS '구독 청약 내역조회' 화면 읽기] 0.5.0 (사용자 2026-11-06 - CSMS 조회가 계약자·실사용자 모두 결과 없음일 때 추가 조회) - 한 번 읽음 (클릭·입력 없음)
    ;  - 0.7.0 (사용자 2026-11-09 '조회만 하고 뜨는지 안 뜨는지까지는 하지 마'): 결과(건수·결과 칸)는 읽지 않음 - 탭·칸·'조회' 단추만
    ;  - 업무 PC 실측 2026-11-06 14:46~15:00 (uia_test F10·Ctrl+F9 - scratchpad measure_050):
    ;    · 하단 탭 줄 (MuiTab role=tab, 창 기준 y 1008): '고객 통합 관리' @7,1008 127x32 / '구독 청약 내역조회'(10자) @131,1008 149x32 - SelectionItem, 선택 상태 노출
    ;    · 등록일자: 글 '등록일자' @1057,234 / 같은 줄 오른쪽 편집칸 2개 - 이름 'YYYY.MM.DD' (시작 @1125,225 93x32 · 끝 @1240,225) 값 '****.**.**' (점 꼴) - 시작 = 가장 왼쪽
    ;    · 휴대폰번호(계약자): 글 '휴대폰번호(계약자)' @1103,375 54x28 / 같은 줄 오른쪽 첫 편집칸 이름 '입력하세요'(마침표 없음 - CSMS 고객 통합 관리는 '입력하세요.') @1183,380
    ;    · '조회' 단추 [50000] @1830,251 56x32 (Invoke) / 왼쪽 '초기화' @1761,251 - 이름이 정확히 '조회'인 단추만
    ;    · (참고 - 0.7.0부터 읽지 않음) 결과 건수: 글 '총'·숫자·'건' 따로 된 글 셋 @135~160,539 / 결과 줄 = 'rg-data-cell' 표 칸 (결과 없음 화면에는 0개)
    ;    · 앞에 있는 하단 탭 화면만 읽힘 (다른 탭 화면의 칸은 화면 읽기에 없음 - 실측)
    ;  - 반환 { ok, tab(청약 탭), tabSel, mainTab('고객 통합 관리' 탭), date(등록일자 시작 칸), phoneIn(휴대폰번호(계약자) 칸), btn('조회' - 정확히 1개일 때), btnN }
    ;    - 못 찾은 칸은 0
    static ScanCsmsSubscribe(chromeHwnd) {
        res := { ok: false, tab: 0, tabSel: -1, mainTab: 0, date: 0, phoneIn: 0, btn: 0, btnN: 0 }
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50019, 50004, 50000, 50020), "CSMS청약")   ; (0.7.0: 결과 표 칸 50029는 읽지 않음)
        if !sc.ok
            return this.Keep("ScanCsmsSubscribe", res)
        res.ok := true
        texts := [], edits := [], btns := []
        for el in sc {
            ct := el.CT
            nm := Trim(el.Name)
            if (ct == 50020 && (nm == "" || StrLen(nm) > 20))   ; 라벨 글만 (긴 글은 위치를 읽지 않음)
                continue
            rc := el.Rect
            if (rc.w <= 0 || rc.h <= 0 || el.Off)
                continue
            if (ct == 50019) {
                if (nm == "구독 청약 내역조회" && (!res.tab || rc.cy > res.tab.cy))
                    res.tab := rc
                else if (nm == "고객 통합 관리" && (!res.mainTab || rc.cy > res.mainTab.cy))
                    res.mainTab := rc
            } else if (ct == 50020)
                texts.Push({ t: nm, x: rc.x, y: rc.y, w: rc.w, h: rc.h, cx: rc.cx, cy: rc.cy })
            else if (ct == 50004)
                edits.Push({ t: nm, rc: rc })
            else if (ct == 50000 && nm == "조회")
                btns.Push(rc)
        }
        if (res.tab)
            res.tabSel := UIAHelper.GetSelectedState(res.tab.ref)
        res.btnN := btns.Length
        res.btn := (btns.Length == 1) ? btns[1] : 0
        SameRowRight(lab, wantName) {                        ; 라벨과 같은 줄(세로 가운데 15px 안)·라벨 오른쪽 끝보다 오른쪽 편집칸 가운데 가장 왼쪽 (wantName "" = 이름 상관없음)
            best := 0
            for ed in edits
                if ((wantName == "" || ed.t == wantName) && Abs(ed.rc.cy - lab.cy) <= 15 && ed.rc.x >= lab.x + lab.w - 2 && (!best || ed.rc.x < best.x))
                    best := ed.rc
            return best
        }
        for tx in texts {
            if (tx.t == "등록일자" && !res.date)
                res.date := SameRowRight(tx, "YYYY.MM.DD")
            else if (tx.t == "휴대폰번호(계약자)" && !res.phoneIn)
                res.phoneIn := SameRowRight(tx, "")
        }
        return this.Keep("ScanCsmsSubscribe", res)
    }

    ; [CSMS 읽기 좁힌 조건] 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 c-1-2·c-6-1)
    ;  - 이름 일부 일치(UIAHelper.CondNameHas - 처음 한 번 자가 확인)를 못 쓰면 지금 조건 그대로 (c33 예외 - 메인이 정함)
    ;  - CondCsmsResult (ScanCsmsResult): 표 칸 50029 전부 OR (묶음 50026 AND 이름에 휴대폰번호·전화번호·주소)
    ;    · 묶음은 루프 맨 앞 갈래에서만 쓰고 바로 넘어감 - 그 갈래의 정규식이 모두 '^(휴대폰번호|전화번호|주소)'로 시작하는 이름만 봄 -> 일부 일치가 상위 집합 (문서 순서 그대로라 서명 sGrp도 같음)
    ;    · 빠지는 것: 이름 없는 MUI·표 껍데기 묶음 (조사 어림 약 80~110개 - 업무 PC 2026-10-26 Ctrl+F9) / GridOwnerMark는 같은 sc를 다시 열거해 번호가 맞음
    ;  - CondCsmsSearch (ScanCsmsPhoneSearch): (50004 AND '입력하세요.') OR (50000 AND '조회') OR (50019 AND '고객 통합 관리') OR 50003 전부
    ;    · 코드가 Trim(이름) == 낱말로 다시 거르고, 콤보는 지금처럼 모두 받아 클래스로 거름 -> 같은 결과 ('상세조회' 같은 단추도 받지만 코드가 걸러 냄)
    ;  - &full (점검 nr-1): 좁힌 조건을 돌려줄 때 지금 조건 (Scan 다섯째 인자 - 찬 화면 판정을 0.11.0과 같게) / 지금 조건을 돌려줄 때 0
    static CondCsmsResult(&full := 0) {
        full := 0
        h := UIAHelper.CondNameHas("휴대폰번호", "전화번호", "주소")
        c := h ? UIAHelper.CondOr(UIAHelper.CondCT(50029), UIAHelper.CondAnd(UIAHelper.CondCT(50026), h)) : 0
        if (c)
            full := UIAHelper.CondCT(50029, 50026)
        return c ? c : UIAHelper.CondCT(50029, 50026)
    }
    static CondCsmsSearch(&full := 0) {
        full := 0
        a := UIAHelper.CondNameHas("입력하세요."), b := UIAHelper.CondNameHas("조회"), t := UIAHelper.CondNameHas("고객 통합 관리")
        c := (a && b && t) ? UIAHelper.CondOr(UIAHelper.CondAnd(UIAHelper.CondCT(50004), a), UIAHelper.CondAnd(UIAHelper.CondCT(50000), b)
            , UIAHelper.CondAnd(UIAHelper.CondCT(50019), t), UIAHelper.CondCT(50003)) : 0
        if (c)
            full := UIAHelper.CondCT(50004, 50000, 50019, 50003)
        return c ? c : UIAHelper.CondCT(50004, 50000, 50019, 50003)
    }

    ; [F1 마무리] 2번 탭(CSMS) 화면에서 하단 '고객 통합 관리' 탭 + 전화번호 입력칸 + '조회' 단추 찾기 (화면에 보이는 것만)
    ;      - 하단 탭: 이름 '고객 통합 관리' 탭(50019, MUI 탭) - 여럿이면 가장 아래 것 / 선택 상태(1 선택 / 0 아님 / -1 판정 불가)도 읽음
    ;        (업무 PC 실측 2026-10-21: -1,1000 127x32 화면 맨 아래, 선택=1 + aria selected=true)
    ;      - 입력칸: 이름 '입력하세요.' 편집칸(50004, MUI 입력칸) / 단추: 이름 '조회'(50000)
    ;      - 입력칸·단추 짝: 같은 줄(세로 중심 차 12px 이내) + 입력칸이 단추 왼쪽
    ;        (업무 PC 실측 2026-10-21: 입력칸 1346,224 110x18 / 조회 1822,217 56x32 -> 중심 거리 449px)
    ;        v7.0.0 (결정 c43 빼기): 짝이 정확히 1개일 때만 고름 (예전 v6: 여럿이면 실측 거리 449px에 가장 가까운 짝)
    ;        -> 업무 PC CSMS 줄은 '입력하세요.' 칸이 2개라 늘 못 찾고 멈춤 (업무 PC 오류 파일·점검 모드 2026-10-26: 창 기준 925,232 / 1354,232, '조회' 1830,225)
    ;        7.0.1 (사용자 선택 2026-10-26): 짝 가운데 왼쪽에 붙은 연락처 종류 콤보 값에 '연락처'가 든 입력칸이 정확히 1개일 때만 고름
    ;        -> 없거나 2개 이상이면 못 찾음 (F1이 CSMS 조회 단계에서 멈춤, 오류 파일에 후보가 남음)
    ;      - [연락처 종류 콤보] 2026-10-22 사용자 요청 - 전화번호 입력칸 왼쪽 드롭다운 (값 '계약자연락처' / '실사용자연락처')
    ;        (업무 PC uia_test F10 실측 2026-10-22: 콤보 상자 50003, 이름 없음, 클래스 'MuiAutocomplete-input …', 값 '계약자연락처',
    ;         화면 1199,219 99x28 = 입력칸(1346,224) 바로 왼쪽 같은 줄 / 펼침·값 패턴, 기본 동작 '확장' / 부모 MuiAutocomplete-root 140x32)
    ;        · 콤보: 클래스에 'MuiAutocomplete-input'이 든 콤보 상자 중 입력칸과 같은 줄 + 입력칸 왼쪽, 입력칸에 가장 가까운 것 (7.0.1: 이 콤보 값으로 전화번호 칸을 가림)
    ;        · (7.0.3 업무 PC 로그 2026-10-26, 사용자 요청: 콤보 오른쪽 ▼ 열기 단추(opener)는 찾지 않음 - F1이 키보드로만 고름, 쓰는 곳 없음)
    ;      - 반환: { tab, tabSel, input, button, combo, comboVal(콤보 값) } - 못 찾은 항목은 0 (comboVal은 "")
    ;        - 콤보 값(캐시 안 되는 왕복 호출)은 짝이 된 입력칸마다 그 왼쪽 콤보 1개씩만 읽음 (값은 고정 낱말 - 고객 정보 아님)
    ;      - v7 (결정 c35 빼기): 로그에만 쓰던 짝 개수(count)·중심 거리(dx)·콤보 후보 수(comboN)를 뺌
    static ScanCsmsPhoneSearch(chromeHwnd) {
        res := { tab: 0, tabSel: -1, input: 0, button: 0, combo: 0, comboVal: "", pairN: 0, contactN: 0, unreadN: 0 }   ; pairN·contactN·unreadN: 못 고른 이유용 개수 (7.0.3 점검 rA-2)
        sc := UIAHelper.Scan(chromeHwnd, this.CondCsmsSearch(&fc), "CSMS", "base", fc)   ; 0.12.0 (메인 조사 c-6-1): 이름까지 맞는 입력칸·단추·탭 + 콤보 전부 (아래 CondCsmsSearch 머리)
        if !sc.ok
            return this.Keep("ScanCsmsPhoneSearch", res)
        inputs := [], buttons := [], combos := []
        for el in sc {
            ct := el.CT   ; (7.0.3 정리: 종류로 다시 거르는 줄을 뺌 - 스캔 조건이 이미 네 종류뿐이고 아래 갈래도 종류를 봄)
            name := Trim(el.Name)
            if ((ct == 50004 && name == "입력하세요.") || (ct == 50000 && name == "조회") || (ct == 50019 && name == "고객 통합 관리")) {
                rc := el.Rect
                if (rc.w > 0 && rc.h > 0 && !el.Off) {
                    if (ct == 50004)
                        inputs.Push(rc)
                    else if (ct == 50000)
                        buttons.Push(rc)
                    else if (!res.tab || rc.cy > res.tab.cy)     ; 하단 탭 = 가장 아래 것 (선택 상태는 고른 탭만 아래에서 읽음)
                        res.tab := rc
                }
            } else if (ct == 50003 && InStr(el.Cls, "MuiAutocomplete-input")) {   ; 연락처 종류 콤보 후보
                rc := el.Rect
                if (rc.w > 0 && rc.h > 0 && !el.Off)
                    combos.Push(rc)                              ; 값은 아래에서 고른 콤보만 읽음
            }
        }
        if (res.tab)
            res.tabSel := UIAHelper.GetSelectedState(res.tab.ref)
        ; [전화번호 칸 고르기] 7.0.1 (업무 PC 오류 파일·점검 모드 2026-10-26, 사용자 선택 '연락처 종류 칸 기준')
        ;  - 업무 PC CSMS 검색 줄에는 '입력하세요.' 칸이 2개(창 기준 x 925·1354)라 7.0.0의 '짝이 정확히 1개일 때만'(결정 c43)은 늘 못 찾고 멈췄음
        ;  - 같은 줄 + '조회' 왼쪽인 '입력하세요.' 칸 중, 왼쪽에 붙은 콤보(연락처 종류) 값에 '연락처'가 든 칸이 정확히 1개일 때만 고름
        ;    (계약자연락처·실사용자연락처 - 이름(값)으로 가리므로 화면 배치가 바뀌어도 맞음 / 그런 칸이 없거나 2개 이상이면 못 찾음 -> 기록하고 멈춤)
        ;  - 콤보 값은 후보 칸마다 고른 콤보 1개씩만 읽음 (캐시 안 되는 왕복 - 평소 2번 / 값은 고정 낱말이라 고객 정보 아님)
        ;  (v7: 배율 곱셈 없음 - 업무 PC 배율 1.0 상수, 결정 c18)
        pick := 0
        for e in inputs {
            btnN := 0, btn := 0
            for b in buttons
                if (Abs(e.cy - b.cy) <= 12 && e.x + e.w <= b.x + 2)
                    btnN++, btn := b
            if (btnN != 1)
                continue
            ; 연락처 종류 콤보: 이 입력칸과 같은 줄 + 입력칸 왼쪽(콤보 오른쪽 끝 <= 입력칸 왼쪽 + 2) 중 오른쪽 끝이 입력칸에 가장 가까운 것
            cb := 0
            for c in combos
                if (Abs(c.cy - e.cy) <= 12 && c.x + c.w <= e.x + 2 && (!cb || c.x + c.w > cb.x + cb.w))
                    cb := c
            if (!cb)
                continue
            res.pairN++                              ; '조회'와 짝이 되고 왼쪽에 콤보가 붙은 입력칸 (멈출 때 이유에 개수만 - 고친 부분 점검 rA-2)
            v := Trim(UIAHelper.GetValue(cb.ref))   ; 요소 감싸개(ref)가 쥐고 있어 스캔 목록을 놓은 뒤에도 읽힘
            if (v == "")
                res.unreadN++                        ; 값을 못 읽은 연락처 종류 칸
            if !InStr(v, "연락처")
                continue
            res.contactN++
            if (pick)                                ; 연락처 종류 칸이 붙은 입력칸이 2개 이상 - 고르지 않음 (개수는 끝까지 셈)
                continue
            pick := { input: e, button: btn, combo: cb, val: v }
        }
        if (!pick || res.contactN != 1)            ; 연락처 종류 칸이 붙은 입력칸이 없거나 2개 이상 - 고르지 않음
            return this.Keep("ScanCsmsPhoneSearch", res)
        res.input := pick.input, res.button := pick.button, res.combo := pick.combo, res.comboVal := pick.val
        return this.Keep("ScanCsmsPhoneSearch", res)
    }

    ; [F1 마무리] CSMS 연락처 종류 목록(콤보를 펼친 목록)에서 이름이 정확히 want인 항목 찾기 (2026-10-22 사용자 요청)
    ;      - 항목: 목록 항목(50007 - MUI 목록 옵션 role=option) / 화면 안 / 콤보(combo) 좌우 60px 안에 걸치고 세로 400px 이내
    ;        (목록은 콤보를 감싼 칸(MuiInputBase-root, 140px - 콤보 칸 99px보다 넓음) 폭으로 바로 아래(공간이 없으면 위)에 뜸
    ;         - 화면의 다른 목록에 같은 낱말이 있어도 섞이지 않도록)
    ;        (업무 PC uia_test F10 실측 2026-10-22: 항목 50007 이름 '계약자연락처', 클래스 'MuiButtonBase-root MuiMenuItem-root … MuiAutocomplete-option',
    ;         화면 1191,250 126x32 (콤보 1199,219 99x28 바로 아래 - 세로 중심 차 33px), Invoke·SelectionItem 있음
    ;         / 부모 목록 MuiAutocomplete-listbox 136x64 = 항목 2개)
    ;      - 드롭다운 항목만: 클래스에 'MuiAutocomplete-option'이 든 것 (6.1.1 검토 지적 - CSMS 화면의 다른 목록 줄도 50007이라 섞이지 않게)
    ;      - 반환: { opt: 항목 영역(1개일 때만, 아니면 0), n: 조건에 맞는 항목 수,
    ;                any: 콤보 근처(같은 위치 조건)에 보이는 드롭다운 항목 수 (0 = 목록이 닫힘 - 이름과 상관없이 셈),
    ;                hi: opt가 강조돼 있는지, hiY: 강조된 항목의 세로 중심 (-1 = 강조 없음) }
    ;        (강조 = 클래스에 'Mui-focused' - MUI가 키보드·마우스로 고른 항목에 붙임, 업무 PC F10 실측 2026-10-22
    ;         / 키보드로 고르기(CsmsKeyPick)에서 Enter 전에 확인 - 결정 c89 두기(실측 뒤))
    static ScanCsmsListOption(chromeHwnd, want, combo) {
        res := { opt: 0, n: 0, any: 0, hi: false, hiY: -1 }
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50007), "CSMS목록")
        if !sc.ok
            return this.Keep("ScanCsmsListOption", res)
        ; (v7: 배율 s 뺌 - 결정 c18, 아래 거리는 업무 PC 배율 1.0 상수 - design_review B13)
        found := 0, foundHi := false
        for el in sc {
            rc := el.Rect
            if (rc.w > 0 && rc.h > 0 && !el.Off
                && rc.x < combo.x + combo.w + 60 && rc.x + rc.w > combo.x - 60
                && Abs(rc.cy - combo.cy) <= 400
                && InStr(cls := el.Cls, "MuiAutocomplete-option")) {   ; 드롭다운 항목만 (근처의 다른 목록 줄(50007)은 세지 않음 - 검토 지적 2026-10-22)
                res.any++
                hi := InStr(cls, "Mui-focused") ? true : false   ; 클래스는 캐시 값 (같은 스캔에서 읽음)
                if (hi)
                    res.hiY := rc.cy
                if (Trim(StrReplace(el.Name, Chr(0xA0), " ")) == want)
                    res.n++, found := rc, foundHi := hi
            }
        }
        if (res.n == 1)
            res.opt := found, res.hi := foundHi
        return this.Keep("ScanCsmsListOption", res)
    }

    ; [F1 CSMS 결과 읽기] 7.3.0 (사용자 2026-10-27 - F1 CSMS 기능 1·2): '조회' 뒤 결과가 있는지·없는지 + 고객 이름·생년월일·주소
    ;  - 읽는 곳: CSMS '고객 통합 관리' 화면의 표 칸 [50029] + 오른쪽 고객 정보 묶음 [50026] (업무 PC uia_test 실측 2026-10-26)
    ;    · 표 칸: 머리글 = 클래스에 'rg-header-cell' / 묶음 머리글 = 'rg-header-group-cell' / 데이터 = 'rg-data-cell' (줄 묶음 'rg-data-row'도 50029라 클래스로 거름)
    ;    · 열은 머리글 글자로 찾음 (가로 스크롤로 x가 바뀜) - 데이터 칸의 열 머리글 (CsmsColOf 잣대 세로 가운데, 7.3.0 점검 csms-3):
    ;      ① 칸과 왼쪽 x(±2)·너비(±2)가 같은 머리글 가운데 바로 위(가장 가까운) 것 (같은 열은 왼쪽 끝·너비가 같음 - 실측: 고정 열 67/167/267, 가운데 열 81/181…)
    ;         (0.2.0 점검 csms-4: ①에서 같은 높이·다른 이름 머리글이 비기면 정하지 않음 - 그 칸은 어느 열에도 안 셈)
    ;         (0.2.1: 고정 열 자리에 x·너비가 같고 세로로 겹치는 다른 머리글이 있으면 칸마다 고정·스크롤을 정해 같은 쪽 머리글로만 - 거른 뒤 ①이 비었는데 ① 후보를 걸렀거나 후보가 없으면 지금 규칙, FlowScan.GridOwnerMark·ScanCsmsContracts와 같은 규칙)
    ;      ② 그런 머리글이 없을 때만: 칸 가운데 x를 x 범위에 품은 머리글 가운데 바로 위 것
    ;      (가로 스크롤 때 밀린 머리글이 왼쪽 고정 열 위에 겹침 - 화면 밖 표시는 겹침을 반영하지 않아 ②만으로는 잘못 고름
    ;       / 고객 목록 '구독고객명'(머리글 y≈330)과 계약 목록 '계약번호'(y≈652~694)가 같은 x라 '바로 위' 규칙이 필요)
    ;    · 고객 목록 = '구독고객명' 머리글과 같은 머리글 줄(세로 40px 안) / 계약 목록 = 그보다 아래 머리글
    ;    · 계약 목록 '휴대폰번호'·'전화번호'·'주소' 열은 묶음 머리글 '실사용자'의 x 범위 안 열만 (7.3.0 점검 csms-2 - 묶음 머리글을 못 찾으면 그 이름의 열 모두)
    ;    · 빈 칸: 요소가 없거나 이름이 빈 칸 - 둘 다 빈 값 / 가로로 가린 칸(화면 밖)도 실제 위치로 읽혀 씀 (세로로 가린 줄은 화면 읽기에 없음 - 실측)
    ;  - mode: '계약자' / '실사용자' / '' (콤보 값을 몰라 둘 다 봄 - 연락처 종류를 못 바꾼 드문 길)
    ;  - 결과 있음(found): 조회한 번호(숫자만)가 결과에 보임 + 고객 목록 '구독고객명' 데이터 칸 1개 이상
    ;    · 계약자: 오른쪽 고객 정보 묶음 [50026] 이름 '휴대폰번호 …'·'전화번호 …'의 번호 (groupHit)
    ;    · 실사용자: 계약 목록 '휴대폰번호'·'전화번호' 열 칸 (contractHit - 실사용자 묶음 머리글 아래)
    ;  - 결과 없음(none): 이름이 정확히 '조회결과가 없습니다'인 표 칸이 고객 목록에 있음 (결과 있음이 아닐 때만 / '구독고객명' 머리글을 못 읽으면 어느 표든)
    ;    (그 칸은 'rg-data-cell'이 아님 - 몸통 전체 크기 칸 하나, 알림 창 없음 - 실측 2026-10-26)
    ;  - contractReady: 계약 목록이 그려짐 (계약 칸 1개 이상 또는 계약 목록의 '조회결과가 없습니다') - 해석 줄용 (기다림 판정은 sig로 - CsmsWaitResult)
    ;  - sig (7.3.0 점검 csms-1): 화면이 조회 전과 달라졌는지 비교할 서명 - 메모리에서만 씀 (결과·Keep·로그에 넣지 않음 - 고객 글자가 듦)
    ;    { cust: 고객 목록 줄마다 '구독고객명·생년월일' 글자 / con: 계약 목록 '계약번호' 칸 글자 (그 열이 없으면 계약 칸 전부)
    ;      / conDrawn: 계약 칸 1개 이상 / conNone: 계약 목록이 '조회결과가 없습니다'뿐 } - 읽기 실패면 0
    ;  - 값 (found일 때만 - 고객 정보라 로그·오류 파일에 쓰지 않음, Keep은 글자 수만):
    ;    · name : 고객 목록 '구독고객명' - 위에서부터 '생년월일/사업자번호' 칸이 비지 않은 첫 줄 (모두 비면 맨 위 줄 - 늘 고객 목록, 실사용자로 조회해도)
    ;    · birth: 그 줄의 '생년월일/사업자번호' (CsmsBirth - '숫자8-숫자1'이면 8자리만, 사업자번호 등은 그대로 / 모두 비면 빈 값)
    ;    · addr : 계약 목록 '주소' - 실사용자 조회 = 번호가 맞는 계약, 계약자 조회 = 맨 위 계약 (0.2.0: 둘 다 해지·만기(취소선) 계약은 건너뜀 - 아래 주소 고르기 주석)
    ;             (7.3.1 (사용자 2026-10-27): '주소' 칸 하나만 - 계약마다 두 줄에 같은 주소 칸이 하나씩 있음(업무 PC 7.3.0 결과 - 이으면 두 번 들어감)
    ;              · 실사용자: 번호가 맞은 칸과 같은 줄(세로 겹침)의 '주소' 칸, 없으면 그 계약 블록('계약번호' 칸 2줄 높이 범위)의 맨 위 '주소' 칸
    ;              · 계약자: 맨 위 계약 블록의 맨 위 '주소' 칸 / '계약번호' 칸을 못 찾으면 맨 위 '주소' 칸 / 빈 칸은 건너뜀)
    ;    · endDate: 0.10.0 (사용자 2026-11-10 'HUD 생년월일·사업자번호 자리에 계약종료일' · '주소와 같은 계약') 계약 목록 '계약종료일' 열 칸 (보이는 그대로 - 예 2027-03-31)
    ;             · 주소와 같은 계약·같은 규칙: 실사용자 = 번호가 맞은 칸과 같은 줄, 없으면 그 계약 블록('계약번호' 칸 2줄 높이) 맨 위 / 계약자 = 고른 계약 블록 맨 위
    ;               (해지·만기 건너뜀·모두 해지·만기면 맨 위도 주소와 같음 - 아래 [계약종료일]) / 빈 칸은 건너뜀 / 머리글을 못 찾거나 칸이 없으면 빈 값
    ;             · 업무 PC 실측 2026-11-10 11:05·11:17 (uia_test F10): 날짜 칸 [50029] class 'rg-data-cell rg-data-readonly-cell rg-focused-cell' 100x38 @562,686
    ;               (부모 'rg-data-row rg-focused-row' 3410x38 · 'rg-table' 3410x76 = 계약 한 블록 2줄) / 머리글 [50029] '계약종료일' class 'rg-header-cell rg-header-select' 100x21 @562,665
    ;               (날짜 칸과 같은 x·너비로 바로 위 - 가로 스크롤로 x가 바뀌므로 열은 다른 열처럼 머리글 글자로 찾음 CsmsColOf)
    ;             · 짐작 (실측 없음): 날짜 칸은 블록 첫 줄에만 있음 (둘째 줄에 같은 열 칸이 있어도 같은 계약 것으로 봄 - 주소 칸처럼)
    ;               / 열은 계약 목록 머리글 줄('계약번호' 머리글과 세로로 겹침)의 '계약종료일'만 - '계약번호' 머리글이 없거나 그 줄에 '계약종료일'이 2개 이상(자리 다름)이면 빈 값 (재점검 ed-1 - 보수적)
    ;    · custPhone: 0.0.1 (사용자 2026-11-02 - HUD CSMS 줄 실사용자 번호) 오른쪽 고객 정보 묶음 [50026] 이름 '휴대폰번호 …'의 번호 (보이는 그대로 - 예 010-9876-5432)
    ;             (업무 PC uia_test F10 2026-11-02: 번호 글 [50020]의 부모 2단계 [50026] 이름 '휴대폰번호 ***-****-****'(도구가 숫자를 가림) 462x38)
    ;             · 조회 종류와 상관없이 읽음 (F1이 숫자만 CurrentCsmsPhone에 - HUD 줄에는 '실사용자' 결과이거나 인입번호와 다르거나 인입번호가 비었을 때 보임, 0.10.0 HudRows) / '전화번호' 묶음은 쓰지 않음 (사용자가 고른 요소는 휴대폰번호)
    ;             · 라벨만 있거나 뒤 글에 숫자가 없으면 빈 값 (개발 결정: 숫자가 없으면 번호가 아님)
    ;             · 숫자가 서로 다른 '휴대폰번호' 묶음이 2개 이상이면 애매 -> 빈 값 (같은 번호 묶음이 겹쳐 있으면(부모·자식) 하나로 셈)
    ;             · 짐작 (업무 PC 확인 필요): F1은 계약자로 먼저 조회해 결과 없음일 때만 실사용자로 다시 조회 -> 결과 없음이면 이 묶음은 라벨만 남으므로(실측 2026-10-26)
    ;               실사용자 결과가 보인 순간의 번호는 새 고객 것으로 봄 / 결과 표보다 이 묶음이 늦게 채워지는지는 실측 전이라 따로 기다리지 않음 (못 읽으면 HUD '-')
    ;               -> 확인은 F1 로그 '휴대폰 n자(묶음 G개 · 번호 K가지)'로 받음 (묶음 1개·번호 0가지 = 늦게 채워짐 - 할일.md 자료 요청)
    ;  - 반환 { ok(읽기 성공), found, none, contractReady, groupHit, contractHit, 개수들(hdrN·custHdr·userGrp·nameCellN·custRowN·contractCellN·addrCellN·noResN·noResCust
    ;          ·custPhoneGrpN('휴대폰번호' 묶음 수)·custPhoneNumN(그 묶음의 서로 다른 번호 수 - 0.0.1)
    ;          ·addrDelSkip(주소 고를 때 건너뛴 해지·만기 계약번호 칸(줄) 수)·addrAllDel(고를 계약이 모두 해지·만기 - 맨 위 계약 주소 - 0.2.0)
    ;          ·endCellN('계약종료일' 열 칸 수 - 0.10.0)·endHdrN(계약 목록 머리글 줄의 '계약종료일' 머리글 수 - 재점검 ed-1)), name, birth, addr, custPhone, endDate }
    ;  - 칸이 수백 개라 감싸개(ref)는 쥐지 않고 위치·글자만 베낌
    static ScanCsmsResult(chromeHwnd, phone, mode := "", &sig := 0, anyRow := false, &pickCell := 0) {   ; pickCell: 0.5.0 C - 쓸 줄 이름 칸 (누를 요소 - 결과·Keep에 넣지 않음)
        pickCell := 0   ; anyRow: 0.4.0 Shift+F1 CSMS 탭 읽기 - 번호가 안 맞아도 고객 줄이 있으면 결과 있음 (rowOnly)
        sig := 0
        res := { ok: false, found: false, none: false, contractReady: false, groupHit: false, contractHit: false
               , hdrN: 0, custHdr: false, userGrp: false, nameCellN: 0, custRowN: 0, contractCellN: 0, addrCellN: 0, noResN: 0, noResCust: 0
               , custPhoneGrpN: 0, custPhoneNumN: 0, addrDelSkip: 0, addrAllDel: false
               , gridOvHdr: 0, gridFix: 0, gridScr: 0, gridUnk: 0      ; 0.2.1 점검 csms-3: GridOwnerMark 개수 (결정 읽기에 숫자만 - 고객 정보 없음)
               , rowOnly: false                                          ; 0.4.0 anyRow: 번호로 가리지 못하고 고객 줄로만 결과 있음 (이름으로 직접 검색 등 - 주소는 맨 위 계약 규칙)
               , multiNoPick: false                                      ; 0.5.0 anyRow: 고객 줄 2개 이상인데 고른 줄을 못 가림 (이름·생년월일 빈 값)
               , pickNeed: false, pickIdx: 0, pickFocused: false, pickFKnown: false   ; 0.5.0 C (F1 길): 쓸 줄(생년월일 있는 첫 줄)을 골라야 하는지·몇째 줄·골라져 있는지·골라진 줄을 가렸는지
               , endCellN: 0, endHdrN: 0                                 ; 0.10.0 '계약종료일' 열 칸 수 · 계약 목록 머리글 줄의 그 머리글 수 (재점검 ed-1 - 2개 이상이면 빈 값 / 숫자만)
               , name: "", birth: "", addr: "", custPhone: "", endDate: "" }   ; endDate: 0.10.0 계약종료일 (고객 정보 - Keep은 글자 수만)
        sc := UIAHelper.Scan(chromeHwnd, this.CondCsmsResult(&fc), "CSMS결과", "noOff", fc)   ; 0.12.0 (메인 조사 c-1-1·c-1-2): 묶음은 휴대폰번호·전화번호·주소가 든 것만 + 캐시에서 화면밖 뺌 (아래 CondCsmsResult 머리)
        if (sc.n < 0)                                        ; 읽기 실패 (0 = 정상 읽기인데 표 칸·묶음이 없음 -> 아래에서 있음·없음 모두 거짓)
            return this.Keep("ScanCsmsResult", res)
        res.ok := true
        hdrs := [], grps := [], cells := [], noRes := [], rowEls := []   ; rowEls: 0.2.1 고정·스크롤 열 나누기용 줄 (GridOwnerMark)
        custPhones := Map()                                  ; 0.0.1: '휴대폰번호' 묶음 번호 - 숫자만 -> 보이는 글 (서로 다른 번호 수를 셈)
        sGrp := ""                                           ; 0.5.0 점검 r50-n4: 오른쪽 묶음 글 (서명 grp - 메모리만, 고객 줄을 고른 뒤 묶음이 바뀌었는지)
        for scIdx, el in sc {
            name := Trim(StrReplace(el.Name, Chr(0xA0), " "), " `t`r`n")
            if (el.CT == 50026) {                            ; 오른쪽 고객 정보 묶음 (계약자 조회의 번호 확인 - 결과 없음이면 라벨만 남음)
                if (!res.groupHit && mode != "실사용자" && phone != ""
                    && RegExMatch(name, "^(?:휴대폰번호|전화번호)\s*[:：]?\s*(.+)$", &mG) && RegExReplace(mG[1], "\D") == phone)
                    res.groupHit := true
                ; 0.0.1: '휴대폰번호' 묶음의 번호 (조회 종류와 상관없이 - 줄바꿈·빈칸 여럿은 빈칸 하나로)
                if RegExMatch(name, "^(?:휴대폰번호|전화번호|주소)")       ; (r50-n4: '주소' 묶음이 있는지는 짐작 - 없으면 번호 묶음만)
                    sGrp .= RegExReplace(name, "\s+", " ") "`n"
                if RegExMatch(RegExReplace(name, "\s+", " "), "^휴대폰번호 ?[:：]? ?(.*)$", &mP) {
                    res.custPhoneGrpN++
                    pv := Trim(mP[1])
                    if RegExMatch(pv, "\d") && !custPhones.Has(pd := RegExReplace(pv, "\D"))
                        custPhones[pd] := pv
                }
                continue
            }
            r := el.Rect
            if (r.w <= 0 || r.h <= 0)
                continue
            box := { x: r.x, y: r.y, w: r.w, h: r.h, cx: r.cx, cy: r.cy, t: name, cls: "", idx: scIdx, own: "", rc: r }   ; idx·own: 0.2.1 (GridOwnerMark) / rc: 0.5.0 C (이름 칸을 누를 때 - 함수 밖으로는 쓸 줄 하나만)
            if (name == "조회결과가 없습니다") {
                noRes.Push(box)
                continue
            }
            cls := el.Cls
            box.cls := cls                                   ; 0.2.0: 계약번호 칸의 해지·만기 표시('deleted-row') - 주소 고르기
            if InStr(cls, "rg-header-group-cell") {          ; 묶음 머리글 (예: '실사용자' - 그 아래 열을 묶음, 데이터 칸의 열로는 쓰지 않음)
                if (name != "")
                    grps.Push(box)
            } else if InStr(cls, "rg-header-cell") {
                if (name != "")
                    hdrs.Push(box)
            } else if InStr(cls, "rg-data-cell")
                cells.Push(box)
            else if InStr(cls, "rg-data-row")
                rowEls.Push(box)
        }
        gOwn := this.GridOwnerMark(sc, hdrs, cells, rowEls)   ; 0.2.1: 고정 열 머리글과 x·너비가 같고 세로로 겹치는 다른 머리글이 있을 때만 칸마다 고정·스크롤을 정함 (ScanCsmsContracts와 같은 규칙 - 주소·휴대폰번호 열은 스크롤 쪽)
        res.gridOvHdr := gOwn.ovHdr, res.gridFix := gOwn.fix, res.gridScr := gOwn.scr, res.gridUnk := gOwn.unk   ; 0.2.1 점검 csms-3 (결정 읽기에 개수만 - 이름 gOwn: 아래 for g in grps와 겹치지 않게)
        res.hdrN := hdrs.Length, res.noResN := noRes.Length
        custHdr := 0, conTop := 0, userGrp := 0              ; '구독고객명' 머리글 / 가장 위 계약 목록 머리글의 y / 계약 목록 묶음 머리글 '실사용자'
        for h in hdrs
            if (h.t == "구독고객명" && (!custHdr || h.cy < custHdr.cy))
                custHdr := h
        res.custHdr := custHdr ? true : false
        if (custHdr) {
            for h in hdrs
                if (h.cy > custHdr.cy + 40 && (!conTop || h.y < conTop))
                    conTop := h.y
            for g in grps
                if (g.t == "실사용자" && g.cy > custHdr.cy + 40 && (!userGrp || g.cy < userGrp.cy))
                    userGrp := g
        }
        res.userGrp := userGrp ? true : false
        ; (안쪽 함수의 변수 이름은 바깥과 겹치지 않게 - 안쪽 함수는 같은 이름의 바깥 변수를 함께 씀, ahk-dev 함정)
        IsCust(hd) => (custHdr && Abs(hd.cy - custHdr.cy) <= 40)
        IsCon(hd) => (custHdr && hd.cy > custHdr.cy + 40)
        InUser(hd) => (!userGrp || (hd.cx >= userGrp.x - 2 && hd.cx <= userGrp.x + userGrp.w + 2))   ; '실사용자' 묶음 안 열 (묶음을 못 찾으면 참)
        ; 0.10.0 재점검 ed-1 (보수적으로 좁힘 - 짐작, 업무 PC는 머리글 하나만 실측): '계약종료일' 열은 계약 목록 표(주소·계약번호와 같은 표)의 머리글 줄 것만
        ;  - 계약 목록 머리글 줄 = 계약 목록 '계약번호' 머리글(맨 위 것 - 두 줄 높이 42)과 세로로 겹치는 머리글 (CsmsContractPick '계약 목록 머리글 줄'과 같은 잣대 - 아래 다른 표의 같은 이름 열은 뺌)
        ;  - '계약번호' 머리글을 못 찾으면 어느 표인지 몰라 쓰지 않음 (빈 값) / 그 줄에 자리(x·너비 ±2)가 다른 '계약종료일' 머리글이 2개 이상이면 애매 -> 빈 값
        ;    (어느 쪽인지 고르지 않음 - 휴대폰번호 묶음이 2가지 이상이면 빈 값과 같은 규칙 / 같은 자리를 두 번 읽은 머리글은 하나로 셈) -> endHdrN (F1·Shift+F1 로그 꼬리)
        conNoHdr := 0, endHdrs := []
        for h in hdrs
            if (h.t == "계약번호" && IsCon(h) && (!conNoHdr || h.y < conNoHdr.y))
                conNoHdr := h
        InConHdrRow(hd) => (conNoHdr && hd.y < conNoHdr.y + conNoHdr.h && hd.y + hd.h > conNoHdr.y)   ; 계약 목록 머리글 줄 (세로 겹침)
        for h in hdrs {
            if (h.t != "계약종료일" || !IsCon(h) || !InConHdrRow(h))
                continue
            eSame := false
            for eh in endHdrs
                if (Abs(eh.x - h.x) <= 2 && Abs(eh.w - h.w) <= 2)
                    eSame := true
            if (!eSame)
                endHdrs.Push(h)
        }
        res.endHdrN := endHdrs.Length
        rows := [], phoneCells := [], addrCells := [], noCells := [], conCells := [], endCells := []   ; endCells: 0.10.0 '계약종료일' 열 칸
        RowOf(cc) {                                          ; 고객 목록 줄 (세로 가운데가 가까운 칸끼리 한 줄)
            for rowIt in rows
                if (Abs(rowIt.cy - cc.cy) <= Max(4, Min(rowIt.h, cc.h) // 3))
                    return rowIt
            rowNew := { y: cc.cy, cy: cc.cy, h: cc.h, name: "", birth: "", focused: false }   ; focused: 0.5.0 고른 줄 (anyRow - 아래)
            rows.Push(rowNew)
            return rowNew
        }
        for c in cells {
            if !(h := CsmsColOf(c, hdrs, true))   ; (0.6.0 전반 점검 A2: 안쪽 ColOf 대신 공통 함수 - 잣대 '세로 가운데')
                continue
            if IsCust(h) {
                if InStr(c.cls, "rg-focused")             ; 0.5.0 (점검 A1): 고객 목록 칸 하이라이트 = 고른 줄 (업무 PC 실측 2026-11-06 16:27 - 고른 줄 이름 칸 'rg-focused-cell')
                    RowOf(c).focused := true
                if (h.t == "구독고객명")
                    res.nameCellN++, RowOf(c).name := c.t, RowOf(c).nameBox := c
                else if (h.t == "생년월일/사업자번호")
                    RowOf(c).birth := c.t
            } else if IsCon(h) {
                res.contractCellN++, conCells.Push(c)
                if ((h.t == "휴대폰번호" || h.t == "전화번호") && InUser(h))
                    phoneCells.Push(c)
                else if (h.t == "주소" && InUser(h))
                    addrCells.Push(c)
                else if (h.t == "계약번호")
                    noCells.Push(c)
                else if (h.t == "계약종료일" && InConHdrRow(h))   ; 0.10.0 (재점검 ed-1: 계약 목록 머리글 줄의 열만 - 위 conNoHdr)
                    endCells.Push(c)
            }
        }
        res.endCellN := endCells.Length
        noResCon := 0
        for b in noRes {
            if (!custHdr || (b.cy > custHdr.cy && (!conTop || b.cy < conTop)))
                res.noResCust++                              ; 고객 목록의 '결과 없음' (머리글을 못 읽었으면 어느 표든)
            else if (conTop && b.cy > conTop)
                noResCon++
        }
        res.contractReady := (res.contractCellN > 0 || noResCon > 0)
        res.custRowN := rows.Length, res.addrCellN := addrCells.Length
        for re in rowEls                                     ; 0.5.0 (점검 A1): 'rg-focused-row' 줄 요소가 덮는 고객 줄도 고른 줄 (업무 PC 실측 2026-11-06 16:27 - 부모 'rg-data-row rg-focused-row' 890x38)
            if InStr(re.cls, "rg-focused-row")
                for rw in rows
                    if (rw.cy >= re.y && rw.cy < re.y + re.h)
                        rw.focused := true
        ; 0.5.0 C (사용자 2026-11-06 '생년월일이 없는 계약권이 나올 경우 그 밑에 있는 것으로 옮겨줘 - 선택을 생년월일이 있는 걸로'): F1 길(anyRow 아님)에서
        ;  고객 줄이 2개 이상이고 쓸 줄(위에서부터 생년월일 칸이 비지 않은 첫 줄 - 아래 [이름·생년월일]과 같은 줄)이 골라진 줄이 아니면 pickNeed
        ;  (골라진 줄 = 칸 rg-focused-cell·줄 rg-focused-row - 업무 PC 실측 2026-11-06 16:27, 위 focused) / 골라진 줄을 못 가리면 쓸 줄이 맨 위 줄이 아닐 때만
        ;  / 결과 있음 판정 앞에서 셈 (누른 뒤 오른쪽 묶음이 바뀌어 결과 있음이 흔들려도 골라짐은 봄 - CsmsPickRow) / 누르기는 CsmsPickRow (쓸 줄 이름 칸 = pickCell)
        UIAHelper.SortByY(rows)
        birthIdx := 0                                        ; 위에서부터 생년월일 칸이 비지 않은 첫 줄 (0 = 없음 - 0.6.0 전반 점검 A3: 아래 [쓸 줄]·[이름·생년월일]이 함께 씀)
        for rw in rows
            if (Trim(rw.birth) != "") {
                birthIdx := A_Index
                break
            }
        if (!anyRow && rows.Length >= 2) {
            res.pickIdx := birthIdx
            if (res.pickIdx) {
                bRow := rows[res.pickIdx]
                for rw in rows
                    if (rw.focused)
                        res.pickFKnown := true
                res.pickFocused := bRow.focused
                res.pickNeed := res.pickFKnown ? !bRow.focused : (res.pickIdx != 1)
                pickCell := bRow.HasOwnProp("nameBox") ? bRow.nameBox.rc : 0
            }
        }
        ; [서명] 조회 전과 비교 (CsmsWaitResult - 메모리만, 결과 객체에 넣지 않음)
        sCust := ""
        for rw in rows
            sCust .= rw.name "`t" rw.birth "`n"
        sCon := ""
        for c in UIAHelper.SortByY(noCells.Length ? noCells.Clone() : conCells.Clone())
            sCon .= c.t "`n"
        sig := { cust: sCust, con: sCon, conDrawn: (res.contractCellN > 0), conNone: (noResCon > 0 && res.contractCellN == 0), grp: sGrp }   ; grp: 점검 r50-n4
        hitCell := 0                                         ; 실사용자 조회: 번호가 맞는 계약 목록 칸 (맨 위 것)
        if (mode != "계약자" && phone != "")
            for c in phoneCells
                if (RegExReplace(c.t, "\D") == phone && (!hitCell || c.cy < hitCell.cy))
                    hitCell := c
        res.contractHit := hitCell ? true : false
        res.found := ((res.groupHit || res.contractHit) && res.nameCellN >= 1)
        if (!res.found && anyRow && res.nameCellN >= 1 && res.custRowN >= 1)   ; 0.4.0 Shift+F1 CSMS 탭 읽기 (번호를 모르거나 안 맞음 - 화면에 보이는 고객 그대로)
            res.found := true, res.rowOnly := true
        res.none := (!res.found && res.noResCust >= 1)
        res.custPhoneNumN := custPhones.Count
        if (!res.found)
            return this.Keep("ScanCsmsResult", res)
        ; [휴대폰번호] 0.0.1: 서로 다른 번호가 하나일 때만 (0개 = 라벨만·묶음 없음 / 2개 이상 = 애매 -> 빈 값, 호출부 로그는 개수만)
        if (custPhones.Count == 1)
            for , pv in custPhones
                res.custPhone := pv
        ; [이름·생년월일] 위에서부터 생년월일 칸이 비지 않은 첫 줄 (birthIdx - 위 [쓸 줄]과 같은 줄 / 모두 비면 맨 위 줄, 줄이 없으면 0 - rows는 위에서 이미 위->아래로 정렬)
        pick := birthIdx ? rows[birthIdx] : (rows.Length ? rows[1] : 0)
        ; 0.5.0 (점검 A1 - 사용자 2026-11-06 'csms에서 ^F1을 하면 조회는 하지 않고 조회되어 있는 내용만 변수에 입력'): Shift+F1 CSMS 읽기(anyRow)에서
        ;  고객 줄이 2개 이상이면 고른 줄(하이라이트 - 위 focused)의 이름·생년월일만 / 고른 줄이 정확히 1개가 아니면 빈 값 + multiNoPick (첫 줄 것을 넣지 않음 - 동명이인 섞임 막기)
        ;  - F1(번호로 가리는 자동 길 - anyRow 거짓)은 그대로 (위 '생년월일 칸이 비지 않은 첫 줄')
        if (anyRow && rows.Length >= 2) {
            fRow := 0, fN := 0
            for rw in rows
                if (rw.focused)
                    fRow := rw, fN++
            pick := (fN == 1) ? fRow : 0
            res.multiNoPick := (fN != 1)
        }
        if (pick)
            res.name := pick.name, res.birth := this.CsmsBirth(pick.birth)
        ; [주소] 실사용자 조회(번호로 찾음) = 번호 칸이 든 계약 / 그 밖 = 맨 위 계약
        ;  7.3.1 (사용자 2026-10-27): '주소' 칸 하나만 씀 - 업무 PC 7.3.0에서 계약마다 두 줄에 같은 주소 칸이 하나씩 있어(창 기준 y 694·732)
        ;   블록 안 칸을 이으면 '주소 주소'로 두 번 들어감
        ;   · 실사용자 조회: 번호가 맞은 칸과 같은 줄(세로 겹침)의 '주소' 칸 / 없으면 그 계약 블록의 맨 위 '주소' 칸
        ;   · 계약자 조회: 맨 위 계약 블록의 맨 위 '주소' 칸 / 빈 칸은 건너뜀
        useHit := (hitCell && (mode == "실사용자" || !res.groupHit))
        Overlap(ca, cb) => (ca.y < cb.y + cb.h - 2 && ca.y + ca.h > cb.y + 2)   ; 세로로 겹침 (2px 여유)
        TopIn(tList, bk) {                                  ; 그 범위에 걸친 비지 않은 칸(tList - '주소'·'계약종료일' 열 칸) 가운데 맨 위 것 (없으면 0) - 0.10.0: 예전 TopAddrIn(주소만)을 두 열이 함께 씀
            topA := 0
            for ac in tList
                if (ac.t != "" && Overlap(ac, bk) && (!topA || ac.y < topA.y))
                    topA := ac
            return topA
        }
        ;  0.2.0 (사용자 2026-11-04 'F1에서 CSMS 맨 첫 줄 주소가 빗금(취소선)일 수 있음 -> 빗금 안 쳐진 가장 위 줄 주소로'): 해지·만기 계약을 건너뜀
        ;   · 해지·만기 = 그 계약 '계약번호' 칸 클래스에 'deleted-row' (업무 PC 실측 2026-11-04 'rg-data-cell deleted-row-transparent rg-data-readonly-cell' 100x38
        ;     - 계약번호 칸만 실측, 주소·번호 칸 클래스에는 기대지 않음)
        ;   · 칸이 어느 계약인지 = 칸 세로 가운데가 드는 '계약번호' 칸 y 범위 (그 칸 높이 38(한 줄 - 해지·만기)·76(두 줄) 모두)
        ;   · 실사용자: 번호가 맞는 칸 가운데 해지·만기 아닌 계약의 가장 위 칸 (모두 해지·만기면 지금처럼 맨 위 맞는 칸 + addrAllDel)
        ;   · 계약자: 해지·만기 아닌 가장 위 계약 (모두 해지·만기면 지금처럼 맨 위 계약 + addrAllDel - 개발 결정: 주소는 HUD 표시용이라 멈추지 않고 F1 로그 한 줄)
        ;   · addrDelSkip = 건너뛴 해지·만기 계약번호 칸(줄) 수 - 번호로 묶지 않음 (F1 로그 꼬리 'n줄' - 개수만, 0.2.0 점검 f1doc-4: 해지 계약은 실측상 한 줄 38px 칸이라 보통 계약 수와 같음) / 서명(sig)·결과 있음·없음 판정은 그대로
        ConOf(cc) {                                         ; 칸이 든 '계약번호' 칸 (없으면 0) - 안쪽 변수 이름은 바깥(nc)과 겹치지 않게
            for conC in noCells
                if (cc.cy >= conC.y && cc.cy < conC.y + conC.h)
                    return conC
            return 0
        }
        IsDel(delC) => (IsObject(delC) && InStr(delC.cls, "deleted-row"))
        blk := 0, pickA := 0, useCell := 0                  ; useCell: 실사용자 조회에서 쓴 번호 칸 (아래 [계약종료일]도 봄 - 0.10.0)
        if (useHit) {
            hits := []                                      ; 번호가 맞는 칸 (y 순 - 첫 칸 = hitCell)
            for c in phoneCells
                if (RegExReplace(c.t, "\D") == phone)
                    hits.Push(c)
            UIAHelper.SortByY(hits)
            useCell := 0, skipCons := Map()
            for c in hits {
                if IsDel(nc := ConOf(c)) {
                    skipCons[nc] := true
                    continue
                }
                useCell := c
                break
            }
            if (!useCell)                                   ; 맞는 계약이 모두 해지·만기 -> 지금처럼 맨 위 맞는 칸
                useCell := hitCell, res.addrAllDel := true, skipCons := Map()
            res.addrDelSkip := skipCons.Count
            pickA := TopIn(addrCells, useCell)              ; 번호 칸과 같은 줄
            blk := (nc := ConOf(useCell)) ? nc : useCell
        } else if (noCells.Length) {
            for c in UIAHelper.SortByY(noCells.Clone()) {
                if IsDel(c) {
                    res.addrDelSkip++
                    continue
                }
                blk := c
                break
            }
            if (!blk) {                                     ; 보이는 계약이 모두 해지·만기 -> 지금처럼 맨 위 계약
                for c in noCells
                    if (!blk || c.y < blk.y)
                        blk := c
                res.addrAllDel := true, res.addrDelSkip := 0
            }
        } else {
            for c in addrCells
                if (!blk || c.y < blk.y)
                    blk := c
        }
        if (!pickA && blk)
            pickA := TopIn(addrCells, blk)
        res.addr := pickA ? pickA.t : ""
        ; [계약종료일] 0.10.0 (사용자 2026-11-10 '주소와 같은 계약' · '실사용자 번호로 조회하면 그 정보의 계약 종료일'): 위 주소와 같은 칸·같은 범위로 고름
        ;  - 실사용자 조회(useHit): 번호가 맞은 칸(useCell - 해지·만기 건너뜀 뒤)과 같은 줄의 날짜 / 없으면 그 계약 블록(blk)의 맨 위 날짜
        ;  - 그 밖(계약자 조회·Shift+F1 rowOnly): 주소를 고른 계약 블록(blk - 해지·만기 아닌 맨 위, 모두 해지·만기면 맨 위)의 맨 위 날짜
        ;  - 빈 칸은 건너뜀 / 못 찾으면 빈 값 / 재점검 ed-1: '계약번호' 머리글이 없으면 endCells가 비어 빈 값, 그 머리글 줄에 '계약종료일'이 2개 이상(endHdrN)이면 빈 값 (위 conNoHdr)
        ;  - 날짜 글자는 보이는 그대로 (앞뒤 빈칸은 칸을 읽을 때 지움 - 위 name) / 로그·오류 파일에는 글자 수만 (Keep)
        pickE := (useHit && useCell) ? TopIn(endCells, useCell) : 0
        if (!pickE && blk)
            pickE := TopIn(endCells, blk)
        res.endDate := (pickE && res.endHdrN == 1) ? pickE.t : ""
        return this.Keep("ScanCsmsResult", res)
    }
    ; 생년월일 모양 (ScanCsmsResult): '숫자8-숫자1'이면 앞 8자리만 / 그 밖(사업자번호 등)은 그대로 (앞뒤 빈칸만 뺌) - 7.3.0 (사용자 2026-10-26)
    static CsmsBirth(v) {
        v := Trim(v)
        return RegExMatch(v, "^(\d{8})\s*-\s*\d$", &m) ? m[1] : v
    }

    ; [CSMS 고객 계약 목록 읽기] 0.2.0 (사용자 2026-11-04 - F2·Shift+F2) - 상담 크롬 창(CSMS 탭이 앞)의 표 칸 [50029]·글 [50020]을 한 번 읽어 CsmsContractPick으로 판정
    ;  - 칸이 수백 개라 감싸개는 쥐지 않고 종류·이름·클래스(표 칸만)·위치만 베낌 / 긴 글(40자 넘음 - 계약 목록 판정에 쓰지 않는 글)은 위치를 읽지 않음
    ;  - 반환: CsmsContractPick 결과 + ok (0 = 읽기 실패 - 판정 값은 모두 '없음') / 결정 읽기 Keep은 개수·참거짓만 (글자는 길이, 배열은 길이 - FactsAllow에 넣지 않음)
    static ScanCsmsContracts(chromeHwnd) {
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50029, 50020), "CSMS계약", "noOff")   ; 0.12.0 (메인 조사 c-1-1): 캐시에서 화면밖 뺌 - 이 함수·GridOwnerMark·CsmsContractPick은 .Off를 읽지 않음
        if (sc.n < 0) {
            res := CsmsContractPick([])
            res.ok := false
            return this.Keep("ScanCsmsContracts", res)
        }
        items := [], hdrs := [], cells := [], rows := []
        for i, el in sc {
            ct := el.CT, nm := el.Name
            if (ct == 50020 && StrLen(nm) > 40)
                continue
            r := el.Rect
            it := { ct: ct, t: nm, cls: (ct == 50029) ? el.Cls : "", x: r.x, y: r.y, w: r.w, h: r.h, idx: i, own: "" }
            items.Push(it)
            if (ct != 50029)
                continue
            if (InStr(it.cls, "rg-header-cell") && !InStr(it.cls, "rg-header-group-cell"))
                hdrs.Push(it)
            else if InStr(it.cls, "rg-data-cell")
                cells.Push(it)
            else if InStr(it.cls, "rg-data-row")
                rows.Push(it)
        }
        g := this.GridOwnerMark(sc, hdrs, cells, rows)   ; 0.2.1 고정 열·스크롤 열 나누기 (겹칠 때만 - 아래 GridOwnerMark 머리 주석)
        res := CsmsContractPick(items)
        res.ok := true
        res.gridOvHdr := g.ovHdr, res.gridFix := g.fix, res.gridScr := g.scr, res.gridUnk := g.unk   ; 결정 읽기에 개수만 (다시 생기면 원인 확인용)
        return this.Keep("ScanCsmsContracts", res)
    }

    ; [표 칸의 고정 열·스크롤 열 나누기] 0.2.1 (조정자 2026-11-06 - 업무 PC 10:17 멈춤 대비 / 점검 w77rtpci2 csms-1·csms-2로 좁힘 - 평소 동작은 그대로)
    ;  - 업무 PC 2026-11-06 10:17 (HK 0.2.0): 'CSMS 계약 목록 하이라이트 줄의 계약번호 칸 못 찾음' - 결정 읽기 cons 0개 · shownN 0 · total 8 · hiIn 1 · hiN 2 · hiCol '기타'
    ;    짐작 원인 (실측 못 받음 - 사용자가 같은 화면에서 다시 하니 '지금은 잘 됨'): 가로 스크롤로 스크롤 열의 둘째 줄 머리글(y673 h21)이 고정 '계약번호' 머리글(y652 h42)과
    ;    같은 x·너비가 되어 CsmsColOf ①(같은 x·너비 가운데 가장 아래 머리글)이 스크롤 머리글을 골라 고정 계약번호 칸이 모두 그 열로 감 -> 계약 0개
    ;  - 나누는 때 = ①이 실제로 틀리는 모양만 (그 밖은 부모를 읽지 않음 - 동작·시간 그대로):
    ;    · 고정 줄 = 'rg-data-row' 가운데 너비 < 1000 (실측: 고정 줄 300x38 - F10 2026-11-04 '부모 1단계 rg-data-row rg-focused-row 300x38', 고정 머리글 rg-table 300x42 - Ctrl+F9
    ;      / 스크롤 표 3310·스크롤 줄 11670 - 실측) -> 그 x 범위(고정 열 자리)
    ;    · 겹침 = 그 범위 안에 가운데가 든 머리글 둘이 왼쪽 x(±2)·너비(±2)가 같고 세로로 겹치며(같은 머리글 줄) 이름이 다름 (10:17 짐작 모양 - y673 h21과 y652 h42는 21px 겹침)
    ;      (점검 fix-1: 세로 겹침이 없으면 위 고객 목록 '구독고객명'(계약번호와 같은 x - 실측)과 아래 계약 목록 머리글이 짝으로 잡혀 평소 화면에서도 부모를 읽었음)
    ;      (점검 csms-2: 실측 7.3.0 가로 스크롤 화면 - 스크롤 둘째 줄 머리글 x81·181·281 y673 h21, 고정 머리글 x67·167·267 y652 h42 - 은 14px 어긋나
    ;       ①이 고정 머리글을 맞게 고르므로 겹침이 아님 -> 부모를 읽지 않음. 예전 판정(x로 5px 넘게 겹침)은 이 흔한 화면에서도 칸마다 부모를 읽었음)
    ;  - 겹치면: 그 범위 안 머리글·칸마다 GridOwnerOf로 고정·스크롤을 정함 -> .own = "fixed"·"scroll"·"" (못 정함)
    ;    (CsmsColOf가 칸·머리글 둘 다 정해졌는데 다르면 그 머리글을 건너뜀 - 건너뛴 뒤 ①이 비었는데 ① 후보를 건너뛰었거나 ①·② 모두 없으면 건너뛰지 않은 지금 규칙으로 다시 고름 - 점검 fix-2)
    ;  - 부모 읽기 수: 겹칠 때만, 고정 열 자리의 머리글·칸(보이는 줄 수 x 몇 칸)만 - 칸마다 최대 6단계 (실측 사슬로는 칸 1단계: 칸 -> 줄 300 / 머리글 2단계: 머리글 -> 이름 없는 300x21 -> rg-table 300)
    ;  - 반환 { ovHdr(고정 열 자리에서 스크롤로 정한 머리글 수), fix, scr, unk(판정한 머리글·칸 수) } - 겹침이 없으면 모두 0 (가로 스크롤한 평소 화면도 0)
    ;  - hdrs·cells·rows: { x, y, w, h, t(이름), idx(sc 안 순번), own } (ScanCsmsContracts·ScanCsmsResult가 넘김 - own을 여기서 채움 / 0.6.0 전반 점검 A4: 예전 주석의 CsmsContractPick은 이 함수를 부르지 않음)
    static GridOwnerMark(sc, hdrs, cells, rows) {
        out := { ovHdr: 0, fix: 0, scr: 0, unk: 0 }
        fx1 := "", fx2 := ""
        for rw in rows
            if (rw.w > 0 && rw.w < 1000)
                fx1 := (fx1 == "" || rw.x < fx1) ? rw.x : fx1, fx2 := (fx2 == "" || rw.x + rw.w > fx2) ? rw.x + rw.w : fx2
        if (fx1 == "")
            return out
        InFix(b) => ((b.x + b.w // 2) >= fx1 - 2 && (b.x + b.w // 2) <= fx2 + 2)
        hin := []
        for h in hdrs
            if (h.w > 0 && h.h > 0 && InFix(h))
                hin.Push(h)
        clash := false
        for i, ha in hin {
            for j, hb in hin {
                if (j <= i || Trim(ha.t) == Trim(hb.t))
                    continue
                if (Abs(ha.x - hb.x) <= 2 && Abs(ha.w - hb.w) <= 2 && Min(ha.y + ha.h, hb.y + hb.h) - Max(ha.y, hb.y) > 0)   ; 점검 csms-2: CsmsColOf ①과 같은 잣대 + fix-1: 같은 머리글 줄(세로 겹침)
                    clash := true
            }
        }
        if (!clash)
            return out
        cand := Map()
        for h in hin
            cand[h.idx] := h
        for c in cells
            if (c.w > 0 && c.h > 0 && InFix(c))
                cand[c.idx] := c
        for i, el in sc
            if cand.Has(i) {
                b := cand[i]
                b.own := this.GridOwnerOf(el)
                if (b.own == "fixed")
                    out.fix++
                else if (b.own == "scroll")
                    out.scr++
                else
                    out.unk++
            }
        for h in hin
            if (h.own == "scroll")
                out.ovHdr++
        return out
    }
    ; [고정 열·스크롤 열 한 칸] 0.2.1 점검 csms-1 - 부모를 6단계까지 올라가며 먼저 걸리는 것으로:
    ;  · 클래스에 'rg-fixed'(실측 고정 몸통 rg-fixed-body 303x279) -> "fixed"
    ;  · 가장 가까운 'rg-table' 또는 'rg-data-row' 조상 -> 그 너비 1000 미만 "fixed" / 1000 이상 "scroll" / 0 "" (거기서 끝 - 더 위로 가지 않음)
    ;    (실측: 고정 줄 300·고정 머리글 rg-table 300 / 스크롤 표 3310·스크롤 줄 11670)
    ;  · 그 밖의 조상 너비는 보지 않음 (예전: 아무 조상이나 1000 이상이면 스크롤 -> 고정 머리글 표 위에 표 전체 너비 칸이 있으면 고정 머리글이 스크롤로 정해져 열을 잃음)
    ;  · 실측 (업무 PC 2026-11-06 11:31 F10, 계약 목록 고정 '계약번호' 머리글 [50029] 'rg-header-cell rg-header-focus' @67,652 100x42 - 하이라이트 열이라 rg-header-focus):
    ;    부모 1단계 [50029] 이름·클래스 없음 300x21 / 2단계 [50036] 'grid table' rg-table 300x42 / 3단계 [50026] rg-header 303x42 (rg-fixed 클래스 없음)
    ;    -> 가장 가까운 rg-table 300 = 고정 (실측으로 맞음) / 스크롤 쪽 머리글 표는 2026-11-04 Ctrl+F9 '[50036] .rg-table @-1409,652 3310x42' = 스크롤
    ;  · 못 정하면 "" (부모 읽기 실패·6단계 안에 없음 포함 - CsmsColOf는 지금 규칙)
    static GridOwnerOf(el) {
        cur := el
        Loop 6 {
            p := 0
            try p := UIAHelper.Parent(cur)
            if !IsObject(p)
                return ""
            pc := "", pw := 0
            try pc := p.Cls, pw := p.Rect.w
            if InStr(pc, "rg-fixed")
                return "fixed"
            if RegExMatch(pc, "(^|\s)(rg-table|rg-data-row)(\s|$)")
                return (pw >= 1000) ? "scroll" : (pw > 0) ? "fixed" : ""
            cur := p
        }
        return ""
    }

    ; ==========================================================
    ; F2: 시작·연필·편집칸
    ; ==========================================================
    ; [F2 진입] 연필 단추 확인 + 검색 도구 서랍 상태를 같은 스캔 1회로 판정 (두 판정 사이에 클릭·입력 없음)
    ;      반환: { pencil: 연필 결과(없으면 0), drawer: 서랍 결과(연필을 찾았을 때만), pencilHidden }
    ;      - 단추·입력칸·탭·대화상자만 읽음 -> '구독여부 편집' 단추 / 이미 편집 중인 계약번호 칸만 인정
    ;        (오른쪽 상담 대화 목록 줄·글 수천 개를 빼서 가볍게 - 업무 PC 실측 ⑤ 요소 3083개 / 서랍 판정에 필요한 종류는 모두 포함)
    ;      - v7 (결정 c38 빼기): 이름 있는 요소 전부를 읽어 보조 단추로 찾던 길(full)을 뺌 -> 매개변수 없음
    ;      pencilHidden: 연필을 못 찾았지만 '구독여부 편집' 단추·'구독계약번호' 칸이 기준 범위 밖(위로 스크롤됨·머리글 밑·화면 밖)에 있음
    ;                    -> 호출부가 그 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음 (2026-10-22 사용자 요청 - UIAHelper.ScrollToTopFor)
    ;      sc: 이 스캔 결과 (못 읽었으면 0) - 최적화 ENG-5 (2026-10-24): 맨 위로 스크롤 때 넘겨 같은 화면을 다시 스캔하지 않음
    ;          (이 조건 50000·50004·50019·50032가 연필 스크롤 조건 50000·50004를 포함)
    static ScanF2Entry(chromeHwnd, minY, maxY) {
        res := { pencil: 0, drawer: 0, pencilHidden: false, sc: 0 }
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50000, 50004, 50019, 50032), "F2시작")
        if !sc.ok
            return this.Keep("ScanF2Entry", res, { recModalSeen: this.recModalSeen })
        res.sc := sc
        hidden := false
        res.pencil := this.PencilFromArray(sc, minY, maxY, &hidden)
        res.pencilHidden := (!res.pencil && hidden)
        if (res.pencil)
            res.drawer := this.DrawerFromArray(sc, UIAHelper.Geo(chromeHwnd))   ; 같은 스캔을 한 번 더 열거 (추가 스캔 없음)
        return this.Keep("ScanF2Entry", res, { recModalSeen: this.recModalSeen })
    }

    ; 연필 판정 (스캔 결과 sc에서): '구독여부 편집' 단추 > 이미 편집 중(구독계약번호 칸)
    ;  (업무 PC 실측: 구독여부 줄 50007 '구독여부Y구독여부 편집' 365x29 안 오른쪽 끝에 연필 17x17
    ;   -> 라이트닝은 어느 연필을 눌러도 레코드 전체가 편집 모드로 열리므로 화면에서 찾은 실제 단추만 누름)
    ;  - v5의 마지막 보조 경로('구독여부' 라벨 +326 추정 좌표)는 v6에서 뺌 -> 실제 단추를 못 찾으면 0 (호출부가 안내 후 중단)
    ;  - v7 (결정 c38 빼기): '구독여부…편집' 줄 안의 편집 단추·'구독계약번호 편집' 단추로 대신하던 2·3순위를 뺌
    ;    -> 단추 이름이 바뀌면 3초 뒤 멈추고 오류 파일로 고침
    ;  - 반환: { alreadyEditing, contractEdit(이미 편집 중이면 계약번호 칸 영역), ref(누를 요소) } - 이미 편집 중이면 연필은 누르지 않음 (호출부가 alreadyEditing으로 건너뜀)
    ;    (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: 읽는 곳이 없던 x·y·h·source를 뺌 - 누름은 ref 요소에 바로, 연필은 점을 쓰지 않는 종류)
    ;  - hidden: '구독여부 편집' 단추나 '구독계약번호' 칸이 있지만 기준 범위(minY~maxY) 밖 (화면 밖 요소도 실제 위치로 읽힘)
    static PencilFromArray(sc, minY, maxY, &hidden := false) {
        hidden := false, editingPt := 0
        for el in sc {
            ct := el.CT
            if (ct != 50000 && ct != 50004)
                continue
            name := Trim(el.Name)
            ; 1순위: [단추(50000)] "구독여부 편집" (정확히 연필 아이콘 자체!)
            if (ct == 50000 && name == "구독여부 편집") {
                rc := el.Rect
                if (rc.w > 0 && rc.cy >= minY && rc.cy <= maxY)
                    return { alreadyEditing: false, contractEdit: 0, ref: rc.ref }
                if (rc.w > 0)
                    hidden := true
            ; 1-2순위: 이미 연필이 눌려 인라인 편집 모드가 열려 있는 상태 ([편집(50004)] "구독계약번호")
            } else if (!editingPt && ct == 50004 && name == "구독계약번호") {
                rc := el.Rect
                if (rc.w > 50 && rc.cy >= minY && rc.cy <= maxY)
                    editingPt := { alreadyEditing: true, contractEdit: rc, ref: rc.ref }
                else if (rc.w > 50)
                    hidden := true
            }
        }
        return editingPt
    }

    ; [F2 2~3단계] '구독여부 편집' 클릭 후 열리는 인라인 편집 요소(구독여부 콤보단추 / 'Y' 옵션(50007) / 구독계약번호 입력칸(50004)) 스캔
    ;      hidden: 구독여부 콤보·구독계약번호 칸이 있는데 범위(minY~maxY) 밖 -> 호출부가 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음
    ;              (개발 PC 실제 세일즈포스 시험 2026-10-22: 연필을 누르자 편집 모드가 열리며 페이지가 크게 스크롤돼 칸이 화면 위 밖(y -13)에 있었음)
    ;      yOption: 화면에 보이는 'Y' 항목(50007) - v7 (결정 c43 빼기): 정확히 1개일 때만 (예전: 여럿이면 콤보에 가장 가까운 것)
    ;               -> 2개 이상이면 0 (호출부 조건 대기 뒤 'Y 못 찾음'으로 멈춤 / 콤보 가까이에 있는지는 호출부가 가로 200px로 확인)
    ;      listY = true : [6.2.0] 위치와 상관없이 '구독여부' 목록 안의 'Y'도 찾음 (yListOpt - 콤보가 펼쳐져 있을 때만, 아니면 0)
    ;                     (업무 PC 6.1.3 진단 로그 2026-10-23 10:30: 편집 모드를 연 직후 목록을 처음 열면 크롬이 약 5초 동안
    ;                      'Y' 위치를 화면 왼쪽 밖(창 기준 x -9275, 화면밖 1)으로 알려 줌 -> 화면 안 'Y'만 보던 F2가 3초 뒤 멈춤
    ;                      / 항목·이름은 처음부터 있고 화면에도 목록이 제대로 보임 / 다시 열면 처음부터 제자리)
    ;                     -> 업무 PC 6.2.0 로그 2026-10-23 11:44: 화면 밖 'Y'를 바로 눌러 값 'Y' 확인 (고쳐짐)
    ;                     -> 목록을 연 직후의 'Y' 대기 스캔에서만 요청 / 비용: 화면밖·크기 0·범위 밖이라 뺀 'Y'마다 부모 확인 왕복 2~3회
    ;                       (목록 안 'Y'를 하나 찾으면 그만) + 목록 안 'Y'를 찾았으면 콤보 펼침 읽기 1번 (왕복 약 3회)
    ;      subCombo.value: 구독여부 콤보의 지금 값 (예: "Y" / "--없음--" - 콤보 1개만 실시간)
    ;      - v7 (결정 c35·#112·#104 - design_f2 9장): 콤보 펼침 상태(wantExpand·expP·expA)·계약번호 칸 값(wantValue) 읽기를 뺌 -> 매개변수 listY 하나
    ;      sc: 이 스캔 결과 (못 읽었으면 0) - 최적화 ENG-5 (2026-10-24): 맨 위로 스크롤 때 넘김 (이 조건이 편집칸 스크롤 조건 50000·50003·50004를 포함)
    ;      (7.0.3 정리: 읽는 곳이 없던 isReady 칸을 뺌 - 호출부는 subCombo·contractEdit·yOption을 바로 봄)
    static ScanInlineSubFields(chromeHwnd, minY, maxY, listY := false) {
        res := { subCombo: 0, yOption: 0, yListOpt: 0, contractEdit: 0, hidden: false, sc: 0 }
        ; 50032: 같은 스캔에서 '상담 결과 추천' 창이 떠 있는지도 확인 (recModalSeen - 1부 콤보·Y·계약번호 클릭 전 가림 확인용, 추가 스캔 없음)
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50007, 50004, 50000, 50003, 50032), "편집칸")
        if !sc.ok
            return this.Keep("ScanInlineSubFields", res, { recModalSeen: this.recModalSeen })   ; 스캔 실패·요소 없음: recModalSeen은 그대로 둠 (v6와 같음)
        res.sc := sc
        recSeen := false
        yCands := []                       ; 화면에 보이는 'Y' 항목 전부 (루프 뒤 정확히 1개일 때만 고름)
        for el in sc {
            ct := el.CT
            if (ct == 50007) { ; ListItem / 옵션 ("Y" - slds-listbox__option)
                if (Trim(el.Name) == "Y") {
                    rc := !el.Off ? el.Rect : 0
                    if (rc && rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
                        yCands.Push(rc)
                    else if (listY && !res.yListOpt && UIAHelper.InSubList(el, "구독여부"))   ; 화면밖·크기 0·범위 밖으로 잡힌 목록 안 'Y' (펼침은 루프 뒤 확인)
                        res.yListOpt := el.Rect
                }
            } else if (ct == 50004 && !res.contractEdit) { ; Edit ("구독계약번호" 입력칸) - 이름 정확히 일치하는 첫 번째 항목만
                if (Trim(el.Name) == "구독계약번호") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY)
                        res.contractEdit := rc
                    else if (rc.w > 0 && rc.h > 0)
                        res.hidden := true                        ; 칸은 있는데 범위 밖 (편집 모드가 열리며 페이지가 스크롤됨)
                }
            } else if ((ct == 50000 || ct == 50003) && !res.subCombo) { ; Button / ComboBox ("구독여부" 드롭다운 단추)
                if (Trim(el.Name) == "구독여부") {
                    rc := el.Rect
                    if (rc.w > 40 && rc.h > 0 && !(rc.cy >= minY && rc.cy <= maxY))
                        res.hidden := true                        ; 콤보는 있는데 범위 밖
                    if (rc.w > 40 && rc.h > 0 && rc.cy >= minY && rc.cy <= maxY) {
                        rc.value     := Trim(UIAHelper.GetValue(el))   ; 현재 선택값 (예: "Y" / "--없음--")
                        res.subCombo := rc
                    }
                }
            } else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
                recSeen := true
            }
        }
        this.recModalSeen := recSeen
        ; [c43] 화면 안 'Y'가 2개 이상이면 고르지 않음 (예전: 콤보에 가장 가까운 것을 고름)
        if (yCands.Length == 1)
            res.yOption := yCands[1]
        ; [6.2.0] 목록 안 'Y'는 구독여부 콤보가 펼쳐져 있을 때만 (닫힌 목록에 남은 항목을 누르지 않도록 - 콤보를 못 찾았거나 판정 불가면 버림)
        ;  - 펼침 상태는 콤보 1개만 따로 읽음 (캐시되지 않는 왕복 - 목록 안 'Y'가 있을 때만)
        if (res.yListOpt) {
            exp := res.subCombo ? UIAHelper.GetExpandState(res.subCombo.ref) : -1
            if (exp != 1)
                res.yListOpt := 0
        }
        return this.Keep("ScanInlineSubFields", res, { recModalSeen: this.recModalSeen })
    }

    ; ==========================================================
    ; F3: 처리결과 (design_f3 4-5·5-2 + design_uia 3.7)
    ; ==========================================================
    ; [6.3.0 F3 처리결과] 상담 화면 '처리결과' 칸 읽기 (2026-10-23 사용자 요청 - F3가 발송업무 전에 처리결과를 바꾸고 저장)
    ;  (개발 PC 실제 세일즈포스 시험 2026-10-23: 연필·콤보(감싼 단추)·목록 항목 Invoke 모두 됨, [저장]은 시험에서 안 누름)
    ;  - row / rowValue: 보기 화면 필드 줄 50007 '처리결과<값>처리결과 편집'과 그 <값> (예: '응대중', '재통화' - 목록 값이라 로그에 남겨도 됨)
    ;  - pencil: 50000 '처리결과 편집' / combo: 편집 모드의 50003(또는 50000) '처리결과' (너비 40 초과) + value + expanded(wantExpand일 때만, 아니면 -1)
    ;  - opt: optName이 있으면 그 이름의 목록 항목(50007) 중 부모가 '처리결과' 목록(50008)인 것이 정확히 1개일 때 (위치와 상관없이 -
    ;         처음 열 때 약 0.3~0.6초 동안 화면 왼쪽 밖(x 약 -8900)으로 잡힘, 개발 PC 실측) / optCount: 그 항목 수 (2 이상이면 '여럿이라 고르지 않음')
    ;  - save / cancel / pairs: 화면 안에서 나란한(세로 15px·가로 200px 안) [취소]·[저장] 짝 = 편집 아래 단추 (연필을 누르기 전에는 없음)
    ;         pairs = 그런 짝의 수 (2개 이상이면 어느 것이 편집 저장인지 애매) / save.enabled = 사용 가능 1 / 0 / -1 판정 불가
    ;         (화면 밖에도 [취소]·[저장] 짝이 하나 더 있고 위쪽 머리글 옆에도 [저장]이 있음 - 개발 PC 실측 -> 화면 안 짝만 봄)
    ;  - recModal: 같은 스캔에서 '상담 결과 추천' 창이 보임 (recModalSeen은 바꾸지 않음 - F3 흐름 안에서만 씀)
    ;  - ambiguous: 줄·연필·콤보 중 하나라도 후보가 여럿이라 어느 것인지 정할 수 없음 -> 호출부는 누르지 않음 (검토 지적 2026-10-23)
    ;    고르는 법(OnePick): 화면 안 후보가 1개면 그것 / 화면 안이 2개 이상이면 애매 / 화면 안이 없으면 화면 밖 후보가 1개일 때만 그것(스크롤로 밀린 칸)
    ;    단, 화면 밖 후보는 줄·연필·콤보 셋 다 화면 안 후보가 없을 때만 씀 (3차 점검 지적 2026-10-23 - 서로 다른 칸이 섞이지 않게)
    ;  - v7 (결정 c43 빼기 - design_uia 3.7): '줄은 화면 안인데 연필만 화면 밖이면 줄 안의 연필'을 받던 길을 뺌
    ;    -> 그때 연필 0 (F3는 #151 '나눠서'대로 '칸·연필 못 찾음(아직 아무것도 안 누름) = 경고만 하고 발송 계속')
    ;  - ok: 스캔 성공 여부 / 읽기만 함 (클릭·포커스·스크롤 없음)
    ;  - [로딩 표시·[저장] 개수] 2026-10-26 (업무 PC 7.1.5 F3 멈춤 '편집 아래 [저장] 못 찾음' - 연필 뒤 콤보가 처음 보인 읽기에 [취소]·[저장]이 아직 안 그려졌음)
    ;    · loading: 화면 안 로딩 표시 수 (IsLoadingEl - 같은 스캔에 종류 50017을 더해 받음, 추가 읽기 없음)
    ;    · saveOn/saveOff/saveZero · cancelOn/cancelOff/cancelZero: [저장]·[취소] 단추를 화면 안(크기 있음)·화면 밖·크기 0으로 나눠 센 수
    ;      (화면 밖·크기 0은 캐시 값만 - 실시간 읽기를 늘리지 않음 / 판정(pairs·save·cancel·save.enabled)은 지금처럼 화면 안·크기 있는 것만)
    ;    · combo.enabled: 콤보 사용 가능 (로그용 - 판정에 쓰지 않음, 콤보 1개만 실시간)
    ;    · loadingInfo: 로딩 후보마다 '가로x세로@x,y 클래스(앞 30자)'를 ' / '로 이은 글 (최대 4개 - 7.2.1 로그용, 판정에 쓰지 않음)
    ;      (위치는 창 기준 / 클래스는 캐시 값만 - 실시간 읽기를 늘리지 않음, 못 읽으면 '-' / 다음에 로딩 판정을 정확히 하려고 남김 - 고객 정보 없음)
    static ScanResultField(hwnd, optName := "", wantExpand := false) {
        res := { ok: false, row: 0, rowValue: "", pencil: 0, combo: 0, opt: 0, optCount: 0, save: 0, cancel: 0, pairs: 0, recModal: false, ambiguous: ""
               , loading: 0, loadingInfo: "", saveOn: 0, saveOff: 0, saveZero: 0, cancelOn: 0, cancelOff: 0, cancelZero: 0 }
        sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50007, 50000, 50003, 50032, 50017), "처리결과")
        if !sc.ok
            return this.Keep("ScanResultField", res)
        res.ok := true
        saves := [], cancels := [], rows := [], pencils := [], combos := [], opts := []
        for el in sc {
            ct := el.CT
            if (ct == 50032) {
                if (!res.recModal && this.IsRecommendDialog(el))
                    res.recModal := true
                continue
            }
            if (ct == 50017) {                                   ; 로딩 표시 후보 (role=status)
                if this.IsLoadingEl(el) {
                    res.loading++
                    ;@실사용 빼기 시작 - 실사용판(2026-11-02): 로그용 후보 정보는 판정에 쓰지 않음 (창 위치·클래스 읽기도 빠짐 - loadingInfo는 "" 그대로)
                    if (res.loading <= 4) {                      ; 로그용 후보 정보 (7.2.1 - 최대 4개)
                        if (res.loading == 1) {                  ; 창 위치는 후보가 있을 때만 1번
                            lwx := 0, lwy := 0                   ; (못 읽으면 0 - WinGetPos가 실패하면 출력 변수를 비우므로 따로 받아 넣음)
                            try {
                                WinGetPos(&lpx, &lpy, , , "ahk_id " hwnd)
                                lwx := lpx, lwy := lpy
                            }
                        }
                        lr := el.Rect
                        res.loadingInfo .= ((res.loading > 1) ? " / " : "") lr.w "x" lr.h "@" (lr.x - lwx) "," (lr.y - lwy) " "
                            . (UIAHelper.CachedProp(el, 30012, &lcls) ? UIAHelper.ClipText(lcls, 30) : "-")
                    }
                    ;@실사용 빼기 끝
                }
                continue
            }
            name := Trim(el.Name)
            if (ct == 50007) {
                if RegExMatch(name, "^처리결과(.*)처리결과 편집$", &m) {
                    rc := el.Rect, rc.value := Trim(m[1]), rc.off := el.Off
                    rows.Push(rc)
                } else if (optName != "" && name == optName && UIAHelper.InSubList(el, "처리결과"))
                    opts.Push(el.Rect)
            } else if (ct == 50000 && name == "처리결과 편집") {
                rc := el.Rect, rc.off := el.Off
                pencils.Push(rc)
            } else if ((ct == 50000 || ct == 50003) && name == "처리결과") {   ; 단추·콤보만 (라벨 글자를 콤보로 잡지 않도록 - 검토 지적 2026-10-23)
                rc := el.Rect
                if (rc.w > 40 && rc.h > 0) {
                    rc.off      := el.Off
                    v := UIAHelper.GetValue(el, &hp)
                    rc.value    := hp ? Trim(v) : "(값 못 읽음)"   ; F3 점검 result2 (2026-10-30): 못 읽음을 ''(= '--없음--')로 보아 바꿀 값으로 판정하지 않게 (목록 밖 -> 콤보 준비 안 됨)
                    rc.expanded := wantExpand ? UIAHelper.GetExpandState(el) : -1
                    rc.enabled  := el.Enabled                    ; 로그용 (2026-10-26 - 판정에 쓰지 않음)
                    combos.Push(rc)
                }
            } else if (ct == 50000 && (name == "저장" || name == "취소")) {
                rc := el.Rect, isSave := (name == "저장")
                if (rc.w <= 0 || rc.h <= 0)                     ; 크기 0 (캐시 값만 - 세기만)
                    isSave ? res.saveZero++ : res.cancelZero++
                else if (el.Off)                                ; 화면 밖 (세기만)
                    isSave ? res.saveOff++ : res.cancelOff++
                else if (isSave) {                              ; 화면 안 - 짝 판정 후보 (지금과 같음)
                    res.saveOn++
                    rc.enabled := el.Enabled                     ; 1 사용 가능 / 0 사용 불가 / -1 판정 불가
                    saves.Push(rc)
                } else {
                    res.cancelOn++
                    cancels.Push(rc)
                }
            }
        }
        for sv in saves
            for c in cancels
                if (Abs(sv.cy - c.cy) <= 15 && Abs(sv.cx - c.cx) <= 200) {
                    res.pairs++
                    if (res.pairs == 1)
                        res.save := sv, res.cancel := c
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
        res.rowValue  := res.row ? res.row.value : ""
        res.ambiguous := amb
        return this.Keep("ScanResultField", res)
    }

    ; [로딩 표시] 2026-10-26 (업무 PC uia_test 실측 2026-10-26 - AI 추천과 서랍 [저장]의 가운데 로딩이 같은 요소)
    ;  - 실측: 종류 50017(상태 표시줄·role=status), 이름 빈 글, aria live=polite·atomic=true
    ;    / 도는 동안만 창 기준 958,532 29x17·화면 안, 끝나면 8,8 0x0(크기 0)
    ;    / 같은 화면의 다른 50017(평소 0x0, 하나는 1103,1937 230x41 화면 밖)은 셈하지 않음
    ;  - 판정: 종류 50017 · 이름 빈 글 · 화면 안 · 크기 있음 · 너비 80 이하·높이 60 이하
    ;    (크기 상한 80x60은 짐작 - 실측 29x17과 화면 밖 230x41 사이에서 고름 / 캐시 값만이라 실시간 읽기 없음)
    ;  - [7.2.1 업무 PC 사실] (7.2.0 오류 파일 2026-10-27 09:21 - 처리결과 편집 화면): 이 판정에 맞는 작은 빈 이름 50017이 로딩이 없어도 늘 2개 떠 있음
    ;    (50017 16개 중 화면 안 8개) -> '개수 > 0 = 로딩'은 틀림 / 개수의 절대값은 쓰지 않고, [저장] 누르기 직전 개수를 기준으로 '늘었다가 줄면' 저장 신호
    ;    (F3SetResult 4) - 후보 정보는 res.loadingInfo로 로그에 남김 - 판정을 더 좁힐 자료)
    static IsLoadingEl(el) {
        if (el.CT != 50017 || Trim(el.Name) != "" || el.Off)
            return false
        rc := el.Rect
        return (rc.w > 0 && rc.h > 0 && rc.w <= 80 && rc.h <= 60)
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

    ; ==========================================================
    ; F2: 검색 도구 서랍·목록
    ; ==========================================================
    ; [검색 도구 서랍] 유틸리티 바 단추 및 서랍 내부 핵심 요소 일괄 스캔
    ;    (검색 도구 단추 / 제품검색 탭 / 증상검색 탭 / Search 입력창 / 저장 - 7.0.3 정리: 읽는 곳이 없던 최소화·초기화 단추는 뺌)
    ;    - stateTab("prodTab"/"sympTab"): 탭 전환 확인용 -> 그 탭의 선택 상태만 추가로 읽음 (캐시되지 않는 왕복 - 실제로 쓰는 호출에서만, 그 외에는 -1)
    ;    - aiRgn({x1,x2,y1,y2}): 같은 스캔에서 이 영역 안의 'AI 추천' 단추도 함께 찾음 (res.aiBtn)
    ;    - res.sc: 이 스캔 결과 (못 읽었으면 0) - 최적화 ENG-5 (2026-10-24): 'AI 추천' 맨 위로 스크롤 때 넘김 (이 조건이 스크롤 조건 50000을 포함)
    static ScanSearchToolDrawer(chromeHwnd, stateTab := "", aiRgn := 0) {
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50019, 50004, 50000, 50032), (stateTab != "") ? "서랍탭" : "서랍")   ; 50032 = 서랍 창 영역 (단추 한정용)
        if !sc.ok
            return this.Keep("ScanSearchToolDrawer", this.DrawerFromArray(0, 0), { recModalSeen: this.recModalSeen })
        res := this.DrawerFromArray(sc, UIAHelper.Geo(chromeHwnd), stateTab, aiRgn)
        res.sc := sc
        return this.Keep("ScanSearchToolDrawer", res, { recModalSeen: this.recModalSeen })
    }

    ; [서랍 판정 기준선] 업무 PC '창 상단 + topOff' -> '창 하단 - (업무 PC 창 높이 - topOff)'
    ;  - 서랍은 화면 아래에 붙어 있고 높이가 웹 px로 고정 -> 창 높이·해상도가 달라도 같은 요소에 같은 판정
    ;  - 기존 상단 기준(창 상단 + topOff)보다 엄격해지지 않게 둘 중 작은 값 사용
    ;    (업무 PC: 창 높이가 ScreenRef.WinH 이상이면 기존 top+350/400/450/700과 같음, 짧은 창에서만 느슨해짐)
    ;  - 창 상단 + 140(크롬 탭·주소줄·세일즈포스 머리글)보다 위는 항상 제외
    ;  - v7 (결정 c18): 웹 배율(geo.s) 곱셈을 뺌 - 업무 PC 배율 1.0 상수
    static BottomMinY(geo, topOff) => Max(geo.top + 140
        , Min(geo.top + topOff, geo.bottom - (ScreenRef.WinH - topOff)))

    ; 서랍 판정 (스캔 결과 sc에서 - 같은 sc를 여러 번 열거해도 됨) / geo: 창 영역 (UIAHelper.Geo) / sc가 0이면 빈 결과
    ;  - v7 (결정 c43 빼기): '검색 도구' 서랍 창(50032)을 찾았을 때 그 안의 것만, 이름마다 정확히 1개일 때만 고름
    ;    (예전: 서랍 창을 못 찾으면 화면 전체에서 탭에 가장 가까운 최소화·저장·초기화와 마지막 Search
    ;     -> 상담 화면 [저장]을 서랍 저장으로 누를 위험 / 서랍 창 안에 같은 이름이 둘이면 탭에 가장 가까운 것)
    ;    업무 PC 실측: 서랍 창 840x480 안에 탭·Search·초기화·저장·최소화가 하나씩, 편집 모드 '저장'과 상단 '저장'은 영역 밖
    ;  - v7 (결정 c35 빼기 + design_review B14): 'AI 추천' 단추 사용가능(aiBtn.enabled)·영역 밖 단추 위치 목록 읽기를 뺌
    ;    (영역 밖 같은 이름 단추 수 aiOutside는 남김 - 2부 스크롤 판정·안내에 씀) / Search 칸 값(searchInput.value)·isOpen도 뺌 (쓰는 곳 없음 - #113·#115)
    static DrawerFromArray(sc, geo, stateTab := "", aiRgn := 0) {
        res := { isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, saveBtn: 0, aiBtn: 0, aiOutside: 0, sc: 0 }   ; sc: ScanSearchToolDrawer가 채움 (ENG-5)
        if (!sc)
            return res
        ; Y 하한은 창 하단 기준으로 환산 (창이 위쪽 보조 모니터 등에 있어도, 창 높이가 달라도 동일하게 판정)
        tabMinY  := this.BottomMinY(geo, 350)   ; 제품검색/증상검색 탭  (업무 PC: 창 상단 + 350)
        inMinY   := this.BottomMinY(geo, 400)   ; 'Search' 입력칸       (업무 PC: 창 상단 + 400)
        btnMinY  := this.BottomMinY(geo, 450)   ; 서랍 [저장]           (업무 PC: 창 상단 + 450)
        utilMinY := this.BottomMinY(geo, 700)   ; 하단 '검색 도구' 단추 (업무 PC: 창 상단 + 700)
        saves := [], dlgs := [], searches := [], recSeen := false
        for el in sc {
            name := Trim(el.Name)
            if (name == "")
                continue
            ct := el.CT
            if (ct == 50032) {
                if (name == "검색 도구") {
                    rc := el.Rect   ; 검색 도구 서랍 창(role=dialog) 영역 - 아래에서 단추를 이 영역 안의 것으로 한정
                    if (rc.w > 0 && rc.h > 0)
                        dlgs.Push(rc)
                } else if (this.IsRecommendDialog(el)) {
                    recSeen := true          ; '상담 결과 추천' 창이 서랍을 덮고 있음 (F2 클릭 전 가림 확인용)
                }
            } else if (ct == 50019 && (name == "제품검색" || name == "증상검색")) {
                rc := el.Rect
                if (rc.w > 0 && rc.h > 0 && rc.y > tabMinY) {
                    ; 탭 선택 상태 (탭 전환 완료 확인용, -1 = 판정 불가/미계산) - 확인 대상 탭만 계산
                    rc.selected := (stateTab == ((name == "제품검색") ? "prodTab" : "sympTab")) ? UIAHelper.GetSelectedState(el) : -1
                    if (name == "제품검색")
                        res.prodTab := rc
                    else
                        res.sympTab := rc
                }
            } else if (ct == 50004 && name == "Search") {
                rc := el.Rect
                if (rc.w > 0 && rc.h > 0 && rc.y > inMinY && !el.Off)
                    searches.Push(rc)                  ; 서랍 창 안의 칸만 (아래에서 결정)
            } else if (ct == 50000) {
                if (name == "검색 도구") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.y > utilMinY)
                        res.utilityBtn := rc
                } else if (name == "저장") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.y > btnMinY)
                        saves.Push(rc)
                } else if (aiRgn && !res.aiBtn && InStr(name, "AI 추천")) {
                    rc := el.Rect   ; 상담 창 지정 영역 안의 첫 번째 'AI 추천' 단추만 (다른 패널의 같은 이름 단추 오클릭 방지)
                    if (rc.w > 0 && rc.h > 0 && rc.cy >= aiRgn.y1 && rc.cy <= aiRgn.y2 && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2)
                        res.aiBtn := rc
                    else
                        res.aiOutside++                    ; 영역 밖 같은 이름 단추 수 (2부 스크롤 판정·안내에 씀)
                }
            }
        }
        ; [서랍 창 영역 한정] 탭이 들어 있는 '검색 도구' 서랍 창(50032)을 찾으면 그 영역 안의 것만 인정
        anchor := res.prodTab ? res.prodTab : res.sympTab
        InRect(b, r) => (b.cx >= r.x - 2 && b.cx <= r.x + r.w + 2 && b.cy >= r.y - 2 && b.cy <= r.y + r.h + 2)
        dlg := 0
        if (anchor)
            for r in dlgs
                if InRect(anchor, r) {
                    dlg := r
                    break
                }
        ; [c43] 서랍 창 안의 것만, 이름마다 정확히 1개일 때만 고름 (서랍 창을 못 찾았거나 2개 이상이면 0 - 애매하면 멈춤)
        OnlyOneIn(list) {
            hit := 0, n := 0
            if (dlg)
                for b in list
                    if InRect(b, dlg)
                        n++, hit := b
            return (n == 1) ? hit : 0
        }
        res.saveBtn     := OnlyOneIn(saves)
        res.searchInput := OnlyOneIn(searches)
        this.recModalSeen := recSeen
        res.isSearchOpen := (res.prodTab || res.sympTab) ? true : false   ; 검색 도구 서랍 자체가 열려 있음
        return res
    }
    ;  - [서랍 'Search' 입력칸 실측] 업무 PC 2026-11-04 17:25 (평소 상태 uia_test F10): 증상검색 탭의 검색칸 = [50004] 이름 'Search', class slds-input,
    ;    ARIA 역할 searchbox, AutomationId input-(숫자), 창 기준 @38,626 406x32, 값 패턴 있음 / 부모 slds-form-element__control > slds-form-element > custom_search
    ;    -> 평소에는 위 조건(서랍 창 안 이름 'Search' 편집칸 정확히 1개)과 맞음
    ;    (같은 날 16:25 멈춤(0.1.0)에서는 탭 선택 1인데 'Search' 편집칸 0개·이름 모를 편집칸 화면 안 2개 - 0.6.0 사용자 선택 H2-3 (2026-11-07): 그 원인 자료용 진단 로그(DrawerTabFailDiag·DrawerEditCounts·DlgEdits)는 뺌 - 원문은 git 0.5.0)

    ; [서랍 목록] 검색 도구 서랍 내 '콘솔 트리(50024)' 결과 목록(2열: 제품중 / 3열: 제품소·증상소) 1회 스캔 (Y 오름차순)
    ;      col: 2 = 중분류(X≈313), 3 = 소분류(X≈584)
    ;      selIdx: 선택 상태를 계산할 행 번호 (0 = 계산 안 함, 모든 행 selected = -1 / -1 = 모든 행 계산 - 6.3.0)
    ;              [UIA-v2 ①] 선택 상태를 계산하는 스캔은 상태 캐시("state")로 받음 -> 행마다 크롬과 주고받지 않고 캐시에서 읽음
    ;              (스위치 UIAHelper.stateCacheOK가 꺼져 있으면 v6처럼 그 행만 실시간 / 캐시에 없거나 '지원 안 함'이면 그 행만 실시간)
    ;      lastScanOk: 이번 스캔 성공 여부 (조건에 맞는 트리 항목 0개 = 성공 + 빈 목록 / 스캔 자체 실패 = false)
    ;      열 X 범위: 업무 PC 실측 +200~480 / +480~900 (v7: 배율 곱셈 없음 - 결정 c18)
    ;      [열 섞임 검사] 한 열 항목은 왼쪽 X가 같아야 함 -> 차이가 150을 넘으면(크롬 확대 등으로 두 열이 한 범위에 들어옴)
    ;       목록을 비워 '못 찾음'으로 처리 (Y 정렬 뒤 다른 열 행을 고르는 오입력 방지, treeMixed = true - c47 두기)
    ;      [스크롤 검사] 화면 밖(스크롤로 가려짐)이거나 목록 위쪽 경계(minY) 밖인 행은 목록에서 빠지므로, 목록이 아래로 스크롤돼 있으면
    ;       행 번호가 '보이는 첫 행' 기준으로 밀려 n번째가 아닌 다른 행을 고르게 됨 (v6 리뷰에서 확인)
    ;       -> 첫 보이는 행 바로 위(행 간격의 1.5배 이내)에 같은 열(왼쪽 X ±2px)의 가려진 행이 있으면 스크롤된 목록으로 보고
    ;          목록을 비워 '못 찾음'으로 처리 (treeScrolled = true - 추정 선택은 하지 않음, c47 두기)
    ;      - v7 (결정 c116·c35·c18 - design_review B19): 다른 열 목록(otherCol·otherList)·아래쪽 잘림 표시·배율 인자를 뺌
    static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selIdx := 0) {
        wasMixed := this.treeMixed
        this.treeMixed := false
        wasScrolled := this.treeScrolled
        this.treeScrolled := false
        ; 50032: 같은 스캔에서 '상담 결과 추천' 창(AI 추천 결과, 화면 전체 대화상자)이 서랍을 덮었는지도 확인 (recModalSeen)
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50024, 50032), "목록", selIdx ? "state" : "base")
        if !sc.ok {
            this.lastScanOk := (sc.n >= 0)       ; 조건에 맞는 항목 0개(빈 목록)는 정상 스캔
            if (this.lastScanOk)
                this.recModalSeen := false
            return this.KeepTree([])
        }
        this.lastScanOk := true
        return this.KeepTree(this.TreeFromArray(sc, col, drawerLeftX, minY, selIdx, wasMixed, wasScrolled))
    }

    ; [서랍 목록 판정] 스캔 결과 sc에서 한 열의 목록 만들기 (열 X 범위·Y 하한·화면 밖 제외·Y 정렬·열 섞임·스크롤 검사·대상 행 선택 상태)
    ;  - '마지막 스캔' 상태를 바꿈 (recModalSeen / treeMixed / treeScrolled + 상태가 바뀔 때만 남기는 로그)
    ;    wasMixed·wasScrolled = 이번 스캔 전 상태 (호출부가 스캔 전에 읽고 false로 되돌린 값 - 같은 줄 반복 기록 방지용)
    ;  - 행 영역의 ref는 그 행 요소 감싸개 (선택 상태를 그 요소에서 바로 읽음 - 예전 배열 위치(arrIdx)로 다시 꺼내던 일이 없어짐)
    static TreeFromArray(sc, col, drawerLeftX, minY, selIdx, wasMixed := false, wasScrolled := false) {
        xMin := drawerLeftX + ((col == 2) ? 200 : 480)
        xMax := drawerLeftX + ((col == 2) ? 480 : 900)
        items := [], hidden := []
        recSeen := false
        for el in sc {
            ct := el.CT
            if (ct == 50024) { ; TreeItem (콘솔 트리)
                rc := el.Rect
                if (rc.w > 30 && rc.h > 10 && rc.x >= xMin && rc.x < xMax) {
                    if (rc.y >= minY && !el.Off) {
                        rc.name     := Trim(el.Name)
                        rc.selected := -1                  ; 1 = 이미 선택된 항목 / 0 = 선택 안 됨 / -1 = 판정 불가·미계산
                        items.Push(rc)
                    } else {
                        hidden.Push(rc)                    ; 같은 열 범위의 가려진 행 (아래 스크롤 검사용 - 위치만)
                    }
                }
            } else if (ct == 50032 && !recSeen && this.IsRecommendDialog(el)) {
                recSeen := true
            }
        }
        this.recModalSeen := recSeen
        UIAHelper.SortByY(items)
        if (items.Length >= 2) {   ; [열 섞임 검사]
            lo := items[1].x, hi := items[1].x
            for it in items
                lo := Min(lo, it.x), hi := Max(hi, it.x)
            if (hi - lo > 150) {
                this.treeMixed := true
                if (!wasMixed)     ; 상태가 바뀔 때만 기록 (대기 중 같은 줄이 반복해서 쌓이지 않도록)
                    Log("UIA  서랍 목록 " col "열 범위에 왼쪽 X가 다른 항목 섞임 (차이 " (hi - lo) "px) -> 선택 안 함")
                items := []
            }
        }
        if (items.Length && hidden.Length) {   ; [스크롤 검사]
            top := items[1]
            pitch := Max(top.h, (items.Length >= 2) ? items[2].y - items[1].y : 0)   ; 행 간격 (행이 하나면 행 높이)
            for hr in hidden {
                d := top.y - hr.y
                if (Abs(hr.x - top.x) <= 2 && d > 0 && d <= pitch * 1.5 + 2) {
                    this.treeScrolled := true
                    if (!wasScrolled)  ; 상태가 바뀔 때만 기록
                        Log("UIA  서랍 목록 " col "열이 스크롤되어 위쪽 행이 가려짐 (첫 보이는 행 위 " d "px, 행 간격 " pitch "px) -> 선택 안 함")
                    items := []
                    break
                }
            }
        }
        ; 선택 상태 판정: selIdx >= 1 = 대상 행 1개만 / -1 = 모든 행 ([6.3.0] '선택이 풀리면 새 목록' 판정용 - WaitDrawerTreeItem selBefore 설명)
        ;  [UIA-v2 ①] 상태 캐시 스캔이면 캐시에서 (캐시로 -1이거나 캐시에 없으면 그 행만 실시간 - 최악이어도 v6와 같은 값)
        for i, it in items {
            if (selIdx != -1 && i != selIdx)
                continue
            it.selected := UIAHelper.GetSelectedState(it.ref)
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

    ; 목록 내용 서명 (행 수 + 항목 이름) -> 검색/클릭 전후 목록 갱신 여부 판정용
    ; (화면 좌표는 넣지 않음 -> 크롬 창 이동/크기 변경만으로 '목록이 바뀐 것'으로 오판하지 않도록)
    static TreeSignature(items) {
        sig := items.Length ":"
        for it in items
            sig .= "|" it.name
        return sig
    }

    ; [서랍 목록 갱신 대기] 콘솔 트리 결과 목록이 '새로 갱신된 뒤' 지정 행 반환 (갱신 전 이전 검색 결과 오선택 방지 - c47 두기)
    ;      timeoutMs: 대기 한도 (호출부가 WaitMs(…)로 대기배율을 곱해 넘김 - design_review B6)
    ;      prevSig: 검색(Enter)/상위 항목 클릭 직전 TreeSignature ("" = 갱신 확인 생략)
    ;      제한 시간까지 목록이 검색/클릭 전과 '완전히 동일'할 때는 아래 경우에만 그 목록을 인정, 그 외(미갱신 / 행 부족)는 0 반환
    ;        - keyword : 목록 행의 절반 이상이 검색어를 포함하는 경우 (같은 검색어 재검색으로 같은 목록이 다시 그려짐)
    ;        -> 이 경우는 '곱하기 전 한도의 절반'에서 인정 (w139 두기 - 대기배율을 곱해도 인정 시점은 그대로, design_review B6)
    ;      대기는 시간(timeoutMs)과 횟수(3회)를 둘 다 채운 뒤에만 포기, 스캔 사이 휴식은 스캔 시간의 1/3(50~200ms)
    ;      반환 항목에는 listSig(그 시점 목록 서명)를 함께 기록 -> 다음 F2에서 증상 '같은 검색 결과 재사용' 판정 / 제품은 직전 다른 검색어 목록 거부(staleSig)에 사용
    ;      [갱신 판정 강화]
    ;        - staleSig : 직전 '다른 검색어'로 성공했던 목록 서명 -> 그 목록은 이번 결과로 채택하지 않음
    ;                     (탭 패널 교체·검색이 늦어 이전 고객 목록이 화면에 남은 경우 오선택 방지)
    ;        - 바뀐 목록이 검색어와 맞지 않으면(예: '제습/가습기' -> 제습기/가습기) 같은 목록이 2회 연속 보일 때만 채택
    ;          (목록을 그리는 중간 상태 배제 / 검색어가 행 이름에 들어 있거나 검색어가 없는 목록은 지금처럼 즉시 채택)
    ;      selBefore : [6.3.0] 검색·클릭 전 목록에서 '선택됨'이던 행 수 (0 = 안 씀, 기본) - 이전 선택을 참조하지 않고 화면 신호로 새 목록을 판단
    ;                  (사용자 확인 2026-10-23: 검색하면 제품(중) 목록만 새로 그려지며 선택이 풀리고, 제품(중)을 고르면 제품(소) 목록이 새로 그려지며 선택이 풀림)
    ;                  -> 1 이상이면: 목록이 그대로여도 선택된 행이 하나도 없게 되는 즉시 새 목록으로 인정 / 선택이 남아 있으면 한도까지 기다리고
    ;                     검색어 포함으로는 인정하지 않음 (아직 옛 목록이므로) -> 한도를 넘기면 0
    ;                  / 매 스캔에서 모든 행의 선택 상태를 읽음 (ScanDrawerTreeColumn selIdx -1)
    ;      - v7 (결정 c116·c35 - design_review B19): 늘 고정값이던 acceptUnchanged(false)·unchangedAtMs(0)와 3열 기준 비교 기록(otherCol)을 뺌
    ;      - 최적화 F2-3 (2026-10-24): 자체 반복·쉼 대신 조건 대기(WaitUntil) 위로 -> 목록 대기 3곳(제품(중)·제품(소)·증상)도 단계 통과 기록(WAIT 줄)이 남음
    ;        (@줄은 세 곳 모두 이 함수의 WaitUntil 줄 - 단계 이름 '제품(중) 선택'·'제품(소) 선택'·'증상 선택'으로 가림)
    ;        쉼(스캔 시간의 1/3, 50~200ms)·최소 3회·중지 때 0은 WaitUntil과 같은 규칙이라 예전과 같음 / 한 번 확인 = 안쪽 Check (스캔 1번)
    ;      sameOk : 0.2.1 (사용자 선택 2026-11-06 '그 목록에서 고름') - 0이 아니면 목록이 그대로(서명 같음)여도 그 목록을 인정 (F2 제품(소)만)
    ;               · 부르는 쪽이 '제품(중)이 검색 전에 이미 같은 행으로 선택돼 있었음'을 확인했을 때(F2SubSameOk) 누르기 전 그 행 요소가 사라졌는지 보는 함수를 넘김
    ;               · 인정 시점 (0.2.1 점검 f2flow-2): 확인마다 읽기 전에 그 함수를 불러 사라졌으면(다시 그려진 근거) 그 뒤 읽은 목록으로 바로 /
    ;                 아니면 한도의 절반(sameMs - 대기배율을 곱한 한도의 절반, 4초 x 배율 1이면 2초)이 지난 뒤 (늦게 다시 그려진 목록이 고른 선택을 지우지 않게)
    ;                 · 0.2.1 점검 drawer-2 (개발 결정 - CLAUDE.md '화면 준비를 기다리는 한도는 WaitMs'): 이 시점은 늦은 다시 그리기를 기다리는 안전 여유라 대기배율을 따름
    ;                   (키워드 길의 unchangedMs(B6 - 곱하기 전 한도의 절반)는 '그대로면 빨리 인정'하려는 것이라 목적이 반대 - 그 길은 그대로)
    ;                 · 0.2.1 점검 drawer-1: 부르는 쪽이 제품(중)을 다시 골랐거나 다시 눌렀으면 '사라짐'을 믿지 않는 함수(늘 거짓)를 넘김 -> sameMs 뒤에만 인정
    ;               · 열 섞임·스크롤·행 모자람이면 인정 안 함 / 로그에 근거 ('다시 그려짐' / 'n ms 그대로')
    static WaitDrawerTreeItem(chromeHwnd, col, targetIdx, drawerLeftX, minY, timeoutMs, prevSig := "", keyword := "", staleSig := "", selBefore := 0, sameOk := 0) {
        global WaitScale
        targetIdx := Max(1, targetIdx)
        ; '변경 없음' 인정 시점 = 대기배율을 곱하기 전 한도의 절반 (지금 동작 그대로 - 제품(중)·증상 2.5초, design_review B6)
        unchangedMs := (WaitScale > 0) ? Round(timeoutMs / WaitScale) // 2 : timeoutMs // 2
        sameMs := timeoutMs // 2        ; 0.2.1 점검 drawer-2: sameOk 인정 시점 = 대기배율을 곱한 한도의 절반 (위 머리 주석 sameOk)
        candSig := ""                   ; 검색어와 맞지 않는 새 목록 서명 (다음 스캔에서 같으면 채택)
        tries := 0                      ; 확인 횟수 (WaitUntil 회차와 같음)
        startTick := A_TickCount
        Check() {
            tries += 1
            goneNow := false            ; 0.2.1 sameOk: 읽기 전에 '누르기 전 행 요소가 사라짐'을 봄 (사라졌으면 이번 읽기는 다시 그려진 뒤 목록)
            if IsObject(sameOk)
                try goneNow := sameOk.Call() ? true : false
            items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY, selBefore ? -1 : targetIdx)   ; 반환할 대상 행만 선택 상태 계산 (selBefore면 모든 행)
            sig := this.TreeSignature(items)
            if (this.lastScanOk && items.Length >= targetIdx && (prevSig == "" || sig != prevSig) && (staleSig == "" || sig != staleSig)) {
                if (prevSig == "" || keyword == "" || this.KeywordHit(items, keyword) || sig == candSig) {
                    items[targetIdx].listSig := sig
                    return items[targetIdx]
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
            ;    (순서는 업무 PC 실측 전 / 사용자 선택: 지금처럼 바로 인정하고 실측 뒤 정함)
            ;  - v7 (결정 c35): 로그의 '선택 판정 불가 행 수'를 뺌
            if (selBefore && this.lastScanOk && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
                && this.SelectedCount(items) == 0) {
                Log("UIA  " col "열 목록 그대로 + 선택 풀림 -> 새 목록으로 인정 (" elapsed "ms)")
                items[targetIdx].listSig := sig
                return items[targetIdx]
            }
            ; [0.2.1 같은 제품(중)을 다시 누름 - 제품(소) 목록 그대로 인정] sameOk 설명 (업무 PC 2026-11-06 09:50:10 - F2SubSameOk 머리 주석)
            if (IsObject(sameOk) && (goneNow || elapsed >= sameMs) && this.lastScanOk && !this.treeMixed && !this.treeScrolled
                && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)) {
                Log("UIA  제품(중)이 검색 전과 같은 행 -> 제품(소) 목록 그대로 인정 (" (goneNow ? "다시 그려짐" : sameMs "ms 그대로") " · " elapsed "ms)")
                items[targetIdx].listSig := sig
                return items[targetIdx]
            }
            ; 같은 검색어 재검색으로 똑같은 목록이 다시 그려진 경우 (검색어 포함 행이 절반 이상 - selBefore면 쓰지 않음, 위 신호만)
            ;  - 직전 다른 검색어의 목록(staleSig)이 그대로 남은 경우는 인정하지 않음
            ;  - 인정 시점: 인정 시점(unchangedMs)이 지났을 때, 또는 한도와 3회를 다 채운 마지막 회차
            ;    (예전 '반복을 끝낸 뒤 한 번 더 판정'과 같음 - 대기배율 0.5 미만이면 한도가 인정 시점보다 짧아 이 회차에서 인정, 3회 전에는 끝내지 않음)
            if (!selBefore && items.Length >= targetIdx && sig == prevSig && (staleSig == "" || sig != staleSig)
                && (elapsed >= unchangedMs || (elapsed >= timeoutMs && tries >= 3)) && this.KeywordHit(items, keyword)) {
                items[targetIdx].listSig := sig
                return items[targetIdx]
            }
            return 0
        }
        return WaitUntil(Check, timeoutMs, 50, 3)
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

    ; ==========================================================
    ; F2·F3: 상담 결과 추천 창 (가림 확인 안전장치 #45 - 결정 변경 없음, UIA-v2 ② 뼈대만)
    ; ==========================================================
    ; ['상담 결과 추천' 창 열림 여부만] '처리내용' 편집칸(50004)·'유/무상' 라디오 그룹(50026)·대화상자(50032) 세 종류를 읽음 - F2 흐름 안 클릭 전 가림 확인용
    ;      (0.6.0 사용자 선택 C1: F2 시작·추천 감시는 대화상자만 읽는 ScanRecommendApply(h, false)로 바꿈 - 예전 '편집칸만·가벼운 스캔' 설명은 틀렸음)
    ;      판정 기준은 ScanRecommendModal의 isOpen과 동일 (ModalBodyOf: '상담 결과 추천' 대화상자 / '처리내용' 바로 아래 '유/무상' 라디오 그룹)
    ;      반환: 1 = 열림 / 0 = 열리지 않음 / -1 = 스캔 실패(판정 불가 - 요소 0개 포함, v6와 같음) -> 호출부는 == 1 로 비교
    static IsRecommendModalOpen(chromeHwnd) {
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50004, 50026, 50032), "추천창확인")
        if !sc.ok
            return -1
        yMin := GetWinRect(chromeHwnd)[2] + 250
        bodies := [], groups := [], dialogs := []
        for el in sc {
            ct := el.CT
            if (ct == 50004 || ct == 50026) {
                name := Trim(el.Name)
                if ((ct == 50004) ? (name == "처리내용") : InStr(name, "유/무상")) {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
                        (ct == 50004) ? bodies.Push(rc) : groups.Push(rc)
                }
            } else if (ct == 50032 && this.IsRecommendDialog(el)) {
                dialogs.Push(el.Rect)
            }
        }
        return this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs) ? 1 : 0
    }

    ; '상담 결과 추천' 대화상자(50032)인지 (화면 안, 크기 있음) - 업무 PC 실측: 추천 창 전체가 이 이름의 대화상자, 저장·닫기 하면 통째로 사라짐
    static IsRecommendDialog(el) {
        if (InStr(Trim(el.Name), "상담 결과 추천") != 1)
            return false
        rc := el.Rect
        return (rc.w > 0 && rc.h > 0 && !el.Off)
    }

    ; [추천 창 '처리내용' 칸 고르기] 반환 0 = 추천 창 칸 없음(추천 창이 아님)
    ;  - '상담 결과 추천' 대화상자를 찾았으면 그 영역 안의 칸만 후보 (못 찾았으면 화면의 모든 '처리내용' 칸이 후보)
    ;  - 후보 중 바로 아래(세로 150, 가로 300 이내)에 '유/무상' 라디오 그룹이 있는 가장 가까운 칸
    ;  - 라디오 그룹이 없어도 대화상자를 찾았으면 대화상자 안 첫 칸 (allowNoGroup - 열림 판정에만, 가림 확인 안전장치라 남김 - design_uia 3.10)
    ;  - 업무 PC 실측: 추천 창 '처리내용'(541x53) 3~4px 아래에 '유/무상' 라디오 그룹(50026)
    ;    / 뒤쪽 상담 화면(편집 모드)의 같은 이름 '처리내용' 칸(614x53)은 추천 창이 떠 있을 때도, 닫힌 직후에도 화면 안에 보일 수 있음
    ;      (그 화면의 유/무상은 드롭다운(50003)이라 라디오 그룹이 없음) -> 대화상자·라디오 둘 다 없으면 추천 창으로 보지 않음
    ;  - allowNoGroup = false: 클릭·붙여넣기 대상 고르기 (ScanRecommendModal) -> 라디오 그룹 바로 위 칸만
    ;  - (v7: 배율 곱셈 뺌 - 결정 c18, 거리는 업무 PC 배율 1.0 상수)
    static ModalBodyOf(bodies, groups, chromeHwnd, dialogs := [], allowNoGroup := true) {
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
                if (dy <= 0 || dy > 150 || Abs(g.cx - b.cx) > 300)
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

    ; ['상담 결과 추천' 창 내부 요소 일괄 스캔]
    ;    (1~3번 체크박스 셀 divTableTRColForGeneralD-No / '유/무상' 라디오 그룹 & '무상' 라디오 단추 / '처리내용' slds-textarea)
    ;    - 배경 상담 화면에도 같은 이름의 요소가 있을 수 있으므로 '처리내용'과 가장 가까운 '유/무상' 그룹을 모달 그룹으로 보고,
    ;      '무상' 라디오는 그 그룹 영역 안에 있는 것만 인정
    ;    - v7 (결정 #121 - design_review B18): '무상' 라벨 글자(50020)는 받지 않음 (라벨로 대신 누르던 길을 뺌 / 텍스트 요소는 읽지 않는 개인정보 규칙과도 맞음)
    ;    - 반환 { isOpen, rowCells, radioGroup, freeRadio(selected 포함), bodyEdit }
    static ScanRecommendModal(chromeHwnd) {
        res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, otherPicked: false, bodyEdit: 0 }
        sc := UIAHelper.Scan(chromeHwnd, UIAHelper.CondCT(50004, 50026, 50013, 50029, 50032), "추천창")
        if !sc.ok
            return this.Keep("ScanRecommendModal", res)
        yMin := GetWinRect(chromeHwnd)[2] + 250   ; 창 상단 기준 상대값
        bodies := [], groups := [], radios := [], others := [], dialogs := []
        for el in sc {
            ct := el.CT
            if (ct == 50004) { ; Edit (처리내용 slds-textarea) - 뒤쪽 상담 화면의 같은 이름 칸과는 아래에서 구분
                if (Trim(el.Name) == "처리내용") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
                        bodies.Push(rc)
                }
            } else if (ct == 50026) { ; RadioGroup (유/무상)
                if InStr(el.Name, "유/무상") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off)
                        groups.Push(rc)
                }
            } else if (ct == 50013) { ; RadioButton (무상 / 7.7.1: 같은 그룹의 다른 항목 - 아래 otherPicked)
                rc := el.Rect
                if (rc.w > 0 && rc.h > 0 && rc.y > yMin && !el.Off) {
                    if (Trim(el.Name) == "무상") {
                        rc.selected := UIAHelper.GetSelectedState(el)   ; 실시간 (1~2개)
                        radios.Push(rc)
                    } else
                        others.Push(rc)   ; 선택 상태는 그룹을 정한 뒤 그룹 안 것만 읽음
                }
            } else if (ct == 50029) { ; Item (체크박스 열 셀: divTableTRColForGeneralD-No)
                if InStr(el.Cls, "divTableTRColForGeneralD-No") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0) {
                        ; 기준선(창 상단+250) 위로 올라간 행도 버리지 않고 '가려짐'으로 표시 -> 행 번호(1~3) 유지, 고른 행이 가려졌으면 클릭 없이 안내
                        ;  (버리면 추천 창 안을 스크롤했을 때 번호가 한 칸씩 밀려 F1이 2번 행을 누름)
                        rc.off := (rc.y <= yMin) || el.Off       ; 화면 밖 판정은 캐시 값이라 추가 왕복 없음
                        res.rowCells.Push(rc)
                    }
                }
            } else if (ct == 50032 && this.IsRecommendDialog(el)) { ; '상담 결과 추천' 대화상자 (처리내용 칸 후보 한정용)
                dialogs.Push(el.Rect)
            }
        }
        ; '처리내용': 바로 아래 '유/무상' 라디오 그룹이 있는 칸만 추천 창 칸으로 인정 (없으면 추천 창 아님)
        res.bodyEdit := this.ModalBodyOf(bodies, groups, chromeHwnd, dialogs, false)   ; 클릭 대상 = '유/무상' 라디오 그룹 바로 위 칸만
        res.isOpen   := res.bodyEdit ? true : false
        ; '유/무상' 그룹: '처리내용'과 (가로+세로) 거리가 가장 가까운 그룹 (처리내용 미발견 시 마지막 그룹)
        DistToBody(g) => Abs(g.cx - res.bodyEdit.cx) + Abs(g.cy - res.bodyEdit.cy)
        for g in groups {
            if (!res.radioGroup || !res.bodyEdit || DistToBody(g) < DistToBody(res.radioGroup))
                res.radioGroup := g
        }
        ; '무상' 라디오: 모달 그룹 영역 안의 첫 번째 항목 (그룹이 없으면 고르지 않음 - 뒤쪽 상담 화면 유/무상 값 글자 '무상'을 누르지 않도록)
        ;  - 경계 여유 3px: SLDS 숨김 라디오(2x1)는 그룹 위쪽 경계보다 1px 위에 놓임 (업무 PC 실측: 라디오 y 598 / 그룹 y 599)
        gTol := 3   ; v7: 배율 곱셈 뺌 - 업무 PC 배율 1.0 상수 (결정 c18, design_review B13)
        InGroup(rc) => (res.radioGroup && rc.cx >= res.radioGroup.x - gTol && rc.cx <= res.radioGroup.x + res.radioGroup.w + gTol
                                       && rc.cy >= res.radioGroup.y - gTol && rc.cy <= res.radioGroup.y + res.radioGroup.h + gTol)
        for r in radios {
            if InGroup(r) {
                res.freeRadio := r
                break
            }
        }
        ; [손으로 고른 유/무상] 7.7.1 F2 점검 rec1 (사용자 2026-10-30 '손으로 고친 곳은 넘기고 다른 스텝 진행'):
        ;  같은 '유/무상' 그룹 안의 다른 라디오(유상)가 이미 골라져 있으면 otherPicked -> 추천 선택이 '무상'을 누르지 않음
        ;  (사용자 확인 2026-10-30: 추천 창이 처음 뜰 때 유/무상은 둘 다 비어 있음 -> 골라져 있으면 손으로 고른 것)
        for r in others {
            if (InGroup(r) && UIAHelper.GetSelectedState(r.ref) == 1) {
                res.otherPicked := true
                break
            }
        }
        ; 체크박스 행(1~3번)을 Y좌표 오름차순으로 정렬
        UIAHelper.SortByY(res.rowCells)
        return this.Keep("ScanRecommendModal", res)
    }

    ; [F3 시작 - 추천 창 '적용' 단추] 7.1.4 (사용자 요청 2026-10-26: F3를 시작했을 때 추천 창이 떠 있으면 '적용'을 누르고 이어서 - F3Run)
    ;  - 업무 PC 실측 (uia_test F10 2026-10-26): '상담 결과 추천' 대화상자(50032, 웹 화면 전체 1905x911) > slds-modal__container(641x911)
    ;    > slds-modal__footer(641x59) 안의 [단추] '적용' (class slds-button slds-button_brand, 54x33, Invoke·사용 가능)
    ;  - 1번째 읽기는 대화상자만 (가벼움 - 추천 창이 없는 평소 F3는 여기서 끝) / 떠 있고 wantBtn이면 단추를 한 번 더 읽음
    ;  - 단추: 이름이 정확히 '적용' + 화면 안 + 대화상자 영역 안 / 정확히 1개일 때만 btn (여럿이면 고르지 않음 - btnCount로 이유)
    ;  - 반환 { ok(읽기 성공), open(대화상자 보임), btn(enabled 포함), btnCount }
    ;  - 7.1.5 (업무 PC 오류 파일 2026-10-26 14:30): 읽기 실패는 sc.n -1만 - sc.ok는 '1개 이상 받음'이라, 추천 창이 닫혀 대화상자가 0개가 되면
    ;    거짓이 됨 -> 7.1.4는 이것을 읽기 실패로 보아 닫힘을 못 알아채고 5초 뒤 '안 닫힘'으로 멈췄음 (그때 화면은 이미 닫히고 편집 모드·적용 알림)
    static ScanRecommendApply(hwnd, wantBtn := true) {
        res := { ok: false, open: false, btn: 0, btnCount: 0 }
        sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50032), "추천적용")
        if (sc.n < 0)   ; 읽기 실패 (0 = 정상 스캔인데 대화상자가 하나도 없음 = 추천 창 없음)
            return this.Keep("ScanRecommendApply", res)
        dialogs := []
        for el in sc
            if this.IsRecommendDialog(el)
                dialogs.Push(el.Rect)
        res.ok := true, res.open := (dialogs.Length > 0)
        if (!res.open || !wantBtn)
            return this.Keep("ScanRecommendApply", res)
        sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50000), "추천적용")
        if (sc.n < 0) {   ; 읽기 실패만 (단추 0개는 '못 찾음'으로 아래에서)
            res.ok := false
            return this.Keep("ScanRecommendApply", res)
        }
        for el in sc {
            if (Trim(el.Name) != "적용" || el.Off)
                continue
            rc := el.Rect
            if (rc.w <= 0 || rc.h <= 0)
                continue
            for d in dialogs
                if (rc.cx >= d.x && rc.cx <= d.x + d.w && rc.cy >= d.y && rc.cy <= d.y + d.h) {
                    rc.enabled := el.Enabled                 ; 1 사용 가능 / 0 사용 불가 / -1 판정 불가
                    res.btnCount++, res.btn := rc
                    break
                }
        }
        if (res.btnCount != 1)
            res.btn := 0
        return this.Keep("ScanRecommendApply", res)
    }

    ; ==========================================================
    ; F3: 발송업무 (design_f3 4-5·5-2 - '보내기' 1개·사용 가능·제목 값·패널 한정은 안전장치 #46, 결정 변경 없음)
    ; ==========================================================
    ; [발송업무 칸 읽기] '제목'(50004)·'내용'(50004)·'발송업무' 탭(50019)·탭 패널(50033)·추천 창
    ;  - [탭 패널 한정] 제목·내용은 '발송업무' 탭 패널 안, 화면 안, 너비 100 초과, cy >= minY인 것만 (상담 화면 편집 모드의 다른 '제목' 칸 제외 - 업무 PC 실측 패널 777x433)
    ;    패널을 못 찾으면 0 (호출부가 '발송업무' 탭을 눌러 다시 확인, 그래도 없으면 멈춤 - 상담 화면의 같은 이름 칸을 덮어쓰지 않음)
    ;  - tabMinY: '발송업무' 탭만 쓰는 위쪽 한계 (0 = minY) - 편집 모드로 페이지가 올라가 탭 cy가 창 기준 191인 업무 PC 실측
    ;  - wantSend: '보내기' 단계 - 패널 안 [단추] '보내기'(정확히 1개면 sendBtn, enabled)와 제목 값(text), 두 칸 글 있음(hasText)도 읽음
    ;    (값 읽기는 크롬 왕복이 늘어 이 단계에서만 - v7: 내용 칸 처음 상태 읽기는 뺌, 결정 c159 / 값은 판정에만 쓰고 로그에 남기지 않음)
    ;  - recModal: '상담 결과 추천' 창이 보임 (50032)
    ;    (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: 열린 '검색 도구' 서랍 영역(drawerRc) 읽기를 뺌 - F3가 서랍 가림으로 멈추지 않음, 결정 c162 바뀜)
    ;  - v7 (결정 c152): 탭 선택 상태 읽기 인자를 뺌 (탭 다시 누르기를 뺌) -> 매개변수 (hwnd, minY, tabMinY, wantSend, wantBtn)
    ;  - wantBtn: '보내기' 단추(50000)도 받을지 (-1 = wantSend와 같게 - 기본)
    ;    최적화 F3-4 (2026-10-24): 보낸 뒤 발송 확인은 칸 값만 보므로 false로 불러 페이지 단추 전체를 받지 않음 (보내기 전 확인은 그대로 받음)
    ;  - drag: 화면 밖 발송업무 끌어오기 후보 (최적화 F3-3 (2026-10-24) - ScrollSendIntoView가 이 결과로 대상만 고름, 같은 화면을 다시 읽지 않음)
    ;    · 끌어오기 고르는 규칙 그대로: 화면 밖 포함(off로 담음)·영역 있는 첫 패널·첫 탭·너비 100 넘는 제목·내용 칸
    ;      (위 결과 칸은 화면 밖을 거르고 탭은 마지막 것이라 거르기가 다름 -> 섞지 않고 따로 담음)
    ;    · '보내기' 단계(wantSend)에서는 담지 않음 / 읽기 실패·0개면 0 (ScrollSendIntoView가 지금처럼 직접 읽음)
    static ScanSendMessageTab(hwnd, minY := 200, tabMinY := 0, wantSend := false, wantBtn := -1) {
        res := { titleEdit: 0, bodyEdit: 0, sendTab: 0, recModal: false, sendBtn: 0, sendBtnCount: 0, drag: 0 }
        withBtn := (wantBtn == -1) ? wantSend : wantBtn
        cond := withBtn ? UIAHelper.CondCT(50000, 50004, 50019, 50033, 50032) : UIAHelper.CondCT(50004, 50019, 50033, 50032)
        sc := UIAHelper.Scan(hwnd, cond, wantSend ? "보내기" : "발송")
        if !sc.ok
            return this.Keep("ScanSendMessageTab", res)
        titles := [], bodies := [], panels := [], sendBtns := []
        drag := wantSend ? 0 : this.DragNew()
        for el in sc {
            ct := el.CT
            if (ct == 50004) {
                name := Trim(el.Name)
                if (name == "제목" || name == "내용") {
                    rc := el.Rect
                    this.DragAdd(drag, el, ct, name, rc)
                    if (rc.w > 100 && rc.h > 0 && rc.cy >= minY && !el.Off) {
                        if (wantSend) {   ; '보내기' 전 제목 확인 / 보낸 뒤 칸이 비워졌는지
                            v := UIAHelper.GetValue(el, &hp)
                            rc.hasText := (Trim(v) != "")
                            rc.readOk  := hp   ; 값 패턴을 읽음 (F3 점검 send1 2026-10-30: 읽기 실패도 ""라 보낸 뒤 확인이 '비워짐'으로 보지 않게)
                            if (name == "제목")
                                rc.text := v
                        }
                        (name == "제목") ? titles.Push(rc) : bodies.Push(rc)
                    }
                }
            } else if (ct == 50000) {   ; 단추 (wantSend일 때만 받아 옴)
                if (Trim(el.Name) == "보내기") {
                    rc := el.Rect
                    if (rc.w > 0 && rc.h > 0) {
                        rc.enabled := el.Enabled                 ; 1 사용 가능 / 0 사용 불가 / -1 판정 불가
                        sendBtns.Push(rc)
                    }
                }
            } else if (ct == 50033) {   ; 탭 패널 ('발송업무' 탭 내용 영역)
                if (Trim(el.Name) == "발송업무") {
                    rc := el.Rect
                    this.DragAdd(drag, el, ct, "발송업무", rc)
                    if (rc.w > 0 && rc.h > 0 && !el.Off)
                        panels.Push(rc)
                }
            } else if (ct == 50019) {   ; 탭 항목
                name := Trim(el.Name)
                if (name == "발송업무") {
                    rc := el.Rect
                    this.DragAdd(drag, el, ct, name, rc)
                    if (rc.w > 0 && rc.cy >= (tabMinY ? tabMinY : minY))
                        res.sendTab := rc
                }
            } else if (ct == 50032) {
                if (!res.recModal && this.IsRecommendDialog(el))
                    res.recModal := true      ; '상담 결과 추천' 창(웹 화면 전체 대화상자)이 발송업무 칸을 덮음
            }
        }
        InPanel(rc, p) => (rc.cx >= p.x && rc.cx <= p.x + p.w && rc.cy >= p.y && rc.cy <= p.y + p.h)
        FirstIn(list) {   ; '발송업무' 패널 안의 첫 칸 (패널 밖·패널 못 찾음이면 0 - 같은 이름의 다른 칸을 덮어쓰지 않음)
            for rc in list
                for p in panels
                    if InPanel(rc, p)
                        return rc
            return 0
        }
        res.titleEdit := FirstIn(titles)
        res.bodyEdit  := FirstIn(bodies)
        inBtns := []   ; '보내기' 단추: 패널 안의 것만, 정확히 1개일 때만 (요소에 바로 누르므로 위치는 따지지 않음)
        for rc in sendBtns
            for p in panels
                if InPanel(rc, p) {
                    inBtns.Push(rc)
                    break
                }
        res.sendBtnCount := inBtns.Length
        res.sendBtn := (inBtns.Length == 1) ? inBtns[1] : 0
        res.drag := drag
        return this.Keep("ScanSendMessageTab", res)
    }

    ; [끌어오기 후보] ScanSendMessageTab 루프와 ScrollSendIntoView 직접 읽기가 함께 씀 (최적화 F3-3 2026-10-24 - 고르는 규칙을 한 곳에)
    ;  - 각 항목 = { el, rc, off } (el은 감싸개 - 쥐어 둔 동안 살아 있음)
    static DragNew() => { panel: 0, tab: 0, titles: [], bodies: [] }
    ;  - 부르는 쪽이 이름을 이미 거름 (패널·탭 = '발송업무' / 편집칸 = '제목'·'내용') / d = 0이면 담지 않음 ('보내기' 단계)
    ;  - 패널·탭은 영역이 있는 첫 것만 / 편집칸은 ScanSendMessageTab과 같은 너비 기준 (100 초과) / 화면 밖도 담음 (off)
    static DragAdd(d, el, ct, name, rc) {
        if (!d || (ct == 50033 && d.panel) || (ct == 50019 && d.tab))
            return
        if !(rc.w > 0 && rc.h > 0 && (ct != 50004 || rc.w > 100))
            return
        item := { el: el, rc: rc, off: el.Off }
        if (ct == 50033)
            d.panel := item
        else if (ct == 50019)
            d.tab := item
        else
            (name == "제목") ? d.titles.Push(item) : d.bodies.Push(item)
    }

    ; [화면 밖 발송업무 끌어오기] (2026-10-22 사용자 요청 - 페이지를 내린 채 F3를 누름, #164)
    ;  - 크롬에 '이 요소가 보이도록 스크롤' 요청만 (UIAHelper.ScrollIntoView - 클릭·키 없음, 이미 보이면 크롬이 움직이지 않음, 안쪽 스크롤 영역도 함께 움직임)
    ;  - 대상: 패널(탭 선택됨)이 있으면 그 안 '제목' 칸 -> 보이면 '내용' 칸 중 안 보이는 것 -> 칸을 못 찾으면 패널
    ;          / 패널이 없으면 '발송업무' 탭이 안 보일 때 그 탭 (부르는 쪽이 탭을 누르고 필요하면 다시 부름)
    ;    (패널 밖 같은 이름 칸 = 상담 화면 편집 모드의 다른 '제목' 칸 등은 대상이 아님 - 좌표는 화면 밖이어도 실제 위치로 읽힘)
    ;  - 반환: 요청한 대상 이름("제목 칸"/"내용 칸"/"패널"/"탭") / "" = 할 것 없음·못 찾음·요청 못 함 (err: 못 한 이유 - 칸 못 찾음 멈춤 이유에 붙음)
    ;  - v7 (design_f3 4-5): 스크롤 요청은 라이브러리 공통 UIAHelper.ScrollIntoView, '요청 미지원·실패' 로그 2줄은 err로 (멈춤 이유에 붙음)
    ;  - 최적화 F3-3 (2026-10-24): 부르기 바로 전의 ScanSendMessageTab 결과 s의 끌어오기 후보(s.drag)로 고름 -> 같은 화면을 다시 읽지 않음 (끌어오기마다 창 전체 읽기 1번 줄임)
    ;    · s가 읽기 실패·0개였으면(drag 0) 지금처럼 직접 읽음 (드문 길 - 방금 깨운 크롬을 다시 읽어 볼 수 있게)
    static ScrollSendIntoView(hwnd, s, minY, tabMinY, &err := "") {
        err := ""
        d := (IsObject(s) && s.HasOwnProp("drag")) ? s.drag : 0
        if (!d) {
            sc := UIAHelper.Scan(hwnd, UIAHelper.CondCT(50004, 50019, 50033), "발송스크롤")
            if !sc.ok
                return ""
            d := this.DragNew()
            for el in sc {
                ct := el.CT
                name := (ct == 50004 || ct == 50019 || ct == 50033) ? Trim(el.Name) : ""
                if ((ct != 50004 && name == "발송업무") || (ct == 50004 && (name == "제목" || name == "내용")))
                    this.DragAdd(d, el, ct, name, el.Rect)
            }
        }
        panel := d.panel, tab := d.tab, titles := d.titles, bodies := d.bodies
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
        if (target && !UIAHelper.ScrollIntoView(target.el, &err))   ; 못 하면 err: '스크롤 요청 미지원' / '스크롤 요청 실패'
            what := ""
        return what                                              ; 쥐어 둔 요소들은 s(또는 직접 읽은 후보)가 사라지며 저절로 놓임
    }
}

; ##########################################################
; ## [파트 3] 설정(ConfigFile: [옵션]/제품매핑/이력셋/증상목록/발송문구 - 기본값 + HK_config.ini) 및 세션 상태 저장(HK_config.ini)
; ##########################################################
;  - 읽기 틀(ConfigFile)·한 줄 바꾸기(IniTextEncode/Decode·IniFieldsPack/Unpack)는 라이브러리 구역 L7, 기본값·원본·읽기·적용·저장 계획과 확인창·상태 파일은 이 파트
;  - 0.6.0 (사용자 2026-11-06): 설정과 상태를 HK_config.ini 하나에 (예전 hud_config.ini + HK_설정.txt) - 설정은 설정 창([파트 5-1])에서만 고침, HK_설정.txt는 읽지 않음


; ==========================================================
; [세션 상태 영구 보존 및 비상 복구]
; Reload(비상 중지·F12) 시에도 고객명, 인입번호, 계약번호, 고정창 핸들이 증발하지 않도록 HK_config.ini [Session]에 씀 (0.6.0 전: hud_config.ini)
; ==========================================================
;  - v7 결정 c60 (2026-10-23): v6의 '바뀐 값만 쓰기'·'작업 중이면 미뤘다가 EndMacro에서 쓰기'를 빼고 구역 통째 쓰기 1번(IniWrite 구역 형식)으로
;    -> 파일 쓰기 1번 (v6는 키마다 1번씩 최대 9번) / 작업 중에도 바로 씀 (F1 기록·F2 계약번호 도중 1번)
;    · v6 주석의 '보안 검사 PC에서 쓰기 1번에 수십~수백 ms'는 업무 PC 실측 기록 없음 (design_cfg 12장 위험)
;    · 구역 통째 쓰기는 [Session]의 다른 키를 지우므로 EmergencyStopped도 늘 함께 씀 (평소 0 / 비상 중지 1 - 원자료 #60 의견)
;    · 개발 PC 시험(2026-10-23 cfgtest t_basics): 구역 통째 쓰기는 [Session]만 바꾸고 [HUD]·[Debug]·[Stop]은 그대로, 한글·'='가 든 값·빈 값 그대로 읽힘
;  - 값에 줄바꿈이 있으면 빈칸으로 (표 칸 안 줄바꿈 등 - 한 줄 'key=value' 형식이 깨지지 않도록)
;  - 7.0.3 (사용자 선택 2026-10-26 - 필요 없는 로직 정리): 더미 계약번호 거르기를 뺌 (계약번호에는 IsValidContractNo(더미 제외)를 지난 값만 들어옴)
;    / ARS 구분(ArsType)은 쓰지 않음 (저장만 하고 읽는 곳이 없었음 - 7.6.0부터 HUD 값 CurrentArsType / 7.8.0부터 다시 저장하고 읽음 - 아래)
;  - 7.3.0 (사용자 2026-10-27): 생년월일(CurrentBirthDate - F1 CSMS에서 읽음)도 이름·전화번호처럼 저장 (BirthDate)
;  - 7.6.0 (사용자 2026-10-27): HUD 새 값(인입유형·CSMS 이름·종류·주소 - [HUD 새 값] 전역)은 저장하지 않음 (F12·비상 중지 뒤 빈칸)
;  - 7.8.0 점검 f11 (사용자 2026-11-02 '남김'): HUD 새 값도 저장 - ArsType·ArsVerified·CsmsName·CsmsKind·CsmsAddr (0.0.1: + CsmsPhone 계약자 전화번호 숫자만)
;    (업무.txt 기록을 빼서 이 값이 남는 곳이 없어짐 -> Esc 비상 중지·F12 뒤에도 HUD·물결 메뉴에 그대로 / 지울 때(새 F1의 ForgetCsmsInfo·변수삭제)도 저장)
;  - 0.10.0 (사용자 2026-11-10): HUD CSMS 줄 계약종료일(CurrentContractEnd)도 저장 (CsmsEnd - CSMS 주소와 같은 때)
SaveSessionState(isEmergencyStopped := false) {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CurrentBirthDate
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    global CurrentArsType, CurrentArsVerified, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd
    pairs := ""
    for kv in [["CustomerName", CurrentCustomerName], ["PhoneNumber", CurrentPhoneNumber], ["LastPhone", LastRecordedPhone]
             , ["BirthDate", CurrentBirthDate]
             , ["ContractNo", CurrentContractNo], ["ProductGroup", CurrentProductGroup]
             , ["ArsType", CurrentArsType], ["ArsVerified", CurrentArsVerified ? "1" : "0"]
             , ["CsmsName", CurrentCsmsName], ["CsmsKind", CurrentCsmsKind], ["CsmsAddr", CurrentCsmsAddr], ["CsmsPhone", CurrentCsmsPhone]
             , ["CsmsEnd", CurrentContractEnd]   ; 0.10.0 계약종료일
             , ["TargetChromeHwnd", String(TargetChromeHwnd)], ["SoftphoneChromeHwnd", String(SoftphoneChromeHwnd)]
             , ["CsmsChromeHwnd", String(CsmsChromeHwnd)]   ; 0.9.0 CSMS 창 (따로 띄운 CSMS 창을 등록했을 때 - 아니면 0)
             , ["EmergencyStopped", isEmergencyStopped ? "1" : "0"]]
        pairs .= (A_Index > 1 ? "`n" : "") kv[1] "=" RegExReplace(kv[2], "[\r\n]+", " ")
    try IniWrite(pairs, HudIniFile, "Session")
    catch
        NoteWriteFail("세션 상태")
}

; [상태 저장 실패 알림] 실패할 때마다 로그 1줄 + 실행당 1회 툴팁
;  - v7 결정 c59 '빼기' (2026-10-23): 쓸 수 없는 폴더면 AppData로 옮기던 길(상태 폴더 확인 함수)을 뺌 -> 상태 파일·로그는 늘 스크립트 폴더
;  - [Q6 답 (나) 2026-10-23] 툴팁 1회는 남김: 스크립트 폴더에 쓸 수 없으면 logs에도 못 써 로그도 남지 않음 -> 알릴 길이 툴팁뿐 (원자료 #59 의견)
NoteWriteFail(what) {
    static warned := false
    try Log("CFG  " what " 쓰기 실패 (HK_config.ini)")
    if (warned)
        return
    warned := true
    Tip("⚠️ HK_config.ini 저장 실패 - 재시작 뒤 등록이 풀릴 수 있음", 4000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27) / 0.6.0 파일 이름
}

; [세션 상태 읽기] 시작 때 1번 (F12·비상 중지 새로고침 포함) - 반환: 비상 중지로 새로고침됐으면 true
;  - v7 결정 c61 (2026-10-23): [Search](직전 검색 기억) 읽기를 뺌 -> 제품 직전 검색 기억(LastProdSearch)은 메모리에만 (재시작 직후에는 비어 있음 - 제품 '직전 목록 거부'는 그대로 / 증상 기억은 6단계에서 지움)
;    (상태 파일의 옛 [Search] 구역은 읽지 않고 그대로 둠)
;  - 결정 c62 두기: 저장된 창 번호는 그 창이 있고 크롬일 때만 되살림 (SavedBrowserHwnd - v6와 같은 확인을 한 함수로)
LoadSessionState() {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CurrentBirthDate
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    global CurrentArsType, CurrentArsVerified, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd
    wasStopped := false
    if !FileExist(HudIniFile)
        return false
    try {
        CurrentCustomerName := IniRead(HudIniFile, "Session", "CustomerName", CurrentCustomerName)
        CurrentPhoneNumber  := IniRead(HudIniFile, "Session", "PhoneNumber", CurrentPhoneNumber)
        LastRecordedPhone   := IniRead(HudIniFile, "Session", "LastPhone", CurrentPhoneNumber)   ; 예전 상태 파일(항목 없음)은 현재 인입번호로 시작
        CurrentBirthDate    := IniRead(HudIniFile, "Session", "BirthDate", CurrentBirthDate)     ; 7.3.0 (7.2.0 이전 상태 파일은 항목 없음 -> 그대로 빈 값)
        CurrentContractNo   := IniRead(HudIniFile, "Session", "ContractNo", CurrentContractNo)   ; (7.0.3 정리: 더미 거르기 뺌 - 저장할 때부터 확인된 번호만 씀)
        CurrentProductGroup := IniRead(HudIniFile, "Session", "ProductGroup", CurrentProductGroup)
        ; 7.8.0 점검 f11: HUD 새 값 (7.7.x 이전 상태 파일은 항목 없음 -> 그대로 빈 값)
        CurrentArsType      := IniRead(HudIniFile, "Session", "ArsType", CurrentArsType)
        CurrentArsVerified  := (IniRead(HudIniFile, "Session", "ArsVerified", "0") == "1")
        CurrentCsmsName     := IniRead(HudIniFile, "Session", "CsmsName", CurrentCsmsName)
        CurrentCsmsKind     := IniRead(HudIniFile, "Session", "CsmsKind", CurrentCsmsKind)
        CurrentCsmsAddr     := IniRead(HudIniFile, "Session", "CsmsAddr", CurrentCsmsAddr)
        CurrentCsmsPhone    := IniRead(HudIniFile, "Session", "CsmsPhone", CurrentCsmsPhone)   ; 0.0.1 계약자 전화번호 (7.8.x 이전 상태 파일은 항목 없음 -> 그대로 빈 값)
        CurrentContractEnd  := IniRead(HudIniFile, "Session", "CsmsEnd", CurrentContractEnd)   ; 0.10.0 계약종료일 (0.9.x 이전 상태 파일은 항목 없음 -> 그대로 빈 값)
        TargetChromeHwnd    := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "TargetChromeHwnd", "0"))
        SoftphoneChromeHwnd := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "SoftphoneChromeHwnd", "0"))
        CsmsChromeHwnd      := SavedBrowserHwnd(IniRead(HudIniFile, "Session", "CsmsChromeHwnd", "0"))        ; 0.9.0 (0.8.x 이전 상태 파일은 항목 없음 -> 0)
        if (IniRead(HudIniFile, "Session", "EmergencyStopped", "0") == "1") {
            wasStopped := true
            IniWrite("0", HudIniFile, "Session", "EmergencyStopped")
        }
    }
    return wasStopped
}

; [저장된 창 번호 확인] 결정 c62 두기 - 그 번호의 창이 있고 허용 브라우저(크롬)일 때만 그 번호, 아니면 0
;  ([HWND 재사용 방어] 크롬을 다시 켠 뒤 같은 번호를 받은 다른 프로그램 창에 F1~F4가 입력하는 사고 방지)
SavedBrowserHwnd(saved) {
    try {
        if (saved != "0" && IsInteger(saved) && WinExist("ahk_id " saved) && IsBrowserExe(WinGetProcessName("ahk_id " saved)))
            return Integer(saved)
    }
    return 0
}

; ==========================================================
; [세션 변수 초기화 함수]
;  - 마지막 F1 기록 번호(LastRecordedPhone)는 지우지 않음
;    (변수삭제 뒤 다음 통화 연결 때 화면에 남은 이전 고객을 새 고객으로 기록하는 것 방지)
;  - 부르는 곳: F3 팝업 [F3]·[F4] 보내기 확인 뒤 / 물결 키 메뉴 [F8] 변수삭제 (VarPick "reset" - 7.6.0, 예전 F4 팝업 변수삭제 줄 / 0.0.1 전에는 [F7])
;  - 7.6.0 (사용자 2026-10-27): HUD에 보이고 붙이는 값을 모두 지움 -> HUD 세 줄이 모두 '-' (새 값 인입유형·CSMS 이름·종류·주소 포함)
; ==========================================================
ResetSessionVariables() {
    global CurrentContractNo, CurrentProductGroup, CurrentCustomerName
    global CurrentPhoneNumber, Step3Context, PrevHwnd
    global AiClickContract   ; 같은 계약 AI 추천 생략 기억 (개선사항 12번 ② - 변수삭제 때 함께 지움, 메모리만이라 저장할 것 없음 / F2 6단계가 이 전역을 빼면 이 줄도 뺌)
    global CurrentBirthDate  ; 7.3.0 (사용자 2026-10-27): 생년월일도 지움
    global CurrentArsType, CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr   ; 7.6.0 HUD 새 값 (7.8.0부터 상태 파일에도 저장 - 아래 SaveSessionState가 지운 값으로 씀)
    global CurrentCsmsPhone     ; 0.0.1 계약자 전화번호 (CSMS '휴대폰번호')도 지움
    global CurrentContractEnd   ; 0.10.0 계약종료일 (HUD CSMS 줄 끝)도 지움
    global CurrentArsVerified   ; 7.6.0 H7: HUD 이름 뒤 '(확인)'도 지움
    global HudInPrev            ; 0.6.0 UI/UX H1: 값을 모두 지웠으므로 '이전' 표시도 끔
    AiClickContract     := ""
    HudInPrev           := false
    CurrentContractNo   := ""
    CurrentProductGroup := ""
    CurrentCustomerName := ""
    CurrentPhoneNumber  := ""
    CurrentBirthDate    := ""
    CurrentArsType      := "", CurrentArsVerified := false
    CurrentCsmsName     := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentCsmsPhone := "", CurrentContractEnd := ""
    Step3Context        := {}
    PrevHwnd            := 0
    SaveSessionState()
    UpdateHud()
}

; ==========================================================
; [설정 형식 경고] ConfigNotice.AddWarnings (라이브러리 구역 ConfigFile.Load가 부름 - 0.7.0까지 라이브러리 [약속] 이름)
;  - 0.6.0 사용자 선택 (2026-11-07 '추천대로'): 작업 뒤 띄우던 '설정 값 확인' 확인창(ShowConfigNotice)과 그 미루기(작업·확인창·팝업·콜대기·재확인·추천 감시 - 여섯 조건,
;    우선순위 -1 타이머 0.5초 다시 확인 - w78)를 뺌 -> 경고는 실행 로그에만 (라이브러리 ConfigFile.Load가 부르기 전에 'CFG  설정 [구역]: 경고' 줄을 이미 남김)
;    · 까닭: 0.6.0부터 설정 창이 검사한 값만 저장해 이 확인창은 HK_config.ini를 손으로 고친 때에만 뜸 (설정 값 검사·경고 글은 ParseOptions 등 그대로)
;  - 원문은 git 0.5.0의 이 자리
; ==========================================================
;  - 0.10.0 재점검 rk-4 (2026-11-10): 단축키 '키_…' 줄이 고를 수 없는 키면 화면 안내 한 번 (셋째 점검 rk3-1: 모르는 이름은 뺌) (KeyTbl.note -> 시작 안내 끝 ' · ⚠️ …')
;    (그 키만 기본 키로 돌아가 바꾼 키가 왜 안 되는지 모르게 되던 것 - 실사용판은 로그도 없음 / 다른 [옵션] 경고는 지금처럼 로그만)
;  - 0.10.0 셋째 점검 rk3-1 (2026-11-10 - 보수적으로): 실제로 그 키가 기본 키로 돌아간 경고('고를 수 없는 키라 기본값')만 안내
;    · 모르는 '키_…' 이름(지운 기능이 남긴 '키_마이크' 등 - 그 줄은 무시될 뿐 키는 그대로)·같은 줄 두 번(아래 값을 씀)은 안내하지 않음 (다른 옵션처럼 로그만 - 설정 창 [저장]이 [Option]을 다시 써서 사라짐)
;    · 이미 정한 안내(KeysApply의 '단축키 등록 실패…'·'단축키 설정이 맞지 않아 기본 키로'(표 전체) - ConfigFile.Load가 이 함수보다 먼저 ApplyOptions를 부름)는 덮지 않음
class ConfigNotice {
    static AddWarnings(label, warnings) {   ; (경고 줄은 라이브러리가 이미 로그에 남김)
        if (KeyTbl.note != "")
            return
        for w in warnings
            if RegExMatch(w, "번째 줄: 키_\S+ 값 .*고를 수 없는 키라 기본값") {
                KeyTbl.note := "단축키 설정 일부가 맞지 않아 기본 키로"
                return
            }
    }
}

; ==========================================================
; [설정 원본] 0.6.0 (사용자 2026-11-06 '설정 창 하나로 모든 설정 · 이제 설정.txt는 없는 파일 · 기본값은 실행 파일에')
;  - 설정 = 스크립트 안 기본값(SettingsDefault) + 설정 창에서 고친 값(HK_config.ini) - HK_설정.txt는 어디서도 읽지 않음
;  - HK_config.ini 구역 (고친 구역만 있음 - 없으면 기본값 / 설정 창 [저장]이 기본값과 같은 구역은 지움 -> 판을 올려 기본값을 바꾸면 안 고친 구역은 새 기본값):
;     · [Product] 제품매핑 / [Symptom] 증상목록 / [History] 이력셋 : N=줄 수, 1=…, 2=… (줄마다 칸을 IniFieldsPack - 라이브러리 L7 / 'N' 키가 있으면 고친 구역)
;       (제품매핑 칸: 제품군|검색단어|제품(중) 위치|제품(소) 위치 / 증상: 팝업 이름|검색어 / 이력셋: 제목|내용 - 단축키는 차례대로 F1~F12, 사용자 2026-11-06)
;     · [Send] Title·Body (IniTextEncode) / [Option] 기본값과 다른 [옵션] 키만 '키=값' / [HUD] Alpha·ClickThrough·FontSize·WidthPct (+ X·Y 자리)
;  - 원본 함수 SettingsSrc를 ConfigFile(라이브러리 L7)에 넘김 -> stamp = 설정 세대(SettingsGen, 설정 창 [저장] 때 +1) - 세션 저장으로 파일이 자주 바뀌어도 다시 읽지 않음
;  - 쓰기는 모두 IniWrite·IniDelete(HudIniFile) - 실사용판 기계 검사가 받는 쓰기만 (배포본_만들기.ps1 ②)
; ==========================================================
SettingsSrc(section) {
    global SettingsGen
    if (section == "옵션")
        return { text: SettingsOptionText(), stamp: SettingsGen }
    return { text: SettingsCurrent(section), stamp: SettingsGen }   ; (0.6.0 전반 점검 A5: 늘 참이던 found를 뺌 - 라이브러리 L7이 더 보지 않음)
}

; [구역 지금 값] 고친 값이 있으면 그 값, 없으면 기본값 (제품매핑·증상목록·이력셋 = 줄 배열, 발송문구 = { title, body }) - 설정 창이 열 때도 씀
SettingsCurrent(section) {
    v := SettingsSaved(section)
    return IsObject(v) ? v : SettingsDefault(section)
}

; [구역 이름 -> ini 구역·칸 수] 줄 목록 구역만 (발송문구·옵션은 "")
SettingsSecInfo(section) {
    static info := Map("제품매핑", { ini: "Product", n: 4 }, "증상목록", { ini: "Symptom", n: 2 }, "이력셋", { ini: "History", n: 2 })
    return info.Has(section) ? info[section] : ""
}

; [고친 값] HK_config.ini에 그 구역이 있으면 값, 없으면 "" ('N'이 숫자가 아니면 없음으로 봄 - 기본값)
SettingsSaved(section) {
    global HudIniFile
    static none := Chr(1)   ; '키 없음' 표시 (값에 나오지 않는 글자)
    ;  - 0.6.0 점검 v60-a1·l5: 키 하나씩 읽음 (구역 통째 읽기는 구역 글이 약 6만 5천 자를 넘으면 빈 값 - 개발 PC 실측. 키 하나는 됨)
    if (section == "발송문구") {
        tt := SettingsIniKey("Send", "Title", none), bb := SettingsIniKey("Send", "Body", none)
        if (tt == none && bb == none)
            return ""
        return { title: IniTextDecode((tt == none) ? "" : tt), body: IniTextDecode((bb == none) ? "" : bb) }
    }
    info := SettingsSecInfo(section)
    if !IsObject(info)
        return ""
    n := SettingsIniKey(info.ini, "N", "")
    if !RegExMatch(n, "^\d{1,4}$")
        return ""
    rows := []
    Loop Integer(n) {
        f := IniFieldsUnpack(SettingsIniKey(info.ini, A_Index, ""))
        while (f.Length < info.n)
            f.Push("")
        rows.Push(f)
    }
    return rows
}

; [ini 키 하나] 값 글 그대로 (파일·구역·키가 없으면 def) - 0.6.0 점검 v60-a1
SettingsIniKey(sec, key, def := "") {
    global HudIniFile
    v := def
    try v := IniRead(HudIniFile, sec, key, def)
    return v
}

; [ini 구역 통째] -> Map(키 -> 값 글 그대로) (파일·구역이 없으면 빈 Map)
SettingsIniSection(sec) {
    global HudIniFile
    m := Map()
    t := ""
    try t := IniRead(HudIniFile, sec)
    Loop Parse, t, "`n", "`r" {
        if (p := InStr(A_LoopField, "="))
            m[SubStr(A_LoopField, 1, p - 1)] := SubStr(A_LoopField, p + 1)
    }
    return m
}

; [옵션 글] [Option] 구역 -> ParseOptions가 읽는 '키 = 값' 줄 (값은 IniTextDecode)
SettingsOptionText() {
    s := ""
    for k, v in SettingsIniSection("Option")
        s .= k " = " IniTextDecode(v) "`n"
    return s
}

; [기본값] 0.6.0 (사용자 2026-11-06 '기본값을 실행 파일에') - 개발 PC HK_설정.txt 내용 그대로 ('노트북' 줄 포함 / 발송문구 이름은 {상담사} - 상담사 이름 기본값은 빈칸)
;  - 부를 때마다 새 배열 (받는 쪽이 고쳐도 기본값이 바뀌지 않게)
SettingsDefault(section) {
    switch section {
        case "제품매핑":
            rows := []
            for line in StrSplit("
            (
            TV|TV|1|1
            건조기|의류건조기|1|1
            공기청정기|공기청정기|1|1
            김치냉장고|김치냉장고|1|1
            무선청소기|청소기|1|1
            복합로봇청소기|청소기|1|2
            상냉장|냉장고|2|1
            스탠바이미|TV|1|7
            안마의자|안마의자|1|1
            얼음정수기냉장고|냉장고|2|3
            워시타워(세탁기)|워시타워|1|1
            전기레인지|전기레인지|1|1
            정수기|정수기|1|1
            통돌이|세탁기|1|2
            광파오븐|광파오븐|1|1
            스탠드에어컨(2in1)|에어컨|2|1
            일반냉장고|냉장고|2|4
            스타일러|스타일러|1|2
            양문형|냉장고|2|1
            벽걸이에어컨|에어컨|2|3
            제습기|제습/가습기|1|1
            가습기|제습/가습기|1|2
            워시콤보|세탁기|1|1
            바스에어시스템|환기시스템|1|1
            세탁기(드럼스팀)|세탁기|1|1
            스탠드에어컨(싱글)|에어컨|2|2
            상업용스탠드에어컨|에어컨|1|3
            워시타워컴팩트|워시타워|1|1
            식기세척기|식기세척기|1|1
            미니워시|세탁기|1|3
            노트북|노트북|1|1
            )", "`n", "`r")
                rows.Push(StrSplit(line, "|"))
            return rows
        case "증상목록":
            return [["계약 관련", "계약 관련"], ["결제 방법", "결제 방법"], ["케어십 해지", "케어십 해지"]
                  , ["계약 해지/반환", "계약 해지/반환"], ["명의 변경/상이", "명의 변경"]]   ; (0.6.0 사용자 요청 2026-11-07 '증상에 유지 관리 지우자': 6개 -> 5개)
        case "이력셋":
            return [["[효성] {계약번호}", "[효성] {계약번호}"]
                  , ["[효성] 납부정보 변경", "[효성] {계약번호}`n문의내용 : 납부정보 변경`n처리내용 : 변경 완료"]
                  , ["[효성] 케어십 해지", "[효성] {계약번호}`n문의내용 : 케어십 해지`n처리내용 : 해지 완료"]
                  , ["★[구독 미완료 양식] (해지)", "★[구독 미완료 양식]`n① 계약자와 관계 (본인 여부) : 본인`n② 계약정보 확인 여부 : Y`n③ 연락처 : 전1`n④ 계약유형 : 구독`n⑤ 업무유형 : 구독해지`n⑥ 문의내용 : {계약번호} /"]]
        case "발송문구":
            body := "
            (
            LG전자 고객센터 {상담사}입니다.

            고객님, 어렵게 연락 주시고도 좋은 말씀해 주셔서 제가 상담을 잘 마칠 수 있었습니다. 어렵게 연결 되었던 만큼, 상담이 도움이 되었길 바랍니다.

            언제든 연락 주시면 늘 최선을 다해 상담 하겠습니다. 언제나 기분 좋은 일들만 가득하시길 바라겠습니다. 감사합니다.

            ※ 가전구독 결제 및 계약 정보 확인/변경은 LGE.COM 앱 또는 홈페이지에서 간편하게 이용하실 수 있습니다.
            ▶ LG전자 가전구독 홈페이지 바로가기 ☞ https://www.lge.co.kr/care-solutions
            ▶ ① 결제정보 변경 (로그인→마이페이지 [구독관리]→계약현황 하단 [납부방법 변경]) *계약자 명의 결제 수단만 변경가능 ② 멤버십포인트 요금 차감신청 (로그인→마이페이지 [구독관리]→계약현황 하단 [멤버십포인트]) ③ 정기방문/자가관리 일정 (로그인→마이페이지 [구독관리]→[방문일정/예약])
            ▶ LG전자 고객센터: 1544-7777 (ARS `"구독`" 선택)
            )"
            return { title: "[LG전자] 고객님, 안녕하세요.", body: body }
    }
    return ""
}

; ---------- [제품매핑] 줄 배열 -> Map(제품군 -> { mid, midIndex, subIndex }) ----------
;  - 칸: 제품군 | 검색단어(비면 제품군) | 제품(중) 위치 | 제품(소) 위치 (1 이상의 숫자가 아니면 1)
ProductRowsParse(rows) {
    result := Map(), warnings := []
    for r in rows {
        k := Trim(r.Length >= 1 ? r[1] : "")
        if (k == "") {
            warnings.Push(A_Index "번째 줄: 제품군 이름이 비어 있어 무시했습니다")
            continue
        }
        mid := (r.Length >= 2 && Trim(r[2]) != "") ? Trim(r[2]) : k
        if (result.Has(k))
            warnings.Push(A_Index "번째 줄: 제품군 '" k "'이(가) 중복되어 아래쪽 값을 사용합니다")
        result[k] := { mid: mid, midIndex: ToIndex(r.Length >= 3 ? Trim(r[3]) : "", 1), subIndex: ToIndex(r.Length >= 4 ? Trim(r[4]) : "", 1) }
    }
    if (result.Count == 0)   ; (개선사항 9번 ② - 매핑이 0개면 F2가 세일즈포스 입력 전에 멈춤)
        warnings.Push("제품매핑이 비어 있습니다 (설정 창 제품매핑 탭에서 넣을 때까지 F2는 세일즈포스 입력 전에 멈춥니다)")
    return { data: result, warnings: warnings }
}

ApplyProductMap(data) {
    global ProductMap
    ProductMap := data
    RefreshScreenLabels()   ; v7 - 오류 파일 라벨 목록에 제품군·검색어 이름 (q_answers Q2)
    return true
}

; ---------- [증상목록] 줄 배열 -> [{ name, keyword }] (검색어가 비면 이름) / 비어 있으면 기본 목록 ----------
SymptomRowsParse(rows) {
    parsed := [], warnings := []
    for r in rows {
        name := Trim(r.Length >= 1 ? r[1] : ""), kw := Trim(r.Length >= 2 ? r[2] : "")
        if (name == "") {
            warnings.Push(A_Index "번째 줄: 팝업 이름이 비어 있어 무시했습니다")
            continue
        }
        parsed.Push({ name: name, keyword: (kw != "" ? kw : name) })
    }
    if (parsed.Length == 0) {
        warnings.Push("증상 목록이 비어 있어 기본 목록을 씁니다")
        for r in SettingsDefault("증상목록")
            parsed.Push({ name: r[1], keyword: r[2] })
    } else if (parsed.Length > 11)
        warnings.Push("증상이 " parsed.Length "개입니다. 팝업에는 F1~F11 (11개)까지만 표시됩니다")
    return { data: parsed, warnings: warnings }
}

ApplySymptomList(data) {
    global SymptomList
    if (data.Length == 0)
        return false          ; (SymptomRowsParse가 기본 목록으로 채우므로 오지 않음 - 그래도 기존 목록 유지)
    SymptomList := data
    RefreshScreenLabels()   ; v7 - 오류 파일 라벨 목록에 증상 이름·키워드 (q_answers Q2)
    return true
}

; ---------- [이력셋] 줄 배열 -> Map("F1" -> { title, body }) - 단축키는 차례대로 F1~F12 (사용자 2026-11-06) ----------
;  - 제목이 비면 '항목 F1' / 내용이 비면 제목 (예전과 같음) / 13번째부터는 넣지 않고 경고
;  - v7 결정 c68: 이력셋이 없을 때의 코드 안 옛 기본 이력셋은 없음 (0.6.0: 기본 이력셋 4개는 SettingsDefault - 설정 창에서 모두 지우면 F4 팝업은 안내 한 줄)
HistoryRowsParse(rows) {
    result := Map(), warnings := []
    for r in rows {
        if (A_Index > 12) {
            warnings.Push("이력셋이 " rows.Length "개입니다. F4 팝업에는 F1~F12 (12개)까지만 들어갑니다")
            break
        }
        key := "F" A_Index
        title := Trim(r.Length >= 1 ? r[1] : ""), body := Trim(r.Length >= 2 ? r[2] : "", "`r`n")
        if (title == "")
            title := "항목 " key
        result[key] := { title: title, body: (body == "" ? title : body) }
    }
    return { data: result, warnings: warnings }
}

ApplyHistoryTemplates(data) {
    global HistoryTemplates
    HistoryTemplates := data
    return true
}

; ---------- [발송문구] { title, body } -> 그대로 (비면 기본값 + 경고) ----------
SendTextParse(d) {
    warnings := []
    title := Trim(d.HasOwnProp("title") ? d.title : ""), body := Trim(StrReplace(d.HasOwnProp("body") ? d.body : "", "`r`n", "`n"), "`n")
    if (title == "") {
        warnings.Push("발송문구 제목이 비어 있어 기본 제목을 씁니다")
        title := SettingsDefault("발송문구").title
    }
    if (Trim(body, " `t`n") == "") {
        warnings.Push("발송문구 내용이 비어 있어 기본 내용을 씁니다")
        body := SettingsDefault("발송문구").body
    }
    return { data: { title: title, body: body }, warnings: warnings }
}

ApplySendMessage(d) {
    global SendTitleText, SendContentText
    SendTitleText := d.title
    SendContentText := d.body
    return true
}

; ---------- [옵션] ----------
; 개선사항 2-3 (2026-10-22 사용자 요청: 추천대로) - 사용자가 바꿔 볼 만한 값 (0.6.0: 설정 창 화면·동작·발송문구 탭 - HK_config.ini [Option]에는 기본값과 다른 키만)
;  - 키 목록·기본값·범위는 OptionSpecs 한 곳 (기본값 = 예전 코드 값 그대로 / 전역 변수의 처음 값과 같게 둘 것)
;  - 서랍 판정 기준선·AI 추천 영역·위치 기준은 업무 PC 실측 안전 기준이라 옵션으로 빼지 않음 (잘못 바꾸면 엉뚱한 곳을 누르거나 매번 멈춤)
;  - 적용: 설정 창 [저장] 때 바로 (ApplyOptions) - 팝업 투명도 = 다음 팝업부터 / 추천 대기 = 다음 감시부터 / 로그 켜기·끄기 = 바로
;    / 로그 보관일 = 다음 정리(스크립트 시작·F12 새로고침·켜 둔 채 날짜가 바뀔 때 - 0.12.0) 때
;  - kind: "num" (정수, min~max 범위 - 밖이면 경고 후 기본값) / "text" (빈 값이면 기본) / "onoff" (켜기·끄기)
;          / v7 "dec" (소수 - 소수점 '.' 아래 2자리까지, min~max) / v7 "name" (항목 이름 - 빈 값 그대로, maxLen자까지)
;  - v7 새 키 4개 (2026-10-23 사용자 답 - 결정 c1): 대기배율(WaitScale)·재확인초(StaleRecheckSec)·CSMS조회(CsmsLookupOn)·처리결과(F3ResultTarget)
;    (예외: '처리결과'는 사용자 결정으로 넣는 항목 '이름' - F3가 목록에서 이 이름과 같은 항목이 정확히 1개일 때만 고르고, 없거나 여럿이면 누르지 않음)
;  - 0.6.0 (사용자 2026-11-06): 'HUD투명도'·'HUD글자크기'를 뺌 (설정 창 화면 탭 값 하나 - [HUD] Alpha·FontSize) / '로그' 기본 켜기 (예전: 줄이 없으면 hud_config.ini [Debug] Log)
;    / 새 키 '상담사'(발송문구 {상담사} - 기본 빈칸, 사용자가 처음에 넣음)·'납부방법줄'(F3 [F2]·[F4] 줄 - 예전 코드 고정 문구)
;  - 0.6.0 사용자 요청 (2026-11-07 개발 PC 설정 창 확인 '기본 검색어 항목 삭제. 못 읽으면 오류 표시'): '기본검색어'를 뺌
;    (HK_config.ini에 옛 키가 남아 있으면 ParseOptions가 '알 수 없는 옵션' 경고 로그 한 줄 - 조용히 넘기는 목록은 두지 않음, 0.6.0은 아직 넘기지 않은 판)
;  - 0.10.0 (사용자 2026-11-10 '모든 단축키를 바꿀 수 있게'): 단축키 키 25개 '키_…' (kind "key" - 값 = 키 글자, 기본값 = KeyActs·팝업 F1~F12 / act = 단축키 표 id)
;    · 설정 창 '단축키' 탭이 고침 / 기본값과 같으면 [Option]에 쓰지 않음 (다른 옵션과 같은 틀) / 적용 = ApplyOptions -> KeysApply (바로)
OptionSpecs() {
    static specs := 0
    if IsObject(specs)
        return specs
    specs := [
        { key: "팝업투명도", kind: "num",   def: 225,         min: 120, max: 255 },   ; PopupManager.Alpha
        { key: "추천대기초", kind: "num",   def: 20,          min: 5,   max: 120 },   ; RecommendWaitSec (초)

        { key: "로그",       kind: "onoff", def: true },   ;@실사용 빼기 - LogEnabled (0.6.0: 기본 켜기)
        { key: "로그보관일", kind: "num",   def: 14,          min: 1,   max: 365 },   ;@실사용 빼기 - LogKeepDays (일 - 실행 로그·오류 파일)
        { key: "대기배율",   kind: "dec",   def: 1.0,         min: 0.5, max: 3.0 },   ; WaitScale (v7 - 화면 준비 조건 대기 한도에 곱함)
        { key: "재확인초",   kind: "num",   def: 10,          min: 3,   max: 30 },    ; StaleRecheckSec (v7 - F1 직전 고객 화면 재확인, 초)
        { key: "CSMS조회",   kind: "onoff", def: true },                               ; CsmsLookupOn (v7 - F1 끝 CSMS 조회)
        { key: "처리결과",   kind: "name",  def: "기타_기타", maxLen: 30 },         ; F3ResultTarget (v7 - "" = F3 처리결과 단계 건너뜀)
        { key: "단계기록",   kind: "onoff", def: true },   ;@실사용 빼기 - StepLogOn (라이브러리 전역 - 사용자 요청 2026-10-24: 작업 중 조건 대기 'WAIT' 줄)
        { key: "같은키간격", kind: "num",   def: 150,         min: 0,   max: 2000 },  ; KeyQ.dupMs (7.7.1: 같은 F키를 이 ms 안에 두 번 = 둘째 버림, 0 = 끔)
        { key: "상담사",     kind: "name",  def: "",          maxLen: 20 },           ; AgentName (0.6.0 - 발송문구 {상담사})
        { key: "납부방법줄", kind: "text",  def: "{제품군} 납부방법 변경 완료 하였습니다." },   ; PayLineText (0.6.0 - {제품군} = 제품군)
        { key: "재통화문구", kind: "name",  def: "[재통화] {오늘} 고객요청", maxLen: 60 } ]   ; RecallLine (0.10.0 Shift+F4 - 'name'이라 빈 값 그대로 = 이력셋만, 사용자 2026-11-10)
    for id in KeyIds() {   ; 0.10.0 단축키 (차례 = 설정 창 줄 차례)
        a := KeyAct(id)
        specs.Push({ key: a.opt, kind: "key", def: a.def, act: id })
    }
    return specs
}

; [옵션] 글 읽기 -> { data: Map(키 -> 값), warnings }
;  - 0.6.0: 글은 HK_config.ini [Option] (SettingsOptionText - 설정 창이 검사한 값만 씀 / 손으로 고친 값은 여기서 걸러짐)
;  - '#'·';'로 시작하는 줄과 빈 줄은 무시 / 키는 띄어 쓰기·영문 대소문자를 무시 ('팝업 투명도'·'csms조회'도 같은 키)
;  - 모르는 키·'=' 없는 줄은 무시하고 경고 / 숫자가 아닌 값·범위 밖 숫자는 경고 후 기본값 (검토 지적 #22 2026-10-22)
;    (실사용판 2026-11-02: 로그·로그보관일·단계기록 줄은 값 검사·경고 없이 무시 - 아래 넣기 줄, OptionSpecs에서도 빠짐)
;  - 경고 문구의 값은 20자까지만 (설정 글자 - 고객 정보 아님)
ParseOptions(text) {
    data := Map(), warnings := []
    lookup := Map(), lookup.CaseSense := "Off"   ; 'hud투명도'처럼 영문 대소문자를 달리 써도 같은 키
    keyList := ""
    for s in OptionSpecs() {
        lookup[s.key] := s
        if (s.kind != "key")   ; (0.10.0: 단축키 25개는 경고 글에 '키_…' 한 마디로 - 글이 너무 길어지지 않게)
            keyList .= (keyList != "" ? ", " : "") s.key
    }
    keyList .= ", 키_…(단축키)"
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
        ; (실사용판 2026-11-02 점검 parity-2·text-1: 로그·로그보관일·단계기록 줄은 값도 보지 않고 경고 없이 무시 - 그 판에는 없는 기능, OptionSpecs에서도 빠져 '쓸 수 있는 키'에 안 나옴)
        ;@실사용 넣기: if (k = "로그" || k = "로그보관일" || k = "단계기록")
        ;@실사용 넣기: continue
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
                if (n < s.min || n > s.max) {   ; 범위 밖이면 기본값 (검토 지적 #22 2026-10-22)
                    warnings.Push(lineNo "번째 줄: " s.key " " Short(v) "은(는) 범위(" s.min "~" s.max ") 밖이라 기본값 " s.def "을(를) 씁니다")
                    n := s.def
                }
                data[s.key] := n
            case "dec":     ; v7 새 종류 (대기배율): '1'·'1.5'·'0.75' (소수점은 '.' / 아래 2자리까지 - design_cfg 4.1)
                if !RegExMatch(v, "^\d{1,2}(\.\d{1,2})?$") {
                    warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'이(가) 숫자(예: 1.5)가 아니어서 기본값 " s.def "을(를) 씁니다")
                    data[s.key] := s.def
                    continue
                }
                n := Float(v)
                if (n < s.min || n > s.max) {
                    warnings.Push(lineNo "번째 줄: " s.key " " Short(v) "은(는) 범위(" s.min "~" s.max ") 밖이라 기본값 " s.def "을(를) 씁니다")
                    n := s.def
                }
                data[s.key] := n
            case "key":     ; 0.10.0 단축키 키 글자 (그 기능이 고를 수 있는 키만 - KeySpecOk / 겹침은 KeysFromOpt가 표 전체로 봄)
                if KeySpecOk(s.act, v)
                    data[s.key] := v
                else {
                    warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) 고를 수 없는 키라 기본값 " KeyLabel(s.def) "을(를) 씁니다")
                    data[s.key] := s.def
                }
            case "text":
                data[s.key] := (v != "") ? v : s.def   ; 빈 값이면 기본값 (경고 없음)
            case "name":    ; v7 새 종류 (처리결과·0.6.0 상담사): 빈 값 그대로 / 줄이 없으면 기본값 (OptionValue) / 너무 길면 경고 후 기본값
                if (StrLen(v) > s.maxLen) {
                    warnings.Push(lineNo "번째 줄: " s.key " 값이 " s.maxLen "자를 넘어 기본값 " ((s.def != "") ? s.def : "(빈칸)") "을(를) 씁니다")
                    data[s.key] := s.def
                } else
                    data[s.key] := v
            case "onoff":
                if RegExMatch(v, "i)^(켜기|켬|켜짐|on|1|true)$")
                    data[s.key] := true
                else if RegExMatch(v, "i)^(끄기|끔|꺼짐|off|0|false)$")
                    data[s.key] := false
                else {
                    warnings.Push(lineNo "번째 줄: " s.key " 값 '" Short(v) "'은(는) '켜기'·'끄기'가 아니어서 기본값 " (s.def ? "켜기" : "끄기") "를 씁니다")
                    data[s.key] := s.def
                }
        }
    }
    return { data: data, warnings: warnings }
}

; [옵션] 값 하나: 있으면 그 값, 없으면 OptionSpecs의 기본값
OptionValue(data, key) {
    if data.Has(key)
        return data[key]
    for s in OptionSpecs() {
        if (s.key = key)
            return s.def
    }
    return ""
}

; [옵션] 적용 (ConfigFile.Load가 [옵션]을 다시 읽을 때마다 - 시작·설정 창 [저장] 뒤 / 없는 키 = 기본값)
;  - 값이 바뀌었을 때만 실행 로그 1줄 'CFG  [옵션] 적용: …' (처음 읽을 때 고친 키가 없으면 기록 생략 - 평소 시작 로그를 늘리지 않음)
;  - 로그를 끄는 경우: 적용 줄을 먼저 남기고 끔 / 켜는 경우: 켠 뒤 남김 / 처음 적용에서 끄는 경우는 적용 줄도 남기지 않음 (검토 지적 #20 2026-10-22)
;  - 상담사 이름은 로그에 글자 수만 (0.6.0)
ApplyOptions(data) {
    global RecommendWaitSec, LogEnabled, LogKeepDays   ;@실사용 대신: global RecommendWaitSec
    global WaitScale, StaleRecheckSec, CsmsLookupOn, F3ResultTarget, StepLogOn, OptCurrent, AgentName, PayLineText, RecallLine
    static lastSummary := ""   ;@실사용 빼기
    OptCurrent := data                  ; 0.6.0 설정 창이 열 때 칸 값으로 씀
    popupA := OptionValue(data, "팝업투명도")
    recSec := OptionValue(data, "추천대기초")

    keep   := OptionValue(data, "로그보관일")   ;@실사용 빼기
    logOn  := OptionValue(data, "로그")   ;@실사용 빼기 - 0.6.0: 기본 켜기 (예전: 줄이 없으면 hud_config.ini [Debug] Log)

    PopupManager.Alpha := popupA        ; 다음 팝업부터 (지금 떠 있는 팝업은 그대로 - Show가 띄울 때 적용)
    RecommendWaitSec  := recSec         ; 다음 감시부터 (StartRecommendWatcher가 RecommendWatchMaxMs로 옮김)

    LogKeepDays       := keep   ;@실사용 빼기 - 다음 정리 때 (스크립트 시작·켜 둔 채 날짜가 바뀔 때 CleanupOldLogs - 0.12.0)
    WaitScale         := OptionValue(data, "대기배율")   ; v7 - 다음 조건 대기부터
    StaleRecheckSec   := OptionValue(data, "재확인초")   ; v7 - 다음 재확인부터
    CsmsLookupOn      := OptionValue(data, "CSMS조회")   ; v7 - 다음 F1부터
    F3ResultTarget    := OptionValue(data, "처리결과")   ; v7 - 다음 F3부터 ("" = 처리결과 단계 건너뜀)
    ; (실사용판 2026-11-02: 로그·로그보관일·단계기록은 없음 / 단계기록은 늘 끔 = 라이브러리 조건 대기의 'WAIT' 줄 계산도 안 함)
    StepLogOn         := OptionValue(data, "단계기록")   ;@실사용 대신: StepLogOn := false   ; 사용자 요청 2026-10-24 - 다음 조건 대기부터 (라이브러리 WaitUntil의 'WAIT' 줄)
    KeyQ.dupMs        := OptionValue(data, "같은키간격") ; 7.7.1 - 다음 F키 누름부터 (KeyQueueDup)
    AgentName         := OptionValue(data, "상담사")     ; 0.6.0 - 다음 F3부터 (BuildSendContentText)
    PayLineText       := OptionValue(data, "납부방법줄") ; 0.6.0 - 다음 F3부터 (SendPayLine)
    RecallLine        := OptionValue(data, "재통화문구") ; 0.10.0 - 다음 Shift+F4부터 (RecallPasteText)
    kb := KeysFromOpt(data)             ; 0.10.0 - 단축키 표 (등록은 맨 끝 KeysApply - 로그 켜기·끄기 뒤, 점검 gap-2)
    RefreshScreenLabels()               ; v7 - 오류 파일 라벨 목록에 처리결과 이름 (q_answers Q2)

    ;@실사용 빼기 시작 - 실사용판: '[옵션] 적용' 로그 줄·로그 켜기/끄기
    summary := "팝업투명도 " popupA " · 추천대기초 " recSec
             . " · 로그 " (logOn ? "켜기" : "끄기") " · 로그보관일 " keep
             . " · 대기배율 " WaitScale " · 재확인초 " StaleRecheckSec " · CSMS조회 " (CsmsLookupOn ? "켜기" : "끄기")
             . " · 처리결과 " ((F3ResultTarget != "") ? F3ResultTarget : "(건너뜀)") " · 단계기록 " (StepLogOn ? "켜기" : "끄기")
             . " · 같은키간격 " KeyQ.dupMs " · 상담사 " ((AgentName != "") ? StrLen(AgentName) "자" : "(빈칸)")
             . " · 납부방법줄 " (data.Has("납부방법줄") ? "고침" : "기본")
             . (data.Has("재통화문구") ? " · 재통화문구 " ((RecallLine != "") ? "고침" : "(빈칸)") : "")   ; 0.10.0 (기본값이면 0.9.0과 같은 글 - 문구 글자는 남기지 않음)
             . (KeysIsDefault(kb) ? "" : " · 단축키 바꿈")   ; 0.10.0 (바꾼 키 이름은 KeysApply 'KEY  단축키 적용' 줄 - 기본값이면 0.9.0과 같은 글)
    first   := (lastSummary == "")      ; 이번이 처음 적용인지 (갱신 전에 잡아 둠 - 검토 지적 #20)
    changed := (summary != lastSummary) && (!first || data.Count > 0)
    lastSummary := summary
    if (changed && logOn)
        LogEnabled := true
    if (changed && (logOn || !first))   ; 처음 적용에서 끄는 경우는 기록하지 않음 (실행 중에 끄는 경우만 지금처럼 적용 줄을 남기고 끔)
        Log("CFG  [옵션] 적용: " summary)
    LogEnabled := logOn                 ; 로그 켜기/끄기는 바로
    ;@실사용 빼기 끝
    KeysApply(kb)                       ; 0.10.0 - 단축키 표를 바로 등록 (바뀐 것이 없으면 다시 등록하지 않음 - [파트 0-2] / 로그를 끄면 KEY 줄도 안 씀 - 점검 gap-2)
    return true
}

; ==========================================================
; [옛 상태 파일 옮기기] 0.6.0 (사용자 2026-11-06 'hud_config.ini를 config.ini 하나로') - 시작 때 1번
;  - HK_config.ini가 없고 hud_config.ini가 있으면 [HUD]·[Session]·[Stop] 구역을 통째로 옮겨 담음 (HUD 모양·위치·창 등록·상담 기억값·비상 중지 기록)
;    + 전체판: [Debug] Log=0 -> [Option] 로그=끄기 / 옛 [Search]·[SubLists]는 옮기지 않음 (읽는 곳 없음)
;  - 옛 파일은 지우지 않음 (실사용판은 파일을 지울 수 없음 · 되돌리기용) / 새로 까는 PC에는 옛 파일이 없어 아무것도 안 함
;  - 반환: 로그에 남길 한 줄 (옮긴 것이 없으면 "") - 시작 코드가 '스크립트 시작' 줄 뒤에 남김 (로그 끄기를 읽기 전에 로그 파일을 만들지 않게)
; ==========================================================
SettingsMoveOldIni() {
    global HudIniFile, OldHudIniFile
    if (FileExist(HudIniFile) || !FileExist(OldHudIniFile))
        return ""
    moved := "", failed := ""
    for sec in ["HUD", "Session", "Stop"] {
        t := ""
        try t := IniRead(OldHudIniFile, sec)
        if (Trim(t, " `t`r`n") == "")
            continue
        try {
            IniWrite(t, HudIniFile, sec)
            moved .= (moved != "" ? "·" : "") sec
        } catch
            failed .= (failed != "" ? "·" : "") sec   ; 0.6.0 점검 v60-a4: 실패한 구역은 로그 줄에 이름만 (다시 시도는 하지 않음)
    }
    ;@실사용 빼기 시작 - [Debug] 실행 로그 끄기 (실사용판은 로그가 없음)
    dbg := ""
    try dbg := IniRead(OldHudIniFile, "Debug", "Log", "")
    if (Trim(dbg) == "0") {
        try {
            IniWrite("끄기", HudIniFile, "Option", "로그")
            moved .= (moved != "" ? "·" : "") "Debug"
        } catch
            failed .= (failed != "" ? "·" : "") "Debug"   ; 확인 점검 z60-f3
    }
    ;@실사용 빼기 끝
    if (moved == "" && failed == "")
        return ""
    return "hud_config.ini -> HK_config.ini 옮겨 담음 (" ((moved != "") ? moved : "없음") ")" ((failed != "") ? " · 옮기지 못함 (" failed ")" : "") " - 옛 파일은 그대로 둠"
}

; ==========================================================
; [설정 저장 계획] 0.6.0 - 설정 창 값(state) -> 쓸 일 목록 (순수 함수 - 시험 t12)
;  - state: { opt: Map(옵션 키 -> 값), hud: { alpha, font, pct, ct }, rows: Map(구역 -> 줄 배열), send: { title, body } }
;    (opt에 없는 키는 건드리지 않음이 아니라 '기본값' - [Option]은 통째로 다시 씀 / 실사용판은 로그 키 3개가 없음)
;  - 일: { what: 로그·안내 이름, sec: ini 구역, pairs: 통째로 쓸 글 } / { what, sec, del: true } (구역 지움 = 기본값) / { what, sec, key, val } (키 하나 - val "" = 지움)
;  - 기본값과 같은 구역·키는 지움 (고친 것만 남김 - 사용자 2026-11-06 '고친 구역만 저장')
; ==========================================================
SettingsPlan(state) {
    global HudAlphaDef, HudFontSize
    ops := []
    pairs := ""
    for s in OptionSpecs() {
        if !state.opt.Has(s.key)
            continue
        v := state.opt[s.key]
        if OptSameAsDef(v, s)
            continue
        pairs .= (pairs != "" ? "`n" : "") s.key "=" IniTextEncode(OptOutText(v, s))
    }
    ops.Push((pairs == "") ? { what: "옵션", sec: "Option", del: true } : { what: "옵션", sec: "Option", pairs: pairs })
    for sec in ["제품매핑", "증상목록", "이력셋"] {
        info := SettingsSecInfo(sec)
        p := SettingsRowsPairs(state.rows[sec], info.n)
        ops.Push((p == SettingsRowsPairs(SettingsDefault(sec), info.n)) ? { what: sec, sec: info.ini, del: true } : { what: sec, sec: info.ini, pairs: p })
    }
    d := SettingsDefault("발송문구")
    t := Trim(SettingsSendNorm(state.send.title)), b := SettingsSendNorm(state.send.body)   ; (제목은 앞뒤 빈칸도 지움 - 한 줄)
    ops.Push((t == d.title && b == d.body) ? { what: "발송문구", sec: "Send", del: true } : { what: "발송문구", sec: "Send", pairs: "Title=" IniTextEncode(t) "`nBody=" IniTextEncode(b) })
    h := state.hud
    ops.Push({ what: "HUD", sec: "HUD", key: "Alpha",        val: (h.alpha == HudAlphaDef) ? "" : String(h.alpha) })
    ops.Push({ what: "HUD", sec: "HUD", key: "FontSize",     val: (h.font == HudFontSize) ? "" : String(h.font) })
    ops.Push({ what: "HUD", sec: "HUD", key: "WidthPct",     val: (h.pct == 100) ? "" : String(h.pct) })
    ops.Push({ what: "HUD", sec: "HUD", key: "ClickThrough", val: h.ct ? "1" : "" })
    return ops
}

; [줄 목록 -> 구역 글] 'N=줄 수' + '1=칸|칸…' (칸은 앞뒤 빈칸을 지움 - 이력셋 내용(2번째 칸)은 앞뒤 줄바꿈만) / 비교에도 씀
SettingsRowsPairs(rows, n) {
    s := "N=" rows.Length
    for r in rows {
        f := []
        Loop n {
            v := (A_Index <= r.Length) ? String(r[A_Index]) : ""
            v := StrReplace(v, "`r`n", "`n")
            f.Push((n == 2 && A_Index == 2) ? Trim(v, "`n") : Trim(v))
        }
        s .= "`n" A_Index "=" IniFieldsPack(f)
    }
    return s
}

; [발송문구 글 맞추기] 줄바꿈은 LF 하나 / 앞뒤 줄바꿈 지움 (제목은 앞뒤 빈칸도)
SettingsSendNorm(s) => Trim(StrReplace(String(s), "`r`n", "`n"), "`n")

; [옵션 값이 기본값과 같은지] (설정 창 칸 글 -> 기본값 비교: 숫자는 숫자로 / 켜기·끄기는 참·거짓 / 글은 앞뒤 빈칸 지움 - 'text' 빈 값 = 기본값)
OptSameAsDef(v, s) {
    switch s.kind {
        case "num":   return (RegExMatch(Trim(v), "^\d+$") && Integer(Trim(v)) == s.def) ? true : false
        case "dec":   return (RegExMatch(Trim(v), "^\d+(\.\d+)?$") && Abs(Float(Trim(v)) - s.def) < 0.0001) ? true : false
        case "onoff": return ((v ? true : false) == (s.def ? true : false))
        case "text":  return (Trim(v) == "" || Trim(v) == s.def)
        default:      return (Trim(v) == s.def)
    }
}

; [옵션 값 -> 저장 글] 켜기·끄기는 '켜기'/'끄기', 숫자는 앞뒤 빈칸·앞자리 0 정리, 글은 앞뒤 빈칸 지움
OptOutText(v, s) {
    switch s.kind {
        case "onoff": return v ? "켜기" : "끄기"
        case "num":   return RegExMatch(Trim(v), "^\d+$") ? String(Integer(Trim(v))) : Trim(v)
        default:      return Trim(v)
    }
}

; [설정 쓰기] 0.6.0 - SettingsPlan의 일을 차례로 HK_config.ini에 (IniWrite·IniDelete만) -> 쓴 뒤 다시 읽어 맞는지 확인
;  - 반환: 맞지 않은 일의 이름 배열 (빈 배열 = 모두 됨) / 실패해도 다음 일은 계속 (파일에 들어간 만큼은 다시 읽어 적용 - 파일이 기준)
SettingsWrite(ops) {
    global HudIniFile
    bad := []
    for op in ops {
        ;  - 0.6.0 점검 v60-x1: 지우기는 파일이 있을 때만 (없는 파일에 IniDelete = 0바이트 파일 -> 뒤 IniWrite가 UTF-16이 아닌 ANSI로 써 한글 밖 글자가 '?'가 됨)
        try {
            if op.HasOwnProp("key") {
                if (op.val == "") {
                    if FileExist(HudIniFile)
                        IniDelete(HudIniFile, op.sec, op.key)
                } else
                    IniWrite(op.val, HudIniFile, op.sec, op.key)
            } else if op.HasOwnProp("del") {
                if FileExist(HudIniFile)
                    IniDelete(HudIniFile, op.sec)
            } else
                IniWrite(op.pairs, HudIniFile, op.sec)
        }
        if (!SettingsOpDone(op) && !SettingsHas(bad, op.what))
            bad.Push(op.what)
    }
    return bad
}

; [일이 파일에 맞게 들어갔는지] 키 하나 = 그 값(지움이면 없음) / 구역 지움 = 그 구역 표시 키 없음 / 구역 쓰기 = 쓴 키마다 같은 값
;  - 0.6.0 점검 v60-a1: 키 하나씩 읽음 (구역 통째 읽기는 큰 구역에서 빈 값 - 저장이 됐는데 '저장 못 함'으로 보이던 길) / [Option]은 작아 구역 읽기
SettingsOpDone(op) {
    static none := Chr(1)
    if op.HasOwnProp("key") {
        v := SettingsIniKey(op.sec, op.key, none)
        return (op.val == "") ? (v == none) : (v == op.val)
    }
    if op.HasOwnProp("del") {
        if (op.sec == "Option")
            return (SettingsIniSection("Option").Count == 0)
        for k in ((op.sec == "Send") ? ["Title", "Body"] : ["N"])
            if (SettingsIniKey(op.sec, k, none) != none)
                return false
        return true
    }
    Loop Parse, op.pairs, "`n" {
        if !(p := InStr(A_LoopField, "="))
            continue
        if (SettingsIniKey(op.sec, SubStr(A_LoopField, 1, p - 1), none) !== SubStr(A_LoopField, p + 1))
            return false
    }
    return true
}

SettingsHas(arr, v) {
    for x in arr
        if (x == v)
            return true
    return false
}

; 템플릿 본문의 치환 태그를 현재 세션 값으로 변환
;  - v7 결정 c56 (2026-10-23): 알 수 없는 태그 경고(함수 3개)를 빼면서, 따로 뗐던 태그 목록 두 함수를 다시 이 안의 static 목록으로 (치환 순서·결과 같음)
;    (오타 태그 {고객} 등은 붙인 칸에서 글자 그대로 보임)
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
    for tag in ["{엔터}", "{줄바꿈}", "{enter}", "\n"]   ; 명시적 엔터/줄바꿈 태그
        body := StrReplace(body, tag, "`n")
    return body
}

; 이력셋 key(F1~F12)의 붙일 글 (설정에 없으면 "")
;  - v7 결정 c68 (2026-10-23): [이력셋]에 그 키가 없을 때 쓰던 코드 안 옛 기본 이력셋(Switch 5줄)을 뺌 -> 붙일 글 없음 (팝업에도 그 줄이 없음)
GetTemplate(key) {
    global HistoryTemplates
    keyStr := StrUpper(String(key))
    return HistoryTemplates.Has(keyStr) ? ApplyTemplateVars(HistoryTemplates[keyStr].body) : ""
}

GetProductInfo(rawName) {
    global ProductMap
    rawName := Trim(rawName)
    if (rawName != "" && ProductMap.Has(rawName))
        return ProductMap[rawName]
    ; 매핑에 없는 제품군: CSMS 표 칸·클립보드의 임의 문구일 수 있으므로 unmapped 표시 (로그에는 원문을 남기지 않음)
    ;  - v7 D4 (2026-10-23): unmapped면 F2가 세일즈포스를 건드리기 전에 멈춤 (F2 쪽 판정 - design_review B12)
    ;  - 0.6.0 사용자 요청 (2026-11-07): 빈 제품군도 unmapped (예전: 기본 검색어 '정수기' - [옵션] 기본검색어를 뺌)
    ;    -> F2는 그 전에 '제품군 못 읽음'으로 멈추므로 여기까지 오지 않음 / 혹시 오면 D4 멈춤 (빈 검색어로 서랍을 검색하지 않게 - 안전망)
    return { mid: rawName, midIndex: 1, subIndex: 1, unmapped: true }
}

; (v7 결정 c64·D4 2026-10-23: 제품매핑 이름·위치값 안내 함수 2개와 로그용 제품군 표기 함수를 뺌 - 쓰는 곳 없음
;  / 매핑 없는 제품군은 D4로 F2가 멈추고, 위치값 안내는 서랍 목록 '아래쪽 잘림' 표시(c35)와 함께 빠짐)

; [제품군 칸 점검] 개선사항 6번 ① (2026-10-22 사용자 요청: 넣음 - 숫자·날짜 모양 멈춤만) - F2가 계약번호 셀 오른쪽 칸에서 읽은 값이 제품군이 아닌 것이 확실한지
;  - v7 결정 c63 두기 (안전장치 #63·#127)
;  - [제품매핑]에 없고(GetProductInfo의 unmapped) 숫자·공백·하이픈·점·슬래시·콜론만으로 된 값이면 true (예: 20261022 / 2026-10-22 / 010-1234-5678 / 12:30)
;  - 매핑에 있는 이름이면 숫자 모양이어도 false (설정에 적힌 제품군) / 빈 값·매핑에 없는 글자는 false (지금처럼 이름 그대로 검색)
;  - 화면·전역 상태를 바꾸지 않음 (ProductMap만 읽음 - 시작·설정 창 [저장] 때 읽어 둔 값) -> 화면 없는 시험으로 확인
;  - [숫자 모양 넓힘] 검토 지적 #29 (2026-10-22) - 쉼표 금액(32,900 / 1,234,000)·퍼센트(12%)·원 표시(₩32,900 / ￦32,900)·전각 숫자(２０２６１０２２)도
;    숫자 모양으로 봄 (예전 정규식은 이 값들을 '제품군'으로 보고 틀린 계약번호 입력 + 약 10초 헛대기 뒤 멈췄음)
;    · 더한 글자: 쉼표(,) / 퍼센트(%) / 원 기호 두 가지(₩ U+20A9, ￦ U+FFE6 - 통화 서식 칸을 복사하면 붙음) / 전각 숫자(０-９)
;    · 오탐 방지: 글자(한글·영문)나 다른 기호가 하나라도 있으면 지금처럼 제품군으로 봄 (예: '870L'·'1+1'은 멈추지 않음) / 매핑에 있는 이름은 그대로 제외
;      ('32,900원'처럼 글자가 붙은 금액도 멈추지 않음 - 지금과 같음, 이번 범위 밖)
ProductCellLooksWrong(val) {
    val := Trim(val, " `t`r`n")
    if (val == "")
        return false
    info := GetProductInfo(val)
    return (info.HasOwnProp("unmapped") && info.unmapped && RegExMatch(val, "^[\d０-９\s\-./:,%₩￦]+$")) ? true : false
}

; ##########################################################
; ## [파트 4] 다크 팝업 엔진(PopupManager) 및 이력셋/변수/발송문구/증상 선택 메뉴
; ##########################################################

; ==========================================================
; [PopupManager] 단일 객체지향 다크 팝업 엔진 (개선사항 #2 적용)
;  - 모든 팝업(창등록, 증상선택, 상담결과추천, 발송문구, 이력셋/변수)의
;    렌더링, 단일 팝업 보장, 단축키 바인딩(F1~F12), Esc 취소를 한 곳에서 일괄 처리
;  - v7 (2026-10-23, design_cfg 6장): 결정 c65 - 팝업이 뜬 시각 기억과 '팝업 키 몇 ms' 측정 로그를 뺌
;    / 결정 c67 - 쓰지 않던 '토글 닫기 키' 설정을 뺌
;    / 결정 c66 두기 - 누르던 F키 무시(HeldKeys)·Alt+F4 정리(OnGuiClose)·고른 작업 중 표시(Busy·ActionKey)·키 뗄 때까지(WaitSelectKeysUp)
; ==========================================================
class PopupManager {
    static ActiveId   := ""
    static ActiveGui  := ""
    static KeyMap     := Map()
    static OnCancel   := ""
    static HeldKeys   := Map()   ; 팝업이 뜰 때 이미 누르고 있던 F키 (뗄 때까지 그 키의 자동 반복 입력은 선택으로 쓰지 않음 - PopupHeldKeysTick)
    static BusyCount  := 0       ; 팝업에서 고른 작업이 실행 중인 수 (HandleKey가 fn을 실행하는 동안 1 이상)
    static ActionKey  := ""      ; 그 작업을 고른 키 (예: "F12" - 작업 중 그 키의 자동 반복이 전역 F12(비상 중지)로 가지 않도록)
    static Recall     := false   ; 0.10.0 셋째 점검 sf-1: Shift+F4로 연 재통화 이력셋 팝업 (그 보조키를 쥔 채 누른 번호 키도 줄로 - KeysPlan 'recall' 변형·RecallPopKey)
    static Alpha      := 225     ; 팝업 불투명도 (0 = 완전 투명 ~ 255 = 불투명 / 225 ≈ 88%, 뒤 화면이 살짝 비침 - HUD도 7.6.0부터 225, 예전 170) - 더 비치게 하려면 숫자를 낮춤
                                 ;  (설정 창 화면 탭 팝업 투명도로 바꿀 수 있음 (120~255) - ApplyOptions가 이 값을 바꾸고 다음 팝업부터 적용, 개선사항 2-3)

    static IsOpen => (this.ActiveId != "" && this.ActiveGui != "")
    ; 팝업에서 고른 작업이 실행 중인지 (팝업은 이미 닫혔지만 그 작업이 창 활성화 등으로 매크로 시작(BeginMacro) 전인 구간 포함)
    ;  -> 통화 연결 기록(WatchSoftphoneCall)·직전 고객 재확인이 그 사이에 끼어들지 않도록
    static Busy => (this.BusyCount > 0)

    static IsActive(id) => (this.IsOpen && this.ActiveId == id)

    static Show(config) {
        id := config.HasOwnProp("id") ? config.id : "popup"
        ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: '같은 팝업이 열려 있으면 닫기' 갈래를 뺌 - F1~F4는 팝업이 열려 있으면 HandleKey로 가고,
        ;  다른 곳도 열기 전에 닫거나 IsActive로 먼저 봄 / 반환값을 받는 곳도 없어 반환하지 않음)

        ; 다른 팝업이 열려 있으면 자동 닫기 (단일 활성 팝업 보장)
        ;  - Esc 취소와 같게 그 팝업의 onCancel을 실행 (예: 증상 선택 팝업 대기 중 Alt+Q -> F2 클립보드 백업 복원·1부 결과 정리
        ;    / 기존: onCancel 없이 닫혀 백업이 남고, 다음 F2가 그사이 복사한 클립보드를 옛 백업으로 덮어씀)
        ;  - onCancel은 새 팝업을 띄운 뒤에 실행 (onCancel의 클립보드 복원이 늦어지는 사이 '팝업 없음'을 보고 타이머가 다른 팝업을 띄우면
        ;    그 창이 정리되지 않고 화면에 남던 문제 방지 - 새 팝업이 떠 있으면 타이머는 기다림)
        prevCancel := this.IsOpen ? this.OnCancel : ""
        this.Close()
        ; (0.6.0 전반 점검 A1: 팝업마다 [옵션]을 다시 읽던 일을 뺌 - 팝업투명도는 설정 창 [저장] 때 바로 바뀜)

        width     := config.HasOwnProp("width")      ? config.width      : 380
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
        this.OnCancel   := config.HasOwnProp("onCancel") ? config.onCancel : ""
        this.Recall     := config.HasOwnProp("recall") ? !!config.recall : false   ; (셋째 점검 sf-1 - 위 Close가 거짓으로 돌림)

        ; [누르고 있던 F키 무시] 팝업을 연 F키(또는 팝업이 뜰 때 이미 누르고 있던 F키)는 뗄 때까지 선택으로 쓰지 않음
        ;  - 키를 길게 누르면 자동 반복 입력이 방금 열린 팝업의 같은 번호 항목을 바로 실행하던 문제 방지
        ;    (예: F3 길게 -> 발송 문구 [F3] '미포함(보내기 + 변수삭제)' 입력·발송 / F4 길게 -> 이력셋 [F4] 붙여넣기 / 추천 선택 F1 길게 -> 이력셋 [F1] 붙여넣기)
        ;  - 30ms마다 실제 키 상태를 확인해 뗀 키는 목록에서 뺌 (PopupHeldKeysTick) -> 한 번 뗐다 다시 누르면 평소처럼 선택
        ;  - 0.10.0 (단축키 표): 번호 1~12의 지금 키를 봄 (KeyPopPhys - 기본 F1~F12) / 기억은 번호 이름 "F1"~"F12" (HandleKey가 그 이름으로 봄)
        this.HeldKeys := Map()
        Loop 12 {
            if GetKeyState(KeyBase(KeyPopPhys(A_Index)), "P")
                this.HeldKeys["F" A_Index] := true
        }
        if (this.HeldKeys.Count)
            SetTimer(PopupHeldKeysTick, 30)

        curY := 42
        ;  - 0.10.0 (단축키 표 - 사용자 2026-11-10 '팝업 줄 앞 [F1] 표시와 바닥글도 바뀐 키로'): 키가 있는 줄의 머리 '[F1]'을 그 번호의 지금 키 이름으로 (줄 내용은 그대로 - 고객 값)
        ;    / 바닥글은 KeyText ('[F1 ~ F9]'·'[F1 / F2 / F3]'·'[Esc]') - 모두 기본값이면 글 그대로
        footer := KeyText(footer)
        if (config.HasOwnProp("rows")) {
            for row in config.rows {
                if (row.HasOwnProp("gap")) {
                    curY += row.gap
                    continue
                }
                ; (0.6.0 전반 점검 B7: 아무 줄도 넘기지 않던 'section'(가운데 제목 줄)·'indent'(들여쓰기) 옵션을 뺌 - 들여쓰기는 늘 20)
                fontOpt := row.HasOwnProp("fontOpt") ? row.fontOpt : "s10 norm"
                color   := row.HasOwnProp("color")   ? row.color   : "White"
                align   := row.HasOwnProp("align")   ? (" " row.align) : ""
                stepY   := row.HasOwnProp("stepY")   ? row.stepY   : 28

                g.SetFont(fontOpt " c" color, "Malgun Gothic")
                rowText := row.text   ; (키가 없는 회색 줄 - 물결 메뉴 빈 값 '[F3]  CSMS 이름 : -' 등 - 도 머리 '[F1]'~'[F12]'면 같게)
                if (RegExMatch(rowText, "^\[F(\d{1,2})\]", &rk) && Integer(rk[1]) >= 1 && Integer(rk[1]) <= 12)
                    rowText := "[" KeyPopLab(Integer(rk[1])) "]" SubStr(rowText, rk.Len + 1)
                g.Add("Text", "x20 y" curY " w" (width - 40) align, rowText)
                g.SetFont("s10 norm cWhite", "Malgun Gothic")
                curY += stepY

                if (row.HasOwnProp("key") && row.key != "" && row.HasOwnProp("action"))
                    this.KeyMap[StrUpper(String(row.key))] := row.action
            }
        }

        g.SetFont("s9 c888888", "Malgun Gothic")
        g.Add("Text", "x15 y" (curY + 6) " w" (width - 30) " Center", footer)
        g.Show("w" width " h" (curY + 36) (noActivate ? " NA" : "") " " posOpt)
        try WinSetTransparent(this.Alpha, g)   ; 반투명 (Alpha - 255면 기존과 같은 불투명 / 실패해도 팝업은 그대로 동작)
        if (prevCancel != "")      ; 바꾼(닫은) 팝업의 onCancel (위 설명)
            prevCancel()
    }

    static Close() {
        g := this.ActiveGui
        this.ActiveId   := ""
        this.ActiveGui  := ""
        this.KeyMap     := Map()
        this.OnCancel   := ""
        this.HeldKeys   := Map()
        this.Recall     := false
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

    ; fed (7.7.0 선입력 - 사용자 2026-10-27): 선입력 줄에서 꺼낸 키 (KeyQueueTick) -> '팝업이 뜰 때 누르고 있던 키 무시'(HeldKeys)를 거치지 않음
    ;  (미리 누른 키를 아직 누르고 있는 채 팝업이 떠도 그 키를 넣음 - 그 누름의 자동 반복은 선입력이 버림)
    ;  - 0.10.0 (단축키 표): k = 누른 키 글자 -> 팝업 번호 이름 "F1"~"F12" (KeyPopSlot - 기본 F1~F12는 같은 이름 / 팝업 번호 키가 아니면 false)
    static HandleKey(k, fed := false) {
        if (!this.IsOpen)
            return false
        keyStr := KeyPopSlot(String(k))
        if (keyStr == "")
            return false

        if (!fed && this.HeldKeys.Has(keyStr))   ; 팝업이 뜰 때부터 누르고 있던 키의 자동 반복 입력 -> 무시 (키를 뗀 뒤 다시 눌러야 선택)
            return true

        if (this.KeyMap.Has(keyStr)) {
            fn := this.KeyMap[keyStr]
            ; [Busy는 닫기 바로 다음에] 검토 지적 #34 (2026-10-22) - '팝업 닫힘 + Busy 아님' 틈을 좁게
            ;  (그 틈에 통화 연결 기록·직전 고객 재확인 타이머가 끼어들지 않도록 / v7 결정 c65로 사이의 POP 기록 줄은 빠짐)
            ;  try 안: 고른 작업에서 어떤 일이 생겨도 finally가 Busy를 되돌림 (Busy가 켜진 채 남으면 통화 연결 기록이 계속 미뤄짐)
            this.Close()
            this.BusyCount += 1   ; 고른 작업이 끝날 때까지 '작업 중' 표시 (Busy)
            prevKey := this.ActionKey, this.ActionKey := keyStr
            try fn()
            finally {
                ; 0.0.1 점검 key-2 (2026-11-02, 사용자 선택 '모든 팝업에서 버림'): 고른 작업이 끝났는데 그 키를 아직 누르고 있으면 뗄 때까지 자동 반복을 버림 ('q')
                ;  (증상·발송·추천 메뉴처럼 WaitSelectKeysUp을 거치지 않는 작업 - 예전: 작업 뒤 자동 반복이 그 키 동작으로 감, 증상 [F8] -> 일시정지 / 발송 [F1] -> 새 F1
                ;   / 'q' 키 자동 반복은: F1~F4·F8 = $F1~$F4·$F8의 KeyQueueTake / F5~F7·F9~F11 = 작업 밖·팝업 닫힘이면 누름 묶음(#HotIf KeyHeldQIdle),
                ;     팝업 열림이면 팝업 단축키의 KeyQueueTake, 담는 때면 *F키 KeyQueueStar / F12 = 전역·팝업 $F12 / 뗌은 뗌 묶음(#HotIf KeyHeldQ)이 'q'를 지움)
                if GetKeyState(KeyBase(k), "P")   ; (0.10.0: 누른 키의 바탕 키 - 기본 F키는 번호 이름과 같음)
                    KeyQueueHeld(KeyBase(k), "q", k)
                this.BusyCount -= 1
                this.ActionKey := prevKey
            }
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
;  - 0.10.0 (단축키 표): 기억은 번호 이름 "F1"~"F12" -> 그 번호의 지금 키로 봄 (KeyPopPhys)
PopupHeldKeysTick() {
    held := PopupManager.HeldKeys
    for k in held.Clone()
        if !GetKeyState(KeyBase(KeyPopPhys(SubStr(k, 2))), "P")
            held.Delete(k)
    if (!held.Count)
        SetTimer(PopupHeldKeysTick, 0)
}

; ==========================================================
; [4번 기능 (F4)] 이력셋 템플릿 다크 팝업 (F1 ~ F12 지원)
;  - v7 (2026-10-23, design_cfg 6장):
;    · 결정 c67: '이 팝업이 열려 있으면 닫기'(닿지 않음 - 팝업이 열려 있으면 F4는 PopupManager.HandleKey로 감)와
;      F키가 아닌 이력셋 줄(팝업에서 누를 수 없음 - 읽을 때 경고만)을 뺌
;    · 결정 c68: [이력셋]이 비면 코드 안 옛 기본 이력셋 4줄을 쓰지 않음
;    · 결정 c69: 바닥글 키 목록(F키 이어 쓰기 함수)을 빼고 '[Esc] 닫기'만 (줄마다 [F1] 같은 키가 이미 보임)
;  - 7.6.0 (사용자 2026-10-27): 이력셋만 남김 - '상담 세션 변수' 줄(이름·전화번호·생년월일)과 변수삭제 줄을 뺌 (물결 키 메뉴 ShowTildeMenu로 옮김)
;    · 그래서 변수 키 배정(이력셋이 쓰지 않는 F키 고르기)도 뺌 / 추천을 고른 뒤 이 팝업이 저절로 뜨는 것은 그대로
;    · [이력셋]이 비면 키 없는 회색 안내 한 줄 (예전에는 변수 줄만 보였음 - 빈 팝업이 되지 않게, 화면 표시만)
; ==========================================================
;  - 0.10.0 (사용자 2026-11-10 'Shift F4를 누를 경우 그 기존 이력 윗줄에 한 가지 문구를 추가 · 이것도 설정에서 바꿀 수 있게 · 커서는 이력셋 끝나는 곳에'):
;    recall 참 = Shift+F4 재통화 - 머리 '(재통화)' · 고르면 재통화 문구(RecallLine - [옵션] 재통화문구, {오늘} = MM/dd) + 줄바꿈 + 이력셋 본문을 한 번에 (PasteHistoryTemplateKey)
;    · 문구가 비면 F4와 같게 이력셋만 / 붙인 뒤 커서는 붙여넣기 끝(이력셋 끝)
ShowHistoryMenu(recall := false) {
    global PrevHwnd, HistoryTemplates, IsMacroRunning, IsConfirming
    global CurrentContractNo, CurrentProductGroup

    ; 매크로 진행 중(F4) 이력셋 팝업 차단 -> 다음 F키가 세일즈포스에 템플릿을 붙여넣는 사고 방지
    ;  (확인창·안내창이 떠 있는 동안도 차단)
    if (IsMacroRunning || IsConfirming)
        return
    ; 7.1.1 (사용자 2026-10-26): 다른 작업을 시작하면 '상담 결과 추천 창' 기다리기를 끔 (F1·F3은 원래 끔 - F2·F4도 같게)
    ;  (추천 선택 뒤 저절로 여는 이력셋 팝업에서는 이미 꺼져 있어 아무 일 없음 / 나중에 뜬 추천 창은 F2로 메뉴를 열 수 있음)
    StopRecommendWatcher()

    PrevHwnd := ActiveWorkWin()  ; 이력셋 붙여넣기 대상 작업 창 (지금 앞 창 - 0.6.0)

    contract := CurrentContractNo   != "" ? CurrentContractNo   : "(계약번호)"
    product  := CurrentProductGroup != "" ? CurrentProductGroup : "(제품군)"

    FormatTitle(t) {
        t := StrReplace(t, "{계약번호}", contract)
        t := StrReplace(t, "{contract}", contract)
        t := StrReplace(t, "{제품군}",   product)
        t := StrReplace(t, "{product}",  product)
        return t
    }

    ; 이력셋 줄: F1~F12 중 설정에 있는 키만 번호 순
    rows := []
    Loop 12 {
        k := "F" A_Index
        if !HistoryTemplates.Has(k)
            continue
        rows.Push({ key: k, text: "[" k "]  " FormatTitle(HistoryTemplates[k].title), action: BindAction(PasteHistoryTemplateKey, k, recall) })
    }
    if (!rows.Length)   ; 7.6.0: 이력셋이 없으면 키 없는 안내 한 줄 (고를 수 있는 줄 없음 - Esc로 닫기)
        rows.Push({ text: KeyText("이력셋이 없습니다 (물결(~) 메뉴 [F9] 설정 창 이력셋 탭)"), fontOpt: "s9 norm", color: "AAAAAA", stepY: 26 })

    PopupManager.Show({
        id: "history",
        title: "이력셋",
        header: recall ? "=== 📋 이력셋 (재통화) ===" : "=== 📋 이력셋 템플릿 선택 ===",
        width: 380,
        footer: "[Esc] 닫기",
        rows: rows,
        recall: recall   ; (셋째 점검 sf-1: Shift를 쥔 채 누른 번호 키도 줄로 - PopupManager.Recall)
    })
}

; 이력셋 붙여넣기 (빈 템플릿이면 아무것도 하지 않음) - v7 결정 c72: 대기값 인자를 빼고 PasteToWorkWindow의 한 벌 값
;  - recall (0.10.0 Shift+F4 재통화): 재통화 문구 + 줄바꿈 + 이력셋 (RecallPasteText - 문구가 비면 이력셋만)
;    · 셋째 점검 sf-2 (2026-11-10): 멈춤 할 일은 'Shift+F4로 다시' (F4로 다시 붙이면 문구 줄이 빠짐 - 멈춤 도우미가 지금 Shift+F4 키 이름으로 바꿈 KeyText)
;      / 작업 시작 바로 뒤 로그 한 줄 'HIST 재통화 Shift+F4 - 문구 n자 + 이력셋 n자' (F4와 가름 - 글자 수만, 문구·본문 글은 남기지 않음)
PasteHistoryTemplateKey(keyStr, recall := false) {
    global RecallLine
    text := GetTemplate(keyStr)
    if (text == "")
        return
    if (!recall) {
        PasteToWorkWindow(text, "이력셋")
        return
    }
    full := RecallPasteText(RecallLine, text)
    lineN := (full == text) ? 0 : StrLen(full) - StrLen(text) - 1
    PasteToWorkWindow(full, "이력셋", "", "Shift+F4로", "HIST 재통화 " KeyLabel(KeyTbl.bind["SF4"]) " - 문구 " lineN "자 + 이력셋 " StrLen(text) "자")
}

; [재통화 붙일 글] 0.10.0 (사용자 2026-11-10 - 순수 함수, t12) - 문구(line)의 {오늘}을 오늘 월/일 두 자리(11/10 · 01/05)로 바꿔 이력셋 본문 윗줄에
;  - 문구가 비면(빈칸만이어도) 본문 그대로 (F4와 같음) / ts: 날짜 시험용 ("" = 지금 - FormatTime)
;  - {오늘}은 이 문구에서만 (이력셋 본문 태그는 그대로 - ApplyTemplateVars)
RecallPasteText(line, body, ts := "") {
    if (Trim(line) == "")
        return body
    return StrReplace(line, "{오늘}", FormatTime(ts, "MM/dd")) "`n" body
}

; ==========================================================
; [물결 키 메뉴] 7.6.0 (사용자 2026-10-27) - ` 키(Shift 없이)로 여는 상담 값 붙여넣기 메뉴 (예전 F4 팝업의 변수 줄·변수삭제 줄을 옮기고 늘림)
;  - 줄: [F1] 인입 이름 [F2] 전화번호 [F3] CSMS 이름 [F4] 계약자 전화번호 [F5] 생년월일 [F6] 계약번호 [F7] 주소 [F8] 변수삭제 (TildeMenuItems)
;    (사용자 2026-10-27 최종 순서 / 0.0.1 사용자 2026-11-02: [F4] 계약자 전화번호(CSMS '휴대폰번호' - CurrentCsmsPhone)를 넣고 그 뒤를 한 칸씩 뒤로 - 변수삭제 F7 -> F8)
;    / 0.1.0 (사용자 2026-11-02): 맨 아래 [F9] ⚙ 설정 (0.6.0 통합 설정 창 - TildeMenuRows)
;  - 고르면 지금 커서 칸에 바로 붙이고 원래 클립보드를 되돌림 = 예전 F4 변수 줄과 같은 동작·같은 확인 (VarPick -> PasteToWorkWindow)
;    (붙일 작업 창 = 메뉴를 열 때 앞에 있던 창 PrevHwnd / 메뉴는 포커스를 가져가지 않음)
;  - 빈 값 줄은 회색이고 키가 없음 (고를 수 없음) / [F8] 변수삭제 = F3 팝업 [F3]·[F4] 보내기 뒤와 같은 변수삭제 (ResetSessionVariables)
;    (F8은 평소 일시정지 키 - 팝업이 떠 있으면 팝업 키로 감($F8 -> KeyDispatch -> PopupManager.HandleKey) / 고른 F8을 계속 누르면 WaitSelectKeysUpAbsorb가
;     1초까지 기다리고, 그래도 누르고 있으면 뗄 때까지 자동 반복을 버림 (WaitSelectKeysUp - 0.0.1 점검, 일시정지로 가지 않게))
;  - 작업 중(IsMacroRunning)·확인창(IsConfirming)·팝업이 떠 있음(이 메뉴 포함)·팝업에서 고른 작업이 시작되는 중(Busy)이면 아무것도 안 함
;    (PopupManager.Show는 열린 팝업을 닫고 그 onCancel을 부름 -> 증상 선택 대기(F2 2부 전)·추천 메뉴 등을 깨지 않게 열지 않음
;     / 이 메뉴가 떠 있을 때 ` 키를 다시 눌러도 아무 일 없음 - 닫기는 Esc)
;  - 추천 창 기다리기(StopRecommendWatcher)는 끄지 않음 (F4와 다름 - 메뉴가 떠 있는 동안 기다리기는 쉬었다가, 닫힌 뒤 추천 창이 뜨면 추천 메뉴)
;  - 메뉴를 연다는 로그는 남기지 않음 (고른 항목은 VarPick이 'VAR' 줄 - 항목 이름·글자 수만)
; ==========================================================
ShowTildeMenu() {
    global PrevHwnd, IsMacroRunning, IsConfirming
    if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
        return
    PrevHwnd := ActiveWorkWin()  ; 붙여넣을 작업 창 (F4 이력셋 팝업과 같은 전역 - PasteToWorkWindow가 씀 - 지금 앞 창, 0.6.0)
    PopupManager.Show({
        id: "tilde",
        title: "상담 값 붙여넣기",
        header: "=== 📌 상담 값 붙여넣기 ===",
        width: 400,
        footer: "[F1 ~ F9] 선택   |   [Esc] 닫기",   ; 0.1.0: [F9] HUD 설정
        rows: TildeMenuRows()
    })
}

; [물결 메뉴 항목 표] [키, 값 이름(VarPick·SessionVarText), 화면 이름] - HUD에 보이는 순서에 맞춤 (사용자 2026-10-27 최종: 생년월일이 계약번호 앞)
;  - 0.0.1 (사용자 2026-11-02): [F4] 계약자 전화번호 'csmsPhone' (CSMS 이름 바로 뒤 - 그 뒤 키는 한 칸씩 뒤로)
TildeMenuItems() {
    static items := [["F1", "name", "인입 이름"], ["F2", "phone", "전화번호"], ["F3", "csms", "CSMS 이름"], ["F4", "csmsPhone", "계약자 전화번호"]
                   , ["F5", "birth", "생년월일"], ["F6", "contract", "계약번호"], ["F7", "addr", "주소"]]
    return items
}

; [물결 메뉴 줄] 전역 값 -> PopupManager 줄 배열 (화면 없이 시험 - t4 10절)
;  - 값이 있으면 '[F1]  인입 이름 : 값' (흰색, 키 있음 - 고르면 VarPick) / 빈 값이면 '[F1]  인입 이름 : -' (회색 666666, 키·동작 없음 = 고를 수 없음)
;  - 값 미리보기는 한 줄로 18자까지 (FitOneLine - 팝업 줄이 두 줄로 접혀 아래 줄과 겹치지 않게, 너비 400 기준 짐작)
;    / '&'는 '&&' (팝업 글 칸이 '&'를 밑줄 표시로 먹음 - 증상 팝업 안내 행과 같음)
;  - 맨 아래 [F8] 변수삭제 (늘 고를 수 있음 - 0.0.1 전에는 [F7])
;  - 그 아래 [F9] ⚙ 설정 (0.1.0 사용자 2026-11-02 - 늘 고를 수 있음 / 0.6.0 통합 설정 창 화면 탭): HUD 우클릭과 같은 설정 창 (HUD 클릭 통과를 켜면 HUD를 누를 수 없어 키보드로 여는 길)
;    · 메뉴가 닫히고 고른 작업 표시(PopupManager.Busy)가 풀린 뒤 엶 (SetTimer 30ms 한 번 - HandleKey가 메뉴를 닫고 이 동작을 부르는 동안은 Busy라 SettingsOpen이 '작업 중'으로 봄 / -1이 아니라 30ms: 타이머가 HandleKey 끝(finally)보다 먼저 끼어들 틈을 없앰 - 개발 결정)
;    · 고른 F9를 계속 누르면 HandleKey 끝이 'q'로 표시 -> 자동 반복은 누름 묶음(#HotIf KeyHeldQIdle - F9 포함)이 버림 (설정 창에 가지 않음)
TildeMenuRows() {
    rows := []
    for it in TildeMenuItems() {
        v := SessionVarText(it[2])
        lbl := (it[2] == "birth" && (bv := HudBirthView(v)) && bv.name == "사업자번호") ? "사업자번호" : it[3]   ; 0.4.0 개발 결정: 10자리면 이름표만 '사업자번호' (붙이는 값은 그대로)
        if (v != "")
            rows.Push({ key: it[1], text: "[" it[1] "]  " lbl " : " StrReplace(FitOneLine(v, 18), "&", "&&"), stepY: 26, action: BindAction(VarPick, it[2]) })
        else
            rows.Push({ text: "[" it[1] "]  " lbl " : -", color: "666666", stepY: 26 })
    }
    rows.Push({ gap: 6 })
    rows.Push({ key: "F8", text: "[F8]  🧹 변수삭제 (전체 초기화)", color: "FF8A80", stepY: 28, action: BindAction(VarPick, "reset") })
    rows.Push({ key: "F9", text: "[F9]  ⚙ 설정 (HUD·문구·제품매핑 등)", color: "90CAF9", stepY: 28, action: (*) => SetTimer(SettingsFromMenu, -30) })   ; 0.1.0
    return rows
}

; [붙일 값] 값 이름 -> 지금 값 (없는 이름은 "") - 물결 메뉴 줄·VarPick 공통
SessionVarText(which) {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentCsmsName, CurrentBirthDate, CurrentContractNo, CurrentCsmsAddr, CurrentCsmsPhone
    switch which {
        case "name":     return CurrentCustomerName
        case "phone":    return CurrentPhoneNumber
        case "csms":     return CurrentCsmsName
        case "csmsPhone": return CurrentCsmsPhone   ; 0.0.1 계약자 전화번호 (숫자만 그대로 붙임 - 전화번호와 같게)
        case "birth":    return CurrentBirthDate
        case "contract": return CurrentContractNo
        case "addr":     return CurrentCsmsAddr
    }
    return ""
}

; [붙일 값 화면 이름] 값 이름 -> 메뉴의 화면 이름 (로그 'VAR' 줄용 - 고객 값 대신 항목 이름)
SessionVarLabel(which) {
    for it in TildeMenuItems()
        if (it[2] == which)
            return it[3]
    return which
}

; ==========================================================
; [상담 세션 변수 헬퍼 (물결 키 메뉴 연동 - 7.6.0, 예전 F4 통합 팝업)]
;  - 인입 이름/전화번호/CSMS 이름/계약자 전화번호(0.0.1 'csmsPhone')/생년월일/계약번호/주소 붙여넣기 (값이 비어 있으면 안내만) / 변수삭제
;  - v7 결정 c72: 대기값 인자를 빼고 이력셋과 같은 한 벌 값 (PasteToWorkWindow - 변수는 수십 ms 느려질 수 있음)
;  - 7.3.0 (사용자 2026-10-27): 'no'(계약번호) 대신 'birth'(생년월일)
;  - 7.6.0 (사용자 2026-10-27): 값은 SessionVarText (새 이름 'csms'·'contract'·'addr' - 계약번호를 다시 붙일 수 있음)
;    / 로그 'VAR  붙일 값: 항목 이름 (n자)' 한 줄 (고객 값은 남기지 않음 - 7.6.0 점검 menu1: PasteToWorkWindow가 작업 시작(BeginMacro) 바로 뒤에 남김
;      -> 멈춤 오류 파일 '이번 작업 로그'에 어느 항목이었는지 남음 / 다른 작업 중이라 시작을 거절하면 이 줄도 없음)
;    / 빈 값 줄은 메뉴에서 고를 수 없어 '값 없음' 안내는 거의 닿지 않음 (메뉴가 떠 있는 동안 값이 지워진 때만)
; ==========================================================
VarPick(which) {
    if (which == "reset") {
        ResetSessionVariables()
        Tip("✅ [변수] 모두 삭제", 2000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27 - 이 함수의 툴팁 2개)
        WaitSelectKeysUpAbsorb("변수삭제")
        return
    }
    text := SessionVarText(which)
    if (text == "") {
        Tip("⚠️ [변수] 값 없음", 1500, , false)
        WaitSelectKeysUpAbsorb("빈 변수 안내")
        return
    }
    PasteToWorkWindow(text, "변수", SessionVarLabel(which))
}

; [선택 키 떼기 대기 - 붙여넣기 없는 경로] 변수삭제·빈 변수 안내처럼 바로 끝나는 선택에서도 선택 F키를 뗄 때까지 실행 중으로 표시하고 기다림
;  - 붙여넣기 경로(PasteToWorkWindow)와 같은 처리: 키를 계속 누르면 자동 반복이 팝업이 닫힌 상태의 F키(F5 새로고침·F8 일시정지 등)로 이어지던 문제 방지
;    (실행 중 표시 동안 F5~F11은 선입력이 받음 - 새 누름은 줄에 담고 같은 누름의 자동 반복은 버림 / F12는 '고른 키 자동 반복 무시'가 받음)
;    / 0.0.1 점검: 기다림은 1초까지 - 그 뒤에도 누르고 있으면 뗄 때까지 자동 반복을 버림 (WaitSelectKeysUp)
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
    global CurrentProductGroup, AgentName

    prod := Trim(CurrentProductGroup)
    ; [첫 회색 행 한 줄 유지] 개선사항 2번 검증 의견 1) (2026-10-22 사용자 요청: 추천대로) - 제품군이 길면 잘라 '…'을 붙임
    ;  - PopupManager는 행 높이를 stepY로 고정 -> 글이 두 줄로 접히면 아래 [F1] 행과 겹침
    ;    (글자 칸 340px = 너비 380 - 들여쓰기 20 - 오른쪽 20 / 맑은 고딕 s9 한글 12px: 제품군 없는 문구 약 230px -> 제품군은 7자까지(6자 + '…' 약 315px))
    ;  - 화면 미리보기만 자름 - 실제 발송 문구는 BuildSendContentText가 CurrentProductGroup 원래 값(자르지 않음)으로 만듦
    ;  - [& 표시] 검토 지적 #1 (2026-10-22): 팝업 글 칸(Text)은 '&'를 단축키 밑줄 표시로 먹어 'R&D'가 'RD'로 보임 -> 화면 미리보기만 '&&'로 바꿈
    ;    (자른 뒤에 바꾸므로 글자 수·폭 계산은 그대로 / 실제 발송 문구는 그대로)
    ;  - 0.6.0 (사용자 2026-11-06 '납부방법 줄 문구를 고칠 수 있게'): 줄 글은 [옵션] 납부방법줄 ({제품군} 자리 - SendPayLine) / 고친 글이 길어도 한 줄로 26자까지
    prodPreview := StrReplace(FitOneLine(StrReplace(SendPayLine(FitOneLine(prod, 7)), "{상담사}", AgentName), 26), "&", "&&")   ; (점검 v60-l7: 납부 줄의 {상담사}도 이름으로 - 실제 본문과 같게)

    PopupManager.Show({
        id: "sendopt",
        title: "발송 문구 선택",
        header: KeyText("=== 📨 발송 문구 선택 (F3) ==="),   ; (0.10.0: F3 = 작업 키 이름 - KeyText)
        width: 380,
        footer: "[F1 ~ F4] 선택   |   [Esc] 취소 / 닫기",
        onCancel: (*) => Tip("❌ [F3] 취소", 1000),   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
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
;  - 맨 위에 F2 1부 결과 안내 행(고른 제품(중)·(소) 이름)을 키 없이 표시 (개선사항 2번 - SymptomMenuInfoRows)
;    -> 너비 300 -> 360 (안내 행이 한 줄에 들어가도록 / 증상 행·단축키·바닥글은 그대로)
;  - v7 결정 c67: 쓰지 않던 ownerHwnd 인자를 뺌 (호출부 ShowSymptomMenu(chromeHwnd) -> ShowSymptomMenu())
;  - Esc·Alt+F4·다른 팝업으로 바뀜 = 취소 -> SymptomMenuCancel
; ==========================================================
ShowSymptomMenu() {
    global SymptomList, Step3Context

    ; [1부 결과 안내 행] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) - 키 없는 행이라 F키 배정·선택 동작은 그대로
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
        onCancel: SymptomMenuCancel,
        rows: rows
    })
}

; [증상 팝업 취소] Esc·Alt+F4·다른 팝업으로 바뀜 -> F2 클립보드 백업 되돌림 + 1부 결과 지움
;  - v7 (2026-10-23, design_cfg 2.4 + design_f2 3.6): v6의 화살표 함수를 이름 있는 함수로 (전역 Step3Context 대입을 분명히)
;    · 안내 끝의 F2 진행 단계 문구를 빼고 '이미 넣은 것 / 직접 할 일'을 고정 문구로 (결정 c103 - F2 진행 기록 정리)
;    · 사용자가 고른 취소라 기록·오류 파일 없음 (1부는 이미 '완료(증상 선택 팝업으로)'로 끝남)
;    · 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '❌ [F2] 증상 선택 취소 - 증상·[저장]은 직접' (이미 넣은 것 안내 줄은 뺌 - 7.0.3 제품군만 나눔도 함께 빠짐)
SymptomMenuCancel(*) {
    global Step3Context
    RestoreStep3Clipboard()
    Step3Context := {}
    Log("F2   증상 선택 취소")
    Tip("❌ [F2] 증상 선택 취소 - 증상·[저장]은 직접", 3000)
}

; ==========================================================
; [증상 선택 팝업 맨 위 안내 행] 개선사항 2번 (2026-10-22 사용자 요청: 추천대로) / v7 결정 c70 두기: 이름 2줄만 (경고 줄은 D4로 뺌)
;  - F2 1부가 실제로 고른 제품(중)·(소) 행 이름을 증상 선택 팝업 맨 위에 키 없는 행으로 보여 줌
;    (증상을 고르면 2부가 AI 추천 -> 증상 검색 -> [저장]까지 확인 없이 진행 -> 저장 전 마지막 결정 지점에서 무엇이 골라졌는지 알아챌 기회를 하나 더 줌
;     / 서랍 제품검색 탭에도 '선택됨'으로 보이지만 팝업만 보고도 알 수 있도록 - 틀리면 Esc로 멈춤)
;  - ctx: Step3Context (1부 결과) - midName·subName(1부가 고른 행 이름), midSt·subSt(선택 확인 결과)
;  - 반환: ShowSymptomMenu가 증상 행 앞에 넣을 행 배열 (모두 key·action 없음 -> KeyMap에 들어가지 않음 / 넣을 행이 없으면 빈 배열)
;  - 회색 행은 ShowSendOptionMenu 첫 행(포함 문구)과 같은 s9 회색(AAAAAA)
;  - [한 줄 유지] PopupManager는 행마다 글자 칸 너비만 주고(높이 없음) curY를 stepY만큼만 올림 -> 글이 두 줄로 접히면 아래 행과 겹침
;    -> 이름은 FitOneLine으로 잘라 '…'을 붙임
;    (팝업 너비 360 -> 글자 칸 320px / 맑은 고딕 s9: 한글 12px, 줄 높이 15px (개발 PC GDI 측정) -> 한 줄 약 25자
;     '(중) ' + 이름 22자(21자 + '…') 약 285px)
;  - 이름이 없으면(1부 결과에 없음) 그 행은 넣지 않음
;  - 화면 표시만 (로그에는 남기지 않음)
; ==========================================================
;  - [& 표시] 검토 지적 #1 (2026-10-22): 팝업 글 칸(Text)은 '&'를 단축키 밑줄 표시로 먹음 ('R&D'가 'RD'로 보임)
;    -> (중)·(소) 이름은 FitOneLine으로 자른 뒤 '&'를 '&&'로 바꿈 (자르기는 원래 글자 수 기준 -> 폭 계산 그대로)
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
    ; (v7 결정 c70·D4: '매핑 없는 제품군' 경고 4줄은 뺌 - D4로 매핑 없는 제품군이면 F2가 세일즈포스를 건드리기 전에 멈춰 이 팝업까지 오지 않음)
    if (rows.Length)
        rows.Push({ gap: 6 })   ; 안내 행과 아래 증상 행 사이 띄우기
    return rows
}

; 증상 고름 -> F2 2부
;  - v7 결정 c71·w79 (2026-10-23): 다른 작업 중이면 미뤘다가 0.3초마다 다시 열던 길(타이머 함수)을 뺌 -> 안내만 하고 끝 (F2 다시)
;    · 사실상 닿지 않는 길 (팝업이 열린 동안 통화 감시가 양보하고, 작업 중 F키는 선입력이 먼저 받아 줄에 담음)
;    · 이때 다른 작업이 클립보드를 쓰는 중일 수 있어 F2 클립보드 백업은 여기서 되돌리지 않음 -> 1부 결과(Step3Context)와 함께 남겨 두면
;      다음 F2가 시작할 때 되돌림 (ProcessStep3_Salesforce '잔여 팝업 정리' - 이 순서를 지킬 것)
;    · 멈춤 도우미(StopMacro)는 부르지 않음: 지금 도는 작업은 '다른 작업'이라 EndMacro를 부르면 그 작업의 실행 표시가 풀림
;  - [겹침 방지] 2부가 진행 중인 F1을 끊고 창 활성화·클릭·저장을 하면 F1 고객정보 추출·CSMS 입력이 꼬일 수 있음 (v6 그대로 - 7.7.x까지는 업무.txt 기록이 빠지거나 엉뚱한 클립보드가 기록될 수 있었음)
SelectSymptom(num) {
    global SymptomList, IsMacroRunning, IsConfirming
    if (num < 1 || num > SymptomList.Length)
        return
    ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: '1부 결과 있음' 확인을 뺌 - 2부(ProcessStep3_Part2_Symptom) 맨 앞이 같은 확인을 함)
    if (IsMacroRunning || IsConfirming) {
        Log("F2   증상 고른 순간 다른 작업 중 -> 2부 시작 안 함 (F2 다시)")
        Tip("⚠️ [F2] 다른 작업 중 - 끝난 뒤 F2 다시", 3000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return
    }
    ProcessStep3_Part2_Symptom(SymptomList[num])
}

; ==========================================================
; [작업 창 붙여넣기] 이력셋·변수 공통 (이력셋 = F4 팝업, 변수 = 물결 키 메뉴(7.6.0)에서 고름 - 대상 창은 팝업을 열 때 기억한 PrevHwnd)
;  - what: 로그·실행 이름 ("이력셋" / "변수")
;  - item: 물결 메뉴 항목 이름 (7.6.0 점검 menu1 - 있으면 작업 시작 바로 뒤 로그 'VAR  붙일 값: 항목 이름 (n자)' 한 줄, 고객 값 없음 / 이력셋은 "")
;  - 7.6.0: 멈춤 할 일(로그 TODO)의 '다시 여는 키'를 what에 맞춤 (이력셋 = F4 / 변수 = 물결 키 메뉴 - F4 팝업에 변수 줄이 없어져서)
;    · 0.10.0 셋째 점검 sf-2: again = 다시 여는 키 글 ("" = what대로 - 재통화는 'Shift+F4로') / note = 작업 시작 바로 뒤 로그 한 줄 (재통화 'HIST …' - 고객 값 없이)
;  - 순서: 원래 클립보드 백업 -> 본문을 클립보드에 -> (작업 창이 앞에 없으면) 앞으로 + 커서가 입력칸에 자리 잡기를 기다림(w75)
;          -> ^v 직전 그 창이 앞인지 확인(아니면 멈춤 - 안전장치 #73) -> 붙여넣기 + 반영 확인 -> 확인 안 되면 멈춤(w27) -> 원래 클립보드 되돌림
;  - v7 (2026-10-23, design_cfg 5장):
;    · 결정 c72: 이력셋·변수의 대기값 두 벌(50·100·150·80 / 30·50·80·0)을 한 벌로 (보조키 뒤 50 · 클립보드 뒤 100 · 창 전환 전 80 = v6 이력셋 값,
;      창 전환 뒤 150은 w75 신호 대기) -> 변수 붙여넣기가 수십 ms 느려질 수 있음 (결정표 change 그대로)
;    · 결정 w27: 붙여넣기 반영이 확인 안 되면(0) '완료(붙여넣기 확인 안 됨)' 대신 기록하고 멈춤 ('중단 - 붙여넣기 확인 안 됨')
;    · 작업 창이 앞에 없을 때(#73)도 멈춤 도우미 길로 (기록·오류 파일 - 결과 '중단 - 작업 창이 앞에 없음(앞 창 …)')
;    · v6 6248은 PrevHwnd가 0이어도 창 전환 갈래를 탔음 -> 'PrevHwnd &&'를 붙여 0이면 건너뜀 (결과 = 지금 앞 창에 붙임, 같음)
; ==========================================================
PasteToWorkWindow(text, what, item := "", again := "", note := "") {
    global PrevHwnd, Step4ClipBakText, Step4ClipBakAll
    ; 붙여넣는 동안 실행 중으로 표시 -> 통화 감지 F1(클립보드 사용)이 끼어들지 못하고, Esc 비상 중지 시 원래 클립보드를 되돌림
    if !CanStartMacro()
        return
    BeginMacro(what " 붙여넣기")
    if (item != "")   ; 7.6.0 점검 menu1: 작업 로그 모음에도 들어가게 BeginMacro 바로 뒤 (항목 이름·글자 수만)
        Log("VAR  붙일 값: " item " (" StrLen(text) "자)")
    if (note != "")   ;@실사용 빼기 - 0.10.0 셋째 점검 sf-2: 부른 쪽이 준 로그 한 줄 (재통화 'HIST …' - 글자 수만)
        Log(note)   ;@실사용 빼기
    runResult := ""   ; 완료 결과 (멈춤은 StopWorkPaste가 '중단 - …'으로 먼저 끝냄 -> 아래 finally의 EndMacro는 아무것도 안 함)
    againKey := (again != "") ? again : (what == "변수") ? "물결 키 메뉴로" : "F4로"   ; 7.6.0: 멈춤 할 일의 다시 여는 키 (고정 낱말 / 0.10.0 셋째 점검 sf-2: 재통화는 부른 쪽이 'Shift+F4로')
    try {
        ; 1) 붙여넣기 전 클립보드 듀얼 백업 (비상 중지가 되돌릴 수 있도록 Step4 백업 변수에 둠)
        Step4ClipBakText := A_Clipboard
        Step4ClipBakAll  := ClipboardAll()
        ; 2) 본문을 클립보드에 (들어갈 때까지 최대 0.8초) -> 등록 여유 대기를 포커스/보조키 정리 시간과 겹침
        A_Clipboard := text
        ClipWait(0.8)
        clipTick := A_TickCount
        ; 3) 작업 창이 앞에 없으면 앞으로 (이력셋 팝업은 포커스를 가져가지 않음(NA) -> 보통은 이미 앞이라 이 길은 드묾)
        switched := false
        if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
            Sleep(80)                     ; 팝업 닫힘 뒤 작업창 포커스 안착 여유 (100ms 이하 - 결정 대상 아님)
            ActivateWin(PrevHwnd, 1)
            switched := true
        }
        ; 4) 물리 보조키 완전 해제 + 50ms / 클립보드를 넣은 뒤 ^v까지 최소 100ms (둘 다 100ms 이하 - 결정 대상 아님)
        ReleaseModifiers(50, true)
        Sleep(Max(0, 100 - (A_TickCount - clipTick)))
        ; 5) [w75] 창을 바꿨으면 그 창 커서가 입력칸에 자리 잡을 때까지 (v6 고정 150ms·80ms 대신 신호 대기)
        if (switched)
            WaitWorkFocus(PrevHwnd)
        ; 6) [안전장치 #73] ^v 직전 원래 작업 창이 앞인지 (다른 창·스크립트 창에 붙여넣기 방지)
        if (PrevHwnd && !WinActive("ahk_id " PrevHwnd)) {
            fg := ""
            try fg := WinGetProcessName("A")   ; 앞 창은 프로그램 이름만 (창 제목에는 고객 이름이 들 수 있어 남기지 않음)
            StopWorkPaste("작업 창 확인", "작업 창이 앞에 없음(앞 창 " (fg != "" ? fg : "모름") ")", "", "붙일 칸을 클릭한 뒤 " againKey " 다시")
            return
        }
        ; 7) 붙여넣기 + 반영 확인 (신호가 없는 창만 350ms 최소 대기 / 붙이기 전 칸 값을 읽어 둠 - PasteAndConfirm 머리 주석)
        ;    (7.1.0: 라이브러리가 '붙이기 전 값 읽기' 인자를 빼서 셋째 인자 true를 뺌 - 늘 읽음)
        res := PasteAndConfirm(text, 350)
        ; 8) [w27] 확인 안 됨(0) -> 멈춤 (PasteAndConfirm이 0.7초 보호 대기를 마친 뒤 0을 돌려줌 - 그 대기는 신호가 없어 유지)
        ;    늦게 처리된 ^v가 이미 붙었을 수 있어 '다시 고르라'고만 하지 않고 먼저 칸을 확인하게 함
        if (res == 0) {
            StopWorkPaste("붙여넣기 반영 확인", "붙여넣기 확인 안 됨", "붙여넣기 키(^v)는 보냄"
                , "칸에 이미 들어갔는지 먼저 확인 (안 들어갔으면 칸 클릭 뒤 " againKey " 다시)")   ; 7.4.0 점검 sweep-4 (w27 - 늦은 ^v가 이미 붙었을 수 있음)
            return
        }
        ; 확인됨(1) / 확인할 수 없는 창(-1: 크롬이 아닌 창·값을 못 읽는 칸 - 메모장 등)은 지금처럼 완료
        runResult := "완료"
        ; 9) 이전 클립보드 무손실 안전 복구 (끝내 못 되돌리면 안내)
        RestoreClipOrWarn(Step4ClipBakAll, Step4ClipBakText)
        ; 10) 선택 F키를 아직 누르고 있으면 뗄 때까지 대기 (실행 중 표시가 켜진 동안 기다려야 F키 자동 반복이 흡수됨 -> F1 등 본래 기능 재실행 방지)
        WaitSelectKeysUp()
    } finally {
        Step4ClipBakText := "", Step4ClipBakAll := ""   ; 1회성 백업 비움 (Esc 시 과거 백업 오복원 방지)
        EndMacro(runResult)                              ; 멈춤 도우미가 이미 EndMacro했으면 아무것도 안 함
    }
}

; [작업 창 붙여넣기 멈춤] 이력셋(F4 팝업)·변수(물결 키 메뉴 - 7.6.0) 공통: 원래 클립보드 되돌림 -> 고른 F키 뗄 때까지 -> 멈춤 도우미(로그·오류 파일·EndMacro·툴팁 안내)  (v7 - 결정 w27·#73, design_cfg 5장)
;  - 순서: CLAUDE.md '클립보드 복원 -> EndMacro -> 안내' / F키를 떼기 전에 EndMacro하면 키 자동 반복이 F1 등 본래 기능으로 새므로 키 대기를 먼저
;  - 클립보드를 못 되돌렸으면 로그 한 줄 (CLIP - 따로 툴팁을 띄우면 멈춤 안내에 덮임)
;  - step·reason·done은 고정 문구 (붙인 글·창 제목은 넣지 않음)
;  - 오류 파일 '멈춘 순간 요소'는 커서 요소 1개(종류·위치 - 값 없이)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 화면 안내는 멈춤 도우미 툴팁 한 줄 '⚠️ [이력셋/변수] 멈춤 (로그 확인)' -> 안내 문구 인자(notice)와 쓰지 않던 what 인자를 뺌
;  - todo (7.4.0 점검 sweep-4·wrap-2): 직접 할 일 -> 로그 'TODO [이력셋/변수] …'·오류 파일 '할 일:' (클립보드를 못 되돌렸으면 그 할 일을 덧붙임)
StopWorkPaste(step, reason, done, todo) {
    global Step4ClipBakText, Step4ClipBakAll, PrevHwnd
    if !SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText) {
        Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
        todo .= " / 원래 클립보드 못 되돌림 - 붙여넣기 전 클립보드 확인"
    }
    Step4ClipBakText := "", Step4ClipBakAll := ""
    WaitSelectKeysUp()
    StopMacro(reason, { step: step, done: done, todo: todo, els: { hwnd: PrevHwnd, focus: true } })
}

; [w75] 창을 바꾼 뒤 그 창 커서가 입력칸에 자리 잡을 때까지 (v6: 이력셋 150ms · 변수 80ms 고정)  (v7 - design_cfg 3장)
;  - 크롬: 포커스 요소 종류가 편집칸(50004) / 메모장: 포커스 컨트롤이 본문(RichEditD2DPT·Edit)
;  - 그 밖의 창(크롬·메모장이 아닌 프로그램): 볼 신호가 없어 150ms 고정을 남김 (원자료 #75 의견)
;  - 한도 1초 x 대기배율(화면 준비 대기 - design_review B22-10)까지 안 되면 기다리기만 끝내고 진행
;    (결정이 '신호 대기로'라 멈춤으로 바꾸지 않음 - 결과는 PasteAndConfirm이 확인, 확인 안 되면 멈춤)
;  - [짐작] F4로 붙이는 크롬 칸(세일즈포스 처리내용 등)이 편집칸(50004)으로 읽히는지, 메모장 포커스 컨트롤 클래스가 Win11 탭 메모장에서
;    RichEditD2DPT인지는 업무 PC 실측 전 (design_cfg 10장 R1) -> 아니면 창을 바꾼 F4마다 1초 늦어짐 (팝업은 포커스를 안 가져가 드묾)
;  - 반환: 1 = 확인 / 0 = 한도까지 확인 안 됨 / -1 = 신호 없는 창
WaitWorkFocus(hwnd) {
    proc := ""
    try proc := WinGetProcessName("ahk_id " hwnd)
    if IsBrowserExe(proc)
        ready := ChromeEditFocused
    else if (proc = "notepad.exe")
        ready := () => NotepadBodyFocused(hwnd)
    else {
        Sleep(150)
        return -1
    }
    t0 := A_TickCount
    if WaitUntil(ready, WaitMs(1000), 30, 1)
        return 1
    Log("PASTE 창을 바꾼 뒤 커서 칸 확인 안 됨 (" (A_TickCount - t0) "ms, " (IsBrowserExe(proc) ? "크롬" : "메모장") ") -> 그대로 진행")
    return 0
}
; 크롬 커서 요소가 편집칸(50004)인지 (이름·종류만 읽음 - 값은 읽지 않음)
ChromeEditFocused() {
    n := "", v := "", ct := 0
    return (UIAHelper.GetFocused(&n, &v, false, &ct) && ct == 50004) ? 1 : 0
}
; 메모장 포커스 컨트롤이 본문인지 (Win11 탭 메모장 RichEditD2DPT / 옛 메모장 Edit)
NotepadBodyFocused(hwnd) {
    try return RegExMatch(WinGetClass("ahk_id " ControlGetFocus("ahk_id " hwnd)), "^(RichEditD2DPT|Edit)") ? 1 : 0
    return 0
}

; ##########################################################
; ## [파트 5] 실시간 미니 HUD
; ##########################################################

; ==========================================================
; [실시간 미니 HUD] 드래그 가능한 반투명 플로팅 위젯 (위치 자동 기억 / 포커스를 가져가지 않음)
;  - 7.6.0 (사용자 2026-10-27): 늘 펼친 3줄 (접는 방식 아님) - 줄마다 라벨 칸(인입·CSMS·주소)과 값 칸 (HudRows·HudLayout)
;    · 너비는 정해 둠(HudWidth 440 - 예전과 같음) / 값이 길면(주로 주소) 값 칸 안에서 줄을 바꾸고 HUD 높이가 늘었다 줄었다 함 (왼쪽 위 자리는 그대로)
;    · 0.3.0: 너비 = 글자 크기 비율 x 값 칸 너비 배율(설정 창 화면 탭 - HudDims) / 모든 줄이 칸 단위로 줄을 바꿈 (HudLayout·HudFlow)
;    · 라벨 칸 너비가 고정이라 값이 줄을 바꿔도 값 칸 왼쪽이 맞음
;    · 끌어 옮긴 자리 기억은 그대로 (WM_EXITSIZEMOVE -> SaveHudPosition)
;  - 0.1.0 (사용자 2026-11-02 'HUD에서 칸을 누르면 그 칸 내용을 클립보드로 · 투명도 슬라이드 · 클릭이 되게/안 되게 단추'):
;    · 누름: 누른 채 끌기 거리(보통 4px)를 넘게 움직이면 지금처럼 HUD를 옮기고, 움직이지 않고 떼면 그 칸 글을 클립보드에 + 툴팁 '📋 전화번호 복사'
;      (HUD 창 메시지로 판정 OnHudLButtonDown·OnHudMouseMove·OnHudLButtonUp -> HudClickCell / 칸 = 값 칸에서 ' | '로 나뉜 한 조각 - HudRows의 cells, 자리는 HudLayout이 HudCellMap에)
;      / 툴팁은 2번 툴팁 (HudTip - 콜대기·작업 진행 안내를 지우지 않게) -> 0.6.0: HUD가 보이면 HUD 맨 아래 상태 줄 (HudStatus…)
;      / 라벨(인입·CSMS·주소)·빈 칸('-')·작업 중은 복사 안 함 (HudCopyPlan - 0.10.0까지 '선입력' 줄도, 0.11.0부터 그 줄은 마우스 옆 표시)
;    · 우클릭: 설정 창 화면 탭 (0.6.0 - 예전 작은 'HUD 설정' 창 / [파트 5-1] SettingsOpen) / 물결(~) 메뉴 [F9]로도 엶
;  - 0.6.0 (사용자 선택 2026-11-07): 디자인 A(색·굵기·여백 줄임 - UiCol) · 맨 아래 상태 줄(툴팁 대신 - [HUD 상태 줄] 머리 주석) · F7 = HUD 끄기·켜기(HudUserToggle - F8 일시정지와 나눔)
;    · 기억: 슬라이더 투명도·클릭 통과는 HK_config.ini [HUD] Alpha·ClickThrough (0.6.0 설정 창 [저장] 때) (HUD 위치처럼 - F12·다시 켜도 그대로 / 0.6.0: 예전 [옵션] HUD투명도는 뺌)
; ==========================================================

; [화면 색 이름] 0.6.0 UI/UX (사용자 선택 2026-11-07) - 이번에 넣은 표시의 색을 한곳에 (모양 디자인이 바뀌면 여기만 고침 - 그 밖의 예전 색은 그대로 각 자리에)
class UiCol {
    static HudClickBar  := "9575CD"   ; H3 클릭 통과가 켜져 있으면 HUD 왼쪽 끝 3px 띠 (HUD에서 쓰지 않던 보라)
    static HudPrevLabel := "FFD54F"   ; H1 '인입' 줄이 앞 고객이면 이름표 '이전' (선입력 표시 글과 같은 노랑 - 0.10.0까지 선입력 줄 이름표)
    static QTipText     := "FFD54F"   ; 0.11.0 마우스 옆 선입력 표시 글 (바탕은 HudBg - 사용자 선택 2026-11-10 '어두운 바탕 노랑 글', 예전 선입력 줄 이름표 노랑 / [선입력 표시] KeyQTip)
    static HudPrevValue := "7A8089"   ; H1 앞 고객 인입 줄 값 (빈 값 회색과 같음 - 디자인 A: 예전 777777)
    ; 디자인 A (사용자 선택 2026-11-07 'HUD 디자인 A + 여백 줄임') - 뜻·너비·투명도·클릭 통과·+Border는 그대로, 색·굵기만
    static HudBg        := "16181B"   ; HUD 바탕 (예전 141414 - 살짝 푸른 중립)
    static HudLabel     := "86A9C1"   ; 줄 이름표 '인입'·'CSMS'·'주소' (보통 굵기·작은 글자 - 예전 4FC3F7 굵게) / '이전' 노랑 이름표는 그대로 굵게 (0.10.0까지 '선입력'도)
    static HudSep       := "5F656E"   ; 칸 사이 ' | ' (보통 굵기 - 장식선 정도)
    static HudEmpty     := "7A8089"   ; 빈 값 '-' (그 줄에 값이 있어도 - 사용자 승인 2026-11-07, 7.6.0 H3 '값 있으면 흰색' 규칙을 바꿈) · 줄 전체가 빈 회색 (예전 777777)
    static HudNameRed   := "FF6B6B"   ; 본인확인 이름 빨강 (예전 FF5252 - 사용자 승인 2026-11-07, 조금 밝게) / 노랑 FFD740·초록 69F0AE는 HudRows 그대로
    static HudNameBiz   := "81D4FA"   ; 0.10.0 사업자 계약 CSMS 이름 하늘색 (사용자 선택 2026-11-10 - 빨강·노랑·초록과 가장 뚜렷이 다르고 색각이 약해도 구별 쉬움)
    ; 상태 줄 (0.6.0 사용자 선택 2026-11-07 '툴팁 -> HUD 상태 줄') - HUD 맨 아래 한 줄 (HudStatusDraw)
    static StLine       := "2C3137"   ; 상태 줄 위 1px 선
    static StText       := "E6E8EB"   ; 상태 줄 글
    static StDim        := "8A9099"   ; '마지막 결과 흐리게' 글·시각
    static StCall       := "80CBC4"   ; 📞 기호
    static StRun        := "4FC3F7"   ; 🚀 기호
    static StWarn       := "FFD740"   ; ⚠️ 기호 + 그 줄 [작업] (굵게)
    static StOk         := "69F0AE"   ; ✅·📋 기호
    static StEnd        := "9E9E9E"   ; ❌ 기호
    static StInfo       := "90A4AE"   ; ℹ️ 기호 (그 밖 기호도)
    static SetHint      := "555555"   ; S10 설정 창 회색 안내 글 (예전 777777 - 흰 바탕 대비 약 7.5:1, 계산)
    static SetErr       := "D32F2F"   ; S1 설정 창 아래 줄 '저장 안 함 n건' 빨간 글
    static SetRegOk     := "2E7D32"   ; S8 창 등록 탭 '✓ 등록됨' 진한 초록
    static SetRegNo     := "D32F2F"   ; S8 창 등록 탭 '✗ 미등록' 빨강
    ; 설정 창 디자인 A (사용자 선택 2026-11-07) - 밝은 창 그대로, 꾸밈만
    static SetChip      := "EEF1F4"   ; 슬라이더 값 숫자 칩 바탕
    static SetAccent    := "0277BD"   ; 안내 글 왼쪽 3px 띠 (꾸밈에만 - 글색으로 쓰지 않음: 회색 창 바탕 위 대비 4.2:1)
}

CreateHudGui() {
    global HudGui, HudIniFile, HudAlpha, HudWidth, HudFontSize, HudFontNow, HudAlphaUser, HudClickThrough, HudFontUser, HudWidthPct, HudClickBar, HudOff, HudHiddenByUser
    if (HudGui != "")
        return
    ; 7.7.2 (사용자 2026-11-02): 글자 크기(기본 14)에 맞춰 너비도 같은 비율로 (글자 10일 때 440 - 예전 크기)
    ; 0.3.0: 설정 창에서 고른 글자 크기(HudFontUser)가 있으면 그 값 / 너비는 값 칸 너비 배율(HudWidthPct)까지 (HudDims)
    HudFontNow := HudAlphaPick(HudFontSize, HudFontUser)   ; (저장 값이 있으면 그 값 - 투명도와 같은 고르기)
    HudWidth   := HudDims(HudFontNow, HudWidthPct).width

    ; +E0x08000000 (WS_EX_NOACTIVATE): HUD를 클릭·끌어도 HUD가 활성 창이 되지 않음 -> 작업 창(크롬·메모장) 포커스 유지
    ;  (팝업 메뉴와 같은 방식 / 끌어서 옮기기(WM_NCLBUTTONDOWN)와 끝난 뒤 위치 저장(WM_EXITSIZEMOVE)은 그대로)
    ; 7.6.0 H1 (사용자 2026-10-27): +Border 얇은 테두리 (팝업과 같음 - 밝은 화면 위에서도 HUD 가장자리가 보이게)
    ;  - 테두리가 있어 창 바깥 크기 = 안쪽 + 테두리: Show의 w·h는 안쪽 크기, 높이를 바꿀 때는 HudSetClientSize로 안쪽 크기를 맞춤 (Gui.Move는 바깥 크기라 안쪽이 줄어듦)
    HudGui := Gui("+AlwaysOnTop -Caption +Border +ToolWindow +Owner +E0x08000000", "CounselingHUD")
    HudGui.BackColor := UiCol.HudBg   ; 0.6.0 디자인 A: 16181B (예전 141414)
    ; 0.6.0 UI/UX H3 (사용자 선택 2026-11-07): 클릭 통과가 켜져 있으면 보이는 왼쪽 끝 3px 세로 띠 (줄 글 칸은 x = padX(8 이상)부터라 겹치지 않음)
    ;  - 보임·숨김은 HudApplyClickThrough / 높이는 HUD 높이가 바뀔 때마다 UpdateHud·아래 처음 높이 / 글 칸이라 누름은 HUD 창으로 감 (SS_NOTIFY 없음)
    HudClickBar := HudGui.Add("Text", "x0 y0 w3 h10 Background" UiCol.HudClickBar " Hidden")

    ; 드래그 이동(WM_LBUTTONDOWN) & 드래그 완료 시 위치 자동 저장(WM_EXITSIZEMOVE)
    ;  - 0.1.0: 누름은 바로 끌지 않고 메시지로 판정 (끌면 옮김·그냥 떼면 칸 복사 - OnHudLButtonDown 머리 주석)
    ;    · 누름(0x0201)·두 번 누르기의 둘째 누름(WM_LBUTTONDBLCLK 0x0203 - 같은 처리)·뗌(0x0202)·마우스를 놓침(WM_CAPTURECHANGED 0x0215)
    ;      / 움직임(WM_MOUSEMOVE 0x0200)은 누르는 동안만 받음 (OnHudLButtonDown이 켜고 HudPressEnd가 끔)
    ;    (짐작: AHK Gui 창 종류는 두 번 누르기 메시지를 받는 종류(CS_DBLCLKS)라 빠른 둘째 누름은 0x0201 대신 0x0203으로 옴 - 받지 않으면 둘째 누름으로 끌거나 복사할 수 없음)
    ;  - 0.1.0: 우클릭을 뗌(WM_RBUTTONUP) -> 설정 창 화면 탭 (OnHudRButtonUp - 0.6.0)
    OnMessage(0x0201, OnHudLButtonDown)
    OnMessage(0x0203, OnHudLButtonDown)
    OnMessage(0x0202, OnHudLButtonUp)
    OnMessage(0x0215, OnHudCaptureChanged)
    OnMessage(0x0205, OnHudRButtonUp)
    OnMessage(0x0232, OnHudExitSizeMove)
    OnMessage(0x0020, OnHudSetCursor)   ; 0.3.0 (사용자 2026-11-06 '끌어서 너비'): 양쪽 가장자리 위에서 커서 ↔ (OnHudSetCursor - 너비 끌기 머리 주석)

    hudW := HudWidth
    ; 7.6.0: 줄 글 칸을 만들고 지금 값으로 높이를 정함 (예전: 가운데 맞춤 글 칸 하나, 높이 32 고정)
    ;  - 만들다 오류가 나도 시작은 계속 (세 줄 한 줄씩 높이 72 x 글자 크기 비율 - 로그 한 줄)
    hudH := Round(72 * HudFontNow / 10)
    try hudH := HudLayout()
    catch Any as e
        try Log("HUD  줄 만들기 오류: " e.Message)
    try HudClickBar.Move(0, 0, 3, hudH)   ; 0.6.0 H3: 띠 높이 = HUD 안쪽 높이
    hudPxW := Round(hudW * A_ScreenDPI / 96)   ; 실제 표시 너비 (창 크기는 배율만큼 커짐, 배율 100%면 440 - 기본 자리 계산용 / 7.7.2: 높이는 화면 확인에 안 씀)
    posX := A_ScreenWidth - hudPxW - 145 ; 기본 위치: 화면 우측 상단 윈도우 버튼 왼쪽
    posY := 0                            ; 기본 위치: 화면 최상단 밀착

    ; 이전에 드래그하여 옮겨둔 위치가 있으면 그대로 복원
    saved := false
    try {
        if FileExist(HudIniFile) {
            savedX := IniRead(HudIniFile, "HUD", "X", "")
            savedY := IniRead(HudIniFile, "HUD", "Y", "")
            if (IsNumber(savedX) && IsNumber(savedY)) {
                posX := Integer(savedX)
                posY := Integer(savedY)
                saved := true
            }
        }
    }

    ; 화면 범위 확인 (해상도 변경·모니터 분리로 HUD가 화면 밖에 뜨는 것 방지)
    ;  - 7.7.2 (사용자 2026-11-02 '보조 모니터에 둔 HUD가 F12·다시 켜면 처음 자리로'): 저장된 왼쪽 위 점(조금 안쪽 +20,+10)이
    ;    어느 모니터 안이면 그대로 (HudPosOnScreen - MonitorFromPoint, 저장할 때 WinGetPos와 같은 좌표 기준)
    ;    예전: HUD 전체(주 모니터 배율로 셈한 크기)가 모니터 하나 안에 다 들어가야 했음 -> AHK v2는 모니터별 배율을 따로 다루지 않아
    ;    배율이 다른 보조 모니터에서는 좌표·크기가 어긋나 검사에 떨어지고 기본 자리로 돌아간 것으로 짐작 (도움말 DPIScaling - 업무 PC 로그로 확인)
    ;  - 어느 모니터에도 없으면 기본 자리 (모니터를 뺀 경우 등) / 로그 'HUD  위치 …' 한 줄 (좌표·모니터 수만 - 고객 정보 없음)
    if (saved) {
        if HudPosOnScreen(posX, posY) {   ; (try 한 줄 뒤 else는 try의 else로 읽힘 - 중괄호로 감쌈)
            try Log("HUD  위치 되살림 " posX "," posY " (모니터 " MonitorGetCount() "개)")
        } else {
            try Log("HUD  저장된 위치 " posX "," posY "가 모니터 밖 -> 기본 자리 (모니터 " MonitorGetCount() "개)")
            posX := A_ScreenWidth - hudPxW - 145
            posY := 0
        }
    }

    ; 0.6.0 F7: 사용자가 끈 채(HudOff - HK_config.ini [HUD] Off)면 만들기만 하고 숨김 (자리·크기는 그대로 정함 - F7로 켜면 보임)
    HudGui.Show("x" posX " y" posY " w" hudW " h" hudH (HudOff ? " Hide" : " NoActivate"))
    HudHiddenByUser := HudOff
    WinSetTransparent(HudAlpha, HudGui)   ; 반투명 다크 글래스 효과 (기본 225 - 7.6.0 H1, 예전 170 / 0.6.0 설정 창 화면 탭 값이 있으면 그 값 - HudLoadLook)
    ; (7.6.0: 예전 끝의 UpdateHud는 뺌 - 위 HudLayout이 이미 지금 값을 넣음)
    ; 0.1.0: 저장된 클릭 통과 적용 (반투명(layered) 창이라 WS_EX_TRANSPARENT만 더하면 눌러도 뒤 창이 눌림) + 설정 창 값을 쓰면 로그 한 줄
    HudApplyClickThrough()
    if (HudAlphaUser || HudClickThrough || HudFontUser || HudWidthPct != 100)
        try Log("HUD  설정 창 값: 투명도 " (HudAlphaUser ? HudAlphaUser : "기본 " HudAlpha) " · 클릭 통과 " (HudClickThrough ? "켬" : "끔")
            . " · 글자 " (HudFontUser ? HudFontUser : "기본 " HudFontNow) " · 너비 " HudWidthPct "%")   ; 0.3.0 글자·너비
}

; [HUD 누름] 0.1.0 (사용자 2026-11-02) - 누름·움직임·뗌을 HUD 창 메시지로 판정 (예전: 누르는 순간 바로 끌기 시작)
;  - 누름(0x0201·0x0203): 누른 자리(HUD 안쪽 실제 px)를 기억하고 마우스를 잡음(SetCapture - HUD 밖으로 나가도 움직임·뗌이 HUD로 옴) -> 이 함수는 바로 끝남
;  - 움직임(OnHudMouseMove): 누른 채 끌기 거리(보통 4px)를 넘으면 끌어 옮기기 시작 / 뗌(OnHudLButtonUp): 움직이지 않았으면 뗀 자리의 칸을 복사 (HudClickCell)
;  - 개발 결정 (0.1.0 점검 gap-1): 타이머가 돈 순간의 버튼·커서 상태가 아니라 메시지로 판정 (예전 안: 15ms 타이머 - 스크립트가 바쁘면 이미 뗀 뒤나
;    다른 창을 누르는 중에 판정할 수 있었음) / 메시지 함수는 기다리지 않고 바로 끝남 (Critical 안 씀 - 작업·다른 단축키·타이머가 그대로 끼어듦)
;  - 이 메시지가 늦게 처리된 때 (스크립트가 바빴음 - HudPressAccept):
;    · 아직 누르는 중이고 커서가 HUD 위 -> 지금처럼 (잡음) / 아직 누르는 중인데 커서가 HUD 밖 -> 무시 (이미 끄는 중이었거나 다른 창을 누르는 중 - 끌지도 복사하지도 않음)
;    · 이미 뗌 -> 잡지 않고 줄에 남은 뗌 메시지를 기다림 (HUD 위에서 뗐으면 그 뗌으로 복사 / 끌기는 안 함 - 잡지 않은 누름은 끌지 않음)
;  - 보조 타이머(HudPressTick 50ms): HUD가 숨었거나(F8) 뗐는데 뗌 메시지가 150ms 넘게 안 오면(HUD 밖에서 뗌·잡기를 잃음) 누름을 취소 (끌지도 복사하지도 않음)
;  - 글 칸에 SS_NOTIFY가 없어 글 위를 눌러도 이 창(HudGui)으로 옴 (다른 창(팝업·설정 창의 단추·슬라이더)의 누름은 그대로 넘김)
OnHudLButtonDown(wParam, lParam, msg, hwnd) {
    global HudGui, HudPress, HudFontNow, HudWidthPct, HudHiddenByUser
    if (HudGui == "" || hwnd != HudGui.Hwnd)
        return
    HudPressEnd()   ; 앞 누름이 남았으면 정리
    if HudHiddenByUser   ; 0.1.0 점검 press-3: 숨은 HUD(F8)는 누름 취소 (0.3.0 점검 edge-1: IsWindowVisible 대신 F8 숨김 표시 - WM_SETREDRAW 0 동안 거짓이 되므로)
        return
    over := false, mx0 := 0, wr0 := 0, wx0 := 0, wy0 := 0   ; mx0·wr0·wx0·wy0: 0.3.0 너비 끌기 - 누른 커서 x·HUD 오른쪽 끝·왼쪽 위 (화면 실제 px)
    try {
        WinGetPos(&wx, &wy, &ww, &wh, hwnd)
        pt := Buffer(8, 0)
        DllCall("GetCursorPos", "Ptr", pt)
        mx := NumGet(pt, 0, "Int"), my := NumGet(pt, 4, "Int")
        over := (mx >= wx && mx < wx + ww && my >= wy && my < wy + wh)
        mx0 := mx, wr0 := wx + ww, wx0 := wx, wy0 := wy
    }
    act := HudPressAccept(GetKeyState("LButton", "P"), over)
    if (act == "")
        return
    p := HudLParamXY(lParam)
    ; 0.3.0 너비 끌기: 잡은 누름(cap)이 양쪽 가장자리면 'edge' 모드 (작업 중이면 누름을 받지 않음 - 아래 너비 끌기 머리 주석)
    side := ""
    if (act == "cap") {
        try {
            WinGetClientPos(, , &ccw, , hwnd)
            side := HudEdgeAt(p[1], ccw, HudEdgeZone(HudFontNow, A_ScreenDPI / 96))
        }
        if (side != "" && !HudEdgeCan()) {
            HudTip("⚠️ 작업 중 - HUD 너비는 끝난 뒤 다시", 1500)
            return
        }
    }
    monL := "", leftAvail := 0   ; 점검 edge-3: 왼쪽 끌기 한도 (HudScreenMaxPct와 같은 점 - 왼쪽 위 +20,+10의 모니터 작업 영역)
    if (side == "L") {
        try {
            mon := HudMonitorWorkArea(wx0 + 20, wy0 + 10)
            leftAvail := HudEdgeLeftAvail(wr0, wx0, mon[1], A_ScreenDPI / 96)
            monL := leftAvail ? mon[1] : ""   ; 이미 왼쪽 밖(두 모니터 걸침) -> 당기지 않음
        }
    }
    HudPress := { on: true, cap: (act == "cap"), cx: p[1], cy: p[2], up: 0, edge: side, mx0: mx0, wr0: wr0, pct0: HudWidthPct, last: HudWidthPct, monL: monL, leftAvail: leftAvail, upPending: false }
    if (HudPress.cap)
        DllCall("SetCapture", "Ptr", hwnd)   ; (버튼을 누른 채라 뒤에 있는 HUD도 잡을 수 있음)
    OnMessage(0x0200, OnHudMouseMove)
    SetTimer(HudPressTick, 50)
}

; [누름 받기] 0.1.0 점검 gap-1 - 누름 메시지를 처리하는 순간 버튼이 눌려 있는지(down)·커서가 HUD 위인지(over) -> "cap" 잡음 / "wait" 뗌 메시지만 기다림 / "" 무시 (순수 함수 - t4 10-2절)
HudPressAccept(down, over) => down ? (over ? "cap" : "") : "wait"

; [메시지 자리] 0.1.0 - 마우스 메시지 lParam -> [x, y] (HUD 안쪽 실제 px, 부호 있음 - 잡은 동안 HUD 밖이면 음수일 수 있음) (순수 함수 - t4 10-2절)
HudLParamXY(lParam) {
    x := lParam & 0xFFFF, y := (lParam >> 16) & 0xFFFF
    return [(x >= 0x8000) ? x - 0x10000 : x, (y >= 0x8000) ? y - 0x10000 : y]
}

; [끌기 거리] 0.1.0 - Windows 끌기 시작 거리 [가로, 세로] (GetSystemMetrics SM_CXDRAG 68·SM_CYDRAG 69 - 보통 4px, 실제 px / 못 읽으면 4) - 한 번 읽어 둠
HudDragDist() {
    static d := 0
    if !IsObject(d) {
        cx := DllCall("GetSystemMetrics", "Int", 68, "Int"), cy := DllCall("GetSystemMetrics", "Int", 69, "Int")
        d := [(cx > 0) ? cx : 4, (cy > 0) ? cy : 4]
    }
    return d
}

; [HUD 누른 채 움직임] 0.1.0 - 누른 자리에서 끌기 거리를 넘게 움직이면 끌어 옮기기 시작 (누르는 동안만 받음 - HudPressEnd가 끔)
;  - 끌기는 누를 때 잡은 누름(cap)이고 지금도 누르는 중일 때만 (처리가 늦어 이미 뗐거나 다른 창을 누르는 중이면 끌지 않음 - 그 누름은 끝)
;  - 0.1.0 점검 press-4: 먼저 움직인 만큼 HUD를 옮긴 뒤(HudDragStartPos - WinGetPos·WinMove 순수 HWND) 예전과 같은 WM_NCLBUTTONDOWN + HTCAPTION
;    (창 제목줄을 잡은 것처럼 - 놓으면 WM_EXITSIZEMOVE -> SaveHudPosition)
;    · 커서와 HUD 사이가 처음 누른 자리 그대로라 HUD가 커서보다 늦게 따라오지 않음 (짐작: Windows 옮기기는 시작할 때의 커서 자리를 기준으로
;      그 뒤 움직인 만큼 창을 옮김 - 예전에도 lParam 0(자리 없음)으로 보냈는데 창이 튀지 않았음 / 업무 PC에서 확인)
OnHudMouseMove(wParam, lParam, msg, hwnd) {
    global HudGui, HudPress, HudHiddenByUser
    if (!HudPress.on || HudGui == "" || hwnd != HudGui.Hwnd || !(wParam & 1))   ; MK_LBUTTON
        return
    if HudHiddenByUser {   ; 고침 검증 press-1: 누른 뒤 HUD가 숨음(F8) -> 끌지 않고 누름 끝 (보조 타이머 50ms 틈도 막음 - OnHudLButtonDown press-3과 같은 확인 / 0.3.0 edge-1 F8 표시)
        HudPressEnd()
        return
    }
    if (HudPressEdge() != "") {   ; 0.3.0 가장자리 누름 -> 너비 끌기 (옮기기 아님)
        if (HudPress.cap)
            HudEdgeDrag()
        return
    }
    p := HudLParamXY(lParam), d := HudDragDist()
    dx := p[1] - HudPress.cx, dy := p[2] - HudPress.cy
    if !HudDragMoved(dx, dy, d[1], d[2])
        return
    cap := HudPress.cap
    HudPressEnd()
    if (!cap || !GetKeyState("LButton", "P"))
        return
    h := HudGui.Hwnd
    try {
        WinGetPos(&wx, &wy, , , h)
        np := HudDragStartPos(wx, wy, dx, dy)
        WinMove(np[1], np[2], , , h)
        PostMessage(0xA1, 2, 0, , h)   ; WM_NCLBUTTONDOWN + HTCAPTION (예전처럼 끌어 옮김)
    }
}

; [끌기 시작 자리] 0.1.0 점검 press-4 - HUD 왼쪽 위(wx, wy)를 누른 점에서 움직인 만큼(dx, dy) 옮긴 자리 [x, y] (순수 함수 - t4 10-2절, 실제 px)
HudDragStartPos(wx, wy, dx, dy) => [wx + dx, wy + dy]

; [끌기인지] 0.1.0 - 누른 점에서 움직인 거리(dx·dy)가 끌기 거리(cx·cy) 중 하나라도 넘으면 true (순수 함수 - t4 10-2절, Windows 끌기 판정과 같은 '양옆으로 cx' 뜻)
HudDragMoved(dx, dy, cx, cy) => (Abs(dx) > cx || Abs(dy) > cy)

; [HUD 뗌] 0.1.0 - 누른 채 끌기 거리 안에서 뗐으면 뗀 자리(논리 px - 화면 배율 A_ScreenDPI / 96로 나눔)의 칸을 복사
;  - 복사(클립보드 기다림 최대 1초)는 이 메시지 처리 밖에서 (타이머 한 번 - 메시지 함수는 바로 끝남)
;  - 움직임 메시지 없이 멀리서 뗌(드묾) -> 끌지도 복사하지도 않음
OnHudLButtonUp(wParam, lParam, msg, hwnd) {
    global HudGui, HudPress, HudHiddenByUser
    if (!HudPress.on || HudGui == "" || hwnd != HudGui.Hwnd)
        return
    if HudHiddenByUser {   ; 고침 검증 press-1: 누른 뒤 HUD가 숨음(F8) -> 복사하지 않고 누름 끝 (위 OnHudMouseMove와 같음 / 0.3.0 edge-1 F8 표시)
        HudPressEnd()
        return
    }
    if (HudPressEdge() != "") {   ; 0.3.0 너비 끌기를 놓음 -> 저장 (HudPressEnd -> HudEdgeDone) / 칸 복사 안 함
        if (HudPress.cap)
            HudEdgeDrag()             ; 점검 edge-4: 놓은 커서 자리로 한 번 따라잡음 (배율 같으면 바로 끝 / 걸음 중이면 그 걸음이 끝난 뒤 - 아래 HudPressEnd도 미룸)
        HudPressEnd()
        return
    }
    p := HudLParamXY(lParam), d := HudDragMoved(p[1] - HudPress.cx, p[2] - HudPress.cy, HudDragDist()[1], HudDragDist()[2])
    HudPressEnd()
    if (d)
        return
    scale := A_ScreenDPI / 96
    SetTimer(HudClickCell.Bind(p[1] / scale, p[2] / scale), -1)
}

; [HUD 잡기를 잃음] 0.1.0 - 누르는 동안 다른 창이 마우스를 가져감(WM_CAPTURECHANGED) -> 누름 취소 (끌지도 복사하지도 않음)
OnHudCaptureChanged(wParam, lParam, msg, hwnd) {
    global HudGui, HudPress
    if (HudPress.on && HudPress.cap && HudGui != "" && hwnd == HudGui.Hwnd)
        HudPressEnd()
}

; [HUD 누름 보조] 0.1.0 - 50ms마다: HUD가 숨었거나 뗐는데 뗌 메시지가 150ms(세 번) 넘게 안 오면 누름 취소 (위 머리 주석)
HudPressTick() {
    global HudPress, HudGui, HudHiddenByUser, HudEdgeStep
    if (!HudPress.on) {
        SetTimer(HudPressTick, 0)
        return
    }
    if (HudEdgeStep)   ; 0.3.0 점검 edge-1: 가장자리 끌기 걸음 중 - 다음 틱에
        return
    if (HudGui == "" || HudHiddenByUser) {   ; (0.3.0 edge-1: F8 숨김 표시)
        HudPressEnd()
        return
    }
    if GetKeyState("LButton", "P") {
        HudPress.up := 0
        if (HudPressEdge() != "" && HudPress.cap)
            HudEdgeDrag()   ; 0.3.0 점검 edge-4: 움직임 메시지를 놓쳐도 커서 자리로 따라잡음 (배율 같으면 바로 끝)
        return
    }
    HudPress.up += 1
    if (HudPress.up >= 3)
        HudPressEnd()
}

; [누름 끝] 0.1.0 - 누름 표시를 끄고 움직임 받기·보조 타이머를 끄고, 이 누름이 잡은 마우스를 놓음 (지금도 HUD가 잡고 있을 때만)
HudPressEnd() {
    global HudPress, HudGui, HudEdgeStep
    if (!HudPress.on)   ; 누르는 중이 아니면 할 일 없음 (걸지 않은 움직임 받기를 풀지 않음 - 보조 타이머는 스스로 꺼짐)
        return
    if (HudEdgeStep && HudPressEdge() != "") {   ; 0.3.0 점검 edge-1 (개발 결정): 가장자리 끌기 걸음(다시 배치·x 옮김) 중에 온 뗌·잡기 잃음·숨음
        HudPress.upPending := true                 ;  -> 걸음이 끝난 뒤 HudEdgeDrag가 이 끝내기를 함 (0x0311 이하 메시지 콜백은 Critical이어도 바로 불려 저장이 x 옮김보다 앞설 수 있었음)
        return
    }
    wasCap := HudPress.cap, edge := HudPressEdge(), pct0 := HudPress.HasOwnProp("pct0") ? HudPress.pct0 : 0
    HudPress.on := false
    OnMessage(0x0200, OnHudMouseMove, 0)
    SetTimer(HudPressTick, 0)
    if (wasCap && HudGui != "" && DllCall("GetCapture", "Ptr") == HudGui.Hwnd)
        DllCall("ReleaseCapture")   ; (WM_CAPTURECHANGED가 오지만 누름 표시가 이미 꺼져 아무것도 안 함)
    if (edge != "")
        HudEdgeDone(pct0)             ; 0.3.0 너비 끌기 끝 (뗌·잡기 잃음·보조 타이머·숨음 어느 길이든 - 바뀐 너비 저장)
}

; ==========================================================
; [HUD 가장자리 끌어 너비] 0.3.0 (사용자 2026-11-06 'HUD 너비를 바꿀 때 마우스로 끌어서 바꿀 수 있는 기능도' - 선택 '양쪽' 가장자리 + '바로바로 다시 배치')
;  - 가장자리 = HUD 안쪽 왼쪽·오른쪽 끝에서 HudEdgeZone (개발 결정: 6 논리 px, 글자 14보다 크면 글자 비율로 - 화면 배율 곱함 / 여백 padX(글자 14에서 14)보다 좁아 라벨·값 칸과 안 겹침)
;    · 커서: 가장자리 위면 ↔ (WM_SETCURSOR - IDC_SIZEWE 32644, OnHudSetCursor) / 너비를 바꿀 수 없는 때(작업 중·클릭 통과)는 보통 커서
;  - 누름: 지금 누름 판정(OnHudLButtonDown - SetCapture·움직임·뗌·50ms 보조)과 한 길 - 누른 자리가 가장자리면 'edge' 모드 (HudPress.edge 'L'·'R')
;    · 오른쪽: 오른쪽 끝만 움직임 (왼쪽 자리 그대로) / 왼쪽: 왼쪽 끝만 움직임 (오른쪽 끝 그대로 - 창 x를 함께 옮김, 모니터 작업 영역 왼쪽까지)
;    · 가운데를 누르면 지금처럼 끌어 옮기기·누르고 떼면 칸 복사 / 클릭 통과를 켜면 누를 수 없음 (그대로)
;    · 개발 결정 (조정자 추천): 작업 중(F1~F4·확인창·팝업 고른 작업 시작·F키 넣는 중)에는 가장자리 누름을 받지 않음 - 안내 '⚠️ 작업 중 - HUD 너비는 끝난 뒤 다시'(0.6.0 - 상태 줄)
;      (작업이 HUD를 다시 그리는 것과 부딪히지 않게 - 칸 복사가 작업 중 안 되는 것과 같은 뜻 / 옮기기·복사도 안 함)
;  - 너비 = 값 칸 너비 배율 (설정 창 'HUD 너비'와 같은 HudWidthPct) - 끈 거리(논리 px)만큼 값 칸 너비를 늘리거나 줄여 70~200% 5 단위로 맞춤 (HudEdgePct)
;    / HUD가 있는 모니터 작업 영역 너비까지만 (HudScreenMaxPct - 설정 창 settings-2와 같은 함수)
;  - 끄는 동안: 5% 단위가 바뀔 때만 다시 배치 (HudApplySize - 줄바꿈·높이·깜빡임 막기 그대로, 로그 없이) + 2번 툴팁 'HUD 너비 n%'
;  - 놓으면 (HudEdgeDone): 바뀌었으면 WidthPct 저장(누를 때 값과 비교)·HUD 자리 저장(왼쪽을 끌면 x가 바뀜)
;    ·설정 창이 열려 있으면 그 슬라이더·숫자도 맞춤 · 로그 'HUD  너비 끌어 바꿈 n%' 한 줄 (숫자만 - 고객 정보 없음)
;  - 0.3.0 점검 (wj7oyvy18): edge-1 '숨음' 판정은 F8 숨김 표시(HudHiddenByUser)로·끄는 동안 WM_SETREDRAW 안 씀·걸음(HudEdgeStep) 중 온 뗌·잡기 잃음은 걸음 끝에서 끝냄(저장은 x 옮긴 뒤)
;    / edge-2 왼쪽은 x와 크기를 한 번에(HudSetClientSize·HudEdgeAnchor)·끄는 동안 화면 안으로 옮기지 않음 / edge-3 왼쪽 한도 = 누를 때 오른쪽 끝 - 그 모니터 작업 영역 왼쪽
;      (이미 왼쪽 밖 - 두 모니터 걸침 - 이면 한도·당김 없음) / edge-4 뗌·보조 틱에서 커서 자리로 따라잡음·너비만 바뀌면 글꼴 바꾸기 건너뜀 / edge-5 끄는 사이 작업이 시작되면 끌기를 끝냄(저장)
;  - 짐작: 커서 모양·실제 끌기는 개발 PC에서 창을 띄워 보지 않음 (할일 0.3.0 확인 항목)
; ==========================================================
; [누름이 가장자리 모드인지] 'L'·'R' 또는 "" (HudPress에 edge가 없으면 "")
HudPressEdge() {
    global HudPress
    return (HudPress.HasOwnProp("edge") && HudPress.on) ? HudPress.edge : ""
}

; [가장자리 너비] 글자 크기·화면 배율 -> 가장자리로 볼 실제 px (6 논리 px - 글자 14보다 크면 글자 비율로 키움, 순수 함수 - t4)
HudEdgeZone(font, scale) => Round(Max(6, 6 * font / 14) * scale)

; [어느 가장자리인지] HUD 안쪽 x(실제 px)·안쪽 너비 cw·가장자리 너비 zone -> 'L'·'R'·"" (순수 함수 - t4)
HudEdgeAt(x, cw, zone) => (cw <= zone * 2) ? "" : (x >= 0 && x < zone) ? "L" : (x >= cw - zone && x < cw) ? "R" : ""

; [너비를 끌어 바꿀 수 있는지] 클릭 통과 끔 + 작업 중 아님 (칸 복사와 같은 '작업 중' 판정 - HudClickCell)
HudEdgeCan() {
    global IsMacroRunning, IsConfirming, HudClickThrough
    return !(HudClickThrough || IsMacroRunning || IsConfirming || PopupManager.Busy || KeyQ.starting > 0 || SetWin.gui != "")   ; 0.6.0: 설정 창이 열려 있으면 끌지 않음 (화면 탭 너비 슬라이더와 어긋나지 않게)
}

; [커서 모양] WM_SETCURSOR - HUD 안쪽(HTCLIENT 1)이고 가장자리 위이고 바꿀 수 있으면 ↔ (그 밖은 넘김 - 보통 화살표)
;  - 글 칸은 SS_NOTIFY가 없어 커서 판정이 HUD 창으로 옴 (wParam = HUD 창)
OnHudSetCursor(wParam, lParam, msg, hwnd) {
    global HudGui, HudFontNow
    if (HudGui == "" || hwnd != HudGui.Hwnd || wParam != HudGui.Hwnd || (lParam & 0xFFFF) != 1 || !HudEdgeCan())
        return
    side := ""
    try {
        pt := Buffer(8, 0)
        DllCall("GetCursorPos", "Ptr", pt)
        WinGetClientPos(&cx, , &cw, , HudGui.Hwnd)
        side := HudEdgeAt(NumGet(pt, 0, "Int") - cx, cw, HudEdgeZone(HudFontNow, A_ScreenDPI / 96))
    }
    if (side == "")
        return
    DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32644, "Ptr"))   ; IDC_SIZEWE
    return true
}

; [끈 너비 배율] 가장자리('L'·'R')·끈 거리 dx(논리 px, 오른쪽 +)·글자 크기·누를 때 배율·화면 한도(0 = 없음) -> 새 배율 (70~200 5 단위, 순수 함수 - t4)
;  - 오른쪽은 끈 만큼, 왼쪽은 반대로 값 칸 너비가 바뀜 (HudDims 값 칸 너비 기준 - 100% 너비에 대한 비율)
HudEdgePct(side, dx, font, pct0, maxPct) {
    base := HudDims(font, 100).valW
    if (base <= 0)
        return pct0
    newW := HudDims(font, pct0).valW + ((side == "L") ? -dx : dx)
    pct := HudSnapPct(newW * 100 / base)
    return (maxPct && pct > maxPct) ? maxPct : pct
}

; [왼쪽을 끈 HUD x] 누를 때 오른쪽 끝(실제 px)·새 바깥 너비·모니터 작업 영역 왼쪽 -> 새 x (오른쪽 끝 그대로 - 작업 영역 왼쪽까지, 순수 함수 - t4)
;  - monL "" = 누를 때 이미 그 모니터 왼쪽 밖(두 모니터에 걸침 - 점검 edge-3) -> 당기지 않음 (오른쪽 끝 그대로가 우선)
HudEdgeLeftX(right0, newW, monL) => (monL == "") ? right0 - newW : Max(monL, right0 - newW)

; [왼쪽으로 넓힐 수 있는 너비] 0.3.0 점검 edge-3 - 누를 때 오른쪽 끝·왼쪽 x·그 모니터 작업 영역 왼쪽(실제 px)·화면 배율 -> 논리 px (테두리 몫 4 뺌 / 이미 왼쪽 밖이면 0 = 한도 없음, 순수 함수 - t4)
HudEdgeLeftAvail(right0, x0, monL, scale) => (x0 < monL) ? 0 : (right0 - monL) / scale - 4

; [너비 끌기 움직임] 커서 자리(화면 실제 px)로 끈 거리를 재어 5% 단위가 바뀔 때만 다시 배치 (HudApplySize 로그 없이) / 왼쪽이면 x를 옮겨 오른쪽 끝 그대로
HudEdgeDrag() {
    global HudPress, HudGui, HudFontNow, HudEdgeStep, HudEdgeAnchor
    if (HudEdgeStep || HudPressEdge() == "")   ; 걸음 중 다시 들어옴(메시지 끼어듦) -> 그 걸음이 끝난 뒤 처리 / 끌기가 이미 끝남
        return
    if !HudEdgeCan() {                           ; 0.3.0 점검 edge-5: 끄는 사이 작업이 시작됨 -> 끌기를 끝냄 (그때까지 바뀐 너비 저장 - HudPressEnd -> HudEdgeDone)
        HudPressEnd()
        return
    }
    HudEdgeStep := true
    try {
        try DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32644, "Ptr"))   ; 잡은 동안은 WM_SETCURSOR가 안 와서 직접
        pt := Buffer(8, 0)
        if DllCall("GetCursorPos", "Ptr", pt) {
            maxPct := HudScreenMaxPct(HudFontNow)
            if (HudPress.edge == "L" && HudPress.leftAvail > 0) {   ; 점검 edge-3: 왼쪽은 (누를 때 오른쪽 끝 - 그 모니터 작업 영역 왼쪽) 안까지
                mL := HudMaxPct(HudFontNow, HudPress.leftAvail)
                maxPct := maxPct ? Min(maxPct, mL) : mL
            }
            pct := HudEdgePct(HudPress.edge, (NumGet(pt, 0, "Int") - HudPress.mx0) / (A_ScreenDPI / 96), HudFontNow, HudPress.pct0, maxPct)
            if (pct != HudPress.last) {
                HudPress.last := pct
                HudEdgeAnchor := (HudPress.edge == "L") ? { right: HudPress.wr0, minX: HudPress.monL } : 0   ; 점검 edge-2: 왼쪽은 x와 크기를 한 번에 (HudSetClientSize)
                try
                    HudApplySize(HudFontNow, pct, true)
                finally
                    HudEdgeAnchor := 0
                HudTip("ℹ️ HUD 너비 " pct "%", 1500)
            }
        }
    } finally {
        HudEdgeStep := false
    }
    if (HudPress.on && HudPress.HasOwnProp("upPending") && HudPress.upPending)   ; 걸음 중에 온 뗌 등 -> 이제 끝냄 (x를 옮긴 뒤 저장)
        HudPressEnd()
}

; [너비 끌기 끝] 누를 때 배율(pct0)과 다르면: WidthPct 저장(0.6.0: 100%면 지움 = 기본값 - 설정 창 [저장]과 같은 규칙)·HUD 자리 저장·로그 한 줄 (같으면 아무것도 안 함)
HudEdgeDone(pct0) {
    global HudWidthPct, HudWidthUser, HudIniFile
    if (!pct0 || HudWidthPct == pct0)
        return
    try {
        if (HudWidthPct == 100) {
            if FileExist(HudIniFile)   ; 0.6.0 점검 v60-x1
                IniDelete(HudIniFile, "HUD", "WidthPct")
        } else
            IniWrite(HudWidthPct, HudIniFile, "HUD", "WidthPct")
        HudWidthUser := (HudWidthPct == 100) ? 0 : HudWidthPct
    } catch {
        NoteWriteFail("HUD 너비")
    }
    SaveHudPosition()
    try Log("HUD  너비 끌어 바꿈 " HudWidthPct "%")
}

; [HUD 툴팁] 0.1.0 점검 press-2 - HUD 칸 복사·설정 창 안내는 2번 툴팁 + 그 번호만 지우는 따로 숨김 타이머
;  - 1번 툴팁(Tip)을 쓰면 콜대기·재확인·작업 진행 안내(시간 0 = 계속 보임)가 지워져서 / 위치는 1번처럼 마우스 옆
;  - 0.6.0 상태 줄 (사용자 선택 2026-11-07): HUD가 보이면 2번 툴팁 대신 상태 줄 (src "hud" - TipSeq를 올리지 않음) -> ms 뒤 바탕 안내 또는 '마지막 결과 흐리게'
;    (그 사이 Tip이 상태 줄을 덮었으면 HudTipHide는 상태 줄을 건드리지 않음) / 설정 창 안의 안내는 설정 창 아래 안내 줄 (SettingsNote)
HudTip(msg, ms := 1500) {
    if HudStatusOn() {
        ToolTip(, , , 2)
        HudStatusShow(msg, "hud")
    } else
        ToolTip(msg, , , 2)
    SetTimer(HudTipHide, -ms)
}
;  - 0.6.0 점검 A3: 덮인 짧은 안내(Tip)의 시간이 남았으면 그 안내를 다시 보임 (남은 시간 뒤 HideTip 타이머가 끝을 맡음)
HudTipHide() {
    ToolTip(, , , 2)
    if (HudStat.src != "hud" || !HudStatusOn())
        return
    if (TipBg.tipUntil && A_TickCount < TipBg.tipUntil) {
        HudStatusShow((TipBg.tipRaw != "") ? KeyText(TipBg.tipRaw, true) : TipBg.tipText, "tip")   ; (0.10.0 재점검 rt-3: 지금 키 이름으로)
        return
    }
    if !TipBgShow()
        HudStatusRest()
}

; [HUD 칸 누름 -> 복사] 0.1.0 - 누른 자리(x·y - HUD 안쪽 논리 px)의 칸 글을 클립보드에 (판정은 HudCellHit·HudCopyPlan - 순수 함수)
;  - 작업 중(F1~F4 등 IsMacroRunning·확인창 IsConfirming·팝업에서 고른 작업 시작 중 PopupManager.Busy·F키를 넣는 중 KeyQ.starting)이면 넣지 않음
;    (작업이 클립보드를 백업·사용하는 중이라 - 툴팁 '⚠️ 작업 중 - 복사 안 함')
;  - 넣기는 이 스크립트 관례 (빈 값 -> 값 -> ClipWait 1초, 다른 프로그램이 클립보드를 잡으면 대입이 오류라 try) / 못 넣으면 툴팁 '⚠️ 복사 못 함'
;  - 로그 'HUD  칸 복사 (전화번호 · 11자)' (칸 이름·글자 수만 - 고객 값 없음) / 툴팁은 2번 (HudTip)
;  - 0.1.0 점검 press-1: F2 1부가 끝나 증상 선택을 기다리는 중(Step3Context.chromeHwnd)이면 F2 클립보드 백업도 복사한 값으로 바꿈
;    (2부 끝·증상 취소 때 RestoreStep3Clipboard가 백업을 되돌림 -> 바꾸지 않으면 HUD에서 복사한 값이 F2 전 클립보드로 덮임)
;    · 작업 밖에서 남는 클립보드 백업은 이것뿐 (이력셋·물결 붙여넣기 Step4ClipBak*·F3은 작업 끝에 비움 / F1은 백업 없음 - 코드 확인 2026-11-02)
HudClickCell(x, y) {
    global HudCellMap, IsMacroRunning, IsConfirming, Step3Context, Step3ClipBak, Step3ClipBakAll
    if (A_IsSuspended)   ; 고침 검증 press-1 (개발 결정): F8 일시정지 중이면 조용히 안 함 (일시정지 = HUD 숨김 - 숨기기 직전에 누른 것이 늦게 와도 클립보드를 바꾸지 않음, 툴팁 없음)
        return
    busy := (IsMacroRunning || IsConfirming || PopupManager.Busy || KeyQ.starting > 0)
    plan := HudCopyPlan(HudCellMap, HudCellHit(HudCellMap, x, y), busy)
    if (plan.log != "")
        try Log(plan.log)
    if (plan.text == "") {
        if (plan.tip != "")
            HudTip(plan.tip, 1500)
        return
    }
    ok := false
    try {
        A_Clipboard := ""
        A_Clipboard := plan.text
        ok := ClipWait(1)
    }
    if (ok) {
        HudTip(plan.tip, 1200)
        try Log("HUD  칸 복사 (" plan.name " · " StrLen(plan.text) "자)")
        if (IsObject(Step3Context) && Step3Context.HasOwnProp("chromeHwnd") && Step3Context.chromeHwnd) {
            Step3ClipBak := plan.text, Step3ClipBakAll := ""
            try Log("HUD  증상 선택 대기 중 - F2 클립보드 백업도 복사한 값으로")
        }
    } else {
        HudTip("⚠️ 복사 못 함", 2000)
        try Log("HUD  칸 복사 못 함 (" plan.name " - 클립보드에 넣지 못함)")
    }
}

; [HUD 누른 칸] 0.1.0 - 칸 자리 표(HudCellMap - HudLayout)와 누른 자리(x·y - HUD 안쪽 논리 px) -> { r: 줄 번호, c: 칸 번호 } (순수 함수 - t4 10절)
;  - c > 0 = 그 칸 / c = 0 = 칸 아님 (라벨·여백·줄 사이·칸이 없는 줄(0.10.0까지 '선입력' - 지금 HUD 줄은 모두 칸이 있음)·줄 끝 빈자리 - 아무것도 안 함)
;  - c = -1 = 칸을 알 수 없음: 칸이 여럿인 줄인데 글 너비를 못 재어 칸 자리가 없음 (rects 빈 표)
;  - 0.3.0: 칸 자리는 HudCellRects (줄이 바뀐 칸·긴 이름 둘째 줄도 그 칸 - 예전 '둘째 줄부터는 알 수 없음'을 뺌) / 칸이 하나인 줄(주소)은 값 칸 전체가 그 칸
HudCellHit(map, x, y) {
    for ri, m in map {
        if (y < m.top || y >= m.bottom)
            continue
        if (x < m.valX || x >= m.valX + m.valW || !m.cells.Length)
            return { r: ri, c: 0 }
        if (!m.rects.Length)
            return { r: ri, c: -1 }
        rx := x - m.valX, ry := y - m.top
        for rc in m.rects
            if (rx >= rc.x1 && rx < rc.x2 && ry >= rc.y1 && ry < rc.y2)
                return { r: ri, c: rc.c }
        return { r: ri, c: 0 }
    }
    return { r: 0, c: 0 }
}

; [HUD 칸 복사 판정] 0.1.0 - 칸 자리 표·누른 칸(HudCellHit)·작업 중인지 -> { text: 넣을 글("" = 안 넣음), tip: 툴팁("" = 없음), name: 칸 이름, log: 남길 로그("" = 없음) } (순수 함수 - t4 10절)
;  - 칸 아님 -> 아무것도 안 함 / 작업 중 -> '⚠️ 작업 중 - 복사 안 함' / 칸을 알 수 없음 -> '⚠️ 칸을 알 수 없음 - 복사 안 함'
;  - 값이 빈 칸(HUD에 '-' - 복사 값 "") -> '⚠️ 인입 이름 비어 있음 - 복사 안 함' (개발 결정: 눌린 것을 알 수 있게 짧은 툴팁)
;  - 그 밖 -> 칸의 복사 값 + '📋 전화번호 복사' (로그 '칸 복사'는 넣은 뒤 HudClickCell이 남김)
HudCopyPlan(map, hit, busy) {
    if (hit.c == 0)
        return { text: "", tip: "", name: "", log: "" }
    label := map[hit.r].label
    if (busy)
        return { text: "", tip: "⚠️ 작업 중 - 복사 안 함", name: "", log: "HUD  작업 중이라 칸 복사 안 함 (" label " 줄)" }
    if (hit.c < 0)
        return { text: "", tip: "⚠️ 칸을 알 수 없음 - 복사 안 함", name: "", log: "HUD  누른 칸을 알 수 없음 (" label " 줄)" }
    cell := map[hit.r].cells[hit.c]
    if (cell.copy == "")
        return { text: "", tip: "⚠️ " cell.name " 비어 있음 - 복사 안 함", name: cell.name, log: "" }
    prev := map[hit.r].HasOwnProp("prev") && map[hit.r].prev   ; 0.6.0 UI/UX H1: 앞 고객 인입 줄 -> 복사는 그대로, 툴팁 '📋 이전 고객 전화번호 복사'
    return { text: cell.copy, tip: "📋 " (prev ? "이전 고객 " : "") cell.name " 복사", name: cell.name, log: "" }
}

; [HUD 우클릭] 0.1.0 - HUD를 우클릭해 떼면 설정 창 화면 탭 (0.6.0 - 예전 작은 HUD 설정 창) (다른 창의 우클릭은 그대로 넘김)
OnHudRButtonUp(wParam, lParam, msg, hwnd) {
    global HudGui
    if (HudGui == "" || hwnd != HudGui.Hwnd)
        return
    SettingsOpen("우클릭", 1)   ; 0.6.0 통합 설정 창 화면 탭
}

;  - 0.6.0 확인 점검 z60-f1·r1: 설정 창이 열린 동안 손으로 끌어 놓은 자리는 [취소]가 되돌릴 자리(SetWin.hud0 x·y)로 삼음
;    ([취소]는 미리 보기(HudKeepOnScreen)가 옮긴 자리만 되돌림 - 손으로 옮긴 자리는 0.5.0처럼 남음)
OnHudExitSizeMove(wParam, lParam, msg, hwnd) {
    global HudGui
    if (HudGui == "" || hwnd != HudGui.Hwnd)
        return
    SaveHudPosition()
    if (SetWin.gui != "" && IsObject(SetWin.hud0)) {
        try {
            WinGetPos(&x, &y, , , HudGui.Hwnd)
            SetWin.hud0.x := x, SetWin.hud0.y := y
        }
    }
}

SaveHudPosition() {
    global HudGui, HudIniFile
    if (HudGui == "")
        return
    try WinGetPos(&currX, &currY, , , HudGui.Hwnd)   ; 0.3.0 점검 settings-3: 순수 HWND (F8로 숨긴 HUD도 - 숨긴 동안 설정 창에서 크기를 바꿔 옮긴 자리 저장)
    catch
        return
    try {
        IniWrite(currX, HudIniFile, "HUD", "X")
        IniWrite(currY, HudIniFile, "HUD", "Y")
        try Log("HUD  위치 저장 " currX "," currY)   ; 7.7.2: 끌어 옮긴 뒤·F8로 숨길 때 (좌표만 - 위치 되살림 확인용)
    } catch {
        NoteWriteFail("HUD 위치")
    }
}

; [HUD 자리가 화면 안인지] 7.7.2 - 왼쪽 위 점에서 조금 안쪽(+20, +10)이 어느 모니터 안이면 true (MonitorFromPoint, 모니터 없음 = 0)
;  - WinGetPos·Show와 같은 좌표 기준(이 스크립트의 DPI 방식)으로 보므로 배율이 다른 보조 모니터에서도 저장한 자리를 그대로 받음
;  - HUD가 모니터 끝에 조금 걸쳐도 받음 (끌어서 옮길 수 있으면 됨)
HudPosOnScreen(x, y) {
    try return DllCall("MonitorFromPoint", "Int64", ((y + 10) << 32) | ((x + 20) & 0xFFFFFFFF), "UInt", 0, "Ptr") != 0   ; MONITOR_DEFAULTTONULL
    return false
}

; [HUD 갱신] 지금 값으로 줄 글·높이를 다시 정함 (7.6.0 - HudLayout) -> HUD 창은 높이만 바뀜 (왼쪽 위 자리·너비 그대로)
;  - F8 일시정지로 숨겨져 있어도 값만 바뀜 (다시 보일 때 SetHudVisible이 또 부름)
;  - HUD 그리기 오류가 F1~F3 흐름을 멈추지 않게 try (로그 'HUD' 한 줄 - 오류 문구만, 고객 값 없음)
;  - 7.6.0 H1: 크기는 안쪽 크기로 맞춤 (HudSetClientSize - 테두리 때문에 Gui.Move를 쓰지 않음)
;  - 7.7.0 (점검 지적 - 선입력): 그리는 동안 Critical (다른 스레드의 UpdateHud가 끼어들어 칸 만들기·y 누적이 섞이지 않게)
;    · 선입력 키 단축키 스레드가 작업 스레드의 HudLayout 도중에 끼어들 수 있음 -> 그리는 몇 ms 동안만 끼어들기를 막고, 부른 스레드의 원래 값으로 되돌림
;      (0.11.0부터 선입력은 UpdateHud 대신 KeyQTipUpdate를 부르지만, 다른 스레드(타이머·HUD 누름·설정 창 등)도 부르므로 그대로)
;      (되돌리지 않으면 작업 스레드 전체가 Critical이 되어 Esc 비상 중지가 끼어들지 못함)
UpdateHud() {
    global HudGui, HudWidth, HudClickBar
    if (HudGui == "")
        return
    prevCrit := A_IsCritical
    Critical
    try {
        h := HudLayout()
        HudSetClientSize(HudWidth, h)
        try HudClickBar.Move(0, 0, 3, h)   ; 0.6.0 UI/UX H3: 클릭 통과 띠도 HUD 높이에 맞춤 (줄바꿈·글자 크기로 높이가 바뀜 - 검증 의견)
    } catch Any as e {
        try Log("HUD  줄 그리기 오류: " e.Message)
    } finally {
        Critical(prevCrit)   ; 0 = 끔 (개발 PC 시험 2026-10-27: Critical(0) 뒤 A_IsCritical 0)
    }
}

; [HUD 안쪽 크기 맞추기] 7.6.0 H1 (사용자 2026-10-27 - 테두리) - w·h는 안쪽 크기 (논리 px - CreateHudGui의 Show w·h와 같은 뜻)
;  - 창 바깥 크기 = 지금 바깥·안쪽 크기 차이(테두리)를 실제 픽셀로 재어 더함 (배율 반올림으로 1px 어긋나지 않게 WinGetPos·WinGetClientPos·WinMove 실제 픽셀)
;  - 순수 HWND로 불러 F8로 숨긴 HUD도 찾음 (DetectHiddenWindows와 상관없음) / 자리(왼쪽 위)는 그대로
HudSetClientSize(w, h) {
    global HudGui, HudEdgeAnchor
    scale := A_ScreenDPI / 96
    WinGetPos(, , &ow, &oh, HudGui.Hwnd)
    WinGetClientPos(, , &cw, &ch, HudGui.Hwnd)
    nw := Round(w * scale) + (ow - cw), nh := Round(h * scale) + (oh - ch)
    if IsObject(HudEdgeAnchor)   ; 0.3.0 점검 edge-2: 왼쪽 가장자리 끌기 - 오른쪽 끝 그대로 x와 크기를 한 번에 (HudEdgeLeftX - 따로 옮기면 그 사이 오른쪽 끝이 흔들림)
        WinMove(HudEdgeLeftX(HudEdgeAnchor.right, nw, HudEdgeAnchor.minX), , nw, nh, HudGui.Hwnd)
    else
        WinMove(, , nw, nh, HudGui.Hwnd)
}

; [HUD 줄 글] 7.6.0 (사용자 2026-10-27) - 전역 값 -> HUD 줄 배열 [{ label, text, filled[, labelColor, cells] }] (순수 함수 - 화면 없이 시험, t4 10절)
;  - 줄 1 '인입': 이름 | 전화번호 | 인입유형('ARS 구분') - F1 고객정보 기록 때 채워짐
;  - 줄 2 'CSMS': CSMS 이름 | 계약자 / CSMS 이름 | 휴대폰번호 | 실사용자 - F1 CSMS 결과 (0.10.0: 맨 끝 ' | 2027-03-31' - 계약종료일, 아래)
;    · 0.10.0 (사용자 2026-11-10 'HUD 생년월일이나 사업자번호 들어가는 자리에 … 계약종료일을 넣어줘' · '주소와 같은 계약' · 'HUD에서만 빼기'):
;      맨 끝 칸 = CSMS 계약 목록 '계약종료일'(CurrentContractEnd - 주소 줄과 같은 계약, ScanCsmsResult endDate) 보이는 날짜 그대로 / 값이 비면 칸 없음 / 색은 기본색
;      (0.11.0 사용자 2026-11-10 'HUD에 종료 글자는 빼자': 0.10.0의 앞 글자 '종료 '를 뺌 - 복사 값·칸 이름 '계약종료일'·복사 툴팁은 그대로
;       / 점검 hd-2: 값이 '-'·빈칸뿐이면 빈 값으로 보아 칸 없음 - 빈 값과 같게, 회색 '-' 칸을 눌러 '-'가 복사되지 않게)
;      (0.4.0~0.9.0은 이 자리에 생년월일·사업자번호(HudBirthView) - 값은 그대로 읽어 CurrentBirthDate에 두고 물결 메뉴 [F5]로 붙임, HUD에서만 뺌)
;    · 0.0.1 (사용자 2026-11-02): 계약번호·제품군(괄호)을 HUD에서 뺌 (값·F2·물결 메뉴·붙여넣기는 그대로 - 보이는 것만)
;      / '실사용자' 결과면 이름 옆에 CSMS 화면 '휴대폰번호'(CurrentCsmsPhone - 숫자만 저장, HudPhone으로 하이픈) / '계약자'면 번호 칸 없음 (조회한 번호와 같음)
;      / 0.10.0 (사용자 2026-11-10): '계약자'라도 번호가 인입번호와 다르거나 인입번호가 비었으면 번호 칸을 보임 · 두 번호가 다르면 번호 노랑 (아래 cells 앞 주석)
;    · 개발 결정: 실사용자인데 번호를 못 읽었으면 '이름 | - | 실사용자' / 종류를 모르면(빈 값) '이름 | -' (예전처럼 이름 | 종류 두 칸 - 0.10.0: 번호가 인입번호와 다르거나 인입번호가 비었으면 '이름 | 번호 | -')
;  - 줄 3 '주소': 실사용자 주소 (F1 CSMS 결과) - 길면 HUD가 값 칸 안에서 줄을 바꿈 (HudLayout)
;  - 빈 값은 '-' / 칸 사이는 ' | ' / 값 안 줄바꿈·탭·빈칸 여럿은 빈칸 하나 (OneLineText)
;  - 줄을 더하려면 이 배열에 { label, text, filled }를 더하면 됨 (HudLayout이 칸을 더 만듦) / labelColor(선택): 라벨 글색 (없으면 UiCol.HudLabel - 0.6.0 디자인 A, 예전 하늘색 4FC3F7) · labelBold(선택): 굵은 이름표 (노랑 '이전' - 0.10.0까지 '선입력'도)
;  - 색: 칸(cells)의 color (0.3.0부터 HudLayout이 칸 색으로 그림 - 칸 단위 줄바꿈) / color 없는 칸은 줄 기본색(흰색·회색)
;    · (0.6.0 전반 점검 B5: 0.0.1의 줄 색 조각 parts·HudPartsRow를 뺌 - 시험만 읽었음 / 줄 글 text = 칸 글을 ' | '로 이은 것, HudCellsJoin)
;  - 0.11.0 (사용자 2026-11-10 '그 선입력은 … 마우스 툴팁에다 표시를 해 줘' -> '마우스 옆으로 옮김'): 7.7.0~0.10.0의 줄 4 '선입력'(남은 키가 있을 때만 생기던 노랑 이름표 줄)을 뺌
;    -> 마우스 옆 노랑 표시 ([파트 0-1] [선입력 표시] KeyQTip) / HUD는 늘 세 줄 + 상태 줄 (선입력 때문에 높이가 늘었다 줄었다 하지 않음)
;  - HUD 개선 (사용자 선택 2026-10-27 - 보이는 것만, 붙이는 값은 그대로):
;    · H6: 인입 줄 전화번호만 하이픈으로 보임 (HudPhone - 물결 메뉴 [F2] 미리보기·붙이는 값은 숫자만 그대로) / 0.0.1 CSMS 줄 휴대폰번호도
;    · H7: ARS 본인확인 고객(CurrentArsVerified)이면 인입 줄 이름 뒤 '(확인)' (7.8.0 점검 gap3: 이름을 못 읽었으면 '(확인)'만)
;    · H3: filled = 그 줄에 값이 하나라도 있는지 (모든 칸 '-'면 false -> HudLayout이 값 칸 글을 회색으로 - 색 있는 칸은 제 색 그대로 / 0.6.0 디자인 A: 회색 UiCol.HudEmpty 7A8089, 줄에 값이 있어도 '-' 칸은 회색 - HudEmptyGray)
;  - 색 글자 (0.0.1 사용자 2026-11-02 '다를 때만 주황' -> 0.2.2 사용자 2026-11-06 아래 표로 바뀜 - 굵기·글꼴은 줄 그대로, 색만):
;    · 0.2.2 사용자 요청 2026-11-06: 'CSMS 이름이 인입 이름과 같고 인입이 빨간색인 경우 CSMS도 빨간색으로 표시해 줘'
;      + '주황은 빨강과 차이가 적어 시인성 좋게' + '확인 안 됨 + 같음을 둘 다 초록으로'
;      (본인확인 + 이름 다름의 CSMS 색은 사용자가 답하지 않아 노랑으로 정함 - 조정자 추천, 견본: 바탕 141414·라벨 4FC3F7·값 흰색)
;    · 표 (인입 이름 부분 = '홍길동(확인)' 또는 '(확인)' - '(확인)'도 이름과 같은 색 / CSMS 줄 이름):
;        본인확인(CurrentArsVerified) + 두 이름 같음  -> 인입 빨강 · CSMS 빨강 (빨강 = UiCol.HudNameRed FF6B6B - 0.6.0 디자인 A, 예전 FF5252)
;        본인확인 + 두 이름 다름                      -> 인입 빨강 · CSMS 노랑 FFD740 (0.0.1~0.2.1 주황 FFA726)
;        본인확인 아님 + 두 이름 같음                 -> 인입 초록 69F0AE · CSMS 초록 69F0AE
;        본인확인 아님 + 두 이름 다름                 -> 인입 기본색(흰색) · CSMS 노랑 FFD740
;        한쪽 이름이 빔(CSMS 조회 전·결과 없음 등)    -> 같음/다름 판정 없음: 인입은 본인확인이면 빨강 아니면 기본색 · CSMS 기본색
;        0.10.0 사업자 계약(CSMS 생년월일 칸이 10자리 사업자번호)  -> CSMS 이름 하늘색 81D4FA (위 네 줄보다 먼저 - 사용자 2026-11-10) · 인입은 위 규칙 그대로
;    · 같음/다름 = HudNamesSame / HudNamesDiffer (둘 다 비지 않았을 때만 - 한 줄로 고른 뒤 빈칸을 모두 지우고 비교, 개발 결정 0.0.1)
;    · 그 밖(전화번호·' | '·인입유형·계약자·실사용자·주소 줄 등)은 지금 색 규칙 그대로 / 0.3.0: 칸을 넘으면 칸 단위로 줄바꿈 (색 그대로 - HudLayout·HudFlow)
;    · 0.0.1 때 '같으면 녹색'을 뺀 까닭(평소 대부분 줄이 녹색이라 눈에 안 띔·빨강과 녹색을 함께 쓰면 색각이 약한 사람이 구별하기 어려움 - 사용자 2026-11-02)은
;      0.2.2에서 사용자가 다시 정함 ('확인 안 됨 + 같음을 둘 다 초록으로' - 본인확인 + 같음은 빨강이라 빨강·초록이 한 줄에 함께 나오지는 않음)
;  - cells (0.1.0 사용자 2026-11-02 - 칸을 누르면 클립보드로): 줄의 칸 [{ t: 보이는 글, copy: 넣을 글, name: 칸 이름[, color] }] - t를 ' | '로 이은 것이 text (HudCellsJoin)
;    · 인입 줄: 인입 이름('(확인)'을 뺀 이름만) · 전화번호(숫자만 - 물결 메뉴 [F2]와 같은 값) · 인입유형
;    · CSMS 줄: CSMS 이름 · (실사용자이거나 번호가 인입번호와 다르면 - 0.10.0) 계약자 전화번호(숫자만 - [F4]와 같은 값) · CSMS 구분(계약자/실사용자)
;      · (값이 있으면 - 0.10.0) 계약종료일 (보이는 날짜 그대로, 칸 이름 '계약종료일' -> 툴팁 '📋 계약종료일 복사') / 주소 줄: 주소 하나 (보이는 그대로 - 한 줄로 고른 값)
;    · 빈 값('-')은 copy가 "" (HudCopyPlan이 복사하지 않음)
;  - 0.6.0 UI/UX H1 (사용자 선택 2026-11-07): '인입' 줄이 앞 고객 값이면(HudInPrev - F1이 새 고객을 읽는 동안·그 전에 멈춘 뒤) 이름표 '이전'(노랑 UiCol.HudPrevLabel)
;    + 값·' | '를 모두 회색(UiCol.HudPrevValue - 위 이름 색 표보다 먼저) + row.prev (HudCopyPlan 복사 툴팁에 '이전 고객') / 값이 하나도 없으면 '인입' 그대로
;    · 예: '이전  홍길동 | 010-1234-5678 | 렌탈해지' (모두 회색) / 복사 값은 그대로
HudRows() {
    global CurrentCustomerName, CurrentPhoneNumber, CurrentArsType, CurrentArsVerified
    global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, HudInPrev   ; (0.10.0: 생년월일 CurrentBirthDate 대신 계약종료일)
    global CurrentBirthDate                                                                                   ; (0.10.0: 보이지 않고 사업자 계약인지만 봄 - 아래 csmsColor 사업자 하늘색)
    static yellow := "FFD740", green := "69F0AE"   ; 0.2.2 (위 표 - 주황 FFA726은 노랑으로 바뀜)
    red := UiCol.HudNameRed                          ; 0.6.0 디자인 A (사용자 승인 2026-11-07): 빨강 FF5252 -> FF6B6B (조금 밝게 - 위 표의 빨강)
    name := OneLineText(CurrentCustomerName)
    ; 7.8.0 점검 gap3: 이름을 못 읽었어도 ARS 본인확인이면 '(확인)'만 (7.7.x까지는 업무.txt 첫 줄에 '(확인)'만이라도 적었음)
    nameShown := (name != "") ? name (CurrentArsVerified ? "(확인)" : "") : (CurrentArsVerified ? "(확인)" : "-")
    kind := OneLineText(CurrentCsmsKind)
    phoneT := HudVal(HudPhone(CurrentPhoneNumber)), typeT := HudVal(CurrentArsType)
    csmsT := HudVal(CurrentCsmsName), cPhoneT := HudVal(HudPhone(CurrentCsmsPhone)), kindT := HudVal(kind), addrT := HudVal(CurrentCsmsAddr)
    rows := []
    namesSame := HudNamesSame(CurrentCustomerName, CurrentCsmsName), namesDiffer := HudNamesDiffer(CurrentCustomerName, CurrentCsmsName)   ; 둘 다 비지 않았을 때만 참
    inColor := CurrentArsVerified ? red : namesSame ? green : ""                                  ; 0.2.2 인입 이름 부분
    csmsColor := namesDiffer ? yellow : namesSame ? (CurrentArsVerified ? red : green) : ""        ; 0.2.2 CSMS 이름
    ; 0.10.0 (사용자 2026-11-10 'HUD에 사업자 계약 건은 이름 색상 변경' -> '하늘색'): CSMS '생년월일/사업자번호' 칸이 10자리 사업자번호(HudBirthView)이고
    ;  CSMS 이름이 있으면 CSMS 이름을 하늘색 UiCol.HudNameBiz로 (위 같음·다름 색보다 먼저 - 회사 이름은 인입 이름(사람)과 늘 달라 노랑이 되던 것을 바꿈)
    ;  / 인입 이름 색(본인확인 빨강 등)은 그대로 / 생년월일·사업자번호 글은 HUD에 보이지 않음(0.10.0 계약종료일 자리) - 이 색이 사업자 계약 표시
    if (OneLineText(CurrentCsmsName) != "" && (bv := HudBirthView(CurrentBirthDate)) && bv.name == "사업자번호")
        csmsColor := UiCol.HudNameBiz
    r := { label: "인입", filled: HudAnyVal(CurrentCustomerName, CurrentPhoneNumber, CurrentArsType) }
    r.cells := [{ t: nameShown, copy: name, name: "인입 이름", color: inColor }                  ; '(확인)'을 뺀 이름만 / color: 0.3.0 그리기 (HudLayout이 칸 색으로 그림)
              , { t: phoneT, copy: OneLineText(CurrentPhoneNumber), name: "전화번호" }           ; 숫자만 (물결 메뉴 [F2]와 같은 값 - 보이는 하이픈 없이)
              , { t: typeT, copy: OneLineText(CurrentArsType), name: "인입유형" }]
    r.text := HudCellsJoin(r.cells)
    if (HudInPrev && r.filled) {   ; 0.6.0 H1: 앞 고객 인입 줄 (값이 있을 때만)
        r.label := "이전", r.labelColor := UiCol.HudPrevLabel, r.labelBold := true, r.valColor := UiCol.HudPrevValue, r.prev := true   ; (디자인 A: 노랑 이름표는 굵게 그대로)
        for c in r.cells
            c.color := UiCol.HudPrevValue
    }
    HudEmptyGray(r.cells)
    rows.Push(r)
    endT := OneLineText(CurrentContractEnd)   ; 0.10.0 CSMS 줄 맨 끝 계약종료일 (빈 값이면 칸 없음 - 예전 생년월일 칸 자리)
    if RegExMatch(endT, "^[-\s]+$")           ; 0.11.0 점검 hd-2: '-'·빈칸뿐인 값도 빈 값 -> 칸 없음 (날짜만 보이게 되어 회색 '-' 빈 칸 모양인데 누르면 '-'를 복사하던 어긋남)
        endT := ""
    showPhone := (kind == "실사용자" || HudPhoneShow(CurrentCsmsPhone, CurrentPhoneNumber))   ; (0.10.0 - 아래 번호 칸 머리 주석)
    r := { label: "CSMS", filled: HudAnyVal(CurrentCsmsName, CurrentCsmsKind) || (showPhone && HudAnyVal(CurrentCsmsPhone)) }   ; (0.10.0 점검 txt-10: 보이는 번호도 셈 - 이름·종류가 비고 번호만 보이면 회색으로 그려지던 것 / 숨긴 번호는 세지 않음)
    r.cells := [{ t: csmsT, copy: OneLineText(CurrentCsmsName), name: "CSMS 이름", color: csmsColor }]
    ; 0.10.0 (사용자 2026-11-10 '다르면 노랑으로 보임'): 계약자 결과라도 번호가 인입번호와 다르거나 인입번호가 비었으면 번호 칸을 보임 (HudPhoneShow)
    ;  - 까닭: CSMS 화면에서 누른 Shift+F1은 CSMS에 직접 넣은 번호(인입번호와 다를 수 있음)의 결과를 읽고 인입 줄은 그대로라 '계약자 = 인입번호'가 늘 맞지 않음
    ;    (점검 txt-4: 상담 탭 Shift+F1 - 연락처 카드 번호로 조회 - 은 인입 줄 번호도 그 카드 번호가 되어 이 비교로는 다름이 보이지 않음)
    ;  - 이름 노랑과 같이 '이전' 인입 줄(HudInPrev)과도 비교 (개발 결정 - 점검 txt-3: 0.9.0부터 CSMS 이름 노랑이 같은 규칙, 인입 줄에 '이전' 표시가 있음)
    ;  - 두 번호가 모두 있고 다르면 번호를 노랑 (실사용자 결과도 - 이름 다름과 같은 색, HudPhonesDiffer) / 같으면 지금처럼 계약자는 숨기고 실사용자는 기본색
    if (showPhone)
        r.cells.Push({ t: cPhoneT, copy: OneLineText(CurrentCsmsPhone), name: "계약자 전화번호", color: HudPhonesDiffer(CurrentCsmsPhone, CurrentPhoneNumber) ? yellow : "" })   ; 숫자만 (물결 메뉴 [F4]와 같은 값)
    r.cells.Push({ t: kindT, copy: kind, name: "CSMS 구분" })
    if (endT != "")
        r.cells.Push({ t: endT, copy: endT, name: "계약종료일" })   ; 0.10.0 보이는 날짜 그대로 복사 ('📋 계약종료일 복사') / 색 없음 = 줄 기본색 / 0.11.0: 앞 글자 '종료 ' 뺌 (사용자 2026-11-10)
    r.text := HudCellsJoin(r.cells)
    HudEmptyGray(r.cells)
    rows.Push(r)
    r := { label: "주소", text: addrT, filled: HudAnyVal(CurrentCsmsAddr), cells: [{ t: addrT, copy: OneLineText(CurrentCsmsAddr), name: "주소" }] }
    HudEmptyGray(r.cells)
    rows.Push(r)
    ; (0.11.0: 예전 줄 4 '선입력'은 뺌 - 마우스 옆 표시 KeyQTip, 위 머리 주석)
    return rows
}

; [빈 값 회색] 0.6.0 디자인 A (사용자 승인 2026-11-07 - 7.6.0 H3 '값이 하나라도 있으면 흰색' 규칙을 바꿈): 보이는 글이 '-'인 칸은 그 줄에 값이 있어도 회색 UiCol.HudEmpty
;  - 색이 이미 정해진 칸(앞 고객 '이전' 줄 회색)은 그대로 / 복사 값은 그대로 ("" - 누르면 '비어 있음')
HudEmptyGray(cells) {
    for c in cells
        if (c.t == "-" && (!c.HasOwnProp("color") || c.color == ""))
            c.color := UiCol.HudEmpty
}

; [HUD 칸 글 잇기] 칸 [{ t, … }]의 보이는 글을 ' | '로 이음 = 줄 글 text (순수 함수 - t4 10절)
;  - 0.6.0 전반 점검 B5 (사용자 2026-11-07 '추천대로'): 예전 HudPartsRow(색 조각 parts + text)를 뺌 - 0.3.0부터 그리기는 칸(cells) 색으로 하고 parts는 시험만 읽었음
;    (인입·CSMS 줄의 글·색을 조각과 칸에 두 번 적던 것을 칸 한 벌로 - 줄 글 text는 너비를 못 잴 때의 대비 길·HudText 시험이 씀)
HudCellsJoin(cells) {
    s := ""
    for c in cells
        s .= ((A_Index > 1) ? " | " : "") c.t
    return s
}

; [HUD 이름 다름] 0.0.1 - 두 이름이 모두 비지 않았고 다른지 (한 줄로 고른 뒤 빈칸을 모두 지우고 비교 - 개발 결정, 순수 함수) - CSMS 이름 노랑 (0.2.2 - 예전 주황)
HudNamesDiffer(a, b) {
    x := RegExReplace(OneLineText(a), "\s"), y := RegExReplace(OneLineText(b), "\s")
    return (x != "" && y != "" && x != y)
}

; [HUD 번호 다름] 0.10.0 (사용자 2026-11-10) - CSMS 휴대폰번호(csms)와 인입번호(inbound)가 모두 있고 숫자가 다른지 (숫자만 비교 - 순수 함수, t4) - CSMS 줄 번호 노랑
HudPhonesDiffer(csms, inbound) {
    x := RegExReplace(String(csms), "\D"), y := RegExReplace(String(inbound), "\D")
    return (x != "" && y != "" && x != y)
}

; [HUD 계약자 번호 보이기] 0.10.0 (사용자 2026-11-10) - CSMS 휴대폰번호가 있고 인입번호가 비었거나 다른지 (계약자 결과의 번호 칸 - 같으면 조회한 번호와 같다고 보고 지금처럼 숨김, 순수 함수 - t4)
HudPhoneShow(csms, inbound) {
    x := RegExReplace(String(csms), "\D"), y := RegExReplace(String(inbound), "\D")
    return (x != "" && x != y)
}

; [생년월일·사업자번호 보이기] 0.4.0 (사용자 2026-11-06 'CSMS 생년월일은 8자리인데 10자리일 때가 있고 그건 사업자번호 - 생년월일이든 사업자번호든 HUD에 같이 띄워 줘'
;  - 선택 자리 'CSMS 줄 맨 끝'·모양 '구분해서 보기' / 이어서 'HUD에 사업자는 빼자' - 10자리는 '사업자' 글자 없이 번호만)
;  - 값(CurrentBirthDate - F1 CSMS 결과·Shift+F1 CSMS 읽기의 '생년월일/사업자번호' 칸, CsmsBirth)의 숫자만 뽑아 자릿수로 판정 (개발 결정 - 하이픈·빈칸이 섞인 원문도)
;    · 8자리 -> '1985-01-01' (생년월일) / 10자리 -> '123-45-67890' (사업자번호 3-2-5) / 그 밖(빈 값·다른 자릿수·숫자 없음) -> 0 (조각 없음 - 예전처럼 안 보임)
;  - 반환 { t: 보이는 글, copy: 숫자만, name: '생년월일'·'사업자번호' } 또는 0 (순수 함수 - t4) / 색은 값 기본색, 줄바꿈은 칸 단위 (0.3.0)
;  - 0.10.0 (사용자 2026-11-10 'HUD에서만 빼기'): HUD CSMS 줄 맨 끝은 계약종료일로 바뀜 (HudRows) -> 이 함수를 쓰는 곳은 둘: 물결 메뉴 [F5] 이름표('사업자번호' - TildeMenuRows)
;    · HudRows CSMS 이름 사업자 하늘색 판정 (bv.name == '사업자번호' -> csmsColor = UiCol.HudNameBiz - 0.10.0 사용자 선택) - 8자리·10자리 판정을 바꾸면 두 곳이 함께 바뀜 (셋째 점검 g3-1)
HudBirthView(v) {
    d := RegExReplace(String(v), "\D")
    if (StrLen(d) == 8)
        return { t: SubStr(d, 1, 4) "-" SubStr(d, 5, 2) "-" SubStr(d, 7, 2), copy: d, name: "생년월일" }
    if (StrLen(d) == 10)
        return { t: SubStr(d, 1, 3) "-" SubStr(d, 4, 2) "-" SubStr(d, 6, 5), copy: d, name: "사업자번호" }
    return 0
}

; [HUD 이름 같음] 0.2.2 - 두 이름이 모두 비지 않았고 같은지 (HudNamesDiffer와 같은 비교 - 한 줄로 고른 뒤 빈칸을 모두 지움, 순수 함수) - 같음 색 (HudRows 표)
HudNamesSame(a, b) {
    x := RegExReplace(OneLineText(a), "\s"), y := RegExReplace(OneLineText(b), "\s")
    return (x != "" && y != "" && x = y)   ; (= : HudNamesDiffer의 != 와 같은 대소문자 무시 비교 - 정확히 그 반대)
}

; HUD 칸 값: 한 줄로 고른 값, 비었으면 '-'
HudVal(s) {
    s := OneLineText(s)
    return (s != "") ? s : "-"
}

; [HUD 줄 값 있음] 7.6.0 H3 - 넘긴 값 가운데 한 줄로 고른 뒤 빈 값이 아닌 것이 하나라도 있으면 true (빈칸·줄바꿈만이면 빈 값)
HudAnyVal(vals*) {
    for v in vals
        if (OneLineText(v) != "")
            return true
    return false
}

; [HUD 전화번호 모양] 7.6.0 H6 (사용자 2026-10-27) - HUD에서만 하이픈으로 끊어 보임 (순수 함수, 저장·붙이는 값은 숫자만 그대로)
;  - 01x 11자리 3-4-4 (010-1234-5678) / 01x 10자리 3-3-4 (011-123-4567)
;  - 02로 시작: 9자리 2-3-4 (02-123-4567) / 10자리 2-4-4 (02-1234-5678)
;  - 그 밖(다른 지역번호·1588 같은 대표번호·자리 수가 다름)과 숫자만이 아닌 값은 그대로 (앞뒤 빈칸만 지움)
HudPhone(p) {
    d := Trim(String(p))
    if !RegExMatch(d, "^\d+$")
        return d
    n := StrLen(d)
    if (SubStr(d, 1, 2) == "02") {
        if (n == 9)
            return SubStr(d, 1, 2) "-" SubStr(d, 3, 3) "-" SubStr(d, 6)
        if (n == 10)
            return SubStr(d, 1, 2) "-" SubStr(d, 3, 4) "-" SubStr(d, 7)
        return d
    }
    if RegExMatch(d, "^01\d") {
        if (n == 11)
            return SubStr(d, 1, 3) "-" SubStr(d, 4, 4) "-" SubStr(d, 8)
        if (n == 10)
            return SubStr(d, 1, 3) "-" SubStr(d, 4, 3) "-" SubStr(d, 7)
    }
    return d
}

; [한 줄 글] 줄바꿈·탭은 빈칸으로, 빈칸 여럿은 하나로, 앞뒤 빈칸 지움 (7.6.0 - HUD 칸·CSMS 이름·주소 저장)
OneLineText(s) => Trim(RegExReplace(RegExReplace(String(s), "[\r\n\t]+", " "), " {2,}", " "))

; [HUD 줄 배치] 7.6.0 (사용자 2026-10-27) - HudRows의 줄마다 라벨 칸(왼쪽 - 0.6.0 디자인 A: 작은 글자·보통 굵기 86A9C1·세로 가운데 / '이전'은 노랑 굵게 - 0.10.0까지 '선입력'도)·값 칸(오른쪽, 흰색 굵게, 왼쪽 맞춤)을 놓음
;  - 0.6.0 상태 줄: 맨 아래에 상태 줄 (HudStatusDraw - 반환 높이에 더함)
;  - 반환: HUD 전체 높이 (논리 px) / 글 칸은 줄 수만큼 처음 한 번 만들고(HudRowCtrls) 다음부터는 글·자리만 바꿈 / 줄이 줄면 남는 칸은 숨김
;  - 글 칸은 '&'를 그대로 보임 (SS_NOPREFIX 0x80) / 글 칸에 SS_NOTIFY가 없어 클릭은 HUD 창으로 감 (끌어 옮기기 그대로)
;  - 자리(논리 px - 화면 배율 100% 기준, Gui가 배율만큼 키움): HudDims (0.6.0 여백 줄임: 글자 14일 때 위아래 여백 6 · 라벨 칸 x10 너비 48 · 값 칸 x64 너비 542 · 줄 사이 4 / 아래 상태 줄)
;    · 7.7.2: 글자 크기 HudFontNow에 맞춰 같은 비율 / 0.3.0: 값 칸 너비만 설정 창 화면 탭 너비 배율(HudWidthPct)을 곱함
;  - 0.3.0 (사용자 2026-11-06 '줄였을 때 줄바꿈도 자동으로' · '이름이 아주 긴 외국인 - 필요하면 자동 줄바꿈' · '높이는 글자 크기에 맞춰 자동으로'):
;    · 모든 줄을 칸(HudRows cells - 이름·전화번호·인입유형/종류·주소) 단위 조각으로 값 칸 안에 흘려 놓음 (HudFlow - 넘치면 칸 단위로 다음 줄, 칸 하나가
;      값 칸보다 길면 그 칸 안에서 띄어쓰기·글자 단위로 나눔) -> 조각마다 글 칸 하나 (HudRowCtrls [5], 줄을 바꾸지 않는 칸 0x8C)
;    · 색: 칸의 color (HudRows 0.2.2 표 - 이름 칸) / 없으면 줄 기본색 (값 있음 흰색 / 줄 전체가 비면 회색 - H3) / 0.6.0 디자인 A: ' | '는 늘 UiCol.HudSep 보통 굵기, 이름표는 작은 글자·보통 굵기 86A9C1 (노랑 이름표는 굵게)
;      -> 0.0.1~0.2.2의 '색 글자 줄이 칸을 넘으면 그 줄만 한 칸 기본색으로'(HudNoFitLogText)는 뺌 (줄바꿈으로 - 색 그대로)
;    · 줄 높이 lineH = 글꼴로 잰 한 줄 높이 (HudTextH '-' - 글자 크기를 바꾸면 따라 바뀜) / 그 줄 높이 = 줄 수 x lineH / 라벨은 첫 줄 높이에 맞춤
;    · 줄 수가 바뀌어 2줄 이상이 된 때만 로그 'HUD  줄바꿈 (인입 줄 2줄)' (줄 이름·줄 수만 - 고객 값 없음, HudWrapLogText)
;      / 점검 layout-1: 너비를 못 재 한 칸으로 그릴 때도 상태가 바뀐 때만 'HUD  글 너비 못 잼 (인입 줄 - 한 칸에 기본색으로)'
;    · 글 너비를 못 재면(HudFlow ok 거짓) 예전처럼 값 칸 하나에 줄 전체를 낱말 단위 줄 바꿈해 기본색으로 (칸 누름은 '알 수 없음' - 칸이 하나인 줄은 그 칸)
;    · 짐작: 조각 너비는 GDI로 잰 값(HudTextW - DrawText DT_SINGLELINE, 배율 처리)이라 실제 그린 글과 1~2px 다를 수 있음 (업무 PC 자료 요청 - 너비 70% 사진)
;  - 0.1.0 (칸을 누르면 클립보드로): 줄마다 칸 자리를 HudCellMap에 기억 - 0.3.0부터 조각 자리 그대로 (HudCellRects - 줄이 바뀐 칸도 그 칸)
HudLayout() {
    global HudGui, HudRowCtrls, HudWidth, HudFontNow, HudWidthPct, HudCellMap
    static wrapLogged := Map()   ; 0.3.0: 줄 이름 -> 마지막으로 로그에 남긴 줄 수 (HudWrapLogText)
    cellMap := [], heights := []
    d := HudDims(HudFontNow, HudWidthPct)
    padX := d.padX, padY := d.padY, labW := d.labW, gap := d.gap, valX := d.valX, valW := d.valW
    rows := HudRows()
    while (HudRowCtrls.Length < rows.Length) {   ; 줄 글 칸을 줄 수만큼 처음 한 번 만듦 (자리는 아래에서 정함)
        ; 0.6.0 디자인 A: 이름표는 작은 글자(labPt)·보통 굵기·회청색 + 세로 가운데 (SS_CENTERIMAGE 0x200 - 한 줄 높이 lineH 안)
        HudGui.SetFont("s" d.labPt " norm c" UiCol.HudLabel, "Malgun Gothic")
        lab := HudGui.Add("Text", "x" padX " y" padY " w" labW " +0x280")
        HudGui.SetFont("s" HudFontNow " bold cWhite", "Malgun Gothic")
        val := HudGui.Add("Text", "x" valX " y" padY " w" valW " +0x80")
        HudRowCtrls.Push([lab, val, "White", UiCol.HudLabel, [], [], false, []])   ; [3] 값 칸 글색 (7.6.0 H3 - 흰색으로 만듦) / [4] 라벨 글색 (7.7.0)
                                                                                 ; [5] 조각 글 칸들 / [6] 그 글색들 (0.0.1 - 필요할 때 만듦, 0.3.0 모든 줄)
                                                                                 ; [7] 라벨 굵게인지 / [8] 조각마다 굵게인지 (0.6.0 디자인 A must_fix - 다시 쓰는 칸이 색과 굵기를 함께 기억)
    }
    y := padY
    for i, row in rows {
        lab := HudRowCtrls[i][1], val := HudRowCtrls[i][2], pcs := HudRowCtrls[i][5], pcols := HudRowCtrls[i][6], pbold := HudRowCtrls[i][8]
        lineH := HudTextH(val, "-", valW)
        ; 7.7.0 (사용자 2026-10-27): 줄마다 라벨 글색 (row.labelColor - 없으면 기본 이름표 색 / '이전' 줄은 노랑 - 0.10.0까지 '선입력' 줄도) - 색·굵기가 바뀔 때만 글꼴을 다시 정함
        ;  - 0.6.0 디자인 A: 기본 이름표 86A9C1 보통 굵기 / 노랑 이름표('이전' - row.labelBold, 0.10.0까지 '선입력'도)는 지금처럼 굵게, 같은 크기 (경고 뜻 - 사용자 선택)
        wantLab := row.HasOwnProp("labelColor") ? row.labelColor : UiCol.HudLabel
        wantLabBold := row.HasOwnProp("labelBold") && row.labelBold
        if (HudRowCtrls[i][4] != wantLab || HudRowCtrls[i][7] != wantLabBold) {
            lab.SetFont((wantLabBold ? "bold" : "norm") " c" wantLab)
            HudRowCtrls[i][4] := wantLab, HudRowCtrls[i][7] := wantLabBold
        }
        lab.Value := row.label
        ; 7.6.0 H3 (사용자 2026-10-27): 값이 하나도 없는 줄(모든 칸 '-')은 값 칸 글을 회색, 하나라도 있으면 흰색 (색만 - 굵기·크기는 그대로)
        ;  - 0.6.0 UI/UX H1: row.valColor가 있으면 그 색 (앞 고객 '이전' 줄) / 0.6.0 디자인 A: 회색 777777 -> UiCol.HudEmpty 7A8089 (빈 칸 '-'는 HudRows가 칸마다 회색)
        want := row.HasOwnProp("valColor") ? row.valColor : (!row.HasOwnProp("filled") || row.filled) ? "White" : UiCol.HudEmpty
        cells := row.HasOwnProp("cells") ? row.cells : []
        flow := HudFlow(HudRowUnits(row), valW, HudTextW.Bind(val))
        if ((logText := HudWrapLogText(row.label, flow.lines, wrapLogged, flow.ok)) != "")   ; (점검 layout-1: 너비 못 잼도 한 줄)
            Log(logText)
        if (flow.ok) {
            segs := flow.segs
            while (pcs.Length < segs.Length) {   ; 이 줄에 조각 칸이 모자라면 만듦 (처음 한 번 - 다음부터 다시 씀)
                HudGui.SetFont("s" HudFontNow " bold cWhite", "Malgun Gothic")
                pcs.Push(HudGui.Add("Text", "x" valX " y" y " w" valW " +0x8C Hidden"))
                pcols.Push("White"), pbold.Push(true)
            }
            for k, sg in segs {
                ; 0.6.0 디자인 A: 칸 사이 ' | '는 UiCol.HudSep 보통 굵기 / 칸 글은 칸 색(없으면 줄 기본색) 굵게 - 색·굵기 둘 다 기억해 바뀔 때만 SetFont (must_fix)
                isSep := (sg.HasOwnProp("sep") && sg.sep > 0)
                c := isSep ? UiCol.HudSep : (sg.color != "") ? sg.color : want
                b := !isSep
                if (pcols[k] != c || pbold[k] != b) {
                    pcs[k].SetFont((b ? "bold" : "norm") " c" c)
                    pcols[k] := c, pbold[k] := b
                }
                lineEnd := (k == segs.Length || segs[k + 1].line != sg.line)   ; 그 줄 마지막 조각은 값 칸 끝까지 (잰 너비 반올림으로 끝 글자가 잘리지 않게)
                pcs[k].Value := sg.t
                pcs[k].Move(valX + sg.x, y + (sg.line - 1) * lineH, lineEnd ? Max(1, valW - sg.x) : Max(1, sg.w), lineH)
                pcs[k].Visible := true
            }
            h := flow.lines * lineH
            val.Visible := false
        } else {
            h := Max(lineH, HudTextH(val, row.text, valW))
            if (HudRowCtrls[i][3] != want) {   ; [3] = 지금 값 칸 글색 (처음 만들 때 White)
                val.SetFont("c" want)
                HudRowCtrls[i][3] := want
            }
            val.Value := row.text
            val.Move(valX, y, valW, h)
            val.Visible := true
        }
        Loop pcs.Length - (flow.ok ? flow.segs.Length : 0)   ; 안 쓰는 조각 칸 숨김 (0 이하면 돌지 않음)
            pcs[pcs.Length - A_Index + 1].Visible := false
        lab.Move(padX, y, labW, lineH)
        lab.Visible := true
        cellMap.Push({ label: row.label, top: y, bottom: y + h, valX: valX, valW: valW, cells: cells
            , rects: HudCellRects(flow, valW, lineH, cells.Length, h)   ; 0.1.0 칸 자리 (0.3.0 조각 자리)
            , prev: row.HasOwnProp("prev") && row.prev })            ; 0.6.0 H1: 앞 고객 줄 (복사 툴팁에 '이전 고객')
        heights.Push(h)
        y += h + gap
    }
    HudCellMap := cellMap
    Loop HudRowCtrls.Length - rows.Length {   ; 남는 칸 숨김 (0 이하면 돌지 않음)
        c := HudRowCtrls[rows.Length + A_Index]
        c[1].Visible := false, c[2].Visible := false
        for pc in c[5]
            pc.Visible := false
    }
    ; 0.6.0 상태 줄 (사용자 선택 2026-11-07): 줄들 아래(= y - gap + padY)에 상태 줄을 놓고 그 높이를 더함 (HudStatusDraw - 상태 줄은 칸 자리 표에 없어 눌러도 복사 안 함)
    ;  - 0.6.0 점검 C4: 상태 줄 그리기 오류는 여기서 잡아 HUD 줄은 그대로 (상태 줄 높이 0 - 이 실행 동안 툴팁 길, HudStatusBroken)
    stTop := HudTotalH(HudFontNow, heights), stH := 0
    if !HudStat.broken {
        try stH := HudStatusDraw(stTop)
        catch Any as e
            HudStatusFallback(e)   ; (점검 F3: 그때 보이던 안내도 툴팁으로 대신)
    }
    return HudTotalH(HudFontNow, heights, stH)
}

; [HUD 크기] 0.3.0 - 글자 크기(font)·값 칸 너비 배율(pct %) -> 자리 { padX, padY, labW, gap, valX, valW, width, lineH, labPt, stPadT, stPadB, stGap } (논리 px - 순수 함수, t4)
;  - 전체 너비는 7.7.2 규칙 그대로 (글자 10일 때 440 - 글자 비율) / 값 칸 너비만 배율 (100% = 7.7.2 너비 - 글자를 바꿔도 배율 유지)
;  - 0.6.0 디자인 A + 여백 줄임 (사용자 선택 2026-11-07): 글자 14 기준 양옆 14 -> 10 · 위아래 8 -> 6 · 이름표 칸 62 -> 48 · 이름표~값 6 · 줄 사이 4 (모두 글자 비율)
;    · 이름표 글자 labPt = Min(글자, Max(9, Round(글자 x 0.8))) 보통 굵기 (글자 8이면 8 - 9보다 작게는 안 줄임, 값 글자보다 크지 않음)
;    · 이름표 칸은 '선입력'(굵게 - 가장 긴 이름표)이 안 잘리게 Max(글자 비율, 4 x labPt + 4) (개발 PC GDI 잼 2026-11-07: 맑은 고딕 굵게 '선입력' = 8pt 33·9pt 36·11pt 45·19pt 75px
;      -> 4 x labPt + 1~3 / 글자 8~13·15~17·22에서 비율보다 넓어짐 - 시험 t4가 글자 8~24 모두 잰 너비와 비교)
;    · 그 너비만큼 값 칸이 넓어짐 (전체 너비는 그대로)
;    · 0.11.0: '선입력' 줄은 HUD에서 빠졌지만(마우스 옆 표시) 이 규칙은 그대로 (개발 결정 - 인입·CSMS·주소 줄 자리·줄바꿈이 0.10.0과 같게 / t4는 '이전'·'CSMS'·'인입'·'주소'를 잼)
;  - 상태 줄 (0.6.0 사용자 선택 '툴팁 -> HUD 상태 줄'): 위 여백 stPadT 3 · 아래 stPadB 4 · 기호·[작업]·글 사이 stGap 6 (글자 14 기준 - 글자 비율, 아래 한도 2·3·4)
;  - lineH = 한 줄 높이 어림값 (18 x 글자/10 - 글꼴로 못 잴 때 HudTextH가 쓰는 값과 같음) / 높이는 글자 크기로만 (너비 배율은 높이를 바꾸지 않음)
HudDims(font, pct) {
    f := font / 14
    labPt := Min(font, Max(9, Round(font * 0.8)))
    padX := Round(10 * f), padY := Round(6 * f), labW := Max(Round(48 * f), 4 * labPt + 4), gap := Round(4 * f)
    valX := padX + labW + Round(6 * f)
    valW := Round((Round(440 * font / 10) - valX - padX) * pct / 100)
    return { padX: padX, padY: padY, labW: labW, gap: gap, valX: valX, valW: valW, width: valX + valW + padX, lineH: Round(18 * font / 10)
           , labPt: labPt, stPadT: Max(2, Round(3 * f)), stPadB: Max(3, Round(4 * f)), stGap: Max(4, Round(6 * f)) }
}

; [HUD 전체 높이] 0.3.0 - 글자 크기·줄마다 높이(줄 수 x 한 줄 높이)·상태 줄 높이 -> HUD 전체 높이 = 위아래 여백 + 줄 높이 합 + 줄 사이 + 상태 줄 (논리 px - 순수 함수, t4 / HudLayout 반환)
;  - 글자 크기가 바뀌면 여백·줄 사이·한 줄 높이가 함께 바뀜 (너비 배율은 높이에 안 들어감 - 줄바꿈으로 줄 수가 늘 때만 높아짐)
;  - 0.6.0 상태 줄: statusH = 맨 아래 상태 줄 높이 (위 선 1 + 위 여백 + 줄 수 x 상태 줄 한 줄 높이 + 아래 여백 - HudStatusH / 0 = 상태 줄 없음)
HudTotalH(font, heights, statusH := 0) {
    d := HudDims(font, 100)
    h := d.padY * 2 + statusH
    for i, rh in heights
        h += rh + ((i > 1) ? d.gap : 0)
    return h
}

; [상태 줄 높이] 0.6.0 - 글자 크기·상태 줄 줄 수(1~3 - 사용자 선택 C3)·한 줄 높이 -> 위 선 1 + 위 여백 + 줄 수 x 한 줄 높이 + 아래 여백 (논리 px - 순수 함수, t4)
HudStatusH(font, lines, lineH) {
    d := HudDims(font, 100)
    return 1 + d.stPadT + lines * lineH + d.stPadB
}

; ==========================================================
; [HUD 상태 줄] 0.6.0 (사용자 선택 2026-11-07 '툴팁 -> HUD 상태 줄' - 비교 그림 hud_status.html)
;  - HUD 맨 아래 한 줄: 위 1px 선(UiCol.StLine) + '기호 [작업] 글' (글자는 이름표와 같은 크기 labPt·보통 굵기·글 UiCol.StText, 위아래 여백 3·4 - 글자 14 기준 비율)
;    · 기호 색 (HudStatusSymColor): 📞 StCall · 🚀 StRun · ⚠️ StWarn (그 줄 [작업]도 같은 색 굵게) · ✅·📋 StOk · ❌ StEnd · ℹ️·그 밖 StInfo
;  - 무엇을 보이나 (HudStat.src):
;    · "tip" Tip(글, ms > 0) - ms 동안 / "bg" 바탕 안내 Tip(글, 0) - 작업 진행·콜대기·재확인 (TipBgShow) / "hud" HUD 칸 복사 등 짧은 안내 (HudTip)
;    · "rest" 짧은 안내가 끝났는데 바탕 안내가 없음 -> 마지막 결과(✅·⚠️·❌로 시작한 짧은 Tip - 진행 '🚀 … 중'은 아님)를 흐린 색 StDim + 오른쪽 그 시각 'HH:mm'
;    · "" 아직 결과가 없음 (빈 줄 - 높이는 그대로)
;  - Tip·TipBgShow·HideTip·TipHideNow·HudTip이 HUD가 보이면(HudStatusOn) 툴팁 대신 여기 / 안 보이면(F8 일시정지·F7 끔·HUD 없음) 예전처럼 툴팁
;  - 긴 글은 HUD 줄바꿈 규칙(HudSplitText - 띄어쓰기에서, 긴 낱말은 글자 단위)으로 2줄까지, 2줄을 넘을 때만 3줄까지 (사용자 선택 C3 - 넘으면 끝 '…')
;    · 0.6.0 점검 A4: 두 줄 안내(로그 끔·실사용판 멈춤 '이유`n할 일')는 둘째 줄을 할 일 머리부터 - 줄마다 따로 넘치면 '…' (HudStatusParts body2·HudFitEll)
;  - 0.6.0 점검 C4: 그리기가 한 번이라도 오류면 그 실행 동안은 툴팁 길 (HudStat.broken - HudStatusBroken, 그 안내는 바로 툴팁으로 대신 보임)
;  - 글만 바뀌면 상태 줄 칸만 다시 그림 (HudStatusShow - HUD 줄은 다시 재지 않음, 깜빡임·Critical 시간) / 줄 수(1~3)가 바뀌면 HUD 높이만 바꿈 (커지면 화면 안으로 - HudKeepOnScreen)
;  - 상태 줄은 칸 자리 표(HudCellMap)에 없어 눌러도 복사하지 않음 (끌어 옮기기·가장자리 너비는 HUD 그대로) / 클릭 통과·투명도는 HUD 창이라 함께
;  - 글은 툴팁과 같음 (툴팁 규칙 - 고객 정보 없음) / 로그에 남기지 않음 (그리기 오류만 로그 한 줄)
;  - 짐작: 기호(이모지)는 글 칸(GDI)이 글꼴 대체로 한 색 글리프로 그림 - 툴팁과 같은 방식 (업무 PC 사진으로 확인)
; ==========================================================
class HudStat {
    static ctl      := ""      ; 글 칸 { line, sym, head, body, body2, body3, time } (HudStatusDraw가 처음 한 번 만듦)
    static fonts    := Map()   ; 글 칸 Hwnd -> 지금 글꼴 '크기|굵게|색' (바뀔 때만 SetFont)
    static text     := ""      ; 지금 보이는 글 (받은 그대로 - HudStatusParts가 한 줄로)
    static src      := ""      ; "tip" · "bg" · "hud" · "rest" · "" (위 머리 주석)
    static last     := ""      ; 마지막 결과 글 (HudStatusRemember - 작업 결과만: Tip 넷째 인자 거짓은 기억 안 함, StopMacro 안내창 길·비상 중지 시작 안내도 기억)
    static lastTime := ""      ; 그 시각 'HH:mm'
    static y        := 0       ; 상태 줄 위 y (논리 px - HudLayout이 정함)
    static h        := 0       ; 상태 줄 높이 (논리 px)
    static broken   := false   ; 0.6.0 점검 C4: 그리기가 한 번 오류남 -> 이 실행 동안은 툴팁 길 (F12·다시 켜면 다시 해 봄)
}

; [상태 줄을 쓸 수 있음] HUD가 있고 숨지 않음 (F8 일시정지·F7 끔이면 HudHiddenByUser 참) + 그리기 오류가 없었음 / 읽다 오류(시험처럼 전역이 없음)면 false - 툴팁 길
HudStatusOn() {
    global HudGui, HudHiddenByUser
    try return (HudGui != "" && !HudHiddenByUser && !HudStat.broken)
    return false
}

; [상태 줄에 보이기] 글·출처 -> 상태 줄 칸만 다시 그림 (그리는 몇 ms 동안 Critical - UpdateHud와 같은 까닭, 부른 스레드 값으로 되돌림)
;  - 0.6.0 점검 C4: 그리다 오류면 이 실행 동안 상태 줄을 끄고(HudStatusBroken) 이 안내는 예전처럼 툴팁으로 대신 보임 (짧은·바탕 안내 = 1번 / HUD 안내 = 2번)
;    (안내가 화면에 전혀 안 나오는 일 막기 - 실사용판은 로그도 없음)
HudStatusShow(text, src) {
    HudStat.text := text, HudStat.src := src
    prevCrit := A_IsCritical
    Critical
    try {
        HudStatusDraw()
    } catch Any as e {
        HudStatusFallback(e)
    } finally {
        Critical(prevCrit)
    }
}

; [상태 줄 고장 - 툴팁으로 대신] 0.6.0 점검 C4·F3 - 고장 표시(HudStatusBroken) + 그때 상태 줄에 보이려던 글(HudStat.text)을 출처대로 툴팁으로 (짧은·바탕 안내 = 1번 / HUD 안내 = 2번 / 흐린 결과·빈 줄은 안 띄움)
;  - HudStatusShow(글만 다시 그림)·HudLayout(줄 전체 다시 그림) 두 곳의 catch 공통
HudStatusFallback(e) {
    HudStatusBroken(e)
    t := HudStat.text, src := HudStat.src
    if (t == "")
        return
    if (src == "tip" || src == "bg")
        ToolTip(t)
    else if (src == "hud")
        ToolTip(t, , , 2)
}

; [상태 줄 고장] 0.6.0 점검 C4 - 그리기 오류 한 번이면 이 실행 동안 상태 줄을 쓰지 않음 (HudStatusOn 거짓 -> 툴팁 길) + 상태 줄 칸 숨김 + 로그 한 줄 (오류 문구만)
;  - HUD 줄(HudLayout)은 상태 줄 높이 없이 그대로 그림 / 다음 UpdateHud에 HUD 높이가 상태 줄만큼 줄어듦
HudStatusBroken(e) {
    if HudStat.broken
        return
    HudStat.broken := true
    try Log("HUD  상태 줄 그리기 오류: " e.Message " -> 이번 실행은 툴팁으로")
    try {
        for k in ["line", "sym", "head", "body", "body2", "body3", "time"]
            HudStat.ctl.%k%.Visible := false
    }
}

; [쉬는 상태 줄] 마지막 결과(작업 결과만 - 사용자 선택 C7) 흐리게 + 시각 (없으면 빈 줄) - HideTip·HudTipHide·TipHideNow·TipBgEndRun·HUD가 다시 보일 때
HudStatusRest() => HudStatusShow(KeyText(HudStat.last, true), (HudStat.last != "") ? "rest" : "")   ; (0.10.0 재점검 rt-3: 마지막 결과는 바꾸기 전 글 - 보일 때 지금 키로, [저장]으로 키를 바꿔도 맞음)

; [HUD가 다시 보임] F7 켬·F8 다시 켜기 - 바탕 안내가 맞으면 그것, 아니면 마지막 결과 흐리게 (숨은 동안 툴팁으로 띄운 것은 지움)
HudStatusRefresh() {
    if !HudStatusOn()
        return
    if !TipBgShow() {
        ToolTip()
        HudStatusRest()
    }
}

; [마지막 결과 기억] Tip(글, ms > 0, , mem 참)·StopMacro(안내창·새로고침 길 - 점검 A1)·비상 중지 뒤 시작 안내(점검 F2)가 부름 - 결과 글이면 그 글과 지금 시각 (HUD가 안 보여도 - 다시 보이면 흐리게)
HudStatusRemember(text) {
    if HudStatusIsResult(text)
        HudStat.last := text, HudStat.lastTime := FormatTime(, "HH:mm")
}

; [결과 글인지] ✅ 완료 · ⚠️ 멈춤·할 일 · ❌ 취소로 시작하면 true (진행 🚀·콜대기 📞·알림 ℹ️·복사 📋는 아님 - 순수 함수, t4)
HudStatusIsResult(text) {
    s := HudStatusParts(text).sym
    return (s == "✅" || s == "⚠️" || s == "⚠" || s == "❌")
}

; [상태 줄 글 나누기] 글 -> { sym: 맨 앞 기호, head: 그 뒤 '[작업]', body: 첫 줄 나머지, body2: 둘째 줄부터(없으면 "") } (순수 함수, t4)
;  - 0.6.0 점검 A4: 줄바꿈이 든 두 줄 안내(로그 끔·실사용판 멈춤 '이유`n할 일')는 둘째 줄을 할 일 머리부터 (툴팁 두 줄과 같은 꼴 - HudStatusFlow가 줄마다 따로 '…')
;    · 셋째 줄부터는 둘째 줄 뒤에 ' · '로 이음 / 빈 줄은 뺌
HudStatusParts(text) {
    t := "", t2 := ""
    for ln in StrSplit(StrReplace(String(text), "`r", ""), "`n")
        if ((ln := OneLineText(ln)) != "") {
            if (t == "")
                t := ln
            else
                t2 .= ((t2 != "") ? " · " : "") ln
        }
    sym := "", head := ""
    for s in ["⚠️", "ℹ️", "✅", "⚠", "🚀", "📞", "❌", "ℹ", "📋"]
        if (SubStr(t, 1, StrLen(s)) == s) {
            sym := s, t := LTrim(SubStr(t, StrLen(s) + 1))
            break
        }
    if RegExMatch(t, "^\[[^\]\s][^\]]{0,15}\]", &m)
        head := m[0], t := LTrim(SubStr(t, StrLen(head) + 1))
    return { sym: sym, head: head, body: t, body2: t2 }
}

; [기호 색] (순수 함수 - t4)
HudStatusSymColor(sym) {
    switch sym {
        case "📞": return UiCol.StCall
        case "🚀": return UiCol.StRun
        case "⚠️", "⚠": return UiCol.StWarn
        case "✅", "📋": return UiCol.StOk
        case "❌": return UiCol.StEnd
    }
    return UiCol.StInfo
}

; [흐린 기호 색] 기호 색을 HUD 바탕과 7:3으로 섞음 ('마지막 결과 흐리게' - 비교 그림의 기호 흐림 70%, 순수 함수 - t4)
HudDimColor(c, bg := "") {
    bg := (bg != "") ? bg : UiCol.HudBg
    out := ""
    Loop 3 {
        a := Integer("0x" SubStr(c, A_Index * 2 - 1, 2)), b := Integer("0x" SubStr(bg, A_Index * 2 - 1, 2))
        out .= Format("{:02X}", Round(a * 0.7 + b * 0.3))
    }
    return out
}

; [상태 줄 배치] 기호·[작업] 너비, 글, 시각 너비, 쓸 너비 W, 사이 gap, 글 너비 재기 measure, 할 일 body2 -> { headX, bodyX, timeX, right, l1, l2, l3, lines, ok } (상태 줄 왼쪽에서 논리 px - 순수 함수, t4)
;  - 한 줄: 기호 · [작업] · 글 (시각은 오른쪽 끝 - 흐린 마지막 결과일 때만) / 글이 남은 자리보다 길면 HudSplitText로 나눠 다음 줄은 글 자리(bodyX)부터 줄 끝까지
;  - 0.6.0 사용자 선택 (2026-11-07 상태 줄 점검 뒤 C3 '필요할 때만 3줄'): 2줄을 넘을 때만 3줄까지 (그때 HUD가 한 줄 더 높아짐) - 3줄도 넘으면 끝 '…' (HudWrapN)
;  - 0.6.0 점검 A4: body2(두 줄 안내의 할 일 - HudStatusParts)가 있으면 할 일은 새 줄 머리부터 - 할 일이 먼저 살아남음:
;    · 할 일이 한 줄 넘음 -> 이유 1줄(넘치면 '…') + 할 일 2줄까지(넘치면 '…')
;    · 할 일이 한 줄 안 -> 이유 2줄까지(넘치면 '…') + 할 일 1줄
;  - 글 너비를 못 재면(0) 줄마다 통째 (글 칸이 남은 자리에서 자름 - ok 거짓)
HudStatusFlow(symW, headW, body, timeW, W, gap, measure, body2 := "") {
    x := (symW > 0) ? symW + gap : 0
    headX := x
    x += (headW > 0) ? headW + gap : 0
    bodyX := x
    right := W - ((timeW > 0) ? timeW + gap : 0)
    ok := !((body != "" && measure(body) <= 0) || (body2 != "" && measure(body2) <= 0))
    if (body2 != "") {
        b2 := HudWrapN(body2, W - bodyX, W - bodyX, 2, measure)
        if (b2.Length >= 2)
            ls := [HudFitEll(body, right - bodyX, measure), b2[1], b2[2]]
        else {
            ls := (body != "") ? HudWrapN(body, right - bodyX, W - bodyX, 2, measure) : [""]
            ls.Push(b2[1])
        }
    } else
        ls := (body != "") ? HudWrapN(body, right - bodyX, W - bodyX, 3, measure) : [""]
    return { headX: headX, bodyX: bodyX, timeX: W - timeW, right: right, l1: ls[1], l2: (ls.Length >= 2) ? ls[2] : "", l3: (ls.Length >= 3) ? ls[3] : "", lines: ls.Length, ok: ok }
}

; [n줄까지 나누기] 글 t를 첫 줄 너비 w1·다음 줄 너비 wN으로 n줄까지 (띄어쓰기에서 - HudSplitText, 넘치면 마지막 줄 끝 '…' - HudFitEll) -> 줄 배열 (순수 함수 - t4)
HudWrapN(t, w1, wN, n, measure) {
    out := [], rest := t
    while (rest != "" && out.Length < n) {
        w := out.Length ? wN : w1
        if (measure(rest) <= w || measure(rest) <= 0 || out.Length == n - 1) {
            out.Push(HudFitEll(rest, w, measure))
            break
        }
        piece := HudSplitText(rest, w, measure)[1]
        out.Push(piece)
        rest := LTrim(SubStr(rest, StrLen(piece) + 1))
    }
    return out.Length ? out : [""]
}
; [한 줄에 맞춰 자르기] 글 t가 너비 w보다 길면 들어가는 데까지 + '…' (HudSplitText - 띄어쓰기에서, 긴 낱말은 글자 단위) / 못 재면(0) 그대로 (순수 함수 - t4)
HudFitEll(t, w, measure) {
    if (t == "" || measure(t) <= w || measure(t) <= 0)
        return t
    return HudSplitText(t, Max(1, w - measure("…")), measure)[1] "…"
}

; [상태 줄 글꼴] 바뀔 때만 SetFont (크기·굵기·색 - HudStat.fonts에 기억)
HudStatFont(ctl, pt, bold, color) {
    key := pt "|" (bold ? 1 : 0) "|" color
    if (HudStat.fonts.Has(ctl.Hwnd) && HudStat.fonts[ctl.Hwnd] == key)
        return
    ctl.SetFont("s" pt (bold ? " bold" : " norm") " c" color, "Malgun Gothic")
    HudStat.fonts[ctl.Hwnd] := key
}

; [상태 줄 그리기] top: 상태 줄 위 y (HudLayout이 넘김 - 그때는 자리만 정하고 높이를 돌려줌, HUD 크기는 UpdateHud가)
;  - top이 빈 값이면 지금 자리(HudStat.y)에 다시 그리고, 줄 수가 바뀌어 높이가 달라지면 HUD 높이만 맞춤 (줄은 다시 재지 않음)
;  - 반환: 상태 줄 높이 (논리 px) / HUD가 없으면 0
HudStatusDraw(top := "") {
    global HudGui, HudFontNow, HudWidthPct, HudWidth, HudClickBar
    if (HudGui == "")
        return 0
    d := HudDims(HudFontNow, HudWidthPct)
    if !IsObject(HudStat.ctl) {   ; 처음 한 번 만듦 (줄을 바꾸지 않는 글 칸 0x8C / 시각은 세로 가운데 0x28C - 작은 글자)
        HudGui.SetFont("s" d.labPt " norm c" UiCol.StText, "Malgun Gothic")
        ctl := { line: HudGui.Add("Text", "x0 y0 w1 h1 Background" UiCol.StLine) }
        for k in ["sym", "head", "body", "body2", "body3"]   ; (body3: 0.6.0 C3 셋째 줄)
            ctl.%k% := HudGui.Add("Text", "x0 y0 w1 h1 +0x8C Hidden")
        ctl.time := HudGui.Add("Text", "x0 y0 w1 h1 +0x28C Hidden")
        HudStat.ctl := ctl, HudStat.fonts := Map()
    }
    c := HudStat.ctl
    p := HudStatusParts(HudStat.text)
    faded := (HudStat.src == "rest")
    warn := (!faded && (p.sym == "⚠️" || p.sym == "⚠"))
    symC := HudStatusSymColor(p.sym)
    HudStatFont(c.sym, d.labPt, warn, faded ? HudDimColor(symC) : symC)
    HudStatFont(c.head, d.labPt, warn, faded ? UiCol.StDim : warn ? UiCol.StWarn : UiCol.StText)
    for k in ["body", "body2", "body3"]
        HudStatFont(c.%k%, d.labPt, false, faded ? UiCol.StDim : UiCol.StText)
    HudStatFont(c.time, Max(8, d.labPt - 1), false, UiCol.StDim)
    timeT := (faded && HudStat.lastTime != "") ? HudStat.lastTime : ""
    c.sym.Value := p.sym, c.head.Value := p.head, c.time.Value := timeT
    symW := (p.sym != "") ? HudTextW(c.sym, p.sym) : 0
    headW := (p.head != "") ? HudTextW(c.head, p.head) : 0
    timeW := (timeT != "") ? HudTextW(c.time, timeT) : 0
    W := HudWidth - d.padX * 2
    fl := HudStatusFlow(symW, headW, p.body, timeW, W, d.stGap, HudTextW.Bind(c.body), p.body2)
    lineH := HudTextH(c.body, "-", W)
    newH := HudStatusH(HudFontNow, fl.lines, lineH)
    y0 := (top != "") ? top : HudStat.y
    yT := y0 + 1 + d.stPadT, x0 := d.padX
    c.line.Move(0, y0, HudWidth, 1)
    c.sym.Move(x0, yT, Max(1, symW), lineH), c.sym.Visible := (symW > 0)
    c.head.Move(x0 + fl.headX, yT, Max(1, headW), lineH), c.head.Visible := (headW > 0)
    c.body.Value := fl.l1
    c.body.Move(x0 + fl.bodyX, yT, Max(1, fl.right - fl.bodyX), lineH), c.body.Visible := (fl.l1 != "")   ; (0.6.0 점검 A5: 2줄이어도 시각 칸 앞까지 - 글 칸 바탕이 시각을 덮지 않게)
    c.body2.Value := fl.l2
    c.body2.Move(x0 + fl.bodyX, yT + lineH, Max(1, W - fl.bodyX), lineH), c.body2.Visible := (fl.l2 != "")
    c.body3.Value := fl.l3
    c.body3.Move(x0 + fl.bodyX, yT + 2 * lineH, Max(1, W - fl.bodyX), lineH), c.body3.Visible := (fl.l3 != "")
    c.time.Move(x0 + fl.timeX, yT, Max(1, timeW), lineH), c.time.Visible := (timeW > 0)
    if (top != "") {
        HudStat.y := top, HudStat.h := newH
        return newH
    }
    if (newH != HudStat.h) {   ; 줄 수(1~3)가 바뀜 -> HUD 높이만 (줄은 다시 재지 않음 / 커질 때만 화면 안 확인 - 끝이 모니터 밖일 때만 옮기고 자리 저장)
        oldH := HudStat.h, HudStat.h := newH
        total := HudStat.y + newH
        ow := 0, oh := 0
        try WinGetPos(, , &ow, &oh, HudGui.Hwnd)
        HudSetClientSize(HudWidth, total)
        try HudClickBar.Move(0, 0, 3, total)
        if (newH > oldH)
            HudKeepOnScreen(ow, oh)
    }
    return newH
}

; [HUD 줄 -> 칸 조각] 0.3.0 - HudRows의 줄 하나 -> HudFlow 칸 [{ t, color, cell }] (순수 함수 - t4)
;  - 칸(cells)이 있으면 칸마다 (보이는 글 t·색 = 칸의 color - HudRows 0.2.2 표, 없으면 "") / 칸이 없는 줄은 줄 글 하나 (cell 0 - 누르면 아무것도 안 함 / 0.10.0까지 '선입력' 줄 - 지금 HUD 줄은 모두 칸이 있음, 대비로 둠)
HudRowUnits(row) {
    units := []
    if (row.HasOwnProp("cells") && row.cells.Length) {
        for i, c in row.cells
            units.Push({ t: c.t, color: c.HasOwnProp("color") ? c.color : "", cell: i })
    } else
        units.Push({ t: row.text, color: "", cell: 0 })
    return units
}

; [HUD 값 칸 흘려 놓기] 0.3.0 (사용자 2026-11-06 '줄였을 때 줄바꿈도 자동으로' · '이름이 아주 긴 외국인 - 필요하면 자동 줄바꿈') - 순수 함수 (t4 - 글 너비는 measure)
;  - units: 칸 [{ t, color, cell }] / valW: 값 칸 너비 / measure(text) -> 한 줄 너비 (논리 px, 못 재면 0)
;  - 반환 { segs: [{ t, color, cell, x, line, w[, sep] }], lines, ok } - x는 값 칸 왼쪽에서, line은 1부터 / ok 거짓 = 너비를 못 잼 (HudLayout이 예전 한 칸으로)
;  - 규칙 (개발 결정):
;    · 칸 사이 ' | '는 앞 칸 뒤에 붙는 기본색 조각 (sep = 앞 칸 번호) - 다음 칸이 이 줄에 안 들어가면 '|'는 이 줄 끝에 남고 다음 칸은 다음 줄 맨 앞부터
;      (줄 앞에 '|'가 오지 않음 - 줄 끝 '|'가 '다음 줄에 이어짐' 표시)
;    · 칸(마지막 칸이 아니면 뒤 ' |'까지)이 이 줄 남은 자리에 안 들어가면 다음 줄로 (칸 단위 - 이름·번호가 중간에 끊기지 않게)
;    · 칸 글 하나가 값 칸 너비보다 길면(긴 주소·긴 외국인 이름) 다음 줄 맨 앞부터 그 칸 안에서 나눔 (HudSplitText - 띄어쓰기에서, 한 낱말이 길면 글자 단위)
;      / 나뉜 조각도 칸 번호·색 그대로 (칸 누르면 칸 전체 복사)
;    · 0.3.0 점검 layout-2 (개발 결정): 칸 글이 값 칸 너비 안이면 쪼개지 않고 줄 맨 앞에 통째로 (뒤 ' |'만 넘치면 그 '|'는 값 칸 끝에서 잘려 안 보일 수 있음 - 드묾,
;      다음 칸은 다음 줄) / 나눌 때도 조각마다 값 칸 너비 전체를 씀
HudFlow(units, valW, measure) {
    segs := [], line := 1, x := 0, ok := true
    sepW := measure(" | "), barW := measure(" |")
    if (sepW <= 0 || barW <= 0)
        ok := false
    for i, u in units {
        last := (i == units.Length)
        wT := measure(u.t)
        if (wT <= 0)
            ok := false
        need := wT + (last ? 0 : barW)
        if (x > 0 && x + need > valW)          ; 이 줄 남은 자리에 안 들어감 -> 다음 줄
            line++, x := 0
        if (!ok || wT <= valW) {               ; 점검 layout-2: 칸 글이 값 칸 안이면 통째로 (뒤 ' |'까지 안 들어가 위에서 다음 줄로 왔어도)
            segs.Push({ t: u.t, color: u.color, cell: u.cell, x: x, line: line, w: wT })
            x += wT
        } else {                               ; 칸 글 하나가 값 칸보다 김 -> 칸 안에서 나눔 (줄 맨 앞부터 - 위에서 이미 다음 줄)
            if (x > 0)
                line++, x := 0
            for k, piece in HudSplitText(u.t, valW, measure) {
                if (k > 1)
                    line++
                pw := measure(piece)
                segs.Push({ t: piece, color: u.color, cell: u.cell, x: 0, line: line, w: pw })
                x := pw
            }
        }
        if (!last) {
            segs.Push({ t: " | ", color: "", cell: 0, x: x, line: line, w: sepW, sep: u.cell })
            x += sepW
        }
    }
    return { segs: segs, lines: line, ok: ok }
}

; [긴 칸 나누기] 0.3.0 - 글 t를 한 줄 너비 W 안의 조각들로 (순수 함수 - t4)
;  - 띄어쓰기에서 나눔 (나눈 자리의 빈칸은 버림) / 한 낱말이 W보다 길면 글자 단위 (한글 이름·띄어쓰기 없는 긴 이름 - 개발 결정: 한글은 낱말 단위가 어려워 글자 단위)
;  - '(확인)'은 나누지 않는 한 덩어리 (이름 끝에 붙은 채로 - 안 들어가면 '(확인)'만 다음 줄로) / 글자 하나도 안 들어가면 그 글자만 한 조각
HudSplitText(t, W, measure) {
    out := [], cur := ""
    for wd in StrSplit(t, " ") {
        if (wd == "")
            continue
        cand := (cur == "") ? wd : cur " " wd
        if (measure(cand) <= W) {
            cur := cand
            continue
        }
        if (cur != "")
            out.Push(cur), cur := ""
        if (measure(wd) <= W) {
            cur := wd
            continue
        }
        pos := 1                               ; 한 낱말이 W보다 김 -> 글자 단위 ('(확인)'은 한 덩어리)
        while (pos <= StrLen(wd)) {
            a := (SubStr(wd, pos, 4) == "(확인)") ? "(확인)" : SubStr(wd, pos, 1)
            pos += StrLen(a)
            if (cur != "" && measure(cur a) > W)
                out.Push(cur), cur := a
            else
                cur .= a
        }
    }
    if (cur != "")
        out.Push(cur)
    return out.Length ? out : [t]
}

; [HUD 줄 칸 자리] 0.3.0 - 흘려 놓은 조각(flow - HudFlow)에서 칸마다 누를 자리 [{ x1, y1, x2, y2, c }] (값 칸 왼쪽·줄 위에서 논리 px - 순수 함수, t4)
;  - 칸 조각 = 그 칸 (줄이 바뀐 조각도) / ' | ' 조각: 같은 줄에 다음 칸이 있으면 가운데에서 나눠 앞·뒤 칸, 줄 끝이면 값 칸 끝까지 앞 칸
;    (0.1.0 '막대 근처를 누르면 가까운 칸'과 같은 뜻) / 칸 조각이 그 줄 마지막이면(마지막 조각·나뉜 긴 칸의 앞 줄 - 점검 gap-2) 값 칸 끝까지 그 칸
;  - 칸이 하나인 줄(주소)은 값 칸 전체(높이 h)가 그 칸 / 너비를 못 잼(ok 거짓)이면 빈 표 (그 줄 칸은 모두 '알 수 없음' - HudCellHit)
HudCellRects(flow, valW, lineH, cellsN, h) {
    if (cellsN == 1)
        return [{ x1: 0, y1: 0, x2: valW, y2: h, c: 1 }]
    rects := []
    if (!flow.ok || cellsN == 0)
        return rects
    segs := flow.segs
    for k, sg in segs {
        y1 := (sg.line - 1) * lineH, y2 := sg.line * lineH
        nx := (k < segs.Length) ? segs[k + 1] : 0
        if (sg.cell > 0) {
            rects.Push({ x1: sg.x, y1: y1, x2: (nx && nx.line == sg.line) ? sg.x + sg.w : valW, y2: y2, c: sg.cell })
        } else if (sg.HasOwnProp("sep") && sg.sep > 0) {
            if (nx && nx.line == sg.line && nx.cell > 0) {
                mid := sg.x + sg.w // 2
                rects.Push({ x1: sg.x, y1: y1, x2: mid, y2: y2, c: sg.sep })
                rects.Push({ x1: mid, y1: y1, x2: sg.x + sg.w, y2: y2, c: nx.cell })
            } else
                rects.Push({ x1: sg.x, y1: y1, x2: valW, y2: y2, c: sg.sep })
        }
    }
    return rects
}

; [HUD 줄바꿈 로그 글] 0.3.0 - 남길 로그 글 또는 "" (순수 함수 - t4 / mem: 줄 이름 -> 마지막으로 남긴 상태(줄 수 또는 '못 잼'), 이 함수가 고침)
;  - 너비를 잼(ok)·1줄 -> 기억을 지우고 "" / 지난번과 같은 상태 -> "" / 2줄 이상으로 바뀜 -> 'HUD  줄바꿈 (인입 줄 2줄)'
;  - 점검 layout-1: 너비를 못 잼(ok 거짓)으로 바뀜 -> 'HUD  글 너비 못 잼 (인입 줄 - 한 칸에 기본색으로)' (줄 이름·숫자만 - 고객 값 없음)
HudWrapLogText(label, lines, mem, ok := true) {
    if (ok && lines <= 1) {
        if mem.Has(label)
            mem.Delete(label)
        return ""
    }
    st := ok ? lines : "못 잼"
    if (mem.Has(label) && mem[label] == st)
        return ""
    mem[label] := st
    return ok ? "HUD  줄바꿈 (" label " 줄 " lines "줄)" : "HUD  글 너비 못 잼 (" label " 줄 - 한 칸에 기본색으로)"
}

; [HUD 글 높이] 글 칸(ctrl)의 글꼴로 text를 너비 w(논리 px)에서 줄 바꿈 했을 때의 높이 (논리 px)
;  - 계산만 (DrawText DT_CALCRECT - 화면에 그리지 않음) / 글 칸(Text, SS_LEFT·SS_NOPREFIX)이 그릴 때와 같은 규칙: 낱말 단위 줄 바꿈 + 탭 펼침 + '&' 그대로
;  - DrawText는 실제 픽셀이라 화면 배율(A_ScreenDPI / 96)로 바꿔 넘기고 받음 (Gui 자리·크기는 배율 전 논리 px)
;  - 계산을 못 하면 18 x 글자 크기 비율 (한 줄 - 주소가 길면 아래가 잘려 보일 수 있음)
;    · pt: 어림에 쓸 글자 크기 (0 = HUD 글자 HudFontNow - HUD 칸 / 0.11.0 점검 g-1: 선입력 표시는 제 글자 12를 넘김 - KeyQTipSize)
HudTextH(ctrl, text, w, pt := 0) {
    global HudFontNow
    scale := A_ScreenDPI / 96
    h := 0
    hdc := DllCall("GetDC", "Ptr", ctrl.Hwnd, "Ptr")
    if (hdc) {
        hFont := DllCall("SendMessage", "Ptr", ctrl.Hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")   ; WM_GETFONT (글 칸 글꼴)
        old := hFont ? DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr") : 0
        rc := Buffer(16, 0)
        NumPut("Int", Round(w * scale), rc, 8)   ; RECT 오른쪽 = 너비 (왼쪽·위 0)
        if DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0xC50)   ; DT_CALCRECT 0x400 | DT_NOPREFIX 0x800 | DT_WORDBREAK 0x10 | DT_EXPANDTABS 0x40
            h := NumGet(rc, 12, "Int")            ; RECT 아래 = 높이
        if (old)
            DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr")
        DllCall("ReleaseDC", "Ptr", ctrl.Hwnd, "Ptr", hdc)
    }
    return (h > 0) ? Ceil(h / scale) : Round(18 * (pt ? pt : HudFontNow) / 10)
}

; [HUD 글 너비] 0.0.1 - 글 칸(ctrl)의 글꼴로 text를 줄 바꿈 없이 한 줄로 그렸을 때의 너비 (논리 px) - HudLayout 색 조각 칸
;  - HudTextH와 같은 방법 (DrawText DT_CALCRECT - 화면에 그리지 않음 / 배율 A_ScreenDPI / 96로 바꿈) + DT_SINGLELINE (끝 빈칸도 너비에 듦 - 개발 PC 잼 2026-11-02)
;  - 못 재면 0 (0.3.0 HudFlow ok 거짓 -> HudLayout이 줄 전체를 값 칸 하나에 기본색으로)
HudTextW(ctrl, text) {
    scale := A_ScreenDPI / 96
    w := 0
    hdc := DllCall("GetDC", "Ptr", ctrl.Hwnd, "Ptr")
    if (hdc) {
        hFont := DllCall("SendMessage", "Ptr", ctrl.Hwnd, "UInt", 0x31, "Ptr", 0, "Ptr", 0, "Ptr")   ; WM_GETFONT (글 칸 글꼴)
        old := hFont ? DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr") : 0
        rc := Buffer(16, 0)
        if DllCall("DrawText", "Ptr", hdc, "Str", text, "Int", -1, "Ptr", rc, "UInt", 0xC20)   ; DT_CALCRECT 0x400 | DT_NOPREFIX 0x800 | DT_SINGLELINE 0x20
            w := NumGet(rc, 8, "Int")             ; RECT 오른쪽 = 너비
        if (old)
            DllCall("SelectObject", "Ptr", hdc, "Ptr", old, "Ptr")
        DllCall("ReleaseDC", "Ptr", ctrl.Hwnd, "Ptr", hdc)
    }
    return (w > 0) ? Ceil(w / scale) : 0
}

; [HUD 표시 / 숨김] F8 일시정지와 함께 바뀜 (기존 F7 HUD 토글을 F8에 합침 - 2026-10-21 사용자 요청)
;  - 일시정지 = HUD 숨김 / 가동 = HUD 표시 -> HUD가 보이는지로 자동화 상태를 알 수 있음
;  - 숨길 때 현재 위치 저장 / 다시 보일 때 최신 상담 정보로 갱신 (안내 문구는 F8이 표시)
;  - 0.6.0 F7 (사용자 2026-11-07 'HUD 끄기·켜기는 F7로'): F8과 F7을 나눔 - F8은 HudPaused만, F7은 HudOff만 바꾸고 보임은 HudVisibleApply 한 곳에서
;    (F8 다시 켜기가 F7로 끈 HUD를 보이게 하지 않음 / 끈 HUD는 누르기·끌기도 안 됨 - HudHiddenByUser)
SetHudVisible(show) {
    global HudPaused
    HudPaused := !show
    HudVisibleApply()
}

; [HUD 보임 맞추기] 0.6.0 - 보임 = F8 일시정지 아님(HudPaused 거짓) + F7로 끄지 않음(HudOff 거짓)
;  - HudHiddenByUser = 지금 숨음 (누름·끌기·가장자리·상태 줄 판정 - 0.3.0 점검 edge-1의 'F8 숨김 표시'에 F7 끔을 더함)
;  - 보일 때: 투명도·클릭 통과·줄 다시 그림 + 상태 줄을 바탕 안내 또는 마지막 결과로 (숨은 동안 띄운 툴팁은 지움 - HudStatusRefresh)
;  - 숨길 때: 보이던 HUD면 자리 저장 (이미 숨었으면 그대로)
;  - 0.11.0 (사용자 2026-11-10 'HUD 숨김 적용 시 그 툴팁도 같이 숨겨줘야 돼'): 마우스 옆 선입력 표시도 HUD와 함께 숨김·보임 (KeyQTipUpdate - 같은 조건 HudPaused·HudOff,
;    숨은 동안은 따라다니기 타이머도 쉼 / 다시 보이고 남은 키가 있으면 다시 보임)
HudVisibleApply() {
    global HudGui, HudAlpha, HudHiddenByUser, HudPaused, HudOff
    want := (!HudPaused && !HudOff)
    if (HudGui == "") {
        if (want)
            CreateHudGui()
        try KeyQTipUpdate()   ; 0.11.0 (위)
        return
    }
    if (want) {
        HudHiddenByUser := false   ; 0.3.0 점검 edge-1
        HudGui.Show("NoActivate")
        WinSetTransparent(HudAlpha, HudGui)   ; 기본 225 (7.6.0 H1) / 설정 창 화면 탭 값 (0.6.0)
        HudApplyClickThrough()                ; 0.1.0 저장된 클릭 통과 (숨긴 동안 설정 창에서 바꿨어도 맞춤)
        UpdateHud()
        HudStatusRefresh()                    ; 0.6.0 상태 줄
    } else {
        if !HudHiddenByUser
            SaveHudPosition()
        HudHiddenByUser := true    ; 0.3.0 점검 edge-1
        HudGui.Hide()
    }
    try KeyQTipUpdate()   ; 0.11.0 선입력 표시도 HUD와 함께 (위 머리 주석)
}

; [F7 HUD 끄기·켜기] 0.6.0 (사용자 2026-11-07 'HUD 끄고 켜는 것은 F7로') - 자동화는 그대로 돌고 HUD만 숨김·보임
;  - 받는 때: 평소만 (조건 HudKeyIdle - 0.10.0 전 #HotIf HudF7Idle / 작업 중·선입력으로 담는 때는 *F7이 지금처럼 담음 / 팝업이 열리면 팝업 7번 / 누른 채 자동 반복은 KeyHeldQIdle이 버림)
;    · 예전 평소 F7은 크롬으로 가 캐럿 브라우징 확인창을 띄웠음 -> 이제 HK가 받음 / F8 일시정지 중에는 단축키가 꺼져 예전처럼 크롬으로 감
;  - 끈 상태는 HK_config.ini [HUD] Off=1 (켜면 지움 - F12·다시 켜도 그대로) / 로그 'HUD  F7 끔·켬' / 안내 'ℹ️ HUD 꺼짐 (F7: 켜기)'·'ℹ️ HUD 켜짐 (F7: 끄기)'
;  - 누른 채 자동 반복: 받은 누름을 뗄 때까지 'q'로 기억 (KeyQueueHeld - 자동 반복은 KeyHeldQIdle 묶음이 버리고, 뗌은 KeyHeldQ 뗌 묶음이 지움)
;  - 0.10.0 (단축키 표): 이름 HudF7Idle -> HudKeyIdle (HUD 키를 바꿀 수 있어서) - Hotkey() 조건 함수 (hk = 단축키 이름, "" 이면 지금 표의 HUD 키 - 기본 F7 = 0.9.0)
HudKeyIdle(hk := "") => (!KeyQueueCapturing() && !PopupManager.IsOpen && !KeyHeldQ((hk != "") ? hk : KeyTbl.bind["HUD"]))

;  - 0.6.0 점검 A6: '같은 키 짧게 두 번' 막기(KeyQueueDup - [옵션] 같은키간격, F1~F11·F8과 같은 규칙)도 따름 - 둘째 F7은 버림 (HUD가 깜빡 꺼졌다 켜지지 않게)
;  - 0.10.0 (단축키 표): key = 누른 HUD 키 글자 ("" 이면 지금 표 - 기본 F7) / 기억·두 번 막기는 바탕 키 / 로그 이름은 KeyLabel (기본 'F7' = 0.9.0)
HudUserToggle(key := "") {
    global HudOff, HudIniFile
    if (key == "")
        key := KeyTbl.bind["HUD"]
    b := KeyBase(key)
    if KeyQueueDup(b) {   ; (단축키 스레드 맨 앞 - 누른 때 KeyPressTick)
        Log("KEY  같은 키 짧게 두 번 - 둘째 " KeyLabel(key) " 버림")
        KeyQueueHeld(b, "q", key)
        return
    }
    KeyQueueHeld(b, "q", key)
    HudOff := !HudOff
    try {
        if (HudOff)
            IniWrite(1, HudIniFile, "HUD", "Off")
        else if FileExist(HudIniFile)   ; (0.6.0 점검 v60-x1: 없는 파일에 IniDelete = 0바이트 파일)
            IniDelete(HudIniFile, "HUD", "Off")
    } catch {
        NoteWriteFail("HUD 끄기")
    }
    HudVisibleApply()
    try Log("HUD  " KeyLabel(key) " " (HudOff ? "끔" : "켬"))
    Tip(HudOff ? "ℹ️ HUD 꺼짐 (F7: 켜기)" : "ℹ️ HUD 켜짐 (F7: 끄기)", 1500)
}

; [화면에 드는 가장 큰 너비 배율] 0.3.0 점검 settings-2 - HUD가 있는 모니터 작업 영역 너비(논리 px로 바꿈 - 테두리 몫 4 뺌) -> HudMaxPct / HUD가 없거나 못 읽으면 0 (한도 없음)
HudScreenMaxPct(font) {
    global HudGui
    if (HudGui == "")
        return 0
    try {
        WinGetPos(&hx, &hy, , , HudGui.Hwnd)
        mon := HudMonitorWorkArea(hx + 20, hy + 10)
        return HudMaxPct(font, (mon[3] - mon[1]) / (A_ScreenDPI / 96) - 4)
    }
    return 0
}

; [드는 가장 큰 너비 배율] 0.3.0 점검 settings-2 - 글자 크기·쓸 수 있는 너비(논리 px) -> HUD 전체 너비(HudDims)가 그 안에 드는 가장 큰 5 단위 배율 (70~200 - 70도 안 들면 70, 순수 함수 - t4)
HudMaxPct(font, availW) {
    pct := 200
    while (pct > 70 && HudDims(font, pct).width > availW)
        pct -= 5
    return pct
}

; [HUD 크기 바꾸기] 0.3.0 - 글자 크기·너비 배율을 지금 HUD에 (설정 창·[기본값]) - 같으면 아무것도 안 함
;  - 글 칸 글꼴을 모두 새 크기로 (라벨·값·조각 칸 - 색은 칸마다 기억한 색 그대로, 앞으로 만들 칸도 새 크기) -> 다시 그림(UpdateHud - 왼쪽 위 그대로)
;    -> 모니터 작업 영역을 넘으면 안으로 (HudKeepOnScreen) / 로그 'HUD  크기 바꿈: 글자 n · 너비 n%' (숫자만)
;  - F8로 숨긴 HUD에도 값·글꼴은 바꿈 (다시 보일 때 UpdateHud) / HUD가 없으면 값만
HudApplySize(font, pct, quiet := false) {   ; quiet: 0.3.0 가장자리 끌기 - 로그 없이 (놓을 때 한 줄)
    global HudGui, HudRowCtrls, HudFontNow, HudWidthPct, HudWidth, HudHiddenByUser
    if (font == HudFontNow && pct == HudWidthPct)
        return
    fontChanged := (font != HudFontNow)   ; 점검 edge-4: 글자 크기가 그대로면(너비만) 글꼴 바꾸기를 건너뜀 (끄는 걸음 시간 줄이기)
    HudFontNow := font, HudWidthPct := pct
    HudWidth := HudDims(font, pct).width
    if (!quiet)
        try Log("HUD  크기 바꿈: 글자 " font " · 너비 " pct "%")
    if (HudGui == "")
        return
    oldW := 0, oldH := 0
    try {                                                       ; 0.3.0 점검 settings-4: 커진 쪽만 옮기려고 바꾸기 전 크기 (실제 px)
        WinGetPos(, , &ow, &oh, HudGui.Hwnd)                   ; (못 읽으면 출력 변수가 비므로 따로 받아 옮김)
        oldW := ow, oldH := oh
    }
    ; 점검 gap-5 (짐작): 설정 창 길에서만 WM_SETREDRAW 0 - 다 바꾼 뒤 한 번에 그림
    ;  - 점검 edge-1: 가장자리 끌기(quiet)에서는 쓰지 않음 (WM_SETREDRAW 0이 HUD의 보임 표시(WS_VISIBLE)를 지움 - 개발 PC 스크래치 실측 / 끄는 걸음마다 켜고 끄지 않게)
    noRedraw := !quiet
    if (noRedraw)
        try SendMessage(0x000B, 0, 0, , HudGui.Hwnd)
    if (fontChanged) {
        prevCrit := A_IsCritical
        Critical
        try {
            labPt := HudDims(font, pct).labPt   ; 0.6.0 디자인 A: 이름표는 작은 글자 (굵기는 칸마다 기억한 것 - [7]·[8], must_fix)
            for c in HudRowCtrls {
                c[1].SetFont("s" labPt (c[7] ? " bold" : " norm") " c" c[4], "Malgun Gothic")
                c[2].SetFont("s" font " bold c" c[3], "Malgun Gothic")
                for k, pc in c[5]
                    pc.SetFont("s" font (c[8][k] ? " bold" : " norm") " c" c[6][k], "Malgun Gothic")
            }
        } catch Any as e {
            try Log("HUD  글꼴 바꾸기 오류: " e.Message)
        } finally {
            Critical(prevCrit)
        }
    }
    try {
        UpdateHud()
        if (!quiet)                                             ; 점검 edge-2: 끄는 중에는 화면 안으로 옮기지 않음 (한도는 너비 한도·HudEdgeLeftX가 맡음 - 걸음마다 자리 저장·로그 없게)
            HudKeepOnScreen(oldW, oldH)
    } finally {
        if (noRedraw) {
            try SendMessage(0x000B, 1, 0, , HudGui.Hwnd)       ; WM_SETREDRAW 1 (보임 표시를 다시 붙임)
            if (HudHiddenByUser) {                              ; 점검 edge-1: F8로 숨긴 HUD면 다시 숨김 (SETREDRAW 1이 숨긴 HUD를 보이게 하는 길 막기 / try 한 줄 뒤 else는 try의 else라 중괄호)
                try HudGui.Hide()
            } else
                try DllCall("RedrawWindow", "Ptr", HudGui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)   ; RDW_INVALIDATE 0x1 | RDW_ERASE 0x4 | RDW_ALLCHILDREN 0x80 | RDW_UPDATENOW 0x100
        }
    }
}
; [커진 HUD를 화면 안으로] 0.3.0 (점검 settings-4) - 크기를 바꾼 뒤, 커진 쪽(오른쪽·아래) 끝이 모든 모니터 밖으로 나갔을 때만 왼쪽 위 점이 있는 모니터 안으로 옮기고 자리 저장
;  - 줄어들 때·끝이 다른 모니터 위에 있을 때(두 모니터에 걸침)·작업 표시줄 위에 겹쳐 둔 때는 옮기지 않음 (왼쪽 위 그대로 - 실제 px, WinGetPos 기준)
;  - oldW·oldH: 바꾸기 전 바깥 크기 (HudApplySize) / 끝 점 판정 = MonitorFromPoint (어느 모니터에도 없음)
HudKeepOnScreen(oldW, oldH) {
    global HudGui
    if (HudGui == "")
        return
    try {
        WinGetPos(&x, &y, &w, &h, HudGui.Hwnd)
        rightIn := HudPointOnScreen(x + w - 1, y + 10), bottomIn := HudPointOnScreen(x + 10, y + h - 1)
        mon := HudMonitorArea(x + 20, y + 10)
        np := HudGrowInside(x, y, w, h, oldW, oldH, rightIn, bottomIn, mon[1], mon[2], mon[3], mon[4])
        if (np[1] != x || np[2] != y) {
            WinMove(np[1], np[2], , , HudGui.Hwnd)
            SaveHudPosition()
            try Log("HUD  커져서 화면 밖 -> 안으로 " np[1] "," np[2])
        }
    }
}

; [커진 쪽만 안으로] 0.3.0 점검 settings-4 - 지금 자리·크기, 바꾸기 전 크기, 오른쪽·아래 끝이 어느 모니터 위인지, 왼쪽 위 점 모니터 영역(l, t, r, b) -> [x, y] (순수 함수 - t4)
;  - 너비가 커졌고 오른쪽 끝이 모니터 밖이면 x를 그 모니터 안으로 / 높이가 커졌고 아래 끝이 밖이면 y를 안으로 (영역보다 크면 왼쪽·위를 맞춤) / 그 밖은 그대로
HudGrowInside(x, y, w, h, oldW, oldH, rightIn, bottomIn, l, t, r, b) {
    nx := (w > oldW && !rightIn) ? Max(l, Min(x, r - w)) : x
    ny := (h > oldH && !bottomIn) ? Max(t, Min(y, b - h)) : y
    return [nx, ny]
}

; [점이 어느 모니터 위인지] 0.3.0 - MonitorFromPoint (MONITOR_DEFAULTTONULL - 없으면 false, HudPosOnScreen과 같은 방법)
HudPointOnScreen(x, y) {
    try return DllCall("MonitorFromPoint", "Int64", (y << 32) | (x & 0xFFFFFFFF), "UInt", 0, "Ptr") != 0
    return false
}

; [점이 있는 모니터 전체 영역] 0.3.0 - [l, t, r, b] (작업 표시줄 포함 - 어느 모니터에도 없으면 주 모니터, 실제 px)
HudMonitorArea(x, y) {
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if (x >= ml && x < mr && y >= mt && y < mb)
            return [ml, mt, mr, mb]
    }
    MonitorGet(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
    return [ml, mt, mr, mb]
}

; [너비 배율 맞춤] 0.3.0 - 슬라이더 값 -> 5 단위·70~200 (순수 함수 - t4)
HudSnapPct(v) => Max(70, Min(200, Round(v / 5) * 5))

; [클릭 통과 적용] 0.1.0 - HUD 창에 WS_EX_TRANSPARENT(0x20)를 더하거나 뺌 (HUD는 이미 반투명(layered) 창이라 이것만으로 누름이 뒤 창으로 감)
;  - 순수 HWND로 불러 F8로 숨긴 HUD에도 / CreateHudGui·SetHudVisible(보일 때)·단추에서 부름
;  - 0.6.0 UI/UX H3 (사용자 선택 2026-11-07): 켜져 있으면 HUD 왼쪽 끝 3px 보라 띠를 보임 (UiCol.HudClickBar - 켜 둔 것을 잊고 칸을 눌러 뒤 크롬이 눌리지 않게)
HudApplyClickThrough() {
    global HudGui, HudClickThrough, HudClickBar
    if (HudGui == "")
        return
    try WinSetExStyle(HudClickThrough ? "+0x20" : "-0x20", HudGui.Hwnd)
    try HudClickBar.Visible := HudClickThrough ? true : false
}

; [점이 있는 모니터 작업 영역] 0.1.0 - [l, t, r, b] (어느 모니터에도 없으면 주 모니터 - 실제 px, WinGetPos와 같은 기준)
HudMonitorWorkArea(x, y) {
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        if (x >= ml && x < mr && y >= mt && y < mb) {
            MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
            return [l, t, r, b]
        }
    }
    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    return [l, t, r, b]
}

; [HUD 모양 값 읽기] 0.1.0 - HK_config.ini [HUD] Alpha·ClickThrough (0.3.0 FontSize·WidthPct) - 0.6.0: 설정 창 화면 탭이 [저장] 때 씀 (기본값과 같으면 지움)
;  - apply 거짓 (시작 때 1번 - F12 포함, HUD 만들기 전): 값만 넣음 (투명도 HudAlpha·너비 배율 HudWidthPct - 글자는 CreateHudGui가 HudFontUser로)
;  - apply 참 (0.6.0 설정 창 [저장] 뒤): 지금 HUD에 바로 (투명도·글자·너비 HudApplySize·클릭 통과)
;  - Alpha가 60~255 정수면 HudAlphaUser = 그 값 (아니면 0 - 기본 225) / ClickThrough '1'이면 켬 (기본 꺼짐) / 잘못된 값은 무시하고 기본
HudLoadLook(apply := false) {
    global HudIniFile, HudAlphaUser, HudClickThrough, HudAlpha, HudAlphaDef, HudFontUser, HudFontSize, HudWidthUser, HudWidthPct, HudGui, HudOff
    a := "", ct := "0", fs := "", wp := ""
    try a := IniRead(HudIniFile, "HUD", "Alpha", "")
    try ct := IniRead(HudIniFile, "HUD", "ClickThrough", "0")
    try fs := IniRead(HudIniFile, "HUD", "FontSize", "")   ; 0.3.0
    try wp := IniRead(HudIniFile, "HUD", "WidthPct", "")
    if (!apply) {   ; 0.6.0 F7: 끈 HUD는 시작 때만 읽음 ('1'이면 꺼진 채 시작 - 설정 창 [저장]은 이 값을 건드리지 않음)
        off := "0"
        try off := IniRead(HudIniFile, "HUD", "Off", "0")
        HudOff := (Trim(off) == "1")
    }
    HudAlphaUser := HudSavedAlphaValue(a)
    HudClickThrough := (Trim(ct) == "1")
    HudFontUser := HudSavedNum(fs, 8, 24)                      ; 0.3.0: 8~24 정수 (아니면 0 - 기본 14)
    HudWidthUser := HudSavedNum(wp, 70, 200)                   ; 0.3.0: 70~200 정수 (아니면 0 - 100%)
    if (HudWidthUser)
        HudWidthUser := HudSnapPct(HudWidthUser)              ; 점검 gap-4: 5 단위로 맞춰 읽음 (손으로 고친 73 -> 75)
    alpha := HudAlphaPick(HudAlphaDef, HudAlphaUser)
    pct := HudWidthUser ? HudWidthUser : 100
    if (!apply) {
        HudAlpha := alpha
        HudWidthPct := pct
        return
    }
    if (HudAlpha != alpha) {
        HudAlpha := alpha
        if (HudGui != "")
            try WinSetTransparent(HudAlpha, HudGui.Hwnd)
    }
    HudApplySize(HudAlphaPick(HudFontSize, HudFontUser), pct)
    HudApplyClickThrough()
}

; [저장된 숫자 값] 0.3.0 - HK_config.ini [HUD] 글 -> lo~hi 정수면 그 값, 아니면 0 (빈 값·글자·범위 밖 - 순수 함수, t4)
HudSavedNum(s, lo, hi) {
    s := Trim(String(s))
    if !RegExMatch(s, "^\d{1,3}$")
        return 0
    n := Integer(s)
    return (n >= lo && n <= hi) ? n : 0
}

; [저장된 투명도 값] 0.1.0 - HK_config.ini [HUD] 글 -> 60~255 정수면 그 값, 아니면 0 (빈 값·글자·범위 밖 - 순수 함수, t4 10-2절)
HudSavedAlphaValue(s) {
    s := Trim(String(s))
    if !RegExMatch(s, "^\d{1,3}$")
        return 0
    n := Integer(s)
    return (n >= 60 && n <= 255) ? n : 0
}

; [쓸 값 고르기] 0.1.0 - 설정 창 값(userA, 0 = 없음)이 있으면 그 값, 없으면 기본값(optA) (순수 함수 - 투명도·글자 크기, t4 / 0.6.0: 예전 [옵션] HUD투명도·HUD글자크기 자리)
HudAlphaPick(optA, userA) => userA ? userA : optA

; [지금 작업 창] 0.1.0 - F4 이력셋·물결 메뉴가 붙여 넣을 창 (PrevHwnd) = 지금 앞 창
;  - 0.6.0: 예전(0.1.0 점검 settings-4·5) '작은 HUD 설정 창이 앞이면 닫고 그 전 창'을 뺌 - 통합 설정 창이 앞이면 F4·물결 키가 작업하지 않음 (SettingsKeyBlocked·#HotIf)
ActiveWorkWin() => WinActive("A")

; ##########################################################
; ## [파트 5-1] 통합 설정 창 (0.6.0 - 사용자 2026-11-06 '설정 창 하나로 모든 설정')
; ##########################################################
; ==========================================================
; [설정 창] 탭 7개: 화면·동작·제품매핑·증상·이력셋·발송문구·창 등록 (사용자 2026-11-06)
;  - 여는 길: HUD 우클릭·물결(~) 메뉴 [F9] (예전 작은 'HUD 설정' 창 자리 - 사용자 Q4) -> 화면 탭
;  - 창: 제목줄 있는 보통 창 'HK 설정' (늘 위 아님 - uia_test 팝업 판정에 안 걸림) / 크기 880x558 (논리 px - 0.6.0 여백 줄임, 예전 880x622 / 배율 150%면 1320x837, 1920x1080 작업 영역 안 - 계산, 짐작)
;    · HUD가 있는 모니터 작업 영역 가운데 / 영역보다 크면 왼쪽 위
;  - 아래 줄: [이 탭 기본값으로](창 등록 탭에서는 끔 - 칸만 바꿈, [저장]해야 남음) · [저장] · [취소] / 기본 단추 없음 (Enter로 저장되지 않게)
;    · Esc·창 X = [취소] (바꾼 것이 있으면 '저장하지 않고 닫을까요?')
;  - 화면 탭 HUD 슬라이더는 움직이면 HUD에 바로 보임 (사용자 Q4 '미리 보기') - [저장]해야 남고 [취소]면 연 때 모양으로 되돌림
;  - 긴 문구(이력셋·발송문구)는 왼쪽 목록 + 오른쪽 펼쳐 고치기 (사용자 2026-11-06) / 제품매핑·증상은 표 + 아래 칸
;  - [저장]: 모든 칸 검사(SettingsCheck - 틀리면 확인창에 '탭·이유' + 그 탭으로, 저장 안 함) -> 저장 계획(SettingsPlan - 기본값과 같은 것은 지움)
;    -> HK_config.ini에 쓰고 다시 읽어 확인(SettingsWrite) -> 설정 세대 +1 -> 바로 적용(다시 켜지 않음) -> 닫기 / 쓰기 실패면 확인창, 창은 그대로
;  - 작업 중: 열기는 막음(작업·확인창·팝업·선입력 - '⚠️ 작업 중 - 끝난 뒤 다시') / 열린 채 작업이 시작되면 [저장]은 '⚠️ 작업 중 - 끝난 뒤 저장' 안내만
;  - 설정 창이 앞일 때 F1~F4·Shift+F1·Shift+F2: 작업하지 않고 툴팁 (사용자 Q5 - SettingsKeyBlocked) / 물결 키는 글자로 들어감 (#HotIf) / Esc = 창의 [취소]
;  - 개발 결정: 다른 창을 눌러도 저절로 닫히지 않음 (글을 고치다 사라지지 않게 - 예전 작은 창은 저절로 닫힘) / 열려 있는 동안 HUD 가장자리 끌기는 막음 (HudEdgeCan)
;  - 실사용판: 동작 탭 고급의 로그·로그 보관일·단계 기록 칸이 없음 (표시 주석)
;  - 툴팁은 2번 툴팁 (HudTip - 콜대기·작업 진행 안내를 지우지 않게) -> 0.6.0 상태 줄: 창 안 짧은 안내는 아래 안내 줄(SettingsNote - 회색, S1 빨간 줄 자리)
;  - 0.6.0 디자인 A + 여백 줄임 (사용자 선택 2026-11-07): 이름표 굵게 + 회색 꼬리 · 값 칩 · 구분선 · 안내 띠 · [저장] 굵게 · 단추 h30 · 표 Explorer 테마 / 창 880x558
; ==========================================================
class SetWin {
    static gui     := ""      ; 설정 창 (열려 있을 때만)
    static c       := Map()   ; 칸 이름 -> 컨트롤 ('tab' · 'alpha' · 'o_옵션키' 등)
    static le      := Map()   ; 표 편집 (제품매핑·증상목록) -> { sec, lv, eds, n, max }
    static hist    := []      ; 이력셋 탭 값 [[제목, 내용], …] (차례 = F1~)
    static histSel := 0       ; 이력셋 탭 고른 줄
    static send    := ""      ; 발송문구 탭 값 { title, body, pay }
    static sendSel := 1       ; 발송문구 탭 고른 줄 (1 제목 / 2 내용 / 3 납부방법 변경 줄)
    static adv     := []      ; 동작 탭 고급 칸 (펼침·접힘)
    static advOn   := false
    static filling := false   ; 칸을 코드로 채우는 중 (바뀜 이벤트 무시)
    static prev    := 0       ; 열 때 앞에 있던 창 (닫을 때 다시 앞으로)
    static open    := ""      ; 연 때 값의 표시 글 (SettingsSig - 바뀐 것이 있는지)
    static hud0    := ""      ; 연 때 HUD 모양 { alpha, font, pct } ([취소] 때 되돌림)
    static reg     := ""      ; [다시 등록] 기다림 { kind, tick }
    static errText := ""      ; 0.6.0 S1 아래 안내 줄의 '저장 안 함 n건' 빨간 글 (다시 [저장]할 때까지 - 짧은 안내(SettingsNote)가 끝나면 이 글로 돌아감)
    static lineCol := ""      ; 아래 안내 줄 지금 글색 (바뀔 때만 SetFont)
}

SettingsFromMenu() => SettingsOpen("물결 메뉴", 1)   ; 물결 메뉴 [F9] (TildeMenuRows가 SetTimer 30ms 한 번으로 부름 - 메뉴가 닫히고 고른 작업 표시가 풀린 뒤)

; [설정 창 열기] from: 로그용 여는 길 / tab: 처음 보일 탭 (1 화면)
SettingsOpen(from := "", tab := 1) {
    global IsMacroRunning, IsConfirming, HudAlpha, HudFontNow, HudWidthPct, HudGui, ScriptVersion
    if (IsConfirming) {   ; 0.6.0 확인 점검 z60-r4: 안내창·확인창이 막고 있으면 그렇게 알림 (막는 조건은 그대로)
        HudTip("⚠️ 안내창·확인창이 떠 있음 - 닫은 뒤 열기", 2000)
        return
    }
    if (IsMacroRunning || PopupManager.Busy || KeyQ.starting > 0 || KeyQ.list.Length) {   ; (0.6.0 전반 점검 B10: 늘 거짓이던 IsConfirming을 뺌 - 바로 위에서 돌아감)
        HudTip("⚠️ 작업 중 - 끝난 뒤 다시", 1500)
        return
    }
    if (PopupManager.IsOpen) {
        HudTip("⚠️ 팝업이 떠 있음 - 닫은 뒤 다시", 1500)
        return
    }
    if (SetWin.gui != "") {   ; 이미 열림 -> 그 탭으로 앞으로
        try SetWin.c["tab"].Value := tab
        SettingsTabChanged()
        try WinActivate("ahk_id " SetWin.gui.Hwnd)
        return
    }
    SetWin.prev := WinActive("A")
    SetWin.hud0 := SettingsHudNow()
    st := SettingsStateNow()
    g := Gui("-MinimizeBox -MaximizeBox", "HK 설정 (v" ScriptVersion ")")
    SetWin.gui := g, SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.advOn := false, SetWin.reg := ""
    SetWin.filling := true
    try {
        SettingsBuild(g, st, tab)
    } catch Any as e {   ; 만들다 오류 -> 창을 없애고 전역 오류 처리로 (반쯤 만든 창이 남지 않게)
        SetWin.filling := false, SetWin.gui := ""
        try g.Destroy()
        throw e
    }
    SetWin.filling := false
    SetWin.open := SettingsSig(SettingsCollect())
    ; 자리: HUD가 있는 모니터 작업 영역 가운데 (HUD 자리를 못 읽으면 주 모니터)
    g.Show("Hide w880 h558")   ; (0.6.0 여백 줄임: 예전 h622)
    pos := ""
    try {
        WinGetPos(, , &gw, &gh, g.Hwnd)
        mon := ""
        if (HudGui != "") {
            WinGetPos(&hx, &hy, , , HudGui.Hwnd)
            mon := HudMonitorWorkArea(hx + 20, hy + 10)
        } else {
            MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
            mon := [l, t, r, b]
        }
        pos := SettingsWinPos(gw, gh, mon[1], mon[2], mon[3], mon[4])
    }
    g.Show(IsObject(pos) ? "x" pos[1] " y" pos[2] : "")
    try Log("SET  설정 창 엶 (" from ")")
}

; [지금 HUD 모양] 투명도·글자·너비 + 자리 x·y (HUD가 없거나 못 읽으면 "") - [취소] 때 되돌릴 값 (0.6.0 점검 v60-x3: 자리도)
SettingsHudNow() {
    global HudAlpha, HudFontNow, HudWidthPct, HudGui
    x := "", y := ""
    if (HudGui != "")
        try WinGetPos(&x, &y, , , HudGui.Hwnd)
    return { alpha: HudAlpha, font: HudFontNow, pct: HudWidthPct, x: x, y: y }
}

; [창 자리] 크기(w, h)·작업 영역(l, t, r, b) -> [x, y] 가운데 (영역보다 크면 왼쪽·위 - 순수 함수, t12)
SettingsWinPos(w, h, l, t, r, b) => [l + Max(0, (r - l - w) // 2), t + Max(0, (b - t - h) // 2)]

; [지금 값] 설정 창이 열 때 칸에 넣을 값 (지금 적용된 [옵션]·HUD 모양 + 고친 값 또는 기본값)
SettingsStateNow() {
    global OptCurrent, HudAlpha, HudFontNow, HudWidthPct, HudClickThrough
    opt := Map()
    for s in OptionSpecs()   ; (0.6.0 점검 v60-g1: 소수(대기배율)는 칸 글로 - Float 1.1이 '1.1000000000000001'로 보여 검사에 걸리던 것)
        opt[s.key] := (s.kind == "dec") ? SettingsDecText(OptionValue(OptCurrent, s.key))
                    : (s.kind == "key") ? KeyTbl.bind[s.act]   ; (0.10.0: 단축키는 지금 등록된 표 - 틀린 ini라 기본값으로 돌린 때도 맞게)
                    : OptionValue(OptCurrent, s.key)
    rows := Map()
    for sec in ["제품매핑", "증상목록", "이력셋"]
        rows[sec] := SettingsCurrent(sec)
    return { opt: opt, hud: { alpha: HudAlpha, font: HudFontNow, pct: HudWidthPct, ct: HudClickThrough }, rows: rows, send: SettingsCurrent("발송문구") }
}

; [소수 -> 칸 글] 0.6.0 점검 v60-g1 - 소수 둘째 자리까지 + 끝의 0·점을 지움 (1.0 -> '1' / 1.1 -> '1.1' / 1.25 -> '1.25' - 순수 함수, t12)
SettingsDecText(v) {
    try return RTrim(RegExReplace(Format("{:.2f}", v), "0+$"), ".")
    return String(v)
}

; [창 만들기] 칸을 만들고 st 값으로 채움 (SetWin.filling 동안 - 바뀜 이벤트 무시)
SettingsBuild(g, st, tab) {
    c := SetWin.c
    g.OnEvent("Close", SettingsCancelEvt)
    g.OnEvent("Escape", SettingsCancelEvt)
    g.SetFont("s10", "Malgun Gothic")
    ; 0.6.0 여백 줄임 (사용자 선택 2026-11-07): 탭 h566 -> h504 (창 안쪽 880x622 -> 880x558 - 약 10%, 칸 사이 리듬·탭 안 여백·구역 간격 + 긴 목록·긴 글 칸 높이)
    c["tab"] := tb := g.Add("Tab3", "x8 y8 w864 h504", ["화면", "동작", "제품매핑", "증상", "이력셋", "발송문구", "창 등록", "단축키"])   ; (0.10.0: 8번째 단축키 탭 - 맨 뒤라 다른 탭 번호 그대로)
    tb.OnEvent("Change", SettingsTabChanged)
    ; [안내 글] 회색 작은 글 (0.6.0 UI/UX S10: 색을 조금 진하게 - UiCol.SetHint, 예전 777777)
    ;  - 0.6.0 디자인 A: 왼쪽 3px 띠 UiCol.SetAccent (꾸밈 - 글은 띠 오른쪽 12px부터) / bar 거짓 = 띠 없음 (개수 글 등)
    Hint(x, y, w, h, text, bar := true) {
        if (bar) {
            g.Add("Text", "x" x " y" y " w3 h" h " Background" UiCol.SetAccent)
            x += 12, w -= 12
        }
        g.SetFont("s9 c" UiCol.SetHint)
        ctl := g.Add("Text", "x" x " y" y " w" w " h" h, KeyText(text))   ; (0.10.0: 안내 글의 키 이름을 지금 키로 - KeyText)
        g.SetFont("s10 norm cDefault")
        return ctl
    }
    ; [이름표] 0.6.0 디자인 A: 이름 굵게 + 같은 줄 8px 뒤 작은 회색 꼬리(범위·설명 - S9 글에서 괄호만 뺌, 새 말 없음) -> [이름 칸, 꼬리 칸] (꼬리는 너비 tailW를 꼭 줌)
    Lab(x, y, name, tail := "", tailW := 600) {
        g.SetFont("s10 bold")
        a := g.Add("Text", "x" x " y" y, KeyText(name))   ; (0.10.0 점검 txt-8: 이름표의 키 이름도 - 'F3 처리결과' 등)
        g.SetFont("s10 norm")
        if (tail == "")
            return [a]
        g.SetFont("s9 c" UiCol.SetHint)
        b := g.Add("Text", "x+8 yp+2 w" tailW, KeyText(tail))   ; (0.10.0: 꼬리 글의 키 이름도)
        g.SetFont("s10 norm cDefault")
        return [a, b]
    }
    ; [값 칩] 0.6.0 디자인 A: 슬라이더 값 굵은 숫자 칩 (바탕 UiCol.SetChip · 가운데·세로 가운데 0x200 - w160: S9 ③ '225 (진하기 88%)'가 들어가게)
    Chip(y, text) {
        g.SetFont("s11 bold")
        ctl := g.Add("Text", "x552 y" y " w160 h26 Center +0x200 Background" UiCol.SetChip, text)
        g.SetFont("s10 norm")
        return ctl
    }
    ; [구분선] 0.6.0 디자인 A: 구역 사이 식각선 (SS_ETCHEDHORZ 0x10)
    Line(y) => g.Add("Text", "x28 y" y " w820 h2 0x10")
    Num(key, x, y, lo, hi) {   ; 숫자 칸 + 위아래 단추 ([옵션] 숫자 키 - 0x80 = 천 단위 쉼표 없음 / 값은 [저장]·[취소] 때 읽음 - 0.6.0 전반 점검 B8: 아무 일도 안 하던 Change 이벤트 SettingsDirty를 뺌)
        v := st.opt[key]
        c["o_" key] := g.Add("Edit", "x" x " y" y " w90 Number", v)
        c["u_" key] := g.Add("UpDown", "Range" lo "-" hi " 0x80", RegExMatch(String(v), "^\d+$") ? Integer(v) : lo)
        return c["o_" key]
    }
    Adv(ctrl) => (SetWin.adv.Push(ctrl), ctrl.Visible := false, ctrl)   ; 고급 칸 (처음엔 접힘)
    AdvAll(arr) {   ; 이름표 [이름, 꼬리]를 모두 고급 칸으로
        for ctl in arr
            Adv(ctl)
    }

    ; ---------- 1 화면 ----------
    ;  - 0.6.0 디자인 A: 이름표 굵게 + 회색 꼬리 · 슬라이더 w520 · 값 칩 · 구분선 · 안내 띠 / 리듬 64 -> 56 (여백 줄임)
    tb.UseTab(1)
    Lab(28, 40, "HUD 투명도", "60~255 - 낮을수록 많이 비침", 500)
    c["alpha"] := g.Add("Slider", "x22 y60 w520 h30 Range60-255 AltSubmit NoTicks Line5 Page20", st.hud.alpha)
    c["alpha"].OnEvent("Change", SettingsAlphaSlide)
    c["alphaN"] := Chip(62, SettingsAlphaText(st.hud.alpha))   ; 0.6.0 UI/UX S9 ③: 숫자 옆 '진하기 n%'
    Lab(28, 96, "HUD 글자 크기", "8~24 - HUD 높이는 글자에 맞춰 바뀜", 500)
    c["font"] := g.Add("Slider", "x22 y116 w520 h30 Range8-24 AltSubmit NoTicks Line1 Page2", st.hud.font)
    c["font"].OnEvent("Change", SettingsFontSlide)
    c["fontN"] := Chip(118, st.hud.font)
    Lab(28, 152, "HUD 너비", "글자 칸 폭 70~200% - 넓히면 줄이 덜 바뀜", 500)   ; 0.6.0 UI/UX S9 ① (예전 '값 칸 70~200% - 5씩')
    c["pct"] := g.Add("Slider", "x22 y172 w520 h30 Range70-200 AltSubmit NoTicks Line5 Page10", st.hud.pct)
    c["pct"].OnEvent("Change", SettingsPctSlide)
    c["pctN"] := Chip(174, st.hud.pct "%")
    ; 0.6.0 UI/UX S9 ⑤: 켜면 칸 복사·옮기기·우클릭도 안 됨을 함께 (끄는 길·보라 띠(H3)는 아래 안내 글에) / 디자인 A: 이름만 굵게, 설명은 아래 줄 회색
    g.SetFont("s10 bold")
    c["ct"] := g.Add("Checkbox", "x28 y210 w400", "HUD 클릭 통과")
    g.SetFont("s9 norm c" UiCol.SetHint)
    g.Add("Text", "x48 y232 w780", "켜면 HUD가 마우스를 받지 않음 - 칸 복사·옮기기·우클릭도 안 됨")
    g.SetFont("s10 norm cDefault")
    c["ct"].Value := st.hud.ct ? 1 : 0
    Line(258)
    Lab(28, 268, "선택 팝업 투명도", "F2 증상·F3 발송·F4 이력셋 팝업 - 120~255", 500)
    c["o_팝업투명도"] := g.Add("Slider", "x22 y288 w520 h30 Range120-255 AltSubmit NoTicks Line5 Page20", st.opt["팝업투명도"])
    c["o_팝업투명도"].OnEvent("Change", SettingsPopupSlide)
    c["popupN"] := Chip(290, SettingsAlphaText(st.opt["팝업투명도"]))   ; (S9 ③ - HUD 투명도와 같은 꼴)
    ; 0.6.0 UI/UX H8 (사용자 선택 2026-11-07): HUD 조작법 한 줄 + 클릭 통과 띠(H3)·끄는 길
    Hint(28, 330, 820, 74, "HUD 투명도·글자·너비는 움직이면 HUD에 바로 보입니다. [저장]을 눌러야 남고, [취소]면 처음 모양으로 돌아갑니다. 팝업 투명도는 다음 팝업부터 바뀝니다."
        . "`nHUD 조작: 칸을 누르면 그 값 복사 · 가운데를 끌면 자리 · 양쪽 끝을 끌면 너비 · 우클릭하면 이 창"
        . "`n클릭 통과를 켜면 HUD 왼쪽 끝에 보라 띠가 보입니다 (끄기·이 창 열기: 물결(~) 메뉴 [F9])")

    ; ---------- 2 동작 ----------
    ;  - 0.6.0 디자인 A·여백 줄임: 이름표 굵게 + 회색 꼬리 (S9 글 그대로 - 괄호만 뺌) / 리듬 58 -> 56 / 고급 단추 앞 구분선
    tb.UseTab(2)
    Lab(28, 40, "상담사 이름", "발송문구의 {상담사} 자리 - 비어 있으면 F3가 입력 전에 멈춤, 20자까지", 700)
    c["o_상담사"] := g.Add("Edit", "x28 y60 w240 Limit20", st.opt["상담사"])
    ; (0.6.0 사용자 요청 2026-11-07: '기본 검색어' 글·칸을 빼고 아래 칸들을 위로 당김)
    Lab(28, 96, "F3 처리결과", "F3 팝업 [F3]·[F4]가 고르는 처리결과 항목 이름 - 비우면 그 단계 건너뜀, 30자까지", 700)
    c["o_처리결과"] := g.Add("Edit", "x28 y116 w240 Limit30", st.opt["처리결과"])
    c["o_CSMS조회"] := g.Add("Checkbox", "x28 y152 w600", KeyText("F1 끝에 CSMS 전화번호 조회"))   ; (점검 txt-8)
    c["o_CSMS조회"].Value := st.opt["CSMS조회"] ? 1 : 0
    Lab(28, 184, "상담 결과 추천 창 기다림", "초, 5~120", 180)
    Num("추천대기초", 28, 204, 5, 120)
    Lab(430, 184, "같은 F키 두 번 막기", "0~2000 - 1000 = 1초, 0 = 끔", 260)   ; 0.6.0 UI/UX S9 ② (예전 'ms' 낱말)
    Num("같은키간격", 430, 204, 0, 2000)
    Line(242)
    c["advBtn"] := g.Add("Button", "x28 y252 w220 h30", "▸ 고급 설정 펼치기")
    c["advBtn"].OnEvent("Click", SettingsAdvToggle)
    AdvAll(Lab(28, 294, "대기 배율", "0.5~3.0 - 느린 PC는 1.5처럼 크게", 300))
    Adv(c["o_대기배율"] := g.Add("Edit", "x28 y314 w90", st.opt["대기배율"]))
    AdvAll(Lab(28, 350, "F1 직전 고객 재확인", "초, 3~30", 200))
    Adv(Num("재확인초", 28, 370, 3, 30)), Adv(c["u_재확인초"])
    ;@실사용 빼기 시작 - 실사용판: 실행 로그·단계 기록 칸 없음
    Adv(c["o_로그"] := g.Add("Checkbox", "x430 y294 w420", "실행 로그 남기기 (logs 폴더)"))
    c["o_로그"].Value := st.opt["로그"] ? 1 : 0
    AdvAll(Lab(430, 326, "로그 보관일", "1~365일", 200))
    Adv(Num("로그보관일", 430, 346, 1, 365)), Adv(c["u_로그보관일"])
    Adv(c["o_단계기록"] := g.Add("Checkbox", "x430 y382 w420", "단계 기록 (작업 중 화면 대기 WAIT 줄)"))
    c["o_단계기록"].Value := st.opt["단계기록"] ? 1 : 0
    ;@실사용 빼기 끝

    ; ---------- 3 제품매핑 / 4 증상 (표 + 아래 칸) ----------
    tb.UseTab(3)
    ; 0.6.0 UI/UX S2: 맨 앞에 보이기만 하는 번호 열 '#' (1, 2 …) / 증상은 'F키' 열 (F1, F2 …) - 데이터 열은 그 뒤 (SettingsListBuild 머리)
    ; 0.6.0 UI/UX S9 ④: 검색단어 뜻·예시 (F2가 서랍 제품 검색 칸에 넣는 글 - SendText(prodInfo.mid), 비면 제품군 이름 - ProductRowsParse)
    SettingsListBuild(g, "제품매핑", ["제품군", "검색단어", "제품(중) 위치", "제품(소) 위치"], [250, 250, 130, 130], st.rows["제품매핑"], 300)
    Hint(22, 462, 836, 46, "줄을 고르면 아래 칸에서 고칩니다. 제품군 = CSMS 계약 목록의 제품군 이름 / 검색단어 = F2가 제품 검색 칸에 넣는 글 (예: 무선청소기 → 청소기, 비면 제품군 이름)"
        . "`n위치 = 검색 결과 제품(중)·(소) 목록에서 몇 번째(1부터)")
    tb.UseTab(4)
    SettingsListBuild(g, "증상목록", ["팝업 이름", "검색어 (접수증상(소) 검색)"], [375, 375], st.rows["증상목록"], 11)
    Hint(22, 462, 836, 46, "F2 증상 선택 팝업에 위에서부터 F1~F11로 나옵니다 (11개까지 - 맨 앞 열이 그 키). 검색어가 비면 팝업 이름으로 검색합니다.")

    ; ---------- 5 이력셋 (목록 + 펼쳐 고치기) ----------
    ;  - 0.6.0 여백 줄임: 목록 h436 -> h372 · 내용 칸 h362 -> h322 (단추·한 줄 칸·글자 크기는 그대로 - 단추 h28 -> h30은 디자인 A)
    tb.UseTab(5)
    c["h_lv"] := lv := g.Add("ListView", "x22 y40 w260 h372 -Multi NoSortHdr", ["단축키 · 제목"])
    lv.ModifyCol(1, 236)
    lv.OnEvent("ItemSelect", SettingsHistSelect)
    lv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(SetWin.c["h_body"]))   ; 0.6.0 UI/UX S12: 두 번 누르면 내용 칸으로 (제안대로 이력셋은 내용 칸)
    Lab(296, 40, "제목", "F4 팝업에 보이는 이름", 400)
    c["h_title"] := g.Add("Edit", "x296 y60 w562")
    c["h_title"].OnEvent("Change", SettingsHistEdit.Bind(1))
    Lab(296, 92, "내용", "F4에서 고르면 붙여 넣는 글", 400)
    c["h_body"] := g.Add("Edit", "x296 y112 w562 h226 Multi VScroll")   ; (0.10.0: h322 -> h226 - 아래 태그 안내·재통화 문구 칸 자리)
    c["h_body"].OnEvent("Change", SettingsHistEdit.Bind(2))
    ; 내용 칸 태그 안내 - 0.10.0 셋째 점검 sf-3: 내용 칸 바로 밑 (예전처럼 - 재통화 칸 밑에 있으면 재통화 문구에도 쓰는 태그로 읽혔음)
    ;  - 두 줄 (태그 한 줄 541px · 차례 한 줄 - 96 DPI 맑은 고딕 9pt 너비 550, 메모리 DC로 잼 2026-11-10)
    Hint(296, 344, 562, 32, "{계약번호} {제품군} {고객명}/{이름} {전화번호}/{인입번호} = 지금 상담 값으로 바뀜 · {엔터} = 줄바꿈`n단축키는 목록 차례대로 F1~F12 (12개까지 - 위로·아래로 옮기면 단축키도 바뀜)")
    ; 0.10.0 (사용자 2026-11-10 'Shift F4 … 이것도 설정에서 바꿀 수 있게'): 재통화 문구 ([옵션] 재통화문구 - 이력셋과 함께 붙는 글이라 이 탭, [이 탭 기본값으로]도 되돌림)
    ;  - 셋째 점검 sf-3·sf-5: 이름표 꼬리는 키 이름 없는 짧은 글 (키를 길게 바꾸면 꼬리가 두 줄이 되어 칸과 겹쳤음) / 키 이름·{오늘}만 바뀐다는 말은 칸 밑 두 줄 안내
    ;    (안내 두 줄: Shift+F4 446px · Ctrl+Shift+F12 469px - 너비 550 안, 줄을 나눠 둠)
    Lab(296, 386, "재통화 문구", "이력셋 윗줄에 붙는 한 줄 · 60자까지", 470)
    c["o_재통화문구"] := g.Add("Edit", "x296 y406 w562 Limit60", st.opt.Has("재통화문구") ? st.opt["재통화문구"] : "[재통화] {오늘} 고객요청")
    Hint(296, 436, 562, 32, "Shift+F4로 고르면 이 한 줄 + 줄바꿈 + 이력셋 내용 · {오늘} = 오늘 월/일(11/10)`n이 칸에서는 {오늘}만 바뀜 (위 태그·{엔터}는 글자 그대로 들어감) · 비우면 이력셋만")
    g.Add("Button", "x22 y418 w126 h30", "새 항목").OnEvent("Click", SettingsHistAdd)
    g.Add("Button", "x156 y418 w126 h30", "지우기").OnEvent("Click", SettingsHistDel)
    g.Add("Button", "x22 y452 w126 h30", "▲ 위로").OnEvent("Click", SettingsHistMove.Bind(-1))
    g.Add("Button", "x156 y452 w126 h30", "▼ 아래로").OnEvent("Click", SettingsHistMove.Bind(1))
    c["h_cnt"] := Hint(22, 488, 260, 18, "", false)   ; 0.6.0 UI/UX S2 ②: 'n개 / 최대 12개' (SettingsHistShow가 채움 - 띠 없음)
    SetWin.hist := st.rows["이력셋"], SetWin.histSel := 1
    SettingsHistFill()

    ; ---------- 6 발송문구 (목록 + 펼쳐 고치기) ----------
    ;  - 0.6.0 여백 줄임: 고칠 칸 h480 -> h448
    tb.UseTab(6)
    c["s_lv"] := slv := g.Add("ListView", "x22 y40 w260 h120 -Multi NoSortHdr -Hdr", ["항목"])
    slv.ModifyCol(1, 236)
    for t in ["제목", "내용", "납부방법 변경 줄"]
        slv.Add(, t)
    slv.OnEvent("ItemSelect", SettingsSendSelect)
    slv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(SetWin.c["s_edit"]))   ; 0.6.0 UI/UX S12: 두 번 누르면 고칠 칸으로
    c["s_label"] := g.Add("Text", "x296 y40 w560", "")
    c["s_edit"] := g.Add("Edit", "x296 y60 w562 h448 Multi VScroll")
    c["s_edit"].OnEvent("Change", SettingsSendEdit)
    Hint(22, 172, 260, 336, "{상담사} = 동작 탭의 상담사 이름`n`n납부방법 변경 줄: F3 팝업 [F2]·[F4]가 본문 첫 줄 뒤에 넣는 한 줄`n{제품군} = 계약 제품군 (비면 빠짐)`n`n제목·납부방법 변경 줄은 한 줄로 씁니다.")
    SetWin.send := { title: st.send.title, body: st.send.body, pay: st.opt["납부방법줄"] }, SetWin.sendSel := 1
    SettingsSendShow()

    ; ---------- 7 창 등록 ----------
    tb.UseTab(7)
    Lab(28, 44, "메인 상담창", "세일즈포스", 300)
    c["r_main"] := g.Add("Text", "x28 y66 w600", "")   ; 0.6.0 UI/UX S8 ④: '✓ 등록됨' 초록 / '✗ 미등록' 빨강 (SettingsRegShow)
    g.Add("Button", "x660 y52 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("main"))
    Lab(28, 112, "소프트폰")
    c["r_soft"] := g.Add("Text", "x28 y134 w600", "")
    g.Add("Button", "x660 y120 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("softphone"))
    ; 0.9.0 (사용자 2026-11-10): CSMS 창 줄 (따로 띄운 CSMS 창으로 쓸 때만 - 필수 아님: 미등록은 빨강 대신 회색 '2번 탭으로 씀')
    Lab(28, 180, "CSMS 창", "따로 띄운 CSMS 창일 때만", 300)
    c["r_csms"] := g.Add("Text", "x28 y202 w600", "")
    g.Add("Button", "x660 y188 w180 h30", "다시 등록").OnEvent("Click", (*) => SettingsRegStart("csms"))
    Hint(28, 248, 820, 60, "[다시 등록]을 누른 뒤 30초 안에 등록할 크롬 창을 누르세요. 바로 등록되고 [저장]·[취소]와 상관없이 남습니다.`n(설정 창 밖에서는 크롬 창을 누르고 Alt+Q) 맞는 창이 하나뿐이면 저절로 등록됩니다.`n2번 탭으로 쓰면 따로 띄운 CSMS 창은 닫으세요 (등록한 창에 CSMS가 없으면 2번 탭을 먼저 씀).")   ; (0.9.0 점검 docs-3: 등록을 지우는 단추는 두지 않음 - 할 수 있는 말로)
    SettingsRegShow()

    ; ---------- 8 단축키 (0.10.0 - 사용자 2026-11-10 '모든 단축키를 바꿀 수 있게' · '팝업 번호 키도') ----------
    ;  - 왼쪽: 기능 키 13줄 (보조키 칸 + 키 칸 - KeyActs 차례) / 오른쪽: 팝업 번호 키 1~12번 (키 칸만 - 보조키 없음) + 한 벌로 채우기 단추 2개
    ;  - 칸 이름: 키 칸 'o_키_…' · 보조키 칸 'm_키_…' (SettingsCollect·SettingsSetOpt·SettingsGoErr) / [저장] 검사 = SettingsCheck -> KeyBindCheck
    ;  - 이 탭의 안내 글은 KeyText를 거치지 않음 (기본 키 이름 'Esc' 등을 그대로 말함)
    tb.UseTab(8)
    Lab(28, 40, "기능 키", "보조키 + 키", 300)
    y := 64
    for a in KeyActs() {
        g.Add("Text", "x28 y" (y + 3) " w168", a.name)
        c["m_" a.opt] := g.Add("DropDownList", "x198 y" y " w104", SettingsKeyModTexts())
        c["o_" a.opt] := g.Add("DropDownList", "x308 y" y " w76", SettingsKeyBaseTexts(a.id))
        SettingsKeyShow(a.opt, st.opt.Has(a.opt) ? st.opt[a.opt] : a.def)
        y += 28   ; (0.10.0 Shift+F4 재통화 줄을 더해 13줄 - 아래 안내 글(y432) 위에 들게 30 -> 28)
    }
    Lab(420, 40, "팝업 번호 키", "팝업 줄 1~12번", 300)
    Loop 12 {
        i := A_Index, x := (i <= 6) ? 420 : 562, yy := 64 + Mod(i - 1, 6) * 30
        g.Add("Text", "x" x " y" (yy + 3) " w40", i "번")
        c["o_키_팝업" i] := g.Add("DropDownList", "x" (x + 42) " y" yy " w84", SettingsKeyBaseTexts("P" i))
        SettingsKeyShow("키_팝업" i, st.opt.Has("키_팝업" i) ? st.opt["키_팝업" i] : "F" i)
    }
    g.Add("Button", "x704 y64 w150 h30", "F1~F12로").OnEvent("Click", (*) => SettingsKeyPopSet(1))
    g.Add("Button", "x704 y100 w150 h30", "숫자 1~0·-·=로").OnEvent("Click", (*) => SettingsKeyPopSet(2))
    g.SetFont("s9 c" UiCol.SetHint)
    g.Add("Text", "x420 y252 w3 h150 Background" UiCol.SetAccent)
    g.Add("Text", "x432 y252 w420 h150", "모든 팝업(증상·이력셋·발송·추천·물결 메뉴·창 등록 메뉴)의 줄 번호 키입니다. 줄 앞 표시와 이력셋·증상 차례(1번째 줄 = 1번 키)는 그대로 따라갑니다."
        . "`n팝업 번호 키는 F1~F4 작업·HUD·일시정지·다시 불러오기 키와 같아도 됩니다 (팝업이 떠 있으면 번호)."
        . "`n숫자판(Num) 키는 NumLock이 켜져 있을 때만 됩니다. 숫자 키는 팝업이 떠 있을 때·작업 중 미리 누를 때만 HK가 받습니다."
        . "`nShift+F4(재통화) 팝업은 그 키의 보조키를 쥔 채 누른 번호 키도 그 줄을 고릅니다.")   ; (셋째 점검 sf-1 - 일곱 줄 105px < h150, 2026-11-10 잼)
    g.Add("Text", "x28 y432 w3 h70 Background" UiCol.SetAccent)
    g.Add("Text", "x40 y432 w812 h70", "[저장]하면 바로 바뀝니다. 작업을 옮긴 원래 키는 HK가 팝업이 떠 있을 때·작업 중 미리 누를 때만 받고, 평소에는 다른 프로그램으로 갑니다."
        . "`n고를 수 없는 키: 같은 키 두 번 · " KeyBlockedText() " · 팝업 번호 키 = Shift+F1·Shift+F2·Shift+F4·창 등록·물결·비상 중지 키"   ; (점검 set-1: 검사 목록과 같은 글 - KeyBlockedText)
        . "`n설정 창 안 Esc(= [취소])와 확인창의 Enter·Esc는 Windows 키 그대로입니다.")
    g.SetFont("s10 norm cDefault")

    ; ---------- 아래 줄 ----------
    ;  - 0.6.0 디자인 A: 단추 h30 · [저장] 굵게 · [저장]·[취소] w96 사이 8 / [이 탭 기본값으로] w170
    ;  - 안내 줄 c["err"] (x186~664 - 단추와 겹치지 않음): S1 '⚠ 저장 안 함 n건: …' 빨간 글(다시 [저장]할 때까지) + 0.6.0 상태 줄 설정 창 안내(회색, 몇 초 - SettingsNote)
    tb.UseTab()
    c["def"] := g.Add("Button", "x8 y520 w170 h30", "이 탭 기본값으로")
    c["def"].OnEvent("Click", SettingsTabDefault)
    g.SetFont("s9 c" UiCol.SetErr)
    c["err"] := g.Add("Text", "x186 y527 w478 h20 +0x408C", "")   ; (0.6.0 점검 B2: 한 줄·넘치면 끝 '…'(SS_LEFTNOWORDWRAP 0xC + SS_ENDELLIPSIS 0x4000) · '&' 그대로(SS_NOPREFIX 0x80))
    g.SetFont("s10 norm cDefault")
    SetWin.errText := "", SetWin.lineCol := UiCol.SetErr
    ; 0.6.0 UI/UX S7 일부 (사용자 선택 2026-11-07): 'Alt+S'로도 저장 (Windows 단추 단축 글자 &S - 새 단축키가 아님)
    g.SetFont("s10 bold")
    g.Add("Button", "x672 y520 w96 h30", "저장(&S)").OnEvent("Click", SettingsSave)
    g.SetFont("s10 norm")
    g.Add("Button", "x776 y520 w96 h30", "취소").OnEvent("Click", SettingsCancelEvt)
    ; 0.6.0 디자인 A: 표·목록 4개(제품매핑·증상·이력셋·발송문구)에 Explorer 테마 (고른 줄 연한 파랑·마우스 올린 줄 표시 - 격자선 그대로)
    for k in ["h_lv", "s_lv"]
        try DllCall("uxtheme\SetWindowTheme", "Ptr", c[k].Hwnd, "Str", "Explorer", "Ptr", 0)
    for sec, le in SetWin.le
        try DllCall("uxtheme\SetWindowTheme", "Ptr", le.lv.Hwnd, "Str", "Explorer", "Ptr", 0)
    tb.Value := tab
    SettingsTabChanged()
}

; [표 + 아래 칸 만들기] 제품매핑·증상목록 - 줄을 고르면 아래 칸에, 칸을 고치면 그 줄에 바로 / [새 줄]·[지우기]·[▲]·[▼]
;  - 0.6.0 UI/UX S2 (사용자 선택 2026-11-07): 표 맨 앞에 보이기만 하는 열 (제품매핑 '#' 1, 2 … / 증상 'F키' F1, F2 … - SettingsLvKey)
;    -> 데이터 칸 k(1~n)는 표의 k+1번째 열 (아래 Lv 함수 여섯 곳이 모두 +1 - SettingsLvFill·Show·Change·Add·Move·Rows / 시험 t12 12절 왕복)
;    · 번호 열은 넣기·지우기·옮기기 뒤 다시 매김 (SettingsLvRenum) / 저장 값에는 들어가지 않음 (SettingsLvRows는 2번째 열부터)
;    · 버튼 줄 오른쪽 회색 글: 제품매핑 '고른 줄 n / 전체 m' · 증상 'n개 / 최대 11개' (SettingsCountText - SettingsLvShow가 고칠 때마다)
;    · 한도에 닿아도 [새 줄]은 끄지 않음 - 누르면 지금 툴팁 (검증 반대 의견: 끄면 그 툴팁을 볼 수 없음)
;  - 0.6.0 UI/UX S12: 표를 두 번 누르면 첫 편집 칸으로 (SettingsFocusEdit)
SettingsListBuild(g, sec, cols, widths, rows, maxN) {
    n := cols.Length
    hdr := [(sec == "증상목록") ? (KeyTbl.def ? "F키" : "키") : "#"]   ; S2 번호 열 머리 + 데이터 열 머리 (0.10.0: 키를 바꾸면 "키")
    for col in cols
        hdr.Push(col)
    lv := g.Add("ListView", "x22 y40 w836 h334 -Multi Grid NoSortHdr", hdr)   ; (0.6.0 여백 줄임: y44 h380 -> y40 h334 - 아래 칸·단추·안내 자리는 SettingsBuild 머리 주석)
    lv.ModifyCol(1, 50)   ; 번호 열 (S2)
    for w in widths
        lv.ModifyCol(A_Index + 1, w)
    le := { sec: sec, lv: lv, eds: [], n: n, max: maxN, cnt: "" }
    SetWin.le[sec] := le
    lv.OnEvent("ItemSelect", SettingsLvSelect.Bind(sec))
    lv.OnEvent("DoubleClick", (*) => SettingsFocusEdit(le.eds[1]))   ; S12
    x := 22
    for col in cols {
        i := A_Index
        isPos := (n == 4 && i >= 3)   ; 제품(중)·제품(소) 위치 = 숫자 칸
        w := isPos ? 100 : (n == 4 ? 250 : 400)
        g.Add("Text", "x" x " y380 w" (w + (isPos ? 20 : 10)), col)   ; (0.6.0 배치 시험: 이름 칸이 다음 칸과 겹치지 않게 - 예전 w + 20)
        ed := g.Add("Edit", "x" x " y398 w" w (isPos ? " Number" : ""))
        if (isPos)
            g.Add("UpDown", "Range1-99 0x80", 1)
        ed.OnEvent("Change", SettingsLvChange.Bind(sec, i))
        le.eds.Push(ed)
        x += w + (isPos ? 30 : 10)
    }
    g.Add("Button", "x22 y428 w100 h30", "새 줄").OnEvent("Click", SettingsLvAdd.Bind(sec))   ; (0.6.0 디자인 A: 단추 h28 -> h30)
    g.Add("Button", "x128 y428 w100 h30", "지우기").OnEvent("Click", SettingsLvDel.Bind(sec))
    g.Add("Button", "x234 y428 w100 h30", "▲ 위로").OnEvent("Click", SettingsLvMove.Bind(sec, -1))
    g.Add("Button", "x340 y428 w100 h30", "▼ 아래로").OnEvent("Click", SettingsLvMove.Bind(sec, 1))
    g.SetFont("s9 c" UiCol.SetHint)   ; S2 ②: 개수 글 (안내 글과 같은 회색)
    le.cnt := g.Add("Text", "x458 y434 w400 h20 Right", "")
    g.SetFont("s10 norm cDefault")
    SettingsLvFill(le, rows)
}

; [번호 열 글] 0.6.0 UI/UX S2 - 증상은 'F1'…(단축키 = 목록 차례, 사용자 Q6) / 제품매핑은 '1'… (검사 오류 'n번째 줄'과 같은 번호 - 순수 함수, t12)
SettingsLvKey(sec, i) => (sec == "증상목록") ? KeyPopLab(i) : String(i)   ; (0.10.0: 증상은 i번 팝업 번호 키 이름 - 기본 F1~F11)

; [개수 글] 0.6.0 UI/UX S2 - sel: 고른 줄(0 = 없음) / total: 전체 줄 / max: 한도 (순수 함수 - t12)
;  - 증상목록·이력셋: 'n개 / 최대 k개' / 제품매핑: '고른 줄 n / 전체 m' (고른 줄 없으면 '전체 m줄')
SettingsCountText(sec, sel, total, max) {
    if (sec == "증상목록" || sec == "이력셋")
        return total "개 / 최대 " max "개"
    return sel ? "고른 줄 " sel " / 전체 " total : "전체 " total "줄"
}

; [번호 열 다시 매김] 넣기·지우기 뒤 (옮기기는 데이터 칸만 바꿔 번호가 그대로)
SettingsLvRenum(le) {
    Loop le.lv.GetCount()
        le.lv.Modify(A_Index, "Col1", SettingsLvKey(le.sec, A_Index))
}

; [표 채우기] 줄 배열 -> 표 (첫 줄 고름) - 0.6.0 S2: 맨 앞 번호 열 + 데이터 칸
SettingsLvFill(le, rows) {
    was := SetWin.filling
    SetWin.filling := true
    try {
        le.lv.Delete()
        for r in rows {
            f := [SettingsLvKey(le.sec, A_Index)]
            Loop le.n
                f.Push((A_Index <= r.Length) ? String(r[A_Index]) : "")
            le.lv.Add(, f*)
        }
        if (le.lv.GetCount())
            le.lv.Modify(1, "Select Focus Vis")
    } finally SetWin.filling := was
    SettingsLvShow(le)
}

; [고른 줄 -> 아래 칸] (고른 줄이 없으면 칸을 비우고 끔) - 0.6.0 S2: 데이터 칸 k = 표 k+1번째 열 / 개수 글도 여기서
SettingsLvShow(le) {
    row := le.lv.GetNext(0)
    was := SetWin.filling
    SetWin.filling := true
    try {
        for ed in le.eds {
            ed.Value := row ? le.lv.GetText(row, A_Index + 1) : ""
            ed.Enabled := row ? true : false
        }
        if (le.HasOwnProp("cnt") && IsObject(le.cnt))
            le.cnt.Value := SettingsCountText(le.sec, row, le.lv.GetCount(), le.max)
    } finally SetWin.filling := was
}

;  - 0.6.0 점검 v60-g3: 선택이 풀릴 때(표 빈 곳을 누름)도 부름 -> 고른 줄이 없으면 아래 칸을 비우고 끔 (고친 글이 어느 줄에도 안 들어가는 길 막기)
SettingsLvSelect(sec, lv, item, selected) {
    if (SetWin.filling || !SetWin.le.Has(sec))
        return
    SettingsLvShow(SetWin.le[sec])
}

; [아래 칸 고침 -> 그 줄에 바로] col: 데이터 칸 번호 (표 열은 col+1 - S2)
SettingsLvChange(sec, col, ctrl, *) {
    if (SetWin.filling || !SetWin.le.Has(sec))
        return
    le := SetWin.le[sec]
    if (row := le.lv.GetNext(0))
        le.lv.Modify(row, "Col" (col + 1), ctrl.Value)
}

SettingsLvAdd(sec, *) {
    le := SetWin.le[sec]
    if (le.lv.GetCount() >= le.max) {
        SettingsNote((sec == "증상목록") ? "⚠️ 증상은 11개까지 (F1~F11)" : "⚠️ 더 넣을 수 없음 (" le.max "줄까지)", 2000)
        return
    }
    was := SetWin.filling
    SetWin.filling := true
    try {
        key := SettingsLvKey(sec, le.lv.GetCount() + 1)   ; S2: 맨 끝 줄 번호
        row := (le.n == 4) ? le.lv.Add(, key, "", "", "1", "1") : le.lv.Add(, key, "", "")
        le.lv.Modify(0, "-Select")
        le.lv.Modify(row, "Select Focus Vis")
    } finally SetWin.filling := was
    SettingsLvShow(le)
    try le.eds[1].Focus()
}

; [지우기] 0.6.0 UI/UX S4 (사용자 선택 2026-11-07): 고른 줄에 글이 있으면 설정 창 위 확인창으로 묻고 지움 (기본 단추 '아니요')
;  - 빈 새 줄(이름·검색 칸이 모두 빔 - 위치 숫자 칸은 보지 않음, SettingsRowBlank)은 묻지 않고 지움
SettingsLvDel(sec, *) {
    le := SetWin.le[sec]
    if !(row := le.lv.GetNext(0))
        return
    vals := []
    Loop le.n
        vals.Push(le.lv.GetText(row, A_Index + 1))
    if !SettingsRowBlank(vals, le.n) {
        nm := FitOneLine(vals[1], 20)
        where := (sec == "증상목록") ? "[증상] F" row " 줄" : "[제품매핑] " row "번째 줄"
        if (SettingsMsg(where ((nm != "") ? " '" nm "'" : "") "을(를) 지울까요?`n([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
            return
    }
    was := SetWin.filling
    SetWin.filling := true
    try {
        le.lv.Delete(row)
        SettingsLvRenum(le)   ; S2: 아래 줄 번호가 한 칸씩 당겨짐
        if (n := le.lv.GetCount())
            le.lv.Modify(Min(row, n), "Select Focus Vis")
    } finally SetWin.filling := was
    SettingsLvShow(le)
}

; [빈 줄인지] 0.6.0 UI/UX S4 - 데이터 칸 vals 가운데 글 칸(제품매핑은 1·2번째 - 3·4번째 위치 숫자는 새 줄 기본 '1'이라 보지 않음)이 모두 비면 true (순수 함수 - t12)
SettingsRowBlank(vals, n) {
    for v in vals {
        if (n == 4 && A_Index >= 3)
            continue
        if (Trim(String(v)) != "")
            return false
    }
    return true
}

; [줄 옮기기] d: -1 위로 / 1 아래로 (데이터 칸만 바꿈 - 맨 앞 번호 열은 자리 번호 그대로, S2)
SettingsLvMove(sec, d, *) {
    le := SetWin.le[sec]
    if !(row := le.lv.GetNext(0))
        return
    to := row + d
    if (to < 1 || to > le.lv.GetCount())
        return
    a := [], b := []
    Loop le.n
        a.Push(le.lv.GetText(row, A_Index + 1)), b.Push(le.lv.GetText(to, A_Index + 1))
    was := SetWin.filling
    SetWin.filling := true
    try {
        Loop le.n
            le.lv.Modify(row, "Col" (A_Index + 1), b[A_Index]), le.lv.Modify(to, "Col" (A_Index + 1), a[A_Index])
        le.lv.Modify(0, "-Select")
        le.lv.Modify(to, "Select Focus Vis")
    } finally SetWin.filling := was
    SettingsLvShow(le)
}

; [표 -> 줄 배열] 데이터 칸만 (표 2번째 열부터 - 맨 앞 번호 열은 빼고, S2)
SettingsLvRows(le) {
    rows := []
    Loop le.lv.GetCount() {
        i := A_Index, r := []
        Loop le.n
            r.Push(le.lv.GetText(i, A_Index + 1))
        rows.Push(r)
    }
    return rows
}

; [편집 칸으로] 0.6.0 UI/UX S12·S1 - 칸에 커서 (selAll: 글 전체 선택 EM_SETSEL 0,-1 - 새 항목 제목·검사 오류 칸) / 꺼진 칸·없는 칸은 조용히 넘김
SettingsFocusEdit(ctl, selAll := false) {
    try {
        if !ctl.Enabled
            return
        ctl.Focus()
        if (selAll)
            SendMessage(0x00B1, 0, -1, ctl)   ; EM_SETSEL
    }
}

; ---------- 이력셋 탭 ----------
; (0.6.0 전반 점검 G10: SettingsOneLine을 빼고 라이브러리 FitOneLine(s, n)을 바로 씀 - 줄바꿈·탭 정리가 같아 결과 글도 같음)

; [목록 다시 그림] '[F1] 제목' 줄 + 고른 줄 내용
SettingsHistFill() {
    lv := SetWin.c["h_lv"]
    was := SetWin.filling
    SetWin.filling := true
    try {
        lv.Delete()
        for r in SetWin.hist
            lv.Add(, "[" KeyPopLab(A_Index) "] " FitOneLine(r[1], 40))   ; (0.10.0: 팝업 번호 키 이름 - 기본 F1~F12)
    } finally SetWin.filling := was
    n := SetWin.hist.Length
    SetWin.histSel := n ? Min(Max(SetWin.histSel, 1), n) : 0
    SettingsHistShow()
}

SettingsHistShow() {
    c := SetWin.c, i := SetWin.histSel
    was := SetWin.filling
    SetWin.filling := true
    try {
        if (i) {
            c["h_lv"].Modify(0, "-Select")
            c["h_lv"].Modify(i, "Select Focus Vis")
        }
        c["h_title"].Value := i ? SetWin.hist[i][1] : ""
        c["h_body"].Value := i ? SetWin.hist[i][2] : ""
        c["h_title"].Enabled := c["h_body"].Enabled := i ? true : false
        if c.Has("h_cnt")   ; 0.6.0 UI/UX S2 ②: 'n개 / 최대 12개'
            c["h_cnt"].Value := SettingsCountText("이력셋", i, SetWin.hist.Length, 12)
    } finally SetWin.filling := was
}

SettingsHistSelect(lv, item, selected) {
    if (SetWin.filling || !selected)
        return
    SetWin.histSel := item
    SettingsHistShow()
}

; [제목·내용 고침] which: 1 제목 / 2 내용 -> 그 항목에 바로 (제목은 목록 줄 글도)
SettingsHistEdit(which, ctrl, *) {
    if (SetWin.filling || !(i := SetWin.histSel))
        return
    SetWin.hist[i][which] := ctrl.Value
    if (which == 1)
        SetWin.c["h_lv"].Modify(i, , "[" KeyPopLab(i) "] " FitOneLine(ctrl.Value, 40))   ; (0.10.0: 팝업 번호 키 이름)
}

SettingsHistAdd(*) {
    if (SetWin.hist.Length >= 12) {
        SettingsNote("⚠️ 이력셋은 12개까지 (F1~F12)", 2000)
        return
    }
    SetWin.hist.Push(["새 이력셋", ""])
    SetWin.histSel := SetWin.hist.Length
    SettingsHistFill()
    SettingsFocusEdit(SetWin.c["h_title"], true)   ; 0.6.0 UI/UX S12: 제목 '새 이력셋'을 전체 선택 (바로 치면 바뀜 - 예전엔 글이 덧붙음)
}

; [지우기] 0.6.0 UI/UX S4 (사용자 선택 2026-11-07): 빈 새 항목(제목 빔·'새 이력셋' + 내용 빔)이 아니면 확인창으로 묻고 지움 (기본 단추 '아니요')
SettingsHistDel(*) {
    if !(i := SetWin.histSel)
        return
    r := SetWin.hist[i], t := Trim(r[1])
    if !((t == "" || t == "새 이력셋") && Trim(r[2], " `t`r`n") == "") {
        if (SettingsMsg("[" KeyPopLab(i) "] " ((t != "") ? FitOneLine(t, 20) : "(제목 없음)") "을(를) 지울까요?`n([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
            return
    }
    SetWin.hist.RemoveAt(i)
    SettingsHistFill()
}

SettingsHistMove(d, *) {
    i := SetWin.histSel, to := i + d
    if (!i || to < 1 || to > SetWin.hist.Length)
        return
    t := SetWin.hist[i], SetWin.hist[i] := SetWin.hist[to], SetWin.hist[to] := t
    SetWin.histSel := to
    SettingsHistFill()
}

; ---------- 발송문구 탭 ----------
SettingsSendShow() {
    static labels := ["제목 (발송업무 '제목' 칸 - 한 줄)", "내용 (발송업무 '내용' 칸)", "납부방법 변경 줄 (F3 팝업 [F2]·[F4] - 본문 첫 줄 뒤에 들어가는 한 줄)"]
    c := SetWin.c, i := SetWin.sendSel
    was := SetWin.filling
    SetWin.filling := true
    try {
        c["s_lv"].Modify(0, "-Select")
        c["s_lv"].Modify(i, "Select Focus")
        c["s_label"].Value := KeyText(labels[i])   ; (0.10.0 재점검 rt-1: 같은 탭 안내 글처럼 지금 키 이름 - 'F3 팝업 [F2]·[F4]')
        c["s_edit"].Value := (i == 1) ? SetWin.send.title : (i == 2) ? SetWin.send.body : SetWin.send.pay
    } finally SetWin.filling := was
}

SettingsSendSelect(lv, item, selected) {
    if (SetWin.filling || !selected)
        return
    SetWin.sendSel := item
    SettingsSendShow()
}

SettingsSendEdit(ctrl, *) {
    if SetWin.filling
        return
    switch SetWin.sendSel {
        case 1: SetWin.send.title := ctrl.Value
        case 2: SetWin.send.body := ctrl.Value
        case 3: SetWin.send.pay := ctrl.Value
    }
}

; ---------- 화면 탭 미리 보기 ----------
; [투명도 슬라이더] 움직이는 동안에도 바로 HUD 투명도 (저장은 [저장] 때)
SettingsAlphaSlide(ctrl, info) {
    global HudAlpha, HudGui
    v := ctrl.Value
    try SetWin.c["alphaN"].Value := SettingsAlphaText(v)   ; (0.6.0 S9 ③ '진하기 n%')
    if (v != HudAlpha) {
        HudAlpha := v
        if (HudGui != "")
            try WinSetTransparent(HudAlpha, HudGui.Hwnd)   ; 순수 HWND - F8로 숨긴 HUD에도 (다시 보일 때 SetHudVisible이 같은 값)
    }
}

; [글자 크기·너비 슬라이더] 끄는 동안(info 5)은 숫자만 / 놓음·키·휠이면 마지막 움직임 0.15초 뒤 한 번 적용 (깜빡임 없게 - 0.3.0과 같음)
SettingsFontSlide(ctrl, info) {
    try SetWin.c["fontN"].Value := ctrl.Value
    if (info != 5)
        SetTimer(SettingsLookApply, -150)
}

SettingsPctSlide(ctrl, info) {
    v := HudSnapPct(ctrl.Value)
    try SetWin.c["pctN"].Value := v "%"
    if (info != 5) {
        if (ctrl.Value != v)
            try ctrl.Value := v
        SetTimer(SettingsLookApply, -150)
    }
}

SettingsPopupSlide(ctrl, info) {
    try SetWin.c["popupN"].Value := SettingsAlphaText(ctrl.Value)
}

; [HUD 크기 미리 보기] 슬라이더 값으로 HUD 크기를 바꿈 (HudApplySize - 저장은 [저장] 때)
;  - 0.3.0 점검 settings-2: HUD가 있는 모니터 작업 영역 너비 안에 드는 가장 큰 5 단위 배율까지만 (넘으면 낮추고 슬라이더·숫자에도)
SettingsLookApply() {
    if (SetWin.gui == "")
        return
    font := 0, pct := 0
    try font := SetWin.c["font"].Value, pct := HudSnapPct(SetWin.c["pct"].Value)
    if (font < 8 || font > 24 || !pct)
        return
    maxPct := HudScreenMaxPct(font)
    if (maxPct && pct > maxPct) {
        pct := maxPct
        try SetWin.c["pct"].Value := pct
        try SetWin.c["pctN"].Value := pct "%"
        SettingsNote("⚠️ HUD 너비는 화면 너비까지만 (" pct "%)", 2000)
        try Log("HUD  너비 화면 너비까지만 -> " pct "%")
    }
    HudApplySize(font, pct)
}

; [고급 펼치기·접기] 동작 탭
SettingsAdvToggle(*) {
    SetWin.advOn := !SetWin.advOn
    for ctl in SetWin.adv
        try ctl.Visible := SetWin.advOn
    try SetWin.c["advBtn"].Text := SetWin.advOn ? "▾ 고급 설정 접기" : "▸ 고급 설정 펼치기"
}

; [탭 바뀜] 창 등록 탭이면 [이 탭 기본값으로]를 끄고 등록 상태를 새로
SettingsTabChanged(*) {
    if (SetWin.gui == "")
        return
    t := 0
    try t := SetWin.c["tab"].Value
    try SetWin.c["def"].Enabled := (t != 7)
    if (t == 7)
        SettingsRegShow()
}

SettingsTabName(t) {
    static names := ["화면", "동작", "제품매핑", "증상", "이력셋", "발송문구", "창 등록", "단축키"]   ; (0.10.0: 단축키)
    return (t >= 1 && t <= names.Length) ? names[t] : ""
}

; [이 탭 기본값으로] 지금 탭의 칸만 기본값으로 (파일은 [저장] 때 - 기본값과 같은 구역은 그때 지움)
;  - 0.6.0 UI/UX S4 (사용자 선택 2026-11-07): 바꾸기 전에 설정 창 위 확인창으로 묻기 (기본 단추 '아니요' - 직접 쓴 이력셋 글 등을 한 번에 잃지 않게)
SettingsTabDefault(*) {
    global HudAlphaDef, HudFontSize
    c := SetWin.c
    t := c["tab"].Value
    if (t == 7)
        return
    if (SettingsMsg("[" SettingsTabName(t) "] 탭을 기본값으로 바꿀까요?`n지금 칸의 값이 기본값으로 바뀝니다 ([저장]하기 전이면 창의 [취소]로 연 때 값으로 돌아갈 수 있습니다)", "YesNo Icon? Default2") != "Yes")
        return
    SetWin.filling := true
    try {
        switch t {
            case 1:
                c["alpha"].Value := HudAlphaDef, c["alphaN"].Value := SettingsAlphaText(HudAlphaDef)
                c["font"].Value := HudFontSize, c["fontN"].Value := HudFontSize
                c["pct"].Value := 100, c["pctN"].Value := "100%"
                c["ct"].Value := 0
                SettingsSetOpt("팝업투명도")
                c["popupN"].Value := SettingsAlphaText(c["o_팝업투명도"].Value)
            case 2:
                for s in OptionSpecs()   ; 0.6.0 점검 v60-g5 (사용자 2026-11-06 '상담사 이름은 남김'): 상담사 칸은 건드리지 않음
                    if (SettingsOptTab(s.key) == 2 && s.key != "상담사")
                        SettingsSetOpt(s.key)
            case 3:
                SettingsLvFill(SetWin.le["제품매핑"], SettingsDefault("제품매핑"))
            case 4:
                SettingsLvFill(SetWin.le["증상목록"], SettingsDefault("증상목록"))
            case 5:
                SetWin.hist := SettingsDefault("이력셋"), SetWin.histSel := 1
                SettingsHistFill()
                SettingsSetOpt("재통화문구")   ; (0.10.0 재통화 문구도 기본값으로)
            case 6:
                d := SettingsDefault("발송문구")
                SetWin.send := { title: d.title, body: d.body, pay: OptionValue(Map(), "납부방법줄") }
                SettingsSendShow()
            case 8:   ; 0.10.0 단축키 - 모든 기능 키·팝업 번호 키를 기본 키로
                for s in OptionSpecs()
                    if (s.kind == "key")
                        SettingsSetOpt(s.key)
        }
    } finally SetWin.filling := false
    if (t == 1) {   ; 미리 보기도 기본 모양으로
        SettingsAlphaSlide(c["alpha"], 4)
        SettingsLookApply()
    }
    SettingsNote("ℹ️ [" SettingsTabName(t) "] 탭을 기본값으로 - [저장]해야 남음", 2500)
}

; [투명도 숫자 글] 0.6.0 UI/UX S9 ③ - 60~255 숫자 옆에 진하기 % (alpha / 255 - 225 -> '225 (진하기 88%)', 순수 함수 - t12)
SettingsAlphaText(v) {
    try return v " (진하기 " Round(Integer(v) / 255 * 100) "%)"
    return String(v)
}

; ---------- 단축키 탭 (0.10.0) ----------
; [보조키 칸 글] KeyModList 화면 글 ('없음'·'Ctrl'…)
SettingsKeyModTexts() {
    arr := []
    for m in KeyModList()
        arr.Push(m[1])
    return arr
}
; [키 칸 글] 그 기능이 고를 수 있는 바탕 키의 화면 이름 (KeyChoices 차례 - 'F1'·'Q'·'`'·'Esc'·'1'·'Num1')
SettingsKeyBaseTexts(id) {
    arr := []
    for b in KeyChoices(id)
        arr.Push(KeyBaseLabel(b))
    return arr
}
; [옵션 키 -> 명세] '키_…' -> OptionSpecs 줄 (없으면 "")
SettingsKeySpec(optKey) {
    for s in OptionSpecs()
        if (s.key == optKey)
            return s
    return ""
}
; [칸에 키 보이기] 키 글자 -> 보조키 칸·키 칸 고름 (목록에 없는 키면 그 기능의 기본 키)
SettingsKeyShow(optKey, spec) {
    c := SetWin.c, s := SettingsKeySpec(optKey)
    if !IsObject(s) || !c.Has("o_" optKey)
        return
    p := KeySpecParse(String(spec))
    if !KeySpecOk(s.act, String(spec))
        p := KeySpecParse(s.def)
    if c.Has("m_" optKey) {
        for m in KeyModList()
            if (m[2] == p.mod)
                c["m_" optKey].Value := A_Index
    }
    for b in KeyChoices(s.act)
        if (b == p.key)
            c["o_" optKey].Value := A_Index
}
; [칸 -> 키 글자] 보조키 칸 + 키 칸 (고른 것이 없으면 그 기능의 기본 키 조각)
SettingsKeyCollect(s) {
    c := SetWin.c, d := KeySpecParse(s.def)
    mod := d.mod
    if c.Has("m_" s.key) {
        i := c["m_" s.key].Value, mods := KeyModList()
        mod := (i >= 1 && i <= mods.Length) ? mods[i][2] : d.mod
    } else
        mod := ""
    i := c["o_" s.key].Value, ch := KeyChoices(s.act)
    return mod ((i >= 1 && i <= ch.Length) ? ch[i] : d.key)
}
; [팝업 번호 키 한 벌로] 1 = F1~F12 / 2 = 숫자 1~9·0·-·= (12번까지 - 키보드 윗줄 차례) - 칸만 바꿈, [저장]해야 남음
SettingsKeyPopSet(which, *) {
    static sets := [["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"], ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]]
    if (SetWin.gui == "")
        return
    Loop 12
        SettingsKeyShow("키_팝업" A_Index, sets[which][A_Index])
    SettingsNote("ℹ️ 팝업 번호 키를 " ((which == 1) ? "F1~F12" : "숫자 1~0·-·=") "로 - [저장]해야 남음", 2500, true)
}

; [옵션 칸 하나를 기본값으로] (칸이 없는 키 - 실사용판 로그 칸 등 - 는 건너뜀)
;  - 0.10.0: 단축키('키_…')는 보조키·키 칸을 기본 키로 (SettingsKeyShow)
SettingsSetOpt(key) {
    c := SetWin.c
    if !c.Has("o_" key)
        return
    if (SubStr(key, 1, 2) == "키_") {
        if IsObject(s := SettingsKeySpec(key))
            SettingsKeyShow(key, s.def)
        return
    }
    v := OptionValue(Map(), key)
    for s in OptionSpecs()
        if (s.key == key)
            v := (s.kind == "onoff") ? (v ? 1 : 0) : (s.kind == "dec") ? SettingsDecText(v) : v
    c["o_" key].Value := v
}

; [고급 칸인지] 0.6.0 점검 v60-g1 - 동작 탭 [▸ 고급]에 접혀 있는 키 (검사에 걸리면 [저장]이 고급을 펼침)
SettingsOptAdv(key) => (key == "대기배율" || key == "재확인초" || key == "로그보관일" || key == "로그" || key == "단계기록")

; [옵션 키 -> 탭] 팝업투명도 = 화면 / 납부방법줄 = 발송문구 / 나머지 = 동작
SettingsOptTab(key) => (key == "팝업투명도") ? 1 : (key == "납부방법줄") ? 6 : (key == "재통화문구") ? 5 : (SubStr(key, 1, 2) == "키_") ? 8 : 2   ; (0.10.0: 단축키 '키_…' = 단축키 탭)

; [옵션 키 -> 화면 이름] (검사 확인창용)
SettingsOptName(key) {
    if (SubStr(key, 1, 2) == "키_" && IsObject(s := SettingsKeySpec(key)))   ; 0.10.0 단축키 ('F2 작업'·'팝업 3번')
        return KeyShortName(s.act)
    switch key {
        case "팝업투명도": return "선택 팝업 투명도"
        case "추천대기초": return "추천 창 기다림"

        case "로그보관일": return "로그 보관일"   ;@실사용 빼기
        case "대기배율":   return "대기 배율"
        case "재확인초":   return "직전 고객 재확인"
        case "처리결과":   return KeyText("F3 처리결과")   ; (0.10.0 점검 txt-8: 동작 탭 이름표와 같은 이름)
        case "같은키간격": return "같은 F키 두 번 막기 간격"
        case "상담사":     return "상담사 이름"
        case "납부방법줄": return "납부방법 변경 줄"
        case "재통화문구": return "재통화 문구"   ; (0.10.0)
    }
    return key
}

; ---------- 창 등록 탭 ----------
;  - 0.9.0 (사용자 2026-11-10): CSMS 창 줄(r_csms - CsmsRegHwnd: 창이 있고 크롬일 때만 등록됨) / 미등록은 필수가 아니라 회색 '– 미등록 - 2번 탭으로 씀 …'
SettingsRegShow() {
    global TargetChromeHwnd, SoftphoneChromeHwnd
    if (SetWin.gui == "")
        return
    for k, h in Map("r_main", TargetChromeHwnd, "r_soft", SoftphoneChromeHwnd, "r_csms", CsmsRegHwnd()) {
        opt := (k == "r_csms" && !h)
        txt := opt ? "– 미등록 - 2번 탭으로 씀 (따로 띄운 CSMS 창이면 [다시 등록])" : SettingsRegText(h)
        try {
            SetWin.c[k].SetFont("c" ((SubStr(txt, 1, 1) == "✓") ? UiCol.SetRegOk : opt ? UiCol.SetHint : UiCol.SetRegNo))   ; 0.6.0 UI/UX S8 ④: 색과 기호를 함께 (색약도 구분)
            SetWin.c[k].Value := txt
        }
    }
}

; [등록 상태 글] 등록됨 + 창 제목 앞 30자 / 미등록 (화면에만 - 로그에 남기지 않음)
;  - 0.6.0 UI/UX S8 ④ (사용자 선택 2026-11-07): '✓ 등록됨 - 제목' / '✗ 미등록 - [다시 등록]을 눌러 주세요' (글자색은 SettingsRegShow - 초록·빨강)
SettingsRegText(hwnd) {
    if !(hwnd && WinExist("ahk_id " hwnd))
        return "✗ 미등록 - [다시 등록]을 눌러 주세요"
    title := ""
    try title := WinGetTitle("ahk_id " hwnd)
    return "✓ 등록됨 - " FitOneLine(title, 30)
}

; [다시 등록] 30초 안에 크롬 창을 누르면 그 창을 그 역할로 등록 (RegisterLockedWindow - 바로 저장)
;  - 0.6.0 점검 v60-x4 (사용자 2026-11-06 '직접 누른 창만'): 작업·팝업이 끝난 직후 앞에 있던 창(HK가 앞으로 가져온 창)은 '이미 본 창'으로 건너뜀
;    (앞 창이 다른 창으로 바뀌면 풀림 - 그 뒤 다시 누르면 받음) / 다른 역할로 이미 등록된 창이면 등록하지 않고 툴팁
SettingsRegStart(kind) {
    SetWin.reg := { kind: kind, tick: A_TickCount, busy: false, skip: 0 }
    SettingsNote("ℹ️ 등록할 크롬 창을 누르세요 (30초)", 3000)
    SetTimer(SettingsRegTick, 250)   ; (0.12.0 '모니터링 0.5초'에서 뺌: 크롬을 읽지 않고 앞 창만 보는 가벼운 확인 - [다시 등록] 뒤 30초 동안만, 누른 창이 바로 받아지게 0.25초 그대로)
}

SettingsRegTick() {
    global IsMacroRunning, IsConfirming, TargetChromeHwnd, SoftphoneChromeHwnd, CsmsChromeHwnd
    r := SetWin.reg
    if (!IsObject(r) || SetWin.gui == "") {
        SetTimer(SettingsRegTick, 0)
        SetWin.reg := ""
        return
    }
    if (A_TickCount - r.tick > 30000) {
        SetTimer(SettingsRegTick, 0)
        SetWin.reg := ""
        SettingsNote("❌ 등록 안 함 (30초 지남)", 2000)
        return
    }
    if (IsMacroRunning || IsConfirming || PopupManager.IsOpen) {
        r.busy := true
        return
    }
    act := WinActive("A")
    if (r.busy) {   ; 작업·팝업이 막 끝남 -> 지금 앞 창은 HK가 앞으로 가져온 창일 수 있음 (직접 누른 창이 아님)
        r.busy := false, r.skip := act
        return
    }
    if (r.skip && act != r.skip)
        r.skip := 0
    hwnd := WinActive("ahk_group SfBrowser")
    if (!hwnd || hwnd == SetWin.gui.Hwnd || hwnd == r.skip)
        return
    ; 다른 역할로 이미 등록된 창인지 (0.9.0: 세 역할 - 메인 상담창·소프트폰·CSMS 창 중 이 역할이 아닌 것)
    other := 0, otherName := ""
    for k, h in Map("main", TargetChromeHwnd, "softphone", SoftphoneChromeHwnd, "csms", CsmsChromeHwnd)
        if (k != r.kind && h && hwnd == h)
            other := h, otherName := SettingsRegKindName(k)
    if (other && hwnd == other) {   ; 다른 역할로 이미 등록된 창 -> 등록하지 않음 (그 역할이 지워지지 않게)
        r.skip := hwnd
        SettingsNote("⚠️ 이 창은 이미 " otherName "으로 등록됨 - 역할을 바꾸려면 그 창에서 Alt+Q", 2500)   ; (확인 점검 z60-r3: 두 창 역할이 서로 바뀐 때 고치는 길)
        return
    }
    SetTimer(SettingsRegTick, 0)
    SetWin.reg := ""
    RegisterLockedWindow(hwnd, r.kind)   ; 툴팁 '등록 완료' + 상태 저장 (Alt+Q와 같음)
    try Log("SET  설정 창 다시 등록 (" SettingsRegKindName(r.kind) ")")
    SettingsRegShow()
}

; [역할 이름] 설정 창 안내·로그용 (예전 글 그대로 '메인 상담창'·'소프트폰' + 0.9.0 'CSMS 창')
SettingsRegKindName(kind) => (kind == "main") ? "메인 상담창" : (kind == "csms") ? "CSMS 창" : "소프트폰"

; ---------- 값 모으기·검사·저장·닫기 ----------
; [칸 값 모으기] -> state (SettingsPlan·SettingsCheck가 받는 모양)
SettingsCollect() {
    c := SetWin.c
    opt := Map()
    for s in OptionSpecs() {
        if (s.key == "납부방법줄") {
            opt[s.key] := SetWin.send.pay
            continue
        }
        if !c.Has("o_" s.key)
            continue
        if (s.kind == "key") {   ; 0.10.0 단축키: 보조키 칸 + 키 칸 -> 키 글자
            opt[s.key] := SettingsKeyCollect(s)
            continue
        }
        v := c["o_" s.key].Value
        opt[s.key] := (s.kind == "onoff") ? (v ? true : false) : v
    }
    rows := Map()
    rows["제품매핑"] := SettingsLvRows(SetWin.le["제품매핑"])
    rows["증상목록"] := SettingsLvRows(SetWin.le["증상목록"])
    h := []
    for r in SetWin.hist
        h.Push([r[1], r[2]])
    rows["이력셋"] := h
    return { opt: opt, hud: { alpha: c["alpha"].Value, font: c["font"].Value, pct: HudSnapPct(c["pct"].Value), ct: c["ct"].Value ? true : false }
           , rows: rows, send: { title: SetWin.send.title, body: SetWin.send.body } }
}

; [값 표시 글] 저장 계획을 글 하나로 (연 때와 같은지 비교 - 바뀐 것이 있으면 [취소] 때 물음)
SettingsSig(st) {
    s := ""
    for op in SettingsPlan(st)
        s .= op.sec "|" (op.HasOwnProp("key") ? op.key "=" op.val : op.HasOwnProp("del") ? "-" : op.pairs) "`n"
    return s
}

; [검사] state -> 틀린 것 [{ tab, msg, adv, at }] (빈 배열 = 저장해도 됨 - 순수 함수, t12)
;  - 0.6.0 UI/UX S1 (사용자 선택 2026-11-07): at = 고칠 칸 (0 = 탭만) - { kind: 'opt', key } 옵션 칸 / { kind: 'row', sec, row, col } 표 줄·아래 칸 / { kind: 'hist', i } 이력셋 제목 / { kind: 'send', i } 발송 항목 (1 제목·2 내용·3 납부 줄) -> SettingsGoErr가 그 칸으로
;  - 숫자 범위·소수·글자 수·한 줄 / 제품매핑 1줄 이상·제품군 빈칸·같은 이름·위치 1~99 / 증상 1~11개·이름 빈칸 / 이력셋 12개까지·제목 빈칸
;    / 발송 제목·내용 빈칸·제목 한 줄 / 저장 줄 하나 3만 자까지
SettingsCheck(st) {
    static tabOf := Map("Option", 2, "Product", 3, "Symptom", 4, "History", 5, "Send", 6)
    errs := []
    F(r, k) => (k <= r.Length) ? String(r[k]) : ""
    E(tab, msg, adv := false, at := 0) => errs.Push({ tab: tab, msg: msg, adv: adv, at: at })   ; adv: 동작 탭 고급 칸 (0.6.0 점검 v60-g1 - [저장]이 고급을 펼침) / at: 0.6.0 S1 고칠 칸
    for s in OptionSpecs() {
        if !st.opt.Has(s.key)
            continue
        v := st.opt[s.key], tab := SettingsOptTab(s.key), nm := SettingsOptName(s.key), adv := SettingsOptAdv(s.key)
        at := (s.key == "납부방법줄") ? { kind: "send", i: 3 } : { kind: "opt", key: s.key }   ; 0.6.0 S1 (납부방법 변경 줄은 발송문구 탭 3번째 항목)
        t := Trim(String(v))
        switch s.kind {
            case "num":
                if (!RegExMatch(t, "^\d{1,6}$") || Integer(t) < s.min || Integer(t) > s.max)
                    E(tab, nm " - " s.min "~" s.max " 사이 숫자로", adv, at)
            case "dec":
                if (!RegExMatch(t, "^\d{1,2}(\.\d{1,2})?$") || Float(t) < s.min || Float(t) > s.max)
                    E(tab, nm " - " s.min "~" s.max " 사이 숫자로 (예: 1.5)", adv, at)
            case "name":
                if (StrLen(t) > s.maxLen)
                    E(tab, nm " - " s.maxLen "자까지", adv, at)
        }
        if (s.kind != "onoff" && RegExMatch(String(v), "[\r\n]"))
            E(tab, nm " - 한 줄로", adv, at)
    }
    ; 0.10.0 단축키 표 (고를 수 없는 키·막는 키·겹침 - KeyBindCheck / st.opt에 없는 키는 기본 키) -> 단축키 탭 그 칸
    kb := Map()
    for s in OptionSpecs()
        if (s.kind == "key")
            kb[s.act] := st.opt.Has(s.key) ? String(st.opt[s.key]) : s.def
    for ke in KeyBindCheck(kb)
        E(8, ke.msg, false, { kind: "opt", key: KeyAct(ke.id).opt })
    p := st.rows["제품매핑"]
    if (p.Length == 0)
        E(3, KeyText("제품매핑이 비어 있음 - 한 줄 이상 (비면 F2가 멈춤)"))   ; (재점검 rt-1: 지금 키 이름 - 기본값이면 같은 글)
    seen := Map(), i := 0
    for r in p {
        i++
        n := Trim(F(r, 1))
        if (n == "") {
            E(3, i "번째 줄 - 제품군이 비어 있음", , { kind: "row", sec: "제품매핑", row: i, col: 1 })
            continue
        }
        if seen.Has(n)
            E(3, i "번째 줄 - 제품군 '" FitOneLine(n, 20) "'이(가) " seen[n] "번째 줄과 같음", , { kind: "row", sec: "제품매핑", row: i, col: 1 })
        else
            seen[n] := i
        for k in [3, 4]
            if (!RegExMatch(Trim(F(r, k)), "^\d{1,2}$") || Integer(Trim(F(r, k))) < 1)
                E(3, i "번째 줄 - " ((k == 3) ? "제품(중)" : "제품(소)") " 위치는 1~99 숫자로", , { kind: "row", sec: "제품매핑", row: i, col: k })
    }
    sy := st.rows["증상목록"]
    if (sy.Length == 0)
        E(4, "증상이 비어 있음 - 한 줄 이상")
    else if (sy.Length > 11)
        E(4, KeyText("증상은 11개까지 (F1~F11)"))   ; (0.10.0: 팝업 번호 키 이름 - KeyText)
    i := 0
    for r in sy {
        i++
        if (Trim(F(r, 1)) == "")
            E(4, i "번째 줄 - 팝업 이름이 비어 있음", , { kind: "row", sec: "증상목록", row: i, col: 1 })
    }
    h := st.rows["이력셋"]
    if (h.Length > 12)
        E(5, KeyText("이력셋은 12개까지 (F1~F12)"))
    i := 0
    for r in h {
        i++
        if (Trim(F(r, 1)) == "")
            E(5, "[" KeyPopLab(i) "] 제목이 비어 있음", , { kind: "hist", i: i })   ; (0.10.0: i번 줄의 팝업 번호 키 이름 - 기본 F1~F12)
    }
    if (Trim(st.send.title) == "")
        E(6, "제목이 비어 있음", , { kind: "send", i: 1 })
    else if RegExMatch(st.send.title, "[\r\n]")
        E(6, "제목은 한 줄로", , { kind: "send", i: 1 })
    if (Trim(st.send.body, " `t`r`n") == "")
        E(6, "내용이 비어 있음", , { kind: "send", i: 2 })
    if (!errs.Length) {   ; 저장 줄 길이 (값 하나 3만 자까지 - ini 읽기 한도 아래로, 짐작)
        for op in SettingsPlan(st) {
            if !op.HasOwnProp("pairs")
                continue
            Loop Parse, op.pairs, "`n"
                if (StrLen(A_LoopField) > 30000) {
                    E(tabOf.Has(op.sec) ? tabOf[op.sec] : 2, op.what " - 글이 너무 김 (한 항목 3만 자까지)")
                    break
                }
        }
    }
    return errs
}

; [확인창] 설정 창 위에 (그동안 IsConfirming - F키 작업 막음)
;  - 0.6.0 점검 v60-g4: 끝나면 IsConfirming을 들어올 때 값으로 (다른 확인창(F2 계약번호 등)이 떠 있는 중이면 그대로 참 - 거짓으로 내려 그 창의 Esc가 비상 중지가 되던 길 막기)
SettingsMsg(msg, opt := "") {
    global IsConfirming
    was := IsConfirming
    IsConfirming := true
    try r := MsgBox(msg, "HK 설정", opt ((SetWin.gui != "") ? " Owner" SetWin.gui.Hwnd : ""))
    finally IsConfirming := was
    return IsSet(r) ? r : ""
}

; [저장] 검사 -> 저장 계획 -> 쓰고 확인 -> 바로 적용 -> 닫기 (위 머리 주석)
SettingsSave(*) {
    global IsMacroRunning, IsConfirming, SettingsGen, Configs, HudAlpha, HudFontNow, HudWidthPct
    if (SetWin.gui == "")
        return
    if (IsConfirming) {   ; 0.6.0 확인 점검 z60-r4: 안내창(F3 상담사 이름 등)·확인창이 막고 있으면 그렇게 알림 (막는 조건은 그대로)
        SettingsNote("⚠️ 안내창·확인창이 떠 있음 - 닫은 뒤 저장", 2000)
        return
    }
    if (IsMacroRunning || PopupManager.Busy || KeyQ.starting > 0 || KeyQ.list.Length) {   ; (0.6.0 점검 v60-g2: 남은 선입력 키도 - 여는 때와 같은 조건 / 전반 점검 B10: 늘 거짓이던 IsConfirming을 뺌 - 바로 위에서 돌아감)
        SettingsNote("⚠️ 작업 중 - 끝난 뒤 저장", 1500)
        return
    }
    if (PopupManager.IsOpen) {   ; 0.6.0 점검 v60-g2: 증상·이력셋 팝업이 떠 있는 동안 목록을 바꾸면 팝업에 보인 줄과 다른 증상·글이 들어감 -> 닫은 뒤 (창·고친 값 그대로)
        SettingsNote("⚠️ 팝업이 떠 있음 - 닫은 뒤 저장", 1500)
        return
    }
    SetTimer(SettingsLookApply, 0)   ; 남은 미리 보기(마지막 움직임 0.15초 뒤)를 지금
    SettingsLookApply()
    st := SettingsCollect()
    errs := SettingsCheck(st)
    if (errs.Length) {
        msg := "저장하지 않았습니다. 아래를 고친 뒤 다시 [저장]을 눌러 주세요.`n"
        for e in errs {
            if (A_Index > 6) {
                msg .= "`n - 외 " (errs.Length - 6) "건"
                break
            }
            msg .= "`n - [" SettingsTabName(e.tab) "] " e.msg
        }
        try SetWin.c["tab"].Value := errs[1].tab
        SettingsTabChanged()
        for e in errs   ; 0.6.0 점검 v60-g1: 틀린 칸이 접힌 고급 칸이면 펼침 (틀린 칸이 보이게)
            if (e.adv && !SetWin.advOn) {
                SettingsAdvToggle()
                break
            }
        SetTimer(SettingsNoteEnd, 0)                       ; (0.6.0 상태 줄: 남은 짧은 안내는 끝냄)
        SetWin.errText := SettingsErrLine(errs)            ; 0.6.0 UI/UX S1 ③: 확인창을 닫아도 아래 줄에 남김 (다시 [저장]할 때까지)
        SettingsLineSet(SetWin.errText, true)
        try Log("SET  설정 저장 안 함 - 검사 " errs.Length "건")
        SettingsMsg(msg, "Icon!")
        SettingsGoErr(errs[1])   ; 0.6.0 UI/UX S1 ②: 확인창을 닫은 뒤 첫 오류의 줄·칸으로 커서
        return
    }
    SetTimer(SettingsNoteEnd, 0)
    SetWin.errText := ""                ; S1 ③: 검사를 통과함 -> 빨간 줄 지움
    SettingsLineSet("", true)
    ops := SettingsPlan(st)
    bad := SettingsWrite(ops)
    ; 바로 적용 (파일이 기준 - 쓴 만큼): 설정 세대 +1 -> 다섯 구역 다시 읽음 / HUD 모양은 [HUD] 값으로 (미리 본 모양과 같음)
    SettingsGen += 1
    for cfg in [Configs.Option, Configs.Product, Configs.History, Configs.Symptom, Configs.Send]
        try cfg.Load()
    HudLoadLook(true)
    mine := ""
    for op in ops
        if ((op.HasOwnProp("pairs") || (op.HasOwnProp("key") && op.val != "")) && !InStr("·" mine "·", "·" op.what "·"))
            mine .= (mine != "" ? "·" : "") op.what
    try Log("SET  설정 저장 (고친 값: " ((mine != "") ? mine : "없음 - 모두 기본값") ")" (bad.Length ? " - 쓰기 실패: " SettingsJoin(bad) : ""))
    if (bad.Length) {
        SetWin.hud0 := SettingsHudNow()   ; [취소]가 파일에 들어간 모양으로 되돌리게
        SetWin.open := SettingsSig(SettingsStateNow())
        SettingsMsg("HK_config.ini에 저장하지 못한 것이 있습니다: " SettingsJoin(bad) "`n`n파일이 읽기 전용이거나 보안 프로그램이 막는지 확인해 주세요.`n창에 고친 값은 그대로 있습니다.", "Iconx")
        return
    }
    SettingsClose(false)
    kn := KeysNoteTake()   ; 0.10.0 점검 set-3: 단축키 등록 실패 안내 (바꾼 표가 실패해 기본 키로 돌림 등)
    if (TipBg.shown != "")   ; 점검 txt-7: 떠 있는 콜대기·재확인 안내를 바뀐 키 이름으로 다시 (TipBgShow가 보일 때 바꿔 끼움)
        TipBgShow()
    HudTip((kn != "") ? "⚠️ 설정 저장" kn : "✅ 설정 저장 - 바로 반영", (kn != "") ? 4000 : 1500)
}

SettingsJoin(arr) {
    s := ""
    for x in arr
        s .= (A_Index > 1 ? "·" : "") x
    return s
}

; [설정 창 안내 줄] 0.6.0 상태 줄 (사용자 선택 2026-11-07): 설정 창이 열려 있으면 짧은 안내를 아래 안내 줄(c["err"] - S1 빨간 줄과 같은 자리)에 회색으로 ms 동안
;  - 예: '⚠️ 증상은 11개까지 (F1~F11)'·'ℹ️ 등록할 크롬 창을 누르세요 (30초)'·'⚠️ 작업 중 - 끝난 뒤 저장' (예전 2번 툴팁 HudTip)
;  - ms가 지나면 S1 '저장 안 함 n건' 빨간 글(SetWin.errText - 다시 [저장]할 때까지)로, 없으면 빈 글 / 설정 창이 닫혀 있으면 HudTip (HUD 상태 줄·툴팁)
;  - 0.6.0 사용자 선택 (2026-11-07 상태 줄 점검 뒤 A2·B1 '가려지면 HUD에'): 설정 창이 앞이 아니면(크롬이 덮음 - [다시 등록] 중 등) HudTip (HUD 상태 줄 - HUD가 숨었으면 툴팁)
;    (저장·슬라이더·F키 막기·새 줄 한도·[다시 등록] 시작은 설정 창이 앞일 때라 그대로 안내 줄 / [다시 등록] 중 '이미 등록됨'·'30초 지남'이 HUD로)
SettingsNote(msg, ms := 2000, raw := false) {   ; (0.10.0: raw = 키 이름을 바꿔 끼우지 않음 - 이미 지금 키 이름이 든 글)
    if (!raw)
        msg := KeyText(msg)   ; 0.10.0: 'Alt+Q'·'(F1~F11)' 같은 키 이름을 바뀐 키로 (모두 기본값이면 그대로)
    if (SetWin.gui == "" || !SetWin.c.Has("err") || !SettingsWinFront()) {
        HudTip(msg, ms)
        return
    }
    SettingsLineSet(msg, false)
    SetTimer(SettingsNoteEnd, -ms)
}
SettingsNoteEnd() {
    if (SetWin.gui == "" || !SetWin.c.Has("err"))
        return
    SettingsLineSet(SetWin.errText, true)
}

; [아래 안내 줄 글] isErr: 빨강(UiCol.SetErr - S1 저장 안 함) / 거짓: 회색(UiCol.SetHint - 안내) - 글색은 바뀔 때만 SetFont
SettingsLineSet(text, isErr) {
    try {
        ctl := SetWin.c["err"], col := isErr ? UiCol.SetErr : UiCol.SetHint
        if (SetWin.lineCol != col) {
            ctl.SetFont("c" col)
            SetWin.lineCol := col
        }
        ctl.Value := text
    }
}

; [저장 안 함 줄] 0.6.0 UI/UX S1 ③ - 검사 결과 -> 아래 줄 빨간 글 '⚠ 저장 안 함 n건: [탭] 첫 오류' (한 줄 56자까지 - 순수 함수, t12)
SettingsErrLine(errs) => errs.Length ? FitOneLine("⚠ 저장 안 함 " errs.Length "건: [" SettingsTabName(errs[1].tab) "] " errs[1].msg, 56) : ""

; [오류 칸으로] 0.6.0 UI/UX S1 ② (사용자 선택 2026-11-07) - 검사 오류 하나(e.at - SettingsCheck)의 탭·줄·칸으로 커서를 옮김 (값은 바꾸지 않음)
;  - 옵션 칸: 그 칸 글 전체 선택 / 표: 그 줄을 골라 아래 칸 / 이력셋: 그 항목 제목 / 발송문구: 그 항목 칸 / at이 없으면 탭만 (SettingsSave가 이미 바꿈)
SettingsGoErr(e) {
    if (SetWin.gui == "" || !IsObject(e) || !e.HasOwnProp("at") || !IsObject(e.at))
        return
    c := SetWin.c, at := e.at
    try {
        switch at.kind {
            case "opt":
                if c.Has("o_" at.key)
                    SettingsFocusEdit(c["o_" at.key], true)
            case "row":
                le := SetWin.le[at.sec]
                if (at.row < 1 || at.row > le.lv.GetCount())
                    return
                was := SetWin.filling
                SetWin.filling := true
                try {
                    le.lv.Modify(0, "-Select")
                    le.lv.Modify(at.row, "Select Focus Vis")
                } finally SetWin.filling := was
                SettingsLvShow(le)
                SettingsFocusEdit(le.eds[at.col], true)
            case "hist":
                if (at.i < 1 || at.i > SetWin.hist.Length)
                    return
                SetWin.histSel := at.i
                SettingsHistShow()
                SettingsFocusEdit(c["h_title"], true)
            case "send":
                SetWin.sendSel := at.i
                SettingsSendShow()
                SettingsFocusEdit(c["s_edit"])
        }
    }
}

; [취소] 바꾼 것이 있으면 묻고, 닫으면 HUD 모양을 연 때로 되돌림 / 창 이벤트(X·Esc·[취소])는 1을 돌려줌 (창 숨기기를 하지 않음 - 닫을지는 여기서 정함)
SettingsCancelEvt(*) {
    SettingsCancel()
    return 1
}

SettingsCancel() {
    if (SetWin.gui == "")
        return
    if (SettingsSig(SettingsCollect()) != SetWin.open) {
        if (SettingsMsg("바꾼 것을 저장하지 않고 닫을까요?", "YesNo Icon? Default2") != "Yes")
            return
    }
    SettingsClose(true)
}

; [닫기] revert: HUD 모양(투명도·글자·너비)을 연 때로 / 앞에 있던 창을 다시 앞으로 (설정 창이 앞이었고·작업 중이 아니고·그 창이 있을 때)
SettingsClose(revert := false) {
    global HudAlpha, HudGui, IsMacroRunning, IsConfirming
    if (SetWin.gui == "")
        return
    SetTimer(SettingsLookApply, 0)
    SetTimer(SettingsRegTick, 0)
    SetTimer(SettingsNoteEnd, 0)   ; 0.6.0 상태 줄: 설정 창 안내 줄 타이머
    g := SetWin.gui
    if (revert && IsObject(h := SetWin.hud0)) {
        if (HudAlpha != h.alpha) {
            HudAlpha := h.alpha
            if (HudGui != "")
                try WinSetTransparent(HudAlpha, HudGui.Hwnd)
        }
        HudApplySize(h.font, h.pct)
        ; 0.6.0 점검 v60-x3: 미리 보기 중 화면 안으로 옮겨진 HUD 자리도 연 때로 (HudKeepOnScreen이 이미 저장했으므로 되돌린 자리를 다시 저장)
        if (HudGui != "" && h.x != "") {
            try {
                WinGetPos(&cx, &cy, , , HudGui.Hwnd)
                if (cx != h.x || cy != h.y) {
                    WinMove(h.x, h.y, , , HudGui.Hwnd)
                    SaveHudPosition()
                }
            }
        }
    }
    wasFront := WinActive("ahk_id " g.Hwnd) ? true : false
    SetWin.gui := "", SetWin.c := Map(), SetWin.le := Map(), SetWin.adv := [], SetWin.reg := "", SetWin.hist := [], SetWin.send := ""
    try g.Destroy()
    prev := SetWin.prev, SetWin.prev := 0
    if (wasFront && prev && WinExist("ahk_id " prev) && !(IsMacroRunning || IsConfirming))
        try WinActivate("ahk_id " prev)
    try Log("SET  설정 창 닫음" (revert ? " (저장 안 함)" : ""))
}

; [설정 창이 앞인지] F키 입구·물결 키 #HotIf·Esc가 봄
SettingsWinFront() => (SetWin.gui != "" && WinActive("ahk_id " SetWin.gui.Hwnd)) ? true : false

; [설정 창이 앞이면 작업 안 함] 사용자 Q5 (2026-11-06) - 툴팁만 띄우고 true (F1~F4·Shift+F1·Shift+F2 입구가 부름)
SettingsKeyBlocked(name) {
    if !SettingsWinFront()
        return false
    SettingsNote("⚠️ 설정 창이 앞에 있음 - 닫거나 다른 창을 누른 뒤 " name, 2000, true)   ; (0.10.0: name = 지금 키 이름 KeyLabel)
    return true
}


; ##########################################################
; ## [파트 6] F1 흐름: 소프트폰 업무예약/콜대기 -> 통화 감지 -> 고객정보 추출 -> HUD·CSMS 조회 (7.8.0: 업무.txt 기록 뺌)
; ##########################################################

; ==========================================================
; [1번 기능 (F1)] 순수 UIA 백그라운드 소프트폰 업무예약 체크 + 콜대기
;                -> 소프트폰 '통화중' UIA 감지 즉시 고객정보 무클립보드 추출 & HUD (7.8.0: 메모장 기록 뺌)
;  - 읽는 곳: 소프트폰 창(업무예약 체크·콜대기 단추·통화중) / 상담 창 1번 탭(콜대기 전 화면 번호)
;  - 하는 일: 업무예약 체크가 꺼져 있으면 켜고(1번만 누름, 1.5초 x 대기배율 안에 확인) -> 콜대기 누름 -> 통화 연결 감시 시작
;  - v7 (2026-10-23, design_f1 3-1 / design_review B1·B9):
;    · 멈춤은 모두 멈춤 도우미(StopMacro) 한 길 - 로그 STOP 줄 + 오류 파일 + 안내 (소프트폰 창 없음도 BeginMacro 뒤로 옮겨 같은 길)
;    · #36b·#36: 업무예약이 확실하지 않으면(못 찾음·글자만·상태 못 읽음·누른 뒤 확인 안 됨) 콜대기를 누르기 전에 멈춤
;    · c80: 소프트폰 요소를 못 찾으면 0.3초 뒤 다시 읽던 길을 뺌 (아무것도 누르기 전이라 F1을 다시 누르면 됨) - w100 대기도 함께 없어짐
;    · c85: 감시하던 소프트폰 창 번호를 넘기던 둘째 인자를 뺌 (창 바뀜 안내 없음)
; ==========================================================
ProcessFirstChromeData() {
    global IsWaitingCall, StaleRecheck, CallWaitBasePhone

    ; [중복 실행 방지] 다른 매크로 진행 중이면 안내 후 끝 (동시 실행으로 인한 입력 꼬임 차단)
    if !CanStartMacro()
        return

    ; 새 고객 응대 시작 -> 이전 고객의 상담 결과 추천 창 감시 중지 (배경 화면 스캔 부하 제거)
    StopRecommendWatcher()

    ; [직전 고객 화면 재확인 중 F1] (#87 두기) 재확인을 멈추고, 아직 통화중이면 현재 화면 그대로 즉시 수동 기록 (같은 고객 재인입 포함)
    ;  통화가 이미 끝났으면 아래 일반 경로(업무예약 + 콜대기)로 그대로 진행
    if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        softNow := GetSoftphoneChromeHwnd()
        if (softNow && IsSoftphoneInCall(softNow) == 1) {   ; 판정 불가(-1)는 아래 일반 경로에서 같은 스캔으로 '통화중'을 다시 판정
            ExtractCustomerInfo(false)
            return
        }
    }

    ; [콜대기 중 F1 재입력] 자동 감지를 기다리지 않고 즉시 수동 추출 (빠른 모드 - 직전 고객 번호는 받지 않음)
    ;  (v7 결정 c30·c81: 끝날 때 소프트폰 '통화' 표지 후보를 로그에 남기던 인자를 뺌)
    if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true)
        return
    }

    ; 창 활성화(ActivateWin)나 마우스 이동을 일절 하지 않고 100% 백그라운드 UIA로 업무예약 체크 + 콜대기 실행
    ;  - 통화중 여부도 같은 스캔 1회에서 판정 (통화중이면 소프트폰 제어 없이 즉시 고객정보 추출 - 안전장치 #48)
    ;  - 업무예약 체크 반영 확인으로 최대 약 1.5초(x 대기배율) 걸릴 수 있으므로 실행 중으로 표시
    ;    (그동안 F키 흡수 / F2·F3·F4 붙여넣기·통화 감지가 끼어들지 못함 / Esc 비상 중지 동작)
    BeginMacro("F1 업무예약·콜대기")
    runResult := "", sr := 0   ; 완료 결과 (멈춤은 StopMacro가 '중단 - 이유'로 먼저 끝냄 -> finally의 EndMacro는 아무것도 안 함)
    try {
        SetStep("소프트폰 창 찾기")
        softHwnd := GetSoftphoneChromeHwnd()
        if (!softHwnd) {
            f := WinRoleFail("soft")   ; 0.9.0 점검 reg-6: 소프트폰 창이 여럿이면 그 이유·할 일 (없음은 지금 글)
            StopMacro(f ? f.reason : "소프트폰 창을 찾지 못함", { step: "소프트폰 창 찾기", box: true, boxTitle: "소프트폰 등록 필요"
                , todo: f ? f.todo : "소프트폰 창을 누르고 Alt+Q → [F2]로 등록한 뒤 F1" })   ; 7.4.0: 안내창 '이유 + 할 일' 두 줄 (사용자 2026-10-27)
            return
        }
        ; [상담 창 찾기] 0.9.0 사용자 선택 (2026-11-10 '콜대기 전에 멈춤' - 점검 reg-3): 업무예약·콜대기를 누르기 전에 상담 창을 정하지 못하면(0)
        ;  소프트폰을 못 찾았을 때와 같은 꼴로 멈춤 (안내창 · 아무것도 누르지 않음) - 예전: 콜대기를 누른 뒤 통화가 오면 고객정보 추출에서야 '상담 크롬 창을 찾지 못함'
        ;  - 이유·할 일은 까닭대로 (WinRoleFail - 여럿·CSMS 화면인 창 있음 / 없음은 '상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1')
        SetStep("상담 창 찾기")
        sfHwnd := GetTargetChromeHwnd()
        if (!sfHwnd) {
            f := WinRoleFail("main", "F1")
            StopMacro(f ? f.reason : "상담 크롬 창을 찾지 못함", { step: "상담 창 찾기", box: true, boxTitle: "상담 창 등록 필요"
                , done: "아무것도 누르지 않았습니다 (업무예약·콜대기 안 누름)"
                , todo: f ? f.todo : "상담 창을 누르고 Alt+Q [F1]로 등록한 뒤 F1" })
            return
        }
        ; [바로 보이는 안내] 2026-10-22 사용자 보고 - F1을 누르고 툴팁이 늦게 뜸 -> 누르자마자 진행 안내 (5초 뒤 저절로 사라짐)
        ;  (v7: 소프트폰 창 확인 뒤로 옮겨 등록 안내창 앞에 '누르는 중' 툴팁이 잠깐 뜨지 않게)
        Tip("🚀 [F1] 업무예약·콜대기 누르는 중...", 5000)
        Sleep(-1)   ; 7.7.1 F1 점검 call1: 툴팁을 바로 그리게 메시지를 한 번 처리 (바로 뒤 크롬 전체 읽기 동안 안 그려져 F1을 또 누르기 쉬움 - F2와 같은 방식, 짐작)
        ; [이전 고객 화면 기준] 콜대기를 누르기 '전'에 상담 창에 보이는 인입번호를 기억 (창 활성화·키 입력 없이 읽기만)
        ;  - 콜대기 전이라 새 통화가 배정되지 않은 화면 -> 통화 연결 때 화면 번호가 이 값 그대로면 아직 이전 고객
        ;    (F1 없이 처리한 이전 고객도 걸러짐 / 마지막 F1 기록 번호는 LastRecordedPhone으로 따로 비교)
        ;  - 크롬은 앞에 있는 탭만 읽히므로 2번 탭(CSMS)이 앞에 있으면 비어 있음 / 최소화된 창은 읽지 않음 (콜대기가 늦어지지 않도록)
        ;  - [CSMS 탭이면 읽지 않음] 2026-10-22 사용자 보고(F1 툴팁이 늦게 뜸) - 창 제목에 CSMS가 있으면(2번 탭이 앞) 읽어도 인입번호가 없으므로
        ;    화면 전체 읽기를 건너뜀 (결과는 예전과 같은 빈 값 / F1이 끝날 때 CSMS 탭을 앞에 두므로 F2 없이 다음 F1을 누르면 이 경우)
        CallWaitBasePhone := ""
        minMax := -1, sfTitle := ""   ; (sfHwnd: 위 [상담 창 찾기]에서 정함 - 0.9.0)
        if (sfHwnd) {
            try minMax := WinGetMinMax("ahk_id " sfHwnd)
            try sfTitle := WinGetTitle("ahk_id " sfHwnd)
        }
        if (minMax != -1 && !InStr(sfTitle, "CSMS"))
            CallWaitBasePhone := FlowScan.ExtractCustomerInfo(sfHwnd).phone
        ; [업무예약 + 콜대기] 소프트폰을 1번 읽고 처리 (FlowScan.SoftphoneReserveAndCallWait - 반환 { r, why, reservePressed })
        ;  - r: 2 = 이미 통화중(아무것도 안 누름) / 1 = 업무예약 켜짐 + 콜대기 누름 / -1 = 업무예약 켜짐, 콜대기 단추 없음·못 누름 / 0 = 멈춤(why)
        SetStep("소프트폰 업무예약·콜대기")
        sr := FlowScan.SoftphoneReserveAndCallWait(softHwnd)
        if (sr.r == 0) {
            StopMacro(sr.why, { step: "소프트폰 업무예약·콜대기"
                , done: sr.reservePressed ? "업무예약 체크 칸을 1번 눌렀습니다 (체크 확인 안 됨 - 콜대기는 안 누름)" : "아무것도 누르지 않았습니다"
                , els: { hwnd: softHwnd, cts: [50002, 50000] }   ; 7.4.0: 화면 안내는 툴팁 한 줄 '⚠️ [F1] 멈춤 (로그 확인)'
                , todo: "소프트폰의 업무예약 체크·콜대기를 확인한 뒤 F1" })   ; 7.4.0 점검 fix-4: 할 일은 로그 'TODO [F1] …'
            return
        }
        ; [실행 결과] 2 = 이미 통화중 -> 고객정보 추출(따로 기록되는 'F1 고객정보 추출' 실행)로 넘김 / -1 = 콜대기 단추 실행 못 함은 감시는 시작하므로 '완료(…)'
        runResult := (sr.r == 2) ? "넘김 - 이미 통화중이라 고객정보 추출로"
                   : (sr.r == -1) ? "완료(콜대기 단추 실행 못 함)" : "완료"
    } finally {
        EndMacro(runResult)   ; 멈춤 도우미가 이미 끝냈으면 아무것도 안 함
    }
    ; 콜대기를 직접 누르지 못했으면(이미 통화중 / 이미 콜대기 중이었을 수 있음) 위 기준 번호는 새 고객 화면일 수 있어 쓰지 않음
    ;  (7.0.3 정리: 'sr이 객체가 아님 / r = 0' 확인을 뺌 - try 안의 return이 함수를 끝내므로 여기 오는 sr은 늘 r 1·-1·2)
    if (sr.r != 1)
        CallWaitBasePhone := ""
    if (sr.r == 2) {
        ExtractCustomerInfo(false)
        return
    }
    ; 통화 연결 UIA 감시 시작 (-1: 콜대기 단추를 실행하지 못했어도 감시는 함 - 이미 콜대기 중일 수 있음, 결정표에 없어 v6 그대로)
    StartSoftphoneCallWatcher(sr.r == -1 ? CallWaitTipText(true) : "")   ; 7.4.0 점검 tips-4: 못 누른 안내에도 'F1: 기록 / Esc 두 번: 취소'
}

; ==========================================================
; [Shift+F1] 0.2.0 (사용자 2026-11-04) - F1에서 업무예약 체크·콜대기를 빼고 그 뒤 일만: 상담 창 1번 탭 고객정보 읽기 -> HUD -> 2번 탭 CSMS 조회
;  - 읽는 곳·넣는 곳·대기는 ExtractCustomerInfo(수동 모드 fast = false - 직전 고객 화면 재확인 중 F1이 부르는 것과 같음)
;    / 소프트폰(업무예약·콜대기·통화중)은 읽지도 누르지도 않음
;  - 콜대기 감시 중(IsWaitingCall)이면 감시를 멈추고 바로 읽음 / 직전 고객 화면 재확인 중(StaleRecheck)이면 재확인을 멈추고 읽음
;  - 앞 상담의 '상담 결과 추천 창' 기다리기는 끔 (F1과 같음 - 새 고객 응대)
;  - 작업 중·확인창이면 부르지 않음 (ShiftFKeyDown이 버림 - 여기 CanStartMacro는 대비)
; ==========================================================
ShiftF1Read() {
    global IsWaitingCall, StaleRecheck
    if !CanStartMacro()
        return
    ; 0.4.0 (사용자 2026-11-06): 상담 크롬 창(TargetChromeHwnd)이 앞이고 제목에 'CSMS'(CSMS 탭 - F2CsmsFrontHwnd와 같은 판정)면 CSMS 화면만 읽음
    ;  - 0.9.0 (사용자 2026-11-10): 상담 창의 CSMS 탭뿐 아니라 앞에 있는 CSMS 크롬 창이면 어느 것이든 (따로 띄운 CSMS 창 - F2CsmsFrontHwnd, 등록은 하지 않음)
    ;  - 그 밖(상담 탭이 앞 / 다른 창(메모장 등)이 앞 - 사용자 선택 '메인처럼')은 아래 지금 Shift+F1
    if (csmsH := F2CsmsFrontHwnd()) {
        ShiftF1CsmsRead(csmsH)
        return
    }
    StopRecommendWatcher()
    how := "업무예약·콜대기 안 건드림"
    if (StaleRecheck.active) {
        StopStalePhoneRecheck()
        how := "직전 고객 재확인 멈춤"
    }
    if (IsWaitingCall) {
        StopSoftphoneCallWatcher()
        how := "콜대기 감시 멈춤"
    }
    ; 0.2.0 점검 gap-2·key-4: 알림 줄은 작업 시작 뒤(이번 작업 로그·오류 파일에 남게) / 수동 멈춤 할 일은 'Shift+F1을 다시' (F1은 업무예약·콜대기를 누름)
    ExtractCustomerInfo(false, false, 0, 0, "Shift+F1", "F1   Shift+F1 -> 고객정보 읽기·CSMS 조회만 (" how ")")
}

; ==========================================================
; [Shift+F1 - CSMS 탭이 앞] 0.4.0 (사용자 2026-11-06 'Shift+F1을 메인 창으로 등록된 곳에서 누르면 메인 창 내용 수집 + CSMS 입력까지, CSMS 창에서 시작하면 CSMS 창을 수집만')
;  - 읽는 곳: 지금 CSMS 화면 (탭 옮기기·번호 입력·'조회' 누르기 없음) - 연락처 종류 칸 값·번호 칸 값(ScanCsmsPhoneSearch) + 결과 표·고객 정보 묶음(ScanCsmsResult anyRow)
;    · 계약자/실사용자: 연락처 종류 칸 '계약자연락처'->계약자, '실사용자연락처'->실사용자 (번호 칸 숫자로 결과를 가림 - F1과 같은 규칙)
;      / 번호로 가리지 못하면(이름으로 직접 검색 등) 계약자로 보고 맨 위(해지·만기 아닌) 계약 주소 (0.2.0 규칙 - ShiftF1CsmsKind)
;  - 넣는 곳: HUD CSMS·주소 줄 (CurrentCsmsName·Kind·Addr·Phone·0.10.0 계약종료일 CurrentContractEnd)·생년월일(CurrentBirthDate) -> UpdateHud·상태 파일 (F1 CSMS 결과와 같은 규칙)
;    · HUD 인입 줄(이름·번호·인입유형·본인확인)은 그대로 (사용자 선택 '그대로 둠') - 이름 색 비교(0.2.2)는 그대로 돎
;    · 0.5.0 점검 v50-g2 (사용자 2026-11-06 '돌아가서 읽기'): 하단 '고객 통합 관리' 탭이 골라져 있지 않으면(청약 화면 등) 눌러 돌아간 뒤 읽음 (아래)
;    · 휴대폰번호 묶음(계약자 전화번호)은 서로 다른 번호가 하나일 때 그대로 (화면에 보이는 고객 것)
;      - 0.5.0 점검 A3: 조회 직후 눌러 결과가 그려지는 중이면 묶음에 앞 고객 번호가 남았을 수 있음 -> 아래 두 번 읽기 비교에 이 번호도 넣음 (ShiftF1CsmsSame)
;    · 0.5.0 점검 A1 (사용자 2026-11-06 '조회는 하지 않고 조회되어 있는 내용만 변수에 입력 / 기존에 변수 등록되어 있으면 지금 있는 변수로 변경'):
;      CSMS 값(이름·종류·주소·전화·생년월일/사업자번호·0.10.0 계약종료일)은 모두 이번 읽기 값으로 바꿈 (못 읽은 칸은 빈 값 - 앞 값을 남기지 않음)
;      / 고객 줄이 여럿이면 고른 줄(rg-focused 칸·줄 - 업무 PC 실측 2026-11-06 16:27)만, 못 가리면 이름·생년월일 빈 값 + 툴팁 '고객 여러 명 - 이름 확인' (ScanCsmsResult anyRow)
;    · 점검 A5 (v40-1, 고치지 않음): 조회 직후 옛 결과가 화면에 남아 있으면 그것을 읽음 - 사용자 답대로 '화면에 있는 것만 읽기'
;    · 콜대기 감시·직전 고객 재확인은 건드리지 않음 (개발 결정 - 인입 줄을 바꾸지 않으므로)
;  - 기다림 (개발 결정): 조회 직후 눌러 결과가 그려지는 중일 수 있어, 결과 줄이 보이고 두 번 읽은 고객·계약 목록 글자가 같을 때까지 최대 1초 x 대기배율 (WaitMs)
;    / 한도까지 같지 않아도 마지막 읽기에 결과가 있으면 받음 (로그 꼬리 '안정 확인 못 함')
;  - 결과 없음(조회 전·'조회결과가 없습니다'·고객 줄 0)·읽기 실패: 값을 하나도 바꾸지 않고 툴팁 '⚠️ [Shift+F1] CSMS 결과 없음 - 조회 뒤 다시' + 로그 한 줄
;    (개발 결정: 시작 전 거절과 같은 급 - 오류 파일 없음 / 작업 결과 '완료(CSMS 결과 없음)' - 미리 누른 키는 취소 (KeyQueueExpect 경고 붙은 완료))
;  - 작업 이름 'F1 CSMS 결과 읽기 (Shift+F1)' (MacroShortName 'Shift+F1') / 로그는 고정 낱말·글자 수·개수만 (이름·번호·주소 글자 없음)
; ==========================================================
ShiftF1CsmsRead(h) {
    global CurrentCsmsName, CurrentCsmsAddr, CurrentCsmsPhone, CurrentContractEnd, IsMacroRunning   ; (로그 글자 수용 - 넣기는 CsmsSetInfo, 0.6.0 C3)
    BeginMacro("F1 CSMS 결과 읽기 (Shift+F1)")
    runResult := ""
    try {
        Log("F1   Shift+F1 -> CSMS 화면이 앞 - 화면의 CSMS 결과만 읽음 (조회 안 함 · 인입 줄 그대로)")   ; (0.9.0 점검 docs-7: 따로 띄운 CSMS 창에도 - 예전 'CSMS 탭이 앞')
        SetStep("CSMS 결과 읽기")
        ; 0.5.0 점검 r50-g3: 처음 읽기도 CsmsSearchPhone처럼(0.6.0 C3부터 같은 도우미 CsmsMainTabReady) - 하단 '고객 통합 관리' 탭이 보이고 선택 상태가 0(다른 탭) 또는 1(+ 번호 칸)일 때까지 (3초 x 대기배율)
        ;  / 끝내 못 가리면 결과를 읽지 않고 툴팁 '고객 통합 관리 탭에서 Shift+F1' + 로그(탭 찾음·선택·번호 칸 숫자) - 값은 바꾸지 않음 (예전: 한 번 읽어 바로 판정 -> 청약 화면을 읽어 '결과 없음')
        ; 0.5.0 점검 v50-g2 (사용자 결정 2026-11-06 '돌아가서 읽기' - 0.5.0 B2의 '탭을 바꾸지 않음'을 바꿈): 하단 '고객 통합 관리' 탭이 있는데 골라져 있지 않으면
        ;  (구독 청약 내역조회 화면 등) 그 탭을 눌러 돌아가 골라짐을 확인한 뒤 지금처럼 읽음 / 못 돌아가면 툴팁 '고객 통합 관리 탭에서 Shift+F1' - 값은 바꾸지 않음
        ;  - 점검 r50-n7·d2: 돌아간 뒤 기다림은 CsmsSearchPhone처럼 번호 칸('입력하세요.')까지 (탭 선택이 먼저 바뀌고 칸이 늦게 보이면 번호·종류를 빈 값으로 읽지 않게)
        ;  - 0.6.0 전반 점검 C3: 기다림·누르기·다시 기다림은 CsmsSearchPhone과 같은 도우미 CsmsMainTabReady (창 제목 확인 없이 - 동작 같음)
        ;  - tabbed: 점검 z50-f4 (탭을 돌렸으면 결과 기다림 한도 3초 x 대기배율)
        tr := CsmsMainTabReady(h, "F1   Shift+F1 CSMS")
        s := tr.s, tabbed := tr.tabbed
        if (tr.stage == "click")   ; 누르기 실패는 SafeClick 멈춤 길이 이미 정리함
            return
        if (tr.stage == "settle") {
            if (!IsMacroRunning)
                return
            Log("F1   Shift+F1 CSMS 하단 탭 상태를 못 가림 (탭 찾음 " (s.tab ? 1 : 0) " · 선택 " s.tabSel " · 번호 칸 " (s.input ? 1 : 0) ") - 값 그대로")
            Tip("⚠️ [Shift+F1] 고객 통합 관리 탭에서 Shift+F1", 3000)   ; (점검 F1: 작업 결과 - '완료(…)'로 끝남, 마지막 결과로 기억)
            runResult := "완료(CSMS 하단 탭 못 가림)"
            return
        }
        if (tr.stage == "switch") {
            if (!IsMacroRunning)
                return
            Log("F1   Shift+F1 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함 - 값 그대로")
            Tip("⚠️ [Shift+F1] 고객 통합 관리 탭에서 Shift+F1", 3000)   ; (점검 F1: 작업 결과 - '완료(…)'로 끝남, 마지막 결과로 기억)
            runResult := "완료(고객 통합 관리 탭 못 돌아감)"
            return
        }
        phone := ""
        if (IsObject(s.input) && s.input.HasOwnProp("ref"))
            try phone := RegExReplace(UIAHelper.GetValue(s.input.ref), "\D")
        mode := CsmsKindMode(s.comboVal)
        w := ShiftF1CsmsWait(h, phone, mode, tabbed)
        if (!IsMacroRunning)
            return
        res := w.res
        if (!IsObject(res) || !res.ok || !res.found) {
            Log("F1   Shift+F1 CSMS 결과 없음 - 값 그대로 (" CsmsResultCounts(res) ")")
            Tip("⚠️ [Shift+F1] CSMS 결과 없음 - 조회 뒤 다시", 3000)
            runResult := "완료(CSMS 결과 없음)"
            return
        }
        kind := ShiftF1CsmsKind(mode, res)
        CsmsSetInfo(res.birth, res.name, kind, res.addr, res.custPhone, res.endDate)   ; 0.6.0 전반 점검 C3: F1 CSMS 결과와 같은 도우미 (HUD·상태 파일까지 / 0.10.0: + 계약종료일)
        Log("F1   Shift+F1 CSMS 결과 읽음 (" kind (res.rowOnly ? " - 번호로 못 가려 계약자로 봄" : " 조회") " · 연락처 종류 " ((mode != "") ? mode : "모름") " · 번호 칸 " StrLen(phone) "자리"
            . " · 고객 줄 " res.custRowN "개 · 이름 " StrLen(CurrentCsmsName) "자 · 생년월일 " StrLen(res.birth) "자 · 주소 " StrLen(CurrentCsmsAddr) "자 · 휴대폰 " StrLen(CurrentCsmsPhone) "자"
            . " · 종료일 " StrLen(CurrentContractEnd) "자"   ; 0.10.0 계약종료일 (글자 수만 - 날짜는 남기지 않음)
            . ((res.endHdrN >= 2) ? " · 종료일 머리글 " res.endHdrN "개 - 빈 값" : "")   ; 재점검 ed-1 (애매 - 개수만)
            . (res.addrDelSkip ? " · 주소 해지·만기 " res.addrDelSkip "줄 건너뜀" : "") (w.stable ? "" : " · 안정 확인 못 함 - 마지막 읽기")
            . (res.multiNoPick ? " · 고객 여러 명 - 고른 줄 못 가림 (이름·생년월일 빈 값)" : "") ")")   ; 0.5.0 점검 A1
        Tip((res.multiNoPick ? "⚠️" : "✅") " [Shift+F1] CSMS " kind " 읽음" (res.multiNoPick ? " · 고객 여러 명 - 이름 확인" : ""), res.multiNoPick ? 4000 : 2500)
        runResult := "완료"
    } finally {
        EndMacro(runResult)   ; 멈춤 도우미(Esc 등)가 이미 끝냈으면 아무것도 안 함
    }
}

; [Shift+F1 CSMS 결과 기다림] 0.4.0 - 결과 있음이 두 번 읽어 같을 때까지 최대 1초 x 대기배율 -> { res: 마지막 읽기, stable } (위 머리 주석 '기다림')
ShiftF1CsmsWait(h, phone, mode, tabbed := false) {   ; tabbed: 0.5.0 점검 z50-f4 - 하단 탭을 돌린 뒤 (표가 새로 그려짐 - 한도 3초 x 대기배율, '결과 없음'이 두 번 연달아 보이면 그때 판정)
    last := 0, lastSig := 0
    lastPhone := "", prevNone := false
    Check() {
        sg := 0
        r := FlowScan.ScanCsmsResult(h, phone, mode, &sg, true)
        prevSig := lastSig, prevPhone := lastPhone
        last := r, lastSig := sg, lastPhone := r.HasOwnProp("custPhone") ? r.custPhone : ""
        nowNone := (tabbed && r.ok && r.none), wasNone := prevNone, prevNone := nowNone
        if (nowNone && wasNone)
            return 1
        return (r.ok && r.found && ShiftF1CsmsSame(prevSig, sg, prevPhone, lastPhone)) ? 1 : 0   ; (0.5.0 점검 A3: 휴대폰번호 묶음도 같아야)
    }
    stable := WaitUntil(Check, WaitMs(tabbed ? 3000 : 1000), 150, 2) ? true : false   ; 0.12.0 (사용자 2026-11-10 '추천대로'): 0.15초마다 - 누를 때만 도는 기다림이라 보통 같은 읽기 두 번(약 0.15초)으로 끝나고, 화면이 흔들릴 때만 한도 1초 안에 최대 약 7번 읽음 / 처음엔 '모니터링하는 건 전부 0.5로 … csms도'에 따라 0.5초였으나 늘 0.5초 늦어 줄임(검토 D-3) · 0.11.0까지 0.05초
    return { res: last, stable: stable }
}

; [두 읽기가 같은지] 0.4.0 - ScanCsmsResult 서명 두 개의 고객 목록·계약 목록 글자가 같으면 true (하나라도 읽기 실패(0)면 false, 순수 함수 - t5)
;  - 0.5.0 점검 A3: 휴대폰번호 묶음 번호(pa·pb)도 같아야 (넘기지 않으면 둘 다 "")
ShiftF1CsmsSame(a, b, pa := "", pb := "") => (IsObject(a) && IsObject(b) && a.cust == b.cust && a.con == b.con && pa == pb)

; [Shift+F1 CSMS 종류] 0.4.0 - 연락처 종류 낱말(mode)·결과 -> '계약자'/'실사용자' (순수 함수 - t5)
;  - 번호로 가리지 못함(rowOnly) -> 계약자 (사용자 2026-11-06 - 모르면 계약자로 보고 맨 위 계약 주소) / 종류를 앎 -> 그 종류 / 모름 -> 번호가 보인 곳 (오른쪽 묶음이면 계약자 - F1과 같음)
ShiftF1CsmsKind(mode, res) => res.rowOnly ? "계약자" : (mode != "") ? mode : (res.groupHit ? "계약자" : "실사용자")

; 소프트폰이 '통화중' 상태인지 순수 UIA DOM 텍스트("통화중" / "전화끊기")로 판별 (창 활성화 불필요)
;  - 반환: 1 = 통화중 / 0 = 아님(창 없음 포함) / -1 = 판정 불가(스캔 실패) -> 호출부는 반드시 == 1 / == 0 으로 비교
;  - status (선택): 같은 스캔에서 읽은 상태 글자 "대기" / "후처리" / "" (FlowScan.IsSoftphoneInCall 참고 - 콜대기 감시만 씀)
IsSoftphoneInCall(softHwnd, &status := "") {
    status := ""
    if (!softHwnd || !WinExist("ahk_id " softHwnd))
        return 0
    return FlowScan.IsSoftphoneInCall(softHwnd, &status)
}

; ==========================================================
; [F1 보조] 콜대기 후 통화 연결 감시 타이머 (0.5초 주기 - 0.12.0 사용자 2026-11-10 "모니터링하는 건 전부 0.5로", 0.11.0까지 0.2초 · 시간제한 없음)
; F1 재입력: 즉시 수동 추출 / Esc 두 번(0.5초 안): 대기 취소 (한 번이면 안내만 - 개선사항 2-2, c7 두기)
;  - 소프트폰에서 대기를 직접 취소(상태 글자 '대기' -> '후처리')해도 감시를 끝냄 (2026-10-22 사용자 요청 - CallWaitCancelStep)
;  - 소프트폰 창을 못 찾아도 감시를 끝내지 않음 (#84 단순안): 경고 4초 툴팁 1번 + 로그 1번 뒤 감시 주기(0.5초) 그대로 창만 다시 찾다가, 찾으면 감시를 이어 감
;  - v7 (2026-10-23): c83 감시 주기 자동 조절(스캔 시간 2배·1분 뒤 500ms)을 뺌 -> 늘 0.2초(0.12.0부터 늘 0.5초 - 소프트폰 상태 칸만 읽게 바꾸는 일은 업무 PC 실측 뒤, 할일.md) / c85 다시 찾은 창이 바뀌었는지 안내를 뺌
;    / c82 '대기' 확인·5초 확인 못 함 기록 줄을 뺌
;  - notice: 콜대기 안내 대신 띄울 한 줄 (7.4.0 툴팁 간소화 - 예전에는 콜대기 안내 앞에 덧붙여 두 줄 / 계속 떠 있음)
; ==========================================================
StartSoftphoneCallWatcher(notice := "") {
    global IsWaitingCall, CallDeferNoticed, CallDeferPending
    global CallWaitEscTick, CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, CallWaitSoftWarn
    IsWaitingCall := true
    CallDeferNoticed := false, CallDeferPending := false
    ; 이번 콜대기 시작 전에 누른 Esc가 두 번째 Esc로 세어지지 않도록 / 소프트폰 못 찾음 상태도 새로 시작 (개선사항 2-2)
    CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftWarn.tick := 0
    ; 소프트폰에서 직접 대기 취소 감지도 새로 시작 ('대기'를 이번 콜대기에서 다시 봐야 취소를 셈)
    CallWaitSawWait := false, CallWaitAfterCnt := 0
    PerfTickRun("콜대기")   ;@실사용 빼기 - 0.12.0 무게 측정: 감시를 (다시) 켬 - 앞 틱과의 사이를 밀림으로 세지 않음 ([파트 0-3])
    SetTimer(WatchSoftphoneCall, 500)   ; 0.12.0 (사용자 2026-11-10 "모니터링하는 건 전부 0.5로"): 늘 0.5초 (c83 - 0.11.0까지 늘 0.2초 / 통화 연결을 알아채는 데 최대 0.3초 더 걸림)
    Tip((notice != "") ? notice : CallWaitTipText(), 0, "wait")   ; 0.6.0 T1: 콜대기 바탕 안내 (짧은 툴팁이 끝나면 되살아남)
}

StopSoftphoneCallWatcher() {
    global IsWaitingCall, CallWaitEscTick, CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, CallWaitSoftWarn
    if (IsWaitingCall)
        SetTimer(WatchSoftphoneCall, 0)
    IsWaitingCall := false
    ; 감시가 끝나면 Esc 1번 기억·소프트폰 못 찾음 상태·직접 대기 취소 감지도 비움 (다음 콜대기에 남지 않도록)
    CallWaitEscTick := 0, CallWaitSoftMissing := false, CallWaitSoftWarn.tick := 0
    CallWaitSawWait := false, CallWaitAfterCnt := 0
    TipBg.wait := ""   ; 0.6.0 UI/UX T1: 콜대기 바탕 안내를 비움 (뒤 짧은 툴팁이 끝나도 되살리지 않음)
}

; [소프트폰에서 직접 대기 취소 판정] 2026-10-22 사용자 요청 - 사용자가 소프트폰에서 대기를 직접 취소하면(상태 글자 '대기' -> '후처리') 콜대기 감시도 끝냄
;  - sawWait: 이번 콜대기에서 '대기'를 본 적이 있는지 / afterCnt: 그 뒤 '후처리'만 연달아 보인 횟수 / status: 이번 스캔의 상태 글자 ("대기" / "후처리" / "")
;  - 반환 { sawWait, afterCnt, stop }: stop = true면 감시를 끝냄
;    · '대기'를 보기 전의 '후처리'는 세지 않음 (콜대기를 누른 직후 아직 바뀌기 전 / 콜대기 단추를 못 눌러 그대로인 경우 = 예전처럼 계속 대기)
;    · '후처리'가 연달아 2번(감시 주기 0.5초 x 2 = 약 1초 - 0.12.0, 0.11.0까지 0.2초 x 2 = 0.4초)일 때만 끝냄 - 사이에 '대기'·애매함("")이 끼면 처음부터 다시 셈 (화면이 잠깐 바뀌는 순간을 취소로 보지 않도록)
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
CallWaitCancelStep(sawWait, afterCnt, status) {
    if (status == "대기")
        return { sawWait: true, afterCnt: 0, stop: false }
    if (status == "후처리" && sawWait)
        return { sawWait: true, afterCnt: afterCnt + 1, stop: (afterCnt + 1 >= 2) }
    return { sawWait: sawWait, afterCnt: 0, stop: false }
}

; [콜대기 안내 문구] 감시 시작·창 다시 찾음이 같은 문구를 쓰도록 한 곳에 둠 (v7 결정 c84·c93: 못 찾음 문구 갈래를 빼고 1~2줄로)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄
;  - 7.4.0 점검 tips-4 (사용자 2026-10-27): missed = 콜대기 단추를 못 누름 - 같은 조작 안내를 붙인 경고 한 줄 (계속 떠 있는 툴팁이 F1·Esc 뜻을 늘 보여 주게)
CallWaitTipText(missed := false) => (missed ? "⚠️ [F1] 콜대기 못 누름·감시 중" : "📞 [F1] 콜대기 중") " (F1: 기록 / Esc 두 번: 취소)"
; [콜대기 중 Esc 한 번 뒤 안내] 7.4.0 점검 sweep-1 - 0.5초 안 두 번째 Esc만 취소(IsEscDoublePress)이고, F1 안내도 빠지지 않게
CallWaitEscOnceText() => "ℹ️ [F1] 0.5초 안에 Esc 한 번 더 = 콜대기 취소"   ; (0.6.0 T7: 'F1: 기록'은 2초 뒤 되살아나는 콜대기 안내에)

; [콜대기 중 Esc] 개선사항 2-2 (2026-10-22 사용자 요청: 추천대로 - 안 A) - ~*Esc 단축키에서 콜대기 중(매크로 진행 중·확인창 아님)일 때만 부름
;  - 0.5초 안에 누른 두 번째 Esc면 대기 취소 (감시 중지 + 취소 안내) -> true 반환
;  - 첫 번째 Esc(또는 0.5초가 지난 Esc)면 취소하지 않고 시각만 기억 + 안내 -> false 반환
;    안내는 한 줄을 계속 표시 (짧게 띄우고 사라지면 콜대기가 끝난 것처럼 보이므로 - 7.4.0 한 줄로)
;    · 7.4.0 점검 sweep-1: '빠르게(0.5초 안)'와 'F1: 기록'을 함께 (CallWaitEscOnceText - 툴팁대로 1~2초 뒤 누르면 취소되지 않으므로)
;  - [Q1 답 (나) 2026-10-23] 미뤄 둔 통화 기록이 있으면(CallDeferPending) 취소하지 않고 안내만 (Esc 두 번째여도)
;    · v7 결정 c94로 Esc 키 반복 구분을 뺐으므로, 선택 팝업을 Esc를 길게 눌러 닫을 때 키 반복이 'Esc 두 번'이 되어
;      미뤄 둔 통화 기록(#96·c96 - 핵심 기능)이 사라지던 위험을 막음 / 그 통화는 팝업·확인창이 닫힌 뒤 아직 통화중이면 감시가 기록함
;    · 0.6.0 H1-3: 미룬 통화가 끝났으면 창이 닫힌 다음 감시 주기에 미룬 표시를 지우고 기록 없이 콜대기 끝 (WatchSoftphoneCall) -> 미룬 표시가 남아 Esc가 계속 막히지 않음
;      (창이 열린 채 통화가 이미 끝난 사이에 누른 Esc는 이 안내 '(창을 닫으면 기록)'가 잠깐 맞지 않음 - 창이 닫히면 바로 '콜대기 끝' 안내로 바뀜)
;  - now: 누른 시각(A_TickCount) - 시험에서 시각을 직접 넘길 수 있도록 인자로 받음
CallWaitEsc(now) {
    global CallWaitEscTick, CallDeferPending, CallWaitSoftWarn
    CallWaitSoftWarn.tick := 0   ; 아래 안내가 못 찾음 경고를 덮음 -> 다시 찾아도 이 안내를 바꾸지 않음 (2차 점검 R3·G2)
    if (CallDeferPending) {
        CallWaitEscTick := 0
        Tip("ℹ️ [F1] 미룬 통화 있음 - 취소 안 함 (창을 닫으면 기록)", 3000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27 - 이 함수의 툴팁 3개)
        return false
    }
    if (IsEscDoublePress(CallWaitEscTick, now)) {
        CallWaitEscTick := 0
        StopSoftphoneCallWatcher()
        Tip("❌ [F1] 콜대기 취소", 1500)
        return true
    }
    CallWaitEscTick := now
    Tip(CallWaitEscOnceText(), 2000)   ; 0.6.0 UI/UX T7 (사용자 선택 2026-11-07): 2초 뒤 콜대기 바탕 안내(처음 띄운 글 - 못 누름 경고 꼴 포함)로 되돌아감 (예전: 0초 - 0.5초가 지난 '한 번 더 = 취소'가 통화가 올 때까지 남음)
    return false
}

; [Esc 두 번 판정] 개선사항 2-2 - 앞선 Esc 시각(prevTick, 0 = 없음)과 이번 시각(nowTick)의 차이가 windowMs(0.5초) 이내면 true
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
IsEscDoublePress(prevTick, nowTick, windowMs := 500) {
    return (prevTick != 0 && nowTick >= prevTick && nowTick - prevTick <= windowMs)
}

WatchSoftphoneCall() {
    global IsWaitingCall, IsMacroRunning, IsConfirming, CallDeferNoticed, CallDeferPending
    global CallWaitSoftMissing, CallWaitSawWait, CallWaitAfterCnt, CallWaitSoftWarn, MacroStartTick, TipSeq
    perfT := PerfTick("콜대기", 500)   ;@실사용 빼기 - 0.12.0 무게 측정: 이 틱의 시간·밀림 (함수가 끝나 perfT가 사라질 때 잼 - [파트 0-3])
    if (!IsWaitingCall) {
        SetTimer(WatchSoftphoneCall, 0)
        return
    }
    ; 다른 자동화 진행 중이면 다음 주기에 재확인
    ;  - (0.6.0 사용자 선택 H1-3: F2 계약번호 확인창 동안 통화 연결을 따로 기억하던 타이머 ConfirmCallScanTick을 뺌 - F2가 끝난 뒤 아직 통화중이면 아래에서 기록,
    ;     그 사이 끝났으면 '후처리'로 콜대기 끝)
    if (IsMacroRunning)
        return

    softHwnd := GetSoftphoneChromeHwnd()
    ; [소프트폰 창을 못 찾음] #84 단순안 (2026-10-23 결정) - 감시를 끝내지 않고 0.5초마다(0.12.0 - 예전 0.2초) 창만 다시 찾음 (창 찾기는 WinExist 수준이라 부담 적음)
    ;  - 경고는 처음 못 찾았을 때 1번, 4초 툴팁 (오래된 경고가 남지 않게 시간 제한) / 로그도 1번
    ;  - 1초 주기 전환은 뺌 / [점검 M1 2026-10-24 메인 결정] 다시 찾으면 평소 콜대기 안내(CallWaitTipText)로 되돌림
    ;    (4초 경고 뒤 '콜대기 중' 안내가 사라진 채 감시가 이어지면 콜대기가 꺼진 줄 알고 F1을 다시 누를 수 있음 - 콜대기 중임이 늘 보여야 함, 원자료 #84 검증 fix)
    ;    [2차 점검 R3·G2 + 3차 점검 T1 2026-10-24] 되돌리기는 경고 뒤 다른 안내가 뜨지 않았을 때만 (v6 6712-6716 LastTip 비교와 같은 뜻):
    ;     툴팁 순번이 경고 때와 같음(TipSeq - 경고가 그대로이거나 4초가 지나 사라짐) + 그 사이 다른 작업이 시작되지 않음(MacroStartTick 같음)
    ;     + 기록을 미룬 통화(CallDeferPending)가 없음 -> 하나라도 아니면 되돌리지 않고 기록을 지움 (방금 끝난 작업의 멈춤 안내 등을 덮지 않음)
    ;     + 확인창·안내창(IsConfirming)·선택 팝업(PopupManager.IsOpen) 중이면 기록을 두고 다음 틱(0.5초 - 0.12.0)에 다시 봄
    ;     (2차 고침의 '경고 뒤 4초 안'은 4초 넘게 못 찾으면 안내가 다시 안 떠 M1이 되살아나 뺌 - T1)
    ;  - 못 찾는 동안은 스캔·클릭·자동 추출 없음 / Esc 두 번·F1은 IsWaitingCall이 켜져 있어 그대로 동작
    ;    (예전: 한 번만 못 찾아도 감시를 끝냄 -> 소프트폰 화면을 새로 고치거나 그 창에서 다른 탭을 보기만 해도 콜대기가 끝났음)
    if (!softHwnd) {
        if (!CallWaitSoftMissing) {
            CallWaitSoftMissing := true
            CallWaitAfterCnt := 0   ; 직접 대기 취소: 못 찾는 틈이 끼면 '후처리' 연속 횟수를 처음부터 (다시 찾은 뒤 연달아 2번이어야 끝)
            Log("F1   소프트폰 창을 찾지 못함 -> 콜대기 감시는 계속")
            ; 0.9.0 점검 reg-6: 등록이 비었고 'Softphone' 창이 여럿이면(자동 등록 안 함) 그 할 일을 보임 (그대로면 감시가 통화 연결을 끝내 못 봄)
            Tip((WinRoleWhy("soft") == "multi") ? "⚠️ [F1] 소프트폰 창이 여럿 - 쓸 창에서 Alt+Q [F2] (감시는 계속)" : "⚠️ [F1] 소프트폰 창 없음 - 감시는 계속", 4000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
            CallWaitSoftWarn.tick := A_TickCount, CallWaitSoftWarn.run := MacroStartTick, CallWaitSoftWarn.seq := TipSeq   ; 경고 순번 (Tip 뒤)
        }
        return
    }
    if (CallWaitSoftMissing) {
        CallWaitSoftMissing := false
        Log("F1   소프트폰 창을 다시 찾음 -> 콜대기 감시를 이어 감")
    }
    ; [M1 + R3·G2·T1] 경고 기록이 남아 있으면(창을 다시 찾은 뒤) 평소 콜대기 안내로 되돌릴지 봄 (위 주석)
    ;  - 로그를 쓰는 사이 Esc 두 번·F1로 콜대기가 끝났으면 IsWaitingCall로 걸러짐
    if (CallWaitSoftWarn.tick) {
        if (!IsWaitingCall || CallWaitSoftWarn.seq != TipSeq || CallWaitSoftWarn.run != MacroStartTick || CallDeferPending)
            CallWaitSoftWarn.tick := 0                  ; 다른 안내·다른 작업·미룬 통화 -> 되돌리지 않음
        else if (!IsConfirming && !PopupManager.IsOpen) {
            CallWaitSoftWarn.tick := 0
            Tip(CallWaitTipText(), 0, "wait")
        }                                               ; 확인창·팝업 중 -> 기록을 두고 다음 틱에 다시
    }
    softStatus := ""
    inCall := IsSoftphoneInCall(softHwnd, &softStatus)   ; 같은 스캔에서 상태 글자('대기'/'후처리')도 읽음 - 소프트폰에서 직접 대기 취소 (아래 끝부분)
    if (!IsWaitingCall)   ; 스캔 도중 F1(수동 추출)·Esc(대기 취소)가 끼어든 경우 -> 자동 추출하지 않음 (타이머는 이미 꺼짐)
        return
    ; [지금 기록을 시작하면 안 되는 때] 매크로 진행 중(스캔 도중 시작된 작업) / 확인창 /
    ;  선택 팝업(증상 선택·이력셋/변수·추천 선택 등)이 열려 있음 / 팝업에서 고른 작업이 시작되는 중(PopupManager.Busy - 팝업은 닫혔지만 매크로 시작 전)
    ;  -> 고객정보 추출(창 활성화·탭 이동·CSMS 입력 - 7.7.x까지는 메모장 기록도)과 그 작업이 겹쳐 클립보드·기록·입력 창이 꼬이던 문제 방지
    busy := (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
    if (inCall == 1) {
        ; [기록을 미룸] c96 두기 - 감시를 계속하다가 위 상태가 끝나면 다음 주기에 바로 기록 / 이번 콜대기에서 화면 안내는 1회만 (매크로 진행 중에는 그 작업 안내를 가리지 않도록 로그만)
        if (busy) {
            if (!CallDeferPending)
                Log("F1   통화 연결 감지 - " (IsMacroRunning ? "다른 작업 진행 중" : "선택 팝업·확인창이 열려 있음") "이라 고객정보 기록을 미룸")
            CallDeferPending := true
            if (!CallDeferNoticed && !IsMacroRunning) {
                CallDeferNoticed := true
                Tip("📞 [F1] 통화 연결 - 열린 창을 닫으면 기록", 4000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
            }
            return
        }
        StopSoftphoneCallWatcher()
        ExtractCustomerInfo(true, true)   ; 자동 감지: 화면이 직전 고객이면 백그라운드 재확인 허용
        return
    }
    ; [미룬 통화가 그 사이 끝남] 0.6.0 사용자 선택 H1-3 (2026-11-07 '추천대로'): 예전(c86) 지금 화면 기준 1회 기록을 뺌 -> 기록 없이 콜대기 끝
    ;  - 열린 창이 모두 닫혔고(busy 아님) 소프트폰이 통화중이 아님(0 - 판정 불가 -1은 기다림)이면 미룬 통화 표시를 지우고 콜대기 감시를 끝냄
    ;    (그 통화 고객정보는 사용자가 Shift+F1로 직접 - 상담 화면에 보통 그 고객이 남아 있음 / HUD는 비어 있음)
    ;  - 고친 부분 점검 A1·B1·C1 (2026-11-07): 처음에는 아래 '후처리' 판정에만 맡겼는데, 이번 콜대기에서 '대기'를 못 본 채(CallWaitSawWait 거짓) 연결된 통화이거나
    ;    감시가 쉬는 사이 상태가 '대기'로 돌아가면 '후처리' 2번을 못 봐 콜대기가 끝나지 않고, CallDeferPending이 남아 Esc 두 번도 막혔음 -> 이 갈래를 둠
    ;  - 한 번 더 확인 (옛 c86 갈래와 같은 조건): 이 틱이 스캔 도중 다른 작업(F2 등)에 끊겼다가 돌아온 경우 위 inCall은 그 작업 전의 오래된 값일 수 있음
    ;    (그 사이 다시 연결돼 통화중이면 다음 주기에 일반 기록 / 그 사이 작업·창이 생기면 다음 주기에)
    ;  - 기록 미루기 자체(#96 - 팝업·확인창이 열려 있으면 기록하지 않고, 닫힌 뒤 아직 통화중이면 기록)는 위 그대로
    if (CallDeferPending && inCall == 0 && !busy) {
        if (IsSoftphoneInCall(softHwnd) != 0 || !IsWaitingCall
            || IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy)
            return
        CallDeferPending := false
        StopSoftphoneCallWatcher()
        Tip("❌ [F1] 콜대기 끝 (미룬 통화가 끝남 - 기록 안 함)", 3000)
        Log("F1   미룬 통화가 끝남 -> 기록 없이 콜대기 끝")
        return
    }
    ; [소프트폰에서 직접 대기 취소] 2026-10-22 사용자 요청 - 상태 글자가 '대기'였다가 '후처리'로 돌아가면(연달아 2번) 콜대기 감시를 끝냄
    ;  - 0.6.0 H1-3: 기록을 미룬 통화가 있어도(CallDeferPending) 판정함 - 열린 창이 아직 있는 동안 미룬 통화가 끝나 '후처리'가 보이면 여기서 끝남
    ;    (예전: 판정하지 않고 위 1회 기록이 먼저 - 그 기록을 뺌 / 창이 닫힌 뒤에는 위 갈래가 먼저 끝냄)
    ;  - 클릭·키 입력 없음 (감시만 끝냄 - Esc 두 번 취소와 같음) / 선택 팝업·확인창이 열려 있어도 감시만 끝내므로 판정함
    ;  - 알아 둘 점: 다른 작업(F2 등) 중이라 감시가 쉬는 사이 통화가 연결됐다가 끝나 '후처리'가 된 경우도 같은 모양이라 감시가 끝남
    ;  - 판정 불가(-1, 스캔 실패)는 상태 글자가 ""라 '후처리' 연속 횟수를 처음부터 다시 셈 (CallWaitCancelStep)
    ;  - (c85로 창 바뀜 확인을 뺐으므로, 못 찾는 틈 없이 소프트폰 창이 바뀐 경우 앞 창에서 본 '대기' 뒤 새 창의 '후처리' 2번으로 끝날 수 있음 - 원자료 #85 받아들인 동작)
    r := CallWaitCancelStep(CallWaitSawWait, CallWaitAfterCnt, softStatus)
    CallWaitSawWait := r.sawWait, CallWaitAfterCnt := r.afterCnt
    if (r.stop) {
        if (!IsWaitingCall)   ; 그 사이 F1·Esc 두 번이 끼어들어 이미 끝남 -> 그 안내를 덮지 않음
            return
        StopSoftphoneCallWatcher()
        ; 문구는 사실만 ('후처리'로 바뀜) - 사용자가 취소한 경우 말고도 감시가 쉬는 사이 통화가 끝난 경우 등이 같은 모양 (검토 지적 2026-10-22)
        Tip("❌ [F1] 콜대기 끝 (소프트폰 '후처리')", 2000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        Log("F1   소프트폰 상태 글자 '대기' -> '후처리' -> 콜대기 감시 끝")
    }
}

; (0.6.0 사용자 선택 H1-3 - 2026-11-07: F2 계약번호 확인창이 떠 있는 동안 통화 연결만 기억하던 ConfirmCallScanTick(300ms 타이머 - c86)을 뺌
;  - 그 사이 끝난 통화를 1회 기록하려고 둔 것 / 확인창·F2가 끝난 뒤 아직 통화중이면 콜대기 감시가 지금처럼 기록, 끝났으면 '후처리'로 콜대기 끝 - 원문은 git 0.5.0)

; ==========================================================
; [F1 보조] 통화 연결 감지 후 화면이 아직 직전 고객이거나 인입번호가 아직 안 보일 때 백그라운드 재확인 (c87 두기)
;  - 창 활성화/탭 전환/키 입력 없이 UIA로 인입번호만 0.5초마다 읽음 (약 재확인초 - [옵션] 재확인초, 기본 10)
;  - kind: "samePhone" = 화면이 아직 직전 고객 번호 / "noPhone" = 인입번호가 아직 보이지 않음 (상담 화면 로딩 중)
;  - 다른 매크로 진행 중이거나 팝업(증상 선택 등)이 열려 있으면 그 주기는 건너뜀
;  - 끝내는 기준: RecheckDone (재확인초가 지나고 재확인초 x 1.2회 이상 확인했을 때, 최대 재확인초 x 3)
;  - 새 인입번호가 보이면 고객정보 추출(F1 본작업) 1회 실행 / F1: 즉시 수동 진행, Esc: 취소
;  - v7 (2026-10-23): [옵션] 재확인초를 시작할 때 담아 둠(StaleRecheck.sec - 도중에 설정이 바뀌어도 이번 재확인은 그대로, 대기배율은 곱하지 않음)
;    / 끝 안내를 멈춤 도우미로 (기록 없이 끝나는 것도 '멈춤' - 로그 STOP 줄 + 오류 파일, 작업 없는 타이머라 이름은 'F1 직전 고객 화면 재확인')
; ==========================================================
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 안내는 한 줄 - 직전 고객 번호(예전 shownPhone 인자)를 보이지 않음
;    · 7.4.0 점검 sweep-2: 화면이 직전 고객 번호(samePhone)면 '📞 [F1] 화면이 직전 고객 번호 (F1: 다시 기록 / Esc: 취소)'(0.6.0 - 예전 '⏳ [F1] 같은 번호 …') (F1이 화면의 그 고객을 다시 기록함을 알게)
;      / 번호가 아직 안 보임(noPhone)만 '📞 [F1] 새 번호 기다림 약 N초 (F1: 기록 / Esc: 취소)'(0.6.0 기호 ⏳ -> 📞)
StartStalePhoneRecheck(targetHwnd, kind := "samePhone") {
    global StaleRecheck, StaleRecheckSec
    sec := StaleRecheckSec   ; [옵션] 재확인초 (기본 10, 3~30)
    StaleRecheck := { active: true, hwnd: targetHwnd, startTick: A_TickCount, checks: 0, kind: kind, sec: sec }
    PerfTickRun("재확인")   ;@실사용 빼기 - 0.12.0 무게 측정: 감시를 (다시) 켬 - 앞 틱과의 사이를 밀림으로 세지 않음 ([파트 0-3])
    SetTimer(StalePhoneRecheckTick, 500)
    Tip((kind == "noPhone") ? "📞 [F1] 새 번호 기다림 약 " sec "초 (F1: 기록 / Esc: 취소)" : "📞 [F1] 화면이 직전 고객 번호 (F1: 다시 기록 / Esc: 취소)", 0, "recheck")   ; (0.6.0 T1 재확인 바탕 안내 / 기호 ⏳ -> 📞)
}

; [재확인 끝낼지] #87 + [옵션] 재확인초 - sec초가 지나고 sec x 1.2회 이상 확인했거나, sec x 3초가 지나면 끝
;  - 기본 10초면 v6와 같음 (10초 + 12회 / 최대 30초 - 흉내 시험으로 0~35초·0~70회 전부 같음을 확인)
;  - 화면·전역 변수를 쓰지 않는 계산만 (화면 없는 시험으로 확인)
RecheckDone(elMs, checks, sec) => (elMs > sec * 1000 && checks >= Round(sec * 1.2)) || elMs > sec * 3000

; [통화 연결 때 '이전 고객 화면' 번호인지] 빠른 모드(새 통화) F1과 직전 고객 화면 재확인이 같은 기준으로 판단
;  - 현재 인입번호 / 마지막 F1 기록 번호(변수삭제로 지우지 않음) / 콜대기 직전 화면 번호 중 하나와 같으면 이전 고객
;  - 0.5.0 점검 v50-k4: CurrentPhoneNumber는 보지 않음 (Shift+F1은 연락처 카드 번호 - 화면 인입번호 기준만: LastRecordedPhone(F1 기록 때 CurrentPhoneNumber와 같은 값을 넣고 변수삭제로 지우지 않음)·CallWaitBasePhone)
;    / F1은 CurrentPhoneNumber == LastRecordedPhone이라 예전과 같음 (변수삭제는 CurrentPhoneNumber만 지워 예전에도 LastRecordedPhone으로 비교 / 상태 파일 LastPhone 없으면 CurrentPhoneNumber 값으로 되살림)
IsOldCustomerPhone(phone) {
    global LastRecordedPhone, CallWaitBasePhone
    return (phone != "" && (phone == LastRecordedPhone || phone == CallWaitBasePhone))
}

StopStalePhoneRecheck() {
    global StaleRecheck
    SetTimer(StalePhoneRecheckTick, 0)
    StaleRecheck.active := false
    TipBg.recheck := ""   ; 0.6.0 UI/UX T1: 재확인 바탕 안내를 비움
}

StalePhoneRecheckTick() {
    global StaleRecheck, IsMacroRunning, IsConfirming
    perfT := PerfTick("재확인", 500)   ;@실사용 빼기 - 0.12.0 무게 측정: 이 틱의 시간·밀림 (함수가 끝나 perfT가 사라질 때 잼 - [파트 0-3])
    rc := StaleRecheck          ; 이번 주기의 재확인 (스캔 도중 Esc·F1로 끝나거나 새 재확인으로 바뀌었는지 아래에서 비교)
    if (!rc.active) {
        SetTimer(StalePhoneRecheckTick, 0)
        return
    }
    ; 다른 매크로 진행 중 / 팝업 열림 / 사용자가 방금 키보드·마우스를 조작한 경우(0.8초 이내)는 이번 주기 건너뜀
    ; (진행 중인 작업이나 사용자 입력 사이에 고객정보 추출·탭 이동이 끼어들지 않도록)
    ;  - 다른 작업(F2 진행·증상 팝업)에 양보한 주기는 확인 횟수에 셈 -> 그 작업이 재확인초를 넘기면 끝난 뒤 첫 주기에 기록 없이 종료 (v4와 같음)
    ;  - 사용자가 방금 조작한 주기만 세지 않음 (타이핑 중 몇 번 못 보고 끝나는 것 방지)
    ;  - 팝업에서 고른 작업이 시작되는 중(PopupManager.Busy - 팝업은 닫혔지만 매크로 시작 전)도 양보
    ;  - [점검 A3 2026-10-24] 확인창·안내창이 떠 있는 동안(IsConfirming)도 양보 (멈춤 안내창 중에 재확인 끝 멈춤이 겹치지 않게 - 그 주기도 셈)
    if (IsMacroRunning || IsConfirming || PopupManager.IsOpen || PopupManager.Busy) {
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
    if RecheckDone(el, rc.checks, rc.sec) {
        StopStalePhoneRecheck()
        ; [멈춤 기록] 작업 없는 타이머 -> run 이름으로 기록 (EndMacro 없음)
        ;  (점검 뒤 공통 고침: StopRecord의 '두 번째 파일 안 씀'은 기록한 작업 이름이 같을 때만 -> 앞 작업의 기록 표시를 따로 비우지 않음)
        ;  - 0.9.0 점검 gap-2 (사용자 결정 '세일즈포스 탭을 끌어낸 경우 안내'를 이 멈춤에도): 인입번호가 끝내 안 보였고 상담 창 제목에 아직 'CSMS'면
        ;    (자동 감지 F1의 2차가 ^1을 보낸 뒤 - 등록된 상담 창에 CSMS만 남았을 수 있음) 할 일만 'Alt+Q로 … 다시 등록 뒤 F1' + 로그 한 줄 (동작은 그대로)
        sfGone := false
        if (rc.kind == "noPhone") {
            t := ""
            try t := WinGetTitle("ahk_id " rc.hwnd)
            if (sfGone := InStr(t, "CSMS") ? true : false)
                Log("F1   재확인 끝에도 상담 창 제목에 CSMS - 세일즈포스 탭이 이 창에 없을 수 있음 (할 일: Alt+Q로 다시 등록)")
        }
        StopMacro((rc.kind == "noPhone") ? "재확인 " rc.sec "초 동안 인입번호가 보이지 않음" : "재확인 " rc.sec "초 동안 화면이 직전 고객 번호 그대로"
            , { run: "F1 직전 고객 화면 재확인", step: "직전 고객 화면 재확인", done: "고객정보를 HUD에 넣지 않았습니다"
              , els: { hwnd: rc.hwnd, cts: [50007, 50019] }   ; 7.4.0: 화면 안내는 툴팁 한 줄 '⚠️ [F1] 멈춤 (로그 확인)'
              , todo: (rc.kind != "noPhone") ? "같은 고객 재인입이면 F1" : sfGone ? "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 F1" : "1번 탭 화면 확인 뒤 F1" })   ; 7.4.0 점검 wrap-1: 할 일은 로그 'TODO [F1] …'
        return
    }
    ; 스캔 도중 끼어든 Esc(취소)·F1(수동 기록)·다른 작업이 재확인을 끝냈거나 바꿨으면 이 주기는 그냥 끝냄
    ;  (취소했는데 자동 기록 / 수동 기록 직후 1번 탭으로 되돌아가 중복 기록을 유도하는 것 방지)
    StillMine() => (rc.active && rc == StaleRecheck && !IsMacroRunning && !IsConfirming && !PopupManager.IsOpen && !PopupManager.Busy)
    ; 상담 창이 닫혔거나 통화가 이미 끝났으면 재확인 중단 (끊긴 콜 뒤 다른 고객 화면이 자동 기록되는 사고 방지)
    ;  - 소프트폰 스캔 실패(판정 불가 -1)는 '통화 끝'으로 보지 않고 다음 주기에 다시 확인
    ;  - 멈춤이 아니라 정상 끝 (툴팁만 - 오류 파일 없음)
    softHwnd := GetSoftphoneChromeHwnd()
    inCall := softHwnd ? IsSoftphoneInCall(softHwnd) : 0
    if !StillMine()
        return
    if (inCall == -1 && WinExist("ahk_id " rc.hwnd))
        return
    if (!WinExist("ahk_id " rc.hwnd) || !softHwnd || inCall != 1) {
        StopStalePhoneRecheck()
        Tip("❌ [F1] 통화 끝 - 기록 안 함 (재확인 끝)", 2000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27) / 0.6.0 점검 C11: 콜대기 쪽 '기록 안 함'과 같은 꼴
        return
    }
    ; 화면에 보이는 요소의 새 인입번호일 때만 자동 기록 (v7 결정 c37: 화면 밖 번호는 엔진이 돌려주지 않음 - 숨은 이전 워크스페이스 번호 제외)
    ;  - 0.12.0 (사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" - 메인 조사 w-3 A): 틱마다 '인입번호'가 든 요소만 읽어
    ;    번호만 봄(FlowScan.ScanIncomingPhone) -> 새 번호가 보인 틱에만 지금 전체 읽기(ExtractCustomerInfo)를 한 번 더 해 그 결과가 여전히 새 번호일 때 preInfo로 넘김
    ;    (새 번호를 본 읽기와 전체 읽기 사이에 화면이 바뀌면 그 틱은 넘기고 다음 틱 - 기록이 0.5초 늦을 수 있음 / 좁힌 조건을 못 쓰면 0 -> 지금처럼 틱마다 전체 읽기)
    np := FlowScan.ScanIncomingPhone(rc.hwnd)
    if IsObject(np) {
        if !StillMine()
            return
        if (np.phone == "" || IsOldCustomerPhone(np.phone))
            return                                              ; 새 번호 없음 -> 다음 틱 (전체 읽기 안 함)
        info := IsObject(np.full) ? np.full : FlowScan.ExtractCustomerInfo(rc.hwnd)   ; (전체판 처음 20번 견주기에서 이미 읽었으면 그것)
    } else
        info := FlowScan.ExtractCustomerInfo(rc.hwnd)
    if !StillMine()
        return
    if (info.phone != "" && !IsOldCustomerPhone(info.phone)) {
        recheckHwnd := rc.hwnd
        StopStalePhoneRecheck()
        ExtractCustomerInfo(true, false, info, recheckHwnd)   ; 방금 읽은 화면으로 1차 추출을 대신함 (1차 조건은 그대로 다시 검사)
    }
}

; [새 통화 = 직전 고객의 계약번호·제품군·AI 추천 기억 지우기] c97 두기 - v6 세 곳(직전 고객 화면·번호 못 찾음·기록 성공)을 하나로
;  (F2가 직전 고객 계약번호를 확인 없이 넣지 않도록 / 인입번호는 다음 비교 기준으로 남김 - 호출부가 저장·HUD)
;  - 7.3.0 (사용자 2026-10-27): 직전 고객 생년월일(CurrentBirthDate)도 지움 (새 통화 - F1이 CSMS에서 다시 읽음)
ForgetPrevContract() {
    global CurrentContractNo, CurrentProductGroup, AiClickContract, CurrentBirthDate
    CurrentContractNo := "", CurrentProductGroup := "", AiClickContract := "", CurrentBirthDate := ""
}

; [앞 고객 CSMS 값 지우기] 7.6.0 (사용자 2026-10-27) - F1 고객정보 추출을 시작할 때 HUD 'CSMS' 줄의 이름·종류(0.0.1: + 계약자 전화번호)와 '주소' 줄을 바로 '-'로
;  (앞 고객의 CSMS 값이 새 인입 줄과 함께 보이지 않게 - CSMS 결과가 나오면 ExtractCustomerInfo가 다시 넣음)
;  - 계약번호·제품군은 여기서 지우지 않음 (지금처럼 새 통화·기록 성공 때 ForgetPrevContract - F2·이력셋 제목이 쓰는 값이라 지우는 때를 바꾸지 않음)
;  - 7.8.0 점검 f11: 이 값도 상태 파일에 저장하므로 지운 뒤 저장 (지운 직후 새로고침해도 앞 고객 CSMS 값이 되살아나지 않게)
ForgetCsmsInfo() {
    global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentBirthDate, CurrentContractEnd
    CurrentCsmsName := "", CurrentCsmsKind := "", CurrentCsmsAddr := "", CurrentCsmsPhone := ""
    CurrentContractEnd := ""   ; 0.10.0: 계약종료일도 (HUD CSMS 줄 맨 끝 - 앞 고객 값이 남지 않게)
    CurrentBirthDate := ""   ; 0.5.0 (점검 A2 - 사용자 '함께 지움'): 생년월일·사업자번호도 (0.4.0~0.9.0 HUD CSMS 줄 맨 끝에 보였음 - 0.10.0부터 물결 메뉴 [F5]만, 앞 고객 값이 남지 않게)
    SaveSessionState()
    UpdateHud()
}

; [CSMS 값 넣기] ForgetCsmsInfo의 반대 - CSMS 결과의 생년월일·이름·종류·주소·계약자 전화번호·계약종료일을 HUD 값에 넣고 HUD·상태 파일 (F1 CSMS 결과·Shift+F1 CSMS 읽기가 함께 씀)
;  - 이름·주소·계약종료일은 한 줄로 고른 값(OneLineText) / 전화번호는 숫자만 / 종류는 받은 그대로 ('계약자'·'실사용자')
;  - 0.6.0 전반 점검 C3 (사용자 2026-11-07 '추천대로'): 두 흐름에 같은 5줄이 따로 있던 것을 하나로 (값이 늘면 이 함수와 ForgetCsmsInfo만 고침 / 넣는 순서·저장 그대로)
;  - 0.10.0 (사용자 2026-11-10): endDate = 계약종료일 (ScanCsmsResult endDate - 주소와 같은 계약) -> CurrentContractEnd (HUD CSMS 줄 맨 끝)
CsmsSetInfo(birth, name, kind, addr, phone, endDate) {
    global CurrentCsmsName, CurrentCsmsKind, CurrentCsmsAddr, CurrentCsmsPhone, CurrentBirthDate, CurrentContractEnd
    CurrentBirthDate := birth
    CurrentCsmsName := OneLineText(name), CurrentCsmsKind := kind, CurrentCsmsAddr := OneLineText(addr)
    CurrentCsmsPhone := RegExReplace(phone, "\D")
    CurrentContractEnd := OneLineText(endDate)
    UpdateHud()
    SaveSessionState()
}

; ==========================================================
; [F1 본작업] 메인 상담창 1번 탭 고객정보 순수 UIA 추출 -> HUD 값·상태 파일 -> 2번 탭 이동 -> CSMS 전화번호 조회 -> CSMS 결과를 HUD에
;  - 읽는 곳: 상담 창 1번 탭(인입번호·ARS 구분·인사말 이름·ARS 확인 문구 - 화면 안 요소만, c37)
;    / 넣는 곳: HUD 값(이름·전화번호·인입유형·본인확인)·HK_config.ini [Session]·클립보드(인입번호), 2번 탭 CSMS 입력칸
;  - 7.8.0 (사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어 - 메모장 로직을 다 빼줘'):
;    업무.txt 첫 줄·둘째·셋째 줄 쓰기와 그 준비(메모장 창·탭 찾기·열기·본문 읽기·붙여넣기 확인)를 모두 뺌 (WriteToNotepad·WriteNotepadSecondLine·CsmsNoteLines)
;    -> 메모장 단계 실패 멈춤('업무.txt 기록 실패/확인 필요'·'완료(업무.txt 둘째·셋째 줄 …)')과 둘째 줄 뒤 상담 크롬 창을 다시 앞으로 가져오기도 없어짐
;    / 끝나면 클립보드는 인입번호(그대로)
;  - 1차 (UIA 백그라운드): 창 활성화(ActivateWin) 및 키 입력 없이 DOM에서 직접 추출 시도 (창 제목이 CSMS면 건너뜀 - 최적화 F1-3)
;  - 2차 (탭 전환 후 UIA 다시 읽기): 1번 탭이 아니거나 콜 인입 화면 로딩 중일 때만 창 활성화 + Ctrl+1 후 받을 수 있는 인입번호가 보일 때까지
;    (빠른 모드 4초 + 10회 / 수동 1.6초 + 4회, 한도 x 대기배율 - w101: Ctrl+1 뒤 고정 120/180ms 대기 없음, c88: 공통 WaitUntil)
;    (CSMS 탭에서 왔을 때만 Ctrl+1 뒤 창 제목이 바뀔 때까지 최대 60ms - 최적화 F1-3)
;  - 보완: 이름·ARS 구분이 비었거나 'ARS 이름 일치 Y'인데 확인 문구가 아직 없으면 최대 3초 x 대기배율·새 읽기 7회 이상 다시 읽음 (c88 - 예전 1.5초이던 경우가 3초로 늘 수 있음)
;    (첫 회는 읽지 않고 200ms 뒤부터 읽음 - 최적화 F1-2, 7.0.0의 8회 중 첫 회는 같은 화면 다시 읽기라 새 읽기 수는 그대로)
;  - [옵션] CSMS조회 = 끄기 (Q3 답 (가)): 2번 탭으로 옮기기까지 하고 조회만 건너뜀
;  - 멈춤은 모두 StopMacro 한 길 (design_f1 4장 표) / CSMS 부분 실패는 고객정보 추출(HUD)이 끝났으므로 결과 '완료(CSMS 조회 못 함)' + 오류 파일
;    (7.7.x까지는 '업무.txt 기록이 끝났으므로' - 결과 글은 선입력 판정(KeyQueueExpect)이 보므로 그대로)
;  - 7.3.0 (사용자 2026-10-27 - F1 CSMS 기능 1·2): CSMS '조회' 뒤 결과를 기다림(최대 5초 x 대기배율) -> 계약자로 없으면 실사용자로 한 번 더
;    -> 결과가 있으면 생년월일 변수(CurrentBirthDate) + HUD CSMS 이름·종류·주소 (7.3.0~7.7.x는 업무.txt 둘째·셋째 줄도 - 7.8.0에서 뺌)
;       + 0.0.1 (사용자 2026-11-02): 계약자 전화번호 CurrentCsmsPhone (CSMS 오른쪽 '휴대폰번호' 묶음 번호, 숫자만 - HUD CSMS 줄에는 실사용자 결과이거나 인입번호와 다를 때 보임 - 0.10.0 HudPhoneShow)
;    -> 끝나면 클립보드는 인입번호, 상담 크롬 창(CSMS 탭)이 앞 / 결과 없음이면 HUD CSMS 값 없이 완료 안내
;    · '조회'를 누른 뒤 결과를 못 가리면 결과 '완료(CSMS 결과 확인 못 함)' + 오류 파일
;    · [옵션] CSMS조회 = 끄기면 새 동작 없음
;  - 7.6.0 (사용자 2026-10-27 - HUD 3줄): 시작하면 HUD CSMS 이름·종류·주소를 바로 비움(ForgetCsmsInfo) / 추출 성공 때 인입유형(ARS 구분)을 이름·전화번호와 함께 HUD 값으로
;    / CSMS 결과가 나오면 CSMS 이름·종류·주소를 HUD 값으로 넣고 HUD 갱신 (저장 파일은 그대로 - 새 값은 저장하지 않음)
; ==========================================================
;  - fast: 빠른 모드(새 통화 - 통화 연결 자동 감지·콜대기 중 F1) = 직전 고객 번호(IsOldCustomerPhone)는 받지 않음 (c97)
;  - fromWatcher: 자동 감지 - 화면이 직전 고객이거나 번호가 아직 없으면 창 조작 없이 백그라운드 재확인으로 넘김 (c87)
;  - preInfo/preHwnd: 직전 고객 화면 재확인 틱이 방금 읽은 화면 정보 (같은 창이면 1차 스캔 대신 사용, 1차 조건은 그대로 검사)
;  - (0.6.0 사용자 선택 H1-3: 미룬 통화가 끝난 뒤의 1회 기록 인자 callEnded를 뺌 - WatchSoftphoneCall이 더 부르지 않음)
;  - keyName·startNote: 0.2.0 점검 key-4·gap-2 (Shift+F1 - ShiftF1Read가 넘김) - 수동 멈춤 할 일의 다시 누를 키 이름 ("F1" / "Shift+F1" - F1은 업무예약·콜대기를 누름)
;               / startNote: 작업 시작(BeginMacro) 바로 뒤에 남길 로그 한 줄 (이번 작업 로그·오류 파일에 들어가게)
;               (작업 이름·툴팁 머리 [F1]은 그대로 - 선입력 판정(KeyQueueOnEnd 'F1 ')·짧은 이름(MacroShortName)이 작업 이름을 봄)
ExtractCustomerInfo(fast := false, fromWatcher := false, preInfo := 0, preHwnd := 0, keyName := "F1", startNote := "") {
    global CurrentCustomerName, CurrentPhoneNumber, LastRecordedPhone, CallWaitBasePhone
    global IsMacroRunning, BgStopNote, CsmsLookupOn
    global CurrentArsType, CurrentArsVerified   ; 7.6.0 HUD 새 값 (+ H7 본인확인) / (0.6.0 C3: CSMS 값·생년월일은 CsmsSetInfo가 넣어 이 함수의 global에서 뺌)
    global HudInPrev                            ; 0.6.0 UI/UX H1: HUD '인입' 줄이 앞 고객 값인지

    if !CanStartMacro(true)   ; 다른 매크로 진행 중이면 조용히 무시 (통화 감지/재확인 타이머에서도 호출됨)
        return
    ; 7.7.0 선입력 (사용자 2026-10-27): 통화 자동 기록(콜대기 감시 fromWatcher·직전 고객 재확인 preInfo)은 흐름에 없는 작업 -> 남은 키 취소
    ;  (F1로 직접 시작한 기록은 그대로 - 미리 누른 키는 이 기록이 끝난 뒤 이어서 들어감)
    if (fromWatcher || IsObject(preInfo))
        KeyQueueCancel("통화 자동 기록")
    BeginMacro("F1 고객정보 추출")
    if (startNote != "")   ; 0.2.0 점검 gap-2: Shift+F1 알림 줄을 이번 작업 로그에 (멈추면 오류 파일 '이번 작업 로그'에 남음)
        Log(startNote)
    runResult := ""   ; 완료·넘김 결과 (멈춤은 StopMacro가 '중단 - 이유'로 먼저 끝냄 - 이유에 고객 정보(번호·이름)를 넣지 않음)
    try {
        ; 0.6.0 UI/UX H1 (사용자 선택 2026-11-07): 인입 줄은 기록 성공 때 바뀌므로 그때까지 '이전'(회색)으로 - 그 전에 멈추거나 재확인으로 넘기면 계속 '이전'
        ;  (앞 고객 이름·번호를 새 고객 것으로 보고 붙이지 않게 / 끄는 곳: 아래 기록 성공 · 변수삭제(ResetSessionVariables) / 저장하지 않아 F12·다시 켜면 꺼짐)
        HudInPrev := true
        ForgetCsmsInfo()   ; 7.6.0: 앞 고객 CSMS 이름·종류·주소를 HUD에서 바로 '-'로 (인입 줄은 기록 성공 때 바뀜 - 그 전에 멈추면 앞 고객 인입 줄 그대로)
        ReleaseModifiers(fast ? 10 : 30)   ; 물리적 보조키 간섭 해제 대기
        Tip("🚀 [F1] 고객정보 읽는 중...", 0)   ; 7.1.3 툴팁 간소화: 완료 안내까지 이 툴팁 하나 ('CSMS 전화번호 조회 중' 툴팁은 뺌)

        SetStep("상담 창 찾기")
        targetHwnd := GetTargetChromeHwnd()
        if (!targetHwnd || !WinExist("ahk_id " targetHwnd)) {
            ; 0.9.0 점검 reg-6 + 사용자 선택 (2026-11-10): 못 정한 까닭(여럿·CSMS 화면인 창 있음)이면 그 이유·할 일 (WinRoleFail) / 없음은 지금 글
            f := targetHwnd ? 0 : WinRoleFail("main", keyName)
            StopMacro(f ? f.reason : "상담 크롬 창을 찾지 못함", { step: "상담 창 찾기", box: true, boxTitle: "알림"   ; 7.4.0: 안내창 '이유 + 할 일' 두 줄 (사용자 2026-10-27)
                , todo: f ? f.todo : "상담 창을 누르고 Alt+Q로 등록한 뒤 " keyName })   ; (0.2.0 점검 key-4: Shift+F1이면 Shift+F1)
            return
        }

        ; [Shift+F1 번호] 0.5.0 D (사용자 2026-11-06): Shift+F1 메인 길만 조회·HUD 번호를 인입번호 대신 세일즈포스 연락처 카드 '전화번호1' 번호로 (F1(자동·수동)은 그대로 인입번호)
        ;  - 받기 조건(1차 백그라운드 읽기·2차 창 앞으로 + ^1 + 기다림)을 '연락처 카드 전화번호1을 찾음'으로 (TakeInfo cardMode) - 인입번호·이름·ARS는 같은 화면에서 읽히는 대로
        ;  - D 보완 (사용자 2026-11-06 '카드 번호로 진행 (추천)' - '인입번호가 없어도 전화번호1만 있으면 HUD에 넣고 CSMS를 조회. 이름은 보이는 대로, 인입 유형·(확인)은 빈 칸'):
        ;    인입번호가 없으면 인입 유형·(확인)은 빈 값, 보완 대기(Sup)는 건너뜀(인입번호로 같은 화면인지 볼 수 없어 3초 한도까지 늦어지지 않게)
        ;  - 카드 번호를 못 찾으면(인입번호 유무와 상관없이) D 멈춤 이유 셋 + 화면 읽기 실패 (ContactCardPick) - '1번 탭 인입번호 못 찾음' 대신
        cardMode := (keyName == "Shift+F1")
        SetStep(cardMode ? "연락처 카드 번호 읽기" : "인입번호 읽기")
        phoneNum := "", custName := "", nameSrc := "", arsType := ""
        inPhone := "", lastCard := 0          ; inPhone: 화면 인입번호 (F1은 phoneNum과 같음) / lastCard: 마지막 연락처 카드 읽기 (Shift+F1 - 못 찾은 이유·개수)
        arsSeen := false                       ; 'ARS 구분' 항목은 있는데 값이 원래 비어 있음 (아래 보완 대기에서 기다리지 않음)
        verified := false, arsNameY := false   ; ARS 본인확인 안내 문구 표시 여부 / ARS 이름 일치여부 Y
        ; 화면에서 읽은 정보를 받을지 판정 후 받음 (1차·2차 공통) - 빠른 모드: 이전 고객 번호는 자동 기록 안 함
        ;  (닫힌 함수가 바꾸는 바깥 변수는 모두 위에서 먼저 대입해 둠 - ahk-dev 함정)
        TakeInfo(info) {
            if (cardMode) {                      ; 0.5.0 D: 카드 '전화번호1'을 찾으면 받음 (CSMS 탭이 앞이라 읽지 않은 1차 { phone: "" }는 건너뜀)
                if !(info.HasOwnProp("ok") && info.ok)   ; 점검 v50-k2: 상담 화면 읽기가 성공했을 때만 (실패를 '인입번호 없음'으로 보지 않게)
                    return false
                lastCard := FlowScan.ScanContactCardPhone(targetHwnd)
                if (lastCard.phone == "")
                    return false
                phoneNum := lastCard.phone, inPhone := info.phone, custName := info.name, nameSrc := info.nameSrc
                if (inPhone == "")                 ; D 보완: 인입번호 없음 -> 인입 유형·(확인) 빈 값 (보완 대기도 건너뜀 - 아래 NeedMore)
                    arsType := "", arsSeen := true, verified := false, arsNameY := false
                else
                    arsType := info.ars, arsSeen := info.arsSeen, verified := info.verified, arsNameY := info.arsNameY
                return true
            }
            if !(info.phone != "" && (!fast || !IsOldCustomerPhone(info.phone)))
                return false
            phoneNum := info.phone, inPhone := info.phone, custName := info.name, nameSrc := info.nameSrc, arsType := info.ars
            arsSeen := info.arsSeen, verified := info.verified, arsNameY := info.arsNameY
            return true
        }

        ; [1차] 창 활성화 및 키 입력 없이 백그라운드 UIA 즉시 추출 (메인 상담창이 이미 1번 탭에 있으면 창 전환조차 없이 끝)
        ;  - 최적화 F1-3 (2026-10-24): 창 제목에 CSMS가 있으면(2번 탭이 앞) 1차 읽기를 건너뛰고 바로 2차 (읽어도 인입번호가 없음 - 콜대기 전 기준 번호 읽기와 같은 판정)
        ;    (재확인 틱이 방금 읽은 화면(preInfo)은 그대로 씀 / 최소화 조건은 넣지 않음 - 최소화된 창도 웹 문서 길로 읽혀 1차가 될 수 있음)
        csmsTitle := ""   ; CSMS 탭이 앞일 때의 창 제목 (2차가 ^1 뒤 제목이 바뀌는지 비교만 - 로그에 남기지 않음)
        sent1 := false    ; 0.9.0: 2차에서 ^1을 보냈는지 (아래 SfTabGone)
        ; [세일즈포스 탭 없음 짐작] 0.9.0 (사용자 2026-11-10 - 세일즈포스 탭을 끌어낸 경우 안내): ^1을 보냈는데도 상담 창 제목에 아직 'CSMS'
        ;  -> 세일즈포스 탭을 끌어내 등록된 상담 창에 CSMS만 남은 경우일 수 있음 -> 인입번호·카드 번호를 못 찾았을 때 할 일만 'Alt+Q로 … 다시 등록'으로 (동작은 그대로 멈춤)
        ;  (제목은 비교만 - 로그에 남기지 않음)
        SfTabGone() {
            if (!sent1)
                return false
            t := ""
            try t := WinGetTitle("ahk_id " targetHwnd)
            if !InStr(t, "CSMS")
                return false
            Log("F1   ^1 뒤에도 상담 창 제목에 CSMS - 세일즈포스 탭이 이 창에 없을 수 있음 (할 일: Alt+Q로 다시 등록)")
            return true
        }
        if (IsObject(preInfo) && preHwnd == targetHwnd) {
            uiaInfo := preInfo
        } else {
            try csmsTitle := WinGetTitle("ahk_id " targetHwnd)
            if !InStr(csmsTitle, "CSMS")
                csmsTitle := ""
            uiaInfo := (csmsTitle != "") ? { phone: "" } : FlowScan.ExtractCustomerInfo(targetHwnd)
        }
        TakeInfo(uiaInfo)

        ; [2차] 다른 탭에 있었거나 콜 인입 탭 렌더링 대기 중 -> 창 활성화 + Ctrl+1 -> 받을 수 있는 인입번호가 보일 때까지 다시 읽음
        if (phoneNum == "") {
            wasActive := WinActive("ahk_id " targetHwnd)
            if !ActivateWin(targetHwnd) {
                StopMacro("상담 크롬 창을 앞으로 가져오지 못함", { step: "상담 창 앞으로", box: true, boxTitle: "알림"
                    , todo: "상담 창을 확인한 뒤 " keyName "을 다시 누르세요" })
                return
            }
            Sleep(wasActive ? 20 : 50)
            Send("^1")
            sent1 := true
            ; 최적화 F1-3: CSMS 탭에서 왔으면 크롬이 ^1을 처리할 때까지(창 제목이 바뀔 때까지) 최대 60ms 본 뒤 첫 읽기 (F2 ^1 뒤와 같은 방식 - 첫 읽기가 CSMS 화면을 읽지 않게)
            if (csmsTitle != "")
                WaitUntil(() => WinTitleChanged(targetHwnd, csmsTitle), 60, 10, 1)
            WaitUntil(() => TakeInfo(uiaInfo := FlowScan.ExtractCustomerInfo(targetHwnd)), WaitMs(fast ? 4000 : 1600), 200, fast ? 10 : 4)
            if (!IsMacroRunning)
                return
        }

        ; 0.5.0 점검 v50-k2: 카드는 받았는데 인입번호가 비었으면 덜 그려진 화면일 수 있어 짧게(0.4초 x 대기배율) 한 번 더 - 보이면 인입번호·ARS도 받음
        if (cardMode && phoneNum != "" && inPhone == "") {
            m := 0
            if WaitUntil(() => ((m := FlowScan.ExtractCustomerInfo(targetHwnd)).ok && m.phone != ""), WaitMs(400), 100, 2) {
                inPhone := m.phone, arsType := m.ars, arsSeen := m.arsSeen, verified := m.verified, arsNameY := m.arsNameY
                if (custName == "" && m.name != "")
                    custName := m.name, nameSrc := m.nameSrc
                Log("F1   Shift+F1 인입번호가 늦게 보임 -> 인입번호·ARS도 받음")
            }
            if (!IsMacroRunning)
                return
        }
        if (phoneNum == "" && cardMode) {   ; 0.5.0 D: 카드 번호 못 찾음 -> 사용자 '멈추고 안내' (HUD·CSMS 조회 없이 - 인입번호 유무와 상관없이)
            card := IsObject(lastCard) ? lastCard : FlowScan.ScanContactCardPhone(targetHwnd)
            cWhy := (card.why != "") ? card.why : "상담 화면 읽기 실패"   ; 점검 v50-k2: 카드는 보이는데 상담 화면 읽기(ok)가 끝내 실패한 경우 (TakeInfo가 받지 않음)
            Log("F1   Shift+F1 연락처 카드 번호 못 찾음 - " cWhy " (제목 " card.titleN "개 · 링크 " card.linkN "개 · 짝 " card.pairN "개)")
            StopMacro("연락처 카드 번호 못 찾음 (" cWhy ")", { step: "연락처 카드 번호 읽기", box: true, boxTitle: "알림"
                , els: { hwnd: targetHwnd, cts: [50005], want: ["전화하려면 클릭"] }   ; (점검 v50-k3·d1: 제목 글자는 라벨 목록 밖이라 늘 '없음' - 링크 앞부분만, 번호는 길이만)
                , todo: SfTabGone() ? "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 Shift+F1" : "세일즈포스 연락처 카드 확인 뒤 Shift+F1" })   ; (0.9.0 세일즈포스 탭 없음 안내 - 39자)
            return
        }
        if (phoneNum == "") {
            ; 빠른 모드 = 새 통화: 번호를 못 받았어도 직전 고객 계약번호·제품군·AI 기억은 지움 (c97 - F2가 직전 계약번호를 넣지 않게)
            ;  (인입번호는 다음 확인 때 '직전 고객' 비교 기준으로 유지)
            if (fast) {
                ForgetPrevContract()
                SaveSessionState()
                UpdateHud()
            }
            same := (fast && IsOldCustomerPhone(uiaInfo.phone))   ; 화면이 아직 직전 고객 번호
            if (fromWatcher) {   ; 자동 감지: 안내창 대신 창 조작 없이 백그라운드 재확인으로 넘김 (c87 - fromWatcher는 늘 fast)
                runResult := same ? "넘김 - 백그라운드 재확인(화면이 아직 직전 고객 번호)" : "넘김 - 백그라운드 재확인(인입번호 아직 안 보임)"
                StartStalePhoneRecheck(targetHwnd, same ? "samePhone" : "noPhone")
                return
            }
            why := same ? "화면이 직전 고객 번호(기록 안 함)" : "1번 탭 인입번호 못 찾음(기록 안 함)"
            opt := { step: "인입번호 읽기", done: fast ? "직전 고객 계약번호·제품군 기억을 지웠습니다" : "", els: { hwnd: targetHwnd, cts: [50007, 50019] } }
            ; 7.4.0 툴팁 간소화 (사용자 2026-10-27): 직전 고객 화면은 툴팁 한 줄 '⚠️ [F1] 멈춤 (로그 확인)' (0.6.0 H1-3: 미룬 통화가 끝난 경우(callEnded)는 뺌)
            ;  (화면의 직전 고객 번호는 뺌) / 번호를 못 찾은 수동 F1만 안내창
            ;  - 7.4.0 점검 lib-3·tips-2·wrap-1: 예전 안내의 할 일은 로그 'TODO [F1] …'·오류 파일 '할 일:'로 (직전 고객 = 재인입이면 F1)
            if (same)
                opt.todo := "같은 고객 재인입이면 F1 한 번 더"
            else
                opt.box := true, opt.boxTitle := "알림", opt.todo := SfTabGone() ? "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록 뒤 " keyName : "1번 탭 화면을 확인한 뒤 " keyName "을 다시 누르세요"   ; (0.2.0 점검 key-4 / 0.9.0 세일즈포스 탭 없음 안내)
            StopMacro(why, opt)
            return
        }

        ; [보완] 고객명 / ARS 구분 / ARS 확인 문구가 늦게 그려지는 경우 (c88 - 공통 WaitUntil 1개: 최대 3초 x 대기배율, 새 읽기 최소 7회)
        ;  - 조건 함수 안에 v6 규칙 셋을 그대로: 번호가 빈 회차는 무효(다시 봄) / 번호가 다른 값으로 바뀌면 그만(다른 고객) / 빈 값만 채워 모음
        ;  - ARS 확인 문구: 'ARS 이름 일치여부'가 Y인데 문구가 아직 안 보이면 기다림 (Y가 아니면 문구가 뜨지 않는 고객이라 기다리지 않음)
        ;  - ARS 구분 값이 원래 비어 있는 고객(arsSeen)은 ARS 구분을 기다리지 않음 (기록마다 늦어지지 않도록)
        ;  - 최적화 F1-2 (2026-10-24): 첫 회는 읽지 않고 거짓 (1차·2차가 방금 읽은 같은 화면을 다시 읽지 않음 - 200ms 쉰 뒤부터 읽음)
        ;    -> 최소 횟수는 '첫 회 + 읽기 7회'로 넘겨 새 읽기 수(7.0.0과 같음)·한도 3초·'보완 대기 끝' 기록은 그대로
        NeedMore() => !(cardMode && inPhone == "") && (custName == "" || (arsType == "" && !arsSeen) || (!verified && arsNameY))   ; (0.5.0 D 보완: 인입번호 없는 Shift+F1은 보완 대기 안 함)
        supFirst := true
        Sup() {
            if (supFirst) {
                supFirst := false
                return false
            }
            more := FlowScan.ExtractCustomerInfo(targetHwnd)
            if (more.phone == "")
                return false
            if (more.phone != inPhone)          ; (0.5.0 D: 화면 인입번호로 같은 화면인지 봄 - Shift+F1은 phoneNum이 카드 번호)
                return true
            if (custName == "" && more.name != "")
                custName := more.name, nameSrc := more.nameSrc
            if (arsType == "")
                arsType := more.ars
            if (!arsSeen)
                arsSeen := more.arsSeen
            if (!verified)
                verified := more.verified
            if (!arsNameY)
                arsNameY := more.arsNameY
            return !NeedMore()
        }
        if NeedMore() {
            WaitUntil(Sup, WaitMs(3000), 200, 1 + 7, "보완")   ; 이름·ARS가 원래 없는 고객이면 늘 한도까지 - 단계 기록은 '보완 대기 끝' (3차 점검 T4)
            ;  1 + 7 = 읽지 않는 첫 회 + 새 읽기 7회 (7.0.0의 8회 중 첫 회는 1차·2차와 같은 화면을 다시 읽은 것 -> 새 읽기 수는 같고 그 1회만큼 빠름,
            ;  '1 + 8'이면 읽기가 0.2초 넘게 걸리는 PC에서 이름 없는 고객마다 0.2초 늦어짐 - 최적화 점검 B1 2026-10-24)
            if (!IsMacroRunning)
                return
        }

        ; [ARS 본인확인 표기] 안내 문구("ARS를 통해 이름 및 전화번호가 확인된 고객입니다")가 화면에 보이면 HUD '인입' 줄 이름 뒤 '(확인)' (CurrentArsVerified)
        ;  - 세션 변수(CurrentCustomerName)에는 이름만 저장 -> HUD / 이력셋 {고객명} 치환 / 물결 키 메뉴 '인입 이름' 붙여넣기에는 (확인)이 붙지 않음
        ;  - (v7 결정 c82: ARS 문구 결과 기록 줄을 뺌 / 7.8.0: 업무.txt 첫 줄 '이름(확인)' 기록을 뺌 - HUD 표시만 남음)
        ; [Shift+F1 번호 로그] 0.5.0 D - 위 TakeInfo(cardMode)가 카드 '전화번호1' 번호로 받음 (번호 값은 남기지 않음 - 자리 수·인입번호 같음/다름/없음·개수만)
        ;  - 개발 결정: LastRecordedPhone(다음 통화 '직전 고객 화면' 비교 기준)은 화면 인입번호(inPhone) - 카드 번호로 바꾸면 비교가 어긋남 (F1은 같은 값)
        ;    / D 보완: 인입번호가 없으면 바꾸지 않고 앞 값 그대로 (비우거나 카드 번호로 바꾸지 않음 - 아래)
        if (cardMode)
            Log("F1   Shift+F1 -> 연락처 카드 '전화번호1' 번호로 HUD·조회 (" StrLen(phoneNum) "자리 · 인입번호 " ((inPhone == "") ? "없음" : (phoneNum == inPhone) ? "같음" : "다름") " · 제목 " lastCard.titleN "개 · 링크 " lastCard.linkN "개)")

        Log("F1   고객명 출처 " (nameSrc != "" ? nameSrc : "없음"))   ; #37 확인용 (고정 낱말뿐 - 인사말/탭/제목/없음, 고객 정보 없음 / 확인이 끝나면 뺌)

        ; [세션 전역 변수에 할당] -> HUD·상태 파일 (7.8.0부터 F1이 고객정보를 넣는 곳은 여기뿐 - 업무.txt에는 쓰지 않음)
        CurrentCustomerName := custName
        CurrentPhoneNumber  := phoneNum
        CurrentArsType      := arsType    ; 7.6.0: HUD '인입' 줄 인입유형 (7.8.0부터 상태 파일에도 저장)
        CurrentArsVerified  := verified ? true : false   ; 7.6.0 H7: HUD 이름 뒤 '(확인)' (ARS 본인확인 문구를 봤는지 - 7.8.0부터 상태 파일에도 저장)
        if (inPhone != "")                  ; (0.5.0 D 보완: Shift+F1인데 인입번호가 없으면 앞 값 그대로)
            LastRecordedPhone := inPhone      ; (0.5.0 D: 화면 인입번호 - Shift+F1 카드 번호가 아님, F1은 같은 값) 다음 통화 연결 때 '이전 고객 화면' 비교 기준 (변수삭제로 지우지 않음 - 이름은 그대로, 뜻은 '마지막으로 추출한 번호')
        CallWaitBasePhone   := ""         ; 이번 콜대기의 기준 화면 번호는 추출이 끝났으므로 더 쓰지 않음
        ForgetPrevContract()              ; 새 상담: 이전 계약번호·제품군·AI 기억 지움 (c97)
        HudInPrev           := false      ; 0.6.0 UI/UX H1: 새 고객 값이 들어옴 -> '인입' 줄을 평소 색으로 (Shift+F1 카드 번호 길도 여기)
        SaveSessionState()
        UpdateHud()

        ; [업무.txt 기록] 7.8.0 (사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어 - 메모장 로직을 다 빼줘'): 뺌
        ;  - 7.7.x까지: 여기서 업무.txt 맨 위에 '번호 이름(확인) ARS구분' 한 줄을 붙이고(WriteToNotepad), 못 붙이거나 확인이 안 되면 안내창으로 멈춤 (2번 탭·CSMS로 가지 않음)
        ;  - 지금: 메모장을 찾거나 앞으로 가져오지 않음 -> 바로 클립보드(인입번호) -> 2번 탭·CSMS

        ; [최종 클립보드에 전화번호(인입번호) 보존] 지금 규칙 '끝나면 클립보드는 인입번호' (7.8.0: 그대로 둠)
        ;  - CSMS 단계 전에 넣음 -> 아래 CSMS 단계(최대 수 초)에서 멈춰도 '전화번호는 클립보드에 있습니다'가 맞음 / CSMS 입력은 SendText라 클립보드를 쓰지 않음
        ;    (7.7.x까지는 업무.txt 기록 줄(고객 이름이 든 줄)을 클립보드로 붙인 뒤 이 자리에서 인입번호로 바꿈 - 이름이 든 줄이 클립보드에 남지 않게)
        ;  - 7.7.1 F1 점검 note4: try - 다른 프로그램이 클립보드를 1초 넘게 잡으면 대입이 오류 -> 전역 오류 'F1 멈춤'으로 가지 않게 (7.4.0 fix-3과 같은 이유)
        phoneClip := true
        try A_Clipboard := phoneNum
        catch {   ; (실패하면 클립보드는 F1 전 내용 그대로 - 로그 한 줄 + 아래 안내에서 '클립보드에 있음'을 뺌)
            phoneClip := false
            Log("CLIP F1 고객정보 추출 뒤 전화번호를 클립보드에 넣지 못함 (다른 프로그램이 클립보드를 잡고 있음)")
        }
        ; 아래 CSMS 단계에서 멈출 때 안내·오류 파일의 '이미 끝난 일' (고객정보 추출이 끝났음을 알림 - 고객 정보 없음)
        ;  - [점검 B2 2026-10-24] [옵션] CSMS조회 = 끄기면 조회를 하라고 적지 않음 (2번 탭 이동만 남음)
        ;  - 7.8.0: '업무.txt 기록은 이미 끝났습니다' -> '고객정보는 HUD에 넣었습니다'
        BgStopNote := CsmsLookupOn ? "고객정보는 HUD에 넣었습니다. CSMS 조회만 직접 해 주세요." (phoneClip ? " (전화번호는 클립보드에 있습니다)" : "")
                                   : "고객정보는 HUD에 넣었습니다 (2번 탭 이동만 남음" (phoneClip ? " - 전화번호는 클립보드에 있습니다)" : ")")

        ; [2번 탭 + CSMS 조회] 상담 크롬 창 활성화 -> 2번 탭으로 이동 (Ctrl + 2)
        ;  - 1차(백그라운드 읽기)로 끝났으면 상담 창이 앞 창이 아닐 수 있음 (7.7.x까지는 업무.txt 메모장에서 상담 창으로 '다시' 활성화)
        ;  - 상담 창 활성화에 실패하면 소프트폰 등 다른 크롬 창에 Ctrl+2가 들어가지 않도록 탭 이동 생략
        ;  - v7 결정 c82: Ctrl+2 뒤 창 제목 바뀜 대기(0.2초)와 그 기록 줄을 뺌 - CsmsSearchPhone의 3초(x 대기배율) 대기가 'CSMS 탭'을 확인함
        ;    (0.9.0: ② 2번 탭 갈래가 ^2 뒤 제목에 'CSMS'가 생기는지 다시 봄 - 생기지 않으면 따로 띄운 CSMS 창을 찾아야 해서 / 아래)
        ;  - [옵션] CSMS조회 = 끄기 (Q3 답 (가)): 2번 탭으로 옮기기까지만 하고 조회는 건너뜀
        ;    (2번 탭 이동은 CSMS 조회가 생기기 전부터 있던 F1 동작 '메모장 기록 -> 2번 탭 이동' - 7.8.0부터 '추출 -> 2번 탭 이동')
        ;  - 0.9.0 (사용자 2026-11-10 '추천대로' - CSMS가 따로 띄운 크롬 창이어도 같게): 옮기기는 CsmsGoTo 하나로 ('탭 먼저' 차례 - ① 등록한 CSMS 창 ② 2번 탭 ③ 따로 띄운 CSMS 창 1개면 자동 등록)
        ;    · csmsHwnd = CSMS 화면이 앞인 창 (탭이면 상담 창 / 따로 창이면 그 창) - 조회(CsmsSearchPhone)·청약 조회·실패 기록의 요소 정보가 이 창을 읽음
        ;    · 못 옮기면 지금처럼 '완료(CSMS 조회 못 함)'(조회 끔이면 '완료(2번 탭 이동 못 함)') 멈춤 - 이유는 CsmsGoTo가 정함, 할 일은 후보가 여럿일 때만 CsmsGoTo의 글
        ;    · 결과 글('완료(…)')은 선입력 판정(KeyQueueExpect)이 보므로 그대로 (바뀐 것은 이유·할 일 글뿐)
        SetStep(CsmsLookupOn ? "CSMS 조회" : "2번 탭 이동")
        csmsErr := "", csmsNote := ""   ; csmsNote: 조회는 했지만 연락처 종류를 '계약자연락처'로 못 바꾼 경우의 안내 (2026-10-22 사용자 선택: 그래도 조회)
        csms := 0                       ; 7.3.0: CsmsSearchPhone의 out ('조회' 누름·결과 있음/없음·이름·생년월일·주소)
        go := CsmsGoTo(targetHwnd)
        csmsHwnd := go.hwnd ? go.hwnd : targetHwnd   ; (못 옮겼으면 상담 창 - 실패 기록의 요소 정보용)
        if (!go.hwnd)
            csmsErr := go.err
        else if (CsmsLookupOn)
            csmsErr := CsmsSearchPhone(csmsHwnd, phoneNum, &csmsNote, &csms)

        if (csmsErr != "") {
            ; [CSMS 부분 실패] 고객정보 추출(HUD)은 끝남 -> 결과는 '완료(…)' + 오류 파일 (design_f1 5장 제안 1 - 남은 일(조회)을 사용자가 해야 하므로 '멈추면 기록')
            ;  - D1(입력칸 커서 판정 불가)도 여기로 옴 / 중지(Esc)는 비상 중지가 따로 기록하므로 제외
            ;  - 7.3.0: '조회'를 누른 뒤(결과 기다림·실사용자 다시 조회)의 실패는 '완료(CSMS 결과 확인 못 함)' - 단계는 그때 단계(MacroStep), 요소 정보에 결과 표 칸·묶음도
            ;  - 결과 글('완료(…)')은 선입력 판정(KeyQueueExpect)이 보므로 7.8.0에서도 그대로
            if (csmsErr == "중지됨")
                return
            pressed := IsObject(csms) && csms.pressed
            opt := { result: !CsmsLookupOn ? "완료(2번 탭 이동 못 함)" : pressed ? "완료(CSMS 결과 확인 못 함)" : "완료(CSMS 조회 못 함)"
                , done: pressed ? BgStopNote : "고객정보는 HUD에 넣었습니다" (phoneClip ? " (전화번호는 클립보드에)" : "")   ; 조회 뒤면 그때 단계의 '이미 끝난 일' (CsmsSearchPhone이 정함 - 점검 f1note-4)
                , els: pressed ? { hwnd: csmsHwnd, cts: [50029, 50026, 50004, 50000, 50003], want: ["구독고객명", "생년월일/사업자번호", "조회결과가 없습니다"] }   ; (0.9.0: CSMS 화면이 있는 창 - 따로 창이면 그 창)
                               : { hwnd: csmsHwnd, cts: [50019, 50004, 50000, 50003, 50007] }
                ; 7.4.0 점검 lib-2·tips-3 (사용자 2026-10-27): 고객정보 추출은 끝났으므로 툴팁은 완료 꼴 '⚠️ [F1] 완료 - CSMS 못 함 (로그 확인)'(0.6.0 T3 - 직접 할 일이 남아 ⚠️)
                ;  (결과가 '완료(…)'라 멈춤 도우미가 완료 꼴로 - 7.7.x까지는 '멈춤'을 보고 F1을 다시 눌러 업무.txt에 같은 줄을 또 적지 않게) / 할 일은 로그 'TODO [F1] …'
                ;  - 7.8.0: 할 일 꼬리 '기록은 끝남, F1 다시 누르지 않기'(업무.txt 중복 막기) -> '고객정보는 HUD에 넣음' / '조회' 뒤 할 일에서 '업무.txt 둘째·셋째 줄'을 뺌
                , tipWord: (!CsmsLookupOn ? "2번 탭 이동 못 함" : pressed ? "CSMS 결과 확인 못 함" : "CSMS 못 함") (phoneClip ? "" : " · 클립보드 확인")   ; (점검 z50-f2·r3: 청약 길처럼 첫 줄에 클립보드 꼬리)
                , todo: (!CsmsLookupOn ? "2번 탭 이동은 직접" : pressed ? "CSMS 결과 확인은 직접" : "CSMS 조회는 직접" (phoneClip ? " (번호는 클립보드에)" : ""))
                    . (phoneClip ? "" : " - 클립보드 확인") " - 고객정보는 HUD에 넣음" }   ; (z50-f2: 실사용판 둘째 줄 40자 안 - 가장 긴 꼴 39자, 예전 '(전화번호는 클립보드에)'는 41자라 잘렸음)
            if (!go.hwnd && go.todo != "")   ; 0.9.0: 따로 띄운 CSMS 창이 여럿 -> 할 일 'CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1' (CsmsGoTo - 39자, F1도 같음 - 점검 csms-7·gap-1)
                opt.todo := go.todo
            if (!pressed)
                opt.step := CsmsLookupOn ? "CSMS 조회" : "2번 탭 이동"
            StopMacro(csmsErr, opt)
            return
        }
        ; [CSMS 결과 -> HUD·생년월일] 7.3.0 (사용자 2026-10-27) / 7.6.0 HUD 값
        ;  - 결과 있음: 생년월일 변수 저장 + HUD CSMS 이름·종류·주소 (0.10.0: + 계약종료일 - CSMS 줄 맨 끝) (상담 크롬 창(CSMS 탭)이 그대로 앞)
        ;  - 결과 없음: HUD CSMS 값 없이 완료 안내
        ;  - 7.8.0 (사용자 2026-11-02): 업무.txt 둘째·셋째 줄('이름 종류' + 주소 - 7.3.0~7.7.x, WriteNotepadSecondLine·CsmsNoteLines) 넣기를 뺌
        ;    -> 메모장으로 가지 않으므로 끝에 상담 크롬 창을 다시 앞으로 가져오기·클립보드를 인입번호로 다시 넣기도 없음 (클립보드는 위에서 넣은 인입번호 그대로)
        cState := IsObject(csms) ? csms.state : ""
        if (CsmsLookupOn && cState == "found") {
            ; 7.6.0 (사용자 2026-10-27): HUD 'CSMS'·'주소' 줄과 물결 메뉴 [F3]·[F7] 값 (이름·주소는 한 줄로 고른 값 - OneLineText / 7.8.0부터 상태 파일에 저장)
            ; 0.0.1 (사용자 2026-11-02): 계약자 전화번호 = CSMS 오른쪽 '휴대폰번호' 묶음 번호, 숫자만 (계약자·실사용자 모두 - HUD 줄에는 실사용자이거나 인입번호와 다르거나 인입번호가 비었을 때 보임, 0.10.0 HudRows)
            ;  (넣을지는 CsmsSearchPhone이 정함 - 묶음이 이 고객 것이 확실하지 않은 길은 csms.phone이 빈 값, 점검 gap-1)
            CsmsSetInfo(csms.birth, csms.name, csms.kind, csms.addr, csms.phone, csms.endDate)   ; 0.6.0 전반 점검 C3: Shift+F1 CSMS 읽기와 같은 도우미 (0.10.0: + 계약종료일)
        }
        ; [완료 안내] 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '✅ [F1] 완료 - CSMS 계약자' 꼴 - 고객 정보(이름·번호·주소)는 보이지 않음
        ;  (결과 있음 = 결과가 나온 연락처 종류 / 결과 없음 = 'CSMS 결과 없음' / 연락처 종류를 못 바꿈 = 뒤에 ' · 종류 못 바꿈')
        cTail := (cState == "found") ? "CSMS " csms.kind : (cState == "none") ? "CSMS 결과 없음" : "CSMS 조회"
        ; 0.5.0 점검 r50-f3·d7·g2: 클립보드에 인입번호를 못 넣었으면(phoneClip 거짓) 따로 툴팁으로 덮지 않고, 여기서 띄우는 완료 안내 끝에 ' · 클립보드 확인'을 붙여 한 번만
        ;  (예전: 아래 갈래 툴팁 뒤 '⚠️ [F1] 완료 - 클립보드에 전화번호 못 넣음 (클립보드 확인)'이 덮어 청약·아래 고객 선택 못 함 안내가 사라짐) / 첫 글자 ✅는 ⚠️로
        DoneTip(msg, ms) => Tip(phoneClip ? msg : StrReplace(msg, "✅", "⚠️", , , 1) " · 클립보드 확인", phoneClip ? ms : Max(ms, 4000))
        if (!CsmsLookupOn) {
            runResult := "완료"
            DoneTip("✅ [F1] 완료 (CSMS 조회 끔)", 2000)
        } else if (IsObject(csms) && csms.HasOwnProp("pickNote")) {   ; 0.5.0 C: 아래 고객 줄을 못 고름·못 읽음 (이름·생년월일만 넣음 - CsmsPickRow / 종류 못 바꿈보다 앞)
            runResult := InStr(csms.pickNote, "선택 못 함") ? "완료(아래 고객 선택 못 함)" : "완료(아래 고객 주소 못 읽음)"
            DoneTip("⚠️ [F1] 완료 - " cTail " · " csms.pickNote ((csmsNote != "") ? " · 종류 못 바꿈" : ""), 4000)
        } else if (csmsNote != "") {
            ; [Q5 답 (가)] 연락처 종류를 못 바꿨지만 조회는 함 -> 오류 파일은 지금은 남기지 않음 (c89 실측 뒤 함께 정함 - 이유는 CsmsSearchPhone의 '못 바꿈' 줄)
            runResult := "완료(CSMS 연락처 종류 못 바꿈)"
            DoneTip("⚠️ [F1] 완료 - " cTail " · 종류 못 바꿈", 4000)   ; (0.6.0 T3: 직접 확인할 일이 남은 완료 -> ⚠️)
        } else if (cState == "none") {
            runResult := "완료(CSMS 결과 없음)"
            ; 0.5.0 (사용자 2026-11-06): 계약자·실사용자 모두 결과 없음 -> 구독 청약 내역조회 (CsmsSearchPhone -> CsmsSubscribeLookup, csms.sub)
            ;  - 조회함 ('done' - 0.7.0 사용자 2026-11-09 '조회만 하고 뜨는지 안 뜨는지까지는 하지 마'): '조회'를 누르고 끝 - 화면은 CSMS 청약 화면 그대로
            ;    (예전 0.5.0~0.6.1: 결과 판정 뒤 n건이면 그 화면·0건이면 크롬 1번 탭 - 업무 PC 오류 파일 2026-11-09 11:31:21 '조회' 뒤 결과를 가리지 못함 멈춤)
            ;  - 조회 못 함 ('조회' 누르기 전 실패): CSMS 화면 그대로 + 안내 (사용자 'CSMS에 두고 안내') - 개발 결정: 이 스크립트의 비슷한 경우('조회' 뒤 CSMS 결과 확인 못 함)가
            ;    StopMacro + 결과 '완료(…)'(오류 파일·완료 꼴 툴팁 '⚠️ [F1] 완료 - 청약 조회 못 함 - 직접 확인 (로그 확인)' - 0.6.0 T3)라 그것을 따름
            sub := (IsObject(csms) && csms.HasOwnProp("sub") && IsObject(csms.sub)) ? csms.sub : 0
            if (sub && sub.state == "done") {
                DoneTip("✅ [F1] 완료 - CSMS 결과 없음 · 청약 내역 조회함", 3000)   ; (0.6.0 점검 C11: 낱말 'CSMS 결과 없음'으로 맞춤)
            } else if (sub && sub.state == "fail") {
                StopMacro("구독 청약 내역조회 못 함 - " sub.why, { result: "완료(청약 조회 못 함)", step: "CSMS 청약 내역조회"
                    , done: "고객정보는 HUD에 넣었고 CSMS 조회(계약자·실사용자 모두 결과 없음)는 끝났습니다"
                    , els: { hwnd: csmsHwnd, cts: [50019, 50004, 50000], want: ["구독 청약 내역조회", "YYYY.MM.DD", "입력하세요", "조회"] }   ; (점검 v50-s3·d1: 실제로 읽히는 이름 / 0.9.0: CSMS 화면이 있는 창)
                    , tipWord: "청약 조회 못 함 - 직접 확인" (phoneClip ? "" : " · 클립보드 확인")   ; (점검 r50-f3: 첫 줄은 자르지 않아 실사용판에도 보임)
                    , todo: "구독 청약 내역조회는 직접 확인" (phoneClip ? " (전화번호는 클립보드에)" : " - 클립보드 확인") })   ; (점검 v50-s2 꼬리 / r50-f3: 실사용판 둘째 줄 40자 안 - '고객정보는 HUD에 넣음'은 done에)
                return
            } else
                DoneTip("✅ [F1] 완료 - " cTail, 3000)
        } else {
            runResult := "완료"
            DoneTip("✅ [F1] 완료 - " cTail, 2500)
        }
        ; 7.8.0 점검 gap2: 클립보드에 인입번호를 못 넣었으면(다른 프로그램이 잡음) 완료 안내에 덧붙임 + 결과를 경고 붙은 완료로
        ;  (클립보드에는 F1 전 내용 - 대개 앞 고객 번호 - 이 남아 '끝나면 클립보드 = 지금 고객 번호'로 붙이면 섞임 / 경고 붙은 완료라 미리 누른 키도 취소)
        ;  - 0.5.0 점검 r50-f3: 툴팁은 위 DoneTip 꼬리 ' · 클립보드 확인'으로 한 번만 (따로 덮지 않음)
        if (!phoneClip && runResult == "완료")
            runResult := "완료(클립보드 못 넣음)"
    } finally {
        EndMacro(runResult)   ; 멈춤 도우미가 이미 끝냈으면 아무것도 안 함
    }
}

; ==========================================================
; [CSMS 화면으로 옮기기] 0.9.0 (사용자 2026-11-10 '추천대로' - CSMS가 상담 창 2번 탭이어도, 따로 띄운 크롬 창이어도 같게 / 탭을 끌어내 따로 창으로 만드는 일도 있음)
;  - F1·Shift+F1 메인 길(ExtractCustomerInfo) CSMS 조회 앞 - 0.8.0까지의 'ActivateWin(상담 창) -> Send("^2") -> CsmsSearchPhone(상담 창)' 자리를 이 도우미 하나로 ('탭 먼저' 차례)
;    ① 등록한 CSMS 창이 살아 있고(크롬인지도 확인 - CsmsRegHwnd) 제목에 'CSMS'가 있으면 그 창을 앞으로 -> 그 창에서 조회
;       · 0.9.0 점검 reg-4·csms-1: 등록 창 제목에 'CSMS'가 없으면(다른 탭이 앞·탭 방식으로 돌아감 등) 그 창을 앞으로 가져오지 않고 로그 한 줄 뒤 ② (등록은 그대로)
;    ② 없으면 지금처럼 상담 창을 앞으로 -> ^2 -> 상담 창 제목에 'CSMS'가 생기는지 최대 1.5초 x 대기배율 (짐작 값 - 걸린 ms를 로그에 남겨 업무 PC에서 맞춤)
;       -> 생기면 지금과 똑같이 2번 탭에서 조회 (CsmsSearchPhone의 3초 대기가 하단 탭·입력칸을 기다리는 것은 그대로)
;    ③ 안 생기면 따로 띄운 CSMS 창 후보(크롬, 제목에 'CSMS', 상담 창·소프트폰 창 아님 - ChromeRoleCands)를 먼저 셈
;       · [옵션] CSMS조회 끔이고 후보 0개 -> ^1 없이 상담 창(2번 탭)에 둔 채 '옮김'으로 돌려줌 (0.8.0 '2번 탭 이동까지만'과 같은 끝 - 점검 csms-5)
;       · 그 밖은 ^1로 상담 창 세일즈포스 탭을 되돌려 놓음 - 단 상담 창이 아직 앞일 때만 (대기 동안 사용자가 다른 창을 눌렀으면 보내지 않고 로그 - 점검 csms-3·docs-2)
;       · 1개 -> CSMS 창으로 자동 등록(WinAutoRegister - 로그 'REG  CSMS 창 자동 등록 (후보 1개)', 작업 중이라 결과 안내 끝에 ' · CSMS 창 자동 등록') 뒤 그 창을 앞으로 -> 그 창에서 조회
;         (①에서 등록 창이 CSMS를 보여 주지 않았으면 이 창으로 바꿔 등록 - 결정 1 '살아 있는 등록은 안 바꿈'의 예외: 등록 창이 CSMS가 아닐 때만, 점검 reg-4)
;       · 여럿 -> 멈춤 (할 일: 'CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1' - F1·Shift+F1 모두, 점검 csms-7·gap-1:
;         F1을 다시 누르면 통화가 끝났을 때 업무예약·콜대기를 누르고, CSMS 창이 앞인 채 Shift+F1은 화면 읽기로 감) / 0개 -> 멈춤
;    · CSMS 창 자동 등록은 ③에서만 (켤 때·창 등록 안내 중에는 하지 않음 - 탭으로 쓰는 중 생긴 여분 CSMS 창을 잡지 않게)
;  - 상담 창을 앞으로 가져오지 못하면 지금처럼 ^2를 보내지 않음 (소프트폰 등 다른 크롬 창에 Ctrl+2가 들어가지 않게)
;  - [옵션] CSMS조회 = 끄기여도 이 도우미까지는 함 (예전 '2번 탭 이동까지만'과 같은 뜻 - 조회만 건너뜀, 호출부)
;  - 반환 { hwnd: CSMS 화면이 앞인 창 (0 = 못 옮김), err: 못 옮긴 이유 (고정 낱말 - 호출부가 '완료(CSMS 조회 못 함)' 꼴로 멈춤), todo: 할 일 (후보 여럿일 때만 - 아니면 "") }
;    / 중지(Esc)면 err '중지됨'
;  - 로그 (창 제목은 남기지 않음 - 고객 이름이 들 수 있음): 'F1   CSMS 위치: 등록한 창' / 'F1   CSMS 위치: 등록한 창에 CSMS 화면 없음 -> 2번 탭 먼저'
;    / 'F1   CSMS 위치: 2번 탭 (…ms)' / 'F1   CSMS 위치: 2번 탭 아님 (…ms) -> 따로 띄운 CSMS 창 후보 n개' / 'F1   CSMS 위치: 따로 창 자동 등록'
;    / 'F1   CSMS 위치: 상담 창이 앞이 아니라 ^1 안 보냄' / 'F1   CSMS 위치: CSMS조회 끔 - 2번 탭에 둠 (따로 띄운 CSMS 창 없음)'
; ==========================================================
CsmsGoTo(targetHwnd) {
    global IsMacroRunning, CsmsLookupOn
    Fail(err, todo := "") => ({ hwnd: 0, err: err, todo: todo })
    TitleCsms(h) {
        t := ""
        try t := WinGetTitle("ahk_id " h)
        return InStr(t, "CSMS") ? true : false
    }
    ; ① 등록한 CSMS 창 (제목에 CSMS가 있을 때만 - 점검 reg-4·csms-1)
    stale := false
    if (h := CsmsRegHwnd()) {
        if TitleCsms(h) {
            if !ActivateWin(h)
                return Fail("등록한 CSMS 창을 앞으로 가져오지 못함")
            Log("F1   CSMS 위치: 등록한 창")
            return { hwnd: h, err: "", todo: "" }
        }
        stale := true
        Log("F1   CSMS 위치: 등록한 창에 CSMS 화면 없음 -> 2번 탭 먼저")
    }
    ; ② 상담 창 2번 탭 (예전 그대로 - 활성화 실패면 ^2를 보내지 않음)
    if !ActivateWin(targetHwnd)
        return Fail("상담 창을 앞으로 가져오지 못함")
    Sleep(80)
    Send("^2")
    t0 := A_TickCount
    ok := WaitUntil(() => TitleCsms(targetHwnd), WaitMs(1500), 50)
    ms := A_TickCount - t0
    if (!IsMacroRunning)
        return Fail("중지됨")
    if (ok) {
        Log("F1   CSMS 위치: 2번 탭 (" ms "ms)")
        return { hwnd: targetHwnd, err: "", todo: "" }
    }
    ; ③ 따로 띄운 CSMS 창 (2번 탭이 CSMS가 아님 - 탭을 끌어내 따로 창으로 만든 경우 등) - 후보를 먼저 셈
    reg := WinRegNow()
    reg.main := targetHwnd, reg.csms := 0   ; (등록한 CSMS 창은 ①에서 봄 - CSMS를 보여 주지 않는 등록 창은 제목 조건으로 후보가 아님 / 상담 창은 늘 뺌)
    cands := ChromeRoleCands(ChromeWinList(), "csms", reg)
    n := cands.Length
    Log("F1   CSMS 위치: 2번 탭 아님 (" ms "ms) -> 따로 띄운 CSMS 창 후보 " n "개")
    if (n == 0 && !CsmsLookupOn) {   ; 점검 csms-5: 조회 끔 + 따로 창 없음 -> 0.8.0처럼 2번 탭에 둔 채 끝 (^1 안 보냄)
        Log("F1   CSMS 위치: CSMS조회 끔 - 2번 탭에 둠 (따로 띄운 CSMS 창 없음)")
        return { hwnd: targetHwnd, err: "", todo: "" }
    }
    if WinActive("ahk_id " targetHwnd)   ; 점검 csms-3·docs-2: 대기 동안 앞 창이 바뀌었으면 ^1이 그 창(엑셀·소프트폰 등)에 들어가지 않게
        Send("^1")   ; 상담 창의 세일즈포스 탭을 되돌려 놓음 (^2가 다른 탭으로 옮겼을 수 있음)
    else
        Log("F1   CSMS 위치: 상담 창이 앞이 아니라 ^1 안 보냄")
    if (n == 1) {
        WinAutoRegister(cands[1], "csms", 1)   ; (stale: CSMS를 보여 주지 않는 등록 창 대신 이 창으로 바꿈 - 위 머리 ③ 예외)
        if !ActivateWin(cands[1])
            return Fail("자동 등록한 CSMS 창을 앞으로 가져오지 못함")
        Log("F1   CSMS 위치: 따로 창 자동 등록" (stale ? " (등록 창을 바꿈)" : ""))
        return { hwnd: cands[1], err: "", todo: "" }
    }
    ; (재점검 docs-3: [옵션] CSMS조회 끔이면 할 일은 조회 끔에 맞게 - Shift+F1은 고객정보를 다시 읽어 조회까지 함)
    if (n > 1)
        return Fail("2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창이 " n "개 (어느 창인지 모름)", CsmsLookupOn ? "CSMS 창 Alt+Q [F3] 등록 → 세일즈포스에서 Shift+F1" : "CSMS 창 Alt+Q [F3] 등록 (이동은 직접)")
    return Fail("2번 탭이 CSMS가 아니고 따로 띄운 CSMS 창도 없음")
}

; ==========================================================
; [F1 마무리] 2번 탭(CSMS) 전화번호 입력칸에 인입번호 입력 -> '조회' 단추 클릭 (2026-10-21 사용자 요청) (0.9.0: 따로 띄운 CSMS 창이어도 - 아래)
;  - 화면 읽기(UIA)로 찾은 탭·칸·단추만 누름 (FlowScan.ScanCsmsPhoneSearch)
;  - 창 제목에 CSMS가 있을 때만 (2번 탭으로 바뀌지 않았으면 다른 화면에 입력하지 않음)
;  - (v7: 클릭 전 화면 배율 점검은 뺌 - 결정 c18, 업무 PC 배율 1.0만)
;  - 하단 탭이 '고객 통합 관리'로 선택돼 있는지 먼저 확인 -> 다른 하단 탭이 선택돼 있으면 '고객 통합 관리' 탭을 눌러 옮긴 뒤 진행
;    (2026-10-22 사용자 요청 - v5·v6 처음에는 확인만 하고 안내 후 멈췄음 / 탭이 닫혀 있거나 화면에 안 보이면 누르지 않고 안내)
;  - 입력칸 왼쪽 연락처 종류 드롭다운을 '계약자연락처'로 맞춤 (2026-10-22 사용자 요청 - 못 맞추면 지금 종류 그대로 조회, 아래 [연락처 종류])
;  - 입력칸('입력하세요.' + 같은 줄 오른쪽 '조회')에 커서가 들어갔는지 확인한 뒤 ^a + 번호 입력 (기존 값은 덮어씀)
;  - 입력칸 값(숫자만 비교)이 인입번호와 같은 것을 확인한 뒤에만 '조회' 클릭 (확인 못 하면 누르지 않음)
;  - 반환: "" = '조회' 누름 / 그 외 = 건너뛴 이유 (안내·로그용, 번호 없음)
;  - note: '조회'는 눌렀지만 연락처 종류를 '계약자연락처'로 못 바꿨을 때 그 문구 (아니면 "" - 7.4.0부터 호출부는 있음/없음만 봄: 완료 툴팁 '· 종류 못 바꿈')
;  - v7 (2026-10-23, design_f1 3-9): 화면 준비·탭 전환·목록·값 확인 한도에 대기배율(WaitMs)을 곱함 / 짝 거리 기록 줄을 뺌(c82)
;    / D1: 입력칸 커서가 '입력하세요.'로 확인될 때만 입력 (판정 불가도 입력하지 않음)
;  - 7.0.3 (업무 PC 로그 2026-10-26, 사용자 요청): 연락처 종류는 키보드 한 길 (결정 c89 '두 길 두기 - 실측 뒤 한 길'의 실측 - 아래 [연락처 종류])
;  - 7.3.0 (사용자 2026-10-27 - F1 CSMS 기능 1·2): '조회' 뒤 결과를 기다리고(CsmsWaitResult - 최대 5초 x 대기배율),
;    '계약자연락처'로 결과 없음이면 '실사용자연락처'로 한 번 다시 조회한 뒤, 결과가 있으면 이름·생년월일·주소를 out에 담음
;    · 연락처 종류 맞추기·번호 입력·'조회'는 CsmsKindAndSearch로 뗌 (첫 조회는 지금 동작 그대로)
;    · 다시 조회는 한 번만, 첫 조회 때 실제 콤보 값이 '계약자연락처'일 때만 (못 바꿔 다른 종류로 조회했으면 다시 하지 않음)
;    · 결과를 끝내 못 가리면 이유를 돌려줌 -> 호출부가 '완료(CSMS 결과 확인 못 함)' + 오류 파일 (고객정보 추출(HUD)은 이미 끝남)
;  - out (7.3.0): { pressed('조회'를 눌렀는지), again(실사용자로 다시 조회했는지), state('found'·'none' - 반환 ""일 때), kind('계약자'·'실사용자'), name, birth, addr, phone }
;    (name·birth·addr는 고객 정보 - 호출부가 HUD 값(CSMS 이름·종류·주소)·생년월일 변수에만 씀, 로그에는 글자 수만 / 7.7.x까지는 업무.txt 둘째·셋째 줄에도)
;    (phone 0.0.1: 오른쪽 고객 정보 '휴대폰번호' 묶음 번호 - ScanCsmsResult custPhone, 보이는 그대로 / 호출부가 숫자만 계약자 전화번호(CurrentCsmsPhone)에, 로그에는 글자 수·묶음 개수만
;     / 점검 gap-1: 묶음 번호가 조회 번호와 같거나(groupHit) 실사용자 다시 조회(again)로 결과가 난 때만 - 그 밖은 빈 값)
;    (endDate 0.10.0: 계약종료일 - ScanCsmsResult endDate, 주소와 같은 계약 / 주소를 빈 값으로 두는 길(계약 목록이 조회 뒤 안 바뀜·아래 고객 줄 못 고름)에서는 함께 빈 값, 로그에는 글자 수만)
;  - 0.9.0 (사용자 2026-11-10 - CSMS가 따로 띄운 크롬 창이어도): targetHwnd = CSMS 화면이 앞인 창 (CsmsGoTo가 고름 - 탭이면 상담 창, 따로 창이면 그 창)
;    · 안쪽(하단 탭·연락처 종류·번호·'조회'·결과·청약 조회)은 모두 이 창을 읽고 누름 / IsCsmsTab(넘긴 창 제목에 'CSMS')은 따로 창에도 맞음
;    · 그 판정이 틀리면 돌려주는 이유 '2번 탭이 CSMS가 아님'을 'CSMS 화면이 아님 (창 제목에 CSMS 없음)'으로 (따로 창에도 맞는 말 - CsmsKindAndSearch도 같음)
; ==========================================================
CsmsSearchPhone(targetHwnd, phoneNum, &note := "", &out := 0) {
    global IsMacroRunning, BgStopNote
    note := ""
    out := { pressed: false, again: false, state: "", kind: "", name: "", birth: "", addr: "", phone: "", endDate: "", sub: 0 }   ; sub: 0.5.0 청약 내역조회 결과 (CsmsSubscribeLookup) / endDate: 0.10.0 계약종료일
    IsCsmsTab() {
        t := ""
        try t := WinGetTitle("ahk_id " targetHwnd)
        return InStr(t, "CSMS")
    }
    ; (v7: 배율 점검 뺌 - 결정 c18) 클릭 전 화면 배율 점검을 뺌 - 업무 PC(100%)는 그대로, 배율이 다른 PC에서는 요소를 못 찾아 멈춤
    ; [하단 탭 준비·이동] CsmsMainTabReady (0.6.0 전반 점검 C3: Shift+F1 CSMS 읽기와 같은 도우미 - 이 흐름만 2번 탭이 CSMS인지 창 제목도 봄, IsCsmsTab)
    ;  - 2번 탭 화면 읽기가 준비되어 '고객 통합 관리' 탭(선택됨) + 입력칸·조회 단추가 보이는 즉시 진행 (최대 3초 x 대기배율 - Ctrl+2 뒤 'CSMS 탭' 확인도 이 대기가 함 - c82)
    ;  - 다른 하단 탭이 선택돼 있으면 '고객 통합 관리' 탭을 눌러 옮김 (2026-10-22 사용자 요청) -> '선택됨' + 입력칸·조회 단추가 보일 때까지 (최대 3초) - 확인 못 하면 입력하지 않고 안내
    tr := CsmsMainTabReady(targetHwnd, "F1   CSMS", IsCsmsTab)
    sc := tr.s
    if (tr.stage == "settle") {
        if (!IsMacroRunning)
            return "중지됨"
        if !IsCsmsTab()
            return "CSMS 화면이 아님 (창 제목에 CSMS 없음)"
        if (!IsObject(sc) || !sc.tab)
            return "하단 '고객 통합 관리' 탭을 찾지 못함"
        if (sc.tabSel != 1)
            return "하단 '고객 통합 관리' 탭의 선택 상태를 확인하지 못함"
        if (IsObject(sc) && sc.HasOwnProp("pairN") && sc.pairN > 0)   ; 입력칸·조회는 있는데 전화번호 칸을 못 고름 - 개수로 이유를 가림 (7.0.3 점검 rA-2)
            return "전화번호 칸을 고르지 못함 (연락처 종류 칸이 붙은 입력칸 " sc.pairN "개 중 값에 '연락처'가 든 것 " sc.contactN "개 · 값을 못 읽음 " sc.unreadN "개 - 1개여야 함)"
        return "전화번호 입력칸·조회 단추를 찾지 못함"
    }
    if (tr.stage == "click")
        return "중지됨"   ; (7.0.3 정리: 실행 중 SafeClick 실패는 멈춤 도우미가 기록·안내·새로고침까지 해 돌아오지 않음 -> 여기 오면 중지뿐 - 아래 클릭 3곳도 같음)
    if (tr.stage == "switch")
        return IsMacroRunning ? "하단 '고객 통합 관리' 탭으로 바뀐 것을 확인하지 못함" : "중지됨"
    pair := sc   ; (v7 3단계 - 결정 c35·c82: 짝 개수·중심 거리 로그 줄을 뺌 / 7.0.1: 연락처 종류 콤보가 붙은 입력칸이 정확히 1개일 때만 - ScanCsmsPhoneSearch)
    ; [첫 조회] 연락처 종류 '계약자연락처' -> 번호 입력·확인 -> '조회' (7.3.0: CsmsKindAndSearch로 뗌 - 동작 그대로)
    kindVal := "", pre := 0, preSig := 0   ; pre·preSig: '조회' 바로 전 결과 읽기와 서명 (서명은 메모리만 - 점검 csms-1)
    if ((r := CsmsKindAndSearch(targetHwnd, phoneNum, pair, "계약자연락처", false, IsCsmsTab, &note, &kindVal, &pre, &preSig)) != "")
        return r
    out.pressed := true
    ; [이미 끝난 일] 7.3.0 점검 f1note-4: '조회'를 누른 뒤 멈추면 남은 일은 결과 확인 (고객 정보 없음)
    ;  - 7.8.0: '업무.txt 첫 줄'·'업무.txt 둘째·셋째 줄'을 뺌 (업무.txt 기록을 뺌 - 고객정보는 HUD에) / 아래 실사용자 다시 조회 두 문구도 같음
    ;  - 7.8.0 점검 f14: '(전화번호는 클립보드에 있습니다)'는 클립보드에 그 번호가 실제로 있을 때만 (F1이 넣지 못했으면 F1 전 내용 - 앞 고객 번호일 수 있음)
    clipTail := ""
    try clipTail := (A_Clipboard == phoneNum) ? " (전화번호는 클립보드에 있습니다)" : ""
    BgStopNote := "고객정보 추출·CSMS 조회는 끝났습니다. 결과 확인은 직접 해 주세요" clipTail
    ; [결과 기다림] 7.3.0 (사용자 2026-10-27): 결과 있음·없음이 보일 때까지 최대 5초 x 대기배율 ('결과 없음'은 조회 뒤 0.5초 x 대기배율이 지나야 받음 - 7.8.0)
    ;  - 점검 csms-1: 조회 전과 화면이 달라진 뒤에만 결과를 받음 (CsmsWaitResult - 앞 고객 이름·주소를 읽지 않게)
    mode := CsmsKindMode(kindVal)
    SetStep("CSMS 결과 기다림")
    w := CsmsWaitResult(targetHwnd, phoneNum, mode, pre, preSig)
    if (!IsMacroRunning)
        return "중지됨"
    if (w.state == "")
        return "'조회' 뒤 결과 있음·없음을 가리지 못함 (" CsmsResultCounts(w.res) ")"
    ; [실사용자 다시 조회] 7.3.0 (사용자 2026-10-26 설계): '계약자연락처'로 결과 없음 -> 연락처 종류만 '실사용자연락처'로 바꿔 한 번 더
    ;  - 입력칸 번호는 남음 (사용자 확인) -> 숫자가 인입번호와 같으면 바로 '조회', 다르면 다시 입력 (CsmsKindAndSearch again)
    ;  - 다시 결과 없음이면 HUD CSMS 값 없이 완료 (호출부 안내)
    if (w.state == "none" && kindVal == "계약자연락처") {
        Log("F1   CSMS '계약자연락처' 조회 결과 없음 -> '실사용자연락처'로 다시 조회")
        SetStep("CSMS 실사용자 다시 조회")
        out.again := true
        BgStopNote := "고객정보 추출·CSMS 계약자연락처 조회(결과 없음)는 끝났습니다. 실사용자연락처 조회·결과 확인은 직접 해 주세요" clipTail
        s := 0
        if !WaitUntil(() => (IsCsmsTab() && (s := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input) ? s : 0, WaitMs(1500), 100)
            return IsMacroRunning ? (IsCsmsTab() ? "다시 조회할 전화번호 입력칸·조회 단추를 찾지 못함" : "CSMS 화면이 아님 (창 제목에 CSMS 없음)") : "중지됨"
        note2 := ""
        if ((r := CsmsKindAndSearch(targetHwnd, phoneNum, s, "실사용자연락처", true, IsCsmsTab, &note2, &kindVal, &pre, &preSig)) != "")
            return (r == "중지됨") ? r : "'계약자연락처' 결과 없음 -> 다시 조회 못 함: " r
        BgStopNote := "고객정보 추출·CSMS 조회(계약자연락처 결과 없음 -> 실사용자연락처)는 끝났습니다. 결과 확인은 직접 해 주세요" clipTail
        mode := "실사용자"
        SetStep("CSMS 실사용자 결과 기다림")
        w := CsmsWaitResult(targetHwnd, phoneNum, mode, pre, preSig)
        if (!IsMacroRunning)
            return "중지됨"
        if (w.state == "")
            return "'실사용자연락처'로 다시 조회한 뒤 결과 있음·없음을 가리지 못함 (" CsmsResultCounts(w.res) ")"
    }
    out.state := w.state
    if (w.state == "found") {
        ; [생년월일 있는 고객 줄 고르기] 0.5.0 C - 쓸 줄이 골라져 있지 않으면 눌러 고르고 새 화면에서 다시 읽음 (CsmsPickRow - 고른 고객의 계약 목록·고객 정보)
        ;  (마지막 결과 읽기가 고를 일 없음이면 다시 읽지 않음 - 고객 줄 1개·쓸 줄이 이미 골라짐)
        preAddrOk := w.addrOk   ; 점검 r50-n2: 고르기 전 '계약 목록이 조회 뒤 바뀜' (거짓이면 고른 뒤에도 주소 빈 값 - csms-1 규칙)
        sel := (IsObject(w.res) && w.res.HasOwnProp("pickNeed") && w.res.pickNeed) ? CsmsPickRow(targetHwnd, phoneNum, mode, w)
            : { res: 0, nameOnly: false, note: "", err: "", picked: false, conOk: true, grpOk: true }
        if (sel.err != "")
            return sel.err
        pickPhoneOk := true
        if (IsObject(sel.res) && !sel.nameOnly) {   ; 새 화면 결과 (점검 r50-n2·d1: 고른 뒤 계약 목록이 안 바뀌었으면 주소 빈 값 / r50-n4: 묶음이 안 바뀌었으면 휴대폰 빈 값)
            w.res := sel.res, w.stale := false
            w.addrOk := (preAddrOk && sel.conOk)
            pickPhoneOk := sel.grpOk
        }
        ; 둘째 줄 종류 낱말 = 결과가 나온 조회의 연락처 종류 (콤보 값을 몰랐으면 번호가 보인 곳 - 오른쪽 묶음이면 계약자)
        out.kind := (mode != "") ? mode : (w.res.groupHit ? "계약자" : "실사용자")
        out.name := w.res.name, out.birth := w.res.birth, out.addr := w.addrOk ? w.res.addr : ""
        out.endDate := w.addrOk ? w.res.endDate : ""   ; 0.10.0 계약종료일 - 주소와 같은 계약이라 주소를 믿을 수 없으면(앞 고객 계약 목록일 수 있음) 함께 빈 값
        ; 0.0.1: 오른쪽 '휴대폰번호' 묶음 번호 (보이는 그대로 - 호출부가 숫자만 CurrentCsmsPhone에)
        ;  - 점검 gap-1 (2026-11-02 개발 결정): 그 묶음이 이 고객 것이 확실한 길에서만 넣음 - 그 밖은 빈 값
        ;    · 묶음 번호가 조회한 번호와 같아 결과가 남 (groupHit - 계약자 조회, 연락처 종류를 몰라도 번호가 같으면 이 고객)
        ;    · '계약자연락처' 결과 없음 뒤 '실사용자연락처'로 다시 조회해 결과가 남 (out.again - 결과 없음 단계에서 묶음이 라벨만으로 비워짐, 실측 2026-10-26)
        ;    · 그 밖(연락처 종류를 못 바꿔 처음부터 실사용자·종류 모름으로 조회해 계약 목록 번호로 결과가 남)은 묶음이 앞 고객 것일 수 있음 -> 빈 값
        phoneSure := (w.res.groupHit || out.again)
        out.phone := (phoneSure && pickPhoneOk) ? w.res.custPhone : ""
        if (sel.nameOnly)   ; 0.5.0 C: 아래 줄을 못 고름 (사용자 '이름만 넣고 안내') - 이름·생년월일만, 주소·휴대폰번호는 빈 값 (위 고객 것을 넣지 않음)
            out.addr := "", out.phone := "", out.endDate := "", out.pickNote := sel.note   ; (0.10.0: 계약종료일도 주소처럼 빈 값)
        else if (sel.picked && !w.addrOk)   ; 점검 r50-n2·d1: 골랐는데 주소를 믿을 수 없음 (같은 꼴 안내)
            out.pickNote := "아래 고객 주소 못 읽음 - 직접 확인"
        if (!preAddrOk)   ; 점검 csms-1: 한도 안에 계약 목록이 조회 전과 달라지지 않음 -> 앞 고객 주소를 넣지 않게 빈 값 (고른 뒤 안 바뀜은 CsmsPickRow 로그)
            Log("F1   CSMS 계약 목록이 조회 뒤 바뀌지 않음 -> 주소 빈 값 (한도 " WaitMs(5000) "ms)")
        ; 0.0.1: 휴대폰번호는 글자 수만 (번호 자체는 남기지 않음) + 늘 '휴대폰번호' 묶음 수·번호 가짓수 (점검 - 업무 PC 로그로 묶음이 결과 표와 함께 채워지는지 봄)
        ;  - 꼬리: 번호 2가지 이상 ' - 빈 값' / 넣지 않는 길 ' - 앞 고객 것일 수 있어 안 넣음' (고정 낱말)
        Log("F1   CSMS 결과 있음 (" out.kind " 조회 · 고객 줄 " w.res.custRowN "개 · 이름 " StrLen(out.name) "자 · 생년월일 " StrLen(out.birth) "자 · 주소 " StrLen(out.addr) "자"
            . " · 휴대폰 " StrLen(out.phone) "자(묶음 " w.res.custPhoneGrpN "개 · 번호 " w.res.custPhoneNumN "가지"
            . (!phoneSure ? " - 앞 고객 것일 수 있어 안 넣음" : !pickPhoneOk ? " - 고른 뒤 묶음 안 바뀜 (빈 값)" : (w.res.custPhoneNumN >= 2) ? " - 빈 값" : "") ")"
            . " · 종료일 " StrLen(out.endDate) "자"   ; 0.10.0 계약종료일 (글자 수만 - 날짜는 남기지 않음)
            . ((w.res.endHdrN >= 2) ? " · 종료일 머리글 " w.res.endHdrN "개 - 빈 값" : "")   ; 재점검 ed-1 (애매 - 개수만)
            . ((w.addrOk && w.res.addrDelSkip) ? " · 주소 해지·만기 " w.res.addrDelSkip "줄 건너뜀" : "")   ; 0.2.0 (사용자 2026-11-04) - 개수만
            . (w.stale ? " · 고객 목록 글자가 조회 전과 같음 - 한도 뒤 받음" : "") ")")   ; 점검 fix-5 꼬리 (고정 낱말)
        if (w.addrOk && w.res.addrAllDel)   ; 0.2.0 개발 결정: 고를 계약이 모두 해지·만기 -> 지금처럼 맨 위 계약 주소 (HUD 표시용이라 멈추지 않음)
            Log("F1   CSMS 주소 고를 계약이 모두 해지·만기 -> 맨 위 계약 주소 (그대로)")
    } else
        Log("F1   CSMS 결과 없음" (out.again ? " (계약자연락처·실사용자연락처 모두)" : " (" ((mode != "") ? mode : "연락처 종류 모름") " 조회)"))
    ; [구독 청약 내역조회] 0.5.0 (사용자 2026-11-06): 계약자·실사용자 모두 결과 없음일 때만 하단 '구독 청약 내역조회' 탭에서 한 번 더 (CsmsSubscribeLookup)
    ;  - 결과는 out.sub { state: 'done'('조회' 누름 - 결과는 보지 않음, 0.7.0) / 'fail'(조회 못 함), why } -> 호출부(ExtractCustomerInfo) 안내
    ;  - 연락처 종류를 몰라 한 번만 조회한 길(again 거짓)은 하지 않음 (둘 다 결과 없음이 확실할 때만)
    if (w.state == "none" && out.again) {
        SetStep("CSMS 청약 내역조회")
        BgStopNote := "고객정보 추출·CSMS 조회(계약자·실사용자 모두 결과 없음)는 끝났습니다. 구독 청약 내역조회는 직접 해 주세요" clipTail   ; 점검 v50-s2
        out.sub := CsmsSubscribeLookup(targetHwnd, phoneNum)
        if (!IsMacroRunning)
            return "중지됨"
    }
    return ""
}

; [CSMS 하단 '고객 통합 관리' 탭 준비·이동] F1 CsmsSearchPhone·Shift+F1 ShiftF1CsmsRead가 함께 씀 (0.6.0 전반 점검 C3 - 사용자 2026-11-07 '추천대로': 같은 조건식 두 벌을 하나로)
;  - 읽기: 상담 크롬 창 h의 CSMS 화면 (FlowScan.ScanCsmsPhoneSearch - 하단 탭·선택 상태·번호 칸)
;  - 1) 기다림 (최대 3초 x 대기배율, 0.1초마다): 탭이 보이고 선택 상태가 0(다른 탭) 또는 1(+ 번호 칸 '입력하세요.')
;       (선택 상태를 아직 못 읽으면(-1) 계속 / 탭 전환 직후 크롬 화면 읽기가 늦게 열리는 경우 대비)
;  - 2) 0(다른 탭)이면 로그 '<logHead> 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름' + 그 탭 누름(SafeClick - 화면에 보이는 것 중 가장 아래, 다른 탭은 닫지 않음)
;       -> 선택 1 + 번호 칸이 보일 때까지 다시 기다림 (최대 3초 x 대기배율 - 탭 선택이 먼저 바뀌고 칸이 늦게 보이면 번호·종류를 빈 값으로 읽지 않게, 점검 r50-n7·d2)
;  - titleOk (선택 - 함수): 참일 때만 화면을 읽음 (F1은 2번 탭 창 제목에 'CSMS'가 있는지 - IsCsmsTab / Shift+F1은 없음)
;  - 반환 { s: 마지막 읽기(못 읽었으면 0), stage, tabbed: 탭을 눌러 돌렸는지 }
;     · stage: 'ok' / 'settle'(1 기다림 실패) / 'click'(누르기 실패 - SafeClick 멈춤 길이 정리함) / 'switch'(2 다시 기다림 실패) - 안내·로그는 부르는 쪽
CsmsMainTabReady(h, logHead, titleOk := 0) {
    s := 0
    Ok() => !IsObject(titleOk) || titleOk.Call()
    if !WaitUntil(() => (Ok() && (s := FlowScan.ScanCsmsPhoneSearch(h)).tab && (s.tabSel == 0 || (s.tabSel == 1 && s.input))) ? s : 0, WaitMs(3000), 100)
        return { s: s, stage: "settle", tabbed: false }
    if (s.tabSel == 1)
        return { s: s, stage: "ok", tabbed: false }
    Log(logHead " 하단 탭이 '고객 통합 관리'가 아님 -> 그 탭 누름")
    if !SafeClick(s.tab, 50)
        return { s: s, stage: "click", tabbed: false }
    s2 := 0
    if !WaitUntil(() => (Ok() && (s2 := FlowScan.ScanCsmsPhoneSearch(h)).tab && s2.tabSel == 1 && s2.input) ? s2 : 0, WaitMs(3000), 100)
        return { s: s2, stage: "switch", tabbed: false }
    return { s: s2, stage: "ok", tabbed: true }
}

; ==========================================================
; [구독 청약 내역조회] 0.5.0 (사용자 2026-11-06 '조회 내역이 없을 때 다른 탭에서 하나 더 조회' - 실측·결정은 FlowScan.ScanCsmsSubscribe 머리)
;  - 언제: F1·Shift+F1 메인 길의 CSMS 조회가 계약자·실사용자 모두 결과 없음일 때 (CsmsSearchPhone 끝 - [옵션] CSMS조회가 꺼져 있으면 CsmsSearchPhone 자체를 안 함)
;  - 차례: ① 하단 '구독 청약 내역조회' 탭을 이름으로 찾아 SafeClick -> 선택됨 + 등록일자·휴대폰번호(계약자) 칸·'조회' 단추가 보일 때까지 (3초 x 대기배율)
;          ② 등록일자 시작 칸: 값(숫자만)이 이미 20260101이면 그대로 (사용자 '만약 되어있으면 그냥 조회') / 아니면 칸 누름 -> 커서 확인 -> ^a -> '2026.01.01'(점 포함 - 사용자) -> 값 확인
;          ③ 휴대폰번호(계약자) 칸: 누름 -> 커서 확인('입력하세요') -> ^a -> 인입번호 -> 값(숫자만) 확인
;          ④ '조회' 단추 다시 읽기(입력 뒤 새로 찾은 단추 - 못 읽거나 단추가 1개가 아니면 ①에서 찾은 단추 + 로그 한 줄) -> '조회' SafeClick -> 바로 끝
;  - 0.7.0 (사용자 2026-11-09 '청약 정보 조회까지만 하고 다른 거는 하지 말자 … 조회만 하고 뜨는지 안 뜨는지까지는 하지 마'): '조회' 뒤 결과는 보지 않음
;    (예전 ⑤ 결과 판정 5초 x 대기배율 - n건이면 그 화면·0건이면 크롬 1번 탭 - 를 뺌 / 업무 PC 오류 파일 2026-11-09 11:31:21 '결과를 가리지 못함' 멈춤) - 화면은 CSMS 청약 화면 그대로
;  - 반환 { state: 'done'('조회' 누름) / 'fail', why(조회 못 한 이유 - 고정 낱말) } / 중지(Esc)면 state 'fail' why '중지됨'
;  - 로그는 고정 낱말·개수만 (번호·날짜 값 없음) / 키 입력 전 커서 확인(WaitFocus) - 판정 못 하면 입력하지 않고 'fail'
;  - 개발 결정: 날짜·번호 값 확인은 숫자만 비교 (서식(점·하이픈)은 화면이 바꿀 수 있음 - 짐작)
; ==========================================================
CsmsSubscribeLookup(targetHwnd, phoneNum) {
    global IsMacroRunning
    Fail(why) {
        Log("F1   CSMS 청약 내역조회 못 함 - " why)
        return { state: "fail", why: why }
    }
    Ready(s) => (s.ok && s.tab && s.tabSel == 1 && s.date && s.phoneIn && s.btn)
    s := FlowScan.ScanCsmsSubscribe(targetHwnd)
    if (!s.ok)
        return Fail("화면 읽기 실패")
    if (!s.tab)
        return Fail("하단 '구독 청약 내역조회' 탭을 찾지 못함")
    if !Ready(s) {
        if (s.tabSel != 1) {
            Log("F1   CSMS 결과 없음 -> 하단 '구독 청약 내역조회' 탭 누름")
            if !SafeClick(s.tab, 50)
                return Fail("중지됨")
        }
        if !WaitUntil(() => Ready(s := FlowScan.ScanCsmsSubscribe(targetHwnd)), WaitMs(3000), 100)
            return IsMacroRunning ? Fail("청약 탭으로 바뀌거나 등록일자·휴대폰번호(계약자) 칸·조회 단추가 보이는 것을 확인하지 못함 (탭 선택 " s.tabSel " · 등록일자 칸 " (s.date ? 1 : 0) " · 휴대폰번호 칸 " (s.phoneIn ? 1 : 0) " · 조회 단추 " s.btnN "개" (s.ok ? "" : " · 화면 읽기 실패") ")") : Fail("중지됨")   ; (점검 v50-s3)
    }
    ; ② 등록일자 시작 칸
    dv := ""
    try dv := UIAHelper.GetValue(s.date.ref)
    if (RegExReplace(dv, "\D") == "20260101") {
        Log("F1   CSMS 청약 등록일자 시작이 이미 기준일 -> 그대로")
    } else {
        if !SafeClick(s.date, 50)
            return Fail("중지됨")
        fi := ""
        if ((fr := WaitFocus("YYYY.MM.DD", 50004, &fi)) != 1)   ; 점검 v50-d2: 다른 요소(0)·판정 불가(-1)·커서 정보(라벨 이름 또는 '(이름 n자)')를 이유에
            return IsMacroRunning ? Fail("등록일자 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") " - " fi ") - 입력하지 않음") : Fail("중지됨")
        Send("^a")
        Sleep(50)
        SendText("2026.01.01")   ; 사용자 2026-11-06 '2026.01.01으로 입력해야해' (점 포함)
        fn := "", fv := ""
        if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == "20260101"), WaitMs(1000), 50, 2)
            return IsMacroRunning ? Fail("등록일자 입력 확인 안 됨 (" ((fn == "YYYY.MM.DD") ? "읽은 값 모양 '" SubStr(RegExReplace(RegExReplace(fv, "\d", "9"), "[^9.\-/]", "?"), 1, 20) "'" : "커서가 등록일자 칸 밖") ")") : Fail("중지됨")
            ; (점검 v50-d2·r50-f2: 커서가 등록일자 칸('YYYY.MM.DD')일 때만 값 모양 - 숫자는 9, 숫자·점·하이픈·빗금 밖 글자는 '?', 20자까지 / 다른 칸·창이면 그 값을 남기지 않음 - 고객 글자일 수 있음)
        Log("F1   CSMS 청약 등록일자 시작을 기준일로 바꿈")
    }
    ; ③ 휴대폰번호(계약자) 칸
    if !SafeClick(s.phoneIn, 50)
        return Fail("중지됨")
    fi := ""
    if ((fr := WaitFocus("입력하세요", 50004, &fi)) != 1)
        return IsMacroRunning ? Fail("휴대폰번호(계약자) 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") " - " fi ") - 입력하지 않음") : Fail("중지됨")   ; (점검 v50-d2)
    Send("^a")
    Sleep(50)
    SendText(phoneNum)
    fn := "", fv := ""
    if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), WaitMs(1000), 50, 2)
        return IsMacroRunning ? Fail("휴대폰번호(계약자) 입력 확인 안 됨 (" ((fn == "입력하세요") ? "읽은 값 " StrLen(RegExReplace(fv, "\D")) "자리" : "커서가 휴대폰번호 칸 밖") ")") : Fail("중지됨")   ; (점검 v50-d2·r50-f2: 자리 수만 - 커서가 그 칸일 때만)
    ; ④ '조회' (입력 뒤 화면이 다시 그려졌을 수 있어 단추를 한 번 더 읽어 새 단추를 누름 - 못 읽거나 못 찾으면 ①의 단추 / 0.5.0부터 같음)
    pre := FlowScan.ScanCsmsSubscribe(targetHwnd)
    btn := (pre.ok && pre.btn) ? pre.btn : s.btn
    if !(pre.ok && pre.btn)   ; 0.7.0 점검 K2: 다시 읽기 실패·단추가 1개가 아님 -> 동작은 그대로(처음 단추) + 로그 한 줄 (고정 낱말·개수만)
        Log("F1   CSMS 청약 '조회' 전 다시 읽기 " (pre.ok ? "단추 " pre.btnN "개" : "실패") " - 처음 찾은 단추로 누름")
    if !SafeClick(btn, 50)
        return Fail("중지됨")
    ; 0.7.0 (사용자 2026-11-09): 여기서 끝 - 결과(건수·결과 줄)는 보지 않고 화면도 옮기지 않음
    Log("F1   CSMS 청약 내역 '조회' 누름 - 결과는 보지 않음(사용자 2026-11-09)")
    return { state: "done", why: "" }
}

; [연락처 카드 '전화번호1' 짝 고르기] 0.5.0 D - 제목 [{ x, y, w, h, cx, cy }]·링크 [{ …, num(숫자만) }] -> { phone, why, titleN, linkN, pairN } (순수 함수 - t5)
;  - 사용자 2026-11-06 '전화번호1로 조회하면 됨' - '전화번호2'는 쓰지 않음 (제목이 '전화번호1'인 칸만 - 전화번호1이 비고 전화번호2만 있어도 그 링크를 쓰지 않음)
;  - 짝 규칙 = 제목이 링크 위에 쌓인 꼴만 (업무 PC 실측 2026-11-06 15:36:40 F10, 같은 고객 화면):
;    · '전화번호1' 제목 = 텍스트 [50020] (이름 가림 '(글 5자)' - 글자 수 맞음, role=description, LegacyIAccessible만) 화면 41,447 52x17
;      / 링크 41,463 110x20 -> 링크 위쪽 - 제목 위쪽 16px · x 차 0 / 제목의 부모 1단계 = 링크의 부모 2단계 slds-form-element_readonly 244x42 (같은 칸) > slds-card cSC_ContactCard
;    · 15:30 실측: 두 칸 배치 - 전화번호1 링크 41,463 · 다른 번호 308,463 (같은 줄, 칸 사이 267px) / 줄 위치는 고객마다 다름 (앞 실측 41,531) - 좌표·줄 순서로 고르지 않고 제목으로
;    -> 링크 위쪽이 제목 위쪽보다 10~30px 아래 + 왼쪽 x 차 10px 안 / 거리 = 세로 차 + 가로 차 / 제목마다 가장 가까운 링크
;    · '같은 줄 왼쪽 제목' 꼴은 뺌 (실측에 없는 꼴 - 오른쪽 칸 링크와 잘못 짝 지을 위험만)
;    · 제목 둘 이상이 서로 다른 번호와 짝이 되거나, 한 제목에 가장 가까운 링크가 같은 거리로 다른 번호 둘이면 애매 (멈춤)
;  - why (못 찾은 이유 - 고정 낱말, 로그·멈춤 이유): ''전화번호1' 칸 제목 없음' / ''전화번호1' 짝 링크 없음' / ''전화번호1' 짝이 여럿이라 애매' / "" (찾음)
;  - pairN = 짝 후보 수 (업무 PC에서 실패하면 개수로 원인을 봄)
ContactCardPick(titles, links) {
    out := { phone: "", why: "", titleN: titles.Length, linkN: links.Length, pairN: 0 }
    if (!titles.Length) {
        out.why := "'전화번호1' 칸 제목 없음"
        return out
    }
    perTitle := []
    for t in titles {
        tb := 0, tie := false
        for l in links {
            if (l.y - t.y < 10 || l.y - t.y > 30 || Abs(l.x - t.x) > 10)
                continue
            d := (l.y - t.y) + Abs(l.x - t.x)
            out.pairN++
            if (!tb || d < tb.d)
                tb := { d: d, num: l.num }, tie := false
            else if (d == tb.d && l.num != tb.num)
                tie := true
        }
        if (tb)
            perTitle.Push({ num: tb.num, tie: tie })
    }
    if (!perTitle.Length) {
        out.why := "'전화번호1' 짝 링크 없음"
        return out
    }
    nums := Map()
    for pt in perTitle {
        if (pt.tie) {
            out.why := "'전화번호1' 짝이 여럿이라 애매"
            return out
        }
        nums[pt.num] := true
    }
    if (nums.Count > 1) {
        out.why := "'전화번호1' 짝이 여럿이라 애매"
        return out
    }
    out.phone := perTitle[1].num
    return out
}

; ==========================================================
; [생년월일 있는 고객 줄 고르기] 0.5.0 C (사용자 2026-11-06 'CSMS 조회할 때 생년월일이 없는 계약권이 나올 경우 그 밑에 있는 걸로 옮겨줘
;   - 밑에 있는 걸 조회해서 변수를 등록하기는 했는데 그 위에 있는 것에 선택이 되어 있어 - 선택을 생년월일이 있는 걸로 해 줘')
;  - 언제: F1·Shift+F1 메인 길 CSMS 결과 있음 (CsmsSearchPhone) + 고객 줄 2개 이상 + 쓸 줄(생년월일 있는 첫 줄)이 골라진 줄이 아님 (ScanCsmsResult pickNeed)
;    / CSMS 탭 Shift+F1(화면만 읽기 - ShiftF1CsmsRead)은 누르지 않음
;  - 업무 PC 실측 2026-11-06 16:16~16:27 (scratchpad measure_050_고객줄 - 고객 글자 없음): 위 줄은 생년월일 칸 요소 자체가 없음 / 아래 줄 이름 칸 [50029] gridcell
;    'rg-data-cell left-align rg-data-readonly-cell' 146x38, LegacyIAccessible뿐 (기본 동작 '두 번 클릭') / 손으로 누르면 그 칸 'rg-focused-cell'·줄 'rg-focused-row'
;    + 고객 계약 목록·오른쪽 고객 정보(휴대폰번호·전화번호·주소)가 그 고객 것으로 바뀜
;  - 하기:
;    ① 고르기 전 화면 다시 읽기 (점검 r50-n1·d5·n6): 0.5초 x 대기배율 안에서 결과 있음 + 연달아 읽은 두 서명(고객·계약·묶음)이 같을 때(안정 - 조회 뒤 다시 그리는 중에 누르지 않게)
;       · 점검 z50-f1·r2: CsmsWaitResult가 preHit(같은 번호 다시 조회 - 조회 전 화면이 이미 결과)로 받았으면 '조회' 뒤 1초 x 대기배율이 지난 다음의 두 읽기만 셈
;         (응답 전 옛 화면은 두 읽기가 늘 같아 응답으로 다시 그려지기 전에 누를 수 있음 - 응답은 사용자 말로 '보통 1초 안') / 한도도 그만큼 늘림
;       / 끝내 못 받으면 nameOnly + 로그
;       / 그사이 쓸 줄이 이미 골라졌으면(pickNeed 거짓 - 사용자가 직접 고름 등): 점검 z50-r4 - CsmsWaitResult 마지막 읽기(w.sig - 위 줄이 골라진 화면)와 비교해 ⑤와 같이
;         계약 목록·묶음이 바뀔 때까지 본 뒤 받음 (끝내 안 바뀌면 conOk·grpOk 거짓 - 호출부가 주소·휴대폰 빈 값)
;    ② 앞 창이 상담 크롬 창이 아니면 누르지 않음 (점검 r50-g1, 사용자 '안 누르고 이름만 넣음' - SafeClick의 포커스 잃음 새로고침 멈춤으로 가지 않게) -> nameOnly
;    ③ 쓸 줄 이름 칸 SafeClick ④ 그 줄이 골라졌는지 (1.5초 x 대기배율)
;    ⑤ 계약 목록과 오른쪽 묶음이 모두 누르기 전과 달라질 때까지 (3초 x 대기배율 - 점검 r50-n4)
;       · 계약 목록: 칸이 그려진 채 글자가 다름 / '결과 없음'은 1.5초 x 대기배율 동안 그대로일 때만 (점검 r50-n3 - CsmsWaitResult noneSince와 같게, 불러오는 동안 잠깐 비는 것 - 짐작)
;         - 점검 z50-f3·r1: 누르기 전도 '결과 없음'이었어도 같음 (골라짐을 확인한 뒤라 그 고객도 계약이 없는 것 - 주소는 어차피 빈 값, 거짓 '주소 못 읽음'·3초 기다림 없앰)
;       · 묶음: 오른쪽 '휴대폰번호·전화번호(·주소)' 묶음 글이 바뀜, 또는 지금 '휴대폰번호' 묶음 번호가 조회 번호와 같음 (짐작: 계약 목록과 묶음 중 어느 것이 먼저 그려지는지 실측 없음)
;       · 한도 끝: 계약 목록이 안 바뀌었으면 conOk 거짓(호출부가 주소 빈 값 - 점검 r50-n2·d1, csms-1과 같은 규칙) / 묶음이 안 바뀌었으면 grpOk 거짓(휴대폰 빈 값)
;         (두 고객의 묶음 글이 같고 번호가 조회 번호와 다를 때만 3초 x 대기배율을 다 기다리고 휴대폰이 빔 - 안전 쪽)
;    ⑥ 새 화면 결과(이름·생년월일·주소·휴대폰 묶음)를 돌려줌
;  - nameOnly (사용자 '이름만 넣고 안내': 이름·생년월일만, 주소·휴대폰번호 빈 값 + 툴팁 '아래 고객 선택 못 함 - 직접 눌러 주세요'):
;    고르기 전 다시 읽기 실패·안정 안 됨 / 앞 창 다름 / 이름 칸 못 찾음 / 골라짐 확인 안 됨
;  - 개발 결정: 골라진 뒤 새 화면이 '결과 있음'이 아니면 (번호가 맞는 칸·묶음이 없음) 주소·번호를 믿을 수 없어 nameOnly (툴팁 '아래 고객 주소·번호 못 읽음 - 직접 확인')
;  - 짐작: 기본 동작 이름이 '두 번 클릭'이라 누른 뒤 다른 창·팝업이 뜨는지 모름 (크롬 기본 동작은 한 번 누름과 같다고 봄)
;    -> 누른 뒤 고객 목록('구독고객명' 머리글)이 연달아 3번(약 0.3초) 안 보이거나, 한도 끝 마지막 읽기에 안 보이거나 읽기 실패면(점검 r50-n5 - 창이 크롬을 가림) 멈춤 쪽
;       (err - 호출부 '완료(CSMS 결과 확인 못 함)' + 오류 파일)
;  - w: CsmsWaitResult 결과 (preHit·t0·sig - 없으면 0) / 반환 { res: 새 결과(0 = 고를 일 없음·nameOnly), nameOnly, note(nameOnly 툴팁 꼬리), err, picked(눌러 고름), conOk, grpOk } / 로그는 고정 낱말·개수만
; ==========================================================
CsmsPickRow(targetHwnd, phoneNum, mode, w := 0) {
    global IsMacroRunning
    out := { res: 0, nameOnly: false, note: "", err: "", picked: false, conOk: true, grpOk: true }
    NameOnly(why, note := "아래 고객 선택 못 함 - 직접 눌러 주세요") {
        Log("F1   CSMS " why " - 이름·생년월일만 (주소·휴대폰 빈 값)")
        out.nameOnly := true, out.note := note
        return out
    }
    SigPart(sgx, k) => (IsObject(sgx) && sgx.HasOwnProp(k)) ? sgx.%k% : ""
    ; ① 고르기 전 화면 (두 번 읽어 같을 때 / preHit면 '조회' 뒤 1초 x 대기배율 지난 뒤부터)
    r0 := 0, sg0 := 0, cell := 0, prevSg := 0, r0Ok := false
    preHit := (IsObject(w) && w.HasOwnProp("preHit") && w.preHit)
    holdLeft := preHit ? Max(0, WaitMs(1000) - (A_TickCount - w.t0)) : 0, holdEnd := A_TickCount + holdLeft
    Stable0() {
        s0 := 0, c0 := 0
        r0 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode, &s0, false, &c0)
        r0Ok := (r0.ok && r0.found && IsObject(s0))
        same := (r0Ok && IsObject(prevSg) && SigPart(prevSg, "cust") == SigPart(s0, "cust") && SigPart(prevSg, "con") == SigPart(s0, "con") && SigPart(prevSg, "grp") == SigPart(s0, "grp"))
        if (A_TickCount < holdEnd)                   ; (z50-f1: 응답 전일 수 있는 화면 - 이 읽기는 다음 비교의 앞 읽기로도 쓰지 않음)
            same := false, prevSg := 0
        else
            prevSg := r0Ok ? s0 : 0
        sg0 := s0, cell := c0
        return same ? 1 : 0
    }
    stable := WaitUntil(Stable0, WaitMs(500) + holdLeft, 100, 3)
    if (preHit)
        Log("F1   CSMS 같은 번호 다시 조회 - 고르기 전 '조회' 뒤 " WaitMs(1000) "ms 기다린 뒤 두 번 읽음")
    if (!IsMacroRunning) {
        out.err := "중지됨"
        return out
    }
    if (!r0Ok)
        return NameOnly("고르기 전 다시 읽기 실패 (결과 있음 아님)")
    if (!stable)
        return NameOnly("고르기 전 화면이 그려지는 중 (두 번 읽기 다름)")
    ; ⑤에서 쓰는 '계약 목록·묶음 바뀜' 기다림 (base: 비교할 앞 서명 - 누르기 전 sg0 / 손으로 고른 길은 w.sig) - conOk·grpOk·r2를 채움
    sg := 0, r2 := 0, noneSince := 0, conOk := false, grpOk := false, base := 0
    noneMs := WaitMs(1500)
    ConChanged() {
        s2 := 0
        r2 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode, &s2)
        sg := s2
        if !(r2.ok && IsObject(s2))
            return 0
        if (s2.conNone) {                            ; 점검 r50-n3·z50-f3: '결과 없음'은 1.5초 x 대기배율 동안 그대로일 때만 (앞도 '결과 없음'이었어도 - 골라짐 확인 뒤라 이 고객도 계약 없음)
            if (!noneSince)
                noneSince := A_TickCount
            conOk := (A_TickCount - noneSince >= noneMs)
        } else {
            noneSince := 0
            conOk := (s2.conDrawn && s2.con != base.con)
        }
        ; 묶음: 바뀜 / 또는 지금 '휴대폰번호' 묶음 번호가 조회 번호와 같음 (조정자 2026-11-06 n4 보완 - 전화번호로 찾은 두 줄은 같은 사람 두 번 등록이 대부분이라
        ;  두 고객 묶음 번호가 같을 수 있음: 조회 번호와 같으면 어느 고객 묶음이든 값이 같아 기다리거나 비울 필요 없음 / 실사용자 조회는 묶음 번호가 조회 번호와 다를 수 있어 바뀜만 봄)
        grpOk := (SigPart(s2, "grp") != SigPart(base, "grp") || (phoneNum != "" && RegExReplace(r2.custPhone, "\D") == phoneNum))
        return (conOk && grpOk) ? 1 : 0
    }
    if (!r0.pickNeed) {
        ; 점검 z50-r4: 그사이 손으로 골라 쓸 줄이 이미 골라짐 -> 위 줄이 골라졌던 화면(w.sig)과 비교해 계약 목록·묶음이 바뀔 때까지 본 뒤 받음
        wSig := (IsObject(w) && w.HasOwnProp("sig")) ? w.sig : 0
        if IsObject(wSig) {
            base := wSig
            WaitUntil(ConChanged, WaitMs(3000), 100, 2)
            if (!IsMacroRunning) {
                out.err := "중지됨"
                return out
            }
        }
        useR2 := (IsObject(wSig) && IsObject(r2) && r2.ok && r2.found)
        out.res := useR2 ? r2 : r0, out.conOk := useR2 && conOk, out.grpOk := useR2 && grpOk
        Log("F1   CSMS 다시 읽으니 고를 일 없음 (생년월일 있는 줄이 골라짐) -> 계약 목록 " (out.conOk ? "바뀜" : "안 바뀜 -> 주소 빈 값") (out.grpOk ? "" : " · 오른쪽 묶음 안 바뀜 -> 휴대폰 빈 값"))
        return out
    }
    SetStep("CSMS 고객 줄 고르기")
    Log("F1   CSMS 고객 줄 " r0.custRowN "개 - 생년월일 있는 " r0.pickIdx "째 줄이 " (r0.pickFKnown ? "골라져 있지 않음" : "맨 위 줄이 아님 (골라진 줄 못 가림)") " -> 그 줄 이름 칸 누름")
    if !IsObject(cell)
        return NameOnly("고를 줄 이름 칸을 못 찾음")
    ; ② 앞 창 (점검 r50-g1)
    if !WinActive("ahk_id " targetHwnd)
        return NameOnly("앞 창이 상담 크롬 창이 아니라 고객 줄을 누르지 않음")
    if !SafeClick(cell, 50) {
        out.err := "중지됨"
        return out
    }
    out.picked := true
    ; ④ 골라졌는지 (고객 목록이 연달아 3번 안 보이면 다른 화면으로 봄 - 다시 그리는 동안 한 번 비는 것은 넘김)
    r1 := 0, goneN := 0, lastOk := true
    Picked() {
        r1 := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, mode)
        lastOk := r1.ok
        goneN := (r1.ok && !r1.custHdr) ? goneN + 1 : 0
        return (goneN >= 3 || (r1.ok && r1.pickFocused)) ? 1 : 0
    }
    ok := WaitUntil(Picked, WaitMs(1500), 100, 2)
    if (!IsMacroRunning) {
        out.err := "중지됨"
        return out
    }
    if (goneN >= 3 || (!ok && goneN > 0)) {   ; (연달아 3번 / 한도 끝 마지막 읽기에도 안 보임)
        out.err := "고객 줄을 누른 뒤 고객 목록이 보이지 않음 (다른 화면·창이 뜬 것으로 봄)"
        return out
    }
    if (!ok && !lastOk) {                     ; 점검 r50-n5: 한도 끝 마지막 읽기가 실패 (뜬 창이 크롬을 가려 읽기가 비는 경우 - 짐작)
        out.err := "고객 줄을 누른 뒤 고객 목록을 읽지 못함 (다른 화면·창이 뜬 것으로 봄)"
        return out
    }
    if (!ok)
        return NameOnly("아래 고객 줄 고르기 확인 안 됨")
    ; ⑤ 계약 목록·오른쪽 묶음이 바뀔 때까지 (누르기 전 서명과 비교)
    base := sg0, noneSince := 0
    WaitUntil(ConChanged, WaitMs(3000), 100, 2)
    if (!IsMacroRunning) {
        out.err := "중지됨"
        return out
    }
    if (!IsObject(r2) || !r2.ok || !r2.custHdr) {
        out.err := "고객 줄을 누른 뒤 고객 목록을 읽지 못함 (다른 화면·창이 뜬 것으로 봄)"
        return out
    }
    tail := (conOk ? "바뀜" : "안 바뀜 (한도 " WaitMs(3000) "ms) -> 주소 빈 값") (grpOk ? "" : " · 오른쪽 묶음 안 바뀜 -> 휴대폰 빈 값")
    if (!r2.found)
        return NameOnly("아래 고객 줄 고름 -> 계약 목록 " tail " · 번호가 맞는 칸·묶음 없음", "아래 고객 주소·번호 못 읽음 - 직접 확인")
    Log("F1   CSMS 아래 고객 줄 고름 -> 계약 목록 " tail " (계약 칸 " r2.contractCellN "개)")
    out.res := r2, out.conOk := conOk, out.grpOk := grpOk
    return out
}


; [CSMS 연락처 종류 낱말] 콤보 값 -> 결과 확인 길 ('계약자' / '실사용자' / '' = 모름 - 7.3.0)
CsmsKindMode(val) => (val == "계약자연락처") ? "계약자" : (val == "실사용자연락처") ? "실사용자" : ""

; [CSMS 결과 개수 요약] 결과를 못 가렸을 때 이유에 붙임 (개수·참거짓만 - 고객 정보 없음, 7.3.0)
CsmsResultCounts(r) {
    if !IsObject(r)
        return "읽기 없음"
    if (!r.ok)
        return "화면 읽기 실패"
    return "머리글 " r.hdrN "개 · '구독고객명' 머리글 " (r.custHdr ? "있음" : "없음") " · 이름 칸 " r.nameCellN "개 · 번호 일치 "
        . ((r.groupHit || r.contractHit) ? "있음" : "없음") " · '조회결과가 없습니다' " r.noResN "개(고객 목록 " r.noResCust ")"
}

; ==========================================================
; [F1 CSMS 결과 기다림] 7.3.0 (사용자 2026-10-27 / 점검 csms-1 고침)
;  - 읽는 곳: CSMS 결과 표·고객 정보 묶음 (FlowScan.ScanCsmsResult를 0.5초마다 - 0.12.0 사용자 "csms도", 0.11.0까지 0.15초) / 한도 5초 x 대기배율
;  - pre·preSig: '조회'를 누르기 바로 전에 읽은 결과와 서명 (CsmsKindAndSearch - 서명은 메모리만, 로그·Keep에 넣지 않음)
;  - 결과 없음: 조회 뒤 0.5초 x 대기배율 동안은 받지 않음 (7.8.0 - 조회 전 화면이 앞 고객 결과였어도 늘 / 조회 전이 이미 '결과 없음'이면 1초 - 예전: 그때만 1.5초, 평소 0초)
;    (그 사이 새 결과가 보이면 결과 있음 - 결과가 그려지기 전의 '결과 없음' 화면을 잘못 보지 않게)
;  - 결과 있음 (조회한 번호가 보임):
;    · 조회 전에도 그 번호가 보였으면(같은 고객 다시 조회) 바로 받음
;    · 아니면 고객 목록 서명이 조회 전과 달라졌고 계약 목록도 달라졌을 때 받음 (앞 고객 이름·주소를 읽지 않게)
;      - 계약 목록: 계약 칸이 있으면 '계약번호' 글자가 달라졌을 때 / '조회결과가 없습니다'뿐이면 1.5초 x 대기배율 동안 그대로일 때 '계약 없음'
;        (로딩 중 잠깐 비는 것과 구분 - 1.5초는 고객 목록이 바뀐 회차부터만 셈(점검 fix-1), 조회 전에도 '결과 없음'이었어도 고객 목록이 바뀐 뒤 1.5초 그대로면 계약 없음)
;    · 한도 안에 계약 목록이 안 바뀌면 결과는 받고 주소만 빈 값 (addrOk 거짓 - 호출부가 로그 한 줄)
;    · 한도까지 고객 목록 글자가 조회 전과 같아도 결과는 받음 (점검 fix-5 - 조회 전에는 안 보이던 번호가 보임 = 같은 이름·생년월일의 다른 기록,
;      이름·생년월일은 글자가 같으니 그대로, 주소는 위 계약 목록 규칙대로 / stale 참 - 호출부가 로그 꼬리)
;    · 조회 전 읽기가 끝내 실패했으면 서명 비교 없이 받음 (계약 목록은 그려진 뒤 - 예전 규칙 / CsmsPreRead가 로그 한 줄)
;  - 반환 { state: 'found' / 'none' / '' (한도 넘김·중지), res: 마지막 읽기, addrOk, stale }
; ==========================================================
CsmsWaitResult(targetHwnd, phone, mode, pre, preSig) {
    ; noneHold: '조회결과가 없습니다'를 결과 없음으로 받기 전 늘 기다리는 시간 (7.8.0 사용자 2026-11-02 '계약자 결과가 나오기 전에 실사용자로 바뀜' - 0.5초 x 대기배율)
    ;  - 예전: 조회 전 화면이 이미 '결과 없음'일 때만 1.5초, 앞 고객 결과가 떠 있던 평소에는 0초 -> 조회 직후 잠깐 보이는 '조회결과가 없습니다'를
    ;    바로 받아 계약자 결과가 그려지기 전에 실사용자로 넘어감 (F1 점검 csms1과 같은 원인) / 사용자: 보통 1초 안에 끝남, 기다림은 0.5초 정도로
    ;  - 7.8.0 점검 gap1 (사용자 2026-11-02 '그 경우는 1초'): 조회 전 화면이 이미 '결과 없음'이면(실사용자 다시 조회는 늘 이 경우) 1초 x 대기배율
    ;    (새 결과가 그려질 때까지 옛 '조회결과가 없습니다'가 그대로 보여 0.5초면 그 뒤에 그려지는 결과를 놓침 - 예전 1.5초)
    ;  - 업무 PC 로그 2026-11-10 (v0.9.0): 실사용자 다시 조회 결과 있음 156·937·1203ms · 계약자 결과 있음 156~1609ms(12번) -> 실사용자 1초를 0.5초로 줄이지 않음 (사용자 물음 "0.5초로 줄여도 될까?"에 답)
    ;  - hold(1.5초)는 계약 목록 '계약 없음' 확인에만 그대로 씀 (주소)
    ; [간격 0.5초] 0.12.0 (사용자 2026-11-10 '모니터링하는 건 전부 0.5로 늘리자 csms도' - 고른 범위 '결과 기다림만'): 확인 간격 0.15초 -> 0.5초 (아래 WaitUntil)
    ;  - 읽기는 0초·약 0.5초·약 1초·… (읽기가 오래 걸리면 그만큼 뒤) - 시간 판정(noneHold·hold)은 고치지 않아도 같은 뜻으로 맞음
    ;  - noneHold 0.5초: 첫 읽기(0초)는 안 받고 둘째 읽기(약 0.5초 + 읽기 시간)에 받음 / 1초(조회 전이 '결과 없음'): 셋째 읽기 - 읽기가 길면 0.11.0보다 약 0.7초까지 늦음 (점검 iv-4)
    ;  - hold 1.5초('계약 없음'): 고객 목록이 바뀐 읽기부터 1.5초가 찬 읽기 (주기 = 0.5초 + 읽기 시간이라 0.11.0(0.15초 + 읽기 시간)보다 약 1초까지 늦을 수 있음 - 점검 iv-4)
    ;  - 결과 있음: 결과가 그려진 뒤 다음 읽기까지 최대 0.5초 (예전 최대 0.15초 - 최대 0.35초 늦음) / 한도 5초 안 읽기 수 약 10번 (예전 약 30번)
    known := (IsObject(pre) && pre.ok && IsObject(preSig))
    wasNone := (!known || pre.none)
    start := A_TickCount, hold := WaitMs(1500), noneHold := WaitMs(wasNone ? 1000 : 500), last := 0, sig := 0
    preHit := (known && pre.found)
    custOk := false, conOk := false, noneSince := 0, byPre := false   ; byPre: 점검 z50-f1 - preHit로 받음 (호출부 CsmsPickRow가 고르기 전 더 기다림)
    Check() {
        chkSig := 0                                      ; (안쪽 함수 지역 - 바깥 sig에 담음)
        last := FlowScan.ScanCsmsResult(targetHwnd, phone, mode, &chkSig)
        sig := chkSig
        if (!last.found) {
            custOk := false, conOk := false, noneSince := 0
            return (last.none && A_TickCount - start >= noneHold)
        }
        if (preHit) {                                    ; 같은 번호 다시 조회 - 화면이 그대로여도 그 번호의 결과
            custOk := true, conOk := true, byPre := true
            return true
        }
        custOk := (!known || sig.cust !== preSig.cust)
        if (sig.conDrawn) {
            noneSince := 0
            conOk := (!known || sig.con !== preSig.con)
        } else if (sig.conNone && custOk) {             ; '계약 없음' 1.5초는 고객 목록이 바뀐 회차부터만 셈 (점검 fix-1 - 앞 고객의 '결과 없음'을 새 고객 것으로 보지 않게)
            if (!noneSince)
                noneSince := A_TickCount
            conOk := (A_TickCount - noneSince >= hold)
        } else {
            conOk := false, noneSince := 0
        }
        return (custOk && conOk)
    }
    WaitUntil(Check, WaitMs(5000), 500, 2)   ; 0.12.0 (사용자 2026-11-10 "모니터링하는 건 전부 0.5로 늘리자 csms도" - 결과 기다림만): 0.5초마다 (0.11.0까지 0.15초 - 결과를 받는 때가 최대 0.35초 늦음 / noneHold·hold 판정은 아래 [간격 0.5초] 주석)
    st := "", stale := false
    if IsObject(last) {
        if (last.found) {
            st := "found"
            stale := !custOk                             ; 점검 fix-5: 한도까지 고객 목록 글자가 조회 전과 같아도, 조회 전에는 안 보이던 번호가 보이면 받음 (같은 이름·생년월일의 다른 기록) - 호출부가 로그 꼬리
        } else if (last.none && A_TickCount - start >= noneHold)
            st := "none"
    }
    return { state: st, res: last, addrOk: (st == "found" && conOk), stale: stale, preHit: (st == "found" && byPre), t0: start, sig: sig }   ; preHit·t0·sig: 0.5.0 점검 z50-f1·r4 (CsmsPickRow - sig는 메모리만)
}

; ==========================================================
; [F1 마무리 - 연락처 종류 맞추기 + 번호 입력 + '조회'] 7.3.0 (사용자 2026-10-27): CsmsSearchPhone에서 뗌 (첫 조회·실사용자 다시 조회가 함께 씀)
;  - pair: ScanCsmsPhoneSearch 결과 (입력칸·조회 단추·연락처 종류 콤보) / isCsms: 2번 탭(CSMS)인지 보는 함수
;  - want: 맞출 연락처 종류 ('계약자연락처' = 첫 조회 / '실사용자연락처' = 다시 조회)
;  - again (다시 조회):
;    · 연락처 종류를 못 바꾸면 조회하지 않고 이유를 돌려줌 (첫 조회의 '그래도 조회'는 하지 않음 - 같은 종류로 다시 조회해도 소용없음)
;    · 입력칸 값(숫자만)이 인입번호와 같으면 칸을 누르거나 입력하지 않고 바로 '조회' (종류를 바꿔도 번호는 남음 - 사용자 확인 2026-10-26)
;      다르면 첫 조회와 같은 길 (칸 누름 -> 커서 확인(D1) -> ^a·입력 -> 값 확인)
;  - kindVal: '조회'를 누를 때의 연락처 종류 콤보 값 (호출부가 결과 확인 길·둘째 줄 종류 낱말을 정함)
;  - pre·preSig: '조회'를 누르기 바로 전 결과 읽기(ScanCsmsResult)와 그 서명 - CsmsWaitResult가 조회 전 화면과 비교 (서명은 메모리만)
;    (점검 csms-5: 입력·값 확인 뒤 '조회' 바로 앞에서 읽음 - 입력 단계에서 멈출 때 오류 파일 결정 읽기가 관계없는 표 읽기가 되지 않게, 조회 전 상태도 정확히)
;  - 반환·note: CsmsSearchPhone과 같음 ("" = '조회' 누름 / 그 밖 = 이유)
; ==========================================================
CsmsKindAndSearch(targetHwnd, phoneNum, pair, want, again, isCsms, &note := "", &kindVal := "", &pre := 0, &preSig := 0) {
    global IsMacroRunning
    note := "", kindVal := "", pre := 0, preSig := 0
    IsCsmsTab() => isCsms()
    ; [연락처 종류] 2026-10-22 사용자 요청 - 전화번호 칸 왼쪽 드롭다운(계약자연락처 / 실사용자연락처)을 want로 맞춘 뒤 입력·조회
    ;  (0.6.0 전반 점검 C12: 아래 '계약자연락처'는 첫 조회의 want - 7.3.0부터 실사용자 다시 조회는 want '실사용자연락처')
    ;  - 이미 want 값이면 건드리지 않음 (평소 1번 스캔에 콤보 값까지 읽으므로 추가 시간 거의 없음)
    ;    (항목이 2개라 목록을 열고 ↓·Enter만 누르면 늘 지금 값의 반대쪽이 고정됨 - 그래서 값이 이미 맞으면 손대지 않음, 사용자 수동 시험 2026-10-26)
    ;  - 아니면 키보드로 고름 (CsmsKeyPick - 콤보 칸에 커서 -> 목록 열기 -> 화살표로 want가 강조된 것을 확인한 뒤 Enter) -> 1.5초 안에 값 확인
    ;    7.0.3 (업무 PC 로그 2026-10-26, 사용자 요청): 예전 첫 길(▼ 열기 단추 + '계약자연락처' 항목 누름)을 뺌
    ;    - 7.0.2 로그: 항목을 누르면 목록은 닫히는데 값이 그대로 (약 1.3초 헛걸음) -> 이어서 키보드로는 약 0.2초에 바뀜 / v6 6.1.0 로그도 항목 누름은 안 됨
    ;    - 결정 c89 '두 길 두기 - 실측 뒤 한 길'의 실측이 이것
    ;  - [못 바꾸면 그래도 조회] 2026-10-22 사용자 선택 - 바꾸지 못하면 지금 선택된 종류 그대로 번호 입력·조회하고,
    ;    note(7.4.0부터 호출부는 있음/없음만 - 완료 툴팁 '· 종류 못 바꿈')에 이유를 남김 (예전 검토 때는 '조회하지 않음'이었음)
    ;    · 다만 클릭이 안 되거나(다른 창이 앞) 중지됐거나 창·탭이 바뀐 경우는 예전처럼 조회하지 않고 이유를 돌려줌 (입력할 곳이 확실하지 않음)
    ;    · 목록을 건드렸으면(콤보 칸·화살표·Enter) 화면을 다시 읽어 입력칸·조회 단추를 새로 받은 뒤 조회 (목록이 열린 채면 입력칸을 누를 때 닫힘)
    ;    · 다시 읽은 값이 이미 want면(값이 늦게 반영됨) 바뀐 것으로 봄 (검토 지적 2026-10-22 - '못 바꿈'으로 잘못 안내하지 않도록)
    ;  - 로그에는 콤보 값을 고정 낱말('실사용자연락처'·'계약자연락처')일 때만 남김 (그 밖의 값은 글자 수만)
    ;  - 7.3.0: 맞출 값(want)을 인자로 (실사용자 다시 조회는 '실사용자연락처' - 위·아래 화살표 고르기는 CsmsKeyPick 그대로)
    kindWhy := "", touched := false
    KindText(v) => (v == "") ? "(빈 값)" : (v == "실사용자연락처" || v == "계약자연락처") ? "'" v "'" : "(다른 값 " StrLen(v) "자)"
    Loop 1 {   ; 바꾸지 못하는 경우(kindWhy)는 break로 빠져나와 그대로 조회
        ; (7.0.1부터 전화번호 칸은 연락처 종류 칸이 붙은 것만 고르므로 pair.combo는 늘 있음 - '콤보 못 찾음' 갈래는 뺌, 7.0.3 점검 rA-2)
        if (pair.comboVal == want)
            break
        Log("F1   CSMS 연락처 종류 " KindText(pair.comboVal) " -> 키보드로 '" want "' 고름")   ; v7: 콤보 후보 수(comboN)는 뺌 (결정 c35)
        s2 := 0
        ; 값이 바뀌었는지 (입력칸·조회 단추도 새로 읽음 - 목록이 닫히며 다시 그려졌을 수 있음)
        Changed() => (IsCsmsTab() && (s2 := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input && s2.comboVal == want) ? s2 : 0
        ; 키보드로 고르기 (7.0.3: 유일한 길)
        if !IsCsmsTab()                                                ; 그 사이 탭이 바뀜 -> 다른 탭 콤보를 누르지 않고 멈춤 (검토 지적 2026-10-22 - 6.1.0과 같게)
            return "CSMS 화면이 아님 (창 제목에 CSMS 없음)"
        touched := true
        r := CsmsKeyPick(targetHwnd, want, pair.combo, pair.comboVal, IsCsmsTab)   ; 넷째 = 처음 읽은 콤보 값 (커서 확인용)
        if (SubStr(r, 1, 1) == "!")                                    ; 클릭 실패·중지·창 바뀜 -> 조회하지 않음
            return SubStr(r, 2)
        if (r != "") {
            kindWhy := r
            break
        }
        if !WaitUntil(Changed, WaitMs(1500), 100) {
            if (!IsMacroRunning)
                return "중지됨"
            kindWhy := "키보드로 골랐는데도 연락처 종류가 '" want "'로 바뀐 것을 확인하지 못함"
            break
        }
        pair := s2, touched := false   ; 방금 새로 읽은 화면이라 아래에서 다시 읽지 않음
        Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (키보드)")
    }
    if (kindWhy != "") {
        ; [그래도 조회] 목록을 건드렸으면 화면을 다시 읽어 입력칸·조회 단추를 새로 받음 (2번 탭(CSMS)이 아니면 입력하지 않음)
        if (touched) {
            s3 := 0
            if !WaitUntil(() => (IsCsmsTab() && (s3 := FlowScan.ScanCsmsPhoneSearch(targetHwnd)).input) ? s3 : 0, WaitMs(1500), 100)
                return IsMacroRunning ? (IsCsmsTab() ? "연락처 종류를 못 바꾼 뒤 전화번호 입력칸·조회 단추를 다시 찾지 못함" : "CSMS 화면이 아님 (창 제목에 CSMS 없음)") : "중지됨"
            pair := s3
        }
        if (pair.combo && pair.comboVal == want) {                     ; 값이 늦게 반영됨 -> 바뀐 것으로 봄
            Log("F1   CSMS 연락처 종류를 '" want "'로 바꿈 (늦게 확인 - 앞 단계: " kindWhy ")")
            kindWhy := ""
        } else if (again) {                                            ; 7.3.0 다시 조회: 못 바꾸면 조회하지 않음 (같은 종류로 다시 조회해도 소용없음)
            Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 다시 조회하지 않음 (지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "): " kindWhy)
            return "연락처 종류를 '" want "'로 바꾸지 못함 (" kindWhy ")"
        } else {
            Log("F1   CSMS 연락처 종류를 '" want "'로 못 바꿈 -> 지금 종류 " (pair.combo ? KindText(pair.comboVal) : "(칸 못 찾음)") "로 조회: " kindWhy)
            note := "연락처 종류를 '" want "'로 바꾸지 못해 지금 선택된 종류"
                . ((pair.combo && pair.comboVal != "") ? "('" pair.comboVal "')" : "") "로 조회했습니다 (" kindWhy ")"
        }
    }
    kindVal := pair.combo ? pair.comboVal : ""
    ; [조회 전 화면] 7.3.0: '조회'를 누르기 바로 앞에서 결과 표를 읽어 둠 (아래 두 곳 - CsmsWaitResult가 조회 전과 비교, 점검 csms-5로 입력 뒤로 옮김)
    ; [다시 조회 - 입력칸 번호 그대로] 7.3.0: 숫자가 인입번호와 같으면 칸을 누르거나 입력하지 않고 바로 '조회'
    if (again) {
        inVal := ""
        try inVal := UIAHelper.GetValue(pair.input.ref)
        if (RegExReplace(inVal, "\D") == phoneNum) {
            Log("F1   CSMS 입력칸 번호가 인입번호와 같음 -> 다시 입력하지 않고 '조회'")
            ps := 0
            pre := CsmsPreRead(targetHwnd, phoneNum, kindVal, &ps)   ; 조회 전 화면 (서명은 메모리만)
            preSig := ps
            if !SafeClick(pair.button, 50)
                return "중지됨"
            return ""
        }
        Log("F1   CSMS 입력칸 번호가 인입번호와 다름 (" StrLen(RegExReplace(inVal, "\D")) "자리) -> 다시 입력")
    }
    if !SafeClick(pair.input, 50)
        return "중지됨"
    ; [커서 확인] D1 (v7 2026-10-23 - design_base 4.4 (1) + design_review B4): 커서가 '입력하세요.' 칸으로 확인될 때만 ^a·번호 입력
    ;  - 예전: 커서를 읽지 못하면 그대로 입력 -> 이제 판정 불가(-1)·다른 요소(0) 모두 키를 보내지 않고 돌려줌 (최대 1초 x 대기배율)
    ;  - 기대값은 이름만 (v6가 이름만 보던 칸 - wantCt 0) / 멈춤이 아니라 csmsErr 문구 -> F1이 '완료(CSMS 조회 못 함)' + 오류 파일 (design_f1 3-9·5장)
    ;  - 이유 문구는 판정 불가(-1)와 다른 요소(0)를 나눔 (업무 PC 실측 M6 - '판정 불가'가 잦으면 원인을 고침) / fi는 라벨 이름이거나 '(이름 n자)'
    fi := ""
    if ((fr := WaitFocus("입력하세요.", 0, &fi)) != 1) {
        if (!IsMacroRunning)
            return "중지됨"
        Log("F1   CSMS 입력칸 커서 확인 안 됨 - " fi)
        return (fr == -1) ? "입력칸 커서를 읽지 못해(판정 불가) 입력하지 않음" : "입력칸에 커서가 들어가지 않아 입력하지 않음"
    }
    fn := "", fv := ""
    Send("^a")
    Sleep(50)
    SendText(phoneNum)
    ; [입력 확인] 커서가 있는 칸의 값이 인입번호와 같을 때만 '조회' (하이픈 등 서식은 무시하고 숫자만 비교)
    if !WaitUntil(() => (UIAHelper.GetFocused(&fn, &fv, true) && RegExReplace(fv, "\D") == phoneNum), WaitMs(1000), 50, 2)
        return IsMacroRunning ? "입력된 번호를 확인하지 못해 '조회'는 누르지 않음" : "중지됨"
    ps := 0
    pre := CsmsPreRead(targetHwnd, phoneNum, kindVal, &ps)   ; 조회 전 화면 (서명은 메모리만)
    preSig := ps
    if !SafeClick(pair.button, 50)
        return "중지됨"
    return ""
}

; [조회 전 결과 읽기] 7.3.0 점검 fix-3 - CsmsKindAndSearch가 '조회'를 누르기 바로 앞에서 부름
;  - 읽기가 실패하면(화면 읽기 실패) 0.5초 x 대기배율 동안 0.1초마다 다시 읽음 (평소는 첫 읽기로 끝 - 단계 기록 줄 없음)
;  - 끝내 실패하면 로그 한 줄 -> CsmsWaitResult가 조회 전과 비교 없이 받는 예비 규칙 (앞 고객 이름·주소가 들 수 있어 기록을 남김)
;  - 반환: 마지막 읽기 결과 (중지면 0) / preSig: 그 서명 (메모리만 - 로그·Keep에 넣지 않음)
CsmsPreRead(targetHwnd, phoneNum, kindVal, &preSig := 0) {
    global IsMacroRunning
    preSig := 0
    got := 0, gotSig := 0
    PreTry() {
        trySig := 0
        got := FlowScan.ScanCsmsResult(targetHwnd, phoneNum, CsmsKindMode(kindVal), &trySig)
        gotSig := trySig
        return got.ok
    }
    if (!WaitUntil(PreTry, WaitMs(500), 100, 1, false) && IsMacroRunning)
        Log("F1   CSMS 조회 전 결과 표를 읽지 못함 -> 조회 뒤 결과를 조회 전과 비교하지 않음")
    preSig := gotSig
    return got
}

; ==========================================================
; [CSMS 연락처 종류를 키보드로 고르기] 6.1.1 (2026-10-22) - CsmsKindAndSearch [연락처 종류]에서 값이 want('계약자연락처'·'실사용자연락처')가 아닐 때
;  (0.6.0 전반 점검 C12: 7.3.0부터 CsmsSearchPhone의 첫 조회·실사용자 다시 조회가 CsmsKindAndSearch를 거쳐 부름)
;  - 7.0.3 (업무 PC 로그 2026-10-26, 사용자 요청): 유일한 길 (▼ 열기 단추 + 항목 누름 길을 뺌 - 목록은 닫히는데 값이 그대로였음)
;  - 배경: 업무 PC 6.1.0 로그 - 열기 단추·'계약자연락처' 항목 Invoke는 성공으로 돌아왔는데 2초 동안 값이 '실사용자연락처' 그대로
;  - 사람이 키보드로 고르는 것과 같은 길 (MUI 콤보가 정식으로 받는 키):
;    콤보 칸에 커서 -> (목록이 닫혀 있으면 아래 화살표로 열기) -> 위·아래 화살표로 want 항목을 강조 -> 강조된 것을 확인한 뒤 Enter
;    (강조 = 항목 클래스 'Mui-focused' - FlowScan.ScanCsmsListOption의 hi·hiY / 목록 항목은 화면 위에서 아래 순서)
;  - 키를 보내기 직전마다 확인: 상담 크롬 창이 앞 + 2번 탭(CSMS) + 커서가 그 콤보(50003, 값 = curVal)이거나
;    그 목록 항목(50007, 이름 '계약자연락처'·'실사용자연락처' - 목록이 열리면 크롬은 강조된 항목을 커서 위치로 알려 줌)
;  - Enter는 want가 강조된 것을 본 뒤에만 (목록이 닫힌 채 Enter면 검색 폼이 실행될 수 있음) / 화살표는 목록 열기 ↓ 1번 + 강조 이동 최대 4번 (항목 2개)
;  - 값이 바뀌었는지는 호출부가 확인 (Enter 뒤 화면을 다시 읽음)
;  - isCsms: 2번 탭(CSMS)인지 보는 함수 (CsmsSearchPhone의 IsCsmsTab - CsmsKindAndSearch가 넘겨받아 전함)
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
    Scan() => FlowScan.ScanCsmsListOption(targetHwnd, want, combo)

    ; 시작 전 확인: 상담 크롬 창이 앞 + CSMS 탭 (아니면 다른 탭 콤보를 누르지 않고 멈춤 - 검토 지적 2026-10-22)
    if (!WinActive("ahk_id " targetHwnd) || !isCsms())
        return "!연락처 종류를 고르는 중 다른 창·탭이 앞으로 나옴"
    ; 커서가 이미 그 콤보·목록 항목이면 다시 누르지 않음 (열린 목록이 다시 누름에 닫힐 수 있음 - 검토 지적 2026-10-22)
    if !FocusOk() {
        if !SafeClick(combo, 50)
            return "!중지됨"
        if !WaitUntil(FocusOk, WaitMs(1000), 50, 2)
            return IsMacroRunning ? "연락처 종류 칸에 커서가 들어가지 않아 키보드로 고르지 않음" : "!중지됨"
    }
    lo := Scan()
    if (!lo.any) {                                                     ; 목록이 닫혀 있음 -> 아래 화살표로 열기
        if ((why := KeyCheck()) != "")
            return why
        Send("{Down}")
        lo := WaitUntil(() => (o := Scan()).any ? o : 0, WaitMs(1500), 50)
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
        lo := WaitUntil(() => ((o := Scan()).hi || o.hiY != prevY) ? o : 0, WaitMs(600), 50)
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

; (7.8.0 사용자 2026-11-02 'HUD에 표기되니 메모장에는 입력할 필요가 없어 - 메모장 로직을 다 빼줘': 업무.txt 쓰기 함수 5개를 뺌
;  - WriteToNotepad(맨 위 첫 줄)·CsmsNoteLines(둘째·셋째 줄 글)·WriteNotepadSecondLine(첫 줄 밑에 둘째·셋째 줄)·NoteNormLines·NoteSecondPasted(붙인 뒤 확인)
;  - 라이브러리의 메모장 도구(NotePasted·NoteEditCtl·NoteBodyIds)는 라이브러리 0.1.0에서 지움 (0.6.0 전반 점검 D3) / 원문은 git v7.7.2의 이 자리)

; ##########################################################
; ## [파트 7] F2 흐름: 세일즈포스 상담 입력(1부/2부) 및 상담 결과 추천
; ##########################################################

; ==========================================================
; [F2 지금 단계·멈춤] v7 결정 c103 (2026-10-23 - 진행 단계 목록·다음 행동 줄 빼기, design_f2 3.2 + design_review B1·B22-4)
;  - 남기는 것은 두 가지뿐: 지금 단계 이름(MacroStep - SetStep) / [저장]을 이미 눌렀다는 표시(BgStopNote)
;    -> 멈춤 안내·STOP 줄·오류 파일·백그라운드 클릭 실패 안내의 '단계'와 '이미 끝난 일'에 쓰임
;    -> 어디까지 했는지는 오류 파일(그 작업의 로그 줄 + 멈춘 순간 요소 정보)이 대신 보여 줌
;  - F2의 모든 멈춤은 F2Stop 한 길: 기록(STOP 줄·오류 파일) -> 클립보드 복원·1부 결과 비움(F2StopCleanup) -> EndMacro -> 안내
;  - (v6의 진행 기록 객체·완료 목록·'📍 완료 | 멈춤' 줄·'👉 다음 행동' 줄·'F2 다시' 줄·이어서 하기 판정은 뺌 - c103·c104)
; ==========================================================
F2Step(name) => SetStep(name)   ; STEP 줄이 오류 파일 '이번 작업 로그'에 남음 (design_review B22-4)

; [F2 멈춤] reason: 로그·오류 파일·실행 결과용 고정 문구 (고객 이름·전화번호·계약번호·입력값·셀 원문 금지 - 목록 값('Y' 콤보 값)만 예외, design_review B23-2)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 화면 안내는 멈춤 도우미 툴팁 한 줄 '⚠️ [F2] 멈춤 (로그 확인)' -> 안내 문구(tip)·시간(ms) 인자를 뺌
;  - todo (7.4.0 점검 tips-1 - 사용자 2026-10-27): 사용자가 직접 할 일 -> 로그 'TODO [F2] …' 한 줄 + 오류 파일 '할 일:' (고정 낱말·설정 값만, 고객 정보 금지)
;    · 비우면: 2부이고 [저장]을 아직 안 눌렀으면(BgStopNote 빔) '증상 선택과 [저장]은 직접' / 그 밖은 줄 없음
;  - cts: 오류 파일 요소 정보를 좁힐 요소 종류 배열 (0 = 요소 스캔 안 함 - 상담 창을 건드리기 전 멈춤)
;  - focus: 오류 파일에 지금 커서 요소(종류·라벨 이름)도 남김 (D1 커서 확인 실패)
;  - 이미 멈춘 뒤(Esc 비상 중지·전역 오류로 IsMacroRunning 거짓)면 아무것도 하지 않음
;  - 0.2.0 점검 csms-2·f1doc-1: Shift+F2로 시작한 1부(작업 이름 'F2 상담입력 1부 (Shift+F2)')면 할 일의 키 이름 'F2'를 'Shift+F2'로
;    (할 일대로 보통 F2를 누르면 하이라이트 계약 하나만 들어감 - 1부 할 일 문구 20여 곳을 한 곳에서 / 2부 할 일은 그대로 - 2부는 이어서 하는 키가 없음)
F2Stop(reason, todo := "", cts := 0, focus := false) {
    global IsMacroRunning, MacroName, BgStopNote
    if (!IsMacroRunning)
        return
    if (todo == "" && InStr(MacroName, "2부") && BgStopNote == "")
        todo := "증상 선택과 [저장]은 직접"
    if (todo != "" && InStr(MacroName, "(Shift+F2)"))
        todo := RegExReplace(todo, "(?<![\w+])F2(?!\w)", RegExMatch(todo, "CSMS[^\r\n]*?(?<![\w+])F2(?!\w)") ? "Shift+F2" : "CSMS 화면에서 Shift+F2")   ; (이미 'Shift+F2'인 글은 그대로 - 앞 글자 '+')
        ; 0.2.0 재점검 csmsfix-1: 1부 멈춤 대부분은 ^1 뒤(세일즈포스 탭이 앞)라 그대로 Shift+F2를 누르면 'CSMS 탭이 앞이 아님'으로 거절됨
        ;  -> 'CSMS 화면에서 Shift+F2' (0.9.0 점검 docs-7: 따로 띄운 CSMS 창에도 - 예전 'CSMS 탭에서') (할 일에서 'CSMS'가 F2보다 앞에 있으면 - 'CSMS 계약 목록의 … 뒤 F2' - 붙이지 않음, 겹치지 않게)
        ;  - 0.2.1 점검 gap-3: 'CSMS'가 F2 뒤에만 있으면(제품매핑 멈춤 '…넣은 뒤 F2 - 제품군은 CSMS 계약 목록에서 확인' - 키를 누를 곳이 아니라 확인할 곳) 붙임
        ;    (메모장에서 설정을 고친 뒤 그대로 누르면 'CSMS 탭이 앞이 아님'으로 거절되던 것)
        ;  - 한계: 실사용판(로그 없음) 멈춤 툴팁 둘째 줄은 할 일을 40자에서 자름 - 긴 할 일은 끝이 '…'로 잘릴 수 있음 (첫 줄 머리 '[Shift+F2]'로 키는 보임)
    StopMacro(reason, { todo: todo, cleanup: F2StopCleanup, els: { hwnd: GetTargetChromeHwnd(), cts: (cts ? cts : 0), focus: focus } })
}
; 멈출 때 F2 몫 정리: 이번 F2가 백업한 클립보드 되돌리기 + 1부 결과(증상 선택 대기) 비우기 (EndMacro 전에 - CLAUDE.md 순서)
F2StopCleanup() {
    global Step3Context
    RestoreStep3Clipboard()
    Step3Context := {}
}
; [작업 정리 뒤 추천 메뉴] w141 (신호 대기로) - RecModalBlocks·2부 저장 확인 뒤 추천 창이 표시만 해 두면, 1부·2부 finally 맨 끝에서 바로 띄움
;  (EndMacro 뒤라 ShowRecommendMenuIfIdle가 '작업 중'으로 그냥 돌아가지 않음 - 예전 0.8초 타이머 대신)
F2AfterRun() {
    global F2RecMenuPending
    if (F2RecMenuPending) {
        F2RecMenuPending := false
        SetTimer(ShowRecommendMenuIfIdle, -1)
    }
}
; 마지막 목록 스캔이 열 섞임·스크롤로 목록을 비웠으면 이유 끝에 붙일 말 (로그·오류 파일용 - 화면 안내 줄은 결정 c116으로 뺌)
TreeCause() => (FlowScan.treeMixed ? " (목록 열 섞임)" : FlowScan.treeScrolled ? " (목록 스크롤됨)" : "")
; [증상 행 선택 판정 -> [저장] 전 멈춤 이유] 결정 d2·d3 (2026-10-23: 0·-1·-2 모두 [저장] 전에 멈춤) / "" = 저장해도 됨
F2SympStopWhy(st) {
    return (st == 1) ? "" : (st == 0) ? "증상 행 선택 안 됨 (다시 눌러도)" : (st == -1) ? "증상 행 선택 상태 못 읽음"
        : (st == -2) ? "증상 행 이름이 바뀜" : "증상 행 선택 확인 실패 (" st ")"
}
; [저장 반영 신호] 결정 d5 - 실측 ⑪ '저장 뒤 약 1~1.5초에 서랍 검색 목록이 비워짐': 스캔 성공 + 열 섞임·스크롤 아님 + 0행
;  (스캔 실패·열 섞임으로 비운 목록을 '비워짐'으로 보지 않음 / 연속 2번은 호출부가 셈 - design_review B10)
F2ListCleared(rows) => (FlowScan.lastScanOk && !FlowScan.treeMixed && !FlowScan.treeScrolled && rows.Length == 0)
; [D4 판정] [제품매핑]에 없는 제품군인지 (0.6.0: 빈 값도 참 - 예전 기본 검색어를 뺌) - 화면·전역 상태를 바꾸지 않음 (흉내 시험용)
;  - GetProductInfo가 매핑된 이름은 unmapped 속성 없이 돌려주므로 HasOwnProp로 봄 (design_review B12 초안의 '.unmapped' 바로 읽기는 매핑된 이름에서 속성 오류)
F2ProductUnmapped(rawName) {
    info := GetProductInfo(rawName)
    return (info.HasOwnProp("unmapped") && info.unmapped) ? true : false
}

; [같은 계약 AI 추천 생략 판정] 개선사항 12번 ② 대안 (2026-10-22 사용자 요청: 추천대로) - v7 결정 c105 두기
;  - 이번 F2에서 확정한 계약번호(contractNo) == 마지막으로 'AI 추천'을 누른 계약번호(aiContract)
;    + 그 클릭 뒤 추천 창이 실제로 떠 추천 메뉴까지 띄웠음(recTick = RecShownTick > aiTick = AiClickTick) 이면 true
;  - 하나라도 애매하면(번호 없음·다른 계약·누른 기록 없음·추천 창이 아직 안 뜸) false -> 지금처럼 'AI 추천'을 누름
;    (7.0.3 제품군만 F2는 계약번호가 빈 값 -> 빈 계약번호끼리는 '같은 계약'으로 보지 않음, 늘 'AI 추천'을 누름)
;  - 화면·전역 상태를 바꾸지 않음 -> 화면 없는 시험으로 참/거짓 확인
AiReclickSkipOk(contractNo, aiContract, aiTick, recTick) {
    return (contractNo != "" && aiContract != "" && contractNo == aiContract && aiTick > 0 && recTick > aiTick) ? true : false
}
;  (0.2.0 Shift+F2: 계약번호가 '번호 번호 …'(띄어쓰기)여도 같은 글끼리만 같은 계약 - 넣은 번호 묶음이 하나라도 다르면 'AI 추천'을 누름, 시험 t6)

; [CSMS 화면이 앞인지] 0.2.0 (사용자 2026-11-04 'CSMS면 화면 읽기') - 앞 창 제목에 'CSMS'가 있음 (F1과 같은 판정)
;  - 0.9.0 (사용자 2026-11-10 '추천대로' - 화면 읽기는 앞에 있는 CSMS 창이면 어느 것이든): 앞 창이 크롬(SfBrowser)이고 소프트폰이 아니며(등록한 소프트폰 창·제목 'Softphone' 아님) 제목에 'CSMS'
;    · 상담 창의 CSMS 탭(지금과 같음)·따로 띄운 CSMS 창(등록했든 안 했든)·여분 CSMS 창 모두 됨 / 메모장 등 크롬이 아닌 창은 안 됨
;    · 읽기만 하므로 등록은 하지 않음 (F2·Shift+F2 계약 목록 읽기·Shift+F1 CSMS 결과 읽기가 씀)
;    · 예전(0.8.0까지): 앞 창이 상담 창(GetTargetChromeHwnd)일 때만 - 따로 띄운 CSMS 창은 'CSMS 탭이 앞이 아님'
;  - 반환: 그 창 번호 (아니면 0) / 제목은 비교만 하고 로그에 남기지 않음 (고객 이름이 들 수 있음)
F2CsmsFrontHwnd() {
    global SoftphoneChromeHwnd
    h := WinActive("ahk_group SfBrowser")
    if (!h || (SoftphoneChromeHwnd && h == SoftphoneChromeHwnd))
        return 0
    t := ""
    try t := WinGetTitle("ahk_id " h)
    return (InStr(t, "CSMS") && !InStr(t, "Softphone")) ? h : 0
}

; ==========================================================
; [F2 CSMS 화면 읽기 판정] 0.2.0 (사용자 2026-11-04) - CSMS 탭이 앞일 때 F2·Shift+F2 1부의 계약번호·제품군을 어디서 얻을지 (화면·전역 상태를 바꾸지 않음 - 흉내 시험 t6)
;  - pk: FlowScan.ScanCsmsContracts 결과 (CsmsContractPick + ok) / multi: Shift+F2
;  - F2 순서 (사용자 2026-11-04 - 고친 사양 두 번 반영):
;    1) '고객 계약 목록' 안에 하이라이트 -> 화면 읽기 (확인창 없음 - 1차 셀처럼 직접 읽은 값)
;       · 하이라이트 칸이 '제품군' 열 -> 제품군만 (7.0.3과 같음 - 제품군 = 그 칸 글자, 구독여부·계약번호 건너뜀)
;       · 그 밖의 열(계약번호·모델명·주소 등 그 계약의 어느 칸이든) -> 그 계약의 계약번호·제품군
;       · 하이라이트는 찾았는데 그 계약을 못 읽음(하이라이트 여러 개·계약번호 칸 없음·꼴 아님·제품군 빈 값) -> 멈춤 (복사로 넘어가지 않음)
;       · 하이라이트 계약이 해지·만기(취소선)여도 그대로 넣음 (사용자가 직접 고른 계약 - 로그 한 줄만, delHi)
;    2) 아니면 화면 전체 하이라이트 칸이 정확히 1개이고 그 칸 글(앞뒤 빈칸 뺀 한 줄)이 [제품매핑]에 있는 제품군(F2ProductUnmapped 거짓) -> 제품군만
;       (CSMS 다른 화면에서 제품 이름 칸을 하이라이트하고 F2 - 사용자 2026-11-04, 그 화면 칸 클래스는 업무 PC 실측 / 오른쪽 칸 이동·복사 없음)
;    3) 그 밖(계약 목록 없음·하이라이트 없음·여러 개·제품군 아님·계약번호 같은 다른 값·읽기 실패) -> 지금 복사 길 그대로
;  - Shift+F2: 1)만 - 계약 목록 하이라이트가 없으면(읽기 실패 포함) 시작 전 거절 / 하이라이트 열과 상관없이(제품군 열이어도) 계약번호를 넣음
;    · 하이라이트 계약부터 아래로(y 순) 보이는 계약번호를 띄어쓰기 하나로 이음(CurrentContractNo - 구독계약번호 칸에는 첫 번호만, 0.2.1) - 같은 번호는 한 번만, 꼴 아닌 칸은 뺌(badOut)
;    · 해지·만기(취소선) 계약은 뺌 (사용자 2026-11-04 '빼고 넣기', delOut) - 0.2.1 (사용자 2026-11-06): 하이라이트 계약 자신이 해지·만기면 그 계약부터 아래 해지·만기도 모두 넣음(delIn)
;      / 다 빠지면 멈춤 (0.2.1부터는 하이라이트 계약이 늘 들어가 닿지 않음 - 대비로 둠)
;      제품군은 하이라이트 계약의 '제품군' 칸 (= 구독계약번호 칸에 넣는 첫 번호의 계약)
;    · 보이는 계약 수(shownN - 꼴 맞는 번호, 같은 번호 하나로, 해지·만기 포함)가 '(총 N건)'보다 많으면 읽기가 잘못된 것(다른 표 칸이 섞임 등)으로 보고 멈춤
;      (사용자 2026-11-04 '총 건보다 적거나 같을 거야, 많을 일이 없어') / 적으면 가려진 계약 있음(hidden) - 알림만 하고 진행
;      (총 건수는 해지·만기 계약도 센 수 - 사용자 확인 2026-11-04 / N을 못 읽으면(-1) 두 비교 모두 건너뜀)
;  - 위험 (0.2.0 점검 csms-1 - 사용자 2026-11-04 '막지 않음'): 조회 뒤 사용자가 클릭하지 않았는데 하이라이트가 남아 있으면(RealGrid가 저절로 붙이거나 앞 고객 위치가 남는 경우 - 실측 전)
;    F2·Shift+F2가 그 계약을 확인창 없이 넣을 수 있음 (선입력으로 F1 뒤 바로 돈 F2 포함 - 0.1.0까지는 '#106 계약번호 못 찾음'으로 멈췄음)
;  - 반환 { way, why, todo, no, prod, n(넣을 계약 수), delOut, badOut, hidden, shown, total, delHi, col(하이라이트 열), src(로그용 갈래 설명) }
;    · way: "screen"(계약번호·제품군) / "prodOnly"(제품군만) / "copy"(지금 복사 길) / "refuse"(Shift+F2 시작 전 거절 - why) / "stop"(F2Stop - why·todo)
;    · why·src는 고정 낱말·개수만 (계약번호·제품군·칸 글 없음)
; ==========================================================
F2CsmsPlan(pk, multi) {
    out := { way: "", why: "", todo: "", no: "", prod: "", n: 0, delOut: 0, delIn: 0, badOut: 0, hidden: false
           , shown: pk.shownN, total: pk.total, delHi: false, col: pk.hiCol, src: "" }
    keyName := multi ? "Shift+F2" : "F2"
    if (!pk.ok) {
        out.way := multi ? "refuse" : "copy", out.why := "CSMS 화면 읽기 실패", out.src := "CSMS 화면 읽기 실패"
        return out
    }
    if (pk.hiIn == 0) {
        if (multi) {
            out.way := "refuse", out.why := pk.list ? "CSMS 계약 목록에 하이라이트 없음" : "CSMS 계약 목록 못 찾음"
            return out
        }
        if (pk.hiN == 1 && pk.hiText != "" && !RegExMatch(pk.hiText, "[\r\n]") && !F2ProductUnmapped(pk.hiText)) {
            out.way := "prodOnly", out.prod := pk.hiText, out.src := "CSMS 계약 목록 밖 하이라이트 칸 1개가 제품군"
            return out
        }
        out.way := "copy"
        out.src := (pk.list ? "CSMS 계약 목록 하이라이트 없음" : "CSMS 계약 목록 없음") " (하이라이트 칸 " pk.hiN "개"
            . ((pk.hiN == 1) ? " - 제품매핑 제품군 아님" : "") ")"
        return out
    }
    out.way := "stop", out.todo := "CSMS 계약 목록에서 계약을 클릭한 뒤 " keyName
    if (pk.hiIn > 1) {
        out.why := "CSMS 계약 목록 하이라이트 칸이 여러 개 (" pk.hiIn "개)"
        return out
    }
    if (!pk.hiIdx) {
        out.why := "CSMS 계약 목록 하이라이트 줄의 계약번호 칸 못 찾음"
        return out
    }
    con := pk.cons[pk.hiIdx]
    out.delHi := con.del
    if (!multi && pk.hiCol == "제품군") {
        if (pk.hiColText == "" || RegExMatch(pk.hiColText, "[\r\n]")) {
            out.why := "CSMS 계약 목록 하이라이트 제품군 칸 빈 값"
            return out
        }
        out.way := "prodOnly", out.prod := pk.hiColText, out.todo := "", out.src := "CSMS 계약 목록 하이라이트가 제품군 열"
        return out
    }
    if (!con.valid) {
        out.why := "CSMS 계약 목록 하이라이트 계약의 계약번호 꼴 아님"
        return out
    }
    if (con.prod == "") {
        out.why := "CSMS 계약 목록 하이라이트 계약의 제품군 칸 빈 값"
        return out
    }
    out.prod := con.prod
    if (!multi) {
        out.way := "screen", out.no := con.no, out.n := 1, out.todo := ""
        return out
    }
    if (pk.total >= 0 && pk.shownN > pk.total) {   ; (0.2.0 점검 f1doc-3: 실사용판 멈춤 툴팁은 이유를 40자에서 자름 - 숫자가 그 안에 보이게 짧게)
        out.why := "계약 목록 읽기 이상 - 화면 계약 " pk.shownN " > 총 " pk.total "건"
        out.todo := "CSMS 계약 목록을 확인한 뒤 Shift+F2"   ; (보통 F2 안내는 넣지 않음 - F2Stop이 Shift+F2 작업의 할 일 'F2'를 Shift+F2로 바꿈)
        return out
    }
    ; 0.2.1 (사용자 2026-11-06 '빗금 안 친 것에서 누르면 빗금 친 부분 빼고, 빗금 친 곳에서 누르면 빗금 친 것 포함해서 처리'):
    ;  하이라이트 계약이 해지·만기면 그 계약부터 아래로 해지·만기도 모두 넣음(delIn) / 아니면 지금처럼 해지·만기 뺌(delOut)
    ;  -> 넣을 계약 첫 번째(구독계약번호 칸에 넣는 번호)는 늘 하이라이트 계약 = 제품군을 읽은 계약 (점검 f2flow-3 어긋남 없음)
    inclDel := con.del ? true : false
    seen := Map(), nos := ""
    Loop pk.cons.Length - pk.hiIdx + 1 {
        rec := pk.cons[pk.hiIdx + A_Index - 1]
        if (!rec.valid) {
            out.badOut++
            continue
        }
        if seen.Has(rec.no)
            continue
        seen[rec.no] := true
        if (rec.del) {
            if (!inclDel) {
                out.delOut++
                continue
            }
            out.delIn++
        }
        nos .= ((nos != "") ? " " : "") rec.no, out.n++
    }
    if (!out.n) {
        out.why := "넣을 계약 없음 - 모두 해지·만기", out.todo := "해지·만기 아닌 계약을 클릭한 뒤 Shift+F2"
        return out
    }
    out.way := "screen", out.no := nos, out.todo := ""
    out.hidden := (pk.total >= 0 && pk.total > pk.shownN)
    return out
}

; [같은 제품(중)을 다시 눌렀는지 - 제품(소) 목록 그대로 인정] 0.2.1 (사용자 선택 2026-11-06 '그 목록에서 고름 (추천)') - 화면 없이 시험 (t6)
;  - 업무 PC 멈춤 2026-11-06 09:50:10 (HK 0.2.0, 보통 F2 - CSMS 화면 읽기는 됨): 제품(소) 선택 4초 시간 초과 -> '제품(소) 목록이 누르기 전과 같음'
;    그 전 줄 'UIA  2열 목록 그대로 + 선택 풀림 -> 새 목록으로 인정' / 멈춘 순간 3열 '양문형' 등 선택 0, 2열 '냉장고' 선택 1·'김치냉장고' 0
;    -> F2 전 서랍에서 제품(중) '냉장고'가 이미 선택돼 있었고 제품(소)에는 냉장고 목록이 선택 없이 떠 있었음
;       냉장고를 다시 누르니 제품(소)가 같은 내용으로 다시 그려져 '목록 바뀜'도 '선택 풀림'(누르기 전 선택 0)도 없어 #116 멈춤
;  - 참 = 아래가 모두 맞음 -> WaitDrawerTreeItem(sameOk)이 그대로인 제품(소) 목록을 인정 (그 밖은 지금처럼 #116 멈춤 - 인정 시점은 그 함수 sameOk 설명):
;    · 검색 전 제품(중) 목록(midBefore - 모든 행 선택 상태)에서 선택된 행이 정확히 1개이고 그 이름 == 이번에 누른 제품(중) 행 이름(midName)
;    · 0.2.1 점검 f2flow-1: 그 행의 번호 == 이번에 누른 번호(midIdx - [제품매핑] 위치) + 검색 전 목록이 이번 검색어(keyword)의 결과
;      (행 이름의 절반 이상이 검색어를 품음 - FlowScan.KeywordHit과 같은 규칙)
;      -> 재시작 직후 서랍에 남은 옛 '냉장고' 목록을 '에어컨' 검색으로 받아 같은 번호 행을 누른 길·같은 이름 다른 번호 행은 인정하지 않음
;      (09:50 실측 - 같은 '냉장고' 검색·같은 행 - 은 통과)
;    · 제품(중) 누르기 확인 midSt == 1 / 누르기 전 제품(소) 선택 0개(subSelCnt) / 누르기 전 제품(소) 목록을 제대로 읽음(열 섞임·스크롤 아님)·행 수 >= 고를 번호
F2SubSameOk(midBefore, midName, midIdx, keyword, midSt, subSelCnt, subLen, subIdx, subBeforeOk) {
    if (midSt != 1 || subSelCnt != 0 || !subBeforeOk || subLen < Max(1, subIdx) || !IsObject(midBefore) || midBefore.Length == 0)
        return false
    selN := 0, selName := "", selIdx := 0, kwHit := 0
    for i, it in midBefore {
        if (it.HasOwnProp("selected") && it.selected == 1)
            selN++, selName := it.name, selIdx := i
        if (keyword != "" && InStr(it.name, keyword))
            kwHit++
    }
    if (keyword == "" || kwHit * 2 < midBefore.Length)       ; 검색 전 목록이 이번 검색어의 결과라는 근거 없음
        return false
    return (selN == 1 && selName == midName && selIdx == Max(1, midIdx)) ? true : false
}

; (0.2.1 사용자 2026-11-06: 구독계약번호 칸에는 첫 번호 하나만 넣어 0.2.0의 여러 번호 입력 확인 F2ContractTypedOk를 뺌 - 입력 확인은 예전처럼 숫자 비교, F2 1부 '계약번호 입력' 자리)

; ==========================================================
; [F2 1부] 계약번호·제품군 -> 상담 화면 구독여부 'Y'·구독계약번호 -> 검색 도구 제품(중)·(소) -> 증상 선택 팝업
;  - 읽는 곳: CSMS 계약 목록에서 선택한 칸(계약번호 - Ctrl+C 복사)·오른쪽 칸(제품군 - 오른쪽 키 뒤 복사) / 칸에 없으면 F2 전 클립보드(확인창)
;    (0.6.0 사용자 요청 2026-11-07: 클립보드는 제품군도 함께 있을 때만 진행 - 예 '문의내용 : 12345678 / 정수기' / 번호만이면 '제품군 못 읽음'으로 멈춤)
;    (0.2.0 '엑셀' 말 고침 - 사용자 2026-11-04 '엑셀은 쓰지 않음': v4 원본 설명에서 이어 온 잘못된 이름이고 F2는 처음부터 CSMS 표 칸을 복사해 왔음)
;    (7.8.0 사용자 2026-11-02: 3차 업무.txt 현재 고객 블록 찾기를 뺌 - F1이 업무.txt에 쓰지 않음)
;    · 0.2.0 (사용자 2026-11-04 'CSMS면 화면 읽기'): CSMS 탭이 앞이면 복사 대신 먼저 계약 목록을 화면 읽기로 (F2CsmsPlan - 하이라이트 계약의 계약번호·제품군)
;      / 계약 목록에 하이라이트가 없으면 지금 복사 길 그대로 (다른 CSMS 화면에서 제품 이름 칸 하나만 하이라이트면 그 칸을 제품군만으로)
;  - mode "multi" = Shift+F2 (0.2.0): CSMS 탭이 앞일 때만 - 하이라이트 계약부터 아래로 보이는 계약번호(해지·만기 뺌 - 0.2.1: 하이라이트가 해지·만기면 해지·만기도 넣음, 첫 번호는 늘 하이라이트 계약)를 '번호 번호 …'로 기억하고(물결 메뉴·이력셋 {계약번호}) 구독계약번호 칸에는 첫 번호만(0.2.1)
;    (CSMS 탭이 아니거나 계약 목록 하이라이트가 없으면 작업 시작 전 거절 - 툴팁 + 로그 한 줄, 오류 파일 없음) / 그 뒤는 F2와 같음
;  - 넣는 곳: 상담 화면 구독여부(콤보 'Y')·구독계약번호 칸, 검색 도구 서랍 제품검색 Search 칸·제품(중)·(소) 행
;  - [제품군만] 7.0.3 (사용자 2026-10-26): 선택 칸 값이 계약번호(8자리)가 아니고 [제품매핑]에 있는 제품군이면 계약번호 없이 진행
;    -> 오른쪽 칸 복사·확인창·구독여부 'Y'·계약번호 입력을 건너뛰고 '검색 도구 열기'부터 (상담 창 열기·상담 화면 확인은 그대로)
;  - 대기: 화면 준비는 조건 대기 (한도 x 대기배율 - WaitMs) / 멈추면 F2Stop 한 길 (기록·오류 파일·클립보드 복원·안내)
;  - v7 (2026-10-23, design_f2 4장): v6의 두 try(사전 단계 try/catch + 화면 단계 try/finally)를 try/finally 하나로 합침
;    (사전 단계 catch가 하던 EndMacro·확인창 표시 풀기·클립보드 복원은 전역 오류 처리(HandleGlobalError - finally보다 먼저 불림) + finally가 대신함)
;    / 이어서 하기(#104)·이전 값(#106)·Scroll Lock 사전 점검(#107)·'Y' 다시 누르기(#112)·검색 재실행(#113)·진단 로그(#116·#118) 뺌
; ==========================================================
ProcessStep3_Salesforce(mode := "") {
    global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak, Step3ClipBakAll
    global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
    global LastProdSearch, PendingRelease, IsWaitingCall, ProductMap, F2RecMenuPending

    multi := (mode == "multi")              ; 0.2.0 Shift+F2 (하이라이트 계약부터 아래로 보이는 계약번호 모두)
    keyName := multi ? "Shift+F2" : "F2"    ; 툴팁·할 일의 키 이름 (작업 이름·로그 머리는 F2 그대로)
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return
    ; [CSMS 탭이 앞인지] 0.2.0 - 앞 창이 상담 크롬 창이고 제목에 CSMS (F1과 같은 판정) / Shift+F2는 CSMS 탭이 앞일 때만
    ;  - 0.9.0 (사용자 2026-11-10): 앞 창이 CSMS 크롬 창이면 어느 것이든 (상담 창 CSMS 탭·따로 띄운 CSMS 창 - F2CsmsFrontHwnd) / 거절 로그도 'CSMS 화면(탭·창)이 앞이 아님'
    ;  - 아니면 작업 시작 전 거절: 툴팁 + 로그 한 줄, 오류 파일 없음 (제품매핑 0개 거절과 같은 급 - 사용자 2026-11-04) / 아무것도 바꾸지 않음
    csmsHwnd := F2CsmsFrontHwnd()
    ;  - 0.2.0 점검 gap-1: 시작 전 거절 갈래 모두 남은 선입력 키 취소 (작업 시작·끝(KeyQueueOnEnd)을 거치지 않아, 그사이 담긴 키가 거절 뒤 F1~F4로 따로 돌던 것
    ;    - 툴팁 없음(거절 툴팁을 덮지 않게), 로그 'KEY  선입력 취소 - Shift+F2 시작 전 거절 (버린 키: …)')
    if (multi && !csmsHwnd) {
        Log("F2   Shift+F2 - CSMS 화면(탭·창)이 앞이 아님 -> 시작 전 거절")
        KeyQueueCancel("Shift+F2 시작 전 거절", false)
        KeyQ.dupBlock := false   ; 0.2.1 점검 gap-4: 거절은 작업 끝(KeyQueueOnEnd)을 거치지 않음 - '같은 키 두 번 뒤 미리 누른 키 안 받음'을 풂 (키 누름 없이 시작되는 다음 작업 - 콜대기 자동 기록 등 - 에서 미리 누른 키를 버리지 않게)
        Tip("⚠️ [Shift+F2] CSMS 계약 목록에서 계약을 클릭한 뒤 Shift+F2", 3000, , false)
        return
    }
    ; 7.7.0 점검 hk2 (사용자 2026-10-28 'F2 누르자마자 툴팁'): 아래 추천 창 확인(크롬 창 전체 읽기, 업무 PC 약 1.25초) 동안 화면에 아무 표시가 없어
    ;  F2를 한 번 더 누르기 쉬움 -> 선입력이 그 둘째 F2를 '증상 2번'으로 담아 서랍 [저장]까지 감 -> 누르자마자 진행 툴팁 (아래에서 한 번 더 띄움)
    Tip("🚀 [" keyName "] 상담 입력 중...", 0)
    Sleep(-1)   ; 툴팁을 바로 그리게 메시지를 한 번 처리 (바로 뒤 긴 화면 읽기 동안에는 그려지지 않을 수 있음 - 2차 확인 짐작)

    ; [상담 결과 추천 창이 이미 떠 있으면 추천 메뉴로] '상담 결과 추천' 대화상자(50032)만 읽음 (FlowScan.ScanRecommendApply(h, false) - F3 시작·RecDialogGone과 같은 기준)
    ;  - 0.6.0 사용자 선택 C1 (2026-11-07 '추천대로'): 예전 IsRecommendModalOpen(편집칸·라디오 그룹·대화상자 세 종류 + '처리내용' 칸까지 맞춰 봄 - 크롬 창 전체 읽기, 업무 PC 약 1.25초)에서 바꿈
    ;    · 대화상자가 보이면 '처리내용' 칸이 아직 안 그려졌어도 메뉴를 띄움 (고르면 ProcessRecommendSelect가 처리내용 칸을 최대 2초 x 대기배율 기다림)
    ;    · 읽기 실패·대화상자 없음은 '아님' (예전 판정 불가 -1과 같음 - 뒤 단계의 클릭 전 가림 확인(RecModalBlocks)이 다시 봄)
    ;    · 결정 읽기 기억(FlowScan.kept)은 읽은 뒤 되돌림 (작업 시작 전 읽기 - 예전 IsRecommendModalOpen처럼 기억을 바꾸지 않음 / 읽는 사이 끼어든 작업이 있으면 두지 않음)
    ;  - 0.6.0 사용자 선택 C5: 등록 창이 없으면 앞 크롬 창(WinActive SfBrowser) 대신 GetTargetChromeHwnd (제목이 콜센터·Salesforce인 크롬 - 소프트폰·AI상담비서 창은 뺌) / 0이면 건너뜀
    ;  - 0.2.0 (개발 결정): CSMS 탭이 앞이면 건너뜀 - 크롬은 앞 탭만 읽혀 1번 탭(세일즈포스)의 추천 창은 이때 보이지 않음(늘 '아님')
    ;    (0.9.0: 따로 띄운 CSMS 창이 앞이어도 지금처럼 건너뜀 - 개발 결정: CSMS에서 계약을 고르고 누른 F2라 지금 동작 유지, 가려진 상담 창은 읽어도 비기 쉬움 / 뒤 클릭 전 가림 확인이 다시 봄)
    if (!csmsHwnd) {
        chkHwnd := GetTargetChromeHwnd()
        recOpen := false
        if (chkHwnd) {
            k0 := FlowScan.kept, st0 := MacroStartTick   ;@실사용 빼기
            recOpen := FlowScan.ScanRecommendApply(chkHwnd, false).open
            if (MacroStartTick == st0)   ;@실사용 빼기
                FlowScan.kept := k0   ;@실사용 빼기
        }
        if (recOpen) {
            TipBg.run := "", TipBg.runTick := 0   ; 0.6.0 T1: 미리 띄운 진행 안내를 버림 (F2 작업이 시작되지 않음 - 추천 작업이 이어받지 않게)
            HideTip()   ; (위 진행 툴팁 - 상담 입력으로 가지 않음 / 콜대기 중이면 콜대기 안내가 다시 보임)
            ShowRecommendMenu()
            return
        }
    }
    ; [CSMS 계약 목록 읽기] 0.2.0 (사용자 2026-11-04 'F1 CSMS 조회처럼 똑같은 방식으로 읽어 달라') - CSMS 탭이 앞이면 작업 시작 전에 한 번 읽어 갈래를 정함
    ;  - 읽기: FlowScan.ScanCsmsContracts (표 칸·글 한 번 - 키·클릭 없음) / 갈래: F2CsmsPlan (화면 읽기·제품군만·복사·멈춤·거절)
    ;  - 시작 전에 읽는 까닭: Shift+F2는 계약 목록 하이라이트가 없으면 작업 시작 전 거절 (사용자 2026-11-04) - 읽는 동안 누른 F키는 KeyQ.starting으로 줄에 담김
    ;    (F2 갈래의 멈춤·로그는 작업 시작 뒤에 - 아래 1차 자리)
    csmsPlan := 0
    if (csmsHwnd) {
        csmsPlan := F2CsmsPlan(FlowScan.ScanCsmsContracts(csmsHwnd), multi)
        if (csmsPlan.way == "refuse") {   ; (계약 목록 못 찾음·하이라이트 없음·화면 읽기 실패)
            Log("F2   Shift+F2 - " csmsPlan.why " -> 시작 전 거절")
            KeyQueueCancel("Shift+F2 시작 전 거절", false)   ; 0.2.0 점검 gap-1 (읽는 동안 KeyQ.starting으로 담긴 키 - 위 CSMS 탭 거절 주석)
            KeyQ.dupBlock := false   ; 0.2.1 점검 gap-4 (위 CSMS 탭 거절 주석 - 읽는 동안 튄 F2가 켠 것을 풂)
            Tip("⚠️ [Shift+F2] CSMS 계약 목록에서 계약을 클릭한 뒤 Shift+F2", 3000, , false)
            return
        }
    }
    ; 7.1.1 (사용자 2026-10-26): 새 F2를 시작하면 앞 상담의 '상담 결과 추천 창' 기다리기를 끔 (F1·F3은 원래 끔 - 이 F2의 2부가 끝나면 새로 켬)
    StopRecommendWatcher()
    ; (v7 결정 c107·c18: 시작 직후 배율 점검·Scroll Lock 사전 점검 2곳·1부 중간 제품매핑 0개 재판정을 뺌 - 뒤 단계가 같은 경우를 멈춰 줌)

    ; [제품매핑 0개 - 시작 전 거절] 개선사항 9번 ② - 매핑이 비었는지는 이번 계약번호·제품군과 상관없으므로 셀 복사보다 먼저
    ;  - 작업 시작 전이라 오류 파일 없이 안내만 (design_review 1.2 X7 - 시작 전 거절은 '멈춤'이 아님)
    ;  - 0.6.0: 설정 파일이 없는 때는 없어짐 (기본값이 늘 있음 - 제품매핑이 0개면 설정 창에서 모두 지운 때)
    ;  - 0.6.0 전반 점검 A1: F2 안에서 제품매핑을 다시 읽던 4곳을 뺌 (설정 창 [저장] 때 바로 다시 읽음 - 여기서는 늘 '안 바뀜'이었음)
    if (ProductMap.Count == 0) {
        Log("F2   제품매핑 0개 -> 시작 전 거절")
        Tip("⚠️ [" keyName "] 제품매핑 없음 - 물결(~) [F9] 설정 창", 4000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27) / 0.6.0 설정 창
        return
    }

    ; 7.1.3 (사용자 요청 2026-10-26 - 툴팁 간소화): 진행 툴팁은 1부·2부 시작에 1개씩만 (단계마다 바꾸던 14개를 뺌)
    ;  -> 바꾸는 툴팁: 제품군만 진행 알림·증상 선택·경고·멈춤·완료 (사용자가 알아야 하거나 할 일이 있을 때만)
    Tip("🚀 [" keyName "] 상담 입력 중...", 0)
    PopupManager.Close()
    if (Step3Context.HasOwnProp("chromeHwnd"))   ; 증상 선택 대기 중이던 이전 1부의 클립보드 원본부터 되돌림
        RestoreStep3Clipboard()
    Step3Context := {}

    ; 0.2.0 점검 csms-2: Shift+F2는 작업 이름 끝에 '(Shift+F2)' - 멈춤 할 일·툴팁의 키 이름(F2Stop·MacroShortName)·로그 RUN 줄로 구별
    ;  (앞부분 'F2 상담입력 1부'는 같음 - 선입력 판정은 1부 결과 글로만 봄, 2부 이름은 그대로)
    BeginMacro(multi ? "F2 상담입력 1부 (Shift+F2)" : "F2 상담입력 1부")
    ; 0.2.0 점검 csms-3: 시작 전 CSMS 계약 목록 읽기(0차 판정에 쓴 바로 그 읽기)를 오류 파일 결정 읽기에 '이번 작업' 읽기로 (작업 전 읽기 표시가 붙지 않게)
    IsObject(csmsPlan) && FlowScan.KeptToRun("ScanCsmsContracts", "CSMS계약")   ;@실사용 빼기
    F2RecMenuPending := false
    F2Step("계약번호·제품군 읽기")
    try {
        ; 0.6.0 사용자 선택 D5 (2026-11-07 '추천대로'): 클립보드를 읽지 못하면(다른 프로그램이 클립보드를 잡고 있으면 AutoHotkey가 오류를 던짐)
        ;  AutoHotkey 오류 창 대신 멈춤 안내 (F3 클립보드 넣기 try와 같은 방식) / 아직 클립보드를 건드리기 전이라 백업 두 값을 비워 멈춤 정리가 아무것도 되돌리지 않게
        clipRead := false
        try {
            Step3ClipBak := A_Clipboard      ; 작업 전 순수 텍스트 백업 (대용량 메모리/클립보드 지연 방지)
            ; 바이너리 백업: 텍스트가 없는 클립보드(이미지 등) + 탐색기에서 복사한 파일(CF_HDROP = 15)
            ;  (파일 복사는 텍스트로 되돌리면 F2 뒤 파일 붙여넣기가 안 되던 문제 방지 / 일반 텍스트는 텍스트만 - 큰 바이너리 백업으로 느려지지 않도록)
            Step3ClipBakAll := (Step3ClipBak == "" || DllCall("IsClipboardFormatAvailable", "UInt", 15)) ? ClipboardAll() : ""
            clipRead := true
        }
        if (!clipRead) {
            Step3ClipBak := "", Step3ClipBakAll := ""
            F2Stop("작업 전 클립보드를 읽지 못함", "잠시 뒤 다시 F2")
            return
        }
        ReleaseModifiers(50)             ; 물리적 보조키 간섭 해제 대기

        ; =============================================================
        ; [계약번호 & 제품군 다중 추출]
        ; 0차 (0.2.0): CSMS 탭이 앞이면 시작 전에 읽은 계약 목록 갈래 (F2CsmsPlan) - 화면 읽기·제품군만이면 복사하지 않음 / 'copy'면 아래 1차부터 그대로
        ; 1차: 선택한 칸(CSMS 계약 목록 등 표 칸) 직접 복사 / 2차: 직전 클립보드(양식/단일번호 - 0.6.0: 제품군이 함께 있어야 진행, 번호만이면 '제품군 못 읽음' 멈춤)
        ;  (7.8.0: 3차 업무.txt의 '현재 고객 블록'(현재 인입번호 줄 ~ 다음 고객 줄 직전)을 뺌 - 사용자 2026-11-02, F1이 업무.txt에 쓰지 않음)
        ; 방어: 모든 단계 IsValidContractNo() 공통 검증 (더미/전화번호/형식 불일치 차단) / 2차(간접 추출)는 사용자 확인 후 진행
        ; [#106] 어디서도 못 찾으면 기억해 둔 계약번호('이전 값')를 쓰지 않고 멈춤 (v7 결정 c106 - 직전 고객 번호가 새 화면에 이어지지 않도록)
        ; =============================================================
        extractedNo := "", extractedProduct := "", needConfirm := false, sourceLabel := "", productOnly := false
        noRx := "(?<!\d)(\d{8})(?!\d)"   ; 앞뒤가 숫자가 아닌 8자리 숫자열 (7.0.3: 계약번호는 꼭 8자리 - 예전 7~10자리)
        viaScreen := false, cellProd := ""   ; 0.2.0: CSMS 화면 읽기로 정함 (복사 안 함) / 제품군만일 때의 제품군

        ; [0차: CSMS 계약 목록 화면 읽기] 0.2.0 (사용자 2026-11-04) - 갈래·이유는 F2CsmsPlan 머리 주석
        ;  - 로그는 고정 낱말·개수만 (계약번호·제품군·칸 글 금지) / 멈춤은 F2Stop (할 일 'CSMS 계약 목록에서 계약을 클릭한 뒤 F2' 류)
        if (IsObject(csmsPlan) && csmsPlan.way != "copy") {
            cp := csmsPlan
            viaScreen := true
            if (cp.way == "stop") {
                F2Stop(cp.why, cp.todo)
                return
            }
            if (cp.way == "prodOnly") {
                productOnly := true, cellProd := cp.prod
                Log("F2   " cp.src " -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)")
            } else {
                extractedNo := cp.no
                totTxt := (cp.total >= 0) ? "총 " cp.total "건" : "총 건수 못 읽음"
                if (multi)
                    Log("F2   Shift+F2 계약 목록 화면 읽기 - 하이라이트 열 " cp.col " · 넣을 계약 " cp.n "개"
                        . (cp.delOut ? " · 해지·만기 " cp.delOut "개 뺌" : "") (cp.delIn ? " · 해지·만기 " cp.delIn "개 포함(하이라이트가 해지·만기)" : "") (cp.badOut ? " · 계약번호 꼴 아님 " cp.badOut "개 뺌" : "")
                        . " · 보이는 계약 " cp.shown "개 · " totTxt)
                else
                    Log("F2   CSMS 계약 목록 화면 읽기 - 하이라이트 열 " cp.col " · 보이는 계약 " cp.shown "개 · " totTxt)
                if (!multi && cp.delHi)   ; F2(하나)는 해지·만기 계약도 그대로 넣음 (사용자가 직접 고른 계약 - 사용자 2026-11-04)
                    Log("F2   하이라이트 계약 해지·만기 표시 - 그대로 넣음")
                if (cp.hidden)            ; Shift+F2: '(총 N건)'이 화면에 보이는 계약 수보다 많음 -> 알리고 진행 (멈추지 않음 - 개수만)
                    Log("F2   가려진 계약 있음 (목록 " cp.total "건 중 화면 " cp.shown "건)")
                if (multi && cp.n > 1)    ; 0.2.1 (사용자 2026-11-06): 구독계약번호 칸에는 첫 번호만 - 번호 모두는 이력셋 {계약번호}·물결 메뉴 '계약번호' (고정 낱말 - 번호 글자 없음)
                    Log("F2   Shift+F2 - 구독계약번호 칸에는 첫 번호만 (번호 모두는 이력셋 {계약번호}·물결 메뉴 계약번호)")
                ; 0.6.0 UI/UX 툴팁 정리 (사용자 2026-11-07): 넣을 계약 수 + 가려진 계약 경고(목록 확인 - 할 일)만 / 첫 번호만·해지·만기 개수·'n건 중 m건'은 위 로그 줄에
                if (multi)
                    Tip("🚀 [Shift+F2] 계약 " cp.n "개 입력 중" (cp.hidden ? " (가려진 계약 있음 - 목록 확인)" : ""), 0)
            }
        } else {
            if IsObject(csmsPlan)   ; CSMS 탭이 앞인데 계약 목록 하이라이트가 없음 등 -> 지금 복사 길 (사용자 2026-11-04 - 다른 CSMS 화면에서 F2)
                Log("F2   " csmsPlan.src " -> 복사로")
            ; [1차 시도: 현재 선택 칸 복사]
            v := CopySelection(0.4)
            if (v != "" && RegExMatch(v, noRx, &mCell) && IsValidContractNo(mCell[1]))
                extractedNo := mCell[1]
            ; [제품군만] 7.0.3 (사용자 2026-10-26): 칸 값이 계약번호가 아니고, 앞뒤 빈칸·줄바꿈을 뺀 한 줄 값이 [제품매핑]에 있는 제품군이면
            ;  계약번호 없이 그 제품군만으로 진행 (D4와 같은 판정 F2ProductUnmapped / 매핑에 없는 글자면 아래 2차·#106 그대로)
            cellProd := Trim(v, " `t`r`n")
            if (extractedNo == "" && cellProd != "" && !RegExMatch(cellProd, "[\r\n]") && !F2ProductUnmapped(cellProd))
                productOnly := true
        }

        if (productOnly) {
            ; 오른쪽 칸 이동·복사·계약번호 확인창 없음 / 이전 계약번호는 비움 (빈 계약번호는 2부 #105에서 '같은 계약'으로 보지 않음)
            ;  - 로그·오류 파일에 제품군 원문을 넣지 않음 (D4와 같은 규칙)
            CurrentContractNo := "", CurrentProductGroup := cellProd
            if (!viaScreen)   ; (0.2.0 화면 읽기 길은 위 0차에서 갈래 이름으로 남김)
                Log("F2   선택 셀이 제품군 -> 계약번호 없이 제품군만 (구독여부·계약번호 건너뜀)")
            ; 화면에도 알림 (계약번호 칸 대신 제품군 칸을 잘못 고른 경우 알아챌 수 있게 - 고친 부분 점검 X2)
            ;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 (제품군 원문·구독여부 안내 줄은 뺌)
            Tip("🚀 [F2] 제품군만 진행 (계약번호 없음)", 0)
        } else if (viaScreen) {
            ; [0.2.0 화면 읽기 - 계약번호·제품군] 확인창 없이 바로 확정 (1차 칸처럼 직접 읽은 값) / 제품군 칸이 숫자·날짜 모양이면 입력 전에 멈춤 (아래 1차와 같은 점검)
            if ProductCellLooksWrong(cp.prod) {
                F2Stop("제품군 칸 숫자·날짜 모양", "CSMS 계약 목록의 제품군 칸 확인 뒤 " keyName)
                return
            }
            CurrentContractNo := cp.no, CurrentProductGroup := cp.prod   ; (Shift+F2는 '번호 번호 …' - 물결 메뉴·이력셋 {계약번호}도 이 값 그대로, 사용자 선택 / 0.2.1: 구독계약번호 칸에는 첫 번호만 - 계약번호 입력 자리)
        } else if (extractedNo != "") {
            ; 계약번호·제품군 기억값은 제품군까지 읽은 뒤에 한 번에 바꿈 (그 사이 비상 중지되면 '새 계약번호 + 빈 제품군'이 저장되던 문제 방지)
            ;  - 같은 계약번호면 이전에 읽은 제품군을 이어 씀 / 다른 계약번호면 이전 계약의 제품군은 쓰지 않음 (오른쪽 셀 복사 실패 시 이전 제품 오검색 방지)
            newProduct := (extractedNo == CurrentContractNo) ? CurrentProductGroup : ""
            PendingRelease := () => SendEvent("{Right up}")   ; 누른 채 비상 중지되면 EmergencyStopMacro가 대신 뗌
            SendEvent("{Right down}")
            Sleep(40)
            SendEvent("{Right up}")
            PendingRelease := ""
            Sleep(40)
            ; [c108 두기 - 실측 뒤 정함 M2] 셀 이동은 복사 값으로 확인: 값이 나올 때까지 '시간+횟수'(최대 1.5초, 3회 이상)로 다시 복사
            ;  - 아직 계약번호 셀이 복사되면(이동 미반영) 또는 복사 응답이 없으면 120ms 쉬고 다시 복사 (오른쪽 이동은 다시 보내지 않음 -> 두 칸 이동 없음)
            ;  - 첫 복사는 0.4초, 다시 복사할 때는 1초까지 (보안(DLP)·클립보드 관리 프로그램·큰 통합문서로 복사가 늦는 PC)
            ; 최적화 GAP-5 (2026-10-24): 손수 만든 반복을 조건 대기(WaitUntil) 위로 -> 단계 통과 기록(WAIT 줄)이 남아 c108 판정 자료가 날마다 쌓임
            ;  - 한도 1.5초(대기배율 안 곱함)·최소 3회·첫 복사 0.4초·다시 복사 1초·첫 회만 '다시 복사' 줄은 예전과 같음
            ;  - 쉼은 WaitUntil 규칙(120ms 이상, 복사가 길면 그 1/3·최대 200ms)이라 복사가 0.36초보다 오래 걸린 회차 뒤에만 120ms보다 조금 길어짐
            p := "", copyN := 0
            CellCopied() {
                copyN += 1
                p := CopySelection((copyN == 1) ? 0.4 : 1.0)
                if (p != "" && p != v)
                    return true
                if (copyN == 1)
                    Log("F2   제품군 셀 " ((p == "") ? "복사 응답 없음/빈 값" : "이동 미반영") " -> 다시 복사")   ; M2 실측용으로 남김
                return false
            }
            WaitUntil(CellCopied, 1500, 120, 3)
            if (p != "" && p != v)
                newProduct := Trim(p, " `t`r`n")
            if (newProduct == "") {   ; (0.6.0 사용자 요청 2026-11-07에 if 모양만 나눔 - CopySelection이 이미 앞뒤 빈칸·줄바꿈을 지워 돌려주므로 동작 같음)
                ; [제품군 미확인 -> 멈춤] 계약번호는 읽었는데 오른쪽 셀(제품군)을 못 읽으면 기본 제품으로 조용히 검색·저장하지 않음
                ;  (계약번호·제품군 기억값은 아직 바꾸지 않았으므로 F2 전 상태 그대로 / 같은 계약을 다시 F2 하면 이전 제품군으로 진행)
                ; c107: Scroll Lock 안내 한 줄은 남김 - 7.4.0 툴팁 간소화(사용자 2026-10-27)로 화면 안내 대신 로그 한 줄 (멈춤 이유 글은 그대로)
                if GetKeyState("ScrollLock", "T")
                    Log("F2   Scroll Lock이 켜져 있음 - 오른쪽 셀로 이동하지 않았을 수 있음")
                F2Stop("제품군 셀 읽기 실패 (" ((p == v) ? "셀 이동 미반영" : "빈 값/복사 응답 없음") ")", "제품군 셀 값 확인 뒤 계약번호 셀을 선택하고 F2")
                return
            }
            ; [#63·#127 두기 - 제품군 칸이 숫자·날짜 모양이면 입력 전에 멈춤] 개선사항 6번 ① (ProductCellLooksWrong)
            ;  - 이번에 셀에서 읽은 값만 점검 (기억해 둔 제품군을 이어 쓰는 경우는 그대로)
            ;  - 로그·안내에 셀 값(원문)을 남기지 않음 / 계약번호·제품군 기억값은 아직 바꾸기 전
            if (p != "" && p != v) {
                if ProductCellLooksWrong(newProduct) {
                    F2Stop("제품군 칸 숫자·날짜 모양", "계약번호 셀을 선택했는지 확인 뒤 F2")
                    return
                }
            }
            CurrentContractNo := extractedNo, CurrentProductGroup := newProduct   ; 계약번호·제품군을 함께 확정
        } else {
            labeledBothRx := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{8})\s*/\s*([^\r\n/]+)"   ; 7.0.3: 8자리만 (예전 7~10자리)
            labeledRx     := "(?:문의내용|계약번호|계약)\s*[:：]?\s*(\d{8})(?!\d)"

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

            ; (7.8.0 사용자 2026-11-02: [3차 시도: 업무.txt 현재 고객 블록 탐색]을 뺌 - F1이 업무.txt에 쓰지 않으므로 2차에서 못 찾으면 바로 아래 #106 멈춤)

            ; [#106] 어디서도 못 찾으면 기억해 둔 계약번호('이전 값')를 쓰지 않고 멈춤 (직전 고객 번호가 새 화면에 이어지지 않도록)
            if (extractedNo == "") {
                F2Stop("계약번호 못 찾음 (셀·클립보드)", "CSMS 계약 목록에서 계약을 클릭한 뒤 F2")   ; (0.2.0: 할 일 말 고침 - F2 머리 주석 / 7.7.x까지 '(셀·클립보드·업무.txt)' / 0.6.0 사용자 요청 점검 R1: '(또는 계약번호 복사)'를 뺌 - 번호만 복사하면 '제품군 못 읽음'으로 다시 멈춤)
                return
            }
            ; [제품군 못 읽음 -> 멈춤] 0.6.0 사용자 요청 (2026-11-07 개발 PC 설정 창 확인 '기본 검색어 항목 삭제. 못 읽으면 오류 표시')
            ;  - 클립보드에서 계약번호만 찾았고(제품군 없음), 같은 계약번호로 기억해 둔 제품군도 없으면 확인창을 띄우기 전·상담 창을 건드리기 전에 멈춤
            ;    (예전: 확인창 '(미확인 - 기본 '정수기'로 검색)' 또는 같은 번호면 확인창 없이 [옵션] 기본검색어로 서랍 검색)
            ;  - 계약번호·제품군 기억값은 바꾸지 않음 (F2 전 상태 그대로) / 로그·오류 파일에는 고정 낱말만 (번호·제품군 원문 없음)
            sameNo := (extractedNo == CurrentContractNo)
            if (extractedProduct == "" && !(sameNo && CurrentProductGroup != "")) {
                F2Stop("제품군 못 읽음 (" (sameNo ? "같은 계약번호 - 기억한 제품군 없음" : "클립보드에 계약번호만") ")", "CSMS 계약 목록에서 계약을 클릭한 뒤 F2")
                return
            }
            ; 이미 현재 세션에서 사용 중인 계약번호와 같으면 재확인 생략 (같은 고객 F2 재실행 시 불필요한 팝업 방지)
            if (sameNo) {
                if (extractedProduct != "" && CurrentProductGroup == "")
                    CurrentProductGroup := extractedProduct
            } else
                needConfirm := true
        }

        ; [간접 추출 확인] 클립보드에서 찾은 번호는 실제 입력 전 사용자 확인 (시간제한 없음)
        if (needConfirm) {
            ; 확인창 표시 중에도 IsMacroRunning은 유지 (F2 재진입 / 콜 감시 타이머 끼어들기 차단)
            ; Esc는 IsConfirming 플래그로 비상 중지 대신 확인창 취소로만 동작
            msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
                 . "계약번호 : " extractedNo
                 . "`n제품군   : " extractedProduct   ; (0.6.0 사용자 요청 2026-11-07: 제품군을 못 읽었으면 위에서 멈춤 - 예전 '(미확인 - 기본 정수기로 검색)' 줄은 뺌)
                 . (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
            KeyQueueCancel("계약번호 확인창")   ; 7.7.0 선입력 (사용자 2026-10-27): 평소 흐름에 없는 창 -> 남은 키 취소 (확인창이 떠 있는 동안 누른 키는 담지 않음)
            IsConfirming := true
            ; (0.6.0 사용자 선택 H1-3: 확인창 동안 통화 연결만 기억하던 타이머 ConfirmCallScanTick을 뺌 - 끝난 뒤 아직 통화중이면 콜대기 감시가 기록)
            answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")   ; 0x40000 = 항상 위 (다른 창 뒤로 숨어 단축키가 막힌 채 방치되는 것 방지)
            IsConfirming := false
            if (answer != "OK") {
                ; 사용자가 고른 취소 - 오류가 아니라 기록·오류 파일 없이 (실행 결과만 '중단 - …', design_f2 12장 R11)
                RestoreStep3Clipboard()
                EndMacro("중단 - 계약번호 확인창에서 취소")
                Tip("❌ [F2] 취소", 1500)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
                return
            }
            ; 새 계약번호 확정 -> 제품군도 이번에 찾은 값으로 교체 (이전 계약의 제품군 잔여값으로 오검색 방지)
            CurrentContractNo   := extractedNo
            CurrentProductGroup := extractedProduct
        }

        ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: '최종 방어'(계약번호 형식 다시 확인·멈춤)를 뺌
        ;  - 여기 오는 계약번호는 모두 위에서 IsValidContractNo를 지난 값(셀·확인창·같은 번호)이거나 제품군만의 빈 값)
        ; [이번 계약번호·제품군 저장 + HUD] v6처럼 확정한 바로 뒤, D4 판정보다 앞 (2차 점검 G3 2026-10-24)
        ;  - D4로 멈춰도 HUD·상태 파일(HK_config.ini)에 이번 값이 남음 (메모리 값과 어긋나 F12·비상 중지 뒤 앞 고객 값이 되살아나지 않게)
        SaveSessionState()
        UpdateHud()
        ; [D4] 제품매핑에 없는 제품군이면 상담 창을 건드리기 전에 멈춤 (2026-10-23 결정 d4 - 예전: 이름 그대로 검색 + 1번째 항목)
        ;  - 빈 제품군은 여기 오지 않음 (0.6.0 사용자 요청 2026-11-07: 위 '제품군 못 읽음' 멈춤 - 예전에는 [옵션] 기본검색어로 진행 / 혹시 오면 GetProductInfo가 unmapped라 이 D4로 멈춤)
        ;  - 화면에는 제품군 원문 20자까지 (어느 줄을 넣을지 알 수 있게) / 로그·오류 파일에는 원문을 넣지 않음
        if F2ProductUnmapped(CurrentProductGroup) {
            ; (점검 C4 2026-10-24의 '설정 파일 없음' 갈래는 0.6.0에서 뺌 - 기본값이 늘 있음)
            ;  - 7.4.0 점검 fix-1 (2026-10-27): 할 일(TODO 로그·오류 파일)은 고정 문구만 - 제품군 원문은 선택한 표 칸·클립보드 글이라 고객 정보가 섞일 수 있음
            ;    (원문은 CSMS 계약 목록 제품군 칸에서 확인 - 0.2.0 말 고침 / 0.0.1 (사용자 2026-11-02)부터 HUD에 제품군이 안 보여 예전 할 일 끝 '제품군은 HUD에서 확인'을 바꿈)
            ;  - 0.6.0 UI/UX T9 (사용자 선택 2026-11-07): 할 일을 40자 안으로 (실사용판·로그 끄기 툴팁 둘째 줄이 40자에서 잘려 '[저장] 뒤 F2'가 안 보였음)
            ;    · Shift+F2면 F2Stop이 'F2'를 'CSMS 화면에서 Shift+F2'로 바꿔 40자(0.9.0 - 예전 'CSMS 탭에서' 39자) (시험 t6) / 예전 끝 '제품군은 CSMS 계약 목록에서 확인'은 뺌 (제품군은 그 화면에 보임)
            F2Stop("제품매핑에 없는 제품군", "물결 [F9] 제품매핑에 넣고 저장 뒤 F2")
            return
        }

        ; [상담 창] 활성화 -> ^1 (1번 탭)
        ;  - [^1 뒤 탭 전환 대기] 검토 지적 #10 (2026-10-22): ^1 전에 창 제목을 받아 두고 바뀌는 즉시 진행 (최대 60ms - 예전 고정 대기와 같음)
        ;    (크롬이 ^1을 처리하기 전에 첫 스캔이 이전 탭(CSMS 등) 화면을 읽지 않도록 / 제목은 비교만 하고 로그에 남기지 않음 - 고객 이름)
        ;  - v7 결정 c118: 걸린 시간 로그 줄은 뺌
        F2Step("상담 창 열기")
        chromeHwnd := GetTargetChromeHwnd()
        if !ActivateWin(chromeHwnd) {
            ; 0.9.0 점검 reg-6 + 사용자 선택 (2026-11-10): 상담 창을 못 정한 까닭이 여럿·CSMS 화면인 창이면 그 이유·할 일 (키 없이 - Shift+F2 바꿈에도 40자 안)
            f := chromeHwnd ? 0 : WinRoleFail("main")
            if (f)
                F2Stop(f.reason, f.todo)
            else
                F2Stop("상담 크롬 창 없음 (활성화 실패)", "Alt+Q로 상담 창 등록 뒤 F2")
            return
        }
        Sleep(50)   ; 활성화 뒤 ^1 키 입력이 들어갈 준비 (개선사항 4번 A 검증 의견: 조건 대기와 겹치는 대기가 아님)
        tabTitle0 := ""
        try tabTitle0 := WinGetTitle("ahk_id " chromeHwnd)
        Send("^1")
        WaitUntil(() => WinTitleChanged(chromeHwnd, tabTitle0), 60, 10, 1)

        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [1단계] '구독여부 편집' 연필 (또는 이미 열린 '구독계약번호' 칸) - 같은 스캔에서 서랍 상태·추천 창도 읽음 (1번 탭 전환 확인을 겸함)
        ;  - 위쪽 한계: 상단 고정 머리글(업무 PC 실측 창 기준 y 129~179) 아래만 - 2부 aiRgn과 같은 기준
        ;    (머리글 밑으로 스크롤된 칸을 누르면 머리글(전역 검색 등)이 눌림 / 업무 PC 기본 위치 cy 545~757)
        ;  - v7 결정 c38: 전체 읽기 보조 경로·^1 다시 보내기를 뺌 (3초 안에 못 찾으면 멈춤 - 단추 이름이 바뀌었으면 오류 파일로 고침)
        ;  - 7.0.3 제품군만: 연필은 누르지 않지만 '맞은 화면(1번 탭 상담 화면)인지' 확인으로 그대로 찾음 (같은 화면이라 이 조건으로 따로 멈추지 않음)
        ; ---------------------------------------------------------
        F2Step("상담 화면 확인")
        sfY1 := rect[2] + 190   ; v7: 배율 곱셈 뺌 - 업무 PC 배율 1.0 상수 (결정 c18, design_review B13)
        sfY2 := rect[4] - 100
        entry := 0, pencilScrolls := 0
        ; [#129 두기 - 스크롤된 화면 대응] (2026-10-22 사용자 요청 - 페이지를 내린 채 F2를 눌러도 구독여부를 찾도록)
        ;  - '구독여부 편집' 단추(또는 이미 열린 '구독계약번호' 칸)가 기준 범위 밖(위로 스크롤됨·머리글 밑·화면 밖)이면
        ;    그 단추를 담은 스크롤 영역을 맨 위로 되돌림(UIAHelper.ScrollToTopFor - 클릭·키 입력 없음, 최대 2번) -> 다음 확인에서 기준 범위 그대로 찾음
        PencilMatch(ct, name, rc) => (ct == 50000 && name == "구독여부 편집") ? 1 : (ct == 50004 && name == "구독계약번호" && rc.w > 50) ? 2 : 0
        PencilScan() {
            entry := FlowScan.ScanF2Entry(chromeHwnd, sfY1, sfY2)
            if (!entry.pencil && entry.pencilHidden && pencilScrolls < 2 && IsMacroRunning) {
                pencilScrolls += 1
                scrollHow := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50004), PencilMatch, entry.sc)   ; 최적화 ENG-5: 방금 한 스캔을 넘김 (다시 스캔 안 함)
                Log("F2   구독여부 편집 단추가 기준 범위 밖(스크롤됨) -> " (scrollHow != "" ? "스크롤 영역 " scrollHow : "움직일 스크롤 영역 없음"))
            }
            return entry.pencil
        }
        uiaPencil := WaitUntil(PencilScan, WaitMs(3000), 100)   ; 렌더링이 끝나 단추가 보이는 즉시 진행 (평소엔 첫 스캔)
        if (!uiaPencil) {
            ; 0.9.0 점검 gap-2 (사용자 결정 '세일즈포스 탭을 끌어낸 경우 안내'를 F2에도): ^1 뒤에도 상담 창 제목에 'CSMS'면 할 일만 'Alt+Q로 … 다시 등록' (동작은 그대로 멈춤)
            ;  - 키 이름은 넣지 않음 (Shift+F2면 F2Stop이 키 이름을 'CSMS 화면에서 Shift+F2'로 늘려 실사용판 둘째 줄 40자를 넘음)
            pt := ""
            try pt := WinGetTitle("ahk_id " chromeHwnd)
            if InStr(pt, "CSMS") {
                Log("F2   ^1 뒤에도 상담 창 제목에 CSMS - 세일즈포스 탭이 이 창에 없을 수 있음 (할 일: Alt+Q로 다시 등록)")
                F2Stop("'구독여부 편집' 단추 못 찾음", "Alt+Q로 세일즈포스 창을 상담 창으로 다시 등록", [50000, 50004])
            } else
                F2Stop("'구독여부 편집' 단추 못 찾음", "1번 탭에 상담 화면(구독여부 칸)이 보이게 한 뒤 F2", [50000, 50004])
            return
        }
        ; (v7 결정 c118·c18: 화면 환경(ENV) 로그 줄과 첫 클릭 전 배율 점검을 뺌 - 멈추면 오류 파일 머리의 '창' 줄에 창 크기·DPI)

        ; ---------------------------------------------------------
        ; [1-1단계] 검색 도구 서랍 상태 - 연필을 찾은 스캔과 같은 결과 (1번 탭 전환이 반영된 화면, 두 판정 사이 클릭·입력 없음)
        ;  - 서랍이 닫혀 있는데 하단 '검색 도구' 단추가 없으면 4단계에서 반드시 멈춤 -> 구독여부 Y·계약번호를 입력하기 전에 확인
        ;    (하단 막대가 늦게 그려진 경우 대비: 단추나 열린 서랍이 보이는 즉시 진행, 최대 2초 x 대기배율)
        ; ---------------------------------------------------------
        drawer := entry.drawer
        if (!drawer.isSearchOpen && !drawer.utilityBtn) {
            drawer := WaitUntil(() => ((d := FlowScan.ScanSearchToolDrawer(chromeHwnd)).isSearchOpen || d.utilityBtn) ? d : 0, WaitMs(2000), 100, 2)
            if (!drawer) {
                F2Stop("하단 '검색 도구' 단추 못 찾음 (입력 전)", "화면 맨 아래 '검색 도구' 단추가 보이게 한 뒤 F2", [50000])
                return
            }
        }
        ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: '1-1 서랍 먼저 접기'(c110 - 접기·접힘 대기·그 안의 추천 창 확인·멈춤 2곳)를 뺌)
        ;  - 연필·콤보·'Y'·계약번호 칸은 찾아 둔 요소에 바로 누르므로 열린 서랍이 덮어도 클릭이 서랍으로 가지 않음 (좌표 클릭 때의 걱정)
        ;  - 서랍이 열린 채면 그대로 연필부터 -> 4단계는 '이미 열린 서랍' 길(열지 않음, drawerJustOpened 거짓 - 탭 선택 상태를 새로 읽음)
        ;  - 서랍 아래 칸에 누름이 안 먹으면(업무 PC 실측 전) 편집칸 대기·'Y' 값 확인·계약번호 칸 커서 확인(D1)에서 키 없이 멈춤 (지금 길 그대로)

        ; [2·3단계] 7.0.3 제품군만이면 통째로 건너뜀 (연필·구독여부 콤보·'Y'·구독계약번호 칸을 누르지 않고 키도 보내지 않음 -> 4단계 검색 도구 열기로)
        if (!productOnly) {
            ; ---------------------------------------------------------
            ; [2단계] 연필 -> 인라인 편집칸 -> 구독여부 콤보 -> 'Y' 옵션(50007) 직접 선택
            ;  - 'Y' 옵션은 필드 아래로 펼쳐지므로 탐색 하한을 창 하단(rect[4])까지 확장
            ;  - 'Y'를 못 찾으면 상대 이동({Down}{Enter})으로 엉뚱한 값을 고르지 않도록 멈춤
            ;  - v7 결정 c104: 이어서 하기(값이 이미 'Y'면 건너뛰기)를 뺌 - 다시 누른 F2도 처음부터 같은 순서 / 이미 편집 중이면 연필은 누르지 않음(남김)
            ; ---------------------------------------------------------
            F2Step("구독여부 'Y' 선택")
            inline := { subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }
            if RecModalBlocks("연필 클릭")   ; F2 전에 직접 누른 'AI 추천'의 결과 창이 떠 있음 (시작 스캔 기준)
                return
            pencilClicked := false
            if (!uiaPencil.alreadyEditing) {
                if !SafeClick(uiaPencil, 60)   ; w130 (신호 대기로): 200 -> 60 (바로 뒤 편집칸 대기가 신호) / 클릭 거부 시 이후 입력도 보내지 않음
                    return
                pencilClicked := true
            }
            ; [#129 두기 - 편집칸이 화면 밖으로 밀린 경우] 연필을 누르자 편집 모드가 열리며 페이지가 크게 스크롤돼 편집칸이 범위 밖에 있으면(hidden)
            ;  그 칸을 담은 스크롤 영역을 맨 위로 되돌린 뒤 다시 찾음 (1회 - 클릭·키 입력 없음)
            ;  (개발 PC 실제 세일즈포스 시험 2026-10-22: 백그라운드로 연필을 누르자 편집칸이 화면 위 밖(y -13)으로 밀려 '편집칸 미발견'이 될 뻔함)
            inlineScrolled := false
            InlineMatch(ct, name, rc) => ((ct == 50000 || ct == 50003) && name == "구독여부" && rc.w > 40) ? 1 : (ct == 50004 && name == "구독계약번호") ? 2 : 0
            InlineReady() {
                inline := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])   ; 펼침·칸 값은 읽지 않음 (#112·#104로 쓰는 곳 없음)
                if (!(inline.subCombo || inline.contractEdit) && inline.hidden && !inlineScrolled && IsMacroRunning) {
                    inlineScrolled := true
                    inlineScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000, 50003, 50004), InlineMatch, inline.sc)   ; 최적화 ENG-5: 방금 한 스캔을 넘김
                    Log("F2   구독여부 편집칸이 범위 밖(편집 모드가 열리며 스크롤됨) -> " (inlineScroll != "" ? "스크롤 영역 " inlineScroll : "움직일 스크롤 영역 없음"))
                }
                ; w130 (impact 검증 의견): 연필을 새로 눌렀으면 구독여부 콤보가 보일 때까지 (계약번호 칸만 먼저 잡혀 '콤보 못 찾음'으로 멈추지 않게)
                return pencilClicked ? inline.subCombo : (inline.subCombo || inline.contractEdit)
            }
            WaitUntil(InlineReady, WaitMs(3000))
            if (!inline.contractEdit && uiaPencil.contractEdit)
                inline.contractEdit := uiaPencil.contractEdit
            ; 편집칸 대기 스캔에서 추천 창이 보임 -> 콤보를 누르지 않음 (편집칸을 못 찾은 경우도 추천 창 안내 우선)
            ;  (이하 1부 클릭 전 확인은 모두 바로 앞 ScanInlineSubFields·서랍 스캔 결과를 씀 - 추가 스캔 없음)
            if RecModalBlocks("구독여부 'Y' 선택")
                return
            ; 구독여부 콤보 위치: 화면에서 찾은 구독여부 콤보단추만 (v5의 '계약번호 칸 x-263' 추정 좌표·'연필 자리 다시 누르기'는 v6에서 뺌)
            if (!inline.subCombo) {
                if (inline.contractEdit)
                    F2Stop("구독여부 콤보 못 찾음 (계약번호 칸만 보임)", "편집 모드 열림 - 구독여부 'Y'·계약번호를 직접 넣거나 편집 취소", [50000, 50003, 50004])
                else
                    F2Stop("구독여부 편집칸 안 열림", "구독여부 편집 상태 확인 뒤 F2", [50000, 50003, 50004])
                return
            }
            ; 'Y' 옵션은 구독여부 콤보 바로 아래에 펼쳐진 것만 인정 (가로 200px 이내 - 다른 Y/N 드롭다운의 'Y' 오선택 방지)
            comboX := inline.subCombo.cx
            IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)
            yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0   ; 목록이 이미 열려 있으면 콤보를 다시 누르지 않음 (다시 누르면 닫힘)
            ySeen := false
            if (!yOpt) {
                if !SafeClick(inline.subCombo, 60)   ; 펼침 안착 고정 대기 대신 아래에서 'Y' 옵션 위치가 멈출 때까지 확인
                    return
                ; [6.2.0 목록 안 'Y'] (2026-10-23 사용자 선택) 편집 모드를 연 직후 목록을 처음 열면 크롬이 약 5초 동안 'Y' 위치를 화면 밖으로 알려 줌
                ;  (업무 PC 6.1.3 진단 로그 10:30 - FlowScan.ScanInlineSubFields의 listY 설명)
                ;  -> 화면 안 'Y'가 콤보 가까이에 없을 때만: 부모가 '구독여부' 목록이고 콤보가 펼쳐진 'Y'를 그대로 씀 (SafeClick은 찾아 둔 그 요소에 바로 동작 - 좌표가 틀려도 됨)
                ;  - 업무 PC 6.2.0 로그 2026-10-23 11:44: 콤보 클릭 뒤 171ms에 화면 밖 'Y'를 골라 눌렀고 값 'Y' 확인
                ;  - v7 결정 c118: 'Y' 처음 보인 시점·화면 밖 위치 진단 로그는 뺌
                ScanSubYOption() {
                    s := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4], true)   ; 넷째 인자 listY
                    if (s.contractEdit)
                        inline.contractEdit := s.contractEdit
                    if (s.subCombo)
                        inline.subCombo := s.subCombo
                    if !IsSubYOption(s.yOption)
                        return s.yListOpt ? s.yListOpt : 0   ; (7.0.3 정리: 읽는 곳이 없던 listY 표시를 뺌)
                    return s.yOption
                }
                ; [#112] 콤보 -> 'Y'를 3초(x 대기배율) 기다림 -> 없으면 멈춤
                ;  / c12 두기: 펼침 애니메이션이 끝나 위치가 멈출 때까지 (연속 두 번 스캔한 위치가 2px 이내)
                ; [7.0.2 짧게 확인 뒤 다시 누르기] (사용자 2026-10-26 - 7.0.0이 뺀 v6의 '1초 뒤 다시 누르기'를 더 짧게)
                ;  - 업무 PC 2026-10-26 (7.0.0·7.0.1 두 번): 편집칸이 열린 직후 콤보를 한 번 눌렀는데 목록이 안 열린 채(스크린샷 '--없음--' 닫힘) 3초 뒤 멈춤
                ;  - 누른 뒤 0.3초(x 대기배율) 안에 'Y'가 한 번도 안 보이면 콤보 펼침 상태를 0.15초(x 대기배율) 동안 0.05초마다 읽어, 내내 '접힘(0)'일 때만 1번 다시 누름
                ;    (펼침(1)·판정 불가(-1)가 한 번이라도 보이면 바로 그만 읽고 다시 누르지 않음 - 열린 목록을 다시 눌러 닫지 않게 / 첫 누름이 늦게 처리되는 중이면 거름)
                ;    · 0.6.0 사용자 선택 C10 (2026-11-07 '추천대로'): 예전 '읽기 -> 고정 0.15초 쉼 -> 읽기' 두 번을 조건 대기로 (펼치면 0.15초를 다 기다리지 않음 / 대기배율을 따름)
                ;  - 짧은 확인은 단계 기록(WAIT 줄)을 남기지 않음 - 'Y' 대기 결과는 아래 3초 대기가 한 줄로 남김 / 다시 누르면 RETRY 줄 1줄 (얼마나 자주인지 자료)
                ;  - 다시 눌렀으면 그때부터 'Y' 3초 / 아니면 남은 대기 2.7초 (처음 누른 뒤 약 3초 - 지금 한도와 같음)
                ComboExp() => inline.subCombo ? UIAHelper.GetExpandState(inline.subCombo.ref) : -1   ; 콤보 1개 실시간 읽기 (1 펼침 / 0 접힘 / -1 판정 불가)
                reClicked := false
                if !WaitUntil(ScanSubYOption, WaitMs(300), 50, 2, false) {
                    expLast := -1, expN := 0   ; 마지막 읽은 펼침 상태 / 읽은 수 (RETRY 줄)
                    ExpNotFolded() => (expN++, (expLast := ComboExp()) != 0)   ; 접힘(0)이 아니면 참 -> 대기 끝
                    WaitUntil(ExpNotFolded, WaitMs(150), 50, 1, false)
                    if (expLast == 0 && IsMacroRunning) {
                        if RecModalBlocks("구독여부 'Y' 선택")   ; 다시 누르기 전 (바로 앞 'Y' 확인 스캔 결과 - 'Y'가 안 보인 원인이 추천 창일 수 있음)
                            return
                        Log("RETRY 구독여부 콤보 다시 누름 (누른 뒤 " WaitMs(300) "ms 동안 'Y' 안 보임 · 펼침 상태 " WaitMs(150) "ms 동안 0 - " expN "번 읽음)")
                        if !SafeClick(inline.subCombo, 60)
                            return
                        reClicked := true
                    }
                }
                if (IsMacroRunning)
                    yOpt := WaitStableRect(ScanSubYOption, WaitMs(reClicked ? 3000 : 2700), &ySeen)
            }
            if RecModalBlocks("구독여부 'Y' 선택")   ; 'Y' 옵션 대기 스캔에서 추천 창이 보임 ('Y'를 못 찾은 경우도 추천 창 안내 우선)
                return
            if (!yOpt) {   ; #104: 값이 이미 'Y'여도 'Y'를 못 고르면 멈춤 (예전: 진행) / 위치가 계속 바뀌면 다른 값을 고를 수 있어 멈춤
                F2Stop(ySeen ? "구독여부 'Y' 항목 위치가 멈추지 않음" : "구독여부 'Y' 항목 못 찾음", "구독여부를 직접 'Y'로 고른 뒤 F2", [50007, 50003, 50000])
                return
            }
            if !SafeClick(yOpt, 60)   ; w132 (신호 대기로): 200 -> 60 (바로 뒤 'Y' 값 확인이 신호)
                return
            ; [#123 두기 - 'Y' 반영 확인] (검토 확정 지적 2026-10-22 - 업무 PC 1차 시험에서 'Y'를 눌렀는데 값이 '--없음--'으로 남은 채 진행된 실측)
            ;  - 최대 1초(x 대기배율) 동안 구독여부 값이 'Y'가 되는지 확인 -> 읽은 값이 'Y'가 아니면 계약번호 입력 전에 멈춤 / 못 읽으면 지금처럼 진행
            ;  - 'Y' 뒤 종속 필드가 나타나 화면이 밀릴 수 있어 계약번호 칸도 이 스캔의 새 요소로
            yAfter := 0
            WaitUntil(() => ((yAfter := FlowScan.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])).subCombo && yAfter.subCombo.value == "Y"), WaitMs(1000), 100, 2)
            if !IsObject(yAfter)   ; 대기 전에 중지됨 (Esc 등)
                return
            if (yAfter.contractEdit)
                inline.contractEdit := yAfter.contractEdit
            yVal := yAfter.subCombo ? yAfter.subCombo.value : ""
            if (yVal != "" && yVal != "Y") {   ; 목록 값('--없음--' 등)이라 이유에 넣어도 됨 (design_review B23-2)
                F2Stop("구독여부 'Y' 반영 안 됨 (값 '" yVal "')", "구독여부를 직접 'Y'로 고른 뒤 F2", [50003, 50000])
                return
            }
            if (yVal == "")
                Log("F2   'Y' 반영 확인 못 함 (구독여부 값 못 읽음) -> 진행")

            ; ---------------------------------------------------------
            ; [3단계] 구독계약번호 칸 -> 커서 확인(D1) -> ^a·입력 -> 값 확인(w133)
            ;  - 입력칸은 UIA 요소 필수 (Tab 대체는 어느 칸으로 옮겨 갔는지 모른 채 ^a + 계약번호를 보내 다른 칸을 덮어쓸 수 있어 v6에서 제거)
            ;  - v7 결정 c104: '이미 같은 계약번호면 입력 생략'을 뺌 (늘 ^a + 입력으로 덮어씀)
            ; ---------------------------------------------------------
            F2Step("계약번호 입력")
            if (!inline.contractEdit) {
                F2Stop("구독계약번호 칸 못 찾음", "'Y' 뒤 멈춤 - 계약번호는 직접 넣기", [50004])
                return
            }
            if RecModalBlocks("계약번호 입력")   ; 'Y' 선택 뒤 스캔에서 추천 창이 보임
                return
            if !SafeClick(inline.contractEdit, 50)   ; 클릭 거부 시 ^a + 계약번호 입력도 보내지 않음
                return
            ; [D1] 커서가 '구독계약번호' 칸으로 확인될 때만 ^a + 계약번호 (결정 d1 - 예전: 포커스를 못 읽으면 그대로 입력)
            ;  - 기대값은 이름만 (v6가 이름만 보던 칸 - wantCt 0, design_review B4) / 최대 1초 x 대기배율
            ;  - 멈출 때만 추천 창을 1회 확인: 클릭 사이에 추천 창이 떠 커서를 가져갔으면 그 원인으로 안내 (검토 지적 #12)
            fi := ""
            if ((fr := WaitFocus("구독계약번호", 0, &fi)) != 1) {
                if (!IsMacroRunning)
                    return
                if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1) {
                    FlowScan.MarkRecModal()   ; 켜고 결정 읽기에 기억 (점검 N1)
                    RecModalBlocks("계약번호 입력")
                    return
                }
                F2Stop("계약번호 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ")", "계약번호 넣기 전 멈춤 - 구독계약번호 칸이 보이게 한 뒤 F2", [50004], true)
                return
            }
            ; [구독계약번호 칸에는 첫 번호 하나만] 0.2.1 (사용자 2026-11-06 'Shift+F2 할 때 세일즈포스 구독계약번호에는 처음 구독번호만 입력하고,
            ;  나중에 이력 입력하는 곳에 전체 입력하면 됨')
            ;  - 업무 PC 실측 2026-11-06 09:48:11 (HK 0.2.0): Shift+F2가 번호 3개(띄어쓰기)를 넣자 커서는 '구독계약번호' 칸(slds-input, 창 기준 1103,742 234x33)이었는데
            ;    칸 값이 1초 안에 넣은 글과 같아지지 않아 '계약번호 3개 입력 확인 안 됨'으로 멈춤 (칸이 잘랐거나 받지 않은 것 - 짐작)
            ;  - 첫 번호 = Shift+F2 넣을 계약 목록의 첫 번째 (= 하이라이트 계약 - 0.2.1 하이라이트가 해지·만기면 해지·만기 포함으로 넣어 늘 하이라이트 계약) / F2는 원래 번호 하나
            ;  - CurrentContractNo(물결 메뉴 '계약번호'·이력셋 {계약번호}·상태 파일·같은 계약 AI 추천 생략)는 그대로 넣은 번호 모두 (띄어쓰기)
            ;  - 0.2.0의 여러 번호 입력 확인(띄어쓰기 비교)과 멈춤 이유 '계약번호 n개 입력 확인 안 됨'은 닿지 않게 되어 뺌
            typedNo := StrSplit(CurrentContractNo, " ")[1]
            Send("^a")
            Sleep(80)
            SendText(typedNo)
            ; [w133 신호 대기로] 고정 250ms 대신: 커서 칸(구독계약번호) 값의 숫자 = 넣은 번호, 최대 1초(x 대기배율) - 안 맞으면 서랍 열기 전에 멈춤
            ;  (값은 비교만 하고 어디에도 남기지 않음 / 업무 PC에서 입력 직후 값 읽기가 약 375ms 걸린 실측 - 예전보다 약 0.1초 길 수 있음)
            focName := "", focVal := ""
            if !WaitUntil(() => (UIAHelper.GetFocused(&focName, &focVal, true) && focName == "구독계약번호" && RegExReplace(focVal, "\D") == typedNo), WaitMs(1000), 50, 2) {
                F2Stop("계약번호 입력 확인 안 됨 (칸 값이 계약번호와 다름·못 읽음)", "구독계약번호 칸 값 확인", [50004], true)
                return
            }
        }

        ; ---------------------------------------------------------
        ; [4단계] 검색 도구 서랍 열기 (1-1 스캔 결과의 '검색 도구' 단추, 재스캔 없음 / 서랍이 이미 열려 있으면 열지 않음 - 7.0.3부터 접지 않고 오므로 다시 쓰이는 길)
        ;  - 서랍을 연 뒤 '제품검색' 탭이 나타나고 서랍이 올라오는 움직임이 멈출 때까지 조건 대기 (최대 3초 x 대기배율)
        ; ---------------------------------------------------------
        F2Step("검색 도구 열기")
        drawerJustOpened := false   ; 최적화 F2-1 (2026-10-24): 이번에 서랍을 열었는지 (5단계가 아래 대기의 마지막 스캔을 그대로 쓸지)
        if (!drawer.isSearchOpen) {
            if (!drawer.utilityBtn) {
                F2Stop("하단 '검색 도구' 단추 못 찾음 (서랍 열기)", "검색 도구 서랍을 직접 연 뒤 F2", [50000])
                return
            }
            ; (7.0.3 정리: 보통 길은 바로 앞 3단계 '계약번호 입력'이 같은 스캔 결과로 이미 봄 -> 2·3단계를 건너뛴 제품군만일 때만 여기서 처음 봄)
            if (productOnly && RecModalBlocks("검색 도구 열기"))
                return
            if !SafeClick(drawer.utilityBtn, 60)   ; 애니메이션 안착은 아래 위치 안정 확인으로
                return
            tabSeen := false
            ; 최적화 F2-1 (2026-10-24): 대기 스캔이 '제품검색' 탭 선택 상태도 함께 읽음 (스캔마다 탭 1개 상태 읽기 왕복이 더해짐 - 5단계 서랍 다시 읽기 1번을 뺌)
            if !WaitStableRect(() => (drawer := FlowScan.ScanSearchToolDrawer(chromeHwnd, "prodTab")).prodTab, WaitMs(3000), &tabSeen) {
                if RecModalBlocks("검색 도구 열기")   ; 서랍 대기 중 추천 창이 뜬 경우
                    return
                F2Stop(tabSeen ? "검색 도구 서랍이 멈추지 않음 ('제품검색' 탭 위치)" : "'제품검색' 탭 못 찾음 (서랍 연 뒤)", "서랍이 다 열려 '제품검색' 탭이 보이게 한 뒤 F2", [50019, 50032])
                return
            }
            drawerJustOpened := true
        }

        ; ---------------------------------------------------------
        ; [5단계] '제품검색' 탭 -> 전환 확인 (UIA 요소 필수 - 미발견 시 추정 좌표로 클릭/입력하지 않고 멈춤)
        ;  - 탭이 실제로 '제품검색'으로 전환된 뒤의 패널(Search 칸·저장 단추) 사용 (전환 전 증상검색 패널을 착각해 이전 고객 목록을 고르는 사고 방지)
        ;  - c114 두기: '선택 안 됨'이 확실하면 1번 더 누름 / w140 두기: 선택 상태 -1이면 0.35초 뒤 인정 (WaitDrawerTabSwitch)
        ; ---------------------------------------------------------
        F2Step("제품검색 탭 선택")
        if (!drawer.prodTab) {
            F2Stop("'제품검색' 탭 못 찾음", "서랍이 다 열려 '제품검색' 탭이 보이게 한 뒤 F2", [50019])
            return
        }
        ; [점검 X1 2026-10-24] 이미 선택(1)된 탭은 누르지 않고 바로 전환 확인으로
        ;  - 엔진 ClickAction은 Invoke·이름 있는 기본 동작이 없는 '이미 선택된 항목'을 누르지 않고 실패로 돌려줌(결정 c19 ③)
        ;    -> 멈춘 뒤 F2를 다시 눌러 서랍이 '제품검색' 탭을 연 채 다시 열리면 SafeClick이 새로고침으로 멈출 수 있었음 (탭의 지원 동작은 업무 PC 실측 전)
        ;  - 선택 상태만 더 읽는 서랍 읽기 1번 (같은 읽기로 추천 창 가림도 새로 봄) / 선택 안 됨(0)·판정 불가(-1)·탭 못 찾음이면 지금처럼 누름
        ;  - 최적화 F2-1 (2026-10-24): 4단계에서 서랍을 방금 열었으면 그 대기의 마지막 스캔(탭 선택 상태·추천 창 함께 읽음, 사이 클릭 없음)을 그대로 씀
        ;    (서랍이 이미 열려 있던 경우는 앞 서랍 읽기가 연필·Y·계약번호 전 시작 스캔이고 선택 상태도 -1이라 지금처럼 다시 읽음 - 그대로 쓰면 선택된 탭을 다시 누름)
        tabPre := drawerJustOpened ? drawer : FlowScan.ScanSearchToolDrawer(chromeHwnd, "prodTab")
        if RecModalBlocks("제품검색 탭 선택")
            return
        clickTick := A_TickCount
        if (tabPre.prodTab && tabPre.prodTab.selected == 1)
            Log("F2   '제품검색' 탭이 이미 선택됨 -> 누르지 않고 전환 확인")
        else if !SafeClick(tabPre.prodTab ? tabPre.prodTab : drawer.prodTab, 60)   ; v7: 반환값 확인 (원자료 notes 작은 정리)
            return
        if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick, WaitMs(3000))) {
            if RecModalBlocks("제품검색 탭 선택")
                return
            F2Stop("'제품검색' 탭 전환 확인 안 됨", "'제품검색' 탭을 직접 누른 뒤 F2", [50019, 50004])
            return
        }
        drawer := drawerNow

        ; ---------------------------------------------------------
        ; [6단계] 'Search' (제품명(중) 검색) 입력칸 -> 커서 확인(D1) -> 기존 내용 삭제 후 제품군 입력 & Enter
        ;  - 입력칸은 UIA 요소 필수 (추정 좌표 클릭 후 ^a{Backspace}로 다른 칸(계약번호 등)을 지우는 사고 방지)
        ;  - [제품 검색은 매번 + 새로 하는 것처럼] 6.3.0 (2026-10-23 사용자 요청: '이전 선택된 내용에 대해 참조하는 로직을 쓰지 마')
        ;    (업무 PC 6.2.0 로그 2026-10-23 11:44: 재검색 생략 경로에서 이미 선택된 제품(소)를 눌렀지만 세일즈포스가 받지 않아 증상 결과 0개)
        ; ---------------------------------------------------------
        if (!drawer.searchInput) {
            F2Stop("제품검색 'Search' 칸 못 찾음", "'제품검색' 화면이 다 보이게 한 뒤 F2", [50004])
            return
        }
        drawerLeftX := drawer.searchInput.x
        treeMinY    := drawer.searchInput.y + 25
        F2Step("제품 검색")
        prodInfo := GetProductInfo(CurrentProductGroup)   ; D4·'제품군 못 읽음'을 지나 매핑에 있는 이름만 옴 (0.6.0: 빈 값 기본 검색어는 뺌)
        ; [#128 두기] 검색 전 목록(모든 행 선택 상태 포함) - 스캔 실패를 '빈 목록'으로 보지 않음 (실패 기준이면 화면에 남은 이전 고객 목록도 '갱신됨'으로 채택될 수 있음)
        if !IsObject(midBefore := ScanTreeBaseline(chromeHwnd, 2, drawerLeftX, treeMinY, true)) {
            F2Stop("제품(중) 목록 읽기 실패 (검색 전)", "잠시 뒤 F2 다시", [50024])
            return
        }
        midBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)   ; 검색 전 목록을 제대로 읽었는지 (열 섞임·스크롤이면 비운 목록 - 아래 midSame에서 '모름')
        if RecModalBlocks("제품 검색")
            return
        midSigBefore := FlowScan.TreeSignature(midBefore)   ; 검색 결과가 실제로 갱신된 뒤에만 행 선택 (이전 고객 검색 결과 오선택 방지)
        ; 새 목록 신호 = 그 목록의 선택이 풀림 (사용자 확인 2026-10-23: 검색하면 제품(중)만 새로 그려지며 선택이 풀리고, 제품(중)을 고르면 제품(소)가 새로 그려지며 선택이 풀림)
        ;  -> midSelCnt: 검색 전 제품(중) 목록에서 선택된 행 수 (1 이상이면 아래 대기가 '선택이 모두 풀린 목록'만 새 결과로 인정 - WaitDrawerTreeItem selBefore)
        midSelCnt := FlowScan.SelectedCount(midBefore)
        if !SafeClick(drawer.searchInput, 50)
            return
        ; [D1] 커서가 'Search' 편집칸(50004)으로 확인될 때만 ^a{Backspace}·검색어 입력 (결정 d1 - 예전: '확실히 다른 편집칸'일 때만 멈춤)
        ;  - 다른 요소(0)·판정 불가(-1) 모두 키를 보내지 않고 기록하고 멈춤 (클릭이 유실돼 직전 칸에 커서가 남으면 그 칸을 지우던 위험 차단)
        ;  - 짐작 (design_f2 12장 R1·실측 M7): 업무 PC에서 클릭 뒤 포커스 이름이 정확히 'Search'(50004)인지 확인 전 -> 오류 파일에 커서 요소(focus)
        fi := ""
        if ((fr := WaitFocus("Search", 50004, &fi)) != 1) {
            if (!IsMacroRunning)
                return
            if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1) {   ; 검토 지적 #12 - 클릭 사이에 추천 창이 떴으면 그 원인으로 안내
                FlowScan.MarkRecModal()   ; 켜고 결정 읽기에 기억 (점검 N1)
                RecModalBlocks("제품 검색")
                return
            }
            F2Stop("제품 Search 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ")", "검색어 넣기 전 멈춤 - F2 다시", [50004], true)
            return
        }
        Send("^a{Backspace}")
        Sleep(60)
        SendText(prodInfo.mid)   ; 클립보드를 쓰지 않는 유니코드 직접 입력
        Sleep(60)
        Send("{Enter}")          ; 검색 실행
        Sleep(100)               ; 검색 쿼리 반영 최소 대기 (갱신은 아래에서 목록이 바뀐 것을 확인하며 기다림)

        ; ---------------------------------------------------------
        ; [7단계] 2번 영역 '제품명(중)' 콘솔 트리(50024) - 새 목록 확인 뒤 고름
        ;  - 서버 검색 결과 대기는 최대 5초 x 대기배율 (갱신되는 즉시 진행 / 목록이 그대로면: 검색 전 선택이 있었으면 선택이 풀리는 즉시 인정,
        ;    없었으면 검색어가 든 행이 절반 이상일 때 2.5초에 인정 - w139 두기, WaitDrawerTreeItem)
        ;  - 직전 F2가 '다른 검색어'였으면 그때의 결과 목록은 이번 결과로 채택하지 않음 (midStale - 메모리만, 결정 c61)
        ;  - v7 결정 c113: 갱신이 안 보이면 검색 1회 다시 하던 길을 뺌 -> 바로 멈춤 / c116: 못 고른 이유 진단 로그 뺌 (그 순간 목록은 오류 파일에)
        ; ---------------------------------------------------------
        F2Step("제품(중) 선택")
        midStale := (LastProdSearch.term != prodInfo.mid) ? LastProdSearch.sig : ""
        midItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, WaitMs(5000), midSigBefore, prodInfo.mid, midStale, midSelCnt)
        if RecModalBlocks("제품(중) 선택")   ; 목록 대기 스캔에서 추천 창이 보임 (목록을 못 찾은 경우도 추천 창 안내 우선)
            return
        if (!midItem) {
            ; [#116 남김 - 예전 승인] 목록이 검색 전과 같으면 '새 결과인지 모름' 안내 / 그 밖은 'N번째 못 찾음' 한 줄 (위치값 안내는 결정 c64로 뺌)
            ;  - 목록을 한 번 더 읽음 (읽기만 - 멈추는 경로에서만 약 0.1초)
            ;  - 선택이 없었으면: 직접 고른 뒤 F2를 다시 누르면 선택이 풀리는 것을 신호로 진행됨 / 선택이 남아 있었으면 직접 선택만 안내
            midEnd  := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY, 0)
            midSame := (FlowScan.lastScanOk && !FlowScan.treeMixed && !FlowScan.treeScrolled && midBeforeOk
                        && FlowScan.TreeSignature(midEnd) == midSigBefore)
            if (midSame && midEnd.Length >= prodInfo.midIndex)
                F2Stop("제품(중) 목록이 검색 전과 같음 (새 결과인지 모름)", (midSelCnt ? "제품(중)·(소)는 직접 선택" : "제품(중)·(소) 직접 선택 뒤 F2 다시"), [50024])
            else
                F2Stop("제품(중) " prodInfo.midIndex "번째 항목 못 찾음" TreeCause(), "제품(중)·(소) 직접 선택 (검색어 '" prodInfo.mid "')", [50024])
            return
        }
        LastProdSearch := { term: prodInfo.mid, sig: midItem.listSig }   ; 결정 c61: 메모리에만 (직전 다른 검색어 목록 거부용 - 재시작 뒤에는 비어 있음)

        ; [제품(중) 누르기] 6.3.0 - 선택 상태와 상관없이 늘 누름 (사용자 요청 2026-10-23: 새로 하는 것처럼)
        ;  - 누르기 전 제품(소) 목록(모든 행의 선택 상태 포함)을 기록 -> 누른 뒤 제품(소) 목록이 새로 그려진 것(목록이 바뀜 / 선택이 모두 풀림)을 보고 고름
        ;  (실측: 검색 도구 목록(slds-tree)은 선택 항목을 UIA 선택 상태 / aria-selected=true 로 정확히 노출)
        if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
            F2Stop("제품(소) 목록 읽기 실패 (누르기 전)", "잠시 뒤 F2 다시", [50024])
            return
        }
        subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)   ; 0.2.1: 누르기 전 제품(소) 목록을 제대로 읽었는지 (F2SubSameOk)
        ; [0.0.2 검증 f-1] 제품(소) 기준을 읽는 사이 목록이 다시 그려져 찾아 둔 제품(중) 행이 사라졌으면 (업무 PC 2026-11-02 15:15 보고가 바로 이 사이)
        ;  -> 제품(중) 행을 먼저 다시 읽은 같은 행으로 바꾸고(TreeRowForClick), 제품(소) 기준(subBefore·subPrevSig·subSelCnt)도 한 번 더 읽어 그 값을 씀
        ;  - 이유: 다시 그려지기 전·도중에 읽은 기준을 그대로 넘기면, 제품(소) 목록이 '같은 목록에 선택만 풀림'이나 '잠깐 빈 목록 뒤 옛 목록'으로 읽힐 때
        ;    새 목록으로 잘못 인정해 엉뚱한 제품(소)를 고를 수 있음 (0.0.1은 이때 '다시 그려짐'으로 멈췄음 - 0.0.2 다시 누르기가 연 길)
        ;  - 짐작: 제품(중)이 다시 그려질 때 제품(소) 목록이 어떤 모양으로 다시 그려지는지는 실측 전 (이 줄이 나오면 그 앞뒤 UIA 줄로 확인)
        ;  - 멈춤을 늘리지 않음 (0.0.1은 이 경우 모두 멈췄음): 제품(중) 행을 못 바꿔도(다시 읽기 실패·이름 다름) 기준만 다시 읽고 진행 -> 아래 ClickTreeItemVerified가 지금처럼 처리
        ;  - ClickTreeItemVerified 안의 다시 읽기는 그대로 둠 (이 확인 뒤 누르기까지의 아주 짧은 틈 대비 - 여기서 바꿨으면 안에서는 살아 있어 그대로 누름)
        if TreeElGone(midItem) {
            if !(midItem := TreeRowForClick(chromeHwnd, 2, prodInfo.midIndex, midItem, midItem, drawerLeftX, treeMinY)) {
                RecModalBlocks("제품(중) 선택")   ; 다시 읽는 동안 추천 창이 서랍을 덮음 -> 누르지 않고 멈춤 (ClickTreeItemVerified -4와 같은 처리)
                return
            }
            if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
                F2Stop("제품(소) 목록 읽기 실패 (누르기 전)", "잠시 뒤 F2 다시", [50024])
                return
            }
            subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
            Log("UIA  제품(중) 행이 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (" subBefore.Length "행 · 선택 " FlowScan.SelectedCount(subBefore) "개)")
        }
        subPrevSig := FlowScan.TreeSignature(subBefore)
        subSelCnt  := FlowScan.SelectedCount(subBefore)   ; 1 이상이면 아래 대기가 '선택이 모두 풀림'을 새 목록 신호로 씀
        subRowBefore := (subBefore.Length >= Max(1, prodInfo.subIndex)) ? subBefore[Max(1, prodInfo.subIndex)] : 0   ; 0.2.1: 아래 제품(소) 대기의 '사라짐' 신호 대상
        if RecModalBlocks("제품(중) 선택")
            return
        ; [0.2.1 점검 drawer-1] 제품(중) 누르기 직전에 제품(소) 그 행 요소가 이미 사라졌으면(누르기 전 다시 그리기 - 0.0.2 15:15 보고와 같은 꼴) 제품(소) 기준을 다시 읽음
        ;  -> 아래 '사라짐 바로 인정'(WaitDrawerTreeItem sameOk)이 이번 제품(중) 누름이 부른 다시 그리기일 때만 켜지게 (예전: 누르기 전 다시 그리기로 이미 켜져 옛 목록을 바로 인정)
        ;  - 누르기 전이라 보통 길(목록 바뀜·선택 풀림 신호)의 기준으로도 맞음 / 행 하나 UIA 호출 1번 (사라졌을 때만 다시 읽기 약 0.1초)
        if TreeElGone(subRowBefore) {
            if !IsObject(subBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY, true)) {
                F2Stop("제품(소) 목록 읽기 실패 (누르기 전)", "잠시 뒤 F2 다시", [50024])
                return
            }
            subBeforeOk := (!FlowScan.treeMixed && !FlowScan.treeScrolled)
            subPrevSig := FlowScan.TreeSignature(subBefore)
            subSelCnt  := FlowScan.SelectedCount(subBefore)
            subRowBefore := (subBefore.Length >= Max(1, prodInfo.subIndex)) ? subBefore[Max(1, prodInfo.subIndex)] : 0
            Log("UIA  제품(소) 행이 제품(중) 누르기 전에 다시 그려짐 -> 제품(소) 기준 목록 다시 읽음 (" subBefore.Length "행 · 선택 " subSelCnt "개)")
            if RecModalBlocks("제품(중) 선택")
                return
        }
        ; [중분류 선택 확인] 클릭 뒤 그 행이 '선택됨'으로 바뀌었는지 확인 -> 안 바뀌면 1회 다시 누름 (c114 두기)
        midRedo := false                                  ; 0.2.1 점검 drawer-1: 누를 행을 새 행으로 바꿨거나 다시 누름 (ClickTreeItemVerified redo)
        midSt := ClickTreeItemVerified(chromeHwnd, 2, prodInfo.midIndex, midItem, drawerLeftX, treeMinY, &midRedo)
        if (midSt == -3)
            return
        if (midSt == -4) {
            RecModalBlocks("제품(중) 선택")
            return
        }
        if (midSt == 0) {
            F2Stop("제품(중) 선택 확인 안 됨 (다시 눌러도)", "제품(중)·(소) 직접 선택 뒤 F2 다시", [50024])
            return
        }
        ; (midSt -1·-2는 w137대로 대기 없이 진행 - 증상 팝업 맨 위 '(선택 확인 못 함)' 표시가 마지막 확인 기회)

        ; ---------------------------------------------------------
        ; [7단계] 3번 영역 '제품명(소)' - 제품(중)을 누른 뒤 목록이 바뀌거나, 그대로여도 선택이 모두 풀리면(새로 그려짐) 그 목록에서 고름
        ;  - 둘 다 아니면 4초(x 대기배율) 뒤 멈춤 (이전 제품의 목록일 수 있어 고르지 않음)
        ; ---------------------------------------------------------
        F2Step("제품(소) 선택")
        ;  - 0.2.1 (사용자 선택 2026-11-06 '그 목록에서 고름'): 제품(중)이 검색 전에 이미 같은 행으로 선택돼 있었으면(F2SubSameOk) 제품(소) 목록이 그대로여도 인정
        ;    · 0.2.1 점검 f2flow-2: 인정 시점 = 누르기 전 제품(소) 그 행 요소가 사라짐(다시 그려진 근거 - TreeElGone)이면 그 뒤 읽은 목록으로 바로,
        ;      아니면 한도의 절반(대기배율을 곱한 4초의 절반 - 배율 1이면 2초, 점검 drawer-2)이 지난 뒤 (늦게 다시 그려진 목록이 고른 선택을 지우지 않게 - WaitDrawerTreeItem sameOk)
        ;    · 0.2.1 점검 drawer-1: 제품(중)을 새 행으로 바꿔 눌렀거나 다시 눌렀으면(midRedo) 그 누름 앞뒤의 다시 그리기와 가릴 수 없어 '사라짐'을 믿지 않음 -> 한도의 절반 뒤에만
        ;      (누른 뒤라 제품(소) 기준을 다시 읽으면 보통 길의 '목록 바뀜·선택 풀림' 신호를 잃음 - 기준은 그대로 두고 바로 인정만 끔)
        subSameOk := F2SubSameOk(midBefore, midItem.name, prodInfo.midIndex, prodInfo.mid, midSt, subSelCnt, subBefore.Length, prodInfo.subIndex, subBeforeOk)
        subGone := 0
        if (subSameOk && midRedo) {
            subGone := () => false
            Log("UIA  제품(중)을 새 행으로 누르거나 다시 누름 -> 제품(소) 목록 그대로 인정은 한도의 절반 뒤에만")
        } else if (subSameOk)
            subGone := () => TreeElGone(subRowBefore)
        subItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, WaitMs(4000), subPrevSig, "", "", subSelCnt, subGone)
        if RecModalBlocks("제품(소) 선택")
            return
        if (!subItem) {
            ; [#116 남김 - 예전 승인] 제품(중)은 선택됐는데 제품(소) 목록이 누르기 전과 같음 = 이전 제품의 목록일 수 있어 자동으로 고르지 않음
            subEnd := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, 0)
            sameAsBefore := (FlowScan.lastScanOk && subPrevSig != "" && FlowScan.TreeSignature(subEnd) == subPrevSig)
            if (sameAsBefore && midSt == 1)
                F2Stop("제품(소) 목록이 누르기 전과 같음", (subSelCnt ? "제품(소)는 직접 선택" : "제품(중)·(소) 직접 선택 뒤 F2 다시"), [50024])
            else
                F2Stop("제품(소) " prodInfo.subIndex "번째 항목 못 찾음" TreeCause(), "제품(소) 직접 선택", [50024])
            return
        }
        subSt := ClickTreeItemVerified(chromeHwnd, 3, prodInfo.subIndex, subItem, drawerLeftX, treeMinY)
        if (subSt == -3)
            return
        if (subSt == -4) {
            RecModalBlocks("제품(소) 선택")
            return
        }
        if (subSt == 0) {
            F2Stop("제품(소) 선택 확인 안 됨 (다시 눌러도)", "제품(소) 직접 선택 뒤 F2 다시", [50024])
            return
        }
        F2Step("증상 선택 (팝업)")

        ; [2부로 넘김] v7 결정 c111: 1부 좌표 필드(검색 도구·탭·저장·최소화 좌표, 목록 기준) 뺌 - 2부는 서랍을 새로 읽음
        Step3Context := {
            chromeHwnd: chromeHwnd,
            prodInfo:   prodInfo,
            ; [1부가 실제로 고른 행 이름] 개선사항 2번 - 증상 선택 팝업 맨 위 회색 안내 행 '(중) …' / '(소) …'에만 씀 (화면 표시만 - 로그에 남기지 않음)
            midName:    midItem.name,
            subName:    subItem.name,
            ; [행 선택 확인 결과] 검토 지적 #3 - 위 이름 행 끝에 '(선택 확인 못 함)'을 붙일지 (1 확인 / -1 판정 불가 / -2 이름 바뀜)
            midSt:      midSt,
            subSt:      subSt,
            ; [제품군만] 7.0.3 - 2부 완료 안내에 '제품군만' (7.4.0: 증상 팝업 취소 안내는 한 줄이라 나누지 않음)
            productOnly: productOnly
        }
        Tip("ℹ️ [" keyName "] 증상 선택" (productOnly ? " (제품군만)" : ""), 2000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27) / 0.2.0: Shift+F2면 [Shift+F2]
        ShowSymptomMenu()
    }
    finally {
        ; [정리] 증상 선택 팝업이 떴으면 1부 완료 / 아니면 멈춤 도우미가 이미 정리했거나(F2Stop), 놓친 return이면 그래도 기록
        ;  - 전역 오류: OnError(HandleGlobalError)가 finally보다 먼저 불려 기록·EndMacro를 끝냄 (흉내 실행 T15) -> 여기서는 정리만
        ;  - 클립보드 복원은 두 번 불려도 됨 (RestoreStep3Clipboard는 복원 뒤 백업을 비움)
        if PopupManager.IsActive("symptom") {
            EndMacro("완료(증상 선택 팝업으로)")
        } else {
            if (IsMacroRunning)   ; 멈춤 도우미를 거치지 않은 끝 (놓친 return 등)
                F2Stop("안내 없이 끝남")
            RestoreStep3Clipboard()
            Step3Context := {}
            IsConfirming := false   ; (예전 사전 단계 catch가 하던 일 - 확인창 중 오류 대비)
        }
        F2AfterRun()
    }
}

; ==========================================================
; [F2 2부] 증상 팝업에서 고른 증상 -> AI 추천 -> 증상검색 -> 1번 행 -> [저장] -> 저장 확인(D5) -> 서랍 접기
;  - 읽는 곳: 1부 결과(Step3Context), 증상 설정(symptomInfo - 이름·검색어)
;  - 넣는 곳: 상담 화면 'AI 추천' 단추, 검색 도구 서랍 증상검색 Search 칸, 증상(소) 1번 행, 서랍 [저장]
;  - 대기: 화면 준비는 조건 대기 (한도 x 대기배율) / [저장] 뒤 목록이 비워지는지 최대 2초 x 대기배율 확인 (D5)
;  - v7 (2026-10-23, design_f2 5장 + design_review B10): 진행 단계 덧붙임(#103)·증상 재검색 생략(#115)·검색 재실행(#113)·
;    1부 좌표 예비 길(#111)·첫 클릭까지 120ms 채우기(w135)를 뺌 / D2·D3·D5 멈춤을 넣음
; ==========================================================
ProcessStep3_Part2_Symptom(symptomInfo) {
    global Step3Context, CurrentContractNo, IsMacroRunning, AiClickTick
    global AiClickContract, RecShownTick, BgStopNote, F2RecMenuPending

    if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {   ; 시작 전 거절 (지금 그대로 - 오류 파일 없음)
        Tip("⚠️ [F2] 1부 결과 만료 - F2 다시", 2000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        return
    }
    BeginMacro("F2 상담입력 2부", true)   ; design_review B22-3: 1부 로그 모음을 이어 씀 -> 2부에서 멈추면 1부에서 한 일도 오류 파일에 남음
    F2RecMenuPending := false
    Tip("🚀 [F2] 증상 입력 중...", 0)   ; 7.1.3 툴팁 간소화: 2부 진행 툴팁은 이것 하나 (AI 추천·탭·검색·[저장]·접기 단계마다 바꾸던 6개를 뺌)
    chromeHwnd := Step3Context.chromeHwnd
    prodInfo   := Step3Context.prodInfo
    noContract := Step3Context.HasOwnProp("productOnly") && Step3Context.productOnly   ; 7.0.3 제품군만 - 완료 안내에 한 줄 (고친 부분 점검 X2)
    finished   := false   ; [저장]까지 누르고 저장 확인·완료 안내까지 끝났는지
    aiResumed  := false   ; 같은 계약의 추천 창이 이미 떠서 이번 2부는 'AI 추천'을 누르지 않음 (#105 두기)
    aiSkipped  := false   ; 'AI 추천' 단추를 못 찾아 누르지 않음 -> 완료 안내에 한 줄 (design_review C Q11 답 (나) 남김 - 사용자가 직접 할 일)

    F2Step("크롬 창 다시 열기")
    if !ActivateWin(chromeHwnd) {   ; w135 빼기: 최소화 기억·첫 클릭까지 120ms 채우기 뺌 (복원은 ActivateWin, 그려짐은 아래 서랍 대기가 봄)
        F2Stop("크롬 창 다시 활성화 실패")
        return
    }
    try {
        rect := GetWinRect(chromeHwnd)
        ; [AI 추천 영역] 상담 창 좌상단 기준 X +340~+960 / Y +190~+610 범위만 인정 (다른 패널의 'AI 추천' 단추 오클릭 방지)
        ;  - 창 너비가 업무 PC와 다르면 너비 비율만큼 넓힘 (배율 곱셈은 뺌 - 결정 c18, design_review B13)
        ;  - 위쪽 한계 +190: 세일즈포스 상단 고정 머리글(업무 PC 실측 창 기준 y 129~179) 아래만
        ;    (연필을 누르면 페이지가 위로 122px 스크롤되어 'AI 추천'이 머리글 밑(y 121)으로 들어간 실측 -> 그 자리를 누르면 머리글이 눌림)
        wr := (rect[3] - rect[1]) / ScreenRef.WinW
        aiRgn := { x1: rect[1] + Min(340, Round(340 * wr)), x2: rect[1] + Max(960, Round(960 * wr))
                 , y1: rect[2] + 190, y2: rect[2] + 610 }

        ; ---------------------------------------------------------
        ; [8단계] AI 추천 단추 + 검색 도구 서랍을 스캔 1회로 확인
        ;  - w134 (신호 대기로): 서랍 막대('검색 도구' 단추)나 열린 서랍이 보일 때까지 2초(x 대기배율) - 막 되살린 창이 덜 그려져 AI 추천을 건너뛰지 않도록
        ;    (그래도 안 보이면 아래 '서랍 못 찾음'으로 멈춤)
        ; ---------------------------------------------------------
        F2Step("검색 도구 확인")
        drawerNow := 0
        ; 최적화 F2-1 (2026-10-24): 9단계 전까지의 서랍 스캔(이 대기·AI 추천 다시 찾기·누른 뒤 다시 읽기·서랍 열기 대기)은 '증상검색' 탭 선택 상태도 함께 읽음
        ;  -> 9단계가 클릭 없이 바로 앞 스캔 결과를 씀 (탭 전 서랍 다시 읽기 1번을 뺌 / 서랍이 닫혀 있으면 탭이 없어 더 읽지 않음)
        WaitUntil(() => ((drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab", aiRgn)).isSearchOpen || drawerNow.utilityBtn), WaitMs(2000), 100, 2)
        if !IsObject(drawerNow)   ; 대기 전에 중지됨
            return
        if RecModalBlocks("AI 추천 클릭")   ; 추천 창(= AI 추천 결과)이 이미 떠 있음 -> 다시 누르지 않고 추천 메뉴로
            return
        ; [#105 두기 - 같은 계약 AI 추천 생략] 개선사항 12번 ② 대안 - 멈춘 뒤 F2를 다시 눌렀을 때 'AI 추천'을 또 눌러 새 추천 창이 뜨지 않게
        ;  - 이번 F2에서 확정한 계약번호가 마지막으로 'AI 추천'을 누른 계약번호와 같고 그 클릭 뒤 추천 메뉴까지 띄웠으면 누르지 않음
        ;  - 건너뛰면 추천 창 감시도 새로 켜지 않음 / AiClickContract는 메모리에만 (새 통화(F1)·변수삭제·저장이 확인된 2부에서 지움)
        aiResumed := AiReclickSkipOk(CurrentContractNo, AiClickContract, AiClickTick, RecShownTick)
        ; [#129 두기 - 스크롤된 화면 대응] 'AI 추천'이 영역 밖이면 그 스크롤 영역을 맨 위로 -> 1초(x 대기배율)까지 같은 영역 기준으로 다시 찾음
        ;  (되돌려도 영역 밖이면 건너뜀 - 영역 밖 단추를 누르지 않는 안전 기준 유지 / 같은 계약 생략이면 스크롤도 하지 않음)
        AiMatch(ct, name, rc) => (ct == 50000 && InStr(name, "AI 추천") && rc.cx >= aiRgn.x1 && rc.cx <= aiRgn.x2) ? 1 : 0
        if (!aiResumed && !drawerNow.aiBtn && drawerNow.aiOutside && IsMacroRunning) {
            aiScroll := UIAHelper.ScrollToTopFor(chromeHwnd, UIAHelper.CondCT(50000), AiMatch, drawerNow.sc)   ; 최적화 ENG-5: 8단계 대기의 마지막 스캔을 넘김 (사이 클릭 없음)
            Log("F2   AI 추천 단추가 영역 밖 -> " (aiScroll != "" ? "스크롤 영역 " aiScroll : "움직일 스크롤 영역 없음"))
            if (aiScroll != "") {
                WaitUntil(() => (drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab", aiRgn)).aiBtn, WaitMs(1000), 50, 2)
                if RecModalBlocks("AI 추천 클릭")   ; 다시 확인하는 동안 추천 창이 뜸
                    return
            }
        }
        if (aiResumed) {
            Log("F2   2부: 같은 계약 추천 창이 이미 떴음 -> AI 추천 생략")
            F2Step("AI 추천 생략 (같은 계약)")
        } else if (drawerNow.aiBtn) {
            F2Step("AI 추천")
            ; [w136 두기 - 실측 뒤 정함 M4: 클릭 뒤 120ms] AI 추천 결과(상담 결과 추천 창)는 약 6.7초 뒤에 뜨고 그 사이 화면 변화가 없음(업무 PC 실측 ⑩)
            ;  -> 결과를 기다리지 않고 증상 입력을 먼저 진행하는 흐름이라 클릭 반영 여유만 둠
            if !SafeClick(drawerNow.aiBtn, 120)
                return
            AiClickTick := A_TickCount            ; F3가 '추천 창이 곧 뜰 수 있는 때'인지 판정 (이 뒤 약 6.7초에 추천 창)
            AiClickContract := CurrentContractNo  ; #105 같은 계약 생략 판정 (메모리만)
            drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab")   ; 누른 뒤 배치 변화 대비 다시 읽기 (탭 선택 상태도 - 최적화 F2-1)
        } else {
            aiSkipped := true
            Log("F2   AI 추천 단추 못 찾음 -> 건너뜀 (영역 밖 같은 이름 단추 " drawerNow.aiOutside "개)")   ; c35: 개수만 (위치 목록 뺌)
            ; (0.6.0 UI/UX 툴팁 정리 (사용자 2026-11-07 '사용자가 알 필요 없는 내용은 빼도 좋아'): 'ℹ️ [F2] AI 추천 단추 없음 - 건너뜀' 1.5초 툴팁을 뺌
            ;  - 할 일은 끝 안내 '⚠️ [F2] 완료 - AI 추천은 직접'이 알림 / 예전에는 1.5초 뒤 진행 안내까지 함께 사라져 끝난 줄 알기 쉬웠음 - T1 (나))
        }

        ; [서랍 다시 열기] '증상검색' 탭이 보이고 위치가 멈출 때까지 (최대 3초 x 대기배율)
        F2Step("검색 도구 열기")
        if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
            if RecModalBlocks("검색 도구 열기")
                return
            if !SafeClick(drawerNow.utilityBtn, 60)   ; 애니메이션 안착은 아래 위치 안정 확인으로
                return
            tabSeen := false
            if (!WaitStableRect(() => (drawerNow := FlowScan.ScanSearchToolDrawer(chromeHwnd, "sympTab")).sympTab, WaitMs(3000), &tabSeen) && tabSeen) {
                F2Stop("검색 도구 서랍이 멈추지 않음 ('증상검색' 탭 위치)", "", [50019, 50032])
                return
            }
        }
        if (!drawerNow.sympTab) {
            F2Stop("검색 도구 서랍('증상검색' 탭) 못 찾음", "", [50000, 50019])
            return
        }

        ; ---------------------------------------------------------
        ; [9단계] '증상검색' 탭 -> 전환 확인 (전환 전 제품검색 패널을 착각해 이전 고객 증상을 고르는 사고 방지)
        ; ---------------------------------------------------------
        F2Step("증상검색 탭 선택")
        ; [점검 X1 2026-10-24] 이미 선택(1)된 탭은 누르지 않고 바로 전환 확인으로 (1부 5단계와 같은 이유 - 서랍이 '증상검색' 탭을 연 채 남은 경우)
        ;  - 최적화 F2-1 (2026-10-24): 바로 앞 서랍 스캔(8단계 대기·AI 추천 뒤 다시 읽기·서랍 열기 대기 중 마지막 - 탭 선택 상태·추천 창 함께 읽음, 사이 클릭 없음)을 그대로 씀
        ;    (예전: 같은 화면을 탭 상태만 더 읽으려고 한 번 더 스캔)
        tabPre := drawerNow
        if RecModalBlocks("증상검색 탭 선택")   ; 'AI 추천' 결과 창이 먼저 떠 서랍을 덮음 (이하 2부 클릭 전마다 같은 확인 - 바로 앞 스캔 결과)
            return
        clickTick := A_TickCount
        if (tabPre.sympTab && tabPre.sympTab.selected == 1)
            Log("F2   '증상검색' 탭이 이미 선택됨 -> 누르지 않고 전환 확인")
        else if !SafeClick(tabPre.sympTab ? tabPre.sympTab : drawerNow.sympTab, 60)   ; v7: 반환값 확인 (원자료 notes 작은 정리)
            return
        if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick, WaitMs(3000))) {
            if RecModalBlocks("증상검색 탭 선택")   ; 탭 전환 대기 중 추천 창이 떠서 서랍을 덮은 경우
                return
            F2Stop("'증상검색' 탭 전환 확인 안 됨", "", [50019, 50004])
            return
        }
        drawerNow := drawerTab

        ; ---------------------------------------------------------
        ; [10단계] 증상검색 'Search' 칸 -> 커서 확인(D1) -> 내용 삭제 -> 증상 검색어 입력 & Enter
        ;  - 입력칸은 UIA 요소 필수 (1부 좌표로 클릭 후 ^a{Backspace}로 상담 화면의 다른 칸을 지우는 사고 방지)
        ;  - v7 결정 c115: 증상도 늘 검색 (같은 검색어·같은 목록이면 재검색을 생략하던 갈래를 뺌)
        ; ---------------------------------------------------------
        if (!drawerNow.searchInput) {
            F2Stop("증상검색 'Search' 칸 못 찾음", "", [50004])
            return
        }
        drawerLeftX := drawerNow.searchInput.x
        treeMinY    := drawerNow.searchInput.y + 25
        F2Step("증상 검색")
        ; 검색 전 목록 기준: 스캔 실패를 '빈 목록'으로 보지 않음 (실패 기준이면 화면에 남은 이전 고객 증상 목록도 '갱신됨'으로 채택될 수 있음)
        if !IsObject(sympBefore := ScanTreeBaseline(chromeHwnd, 3, drawerLeftX, treeMinY)) {
            F2Stop("증상 목록 읽기 실패 (검색 전)", "", [50024])
            return
        }
        if RecModalBlocks("증상 검색")
            return
        sympPrevSig := FlowScan.TreeSignature(sympBefore)   ; 이번 검색 결과로 갱신된 뒤에만 선택 (이전 고객 증상 결과 오선택 방지)
        if !SafeClick(drawerNow.searchInput, 50)
            return
        ; [D1] 커서가 'Search' 편집칸(50004)으로 확인될 때만 ^a{Backspace}·검색어 입력 (1부 제품 검색과 같은 규칙)
        ;  - 멈출 때만 추천 창을 1회 확인: 2부는 'AI 추천'을 누른 지 약 6.7초 뒤 추천 창이 떠 커서를 가져갈 수 있음 (검토 지적 #12)
        fi := ""
        if ((fr := WaitFocus("Search", 50004, &fi)) != 1) {
            if (!IsMacroRunning)
                return
            if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1) {
                FlowScan.MarkRecModal()   ; 켜고 결정 읽기에 기억 (점검 N1)
                RecModalBlocks("증상 검색")
                return
            }
            F2Stop("증상 Search 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ")", "", [50004], true)
            return
        }
        Send("^a{Backspace}")
        Sleep(60)
        SendText(symptomInfo.keyword)   ; 클립보드를 쓰지 않는 유니코드 직접 입력
        Sleep(60)
        Send("{Enter}")                 ; 검색 실행 (단 1회의 쿼리)
        Sleep(100)                      ; 검색 쿼리 반영 최소 대기 (갱신은 아래에서 목록이 바뀐 것을 확인하며 기다림)

        ; ---------------------------------------------------------
        ; [11단계] 증상(소) 1번 행 - 목록 갱신 확인 뒤 (미발견 시 [저장] 전에 멈춤 -> 엉뚱한 증상으로 저장되는 사고 방지)
        ;  - 서버 검색 결과 대기 최대 5초 x 대기배율 (갱신되는 즉시 진행 / 목록 그대로 + 검색어 포함이면 2.5초에 인정 - w139 두기)
        ;  - v7 결정 c113: 검색 1회 다시 하던 길 뺌 / c61: 증상 '직전 다른 검색어 목록 거부'(메모리 기억)는 뺌 (제품 쪽만 남김 - 결정 note)
        ; ---------------------------------------------------------
        F2Step("증상 선택")
        sympItem := FlowScan.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, WaitMs(5000), sympPrevSig, symptomInfo.keyword)
        if RecModalBlocks("증상 선택")   ; 목록 대기 스캔에서 추천 창이 보임 (목록을 못 찾은 경우도 추천 창 안내 우선)
            return
        if (!sympItem) {
            F2Stop("증상 목록 1번째 항목 못 찾음" TreeCause(), "증상 선택과 [저장]은 직접 (검색어 '" symptomInfo.keyword "')", [50024])
            return
        }
        sympSt := ClickTreeItemVerified(chromeHwnd, 3, 1, sympItem, drawerLeftX, treeMinY)
        if (sympSt == -3)
            return
        if (sympSt == -4) {
            RecModalBlocks("증상 선택")
            return
        }
        ; [D2·D3] 선택 확인(1)일 때만 [저장] - 선택 안 됨(0)·판정 불가(-1)·행 바뀜(-2)은 [저장] 전에 멈춤 (결정 d2·d3 - 예전: -1·-2는 0.19초 뒤 저장)
        ;  - 같은 계약 AI 추천 생략(aiResumed)이면 새 추천 창이 뜨지 않으므로 감시를 켜지 않고 '자동 감지' 문구도 뺌
        if ((why := F2SympStopWhy(sympSt)) != "") {
            F2Stop(why " - [저장] 전 멈춤", "증상 확인 뒤 [저장]은 직접", [50024])
            if (!aiResumed)
                StartRecommendWatcher()   ; 직접 저장한 뒤에도 추천 메뉴 자동 표시
            return
        }

        ; ---------------------------------------------------------
        ; [12단계] 상담 내용 [저장] - #126 두기 (앞뒤 확인) / v7 결정 c111: 2부 스캔에서 찾은 서랍 [저장]만 (1부 좌표 예비 길 뺌)
        ;  - 못 찾으면 저장하지 않고 멈춤 (추정 클릭 후 거짓 완료 위험 - v6에서 제거) / 서랍 창 안에 [저장]이 둘이면 고르지 않음 (c43·Q12)
        ;  - 누르기 직전 추천 창을 새로 확인: 마지막 목록 스캔 뒤 추천 창이 떴으면 서랍 [저장] 자리가 추천 창에 가려짐 (스캔 1회 0.1~0.3초)
        ; ---------------------------------------------------------
        F2Step("저장 클릭")
        if (!drawerNow.saveBtn) {
            F2Stop("[저장] 단추 못 찾음 - 저장 안 함", "증상은 골라짐 - [저장]은 직접", [50000])
            if (!aiResumed)
                StartRecommendWatcher()   ; 직접 저장한 뒤에도 평소처럼 추천 메뉴 자동 표시
            return
        }
        if (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1)
            FlowScan.MarkRecModal()   ; 켜고 결정 읽기에 기억 (점검 N1)
        if RecModalBlocks("[저장] 클릭")
            return
        ; [클릭 뒤 대기 80ms] 저장은 세일즈포스가 따로(병렬로) 처리 (업무 PC 실측 ⑪: 저장 뒤 약 1~1.5초에 서랍 검색 목록이 비워짐)
        ;  - 7.7.1 F2 점검 p21 (2026-10-30): 누른 직후 포커스를 잃어 SafeClick이 멈추는 길도 이 메모가 안내창에 붙게 누르기 전에 둠
        ;    (예전: 누른 뒤에 넣어 그 길의 안내가 '다시 실행'만 -> 다시 하면 [저장]이 두 번 / F3 [저장]·'보내기'와 같은 방식)
        BgStopNote := "서랍 [저장]이 눌렸는지(서랍 검색 목록이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. 눌렸으면 다시 저장하지 마세요."
        if !SafeClick(drawerNow.saveBtn, 80)
            return
        saveTick := A_TickCount
        BgStopNote := "서랍 [저장]은 이미 눌렀습니다. 다시 저장하지 마세요."   ; #103 '[저장] 누름' 표시 (이 뒤 멈춤·클릭 실패 안내에 붙음 - 다시 누르지 않게)

        ; ---------------------------------------------------------
        ; [D5 저장 확인] 결정 d5 (2026-10-23) + design_review B10: 실측 ⑪ '저장 뒤 약 1~1.5초에 서랍 검색 목록이 비워짐'을 신호로
        ;  - 서랍을 접기 전에 증상(3열) 목록이 0행으로 '연속 2번' 읽히는지 최대 2초(x 대기배율)
        ;    · 읽기 실패·열 섞임·스크롤로 빈 목록은 신호가 아님 (0번으로 되돌림) / 다시 그려지는 순간의 빈 목록 1번은 저장으로 보지 않음
        ;    · 추천 창이 떠도 끝까지 봄 (추천 창은 'AI 추천'의 결과라 저장 신호와 무관 - 끝난 뒤 modalUp 확인)
        ;  - 확인이 안 되면 [저장]을 다시 누르지 않고 기록하고 멈춤 + '저장 반영 미확인 - 화면 확인' 안내, 서랍은 그대로 (Q7 답 (가) - 사용자가 서랍에서 바로 확인)
        ;  - 짐작 (design_f2 5.2·실측 M9): 비워지는 것이 3열만인지·서랍이 닫히는지, 느린 날 2초를 넘는지는 업무 PC 실측 전
        ; ---------------------------------------------------------
        F2Step("저장 확인")
        clearedN := 0
        SaveCleared() {
            rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY, 0)
            clearedN := F2ListCleared(rows) ? clearedN + 1 : 0
            return (clearedN >= 2)
        }
        saveOk := WaitUntil(SaveCleared, WaitMs(2000), 100, 2)
        if (!IsMacroRunning)
            return
        if (saveOk)
            Log("F2   [저장] 뒤 서랍 목록 비워짐 확인 (" (A_TickCount - saveTick) "ms)")   ; 실측 확인용 (design_review 1.2 X6 - 확인이 끝나면 빼는 줄)
        modalUp := (FlowScan.IsRecommendModalOpen(chromeHwnd) == 1)
        if (!saveOk) {
            BgStopNote := "서랍 [저장]은 눌렀지만 저장 반영은 확인하지 못했습니다. 다시 저장하기 전에 화면을 확인하세요."
            if (modalUp)
                F2RecMenuPending := true   ; 작업 정리 뒤 추천 메뉴 (w141)
            F2Stop("[저장] 뒤 저장 반영 확인 안 됨 (증상 목록이 " WaitMs(2000) "ms 안에 안 비워짐" (modalUp ? ", 추천 창 떠 있음" : "") ")", "저장됐는지 화면 확인 (안 됐으면 [저장] 직접 - 서랍은 그대로)", [50024, 50000])
            if (!modalUp && !aiResumed)
                StartRecommendWatcher()
            return
        }

        ; ---------------------------------------------------------
        ; [13단계] 서랍 접기 - v7 결정 c111: 하단 '검색 도구' 단추만 ('최소화' 대체 길 뺌 - 개발 PC 시험 2026-10-22: '최소화'는 Invoke가 성공으로 답해도 안 접힘)
        ;  - 저장 확인 뒤 추천 창이 이미 떠 있으면 그 아래를 누르지 않음 (추천 창이 클릭을 받음) -> 작업 정리 뒤 추천 메뉴 바로
        ;  - 누른 뒤 실제로 접혔는지 확인 (최대 1.5초 x 대기배율) -> 안 접혔으면 로그만
        ; ---------------------------------------------------------
        F2Step("검색 도구 접기")
        if (modalUp) {
            F2RecMenuPending := true
            Log("F2   저장 확인 뒤 추천 창이 이미 떠 있어 서랍 접기 생략")
        } else if (drawerNow.utilityBtn) {
            if (SafeClick(drawerNow.utilityBtn, 60)
                && !WaitUntil(() => !FlowScan.ScanSearchToolDrawer(chromeHwnd).isSearchOpen, WaitMs(1500), 100, 2) && IsMacroRunning)
                Log("F2   서랍 접기 눌렀지만 접힘 확인 안 됨")
        } else {
            Log("F2   '검색 도구' 단추를 찾지 못해 서랍을 그대로 둠")
        }
        if (!IsMacroRunning)   ; 접기 클릭이 막혀 비상 중지로 갔으면 (SafeClick 실패 - 이미 기록·안내)
            return

        ; [완료] #103: 완료 괄호 조합·덧붙임 줄 뺌 (Q11 답: 'AI 추천을 못 찾아 누르지 않았다'는 남김 - 사용자가 직접 할 일)
        ;  - 추천 창은 'AI 추천' 결과라 저장 뒤 몇 초 늦게 뜨거나(실측 6.7초) 안 뜰 때도 있음 -> 경고 없이 감시만 이어 감
        ;  - #105: 같은 계약 생략이면 새 추천 창이 뜨지 않으므로 감시를 켜지 않음 / 추천 창이 이미 떠 있으면(modalUp) 감시 대신 정리 뒤 메뉴 바로
        ;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 '✅ [F2] 완료' + 덧붙임 ('제품군만' / 'AI 추천은 직접' - 사용자가 할 일) - 제품·증상 이름·추천 창 기다림 줄은 뺌
        ;  - 0.6.0 UI/UX T3 (사용자 선택 2026-11-07): 'AI 추천은 직접'(할 일)이 붙으면 ⚠️ / '제품군만'은 알림이라 ✅ 그대로
        Tip((aiSkipped ? "⚠️" : "✅") " [F2] 완료" ((noContract || aiSkipped) ? " - " : "") (noContract ? "제품군만" : "")
            . ((noContract && aiSkipped) ? " · " : "") (aiSkipped ? "AI 추천은 직접" : ""), 3000)
        if (!aiResumed && !modalUp)
            StartRecommendWatcher()
        ; #105: 저장이 확인된 완료 -> 같은 계약 생략 기억 지움 (다음 F2는 새 상담 입력일 수 있음 / D5로 modalUp이어도 저장은 확인됨 - design_f2 5.1)
        AiClickContract := ""
        finished := true
    }
    finally {
        ; [정리] 성공이면 완료 / 멈춤 도우미를 거치지 않은 끝이면 그래도 기록 / 클립보드 복원·1부 결과 비우기 / 작업 정리 뒤 추천 메뉴(w141)
        ;  - 전역 오류는 OnError가 finally보다 먼저 기록·EndMacro (여기서는 정리만)
        if (IsMacroRunning) {
            if (finished)
                EndMacro("완료")
            else
                F2Stop("안내 없이 끝남")
        }
        RestoreStep3Clipboard()
        Step3Context := {}
        F2AfterRun()
    }
}

; ==========================================================
; [상담 결과 추천 창 감시 및 처리 (순수 UIA)]
;  - 1단계: F2 완료 후 백그라운드에서 '상담 결과 추천' 창('처리내용' 칸 + '유/무상' 라디오 그룹)을 감지
;  - 2단계: 감지되면 F1 ~ F4 선택 팝업 표시 (크롬 포커스 비간섭)
;  - 3단계: [F1 ~ F3] 그 행 체크 칸(divTableTRColForGeneralD-No) / [F4] 선택 안 함
;  - 4단계: '유/무상' 그룹 안 '무상' 라디오 -> 선택 확인(#121) / 5단계: '처리내용' 칸 커서(D1) / 6단계: 이력셋 팝업
;  - v7 결정 c120 (2026-10-23): 감시는 0.35초마다(0.12.0부터 0.5초) 한도(추천대기초)까지 -> 한도에 닿으면 '안 뜸' 한 줄 (주기 조정·마지막 1회 확인·일시정지 안내 뺌)
; ==========================================================
StartRecommendWatcher() {
    global RecommendWatchStartTick, RecommendWatchActive, RecommendWatchMaxMs, RecommendWaitSec
    RecommendWatchMaxMs     := RecommendWaitSec * 1000   ; [옵션] 추천대기초 (대기배율은 곱하지 않음 - 명세 2장 2 / 감시 도중 옵션이 바뀌어도 이번 감시는 그대로)
    RecommendWatchStartTick := A_TickCount
    RecommendWatchActive    := true
    PerfTickRun("추천대기")   ;@실사용 빼기 - 0.12.0 무게 측정: 감시를 (다시) 켬 - 앞 틱과의 사이를 밀림으로 세지 않음 ([파트 0-3])
    SetTimer(WatchRecommendModal, 500)   ; 0.12.0 (사용자 2026-11-10 "모니터링하는 건 전부 0.5로"): 0.5초 (0.11.0까지 0.35초 - 추천 창이 뜬 뒤 메뉴가 뜨기까지 최대 0.15초 더)
}

StopRecommendWatcher() {
    global RecommendWatchActive
    RecommendWatchActive := false
    SetTimer(WatchRecommendModal, 0)
}

; [추천 창 감시] 0.5초마다(0.12.0 - 0.11.0까지 0.35초) 한도(추천대기초, 기본 20초)까지 확인 -> 뜨면 추천 메뉴 / 한도에 닿으면 '안 뜸' 한 줄
;  - 작업·팝업·F8 일시정지 중에는 그 주기를 건너뜀 (한도 안에서 풀리면 이어서 봄 - 열린 이력셋 팝업이 추천 메뉴로 바뀌는 순간
;    누른 F키가 '추천 n번 행 체크'로 실행되는 것 방지 / 일시정지 중에는 팝업 단축키가 꺼져 조작·닫기가 안 됨)
;  - 한도 뒤에는 F2로 언제든 메뉴를 열 수 있음 (F2 시작 때 추천 창이 떠 있으면 메뉴를 띄움)
WatchRecommendModal() {
    global IsMacroRunning, RecommendWatchStartTick, RecommendWatchActive, RecommendWatchMaxMs
    perfT := PerfTick("추천대기", 500)   ;@실사용 빼기 - 0.12.0 무게 측정: 이 틱의 시간·밀림 (함수가 끝나 perfT가 사라질 때 잼 - [파트 0-3])
    if (!RecommendWatchActive) {   ; 이미 꺼진 감시의 남은 틱
        SetTimer(WatchRecommendModal, 0)
        return
    }
    if ((A_TickCount - RecommendWatchStartTick) > RecommendWatchMaxMs) {
        ; 7.1.1 (사용자 2026-10-26): 한도에 닿으면 안내 없이 조용히 끝냄 - 'AI 추천'을 제대로 눌러도 창이 안 뜨는 날이 있어 끝 안내가 불편했음
        ;  (로그 한 줄만 / 나중에 뜨면 F2로 메뉴를 열 수 있는 것은 그대로)
        StopRecommendWatcher()
        Log("F2   상담 결과 추천 창이 " (RecommendWatchMaxMs // 1000) "초 동안 안 뜸 -> 기다리기 끝 (안내 없음)")
        return
    }
    if (IsMacroRunning || PopupManager.IsOpen || A_IsSuspended)
        return
    ; 0.6.0 사용자 선택 C5 (2026-11-07): 등록 창이 없으면 앞 크롬 창 대신 GetTargetChromeHwnd (추천 선택과 같은 상담 창 찾기 - 0.12.0: 추천 메뉴 저절로 닫기는 뺌) / 0이면 이 주기 건너뜀
    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
        return
    st0 := RecommendWatchStartTick
    ; 0.6.0 사용자 선택 C1: '상담 결과 추천' 대화상자만 읽음 (ScanRecommendApply(h, false) - 예전 IsRecommendModalOpen의 세 종류·'처리내용' 칸 맞추기 대신 / 위 F2 시작 주석)
    ;  - 읽기 실패·대화상자 없음은 '아님'으로 보고 다음 주기에 / 결정 읽기 기억(FlowScan.kept)은 되돌림 (작업 밖 감시 읽기 - 0.11.0까지 추천 메뉴 저절로 닫기도 같은 방식)
    k0 := FlowScan.kept, mt0 := MacroStartTick   ;@실사용 빼기
    recOpen := FlowScan.ScanRecommendApply(chromeHwnd, false).open
    if (MacroStartTick == mt0)   ;@실사용 빼기 - 읽는 사이 끼어든 작업이 없을 때만 되돌림 (끼어든 작업의 오류 파일은 이미 그때 씀)
        FlowScan.kept := k0   ;@실사용 빼기
    if (recOpen) {
        ; 스캔 도중 감시가 꺼졌거나 / 다른 스레드(F2 2부 등)가 감시를 다시 시작했거나 / 작업·팝업이 시작됨 -> 메뉴를 띄우지 않음
        if (!RecommendWatchActive || IsMacroRunning || PopupManager.IsOpen || A_IsSuspended || RecommendWatchStartTick != st0)
            return
        StopRecommendWatcher()
        ShowRecommendMenu()
    }
}

ShowRecommendMenu() {
    global TargetChromeHwnd, RecShownTick

    ; F2 수동 호출로 메뉴를 띄운 경우에도 감시 중지 (감시가 계속 돌면 추천 선택 후 열린 이력셋 팝업을
    ;  추천 메뉴로 다시 덮어써, F1 입력 시 체크박스를 다시 클릭하는 오입력이 생길 수 있음)
    StopRecommendWatcher()
    ; 감시와 작업 정리 뒤 타이머가 겹쳐 두 번 불려도 이미 떠 있는 메뉴를 다시 그리지 않게 (추천 창 처리 시각도 다시 적지 않음)
    if PopupManager.IsActive("recommend")
        return
    RecShownTick := A_TickCount   ; 추천 창이 처리 단계로 넘어감 (F3가 '곧 뜰 추천 창' 확인을 생략하는 근거 / #105 같은 계약 생략 판정)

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
        onCancel: (*) => Tip("❌ [추천] 취소", 1000),   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
        rows: [
            { key: "F1", text: "[F1]  1번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(1) },
            { key: "F2", text: "[F2]  2번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(2) },
            { key: "F3", text: "[F3]  3번 추천 상담유형 선택", fontOpt: "s10 bold", action: (*) => ProcessRecommendSelect(3) },
            { key: "F4", text: "[F4]  선택안함 (무상 ➔ 처리내용 직행)", fontOpt: "s10 bold", color: "FFD54F", stepY: 32, action: (*) => ProcessRecommendSelect(4) },
            { text: KeyText("선택 시: (유형체크) ➔ 무상선택 ➔ 처리내용 포커스 ➔ 이력셋(F4) 실행"), fontOpt: "s9 norm", color: "81C784", align: "Center", stepY: 22 }
        ]
    })
    ; (0.12.0 사용자 '추천메뉴 저절로닫기는 삭제': 7.3.0 StartRecMenuAutoClose 부르기를 뺌 - 추천 창이 닫혀도 메뉴는 Esc·고르기 전까지 남음, 아래 RecDialogGone 뒤 주석)
}

; ==========================================================
; [추천 창 없음 판정] 7.3.0 점검 recmenu-1·sweep-2 - 추천 선택(ProcessRecommendSelect 맨 앞)이 씀 (0.12.0: 함께 쓰던 추천 메뉴 저절로 닫기는 뺌 - 사용자 2026-11-10)
;  - 화면 읽기는 크롬 창의 앞 탭만 읽음 -> 앞 탭이 CSMS 등 다른 탭이면 추천 창이 있어도 '없음'으로 읽힘
;    -> 앞 탭이 세일즈포스 상담 화면이라고 볼 수 있을 때만 판정: 창 제목에 'CSMS'가 없고 'Salesforce' 또는 '콜센터'가 있음
;       (상담 창 찾기 GetTargetChromeHwnd와 같은 낱말 - 업무 PC 사용자 확인 2026-10-27: 상담 탭이 앞이면 창 제목에 'Salesforce'가 들어 있음
;        / 맞지 않으면 늘 '판정 못 함'이라 예전처럼 진행 - 로그 'REC  추천 창 없음 판정 못 함 (…)')
;  - 최소화된 창은 판정하지 않음 (대화상자가 '화면 밖'으로 읽혀 없는 것으로 보일 수 있음)
;  - 읽는 곳: '상담 결과 추천' 대화상자만 (FlowScan.ScanRecommendApply(hwnd, false) - 가벼움)
;  - 반환: 1 = 추천 창 없음이 확실 / 0 = 추천 창 있음 / -1 = 판정 못 함
;  - why (점검 fix-2): 판정 못 한 이유 - 고정 낱말만 ('최소화' / '창 제목: CSMS 있음' / '창 제목: Salesforce·콜센터 낱말 없음' / '화면 읽기 실패') - 제목 글자 자체는 넣지 않음
RecDialogGone(hwnd, &why := "") {
    why := ""
    mm := 0, t := ""
    try mm := WinGetMinMax("ahk_id " hwnd)
    try t := WinGetTitle("ahk_id " hwnd)
    why := (mm == -1) ? "최소화" : InStr(t, "CSMS") ? "창 제목: CSMS 있음" : !(InStr(t, "Salesforce") || InStr(t, "콜센터")) ? "창 제목: Salesforce·콜센터 낱말 없음" : ""
    if (why != "")
        return -1
    a := FlowScan.ScanRecommendApply(hwnd, false)
    if (!a.ok)
        why := "화면 읽기 실패"
    return !a.ok ? -1 : a.open ? 0 : 1
}

; (0.12.0 사용자 2026-11-10 '추천메뉴 저절로닫기는 삭제': 7.3.0 [추천 메뉴 저절로 닫기] StartRecMenuAutoClose·RecMenuAutoCloseTick을 뺌 - 원문은 git v0.11.0)
;  - 하던 일: 추천 메뉴가 떠 있는 동안 0.5초마다 '상담 결과 추천' 대화상자를 읽어 연달아 2번 없으면 메뉴를 닫음
;  - 지금: 추천 창이 사라져도 추천 메뉴는 Esc·고르기 전까지 남음 / 남은 메뉴에서 고른 키는 ProcessRecommendSelect 맨 앞 [추천 창 없음]이 받음
;    (추천 창 없음이 확실하면 [F4] 이력셋 팝업·[F1]~[F3] 메뉴만 닫음 - 멈추지 않음 / 판정 못 함이면 상담 창을 앞으로 가져와 '처리내용' 칸을 찾고,
;     못 찾으면 아무것도 누르기 전에 '추천 창 처리내용 칸 못 찾음'으로 멈춤 - 배경 상담 화면의 같은 이름 칸은 '유/무상' 라디오 그룹이 없어 고르지 않음, ModalBodyOf)
;  - 메뉴가 남은 동안은 선택 팝업이 열린 것이라 콜대기 감시가 통화 고객정보 기록을 미룸 (메뉴가 닫히면 아직 통화중일 때 기록 - WatchSoftphoneCall busy)

; ==========================================================
; [상담 결과 추천 선택] 추천 메뉴 F1~F3(추천 n번)·F4(선택 안 함)
;  - 읽는 곳: 상담 결과 추천 창(체크 칸 행·'유/무상'의 '무상' 라디오·'처리내용' 칸)
;  - 하는 일: (n번 행 체크 -> 체크 확인) -> '무상' -> 선택 확인(#121) -> '처리내용' 커서(D1) -> 이력셋 팝업
;  - 대기: 창 요소 2초·체크 확인 2초+1초·'무상' 확인 1초·커서 1초 (모두 x 대기배율)
;  - v7 (2026-10-23, design_f2 6.2): 멈춤은 RecStop 한 길 (기록·오류 파일·안내) / '무상' 라벨 대체·늦은 재확인 타이머 뺌(#121·w143)
;  - 7.3.0 (사용자 2026-10-27): 맨 앞에서 추천 창이 아예 없으면 멈추지 않음 ([F4] -> 이력셋 팝업 / [F1]~[F3] -> 메뉴만 닫고 툴팁) - 아래 [추천 창 없음]
; ==========================================================
ProcessRecommendSelect(choice) {
    global IsMacroRunning
    PopupManager.Close()
    if !CanStartMacro()   ; 다른 자동화 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return
    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd) {   ; 시작 전 거절 (지금 그대로 - 오류 파일 없음)
        Tip("⚠️ [추천] 메인 상담창 없음 - Alt+Q로 등록", 2000, , false)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27 - 이 함수의 툴팁 5개)
        return
    }
    ; 창 활성화·화면 스캔부터 실행 중으로 표시 (F키 흡수 / Esc 비상 중지 / 통화 감지 F1 끼어들기 차단)
    BeginMacro("상담결과 추천 선택")
    freeMissing := false, ok := false
    try {
        ; [추천 창 없음] 7.3.0 (사용자 2026-10-27): 창을 앞으로 가져오기 전에 '상담 결과 추천' 대화상자만 읽어(ScanRecommendApply - 가벼움)
        ;  읽기는 됐는데 추천 창이 없으면 오류로 멈추지 않음 - [F4]는 이력셋 팝업을 바로 엶 / [F1]~[F3]은 메뉴만 닫고 툴팁 (오류 파일 없음, 로그 한 줄)
        ;  - 배경: 업무 PC 7.1.5 - 남아 있던 추천 메뉴에 사용자가 이력셋을 열려고 누른 F4가 들어가 '추천 창 처리내용 칸 못 찾음'으로 멈춤
        ;  - 판정 못 함(RecDialogGone -1: 앞 탭이 상담 화면이 아님·읽기 실패)은 지금처럼 진행 (창을 앞으로 가져와 추천 창 칸을 찾음 - 점검 recmenu-1)
        ;  - 창을 앞으로 가져오기 전이라 [F4] 이력셋 팝업은 사용자가 보던 창에 붙임 (평소 F4와 같음)
        ;  - 상담 창이 최소화돼 있었으면 창을 앞으로 가져온 뒤 한 번 더 확인 (최소화된 창은 판정하지 않으므로 - 점검 sweep-2)
        ;  - 판정 못 함이면 이유를 로그 한 줄 (고정 낱말 - 점검 fix-2 / 최소화는 앞으로 가져온 뒤의 판정으로 한 줄)
        F2Step("추천 창 확인")
        mm := 0, why := ""
        try mm := WinGetMinMax("ahk_id " chromeHwnd)
        g := RecDialogGone(chromeHwnd, &why)
        if (g == 1) {
            RecNoDialogEnd(choice)
            return
        }
        if (g == -1 && mm != -1)
            Log("REC  추천 창 없음 판정 못 함 (" why ")")
        F2Step("세일즈포스 창 열기")
        if !ActivateWin(chromeHwnd, 2) {
            RecStop("세일즈포스 창 활성화 실패")
            return
        }
        if (mm == -1) {
            F2Step("추천 창 확인")
            g := RecDialogGone(chromeHwnd, &why)
            if (g == 1) {
                RecNoDialogEnd(choice)
                return
            }
            if (g == -1)
                Log("REC  추천 창 없음 판정 못 함 (" why ")")
        }
        ; [순수 UIA 스캔] 체크 칸 열(divTableTRColForGeneralD-No), '유/무상' 라디오 그룹, '처리내용' 칸
        ;  - 고른 번호(1~3)의 추천 행까지 보일 때까지 대기 (보이는 즉시 진행, 최대 2초 x 대기배율 - 추천이 고른 번호보다 적어도 끝나도록)
        F2Step("추천 창 읽기")
        need := (choice >= 1 && choice <= 3) ? choice : 0
        modal := 0
        Ready() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.rowCells.Length >= need)
        WaitUntil(Ready, WaitMs(2000), 100, 2)
        if (!IsObject(modal) || !modal.bodyEdit) {
            RecStop("추천 창 '처리내용' 칸 못 찾음", "", [50004, 50026])
            return
        }

        ; 1) 추천 n번 유형 체크 - 고른 행이 화면 밖(추천 창 스크롤로 가려짐)이거나 못 찾았으면 클릭 없이 멈춤
        ;    (v5의 '1행 + 40px 간격' 추정 클릭은 v6에서 뺌 / 행을 못 잡으면 유형 체크를 조용히 건너뛰던 것도 v6에서 멈춤으로)
        ;  - [#123 두기 - 체크 반영 확인] (업무 PC 2차 시험에서 추천 체크가 안 된 채 진행된 실측): 새로 읽은 그 행이 '체크 안 됨(0)'이면
        ;    최대 1초(x 대기배율) 더 확인 -> 그래도 0이면 멈춤 / 상태를 읽지 못하면(-1) 로그만 남기고 진행
        ;  - 누르기 전에 이미 체크돼 있었으면 누른 결과 체크가 풀림(0) -> 같은 방식으로 멈춤
        if (need) {
            F2Step("추천 " need "번 유형 체크")
            row := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
            if (!row || row.off) {
                RecStop("추천 " need "번 행 못 찾음 (잡힌 행 " modal.rowCells.Length "개)", "추천 창에서 유형 직접 고른 뒤 무상·처리내용 입력, 이력셋은 F4", [50029])
                return
            }
            ; [손으로 고친 유형] 7.7.1 F2 점검 rec1·rec2 (사용자 2026-10-30 '손으로 고친 곳은 넘기고 다른 스텝 진행'):
            ;  추천 창이 처음 뜰 때 유형 체크는 모두 비어 있음(사용자 확인) -> 이미 체크된 행이 있으면 손으로 고른 것으로 보고 유형 체크를 건너뜀
            ;  (고른 행이 이미 체크돼 있으면 누르면 풀리므로 그때도 건너뜀 - 예전: 눌러서 풀린 뒤 멈춤)
            rowBefore := -1, checkedN := 0                ; 누르기 전 그 행 체크 상태 (1 체크 / 0 아님 / -1 판정 불가)
            for i, rc in modal.rowCells {
                cs := UIAHelper.InnerCheckState(rc)
                if (i == need)
                    rowBefore := cs
                if (cs == 1)
                    checkedN += 1
            }
            if (checkedN > 0)
                Log("REC  유형이 이미 체크돼 있음(" ((rowBefore == 1) ? need "번" : "다른 행") ") -> 유형 체크 건너뜀 (손으로 고른 것으로 봄)")
        }
        if (need && checkedN == 0) {
            Tip("🚀 [추천] 입력 중...", 0)   ; (0.6.0 UI/UX: 단계 이름은 로그에 - 진행 안내 하나로)
            if !SafeClick(row, 60)                       ; 체크 칸 -> 안의 체크박스에 동작 (UIAHelper.ClickElement - InnerTarget, 점은 행 가운데 - 7.0.3 정리: 기본값과 같은 점 인자를 뺌)
                return
            ; 체크 뒤 추천 창이 다시 그려질 수 있으므로 무상·처리내용은 새 스캔 요소로 누름 (보이는 즉시 진행, 최대 2초 x 대기배율)
            if !WaitUntil(() => (modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit, WaitMs(2000), 50, 1) {
                RecStop("유형 체크 뒤 추천 창 다시 못 찾음", "무상·처리내용은 직접 입력, 이력셋은 F4", [50004])
                return
            }
            RowCheckNow() {
                r2 := (modal.rowCells.Length >= need) ? modal.rowCells[need] : 0
                return r2 ? UIAHelper.InnerCheckState(r2) : -1
            }
            rowAfter := RowCheckNow()
            if (rowAfter == 0)
                WaitUntil(() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && (rowAfter := RowCheckNow()) != 0), WaitMs(1000), 100, 2)
            if (rowAfter == 0) {
                RecStop("추천 " need "번 유형 체크 " (rowBefore == 1 ? "풀림" : "반영 안 됨"), "추천 창에서 유형 체크 확인 뒤 무상·처리내용 입력, 이력셋은 F4", [50029])
                return
            }
            if (rowAfter == -1)
                Log("REC  추천 " need "번 체크 상태 판정 불가 -> 진행")   ; #123 두기 (판정 불가면 지금처럼 진행)
        }

        ; 2) '무상' - #121 (2026-10-23 결정 '확인 후 멈춤'): 모달 '유/무상' 그룹 안의 라디오만 누름 (라벨 대체 뺌)
        ;    누른 뒤 선택 상태 1을 1초(x 대기배율) 확인 -> 안 되면 기록하고 멈춤 (이력셋 팝업 안 띄움 - w143: 팝업 뒤 0.5초 x 3 재확인 대신 팝업 전에)
        ;    (백그라운드 클릭 2026-10-22: 찾아 둔 요소에 바로 동작을 보내므로 SLDS가 1x1로 숨긴 라디오 input도 그대로 누를 수 있음)
        ;    (v5의 '유/무상 그룹 x+145' 추정 클릭은 v6에서 뺌 - 과거 16px 어긋남으로 '1개월이내' 오선택 기록 있음)
        ;  - 짐작 (design_f2 12장 R4·실측 M10): 업무 PC에서 '무상' 선택 상태가 -1(판정 불가)로만 읽히면 매번 멈춤 -> 오류 파일로 확인
        ;  - 라디오를 못 찾으면 누르지 않고 진행 -> 이력셋 팝업 뒤 안내 (w144 - 지금 동작 그대로)
        F2Step("'무상' 선택")
        ;  - 7.7.1 F2 점검 rec1 (사용자 2026-10-30): 이미 '무상'이면 누르지 않음 / 같은 그룹의 다른 값(유상)이 골라져 있으면 손으로 고른 것으로 보고 건너뜀
        ;    (처음 뜰 때 유/무상은 둘 다 비어 있음 - 사용자 확인 / ScanRecommendModal.otherPicked)
        if (modal.freeRadio && modal.freeRadio.selected == 1)
            Log("REC  '무상' 이미 골라져 있음 -> 누르지 않음")
        else if (OptGet(modal, "otherPicked", false))
            Log("REC  유/무상이 이미 다른 값으로 골라져 있음 -> '무상' 건너뜀 (손으로 고른 것으로 봄)")
        else if (modal.freeRadio) {
            Tip("🚀 [추천] 입력 중...", 0)
            if !SafeClick(modal.freeRadio, 60)   ; w142 (신호 대기로): 120 -> 60 (바로 뒤 선택 확인이 신호)
                return
            freeSt := -1   ; 처리내용 칸도 이 새 스캔 것으로 누름
            if !WaitUntil(() => ((modal := FlowScan.ScanRecommendModal(chromeHwnd)).bodyEdit && modal.freeRadio && (freeSt := modal.freeRadio.selected) == 1), WaitMs(1000), 100, 2) {
                RecStop("'무상' 선택 확인 안 됨 (선택 상태 " freeSt ")", "추천 창에서 '무상' 확인 뒤 처리내용 입력, 이력셋은 F4", [50013, 50026])
                return
            }
        } else {
            freeMissing := true
            Log("REC  '무상' 라디오 못 찾음 -> 누르지 않음 (이력셋 팝업 뒤 안내)")
            ; [점검 C3 2026-10-24] v6의 후보 기록(LogNearMiss) 대신 '확인 안 됨' 기록(WARN 오류 파일 - 그 순간 라디오·그룹 요소 정보)
            ;  - 멈추지는 않음 (w144 - 누르지 않고 진행해 이력셋 팝업 뒤 안내) / 왜 못 찾았는지 고칠 자료를 남김
            StopRecord("'무상' 라디오 못 찾음 - 누르지 않음", { kind: "WARN", els: { hwnd: chromeHwnd, cts: [50013, 50026] } })   ;@실사용 빼기 - (7.4.0: 파일 이름은 안내에 안 씀)
        }

        ; 3) '처리내용' 커서 - D1: '처리내용'으로 확인될 때만 이력셋 팝업 (결정 d1 - 예전: 판정 불가면 띄움)
        ;  - 기대값은 이름만 (v6가 이름만 보던 칸 - wantCt 0, design_review B4) / 최대 1초 x 대기배율 / 값은 읽지 않음
        ;  - 한계(v6와 같음): 추천 창 뒤 상담 화면에도 같은 이름 칸이 있어 이름·종류만으로는 어느 칸인지 가르지 못함
        F2Step("처리내용 커서")
        Tip("🚀 [추천] 입력 중...", 0)
        if !SafeClick(modal.bodyEdit, 60)   ; 입력칸 -> 커서 넣기 (UIAHelper.ClickElement)
            return
        fi := ""
        if ((fr := WaitFocus("처리내용", 0, &fi)) != 1) {
            RecStop("처리내용 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ") - 이력셋 팝업 안 띄움", "처리내용 칸 클릭 뒤 F4로 이력셋", [50004], true)
            return
        }
        ok := true
        ToolTip()
        if HudStatusOn()   ; (0.6.0 상태 줄: 상태 줄의 '🚀 [추천] 입력 중...'도 지움 - 바탕 안내 표시(TipBg.shown)는 예전처럼 그대로)
            HudStatusRest()
    } finally {
        ; 성공이면 완료 ('무상'을 못 찾아 누르지 않았으면 '완료(무상 못 찾음)') / 멈춤 도우미를 거치지 않은 끝이면 그래도 기록
        if (IsMacroRunning) {
            if (ok)
                EndMacro(freeMissing ? "완료(무상 못 찾음)" : "완료")
            else
                RecStop("안내 없이 끝남")
        }
    }
    if (!ok)
        return
    ShowHistoryMenu()   ; 4) 처리내용에 이력셋 팝업
    if (freeMissing)    ; w144 (신호 대기로): 팝업이 뜬 뒤 바로 (예전 0.3초 타이머) / 7.4.0 툴팁 간소화(사용자 2026-10-27): 한 줄, 기록 파일 이름은 뺌
        Tip("⚠️ [추천] '무상' 못 찾음 - 직접 선택", 4000)
}

; [추천 창 없음 끝내기] 7.3.0 (사용자 2026-10-27) - ProcessRecommendSelect가 추천 창이 없다고 확실히 본 때 (멈추지 않음, 오류 파일 없음)
;  - [F4]: 작업을 끝내고 이력셋 팝업 (팝업이 뜰 때 누르고 있던 F4는 뗄 때까지 선택으로 쓰지 않음 - PopupManager HeldKeys)
;  - [F1]~[F3]: 고른 키를 뗄 때까지 작업 중으로 기다린 뒤 끝내고 툴팁 (점검 sweep-1 - 키 자동 반복이 전역 F1~F3 작업을 시작하지 않게,
;    작업 중이면 F1~F3은 '진행 중'으로 막힘 - 변수 팝업 빈 변수 안내(WaitSelectKeysUpAbsorb)와 같은 처리)
RecNoDialogEnd(choice) {
    Log("REC  추천 창 없음 -> " ((choice == 4) ? "[F4] 이력셋 팝업을 엶" : "[F" choice "] 추천 메뉴만 닫음") " (멈추지 않음)")
    if (choice == 4) {
        EndMacro("넘김 - 추천 창 없음(이력셋 팝업)")
        ShowHistoryMenu()
        return
    }
    WaitSelectKeysUp()
    EndMacro("완료(추천 창 없음 - 메뉴만 닫음)")
    Tip("ℹ️ [추천] 추천 창 없음 - 메뉴만 닫음", 2000)   ; 7.4.0 툴팁 간소화 (사용자 2026-10-27)
}

; [추천 선택 멈춤] 공통 멈춤 도우미 한 길 (F2와 달리 클립보드 백업이 없어 정리할 것 없음 - design_review B1)
;  - reason: 고정 문구 (행 수 등 숫자만) / cts·focus: 오류 파일 요소 정보 (F2Stop과 같음)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 화면 안내는 툴팁 한 줄 '⚠️ [추천] 멈춤 (로그 확인)' -> 안내 문구(tip)·시간(ms) 인자를 뺌
;  - todo (7.4.0 점검 tips-1): 직접 할 일 -> 로그 'TODO [추천] …' (비우면 '추천 창에서 유형·무상·처리내용은 직접, 이력셋은 F4')
RecStop(reason, todo := "", cts := 0, focus := false) {
    global IsMacroRunning
    if (!IsMacroRunning)
        return
    StopMacro(reason, { todo: (todo != "") ? todo : "추천 창에서 유형·무상·처리내용은 직접, 이력셋은 F4"
        , els: { hwnd: GetTargetChromeHwnd(), cts: (cts ? cts : 0), focus: focus } })
}

; ==========================================================
; [서랍 목록 기준 스캔] 검색·클릭 직전 목록(갱신 판정 기준) - 스캔 실패와 '빈 목록' 구분
;  - 스캔이 실패하면 다시 스캔 (성공하는 즉시 진행, 최대 1.5초 x 대기배율·2회 이상) -> 끝내 실패하면 0 (호출부가 멈춤 - 이유가 대신해 실패 로그는 뺌)
;    (예전: 스캔 1회 실패 = 빈 목록 "0:" 기준 -> 화면에 남아 있던 직전 고객 목록도 '갱신됨'으로 채택될 수 있었음 - #128 두기)
;  - allSel = true: [6.3.0] 모든 행의 선택 상태도 읽음 (그 목록에서 선택된 행 수 -> WaitDrawerTreeItem selBefore - '선택이 풀리면 새 목록' 판정용)
;  - 반환: 목록 배열(빈 목록 포함) / 0 = 스캔 실패
; ==========================================================
ScanTreeBaseline(chromeHwnd, col, drawerLeftX, treeMinY, allSel := false) {
    items := []
    ok := WaitUntil(() => ((items := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, allSel ? -1 : 0)), FlowScan.lastScanOk), WaitMs(1500), 50, 2)
    return ok ? items : 0
}

; ==========================================================
; [목록 행 선택 확인] 행을 누른 뒤 그 행이 '선택됨'이 됐는지 (1.5초 x 대기배율)
;  - 업무 PC 실측: 서랍 목록 3열 항목도 선택 상태(aria-selected)를 노출 (직전에 고른 항목 selected=true)
;  - c114 두기(실측 뒤 정함 - M3): '선택 안 됨(0)'이 한도까지 계속되면 새로 읽은 같은 행을 1번 더 누름 (트리 행은 다시 눌러도 선택이 풀리지 않음)
;  - w137 빼기: 판정 불가(-1)·행 바뀜(-2)일 때 채우던 고정 대기를 뺌 -> 호출부가 정함 (제품(중)·(소): 진행 / 증상: [저장] 전 멈춤 D2·D3)
;  - 스캔 실패는 판정 보류 (다시 누르지 않음)
;  - 0.0.2 (사용자 2026-11-02 '다시 읽어 같은 행이면 누름'): 누르기 직전(첫 누름·1회 다시 누름 둘 다) 누를 행이 아직 화면에 있는지 봄
;    -> 목록이 다시 그려져 사라졌으면 같은 열을 한 번 다시 읽어 같은 번호·같은 이름 행을 누름 (TreeRowForClick - 자세한 것은 그 함수 머리)
;  - 반환: 1 선택 확인 / 0 다시 눌러도 선택 안 됨 / -1 판정 불가 / -2 행 이름이 바뀜 / -3 클릭 거부
;          -4 추천 창이 서랍을 덮음 (누른 뒤 확인하는 동안 / 0.0.2: 사라진 행을 다시 읽는 동안 - 그때는 누르지 않음)
;  - redo (0.2.1 점검 drawer-1, 넘기지 않아도 됨): 참 = 누를 행을 다시 읽은 새 행으로 바꿨거나(TreeRowForClick) 1회 다시 누름
;    -> F2 제품(중): 그 누름 앞뒤의 다시 그리기가 제품(소) '사라짐' 신호를 미리 켤 수 있어 부르는 쪽이 '사라짐 바로 인정'을 끔
; ==========================================================
ClickTreeItemVerified(chromeHwnd, col, idx, item, drawerLeftX, treeMinY, &redo := 0) {
    global IsMacroRunning
    redo := false
    ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: 누르기 전 추천 창 확인을 뺌 - 부르는 3곳이 바로 앞에서 같은 스캔 결과로 RecModalBlocks를 봄)
    if !(target := TreeRowForClick(chromeHwnd, col, idx, item, item, drawerLeftX, treeMinY))
        return -4                     ; 0.0.2: 사라진 행을 다시 읽는 동안 추천 창이 서랍을 덮음 -> 누르지 않음
    if (target != item)
        redo := true                  ; 0.2.1 점검 drawer-1: 다시 읽은 새 행을 누름 (목록이 누르기 직전 다시 그려짐)
    if !SafeClick(target, 60)         ; 클릭 뒤 고정 대기는 짧게 (아래에서 선택 상태가 바뀐 것을 확인하며 기다림)
        return -3
    st := "", fresh := 0
    Check() {
        rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, idx)   ; 확인할 행만 선택 상태 계산
        if (!FlowScan.lastScanOk)
            return 0                                     ; 스캔 실패: 판정 보류 (st 그대로)
        same := (rows.Length >= idx && rows[idx].name == item.name)
        if (same)
            fresh := rows[idx]                           ; 방금 새로 읽은 같은 행 (다시 누를 때 이 요소로 - 목록이 다시 그려져 옛 요소가 사라진 경우 대비)
        st := same ? rows[idx].selected : -2
        return (st == 1 || st == -1) ? 1 : 0             ; 0(선택 안 됨)·-2(행 바뀜)는 한도까지 다시 봄
    }
    WaitUntil(Check, WaitMs(1500), 50, 2)
    if (FlowScan.recModalSeen)        ; 확인하는 동안 추천 창이 떠서 서랍을 덮음 -> 다시 누르지 않음 (첫 클릭이 추천 창에 들어갔을 수 있음)
        return -4
    if (st == 0 && IsMacroRunning) {
        Log("UIA  목록 행 선택 미반영 -> 1회 다시 누름 (" col "열 " idx "번)")   ; M3 실측용으로 남김
        redo := true                  ; 0.2.1 점검 drawer-1
        again := fresh ? fresh : item
        if !(again := TreeRowForClick(chromeHwnd, col, idx, again, item, drawerLeftX, treeMinY))
            return -4                 ; 0.0.2: 다시 읽는 동안 추천 창이 서랍을 덮음 -> 누르지 않음
        if !SafeClick(again, 60)      ; w138 (신호 대기로): 120 -> 60 (바로 뒤 선택 상태 대기가 신호)
            return -3
        st := ""
        WaitUntil(Check, WaitMs(1500), 50, 2)
    }
    if (st == "")
        st := -1
    if (st == -1 || st == -2)
        Log("UIA  목록 행 선택 확인 불가 (" ((st == -2) ? "행 이름이 바뀜" : "선택 상태를 읽을 수 없음") ") (" col "열 " idx "번)")
    else if (st == 0)
        Log("UIA  목록 행 선택 확인 안 됨 (다시 눌러도 선택 안 됨) (" col "열 " idx "번)")
    return st
}

; ==========================================================
; [누를 목록 행 고르기] 0.0.2 (사용자 2026-11-02 '다시 읽어 같은 행이면 누름') - ClickTreeItemVerified가 누르기 직전마다 부름
;  (+ 제품(중) 부르는 곳이 제품(소) 기준을 읽은 뒤 제품(중) 행이 사라졌을 때 - 검증 f-1, ProcessStep3_Salesforce)
;  - 업무 PC 보고 (HK 0.0.1, 2026-11-02): 같은 제품 연속 상담에서 2열 행을 찾은 뒤 다음 열 기준 목록을 읽는 약 0.1초 사이에
;    목록이 한 번 더 다시 그려져, 찾아 둔 행 요소가 사라짐 -> SafeClick이 누르지 않고 '찾아 둔 요소가 화면에서 사라짐 (다시 그려짐)'으로 멈춤
;  - target(이번에 누르려던 행)이 아직 있으면 그대로 돌려줌 (TreeElGone - SafeClick 안의 판정과 같음)
;  - 사라졌으면 같은 열을 한 번 다시 읽어 '같은 번호(idx) + 같은 이름(want.name)' 행이 있을 때만 그 새 행을 돌려줌
;    · 다시 읽기는 선택 상태를 계산하지 않음 (검증 f-2 2026-11-02: 읽는 시간을 줄여 다시 그려지는 틈을 줄임 - 선택 확인은 누른 뒤 Check가 따로 함)
;    · 짐작: 다시 그려진 목록에서 번호와 이름이 둘 다 같으면 같은 항목 (둘 중 하나만 같으면 인정하지 않음)
;    · c13('사라진 요소를 같은 자리(좌표)에서 다시 찾기'를 뺌 - 좌표 판정이 엉뚱한 요소를 고름)과 다름: 좌표가 아니라 목록을 다시 읽어 번호·이름으로 찾음
;    · 다시 읽기 실패·행 수 모자람·이름 다름이면 로그 한 줄(이유 - 행 수만) 뒤 target 그대로 -> SafeClick이 지금처럼 '다시 그려짐'으로 멈춤 (멈춤 길은 그대로)
;    · 다시 찾기는 누름마다 한 번만 (새로 읽은 행마저 사라졌으면 SafeClick이 멈춤 - 되풀이 없음)
;  - want: 이름을 맞출 처음 행 (ClickTreeItemVerified의 item) / target: 첫 누름 = item, 다시 누름 = 선택 확인 중 새로 읽은 행
;  - 로그에는 열·번호·행 수만 (행 이름은 남기지 않음 - 같은 함수의 다른 'UIA  목록 행' 줄과 같음)
;  - 반환: 누를 행 / 0 = 다시 읽는 동안 추천 창이 서랍을 덮음 (누르지 않음 - 호출부가 -4)
; ==========================================================
TreeRowForClick(chromeHwnd, col, idx, target, want, drawerLeftX, treeMinY) {
    if !TreeElGone(target)
        return target
    rows := FlowScan.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, treeMinY, 0)   ; 선택 상태 계산 안 함 (f-2)
    if (FlowScan.recModalSeen) {
        Log("UIA  목록 행이 다시 그려짐 -> 다시 읽는 동안 추천 창이 서랍을 덮음 -> 누르지 않음 (" col "열 " idx "번)")
        return 0
    }
    if (!FlowScan.lastScanOk)
        why := "다시 읽기 실패"
    else if (rows.Length < idx)
        why := "다시 읽은 목록 " rows.Length "행" TreeCause()
    else if !(rows[idx].name == want.name)
        why := "다시 읽은 " idx "번 행 이름이 다름"
    else {
        Log("UIA  목록 행이 다시 그려짐 -> 다시 읽은 같은 행을 누름 (" col "열 " idx "번)")
        return rows[idx]
    }
    Log("UIA  목록 행이 다시 그려짐 -> " why " -> 찾아 둔 요소로 누름 (" col "열 " idx "번)")
    return target
}

; [찾아 둔 요소 사라짐 확인] 0.0.2 (사용자 2026-11-02) - 요소의 지금 컨트롤 종류를 읽어 실패(0)면 사라짐 (UIA 호출 1번)
;  - SafeClick 안의 UIAHelper.ClickElement가 누르기 전에 보는 것과 같은 판정(get_CurrentControlType) -> 같은 판정을 누르기 전에 미리 봄
;  - el.CT(UIAHelper.GetControlType)는 스캔 때 받아 둔 캐시 값을 먼저 읽음 -> 요소가 사라져도 값이 나와 이 판정에는 쓰지 않음
;  - 요소가 없는 대상(ref 없음)은 false (여기서 판정하지 않음 - SafeClick이 '찾아 둔 요소가 없음'으로 멈춤)
TreeElGone(t) {
    if !(IsObject(t) && t.HasOwnProp("ref") && IsObject(t.ref))
        return false
    ct := 0
    try ComCall(21, t.ref, "Int*", &ct)   ; get_CurrentControlType (요소가 사라졌으면 실패 -> 0)
    return !ct
}

; ==========================================================
; [추천 창 가림 확인] #125 두기 - 'AI 추천' 결과인 '상담 결과 추천' 창(웹 화면 전체를 덮는 대화상자)이 떠 있으면 그 아래 서랍·칸을 누르지 않고 멈춤
;  - 업무 PC 실측: 'AI 추천'을 누르고 약 6.7초 뒤 화면 전체 크기 대화상자로 뜸 -> 그 뒤의 서랍 클릭은 추천 창(유/무상 라디오 등)에 들어감
;    (평소 2부는 'AI 추천' 클릭 뒤 약 3.5초 만에 저장까지 끝나 해당 없음 / 전산이 느린 날, 또는 F2 전에 'AI 추천'을 직접 눌러 둔 경우)
;  - 판정은 바로 앞 서랍·목록 스캔이 함께 읽은 결과(FlowScan.recModalSeen) -> 추가 스캔 없음
;  - w141 (신호 대기로): 추천 메뉴는 표시(F2RecMenuPending)만 해 두고 1부·2부 finally 끝(F2AfterRun)에서 띄움 (예전 0.8초 타이머)
;  - 반환: true = 멈춤 (호출부는 바로 return)
;  - 7.4.0 툴팁 간소화 (사용자 2026-10-27): 1부·2부 안내 문구를 나누던 part2 인자를 뺌 (화면 안내는 툴팁 한 줄 '⚠️ [F2] 멈춤 (로그 확인)')
;    -> 7.4.0 점검 tips-1: 할 일 로그(TODO)는 작업 이름으로 1부('F2 다시')·2부('증상·[저장]은 직접')를 나눔
; ==========================================================
RecModalBlocks(stage) {
    global F2RecMenuPending, IsMacroRunning, MacroName
    if !FlowScan.recModalSeen
        return false
    if (IsMacroRunning)
        F2RecMenuPending := true
    F2Stop("상담 결과 추천 창이 떠 있어 '" stage "' 전에 멈춤", (InStr(MacroName, "2부") ? "추천 메뉴(F1~F4)로 추천 창 처리 뒤 증상·[저장]은 직접" : "추천 메뉴(F1~F4)로 추천 창 처리 뒤 F2 다시"), [50032])
    return true
}

; [작업 정리 뒤 추천 메뉴] F2AfterRun(w141)이 부름 - 그 사이 시작된 작업·열린 팝업(이력셋 등)은 바꾸지 않음 (추천 감시와 같은 기준)
;  - F8 일시정지 중에도 띄우지 않음 (팝업을 조작할 수 없음)
;  - 다른 팝업이 열려 있거나 일시정지 중이라 지금 못 띄우면 추천 창 감시로 넘김 (닫히거나 일시정지를 풀면 띄움, 추천대기초 한도)
;    (다른 작업이 진행 중이면 넘기지 않음 - F3 등은 감시를 일부러 끄므로 / 그때는 F2로 열면 됨)
ShowRecommendMenuIfIdle() {
    global IsMacroRunning
    if (IsMacroRunning)
        return
    ; 추천 메뉴가 이미 떠 있으면 아무것도 하지 않음 (감시를 다시 켜면 취소·처리 뒤 추천 메뉴가 또 떠서 체크박스를 다시 누를 수 있음)
    if PopupManager.IsActive("recommend")
        return
    if (PopupManager.IsOpen || A_IsSuspended) {
        StartRecommendWatcher()
        return
    }
    ShowRecommendMenu()
}

; ==========================================================
; [검색 도구 탭 전환 대기] tabKey: "prodTab"(제품검색) / "sympTab"(증상검색)
;  - 탭 선택 상태를 읽을 수 있으면 그 탭이 '선택됨(1)'이 될 때까지 대기 (timeoutMs - 호출부가 WaitMs(3000)로 대기배율을 곱해 넘김)
;  - w140 두기(실측 뒤 정함 - M6): 선택 상태를 읽을 수 없으면(-1) 클릭 후 350ms가 지난 뒤의 새 스캔을 사용 (350은 대기배율을 곱하지 않음 - design_review B6)
;  - c114 두기(실측 뒤 정함 - M3): 한도 안에 전환되지 않았고 마지막 스캔에서 그 탭이 '선택 안 됨(0)'으로 확실할 때만 탭을 한 번 더 누르고 다시 대기
;    (탭 선택은 다시 눌러도 결과가 같은 동작 / 선택 상태를 읽을 수 없거나 탭이 안 보이면 다시 누르지 않음 -> 선택된 탭을 건드리지 않음)
;  - 전환 확인 로그(선택상태 값)·재클릭·실패 로그는 남김 (M3·M6 판단 근거 - 결정 c118 note)
;  - 반환: 전환이 확인된 서랍 스캔 결과 / 끝내 전환이 확인되지 않으면 0 (호출부가 멈춤)
;  - (0.6.0 사용자 선택 H2-3 - 2026-11-07: 끝내 0일 때 0.5초 뒤 다시 읽어 보던 진단 로그 한 줄(DrawerTabFailDiag - 0.2.0)을 뺌 - 멈춤 동작·문구는 그대로)
;    · 전환 확인은 '탭 선택 1 + 서랍 안 Search 칸 1개' (Search 칸 평소 모양은 FlowScan.DrawerFromArray 아래 업무 PC 실측 2026-11-04 주석)
; ==========================================================
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 3000) {
    global IsMacroRunning
    last := 0
    IsSwitched() {
        last := FlowScan.ScanSearchToolDrawer(chromeHwnd, tabKey)   ; 확인 대상 탭의 선택 상태만 추가로 읽음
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
    if (IsMacroRunning && !FlowScan.recModalSeen && last && last.%tabKey% && last.%tabKey%.selected == 0) {   ; 추천 창이 서랍을 덮었으면 다시 누르지 않음
        Log("RETRY 검색 도구 탭 재클릭: " tabKey " (선택 안 됨 확인)")
        if SafeClick(last.%tabKey%, 60) {
            clickTick := A_TickCount
            if (r := WaitUntil(IsSwitched, timeoutMs, 50)) {
                Log("UIA  검색 도구 탭 전환 확인 (재클릭 뒤): " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
                return r
            }
        }
    }
    Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
    return 0
}

; ##########################################################
; ## [파트 8] F3 흐름: 발송업무 제목/내용 자동 입력
; ##########################################################

; [F3 제목 비교 정규화] 빈칸·줄바꿈 여럿을 빈칸 하나로 + 앞뒤 빈칸 지움 (순수 함수)
;  - 제목 입력 확인(F3Run)과 보내기 전 제목 확인(F3PressSend)이 같은 기준으로 비교 (비교 연산자는 각자 그대로)
;  - 0.6.0 전반 점검 D9 (사용자 2026-11-07 '추천대로'): 두 함수 안에 따로 있던 같은 식(TitleNorm·Norm)을 하나로
F3TitleNorm(t) => Trim(RegExReplace(t, "\s+", " "))

; ==========================================================
; [3번 기능 (F3)] 발송 문구 팝업 -> 처리결과 -> 발송업무 제목·내용 -> (보내기) (순수 UIA)
;  - 팝업: [F1] 기본 / [F2] 납부방법 변경 줄 포함 / [F3]·[F4] 같은 순서 + '보내기' + 발송 확인 뒤 변수삭제
;  - [F1]~[F4] 모두: 시작 때 상담 결과 추천 창이 떠 있으면 '적용'을 누르고 닫힘 확인 뒤 이어서 (7.1.4 - F3ApplyRecommend)
;  - [F3]·[F4]만: 발송업무 전에 상담 화면 '처리결과'를 [옵션] 처리결과 항목(기본 '기타_기타')으로 바꾸고 [저장] (6.3.0 - F3SetResult)
;    (7.1.3: '--없음--'·'재통화'·'응대중'일 때만 바꾸고 나머지는 그대로 두고 넘어감 / 7.1.4: [F1]·[F2]는 처리결과를 손대지 않음 - 사용자 2026-10-26
;     / '독촉'도 바꿀 값에 더함 - 사용자 2026-10-27)
;  - v7 (2026-10-23, design_f3 + design_review B1·B5·B13·B21): 멈춤은 모두 F3Stop(결과 객체) -> 끝 정리(F3Finish) -> 공통 멈춤 도우미(StopMacro)
;    / 실행 결과 3가지('완료' / '완료(확인 안 됨)' / '중단 - 이유', 결정 c157) / 측정 로그·좌표 잔재·탭 다시 누르기·시간 겹치기 뺌 (c152·c155·c159·c161)
; ==========================================================
ProcessStep4_SendMessage() {
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return
    ShowSendOptionMenu()
}

; 발송문구 본문 생성 (includePaymentChange := true 시 3번째 줄에 납부방법 변경 줄 삽입)
;  - 0.6.0 (사용자 2026-11-06): 본문의 {상담사}를 [옵션] 상담사(AgentName)로 / 납부방법 변경 줄은 [옵션] 납부방법줄 (SendPayLine - 기본 '{제품군} 납부방법 변경 완료 하였습니다.')
;    (상담사 이름이 비었는데 {상담사}가 있으면 F3Run이 이 함수 전에 멈춤 - SendAgentMissing)
BuildSendContentText(includePaymentChange := false) {
    global SendContentText, CurrentProductGroup, AgentName
    body := StrReplace(SendContentText, "{상담사}", AgentName)
    if (!includePaymentChange)
        return body

    paymentLine := StrReplace(SendPayLine(CurrentProductGroup), "{상담사}", AgentName)

    if (nlPos := InStr(body, "`n")) {
        firstLine := RTrim(SubStr(body, 1, nlPos - 1), "`r")
        restBody  := LTrim(SubStr(body, nlPos + 1), "`r`n")
        return firstLine "`n`n" paymentLine "`n`n" restBody
    }
    return body "`n`n" paymentLine
}

; [납부방법 변경 줄] 0.6.0 - [옵션] 납부방법줄의 {제품군}을 제품군으로 (제품군이 비면 그 자리와 붙은 빈칸을 지움 - 예전 '제품군 없으면 문구만'과 같음, 순수 함수 - t12)
SendPayLine(prod) {
    global PayLineText
    prod := Trim(prod)
    if (prod != "")
        return StrReplace(PayLineText, "{제품군}", prod)
    return Trim(RegExReplace(RegExReplace(PayLineText, "\s*\{제품군\}\s*", " "), " {2,}", " "))
}

; [발송 제목] 0.6.0 - 제목의 {상담사}를 이름으로
SendTitleFinal() {
    global SendTitleText, AgentName
    return StrReplace(SendTitleText, "{상담사}", AgentName)
}

; [상담사 이름 빠짐] 0.6.0 (사용자 2026-11-06 Q1 '입력 전에 멈추고 안내') - 이름이 비었는데 제목·본문·납부 줄에 {상담사}가 있으면 true
SendAgentMissing(includePaymentChange := false) {
    global SendTitleText, SendContentText, AgentName, PayLineText
    if (Trim(AgentName) != "")
        return false
    return (InStr(SendTitleText, "{상담사}") || InStr(SendContentText, "{상담사}") || (includePaymentChange && InStr(PayLineText, "{상담사}"))) ? true : false
}

; ==========================================================
; [F3 본체] 발송 문구 팝업 [F1]~[F4] 공통 (인자 모양은 그대로 - 팝업 행·단축키 호출부를 안 고치려고, design_f3 10장 9)
;  - includePaymentChange: 본문 첫 줄 뒤에 '제품군 납부방법 변경 완료 하였습니다.' 줄을 끼움 ([F2]·[F4])
;  - resetVars·pressSend: [F3]·[F4]는 둘 다 true (보내기 + 발송 확인 뒤 변수삭제) / [F1]·[F2]는 둘 다 false
;  - 순서: 시작 확인 -> 처리결과 -> 발송업무 칸 찾기 -> 제목 -> 내용 -> (보내기) -> 끝 정리
;  - 멈춤은 모두 F3Stop(...)으로 결과만 만들어 돌려주고, 끝 정리(F3Finish)가 클립보드를 되돌린 뒤
;    공통 멈춤 도우미(STOP 줄 -> 오류 파일 -> EndMacro '중단 - 이유' -> 안내)로 넘김 (CLAUDE.md '클립보드 복원 -> EndMacro -> 안내')
;  - BeginMacro를 맨 앞에서: 시작 확인 멈춤(설정 섞임·상담 창 없음)도 같은 멈춤 길로 (STOP 줄·오류 파일 - design_f3 10장 8)
; ==========================================================
ExecuteStep4_SendMessage(includePaymentChange := false, resetVars := false, pressSend := false) {
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return
    BeginMacro("F3 발송업무")
    ; st: 끝 정리가 쓸 상태 (clip = 원래 클립보드를 백업함 / paste = ^v 결과 ""(안 보냄)·1·0·-1
    ;     / warn = 끝 안내에 붙일 처리결과 경고 / recs = '확인 안 됨' 기록(멈춤 아님 - 오류 파일만))
    st := { clip: false, paste: "", warn: "", recs: [] }
    out := 0   ; 0으로 남으면 예외로 끝난 것 (전역 오류 처리가 finally보다 먼저 기록함)
    try {
        out := F3Run(st, includePaymentChange, resetVars, pressSend)
    } finally {
        F3Finish(st, out)
    }
}

; 멈춤 결과 하나 (stage: 단계 / why: 이유 - 코드 고정 문구·설정 이름·목록 값만, 고객 정보 없음 / done: 이미 끝난 일 / hint: 오류 파일 요소 정보 범위)
F3Stop(stage, why, done := "", hint := 0) {
    return { act: "stop", stage: stage, why: why, done: done, hint: hint }
}

; '확인 안 됨' 기록(rec.facts)용 - 판단한 순간의 결정 읽기 줄을 받아 둠 (점검 D2 2026-10-26)
;  - WARN 오류 파일은 흐름이 끝난 뒤 F3Finish가 씀 -> 그때의 마지막 화면 읽기·흐름 해석은 발송 단계 것이라 판단(처리결과 저장 확인 등)과 다름
;  - ErrDecisionLines([파트 0] - 마지막 화면 읽기 줄 + 흐름 해석 줄)를 그 자리에서 불러 둠 -> StopRecord opt.facts (기록 때 다시 만들지 않음)
F3Facts(hwnd) => { lines: ErrDecisionLines(hwnd), tick: A_TickCount }   ;@실사용 대신: F3Facts(hwnd) => 0

; 오류 파일의 '멈춘 순간 요소 정보' 범위 - 요소 종류 (design_review B23-3: 이름은 엔진 화면 라벨 목록 규칙(ScreenLabels - [옵션] 처리결과 이름 포함, Q2 답)으로)
;  + want: 그 단계에서 찾던 화면 라벨 이름 (2026-10-26 - 요소 정보 '찾던 것'에 이름마다 개수(0개까지)·짧은 줄 / 라벨 목록에 있는 이름만)
;    · 처리결과: 50017(로딩 표시 - 2026-10-26)도 읽음 / '저장'·'취소'(편집 아래 짝)·'처리결과'(콤보·목록·앞부분 라벨 줄)·'처리결과 편집'(연필)
;    · 추천적용: '적용' + 추천 창 대화상자('상담 결과 추천' - 앞부분 라벨) + '닫기'('적용' 뒤 알림 창의 단추 - 업무 PC 2026-10-26 스크린샷)
F3Hint(kind) {
    switch kind {
        case "처리결과":
            return { types: [50007, 50000, 50003, 50008, 50032, 50017], want: ["저장", "취소", "처리결과", "처리결과 편집"] }
        case "발송":
            return { types: [50004, 50019, 50033, 50032], want: ["발송업무", "제목", "내용"] }
        case "보내기":
            return { types: [50000, 50004, 50033, 50032], want: ["보내기", "제목", "내용"] }
        case "추천적용":   ; 7.1.4 추천 창 '적용' 단추·대화상자
            return { types: [50000, 50032], want: ["적용", "상담 결과 추천", "닫기"] }
    }
    return 0
}

; [F3 흐름] 반환: F3Stop(...) / { act: "handled" } (누르기를 못 해 SafeClick 쪽 멈춤 길(안내창 + 비상 중지)이 이미 정리함)
;          / { act: "done", sent, reset, unconfSend } (끝까지 감)
F3Run(st, includePaymentChange, resetVars, pressSend) {
    global Step4ClipBakText, Step4ClipBakAll, BgStopNote

    ; 0) 시작 확인 (크롬을 건드리기 전)
    ;  - (0.6.0 전반 점검 A1: 여기서 [발송문구]를 다시 읽던 일을 뺌 - 설정 창 [저장] 때 바로 다시 읽음)
    ;  - 0.6.0 (사용자 2026-11-06 Q1): 상담사 이름이 비었는데 발송문구에 {상담사}가 있으면 크롬을 건드리기 전에 멈춤 (이름이 빈 문자가 고객에게 가지 않게)
    ;    (예전 #149 '[발송문구]에 옵션 줄·코드 섞임' 멈춤은 뺌 - 설정 파일을 직접 고치지 않음)
    ;    · 0.6.0 점검 v60-l1 (사용자 2026-11-06 '안내창으로'): 이 멈춤만 안내창(box) - 툴팁 '(로그 확인)'만으로는 할 일을 알 수 없어서
    if SendAgentMissing(includePaymentChange) {
        r := F3Stop("시작", "상담사 이름이 비어 있음", "입력·보내기 안 함")
        r.box := true, r.todo := "물결 메뉴 [F9] 설정 창 > 동작 탭 > 상담사 이름에 넣어 주세요"
        return r
    }
    body := BuildSendContentText(includePaymentChange)
    title := SendTitleFinal()   ; 0.6.0 제목의 {상담사}도 이름으로
    ; [상담 창] 세일즈포스 전담 상담 창만 (다른 문서에 입력하지 않게) - 다시 요청하지 않음 (결정 c13), 앞에 나온 것이 확인돼야 진행
    hwnd := GetTargetChromeHwnd()
    if (!hwnd)
        return F3Stop("시작", "상담 창이 고정되지 않음 - Alt+Q로 먼저 고정")
    if !ActivateWin(hwnd)
        return F3Stop("시작", "상담 창을 앞으로 가져오지 못함")
    ; (v7 결정 c18·c159: 배율 점검과 '첫 클릭까지 80ms 채우기'(시간 겹치기)를 뺌 - 커서 확인(D1)이 신호)
    StopRecommendWatcher()   ; 발송업무 단계 -> 상담 결과 추천 창 감시 끔 (필요하면 F2로 추천 메뉴 수동 호출)

    ; [원래 클립보드 백업] 글자 + 전체(서식·이미지) - 끝 정리(F3Finish)·비상 중지가 되돌림 (백업한 경우에만 되돌림)
    Step4ClipBakText := A_Clipboard
    Step4ClipBakAll  := ClipboardAll()
    st.clip := true
    ReleaseModifiers(15)   ; 물리적 보조키 간섭 해제 대기

    ; 7.1.3 툴팁 간소화 (사용자 요청 2026-10-26): F3 진행 툴팁은 이것 하나 (처리결과·칸 찾기·보내기 단계마다 바꾸던 3개를 뺌)
    Tip("🚀 [F3] 발송업무 진행 중...", 0)

    ; 0-2) 상담 결과 추천 창이 떠 있으면 '적용'을 누르고 닫힘 확인 ([F1]~[F4] 모두 - 7.1.4 사용자 요청 2026-10-26, F3ApplyRecommend)
    ap := F3ApplyRecommend(hwnd)
    if (ap.act == "stop" || ap.act == "handled")
        return ap

    ; 1) 처리결과 ([옵션] 처리결과 항목으로 바꾸고 [저장] - 비우면 건너뜀)
    ;  - 7.1.4 (사용자 요청 2026-10-26): 팝업 [F3]·[F4](보내기 하는 쪽)만 - [F1]·[F2]는 처리결과를 손대지 않고 바로 발송업무로
    ;    (6.3.0의 '[F1]~[F4] 모두'를 바꿈)
    if (pressSend) {
        r := F3SetResult(hwnd)
        if (r.act == "stop" || r.act == "handled")
            return r
        st.warn .= r.warn
        if r.HasOwnProp("rec")
            st.recs.Push(r.rec)
    } else
        Log("F3   처리결과 단계 건너뜀 (팝업 [F1]·[F2] - 처리결과는 손대지 않음)")

    ; 2) 발송업무 '제목'·'내용' 칸 찾기 (화면 밖이면 끌어오기, 탭이 안 열렸으면 탭 누름)
    f := F3FindSendFields(hwnd)
    if (f.act != "ok")
        return f
    s := f.scan, hint := F3Hint("발송")

    ; 3) 제목: 칸 누름 -> 커서가 '제목' 편집칸(50004)으로 확인될 때만 지우고 입력 (D1 - design_review B4)
    ;  - 실사용판(2026-11-02 점검 text-4): 멈춤 이유에서 커서 요소 정보(fi - '커서 요소 종류 50004 / 이름 …' 개발용 값)를 뺌 (아래 '내용'도 같음)
    ;  - 클릭이 유실돼 커서가 다른 편집칸(대개 이력셋을 막 붙인 '처리내용')에 남아 있으면 ^a{Backspace}로 그 칸을 지우게 됨
    ;  - 다른 요소(0)·판정 불가(-1) 모두 키를 보내지 않고 멈춤 (예전: 판정 불가면 진행) / 최대 1초 x 대기배율
    if !SafeClick(s.titleEdit, 50)   ; 칸 가운데 (c161: '칸 왼쪽 +120' 좌표 잔재 뺌 - 요소에 바로 누름)
        return { act: "handled" }
    fi := ""
    if ((fr := WaitFocus("제목", 50004, &fi)) != 1)
        return F3Stop("제목 입력", "'제목' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") " - " fi ")", "", hint)   ;@실사용 대신: return F3Stop("제목 입력", "'제목' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ")", "", hint)
    ; 최적화 F3-1 (2026-10-24): 지움 뒤·제목 입력 뒤 쉼 50ms 2개를 뺌 (지움과 입력은 같은 키 입력 줄에 차례로 들어감 - SendMode Event·SetKeyDelay -1)
    Send("^a{Backspace}")
    SendText(title)   ; 클립보드를 쓰지 않는 유니코드 직접 입력
    ; [7.0.3 제목 반영 확인] 내용 칸 앞 추천 창 읽기를 빼면서(아래 4) 제목 입력 직후 바로 내용 칸으로 커서를 옮기게 됨
    ;  -> 크롬이 제목 글자를 다 받기 전에 커서가 옮겨지면 남은 글자가 내용 칸으로 가 ^a로 지워짐(제목 잘림, [F1]·[F2]는 보내기 전 제목 확인이 없음)
    ;  -> 커서 칸('제목') 값이 넣은 제목과 같아질 때까지 확인 (최대 1초 x 대기배율 - F2 계약번호 칸 값 확인과 같은 방식 / 값은 비교만, 남기지 않음)
    ;  (고친 부분 점검 rC-1 2026-10-26 - 빼기 전에는 사이의 추천 창 읽기(0.1~0.3초)가 순서를 지켜 줬음)
    titleName := "", titleVal := ""
    if !WaitUntil(() => (UIAHelper.GetFocused(&titleName, &titleVal, true) && titleName == "제목" && F3TitleNorm(titleVal) == F3TitleNorm(title)), WaitMs(1000), 30, 2)
        return F3Stop("제목 입력", "제목 입력 확인 안 됨 ('제목' 칸 값이 넣은 제목과 다름·못 읽음)", "제목 칸에 입력함 - 내용은 아직", hint)

    ; 4) 내용: 칸 누름 -> 커서 확인(D1) -> 지움 -> 빈 칸 확인(w165 신호) -> 클립보드 -> 붙여넣기 + 반영 확인
    ;  - [7.0.3 내용 칸 앞 추천 창 확인 뺌 - 사용자 결정 2026-10-26] (예전 #148·c160: 'AI 추천' 결과 창(약 6.7초 뒤)이 F3 도중 뜨면
    ;    내용 칸 클릭이 그 창에 들어감 -> 누르기 전에 확인하고 멈춤 / 7.0.2는 대화상자 이름만 보는 가벼운 확인)
    ;    -> 마우스·좌표로 누르던 때의 안전장치: 지금은 찾아 둔 '내용' 칸에 바로 누름이 가고(창이 덮어도 그 창으로 안 감),
    ;       키 전 커서 확인(WaitFocus '내용' - 이름 글자 그대로)이 추천 창 칸('처리내용')을 거르고, 지운 뒤 빈 칸 확인도 '내용' 칸만 봄
    ;    -> 추천 창이 커서를 가져가면 '내용 칸 커서 확인 안 됨'으로 키 없이 멈춤 (안내 문구만 다름) / F3 시작·'보내기' 전 추천 창 확인은 그대로
    BgStopNote := "제목은 입력됐습니다 (내용은 아직)"   ; 내용 칸 누르기를 못 하면 안내창의 '이미 끝난 일' (design_base 4.4 (9))
    ; 최적화 F3-1 (2026-10-24): 누른 뒤 쉼 50 -> 0 (바로 뒤 커서 확인(WaitFocus '내용')이 이름이 맞을 때까지 50ms마다 다시 읽음)
    ;  (누른 직후 다른 창이 앞에 나오면 SafeClick의 '포커스 잃음' 대신 아래 '내용 칸 커서 확인 안 됨'으로 멈출 수 있음 - 둘 다 키를 보내기 전에 멈춤)
    if !SafeClick(s.bodyEdit, 0)
        return { act: "handled" }
    if ((fr := WaitFocus("내용", 50004, &fi)) != 1)   ; 커서가 '제목' 칸에 남아 있으면 ^a{Backspace}가 방금 넣은 제목을 지움
        return F3Stop("내용 입력", "'내용' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") " - " fi ")", "제목만 입력됨", hint)   ;@실사용 대신: return F3Stop("내용 입력", "'내용' 칸 커서 확인 안 됨 (" ((fr == 0) ? "다른 요소" : "판정 불가") ")", "제목만 입력됨", hint)
    Send("^a{Backspace}")
    ; [w165 신호 대기로] 지운 내용 칸이 빈 것을 먼저 확인 (최대 1초 x 대기배율) -> 붙여넣기 확인(1)은 늘 새로 붙인 내용
    ;  -> 끝에서 기다리지 않고 클립보드를 되돌림 (Q10 답 (가): 처음부터 빈 칸이어도 늘 확인 - 단순 / 값은 판정에만 쓰고 남기지 않음)
    BodyEmpty() {
        n := "", v := "", ct := 0
        return UIAHelper.GetFocused(&n, &v, true, &ct) && ct == 50004 && n == "내용" && Trim(v, " `t`r`n") == ""
    }
    if !WaitUntil(BodyEmpty, WaitMs(1000), 50)
        return F3Stop("내용 입력", "'내용' 칸을 비운 것을 확인하지 못함", "제목만 입력됨", hint)
    ; [클립보드에 본문] c159 ②: 클릭 전에 미리 넣던 시간 겹치기를 빼고 빈 칸 확인 뒤에 넣음 / ClipWait 실패면 붙이지 않고 멈춤 (design_f3 15장 해석 4 - 원래 클립보드가 붙지 않게)
    ;  - F3 점검 common4 (2026-10-30): 다른 프로그램이 클립보드를 1초 넘게 잡으면 대입이 오류를 던짐 -> 오류 창 대신 같은 멈춤으로 (try)
    clipOk := false
    try {
        A_Clipboard := ""
        A_Clipboard := body
        clipOk := ClipWait(1)
    }
    if !clipOk
        return F3Stop("내용 입력", "클립보드에 내용을 넣지 못함", "제목만 입력됨")
    Sleep(80)   ; 클립보드 안착 (짧은 쉼 - 대기배율 안 곱함)
    ; 붙이기 전 칸이 빈 것을 위에서 확인함 -> '빈 칸 확인함'(knownEmpty)으로 부름: 최소 대기 없이 반영 확인 (design_review B5)
    st.paste := PasteAndConfirm(body, 100, true)   ; (7.1.0: 셋째 인자가 knownEmpty - 라이브러리가 '붙이기 전 값 읽기' 인자를 뺌)
    if (st.paste == 0)   ; 반영 확인 안 됨 -> 멈춤 (w27과 같은 규칙, Q8 답 - [F1]·[F2]도 / 0.7초 보호 대기는 PasteAndConfirm 안에서 이미 함)
        return F3Stop("내용 입력", "내용 붙여넣기 확인 안 됨", "제목 입력됨 - 내용 칸을 확인", hint)

    if (!pressSend) {
        if (st.paste == -1)   ; 값을 읽을 수 없는 칸 (크롬이면 거의 없음) -> 완료(확인 안 됨) + 기록
            st.recs.Push({ stage: "내용 입력", why: "붙여넣기 반영을 확인할 수 없는 칸", done: "제목·내용 입력(내용은 확인 안 됨)", hint: hint, facts: F3Facts(hwnd) })
        return { act: "done", sent: false, reset: false, unconfSend: false }
    }

    ; 5) 보내기 ([F3]·[F4]) - 내용 붙여넣기가 확인(1)된 때만 (#146 - 되돌릴 수 없는 동작)
    if (st.paste != 1)
        return F3Stop("보내기", "내용 붙여넣기를 확인할 수 없어 보내기 안 누름", "제목·내용 입력됨, 보내기·변수삭제 안 함 - 확인 뒤 직접", hint)
    p := F3PressSend(hwnd, f.startY, f.tabMinY)
    if (p.act == "sent")
        return { act: "done", sent: true, reset: resetVars, unconfSend: false }
    if (p.act == "unconf") {
        st.recs.Push(p.rec)
        return { act: "done", sent: false, reset: false, unconfSend: true }
    }
    return p   ; stop / handled
}

; ==========================================================
; [F3 끝 정리] (ExecuteStep4_SendMessage의 finally)
;  1) 붙여넣기 뒤 클립보드 되돌리기 전 대기 (w165 신호 대기로):
;     paste ""(^v 안 보냄) = 기다릴 것 없음 / 1 = 빈 칸 확인 뒤 첫 줄이 들어감 = 크롬이 이미 읽음 / 0 = 확인 대기에서 0.7초를 이미 둠
;     / -1 = 값을 읽을 수 없는 칸이라 신호 없음 -> 0.15초
;  2) 원래 클립보드 되돌림 (백업이 남아 있을 때만 - 비상 중지가 이미 되돌리고 비웠으면 다시 안 함, design_review B15 함정)
;  3) out = 0(예외) -> 오류 기록·안내는 전역 오류 처리가 이미 함(OnError가 finally보다 먼저) -> EndMacro만 (실행 표시 풀기)
;     out = "handled"(누르기 못 함) -> 안내창 + 비상 중지(새로고침)가 정리 -> 아무것도 안 함
;     out = 멈춤 -> 공통 멈춤 도우미 / 끝까지 감 -> '확인 안 됨' 기록(WARN - 오류 파일) -> EndMacro -> (변수삭제) -> 끝 안내
; ==========================================================
F3Finish(st, out) {
    global Step4ClipBakAll, Step4ClipBakText, BgStopNote
    if (st.paste == -1)
        Sleep(150)
    clipFail := false   ; 원래 클립보드를 못 되돌림 -> 끝 안내에 ' · 클립보드 확인' (7.4.0 - 예전 안내 한 줄)
    if (st.clip && IsObject(Step4ClipBakAll)) {
        if !SafeRestoreClipboard(Step4ClipBakAll, Step4ClipBakText) {
            Log("CLIP 원래 클립보드 복원 실패 (다른 프로그램이 클립보드를 잡고 있음)")
            clipFail := true
        }
        Step4ClipBakAll := "", Step4ClipBakText := ""   ; 1회성 백업 비움 (Esc 때 옛 백업을 되돌리지 않게)
    }
    if (!IsObject(out)) {   ; 예외: 전역 오류 처리가 이미 기록함 (개발 PC 시험 2026-10-23 order_test)
        EndMacro("중단 - 오류")   ; 실행 표시가 남아 단축키가 막히지 않게 (전역 오류 처리가 이미 끝냈으면 아무것도 안 함)
        return
    }
    if (out.act == "handled")   ; 누르기 못 함 -> 안내창 + 비상 중지(새로고침)가 정리 중 (실행 표시를 끄지 않음)
        return
    if (out.act == "stop") {
        done := (out.done != "") ? out.done : BgStopNote
        ; [점검 C2 2026-10-24] 앞 단계의 '확인 안 됨' 기록(처리결과 [저장]을 1번 눌렀지만 저장 확인 안 됨)도 이 멈춤의 '이미 끝난 일'에
        ;  (멈춤 길은 WARN 오류 파일을 따로 쓰지 않음 - 이 멈춤 오류 파일·STOP 줄·안내 하나에 함께 남겨 [저장]을 눌렀다는 사실이 빠지지 않게)
        for rec in st.recs
            done .= ((done != "") ? " / " : "") rec.stage " - " rec.why " (" rec.done ")"
        StopMacro(out.why, { step: out.stage, done: done   ; 7.4.0: 화면 안내는 툴팁 한 줄 '⚠️ [F3] 멈춤 (로그 확인)'
            , todo: clipFail ? "원래 클립보드 못 되돌림 - 붙여넣기 전 클립보드 확인" : OptGet(out, "todo", "")   ; 7.4.0 점검 wrap-2: 로그 'TODO [F3] …' / 0.6.0 v60-l1 상담사 할 일
            , box: OptGet(out, "box", false), boxTitle: "알림"   ; 0.6.0 점검 v60-l1: 상담사 이름 빈칸만 안내창
            , els: IsObject(out.hint) ? { hwnd: GetTargetChromeHwnd(), cts: out.hint.types, want: OptGet(out.hint, "want", 0) } : 0 })
        return
    }
    ;@실사용 빼기 시작 - 실사용판(2026-11-02): '확인 안 됨' 기록(오류 파일)만 뺌 - 끝 안내 툴팁은 아래 그대로
    for rec in st.recs   ; '확인 안 됨'(처리결과 저장·보내기 발송·붙여넣기 -1)은 멈춤이 아니지만 칸 상태를 오류 파일에 남김 (c155 - WARN은 끝까지 감)
        StopRecord(rec.why, { kind: "WARN", step: rec.stage, done: KeyText(rec.done)   ; (0.10.0 점검 txt-6: 이미 끝난 일의 키 이름)
            , facts: OptGet(rec, "facts", 0), els: IsObject(rec.hint) ? { hwnd: GetTargetChromeHwnd(), cts: rec.hint.types, want: OptGet(rec.hint, "want", 0) } : 0 })
    ;@실사용 빼기 끝
    TipBg.shown := ""   ; 0.6.0 점검 C8: 작업 끝이 진행 안내 자리에 옛 결과를 한 번 그리지 않게 (곧 아래 끝 안내가 덮음 - HUD 높이가 커졌다 주는 일 막기)
    EndMacro(st.recs.Length ? "완료(확인 안 됨)" : "완료")
    if (out.reset)
        ResetSessionVariables()
    ; [끝 안내] 7.4.0 툴팁 간소화 (사용자 2026-10-27): 한 줄 - 확인 안 됨은 '화면 확인', 처리결과 경고·클립보드 못 되돌림은 ' · '로 덧붙임 (기록 파일 이름은 뺌)
    ;  - 0.6.0 UI/UX T2 (사용자 선택 2026-11-07): 보내기를 누르고 발송을 확인하지 못함 -> '다시 보내기 전 발송 내역 확인' (F3를 다시 눌러 두 번 보내지 않게)
    ;    · 화면 낱말 '발송 내역'은 짐작 (세일즈포스 화면 이름 확인 필요 - 할일.md)
    ;  - 0.6.0 UI/UX T3: 덧붙임(처리결과·클립보드 - 직접 확인할 일)이 있으면 첫 기호 ✅ -> ⚠️
    if (out.unconfSend)
        msg := "⚠️ [F3] 보내기 누름·발송 확인 안 됨 - 다시 보내기 전 발송 내역 확인", ms := 6000
    else if (st.paste == -1)
        msg := "⚠️ [F3] 내용 확인 안 됨 - 화면 확인", ms := 3500
    else
        msg := "✅ [F3] 완료" (out.sent ? " - 보내기" (out.reset ? "·변수삭제" : "") : ""), ms := out.sent ? 2000 : 1500
    tail := ((st.warn != "") ? " · " st.warn : "") (clipFail ? " · 클립보드 확인" : "")
    if (tail != "")
        msg := StrReplace(msg, "✅", "⚠️", , , 1)
    if (tail != "")   ; 7.7.0 점검 deq7: 처리결과 못 바꿈·클립보드 못 되돌림은 결과 글이 '완료'라 이어지던 것 -> 남은 키 취소 (이 경고를 다음 작업 툴팁이 덮지 않게)
        KeyQueueCancel("F3 끝 안내에 경고", false)
    Tip(msg tail, (tail != "") ? Max(ms, 3000) : ms)
}

; ==========================================================
; [F3 시작 - 추천 창 '적용'] 7.1.4 (사용자 요청 2026-10-26: F3를 시작했을 때 상담 결과 추천 창이 떠 있으면 '적용'을 누르고 나머지 작업을 이어서)
;  - 읽는 곳: '상담 결과 추천' 대화상자와 그 안의 '적용' 단추 (FlowScan.ScanRecommendApply - 업무 PC F10 실측 2026-10-26)
;  - 하는 일: 추천 창이 떠 있으면 '적용'을 1번 누르고, 추천 창이 닫힐 때까지 최대 10초 x 대기배율(7.1.5: 5초 -> 10초, 사용자 - 추천 창이 바로 닫히지는 않음) -> 이어서 처리결과([F3]·[F4])·발송업무
;    (추천 창이 없으면 아무것도 안 함 - 대화상자만 읽는 가벼운 읽기 1번)
;  - 누르기 전: '적용' 단추가 대화상자 안에 정확히 1개 + 사용 가능(판정 불가는 그대로) / 누른 뒤: 대화상자 사라짐 - 안 닫히면 다시 누르지 않고 멈춤
;  - 업무 PC 확인 (스크린샷 + 7.1.4 오류 파일 2026-10-26 14:30): '적용' 뒤 'TA 추천 적용이 완료 되었습니다' 알림('닫기' 단추 창 기준 1172,240)이 뜨고
;    상담 화면이 편집 모드로 남음(편집 아래 [취소]·[저장] 창 기준 912,960·974,960 - 처리결과 단계가 누르는 그 짝) / 닫히는 데 걸리는 시간은 로그로 봄
;    -> [F3]·[F4]는 이어지는 처리결과 단계(F3SetResult)가 편집 모드에서 처리결과를 고르고 [저장]까지 누름 / [F1]·[F2]는 [저장]하지 않음(사용자 선택)
;  - 반환 act: "none" 추천 창 없음(읽기 실패 포함 - 뒤 단계의 추천 창 확인이 그대로 막음) / "ok" 적용하고 닫힘 확인 / F3Stop / "handled"
; ==========================================================
F3ApplyRecommend(hwnd) {
    global BgStopNote
    a := FlowScan.ScanRecommendApply(hwnd, false)
    if (!a.ok || !a.open)
        return { act: "none" }
    hint := F3Hint("추천적용")
    a := FlowScan.ScanRecommendApply(hwnd)
    if (!a.btn || a.btn.enabled == 0)
        return F3Stop("추천 창 적용", !a.ok ? "화면 읽기 실패" : (a.btnCount > 1) ? "'적용' 단추 " a.btnCount "개(여럿 - 누르지 않음)"
                    : a.btn ? "'적용' 단추 사용 불가" : "추천 창 안 '적용' 단추 못 찾음", "", hint)
    Log("F3   추천 창이 떠 있음 -> '적용' 누름")
    BgStopNote := "추천 창 '적용'이 눌렸는지(추천 창이 닫혔는지) 화면을 확인한 뒤, 안 눌렸으면 직접 누르고 F3를 다시 눌러 주세요"   ; (F3 점검 common2 - 누른 뒤 포커스를 잃은 멈춤에도 맞게)
    if !SafeClick(a.btn, 60)
        return { act: "handled" }
    BgStopNote := ""
    t0 := A_TickCount
    if !WaitUntil(() => ((a := FlowScan.ScanRecommendApply(hwnd, false)).ok && !a.open), WaitMs(10000), 100)
        return F3Stop("추천 창 적용", "'적용'을 눌렀지만 추천 창이 닫히지 않음 (다시 누르지 않음)", "추천 창 '적용' 1번 누름 - 추천 창에 빠진 값·오류 문구가 있는지 확인", hint)
    Log("F3   추천 창 '적용' -> 닫힘 확인 (" (A_TickCount - t0) "ms)")
    return { act: "ok" }
}

; ==========================================================
; [F3 처리결과] 상담 화면 '처리결과'를 [옵션] 처리결과 항목(기본 '기타_기타')으로 바꾸고 편집 아래 [저장] (발송업무 전, 팝업 [F3]·[F4]만 - 7.1.4)
;  - 순서: 처리결과 줄·연필 -> 연필(편집 모드) -> 콤보 -> 목록 안 그 항목 -> 값 확인 -> 화면 안 나란한 [취소]·[저장] 짝의 [저장] -> 저장 확인
;    (개발 PC 실제 세일즈포스 2026-10-23: 연필 Invoke 0.3초 뒤 콤보 / 콤보는 감싼 단추로 열림 / 항목 Invoke 0.26초 뒤 값 반영
;     / 편집 아래 [취소]·[저장] 짝 창 기준 912,960·974,960 / [저장]은 시험에서 누르지 않고 [취소] - 업무 PC에서 처음 누름
;     / 편집 모드 읽기(콤보·항목·[저장] 짝)는 흉내 실행으로만 확인 - 업무 PC 실측 전, 할일.md 1장 - design_f3 10장 1)
;  - [옵션] 처리결과 (F3ResultTarget): 비우면 이 단계를 건너뜀 / 이름을 바꾸면 목록에서 그 이름의 항목을 고름 (2026-10-23 사용자)
;  - 사용자 선택 (2026-10-23): 저장된 값(보기 줄)이 이미 그 항목이면 건너뜀 / 이미 편집 모드여도 처리결과만 바꾸고 저장
;    / 편집 모드에서 그 항목이 골라져만 있으면 [저장]만 / [저장]을 누른 뒤 확인이 안 되면 다시 누르지 않고 안내만, 발송업무는 계속
;  - 7.1.3 (사용자 요청 2026-10-26): '--없음--'·'재통화'·'응대중'이 아니면 모두 그 항목과 같게 봄 (F3ResultKept - '독촉'은 2026-10-27에 바꿀 값으로 더함)
;    -> 저장된 값이면 건너뜀 / 편집 모드에서 골라져만 있으면 바꾸지 않고 [저장]만
;  - 막혔을 때 (결정 c151 '나눠서' - Q8 답 (가): '이번 F3가 무엇이든 눌렀는가' 기준):
;    · 아직 아무것도 안 눌렀음(칸·연필 못 찾음, 읽기 실패, 칸 여럿 등) -> 경고만 남기고 발송업무 계속
;      (발송업무 탭이 앞이라 처리결과 칸이 안 읽히는 평소 화면에서도 발송이 막히지 않게)
;    · 연필·콤보·항목 중 하나라도 누른 뒤 막힘(편집 칸 안 열림·여럿·항목 못 찾음·값 안 바뀜·[저장]을 못 정함) -> 그 자리에서 멈춤
;      (편집 모드가 열린 채 발송업무로 넘어가지 않게 - '이미 끝난 일'에 편집 모드가 열려 있다고 적음)
;  - [#148] 추천 창이 보이면(처음이든 중간이든) 더 누르지 않고 멈춤 ([저장]은 누르지 않음)
;  - [#145·#150 두기] [저장] 앞: 추천 창 없음 / 화면 안 [취소]·[저장] 짝 정확히 1개 / 사용 가능 · 뒤: 편집 칸 닫힘 + 보기 값 (다시 안 누름)
;    (2026-10-26 사용자 결정: 앞 - 짝이 없거나 [저장] 사용 불가면 3초 x 대기배율까지 기다림 / 뒤 - 로딩 신호도 저장 확인 신호, 한도 10초)
;    (7.2.1 사용자 선택 2026-10-27: 로딩은 [저장] 앞 조건이 아님 - 편집 화면에 늘 떠 있는 작은 50017 2개 / 뒤 - 누르기 직전 개수보다 늘었다가 줄면 '로딩 끝')
;    / 칸·항목이 여럿이면 누르지 않음 (FlowScan.ScanResultField·OnePick)
;  - 반환 act: "ok" 계속 / "off" 건너뜀(설정 비움) / "warn" 경고만 들고 계속 / "unconf" [저장]을 눌렀지만 확인 안 됨(계속, rec = 기록)
;              / "stop" 멈춤 / "handled" 누르기를 못 해 멈춤 길이 이미 정리함
;  - 로그에는 처리결과 값(목록 값)·단계만 (고객 정보 없음)
; ==========================================================
; 처리결과 값 v를 바꾸지 않고 둘지: '--없음--'(빈 값)·'재통화'·'응대중'·'독촉'만 [옵션] 항목으로 바꾸고 나머지는 모두 그대로
;  (7.1.3 사용자 요청 2026-10-26: 그대로 둘 값을 늘리던 7.1.2 방식 대신 바꿀 값만 정함 - 업무 PC 스크린샷 2026-10-26 처리결과 목록:
;   --없음-- · 완료 · 재통화 · 수리접수 · 응대중 · 기타_기타 · 기타_부재 · 기타_기접수 · 기타_고객직접해결/타사)
;  (사용자 요청 2026-10-27: '독촉'도 바꿀 값 - 위 목록 스크린샷에는 없던 값이라 아래 목록 이름에도 더함)
F3ResultKept(v, target) => (v == target || !(v == "" || v == "--없음--" || v == "재통화" || v == "응대중" || v == "독촉"))

; [처리결과 목록 이름] 7.4.1 점검 f3-3 (2026-10-27): 편집 칸 콤보 값이 이 목록 이름(또는 [옵션] 처리결과 값)일 때만 '준비됨'
;  - 업무 PC 스크린샷 2026-10-26 처리결과 목록 그대로 (위 F3ResultKept 주석과 같음) / 빈 값은 '--없음--'과 같게 봄 (F3ResultKept와 같은 규칙)
;    + '독촉' (사용자 2026-10-27 - 스크린샷 목록에 없던 값, 편집 칸 콤보에 이 값이 보여도 '준비됨'으로 보고 기타_기타로 바꾸게)
;  - 목록이 바뀌면 여기에 더함 - 모르는 값이면 3초(x 대기배율) 기다린 뒤 막힘 (누르지 않음 - 업무 PC 14:41 임시 글자 'C' 같은 값으로 [저장]하지 않게)
;  - 로그에는 이 목록 값만 글자 그대로, 아니면 글자 수만 (F3ValText - 처리결과 목록 값만 남긴다는 규칙)
F3ResultKnown(v, target) {
    static names := ["", "--없음--", "완료", "재통화", "수리접수", "응대중", "독촉", "기타_기타", "기타_부재", "기타_기접수", "기타_고객직접해결/타사"]   ; 목록 (한곳)
    if (v == target)
        return true
    for n in names
        if (v == n)
            return true
    return false
}
; 로그용 처리결과 값 글 - 목록 값이면 '값'(20자까지), 값을 못 읽었으면 '(값 못 읽음)'(7.7.1 - ScanResultField), 아니면 '(목록 밖 값 n자)'
F3ValText(v, target) => F3ResultKnown(v, target) ? "'" SubStr(v, 1, 20) "'" : (v == "(값 못 읽음)") ? v : "(목록 밖 값 " StrLen(v) "자)"

F3SetResult(hwnd) {
    global F3ResultTarget, BgStopNote
    target := Trim(F3ResultTarget)
    if (target == "") {
        Log("F3   처리결과 단계 건너뜀 (설정 창 동작 탭 F3 처리결과 비어 있음)")
        return { act: "off", warn: "" }
    }
    pressed := false   ; 이번 F3가 연필·콤보·항목 중 하나라도 눌렀는지 (#151 '나눠서' 기준)
    want := target     ; 저장할 값 (7.1.3: 편집 모드에서 그대로 두는 항목이 골라져 있으면 아래 2)에서 그 값으로 바꿈)
    hint := F3Hint("처리결과")
    editDone := "처리결과 편집 모드가 열려 있음 - 직접 고르고 [저장]하거나 [취소]"
    Block(why) {   ; 막힘: 누르기 전이면 경고만 / 누른 뒤면 멈춤
        if (!pressed) {
            Log("F3   처리결과 못 바꿈 -> 발송업무 계속: " why)
            return { act: "warn", warn: "처리결과 못 바꿈" }   ; 끝 안내 덧붙임 (7.4.0 툴팁 간소화 - 이유는 위 로그 줄)
        }
        return F3Stop("처리결과", why, editDone, hint)
    }
    F3RecStop(stage) {   ; 추천 창이 보임 -> 더 누르지 않고 멈춤 (design_review B21: f2의 RecStop과 이름이 겹치지 않게)
        return F3Stop("처리결과", "추천 창이 떠 있음(" stage ") - 추천 창을 먼저 처리", pressed ? editDone : "", hint)
    }

    s := FlowScan.ScanResultField(hwnd)
    if (!s.ok)
        return Block("화면 읽기 실패")
    if (s.recModal)
        return F3RecStop("시작")
    if (s.ambiguous != "")
        return Block("처리결과 칸이 여럿(" s.ambiguous ") - 다른 고객 화면이 열려 있는지 확인")
    if (!s.combo && s.row && F3ResultKept(s.rowValue, target)) {   ; 저장된 값(보기 줄)만 봄 - 편집 모드 콤보 값은 저장 전일 수 있어 아래에서 [저장]까지 함
        Log("F3   처리결과 이미 '" s.rowValue "'" ((s.rowValue == target) ? "" : " (그대로 두는 항목)") " -> 건너뜀")
        return { act: "ok", warn: "" }
    }
    fromVal := s.combo ? s.combo.value : s.rowValue

    ; 1) 편집 모드가 아니면 연필 -> 편집 칸 콤보가 보일 때까지 (개발 PC 실측 0.3초, 최대 3초 x 대기배율)
    ;  (c156: 연필·콤보 앞 '어디까지 했는지' 메모는 뺌 - 누른 뒤 멈춤은 '이미 끝난 일'(editDone)이 대신)
    if (!s.combo) {
        if (!s.pencil)
            return Block("처리결과 칸 못 찾음 - '고객상담' 탭인지 확인")
        if !SafeClick(s.pencil, 60)
            return { act: "handled" }
        pressed := true
        if !WaitUntil(() => ((s := FlowScan.ScanResultField(hwnd)).combo || s.recModal || s.ambiguous != ""), WaitMs(3000), 50)
            return Block("편집 칸 안 열림")
        if (s.recModal)
            return F3RecStop("연필 뒤")
        if (s.ambiguous != "")
            return Block("처리결과 칸이 여럿(" s.ambiguous ")")
    }

    ; 1-2) [콤보 준비 기다림] 7.4.1 (업무 PC 2026-10-27 14:41 - F3 멈춤 '기다리는 사이 처리결과 값이 바뀜')
    ;  - 편집 칸 콤보가 처음 보인 읽기는 아직 사용 불가(enabled 0)이고 값이 임시 글자('C')일 수 있음 -> 그 값으로 '그대로 [저장]만'을 정해 버려
    ;    [저장]을 기다리는 사이 진짜 값('응대중')이 들어와 값 바뀜으로 멈춤 (안전장치는 맞게 동작 - 판정 시점이 너무 이름)
    ;  - 판정(진단 줄 + F3ResultKept) 전에 콤보가 '준비됨'이고 값이 연달아 두 번 같을 때까지 다시 읽음
    ;    (최대 3초 x 대기배율, 100ms 간격 / 처음 읽기가 이미 준비됐으면 한 번 더 읽어 같은지만 봄 - 읽기 1번 늘어남)
    ;    · 준비됨 = 읽기 성공·칸 하나·콤보 있음·사용 가능(enabled != 0 - 판정 불가 -1은 사용 가능으로 봄)·값이 처리결과 목록 이름 (점검 f3-3 - F3ResultKnown)
    ;  - 7.4.1 점검 f3-2: 추천 창만 바로 끝냄 / 콤보 0개·칸 여럿·읽기 실패는 한 번 깜빡여도 견디고 한도까지 계속 읽은 뒤 마지막 읽기로 막음
    ;    ([저장] 기다림의 점검 F1과 같은 규칙 - 임시 콤보가 진짜 콤보로 바뀌는 순간일 수 있음)
    ;  - 한도를 넘김: 마지막 읽기가 준비됨이면 그 읽기로 판정 + 로그 한 줄 / 아직 사용 불가·목록 밖 값이면 그 값으로 판정하지 않고 막음 (점검 f3-1 -
    ;    [저장]은 되돌릴 수 없어 애매하면 누르지 않음: 누르기 전이면 경고만·발송 계속 / 연필을 눌렀으면 멈춤)
    ;  - 연필을 눌렀든 처음부터 편집 모드였든 둘 다 / [저장] 기다림 뒤 다시 판정할 때(아래 3)도 한 번 더
    ComboReady(x) => (x.ok && x.ambiguous == "" && x.combo && OptGet(x.combo, "enabled", -1) != 0 && F3ResultKnown(x.combo.value, target))
    WaitComboReady() {   ; 반환: "" = 판정해도 됨 (s = 준비된 읽기) / 객체 = 막힘 결과 (Block·F3RecStop - 호출부가 그대로 돌려줌)
        first := s, t0 := A_TickCount, readN := 0
        prevOk := ComboReady(s), prevVal := s.combo ? s.combo.value : ""
        Stable() {
            readN += 1
            s := FlowScan.ScanResultField(hwnd)
            if (s.ok && s.recModal)
                return 1   ; 추천 창만 바로 끝 (점검 f3-2)
            okNow := ComboReady(s)
            same := (okNow && prevOk && s.combo.value == prevVal)
            prevOk := okNow, prevVal := (s.ok && s.combo) ? s.combo.value : ""
            return same
        }
        done := WaitUntil(Stable, WaitMs(3000), 100, 1)
        ms := A_TickCount - t0
        if (!s.ok)
            return Block("화면 읽기 실패")
        if (s.recModal)
            return F3RecStop("편집 칸 준비")
        if (s.ambiguous != "")
            return Block("처리결과 칸이 여럿(" s.ambiguous ")")
        if (!s.combo)
            return Block("콤보를 기다리는 사이 편집 칸이 닫힘")
        en := OptGet(s.combo, "enabled", "-")
        if (!done) {
            if !ComboReady(s)   ; 점검 f3-1·f3-3: 아직 사용 불가·목록 밖 값 -> 그 값으로 판정하지 않음 (누르지 않음)
                return Block("편집 칸 콤보가 준비되지 않음 (" ((en == 0) ? "사용 불가" : (s.combo.value == "(값 못 읽음)") ? "값 못 읽음" : "목록 밖 값 " StrLen(s.combo.value) "자") " - " ms "ms 기다림)")
            Log("F3   처리결과 콤보 준비 기다림 한도 넘김 " ms "ms -> 마지막 읽기로 판정 (콤보 사용가능 " en " / 값 " F3ValText(s.combo.value, target) ")")
        } else if (readN > 1 || !ComboReady(first))
            Log("F3   처리결과 콤보 준비 기다림 " ms "ms (읽기 " readN "번 / 처음 콤보 사용가능 " OptGet(first.combo, "enabled", "-") " / 값 " F3ValText(first.combo.value, target) ")")
        return ""
    }
    startEdit := !pressed   ; 연필을 안 누름 = 처음부터 편집 모드 - 보기 값이 없어 진단 줄 '보기'는 준비된 콤보 값으로 (처음 읽기의 임시 값이 아니게)
    picked := false   ; 7.4.1: 이번 F3가 콤보·항목을 눌렀는지 ([저장] 기다림 뒤 값이 바뀌었을 때 다시 판정할 수 있는지 - 아래 3)
    judgeN := 0
    Loop {
        judgeN += 1
        if IsObject(w := WaitComboReady())
            return w
        if (startEdit)   ; 점검 f3-4: 다시 판정할 때도 새로 판정한 값으로 (진단 줄·저장 확인 줄이 실제 바꾼 값을 남기게)
            fromVal := s.combo.value
        want := target

        ; 2) 콤보 -> 목록 안 그 항목 -> 값 확인 (이미 그 항목이 골라져 있으면 [저장]만 - 사용자 선택 / 7.1.3: 그대로 두는 항목(F3ResultKept)도 그 값 그대로 [저장]만)
        ;    항목은 부모가 '처리결과' 목록이고 콤보가 펼쳐진 것만 (처음 열 때 약 0.3~0.6초 화면 밖으로 잡혀도 그 항목에 바로 누름 - 구독여부 6.2.0과 같은 방식)
        ;  - [진단 줄] 2026-10-26 (업무 PC 7.1.5 멈춤 - 편집 칸이 처음 보인 읽기에 [저장] 짝이 없었음): 판정에 쓴 읽기의 보기 값·콤보 값·콤보 사용가능·짝·로딩
        ;    (값은 처리결과 목록 값이라 남겨도 됨 - 위 6371 규칙, 20자에서 자름)
        ;    (7.2.1: 로딩 개수 뒤 괄호에 후보 정보 loadingInfo - '가로x세로@창 기준 x,y 클래스' / 판정에는 쓰지 않음)
        ;    (7.4.1: 판정에 쓴 읽기 = 위 콤보 준비 기다림의 준비된 읽기)
        Log("F3   처리결과 편집 칸 - 보기 '" SubStr(fromVal, 1, 20) "' / 콤보 '" SubStr(s.combo.value, 1, 20) "' 사용가능 " OptGet(s.combo, "enabled", "-")
            . " / 짝 " s.pairs " / 로딩 " OptGet(s, "loading", 0) ((OptGet(s, "loadingInfo", "") != "") ? " (" s.loadingInfo ")" : "")
            . " -> " (F3ResultKept(s.combo.value, target) ? "그대로 [저장]만" : "바꿈"))
        if F3ResultKept(s.combo.value, target)
            want := s.combo.value
        else {
            if !SafeClick(s.combo, 60)
                return { act: "handled" }
            pressed := true, picked := true
            PickOpt() {   ; 반환: 고를 항목 / "REC" = 추천 창 / 0 = 아직 (중첩 함수가 바깥 s를 바꿈 - 못 받으면 s = 마지막 읽기)
                s := FlowScan.ScanResultField(hwnd, target, true)
                if (s.recModal)
                    return "REC"
                return (s.opt && s.combo && s.combo.expanded == 1) ? s.opt : 0
            }
            if !(opt := WaitUntil(PickOpt, WaitMs(3000), 50))   ; 못 받으면 항목이 여럿이었는지 구분 (4차 점검 지적)
                return Block((s.optCount > 1) ? "'" target "' 항목 " s.optCount "개(여럿 - 고르지 않음)" : "'" target "' 항목 못 찾음 - 물결(~) 메뉴 [F9] 설정 창 동작 탭 'F3 처리결과' 이름 확인")   ; (0.6.0 점검 v60-a2: 예전 '[옵션] 처리결과')
            if !IsObject(opt)
                return F3RecStop("목록 연 뒤")
            if !SafeClick(opt, 60)
                return { act: "handled" }
            if !WaitUntil(() => (((s := FlowScan.ScanResultField(hwnd)).combo && s.combo.value == target) || s.recModal), WaitMs(1500), 50)   ; 개발 PC 실측 0.26초
                return Block("값이 안 바뀜")
            ; (7.0.3 사용자 선택 2026-10-26 - 필요 없는 로직 정리: 여기 있던 '값 확인 뒤' 추천 창 확인을 뺌 - 바로 아래 '저장 전' 확인이 같은 읽기(s)를 봄)
        }

        ; 3) [저장] 누르기 전 확인 (바로 앞 읽기 기준, #145): 추천 창 없음 / 화면 안 [취소]·[저장] 짝 정확히 1개 / [저장] 사용 가능(판정 불가는 그대로)
        ;  - [저장이 나타날 때까지] 2026-10-26 (사용자 결정 - 업무 PC 7.1.5: 연필 뒤 콤보가 처음 보인 읽기에서 바로 판정해 편집 아래 [취소]·[저장]이
        ;    아직 안 그려진 채 '못 찾음'으로 멈춤 / 처음부터 편집 모드였던 F3는 같은 경주로 경고만 하고 저장 없이 발송으로 넘어감)
        ;    -> 짝이 없거나 [저장] 사용 불가면 최대 3초 x 대기배율 다시 읽음 (평소처럼 짝이 이미 있으면 읽기를 늘리지 않음)
        ;    -> 기다린 뒤 추천 창·칸 여럿·편집 칸 닫힘·값 바뀜이면 누르지 않고 막힘 (누르는 조건은 넓히지 않음 - 짝 1개·사용 가능)
        ;    -> 기다림이 끝나는 것은 '누를 수 있음(콤보 1개·짝 1개·사용 가능)'·추천 창·짝 2개 이상·시간 초과뿐 (점검 F1 2026-10-26)
        ;       (콤보가 한 번 안 잡히거나 둘로 잡힌 읽기로는 끝내지 않음 - 편집 폼을 그리는 사이 콤보가 다시 그려져도 3초를 다 봄
        ;        / 끝까지 그대로면 아래 순서대로 '편집 칸이 닫힘'·'칸이 여럿'으로 막힘)
        ;  - [7.2.1 로딩은 [저장] 앞 조건이 아님] (사용자 선택 2026-10-27 - 업무 PC 7.2.0: 편집 화면에 늘 떠 있는 작은 빈 이름 50017 2개를 로딩으로 보아
        ;    3초 동안 '로딩 2'로 기다리다 '로딩이 끝나지 않음'으로 멈춤 - '기타_기타 선택한 뒤에 저장을 못 누름')
        ;    -> 기다림 시작·끝 조건과 막기에서 로딩을 뺌 / 누르기 직전 읽기의 로딩 개수를 기준(loadBase)으로 기억 -> 아래 4) 저장 확인에 씀
        if (!s.recModal && (s.pairs == 0 || (s.pairs == 1 && s.save && s.save.enabled == 0))) {
            t0 := A_TickCount
            WaitUntil(() => ((s := FlowScan.ScanResultField(hwnd)).ok && (s.recModal || s.pairs > 1
                            || (s.combo && s.ambiguous == "" && s.pairs == 1 && s.save && s.save.enabled != 0))), WaitMs(3000), 100)
            waitedMs := A_TickCount - t0
            Log("F3   처리결과 [저장] 기다림 " waitedMs "ms -> 짝 " s.pairs " / 로딩 " s.loading " / [저장] 화면 안 " s.saveOn "·밖 " s.saveOff "·크기0 " s.saveZero
                . " / [취소] 화면 안 " s.cancelOn "·밖 " s.cancelOff "·크기0 " s.cancelZero)
            if (!s.ok)
                return Block("화면 읽기 실패")
            if (s.recModal)
                return F3RecStop("저장 전")
            if (s.ambiguous != "")
                return Block("처리결과 칸이 여럿(" s.ambiguous ")")
            if (!s.combo)
                return Block("[저장]을 기다리는 사이 편집 칸이 닫힘")
            if (s.combo.value != want) {
                ; 7.4.1 (업무 PC 2026-10-27 14:41): 아직 콤보·항목을 누르지 않았으면(연필만 눌렀거나 아무것도 안 누름) 멈추지 않고 새 값으로 한 번만 다시 판정
                ;  (바꿀 값이면 콤보 -> 항목 길, 그대로 두는 값이면 [저장]만) / 콤보·항목을 누른 뒤의 값 바뀜·두 번째 바뀜은 지금처럼 막힘
                if (!picked && judgeN == 1) {
                    Log("F3   처리결과 [저장] 기다림 뒤 값이 바뀜 (" F3ValText(want, target) " -> " F3ValText(s.combo.value, target) ") -> 콤보를 안 눌러 한 번 다시 판정")   ; (목록 밖 값은 글자 수만 - 점검 f3-3)
                    continue
                }
                return Block("기다리는 사이 처리결과 값이 바뀜")
            }
        } else
            waitedMs := -1
        break
    }   ; (7.4.1 다시 판정 Loop 끝)
    if (s.recModal)
        return F3RecStop("저장 전")
    if (s.pairs != 1 || !s.save || s.save.enabled == 0)
        return Block((s.pairs == 0) ? "편집 아래 [저장] 못 찾음" ((waitedMs >= 0) ? " (" waitedMs " ms 기다림)" : "")
                   : (s.pairs > 1) ? "편집 아래 [취소]·[저장] 짝이 " s.pairs "개" : "[저장] 사용 불가")
    loadBase := OptGet(s, "loading", 0)   ; 7.2.1: 누르기 직전 로딩 개수 (늘 떠 있는 것 포함 - 업무 PC 편집 화면 2개)
    baseInfo := OptGet(s, "loadingInfo", "")   ; 그 읽기의 후보 정보 (진단 줄과 다른 읽기일 수 있음 - 저장 확인 줄에 남김, 7.2.1 점검 F3)
    ; c156: [저장] 앞 메모는 남김 / F3 점검 common2 (2026-10-30): 누른 뒤 포커스를 잃어 멈춰도 같은 메모가 쓰이므로 '보내기'처럼 '눌렸는지 확인 뒤 안 됐으면 직접'
    BgStopNote := "처리결과는 '" want "'로 골라 두었습니다. [저장]이 눌렸는지(편집 칸이 닫혔는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요"
    if !SafeClick(s.save, 60)
        return { act: "handled" }
    BgStopNote := ""

    ; 4) 저장 확인 (최대 10초 x 대기배율 - 신호가 오면 바로 진행) - 안 되면 다시 누르지 않음 (사용자 선택: 안내만 하고 계속)
    ;  - 신호 두 가지 (2026-10-26 사용자 결정 - 누른 뒤 [취소]·[저장]이 꼭 사라지지는 않을 수 있음 / 7.2.1 사용자 선택 2026-10-27 '저장 뒤 늘었다 줄면'):
    ;    · '보기 값': 편집 칸이 닫히고 보기 줄 값이 그 항목 - 로딩 개수와 상관없이 먼저 확인
    ;    · '로딩 끝': 누른 뒤 로딩 개수가 누르기 직전(loadBase)보다 늘었다가 기준 이하로 돌아옴 (같은 가운데 로딩 요소 - FlowScan.IsLoadingEl)
    ;      누르기 직전보다 늘어난 것만 이 [저장] 때문으로 봄 (7.2.1 - 업무 PC 편집 화면에 늘 떠 있는 작은 빈 이름 50017 2개가 있어 개수 절대값은 못 씀)
    ;      / 그 읽기에서 보기 줄이나 콤보가 하나라도 읽혀야 함 (7.2.1 점검 R1 - 둘 다 없으면 폼을 다시 그리는 중일 수 있어 계속 기다림)
    ;      / 그래도 보기 줄이 있는데 값이 그 항목이 아니거나, 콤보가 있는데 값이 그 항목이 아니면 확인으로 보지 않음
    ;  - 위험 (사용자 결정으로 받아들임): 저장이 실패해도(필수 칸 오류 등) 로딩은 나타났다 사라짐 -> 위 값 확인이 막지 못하는 화면이면 '확인'으로 봄
    ;    (예전에도 F3는 확인 안 됨(unconf)이어도 발송업무를 계속했음 - 달라지는 것은 끝 안내의 '확인 안 됨' 경고가 빠질 수 있다는 것)
    ;    / 저장 로딩과 같은 때에 늘 떠 있던 후보가 하나 사라지면 늘어난 것을 못 볼 수 있음 -> '보기 값'이 없으면 확인 안 됨(unconf)으로 남음
    ;  - 남은 위험 (7.2.1 점검 F1·F2 - 업무 PC 로그로 본 뒤 정함): 늘 떠 있는 후보가 깜빡이거나(2->3->2) 기준 읽기가 덜 그려진 순간이면(기준 1)
    ;    저장 로딩 없이도 거짓 '로딩 끝'이 될 수 있음 -> 저장 확인 줄의 '기준 때'·'늘어난 때' 후보 정보(위치·크기·클래스)로 가려 봄
    ;  - 한도 5초 -> 10초 (2026-10-26 - 로딩이 길 때 / 신호가 오면 바로 진행하므로 평소 시간은 같음)
    sawLoading := false, how := "", growInfo := ""
    SaveConfirmed() {
        s := FlowScan.ScanResultField(hwnd)
        if (!s.ok)
            return 0
        if (!s.combo && s.row && s.rowValue == want) {
            how := "보기 값"
            return 1
        }
        if (s.loading > loadBase) {
            if (!sawLoading)
                growInfo := OptGet(s, "loadingInfo", "")   ; 늘어난 것을 처음 본 읽기의 후보 정보 (7.2.1 점검 F3·R4 - 저장 로딩이었는지 가림)
            sawLoading := true
            return 0
        }
        if (sawLoading) {
            if (!s.row && !s.combo)                     ; 줄·콤보가 둘 다 안 읽힌 읽기는 인정하지 않음 (점검 R1)
                return 0
            if ((s.row && s.rowValue != want) || (s.combo && s.combo.value != want))
                return 0
            how := "로딩 끝"
            return 1
        }
        return 0
    }
    ; 저장 확인·확인 안 됨 줄 끝의 후보 정보 (고객 정보 없음 - 위치·크기·클래스 / 없으면 붙이지 않음)
    InfoTail() => ((baseInfo != "") ? " / 기준 때 [" baseInfo "]" : "") ((growInfo != "") ? " / 늘어난 때 [" growInfo "]" : "")
    t0 := A_TickCount
    if WaitUntil(SaveConfirmed, WaitMs(10000), 100) {
        Log("F3   처리결과 '" fromVal "' -> '" want "' 저장 확인 (" how " - " (A_TickCount - t0) "ms / 로딩 기준 " loadBase InfoTail() ")")
        return { act: "ok", warn: "" }
    }
    Log("F3   처리결과 [저장] 누름 -> 저장 확인 안 됨 (다시 누르지 않음 - 로딩 " (sawLoading ? "늘어난 것 봤음" : "늘어난 것 못 봄") " / 로딩 기준 " loadBase InfoTail() ")")
    return { act: "unconf"
           , warn: "처리결과 [저장] 누름 - 다시 저장 말고 확인"   ; 끝 안내 덧붙임 (7.4.0 툴팁 간소화 / 0.6.0 UI/UX T2: 다시 누르지 말 것을 함께)
           , rec: { stage: "처리결과", why: "[저장] 누름 -> 저장 확인 안 됨", done: "[저장] 1번 누름(다시 누르지 않음)", hint: hint, facts: F3Facts(hwnd) } }
}

; ==========================================================
; [발송업무 칸 찾기] '발송업무' 탭 패널 안 '제목'·'내용' 칸 (패널 밖 같은 이름 칸 = 상담 화면 편집 모드의 다른 '제목' 칸은 덮어쓰지 않음)
;  - [#164 두기] 두 칸이 화면에 안 보이면 크롬에 '보이도록 스크롤' 요청 (화면 밖 발송업무 끌어오기 - 2026-10-22 사용자 요청: 보통 페이지를
;    아래로 내린 채 F3를 눌러 '발송업무' 탭·칸이 화면 위로 밀려나 있음 / 클릭·키 없음, 이미 보이면 크롬이 움직이지 않음)
;  - '제목' 칸이 없고 탭이 있으면 탭을 한 번 누르고 '제목' 칸이 보일 때까지 최대 3초 x 대기배율 (다시 누르지 않음 - 결정 c152)
;  - 탭을 누른 뒤에도 두 칸이 다 안 보이면 한 번 더 끌어오기 / 스크롤 요청을 못 했으면 '제목' 칸이 보일 때 두 칸이 보일 때까지 최대 3초
;    (Q9 답 (나) 남김 - 조건 대기이고 스크롤 요청을 못 하는 화면에서 F3가 멈추지 않게, 실측 ⑨ 뒤 다시 봄 / c153의 '탭만 보이면 끌어오기 건너뛰기'는 뺌)
;  - 7.0.3 (사용자 선택 2026-10-26 - 필요 없는 로직 정리):
;    · 열린 '검색 도구' 서랍이 칸을 덮어도 멈추지 않음 (결정 c162 바뀜 - 칸은 찾아 둔 요소에 바로 커서를 넣고, 키 전 커서·붙여넣기·보내기 전 값 확인이 그대로 막음)
;    · 추천 창 확인은 첫 읽기 한 번만 (스크롤·탭 뒤 다시 보던 것과 대기 조건의 추천 창을 뺌 - 결정 #148 바뀜 / '보내기' 직전 확인은 그대로)
;  - 반환: { act: "ok", scan, startY, tabMinY } / F3Stop(...) / { act: "handled" }
; ==========================================================
F3FindSendFields(hwnd) {
    rect := GetWinRect(hwnd)
    startY  := rect[2] + 200   ; 칸은 창 위 200px 아래만 (주소창·탭 줄 제외)
    tabMinY := rect[2] + 185   ; '발송업무' 탭만: 고정 머리글 아래면 인정 (편집 모드로 페이지가 올라가 탭 cy가 창 기준 191인 업무 PC 실측) - 배율 1.0 상수 (c18, B13)
    hint := F3Hint("발송")
    scrollErr := ""
    Scan() => FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY)
    ScrollToSend(from) {   ; 크롬에 '보이도록 스크롤' 요청 -> 보일 때까지 최대 3초 x 대기배율 (반환: 마지막 읽기 / 0 = 요청 안 함·못 함 - scrollErr에 이유)
        ; 최적화 F3-3 (2026-10-24): 대상은 방금 읽은 결과 from(바로 전 Scan)의 끌어오기 후보에서 고름 (다시 읽지 않음)
        what := FlowScan.ScrollSendIntoView(hwnd, from, startY, tabMinY, &scrollErr)
        if (what == "")
            return 0
        Log("F3   발송업무 " what "이 화면 밖 -> 보이도록 스크롤 요청")
        got := 0
        WaitUntil(() => ((got := Scan()).titleEdit && got.bodyEdit) || (what == "탭" && got.sendTab), WaitMs(3000), 50)
        return got
    }

    s := Scan()
    if (s.recModal)   ; [#148] 첫 읽기에 추천 창이 보이면 누르지 않고 멈춤 (7.0.3: 이 뒤 칸 찾기 중에는 다시 보지 않음)
        return F3Stop("발송업무", "추천 창이 떠 있음 - 추천 창을 먼저 처리", "", hint)
    if (!(s.titleEdit && s.bodyEdit) && (moved := ScrollToSend(s)))
        s := moved
    tabClicked := false   ; 탭 단계를 거쳤는지 (눌렀거나, 이미 선택돼 누르지 않음 - 아래 한 번 더 끌어오기·Q9 대기는 같게)
    if (!s.titleEdit && s.sendTab) {
        ; [점검 X1 2026-10-24] 이미 선택(1)된 '발송업무' 탭은 누르지 않고 '제목' 칸 대기로
        ;  (엔진 ClickAction은 Invoke·이름 있는 기본 동작이 없는 '이미 선택된 항목'을 누르지 않고 실패로 돌려줘(결정 c19 ③) 새로고침으로 멈출 수 있었음
        ;   - 탭의 지원 동작은 업무 PC 실측 전 / 선택 상태는 그 탭 요소 하나만 실시간으로 읽음, 판정 불가(-1)·0이면 지금처럼 누름)
        if (UIAHelper.GetSelectedState(s.sendTab.ref) == 1)
            Log("F3   '발송업무' 탭이 이미 선택됨 -> 누르지 않고 '제목' 칸 대기")
        else if !SafeClick(s.sendTab, 60)
            return { act: "handled" }
        tabClicked := true
        ; '제목' 칸만 보여도 끝 (탭을 화면 가운데로 끌어온 뒤 누르면 '내용' 칸이 화면 아래로 잘릴 수 있음 - 내용 칸은 아래 끌어오기가)
        WaitUntil(() => (s := Scan()).titleEdit, WaitMs(3000), 100)
    }
    if (tabClicked && !(s.titleEdit && s.bodyEdit)) {
        if (moved := ScrollToSend(s))
            s := moved
        else if (s.titleEdit)   ; Q9 (나): 스크롤 요청을 못 했으면 두 칸이 보일 때까지 (v6 그대로)
            WaitUntil(() => ((s := Scan()).titleEdit && s.bodyEdit), WaitMs(3000), 100)
    }
    sErr := (scrollErr != "") ? " (" scrollErr ")" : ""
    ; 제목·내용 칸은 UIA 요소 필수 (추정 좌표로 클릭 후 ^a{Backspace}로 다른 칸을 지우는 사고 방지) / 내용 칸도 제목을 넣기 전에 확인 ('반쯤 된' 화면을 남기지 않음)
    if (!s.titleEdit)
        return F3Stop("발송업무", "'제목' 칸 못 찾음" sErr " - 발송업무 화면인지 확인", "", hint)
    if (!s.bodyEdit)
        return F3Stop("발송업무", "'내용' 칸 못 찾음" sErr " - 발송업무 화면인지 확인", "", hint)
    return { act: "ok", scan: s, startY: startY, tabMinY: tabMinY }
}

; ==========================================================
; [F3 보내기] 팝업 [F3]·[F4] - '발송업무' 패널의 '보내기'를 한 번만 누르고, 제목·내용 칸이 비워지는 것으로 발송 확인 (#146 두기)
;  - 단추: '발송업무' 탭 패널 안 [단추] "보내기" (slds-button slds-button_brand, 사용자 PC 실측 71x33 - 부모가 '발송업무' 패널)
;  - 실제로 고객에게 보내는 되돌릴 수 없는 동작이라 누르기 전에 모두 확인하고, 하나라도 아니면 누르지 않고 멈춤:
;    설정 발송 제목 있음 / 추천 창 없음 / 제목·내용 칸 다시 찾음 / 제목 칸 값 = 설정 제목 / 내용 칸에 글 있음
;    / 패널 안 '보내기' 단추 정확히 1개 + 사용 가능 (그려지는 중이면 1초 x 대기배율까지 기다림) (내용 붙여넣기 확인(1)은 부르는 쪽이 먼저 봄)
;  - 누른 뒤: 두 칸이 비워질 때까지 최대 6초 x 대기배율 (사용자 확인 2026-10-22: 보내면 두 칸이 비워짐)
;    / 안 되면 다시 누르지 않음, 변수삭제 안 함 (두 번 발송 방지) -> 안내만 + 오류 파일(WARN)
;  - 반환: { act: "sent" } / { act: "unconf", rec } / F3Stop(...) / { act: "handled" }
; ==========================================================
F3PressSend(hwnd, startY, tabMinY) {
    global BgStopNote
    hint := F3Hint("보내기")
    sendTitle := SendTitleFinal()   ; 0.6.0 {상담사}를 바꾼 제목 (F3Run이 넣은 글과 같음)
    done := "제목·내용 입력됨, 보내기·변수삭제 안 함 - 확인 뒤 직접 '보내기'"
    if (F3TitleNorm(sendTitle) == "")
        return F3Stop("보내기", "발송 제목(설정 창 발송문구 탭)이 비어 있어 보내기 안 누름", done)
    s := 0
    WaitUntil(() => (s := FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY, true)).recModal || (s.sendBtn && s.sendBtn.enabled != 0), WaitMs(1000), 100)
    if !IsObject(s)
        return { act: "handled" }   ; 첫 확인 전에 중지됨 (비상 중지)
    if (s.recModal)
        return F3Stop("보내기", "추천 창이 떠 있어 보내기 안 누름", done, hint)
    if (!s.titleEdit || !s.bodyEdit)
        return F3Stop("보내기", "제목·내용 칸을 다시 찾지 못해 보내기 안 누름", done, hint)
    if (F3TitleNorm(s.titleEdit.text) !== F3TitleNorm(sendTitle))
        return F3Stop("보내기", "'제목' 칸 값이 발송 제목과 달라 보내기 안 누름", done, hint)
    if (!s.bodyEdit.hasText)
        return F3Stop("보내기", "'내용' 칸이 비어 있어 보내기 안 누름", done, hint)
    if (!s.sendBtn)
        return F3Stop("보내기", "'보내기' 단추 " (s.sendBtnCount ? s.sendBtnCount "개(여럿)" : "못 찾음"), done, hint)
    if (s.sendBtn.enabled == 0)
        return F3Stop("보내기", "'보내기' 단추 사용 불가", done, hint)

    ; 한 번만 누름 - 누르기를 못 하면 SafeClick 쪽 멈춤 안내창에 아래 메모가 붙음 (c156: 보내기 앞 메모는 남김)
    BgStopNote := "제목·내용 입력은 끝났습니다. '보내기'가 눌렸는지(제목·내용 칸이 비워졌는지) 화면을 확인한 뒤, 안 눌렸으면 직접 눌러 주세요. (변수삭제는 하지 않았습니다)"
    Log("F3   보내기 누름")
    if !SafeClick(s.sendBtn, 60)
        return { act: "handled" }

    ; 발송 확인: 제목·내용 칸이 둘 다 비워짐 (칸을 잠깐 못 찾는 다시 그리기 중에는 계속 기다림)
    ;  - 최적화 F3-4 (2026-10-24): 이 확인은 칸 값만 보므로 '보내기' 단추는 받지 않음 (wantBtn false - 확인 읽기마다 페이지 단추 전달을 뺌)
    ;  - F3 점검 send1 (2026-10-30): 값을 실제로 읽은(readOk) 두 칸이 빈 읽기가 두 번 연달아일 때만 확인 (읽기 150ms 늘어남)
    ;    (다시 그리는 순간 칸이 사라지면 값 읽기 실패도 ""로 읽혀, 보내기가 안 됐는데 '완료'·변수삭제로 가던 길)
    e := 0, emptyN := 0
    SentEmpty() {
        e := FlowScan.ScanSendMessageTab(hwnd, startY, tabMinY, true, false)
        ok := e.titleEdit && e.bodyEdit && e.titleEdit.readOk && e.bodyEdit.readOk && !e.titleEdit.hasText && !e.bodyEdit.hasText
        emptyN := ok ? emptyN + 1 : 0
        return (emptyN >= 2)
    }
    if WaitUntil(SentEmpty, WaitMs(6000), 150) {
        Log("F3   발송 확인 (제목·내용 칸 비워짐)")
        return { act: "sent" }
    }
    Log("F3   보내기 뒤 발송 확인 안 됨 (다시 누르지 않음)")
    return { act: "unconf", rec: { stage: "보내기", why: "보내기 누름 -> 제목·내용 칸 비워짐 확인 안 됨", done: "보내기 1번 누름(다시 누르지 않음), 변수삭제 안 함", hint: hint, facts: F3Facts(hwnd) } }
}

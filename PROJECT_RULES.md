# 📋 세일즈포스 상담 자동화 프로젝트 헌법 및 개발 룰북
(Salesforce Automation Project Golden Rules & Architecture)

---

## 🎯 1. 헌법 6대 절대 개발 원칙 (The 6 Golden Rules)

| 번호 | 원칙명 | 핵심 규정 및 구현 지침 |
| :---: | :--- | :--- |
| **Rule 1** | **🚫 전체 화면 절대 고정좌표 금지** | 해상도/창크기/스크롤에 100% 대응하기 위해 **FindText 동적 앵커 기반 상대좌표(`dx, dy`)**만 허용. |
| **Rule 2** | **⚡ 하이브리드 자동화 (Hybrid)** | 모든 UI를 일일이 캡처하지 않고 **화면당 1개의 핵심 앵커만 탐색 후 상대좌표/키보드로 직행**. |
| **Rule 3** | **🎯 세일즈포스 LWC `SafeClick` 표준** | 크롬 이벤트 병합 및 LWC 가상 DOM 씹힘 방지를 위해 **SetCursorPos + Hover 50ms ➔ 미세 BlockInput 고정 ➔ Down(x, y) ➔ Hold 85ms ➔ Up(x, y)** 필수. |
| **Rule 4** | **🛡️ 마우스 제어 & 원위치 복귀 (No Mouse Lock)** | 전체 화면 강제 잠금을 배제하고 매크로 진행 중에도 마우스 자유 이동 보장 (단, 클릭 미스/드래그 변질 방지를 위해 Down~Up 0.08초 동안만 미세 보호) ➔ 완료 후 **원위치 복구**. |
| **Rule 5** | **💻 순수 AutoHotkey v2 초경량 환경** | 클라우드 VDI 및 보안 PC 무설치 구동을 위해 외부 무거운 종속성 없이 **순수 AHK v2 단독 환경** 유지. |
| **Rule 6** | **📁 외부 데이터 분리 (Decoupling)** | 제품군 키워드 등 가변 데이터는 코드가 아닌 **`HK_설정.ahk` 맨 위 설정 구역(제품매핑/증상목록/이력셋/발송문구)으로 관리** (업무 PC로는 텍스트 복사만 가능해 파일은 본 파일 + `HK_설정.ahk` 두 개로 유지). |

---

## 🛠️ 2. 세일즈포스 초강력 클릭 함수 (`SafeClick`)

```ahk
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
    if (!IsMacroRunning || (x == 0 && y == 0))
        return false

    DllCall("SetCursorPos", "int", x, "int", y)
    MouseMove(x, y, 0)
    Sleep(50)

    if (!IsMacroRunning)
        return false

    actualHold := Max(holdMs, 85)

    try BlockInput("MouseMove")
    try {
        Click(x, y, "down")
        Sleep(actualHold)
        Click(x, y, "up")
    } finally {
        try BlockInput("MouseMoveOff")
    }

    Sleep(postWait)
    return true
}
```

### 📋 클립보드 무손실 안전 복원 표준 (`SafeRestoreClipboard`)

```ahk
; ==========================================================
; [클립보드 무손실 안전 복원 함수 (10회 재시도)]
; 브라우저 장문 붙여넣기 뮤텍스 락 및 보안 DLP 프로그램 점유를 극복하는 안전 표준
; ==========================================================
SafeRestoreClipboard(clipAll, clipText) {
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
```

### ⚡ 초고속 앵커 대기 및 캐시 보존 표준 (`WaitAnchor`)

```ahk
; ==========================================================
; [초고속 앵커 대기 및 캐시 보존 표준 (WaitAnchor)]
; 1) 캐시 유효 시: 초반 400ms 동안 캐시 위치(±160px)만 35ms 초고속 폴링 (소요 2~3ms, 전체화면 캡처 배제)
; 2) 루프 대기 중 캐시 보존(keepCacheOnFail): 화면 렌더링 지연 중 섣부른 캐시 삭제 방지
; 3) INI 자동 동기화 & 사전 프리워밍: F12 리로드 후에도 0.05초대 즉각 매칭 유지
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
            if (ok := FindAnchor(name, pat, x1, y1, x2, y2, err, pad, false, true))
                return ok
        }
        if (elapsed >= timeoutMs)
            break
        Sleep(loopStep)
    }
    if (wideFallback)
        return FindAnchor(name, pat, x1, y1, x2, y2, err, pad, true, false)
    if AnchorCache.Has(name)
        AnchorCache.Delete(name)
    return 0
}
```

---

## ⌨️ 3. 메인 단축키 및 자동화 워크플로우 명세

```
[Alt + Q] 전담 상담 세일즈포스 크롬 창 고정 (Lock-on)
      여러 세일즈포스 창 중 상담할 창을 띄워두고 Alt+Q를 누르면 전담 창으로 영구 기억 (다른 창에서 Alt+``를 눌러도 이 창으로 직행)

[Alt + `] 크롬 1번 탭 정보 추출 & 메모장 기록 (1단계)
      상담 창 활성화 ➔ Ctrl+1 (1번 탭) ➔ Ctrl+A/C 복사 ➔ 웹 본문 여백(X:+250, Y:+550) 클릭으로 전체 선택 해제 ➔ 고객명/인입번호/ARS 파싱 ➔ '업무.txt' 메모장 최상단 기록 및 즉시 저장(^s) ➔ Ctrl+2 (2번 탭 전환)
      📌 작업 완료 후 클립보드: [전화번호 (인입번호)] 보존

[Alt + 1] 세일즈포스 상담 입력 12단계 완결 (2단계)
      시작: 🚀 시작 즉시 작동 알림 툴팁 표시 ➔ 기존 잔여 팝업 일괄 클린업 ➔ 계약번호 다중 소스 추출 (1차: 엑셀 활성 셀 복사 / 2차: 직전 클립보드 양식·단일번호 정규식 파싱 / 3차: 업무.txt 현재 고객 블록 자동 추출) ➔ 유효성 공통 검증(7~10자리, 0 시작/더미 12345678/전화번호 차단) ➔ 간접 추출 시 확인 모달 표시
      1부: 크롬 1번 탭 전환 ➔ WaitAnchor 스마트 대기 ➔ 구독여부 연필 클릭 ➔ 같은 자리 재클릭 ➔ {Down}{Enter}로 Y 선택 확정 ➔ 계약번호 입력 ➔ 하단 '검색 도구' 창 상대 영역 탐색 & 클릭 ➔ [제품검색] 탭 ➔ [제품명(중) 검색] 키워드 검색 ➔ 2번 영역(제품명(중)) 선택 ➔ 3번 영역(제품명(소)) 선택
      중간: 📋 [증상 선택 다크 팝업] 표시 (` ~ 5 선택 대기, 30초 자동 닫힘 타이머, 타 프로그램 작업 시 숫자키 미간섭)
      2부: 단축키 선택 ➔ 크롬 재활성화 ➔ AI 추천(창 상대좌표) 클릭 ➔ [증상검색] 탭 ➔ 선택된 키워드 검색 ➔ 소분류 1번 선택 ➔ [저장] 버튼 클릭 ➔ 검색 도구 유틸리티 바 토글 안전 최소화 ➔ 마우스 원위치 복귀 & 완료 알림
      연계: ⏳ 백그라운드에서 세일즈포스 '상담 결과 추천' 모달 팝업(3.png) 자동 감시 시작 (최대 120초) ➔ 모달 감지 시 [상담 결과 추천 선택] 다크 팝업 자동 호출
      📌 작업 완료 후 클립보드: [이전 클립보드 내용으로 완전 복구]

[F2] 상담 결과 추천 메뉴 수동 호출 & 연계 실행
      상담 결과 추천 모달(3.png)이 뜬 상태에서 숫자키 1, 2, 3 선택 시:
      1) 해당 순번 추천 상담유형 행 체크박스 SafeClick
      2) 하단 '( ) 무상' 원형 라디오 버튼 SafeClick
      3) '처리내용' 텍스트 영역 SafeClick (입력 커서 포커스)
      4) 곧바로 [Alt + 2] (이력셋 선택 메뉴 팝업) 자동 실행

[Alt + 2] 이력셋 다크테마 메뉴 팝업 (3단계, 외부 이력셋.txt 연동)
      Alt+2 호출 ➔ ` ~ 9, 0 동적 선택 (30초 자동 닫힘) ➔ {계약번호}, {제품군} 자동 치환된 이력 템플릿 즉시 붙여넣기 ➔ Esc 닫기
      📌 작업 완료 후 클립보드: [이전 클립보드 내용으로 완전 복구]

[Alt + 3] 발송 제목/내용 자동 탐색 & 고속 입력 (4단계)
      1번 스샷 상태에서 Alt+3 ➔ '* 제목' 라벨(또는 발송업무 탭) 창 상단 바 제외 정밀 탐색 ➔ 제목 입력칸 자동 클릭 ➔ 제목 입력 (`[LG전자] 고객님, 안녕하세요.`) ➔ Tab 키로 내용 입력칸 직행 ➔ 내용 템플릿 입력 ➔ 마우스 원위치 복귀 ➔ 변수 관리 다크 팝업 (1: 🧹 변수삭제 / 2: 💾 변수유지, 30초 자동 닫힘)
      📌 작업 완료 후 클립보드: [이전 클립보드 내용으로 완전 복구]

[Alt + 4] 상담 변수 선택 메뉴 팝업 (5단계 - 변수 개별입력 및 수동삭제)
      Alt+4 호출 ➔ ` ~ 3 선택:
      `: 이름 붙여넣기 | 1: 전화번호 붙여넣기 | 2: 계약번호 붙여넣기 | 3: 상담 변수 전체 초기화
      📌 작업 완료 후 클립보드: [선택한 변수 값(이름/전화/계약번호)] 보존

[Esc] 매크로 비상 중지 (Kill Switch)
      매크로 동작 중 글자 미발견/오작동/멈춤/강제중단 시 Esc를 누르면 즉시 올스톱, 세션 변수(고객명/인입번호/계약번호) 및 HUD 보존 후 클린 리셋 (현재 실행 중인 매크로의 백업 클립보드만 정확히 복원)

[F3] 실시간 미니 HUD 온/오프 토글
      마우스 드래그로 원하는 위치 이동 가능하며 이동한 위치를 영구 기억(hud_config.ini 자동 저장), F3 켜고 끄거나 F12 리로드해도 위치 유지

[F4] 자동화 일시정지 / 활성화 토글 (Suspend)
      일반 업무/웹서핑 시 단축키 잠시 비활성화 ↔ 재가동

[F12] 스크립트 새로고침 (Reload)
```

---

## 🎨 4. 무손실 1920x1080 비트맵 DB (FindText Engine)

```ahk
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

; 7) '상담 결과 추천' 모달 전용 무손실 패턴 DB (3.png 실무 화면 기반 정밀 추출)
global FT_상담결과추천 := "|<상담결과추천>*180$95.0000000000000000000000000000408103060C183060C0A4778EEw8W8+7wU0k0U20408102040810k206894l8F664a7c0U20810204081020408100wTwEEwVb257x4y61s0k0U204081020408102008E1W18kX6E8Vb260k0U20408102040810204080w00E00w00U00w00E00s0k0U20408102040810204081"
global FT_상담유형추천 := "|<상담유형추천>*180$79.0000000000000000000000008103060C183060C0A4778EEw8W8+7wU0k0U20408102040810k206894l8F664a7c0U20810204081020408100TUU64Vb257x4y61s0k0U20408102040810200E4A48kX6E8Vb260k0U20408102040810204080w00E00w00U00w00E00s0k0U20408102040810204081"
global FT_추천모달앵커 := FT_상담결과추천 "|" FT_상담유형추천

; 8) '무상' 라디오 버튼 전용 무손실 패턴 DB (3.png 실무 화면 기반 정밀 추출)
global FT_무상_라디오 := "|<무상_라디오>*160$46.0000000000000000000000000000000f000000210000000000000000000010080fY240000wg8g010210xM040c47400g000Cg01000410000v/0000w020vM000081100000w44"
global FT_무상_글자   := "|<무상_글자>*160$25.000000000000w/M8gg8488427623y002p0020x/Y0010fU0w440g220"
global FT_무상        := FT_무상_라디오 "|" FT_무상_글자
```

---

## 📌 5. 핵심 컴포넌트 구현 및 자동화 상태 대장

- ✅ **[상담 결과 추천 자동 감지 및 원클릭 4단 연계 완료]**:
  - `3.png` 스크린샷 1:1 기반 타이틀 앵커 `상담 결과 추천` 동적 감지 (`FT_추천모달앵커`).
  - `Alt + 1` 2부 종료 시 백그라운드 타이머(`StartRecommendWatcher`) 자동 가동 (수동 호출: `F2`).
  - 다크 팝업에서 숫자키 `1`, `2`, `3` 입력 시:
    - 1단: 추천 상담유형 행 체크박스 SafeClick
    - 2단: `( ) 무상` 라디오 버튼 SafeClick
    - 3단: `처리내용` 텍스트 영역 SafeClick (포커스 안착)
    - 4단: `Alt + 2` (이력셋 선택 메뉴 팝업) 자동 실행
- ✅ **[계약번호 다중 소스 추출 & 방어 완료]**:
  - `salesforce_auto.ahk`의 `ProcessStep3_Salesforce()` 최상단
  - 1차 활성 셀 복사 ➔ 2차 클립보드 양식 ➔ 3차 `업무.txt` 현재 고객 블록 한정 추출.
  - 전화번호/더미(12345678)/형식 불일치 사전 차단 및 간접 추출 시 확인 모달 표시.
- ✅ **[팝업 최소화 단계 완료]**:
  - `salesforce_auto.ahk`의 `ProcessStep3_Part2_Symptom()` 13단계
  - 하단 유틸리티 바 `[검색 도구]` 앵커를 안전하게 재클릭(SafeClick)하여 토글 최소화.
- ✅ **[팝업 저장 버튼 단계 완료]**:
  - `salesforce_auto.ahk`의 `ProcessStep3_Part2_Symptom()` 12단계
  - 팝업 우측 상단 `[저장]` 버튼 자동 클릭 (`SafeClick(..., 65, 550)`).
- ✅ **[팝업 키보드 가로채기 방지 및 타임아웃 완료]**:
  - 팝업 열림 시 30초 자동 닫힘 타이머 적용.
  - 타 프로그램(엑셀, 메신저 등) 작업 시 일반 숫자키 타이핑 간섭 100% 방지 (`IsPopupHotKeyAllowed`).

---

## 🤖 6. AI 에이전트 개발 및 검증 체크리스트 (AI Checklist)

신규 기능 추가 또는 코드 수정 시 아래 5개 항목을 필수로 자가 검증합니다:
- [ ] **체크 1**: 전체 화면 기준 절대 고정 좌표가 없는가? (동적 앵커 + 상대좌표인가?)
- [ ] **체크 2**: 모든 클릭에 `SafeClick()` 함수를 사용했는가? (단순 `Click` 금지)
- [ ] **체크 3**: 사용자 편의를 위해 마우스 강제 잠금(`BlockInput`)이 배제되고 안전 복구 로직이 적용되어 있는가?
- [ ] **체크 4**: 미사용 패턴이나 더미 코드가 스크립트에 방치되어 있지 않은가?
- [ ] **체크 5**: 변경 사항이 `PROJECT_RULES.md` 및 `SESSION_SUMMARY.md`에 최신화되었는가?

---

## 🚀 7. 향후 개선사항 백로그 (처음부터 새로 설계한다면 적용할 4대 핵심 아키텍처)
*(사용자가 추후 "개선사항"을 물어볼 때 안내 및 단계별 적용할 아키텍처 메모)*

### ① 픽셀/이미지 클릭(`FindText`) 대신 **Chrome CDP / UIAutomation(`UIA-v2`) 하이브리드 제어**
- **현재 한계**: 화면 이미지를 캡처(`FindText`)하고 상대좌표(`dx, dy`)를 계산해 물리 마우스를 이동시켜 클릭하므로, 창 크기·해상도·스크롤 위치·팝업 가림에 영향을 받음.
- **개선 설계**: AutoHotkey v2용 **`UIA-v2` (UI Automation)** 라이브러리나 **Chrome DevTools Protocol(CDP)**을 도입하여, 마우스를 전혀 움직이지 않고도 브라우저 DOM 내부의 `"구독계약번호"` 입력칸, `"무상"` 라디오 버튼, `"저장"` 버튼을 **요소 이름(Selector/AutomationId)으로 직접 찾아 값 주입 및 클릭**.
- **기대 효과**: 팝업이 화면을 가리거나 창이 다른 모니터에 있어도 **클릭 미스 0%, 실행 속도 3배 이상 향상**.

### ② 단일 `PopupManager` 클래스 기반의 객체지향 팝업 엔진
- **현재 한계**: 팝업마다 `ShowSymptomMenu`, `ShowRecommendMenu`, `ShowHistoryMenu`, `ShowResetConfirmMenu` 등 개별 함수와 전역 플래그로 나뉘어 있음.
- **개선 설계**: 단 하나의 `PopupManager.Show(title, itemsArray, onSelectCallback, position)` 클래스로 통합하여, 어떤 메뉴든 배열만 넘기면 자동으로 `[F1] ~ [F11]` 키 바인딩, 다크 테마 렌더링, 기존 팝업 자동 닫기, `Esc` 취소 처리를 한 곳에서 일괄 수행 (코드 길이 약 300~400줄 단축).

### ③ 상태 머신(State Machine) 기반의 비동기 워크플로우 실행기 (`WorkflowRunner`)
- **현재 한계**: `ProcessStep3_Salesforce` ➔ `ShowSymptomMenu` ➔ `ProcessStep3_Part2_Symptom` ➔ `WatchRecommendModal` ➔ `ProcessRecommendSelect`로 전역 변수(`Step3Context`)를 넘기며 고정 `Sleep()` 대기에 의존함.
- **개선 설계**: 상담 워크플로우를 하나의 `WorkflowRunner` 클래스로 묶어, 고정 `Sleep()` 대신 **각 단계의 화면 조건(특정 버튼/모달 출현)이 충족되는 즉시 다음 단계로 전이**되도록 설계하고, 네트워크 지연 발생 시 해당 단계만 자동 재시도(Retry)하도록 고도화.

### ④ 상대좌표(`dx, dy`) 및 타이밍(`ms`) 데이터의 완전 외부 설정화 (`layout.ini`)
- **현재 한계**: `prodTabX := searchToolX - 480`, `cbX := ancX - 277`, `muY := ancY + 386` 등 픽셀 오프셋과 대기 시간(`Sleep`)이 코드 내부에 하드코딩되어 있음.
- **개선 설계**: 모든 상대좌표 오프셋(`dx, dy`)과 단계별 대기 시간(`ms`)까지 외부 `layout.ini` 설정 파일로 분리하여, 추후 세일즈포스 UI 레이아웃 개편 시 코드 수정 없이 설정 파일만 조정해 즉시 튜닝 가능하도록 구성.


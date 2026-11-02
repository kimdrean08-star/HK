#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [화면 실측 도구 (uia_test.ahk)] - salesforce_auto_v6.ahk 유지보수용 '읽기 전용' 도구
;  - 목적: 업무 PC에서 v6가 보는 화면 요소(이름·종류·좌표·상태·패턴)를 그대로 읽어 결과 창에 보여 줌
;          -> 사용자가 [결과 복사]로 대화창에 붙여 주면, 그 결과로 v6의 요소 이름·판정·클릭 방식을 고침
;  - 단축키 (v6와 함께 켜 두고 씀):
;      F9              화면 점검 - 환경 / v6 핵심 요소 / 서랍 목록 / 드롭다운 옵션 / 추천 표·라디오 / 소프트폰
;      F10             마우스 커서 아래 요소 분석 - 속성·패턴·부모 3단계 + 스크롤 영역(1.2.0) + 'v6 백그라운드 클릭이 쓸 동작' 예상
;      Ctrl+F9         CSMS 화면 전체 구조 - 화면 줄별 모든 요소 + 라벨 -> 값 후보 (글·값은 모양만 - RunCsmsDump, 2026-10-22)
;      Ctrl+F10        누른 뒤 5초 동안 화면 변화 기록 (Ctrl+Shift+F10 = 15초)
;      Ctrl+C / Esc    결과 복사 / 종료 (이 도구 창이 앞에 있을 때만 - 다른 창의 복사·v6 비상 중지(Esc)를 가로채지 않음)
;    ※ v6 선택 팝업(이력셋·발송 문구·증상 선택 등)이 떠 있는 동안은 F9·F10을 받지 않고 v6로 넘김 (팝업의 9·10번 선택 - V6PopupShown)
;    ※ 결과 창은 항상 위에 뜸 -> 크롬 화면 밖에 두고 씀 (크롬 위 좌표를 덮으면 v6 좌표 예비 클릭이 '다른 창이 덮고 있음'으로 멈춤)
;  - 읽기 전용: 클릭·키 입력·포커스·스크롤·UIA 동작(Invoke·Toggle·Select·Expand·SetValue·기본 동작)을 보내지 않음
;              (F10의 클릭 예상도 패턴이 있는지·상태만 읽어 판정 / 보내는 것은 크롬 접근성 깨우기 메시지뿐 - v6와 같음)
;  - 결과에서 가리는 것 (사용자가 결과를 대화창에 붙여 주므로 고객 정보가 나오지 않게):
;      이름·값·항목 상태: 숫자는 *, 줄바꿈은 공백, 40자 넘는 글은 글자 수만 (Mask)
;      창 제목·문서 이름·브라우저 화면(탭 줄·주소창) 요소 이름 / 일반 글(50020) 내용: 글자 수만 (NameOut)
;      탭(50019)·대화상자(50032)·구역(50033) 이름: 글자 수만 (레코드 탭 이름 = 고객 이름·케이스 이름 / v6 이름 목록과 같은 이름만 그대로)
;      (예외: 변화 기록의 알림 글 - 알림 낱말이 든 40자 이하 글만 Mask + 따옴표 안은 글자 수만(AlertOut)
;       / 소프트폰 목록 - 통화 판정 문구 확인용으로 일반 글도 Mask로)
;      CSMS 화면 전체(Ctrl+F9): 글·입력값은 모양만 (〈한3〉 등 - CsmsShape) / 정해진 라벨 낱말을 이어 붙인 글만 그대로 (IsLabelText)
;  - v6 코드와 맞춰야 하는 곳 (v6를 고치면 같이 고침):
;      1) TargetNames / TargetContains / TargetPatterns / SoftCallWords - v6가 찾는 요소 이름
;      2) PredictClick / PredictAction / PredictSameSizeParent(SameRect) / PredictInner
;         = v6 UIAHelper.ClickElement / ClickAction / SameSizeInvokeParent / InnerTarget 판정 순서
;      3) UIAHelper.Wake / Collect - 크롬 읽기 방식 (접근성 깨우기 -> 렌더 창 -> 300ms 뒤 다시 -> 최상위 창의 웹 화면 문서)
;      4) V6PopupShown - v6 PopupManager.Show의 팝업 창 모양 (Gui 옵션 -Caption +Border +ToolWindow)
; ==========================================================
CoordMode("Mouse", "Screen")

; [도구 버전] 2026-10-22 사용자 요청 - 세 자리 '판.기능.수정' (v6 ScriptVersion과 같은 규칙, 이 도구는 1.x)
;  - 결과 첫 줄과 창 제목에 찍힘 -> 붙여 준 결과가 어느 판 도구에서 나온 것인지 구분 / 바뀐 것은 개발 PC 버전기록.md에
;  - 1.0.0 = 읽기 전용으로 간소화한 판(커밋 27d9ec9) / 1.1.0 = Ctrl+F9 CSMS 화면 전체 구조 추가
;  - 1.2.0 = v6 6.3.0 F3 처리결과 이름을 찾는 이름 목록에 추가 (2026-10-23 사용자 선택 - 다른 고객 탭의 처리결과 칸이 읽히는지 확인용)
;            + 변화 기록(Ctrl+F10)에 서랍 목록 행(50024)의 선택 상태 (v6 '선택이 풀리면 새 목록'의 순서 실측용 - 읽기만)
;            + CSMS '고객 계약 목록' 계약번호 읽기 실측용 (2026-10-23 '고객번호 8자리 찾기' 세션 제안, 사용자 요청: 같이 적용)
;              Ctrl+F9 화면 밖 표 칸(모양만)·화면 밖 요소 종류별 개수 / 25로 시작하는 8자리 = 〈계약번호꼴〉 / F10 스크롤 영역(위치·보이는 비율)
;  - 1.3.0 = 변화 기록(Ctrl+F10·Ctrl+Shift+F10)에 상태(status)·진행 표시(progressbar·진행 막대 50012)를 이름과 상관없이 기록 (2026-10-26 AI 추천 로딩 점 실측용 - 예전에는 알림 낱말이 든 상태 글만이라 'Loading'이 빠졌음, 읽기만)
;  - 1.3.1 = 결과 창 '항상 위' 뺌 (2026-10-26 사용자 - 항상 위라 더 불편 / 다른 창 뒤로 갈 수 있음, 단축키는 그대로)
;  - 1.3.2 = Ctrl+F9 라벨 낱말에 '구독고객명'·'조회결과가 없습니다' (2026-10-27 사용자 - CSMS 결과 표 머리글·결과 없음 칸이 모양 대신 글자 그대로, v7 7.3.0 F1 CSMS)
;  - 1.3.3 = HK 팝업 판정(V6PopupShown)에서 HUD 창(CounselingHUD)을 뺌 (2026-11-02 업무 PC 'F10을 누르면 크롬 메뉴가 켜짐' - v7 7.6.0 HUD 테두리 때문에 늘 팝업으로 보여 F9·F10이 꺼졌음)
global ToolVersion := "1.3.3"

; ==========================================================
; [v6가 찾는 요소 이름] - v6와 맞출 곳 1 (v6에서 name == "..." / InStr(name, "...")로 찾는 이름)
;  - TargetNames: 이름이 정확히 같은 것 / TargetContains: 이름에 들어 있는 것 (AI 추천 단추·유/무상 그룹·상담 결과 추천 창)
;  - TargetPatterns: 이름 정규식 (v6 연필 찾기 2순위 - '구독여부'로 시작하고 '편집'으로 끝나는 한 줄 컨테이너 50007, 예: 구독여부Y구독여부 편집
;                    / v6 F3 처리결과 보기 줄 50007, 예: 처리결과응대중처리결과 편집)
;  - SoftCallWords: 소프트폰 통화 판정·제어 문구 (v6 IsSoftphoneInCall / SoftphoneReserveAndCallWait)
;  - AlertKeywords: 변화 기록에서 알림·완료 글(일반 글 50020 등, 40자 이하)을 남길 때 보는 낱말
; ==========================================================
global TargetNames := ["구독여부 편집", "구독여부", "구독계약번호", "구독계약번호 편집", "Y"   ; F2 1부: 구독 콤보·Y 옵션·계약번호
    , "검색 도구", "제품검색", "증상검색", "Search", "최소화", "저장", "초기화"                ; F2 2부: 검색 도구 서랍·저장
    , "처리내용", "무상", "유상"                                                               ; 상담 결과 추천 창
    , "제목", "내용", "발송업무", "보내기"                                                     ; F3 발송업무
    , "처리결과", "처리결과 편집", "기타_기타", "취소"                                         ; F3 처리결과 (v6 6.3.0 ScanResultField - 콤보·연필·목록 항목·편집 아래 [취소])
    , "고객 통합 관리", "입력하세요.", "조회"]                                                 ; F1 CSMS 하단 탭·번호 조회
global TargetContains := ["AI 추천", "유/무상", "상담 결과 추천"]
global TargetPatterns := ["^구독여부.*편집$", "^처리결과.*처리결과 편집$"]   ; 2번째: 처리결과 보기 줄 50007 '처리결과<값>처리결과 편집' (값은 목록 값 - 고객 정보 아님)
global SoftCallWords  := ["통화중", "전화끊기", "업무예약", "콜대기"]
global AlertKeywords  := ["저장", "완료", "성공", "오류", "실패", "추천", "처리되었습니다", "되었습니다", "Saved", "Success", "Error"]

; 결과에 쓰는 글 가리기: 숫자는 * (전화·계약번호 등), 줄바꿈은 공백, 40자 넘으면 글자 수만 (상담 내용·주소 등 긴 글)
Mask(s) {
    s := RegExReplace(RegExReplace(s, "\d", "*"), "[\r\n]+", " ")
    return (StrLen(s) > 40) ? "(" StrLen(s) "자)" : s
}

; 결과에 쓸 요소 이름 (모든 이름 출력은 이것을 거침)
;  - v6 이름 목록과 정확히 같은 이름은 그대로 (정해진 낱말이라 고객 정보가 아님 - F10에서 크롬 자체의 '최소화' 단추 등도 그대로)
;  - 문서(50030)·제목줄(50037)·창 핸들이 있는 요소(크롬 창·렌더 창)·브라우저 화면(탭 줄·주소창 - F10에서 web 0)은 이름이 창(탭) 제목과 같아
;    고객 이름이 들어갈 수 있음 -> 글자 수만 / 일반 글(50020)은 상담 내용이 섞일 수 있어 글자 수만 / 그 밖은 Mask
;    (F9·변화 기록은 웹 화면 안 요소만 읽으므로 web은 F10에서만 씀)
;  - 탭(50019)·대화상자(50032)·구역(50033)도 글자 수만: 세일즈포스 콘솔의 탭 패널(50033) 이름 = 탭(레코드) 이름이라 고객 이름·케이스 이름이 들어가고
;    (개발 PC 실측 2026-10-22: 이름 있는 탭 패널 4개 모두 탭 이름과 같음), 레코드 편집 대화상자 이름('… 편집')도 같음
;    -> Mask(숫자만 *)로는 한글 이름이 그대로 나와서 (변화 기록이 구역·대화상자를 이름과 상관없이 모두 기록함)
;    v6가 찾는 낱말(TargetContains)이 들었으면 그 낱말과 '시작/포함'만 덧붙임 (예: v6 IsRecommendDialog = '상담 결과 추천'으로 시작하는 대화상자)
;    (변화 기록의 나타남·사라짐 판정은 원래 이름으로 만든 키(메모리 안에서만 씀)로 하므로 그대로 됨)
NameOut(name, ct, hwnd := 0, web := true) {
    if (name == "")
        return ""
    for n in TargetNames
        if (name == n)
            return name
    if (!web || hwnd || ct == 50030 || ct == 50037)
        return "(창·탭 제목류 " StrLen(name) "자)"
    if (ct == 50019 || ct == 50032 || ct == 50033) {
        s := "(" (ct == 50019 ? "탭" : ct == 50032 ? "대화상자" : "구역") " " StrLen(name) "자"
        for w in TargetContains
            if (pos := InStr(name, w)) {
                s .= (pos == 1 ? ", 시작='" : ", 포함='") w "'"
                break
            }
        return s ")"
    }
    return (ct == 50020) ? "(글 " StrLen(name) "자)" : Mask(name)
}
ItemName(it) => NameOut(it.name, it.ct, it.hwnd)

; 변화 기록의 알림 글 (알림 낱말이 든 40자 이하 글 - 일반 글인데도 내용을 보여 주는 유일한 예외)
;  - Mask 뒤 따옴표 안은 글자 수만: 세일즈포스 알림은 레코드 이름을 따옴표에 넣음 (예: 연락처 "OOO"이(가) 저장되었습니다. -> 연락처 "(3자)"이(가) ...)
;  - 따옴표: " " / “ ” / ' ' / ‘ ’ / 「 」 / 『 』 (짝이 맞는 것만 - 짝이 없으면 Mask 결과 그대로)
;  - Mask를 먼저 하는 이유: 글자 수 표시의 숫자까지 *로 가려지지 않도록 (Mask 뒤에는 원래 글의 숫자가 남아 있지 않음)
;  - 한계: 따옴표 없이 이름을 넣는 알림 글은 Mask까지만 (그래서 결과를 붙이기 전에 확인해 달라고 안내함)
AlertOut(s) {
    static re := '"[^"]*"|“[^”]*”|`'[^`']*`'|‘[^’]*’|「[^」]*」|『[^』]*』'
    s := Mask(s), out := "", pos := 1
    while (p := RegExMatch(s, re, &m, pos)) {
        out .= SubStr(s, pos, p - pos) SubStr(m[0], 1, 1) "(" (m.Len - 2) "자)" SubStr(m[0], -1)
        pos := p + m.Len
    }
    return out SubStr(s, pos)
}

IsTarget(name) {
    for n in TargetNames
        if (name == n)
            return true
    for n in TargetContains
        if InStr(name, n)
            return true
    for n in TargetPatterns
        if RegExMatch(name, n)
            return true
    return false
}

InRect(r, x, y) => (r.w > 0 && x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h)
; 같은 크기 판정 - v6 UIAHelper.SameSizeInvokeParent를 따라 함: 영역(RECT)의 왼·위·오른·아래 네 변을 각각 ±2px로 비교
;  (x·y·w·h를 각각 ±2px로 보면 경계에서 v6와 달라짐 - 예: 사방으로 2px 큰 테두리는 네 변 비교로는 같고 w·h 비교로는 4px 차이)
SameRect(a, b)  => (Abs(a.x - b.x) <= 2 && Abs(a.y - b.y) <= 2 && Abs(a.x + a.w - b.x - b.w) <= 2 && Abs(a.y + a.h - b.y - b.h) <= 2)

; ==========================================================
; [화면 읽기(UIA) - 읽기 전용]
;  - 동작 메서드(SetFocus = 요소 vtable 3, 패턴의 Invoke·Toggle·Select·Expand = 3, Collapse·기본 동작 = 4, SetValue = 3)는 부르지 않음
;  vtable (IUIAutomationElement, Current): 이름 23 / 종류 21 / 지역화 종류 22 / AutomationId 29 / 클래스 30 / 사용가능 28 / 화면밖 38
;                                  / 영역 43 / 창 핸들 36 / 항목 상태 42 / ARIA 역할 45 / ARIA 속성 46 / 프로세스 20 / 패턴 16
;                                  (Cached 값은 각 번호 + 32: 이름 55 / 종류 53 / 영역 75 ...)
; ==========================================================
class UIAHelper {
    static uia := 0, trueCond := 0, cacheReq := 0, walker := 0, conds := Map(), selCached := false

    static Init() {
        if (this.uia)
            return true
        try {
            this.uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
            tc := 0
            ComCall(21, this.uia, "Ptr*", &tc)                         ; CreateTrueCondition
            this.trueCond := tc
        } catch {
            this.uia := 0
            return false
        }
        ; 크롬이 응답하지 않을 때 요청 하나가 기본값(20초)만큼 붙잡지 않도록 (v6와 같은 연결 3초 / 요청 5초, IUIAutomation2)
        try {
            u2 := ComObjQuery(this.uia, "{34723AFF-0C9D-49D0-9896-7AB52DF8CD8A}")
            ComCall(61, u2, "UInt", 3000)
            ComCall(63, u2, "UInt", 5000)
        }
        ; 캐시 요청: 목록을 받을 때 이 속성들을 한 번에 받아 옴 (요소마다 크롬 왕복 호출을 하지 않음)
        ;  이름 / 종류 / 영역 / 화면밖 / 클래스 / 사용가능 / ARIA 역할 / ARIA 속성 / 항목 상태 / 창 핸들
        try {
            cr := 0
            ComCall(20, this.uia, "Ptr*", &cr)                         ; CreateCacheRequest
            for pid in [30005, 30003, 30001, 30022, 30012, 30010, 30101, 30102, 30026, 30020]
                ComCall(3, cr, "Int", pid)                             ; AddProperty
            this.cacheReq := cr
        }
        ; [1.2.0] 선택됨(SelectionItemIsSelected 30079)도 캐시로 - 변화 기록에서 서랍 행마다 크롬 왕복을 하지 않도록 (4차 점검 지적: 표본 간격이 늘어남)
        ;  따로 넣음 (실패해도 위 캐시 요청은 그대로)
        if (this.cacheReq)
            try {
                ComCall(3, this.cacheReq, "Int", 30079)
                this.selCached := true
            }
        ; 부모로 올라가는 탐색기 (Raw View - v6 Walker()·SameSizeInvokeParent와 같은 것)
        try {
            wk := 0
            ComCall(16, this.uia, "Ptr*", &wk)                         ; get_RawViewWalker
            this.walker := wk
        }
        return true
    }

    ; 크롬 접근성 깨우기 (v6 WakeChromeAccessibility와 같은 방식) / 반환: 렌더 창 핸들 (없으면 0)
    ;  - 렌더 창에 WM_GETOBJECT(150ms 한도) + AccessibleObjectFromWindow -> 크롬이 화면 읽기 트리를 만듦
    ;  - IAccessible 요청은 크롬(chrome.exe)의 렌더 창에만 (v6와 같은 범위)
    ;  - [강제 종료 방지] oleacc.dll을 처음 한 번 LoadLibrary로 올려 두고 내리지 않음
    ;    DllCall은 미리 올라와 있지 않은 DLL을 호출 뒤 바로 내림 -> AccessibleObjectFromWindow가 돌려준 객체의 코드가 사라져
    ;    그 객체를 해제(ObjRelease)하는 순간 try로도 못 막는 메모리 오류로 스크립트가 꺼짐
    ;    (개발 PC 실측 2026-10-22: 크롬 렌더 창·작업 표시줄 모두 재현, 올려 둔 뒤에는 정상 - v6 '해제 때 강제 종료' 실측의 원인으로 봄)
    static Wake(hwnd) {
        static oleacc := DllCall("LoadLibrary", "Str", "oleacc", "Ptr")
        render := 0, exe := ""
        try render := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " hwnd)
        try exe := WinGetProcessName("ahk_id " hwnd)
        if (render && exe = "chrome.exe") {
            res := 0
            if DllCall("SendMessageTimeoutW", "Ptr", render, "UInt", 0x003D, "Ptr", 0, "Ptr", 1, "UInt", 0x0002, "UInt", 150, "Ptr*", &res, "Ptr") {
                iid := Buffer(16, 0), acc := 0
                DllCall("ole32\CLSIDFromString", "WStr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr", iid)   ; IID_IAccessible
                if (DllCall("oleacc\AccessibleObjectFromWindow", "Ptr", render, "UInt", 0xFFFFFFFC, "Ptr", iid, "Ptr*", &acc) == 0 && acc)
                    ObjRelease(acc)
            }
        }
        return render
    }

    static FromHandle(h) {
        el := 0
        if (h && this.Init())
            try ComCall(6, this.uia, "Ptr", h, "Ptr*", &el)            ; ElementFromHandle
        return el
    }

    static FromPoint(x, y) {
        el := 0
        if this.Init()
            try ComCall(7, this.uia, "Int64", (y << 32) | (x & 0xFFFFFFFF), "Ptr*", &el)   ; ElementFromPoint (POINT를 값으로)
        return el
    }

    ; 하위 요소 전체 (TreeScope_Descendants) - 캐시 요청이 있으면 FindAllBuildCache(8), 없으면 FindAll(6) / cond 0 = 전체
    static FindAll(root, cond := 0) {
        arr := 0, c := cond ? cond : this.trueCond
        if (this.cacheReq) {
            try ComCall(8, root, "Int", 4, "Ptr", c, "Ptr", this.cacheReq, "Ptr*", &arr)
        } else {
            try ComCall(6, root, "Int", 4, "Ptr", c, "Ptr*", &arr)
        }
        return arr
    }

    ; 창의 요소 목록 -> [{el(해제 필요 - ReleaseItems), name, ct, rc, off, cls, en, role, aria, stat, hwnd}]
    ;  - 읽는 순서 (v6와 같음): 렌더 창(Chrome_RenderWidgetHostHWND1) -> 비면 300ms 뒤 다시 깨워 한 번 더 -> 그래도 비면 크롬 최상위 창
    ;    '비었다' = 요소 5개 미만 + 조건 스캔이면 단추(50000)도 없음 (v6 GetRootAndArrayInner의 빈 트리 판정과 같은 기준 - Filled)
    ;  - 최상위 창에서는 창 전체가 아니라 '웹 화면 문서'(화면 안의 가장 큰 문서 50030, TopDoc)의 하위만 읽음
    ;    -> 렌더 창에서 읽은 것과 같은 범위 (탭 줄·주소창 등 브라우저 화면은 빠짐 - 탭 이름 = 창 제목이라 결과에 섞이지 않게)
    ;    (개발 PC 크롬 155 실측 2026-10-22: 렌더 창이 숨은 1636x44 띠 하나뿐이고 하위 요소 0개일 때가 있음 -> 최상위 창 1080개 중 문서 하위 1019개
    ;     / 같은 날 다른 시험에서는 렌더 창에서 바로 읽히기도 함 - 두 경우 모두 이 순서로 처리, 결과의 '읽은 창'에 표시)
    ;    ※ v6도 2026-10-22 검토 수정부터 같은 방식(최상위 창의 웹 문서 하위만, 기존 빈 화면 기준 통과 때만 채택)으로 읽음
    ;      (그 전 v6는 최상위 창 전체를 읽어 크롬 자체 단추(예: 창 '최소화')도 이름 후보가 됐음)
    ;  - info.src: 읽은 곳 / info.top: 최상위 창에서 읽었는지 / info.web: 웹 화면 영역 (렌더 창 요소 또는 문서의 영역)
    ;  - cond: 0 = 전체 / 조건 = 그 조건에 맞는 요소만 (변화 기록) / onlyTop: 렌더 창을 건너뛰고 최상위 창만 (변화 기록 2회째부터)
    static Collect(hwnd, &info, cond := 0, onlyTop := false) {
        info := { src: "읽지 못함 (렌더 창이 비었고 최상위 창에 웹 화면 문서 없음)", top: false, web: { x: 0, y: 0, w: 0, h: 0 } }
        items := []
        if !this.Init()
            return items
        arr := 0, len := 0
        render := this.Wake(hwnd)
        if (render && (rEl := this.FromHandle(render))) {
            Loop (onlyTop ? 0 : 2) {
                if (A_Index == 2) {
                    Sleep(300)
                    this.Wake(hwnd)
                }
                len := 0
                if (arr := this.FindAll(rEl, cond))
                    try ComCall(3, arr, "Int*", &len)
                if (arr && this.Filled(arr, len, cond))
                    break
                if (arr)
                    ObjRelease(arr), arr := 0
            }
            if (arr)
                info.src := "렌더 창", info.web := this.Rect(rEl)
            ObjRelease(rEl)
        }
        if (!arr && (doc := this.TopDoc(hwnd, &docRc))) {
            arr := this.FindAll(doc, cond)
            ObjRelease(doc)
            info.src := "최상위 창의 웹 화면 문서 (" (onlyTop ? "렌더 창 건너뜀" : render ? "렌더 창 비어 있음" : "렌더 창 없음") ")"
            info.top := true, info.web := docRc
        }
        if (!arr)
            return items
        len := 0, k := this.cacheReq ? 32 : 0                          ; 캐시로 받았으면 Cached 값(번호 + 32)
        try ComCall(3, arr, "Int*", &len)
        Loop len {
            el := 0
            try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            items.Push({ el: el, name: Trim(this.Str(el, 23, k)), ct: this.Num(el, 21, k, 0), rc: this.Rect(el, k)
                       , off: this.Num(el, 38, k), cls: this.Str(el, 30, k), en: this.Num(el, 28, k)
                       , role: this.Str(el, 45, k), aria: this.Str(el, 46, k), stat: this.Str(el, 42, k)
                       , hwnd: this.Num(el, 36, k, 0, "Ptr*") })
        }
        ObjRelease(arr)
        return items
    }

    ; 렌더 창에서 받은 목록이 '비지 않았는지' (v6 GetRootAndArrayInner의 빈 트리 판정을 따라 함)
    ;  - 5개 이상이면 찼음 / 5개 미만이면: 전체 스캔은 빈 것 / 조건 스캔은 단추(50000)가 하나라도 있으면 찼음
    ;    (필터 스캔은 결과가 적은 게 정상일 수 있어서 - v6는 루트 아래 단추를 따로 찾지만, 변화 기록 조건에는 단추가 들어 있어
    ;     받은 목록 안에서 찾아도 결과가 같음 / 렌더 창 띠에 요소가 몇 개만 남은 경우 띠만 읽고 끝나지 않도록)
    static Filled(arr, len, cond) {
        if (len >= 5)
            return true
        if (!cond)
            return false
        k := this.cacheReq ? 32 : 0
        Loop len {
            e := 0
            try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
            if (!e)
                continue
            t := this.Num(e, 21, k, 0)
            ObjRelease(e)
            if (t == 50000)
                return true
        }
        return false
    }

    ; 최상위 창의 웹 화면 문서 = 화면 안의 가장 큰 문서(50030) 요소 (돌려준 요소는 호출부가 해제 / 없으면 0, rc = 그 영역)
    static TopDoc(hwnd, &rc) {
        rc := { x: 0, y: 0, w: 0, h: 0 }, best := 0, arr := 0, len := 0
        if !(tEl := this.FromHandle(hwnd))
            return 0
        cond := this.OrCond("doc", [[30003, 50030]])                   ; 못 만들면(32비트) 전체에서 고름
        try ComCall(6, tEl, "Int", 4, "Ptr", cond ? cond : this.trueCond, "Ptr*", &arr)   ; FindAll(하위 전체)
        ObjRelease(tEl)
        if (arr)
            try ComCall(3, arr, "Int*", &len)
        Loop len {
            e := 0
            try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
            if (!e)
                continue
            r := this.Rect(e)
            if (this.Num(e, 21, 0, 0) == 50030 && this.Num(e, 38) != 1 && r.w * r.h > rc.w * rc.h) {
                if (best)
                    ObjRelease(best)
                best := e, rc := r
            } else {
                ObjRelease(e)
            }
        }
        if (arr)
            ObjRelease(arr)
        return best
    }

    ; 웹 화면 영역만 (F10용) / 못 찾으면 영역 0 / src: 어느 창에서 정했는지 (F10 결과에 표시)
    ;  - 렌더 창 요소에 자식이 있으면(트리가 살아 있음) 그 영역 / 아니면 최상위 창의 웹 화면 문서 영역
    ;    (Collect의 '5개 이상' 기준과 달리 자식 1개만 봄 - F10은 목록을 읽지 않고 영역만 필요해서 가볍게)
    static WebRect(hwnd, &src := "") {
        web := { x: 0, y: 0, w: 0, h: 0 }, child := 0, src := "정하지 못함 (렌더 창이 비었고 최상위 창에 웹 화면 문서 없음)"
        if ((render := this.Wake(hwnd)) && (rEl := this.FromHandle(render))) {
            try ComCall(5, rEl, "Int", 2, "Ptr", this.trueCond, "Ptr*", &child)   ; FindFirst(TreeScope_Children)
            if (child)
                ObjRelease(child), web := this.Rect(rEl), src := "렌더 창"
            ObjRelease(rEl)
        }
        if (!web.w && (doc := this.TopDoc(hwnd, &web)))
            ObjRelease(doc), src := "최상위 창의 웹 화면 문서"
        return web
    }

    ; 속성 읽기 - idx: 실시간(Current) vtable 번호 / k = 32 이면 캐시(Cached) 값 (Cached 번호 = Current + 32, Collect 목록 전용)
    ;  (F10·클릭 예상은 실시간 값 - v6 판정 함수들도 실시간 값을 씀)
    static Str(el, idx, k := 0) {
        b := 0
        try ComCall(idx + k, el, "Ptr*", &b)
        return this.TakeBStr(b)
    }
    static Num(el, idx, k := 0, def := -1, type := "Int*") {
        v := def
        try ComCall(idx + k, el, type, &v)
        return v
    }
    static Rect(el, k := 0) {            ; 영역 {x, y, w, h} (화면 좌표)
        b := Buffer(16, 0)
        try ComCall(43 + k, el, "Ptr", b)
        l := NumGet(b, 0, "Int"), t := NumGet(b, 4, "Int")
        return { x: l, y: t, w: NumGet(b, 8, "Int") - l, h: NumGet(b, 12, "Int") - t }
    }
    ; [1.2.0] Collect로 받은 요소의 캐시된 '선택됨' 값: 1 / 0 / -1 = 캐시 없음·지원 안 함 (크롬 왕복 없음)
    ;  - GetCachedPropertyValueEx(ignoreDefaultValue = 1): 선택 패턴이 없는 요소는 기본값(0) 대신 '지원 안 함'을 받아 -1로 (PatState와 같게)
    static CachedSel(el) {
        if (!this.selCached)
            return -1
        v := Buffer(24, 0), r := -1
        try {
            ComCall(13, el, "Int", 30079, "Int", 1, "Ptr", v)
            if (NumGet(v, 0, "UShort") == 11)                          ; VT_BOOL
                r := NumGet(v, 8, "Short") ? 1 : 0
        }
        DllCall("oleaut32\VariantClear", "Ptr", v)
        return r
    }
    static Pat(el, id) {                 ; 패턴 (없으면 0 / 받은 것은 호출부가 ObjRelease)
        p := 0
        try ComCall(16, el, "Int", id, "Ptr*", &p)                     ; GetCurrentPattern
        return p
    }
    static TakeBStr(b) {                 ; BSTR -> 문자열 + 해제
        if (!b)
            return ""
        s := StrGet(b, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", b)
        return s
    }

    ; 속성 조건 OR 묶음 - specs: [[속성 번호, 값(숫자 또는 글)], ...] / key마다 한 번만 만듦
    ;  - 실패하거나 32비트면 0 (호출부는 전체에서 고름 - 32비트는 VARIANT 전달 방식이 달라 기존처럼 전체 스캔)
    ;  - 해제: 묶음(acc)과 방금 만든 조건(c)을 예외 경로에서도 풂 (묶기(CreateOrCondition)가 예외를 던지면 c가 아직 남아 있음)
    ;    -> c는 묶음에 넘긴 뒤 바로 0으로 비워, catch에서 두 번 풀지 않게 함
    static OrCond(key, specs) {
        if this.conds.Has(key)
            return this.conds[key]
        acc := 0, c := 0
        if (A_PtrSize == 8 && this.Init()) {
            try {
                for sp in specs {
                    v := Buffer(24, 0), bstr := 0, c := 0
                    if IsInteger(sp[2]) {
                        NumPut("UShort", 3, v, 0), NumPut("Int", sp[2], v, 8)                  ; VT_I4
                    } else {
                        bstr := DllCall("oleaut32\SysAllocString", "WStr", sp[2], "Ptr")
                        NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)                   ; VT_BSTR
                    }
                    try ComCall(23, this.uia, "Int", sp[1], "Ptr", v, "Ptr*", &c)             ; CreatePropertyCondition
                    if (bstr)
                        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
                    if (!c)
                        throw Error("조건 만들기 실패")
                    if (!acc) {
                        acc := c, c := 0
                    } else {
                        o := 0
                        ComCall(28, this.uia, "Ptr", acc, "Ptr", c, "Ptr*", &o)                 ; CreateOrCondition (실패하면 catch로 - acc·c 둘 다 풂)
                        ObjRelease(acc), ObjRelease(c), acc := o, c := 0
                        if (!acc)
                            throw Error("조건 묶기 실패")
                    }
                }
            } catch {
                if (c)
                    ObjRelease(c)
                if (acc)
                    ObjRelease(acc)
                acc := 0
            }
        }
        return this.conds[key] := acc
    }
}

ReleaseItems(items) {
    for it in items
        try ObjRelease(it.el)
}

HasPat(el, id) {
    if (p := UIAHelper.Pat(el, id)) {
        ObjRelease(p)
        return true
    }
    return false
}

; 패턴 상태 하나 (패턴이 없거나 못 읽으면 -1): 10005 펼침(0 접힘/1 펼침/2 일부/3 하위 없음) / 10010 선택(1/0) / 10015 체크(0/1/2 일부)
PatState(el, id) {
    static getter := Map(10005, 5, 10010, 6, 10015, 4)                 ; 상태 읽기 vtable (get_Current...State / IsSelected)
    v := -1
    if (p := UIAHelper.Pat(el, id)) {
        try ComCall(getter[id], p, "Int*", &v)
        ObjRelease(p)
    }
    return v
}

; 지원 패턴 목록 + 상태 + 값 + 기본 동작 이름 (읽기만 - 패턴의 동작 메서드는 부르지 않음 / 패턴마다 한 번만 받음)
;  - [패턴 번호, 이름, 상태 읽기 vtable, 담을 칸]: 체크 get_CurrentToggleState 4 / 펼침 get_CurrentExpandCollapseState 5 / 선택 get_CurrentIsSelected 6
;  - 값 패턴: get_CurrentValue 4 / get_CurrentIsReadOnly 5 / LegacyIAccessible: get_CurrentDefaultAction 15
PatInfo(el) {
    static pats := [[10000, "Invoke"], [10015, "Toggle", 4, "tog"], [10005, "ExpandCollapse", 5, "exp"], [10010, "SelectionItem", 6, "sel"]
                  , [10002, "Value"], [10018, "LegacyIAccessible"]]
    r := { list: "", act: "", hasVal: false, val: "", ro: -1, exp: -1, sel: -1, tog: -1 }
    for pn in pats {
        if !(p := UIAHelper.Pat(el, pn[1]))
            continue
        r.list .= (r.list != "" ? "," : "") pn[2]
        b := 0, v := -1
        if (pn[1] == 10002) {
            try ComCall(4, p, "Ptr*", &b)
            try ComCall(5, p, "Int*", &v)
            r.hasVal := true, r.val := UIAHelper.TakeBStr(b), r.ro := v
        } else if (pn[1] == 10018) {
            try ComCall(15, p, "Ptr*", &b)
            r.act := UIAHelper.TakeBStr(b)
        } else if (pn.Length == 4) {
            try ComCall(pn[3], p, "Int*", &v)
            r.%pn[4]% := v
        }
        ObjRelease(p)
    }
    return r
}

; 상태 글 (펼침·선택·체크 + 값) - 해당 없는 것은 빼고 / 일반 글(50020)의 값은 내용이라 빼고
StateText(p, ct) {
    s := (p.act != "" ? " 기본동작='" p.act "'" : "") (p.exp != -1 ? " 펼침=" p.exp : "")
       . (p.sel != -1 ? " 선택=" p.sel : "") (p.tog != -1 ? " 체크=" p.tog : "")
    if (p.hasVal && ct != 50020)
        s .= " 값='" Mask(p.val) "' 읽기전용=" p.ro
    return s
}

; 목록 한 줄: [종류] '이름' 창기준(x,y wxh) 화면밖 사용가능 role aria 상태 class
;  - maskOnly: 이름을 NameOut 대신 Mask로만 (소프트폰 일반 글 - 통화 판정 문구 확인용 예외)
ItemLine(it, wx, wy, maskOnly := false) {
    s := "[" it.ct "] '" (maskOnly ? Mask(it.name) : ItemName(it)) "' 창기준(" (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h ") 화면밖=" it.off " 사용가능=" it.en
    s .= (it.role != "" ? " role=" it.role : "") (it.aria != "" ? " aria=" it.aria : "") (it.stat != "" ? " 상태=" Mask(it.stat) : "")
    s .= (it.cls != "" ? " class=" SubStr(it.cls, 1, 50) : "")
    return s
}

; ==========================================================
; [v6 백그라운드 클릭 예상] - v6와 맞출 곳 2 (판정만 - 동작은 보내지 않음)
;  - v6 UIAHelper.ClickElement(el, x, y) 순서를 그대로 따라 '이 요소를 누르면 어떤 동작을 쓸지 / 못 누르면 왜'를 글로 돌려줌
;    1) 콤보(50003)면 같은 크기로 감싼 바깥 요소 중 Invoke가 있는 것 (SameSizeInvokeParent) -> 감싼 단추 Invoke
;    2) direct 9종이 아니면 안쪽 요소 (InnerTarget: 안쪽 체크·라디오가 딱 하나면 그것 / 아니면 좌표를 담은 가장 작은 것) -> 그 요소의 동작
;    3) 대상 자체의 동작 (ClickAction) / 없으면 못 누름 (v6는 멈춤 안내)
;  - x, y: v6 SafeClick이 보통 넘기는 스캔 영역의 중심 -> 여기서도 요소 중심
; ==========================================================
PredictClick(el) {
    static direct := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1)
    ct := 0
    try ComCall(21, el, "Int*", &ct)
    if (!ct)
        return "판정 불가: 요소 종류를 읽지 못함 (v6: 사라진 요소 -> 같은 종류·같은 자리 요소를 한 번 다시 찾음)"
    if (ct == 50003 && (lv := PredictSameSizeParent(el)))
        return "감싼 단추 Invoke (같은 크기 부모 " lv "단계 - ClickElement 콤보 처리 / Invoke가 실패하면 이 요소 자체: " PredictAction(el) ")"
    rc := UIAHelper.Rect(el)
    if (!direct.Has(ct) && (inner := PredictInner(el, rc.x + rc.w // 2, rc.y + rc.h // 2, &kind))) {
        ict := 0
        try ComCall(21, inner, "Int*", &ict)
        how := PredictAction(inner)
        ObjRelease(inner)
        if (how != "")
            return kind "(종류 " ict ")에 " how " (InnerTarget -> ClickAction)"
    }
    how := PredictAction(el)
    return (how != "") ? how " (ClickAction)"
        : "못 누름: 이 요소(종류 " ct ")에 누를 동작이 없음 (Invoke·기본 동작·Toggle·펼치기·Select 모두 없음) -> v6는 멈춤 안내"
}

; v6 UIAHelper.ClickAction 판정 순서 (첫 후보 이름만 - v6는 앞 동작이 실패(예외)하면 다음 것을 시도)
;  입력칸(50004) 포커스 / Invoke / 기본 동작(이름이 있을 때만) / [목록·트리 항목·탭·라디오 제외] Toggle -> 펼치기·접기(현재 상태 반대) / Select
PredictAction(el) {
    static items := Map(50007, 1, 50013, 1, 50019, 1, 50024, 1)
    ct := 0
    try ComCall(21, el, "Int*", &ct)
    if (ct == 50004)
        return "포커스(SetFocus)"
    if HasPat(el, 10000)
        return "Invoke"
    if (p := UIAHelper.Pat(el, 10018)) {
        b := 0
        try ComCall(15, p, "Ptr*", &b)                                 ; get_CurrentDefaultAction
        ObjRelease(p)
        if ((act := UIAHelper.TakeBStr(b)) != "")
            return "기본 동작('" act "')"
    }
    if (!items.Has(ct)) {
        if HasPat(el, 10015)
            return "Toggle"
        st := PatState(el, 10005)
        if (st == 0)
            return "Expand(펼치기)"
        if (st == 1 || st == 2)
            return "Collapse(접기)"
    }
    return HasPat(el, 10010) ? "Select" : ""
}

; v6 UIAHelper.SameSizeInvokeParent: 같은 크기(네 변 ±2px - SameRect)로 감싼 부모(2단계까지) 중 Invoke가 있는 것 -> 그 단계 (없으면 0)
PredictSameSizeParent(el) {
    if !(wk := UIAHelper.walker)
        return 0
    r0 := UIAHelper.Rect(el)
    cur := el
    ObjAddRef(cur)
    Loop 2 {
        p := 0
        try ComCall(3, wk, "Ptr", cur, "Ptr*", &p)                     ; GetParentElement
        ObjRelease(cur), cur := p
        if (!cur)
            return 0
        if !SameRect(UIAHelper.Rect(cur), r0)
            break
        if HasPat(cur, 10000) {
            ObjRelease(cur)
            return A_Index
        }
    }
    ObjRelease(cur)
    return 0
}

; v6 UIAHelper.InnerTarget: 안쪽 클릭 대상(9종) 중 체크·라디오가 딱 하나면 그것 / 아니면 (x, y)를 담은 가장 작은 것 (돌려준 요소는 호출부가 해제)
PredictInner(el, x, y, &kind) {
    static isType := Map(50000, 1, 50002, 1, 50003, 1, 50004, 1, 50005, 1, 50007, 1, 50013, 1, 50019, 1, 50024, 1), specs := []
    if (!specs.Length)
        for t in isType
            specs.Push([30003, t])
    kind := "", arr := 0, len := 0
    cond := UIAHelper.OrCond("inner", specs)
    try ComCall(6, el, "Int", 4, "Ptr", cond ? cond : UIAHelper.trueCond, "Ptr*", &arr)   ; FindAll(하위 전체)
    if (!arr)
        return 0
    try ComCall(3, arr, "Int*", &len)
    checks := 0, check := 0, best := 0, bestArea := 0
    Loop len {
        e := 0, ect := 0
        try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &e)
        if (!e)
            continue
        try ComCall(21, e, "Int*", &ect)
        if isType.Has(ect) {                                           ; 조건을 못 만든 경우(32비트)에도 같은 9종만
            if (ect == 50002 || ect == 50013) {
                checks++
                if (!check)
                    check := e, ObjAddRef(e)
            }
            r := UIAHelper.Rect(e), area := r.w * r.h
            if (area > 0 && InRect(r, x, y) && (!best || area < bestArea)) {
                if (best)
                    ObjRelease(best)
                best := e, bestArea := area
                ObjAddRef(e)
            }
        }
        ObjRelease(e)
    }
    ObjRelease(arr)
    if (checks == 1) {
        if (best)
            ObjRelease(best)
        kind := "안쪽 체크"
        return check
    }
    if (check)
        ObjRelease(check)
    kind := "안쪽에서 중심을 담은 가장 작은 요소"
    return best
}

; ==========================================================
; [결과 창 GUI]
; ==========================================================
global TestGui := Gui("", "🔬 화면 실측 도구 (uia_test v" ToolVersion ")")   ; 1.3.1: '항상 위' 뺌 (사용자 2026-10-26 - 세일즈포스를 가려 불편)
TestGui.BackColor := "1E1E1E"
TestGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
TestGui.Add("Text", "x15 y12 w650", "🔬 v6 유지보수용 화면 실측 - 이 도구는 화면을 읽기만 합니다 (클릭·입력 없음)")
TestGui.SetFont("s9 norm cCCCCCC", "Malgun Gothic")
; 안내 4줄 (줄마다 너비를 재 봄: 96 DPI에서 가장 긴 줄 607px / 650 - 125%·150%에서도 비율이 같아 줄이 접히지 않음, 높이 68 = 150%에서 4줄)
;  - 3줄째: v6 선택 팝업이 떠 있으면 F9·F10을 v6에 넘김 (V6PopupShown - 단정적인 '함께 켜도 됨' 대신 실제 조건)
;  - 4줄째: 이 창은 항상 위에 뜸 -> 크롬 위 좌표를 덮으면 v6 좌표 예비 클릭(ClickAt: F2 2부 서랍 최소화·저장)이 '그 좌표를 다른 창이 덮고 있음'으로 멈춤
TestGui.Add("Text", "x15 y38 w650 h68", "• [F9] 화면 점검   • [F10] 커서 아래 요소 분석   • [Ctrl+F9] CSMS 화면 전체 구조 (값은 모양만)`n"
    . "• [Ctrl+F10] 5초 변화 기록 / [Ctrl+Shift+F10] 15초   • 결과 복사: 단추 / 이 창에서 Ctrl+C   • 종료: 이 창에서 Esc`n"
    . "• v6와 함께 켜 둘 수 있음 - v6 선택 팝업이 떠 있는 동안은 F9·F10을 v6(팝업 9·10번 선택)로 넘김`n"
    . "• 이 창은 크롬 밖에 두세요 (크롬을 덮으면 v6 좌표 클릭이 멈출 수 있음)   • 숫자는 *, 40자 넘는 글은 글자 수만")
; 단추 6개 (너비 103 + 간격 6 - 2026-10-22 'CSMS 전체' 단추 추가로 124 -> 103)
TestGui.Add("Button", "x15 y110 w103 h30", "[F9] 화면 점검").OnEvent("Click", (*) => RunScreenCheck())
TestGui.Add("Button", "x124 y110 w103 h30", "[F10] 커서 요소").OnEvent("Click", (*) => RunCursorInspect())   ; 마우스로 누르면 이 창 위라 안내만 (RunCursorInspect)
TestGui.Add("Button", "x233 y110 w103 h30", "CSMS 전체").OnEvent("Click", (*) => RunCsmsDump())   ; CSMS 탭이 앞인 크롬 창을 찾아 읽음 (CsmsWindow)
TestGui.Add("Button", "x342 y110 w103 h30", "변화 기록 5초").OnEvent("Click", (*) => RunChangeRecord(5000))
TestGui.Add("Button", "x451 y110 w103 h30", "변화 기록 15초").OnEvent("Click", (*) => RunChangeRecord(15000))
TestGui.Add("Button", "x560 y110 w105 h30", "결과 복사").OnEvent("Click", (*) => CopyLog())
TestGui.SetFont("s9 norm cWhite", "Consolas")
global LogEdit := TestGui.Add("Edit", "x15 y150 w650 h380 ReadOnly Multi VScroll Background121212",
    "대기 중...`r`n`r`n0) 이 창을 크롬 화면 밖(다른 모니터·작업 표시줄 옆 등)으로 옮겨 두세요"
    . "`r`n   (항상 위에 뜨는 창이라, 크롬을 덮으면 v6가 좌표로 누르는 단계(F2 서랍 최소화·저장)가 '다른 창이 덮고 있음'으로 멈출 수 있음)"
    . "`r`n1) 세일즈포스(또는 CSMS 탭) 크롬 창을 클릭한 뒤 [F9] - 화면 점검"
    . "`r`n2) 확인할 단추·입력칸 위에 마우스를 올리고 키보드 [F10] - 그 요소 분석 (v6가 어떻게 누를지 예상 포함)"
    . "`r`n   ([F10] 단추는 누르는 순간 마우스가 이 창 위라 쓸 수 없음 - 키보드 F10으로)"
    . "`r`n3) [Ctrl+F10]을 누르고 5초 안에 확인할 동작(저장 / 서랍 열기 / 드롭다운 열기) - 화면 변화 기록"
    . "`r`n   (AI 추천처럼 5초 넘게 걸리면 Ctrl+Shift+F10 = 15초)"
    . "`r`n4) CSMS 탭에서 고객을 조회해 정보가 보이는 상태로 [Ctrl+F9] - CSMS 화면 전체 구조 (글·값은 모양만)"
    . "`r`n5) [결과 복사]로 복사해 대화창에 붙여 주세요 (고객 이름이 보이면 가려 주세요)"
    . "`r`n`r`n※ 단축키로 쓰면 앞에 있는 크롬 창을 읽습니다 (단추로 쓰면 제목에 Salesforce·콜센터가 든 크롬 창)"
    . "`r`n※ v6 선택 팝업(이력셋·발송 문구·증상 선택 등)이 떠 있는 동안 F9·F10은 v6 팝업 선택으로 갑니다 (이 도구는 받지 않음)")
TestGui.OnEvent("Close", (*) => ExitApp())
TestGui.Show("w680 h546")

SetLog(text) {
    LogEdit.Value := StrReplace(text, "`n", "`r`n")
}

CopyLog() {
    A_Clipboard := LogEdit.Value
    ToolTip("📋 결과가 클립보드에 복사되었습니다!")
    SetTimer(() => ToolTip(), -1500)
}

; 점검 대상 크롬 창: 앞에 있는 크롬 창(소프트폰 제외 - CSMS 탭이 앞이면 그 화면, 크롬은 앞 탭만 읽힘)
;  -> 없으면 제목에 'Salesforce'/'콜센터'가 든 크롬 창 (소프트폰·AI상담비서 제외 - v6 상담창 찾기와 같은 기준)
TargetChrome() {
    h := WinActive("ahk_exe chrome.exe")
    try {
        if (h && !InStr(WinGetTitle("ahk_id " h), "Softphone"))
            return h
    }
    for hwnd in WinGetList("ahk_exe chrome.exe") {
        try {
            t := WinGetTitle("ahk_id " hwnd)
            if (!InStr(t, "Softphone") && !InStr(t, "AI상담비서") && RegExMatch(t, "i)Salesforce|콜센터"))
                return hwnd
        }
    }
    return 0
}

; ==========================================================
; [F9] 화면 점검 - 환경 / v6 핵심 요소 / 서랍 목록 / 드롭다운 옵션 / 추천 표·라디오 / 소프트폰
; ==========================================================
RunScreenCheck() {
    hwnd := TargetChrome()
    if (!hwnd) {
        SetLog("⚠️ 크롬 창을 찾지 못했습니다. 점검할 크롬 창(세일즈포스 / CSMS 탭)을 클릭한 뒤 F9를 눌러주세요.")
        return
    }
    SetLog("🔍 화면을 읽는 중... (요소가 많으면 몇 초 걸립니다)")
    t0 := A_TickCount
    title := ""
    try title := WinGetTitle("ahk_id " hwnd)
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
    winDpi := 0
    try winDpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
    out := "=== 🔍 F9 화면 점검 (" FormatTime(, "HH:mm:ss") " · uia_test v" ToolVersion ") ===`n"
    out .= "[환경] AHK " A_AhkVersion " " (A_PtrSize * 8) "비트 / 시스템 DPI " A_ScreenDPI " / 주 화면 " A_ScreenWidth "x" A_ScreenHeight "`n"
    out .= "[환경] 크롬 창 " wx "," wy " " ww "x" wh " / 최대화=" WinGetMinMax("ahk_id " hwnd) " / 창 DPI " winDpi
         . " / 앞 탭: " (InStr(title, "CSMS") ? "CSMS" : RegExMatch(title, "i)Salesforce|콜센터") ? "세일즈포스" : "기타") " (제목은 표시 안 함)`n"
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        hMon := DllCall("MonitorFromPoint", "Int64", (((mt + mb) // 2) << 32) | (((ml + mr) // 2) & 0xFFFFFFFF), "UInt", 2, "Ptr")
        dx := 0, dy := 0
        try DllCall("shcore\GetDpiForMonitor", "Ptr", hMon, "Int", 0, "UInt*", &dx, "UInt*", &dy)
        out .= "[환경] 모니터" A_Index (A_Index == MonitorGetPrimary() ? "(주)" : "") ": " ml "," mt " " (mr - ml) "x" (mb - mt) " DPI " dx "`n"
    }
    items := UIAHelper.Collect(hwnd, &info)
    w := info.web
    out .= "[환경] 웹 화면 영역(창 기준) " (w.x - wx) "," (w.y - wy) " " w.w "x" w.h " / 요소 " items.Length "개 / 읽은 창: " info.src "`n"
    if (items.Length < 10)
        out .= "⚠️ 요소가 거의 없습니다. 화면 읽기가 막혀 있거나 탭이 아직 그려지지 않았을 수 있습니다. 탭을 한 번 클릭한 뒤 다시 눌러보세요.`n"

    ; 1) v6 핵심 요소 - 패턴·상태·값까지 (패턴 호출은 캐시가 안 돼 여기 일치한 요소에만)
    out .= "`n[v6 핵심 요소] (펼침 0 접힘/1 펼침/2 일부/3 하위 없음, 선택·체크 1/0, 값은 Mask)`n"
    n := 0
    for it in items {
        if !IsTarget(it.name)
            continue
        n++
        p := PatInfo(it.el)
        out .= "  • " ItemLine(it, wx, wy) " 패턴=" (p.list != "" ? p.list : "없음") StateText(p, it.ct) "`n"
    }
    if (!n)
        out .= "  (해당 이름의 요소 없음)`n"

    ; 2) 목록 - 서랍 트리 항목(50024) 먼저 따로 (옵션·목록 줄에 밀려 안 보이던 문제), 드롭다운 옵션(role=option)만, 추천 표 셀·라디오
    out .= ListSection(items, wx, wy, "서랍 목록: 트리 항목 50024", 60, (it) => it.ct == 50024)
    out .= ListSection(items, wx, wy, "드롭다운 옵션: 50007 role=option", 40, (it) => it.ct == 50007 && it.role == "option")
    out .= ListSection(items, wx, wy, "상담결과 추천 표 셀 50029 / 라디오 50013", 80
        , (it) => (it.ct == 50029 && InStr(it.cls, "divTableTRColForGeneralD")) || it.ct == 50013)
    ReleaseItems(items)

    ; 3) 소프트폰 - 이름 있는 요소 전부 (v6 통화 판정 문구 확인용, 이름은 Mask)
    out .= "`n[소프트폰] "
    if !(soft := WinExist("Softphone ahk_exe chrome.exe")) {
        out .= "제목에 'Softphone'이 든 크롬 창 없음`n"
    } else {
        WinGetPos(&sx, &sy, , , "ahk_id " soft)
        sItems := UIAHelper.Collect(soft, &sInfo)
        out .= "요소 " sItems.Length "개 / 읽은 창: " sInfo.src " / ← = v6 통화 판정·제어 문구 포함`n"
        n := 0
        for it in sItems {
            if (it.name == "")
                continue
            if (++n > 120) {
                out .= "  ... (120개까지만 표시)`n"
                break
            }
            s := "  • " ItemLine(it, sx, sy, it.ct == 50020)
            if (it.ct == 50002 && (tg := PatState(it.el, 10015)) != -1)
                s .= " 체크=" tg
            for wd in SoftCallWords
                if InStr(it.name, wd) {
                    s .= "  ← '" wd "'"
                    break
                }
            out .= s "`n"
        }
        ReleaseItems(sItems)
    }
    out .= "`n⏱️ " (A_TickCount - t0) "ms  |  💡 [결과 복사]로 복사해 보내주세요 (고객 이름이 보이면 가려주세요)"
    SetLog(out)
}

; 목록 구역 하나: 웹 화면 요소 중 match에 맞는 것을 최대 cap개 (+ 선택 상태 / 추천 표 셀은 열 구분 class)
ListSection(items, wx, wy, title, cap, match) {
    res := "`n[" title "]`n", n := 0
    for it in items {
        if !match(it)
            continue
        if (++n > cap) {
            res .= "  ... (" cap "개까지만 표시)`n"
            break
        }
        s := "  • " ItemLine(it, wx, wy)
        if (it.ct == 50029 && RegExMatch(it.cls, "divTableTRColForGeneral\S*", &mc))   ; 50자에서 잘리는 class 중 열 구분 부분만 따로
            s .= " 열=" mc[0]
        if ((sel := PatState(it.el, 10010)) != -1)
            s .= " 선택=" sel
        res .= s "`n"
    }
    return res (n ? "" : "  (없음)`n")
}

; ==========================================================
; [F10] 마우스 커서 아래 요소 분석 (읽기만)
;  - 좌표의 요소가 크롬 요소가 아니면(화면 워터마크 등 다른 프로그램의 투명 창이 덮음) 그 사실을 표시하고,
;    커서 아래 창(WindowFromPoint의 최상위 창)이 크롬이면 그 크롬 창 요소 중 좌표를 담은 가장 작은 요소를 대신 분석
;  - 창 제목은 표시하지 않음 (창 핸들·프로세스 이름만)
;  - [1.2.0] 스크롤 영역: 이 요소부터 위로 15단계 안에서 스크롤 패턴이 있는 요소 3개까지 (스크롤 가능·위치·보이는 비율 - 읽기만, 스크롤하지 않음)
;  - 커서가 이 도구 창 위면 분석하지 않고 안내만: [F10] 단추를 마우스로 누르면 그 순간 커서가 이 창의 단추 위라
;    도구 자신의 단추를 분석하게 됨 -> 확인할 요소 위에 마우스를 올리고 키보드 F10을 누르라고 안내
; ==========================================================
RunCursorInspect() {
    MouseGetPos(&mx, &my)
    t0 := A_TickCount
    win := DllCall("GetAncestor", "Ptr", DllCall("WindowFromPoint", "Int64", (my << 32) | (mx & 0xFFFFFFFF), "Ptr"), "UInt", 2, "Ptr")   ; GA_ROOT
    if (win && win == TestGui.Hwnd) {
        SetLog("ℹ️ 마우스가 이 도구 창 위에 있어 분석하지 않았습니다.`n`n"
            . "확인할 요소(크롬 화면의 단추·입력칸 등) 위에 마우스를 올린 채 키보드 F10을 눌러 주세요.`n"
            . "([F10] 단추는 누르는 순간 마우스가 이 창 위에 있어 도구 자신의 단추를 분석하게 되므로 안내만 합니다)")
        return
    }
    winExe := "", wx := 0, wy := 0, web := 0, webSrc := ""
    try winExe := WinGetProcessName("ahk_id " win)
    try WinGetPos(&wx, &wy, , , "ahk_id " win)
    isChrome := (winExe = "chrome.exe")
    if (isChrome)
        web := UIAHelper.WebRect(win, &webSrc)                         ; 웹 화면 영역 (밖이면 탭 줄·주소창 등 브라우저 화면) - 접근성 깨우기 포함
    el := UIAHelper.FromPoint(mx, my)
    epid := 0, eExe := "", note := ""
    if (el) {
        try ComCall(20, el, "Int*", &epid)                             ; get_CurrentProcessId
        try eExe := ProcessGetName(epid)
    }
    if (isChrome && eExe != "chrome.exe") {
        note := "• ⚠️ 좌표의 요소가 크롬 요소가 아님 (" (el ? "프로세스 " (eExe != "" ? eExe : epid) : "요소 없음") ")`n"
              . "   -> 커서 아래 크롬 창에서 좌표를 담은 가장 작은 요소로 대신 분석`n"
        if (el)
            ObjRelease(el)
        el := 0
        items := UIAHelper.Collect(win, &info)
        best := 0, bestArea := 0
        for it in items
            if (it.off != 1 && (a := it.rc.w * it.rc.h) > 0 && InRect(it.rc, mx, my) && (!best || a < bestArea))
                best := it, bestArea := a
        if (best)
            el := best.el, ObjAddRef(el)
        ReleaseItems(items)
    }
    if (!el) {
        SetLog("❌ 마우스 위치 (" mx ", " my ")에서 요소를 찾지 못했습니다.`n" note)
        return
    }
    name := Trim(UIAHelper.Str(el, 23)), ct := UIAHelper.Num(el, 21, 0, 0), rc := UIAHelper.Rect(el)
    inWeb := !web || InRect(web, rc.x + rc.w // 2, rc.y + rc.h // 2)
    p := PatInfo(el)
    out := "=== 🎯 F10 커서 요소 분석 (" FormatTime(, "HH:mm:ss") " · uia_test v" ToolVersion ") ===`n`n" note
    out .= "• 마우스 좌표    : 화면 (" mx ", " my ") / 창 기준 (" (mx - wx) ", " (my - wy) ")`n"
    out .= "• 커서 아래 창   : 핸들 " Format("0x{:X}", win) " / 프로세스 " (winExe != "" ? winExe : "(모름)") " (제목은 표시 안 함)`n"
    if (isChrome)                                                      ; 웹 화면 영역을 어느 창에서 정했는지 (렌더 창 / 최상위 창의 문서 - '브라우저 화면' 판정 기준)
        out .= "• 웹 화면 영역   : 창 기준 " (web.x - wx) "," (web.y - wy) " " web.w "x" web.h " / 정한 곳: " webSrc "`n"
    out .= "• 이름           : '" NameOut(name, ct, UIAHelper.Num(el, 36, 0, 0, "Ptr*"), inWeb) "'" (inWeb ? "" : " [브라우저 화면]") "`n"
    out .= "• 종류           : " ct " (" UIAHelper.Str(el, 22) ")`n"
    out .= "• AutomationId   : " Mask(UIAHelper.Str(el, 29)) "`n"
    out .= "• ClassName      : " UIAHelper.Str(el, 30) "`n"
    out .= "• 영역           : 화면 " rc.x "," rc.y " " rc.w "x" rc.h " / 창 기준 " (rc.x - wx) "," (rc.y - wy) " / 중심 " (rc.x + rc.w // 2) "," (rc.y + rc.h // 2) "`n"
    out .= "• 사용가능·화면밖: " UIAHelper.Num(el, 28) " / " UIAHelper.Num(el, 38) "`n"
    out .= "• 지원 패턴      : " (p.list != "" ? p.list : "없음") (p.act != "" ? " (기본 동작 이름 '" p.act "')" : "") "`n"
    out .= "• 값             : " (!p.hasVal ? "(값 패턴 없음)" : ct == 50020 ? "(일반 글 - 표시 안 함)" : "'" Mask(p.val) "' 읽기전용=" p.ro) "`n"
    out .= "• 펼침·선택·체크 : " p.exp " / " p.sel " / " p.tog "  (-1 = 해당 없음)`n"
    out .= "• ARIA 역할      : " UIAHelper.Str(el, 45) "`n"
    out .= "• ARIA 속성      : " UIAHelper.Str(el, 46) "`n"
    out .= "• 항목 상태      : " Mask(UIAHelper.Str(el, 42)) "`n"
    ; 부모 3단계 (Raw View - v6 SameSizeInvokeParent와 같은 탐색기) / 같은크기 = 이 요소와 네 변 ±2px (SameRect)
    ;  - 선택·aria: 강조(선택) 표시가 바깥 요소에 걸려 있는 경우 확인용 (예전 F10의 '부모 선택 / 부모 ARIA 속성'을 단계마다)
    ;    aria는 F9 목록과 같이 가리지 않음 (aria 속성은 상태 낱말·숫자 범위라 고객 정보가 아님 - 개발 PC 실측: 한글·4자리 이상 숫자 든 것 0개)
    if (wk := UIAHelper.walker) {
        cur := el
        ObjAddRef(cur)
        Loop 3 {
            pp := 0
            try ComCall(3, wk, "Ptr", cur, "Ptr*", &pp)
            ObjRelease(cur), cur := pp
            if (!cur)
                break
            pr := UIAHelper.Rect(cur), pct := UIAHelper.Num(cur, 21, 0, 0)
            pIn := !web || InRect(web, pr.x + pr.w // 2, pr.y + pr.h // 2)
            pAria := UIAHelper.Str(cur, 46)
            out .= "• 부모 " A_Index "단계    : [" pct "] '" NameOut(Trim(UIAHelper.Str(cur, 23)), pct, UIAHelper.Num(cur, 36, 0, 0, "Ptr*"), pIn)
                 . "' class=" SubStr(UIAHelper.Str(cur, 30), 1, 50) " 크기 " pr.w "x" pr.h
                 . " Invoke=" (HasPat(cur, 10000) ? "있음" : "없음") " 같은크기=" (SameRect(pr, rc) ? "예" : "아니오")
                 . " 선택=" PatState(cur, 10010) (pAria != "" ? " aria=" pAria : "") "`n"
        }
        if (cur)
            ObjRelease(cur)
    }
    ; [1.2.0] 스크롤 영역 (2026-10-23 - CSMS '고객 계약 목록' 표처럼 줄이 스크롤로 가려지는 곳을 v6가 화면 읽기로 스크롤할 수 있는지 판정용, 읽기만)
    ;  - 커서 아래 요소부터 위로 15단계까지 스크롤 패턴(10004)이 있는 요소를 3개까지: 세로·가로 스크롤 가능 / 세로 위치(%) / 보이는 비율(%)
    ;  - 하나도 없으면 화면 읽기로는 그 영역을 움직일 수 없음 (표가 스크롤 막대를 따로 그리는 경우 등)
    out .= "• 스크롤 영역    : "
    scN := 0
    if (wk := UIAHelper.walker) {
        cur := el
        ObjAddRef(cur)
        Loop 16 {
            if (sp := UIAHelper.Pat(cur, 10004)) {
                vs := 0, hs := 0, vp := -1.0, vv := -1.0, hp := -1.0
                try ComCall(10, sp, "Int*", &vs)                           ; get_CurrentVerticallyScrollable
                try ComCall(9, sp, "Int*", &hs)                            ; get_CurrentHorizontallyScrollable
                try ComCall(6, sp, "Double*", &vp)                         ; get_CurrentVerticalScrollPercent (-1 = 스크롤 없음)
                try ComCall(8, sp, "Double*", &vv)                         ; get_CurrentVerticalViewSize (보이는 비율 %)
                try ComCall(5, sp, "Double*", &hp)                         ; get_CurrentHorizontalScrollPercent
                ObjRelease(sp)
                sr := UIAHelper.Rect(cur)
                out .= (scN ? "`n                   " : "") (A_Index == 1 ? "이 요소" : "위 " (A_Index - 1) "단계")
                     . " [" UIAHelper.Num(cur, 21, 0, 0) "] class=" SubStr(UIAHelper.Str(cur, 30), 1, 40) " 크기 " sr.w "x" sr.h
                     . " 세로=" vs (vs ? " (위치 " Round(vp, 1) "% / 보이는 비율 " Round(vv, 1) "%)" : "")
                     . " 가로=" hs (hs ? " (위치 " Round(hp, 1) "%)" : "")
                if (++scN >= 3)
                    break
            }
            pp := 0
            try ComCall(3, wk, "Ptr", cur, "Ptr*", &pp)
            ObjRelease(cur), cur := pp
            if (!cur)
                break
        }
        if (cur)
            ObjRelease(cur)
    }
    out .= (scN ? "" : "없음 (위로 15단계 안에 스크롤 패턴 없음)") "`n"
    out .= "`n• v6 클릭 예상   : " PredictClick(el) "`n"
    ObjRelease(el)
    out .= "`n⏱️ " (A_TickCount - t0) "ms  |  💡 [결과 복사]로 복사해 보내주세요"
    SetLog(out)
}

; ==========================================================
; [Ctrl+F10] 누른 뒤 5초 동안 화면 변화 기록 (저장 / 서랍 열기 / 드롭다운 열기 직후에 사용)
; [Ctrl+Shift+F10] 15초 기록 (AI 추천처럼 결과가 5초 넘게 걸리는 동작용)
;  - 조건 필터: 단추·콤보·입력칸·라디오·탭·트리 항목·그룹·대화상자·구역 + role=option/alert/status 만 받음
;    (상담 대화 목록 수천 개를 빼서 표본 간격 단축 / 조건을 못 만들면 전체)
;  - 기록 대상: v6 이름 목록 / 트리 항목 / 대화상자·구역 / 드롭다운 옵션 / 상태·진행 표시(1.3.0) + 알림 낱말이 든 40자 이하 글(알림·완료 문구)
;    (목록 항목 50007은 드롭다운 옵션만 - 상담 대화 목록·필드 줄은 고객 정보가 이름에 섞여 기록하지 않음)
;    (대화상자·구역은 이름과 상관없이 기록하되 이름은 글자 수만 - 탭 패널 이름 = 레코드 탭 이름(고객 이름)이라 NameOut이 가림
;     / 알림 글은 Mask + 따옴표 안 글자 수만 - AlertOut)
; ==========================================================
RunChangeRecord(durMs := 5000) {
    static recSpecs := [[30003, 50000], [30003, 50003], [30003, 50004], [30003, 50013], [30003, 50019], [30003, 50024]
                      , [30003, 50026], [30003, 50032], [30003, 50033], [30101, "option"], [30101, "alert"], [30101, "status"]
                      , [30101, "progressbar"], [30003, 50012]]   ; [1.3.0] 로딩 표시(진행 막대) - AI 추천 로딩 점 실측용 (2026-10-26)
    hwnd := TargetChrome()
    if (!hwnd) {
        SetLog("⚠️ 세일즈포스 크롬 창을 찾지 못했습니다.")
        return
    }
    SetLog("⏺️ " (durMs // 1000) "초 동안 화면 변화를 기록합니다... 지금 확인할 동작(저장/AI 추천/서랍 열기/드롭다운 열기)을 하세요.")
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    prev := Map(), names := Map(), events := [], samples := 0, onlyTop := false, src := ""
    recCond := UIAHelper.OrCond("rec", recSpecs)
    t0 := A_TickCount
    while ((A_TickCount - t0) < durMs) {
        ts := A_TickCount - t0
        items := UIAHelper.Collect(hwnd, &info, recCond, onlyTop)
        if (samples == 0)
            onlyTop := info.top, src := info.src                       ; 첫 회에 렌더 창이 비었으면 이후는 최상위 창만 (매번 300ms 기다리지 않게)
        cur := Map(), idx := Map()
        for it in items {
            keep := (it.ct == 50007) ? (it.role == "option")
                  : (IsTarget(it.name) || it.ct == 50024 || it.ct == 50032 || it.ct == 50033
                     || it.role == "status" || it.role == "progressbar" || it.ct == 50012)   ; [1.3.0] 상태·진행 표시는 이름과 상관없이 기록 (로딩 점 - 예전에는 알림 낱말이 있을 때만이라 'Loading'이 빠졌음)
            alert := false
            if (!keep && StrLen(it.name) <= 40 && (it.ct == 50020 || it.ct == 50025 || it.role == "alert" || it.role == "status")) {
                for k in AlertKeywords
                    if InStr(it.name, k) {
                        keep := alert := true
                        break
                    }
            }
            if (!keep)
                continue
            base := it.ct "|" it.name
            idx[base] := (idx.Has(base) ? idx[base] : 0) + 1
            key := base "#" idx[base]
            names[key] := "[" it.ct "] '" (alert ? AlertOut(it.name) : ItemName(it)) "' #" idx[base]   ; 종류 번호·순번은 그대로, 이름만 가림 (구역·대화상자는 글자 수만 - NameOut)
            st := (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h " 밖=" it.off " 사용=" it.en " aria=" it.aria " 상태=" Mask(it.stat)
            if (IsTarget(it.name) && (exp := PatState(it.el, 10005)) != -1)
                st .= " 펼침=" exp
            ; [1.2.0] 서랍 목록 행 선택 상태 - v6 6.3.0 '선택이 풀리면 새 목록' 순서 실측용 (캐시 값, 없으면 직접 읽음)
            ;  - 다른 이름 목록으로 바뀌면 '- 사라짐'·'+ 나타남'과 '~ 바뀜 … 선택=0'의 ms 순서로 봄
            ;  - 같은 이름 목록이 다시 그려지면 키(종류|이름#순번)가 같아 행 교체는 보이지 않고 '선택=' 바뀜만 보임 (4차 점검 지적)
            if (it.ct == 50024 && ((sel := UIAHelper.CachedSel(it.el)) != -1 || (sel := PatState(it.el, 10010)) != -1))
                st .= " 선택=" sel
            cur[key] := st
        }
        ReleaseItems(items)
        samples++
        if (samples == 1) {
            events.Push(Format("{:5}ms  기준 상태: 대상 요소 {}개", ts, cur.Count))
        } else {
            for k, st in cur {
                if !prev.Has(k)
                    events.Push(Format("{:5}ms  + 나타남  {} {}", ts, names[k], st))
                else if (prev[k] != st)
                    events.Push(Format("{:5}ms  ~ 바뀜    {} {}  (이전: {})", ts, names[k], st, prev[k]))
            }
            for k, st in prev
                if !cur.Has(k)
                    events.Push(Format("{:5}ms  - 사라짐  {}", ts, names[k]))
        }
        prev := cur
        Sleep(50)
    }
    out := "=== ⏺️ " (durMs // 1000) "초 변화 기록 (" FormatTime(, "HH:mm:ss") " · uia_test v" ToolVersion ", 표본 " samples "회, 읽은 창: " src ") ===`n"
    for e in events
        out .= e "`n"
    if (events.Length <= 1)
        out .= "(변화 없음)`n"
    out .= "`n💡 [결과 복사]로 복사해 보내주세요"
    SetLog(out)
}

; ==========================================================
; [Ctrl+F9] CSMS 화면 전체 구조 (2026-10-22 사용자 요청: 'CSMS 내용 전부 추출')
;  - 목적: CSMS에 등록된 고객 정보(이름·주소·생년월일 등)를 v6가 어느 요소에서 읽을 수 있는지 찾기
;  - CSMS 탭이 앞에 있는 크롬 창의 웹 화면 요소를 '전부' 읽어, 화면 줄 순서(위 -> 아래, 줄 안에서 왼쪽 -> 오른쪽)로 보여 줌
;    · 입력칸(50004)·콤보(50003)는 값(값 패턴 get_CurrentValue - 읽기만)·읽기 전용 여부·AutomationId도
;    · 이름 없는 묶음·그림·크기 0 요소는 개수만 / 화면 밖 요소는 종류별 개수 + 화면 밖 표 칸(role=gridcell·cell)만 모양으로 따로 (1.2.0 -
;      스크롤로 가려진 표 줄이 요소로 남아 있는지 확인용)
;    · 25로 시작하는 8자리 숫자 = 〈계약번호꼴 25…8자리〉 (1.2.0 - CSMS 계약번호, 숫자는 가림)
;  - [라벨 -> 값 후보]: 라벨로 보이는 글 오른쪽 같은 줄(없으면 바로 아래 40px 안)의 값 요소를 짝지어 보여 줌
;    + 이름(라벨)이 붙은 입력칸은 그 값 / '라벨 : 값'이 한 글에 붙은 것도
;  - 고객 정보 보호 (결과를 대화창에 붙여 주므로): 화면 글·입력값은 실제 글자 대신 '모양'만 (CsmsShape)
;    예: 〈한3〉 = 한글 3자 / 〈숫8〉 / 〈날짜 yyyy-mm-dd꼴〉 / 〈전화번호꼴 11자리〉 / 〈한9 숫3 공3 · 주소꼴?〉
;    · 그대로 보여 주는 것: 라벨로 보이는 글 = 정해진 낱말(CsmsLabelWords)을 이어 붙인 것만 (예: '생년월일', '설치주소', '계약자연락처')
;      (낱말을 이어 붙여 끝까지 나뉠 때만 - 고객 이름(보통 3자)은 낱말 2자 + 1자로 나뉘지 않음 / 한 글자 낱말은 넣지 않음)
;    · 값 자리(입력칸 값, 짝의 오른쪽 값, '라벨 : 값'의 값)는 낱말 조합이라도 4자 이상만 그대로 (예: 선택 값 '계약자연락처')
;      -> 두 글자 이름이 낱말과 우연히 같아도(예: 정보·이름·변경) 값 자리에서는 〈한2〉로 (검토 지적 2026-10-22)
;      / 값으로만 쓰이는 낱말(남자·여자·본인·가족·미납·연체)은 낱말 목록에 넣지 않음
;    · 한계: 라벨 자리(줄별 목록의 일반 글)에 두 글자 고객 이름이 낱말과 똑같이 따로 있으면 그대로 나옴 (드묾 - 붙이기 전에 확인 안내)
;    · 목록에 없는 라벨은 모양으로 나옴 -> 알려 주면 낱말 목록에 넣음
;  - 읽기만 함: 클릭·포커스·스크롤·키 입력 없음 (값 패턴도 값 읽기만)
;  - 크롬은 앞에 있는 탭만 읽힘 -> CSMS 안의 다른 하단 탭·접힌 영역은 나오지 않음 (펼친 뒤 다시 Ctrl+F9)
; ==========================================================
global CsmsLabelWords := ["고객", "고객명", "고객번호", "고객정보", "성명", "이름", "계약자", "실사용자", "사용자", "명의자", "가입자", "신청자"
    , "납부자", "예금주", "주소", "설치주소", "설치", "설치처", "배송", "배송지", "우편번호", "도로명", "지번", "상세", "상세주소", "기본주소"
    , "생년월일", "생일", "성별", "나이", "연령", "연락처", "전화", "전화번호", "휴대폰", "휴대전화", "핸드폰", "자택", "직장", "회사"
    , "이메일", "메일", "계약", "계약번호", "계약일", "계약정보", "번호", "주문", "주문번호", "제품", "제품명", "모델", "모델명", "상품", "상품명"
    , "상태", "일자", "날짜", "일시", "시간", "등록", "등록일", "변경", "변경일", "변경이력", "조회", "구분", "유형", "종류", "비고", "메모", "코드"
    , "관리", "담당", "담당자", "납부", "납부방법", "결제", "결제일", "은행", "은행명", "카드", "카드사", "계좌", "계좌번호", "청구", "렌탈", "해지"
    , "방문", "기간", "금액", "요금", "할인", "이력", "정보", "검색", "선택", "저장", "취소", "닫기", "확인", "초기화", "추가", "삭제", "수정"
    , "엑셀", "다운로드", "출력", "이전", "다음", "더보기", "전체", "목록", "통합", "기본", "부가", "서비스", "케어", "점검", "주기", "회차"
    , "시작", "종료", "만료", "약정", "개월", "입력", "입력하세요", "없음", "있음", "사용", "미사용", "여부", "동의", "미동의", "수신", "거부"
    , "문자", "알림", "접수", "처리", "완료", "진행", "대기", "결과", "내용", "사유", "요청", "신청", "상담", "상담이력", "관계"
    , "대리인", "법인", "개인", "사업자", "사업자번호", "주민번호", "외국인", "내국인", "국적", "회원", "등급", "포인트", "할부", "일시불"
    , "자동이체", "지로", "가상계좌", "무통장", "현금", "신용카드", "체크카드", "출금일", "납기일", "잔액", "총액", "합계"
    , "수량", "단가", "개수", "건수", "페이지", "Open", "Close", "Clear", "Search", "OK", "Cancel", "Yes", "No", "Select", "All", "Total", "Page", "Rows"
    , "구독고객명", "조회결과가 없습니다"]   ; 1.3.2: CSMS 결과 표 머리글·결과 없음 칸 (빈칸은 IsLabelText가 빼고 비교)

; 라벨로 보이는 글인지: 띄어쓰기·기호를 뺀 글이 정해진 낱말(CsmsLabelWords)을 이어 붙여 끝까지 나뉘면 참 (20자 넘으면 거짓)
;  - 예: '설치 주소' -> 설치+주소 / '계약자연락처' -> 계약자+연락처 / '정보라'(사람 이름) -> 정보 + '라'(낱말 아님) -> 거짓
;  - 대소문자는 가리지 않음 (Open / OPEN) / 숫자가 있으면 거짓 (낱말에 숫자 없음)
;  - 빠르게: 낱말을 소문자 Map으로 한 번만 만들고, 글자 위치마다 낱말 길이(최대 maxLen)만큼만 찾아봄 (화면 글 수천 개에도 부르므로)
IsLabelText(s) {
    static words := 0, maxLen := 0
    if (!words) {
        words := Map()
        for w in CsmsLabelWords {
            w := StrLower(RegExReplace(w, "\s"))   ; 1.3.2: 낱말의 빈칸도 뺌 (아래 비교 글이 빈칸을 빼므로 - '조회결과가 없습니다')
            words[w] := true, maxLen := Max(maxLen, StrLen(w))
        }
    }
    for cp in [0xA0, 0x2002, 0x2003, 0x2009, 0x200A, 0x200B, 0x3000]   ; 유니코드 공백(NBSP·얇은 공백·전각 공백)도 뺌 (검토 지적 2026-10-22 - CsmsShape와 판정을 맞춤)
        s := StrReplace(s, Chr(cp), " ")
    t := StrLower(RegExReplace(s, "[\s:：*·/()\[\]\-_.,]"))
    n := StrLen(t)
    if (n == 0 || n > 20 || RegExMatch(t, "\d"))
        return false
    ok := Map(0, true)                                                 ; ok[i] = 앞 i글자가 낱말들로 끝까지 나뉨
    Loop n {
        i := A_Index
        Loop Min(maxLen, i) {
            L := A_Index
            if (ok.Has(i - L) && words.Has(SubStr(t, i - L + 1, L))) {
                ok[i] := true
                break
            }
        }
    }
    return ok.Has(n)
}

; 화면 글·입력값을 '모양'으로 (라벨로 보이는 글과 Y·N만 그대로) - 결과에 고객 정보가 나오지 않게
;  - asValue: 값 자리(입력칸 값·짝의 오른쪽 값·'라벨 : 값'의 값) -> 낱말 조합이라도 4자 이상만 그대로 (두 글자 이름 보호 - 위 설명)
CsmsShape(s, asValue := false) {
    for cp in [0xA0, 0x2002, 0x2003, 0x2009, 0x200A, 0x200B, 0x3000]
        s := StrReplace(s, Chr(cp), " ")
    s := Trim(RegExReplace(s, "\s+", " "))
    if (s == "")
        return "〈빈 값〉"
    if (s == "Y" || s == "N")
        return "'" s "'"
    if (IsLabelText(s) && (!asValue || StrLen(StrReplace(s, " ")) >= 4))
        return "'" s "'"
    ; '라벨 : 값'이 한 글에 붙은 것 -> 라벨은 그대로, 값은 값 자리 모양으로
    if (RegExMatch(s, "^(.{1,12}?)\s*[:：]\s*(.+)$", &m) && IsLabelText(m[1]))
        return "'" m[1] ":'" CsmsShape(m[2], true)
    if RegExMatch(s, "^\d{4}[-./]\d{1,2}[-./]\d{1,2}$")
        return "〈날짜 yyyy-mm-dd꼴〉"
    if RegExMatch(s, "^\d{4}[-./]\d{1,2}[-./]\d{1,2}\s+\d{1,2}:\d{2}(:\d{2})?$")
        return "〈날짜+시각꼴〉"
    if RegExMatch(s, "^\d{2}[-./]\d{1,2}[-./]\d{1,2}$")
        return "〈날짜 yy-mm-dd꼴〉"
    if RegExMatch(s, "^0\d{1,2}-?\d{3,4}-?\d{4}$")
        return "〈전화번호꼴 " StrLen(RegExReplace(s, "\D")) "자리〉"
    if RegExMatch(s, "^25\d{6}$")                                      ; [1.2.0] CSMS 계약번호 (25로 시작하는 8자리 - 사용자 확인 2026-10-23) - 숫자는 가리고 꼴만
        return "〈계약번호꼴 25…8자리〉"
    if RegExMatch(s, "^\d+$")
        return "〈숫" StrLen(s) "〉"
    ko := StrLen(RegExReplace(s, "[^가-힣]")), nu := StrLen(RegExReplace(s, "\D"))
    en := StrLen(RegExReplace(s, "i)[^a-z]")), sp := StrLen(RegExReplace(s, "[^ ]"))
    etc := StrLen(s) - ko - nu - en - sp
    parts := (ko ? " 한" ko : "") (nu ? " 숫" nu : "") (en ? " 영" en : "") (sp ? " 공" sp : "") (etc ? " 기호" etc : "")
    addr := (ko >= 4 && sp >= 1 && RegExMatch(s, "(시|도|구|군|동|읍|면|리|로|길)(\s|\d|$)")) ? " · 주소꼴?" : ""
    return "〈" LTrim(parts) addr "〉"
}

; 클래스 줄임: MUI 클래스 중 '-root'가 아닌 첫 것 (예: MuiAutocomplete-input, MuiTypography-body2) / 없으면 첫 클래스 (30자까지)
CsmsShortClass(cls) {
    first := ""
    for c in StrSplit(cls, " ") {
        if (c == "")
            continue
        if (first == "")
            first := c
        if (RegExMatch(c, "^Mui\w+-\w+$") && !RegExMatch(c, "-root$"))
            return SubStr(c, 1, 30)
    }
    return SubStr(first, 1, 30)
}

; 요소 하나: [종류] 이름(모양) 값=… id=… .클래스 role=… @창기준x,y 너비x높이
;  - asValue: 이 요소가 값 자리(라벨 짝의 오른쪽·아래 값 - isVal 표시)면 이름도 값 자리 모양으로 (CsmsShape)
;    단 입력칸·콤보(값 패턴 있음)의 이름은 라벨(MUI 입력칸 이름 = 위 라벨)이라 언제나 라벨 자리 - 값만 값 자리
CsmsToken(it, wx, wy, asValue := false) {
    static roles := Map("gridcell", 1, "cell", 1, "columnheader", 1, "rowheader", 1, "heading", 1, "option", 1, "tab", 1, "row", 1, "label", 1)
    s := "[" it.ct "]" (it.name != "" ? " " CsmsShape(it.name, asValue && !it.HasOwnProp("val")) : "")
    if (it.HasOwnProp("val"))
        s .= " 값=" CsmsShape(it.val, true) (it.ro == 1 ? "(읽기전용)" : "")
    if (it.HasOwnProp("aid") && it.aid != "")
        s .= " id=" Mask(SubStr(it.aid, 1, 24))
    if ((c := CsmsShortClass(it.cls)) != "")
        s .= " ." c
    if (roles.Has(it.role))
        s .= " role=" it.role
    return s " @" (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h
}

; 같은 줄(세로 중심 차 8px 안) 오른쪽에서 가장 가까운 요소 (묶음 종류는 뺌) / 없으면 0
CsmsRightNear(X, order, boxes) {
    b := 0
    for V in order
        if (V != X && !boxes.Has(V.ct) && Abs(V.cy - X.cy) <= 8 && V.rc.x >= X.rc.x + X.rc.w - 2 && (!b || V.rc.x < b.rc.x))
            b := V
    return b
}

; 한 줄: 'y 위치 │ 요소 │ 요소 …' (줄 안은 왼쪽 -> 오른쪽 - x로 글 정렬 / 짝의 값 요소(isVal)는 값 자리 모양)
CsmsRowText(row, y, wx, wy) {
    keys := ""
    for i, it in row
        keys .= Format("{:07}|{}", it.rc.x - wx + 100000, i) "`n"
    s := Format("y{:5} │ ", y), first := true
    for line in StrSplit(Sort(RTrim(keys, "`n")), "`n") {
        it := row[Integer(StrSplit(line, "|")[2])]
        s .= (first ? "" : " │ ") CsmsToken(it, wx, wy, it.HasOwnProp("isVal")), first := false
    }
    return s
}

; CSMS 탭이 앞에 있는 크롬 창 (앞 창 먼저, 없으면 제목에 CSMS가 든 크롬 창 - 창 제목은 결과에 쓰지 않음)
CsmsWindow() {
    h := WinActive("ahk_exe chrome.exe")
    try {
        if (h && InStr(WinGetTitle("ahk_id " h), "CSMS"))
            return h
    }
    for hwnd in WinGetList("ahk_exe chrome.exe") {
        try {
            if InStr(WinGetTitle("ahk_id " hwnd), "CSMS")
                return hwnd
        }
    }
    return 0
}

RunCsmsDump() {
    static boxes := Map(50026, 1, 50033, 1, 50030, 1, 50021, 1, 50008, 1, 50036, 1, 50028, 1, 50037, 1, 50025, 1)   ; 값 후보에서 뺄 묶음 종류
    hwnd := CsmsWindow()
    if (!hwnd) {
        SetLog("⚠️ CSMS 탭이 앞에 있는 크롬 창을 찾지 못했습니다.`n`n"
            . "상담 크롬 창에서 CSMS 탭(2번 탭)을 띄우고, 고객을 조회해 정보가 보이는 상태에서 Ctrl+F9를 눌러 주세요.`n"
            . "(크롬은 앞에 있는 탭만 읽힙니다)")
        return
    }
    SetLog("📋 CSMS 화면 전체를 읽는 중... (요소가 많으면 몇 초 걸립니다)")
    t0 := A_TickCount
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    items := UIAHelper.Collect(hwnd, &info)
    vis := [], offN := 0, skipN := 0, inN := 0
    offCells := [], offKinds := Map()   ; [1.2.0] 화면 밖 표 칸(role=gridcell·cell) / 화면 밖 요소 종류별 개수
    for it in items {
        if (it.off == 1) {
            offN++
            offKinds[it.ct] := (offKinds.Has(it.ct) ? offKinds[it.ct] : 0) + 1
            if (it.role == "gridcell" || it.role == "cell")   ; 표 칸 (CSMS 표의 ARIA 역할은 실측 전 - gridcell·cell 모두, 5차 점검 지적)
                offCells.Push(it)
            continue
        }
        isInput := (it.ct == 50004 || it.ct == 50003)
        if (it.rc.w <= 0 || it.rc.h <= 0 || (it.name == "" && !isInput)) {
            skipN++
            continue
        }
        if (isInput) {                                                 ; 입력칸·콤보: 값(읽기만)·읽기 전용·AutomationId - 캐시 안 되는 값이라 이것들만
            inN++
            it.val := "", it.ro := -1
            if (p := UIAHelper.Pat(it.el, 10002)) {
                b := 0, ro := -1
                try ComCall(4, p, "Ptr*", &b)                          ; get_CurrentValue
                try ComCall(5, p, "Int*", &ro)                         ; get_CurrentIsReadOnly
                it.val := UIAHelper.TakeBStr(b), it.ro := ro
                ObjRelease(p)
            }
            it.aid := UIAHelper.Str(it.el, 29)
        }
        it.cy := it.rc.y + it.rc.h // 2 - wy
        it.lab := (!isInput && !boxes.Has(it.ct) && IsLabelText(it.name))   ; 라벨로 보이는 글 (짝 찾기에서 여러 번 보므로 한 번만 판정)
        vis.Push(it)
    }
    ; 화면 줄 순서 (세로 중심 -> 왼쪽) - 글 정렬(Sort)로 (요소 수천 개도 빠름 / 화면 밖 왼쪽 모니터 등 음수 좌표는 100000을 더해 맞춤)
    keys := ""
    for i, it in vis
        keys .= Format("{:07}|{:07}|{}", it.cy + 100000, it.rc.x - wx + 100000, i) "`n"
    order := []
    if (keys != "")
        for line in StrSplit(Sort(RTrim(keys, "`n")), "`n")
            order.Push(vis[Integer(StrSplit(line, "|")[3])])

    w := info.web
    out := "=== 📋 Ctrl+F9 CSMS 화면 전체 구조 (" FormatTime(, "HH:mm:ss") " · uia_test v" ToolVersion ") ===`n"
    out .= "[환경] 웹 화면 영역(창 기준) " (w.x - wx) "," (w.y - wy) " " w.w "x" w.h " / 요소 " items.Length "개 중 표시 " vis.Length "개"
         . " (입력칸·콤보 " inN "개) / 화면 밖 " offN "개·이름 없는 묶음 등 " skipN "개는 뺌 / 읽은 창: " info.src "`n"
    out .= "※ 고객 정보 보호: 글·입력값은 모양만 - 〈한3〉 한글 3자 / 〈숫8〉 숫자 8자리 / 〈계약번호꼴〉 25로 시작 8자리 / 〈날짜 yyyy-mm-dd꼴〉 / 〈전화번호꼴〉 / 공 = 띄어쓰기`n"
    out .= "   '…' = 라벨로 보이는 정해진 낱말(그대로) - 라벨인데 〈한4〉처럼 나오면 낱말 목록에 없는 것 (알려 주시면 넣겠습니다)`n"
    out .= "※ 앞에 있는 탭·펼친 영역만 읽힙니다 (다른 하단 탭·접힌 영역은 펼친 뒤 다시 Ctrl+F9)`n"
    if (vis.Length < 10)
        out .= "⚠️ 요소가 거의 없습니다. CSMS 화면이 아직 그려지지 않았거나 화면 읽기가 막혀 있을 수 있습니다. 화면을 한 번 클릭한 뒤 다시 눌러 보세요.`n"

    ; 1) 라벨 -> 값 후보 (검토 지적 2026-10-22 반영)
    ;  - 같은 줄 오른쪽에서 가장 가까운 요소 (CsmsRightNear)
    ;    · 그것도 라벨 낱말이면: 그 오른쪽에 라벨 아닌 값이 이어지면 다른 라벨(이 라벨은 같은 줄 값 없음) / 아니면 값이 낱말인 것('→(값도 낱말)' - 상태·구분 값 등)
    ;  - 같은 줄에 없으면 바로 아래 40px 안, 라벨과 왼쪽 맞춤(x 차 24px 안 - MUI 위 라벨·표의 아래 칸)에서 가장 가까운 값
    ;  - 같은 이름의 라벨이 안쪽에 겹쳐 있으면(바깥 칸 + 안쪽 글) 바깥은 건너뜀 (같은 라벨 줄이 두 번, 엉뚱한 ↓ 짝이 생기지 않도록)
    ;  - 짝이 된 값 요소는 isVal 표시 -> 줄별 목록에서도 값 자리 모양으로 (두 글자 이름 보호)
    ;  - 150짝 한도는 입력칸 짝·'라벨 : 값' 한 글 짝까지 모두 셈
    out .= "`n[라벨 → 값 후보] (→ 같은 줄 오른쪽 / ↓ 바로 아래)`n"
    pairN := 0
    for L in order {
        if (pairN >= 150) {
            out .= "  ... (150개까지만 표시)`n"
            break
        }
        if (L.HasOwnProp("val")) {                                     ; 이름(라벨)이 붙은 입력칸 -> 그 값
            if (L.name != "" && IsLabelText(L.name)) {
                out .= "  • 입력칸 '" L.name "' 값=" CsmsShape(L.val, true) (L.ro == 1 ? "(읽기전용)" : "") " [" L.ct "] @" (L.rc.x - wx) "," (L.rc.y - wy) "`n"
                pairN++
            }
            continue
        }
        ; '라벨 : 값'이 한 글에 (값까지 낱말이라 글 전체가 라벨로 보여도 먼저 처리)
        if (L.name != "" && RegExMatch(L.name, "^(.{1,12}?)\s*[:：]\s*(.+)$", &m) && IsLabelText(m[1])) {
            out .= "  • '" m[1] "' : " CsmsShape(m[2], true) " [" L.ct "] (한 글에 붙음) @" (L.rc.x - wx) "," (L.rc.y - wy) "`n"
            pairN++
            continue
        }
        if (!L.lab)
            continue
        inner := false
        for M in order
            if (M != L && M.lab && M.name == L.name && M.rc.x >= L.rc.x && M.rc.y >= L.rc.y
                && M.rc.x + M.rc.w <= L.rc.x + L.rc.w && M.rc.y + M.rc.h <= L.rc.y + L.rc.h) {
                inner := true
                break
            }
        if (inner)
            continue
        best := CsmsRightNear(L, order, boxes), how := "→"
        if (best && best.lab) {
            nb := CsmsRightNear(best, order, boxes)
            if (nb && !nb.lab)
                best := 0
            else
                how := "→(값도 낱말)"
        }
        if (!best) {
            for V in order {
                gap := V.rc.y - (L.rc.y + L.rc.h)
                if (V == L || V.lab || boxes.Has(V.ct) || gap < -2 || gap > 40 || Abs(V.rc.x - L.rc.x) > 24)
                    continue
                if (!best || V.rc.y < best.rc.y)
                    best := V
            }
            how := "↓"
        }
        if (!best)
            continue
        best.isVal := true
        pairN++
        out .= "  • '" L.name "' " how " " CsmsToken(best, wx, wy, true) "`n"
    }
    if (!pairN)
        out .= "  (라벨로 보이는 글을 찾지 못함 - 아래 전체 목록을 봐 주세요)`n"

    ; 2) 화면 줄별 전체 - 세로 8px 안을 한 줄로 묶은 뒤 줄 안은 왼쪽 -> 오른쪽 (CsmsRowText - 검토 지적: 예전에는 세로 중심 순이라 줄 안 순서가 섞였음)
    out .= "`n[화면 줄별 전체] (y = 창 기준 세로 위치 / [종류 번호] / .클래스 / @창 기준 x,y 너비x높이)`n"
    row := [], rowY := 0, rowN := 0, cut := false
    for it in order {
        if (row.Length && it.cy - rowY > 8) {
            out .= CsmsRowText(row, rowY, wx, wy) "`n", row := []
            if (++rowN >= 400) {
                cut := true
                break
            }
        }
        if (!row.Length)
            rowY := it.cy
        row.Push(it)
    }
    if (!cut && row.Length)
        out .= CsmsRowText(row, rowY, wx, wy) "`n"
    if (cut)
        out .= "... (400줄까지만 표시)`n"

    ; 3) [1.2.0] 화면 밖 요소 (2026-10-23 - '고객 계약 목록' 표에서 스크롤로 가려진 줄이 화면 읽기에 요소로 남아 있는지 판정용)
    ;  - 종류별 개수 한 줄 + 화면 밖 표 칸(role=gridcell·cell)만 모양으로 (값 자리 모양 - CsmsShape asValue / 위 → 아래, 왼쪽 → 오른쪽, 150개까지)
    ;  - 가려진 계약번호 칸이 여기 〈계약번호꼴〉로 나오면: 스크롤 없이도 읽을 수 있음 / 안 나오면: 표가 보이는 줄만 요소로 만듦
    kinds := ""
    for ct, n in offKinds
        kinds .= (kinds != "" ? " / " : "") ct " " n "개"
    out .= "`n[화면 밖 요소] " offN "개" (kinds != "" ? " (종류별: " kinds ")" : "") "`n"
    keys := ""
    for i, it in offCells
        keys .= Format("{:07}|{:07}|{}", it.rc.y + it.rc.h // 2 - wy + 100000, it.rc.x - wx + 100000, i) "`n"
    out .= "  화면 밖 표 칸(role=gridcell·cell): " offCells.Length "개`n"
    shown := 0
    if (keys != "")
        for line in StrSplit(Sort(RTrim(keys, "`n")), "`n") {
            if (++shown > 150) {
                out .= "  ... (150개까지만 표시)`n"
                break
            }
            out .= "  • " CsmsToken(offCells[Integer(StrSplit(line, "|")[3])], wx, wy, true) "`n"
        }
    ReleaseItems(items)
    out .= "`n⏱️ " (A_TickCount - t0) "ms  |  💡 [결과 복사]로 복사해 보내주세요 (실제 고객 글자가 보이면 가려 주세요)"
    SetLog(out)
}

; [v6 선택 팝업이 떠 있는지] - v6와 맞출 곳 4 / F9·F10을 v6 팝업 선택(이력셋 9·10번 등)에 양보하기 위해
;  - 왜: v6도 팝업이 열려 있으면 $F9·$F10으로 9·10번 항목을 고름 (v6 '#HotIf PopupManager.IsOpen')
;    키보드 후크는 나중에 켠 스크립트가 먼저 키를 받고, v6는 F12·비상 중지 때 Reload로 다시 켜져 순서가 바뀜
;    -> 켠 순서와 상관없이 팝업이 떠 있으면 이 도구는 F9·F10을 받지 않음 (#HotIf가 거짓이면 키가 다음 후크(v6)로 그대로 감)
;  - v6 팝업 = 다른 AHK 프로세스의 AutoHotkeyGUI 창 중 보이고(WS_VISIBLE 0x10000000), 제목줄 없이 테두리만 있고
;    (WS_CAPTION 0xC00000 중 WS_BORDER 0x800000만 - v6 PopupManager.Show의 Gui 옵션 '-Caption +Border'), 도구 창(WS_EX_TOOLWINDOW 0x80)인 것
;    v6 HUD(CounselingHUD)는 항상 떠 있지만 '-Caption +ToolWindow'에 +Border가 없어 WS_BORDER도 없음 -> 팝업으로 보지 않음
;  - 1.3.3 (업무 PC 보고 2026-11-02 'F10을 누르면 크롬 메뉴가 켜짐'): v7 HUD는 7.6.0부터 +Border(얇은 테두리)라 팝업 모양과 같아져
;    HUD가 늘 팝업으로 보였음 -> F9·F10이 꺼져 키가 크롬으로 감 / HUD 창(제목 정확히 'CounselingHUD' - v6·v7 같은 이름)은 뺌
;  - 이 도구 자신의 창(같은 프로세스)은 뺌 / 팝업 창 제목은 읽지 않음 (팝업 제목은 v6가 바꿀 수 있어 모양으로 판정 - HUD 제목만 비교)
V6PopupShown() {
    me := ProcessExist()
    for h in WinGetList("ahk_class AutoHotkeyGUI") {
        try {
            if (WinGetPID(h) != me && IsV6PopupStyle(WinGetStyle(h), WinGetExStyle(h)) && WinGetTitle(h) != "CounselingHUD")
                return true
        }
    }
    return false
}
IsV6PopupStyle(st, ex) => ((st & 0x10000000) && (st & 0xC00000) == 0x800000 && (ex & 0x80))

#HotIf !V6PopupShown()
$F9::    RunScreenCheck()
$F10::   RunCursorInspect()
#HotIf
$^F9::   RunCsmsDump()            ; v6는 Ctrl+F9를 쓰지 않음 (팝업의 $F9는 Ctrl 없이만) / v6 자동화가 도는 동안에는 누르지 말 것
                                  ;  (키보드 후크는 나중에 켠 스크립트가 먼저 받아, v6 실행 중 F키 흡수(*F9)보다 이 도구가 먼저 받을 수 있음 - Ctrl+F10도 같음)
$^F10::  RunChangeRecord(5000)
$^+F10:: RunChangeRecord(15000)

; 결과 복사 / 종료는 이 도구 창이 앞에 있을 때만 (다른 창에서의 Ctrl+C, v6의 Esc 비상 중지를 가로채지 않도록)
#HotIf WinActive("ahk_id " TestGui.Hwnd)
^c:: CopyLog()
Esc:: ExitApp()
#HotIf

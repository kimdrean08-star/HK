; ==========================================================
; [lib\UIA.ahk] 크롬 UIAutomation 제어 엔진 (UIAHelper)
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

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
        return true
    }

    ; 하위 요소 전체 목록 (캐시 요청 사용 가능 시 FindAllBuildCache, 아니면 FindAll)
    static FindAllElements(rootEl) {
        arr := 0
        if (this.cacheReq)
            try ComCall(8, rootEl, "Int", 4, "Ptr", this.trueCond, "Ptr", this.cacheReq, "Ptr*", &arr) ; FindAllBuildCache(TreeScope_Descendants=4)
        if (!arr)
            try ComCall(6, rootEl, "Int", 4, "Ptr", this.trueCond, "Ptr*", &arr)                       ; FindAll(TreeScope_Descendants=4)
        return arr
    }

    static WakeChromeAccessibility(chromeHwnd) {
        if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
            return 0
        renderHwnd := 0
        try renderHwnd := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd)
        targetHwnd := renderHwnd ? renderHwnd : chromeHwnd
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
            if !this.WokenMap.Has(targetHwnd) {
                this.WokenMap[targetHwnd] := A_TickCount
                Sleep(60)
            }
        }
        return targetHwnd
    }

    static GetRootAndArray(chromeHwnd, &rootEl, &arr, &len) {
        rootEl := 0, arr := 0, len := 0
        if !this.Init()
            return false
        targetHwnd := this.WakeChromeAccessibility(chromeHwnd)
        if (!targetHwnd)
            return false
        try ComCall(6, this.uia, "Ptr", targetHwnd, "Ptr*", &rootEl) ; ElementFromHandle
        if (!rootEl && targetHwnd != chromeHwnd)
            try ComCall(6, this.uia, "Ptr", chromeHwnd, "Ptr*", &rootEl)
        if (!rootEl)
            return false
        scanStart := A_TickCount
        arr := this.FindAllElements(rootEl)
        if (!arr) {
            ObjRelease(rootEl), rootEl := 0
            return false
        }
        try ComCall(3, arr, "Int*", &len)
        if (len < 5) {
            ObjRelease(arr), arr := 0
            Sleep(120)
            scanStart := A_TickCount
            arr := this.FindAllElements(rootEl)
            if (arr)
                try ComCall(3, arr, "Int*", &len)
        }
        scanMs := A_TickCount - scanStart
        if (scanMs >= 300)   ; 느린 스캔만 기록 (실환경 속도 확인용)
            Log("UIA  느린 화면 스캔: 요소 " len "개 / " scanMs "ms" (this.cacheReq ? " (캐시)" : " (실시간)"))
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
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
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
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len)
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
    static SoftphoneReserveAndCallWait(softHwnd) {
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(softHwnd, &rootEl, &arr, &len)
            return false

        reserveChkEl := 0
        reserveTxtEl := 0
        waitBtnEl    := 0

        Loop len {
            el := 0
            ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
            if (!el)
                continue
            name := this.GetName(el)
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
        ;     반환값: 1 = 콜대기 실행 성공 / -1 = 업무예약만 처리되고 콜대기 단추 미발견 또는 실행 실패
        waitOk := false
        if (waitBtnEl) {
            waitOk := this.Invoke(waitBtnEl)
            ObjRelease(waitBtnEl)
            Sleep(80)
        }
        return waitOk ? 1 : -1
    }

    ; 4) 세일즈포스 1번 탭 고객정보(인입번호/고객명/ARS구분) 무클립보드 초고속 UIA 추출
    ;    - 웹페이지 전체 복사(Ctrl+A -> Ctrl+C) 없이 UIA DOM 요소들에서 직접 추출
    static ExtractCustomerInfo(chromeHwnd) {
        res := { phone: "", name: "", ars: "", phoneFromOff: false }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
            return res

        ; 화면에 보이는 요소 우선 (콘솔에 남아 있는 이전 고객 워크스페이스의 숨은 요소는 보이는 후보가 없을 때만 사용)
        fallbackName := ""
        off := { phone: "", name: "", ars: "" }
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

                if (res.phone != "" && res.ars != "" && res.name != "") {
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
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
            return 0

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
        ObjRelease(arr)
        ObjRelease(rootEl)
        return pencilPt ? pencilPt : (editingPt ? editingPt : fallbackPt)
    }

    ; 5-1) F2 2~3단계: '구독여부 편집' 클릭 후 열리는 인라인 편집 요소(구독여부 콤보단추 / 'Y' 옵션(50007) / 구독계약번호 입력칸(50004)) 스캔
    static ScanInlineSubFields(chromeHwnd, minY, maxY) {
        res := { isReady: false, subCombo: 0, yOption: 0, contractEdit: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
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
    static ScanSearchToolDrawer(chromeHwnd) {
        res := { isOpen: false, isSearchOpen: false, utilityBtn: 0, prodTab: 0, sympTab: 0, searchInput: 0, resetBtn: 0, saveBtn: 0, minBtn: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
            return res

        ; Y 하한은 창 상단 기준 상대값 (창이 위쪽 보조 모니터 등에 있어도 동일하게 판정)
        top := GetWinRect(chromeHwnd)[2]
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
                        rc.selected := this.GetSelectedState(el)   ; 탭 선택 상태 (탭 전환 완료 확인용, -1 = 판정 불가)
                        if (name == "제품검색")
                            res.prodTab := rc
                        else
                            res.sympTab := rc
                    }
                } else if (ct == 50004 && name == "Search") {
                    rc := this.GetRect(el)
                    if (rc.w > 0 && rc.h > 0 && rc.y > top + 400 && !this.GetIsOffscreen(el)) {
                        rc.value := Trim(this.GetValue(el))   ; 현재 입력되어 있는 검색어 (같은 검색어 재검색 생략 판정용)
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
                    }
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)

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
    static ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY) {
        xMin := (col == 2) ? (drawerLeftX + 200) : (drawerLeftX + 480)
        xMax := (col == 2) ? (drawerLeftX + 480) : (drawerLeftX + 900)
        items := []
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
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
                    rc.selected := this.GetSelectedState(el)   ; 1 = 이미 선택된 항목 / 0 = 선택 안 됨 / -1 = 판정 불가
                    items.Push(rc)
                }
            }
            ObjRelease(el)
        }
        ObjRelease(arr)
        ObjRelease(rootEl)
        return this.SortByY(items)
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
            items := this.ScanDrawerTreeColumn(chromeHwnd, col, drawerLeftX, minY)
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

    ; 7) '상담 결과 추천' 모달 내부 요소 일괄 스캔
    ;    (1~3번 체크박스 셀 divTableTRColForGeneralD-No / '유/무상' 라디오 그룹 & '무상' 라디오 단추·라벨 / '처리내용' slds-textarea)
    ;    - 배경 상담 화면에도 같은 이름의 요소가 있을 수 있으므로 '처리내용'과 가장 가까운 '유/무상' 그룹을 모달 그룹으로 보고,
    ;      '무상' 라디오/라벨은 그 그룹 영역 안에 있는 것만 인정
    static ScanRecommendModal(chromeHwnd) {
        res := { isOpen: false, rowCells: [], radioGroup: 0, freeRadio: 0, freeLabel: 0, bodyEdit: 0 }
        rootEl := 0, arr := 0, len := 0
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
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
        if !this.GetRootAndArray(chromeHwnd, &rootEl, &arr, &len)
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

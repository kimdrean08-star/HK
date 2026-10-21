#Requires AutoHotkey v2.0
#SingleInstance Force

; ==========================================================
; [UIA 하이브리드 제어 테스트 도구 (uia_test.ahk)]
;  - 기존 스크립트(salesforce_auto.ahk)와 독립적으로 실행 가능한 UIA 진단/제어 테스터
;  - F9  : 현재 크롬 창(세일즈포스/소프트폰) 내부 요소 자동 스캔 테스트
;  - F10 : 현재 마우스 커서 아래의 웹 요소(UIA 속성/좌표) 실시간 정밀 분석
;  - F11 : 소프트폰 UIA 직접 제어 테스트 (업무예약 체크 + 콜대기 클릭)
;  - 결과 복사: [결과 복사] 단추 또는 테스터 창이 활성일 때 Ctrl+C
;  - 종료: 테스터 창이 활성일 때 Esc (또는 창 닫기)
;  ※ 업무 스크립트(salesforce_auto_v4.ahk)의 F1~F4 / Esc(비상 중지)와 겹치지 않도록 단축키 분리
; ==========================================================
CoordMode("Mouse", "Screen")

class UIAHelper {
    static uia := ""
    static trueCond := 0

    static Init() {
        if (this.uia != "")
            return
        this.uia := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
        ComCall(21, this.uia, "Ptr*", &tc := 0) ; CreateTrueCondition
        this.trueCond := tc
    }

    ; 크롬 렌더러(Chrome_RenderWidgetHostHWND1)의 접근성 트리(AXTree) 강제 활성화
    static WakeChromeAccessibility(chromeHwnd) {
        if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
            return 0
        renderHwnd := 0
        try renderHwnd := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", "ahk_id " chromeHwnd)
        target := renderHwnd ? renderHwnd : chromeHwnd

        ; WM_GETOBJECT 전송 및 AccessibleObjectFromWindow 호출로 크롬 AXMode::kWebContents 즉시 깨우기
        try SendMessage(0x003D, 0, 1, , "ahk_id " target)
        iid := Buffer(16, 0)
        DllCall("ole32\CLSIDFromString", "WStr", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr", iid) ; IID_IAccessible
        pAcc := 0
        if (DllCall("oleacc\AccessibleObjectFromWindow", "Ptr", target, "UInt", 0xFFFFFFFC, "Ptr", iid, "Ptr*", &pAcc) == 0 && pAcc) {
            ; get_accName(CHILDID_SELF=0) 호출로 크롬 렌더러 트리 빌드 트리거
            varChild := Buffer(24, 0)
            NumPut("UShort", 3, varChild, 0) ; VT_I4
            NumPut("Int", 0, varChild, 8)    ; CHILDID_SELF
            bstrName := 0
            try ComCall(10, pAcc, "Ptr", varChild, "Ptr*", &bstrName)
            if (bstrName)
                DllCall("oleaut32\SysFreeString", "Ptr", bstrName)
            ObjRelease(pAcc)
        }
        return target
    }

    static ElementFromHandle(hwnd) {
        this.Init()
        if (!hwnd || !WinExist("ahk_id " hwnd))
            return 0
        el := 0
        try ComCall(6, this.uia, "Ptr", hwnd, "Ptr*", &el)
        return el
    }

    static ElementFromPoint(x, y) {
        this.Init()
        pt := (x & 0xFFFFFFFF) | (y << 32)
        el := 0
        try ComCall(7, this.uia, "Int64", pt, "Ptr*", &el)
        return el
    }

    static FindAllDescendants(rootEl) {
        this.Init()
        if (!rootEl)
            return 0
        arr := 0
        try ComCall(6, rootEl, "Int", 4, "Ptr", this.trueCond, "Ptr*", &arr) ; TreeScope_Descendants = 4
        return arr
    }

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

    static GetName(el)          => this.GetBStrProp(el, 23)
    static GetControlTypeStr(el)=> this.GetBStrProp(el, 22)
    static GetAutomationId(el)  => this.GetBStrProp(el, 29)
    static GetClassName(el)     => this.GetBStrProp(el, 30)

    static GetControlType(el) {
        if (!el)
            return 0
        ct := 0
        try ComCall(21, el, "Int*", &ct)
        return ct
    }

    ; 화면 밖(스크롤로 가려짐 / 숨은 워크스페이스) 요소 여부 (get_CurrentIsOffscreen) / 1 = 화면 밖, -1 = 읽기 실패
    static GetIsOffscreen(el) {
        if (!el)
            return -1
        v := -1
        try ComCall(38, el, "Int*", &v)
        return v
    }

    static GetRect(el) {
        if (!el)
            return { x: 0, y: 0, w: 0, h: 0 }
        rc := Buffer(16, 0)
        try ComCall(43, el, "Ptr", rc)
        l := NumGet(rc, 0, "Int"), t := NumGet(rc, 4, "Int")
        r := NumGet(rc, 8, "Int"), b := NumGet(rc, 12, "Int")
        return { x: l, y: t, w: r - l, h: b - t, cx: l + (r - l) // 2, cy: t + (b - t) // 2 }
    }

    static GetValue(el) {
        if (!el)
            return ""
        pat := 0
        try ComCall(16, el, "Int", 10002, "Ptr*", &pat) ; UIA_ValuePatternId = 10002
        if (!pat)
            return ""
        bstr := 0
        try ComCall(4, pat, "Ptr*", &bstr) ; get_CurrentValue
        ObjRelease(pat)
        if (!bstr)
            return ""
        str := StrGet(bstr, "UTF-16")
        DllCall("oleaut32\SysFreeString", "Ptr", bstr)
        return str
    }

    static SetValue(el, text) {
        if (!el)
            return false
        pat := 0
        try ComCall(16, el, "Int", 10002, "Ptr*", &pat) ; UIA_ValuePatternId = 10002
        if (!pat)
            return false
        ok := false
        try {
            ComCall(3, pat, "WStr", text) ; SetValue
            ok := true
        }
        ObjRelease(pat)
        return ok
    }

    static GetToggleState(el) {
        if (!el)
            return -1
        pat := 0
        try ComCall(16, el, "Int", 10015, "Ptr*", &pat) ; UIA_TogglePatternId = 10015
        if (!pat)
            return -1
        state := -1
        try ComCall(4, pat, "Int*", &state) ; get_CurrentToggleState (0=Off, 1=On, 2=Indeterminate)
        ObjRelease(pat)
        return state
    }

    ; 선택 상태 (SelectionItemPattern: get_CurrentIsSelected) / 패턴 미지원 시 -1
    static GetSelectionState(el) {
        if (!el)
            return -1
        pat := 0
        try ComCall(16, el, "Int", 10010, "Ptr*", &pat) ; UIA_SelectionItemPatternId = 10010
        if (!pat)
            return -1
        sel := -1
        try ComCall(6, pat, "Int*", &sel)                ; get_CurrentIsSelected
        ObjRelease(pat)
        return sel ? 1 : 0
    }

    static GetAriaRole(el)       => this.GetBStrProp(el, 45) ; get_CurrentAriaRole
    static GetAriaProperties(el) => this.GetBStrProp(el, 46) ; get_CurrentAriaProperties (예: "selected=true;level=1")
    static GetItemStatus(el)     => this.GetBStrProp(el, 42) ; get_CurrentItemStatus

    ; 부모 요소 (Control View 기준) / 실패 시 0 - 반환된 요소는 호출부에서 ObjRelease 필요
    static GetParent(el) {
        if (!el)
            return 0
        this.Init()
        walker := 0, parent := 0
        try ComCall(14, this.uia, "Ptr*", &walker)       ; get_ControlViewWalker
        if (!walker)
            return 0
        try ComCall(3, walker, "Ptr", el, "Ptr*", &parent) ; IUIAutomationTreeWalker::GetParentElement
        ObjRelease(walker)
        return parent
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
        ; Fallback: LegacyIAccessible DoDefaultAction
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
}

; ==========================================================
; [테스트 대시보드 GUI]
; ==========================================================
global TestGui := Gui("+AlwaysOnTop", "🔬 UIA 하이브리드 제어 테스터 (uia_test.ahk)")
TestGui.BackColor := "1E1E1E"
TestGui.SetFont("s10 bold c4FC3F7", "Malgun Gothic")
TestGui.Add("Text", "x15 y12 w650", "🔬 Chrome UIAutomation (UIA) 실시간 감지 & 제어 테스트")

TestGui.SetFont("s9 norm cCCCCCC", "Malgun Gothic")
TestGui.Add("Text", "x15 y38 w650", "• [F9] 활성(또는 크롬) 창 전체 핵심 요소 스캔   |   • [F10] 마우스 커서 아래 요소 정밀 분석`n• [F11] 소프트폰 제어 테스트   |   • [Ctrl+F9] v5 점검 스냅샷   |   • [Ctrl+F10] 5초 변화 기록 (Ctrl+Shift+F10 = 15초)`n• [Ctrl+F11] CSMS 점검 (CSMS 탭을 앞에 띄운 뒤)   |   • 결과 복사: 단추 / 이 창에서 Ctrl+C   |   • 이 창에서 [Esc] 종료")

btnScan  := TestGui.Add("Button", "x15 y92 w155 h30", "[F9] 크롬 창 스캔")
btnPoint := TestGui.Add("Button", "x180 y92 w165 h30", "[F10] 마우스 위치 분석")
btnSoft  := TestGui.Add("Button", "x355 y92 w165 h30", "[F11] 소프트폰 제어 테스트")
btnCopy  := TestGui.Add("Button", "x530 y92 w135 h30", "결과 복사")

btnScan.OnEvent("Click", (*) => RunWindowScanTest())
btnPoint.OnEvent("Click", (*) => RunPointInspectTest())
btnSoft.OnEvent("Click", (*) => RunSoftphoneControlTest())
btnCopy.OnEvent("Click", (*) => CopyLogToClipboard())

TestGui.SetFont("s9 norm cWhite", "Consolas")
global LogEdit := TestGui.Add("Edit", "x15 y132 w650 h380 ReadOnly Multi VScroll Background121212",
    "대기 중...`r`n`r`n1) 세일즈포스 상담창 또는 소프트폰 크롬 창을 띄워둔 상태에서 [F9] 키를 눌러보세요.`r`n2) 특정 버튼/입력칸 위에 마우스를 올리고 [F10] 키를 누르면 해당 요소의 UIA 정보가 표시됩니다.")

TestGui.OnEvent("Close", (*) => ExitApp())
TestGui.Show("w680 h528")

SetLog(text) {
    global LogEdit
    LogEdit.Value :=StrReplace(text, "`n", "`r`n")
}

CopyLogToClipboard() {
    global LogEdit
    A_Clipboard := LogEdit.Value
    ToolTip("📋 진단 결과가 클립보드에 복사되었습니다!")
    SetTimer(() => ToolTip(), -1500)
}

; ==========================================================
; [F9] 크롬 창 전체 핵심 요소(소프트폰 / 세일즈포스) 스캔 테스트
; ==========================================================
RunWindowScanTest() {
    chromeList := WinGetList("ahk_exe chrome.exe")
    if (chromeList.Length == 0) {
        SetLog("⚠️ 실행 중인 크롬(chrome.exe) 창을 찾을 수 없습니다.")
        return
    }

    t0 := A_TickCount
    out := "=== 🔍 크롬 창 UIA 전체 스캔 결과 (" FormatTime(, "HH:mm:ss") ") ===`n"
    out .= "감지된 크롬 창 개수: " chromeList.Length "개`n"

    ; 찾고자 하는 핵심 키워드 목록
    keywords := [
        "업무예약", "콜대기", "전화끊기", "통화중", "후처리", "현재상태",
        "인입번호", "고객님", "ARS", "구독여부", "구독계약번호",
        "검색 도구", "제품검색", "증상검색", "AI 추천", "무상", "저장", "제목", "발송업무"
    ]

    for idx, hwnd in chromeList {
        title := ""
        try title := WinGetTitle("ahk_id " hwnd)
        if (title == "")
            continue
        ; CSMS, One View, AI상담비서 등 무관한 대형 창은 스캔 속도 향상을 위해 건너뜀
        if (InStr(title, "CSMS") || InStr(title, "One View") || InStr(title, "AI상담비서"))
            continue

        isSoftphone := InStr(title, "Softphone")
        out .= "`n------------------------------------------------------------`n"
        out .= "[" idx "번 창] HWND: " hwnd " | 제목: " title "`n"

        renderHwnd := UIAHelper.WakeChromeAccessibility(hwnd)
        Sleep(80)

        rootEl := UIAHelper.ElementFromHandle(renderHwnd ? renderHwnd : hwnd)
        if (!rootEl) {
            out .= "  ❌ UIA 루트 요소를 가져오지 못했습니다.`n"
            continue
        }

        arr := UIAHelper.FindAllDescendants(rootEl)
        if (!arr) {
            ObjRelease(rootEl)
            out .= "  ❌ 하위 요소 탐색 실패`n"
            continue
        }

        len := 0
        ComCall(3, arr, "Int*", &len)
        out .= "  ✅ UIA 요소 총 개수: " len "개 (renderHwnd: " renderHwnd ")`n"

        if (len < 10) {
            ObjRelease(arr)
            Sleep(300)
            arr := UIAHelper.FindAllDescendants(rootEl)
            if (arr) {
                ComCall(3, arr, "Int*", &len)
                out .= "  🔄 접근성 트리 활성화 후 재스캔 요소 개수: " len "개`n"
            }
        }

        matchedCount := 0
        if (arr && len > 0) {
            Loop len {
                el := 0
                ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
                if (!el)
                    continue

                name := UIAHelper.GetName(el)
                if (name != "") {
                    shouldPrint := isSoftphone ; 소프트폰은 요소가 47개뿐이므로 이름이 있는 모든 요소를 출력하여 상태값 구조 확인
                    if (!shouldPrint) {
                        for kw in keywords {
                            if InStr(name, kw) {
                                shouldPrint := true
                                break
                            }
                        }
                    }
                    if (shouldPrint) {
                        ctStr := UIAHelper.GetControlTypeStr(el)
                        rc    := UIAHelper.GetRect(el)
                        tState := UIAHelper.GetToggleState(el)
                        val   := UIAHelper.GetValue(el)
                        shortName := StrLen(name) > 65 ? SubStr(name, 1, 65) "..." : name
                        shortName := RegExReplace(shortName, "[\r\n]+", " ")

                        line := "  • [" ctStr "] `"" shortName "`" | 좌표:(" rc.x "," rc.y " " rc.w "x" rc.h ")"
                        if (UIAHelper.GetIsOffscreen(el) == 1)
                            line .= " | 화면밖"
                        if (tState != -1)
                            line .= " | 체크상태:" (tState == 1 ? "ON(1)" : "OFF(0)")
                        if (val != "") {
                            shortVal := StrLen(val) > 30 ? SubStr(val, 1, 30) "..." : val
                            line .= " | 값:`"" RegExReplace(shortVal, "[\r\n]+", " ") "`""
                        }
                        out .= line "`n"
                        matchedCount++
                    }
                }
                ObjRelease(el)
            }
            ObjRelease(arr)
        }
        if (matchedCount == 0)
            out .= "  ℹ️ 핵심 키워드와 일치하는 요소가 현재 탭 화면에 없습니다.`n"

        ObjRelease(rootEl)
    }

    elapsed := A_TickCount - t0
    out .= "`n============================================================`n"
    out .= "⏱️ 총 스캔 소요시간: " elapsed " ms`n"
    out .= "💡 팁: [결과 복사] 단추(또는 이 창에서 Ctrl+C)로 이 결과를 복사하여 채팅창에 붙여넣을 수 있습니다."
    SetLog(out)
}

; ==========================================================
; [F10] 현재 마우스 커서 아래의 UIA 요소 정밀 분석
; ==========================================================
RunPointInspectTest() {
    MouseGetPos(&mx, &my, &winHwnd)
    if (winHwnd)
        UIAHelper.WakeChromeAccessibility(winHwnd)

    t0 := A_TickCount
    el := UIAHelper.ElementFromPoint(mx, my)
    elapsed := A_TickCount - t0

    if (!el) {
        SetLog("❌ 마우스 위치 (" mx ", " my ") 에서 UIA 요소를 찾지 못했습니다.")
        return
    }

    name   := UIAHelper.GetName(el)
    ct     := UIAHelper.GetControlType(el)
    ctStr  := UIAHelper.GetControlTypeStr(el)
    autoId := UIAHelper.GetAutomationId(el)
    cls    := UIAHelper.GetClassName(el)
    rc     := UIAHelper.GetRect(el)
    val    := UIAHelper.GetValue(el)
    tState := UIAHelper.GetToggleState(el)
    sState := UIAHelper.GetSelectionState(el)
    aRole  := UIAHelper.GetAriaRole(el)
    aProps := UIAHelper.GetAriaProperties(el)
    iStat  := UIAHelper.GetItemStatus(el)
    ; 강조(선택) 표시가 바깥 요소에 걸려 있는 경우 확인용 부모 요소 정보
    pName := "", pCls := "", pProps := "", pSel := -1
    if (parent := UIAHelper.GetParent(el)) {
        pName  := UIAHelper.GetName(parent)
        pCls   := UIAHelper.GetClassName(parent)
        pProps := UIAHelper.GetAriaProperties(parent)
        pSel   := UIAHelper.GetSelectionState(parent)
        ObjRelease(parent)
    }
    ObjRelease(el)

    winTitle := ""
    try winTitle := WinGetTitle("ahk_id " winHwnd)

    out := "=== 🎯 마우스 커서 위치 UIA 요소 분석 (" elapsed " ms) ===`n`n"
    out .= "• 마우스 좌표    : (" mx ", " my ")`n"
    out .= "• 대상 창 제목   : " winTitle " (HWND: " winHwnd ")`n"
    out .= "• 요소 이름(Name): " (name != "" ? name : "(없음)") "`n"
    out .= "• 컨트롤 유형    : " ctStr " (ControlType ID: " ct ")`n"
    out .= "• AutomationId   : " (autoId != "" ? autoId : "(없음)") "`n"
    out .= "• ClassName      : " (cls != "" ? cls : "(없음)") "`n"
    out .= "• 요소 영역(Rect): X=" rc.x ", Y=" rc.y ", W=" rc.w ", H=" rc.h " (중심: " rc.cx ", " rc.cy ")`n"
    out .= "• 현재 값(Value) : " (val != "" ? val : "(없음)") "`n"
    out .= "• 체크 상태      : " (tState == 1 ? "체크됨 (1)" : tState == 0 ? "미체크 (0)" : "해당없음 (-1)") "`n"
    out .= "• 선택 상태      : " (sState == 1 ? "선택됨 (1)" : sState == 0 ? "선택 안 됨 (0)" : "해당없음 (-1)") "`n"
    out .= "• ARIA 역할      : " (aRole != "" ? aRole : "(없음)") "`n"
    out .= "• ARIA 속성      : " (aProps != "" ? aProps : "(없음)") "`n"
    out .= "• 항목 상태      : " (iStat != "" ? iStat : "(없음)") "`n"
    out .= "• 부모 요소      : " (pName != "" ? pName : "(이름 없음)") " / Class: " (pCls != "" ? pCls : "(없음)") " / 선택: " (pSel == 1 ? "1" : pSel == 0 ? "0" : "-1") "`n"
    out .= "• 부모 ARIA 속성 : " (pProps != "" ? pProps : "(없음)") "`n`n"
    out .= "💡 이 요소가 UIA에서 정상 인식된다면 좌표/이미지(FindText) 없이도 100% 직접 제어가 가능합니다!"

    SetLog(out)
}

; ==========================================================
; [F11] 소프트폰 UIA 직접 제어 테스트 (업무예약 체크 + 콜대기 클릭)
; ==========================================================
RunSoftphoneControlTest() {
    softHwnd := WinExist("Softphone ahk_exe chrome.exe")
    if (!softHwnd) {
        for hwnd in WinGetList("ahk_exe chrome.exe") {
            try {
                if InStr(WinGetTitle("ahk_id " hwnd), "Softphone") {
                    softHwnd := hwnd
                    break
                }
            }
        }
    }

    if (!softHwnd) {
        SetLog("⚠️ 제목에 'Softphone'이 포함된 크롬 창을 찾지 못했습니다.`n소프트폰 창을 열어둔 상태에서 다시 시도해주세요.")
        return
    }

    t0 := A_TickCount
    renderHwnd := UIAHelper.WakeChromeAccessibility(softHwnd)
    Sleep(50)

    rootEl := UIAHelper.ElementFromHandle(renderHwnd ? renderHwnd : softHwnd)
    if (!rootEl) {
        SetLog("❌ 소프트폰 창의 UIA 루트 요소를 가져오지 못했습니다.")
        return
    }

    arr := UIAHelper.FindAllDescendants(rootEl)
    if (!arr) {
        ObjRelease(rootEl)
        SetLog("❌ 소프트폰 내부 요소를 탐색하지 못했습니다.")
        return
    }

    len := 0
    ComCall(3, arr, "Int*", &len)
    if (len < 5) {
        ObjRelease(arr)
        Sleep(250)
        arr := UIAHelper.FindAllDescendants(rootEl)
        if (arr)
            ComCall(3, arr, "Int*", &len)
    }

    reserveChkEl := 0
    reserveTxtEl := 0
    waitBtnEl := 0
    inCallDetected := false
    allSoftItems := ""

    Loop len {
        el := 0
        ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
        if (!el)
            continue

        name  := UIAHelper.GetName(el)
        ct    := UIAHelper.GetControlType(el)
        ctStr := UIAHelper.GetControlTypeStr(el)
        rc    := UIAHelper.GetRect(el)

        if (Trim(name) != "")
            allSoftItems .= "  • [" ctStr "] `"" name "`" (" rc.x "," rc.y " " rc.w "x" rc.h ")`n"

        if (InStr(name, "통화중") || InStr(name, "전화끊기")) {
            inCallDetected := true
        }
        if (InStr(name, "업무예약")) {
            if (ct == 50002 && !reserveChkEl) { ; CheckBox
                reserveChkEl := el
                el := 0
            } else if (ct == 50020 && !reserveTxtEl) { ; Text label
                reserveTxtEl := el
                el := 0
            }
        } else if (!waitBtnEl && InStr(name, "콜대기") && ct == 50000) {
            waitBtnEl := el
            el := 0
        }

        if (el)
            ObjRelease(el)
    }
    ObjRelease(arr)
    ObjRelease(rootEl)

    out := "=== 📞 소프트폰 UIA 직접 제어 테스트 (" (A_TickCount - t0) " ms) ===`n"
    out .= "• 소프트폰 HWND: " softHwnd " (총 요소: " len "개)`n"
    out .= "`n[소프트폰 내부 텍스트/버튼 전체 목록]`n" allSoftItems

    if (inCallDetected) {
        out .= "`n✅ 현재 [통화중] 상태로 감지되어 업무예약/콜대기 클릭을 건너뛰었습니다 (통화 보호)."
        if (reserveChkEl)
            ObjRelease(reserveChkEl)
        if (reserveTxtEl)
            ObjRelease(reserveTxtEl)
        if (waitBtnEl)
            ObjRelease(waitBtnEl)
        SetLog(out)
        return
    }

    if (reserveChkEl) {
        rc := UIAHelper.GetRect(reserveChkEl)
        tStateBefore := UIAHelper.GetToggleState(reserveChkEl)
        out .= "`n1) '업무예약' 확인란 발견! 좌표: (" rc.x ", " rc.y ") | 초기 체크상태: " tStateBefore "`n"
        if (tStateBefore == 1) {
            out .= "   ➔ 이미 체크(ON=1)되어 있어 클릭 생략!`n"
        } else {
            UIAHelper.Toggle(reserveChkEl)
            Sleep(40)
            tStateAfter := UIAHelper.GetToggleState(reserveChkEl)
            if (tStateAfter != 1) {
                UIAHelper.Invoke(reserveChkEl)
                Sleep(40)
                tStateAfter := UIAHelper.GetToggleState(reserveChkEl)
            }
            if (tStateAfter == 1) {
                out .= "   ➔ ✅ 마우스 이동 없이 UIA Toggle/Invoke만으로 체크 성공! (체크상태: 0 ➔ 1)`n"
            } else if (reserveTxtEl) {
                rcTxt := UIAHelper.GetRect(reserveTxtEl)
                Click(rcTxt.cx, rcTxt.cy)
                Sleep(40)
                tStateAfter := UIAHelper.GetToggleState(reserveChkEl)
                out .= "   ➔ 🖱️ '업무예약' 라벨 중심(" rcTxt.cx ", " rcTxt.cy ") 클릭 수행 (체크상태: " tStateAfter ")`n"
            }
        }
        ObjRelease(reserveChkEl)
    } else {
        out .= "`n1) ❌ '업무예약' 확인란을 찾지 못했습니다.`n"
    }
    if (reserveTxtEl)
        ObjRelease(reserveTxtEl)

    Sleep(80)

    if (waitBtnEl) {
        rc := UIAHelper.GetRect(waitBtnEl)
        out .= "`n2) '콜대기' 단추 발견! 좌표: (" rc.x ", " rc.y " " rc.w "x" rc.h ")`n"
        if UIAHelper.Invoke(waitBtnEl) {
            out .= "   ➔ ✅ 마우스 이동 없이 UIA Invoke()로 '콜대기' 직접 실행 성공!`n"
        } else {
            Click(rc.cx, rc.cy)
            out .= "   ➔ 🖱️ UIA 중심 좌표(" rc.cx ", " rc.cy ") 정밀 클릭 수행`n"
        }
        ObjRelease(waitBtnEl)
    } else {
        out .= "`n2) ❌ '콜대기' 단추를 찾지 못했습니다.`n"
    }

    SetLog(out)
}

; ==========================================================
; [Ctrl+F9] v5 점검 스냅샷 / [Ctrl+F10] 5초 변화 기록
;  - v5 개선(PC 환경 독립 / 전산 지연 대비)에 필요한 실제 화면 값을 한 번에 수집
;  - 개인정보 보호: 입력칸 값은 숫자를 *로 가리고, 40자 넘는 글은 글자 수만 표시 / 창 제목은 표시하지 않음
; ==========================================================
global V5Names := ["구독여부 편집", "구독여부", "구독계약번호", "구독계약번호 편집", "검색 도구", "제품검색", "증상검색", "Search"
                 , "최소화", "저장", "초기화", "처리내용", "무상", "유상", "제목", "내용", "발송업무", "Y", "N", "--없음--"]
global V5Contains := ["AI 추천", "유/무상"]
global V5Keywords := ["저장", "완료", "성공", "오류", "실패", "추천", "처리되었습니다", "되었습니다", "Saved", "Success", "Error"]

V5Mask(s) {
    s := RegExReplace(s, "\d", "*")
    s := RegExReplace(s, "[\r\n]+", " ")
    return (StrLen(s) > 40) ? "(" StrLen(s) "자)" : s
}

V5TargetChrome() {
    h := WinActive("ahk_exe chrome.exe")
    try {
        if (h && !InStr(WinGetTitle("ahk_id " h), "Softphone"))
            return h
    }
    for hwnd in WinGetList("ahk_exe chrome.exe") {
        try {
            t := WinGetTitle("ahk_id " hwnd)
            if (t != "" && !InStr(t, "Softphone") && (InStr(t, "콜센터") || InStr(t, "Salesforce")))
                return hwnd
        }
    }
    return 0
}

; 캐시 요청 (이름/종류/좌표/화면밖/클래스/사용가능/ARIA 역할/ARIA 속성/항목 상태)
V5CacheRequest() {
    static cr := 0
    if (cr)
        return cr
    UIAHelper.Init()
    try {
        ComCall(20, UIAHelper.uia, "Ptr*", &c := 0)
        for pid in [30005, 30003, 30001, 30022, 30012, 30010, 30101, 30102, 30026]
            ComCall(3, c, "Int", pid)
        cr := c
    }
    return cr
}

V5CachedStr(el, idx) {
    bstr := 0
    try ComCall(idx, el, "Ptr*", &bstr)
    if (!bstr)
        return ""
    s := StrGet(bstr, "UTF-16"), DllCall("oleaut32\SysFreeString", "Ptr", bstr)
    return s
}
V5CachedInt(el, idx, def := -1) {
    v := def
    try ComCall(idx, el, "Int*", &v)
    return v
}
V5CachedRect(el) {
    rc := Buffer(16, 0)
    try ComCall(75, el, "Ptr", rc)
    l := NumGet(rc, 0, "Int"), t := NumGet(rc, 4, "Int"), r := NumGet(rc, 8, "Int"), b := NumGet(rc, 12, "Int")
    return { x: l, y: t, w: r - l, h: b - t }
}

; 패턴 상태 (캐시 안 됨 - 일치한 요소에만 호출)
V5ExpandState(el) {          ; 0 접힘 / 1 펼침 / 2 일부 / 3 해당없음 / -1 패턴 없음
    pat := 0, v := -1
    try ComCall(16, el, "Int", 10005, "Ptr*", &pat)
    if (pat) {
        try ComCall(5, pat, "Int*", &v)
        ObjRelease(pat)
    }
    return v
}
V5ValueInfo(el) {            ; 값(가림) / 읽기전용 여부, 패턴 없으면 "-"
    pat := 0
    try ComCall(16, el, "Int", 10002, "Ptr*", &pat)
    if (!pat)
        return "-"
    bstr := 0, ro := -1
    try ComCall(4, pat, "Ptr*", &bstr)
    try ComCall(5, pat, "Int*", &ro)
    ObjRelease(pat)
    v := ""
    if (bstr)
        v := StrGet(bstr, "UTF-16"), DllCall("oleaut32\SysFreeString", "Ptr", bstr)
    return "'" V5Mask(v) "' ro=" ro
}

V5IsTarget(name) {
    global V5Names, V5Contains
    for n in V5Names
        if (name == n)
            return true
    for n in V5Contains
        if InStr(name, n)
            return true
    return false
}

; [변화 기록용 조건] 단추·콤보·입력칸·라디오·탭·트리·대화상자·탭 패널 + role=option/alert/status 만 (상담 대화 목록 수천 개를 빼서 표본 간격 단축)
;  실패하면 0 -> 전체 스캔
V5RecCond() {
    static cond := -1
    if (cond != -1)
        return cond
    cond := 0
    try UIAHelper.Init()
    if (A_PtrSize != 8 || UIAHelper.uia == "")   ; 32비트 VARIANT 전달 방식은 다름 -> 전체 스캔
        return cond := 0
    acc := 0
    try {
        specs := []
        for t in [50000, 50003, 50004, 50013, 50019, 50024, 50026, 50032, 50033]
            specs.Push([30003, t])
        for r in ["option", "alert", "status"]
            specs.Push([30101, r])                                                  ; AriaRole
        for sp in specs {
            v := Buffer(24, 0), bstr := 0
            if IsInteger(sp[2]) {
                NumPut("UShort", 3, v, 0), NumPut("Int", sp[2], v, 8)               ; VT_I4
            } else {
                bstr := DllCall("oleaut32\SysAllocString", "WStr", sp[2], "Ptr")
                NumPut("UShort", 8, v, 0), NumPut("Ptr", bstr, v, 8)                ; VT_BSTR
            }
            c := 0
            ComCall(23, UIAHelper.uia, "Int", sp[1], "Ptr", v, "Ptr*", &c)          ; CreatePropertyCondition
            if (bstr)
                DllCall("oleaut32\SysFreeString", "Ptr", bstr)
            if (!acc) {
                acc := c
            } else {
                o := 0
                ComCall(28, UIAHelper.uia, "Ptr", acc, "Ptr", c, "Ptr*", &o)        ; CreateOrCondition
                ObjRelease(acc), ObjRelease(c), acc := o
            }
        }
    } catch {
        if (acc)
            ObjRelease(acc)
        acc := 0
    }
    return cond := acc
}

; 대상 창의 요소 목록 (캐시 포함) -> [{el(해제 필요), name, ct, rc, off, cls, en, role, aria, stat}]
;  cond: 0 = 전체 (스냅샷) / 조건 = 그 조건에 맞는 요소만 (변화 기록)
V5Collect(hwnd, &rootRect, cond := 0) {
    items := []
    renderHwnd := UIAHelper.WakeChromeAccessibility(hwnd)
    rootEl := UIAHelper.ElementFromHandle(renderHwnd ? renderHwnd : hwnd)
    if (!rootEl)
        return items
    rootRect := UIAHelper.GetRect(rootEl)
    arr := 0
    try ComCall(8, rootEl, "Int", 4, "Ptr", cond ? cond : UIAHelper.trueCond, "Ptr", V5CacheRequest(), "Ptr*", &arr)
    ObjRelease(rootEl)
    if (!arr)
        return items
    len := 0
    ComCall(3, arr, "Int*", &len)
    Loop len {
        el := 0
        try ComCall(4, arr, "Int", A_Index - 1, "Ptr*", &el)
        if (!el)
            continue
        items.Push({ el: el, name: Trim(V5CachedStr(el, 55)), ct: V5CachedInt(el, 53, 0), rc: V5CachedRect(el)
                   , off: V5CachedInt(el, 70), cls: V5CachedStr(el, 62), en: V5CachedInt(el, 60)
                   , role: V5CachedStr(el, 77), aria: V5CachedStr(el, 78), stat: V5CachedStr(el, 74) })
    }
    ObjRelease(arr)
    return items
}
V5Release(items) {
    for it in items
        try ObjRelease(it.el)
}

V5Line(it, wx, wy) {
    s := "[" it.ct "] '" V5Mask(it.name) "' 창기준(" (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h ")"
    s .= " 화면밖=" it.off " 사용가능=" it.en
    if (it.role != "")
        s .= " role=" it.role
    if (it.aria != "")
        s .= " aria=" it.aria
    if (it.stat != "")
        s .= " 상태=" it.stat
    if (it.cls != "")
        s .= " class=" SubStr(it.cls, 1, 50)
    return s
}

RunV5Snapshot() {
    hwnd := V5TargetChrome()
    if (!hwnd) {
        SetLog("⚠️ 세일즈포스 크롬 창을 찾지 못했습니다. 상담창을 클릭한 뒤 Ctrl+F9를 눌러주세요.")
        return
    }
    t0 := A_TickCount
    out := "=== 🧪 v5 점검 스냅샷 (" FormatTime(, "HH:mm:ss") ") ===`n"
    ; 1) 환경
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
    out .= "[환경] AHK " A_AhkVersion " " (A_PtrSize * 8) "비트 / 시스템 DPI " A_ScreenDPI " / 주 화면 " A_ScreenWidth "x" A_ScreenHeight "`n"
    winDpi := 0
    try winDpi := DllCall("GetDpiForWindow", "Ptr", hwnd, "UInt")
    out .= "[환경] 크롬 창 " wx "," wy " " ww "x" wh " / 최대화=" WinGetMinMax("ahk_id " hwnd) " / 창 DPI " winDpi "`n"
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &ml, &mt, &mr, &mb)
        hMon := DllCall("MonitorFromPoint", "Int64", (((mt + mb) // 2) << 32) | (((ml + mr) // 2) & 0xFFFFFFFF), "UInt", 2, "Ptr")
        dx := 0, dy := 0
        try DllCall("shcore\GetDpiForMonitor", "Ptr", hMon, "Int", 0, "UInt*", &dx, "UInt*", &dy)
        out .= "[환경] 모니터" A_Index (A_Index == MonitorGetPrimary() ? "(주)" : "") ": " ml "," mt " " (mr - ml) "x" (mb - mt) " DPI " dx "`n"
    }
    items := V5Collect(hwnd, &rootRect)
    out .= "[환경] 웹 화면 영역(창기준) " (rootRect.x - wx) "," (rootRect.y - wy) " " rootRect.w "x" rootRect.h " / 요소 " items.Length "개`n"

    ; 2) 핵심 요소
    out .= "`n[핵심 요소] (펼침: 0 접힘/1 펼침/-1 없음, 값은 숫자 가림)`n"
    found := 0
    for it in items {
        if !V5IsTarget(it.name)
            continue
        found++
        line := "  • " V5Line(it, wx, wy)
        exp := V5ExpandState(it.el)
        if (exp != -1)
            line .= " 펼침=" exp
        if (it.ct == 50004 || it.ct == 50003 || it.ct == 50000) {
            vi := V5ValueInfo(it.el)
            if (vi != "-")
                line .= " 값=" vi
        }
        sel := UIAHelper.GetSelectionState(it.el)
        if (sel != -1)
            line .= " 선택=" sel
        tg := UIAHelper.GetToggleState(it.el)
        if (tg != -1)
            line .= " 체크=" tg
        out .= line "`n"
    }
    if (!found)
        out .= "  (해당 이름의 요소 없음)`n"

    ; 3) 목록: 서랍 트리 항목(50024)을 먼저 따로 (옵션·목록 줄에 밀려 안 보이던 문제), 그다음 드롭다운 옵션(role=option)만
    out .= "`n[서랍 목록: 트리 항목(50024)]`n"
    n := 0
    for it in items {
        if (it.ct != 50024)
            continue
        if (++n > 60) {
            out .= "  ... (60개까지만 표시)`n"
            break
        }
        line := "  • " V5Line(it, wx, wy)
        sel := UIAHelper.GetSelectionState(it.el)
        if (sel != -1)
            line .= " 선택=" sel
        out .= line "`n"
    }
    if (!n)
        out .= "  (없음)`n"
    out .= "`n[드롭다운 옵션: 50007 role=option]`n"
    n := 0
    for it in items {
        if (it.ct != 50007 || it.role != "option")
            continue
        if (++n > 40) {
            out .= "  ... (40개까지만 표시)`n"
            break
        }
        line := "  • " V5Line(it, wx, wy)
        sel := UIAHelper.GetSelectionState(it.el)
        if (sel != -1)
            line .= " 선택=" sel
        out .= line "`n"
    }
    if (!n)
        out .= "  (없음)`n"
    out .= "`n[상담결과 추천 표 셀 / 라디오]`n"
    n := 0
    for it in items {
        if !((it.ct == 50029 && InStr(it.cls, "divTableTRColForGeneralD")) || it.ct == 50013)
            continue
        line := "  • " V5Line(it, wx, wy)
        if (it.ct == 50029 && RegExMatch(it.cls, "divTableTRColForGeneral\S*", &mc))   ; 50자에서 잘리는 class 중 열 구분 부분만 따로
            line .= " 열=" mc[0]
        sel := UIAHelper.GetSelectionState(it.el)
        if (sel != -1)
            line .= " 선택=" sel
        out .= line "`n"
        n++
    }
    if (!n)
        out .= "  (없음)`n"
    V5Release(items)
    out .= "`n⏱️ " (A_TickCount - t0) "ms  |  💡 [결과 복사]로 복사해 보내주세요 (고객 이름이 보이면 가려주세요)"
    SetLog(out)
}

; [Ctrl+F10] 누른 뒤 5초 동안 화면 변화 기록 (저장 / 서랍 열기 / 드롭다운 열기 직후에 사용)
; [Ctrl+Shift+F10] 15초 기록 (AI 추천처럼 결과가 5초 넘게 걸리는 동작용)
RunV5ChangeRecord(durMs := 5000) {
    hwnd := V5TargetChrome()
    if (!hwnd) {
        SetLog("⚠️ 세일즈포스 크롬 창을 찾지 못했습니다.")
        return
    }
    SetLog("⏺️ " (durMs // 1000) "초 동안 화면 변화를 기록합니다... 지금 확인할 동작(저장/AI 추천/서랍 열기/드롭다운 열기)을 하세요.")
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    prev := Map(), names := Map(), events := [], samples := 0
    recCond := V5RecCond()   ; 필요한 종류만 (실패하면 0 = 전체 스캔)
    t0 := A_TickCount
    while ((A_TickCount - t0) < durMs) {
        ts := A_TickCount - t0
        items := V5Collect(hwnd, &rr, recCond)
        cur := Map()
        idx := Map()
        for it in items {
            ; 목록 항목(50007)은 드롭다운 옵션(role=option)만 - 상담 대화 목록·필드 줄(고객 정보 값이 이름에 섞임)은 기록하지 않음
            keep := (it.ct == 50007) ? (it.role == "option")
                  : (V5IsTarget(it.name) || it.ct == 50024 || it.ct == 50032 || it.ct == 50033)
            if (!keep && StrLen(it.name) <= 40 && (it.ct == 50020 || it.ct == 50025 || it.role == "alert" || it.role == "status")) {
                for k in V5Keywords
                    if InStr(it.name, k) {
                        keep := true
                        break
                    }
            }
            if (!keep)
                continue
            base := it.ct "|" it.name
            idx[base] := (idx.Has(base) ? idx[base] : 0) + 1
            key := base "#" idx[base]
            names[key] := "[" it.ct "] '" V5Mask(it.name) "' #" idx[base]   ; 종류 번호·순번은 가리지 않고 이름만 가림
            st := (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h " 밖=" it.off " 사용=" it.en " aria=" it.aria " 상태=" it.stat
            if (V5IsTarget(it.name)) {
                exp := V5ExpandState(it.el)
                if (exp != -1)
                    st .= " 펼침=" exp
            }
            cur[key] := st
        }
        V5Release(items)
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
    out := "=== ⏺️ " (durMs // 1000) "초 변화 기록 (" FormatTime(, "HH:mm:ss") ", 표본 " samples "회) ===`n"
    for e in events
        out .= e "`n"
    if (events.Length <= 1)
        out .= "(변화 없음)`n"
    out .= "`n💡 [결과 복사]로 복사해 보내주세요"
    SetLog(out)
}

; ==========================================================
; [Ctrl+F11] CSMS 점검 스냅샷 (읽기 전용 - 클릭·입력 없음)
;  - 지금 앞에 있는 크롬 탭(CSMS 탭을 눌러 앞에 띄운 상태)의 화면 구조를 읽어, 세일즈포스처럼 화면 읽기(UIA)로 제어할 수 있는지 판단
;    (크롬은 '앞에 있는 탭'만 화면 읽기에 보여 줌)
;  - 확인 항목: 요소 종류별 개수 / 문서·프레임 / 입력칸(값 읽기·쓰기 가능 여부) / 콤보 / 단추(누르기 패턴) / 체크·라디오 / 탭·메뉴 / 링크 / 표 머리글
;  - 개인정보 보호: 입력칸 값은 '빈 값 / 숫자 N자 / 글자 N자'만 / 숫자는 * / 40자 넘는 이름은 글자 수만
;                  / 사람 이름처럼 보이는 2~4자 한글(흔한 화면 단어 제외)은 가림 / 창 제목은 표시하지 않음 / 일반 글(50020)은 개수만
; ==========================================================
global CsUiWords := "조회 저장 검색 닫기 확인 취소 등록 수정 삭제 초기화 출력 신규 선택 이전 다음 메뉴 전체 고객 상담 접수 이력 계약 해지 변경 설정 "
    . "처리 완료 담당 메모 주소 이름 성명 고객명 전화 휴대폰 연락처 번호 상태 구분 유형 내용 제목 일자 날짜 시간 금액 결과 사유 비고 첨부 파일 엑셀 "
    . "인쇄 추가 적용 복사 이동 열기 보기 상세 목록 로그 도움말 공지 알림 요청 승인 반려 발송 문자 통화 녹취 접수번호 계약번호 제품 모델 증상 방문 "
    . "예약 일정 기사 센터 지점 부서 사번 회원 가입 납부 요금 청구 결제 카드 계좌 은행 렌탈 구독 케어 서비스 해지문의 문의 답변 이관 종결 진행 대기 "
    . "닫힘 열림 메인 화면 새로고침 업무 공통 기본 정보 고객정보 상담이력 계약정보 처리내용 접수내용 메시지 템플릿 예 아니오 사용 미사용 동의 거부 편집"

; 이름 가림: 한글 덩어리마다 흔한 화면 단어 목록(CsUiWords)에 있으면 그대로, 없으면 글자 수만 (허용 목록 방식)
;  - '콜센터-김춘우' -> '(한글3자)-(한글3자)', '홍길동 고객님' -> '(한글3자) (한글3자)' / 숫자는 * / 40자 초과는 글자 수만
CsMask(s) {
    global CsUiWords
    s := V5Mask(Trim(s))
    if RegExMatch(s, "^\(\d+자\)$")        ; 40자 초과 -> 이미 글자 수만
        return s
    out := "", pos := 1
    while RegExMatch(s, "[가-힣]+", &m, pos) {
        out .= SubStr(s, pos, m.Pos - pos)
        out .= InStr(" " CsUiWords " ", " " m[0] " ") ? m[0] : "(한글" m.Len "자)"
        pos := m.Pos + m.Len
    }
    return out SubStr(s, pos)
}

CsHasPat(el, pid) {          ; 패턴 지원 여부 (10000 누르기 / 10002 값 / 10005 펼침 / 10010 선택 / 10015 체크)
    pat := 0
    try ComCall(16, el, "Int", pid, "Ptr*", &pat)
    if (pat) {
        ObjRelease(pat)
        return true
    }
    return false
}

CsValueInfo(el) {            ; 값 패턴: 내용 대신 '빈 값 / 숫자 N자 / 글자 N자' + 읽기전용 여부
    pat := 0
    try ComCall(16, el, "Int", 10002, "Ptr*", &pat)
    if (!pat)
        return "값패턴=없음"
    bstr := 0, ro := -1
    try ComCall(4, pat, "Ptr*", &bstr)     ; get_CurrentValue
    try ComCall(5, pat, "Int*", &ro)       ; get_CurrentIsReadOnly
    ObjRelease(pat)
    v := ""
    if (bstr)
        v := StrGet(bstr, "UTF-16"), DllCall("oleaut32\SysFreeString", "Ptr", bstr)
    kind := (v == "") ? "빈 값" : RegExMatch(v, "^[\d\s\-.,:/]+$") ? "숫자 " StrLen(v) "자" : "글자 " StrLen(v) "자"
    return "값=" kind " 읽기전용=" ro
}

CsTargetChrome(&hasCsms) {
    hasCsms := false
    h := WinActive("ahk_exe chrome.exe")
    try {
        if (h && !InStr(WinGetTitle("ahk_id " h), "Softphone")) {
            hasCsms := InStr(WinGetTitle("ahk_id " h), "CSMS") ? true : false
            return h
        }
    }
    for hwnd in WinGetList("ahk_exe chrome.exe") {
        try {
            if InStr(WinGetTitle("ahk_id " hwnd), "CSMS") {
                hasCsms := true
                return hwnd
            }
        }
    }
    return 0
}

RunCsmsSnapshot() {
    hwnd := CsTargetChrome(&hasCsms)
    if (!hwnd) {
        SetLog("⚠️ 크롬 창을 찾지 못했습니다. CSMS 탭을 눌러 앞에 띄운 뒤 Ctrl+F11을 눌러주세요.")
        return
    }
    ; 세일즈포스 탭이 앞에 있으면 읽지 않음 (상담 화면의 고객 정보가 결과에 섞이지 않도록 - 제목에 CSMS가 없는 CSMS 화면은 막지 않음)
    t := ""
    try t := WinGetTitle("ahk_id " hwnd)
    if (!hasCsms && (t == "" || RegExMatch(t, "i)Salesforce|콜센터"))) {
        SetLog("⚠️ 앞에 있는 탭이 CSMS가 아닙니다(세일즈포스). CSMS 탭을 눌러 앞에 띄운 뒤 Ctrl+F11을 눌러주세요.")
        return
    }
    SetLog("🧪 CSMS 화면 구조를 읽는 중... (요소가 많으면 몇 초 걸립니다)")
    t0 := A_TickCount
    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
    items := V5Collect(hwnd, &rootRect)
    scanMs := A_TickCount - t0

    ctName := Map(50000, "단추", 50002, "체크", 50003, "콤보", 50004, "입력칸", 50005, "링크", 50006, "그림", 50007, "목록항목", 50008, "목록"
        , 50009, "메뉴", 50010, "메뉴줄", 50011, "메뉴항목", 50013, "라디오", 50014, "스크롤", 50018, "탭묶음", 50019, "탭", 50020, "글"
        , 50021, "도구줄", 50023, "트리", 50024, "트리항목", 50025, "사용자정의", 50026, "그룹", 50028, "격자", 50029, "칸", 50030, "문서"
        , 50031, "분할단추", 50032, "창", 50033, "구역", 50034, "머리글", 50035, "머리글칸", 50036, "표", 50037, "제목줄")
    counts := Map()
    for it in items
        counts[it.ct] := (counts.Has(it.ct) ? counts[it.ct] : 0) + 1

    out := "=== 🧪 CSMS 점검 스냅샷 (" FormatTime(, "HH:mm:ss") ") ===`n"
    out .= "[환경] 대상: 앞에 있는 크롬 창 (제목에 CSMS " (hasCsms ? "있음" : "없음 - CSMS 탭이 앞에 있는지 확인") ") / 창 " wx "," wy " " ww "x" wh "`n"
    out .= "[환경] 웹 화면 영역(창기준) " (rootRect.x - wx) "," (rootRect.y - wy) " " rootRect.w "x" rootRect.h " / 요소 " items.Length "개 / 읽기 " scanMs "ms`n"
    if (items.Length < 10)
        out .= "⚠️ 요소가 거의 없습니다. 화면 읽기가 막혀 있거나(플러그인·그림 화면) 탭이 아직 그려지지 않았을 수 있습니다. 탭을 한 번 클릭한 뒤 다시 눌러보세요.`n"

    ; 요소 종류별 개수 (많은 순)
    arrC := []
    for ct, n in counts
        arrC.Push({ ct: ct, n: n })
    Loop arrC.Length - 1 {             ; 많은 순 정렬 (개수가 적어 단순 정렬)
        i := A_Index
        Loop arrC.Length - i
            if (arrC[A_Index].n < arrC[A_Index + 1].n)
                tmp := arrC[A_Index], arrC[A_Index] := arrC[A_Index + 1], arrC[A_Index + 1] := tmp
    }
    line := ""
    for c in arrC
        line .= (line != "" ? ", " : "") (ctName.Has(c.ct) ? ctName[c.ct] : c.ct) " " c.n
    out .= "[종류별 개수] " line "`n"

    ; 목록 출력 도우미: 화면 안 요소 먼저, 최대 cap개
    Section(title, ctList, cap, extraFn := 0) {
        sel := []
        for pass in [0, 1] {
            for it in items {
                ok := false
                for c in ctList
                    if (it.ct == c) {
                        ok := true
                        break
                    }
                ; 목록 항목(50007)은 드롭다운 옵션(role=option)만 (필드 줄·대화 문장처럼 고객 정보가 섞인 줄 제외 - 변화 기록과 같은 기준)
                if (ok && ((it.off == 1) == (pass == 1)) && (it.ct != 50007 || it.role == "option"))
                    sel.Push(it)
            }
        }
        total := sel.Length
        res := "`n[" title "] " total "개" (total > cap ? " (화면 안 먼저 " cap "개까지 표시)" : "") "`n"
        for it in sel {
            if (A_Index > cap)
                break
            s := "  • [" it.ct "] '" CsMask(it.name) "' 창기준(" (it.rc.x - wx) "," (it.rc.y - wy) " " it.rc.w "x" it.rc.h ") 밖=" it.off " 사용=" it.en
            if (it.role != "")
                s .= " role=" it.role
            if (extraFn)
                s .= " " extraFn(it)
            res .= s "`n"
        }
        return res
    }

    out .= Section("문서·프레임", [50030], 10)
    out .= Section("입력칸", [50004], 40, (it) => CsValueInfo(it.el))
    out .= Section("콤보", [50003], 30, (it) => "펼침=" V5ExpandState(it.el) " " CsValueInfo(it.el))
    out .= Section("단추", [50000, 50031], 60, (it) => "누르기=" (CsHasPat(it.el, 10000) ? "가능" : "없음"))
    out .= Section("체크·라디오", [50002, 50013], 30, (it) => "체크=" UIAHelper.GetToggleState(it.el) " 선택=" UIAHelper.GetSelectionState(it.el))
    out .= Section("탭·메뉴", [50019, 50011], 40, (it) => "선택=" UIAHelper.GetSelectionState(it.el) " 누르기=" (CsHasPat(it.el, 10000) ? "가능" : "없음"))
    out .= Section("링크", [50005], 40, (it) => "누르기=" (CsHasPat(it.el, 10000) ? "가능" : "없음"))
    out .= Section("표 머리글", [50035], 40)
    out .= Section("드롭다운 옵션·트리 항목", [50007, 50024], 25, (it) => "선택=" UIAHelper.GetSelectionState(it.el))

    ; 표 요약 (칸 내용은 출력하지 않음)
    nTable := (counts.Has(50036) ? counts[50036] : 0) + (counts.Has(50028) ? counts[50028] : 0)
    nRow := 0, nCell := 0
    for it in items {
        if (it.role == "row")
            nRow++
        else if (it.role == "gridcell" || it.role == "cell")
            nCell++
    }
    out .= "`n[표 요약] 표·격자 " nTable "개 / 행(role=row) " nRow "개 / 칸(role=cell·gridcell) " nCell "개 (칸 내용은 표시하지 않음)`n"

    ; 제어 가능 여부 요약
    eTot := 0, eVal := 0, eRw := 0, bTot := 0, bInv := 0
    for it in items {
        if (it.ct == 50004) {
            eTot++
            vi := CsValueInfo(it.el)
            if !InStr(vi, "없음")
                eVal++
            if InStr(vi, "읽기전용=0")
                eRw++
        } else if (it.ct == 50000 && bTot < 300) {
            bTot++
            if CsHasPat(it.el, 10000)
                bInv++
        }
    }
    out .= "[제어 가능 요약] 입력칸 " eTot "개 중 값 읽기 가능 " eVal "개 / 값 쓰기 가능(읽기전용 아님) " eRw "개"
         . " / 단추 " bTot "개 중 누르기 패턴 " bInv "개`n"
    out .= "[참고] 일반 글(50020) " (counts.Has(50020) ? counts[50020] : 0) "개는 고객 정보가 섞일 수 있어 내용을 표시하지 않습니다.`n"
    V5Release(items)
    out .= "`n⏱️ 전체 " (A_TickCount - t0) "ms  |  💡 [결과 복사]로 복사해 보내주세요 (고객 이름·번호가 보이면 가려주세요)"
    SetLog(out)
}

$F9::  RunWindowScanTest()
$F10:: RunPointInspectTest()
$F11:: RunSoftphoneControlTest()
$^F9::  RunV5Snapshot()
$^F10:: RunV5ChangeRecord()
$^+F10:: RunV5ChangeRecord(15000)
$^F11:: RunCsmsSnapshot()

; 결과 복사 / 종료는 테스터 창이 활성일 때만 (다른 창에서의 Ctrl+C, 업무 스크립트의 Esc 비상 중지를 가로채지 않도록)
#HotIf WinActive("ahk_id " TestGui.Hwnd)
^c:: CopyLogToClipboard()
Esc:: ExitApp()
#HotIf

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
TestGui.Add("Text", "x15 y38 w650", "• [F9] 활성(또는 크롬) 창 전체 핵심 요소 스캔   |   • [F10] 마우스 커서 아래 요소 정밀 분석`n• [F11] 소프트폰 '업무예약 체크 + 콜대기' UIA 직접 제어 테스트   |   • 결과 복사: 단추 / 이 창에서 Ctrl+C   |   • 이 창에서 [Esc] 종료")

btnScan  := TestGui.Add("Button", "x15 y82 w155 h30", "[F9] 크롬 창 스캔")
btnPoint := TestGui.Add("Button", "x180 y82 w165 h30", "[F10] 마우스 위치 분석")
btnSoft  := TestGui.Add("Button", "x355 y82 w165 h30", "[F11] 소프트폰 제어 테스트")
btnCopy  := TestGui.Add("Button", "x530 y82 w135 h30", "결과 복사")

btnScan.OnEvent("Click", (*) => RunWindowScanTest())
btnPoint.OnEvent("Click", (*) => RunPointInspectTest())
btnSoft.OnEvent("Click", (*) => RunSoftphoneControlTest())
btnCopy.OnEvent("Click", (*) => CopyLogToClipboard())

TestGui.SetFont("s9 norm cWhite", "Consolas")
global LogEdit := TestGui.Add("Edit", "x15 y122 w650 h380 ReadOnly Multi VScroll Background121212",
    "대기 중...`r`n`r`n1) 세일즈포스 상담창 또는 소프트폰 크롬 창을 띄워둔 상태에서 [F9] 키를 눌러보세요.`r`n2) 특정 버튼/입력칸 위에 마우스를 올리고 [F10] 키를 누르면 해당 요소의 UIA 정보가 표시됩니다.")

TestGui.OnEvent("Close", (*) => ExitApp())
TestGui.Show("w680 h518")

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

$F9::  RunWindowScanTest()
$F10:: RunPointInspectTest()
$F11:: RunSoftphoneControlTest()

; 결과 복사 / 종료는 테스터 창이 활성일 때만 (다른 창에서의 Ctrl+C, 업무 스크립트의 Esc 비상 중지를 가로채지 않도록)
#HotIf WinActive("ahk_id " TestGui.Hwnd)
^c:: CopyLogToClipboard()
Esc:: ExitApp()
#HotIf

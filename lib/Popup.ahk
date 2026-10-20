; ==========================================================
; [lib\Popup.ahk] 다크 팝업 엔진(PopupManager) 및 이력셋/변수/발송문구/증상 선택 메뉴
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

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

    ActivateWin(VarPrevHwnd, 1)
    ReleaseModifiers(30)

    A_Clipboard := text
    ClipWait(0.8)
    Sleep(50)

    Send("^v")
    Sleep(350) ; 브라우저/에디터가 클립보드 내용을 읽어들일 때까지 대기 후 복원

    SafeRestoreClipboard(clipBakAll, clipBakText)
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
            { key: "F1", text: "[F1]  납부방법 변경 포함",            color: "81C784", stepY: 28, action: (*) => ExecuteStep4_SendMessage(true, false) },
            { key: "F2", text: "[F2]  미포함",                        color: "4FC3F7", stepY: 32, action: (*) => ExecuteStep4_SendMessage(false, false) },
            { key: "F3", text: "[F3]  납부방법 변경 포함 (변수삭제)", color: "FF8A80", stepY: 28, action: (*) => ExecuteStep4_SendMessage(true, true) },
            { key: "F4", text: "[F4]  미포함 (변수삭제)",             color: "FFAB91", stepY: 32, action: (*) => ExecuteStep4_SendMessage(false, true) }
        ]
    })
}

; ==========================================================
; [증상 선택 다크테마 메뉴 팝업 (F1 ~ F11)]
; 외부 '증상목록.txt' (SymptomList 배열)에서 항목을 자동 생성
; ==========================================================
ShowSymptomMenu(ownerHwnd := 0) {
    global SymptomList, Step3Context

    LoadSymptomList()   ; 증상목록.txt 변경 시에만 재파싱 (미변경 시 0ms)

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


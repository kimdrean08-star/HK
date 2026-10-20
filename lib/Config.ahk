; ==========================================================
; [lib\Config.ahk] 외부 설정 파일(ConfigFile) 및 세션 상태 저장(hud_config.ini)
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================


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
SaveSessionState(isEmergencyStopped := false) {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
    try {
        cNo := (CurrentContractNo == "12345678") ? "" : CurrentContractNo
        IniWrite(CurrentCustomerName,         HudIniFile, "Session", "CustomerName")
        IniWrite(CurrentPhoneNumber,          HudIniFile, "Session", "PhoneNumber")
        IniWrite(CurrentArsType,              HudIniFile, "Session", "ArsType")
        IniWrite(cNo,                         HudIniFile, "Session", "ContractNo")
        IniWrite(CurrentProductGroup,         HudIniFile, "Session", "ProductGroup")
        IniWrite(String(TargetChromeHwnd),    HudIniFile, "Session", "TargetChromeHwnd")
        IniWrite(String(SoftphoneChromeHwnd), HudIniFile, "Session", "SoftphoneChromeHwnd")
        if (isEmergencyStopped)
            IniWrite("1", HudIniFile, "Session", "EmergencyStopped")
    }
}

LoadSessionState() {
    global HudIniFile, CurrentCustomerName, CurrentPhoneNumber, CurrentArsType
    global CurrentContractNo, CurrentProductGroup, TargetChromeHwnd, SoftphoneChromeHwnd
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
; [설정 파일 관리 통합 (ConfigFile)] 제품매핑 / 이력셋 / 증상목록 / 발송문구 공통 처리
;  - 파일이 없으면 기본 내용 생성(이력셋 제외) / 수정시각+크기 스탬프가 바뀐 경우에만 다시 읽음
;  - 파일별 Parse 함수는 { data, warnings } 반환, Apply 함수가 전역 변수에 반영
;  - 형식이 잘못된 줄은 실행 로그에 기록하고 툴팁으로 안내 (조용히 기본값으로 처리되던 문제 개선)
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
        if (res.warnings.Length) {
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

; ---------- 증상목록.txt ----------
DefaultSymptomListText() {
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
    return defaultSymptoms
}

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

; ---------- 발송문구.txt ----------
DefaultSendMessageText() {
    global SendTitleText, SendContentText
    return "# ==========================================================`n"
         . "# [F3 발송업무 자동 입력 제목 & 본문 설정 파일]`n"
         . "# ==========================================================`n"
         . "[제목]`n" SendTitleText "`n`n[내용]`n" SendContentText "`n"
}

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

; ---------- 이력셋.txt (파일이 없으면 생성하지 않고 기본 템플릿 사용) ----------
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

; ---------- 제품매핑.txt ----------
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

; 제품매핑.txt 기본 내용 (구분자: 탭)
DefaultProductMapText() {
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
    return defaultContent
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


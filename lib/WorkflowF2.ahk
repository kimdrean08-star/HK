; ==========================================================
; [lib\WorkflowF2.ahk] F2: 세일즈포스 상담 입력(1부/2부) 및 상담 결과 추천
; salesforce_auto_v4.ahk 에서 #Include 로 불러오는 모듈 (함수/클래스 정의만 포함, 자동 실행 코드 없음)
; ==========================================================

; ==========================================================
; [2번 기능] 세일즈포스 상담 입력 12단계 완결 (순수 UIA 제어 + 마우스 자동 복귀)
; ==========================================================
ProcessStep3_Salesforce() {
    global CurrentContractNo, CurrentProductGroup, Step3Context, Step3ClipBak, Step3ClipBakAll
    global IsMacroRunning, IsConfirming, CurrentPhoneNumber, TargetChromeHwnd
    global LastProdSearch

    ; [중복 실행 방지] 다른 매크로(Alt+`/Alt+3 등)가 진행 중이면 동시 실행으로 인한 입력 꼬임 차단
    if !CanStartMacro()   ; 다른 매크로 진행 중이면 안내 후 중단 (동시 실행으로 인한 입력 꼬임 차단)
        return

    ; [상담 결과 추천 모달 즉시 감지 (순수 UIA)] 모달이 이미 떠 있는 상태라면 추천 메뉴로 직행
    chkHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_exe chrome.exe")
    if (chkHwnd) {
        modalChk := UIAHelper.ScanRecommendModal(chkHwnd)
        if (modalChk.isOpen) {
            ShowRecommendMenu()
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
    PopupManager.Close()
    if (Step3Context.HasOwnProp("chromeHwnd"))
        RestoreStep3Clipboard()
    Step3Context := {}

    BeginMacro("F2 상담입력 1부")
    ; [사전 단계 예외 안전장치] 계약번호 추출 ~ 상담 창 전환 중 예외 발생 시 실행 플래그 해제 & 클립보드 원본 복원 후 오류 전파
    try {
        Step3ClipBak := A_Clipboard      ; 작업 전 순수 텍스트 백업 (대용량 메모리/클립보드 지연 완벽 방지)
        Step3ClipBakAll := (Step3ClipBak == "") ? ClipboardAll() : ""   ; 텍스트가 없는 클립보드(이미지 등)만 바이너리 백업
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
            if (extractedNo != CurrentContractNo)   ; 다른 계약번호 -> 이전 계약의 제품군 잔여값 제거 (오른쪽 셀 복사 실패 시 이전 제품 오검색 방지)
                CurrentProductGroup := ""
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
            ; 확인창 표시 중에도 IsMacroRunning은 유지 (F2 재진입 / 콜 감시 타이머 끼어들기 차단)
            ; Esc는 IsConfirming 플래그로 비상 중지 대신 확인창 취소로만 동작
            msg := "[" sourceLabel "]에서 찾은 계약번호로 세일즈포스 입력을 진행할까요?`n`n"
                 . "계약번호 : " extractedNo
                 . "`n제품군   : " (extractedProduct != "" ? extractedProduct : "(미확인 - 기본 '" GetProductInfo("").mid "'로 검색)")
                 . (CurrentPhoneNumber != "" ? "`n현재 인입 : " CurrentPhoneNumber : "")
            IsConfirming := true
            answer := MsgBox(msg, "계약번호 확인", "OKCancel Iconi Default1 0x40000")   ; 0x40000 = 항상 위 (다른 창 뒤로 숨어 단축키가 막힌 채 방치되는 것 방지)
            IsConfirming := false
            if (answer != "OK") {
                EndMacro()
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
            EndMacro()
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
            EndMacro()
            RestoreStep3Clipboard()
            Tip("⚠️ 상담 크롬 창 없음 (F6 또는 Alt+Q로 상담창을 먼저 고정해주세요)", 2500)
            return
        }
        Sleep(50)

        Send("^1")
        Sleep(60) ; 1번 탭 전환 시작 대기 (이후 '구독여부 편집' 단추가 보일 때까지 조건 대기)
    } catch Any as gapErr {
        EndMacro()
        IsConfirming   := false
        RestoreStep3Clipboard()
        throw gapErr
    }

    ; -------------------------------------------------------------
    ; [마우스 위치 기억 (마우스 잠금 제거됨)] 현재 마우스 위치 기억
    ; -------------------------------------------------------------
    MouseGetPos(&origX, &origY)

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [1단계] UIA로 [단추] "구독여부 편집" 연필 단추 탐색 (1번 탭 전환 완료 확인을 겸함)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 세일즈포스 화면(구독여부 편집) 확인 중...", 0)
        sfY1 := rect[2] + 140
        sfY2 := rect[4] - 100

        ; 1번 탭 렌더링이 끝나 단추가 보이는 즉시 진행 (최대 1.5초)
        uiaPencil := WaitUntil(() => UIAHelper.FindSubPencil(chromeHwnd, sfY1, sfY2), 1500, 100)
        if (!uiaPencil) {
            Tip("❌ '구독여부 편집' 단추 미발견으로 F2 취소됨", 2000)
            return
        }
        pencilX := uiaPencil.x
        pencilY := uiaPencil.y

        ; ---------------------------------------------------------
        ; [1-1단계] 검색 도구 서랍 상태 확인 (1번 탭 전환이 확인된 뒤에 스캔 -> 전환 중 화면을 잘못 읽지 않도록)
        ;  - 서랍이 열려 있으면 구독여부 연필/드롭다운 영역을 가려 클릭이 서랍으로 들어가므로 먼저 최소화
        ;  - 닫혀 있으면 이 스캔 결과('검색 도구' 단추 좌표)를 4단계에서 그대로 재사용 (추가 스캔 없음)
        ;  - 상담 화면이 아니면(연필 단추 없음) 위에서 이미 중단되므로 서랍을 괜히 접지 않음
        ; ---------------------------------------------------------
        drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
        searchToolX := drawer.utilityBtn ? drawer.utilityBtn.cx : 0
        searchToolY := drawer.utilityBtn ? drawer.utilityBtn.cy : 0
        drawerNeedRescan := false
        if (drawer.isSearchOpen) {
            Tip("🔽 [F2] 열려 있는 검색 도구 서랍 최소화 중...", 0)
            if (drawer.minBtn)
                SafeClick(drawer.minBtn.cx, drawer.minBtn.cy, 65, 250)
            else if (searchToolX != 0 || searchToolY != 0)
                SafeClick(searchToolX, searchToolY, 65, 250)
            drawerNeedRescan := true
        }

        ; ---------------------------------------------------------
        ; [2단계] 구독여부 연필 클릭 -> 인라인 편집창 UIA 감지 -> 'Y' 옵션(50007) 직접 선택
        ;  - 'Y' 옵션은 필드 아래로 펼쳐지므로 탐색 하한을 창 하단(rect[4])까지 확장
        ;  - 'Y' 옵션을 끝내 못 찾으면 상대 이동({Down}{Enter})으로 엉뚱한 값을 고르지 않도록 F2 중단
        ; ---------------------------------------------------------
        Tip("✏️ [F2] 구독여부 'Y' 선택", 0)
        inline := { isReady: false, subCombo: 0, yOption: 0, contractEdit: uiaPencil.contractEdit }

        if (!uiaPencil.alreadyEditing) {
            SafeClick(pencilX, pencilY, 65, 200) ; 1) 연필 클릭 후 UIA로 인라인 편집 모드(구독여부 콤보 / 구독계약번호 50004) 진입 감지
            WaitUntil(() => ((inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])).subCombo || inline.contractEdit), 1200)
        } else {
            inline := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])
        }
        if (!inline.contractEdit && uiaPencil.contractEdit)
            inline.contractEdit := uiaPencil.contractEdit

        ; 구독여부 콤보 위치 (1순위: UIA 구독여부 콤보단추 / 2순위: 구독계약번호(1095,615) 좌측 콤보박스 중심(832,615) / 3순위: 연필 위치)
        if (inline.subCombo) {
            comboX := inline.subCombo.cx
            comboY := inline.subCombo.cy
        } else if (inline.contractEdit) {
            comboX := inline.contractEdit.x - 263
            comboY := inline.contractEdit.cy
        } else {
            comboX := pencilX
            comboY := pencilY
        }
        ; 'Y' 옵션은 구독여부 콤보 바로 아래에 펼쳐진 것만 인정 (가로 200px 이내 - 다른 Y/N 드롭다운의 'Y' 오선택 방지)
        IsSubYOption(o) => (o && Abs(o.cx - comboX) <= 200)

        ; 드롭다운이 이미 열려 있으면('Y' 옵션이 보이면) 콤보 클릭 생략 (재클릭 시 드롭다운이 닫혀 버림)
        yOpt := IsSubYOption(inline.yOption) ? inline.yOption : 0
        if (!yOpt) {
            SafeClick(comboX, comboY, 65, 160)

            ; 드롭다운 내부 'Y' 옵션(ControlType: 50007, slds-listbox__option, 중심: 832, 689)이 나타날 때까지 조건 대기 (최대 800ms)
            ScanSubYOption() {
                s := UIAHelper.ScanInlineSubFields(chromeHwnd, sfY1, rect[4])
                if (s.contractEdit)
                    inline.contractEdit := s.contractEdit
                if (s.subCombo)
                    inline.subCombo := s.subCombo
                return IsSubYOption(s.yOption) ? s.yOption : 0
            }
            yOpt := WaitUntil(ScanSubYOption, 800)
        }
        if (yOpt) {
            SafeClick(yOpt.cx, yOpt.cy, 65, 200)
        } else if (inline.subCombo && inline.subCombo.value == "Y") {
            ; 'Y' 옵션은 못 찾았지만 콤보 현재 값이 이미 'Y' -> 그대로 진행 (수동으로 Y 선택 후 F2 재실행한 경우 등)
        } else {
            Tip("⚠️ 구독여부 'Y' 옵션을 찾지 못해 F2를 중단합니다.`n(구독여부를 직접 'Y'로 선택한 뒤 F2를 다시 눌러주세요)", 3500)
            return
        }

        ; ---------------------------------------------------------
        ; [3단계] 구독계약번호 입력칸(ControlType: 50004, slds-input, 중심: 1212, 615) UIA 직접 클릭 -> 계약번호 입력
        ; ---------------------------------------------------------
        Tip("📋 [F2] 계약번호 [" CurrentContractNo "] 입력", 0)
        if (inline.contractEdit) {
            if !SafeClick(inline.contractEdit.cx, inline.contractEdit.cy, 65, 120)   ; 클릭 거부 시 ^a + 계약번호 입력도 보내지 않음
                return
        } else {
            Send("{Tab}")
            Sleep(150)
        }

        Send("^a")
        Sleep(80)
        SendText(CurrentContractNo)
        Sleep(250) ; [여유 대기] 계약번호 입력 완료 대기 (250ms)

        ; ---------------------------------------------------------
        ; [4단계] 하단 유틸리티 바 '검색 도구' 순수 UIA 제어
        ;  - 0단계에서 서랍을 최소화했다면 상태 재확인, 닫혀 있었다면 0단계 스캔 결과 그대로 사용
        ;  - 서랍을 연 뒤 '제품검색' 탭이 나타날 때까지 최대 1.5초 폴링 (고정 대기 X)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 검색 도구 감지 중...", 0)
        if (drawerNeedRescan) {
            drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
            if (drawer.utilityBtn) {
                searchToolX := drawer.utilityBtn.cx
                searchToolY := drawer.utilityBtn.cy
            }
        }

        if (!drawer.isSearchOpen) {
            if (searchToolX == 0 && searchToolY == 0) {
                Tip("⚠️ 하단 '검색 도구' 단추를 찾지 못했습니다.", 3000)
                return
            }

            SafeClick(searchToolX, searchToolY, 65, 300) ; 검색 도구 서랍 열기
            WaitUntil(() => (drawer := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).prodTab, 1500, 100)   ; '제품검색' 탭이 보이는 즉시 진행
        }

        ; ---------------------------------------------------------
        ; [5단계] '제품검색' 탭(SRH_Prod__item) 클릭 (UIA 좌표 필수 - 미발견 시 추정 좌표로 클릭/입력하지 않고 중단)
        ; ---------------------------------------------------------
        Tip("📂 [F2] 제품검색 탭 선택", 0)
        if (!drawer.prodTab) {
            Tip("⚠️ 검색 도구의 '제품검색' 탭을 찾지 못해 F2를 중단합니다.", 3000)
            return
        }
        prodTabX := drawer.prodTab.cx
        prodTabY := drawer.prodTab.cy

        clickTick := A_TickCount
        SafeClick(prodTabX, prodTabY, 65, 120)

        ; 탭이 실제로 '제품검색'으로 전환된 뒤의 패널('Search' 입력창 / 저장 / 최소화 단추) 좌표 사용
        ; (전환 전 증상검색 패널을 제품검색 패널로 착각해 이전 고객 목록을 고르는 사고 방지)
        if !(drawerNow := WaitDrawerTabSwitch(chromeHwnd, "prodTab", clickTick)) {
            Tip("⚠️ 검색 도구가 '제품검색' 탭으로 전환된 것을 확인하지 못해 F2를 중단합니다.", 3000)
            return
        }
        drawer := drawerNow

        ; ---------------------------------------------------------
        ; [6단계] 'Search' (제품명(중) 검색) 입력창 클릭 -> 기존 내용 삭제 후 제품군 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (추정 좌표 클릭 후 ^a{Backspace}로 다른 칸(계약번호 등)을 지우는 사고 방지)
        ;  - 입력창에 이미 같은 검색어가 있고 결과 목록이 있으면 재검색 생략 (같은 제품 연속 상담 시 갱신 대기 불필요)
        ; ---------------------------------------------------------
        if (!drawer.searchInput) {
            Tip("⚠️ 제품검색 'Search' 입력창을 찾지 못해 F2를 중단합니다.", 3000)
            return
        }
        inputX := drawer.searchInput.cx
        inputY := drawer.searchInput.cy
        drawerLeftX  := drawer.searchInput.x
        treeMinY     := drawer.searchInput.y + 25

        prodInfo := GetProductInfo(CurrentProductGroup)

        midBefore := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY)
        midSigBefore := UIAHelper.TreeSignature(midBefore)
        ; 재검색 생략 조건: 입력창 검색어가 같고, 화면 목록이 '직전 F2에서 같은 검색어로 성공했던 목록'과 완전히 동일할 때만
        ; (검색이 실패/지연되어 입력창 글자만 바뀌고 목록은 이전 고객 것인 상태에서 재사용하는 사고 방지)
        if (drawer.searchInput.value == prodInfo.mid && LastProdSearch.term == prodInfo.mid
            && LastProdSearch.sig == midSigBefore && midBefore.Length >= prodInfo.midIndex) {
            Tip("✍️ [F2] 제품 검색: " prodInfo.mid " (기존 검색 결과 사용)", 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo) " (기존 검색 결과 사용)")
            midPrevSig := ""
        } else {
            Tip("✍️ [F2] 제품 검색: " prodInfo.mid, 0, "✍️ [F2] 제품 검색: " ProductLogLabel(prodInfo))
            ; 검색 전 제품(중) 목록 서명 기록 -> 검색 결과가 실제로 갱신된 뒤에만 행 선택 (이전 고객 검색 결과 오선택 방지)
            midPrevSig := midSigBefore

            if !SafeClick(inputX, inputY, 65, 120) ; 입력창 포커스 대기
                return

            Send("^a{Backspace}")
            Sleep(60)
            SendText(prodInfo.mid) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
            Sleep(60)
            Send("{Enter}")        ; 검색 실행
            Sleep(200)             ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지
        }

        ; ---------------------------------------------------------
        ; [7단계] 2번 영역: '제품명(중)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("📦 [F2] 제품(중) 선택", 0)
        midItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 2, prodInfo.midIndex, drawerLeftX, treeMinY, 2500, midPrevSig, prodInfo.mid)
        if (!midItem) {
            Tip("⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2를 중단합니다. (검색어: " prodInfo.mid ")", 3500, "⚠️ 제품(중) 목록에서 " prodInfo.midIndex "번째 항목을 찾지 못해 F2 중단 (검색어: " ProductLogLabel(prodInfo) ")")
            return
        }
        LastProdSearch := { term: prodInfo.mid, sig: midItem.listSig }   ; 이번 검색어로 확정된 목록 기록 (다음 F2 재사용 판정)

        ; 이미 '선택됨' 상태인 중분류면 재클릭 생략 + 소분류 목록 갱신 확인 생략 (소분류 목록이 이미 해당 중분류 기준)
        ; 그 외에는 클릭 전 제품(소) 목록 서명 기록 -> 클릭한 중분류의 소분류 목록으로 갱신된 뒤에만 선택
        ;  - 같은 중분류를 다시 눌러 소분류가 똑같이 다시 그려진 경우: 클릭 후 그 중분류가 '선택됨'으로 확인되면 현재 목록 인정
        ;  (실측: 검색 도구 목록(slds-tree)은 선택 항목을 UIA 선택 상태 / aria-selected=true 로 정확히 노출)
        Log("UIA  제품(중) '" midItem.name "' 선택상태=" midItem.selected)
        subBefore := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY)
        if (midItem.selected == 1) {
            subPrevSig := ""
        } else {
            subPrevSig := UIAHelper.TreeSignature(subBefore)
            SafeClick(midItem.cx, midItem.cy, 65, 200)
        }

        ; ---------------------------------------------------------
        ; [7단계] 3번 영역: '제품명(소)' 콘솔 트리(50024) UIA 직접 탐색 및 선택 (목록 갱신 확인 후)
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 제품(소) 선택", 0)
        subItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, prodInfo.subIndex, drawerLeftX, treeMinY, 2000, subPrevSig)
        if (!subItem && subPrevSig != "") {
            ; 소분류 목록이 그대로 -> 방금 클릭한 중분류가 '선택됨'으로 확인될 때만 현재 목록 인정 (클릭 미반영 시 이전 목록 오선택 방지)
            midNow := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 2, drawerLeftX, treeMinY)
            if (midNow.Length >= prodInfo.midIndex && midNow[prodInfo.midIndex].name == midItem.name && midNow[prodInfo.midIndex].selected == 1) {
                subNow := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY)
                if (subNow.Length >= prodInfo.subIndex)
                    subItem := subNow[prodInfo.subIndex]
            }
        }
        if (!subItem) {
            Tip("⚠️ 제품(소) 목록에서 " prodInfo.subIndex "번째 항목을 찾지 못해 F2를 중단합니다.", 3500)
            return
        }
        SafeClick(subItem.cx, subItem.cy, 65, 220)

        ; [제품 선택 완료] 2부(증상 선택)로 넘기기 위한 컨텍스트 보관 (UIA 서랍 요소 좌표 포함)
        Step3Context := {
            chromeHwnd:  chromeHwnd,
            origX:       origX,
            origY:       origY,
            searchToolX: searchToolX,
            searchToolY: searchToolY,
            prodTabX:    prodTabX,
            prodTabY:    prodTabY,
            drawerLeftX: drawerLeftX,
            treeMinY:    treeMinY,
            sympTabX:    drawer.sympTab     ? drawer.sympTab.cx     : (prodTabX + 83),
            sympTabY:    drawer.sympTab     ? drawer.sympTab.cy     : prodTabY,
            searchBoxX:  drawer.searchInput ? drawer.searchInput.cx : inputX,
            searchBoxY:  drawer.searchInput ? drawer.searchInput.cy : inputY,
            saveBtnX:    drawer.saveBtn     ? drawer.saveBtn.cx     : (inputX + 720),
            saveBtnY:    drawer.saveBtn     ? drawer.saveBtn.cy     : inputY,
            minBtnX:     drawer.minBtn      ? drawer.minBtn.cx      : 0,
            minBtnY:     drawer.minBtn      ? drawer.minBtn.cy      : 0,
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
        EndMacro()
        if (!PopupManager.IsActive("symptom")) {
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
    global Step3Context, Step3ClipBak, CurrentContractNo, IsMacroRunning, LastSympSearch

    if (!Step3Context.HasOwnProp("chromeHwnd") || !Step3Context.chromeHwnd) {
        Tip("⚠️ 실행 컨텍스트가 만료되었습니다. F2를 다시 눌러주세요.", 2000)
        return
    }

    BeginMacro("F2 상담입력 2부")

    chromeHwnd := Step3Context.chromeHwnd
    origX      := Step3Context.origX
    origY      := Step3Context.origY
    prodTabX   := Step3Context.prodTabX
    prodTabY   := Step3Context.prodTabY
    prodInfo   := Step3Context.prodInfo

    ; 1) 크롬 창 다시 활성화 (실패 시 컨텍스트/클립보드 정리 후 종료)
    if !ActivateWin(chromeHwnd) {
        EndMacro()
        RestoreStep3Clipboard()
        Step3Context := {}
        Tip("⚠️ 크롬 창 재활성화에 실패했습니다. F2를 다시 눌러주세요.", 2000)
        return
    }
    Sleep(120) ; [보수적 안전 딜레이] 크롬 창 포커스 안정화 (120ms)

    try {
        rect := GetWinRect(chromeHwnd)

        ; ---------------------------------------------------------
        ; [8단계] AI 추천 단추 순수 UIA 탐색 (미발견 시 즉시 스킵)
        ;         상담 창 좌상단 기준 X +340~+960 / Y +140~+610 범위만 탐색 (다른 패널의 'AI 추천' 단추 오클릭 방지)
        ; ---------------------------------------------------------
        if (uiaAi := UIAHelper.FindElement(chromeHwnd, "AI 추천", 50000, false, rect[2] + 140, rect[2] + 610, rect[1] + 340, rect[1] + 960)) {
            Tip("💡 [F2] AI 추천 적용 중...", 0)
            SafeClick(uiaAi.cx, uiaAi.cy, 65, 500) ; [여유 대기] AI 추천 클릭 및 로딩 대기 (500ms)
        }

        ; ---------------------------------------------------------
        ; [8-1단계] 검색 도구 서랍 좌표 재확인
        ;  - 증상 선택 대기(시간제한 없음) 중 스크롤/창 이동, AI 추천 후 레이아웃 변경 대비 -> 새 좌표 우선, 미발견 항목만 1부 좌표 사용
        ;  - 그 사이 서랍이 닫혔으면 다시 열고, 끝내 못 찾으면 엉뚱한 곳 클릭 없이 중단
        ; ---------------------------------------------------------
        drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
        if (!drawerNow.isSearchOpen && drawerNow.utilityBtn) {
            SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 300)
            WaitUntil(() => (drawerNow := UIAHelper.ScanSearchToolDrawer(chromeHwnd)).sympTab, 1500, 100)   ; '증상검색' 탭이 보이는 즉시 진행
        }
        if (!drawerNow.sympTab) {
            Tip("⚠️ 검색 도구 서랍을 찾지 못해 F2 2부(증상 입력)를 중단합니다.", 3000)
            return
        }
        if (drawerNow.prodTab) {
            prodTabX := drawerNow.prodTab.cx
            prodTabY := drawerNow.prodTab.cy
        }

        ; ---------------------------------------------------------
        ; [9단계] '증상검색' 탭(SRH_Symp__item) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("🔍 [F2] 증상검색 탭 선택", 0)
        clickTick := A_TickCount
        SafeClick(drawerNow.sympTab.cx, drawerNow.sympTab.cy, 65, 120)

        ; 탭이 실제로 '증상검색'으로 전환된 뒤의 패널 좌표 사용 (전환 전 제품검색 패널을 착각해 이전 고객 증상을 고르는 사고 방지)
        if !(drawerTab := WaitDrawerTabSwitch(chromeHwnd, "sympTab", clickTick)) {
            Tip("⚠️ 검색 도구가 '증상검색' 탭으로 전환된 것을 확인하지 못해 저장 전에 중단합니다.", 3000)
            return
        }
        drawerNow := drawerTab

        ; ---------------------------------------------------------
        ; [10단계] 접수증상(소) 'Search' 입력창 클릭 -> 내용 삭제 -> 선택 키워드 입력 & Enter
        ;  - 입력창은 UIA 좌표 필수 (1부 좌표로 클릭 후 ^a{Backspace}를 보내 상담 화면의 다른 칸을 지우는 사고 방지)
        ;  - 입력창에 이미 같은 키워드가 있고 결과 목록이 있으면 재검색 생략
        ; ---------------------------------------------------------
        if (!drawerNow.searchInput) {
            Tip("⚠️ 증상검색 'Search' 입력창을 찾지 못해 F2 2부(증상 입력)를 중단합니다.", 3000)
            return
        }
        symptomInputX := prodTabX + 40
        symptomInputY := prodTabY + 50
        drawerLeftX   := drawerNow.searchInput.x
        treeMinY      := drawerNow.searchInput.y + 25

        sympBefore := UIAHelper.ScanDrawerTreeColumn(chromeHwnd, 3, drawerLeftX, treeMinY)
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

            if !SafeClick(drawerNow.searchInput.cx, drawerNow.searchInput.cy, 65, 120) ; 입력창 포커스 대기
                return

            Send("^a{Backspace}")
            Sleep(60)
            SendText(symptomInfo.keyword) ; 클립보드 락 없는 초고속 유니코드 다이렉트 주입
            Sleep(60)
            Send("{Enter}")                ; 검색 실행 (단 1회의 쿼리만 발생)
            Sleep(200)                     ; 검색 쿼리 반영 최소 대기 후 UIA로 콘솔 트리(50024) 갱신 감지
        }

        ; ---------------------------------------------------------
        ; [11단계] 소분류 1번 선택 (3번 영역 '콘솔 트리(50024)' 1번째 행 UIA 직접 선택 - 목록 갱신 확인 후)
        ;          미발견 시 저장(12단계) 전에 중단 -> 엉뚱한 증상으로 저장되는 사고 방지
        ; ---------------------------------------------------------
        Tip("🎯 [F2] 소분류 선택", 0)
        sympItem := UIAHelper.WaitDrawerTreeItem(chromeHwnd, 3, 1, drawerLeftX, treeMinY, 2500, sympPrevSig, symptomInfo.keyword)
        if (!sympItem) {
            Tip("⚠️ 증상 소분류 목록을 찾지 못해 저장 전에 중단합니다. (검색어: " symptomInfo.keyword ")", 3500)
            return
        }
        LastSympSearch := { term: symptomInfo.keyword, sig: sympItem.listSig }   ; 이번 키워드로 확정된 목록 기록
        SafeClick(sympItem.cx, sympItem.cy, 65, 250)

        ; ---------------------------------------------------------
        ; [12단계] 상담 내용 [저장] 버튼(slds-button_brand) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("💾 [F2] 상담 내용 저장 중...", 0)
        saveX := drawerNow.saveBtn ? drawerNow.saveBtn.cx : Step3Context.saveBtnX
        saveY := drawerNow.saveBtn ? drawerNow.saveBtn.cy : Step3Context.saveBtnY
        SafeClick(saveX, saveY, 65, 550)

        ; ---------------------------------------------------------
        ; [13단계] 검색 도구 팝업창 [최소화] 버튼(minButton) 클릭 (UIA 직접 좌표)
        ; ---------------------------------------------------------
        Tip("🔽 [F2] 검색 도구 최소화...", 0)
        if (drawerNow.minBtn)
            SafeClick(drawerNow.minBtn.cx, drawerNow.minBtn.cy, 65, 200)
        else if (Step3Context.minBtnX)
            SafeClick(Step3Context.minBtnX, Step3Context.minBtnY, 65, 200)
        else if (drawerNow.utilityBtn)
            SafeClick(drawerNow.utilityBtn.cx, drawerNow.utilityBtn.cy, 65, 200)
        else if (Step3Context.searchToolX)
            SafeClick(Step3Context.searchToolX, Step3Context.searchToolY, 65, 200)
        else
            SafeClick(symptomInputX + 675, symptomInputY - 100, 65, 200)
        Sleep(250) ; [안착 딜레이]

        Tip("🎉 [F2 완료] " prodInfo.mid " / " symptomInfo.name " 저장 완료!`n⏳ 상담 결과 추천 모달 대기 중...", 2500, "🎉 [F2 완료] " ProductLogLabel(prodInfo) " / " symptomInfo.name " 저장 완료")
        StartRecommendWatcher()
    }
    finally {
        ; ---------------------------------------------------------
        ; [안전 복귀] 원래 마우스 위치로 0ms 복귀 & 이전 클립보드 원본 완전 복구
        ; ---------------------------------------------------------
        EndMacro()
        MouseMove(origX, origY, 0)
        RestoreStep3Clipboard()
        Step3Context := {}
    }
}

; ==========================================================
; [상담 결과 추천 모달 감시 및 처리 엔진 (순수 UIA)]
;  - 1단계: F2(Alt+1) 완료 후 백그라운드에서 UIA로 '상담 결과 추천' 모달('처리내용' slds-textarea) 자동 감지
;  - 2단계: 모달 감지 시 키보드 F1 ~ F4 선택 팝업 표시 (크롬 포커스 비간섭)
;  - 3단계: [F1 ~ F3] 선택 시 해당 행 체크박스(divTableTRColForGeneralD-No) 클릭 / [F4] 선택안함
;  - 4단계: '유/무상' 라디오 그룹 내 '무상' 라디오 버튼 클릭
;  - 5단계: '처리내용' 텍스트 영역 클릭하여 포커스 진입
;  - 6단계: 이력셋 선택 메뉴(F4) 자동 실행
; ==========================================================
StartRecommendWatcher() {
    global RecommendWatchStartTick
    RecommendWatchStartTick := A_TickCount
    SetTimer(WatchRecommendModal, 350)
}

StopRecommendWatcher() {
    SetTimer(WatchRecommendModal, 0)
}

WatchRecommendModal() {
    global TargetChromeHwnd, IsMacroRunning, RecommendWatchStartTick

    ; 최대 120초 감시 후 자동 종료 (전체 트리 스캔 무한 반복으로 인한 크롬 부하 방지 / 이후에는 F2로 수동 호출)
    if ((A_TickCount - RecommendWatchStartTick) > 120000) {
        StopRecommendWatcher()
        return
    }

    if (IsMacroRunning || PopupManager.IsActive("recommend"))
        return

    chromeHwnd := WinExist("ahk_id " TargetChromeHwnd) ? TargetChromeHwnd : WinActive("ahk_exe chrome.exe")
    if (!chromeHwnd || !WinExist("ahk_id " chromeHwnd))
        return

    modal := UIAHelper.ScanRecommendModal(chromeHwnd)
    if (modal.isOpen) {
        StopRecommendWatcher()
        ShowRecommendMenu()
    }
}

ShowRecommendMenu() {
    global TargetChromeHwnd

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

    chromeHwnd := GetTargetChromeHwnd()
    if (!chromeHwnd) {
        Tip("⚠️ 세일즈포스 창을 찾을 수 없습니다.", 2000)
        return
    }

    if (!ActivateWin(chromeHwnd, 2)) {
        Tip("⚠️ 세일즈포스 창 활성화에 실패했습니다.", 2000)
        return
    }

    ; [순수 UIA 스캔] 체크박스 열(divTableTRColForGeneralD-No), '유/무상' 라디오 그룹, '처리내용' slds-textarea
    modal := UIAHelper.ScanRecommendModal(chromeHwnd)
    if (!modal.bodyEdit && !modal.radioGroup) {
        Tip("⚠️ 상담 결과 추천 모달 요소를 찾을 수 없습니다.", 2000)
        return
    }

    ; 1) 추천 상담유형 체크박스 (UIA 행 셀 중심: 681, 409)
    cbX := 0, cbY := 0
    if (choice >= 1 && choice <= 3) {
        if (modal.rowCells.Length >= choice) {
            cbX := modal.rowCells[choice].cx
            cbY := modal.rowCells[choice].cy
        } else if (modal.rowCells.Length >= 1) {
            cbX := modal.rowCells[1].cx
            cbY := modal.rowCells[1].cy + (choice - 1) * 41
        }
    }

    ; 2) '무상' 라디오 선택 (모달 '유/무상' 그룹 안의 요소만 사용)
    ;    1순위: 실제 크기로 보이는 '무상' 라디오 단추 / 2순위: '무상' 라벨 텍스트 (SLDS는 실제 라디오 input을 1x1로 숨기므로 라벨 클릭이 확실)
    ;    3순위: '유/무상' 라디오그룹 X+145, cy=686
    if (modal.freeRadio && modal.freeRadio.w >= 8 && modal.freeRadio.h >= 8) {
        muX := modal.freeRadio.cx
        muY := modal.freeRadio.cy
    } else if (modal.freeLabel) {
        muX := modal.freeLabel.cx
        muY := modal.freeLabel.cy
    } else if (modal.radioGroup) {
        muX := modal.radioGroup.x + 145
        muY := modal.radioGroup.cy
    } else {
        muX := 0, muY := 0
    }

    ; 3) '처리내용' 텍스트 영역 (UIA '처리내용' slds-textarea X+80=788, cy=644)
    bodyX := modal.bodyEdit ? (modal.bodyEdit.x + 80) : 0
    bodyY := modal.bodyEdit ? modal.bodyEdit.cy       : 0

    freeNotConfirmed := false
    BeginMacro("상담결과 추천 선택")
    try {
        if (cbX != 0 && cbY != 0) {
            Tip("📌 [상담결과] " choice "번 상담유형 선택 중...", 0)
            SafeClick(cbX, cbY, 85, 120)
        }

        if (muX != 0 && muY != 0) {
            Tip("📌 [상담결과] '무상' 선택 중...", 0)
            SafeClick(muX, muY, 85, 120)
            ; 선택 결과 재확인 (라디오의 선택 상태를 읽을 수 있을 때만 판정: 0 = 미선택)
            if (modal.freeRadio) {
                check := UIAHelper.ScanRecommendModal(chromeHwnd)
                if (check.freeRadio && check.freeRadio.selected == 0)
                    freeNotConfirmed := true
            }
        }

        if (bodyX != 0 && bodyY != 0) {
            Tip("✍️ [상담결과] '처리내용' 포커스 ➔ 이력셋(F4) 실행...", 0)
            SafeClick(bodyX, bodyY, 85, 150)
        }

        ToolTip()
    } finally {
        EndMacro()
    }

    ; 4) 처리내용에 이력셋 팝업 메뉴 즉시 실행
    ShowHistoryMenu()
    if (freeNotConfirmed)
        Tip("⚠️ '무상' 선택이 확인되지 않았습니다. 상담 결과 추천 창에서 직접 확인해주세요.", 3500)
}

; ==========================================================
; [검색 도구 탭 전환 대기] tabKey: "prodTab"(제품검색) / "sympTab"(증상검색)
;  - 탭 선택 상태를 읽을 수 있으면 그 탭이 '선택됨(1)'이 될 때까지 대기
;  - 선택 상태를 읽을 수 없으면(-1) 클릭 후 최소 350ms(기존 고정 대기)가 지난 뒤의 새 스캔을 사용
;  - 반환: 전환이 확인된 서랍 스캔 결과 / 선택 상태를 읽을 수 있는데 끝내 선택되지 않으면 0 (호출부에서 중단)
; ==========================================================
WaitDrawerTabSwitch(chromeHwnd, tabKey, clickTick, timeoutMs := 1500) {
    last := 0
    IsSwitched() {
        last := UIAHelper.ScanSearchToolDrawer(chromeHwnd)
        tab := last.%tabKey%
        if (!tab || !last.searchInput)
            return 0
        if (tab.selected == 1)
            return last
        if (tab.selected == -1 && (A_TickCount - clickTick) >= 350)
            return last
        return 0
    }
    if (r := WaitUntil(IsSwitched, timeoutMs, 100)) {
        Log("UIA  검색 도구 탭 전환 확인: " tabKey " (선택상태 " r.%tabKey%.selected ", " (A_TickCount - clickTick) "ms)")
        return r
    }
    ; 시간 초과: 선택 상태를 판정할 수 없는 탭이었다면 마지막 스캔 사용(기존 동작), 선택 안 됨이 확실하면 실패
    if (last && last.%tabKey% && last.%tabKey%.selected == -1 && last.searchInput)
        return last
    Log("UIA  검색 도구 탭 전환 실패: " tabKey " (선택상태 " ((last && last.%tabKey%) ? last.%tabKey%.selected : "탭 없음") ")")
    return 0
}

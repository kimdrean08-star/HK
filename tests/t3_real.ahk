#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line " " e.What "`n", "*", "UTF-8"), ExitApp(1)))
; [3단계 실제 UIA 시험 - 읽기만] 바탕화면 루트와 그 바로 아래 최상위 창 요소만 읽음 (크롬 화면 안을 훑지 않음 / 창·키·클릭·포커스·스크롤 없음)
;  - core t9 방식: 패턴 없는 요소(바탕화면 루트)의 상태 = -1 / 상태 캐시 vs 실시간 같음
;  - T5: 감싸개(UIAEl) 만든 수 = 놓은 수, 요소 참조 수가 시작과 같음 (FlowScan 함수 4개 - 중간 return·쥐어 둔 항목·결과에 담긴 ref 포함)
;    (요소 이름·종류·영역은 포인터별 가짜 값으로 바꿔 끼움 - 실제 이름은 읽지도 출력하지도 않음)
;  - DumpEls 개인정보 규칙 (라벨만 그대로 / '고객님' 뺌 / 숫자 이름은 길이만 / 직전 실패면 생략)
#Include 생성\t3_blocks.ahk

global IsMacroRunning := true, WaitScale := 1.0, LogLines := []
Log(msg, rawTail := "") {
    global LogLines
    LogLines.Push(msg rawTail)
}
global PassN := 0, FailN := 0
Out(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, cond, info := "") {
    global PassN, FailN
    if (cond)
        PassN++
    else
        FailN++, Out("FAIL " name (info != "" ? " | " info : ""))
}
RefOf(p) => (ObjAddRef(p), ObjRelease(p))       ; 지금 참조 수 (늘렸다 줄여 읽음)

; ---------- 1) 준비 + 패턴 없는 요소 ----------
Check("Init", UIAHelper.Init())
; 7.1.0 (2026-10-26 사용자 '추천'): 호출 시간 한도는 쓰지 않음 (예전 CUIAutomation 객체 그대로 - 크롬 응답을 끝까지 기다림)
t71Log := false
for t71Line in LogLines
    t71Log := t71Log || (InStr(t71Line, "UIA  호출 시간 한도 쓰지 않음") > 0)
Check("7.1.0 호출 시간 한도 쓰지 않음 로그", t71Log)
t71Q := 0
try t71Q := ComObjQuery(UIAHelper.uia, "{34723AFF-0C9D-49D0-9896-7AB52DF8CD8A}")
Check("7.1.0 예전 객체 (IUIAutomation2 없음 = 시간 한도 안 걸림)", !t71Q)
t71Q := 0
root := UIAHelper.ElementFromHandle(DllCall("GetDesktopWindow", "Ptr"))
Check("바탕화면 루트 감싸개", root is UIAEl)
rootBase := RefOf(root.Ptr)
hp := true
Check("패턴 없는 요소 선택 = -1", UIAHelper.GetIsSelected(root) == -1)
Check("패턴 없는 요소 체크 = -1", UIAHelper.GetToggleState(root) == -1)
Check("패턴 없는 요소 펼침 = -1", UIAHelper.GetExpandState(root) == -1)
Check("패턴 없는 요소 종합 = -1", UIAHelper.GetSelectedState(root) == -1)
Check("패턴 없는 요소 값 없음", UIAHelper.GetValue(root, &hp) == "" && !hp)
Check("루트 종류 읽힘", root.CT > 0)

; ---------- 2) 상태 캐시 vs 실시간 (최상위 창 목록 - children, "state" 캐시, 스위치를 잠깐 켬) ----------
cond := UIAHelper.CondCT(50032, 50033)
Check("조건 ComValue", IsObject(cond))
p := 0
ComCall(8, root, "Int", 2, "Ptr", cond, "Ptr", UIAHelper.CacheReq("state"), "Ptr*", &p)   ; FindAllBuildCache(TreeScope_Children=2)
arrS := p ? ComValue(13, p) : 0
nS := UIAHelper.ArrLen(arrS)
UIAHelper.stateCacheOK := true
diff := 0, cnt := 0, cacheUsed := 0
for el in UIAScan(0, arrS, nS, true) {
    if (cnt >= 30)
        break
    cnt++
    lv := UIAEl.Borrow(el.Ptr)                   ; 같은 요소, 실시간으로 읽는 감싸개 (sc 거짓)
    if (UIAHelper.CachedProp(el, 30036, &hv))
        cacheUsed++
    a := [UIAHelper.GetIsSelected(el), UIAHelper.GetToggleState(el), UIAHelper.GetExpandState(el), UIAHelper.GetSelectedState(el), UIAHelper.GetEnabled(el), UIAHelper.GetAria(el)]
    b := [UIAHelper.GetIsSelected(lv), UIAHelper.GetToggleState(lv), UIAHelper.GetExpandState(lv), UIAHelper.GetSelectedState(lv), UIAHelper.GetEnabled(lv), UIAHelper.GetAria(lv)]
    for i, v in a
        if (v != b[i])
            diff++
}
UIAHelper.stateCacheOK := false
Check("상태 캐시 vs 실시간 다름 0 (최상위 창 " cnt "개, 캐시 읽힘 " cacheUsed ")", cnt > 0 && diff == 0 && cacheUsed == cnt, "다름 " diff)
Out("정보: 최상위 창 " nS "개 중 " cnt "개 비교, 캐시 '패턴 있음' 읽힘 " cacheUsed "개")

; ---------- 3) 감싸개 세기 ----------
global NewN := 0, DelN := 0
CntNew(this, p, sc := false, win := 0) {   ; (0.13.0: 읽은 창 win - UIAScan이 열거할 때 넘김)
    global NewN
    NewN++
    this.Ptr := p, this.sc := sc, this.win := win
}
CntDel(this) {
    global DelN
    DelN++
    if (this.Ptr)
        ObjRelease(this.Ptr)
}
global OrigNew := UIAEl.Prototype.GetOwnPropDesc("__New"), OrigDel := UIAEl.Prototype.GetOwnPropDesc("__Delete")
UIAEl.Prototype.DefineProp("__New", { Call: CntNew })
UIAEl.Prototype.DefineProp("__Delete", { Call: CntDel })
p := 0
ComCall(8, root, "Int", 2, "Ptr", cond, "Ptr", UIAHelper.CacheReq("base"), "Ptr*", &p)
arrB := ComValue(13, p)
nB := UIAHelper.ArrLen(arrB)
Check("최상위 창 4개 이상 (시험 재료)", nB >= 4, nB)
ptrs := [], baseRef := []
Loop Min(nB, 4) {
    q := 0
    ComCall(4, arrB, "Int", A_Index - 1, "Ptr*", &q)
    ptrs.Push(q), ObjRelease(q)                 ; 목록이 쥐고 있어 살아 있음 (포인터 값만 씀)
    baseRef.Push(RefOf(q))
}
RefsBack() {
    global ptrs, baseRef
    for i, q in ptrs
        if (RefOf(q) != baseRef[i])
            return false
    return true
}
; 포인터별 가짜 이름·종류·영역 (실제 이름은 읽지 않음)
global FP := Map(), Orig := Map()
Mock(name, fn) {
    global Orig
    if !Orig.Has(name)
        Orig[name] := UIAHelper.GetOwnPropDesc(name)
    UIAHelper.DefineProp(name, { Call: fn })
}
Restore() {
    global Orig
    for name, desc in Orig
        UIAHelper.DefineProp(name, desc)
    Orig := Map()
}
PtrOf(el) => IsObject(el) ? el.Ptr : el
Mock("GetName", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].name : "")
Mock("GetControlType", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].ct : 0)
Mock("GetIsOffscreen", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].off : true)
Mock("GetClassName", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].cls : "")
FakeRect(cls, el) {
    f := FP.Has(PtrOf(el)) ? FP[PtrOf(el)] : { x: 0, y: 0, w: 0, h: 0 }
    return { x: f.x, y: f.y, w: f.w, h: f.h, cx: f.x + f.w // 2, cy: f.y + f.h // 2, ref: (el is UIAEl) ? el : UIAEl.Borrow(PtrOf(el)) }
}
Mock("GetRect", FakeRect)
Mock("Scan", (cls, hwnd, cond, tag := "", kind := "base", fill := 0) => UIAScan(0, arrB, nB))   ; (fill: 0.12.0 Scan 다섯째 인자)
Mock("CondNameNotEmpty", (cls) => 1)
SetFP(defs) {
    global FP, ptrs
    FP := Map()
    for i, d in defs {
        if (i > ptrs.Length)
            break
        d.DefineProp("cls", { Value: d.HasOwnProp("cls") ? d.cls : "" })
        for k in ["x", "y", "w", "h"]
            if !d.HasOwnProp(k)
                d.%k% := (k == "w" || k == "h") ? 10 : 0
        if !d.HasOwnProp("off")
            d.off := false
        FP[ptrs[i]] := d
    }
}
; 다른 최상위 창(가짜 값 없음)은 이름 ""·종류 0·화면 밖으로 읽혀 판정에 걸리지 않음

; (A) 소프트폰 - 중간 return 2 (체크 칸을 쥔 채 '통화중'에서 끝남)
SetFP([{ name: "업무예약", ct: 50002 }, { name: "통화중", ct: 50020 }, { name: "콜대기", ct: 50000 }])
NewN := 0, DelN := 0
r := FlowScan.SoftphoneReserveAndCallWait(1)
rr := r.r, r := 0
Check("T5-A 소프트폰 통화중 r2 + 감싸개 만든 수 = 놓은 수", rr == 2 && NewN > 0 && NewN == DelN && RefsBack(), rr " / " NewN " = " DelN)
; (B) 소프트폰 - 켜짐 + 콜대기 누름 (누르기는 가짜)
SetFP([{ name: "업무예약", ct: 50002 }, { name: "기타", ct: 50000 }, { name: "콜대기", ct: 50000 }])
Mock("GetToggleState", (cls, el, live := false) => 1)
Mock("ClickElement", (cls, el, x, y, &why := "") => "Invoke")
NewN := 0, DelN := 0
r := FlowScan.SoftphoneReserveAndCallWait(1)
rr := r.r, r := 0
Check("T5-B 소프트폰 r1 + 감싸개 수 같음", rr == 1 && NewN == DelN && RefsBack(), rr " / " NewN " = " DelN)
; (C) CSMS - 결과에 담긴 ref (쥔 동안 살아 있고, 결과를 비우면 놓임)
SetFP([{ name: "입력하세요.", ct: 50004, x: 1291, y: 215, w: 110, h: 18 }, { name: "조회", ct: 50000, x: 1794, y: 208, w: 56, h: 32 }
     , { name: "고객 통합 관리", ct: 50019, x: 0, y: 1000, w: 127, h: 32 }, { name: "", ct: 50003, x: 1150, y: 210, w: 99, h: 28, cls: "MuiAutocomplete-input" }])
Mock("GetSelectedState", (cls, el) => 1)
Mock("GetValue", (cls, el, &hasPat := false) => "계약자연락처")
NewN := 0, DelN := 0
res := FlowScan.ScanCsmsPhoneSearch(1)
held := NewN - DelN
ok := res.input && res.button && res.tab && res.combo && res.comboVal == "계약자연락처"
res := 0
Check("T5-C CSMS 결과 ref 쥠 -> 비우면 놓임", ok && held >= 4 && NewN == DelN && RefsBack(), "쥔 감싸개 " held " / " NewN " = " DelN)
; (D) 발송업무 끌어오기 - 쥐어 둔 항목
SetFP([{ name: "발송업무", ct: 50033, x: 100, y: 300, w: 777, h: 433 }, { name: "제목", ct: 50004, x: 120, y: 320, w: 600, h: 30, off: true }
     , { name: "내용", ct: 50004, x: 120, y: 400, w: 600, h: 200 }])
Mock("ScrollIntoView", (cls, el, &err := "") => true)
NewN := 0, DelN := 0
s := FlowScan.ScanSendMessageTab(1, 200, 0)   ; 최적화 F3-3: 끌어오기 후보(화면 밖 칸 포함)를 이 결과에 쥠 -> ScrollSendIntoView는 다시 읽지 않음
w := FlowScan.ScrollSendIntoView(1, s, 200, 0)
held := NewN - DelN
s := 0
Check("T5-D 발송업무 끌어오기 '제목 칸' + 결과를 비우면 놓임 + 감싸개 수 같음", w == "제목 칸" && held >= 3 && NewN == DelN && RefsBack(), w " / 쥔 " held " / " NewN " = " DelN)
NewN := 0, DelN := 0
w := FlowScan.ScrollSendIntoView(1, 0, 200, 0)   ; 받은 읽기 없음 -> 직접 읽는 길 (지금과 같음)
Check("T5-D2 직접 읽는 길 '제목 칸' + 감싸개 수 같음", w == "제목 칸" && NewN == DelN && RefsBack(), w " / " NewN " = " DelN)
Restore()

; ---------- 4) 엔진 함수 해제 (실제 요소 - 부모·패턴·스크롤 영역 찾기, 읽기만) ----------
e1 := UIAEl.Borrow(ptrs[1])
NewN := 0, DelN := 0
sp := UIAHelper.SameSizeInvokeParent(e1)
pc := UIAHelper.ParentChain(e1, 3)
pl := UIAHelper.PatternList(e1)
na := UIAHelper.ScrollAncestorsTop(e1)      ; 부모(바탕화면 루트)가 창 핸들 요소라 바로 멈춤 -> 스크롤 요청 없음
pa := UIAHelper.Parent(e1)
pa := 0, sp := 0
Check("T5-E 부모·패턴·스크롤 영역 찾기 감싸개 수 같음", na == 0 && NewN == DelN && pc != "" && pl != "", NewN " = " DelN " / 스크롤 " na)
e1 := 0
Check("T5-E 요소 참조 수 시작과 같음", RefsBack())

; ---------- 5) DumpEls 개인정보 규칙 ----------
UIAHelper.SetLabels(["저장"], ["상담 결과 추천"])
SetFP([{ name: "저장", ct: 50000, x: 10, y: 10, w: 50, h: 20 }, { name: "홍길동 고객님", ct: 50000 }, { name: "01012345678", ct: 50004 }
     , { name: "상담 결과 추천 (3건)", ct: 50032 }])
Mock("GetName", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].name : "부모이름")
Mock("GetControlType", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].ct : 50032)
Mock("GetIsOffscreen", (cls, el) => FP.Has(PtrOf(el)) ? FP[PtrOf(el)].off : false)
Mock("GetRect", FakeRect)
tg := []
for i, q in ptrs
    tg.Push({ ref: UIAEl.Borrow(q) })
lines := UIAHelper.DumpEls({ hwnd: 0, targets: tg })
all := ""
for lx in lines
    all .= lx "`n"
Check("D-1 대상 4개 / 고객님 뺌 1개", InStr(all, "호출부가 넘긴 대상 4개") && InStr(all, "고객 정보 우려로 뺌 1개"))
Check("D-2 라벨 '저장' 그대로", InStr(all, "이름 '저장'"))
Check("D-3 숫자 이름은 길이만", InStr(all, "(이름 11자)") && !InStr(all, "01012345678") && !InStr(all, "홍길동"))
Check("D-4 앞부분 라벨", InStr(all, "'상담 결과 추천…'(13자)"))
Check("D-5 부모 이름은 라벨이 아니면 길이만", InStr(all, "부모 ") && !InStr(all, "부모이름"))
Check("D-10 요소 줄에 역할·클래스 이름 (사용자 요청 2026-10-24 - 클래스는 base 캐시 값)", InStr(all, " | 역할 ") && InStr(all, " | 클래스 ") && !InStr(all, "클래스 …생략") && !InStr(all, "클래스 ?"))
tg := 0
UIAHelper.lastLen := -1, UIAHelper.lastHwnd := 77
lines := UIAHelper.DumpEls({ hwnd: 77, cts: [50000] })
Check("D-6 같은 창 직전 읽기 실패 -> 생략", lines.Length == 1 && InStr(lines[1], "생략"))
lines := UIAHelper.DumpEls({ hwnd: 78, cts: [50020] })
Check("D-7 글자(50020)뿐 -> 읽지 않음", lines.Length == 1 && InStr(lines[1], "50020"))
Mock("Focused", (cls) => UIAEl.Borrow(ptrs[1]))
lines := UIAHelper.DumpEls({ hwnd: 0, cts: 0, focus: true })
Check("D-8 focus -> 커서 줄 맨 앞 + 넘겨받은 것 없음", lines.Length == 2 && InStr(lines[1], "커서 ") && InStr(lines[1], "'저장'") && InStr(lines[2], "넘겨받은 것 없음"))
lines := UIAHelper.DumpEls(0)
Check("D-9 els 0 -> 오류 없이 한 줄", lines.Length == 1)
Restore()
lines := 0

; ---------- 6) 사용자 요청 (2026-10-24): ARIA 역할(30101)·클래스 이름(30012) - dump 캐시에 역할, 캐시 먼저, 한도 밖이면 실시간으로 읽지 않음 ----------
;  (실제 최상위 창 요소 - 값은 출력하지 않음)
hasRole := false
for pid in UIAHelper.CacheProps("dump")
    hasRole := hasRole || (pid == 30101)
Check("R-1 dump 캐시 요청에 ARIA 역할(30101)", hasRole)
p := 0
ComCall(8, root, "Int", 2, "Ptr", cond, "Ptr", UIAHelper.CacheReq("dump"), "Ptr*", &p)
arrD := p ? ComValue(13, p) : 0
okRole := 0, okCls := 0, nD := 0
for e in UIAScan(0, arrD, UIAHelper.ArrLen(arrD)) {
    if (nD >= 10)
        break
    nD++
    okRole += UIAHelper.CachedProp(e, 30101, &rv) ? 1 : 0
    okCls += UIAHelper.CachedProp(e, 30012, &cv) ? 1 : 0
}
e := 0, arrD := 0
Check("R-2 dump 캐시 요소는 역할·클래스 이름을 캐시로 받음 (" nD "개)", nD > 0 && okRole == nD && okCls == nD, "역할 " okRole " / 클래스 " okCls " / " nD)
e2 := UIAEl.Borrow(ptrs[1])                      ; base 캐시 요소 (클래스 이름은 캐시에 있고 역할은 없음)
UIAHelper.dumpUntil := 0
c1 := UIAHelper.DumpText(e2, 30012, 60), r1 := UIAHelper.DumpText(e2, 30101, 30)
Check("R-3 한도 밖: 클래스 이름은 캐시 값 / 역할은 실시간으로 읽지 않음(…생략)", c1 != "…생략" && c1 != "?" && r1 == "…생략", "역할 " r1)
UIAHelper.dumpUntil := A_TickCount + 2000
r2 := UIAHelper.DumpText(e2, 30101, 30)
pc := UIAHelper.ParentChain(e2, 2)
UIAHelper.dumpUntil := 0
Check("R-4 한도 안: 역할을 실시간 1회로 읽음", r2 != "…생략" && r2 != "?", r2)
Check("R-5 부모 줄 (dump 캐시로 받음 - 역할은 캐시 값만)", pc != "-" && pc != "" && !InStr(pc, "생략"))
e2 := 0

; ---------- 0.0.2 찾아 둔 요소 사라짐 판정 (TreeElGone - 실제 UIA 호출 1번, 바탕화면 루트만 읽음) ----------
Check("0.0.2 TreeElGone 살아 있는 요소 = 사라지지 않음 (바탕화면 루트)", !TreeElGone({ ref: root }))
Check("0.0.2 TreeElGone 요소 없는 대상(ref 없음·0) = 판정 안 함 (SafeClick이 '요소 없음'으로 멈춤)", !TreeElGone({ x: 1 }) && !TreeElGone(0))
Check("0.0.2 TreeElGone 종류 읽기 실패 = 사라짐 (요소가 아닌 ref)", TreeElGone({ ref: {} }))

; ---------- 0.12.0 이름 일부 일치 조건 (실제 UIA - 이 시험 프로세스의 숨은 창(A_ScriptHwnd)만 읽음, 크롬 아님) ----------
;  - 사용자 2026-11-10 "모니터링 범위를 좁힐 수 있는 부분은 에리어를 좁혀서 리소스를 줄이자" (메인 조사 w-1 B·w-3 A·c-1-2·c-6-1) - 엔진 CondNameHas·CondAnd·CondOr·SubstrOK
NhLog(sub) {
    global LogLines
    for s in LogLines
        if InStr(s, sub)
            return 1
    return 0
}
UIAHelper.NameHasOK := -1
Check("NH-1 자가 확인 됨 (이 PC Windows 11 - 숨은 창 이름의 가운데: 일부 일치 맞음·정확히 같음 안 맞음·없는 낱말 안 맞음)", UIAHelper.SubstrOK() == 1)
Check("NH-1b 자가 확인 로그 한 줄 '씀'", NhLog("UIA  이름 일부 일치 조건 씀 (처음 한 번 HK 숨은 창으로 자가 확인)"))
nhMe := UIAHelper.ElementFromHandle(A_ScriptHwnd)
nhHas := UIAHelper.CondNameHas("AutoHotkey")
Check("NH-2 CondNameHas: 'AutoHotkey'가 든 이름 맞음 / 없는 낱말 안 맞음 / 낱말 둘(OR) 가운데 하나면 맞음"
    , UIAHelper.HasMatch(nhMe, 1, nhHas) && !UIAHelper.HasMatch(nhMe, 1, UIAHelper.CondNameHas("없는낱말§")) && UIAHelper.HasMatch(nhMe, 1, UIAHelper.CondNameHas("없는낱말§", "AutoHotkey")))
Check("NH-3 같은 낱말 = 쥐어 둔 같은 조건 (다시 만들지 않음)", nhHas == UIAHelper.CondNameHas("AutoHotkey"))
nhCt := UIAHelper.GetControlType(nhMe)
nhOther := (nhCt == 50000) ? 50004 : 50000
Check("NH-4 CondAnd: 제 종류 AND 이름 맞음 / 다른 종류 AND 이름 안 맞음 · CondOr(다른 종류, 제 종류 AND 이름) 맞음"
    , UIAHelper.HasMatch(nhMe, 1, UIAHelper.CondAnd(UIAHelper.CondCT(nhCt), nhHas)) && !UIAHelper.HasMatch(nhMe, 1, UIAHelper.CondAnd(UIAHelper.CondCT(nhOther), nhHas))
    && UIAHelper.HasMatch(nhMe, 1, UIAHelper.CondOr(UIAHelper.CondCT(nhOther), UIAHelper.CondAnd(UIAHelper.CondCT(nhCt), nhHas))), nhCt)
Check("NH-5 0을 넘기면 0 (호출부가 지금 조건)", UIAHelper.CondAnd(0, nhHas) == 0 && UIAHelper.CondOr(nhHas, 0) == 0)
Check("NH-8 점검 nr-1 CountOf: 이 숨은 창 아래 이름 있는 요소 수(0 이상 - 캐시 없는 FindAll) · 요소 없음 -1", UIAHelper.CountOf(nhMe, UIAHelper.CondNameNotEmpty()) >= 0 && UIAHelper.CountOf(0, nhHas) == -1)
UIAHelper.NameHasOK := 0
Check("NH-6 자가 확인이 안 된 PC -> CondNameHas 0 · FlowScan 좁힌 조건 함수는 지금 조건 (CondCsmsResult = CondCT(50029, 50026))"
    , UIAHelper.CondNameHas("새낱말") == 0 && FlowScan.CondCsmsResult() == UIAHelper.CondCT(50029, 50026) && FlowScan.CondCsmsSearch() == UIAHelper.CondCT(50004, 50000, 50019, 50003)
    && FlowScan.ScanIncomingPhone(1) == 0)
UIAHelper.NameHasOK := 1
Check("NH-7 자가 확인 됨 -> 좁힌 조건 함수는 새 조건 (지금 조건과 다른 쥔 조건)", FlowScan.CondCsmsResult() != UIAHelper.CondCT(50029, 50026) && IsObject(FlowScan.CondCsmsSearch()) && FlowScan.CondCsmsSearch() != UIAHelper.CondCT(50004, 50000, 50019, 50003))
nhMe := 0, nhHas := 0

; ---------- 끝: 참조 수 ----------
UIAEl.Prototype.DefineProp("__New", OrigNew), UIAEl.Prototype.DefineProp("__Delete", OrigDel)   ; 시험 고리 떼고 원래 메서드로
; 0.13.0 읽은 창 (SafeClick 앞 창 바로잡기 - ClickTargetWin이 누를 요소의 크롬 창을 정함): 스캔 결과를 열거한 요소마다 UIAScan의 win이 그대로 / 스캔이 아닌 목록·감싸개는 0
winN := 0, winOk := 0
for e in UIAScan(0, arrB, nB, false, 4242)
    winN++, winOk += (e.win == 4242) ? 1 : 0
for e in UIAScan(0, arrB, nB)
    winOk += (e.win == 0) ? 1 : 0
win2N := 0, win2Ok := 0   ; (0.13.0 점검 C1: 두 변수 열거 'for i, e' - __Enum의 다른 갈래도 win을 넘김)
for i, e in UIAScan(0, arrB, nB, false, 4242)
    win2N++, win2Ok += (e.win == 4242 && i == win2N) ? 1 : 0
winOk += (win2N == nB && win2Ok == nB) ? 0 : 1000   ; (두 변수 열거가 틀리면 아래 확인이 실패)
e := 0
Check("WIN-1 0.13.0 스캔 결과 요소마다 읽은 창(win) 4242 (한 변수·두 변수 열거 모두) · win 없이 만든 목록·감싸개는 0 (실제 감싸개 - 바탕화면 아래 최상위 창 요소)", winN == nB && winOk == 2 * nB && UIAEl(0).win == 0 && UIAScan().win == 0, winN "/" winOk "/" nB "/" win2N "/" win2Ok)
arrS := 0
Check("바탕화면 루트 참조 수 시작과 같음", RefOf(root.Ptr) == rootBase, RefOf(root.Ptr) " / " rootBase)
Out("t3_real: 통과 " PassN " / 실패 " FailN)
ExitApp(FailN ? 1 : 0)

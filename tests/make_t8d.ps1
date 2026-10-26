# [점검 모드 시험 블록] 실행 파일 [파트 9] class Diag + 쓰는 실제 함수(MaskDigits·FmtMs·SoftReservePlan·TargetPoint·IsBrowserExe·NoteBodyIds·이름 규칙)를 떼어 t8d_blocks.ahk로
#  - FlowScan. -> FakeScan. (가짜 화면별 스캔 - t8_diag.ahk)
#  - Diag 안의 앞 창·메모장 본문 읽기(WinActive("A")·WinGetProcessName·ControlGetText) -> 가짜 (시험이 정한 값)
#  - UIAHelper: 실제 이름 규칙(NameShown·LabelOf·SetLabels·ClipText) + 가짜 화면 읽기 메서드 (전역 S 시나리오로 답함 / G로 셈)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'
$out = Join-Path $PSScriptRoot 't8d_blocks.ahk'
$names = 'class:Diag', 'MaskDigits', 'FmtMs', 'SoftReservePlan', 'TargetPoint', 'IsBrowserExe', 'NoteBodyIds', 'F3ResultKept',
         'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown', 'UIAHelper.ClipText', 'UIAHelper.TreeFilled'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
$t = $t.Replace('WinActive("A")', 'FakeActive()')
$t = [regex]::Replace($t, '(?<![\w.])WinGetProcessName\(', 'FakeProcName(')
$t = [regex]::Replace($t, '(?<![\w.])ControlGetText\(', 'FakeControlGetText(')
$fake = @'
class UIAHelper {
    ; ---- 가짜 화면 읽기 (t8_diag.ahk 전역 S 시나리오 / G 세기) ----
    static stateCacheOK := false, uia := 0
    static Init() => true
    ; 조건은 글자 키 (스캔 비용 비교 E0-6~10이 조건마다 다른 결과를 받게 - S.r7['루트|조건'], 없으면 S.r7['루트'])
    static CondCT(cts*) {
        k := "ct"
        for t in cts
            k .= "," t
        return k
    }
    static CondNameNotEmpty() => "name"
    static CacheReq(kind := "base") => 1
    static Scan(hwnd, cond, tag := "", kind := "base") => FakeScanOf(hwnd, tag, kind)
    static V(el, i) => el.HasOwnProp("src") ? el.src.ls[i] : el.HasOwnProp("cs") ? el.cs[i] : -1
    static GetIsSelected(el, live := false) => this.V(el, 1)
    static GetToggleState(el, live := false) => el.HasOwnProp("tog") ? el.tog : this.V(el, 2)
    static GetExpandState(el) => this.V(el, 3)
    static GetAria(el) => el.HasOwnProp("src") ? el.src.ls[4] : el.HasOwnProp("cs") ? el.cs[4] : ""
    static GetEnabled(el) => this.V(el, 5)
    static GetSelectedState(el) => el.HasOwnProp("sel") ? el.sel : this.V(el, 6)
    static GetValue(el, &hasPat := false) => (hasPat := S.valuePat, "")
    static InnerCheckState(rc) => rc.HasOwnProp("inner") ? rc.inner : -1
    static Focused() => S.focusEl
    static GetRect(el) => S.focusRect
    static LiveProp(el, pid, &v) {
        v := (pid == 30101) ? S.focusRole : ""
        return true
    }
    static CachedProp(el, pid, &v) {
        v := ""
        return (IsObject(el) && el.HasOwnProp("got")) ? el.got : false
    }
    static ClickElement(el, x, y, &why := "", dry := false) {
        G.clickCalls++
        if (!dry)
            G.realClicks++
        p := (IsObject(el) && el.HasOwnProp("tag") && S.plan.Has(el.tag)) ? S.plan[el.tag] : ["Invoke", ""]
        why := p[2]
        return p[1]
    }
    static ScrollIntoView(el, &err := "") => (G.forbidden++, false)
    static ScrollToTopFor(h, c, fn, sc := 0) => (G.forbidden++, "")
    static Geo(hwnd) => { left: 0, top: 0, right: 1920, bottom: 1040 }
    static WakeChromeAccessibility(hwnd, force := false) => (S.soft && hwnd == S.soft) ? S.softRender : S.render
    static TopOf(hwnd) => S.top
    static ElementFromHandle(h) => { root: (h == S.softRender) ? "s" : "r" }
    static TopDocOf(t) => S.docOk ? { root: "d" } : 0
    static FindAllElements(root, cond, kind := "base") => S.r7.Has(root.root "|" cond) ? S.r7[root.root "|" cond] : S.r7.Has(root.root) ? S.r7[root.root] : []
    static ArrLen(arr) => IsObject(arr) ? arr.Length : 0
    static HasMatch(el, scope, cond) {                  ; FindFirst 흉내 (단추 확인 - G.firsts로 셈)
        G.firsts++
        for e in this.FindAllElements(el, cond)
            if (e.CT == 50000)
                return true
        return false
    }
'@
$t = $t.Replace("class UIAHelper {", ($fake -replace "`r`n", "`n"))
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 넣음 -> $out"

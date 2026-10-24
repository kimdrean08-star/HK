# [점검 A1·B1 시험 블록] 라이브러리의 멈춤 도우미 + 요소 정보 덤프(DumpEls·ElLine·PatternList·ParentChain)를 떼고
#  화면 읽기(상태 읽기·패턴 속성·부모·커서·스캔)는 가짜 메서드로 바꿔 넣음 (느린 크롬을 Sleep으로 흉내 - 창·키·클릭 없음)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'
$out = Join-Path $PSScriptRoot 't1d_blocks.ahk'
$names = 'Tip', 'HideTip', 'BeginMacro', 'SetStep', 'LogRunEnd', 'EndMacro', 'FmtMs', 'Log', 'RunLogOnly', 'RunLogAdd', 'MaskDigits', 'OptGet',
         'ErrorFileName', 'WinInfoText', 'WriteErrorFile', 'StopRecord', 'StopMacro',
         'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.lastLen', 'UIAHelper.lastHwnd', 'UIAHelper.dumpUntil', 'UIAHelper.slowSeq',
         'UIAHelper.DumpLive', 'UIAHelper.DumpTook', 'UIAHelper.CachedCT', 'UIAHelper.DumpEls', 'UIAHelper.ElLine', 'UIAHelper.PatternList', 'UIAHelper.ParentChain',
         'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown', 'UIAHelper.CtName', 'UIAHelper.AriaKeys', 'UIAHelper.DumpText', 'UIAHelper.ClipText'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$fake = @'
class UIAHelper {
    ; ---- 가짜 화면 읽기 (t1_dump.ahk 전역 LiveMs·SlowFirstMs·HookOnce로 느림·끼어듦 흉내) ----
    static Live(kind) {
        global LiveMs, SlowFirstMs, HookOnce, LiveCalls
        LiveCalls += 1
        if (SlowFirstMs) {
            ms := SlowFirstMs, SlowFirstMs := 0
            Sleep(ms)
        } else if (LiveMs)
            Sleep(LiveMs)
        if IsObject(HookOnce) {
            h := HookOnce, HookOnce := 0
            h.Call()
        }
    }
    static GetEnabled(el) => (this.Live("en"), 1)
    static GetIsSelected(el, live := false) => (this.Live("sel"), 0)
    static GetToggleState(el, live := false) => (this.Live("tog"), -1)
    static GetExpandState(el) => (this.Live("exp"), -1)
    static GetAria(el) => (this.Live("aria"), "selected=false")
    static CachedProp(el, pid, &v) => (v := "", false)
    static LiveProp(el, pid, &v) {        ; 30012 클래스 이름·30101 ARIA 역할은 t1_dump 전역 FakeCls·FakeRole (SlowPid면 1.2초 - 그 읽기만 느림)
        global FakeCls, FakeRole, SlowPid
        this.Live("prop")
        if (pid == SlowPid)
            Sleep(1200)
        v := (pid == 30012) ? FakeCls : (pid == 30101) ? FakeRole : (pid == 30031)
        return true
    }
    static Walker() => 0
    static CacheReq(kind := "base") => 0
    static Focused() {
        global FocusEl
        this.Live("focus")
        return FocusEl
    }
    static CondCT(cts*) => 0
    static Scan(hwnd, cond := 0, tag := "", kind := "base") => { n: -1 }
'@
$t = $t.Replace("class UIAHelper {", ($fake -replace "`r`n", "`n"))
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 넣음 -> $out"

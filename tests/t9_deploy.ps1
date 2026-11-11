# [9단계 시험] IMPL\배포본_만들기.ps1을 시험 폴더(-Root)로만 돌림 - 저장소 배포\ 폴더는 건드리지 않음
#  0.8.0 (사용자 2026-11-09 '하나로 합치기'): 원본 salesforce_auto_v7.ahk 하나(라이브러리 구역 포함) -> 배포\HK.ahk + 배포\실사용\HK.ahk (HK_lib.ahk 없음)
#    (0.7.0까지의 두 파일 경우 - 판 다름·#Include 2줄·HK_lib.ahk 백업·라이브러리 잠김·-Line -Lib 대조 - 는 git v0.7.0의 이 파일)
#  ① v7 만들기 (배포본 하나·#Include 없음·라이브러리 구역 들어감) ② 다시 만들기 -> 백업 2개 ③ 원본에 #Include -> 멈춤 (실사용판 넣기 줄도)
#  ④ 전역 겹침(라이브러리 구역 전역을 구역 밖에서 다시) -> 멈춤 / ④-2 한 파일 안 전역 두 번 / 라이브러리 구역 끝 줄 없음 -> 멈춤
#  ⑤ -Line·-Line -Lite 글자 대조 / -Lib는 -From과 함께만(0.7.0 이하 옛 라이브러리) / -From 옛 실행 파일 #Include 줄
#    (0.8.0 정리 - 사용자 'v6 지움'·'배포\HK.ahk로': ⑥ -V6 만들기·-V6 -Line 대조를 뺌, 전체판 배포본 이름은 배포\HK.ahk - 백업 HK_v판_시각)
#  + 백업 실패(백업 폴더 자리에 같은 이름 파일) -> 바꾸지 않음·검사 폴더 지움
#  + 점검 고침(2026-10-24): ⑦ X3 이름 어긋남 경고를 창 없이 표준 출력으로 ⑧ X4 바꾸기 실패(배포 파일 잠김) -> 되돌림
#  + 실사용판(2026-11-02 사용자 요청): ⑨ 기본 실행이 배포\실사용\HK.ahk도 만듦(기계 검사·문법 검사 통과, 로그 쓰기 없음, 라이브러리 구역은 전체판과 같음)
#    ⑩ 표시를 더해도 전체판 결과는 같고 실사용판만 바뀜 ⑪ 표시 잘못(구역 안 닫힘·모르는 표시·라이브러리 구역 안 표시) -> 멈춤 ⑫ 기계 검사 실패 -> 멈춤
#    ⑬ 실사용판만 문법 경고(대신 줄이 없는 이름을 씀) -> 멈춤·원본 줄 안내 / ⑧ 실사용\HK.ahk 잠김 -> 앞 파일 되돌림
#  + 실사용판 점검 고침(2026-11-02): ⑬-0 전체판에 실사용판 글 없음 ⑭ 표시를 지운 원본(-NoLite)으로 만든 전체판 = r1 전체판(바이트)
#    ⑫ 기계 검사 경우(뺀 이름 '.kept'·'.Snap(' / 머리 줄·이어 쓰기 줄 구조 / IniWrite·IniDelete 대상·FileSetAttrib / 라이브러리 구역 안내 글 / 구역 밖 진단 이름)
#    ⑫-2 대신·넣기 global 겹침 ⑫-3 라이브러리 구역 안 진단 이름은 통과(0.8.0) ⑮ -Line -Lite ⑯ 처음 만든 배포\실사용 + 바꾸기 실패 -> 빈 폴더 지움
$ImplDir = Split-Path $PSScriptRoot -Parent
$script = Join-Path $ImplDir '배포본_만들기.ps1'
$enc = [Text.UTF8Encoding]::new($false)
# 판 번호는 원본에서 읽음 (0.8.0: ScriptVersion 하나)
$srcExe = [IO.File]::ReadAllText((Join-Path $ImplDir 'salesforce_auto_v7.ahk'), $enc)
$sv = [regex]::Match($srcExe, '(?m)^global ScriptVersion\s*:=\s*"([^"]+)"').Groups[1].Value
$base = Join-Path $PSScriptRoot '생성\t9'   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ 아래 (git 밖) - 시작할 때 비움
if (Test-Path $base) { Remove-Item $base -Recurse -Force }
$script:pass = 0; $script:fail = 0
function Check([string]$name, [bool]$ok, [string]$info = '') { if ($ok) { $script:pass++ } else { $script:fail++; "FAIL $name $info" } }
function NewRoot([string]$name) {
    $r = Join-Path $base $name
    New-Item -ItemType Directory -Force -Path $r | Out-Null
    Copy-Item (Join-Path $ImplDir 'salesforce_auto_v7.ahk') $r
    return $r
}
function ChkCount() { return @(Get-ChildItem $env:TEMP -Directory -Filter 'hk_v7_check_*' -ErrorAction SilentlyContinue).Count }
function Run([string[]]$argv) {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File $script @argv 2>&1 | ForEach-Object { "$_" }
    return [pscustomobject]@{ code = $LASTEXITCODE; out = ($o -join "`n") }
}
# 0.8.0: 라이브러리 구역 안(구역 머리 단락 뒤, '[라이브러리 전역]' 머리 줄 앞)에 줄을 넣음 - 예전 '라이브러리 파일에 덧붙임' 경우
function AddInLib([string]$path, [string]$lines) {
    $t = [IO.File]::ReadAllText($path, $enc)
    $anchor = "`n; ---------- [라이브러리 전역]"
    if (([regex]::Matches($t, [regex]::Escape($anchor))).Count -ne 1) { throw "라이브러리 전역 머리 줄을 찾지 못함: $path" }
    [IO.File]::WriteAllText($path, $t.Replace($anchor, "`n" + $lines + $anchor), $enc)
}
# 라이브러리 구역 배포본 글자 (구역 첫 코드 줄 'global IsMacroRunning' ~ 구역 뒤 첫 줄 'UIAHelper.stateCacheOK := false' 앞) - ⑨ 두 판 비교
function LibChunk([string]$t) {
    $a = $t.IndexOf("`nglobal IsMacroRunning"); $b = $t.IndexOf("`nUIAHelper.stateCacheOK := false")
    if ($a -lt 0 -or $b -le $a) { return $null }
    return $t.Substring($a, $b - $a)
}

# ① v7 만들기
$r1 = NewRoot 'r1'
$a = Run @('-Root', $r1)
$dep = Join-Path $r1 '배포'
Check '① v7 만들기 exit 0' ($a.code -eq 0) $a.out
Check '① 배포본 하나 생김 (HK_lib.ahk 없음)' ((Test-Path (Join-Path $dep 'HK.ahk')) -and -not (Test-Path (Join-Path $dep 'HK_lib.ahk')))
$hk = [IO.File]::ReadAllText((Join-Path $dep 'HK.ahk'), $enc)
Check '① #Include 0줄 / hk_lib_v7·HKLib 글자 없음' (-not ($hk -match '(?m)^#Include') -and -not $hk.Contains('hk_lib_v7') -and -not $hk.Contains('HKLib'))
Check '① 라이브러리 구역이 배포본에 들어감 (KStr·SafeClick·UIAHelper 정의 + 구역 글자)' ($hk.Contains("`nKStr(hex) {") -and $hk.Contains("`nSafeClick(") -and $hk.Contains("`nclass UIAHelper") -and $null -ne (LibChunk $hk))
Check '① 판·겹침·문법 줄' ($a.out.Contains("판: ScriptVersion $sv") -and $a.out.Contains('겹침 검사: 통과') -and $a.out.Contains('문법 검사: 통과 (HK.ahk)'))
Check '① 업무 PC 안내: HK.ahk 하나·시작 툴팁 판' ($a.out.Contains("✅ HK v$sv 준비") -and $a.out.Contains('HK_lib.ahk는 읽지 않음'))
Check '① 처음엔 백업 없음' (-not (Test-Path (Join-Path $dep '백업')))
$a.out
# ⑨ 실사용판 (2026-11-02): 같은 실행에서 배포\실사용\HK.ahk / 로그·오류 파일 쓰기 없음 / 라이브러리 구역은 전체판과 같음 / 시작 툴팁 '실사용 준비'
$lite = Join-Path $dep '실사용'
Check '⑨ 실사용판 HK.ahk 생김 (HK_lib.ahk 없음)' ((Test-Path (Join-Path $lite 'HK.ahk')) -and -not (Test-Path (Join-Path $lite 'HK_lib.ahk')))
$lk1 = [IO.File]::ReadAllText((Join-Path $lite 'HK.ahk'), $enc)
Check '⑨ 기계 검사·실사용판 문법 검사 줄' ($a.out.Contains('실사용판 기계 검사: 통과') -and $a.out.Contains('문법 검사: 통과 (실사용판 HK.ahk)'))
Check '⑨ #Include 0줄 / #Warn 없음' (-not ($lk1 -match '(?m)^#Include') -and -not $lk1.Contains('hk_lib_v7') -and -not $lk1.Contains('#Warn'))
Check '⑨ 파일 쓰기·logs·오류 파일 없음' (-not ($lk1 -match '(?<![\w.])(FileOpen|FileAppend|FileDelete|DirCreate)\(') -and -not $lk1.Contains('\logs') -and -not $lk1.Contains('WriteErrorFile') -and -not $lk1.Contains('(로그 확인)'))
Check '⑨ Log 몸통 빔' ($lk1.Contains("`nLog(msg, rawTail := `"`") {`n}`n"))
Check '⑨ 시작 툴팁 실사용 준비 / 판 줄 같음' ($lk1.Contains('" 실사용 준비" autoNote hudOffNote, 3000, , false)') -and ($lk1 -match ('(?m)^global ScriptVersion\s*:=\s*"' + [regex]::Escape($sv) + '"')))
$chF = LibChunk $hk; $chL = LibChunk $lk1
Check '⑨ 실사용판 라이브러리 구역 = 전체판 (기계 검사 줄 + 배포본 글자 직접 비교)' (($a.out -match '라이브러리 구역 같음 \d+줄') -and $null -ne $chF -and $chF -ceq $chL) ("{0} / {1}" -f $(if ($chF) { $chF.Length } else { -1 }), $(if ($chL) { $chL.Length } else { -1 }))
Check '⑨ 실사용판 실행 파일이 더 짧음' ($lk1.Length -lt $hk.Length) ("{0} / {1}" -f $lk1.Length, $hk.Length)
# 0.13.0 (2026-11-11 정리 판): 0.12.0 무게 측정 [파트 0-3]·좁힌 읽기 견주기를 뺌 -> 두 판 모두 Perf 이름·'PERF' 줄·메모리 재기·OnExit·견주기 이름이 없음
#  (좁힌 읽기 자체·이름 일부 일치 자가 확인은 두 판 모두 남음 - 검사가 헛돌지 않게)
$perfRx = '(?<![\w])(class Perf\b|Perf[A-Z]\w*\(|Perf\.p)'
Check '⑨-2 0.13.0 무게 측정 뺌: 두 판 모두 Perf 이름·PERF 줄·메모리 재기·OnExit 없음' (-not ($lk1 -cmatch $perfRx) -and -not ($hk -cmatch $perfRx) -and -not $lk1.Contains('"PERF ') -and -not $hk.Contains('"PERF ') -and -not $hk.Contains('K32GetProcessMemoryInfo') -and -not $hk.Contains('OnExit(') -and -not $lk1.Contains('OnExit(') -and -not $hk.Contains('perfT :='))
Check '⑨-3 0.13.0 견주기 뺌: 두 판 모두 SoftNarrowCompare·PhoneNarrowCompare·되돌리기 없음 / 좁힌 읽기·자가 확인은 남음' (-not $hk.Contains('NarrowCompare') -and -not $lk1.Contains('NarrowCompare') -and -not $hk.Contains('NarrowOff') -and -not $lk1.Contains('NarrowOff') -and $hk.Contains('UIAHelper.CondNameHas("업무예약", "대기", "통화중", "후처리", "발신중")') -and $lk1.Contains('UIAHelper.CondNameHas("업무예약", "대기", "통화중", "후처리", "발신중")') -and $lk1.Contains('static SubstrOK()'))
# 0.13.0 앞 창 바로잡기 (라이브러리 SafeClick - 사용자 선택 2026-11-11 '2'): 두 판 모두 ClickRefocus가 있고 작업마다 횟수를 0으로 (BeginMacro - 실사용판 대신 줄 아래)
# 0.13.0 소프트폰 상태 감시 늘 + 통화 끝 알림음 (사용자 2026-11-11 - 두 판 모두): 시작 코드가 감시를 켬 · 알림 함수·옵션 키·동작 탭 소리 목록
Check '⑨-5 0.13.0 상태 감시 늘·통화 끝 알림음: 두 판 모두 감시 타이머를 켜는 줄 2곳(시작 코드·콜대기 시작) + 끄는 줄 없음 (점검 T1 - 0.12.0 배포본은 1곳·끄는 줄 있음) · SoftEndAlarmStep·SoftEndPlay · [옵션] 통화끝알림음·통화끝소리 · 동작 탭 [들어 보기]' (([regex]::Matches($hk, '(?m)^\s*SetTimer\(WatchSoftphoneCall, 500\)')).Count -ge 2 -and ([regex]::Matches($lk1, '(?m)^\s*SetTimer\(WatchSoftphoneCall, 500\)')).Count -ge 2 -and -not $hk.Contains('SetTimer(WatchSoftphoneCall, 0)') -and -not $lk1.Contains('SetTimer(WatchSoftphoneCall, 0)') -and $lk1.Contains("`nSoftEndAlarmStep(cell) {") -and $lk1.Contains("`nSoftEndPlay(name) {") -and $lk1.Contains('key: "통화끝알림음"') -and $lk1.Contains('key: "통화끝소리"') -and $lk1.Contains('"▶ 들어 보기"') -and $hk.Contains('"▶ 들어 보기"'))
Check '⑨-4 0.13.0 앞 창 바로잡기: 두 판 모두 ClickRefocus·ClickTargetWin·BeginMacro 횟수 0' ($hk.Contains("`nClickRefocus(target, head) {") -and $lk1.Contains("`nClickRefocus(target, head) {") -and $lk1.Contains("`nClickTargetWin(target) {") -and ($hk -cmatch '(?m)^\s*ClickRefocusN\s+:= 0\b') -and ($lk1 -cmatch '(?m)^\s*ClickRefocusN\s+:= 0\b') -and ($lk1 -cmatch '(?m)^\s*global ClickRefocusN\s*$'))   # (배포본은 들여쓰기·주석을 뺌)
# ② 다시 만들기 -> 백업 2개 (판·시각 이름 / 실사용판은 '실사용_' 접두)
Start-Sleep -Seconds 1
$a2 = Run @('-Root', $r1)
$bk = @(Get-ChildItem (Join-Path $dep '백업') -File | ForEach-Object { $_.Name })
Check '② 다시 만들기 exit 0' ($a2.code -eq 0) $a2.out
Check "② 백업 2개 (HK_v$($sv)_시각 / 실사용_HK_v$($sv)_시각)" ($bk.Count -eq 2 -and ($bk -match ('^HK_v' + [regex]::Escape($sv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1 -and ($bk -match ('^실사용_HK_v' + [regex]::Escape($sv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1) ($bk -join ', ')
"  백업: " + ($bk -join ', ')
# ③ 원본에 #Include 줄 -> 멈춤 (0.8.0 파일 하나 규칙) / ③-2 실사용판 '넣기:'로 생긴 #Include -> 멈춤
$r3 = NewRoot 'r3'
$e3 = Join-Path $r3 'salesforce_auto_v7.ahk'
$t3 = [IO.File]::ReadAllText($e3, $enc).Replace("`nglobal HudIniFile ", "`n#Include %A_ScriptDir%\hk_lib_v7.ahk`nglobal HudIniFile ")
[IO.File]::WriteAllText($e3, $t3, $enc)
$a3 = Run @('-Root', $r3)
Check '③ 원본에 #Include -> exit 1·안 만듦' ($a3.code -eq 1 -and $a3.out.Contains('원본에 #Include 줄 1개') -and -not $a3.out.Contains('실사용판 원본에 #Include') -and -not (Test-Path (Join-Path $r3 '배포\HK.ahk'))) $a3.out
$r3b = NewRoot 'r3b'
[IO.File]::AppendAllText((Join-Path $r3b 'salesforce_auto_v7.ahk'), "`n;@실사용 넣기: #Include %A_ScriptDir%\x.ahk`n", $enc)
$a3b = Run @('-Root', $r3b)
Check '③-2 실사용판 넣기 줄 #Include -> exit 1·안 만듦' ($a3b.code -eq 1 -and $a3b.out.Contains('실사용판 원본에 #Include 줄 1개') -and -not (Test-Path (Join-Path $r3b '배포\HK.ahk'))) $a3b.out
# ④ 전역 겹침 -> 멈춤 (라이브러리 구역 전역 WaitScale을 구역 밖에서 다시 - 0.7.0까지 '두 파일 겹침', 0.8.0부터 한 파일 안 두 번)
$r4 = NewRoot 'r4'
$e4 = Join-Path $r4 'salesforce_auto_v7.ahk'
$t4 = [IO.File]::ReadAllText($e4, $enc).Replace("`nglobal HudIniFile ", "`nglobal WaitScale := 1.0`nglobal HudIniFile ")
[IO.File]::WriteAllText($e4, $t4, $enc)
$a4 = Run @('-Root', $r4)
Check '④ 라이브러리 구역 전역을 구역 밖에서 다시 -> exit 1·WaitScale·두 번' ($a4.code -eq 1 -and $a4.out.Contains('WaitScale') -and $a4.out.Contains('두 번') -and -not (Test-Path (Join-Path $r4 '배포\HK.ahk'))) $a4.out
# ④-2 한 파일 안 전역 두 번 -> 멈춤 (7.5.0 점검 gap1: [화면 글·기록 전역]을 같은 파일에서 다시 선언)
$r4b = NewRoot 'r4b'
$e4b = Join-Path $r4b 'salesforce_auto_v7.ahk'
$t4b = [IO.File]::ReadAllText($e4b, $enc).Replace("`nglobal HudIniFile ", "`nglobal IsConfirming := false`nglobal HudIniFile ")
[IO.File]::WriteAllText($e4b, $t4b, $enc)
$a4b = Run @('-Root', $r4b)
Check '④-2 한 파일 안 전역 두 번 -> exit 1·IsConfirming 이름' ($a4b.code -eq 1 -and $a4b.out.Contains('IsConfirming') -and $a4b.out.Contains('두 번') -and -not (Test-Path (Join-Path $r4b '배포\HK.ahk'))) $a4b.out
# 라이브러리 구역 끝 줄 없음 -> 멈춤 (0.8.0 - 예전 '판 다름' 자리)
$r5 = NewRoot 'r5'
$e5 = Join-Path $r5 'salesforce_auto_v7.ahk'
[IO.File]::WriteAllText($e5, [IO.File]::ReadAllText($e5, $enc).Replace('; ## [라이브러리 구역 끝]', '; ## [라이브러리 구역-끝]'), $enc)
$a5 = Run @('-Root', $r5)
Check '라이브러리 구역 끝 줄 없음 -> exit 1·안 만듦' ($a5.code -eq 1 -and $a5.out.Contains("끝 줄('; ## [라이브러리 구역 끝]') 0개") -and -not (Test-Path (Join-Path $r5 '배포\HK.ahk'))) $a5.out
# 0.8.0 점검 tooling-t2: 라이브러리 구역 머리 줄이 이상한 경우 3개 -> 멈춤·배포본 없음
#  ① 머리 줄 글자를 바꿈 -> '머리 줄 0개' ② 머리 줄을 끝 줄 뒤로 옮김 -> '머리 줄 1개·끝 줄 1개 … 머리 줄이 끝 줄보다 위여야 함'
#  ③ 머리 줄 바로 앞 ';@실사용 빼기 시작' + 끝 줄 바로 뒤 ';@실사용 빼기 끝' (구역 안 표시는 아니지만 실사용판에서 구역이 통째로 빠짐) -> '실사용판 라이브러리 구역이 전체판과 다름'
$headRx = '(?m)^; ## \[라이브러리 구역\][^\n]*\n'
$endRx = '(?m)^; ## \[라이브러리 구역 끝\][^\n]*\n'
foreach ($bc in @(@{ n = 'r5b'; want = "머리 줄('; ## [라이브러리 구역]') 0개" }, @{ n = 'r5c'; want = "머리 줄('; ## [라이브러리 구역]') 1개·끝 줄('; ## [라이브러리 구역 끝]') 1개 - 줄 맨 앞에 하나씩, 머리 줄이 끝 줄보다 위여야 함" }, @{ n = 'r5d'; want = '실사용판 라이브러리 구역이 전체판과 다름' })) {
    $rb = NewRoot $bc.n
    $eb = Join-Path $rb 'salesforce_auto_v7.ahk'
    $tb = [IO.File]::ReadAllText($eb, $enc)
    $hm = [regex]::Match($tb, $headRx); $em = [regex]::Match($tb, $endRx)
    if (-not $hm.Success -or -not $em.Success) { Check ("구역 머리 경우({0}) 준비: 머리·끝 줄 찾음" -f $bc.n) $false; continue }
    if ($bc.n -eq 'r5b') { $tb = $tb.Substring(0, $hm.Index) + $hm.Value.Replace('; ## [라이브러리 구역]', '; ## [라이브러리-구역]') + $tb.Substring($hm.Index + $hm.Length) }
    elseif ($bc.n -eq 'r5c') { $tb = $tb.Substring(0, $hm.Index) + $tb.Substring($hm.Index + $hm.Length, $em.Index + $em.Length - $hm.Index - $hm.Length) + $hm.Value + $tb.Substring($em.Index + $em.Length) }   # 머리 줄을 빼서 끝 줄 바로 뒤에
    else { $tb = $tb.Substring(0, $hm.Index) + ";@실사용 빼기 시작`n" + $tb.Substring($hm.Index, $em.Index + $em.Length - $hm.Index) + ";@실사용 빼기 끝`n" + $tb.Substring($em.Index + $em.Length) }
    [IO.File]::WriteAllText($eb, $tb, $enc)
    $ab = Run @('-Root', $rb)
    Check ("구역 머리 경우({0}: {1}) -> exit 1·안 만듦" -f $bc.n, $bc.want) ($ab.code -eq 1 -and $ab.out.Contains($bc.want) -and -not (Test-Path (Join-Path $rb '배포\HK.ahk')) -and -not (Test-Path (Join-Path $rb '배포\실사용'))) $ab.out
}
# 백업 실패 -> 바꾸지 않음 (백업 폴더 자리에 같은 이름 '파일'을 두어 폴더를 못 만들게)
$r6 = NewRoot 'r6'
$null = Run @('-Root', $r6)
$before = [IO.File]::ReadAllText((Join-Path $r6 '배포\HK.ahk'), $enc)
$beforeL = [IO.File]::ReadAllText((Join-Path $r6 '배포\실사용\HK.ahk'), $enc)
$e6 = Join-Path $r6 'salesforce_auto_v7.ahk'
[IO.File]::WriteAllText($e6, [regex]::Replace([IO.File]::ReadAllText($e6, $enc), '(?m)^(global ScriptVersion\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
[IO.File]::WriteAllText((Join-Path $r6 '배포\백업'), 'x', $enc)
$chkN0 = ChkCount
$a6 = Run @('-Root', $r6)
$after = [IO.File]::ReadAllText((Join-Path $r6 '배포\HK.ahk'), $enc)
Check '백업 실패 -> exit 1·배포본 그대로' ($a6.code -eq 1 -and $a6.out.Contains('백업 실패') -and $before -ceq $after) $a6.out
Check '백업 실패 -> 실사용판도 그대로' ($beforeL -ceq [IO.File]::ReadAllText((Join-Path $r6 '배포\실사용\HK.ahk'), $enc))
Check '백업 실패 -> %TEMP% 검사 폴더 지움 (X4)' ((ChkCount) -eq $chkN0) ("전 $chkN0 / 뒤 " + (ChkCount))
# ⑦ X3: 이름 어긋남 -> 경고 창 없이 표준 출력으로 받아 멈춤 (시간 초과 아님) / 구역 밖·라이브러리 구역 안 양쪽 경고 / 배포본에는 #Warn 줄 없음
$r8 = NewRoot 'r8'
[IO.File]::AppendAllText((Join-Path $r8 'salesforce_auto_v7.ahk'), "`nHkT9Probe() {`n    return HkT9NoFunc(1)`n}`n", $enc)
AddInLib (Join-Path $r8 'salesforce_auto_v7.ahk') "HkT9LibProbe() {`n    global HkT9NoGlobal`n    return HkT9NoGlobal`n}"
$sw = [Diagnostics.Stopwatch]::StartNew()
$a8w = Run @('-Root', $r8)
$sw.Stop()
Check '⑦ X3 경고 -> exit 1·두 이름·시간 초과 아님·배포본 없음' ($a8w.code -eq 1 -and $a8w.out.Contains('HkT9NoFunc') -and $a8w.out.Contains('HkT9NoGlobal') -and $a8w.out.Contains('never be assigned') -and -not $a8w.out.Contains('시간 초과') -and -not (Test-Path (Join-Path $r8 '배포\HK.ahk'))) $a8w.out
Check '⑦ X3 15초 안에 끝남' ($sw.Elapsed.TotalSeconds -lt 15) ("{0:N1}초" -f $sw.Elapsed.TotalSeconds)
$km = [regex]::Match($a8w.out, '검사 사본은 (\S+) - ')
if ($km.Success -and (Split-Path -Leaf $km.Groups[1].Value) -like 'hk_v7_check_*') { Remove-Item -LiteralPath $km.Groups[1].Value -Recurse -Force -ErrorAction SilentlyContinue }   # 검사 실패 때 일부러 남기는 폴더 - 시험 뒤 지움
Check '① 배포본에 #Warn 줄 없음' (-not ([IO.File]::ReadAllText((Join-Path $dep 'HK.ahk'), $enc)).Contains('#Warn'))
# ⑩ 표시를 더해도 전체판 결과는 같음 (표시는 주석) / 실사용판만 바뀜 - BeginMacro의 시작 로그 줄 빼기 + 넣기 한 줄
$r10 = NewRoot 'r10'
$e10 = Join-Path $r10 'salesforce_auto_v7.ahk'
$t10 = [IO.File]::ReadAllText($e10, $enc)
$runLine = '    Log("RUN  [" name "] 시작")' + "`n" + '}' + "`n"   # (0.6.0 전반 점검 A1: BeginMacro 끝의 LoadOptions()를 뺌 - 시작 로그 줄 바로 뒤가 '}')
Check '⑩ 준비: BeginMacro 시작 로그 줄 1곳' (([regex]::Matches($t10, [regex]::Escape($runLine))).Count -eq 1)
$t10 = $t10.Replace($runLine, '    Log("RUN  [" name "] 시작")   ;@실사용 빼기 - t9' + "`n" + '    ;@실사용 넣기: Log("t9 넣기")' + "`n" + '}' + "`n")
[IO.File]::WriteAllText($e10, $t10, $enc)
$a10 = Run @('-Root', $r10)
$f10 = [IO.File]::ReadAllText((Join-Path $r10 '배포\HK.ahk'), $enc)
$k10 = [IO.File]::ReadAllText((Join-Path $r10 '배포\실사용\HK.ahk'), $enc)
Check '⑩ exit 0·전체판 = 표시 전 결과(r1)' ($a10.code -eq 0 -and $f10 -ceq $hk) $a10.out
Check '⑩ 실사용판만 바뀜 (시작 로그 줄 빠짐·넣기 줄 들어감)' (-not $k10.Contains('Log("RUN  [" name "] 시작")') -and $k10.Contains("`nLog(`"t9 넣기`")`n}`n") -and $lk1.Contains('Log("RUN  [" name "] 시작")'))
# ⑬-0 (점검 deploy-3): 전체판에는 실사용판 글이 없음 / 로그 안내는 그대로
Check '⑬ 전체판: 실사용 준비 없음·(로그 확인) 있음·Log 몸통 있음' (-not $hk.Contains('실사용 준비') -and $hk.Contains('(로그 확인)') -and -not $hk.Contains("`nLog(msg, rawTail := `"`") {`n}`n"))
# ⑭ (점검 deploy-3): 표시를 모두 지운 원본으로 만든 전체판(-NoLite - 시험용)이 표시 있는 원본으로 만든 전체판(r1)과 바이트까지 같음
$r14 = NewRoot 'r14'
$e14 = Join-Path $r14 'salesforce_auto_v7.ahk'
$t14 = [IO.File]::ReadAllText($e14, $enc)
$nMark = ([regex]::Matches($t14, ';@실사용')).Count
$t14 = [regex]::Replace($t14, '(?m)^[ \t]*;@실사용[^\n]*\n', '')        # 줄 전체 표시 (구역·넣기)
$t14 = [regex]::Replace($t14, '(?m)[ \t]+;@실사용[^\n]*$', '')           # 줄 끝 표시 (빼기·대신 - 뒤 설명 주석도 함께 지움)
[IO.File]::WriteAllText($e14, $t14, $enc)
$a14 = Run @('-Root', $r14, '-NoLite')
Check "⑭ 표시 지운 원본($nMark 곳) -NoLite -> exit 0·전체판 바이트 같음·실사용판 안 만듦" ($a14.code -eq 0 -and $nMark -gt 50 -and -not $t14.Contains(';@실사용') -and ([IO.File]::ReadAllText((Join-Path $r14 '배포\HK.ahk'), $enc)) -ceq $hk -and $a14.out.Contains('-NoLite') -and -not (Test-Path (Join-Path $r14 '배포\실사용'))) $a14.out
$a14b = Run @('-Root', $r14)
Check '⑭ 표시 지운 원본으로 기본 실행 -> 실사용판 기계 검사 실패 (뺄 곳이 남음)' ($a14b.code -eq 1 -and $a14b.out.Contains('실사용판 기계 검사: 실패')) $a14b.out
# ⑪ 표시 잘못 -> 멈춤 (두 판 모두 만들지 않음) - 점검 deploy-7·deploy-8·gap-2 경우 (lib: 라이브러리 구역 안에 넣음 - 0.8.0)
foreach ($bc in @(
        @{ n = 'r11a'; add = "`n;@실사용 빼기 시작`n"; want = '닫히지 않음' },
        @{ n = 'r11b'; add = "`nglobal HkT9Mk := 1   ;@실사용 지우기`n"; want = '알 수 없음' },
        @{ n = 'r11c'; add = "`n;@실사용 빼기 끝`n"; want = "앞에 '빼기 시작'이 없음" },
        @{ n = 'r11d'; add = "`n;@실사용 빼기`n"; want = '코드 줄 끝에만' },
        @{ n = 'r11e'; add = "`n;@실사용 빼기 시작`n;@실사용 빼기 시작`n;@실사용 빼기 끝`n"; want = '구역은 겹쳐 쓰지 않음' },
        @{ n = 'r11f'; add = "`nglobal HkT9E := 1   ;@실사용 대신:`n"; want = '뒤 코드가 비어 있음' },
        @{ n = 'r11g'; add = "`n;@실사용 넣기:   `n"; want = '뒤 코드가 비어 있음' },
        @{ n = 'r11h'; add = "`nglobal HkT9C :=`n(`nabc ;@실사용 빼기`n)`n"; want = '괄호 이어쓰기 구역 안에' },
        @{ n = 'r11i'; add = "`nglobal HkT9D :=`n(   ;@실사용 빼기`nabc`n)`n"; want = '이어쓰기 구역을 여는 줄에는' },
        @{ n = 'r11j'; add = "`nglobal HkT9N := 1   ; 설명 ;@실사용 빼기`n"; want = '표시가 아닌 곳에' },
        @{ n = 'r11k'; add = "`n; 설명에 ;@실사용 글자`n"; want = '표시가 아닌 곳에' },
        @{ n = 'r11l'; add = "global HkT9L := 1   ;@실사용 빼기"; want = '라이브러리 구역에는 쓰지 않음'; lib = $true })) {
    $rb = NewRoot $bc.n
    $eb = Join-Path $rb 'salesforce_auto_v7.ahk'
    if ($bc.lib) { AddInLib $eb $bc.add } else { [IO.File]::AppendAllText($eb, $bc.add, $enc) }
    $ab = Run @('-Root', $rb)
    Check ("⑪ 표시 잘못({0}) -> exit 1·안 만듦" -f $bc.want) ($ab.code -eq 1 -and $ab.out.Contains($bc.want) -and -not (Test-Path (Join-Path $rb '배포\HK.ahk')) -and -not (Test-Path (Join-Path $rb '배포\실사용'))) $ab.out
}
# ⑫ 실사용판 기계 검사 -> 멈춤 (전체판도 만들지 않음 - 두 판은 한 묶음) / 경우마다 걸린 까닭 글 (lib: 라이브러리 구역 안 - 0.8.0)
foreach ($bc in @(
        @{ n = 'r12'; add = "`nHkT9LogProbe() {`n    FileAppend(`"x`", A_ScriptDir `"\logs\t9.log`")`n}`n"; want = @('(파일 쓰기)', "(logs 폴더·'.log' 파일 이름)") },
        @{ n = 'r12b'; add = "`nHkT9KeptProbe() => FlowScan.kept`nHkT9SnapProbe(x) => FlowScan.Snap(`"a`", x)`n"; want = @("뺀 이름 'kept'", "뺀 이름 'Snap'") },
        @{ n = 'r12c'; add = "`nHkT9IfProbe(x) {`n    if (x)`n        Log(`"a`")   ;@실사용 빼기`n    return 1`n}`n"; want = @('중괄호 없는 머리 줄 바로 아래') },
        @{ n = 'r12d'; add = "`nHkT9ContProbe() {`n    s := `"a`"   ;@실사용 빼기`n        . `"b`"`n    return s`n}`n"; want = @('이어 쓰기 줄 바로 앞 줄') },
        @{ n = 'r12e'; add = "`nHkT9IniProbe() {`n    IniWrite(`"1`", A_ScriptDir `"\x.ini`", `"A`", `"B`")`n    IniDelete(A_ScriptDir `"\x.ini`", `"A`")`n    FileSetAttrib(`"+R`", A_ScriptDir `"\x.txt`")`n    IniWrite(Format(`"{}`", 1), HudIniFile, `"HUD`", `"X`")`n}`n"; want = @('(파일 쓰기 (IniWrite는 HudIniFile만))', '(파일 쓰기 (IniDelete는 HudIniFile만))', '(파일 쓰기): FileSetAttrib') ; not = 'IniWrite(Format' },
        @{ n = 'r12f'; add = "HkT9LibTip() => MsgBox(`"(로그 확인)`")"; want = @('HK.ahk', '(로그·오류 파일 안내 글)'); lib = $true },
        @{ n = 'r12g'; add = "`nHkT9DiagProbe() => UIAHelper.DumpEls(0)`n"; want = @('(라이브러리 진단 이름)') })) {
    $rb = NewRoot $bc.n
    $eb = Join-Path $rb 'salesforce_auto_v7.ahk'
    if ($bc.lib) { AddInLib $eb $bc.add } else { [IO.File]::AppendAllText($eb, $bc.add, $enc) }
    $ab = Run @('-Root', $rb)
    $miss = @($bc.want | Where-Object { -not $ab.out.Contains($_) })
    $wrong = ($bc.ContainsKey('not') -and ($ab.out -split "`n" | Where-Object { $_.Contains($bc.not) }).Count -gt 0)
    Check ("⑫ 기계 검사({0}) -> exit 1·까닭 글·안 만듦" -f ($bc.want -join ' / ')) ($ab.code -eq 1 -and $ab.out.Contains('실사용판 기계 검사: 실패') -and $miss.Count -eq 0 -and -not $wrong -and -not (Test-Path (Join-Path $rb '배포\HK.ahk'))) ("없는 글: " + ($miss -join ', ') + " / " + $ab.out)
}
# ⑫-3 (0.8.0): 라이브러리 구역 안의 진단 이름은 봄 밖 (엔진끼리 부르기 - 0.7.0까지 HK_lib.ahk는 이 검사 밖) -> 통과·만듦
$r12j = NewRoot 'r12j'
AddInLib (Join-Path $r12j 'salesforce_auto_v7.ahk') "HkT9DiagIn() => UIAHelper.DumpEls(0)"
$a12j = Run @('-Root', $r12j)
Check '⑫-3 라이브러리 구역 안 진단 이름 -> exit 0·기계 검사 통과' ($a12j.code -eq 0 -and $a12j.out.Contains('실사용판 기계 검사: 통과') -and (Test-Path (Join-Path $r12j '배포\실사용\HK.ahk'))) $a12j.out
# ⑫-2 (점검 deploy-4): '대신:'·'넣기:'로 만든 맨 앞 global -> 실사용판 줄로 다시 본 겹침 검사에서 멈춤 (0.8.0: 둘 다 한 파일 안 두 번)
foreach ($bc in @(@{ n = 'r12h'; add = "`n;@실사용 넣기: global WaitScale := 2.0`n"; want = "실사용판 한 파일 안 맨 앞 'global 이름 :=' 두 번" }, @{ n = 'r12i'; add = "`nglobal HkT9G := 1   ;@실사용 대신: global HudIniFile := `"`"`n"; want = "실사용판 한 파일 안 맨 앞 'global 이름 :=' 두 번" })) {
    $rb = NewRoot $bc.n
    [IO.File]::AppendAllText((Join-Path $rb 'salesforce_auto_v7.ahk'), $bc.add, $enc)
    $ab = Run @('-Root', $rb)
    Check ("⑫-2 {0} ({1}) -> exit 1·안 만듦" -f $bc.want, $bc.n) ($ab.code -eq 1 -and $ab.out.Contains($bc.want) -and -not (Test-Path (Join-Path $rb '배포\HK.ahk'))) $ab.out
}
# ⑬ 실사용판만 문법 경고 (대신 줄이 정의 없는 이름을 씀) -> 멈춤·원본 줄 안내·배포본 없음·전체판 검사 폴더는 지움
$r13 = NewRoot 'r13'
$e13 = Join-Path $r13 'salesforce_auto_v7.ahk'
$n13 = ([IO.File]::ReadAllText($e13, $enc) -split "`n").Count   # 덧붙일 함수 줄 번호 계산용
[IO.File]::AppendAllText($e13, "`nglobal HkT9LiteVar := 1   ;@실사용 대신: global HkT9LiteVar := HkT9NoSuchVar`n", $enc)
$chkN0 = ChkCount
$a13 = Run @('-Root', $r13)
$km13 = [regex]::Match($a13.out, '검사 사본은 (\S+) - ')
$on13 = [regex]::Match($a13.out, '원본 줄: HK\.ahk \d+줄 = 원본 (\d+)줄')
Check '⑬ 실사용판 문법 경고 -> exit 1·이름·원본 줄 안내(덧붙인 대신 줄)·배포본 없음' ($a13.code -eq 1 -and $a13.out.Contains('문법 검사: 실사용판 실패') -and $a13.out.Contains('HkT9NoSuchVar') -and $on13.Success -and [int]$on13.Groups[1].Value -eq $n13 + 1 -and $a13.out.Contains('문법 검사: 통과 (HK.ahk)') -and -not (Test-Path (Join-Path $r13 '배포\HK.ahk'))) ("n13=$n13 / " + $a13.out)
Check '⑬ 남긴 검사 폴더는 실사용판 것 하나 (전체판 것은 지움)' ($km13.Success -and $km13.Groups[1].Value.EndsWith('_실사용') -and (ChkCount) -eq ($chkN0 + 1)) ("전 $chkN0 / 뒤 " + (ChkCount))
if ($km13.Success -and (Split-Path -Leaf $km13.Groups[1].Value) -like 'hk_v7_check_*') { Remove-Item -LiteralPath $km13.Groups[1].Value -Recurse -Force -ErrorAction SilentlyContinue }
# ⑧ X4: 바꾸기 실패 -> 되돌림 (다른 프로세스가 배포 파일을 '읽기 같이 쓰기'로 열어 둠 - 백업 읽기는 되고 바꾸기는 안 됨)
$r9 = NewRoot 'r9'
$null = Run @('-Root', $r9)
$d9 = Join-Path $r9 '배포'
$p9 = Join-Path $r9 'salesforce_auto_v7.ahk'
[IO.File]::WriteAllText($p9, [regex]::Replace([IO.File]::ReadAllText($p9, $enc), '(?m)^(global ScriptVersion\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
$two = @('HK.ahk', '실사용\HK.ahk')   # 바꾸는 차례 (0.8.0: 두 판 한 묶음 - 0.7.0까지는 HK_lib.ahk 두 개를 더해 네 파일)
$before9 = @{}; foreach ($f in $two) { $before9[$f] = [IO.File]::ReadAllText((Join-Path $d9 $f), $enc) }
foreach ($lk in $two) {
    $chkN0 = ChkCount
    $fs = [IO.File]::Open((Join-Path $d9 $lk), 'Open', 'Read', 'Read')
    try { $a9 = Run @('-Root', $r9) } finally { $fs.Close() }
    $same = @($two | Where-Object { [IO.File]::ReadAllText((Join-Path $d9 $_), $enc) -cne $before9[$_] })
    $news = @(Get-ChildItem $d9 -File -Recurse -Filter '*.new')
    Check "⑧ X4 $lk 잠김 -> exit 1·두 파일 그대로·.new 없음·검사 폴더 지움" ($a9.code -eq 1 -and $a9.out.Contains('바꾸기 실패') -and $same.Count -eq 0 -and $news.Count -eq 0 -and (ChkCount) -eq $chkN0) ("바뀐 파일: " + ($same -join ', ') + " / " + $a9.out)
    if ($lk -eq 'HK.ahk') { Check '⑧ X4 전체판 잠김 -> 되돌릴 것 없음 (먼저 바꾼 파일 없음)' (-not $a9.out.Contains('되돌림:')) $a9.out }
    if ($lk -eq '실사용\HK.ahk') { Check '⑧ X4 실사용판 잠김 -> 먼저 바꾼 전체판을 되돌림' ($a9.out.Contains('되돌림: HK.ahk') -and -not $a9.out.Contains('되돌림: 실사용')) $a9.out }
    Start-Sleep -Milliseconds 1100   # 백업 이름의 시각이 겹치지 않게 (겹쳐도 _2로 되지만 개수 확인을 쉽게)
}
$a9b = Run @('-Root', $r9)
Check '⑧ X4 잠금 푼 뒤 -> exit 0·두 파일 7.0.9' ($a9b.code -eq 0 -and ([IO.File]::ReadAllText((Join-Path $d9 'HK.ahk'), $enc)).Contains('"7.0.9"') -and ([IO.File]::ReadAllText((Join-Path $d9 '실사용\HK.ahk'), $enc)).Contains('"7.0.9"')) $a9b.out
# ⑤ -Line 대조 (배포본 줄 글자 = 원본 줄의 코드 부분)
#  - 실사용판(-Lite, 점검 text-2 2026-11-02): 대신·넣기 줄은 원본 줄의 표시 뒤 코드와 같아야 함 / more: 더 볼 줄 번호
function LineCheck([string]$label, [string[]]$extra, [string]$depFile, [string]$srcFile, [int[]]$more = @()) {
    $dl = [IO.File]::ReadAllText($depFile, $enc) -split "`n"
    $sl = [IO.File]::ReadAllText($srcFile, $enc) -split "`n"
    $ok = 0; $bad = @()
    $ns = @(1, 2, 50, [int]($dl.Count / 3), [int]($dl.Count / 2), ($dl.Count - 1)) + $more
    foreach ($n in $ns) {
        $a = Run (@('-Root', $r1, '-Line', "$n") + $extra)
        $m = [regex]::Match($a.out, '배포본 (\d+)줄 = 원본 (\d+)줄')
        if (-not $m.Success) { $bad += "$n(결과 없음)"; continue }
        $o = [int]$m.Groups[2].Value
        $code = $dl[$n - 1]   # (0.6.0: 이어쓰기 글 줄은 배포본에도 들여쓰기가 남음 - 앞 빈칸을 빼고 비교)
        $orig = $sl[$o - 1].Trim()
        if ($orig.StartsWith($code.Trim()) -or $orig.Contains(';@실사용 대신: ' + $code) -or $orig.Contains(';@실사용 넣기: ' + $code)) { $ok++ } else { $bad += "$n->$o" }
        if ($a.out.Contains('낡음')) { $bad += "$n(낡음 경고)" }
    }
    Check ("⑤ $label $($ns.Count)곳 대조") ($bad.Count -eq 0 -and $ok -eq $ns.Count) (($bad -join ', ') + " / 맞음 $ok")
}
# 라이브러리 구역 안 줄도 하나 (KStr 정의 줄 - 0.8.0)
$kN = ([IO.File]::ReadAllText((Join-Path $dep 'HK.ahk'), $enc) -split "`n").IndexOf('KStr(hex) {') + 1
LineCheck '-Line (실행 파일 + 라이브러리 구역 KStr 줄)' @() (Join-Path $dep 'HK.ahk') (Join-Path $r1 'salesforce_auto_v7.ahk') @($kN)
# ⑮ -Line -Lite (실사용판 오류 창 줄 -> 원본 줄): 6곳 + 넣기 줄(StepLogOn := false)·대신 줄(시작 툴팁)
$liteLines = [IO.File]::ReadAllText((Join-Path $lite 'HK.ahk'), $enc) -split "`n"
$addN = [Array]::IndexOf($liteLines, 'StepLogOn := false') + 1
$swapN = [Array]::FindIndex($liteLines, [Predicate[string]]{ param($x) $x.Contains('실사용 준비') }) + 1
LineCheck '-Line -Lite (실사용판)' @('-Lite') (Join-Path $lite 'HK.ahk') (Join-Path $r1 'salesforce_auto_v7.ahk') @($addN, $swapN)
$aL = Run @('-Root', $r1, '-Line', "$addN", '-Lite')
Check '⑮ 넣기 줄 -> 표시 줄 안내·실사용판 기준' ($kN -gt 0 -and $addN -gt 0 -and $swapN -gt 0 -and $aL.out.Contains('실사용판 표시 줄') -and $aL.out.Contains('실사용판 기준') -and $aL.out.Contains('기준: 실사용판')) $aL.out
$aL2 = Run @('-Root', $r1, '-Lite')
$aV6 = Run @('-Root', $r1, '-Line', '10', '-V6')   # 0.8.0 정리(사용자 'v6 지움'): -V6은 없는 인자
Check '⑮ -Lite만 -> exit 1 / -V6(뺀 인자) -> 모르는 인자로 exit 1' ($aL2.code -eq 1 -and $aV6.code -eq 1 -and $aV6.out.Contains('모르는 인자: -V6')) ($aL2.out + ' / ' + $aV6.out)
# ⑯ (점검 deploy-5): 배포\실사용이 없던 때 바꾸기가 실패하면 처음 만든 빈 폴더를 지움
$r16 = NewRoot 'r16'
$null = Run @('-Root', $r16)
$d16 = Join-Path $r16 '배포'
Remove-Item -LiteralPath (Join-Path $d16 '실사용') -Recurse -Force
$exe16B = [IO.File]::ReadAllText((Join-Path $d16 'HK.ahk'), $enc)
$fs = [IO.File]::Open((Join-Path $d16 'HK.ahk'), 'Open', 'Read', 'Read')
try { $a16 = Run @('-Root', $r16) } finally { $fs.Close() }
Check '⑯ 처음 만든 배포\실사용 + 바꾸기 실패 -> exit 1·빈 폴더 지움·전체판 그대로' ($a16.code -eq 1 -and $a16.out.Contains('지움(이번에 처음 만든 빈 폴더): 실사용') -and -not (Test-Path (Join-Path $d16 '실사용')) -and ([IO.File]::ReadAllText((Join-Path $d16 'HK.ahk'), $enc)) -ceq $exe16B) $a16.out
# -Lib (0.8.0): -From 없이 -> 멈춤·꺼내기 안내 / 0.7.0 이하 옛 라이브러리(-From)로는 계산
$aLib = Run @('-Root', $r1, '-Line', '10', '-Lib')
Check '-Lib만 (-From 없음) -> exit 1·꺼내기 안내' ($aLib.code -eq 1 -and $aLib.out.Contains('-Line·-From과 함께만') -and $aLib.out.Contains('git show v0.7.0:hk_lib_v7.ahk')) $aLib.out
$old = Join-Path $base 'old_lib.ahk'   # 0.7.0 이하 라이브러리 흉내 (주석·빈 줄이 빠지는지)
[IO.File]::WriteAllText($old, "#Requires AutoHotkey v2.0`n; 옛 라이브러리 흉내`nglobal HKLibVersion := `"0.1.1`"   ; 판`n`nKStr(hex) {`n    return hex`n}`n", $enc)
$af = Run @('-Root', $r1, '-Line', '3', '-Lib', '-From', $old)
Check '-From -Lib (옛 라이브러리 3줄 = 원본 5줄·판 0.1.1)' ($af.code -eq 0 -and $af.out.Contains('-From 옛 원본') -and $af.out.Contains('원본: old_lib.ahk / HKLibVersion: 0.1.1') -and $af.out.Contains('배포본 3줄 = 원본 5줄')) $af.out
$oldE = Join-Path $base 'old_exe.ahk'  # 0.7.0 이하 실행 파일 흉내 (#Include 줄 -> 그 판 배포본 글자 HK_lib.ahk)
[IO.File]::WriteAllText($oldE, "#Requires AutoHotkey v2.0`n; 주석`n#Include %A_ScriptDir%\hk_lib_v7.ahk`nglobal ScriptVersion := `"0.7.0`"`n", $enc)
$ae = Run @('-Root', $r1, '-Line', '2', '-From', $oldE)
Check '⑤ -From 옛 실행 파일 #Include 줄 -> HK_lib.ahk 글자·원본 3줄' ($ae.code -eq 0 -and $ae.out.Contains('배포본 2줄 = 원본 3줄') -and $ae.out.Contains('배포본 글자: #Include %A_ScriptDir%\HK_lib.ahk') -and $ae.out.Contains('ScriptVersion: 0.7.0')) $ae.out
$an = Run @('-Root', $r1, '-From', $old)
Check '-From만 -> exit 1' ($an.code -eq 1)
"t9_deploy: 통과 $($script:pass) / 실패 $($script:fail)"
# 0.8.0 정리: 모두 통과하면 시험 폴더(tests\생성\t9 - 한 번에 약 70MB)를 지움 / 실패하면 살펴보게 남김 (다음 실행이 시작할 때 비움)
if ($script:fail -eq 0) { Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue }
exit $script:fail

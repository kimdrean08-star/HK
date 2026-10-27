# [9단계 시험] IMPL\배포본_만들기.ps1을 시험 폴더(-Root)로만 돌림 - 저장소 배포\ 폴더는 건드리지 않음
#  ① v7 만들기 ② 다시 만들기 -> 백업 2개 ③ #Include 2줄 원본 -> 멈춤 ④ 전역 겹침 원본 -> 멈춤 ⑤ -Line·-Line -Lib·-V6 -Line 글자 대조 ⑥ -V6 만들기
#  + 판 다름 -> 멈춤 / -From / 백업 실패(백업 폴더 자리에 같은 이름 파일) -> 바꾸지 않음·검사 폴더 지움
#  + 점검 고침(2026-10-24): ⑦ X3 이름 어긋남 경고를 창 없이 표준 출력으로 ⑧ X4 바꾸기 실패(배포 파일 잠김) -> 되돌림
$ImplDir = Split-Path $PSScriptRoot -Parent
$script = Join-Path $ImplDir '배포본_만들기.ps1'
$enc = [Text.UTF8Encoding]::new($false)
# 판 번호는 원본에서 읽음 (7.0.1부터 실행 파일과 라이브러리 판이 다를 수 있음 - 2026-10-26)
$srcExe = [IO.File]::ReadAllText((Join-Path $ImplDir 'salesforce_auto_v7.ahk'), $enc)
$srcLib = [IO.File]::ReadAllText((Join-Path $ImplDir 'hk_lib_v7.ahk'), $enc)
$sv = [regex]::Match($srcExe, '(?m)^global ScriptVersion\s*:=\s*"([^"]+)"').Groups[1].Value
$lw = [regex]::Match($srcExe, '(?m)^global HKLibWant\s*:=\s*"([^"]+)"').Groups[1].Value
$lv = [regex]::Match($srcLib, '(?m)^global HKLibVersion\s*:=\s*"([^"]+)"').Groups[1].Value
$base = Join-Path $PSScriptRoot 't9'
if (Test-Path $base) { Remove-Item $base -Recurse -Force }
$script:pass = 0; $script:fail = 0
function Check([string]$name, [bool]$ok, [string]$info = '') { if ($ok) { $script:pass++ } else { $script:fail++; "FAIL $name $info" } }
function NewRoot([string]$name) {
    $r = Join-Path $base $name
    New-Item -ItemType Directory -Force -Path $r | Out-Null
    Copy-Item (Join-Path $ImplDir 'salesforce_auto_v7.ahk') $r
    Copy-Item (Join-Path $ImplDir 'hk_lib_v7.ahk') $r
    Copy-Item 'C:\Users\user\.gemini\antigravity\scratch\salesforce_auto_v6.ahk' $r   # 읽기만 (사본)
    return $r
}
function ChkCount() { return @(Get-ChildItem $env:TEMP -Directory -Filter 'hk_v7_check_*' -ErrorAction SilentlyContinue).Count }
function Run([string[]]$argv) {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File $script @argv 2>&1 | ForEach-Object { "$_" }
    return [pscustomobject]@{ code = $LASTEXITCODE; out = ($o -join "`n") }
}

# ① v7 만들기
$r1 = NewRoot 'r1'
$a = Run @('-Root', $r1)
$dep = Join-Path $r1 '배포'
Check '① v7 만들기 exit 0' ($a.code -eq 0) $a.out
Check '① 두 배포본 생김' ((Test-Path (Join-Path $dep 'HK_v7.ahk')) -and (Test-Path (Join-Path $dep 'HK_lib.ahk')))
$hk = [IO.File]::ReadAllText((Join-Path $dep 'HK_v7.ahk'), $enc)
Check '① #Include HK_lib.ahk 1줄 / hk_lib_v7 0줄' (([regex]::Matches($hk, '(?m)^#Include %A_ScriptDir%\\HK_lib\.ahk$')).Count -eq 1 -and -not $hk.Contains('hk_lib_v7'))
Check '① 판·겹침·문법 줄' ($a.out.Contains("판: ScriptVersion $sv / HKLibWant $lw / HKLibVersion $lv") -and $a.out.Contains('겹침 검사: 통과') -and $a.out.Contains('문법 검사: 통과'))
Check '① 처음엔 백업 없음' (-not (Test-Path (Join-Path $dep '백업')))
$a.out
# ② 다시 만들기 -> 백업 2개 (판·시각 이름)
Start-Sleep -Seconds 1
$a2 = Run @('-Root', $r1)
$bk = @(Get-ChildItem (Join-Path $dep '백업') -File | ForEach-Object { $_.Name })
Check '② 다시 만들기 exit 0' ($a2.code -eq 0) $a2.out
Check "② 백업 2개 (HK_v7_v$($sv)_시각 / HK_lib_v$($lv)_시각)" ($bk.Count -eq 2 -and ($bk -match ('^HK_v7_v' + [regex]::Escape($sv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1 -and ($bk -match ('^HK_lib_v' + [regex]::Escape($lv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1) ($bk -join ', ')
"  백업: " + ($bk -join ', ')
# ③ #Include 줄 2개 -> 멈춤 (배포본 그대로)
$r3 = NewRoot 'r3'
$e3 = Join-Path $r3 'salesforce_auto_v7.ahk'
$t3 = [IO.File]::ReadAllText($e3, $enc).Replace("#Include %A_ScriptDir%\hk_lib_v7.ahk`n", "#Include %A_ScriptDir%\hk_lib_v7.ahk`n#Include %A_ScriptDir%\hk_lib_v7.ahk`n")
[IO.File]::WriteAllText($e3, $t3, $enc)
$a3 = Run @('-Root', $r3)
Check '③ #Include 2줄 -> exit 1·안 만듦' ($a3.code -eq 1 -and $a3.out.Contains('2개') -and -not (Test-Path (Join-Path $r3 '배포\HK_v7.ahk'))) $a3.out
# ④ 전역 겹침 -> 멈춤
$r4 = NewRoot 'r4'
$e4 = Join-Path $r4 'salesforce_auto_v7.ahk'
# (7.5.0: LogDir는 실행 파일로 옮겨 라이브러리에 남는 WaitScale로 겹침을 만듦)
$t4 = [IO.File]::ReadAllText($e4, $enc).Replace("global HudIniFile ", "global WaitScale := 1.0`nglobal HudIniFile ")
[IO.File]::WriteAllText($e4, $t4, $enc)
$a4 = Run @('-Root', $r4)
Check '④ 전역 겹침 -> exit 1·WaitScale 이름' ($a4.code -eq 1 -and $a4.out.Contains('WaitScale') -and -not (Test-Path (Join-Path $r4 '배포\HK_v7.ahk'))) $a4.out
# ④-2 한 파일 안 전역 두 번 -> 멈춤 (7.5.0 점검 gap1: 실행 파일로 옮긴 전역을 같은 파일에서 다시 선언)
$r4b = NewRoot 'r4b'
$e4b = Join-Path $r4b 'salesforce_auto_v7.ahk'
$t4b = [IO.File]::ReadAllText($e4b, $enc).Replace("global HudIniFile ", "global StopFactsFn := 0`nglobal HudIniFile ")
[IO.File]::WriteAllText($e4b, $t4b, $enc)
$a4b = Run @('-Root', $r4b)
Check '④-2 한 파일 안 전역 두 번 -> exit 1·StopFactsFn 이름' ($a4b.code -eq 1 -and $a4b.out.Contains('StopFactsFn') -and $a4b.out.Contains('두 번') -and -not (Test-Path (Join-Path $r4b '배포\HK_v7.ahk'))) $a4b.out
# 판 다름 -> 멈춤
$r5 = NewRoot 'r5'
$l5 = Join-Path $r5 'hk_lib_v7.ahk'
[IO.File]::WriteAllText($l5, [regex]::Replace([IO.File]::ReadAllText($l5, $enc), '(?m)^(global HKLibVersion := )"[^"]+"', '${1}"9.9.8"'), $enc)
$a5 = Run @('-Root', $r5)
Check '판 다름 -> exit 1' ($a5.code -eq 1 -and $a5.out.Contains("HKLibVersion(9.9.8) != HKLibWant($lw)")) $a5.out
# 백업 실패 -> 바꾸지 않음 (백업 폴더 자리에 같은 이름 '파일'을 두어 폴더를 못 만들게)
$r6 = NewRoot 'r6'
$null = Run @('-Root', $r6)
$before = [IO.File]::ReadAllText((Join-Path $r6 '배포\HK_v7.ahk'), $enc)
$e6 = Join-Path $r6 'salesforce_auto_v7.ahk'
[IO.File]::WriteAllText($e6, [regex]::Replace([IO.File]::ReadAllText($e6, $enc), '(?m)^(global ScriptVersion\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
[IO.File]::WriteAllText((Join-Path $r6 '배포\백업'), 'x', $enc)
$chkN0 = ChkCount
$a6 = Run @('-Root', $r6)
$after = [IO.File]::ReadAllText((Join-Path $r6 '배포\HK_v7.ahk'), $enc)
Check '백업 실패 -> exit 1·배포본 그대로' ($a6.code -eq 1 -and $a6.out.Contains('백업 실패') -and $before -ceq $after) $a6.out
Check '백업 실패 -> %TEMP% 검사 폴더 지움 (X4)' ((ChkCount) -eq $chkN0) ("전 $chkN0 / 뒤 " + (ChkCount))
# ⑦ X3: 두 파일 이름 어긋남 -> 경고 창 없이 표준 출력으로 받아 멈춤 (시간 초과 아님) / 실행 파일·라이브러리 양쪽 경고 / 배포본에는 #Warn 줄 없음
$r8 = NewRoot 'r8'
[IO.File]::AppendAllText((Join-Path $r8 'salesforce_auto_v7.ahk'), "`nHkT9Probe() {`n    return HkT9NoFunc(1)`n}`n", $enc)
[IO.File]::AppendAllText((Join-Path $r8 'hk_lib_v7.ahk'), "`nHkT9LibProbe() {`n    global HkT9NoGlobal`n    return HkT9NoGlobal`n}`n", $enc)
$sw = [Diagnostics.Stopwatch]::StartNew()
$a8w = Run @('-Root', $r8)
$sw.Stop()
Check '⑦ X3 경고 -> exit 1·두 이름·시간 초과 아님·배포본 없음' ($a8w.code -eq 1 -and $a8w.out.Contains('HkT9NoFunc') -and $a8w.out.Contains('HkT9NoGlobal') -and $a8w.out.Contains('never be assigned') -and -not $a8w.out.Contains('시간 초과') -and -not (Test-Path (Join-Path $r8 '배포\HK_v7.ahk'))) $a8w.out
Check '⑦ X3 15초 안에 끝남' ($sw.Elapsed.TotalSeconds -lt 15) ("{0:N1}초" -f $sw.Elapsed.TotalSeconds)
$km = [regex]::Match($a8w.out, '검사 사본은 (\S+) - ')
if ($km.Success -and (Split-Path -Leaf $km.Groups[1].Value) -like 'hk_v7_check_*') { Remove-Item -LiteralPath $km.Groups[1].Value -Recurse -Force -ErrorAction SilentlyContinue }   # 검사 실패 때 일부러 남기는 폴더 - 시험 뒤 지움
Check '① 배포본에 #Warn 줄 없음' (-not ([IO.File]::ReadAllText((Join-Path $dep 'HK_v7.ahk'), $enc)).Contains('#Warn'))
# ⑧ X4: 바꾸기 실패 -> 되돌림 (다른 프로세스가 배포 파일을 '읽기 같이 쓰기'로 열어 둠 - 백업 읽기는 되고 바꾸기는 안 됨)
$r9 = NewRoot 'r9'
$null = Run @('-Root', $r9)
$d9 = Join-Path $r9 '배포'
foreach ($f in @('salesforce_auto_v7.ahk', 'hk_lib_v7.ahk')) {
    $p9 = Join-Path $r9 $f
    [IO.File]::WriteAllText($p9, [regex]::Replace([IO.File]::ReadAllText($p9, $enc), '(?m)^(global (?:ScriptVersion|HKLibWant|HKLibVersion)\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
}
$libB = [IO.File]::ReadAllText((Join-Path $d9 'HK_lib.ahk'), $enc); $exeB = [IO.File]::ReadAllText((Join-Path $d9 'HK_v7.ahk'), $enc)
foreach ($lk in @('HK_lib.ahk', 'HK_v7.ahk')) {
    $chkN0 = ChkCount
    $fs = [IO.File]::Open((Join-Path $d9 $lk), 'Open', 'Read', 'Read')
    try { $a9 = Run @('-Root', $r9) } finally { $fs.Close() }
    $libA = [IO.File]::ReadAllText((Join-Path $d9 'HK_lib.ahk'), $enc); $exeA = [IO.File]::ReadAllText((Join-Path $d9 'HK_v7.ahk'), $enc)
    $news = @(Get-ChildItem $d9 -File -Filter '*.new')
    Check "⑧ X4 $lk 잠김 -> exit 1·두 파일 그대로·.new 없음·검사 폴더 지움" ($a9.code -eq 1 -and $a9.out.Contains('바꾸기 실패') -and $libA -ceq $libB -and $exeA -ceq $exeB -and $news.Count -eq 0 -and (ChkCount) -eq $chkN0) $a9.out
    if ($lk -eq 'HK_v7.ahk') { Check '⑧ X4 실행 파일 잠김 -> 먼저 바꾼 라이브러리를 되돌림' ($a9.out.Contains('되돌림: HK_lib.ahk')) $a9.out }
    Start-Sleep -Milliseconds 1100   # 백업 이름의 시각이 겹치지 않게 (겹쳐도 _2로 되지만 개수 확인을 쉽게)
}
$a9b = Run @('-Root', $r9)
Check '⑧ X4 잠금 푼 뒤 -> exit 0·두 파일 7.0.9' ($a9b.code -eq 0 -and ([IO.File]::ReadAllText((Join-Path $d9 'HK_lib.ahk'), $enc)).Contains('global HKLibVersion := "7.0.9"') -and ([IO.File]::ReadAllText((Join-Path $d9 'HK_v7.ahk'), $enc)).Contains('"7.0.9"')) $a9b.out
# ⑤ -Line 대조 (배포본 줄 글자 = 원본 줄의 코드 부분)
function LineCheck([string]$label, [string[]]$extra, [string]$depFile, [string]$srcFile) {
    $dl = [IO.File]::ReadAllText($depFile, $enc) -split "`n"
    $sl = [IO.File]::ReadAllText($srcFile, $enc) -split "`n"
    $ok = 0; $bad = @()
    $ns = @(1, 2, 50, [int]($dl.Count / 3), [int]($dl.Count / 2), ($dl.Count - 1))
    foreach ($n in $ns) {
        $a = Run (@('-Root', $r1, '-Line', "$n") + $extra)
        $m = [regex]::Match($a.out, '배포본 (\d+)줄 = 원본 (\d+)줄')
        if (-not $m.Success) { $bad += "$n(결과 없음)"; continue }
        $o = [int]$m.Groups[2].Value
        $code = $dl[$n - 1]
        $orig = $sl[$o - 1].Trim()
        if ($orig.StartsWith($code) -or ($code -eq '#Include %A_ScriptDir%\HK_lib.ahk' -and $orig -eq '#Include %A_ScriptDir%\hk_lib_v7.ahk')) { $ok++ } else { $bad += "$n->$o" }
        if ($a.out.Contains('낡음')) { $bad += "$n(낡음 경고)" }
    }
    Check ("⑤ $label 6곳 대조") ($bad.Count -eq 0 -and $ok -eq 6) (($bad -join ', ') + " / 맞음 $ok")
}
LineCheck '-Line (실행 파일)' @() (Join-Path $dep 'HK_v7.ahk') (Join-Path $r1 'salesforce_auto_v7.ahk')
LineCheck '-Line -Lib' @('-Lib') (Join-Path $dep 'HK_lib.ahk') (Join-Path $r1 'hk_lib_v7.ahk')
# #Include 줄 자체
$incN = ([IO.File]::ReadAllText((Join-Path $dep 'HK_v7.ahk'), $enc) -split "`n").IndexOf('#Include %A_ScriptDir%\HK_lib.ahk') + 1
$ai = Run @('-Root', $r1, '-Line', "$incN")
Check '⑤ #Include 줄 -Line (낡음 경고 없음)' ($ai.out.Contains('#Include %A_ScriptDir%\hk_lib_v7.ahk') -and -not $ai.out.Contains('낡음')) $ai.out
# -From (옛 원본)
$old = Join-Path $base 'old_lib.ahk'
Copy-Item (Join-Path $r1 'hk_lib_v7.ahk') $old
$af = Run @('-Root', $r1, '-Line', '10', '-Lib', '-From', $old)
Check '-From -Lib' ($af.code -eq 0 -and $af.out.Contains('-From 옛 원본') -and $af.out.Contains('원본: old_lib.ahk')) $af.out
$an = Run @('-Root', $r1, '-From', $old)
Check '-From만 -> exit 1' ($an.code -eq 1)
# ⑥ -V6 만들기 + -V6 -Line
$a7 = Run @('-Root', $r1, '-V6')
Check '⑥ -V6 만들기 exit 0' ($a7.code -eq 0 -and (Test-Path (Join-Path $dep 'HK.ahk')) -and $a7.out.Contains('문법 검사: 통과')) $a7.out
$a7b = Run @('-Root', $r1, '-V6')
Check '⑥ -V6 다시 -> 백업 HK_v6.3.0_시각' (($a7b.code -eq 0) -and (@(Get-ChildItem (Join-Path $dep '백업') -File | Where-Object { $_.Name -match '^HK_v6\.\d+\.\d+_\d{8}_\d{6}\.ahk$' }).Count -eq 1)) $a7b.out
LineCheck '-V6 -Line' @('-V6') (Join-Path $dep 'HK.ahk') (Join-Path $r1 'salesforce_auto_v6.ahk')
$a8 = Run @('-Root', $r1, '-V6', '-Lib')
Check '-V6 -Lib 함께 -> exit 1' ($a8.code -eq 1)
"t9_deploy: 통과 $($script:pass) / 실패 $($script:fail)"
exit $script:fail

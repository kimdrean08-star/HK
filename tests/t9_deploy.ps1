# [9단계 시험] IMPL\배포본_만들기.ps1을 시험 폴더(-Root)로만 돌림 - 저장소 배포\ 폴더는 건드리지 않음
#  ① v7 만들기 ② 다시 만들기 -> 백업 2개 ③ #Include 2줄 원본 -> 멈춤 ④ 전역 겹침 원본 -> 멈춤 ⑤ -Line·-Line -Lib·-V6 -Line 글자 대조 ⑥ -V6 만들기
#  + 판 다름 -> 멈춤 / -From / 백업 실패(백업 폴더 자리에 같은 이름 파일) -> 바꾸지 않음·검사 폴더 지움
#  + 점검 고침(2026-10-24): ⑦ X3 이름 어긋남 경고를 창 없이 표준 출력으로 ⑧ X4 바꾸기 실패(배포 파일 잠김) -> 되돌림
#  + 실사용판(2026-11-02 사용자 요청): ⑨ 기본 실행이 배포\실사용\HK.ahk·HK_lib.ahk도 만듦(기계 검사·문법 검사 통과, 로그 쓰기 없음, 라이브러리는 전체판과 같음)
#    ⑩ 표시를 더해도 전체판 결과는 같고 실사용판만 바뀜 ⑪ 표시 잘못(구역 안 닫힘·모르는 표시) -> 멈춤 ⑫ 기계 검사 실패(로그 파일 쓰기) -> 멈춤
#    ⑬ 실사용판만 문법 경고(대신 줄이 없는 이름을 씀) -> 멈춤·원본 줄 안내 / ② 백업 4개 / ⑧ 실사용\HK_lib.ahk·HK.ahk 잠김 -> 앞 파일 되돌림
#  + 실사용판 점검 고침(2026-11-02): ⑬-0 전체판에 실사용판 글 없음 ⑭ 표시를 지운 원본(-NoLite)으로 만든 전체판 = r1 전체판(바이트)
#    ⑪ 표시 잘못 경우 보탬(겹친 구역·빈 대신/넣기·구역 안 표시·구역 여는 줄·표시 아닌 곳의 글자·라이브러리 표시)
#    ⑫ 기계 검사 경우 보탬(뺀 이름 '.kept'·'.Snap(' / 머리 줄·이어 쓰기 줄 구조 / IniWrite·IniDelete 대상·FileSetAttrib / 라이브러리 안내 글 / 진단 이름)
#    ⑫-2 대신·넣기 global 겹침 ⑮ -Line -Lite ⑯ 처음 만든 배포\실사용 + 바꾸기 실패 -> 빈 폴더 지움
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
# ⑨ 실사용판 (2026-11-02): 같은 실행에서 배포\실사용\ 두 파일 / 로그·오류 파일 쓰기 없음 / 라이브러리는 전체판과 같음 / 시작 툴팁 '실사용 준비'
$lite = Join-Path $dep '실사용'
Check '⑨ 실사용판 두 파일 생김' ((Test-Path (Join-Path $lite 'HK.ahk')) -and (Test-Path (Join-Path $lite 'HK_lib.ahk')))
$lk1 = [IO.File]::ReadAllText((Join-Path $lite 'HK.ahk'), $enc)
$ll1 = [IO.File]::ReadAllText((Join-Path $lite 'HK_lib.ahk'), $enc)
Check '⑨ 기계 검사·실사용판 문법 검사 줄' ($a.out.Contains('실사용판 기계 검사: 통과') -and $a.out.Contains('문법 검사: 통과 (실사용판'))
Check '⑨ #Include HK_lib.ahk 1줄 / #Warn 없음' (([regex]::Matches($lk1, '(?m)^#Include %A_ScriptDir%\\HK_lib\.ahk$')).Count -eq 1 -and -not $lk1.Contains('hk_lib_v7') -and -not $lk1.Contains('#Warn'))
Check '⑨ 파일 쓰기·logs·오류 파일 없음' (-not ($lk1 -match '(?<![\w.])(FileOpen|FileAppend|FileDelete|DirCreate)\(') -and -not $lk1.Contains('\logs') -and -not $lk1.Contains('WriteErrorFile') -and -not $lk1.Contains('(로그 확인)'))
Check '⑨ Log 몸통 빔' ($lk1.Contains("`nLog(msg, rawTail := `"`") {`n}`n"))
Check '⑨ 시작 툴팁 실사용 준비 / 판 줄 같음' ($lk1.Contains('" 실사용 준비" hudOffNote, 3000, , false)') -and ($lk1 -match ('(?m)^global ScriptVersion\s*:=\s*"' + [regex]::Escape($sv) + '"')))
Check '⑨ 실사용 라이브러리 = 전체판 라이브러리' ($ll1 -ceq [IO.File]::ReadAllText((Join-Path $dep 'HK_lib.ahk'), $enc))
Check '⑨ 실사용판 실행 파일이 더 짧음' ($lk1.Length -lt $hk.Length) ("{0} / {1}" -f $lk1.Length, $hk.Length)
# ② 다시 만들기 -> 백업 4개 (판·시각 이름 / 실사용판은 '실사용_' 접두)
Start-Sleep -Seconds 1
$a2 = Run @('-Root', $r1)
$bk = @(Get-ChildItem (Join-Path $dep '백업') -File | ForEach-Object { $_.Name })
Check '② 다시 만들기 exit 0' ($a2.code -eq 0) $a2.out
Check "② 백업 4개 (HK_v7_v$($sv)_시각 / HK_lib_v$($lv)_시각 / 실사용_HK_v$($sv)_시각 / 실사용_HK_lib_v$($lv)_시각)" ($bk.Count -eq 4 -and ($bk -match ('^HK_v7_v' + [regex]::Escape($sv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1 -and ($bk -match ('^HK_lib_v' + [regex]::Escape($lv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1 -and ($bk -match ('^실사용_HK_v' + [regex]::Escape($sv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1 -and ($bk -match ('^실사용_HK_lib_v' + [regex]::Escape($lv) + '_\d{8}_\d{6}\.ahk$')).Count -eq 1) ($bk -join ', ')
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
$t4b = [IO.File]::ReadAllText($e4b, $enc).Replace("global HudIniFile ", "global IsConfirming := false`nglobal HudIniFile ")
[IO.File]::WriteAllText($e4b, $t4b, $enc)
$a4b = Run @('-Root', $r4b)
Check '④-2 한 파일 안 전역 두 번 -> exit 1·IsConfirming 이름' ($a4b.code -eq 1 -and $a4b.out.Contains('IsConfirming') -and $a4b.out.Contains('두 번') -and -not (Test-Path (Join-Path $r4b '배포\HK_v7.ahk'))) $a4b.out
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
$beforeL = [IO.File]::ReadAllText((Join-Path $r6 '배포\실사용\HK.ahk'), $enc)
$e6 = Join-Path $r6 'salesforce_auto_v7.ahk'
[IO.File]::WriteAllText($e6, [regex]::Replace([IO.File]::ReadAllText($e6, $enc), '(?m)^(global ScriptVersion\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
[IO.File]::WriteAllText((Join-Path $r6 '배포\백업'), 'x', $enc)
$chkN0 = ChkCount
$a6 = Run @('-Root', $r6)
$after = [IO.File]::ReadAllText((Join-Path $r6 '배포\HK_v7.ahk'), $enc)
Check '백업 실패 -> exit 1·배포본 그대로' ($a6.code -eq 1 -and $a6.out.Contains('백업 실패') -and $before -ceq $after) $a6.out
Check '백업 실패 -> 실사용판도 그대로' ($beforeL -ceq [IO.File]::ReadAllText((Join-Path $r6 '배포\실사용\HK.ahk'), $enc))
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
# ⑩ 표시를 더해도 전체판 결과는 같음 (표시는 주석) / 실사용판만 바뀜 - BeginMacro의 시작 로그 줄 빼기 + 넣기 한 줄
$r10 = NewRoot 'r10'
$e10 = Join-Path $r10 'salesforce_auto_v7.ahk'
$t10 = [IO.File]::ReadAllText($e10, $enc)
$runLine = '    Log("RUN  [" name "] 시작")' + "`n" + '}' + "`n"   # (0.6.0 전반 점검 A1: BeginMacro 끝의 LoadOptions()를 뺌 - 시작 로그 줄 바로 뒤가 '}')
Check '⑩ 준비: BeginMacro 시작 로그 줄 1곳' (([regex]::Matches($t10, [regex]::Escape($runLine))).Count -eq 1)
$t10 = $t10.Replace($runLine, '    Log("RUN  [" name "] 시작")   ;@실사용 빼기 - t9' + "`n" + '    ;@실사용 넣기: Log("t9 넣기")' + "`n" + '}' + "`n")
[IO.File]::WriteAllText($e10, $t10, $enc)
$a10 = Run @('-Root', $r10)
$f10 = [IO.File]::ReadAllText((Join-Path $r10 '배포\HK_v7.ahk'), $enc)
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
Check "⑭ 표시 지운 원본($nMark 곳) -NoLite -> exit 0·전체판 바이트 같음·실사용판 안 만듦" ($a14.code -eq 0 -and $nMark -gt 50 -and -not $t14.Contains(';@실사용') -and ([IO.File]::ReadAllText((Join-Path $r14 '배포\HK_v7.ahk'), $enc)) -ceq $hk -and $a14.out.Contains('-NoLite') -and -not (Test-Path (Join-Path $r14 '배포\실사용'))) $a14.out
$a14b = Run @('-Root', $r14)
Check '⑭ 표시 지운 원본으로 기본 실행 -> 실사용판 기계 검사 실패 (뺄 곳이 남음)' ($a14b.code -eq 1 -and $a14b.out.Contains('실사용판 기계 검사: 실패')) $a14b.out
# ⑪ 표시 잘못 -> 멈춤 (두 판 모두 만들지 않음) - 점검 deploy-7·deploy-8·gap-2 경우 보탬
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
        @{ n = 'r11l'; add = "`nglobal HkT9L := 1   ;@실사용 빼기`n"; want = '라이브러리에는 쓰지 않음'; lib = $true })) {
    $rb = NewRoot $bc.n
    [IO.File]::AppendAllText((Join-Path $rb $(if ($bc.lib) { 'hk_lib_v7.ahk' } else { 'salesforce_auto_v7.ahk' })), $bc.add, $enc)
    $ab = Run @('-Root', $rb)
    Check ("⑪ 표시 잘못({0}) -> exit 1·안 만듦" -f $bc.want) ($ab.code -eq 1 -and $ab.out.Contains($bc.want) -and -not (Test-Path (Join-Path $rb '배포\HK_v7.ahk')) -and -not (Test-Path (Join-Path $rb '배포\실사용'))) $ab.out
}
# ⑫ 실사용판 기계 검사 -> 멈춤 (전체판도 만들지 않음 - 두 판은 한 묶음) / 경우마다 걸린 까닭 글
foreach ($bc in @(
        @{ n = 'r12'; add = "`nHkT9LogProbe() {`n    FileAppend(`"x`", A_ScriptDir `"\logs\t9.log`")`n}`n"; want = @('(파일 쓰기)', "(logs 폴더·'.log' 파일 이름)") },
        @{ n = 'r12b'; add = "`nHkT9KeptProbe() => FlowScan.kept`nHkT9SnapProbe(x) => FlowScan.Snap(`"a`", x)`n"; want = @("뺀 이름 'kept'", "뺀 이름 'Snap'") },
        @{ n = 'r12c'; add = "`nHkT9IfProbe(x) {`n    if (x)`n        Log(`"a`")   ;@실사용 빼기`n    return 1`n}`n"; want = @('중괄호 없는 머리 줄 바로 아래') },
        @{ n = 'r12d'; add = "`nHkT9ContProbe() {`n    s := `"a`"   ;@실사용 빼기`n        . `"b`"`n    return s`n}`n"; want = @('이어 쓰기 줄 바로 앞 줄') },
        @{ n = 'r12e'; add = "`nHkT9IniProbe() {`n    IniWrite(`"1`", A_ScriptDir `"\x.ini`", `"A`", `"B`")`n    IniDelete(A_ScriptDir `"\x.ini`", `"A`")`n    FileSetAttrib(`"+R`", A_ScriptDir `"\x.txt`")`n    IniWrite(Format(`"{}`", 1), HudIniFile, `"HUD`", `"X`")`n}`n"; want = @('(파일 쓰기 (IniWrite는 HudIniFile만))', '(파일 쓰기 (IniDelete는 HudIniFile만))', '(파일 쓰기): FileSetAttrib') ; not = 'IniWrite(Format' },
        @{ n = 'r12f'; add = "`nHkT9LibTip() => MsgBox(`"(로그 확인)`")`n"; want = @('HK_lib.ahk', '(로그·오류 파일 안내 글)'); lib = $true },
        @{ n = 'r12g'; add = "`nHkT9DiagProbe() => UIAHelper.DumpEls(0)`n"; want = @('(라이브러리 진단 이름)') })) {
    $rb = NewRoot $bc.n
    [IO.File]::AppendAllText((Join-Path $rb $(if ($bc.lib) { 'hk_lib_v7.ahk' } else { 'salesforce_auto_v7.ahk' })), $bc.add, $enc)
    $ab = Run @('-Root', $rb)
    $miss = @($bc.want | Where-Object { -not $ab.out.Contains($_) })
    $wrong = ($bc.ContainsKey('not') -and ($ab.out -split "`n" | Where-Object { $_.Contains($bc.not) }).Count -gt 0)
    Check ("⑫ 기계 검사({0}) -> exit 1·까닭 글·안 만듦" -f ($bc.want -join ' / ')) ($ab.code -eq 1 -and $ab.out.Contains('실사용판 기계 검사: 실패') -and $miss.Count -eq 0 -and -not $wrong -and -not (Test-Path (Join-Path $rb '배포\HK_v7.ahk'))) ("없는 글: " + ($miss -join ', ') + " / " + $ab.out)
}
# ⑫-2 (점검 deploy-4): '대신:'·'넣기:'로 만든 맨 앞 global -> 실사용판 줄로 다시 본 겹침 검사에서 멈춤
foreach ($bc in @(@{ n = 'r12h'; add = "`n;@실사용 넣기: global WaitScale := 2.0`n"; want = "실사용판 두 파일 맨 앞 'global 이름 :=' 겹침" }, @{ n = 'r12i'; add = "`nglobal HkT9G := 1   ;@실사용 대신: global HudIniFile := `"`"`n"; want = "실사용판 한 파일 안 맨 앞 'global 이름 :=' 두 번" })) {
    $rb = NewRoot $bc.n
    [IO.File]::AppendAllText((Join-Path $rb 'salesforce_auto_v7.ahk'), $bc.add, $enc)
    $ab = Run @('-Root', $rb)
    Check ("⑫-2 {0} -> exit 1·안 만듦" -f $bc.want) ($ab.code -eq 1 -and $ab.out.Contains($bc.want) -and -not (Test-Path (Join-Path $rb '배포\HK_v7.ahk'))) $ab.out
}
# ⑬ 실사용판만 문법 경고 (표시로 뺀 전역을 다른 곳이 씀) -> 멈춤·원본 줄 안내·배포본 없음·전체판 검사 폴더는 지움
$r13 = NewRoot 'r13'
$e13 = Join-Path $r13 'salesforce_auto_v7.ahk'
$n13 = ([IO.File]::ReadAllText($e13, $enc) -split "`n").Count   # 덧붙일 함수 줄 번호 계산용
#  (2026-11-02 점검 뒤: 뺀 전역을 쓰는 경우는 이제 기계 검사 ①이 먼저 잡음 -> 대신 줄이 정의 없는 이름을 쓰는 경우로 문법 검사 길을 봄)
[IO.File]::AppendAllText($e13, "`nglobal HkT9LiteVar := 1   ;@실사용 대신: global HkT9LiteVar := HkT9NoSuchVar`n", $enc)
$chkN0 = ChkCount
$a13 = Run @('-Root', $r13)
$km13 = [regex]::Match($a13.out, '검사 사본은 (\S+) - ')
$on13 = [regex]::Match($a13.out, '원본 줄: HK\.ahk \d+줄 = 원본 (\d+)줄')
Check '⑬ 실사용판 문법 경고 -> exit 1·이름·원본 줄 안내(덧붙인 대신 줄)·배포본 없음' ($a13.code -eq 1 -and $a13.out.Contains('문법 검사: 실사용판 실패') -and $a13.out.Contains('HkT9NoSuchVar') -and $on13.Success -and [int]$on13.Groups[1].Value -eq $n13 + 1 -and $a13.out.Contains('문법 검사: 통과 (HK.ahk + HK_lib.ahk)') -and -not (Test-Path (Join-Path $r13 '배포\HK_v7.ahk'))) ("n13=$n13 / " + $a13.out)
Check '⑬ 남긴 검사 폴더는 실사용판 것 하나 (전체판 것은 지움)' ($km13.Success -and $km13.Groups[1].Value.EndsWith('_실사용') -and (ChkCount) -eq ($chkN0 + 1)) ("전 $chkN0 / 뒤 " + (ChkCount))
if ($km13.Success -and (Split-Path -Leaf $km13.Groups[1].Value) -like 'hk_v7_check_*') { Remove-Item -LiteralPath $km13.Groups[1].Value -Recurse -Force -ErrorAction SilentlyContinue }
# ⑧ X4: 바꾸기 실패 -> 되돌림 (다른 프로세스가 배포 파일을 '읽기 같이 쓰기'로 열어 둠 - 백업 읽기는 되고 바꾸기는 안 됨)
$r9 = NewRoot 'r9'
$null = Run @('-Root', $r9)
$d9 = Join-Path $r9 '배포'
foreach ($f in @('salesforce_auto_v7.ahk', 'hk_lib_v7.ahk')) {
    $p9 = Join-Path $r9 $f
    [IO.File]::WriteAllText($p9, [regex]::Replace([IO.File]::ReadAllText($p9, $enc), '(?m)^(global (?:ScriptVersion|HKLibWant|HKLibVersion)\s*:=\s*)"[^"]+"', '${1}"7.0.9"'), $enc)
}
$four = @('HK_lib.ahk', 'HK_v7.ahk', '실사용\HK_lib.ahk', '실사용\HK.ahk')   # 바꾸는 차례 (2026-11-02 실사용판 - 네 파일 한 묶음)
$before9 = @{}; foreach ($f in $four) { $before9[$f] = [IO.File]::ReadAllText((Join-Path $d9 $f), $enc) }
foreach ($lk in @('HK_lib.ahk', 'HK_v7.ahk', '실사용\HK_lib.ahk', '실사용\HK.ahk')) {
    $chkN0 = ChkCount
    $fs = [IO.File]::Open((Join-Path $d9 $lk), 'Open', 'Read', 'Read')
    try { $a9 = Run @('-Root', $r9) } finally { $fs.Close() }
    $same = @($four | Where-Object { [IO.File]::ReadAllText((Join-Path $d9 $_), $enc) -cne $before9[$_] })
    $news = @(Get-ChildItem $d9 -File -Recurse -Filter '*.new')
    Check "⑧ X4 $lk 잠김 -> exit 1·네 파일 그대로·.new 없음·검사 폴더 지움" ($a9.code -eq 1 -and $a9.out.Contains('바꾸기 실패') -and $same.Count -eq 0 -and $news.Count -eq 0 -and (ChkCount) -eq $chkN0) ("바뀐 파일: " + ($same -join ', ') + " / " + $a9.out)
    if ($lk -eq 'HK_v7.ahk') { Check '⑧ X4 실행 파일 잠김 -> 먼저 바꾼 라이브러리를 되돌림' ($a9.out.Contains('되돌림: HK_lib.ahk')) $a9.out }
    if ($lk -eq '실사용\HK_lib.ahk') { Check '⑧ X4 실사용판 라이브러리 잠김 -> 앞 두 파일 되돌림 (실사용판 파일은 안 바뀜)' ($a9.out.Contains('되돌림: HK_lib.ahk') -and $a9.out.Contains('되돌림: HK_v7.ahk') -and -not $a9.out.Contains('되돌림: 실사용')) $a9.out }
    if ($lk -eq '실사용\HK.ahk') { Check '⑧ X4 실사용판 실행 파일 잠김 -> 앞 세 파일 되돌림' ($a9.out.Contains('되돌림: HK_lib.ahk') -and $a9.out.Contains('되돌림: HK_v7.ahk') -and $a9.out.Contains('되돌림: 실사용\HK_lib.ahk')) $a9.out }
    Start-Sleep -Milliseconds 1100   # 백업 이름의 시각이 겹치지 않게 (겹쳐도 _2로 되지만 개수 확인을 쉽게)
}
$a9b = Run @('-Root', $r9)
Check '⑧ X4 잠금 푼 뒤 -> exit 0·네 파일 7.0.9' ($a9b.code -eq 0 -and ([IO.File]::ReadAllText((Join-Path $d9 'HK_lib.ahk'), $enc)).Contains('global HKLibVersion := "7.0.9"') -and ([IO.File]::ReadAllText((Join-Path $d9 'HK_v7.ahk'), $enc)).Contains('"7.0.9"') -and ([IO.File]::ReadAllText((Join-Path $d9 '실사용\HK_lib.ahk'), $enc)).Contains('global HKLibVersion := "7.0.9"') -and ([IO.File]::ReadAllText((Join-Path $d9 '실사용\HK.ahk'), $enc)).Contains('"7.0.9"')) $a9b.out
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
        if ($orig.StartsWith($code.Trim()) -or ($code -eq '#Include %A_ScriptDir%\HK_lib.ahk' -and $orig -eq '#Include %A_ScriptDir%\hk_lib_v7.ahk') -or $orig.Contains(';@실사용 대신: ' + $code) -or $orig.Contains(';@실사용 넣기: ' + $code)) { $ok++ } else { $bad += "$n->$o" }
        if ($a.out.Contains('낡음')) { $bad += "$n(낡음 경고)" }
    }
    Check ("⑤ $label $($ns.Count)곳 대조") ($bad.Count -eq 0 -and $ok -eq $ns.Count) (($bad -join ', ') + " / 맞음 $ok")
}
LineCheck '-Line (실행 파일)' @() (Join-Path $dep 'HK_v7.ahk') (Join-Path $r1 'salesforce_auto_v7.ahk')
LineCheck '-Line -Lib' @('-Lib') (Join-Path $dep 'HK_lib.ahk') (Join-Path $r1 'hk_lib_v7.ahk')
# ⑮ -Line -Lite (실사용판 오류 창 줄 -> 원본 줄): 6곳 + 넣기 줄(StepLogOn := false)·대신 줄(시작 툴팁)
$liteLines = [IO.File]::ReadAllText((Join-Path $lite 'HK.ahk'), $enc) -split "`n"
$addN = [Array]::IndexOf($liteLines, 'StepLogOn := false') + 1
$swapN = [Array]::FindIndex($liteLines, [Predicate[string]]{ param($x) $x.Contains('실사용 준비') }) + 1
LineCheck '-Line -Lite (실사용판 실행 파일)' @('-Lite') (Join-Path $lite 'HK.ahk') (Join-Path $r1 'salesforce_auto_v7.ahk') @($addN, $swapN)
LineCheck '-Line -Lite -Lib' @('-Lite', '-Lib') (Join-Path $lite 'HK_lib.ahk') (Join-Path $r1 'hk_lib_v7.ahk')
$aL = Run @('-Root', $r1, '-Line', "$addN", '-Lite')
Check '⑮ 넣기 줄 -> 표시 줄 안내·실사용판 기준' ($addN -gt 0 -and $swapN -gt 0 -and $aL.out.Contains('실사용판 표시 줄') -and $aL.out.Contains('실사용판 기준') -and $aL.out.Contains('기준: 실사용판')) $aL.out
$aL2 = Run @('-Root', $r1, '-Lite')
$aL3 = Run @('-Root', $r1, '-Line', '10', '-Lite', '-V6')
Check '⑮ -Lite만·-Lite -V6 -> exit 1' ($aL2.code -eq 1 -and $aL3.code -eq 1) ($aL2.out + ' / ' + $aL3.out)
# ⑯ (점검 deploy-5): 배포\실사용이 없던 때 바꾸기가 실패하면 처음 만든 빈 폴더를 지움
$r16 = NewRoot 'r16'
$null = Run @('-Root', $r16)
$d16 = Join-Path $r16 '배포'
Remove-Item -LiteralPath (Join-Path $d16 '실사용') -Recurse -Force
$exe16B = [IO.File]::ReadAllText((Join-Path $d16 'HK_v7.ahk'), $enc)
$fs = [IO.File]::Open((Join-Path $d16 'HK_v7.ahk'), 'Open', 'Read', 'Read')
try { $a16 = Run @('-Root', $r16) } finally { $fs.Close() }
Check '⑯ 처음 만든 배포\실사용 + 바꾸기 실패 -> exit 1·빈 폴더 지움·전체판 그대로' ($a16.code -eq 1 -and $a16.out.Contains('지움(이번에 처음 만든 빈 폴더): 실사용') -and -not (Test-Path (Join-Path $d16 '실사용')) -and ([IO.File]::ReadAllText((Join-Path $d16 'HK_v7.ahk'), $enc)) -ceq $exe16B) $a16.out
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

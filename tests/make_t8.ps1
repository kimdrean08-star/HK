# [인코딩 점검 흉내 실행] 0.8.0 (한 파일 - 사용자 2026-11-09 '하나로 합치기'): tests\생성\t8\<경우>\HK.ahk 를 만들고 돌림 (창 없음 - MsgBox는 FakeMsg로)
#  - 0.7.0까지는 배포본 흉내(HK.ahk + #Include HK_lib.ahk)로 판 확인(same/low/high/none)·라이브러리 인코딩 점검을 봄
#    -> 0.8.0에서 판 확인이 없어져 그 경우를 빼고, 원본 맨 위 [파일 인코딩 점검] 블록 하나를 봄 (원문은 git v0.7.0의 이 파일)
#  - 점검 블록은 원본에서 떼어 옴 (줄 맨 앞 'if (Ord("한") != 0xD55C) {' ~ 닫는 '}' - 원본에 정확히 1곳이어야 함: 0.8.0에 라이브러리 쪽 점검을 뺌)
#    + KStr(라이브러리 구역 L1)을 블록 뒤에 둠 (원본처럼 점검이 KStr 정의보다 위 - 함수는 불러올 때 이미 있음)
#  - 경우: utf8     = 블록 + KStr을 UTF-8로 -> 점검을 지나 'PASS-ENC' (안내창 없음)
#          encsmall = 같은 글을 CP949로 -> 깨진 글자 문법 오류보다 먼저 점검이 걸려 '파일 인코딩 오류'·파일 이름 안내 뒤 끝남
#          enc      = 원본 전체를 CP949로 -> /validate만 (실행하지 않음 - 본 스크립트): 깨진 글자가 문법 오류를 먼저 냄 (0.7.0 라이브러리 enc 경우와 같은 결과)
#                     (검사 사본 끝에 '#Warn VarUnset, StdOut'·'#Warn Unreachable, StdOut' - 경고가 나도 창 대신 출력으로)
#  - 시험 글은 점검 블록 밖에서 ASCII만 씀 (CP949로 저장해도 깨지지 않게)
$I = Split-Path $PSScriptRoot -Parent
$enc = [Text.UTF8Encoding]::new($false)
$src = Join-Path $I 'salesforce_auto_v7.ahk'
$srcText = [IO.File]::ReadAllText($src, $enc)
$exeLines = $srcText -split "`n"
$starts = @(for ($k = 0; $k -lt $exeLines.Count; $k++) { if ($exeLines[$k] -like 'if (Ord("한") != 0xD55C) {*') { $k } })   # ($i는 쓰지 않음 - 변수 이름은 대소문자를 가리지 않아 $I(폴더)를 덮음)
if ($starts.Count -ne 1) { "인코딩 점검 블록이 $($starts.Count)곳 (1곳이어야 함)"; exit 1 }
$s = $starts[0]; $e = $s; while ($e -lt $exeLines.Count -and $exeLines[$e] -ne '}') { $e++ }
$block = ($exeLines[$s..$e] -join "`n").Replace('MsgBox(KStr(', 'FakeMsg(KStr(')
if (-not $block.Contains('FakeMsg(KStr(')) { "점검 블록에 MsgBox(KStr( 없음"; exit 1 }
$ks = [regex]::Match($srcText, '(?ms)^KStr\(hex\) \{.*?^\}').Value
if ($ks -eq '') { "KStr 없음"; exit 1 }
$head = @'
#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line "`n", "*", "UTF-8"), ExitApp(1)))
FakeMsg(text, title := "", opt := "") => FileAppend("MSG[" title "] " StrReplace(text, "`n", " / ") "`n", "*", "UTF-8")
'@
$body = $head + "`n" + $block + "`nFileAppend(`"PASS-ENC``n`", `"*`", `"UTF-8`")`nExitApp(0)`n" + $ks + "`n"
$root = Join-Path $PSScriptRoot '생성\t8'   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$bad = 0
foreach ($c in 'utf8', 'encsmall') {
    $d = Join-Path $root $c
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    $f = Join-Path $d 'HK.ahk'
    if ($c -eq 'encsmall') { [IO.File]::WriteAllText($f, $body, [Text.Encoding]::GetEncoding(949)) } else { [IO.File]::WriteAllText($f, $body, $enc) }
    "===== $c"
    $o = @(& (Join-Path $I 'tools\run_test.ps1') -Test $f -TimeoutSec 30 | Where-Object { $_ -notmatch '^exit=0$' } | ForEach-Object { "$_" })
    $o
    $txt = $o -join "`n"
    $ok = ($txt -match '(?m)^run exit=0$') -and ($txt -notmatch '(?m)^ERR ')
    if ($c -eq 'utf8') { $ok = $ok -and $txt.Contains('PASS-ENC') -and ($txt -notmatch 'MSG\[') }
    else { $ok = $ok -and $txt.Contains('파일 인코딩 오류') -and $txt.Contains('HK.ahk') -and -not $txt.Contains('PASS-ENC') }
    if (-not $ok) { "  ! 기대와 다름 ($c)"; $bad++ }
}
# enc: 원본 전체 CP949 -> /validate 실패여야 함 (실행하지 않음)
$d = Join-Path $root 'enc'
New-Item -ItemType Directory -Force -Path $d | Out-Null
$f = Join-Path $d 'HK.ahk'
[IO.File]::WriteAllText($f, $srcText + "#Warn VarUnset, StdOut`n#Warn Unreachable, StdOut`n", [Text.Encoding]::GetEncoding(949))
"===== enc (원본 전체 CP949 - /validate만)"
$o = @(& (Join-Path $I 'tools\validate.ps1') -Exe $f -TimeoutSec 30 | ForEach-Object { "$_" })
$vcode = $LASTEXITCODE
$o | Select-Object -First 3
if ($null -eq $vcode -or $vcode -eq 0 -or $vcode -eq 98 -or $vcode -eq 99) { "  ! 기대와 다름 (enc): validate exit=$vcode - 깨진 글자 문법 오류를 기대함 (98 파일 없음·99 시간 초과)"; $bad++ } else { "validate 실패 (기대대로 - exit=$vcode)" }
if ($bad) { "make_t8: 인코딩 점검 경우 기대와 다름 $bad개"; exit 1 }
"make_t8: 인코딩 점검 경우 3개 모두 기대대로 (0.8.0 한 파일)"
exit 0

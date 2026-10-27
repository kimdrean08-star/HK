# [8단계 판 확인·인코딩 점검 흉내 실행] tests\t8\<경우>\ 에 라이브러리 사본(HK_lib.ahk)과 시험 실행 파일을 만들고 돌림 (창 없음 - MsgBox는 FakeMsg로)
#  - 경우: same(원본 라이브러리 판) / low(6.9.9) / high(99.0.0) / none(HKLibVersion 줄 없음) / enc(라이브러리를 CP949로 저장)
#    (7.1.0 2026-10-26: 판 번호를 원본 라이브러리에서 읽음 - 예전에는 7.0.0을 글자로 적어 라이브러리 판이 오르면 바꿔 끼우기가 빗나감)
#  - 판 확인 블록은 실제 실행 파일에서 떼어 옴 ('if (!IsSet(HKLibVersion)' ~ 닫는 '}')
#  - 머리의 빈 함수는 라이브러리 [약속] 이름 (7.5.0: Log·StopForBgClickFail·StopForFocusLost·ConfigNotice - Log가 없으면 내장 Log로 잡혀 불러오기 오류)
$I = Split-Path $PSScriptRoot -Parent
$enc = [Text.UTF8Encoding]::new($false)
$exeLines = [IO.File]::ReadAllLines((Join-Path $I 'salesforce_auto_v7.ahk'), $enc)
$s = [Array]::FindIndex($exeLines, [Predicate[string]]{ param($x) $x -like 'if (!IsSet(HKLibVersion)*' })
if ($s -lt 0) { "판 확인 블록 없음"; exit 1 }
$e = $s; while ($exeLines[$e] -ne '}') { $e++ }
$verBlock = ($exeLines[$s..$e] -join "`n").Replace('MsgBox(', 'FakeMsg(')
$libText = [IO.File]::ReadAllText((Join-Path $I 'hk_lib_v7.ahk'), $enc)
$verM = [regex]::Match($libText, '(?m)^global HKLibVersion := "([^"]+)"')
if (-not $verM.Success) { "라이브러리 판 줄 없음"; exit 1 }
$libVer = $verM.Groups[1].Value
$verLine = 'global HKLibVersion := "' + $libVer + '"'
$head = @'
#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line "`n", "*", "UTF-8"), ExitApp(1)))
FakeMsg(text, title := "", opt := "") => FileAppend("MSG[" title "] " StrReplace(text, "`n", " / ") "`n", "*", "UTF-8")
global ScriptVersion := "@VER@"
global HKLibWant     := "@VER@"
Log(msg, rawTail := "") {
}
StopForBgClickFail(target, why) {
}
StopForFocusLost(nowHwnd, beforeClick := false) {
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
    }
}
#Include %A_ScriptDir%\HK_lib.ahk
'@
$head = $head.Replace('@VER@', $libVer)
$cases = [ordered]@{ same = $libVer; low = '6.9.9'; high = '99.0.0'; none = ''; enc = $libVer; encsmall = $libVer }
$root = Join-Path $PSScriptRoot 't8'
foreach ($c in $cases.Keys) {
    $d = Join-Path $root $c
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    $lt = $libText.Replace('MsgBox(KStr(', 'FakeMsg(KStr(')
    if ($cases[$c] -eq '') { $lt = [regex]::Replace($lt, '(?m)^' + [regex]::Escape($verLine) + '.*$', '; (판 줄 없음 - 시험)') }
    else { $lt = $lt.Replace($verLine, 'global HKLibVersion := "' + $cases[$c] + '"') }
    if ($c -eq 'encsmall') {   # 머리(판·인코딩 점검·전역)와 KStr만 - 깨진 글자가 문법 오류를 내기 전에 점검이 도는지
        $ks = [regex]::Match($libText, '(?ms)^KStr\(hex\) \{.*?^\}').Value
        $hd = $lt.Substring(0, $lt.IndexOf('; ## [라이브러리 L1]'))
        $hd = $hd.Substring(0, $hd.LastIndexOf('; ####'))
        $lt = $hd + "`n" + $ks + "`n"
    }
    if ($c -like 'enc*') { [IO.File]::WriteAllText((Join-Path $d 'HK_lib.ahk'), $lt, [Text.Encoding]::GetEncoding(949)) }
    else { [IO.File]::WriteAllText((Join-Path $d 'HK_lib.ahk'), $lt, $enc) }
    $body = $head + "`n" + $verBlock + "`nFileAppend(`"통과 (판 같음)``n`", `"*`", `"UTF-8`")`nExitApp(0)`n"
    [IO.File]::WriteAllText((Join-Path $d 'HK.ahk'), $body, $enc)
    "===== $c"
    & (Join-Path $I 'tools\run_test.ps1') -Test (Join-Path $d 'HK.ahk') -TimeoutSec 30 | Where-Object { $_ -notmatch '^exit=0$' }
}

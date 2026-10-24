# [8단계 판 확인·인코딩 점검 흉내 실행] tests\t8\<경우>\ 에 라이브러리 사본(HK_lib.ahk)과 시험 실행 파일을 만들고 돌림 (창 없음 - MsgBox는 FakeMsg로)
#  - 경우: same(7.0.0) / low(6.9.9) / high(7.0.1) / none(HKLibVersion 줄 없음) / enc(라이브러리를 CP949로 저장)
#  - 판 확인 블록은 실제 실행 파일에서 떼어 옴 ('if (!IsSet(HKLibVersion)' ~ 닫는 '}')
$I = Split-Path $PSScriptRoot -Parent
$enc = [Text.UTF8Encoding]::new($false)
$exeLines = [IO.File]::ReadAllLines((Join-Path $I 'salesforce_auto_v7.ahk'), $enc)
$s = [Array]::FindIndex($exeLines, [Predicate[string]]{ param($x) $x -like 'if (!IsSet(HKLibVersion)*' })
if ($s -lt 0) { "판 확인 블록 없음"; exit 1 }
$e = $s; while ($exeLines[$e] -ne '}') { $e++ }
$verBlock = ($exeLines[$s..$e] -join "`n").Replace('MsgBox(', 'FakeMsg(')
$libText = [IO.File]::ReadAllText((Join-Path $I 'hk_lib_v7.ahk'), $enc)
$head = @'
#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " @" e.Line "`n", "*", "UTF-8"), ExitApp(1)))
FakeMsg(text, title := "", opt := "") => FileAppend("MSG[" title "] " StrReplace(text, "`n", " / ") "`n", "*", "UTF-8")
global ScriptVersion := "7.0.0"
global HKLibWant     := "7.0.0"
EmergencyStopMacro(cause := "") {
}
LoadOptions() {
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
    }
}
#Include %A_ScriptDir%\HK_lib.ahk
'@
$cases = [ordered]@{ same = '7.0.0'; low = '6.9.9'; high = '7.0.1'; none = ''; enc = '7.0.0'; encsmall = '7.0.0' }
$root = Join-Path $PSScriptRoot 't8'
foreach ($c in $cases.Keys) {
    $d = Join-Path $root $c
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    $lt = $libText.Replace('MsgBox(KStr(', 'FakeMsg(KStr(')
    if ($cases[$c] -eq '') { $lt = [regex]::Replace($lt, '(?m)^global HKLibVersion := "7\.0\.0".*$', '; (판 줄 없음 - 시험)') }
    else { $lt = $lt.Replace('global HKLibVersion := "7.0.0"', 'global HKLibVersion := "' + $cases[$c] + '"') }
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

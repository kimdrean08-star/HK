# [라이브러리 구역 떼기 + 스텁 검사] 0.8.0 (한 파일): 원본 salesforce_auto_v7.ahk의 [라이브러리 구역]을 그대로 떼어 tests\생성\uia_cache_blocks.ahk로 (uia_cache_test_v7.ahk가 #Include)
#  - 0.7.0까지는 시험이 라이브러리 파일 hk_lib_v7.ahk를 통째로 #Include 했음 -> 한 파일이 되어 본 파일을 불러오면 단축키·HUD가 시작되므로 구역만 뗌
#  - 구역 = 줄 맨 앞 '; ## [라이브러리 구역]' ~ '; ## [라이브러리 구역 끝]' (배포본_만들기.ps1과 같은 머리·끝 줄 - 각 정확히 1줄)
#    (구역 맨 위 코드(라이브러리 전역 초기값·GroupAdd)도 그대로 - 예전 #Include와 같음 / 구역이 부르는 Log 등 구역 밖 함수는 시험 파일의 빈 함수)
#  - [구역 스텁 검사] 0.8.0 점검 tooling-t1: 예전 tests\lib_stub_test.ahk를 구역 대상으로 옮김 (run_all '시험 파일 다시 만들기'의 한 항목)
#    · tests\생성\lib_stub_check.ahk = 구역이 부르는 구역 밖 이름 4개만 빈 함수(Log·StopForBgClickFail·StopForFocusLost·ConfigNotice.AddWarnings) + 구역 + '#Warn VarUnset, StdOut'
#    · tools\validate.ps1로 /validate - 'exit=0' 말고 출력이 한 줄이라도 있으면 exit 1 (구역이 위 4개 밖의 구역 밖 이름(함수·전역)을 새로 쓰기 시작함 - 구역을 떼어 쓰는 시험이 깨짐)
#    · Log는 꼭 인자 둘로 (없으면 AutoHotkey 내장 Log로 잡혀 불러오기 오류 - ahk-dev.md 함정)
#  - 크롬 비교 시험 자체는 run_all에 넣지 않음 (크롬이 필요 - 개발 PC에서 손으로: 이 스크립트 -> tools\run_test.ps1 -Test tests\uia_cache_test_v7.ahk)
$W = Split-Path $PSScriptRoot -Parent
$enc = [Text.UTF8Encoding]::new($false)
$lines = [IO.File]::ReadAllLines((Join-Path $W 'salesforce_auto_v7.ahk'), $enc)
$hs = @(); $he = @()
for ($k = 0; $k -lt $lines.Length; $k++) {
    if ($lines[$k].StartsWith('; ## [라이브러리 구역 끝]', [StringComparison]::Ordinal)) { $he += $k }
    elseif ($lines[$k].StartsWith('; ## [라이브러리 구역]', [StringComparison]::Ordinal)) { $hs += $k }
}
if ($hs.Count -ne 1 -or $he.Count -ne 1 -or $he[0] -le $hs[0]) { "라이브러리 구역 머리 줄 $($hs.Count)개·끝 줄 $($he.Count)개 (하나씩이어야 함)"; exit 1 }
$gen = Join-Path $PSScriptRoot '생성'   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
New-Item -ItemType Directory -Force -Path $gen | Out-Null
$out = Join-Path $gen 'uia_cache_blocks.ahk'
$body = @('; ---- make_uia_cache.ps1 이 salesforce_auto_v7.ahk [라이브러리 구역] ' + ($hs[0] + 1) + '~' + ($he[0] + 1) + '줄을 뗀 것 (' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ') ----') + $lines[$hs[0]..$he[0]]
[IO.File]::WriteAllText($out, ($body -join "`n") + "`n", $enc)
"라이브러리 구역 $($hs[0] + 1)~$($he[0] + 1)줄 -> $out"
# 구역 스텁 검사
$stub = @'
#NoTrayIcon
#SingleInstance Off
#Warn All, Off
#Warn VarUnset, StdOut          ; 구역 밖 이름(아래 4개 말고)을 쓰면 '값이 없는 변수' 경고가 출력됨
OnError((e, m) => (FileAppend("ERR " e.Message "`n", "*", "UTF-8"), ExitApp(1)))
; [구역 스텁 검사] make_uia_cache.ps1이 만듦 - 라이브러리 구역이 부르는 구역 밖 이름 4개만 빈 함수로 두고 구역을 불러옴 (/validate만, 실행하지 않음)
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
#Include %A_ScriptDir%\uia_cache_blocks.ahk
ExitApp(0)
'@
$chk = Join-Path $gen 'lib_stub_check.ahk'
[IO.File]::WriteAllText($chk, $stub.Replace("`r`n", "`n") + "`n", $enc)
$o = @(& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $W 'tools\validate.ps1') -Exe $chk 2>&1 | ForEach-Object { "$_" })
$code = $LASTEXITCODE
$extra = @($o | Where-Object { $_ -notmatch '^exit=0$' })
if ($code -ne 0 -or $extra.Count -gt 0) {
    $extra | Select-Object -First 8 | ForEach-Object { "  ! " + $_ }
    "make_uia_cache: 구역 스텁 검사 실패 - exit=$code, 출력 $($extra.Count)줄 (구역이 스텁 4개 밖의 구역 밖 이름을 씀)"
    exit 1
}
"make_uia_cache: 구역 스텁 검사 통과 (출력 0줄)"
exit 0

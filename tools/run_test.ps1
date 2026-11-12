# [흉내 실행 시험 돌리기] 시험 파일을 /validate 한 뒤 시간 제한을 두고 실행, 표준 출력·오류를 보여 줌
#  - 사용: powershell -File run_test.ps1 -Test <시험 .ahk> [-TimeoutSec 60]
#  - 시험 파일은 맨 앞에 #NoTrayIcon·#SingleInstance Off·#Warn All, Off·오류를 출력하고 끝내는 OnError를 넣어야 함 (창을 띄우지 않음 - #SingleInstance Off: 같은 파일이 두 번 돌아도 '바꿀까요?' 창이 뜨지 않게, 2026-11-12)
param(
    [Parameter(Mandatory = $true)][string]$Test,
    [int]$TimeoutSec = 60
)
$ahk = "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
$head = Get-Content $Test -TotalCount 6 -Encoding UTF8
if (-not ($head -match '^#NoTrayIcon') -or -not ($head -match '^#SingleInstance Off') -or -not ($head -match '^#Warn All, Off') -or -not ($head -match '^OnError\(')) { "시험 파일 머리 규칙 위반 (#NoTrayIcon·#SingleInstance Off·#Warn All, Off·OnError)"; exit 97 }
& (Join-Path $PSScriptRoot 'validate.ps1') -Exe $Test
if ($LASTEXITCODE -ne 0) { "validate 실패 -> 실행 안 함"; exit 96 }
$out = Join-Path $env:TEMP ("hkv7_out_" + [guid]::NewGuid().ToString("N") + ".txt")
$err = Join-Path $env:TEMP ("hkv7_err_" + [guid]::NewGuid().ToString("N") + ".txt")
$p = Start-Process -FilePath $ahk -ArgumentList '/ErrorStdOut=UTF-8', ('"' + $Test + '"') -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
$null = $p.Handle
if (-not $p.WaitForExit($TimeoutSec * 1000)) { Stop-Process -Id $p.Id -Force; "TIMEOUT" }
"run exit=" + $p.ExitCode
Get-Content $out -Encoding UTF8
$e = Get-Content $err -Encoding UTF8 -ErrorAction SilentlyContinue
if ($e) { "---- stderr ----"; $e }
Remove-Item $out, $err -ErrorAction SilentlyContinue
exit $p.ExitCode

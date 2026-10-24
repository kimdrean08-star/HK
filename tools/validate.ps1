# [문법 검사] AutoHotkey /validate (ahk-dev.md 명령 그대로, 30초 제한)
#  - 사용: powershell -File validate.ps1 -Exe <ahk 경로> [-TimeoutSec 30]
#  - 통과: exit=0 이고 출력 없음 / 이 스크립트도 같은 exit 코드로 끝남 (시간 초과는 99)
param(
    [Parameter(Mandatory = $true)][string]$Exe,
    [int]$TimeoutSec = 30
)
$ahk = "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
if (-not (Test-Path $Exe)) { "파일 없음: $Exe"; exit 98 }
$err = Join-Path $env:TEMP ("hkv7_val_" + [guid]::NewGuid().ToString("N") + ".txt")
$sout = Join-Path $env:TEMP ("hkv7_vso_" + [guid]::NewGuid().ToString("N") + ".txt")   # 8단계: #Warn …, StdOut 경고도 보이게 표준 출력도 받음
$p = Start-Process -FilePath $ahk -ArgumentList '/ErrorStdOut=UTF-8', '/validate', ('"' + $Exe + '"') -NoNewWindow -PassThru -RedirectStandardError $err -RedirectStandardOutput $sout
$null = $p.Handle
if (-not $p.WaitForExit($TimeoutSec * 1000)) {
    Stop-Process -Id $p.Id -Force
    "TIMEOUT"
    Remove-Item $err -ErrorAction SilentlyContinue
    exit 99
}
$code = $p.ExitCode
"exit=" + $code
$out = Get-Content $err -Encoding UTF8 -ErrorAction SilentlyContinue
if ($out) { $out }
$so = Get-Content $sout -Encoding UTF8 -ErrorAction SilentlyContinue
if ($so) { "---- 표준 출력 (경고) ----"; $so }
Remove-Item $err, $sout -ErrorAction SilentlyContinue
exit $code

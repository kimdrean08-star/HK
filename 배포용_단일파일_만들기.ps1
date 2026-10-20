# ==========================================================
# [배포용 단일 파일 만들기]
#  - salesforce_auto_v4.ahk 끝부분의 "#Include %A_ScriptDir%\lib\*.ahk" 줄을 해당 파일 내용으로 그대로 펼쳐 넣어
#    lib 폴더 없이 파일 하나로 실행되는 배포본을 만듭니다. (#Include와 동일한 위치에 삽입 -> 동작 동일)
#  - 결과: dist\salesforce_auto_v4_단일파일.ahk  (업무 PC에는 이 파일 하나만 원하는 이름으로 복사)
#  - 실행: 이 파일을 마우스 오른쪽 클릭 -> "PowerShell에서 실행"
#          또는 PowerShell에서  powershell -ExecutionPolicy Bypass -File .\배포용_단일파일_만들기.ps1
# ==========================================================
$ErrorActionPreference = 'Stop'
$root   = $PSScriptRoot
$main   = Join-Path $root 'salesforce_auto_v4.ahk'
$outDir = Join-Path $root 'dist'
$out    = Join-Path $outDir 'salesforce_auto_v4_단일파일.ahk'
$utf8   = New-Object System.Text.UTF8Encoding $false

New-Item -ItemType Directory -Force $outDir | Out-Null

$result   = New-Object System.Collections.Generic.List[string]
$included = 0
foreach ($line in [System.IO.File]::ReadAllLines($main, $utf8)) {
    if ($line -match '^#Include\s+%A_ScriptDir%\\(lib\\[^\s]+\.ahk)\s*$') {
        $rel = $Matches[1]
        $inc = Join-Path $root $rel
        if (-not (Test-Path $inc)) { throw "포함할 파일이 없습니다: $inc" }
        $result.Add("; ----- [단일 파일 배포본: $rel 내용 포함] -----")
        foreach ($l in [System.IO.File]::ReadAllLines($inc, $utf8)) { $result.Add($l) }
        $included++
    } else {
        $result.Add($line)
    }
}

[System.IO.File]::WriteAllText($out, ([string]::Join("`n", $result) + "`n"), $utf8)
Write-Host "완료: $out  (모듈 $included 개 포함, 총 $($result.Count) 줄)"

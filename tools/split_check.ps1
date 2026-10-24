# [나누기 검사] design_split 12-2 2·3번 - 실행 파일과 라이브러리 두 파일 (읽기만)
#  - 사용: powershell -File split_check.ps1 [-Exe <실행 파일>] [-Lib <라이브러리>]
#  - 검사: ① 라이브러리에 단축키 줄·#HotIf·FlowScan·PopupManager·ScreenRef 0개 (주석 포함)
#          ② 두 파일의 줄 맨 앞 함수·클래스 정의 이름 겹침 0  ③ 두 파일의 줄 맨 앞 'global 이름 :=' 겹침 0
#          ④ 실행 파일 '#Include …hk_lib_v7.ahk' 줄 정확히 1개 (배포 스크립트가 바꿀 줄)
#  - exit 코드 = 실패한 검사 수
param(
    [string]$Exe = (Join-Path (Split-Path $PSScriptRoot -Parent) 'salesforce_auto_v7.ahk'),
    [string]$Lib = (Join-Path (Split-Path $PSScriptRoot -Parent) 'hk_lib_v7.ahk')
)
$enc = [Text.UTF8Encoding]::new($false)
$el = [IO.File]::ReadAllLines($Exe, $enc)
$ll = [IO.File]::ReadAllLines($Lib, $enc)
$fail = 0
function Defs($lines) {
    $names = @{}
    foreach ($s in $lines) {
        if ($s -match '^class\s+([A-Za-z_]\w*)') { $names['class ' + $Matches[1]] = 1 }
        elseif ($s -match '^([A-Za-z_]\w*)\(.*\)\s*(=>|\{\s*(;.*)?$)') { $names[$Matches[1]] = 1 }
    }
    return $names
}
function Globals($lines) {
    $g = @{}
    foreach ($s in $lines) { if ($s -match '^global\s+([A-Za-z_]\w*)\s*:=') { $g[$Matches[1]] = 1 } }
    return $g
}
# ①
$bad = @()
for ($i = 0; $i -lt $ll.Count; $i++) {
    $s = $ll[$i]
    if ($s -match '^#HotIf' -or $s -match '^[^\s;#][^;]*::' -or $s -match 'FlowScan|PopupManager|ScreenRef') { $bad += ('  lib {0}: {1}' -f ($i + 1), $s.Trim()) }
}
"① 라이브러리 단축키·#HotIf·실행 파일 클래스 이름: " + $bad.Count; $bad; if ($bad.Count) { $fail++ }
# ②
$de = Defs $el; $dl = Defs $ll
$both = @($de.Keys | Where-Object { $dl.ContainsKey($_) })
"② 함수·클래스 이름 겹침: " + $both.Count + "  (실행 파일 " + $de.Count + "개 / 라이브러리 " + $dl.Count + "개)"; $both; if ($both.Count) { $fail++ }
# ③
$ge = Globals $el; $gl = Globals $ll
$gb = @($ge.Keys | Where-Object { $gl.ContainsKey($_) })
"③ 맨 앞 global 겹침: " + $gb.Count + "  (실행 파일 " + $ge.Count + "개 / 라이브러리 " + $gl.Count + "개)"; $gb; if ($gb.Count) { $fail++ }
# ④
$inc = @($el | Where-Object { $_ -match '^#Include\s+%A_ScriptDir%\\hk_lib_v7\.ahk\s*$' })
"④ #Include 줄: " + $inc.Count; if ($inc.Count -ne 1) { $fail++ }
exit $fail

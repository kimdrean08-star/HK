# ==========================================================
# [배포본 만들기] 주석 있는 원본 -> 배포\ (주석·빈 줄·들여쓰기를 뺀 업무 PC용)
#  - v7 (2026-10-24, design_review 3장 9단계 / 명세 4장): 두 파일
#     · 실행 파일 salesforce_auto_v7.ahk -> 배포\HK_v7.ahk  (업무 PC 이름 HK.ahk)
#     · 라이브러리 hk_lib_v7.ahk         -> 배포\HK_lib.ahk (업무 PC 이름 HK_lib.ahk)
#     · 실행 파일 배포본의 '#Include %A_ScriptDir%\hk_lib_v7.ahk' 한 줄을 '#Include %A_ScriptDir%\HK_lib.ahk'로 바꿈 (정확히 1줄이 아니면 멈춤)
#     · v6 배포본(salesforce_auto_v6.ahk -> 배포\HK.ahk)은 -V6으로 그대로 만들 수 있음
#  - 2026-10-23 사용자 요청: 업무 PC로 복사해 옮길 때 원본이 커서 컴퓨터가 힘들어함 -> 크기를 줄인 배포본을 따로 둠 (버전 번호는 원본과 같음)
#  - 원본에서만 고치고, 판을 올릴 때마다 이 스크립트로 배포본을 다시 만듦 (배포본은 직접 고치지 않음) / 개발 PC 전용 (업무 PC로 옮기지 않음)
#  - [백업] 사용자 규칙 (2026-10-23): 배포 파일을 새로 만들 때는 기존 배포 파일을 먼저 백업
#     -> 바꾸기 직전 이미 있는 배포 파일을 '배포\백업\<원래 이름>_v<그 파일의 판>_<yyyyMMdd_HHmmss><확장자>'로 복사 (판을 못 읽으면 v미상)
#        (같은 초에 이미 있으면 뒤에 _2 / 백업이 하나라도 실패하면 아무 파일도 바꾸지 않고 종료 코드 1 / 백업 폴더는 지우지 않음)
#
#  [빼는 규칙] AutoHotkey v2가 실제로 보는 코드와 같게 (v6 스크립트 그대로 - Strip 함수)
#   - 주석: 줄 맨 앞의 ';' 또는 빈칸·탭 바로 뒤의 ';'부터 줄 끝까지
#     (따옴표 안이어도 주석 - 개발 PC AHK 2.0.26 시험 2026-10-23: x := "a ;b" 는 불러오기 오류. 원본이 문법 검사를 통과하므로 이런 ';'는 모두 진짜 주석)
#     / 백틱으로 막은 '`;'는 앞 글자가 백틱이라 주석이 아님 (규칙에 걸리지 않음)
#   - 줄 앞뒤 빈칸·탭(들여쓰기) / 주석을 빼고 남은 것이 없는 줄·빈 줄
#   - 단, 괄호 이어쓰기 구역 '(' … ')' 안은 글자 그대로 둠 (그 안의 ';'·빈 줄·들여쓰기는 내용 - 예: 원본의 SendContentText 발송 문구 기본값)
#     (구역 시작 = 주석을 뺀 줄이 '('로 시작하고 ')'가 없는 줄 - '(LTrim'처럼 옵션이 바로 붙어도 / 끝 = ')'로 시작하는 줄)
#     (AutoHotkey는 '(Join)'·'(LTrim)'처럼 옵션에 ')'가 붙어도 구역으로 봄 - '('로 시작하고 ')'가 든 줄이 모두 옵션 낱말이면 만들지 않고 멈춤
#      / 낱말은 빈칸·탭으로만 나눔, Join…·LTrim…·RTrim…은 뒤에 글자가 붙어도 되고 Comments·Comment·Com·C·`는 그 글자 그대로일 때만 - 1~5차 점검 지적 2026-10-23)
#   - /* … */ 블록 주석은 쓰지 않음: 원본에 줄 맨 앞 '/*'가 있으면 만들지 않고 멈춤
#
#  [v7 검사] 둘 다 통과해야 배포본을 바꿈 (하나라도 실패하면 배포\ 파일은 그대로 두고 종료 코드 1)
#   - 판: ScriptVersion·HKLibWant(실행 파일)·HKLibVersion(라이브러리)을 보여 주고 HKLibVersion != HKLibWant면 멈춤
#   - 겹침: 두 원본의 줄 맨 앞 'global 이름 :=' (AutoHotkey는 오류 없이 나중 값이 조용히 이김 - design_split 12-2) / 함수·클래스 정의 이름 (원본 줄 맨 앞 - 배포본은 들여쓰기가 없어 구별 못 함)
#   - 문법: 임시 폴더(%TEMP%\hk_v7_check_<시각>\)에 업무 PC 이름 HK.ahk·HK_lib.ahk로 두고 HK.ahk를 /validate (30초 제한, 경고도 실패로 봄)
#     · 검사 사본 HK.ahk 끝에만 '#Warn VarUnset, StdOut'·'#Warn Unreachable, StdOut' 두 줄을 붙임 (점검 X3 2026-10-24)
#       -> 경고가 창이 아니라 표준 출력으로 나와 개발 PC 화면에 경고 창이 뜨지 않고, 어느 이름·줄인지 출력에 남음
#       (#Warn은 위치와 상관없이 마지막 것이 이김 - AHK 도움말 #Warn Remarks, 개발 PC 시험 2026-10-24 / 끝에 붙여 줄 번호는 배포본과 같음
#        / 원본에 #Warn이 없을 때 업무 PC 기본값 = VarUnset·Unreachable 경고 창, LocalSameAsGlobal 꺼짐 -> 이 두 가지만 받음)
#     · 배포본에는 이 두 줄을 넣지 않음 (배포본은 검사 사본이 아니라 만든 글자로 따로 씀)
#   - 바꾸기(점검 X4 2026-10-24): 백업 -> 두 파일을 '<이름>.new'로 먼저 다 써 둠 -> 라이브러리·실행 파일 차례로 바꿈
#     / 하나라도 실패하면 이미 바꾼 파일은 백업으로 되돌리고(전에 없던 파일은 지움) .new·검사 폴더를 지운 뒤 종료 코드 1 (두 판이 섞여 남지 않게)
#
#  [사용] 개발 폴더에서
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1
#     -> v7 두 배포본 만들기 (검사 통과 -> 기존 배포본 백업 -> 바꿈) / 줄 수·크기·판 표시
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1 -V6
#     -> v6 배포본 배포\HK.ahk 만들기 (지금 동작 그대로 + 같은 백업)
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1 -Line 1234 [-Lib] [-V6]
#     -> 파일은 만들지 않고, 업무 PC 오류 창·실행 로그 ERR 줄의 '배포본 1234줄'이 원본 몇 줄인지 보여 줌
#        · 어느 파일 기준인지는 오류 창의 파일 이름으로 고름: HK.ahk = (기본) 실행 파일 / HK_lib.ahk = -Lib / v6 판 HK.ahk = -V6
#        · 지금 원본으로 다시 계산하므로 업무 PC 판(시작 툴팁 [v… · lib …]·로그 파일 이름)과 지금 원본 판이 같을 때만 맞음
#          (배포본이 지금 원본으로 만든 것과 다르면 '배포본이 낡음' 경고와 배포본의 그 줄 글자도 보여 줌 - 업무 PC 판이 다른지는 알려 주지 않음)
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1 -Line 1234 [-Lib] -From $env:TEMP\hk_old.ahk
#     -> 업무 PC 판이 지금 원본과 다를 때: 그 판 태그의 원본을 꺼내 그것으로 계산 (-Lib면 라이브러리 원본을 꺼냄)
#        꺼내기: cmd /c "git show v7.0.0:hk_lib_v7.ahk > %TEMP%\hk_old.ahk"   (실행 파일은 salesforce_auto_v7.ahk, v6는 salesforce_auto_v6.ahk)
#        (PowerShell의 '>'로 꺼내면 UTF-16으로 바뀌어 글자가 어긋남 - cmd로 꺼냄 / -From은 -Line과 함께만 - 배포본은 늘 지금 원본으로 만듦)
#   -Root <폴더>: 시험용 - 원본·배포 폴더를 그 폴더 기준으로 (기본은 이 스크립트가 있는 폴더)
#
#  [업무 PC 붙이는 순서·안내] (v7 - 버전기록·안내에 그대로)
#   1. 배포\HK_lib.ahk 전체 복사 -> 업무 PC HK_lib.ahk에 붙여 넣고 저장 (먼저)  2. 배포\HK_v7.ahk 전체 복사 -> 업무 PC HK.ahk에 붙여 넣고 저장
#   3. 두 파일을 모두 저장한 뒤에 F12 (한 파일만 바꾼 채 F12를 누르지 않음)
#     (점검 A2·X2 2026-10-24: '라이브러리 판이 맞지 않아…' 판 확인 안내창은 두 파일을 문제없이 불러온 뒤에만 뜸.
#      한 파일만 바뀐 채 F12를 누르면 판끼리 함수 모양이 다를 때 그 안내보다 먼저 AutoHotkey 영문 오류 창이 뜨고 시작하지 않음
#      - 함수가 두 파일 사이로 옮겨짐: 'This function declaration conflicts with an existing Func.'
#      - 라이브러리 함수 인자 수가 바뀜: 'Too many parameters passed to function.' / 'Too few parameters passed to function.'
#      - 새 함수·전역이 아직 없음: 변수 경고 창 'This global variable appears to never be assigned a value.' (닫으면 판 확인 안내창이 이어서 뜸)
#      (문구는 개발 PC AHK 2.0.27 /validate 시험 2026-10-24)
#      -> 이런 창이 뜨면 두 파일을 모두 개발 PC 배포본으로 다시 붙여 넣어 저장한 뒤 HK.ahk를 다시 실행)
#   - 처음 HK_lib.ahk를 만들 때 메모장 '다른 이름으로 저장': 파일 형식 '모든 파일(*.*)', 인코딩 'UTF-8' (텍스트 문서로 저장하면 HK_lib.ahk.txt가 됨)
#   - 오류 창 '#Include file "…\HK_lib.ahk" cannot be opened.' = HK.ahk 옆에 HK_lib.ahk가 없음 (이름·확장자 확인)
#   - 오류 창 '파일 인코딩 오류' 또는 글자가 깨진 줄의 'Missing """' 같은 문법 오류 = 그 파일을 UTF-8로 다시 저장
#     (개발 PC 시험 2026-10-24: 라이브러리 전체를 ANSI(CP949)로 저장하면 인코딩 점검보다 먼저 깨진 글자 줄에서 문법 오류가 남)
#   - '라이브러리 판이 맞지 않아 시작하지 않습니다' 안내창 = 안내창이 말하는 파일(HK.ahk / HK_lib.ahk)을 개발 PC 배포본으로 다시 붙여 넣음
# ==========================================================
param([int]$Line = 0, [string]$From = '', [switch]$Lib, [switch]$V6, [string]$Root = '')
$ErrorActionPreference = 'Stop'

$here = if ($Root -ne '') { (Resolve-Path -LiteralPath $Root).Path } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$depDir = Join-Path $here '배포'
$bakDir = Join-Path $depDir '백업'
$ahk = 'C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe'
$enc = New-Object System.Text.UTF8Encoding($false)   # 원본과 같게 BOM 없는 UTF-8 / 줄바꿈 LF
$incSrcRx = '^#Include\s+%A_ScriptDir%\\hk_lib_v7\.ahk$'
$incDep = '#Include %A_ScriptDir%\HK_lib.ahk'

function Fail([string]$msg) {
    $msg
    exit 1
}

# 원본 -> { out: 배포본 줄, map: 배포본 줄 -> 원본 줄, lines: 원본 줄, count: 원본 줄 수 } (v6 스크립트의 빼는 규칙 그대로)
function Strip([string]$path) {
    $src = [System.IO.File]::ReadAllText($path, $enc) -split "`n"
    $cnt = $src.Count
    if ($cnt -gt 0 -and $src[$cnt - 1] -eq '') { $cnt-- }   # 마지막 줄바꿈 뒤 빈 조각은 줄로 세지 않음
    $o = New-Object System.Collections.Generic.List[string]
    $mp = New-Object System.Collections.Generic.List[int]
    $inCont = $false
    for ($ix = 0; $ix -lt $src.Count; $ix++) {
        $raw = $src[$ix].TrimEnd("`r")
        $tr = $raw.Trim()
        if ($inCont) {                                # 구역 안은 글자 그대로 (끝 줄 ')' 포함)
            $o.Add($raw); $mp.Add($ix + 1)
            if ($tr.StartsWith(')')) { $inCont = $false }
            continue
        }
        if ($tr.StartsWith('/*')) { Fail ("{0} {1}줄에 블록 주석 '/*'가 있어 만들지 않음 (';' 주석으로 바꿔 주세요)" -f (Split-Path -Leaf $path), ($ix + 1)) }
        $m = [regex]::Match($raw, '(^|[ \t]);')
        $code = $(if ($m.Success) { $raw.Substring(0, $m.Index) } else { $raw }).Trim()
        if ($code -eq '') { continue }
        if ($code.StartsWith('(')) {
            if (-not $code.Contains(')')) { $inCont = $true }
            elseif ($code -match '^\([ \t]*(?:Join[^ \t]*|LTrim[^ \t]*|RTrim[^ \t]*|Comments|Comment|Com|C|`)(?:[ \t]+(?:Join[^ \t]*|LTrim[^ \t]*|RTrim[^ \t]*|Comments|Comment|Com|C|`))*[ \t]*$') {
                Fail ("{0} {1}줄: 이어쓰기 구역 옵션 줄에 ')'가 들어 있어 만들지 않음 (AutoHotkey는 구역으로 보지만 이 스크립트는 구역 끝을 정할 수 없음 - 옵션은 ')' 없이 써 주세요)" -f (Split-Path -Leaf $path), ($ix + 1))
            }
        }
        $o.Add($code); $mp.Add($ix + 1)
    }
    if ($inCont) { Fail ('{0}: 괄호 이어쓰기 구역이 닫히지 않음 (원본 확인 필요)' -f (Split-Path -Leaf $path)) }
    return [pscustomobject]@{ out = $o; map = $mp; lines = $src; count = $cnt }
}
function VerOf($out, [string]$name) {
    $hit = $out | Where-Object { $_ -match ('^global\s+' + $name + '\s*:=\s*"([^"]*)"') } | Select-Object -First 1
    if ($hit -and $hit -match '"([^"]*)"') { return $Matches[1] }
    return ''
}
function TextOf($out) { return ($out -join "`n") + "`n" }
# 이미 있는 배포 파일을 백업 -> 백업 경로 (판은 그 파일의 verName 줄에서 / 없으면 '미상')
function Backup([string]$dst, [string]$verName, [string]$stamp) {
    if (-not (Test-Path -LiteralPath $dst)) { return '' }
    $old = [System.IO.File]::ReadAllText($dst, $enc)
    $vm = [regex]::Match($old, '(?m)^global\s+' + $verName + '\s*:=\s*"([^"]+)"')
    $ver = $(if ($vm.Success) { $vm.Groups[1].Value } else { '미상' })
    New-Item -ItemType Directory -Force -Path $bakDir | Out-Null
    $base = [System.IO.Path]::GetFileNameWithoutExtension($dst)
    $ext = [System.IO.Path]::GetExtension($dst)
    $bk = Join-Path $bakDir ('{0}_v{1}_{2}{3}' -f $base, $ver, $stamp, $ext)
    $n = 2
    while (Test-Path -LiteralPath $bk) { $bk = Join-Path $bakDir ('{0}_v{1}_{2}_{3}{4}' -f $base, $ver, $stamp, $n, $ext); $n++ }
    Copy-Item -LiteralPath $dst -Destination $bk
    if (-not (Test-Path -LiteralPath $bk) -or (Get-Item -LiteralPath $bk).Length -ne (Get-Item -LiteralPath $dst).Length) { throw "백업 확인 실패: $bk" }
    return $bk
}
# 검사 사본 끝에 붙이는 줄 (점검 X3 - 머리 [v7 검사] 문법 참고 / 배포본에는 넣지 않음)
$warnTail = "#Warn VarUnset, StdOut`n#Warn Unreachable, StdOut`n"
# AutoHotkey /validate (30초) -> 통과면 '' / 실패면 이유 글 (표준 오류 + 표준 출력의 경고도 실패로 봄 - 검사 사본은 $warnTail로 경고를 표준 출력에)
function Validate([string]$file) {
    $ve = Join-Path $env:TEMP ('hk_deploy_val_' + [guid]::NewGuid().ToString('N') + '.txt')
    $vo = Join-Path $env:TEMP ('hk_deploy_vso_' + [guid]::NewGuid().ToString('N') + '.txt')
    $p = Start-Process -FilePath $ahk -ArgumentList '/ErrorStdOut=UTF-8', '/validate', "`"$file`"" -NoNewWindow -PassThru -RedirectStandardError $ve -RedirectStandardOutput $vo
    $null = $p.Handle
    if (-not $p.WaitForExit(30000)) { Stop-Process -Id $p.Id -Force; return '문법 검사 시간 초과 (30초)' }
    $msg = @()
    $msg += Get-Content $ve -Encoding UTF8 -ErrorAction SilentlyContinue
    $msg += Get-Content $vo -Encoding UTF8 -ErrorAction SilentlyContinue
    Remove-Item $ve, $vo -ErrorAction SilentlyContinue
    if ($p.ExitCode -ne 0 -or $msg.Count -gt 0) { return ("exit=" + $p.ExitCode + "`n" + ($msg -join "`n")) }
    return ''
}
# 배포본 바꾸기 (점검 X4 2026-10-24) - $items: [pscustomobject]@{ dst = 배포 경로; text = 내용; bak = 백업 경로('' = 전에 없던 파일) } (바꿀 차례대로)
#  - 모두 '<이름>.new'로 먼저 써 둔 뒤 차례로 바꿈 (있던 파일은 File.Replace - 한 번에 바뀌고, 다른 프로그램이 열고 있으면 바뀌지 않고 실패)
#  - 하나라도 실패하면: 이미 바꾼 파일은 백업으로 되돌림(전에 없던 파일은 지움) -> .new·검사 폴더 지움 -> 종료 코드 1
function Install($items, [string]$chkDir) {
    $done = New-Object System.Collections.Generic.List[object]
    try {
        foreach ($it in $items) { [System.IO.File]::WriteAllText($it.dst + '.new', $it.text, $enc) }
        foreach ($it in $items) {
            if (Test-Path -LiteralPath $it.dst) { [System.IO.File]::Replace($it.dst + '.new', $it.dst, [NullString]::Value) }   # $null을 넘기면 PowerShell이 ''로 바꿔 'path is not of a legal form' (시험 2026-10-24)
            else { [System.IO.File]::Move($it.dst + '.new', $it.dst) }
            $done.Add($it)
        }
    } catch {
        $why = $_.Exception.Message
        $notes = @()
        foreach ($it in $done) {
            try {
                if ($it.bak -ne '') { Copy-Item -LiteralPath $it.bak -Destination $it.dst -Force; $notes += ('되돌림: {0} <- {1}' -f (Split-Path -Leaf $it.dst), $it.bak) }
                else { Remove-Item -LiteralPath $it.dst -Force; $notes += ('지움(전에 없던 파일): {0}' -f (Split-Path -Leaf $it.dst)) }
            } catch { $notes += ('⚠️ 되돌리기 실패: {0} - 백업 {1}을 직접 복사해 주세요 ({2})' -f $it.dst, $it.bak, $_.Exception.Message) }
        }
        foreach ($it in $items) { Remove-Item -LiteralPath ($it.dst + '.new') -Force -ErrorAction SilentlyContinue }
        if ($chkDir -ne '') { Remove-Item -LiteralPath $chkDir -Recurse -Force -ErrorAction SilentlyContinue }
        $msg = "배포본 바꾸기 실패 - 바꾸기 전으로 되돌림 (배포 파일이 다른 프로그램에 열려 있는지 확인): " + $why
        if ($notes.Count) { $msg += "`n" + ($notes -join "`n") }
        Fail $msg
    }
}
# 겹침 검사는 원본 줄로 (배포본은 들여쓰기를 빼서 중첩 함수·메서드·함수 안 global도 줄 맨 앞에 와 구별할 수 없음 - 정의는 원본과 같음)
function Defs($lines) {
    $d = @{}
    foreach ($s in $lines) {
        $s = $s.TrimEnd("`r")
        if ($s -match '^class\s+([A-Za-z_]\w*)') { $d['class ' + $Matches[1]] = 1 }
        elseif ($s -match '^([A-Za-z_]\w*)\(.*\)\s*(=>|\{\s*(;.*)?$)') { $d[$Matches[1]] = 1 }
    }
    return $d
}
function Globals($lines) {
    $g = @{}
    foreach ($s in $lines) { if ($s -match '^global\s+([A-Za-z_]\w*)\s*:=') { $g[$Matches[1]] = 1 + [int]$g[$Matches[1]] } }   # 값 = 그 파일에서 나온 횟수
    return $g
}

# ---------- 어느 원본·배포본인지 ----------
if ($V6 -and $Lib) { Fail '-V6과 -Lib은 함께 쓰지 않습니다 (v6는 한 파일)' }
if ($From -ne '' -and $Line -le 0) { Fail '-From은 -Line과 함께만 씁니다 (배포본은 늘 지금 원본으로 만듦)' }
if ($V6) {
    $srcPath = Join-Path $here 'salesforce_auto_v6.ahk'; $dstPath = Join-Path $depDir 'HK.ahk'; $verName = 'ScriptVersion'; $kind = 'v6 (한 파일)'
} elseif ($Lib) {
    $srcPath = Join-Path $here 'hk_lib_v7.ahk'; $dstPath = Join-Path $depDir 'HK_lib.ahk'; $verName = 'HKLibVersion'; $kind = 'v7 라이브러리 (업무 PC HK_lib.ahk)'
} else {
    $srcPath = Join-Path $here 'salesforce_auto_v7.ahk'; $dstPath = Join-Path $depDir 'HK_v7.ahk'; $verName = 'ScriptVersion'; $kind = 'v7 실행 파일 (업무 PC HK.ahk)'
}

# ---------- -Line: 배포본 줄 -> 원본 줄 ----------
if ($Line -gt 0) {
    $calcPath = $(if ($From -ne '') { (Resolve-Path -LiteralPath $From).Path } else { $srcPath })
    $st = Strip $calcPath
    if (-not $V6 -and -not $Lib) {   # 실행 파일 배포본은 #Include 줄을 바꾼 글자로 (줄 번호는 같음)
        for ($ix = 0; $ix -lt $st.out.Count; $ix++) { if ($st.out[$ix] -match $incSrcRx) { $st.out[$ix] = $incDep } }
    }
    "기준: {0}" -f $kind
    if ($From -ne '') {
        '(-From 옛 원본으로 계산 - 배포본과는 비교하지 않음)'
    } else {
        $dep = $(if (Test-Path -LiteralPath $dstPath) { [System.IO.File]::ReadAllText($dstPath, $enc) } else { $null })
        if ($dep -cne (TextOf $st.out)) {
            ('⚠️ {0}가 지금 원본으로 만든 것과 다릅니다(배포본이 낡음). 업무 PC 판의 원본으로 확인하세요:' -f (Split-Path -Leaf $dstPath))
            ('   cmd /c "git show v판:{0} > %TEMP%\hk_old.ahk"   ->   -Line 줄번호{1} -From $env:TEMP\hk_old.ahk' -f (Split-Path -Leaf $srcPath), $(if ($Lib) { ' -Lib' } elseif ($V6) { ' -V6' } else { '' }))
            if ($null -ne $dep) {
                $dl = $dep -split "`n"
                if ($Line -le $dl.Count) { "  {0} {1}줄 글자: {2}" -f (Split-Path -Leaf $dstPath), $Line, $dl[$Line - 1] }
            }
        }
    }
    "원본: {0} / {1}: {2}" -f (Split-Path -Leaf $calcPath), $verName, (VerOf $st.out $verName)
    '  -> 업무 PC 판(시작 툴팁 [v… · lib …]·로그 파일 이름 auto_날짜_v버전.log)이 이 판과 같을 때만 아래 줄이 맞습니다 (다르면 그 판 원본을 -From으로)'
    '  -> 오류 창의 파일 이름이 HK_lib.ahk면 -Lib, HK.ahk면 -Lib 없이 (v6 판이면 -V6)'
    if ($Line -le $st.map.Count) {
        $o = $st.map[$Line - 1]
        "배포본 {0}줄 = 원본 {1}줄" -f $Line, $o
        "  (이 원본으로 만든) 배포본 글자: {0}" -f $st.out[$Line - 1]
        "  원본 글자  : {0}" -f $st.lines[$o - 1].Trim()
    } else {
        "배포본은 {0}줄까지입니다." -f $st.map.Count
    }
    exit 0
}

$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'

# ---------- -V6: 한 파일 (지금 동작 그대로 + 백업) ----------
if ($V6) {
    $st = Strip $srcPath
    $text = TextOf $st.out
    $chk = Join-Path $env:TEMP ('hk_v6_check_' + $stamp)
    New-Item -ItemType Directory -Force -Path $chk | Out-Null
    $tmpFile = Join-Path $chk 'HK.ahk'
    [System.IO.File]::WriteAllText($tmpFile, $text + $warnTail, $enc)   # 검사 사본만 끝에 #Warn 두 줄 (X3)
    $why = Validate $tmpFile
    if ($why -ne '') { Fail ("문법 검사: 실패 - 배포\HK.ahk는 바꾸지 않음 (검사 사본은 {0} - 끝 #Warn 두 줄은 검사용)`n{1}" -f $tmpFile, $why) }
    New-Item -ItemType Directory -Force -Path $depDir | Out-Null
    try { $bk = Backup $dstPath 'ScriptVersion' $stamp } catch { Remove-Item -LiteralPath $chk -Recurse -Force -ErrorAction SilentlyContinue; Fail ("백업 실패 - 배포\HK.ahk는 바꾸지 않음: " + $_.Exception.Message) }
    Install @([pscustomobject]@{ dst = $dstPath; text = $text; bak = $bk }) $chk
    Remove-Item -LiteralPath $chk -Recurse -Force
    if ($bk -ne '') { "백업: {0}" -f $bk }
    "원본 {0}줄 {1}KB -> 배포본 {2}줄 {3}KB ({4})" -f $st.count, [Math]::Round((Get-Item $srcPath).Length / 1KB), $st.out.Count, [Math]::Round((Get-Item $dstPath).Length / 1KB), $dstPath
    "버전: {0}" -f (VerOf $st.out 'ScriptVersion')
    '문법 검사: 통과'
    exit 0
}

# ---------- v7: 두 파일 ----------
$exeSrc = Join-Path $here 'salesforce_auto_v7.ahk'
$libSrc = Join-Path $here 'hk_lib_v7.ahk'
$exeDst = Join-Path $depDir 'HK_v7.ahk'
$libDst = Join-Path $depDir 'HK_lib.ahk'
foreach ($p in @($exeSrc, $libSrc)) { if (-not (Test-Path -LiteralPath $p)) { Fail "원본 없음: $p" } }
$se = Strip $exeSrc
$sl = Strip $libSrc
# #Include 줄 바꾸기 (정확히 1줄)
$incAt = @()
for ($ix = 0; $ix -lt $se.out.Count; $ix++) { if ($se.out[$ix] -match $incSrcRx) { $incAt += $ix } }
if ($incAt.Count -ne 1) { Fail ("실행 파일의 '#Include %A_ScriptDir%\hk_lib_v7.ahk' 줄이 {0}개 - 정확히 1줄이어야 배포본에서 HK_lib.ahk로 바꿀 수 있음 (만들지 않음)" -f $incAt.Count) }
$se.out[$incAt[0]] = $incDep
# 판
$sv = VerOf $se.out 'ScriptVersion'; $want = VerOf $se.out 'HKLibWant'; $lv = VerOf $sl.out 'HKLibVersion'
"판: ScriptVersion {0} / HKLibWant {1} / HKLibVersion {2}" -f $sv, $want, $lv
if ($sv -eq '' -or $want -eq '' -or $lv -eq '') { Fail '판 줄(ScriptVersion·HKLibWant·HKLibVersion)을 찾지 못함 - 만들지 않음' }
if ($lv -ne $want) { Fail ("HKLibVersion({0}) != HKLibWant({1}) - 두 판을 같게 올린 뒤 다시 (만들지 않음)" -f $lv, $want) }
# 겹침
$ge = Globals $se.lines; $gl = Globals $sl.lines
$gBoth = @($ge.Keys | Where-Object { $gl.ContainsKey($_) })
if ($gBoth.Count) { Fail ("두 파일 맨 앞 'global 이름 :=' 겹침 {0}개: {1} - 초기값은 한 파일에서만 (만들지 않음)" -f $gBoth.Count, ($gBoth -join ', ')) }
# 한 파일 안 두 번 (7.5.0 점검 gap1: 전역 13개가 실행 파일로 와서 두 파일 사이 비교로는 못 잡음 - AHK는 경고 없이 나중 줄로 덮음)
$gDup = @(@($ge.Keys | Where-Object { $ge[$_] -gt 1 }) + @($gl.Keys | Where-Object { $gl[$_] -gt 1 }))
if ($gDup.Count) { Fail ("한 파일 안 맨 앞 'global 이름 :=' 두 번 {0}개: {1} - 초기값은 한 곳에서만 (만들지 않음)" -f $gDup.Count, ($gDup -join ', ')) }
$de = Defs $se.lines; $dl2 = Defs $sl.lines
$dBoth = @($de.Keys | Where-Object { $dl2.ContainsKey($_) })
if ($dBoth.Count) { Fail ("두 파일 함수·클래스 이름 겹침 {0}개: {1} (만들지 않음)" -f $dBoth.Count, ($dBoth -join ', ')) }
"겹침 검사: 통과 (global 실행 파일 {0}·라이브러리 {1} / 정의 {2}·{3})" -f $ge.Count, $gl.Count, $de.Count, $dl2.Count
# 문법 검사 (업무 PC 이름으로 같은 폴더에)
$exeText = TextOf $se.out; $libText = TextOf $sl.out
$chk = Join-Path $env:TEMP ('hk_v7_check_' + $stamp)
New-Item -ItemType Directory -Force -Path $chk | Out-Null
[System.IO.File]::WriteAllText((Join-Path $chk 'HK.ahk'), $exeText + $warnTail, $enc)   # 검사 사본만 끝에 #Warn 두 줄 (X3 - 라이브러리 경고도 이 줄을 따름)
[System.IO.File]::WriteAllText((Join-Path $chk 'HK_lib.ahk'), $libText, $enc)
$why = Validate (Join-Path $chk 'HK.ahk')
if ($why -ne '') { Fail ("문법 검사: 실패 - 배포본은 바꾸지 않음 (검사 사본은 {0} - HK.ahk 끝 #Warn 두 줄은 검사용)`n{1}" -f $chk, $why) }
'문법 검사: 통과 (HK.ahk + HK_lib.ahk)'
# 백업 -> 바꾸기 (백업이 하나라도 실패하면 아무것도 바꾸지 않음 / 바꾸기가 하나라도 실패하면 되돌림 - Install)
New-Item -ItemType Directory -Force -Path $depDir | Out-Null
try {
    $bkExe = Backup $exeDst 'ScriptVersion' $stamp
    $bkLib = Backup $libDst 'HKLibVersion' $stamp
} catch { Remove-Item -LiteralPath $chk -Recurse -Force -ErrorAction SilentlyContinue; Fail ("백업 실패 - 배포본은 바꾸지 않음: " + $_.Exception.Message) }
foreach ($b in @($bkExe, $bkLib)) { if ($b -ne '') { "백업: {0}" -f $b } }
Install @(
    [pscustomobject]@{ dst = $libDst; text = $libText; bak = $bkLib },   # 라이브러리 먼저 (업무 PC 붙이는 순서와 같게)
    [pscustomobject]@{ dst = $exeDst; text = $exeText; bak = $bkExe }
) $chk
Remove-Item -LiteralPath $chk -Recurse -Force
"실행 파일 {0}줄 {1}KB -> {2} {3}줄 {4}KB" -f $se.count, [Math]::Round((Get-Item $exeSrc).Length / 1KB), (Split-Path -Leaf $exeDst), $se.out.Count, [Math]::Round((Get-Item $exeDst).Length / 1KB)
"라이브러리 {0}줄 {1}KB -> {2} {3}줄 {4}KB" -f $sl.count, [Math]::Round((Get-Item $libSrc).Length / 1KB), (Split-Path -Leaf $libDst), $sl.out.Count, [Math]::Round((Get-Item $libDst).Length / 1KB)
'업무 PC: HK_lib.ahk 저장 -> HK.ahk 저장 -> 두 파일을 모두 저장한 뒤 F12 (시작 툴팁에 [v' + $sv + ' · lib ' + $lv + '])'
exit 0

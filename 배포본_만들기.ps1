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
#  [실사용판] 2026-11-02 사용자 요청 ('오류 작성·디버깅 등 실사용에 필요 없는 것을 뺀 실사용판도' / 실행 로그도 뺌 - '실사용판은 다른 사람이 씀')
#   - 같은 원본에서 두 판을 함께 만듦 (기본 실행): 전체판 배포\HK_v7.ahk·배포\HK_lib.ahk (지금처럼 - 사용자 본인) + 실사용판 배포\실사용\HK.ahk·배포\실사용\HK_lib.ahk (다른 사람 - 업무 PC 이름 그대로)
#     · 판 번호는 같음 / 실사용판 시작 툴팁 끝에 '실사용 준비' (원본 표시로 바꾼 글)
#   - 원본의 주석 표시로 실사용판에서만 빼거나 바꿈 (전체판에서는 그냥 주석이라 빠짐 - 표시를 넣어도 전체판 결과는 같음)
#     · 줄 전체 주석 ';@실사용 빼기 시작' … ';@실사용 빼기 끝' : 그 사이 줄을 모두 뺌 (구역은 겹쳐 쓰지 않음)
#     · 코드 줄 끝 주석 ';@실사용 빼기[ 설명]'                 : 그 줄을 뺌
#     · 코드 줄 끝 주석 ';@실사용 대신: 코드'                  : 그 줄을 '코드'로 바꿈 (코드 뒤 ' ;' 주석은 빠짐)
#     · 줄 전체 주석 ';@실사용 넣기: 코드'                     : 그 자리에 '코드' 한 줄을 넣음
#     · 표시는 그 줄의 첫 주석이 ';@실사용'으로 시작할 때만 / 그 밖에 ';@실사용' 글자가 든 줄(설명 주석·뒤쪽 주석·글자 안)은 멈춤 - 주석 문구를 바꿈
#     · 괄호 이어쓰기 구역 안·구역을 여는 줄에는 쓰지 않음 / 라이브러리에는 쓰지 않음 (두 판이 같은 HK_lib.ahk - 점검 gap-2) (어기면 두 판 모두 만들지 않고 멈춤)
#   - 실사용판 검사 (전체판과 같은 판·겹침·문법(+ #Warn 두 줄) 검사 + 아래 기계 검사) - 하나라도 실패하면 네 파일 모두 바꾸지 않음
#     · 겹침: 전체판 검사(원본 줄)에 더해 실사용판 줄로도 다시 봄 ('대신:'·'넣기:'로 만든 맨 앞 'global …:='·함수 - 점검 deploy-4)
#     · 기계 검사(LiteCheck, 점검 2026-11-02로 보탬):
#       ① 뺀 이름: 전체판 실행 파일에 정의가 있고(줄 맨 앞 함수·클래스, 클래스 안 4칸 static·메서드·속성, 줄 맨 앞 global) 실사용판 두 파일에는 없는 이름을
#          저절로 모아, 실사용판에 그 이름('.이름' 포함 - 예: FlowScan.kept)이 남으면 실패 (글자 안·'이름:' 객체 키는 봄 밖)
#       ② 파일 쓰기: FileOpen·FileAppend·FileDelete·FileCopy·FileMove·FileRecycle(Empty)·FileSetAttrib·FileSetTime·FileCreateShortcut·FileInstall·Dir… /
#          IniWrite·IniDelete는 대상이 HudIniFile일 때만 (두 파일) / logs 폴더·'.log' 이름 (두 파일)
#       ③ 안내 글: '로그'(프로그램·로그인 빼고)·'오류 파일'이 든 줄 (두 파일 - Log( 부르기만 있는 줄과 옵션 키 이름 "로그"·"로그보관일" 글자는 봄 밖)
#       ④ 라이브러리 진단 이름(DumpEls·WantFromText·StepWaitLog·decTick 등)을 실행 파일이 부름 / Log 몸통이 빈 함수 한 개
#       ⑤ 줄 구조: 중괄호 없는 if·else·try·loop·for·while·catch·finally 머리 줄 바로 아래 줄, 이어 쓰기 줄('.'·','·'&&'·'||'·'?'·':'·and·or로 시작
#          또는 '(' 구역) 바로 앞 줄이 전체판과 다른 원본 줄이면 실패 (빼거나 바꾼 줄이 다른 문장에 붙는 실수 - 점검 deploy-1)
#     · 라이브러리: 실사용판 HK_lib.ahk 글자가 전체판과 다르면 실패
#   - 백업은 같은 배포\백업\에 '실사용_' 접두 (예: 실사용_HK_v0.1.0_시각.ahk) / 바꾸기는 네 파일을 한 묶음으로 (실패하면 모두 되돌림 - 처음 만든 배포\실사용 폴더도 지움)
#   - 오류 줄 찾기: 전체판은 -Line (지금처럼), 실사용판(다른 사람 PC) 오류 창 줄은 -Line 줄번호 -Lite [-Lib]
#
#  [사용] 개발 폴더에서
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1
#     -> v7 전체판 두 배포본 + 실사용판 두 배포본(배포\실사용\) 만들기 (검사 통과 -> 기존 배포본 백업 -> 바꿈) / 줄 수·크기·판 표시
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
#   powershell -ExecutionPolicy Bypass -File 배포본_만들기.ps1 -Line 1234 -Lite [-Lib] [-From …]
#     -> 실사용판(배포\실사용\HK.ahk·HK_lib.ahk - 다른 사람 PC) 오류 창의 줄이 원본 몇 줄인지 (2026-11-02 점검 text-2 / 대신·넣기 줄은 표시 줄로 알려 줌)
#   -Root <폴더>: 시험용 - 원본·배포 폴더를 그 폴더 기준으로 (기본은 이 스크립트가 있는 폴더)
#   -NoLite: 시험용 (t9) - 전체판만 만들고 실사용판은 만들지도 검사하지도 않음 (평소에 쓰지 않음 - 실사용판이 낡음)
#   -LiteSource <파일>: 시험용 (make_t11) - 표시만 적용하고 들여쓰기·주석은 남긴 '임시 실사용 원본'(실행 파일)을 그 파일에 쓰고 끝 (배포본은 안 바꿈)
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
param([int]$Line = 0, [string]$From = '', [switch]$Lib, [switch]$V6, [string]$Root = '', [switch]$Lite, [switch]$NoLite, [string]$LiteSource = '')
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

# 원본 -> { out: 배포본 줄, map: 배포본 줄 -> 원본 줄, lines: 원본 줄, count: 원본 줄 수, marks: 실사용판 표시 수 } (v6 스크립트의 빼는 규칙 그대로)
#  - -Lite (2026-11-02): 실사용판 - 머리 [실사용판]의 표시대로 빼고 바꿈 / 없으면 전체판 (표시는 주석이라 그냥 빠짐 - 표시 모양 검사는 두 판 모두)
#  - 실사용판 줄의 map은 그 줄을 만든 원본 줄 (넣기 줄은 표시 줄) - 실사용판 검사·-Line -Lite에 씀
#  - 2026-11-02 점검: src = 원본 꼴 줄(들여쓰기 + 내보낸 코드 - 정의·겹침 검사) / txt = 이어쓰기 구역 안 글자 줄인지(참이면 코드 아님)
#    / lsrc = '임시 실사용 원본'(-Lite만 - 표시만 적용, 들여쓰기·주석·빈 줄 그대로, -LiteSource·make_t11 흉내 실행용)
$liteTag = ';@실사용'
function Strip([string]$path, [switch]$Lite) {
    $src = [System.IO.File]::ReadAllText($path, $enc) -split "`n"
    $cnt = $src.Count
    if ($cnt -gt 0 -and $src[$cnt - 1] -eq '') { $cnt-- }   # 마지막 줄바꿈 뒤 빈 조각은 줄로 세지 않음
    $o = New-Object System.Collections.Generic.List[string]
    $mp = New-Object System.Collections.Generic.List[int]
    $sl = New-Object System.Collections.Generic.List[string]
    $tx = New-Object System.Collections.Generic.List[bool]
    $ls = New-Object System.Collections.Generic.List[string]
    $leaf = Split-Path -Leaf $path
    $inCont = $false
    $skipAt = 0                                       # 실사용판 빼기 구역을 연 원본 줄 (0 = 구역 밖)
    $marks = [pscustomobject]@{ region = 0; line = 0; swap = 0; add = 0 }
    for ($ix = 0; $ix -lt $src.Count; $ix++) {
        $raw = $src[$ix].TrimEnd("`r")
        $tr = $raw.Trim()
        $ind = $raw.Substring(0, $raw.Length - $raw.TrimStart().Length)   # 들여쓰기
        $drop = ($Lite -and $skipAt -gt 0)            # 실사용판 빼기 구역 안 = 내보내지 않음
        if ($inCont) {                                # 구역 안은 글자 그대로 (끝 줄 ')' 포함)
            if ($raw.Contains($liteTag)) { Fail ("{0} {1}줄: 괄호 이어쓰기 구역 안에 실사용판 표시 '{2}'가 있음 (구역 안은 글자 그대로라 표시로 쓸 수 없음 - 만들지 않음)" -f $leaf, ($ix + 1), $liteTag) }
            if (-not $drop) { $o.Add($raw); $mp.Add($ix + 1); $sl.Add($raw); $tx.Add(-not $tr.StartsWith(')')); if ($Lite -and $ix -lt $cnt) { $ls.Add($raw) } }
            if ($tr.StartsWith(')')) { $inCont = $false }
            continue
        }
        if ($tr.StartsWith('/*')) { Fail ("{0} {1}줄에 블록 주석 '/*'가 있어 만들지 않음 (';' 주석으로 바꿔 주세요)" -f $leaf, ($ix + 1)) }
        $m = [regex]::Match($raw, '(^|[ \t]);')
        $code = $(if ($m.Success) { $raw.Substring(0, $m.Index) } else { $raw }).Trim()
        $out = $code                                  # 이 줄에서 내보낼 코드 ('' = 없음)
        $lsLine = $raw                                # 임시 실사용 원본에 넣을 줄 ($null = 넣지 않음)
        if ($raw.Contains($liteTag)) {                # [실사용판 표시] 머리 [실사용판] 설명
            $at = '{0} {1}줄' -f $leaf, ($ix + 1)
            $cmt = $(if ($m.Success) { $raw.Substring($m.Index).TrimStart() } else { '' })
            if (-not $cmt.StartsWith($liteTag, [StringComparison]::Ordinal)) {   # 점검 deploy-8: 첫 주석이 표시로 시작하지 않음 (설명 주석·뒤쪽 주석·글자 안)
                Fail ("{0}: 표시가 아닌 곳에 '{1}' 글자가 있음 - 주석 문구를 바꿔 주세요 (표시는 그 줄의 첫 주석이 '{1} …'으로 시작할 때만 - 만들지 않음)" -f $at, $liteTag)
            }
            $mk = [regex]::Match($cmt, '^;@실사용 (빼기 시작|빼기 끝|빼기|대신:|넣기:)(.*)$')
            if (-not $mk.Success -or ($mk.Groups[1].Value -like '빼기*' -and $mk.Groups[2].Value -ne '' -and $mk.Groups[2].Value -notmatch '^[ \t]')) {
                Fail ("{0}: 실사용판 표시를 알 수 없음 - 그 줄의 첫 주석이 ';@실사용 빼기 시작'·';@실사용 빼기 끝'·';@실사용 넣기: 코드'(줄 전체 주석) 또는 ';@실사용 빼기'·';@실사용 대신: 코드'(코드 줄 끝)여야 함 (만들지 않음)" -f $at)
            }
            $kind = $mk.Groups[1].Value; $rest = $mk.Groups[2].Value
            $onCode = ($kind -eq '빼기' -or $kind -eq '대신:')
            if ($onCode -and $code -eq '') { Fail ("{0}: ';@실사용 {1}'는 코드 줄 끝에만 씀 (줄 전체 주석이면 '빼기 시작'·'빼기 끝'·'넣기:' - 만들지 않음)" -f $at, $kind) }
            if (-not $onCode -and $code -ne '') { Fail ("{0}: ';@실사용 {1}'는 줄 전체 주석으로만 씀 (코드 줄 끝이면 '빼기'·'대신:' - 만들지 않음)" -f $at, $kind) }
            if ($kind -ne '빼기 끝' -and $skipAt -gt 0) { Fail ("{0}: 실사용판 빼기 구역({1}줄부터) 안에 다른 표시가 있음 (구역은 겹쳐 쓰지 않음 - 만들지 않음)" -f $at, $skipAt) }
            if ($code.StartsWith('(') -and -not $code.Contains(')')) { Fail ("{0}: 이어쓰기 구역을 여는 줄에는 실사용판 줄 표시를 쓰지 않음 (구역 전체를 '빼기 시작'·'빼기 끝'으로 - 만들지 않음)" -f $at) }
            if ($kind -eq '빼기 시작') { $skipAt = $ix + 1; $marks.region++; continue }
            if ($kind -eq '빼기 끝') {
                if ($skipAt -eq 0) { Fail ("{0}: ';@실사용 빼기 끝' 앞에 '빼기 시작'이 없음 (만들지 않음)" -f $at) }
                $skipAt = 0; continue
            }
            if ($kind -eq '빼기') {
                $marks.line++
                if ($Lite) { $out = ''; $lsLine = $null }
            } else {                                  # 대신: / 넣기: -> 뒤 코드 (그 코드 뒤 ' ;' 주석은 뺌)
                $rm = [regex]::Match($rest, '(^|[ \t]);')
                $rep = $(if ($rm.Success) { $rest.Substring(0, $rm.Index) } else { $rest }).Trim()
                if ($rep -eq '') { Fail ("{0}: ';@실사용 {1}' 뒤 코드가 비어 있음 (줄을 빼려면 ';@실사용 빼기' - 만들지 않음)" -f $at, $kind) }
                if ($rep.StartsWith('(') -and -not $rep.Contains(')')) { Fail ("{0}: ';@실사용 {1}' 코드로 이어쓰기 구역을 열지 않음 (만들지 않음)" -f $at, $kind) }
                if ($kind -eq '대신:') { $marks.swap++ } else { $marks.add++ }
                if ($Lite) { $out = $rep; $lsLine = $ind + $rep + $(if ($kind -eq '대신:') { '   ; (실사용판 대신 줄)' } else { '   ; (실사용판 넣기 줄)' }) }
            }
        }
        if ($drop) {                                  # 빼기 구역 안: 이어쓰기 구역 시작만 따라감 (구역 안 글자를 코드로 읽지 않게)
            if ($code.StartsWith('(') -and -not $code.Contains(')')) { $inCont = $true }
            continue
        }
        if ($Lite -and $null -ne $lsLine -and $ix -lt $cnt) { $ls.Add($lsLine) }   # 빈 줄·주석 줄도 그대로 (마지막 빈 조각은 빼고)
        if ($out -eq '') { continue }
        if ($out.StartsWith('(')) {
            if (-not $out.Contains(')')) { $inCont = $true }
            elseif ($out -match '^\([ \t]*(?:Join[^ \t]*|LTrim[^ \t]*|RTrim[^ \t]*|Comments|Comment|Com|C|`)(?:[ \t]+(?:Join[^ \t]*|LTrim[^ \t]*|RTrim[^ \t]*|Comments|Comment|Com|C|`))*[ \t]*$') {
                Fail ("{0} {1}줄: 이어쓰기 구역 옵션 줄에 ')'가 들어 있어 만들지 않음 (AutoHotkey는 구역으로 보지만 이 스크립트는 구역 끝을 정할 수 없음 - 옵션은 ')' 없이 써 주세요)" -f $leaf, ($ix + 1))
            }
        }
        $o.Add($out); $mp.Add($ix + 1); $sl.Add($ind + $out); $tx.Add($false)
    }
    if ($inCont) { Fail ('{0}: 괄호 이어쓰기 구역이 닫히지 않음 (원본 확인 필요)' -f $leaf) }
    if ($skipAt -gt 0) { Fail ("{0} {1}줄의 ';@실사용 빼기 시작' 구역이 닫히지 않음 (';@실사용 빼기 끝' 필요 - 만들지 않음)" -f $leaf, $skipAt) }
    return [pscustomobject]@{ out = $o; map = $mp; lines = $src; count = $cnt; marks = $marks; src = $sl; txt = $tx; lsrc = $ls }
}
# [실사용판 기계 검사] 2026-11-02 (점검 뒤 보탬) - 머리 [실사용판] ①~⑤ -> 걸린 줄 목록 (빈 목록 = 통과)
#  - $fe·$le: 전체판·실사용판 실행 파일 Strip 결과 / $ll: 실사용판 라이브러리 Strip 결과 (라이브러리는 표시가 없어 전체판과 같음 - 따로 확인)
#  - 줄 번호는 실사용판 배포본 줄 + 원본 줄
# 글자(따옴표 안)를 비움 - 이름·함수 찾기에서 글자 안을 빼려고 ("…"·'…', 백틱 탈출 포함)
function NoStr([string]$s) { return [regex]::Replace($s, '"(?:[^"`]|`.)*"|''(?:[^''`]|`.)*''', '""') }
# 정의 이름 (원본 꼴 줄 - 들여쓰기 있음) -> @{ 소문자 이름 = 원래 이름 }
#  - 줄 맨 앞 함수 'Name(인자) {'·'Name(인자) =>' / 'class Name' / 클래스 안 4칸 'static Name('·'static Name :='·'Name('·'Name :=' / 줄 맨 앞 'global A := …, B := …'
#  - 인자 괄호는 한 겹까지 (줄 맨 앞 부르기 'SetTimer(() => …, 100)'를 정의로 보지 않게)
function DefNames($lines) {
    $n = @{}
    $inClass = $false
    foreach ($s in $lines) {
        if ($s -match '^class\s+([A-Za-z_]\w*)') { $inClass = $true; $n[$Matches[1].ToLower()] = $Matches[1]; continue }
        if ($s -eq '}') { $inClass = $false; continue }
        if ($s -match '^([A-Za-z_]\w*)\((?:[^()]|\([^()]*\))*\)\s*(?:=>|\{\s*$)') { $n[$Matches[1].ToLower()] = $Matches[1] }
        elseif ($inClass -and $s -match '^    (?:static\s+)?([A-Za-z_]\w*)\s*(?:\((?:[^()]|\([^()]*\))*\)\s*(?:=>|\{\s*$)|:=)') { $n[$Matches[1].ToLower()] = $Matches[1] }
        elseif ($s -match '^global\s') { foreach ($mm in [regex]::Matches($s, '(?:^global\s+|,\s*)([A-Za-z_]\w*)\s*:=')) { $n[$mm.Groups[1].Value.ToLower()] = $mm.Groups[1].Value } }
    }
    return $n
}
# IniWrite·IniDelete 대상이 HudIniFile인지 - rest: 글자를 비운 줄의 '(' 뒤 / argNo: 대상 인자 차례(0부터 - IniWrite 1, IniDelete 0)
function IniTargetOk([string]$rest, [int]$argNo) {
    $depth = 0; $arg = 0; $cur = ''
    foreach ($ch in $rest.ToCharArray()) {
        if ($depth -eq 0 -and ($ch -eq ',' -or $ch -eq ')')) {
            if ($arg -eq $argNo) { return ($cur.Trim() -eq 'HudIniFile') }
            if ($ch -eq ')') { return $false }
            $arg++; $cur = ''; continue
        }
        if ('([{'.IndexOf($ch) -ge 0) { $depth++ } elseif (')]}'.IndexOf($ch) -ge 0) { $depth-- }
        $cur += $ch
    }
    return $false   # 여러 줄에 걸친 부르기 등 - 대상을 확인 못 하면 실패로 봄
}
# 중괄호 없는 머리 줄 (다음 줄이 몸통) / 이어 쓰기 줄 (앞 줄에 붙음) - 배포본 줄(들여쓰기 없음)
function IsHeader([string]$t) {
    if ($t -match '\{\s*$') { return $false }
    if ($t -match '^(\}\s*)?(else\s+if\b|if\b|while\b|for\b|loop\b)') { return $true }
    if ($t -match '^(\}\s*)?(else|try|finally)$') { return $true }
    return ($t -match '^(\}\s*)?catch(\s+\w+)?(\s+as\s+\w+)?$')
}
function IsContLine([string]$t) {
    if ($t.StartsWith('(') -and -not $t.Contains(')')) { return $true }   # 괄호 이어쓰기 구역
    return ($t -match '^(\.(?![\d=])|,|&&|\|\||\?|:(?![:=])|and\s|or\s)')
}
function LiteCheck($fe, $le, $ll) {
    $bad = New-Object System.Collections.Generic.List[string]
    $fileRx = '(?<![\w.])(FileOpen|FileAppend|FileDelete|FileCopy|FileMove|FileRecycle|FileRecycleEmpty|FileSetAttrib|FileSetTime|FileCreateShortcut|FileInstall|DirCreate|DirDelete|DirCopy|DirMove)\('
    $iniRx = '(?<![\w.])(IniWrite|IniDelete)\('
    $logsRx = '(?i)\\logs(?![\w])|(?<![\w])logs\\|logs 폴더|\.log"'
    $guideRx = '(?<!프)로그(?!인)|오류 파일'
    $diagRx = '(?i)(?<![\w])(DumpEls|DumpTargets|DumpByType|DumpLive|DumpTook|WantFromText|StepWaitLog|decTag|decTick|decLen|decHwnd)(?![\w])'
    # ① 뺀 이름: 전체판 실행 파일 정의 - 실사용판 두 파일 정의 (같은 이름이 남아 있으면 봄 밖)
    $fullN = DefNames $fe.src
    $liteN = DefNames (@($le.src) + @($ll.src))
    $gone = @($fullN.Keys | Where-Object { -not $liteN.ContainsKey($_) } | ForEach-Object { $fullN[$_] } | Sort-Object)
    $goneRx = $(if ($gone.Count) { [regex]::new('(?<![\w])(' + (($gone | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')(?![\w])(?!:(?!=))', [Text.RegularExpressions.RegexOptions]::IgnoreCase) } else { $null })
    foreach ($pr in @(@{ name = 'HK.ahk'; st = $le; exe = $true }, @{ name = 'HK_lib.ahk'; st = $ll; exe = $false })) {
        for ($ix = 0; $ix -lt $pr.st.out.Count; $ix++) {
            $line = $pr.st.out[$ix]
            $isText = $pr.st.txt[$ix]
            $whys = @()
            if (-not $isText) {
                $code = NoStr $line
                if ($null -ne $goneRx -and ($mm = $goneRx.Match($code)).Success) { $whys += ("실사용판에서 뺀 이름 '{0}'을 씀" -f $mm.Groups[1].Value) }
                if ($code -match $fileRx) { $whys += '파일 쓰기' }
                foreach ($im in [regex]::Matches($code, $iniRx)) {
                    if (-not (IniTargetOk $code.Substring($im.Index + $im.Length) $(if ($im.Groups[1].Value -eq 'IniWrite') { 1 } else { 0 }))) { $whys += ('파일 쓰기 ({0}는 HudIniFile만)' -f $im.Groups[1].Value) }
                }
                if ($pr.exe -and $code -match $diagRx) { $whys += '라이브러리 진단 이름' }
            }
            if ($line -match $logsRx) { $whys += "logs 폴더·'.log' 파일 이름" }
            if ($line -notmatch '^(try )?Log\(.*\)$' -and ($line -replace '"로그(보관일)?"', '""') -match $guideRx) { $whys += '로그·오류 파일 안내 글' }
            foreach ($w in $whys) {
                $t = $line; if ($t.Length -gt 80) { $t = $t.Substring(0, 80) + '…' }
                $bad.Add(('{0} {1}줄(원본 {2}줄) ({3}): {4}' -f $pr.name, ($ix + 1), $pr.st.map[$ix], $w, $t))
            }
        }
    }
    # ④ Log 몸통이 빈 함수 한 개
    $exeOut = $le.out
    $logAt = @(); for ($ix = 0; $ix -lt $exeOut.Count; $ix++) { if ($exeOut[$ix] -cmatch '^Log\(.*\)\s*\{$') { $logAt += $ix } }   # 정의 줄만 (부르는 줄도 들여쓰기가 없어 'Log('로 시작함)
    if ($logAt.Count -ne 1) { $bad.Add(('HK.ahk: Log 함수 정의가 {0}개 (1개여야 함)' -f $logAt.Count)) }
    elseif ($exeOut[$logAt[0]] -cne 'Log(msg, rawTail := "") {' -or $logAt[0] + 1 -ge $exeOut.Count -or $exeOut[$logAt[0] + 1] -cne '}') { $bad.Add(('HK.ahk {0}줄: Log 몸통이 비어 있지 않음 (실사용판은 아무것도 쓰지 않는 빈 Log)' -f ($logAt[0] + 1))) }
    # ⑤ 줄 구조 (점검 deploy-1): 중괄호 없는 머리 줄 바로 아래 / 이어 쓰기 줄 바로 앞이 전체판과 같은 원본 줄인지 (넣기 줄은 전체판에 없어 봄 밖)
    $fullAt = @{}; for ($j = 0; $j -lt $fe.map.Count; $j++) { $fullAt[$fe.map[$j]] = $j }
    for ($i = 0; $i -lt $le.out.Count; $i++) {
        if ($le.txt[$i] -or -not $fullAt.ContainsKey($le.map[$i])) { continue }
        $j = $fullAt[$le.map[$i]]
        $t = $le.out[$i]
        if (IsHeader $t) {
            $nl = $(if ($i + 1 -lt $le.out.Count) { $le.map[$i + 1] } else { 0 })
            $nf = $(if ($j + 1 -lt $fe.out.Count) { $fe.map[$j + 1] } else { 0 })
            if ($nl -ne $nf) { $bad.Add(('HK.ahk {0}줄(원본 {1}줄) (줄 구조): 중괄호 없는 머리 줄 바로 아래가 실사용판에서 바뀜 (전체판 원본 {2}줄 -> 실사용판 원본 {3}줄) - 머리 줄째 빼거나 몸통을 중괄호로: {4}' -f ($i + 1), $le.map[$i], $nf, $nl, $t)) }
        }
        if (IsContLine $t) {
            $pl = $(if ($i -gt 0) { $le.map[$i - 1] } else { 0 })
            $pf = $(if ($j -gt 0) { $fe.map[$j - 1] } else { 0 })
            if ($pl -ne $pf) { $bad.Add(('HK.ahk {0}줄(원본 {1}줄) (줄 구조): 이어 쓰기 줄 바로 앞 줄이 실사용판에서 바뀜 (전체판 원본 {2}줄 -> 실사용판 원본 {3}줄) - 앞 줄과 함께 빼거나 바꾸기: {4}' -f ($i + 1), $le.map[$i], $pf, $pl, $t)) }
        }
    }
    return $bad
}
function VerOf($out, [string]$name) {
    $hit = $out | Where-Object { $_ -match ('^global\s+' + $name + '\s*:=\s*"([^"]*)"') } | Select-Object -First 1
    if ($hit -and $hit -match '"([^"]*)"') { return $Matches[1] }
    return ''
}
function TextOf($out) { return ($out -join "`n") + "`n" }
# 배포\ 아래 경로 (안내용 - 'HK_lib.ahk' / 실사용판 '실사용\HK_lib.ahk')
function DepName([string]$p) {
    if ($p.StartsWith($depDir + '\', [StringComparison]::OrdinalIgnoreCase)) { return $p.Substring($depDir.Length + 1) }
    return (Split-Path -Leaf $p)
}
# 이미 있는 배포 파일을 백업 -> 백업 경로 (판은 그 파일의 verName 줄에서 / 없으면 '미상')
#  - prefix (2026-11-02 실사용판): 백업 이름 앞에 붙임 ('실사용_' - 실사용판 HK.ahk·HK_lib.ahk가 전체판·v6 백업 이름과 섞이지 않게)
function Backup([string]$dst, [string]$verName, [string]$stamp, [string]$prefix = '') {
    if (-not (Test-Path -LiteralPath $dst)) { return '' }
    $old = [System.IO.File]::ReadAllText($dst, $enc)
    $vm = [regex]::Match($old, '(?m)^global\s+' + $verName + '\s*:=\s*"([^"]+)"')
    $ver = $(if ($vm.Success) { $vm.Groups[1].Value } else { '미상' })
    New-Item -ItemType Directory -Force -Path $bakDir | Out-Null
    $base = $prefix + [System.IO.Path]::GetFileNameWithoutExtension($dst)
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
#  - 2026-11-02 실사용판: 검사 폴더가 여럿일 수 있음($chkDir 배열) / 안내의 파일 이름은 배포\ 아래 경로 (예: 실사용\HK_lib.ahk - 전체판 HK_lib.ahk와 가르려고)
#    / newDir(점검 deploy-5): 이번에 처음 만든 폴더(배포\실사용) - 되돌린 뒤 비어 있으면 지움
function Install($items, $chkDir, [string]$newDir = '') {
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
            $nm = DepName $it.dst
            try {
                if ($it.bak -ne '') { Copy-Item -LiteralPath $it.bak -Destination $it.dst -Force; $notes += ('되돌림: {0} <- {1}' -f $nm, $it.bak) }
                else { Remove-Item -LiteralPath $it.dst -Force; $notes += ('지움(전에 없던 파일): {0}' -f $nm) }
            } catch { $notes += ('⚠️ 되돌리기 실패: {0} - 백업 {1}을 직접 복사해 주세요 ({2})' -f $it.dst, $it.bak, $_.Exception.Message) }
        }
        foreach ($it in $items) { Remove-Item -LiteralPath ($it.dst + '.new') -Force -ErrorAction SilentlyContinue }
        foreach ($cd in @($chkDir)) { if ($cd -ne '' -and $null -ne $cd) { Remove-Item -LiteralPath $cd -Recurse -Force -ErrorAction SilentlyContinue } }
        if ($newDir -ne '' -and (Test-Path -LiteralPath $newDir) -and -not (Get-ChildItem -LiteralPath $newDir -Force | Select-Object -First 1)) {
            try { Remove-Item -LiteralPath $newDir -Force; $notes += ('지움(이번에 처음 만든 빈 폴더): {0}' -f (DepName $newDir)) } catch { }
        }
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
if ($Lite -and $Line -le 0) { Fail '-Lite는 -Line과 함께만 씁니다 (실사용판 배포본은 기본 실행이 전체판과 함께 만듦)' }
if ($Lite -and $V6) { Fail '-Lite와 -V6은 함께 쓰지 않습니다 (실사용판은 v7만)' }
if (($NoLite -or $LiteSource -ne '') -and ($V6 -or $Line -gt 0 -or $Lib)) { Fail '-NoLite·-LiteSource는 v7 만들기 시험용 (-V6·-Line·-Lib과 함께 쓰지 않음)' }
if ($V6) {
    $srcPath = Join-Path $here 'salesforce_auto_v6.ahk'; $dstPath = Join-Path $depDir 'HK.ahk'; $verName = 'ScriptVersion'; $kind = 'v6 (한 파일)'
} elseif ($Lib) {
    $srcPath = Join-Path $here 'hk_lib_v7.ahk'; $dstPath = Join-Path $depDir 'HK_lib.ahk'; $verName = 'HKLibVersion'; $kind = 'v7 라이브러리 (업무 PC HK_lib.ahk)'
} else {
    $srcPath = Join-Path $here 'salesforce_auto_v7.ahk'; $dstPath = Join-Path $depDir 'HK_v7.ahk'; $verName = 'ScriptVersion'; $kind = 'v7 실행 파일 (업무 PC HK.ahk)'
}
if ($Lite) {   # 실사용판 배포본 (점검 text-2 2026-11-02)
    $dstPath = Join-Path (Join-Path $depDir '실사용') (Split-Path -Leaf $(if ($Lib) { 'HK_lib.ahk' } else { 'HK.ahk' }))
    $kind = '실사용판 ' + $kind + ' - 배포\실사용\' + (Split-Path -Leaf $dstPath)
}

# ---------- -Line: 배포본 줄 -> 원본 줄 ----------
if ($Line -gt 0) {
    $calcPath = $(if ($From -ne '') { (Resolve-Path -LiteralPath $From).Path } else { $srcPath })
    $st = Strip $calcPath -Lite:$Lite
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
            ('   cmd /c "git show v판:{0} > %TEMP%\hk_old.ahk"   ->   -Line 줄번호{1}{2} -From $env:TEMP\hk_old.ahk' -f (Split-Path -Leaf $srcPath), $(if ($Lib) { ' -Lib' } elseif ($V6) { ' -V6' } else { '' }), $(if ($Lite) { ' -Lite' } else { '' }))
            if ($null -ne $dep) {
                $dl = $dep -split "`n"
                if ($Line -le $dl.Count) { "  {0} {1}줄 글자: {2}" -f (Split-Path -Leaf $dstPath), $Line, $dl[$Line - 1] }
            }
        }
    }
    "원본: {0} / {1}: {2}" -f (Split-Path -Leaf $calcPath), $verName, (VerOf $st.out $verName)
    if ($Lite) { '  -> 실사용판 PC 판(시작 툴팁 v… · lib … 실사용 준비)이 이 판과 같을 때만 아래 줄이 맞습니다 (다르면 그 판 원본을 -From으로)' }
    else { '  -> 업무 PC 판(시작 툴팁 [v… · lib …]·로그 파일 이름 auto_날짜_v버전.log)이 이 판과 같을 때만 아래 줄이 맞습니다 (다르면 그 판 원본을 -From으로)' }
    '  -> 오류 창의 파일 이름이 HK_lib.ahk면 -Lib, HK.ahk면 -Lib 없이 (v6 판이면 -V6)'
    if ($Lite) { '  -> 실사용판 기준 (-Lite)' } else { '  -> 전체판 기준 (실사용판 PC 오류 창 줄이면 -Lite를 붙임 - 줄 번호가 다름)' }
    if ($Line -le $st.map.Count) {
        $o = $st.map[$Line - 1]
        "배포본 {0}줄 = 원본 {1}줄" -f $Line, $o
        "  (이 원본으로 만든) 배포본 글자: {0}" -f $st.out[$Line - 1]
        "  원본 글자  : {0}" -f $st.lines[$o - 1].Trim()
        if ($Lite -and $st.lines[$o - 1].Contains($liteTag)) { '  (실사용판 표시 줄 - 대신·넣기로 바꾼 글자가 위 배포본 글자)' }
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

# ---------- v7: 두 파일 x 두 판 (전체판 + 실사용판 - 2026-11-02 머리 [실사용판]) ----------
$exeSrc = Join-Path $here 'salesforce_auto_v7.ahk'
$libSrc = Join-Path $here 'hk_lib_v7.ahk'
$exeDst = Join-Path $depDir 'HK_v7.ahk'
$libDst = Join-Path $depDir 'HK_lib.ahk'
$liteDir = Join-Path $depDir '실사용'
$exeLite = Join-Path $liteDir 'HK.ahk'       # 실사용판은 업무 PC 이름 그대로 (다른 사람에게 두 파일을 그대로 줌)
$libLite = Join-Path $liteDir 'HK_lib.ahk'
foreach ($p in @($exeSrc, $libSrc)) { if (-not (Test-Path -LiteralPath $p)) { Fail "원본 없음: $p" } }
# -LiteSource (시험용 - make_t11): 표시만 적용하고 들여쓰기·주석은 남긴 임시 실사용 원본(실행 파일)만 쓰고 끝
if ($LiteSource -ne '') {
    $lsr = Strip $exeSrc -Lite
    [System.IO.File]::WriteAllText($LiteSource, ($lsr.lsrc -join "`n") + "`n", $enc)
    "임시 실사용 원본: {0} ({1}줄 - 표시만 적용, 들여쓰기·주석 그대로 / 시험용, 배포본은 안 바꿈)" -f $LiteSource, $lsr.lsrc.Count
    exit 0
}
$doLite = -not $NoLite   # -NoLite: 시험용 (t9 - 표시를 지운 원본으로 전체판이 같은지 볼 때) - 실사용판은 만들지도 검사하지도 않음
$se = Strip $exeSrc
$sl = Strip $libSrc
if ($doLite) { $le = Strip $exeSrc -Lite; $ll = Strip $libSrc -Lite }
# #Include 줄 바꾸기 (정확히 1줄 - 두 판 모두)
$incSets = @(@{ st = $se; tag = '' }); if ($doLite) { $incSets += @{ st = $le; tag = '실사용판 ' } }
foreach ($pr in $incSets) {
    $incAt = @()
    for ($ix = 0; $ix -lt $pr.st.out.Count; $ix++) { if ($pr.st.out[$ix] -match $incSrcRx) { $incAt += $ix } }
    if ($incAt.Count -ne 1) { Fail ("{0}실행 파일의 '#Include %A_ScriptDir%\hk_lib_v7.ahk' 줄이 {1}개 - 정확히 1줄이어야 배포본에서 HK_lib.ahk로 바꿀 수 있음 (만들지 않음)" -f $pr.tag, $incAt.Count) }
    $pr.st.out[$incAt[0]] = $incDep
}
# 판
$sv = VerOf $se.out 'ScriptVersion'; $want = VerOf $se.out 'HKLibWant'; $lv = VerOf $sl.out 'HKLibVersion'
"판: ScriptVersion {0} / HKLibWant {1} / HKLibVersion {2}" -f $sv, $want, $lv
if ($sv -eq '' -or $want -eq '' -or $lv -eq '') { Fail '판 줄(ScriptVersion·HKLibWant·HKLibVersion)을 찾지 못함 - 만들지 않음' }
if ($lv -ne $want) { Fail ("HKLibVersion({0}) != HKLibWant({1}) - 두 판을 같게 올린 뒤 다시 (만들지 않음)" -f $lv, $want) }
if ($doLite) {
    $svL = VerOf $le.out 'ScriptVersion'; $wantL = VerOf $le.out 'HKLibWant'; $lvL = VerOf $ll.out 'HKLibVersion'
    if ($svL -ne $sv -or $wantL -ne $want -or $lvL -ne $lv) { Fail ("실사용판 판 줄이 전체판과 다름 (ScriptVersion {0} / HKLibWant {1} / HKLibVersion {2}) - 판 줄에는 실사용판 표시를 쓰지 않음 (만들지 않음)" -f $svL, $wantL, $lvL) }
}
# 겹침 (원본 줄로 / 실사용판은 실사용판 줄로도 다시 - 점검 deploy-4: 대신·넣기로 만든 맨 앞 global·함수)
function OverlapCheck($gExe, $gLib, $dExe, $dLib, [string]$tag) {
    $gBoth = @($gExe.Keys | Where-Object { $gLib.ContainsKey($_) })
    if ($gBoth.Count) { Fail ("{0}두 파일 맨 앞 'global 이름 :=' 겹침 {1}개: {2} - 초기값은 한 파일에서만 (만들지 않음)" -f $tag, $gBoth.Count, ($gBoth -join ', ')) }
    # 한 파일 안 두 번 (7.5.0 점검 gap1: 전역 13개가 실행 파일로 와서 두 파일 사이 비교로는 못 잡음 - AHK는 경고 없이 나중 줄로 덮음)
    $gDup = @(@($gExe.Keys | Where-Object { $gExe[$_] -gt 1 }) + @($gLib.Keys | Where-Object { $gLib[$_] -gt 1 }))
    if ($gDup.Count) { Fail ("{0}한 파일 안 맨 앞 'global 이름 :=' 두 번 {1}개: {2} - 초기값은 한 곳에서만 (만들지 않음)" -f $tag, $gDup.Count, ($gDup -join ', ')) }
    $dBoth = @($dExe.Keys | Where-Object { $dLib.ContainsKey($_) })
    if ($dBoth.Count) { Fail ("{0}두 파일 함수·클래스 이름 겹침 {1}개: {2} (만들지 않음)" -f $tag, $dBoth.Count, ($dBoth -join ', ')) }
}
$ge = Globals $se.lines; $gl = Globals $sl.lines
$de = Defs $se.lines; $dl2 = Defs $sl.lines
OverlapCheck $ge $gl $de $dl2 ''
if ($doLite) { OverlapCheck (Globals $le.src) (Globals $ll.src) (Defs $le.src) (Defs $ll.src) '실사용판 ' }
"겹침 검사: 통과 (global 실행 파일 {0}·라이브러리 {1} / 정의 {2}·{3}){4}" -f $ge.Count, $gl.Count, $de.Count, $dl2.Count, $(if ($doLite) { ' - 실사용판 줄로도 통과' } else { '' })
# 실사용판 표시·라이브러리·기계 검사 (문법 검사 전 - 빠름)
if ($doLite) {
    "실사용판 표시: 실행 파일 구역 {0} · 줄 빼기 {1} · 대신 {2} · 넣기 {3}" -f $le.marks.region, $le.marks.line, $le.marks.swap, $le.marks.add
    $lmk = $ll.marks.region + $ll.marks.line + $ll.marks.swap + $ll.marks.add
    if ($lmk -gt 0) { Fail ("라이브러리 hk_lib_v7.ahk에 실사용판 표시 {0}개 - 라이브러리에는 쓰지 않음 (두 판이 같은 HK_lib.ahk - 점검 gap-2, 만들지 않음)" -f $lmk) }
    if ((TextOf $ll.out) -cne (TextOf $sl.out)) { Fail '실사용판 HK_lib.ahk가 전체판과 다름 (두 판이 같은 라이브러리여야 함 - 만들지 않음)' }
    $liteBad = LiteCheck $se $le $ll
    if ($liteBad.Count) { Fail ("실사용판 기계 검사: 실패 {0}건 - 배포본은 바꾸지 않음 (원본에 ';@실사용' 표시로 빼거나 바꿀 곳 - 줄은 실사용판 배포본 줄)`n{1}" -f $liteBad.Count, (@($liteBad | Select-Object -First 20) -join "`n")) }
    '실사용판 기계 검사: 통과 (뺀 이름·파일 쓰기·logs·로그 안내 글·진단 이름 없음 / Log 몸통 비어 있음 / 줄 구조 같음 / 라이브러리 같음)'
}
# 문법 검사 (업무 PC 이름으로 같은 폴더에 - 전체판 다음 실사용판)
$exeText = TextOf $se.out; $libText = TextOf $sl.out
$chk = Join-Path $env:TEMP ('hk_v7_check_' + $stamp)
New-Item -ItemType Directory -Force -Path $chk | Out-Null
[System.IO.File]::WriteAllText((Join-Path $chk 'HK.ahk'), $exeText + $warnTail, $enc)   # 검사 사본만 끝에 #Warn 두 줄 (X3 - 라이브러리 경고도 이 줄을 따름)
[System.IO.File]::WriteAllText((Join-Path $chk 'HK_lib.ahk'), $libText, $enc)
$why = Validate (Join-Path $chk 'HK.ahk')
if ($why -ne '') { Fail ("문법 검사: 실패 - 배포본은 바꾸지 않음 (검사 사본은 {0} - HK.ahk 끝 #Warn 두 줄은 검사용)`n{1}" -f $chk, $why) }
'문법 검사: 통과 (HK.ahk + HK_lib.ahk)'
# 실사용판 검사 사본 줄 -> 원본 줄 (문법 검사 실패 안내용 - 오류 글의 'HK.ahk (줄)'·'HK_lib.ahk (줄)')
function MapHint([string]$text, $st, [string]$fileName) {
    $hints = @()
    foreach ($mm in [regex]::Matches($text, '\\' + [regex]::Escape($fileName) + ' \((\d+)\)')) {
        $n = [int]$mm.Groups[1].Value
        if ($n -ge 1 -and $n -le $st.map.Count) { $hints += ('{0} {1}줄 = 원본 {2}줄' -f $fileName, $n, $st.map[$n - 1]) }
    }
    return @($hints | Select-Object -Unique)
}
$chkL = ''
if ($doLite) {
    $exeTextL = TextOf $le.out; $libTextL = TextOf $ll.out
    $chkL = $chk + '_실사용'
    New-Item -ItemType Directory -Force -Path $chkL | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $chkL 'HK.ahk'), $exeTextL + $warnTail, $enc)
    [System.IO.File]::WriteAllText((Join-Path $chkL 'HK_lib.ahk'), $libTextL, $enc)
    $why = Validate (Join-Path $chkL 'HK.ahk')
    if ($why -ne '') {
        Remove-Item -LiteralPath $chk -Recurse -Force -ErrorAction SilentlyContinue   # 전체판 검사 사본은 통과 - 실사용판 사본만 남겨 봄
        $hint = @((MapHint $why $le 'HK.ahk') + (MapHint $why $ll 'HK_lib.ahk'))
        Fail ("문법 검사: 실사용판 실패 - 배포본은 바꾸지 않음 (검사 사본은 {0} - HK.ahk 끝 #Warn 두 줄은 검사용 / 원본 표시로 뺀 것을 아직 쓰는 곳)`n{1}{2}" -f $chkL, $why, $(if ($hint.Count) { "`n원본 줄: " + ($hint -join ' / ') } else { '' }))
    }
    '문법 검사: 통과 (실사용판 HK.ahk + HK_lib.ahk)'
}
$chkAll = @(@($chk, $chkL) | Where-Object { $_ -ne '' })
# 백업 -> 바꾸기 (네 파일 한 묶음 - 백업이 하나라도 실패하면 아무것도 바꾸지 않음 / 바꾸기가 하나라도 실패하면 모두 되돌림 - Install)
New-Item -ItemType Directory -Force -Path $depDir | Out-Null
$bkExeL = ''; $bkLibL = ''
try {
    $bkExe = Backup $exeDst 'ScriptVersion' $stamp
    $bkLib = Backup $libDst 'HKLibVersion' $stamp
    if ($doLite) {
        $bkExeL = Backup $exeLite 'ScriptVersion' $stamp '실사용_'
        $bkLibL = Backup $libLite 'HKLibVersion' $stamp '실사용_'
    }
} catch { Remove-Item -LiteralPath $chkAll -Recurse -Force -ErrorAction SilentlyContinue; Fail ("백업 실패 - 배포본은 바꾸지 않음: " + $_.Exception.Message) }
foreach ($b in @($bkExe, $bkLib, $bkExeL, $bkLibL)) { if ($b -ne '') { "백업: {0}" -f $b } }
$items = @(
    [pscustomobject]@{ dst = $libDst; text = $libText; bak = $bkLib },   # 라이브러리 먼저 (업무 PC 붙이는 순서와 같게)
    [pscustomobject]@{ dst = $exeDst; text = $exeText; bak = $bkExe }
)
$liteNew = ''
if ($doLite) {
    if (-not (Test-Path -LiteralPath $liteDir)) { $liteNew = $liteDir }   # 점검 deploy-5: 처음 만드는 폴더 - 바꾸기가 실패하면 빈 폴더를 지움
    try { New-Item -ItemType Directory -Force -Path $liteDir | Out-Null }
    catch { Remove-Item -LiteralPath $chkAll -Recurse -Force -ErrorAction SilentlyContinue; Fail ("실사용판 폴더(배포\실사용)를 만들지 못함 - 배포본은 바꾸지 않음: " + $_.Exception.Message) }
    $items += [pscustomobject]@{ dst = $libLite; text = $libTextL; bak = $bkLibL }
    $items += [pscustomobject]@{ dst = $exeLite; text = $exeTextL; bak = $bkExeL }
}
Install $items $chkAll $liteNew
Remove-Item -LiteralPath $chkAll -Recurse -Force
"실행 파일 {0}줄 {1}KB -> {2} {3}줄 {4}KB" -f $se.count, [Math]::Round((Get-Item $exeSrc).Length / 1KB), (Split-Path -Leaf $exeDst), $se.out.Count, [Math]::Round((Get-Item $exeDst).Length / 1KB)
"라이브러리 {0}줄 {1}KB -> {2} {3}줄 {4}KB" -f $sl.count, [Math]::Round((Get-Item $libSrc).Length / 1KB), (Split-Path -Leaf $libDst), $sl.out.Count, [Math]::Round((Get-Item $libDst).Length / 1KB)
if ($doLite) {
    "실사용판 실행 파일 -> {0} {1}줄 {2}KB (전체판보다 {3}줄 적음)" -f (DepName $exeLite), $le.out.Count, [Math]::Round((Get-Item $exeLite).Length / 1KB), ($se.out.Count - $le.out.Count)
    "실사용판 라이브러리 -> {0} {1}줄 {2}KB (전체판 HK_lib.ahk와 같음)" -f (DepName $libLite), $ll.out.Count, [Math]::Round((Get-Item $libLite).Length / 1KB)
} else {
    '⚠️ -NoLite: 실사용판은 만들지도 검사하지도 않았습니다 (시험용 - 평소에는 쓰지 않음, 배포\실사용은 그대로)'
}
'업무 PC: HK_lib.ahk 저장 -> HK.ahk 저장 -> 두 파일을 모두 저장한 뒤 F12 (시작 툴팁에 [v' + $sv + ' · lib ' + $lv + '])'
if ($doLite) { '다른 사람 PC(실사용판): 배포\실사용\HK_lib.ahk -> HK_lib.ahk 저장 -> 배포\실사용\HK.ahk -> HK.ahk 저장 -> 처음이면 HK.ahk 더블클릭(돌고 있으면 F12) (0.6.0부터 설정 파일 없음 - 처음에 물결(~) 메뉴 [F9] 설정 창에서 상담사 이름 넣기 / 시작 툴팁 끝 ''실사용 준비'')' }
exit 0

# [v7 전체 시험] 시험 파일을 지금 원본으로 다시 만들고(make_t*.ps1), 흉내 실행 시험을 모두 돌려 결과를 한 줄씩 보여 줌
#  - 창을 띄우지 않는 시험만(t3_real은 바탕화면·최상위 창만 읽기). 크롬 비교(uia_cache_test_v7)는 넣지 않음.
#  - t1_wait: WAIT 줄(단계 통과 기록) / (7.5.0: 점검 모드를 빼며 t8_diag·make_t8d·tools\check_readonly.ps1을 뺌)
#  - 7.5.0: 라이브러리 스텁 검사(lib_stub_test - 약속 이름만 흉내 낸 파일로 라이브러리를 /validate, 출력 0줄이어야 통과)
#  - 7.7.0: t10_keyq (조작키 선입력 - make_t10.ps1이 실행 파일 [파트 0-1]·EndMacro·HudRows·PopupManager.HandleKey를 뗌)
#  - 0.6.0 점검 C4 (2026-11-07): t13_status (make_t13.ps1 - HUD 상태 줄을 가짜 없이 그림, 화면에 띄우지 않는 숨은 Gui)
#  - 0.6.0 (2026-11-06): t12_settings (make_t12.ps1 - 통합 설정 창의 저장 형식·기본값·저장 계획·쓰기 확인·검사·옛 hud_config.ini 옮기기 / 창은 만들지 않음)
#  - 2026-11-02 실사용판: t11_lite (make_t11.ps1이 배포본_만들기.ps1 -LiteSource '임시 실사용 원본'에서 멈춤 도우미·전역 오류·[옵션]·FlowScan.Keep·F3Facts를 뗌)
#  - 0.6.0 전반 점검 E2·E3 (사용자 2026-11-07 '추천대로'): 판정을 줄 머리와 종료 코드로 바꿈 + 끝에 합계·종료 코드
#    · 실패로 세는 것: 종료 코드가 0이 아님 / 줄 머리가 '실패'·'FAIL'(통과 줄 '  ok   ' 등과 같은 꼴의 실패 줄) / 줄 머리가 'ERR '·'ERROR:'·'UNCAUGHT '(전역 오류)·'TIMEOUT'
#      / 합계 줄의 '실패 N'·'FAIL N'이 0보다 큼 (예전: 줄 어디든 '실패·FAIL·오류' 낱말이 있으면 '실패 줄'로 세어 통과 줄의 낱말까지 경보가 됨)
#    · make_t*.ps1이 실패하면 그 블록 파일(시험의 '#Include …_blocks.ahk'를 그 make 스크립트가 만듦)을 쓰는 시험은 돌리지 않고 실패로 셈 (옛 블록으로 통과처럼 보이지 않게)
#    · 확인 수: 합계 줄('통과 N / 실패 M'·'PASS N / FAIL M')이 있으면 그 N, 없으면 줄 머리 '통과 '·'ok '인 줄 수
#    · 끝 줄: '== 합계: 항목 N개 중 통과 X · 실패 Y (확인 수 Z)' - 실패가 있으면 종료 코드 1
$ErrorActionPreference = 'Continue'
$here = $PSScriptRoot
$tools = Join-Path (Split-Path $here) 'tools'
$exe = Join-Path (Split-Path $here) 'salesforce_auto_v7.ahk'
$script:items = 0; $script:bad = @(); $script:checks = 0
function Mark([string]$name, [bool]$ok) { $script:items++; if (-not $ok) { $script:bad += $name } }
# 실패 줄 (줄 머리) / 합계 줄의 실패 수 / 확인 수
#  - 고친 부분 점검 C6 (2026-11-07): 합계 줄의 수 뒤를 `\b` 대신 `(?!\d)`로 ('실패 10개'·'실패 3건' - .NET에서 한글도 낱말 글자라 \b가 맞지 않았음)
#    · 수를 보는 갈래는 통과 줄(줄 머리 '통과 '·'ok '·'PASS 이름')이 아닌 줄에만 (시험 이름에 든 '실패 1번' 같은 글을 실패로 세지 않게)
#    · 줄 머리 '실패:'·'FAIL:'(쌍점)도 실패 줄로 셈
function IsPassLine([string]$s) { return ($s -cmatch '^\s*(통과|ok)\s') -or ($s -cmatch '^\s*PASS\s+(?!\d+ / )') }
function FailLines($lines) {
    @($lines | ForEach-Object { "$_" } | Where-Object {
        ($_ -cmatch '^\s*(실패|FAIL)(\s|:|$)') -or ($_ -cmatch '^\s*(ERR |ERROR:|UNCAUGHT |TIMEOUT)') -or
        (-not (IsPassLine $_) -and ($_ -cmatch '(실패|FAIL)\s*:?\s*[1-9]\d*(?!\d)')) })   # (PowerShell은 -and·-or 우선순위가 같아 괄호로 묶음)
}
function PassCount($lines) {
    $s = @($lines | ForEach-Object { "$_" })
    for ($i = $s.Count - 1; $i -ge 0; $i--) {
        if ($s[$i] -cmatch '(통과|PASS) (\d+) / (실패|FAIL) \d+') { return [int]$Matches[2] }
    }
    return @($s | Where-Object { $_ -cmatch '^\s*(통과|ok)\s' }).Count
}
"== 실행 파일 문법 검사"
& (Join-Path $tools 'validate.ps1') -Exe $exe
$vcode = $LASTEXITCODE
"validate exit=" + $vcode
Mark 'validate' ($vcode -eq 0)
"== 라이브러리 스텁 검사 (tests\lib_stub_test.ahk - 약속 밖 이름을 쓰면 경고 줄)"
$o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'validate.ps1') -Exe (Join-Path $here 'lib_stub_test.ahk') 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
$extra = @($o | Where-Object { $_ -notmatch '^exit=0$' })
"lib_stub_test: exit={0} | {1}" -f $code, $(if ($code -eq 0 -and $extra.Count -eq 0) { '통과 (출력 0줄)' } else { "실패 - 출력 $($extra.Count)줄" })
if ($extra.Count -gt 0) { $extra | Select-Object -First 8 | ForEach-Object { "    ! " + $_ } }
Mark 'lib_stub_test' ($code -eq 0 -and $extra.Count -eq 0)
"== 시험 파일 다시 만들기"
$makeBad = @{}
foreach ($m in 'make_t1.ps1','make_t1d.ps1','make_t2.ps1','make_t3.ps1','make_t4.ps1','make_t5.ps1','make_t6.ps1','make_t7.ps1','make_t8.ps1','make_t10.ps1','make_t11.ps1','make_t12.ps1','make_t13.ps1') {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here $m) 2>&1
    $code = $LASTEXITCODE
    "{0}: exit={1} {2}" -f $m, $code, (($o | Select-Object -Last 1) -join '')
    if ($code -ne 0) { $makeBad[$m] = $true }
    Mark $m ($code -eq 0)   # make_t8은 그 자체가 판 확인·인코딩 시험
}
# 블록 파일 -> 그것을 만드는 make 스크립트 (스크립트 글에 그 파일 이름이 있음)
$makeText = @{}
foreach ($mf in Get-ChildItem (Join-Path $here 'make_t*.ps1')) { $makeText[$mf.Name] = [IO.File]::ReadAllText($mf.FullName) }
"== 흉내 실행"
foreach ($t in 't1_core','t1_dump','t1_labels','t1_options','t2_base','t2_clip','t3_uia','t3_real','t4_cfg','t5_f1','t6_f2','t6_w139','t7_f3','t1_wait','t10_keyq','t11_lite','t12_settings','t13_status') {
    $tf = Join-Path $here ($t + '.ahk')
    $blocks = @([regex]::Matches([IO.File]::ReadAllText($tf), '(?<![\w])(\w+_blocks\.ahk)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $from = @(foreach ($b in $blocks) { foreach ($k in $makeText.Keys) { if ($makeText[$k] -match ('(?<![\w])' + [regex]::Escape($b))) { $k } } }) | Sort-Object -Unique
    $failedMake = @($from | Where-Object { $makeBad.ContainsKey($_) })
    if ($failedMake.Count -gt 0) {
        "{0}: 돌리지 않음 - 블록을 만드는 {1} 실패" -f $t, ($failedMake -join '·')
        Mark $t $false
        continue
    }
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'run_test.ps1') -Test $tf -TimeoutSec 120 2>&1
    $code = $LASTEXITCODE
    $fail = FailLines $o
    $pc = PassCount $o
    $script:checks += $pc
    "{0}: exit={1} | 확인 통과 {2} | 실패 줄 {3}개 | 끝: {4}" -f $t, $code, $pc, $fail.Count, (($o | Select-Object -Last 1) -join '')
    if ($fail.Count -gt 0) { $fail | Select-Object -First 5 | ForEach-Object { "    ! " + $_ } }
    Mark $t ($code -eq 0 -and $fail.Count -eq 0)
}
"== 배포 스크립트 시험"
$o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 't9_deploy.ps1') 2>&1
$code = $LASTEXITCODE
$fail = FailLines $o
$pc = PassCount $o
$script:checks += $pc
"t9_deploy: exit={0} | 확인 통과 {1} | 실패 줄 {2}개 | 끝: {3}" -f $code, $pc, $fail.Count, (($o | Select-Object -Last 2) -join ' / ')
if ($fail.Count -gt 0) { $fail | Select-Object -First 5 | ForEach-Object { "    ! " + $_ } }
Mark 't9_deploy' ($code -eq 0 -and $fail.Count -eq 0)
"== 합계: 항목 {0}개 중 통과 {1} · 실패 {2} (확인 수 {3}){4}" -f $script:items, ($script:items - $script:bad.Count), $script:bad.Count, $script:checks, $(if ($script:bad.Count) { ' - 실패: ' + ($script:bad -join ', ') } else { '' })
exit $(if ($script:bad.Count) { 1 } else { 0 })

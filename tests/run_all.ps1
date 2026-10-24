# [v7 전체 시험] 시험 파일을 지금 원본으로 다시 만들고(make_t*.ps1), 흉내 실행 시험을 모두 돌려 결과를 한 줄씩 보여 줌
#  - 창을 띄우지 않는 시험만(t3_real은 바탕화면·최상위 창만 읽기). 크롬 비교(uia_cache_test_v7)는 넣지 않음.
#  - 점검 모드(2026-10-24): t8_diag(단계별 전제 점검 흉내)·t1_wait(WAIT 줄)·tools\check_readonly.ps1(읽기만 검사 + 자체 시험)
$ErrorActionPreference = 'Continue'
$here = $PSScriptRoot
$tools = Join-Path (Split-Path $here) 'tools'
$exe = Join-Path (Split-Path $here) 'salesforce_auto_v7.ahk'
"== 실행 파일 문법 검사"
& (Join-Path $tools 'validate.ps1') -Exe $exe
"validate exit=" + $LASTEXITCODE
"== 시험 파일 다시 만들기"
foreach ($m in 'make_t1.ps1','make_t1d.ps1','make_t2.ps1','make_t3.ps1','make_t4.ps1','make_t5.ps1','make_t6.ps1','make_t7.ps1','make_t8.ps1','make_t8d.ps1') {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here $m) 2>&1
    "{0}: exit={1} {2}" -f $m, $LASTEXITCODE, (($o | Select-Object -Last 1) -join '')
}
"== 흉내 실행"
foreach ($t in 't1_core','t1_dump','t1_labels','t1_options','t2_base','t2_clip','t3_uia','t3_real','t4_cfg','t5_f1','t6_f2','t6_w139','t7_f3','t1_wait','t8_diag') {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'run_test.ps1') -Test (Join-Path $here ($t + '.ahk')) -TimeoutSec 120 2>&1
    $code = $LASTEXITCODE
    $fail = @($o | Where-Object { $_ -match '실패|FAIL|오류|TIMEOUT' -and $_ -notmatch '실패 0|FAIL 0|오류 0' })
    "{0}: exit={1} | 끝: {2} | 실패 줄 {3}개" -f $t, $code, (($o | Select-Object -Last 1) -join ''), $fail.Count
    if ($fail.Count -gt 0) { $fail | Select-Object -First 5 | ForEach-Object { "    ! " + $_ } }
}
"== 점검 모드 읽기만 검사 (tools\check_readonly.ps1 - 본 검사·자체 시험)"
foreach ($a in @(@(), @('-SelfTest'))) {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'check_readonly.ps1') @a 2>&1
    "check_readonly{0}: exit={1} | {2}" -f ($(if ($a.Count) { ' -SelfTest' } else { '' })), $LASTEXITCODE, (($o | Select-Object -Last 1) -join '')
}
"== 배포 스크립트 시험"
$o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 't9_deploy.ps1') 2>&1
"t9_deploy: exit={0} | 끝: {1}" -f $LASTEXITCODE, (($o | Select-Object -Last 2) -join ' / ')

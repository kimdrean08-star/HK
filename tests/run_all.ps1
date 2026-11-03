# [v7 전체 시험] 시험 파일을 지금 원본으로 다시 만들고(make_t*.ps1), 흉내 실행 시험을 모두 돌려 결과를 한 줄씩 보여 줌
#  - 창을 띄우지 않는 시험만(t3_real은 바탕화면·최상위 창만 읽기). 크롬 비교(uia_cache_test_v7)는 넣지 않음.
#  - t1_wait: WAIT 줄(단계 통과 기록) / (7.5.0: 점검 모드를 빼며 t8_diag·make_t8d·tools\check_readonly.ps1을 뺌)
#  - 7.5.0: 라이브러리 스텁 검사(lib_stub_test - 약속 이름만 흉내 낸 파일로 라이브러리를 /validate, 출력 0줄이어야 통과)
#  - 7.7.0: t10_keyq (조작키 선입력 - make_t10.ps1이 실행 파일 [파트 0-1]·EndMacro·HudRows·PopupManager.HandleKey를 뗌)
#  - 2026-11-02 실사용판: t11_lite (make_t11.ps1이 배포본_만들기.ps1 -LiteSource '임시 실사용 원본'에서 멈춤 도우미·전역 오류·[옵션]·FlowScan.Keep·F3Facts를 뗌)
$ErrorActionPreference = 'Continue'
$here = $PSScriptRoot
$tools = Join-Path (Split-Path $here) 'tools'
$exe = Join-Path (Split-Path $here) 'salesforce_auto_v7.ahk'
"== 실행 파일 문법 검사"
& (Join-Path $tools 'validate.ps1') -Exe $exe
"validate exit=" + $LASTEXITCODE
"== 라이브러리 스텁 검사 (tests\lib_stub_test.ahk - 약속 밖 이름을 쓰면 경고 줄)"
$o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'validate.ps1') -Exe (Join-Path $here 'lib_stub_test.ahk') 2>&1 | ForEach-Object { "$_" }
$code = $LASTEXITCODE
$extra = @($o | Where-Object { $_ -notmatch '^exit=0$' })
"lib_stub_test: exit={0} | {1}" -f $code, $(if ($code -eq 0 -and $extra.Count -eq 0) { '통과 (출력 0줄)' } else { "실패 - 출력 $($extra.Count)줄" })
if ($extra.Count -gt 0) { $extra | Select-Object -First 8 | ForEach-Object { "    ! " + $_ } }
"== 시험 파일 다시 만들기"
foreach ($m in 'make_t1.ps1','make_t1d.ps1','make_t2.ps1','make_t3.ps1','make_t4.ps1','make_t5.ps1','make_t6.ps1','make_t7.ps1','make_t8.ps1','make_t10.ps1','make_t11.ps1') {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here $m) 2>&1
    "{0}: exit={1} {2}" -f $m, $LASTEXITCODE, (($o | Select-Object -Last 1) -join '')
}
"== 흉내 실행"
foreach ($t in 't1_core','t1_dump','t1_labels','t1_options','t2_base','t2_clip','t3_uia','t3_real','t4_cfg','t5_f1','t6_f2','t6_w139','t7_f3','t1_wait','t10_keyq','t11_lite') {
    $o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tools 'run_test.ps1') -Test (Join-Path $here ($t + '.ahk')) -TimeoutSec 120 2>&1
    $code = $LASTEXITCODE
    $fail = @($o | Where-Object { $_ -match '실패|FAIL|오류|TIMEOUT' -and $_ -notmatch '실패 0|FAIL 0|오류 0' })
    "{0}: exit={1} | 끝: {2} | 실패 줄 {3}개" -f $t, $code, (($o | Select-Object -Last 1) -join ''), $fail.Count
    if ($fail.Count -gt 0) { $fail | Select-Object -First 5 | ForEach-Object { "    ! " + $_ } }
}
"== 배포 스크립트 시험"
$o = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 't9_deploy.ps1') 2>&1
"t9_deploy: exit={0} | 끝: {1}" -f $LASTEXITCODE, (($o | Select-Object -Last 2) -join ' / ')

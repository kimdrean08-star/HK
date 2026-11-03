# [실사용판 흉내 실행 블록 만들기] 2026-11-02 (실사용판 점검 gap-1)
#  - 배포본_만들기.ps1 -LiteSource로 '임시 실사용 원본'(실사용판 표시만 적용 - 들여쓰기·주석 그대로)을 %TEMP%\hk_t11_lite_src.ahk에 쓰고
#    그 파일 + 라이브러리에서 멈춤 도우미·전역 오류·[옵션]·FlowScan.Keep·F3Facts 블록을 떼어 tests\t11_blocks.ahk로 (-Fake: 툴팁·안내창은 가짜)
#    (임시 원본은 저장소에 두지 않음 - 떼고 나면 지움)
#  - 시험 본문은 tests\t11_lite.ahk (run_all 흉내 실행 - 창을 띄우지 않음)
$W = Split-Path $PSScriptRoot -Parent
$liteSrc = Join-Path $env:TEMP 'hk_t11_lite_src.ahk'
$o = & (Join-Path $W '배포본_만들기.ps1') -LiteSource $liteSrc
if ($LASTEXITCODE -ne 0) { $o; "임시 실사용 원본을 만들지 못함"; exit 1 }
$lib = Join-Path $W 'hk_lib_v7.ahk'
$ex = Join-Path $W 'tools\extract_blocks.ps1'
$names = @('Tip', 'HideTip', 'CanStartMacro', 'MacroShortName', 'BeginMacro', 'SetStep', 'EndMacro', 'Log', 'HandleGlobalError', 'StopMacro',
    'StopForBgClickFail', 'StopForFocusLost', 'OptGet', 'OptionSpecs', 'ParseOptions', 'OptionValue', 'ApplyOptions', 'HudAlphaPick', 'class:KeyQ',
    'FlowScan.lastScanOk', 'FlowScan.treeMixed', 'FlowScan.treeScrolled', 'FlowScan.recModalSeen', 'FlowScan.Keep', 'FlowScan.MarkRecModal', 'FlowScan.KeepTree', 'F3Facts')
& $ex -Src $liteSrc, $lib -Names $names -Out (Join-Path $PSScriptRoot 't11_blocks.ahk') -Fake
$code = $LASTEXITCODE
Remove-Item -LiteralPath $liteSrc -ErrorAction SilentlyContinue
exit $code

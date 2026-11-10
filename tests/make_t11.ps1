# [실사용판 흉내 실행 블록 만들기] 2026-11-02 (실사용판 점검 gap-1)
#  - 배포본_만들기.ps1 -LiteSource로 '임시 실사용 원본'(실사용판 표시만 적용 - 들여쓰기·주석 그대로)을 %TEMP%\hk_t11_lite_src.ahk에 쓰고
#    그 파일(0.8.0부터 라이브러리 구역 포함)에서 멈춤 도우미·전역 오류·[옵션]·FlowScan.Keep·F3Facts 블록을 떼어 tests\생성\t11_blocks.ahk로 (-Fake: 툴팁·안내창은 가짜)
#    (임시 원본은 저장소에 두지 않음 - 떼고 나면 지움)
#  - 시험 본문은 tests\t11_lite.ahk (run_all 흉내 실행 - 창을 띄우지 않음)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$liteSrc = Join-Path $env:TEMP 'hk_t11_lite_src.ahk'
$o = & (Join-Path $W '배포본_만들기.ps1') -LiteSource $liteSrc
if ($LASTEXITCODE -ne 0) { $o; "임시 실사용 원본을 만들지 못함"; exit 1 }
$ex = Join-Path $W 'tools\extract_blocks.ps1'
$names = @('Tip', 'HideTip', 'class:TipBg', 'AutoNoteTail', 'AutoNoteFlush', 'TipBgShow', 'TipBgEndRun', 'TipHideNow', 'TipShowNow', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest', 'HudStatusRemember', 'HudStatusIsResult', 'HudStatusParts', 'class:HudStat', 'OneLineText', 'CanStartMacro', 'MacroShortName', 'BeginMacro', 'SetStep', 'EndMacro', 'Log', 'HandleGlobalError', 'StopMacro',
    'StopForBgClickFail', 'StopForFocusLost', 'OptGet', 'OptionSpecs', 'ParseOptions', 'OptionValue', 'ApplyOptions', 'HudAlphaPick', 'class:KeyQ',
    'FlowScan.lastScanOk', 'FlowScan.treeMixed', 'FlowScan.treeScrolled', 'FlowScan.recModalSeen', 'FlowScan.Keep', 'FlowScan.MarkRecModal', 'FlowScan.KeepTree', 'F3Facts')
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (Tip·멈춤 도우미·옵션이 KeyText 등을 부름)
& $ex -Src $liteSrc -Names $names -Out (Join-Path $PSScriptRoot '생성\t11_blocks.ahk') -Fake
$code = $LASTEXITCODE
# 0.6.0 통합 설정 창: 임시 실사용 원본에 설정 창·저장 계획·옛 상태 파일 옮기기는 있고, 로그·단계 기록 칸·[Debug] 옮기기는 없는지 (시험 본문 10절이 이 줄을 봄)
$ls = [IO.File]::ReadAllText($liteSrc, [Text.UTF8Encoding]::new($false))
$has = @("`nSettingsBuild(g, st, tab) {", "`nSettingsPlan(state) {", "`nSettingsMoveOldIni() {", "`nSettingsCheck(st) {") | ForEach-Object { [int]$ls.Contains($_) }
$not = @('c["o_로그"]', 'Num("로그보관일"', 'c["o_단계기록"]', '"Debug", "Log"', '"로그 보관일"') | ForEach-Object { [int]$ls.Contains($_) }
[IO.File]::AppendAllText((Join-Path $PSScriptRoot '생성\t11_blocks.ahk'), "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk')), [Text.UTF8Encoding]::new($false))   # 0.6.0 상태 줄 그리기 가짜
[IO.File]::AppendAllText((Join-Path $PSScriptRoot '생성\t11_blocks.ahk'), ("`nglobal LiteSettingsFacts := `"" + ((@($has) + @($not)) -join '') + "`"`n"), [Text.UTF8Encoding]::new($false))
Remove-Item -LiteralPath $liteSrc -ErrorAction SilentlyContinue
exit $code

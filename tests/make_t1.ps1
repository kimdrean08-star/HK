# [8단계 - 1·2·6단계 시험 블록 다시 만들기] 원본(0.8.0부터 한 파일 - 라이브러리 구역 포함)에서 떼어 t1_blocks·t1o_blocks·t1l_blocks·t2c_blocks·t6w_blocks로
#  (1·2단계 때는 블록 파일을 손으로 한 번 떼어 두었음 - 같은 이름 목록으로 다시 뗌, -Fake 여부도 그때와 같게)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$ex = Join-Path $W 'tools\extract_blocks.ps1'
$sets = @(
    @{ out = 't1_blocks.ahk'; fake = $true; names = @('Tip', 'HideTip', 'class:TipBg', 'AutoNoteTail', 'AutoNoteFlush', 'TipBgShow', 'TipBgEndRun', 'TipHideNow', 'TipShowNow', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudTip', 'HudTipHide', 'HudStatusRest', 'HudStatusRemember', 'HudStatusIsResult', 'HudStatusParts', 'class:HudStat', 'OneLineText', 'WaitUntil', 'StepWaitLog', 'WaitStableRect', 'CanStartMacro', 'MacroShortName', 'BeginMacro', 'SetStep', 'LogRunEnd', 'EndMacro', 'FmtMs', 'ErrStackBrief',
        'Log', 'LogToFile', 'LogRelease', 'RunLogOnly', 'RunLogAdd', 'MaskDigits', 'CleanupOldLogs', 'WaitMs', 'OptGet', 'ErrorFileName', 'WinInfoText', 'WriteErrorFile', 'ErrDecisionLines', 'StopRecord', 'StopMacro',
        'StopForBgClickFail', 'StopForFocusLost', 'HandleGlobalError',   # WaitOrStop은 최적화 ENG-7로 뺌
        'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.lastLen', 'UIAHelper.lastHwnd', 'UIAHelper.decTag', 'UIAHelper.decTick', 'UIAHelper.decLen', 'UIAHelper.decHwnd', 'UIAHelper.dumpUntil', 'UIAHelper.slowSeq', 'UIAHelper.DumpLive', 'UIAHelper.DumpTook', 'UIAHelper.CachedCT', 'UIAHelper.DumpEls', 'UIAHelper.DumpTargets', 'UIAHelper.DumpByType', 'UIAHelper.WantFromText', 'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown') },
    @{ out = 't1o_blocks.ahk'; fake = $false; names = @('OptionSpecs', 'ParseOptions', 'OptionValue', 'ApplyOptions', 'class:KeyQ', 'HudAlphaPick') },   # 0.1.0 HudAlphaPick (0.6.0: 설정 창 값 또는 기본값)
    @{ out = 't1l_blocks.ahk'; fake = $false; names = @('ScreenLabels', 'ScreenLabelPrefixes', 'RefreshScreenLabels', 'UIAHelper.labels', 'UIAHelper.prefixes', 'UIAHelper.SetLabels', 'UIAHelper.LabelOf', 'UIAHelper.NameShown') },
    @{ out = 't2c_blocks.ahk'; fake = $true; names = @('SafeRestoreClipboard', 'CopySelection', 'ReleaseModifiers') },
    @{ out = 't6w_blocks.ahk'; fake = $false; names = @('WaitMs', 'WaitUntil', 'FlowScan.WaitDrawerTreeItem', 'FlowScan.TreeSignature', 'FlowScan.KeywordHit', 'FlowScan.SelectedCount') }   # 최적화 F2-3: WaitUntil 위로
)
$bad = 0
$gen = Join-Path $PSScriptRoot '생성'   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
New-Item -ItemType Directory -Force -Path $gen | Out-Null
foreach ($s in $sets) {
    $o = Join-Path $gen $s.out
    $nm = $s.names
    if ($s.out -eq 't1_blocks.ahk' -or $s.out -eq 't1o_blocks.ahk') { $nm = @($nm) + (& (Join-Path $PSScriptRoot 'key_names.ps1')) }   # 0.10.0 단축키 표 (Tip·옵션이 부름)
    if ($s.fake) { & $ex -Src $src -Names $nm -Out $o -Fake } else { & $ex -Src $src -Names $nm -Out $o }
    if ($LASTEXITCODE -ne 0) { $bad++ }
    elseif ($s.out -eq 't1_blocks.ahk') { [IO.File]::AppendAllText($o, "`n" + [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'status_fake.ahk'))) }   # 0.6.0 상태 줄 그리기 가짜
}
exit $bad

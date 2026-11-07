# [0.6.0 점검 C4 시험 블록 만들기] HUD 상태 줄을 가짜 없이 그리는 블록을 두 원본에서 떼어 t13_blocks.ahk로
#  - 실제 HudStatusDraw·HudTextW·HudTextH·HudSetClientSize·HudKeepOnScreen (시험 본문이 화면에 띄우지 않는 숨은 Gui를 만듦)
#  - -Fake: 툴팁(오류 때 툴팁으로 대신 보이기)만 가짜로 기록 (화면에 툴팁이 뜨지 않게)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'
$out = Join-Path $PSScriptRoot 't13_blocks.ahk'
$names = 'class:UiCol', 'class:HudStat', 'HudDims', 'HudTotalH', 'HudStatusH', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest',
         'HudStatusParts', 'HudStatusSymColor', 'HudDimColor', 'HudStatusFlow', 'HudFitEll', 'HudWrapN', 'HudStatFont', 'HudStatusDraw',
         'HudSplitText', 'HudLayout', 'HudRows', 'HudEmptyGray', 'HudVal', 'HudAnyVal', 'HudPhone', 'HudCellsJoin', 'HudNamesDiffer', 'HudNamesSame', 'HudBirthView', 'HudRowUnits', 'HudFlow', 'HudCellRects', 'HudWrapLogText', 'class:KeyQ', 'KeyQueueText', 'HudTextW', 'HudTextH', 'OneLineText', 'HudSetClientSize', 'HudKeepOnScreen', 'HudPointOnScreen', 'HudMonitorArea', 'HudGrowInside'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

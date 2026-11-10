# [0.6.0 점검 C4 시험 블록 만들기] HUD 상태 줄을 가짜 없이 그리는 블록을 원본에서 떼어 tests\생성\t13_blocks.ahk로
#  - 실제 HudStatusDraw·HudTextW·HudTextH·HudSetClientSize·HudKeepOnScreen (시험 본문이 화면에 띄우지 않는 숨은 Gui를 만듦)
#  - -Fake: 툴팁(오류 때 툴팁으로 대신 보이기)만 가짜로 기록 (화면에 툴팁이 뜨지 않게)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t13_blocks.ahk'
$names = 'class:UiCol', 'class:HudStat', 'HudDims', 'HudTotalH', 'HudStatusH', 'HudStatusOn', 'HudStatusShow', 'HudStatusBroken', 'HudStatusFallback', 'HudStatusRest',
         'HudStatusParts', 'HudStatusSymColor', 'HudDimColor', 'HudStatusFlow', 'HudFitEll', 'HudWrapN', 'HudStatFont', 'HudStatusDraw',
         'HudSplitText', 'HudLayout', 'HudRows', 'HudEmptyGray', 'HudVal', 'HudAnyVal', 'HudPhone', 'HudCellsJoin', 'HudNamesDiffer', 'HudPhonesDiffer', 'HudPhoneShow', 'HudNamesSame', 'HudBirthView', 'HudRowUnits', 'HudFlow', 'HudCellRects', 'HudWrapLogText', 'HudTextW', 'HudTextH', 'OneLineText', 'HudSetClientSize', 'HudKeepOnScreen', 'HudPointOnScreen', 'HudMonitorArea', 'HudGrowInside'
#  (0.11.0: HudRows가 선입력 줄을 그리지 않아 class:KeyQ·KeyQueueText를 뺌 - 선입력 표시 시험은 t10 23절·t4 F7 절)
#  - 0.11.0 점검 hd-3: 선입력 표시 창 만들기·크기·옮기기를 숨은 창으로 실제로 (보이게 하는 KeyQTipDraw는 넣지 않음 - 시험 본문 8절)
$names = @($names) + @('class:KeyQTip', 'KeyQTipMake', 'KeyQTipSize', 'KeyQTipMoveTo', 'KeyQTipNearTip')   # (점검 qt-1 툴팁 길 - 실제 HudStatusOn)
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (상태 줄 HudStatusRest가 KeyText를 부름)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

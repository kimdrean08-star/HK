# [0.12.0 시험 블록 만들기] 무게 측정 [파트 0-3]을 원본에서 떼어 tests\생성\t14_blocks.ahk로
#  - 가짜 바꿈 없음 (측정 코드는 키·클립보드·창을 건드리지 않음) - UIAHelper·Log·전역·PopupManager는 시험 본문 t14_perf.ahk가 가짜로 둠
#  - PerfStart는 떼지 않음 (SetTimer·OnExit를 켜므로 - 시험 본문이 같은 일을 손으로 함)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t14_blocks.ahk'
$names = 'class:Perf', 'class:PerfTickEnd', 'PerfWrapUIA', 'PerfRead', 'PerfPop', 'PerfTick', 'PerfTickRun', 'PerfTimerTick', 'PerfProbe', 'PerfWinThread',
         'PerfFlush', 'PerfOnExit', 'PerfExitWord', 'PerfMemLog', 'PerfMemRead', 'PerfChromeMem', 'PerfWho', 'PerfLog', 'PerfSubBelow', 'ErrStackBrief',   # (0.12.0 점검 g-2·pf-1·pf-3)
         'PerfNow', 'PerfWinNew', 'PerfAddRead', 'PerfAddTick', 'PerfProbeAdd', 'PerfProbeGroups', 'PerfWhoText', 'PerfFmtMs', 'PerfGapText', 'PerfMB', 'PerfSigned',
         'PerfSortSum', 'PerfReadText', 'PerfTickText', 'PerfLines', 'PerfMemLine'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

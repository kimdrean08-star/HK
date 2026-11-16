# [7단계 시험 블록 만들기] 실제 v7 파일에서 F3 흐름 블록을 떼어 t7_blocks.ahk로 (-Fake + FlowScan 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t7_blocks.ahk'
$names = 'class:TipBg', 'WaitUntil', 'WaitMs', 'OptGet', 'FocusCheck', 'WaitFocus', 'BuildSendContentText', 'SendPayLine', 'SendProdText', 'SendTitleFinal', 'SendAgentMissing', 'ProcessStep4_SendMessage',
         'ExecuteStep4_SendMessage', 'F3Stop', 'F3Hint', 'F3Run', 'F3Finish', 'F3ApplyRecommend', 'F3ResultKept', 'F3ResultKnown', 'F3ValText', 'F3SetResult', 'F3Facts', 'F3FindSendFields', 'F3PressSend', 'F3TitleNorm'
$names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))   # 0.10.0 단축키 표 (F3 끝 기록이 KeyText를 부름)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

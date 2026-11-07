# [7단계 시험 블록 만들기] 실제 v7 파일에서 F3 흐름 블록을 떼어 t7_blocks.ahk로 (-Fake + FlowScan 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't7_blocks.ahk'
$names = 'class:TipBg', 'WaitUntil', 'WaitMs', 'OptGet', 'FocusCheck', 'WaitFocus', 'BuildSendContentText', 'SendPayLine', 'SendTitleFinal', 'SendAgentMissing', 'ProcessStep4_SendMessage',
         'ExecuteStep4_SendMessage', 'F3Stop', 'F3Hint', 'F3Run', 'F3Finish', 'F3ApplyRecommend', 'F3ResultKept', 'F3ResultKnown', 'F3ValText', 'F3SetResult', 'F3Facts', 'F3FindSendFields', 'F3PressSend', 'F3TitleNorm'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

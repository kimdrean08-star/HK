# [5단계 시험 블록 만들기] 실제 v7 파일에서 F1 흐름 블록을 떼어 t5_blocks.ahk로 (-Fake + 창 함수·FlowScan·A_TimeIdle 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't5_blocks.ahk'
$names = 'WaitUntil', 'WaitMs', 'OptGet', 'SoftReservePlan', 'RecheckDone', 'ForgetPrevContract', 'IsOldCustomerPhone',
         'ExtractCustomerInfo', 'ProcessFirstChromeData', 'CallWaitEsc', 'IsEscDoublePress', 'CallWaitTipText', 'CallWaitCancelStep',
         'WatchSoftphoneCall', 'StalePhoneRecheckTick', 'StopStalePhoneRecheck', 'StartStalePhoneRecheck',
         'CsmsSearchPhone', 'CsmsKeyPick', 'FocusCheck', 'WaitFocus', 'WinTitleChanged',   # WinTitleChanged: 최적화 F1-3 (CSMS 탭에서 ^1 뒤 제목 바뀜) / CsmsKeyPick: 7.0.3 연락처 종류 키보드 한 길 시험
         'CsmsKindAndSearch', 'CsmsWaitResult', 'CsmsKindMode', 'CsmsResultCounts', 'CsmsSecondLine', 'CsmsPreRead',   # 7.3.0 F1 CSMS 결과 기다림·실사용자 다시 조회·둘째 줄 글·조회 전 읽기
         'WriteNotepadSecondLine', 'NoteNormLines', 'NoteSecondPasted'                                   # 7.3.0 업무.txt 둘째 줄 (메모장 메시지·본문 읽기는 가짜)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
foreach ($f in 'WinExist', 'WinActive', 'WinGetTitle', 'WinGetMinMax') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
$t = [regex]::Replace($t, '(?<![\w.])A_TimeIdle\b', 'FakeIdle')
# ExtractCustomerInfo 안의 CSMS 조회만 가짜로 (실제 CsmsSearchPhone 블록은 D1 시험에 따로 씀)
$t = $t.Replace('csmsErr := CsmsSearchPhone(', 'csmsErr := CsmsSearchPhoneStub(')
# 7.3.0: ExtractCustomerInfo 안의 둘째 줄 넣기도 가짜로 (실제 WriteNotepadSecondLine 블록은 14절에서 따로) + 메모장 칸 함수는 가짜 이름
$t = $t.Replace('noteErr2 := WriteNotepadSecondLine(', 'noteErr2 := WriteNotepadSecondLineStub(')
foreach ($f in 'SendMessage', 'ControlGetText', 'ControlFocus', 'ControlGetFocus', 'ControlGetHwnd') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
# 가짜 전역을 함수 안에서 읽으므로 FakeIdle을 쓰는 함수 머리 뒤에 global 선언
$t = $t.Replace("StalePhoneRecheckTick() {", "StalePhoneRecheckTick() {`n    global FakeIdle")
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

# [5단계 시험 블록 만들기] 실제 v7 파일에서 F1 흐름 블록을 떼어 t5_blocks.ahk로 (-Fake + 창 함수·FlowScan·A_TimeIdle 가짜 이름)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t5_blocks.ahk'
$names = 'WaitUntil', 'WaitMs', 'OptGet', 'SoftReservePlan', 'RecheckDone', 'ForgetPrevContract', 'IsOldCustomerPhone',
         'ExtractCustomerInfo', 'ProcessFirstChromeData', 'CallWaitEsc', 'IsEscDoublePress', 'CallWaitTipText', 'CallWaitEscOnceText', 'CallWaitCancelStep',
         'WatchSoftphoneCall', 'StalePhoneRecheckTick', 'StopStalePhoneRecheck', 'StartStalePhoneRecheck',
         'CsmsSearchPhone', 'CsmsKeyPick', 'FocusCheck', 'WaitFocus', 'WinTitleChanged',   # WinTitleChanged: 최적화 F1-3 (CSMS 탭에서 ^1 뒤 제목 바뀜) / CsmsKeyPick: 7.0.3 연락처 종류 키보드 한 길 시험
         'CsmsKindAndSearch', 'CsmsWaitResult', 'CsmsKindMode', 'CsmsResultCounts', 'CsmsPreRead',   # 7.3.0 F1 CSMS 결과 기다림·실사용자 다시 조회·조회 전 읽기
         # (7.8.0: 업무.txt 둘째 줄 블록 CsmsNoteLines·WriteNotepadSecondLine·NoteNormLines·NoteSecondPasted는 실행 파일에서 빠져 뗄 것도 없음)
         'ShiftF1Read', 'F2CsmsFrontHwnd', 'ShiftF1CsmsRead', 'ShiftF1CsmsWait', 'ShiftF1CsmsSame', 'ShiftF1CsmsKind', 'CsmsSubscribeLookup', 'ContactCardPick', 'CsmsPickRow',   # 0.2.0 Shift+F1 (업무예약·콜대기 없이 고객정보 읽기·CSMS 조회) / 0.4.0 CSMS 탭이면 화면만 읽음
         'ForgetCsmsInfo', 'CsmsSetInfo', 'CsmsMainTabReady', 'OneLineText',   # 7.6.0 HUD: F1 시작 때 CSMS 값 비우기 / CSMS 이름·주소 한 줄로
         'class:TipBg', 'PauseTipText',   # 0.6.0 UI/UX T1 바탕 안내 (재확인 끝이 비움) · T4 일시정지 글
         'CsmsGoTo', 'ChromeRoleCands', 'WinRegNow', 'CsmsRegHwnd', 'WinAutoRegister', 'WinRoleSet', 'WinRoleName', 'WinRoleWhy', 'WinRoleFail', 'WinExeTail',   # 0.9.0 CSMS 화면으로 옮기기 (① 등록한 창 ② 2번 탭 ③ 따로 띄운 창 자동 등록 - 창 목록 ChromeWinList·크롬 확인 SavedBrowserHwnd는 시험 파일 가짜)
         'SoftEndAlarmStep', 'SoftEndAlarmDue', 'SoftEndPlay',   # 0.13.0 통화 끝 알림음 (소리는 가짜 - 아래 바꿈)
         'StageSpecs', 'StageSpec', 'StageOnIn', 'StageOn', 'StageSkip',   # 0.15.0 구간 켜기·끄기 (시험 본문의 OptCurrent로 끔 - 이 make는 key_names.ps1을 쓰지 않음)
         'StartSoftphoneCallWatcher'   # 7.4.0 점검 fix-5: 실제 콜대기 시작 툴팁 (아래에서 RealStartSoftphoneCallWatcher로 이름을 바꾸고 타이머는 셈만 - 시험 파일의 가짜와 겹치지 않게)
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out -Fake
if ($LASTEXITCODE -ne 0) { exit 1 }
$enc = [Text.UTF8Encoding]::new($false)
$t = [IO.File]::ReadAllText($out, $enc)
foreach ($f in 'WinExist', 'WinActive', 'WinGetTitle', 'WinGetMinMax') {
    $t = [regex]::Replace($t, '(?<![\w.])' + $f + '\(', 'Fake' + $f + '(')
}
$t = [regex]::Replace($t, '(?<![\w.])FlowScan\.', 'FakeScan.')
$t = [regex]::Replace($t, '(?<![\w.])A_TimeIdle\b', 'FakeIdle')
# 점검 r50-f3: 클립보드 넣기 실패 흉내 (FakeClipSet - ClipSetFail이면 throw)
$t = $t.Replace('try FakeClipboard := phoneNum', 'try FakeClipboard := FakeClipSet(phoneNum)')
# ExtractCustomerInfo 안의 CSMS 조회만 가짜로 (실제 CsmsSearchPhone 블록은 D1 시험에 따로 씀)
$t = $t.Replace('csmsErr := CsmsSearchPhone(', 'csmsErr := CsmsSearchPhoneStub(')
# 0.13.0 통화 끝 알림음: 소리 내기·소리 파일 있음은 가짜 (실제 소리를 내지 않음)
$t = [regex]::Replace($t, '(?<![\w.])SoundPlay\(', 'FakeSoundPlay(')
$t = [regex]::Replace($t, '(?<![\w.])SoundBeep\(', 'FakeSoundBeep(')
$t = $t.Replace('    if FileExist(f) {', '    if FakeFileExist(f) {')
# (7.8.0: ExtractCustomerInfo 안의 업무.txt 둘째 줄 넣기와 메모장 칸 함수(SendMessage·ControlGetText 등) 가짜 바꿈을 뺌 - 뗀 블록에 메모장 부르기가 없음
#  - t5_f1 4절이 t5_blocks.ahk 글을 읽어 메모장·업무.txt 함수·칸 함수 이름이 없는지 봄)
# 7.4.0 점검 fix-5: 실제 StartSoftphoneCallWatcher를 RealStartSoftphoneCallWatcher로 (감시 타이머는 켜지 않고 RealWatcherTimers에 주기만 넣음)
$t = [regex]::Replace($t, '(?m)^StartSoftphoneCallWatcher\(notice := ""\) \{', 'RealStartSoftphoneCallWatcher(notice := "") {
    global RealWatcherTimers')
$t = $t.Replace('SetTimer(WatchSoftphoneCall, 500)', 'RealWatcherTimers.Push(500)')   # 0.12.0: 감시 0.5초 (0.11.0까지 200)
# 가짜 전역을 함수 안에서 읽으므로 FakeIdle을 쓰는 함수 머리 뒤에 global 선언
$t = $t.Replace("StalePhoneRecheckTick() {", "StalePhoneRecheckTick() {`n    global FakeIdle")
[IO.File]::WriteAllText($out, $t, $enc)
"가짜 바꿈 끝 -> $out"

# [3단계 시험 블록 만들기] 실제 v7 파일에서 엔진·FlowScan 블록을 떼어 t3_blocks.ahk로 (화면·키를 건드리는 내장 함수는 이 블록에 없음)
$W = Split-Path $PSScriptRoot -Parent
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$lib = Join-Path $W 'hk_lib_v7.ahk'   # 8단계: 라이브러리 블록도 함께 찾음
$out = Join-Path $PSScriptRoot 't3_blocks.ahk'
$names = 'LogOnce', 'WaitUntil', 'WaitMs', 'OptGet', 'MaskDigits', 'FmtMs', 'GetWinRect', 'SoftReservePlan',
         'CsmsContractPick', 'CsmsColOf', 'IsValidContractNo', 'global:ContractNoPattern', 'global:DummyContractNo',   # 0.2.0 CSMS 계약 목록 읽기 (판정 함수 - 계약번호 꼴 검사도)
         'ContactCardPick',   # (0.6.0 H2-3: 탭 전환 실패 진단 DrawerTabFailDiag를 뺌) / (0.7.0: 청약 건수 CsmsSubTotal을 뺌) / 0.5.0 점검 v50-d5 연락처 카드 짝 고르기 (ScanContactCardPhone 실제 걸러내기)
         'TreeElGone',   # 0.0.2 (2026-11-02): 찾아 둔 요소 사라짐 판정 (실제 UIA 호출 - t3_real)
         'class:UIAEl', 'class:UIAScan', 'class:UIAHelper', 'class:ScreenRef', 'class:FlowScan'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src, $lib -Names $names -Out $out
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

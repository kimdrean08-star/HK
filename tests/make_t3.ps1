# [3단계 시험 블록 만들기] 실제 v7 파일에서 엔진·FlowScan 블록을 떼어 t3_blocks.ahk로 (화면·키를 건드리는 내장 함수는 이 블록에 없음)
$W = Split-Path $PSScriptRoot -Parent
New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '생성') | Out-Null   # 0.8.0 정리: 시험이 만드는 것은 tests\생성\ (git 밖)
$src = Join-Path $W 'salesforce_auto_v7.ahk'
$out = Join-Path $PSScriptRoot '생성\t3_blocks.ahk'
$names = 'LogOnce', 'WaitUntil', 'WaitMs', 'OptGet', 'MaskDigits', 'FmtMs', 'GetWinRect', 'SoftReservePlan',
         'CsmsContractPick', 'CsmsColOf', 'IsValidContractNo', 'global:ContractNoPattern', 'global:DummyContractNo',   # 0.2.0 CSMS 계약 목록 읽기 (판정 함수 - 계약번호 꼴 검사도)
         'ContactCardPick', 'ContactCardNamePick',   # 0.13.0 연락처 카드 '고객명' 짝 (CardNameOf) /  (0.6.0 H2-3: 탭 전환 실패 진단 DrawerTabFailDiag를 뺌) / (0.7.0: 청약 건수 CsmsSubTotal을 뺌) / 0.5.0 점검 v50-d5 연락처 카드 짝 고르기 (ScanContactCardPhone 실제 걸러내기)
         'TreeElGone', 'WebTopY', 'WebLeftX', 'WebTopFallback', 'WebEdgeRead',   # 0.21.0 웹 화면 위 끝 (W-1~4 / 추천 창 읽기가 부름) · 0.0.2 (2026-11-02): 찾아 둔 요소 사라짐 판정 (실제 UIA 호출 - t3_real)
         'F2ResumePlan', 'F2RowSaved', 'F2RowsRead', 'F2NoState',   # 0.20.1 점검: F2 안 된 단계 읽기(ScanF2Resume) 결과를 실제 판정에 넣어 봄 (T-R2b)
         'class:UIAEl', 'class:UIAScan', 'class:UIAHelper', 'class:ScreenRef', 'class:FlowScan'
& (Join-Path $W 'tools\extract_blocks.ps1') -Src $src -Names $names -Out $out
if ($LASTEXITCODE -ne 0) { exit 1 }
"블록 -> $out"

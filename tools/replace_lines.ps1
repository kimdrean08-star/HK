# [줄 범위 바꾸기] 원본 .ahk의 From~To 줄(1부터, 끝 줄 포함)을 새 글 파일 내용으로 바꿈 (4단계부터 - 긴 함수 통째 바꾸기용)
#  - 사용: powershell -File replace_lines.ps1 -Src <원본> -From 10 -To 20 -NewFile <새 글> -First '정규식' -Last '정규식'
#  - 안전: From 줄이 -First 정규식, To 줄이 -Last 정규식과 맞을 때만 바꿈 (줄 번호가 밀렸으면 아무것도 안 하고 exit 2)
#  - 새 글 파일이 비어 있으면 그 줄들을 지움 / 저장은 BOM 없는 UTF-8·LF (원본과 같게)
param(
    [Parameter(Mandatory = $true)][string]$Src,
    [Parameter(Mandatory = $true)][int]$From,
    [Parameter(Mandatory = $true)][int]$To,
    [Parameter(Mandatory = $true)][string]$NewFile,
    [Parameter(Mandatory = $true)][string]$First,
    [Parameter(Mandatory = $true)][string]$Last
)
$enc = [Text.UTF8Encoding]::new($false)
$lines = [IO.File]::ReadAllLines($Src, $enc)
if ($From -lt 1 -or $To -gt $lines.Length -or $From -gt $To) { "범위 잘못: $From~$To (전체 $($lines.Length)줄)"; exit 2 }
if ($lines[$From - 1] -notmatch $First) { "첫 줄이 다름 ($From): " + $lines[$From - 1]; exit 2 }
if ($lines[$To - 1] -notmatch $Last) { "끝 줄이 다름 ($To): " + $lines[$To - 1]; exit 2 }
$new = @()
if ((Test-Path $NewFile) -and (Get-Item $NewFile).Length -gt 0) {
    $t = [IO.File]::ReadAllText($NewFile, $enc).Replace("`r`n", "`n")
    if ($t.Length -gt 0 -and [int]$t[0] -eq 0xFEFF) { $t = $t.Substring(1) }   # (StartsWith는 문화권 비교라 U+FEFF를 무시하고 늘 참 - 첫 글자를 잃던 함정)
    if ($t.EndsWith("`n")) { $t = $t.Substring(0, $t.Length - 1) }
    $new = $t.Split("`n")
}
$out = New-Object System.Collections.Generic.List[string]
if ($From -gt 1) { $out.AddRange([string[]]$lines[0..($From - 2)]) }
$out.AddRange([string[]]$new)
if ($To -lt $lines.Length) { $out.AddRange([string[]]$lines[$To..($lines.Length - 1)]) }
[IO.File]::WriteAllText($Src, (($out -join "`n") + "`n"), $enc)
"바꿈: $From~$To ($($To - $From + 1)줄) -> $($new.Length)줄 / 전체 $($lines.Length) -> $($out.Count)줄"
exit 0

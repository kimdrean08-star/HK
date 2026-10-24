# [이름 개수 점검] 정규식마다 몇 줄에 나오는지 셈 (지운 이름이 남았는지 확인용)
#  - 사용: powershell -File grep_check.ps1 -Files <파일…> -Names <정규식…> [-NoComments] [-Show]
#  - -NoComments: ';'로 시작하는 주석 줄과 줄 끝 주석(' ;' 뒤)은 세지 않음
#  - -Show: 맞은 줄(파일:줄 번호)도 출력
#  - exit 코드 = 1개 이상 나온 정규식 수 (모두 0이면 0)
param(
    [Parameter(Mandatory = $true)][string[]]$Files,
    [Parameter(Mandatory = $true)][string[]]$Names,
    [switch]$NoComments,
    [switch]$Show
)
$hits = 0
foreach ($rx in $Names) {
    $n = 0
    $shown = New-Object System.Collections.Generic.List[string]
    foreach ($f in $Files) {
        $ls = [IO.File]::ReadAllLines($f, [Text.UTF8Encoding]::new($false))
        for ($i = 0; $i -lt $ls.Length; $i++) {
            $t = $ls[$i]
            if ($NoComments) {
                if ($t.TrimStart().StartsWith(';')) { continue }
                $ci = $t.IndexOf(' ;')
                if ($ci -ge 0) { $t = $t.Substring(0, $ci) }
            }
            if ($t -match $rx) {
                $n++
                if ($Show) { $shown.Add(('  {0}:{1}: {2}' -f [IO.Path]::GetFileName($f), ($i + 1), $ls[$i].Trim())) }
            }
        }
    }
    '{0,5}  {1}' -f $n, $rx
    if ($Show) { $shown }
    if ($n -gt 0) { $hits++ }
}
exit $hits

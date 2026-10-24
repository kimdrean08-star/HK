# [호출 인자 세기] 함수 호출마다 인자 개수를 셈 (여러 줄 이어 쓰기 포함) - 옛 모양 호출 찾기용
#  - 사용: powershell -File call_args.ps1 -File <ahk> -Func Tip [-Min 3]
#  - 출력: 줄 번호 / 인자 수 / 첫 줄 (인자 수가 -Min 이상인 것만)
#  - 따옴표 안('…'·"…", 백틱 이스케이프)과 괄호·대괄호·중괄호 깊이를 따져 맨 바깥 쉼표만 셈
param(
    [Parameter(Mandatory = $true)][string]$File,
    [Parameter(Mandatory = $true)][string]$Func,
    [int]$Min = 0
)
$ls = [IO.File]::ReadAllLines($File, [Text.UTF8Encoding]::new($false))
$rx = [regex]('(?<![\w.%])' + [regex]::Escape($Func) + '\(')
for ($i = 0; $i -lt $ls.Length; $i++) {
    $line = $ls[$i]
    if ($line.TrimStart().StartsWith(';')) { continue }
    foreach ($m in $rx.Matches($line)) {
        # 함수 정의 줄(줄 맨 앞 이름)은 건너뜀
        if ($m.Index -eq 0) { continue }
        $buf = $line.Substring($m.Index + $m.Length)
        $j = $i
        $depth = 1; $na = 1; $q = $null; $empty = $true; $done = $false
        while (-not $done) {
            for ($k = 0; $k -lt $buf.Length; $k++) {
                $ch = $buf[$k]
                if ($q) {
                    if ($ch -eq '`') { $k++; continue }
                    if ($ch -eq $q) { $q = $null }
                    continue
                }
                if ($ch -eq ';' -and $k -gt 0 -and ($buf[$k-1] -eq ' ' -or $buf[$k-1] -eq "`t")) { break }   # 줄 끝 주석
                if ($ch -eq '"' -or $ch -eq "'") { $q = $ch; $empty = $false; continue }
                if ('([{'.Contains($ch)) { $depth++; $empty = $false; continue }
                if (')]}'.Contains($ch)) { $depth--; if ($depth -eq 0) { $done = $true; break }; continue }
                if ($ch -eq ',' -and $depth -eq 1) { $na++; continue }
                if ($ch -ne ' ' -and $ch -ne "`t") { $empty = $false }
            }
            if ($done) { break }
            $j++
            if ($j -ge $ls.Length -or $j -gt $i + 40) { $na = -1; break }
            $buf = $ls[$j]
        }
        if ($empty -and $na -eq 1) { $na = 0 }
        if ($na -ge $Min -or $na -lt 0) { '{0,6} args={1}  {2}' -f ($i + 1), $na, $line.Trim() }
    }
}

---
paths:
  - "**/*.ahk"
  - "**/*.ps1"
---

# AutoHotkey·PowerShell 개발 메모 (ahk·ps1 파일을 열 때만 읽힘)

## 문법 검사

PowerShell로, 시간 제한을 두고 합니다(exit=0이고 출력이 없으면 통과).

```powershell
$err = "$env:TEMP\v6val.txt"
$p = Start-Process -FilePath "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" -ArgumentList '/ErrorStdOut=UTF-8','/validate','"C:\Users\user\.gemini\antigravity\scratch\salesforce_auto_v7.ahk"' -NoNewWindow -PassThru -RedirectStandardError $err
$null = $p.Handle
if (-not $p.WaitForExit(30000)) { Stop-Process -Id $p.Id -Force; 'TIMEOUT' }
"exit=" + $p.ExitCode; Get-Content $err -Encoding UTF8
```

- `$p.Handle`을 먼저 읽어 두어야 종료 코드가 비지 않습니다.
- v7은 실행 파일 `salesforce_auto_v7.ahk` 하나를 검사합니다(0.8.0부터 라이브러리는 그 안 `[라이브러리 구역]` - 0.7.0까지의 `hk_lib_v7.ahk`·`lib_stub_test`·`[약속]` 이름은 없어짐).
  - 경고까지 볼 때는 사본 끝에 `#Warn VarUnset, StdOut`·`#Warn Unreachable, StdOut`을 붙여 검사합니다(배포본_만들기.ps1과 같은 방식 - 경고 창이 뜨지 않음).
  - 라이브러리 구역 머리·끝 줄(`; ## [라이브러리 구역]`·`; ## [라이브러리 구역 끝]`)은 배포 스크립트·`tests\make_uia_cache.ps1`이 찾으므로 글자를 바꾸지 않습니다. 구역 안에는 `;@실사용` 표시를 쓰지 않습니다.

## 실행 시험

`/validate`는 불러오기 오류만 잡습니다. 바꾼 함수는 아래 두 방법으로 실제로 돌려 봅니다.

- **v7 시험 도구(2026-10-24):** `tests\run_all.ps1`이 문법 검사 → 시험 파일 다시 만들기(`tests\make_t*.ps1`이 `tools\extract_blocks.ps1`로 원본(0.8.0부터 한 파일)에서 블록을 떼고 화면·키·창 함수를 가짜로 바꿈 / `make_t8`은 인코딩 점검 흉내 / `make_uia_cache`는 라이브러리 구역을 떼어 구역 밖 이름 4개만 빈 함수로 둔 스텁 검사 - `#Warn VarUnset` 출력 0줄이어야 통과, 옛 `lib_stub_test`) → 흉내 실행 t1~t7·t10~t13 → 배포 스크립트 시험을 차례로 돌립니다. 바꾼 함수의 시험은 해당 `tests\t*_*.ahk`에 덧붙입니다.
  - 판정(2026-11-07): 종료 코드가 0이 아니거나, 줄 머리가 '실패'·'FAIL'(쌍점 붙은 꼴 포함)·'ERR '·'ERROR:'·'UNCAUGHT '·'TIMEOUT'이거나, 통과 줄(줄 머리 '통과 '·'ok '·'PASS 이름')이 아닌 줄의 '실패 N'·'FAIL N'(N > 0 - '실패 10개'·'실패 3건' 꼴 포함)이면 실패로 셉니다. 블록을 만드는 `make_t*.ps1`이 실패하면 그 블록을 쓰는 시험은 돌리지 않고 실패로 셉니다. 끝 줄 '== 합계: 항목 N개 중 통과 X · 실패 Y (확인 수 Z)'와 종료 코드(실패가 있으면 1)로 봅니다.
  - 시험이 만드는 것(블록 `*_blocks.ahk`·시험 로그·ini·`t8`·`t9`)은 모두 `tests\생성\`(git 밖)에 생깁니다(0.8.0 정리). t9는 시작할 때 자기 폴더를 비우고, 모두 통과하면 지웁니다.
  - 하나만 돌릴 때는 그 시험의 `#Include 생성\…_blocks.ahk`를 만드는 make를 먼저 돌린 뒤 `tools\run_test.ps1 -Test tests\t6_f2.ahk`로 돌립니다(블록 파일은 git 밖이라 make 없이 돌리면 옛 블록으로 시험함). 이름이 늘 짝은 아닙니다 - 예: `t2_clip`·`t6_w139`·`t1_core`·`t1_wait`는 `make_t1.ps1`, `t1_dump`는 `make_t1d.ps1`. 헷갈리면 `tests\run_all.ps1` 전체를 돌립니다.
  - `tools\extract_blocks.ps1`의 'Cls.Name'은 그 클래스 범위(줄 맨 앞 `class Cls` ~ 다음 줄 맨 앞 `}`) 안에서만 찾습니다(2026-11-07).

- **흉내 실행:** 본 파일에서 필요한 함수·클래스 블록만 떼어 시험 본문과 묶습니다.
  - 블록 범위는 줄 맨 앞 `이름(`부터 줄 맨 앞 `}`까지이고, 클래스 메서드는 4칸 `static 이름(`부터 4칸 `}`까지입니다.
  - 화면 동작(스캔·`SafeClick`)은 가짜로 흉내 냅니다.
  - 결과는 `FileAppend(…, "*", "UTF-8")`로 출력합니다.
- **실제 크롬 읽기 전용 스캔:** `UIAHelper` 스캔 함수만 불러 개수·위치·상태를 출력합니다.
  - `tests\uia_cache_test_v7.ahk`(run_all 밖)는 먼저 `tests\make_uia_cache.ps1`로 라이브러리 구역을 `tests\생성\uia_cache_blocks.ahk`에 떼어 둡니다(본 파일을 통째로 불러오면 단축키·HUD가 시작됨).
  - 이름·값은 출력하지 않습니다.
  - 클릭·포커스·스크롤은 하지 않습니다.
  - 창을 앞으로 가져와야 하면 미리 말합니다.
- 시험 파일은 스크래치 폴더에 둡니다.
  - 맨 앞에 `#NoTrayIcon`, `#SingleInstance Off`, `#Warn All, Off`, 오류를 출력하고 끝내는 `OnError`를 넣습니다.
    - `#SingleInstance Off`(2026-11-12): 없으면 같은 시험 파일이 두 번 돌 때 'An older instance of this script is already running' 창이 사용자 화면에 뜹니다(점검 에이전트가 스크래치 `t4v_base.ahk`를 겹쳐 돌려 실제로 뜸). `tools\run_test.ps1`이 이 머리도 검사합니다.
    - 같은 시험 파일을 동시에 두 번 돌리지 않습니다(`tests\생성\` 결과 파일도 겹침).
  - 실행 전 `/validate`, 실행 때 시간 제한.
  - 창(GUI)을 띄우지 않습니다. uia_test.ahk를 그대로 실행하면 창이 뜹니다.
  - AutoHotkey64.exe를 스크립트 경로 없이(판 확인용 포함) 부르지 않습니다. 2026-11-10 점검 에이전트가 Git Bash에서 `"/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe"`만 불러 사용자 화면에 'Script file not found' 창이 떴습니다. 판은 `(Get-Item …\AutoHotkey64.exe).VersionInfo`로 읽습니다.

## AHK v2 함정

- 이름은 대소문자를 가리지 않습니다.
  - 최상위(전역) 변수가 함수 이름과 같으면 불러오기 오류입니다(예: 최상위 `cnt := 0`과 함수 `Cnt`).
  - 매개변수와 같은 이름을 `global`로 선언해도 불러오기 오류입니다.
  - 함수 안 지역 변수가 함수 이름과 같으면, 그 함수 안에서 그 함수를 부를 때 실행 중 오류가 납니다. `/validate`로는 잡히지 않습니다.
- 함수 안에서 전역에 대입하려면 `global` 선언이 필요합니다. 최상위 fat arrow 안의 대입은 그 arrow의 지역 변수가 됩니다.
- 중첩 함수와 fat arrow는 바깥 지역 변수를 캡처합니다. 바깥에서 먼저 대입해 두어야 합니다.
- 따옴표 안이어도 빈칸 뒤 `;`부터는 주석입니다. `/* */`는 줄 맨 앞에 둡니다.
- 없는 속성은 실행할 때에야 오류가 납니다. 없을 수 있으면 `HasOwnProp`으로 확인합니다.
- 클래스 `static` 값 이름을 `call`로 하면 클래스의 `Call` 메서드와 겹쳐 실행 중 `Property is read-only`입니다(`/validate`로는 안 잡힘 - 0.6.0 `TipBg.call` → `wait`, 2026-11-07).
- 객체 글 `{ base: … }`의 `base`는 보통 속성이 아니라 부모 객체 자리라, 글자를 넣으면 실행 중 `Invalid base.`입니다(`/validate`로는 안 잡힘 - 0.10.0 `KeySpecParse`는 `key`로, 2026-11-10).
- `HotIf(함수)`의 조건 함수는 인자 1개(단축키 이름)를 받아야 합니다. 인자 없는 함수는 `Invalid callback function.`(2026-11-10 개발 PC 확인).
- 없는 함수를 부르면 불러오기 오류가 아니라 실행할 때 '변수 값 없음' 오류입니다(시험 블록에 함수를 빠뜨리면 그 줄에 닿을 때 남). 내장 함수 이름(`Ln`·`Log` 등)은 변수 이름으로도 쓰지 않습니다(`ln := …`는 불러오기 오류).
- `==`는 대소문자를 구분하고 `=`는 구분하지 않습니다. 내장 함수 이름(`Run` 등)으로 함수를 만들지 않습니다.
  - 예외: v6부터 쓰는 `Log`는 내장 `Log`(상용로그, 인자 1개)와 이름이 같습니다. `Log`를 정의한 파일 없이 불러오면 내장으로 잡혀 인자 둘 부르기가 `Too many parameters passed to function.` 불러오기 오류가 됩니다(경고가 아님 - 2026-10-27 확인). 스텁에는 꼭 `Log(msg, rawTail := "")`를 둡니다.

## PowerShell 5.1 함정

- 한글이 든 `.ps1`은 BOM 있는 UTF-8로 저장합니다.
- 변수 이름도 대소문자를 가리지 않습니다(`$From`과 `$from`은 같은 변수). `R`처럼 별칭과 겹치는 함수 이름은 쓰지 않습니다.
- `>`로 저장하면 UTF-16이 됩니다. git 파일을 꺼낼 때는 `cmd /c "git show … > 파일"`로 합니다.
- 문자열의 BOM(U+FEFF)을 `.StartsWith([char]0xFEFF)`나 `.StartsWith("`u{FEFF}")`로 확인하면 늘 참이 됩니다(문화권 비교가 이 글자를 무시함). 그대로 첫 글자를 잘라 줄 맨 앞 글자를 잃은 일이 있습니다(2026-10-23 v7 작업). `$s.Length -gt 0 -and $s[0] -eq [char]0xFEFF`로 확인하거나 `StartsWith(…, [StringComparison]::Ordinal)`을 씁니다.
- .NET 메서드의 문자열 인자에 `$null`을 넘기면 빈 문자열('')로 바뀝니다(예: `File.Replace`의 백업 경로). '없음'을 넘기려면 `[NullString]::Value`를 씁니다(2026-10-24 v7 배포 스크립트).

## 크롬 화면 읽기 (시험할 때 알아 둘 것)

- 크롬 창이 다른 창에 **완전히 가려지면** 웹 요소가 비어 아무것도 못 읽습니다. 앞에 있는 탭만 읽힙니다.
- 개발 PC 크롬 155는 렌더 창이 비어 최상위 창에서만 읽힙니다.
- 개발 PC는 LGDisplayExtension 오버레이가 `ElementFromPoint`를 가로챕니다. 그래서 좌표로 요소를 찾는 시험은 믿을 수 없습니다.
- 백그라운드로 눌러도 크롬이 스스로 앞으로 나오는 경우가 많습니다.

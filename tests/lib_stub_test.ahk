#NoTrayIcon
#Warn All, Off
#Warn VarUnset, StdOut          ; 약속 밖 이름을 쓰면 '값이 없는 변수' 경고가 출력됨 (design_split 12-2 1번, 시험 t10)
OnError((e, m) => (FileAppend("ERR " e.Message "`n", "*", "UTF-8"), ExitApp(1)))
; [8단계 라이브러리 스텁 검사] 실행 파일의 약속 이름만 정의하고 라이브러리를 불러옴 -> /validate 출력 0줄이어야 함 (tests\run_all.ps1 - 7.5.0부터)
;  - 경고가 나면 라이브러리가 약속 밖의 실행 파일 이름(함수·전역)을 쓰는 것
;  - 7.5.0 (2026-10-27): 화면 글·기록을 실행 파일 [파트 0]으로 옮겨 약속이 바뀜 (라이브러리 머리 [약속] 목록과 같게)
;    · 새 약속: Log · StopForBgClickFail · StopForFocusLost / 그대로: ConfigNotice.AddWarnings
;    · 뺀 약속: ScriptVersion · EmergencyStopMacro · LoadOptions (옮긴 함수만 썼음)
;    · Log는 꼭 인자 둘로: 없으면 AutoHotkey 내장 Log(상용로그, 인자 1개)로 잡혀 'Too many parameters passed to function.' 불러오기 오류 (개발 PC 시험 2026-10-27)
Log(msg, rawTail := "") {
}
StopForBgClickFail(target, why) {
}
StopForFocusLost(nowHwnd, beforeClick := false) {
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
    }
}
#Include %A_ScriptDir%\..\hk_lib_v7.ahk
ExitApp(0)

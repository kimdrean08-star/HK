#NoTrayIcon
#Warn All, Off
#Warn VarUnset, StdOut          ; 약속 밖 이름을 쓰면 '값이 없는 변수' 경고가 출력됨 (design_split 12-2 1번, 시험 t10)
OnError((e, m) => (FileAppend("ERR " e.Message "`n", "*", "UTF-8"), ExitApp(1)))
; [8단계 라이브러리 스텁 검사] 실행 파일의 약속 4개만 정의하고 라이브러리를 불러옴 -> /validate 경고 0줄이어야 함
;  - 경고가 나면 라이브러리가 약속 밖의 실행 파일 이름(함수·전역)을 쓰는 것
;  - (2026-10-26) 오류 파일 '결정 읽기' 훅 StopFactsFn은 라이브러리 전역(초기값 0)이라 여기서 정하지 않음 - 실행 파일이 시작 때 값만 넣음
;    (라이브러리가 실행 파일의 FlowScan을 직접 부르면 여기서 경고가 나야 함)
global ScriptVersion := "0.0.0"
EmergencyStopMacro(cause := "") {
}
LoadOptions() {
}
class ConfigNotice {
    static AddWarnings(label, warnings) {
    }
}
#Include %A_ScriptDir%\..\hk_lib_v7.ahk
ExitApp(0)

#NoTrayIcon
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | " e.Extra " | line " e.Line "`n" e.Stack "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [1단계 흉내 실행] [옵션] 새 키 4개 - 실제 salesforce_auto_v7.ahk에서 뗀 OptionSpecs·ParseOptions·OptionValue·ApplyOptions (t1o_blocks.ahk)
#Include %A_ScriptDir%\t1o_blocks.ahk
global HudAlpha := 170, HudGui := "", DefaultSearchTerm := "정수기", RecommendWaitSec := 20, LogEnabled := true, LogEnabledIni := true, LogKeepDays := 14
global HudFontSize := 14   ; 7.7.2 [옵션] HUD글자크기
global HudAlphaUser := 0   ; 0.1.0 HUD 설정 창 투명도 (0 = 없음)
global HudFontUser := 0    ; 0.3.0 HUD 설정 창 글자 크기 (0 = 없음)
global WaitScale := 1.0, StaleRecheckSec := 10, CsmsLookupOn := true, F3ResultTarget := "기타_기타", StepLogOn := true
global Logged := [], LabelsRefreshed := 0
class PopupManager {
    static Alpha := 225
}
P(s) => FileAppend(s "`n", "*", "UTF-8")
Log(msg, rawTail := "") {
    global Logged
    Logged.Push(msg)
}
RefreshScreenLabels() {
    global LabelsRefreshed
    LabelsRefreshed += 1
}
Check(name, got, want) => P(((got == want) ? "통과 " : "실패 ") name " (값 '" got "' / 기대 '" want "')")
Warns(r) {
    s := ""
    for w in r.warnings
        s .= " / " w
    return s
}

; 1) 정상 값 (cfg t_cfg 경우)
r := ParseOptions("대기배율 = 1.5`n재확인초 = 15`nCSMS조회 = 끄기`n처리결과 = 기타_상담완료")
Check("대기배율 1.5", r.data["대기배율"], 1.5)
Check("재확인초 15", r.data["재확인초"], 15)
Check("CSMS조회 끄기", r.data["CSMS조회"], false)
Check("처리결과 이름", r.data["처리결과"], "기타_상담완료")
Check("경고 없음", r.warnings.Length, 0)

; 2) 띄어 쓴 키·소문자 키·빈 값·범위 밖 정수
r := ParseOptions("대기 배율 = 0.75`ncsms조회 = on`n처리결과 =`n재확인초 = 2")
Check("띄어 쓴 키 0.75", r.data["대기배율"], 0.75)
Check("소문자 키 csms조회 on", r.data["CSMS조회"], true)
Check("처리결과 빈 값 = 건너뜀", r.data["처리결과"], "")
Check("재확인초 2 -> 기본 10 + 경고", r.data["재확인초"] "/" r.warnings.Length, "10/1")

; 3) base 3.1 목록: 0.2·3.5·빠름·1,5·1.234 -> 1.0 + 경고 / 아니 -> 켜기 + 경고 / 31자 -> 기본 + 경고
for v in ["0.2", "3.5", "빠름", "1,5", "1.234", ""] {
    r := ParseOptions("대기배율 = " v)
    Check("대기배율 '" v "' -> 1.0 + 경고", r.data["대기배율"] "/" r.warnings.Length, "1.0/1")
}
for v in ["0.5", "3.0", "3", "2.25"] {
    r := ParseOptions("대기배율 = " v)
    Check("대기배율 '" v "' 받음", r.data["대기배율"] "/" r.warnings.Length, Float(v) "/0")
}
r := ParseOptions("CSMS조회 = 아니")
Check("CSMS조회 아니 -> 켜기 + 경고", r.data["CSMS조회"] "/" r.warnings.Length, "1/1")
P("   경고 문구:" Warns(r))
r := ParseOptions("처리결과 = 가나다라마바사아자차카타파하가나다라마바사아자차카타파하가나다")
Check("처리결과 31자 -> 기본 + 경고", r.data["처리결과"] "/" r.warnings.Length, "기타_기타/1")
r := ParseOptions("로그 = 모름")
Check("로그 잘못된 값 -> 줄 없음 처리", r.data.Has("로그") "/" r.warnings.Length, "0/1")

; 4) 줄 없음 -> 기본값 (OptionValue)
Check("처리결과 줄 없음 -> 기타_기타", OptionValue(Map(), "처리결과"), "기타_기타")
Check("대기배율 줄 없음 -> 1.0", OptionValue(Map(), "대기배율"), 1.0)
Check("재확인초 줄 없음 -> 10", OptionValue(Map(), "재확인초"), 10)
Check("CSMS조회 줄 없음 -> 켜기", OptionValue(Map(), "CSMS조회"), true)

; 5) ApplyOptions -> 전역 4개 + 요약 줄 + 라벨 다시 넘김
ApplyOptions(Map())                       ; 처음 적용 (구역 없음 - 기록 생략)
Check("처음 적용 기록 생략", Logged.Length, 0)
ApplyOptions(Map("대기배율", 1.5, "재확인초", 15, "CSMS조회", false, "처리결과", ""))
Check("WaitScale", WaitScale, 1.5)
Check("StaleRecheckSec", StaleRecheckSec, 15)
Check("CsmsLookupOn", CsmsLookupOn, false)
Check("F3ResultTarget", F3ResultTarget, "")
Check("라벨 다시 넘김 2번", LabelsRefreshed, 2)
P("   " Logged[Logged.Length])
Check("요약 줄 새 키", InStr(Logged[Logged.Length], "· 대기배율 1.5 · 재확인초 15 · CSMS조회 끄기 · 처리결과 (건너뜀)") > 0, true)
ApplyOptions(Map())
Check("기본으로 되돌림", WaitScale "/" StaleRecheckSec "/" CsmsLookupOn "/" F3ResultTarget, "1.0/10/1/기타_기타")
; 6) [옵션] 단계기록 (2026-10-24 사용자 요청 - 점검 모드 ② WaitUntil 'WAIT' 줄)
r := ParseOptions("단계기록 = 끄기")
Check("단계기록 끄기", r.data["단계기록"], false)
r := ParseOptions("단계 기록 = 아니")
Check("단계기록 잘못된 값 -> 켜기 + 경고", r.data["단계기록"] "/" r.warnings.Length, "1/1")
Check("단계기록 줄 없음 -> 켜기", OptionValue(Map(), "단계기록"), true)
ApplyOptions(Map("단계기록", false))
Check("StepLogOn 끄기", StepLogOn, false)
Check("요약 줄 단계기록", InStr(Logged[Logged.Length], "· 단계기록 끄기") > 0, true)
ApplyOptions(Map())
Check("StepLogOn 기본 켜기", StepLogOn, true)
; 7) [옵션] 같은키간격 (7.7.1 사용자 2026-10-30 - 같은 F키를 이 ms 안에 두 번 = 둘째 버림, 0 = 끔)
Check("같은키간격 줄 없음 -> 150 (0.0.1)", OptionValue(Map(), "같은키간격"), 150)
r := ParseOptions("같은 키 간격 = 0")
Check("같은키간격 0 받음 (끔)", r.data["같은키간격"] "/" r.warnings.Length, "0/0")
r := ParseOptions("같은키간격 = 3000")
Check("같은키간격 3000 -> 기본 150 + 경고", r.data["같은키간격"] "/" r.warnings.Length, "150/1")
ApplyOptions(Map("같은키간격", 300))
Check("KeyQ.dupMs 300 + 요약 줄", KeyQ.dupMs "/" (InStr(Logged[Logged.Length], "· 같은키간격 300") > 0), "300/1")
ApplyOptions(Map())
Check("KeyQ.dupMs 기본 150 (0.0.1 - 예전 300)", KeyQ.dupMs, 150)
; 8) [옵션] HUD글자크기 (7.7.2 사용자 2026-11-02 - 기본 14, 8~24, 다음 HUD 만들 때(F12) 반영)
Check("HUD글자크기 줄 없음 -> 14", OptionValue(Map(), "HUD글자크기"), 14)
r := ParseOptions("HUD 글자 크기 = 18")
Check("HUD글자크기 18 받음", r.data["HUD글자크기"] "/" r.warnings.Length, "18/0")
r := ParseOptions("HUD글자크기 = 40")
Check("HUD글자크기 40 -> 기본 14 + 경고", r.data["HUD글자크기"] "/" r.warnings.Length, "14/1")
ApplyOptions(Map("HUD글자크기", 12))
Check("HudFontSize 12 + 요약 줄", HudFontSize "/" (InStr(Logged[Logged.Length], "· HUD글자크기 12") > 0), "12/1")
ApplyOptions(Map())
Check("HudFontSize 기본 14", HudFontSize, 14)
; 9) 0.1.0 HUD 설정 창 투명도 (사용자 2026-11-02): hud_config.ini에 저장 값이 있으면 [옵션] HUD투명도보다 우선 (요약 줄에 '안 씀')
ApplyOptions(Map("HUD투명도", 200))
Check("저장 값 없음 -> [옵션] HUD투명도 200", HudAlpha "/" (InStr(Logged[Logged.Length], "· HUD투명도 200 ·") > 0), "200/1")
HudAlphaUser := 120
ApplyOptions(Map("HUD투명도", 210))
Check("저장 값 120 -> HudAlpha 120 (옵션 210은 안 씀) + 요약 줄 '안 씀'", HudAlpha "/" (InStr(Logged[Logged.Length], "· HUD투명도 210(안 씀 - HUD 설정 창 값 120) ·") > 0), "120/1")
ApplyOptions(Map())
Check("저장 값 120 + 옵션 줄 없음 -> 그대로 120", HudAlpha, 120)
HudAlphaUser := 0
ApplyOptions(Map())
Check("저장 값 없음 + 옵션 줄 없음 -> 기본 225", HudAlpha, 225)
Check("HudAlphaPick: 저장 값 있음·없음", HudAlphaPick(225, 90) "/" HudAlphaPick(225, 0), "90/225")
; 10) 0.3.0 HUD 설정 창 글자 크기 (사용자 2026-11-06): 저장 값이 있으면 요약 줄에 '안 씀' (투명도와 같은 표기 - 다음 HUD 만들 때 저장 값을 씀)
HudFontUser := 18
ApplyOptions(Map("HUD글자크기", 16))
Check("저장 글자 18 + 옵션 16 -> 요약 줄 'HUD글자크기 16(안 씀 - HUD 설정 창 값 18)' (HudFontSize는 옵션 값 - [기본값]이 씀)", HudFontSize "/" (InStr(Logged[Logged.Length], "· HUD글자크기 16(안 씀 - HUD 설정 창 값 18)") > 0), "16/1")
HudFontUser := 0
ApplyOptions(Map())
Check("저장 값 없음 -> 요약 줄에 '안 씀' 없음", (InStr(Logged[Logged.Length], "HUD글자크기 14") > 0 && !InStr(Logged[Logged.Length], "안 씀 - HUD 설정 창 값 18")) ? 1 : 0, 1)
ExitApp(0)
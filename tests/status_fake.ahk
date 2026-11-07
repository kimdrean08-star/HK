; [0.6.0 상태 줄 시험 가짜] make_t1·t1d·t10·t11·t4가 블록 파일 끝에 붙임 (창 없이 - HUD 상태 줄 그리기만 가짜)
;  - 실제 HudStatusDraw는 HUD 글 칸을 만들고 재는 함수라 흉내 실행에서 뺌 -> 부른 차례를 StatusLog에 '출처:글'로 남김 (StatusLog가 없으면 남기지 않음)
;  - 길 고르기(TipShowNow·HudStatusOn)·마지막 결과(HudStatusRemember)·글 나누기(HudStatusParts) 등은 실제 블록
HudStatusDraw(top := "") {
    global StatusLog
    try StatusLog.Push(HudStat.src ":" HudStat.text)
    return 0
}

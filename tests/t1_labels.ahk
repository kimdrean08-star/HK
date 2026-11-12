#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | line " e.Line "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
#Include %A_ScriptDir%\생성\t1l_blocks.ahk
global ProductMap := Map("상냉장", { mid: "냉장고", midIndex: 2, subIndex: 1 }), F3ResultTarget := "기타_완료"
global SymptomList := [{ name: "계약 관련", keyword: "계약 관련" }, { name: "명의 변경/상이", keyword: "명의 변경" }]
P(s) => FileAppend(s "`n", "*", "UTF-8")
RefreshScreenLabels()
P("라벨 " UIAHelper.labels.Count "개 / 앞부분 " UIAHelper.prefixes.Length "개")
for nm in ["Search", "냉장고", "상냉장", "명의 변경", "기타_완료", "정수기", "홍길동", "구독여부 편집", "처리결과기타_완료처리결과 편집", "상담 결과 추천 (2)"]
    P("'" nm "' -> " UIAHelper.NameShown(nm))
P(((UIAHelper.NameShown("계약종료일") == "'계약종료일'") ? "통과 " : "실패 ") "0.10.0 CSMS '계약종료일' 머리글은 이름표 목록에 있어 그대로 (오류 파일 요소 정보 - 목록 밖이면 '(이름 5자)')")
ExitApp(0)
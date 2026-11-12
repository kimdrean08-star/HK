#NoTrayIcon
#SingleInstance Off
#Warn All, Off
OnError((e, m) => (FileAppend("ERR " e.Message " | " e.What " | line " e.Line "`n", "*", "UTF-8"), ExitApp(2), 1))
#Requires AutoHotkey v2.0
; [2단계 흉내 실행] 클립보드 되돌리기·복사 - 실제 클립보드 대신 FakeClipboard (extract_blocks -Fake)
#Include %A_ScriptDir%\생성\t2c_blocks.ahk
global FakeClipboard := "처음", FakeCopyOk := true, Sent := []
P(s) => FileAppend(s "`n", "*", "UTF-8")
Check(name, ok) => P((ok ? "통과 " : "실패 ") name)
FakeSend(k) {
    global Sent, FakeCopyOk, FakeClipboard
    Sent.Push(k)
    if (k == "^c" && FakeCopyOk)
        FakeClipboard := "  12345678`r`n"
}
global ClipWaitThrow := false   ; 0.6.0 사용자 선택 D5: 참이면 ClipWait가 오류를 던짐 (클립보드를 잡은 다른 프로그램 흉내)
FakeClipWait(t := "") {
    if (ClipWaitThrow)
        throw Error("클립보드 열기 실패 (시험)")
    return (FakeClipboard != "")
}
class FakeAll {
    __New(n) => this.Size := n
}
Check("빈 백업 -> 비움", SafeRestoreClipboard("", "") && FakeClipboard == "")
Check("글자 백업 -> 글자", SafeRestoreClipboard("", "abc") && FakeClipboard == "abc")
o := FakeAll(10)
Check("서식 백업 -> 서식 먼저", SafeRestoreClipboard(o, "abc") && FakeClipboard == o)
Check("크기 0 서식 + 글자 -> 글자", SafeRestoreClipboard(FakeAll(0), "xyz") && FakeClipboard == "xyz")
Check("복사 한 번 -> 값", CopySelection() == "12345678" && Sent.Length == 1)
FakeCopyOk := false, Sent := []
Check("복사 실패 -> 다시 복사 안 함", CopySelection() == "" && Sent.Length == 1)
FakeCopyOk := true, Sent := [], ClipWaitThrow := true
Check("D5 클립보드 오류 -> 오류 창 없이 빈 값 (호출부는 '복사 응답 없음' 길)", CopySelection() == "" && Sent.Length == 1)
ClipWaitThrow := false
ExitApp(0)
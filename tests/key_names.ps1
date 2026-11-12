# [0.10.0 단축키 표 블록 이름] 여러 make_t*.ps1이 함께 씀 - 툴팁(Tip)·멈춤 도우미(StopMacro)·팝업·옵션·설정 검사가 단축키 표(KeyTbl·KeyText 등)를 부름
#  - 쓰는 법: $names = @($names) + (& (Join-Path $PSScriptRoot 'key_names.ps1'))
#  - KeysApply(Hotkey 등록)는 넣지 않음 - ApplyOptions를 부르는 시험 본문은 가짜 KeysApply를 둠 (시험 중 진짜 단축키를 등록하지 않게)
@('class:KeyTbl', 'KeyActs', 'KeyAct', 'KeyIds', 'KeysDefaultBind', 'KeysSet', 'KeyBase', 'KeyHasMod', 'KeySpecParse', 'KeyLabel', 'KeyBaseLabel',
  'KeyModList', 'KeyChoices', 'KeySpecOk', 'KeyBlockedWhy', 'KeyShortName', 'KeyBindCheck', 'KeysFromOpt', 'KeyPopSlot', 'KeyPopPhys', 'KeyPopLab',
  'KeyJobOf', 'KeyQueueRole', 'KeysPlan', 'KeyTbl_SlotIn', 'KeysPlanSig', 'KeysChangedText', 'KeyText', 'KeyTextOne',
  'KeyBlockedList', 'KeyBlockedText', 'KeysIsDefault', 'KeysNoteTake', 'KeyTextRange', 'KeyRunNext', 'KeyJosa', 'JobKeyLabel')   # (0.10.0 점검 고침 / 0.13.5 JobKeyLabel - KeyText 머리 '[작업]')
#Requires AutoHotkey v2.0
#Include ..\lib\vim_setting_schema.ahk

AssertEqual(Actual, Expected, Label){
  if (Actual != Expected){
    throw Error(Label ": expected [" Expected "], got [" Actual "]")
  }
}

try {
  Schema := VimSettingSchema.Build("", ",")
  Values := VimSettingSchema.Values(Schema)
  AssertEqual(Values["VimArrowKeys"], 0, "Arrow motions are opt-in")
  Values["VimArrowKeys"] := "1"

  Values["VimCaretWidthThin"] := " "
  Values["VimCaretWidthThick"] := "20"
  Normalized := VimSettingSchema.NormalizeValues(Schema, Values, ",")
  AssertEqual(Normalized["VimArrowKeys"], 1, "Arrow motions can be enabled")
  AssertEqual(Normalized["VimCaretWidthThin"], "", "Blank width stays automatic")
  AssertEqual(Normalized["VimCaretWidthThick"], 20, "Maximum width is accepted")
  AssertEqual(Type(Normalized["VimCaretWidthThick"]), "Integer", "Width has integer type")

  for InvalidWidth in [0, 21, "wide"] {
    Values["VimCaretWidthThin"] := InvalidWidth
    Rejected := false
    try VimSettingSchema.NormalizeValues(Schema, Values, ",")
    catch ValueError {
      Rejected := true
    }
    AssertEqual(Rejected, true, "Apply rejects invalid width " InvalidWidth)

    Warnings := []
    Normalized := VimSettingSchema.NormalizeValuesWithFallback(Schema, Values, ",", Warnings)
    AssertEqual(Normalized["VimCaretWidthThin"], "", "Startup falls back to automatic")
    AssertEqual(Normalized["VimCaretWidthThick"], 20, "Other settings survive fallback")
    AssertEqual(Warnings.Length, 1, "Invalid width produces one warning")
  }

  Values := VimSettingSchema.Values(Schema)
  Values["VimShiftEnter"] := "ahk_exe demo.exe, ahk_exe demo.exe"
  Values["VimCtrlEnter"] := "AHK_EXE DEMO.EXE, ahk_exe different.exe"
  Values := VimSettingSchema.NormalizeValues(Schema, Values, ",")
  AssertEqual(Values["VimShiftEnter"], "ahk_exe demo.exe", "Duplicate list entries are removed")

  Rejected := false
  try VimSettingSchema.ValidateExclusiveGroups(Schema, Values, ",")
  catch ValueError {
    Rejected := true
  }
  AssertEqual(Rejected, true, "Apply rejects an app in both line-break groups")

  Warnings := []
  VimSettingSchema.RepairExclusiveGroups(Schema, Values, ",", Warnings)
  ; AutoHotkey Map iterates these keys by name, so VimCtrlEnter is first.
  AssertEqual(Values["VimCtrlEnter"], "AHK_EXE DEMO.EXE,ahk_exe different.exe", "Startup keeps the first group")
  AssertEqual(Values["VimShiftEnter"], "", "Startup removes the duplicate from the later group")
  AssertEqual(Warnings.Length, 1, "Group conflict produces one warning")
  VimSettingSchema.ValidateExclusiveGroups(Schema, Values, ",")

  FileAppend("Settings schema checks passed." Chr(10), "*")
} catch Error as Err {
  FileAppend(Err.Message " (line " Err.Line ")" Chr(10), "**")
  ExitApp(1)
}
ExitApp(0)

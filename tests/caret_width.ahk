#Requires AutoHotkey v2.0
#Include ..\lib\vim_caret.ahk

; Exercise the production mode-switch code without moving foreground focus.
class SmokeCaret extends VimCaret{
  Refocus(){
  }
}

class SmokeVim{
  Conf := Map("VimChangeCaretWidth", Map("val", 1))
  Widths := Map("VimCaretWidthThin", "", "VimCaretWidthThick", "")
  Mode := "Vim_Insert"

  State {
    get => this
  }
  GetVal(Key){
    return this.Widths[Key]
  }
  IsCurrentVimMode(Mode){
    return this.Mode == Mode
  }
  StrIsInCurrentVimMode(Part){
    return InStr(this.Mode, Part) != 0
  }
}

CheckWidth(Caret, Expected, Label){
  Actual := Caret.GetCaretWidth()
  if (Actual != Expected){
    throw Error(Label ": expected " Expected ", got " Actual)
  }
}

Vim := SmokeVim()
SystemCaret := SmokeCaret(Vim)
Original := SystemCaret.GetCaretWidth()
Caret := SystemCaret
Status := 0
try {
  if (Original == ""){
    throw Error("Could not read the Windows caret width")
  }
  for Baseline in [3, 7] {
    if !SystemCaret.SetCaretWidth(Baseline){
      throw Error("Could not set test baseline")
    }
    Caret := SmokeCaret(Vim)
    Caret.ConfigureWidths()
    Thin := Baseline < 5 ? Baseline : 1
    Thick := Baseline < 5 ? 10 : Baseline
    Vim.Mode := "Vim_Insert"
    Caret.SetCaret()
    CheckWidth(Caret, Thin, "Insert from " Baseline)
    Vim.Mode := "Vim_Normal"
    Caret.SetCaret()
    CheckWidth(Caret, Thick, "Normal from " Baseline)
    Vim.Mode := "Vim_Insert"
    Caret.SetCaret()
    CheckWidth(Caret, Thin, "Return to Insert from " Baseline)
    Vim.Mode := "Vim_Normal"
    Caret.SetCaret()
    if (Baseline == 3){
      Caret.Restore(false)
    } else {
      Caret.OnScriptExit("Exit", 0)
    }
    CheckWidth(Caret, Baseline, "Restore from Normal")

    Vim.Widths["VimCaretWidthThin"] := 2
    Vim.Widths["VimCaretWidthThick"] := 12
    Caret.ConfigureWidths()
    Vim.Mode := "Vim_Insert"
    Caret.SetCaret()
    CheckWidth(Caret, 2, "Configured thin width")
    Vim.Mode := "Vim_Normal"
    Caret.SetCaret()
    CheckWidth(Caret, 12, "Configured thick width")
    Vim.Widths["VimCaretWidthThin"] := ""
    Vim.Widths["VimCaretWidthThick"] := ""
    Caret.ConfigureWidths()
    Caret.SetCaret()
    CheckWidth(Caret, Thick, "Clearing override restores automatic width")
    Caret.Restore(false)
  }
  FileAppend("Caret mode changes and restoration passed." Chr(10), "*")
} catch Error as Err {
  FileAppend(Err.Message " (line " Err.Line ")" Chr(10), "**")
  Status := 1
} finally {
  Caret.Restore(false)
  if (Original != ""){
    Caret.SetCaretWidth(Original)
  }
}
ExitApp(Status)

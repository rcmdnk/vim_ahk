class VimCaret{
  __New(Vim){
    this.Vim := Vim
    this.OriginalWidth := this.GetCaretWidth()
    ; True once this script has changed the system caret width
    this.Changed := false
    ; Do not leave the thick caret behind when the script ends
    OnExit(ObjBindMethod(this, "OnScriptExit"))
  }

  ConfigureWidths(){
    if (this.OriginalWidth == ""){
      this.OriginalWidth := this.GetCaretWidth()
    }
    Thin := this.Vim.GetVal("VimCaretWidthThin")
    Thick := this.Vim.GetVal("VimCaretWidthThick")
    this.ThinWidth := Thin == "" ? this.GetAutomaticWidth(false) : Thin
    this.ThickWidth := Thick == "" ? this.GetAutomaticWidth(true) : Thick
  }

  SetCaret(Mode:=""){
    if (this.Vim.Conf["VimChangeCaretWidth"]["val"] == 0 || this.OriginalWidth == ""){
      return
    }
    IsWideMode := this.Vim.State.IsCurrentVimMode("Vim_Normal")
      || this.Vim.State.StrIsInCurrentVimMode("Visual")
    this.SetCaretWidth(IsWideMode ? this.ThickWidth : this.ThinWidth)
  }

  GetAutomaticWidth(IsWideMode){
    OriginalWidth := this.OriginalWidth == "" ? 1 : this.OriginalWidth
    if (OriginalWidth < 5){
      return IsWideMode ? 10 : OriginalWidth
    }
    return IsWideMode ? OriginalWidth : 1
  }

  ; Revert the caret width changed by SetCaret
  Restore(DoRefocus := true){
    if (!this.Changed){
      return
    }
    this.SetCaretWidth(this.OriginalWidth, DoRefocus)
  }

  OnScriptExit(ExitReason, ExitCode){
    this.Restore(false)
  }

  ; Returns the current caret width of the system, or "" if it can not be read
  GetCaretWidth(){
    SPI_GETCARETWIDTH := 0x2006
    CARETWIDTH := Buffer(4, 0)
    if !DllCall("SystemParametersInfo", "UInt", SPI_GETCARETWIDTH, "UInt", 0, "Ptr", CARETWIDTH, "UInt", 0){
      return ""
    }
    return NumGet(CARETWIDTH, 0, "UInt")
  }

  SetCaretWidth(Width, DoRefocus := true){
    ; Changing the caret width and refocusing are heavy,
    ; do nothing if the system already uses the requested width
    if (this.GetCaretWidth() == Width){
      if (Width == this.OriginalWidth){
        this.Changed := false
      }
      return true
    }
    CARETWIDTH := Width
    ; SPI := SystemParametersInfo
    SPI_SETCARETWIDTH := 0x2007
    SPIF_UPDATEINIFILE := 0x01
    SPIF_SENDCHANGE := 0x02
    fWinIni := SPIF_UPDATEINIFILE | SPIF_SENDCHANGE
    if !DllCall("SystemParametersInfo", "UInt", SPI_SETCARETWIDTH, "UInt", 0, "Ptr", CARETWIDTH, "UInt", fWinIni){
      return false
    }
    this.Changed := Width != this.OriginalWidth
    ; Switch focus to another window and back to update caret Width
    if (DoRefocus){
      this.Refocus()
    }
    return true
  }

  Refocus(){
    ; Get ID of current active window
    hwnd := WinGetID("A")

    ; Activate desktop
    try {
      WinActivate("ahk_class Progman")
    } catch Error {
      try {
        WinActivate("ahk_class WorkerW")
      } catch Error {
      }
    }

;   ; Re-activate current window
    WinActivate("ahk_id " hwnd)
  }
}


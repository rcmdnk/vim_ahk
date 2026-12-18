class VimCaret{
  __New(Vim){
    this.Vim := Vim
    this.OriginalWidth := this.GetCaretWidth()
    this.Changed := false
    OnExit(ObjBindMethod(this, "OnScriptExit"))
  }

  SetCaret(Mode:=""){
    if (this.Vim.Conf["VimChangeCaretWidth"]["val"] == 0){
      return
    }
    CurrentWidth := this.GetCaretWidth()
    if (CurrentWidth == ""){
      return
    }
    if (this.OriginalWidth == ""){
      this.OriginalWidth := CurrentWidth
    }

    IsWideMode := this.Vim.State.IsCurrentVimMode("Vim_Normal")
      || this.Vim.State.StrIsInCurrentVimMode("Visual")
    Width := this.Vim.GetVal(IsWideMode ? "VimCaretWidthThick" : "VimCaretWidthThin")
    if (Width == ""){
      Width := this.GetAutomaticWidth(IsWideMode)
    }

    if (CurrentWidth != Width && this.SetCaretWidth(Width)){
      this.Changed := Width != this.OriginalWidth
      this.Refocus()
    }
  }

  GetAutomaticWidth(IsWideMode){
    OriginalWidth := this.OriginalWidth == "" ? 1 : this.OriginalWidth
    if (OriginalWidth < 5){
      return IsWideMode ? 10 : OriginalWidth
    }
    return IsWideMode ? OriginalWidth : 1
  }

  Restore(DoRefocus := true){
    if (!this.Changed){
      return
    }
    if (this.GetCaretWidth() == this.OriginalWidth){
      this.Changed := false
    } else if (this.SetCaretWidth(this.OriginalWidth)){
      this.Changed := false
      if (DoRefocus){
        this.Refocus()
      }
    }
  }

  OnScriptExit(ExitReason, ExitCode){
    this.Restore(false)
  }

  ; Returns the current system caret width, or "" if it cannot be read.
  GetCaretWidth(){
    SPI_GETCARETWIDTH := 0x2006
    CARETWIDTH := Buffer(4, 0)
    if !DllCall("SystemParametersInfo", "UInt", SPI_GETCARETWIDTH, "UInt", 0, "Ptr", CARETWIDTH, "UInt", 0){
      return ""
    }
    return NumGet(CARETWIDTH, 0, "UInt")
  }

  SetCaretWidth(Width){
    SPI_SETCARETWIDTH := 0x2007
    SPIF_SENDCHANGE := 0x02
    SPIF_UPDATEINIFILE := 0x01
    return DllCall("SystemParametersInfo", "UInt", SPI_SETCARETWIDTH, "UInt", 0
      , "Ptr", Width, "UInt", SPIF_UPDATEINIFILE | SPIF_SENDCHANGE, "Int")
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


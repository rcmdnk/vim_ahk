class VimCaret{
  __New(Vim){
    this.Vim := Vim
    this.caretwidths := Map("Normal", 10
      , "Visual", 10
      , "Insert", 1
      , "Default", 1)
    ; True once this script has changed the system caret width
    this.Changed := false
    ; Do not leave the thick caret behind when the script ends
    OnExit(ObjBindMethod(this, "OnScriptExit"))
  }

  SetCaret(Mode:=""){
    if (this.Vim.Conf["VimChangeCaretWidth"]["val"] == 0){
      return
    }
    Width := ""
    if this.Vim.State.IsCurrentVimMode("Vim_Normal"){
      Width := this.caretwidths["Normal"]
    }else if this.Vim.State.StrIsInCurrentVimMode("Visual"){
      Width := this.caretwidths["Visual"]
    }else if this.Vim.State.IsCurrentVimMode("Insert"){
      Width := this.caretwidths["Insert"]
    }else{
      Width := this.caretwidths["Default"]
    }
    this.SetCaretWidth(Width)
    this.Changed := true
  }

  ; Revert the caret width changed by SetCaret
  Restore(DoRefocus := true){
    if (!this.Changed){
      return
    }
    this.Changed := false
    this.SetCaretWidth(this.caretwidths["Default"], DoRefocus)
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

  ; Expects argument "Width" in hex
  SetCaretWidth(Width, DoRefocus := true){
    ; Changing the caret width and refocusing are heavy,
    ; do nothing if the system already uses the requested width
    if (this.GetCaretWidth() == Width){
      return
    }
    CARETWIDTH := Width
    ; SPI := SystemParametersInfo
    SPI_SETCARETWIDTH := 0x2007
    SPIF_UPDATEINIFILE := 0x01
    SPIF_SENDCHANGE := 0x02
    fWinIni := SPIF_UPDATEINIFILE | SPIF_SENDCHANGE
    DllCall("SystemParametersInfo", "UInt", SPI_SETCARETWIDTH, "UInt", 0, "UInt", CARETWIDTH, "UInt", fWinIni)
    ; Switch focus to another window and back to update caret Width
    if (DoRefocus){
      this.Refocus()
    }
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


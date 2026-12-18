class VimCaret{
  __New(Vim){
    this.Vim := Vim
    this.OriginalWidth := ""
    this.LastWidth := ""
    this.RecoveryKey := "HKCU\Software\vim_ahk"
    this.RecoveryValue := "CaretWidthRecovery"
    this.Lock := 0
    OnExit(ObjBindMethod(this, "OnScriptExit"))
    this.InitializeWidth()
  }

  InitializeWidth(){
    if (!this.Lock){
      ; Only one running copy may own the recovery record in this session.
      Handle := DllCall("CreateMutexW", "Ptr", 0, "Int", 0
        , "WStr", "Local\vim_ahk.CaretWidth", "Ptr")
      AlreadyExists := A_LastError == 183
      if (!Handle){
        return false
      }
      if (AlreadyExists){
        DllCall("CloseHandle", "Ptr", Handle)
        return false
      }
      this.Lock := Handle
    }
    if (this.OriginalWidth == ""){
      if (!this.RestoreWidth()){
        return false
      }
      this.OriginalWidth := this.GetCaretWidth()
    }
    return this.OriginalWidth != ""
  }

  SetCaret(Mode:=""){
    if (this.Vim.Conf["VimChangeCaretWidth"]["val"] == 0){
      return
    }
    WasCritical := A_IsCritical
    Critical("On")
    try {
      Changed := this.ApplyModeWidth()
    } finally {
      Critical(WasCritical)
    }
    if (Changed){
      this.Refocus()
    }
  }

  ApplyModeWidth(){
    if (!this.InitializeWidth()){
      return false
    }
    CurrentWidth := this.GetCaretWidth()
    if (CurrentWidth == ""){
      return false
    }

    ; Treat a width chosen outside vim_ahk as the new baseline.
    if (this.LastWidth != "" && CurrentWidth != this.LastWidth){
      if (!this.ClearRecovery()){
        return false
      }
      this.LastWidth := ""
    }
    if (this.LastWidth == ""){
      this.OriginalWidth := CurrentWidth
    }

    IsWideMode := this.Vim.State.IsCurrentVimMode("Vim_Normal")
      || this.Vim.State.StrIsInCurrentVimMode("Visual")
    Width := this.Vim.GetVal(IsWideMode ? "VimCaretWidthThick" : "VimCaretWidthThin")
    if (Width == ""){
      Width := this.GetAutomaticWidth(IsWideMode)
    }
    if (CurrentWidth == Width){
      return false
    }

    ; Save both sides of the write so a crash before or after it is recoverable.
    try {
      RegWrite(this.OriginalWidth "," CurrentWidth "," Width, "REG_SZ"
        , this.RecoveryKey, this.RecoveryValue)
    } catch {
      return false
    }
    if (!this.SetCaretWidth(Width)){
      return false
    }
    this.LastWidth := Width
    return true
  }

  GetAutomaticWidth(IsWideMode){
    OriginalWidth := this.OriginalWidth
    if (OriginalWidth == ""){
      OriginalWidth := this.GetCaretWidth()
      if (OriginalWidth == ""){
        OriginalWidth := 1
      }
    }
    if (OriginalWidth < 5){
      return IsWideMode ? 10 : OriginalWidth
    }
    return IsWideMode ? OriginalWidth : 1
  }

  Restore(DoRefocus := true){
    if (!this.Lock){
      return
    }
    WasCritical := A_IsCritical
    Critical("On")
    try {
      Result := this.RestoreWidth(true)
    } finally {
      Critical(WasCritical)
    }
    if (Result == 2 && DoRefocus){
      this.Refocus()
    }
  }

  ; Returns 0 on failure, 1 if no write was needed, or 2 after a successful write.
  RestoreWidth(UseLastWidth := false){
    try {
      Record := RegRead(this.RecoveryKey, this.RecoveryValue, "")
    } catch {
      return 0
    }
    Result := 1
    if (Record != ""){
      if RegExMatch(Record, "^([1-9]\d{0,9}),([1-9]\d{0,9}),([1-9]\d{0,9})$", &Widths)
        && Widths[1] <= 0xFFFFFFFF && Widths[2] <= 0xFFFFFFFF && Widths[3] <= 0xFFFFFFFF {
        CurrentWidth := this.GetCaretWidth()
        if (CurrentWidth == ""){
          return 0
        }
        OriginalWidth := Integer(Widths[1])
        ; Do not undo a different width selected by the user or another application.
        if (UseLastWidth && this.LastWidth != ""){
          OwnsCurrentWidth := CurrentWidth == this.LastWidth
        } else {
          OwnsCurrentWidth := CurrentWidth == Integer(Widths[2]) || CurrentWidth == Integer(Widths[3])
        }
        if (CurrentWidth != OriginalWidth && OwnsCurrentWidth){
          if (!this.SetCaretWidth(OriginalWidth)){
            return 0
          }
          Result := 2
        }
      }
      if (!this.ClearRecovery()){
        return 0
      }
    }
    this.OriginalWidth := ""
    this.LastWidth := ""
    return Result
  }

  ClearRecovery(){
    try {
      RegDelete(this.RecoveryKey, this.RecoveryValue)
      return true
    } catch {
      return false
    }
  }

  OnScriptExit(ExitReason, ExitCode){
    try {
      this.Restore(false)
    } finally {
      if (this.Lock){
        DllCall("CloseHandle", "Ptr", this.Lock)
        this.Lock := 0
      }
    }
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
    ; Preserve the original setter behavior; the recovery record protects the baseline.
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


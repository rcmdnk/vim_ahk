; Visual Char/Block/Line
#HotIf Vim.IsVimGroup() and (Vim.State.IsCurrentVimMode("Vim_Normal"))
v::Vim.State.SetMode("Vim_VisualChar")
^v::
{
  SendInput("^b")
  Vim.State.SetMode("Vim_VisualChar")
}

+v::
{
  Vim.State.SetMode("Vim_VisualLineFirst")
  Vim.Move.Zero()
  SendInput("+{Down}")
}

#HotIf Vim.IsVimGroup() and (Vim.State.StrIsInCurrentVimMode("Visual")) and !(Vim.State.StrIsInCurrentVimMode("Line"))
v::Vim.State.SetNormal()
+v::
{
  Vim.State.SetNormal()
  Vim.State.SetMode("Vim_VisualLineFirst")
  Vim.Move.Zero()
  SendInput("+{Down}")
}

#HotIf Vim.IsVimGroup() and (Vim.State.StrIsInCurrentVimMode("VisualLine"))
v::Vim.State.SetMode("Vim_VisualChar")
+v::Vim.State.SetNormal()

#HotIf Vim.IsVimGroup() and (Vim.State.StrIsInCurrentVimMode("Visual"))
; ydc
y::
{
  A_Clipboard := ""
  SendInput("^c{Right}")
  if Vim.IsConfiguredGroup("VimCursorSameAfterSelect"){
    SendInput("{Left}")
  }
  ClipWait(1)
  if(Vim.State.StrIsInCurrentVimMode("Line")){
    Vim.State.SetMode("Vim_Normal", 0, 0, 1)
  }else{
    Vim.State.SetMode("Vim_Normal", 0, 0, 0)
  }
}

d::
{
  A_Clipboard := ""
  SendInput("^x")
  ClipWait(1)
  if(Vim.State.StrIsInCurrentVimMode("Line")){
    Vim.State.SetMode("Vim_Normal", 0, 0, 1)
  }else{
    Vim.State.SetMode("Vim_Normal", 0, 0, 0)
  }
}

x::
{
  A_Clipboard := ""
  SendInput("^x")
  ClipWait(1)
  if(Vim.State.StrIsInCurrentVimMode("Line")){
    Vim.State.SetMode("Vim_Normal", 0, 0, 1)
  }else{
    Vim.State.SetMode("Vim_Normal", 0, 0, 0)
  }
}

c::
{
  A_Clipboard := ""
  SendInput("^x")
  ClipWait(1)
  if(Vim.State.StrIsInCurrentVimMode("Line")){
    Vim.State.SetMode("Insert", 0, 0, 1)
  }else{
    Vim.State.SetMode("Insert", 0, 0, 0)
  }
}

*::
{
  ClipSaved := ClipboardAll()
  A_Clipboard := ""
  SendInput("^c")
  ClipWait(1)
  SendInput("^f^v")
  A_Clipboard := ClipSaved
  Vim.State.SetMode("Vim_Normal")
}

#HotIf

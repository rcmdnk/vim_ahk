@echo off
setlocal
set "AHK=%~1"
if not defined AHK set "AHK=%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe"
if not exist "%AHK%" (
  echo AutoHotkey v2 executable not found: "%AHK%" 1>&2
  exit /b 1
)

for %%T in (setting_schema caret_width) do (
  echo Running %%T.ahk
  start "" /b /wait "%AHK%" /ErrorStdOut "%~dp0%%T.ahk"
  if errorlevel 1 exit /b 1
)
exit /b 0

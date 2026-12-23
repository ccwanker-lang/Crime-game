@echo off
rem Start the game yourself (double-click). For the user only: Claude never runs this file (CLAUDE.md, never disturb).
rem   speel.bat            = main menu
rem   speel.bat villas     = straight into a test scenario (own test save, never the real one)
setlocal
cd /d "%~dp0"
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.6.3-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot niet gevonden: %GODOT%
  pause
  exit /b 1
)
if exist override.cfg (
  echo Er loopt nu een meting van Claude. Wacht even en probeer het opnieuw.
  pause
  exit /b 1
)
if "%~1"=="" (
  start "" "%GODOT%" --path .
) else (
  start "" "%GODOT%" --path . -- --scenario=%~1
)

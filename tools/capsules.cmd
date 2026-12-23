@echo off
rem Steam store capsules (every Steamworks size) and 1920x1080 screenshots in out\store\.
rem Opens a real window for about a minute.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 1920x1080 --position 0,0 -- --capsules
exit /b %ERRORLEVEL%

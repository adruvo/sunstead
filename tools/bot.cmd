@echo off
rem Bot plays Emberhollow for several seeds: proves it can be won, measures length.
rem   tools\bot.cmd            6 seeds
rem   tools\bot.cmd 20         20 seeds
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SEEDS=%~1"
if "%SEEDS%"=="" set "SEEDS=6"
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/bot.gd -- --seeds=%SEEDS%
exit /b %ERRORLEVEL%

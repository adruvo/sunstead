@echo off
rem Bot plays every campaign island for several seeds: proves each can be won, measures
rem length.
rem   tools\bot.cmd                    6 seeds, every island
rem   tools\bot.cmd 20                 20 seeds
rem   tools\bot.cmd 20 willow_holm     one island
rem   tools\bot.cmd 100 generated      100 endless islands and 30 daily islands
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SEEDS=%~1"
if "%SEEDS%"=="" set "SEEDS=6"
set "ONLY=%~2"
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/bot.gd -- --seeds=%SEEDS% --island=%ONLY%
exit /b %ERRORLEVEL%

@echo off
rem Performance bench over N frames (default 600) on the showcase village, or on an island
rem given as the second argument with a greedy village. Prints and writes out\bench.json.
rem   tools\bench.cmd 300 longnight Ice,Snowfall   the same without the ice and the snowfall
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "COUNT=%~1"
if "%COUNT%"=="" set "COUNT=600"
"%GODOT_BIN%" --path . -- --bench=%COUNT% --island=%~2 --without=%~3
exit /b %ERRORLEVEL%

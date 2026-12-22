@echo off
rem Performance bench on the busiest island over N frames (default 600). Prints and writes out\bench.json.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "COUNT=%~1"
if "%COUNT%"=="" set "COUNT=600"
"%GODOT_BIN%" --path . -- --bench=%COUNT%
exit /b %ERRORLEVEL%

@echo off
rem Performance bench over N frames (default 600) on the showcase village, or on an island
rem given as the second argument with a greedy village. Prints and writes out\bench.json.
rem   tools\bench.cmd 300 longnight Ice,Snowfall   the same without the ice and the snowfall
rem   tools\bench.cmd 300 "" "" deck              Steam Deck preset in a 1280x800 window
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "COUNT=%~1"
if "%COUNT%"=="" set "COUNT=600"
set "SIZE="
if /i "%~4"=="deck" set "SIZE=--resolution 1280x800"
"%GODOT_BIN%" --path . %SIZE% -- --bench=%COUNT% --island=%~2 --without=%~3 --quality=%~4
exit /b %ERRORLEVEL%

@echo off
rem Look review: the showcase village shot from fixed views into out\review\<label>\.
rem   tools\review.cmd [label] [WxH]     default: current 1920x1080
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "LABEL=%~1"
if "%LABEL%"=="" set "LABEL=current"
set "SIZE=%~2"
if "%SIZE%"=="" set "SIZE=1920x1080"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --review=%LABEL%
exit /b %ERRORLEVEL%

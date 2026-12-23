@echo off
rem The trailer (docs/trailer.md): records the shots with Godot's Movie Maker into
rem out\trailer\raw.avi (1920x1080, 30 fps, game sound without music), then cuts the EN
rem and SK trailers and the store loop with tools\trailer.py and ffmpeg.
rem   tools\trailer.cmd            record and cut
rem   tools\trailer.cmd cut        cut again from the last recording
rem FFMPEG_BIN overrides the ffmpeg executable (ffmpeg on PATH by default).
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
if /i "%~1"=="cut" goto cut
if not exist out\trailer mkdir out\trailer
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
rem Movie Maker records the window at its size at start, and the project's 1600x900 window
rem override wins over --resolution there. An override.cfg for this run only opens a
rem borderless 1920x1080 window; it is removed again whatever happens (never commit it).
> override.cfg (
  echo [display]
  echo.
  echo window/size/window_width_override=1920
  echo window/size/window_height_override=1080
  echo window/size/borderless=true
)
"%GODOT_BIN%" --path . --position 0,0 --fixed-fps 30 --write-movie out/trailer/raw.avi -- --trailer
set "RECORDED=%ERRORLEVEL%"
del override.cfg
if not "%RECORDED%"=="0" exit /b 1
:cut
python tools\trailer.py || exit /b 1
exit /b 0

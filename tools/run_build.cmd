@echo off
rem Starts an exported build by hand without touching the player's real user folder.
rem The build is copied to out\run\<folder> with an override.cfg beside the executable that
rem moves the user folder to "%APPDATA%\Sunstead Build Run" (docs/testing.md, "Manual runs
rem of exported builds"). build\ itself is never changed: it is what SteamPipe uploads.
rem   tools\run_build.cmd                      full game, windowed
rem   tools\run_build.cmd demo                 the demo
rem   tools\run_build.cmd full -- --smoke      any arguments after the first go to the game
setlocal
cd /d "%~dp0.."
set "FOLDER=windows"
set "EXE=Sunstead.exe"
if /i "%~1"=="demo" (
  set "FOLDER=windows-demo"
  set "EXE=SunsteadDemo.exe"
)
if not exist "build\%FOLDER%\%EXE%" (
  echo No build in build\%FOLDER%. Run tools\export.cmd first.
  exit /b 1
)
robocopy "build\%FOLDER%" "out\run\%FOLDER%" /MIR /NJH /NJS /NFL /NDL /NP >nul
if %ERRORLEVEL% GEQ 8 (
  echo Copy to out\run\%FOLDER% failed.
  exit /b 1
)
> "out\run\%FOLDER%\override.cfg" (
  echo [application]
  echo.
  echo config/custom_user_dir_name="Sunstead Build Run"
)
shift
set "ARGS="
:collect
if "%~1"=="" goto run
set "ARGS=%ARGS% %1"
shift
goto collect
:run
"out\run\%FOLDER%\%EXE%" --windowed%ARGS%
exit /b %ERRORLEVEL%

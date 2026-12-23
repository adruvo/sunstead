@echo off
rem Builds the models in assets\models from the scripts in art\blender, then bakes them for
rem the game (tools\bake_models.cmd).
rem Usage: tools\build_models.cmd [buildings^|nature^|props^|landmarks^|summer_buildings^|summer_autumn_landmarks^|winter_buildings^|winter_landmarks ...]
setlocal
cd /d "%~dp0.."
if "%BLENDER_BIN%"=="" set "BLENDER_BIN=blender"
set "NAMES=%*"
if "%NAMES%"=="" set "NAMES=buildings nature props landmarks summer_buildings summer_autumn_landmarks winter_buildings winter_landmarks"
for %%N in (%NAMES%) do (
    "%BLENDER_BIN%" -b --factory-startup -P "art\blender\%%N.py" -- "assets\models" || exit /b 1
)
call "%~dp0bake_models.cmd"
exit /b %ERRORLEVEL%

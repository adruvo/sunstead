@echo off
rem Bakes assets\models\*.glb into assets\models\baked for the game (tools\bake_models.gd).
rem Run after the Blender scripts or a change to Materials or ModelBaker. Commit the result.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/bake_models.gd
exit /b %ERRORLEVEL%

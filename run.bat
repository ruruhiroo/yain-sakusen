@echo off
setlocal
set "GODOT=%USERPROFILE%\Godot\Godot_v4.8-stable_win64"
if not exist "%GODOT%.exe" (
    echo Please open project.godot in Godot 4.8.
    pause
    exit /b 1
)
if not exist "%~dp0.godot\uid_cache.bin" (
    "%GODOT%_console.exe" --headless --path "%~dp0." --import
    if errorlevel 1 (
        pause
        exit /b 1
    )
)
start "" "%GODOT%.exe" --path "%~dp0."
    
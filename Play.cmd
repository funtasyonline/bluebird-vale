@echo off
setlocal
set "ENGINE=%GODOT_BIN%"
if defined ENGINE if exist "%ENGINE%" goto play
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\GODOT.exe" (
    set "ENGINE=%APPDATA%\Microsoft\Windows\Start Menu\Programs\GODOT.exe"
    goto play
)
for %%G in (godot.exe godot4.exe) do (
    if not "%%~$PATH:G"=="" (
        set "ENGINE=%%~$PATH:G"
        goto play
    )
)
if exist "%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" (
    set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
    goto play
)
if exist "%USERPROFILE%\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" (
    set "ENGINE=%USERPROFILE%\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
    goto play
)
echo Open project.godot in Godot 4.8 and press F6 on Main.tscn or F5 from the editor.
echo To use this launcher, set GODOT_BIN to the full path of your Godot executable.
pause
exit /b 1
:play
pushd "%~dp0"
"%ENGINE%" --headless --path . --import
if errorlevel 1 (
    echo Godot could not import the project.
    pause
    popd
    exit /b 1
)
if /i "%~1"=="edit" (
    start "" "%ENGINE%" --path "%CD%" res://scenes/ContentEditor.tscn
) else if /i "%~1"=="gion" (
    start "" "%ENGINE%" --path "%CD%" res://scenes/Gion.tscn
) else if /i "%~1"=="party" (
    start "" "%ENGINE%" --path "%CD%" --windowed --resolution 800x600 --position 30,60 res://scenes/Gion.tscn -- --rowan
    start "" "%ENGINE%" --path "%CD%" --windowed --resolution 800x600 --position 440,100 res://scenes/Gion.tscn -- --elara
) else if /i "%~1"=="lane" (
    start "" "%ENGINE%" --path "%CD%" res://scenes/SpringLane.tscn
) else (
    start "" "%ENGINE%" --path "%CD%"
)
popd

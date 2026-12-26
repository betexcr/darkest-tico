@echo off
rem P10-07: plays this checkout with a user folder of its own, so the saves, settings and telemetry of the
rem published game are never touched (this branch writes save v26, which 0.8.3-beta refuses to load).
rem   tools\play_prototype.cmd            GODOT = path of the engine, if it is not the one below
if "%GODOT%"=="" set "GODOT=C:\Godot\Godot_v4.7.2-stable_win64.exe"
set "APPDATA=%USERPROFILE%\DarkestTicoCuentas"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"%GODOT%" --path "%~dp0.." %*

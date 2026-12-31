@echo off
rem Tropico 4 Megamod - looks for a newer release on GitHub, downloads it and installs it. If the game is running it
rem asks, then saves your city, closes the game, installs and starts it again. (scripts\setup.ps1 -CheckUpdate)
title Tropico 4 Megamod - update
if not exist "%~dp0scripts\setup.ps1" (echo  Unzip the whole Tropico 4 Megamod folder first. & pause & exit /b 1)
rem (one line, because the update writes this file anew while it runs)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" -CheckUpdate %* & echo. & pause & exit /b

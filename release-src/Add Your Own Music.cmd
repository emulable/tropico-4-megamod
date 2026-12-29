@echo off
rem Tropico 4 Megamod - opens the folder for your own music and makes the songs in it ready for the game.
rem It starts the setup script that lies next to this file (scripts\setup.ps1) with -Music.
title Tropico 4 Megamod - your own music
if not exist "%~dp0scripts\setup.ps1" (
    echo.
    echo  The rest of the mod is not next to this file. Unzip the whole Tropico 4 Megamod folder first.
    echo.
    pause
    exit /b 1
)
rem Under Wine or Proton (Linux, Steam Deck, Mac) there is no real PowerShell: what is there does nothing and says nothing.
if exist "%SystemRoot%\system32\winecfg.exe" (
    echo.
    echo  This looks like Linux, a Steam Deck or a Mac. Setup needs Windows, but the mod goes in by hand:
    echo  one folder to copy. See "Steam Deck, Linux, Mac, Android" in README.txt, next to this file.
    echo.
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" -Music
echo.
pause

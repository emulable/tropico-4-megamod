@echo off
rem Tropico 4 Megamod - starts the setup script that lies next to this file (scripts\setup.ps1).
rem The script is plain text. It installs the mod, switches parts on or off, or uninstalls it.
title Tropico 4 Megamod - setup
if not exist "%~dp0scripts\setup.ps1" (
    echo.
    echo  The rest of the mod is not next to this file.
    echo  If you started it from inside the zip: unzip the whole Tropico 4 Megamod folder first,
    echo  then double-click "Tropico 4 Megamod Setup.cmd" in the unzipped folder.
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
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup.ps1" %*
echo.
pause

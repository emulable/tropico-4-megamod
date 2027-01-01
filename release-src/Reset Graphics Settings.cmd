@echo off
rem Tropico 4 Megamod - puts the graphics settings back to those of a first start, the next time the game starts.
rem It leaves a note in the game's settings folder; the mod reads it and takes it away (mod\_t4keep.lua).
title Tropico 4 Megamod - reset graphics settings
set "SETTINGS=%APPDATA%\Tropico 4"
if not exist "%SETTINGS%\DeveloperStorage.lua" (
    echo.
    echo  Tropico 4 has no saved settings for this Windows account, so there is nothing to reset.
    echo.
    pause
    exit /b 0
)
if not exist "%SETTINGS%\megamod" mkdir "%SETTINGS%\megamod"
> "%SETTINGS%\megamod\reset-graphics.txt" echo reset
echo.
echo  Done. The next time Tropico 4 starts, the video options and the Graphics page of
echo  Mod Options will be as they were at the first start. Everything else stays as it is.
echo  This needs the mod's start-up part, which is installed unless you switched it off.
echo.
pause

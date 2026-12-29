@echo off
call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" >nul
cl /nologo /O1 /MT /GS- run.cpp /link /BASE:0x10000000 /FIXED /DYNAMICBASE:NO user32.lib >build.txt
cl /nologo /O1 /MT start.cpp /Fe:go.exe /link user32.lib >>build.txt

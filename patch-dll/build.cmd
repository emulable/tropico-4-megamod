@echo off
rem Builds faultrep.dll (32-bit). Needs the Visual Studio C++ tools.
cd /d "%~dp0"
call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat" >nul 2>nul
cl /nologo /O1 /MT /W3 /LD faultrep.cpp /Fe:faultrep.dll /link /DEF:faultrep.def /DYNAMICBASE user32.lib
del faultrep.obj faultrep.exp faultrep.lib 2>nul

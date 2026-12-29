Runs the window code of Tropico4.exe by itself, without starting the game.

run.cpp loads the program's code at its own address, puts a stand-in in place of every Windows call, and calls the
three functions that open and change the window. Each request (style, place, size) is written out, so an original and a
patched exe can be compared line by line. start.cpp reserves the address range first and then lets run.exe go on.

  build.cmd                      makes run.exe and go.exe (needs the Visual Studio C++ tools; the path is in the file)
  go.exe run.exe <Tropico4.exe>  use a COPY of the game's exe; nothing is written to it

The addresses are those of GOG 1.06.345. No game file belongs in this folder.

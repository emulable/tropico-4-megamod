# The game program fix, made in memory

`faultrep.dll`, put beside `Tropico4.exe`, makes the changes of `patch-exe.ps1` in memory. No file of the game is changed, so deleting the DLL takes them out again. It is part 12 of Setup. The game loads `faultrep.dll` from its own folder and asks it for
one function, `ReportFault`, which is passed on to Windows' own file. The name was chosen so that picture and sound mods
(ReShade and the like use `d3d9.dll`, others `dinput8.dll` or `winmm.dll`) can stay.

| Build | PE time stamp | When it patches |
| --- | --- | --- |
| GOG 1.06 | 1433259298 | as the DLL loads; 16 stretches, plain byte swaps |
| Steam | 1369838862 | the code is scrambled in the file, so at the program's first calls to Windows, once unscrambled |

Where Setup changes the GOG exe itself (part 10), it puts the DLL beside it as a spare: it logs "patched already" and does
nothing, and makes the fix if a repair puts the original exe back (both seen off screen, 2026-12-29).

All or nothing: every byte is compared first. In any other program it only passes calls on. It writes `exe-patch.log`.

| File | What |
| --- | --- |
| `faultrep.cpp` | the DLL, with the new code for the four places of the Steam build that need more room |
| `patches_gog.h` | GOG's changes by address, taken from the original exe compared with the patched one |
| `patches_steam.h` | Steam's 15 changes by address, with the bytes expected there |
| `faultrep.def`, `build.cmd` | exports and build (Visual Studio C++ tools, 32-bit). The built DLL is not kept here |

**Changing `patch-exe.ps1` means making `patches_gog.h` again** (compare the two exes), and the Steam table by hand.
`tools/build_release.py` refuses a DLL older than its source, but it cannot tell that the tables are behind the patcher.

The mod's scripts know the fix is in by `faultrep.dll` being there and the value of `hr.ShowCollisionsRange`
(`mod/ui4k.lua`, `mod/t4roads.lua`).

## Seen (2026-12-29)

GOG, off screen, original exe plus the DLL: all changes made, the scripts know it, a city of 355 buildings loaded.
Steam: the same changes ran in play under the earlier name `d3d9.dll`, but a run under `faultrep.dll` hasn't been seen yet.

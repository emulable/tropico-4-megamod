# The game program fix, made in memory

`faultrep.dll`, put beside `Tropico4.exe`, makes the changes of `patch-exe.ps1` in memory. No file of the game is changed, so deleting the DLL takes them out again. It is part 12 of Setup. The game loads `faultrep.dll` from its own folder and asks it for
one function, `ReportFault`, which is passed on to Windows' own file. The name was chosen so that picture and sound mods
(ReShade and the like use `d3d9.dll`, others `dinput8.dll` or `winmm.dll`) can stay.

| Build | PE time stamp | When it patches |
| --- | --- | --- |
| GOG 1.06 | 1433259298 | as the DLL loads; 19 stretches, plain byte swaps |
| Steam | 1369838862 | the code is scrambled in the file, so at the program's first calls to Windows, once unscrambled |

Where Setup changes the GOG exe itself (part 10), it puts the DLL beside it as a spare: it logs "patched already" and does
nothing, and makes the fix if a repair puts the original exe back (both seen off screen, 2026-12-29). The menu and
`-Status` show part 12 as "spare" then. A player can go without it (12 in the menu, or `-NoSpare`), and Setup remembers
that in `setup-state.json` (`nospare`).

All or nothing: every byte is compared first. In any other program it only passes calls on. It writes `exe-patch.log`.

Steam's code is scrambled for the first moments, so a mismatch is not an error there. If it still doesn't match two minutes
after the start (`PATIENCE`), or when the program ends before the changes were made, the log names the first place that
differs and the DLL stops looking.

To try the Steam path without Steam: build a small program linked `/FIXED /BASE:0x400000` with a large uninitialized
array over the patch addresses, set its PE time stamp to 1369838862, have it load the DLL, copy the `orig` bytes of
`patches_steam.h` into place (or not) and call `GetCommandLineA`.

| File | What |
| --- | --- |
| `faultrep.cpp` | the DLL, with the new code for the four places of the Steam build that need more room |
| `patches_gog.h` | GOG's changes by address, taken from the original exe compared with the patched one |
| `patches_steam.h` | Steam's 18 changes by address, with the bytes expected there |
| `faultrep.def`, `build.cmd` | exports and build (Visual Studio C++ tools, 32-bit). The built DLL is not kept here |

**Changing `patch-exe.ps1` means making `patches_gog.h` again** (compare the two exes), and the Steam table by hand.
`tools/build_release.py` refuses a DLL older than its source, but it cannot tell that the tables are behind the patcher.

The mod's scripts know the fix is in by `faultrep.dll` being there and the value of `hr.ShowCollisionsRange`
(`mod/ui4k.lua`, `mod/t4roads.lua`). The longer list of lights has its own sign, because a lamp beyond the end of the list
is simply not drawn: `mod/t4gfx.lua` reads "all changes made, lights 10000" from `exe-patch.log`.

## Seen (2026-12-29)

GOG, off screen, original exe plus the DLL: all changes made, the scripts know it, a city of 355 buildings loaded.
Steam: the same changes ran in play under the earlier name `d3d9.dll`.

2026-12-30, after the give-up rule went in: the GOG run above was repeated, all changes made. The Steam path was run on
the stand-in only (patched; gave up after two minutes; gave up at the program's end).

2026-12-30, Steam under `faultrep.dll`, off screen in a temporary copy of the Steam game: all changes made, large letters
and the window fix on, the Mod Options pages worked, a city of 355 buildings loaded. The launcher's *Launch game* button
was pressed through UI Automation (never send Enter there, it presses *Install update*).

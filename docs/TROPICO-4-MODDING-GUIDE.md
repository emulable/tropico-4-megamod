# A guide to Tropico 4's insides

[Readme](../README.md) · [Developer notes for this mod](DEVELOPING.md)

This is what's inside Tropico 4, where to look for it, which levers really move something and which ones are only painted on the wall. It's for anyone who wants to change the game or just wants to know how it works, and for the coding assistant they bring along.

Nearly everything here was learned on the GOG release, version 1.06.345, with all DLC, on Windows 11. Steam's build is a different program file, and what's known about it is in [Tropico4.exe, the program file](#tropico4exe-the-program-file), so don't assume the rest holds there.

## How to use this guide

- Find your subject in [Where to look for each subject](#where-to-look-for-each-subject), open that file at that line and read around it, and that's usually enough. The whole guide is long, so a coding assistant can get by with that table and the one section it needs.
- Before you build on an idea, look for it in [Things that look useful but do nothing](#things-that-look-useful-but-do-nothing) and [Approaches that failed](#approaches-that-failed), so you don't spend an evening on something that's already been tried.
- File paths are relative to `Packs\boot\persist\Game\` in the game folder, where the game keeps its Lua as readable text: `Game/...` is the game itself, `HGE/...` is Haemimont's engine library.
- Line numbers are for that text. With DLC installed the code that really runs is a compiled copy in a DLC pack, but it's the same code (see [Which copy is live](#which-copy-is-live)).

Each fact carries a mark:

| Mark | Meaning |
|---|---|
| **[measured]** | seen in the running game, as a number, a picture or a log line |
| **[measured, silent]** | the same, but only in a scripted run in an off-screen window, never in a game played by hand |
| **[source]** | read in the game's Lua, not run |
| **[guess]** | a reasonable reading that nobody has checked |

## Contents

1. [Where to look for each subject](#where-to-look-for-each-subject)
2. [How the developers wrote their code](#how-the-developers-wrote-their-code)
3. [Settings and functions that change the game](#settings-and-functions-that-change-the-game)
4. [Things that look useful but do nothing](#things-that-look-useful-but-do-nothing)
5. [Changes that work but make little difference](#changes-that-work-but-make-little-difference)
6. [Files and packs](#files-and-packs)
7. [Getting a loose Lua file loaded](#getting-a-loose-lua-file-loaded)
8. [The Lua dialect and its traps](#the-lua-dialect-and-its-traps)
9. [Messages, classes, commands, threads](#messages-classes-commands-threads)
10. [Talking to the game from scripts](#talking-to-the-game-from-scripts)
11. [The user interface](#the-user-interface)
12. [Options and saved settings](#options-and-saved-settings)
13. [Languages](#languages)
14. [Writing in the game's voice](#writing-in-the-games-voice)
15. [Saved games](#saved-games)
16. [Citizens](#citizens)
17. [Police and criminals](#police-and-criminals)
18. [Buildings, jobs and power](#buildings-jobs-and-power)
19. [The modifier system](#the-modifier-system)
20. [Roads and traffic](#roads-and-traffic)
21. [Camera](#camera)
22. [Light, sky, haze and picture effects](#light-sky-haze-and-picture-effects)
23. [The mouse cursor](#the-mouse-cursor)
24. [Almanac and history](#almanac-and-history)
25. [Cheats, score and achievements](#cheats-score-and-achievements)
26. [Start-up](#start-up)
27. [Tropico4.exe, the program file](#tropico4exe-the-program-file)
28. [Testing without playing](#testing-without-playing)
29. [Approaches that failed](#approaches-that-failed)
30. [Bugs in the stock game](#bugs-in-the-stock-game)
31. [Other people's mods](#other-peoples-mods)
32. [Maps and the random island](#maps-and-the-random-island)
33. [Painting buildings](#painting-buildings)
34. [Every option in Mod Options and the pause menu](#every-option-in-mod-options-and-the-pause-menu)
35. [Adding an option to Mod Options](#adding-an-option-to-mod-options)

---

## Where to look for each subject

| Subject | File and line | Name to search for |
|---|---|---|
| Order in which everything loads | `HGE/core/autorun.lua:1` | the whole file, 200 lines well spent |
| Base settings of the engine | `Game/config/config.lua:1` | `config.*`, `hr.*`, `DTM.*` |
| Most of the game's numbers | `Game/core/GameConst.lua:1` | `const.*` |
| Classes: how they are built | `HGE/core/classes.lua:509` | `OnMsg.Autorun` |
| A variable that is saved with the game | `HGE/core/lib.lua:1298` | `GlobalVar` |
| Threads, sleeping, messages | `HGE/core/threads.lua:108` | `CreateGameTimeThread` |
| Orders given to a person or car | `HGE/Classes/CommandObject.lua:90` | `CommandObject`, `SetCommand` |
| Calendar, months, years | `Game/calendar.lua:59` | `CalendarThread` |
| Length of a day, month, year | `Game/core/GameConst.lua:342` | `DayLength` |
| Game speeds | `Game/core/GameConst.lua:30` | `const.GameSpeeds` |
| Speed buttons | `Game/UI/uiGameMiniMapDlg.lua:472` | `SetActiveSpeedIdx` |
| A citizen: fields and life events | `Game/Classes/Needs.lua:391` | `DefineClass.Citizen` |
| The eleven satisfactions | `Game/Classes/Needs.lua:11` | `CitizenHappinesses` |
| How a satisfaction changes | `Game/Classes/Needs.lua:2946` | `Citizen:UpdateHappiness` |
| Overall happiness | `Game/Classes/Needs.lua:3019` | `Citizen:GetOverallHappiness` |
| Respect for El Presidente | `Game/Classes/Needs.lua:3164` | `Citizen:CalcRespectValue` |
| Finding a service for a need | `Game/Classes/Needs.lua:2220` | `FindService` |
| Who may rent which home | `Game/Classes/Needs.lua:2420` | `Citizen:IsAllowedInHouse` |
| Moving house | `Game/Classes/Needs.lua:2508` | `SetHouseholdHome` |
| Taking and losing a job | `Game/Classes/Needs.lua:935` | `Citizen:SetWorkplace`, `GetFired` |
| Death and its causes | `Game/Classes/Needs.lua:809` | `Citizen:GoDie`, `GetDieReason` |
| Changing class (job, crime, rebellion) | `Game/Classes/Needs.lua:1033` | `Citizen:CloneInNewClass` |
| Thoughts: what gets logged | `Game/Classes/Units/Unit.lua:721` | `Unit:LogThought` |
| Thoughts: the words | `Game/thoughts.lua:1` | `EventToText` |
| Names of people | `Game/names.lua:1` | `Names`, `NameUnit` |
| Children growing up | `Game/Classes/Units/Child.lua:141` | `Child:GrowUpTry` |
| Immigration and emigration | `Game/community.lua:170` | `MigrationBase` |
| Protest, rebellion, coup, uprising | `Game/Conflict.lua:369` | `StartShootout`, `StartUprising` |
| Factions and their demands | `Game/FactionDemands.lua:646` | `GetDemand` |
| Elections | `Game/elections.lua:108` | `ElectionsForbidden` |
| Edicts | `Game/Edict.lua:97` | `DefineClass.Edict` |
| Criminals and robberies | `Game/Classes/Units/Criminal.lua:52` | `Criminal:RunFromPolice` |
| Police | `Game/Classes/Units/Policeman.lua:42` | `Policeman:DoArrest` |
| Prison cells | `Game/Classes/Buildings/PrisonImpl.lua:36` | `GetPrisonCell` |
| A building's numbers | `Game/Classes/Buildings/Church.lua:1` | one file per building |
| A building's behaviour | `Game/Classes/Buildings/Building.lua:832` | `<Name>Impl.lua`, `Building:GetUpkeep` |
| Price of a building | `Game/build_process.lua:371` | `GetMoneyCost` |
| Jobs and vacancies | `Game/Classes/Buildings/Workplace.lua:160` | `Workplace:UpdateJobs` |
| Homes, vacancies, homeless count | `Game/Classes/Buildings/Home.lua:290` | `GetFreeHousingRooms` |
| Electricity | `Game/Classes/Buildings/Power.lua:86` | `PowerControlClass:GetProduced` |
| Pollution, beauty, safety on the map | `Game/AreaEffects.lua:303` | `GetAreaEffect` |
| Bonuses from edicts, traits, modes | `Game/Modifier.lua:106` | `SetModifier` |
| Treasury, payments, history | `Game/Classes/Player.lua:193` | `Player:AddHistory`, `Payment` |
| Road tool | `Game/construction_roads.lua:1435` | `road_construction.GetPlaceError` |
| Drive or walk, which garage, route | `Game/Classes/Transport.lua:1030` | `RoadTransport` |
| Cars on the road | `Game/Classes/Units/Cars.lua:241` | `AdjustSpeedToRoadAhead`, `Goto` |
| Metro | `Game/Classes/Units/Unit.lua:508` | `Unit:ShouldUseMetro` |
| Camera limits | `Game/config/config.lua:203` | `hr.RTSCamera` |
| Camera moves from script | `HGE/Camera.lua:137` | `ViewPos` |
| The looks of the sky and light | `Game/data/Lightmodel.lua:1` | `DataInstances.Lightmodel` |
| Day cycle, rain, lightning | `Game/Classes/DayNightCycle.lua:64` | `DayNightCycleClass` |
| Handing light to the engine | `HGE/Classes/Lightmodel.lua:257` | `DoSetLightmodel` |
| Bloom, blur, ambient shade, gray | `Game/Postprocessing.lua:20` | `PP_Rebuild`, `SetPostProcPredicate` |
| Video options: levels and numbers | `HGE/core/GameOptionsData.lua:70` | `EngineOptionsData` |
| Video options: applying them | `HGE/core/EngineOptions.lua:170` | `ApplyRenderConfig` |
| Options screen layout | `Game/UI/uiOptionsTropico4.designer.lua:19` | `idTabFrame1` |
| Settings files | `HGE/core/GlobalStorageTables.lua:114` | `SaveDeveloperStorage` |
| Dialogs: open, close, find | `HGE/UI/Controls/uiDialog.lua:101` | `OpenDialog`, `GetDialog` |
| Fonts | `Game/FontStyles.lua:48` | `FontStyles` |
| Translation | `HGE/core/translate.lua:53` | `TranslateText` |
| Almanac pages | `Game/UI/uiAlmanac.lua:222` | `Almanac:SetPage` |
| Monthly statistics | `Game/UI/uiAlmanacPages.lua:23` | `OnMsg.NewMonth` |
| Cheats | `Game/CheatCodes.lua:7` | `CheatCodes` |
| Mission score | `Game/UI/uiAlmanacPages.lua:1355`, `Game/Mission.lua:63` | `EstimateScore`, `GetCurrentMissionStats` |
| Achievements | `Game/PlayerProfile.lua:416` | `TropicoAchievementsEnabled` |
| Mouse cursor pictures | `Game/core/init.lua:44` | `cursor.tga` |
| Music: the list of songs, what plays next | `Game/Sound/Playlists/Playlists.lua`, `HGE/Music.lua` | `Playlists`, `Music` |
| Logo and title movies | `Game/UI/uiMainMenu.lua:978` | `PlayIntro`, `PlayLogo` |
| Safe mode | `HGE/core/EngineOptions.lua:113` | `EngineOptions.Startup` |
| DLC loading | `HGE/xbox/xboxDlc.lua:122` | `g_AvailableDlc` |
| Disasters | `Game/Classes/Disasters.lua:62` | `DisastersClass` |

---

## How the developers wrote their code

Once you know their habits you'll do a lot less searching. The team wrote clear, tidy code and left their comments in, which is why a guide like this can exist at all. The counts come from the 1,419 Lua files in `Game` and `HGE`, and it's all **[source]** unless marked.

**A name is often built from pieces.** The almanac calls `"ShowAlmanac"..id` (`Game/UI/uiAlmanac.lua:247`), relations look up `_G[country.."Resources"]` (`Game/Classes/ForeignRelations.lua:320`) and character traits look up `_G["Character"..category]` (`Game/CharacterTraits.lua:1059`). So a search for the full name may find only the definition, and the function looks dead when it isn't, which is why you should search for the first half of the name too. It also works in your favor, because if you define a global called `ShowAlmanacMyPage`, the almanac can open it.

**An order is the name of a method, written as text.** `SetCommand("GoHome")` runs the object's method `GoHome`, and there are 296 calls like that with 109 different names (`HGE/Classes/CommandObject.lua:63`). So here too a method can look as if nobody calls it. On the bright side, you can give any method as an order, even one the game never uses.

**Parts of the game talk through messages.** `Msg("NewMonth")` runs every `OnMsg.NewMonth`, and it also calls a method named `MsgNewMonth` on every object whose class descends from `MsgObj` (`HGE/Classes/MsgObj.lua:21`). There are 302 calls, 404 handlers and 59 object methods, and that second kind is easy to miss.

**Each building has a data file and a behaviour file.** `Church.lua` holds the numbers and is marked `__autogenerated`, while `ChurchImpl.lua` holds what it does. 130 of the 317 files in the buildings folder are `Impl` files, and a few behaviours live somewhere else, like `BungalowImpl` in `Game/Classes/Buildings/Building.lua:2355` and `WindTurbineImpl` in `Game/Classes/Buildings/Power.lua`.

**Data made in an editor is Lua too.** Lighting, tasks, popups and sounds are in `Game/data/` and are read through `DataInstances.<Kind>.<Name>` (229 uses in 77 files). Dialog layouts are the 124 files that end in `designer.lua`, plus `Game/UIDesignerData/`.

**It's all whole numbers, with agreed units.** There are no fractions, so everything has a scale:

| Quantity | Unit | Example |
|---|---|---|
| Distance | 100 = 1 metre (`guim`, `HGE/core/const.lua:3`) | `7 * guim` is 7 m |
| Angle | 60 = 1 degree | `360 * 60` is a full turn |
| Time | 1000 = 1 second | `Sleep(1000)` |
| Speed of time | 1000 = 1x | `SetTimeFactor(4000)` is 4x |
| Share | percent, usually as a change: -50 is half | `SetModifier(-50, ...)` |
| Camera zoom | 1000 = 1x | limit 7500 |
| Real number | written as text | `hr.FogStartModifier = "2.0"` |

**Dividing too early.** With whole numbers, `a / b * c` throws the remainder away before it can matter. The developers know this and use `MulDivRound(a, b, c)` in 95 files, but it still slips through now and then, and that's why the almanac's graph points sit up to 7 pixels off (`HGE/UI/Controls/uiGraph.lua:201`). **[measured]**

**Every visible text looks like `[[number][text][note]]`,** and there are 13,443 of them in 466 files. So search for the English words you see on the screen, because that's the fastest way from a screen to its code. The number is the key for translations.

**There are two platforms in one file.** `const.XBOX` appears 285 times in 105 files and `AreScreensXboxStyle` 148 times in 69, so check which branch you're reading. It cuts both ways, though, because some finished things are only wired up for the gamepad, such as the whole Cheats window.

**Spelling wanders.** There's `caribean_pay` next to `CaribbeanSalary`, and also `Disapear`, `GetLoadCoeficent`, `Treshold`, `appl_lenght`, `estemated_score`, `NuclerPowerPlantImpl`, `PerpetuumMobile` and `LogRelativeThough`, so search by a fragment and ignore case (`coef`, `tresh`, `disap`). One such pair really does switch off an option, `Postprocessing` against `PostProcessing` ([bugs](#bugs-in-the-stock-game)). And when you call a function like that, keep the misspelling.

**Copy and paste, with one word left unchanged.** The free-housing graph is fed the homeless count (`Game/UI/uiAlmanacPages.lua:44`), and the arrest thought goes to the policeman's own children when it should go to the prisoner's (`Game/Classes/Units/Policeman.lua:55`). This mod puts both right. So if two neighbouring lines look alike and one looks wrong, it may well be wrong.

**Finished work left behind.** `Policeman:Shootout` is complete and nothing calls it (`Game/Classes/Units/Policeman.lua:21`), and `Home:TestTenants`, `Dolphin:CutSceneMove`, `Dockworker:DummyWorkCycle` and `Tanker:TestSplines` look the same. Of 6,988 methods, 427 have a name that appears only once in all the source, but many of those are message handlers, so check before you call one dead.

**And empty shells.** `TryTangentLengthAdjust` is the opposite case and it'll waste your time, since it has a promising name and no body (`Game/construction_roads.lua:1277`).

**Old code stays as comments,** about 550 commented-out code lines in 181 files and 93 long comment blocks. So your search hits may be sitting inside a block that ends 40 lines further down, like the body of `MinistryImpl:UpdateJobs` after its first `return` (`Game/Classes/Buildings/MinistryImpl.lua:149`).

**Some checks only speak to developers.** There are 785 `assert` calls and `IsDeveloper()` guards around many tests, and in the released game the check for a wrong command name is an empty function (`SetCommandErrorChecks`, `HGE/Classes/CommandObject.lua:24`). So no complaint doesn't mean it worked.

**Other checks write to the log every time, and cost you the frame rate.** `SetPos` to a point outside the map does not raise a Lua error, so `pcall` sees nothing, but the engine writes `HGE::l_SetPos: ... IsInBounds(*pt) ...` with a whole stack trace on every call. Ships and balloons come in from beyond the edge, so anything that follows them per frame does it: our ship lamps wrote 45,000 reports in ten minutes, and each cost about 1.5 ms of a frame. Ask `terrain.IsPointInBounds(point)` first, and watch the size of the newest file in `%APPDATA%\Tropico 4\logs\` while you test: a log in megabytes means something is complaining. **[measured]**

**A default can be set twice, and the last one wins.** `const.MaxScale` and `const.SmallObjFadeMax` are set in the engine's `const.lua` and again in the game's `GameConst.lua`. 21 global functions exist both in `HGE/` and in `Game/` (`ViewObject`, `TogglePause`, `ShowMessage` and others), and the one in `Game/` loads later, so it's the real one.

**The interface is code, and you can reach it.** Nearly every window, rule and number goes through a global table or function, so the usual way to mod this game is to wrap one function, which means keeping the old one, calling it and changing its answer.

---

## Settings and functions that change the game

These handles do something worth having, and "Useful for" is the short verdict.

### Money and rules

- **`SetModifier(change, "Upkeep", class, "yourname")`** (`Game/Modifier.lua:106`). -50 took a Palace from 16 to 8 at once, and far below zero makes it free. There's no "all buildings" target, so you set it class by class. **[measured, silent]** Useful for: every price and bonus in the game.
- **`SetModifier(change, "MoneyCost", "", "yourname")`**: a wind turbine at 6,000 went to 3,000 at -50. The game keeps a floor of 10% (600) unless `IgnoreZeroCostBuilding[class]` is set, and with that it goes to 0. **[measured, silent]**
- **`SetModifier(20, "Happiness", "", "yourname")`**: the island's average went from 48 to 68. **[measured, silent]** With `"Cheats"` in place of `""` it is added last and held between 0 and 100 (`Citizen:GetHappiness`, `Game/Classes/Needs.lua:3013`), for each of the satisfactions and the whole: +10 took a city from 81 to 90, +20 to 95. **[measured, silent]**
- **`SetModifier(change, "Pollution", "", "yourname")`** is a percentage on everything that pollutes. What the map will come to can be read at once: `PredictPollution()`, then `Grids.PredictedPollution.grid:minmax()`. The worst spot of a big city: 100 at -0, 100 at -25, 24 at -50, 20 at -75. The map itself follows over some months. **[measured, silent]**
- **Numbers for the whole island, all with `SetModifier(change, name, "", "yourname")`**: `EdictCost` (percent), `ExportCost` (percent, and import prices move too because they start from the export price), `ForeignAid` (percent, though none is paid to a treasury of $50,000 or more), `BuildingPoints` (percent of construction time, read when a building is placed), `Migration` (an **amount** added to `MigrationBase`, 8: twice a year the game draws from that many, so keep the sum at 1 or more), `AdditionalElectSupport` (points in the sum each voter makes), `RebelAttackInterval` (percent of the time between attacks: higher is rarer). Tourist spending is `SetModifier(change, "TouristSpendingLimit", "All", "yourname")`. All of them work in both directions. **[source]**
- **Wrapping `CEDisaster.Exec`** (class made in `ClassesGenerate`): every disaster the game's random events or a mission start goes through it, and its second argument is the mission. Holding back only those without one leaves the missions playable. **[measured, silent]**
- **`g_Classes.<Building>.<number>`**: buildings keep no copy of their own, so tripling `g_Classes.Palace.upkeep` tripled the standing Palace's upkeep. It isn't saved, so set it again at every load. **[measured, silent]**
- **`GameSettings.GodMode = true`** in a running game stops elections at once (`Game/elections.lua:112`). **[measured, silent]** In the source it also stops rebels and coups, and tops up the treasury (`Game/Classes/Player.lua:367`). Almost all achievements are off while it is on. **[source]**
- **Replacing `AreAnyCheatsUsed`** (`Game/CheatCodes.lua:451`): the one question that sets a mission score to 0 after a cheat. **[measured, silent]** Leave it alone in online challenges, please.
- **`Cheats.Construction`** and **`Cheats.Edicts`**: plain switches for instant building and edicts without conditions (`Game/CheatCodes.lua:26`). **[source]**

### Building

- **Your own `GetObstructObjects` in `construction`**: raise `const.PlaceMaxHeightDiversionPer[class]`, call the class's function, put the number back. That loosens the "too uneven" rule for the player only and leaves random maps, shacks and the extra building time as they were. **[measured, silent]**
- **`construction.snap_grid`** (300 = 3 m) and **`construction.GetRotationStep`**: a finer grid and smaller turns for the player's tool. **[measured, silent]** The tool counts in whole degrees and only knows multiples of its step (`construction.StepRotate`, `Game/construction.lua:699`), so half of 45 needs its own `StepRotate`: count places on the circle (0, 22, 45, 67, 90) and let `GetRotationStep` answer 1, or a building picked up again falls back to a multiple of 45. **[source, run outside the game]**
- **Opening the land a map keeps closed.** Every map has a mask of its own, the file `impassable.grid`, and a save carries the one in use. `terrain.SaveForcedImpassableMap(file)` writes it out: 24 bytes of head (`rgrt`, width, height, blocks across, blocks down, block size, all 32-bit), then one 32-bit number for each block. Write the same head with zeros behind it, load that with `terrain.LoadForcedImpassableMap(file)`, then call `terrain.CreateImpassableGuardingArea()` and `terrain.RebuildPassability()` (half a second). Loading the map's own file closes the land again. Rock too steep to walk and water stay closed, because the engine works those out from the ground. **[measured, silent]** Of 600 random spots on DoroDoro a house could stand on 201, or on 257 with the land open, and with the height difference doubled as well it was 414, and 503 with four times. Without opening the land, no limit on slopes gave only 217, so it's the mask that does the refusing. **Watch out when you close it again, because doors shut.** `Building:IsEntranceAvailable` asks whether the last waypoint of the entrance is passable, and three of three houses built on opened land (slope rule unchanged) had no open door after the map's own mask was loaded again **[measured]**. Look for buildings on the mask first (`terrain.IsForcedImpassable`).
- **The look of the next house**: `construction.last_classes[list]` holds which class of a list (`Tenement_01` to `_05` and so on) the tool builds, and the game changes it only when the player presses [ or ]. Set it after each `construction.Place` and every house looks different. Three of the five tenements are the same gray. **[measured, silent]**

### Time

- **`const.GameSpeeds[4]`**: the fastest speed button reads its factor from here, and 8000 and 16000 ran at 8.0x and 16.0x, while `SetTimeFactor(32000)` ran at 32x. A new city held about 120 frames a second at all three. **[measured, silent]** Big cities at 16x or 32x were not timed.

### People

- **`person:SetCommand("<method>")`**: any method as an order. `officer:SetCommand("DoArrest", robber)` ended in prison both times it was tried, and `officer:SetCommand("Shootout", robber)`, which the game itself never uses, killed the robber both times. **[measured, silent]**
- **Replacing `Criminal:RunFromPolice`** (`Game/Classes/Units/Criminal.lua:52`): one short function decides between escape, shootout and arrest. A wrapper that gave the nearest officer `DoArrest` or `Shootout` worked in a big saved city, where two robbers were arrested and two shot. **[measured, silent]** Don't `Sleep` inside a wrapper like that, or your function could end up in a save. **[guess]**
- **Wrapping `Unit:GetThought`** (`Game/Classes/Units/Unit.lua:746`): words are made only when the panel is drawn, so you can say anything without touching a save. 12,153 lines for a busy saved city, no errors. **[measured, silent]**
- **Adding to `Names`** (`Game/names.lua:1`): new arrivals use the longer lists at once, while people already on the island keep their names. **[measured, silent]**
- **`ClassBuildingsLists`, `UIPlayer:GetCitizens()`, `GetObjects{...}`**: reading every citizen (home, job, pay, eleven satisfactions) took under 4 ms for about a thousand people, so a monthly count costs nothing. **[measured, silent]**

### Roads and traffic

- **`const.RoadMaxTiltAngle`** (1200 = 20 degrees across the road) and **`const.RoadMaxSlopeAngle`** (1800 = 30 degrees along it): engine variables, so you will not find them in the Lua, but a script can set them live. Test pieces accepted out of 4,760 on one hilly map: **[measured]**

  | Climb / tilt, degrees | Accepted |
  |---|---|
  | 30 / 20 (the game's) | 2,071 |
  | 30 / 25 | 2,292 |
  | 35 / 30 | 2,659 |
  | 45 / 45 | 3,126 |
  | 60 / 60 | 3,256 |
  | 89 / 89 | 3,261 |

  Tilt is the friendly one, but climb gets silly fast, because 32.5 degrees already lets a road run straight up a rock face. The counts were made with the painted no-build areas switched off. On a new sandbox map, 1,196 test pieces: 564 at 30/25, 658 at 35/30, 764 at 45/45, 796 at 89/89. **[measured, silent]** Nobody has watched cars on roads steeper than about 32 degrees.
  The stock Lua never sets either limit, but this mod's `t4roads.lua` does, and it sets the tilt again each time the road tool is picked up, so if yours runs next to it, set your limit at that moment too, because once isn't enough.
- **The painted no-build areas.** "The terrain is unsuitable for construction" is mostly a mask painted by the map's designer, not slope: on DoroDoro 53% of the land is masked and about 94% of those refusals were the mask. The check is inside the exe; with a small patch that lets a script skip it, the tool took 2,071 of 4,311 test pieces in place of 1,432. **[measured]** See [Tropico4.exe, the program file](#tropico4exe-the-program-file).
- **Traffic rules by wrapping** `AdjustSpeedToRoadAhead`, `ShouldUseCar` and `GetPath`. Five small rules together (keep junctions clear, a quick start, empty cars vanish off screen, people walk past long queues, routes around jams) raised finished trips in ten game minutes from 2,055 to 2,670 in one jammed saved city and from 3,188 to 4,005 in another. In a city that already flowed: +1%. **[measured, silent]**
- **Time in a car, exactly**: `Unit:OnEnterCar(car)` and `Unit:OnExitCar(car)` are called whenever somebody gets in or out, and neither waits. In one jammed saved city grown people spent about a fifth of all their time in cars, in a calmer one with a metro 6%. Tourists, cows and the avatar go through the same routines, so ask who it is first. **[measured, silent]**
- **What a metro station costs**: `MetroStationImpl:GetMoneyCost()` adds 4,000 for every station that stands already. **[source]**
- **Buildings that wait for their year** are locked by three tables that a save carries, namely `UnlockedBuildings`, `LockedBuildings` (replaced by a modern one) and `DisabledBuildings`, and `IsDisabledBuilding(class)` reads them. A modern building without a classic counterpart has `position == "auto"` and shows in the menu when `UnlockedBuildings[class]` is set. The metro station comes in 1981 (`SequenceList/Timeline.lua`). `HiddenBuildings` is about DLC and is not in the save. **[source]**
- **How Modern Times retires a building.** `SA_UnlockBuildings:Exec` sets `UnlockedBuildings[new] = old` and `LockedBuildings[old] = new`, for every variant of the old one too. A category has twelve slots in the build menu; the old building sits at `position` p and the new one at p + 12, and `GetCategoryUnlockedBuildings` gives the new one the slot once it is unlocked, so both cannot show at once without a switch. `IsDisabledBuilding` asks about the lock, and `Building:PlaceRuins` asks too, so an outdated building that burns leaves no rebuild plan. To keep old ones, set the lock aside only for the length of those calls; blueprints are kept per slot, so the old and the new building have separate ones. **[source]**
- **`creation_time` is 0 for what the map came with**, and 0 is true in Lua. Ask `(b.creation_time or 0) > 0` for "built during play"; it is `false` for a building still in the hand. **[source]**
- **Metro stations.** Six stations placed in a jammed city: 2,200 trips became 2,575. There's nothing to mod here, you just build them. **[measured, silent]**

### Camera and picture

- **`hr.RTSCamera.MaxZoom`** (7500), then **`LoadCameraSettings()`**, and you need both. 9,375, 11,250 and 15,000 all took effect, and 20,000 shows most of an island. In a busy saved city, in a 1600x900 window: 101 frames a second at 7,500, 97 at 15,000. **[measured, silent]**
- **`fog_density` inside `DoSetLightmodel`** (`HGE/Classes/Lightmodel.lua:257`): wrap the function and scale that one number to thin or remove haze. It holds, because the game sends its light through here all the time. **[measured, silent]**
- **`hr.FogStartModifier = "6.0"`** (the game has "2.0") clears the haze that whites out a very high camera. **[measured, silent]**
- **`DayNightCycle:StartForcedLightmodel(id, look, priority, time)`** and `EndForcedLightmodel(id, time)`: hold one sky for as long as you like. "Sunset", "Rainy" and "Night" all work. `DayNightCycle.current` names the look now showing. Priority 1 lets disasters (2) still show their own. **[measured, silent]**
- **The level tables in `HGE/core/GameOptionsData.lua`**: a new level for a video option is one entry in the list and one in its `...Overrides` table. **[measured]** Room above the game's Ultra, at 4K on a new island with a fast card: object and tree distance up to 3000%, grass x8, shadow map 4096 or 8192, all at 118 to 120 frames a second.
- **Baked ground distance x3** (`BakedBlendStart` / `BakedBlendEnd`, 400/440 to 1200/1320): sharp ground right across the widest view, for about 105 MB. **[measured]** Do not go to x8 (see [red herrings](#things-that-look-useful-but-do-nothing)).
- **Softer lightning**: `ThunderLightning` (`Game/Classes/DayNightCycle.lua:521`) turns the whole picture to a white look. Blending 30% of it with `LerpLmBuf` cut the nearly white part of the picture from 52% to 2%. **[measured, silent]** For a flash that fades, raise the brightness alone, a little with each picture (`WaitNextFrame()` in a real-time thread): the blends of the lighting manager run on the game's clock and stand still in a pause.
- **Any size for the 3D picture**: `hr.SceneWidth` and `hr.SceneHeight` below zero are percent of the window (rounded up to a multiple of 8), 0 is the full size. The options screen's Scene Resolution uses -64, -80 and 0 (`HGE/core/GameOptionsData.lua`), but -33 or -50 are just as good (this mod adds both to the list), and the interface is drawn at full size over it. **[read in the program; -200 measured]**

- **Camera shake**: `DisastersClass:ShakeCamera(time, force)` (`Game/Classes/Disasters.lua:101`) for earthquakes and the like, the global `CameraShake` for the shuttle. The disaster's own thread waits inside the first one and fades its sound afterwards, so a stand-in has to wait the same time. End such a wrapper with the waiting call itself (`return Sleep(time)`, `return game(...)`): a tail call leaves nothing of your file in the thread, which a save would otherwise have to carry. **[measured, silent]**

### Music

- **The rotation is one table**, `Playlists.AllTracks` (`Game/Sound/Playlists/Playlists.lua`), the same table as `Playlists.Default`. Put a shorter or longer list in both places and the game's `Music` object (`HGE/Music.lua`) goes on picking from it. An entry needs `path` and `frequency`; `SilenceDuration` and `SilenceChance` are the pause after a song. **[measured, silent]** (The add-ons bring the same list again as a new table, so set yours after all files have loaded.)
- **Music of the player's own plays from `AppData/...`**, as `.ogg` or `.wav` (16 bits, 24 bits and floating point). Names with spaces, brackets, `&`, `%` and accents work. **[measured, silent]**
- **`GetSoundLength(path)`** gives thousandths of a second, or -1 for what the engine cannot read. Ask it before you add a file: one it cannot read "plays" and ends at once. It goes by the name without its ending: with a `song.wav` beside it, `song.mp3` gets a length too and still does not play. So list `*.ogg` and `*.wav` and nothing else. **[measured, silent]**
- **`PlaySampleAsync(path, "Music")`** returns a channel, or -1. Music has only two channels, so stop one before you start a third. **[measured, silent]**
- **`io.listfiles(folder, "*.ogg", "")`** lists files with their whole path. **[measured, silent]**

### Interface and start-up

- **How long messages stay**: `OnScreenNotesDlg` keeps `max_time` 20,000 and `min_time` 10,000 (used when others are waiting) as fields and looks at them once a second (`Game/UI/uiOnScreenNotesDlg.lua:123`). **[measured, silent]** Subtitles are another matter: their pages are paced to the voice, so slowing them loses the last page. **[source]**
- **Line colors of the almanac's graphs**: the global `GetColor(i)` (`Game/UI/ControlSets/uiGraph.lua:181`), eleven fixed colors. The first two, a green and a crimson, are nearly one color under red-green color blindness. The game's Colorblind Mode never reaches them, since all it does is gray the map overlays (`Game/AreaEffects.lua:1368`). This mod's Chart fixes give the graphs other colors in that mode. **[source]**
- **Colors of the building cursor**: a road being placed is `RGB(0, 100, 0)` where it may go and `RGB(100, 0, 0)` where it may not (`road_construction.UpdatePlaceError`, `Game/construction_roads.lua:1407`), which means a red-green color-blind player has only the written reason to go by. A building keeps its own colors where it may go and turns `forbid_objects_color`, RGB(180, 20, 0), where it may not (`Game/construction.lua:15`). Colorblind Mode changes neither in the stock game, and this mod's Chart fixes make them orange and blue while it's on. **[source]**
- **Wrapping the table `UIL`**: every rectangle, picture and letter goes through it, so the whole interface can be scaled at one place. Works from 2560x1440 to 8192x4320. **[measured]**
- **`hr.uiTextureWidth` / `hr.uiTextureHeight`** (2048 x 1024), set before `InitRenderEngine()` runs: 4096 x 2048 stops long texts from vanishing at 4K. **[measured]**
- **Cursor pictures of any size**, with a `<name>.hotspot.tga` beside them for the click point. **[measured]**
- **Keeping the shader cache** across starts: 161 shaders built in a test session became 5, and slow frames in the first camera tour went from 21 to 2. **[measured]**
- **`GlobalVar("g_MyThing", {})`**: your table is saved with the game and comes back identical. **[measured, silent]**

---

## Things that look useful but do nothing

These all look like they're the answer, but they aren't.

### Traffic

- **Taking turns at junctions.** It sounds right, but letting a waiting car go after 3 s made traffic worse (1,970 trips against the stock game's 2,055), and after 8 to 12 s nothing changed. **[measured, silent]**
- **Giving way to faster cars.** Trips didn't change, and more people got put out of their cars. **[measured, silent]**
- **Letting cars leave buildings faster.** In a jammed city the wait inside drops from 25 s to 3 s, and people put out on the road go from 190 to 544. The one-at-a-time door is what keeps the streets from filling. **[measured, silent]**
- **Making the metro more attractive.** 4 of 5 people already take it whenever it saves 50 m of walking. Forcing 5 of 5: 2,572 trips against 2,575. **[measured, silent]**
- **`Wakeup(thread)` on a waiting car.** It does not cut a `Sleep` short. **[measured, silent]**
- **`UseCarThreshold` as road length.** It compares straight lines and never looks at how long the road is. **[source]** (`Game/Classes/Transport.lua:1030`)

### Terrain

- **Sound files other than `.ogg` and `.wav`.** `.mp3`, `.flac`, `.m4a`, `.wma` and `.aiff` all come out with length -1 and end at once, so convert them outside the game. **[measured, silent]**
- **`const.MaxPassableHeightDiff` to let people walk over mountains.** Raised, passability rebuilt, nothing changed. **[measured, silent]** On that map 5,714 of 10,694 land points are painted no-go, and the road patch does not touch walking.
- **The editor's switch for the painted mask.** The terrain functions a script can call don't pay it any attention. **[measured]** Swapping the whole mask does work, though (see [Building](#building)).
- **`rs_enum_distance`, `rs_urban_distance`, `rs_subgraph_threshold`.** They only choose between the country and town look of a road (`Game/construction_roads.lua:1539`). **[source]**

### Camera and picture

- **`camera.GetLookAt`** doesn't exist, so use `cameraRTS.GetPosLookAt()`. **[measured]**
- **`cameraRTS.SetProperties({ MaxZoom = N })`** with a partial table leaves the limits as they were. You have to change `hr.RTSCamera` and call `LoadCameraSettings()`. **[measured]**
- **`SetSceneParam(1, "FogStart", ...)`** works for a few seconds, until the lighting manager writes its own numbers again. **[measured]**
- **The Postprocessing option.** Its levels list ambient shade, bloom and anti-aliasing, but the code that applies them asks for a differently spelled name, so as far as the source shows no level is ever applied (`HGE/core/EngineOptions.lua:203`). **[source]** With the option on High, ambient shade (SSAO) still read 0. **[measured, silent]**
- **`hr.EnablePostProcSSAO = 1` at midday or in rain.** Nothing to see: those looks carry no strength for it (`pp_ssao_strength`). In low sun it works. See [the entry on ambient shade](#light-sky-haze-and-picture-effects). **[source]**
- **Better building models far away.** Each building has one model, and there's no finer one hiding anywhere. **[measured]**
- **A bigger texture pool** (`DTM.VideoMemory`, 500 at Ultra). 750 loads fine but doesn't cure the hitches, and 1000 or more crashes while the map loads. **[measured]**
- **Trying `BakedBlendStart` live.** Changed live it looks free, but the same number (x8) set before the map loads gives 1 frame a second, so test it from a fresh start. **[measured]**
- **`hr.SceneWidth` / `SceneHeight` at -200** (rendering larger than the screen): accepted, costs 7 frames a second, no visible gain. **[measured]**
- **"Lightning" as a sky to hold.** It is a white flash, not a look. **[measured, silent]**

### Names in the code that nothing uses

- **`config.LowGpuMemory`**: read in one place (`Game/config/config.lua:294`), and set nowhere. **[source]** `hr.uiTextCacheWidth`, set in that block, is nil in this build. **[measured]**
- **`config.UseDXCursor`, `config.CursorClipping`**: nil. **[measured]**
- **`UIL.GetTextCacheUsage()`**: exists, always answers 0. **[measured]**
- **`road_construction.TryTangentLengthAdjust`**: an empty function (`Game/construction_roads.lua:1277`). **[source]**
- **The modifier `BecomeCriminalChance`**: the game works out the number and then rolls against a fixed 200 (`Game/Classes/Needs.lua:1708`). So setting it does nothing. **[source]**
- **The modifier `BattleSkill`**: set by a character trait, read by nothing (`Game/CharacterTraits.lua:63`). **[source]**
- **One-frame replacements for the logo movies**: they load fine, but the game still waits for a click. **[measured]**
- **"Mounting dlc X" in the log**: not proof that the pack is there. Look for the `dlc/<name>.lua ...loaded` lines. **[measured]**

---

## Changes that work but make little difference

These do have an effect, only a small one, so they're fine as a detail but there's not much of a mod in any of them.

- **`hr.MipmapLodBias`**: 0, -500, -1000 and +500 gave 115, 115, 115 and 109 frames a second. It can be changed live: the engine hands it to the graphics card with every picture, for the first four textures (`Tropico4.exe`, 0x4A55A0). **[measured, silent]** Above 4K, steps up to -1000 were not visible in play. **[measured]** Negative should be crisper in the distance and shimmer more when the camera moves. **[guess]** The game itself uses -1000 for its Facebook photographs (`HGE/web/facebook.lua:244`). **[source]**
- **Climb limit by a hair** (30 to 32.5 degrees): 61 more test pieces out of 4,760, and the odd road up a cliff. **[measured]**
- **When exactly empty cars vanish**: at once 2,378 trips, off screen 2,352, after 10 s 2,309, after 20 s 2,244, against about 2,200. You may as well pick whichever looks right. **[measured, silent]**
- **Walking distance at the queue** (20 or 40 m per waiting car): 2,433 against 2,467 trips. **[measured, silent]**
- **Texture pool 750 in place of 500**: frames with textures still loading drop from about 70 to 10 or fewer in a camera tour. Slow frames do not drop. **[measured]**
- **Traffic rules in a city that flows**: +1%, inside the noise. **[measured, silent]**
- **Thin lines at high resolution**: `UIL.DrawLine` is always one pixel wide, and `DrawFrame`'s scale argument never enlarges. You can live with it or redraw it. **[measured]**
- **Unknown**: car top speed (`RoadVehicle.max_speed`), monthly fire chance (`const.BuildingsMonthlyFireChance`, 10), distance from a building to its road (`const.MaxDistFromRoad`, 2100), deposits that never run out (`IsDepleted`, `Game/Classes/Markers.lua:524`). Each is one number or one function, and none has been tried. **[source]**

---

## Files and packs

- `.hpk` files are Haemimont's archives. A small script can read their names, sizes and contents, and this repository has one, `tools/hpk.py list|extract|cat`. **[measured]**
- `Packs\boot\persist\Game\` is a loose copy of the base Lua, readable text, and `Packs\boot\persist\Game.hpk` is the same as an archive, with all 1,442 Lua files identical. The GOG release ships both, but a Steam install that was looked at has only the archive (the loose folder there held nothing but this mod's own files), so unpack `Game.hpk` if you're on Steam. **[measured]** (files on disk)
- `Packs\boot\persist\Shaders.hpk` holds 65 shader files as text, `PostProcSSAO.fx` among them. **[measured]**
- The third folder beside `Game` and `HGE` is `HGO`. By its file names it is the online service's server side, and of no use to a mod. **[source]**
- `%APPDATA%\Tropico 4\` holds everything the game writes: settings, saves (`users\...`), logs, the shader cache. Scripts call it `AppData/`. **[measured]**
- A pack in `AppData/dlc/` is used in place of one with the same name in `dlc/`. **[source]** (`HGE/xbox/xboxDlc.lua:194`)

### Which copy is live

- Each big DLC pack carries a complete compiled copy of the game's Lua, about 1,420 files. After all packs are mounted, the one with the highest version number reloads everything from its own copy: **[measured]**

  | Pack | Version | Script folder |
  |---|---|---|
  | NuclearTakedown | 13 | `NuclearTakedown` |
  | EastPoint | 12 | `EastPoint` |
  | Propaganda | 11 | `Propaganda` |
  | Voodoo | 10 | `Voodoo` |
  | Update1 | 6 | `Update1` |
  | Vigilante | 5 | `Vigilante` |
  | PirateHaven | 4 | `PirateHaven` |
  | Megalopolis | 3 | `Megalopolis` |
  | Expansion (Modern Times) | 1 | `ex` |

  Construction, Military and Plantation have no scripts of their own.
- **The readable text is the live code.** The compiled copy in NuclearTakedown was compared with the loose text, function by function: of 16,906 functions, all but 64 begin and end on the very same lines in both. The 64 are in three screens for online challenges (`uiChallengeBrowserDlg`, `uManageChallengesDlg`, `uiChallengesUIMenu`). The compiled `GameLib.lua` and `uiVictoryDlg.lua` also ask for the game's language (`GetLanguage`), which the text does not. So read the text and trust its line numbers. **[measured]** (compared as files)
- Someone who owns fewer packs runs an older copy. Those older copies were not compared with the text.

---

## Getting a loose Lua file loaded

You don't have to repack any archive, since the game picks up a plain `.lua` file in the right folder. **[measured]** for this whole section unless marked.

| Put it in | When it runs |
|---|---|
| `<LivePack>\game\core\` | every script load, before the interface code |
| `<LivePack>\game\` | every script load, after the interface code, with the game's own files |
| `game\core\` **and** `Packs\boot\persist\Game\Game\core\` | the very first load, before the graphics start |
| `dlc\` | once, between the first load and the reload |

- The folders are in the game's main folder, for example `Tropico 4\NuclearTakedown\game\core\mymod.lua`, and you create them if they're missing.
- The first-load row needs **both** places: one is where the folder is listed, the other where the file is opened.
- Files in one folder load in alphabetical order, and names that begin with `__` are skipped (`HGE/core/lib.lua:233`). **[source]**
- You cannot know which packs a player owns, so put a copy in every pack's folder. DarthPresidente's early mods already did it this way.
- The game loads its Lua **twice** at start when DLC is present. Your file runs twice, in a fresh set of globals where most, but not all, things were rebuilt. Use `FirstLoad` for things that must happen once.
- When wrapping a global function, compare with what is there now, not with a "done" flag: the second load puts the original back and your flag survives. **[measured]**
- `-map <name>` on the command line opens a map directly at start-up. **[source]** (`HGE/core/autorun.lua:47`), not tried.

A good shape for a mod file is to check that what you need exists, keep the old function, wrap your code in `pcall` and fall back to the old answer on any error, and count the errors so it can switch itself off after a few.

---

## The Lua dialect and its traps

It is Lua 5.1 with whole numbers.

- **The remainder of a negative number is negative**: `-3 % 8` is `-3` here, not `5` as in ordinary Lua. Numbers are whole numbers of 32 bits, so a sum that runs past two billion turns negative first. Add the divisor before you use the result as a byte. **[measured, silent]**
- **Numbers are 32-bit integers.** `7 / 2` is 3. Anything past 2,147,483,647 wraps round. Use `MulDivRound(a, b, c)` and multiply before dividing. **[measured]**
- **Dividing by zero ends the program**, and you get no error and no crash file. `% 0` does the same. **[measured]**
- **No `math` library.** `Min`, `Max`, `Clamp`, `abs`, `MulDivRound`, `AsyncRand` are global functions. The file `HGE/core/math.lua` is only a few helpers. **[measured]**
- **An unknown field of an object is reported too.** `unit.people_group` on a cow gives nil and nine lines of stack trace in the log, not an error, so nothing breaks and nobody notices. Ask `obj:HasMember("name")` or `obj:IsKindOf("Class")` first, and search the log for your file's name after every test. **[measured, silent]**
- **`(a or b) and true or false` gives `a`, not `true`**, when `a` is neither nil nor false: a fault of early Lua 5.1 that later versions no longer have. `(string.find(s, "x") or no) and true or false` comes out as 1, which is not `== true`. Write `not not (a or b)`. Tests outside the game do not notice. **[measured, silent]**
- **An unknown global is an error**, not nil. Ask with `rawget(_G, "name")`. **[source]** (`HGE/core/autorun.lua:12`)
- **A member that no parent of a class declares is an error too**, and a costly one: the text and a whole stack go into the log each time, then the value is nil and the next line runs. `working_car` belongs to `Citizen`; ask a `Tourist` for it once per trip and a busy island fills the log. Ask first: `o:IsKindOf("Citizen")` or `o:HasMember("working_car")`. **[source, seen in logs]** (`HGE/core/classes.lua:35`)
- **After loading, globals are locked.** Creating one later prints a stack trace, but `rawset(_G, "name", value)` does it quietly. **[measured]**
- **No waiting inside `pcall`.** `Sleep` or `WaitNextFrame` in there fails with "attempt to yield across metamethod/C-call boundary". **[measured]**
- **Some engine functions count their arguments.** `UIL.MeasureText(text)` and `UIL.MeasureText(text, nil)` are different calls. A wrapper must pass on exactly what it got. `function(sky, turn, ...) return own(sky, turn, ...) end` around `SkyboxPrefetchStart(sky)` hands over two values instead of one, and every sky in the game is black, with no line in the log. Write `function(sky, ...) return own(sky, ...) end`. **[measured]**
- **One file may have 200 local names at its top level, no more** ("main function has more than 200 local variables"), and then the whole file is missing. Put parts of a long file into `do ... end`. **[measured, silent]**
- **The game's own files run more than once at the start.** A global function that you wrap while your file loads can be defined anew afterwards, and your wrapper is gone (`PlaceParticles`). Wrap again at `OnMsg.ClassesGenerate`, `ClassesBuilt` and `Autorun`, and look whether it is still yours. **[measured, silent]**
- **`print` goes to the log** in `%APPDATA%\Tropico 4\logs\` and is held back until the game closes unless you call `FlushLogFile()`. **[measured]**
- **Never `print` inside a text-drawing or text-measuring wrapper.** The print is itself drawn, which measures it, which prints again, and so the game dies. **[measured]**
- **Two kinds of chance.** `AsyncRand(n)` gives 0 to n-1 and is fine for looks. `SyncRand` and `self:Random` belong to the simulation. **[source]** for the names, **[guess]** for why: they were probably kept in step for replays.
- **`table` has extra functions**: `table.find`, `table.copy(t, deep)`, `table.clear`, `table.remove_entry`, `table.append` (`HGE/core/lib.lua:684` and on). **[source]**
- **Files from script**: `io.open` reads packed files and `AppData/`; `io.exists`, `io.listfiles`, `CopyFile`, `os.remove` work. **[measured]**

---

## Messages, classes, commands, threads

- **Hooks worth knowing**, roughly in order: `ClassesGenerate` (change class definitions here), `ClassesBuilt`, `Autorun`, `Start`, `NewMap`, `NewMapLoaded`, `LoadGame`, `EnteringGameplay`, `NewMonth`, `NewYear`, `PersistSave`, `PersistLoad`. Write `function OnMsg.NewMonth() ... end`. **[source]**
- **`LoadGame` and `NewMapLoaded` are different.** For "a city is now being played", handle both `LoadGame` and `EnteringGameplay`. **[measured, silent]**
- **`NewMonth` is not one moment.** The `OnMsg` handlers run at once, but the `MsgNewMonth` methods of objects are spread over 16 seconds of game time (`Game/calendar.lua:78`). `PreNewMonth` comes 0.8 s before. **[source]**
- **A month is 45 seconds and a year 9 minutes** of game time at 1x (`Game/core/GameConst.lua:342`). **[source]**
- **Wrap class methods in `OnMsg.ClassesGenerate(classdefs)`.** Afterwards the classes are flattened: many hold their own copy of every inherited function, so changing the parent reaches none of them. The 17 car classes are an example. If you come later, loop over `g_Classes` and wrap each descendant. **[measured]** The developers explain it themselves in `HGE/core/classes.lua:511`.
- **`DefineClass` is gone after loading** (`HGE/core/classes.lua:593`). Define classes when your file loads. **[source]**
- **A command** runs in the object's own thread and replaces whatever it was doing. When it ends, the object goes `Idle` and picks something by itself. Clean-up belongs in `PushDestructor`. **[source]**
- **Game-time threads** stop when the game is paused and speed up with it, and **real-time threads** don't. `RealTime()` stands still within one frame, so it cannot time a function. **[measured]** `GetClock()` counts milliseconds inside a frame too, so use it to time a function or to stop a long job after so many seconds. A limit written with `RealTime()` never runs out, and nothing tells you. **[measured, silent]**
- **Pausing is by reason.** `Pause("mymod")` holds until `Resume("mymod")`, whatever others do (`HGE/core/pause.lua:6`). **[source]**

---

## Talking to the game from scripts

Think of this as a phrase book for the game, with how to hang on to it, how to ask it things, how to tell it to do things and which phrases get you nowhere. Everything here has run in the game from a loose Lua file with no change to the program **[measured, silent]** unless marked. Modifiers have [their own chapter](#the-modifier-system), and what works and what only looks as if it might is also in [Settings and functions that change the game](#settings-and-functions-that-change-the-game) and [Things that look useful but do nothing](#things-that-look-useful-but-do-nothing).

### Hooking into the game's functions

| Hang on to | What it really does | What bites |
|---|---|---|
| `OnMsg.ClassesGenerate(classdefs)` | change a class before the game flattens it: replace a method, change an edict's `GetCost` or `rollover` text, add a field | the only good moment for class methods; later, subclasses keep their own copies |
| a new field: `classdefs.Citizen.t4_x = false` | lets every person carry something of yours, and saves keep it | without it, writing to an object is an error. Copy it in `OnMsg.CitizenCloned(old, new)`, or it is lost when the person changes class |
| wrapping a method: keep `orig`, call it inside yours | add a condition (`CanRebel`, `CanProtest`), change a number on the way through (`AddProduction`, `CalcRespectValue`), watch an event (`GoDie`) | `GoDie` hears the cause of death as its first argument |
| `OnMsg.Autorun`, `EnteringGameplay`, `LoadGame` | wrap plain global functions (`StartRebelAttack`, `CreateEdictActivatePopUp`) | the game loads its code twice; compare with your own wrapper, not with a flag |
| `OnMsg.NewMonth` | once a game month, on the spot | wrap your work in `pcall` and count the errors |
| `OnMsg.NewYear` | once a year | the year's books are not closed yet: start a game-time thread, `Sleep(1000)`, then read last year |
| `OnMsg.PersistSave(data)` | edit what is about to be written into a save | to run after the game's own handler, define yours from inside `OnMsg.Autorun` |
| `OnMsg.PersistLoad(data)` | put your saved table right after a load | a save from before your mod leaves your table as it was |

### Reading values from the game

| Ask | You get | What bites |
|---|---|---|
| `UIPlayer.money` | the treasury | |
| `UIPlayer.balances[year].export[1]` | one line of a year's books; also `rent`, `service_fee`, `foreign_aid`, `other_income`, `wages`, `upkeep`, `import`, `constructions` | check `type(...) == "table"` |
| `AverageOverallHappiness()`, `AverageHappiness().FoodQuality`, `AverageOverallRespect()` | the island's averages, 0 to 100 | |
| `Factions`, `FactionLeaders[name]`, `FactionRespect[name]`, `person.factions[name]` | the factions, their heads, their opinion of you, who belongs | |
| `UIPlayer:GetCitizens()`, `CountCitizens(function(c) ... end)`, `CountRebels()` | the people | criminals are not in the list: ask `GetObjects{ classes = "Criminal", area = "realm" }` |
| `GetObjects{ classes = "Workplace" }`, `ClassBuildingsLists[class]` | buildings | a class name the game does not have returns **every object**, so check `rawget(g_Classes, name)` first |
| `GetFreeWorkPlaces()`, `GetHomelessCount()` | empty jobs, homeless households | **[source]** |
| `ActiveEdicts.<Id>` and `.expired` | whether an edict is in force | |
| `person.happiness.Respect`, `.criminal`, `.prison`, `.workplace`, `.home` | one person | |

### Changing things in the game

| Say | What happens | What bites |
|---|---|---|
| `UIPlayer:Payment(amount, false, "edicts")` | money in or out, shown in the books under that heading (`edicts`, `other_expenses`, `other_income`) | |
| `local e = g_Classes.EdictX; e:PayCost(); e:Create()` | issues an edict | `Create` does not pay. `DoneObject(ActiveEdicts.X)` ends it |
| `UIPlayer:IssueSpecialEdict(person, "arrest" / "killorder" / "bribed", free)` | an order about one person | call `person:SpecialEdictEffect("arrest")` first if the family should mind |
| `workplace:SetSalary(n)` | pay, for everybody there | the player's pay also moves people between jobs |
| `workplace:SetMaxWorkers(n)` | 0 shuts it | keep the old number to open it again |
| `HireForeignWorker(workplace)` | one foreigner, qualified for that job, on the next ship | it does not pay; the game's button takes the price first (`uiInfoPanelBuildingSectionWorkers.lua:34`) **[source]** |
| `MakeRebels(n, people)` | that many go to the hills; returns how many went | |
| `StartUprising()`, `person:BecomeCriminal(true)`, `person:SetCommand("GoDie", reason, thought)` | what it says | from a game-time thread |
| `AddOnScreenNotification(id, arg)` with your own `OnScreenNotifications[id] = { text = function(arg) ... end, status = "high" }` | a message at the side | it is written into saves: take yours out in `PersistSave`, or the save gives an error without your mod |
| `SetModifierWithTimeLimit(value, section, id, source, time)` | a change that ends by itself | use this for anything that should not outlive your mod |
| `SetTimeFactor(32000)`, `SetActiveSpeedIdx(4, true, true)`, `const.GameSpeeds[i]` | the clock | |

### Playing from a script

For a bot or a test (`test-scripts/lib/sv-bot.lua` is one):

- **Place a building as a player would**: `local co = setmetatable({}, building_construction)`, then `co:Activate{ class = c, pos = p, angle = a, player = UIPlayer }`, `co:UpdatePos(true, p)`, `co:CanPlace()` (yes, or the reason), `co:SetWorkMode(mode)`, `co:Place()`, `co:Inactivate()`. It pays, makes a building site and needs builders, like a click.
- **Roads**: `LockRoadSystem(true)`, `PlaceObject("RoadSpline")` with four points, `UpdateRoad()`, unlock, `UpdateRoadSystem()` in a game thread. Free.
- **Keep it moving**: something is always pausing a new game under a name of its own. Go through `s_PauseReasons` and `Resume(reason)` each.
- **Do not let it end**: your own function in place of `GameOver`, an empty one in place of `ExecuteSaveGame`, `PopupNotificationsSuspend("bot")`.
- **Save on purpose**: only under `"AppData/"`; the game refuses to write anywhere else.

### Calls that fail or mislead

- `Sleep` inside `pcall` fails, and an edict popup you suppress can leave the game's own code waiting for an answer, which is how the oil spill's clean-up question ends up raising an error.
- A permanent `SetModifier` on faction opinion stays in the save after your file is gone.
- Many arrests in one month bring out a fault in the game: `Workplace:AssignWork` fails for an officer who has no place on the map yet. Wrap it and answer `false`.
- A cause of death of your own needs its line in `DeathReasonsTexts`.
- The modifiers `BecomeCriminalChance` and `BattleSkill` do nothing.

---

## The user interface

- **`OpenAddress("https://...")`** opens a page in the player's browser and `CopyToClipboard(text)` fills the clipboard. The program hands the address to Windows as it stands, up to 4,096 characters, so encode everything but letters and digits. This mod's Report a Problem page uses it. **[source; the call itself not tried]**
- **`UI/ListLarge_1page.tga`** is a one-page version of the almanac's frame (519x718, room for content from about 36 to 484 across): the game's own Cheats list uses it. Good for a window that should leave the island visible. **[source]**
- The whole interface is laid out and drawn from Lua, in real screen pixels, through the engine table `UIL`. Its tallest panels need about 755 lines, so 1024x768 is the practical minimum. **[measured]**
- **Open and find windows**: `OpenDialog(name, data, parent)`, `CloseDialog(name)`, `GetDialog(name)` (`HGE/UI/Controls/uiDialog.lua:101`). The in-game screen isn't one of them, so use the global `dlgInGameInterface`. **[measured]**
- **Find a control** by its id as a field: `dialog.idClose`. Numbered ones are built from text: `self["idName"..i]`. **[source]**
- **The info panel redraws itself every second** (`InfoPanel:Update`, `Game/UI/uiInfoPanel.lua:320`) and calls the open tab's `Update`. Whatever that sets, such as a scroll position, is set again each time unless the code keeps it. **[measured]**
- **A text box can scroll**: `SetScrollBar(true)`, then the wheel works by itself. The bar is as wide as its button picture, so `SetScrollButtonImage("")` makes an invisible bar; the info panel's own pictures are `UI/scrollbuttonsvertical.tga` (type `ababb`), `UI/scrollthumbvertical.tga` and `ui/scroll back vertical.tga`. A bar hidden by its own autohide never comes back. The scroll position is `ptScroll`, negative downward. **[measured]**
- **Real mouse input** comes through `terminal.MouseEvent(event, point)`. Wrap it there and you see all of it. **[measured]**
- **Lists follow the real pointer**: `List:UpdateRollover` asks `terminal.GetMousePos()` itself (`HGE/UI/Controls/uiList.lua:421`), so a scripted click needs the pointer there too. **[measured]**
- **Fonts** are ids or descriptions such as `"GnuolaneRg, 22, aa, bold"`. Above size 127 the engine falls back to a tiny font. **[measured]**
- **Tall letters crash the game.** A letter taller than 64 pixels overruns a buffer in the exe. So keep text lines at 64 pixels or less unless the program has been patched, on disk or in memory. **[measured]** (More in [Tropico4.exe, the program file](#tropico4exe-the-program-file).)
- **The stretch calls enlarge text past that limit.** `UIL.StretchText`, `StretchTextShadow` and `StretchTextOutline` fit the drawn line to the box they are given. Draw with a font of 64 pixels or less into a box 1.5, 2 or 4 times its measured size and the letters are enlarged on the unpatched program, a little softer, with no crash. A box of another shape distorts them. A box with no size, `box(pt, pt)`, means natural size, and that is what `StaticText` passes unless its scale is changed, so give it a real box. `DrawText` takes a point, so send its lines through `StretchText` too, and multiply what `MeasureText` says by the same factor so that the layout comes out as with large letters. `mod/ui4k.lua` does this on the unpatched program. **[measured, off screen at 4K]**
- **Text that does not fit the text cache is silently not drawn.** All pictures and texts of the interface share one texture, 2048 x 1024. At 4K a long subtitle finds no gap wide enough: you get the outline without letters, or nothing. **[measured]**
- **Set the cache size only on the first load.** Changing it once the texture exists scrambles the whole interface. **[measured]**
- **`UIL.StretchTextOutline` lays letters out differently** from `UIL.DrawText`, by up to 2%, so outlined text cannot be placed with `MeasureText`. **[measured]**
- **Popups are children of the in-game screen** (`PopUpNotifications:new(GetInGameInterface())`), and so are the task window, the election speech and the end of the mission. Hide the whole screen and they are open but invisible. To clear the screen and still let them through, hide the screen's other children one by one. **[source]**
- **`ShowInGameInterface(false)` leaves a mark in saves**: it sets the saved global `g_bInGameInterfaceVisible`, and a save made meanwhile loads without an interface (`Game/UI/uiInGameInterface.lua:914`). `GetInGameInterface():Show(false)` does the same without the mark. **[source]**
- **Any window can fade**: `window:CreateTransition{ time = 350, fadeOut = true, keeprender = true }` (or `fadeIn`), `window:CancelTransition()`. Its children fade along. **[source]**
- **Get every key and click before the game does**: `terminal.AddTarget(f, priority, name)`; `f(event, ...)` gets `KbdKeyDown` with the letter and the key's number, and `"break"` keeps it from everybody else. A new hotkey is easier: `UserActions.AddActions{ Id = { key = "F", mode = "Game", action = f } }`. **[source]**
- **Popups pause the game.** `PopupNotificationsSuspend("reason")` holds them back (`Game/UI/uiPopUpNotifications.lua:537`). **[measured, silent]**
- **The pause menu has eight places and uses six** on a PC: 7 and 8 are blank and take a text and an action. If you wrap the menu, wrap it again at the second script load (compare with the current global). **[measured, silent]**

---

### Mouse and clicks

- Every mouse message goes through `terminal.MouseEvent(event, point, ...)`, which asks a list of targets by priority (`terminal.AddTarget`) until one answers "break". A target with a high priority can hold back a click, look at it and send it on later. **[source]**
- `Desktop:GetMouseTarget(point)` names the window under a point, `mouse_capture` and `modal_window` the ones that take everything. **[source]**
- The build menu opens only by the right button (`OpenBuildMenu(point)`), and its own target closes it on any click outside. **[source]**
- `terminal.IsLRMMouseButtonPressed()` returns three values: left, right, middle. `CloseInGameUITools()` puts away whatever tool is in the player's hand. **[source]**
- The tools for placing (`road_construction`, `construction`, `building_construction`) are globals that are not saved, and their `UpdatePos` is called with every movement of the mouse. Wrap that one to hold a preview in place. **[source]**
- What is where on the screen: messages top center, tasks at the right, the timeline above the small map's buttons, subtitles at 95% of the height. **[source]**

---

## Options and saved settings

- **Video options are data**: `EngineOptionsData.<Option>` is the list the player sees, `<Option>Overrides` says which engine variables each level sets (`HGE/core/GameOptionsData.lua`). Engine variables are `hr.*` and texture memory is `DTM.*`. **[source]**
- **`EngineOptions.lua` loads after `game/core`**, so patch it from `OnMsg.Autorun`. **[measured]**
- **A new option of your own**: add a property to `EngineOptionsClass` in `ClassesGenerate`, wrap its `Load` and `Save`, add a control to the screen. It is then saved with the others. **[measured]**
- **`Save` of that class is not only called by OK.** Picking a preset on the screen calls it too, with a table that is thrown away (`SetPreset`, `HGE/core/EngineOptions.lua:403`). A wrapper that puts the new value to work at once has to leave that case out. **[source]**
- **The options screen** has four tabs with the ids 1, 2, 4 and 8: General, Key bindings, Visuals (18 places), Online (nearly empty). A fifth tab has not been tried. **[measured]**
- **"Auto" and the first start rate the graphics card by name** (`EngineOptions.GetGpuClass`, `HGE/core/EngineOptions.lua`), from a list that ends in 2010. Every later card is Low: no shadows, no grass, small textures. Asked with the game's own code: GTX 460 High; GTX 1070, RTX 4080, RX 580 and Intel all Low. **[source, run outside the game]**
- **Where settings live**: `DeveloperStorage` is a table written to `%APPDATA%\Tropico 4\DeveloperStorage.lua`, and it's scrambled, so you can't edit it by hand, but if you put your own table inside it and call `SaveDeveloperStorage()`, it'll be there next time. **[measured, silent]** It's global to the program, while `AccountStorage` belongs to the player's profile.
- **Player profiles on a PC** are the game's own, chosen on the main menu (`Game/UI/uiChooseProfile.lua`). The list is `AppData/users.lua`; each profile has `AppData/users/userN/` with its saved games and its `save.lua` (`AccountStorage`: sound, keys, achievements, progress). `SetCurrentUserPC(name)` switches and `g_CurrentUserPC` names the one in use (`Game/PlayerProfile.lua:124`). Whatever a mod puts in `DeveloperStorage` does not change with the profile. **[source]**
- **A crash can wipe a profile (the game's own bug).** `_private_Save` (`Game/PlayerProfile.lua`) and `SaveUsersFilePC` open the file with `"w+"` and then write, with no spare. On a PC the content functions call no error handler, so a half-written `save.lua` gives a blank profile without a word, written over at the next save. `_private_Save` is local, but `WaitSaveContent` and `WaitLoadContent` are global and only hand the file name to a callback: wrap them (`mod/_t4keep.lua`, which also keeps five copies of the settings, the profile list and the profile in `%APPDATA%\Tropico 4\megamod\backups`). Loose files under `hge/xbox` load before `game/core`, and the profile is read later, at `OnMsg.Start`. **[source; measured]**
- **The settings are written over before most scripts load.** `Game/core` loads in the order of the lowercased file names, and the game's `init.lua` calls `SaveDeveloperStorage` when the video driver note is missing, which is the case after `DeveloperStorage.lua` was found damaged. A file that wants to repair it has to sort before `init.lua` (`_t4keep.lua`; only `__` names are skipped). `DeveloperStorage.lua` is packed another way (`LZSS`); `loadfile` fails on a cut one. A video settings reset is `DeveloperStorage.EngineOptions = {}` before `EngineOptions.Startup`: the game then takes it for a first start. **[source; measured]**
- **Packed files are unpacked as they are read.** The game writes the profile packed (it begins `LZIS`, then the unpacked size). `io.open` reading and `CopyFile` hand you the unpacked text, and `CopyFile` writes zeros of that size for a packed file that is cut off. `os.rename` keeps a file byte for byte and works with `AppData/` paths. The loader takes plain text as well as packed. **[measured]**
- **If your mod is removed** while one of its extra video levels is saved, the game starts and falls back to plain defaults until the player picks a level. **[measured]**

---

## Languages

- **Which language is it?** `GetLanguage()`: `"English"`, `"German"`, `"French"`, `"Spanish"`, `"Italian"`, `"Polish"`, `"Russian"`, `"Japanese"`, and for Korean `"Koreana"`. Compare in one case, as the game's own scripts do with `:lower()`. **[source]**
- **The words** of a language are one file, `CurrentLanguage/game.trans.lua`, in that language's pack: `trans["13384"] = [==[...]==]`. In the scripts the same text stands as `[[13384][No Work][]]`: the number, the English, a note. The number finds the translation, so a text of your own has none and is shown as you wrote it. Bring your own translations and pick by `GetLanguage()`. **[source]**
- **The English text file is not the whole game.** `Local/English.hpk` has 13,576 texts; the full game with Modern Times and all add-ons has at least 17,563. Each add-on in `dlc/*.hpk` has its own `LocalEx/English/game.trans.lua` with some of the rest, and about 3,200 English texts stand only in the scripts, as `[[number][text][note]]`, partly in compiled Lua. The French, German, Italian, Spanish and Korean files are complete (17,560 to 17,572), so compare your list of numbers with one of them. A translation made from the English file alone falls back to English in the add-ons. **[measured]**
- **Who says a line** is in the scripts too: `VoiceActor:` in the note, or `actor = "..."` beside the text. About 4,350 lines can be given to a speaker that way, which is what a translator needs most: every person of the game talks differently, and addresses the President differently. **[measured]**
- **Text is UTF-8**, in the packs and in loose Lua files. `string.len`, `string.sub`, `string.upper` count bytes: a letter with an accent is two of them, a Korean syllable three. So never hand `string.upper` a first byte above 127, and change only a to z. **[source]**
- **Look at the letters first.** Each language has its own set of pictures for its letters. A letter the game's own texts never use may be missing, so collect the letters of `game.trans.lua` and stay inside them. With the game's usual font (gnuolane) a missing letter is a black box with a question mark, and with the fallback font (Droid Sans) it's an empty gap. `UIL.AreGlyphsValid(font_id, text)` answers false for either. **[measured, silent]**
- **French** has a no-break space (U+00A0) before `!`, `?` and `:` all through the game's texts, and no accent on a capital that begins a sentence. **[source]**
- **Korean** games write people's names in Hangul, so names in Latin letters stand out. **[source]**
- **Measure before you ship.** Counted in letters, short menu texts came out longer in French (20%), Spanish (16%), Italian (14%), German (11%), Polish (7%) and Russian (4%), and half as long in Japanese and Korean, whose letters are twice as wide. What breaks a layout is the one long word, so don't go by the average. The fonts are in the packs, and with them a script can measure every text without the game (`tools/textfit.ps1` here). **[measured]**

### The recorded voices

- **Five packs, one fallback.** `Local/voice/` holds English, French, German, Italian and Spanish. The program names `Local/voice/English.hpk` itself, next to the pack of the chosen
  language, so a language without recordings should speak English (read in the program, not tried). Whoever translates into such a language writes for players who hear the English actor while they read.
- **What is in a pack.** `Voice/<text number>.ogg`, about 1,850 files, four hours in English. The number is the number of the text, so a recording, its words and its speaker belong
  together without any list. Lines of the President are there twice, in `Voice/Male` and `Voice/Female`.
- **Reading a performance without ears.** Because the words are known, a program that lines text up with sound (forced alignment, for example in WhisperX) gives the start and end of every
  word; pitch and loudness are easy to add. A line of notes such as `I call her Sally. (1.1) She is a gorgeous camel, no? (1.0) But WHERE did your coworker go?` shows a translator where the joke sits:
  after the silence. Pauses and pace are reliable, but what a pitch curve says about mood is a guess.
- **What the actors do.** Nearly everybody speaks far above an ordinary voice and swings over more than an octave. Sheik Sallim is silent for a quarter of his time, Sunny Flowers hardly
  breathes, Penultimo's sentences rise at the end, Agent Sasha is one of the slowest. Agent Sasha is a woman, so look at `UI/Portraits/` before deciding who is he or she.

### The quotes on the loading screen

- **They are a plain list, `tips.data`** (`Game/tips.lua`): 228 quotes, each in the list twice (`developer = 0` and `1`). The two were meant for players and developers, but `AccountStorage.tips.show_all` is true from the start, so both are drawn from. A loading screen draws up to five by chance, 15 seconds each. **[source, measured]**
- **To add one**, append `{ link = "", developer = 0, text = "..." }` to `tips.data` before a loading screen opens, since the list is read anew each time. Add it a second time with `developer = 1`, or it comes up half as often as the game's own. The game's own form is the quote, an empty line, and the name between two `<image ui/starsmall.tga>`. A text without a number is shown as it is. 250 letters, the longest of the game's own, still fit at a UI size of 160%. **[measured, silent]**

### Languages written without spaces

- **`config.alwaysWrap`** lets the text boxes break a line at any letter. The game sets it for "Japanese" only (`Game/config/config.lua`; it is read in `HGE/UI/Controls/uiStaticText.lua`). Without it a Chinese or Japanese text runs out of its box, because the engine only breaks at spaces. **[source]** It breaks anywhere, though, even inside `$20,000` or in front of a comma, and to prevent that you wrap the function that cuts the text up and keep numbers, Latin words and closing marks with what stands before them. **[measured, silent]**
- **A text can be exchanged while the game runs:** `TranslationTable[number] = "..."`, then `Msg("TranslationChanged")`. It is also the smallest way to mend one bad line of an official translation: no text pack has to be rebuilt. **[measured, silent]**
- **Texts hold `\r\n`,** not `\n` alone. Take the `\r` out before you count or compare lines, or every checker reports differences that are not there. **[measured]**

### Fonts for other scripts, and writing from right to left

- **The usual font has no Russian, Greek, Arabic or Chinese.** gnuolane holds 423 signs, all Latin. **[measured]**
- **A font that has Russian and Arabic is already in the game**: `DejaVu Sans Mono` (`Common/Fonts` in `Packs/boot/Assets.hpk`), with all Russian letters and all 125 joined Arabic forms. Ask for it by name, `"DejaVu Sans Mono, 22, aa"`. Every sign is equally wide, so it takes about 40% more room than Arial. Its bold version drew no Arabic **[measured, silent]**, perhaps for the reason given below under blank letters **[guess]**.
- **Fonts of Windows are not found by name.** Any unknown name gives Droid Sans. **[measured, silent]**
- **A loose `.ttf` in a folder `Fonts` beside `Tropico4.exe` is loaded** and can be used by its family name. `arial.ttf` worked as it is; most newer fonts need the two repairs in the next points. Arial belongs to Monotype and Microsoft: use it for a test, not in a mod, and look for a font with a free licence. **[measured, silent]**
- **A font is found only if it carries its names the old Macintosh way** (`name` table: platform 1, encoding 0, language 0, for names 1, 2 and 4). Without them the log says `CStbFontFace::Init: missing font "Cairo"` and Droid Sans is drawn. Tahoma, Segoe UI and the Google Fonts tried (Cairo, Lalezar) have only the Windows names. Add the entries and the font loads. **[measured, silent]**
- **Only the first word of a font's name counts, and the beginning is enough.** Asked for "Noto Sans Arabic", the engine took "Noto Naskh Arabic", because that file came first; "Courier" finds "Courier Prime", and "PT Sans Anything" finds "PT Sans Narrow". There is no message. So give every font you ship a name in one word that is not the beginning of any other: `t4fonts.lua` writes `T4NotoSansArabic_` into its copy of the file and asks for that. **[measured, silent]**
- **Letters above U+7FFF can come out blank** although the font has them. The letter index (`cmap`, format 4) may store a letter as "code plus a number", which is meant to wrap round at 65,536; this engine does not wrap. Rewrite the index without numbers that wrap, and they draw. The joined Arabic letters at U+FE70 to U+FEFF are all in this range. **[measured, silent; that the missing wrap is the cause is a guess that fits]**
- **Take the long letter index out.** Newer fonts often carry two: format 4 for the first 65,535 codes and format 12 for all of them. When format 12 is there, the engine uses it and gets lost in it: of the 20,902 common Chinese signs it found the first 6,486, and every sign after U+6755 was an empty box. The same font with format 4 alone gave all of them. `test-scripts/font-far.lua` goes through a font sign by sign. **[measured, silent]**
- **The height a font declares decides how large its letters come out** (ascent and descent in `hhea` and `OS/2`). Cairo declares room for tall marks, so its letters were small in a high line. With a lower declared height they came out about half as large again at the same size number. Do not go below the real letters: at 0.84 and 0.32 of the em the dots under the last letters and the sign on top of the alef were cut off, at 0.97 and 0.44 all of them were there. **[measured, silent]**
- **Font styles are translated lines** (`GnuolaneRg, 20, aa` and the like, numbers 18624 to 18646 and 24006 to 24025), so a language file can name its own font for every style. **[source, measured]**
- **The engine draws one letter after the other, from left to right.** It does not join Arabic letters and does not turn a line round. Both can be done outside it:
  1. *Joining*, once, when the language file is made: replace each letter by its presentation form (U+FE70 to U+FEFF) and lam-alef by its one sign. Python's `unicodedata.decomposition` lists them all.
  2. *Turning round*, at the last moment, in wrappers round `UIL.DrawText` and the three `Stretch...` calls: Arabic from right to left, numbers and Latin words as they are, brackets swapped. The game breaks its lines before that, in reading order, so the breaks come out right.
  3. *The layout*: put `x = width - x` into every `UIL` call that takes a place, into the mouse position on its way in and into `GameToScreen` on its way out. The panels change sides and each line starts at the right edge, with no change to a single screen. Pictures keep their own direction. The minimap needs its clicks and its marks mirrored back inside its square. A frame that a script draws in nine pieces has to be mirrored as a whole, or its corners change sides.
  **[measured, silent]**

- **Tried with about 1,900 Arabic texts** in a separate copy of the game, at 1920x1080 and at 3840x2160 with a UI size of 140%: main menu, city, palace, citizens, edicts, building menu, events, almanac, saving, options. 37 buildings in view were hit exactly by the mirrored mouse. Loose ends: a plus sign drawn apart from its number lands behind it (12%+), the play and fast-forward signs should keep their direction, typing Arabic was not tried. **[measured, silent]**
- **Check that a font has the joined forms** before you choose it. Some newer Arabic fonts keep them only in their OpenType tables, where this engine does not look: Dubai, Cairo and Lalezar have 89 of 125 at the numbers U+FE80 to U+FEFC, Arial, Tahoma and Segoe UI have all. The 36 that are missing are the letters standing alone, and those look like the plain letters at U+0621 to U+064A, which every Arabic font has: use the plain letter there, or point the 36 numbers at the same shapes. **[measured]**
- **Two fonts with a free licence that work after these repairs**: Cairo for text (90% of the English size) and Lalezar for headings (84%), both under the SIL Open Font License, which allows changed copies as long as the licence text goes with them. Tried at 1920x1080 and at 3840x2160 with a UI size of 140%: amounts of money and mission lines fit. **[measured, silent]**
- **Arabic looks smaller than Latin at the same size**, and its dots are what tells letters apart, so they must not blur. Give it a larger size, but look at the amounts of money: with Arial at 106% of the English size the last digit was cut off on a building's panel, at 97% all of it fitted. **[measured, silent]**
- **The Noto fonts come in several editions.** The small "hinted" files of the Arabic ones have no digits and no Latin letters, so every number in the game would be an empty box. The "full" ones have them. **[measured]**
- **Fonts are read once, after the scripts have loaded.** A font a script writes while it is loading can be used in the same start: `io.createpath("write/Fonts/")`, then
  `io.open("write/Fonts/x.ttf", "wb")` puts it into the game's own `Fonts` folder (a path that begins with `write/` is the way out of the packs). That is how `t4fonts.lua` lets players bring their own. **[measured, silent]**
- **A line of text is 1.3 times the size number high, in every font.** So a wide font can be fitted by its width alone. Verdana, Georgia, Comic Sans and Segoe UI have to shrink to between 72% and 85% to be as wide as gnuolane, and then look small: a choice between "fits" and "readable" belongs to the player. **[measured, silent]**
- **A missing font is no error, it is Droid Sans.** To find out whether a name is known, compare its text widths with those of a name that cannot exist. `UIL.AreGlyphsValid(font, text)` says whether a font has the letters. **[measured, silent]**
- **Fonts with PostScript outlines (`.otf` with a `CFF` table) and collections (`.ttc`)** are not taken by `t4fonts.lua`. The program looks for the tables of TrueType only. **[source, not tried]**
- **Already in the game:** gnuolane (regular, bold, italic), Droid Sans, DejaVu Sans Mono and WebLetterer. **[measured]**
- **A free font is not a font without rules.** The Open Font License lets you ship a font with a mod if its licence text goes along. If the maker has reserved the name, a changed copy needs another name. Leaving the file as it is and mending a copy on the player's computer avoids the question.
- **Sentences with a number in them** are the hard part of an Arabic translation: the noun changes after 1, 2, 3 to 10 and 11 to 99. "Buildings: %d1" gets round it, "%d1 buildings" does not. Verbs and adjectives follow the sex of the person, as in Polish. **[guess]**
- **What this mod ships for other scripts** is Noto Sans Arabic SemiCondensed and Noto Naskh Arabic for Arabic, UI Hei and Zhuque Fangsong for Chinese, and PT Sans Narrow and Andika for Russian. Where the game's own font has no letters for the language, Noto Sans Arabic, UI Hei or PT Sans Narrow stands in for it. **[source]** (`mod/t4fonts.lua`)

- **Where a wider font loses letters first.** The main menu's lines end where the card with the player's name begins,
  about 150 units from their start, though their boxes are 316 wide. Next come "El Presidente" on that card (266 x 45,
  `Pregame35`) and the almanac's tabs (109 to 150, `PregameCaption`; `UIDesignerData/Almanac.lua`). An average width is
  not enough: in Russian at fixed sizes, PT Sans Narrow (0.31 of the line height a letter) and Andika (0.29) fit,
  Arimo (0.38 at 84%) did not; sized by `t4fonts.lua`, which measures those words in the player's language
  (`tight_places`), Arimo fits too. **[measured, silent]**
- **A font with a very tall declared line** (Noto Sans Arabic 2.11 em, Naskh 1.70) makes lists run into what stands
  below them. Declare a tighter ascent and descent and set the size smaller by the same factor: the letters stay as
  large. **[measured, silent]**
- **A language the game was not sold in** can be had without changing what the game thinks it speaks: put the texts into
  `TranslationTable` from a mod file that is read first (a name beginning `t4_` sorts before the others), again at
  `Autorun`, then `Msg("TranslationChanged")`. The voices stay as they are. A mirrored (right-to-left) screen also
  mirrors what scripts read from the mouse and from `GameToScreen`: camera drags and "which side is right" tests have
  to ask for the real places (`t4_rtl.lua`). **[seen off-screen]**
- **A letter the font lacks is drawn as a red boxed question mark**, without any error. The game's own menu font has no
  Arabic, so anything still drawn in it shows that way, also one row of a list that was given its style by hand.
  `UIL.AreGlyphsValid(font, text)` tells beforehand; give it text in the language really running, or it says yes.
  **[measured, silent]**

### The Language option (Chinese, Russian and Arabic)

- The game wasn't sold in these three, so `mod/t4_lang.lua` puts them in itself. It reads `chinese.lua`, `russian.lua` and `arabic.lua` from `megamod/language/` in the game folder, and each one returns `{ [text number] = text }`. **[source]**
- The choice is made in Mod Options > Language and Fonts, kept in `%APPDATA%\Tropico 4\megamod\language.txt` and read at the next start, and the option only shows up when at least one of the files is there. **[source]**
- The game still takes itself for English, so the voices stay English, and the mod's other files ask `g_T4Tongue` which language is really on. **[source]**
- For Chinese it turns on `config.alwaysWrap` and keeps numbers, Latin words and closing marks from being broken across lines, and for Arabic `mod/t4_rtl.lua` turns the text round and mirrors the screen. **[source]**
- The three files are in the repository's `language/` folder and in the download, and Setup copies them into the game folder. They hold translations only, keyed by number, and are made from the game's own writing, which belongs to its publisher.

### Translating a mod for this game

This comes from putting 346 menu texts into ten languages and about 3,250 lines of citizens' talk into six, all of it by machine. So whatever the game itself writes is fact and marked **[source]** as everywhere, but advice on what sounds right in a language is a **[guess]**, however sure it sounds.

**Use the game's own words.** Players know these from the rest of the screen, and a second word for the same thing reads like a second thing. Look up a term by its number in `game.trans.lua` before you translate it. A few that everybody needs **[source]**:

| English | German | French | Spanish | Italian | Polish | Korean |
|---|---|---|---|---|---|---|
| El Presidente | El Presidente | El Presidente | Su Excelencia | Presidente | El Presidente | 대통령 각하 |
| Tropicans | Tropicaner | Tropiquiens | Tropicanos | Tropicani | Tropikańczycy | 트로피코인 |
| Edict | Erlass | Décret | Decreto | Editto | Dekret | 칙령 |
| Almanac | Journal | Almanach | Almanaque | Almanacco | Almanach | 연감 |
| Rebels | Rebellen | Rebelles | Rebeldes | Ribelli | Buntownicy | 반역자 |
| Overall Happiness | Allgemeine Zufriedenheit | Satisfaction générale | Felicidad general | Felicità generale | Ogólny poziom zadowolenia | 종합적 행복지수 |
| Crime Safety | Sicherheit | Sécurité publique | Seguridad | Sicurezza | Bezpieczeństwo | 치안 |
| Liberty | Freiheit | Liberté | Libertad | Libertà | Swobody obyw. | 자유 |
| Pollution | Verschmutzung | Pollution | Polución | Inquinamento | Zanieczyszczenie | 공해 |
| Religious (faction) | Religiöse | Religieux | Religiosos | Religiosi | Klerykałowie | 종교인 |
| Environmentalists | Umweltschützer | Ecologistes | Ecologistas | Ambientalisti | Zieloni | 환경주의자 |
| Default (option) | Standard | Par défaut | Por defecto | Predefinito | Domyślnie | 기본 |

- **The title is not a name.** "El Presidente" is only funny where Spanish is foreign. The Spanish game says "Su Excelencia", the Italian one "Presidente", the Korean one "대통령 각하", His Excellency the President. **[source]** Keep a joke that rests on the Spanish words out of those three.
- **Some words take a side.** The Polish game calls the religious faction "Klerykałowie", clericalists, which is not a friendly word, and the environmentalists "Zieloni", the Greens; the Korean nationalists are 국수주의자, ultranationalists. **[source]** Use them as the names of the factions. For a person who goes to church, take the ordinary word.
- **Similar words that are not the same:** "Security" and "Safety" are both Sicherheit, Seguridad, Sicurezza, so "crime safety" needs its context. "College" is Hochschule, Université, Universidad; "High School" is Oberschule, Secondaire, Instituto. Take the game's, since every country's schools are different.

**How the game speaks to the player.** German "Sie", French "vous", Korean the polite form that ends in -니다; Spanish, Italian and Polish the familiar form ("Construye", "Costruisci", "Wybierz"). **[source]** It is the easiest thing to get wrong in a line added later: one German "du" slipped into this mod that way. Citizens thinking aloud are familiar in every language, and Korean ones use the plain form people use with themselves.

**Menu words** (**[guess]** unless marked)

- Take what well-known games in that language call the option, not a copy of the English and not English spelled in other letters. Bloom, HUD and Mod are used as they are in several languages, and "ambient occlusion" has a settled translation in most.
- One "Low / Medium / High" serves many options, but in Russian, Polish, French, Italian and Spanish an adjective takes the gender of its noun. Choose one form that a player reads as a level ("Niskie, Średnie, Wysokie", "Низкое, Среднее, Высокое") and use it for all, as the game's own options do. **[source]** for the Polish set.
- "On" and "Off" have several numbers in the game with different endings ("Włączono", "Włączona"). **[source]** Look at where each is used, or bring your own short ones.
- A choice in a list has less room than a heading. "Attractions only" fits in English, but "Только достопримечательности" is twice as wide as the list. Drop the "only" or take a shorter word. **[measured]**
- French in this game writes a capital at the start of a sentence without its accent (Etre, A, Ca, Elevé). Do the same and nothing looks patched in. **[source]**

**Sentences with words filled in.** A name, a number or a food put into a sentence is where most mistakes come from.

- **German:** the case changes after "seit", "vor" and "nach": "drei Jahre", but "seit drei Jahren". Keep both forms ready.
- **French, Italian, Polish:** hand a country or a food over together with its little word, "d'Haïti", "des États-Unis", "dalla Giamaica", "ze Stanów Zjednoczonych", "du maïs" but "plus de maïs". It cannot be worked out from the name.
- **Spanish and Italian:** "y" becomes "e" before the sound i, and Italian "e" sits badly before another e. Don't begin a second half that way.
- **Polish:** three forms after numbers (1 rok, 3 lata, 5 lat), and names would have to be declined. Build the sentence so that a name stands in the nominative: "{name} mnie kocha", not "kocham {name}".
- **Korean:** the particle after a word depends on whether the word ends in a vowel or a consonant (은/는, 이/가, 을/를). Never write one straight after a filled-in word, but use 도 or 만, or leave the particle out as people do in speech.
- **Who is speaking?** Polish shows it in every past tense ("Straciłem", "Straciłam"), the Romance languages in adjectives. Look for a neutral wording first, and if there isn't one, write both and pick by the citizen's sex.
- **Joining two halves** with "but" works in the European languages. In Korean two short sentences with 그래도 (still) or 게다가 (besides) between them read better.

**A console window can't draw Arabic.** Windows draws the letters apart and the lines backwards there, so this mod's Setup keeps its screen in English when the language is Arabic, writes the record of changes in Arabic and opens an Arabic sheet in Notepad that explains the menu. The rest of its texts follow Windows' display language. **[source]** (`release-src/setup.ps1`)

**What makes a text sound like a machine.** Every language has its own list, and players know it. The same few faults lead in all ten languages looked at: "not X, but Y" where nobody had said X, lists of three where the third adds nothing, a wise last sentence the English does not have, a joke explained, and the long dash used as glue. A habit is only a fault where the translation added it: when a dictator speaks in threes in English, he should do so in Russian. The other fault is the opposite of a flourish: thoughts chopped into pieces of equal length. People join with because, so, although, while and who, and a short sentence only hits after a longer one. In the game's own citizens' lines 13% of the sentences have twelve words or more. **[measured]**

**Look at all languages at once.** Put every line of the game in all its languages one under the other and read them together. The line that is funny in one shows how to do it in the next, and where five agree and one does not, the one is usually wrong.

**Let somebody read it who has not seen the English, and ask one thing: where does it sound foreign?** In a round over about 7,300 Russian, Chinese and Arabic lines, 443 changed; four out of five of those sounded like English in other letters, one in twenty-five was too local. What reads well to a Chinese or Russian speaker anywhere is a better aim than the slang of one city.

**Words that look the same.** The longest list of real mistakes came from single words without a sentence: "hurl" (throw, or throw up), "rent" (what is paid, or what is asked), "crook", "count" (number, or nobleman), "power". Give the translator the place a label stands in, or they will guess.

**Hear the actor.** Where a line was recorded, the recording is a second witness: the Spanish text says "armería" where the actor says "fábrica de armas", which is right, and four Italian texts are older than what is spoken.

**Read the official translations side by side.** They solve the same joke five times. The French changes the picture freely and is usually the funniest, the German is dry, the Spanish (from Spain, not Latin America) often keeps the sense and drops the joke. A line that differs in all five is a line whose English is ambiguous: look at the scene before translating it. **[guess]**

**Tone.** Translate the feeling, not the wording. Idioms and puns hardly ever survive, so write a plain line in their place. A missing line does no harm if the game can pick another, so give the translator a way to leave one out. A child should talk like a child and to nobody formally. Money as the game writes it: `$100` in German and Korean, `100$` in Polish, mostly `100 $` in Italian; French has `$100` five times out of six, and Spanish uses `$100` and `100 $` about equally, so neither looks wrong there. **[source]**

**A way of working that held up**

1. Number the English lines and keep each language in a file of its own with the same numbers. A changed English line then drops its translations by itself, and nothing old is shown under new meaning.
2. Hand the translator the situation as well: who speaks, how old, about what. "Fired" alone is a dismissal, a gun or a kiln.
3. Have the result read by somebody who has not seen the English. That is when stiff lines show.
4. Let a script check what a script can check: numbers and order, filled-in words that appeared or went missing, letters the game's fonts may lack, lines that are too long, two lines that came out alike.
5. Say openly that a translation is a machine's, and how to send in a better line.

**Let players put their own lines in.** This mod reads `.txt` files from `AppData/megamod/Translations/<GetLanguage()>/` (`T4OwnWords` in `mod/ui4k.lua`): pairs of lines, the old one as shown or in English and then the new one, an empty line between pairs. Each file's `T` asks it before showing a text, and `citizens-src/engine.lua` puts the lines into the citizens' tables once. A replacement that asks for a `{word}` the old line does not have is dropped, so a slip cannot put braces on the screen. The engine can't read a zip, so it has to be unpacked.

---

## Writing in the game's voice

For anyone who adds text to the game or translates it: news, tasks, building descriptions, citizens' thoughts. The numbers were counted over the 8,041 English texts of six words and more. **[measured]** The rest is a reading of them, checked against what players and reviewers praise. **[guess]** The example lines were made up for this guide and are not in the game.

### What the game laughs at

Tropico makes slapstick of power and money, and it keeps noticing its own ironies. The same few arrangements come back with a new face every time, and recognizing them is half the fun:

- The public purse is empty while the private account in Switzerland is doing well.
- The aid is a loan, the loan comes with an adviser, and the adviser comes with a bill.
- The strike hurts the economy. The wage that caused it never hurt anybody important.
- Safety in the mine is too expensive, but a statue is an investment.
- The poor are blamed for being poor by the people who set the wages.
- Everybody is equal before the law except the Palace, which wrote it.
- The election is free, and so is the rum.

So before you write a line, ask who does the work here, who gets the money, and what the powerful call it. A joke that shows one of these arrangements will feel like Tropico even if it is only a mild one. A joke about nothing in particular won't, however clever it is.

### How a line is built

- **The nice word stands right beside the plain fact**, and both are said with a straight face. "The mine is perfectly safe, Presidente. None of the owners has ever been hurt in it."
- **The last words are the joke, and nothing comes after them.** An official sentence runs along nicely until it trips over the truth. If you feel like adding one more sentence, the line was finished before it.
- **The speaker doesn't know it's funny.** They believe every word, so there is no wink, no "of course" and no explaining. "The strike costs us twice as much as the raise they want, Presidente, but if we gave them the raise, they would have it."
- **Say who does it.** Somebody fires the workers, somebody raises the rent. "Wages were adjusted" only works when the hiding is the joke, as in a palace speech.
- **Big words for small things, small words for big things.** A new broom gets a ceremony, and an invasion is a misunderstanding.
- **Hint first when it matters.** During a disaster, or in a task, the player needs to know what to do before anything is funny. Goals, rewards and effects stay completely plain: "Build 3 farms."
- **Length.** The middle sentence in the game has 10 words, one in six has five or fewer, and one in twelve has more than twenty. **[measured]** It is the mix that makes it sound alive.
- **Joined thoughts.** People say because, so, but, until, while and who. Use them, and then leave a short sentence alone after a long one, since that is where it hits.
- An exclamation mark appears in one text out of four and a question in one out of eleven. **[measured]** Penultimo shouts more than anybody, and the UN not at all.

### How the jokes are put together

The game comes back to the same constructions again and again. Before you translate a joke or rewrite it, say which one it is, since that tells you what has to survive. A line can use two. A plain line uses none, so don't give it one. When you write new lines, take a different construction from the one you used last. **[guess]**

| Construction | What makes it funny | A made-up example | What breaks it |
|---|---|---|---|
| Wriggling where a vow belongs | the speaker turns slippery about the one thing they should swear to without a second's thought | "The elections will be free, Presidente, within reason." | making the promise firm, or dropping the little hedge |
| The slip and the repair | the true word gets out and a nicer one is hurried in after it | "The new prison, I mean the new guest house, is nearly full." | a repair that is as rude as the slip |
| Optional, or else | a friendly offer with the threat tucked in | "The parade is voluntary, and we'll be writing down who volunteers." | a threatening tone. It stays polite to the end |
| Bad news filed as a reward | something cruel is announced like a prize or a staff benefit | "Injured workers get the rest of the day off, unpaid." | any sign that the speaker finds it cruel |
| The sales pitch | a shop's voice selling what no shop should sell | "Order your election today and get a second term free." | calm, ordinary wording |
| Ceremony for a trifle | grave official words for a small or silly matter | "A national emergency, Presidente. The Palace is out of olives." | a casual voice |
| A shrug for a disaster | something huge is mentioned like a leaking tap | "The volcano is doing that thing again." | alarm words |
| Comfort that makes it worse | the cheering fact is the worst part | "Hardly anybody saw the statue fall, only the people at the parade." | softening the second half |
| Saying the quiet part | the arrangement everybody hides is explained cheerfully, as good advice | "The way to get rich is to own the place where other people work." | disapproval, from the speaker or the writer |
| The aside that gives them away | a small extra clause shows who is really being served | "I picked the finest builder on the island, and my cousin agrees." | stressing the clause. It goes by quickly |
| Denying what nobody asked | the speaker clears themselves before anybody has accused them | "The money is still missing, and it's certainly not under my bed." | having somebody accuse them first |
| Too exact | a precise figure for something nobody could measure | "Morale is up 3%, mostly in my office." | rounding the figure |
| Taken at their word | a figure of speech or a law is carried out to the letter | "You asked for a clean sweep, so I've bought four hundred brooms." | a saying your language doesn't have. Find one of its own |
| The circle | the cure feeds the trouble, or the reason is the thing it explains | "We need more police to guard the money we're saving for more police." | cutting one side of the circle |
| A wink past the story | the game talks about itself, or borrows a film, a song or a catchphrase | "Press any key to continue the revolution." | a reference your readers don't know |
| Play on a word | two meanings, or one word bent into another | | carrying the words over. Build a new one, or write a plain line |

The first row is worth a longer look, because it is easy to lose. A loyal aide asked whether speech is free should say yes before the question is finished. When he says it is more or less free, the whole joke is in those three words, and a translator who tidies them into "absolutely" has removed it.

### What each person on the island is vain about

A line is right when you can tell who says it with the name covered. Play the vanity of the person and never the nation they come from.

| Who | What they are proud of |
|---|---|
| Penultimo | being close to you. He flatters, he is afraid, and he believes his own news |
| Lopez (Capitalists) | being rich, which he takes for a skill |
| Vasquez (Communists) | the coming revolution, with minutes and a seating plan. When children are hungry, he is simply right |
| Rodriguez (Militarists) | order. He reports, he doesn't chat |
| Esteban (Religious) | patience, and a good bottle. The man is funny, the faith isn't |
| Miss Pineapple (Intellectuals) | being the cleverest person in the room, and she is |
| Sunny Flowers (Environmentalists) | seeing through it all. Terrible news in a sunny voice |
| El Diablo (Nationalists) | himself, by name |
| Crane, Sasha, Yu Li, Chuffney, Sallim | their manners. Each has a way of making a threat or a bill sound polite |
| Van Hoof (UN) | procedure |
| Preston (Fruitas) | results, mostly other people's |

**Citizens** are different: they are not vain, they are tired, hungry, in love or late for work. The game's 444 citizens' thoughts have about 11 words, mostly in one sentence. **[measured]** Let them say the thing straight out: "They cut my pay, but they didn't cut my rent." They talk about their own day and never about society.

### Sharp without being mean

The game is from 2011, and some of its jokes about nations, women and natives have not aged well. You can keep all of the bite and leave those out, because the good jokes never needed them. The test is who the laugh is on.

| The laugh is on | So write | And leave |
|---|---|---|
| the office, the idea, the business, the habit | "The ministry has solved unemployment. From now on it is counted once every ten years." | the unemployed being lazy |
| the one who has the power | "The landlord raised the rent because the tenants got a raise. He didn't want them to get used to it." | the poor being dirty, stupid or ungrateful |
| the ambassador's manners | "The loan is a sign of friendship, and the friendship is payable monthly." | accents, food, looks, a whole people |
| the priest's bottle | "The sermon was short, since the wine had arrived." | God, prayer, any religion |
| the paperwork around the cruelty | "The prisoner has been invited to stay another year." | the pain itself, described |

- **Stick to patterns.** Millions of people know a lay-off, a queue, an unpaid wage or a company town. Stay away from real scandals, disasters, trials and living politicians, since a line like that is old in a year and somebody got hurt in it.
- **Where the game itself names a real event or a people,** a translation says it as plainly as the English does. No extra joke, no sharper word, no opinion.
- **No sermon.** The game never tells the player what to think. Words like "exploitation" or "the system" belong to Vasquez, who loves them, and to nobody else. If the arrangement is shown clearly, the player gets there alone.
- **A person's own grief is not a joke.** When a citizen speaks of a dead child or a lost home, the line is short, plain and kind. When the powerful speak of it, irony may bite as hard as it likes (below).
- **El Presidente can be a man or a woman.** Never "he", "she" or "sir".
- When you can't decide between a clever line and a plain one, take the plain one.

### Irony: seeming to mock the one who is hurt

This game is soaked in irony, and it lets you joke about people who are being hurt. The joke is not on them. A smooth voice pretends that the victim is the silly or guilty one, and the pretence is what damns the person doing the harm. The wider the gap between the harm and the calm way it is put, the harder it lands.

- "The miners were careless with our mine again. Twelve of them got in the way of the roof."
- "The evicted families have chosen an outdoor lifestyle, and we respect their decision."
- "Several workers fainted from hunger on company time. We have docked them for it."

**How to write one: start with the bodies.** Biting irony comes out of the contrast, so begin underneath it.

1. Who is getting hurt, and what is happening to them? Say it to yourself in plain words: hungry, locked up, worked until they drop.
2. What would lift that off them? Nobody in the line says it.
3. What does the power call it? Take the official nice word: re-education, relocation, volunteering, a course.
4. Put the two side by side. The speaker holds on to the nice word, and the plain fact slips in.

- "The night classes are free, popular and fenced."
- "Guests of the Re-education Resort report that they have never been thinner or more agreeable."

The player sits in the ruler's chair, so these lines often speak to the player as an accomplice. In translation, use the official euphemism best known in that language (widespread, not one party's or
leader's own), keep the plain fact just as plain, do not reach for the joke everybody has made or a phrase that is in
fashion now, and do not reach for the name of a present-day camp system, which turns a joke about this island into one about a country.

**Be edgy.** A model, and many a careful writer, wants to soften such a line, add a word of sympathy or steer the joke somewhere safe. That takes the side of nobody, and it loses the joke. Edgy is right when it serves the people whose bodies are being harmed.

Check two things. Who's speaking? It should be somebody who does the harm, profits from it or files it. And would the person harmed, reading the line, feel it was on their side? If both hold, keep the whole bite, which means no wink, no outrage and no apology from the speaker, with the harm stated as plainly as the English states it.

### Replacing a joke that will not cross over

- A pun need not survive. What replaces it should be as whimsical as the original, and as far in seriousness from the thing it is set against. A clown beside a clone works because a clone is a grave piece of science and nobody would spend it on a clown.
- You may change the joke's construction, for a reason and only when the new one is well made.
- Do not keep changing to the same easy construction. Players tire of one kind of joke even when each is funny.

### What a language model wants to write, and what this needs

Much of this kind of text is now drafted with a language model, and it pulls in the same directions every time. Hand your assistant this table before it starts, and go through its text with the table afterwards.

| It wants to write | Write this instead |
|---|---|
| short pieces of the same length, side by side: "The roof leaks. The rent is due. Nobody comes." | one thought that hangs together: "The roof leaks, and nobody comes to fix it until the rent is due." |
| "It's not a wage cut, it's an opportunity", where nobody had said it was one | what it is: "They cut our wages." Keep the contrast for a boss who really talks like that |
| three of everything | one or two, or as many as there really are |
| a last sentence with the moral, or the joke told a second time | nothing. Stop at the joke |
| an odd, exact, poetic detail in every line: the clerk's goat, the third button | the ordinary thing everybody knows, and one odd detail in twenty lines |
| feelings given to objects: "the empty chair remembers" | what the person feels, or just the empty chair |
| the long dash as glue | because, so, but, a comma, or a full stop |
| a passive with nobody in it: "jobs were lost" | who did it: "The cannery fired forty people" |
| a new word every time: worker, laborer, employee, hand | the same word for the same thing, above all when it is the name of a button |
| grand words: crucial, unique, a testament to | everyday ones, except in an advertisement by Lopez |
| careful balance: "on the one hand", "both sides", "it depends" | one speaker with one opinion, happily wrong |
| labels from the inside of a program: "as set up", "corrected", "default behavior" | what the player gets: "Same as the original game" |
| everybody equally polite and well spoken | the barker barks, the mumbler mumbles, the child is three |

None of these is wrong once. A dictator may well speak in threes. It is the heap that gives the machine away, so count them over a page and not in a line.

### What the jokes stand on

A lot of the jokes here come down to people's bodies and what is happening to them. That is generally a hard thing to criticize and an easy one to defend when it is done in earnest, so you don't even have to think about sides. Walk past them and look at who is hungry, sick, crowded or locked up, and at what is being said about it.

When you translate, write to what the player is meant to feel, and say it the way the other language would. When in doubt, convey the feeling. A line that confuses or enrages its reader hasn't done that, however accurate its words are.

Don't add what the game doesn't have: no joke about religion, no real government or leader by name, no person or detail you invented, and nothing that happens to recall an atrocity your readers live with. A plain groaner is better than a joke nobody can follow, so check with a reader who sees only the new line and has to say what's funny.

### Checks before a line goes into the game

1. Read it aloud without looking at anything else. Would the person in the picture say it?
2. Cover the last sentence. If nothing is missing, leave it out.
3. Who does the work in this line, who gets the money, and can the player still see it?
4. Who is the laugh on? If it is somebody who can't do anything about it, turn the line round or say it plainly.
5. Is it as short as the texts around it, and does it fit the place?
6. Let somebody else read twenty of them in a row. Repeated shapes only show in a row.

---

## Restarting, saving and loading from a script

- `OpenAddress(path)` runs whatever Windows would run for it, so a script can start a local program such as a `.cmd` file. `ConvertToOSPath` turns a game path into the Windows one. **[measured, silent]**
- `ExecuteSaveGame(name, shown_name)` saves, and `OnMsg.Postsave` says it's done. `_G.quit()` closes the game. **[measured, silent]**
- `ExecuteLoadGame(save_folder_path .. "/" .. name)` is silently dropped before the main menu is there, so wait for `GetDialog("MainMenuWizard")`. The script files are loaded twice at a start and the first set of threads is deleted, so a note left for the next start must be read and removed at the moment of loading, not when the file is read in. **[measured, silent]**
- `pcall` round a function that sleeps fails with "attempt to yield across metamethod/C-call boundary". **[measured]**

## The social network parts

The Twitter and Facebook buttons are the classes `TropicoTwitter...`/`TropicoFacebook...` (`TropicoFacebookTwitterButton`, `TropicoFacebookButton`), the settings are on the Online tab of `OptionsTropico4` (`idFacebook`, `idTwitter` and their neighbors, and nothing else on that tab), `AccountStorage.Online.HideFacebookTwitter` is the game's own switch, and the edict is `EdictBanSocialNetworks` with its announcement "Exp Ban Social Networks". **[source]**

## Saved games

- **To save a table of your own**: `GlobalVar("g_MyData", {})` while loading. It starts fresh on each new map, is saved and loaded, and comes back identical. **[measured, silent]**
- **Loading a save made without your mod does not clear your table.** The numbers of the city played before would stay. Clear them in `OnMsg.PersistLoad(data)` when `data.g_MyData` is nil. **[measured, silent]**
- **A save with your table loads fine without your mod,** with no error. **[measured, silent]**
- **What the game's own systems remember stays in the save.** Price modifiers and `GameSettings.GodMode` set by a mod were still there when the same save was loaded without the mod. A held sky came back too, seen only with the mod loaded. Offer a way to put things back before your mod is removed. **[measured, silent]**
- **Do not leave a thread of your own waiting in a save.** Game-time threads are saved in mid-step, and without your file there is nothing to go on with. **[guess]**
- **Class numbers aren't saved,** so set them at each load. **[measured, silent]**
- **The file**: a `.sav` is a zlib wrapper around an `.hpk` archive with `data.lua` (what the load screen shows), `gamestate_state` (the city, 25 to 36 MB when large), the camera, the mission, the grass and a screenshot. The load screen *runs* `data.lua` just to list the save, so be careful with saves from strangers. **[measured]**
- **A save asks for the DLC of whoever made it**: `required_dlcs` in its `data.lua` lists every DLC installed at the time, used or not (`Game/UI/uiSaveGameDlg.lua:382`), and the load screen refuses without them. To share a city widely, make it in a game with as little DLC as possible. **[source]**
- **A script can save**: `ExecuteSaveGame("name.sav", "Name in the list")` (`Game/UI/uiSaveGameDlg.lua:355`). It returns at once and works in a thread of its own, and the messages `Presave` and `Postsave` (with true or false) come before and after. The slot is overwritten without a question. **[source]**
- **The camera is saved too**, so a save is the best way to show somebody a place. **[measured]**
- **That goes for the camera your mod is using.** With `cameraMax` active when the save is written, the city loads with `cameraMax` active, also in a game without your mod: the view stands still and no key moves it. In `OnMsg.Presave` call `cameraRTS.Activate()` and `cameraRTS.SetCamera(eye, look, 0)`, and go back to yours in `OnMsg.Postsave`. The "Saving" screen hides the change. What is written is which camera is on, and the view that was drawn last, so the city then loads over that place, with the usual camera at its lowest (8 m). An ordinary save does not come back to the centimeter either: the view was 46 m farther back. **[measured]**
- **What is taken off the map in `Presave` stays out of the save**, and `Postsave` comes whatever became of it (`ExecuteSaveGame` is the only place that writes a save, and a second try after an error runs between the two as well). There is no need to wrap `savegame.StartWriteGameState`. **[source, measured]**
- **Some lines are saved as finished words, in the language of the copy that made the save.** The plus and minus lines of avatar traits and edicts, under Foreign and Factions in the almanac, are translated first and then stored (`InsertToQ`, `Game/CharacterTraits.lua:29`). Open a save from a Russian copy in an English game and those lines are rows of question marks. The `id` beside each line (`ElectedAsCapitalist`, `SocialSecurity`) is kept, so the words can be made again after a load (`fix_saved_lines` in `mod/ui4k.lua` does it). Investors' contracts and old notification texts are stored as finished words too. **[measured, silent]**
- **The almanac's last page of each tab is saved** (`UIPlayer.ui_cache.last_almanac_pages`), so a new page that opens "by default" does not open in an older save unless you set that tab's entry to `false` after the load. **[measured, silent]**
- **Saves from versions 1.00 and 1.05 are offered** in 1.06, and a 1.05 save loaded and ran. **[measured]**

---

## Citizens

- **Useful fields**: `home`, `workplace`, `salary`, `education`, `spouse`, `parent`, `children`, `birth_year`, `origin`, `happiness[kind]`, `meals`, `evicted_time`, `fired_time`, `prison`, `criminal`, `courage`, `intelligence`, `leadership`, `is_child`. **[source]**
- **Eleven satisfactions**: FoodQuality, Housing, Religion, Entertainment, HealthCare, JobSatisfaction, CrimeSafety, Environment, Liberty, Respect, Cosset (luxury). Each person weighs them differently, by chance, from birth (`Game/Classes/Needs.lua:586`). **[source]**
- **Good news travels faster than bad.** Each update moves a satisfaction two thirds of the way up to a better value, but only one third of the way down to a worse one (`Game/Classes/Needs.lua:2961`). Respect is the exception and is set directly. **[source]**
- **What sends people to the doctor**: age above all. The health need runs down about three times as fast at 60 as at 20 (`NeedsDegenerations.Health` in `Game/Classes/Needs.lua`), clean water near the home slows it, and a few leader traits and building modes change it for everybody. **Pollution and a person's job do not.** Pollution is taken off the beauty of a place (`Game/AreaEffects.lua`), so it makes people unhappier with their surroundings at home and at work and never sicker. **[source]**
- **What changes how long a person lives**: a clinic's mode, the supermarket's junk or healthy food, and time in the dungeon (`die_age`). No job or place shortens a life. **[source]**
- **The rent rule**: a household's pay must be at least three times the rent, unless housing is free by edict and the home is not private. Army bases take only soldiers' households. **[source]** (`Game/Classes/Needs.lua:2420`)
- **Safety** is the average of the place where they live and the place where they work (`Game/Classes/Needs.lua:3086`). **[source]**
- **Sorting people by where they live**: `GetAreaEffect("Safety", pos)` and `GetAreaEffect("Pollution", pos)` at the home's position are enough. Do not fix the limits in advance: in one big saved city safety was 60 or more for everybody, and pollution 5 or more for 96%, so a list can come out empty or full. **[measured, silent]**
- **The biggest trap: people are replaced.** When someone changes class (new kind of job, turning criminal, growing up), `CloneInNewClass` makes a **new object** and deletes the old one. Fields the game does not know about are lost. Listen for `Msg("CitizenCloned", old, new)`, or follow `old.cloned_in`. **[measured, silent]**
- **Growing up** happens between 13 and 18 by chance. Only orphans keep the family home. **[source]**
- **Death**: `GoDie(reason, thought)`. Causes with "(health care)" in the name and "Malnutrition" are the ones a player could have prevented. **[source]** (`Game/Classes/Needs.lua:80`)
- **Events to listen to**: `CitizenDone` (gone, for whatever reason), `CitizenCloned`, `WorkerFired`. Every household move passes through `SetHouseholdHome`, every job change through `SetWorkplace`. **[source]**
- **Thoughts**: the last 8 are kept as short ids, and turned into words only for display. There are 196 ids and 456 texts, and a person always gets the same text for the same id, picked by birth date. **[source]**
- **Keeping more than 8**: `Unit.MaxThoughtsLog = 40` works (the ring is per person and saved). A save's ring of 8 that has wrapped part way must be laid out oldest first before it is read as a ring of 40. **[measured]**
- **Same-sex couples**: one person in five is marked `is_gay` at birth (`Game/Classes/Needs.lua:580`). Without the Same-Sex Marriages edict they never look for a spouse. With it, the search checks the spouse's sex but not whether the other is gay, so gay and straight people get married to each other (`Needs.lua:2738-2746`). The mod's Game bug fixes refuses such a pair in `Citizen:SpouseValue`, which is asked of the seeker with each one considered (measured: 300 new marriages, none across; 121 with the fix off). Same-sex couples have no births and share any children either already had. The figure is set in `Citizen:Init` (the live compiled file has the same 20). Children, immigrants and a new island's first people all pass through it, so wrapping `Init` at `OnMsg.ClassesGenerate` changes it; a change of class copies the old value afterwards. Tourists are separate: with the edict, one tourist pair in twenty (`Game/Classes/Units/Tourist.lua:1208`). **[source]**
- **One place hears everything**: every event in a person's life passes through `Unit:LogThought(id)` (`Game/Classes/Units/Unit.lua:721`): meals, visits, a closed door, robbery, arrest, a pay change, a birth, a death in the family. It never sleeps, so a wrapper is safe in a saved game. The log itself drops an id that equals the last one, but a wrapper still hears the repeat. A wrapper with a small table per person cost 1.6 microseconds an event, and a monthly look at 1,173 people was too short to measure. **[measured, silent]**
- **Follow a person for life**: wrap `LogThought`, and move your record in `OnMsg.CitizenCloned(old, new)`, which is sent before the new object logs its first event. Eight years, a save and a load kept every record. **[measured, silent]**
- **Which place they went to**: `Citizen:FindService(need)` (`Game/Classes/Needs.lua:2220`) returns the building just before the visit is logged. **[source]**
- **How much a person does**: only a handful of things a month (food and rest about every 7 seconds of game time, the other needs every 11 to 32; a month is 45). So "three days in a row" doesn't exist here, but three times in a row does. **[source]**
- **"Not unemployed" is not "has a job".** `Unemployed` is a class, and people also leave it for school, motherhood (`Mother`), retirement and crime. Of 87 people who left it in 49 months, 13 had found a job, 32 were at school, 30 were expecting a child and 12 had turned to crime. Ask for `workplace`, and leave out students. **[measured, silent]**
- **A stuck flag to beware of**: a save made during a disaster can keep that disaster's "active" entry for good. Believe it only if you also heard `OnMsg.DisasterStart` this session. **[measured, silent]**

---

## Police and criminals

The whole life of a robbery is in `Game/Classes/Units/Criminal.lua` and `Policeman.lua`. **[source]** unless marked.

- **Who turns**: adults under 50 with some courage, no job, not pregnant, not bribed, and no Police State edict (`Citizen:CanBecomeCriminal`, `Game/Classes/Needs.lua:1688`).
- **How often**: from the fourth year on, once a year, two draws among those people, as long as fewer than 4% of citizens are criminals (`Game/Classes/Needs.lua:3608`). So without a mod or a mission, everyone who turns to crime was out of work.
- **The odds look upside down**: a drawn person stays out of crime if `AsyncRand(200) < (100 - CrimeSafety) + Liberty`. So the safer a person feels, the likelier they are to turn (`Game/Classes/Needs.lua:1709`). This mod's Game bug fixes roll it the right way round.
- **The robbery**: a victim within 30 m. Police within 160 m are sent after the robber, and every other citizen in that circle loses 10 points of safety for a year. One victim in ten dies.
- **During a rebel attack or uprising** the police ignore robbers (the check on `g_Conflict`).
- **The encounter** (an officer within 20 m who can see the robber): 25% escape, 25% shootout, 50% arrest. Inside 7 m it is always an arrest.
- **The arrest**: `Policeman:DoArrest(person)` orders the person to wait (`AwaitArrest`, defined on `Needs`, the class above `Citizen`), walks up, and needs a free cell. Without a cell the arrest stops there. Check `GetPrisonCell(person)` first.
- **The sentence** is the working mode's `param1` in years, read on the day the person arrives (`Citizen:AddToPrison`, `Game/Classes/Needs.lua:1833`). The same number is the mode's profit or respect bonus. So Convict Labor is 3 years ($3 a month), Reeducation is **20 years** (+20 respect), a dungeon 3, and a labor camp is for life. The edict's text says 5 years, and this mod's Game bug fixes rewrite it. The three years were served in a test: released 41 to 43 months after the arrest, the walk there included. **[measured, silent]** for the 3 years.
- **`person.prison` is set at the arrest**, not at the door, and the walk can take months. Who is really inside: the building's `customers`. **[measured, silent]**
- **Cells need guards**: a prison's `max_customers` follows the number of workers present, and is 0 without them (`ServiceWorkplace:RecalcMaxCustomers`).
- **Prisoners appear nowhere in the almanac**, only criminals at large do.
- **`Policeman:Shootout(person)`** walks to within 25 m and fires once. Unused by the game, works when ordered. **[measured, silent]** It gives no cause of death, so the robber is recorded as dying of something ordinary, such as a stroke. Wrap `Citizen:GetDieReason` (`Game/Classes/Needs.lua:1234`) to name the cause yourself. **[measured, silent]**
- **`StartShootout`** in `Game/Conflict.lua:369` is the other one: a small battle that the criminal can win.

---

## Buildings, jobs and power

- **One building, two files**: numbers in `Game/Classes/Buildings/<Name>.lua`, behaviour in `<Name>Impl.lua`. **[source]**
- **Upkeep** = the class's number x (100 + modifiers for this building + its class + its category) percent, never below 0 (`Game/Classes/Buildings/Building.lua:832`). **[source]**
- **Price** = the class's number x a percentage with a floor of 10. Beauty objects ignore the general discount. `FreeBuildings` is a counter of gifts, used by missions (`Game/build_process.lua:1`). **[source]**
- **Work left on a building site** is fixed when the site is made (`Game/Classes/Construct.lua:274`), so changing it later does nothing for sites already there. **[source]**
- **Where a building may stand** (`building_construction:CanPlace`, `Game/construction.lua:1183`): not on roads, not touching anything solid, ground that can be flattened. "Flat enough" goes by `const.PlaceMaxHeightDiversion` (300) or, for some classes, `const.PlaceMaxHeightDiversionPer[class]` (500 or 600, `Game/core/GameConst.lua:280`). The program accepts a spot when highest ground - 2 x that number <= lowest ground, so the real allowance is twice the number: 6 m for most buildings, 12 m for the largest (100 units are 1 m). The mouse moves a building in steps of `snap_grid` 300 and turns it by `rotation_step` 15 degrees, 45 for small ones (`Game/construction.lua:146`). **[source]**
- **Who asks whether a spot is flat**: `GetPlaceZFlattening`, inside the program. It looks up `const.PlaceMaxHeightDiversionPer.<class>` by running a line of Lua at every single question, so a script can raise the limit for one question and put it back. Whether it also reads `const.PlaceMaxHeightDiversion` anew isn't known, so write into the `Per` table. `TerrainFlatten` reads `PlaceBlurRadiusPer` the same way. **[source: the program's machine code; measured, silent]**
- **The player's building tool is one object**, the global `construction` (`user_activated = true`, class table `building_construction`). Missions, shacks and `CanPlace` make their own. A function or number put straight into `construction` therefore changes the player's tool and nothing else. **[source]**
- **Jobs**: the global table `Jobs` has places, vacancies and pay for each level of schooling and each sex. All changes pass through `Workplace:UpdateJobs`, except in ministries, whose version returns early, so their places never reach the table (`Game/Classes/Buildings/MinistryImpl.lua:149`). **[source]**
- **How good a job is** = the class's number + 3 x (pay - the Caribbean average) + modifiers. **[source]**
- **Counting jobs created and lost**: compare each workplace's places once a month and add up the differences. Created minus lost matched the change in the game's own total (`GetJobsCount`, `Game/Classes/Buildings/Workplace.lua:58`) in 29 months of 29. `SetMaxWorkers`, and so every opening and closing, goes through `UpdateJobs`. Ministries stay out of both. **[measured, silent]**
- **Homeless count**: one for each household in a shack, plus everyone with no home at all. It is not a count of people. **[source]** (`Game/Classes/Buildings/Home.lua:302`)
- **Wind turbine**: 10 MW at sea level, up to 40 on the highest ground of the map (`Game/Classes/Buildings/Power.lua:558`). Multiplying the answer of `GetProducedPower` works: 10, 15, 20 and 30 at the shore and 40, 60, 80 and 120 on the highest ground, at 100, 150, 200 and 300%. Call `PowerControl:CheckNewResources()` afterwards, so that buildings waiting for power are looked at again. **[measured, silent]** The solar, power and nuclear plants have the same function.

---

### The color of a building

- **Every object has a tint**: `SetColorModifier(RGB(r, g, b))`, 100, 100, 100 leaves the picture as painted, 115 is a little more of that color. It covers the whole building, windows and roof too, so 10 to 20 off is plaster and 40 is a toy. The attached parts have tints of their own: go through `GetNumAttaches` and `GetAttach`, and leave cars, people and particles out. **[measured, silent]**
- Watch out, because `GetColorModifier()` gives a color whose fourth part is 0 and `RGB()` makes one with 255, so the two are never equal. Compare with `RGBA(r, g, b, 0)`. **[measured, silent]**
- **`Colorizable`** (`Game/Classes/Colorizable.lua`) keeps the tint to go back to in `default_color` while something is marked under the mouse. A building that is torn down is darkened with the same tint. A save keeps all of them. **[source]**

### The shapes of a building

- `Packs/entities.dat` holds, for every entity, a row of surfaces: a count, that many triangles of 37 bytes (a kind byte and nine int32: three corners), a 4-byte hash, then the next surface. In Lua they are `EntitySurfaces.*`, read with `GetSurfacesAsBoxes(object:GetEntity(), object:GetState(), EntitySurfaces.ScafHeight)`, which returns the corner points of the boxes. The surface at slot 4 is the ground plate that people cannot cross, 7 and 8 are the footprint, 16 (`ScafHeight`) the boxes the scaffolding is built around. **[measured]**
- The scaffolding boxes are the best rough picture of a building's walls that a script can get: few, upright, and close to the real outline. Shacks, the Red Cross camp and the colonial fort have none. **[measured]**
- Tenements, apartments and condominiums are placeholders: the class has no shape of its own, the object placed takes the entity of one of its looks, `Apartment_01` and so on. Ask the object, not the class. **[measured]**
- **People inside a building are simply gone.** They are taken into it (`SetHolder`) and drawn nowhere. In others they are visitors on the grounds and stay visible: attractions, farms, mines, docks. That difference is the best answer to "may a player walk in here?". **[source]** A dock is the exception: `GetWalkableZ` gives the height of the land under it and knows nothing of the deck, so a walker ends up below the planks. **[measured, silent]**

---

## The modifier system

`Game/Modifier.lua` is 170 lines and the best-value file in the game: edicts, traits, building modes and disasters all go through it. **[source]** unless marked.

- `SetModifier(value, what, target, source)`. `value` 0 takes it away. `target` is a class name, a category, an id, one object, or `""` for everything, depending on what the reader of that modifier asks for.
- `source` is your name for it. Use your own, or you will overwrite an edict's.
- Most values are a **change in percent**. Some are plain **amounts**: Happiness, JobQuality, FactionRespect, Relationship, Chance, CrimeSafety, Migration, BaseHousingQuality, BaseServiceQuality and others, listed at `Game/Modifier.lua:3`.
- Changes from all sources are added together. "Free" needs far less than -100, or somebody else's surcharge brings the price back.
- The names in use include Upkeep, MoneyCost, BlueprintCost, EdictCost, ExportCost, ImportCost, Pollution, Production, JobQuality, ServiceQuality, HousingQuality, TourismRating, WorkTime, ConstructionPoints, Liberty, Safety, NeedDegeneration. To see where one is read, search for `"Name"` together with `GetModifier` or `ApplyModifiers`.
- **Do not mix** `SetModifier` and `SetModifierWithTimeLimit` for the same target and source. The authors warn about it at `Game/Modifier.lua:61`: one cancels the other.
- They are saved with the city and stay there without your mod. **[measured, silent]**
- `GetMoneyCost("WindTurbine", UIPlayer)` tells you the price as it stands now, handy for checking. **[measured, silent]**

---

## Roads and traffic

### Building roads

- The tool is the table `road_construction`. Local helpers such as `SnapVectorAngular` and `PlaceRoadErrors` cannot be reached from outside, so replace or wrap whole `road_construction.*` functions. **[source]**
- A road piece is a curve with four control points, cut to about 50 m, and a junction has at most four arms. **[source]**
- **Hold Shift** to draw freely, without the 45 degree steps. It is already in the stock game. **[measured, silent]**
- **Why a road is refused**, in order (`Game/construction_roads.lua:1435`): shorter than 14 m; another road within 11 m or a junction within 17 m; too sharp a curve; something in the way; the ground. **[source]**
- A drag can never cross an existing road, because any centre line within 11 m blocks it. **[source]**
- The slope limits work on the ground as the game will smooth it, not as it is. Within the stock limits a road can climb 46% from end to end. **[measured]**
- **Never call `GetCurvature` on a very short piece** (under about 14 m): it divides by zero in the exe and the game is gone. Check the length first, as the game does. **[measured]**

### Driving

- **Drive or walk**: a car is taken when it saves more than 50 m of walking, measured in straight lines (`UseCarThreshold`, `Game/Classes/Transport.lua:3`). **[source]**
- **The garage** is the nearest working one, with a surcharge for its queue. Where the trip is going plays no part. Above a load of 16 a garage is skipped. **[source]**
- **The route** is always the shortest, and the engine works it out once per trip. **[source]**
- **One lane each way, no overtaking.** A car looks ahead, and if it may not move it waits 1.3 s and looks again. After 20 s standing (5 s for an empty car) it is **deleted** and the driver walks (`Game/Classes/Units/Cars.lua:502`). That is why cars vanish in front of you in a jam. **[measured]**
- **Cars drive into a junction without looking at the way out**, which is how a jam locks up a crossing. **[source]**
- **A third of all drives are empty cars** going back to a garage after dropping someone at the roadside. **[measured, silent]**
- **What a queue waits for** in a jammed city: 56% crossing traffic, 29% just closing up, 8% a car inside the junction, 4% somebody getting out. **[measured, silent]**
- **Trips are slower than they look**: walking is 1.1 m/s, and a car trip takes about 150 s door to door whether it is 230 m or 800 m, half of it on foot. **[measured, silent]**
- **A whole shift is one command.** `Citizen:GoWork` takes somebody to work and calls `DoWork` there, so a trucker with a load of corn is still in `GoWork`. Do not read it as "on the way to work". **[measured, silent]**
- **Who drives what for work** is `working_car` in each job's class: `Truck_02` for truckers, builders and garbage collectors, `FireTruck`, `PoliceCar`, `Truck` for soldiers. Bankers, ministers and secret agents have plain cars there. Everybody else gets a car by their pay (`Unit:GetCarClass`). **[source]**
- **A city without private cars** gets less done. One city, 400 seconds of game time, trips finished: 1,527 with cars and six metro stations, 1,342 without private cars, about 820 without them and without a metro (one run each, so take the small difference as rough). **[measured, silent]**
- **How much a trucker carries:** always `ProductionCarryAmount`, 1000 as shipped, which is 10 units. Skill was meant to raise it to twice that (`Teamster:GetCarryAmount`, `Game/Classes/Units/Teamster.lua:122`), but the number is only used for choosing where to go: `LoadGoods` is called without an amount and falls back to the plain 1000 (`Game/Classes/Buildings/ProductionBuilding.lua:584`, `Farm.lua:131`, `DockImpl.lua:448`). Dockworkers do carry more with skill (`Game/Classes/Units/Dockworker.lua:82`). This mod's Game bug fixes wrap `LoadGoods` so that a trucker's skilled amount gets loaded. A trucker prefers a place that fills the truck, then the one with the most goods for the distance, and drives all shift, for a small load too if there is nothing better. **[source]**
- **Bigger trucks change nothing, because trucks are nearly empty.** Eight minutes of game time in each of three saved cities: 1.8, 4.1 and 1.8 units a load, and 0 to 3% of the loads were full. With three times the `ProductionCarryAmount` the first city had as many trucks on the road as before (42 against 41, of about 125 drivers). There are more truckers than goods. **[measured, silent]**
- **The dock sends trucks out with crumbs.** `DockBaseImpl:GetCarryOutput` (`Game/Classes/Buildings/DockImpl.lua:406`) reports everything in store, so the dock looks like a full load and draws truckers from all over. But goods from abroad are booked for one building each, and `LoadGoods` takes only that building's share. In two of the three cities 101 of 126 and 89 of 104 loads came from docks, with 0.3 and 0.8 units each on average; in the third, 7 of 122. `FindBuildingToSupply` picks the building by need and distance and never looks at how much is there for it. **[source; measured, silent]** So if you want fewer trucks, start here and leave the size of the truck alone. **[guess]**
- **A car drives toward its own -x**, 100 cars out of 100 looked at, so its front is the smallest x of `GetEntityBoundingBox` (about -2.8 m for a car, -3.3 m for a truck). `GetVisualPos()` of a car may come without a z. **[measured, silent]**
- **Do not wrap `__ShouldUseCar`.** The distance function calls it too and keeps the answer. Wrap `ShouldUseCar`. **[measured, silent]**
- **Traffic tests are noisy.** Take ten game minutes and treat differences under about 3% as nothing. **[measured, silent]**

---

## Camera

- `cameraRTS` is the normal camera, `cameraMax` the free one. `cameraRTS.GetPosLookAt()` returns where it is and what it looks at; `camera.GetEye()` where the picture is really taken from. **[measured]**
- **Taking the camera for yourself**, as the game's films do (`Game/Classes/Volcano.lua`, `SetCam` and `RestoreCam`): `cameraMax.Activate()`, then `cameraMax.SetCamera(eye, look)` once a frame (`WaitNextFrame()` in a real-time thread), then `cameraRTS.Activate()` and `cameraRTS.SetCamera(eye, look, 0)`. `cameraMax` has no height or tilt limits but cannot look straight down. `LockCamera("reason")` and `UnlockCamera("reason")` stop the player's own movement meanwhile. `hr.NearZ` ("1.5", a text) is how close to the eye things are still drawn, in meters. **[source]** (used by `mod/t4walk.lua`)
- **The films** go through `ReserveInGameCutScene(id)`, `EnterInGameCutScene(id)` and `LeaveInGameCutScene(id)` (`Game/Classes/Disasters.lua:1146`). They hide the interface, hold back popups and set the key mode to "CutScene". `InGameCutscene` holds the id, `InGameCutsceneReserved` says that it is only announced. Both are saved, and a save made during a film goes into film mode again when it is loaded. **[source]**
- **See-through buildings**: `HGE/CameraMakeTransparent.lua` sends one ray from the camera straight up (`IntersectRayWithScafHeight`) and turns what it meets see-through with `SetViewOpacity(view, percent)`. It rests while `cameraRTS` is not the active camera. **[source]**
- **Following somebody smoothly**: `thing:GetVisualPosPrecise(factor)` gives the place where a moving person or car is really drawn, height included, finer than whole centimeters; `GetPos()` jumps from step to step. `cameraMax.SetCamera` takes whole centimeters, and close to the ground that alone makes the picture tremble: `cameraMax.SetCameraPrecise` takes thousandths. Then smooth it yourself, the height more than the rest. **[source]** (`Tropico4.exe`)
- **Roads vanish within a few meters of the eye.** The road shader pulls every road toward the camera so that the ground does not show through (`Shaders/HR/DL_Mesh.fx`: `OUT.pos.z -= 2.0 / max(OUT.pos.w, 0.3)`), and close up that pulls it past the near plane. From the usual height nobody sees it. **[source]** The cure here is a compile switch: the program hands the shader compiler a list of names split by `|`, and a name may bring a value along (`|ROAD|tcMul <text>`), so a word the shader uses anyway can be made to stand for a longer expression, without touching the shader file or its cache rules. The compiler does not expand a macro inside itself, so redefining `max` by means of `max` fails. **[measured]** with the game's `d3dx9_41.dll`, not yet seen in the game.
- **Edge scrolling off**: `hr.CameraRTSDisableMouseScroll = 1`. **[source]**
- `ViewPos(point, distance)` is the simplest way to go somewhere (`HGE/Camera.lua:137`). `ViewObject(object, select)` glides there (`Game/GameLib.lua:609`). **[source]**
- Zoom is worked out from the look-at point: distance x zoom / 1000. On flat ground 7500 puts the eye about 300 m up, 20000 about 825 m. DoroDoro, for scale, is 2,304 m square. **[measured, silent]**
- **A picture from a loaded save in a window that is not in front**: `cameraRTS.SetZoom(z, 0)`, wait 300 ms, `ViewPos(look + point(20000, 20000, 0))`, wait 400 ms, `ViewPos(look)`, wait 400 ms, then take it. **[measured, silent]**
- Lowering `MaxZoom` again pulls the camera in by itself. **[measured, silent]**
- At very high zoom the clouds float below you: `hr.EnableClouds = 0`. **[measured, silent]**
- The far edge of the view is no obstacle, since the game already sets it far beyond any map (`hr.ViewDistanceOverride`). **[measured, silent]**
- **In a window that is not in front** the picture follows the camera only when a script really changes its position. After a map start it can sit at zero and show nothing but blue sky behind a perfect interface. Move the camera away and back. **[measured, silent]**

---

## Light, sky, haze and picture effects

- **A "lightmodel"** is one complete look: sun, sky, fog, clouds, bloom. They are in `Game/data/Lightmodel.lua`: Morning, Day, Clouds, Sunset, Rainy, Night, Drought, Tornado, Hurricane, Volcano and more. **[source]**
- **One light "day" lasts a whole game year** (`Game/Classes/DayNightCycle.lua:1`). Weather and time of day are the same list. **[source]**
- **A saved city brings its own light.** `LightmodelManager.base_lm` is a copy of the look that was on when the city was saved, and after a load the light is mixed from that copy, not from the table in memory. So a mod that changes numbers in the looks changes nothing in a loaded city until the next look comes along. Put the look of the same name back in its place at `OnMsg.LoadGame`. **[source]**
- **Bloom** is on in every look: `pp_bloom_strength`, with `pp_bloom_terrain` for the ground and `pp_bloom_contrast`. No menu offers it. **[source]**
- **Fog at night can't be seen.** The engine's fog does work, but the night's `fog_color` is about as dark as the scene behind it, so more `fog_density` or a nearer `fog_start` changes nothing on the screen, although a red fog color shows at once. **[measured, silent]**
- **Making the nights darker** means turning down `sun_color`, `sky_color`, `sunback_color`, `fog_color`, `fog_second_color`, `hfog_color` and `water_reflection_color` in the looks whose names begin with `Night`. The moon should lose more than the sky does, since the game's night is really a day with a blue sun and hard shadows. Lamps, windows and headlights have light of their own, so they stand out more. Any light you add for a building has to multiply what the night left of its surface, because something added on top, or a curve that lifts the dark parts, lies over black windows and doors like milk. **[source]** (`mod/t4rules.lua`, `shader-src/glow.fx`)
- **The gray night** is one number, `diffuse_desat`: three bytes, 128 is neutral, and "Night" has 210. Less of it gives the colors back and leaves the night as dark. **[source]**
- **Texture sharpness**: `hr.MipmapLodBias`, see [Changes that work but make little difference](#changes-that-work-but-make-little-difference).
- **How a lamp is drawn** (`Shaders/HR/DL_Light.fx`, `DeferredShading.fx`, `DL_Mesh.fx`): the scene is first drawn into two hidden pictures, one of surface direction and depth, one of paint color (with self-illumination in its spare channel). Each lamp is a ball-shaped mesh, two colorless stencil passes and a light pass that reads only direction and depth; the light falls off as (1 - distance/reach) squared, by how squarely the surface faces the lamp, with no shadows. It adds into a light picture of its own, and one full-screen pass multiplies (lamps + sky) by the paint color. That is why lamps can light a dark night properly and a post effect cannot. **[source]** (2026-12-30)
- **Two things the game never uses.** `BoxLight` (`HGE/Classes/Light.lua`) works: a box with one direction. Give it a mask (`SetMask("angle-attn")`, `SetScaleMask(true)`) and one, standing before a block of flats and turned 90 degrees at it, lit the whole front evenly with soft sides. Without a mask it came out as blotchy round spots. **[measured, silent]** Its cost is not measured. `SetSIModulation(1000)` on a building and its attaches was accepted and changed nothing that showed on two buildings. **[measured, silent]** A point lamp inside a building lights its neighbors and leaves its own outer walls dark. **[measured, silent]** A changed light shader is ignored while `Packs/ShaderCache.hpk` holds the compiled one. **[source; not tried]** (2026-12-30)
- **Lamps are possible.** The engine can draw point lights (`PlaceObject("PointLight")`: `SetColor`, `SetIntensity` up to 200, `SetRadius`, `SetShadow(false)`) once `hr.EnableDeferredLight` is 1, though the game itself only does that in the avatar's office. It keeps 150 (`GetMaxLights`), the engine collects up to 200 of those in view and draws the first `hr.MaxLights`, 180 as shipped. That can go up to 200 and no further: the list has 200 places, and lights beyond that are dropped before they are sorted. In the program (exe 1.06) the list is made at `004AF60F` (`push 8980h`, 200 places of 176 bytes), filled with its empty values at `004AF624` (`mov edx, 199`) and closed to further lights at `004B4B1C` (`cmp eax, 200`). All three are four-byte numbers, so they can be raised in place; only the collecting (`004B4890`) and drawing (`004B5910`) code uses the list. Tried with 10,000 places in a test copy: 1,569 lamps, every building of a city of 355, took a frame at 6144x3240 from 12.0 to 14.3 ms zoomed out and from 11.5 to 11.9 ms close up, against 160 lamps. (A test that set `hr.MaxLights` back to 200 by hand showed nothing, because the mod raises it again within a second.) **[measured]** (2026-12-30) They fade out with distance (`Light.fade_distance_min` / `max`). They are objects on the map, so a save would keep them: take them away in `OnMsg.Presave`. A lamp half a meter below the ground lights a wall from its foot and leaves the ground dark. **[source and program]** (used by `mod/t4gfx.lua`)
- **Don't put up many lights while the first pictures after a load are slow.** With the game's ready-made shaders set aside, it builds shaders as it goes and the first pictures take seconds. A night city with about 2,600 lamps and headlights put up then crashed in about one load in four: on the thread named `Particles` (a read of 0xF6 at 0x5B5D5E in the GOG exe, a lookup in data that isn't there yet) or in the clean-up of what is drawn (a read of 0x74 at 0x4DBFA5). A null check in the clean-up only moved the crash to the other place. With the lamps off, 14 loads were clean, and with them held back until 60 pictures in a row had each come within 100 ms, 20 were. **[measured]** `G.wait_for_calm` in `mod/t4gfx.lua` does it.
- **A light mask of your own** works although the game complains: `BoxLight:SetMask("mine")` prints "Unknown texture mine set to BoxLight" and then loads `Textures/LightMasks/mine.tga` all the same (`HGE/Classes/Light.lua`). **[source]**
- **Reading a member an object doesn't have** costs far more than it looks: the game writes "Access of an undefined member" and a stack trace to the log each time. A script that did this for a few hundred gardens and fountains once a second spent a third of every second on it. Test with `obj:HasMember("name")` first.
- **Round pools** come from point lamps a few meters above flat ground. What leaves none: a lamp just under the ground, which lights walls and not the ground (for buildings, the best-looking kind), or, where the ground itself must be lit, lamps that are high (6 m), wide (30 m and more) and faint. A spotlight aimed up at a door made two hard fans on the wall.
- **Lamps don't dim as the camera pulls back.** 1,569 of them in a big city were still lit 1,800 m away, and changing `fade_distance_min` and `fade_distance_max` on the light classes during play, or taking `gofAlwaysRenderable` off each lamp, made no visible difference. **[measured, silent]** (2026-12-30)
- **Lights out of view are skipped by the engine.** 158 lamps in view cost about 216 extra draw commands a frame, the same lamps behind the camera about 18. A lamp hidden behind a building is still drawn. On an RTX 4080 at 3840x2160, 158 lamps came to 0.2 ms of an 8.6 ms frame. **[measured, silent]**
- **Spotlights work too, and the game never uses one:** `PlaceObject("SpotLight")`, with `SetSpotAngle` for the width of the cone. A new one points straight down. Turn it with `SetAxis` and `SetAngle`: for a beam along (fx, fy) the axis is `point(fy * 4, -fx * 4, 0)`, and an angle of 72 to 80 degrees (in minutes, so times 60) gives a headlight. An attached light sits only at the named spots of its parent, and some cars have no "Front" spot, so move it yourself every frame. An angle of 180 degrees (10800 minutes) points it straight up, so 180 plus or minus a lean lights a wall from its foot; `SetRadius(from, to)` takes both ends of its reach. **[measured, silent]**
- **What reads as a building lit from below:** wide, gentle cones (90 degrees) on the ground all round, in a warm gold, with a reach that stops soon after the top. Strong narrow beams from the front gave glare and white patches, and a long reach lit the whole square around a Ferris wheel like daylight. **[measured]** (2026-12-30)
- **Every decoration is a "Landmarks" building**: gardens, fountains, statues, the add-ons' ornaments and the city park. Tell them apart by class (`IsKindOf(obj, "Statues")`, `"Fountains"`, `"Gardens"`), since most are too low for any rule that goes by walls. **[source]** (2026-12-30)
- **Light meets only surfaces that face it.** A beam that starts in front of a car leaves the car dark and looks as if it hung in the air. Started 1.65 m inside the bumper it is wide where it comes out, but it also shines on the hood from within, and it shows. 0.6 m, where the lamps are, is right. The car's own nose stays dark unless it gets a small point light before it. **[measured, silent]**
- **"Night" exists and the cycle never uses it.** It is properly dark, and the town has no lamps. **[measured, silent]**
- **How many lamps a building needs**, worked out here so that it also fits buildings nobody has seen yet: a ring at the foot of each scaffolding box; for anything over 26 m one more ring for every 18 m of height, which is an apartment house; on open ground, even rows with a lamp in every corner. A lamp beside a thin tower must reach past the middle of its box, or the tower stays dark. **[measured, silent]**
- **A night in every day**: an hour of the light day is `DayNightCycle.transition_interval`, 22.5 seconds at normal speed, and that is also how long one sky takes to turn into the next. The next part of the day asks for its look with `DayNightCycleClass:SetLightmodel(look, transition_interval)`; every other caller gives another time, so a wrapper can tell them apart. Leave the sky alone while `#DayNightCycle.forced > 0` (a disaster, a mission, a held sky). If nothing in the game's own lists changes, a city saved at night goes on normally without the mod. **[source; measured, silent]**
- **The game's four kinds of day are not equally long:** 21, 24, 22 and 19 hours (`DaysSpecifications` in `Game/Classes/DayNightCycle.lua`), picked at random, so the sky drifts against the calendar, whose year is 24 of those hours. **[source]**
- **The cycle does not keep how far its day has come.** `day` and `tod` say which part it's in, so note the time of each change yourself. A forced look calls `Enable(false)`, which ends the cycle's thread, and `Enable(true)` starts the present part from its beginning again, less one hour. **[source]**
- **One look turns into the next in the game's time.** In a pause nothing is seen of it: `SetLightmodel(look, 0)` shows it at once. **[measured, silent]**
- **`StartForcedLightmodel` loses its time.** The first call for an id stores it without a name (`time` instead of `time = time`), so the look comes in the default half second whatever was asked. **[source]**
- **Where to put lamps on a building**: see [the shapes of a building](#the-shapes-of-a-building). An airport's runway is in none of the scripts: its middle line is at x = 1340 in the airport's own coordinates (100 to the meter), 14 m wide, from y = -7000 to 7000. **[measured]** in the entity data.
- **The way to the engine**: look, then `LightmodelManager` (mixes layers), then `DoSetLightmodel`, at least ten times a second. Change things in that last step or they are overwritten. **[measured, silent]**
- **`lightmodel:ToBuf()`** gives a fresh table to play with; **`LerpLmBuf(a, b, percent, 100)`** blends one into another. **[measured, silent]**
- **Falling rain is separate** from the rainy look: `DayNightCycle:RainFadeIn(100)` and `RainFadeOut()` (`Game/Classes/DayNightCycle.lua:472`). The rain sound is muted while a sky is held. **[source]**
- **What the rain is made of:** five particle systems that hang on the camera: `RainMist`, `WaterSplashes`, `RainNearLocal`, `RainNear`, `RainMiddle`. `DayNightCycle.rain.control` has one bit for each (1, 2, 4, 8, 16), so 3 is rain without drops. `hr.RainIntensity` makes only the first two and the sound weaker, and the drops are always the same. Lightning comes at 100 only. **[source; measured, silent]**
- **Rain in a pause:** the game places the five layers from a thread on its own clock, and their particles are animated on it too, so in a pause new drops never appear and old ones hang in the air. `SetRealtimeAnim(true)` on a particle object (`ParSystem` has no `SetGameFlags`) makes it run on the real clock, so a menu that pauses the game can still show the rain: place the missing layers yourself with `PlaceParticles` and `AttachToCamera(point(0, 2000, distance))`, set `hr.RainIntensity`, and take them away again when the menu closes, before the game goes on. Code: `G.view` in `t4rules.lua`. **[measured, silent]**
- **Rain of your own:** the engine takes the particle definitions (`Game/Particles`) out of the script once, at the start: it calls `ParticleSystemGetCount`, reads them one by one, and has them emptied (`HGE/Classes/Particles/ParticleSystem.lua`). In a running city `DataInstances.ParticleSystem.RainNear` is nil, so a change there does nothing. Wrap `ParticleSystemGetCount` and add copies under new names, then wrap `PlaceParticles` to give out the copy. In the emitter `max_live_count`, `parts_per_sec` and `alpha` count; in the part "Resize" `start_size_*` is the width of a drop and `start_size2_*` its length. For heavy rain three to five times the drops, 60% of the width, twice the length and twice the alpha look right. Clear `rain.particles[3..5]` in `OnMsg.Presave`, or the save asks for systems that a game without your mod does not have. **[measured, silent]**
- **Softer drops:** the drops are white and already see-through (alpha 60, 80 and 70 of 255 in the three layers), and white still shines at night. Add a `ParticleBehaviorColorize` with the emitter's `bins` to your copy to tint them; a gray-blue (150, 160, 176) reads well at noon and at night, so one copy serves both. Cut the alpha to about 40% on drops you made more opaque, but only to about 70% on the game's own, or they vanish. A few hundred added systems loaded without trouble. **[measured, silent]**
- **Any hour of the day** can be mixed from the six looks: hold the nearest one, blend the numbers of its `ToBuf()` table toward its neighbor and set `sun_height`. The picture of the sky is not mixed: `LightmodelManager` loads it when `base_lm:ToBuf().skybox` changes. **[measured, silent]**
- **Rain without end:** call `RainFadeIn(100)` once and ignore `RainFadeOut`, which the day cycle calls whenever its next hours have no rain, and disasters call when they begin or end. It falls under any look, so for gray clouds you hold "Rainy" with `StartForcedLightmodel`. Lightning stops once the look is another than `rain.thunder_prev_lm`, which is set only when a rain begins: set it to `DayNightCycle.current` when the light has settled. **[source]** The rules of the game never read the rain: no crop grows better in it. **[source]**
- **A rain sound of your own:** the thread sets the volume of `rain.music_channel` ten times a second, to 0 while a sky is held. Play `Sounds/Particles/Rain_1.wav` to `Rain_5.wav` with `PlaySampleAsync(file, "Rain")` and move their volume with `FadeChannelVolume`. The type "Rain" has three channels, thunder included, and is silent in a pause. **[source]**
- **A rain is short:** its look lasts two hours of the day, 45 seconds at normal speed, and the light needs ten of them to change. Lightning needs full rain, so at 8x speed there are three or four real seconds for it. **[source]**
- **Changing the brightness and nothing else:** move `gain`, `sun_color` and `sunback_color` of a `ToBuf()` table and hand it to `LightmodelManager:FadeIn_Editor(buf, 0)`. `LerpLmBuf` toward another look also moves the sun, and every shadow on the island jumps. **[measured, silent]** for the jump, **[source]** for the rest.
- **Lightning** in full rain: a try every 1.2 seconds of game time with a 19% chance of one to three flashes, so at high speed it storms without a break. **[measured, silent]**
- **Picture effects** are a list built in `PP_Rebuild()`. The engine calls it by itself as soon as one of the `hr.EnablePostProc...` switches changes. **[source]** `hr.EnablePostProcLUT` is one of them and nothing reads its value, so flipping it there and back means "build the list again". **[source]** (`Tropico4.exe`, 0x6566B0)
- **Your own picture effect.** Wrap `PP_Rebuild()` and add a stage to `pp_effect.stages`: `{ name =, shader =, pass =, inputs = { "#scene" }, output = "#screen" }`. `shader` is a path that ends in `.fx` (64 KB at most), compiled when it is needed; `#scene` is the picture so far, `#depth` the depth, and any other name is a register from `pp_effect.registers`. The interface is drawn later, on top. **A shader that fails to compile crashes the game** (access violation in the render thread, right after "Cannot compile effect" in the crash report). The engine compiles the whole effect with `d3dx9_41`'s `ID3DXEffectCompiler::CompileEffect`, which fails on code that `D3DXCompileShader` accepts (here: `saturate()` on a value computed only from constants), so check every effect that way before shipping it: `offline/shaders.ps1`, in 32-bit PowerShell. **[measured, silent]** In each pass the engine sets `data` (x, y = size of the output), `tex0` to `tex5`, and `TexParams0` to `TexParams3` (x, y = 1 / size of that input). `SetPostProcPredicate(name, on)` switches a stage that has `predicates = name` without a new list. **[source]** A path in `AppData/` works. **[measured, silent]** Watch out, because a stage without `shader` uses the one of the stage before it, so put yours at the end or replace whole groups.
- **A picture keeps its first contents.** The engine files a texture under its name and never looks at the file again, not after a new effect list and not after `ReloadTexture(name)`. Write the new picture under a second name, switch to it, and give the old one back with `UnloadTexture(name)`. Without that, every new name costs its memory for good (60 of 1024 x 1024: 340 MB). **[measured, silent]**
- **A picture made by a script** can be read by an effect of your own from `AppData/`: write a `.dds` file with `io.open`. This mod painted a light map of a whole city that way and drew it with one effect instead of hundreds of lamps. **[measured, silent]** It's switched off again, for the reason in the next point.
- **A night picture can't be lit again after it has been drawn.** The effect gets 8 bits for each color, so a dark street is a handful of small numbers. Multiplying them up to the brightness of a lamp multiplies the steps between them too: colors turn harsh, textures turn into speckles and the city looks filtered. Adding light instead looks like milk. Use the engine's own lamps, which light the surface before it is rounded. **[measured]** (2026-12-30, on a player's report)
- **The game's own shaders** are readable source in `Packs\boot\persist\Shaders.hpk`, but buildings and ground are drawn from the ready-compiled `Packs\ShaderCache.hpk`. With that file moved aside the game compiles from source (about 200 effects, 6 seconds), and then loose files under `Shaders\` in the game folder or `Packs\boot\persist\Shaders\` are read. **Texture filtering cannot be changed there:** `MaxMipLevel` in a sampler takes effect, `MagFilter = Point` and `MinFilter = Point` do not, whatever `hr.Anisotropy` says, so the program sets the filter itself. **[measured, silent]**
- **Compiled shaders are kept** under a name made from the source file, so give a changed effect a new file name. **[source]**
- **`PostProcSSAOParams`** in a shader: x is `hr.SSAODepthScale`, y is `hr.SSAORadius`, both / 1000, z the look's `pp_ssao_strength` / 100. The game's own shader reads neither x nor y, so `hr.SSAORadius` can carry a number of your own into an effect while the game runs. **[source]**
- **Where ambient shade ends up:** `HR/DL_Light.fx` multiplies the light with 1 minus the green channel of the register whose `id` is `hsao_register`. **[source]**
- **Ambient shade (SSAO)** is complete in the game and switched off (`Game/config/config.lua:124`). `hr.EnablePostProcSSAO = 1` turns it on in a running city: in two pictures of one view in low sun, corners, ledges and the feet of walls came out up to about 20 of 255 darker. It's easy to miss, so compare the pictures by subtracting them. **[measured]** Its strength is part of the look (`pp_ssao_strength`: Morning and Sunset 100, Night 97, Clouds 39, Day and Rainy none), so raise that in the lighting sets for the rest of the day. The number is not limited to 100: the engine divides it by 100 and passes it on (`Tropico4.exe`, 0x4BE00C). The shader (`HR/PostProcSSAO.fx`, `SSAO_Generate_ps2`) multiplies with it and cuts off at black, and it looks no further than about 0.8 of a unit of the map around a point, so a higher number gives darker and slightly wider edges, never a broad shade. By the shader's formula, for a house on open ground at 6144 pixels: 170, 280 and 450 are clearly apart, up to 500 open ground stays clean, at 700 a dirty pattern covers it. **[worked out, not seen in the game]** In play the levels looked the same. **[measured]** A broader shade needs a shader of your own, see "Your own picture effect" above. It darkens sunlight and sky light alike, and the game fades it from one look to the next like every other number in them, so a higher number in Clouds and Rainy makes it grow with the weather. **[source]**
- **Brightness and contrast for the island** are in every look already: `gain` and `gamma`. The shaders draw a color c as `(gain * c) ^ power`, with gain = number / 32 and power = 1 / 2.2 / (number / 255 + 0.5), channel by channel (`GradeColor` and `FinalizeColor` in `HR/Common.fh`; the conversion is in `Tropico4.exe` at 0x4BE1C2). A higher `gamma` number is a brighter picture. `lift` is (number / 255 - 0.502) / 10 and moves the darkest tones. The interface is not touched, and neither is the painted sky. **[source]** Watch out, because `gamma` alone changes no black and no white, while `gain` alone washes out bright walls.
- **Why night shadows are solid black, and how to stop it.** "Night" has a negative `lift`, so every color under `-lift / (1 - lift)` comes out as 0: tree crowns, tree shadows and the ground under them. A floor of the surface's own color above that point (`black + 0.03 * paint`) keeps them dim and textured. Put it on everything and the night loses its contrast, because much of it sits near black, so give it to plants only. A plain share of a leaf's color comes out gray after the grade; `color * color / max(r,g,b)` stays green. A flat minimum also paints every leaf of a dark bush the same tone, because all of them sit under it. For low foliage use a curve on the leaf's own lit color (`diffuse * albedo`) in place of the minimum. Leave the specular out of it: the bushes have flat inner pieces that catch only the moon's shine, and lifting it turns them into gray patches. Delete or rename `AppData/ShaderCache/shaders.<build>.hpk` and its copies when you change a loose shader, or the old compiled ones may be used (see "Compiled shaders are kept" above). **[measured]** for the percentages, not tried for the stale cache (2027-01-01, `tools/groundfade.py`)
- **Telling plants from everything else.** With the usual settings every opaque surface, trees included, is drawn into the G-buffer and lit in one step by `HR/DeferredShading.fx`, so changing `Common.fh` or `StdShading.fh` does nothing to them. Trees, palms, bushes and potted plants are the only things `HR/DL_Mesh.fx` is compiled for with `WIND` (crops: `SUNFACINGSHADING`), also in the `DS` pass, although the file's build list doesn't name that variant. A mark written there into the alpha of the second target (the self-light, 0 for a tree) is read back in `DeferredShading.fx`: the mod writes 2/255 and takes it off again before lighting. The far billboards (`DL_bbobject.fx`) need `ColorWriteEnable1` to include alpha. Bushes and tall trees can't be told apart by height above the ground, since bush leaves reach as high as palm trunks. The height inside the model (`IN.pos.z` in the vertex shader) does it: the ficus bush that covers the island stays under about 1, and the fronds of tall palms start at about 3, in the model's own units. A second mark (3/255 under 2.5) picks out low foliage. To find out which shader draws something, paint each one's color output and take a picture. **[measured]** for `DL_Mesh`, **[source]** for the billboards (2027-01-01)
- **Color strength:** `hr.PostProcDecolorize`, in thousandths, with `SetPostProcPredicate("decolorize", true)`. It is the pause menu's fade to gray (`Game/UI/uiInGameMainMenu.lua:201`): 1000 is gray, 0 nothing, and by the shader's formula a number below 0 gives stronger colors. The interface is drawn afterwards and keeps its own. The anti-aliasing after it reads the blue channel, so it still works. **[source]** Watch out, the menu sets both back when it closes.
- **Gamma for the whole screen, interface included:** `hr.DisplayGamma`, 1000 as shipped, lower is brighter (each step of the table is x ^ (number / 1000)). No menu offers it. The engine passes it to `SetGammaRamp` of Direct3D 9 (0x4C6910), which works in full screen only, and only when the number has changed. `OnMsg.AccountStorageChanged` puts it back to 1000 (`HGE/core/EngineOptions.lua:574`). **[source]** The mod offered it as an option until v7; on the owner's screen it changed nothing to be seen, and it was taken out.
- **Brightness and contrast for the interface alone:** every menu, panel and letter is drawn by `Shaders/HR/UIL.fx` (in `Packs/boot/persist/Shaders.hpk`; passes `p0` and `p1`, `ps_2_0`, colors premultiplied, `SrcBlend = One`). It takes no brightness of any kind, and a script can't put a shader in its place while the game runs: writing is only allowed under `AppData/`, `OverloadFile` returns OK and changes nothing, a pack mounts only onto a folder under `AppData`, and `hr.ReloadShader` with a path there changed nothing on screen. What works: a loose copy of `UIL.fx` (read when `ShaderCache.hpk` is away) whose pixel shader is written in `asm` and reads two numbers from constant register `c31`, and a last step in the picture effects' list (a file in `AppData`, written anew for each value) that sets `c31` with every picture. The `asm` matters: a compiled shader gets a table of constants, and the effect framework then writes over the register. Before the first 3D picture the register is nought, so store the values as changes from the game's own (`tools/groundfade.py`, "interface"; `mod/t4gfx.lua`, `TONE`). **[tested]**
- **The pause menu stops the light:** `LightmodelManager:Stop()` when it opens, `Reset()` when it closes. To show a change of light behind the menu, call `DoSetLightmodel(1, buf, 0)` yourself. **[source]**
- **Light fades by the game's clock.** `SetSceneParam` (exe 1.06.345 at `00681B00`) starts a blend at the game time (`005AF3D0`), and that stands still in a pause. So a change sent with `time` 500 while the game is paused never arrives; with `time` 0 it is there at once. `LightmodelManager` runs in a real-time thread and sends with 500, so an options page that should show its effect has to wrap `DoSetLightmodel` and pass 0. **[source]**
- **What needs a reload:** texture memory (`DTM.VideoMemory`) is read once, when a map starts. Shadows, view distance, ground, anisotropy and ambient shade change in a running city. **[source]**
- **Anti-aliasing** is a filter over the finished picture, Soft or Sharp. No other kind to switch on has turned up. **[measured]**
- **What changes with distance**: trees turn into flat pictures, small things fade, the ground switches to one blurry baked texture, grass fades. Buildings stay as they are. **[measured]**
- **Memory**: a 32-bit program with a 4 GB ceiling. At Ultra on a new island it held 1.2 GB. **[measured]**
- **Injectors** such as ReShade are the outside route to better light. If you go that way, ship a preset and send people to its own site for the program. Not tried here. **[guess]**

---

## The mouse cursor

- It is an ordinary Windows cursor, shown pixel for pixel, so it shrinks as the resolution grows. **[measured]**
- `SetAppMouseCursor(path)`, `SetUIMouseCursor(path)`, `SetWaitMouseCursorFile(path)`. The interface sets it again on every mouse event, so wrap these functions, because calling them once won't stick. **[measured]**
- The arrow is 32 x 32 and the demolish cursors are 35 x 39 (`Game/GameLib.lua:394`). **[measured]**
- The click point comes from `<name>.hotspot.tga`: a black picture with a bright spot. One white pixel gives exactly that pixel. With no such file it's the top left corner. **[measured]**
- Stay at or below 256 pixels, the largest cursor a graphics card draws by itself. **[guess]** for other cards, fine on the one tested.
- A screenshot never shows it. **[measured]**

---

## Almanac and history

- **A page** is a global function `ShowAlmanac<Name>`. Build it with `ShowAlmanacBasePage(id, parent)` and `SetData` (`Game/UI/uiAlmanacBasePage.lua:484`); open it with `Almanac:SetRightPage("Name")`. **[measured, silent]**
- **Watch the memory of tabs**: the almanac stores the last page of each tab in the save (`UIPlayer.ui_cache.last_almanac_pages`). Keep your page's name out of it, or a save remembers a page that is not there without your mod. **[source]**
- **A row that replaces its own page** trips the click handler on the second click. Turn the page from a real-time thread. **[measured, silent]**
- **History**: `UIPlayer:AddHistory(amount, building, type, subtype)`; read it with `GetBalanceValue(year, type, subtype)` or `GetAverageBalanceValue`. `"yearly"` means the last twelve months. A new type must first be added to `HistoryTypes` (`Game/articles.lua:409`). **[source]**
- **A graph's last point is the row's `value1`**, the years before come from `graph_params.fn(year, ...)` (`GetGraphVals`, `Game/UI/uiAlmanacBasePage.lua:471`). The game puts the last twelve months there. Put a count of the year so far there and the line falls to zero every January. **[measured, silent]**
- **"NewMonth" comes at the end of the old month**, not at the start of the new one: the calendar hands it out over the last 16,000 ms (`Game/calendar.lua:78`, a month is 45,000). So `GetYear()` and `GameTime() / MonthLength` in your handler still give the month that is ending, and January has no numbers until its last days. **[measured, silent]**
- **Recorded each month** (`Game/UI/uiAlmanacPages.lua:23`): people, pay, age, each satisfaction, income differences, soldiers, rebels, criminals, vacancies, homeless, factions, treasury, unemployed. **Not recorded**: jobs created and lost. **[source]**
- **Deaths have a cause only when one was handed over.** `GoDie()` without a reason picks one for the person but passes the empty one on to the statistics, so ordinary deaths are counted without a cause (`Game/Classes/Needs.lua:811`). **[source]**

---

## Cheats, score and achievements

- **33 cheats** in `Game/CheatCodes.lua`, each with a name, a description and an action. Typing a code while playing is enough (`Game/terminal.lua:25`). **[source]**
- **There is a finished Cheats window** that a PC player never sees: only a gamepad opens it, with both sticks held for two seconds in the pause menu (`Game/UI/uiInGameMainMenu.lua:111`). `OpenDialog("CheatsList", false, GetInGameInterface())` opens it anywhere, and it works. **[measured, silent]** It shows six cheats a page because `CheatsList:Init` sets `max_cheats_per_page = 6` and the layout has six sets of controls (`idName1` to `idName6`, `Game/UI/uiCheatsList.designer.lua`), not for any deeper reason; `CheatsList.ActivateCheat(your_window, cheat)` does the work for a window of your own, as long as it has `SetPage` and `Close`. **[measured, silent]** The odd order is `#a.id > #b.id`: sorted by the length of the code word (`Game/CheatCodes.lua:447`). **[source]**
- **Two separate marks**: `ActiveCheats` sets the score to 0 and `UIPlayer.has_cheated` stops achievements, and both are saved. **[source]**
- **The score** is asked about in three places: `Game/Mission.lua:63`, `Game/UI/uiVictoryDlg.lua:132` and, for sending in an online challenge, `Game/UI/uiVictoryDlg.lua:312`. **[source]**
- **Your own rules do not count as cheats** unless you say so: only the 33 built-in actions write to `ActiveCheats`. **[source]** Think about fairness where scores are compared with other people's.

---

## Start-up

- **Order**: settings, safe mode check, core, `game/core`, options, graphics start, interface and game, and then the DLC packs and the scripts once more. **[source]**
- **The logos and the title movie** each wait for a click. Calling their own click handler (`PlayLogo`, `PlayIntro`) skips them. Deleting the movie files does not: the game then waits for a click on nothing. **[measured]**
- **Safe mode**: while the game runs there is a file `%APPDATA%\Tropico 4\cvdata._cl`. If the game is killed it stays behind, and the next start resets all video options to the lowest. Close test runs properly, or delete that file. **[measured]**
- **First start**: the desktop resolution is used only on screens smaller than 1920x1200, and anything larger gets 1024x768. **[measured]** (`HGE/core/EngineOptions.lua:82`)
- **The last moment before the window opens**: `game/core` files run before the video options are read or chosen (`EngineOptions.Startup`), and right after that comes `InitRenderEngine()`. There is no message in between, but a file in `game/core` can wrap `InitRenderEngine`: `config.Width`, `config.Height`, `config.IsFullscreen` and `DeveloperStorage.EngineOptions` are all decided by then and can still be changed. That `DeveloperStorage.EngineOptions` is nil while your file loads tells you it is a first start. **[source, run outside the game]**
- **Short freezes in the first minutes** are shaders being built, about 16 ms each. **[measured]** Bursts of frames around 55 ms after that were never explained.

---

## Tropico4.exe, the program file

Tropico4.exe is a 32-bit Direct3D 9 program. In the GOG release its code is readable on disk, and it can already use 4 GB. **[measured]**

- **Letters**: each letter is drawn into a 64 x 64 buffer on the stack with no size check. Six small edits make it 128 x 256, and text up to size 127 is then safe. **[measured]**
- **Roads and the painted mask**: the test makes three checks (outside the map, under water, painted area) before it looks at slope. One edit adds a condition to the third, controlled by an engine variable the game creates and never reads, `const.RoadWidth` (400). Set it to anything else and the mask is skipped for roads. **[measured]**
- **A window without a frame**: the program picks the window's style from one question, real full screen or not, at two places: where it makes the window (0x42D1FA) and where it changes the mode (0x429B16). Letting both read the style from an engine variable makes borderless full screen a matter of a script: 0x10CE0000 is the game's own framed window, 0x90000000 a bare one. `config.Align = "top left"` before `InitRenderEngine()` puts it at 0,0 even with a taskbar there. **[run outside the game, with a stand-in for Windows; not seen on a screen]**
- **Engine variables nobody reads** make good switches between a script and a patched program, since the game still creates them, by name, with a first value: `const.RoadWidth` (400) and `hr.ShowCollisionsRange` (100, at 0x8808DC, set at 0x75E206). **[read in the program]**
- **Shaders above 2 GB**: the program is marked as able to use 4 GB, but it makes shaders with `D3DXCreateEffect` without the flag for large programs (`D3DXFX_LARGEADDRESSAWARE`, 0x20000). So once the lower 2 GB are full, every shader needed for the first time fails with 0x8007000E, a building is not drawn or a lamp crashes the game (0x54BF55). Two bytes set the flag. With it, a shader's values may not be asked for by name, which the game does in one place ("VS", "PS"): that one needs a change too, or loading a city crashes. **[measured, silent]**
- **The text cache size** needs no edit, since a script can set it.
- `patch-exe.ps1` in this repository does these edits, explains each one in its comments, keeps a backup and can undo itself.
- **The same edits can be made in memory.** The game loads a `faultrep.dll` that sits beside `Tropico4.exe` and asks it for one function, `ReportFault`, which gets passed on to Windows' own file. This mod's `patch-dll/` makes the patcher's changes that way, so no file of the game is touched and deleting the DLL takes them out. Setup offers it as part 12, in place of changing the exe (part 10), and it leaves `d3d9.dll`, `dinput8.dll` and `winmm.dll` free for picture and sound mods. **[measured, silent]** on the GOG release
- **Steam's build** (PE time stamp 1369838862, where GOG 1.06 is 1433259298) has its code scrambled in the file, so it can't be patched on disk. It unscrambles itself in memory, and the DLL patches it at the program's first calls to `GetSystemTimeAsFileTime`, `GetStartupInfoA` or `GetCommandLineA`, with its own addresses and expected bytes in `patches_steam.h`. **[source]** The same changes have been played on Steam from a DLL named `d3d9.dll`, and seen there off screen under `faultrep.dll`. If the code is still not as expected two minutes on, or when the program closes before that, the DLL writes where it differs to `exe-patch.log` and stops looking. **[run outside the game, on a stand-in program]** Steam's build also opens a Kalypso launcher before the game. **[measured]**

If you write a patch of your own:

- Find places by their bytes, not by address, and refuse to write unless each pattern matches exactly once. Another build has the same code somewhere else.
- Never share a changed exe. Share the patcher.
- Steam's copy keeps its code scrambled on disk, so a patcher should leave that file alone, say that it doesn't fit and let the rest of the mod work without it, or else make the change in memory as above.
- Have the mod check at start whether the patch is there, and behave safely if not.
- A patch that waits for something must give up after a while and say why in a log, or a player with another build can only report that nothing happens.

---

## Testing without playing

You can test nearly everything without touching the mouse. The tools named here are in this repository. **[measured]**

- **Script the game from inside.** A loose file in `game/core` that waits for `OnMsg.Start`, starts a sandbox map, does things, writes screenshots with `WriteScreenshot("AppData/x.tga")`, prints results and calls `quit()`. `run-test.ps1` and `harness/` do this; each `test-scripts/*.lua` is one test.
- **Off screen**: the window can sit outside the desktop, even at 6144x3240. Set `config.RunUnfocused = 1` and call `ForceRunUnfocused(true)`, or the game stands still when it is not in front; and take back the pause on minimising (`Game/GameLib.lua:1048`). A "hang" with no processor use is usually this.
- **Leave the pointer alone**: replace `terminal.GetMousePos` and `SetMousePos` for the test.
- **Saved cities** are the best test. `ExecuteLoadGame(path)` loads one from script, but put an empty function in place of `ExecuteSaveGame` first, so no autosave can write. `tools/savetest.sh` also guards the profile.
- **Coordinates**: things on roads have no height. Set it from `terrain.GetHeight` before asking `GameToScreen`.
- **Placing a building from script**: `PlaceObject`, `SetFlags(const.gofPermanent)`, `SetAngle`, `SetPos`. `CanPlaceAtPos(class, pos, UIPlayer)` tells you whether and at which angle it fits. It crashed the game once in an early test; from a real-time thread and inside `pcall` it has since placed logging camps and mines in a saved city without trouble. **[measured, silent]** Mines need ore: look for `ResourceMarker` objects of `Type` "Iron", "Gold" or "Bauxite" without a `profiteer` (`Game/Classes/Buildings/MineImpl.lua`).
- **Do not move the building tool thousands of times inside one frame.** That's because every step draws the parking arrows of a garage afresh, and used ones are cleared only between frames, so at about 20,000 the game stops with "Too many GameObjectEx objects created!" and a crash. `WaitNextFrame()` every few tries is enough, and dragging a garage in every frame for 25 seconds did no harm. **[measured, silent]**
- **When a test crashes**, the game writes `%APPDATA%\Tropico 4\crashes\*.crash`, a text file with the whole log up to that moment and the address, and then waits with a window. Watch that folder from the script that starts the game.
- **Reading a crash**: the `.crash` file names the thread that crashed in the last line before "CRASH" (`# 31680, 'Particles'`), and the lines above it are the last things the game did. The `.dmp` beside it gives the address and registers; its stack held no usable return addresses in any of ours. **[measured]**
- **While somebody plays on the same PC.** A second copy of the game can run on a Windows desktop that is never shown (`tools/beside.sh`). Three things stand in the way. The game lets only one copy run, by the name of a mutex, so the test copy's exe needs another name in there (never share that exe). Both would write the same settings, and since the game finds its folder through `USERPROFILE`, give the test copy another one. And while the game on the screen has real full screen, Windows refuses an ordinary Direct3D 9 device to everybody else, but not a Direct3D 9Ex one, so the test copy needs a small `d3d9.dll` that asks for that. **[measured]** With a Direct3D 9Ex device `D3DXCreateTexture...` fails for every managed texture, so the sea turns white while the game tries again about 1,600 times a second, and frames get slower and slower. Have the stand-in turn the managed pool into the default one, and the copy runs like the game does. A shader that will not load there (0x8007000E) is the copy's fault as well: the same files load outside it.
- **Without the game at all**: `tools/minilua.py` is a small Lua 5.1 reader and interpreter in Python with this game's whole-number arithmetic. `check` finds syntax errors and misspelled global names in any script, and `run` runs one. The tests in `offline/` load the game's own `construction.lua` and message window with stand-ins for the engine around them and run mod code against those. It knows no coroutines. It's good for rules, counts and texts, but it says nothing about pictures, paths or saves.
- **After a crash** look in `%LOCALAPPDATA%\CrashDumps`, `%APPDATA%\Tropico 4\crashes`, and the Windows application log. The last session's log may belong to the run before.
- **What a silent run cannot tell you**: how it feels, what the real pointer looks like, sound, and anything a second monitor or another card does. Play it.

### Making a troubled test city

A healthy city doesn't test much, since half its charts are flat lines at zero, so `test-scripts/lib/trouble.lua` puts a saved city through thirteen bad years. Everything in this table bites, and it only uses what a player or the game itself could do. **[measured, silent]**

| You want | Do this |
|---|---|
| more people | `SpawnImmigrant(dock)`, as often as you like; 220 at once is fine |
| places closed, and open again | `workplace:SetMaxWorkers(0)`, later the old number (`Game/Classes/Buildings/Workplace.lua:408`); police, clinics, markets and factories each pull down their own satisfaction |
| crime | `citizen:BecomeCriminal(true)` from a game-time thread (`Game/Classes/Needs.lua:1707`), and `SetModifier(-45, "Safety", "", "you")` followed by `RebuildGrid("Safety")` |
| fear of the government | `UIPlayer:IssueSpecialEdict(citizen, "killorder", true)`, `EdictMartialLaw:Create()`, `SetModifier(-50, "LibertyGlobal", "", "you")` with `RebuildGrid("Liberty")`. Close `Newspaper`, `RadioStation` and `TVStation` too: they add up to far more than 100, so with them open liberty stays at the top |
| rebels | `MakeRebels(n, citizens)` (`Game/Conflict.lua:783`) |
| dirt | `SetModifier(250, "Pollution", "", "you")` and close every `GarbageDump` and `WaterTreatment`, or they hold it down around the homes. The ground follows slowly, a tenth of the way every three months |
| foreign aid | let the treasury fall under $50,000: neither country pays a peso before that (`Game/Classes/ForeignRelationEffects.lua:87`) |
| low or high pay | `workplace:SetSalary(n)` |

- **Keep the city from ending**: put your own function in place of `GameOver`, and hold `successful_attacks` at 1 or less, because after two the rebels go for the palace (`Game/Conflict.lua:600`).
- **A large city sets its own top speed.** With 1,058 people, `SetTimeFactor(32000)` and `96000` both came out at about 12 times the clock on the wall, one island year in 45 seconds. `RealTime()` hides this: it falls behind when frames take long. **[measured, silent]**
- **`error("text")` does not stop anything** in a loose script: it prints the text and a stack, and the next line runs. To test how your code fails, make it fail for real (index a nil). **[measured, silent]**

| Tool | What it does |
|---|---|
| `tools/hpk.py` | lists and unpacks `.hpk` archives |
| `tools/luadis.py` | shows compiled Lua as a readable listing |
| `tools/luacheck.py` | a rough check of brackets and blocks; there is no Lua on most PCs |
| `run-test.ps1`, `tools/test-script.ps1`, `tools/batch.sh` | one test, one test script, many of them |
| `tools/savetest.sh` | test scripts that load a save, with the profile guarded |
| `test-scripts/lib/charts.lua` | every line of every almanac chart as numbers, year by year |
| `tools/tga2png.py`, `pngcrop.py`, `pngmean.py`, `sheet.sh` | screenshots: convert, crop, measure brightness, contact sheet |
| `tools/minidump.py` | reads a crash dump without a debugger |
| `tools/filewatch.ps1`, `memsample.ps1`, `memwatch.ps1` | files and memory while the game runs |
| `tools/cursorshot.ps1`, `screencur.ps1` | what cursor Windows is showing |
| `tools/trafficsum.py` with `test-scripts/lib/trafficwatch.lua` | traffic measurements, one line per run |

---

## Approaches that failed

These were tried and then dropped, and here's why. (Things that merely look like levers are under [Things that look useful but do nothing](#things-that-look-useful-but-do-nothing).)

- **Scaling the interface by editing font sizes and panels** one by one. Panels have fixed sizes, so the text gets clipped, and it's much better to scale at `UIL`. **[measured]**
- **People walking over painted no-go land.** No way was found from script, and it probably needs work in the exe, as the roads did. **[guess]**
- **A 4K test window on a 4K desktop.** Windows cuts it to the desktop. Take the frame off and move it off the screen, or use full screen. **[measured]**
- **Judging the texture pool by address space.** At 1000 MB it crashes with less than half of the 4 GB in use. Nobody found out why. **[measured]**
- **The hitches of 55 ms and its multiples.** It isn't shaders, texture loading, Lua's memory clean-up or the view distance, but other programs on the PC were never ruled out. **[measured]**
- **Curves and crossings in the road tool.** Junctions are fixed models with set angles, and a crossing would need a new junction at the place where two drags meet. Not started. **[source]**
- **Reading one test run as proof.** Two identical runs of the stutter test gave 0 and 17 slow frames. **[measured]**

---

## Bugs in the stock game

All of these are in the unmodified game, and we came across them while making this mod. Where the mod puts one right, the entry ends by saying which part does it. Game bug fixes and Mod Options come with Setup's pause menu part, while the chart fixes come with the bigger interface and can be switched off in Mod Options.

We searched for earlier reports and fix mods on 2026-12-30 (Steam, forums, mod sites; Reddit couldn't be searched) and found none for the chart bugs, the trucker load, the officer's children, the Arrest edict's "5 years" or the shader cache. The crash at 4K, options reset after a crash and buildings going invisible had been reported before, though we saw nobody give the causes here.

- **Large text crashes it.** Any letter taller than 64 pixels. The loading screen grows its tip with the resolution, so at 4K the game dies on entering a map whenever the tip has a tall letter. **[measured]** *Fixed by the mod (program fix).*
- **Texts go missing at 4K** because the text cache is too small. **[measured]** *Fixed by the mod (bigger interface).*
- **The "Open Housing" graph shows the homeless count** (`Game/UI/uiAlmanacPages.lua:44`), in 37 months out of 37. **[measured, silent]** *Fixed by the mod (Chart fixes).* Months already saved stay as they were recorded.
- **The "Top Import" graphs draw exports** (`Game/UI/uiAlmanacPages.lua:823`): the rows are a copy of Top Export with `"export"` left in the graph's part. **[measured, silent]** *Fixed by the mod (Chart fixes).*
- **The "Tourists" page shows the average group size**, not the number of tourists: `GetAverageBalanceValue` where the Overview page has `GetBalanceValue` (`Game/UI/uiAlmanacPages.lua:271`). One city showed 65 on one page and 21 on the next. **[measured, silent]** *Fixed by the mod (Chart fixes).*
- **The Threat Level graphs miss everyone who is indoors** (`Game/UI/uiAlmanacPages.lua:41`): `GetObjects{classes = "Rebel"}` finds only units out on the map; the row beside the graph uses `area = "realm"` (`Game/Classes/Player.lua:546`). A year with 26 rebels was drawn as 0. The same goes for your own counts: without `area = "realm"` you get what is standing outside. **[measured, silent]** *Fixed by the mod (Chart fixes).* Months already saved stay as they were recorded.
- **In a city older than 40 years every almanac graph shows the wrong years.** The years under it are the last 40 (`GetFirstAlmanacYear`, `Game/calendar.lua:35`), the line starts at `InitialYear` (`Game/UI/uiAlmanacBasePage.lua:475`), and points past the right edge are not drawn. In 2003, in a city begun in 1950, the end of the line is 1990. **[measured, silent]** *Fixed by the mod (Chart fixes).*
- **The graph's scale jumps from 1000 to 5000** (`Game/UI/ControlSets/uiGraph.lua:29`), so a town of 1,300 lies in the bottom quarter. **[measured, silent]** *Fixed by the mod (Chart fixes).*
- **Almanac graph points are off** by up to 7 pixels: 420 of 1,015 points in one saved city (`HGE/UI/Controls/uiGraph.lua:201`). **[measured, silent]** *Fixed by the mod (Chart fixes).*
- **The shader cache is thrown away at every start** when DLC is installed: the second script load takes the running game's own marker for a crash. **[measured]** *Fixed by the mod (start-up part).*
- **Large screens start at 1024x768** the first time. **[measured]** *Fixed by the mod (start-up part).*
- **After any crash all video options are reset** to the lowest. **[measured]**
- **The Postprocessing option is not applied**: stored as `Postprocessing`, read as `PostProcessing` (`HGE/core/EngineOptions.lua:203`). The compiled live copy has the same slip. **[source]**
- **The look "Night" has no sky of its own.** It asks for `sky/desert_night`, which is in no pack; the log says "Failed to load skybox texture" and the day's sky stays. `Packs/dirs/Sky.hpk` holds a `Night_sky` that nothing uses, so you can hand that one to `SkyboxPrefetchStart` and `SetSkybox`. **[measured, silent]** *Fixed by the mod (Mod Options).*
- **A skilled trucker carries no more than a beginner:** 10 units, always. The larger load is worked out and never handed to `LoadGoods`; see [Driving](#driving). **[source]** *Fixed by the mod (Game bug fixes).*
- **Police officers' children are shaken by their own parent's work.** Every time an officer arrests somebody, the officer's children think "A member of my family got arrested!", while the prisoner's children think nothing of it. `Policeman:DoArrest` reads `self.children` (the officer's) where it means `obj.children` (the prisoner's), though it gets the spouse right just above (`Game/Classes/Units/Policeman.lua:55`). The loss of respect for El Presidente does reach the right family (`Citizen:SpecialEdictEffect`, `Game/Classes/Needs.lua:1597`), so it's only the thought that goes astray. **[measured, silent]** *Fixed by the mod (Game bug fixes).*
- **The Arrest edict promises 5 years** (`Game/EdictSpecialAction.lua:11`), when it's really the building that decides between 3, 20 and life. **[source]** *Fixed by the mod (Game bug fixes).*
- **Safer neighborhoods breed more criminals,** because the roll is the wrong way round (`Game/Classes/Needs.lua:1709`). **[source]** *Fixed by the mod (Game bug fixes).*
- **Big cities run out of room for shaders above 2 GB** of memory, so a building goes undrawn or a lamp crashes the game (see [Tropico4.exe, the program file](#tropico4exe-the-program-file)). **[measured, silent]** *Fixed by the mod (program fix).*
- **A character trait that should change crime does not** (`Game/CharacterTraits.lua:144`): the chance is worked out and never used (`Game/Classes/Needs.lua:1708`). **[source]**
- **A held sky loses its fade time** because one field is written without its name (`Game/Classes/DayNightCycle.lua:119`). A second call with the same id sets it properly. **[source]**
- **`RunFromPolice` without a list of police** starts running away and then carries on with the empty list (`Game/Classes/Units/Criminal.lua:52`). **[source]**
- **Ordinary deaths have no cause in the statistics** (`Game/Classes/Needs.lua:811`). **[source]**
- **`GetCurvature` on a very short road** divides by zero and closes the game. **[measured]**
- **A disaster can stay "active" in a save** for good. **[measured, silent]**

---

## Other people's mods

Worth knowing before you write the same thing again. All are loose Lua files for a DLC's `game` folder. Nothing from them is copied here; ask their authors before you build on one.

- **DarthPresidente** (Tapatalk forum, marked as no longer supported): RoadCheat, which lets you hold Ctrl to build past blocking roads, QuickDestroy, WindTurbineUpgrade, NoFireAlarms, NoBells.
- **El Presidente** (Nexus Mods): fixes for the Labor Camp, the Prison and the Stock Exchange.

If you find something out, write it down with a file, a line and how sure you are, so whoever comes next can start where you stopped.

---

## Maps and the random island

- The game has its own island generator: `Game/RandomMap/` (`HeightGenerator.lua`, `objectplanter.lua`, `RandomMap.lua`), the screen `UI/uiRandomMapDlg.lua` (size, elevation, minerals, vegetation, seed), the empty base map `Packs/maps/RandomMap.hpk`. It places the dock, the starter buildings and roads. **[source]**
- A size-3 island with 32,600 objects was playable about 20 s after launch, started from a script with `RestartMapWizard` and `rmg_settings`. **[measured, silent]**
- Terrain can be changed while a map runs: `terrain.SetHeightCircle`, `ChangeHeightCircle` (50 to 75 m spikes survived a save), `SetTypeCircle` to paint rock. The ground is a height map, so there are no overhangs and no true arches. Height alone doesn't close land to walkers, but the painted no-go mask does. **[measured, silent]**
- Crop score: (humidity fit + altitude fit + soil) / 3 + `GameSettings.Fertility` (`AreaEffects.lua`). Soil is three grids (Humus, Minerals, Organic) and humidity is tree density. **[source]**
- Beauty comes from rocks, cliffs, reefs, seaweed, bushes, the shoreline and `BeautyMarker` objects, and is read at home, at work and at hotels. **[source]**
- `hr.RenderWater = 0` and `hr.EnableClouds = 0` take the sea and clouds away. A sky picture of your own loads from `AppData/` or a loose `Sky\` folder, also in place of a stock name; it must be DXT5 (4096 x 512 and a 1024 x 1024 `.top`), and an uncompressed one is ignored without a word. **[measured, silent]**
- `SaveMap` writes the running island to a folder and `ChangeMap("AppData/...")` loads it with the same terrain. A saved game of an altered island loads back the same, but the water and light switches aren't in it. **[measured, silent]**
- No loader for players' own maps was found. The Challenge editor packs a map into one `.hpk`. **[source]**

---

## Painting buildings

A material can give off light of its own: with the self-light values set in `Materials\Structures.mtlbin` and a glow picture, windows shine at night while the walls don't. `release-src/paint.ps1` does it for the first apartment sheet (`AddMasks`, `Glow`). **[measured, silent]**

- A tint (`SetColorModifier`) colors a whole object, walls and roof alike, unless its material has a color mask. **[measured, silent]**
- The engine has color masks (`ColorizationMap`): cars and people use them, black and white, and the tint then lands on the white parts only. No building has one. **[measured, silent]**
- **Glow that costs no lamp.** In a `.materials` record, number 6 is the self-light picture and flag 0x80 in number 10 switches it on; the 12 materials with neon signs are the only ones that have it. Added to the apartment houses (same layout as their wall sheet, gray = how brightly each spot shows its own color), windows and painted light cones glow at night with every lamp off, at any distance. It lights nothing else. Number 4 is **not** self-light: it marks glass (336 of 716 materials have it), which shows where the windows are. **[measured, silent]** (2026-12-30)
- A loose DDS in the game folder's `textures\` takes the place of the packed one of the same name. Loose `Materials\Structures.mtlbin`, `.strings` and `.materials` take the place of the packed tables. **[measured, silent]**
- Loose `.mtl.xml` files are not read, and objects have no `SetMaterial`. **[measured, silent]**
- `.mtlbin`: ` VSS`, 0, count n, 20 zero bytes, n hashes, n name offsets, n first-record numbers, the names. `.materials`: `SLTM`, 2, then 160-byte records of 40 int32. Numbers 0, 1, 2 and 3 are offsets into `.strings` (after its 8-byte head) of the diffuse, normal, gloss and color-mask pictures (-1 = none); number 10 holds the flags, 0x800 = has a color mask. Appending a string and setting these two adds a mask. **[measured, silent]**
- All four apartments use the sheet `f858e51b9931f0d7aeba1bcdc82af292.dds` (2048 DXT1, tiles of 512); `Apartment_02` and `_04` also use `75fca086d20d7f5a9eccc55548c9e9e5.dds` (1024, tiles of 512). Nothing else uses them. As column and row, the wall tiles of the first are (0,2), (1,1) and (1,3), and those of the second are (1,1), (0,1) and (0,0). **[measured, silent]**
- `release-src/paint.ps1` makes the masks and the neutral sheets from the player's own files. A recolored sheet holds the game's art, so it is not shipped.
- With a mask, the red and green of the building cursor and the overlay colors also land on the masked walls only. **[source, not looked at]**
- Selecting a building replaces its tint with a brighter gray (`GetSelectionColor`, a colorization named `selection`), and deselecting gives every attached part the same saved color (`Colorizable.lua`). A painted building must wrap `GetSelectionColor`, or its paint seems to vanish on a click. **[source]**
- A window's `box` field is its rectangle on screen. A mod field of that name on a dialog class breaks it: `attempt to index field 'box' (a boolean value)`. **[measured]**
- An extra field on a building (`T4Color`) is kept in saved games: 12 of 12 buildings had their numbers after a save and load. **[measured]**

### Ways to repaint a building

From the least work to the most. The first and third are what this mod does.

1. **Tint the whole building.** Three numbers and no files, and it works on any model, added ones too. Windows and roof take the color with the walls, so keep it mild.
2. **Add a color mask.** Paint a black and white picture, white where the color may land, and add it to the material. The tint then stays on the walls.
3. **Add a pattern.** Make some wall tiles a light gray that takes the building's color and others a fixed off-white. Stripes are made this way, and blocks, bands or trim would be made the same way. **[stripes tried; the others not]**
4. **Paint a new picture by hand.** A replaced sheet changes every building that uses it. Giving two buildings of one kind two different pictures has not been worked out, because objects have no `SetMaterial`. **[not tried]**

A replaced sheet stays when the color option is off: this mod's apartments are then white and gray. Removing the files is the only way back to the original walls.

### Storing a repaint

- **Keep the choice in the save and the colors in the mod.** Each building carries one small number (`T4Color`), and a list in the script says what color it means. The mod takes the tint off before a save and puts it back after, so the colors themselves are not written into the save. **[source]**
- **Fix the list before players have saves.** The number is read against the length of the list, so adding a color changes the color of buildings already built. Storing a name for each color would avoid this. **[source]**
- **Make picture files on the player's own computer.** `paint.ps1` reads the player's archives and writes loose files beside them. Setup lists what it wrote, removes it when the part is taken out, and leaves another mod's files alone. **[source]**
- **Share a repaint as a recipe.** A short text file naming the sheet, the tiles and their colors is a few hundred bytes, carries none of the game's art, and can be turned into pictures by the player's own script. A 2048 sheet is over 2 MB. **[not tried]**
- **Ship a picture only if all of it is your own drawing.** Anything that starts from the game's art stays on the player's computer.

The search box in Mod Options is a `SingleLineEdit` added to a mod window; its `OnChange` fires on each key. `UTF8ToUpper` makes a search ignore capitals in other alphabets too. **[source]**

---

## Every option in Mod Options and the pause menu

Here's all of Mod Options page by page, and then the other places where the mod adds to the menus. The lists of choices come from the mod's own table (`RULES` in `t4rules.lua`), so the fastest way to change one is to edit its entry there.

### How a choice works

- A choice takes effect at once and is written to the game's settings file. There is nothing to apply or save.
- It belongs to the player's profile (Language and Touchscreen mode to the computer), not to the city. Every game you start or load gets your choices of today, whatever was in force when it was saved.
- **City** in the tables means the option acts on a running city, so from the main menu it is only remembered.
- The tutorial, online challenges and observer mode are left alone, and Mod Options is gray there.
- Some things the game itself writes into a save: the price changes (Economy and All costs), the time of day, the weather and god mode. They stay if the mod is removed. To take them out of a city, load it, pick the Recommended preset, and save again. The rest lives only in the running scripts.
- A name shown in red has been changed from what the mod starts with. The page Changed lists all of those.
- **Default** means the way the game shipped. A few options start somewhere else because the mod picks for you, like finer building placement, the fixes and some of the visuals.
- An option whose part was not installed is not shown.

In the tables, a choice in **bold** is what the mod starts with, and † marks the game's own way where that is a different one.

### Presets

Each sets many options at once. **Undo** at the foot puts back what was there before the last preset, and a second press brings the preset back.

| Preset | What it sets |
|---|---|
| Cozy | More land to build on, steeper roads, 5-degree turning, random homes without gray ones, a quarter of the pollution, fewer cars, everyone 10 points happier, turbines at 200%, god mode (so no achievements), no random disasters, 8x speed, Chill music, no camera shake, gentle lightning glow, messages twice as long. Everything else goes back to the mod's start, except the Visuals page (time and weather included), Zoom out and Building transparency, which it leaves alone. |
| Recommended | Everything as the mod starts. Game rules are the game's own. |
| Default | Everything as the game shipped, bugs included. The bigger interface stays. |
| Free Building | Buildings and blueprints free, build almost anywhere, smallest placing steps, 5-degree turning, random home looks. Nothing else is touched. |
| Easy on the Eyes | No camera shake or lightning flashes, Haze at 50%, messages twice as long. Nothing else is touched. |

### My Presets

A player's own presets. **SAVE NEW** keeps every option as it stands, under the typed name or as "My preset 1", "My preset 2" and so on. Each saved preset has **USE THIS**, **Save over** and **Delete**, and the last two ask first. A preset holds all options but Language and Touchscreen mode, and with the soundtrack on Custom it holds the song ticks too. Options added to the mod later are left as they are when an older preset is loaded.

Each of the game's player profiles has its own options and presets, in the settings file as `DeveloperStorage.T4Players`, a list of `{ name, rules, presets }`. The first time, every existing profile gets a copy of the choices there were; a profile made later starts as the mod starts. Deleting a profile deletes its entry (the mod wraps `DeleteUserPC`), and `OnMsg.AccountStorageChanged` is where another player's choices are put to work. Code: `G.player_entry`, `T4RulesSavePreset` and `T4RulesList:MinePage` in `t4rules.lua`; test script `test-scripts/sv-profiles.lua`.

### Game Rules

This page sets how hard the whole game is, and everything on it starts at the game's own values.

| Option | Choices | What it does, and what to know |
|---|---|---|
| All costs (`allcosts`) City. | **Default**, 50%, 75%, 125%, 150%, 200%, 300%, 500%, 1000% | What the government pays: building, upkeep, blueprints and edicts through the game's price modifiers, so the price shown is the price paid, and wages, imports, monthly edict fees and task penalties as they are paid. It goes on top of the Economy page's settings, so 200% here and 200% there makes 400%, and what is free there stays free. |
| All income (`allincome`) City. | **Default**, 50%, 80%, 120%, 150%, 200%, 300% | Exports, rent, service fees, foreign aid, other income, profits and task rewards, changed as the money arrives. Some messages, the freighter's among them, still name the old amount. |
| Rebel recruits (`recruits`) City. | **Default**, None, 50%, 150%, 200%, 300% | How often a citizen who is asked whether to turn rebel says yes. The game rolls its own dice, so under 100% some rolls are skipped and over 100% there are extra ones, which makes 150% about a quarter more rebels and not half again. |
| Crime (`crimes`) City. | **Default**, None, 50%, 150%, 200%, 300% | The same for turning to crime. |
| Invasion threat (`invasion`) City. | **Default**, Off, Twice as fast | A superpower that dislikes you collects points month by month until it sends warships. Off keeps the points at zero. Twice as fast doubles each month's gain. A mission that scripts its own invasion may still have one. |
| Random disasters (`disasters`) | **Default**, Off | Off stops random disasters. In a mission, the mission's own scripted ones still happen. |
| Edicts at once (`edictlimit`) City. | **Default**, 2, 3, 5, 8, 10 | Counts every active edict: the ones you switch on and off, and the ones that run for some years. Edicts that can be issued only once do not count, and neither do Early Elections, Bribe Faction Leaders, Attack Rebels or actions against one citizen. At the limit the edict window says to switch one off or wait. Nothing that is already on is ever switched off, so lowering the limit only stops new ones. |
| Harder with the years (`rampyears`) City. | **Default**, +2% a year, +5% a year, Slow, then fast, +10% a year | Costs rise with the years played. Slow, then fast is a curve that barely moves for a decade and then climbs. All ramps together stop at ten times. |
| Harder with income (`rampincome`) City. | **Default**, +4% per $100k, +10% per $100k, Slow, then fast, +20% per $100k | Costs rise with what the island earned last calendar year, so the first year is never changed. Each step is counted in units of $50,000. |
| Harder with treasury (`rampmoney`) City. | **Default**, +4% per $100k, +10% per $100k, Slow, then fast, +20% per $100k | Costs rise with the money in the treasury, worked out again every month, so spending it makes things cheaper again. |
| Harder on unrest too (`rampwhat`) City. | **On**, Off | Whether the three ramps also raise Rebel recruits and Crime, or only costs. |

### People and Politics

| Option | Choices | What it does, and what to know |
|---|---|---|
| Happiness (`happiness`) City. | **Default**, -20, -10, +10, +20 | Adds or takes points from everybody's happiness, through the same number a cheat uses. It does not count as a cheat. |
| Immigration (`newcomers`) City. | **100%**, 50%, 150%, 200%, 300% | The game brings one to eight people twice a year if there is work for them, and this changes the eight. It shows at the next arrival. |
| Same-sex couples (`couples`) City. | **Default**, 0%, 10%, 30%, 40%, 50%, 60%, 70%, 80%, 90%, 100% | The share of people who are gay; the game's own is 20%. It counts for people born or arriving after the choice, and for a new island's first people. They marry only once the Same-Sex Marriages edict is passed, and same-sex couples have no babies, so a high share means fewer births. |
| Election support (`votes`) City. | **Default**, -20, -10, +10, +20 | Points in the sum each voter makes on election day. |
| Rebel attacks (`rebels`) City. | **Default**, Half as often, Twice as often | The time between two attacks. It only matters once there are rebels. |
| Police and robbers (`police`) | **Default**, Arrest, Shoot | What policemen do when they come on a robber. Default lets the game roll its dice. Arrest needs a free cell, or the game decides after all. |
| Pollution (`pollution`) City. | **100%**, 0%, 25%, 50%, 75%, 125%, 150%, 200%, 300% | Every source of pollution. The map of it catches up over a few months. |
| God mode (`god`) City. | **Default**, On | The game's own god mode from the scenario setup, switched on in a running city: no elections, rebels, coups or invasions, and the treasury is refilled monthly. No achievements while it is on. The game writes it into saved games. Turning it off only takes back a god mode this option switched on. |
| Keep score when cheating (`score`) | **Off**, On | Normally any cheat makes the mission's score 0. On keeps the score. |
| Private cars (`travel`) | **Default**, Fewer, None | Fewer: people walk trips they would otherwise drive. None: only trucks, police and other work vehicles drive. Both make metro stations cheaper and available before 1981, if the game has Modern Times. With no cars, a city needs a lot of metro. That half price is a flat one: Building cost and All costs do not move it. |

### Economy

| Option | Choices | What it does, and what to know |
|---|---|---|
| Building cost (`cost`) City. | **100%**, 0%, 25%, 50%, 75%, 125%, 150%, 200%, 300% | Price of new buildings. At 0% they are free; the game otherwise always charges a tenth, so the option also writes the classes into the game's own list of free buildings. |
| Building upkeep (`upkeep`) City. | **100%**, 0%, 25%, 50%, 75%, 125%, 150%, 200%, 300% | Monthly upkeep of every building class. |
| Construction time (`buildtime`) City. | **100%**, 25%, 50%, 75%, 150%, 200%, 300% | The construction points a building needs. It counts for buildings placed after the change. |
| Blueprint cost (`blueprint`) City. | **100%**, 0%, 25%, 50%, 75%, 125%, 150%, 200%, 300% | The one-time price of unlocking a building. |
| Edict cost (`edicts`) City. | **100%**, 0%, 25%, 50%, 75%, 125%, 150%, 200%, 300% | The price of issuing an edict. Monthly fees are not touched; All costs on Game Rules touches those. |
| Export prices (`exports`) City. | **100%**, 50%, 75%, 125%, 150%, 200% | What freighters pay. The game works out import prices from export prices, so they move too. |
| Foreign aid (`aid`) City. | **100%**, 0%, 50%, 150%, 200%, 300% | The yearly money from the two superpowers. The game pays none to a treasury of $50,000 or more, whatever this says. |
| Tourist spending (`spending`) City. | **100%**, 50%, 75%, 125%, 150%, 200% | The most a tourist spends. |
| Wind turbine power (`turbine`) | **100%**, 50%, 150%, 200%, 300% | Read whenever a turbine is asked for its power, and the power network is told at once. |

### Building

| Option | Choices | What it does, and what to know |
|---|---|---|
| Where you can build (`ground`) City. | **Default**, More land, Even more, Almost anywhere | Land the map keeps closed for no visible reason, then steeper ground. Going back to Default closes the land again, unless something of yours stands on it, in which case it stays open in that city and the option says so. |
| Roads in more places (`openroads`) | **On**, Off † | Roads across the land the map keeps closed. On from the start. |
| Road slopes (`roads`) | Default †, **A bit steeper**, Steeper, Very steep, No limit | How steeply a road may climb and tilt. No limit means none; cars will take whatever you build. |
| Placing buildings (`placing`) | Default †, **Smaller steps**, Tiny steps | The grid a new building moves on: 3 m in the game, 1 m, or 10 cm. The mod starts at 1 m. |
| Rotating buildings (`turning`) | Default †, **Half as far**, 5 degrees | How far one press turns a building: 45 degrees in the game, half that, or 5 degrees. The mod starts at half. |
| Keep old buildings (`oldbuildings`) | Default †, **On** | On from the start. A link at the bottom of the build menu, in any category where Modern Times has replaced something, shows the old buildings in their old slots. They need their own blueprints, as they did before. Nothing is written into the save. |
| Building style automation (`looks`) | **Default**, Random, Random, no gray | Tenements, apartments and condominiums come in several looks that the game only shows if you press [ or ]. This draws one at random for each new building. |
| Building color automation (`paint`) City. | Off †, **Apartments**, Homes and public | Apartments paints the tenements and the apartment blocks, and Homes and public adds houses, condominiums, schools, clinics, shops, the palace and more. Each building draws one of 720 numbers when it's first seen and keeps it in the field `T4Color`, which goes into saves, while the tint itself is taken off before a save. Apartments are striped, which needs Setup part 11, and modern apartments are never painted. A *Repaint* link on the building's panel draws another color. |

### Visuals

A narrow page at the left edge, so that the island changes beside it while you pick. The text of the option under the pointer is shown at the foot, and the camera can be moved. While it's open the rest of the interface is hidden, and rain falls although the game is paused. Time and weather stand in a second column; where two columns would cover more than half the screen there's one, with time and weather on a page 2.

| Option | Choices | What it does, and what to know |
|---|---|---|
| Brightness (`bright`) | **Default**, 70%, 80%, 90%, 110%, 120%, 130% | Changes the light on the 3D island only. Menus stay as they are. |
| Day Contrast (`contrast`) | **Default**, 80%, 90%, 110%, 120%, 130% | The same for contrast, by day. |
| Night Contrast (`nightcontrast`) | **Default**, 80%, 90%, 110%, 120%, 130% | Contrast at night, set apart from the day's. |
| Daylight Blacks (`blacks`) | Default †, Deeper, **Deepest** | The stock daylight lifts the black point, so nothing by day is truly black. This lowers the lift (128 in the game, 115 or 108) where the lighting is handed to the engine. |
| Color (`color`) | **Default**, Black and white, 50%, 75%, 110%, 120%, 130%, 150% | From black and white to half again as strong. |
| UI brightness (`uibright`, on the Comfort page) | **Default**, 60%, 70%, 80%, 90%, 110%, 120% | The menus and panels only, never the island. Offered when Setup's copy of `UIL.fx` is in place. |
| UI contrast (`uicontrast`) | **Default**, 60%, 70%, 80%, 90%, 115%, 130% | Around a middle gray, the menus and panels only. |
| Sharpening (`sharp`) | Off †, **Low**, Medium, High | The mod's own sharpening shader on the finished picture; menus and text are left alone. It makes thin dark lines stand out, so it can make them shimmer when the view turns. |
| Ambient occlusion (`shade`) | Off †, **Low**, Medium, High, Very high | Ambient occlusion: the engine's own effect, which the game ships switched off, drawn by the mod's version. With Detail set to Max in the game's Options it never goes below Low. |
| Bloom (`bloom`) | Default †, Off, **Low**, Medium, High | Default is the game's own, which changes with the time of day and is absent at sunset and in rain. The other choices hold one strength all day. |
| Haze (`haze`) | **100%**, 50%, 25%, 0% | The distant haze, changed where the light is handed to the engine. |
| Colorful nights (`nights`) | Off †, Low, Medium, **Max** | The game takes most of the color out of everything at night, and this gives some or all of it back without making the nights brighter. |
| Night darkness (`dark`) | Default †, Slightly dark, **Dark**, Darker, Darkest | Turns down the light of the moon and the sky at night, so lamps, windows and headlights stand out, and makes the building lights stronger to match. |
| Building lights (`lamps`) City. | Off †, Attractions only, **All buildings** | Light on the walls and the ground around them, from sunset on. All buildings means everywhere people live, work or visit. Wind turbines, substations and the dump stay dark. Starts off on the weakest graphics chips, as do the other costly effects. |
| Light brightness (`lampstrength`) City. | Low, Medium low, **Medium**, High | How bright those lamps are. |
| Light detail (`lampdetail`) City. | Max, **High**, Low | Low uses fewer, wider lamps and is faster in large cities. Max and far lamps need Setup's game program fix. |

### Time and weather (the second column of Visuals)

For looks and sound only.

| Option | Choices | What it does, and what to know |
|---|---|---|
| Weather and time of day (`scene`) | **Default**, Morning rain, Rainy season, Rain all day, Rain at night, Sound of rain, Endless morning, Endless day, Endless sunset, Endless night, Custom | A ready-made mix that sets Time of day, Weather and Rain effects together. Changing any of those three afterwards shows Custom. |
| Time of day (`sky`) City. | **Default**, 12 AM to 10 PM, every two hours | Holds the sky at one hour. Only the light is held; people keep their own clock. |
| Nights (`nightfall`) City. | **0%**, 10% to 100% in steps of ten | The stock game goes from sunset to morning with no night. This says what share of each day is night. It has no effect while Time of day is set, and the option says so. |
| Weather (`weather`) City. | **Default**, Clear, Cloudy, Light rain, Rain, Heavy rain, Storm | One kind of weather all year. The game's rain is picture and sound only; no rule reads it. Storm has more thunder and keeps raining through disasters. |
| Rain effects (`rainshow`) City. | **Default**, No raindrops, Sound only, Visuals only | Which parts of the rain you get. |
| Rain intensity (`rainamount`) City. | Default †, 0%, 25%, **50%**, 75%, 125%, 150%, 200% | How many drops fall, as a share of the weather's own number. The sound stays the same. |
| Raindrops (`raindrops`) City. | Default †, **Darker drops**, Brighter drops | Default is the game's own drop. Darker is grayer and more see-through, most in the far layer. |
| Headlights (`headlights`) City. | Off †, **On** | Cars light the road ahead at dusk and night. The cars nearest the view get theirs first. |

### Comfort

| Option | Choices | What it does, and what to know |
|---|---|---|
| Zoom out (`zoom`) | **100%**, 125%, 150%, 200% | How far out the camera goes. The island and view limits are the game's. |
| Building transparency (`clear`) | **Default**, Nearer, Farther, Never | Buildings turn see-through when the camera comes close; this moves the distance or stops it. |
| Fastest speed (`speed`) | **Default (4x)**, 8x, 16x | What the fastest speed button does: 4x in the game, or 8x or 16x. A big city may not keep up. |
| Message time (`messages`) | **Default**, 2x as long, 3x as long | How long notices stay at the side of the screen. |
| Camera shake (`shake`) | **Default**, Gentler, Off | Earthquakes, eruptions and explosions throw the camera about. Gentler sways it much less; Off holds it still while the event runs its course. |
| Lightning flashes (`flash`) | Default †, **Soft**, Gentle glow, Off | The game whitens the whole screen for lightning. Soft flashes are dimmer and come every forty seconds or so; Gentle glow swells and fades; Off has none. None of this has been tested on anyone whom flashing light makes ill. |
| Touchscreen mode (`touch`) | **Off**, On | For touch screens: drag the map, five large buttons by the small map, and a second tap to build. Never tried on a touch screen. |

### Music

Below the Soundtrack list the page names every song with its length. A click plays it, and the box beside it says whether it's in the rotation, and ticking one makes the Soundtrack list show Custom. Own music goes in `%APPDATA%\Tropico 4\megamod\Music` as .ogg or .wav (Setup can convert .mp3, .m4a, .wma and .flac).

| Option | Choices | What it does, and what to know |
|---|---|---|
| Soundtrack (`soundtrack`) | **All songs**, Chill, My music only, Custom | All songs, or Chill (without La Pastillita Azul and Mambo Heavy, the two loudest), or only your own files, or Custom, which is whatever you have ticked. |

### Language and Fonts

The page is called just Fonts when there are no language files. Below the lists, each font is written in itself. Two are the game's, others come with the mod, and a .ttf put in `%APPDATA%\Tropico 4\megamod\Fonts` appears at the next start. A font that fails the checks is listed with the reason.

| Option | Choices | What it does, and what to know |
|---|---|---|
| Language (`language`) | **Default**, Chinese, Russian, Arabic | The language of the game's texts, from the next start on, while the voices stay as they are. See [Languages](#languages). |
| Font (`font`) | **Default**, each font that passed the checks | The lettering of the whole game. The list holds the fonts that passed the mod's checks, and it is made when the game starts. |
| Font Size (`fontsize`) | **Fit to menus**, Larger, Full size | Only for fonts other than the game's. The menus were drawn around a narrow font, so larger letters may be cut off at the end of a line. |

### Fixes and Extras

These are the mod's own corrections and additions, and they all start on.

| Option | Choices | What it does, and what to know |
|---|---|---|
| Traffic fixes (`traffic`) | **On**, Off † | Five rules of the mod's: cars keep intersections clear, start off quickly, walk past queues, avoid jams, and empty ones vanish only unseen. |
| Chart fixes (`charts`) | **On**, Off † | Puts right the almanac graph mistakes listed under [bugs](#bugs-in-the-stock-game), and while the game's Colorblind Mode is on it gives the graph lines colors that stay apart and shows building and road previews in orange and blue. |
| Game bug fixes (`bugs`) | **On**, Off † | Skilled truckers carry up to double, crime starts where people feel unsafe, an arrest upsets the prisoner's children and leaves the officer's alone, and the Arrest edict's text no longer promises 5 years. |
| People in Need page (`needpage`) | **On**, Off † | The almanac page about people in need. It counts from the first full month after installing and keeps the count in the saved game. Shown only in languages it is written in. |
| Detailed citizen thoughts (`thoughts`) | **On**, Off † | The mod's lines for what citizens are thinking, their diary and the tourists' lines. Hidden in languages that have no lines; the diary is kept in saved games. |
| More names (`names`) | **On**, Off † | Longer lists of Caribbean names for new arrivals. Nobody on the island is renamed. |

### Other Mods

Appears when another mod has added options or there are files in the Add-ons folder. It lists the files, each with On or Off and Move up, and then their options. Changes to the list count from the next start. See [Adding an option to Mod Options](#adding-an-option-to-mod-options).

### Search

The box at the top right of the window searches every option. All the words typed must be found, in any order, in an option's name, explanation or choices, in your language or in English. Matches by name come first. Choosing a group empties the box.

### All Options, Changed

All Options is every option in one list from A to Z, by its name in your language. Changed is every option that differs from what the mod starts with. Both are live: a choice made there is the same as on its own page. Changed is empty on a fresh install.

### Report a Problem

Shows what a report will contain (version, language, screen, font, changed options) and has two buttons: **Open GitHub**, which opens the web browser with the report filled in, and **Copy text**. Nothing is sent until the player submits it on GitHub, and there are no names or folders in it.

### The pause menu

The mod adds three lines under Options, and the main menu gets a Mod Options line too. **Mod Options** is the window above. **First Person** stands you in the street where you last clicked (also F); W A S D or arrows walk, Shift runs, the mouse looks, Esc leaves. Opened from a person's window, it follows that person. **Cheats** puts all 33 of the game's cheats on one page in place of the game's six-page window:

| Cheat | Effect |
|---|---|
| Trabajo No | Unlock all missions |
| Speedy Gonzales | Instant construction |
| I am the State | No prerequisites for edicts |
| El Pollo Diablo | Instant win |
| Mucho pesos | Gain 100,000 dollars |
| Whiskey | +20 to relations with the US |
| No whiskey | -20 to relations with the US |
| Vodka | +20 to relations with the USSR |
| No Vodka | -20 to relations with the USSR |
| Two-Headed Llama | Raises tourism rating to 100 |
| Pachangasi | Raises happiness values of all Tropicans by 10 |
| Dinggratz | Maximizes all workers' experience and students graduate instantly. |
| Che Guevara | Triggers a Rebel Attack on a building |
| Down with the Tyrant | Triggers a Rebel Attack on the Palace |
| Viva la Longevity | Triggers an Assassination Attempt |
| Viva la Diplomacy | Triggers a Hostage Crisis |
| Viva la Bang | Triggers a Bomb Threat |
| Viva la Labor | Triggers a Worker Strike |
| Viva la Media | Triggers Media Occupation |
| Viva la Randomness | Triggers a Random Subversive Activity |
| General Penultimo | Triggers a Military Coup |
| Civil War | Triggers an Uprising |
| Tornado | Activates Tornado Disaster |
| Tornado Outbreak | Activates a Tornado Outbreak |
| Oil Spill | Activates Oil Spill Disaster |
| Drought | Activates Drought Disaster |
| Volcano | Activates Volcano Eruption |
| Tsunami | Activates Tsunami Disaster |
| Fire | Activates Fire Disaster |
| Hurricane | Activates Hurricane Disaster |
| Earthquake | Activates Earthquake Disaster |
| Pesos grande | Gain 1,000,000 dollars |
| Zeitgeist | Unlocks all Modern Times buildings |

Using any cheat sets the mission score to 0 unless Keep score when cheating is on, and Zeitgeist is there only with Modern Times.

### In the game's own Options screens

| Where | Item | Choices | Notes |
|---|---|---|---|
| Visuals | UI Size | 100%, 120%, 140%, 150%, 160% | Menus, panels and text, on screens taller than 1200 lines. At the two largest, the tallest panels run past the edge. |
| Visuals | Resolution: Borderless | added to the list | A window without a frame, the size of the desktop. Needs the program fix, on disk or in memory. |
| Visuals | Scene Resolution | 33%, 50%, 64%, 80%, 100% | Draws the 3D picture smaller and stretches it. Menus stay sharp. The game had three of these, named Low to High. |
| Visuals | Visibility Distance, Shadows | two new levels, Extreme and Maximum | Above Ultra. They cost speed in a big city. |
| Visuals | Detail | Ultra and Max | Ultra is the game's highest everywhere with full textures; Max adds the largest shadows and distances. A change of textures waits for the next load, and the screen says so. The game's Auto is renamed Recommended. |
| General | Cursor Size | 50% to 200%, or Original | A share of the size that follows the interface. |
| General | Cursor Shadow | On, Off | Original with the shadow off is the game's own pointer. |
| General | Colorblind Mode | the game's own | Now also gives the almanac's graphs colors that stay apart, and makes building and road previews orange and blue. |


---

## Adding an option to Mod Options

A mod of your own can put its options into this mod's Mod Options, on a page named Other Mods, and they look and work like the rest, with a list to pick from that's remembered in the settings file and set again in every game. You don't change any of this mod's files, so an update can't undo your work, and if this mod isn't there your file does no harm.

This is a whole mod, `docs/examples/Longer Vacations.lua`:

```lua
-- Tourists can stay longer before they fly home.
T4RulesExtra = rawget(_G, "T4RulesExtra") or {}
T4RulesExtra[#T4RulesExtra + 1] =
{
	id = "example_vacation",
	name = "Tourist vacations",
	text = "How long tourists stay on your island.",
	steps = { { 11, "Default" }, { 18, "Longer" }, { 24, "Longest" } },
	apply = function(months)
		TouristsVacationMonths = months
	end,
}
```

| Field | What it is |
|---|---|
| `id` | The name the choice is remembered by. Letters, figures and `_`. Put something of your own in front, such as your mod's name. |
| `name` | The option's name on the page. About 28 characters fit. |
| `text` | What it does. Two lines, about 105 characters. |
| `steps` | Two choices or more, each `{ value, text }`. The value is a number or a text. **The first one has to be the way the game is without your mod.** |
| `apply` | Called with the value: when the game starts, when a city is started or loaded, and at every choice. It must not mind being called twice with the same value. |
| `city` | Optional. `true`: call `apply` only while a city is there. |
| `note` | Optional. A function that gets the value and returns another text for it, or nothing. |

`T4RulesGet("example_vacation")` gives the value in force, for the rest of your code.

**Where the file goes.** `%APPDATA%\Tropico 4\megamod\Add-ons`. Every `.lua` file there is read when the game starts, before the menus are made, so classes and `OnMsg` handlers work as in any loose file. The page Other Mods lists the files:

- Each one can be switched off, and moved up. It takes effect at the next start, because the game reads its scripts only then.
- They are read from the top down. Where two change the same thing, the lower one wins.
- The first line of the file is shown under its name if it is a comment, so start with one line that says what the mod does.
- The order is kept in `Load Order.txt` in the same folder, one name a line, with a `-` in front of what is off. If a mod keeps the game from starting, take its file out of the folder or put the `-` there by hand.

**What this cannot do.** Mods that replace the game's own files or packs are read before any of this, so the page cannot list them or switch them off.

**When something is wrong**, the game's log (`%APPDATA%\Tropico 4\logs`) has a line that begins with `[T4RULES]` and names the file or the option. An option that is written wrong is left out; one whose `apply` fails goes back to what it was.

If an AI writes your mod for you, give it this chapter, [Settings and functions that change the game](#settings-and-functions-that-change-the-game) and [The Lua dialect and its traps](#the-lua-dialect-and-its-traps). The number you want to change is usually easy to find, and it's the traps that cost you the time.

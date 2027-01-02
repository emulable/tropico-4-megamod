# Tropico 4 Megamod

Tropico 4 Megamod is a mod that changes a lot of things about Tropico 4 at once. The game is from 2011, and on a 4K screen its menus and text come out at about a quarter of the size they'd be at 1080p. The mod makes the interface, the text and the mouse cursor big enough to read at 4K, 1440p, ultrawide and 8K, so you don't have to drop the game down to 1080p. It also adds ambient occlusion and a sharpening filter that brings out the textures, lights up the city and the cars at night, gives your buildings more colors and lit windows, takes the Twitter and Facebook buttons out of the menus, updates itself, and translates the game into Arabic, Russian and Chinese.

You can [download it from Releases](../../releases), and then see [how to install it](#how-to-install-the-mod).

If you searched for *Tropico 4 UI too small*, *Tropico 4 4K text*, *Tropico 4 UI scale*, *Tropico 4 high resolution HUD fix*, *Tropico 4 high DPI* or *Tropico 4 mouse cursor too small*, this is for that.

![A city at night, with the moon, hot air balloons, the Ferris wheel and lit up buildings](screenshots/city-at-night.jpg)

## Screenshots of the bigger interface

The interface as shipped is on the left and the mod's is on the right, both at 3840x2160.

![The island and the interface at 4K, without and with the mod](screenshots/interface-before-after-4k.jpg)

![The build menu at 4K, without and with the mod](screenshots/build-menu-before-after-4k.jpg)

## Screenshots of days and nights

The game as shipped is on the left and the mod is on the right, from the same spot at the same hour. Normal play in the shipped game goes from sunset straight to morning, so the night on the left is the night sky it keeps for missions and the volcano.

![A city by day, as shipped and with the mod](screenshots/days-before-after.jpg)

![A city by night, as shipped and with the mod](screenshots/nights-before-after.jpg)

## Screenshots of the options pages

The mod adds *Mod Options* and *Cheats* to the game's menus, and these are their pages. Click a picture to see it full size.

| Presets | Game Rules |
|:---:|:---:|
| ![The Presets page](screenshots/options/presets.jpg) | ![The Game Rules page](screenshots/options/game-rules.jpg) |
| **People and Politics** | **Economy** |
| ![The People and Politics page](screenshots/options/people-and-politics.jpg) | ![The Economy page](screenshots/options/economy.jpg) |
| **Building** | **Visuals** |
| ![The Building page](screenshots/options/building.jpg) | ![The Visuals page](screenshots/options/visuals.jpg) |
| **Comfort** | **Music** |
| ![The Comfort page](screenshots/options/comfort.jpg) | ![The Music page](screenshots/options/music.jpg) |
| **Language and Fonts** | **Fixes and Extras** |
| ![The Language and Fonts page](screenshots/options/language-and-fonts.jpg) | ![The Fixes and Extras page](screenshots/options/fixes-and-extras.jpg) |
| **Cheats** | |
| ![The Cheats page](screenshots/options/cheats.jpg) | |
| **Updates and Reporting Problems** | |
| ![The Updates and Reporting Problems page](screenshots/options/updates.jpg) | |

## What else the mod changes

- You can make the game [harder or easier](#difficulty-and-game-rule-settings), by turning costs, income, rebels and crime up or down, or by having them get harder as the years go by.
- You can [tweak the rules](#difficulty-and-game-rule-settings) too, like how steep a road can be, how many edicts can run at once and how much people drive.
- [Nights can be darker](#city-lights-headlights-and-darker-nights), so the lights stand out, and you can make them longer.
- There's a [modding guide](#modding-guide-for-future-modders) that lays bare what we found inside the game, for anyone who wants to make their own mod or fix a bug in this one.
- There are [technical improvements](#technical-improvements), like a borderless window, less stutter and no more clicking through the opening logos.
- A lot of the game's own [bugs are fixed](#bug-fixes-in-the-game), including some we couldn't find anyone reporting.
- [The Twitter and Facebook buttons are gone](#twitter-and-facebook-removal) from the menus.
- The mod [updates itself](#updates) when you ask it to.
- You can [keep building the old buildings](#old-buildings-in-modern-times) after Modern Times brings in new ones.

Nearly all of it can be turned on or off.

## Interface, text and mouse cursor sizes

The whole interface comes out at its 1080p size on any screen taller than 1200 lines, and the text is drawn at that size too, so it stays sharp. If you want it bigger than that, there's a new setting under *Options > Visuals > UI Size* that goes from 100% up to 160%.

![The General tab of the game's options, with Cursor Size and Cursor Shadow](screenshots/options/options-general.jpg)

![The Visuals tab of the game's options, with UI Size at the bottom right](screenshots/options/ui-size.jpg)

The mouse cursor grows along with the interface and gets a soft shadow. You can change that under *Options > General*, with *Cursor Size* and *Cursor Shadow*. It works out the size from the resolution the game renders at, so it grows under NVIDIA DSR and AMD VSR as well.

If you'd like other lettering, the *Language and Fonts* page in *Mod Options* changes the font for the whole game. You can use the game's own faces, the fonts that come with the mod, or any `.ttf` you drop into `%APPDATA%\Tropico 4\megamod\Fonts`.

## Ambient occlusion, sharpening and other graphics settings

- Ambient occlusion puts soft shading in corners and under ledges. It goes from Off to Very high and starts at Low.
- Sharpening makes textures and edges crisper, and it has three levels.
- *Visibility Distance* and *Shadows* get two more levels above Ultra, called Extreme and Maximum.
- *Detail* gets a preset called Max, with everything at the top.
- A new player starts at Ultra, because the game's list of graphics cards ends in 2010 and calls anything newer *Low*.
- You can also set the brightness, color, bloom and the haze in the distance, and the contrast apart for the day and for the night.
- The menus and panels have their own brightness and contrast, if you find the light paper hard on your eyes or like another look.
- *Daylight Blacks* gives deeper shadows by day with less glare. It starts on *Deepest*, *Deeper* is milder, and *Default* is the game's own daylight.
- *Colorful nights* makes the nights less gray and just as dark.
- Lightning no longer turns the whole screen white, and it comes about every 40 seconds instead of every few.

## City lights, headlights and darker nights

![A city at night seen from above](screenshots/city-from-above-at-night.jpg)

![Playing at night, with the menus on screen](screenshots/playing-at-night.jpg)

![The Ferris wheel and the streets around it at night](screenshots/ferris-wheel-at-night.jpg)

![The water park, the pool and the roller coaster at night](screenshots/water-park-at-night.jpg)

![The palace at night, lit from below, with its fountain and statues](screenshots/palace-at-night.jpg)

At sunset and at night the buildings light up from below, all the way round, and an airport also lights up along its runway. You can light all the buildings where people live, work or visit, or only the attractions, or none of them, and pick how bright they are. Balloons, blimps, planes and helicopters are lit from underneath as if the city were shining on them.

Homes and workplaces get soft lamps, and no two buildings have quite the same ones, so the city doesn't look like one lamp copied all over when you see it from above.

With the Setup version there's a lot more of it. The Ferris wheel and the roller coaster are lit from the ground, so their frames show against the sky, the cruise liner has light on its decks, and a building 24 m or taller gets a wide lamp out in front that catches its upper floors. The moon also lights the roofs more than the ground, and trees and bushes keep enough light that they don't turn into black patches. The palace, churches, cathedrals and tall monuments get an even, warm wash of light from the ground all round them, and the palace also has lamps on its balconies and roof. The modern skyscrapers, the crystal cathedral and the pyramid are floodlit from the bottom up, and factories and distilleries have lamps on several sides, so the big plain buildings don't sit in the dark. Attractions and hotels get a fainter wash, so the places worth looking at stand out more than the homes do. The colonial fort, museums and excavation sites are lit from below, so they get darker toward the top. The last two are only lit while someone works there, and the spot a tour office sends its tourists to gets a light while the office has guides. With all buildings lit, doors are lit, the water park and the zoo are lit inside, gardens get a gentle glow, fountains are lit from the water and statues from the ground, and farm fields get a faint light so the crops don't turn black. In a big city, zoomed far out, all these lamps cost some frame rate, and *Attractions only* or *Off* gets it back.

Buildings added by other mods are lit by the same rules, worked out from the shape of their models.

Cars near the camera get headlights that light up the road ahead of them.

As for the dark itself, *Night darkness* on the *Visuals* page has five steps, and the mod starts on the third one, *Dark*, so the lights have something to stand out against. The game also goes from sunset straight to morning, so there's a setting called *Nights* that decides how much of each day is night, anywhere from none of it to all of it.

## Building colors and styles

Each apartment block and tenement picks a color by chance and keeps it, and the apartments get painted in stripes. If you don't like the one it got, there's a *Repaint* button on the building's panel. You can have homes and public buildings painted as well, or turn it off.

The painted apartments also have lit windows at night. There's also a setting that gives each new apartment building a random style, with or without the gray ones.

## Arabic, Russian and Chinese translations

Here are some of the game's messages in Arabic, Chinese and Russian.

![An in-game message in Arabic](screenshots/arabic.jpg)

![An in-game message in Chinese](screenshots/chinese.jpg)

![An in-game message in Russian](screenshots/russian.jpg)

The game wasn't sold in these three languages, and now its texts can be read in them. Pick one under *Mod Options > Language and Fonts > Language*, and it takes effect the next time you start the game. Arabic reads from right to left, and the voices are English.

The same list has the game's own languages too, as many as you have installed, so you can switch between, say, English, French and German without leaving the game's menus to run another program. On Steam, which downloads one language at a time, choose that one in Steam's settings for the game.

The mod's own menus come in English, German, French, Spanish, Italian, Polish, Korean, Russian, Japanese, Chinese and Arabic. The new almanac page has all of those except Chinese and Arabic, and the new citizen thoughts are in English, German, French, Spanish, Italian, Polish, Korean and Arabic.

Every language except English is a machine translation. Corrections are welcome, one line at a time, and you can write to us in your own language. The files are ordinary text in `language/` here, or `megamod\language` in the game folder, and anyone can change them.

If you'd rather keep your changes separate from the mod's files, put `.txt` files in `%APPDATA%\Tropico 4\megamod\Translations\<language>\` (like `German` or `French`). Write the old line first and the new one right under it, leave an empty line before the next pair, and start a note with `#`. This works on what the mod itself writes, and not on the game's own texts.

## Difficulty and game rule settings

The pause menu has a new *Mod Options* entry with about seventy options in groups, and each group fits on one page. The difficulty ones are these:

- All costs, all income, rebel recruits, crime and the invasion threat can each be turned up or down.
- The game can get harder with the years, with what you earned last year or with what's in the treasury.
- Building cost, upkeep, blueprints, edicts, export prices, foreign aid and tourist spending are separate settings.
- Happiness, election support, immigration, pollution and how often rebels attack can be changed too.

And these are some of the rules you can tweak:

- How many edicts can be active at once.
- What the police do when they catch a robber.
- How much people drive their own cars, down to not at all.
- How many of the new people are gay. The game's own number is 20%.
- How steep a road can be, and how much closed-off land you can build on.
- How finely buildings move and turn when you place them.
- How long buildings take to build and how much power a wind turbine makes.

Everything about difficulty starts at the game's own value. There are five presets on the first page if you don't want to go through it all:

| Preset | What it does |
| --- | --- |
| Recommended | This is what you start with. You get the fixes, the better graphics, painted buildings and freer building. The game's rules stay as they were, except that cheating no longer wipes your score. |
| Cozy | It's a relaxed game with no disasters or money worries, cleaner air, colorful homes and calm music. It turns off achievements. |
| Default | It's everything the way the game shipped, bugs and all, except that the bigger interface stays. |
| Free Building | Buildings and blueprints are free and can go almost anywhere. |
| Easy on the Eyes | There's no camera shake or lightning flashes, there's less haze, and messages stay longer. |

You can save presets of your own on the *My Presets* page, and load, save over or delete them there. Each of the game's player profiles has its own options and presets, so two people on one computer don't change each other's settings. Language and touchscreen mode are the same for everybody.

The pause menu also gets *Cheats*, which puts the game's own 33 cheats on one page.

## Weather, time of day and disasters

Time and weather sit in a second column on the *Visuals* page, so you can see what your city looks like at every hour, wet or dry, while you set the rest. The interface gets out of the way while that page is open, and the rain keeps falling even though the game is paused. You can hold the sky at any of twelve times of day, and pick clear, cloudy, light rain, rain, heavy rain or a storm to go with it. There are nine ready-made mixes too, like *Morning rain* or *Endless sunset*. If you like the sound of rain and don't want to look at it, you can have just the sound, and on the *Game Rules* page random disasters can be switched off. Raindrops start out darker than the game's so they're easier on the eyes, and only half as many fall, which you can change.

## First person view, touchscreen and comfort settings

*First Person* in the pause menu (or press F) lets you walk around your city on foot, starting from the last place you clicked. You move with W A S D or the arrows, hold Shift to go faster and look around with the mouse. If you stop at the little window of a citizen, a tourist or El Presidente, you can see through their eyes, on foot or in their car, with their thoughts in a box at the side.

![The Ferris wheel at night, seen from the street in first person, with an airship overhead](screenshots/first-person.jpg)

![The roller coaster at night in first person, lit from the ground](screenshots/first-person-coaster.jpg)

Touchscreen mode lets you drag the map, gives you large buttons, and places buildings in two taps, where the first one shows it and the second one builds it.

There are also settings for faster game speeds, zooming out farther, gentler camera shake, softer lightning, how long messages stay up and when buildings turn see-through. With the game's own *Colorblind Mode* on, the almanac charts use colors that are easier to tell apart.

## Music and your own songs

The *Music* page lists the game's thirteen songs, and you can tick the ones you want and click one to hear it. *Chill* skips the two most intense ones.

Your own `.ogg` and `.wav` files can play along with the game's songs or instead of them. `Add Your Own Music.cmd` opens the folder for them and makes `.wav` copies of `.mp3`, `.m4a`, `.wma` and `.flac` files.

## Twitter and Facebook removal

The buttons that posted to Twitter and Facebook are gone from the menus, along with the account settings and links. The game itself, edicts included, is as it was. It's on to start with, and you can switch it off under *Mod Options > Comfort > Remove Twitter and Facebook*.

## New almanac pages and chart fixes

The People tab gets a page called *People in Need* that counts people one by one, so you can see who's without a home or work, who's poorly fed, who has no good health care and who's unsafe. It shows how many were helped in the last twelve months and how many are back in the same need. Behind it there are pages about where people live, jobs, and who's in prison and how they're doing once they get out.

The charts are fixed too. The free housing chart was really drawing the number of homeless, *Top Import* was drawing exports, and in cities older than 40 years the lines didn't match the years under them.

## Citizen thoughts and names

There are about 3,300 new thought lines, and what someone thinks comes from what's true for them, like their pay, their rent, their family and their age. They remember things too, so if something keeps happening, or it stops, or it's gone on for years, they'll say so. Some of what's on their mind is about nothing in particular, because nobody thinks important things all day. A person's panel now keeps their last thirty thoughts, and you can scroll through them.

There are also 1,826 more names, mostly from around the Caribbean.

## Roads and traffic changes

You'll get fewer "The terrain is unsuitable for construction" messages, because roads can run along steeper hillsides. With the program fix they can also cross the invisible no-build areas the map makers painted.

Cars keep junctions clear and pull away sooner, and they plan a new route around a jam. In two jammed test cities about a quarter more trips got finished in the same time.

## Technical improvements

- The game program can be patched so that large text doesn't crash it. The same patch stops a crash that happens when a shader loads after the game is using more than 2 GB of memory. If you don't want `Tropico4.exe` changed, `faultrep.dll` does the same thing in memory, and that's the way to do it on Steam.
- There's a borderless full screen, under *Options > Visuals > Resolution > Borderless*, and *Scene Resolution* draws the 3D picture smaller while the interface stays full size.
- The three opening screens skip themselves.
- There's less stutter from the second time you play, because the game was throwing its saved shaders away every time it started.
- A first start uses your desktop's resolution instead of 1024x768.
- Other people can add their own options to *Mod Options* by putting `.lua` files in `%APPDATA%\Tropico 4\megamod\Add-ons`.
- The mod keeps the last five versions of your profile, your settings and your list of profiles in `%APPDATA%\Tropico 4\megamod\backups`, and puts a good copy back if a crash leaves one half written. The copies are plain text, and if you ever had the game remember an online password it's in them, so don't attach them to a problem report.
- `Reset Graphics Settings.cmd`, in the game's `megamod` folder, puts the video options back the way they were on a first start, for when the picture is wrong and you can't fix it from inside the game.

## Bug fixes in the game

These are bugs in the game itself that the mod puts right.

We couldn't find anyone reporting or fixing these:

- When a police officer arrests somebody, the officer's own children are upset that a member of their family got arrested, and the prisoner's children don't think anything of it.
- A skilled trucker carries no more than a beginner.
- The Arrest edict promises 5 years, and the sentence really depends on the prison.
- The free housing chart draws the number of homeless.
- The *Top Import* charts draw exports.
- The *Tourists* page shows the average size of a group instead of the number of tourists.
- The threat level charts leave out every rebel who's indoors.
- In a city more than 40 years old, every almanac chart has the wrong years under it.
- The top of a chart jumps from 1,000 to 5,000, so a town of 1,300 lies flat in the bottom quarter.
- With add-ons installed, the game throws its saved shaders away every time it starts, which makes it stutter.

And these too:

- A city can crash the game while it loads at 4K, because any letter drawn taller than 64 pixels does that.
- Some text goes missing at 4K.
- In a big city using more than 2 GB of memory, buildings go invisible or the game crashes.
- Crime starts where people feel safe instead of where they don't.
- Points on the almanac charts sit a few pixels off.
- The *Night* look has no night sky.
- A first start on a large screen comes up at 1024x768.
- With Same-Sex Marriages passed, gay and straight people marry each other.
- A crash can leave your settings or your profile half written, and the game then starts over without your progress.

The [modding guide](docs/TROPICO-4-MODDING-GUIDE.md#bugs-in-the-stock-game) has the file and line for them, and some smaller ones. The fixes to the game's rules and charts have their own switches under *Mod Options > Fixes and Extras*, and the crashes on large screens need the program fix.

## Old buildings in Modern Times

In the game as shipped, a new building from Modern Times takes the old one off the build menu for good. With the mod you can still build the old one. Open a category in the build menu where something has been replaced and click *Show old buildings* at the bottom, and the old ones come back in their old places. Click *Show new buildings* to switch back. An old building that burns down or blows up also leaves its outline behind, so you can put it up again.

This is on to start with, and you can turn it off under *Mod Options > Building > Keep old buildings*. The *Default* preset turns it off too. Your save keeps the game's own list of what's been replaced, so nothing changes for good.

## How to install the mod

1. Quit the game, download the `Tropico-4-Megamod` zip from [Releases](../../releases) and unzip it anywhere.
2. Double-click `Tropico 4 Megamod Setup.cmd`. It finds a GOG or Steam install, or asks you where the game is.
3. Type `A` and press Enter.

Windows may warn you before it runs a downloaded script, and some antivirus programs distrust a `.dll` that changes a game in memory. Both files are open to read, the script as it is and the `.dll` as source in `patch-dll`, and you can untick the program fix if you'd rather.

Setup is a PowerShell script you can open and read. It only goes online when you ask it to check for an update. It needs Windows 10 or 11.

It copies the mod's script files into the game folder and doesn't modify any `.hpk` archive. The program fix changes the exe after backing it up and checking the backup, or adds `faultrep.dll` next to it. Where it changes the exe, it leaves the `.dll` there too as a spare, which does nothing unless a repair puts the original exe back. And the painted apartments and the night shading add a few files made from your own game's files. For the night shading the game's ready-made shaders are renamed too, so the game builds them again the first time you play, and it may hitch for a while then. Everything it did gets written to `what-was-changed.txt`. You can run Setup again to add or remove parts, and uninstalling puts it all back.

Your saved games are left alone. A game saved with the mod still loads without it, but some settings, like price rules, a held sky and god mode, get written into the save by the game itself. So pick the *Recommended* preset and save once before you remove the mod.

If you'd rather copy files by hand, the zip has a folder called `Manual install (copy contents into game folder)`, which gives you everything except the program fix, the painted apartments and the night shading. There's also `install-deck-linux-mac.sh` for a Steam Deck, Linux or a Mac.

## Updates

Open *Mod Options > Updates and Reporting Problems* and click *Check for updates*, or double-click `Update Tropico 4 Megamod.cmd` in the game's `megamod` folder. It looks for the latest release here on GitHub and tells you if there's a newer one. If the game is running, it asks before it saves your city, closes the game, installs the update and opens your city again. It keeps the parts you picked, and the version you had goes into `megamod\previous`.

## Reporting problems and translation mistakes

Problems go in an [issue](../../issues), and questions and ideas go in [Discussions](../../discussions). The *Updates and Reporting Problems* page in *Mod Options* opens a new issue for you with your version, screen and changed settings filled in. Nothing gets sent until you send it.

Write in whatever language you're most comfortable in, because that's better than careful English with half the story left out.

If something looks wrong, try the *Default* preset first, or turn off ambient occlusion and sharpening if it's the picture. The [developer notes](docs/DEVELOPING.md#symptoms-likely-causes-and-where-to-look) have a table of symptoms and where to look for each one.

## Modding guide for future modders

The [modding guide](docs/TROPICO-4-MODDING-GUIDE.md) is what we learned about the insides of the game: where things are, which settings really do something, which ones look like they should and don't, and what trips people up. Each fact says whether it was measured, read in the game's code or guessed.

The [developer notes](docs/DEVELOPING.md) cover this mod, with how each part works, what's in each folder and how to run the tests. There's an [example add-on](docs/examples) if you want to add an option of your own.

## A note from me

Hey, I'm not a coder, I'm a tinkerer. But mostly I just love this game, it's in my Pantheon of favorite games, and I thought I would just give something back to one of my Pantheon.

This started last week with me wanting the UI to scale properly on a 4K display, and I would add a few quick features while I was there and the AI was poking through it. A few quick features turned into a weeklong obsession, cramming everything I could think to cram into it.

I'm sure the Chinese, Arabic and Russian translations are all very AI looking and made any number of offensive choices. Let me apologize in advance and disclaim anything that sucks. I don't speak those, but hopefully the translation is serviceable. In all sincerity, I'm not trying to offend anyone's country or religion. At least not any more than Tropico already does.

If there's anything you don't like, I've made all the text files wide open and available for anyone to read and alter as they please.

I took whatever pains my limited human brain could think of to make everything in the project as good and useful as I could.

This is some of the most lovingly made AI slop you'll encounter.

Anything can be turned off, turned on, modified. If I made any mistakes and/or I never update it again, I'm leaving everything you need to update, improve, or expand this mod. And hopefully provide some ideas about making mods of your own for this or other games.

## Credits and license

Written with a great deal of help from an AI coding assistant (Claude, by Anthropic). Thanks to Haemimont Games, and to the TropicoModding.org community, whose mods showed that the game loads loose script files from a DLC folder.

There are no files from the game here and nothing from anyone else's mod. The texts in `language/` are translations of the game's own writing, which belongs to its publisher. Tropico is a trademark of its owners, and this is an unofficial fan project.

The fonts in `fonts-src/` are other people's work under the SIL Open Font License, each with its license beside it, and `fonts-src/SOURCES.md` says where they come from.

Apart from those translations and the fonts, everything here is free to use, share, change and build on. See [LICENSE](LICENSE).

Also check out my ethics promptifesto at https://github.com/emulable/bodies-first-ethics. It explains why politics should start at bodies and nowhere else.

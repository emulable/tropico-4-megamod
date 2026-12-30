TROPICO 4 MEGAMOD                                                      v4
=========================================================================

Tropico 4 was built for the screens of 2011, so on a 4K monitor its
buttons and text come out at a quarter of their size, and the usual advice
is to drop down to 1080p. Tropico 4 Megamod draws the whole interface and
the mouse cursor big and sharp instead, at 4K and just as well at 1440p,
ultrawide or 8K. And while it was in there it picked up a handful of old
annoyances too, like the logo screens you have to click through, the
stutter, the short view distance, roads that refuse perfectly good ground,
traffic jams, and almanac graphs that have been showing the wrong numbers
(and in an old city the wrong years) since 2011.

Three parts add something new where nothing was broken. The almanac gets
pages that count the people in need one at a time, because the game only
shows you averages. The citizens get more to say when you click them,
about 3,300 new lines picked to fit whoever is saying them, along with
some 1,800 more names from all over the Caribbean. And the pause menu gets
a page of options for the days when El Presidente would rather not hear
the word "budget", where one click on "Cozy" makes the island a happy,
handsome, unhurried place that forgives nearly everything.

It was made and tested on the latest GOG version (1.06.345, as of December
2026) with all DLC. The Steam version has had much less play and other
combinations of DLC none at all, so please say how it goes. If your game
is a different version, Setup tells you so, and "What has been tested"
further down has the details.


HOW TO INSTALL
--------------

1. Quit the game and unzip the download anywhere you like. Unzip the whole
   folder, because Setup can't run from inside the zip.

2. Open the "Tropico 4 Megamod" folder and double-click
   "Tropico 4 Megamod Setup.cmd".
   Windows may ask whether you trust a file from the internet. Setup is
   an ordinary text file (scripts\setup.ps1), so open it in Notepad first
   if you want to see exactly what it does. It never goes online, and it
   needs Windows 10 or 11.

3. Setup finds your game (GOG or Steam, and if it can't, it asks for the
   folder) and shows twelve parts:

     1  Bigger interface on high-resolution screens
     2  Bigger mouse cursor, with a shadow
     3  Graphics: high detail from the first start, two more levels for
        Visibility Distance and Shadows, softer lightning
     4  Start-up: your screen's own resolution, no clicking through
        logos, less stutter
     5  Roads: fewer "terrain is unsuitable" refusals
     6  Traffic: cars keep junctions clear, fewer jams
     7  Almanac: People in Need, where people live, jobs
     8  Citizens: far more thoughts, and more Caribbean names
     9  Pause menu: Cheats, Mod Options with presets and music, and
        First Person
    10  Game program fix: large text without crashes, borderless full
        screen, roads across painted no-go areas
    11  Painted apartments: every block gets its own wall color
    12  The fix of part 10 without changing Tropico4.exe

   Everything starts switched on, with part 10 or part 12 depending on
   your copy (10 for GOG, 12 for Steam). Type a number to switch a part
   off if you don't want it, then type A and press Enter. Nothing is
   changed before that.

   Setup talks in your Windows display language if it's one of these:
   English, French, German, Italian, Spanish, Polish, Korean, Japanese,
   Russian, Chinese or Arabic, and in English otherwise. Type E to switch
   to English. For another one, start it from a command prompt with
   -Language, for example

      "Tropico 4 Megamod Setup.cmd" -Language de

   where the choices are en fr de it es pl ko ja ru zh ar. Windows'
   console window can't draw Arabic properly, so in Arabic the screen
   stays English, Notepad opens a sheet in Arabic that explains the menu,
   and the record of changes (what-was-changed.txt) is written in Arabic.

4. Start the game.

About part 10. Parts 1 to 9 only add script files to the game folder, but
part 10 changes 16 small places inside Tropico4.exe, the game program
itself. Setup makes a backup copy first and checks it, and it can put the
original back at any time. If you'd rather leave the program alone, use
part 12 instead or switch both off. Everything else still works, and
"Without part 10" below says what you give up.

Where part 10 changes the program, Setup also leaves faultrep.dll (see part
12) beside it as a spare. It does nothing there. If a repair puts the
original Tropico4.exe back, it makes the same fix in memory, so nothing is
lost. Taking part 10 out removes it too. Setup's menu shows it as "spare"
at part 12. If you want part 10 without that file, type 12 in the menu
before you apply. Setup remembers your choice, and typing 12 again brings
the spare back.

About part 12. This is the same fix, made in the computer's memory while
the game runs. It adds one file, faultrep.dll, beside Tropico4.exe and
changes nothing else, so deleting that file removes the fix. The game
already loads a Windows file of that name (the crash reporter), and this
one passes that on. ReShade and other picture or sound mods leave the name
alone. Use it if you'd rather keep your Tropico4.exe as it is, and on
Steam it's the only way, because Steam's program file is locked. Only one
of parts 10 and 12 is on at a time. It writes what it did, or why it did
nothing, to exe-patch.log in the game folder, and its source is in the folder patch-dll on the
project's page. Some virus scanners distrust any DLL that changes a
running program.

About part 11. The mod comes with none of the game's art, so Setup reads
the apartment pictures and material tables from your own game and writes
seven new files into the folders Materials and textures. The game's own
archives aren't changed. With this part on, apartment walls are white and
gray wherever no color is on them, and switching it off brings the game's
own walls back. After a game update, run Setup again. If another mod has
already put files of the same names into those folders, Setup leaves them
alone and leaves this part out, and the menu names the files.

About parts 7, 8 and 9. Parts 1 to 6 repair or enlarge what the game
already had, while these three add something of their own. Part 9 leaves
the rules of the game alone until you pick one, but it does start you off
with a nicer picture and a finer building tool (see "Recommended" below).
If you want the game exactly as it was written, switch them off. The one
thing that leans on them is part 11, because its colors are picked by
part 9.

Installing by hand, without running any script: copy the CONTENTS of the
folder "Manual install (copy contents into game folder)" into your
Tropico 4 folder, the one that holds Tropico4.exe. That gives you parts
1 to 9, since painted apartments and the program fix need Setup. (Setup is
still useful for one thing, "Add Your Own Music.cmd".)
To remove them later, delete these fifteen files wherever they appear
inside the game folder: ui4k.lua, t4cursor.lua, t4gfx.lua, t4start.lua,
t4roads.lua, t4traffic.lua, t4people.lua, t4citizens.lua,
t4citizens_lang.lua, t4rules.lua, t4walk.lua, t4touch.lua,
t4fonts.lua, t4_lang.lua, t4_rtl.lua. The "4K UI Scaling" folder that came
with them holds the fonts and the three added languages, and it can go
too.

The releases page also has a files-only download, for when Windows or an
antivirus program won't let the installer or the .dll through. It has no
program of any kind, so it leaves out more than copying by hand from this
one does, the bigger interface among it. Its own readme has the list.


STEAM DECK, LINUX, MAC, ANDROID
-------------------------------

The mod has only ever run on Windows. What follows comes from reading its
code and other people's reports, so it should be right, but nobody has
tried it. If you do, please say how it went.

Setup needs Windows, so the mod goes in by hand, which gives you parts 1
to 9. Part 10 changes the game program and part 11 is made by Setup, so
both stay out, and "Without part 10" below says what is missing then.

Steam Deck and Linux

1. In Desktop Mode, unpack the download, open the folder in the file
   manager, right-click an empty spot and choose Open Terminal Here.
2. Type

      sh install-deck-linux-mac.sh

   and press Enter. If it says it did not find the game, put the game's
   folder after it, in quotes. (Steam shows the folder if you right-click
   Tropico 4 and choose Manage > Browse local files.)
3. Start the game. On the Deck's own screen, set Options > Visuals > UI
   Size to 140%, 150% or 160%. The smaller steps change nothing there,
   because at 800 lines the game already has less room than it wants.

If the screen is black or the city looks wrong, the game may be missing
Microsoft's d3dx9, which it needs for its effects with or without this
mod. The usual cure is the program Protontricks, with the command

   protontricks 57690 d3dx9

If that doesn't help, choose the preset Default in Mod Options, or turn
off Ambient occlusion and Sharpening on the Visuals page.

For the controls, pick a Steam Input layout made for keyboard and mouse.
Esc opens the menu with the mod's pages, and F walks in First Person.
Leave through the game's own Exit instead of Steam's, or the game won't
get to keep what it prepared for a quicker next start.

Your saves, settings, music and fonts are in
~/.local/share/Steam/steamapps/compatdata/57690/pfx/drive_c/users/
steamuser/AppData/Roaming/Tropico 4
(one line). Steam deletes that folder if you delete the game's Proton
files, so keep a copy. To take the mod out again:

   sh install-deck-linux-mac.sh remove

The script was written on a Windows PC and hasn't been run on a Deck, a
Linux machine or a Mac, so please tell how it went. Copying by hand works
too: put the contents of the folder "Manual install (copy contents into
game folder)" into the game folder and merge the folders.

Mac. In CrossOver or Whisky it is the same as on Linux, with the same
script, run from Terminal. If you copy by hand instead, choose Merge and
never Replace, because Replace throws the game's own Packs folder away.
If Merge isn't offered, hold the Option key. The Mac version that was
sold in 2013 is a different program, and whether it reads the mod's files
is not known.

Android. There are programs that run Windows games on a phone or tablet,
and there it is the same as on Linux again. Turn on Touchscreen mode in
Mod Options.


HOW TO USE
----------

Mostly you just play, because there is nothing to switch on.

The interface. On any screen taller than 1200 lines (1440p, 4K, and up)
the menus, panels, buttons and text are drawn as large as they are at
1080p, and sharp instead of blurry. If you want it bigger still, go to
Options > Visuals > UI Size and pick 100%, 120%, 140%, 150% or 160%. At
150% and 160% the very tallest panels run a little past the edge of the
screen, which breaks nothing and is simply more than the game's design
has room for.

The screen. On its first start the game now takes the resolution of your
desktop, and if that start never gets as far as a picture, the next one
tries 1920x1080 and then smaller. Options > Visuals > Resolution has a new
entry, Borderless, which is a window without a frame that fills the whole
screen, so you can switch to another program without the screen going
black. It is always as large as your desktop. (It needs part 10 or 12, and
the gamma setting only works in real full screen.)

If your screen is sharper than your graphics card is strong, set Scene
Resolution on the same page to less than 100%. The 3D picture is then
drawn smaller and stretched, down to a third, while the menus and the text
stay as sharp as they were. The game had three steps of this under the
names Low, Medium and High, and now there are five that say what they are:
33%, 50%, 64%, 80%, 100%.

The mouse cursor. It grows with the interface, so it is as large next to
the buttons as it was at 1080p, and it gets a soft shadow so that it
doesn't get lost on bright sand. Options > General has two new settings.
Cursor Size goes from 50% to 200% of that automatic size, or Original for
the size the game ships with, and Cursor Shadow is On or Off. Original
with the shadow Off is the game's own cursor, untouched.

Graphics. Options > Visuals > Visibility Distance and Shadows each have
two new levels above Ultra, called Extreme and Maximum. Trees, crops and
small objects stay real much further out, and the ground stays sharp
across the whole view. They cost some speed in a big city, so try them and
see. The Detail list has two new choices too. Ultra sets everything to
the game's own highest level, with full-size textures and sharp ground as
far as you can see, and it is what the mod starts with on any graphics
card made since about 2011. (The game starts all of those on Low, and the
story is below.) Max goes one further, with the largest shadows and every
distance as far as it goes. If you have played before, your own settings
stay as they are, so pick Ultra yourself. Most changes show right away,
but textures don't, because the game sets its texture memory aside while a
city loads. The options screen says "Reload to apply" below that list
until you load again.

Lightning. This is part 3 as well. In heavy rain the game lit every flash
by turning the picture white, and it threw the dice for a new burst so
often that at the fastest speed one came every second and a half. Now a
flash is a quick brightening that fades in and out again, about a fifth
of a second in all, so you can still see the island through it, and a
burst comes about every forty seconds, whatever the game speed. The
thunder follows as before. If a flash of any size bothers you, Mod Options
> Comfort > Lightning flashes has "Gentle glow", where the light swells
and fades like an old lamp switched on and off, a little over half a
second in all, and never comes twice within five seconds. It is gentle,
but nobody has tested it with people whom flashing light makes ill, so if
that is you, choose "Off" in the same list.

Starting up. The publisher logo, the developer logo and the title movie
pass by themselves, and from the second session on there is less stutter
when you first look around (the story is below).

Roads. Lay them as always. Fewer stretches come back with "The terrain is
unsuitable for construction", though water, real cliffs, buildings and
rocks still stop a road.

Traffic. There is nothing to do. Cars stop blocking junctions, queues get
going quicker and jams thin out. Your saved games aren't changed, so a
save made with the mod loads without it, and the other way round.

Four old bugs. Part 9 also puts right four mistakes of the game's own.
They are under Mod Options > Fixes and Extras > Game bug fixes, which is
on unless you turn it off. Skilled truckers now carry more, up to double,
because the game worked out the bigger load and then loaded the plain one
anyway. Crime now starts where people feel unsafe, since the game had that
roll the wrong way round. An arrest upsets the prisoner's children, where
it used to upset the children of the officer who made it. And the Arrest
edict no longer promises 5 years, because the sentence depends on the
prison.

The almanac. Six old mistakes in its graphs are put right, and all of them
come with part 1. On the Economy page, the graph for "Open Housing Family
Slots" now shows homes with room for a family, while in the untouched game
it shows the number of homeless people a second time. On the Threat Level
page, the graphs now count rebels and criminals in hiding, as the numbers
beside them always did. For these two, months that passed before you
installed the mod keep the old numbers, so in an old save the graph comes
right from the year you installed. On the Top Import page, each line now
draws what you imported, where it used to draw what the same goods earned
as exports. The Tourists page now counts tourists, where it used to count
how many came off the average boat. Those two pages are right for old
years too. The lines of every graph now sit at the height their numbers
say, and in a city more than forty years old they sit over their own
years (the untouched game doesn't draw the newest years at all).

The graphs also use their space better. A graph begins just before its
first line has something to show, and its scale fits its numbers, because
the game goes from 1000 straight to 5000 and that leaves 1300 Tropicans
lying along the bottom. Zero is always on the graph and percentages still
run to 100, so nothing looks bigger than it is.

To have the game's own graphs back, turn off Chart fixes in Mod Options,
which takes the color-blind colors with it. To switch one at a time,
change fix_housing_graph, fix_graph_history, fix_graph_lines,
fix_graph_years or fit_graphs to false near the top of
4K UI Scaling\mod\ui4k.lua, save, run Setup again and choose A.

Saves from other countries. A saved game keeps a few almanac lines in the
language of whoever saved it, so if you load a Russian island in an
English game, the US likes El Presidente for "+?????????". Those lines,
under Factions and Foreign, are now written again in your language when
the save is loaded, and so is what a used cheat says of itself on the
Cheats page. Old messages and foreign contracts in such a save stay as
they were written.

People in Need. Open the almanac and go to its People tab. There is a new
last row, "People in Need", and its page is what the tab shows on the
right until you click something else, in an old save too. It counts the
islanders who are without a home (a shack doesn't count as one), without
work, poorly fed, without good health care, or unsafe, each with an arrow
against last year. Below that it says, for the last twelve months, how
many were helped, how many are back in the same need after being helped
once, and how many left the island or died still waiting. Click any row
for a short note with the particulars, such as which buildings people
moved into, how long the longest wait has been, or the rule that keeps a
family out of an empty home. Two rows open reports written from the
numbers, "Report on Needs Met" and "Report on Needs Unmet", and "Help That
Lasted a Year" says how many of the helped were still all right twelve
months later. The page changes no rule and no number of the game's own. It
starts counting in the first full month after you install it and keeps its
count inside your saved game, and such a save still loads without the mod.

Where People Live is one click further, on the same page. It sorts
everyone by the ground their home stands on, which is high crime, safer,
in between or polluted. Click a row to see who those people are, how many
of them are children, what they earn and what kind of building they live
in. "Who Lives Where" puts the lowest-paid third of your workers beside
the best-paid third.

Incarceration is the last row of the same page. It counts the people in
your prisons, dungeons and labor camps, and it counts them as neither a
need nor a kind of help. "The Year Before Prison" shows what they had gone
without in the twelve months before they went in (a home, work, food, a
doctor, safety, schooling), beside the same numbers for everybody else.
"After Prison" shows how those you let out are doing, whether that is a
job, a home, or a cell again. You can draw the prison line on one graph
with People in Need, Without Work and high-crime areas, and see which of
them move together.

Jobs. The Economy tab's Unemployment page has four new rows for the last
twelve months: jobs created, jobs lost, people who found work, and people
who turned to crime. Click a job row and it tells you which buildings did
the hiring, and which did the other thing. Crime is kept as a line of work
of its own, since most of the people in it are making a living after the
ordinary kind didn't work out. So they aren't counted as without work, and
nobody claims to have found them a job. A click on that row shows how long
they had been looking first.

Cheats and Mod Options. Press Escape and the pause menu has three new
lines. Mod Options is right below Options (and in the main menu as well),
while Cheats and First Person are further down.

Cheats lists all 33 of the game's own cheats on one page. They have been
in there since 2011, every one named and explained, but on a PC nothing
showed them. Click a name and it is done, and what you have used turns
green. As always, a cheat costs that game its achievements. Nobody will
stop you to ask first, because it says so at the foot of the page. Back
returns to the pause menu and Close to the city.

Mod Options is new. There are about seventy options in it, and you don't
have to look at a single one, because the first page has five presets:

  Cozy               A happy, handsome little city at an easy pace.
                     Houses fit on nearly any ground, roads climb,
                     turbines make double the power and the air is much
                     cleaner. Each new apartment block looks different
                     from the last, and none of them is gray. People are
                     a bit happier, walk the short trips and take the
                     metro. There are no disasters, rebels or elections,
                     the music is calm, the lightning glows and never
                     flashes, and the treasury refills itself. (That is
                     the game's god mode, and the game gives no
                     achievements while it is on.)
  Recommended        This is what you start with. All of the mod's fixes
                     are on, and the picture has ambient occlusion, light
                     sharpening, colorful dark nights, soft lightning and
                     lit buildings after sunset. Buildings move and turn
                     in finer steps. The rules of the game are the game's
                     own.
  Default            Everything the way the game shipped, traffic jams
                     included, for anyone who is fond of them. The bigger
                     interface is the one thing that stays.
  Free Building      Buildings and blueprints are free and can go almost
                     anywhere, with the finest placing and turning and a
                     random style for new apartment blocks.
  Easy on the Eyes   No camera shake or lightning flashes, less haze,
                     and messages stay longer. Changes nothing else.

"Undo" takes back the last preset. Cozy leaves the Visuals page and the
Time and Weather page alone, apart from turning random disasters off, and
it leaves Zoom out and Building transparency alone too.

You can save presets of your own on the page "My Presets". Type a name, or
leave the box empty, and press SAVE NEW. Later you can use a preset, save
over it or delete it. Each of the game's player profiles (you pick one on
the main menu) has its own options and presets, so two people on one
computer don't change each other's settings. Language and touchscreen mode
are the same for everybody.

The rest is sorted into groups, down the left side. "All Options" has
everything in one list, and "Changed" shows only what you have changed,
so nothing you switched on in March can hide from you in June. Type in
the box at the top right to search every option by any word. Each option
is a list to pick from, and the ones you have changed from Recommended
are in red. "Default" always means the way the game shipped.

  GAME RULES             how hard the whole game is. All of it starts at
                         the game's own values
  All costs              50% to 1000% of what the government pays:
                         building, upkeep, blueprints, edicts, wages,
                         imports. It goes on top of the Economy page,
                         and what is free there stays free
  All income             50% to 300% of what the government earns
  Rebel recruits, Crime  none, or up to 300%. Above 100% the game rolls
                         its dice more often, so 150% is not quite half
                         as many again
  Invasion threat        off, or a superpower that loses patience twice
                         as fast
  Edicts at once         a limit of 2 to 10 on active edicts, not
                         counting one-time edicts. None is switched off
                         for you
  Harder with the years, with income, with treasury
                         costs rise as you go: with the years played,
                         with what you earned last year, or with the
                         money you hold. Gently, steadily, slowly at
                         first and then fast, or steeply. Up to ten times
  Harder on unrest too   the same rise for rebel recruits and crime. On,
                         unless you turn it off

  PEOPLE AND POLITICS    most of these go both ways, for an easier game
                         or a harder one
  Immigration            half as many newcomers, up to three times
  Happiness              everyone 10 or 20 points happier, or less happy
  Election support       everyone 10 or 20 points more likely to vote
                         for you, or less
  Rebel attacks          half as often or twice as often. It doesn't
                         make rebels. You do that
  Police and robbers     when they meet, it is always an arrest, or
                         always a shot. The game rolls dice
  Pollution              none, up to 300%. It takes a few months to show
  God mode               no elections, rebels, coups or invasions, and
                         your money refills each month. Turns off
                         achievements
  Keep score when cheating
                         a cheat no longer drops your mission score to 0
  Private cars           fewer: people walk short trips and use the metro
                         more. None: only trucks, police and other work
                         vehicles drive. Metro stations are cheaper and
                         there from the start instead of 1981 (the metro
                         needs Modern Times). With no cars, build plenty
                         of them. In one test city people made about a
                         tenth fewer trips with six stations, and only
                         half as many with none

  ECONOMY
  Building cost, Building upkeep, Blueprint cost, Edict cost
                         from 0%, when the treasury minister goes on
                         holiday, to 300%, when he comes back
  Export prices          50% to 200%. Import prices move with them
  Foreign aid            0% to 300% of what the US and the USSR send.
                         The game sends nothing to an island that has
                         $50,000 or more
  Tourist spending       50% to 200%
  Wind turbine power     50% to 300%

  BUILDING
  Where you can build    opens the land that maps keep closed for no
                         reason you can see, then steeper ground. Back
                         at Default the land closes again, unless you
                         have built on it
  Roads in more places   on land the map keeps closed, and along steeper
                         hillsides. This one is on from the start
  Road slopes            steeper, very steep, or no limit at all. No
                         limit means no limit. The road will be built,
                         and whether anyone should drive on it is between
                         them and their God.
  Placing buildings      move a new building in steps of 1 m or 10 cm
                         instead of 3 m. It starts at 1 m
  Rotating buildings     turn it half as far each time, so there are
                         sixteen ways to set down a house instead of
                         eight, or by 5 degrees. It starts at half
  Construction time      a quarter of the time, up to three times. It
                         counts for buildings you place from then on
  Building style         tenements, apartments and condominiums come in
  automation             several styles, but the game builds the same one
                         until you press [ or ]. This picks one at random
                         for each new one, with or without the gray
                         tenements
  Building color         the mod picks a color for each apartment block
  automation             and tenement: terracotta, blue, sage, ochre and
                         so on. Apartments are painted in stripes (that
                         needs part 11 of Setup). "Homes and public" adds
                         houses, schools, clinics, the stadium and the
                         palace. Click a building and choose Repaint for
                         another color. It keeps its color, and it costs
                         nothing

  VISUALS                this page is a narrow one at the left edge, so
                         you can watch the island change as you pick.
                         Back returns to the other groups
  Ambient occlusion      soft shading in corners, under ledges and where
                         a wall meets the ground, stronger under clouds
                         and in rain. The game has its own, switched off,
                         and it is hard to see even when it is on, so this
                         mod draws its own instead. Each of the four
                         levels is darker than the last and reaches
                         farther out, and the top one is meant to be too
                         much for some
  Bloom                  the glow around bright things: off, or the same
                         strength in every weather. The game has its own
                         strength for each time of day and none at sunset
                         or in rain
  Brightness, Contrast   for the island only, so the menus stay as they
                         are
  Building lights        lights up buildings from below, at sunset and at
                         night. "All buildings" is every place where
                         people live, work or visit. "Attractions only"
                         is attractions, hotels, places to go out,
                         landmarks and airports. An airport gets lamps
                         along both sides of its runway, so the planes are
                         lit as they come in. Large open places get lamps
                         all over, and tall buildings are lit to the top.
                         Wind turbines, power substations and the garbage
                         dump stay dark, since no one ever took a photo
                         of a substation. The lights come up slowly while
                         the sun goes down. A city loaded at night is
                         shown once they are there, so the loading screen
                         stays a little longer
  Light brightness       low, medium or high, for those lights. The mod
                         starts on High
  Headlights             cars light up the road ahead of them at sunset
                         and at night. The cars nearest to where you are
                         looking get theirs first
  Color                  stronger or weaker colors, down to black and
                         white
  Colorful nights        the game takes about two thirds of the color out
                         of everything at night. This gives some or all
                         of it back, and nights stay just as dark
  Gamma                  the whole screen brighter or darker, menus and
                         pointer included. It is Windows that does this
                         for the game, and only in full screen
  Haze                   less haze in the distance, or none
  Sharpening             crisper textures and edges, in three levels. The
                         menus and the text are left alone, because they
                         are sharp already
  Night darkness         Slightly dark, Dark, Darker or Darkest, so the
                         city's lights stand out, and the glow on lit
                         buildings is turned up to match. The mod starts
                         on Slightly dark, and Default is the game's own
                         night

  TIME AND WEATHER       (for looks and sound only, since this game's rain
                         waters nothing)
  Weather and time of day
                         one click each: morning rain, a rainy season,
                         rain all day, rain at night, only the sound of
                         rain, or an endless morning, day, sunset or
                         night. It sets Time of Day, Weather and Rain
                         effects for you, or you can mix your own
  Time of Day            stop the clock in the sky at one of twelve
                         times, from 12 AM to 10 PM, two hours apart. The
                         rest of the island carries on, so people still
                         go to work at 2 AM and nobody thanks you for it
  Weather                keep one: clear, cloudy, light rain, rain, heavy
                         rain or storm. It goes with every time of day. A
                         storm has thunder more often and doesn't stop
                         for a disaster, while the other rains take a
                         break
  Nights                 the game's days go from sunset straight to
                         morning. Here you say how much of each day is
                         night, from 0% to 100% in steps of ten. 10% is a
                         short night, 50% is half and half, and 100% is
                         for people who only come out for the nightclubs.
                         Up to 90% you still get a sunset. The calendar
                         runs as it always did. It needs Time of Day on
                         Default
  Rain effects           all of them, no raindrops (the gray light, the
                         mist and the sound stay), only the sound, or
                         only the picture
  Random disasters       off. A mission can still have its own

  COMFORT
  Zoom out               pull the camera back up to twice as far
  Building transparency  how close you can get before a building turns
                         see-through: nearer, farther, or never
  Camera shake           gentler, where the camera sways instead of
                         jumping, or off, where the earthquake still comes
                         and the camera holds still
  Lightning flashes      the game's full white, soft, a slow gentle glow,
                         or none at all
  Message time           messages stay two or three times as long
  Fastest speed          8x or 16x instead of 4x
  Touchscreen mode       for tablets and touch monitors: see below

  MUSIC                  see below

  FONTS                  see below, and the Language option is here too

  FIXES AND EXTRAS
  Traffic fixes, Chart fixes, Game bug fixes, People in Need page,
  Detailed citizen thoughts, More names
                         this mod's own fixes and additions, all on. Turn
                         off any you don't want

A choice works at once and is remembered for every game you start or load,
until you pick another, so there is nothing to save. (Language is the
exception and counts from the next start.) The tutorial and online
challenges are left alone. None of it counts as a cheat, except that god
mode blocks achievements, as it does in the game's own set-up.

Music. The Music page lists the thirteen songs of the soundtrack by name.
Click a name to hear it now, and the tick beside it says whether it is in
the rotation. "Chill" leaves out the two most intense ones, "La Pastillita
Azul" and "Mambo Heavy". They were picked by measuring the loudness and
the drums of all thirteen second by second, with "La Rumba No Canto Mas"
set as the most a calm afternoon can bear.

Your own music goes in too. Double-click "Add Your Own Music.cmd" (or type
M in Setup), the folder opens, you copy songs into it, and you press
Enter. The game itself can play .ogg and .wav, and from .mp3, .m4a, .wma
and .flac Setup makes a .wav copy with the converter that is already in
Windows. Nothing is downloaded and nothing leaves your PC. In the game the
songs are on the Music page, to play along with the game's own or, with
"My music only", instead of them. By hand, the folder is
%APPDATA%\Tropico 4\4K UI Scaling\Music. If you want to make .ogg files
yourself, Audacity and fre:ac are free and do it well. And if you have no
music to add, the Free Music Archive, Incompetech and the Internet Archive
all have music whose makers let you use it. Search for son, mambo or
bolero.

Fonts. The Fonts page changes the lettering of the whole game, and each
font on the list is written in itself, so you see what you get. Two were
in the game already, Droid Sans and DejaVu Sans Mono, and two more come
with the mod:

  Arimo                  as wide as Arial, letter for letter, and as
                         plain
  Atkinson Hyperlegible  made for people who don't see well, so no letter
                         looks like another

Atkinson Hyperlegible has no Russian letters. A game in Russian offers
two others, PT Sans Narrow, which is narrow and businesslike, and Andika,
which was made for people who are learning to read.

A game in Arabic offers Noto Sans Arabic, which is plain and businesslike,
and Noto Naskh Arabic, which is shaped like the letters in books. The
game's own font has no Arabic letters, so there "Default" means Noto Sans
Arabic.

A game in Chinese offers UI Hei, plain with even strokes, and Zhuque
Fangsong, which is shaped like the letters in printed books. "Default"
means UI Hei.

For more, copy .ttf files into
%APPDATA%\Tropico 4\4K UI Scaling\Fonts and start the game again. The game
is particular about font files, so the mod puts a copy it can read into
the game's Fonts folder, and your own file stays as it is.

A font is sized to fit, and set smaller still if that is what it takes for
the tightest places in your language to keep all their letters (the main
menu beside your name card, the card itself, the tabs of the almanac). It
is never made so small that it gets hard to read. If it still doesn't fit,
or if it is very broad or its letters come out small, you can use it all
the same, and its name is then orange and marked (!). The same goes for
"Larger" and "Full size", which give you the larger letters even where
they cut words off.

Some fonts can't be used at all, like a damaged one, one with letters or
numbers missing, or one with a letter too wide for the game to draw. The
page then says why behind its name, and a text file next to the font,
which begins with the same name, says it in a sentence. The check won't
catch every bad font, but it catches most.

If the game is under Program Files and no new font shows up, start the
game once as administrator, because Windows keeps programs from writing
there. The menus were drawn around a very narrow font. "Fit to menus"
shrinks a wider one until the words fit, while "Larger" and "Full size"
are easier to read but may lose the end of a line here and there. Not
every menu has been looked at in every font.

The game in Chinese, Russian or Arabic. The game wasn't sold in these
three, so the mod brings the whole game's texts in them, along with the
letters. Pick one under Mod Options > Fonts > Language and it counts from
the next start. The voices stay English and Arabic is laid out right to
left. The texts are chinese.lua, russian.lua and arabic.lua in
4K UI Scaling\language inside the game folder, plain text that anyone can
correct, and Setup keeps a copy of a file you changed before it writes a
newer one over it.

Your own translations. Every translation in here was made by a machine,
and here and there it shows. To put your own words in, make the folder
%APPDATA%\Tropico 4\4K UI Scaling\Translations\German
(or French, Spanish, Italian, Polish, Russian, Japanese, Koreana, Chinese
or Arabic, the game's own names for its languages) and put a text file in
it, with any name that ends in .txt. Each change takes two lines, first
the line as it is now (or in English), then yours. Leave an empty line
before the next pair. A line that starts with # is a note to yourself.

  Weather
  Das Wetter

Save the file as UTF-8 and start the game again. To find a line, search
the mod's files in the game folder, where what the citizens think is in
t4citizens_lang.lua. Copy it without the quotation marks. Words in
{braces} are filled in by the game, so leave them as they are. A friend's
files can be unzipped into the same folder.

Report a Problem. The last page in Mod Options opens GitHub in your web
browser, with a report that already says which version you have, your
language, screen, font and the options you changed. You write down what
happened, in whatever language you are most comfortable in, and submit it
there. Nothing is sent before that, and there are no names or folders in
it. You need a free GitHub account. If the game doesn't start at all,
"Report a Problem.url" next to this file opens the same page.

Other Mods. Small mods made for this one go into the folder
%APPDATA%\Tropico 4\4K UI Scaling\Add-ons, and the page Other Mods in Mod
Options then lists them. There you can switch each one off, or move it up.
Where two of them change the same thing, the lower one wins. Changes to
the list count from the next start of the game. Mods that replace the
game's own files can't be listed there, because the game reads those
first. If you want to write one, the modding guide on the project's page
has a chapter on it, with a complete example of fifteen lines.

First person. Come down from the palace balcony for once. Press F, or
choose First Person in the pause menu, and you are standing in the street
where you last clicked. W A S D or the arrow keys walk, Shift runs, and
the mouse looks around. It's only for looking, and nobody down there will
know you.

You can go anywhere people can be seen, which means streets, beaches,
hillsides as steep as you like, farms, docks, the water park and the zoo.
Buildings that people disappear into are closed to you as well, because
the game never built any rooms inside them.

Or borrow somebody's eyes. Click a citizen, a tourist or El Presidente and
choose First Person at the foot of their window. You go where they go, on
foot and by car (there you look out from just above the headlights), and
what is on their mind stands in a box at the side. Move the mouse to look
around, and if you leave it alone, you look where they are going again.
When they go indoors, you are back in the air. Somebody who is indoors
already has to come out first.

The island goes on without you, at normal speed at most. Messages still
come up, and an earthquake is felt in the street as well. Esc, or a click
on the gray word Menu in the corner, gives you two choices. One is Exit.
The other is No Interruptions, which saves your game in a slot of its own,
"First Person", and then leaves nothing on the screen but the island, with
no buttons, messages or thoughts. The messages are kept for you until you
leave, with Esc.

Touchscreen mode. Tropico 4 can be played almost entirely with clicks, and
a finger is a click. What a finger can't do is scroll with a wheel or push
the edge of the screen. So with this option on (Mod Options, Comfort):

  - Drag the map, and the island comes along with your finger.
  - Five large buttons sit beside the small map: closer, farther, turn
    left, turn right, and one that opens the build menu, or goes back.
  - The first tap with a building or a road only shows it there, and you
    tap the same spot again to build. A finger covers what it points at,
    and this way you see the house before you pay for it.
  - The map no longer moves by itself at the edge of the screen.

It works with a mouse too, if you want to try it. There are two things to
know. Windows turns a long press into a right click, which this game uses
for "never mind" and for its build menu, and pinching does whatever
Windows makes of it, often nothing. The mod was written on a PC without a
touchscreen, so if you have one, please tell how it went.

One thing to know before you take part 9 out: the price rules, the time of
day, the endless rain and god mode are written into your saved games by
the game itself. So load the save, choose the preset "Recommended" in Mod
Options, save it again, and then switch the part off.

Easier to see, easier to read. These are spread over several parts, so
here they are in one place. UI Size and Cursor Size make everything
larger. In Mod Options, the preset "Easy on the Eyes" turns camera shake
and lightning flashes off and gives you longer to read. And the game's
own Colorblind Mode (Options, General), which used to change only the
colored maps, now gives the almanac's graphs a set of line colors that
stay apart for color-blind eyes. In the game's own set the first two
lines are a green and a red, which is the one pair a color-blind minister
can't tell apart. In a graph with more than eight lines the last ones are
still close to each other. With the mode on, a building or a road you are
about to place also shows orange where the game shows red, and blue where
it can go.

Citizens. Click a citizen and open the last tab of the panel, the thought
bubble. The lines are new, and the bottom one, in black, is what is on
that person's mind right now, be it the home they have or don't have, the
pay, the smoke they are standing in, a wedding, an arrest, or El
Presidente walking past. Click again and they may be thinking of something
else, as people do. Children talk like children. New arrivals are also
named from much longer lists, and nobody already on the island is renamed.

They also remember. From the day the part is installed the mod keeps a
small diary for every islander inside your saved game, with meals missed
in a row, doors found closed, robberies, jobs, homes, raises, weddings,
funerals, and whether this year is better than the last. When a pattern
shows, they speak of it: "(Robbed three times) I bought a new wallet, and
they stole that one too!" On a new island there is nothing to remember
yet, so give it a few years.

And they notice the traffic. The mod counts how much of each month every
islander spends in a car. Above three hours a day they bring it up, and
more of them do it more often the more the whole island drives. When it is
worse than last year they say that, and when it is better they say that
too. A child may have something to say about where Papa is.

Fine tuning. The road and traffic rules each have a few plain switches,
explained in words at the top of two files in the game folder, 4K UI
Scaling\mod\t4roads.lua and 4K UI Scaling\mod\t4traffic.lua. Parts 7, 8
and 9 keep theirs the same way, in t4people.lua, t4citizens.lua and
t4rules.lua, on the lines that start with "default(". The lightning has
four such lines in t4gfx.lua: how bright a flash is (30, in percent of
the game's own), how many seconds lie between two bursts (40), and how
long a flash takes to come and to go (lightning_soft_up and
lightning_soft_down, 80 and 220 thousandths of a second). Setting the
first two to 100 and false gives the game's own storm back. The gentle
glow has four too: lightning_glow_light (25, how bright),
lightning_glow_up and lightning_glow_down (150 and 450, in thousandths of
a second), and lightning_glow_every (14, the seconds between two). Change
a line in Notepad, save, run "Tropico 4 Megamod Setup.cmd" again and choose
A.

Other languages. The mod's own menus (Mod Options, UI Size, the cursor and
graphics options) come in the language of your game: German, French,
Spanish, Italian, Polish, Korean, Russian, Japanese, Chinese or Arabic. In
any other language they are in English.

The game has no language setting in its menus, since it takes the language
from Windows when it starts. The GOG version has a small program for
choosing another one, language_setup.exe, in the game's folder. The mod
follows whatever the game is set to.

The citizens' thoughts (part 8) are there in English, German, French,
Spanish, Italian, Polish and Korean. In any other language the citizens
keep the game's own thoughts. The added names are used in all of these but
Korean, where the game writes names in its own alphabet.

The People in Need page (part 7) comes in the same languages as the
menus, apart from Chinese and Arabic. In a game set to any other language
it stays switched off by itself, so that nothing on the screen changes
language half way down a panel. To have the English anyway, set
any_language to true in t4people.lua and t4citizens.lua.

Every language except English is a machine translation. Where a line
didn't sound right it was left out, so some languages have a few lines
fewer. If something reads oddly, please say so, or put it right yourself,
since the thoughts are plain text in 4K UI
Scaling\mod\t4citizens_lang.lua.

Without part 10. The untouched game crashes when it has to draw text
taller than 64 dots (see "The letter that didn't fit in its box"), so
without part 10 or 12 the mod keeps every line of text under that height.
At 4K with UI Size 100% you will hardly notice, because only the biggest
headings stop a little short. At the larger UI sizes the panels grow but
much of the text doesn't, so those sizes really want the fix. Without it,
roads also keep out of the maps' painted no-go areas, Borderless is
missing from the list of resolutions, the road right at your feet is not
drawn in First Person, and a big city can still crash once the game uses
more than 2 GB of memory.


CHANGING YOUR MIND
------------------

After installing, your game folder has a folder for the mod, called
"4K UI Scaling". In it:

  Tropico 4 Megamod Setup.cmd
                         run it again any time to switch parts on or off
                         (then A), or U to uninstall everything
  Add Your Own Music.cmd opens the folder for your own songs and makes
                         them ready for the game
  what-was-changed.txt   a plain list of every file Setup added, every
                         folder it made, what state the game program is
                         in, and how to undo all of it by hand
  backup\                the original Tropico4.exe, and any file Setup
                         replaced that was not its own

Uninstalling removes every file it added and puts the original program
bytes back. It doesn't touch your saves or settings. (It also deletes the
two things the mod made for itself in %APPDATA%\Tropico 4, which are the
enlarged cursor pictures and a spare copy of the game's saved shaders.
Your own music stays where you put it.)

A game saved while part 7 or 8 was on still carries the page's count or
the citizens' diary, and the game without the mod doesn't read them.
Citizens named by part 8 keep their names. A game saved while a rule of
part 9 was on keeps the price rules, the sky, the rain and god mode (see
"Cheats and Mod Options" above).


WHAT HAS BEEN TESTED
--------------------

The mod was made and tested on one PC, with the GOG version of Tropico 4,
1.06.345, all DLC, on Windows 11. Most of the testing was at 3840x2160, at
every UI size, with and without part 10, and 2560x1440, 6144x3240 and
8192x4320 were spot-checked. The cursor was checked by reading back from
Windows the pointer the game had actually been given, at every size, also
in real full screen at 3840x2160 and at 6144x3240.

Other set-ups were only imitated on that same PC, by hiding files from the
game for the length of a test: no DLC at all (just the game's own update
pack), Modern Times alone, Modern Times with the update pack, and a game
folder without the loose script files, which is how a Steam install may be
laid out. In each of them the game started and the mod was at work, though
a real install may still turn up something. Setup itself was run through
install, change, uninstall and install again, on the real game and on
made-up game folders.

Parts 7 and 8 were tested by a script playing the game with nobody
watching, on a new island and in a saved city of about 1,470 people. The
people page's monthly count was compared with a second count made
separately (the same in 26 months out of 26), then saved, loaded, and
loaded once more in a game without the mod. Every citizen of the big city
was asked for their thoughts: 12,201 lines, none empty, none with a gap
where a name or a number belongs, and none given to somebody of the wrong
age. The lines have since been rewritten to be shorter and plainer, and
the new wording was only checked outside the game. Nobody has played a
long game with these two parts yet.

Mod Options was tested the same way, with clicks and in several cities.
All but the newest choices were set and put back. For those that move a
number, the number was read before, during and after: prices, upkeep,
happiness, pollution, disasters, the cost of a metro station, the looks of
a row of homes, the speed of the clock. The presets change what they say
and nothing else, and "Undo" puts it back. In the big saved city two
robbers were shot and two arrested, as ordered. With the camera twice as
far back that city still ran at 97 frames a second on the test PC, against
101 at the game's own limit.

The newest are the Time and Weather page, the gentle glow, and the rules
that can make a game harder (edicts, exports, foreign aid, tourists,
construction, immigration, elections, rebels). They were checked against
the game's own scripts, outside the game. Nobody has sat in that rain yet,
or lost an election at -20, so reports are welcome.

Borderless full screen, the first start and the finer turning are just as
new. The window code of the patched program was run by itself, with a
stand-in for Windows that wrote down every request, and it asked for the
right window each time. The first start was played through on paper, so
to speak, with fourteen graphics cards and a dozen desktops, by the
game's own scripts. Nobody has looked at any of it on a real screen yet.

On "Where you can build": of 600 places tried on the island DoroDoro, a
house could stand on 201 under the game's own rule, and on 257, 414 and
503 with the three wider ones. What nobody has watched yet is a car on a
road steeper than about 32 degrees, or a long life in a house on a cliff.

The complaints about traffic rest on a count. In one jammed city adults
spent about a fifth of all their time in a car, and the mod's figure was
checked against a second count made separately.

The newer rows of the almanac were checked against figures kept
separately. On a new island, jobs created minus jobs lost matched the
game's own number of jobs in 29 months out of 29, and the page and the
second list agreed on who was still all right a year after being helped
(13 were, 5 were not). A game saved with rules switched on came back with
all of them, and also loaded in a game without the mod, where the price
rules and god mode stayed on. That is where the advice about part 9
further up comes from.

The four game bug fixes were run in a saved city. A trucker with no
skill, half skill and full skill carried 10, 15 and 20 units (10 without
the fix, whatever the skill), the Arrest edict showed its new text, and
after a real arrest the prisoner's child was upset and the officer's
wasn't. Nobody has played a long game with the crime fix yet, so what it
does to a city's crime over the years is unknown. Setup's install, status
and uninstall ran in all eleven of its languages on made-up game folders.

The lightning was measured the same way, in rain called up by the test.
At the fastest game speed the game's own rule started 14 bursts in 40
seconds, and the mod's started 4 in two and a half minutes. In a picture
taken during the game's own flash, 52 dots in every 100 were white or
nearly so, and during the mod's it was 2 in 100, against none to speak of
in plain rain. The game's flash looked the same with and without the
mod's graphics levels, so the white was never their doing.

The Steam version is barely tested. Real installs with only some of the
DLC, languages other than English, long play sessions, and the game on a
Mac, on Linux or on a phone by way of Wine or something like it are not
tested at all. Setup is a Windows script and will most likely not run
there, though installing by hand (parts 1 to 9) only copies files. None
of that is known to be a problem, so feel free to try it and please
report back, whether it worked or not. If Setup says your Tropico4.exe
"is not one the tool knows", parts 1 to 9 still install, so say which
version you have and what Setup printed.

A useful bug report says GOG or Steam, which DLC, your resolution, what
you saw and, if you can, the newest file from %APPDATA%\Tropico 4\logs
and what-was-changed.txt from the "4K UI Scaling" folder in your game
folder. @REPORT@


IF SOMETHING GOES WRONG
-----------------------

If the game won't start, or looks wrong, run "Tropico 4 Megamod Setup.cmd" and
choose U. You are back to the game as it was, and then please report what
happened.

If the mouse cursor flickers or doesn't show, set Options > General >
Cursor Size to Original and Cursor Shadow to Off (or switch part 2 off in
Setup), and say which graphics card you have in your report. A large
cursor is a job some older cards hand back to Windows.

If Setup can't find the game, a window opens in which you point at
Tropico4.exe, and that is all it needs to know. You can also put the
whole 4K UI Scaling folder into your Tropico 4 folder and start Setup
there. If it picked the wrong Tropico 4, choose G in its menu.

If Setup says Windows doesn't let it write to the game folder, answer Y
and it goes on with administrator rights (Windows asks you as well), or
right-click "Tropico 4 Megamod Setup.cmd" and choose "Run as administrator".

If Setup says Tropico4.exe can't be changed right now, some other program
is holding it, most often a virus scanner or a game launcher that is just
repairing the game. Wait a minute and run Setup again. It checks this
before it changes anything, so nothing is left half done.

GOG Galaxy's "Verify / Repair" or Steam's "Verify integrity of game files"
puts back the original Tropico4.exe. That undoes part 10, and the spare
faultrep.dll takes over in memory (part 12 is not touched). To have the
file changed again, run Setup, type 10 and then A.

If a citizen says something that can't be true of them, or the People in
Need page shows a number you can prove wrong, please report the line or
the number, and what the person or the island was like. Parts 7 and 8 can
each be switched off in Setup by themselves. Both are also built to step
aside when something inside them fails, and then the game's own thoughts,
names and almanac come back until the next start.


INTERESTING TECHNICAL STUFF
===========================

None of this is needed to use the mod. It is here because the problems
turned out to be little detective stories, and because the next person who
opens this game up shouldn't have to solve them twice.


1. A screen the game never imagined

Tropico 4 draws its interface in dots. This button is 40 dots tall, that
panel is 300 wide, and so on, thousands of times, all written down by
hand. In 2011 a good monitor was 1080 dots tall. A 4K monitor is 2160
tall, so the same 40-dot button is now half as tall and half as wide,
which makes it a quarter of the size. The game still works, but you can't
read it.

Rewriting thousands of sizes was never going to happen, and changing only
the fonts doesn't do it either, because the text grows, the boxes don't,
and the words get cut off at the edges.

So the mod tells the game a small lie. The interface is written in
scripts, and the scripts keep asking the engine one question, how big is
the screen? The mod steps in and answers "1920 by 1080", even on a 4K
monitor. The scripts lay everything out as they always did. On the way to
the screen every drawing instruction is doubled, positions, sizes, all of
it, and on the way back every mouse click is halved, so the scripts never
find out.

Text gets better treatment than doubling, because a doubled picture of a
small letter is a blurry letter. So the mod asks for the same typeface at
twice the size, and the letters are drawn fresh and crisp.

The UI Size option is the same lie told a bit bigger. Tell the scripts the
screen is only 675 dots tall, and everything comes out 160% as large.


2. The letter that didn't fit in its box

With big text, the game started dying, with no message and no warning.

When the game draws a letter, it first paints it on a tiny scratch pad, 64
dots by 64, and then copies it to the screen. In 2011 nobody could picture
a letter taller than 64 dots, so nothing in the program checks. Ask for a
tall one, like a bracket or a capital Q with its tail, and the game just
keeps painting past the bottom edge of the pad.

What lies past the edge is the game's own working memory, its notes about
what it was in the middle of doing, and the letter gets painted right
across them. A moment later the game reads its notes back, finds paint
where an address should be, follows it, and falls off a cliff.

This happens in the untouched game too. At 4K the game itself enlarges the
tips on the loading screen, so whether you crashed going into a mission
depended on whether the random tip had a tall letter in it. A tip in all
small letters loaded fine.

There are two cures. The mod never asks for text taller than 64 dots,
which is safe on any copy of the game. And part 10 gives the game a
bigger scratch pad, 128 by 256 dots, with six tiny edits. One of the six
is a little odd. The pad's width is written in a spot that only has room
for a number from -128 to 127. The new width, 128, doesn't fit, but -128
does. So the patched game fills its pad backwards, last row first, and
the letter comes out exactly the same.


3. The scrapbook that ran out of room

With that fixed, something stranger showed up. Movie subtitles appeared as
empty outlines with no letters inside, or didn't appear at all.

The game doesn't repaint text every frame. Each line is painted once onto
one big shared sheet and copied from there, which is much quicker. To
track free space on the sheet the game cuts it into rectangles, and it
only ever cuts, never taping two scraps back together. After a few
minutes there is plenty of free room, but it is all in pieces, and not
one piece is wide enough for a long line. The game shrugs and draws
nothing.

At 1080p no line was ever long enough for this to matter, but at 4K every
line is twice as wide.

So the mod asks for a sheet four times the size, in the brief moment at
start-up before the game makes it. And for screens bigger than even that
sheet (6K, 8K) it cuts long lines at the gaps between words and draws the
pieces side by side, and you can't see the joins.


4. The game that thinks it just crashed

A "shader" is a small program for the graphics card. The game builds each
one the first time something that needs it comes into view, and the
picture freezes for a blink while it does. To spare you that next time,
it saves them all when you quit.

And then, the next time you start, it deletes them, every single time.

The likeliest explanation goes like this. While it runs, the game leaves
a little note on disk that says "I am running". If the note is still
there at the next start, the last session must have crashed, so the game
plays safe and throws its saved shaders away. But with DLC installed the
game loads its scripts twice at start-up. The second pass finds the note
the first pass left a few seconds ago, decides it must have crashed, and
bins the shaders. In one seven-minute session it rebuilt 240 of them,
each a small hitch.

The mod copies the file aside during the first pass and puts it back
after the second has thrown it out. After a real crash it leaves things
alone, so the game still gets the fresh start it wanted.


5. Three clicks and a postage stamp

These are small ones. The three opening screens each wait for a click, so
the mod clicks for you. And on a first start, on any monitor larger than
1920x1200, the game gives up choosing a resolution and takes its smallest,
1024x768, a postage stamp in the corner of a 4K screen. The mod makes that
first guess the size of your desktop. Before it opens the window it leaves
itself a note saying which size it is about to try, and it throws the note
away once there is a picture. If the note is still there next time, that
size did not work, and it tries a smaller one. A resolution you picked
yourself is never touched.

The game also rates your graphics card on that first start. It has a list
of names for this, and the list ends in 2010, so any card it hasn't heard
of is put down as Low, with no shadows, no grass and small textures.
Asked about an RTX 4080, it said Low, while a GTX 460 from 2010 is on the
list and gets High. So for fifteen years the better your card was, the
worse the game looked until you found the options. The mod turns that
question around, so everything is good enough unless something speaks
against it, like very little memory or a chip made for a phone.


6. Further, and where the cliff is

The levels in the options menu (Low, High, Ultra) turn out to be nothing
but short lists of numbers in a script: how far away trees turn into flat
cards, where small things fade out, where the ground swaps to one blurry
picture. A new level is one more row in the list.

So which numbers are safe to turn up? Measuring gave a surprise, which is
that on a modern card nearly all of them are free. Trees and objects can
stay real out to the horizon at no cost. The one that bites is the sharp
ground, because its cost grows with the square of the distance. Three
times the game's distance ran at 120 frames a second on the test PC, and
eight times ran at one. The new levels push everything else a long way
out and stop the ground at three.


7. The invisible paint

"The terrain is unsuitable for construction." On ground as flat as a
table. Every player has met it.

Each map carries an invisible layer painted by its designers that says
"nothing here". The road tool refuses any road that touches the paint, and
blames the terrain. On one island over half the land is painted, and 94 of
every 100 refusals there came from the paint instead of the slope.

The check lives inside the game program, out of a script's reach. So part
10 fits a switch. The engine has a dial it creates and then never looks at
(it is called RoadWidth), and the patched road check looks at that dial
before it looks at the paint. The mod turns the dial.

The other change needs no patch. A road may lean sideways 25 degrees, up
from 20, which is enough to run along the flank of a gentle hill. The
limit on how steeply a road may CLIMB was left alone on purpose, because
raising it by two and a half degrees was enough to run a road straight up
a rock face.


8. Why Tropico has traffic jams

Three big, busy saved cities were put under a stopwatch, and this is what
it showed:

  - Cars drive into a junction without looking whether there is room on
    the far side, then sit in the middle and block the cross street.
  - In a busy city a third of all car journeys had nobody in them. When
    someone gets out at the kerb, the empty car drives itself to a garage
    to vanish.
  - People take a car whenever it saves 50 metres of walking, however long
    the queue to get out of the garage.
  - Everybody takes the shortest route, jam or no jam.

Five small rules answer those. A car waits at the junction's edge until
the way out is clear, it pulls away briskly, an empty car vanishes once
nobody can see it, a long queue at the garage makes a short walk look
better, and a route through standing traffic is planned again around it.

In the two jammed cities about a quarter more journeys got finished in
the same time, while in a city that already flowed nothing changed. Other
ideas were tried, measured and thrown out. Taking turns at junctions was
one of them, and it did not help.


9. How the patch finds its way

A game program is a few million numbers in a row. The usual way to patch
one is by position, as in "change number 1,234,567", and that only works
on the one exact copy it was made for.

Part 10 looks for its places the way you would find a passage in a book
without page numbers, by the words around it. Each one has to turn up
exactly once. If one is missing, or turns up twice, the tool changes
nothing at all and says so. (Three extras may be missing: borderless full
screen, roads close to the camera, and the shaders above 2 GB of memory.
Then you get the rest.) That is why it has a chance of working on a copy
of the game it has never seen, and why it should refuse cleanly on one it
can't handle. It makes its backup first, checks the backup, writes the
new program to a spare file, reads that back to check it, and only then
swaps it in.


10. Why the same file is in so many folders

The game loads its scripts twice at start-up, first the original set and
then, seconds later, the set that belongs to the newest DLC you own,
which replaces the first. The mod has to be in both to catch the whole
show. And since "newest DLC" depends on which ones you own, there is a
copy for each, and the game picks whichever applies. The spare copies
just sit there.


11. The pointer, and a picture of a dot

The mouse cursor had the same trouble as the buttons. The game doesn't
draw its cursor. It hands Windows a little picture, 32 dots square, and
Windows shows it dot for dot, so at 4K that is a pointer half the height
it was meant to be. Render above your screen's own resolution (NVIDIA's
DSR, AMD's VSR) and it shrinks once more.

It turned out the engine will take a cursor picture of any size, from any
folder, so the mod makes bigger ones. It can't bring them along, because
the cursor art belongs to the game. Instead it paints them on your PC,
from your own copy of the game, the first time each one is needed, and
keeps them in %APPDATA%\Tropico 4\4K UI Scaling.

The enlarging is done in the game's own script language, and here that
language has only whole numbers and no fractions at all. "Three and a
fifth times as big" has to be done in sixteenths. Each new dot is a blend
of the four old dots nearest to it in each direction, weighted along a
gentle curve, which keeps an edge crisper than a plain average would.

The shadow is the cursor's own outline, slid down and to the right,
blurred, and laid underneath at a little over half strength. Since it is
made from whatever picture the game asks for, it follows the cursor
through every change, from arrow to dynamite to pocket watch.

And the one dot that does the clicking? The game keeps that in a second
picture beside each cursor, black with a soft white blob where the click
should land, and the engine takes the middle of the blob. (For the arrow
that is two dots in and one down.) The mod's version of that picture is
black with a single white dot, in the same spot, scaled up.


12. The graph that copied its neighbour

The almanac's Economy page has a line called "Open Housing Family Slots",
which means homes with room for one more family. Tick its box and you get
a graph. Since 2011 that graph has shown the number of homeless people.
Once a month the game writes its figures into a ledger, and on the line
for open homes it writes the homeless count a second time. One wrong name
in one line of script made the two graphs twins, and the one that tells
you whether building is keeping up with arrivals was never there.

The mod writes the right number into the ledger. In a test city, with the
fix switched off, the ledger got the homeless count in 12 months out of
12, and switched on, it got the open homes in 25 out of 25.

Looking at the repaired graph turned up a second slip, in every graph the
almanac draws. The game counts in whole numbers only, and to place a
point it asks how many dots tall one unit is. On a graph that ran from 0
to 50, each band of ten was 18 dots tall, so one unit is 1.8 dots, and in
whole numbers that is 1. A 9 was drawn at half the height of a 10, and a
line that climbed steadily came out as a staircase. The mod does the same
sum the other way round, multiply first and divide after, and every point
lands on its dot.

Two more turned up later, when a test city was put through thirteen bad
years to see what the graphs would make of it. The Top Import page began
life as a copy of Top Export, and in one place the word was never
changed. So an island that buys all its gold abroad was shown how much
gold it had sold, a flat line at nothing year after year and then a
cliff. The other was on the Tourists page, one click on from a row that
says 65 tourists came this year. The page said 21, which was the size of
the average boatload.

A third was in hiding, which is to say it was about rebels. The Threat
Level page counts every rebel on the island, but its graph was given only
the ones standing about in the open at the end of the month. In a year
with 26 rebels in the hills the graph said none, and an island could go
to sleep on that.

The same city gave away the largest one, and only because it was old. Its
thirteen bad years should have filled a third of the graph, but all
except the first were missing, and that one was a stub at the right-hand
edge. The graph has room for forty years, and the years written
underneath are the last forty, yet the line is always drawn from the
city's first year on. Until the fortieth year nobody can tell. After that
the line stays where it is while the dates move on without it, so in 2003
the graph said 2003 and showed 1990, and the years in between were not on
it anywhere. The mod leaves out the years that no longer fit, and the
line catches up with the calendar.


13. Nobody is the average citizen

The almanac deals in averages, such as average happiness, average pay and
average housing. It is a comfortable way to run an island, because an
average can't be evicted. If nine people eat well and the tenth hasn't
eaten since Tuesday, the average Tropican is nine-tenths fed, and nobody
of that name has ever come to the palace to complain.

Part 7 keeps a second set of books. Once a month it looks at every person
on the island, one at a time, and asks five plain questions. Do you have
a home? (A shack is not one. The game files a shack under housing, and
the person inside files it under weather.) Do you have work? Is your
food, your health care and your safety above the line where the game
itself starts printing the number in red? Then it compares the answers
with last month's, person by person. That is the only way to tell "twenty
people are homeless again this year" from "the same twenty people are
still homeless", and to say how long the longest of them has been
waiting.

So the page can show what an average hides. "Helped" is somebody who was
in need and isn't any more, and for a home it says which building took
them in. "Back in need" was helped once and is in the same spot again.
"Left or died in need" are the cases that close themselves.

Where it can, a note names what stands in the way, with its number. The
game lets a household into a home only if its pay is three times the
rent. So the housing note counts the empty homes, and then counts the
people who earn enough to be let into one. Those are often two very
different numbers, and the second one is the one that houses people.

There was one discovery along the way. The first trial reported 143
people gone from a city in a single year. Five had really gone, all of
them to the cemetery, and nearly all the others had changed jobs. Tropico
doesn't promote a farmer to a teacher. It deletes the farmer and makes a
teacher with the same name. The page now follows a person across that, so
a promotion no longer goes into the books as a disappearance.

The page gives no score and no advice, so what you do about any of it is
your own affair, Presidente.

Prison has a page of its own, and it took some thought where to put it. A
full prison can be read as a success or as a disgrace, and people will do
both over the same number. So the page takes no side. Next to the number
of prisoners it puts the year they had before they went in. How many had
no work? No home? And how many of everybody else? Where the two numbers
are far apart is where to look.

Tropico has an answer of its own to one of those, and the page says so.
In this game, only people without a job ever turn to crime by themselves.
It is written into the rules, two rolls of the dice a year. The rules
also say what a sentence is: three years in a prison set to convict
labor, twenty in one set to "reeducation", and in a labor camp, life.

That page also caught a mistake in this one. The game files people
without work in a drawer of their own, and earlier versions of part 7
took an empty place in the drawer to mean that somebody had found a job.
In a long test, 87 people left the drawer. Thirteen had a job, and the
rest had gone back to school, were expecting a child, or had taken up
robbery. "Found Work" now means a job. Robbery has a row of its own next
to it, "Turned to Crime", since it is steady work of a kind, with
irregular hours and no pension.

Then there is the question every ministry hates, which is whether it
lasted. So nobody is crossed off when they are helped. The page looks in
on them for twelve months more, and if the same need comes back in that
time, the help did not hold, and that goes on the record beside the
ribbon-cutting.

It also writes down where everybody's home stands. The game paints safety
and pollution as invisible numbers over the whole map, and you can see
them in the overlays. Putting the map and the people together shows who
sleeps where.

The count lives in one small table inside your saved game. A save made
with the page loads without it, and an old save simply starts counting
from the month you installed.


14. Eight notes in a pocket

Click a Tropican and you can read their thoughts. It looks as if the game
keeps a diary for each of them, but it doesn't. It keeps eight short tags
per person, the last eight things that happened, such as "going to work",
"no food" or "fired". The words are only chosen at the moment you open the
panel, from a list of 456 sentences, and the same tag always gets the same
sentence from the same person. A man fired three times remarks on it three
times in the same words, like a parrot with a grievance.

Part 8 answers when the game asks for the words. It has about 3,300
sentences where the game had 456, so one tag can come out many ways. And
for the newest line, the one in black, it does something the game never
did, which is to look at the person. Home or shack, pay against the
island's, rent, the walk to work, husband or wife, children, age, the
record (fired, evicted, jailed, decorated), the edicts in force, and
where they happen to be standing, be it in factory smoke, in a rough
street or within sight of El Presidente. Everything that is true of them
goes into a hat with a weight on it, and one thing is drawn.

In the big test city, a person with one need on them spoke of it about
one time in five. The other four times it was a daughter, the price of a
drink, or a neighbour learning the trumpet, because nobody thinks about
their worst problem all day. On a new island with no clinic and too few
houses it was nearer half. Somebody with three needs at once speaks of
little else.

Good things go in the hat too, and two true things can share a line, a bad
one against a good one or two good ones: "The landlord gets a third of my
pay, but at least I live in a good house."

The draw has to be fair without fractions, since this game's scripts count
in whole numbers only. Each true thing is given a time for an imaginary
race, which is a number off a shuffled list divided by its weight. The
lowest time wins, so heavier things win more often. The shuffle stays put
for a person until you click them again or three months pass, which keeps
the panel from flickering between two thoughts while you read it.

Then came the diary the game doesn't keep. Eight tags can't tell a bad
day from a bad decade, because the ninth event pushes the first one out,
and a new job wipes all eight, since the game deletes the person and
makes a new one. So the mod listens. Everything that happens to an
islander goes through one small function on its way into those eight
notes, and the mod stands beside it with a pencil. It writes down no
sentences, only counts and dates, about sixty numbers a head. When
somebody changes jobs, their page goes along.

A person here does only a handful of things in a month, so "three days in
a row" becomes three times in a row, like three trips to a church with no
room, or three meals that were not there. Above that come the months, and
above those the years. The man who was fired three times now knows it is
the third time. A widow knows how long it has been. Two people who have
stood at the same machine for four years know each other's names. And
once in a while somebody adds up their year: "In one year I lost my job,
was robbed twice and got married. I don't know if I should laugh or cry."

The more there is to remember, the more often it is spoken of, up to about
one thought in three. What the diary can't know, it leaves out, so people
who were on the island before it began never claim a number of years.

Age took some care. The game has one set of thoughts for everybody, so a
three-year-old can think about finding a job closer to home. Now a
toddler says toddler things whatever the tag was, children have lines of
their own, and a line about Mama is only given to a child whose mother is
alive. Growing up in Tropico is a roll of the dice, taken from the age of
thirteen, so some islanders are adults at thirteen, with adult thoughts,
and some are still children at seventeen.

One trap for whoever tries this next. The game has a switch for each kind
of disaster, on while it rages. A saved city used for testing had its
earthquake switch on, with no earthquake anywhere in sight, and at the
first try every adult in town, all 1,085 of them, had the earthquake to
worry about. The mod now believes in a disaster only if it heard it
start.

The names. The game names every islander from one Spanish list with 62
family names, the arrivals from Jamaica, the Bahamas and Haiti included.
Part 8 adds 641 names to that list from across the Spanish-speaking
Caribbean and Latin America, Maya and Quechua family names among them. It
also brings five lists of its own, for the English-speaking islands,
Haiti and the French islands, the Indo-Caribbean families of Trinidad and
Guyana, Brazil, and the Dutch islands. Jamaicans, Bahamians and Haitians
are now named from home, and one new Tropican in five is named from one
of the five. The family names of the region's presidents and generals
were left out of the new lists on purpose, because El Presidente does not
need the competition.

The sentences are held to the measure of the game's own, which run to
about eleven words and say one thing. If you find one that sounds more
like a computer than like Tropico, report it, because that is a bug like
any other.


15. The window with no door

Every cheat in Tropico 4 has a name, a description, and a row in a tidy
window with a Close button. It ships with the game. On a PC you could own
the game for fifteen years and never see it, because the one way in is to
hold down both thumbsticks of a gamepad for two seconds, in the pause
menu. The pause menu itself has room for eight lines and uses six, so the
mod put a door in the empty wall.

Behind it stood a narrow window that showed six cheats at a time, on six
pages, in no order anyone could explain. (They turn out to be sorted by
the length of their code words.) So the mod hung the almanac's wide frame
there instead, with what helps on the left and what hurts on the right.
The right side is longer.

The Mod Options beside it aren't new machinery either. When an edict
makes building cheaper, the game writes a percentage into a table, and
every price is multiplied by it on the way out. Mod Options writes into
the same table. The game can't tell El Presidente's generosity from a
drop-down list, and frankly neither can the treasury.

The police were a surprise. A robber who runs into them rolls a die, so a
quarter slip away, a quarter shoot it out, and the rest are arrested. But
the officers' script also holds a routine nobody ever calls, where they
walk up, take aim and fire one shot. Somebody wrote it, and nobody ever
plugged it in. It is the third choice in the list now, and it is off,
which is how it was found.

There are two things a rule will not do. People still can't walk over
mountains, because which ground can be walked is worked out inside the
game program, and no dial a script can turn has a say in it. And the wind
turbine still doesn't turn any faster. It is only better paid.


16. The street where every house is gray

Tropico 4 has five designs for a tenement, and most players know one. The
building tool picks a design, and then builds that one until somebody
presses the ] key. Hardly anybody presses the ] key. Three of the five,
meanwhile, are the same gray concrete.

So the mod presses the key for you after each building, and with the
option "Random, no gray" it walks past the gray ones. The pretty houses
were in the game all along, so nothing had to be drawn or added.

The closed land was a similar find. On many islands about half the map
says "unsuitable for construction", also where it is as flat as a table.
The ground is fine. Somebody at the studio went over the map with a brush
and painted "no" on it, and the paint lies in a small file of its own
beside each map. "Where you can build" lays an empty sheet of the same
size over it, and takes the sheet away again when you ask. A house found
room on 414 spots out of 600 afterwards, up from 201.


A NOTE FROM ME
--------------

Hey, I'm not a coder, I'm a tinkerer. But mostly I just love this
game, it's in my Pantheon of favorite games, and I thought I would
just give something back to one of my Pantheon.

This started last week with me wanting the UI to scale properly on a
4K display, and I would add a few quick features while I was there and
the AI was poking through it. A few quick features turned into a
weeklong obsession, cramming everything I could think to cram into it.

I'm sure the Chinese, Arabic and Russian translations are all very AI
looking and made any number of offensive choices. Let me apologize in
advance and disclaim anything that sucks. I don't speak those, but
hopefully the translation is serviceable. In all sincerity, I'm not
trying to offend anyone's country or religion. At least not any more
than Tropico already does.

If there's anything you don't like, I've made all the text files wide
open and available for anyone to read and alter as they please.

I took whatever pains my limited human brain could think of to make
everything in the project as good and useful as I could.

This is some of the most lovingly made AI slop you'll encounter.

Anything can be turned off, turned on, modified. If I made any
mistakes and/or I never update it again, I'm leaving everything you
need to update, improve, or expand this mod. And hopefully provide
some ideas about making mods of your own for this or other games.


WHO MADE THIS
-------------

Written with a great deal of help from an AI coding assistant (Claude,
by Anthropic), and that goes for the citizens' new lines too (story 14).
All of it is plain text, so nothing is hidden.

Thanks to Haemimont Games for a game still worth fixing fifteen years
on, and to the TropicoModding.org crowd, whose old mods showed that the
game will load loose script files from a DLC folder at all.

The ambient occlusion follows ideas published by Morgan McGuire, Michael
Mara and David Luebke ("Scalable Ambient Obscurance", 2012), and the
sharpening those of AMD's Contrast Adaptive Sharpening. Both effects were
written anew for this mod.

The songs named on the Music page are the work of Alex Torres & His
Latin Orchestra, Johannes Linstead and Tumbao. None of them is in this
package; they play from your own copy of the game. A few titles are
known only from lists kept by fans, so if one is wrong, say so.

The fonts are the work of others and free under the SIL Open Font
License: PT Sans Narrow by ParaType, Arimo by the Arimo Project Authors,
Atkinson Hyperlegible by the Braille Institute of America, Andika by SIL
International, Noto Sans Arabic and Noto Naskh Arabic by the Noto Project
Authors, Zhuque Fangsong by JadeFoci. UI Hei was made for this mod out of
two others: the Chinese characters of Droid Sans Fallback by the Android
Open Source Project (Apache License) and the Latin letters of Arimo. The
licences are in the folder "fonts"; keep them with the fonts if you pass
them on.

This package contains no files from the game and nothing from anyone
else's mod. The Chinese, Russian and Arabic texts are translations of the
game's own writing, which belongs to its publisher. Apart from those and
the fonts it is free: use it, share it, change it, build on it. No
warranty; it comes as it is.

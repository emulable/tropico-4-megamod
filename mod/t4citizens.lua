-- t4citizens.lua - part of "Tropico 4 Megamod"
--
-- More to read when a citizen is clicked, and more names for the people who arrive.
--
-- The settings are the lines that start with default( a little further down; they can be changed here.
-- The rest of this file is put together from parts (the folder citizens-src of the mod's repository: the lines
-- by subject, the rules that pick them, the name lists) by citizens-src/assemble.py, which also checks every
-- line. To change a line or a name for good, change the part and build again.
--
-- THOUGHTS. The game keeps, for every person, the last eight things that happened to them as short ids
-- ("going to work", "no food", "fired"; Classes/Units/Unit.lua, LogThought), and turns an id into words only
-- when the panel is drawn (Unit:GetThought, from its table EventToText in thoughts.lua: 196 ids, 456 texts,
-- and a person always gets the same text for the same id). This file stands in for GetThought:
--   * each id has more ways to be said (the bank below, next to the game's own texts), and a person no longer
--     says the same thing every time;
--   * the newest line is what is on the person's mind right now. Everything that is true of the person at
--     that moment goes into one list: the needs they are in, what they are unhappy and happy with, where they
--     are standing (in smoke, in a rough street, a few steps from El Presidente), what has happened to them
--     (fired, evicted, arrested, decorated), the laws in force, their pay, rent, family, age and character.
--     One of these is drawn by chance, heavier things more often, so a person with no home speaks of it
--     often and not always, and a person whose whole life is trouble speaks of little else. It is drawn again
--     with every click and every few months. When the people page (t4people.lua) is installed its count is
--     used too: how many months the person has waited, how many others are in the same need, whether they
--     were helped once and are back;
--   * two true things can be weighed in one line: a bad one against a good one ("..., but at least ...") or two
--     good ones ("... and ...");
--   * a person speaks for their age. A child under four says what a child under four says, whatever the game
--     logged; children and teenagers have lines of their own; the old have a few more topics.
-- Tourists get more ways to say what the game logs for them, and nothing else.
--   * people remember. A diary keeps, for every islander, what has happened to them since this file first saw the
--     island: how often they were robbed, fired or moved, how many times in a row there was no food, no doctor or
--     no way to enjoy an evening, how long they have been in one job, who has died and when, whether their years
--     are getting better or worse, who has worked beside them all that time. When a pattern shows, they speak of it.
-- The diary is one small table in the saved game. A save with it loads without this file, and a save without it
-- simply starts an empty one. Nothing here changes what people do.
--
-- NAMES. The game names its islanders from one list of Spanish first names and 62 family names. The lists get
-- more names from across the Spanish-speaking Caribbean and Latin America, and one new islander in five (and
-- every arrival from Jamaica, the Bahamas and Haiti) is named from the rest of the region: the English- and
-- French-speaking islands, the Indo-Caribbean families of Trinidad and Guyana, Brazil, the Dutch islands.
-- First and family name then come from the same list. People who are already on the island keep their names.
-- A name is stored on the person as the game stores a name the player types in, so it also loads without
-- this file.
--
-- QUOTES. A few more quotes for the loading screen, beside the game's own 228.
--
-- If something here fails, the game's own thought or name is used; after three failures the file switches
-- itself off until the game is started again.

g_T4CITIZENS = rawget(_G, "g_T4CITIZENS") or {}
local G = g_T4CITIZENS
local function default(k, v) if G[k] == nil then G[k] = v end end
default("thoughts", true)		-- false: the game's own thoughts
default("on_my_mind", true)		-- false: no line about how the person is doing right now
default("mind_months", 3)		-- what is on a person's mind is drawn again after this many months (and at every click)
default("diary", true)			-- false: people do not remember (nothing is kept in the saved game)
default("tourists", true)		-- false: the game's own thoughts for tourists
default("names", true)			-- false: the game's own name lists (new arrivals only; nobody is renamed)
default("quotes", true)			-- false: only the game's own quotes on the loading screen
default("wider_caribbean", 5)	-- one new islander in this many is named from the wider Caribbean lists (0: none)
default("any_language", false)	-- true: use the English lines in a game set to a language that has none of its own here
default("errors", 0)			-- times something here failed (the game's own thought or name was used); last_error says how
default("stopped", false)		-- true after three failures: the game's own thoughts and names until the next start

G.inner = G.inner or setmetatable({}, { __mode = "k" })	-- our stand-in function -> the game's function it wraps

local function fail(err)
	G.errors, G.last_error = (G.errors or 0) + 1, tostring(err)
	if G.errors <= 3 then print("[T4CITIZENS] failed, the game's own is used: " .. tostring(err)) end
	if G.errors >= 3 and not G.stopped then
		G.stopped = true
		print("[T4CITIZENS] three failures: the game's own thoughts and names until the game is started again")
	end
end

-- What is written here is in English. t4citizens_lang.lua, beside this file, holds the same lines in German, French,
-- Spanish, Italian, Polish and Korean (g_T4CITIZENS.PACKS); in a game set to one of these, its lines take the place
-- of the ones here. In any other language this file stays quiet (the game's own thoughts and names are used), so that
-- nothing on the screen changes language half way; any_language = true switches the English lines on all the same. The
-- engine tells the language (GetLanguage: "English", "German", ...); when it does not answer, the file goes on as in
-- an English game.
local take_words	-- set below, where the lines are: puts a language's lines in place, and says whether it could
local spoken, spoken_with	-- the answer for this game, and the packs it was given with; nil until asked
local function speaks()
	local lang = G.test_language or rawget(_G, "g_T4Tongue")	-- (test_language: only a test sets this)
	if lang == nil then
		if spoken ~= nil and spoken_with == G.PACKS then return spoken end
		local ok, name = pcall(rawget(_G, "GetLanguage"))
		lang = ok and name
	end
	local yes = take_words(type(lang) == "string" and lang or "English")
	if G.test_language == nil then
		spoken, spoken_with = yes, G.PACKS
		for other in pairs(type(G.PACKS) == "table" and G.PACKS or {}) do	-- the rest is not needed and only takes up memory
			if other ~= lang then G.PACKS[other] = nil end
		end
	end
	return yes
end
---------------------------------------------------------------------------------------------------
-- the bank: more ways to say what the game logs
--
-- One list for each of the game's ids. A line is said without the "(Label)" the game puts in front: that is
-- taken from the game's own text, in the game's language. Words in braces are filled in from the person when
-- the panel is drawn; a line whose word cannot be filled in is not used:
--   {work}  the place the person works at        {pay}  their pay
-- To add a line, add a line.

local MORE = {
	["salary increase"] = {
		"I got a raise! I'm going to spend it all at once.",
		"More pay! My family has already spent it.",
		"I got a raise! I had to count the money twice.",
		"They raised my pay, and I wonder what I did right.",
		"More money! Rum for everyone!",
		"I make ${pay} now! I feel rich already.",
		"I finally got the raise I've been asking for!",
		"I'm rich! Well, I'm less poor.",
		"They gave me a raise and I didn't even ask!",
		"My pay went up, but so did the price of rice.",
		"It's only a small raise, but I'll take it.",
		"More pay! Now I can finally buy new shoes.",
		"They finally gave me a raise. It's about time!",
		"I can't wait to tell everyone about my raise!",
		"My salary went up. This island is well run after all!",
		"I got a raise! Drinks are on me tonight!",
		"With this raise I'll be rich in about forty years.",
		"I got a raise. Don't tell my landlord!",
	},
	["salary decrease"] = {
		"They cut my pay, so I'm going to work less too.",
		"Less money for the same work? No, thank you!",
		"They cut my pay, but they didn't cut my rent.",
		"How am I going to tell my family about this pay cut?",
		"I can't tighten my belt any more than this!",
		"I only make ${pay} now. I want my old pay back!",
		"The boss says we're all family, and then he cuts my pay!",
		"They cut my pay to save money. What about my money?",
		"They say the pay cut is temporary. So was the last one.",
		"With this salary I can't even afford rum!",
		"They cut my pay and thanked me for understanding!",
		"With less pay, I can only buy meat on Sundays.",
		"They cut my pay. Did the boss get a pay cut too?",
		"It's the same work for less pay. How is that fair?",
		"My pay envelope feels much too thin this month.",
	},
	fired = {
		"They fired me, and I was just getting good at it!",
		"I lost my job today. What do I tell my family?",
		"I hope I find a new job before the money runs out.",
		"I was fired today, but at least I can sleep in tomorrow.",
		"They said it was not personal. It felt personal.",
		"I worked so hard for them, and they fired me anyway!",
		"I worked so hard, and they still fired me!",
		"The boss couldn't even look at me when he fired me.",
		"I'm out of a job, and the neighbors are already talking.",
		"They fired me. Was it something I said?",
		"I got fired, and nobody even said goodbye.",
		"I lost my job. What do I do with myself now?",
		"They thanked me for my hard work and then they fired me!",
		"How do I tell them at home that I lost my job?",
		"They fired me on a Friday. There goes my weekend!",
		"They say there's no work for me, even though there's plenty of work!",
		"I got fired, and my last pay won't last a week.",
	},
	["no service: Health"] = {
		"There's no doctor, so I'll ask the old woman next door.",
		"I waited for a doctor. Then I got better out of boredom.",
		"The clinic is always too full or too far away.",
		"There's no doctor, so a strong drink will have to do.",
		"No doctor today. It's probably nothing, right?",
		"If I die of this cold, I'm going to be really angry!",
		"Does this island even have a doctor?",
		"The priest prayed for my knee, but it still hurts.",
		"I had to bandage myself. Where are the doctors?",
		"I'm too sick to stand in line at the clinic!",
		"I coughed at the clinic door and they still sent me home!",
		"My neighbor says rum cures everything. We'll see.",
		"The clinic told me to come back next week. I'm sick now!",
		"My tooth is killing me and nobody can pull it!",
		"My chest hurts and there's nobody to look at it.",
		"There are too many sick people and not enough doctors!",
		"Still sick. Still no doctor.",
	},
	["no service: Faith"] = {
		"There's no church here, so I prayed in the yard.",
		"I couldn't find a priest, so I confessed to the bartender.",
		"Where is a person supposed to pray around here?",
		"I wanted to go to church, but I couldn't get in.",
		"I guess I'll light a candle at home and pray there.",
		"I hope God can hear me without a church.",
		"I couldn't find a church, so I prayed on the beach.",
		"I have so much to confess, and nobody to listen!",
		"I missed Mass again, so my aunt will be really angry.",
		"I couldn't get to church. I hope God understands.",
		"There aren't enough priests on this island!",
		"The church was full, so I listened at the window.",
		"No church for me today. I'll pray at home tonight.",
		"I'd walk for hours if there was a church to go to.",
		"I prayed for a new church, and I'm still waiting.",
	},
	["no service: Fun"] = {
		"Nothing to do tonight. Again.",
		"I looked all over for some fun, but I didn't find any.",
		"No music, no dancing, no drinks. What kind of island is this?",
		"I'm so bored that I almost went back to work.",
		"I guess I'll stare at the wall again tonight.",
		"Where's the party tonight? I can't hear any music!",
		"All we ever do on this island is work and sleep.",
		"I really want to dance, but there's nowhere to go.",
		"I was so bored today that I moved all my furniture.",
		"I sat and watched the waves all evening. Again.",
		"No music, no dancing, no nothing!",
		"I got all dressed up, but there's nowhere to go.",
		"I went to bed early because there was nothing to do.",
		"I played dominoes against myself and lost.",
		"Every evening on this island is the same!",
	},
	["no food"] = {
		"There's no food, so I'll just drink some more water.",
		"There's nothing left at the market again!",
		"I'm so hungry I can't think straight.",
		"I looked everywhere for food and found nothing.",
		"I guess we're skipping dinner again.",
		"I never asked to go on a diet!",
		"I haven't had anything to eat since yesterday.",
		"Tonight's soup is just hot water.",
		"I went to bed without dinner again.",
		"All I had to eat today was a mango peel.",
		"I can smell somebody cooking. I'm so hungry!",
		"I went to the market, but the shelves are empty.",
		"I haven't eaten all day and my legs are shaking.",
		"I chewed on sugar cane all day, but I'm still hungry.",
		"There's nothing left in the house but salt.",
		"They say the harvest was good. Then where is the food?",
		"I dreamed about fried plantains all night.",
	},
	["no work"] = {
		"No work today, and no work yesterday either.",
		"I asked everywhere, but nobody needs another worker.",
		"Nobody is hiring. I'd hire me!",
		"How hard can it be to find a job on this island?",
		"I'll carry anything for anyone. I just need a job!",
		"I waited at the docks all morning and nobody hired me.",
		"The foreman told me to come back next week. Again!",
		"I hate it when people ask me what I do for a living.",
		"I can lift and I can dig, but nobody wants me!",
		"I walked all day looking for work. My feet hurt!",
		"I need a job so badly that I've swept my floor twice today!",
		"There's a long list of people looking for work.",
		"My hands are getting soft. I need to work!",
		"I fixed a neighbor's net today for a bowl of rice.",
		"They're building all over the island, so why not hire me?",
		"I put on my good shirt in case they hire me today!",
	},
	["can not find home"] = {
		"All the good houses are already taken.",
		"I can't afford anything better than what I have.",
		"No luck again, so I guess I'm staying where I am.",
		"I must have looked at every house on this island!",
		"I can't afford any of the houses I like.",
		"I walked past the good houses again. I want one!",
		"There are no good houses left on this island!",
		"I went to look at a house, along with forty other people!",
		"I just want a house with a real floor.",
		"They say they're building new houses. Where?",
		"I found a nice place, but somebody already lives there.",
		"The landlord looked at my old shoes and said no.",
		"I can't find a better house, so I'll patch the roof again.",
		"I asked for a new house and they put me on a list.",
		"All I want is a house with a window that closes!",
		"Even the crabs on the beach have a home!",
	},
	wander = {
		"I'm just walking. Don't mind me.",
		"I'm not going anywhere special.",
		"At least walking is still free.",
		"Let's go and see what the neighbors are up to.",
		"I really needed to stretch my legs.",
		"I think I'll take the long way today.",
		"The sea looks nice from here.",
		"If anyone asks, I'm very busy.",
		"You can't get lost on an island as small as this.",
		"I passed the same palm tree three times, so we're friends now.",
		"I waved at a pelican. It ignored me.",
		"I wonder where this road goes.",
		"I wonder what's at the end of this road.",
		"I'm in no hurry today, so I'll just walk around a bit.",
		"I've walked past the barber twice. I think I'm lost.",
		"What was that noise? I'm going to go look.",
		"I'm walking this way because it's shadier.",
		"I kicked a pebble all the way down the street.",
		"Nice wall. Very straight.",
		"I stepped over the crack, because you never know.",
		"That dog is going somewhere important.",
		"I'll just look at the sea for a minute.",
		"Which way did I come from?",
		"I like the sound my shoes make on the boards.",
		"There's a hat on the fence. Whose hat?",
		"I'm counting red doors. Two so far.",
		"I smell bread somewhere!",
		"Was it left at the palm tree, or right?",
		"The church bell rang just once. What does once mean?",
		"I saw my reflection and said good morning.",
		"A kite got stuck in that tree again.",
		"I'm taking the long way, for no reason.",
		"A very small snail is having a very long day.",
		"Somebody is frying something. Lucky somebody.",
		"I found a shell a long way from the water.",
		"I hummed all the way here.",
	},
	["going to rest"] = {
		"Time for a siesta. I've earned it!",
		"I'm going home to sleep, so wake me up for dinner.",
		"That's enough for today. I need my hammock.",
		"I need to lie down before anything else goes wrong.",
		"I can hardly keep my eyes open.",
		"I hope I dream about a day off.",
		"Sleep now. Problems later.",
		"I'm so tired I could fall asleep standing up.",
		"Good night, Tropico! Keep the noise down.",
		"I'll just close my eyes for a minute. Or ten hours.",
		"My feet are killing me. I'm going to bed.",
		"Finally, bed! Nobody bother me!",
		"I've been yawning since noon.",
		"If that rooster wakes me up early, I'll eat him!",
		"I hope the mosquitoes leave me alone tonight.",
		"What a long day! I need my pillow.",
	},
	["suppling food"] = {
		"The whole family is hungry. I'd better hurry!",
		"I hope there's something good left at the market.",
		"There's nothing to eat at home, so I'm off to the market!",
		"What am I going to cook for everybody tonight?",
		"I'm off to the market. I'll buy whatever they have.",
		"Everybody asked for something else, but they're all getting rice!",
		"If the fish is fresh, we'll have a feast tonight!",
		"If I don't get the food, nobody will!",
		"I always find the cheapest mangoes at the market.",
		"The fish seller always tries to cheat me!",
		"The pot at home is empty. I'd better hurry!",
		"Let's see... rice, beans, and what was the other thing?",
		"I'll just taste a little of it on the way home.",
		"I hope there's still some bread left at the market.",
	},
	["going to satisfy need: Food"] = {
		"Lunch is the best part of my day!",
		"I'm going to eat. Get out of my way!",
		"I've been thinking about food since breakfast.",
		"Food first. Everything else can wait.",
		"Mmm, something smells good over there!",
		"I'm so hungry I'd eat anything right now.",
		"I'm going to eat until somebody stops me.",
		"Is it lunchtime yet?",
		"I could eat a whole pig right now!",
		"Rice and beans again! I don't mind.",
		"I just want to eat in peace. Don't talk to me!",
		"Please let there be some goat stew left!",
		"I'm having seconds today. Maybe thirds!",
		"I'm never late for dinner!",
		"I hope the cook is in a good mood today.",
		"I don't care what I eat as long as it's hot.",
	},
	["going to satisfy need: Health"] = {
		"I have so many things to tell the doctor today.",
		"I hope there's no line at the doctor's today.",
		"My aunt says it's nothing, but I want to see a doctor.",
		"I'm going to the doctor. I hope the needle is small.",
		"This cough just won't go away.",
		"I hope the doctor knows what this is.",
		"My knee hurts every time it rains.",
		"I even took a bath before going to the doctor!",
		"My tooth hurts, but I'm scared to have it pulled!",
		"I should have gone to the doctor weeks ago.",
		"I hope I get the good doctor this time.",
		"My neighbor's medicine made it worse. I need a doctor!",
		"My stomach hurts. It must have been the fish.",
		"I hate it when the doctor's hands are cold!",
		"The waiting room is always full of people coughing.",
		"I'd better see the doctor while I can still walk.",
		"I've had a fever since Sunday. That's long enough!",
	},
	["going to satisfy need: Faith"] = {
		"I always feel better after I go to church.",
		"I'm going to pray for a good harvest.",
		"I'm off to church, because I have a lot to be thankful for.",
		"Time to confess my sins. This may take a while.",
		"I'm wearing my good shirt to church today.",
		"I'm going to light a candle for my mother.",
		"I have a lot to pray for this week.",
		"I'm late for Mass, and the bells are already ringing!",
		"It's always nice and cool inside the church.",
		"I hope the sermon is short today.",
		"Are you listening, God? I'm on my way!",
		"I love singing in church, even if I'm terrible at it.",
		"I always bring my grandmother's rosary to church.",
		"I like going to church. All my friends are there.",
		"I always wonder where the church money goes.",
	},
	["going to satisfy need: Fun"] = {
		"Work is over. Where's the music?",
		"Tonight I'm going to dance until I drop!",
		"I've waited all week for this!",
		"What I need is a cold drink and some good company.",
		"I'm going out tonight. Don't wait up!",
		"I'll have just one drink tonight. Maybe two.",
		"I combed my hair and I'm ready to party!",
		"The band only knows three songs, but I love them all.",
		"Nobody beats me at dominoes!",
		"I need some music after a day like this.",
		"I hear people laughing over there. Wait for me!",
		"When was the last time I had some fun?",
		"The rum is watered down, but who cares?",
		"I need a good laugh today.",
	},
	["going to work"] = {
		"I swear the {work} gets farther away every day.",
		"Another day at the {work}.",
		"Somebody has to do the work, and it's always me.",
		"Time to go to work and look busy.",
		"If I'm late for work, I'll blame the traffic.",
		"Time to earn my ${pay}.",
		"Is my day off over already?",
		"If I'm late again, the boss will kill me!",
		"I really don't feel like working today.",
		"My clean shirt won't stay clean for long.",
		"I'm early for work today! That never happens.",
		"They're waiting for me at the {work}.",
		"All this work for ${pay} a month...",
		"If the boss asks, I was on time!",
		"The same road to the same job, every single day.",
		"I'll do my share today, but not one bit more!",
	},
	["going to emigrate"] = {
		"I'm taking the next boat out of here!",
		"Goodbye, Tropico! I won't miss you.",
		"My bags are packed and I'm not coming back!",
		"There must be a better island than this one.",
		"I'm leaving this island and I'm never coming back!",
		"I sold everything I own to pay for this trip.",
		"I'm taking the next boat out. Goodbye, neighbors!",
		"I gave this island my best years, and for what?",
	},
	["low happiness"] = {
		"This isn't the life I wanted.",
		"I've had bad years, but this one is the worst.",
		"I tell everybody I'm fine, but I'm not.",
		"If things get any worse, I'm going to scream!",
		"I wish I could start all over again.",
		"Please don't ask me how I am.",
		"I'm just glad this day is over.",
		"What's the point of complaining when nobody listens?",
		"I tried to think of something good and gave up.",
		"I just want to sit and look at the sea.",
		"My mother said things would get better. When?",
		"I slept all Sunday and I'm still tired.",
		"Some days I want to get on a boat and never come back.",
		"What's wrong? Where do I start?",
		"I can't remember the last time I laughed.",
		"They say the island is doing well. I don't see it.",
	},
	["high happiness"] = {
		"I've been whistling all day long!",
		"Good food, good friends, good life!",
		"If this is a dream, don't wake me up!",
		"For once, I can't think of anything to complain about!",
		"Life is sweet on this island.",
		"I caught myself singing today!",
		"I have everything I ever wanted!",
		"Things are going so well for me. Knock on wood!",
		"I wrote to my cousin and had only good news!",
		"Why am I smiling? I'm just happy!",
		"I woke up happy today, even before my coffee!",
		"My mother always wanted me to have a life like this.",
		"Even the policeman said good morning to me today!",
		"I drank my coffee and watched the sunrise. Perfect!",
		"Nothing went wrong today. Not one thing!",
		"I wouldn't change a thing. Except the mosquitoes.",
	},
	["low respect"] = {
		"I'm sick of seeing El Presidente's face everywhere.",
		"I could run this island better than El Presidente!",
		"They say El Presidente loves the people. I don't see it.",
		"Another speech, another empty promise.",
		"El Presidente isn't getting my vote!",
		"El Presidente drove right past us, as always.",
		"We don't even have a well, but the Palace got a new fountain!",
		"Who needs another statue of El Presidente?",
		"El Presidente promises everything and does nothing.",
		"There's a party at the Palace every night. Who pays for it?",
		"El Presidente doesn't even know my name.",
		"El Presidente never fought in a war. Why all the medals?",
		"Everybody says El Presidente is a thief. They're right!",
		"I'd like to see El Presidente live on rice and beans.",
		"What has El Presidente ever done for us?",
	},
	["high respect"] = {
		"El Presidente always knows what's best for us.",
		"El Presidente is a great leader. And what a hat!",
		"El Presidente is the best thing that ever happened to us!",
		"I could listen to El Presidente all day!",
		"El Presidente is wise and kind, and probably listening.",
		"I hung El Presidente's portrait over my bed.",
		"El Presidente shook my hand once. I still haven't washed it!",
		"El Presidente built all of this for us!",
		"I would follow El Presidente anywhere!",
		"I don't always understand El Presidente, but I agree!",
		"El Presidente talked about our town in a speech!",
		"I don't worry. El Presidente takes care of everything.",
		"Nobody says bad things about El Presidente in my house!",
		"I always salute when I walk past the Palace.",
		"El Presidente has my vote, now and forever!",
		"I taught my parrot to say 'Viva El Presidente'!",
		"If you ask me, El Presidente deserves a raise!",
		"El Presidente works so hard for us. I worry sometimes.",
	},
	["new house"] = {
		"My new home even has a real door!",
		"I'm going to miss my old neighbors now that I've moved.",
		"I just moved in and I've already lost my keys!",
		"I like the new place. The roof doesn't even leak!",
		"New house, new life!",
		"I moved everything I own in just one trip.",
		"I have a new house! I've walked around it three times.",
		"It rained last night and I stayed dry. I love this house!",
		"I still can't believe this is my house.",
		"The new neighbors are staring at me.",
		"The floor in my new house is actually flat!",
		"My new house has windows that really open!",
		"I can't sleep because it's too quiet in the new house!",
		"I hung up my picture. Now it feels like home.",
		"My new house has a shelf! What do I put on it?",
		"My old house can fall down now. I don't care!",
		"My aunt came to see my new house, and she hates it.",
		"My new house has a lock on the door. I feel so rich!",
	},
	["got married"] = {
		"We're married! I can't stop smiling.",
		"We're married! The whole street came to the party.",
		"Now that I'm married, I'd better learn to cook.",
		"Nobody objected, so now I'm married!",
		"We're married! We own two chairs and a bed.",
		"I'm married! I can't stop looking at my ring.",
		"I got married in borrowed shoes, and I'm so happy!",
	},
	["got pregnant"] = {
		"There's a baby on the way and nothing is ready!",
		"I'm having a baby! I hope it sleeps at night.",
		"A baby is coming! We're going to need more room.",
		"I'm expecting a baby, and everybody has advice for me.",
		"I'm going to have a baby! Who should I tell first?",
		"Will the baby be a boy or a girl? I can't wait!",
	},
	["gave birth"] = {
		"The baby is here! Loud, hungry and perfect.",
		"The baby is finally here! I'll never sleep again.",
		"The baby is here! Ten fingers and ten toes!",
		"My baby looks just like my grandmother!",
		"I have a baby! I'm not ready for this!",
		"I never want to put my baby down.",
	},
	["grew up"] = {
		"I'm all grown up now. When does the fun start?",
		"I'm old enough to stay out late now!",
		"I'm an adult now, but I don't feel any different.",
		"I'm grown up now, and they already gave me a shovel!",
		"I'm old enough to work? But I was having fun!",
		"The neighbor shook my hand today, like I'm a grown-up!",
	},
	["new job"] = {
		"A new job at last! I hope the pay is good.",
		"I hope this new job is better than the last one.",
		"It's my first day at the {work}. I'm so nervous!",
		"I start a new job today. I hope the boss is nice.",
		"I told them I learn fast, so now I have to!",
		"It's my first day at the new job, and I'm a little nervous.",
		"My new job can't be worse than the old one.",
	},
	graduate = {
		"I graduated! My mother is going to cry all day.",
		"I got my diploma! It's going right on the wall.",
		"What am I supposed to do now that school is finally over?",
		"I graduated, and my whole family cried!",
		"I have a diploma! I'm going to hang it on the wall.",
		"I threw my graduation hat so high that I lost it.",
		"I finished school! Now what?",
	},
	["high school: study"] = {
		"Oh no, I forgot to do my homework!",
		"School again? But I went yesterday!",
		"I hope the teacher doesn't ask me anything today.",
		"I barely fit behind these little school desks.",
		"I'm finally learning to read properly.",
		"Time for school. Today I'm going to raise my hand!",
	},
	["college: study"] = {
		"I can always catch up on my sleep during the lecture.",
		"I only go to the university for the cafeteria.",
		"My head hurts from all this studying.",
		"I'm going to the library. It's nice and quiet there.",
		"I have class now, and I only read half the book.",
		"My family tells everyone I'll be a doctor. I'm not so sure.",
		"The professor talks too fast for me!",
		"I'm the first in my family to go to college!",
	},
	["need satisfied: Health"] = {
		"The doctor says I'm going to live!",
		"The doctor fixed me up. I feel as good as new!",
		"That medicine tasted awful, but I think it worked.",
		"The doctor looked at me and said 'hmm'. Is that good or bad?",
		"I saw the doctor, and it's nothing serious.",
		"The doctor told me to rest, and for once I'll do as I'm told.",
		"I feel better already! I should see the doctor more often.",
	},
	["need satisfied: Faith"] = {
		"I feel so much lighter after church.",
		"That was a good sermon. I only fell asleep once.",
		"My sins are forgiven! Time for some new ones.",
		"I prayed for my whole family today.",
		"Everybody sang in church today. It was beautiful!",
		"The priest gave me three Hail Marys. I did four, just in case.",
		"I love how quiet it is in church.",
	},
	["need satisfied: Fun"] = {
		"What a night! I'm going to regret it tomorrow.",
		"I danced until my feet hurt!",
		"I haven't laughed like that in years!",
		"That was fun! I should really go out more often.",
		"I laughed so hard that my belly hurts!",
		"I lost at dominoes again, but I had a good time.",
		"I sang with the band, and nobody stopped me!",
		"What a great time! I can't stop humming.",
	},
	["can't protest"] = {
		"I made a protest sign, but I'm too scared to use it.",
		"I'd join the protest, but I don't want to go to jail.",
		"I'm so angry! Shh, somebody might hear me.",
		"I wrote down my complaints, and then I burned them.",
	},
	["start protest"] = {
		"Enough is enough! I'm going out there to protest!",
		"I made my own protest sign. I hope I spelled it right.",
		"I've been quiet for years. Not today!",
		"I have a lot of complaints, so I brought a chair!",
		"I'm going out to shout at the government!",
	},
	["end protest"] = {
		"I shouted so much today that I lost my voice.",
		"The protest is over. I hope somebody listened.",
		"They wrote down my demands, so I'm going home.",
		"I need some sleep now so I can be angry again tomorrow.",
	},
	["watch protest"] = {
		"A protest! I'd better not stand too close.",
		"I agree with that protester, but I'm not going to say so.",
		"That protester is saying just what I think!",
		"I'd better keep walking. The police are watching.",
		"I hope this protest is over before the market opens.",
	},
	["watch speech"] = {
		"Is this the part where we're supposed to clap?",
		"I just nod at everything El Presidente says.",
		"El Presidente is speaking, but I can't hear a thing from here!",
		"El Presidente looked right at me during the speech!",
		"El Presidente promised us so much today. I hope it's true.",
		"El Presidente looks much taller on the posters.",
	},
	arrested = {
		"I didn't do anything! Not today, anyway.",
		"You've got the wrong person!",
		"They arrested me in the middle of dinner!",
		"They spelled my name wrong, but they arrested me anyway!",
		"What did I do? Nobody will tell me why I'm under arrest!",
		"Somebody please tell my family that the police took me!",
	},
	["am robbed"] = {
		"Help! I've been robbed!",
		"The thief took everything I had, which wasn't much.",
		"I got robbed! At least the thief said thank you.",
		"I was robbed on my own street!",
		"Thief! I called for the police, but only a dog came!",
		"Three people saw me get robbed, and nobody helped!",
	},
	["no service: Lux"] = {
		"I finally have money, and there's nothing to buy!",
		"The shops on this island sell nothing but junk.",
		"Everybody deserves something nice once in a while.",
		"All I want is one nice hat!",
		"I saved up for a radio, but nobody here sells them!",
		"I just want some soap that smells nice.",
		"I love this catalog. Too bad I can't buy any of it.",
		"The shop has brooms and nothing else!",
		"I'd like a mirror without a crack in it.",
		"All the nice things go straight to the Palace!",
		"I asked for perfume and they offered me kerosene!",
		"The shops here never have anything I want.",
		"I want new shoes, but there are none to buy.",
		"I work hard all month. I deserve something nice!",
		"My cousin in Miami has a refrigerator, so I want one too!",
		"I went shopping and came home with string.",
	},
	["need satisfied: Lux"] = {
		"I bought something shiny, and I love it already!",
		"I can't wait to show this off to the neighbors!",
		"I treated myself today. I deserve it!",
		"I bought it! I hope the neighbors are watching.",
		"I finally own something nice!",
		"It cost too much, but it's so beautiful!",
		"I just bought something so nice that I'm afraid to use it.",
	},
	["family member arrested"] = {
		"They took one of my family away, and nobody will say where.",
		"Someone in my family is in jail. I'm so worried.",
		"They arrested one of us today. Our home feels empty.",
		"I can't sleep while one of my family is in jail.",
		"Why did the police take someone from my family?",
		"They took one of my family to jail, and we can't even visit.",
	},
	["spouse death"] = {
		"My darling is gone. The house is too quiet now.",
		"I set out two plates again, out of habit.",
		"My love died today, and the bed feels so empty now.",
		"My love is gone. We were going to grow old together.",
		"I buried my love today and walked home alone.",
		"I still talk to my love, but nobody answers.",
	},
	["parent death"] = {
		"I lost one of my folks, and I wasn't ready to say goodbye.",
		"The one who raised me died today. I feel so alone.",
		"I lost one of my folks, and I still had so much to ask.",
		"I buried one of my folks today, and I wasn't ready.",
		"The house is so quiet with one of my folks gone.",
	},
	robbing = {
		"It's nothing personal. Now hand over the money!",
		"Give me your wallet! And your shoes!",
		"Hand over your money, please!",
		"Give me your money! I'm in a hurry!",
	},
	["become Constructor"] = {
		"I'm a builder now. Somebody hand me a hammer!",
		"I'm going to build the best houses on the island!",
		"I build houses now, and I hope they stay up.",
	},
	["become Teamster"] = {
		"I haul things for a living now. My back hurts already.",
		"They gave me my very own wheelbarrow!",
		"I'm a teamster now, and my back hurts already!",
		"My new job is to carry heavy things all day.",
	},
	["become Soldier"] = {
		"They gave me a rifle and a terrible haircut.",
		"I'm a soldier now. Who do I salute?",
		"My new army uniform is two sizes too big!",
		"I'm a soldier now. I hope nobody shoots at me!",
		"I swore to die for El Presidente. What was I thinking?",
	},
	["become Cadet"] = {
		"I'm a cadet now. So far I've only peeled potatoes.",
		"My first day at the academy! They gave me a wooden gun.",
		"The sergeant shouted at me all day long.",
		"I want to be an officer, but first I have to make my bed.",
	},
	["become Policeman"] = {
		"I am the law now. Mother is proud and the neighbors are nervous.",
		"They gave me a badge and a whistle! I love the whistle.",
		"I'm a policeman now, and everybody is suddenly nice to me.",
		"They gave me a list of people I can't arrest.",
	},
	["become Teacher"] = {
		"I'm a teacher now. Why are they all looking at me?",
		"Good morning, class. Sit down and be quiet!",
		"It's my first day as a teacher. I hope the children like me!",
		"The children all stood up when I walked in!",
		"I have to read the lesson before the children do.",
	},
	["become Professor"] = {
		"I'm a professor now. I should buy a pipe.",
		"They call me professor now. I feel smarter already!",
		"I'm a professor! My office is tiny, but it's mine.",
		"I hope the students don't ask me any hard questions.",
	},
	["become Doctor"] = {
		"I'm a doctor now, and suddenly my whole family is sick.",
		"It's my first day as a doctor. I hope nobody is very sick!",
		"I'm a doctor now, and everybody shows me their rashes.",
		"All I have in my medicine cabinet is aspirin.",
	},
	["become General"] = {
		"I'm a general now! Just look at all these medals!",
		"I'm the new General. What happened to the old one?",
		"I'm a General now! Where are my medals?",
	},
	["become Lumberjack"] = {
		"I'm a lumberjack now. Watch out, trees!",
		"I hope I still have all my fingers by tonight.",
		"I work in the forest now. It's nice and quiet.",
	},
	["become Miner"] = {
		"I'm a miner now. Goodbye, sunshine!",
		"They handed me a pick and pointed at a hole.",
		"It's my first day in the mine, and it's so dark down here!",
		"I wanted to go up in the world, and now I work down a mine.",
	},
	["become Native"] = {
		"They pay me to wear feathers and dance for the tourists.",
		"I get paid to wear a costume and dance. Not bad!",
		"This costume itches, but the tourists love it.",
		"My new job comes with a spear!",
	},
	["become Farmer"] = {
		"I'm a farmer now. I just hope something grows.",
		"I've never grown anything in my life!",
		"This field is much bigger than I thought.",
		"I'm a farmer now. Why do I have to get up so early?",
	},
	["become Rebel"] = {
		"I've joined the rebels. Don't tell my mother!",
		"From now on, El Presidente is going to hear from me!",
		"I'm a rebel now! No more paperwork!",
		"We rebels only have one rifle for all of us!",
		"Ever since I joined the rebels, the mosquitoes have been eating me alive.",
	},
	["become Fireman"] = {
		"I'm a fireman now. I look great in the helmet!",
		"They gave me a helmet and a bucket, but where's the hose?",
		"I love sliding down the pole at the fire station!",
		"I'm a fireman, and all the houses are made of wood!",
	},
	["become CustomsOfficer"] = {
		"I'm a customs officer now. Open that suitcase!",
		"I have my own stamp now, and I'm going to stamp everything!",
		"Now I get to look inside everybody's bags!",
		"A sailor gave me a cigar today. I like working at customs!",
	},
	["become Ranger"] = {
		"I'm a ranger now. It's just me and the trees.",
		"They gave me a hat and a whole forest to look after.",
		"I'm a ranger now. I hope there are no snakes.",
		"I will protect this forest! But from whom?",
	},
	["become StockBroker"] = {
		"I trade stocks now. I have no idea what they are.",
		"My new job is to shout numbers into a telephone.",
		"I lost a fortune on my first day, but luckily it wasn't mine!",
		"I'm a stock broker now. What is a stock?",
	},
	["become SWAT Member"] = {
		"I'm on the SWAT team now. This helmet is so cool!",
		"I'm on the SWAT team, but I'm afraid of heights!",
		"I can't remember all these SWAT hand signals.",
	},
	["become Office Worker Male"] = {
		"I have a desk! And a chair that spins!",
		"I work in an office now. What do we do here?",
		"They gave me my own stapler! Nobody else can touch it.",
		"I finally get to sit down at work!",
	},
	["become Office Worker Female"] = {
		"I have a desk! And a chair that spins!",
		"I work in an office now. What do we do here?",
		"They gave me my own stapler! Nobody else can touch it.",
		"I finally get to sit down at work!",
	},
	["become Minister Economy"] = {
		"I'm Minister of Economics now. Where's the money?",
		"I'm the Minister of the Economy! Where's all the money?",
		"They gave me the key to the Treasury! Big mistake.",
	},
	["become Minister Education"] = {
		"I'm Minister of Education now. No more homework!",
		"My old teacher can't believe I'm the Minister of Education!",
		"I'm Minister of Education. I hope I spelled that right.",
		"I'm Minister of Education, and I never even finished school!",
	},
	["become Minister Defence"] = {
		"As Minister of Defense, I should get my own tank!",
		"I'm the Minister of Defense. Who are we fighting?",
		"The whole army saluted me today! I could get used to this.",
		"I have a red telephone now, and I'm afraid to answer it.",
	},
	["become Minister Interior"] = {
		"I'm Minister of the Interior. What does that mean?",
		"I'm Minister of the Interior! Now I can read my own file.",
		"They gave me a big desk and a long list of suspects.",
	},
	["become Minister ForeignAffairs"] = {
		"As Minister of Foreign Affairs, I should buy a map.",
		"The Americans and the Soviets both want to be my friend!",
		"I've been practicing my handshake all morning.",
		"I'm the Foreign Minister. Who is angry with us today?",
	},
	["work Minister Economy"] = {
		"I changed some numbers and saved the economy!",
		"The budget is fine if you don't look too closely.",
		"We only announce the good numbers.",
	},
	["work Minister Education"] = {
		"Today I banned all the books I can't understand.",
		"El Presidente is on every page of the new history book.",
		"The school results are excellent this year. I made them up.",
	},
	["work Minister Defense"] = {
		"I inspected the troops. Both of them.",
		"We paid for six crates of rifles, but only five came.",
		"Our big parade scared all the chickens on the island.",
		"The generals want more money again.",
	},
	["work Minister Interior"] = {
		"I signed forty papers today and didn't read one.",
		"I know what you all said yesterday, because it's in my report.",
		"Somebody thanked the government. How suspicious!",
		"I love saying no to permits.",
	},
	["work Minister ForeignAffairs"] = {
		"The best part of my job is the embassy parties.",
		"I had lunch with the Americans and dinner with the Soviets.",
		"I tried to say hello in their language. Now they're angry.",
		"The foreign aid came with forty pages of rules.",
	},
	["capitalists supporter"] = {
		"I'm with the Capitalists now. I want to be rich!",
		"I like money, so I like the Capitalists.",
		"I counted my savings today. I want more!",
		"The Capitalists say anyone can get rich. I'm anyone!",
	},
	["communists supporter"] = {
		"We should share everything, starting with the Palace!",
		"The workers do all the work, and the boss gets all the money!",
		"The Communists call me comrade. It feels nice.",
	},
	["intellectuals supporter"] = {
		"I read a book. Now I have opinions.",
		"I like smart people, so I'm with the Intellectuals.",
		"The Intellectuals argue all night. I love it!",
		"I bought a book today, and I might even read it!",
	},
	["religious supporter"] = {
		"God first. Then lunch.",
		"The meek shall inherit the earth, and I'm very meek.",
		"I'm going to follow all the commandments. Well, most of them.",
		"I'd better be good if I want to go to Heaven.",
	},
	["militarists supporter"] = {
		"A strong army keeps us safe. And I love the parades!",
		"Soldiers are always on time. I like that.",
		"I trust a leader who wears a uniform.",
		"What this island needs is some discipline!",
	},
	["environmentalists supporter"] = {
		"They want to cut down my favorite tree. Never!",
		"The river was three different colors last week!",
		"Even the fish taste like the factory now.",
		"There were so many more trees here when I was small.",
	},
	["nationalists supporter"] = {
		"Tropico for Tropicans! But the tourists can keep paying.",
		"Our food, our music, our island!",
		"I was here first! Why does nobody ask me?",
		"Foreign advisers, foreign cars, foreign food! Enough!",
	},
	["work Constructor"] = {
		"If this house falls down, I'll blame the plans.",
		"Is this wall supposed to lean?",
		"We'll finish on time, I promise!",
		"We ran out of money, so there's no third floor.",
		"The roof is finished. I hope it doesn't leak.",
	},
	["work Teamster"] = {
		"My back is killing me!",
		"I carried this all the way up the hill. Wrong house!",
		"Why is everything so heavy today?",
		"What's in this crate? It weighs a ton!",
		"Now they want this crate back where I got it yesterday!",
	},
	["work Soldier"] = {
		"Still guarding. Still nothing to report.",
		"I've already polished these boots three times today.",
		"I've been standing here so long my legs fell asleep.",
		"I've been guarding this gate all day, and nobody came.",
		"My feet hurt from standing at this post.",
	},
	["work Cadet"] = {
		"One day I'll be a real soldier and stop peeling potatoes.",
		"Left, right, left... or was it right?",
		"Today we learned how to salute. Again.",
		"The sergeant only shouted at me twice today!",
	},
	["work Policeman"] = {
		"It's quiet today. Too quiet.",
		"I'm watching you. And you. Especially you.",
		"Keep walking. This is police business.",
		"No crime today. I wonder what they're hiding.",
		"Move along! Nothing to see here!",
	},
	["work Teacher"] = {
		"Today we learn the alphabet. Again.",
		"A student asked a good question today! I almost fainted.",
		"Be quiet and sit down! Please?",
		"We only have four books for the whole class.",
		"Nobody did their homework again!",
	},
	["work Professor"] = {
		"Half of my students slept through my lecture.",
		"I've been writing the same book for ten years.",
		"I can only teach the official history of Tropico.",
		"A student corrected me today, and she was right!",
		"My research is going well. Only ten more years!",
	},
	["work Doctor"] = {
		"Take two of these and don't call me in the morning.",
		"Next patient, please! Make it quick.",
		"I must have washed my hands a hundred times today.",
		"Forty patients today! I need a doctor myself.",
		"I tell my patients to eat better, and they just laugh.",
	},
	["work General"] = {
		"What this army needs is more medals!",
		"The troops love me. I ordered them to.",
		"I won the whole war on my map this morning!",
		"I told El Presidente the army is loyal, and I hope it is.",
	},
	["work Lumberjack"] = {
		"Timber! I love saying that.",
		"One more tree and I'm going home.",
		"My arms are so sore from chopping wood all day.",
		"It's a shame to cut down such a big old tree.",
		"Timber! Oh no, not on the foreman's bicycle!",
	},
	["work Miner"] = {
		"Back down the hole. See you tonight!",
		"I found something! Oh, it's just another rock.",
		"It's dark and dusty down here, but at least it pays.",
		"Why did the canary stop singing?",
		"I have dust in my ears, my nose and my lunch.",
	},
	["work Native"] = {
		"I'm only a native until five o'clock.",
		"The tourists took my picture, and I forgot to smile!",
		"The tourists love my ancient dance. I made it up!",
		"I beat this drum every hour, and my arms hurt.",
	},
	["work Farmer"] = {
		"The soil is good this year, but my back is sore.",
		"Grow faster, little plants!",
		"We could really use some rain around here.",
		"The goat got into the corn again!",
		"The birds are eating the seeds that I spent all day planting.",
	},
	["work Fireman"] = {
		"There are no fires today. I'm a little disappointed.",
		"Our fire truck is the shiniest thing on the island!",
		"The fire bell rang just when I was winning at dominoes!",
		"We saved the house, but the kitchen is gone.",
	},
	["work CustomsOfficer"] = {
		"Anything to declare? Come on, there must be something!",
		"Stamp, stamp, stamp, all day long...",
		"Passport, please! And what's in that big bag?",
		"For a small fee, your papers are just fine.",
	},
	["work Ranger"] = {
		"I counted all the parrots today, and one is missing!",
		"I love nature, but I can't stand the mosquitoes.",
		"I counted the trees again. They're all still here.",
		"The tourists keep trying to pet the snakes.",
	},
	["work StockBroker"] = {
		"Buy low, sell high. Or was it the other way?",
		"The market is up! No, wait, it's down...",
		"I have no idea what the market will do. Buy now!",
		"I sold shares in a mine I've never seen.",
	},
	["work SWAT Member"] = {
		"I'm always ready for action, but nothing ever happens.",
		"My helmet is too tight and I can't hear a thing.",
		"We surrounded the wrong building for six hours.",
		"I broke the window, and then I saw the door was open.",
	},
	["work Office Worker Male"] = {
		"All day I move papers from one pile to another.",
		"The typewriter is broken again. No work for me today!",
		"I typed ten letters today, and nobody will read them.",
		"I only work when the boss is looking.",
	},
	["work Office Worker Female"] = {
		"All day I move papers from one pile to another.",
		"The typewriter is broken again. No work for me today!",
		"I typed ten letters today, and nobody will read them.",
		"I only work when the boss is looking.",
	},
	["going to satisfy need: Lux"] = {
		"I'm going shopping! I love shopping!",
		"I saved up for months, and today I'm going to spend it!",
		"I hope the one I want is still in the shop.",
		"I don't need it, but I'm going to buy it anyway!",
	},
	["child death"] = {
		"I buried my child today. No parent should have to.",
		"My child has died, and I don't know what to do.",
		"My child died today. I still listen for the footsteps.",
		"It should've been me instead of my child.",
	},
	["start students protest"] = {
		"If we protest today, we miss the exam!",
		"The whole class walked out! Even the teacher!",
		"I stayed up all night painting this banner.",
		"We want better schools and longer holidays!",
	},
	["end students protest"] = {
		"The protest is over. Now I have to do my homework.",
		"I marched all day, and it was still better than math.",
		"I shouted so much that I lost my voice.",
	},
	["start environmentalists protest"] = {
		"Stop the smoke! We can't breathe!",
		"Somebody has to speak for the trees!",
		"The sea was blue when I was small. What happened?",
	},
	["end environmentalists protest"] = {
		"I shouted at the factory all day, and it's still smoking.",
		"Now that the protest is over, I'm picking up the trash.",
		"I'm going home. I hope I saved a few trees today.",
	},
	["start teacher protest"] = {
		"No more lessons until we get a real school!",
		"Today I'm teaching the government a lesson!",
		"At least my sign is spelled correctly!",
		"I've asked nicely for years. Now I'm shouting!",
	},
	["end teacher protest"] = {
		"Back to class. I hope the school is still standing.",
		"We marched all day, and the school roof still leaks.",
		"I hope somebody in the Palace heard us today.",
	},
	["fighting Person"] = {
		"All I have is this frying pan!",
		"I already threw both my shoes at you!",
		"Stand still so I can hit you!",
	},
	["fighting Soldier"] = {
		"Hold the line! Hey, where are you going?",
		"I should have listened during the drills!",
		"Drop your weapons! Please!",
	},
	["fighting Rebel"] = {
		"For Tropico and for freedom!",
		"I waited years in the jungle for this!",
		"We only have a few bullets, so don't waste them!",
	},
	["killed in battle"] = {
		"Ouch! I think they got me...",
		"They told me this would be easy...",
		"I should have ducked...",
		"Tell them I was brave...",
	},
	["run away"] = {
		"I'm just going to get help! Far away from here!",
		"Somebody has to survive and tell the story!",
		"Don't shoot! I was just leaving!",
	},
	["fight against coup"] = {
		"From today, the army runs this country!",
		"It's nothing personal, El Presidente!",
		"By tonight we'll have a general in the Palace!",
	},
	["fight for coup"] = {
		"Stay back! I still have four bullets!",
		"I swore to protect El Presidente. Now I have to do it!",
		"Stand firm! El Presidente is watching from the window!",
	},
	["fight against uprising"] = {
		"I know that man over there! He owes me money!",
		"Who's going to clean up this mess tomorrow?",
		"I just want to live to see tomorrow.",
	},
	["fight for uprising"] = {
		"I went to school with half of these people!",
		"My own cousin is fighting on the other side.",
		"One day the children will read about this in school!",
	},
	["defend palace"] = {
		"Hold the gate! El Presidente is still packing!",
		"We'll hold the Palace to the last man! I hope it's not me.",
		"Get off the Palace lawn!",
	},
	["attack palace"] = {
		"I've always wanted to see inside the Palace!",
		"Open up, El Presidente! We have some complaints!",
		"Where are you hiding, El Presidente?",
	},
	["attack building"] = {
		"Our taxes paid for this, so we can break it!",
		"Burn it down! No, wait, get the food out first!",
		"Down it comes! It was an ugly building anyway.",
	},
	["street riots native"] = {
		"I don't even know why I'm shouting anymore!",
		"This is our island! We were miserable here first!",
		"My grandfather came here by boat. No more boats!",
	},
	["street riots foreigners"] = {
		"I crossed an ocean to get away from this.",
		"We work hard and pay rent, just like you!",
		"I only came here to work! Leave me alone!",
	},
	["Death: Tsunami"] = {
		"Where did all the water go? I'll take a closer look...",
		"I always wanted a house closer to the sea...",
	},
	["Death: Hurricane"] = {
		"I only went out to get the laundry...",
		"There goes the roof... and here I go...",
	},
	["Death: Tornado"] = {
		"I can see my house from up here!",
		"Was that a flying goat?",
	},
	["Death: Heart attack"] = {
		"The doctor told me not to get too excited...",
		"Just one more flight of stairs...",
	},
	["Death: Cancer"] = {
		"I had so many plans for next year...",
		"I wish I had gone to the doctor sooner...",
	},
	["Death: Stroke"] = {
		"Wait, what was I going to say...",
		"That's strange, I can't feel my arm...",
	},
	["Death: Old age"] = {
		"I outlived three doctors. Not bad!",
		"It was a long life, and most of it was good.",
	},
	["Death: Diabetes"] = {
		"Why did I have to live on an island full of sugar...",
		"Just one last piece of cake...",
	},
	["Death: Boring Speech"] = {
		"Three hours, and El Presidente is still talking...",
		"I can't listen to one more word of this speech...",
	},
	["Death: Pneumonia"] = {
		"I thought it was only a cough...",
		"It hurts when I breathe...",
	},
	["Death: Flu"] = {
		"Killed by a sneeze. How embarrassing!",
		"This fever just won't go down...",
	},
	["Death: Hepatitis"] = {
		"I'm as yellow as a banana. That can't be good...",
		"I shouldn't have drunk from that well...",
	},
	["Death: Wrong medication"] = {
		"Was I only supposed to take one pill?",
		"Wait, these pills are for horses!",
	},
	["Death: Malnutrition"] = {
		"I'm so hungry... I just want to sleep...",
		"I dreamed about a full plate last night...",
	},
	["Death: Eliminated"] = {
		"Who are these men in dark suits?",
		"They'll say it was an accident...",
	},
	["Death: Industrial accident"] = {
		"The sign said this machine was safe...",
		"The foreman told me to hurry...",
	},
	["Death: Flu (health care)"] = {
		"The clinic told me to come back tomorrow...",
		"The line at the clinic was too long...",
	},
	["Death: Pneumonia (health care)"] = {
		"They said the doctor was on his way...",
		"I was next in line at the clinic...",
	},
	["Death: Hepatitis (health care)"] = {
		"The nearest doctor was too far away...",
		"I guess rum isn't medicine after all...",
	},
	["Death: Wrong medication (health care)"] = {
		"Even the doctor couldn't read the label...",
		"The doctor said these pills would fix everything...",
	},
	["Death: Killed during a special mission"] = {
		"They said this mission would be easy...",
		"I hope my family gets to keep the medal...",
	},
	["Death: killed in robbery"] = {
		"All this over a wallet.",
		"I only had five dollars on me...",
	},
	["Death: Mission Event"] = {
		"Why does it always have to be me?",
		"I knew today was going to be a bad day...",
	},
	["Death: Army Drill"] = {
		"The sergeant said these grenades weren't real...",
		"I thought we were using blanks...",
	},
	run_away = {
		"It's the police! Keep your wallet!",
		"They have guns! I should've stuck to stealing chickens.",
		"This was a bad idea! Run!",
	},
	shootout = {
		"You'll never take me alive! I hope!",
		"I'm not going back to jail, because the food is terrible!",
		"Come and get me! I still have six bullets!",
	},
	shootoutP = {
		"Police! Drop the gun, or I'll have to do paperwork!",
		"Police! You're surrounded! Well, by me.",
		"Stay calm, everyone! I did this once in training.",
	},
}

-- The same ids as a child or a teenager says them (and anybody under eighteen who already works).
local MORE_CHILD = {
	wander = {
		"Mama said go outside. She didn't say where.",
		"I'm following a chicken. I wonder where it's going.",
		"I found a really good stick!",
		"I skipped a stone six times! Okay, four.",
		"I know every dog on this street.",
		"I don't have to be home until supper!",
		"I can see our house from the top of the mango tree.",
		"I've counted eleven lizards today.",
		"We're playing shop, and I'm the shop.",
		"Worms don't have ears, so I told one a secret.",
		"I was a crab all morning. It was hard on my knees.",
		"Whoever says banana has to hop. That's the rule now.",
		"I'm the captain today because I said it first.",
		"The floor is the sea! Don't touch it!",
		"I taught a chicken to sit. She already knew how.",
		"We built a palace out of mud, and the dog moved in.",
		"I traded a bottle cap for a very good stick.",
		"We had a race, and the goat won.",
		"I'm invisible right now. Shh.",
		"We play school, and my friend is the meanest teacher.",
		"I found a rock that looks like a potato. Its name is Potato.",
		"If I spin and spin, the whole street keeps going!",
		"We made a boat out of a sandal, and it sank.",
		"My friend and I have a secret handshake. It takes forever.",
		"I said sorry first, so now we're friends again.",
		"I'm drawing a horse. So far it's mostly legs.",
		"We're playing doctor, and the cat is sick of it.",
		"I saw a bug today. I named it Tuesday.",
		"The waves ate our sand wall, so we'll make a bigger one.",
		"I'm practicing my scary face. Nobody is scared yet.",
		"Somebody has to be the monster. It's always me, and I love it!",
		"We buried a treasure and forgot where.",
		"I gave the new kid half my mango, and now we're friends.",
		"I can hop on one foot all the way to the corner!",
	},
	["going to rest"] = {
		"Mama says it's bedtime. Just five more minutes!",
		"I'm not tired! I'm just going to lie down for a bit.",
		"I share my bed with two cousins, and they kick.",
		"I can hear the grown-ups talking through the wall.",
		"I'm going to bed before Mama remembers my chores.",
		"Mama says sleep makes you grow, and I want to be tall!",
		"The mosquitoes always bite me when I sleep.",
		"If I go to sleep now, tomorrow will come sooner.",
		"Please leave the lamp on tonight.",
	},
	["going to satisfy need: Food"] = {
		"Mama is calling me to eat. I'm coming!",
		"I'm going to eat. Yes, I washed my hands!",
		"I hope it isn't fish again.",
		"If I get there first, I get the biggest piece.",
		"I'm going to eat everything on my plate!",
		"Yesterday the dog ate my bread. Not today!",
		"I'm so hungry that I could even eat vegetables.",
	},
	["no food"] = {
		"Mama says she isn't hungry, but she said that yesterday too.",
		"Mama sent me to bed early because there's no supper.",
		"When I asked what's for dinner, Papa said there isn't any.",
		"I can't stop thinking about bread.",
		"I chewed on sugar cane because there's no food.",
		"I'm hungry. Even the dog is hungry.",
	},
	["suppling food"] = {
		"Mama gave me money for food. I must not lose it!",
		"I'm bringing the food home. One little bite won't hurt!",
		"Mama said to come straight home with the food.",
		"Why is it always my turn to get the food?",
		"I hope I don't drop the eggs!",
		"I get the food for us now. Mama says I'm a big help.",
	},
	["going to satisfy need: Health"] = {
		"Mama is taking me to the doctor. I don't want to go!",
		"I only coughed once, and now I have to see the doctor.",
		"My arm hurts because I fell out of the mango tree!",
		"The doctor has sweets, so I don't mind going.",
		"Papa says the doctor won't hurt me, and I hope he's right.",
	},
	["going to satisfy need: Faith"] = {
		"Ow! Mama always combs my hair so hard for church.",
		"I'm wearing my good shoes to church, and they hurt.",
		"The old lady next door always snores in church.",
		"I have to sit still in church for a whole hour!",
		"I have to tell the priest what I did. Uh-oh.",
	},
	["going to satisfy need: Fun"] = {
		"My chores are done. I'm going out to play!",
		"We're playing ball in the street, and I'm the goalie!",
		"I can't sit still any longer!",
		"School's out! Let's go!",
		"I'm going to play until it gets dark.",
	},
	["no service: Health"] = {
		"Mama says I have a fever, but there's no doctor.",
		"I'm sick and there's no doctor, but at least there's no school.",
		"My tooth hurts, and there's nobody to pull it.",
		"I'm sick, and all I get is tea.",
		"I've been coughing for weeks.",
		"There's no doctor, so Papa washed my cut in the sea. Ouch!",
	},
	["no service: Faith"] = {
		"There's no church, so we pray at home with Papa.",
		"If there's no church, why must I wear this shirt?",
		"Mama is sad that we can't go to church.",
		"The church is too far to walk.",
		"Can God hear me if there's no church?",
	},
	["no service: Fun"] = {
		"I told Mama I was bored, so she gave me chores.",
		"I've played all my games a hundred times.",
		"I have a ball, so I'm playing with the wall. The wall is winning.",
		"I watched ants all day. That's how boring it is here!",
		"When is the circus coming to our island?",
		"Papa says it was even more boring when he was little.",
	},
	["no service: Lux"] = {
		"I want a bicycle, but the shop doesn't have any.",
		"My cousin has new shoes. I want new shoes too!",
		"The shop never has any toys.",
		"I asked for a radio for my birthday. I didn't get it.",
		"I look at the roller skates in the catalog every day.",
	},
	["need satisfied: Health"] = {
		"The doctor looked in my ears. It tickled!",
		"The doctor says I'm fine, so now I have to go to school.",
		"The doctor gave me a sweet for being brave.",
		"I feel better now. No more green mangoes!",
		"I got to stick out my tongue at the doctor!",
		"The doctor says I'll be taller than Papa!",
	},
	["need satisfied: Faith"] = {
		"I sang louder than everybody in church!",
		"I prayed for good grades, which is easier than studying.",
		"The priest talked and talked, and I almost fell asleep.",
		"I put Mama's coin in the plate all by myself.",
		"I was good in church the whole time. Almost.",
		"I counted all the candles in the church. Forty!",
	},
	["need satisfied: Fun"] = {
		"I won! I won! I won!",
		"That was so much fun that I forgot to eat.",
		"We played until it was too dark to see the ball.",
		"I'm all dirty, and Mama is going to be mad.",
		"That was fun! Can we do it again tomorrow?",
		"Why can't school be this much fun?",
	},
	["need satisfied: Lux"] = {
		"I got new shoes! I'm never taking them off!",
		"We have a radio now, but I'm not allowed to touch it.",
		"I have a new pencil with an eraser on the end!",
		"Mama bought new soap. Now I smell like flowers.",
		"I got a whole chocolate bar just for me!",
		"Look what I got from the shop!",
	},
	["high school: study"] = {
		"Our whole class has only one book.",
		"Mama says I have to go to school to be somebody.",
		"I like to look out of the window at school.",
		"Our island is just a tiny dot on the map at school.",
		"I hope there's no test today.",
		"I'm late for school again!",
	},
	["new house"] = {
		"We moved! I carried the chicken all the way.",
		"I ran through every room in our new house!",
		"Mama cried when she saw our new house. Happy tears!",
		"I have my own corner in the new house.",
		"Our new house smells funny.",
		"We have a new house, but I miss the old one.",
	},
	["can not find home"] = {
		"Papa went to look for a house. He came back sad.",
		"I sleep by the door. I want a real room.",
		"Papa says we have to stay in this house for now.",
		"We found a nice house, but somebody else got it.",
		"Nobody has a house big enough for all of us.",
		"I drew the house I want, and it has stairs!",
	},
	["low happiness"] = {
		"I scraped my knee, and now I have a very good scab.",
		"It's too hot to do anything but lie on the floor.",
		"It was a bad day until I found a blue rock.",
		"My shoes pinch, so I'm going barefoot like a goat.",
		"I got a splinter, and I was very brave. Mostly.",
		"I had a grumpy day, so I drew a grumpy fish.",
	},
	["high happiness"] = {
		"Mama sings when she cooks. That makes me happy.",
		"I'm full, and there's no school tomorrow!",
		"I'm happy! I don't even know why.",
		"We all ate outside today, and Papa told jokes.",
		"I ran all the way home just because I felt like it!",
		"I like the sea and the mangoes and my bed.",
	},
	["low respect"] = {
		"Papa shuts the window before he talks about El Presidente.",
		"Mama turned El Presidente's picture to the wall.",
		"At school we have to sing for El Presidente. I just hum.",
		"What does El Presidente do all day? Papa won't tell me.",
		"My uncle says bad things about El Presidente. Shh!",
		"My family has a funny name for El Presidente. I can't say it.",
	},
	["high respect"] = {
		"Mama says we have a roof thanks to El Presidente.",
		"When I grow up, I want to be El Presidente!",
		"We have a picture of El Presidente next to the saints.",
		"I waved at El Presidente's car, and it honked!",
		"My whole family likes El Presidente.",
		"I know all the words to the song about El Presidente.",
	},
	["watch speech"] = {
		"I climbed a tree to see El Presidente!",
		"Mama says to stand up straight and clap.",
		"Is the speech over yet?",
		"El Presidente waved at me!",
		"No school today because of the speech. Hooray!",
		"I hope El Presidente promises us more ice cream.",
	},
	["watch protest"] = {
		"Somebody is shouting in the street. What does the sign say?",
		"I want to watch the protest, but Mama says no.",
		"I know the one with the sign! We live on the same street.",
		"Everybody is shouting. Can I shout too?",
		"Does El Presidente hear them shouting?",
	},
	["am robbed"] = {
		"A man took the money Mama gave me for bread!",
		"He took my bag! My lunch was in it!",
		"I had no money, so the robber took my hat.",
		"I chased the robber, but he was too fast.",
		"I was so scared! I want to go home.",
		"Give it back! That's not even my money!",
	},
	["family member arrested"] = {
		"The police came to our house and took one of us away.",
		"Somebody in my family was arrested. Nobody tells me why.",
		"I keep looking at the door. I want them to come home.",
		"They arrested one of my family. I'm scared.",
		"When will they come home from prison?",
	},
	["parent death"] = {
		"I want everything to be like it was before.",
		"I went to school after the funeral, but I couldn't listen.",
		"Everyone at the funeral told me to be brave.",
	},
	["going to emigrate"] = {
		"We're going on a boat! I hope there are dolphins.",
		"Why can't we take the dog with us?",
		"Papa says there's snow where we're going!",
		"I told all my friends I'll send them a picture of snow.",
		"We have to leave before it gets light.",
		"Mama, will we ever come back here?",
	},
	["capitalists supporter"] = {
		"I sell mangoes to the other kids.",
		"Mama says nothing in life is free.",
		"I'm saving all my coins. I already have two!",
		"I want to be paid for sweeping the yard!",
		"It's my ball, so I make the rules.",
		"I'm going to be the richest person on this island!",
	},
	["communists supporter"] = {
		"Papa says we should share everything. Even my toys?",
		"If we're all equal, why do I go to bed first?",
		"My uncle says the workers will own the factory one day.",
		"It's not fair that some kids have no shoes.",
		"I weeded the garden, so some of the beans are mine!",
		"Papa calls everyone comrade now. Even the goat!",
	},
	["intellectuals supporter"] = {
		"I've read every book in our house. Both of them!",
		"Papa says if you can read, nobody can fool you.",
		"I asked why the sea is blue. Nobody knows!",
		"I told my uncle he was wrong, and I was right!",
		"I'd rather read than play outside.",
		"Mama says I'm the smart one in the family.",
	},
	["religious supporter"] = {
		"Papa says God sees everything. I'd better be good.",
		"We always say grace before we eat.",
		"The priest says I have a good heart.",
		"I gave my candy to a little kid, like the priest said.",
		"The saints have the best shelf in our house.",
		"I can't sleep because I told a lie.",
	},
	["militarists supporter"] = {
		"My cousin joined the army. I want to go too!",
		"I march to school every day. Left, right, left!",
		"A soldier let me wear his cap today!",
		"I want to be a general when I grow up.",
		"Papa and I always stand up when the soldiers march by.",
		"I salute the guard every morning. Once he saluted back!",
	},
	["environmentalists supporter"] = {
		"The factory smoke makes the birds go away.",
		"I put the crab back in the sea, and it pinched me!",
		"Don't cut down the trees! I climb on them.",
		"Was the river always this brown?",
		"Papa says we have to keep the island clean.",
	},
	["nationalists supporter"] = {
		"Papa says the Tropican way is the best way.",
		"My uncle doesn't like foreigners, but I met a nice one.",
		"We have a big flag over our door.",
		"I'm proud to be Tropican!",
		"We only eat food from our own island.",
		"Mama is teaching me the old songs of our island.",
	},
}

-- For these ids the game's own text is a grown-up's thought (a party, a robbery, a mortgage), so somebody young
-- says only the lines above.
local CHILD_ONLY = {
	["suppling food"] = true,
	["going to satisfy need: Fun"] = true,
	["need satisfied: Fun"] = true,
	["no service: Lux"] = true,
	["need satisfied: Lux"] = true,
	["can not find home"] = true,
	["low respect"] = true,
	["high respect"] = true,
	["watch protest"] = true,
	["am robbed"] = true,
	["going to emigrate"] = true,
	["capitalists supporter"] = true,
	["communists supporter"] = true,
	["intellectuals supporter"] = true,
	["religious supporter"] = true,
	["militarists supporter"] = true,
	["environmentalists supporter"] = true,
	["nationalists supporter"] = true,
}

-- The tourists' ids.
local MORE_TOURIST = {
	["arrival slob"] = {
		"This trip cost me $199. It had better be paradise!",
		"I'm finally here, but my suitcase isn't.",
		"I'm here! Where do I get my free drink?",
	},
	["arrival eco"] = {
		"I'm here for the birds. I hope there are parrots.",
		"I came for untouched nature, so who are all these people?",
		"I brought a snakebite kit. I hope I don't need it!",
	},
	["arrival spring"] = {
		"My parents think I'm at the library right now.",
		"Four of us, one room, two beds. This will be great!",
		"I spent all my book money on this trip.",
	},
	["arrival wealthy"] = {
		"My travel agent will hear about this!",
		"Why is nobody carrying my bags?",
		"What do you mean, there's no first-class exit?",
		"They said nobody knew this island. So why is there a line?",
	},
	["arrival child"] = {
		"I was sick the whole way here, but I'm fine now.",
		"Wow, real palm trees! Can I climb one?",
		"Mommy says there are no sharks here. I wanted to see one!",
	},
	["check in hotel"] = {
		"I can see the sea from my room if I stand on the bed.",
		"I'm going straight to bed after that long trip.",
		"There's a fan on the ceiling, and I hope it stays up there.",
		"I asked for a quiet room and got one next to the generator.",
	},
	["check in hotel child"] = {
		"There's a lizard on our ceiling! I named him Paco.",
		"I jumped on both beds already. This one is mine!",
		"Daddy tipped the man for our bags. I want a tip too!",
	},
	["idle slob"] = {
		"I'm as red as a lobster, and it hurts to sit down.",
		"I paid $3 for this hat. The next shop sells it for $1!",
		"I think my thumb is in all of my pictures.",
		"My package includes two meals a day. When's the next one?",
	},
	["idle eco"] = {
		"I've seen nine kinds of birds today!",
		"I asked a man the name of that tree. He said 'tree'.",
		"I think I'm lost, because this path isn't on my map.",
		"I picked up a pretty shell, but a crab lives in it.",
	},
	["idle spring"] = {
		"I slept until noon. This is the life!",
		"I fell asleep in the sun and only burned on one side.",
		"We've spent all our money, and it's only Wednesday.",
		"My friends have the room key, so where are they?",
	},
	["idle wealthy"] = {
		"How hard can it be to get ice in my drink?",
		"I asked for a limousine, and they sent a donkey.",
		"It's far too hot. Somebody should do something about it.",
		"What tiny houses! Do people really live in them?",
	},
	["idle child"] = {
		"A boy here can climb a palm tree with no shoes on!",
		"Daddy's nose is peeling, and he won't let me help.",
		"They only have coconut ice cream. I hate coconut!",
		"I put a crab in Mommy's bag. Don't tell her!",
	},
	["leave island happy"] = {
		"I'm going home with twelve rolls of film!",
		"I wish I could stay another week, but I'm broke.",
		"Such friendly people! I'll miss this place.",
	},
	["leave island happy child"] = {
		"I don't want to go home! Daddy had to carry me.",
		"I'm taking forty shells home in my suitcase.",
		"I learned to swim here! I can't wait to show my friends.",
	},
	["leave island average"] = {
		"It was all right. I'll tell my friends it was great.",
		"The sun was nice. The rest was so-so.",
		"I had a nice week, but I paid too much for it.",
	},
	["leave island average child"] = {
		"I liked the beach, but I missed television.",
		"I liked the lizards. Everything else was for grown-ups.",
		"The best part was the trip here. Now we get to do it again!",
	},
	["leave island unhappy"] = {
		"I'm going home early, and they won't give me a refund!",
		"The brochure lied about everything!",
		"The best thing I saw here was my ticket home.",
	},
	["leave island unhappy child"] = {
		"We're finally going! I packed my bag days ago.",
		"There was nothing to do here but write in my diary.",
		"Daddy says we'll laugh about this one day. I won't!",
	},
	["no attractions"] = {
		"I asked what there is to see here. Nobody could tell me.",
		"My guidebook has only one page about this island.",
		"There's nothing to see, so I took a picture of a goat.",
	},
	["visit attraction twice"] = {
		"The man at the door knows my name by now.",
		"I've seen this before, and it hasn't changed.",
		"Here again? Is there nothing else on this island?",
	},
	["visit attraction happy"] = {
		"I enjoyed that more than I expected.",
		"Bravo! I clapped until my hands hurt.",
		"That was worth every dollar!",
	},
	["visit attraction happy child"] = {
		"That was the best thing I've ever seen!",
		"I laughed so hard that I dropped my lemonade.",
		"I want to do that for a job when I grow up!",
	},
	["visit attraction unhappy"] = {
		"I paid good money for this?",
		"The sign outside was the best part.",
		"I took one picture, just to be polite.",
		"Well, I've seen it. Can we go now?",
	},
	["visit attraction unhappy child"] = {
		"Mommy says it's educational. That means it's boring.",
		"They wouldn't let me touch anything!",
		"Daddy said we'd go soon. That was ages ago!",
	},
	["on beach"] = {
		"I've been lying here since breakfast, and I'm not moving.",
		"I fell asleep under my book. Now I have a square tan.",
		"There's sand in my shoes and sand in my sandwich!",
		"I could watch the fishing boats all day.",
	},
	["on beach child"] = {
		"I'm digging a hole to the other side of the world!",
		"A wave took my bucket! Give it back!",
		"I'm only allowed in up to my knees. It's not fair!",
	},
	["guided tour"] = {
		"The guide says pirates used to live here. Where's the gold?",
		"I can't hear the guide. Did somebody say snake?",
		"I took a picture of it. I have no idea what it was.",
	},
	["guided tour child"] = {
		"Everybody walks so slowly! I want to go first.",
		"The guide said there are monkeys. Where are the monkeys?",
		"Why are we walking to a view when we have one at the hotel?",
		"I found a big rock, and Mommy has to carry it.",
	},
	["guided tour visit"] = {
		"We saw the hotel, the beach and the palace. Is that all?",
		"Everybody takes the same picture here, and so did I.",
		"What a view! Nobody told me about the climb, though.",
	},
	["guided tour visit child"] = {
		"I can see our hotel from here! It's so tiny!",
		"I want to throw a rock off the edge!",
		"Mommy says I should remember this forever. I'm hungry.",
	},
}

-- "going to work", for the jobs that have no thought of their own in the game: said by what the person is.
local GOING_TO_WORK = {
	{ "FactoryWorker", "Off to the {work}. Those machines won't run themselves.", "Another shift at the {work}. I can do it with my eyes closed." },
	{ "Dockworker", "To the docks! A ship just came in.", "To the docks. More crates to carry!" },
	{ "Fisherman", "Out to sea. I hope the fish are biting!", "Gone fishing. For work, sadly." },
	{ "Garbageman", "Somebody has to take out the trash.", "To work. Hold your nose." },
	{ "Journalist", "Off to write the news. All of it good, naturally.", "To the paper. I wonder what I'm allowed to write today." },
	{ "Banker", "To the bank. If only it were my money!", "Off to work. I love the smell of money!" },
	{ "Barmaid", "Off to the bar. People are thirsty!", "Another night of pouring drinks." },
	{ "Bishop", "To the cathedral. Souls don't save themselves.", "Off to work. My boss is always watching." },
	{ "Priest", "To church. Souls don't save themselves.", "Off to work. My boss is always watching." },
	{ "Bureaucrat", "To the office. So many forms to stamp!", "Another day, another stamp." },
	{ "Cook", "To the kitchen! What should I cook today?", "Off to cook. I get to taste everything!" },
	{ "Engineer", "To the plant. I hope I press the right buttons.", "Off to keep the lights on." },
	{ "Maid", "To the hotel. So many beds to make!", "Off to work. Tourists are so messy!" },
	{ "PitBoss", "To the casino. The house always wins!", "Off to watch people lose their money." },
	{ "Shopkeeper", "To the shop. I hope somebody buys something today.", "Time to open the shop!" },
	{ "Showgirl", "To the stage! Where are my feathers?", "Off to work. My feet already hurt." },
	{ "ProAthlete", "To the stadium. Today we win!", "Off to training. No pain, no gain!" },
	{ "Attendant", "Off to work. Smile at everybody!", "Off to help the tourists. They're always lost." },
	{ "SecretAgent", "Off to work. I can't say where.", "I'm going to work. I can't say more." },
}

-- a few words after a line about going somewhere, now and then: how the person is doing as they say it
local TAIL_IDS = { ["going to work"] = true, ["wander"] = true, ["going to rest"] = true, ["suppling food"] = true,
	["going to satisfy need: Food"] = true, ["going to satisfy need: Fun"] = true, ["going to satisfy need: Faith"] = true }
local TAILS = {
	home = { "Then back to my shack.", "A roof would be nice, one day.", "I wish I had a home to go to.",
		"I have no home to hurry back to.", "I hate living in a shack." },
	work = { "Nobody is waiting for me.", "I have plenty of time.", "I have nothing else to do.",
		"I don't have a job anyway." },
	food = { "I'm hungry, as usual.", "I can't stop thinking about dinner.",
		"My stomach is growling." },
	care = { "I can't get rid of this cough.", "I wish I could see a doctor.", "I ache all over.",
		"My knees hurt." },
	safety = { "I hope nobody robs me on the way.", "I'd better watch my wallet.", "I don't like walking alone.",
		"I want to be home before dark." },
	content = { "Life is good.", "Viva Tropico!", "I can't complain!", "What a day!" },
}

---------------------------------------------------------------------------------------------------
-- the bank: what is on a person's mind right now
--
-- One list for each thing that can be true of a person (see look_at below for when each one is). More words
-- in braces here; a line whose word cannot be filled in is not used:
--   {months}  how long the person has been in this need, as the people page counted it ("14 months")
--   {many}    how many people were in the same need at the last count
--   {price}   the lowest pay that gets a person in somewhere fun      {pay} their pay      {rent} their rent
--   {work}    where they work     {home} where they live     {spouse} their husband's or wife's first name
--   {kids}    how many children they have     {age} their age     {country} where they were born
--   {food}    a food the island produces      {school}, {parentwork}  a child's school, a parent's workplace
-- Keys beginning c_ are said by children, t_ by teenagers, baby by those under four; the rest by adults.

local TOPICS = {
	home = {
		"My roof has more holes than roof.",
		"They put me on a list for a home. How long is that list?",
		"They keep counting the homeless. Why don't they build houses?",
		"The shack leaks, but at least the rent is free.",
		"I built this shack myself. You can tell.",
		"I haven't had a proper home for {months}.",
		"There are {many} of us without a home. Where are the houses?",
		"When it rains outside, it rains inside too.",
		"All I want is four walls and a roof.",
		"I just want a door I can lock at night.",
		"I'm so tired of living like this.",
		"How can I get mail when I don't have an address?",
		"The wind took one of my walls last night.",
		"I just want to sleep under a real roof for once.",
		"A goat walked into my shack last night. I need a door!",
		"When it rains, my tin roof sounds like a drum.",
		"My sister wants to visit, but I don't know where she'd sleep.",
		"{months} without a real roof! When will I get a house?",
		"{many} of us have no home! Somebody build something!",
		"I wish I had a place to keep my things.",
		"My clothes got wet in the rain again.",
		"I'd build a house myself, but I can't pay for the bricks.",
		"They say I can't live here. Where else can I go?",
		"I walked past a nice house today. I wish it was mine.",
		"My grandmother had a better house than I do.",
		"I can't sleep because I hear every dog and rooster at night!",
	},
	work = {
		"I've been out of work for {months}.",
		"I'm not lazy! There just aren't any jobs out there.",
		"There are {many} of us fighting for the same few jobs.",
		"Every job wants a diploma, and I don't have one!",
		"I'm a good worker. Somebody just has to hire me!",
		"My mother keeps asking me if I've found a job yet.",
		"I'm so tired of sitting around doing nothing all day.",
		"I look for work every day and never find any.",
		"I'd take any job at this point!",
		"They say unemployment is low. It's one hundred percent in my house.",
		"The boss told me to come back tomorrow. Again!",
		"I polish my shoes every morning in case I find a job.",
		"I watch the boats come in all day. What else can I do?",
		"I've been out of work so long, my hands are soft.",
		"They gave the job to the foreman's cousin!",
		"{months} without a job! I'm going crazy!",
		"There are {many} of us without work. Somebody hire us!",
		"I still get up early, but I have nowhere to go.",
		"I even offered to work for free, and they still said no!",
		"I've asked everyone I know for a job.",
		"Even the mule at the dock has a job!",
		"People complain about their jobs. I wish I had one!",
		"I've been out of work so long that I miss Mondays.",
	},
	food = {
		"I went to bed hungry and woke up hungry.",
		"I'm too hungry to do anything today.",
		"I keep dreaming about a big plate of pineapple.",
		"There are {many} of us going hungry on this island!",
		"I haven't had a good meal in {months}.",
		"All I had for dinner last night was half a banana.",
		"I'm so thin you can count my ribs.",
		"They say everyone on this island eats well. I don't!",
		"When do we get some real food on this island?",
		"I made soup from the same old bone again.",
		"I hope the mangoes get ripe soon. I'm hungry!",
		"All I had for breakfast was a glass of water.",
		"The neighbor's chicken is starting to look delicious.",
		"Corn again! Isn't there anything else to eat?",
		"I haven't eaten well for {months}. I feel so weak.",
		"{many} of us don't get enough to eat. Somebody help us!",
		"I went to the market, but I couldn't buy anything.",
		"I can smell everybody's dinner but mine.",
		"I fished all morning and didn't catch a thing.",
		"What I'd give for a nice piece of meat!",
		"My whole dinner was one banana.",
		"I ate some weeds by the road, and now my stomach hurts.",
	},
	care = {
		"I've had this cough for as long as I can remember.",
		"I waited all morning for a doctor who never came.",
		"I've tried every home remedy there is.",
		"There are {many} of us who need a doctor.",
		"I've been waiting {months} to see a good doctor!",
		"I'm fine. I just need to lie down for a while.",
		"If I ignore it, maybe it will go away.",
		"The nearest good doctor is on another island.",
		"A good nap is the only medicine I have.",
		"Somebody should really take a look at this rash.",
		"The barber pulled my tooth. It was the wrong one!",
		"I can't find a doctor, so I'm chewing on some herbs.",
		"My back has been hurting for weeks.",
		"I haven't seen a real doctor for {months}.",
		"{many} sick people and no good doctor! How can that be?",
		"I cut my hand and washed it with rum, but it still hurts.",
		"My medicine has no label. I hope it's medicine!",
		"I tried an onion for my fever. Now I'm sick and I stink!",
		"My uncle got sick, and there was no doctor. I miss him.",
		"This pain just won't go away. I need a doctor.",
		"There's no doctor, so I went to the vet.",
	},
	safety = {
		"I sleep with one eye open.",
		"Go ahead and rob me, since I have nothing left!",
		"I always take the long way home. It's safer.",
		"There are {many} of us who don't feel safe here.",
		"I haven't felt safe for {months}.",
		"I know every thief in my neighborhood by name.",
		"I check the lock on my door three times every night.",
		"Where are the police when you need them?",
		"They say there's less crime these days. Where?",
		"I'm afraid to go out after dark.",
		"Somebody stole my rooster, and I know who did it!",
		"I carry a second wallet just for the robbers.",
		"I put bars on the window. Somebody stole the bars.",
		"They said it was fireworks last night. I don't think so.",
		"I've been scared for {months}. I jump at every noise.",
		"{many} of us are scared to go out at night!",
		"I'm always polite to the men on the corner. I'm scared of them.",
		"My neighbor's guard dog got stolen!",
		"I saw what happened on the corner, but I'm not talking.",
		"I just want to sit outside at night and not be afraid.",
		"I reported the theft, but nobody did anything.",
	},
	back = {
		"Things were finally going well, and now this.",
		"I really thought my bad days were over.",
		"I can't believe I'm right back where I started.",
		"It was good while it lasted.",
		"They helped me once. Can they do it again?",
		"Here we go again...",
		"I had it good for a while. Now it's all gone again.",
		"I'm back on the list of people in need.",
		"I told everybody my luck had changed. I was wrong.",
		"Bad luck is even worse the second time.",
		"Not this again! I thought my troubles were over.",
		"I need help again. I'm embarrassed to ask.",
		"Things got better for me, but it didn't last.",
	},
	liberty = {
		"I keep my opinions to myself these days.",
		"I love El Presidente! Did the police hear that?",
		"Freedom of speech is guaranteed. Freedom after speech, less so.",
		"I looked over my shoulder before thinking this.",
		"I whisper everything now, even when I'm alone.",
		"Somebody opens all my letters before I get to them.",
		"Why bother voting? We all know who is going to win.",
		"I never talk about the government with the neighbors.",
		"The newspaper says everybody is happy. I'm not!",
		"That man with the newspaper has been watching me for days.",
		"The radio only plays speeches by El Presidente.",
		"I told a joke about the government and nobody dared to laugh.",
		"We haven't seen my cousin since he complained out loud.",
		"I have nothing to hide, but I hide it anyway.",
		"We only talk about the weather at home, since it's safer.",
		"I never know who I can trust.",
		"Careful what you say! The neighbors are listening.",
		"I had to volunteer for the parade again.",
		"The book I want to read is forbidden.",
		"They asked for my opinion. I said I don't have one!",
		"I hope I don't talk in my sleep.",
	},
	fun_priced = {
		"It costs ${price} to get in? I only make ${pay}!",
		"I listen to the music from outside. It's free.",
		"I can't pay ${price} for one night out!",
		"Everyone is out having fun, and I can't afford it.",
		"Fun starts at ${price}. I stop at ${pay}.",
		"All the fun on this island is for rich people!",
		"The doorman laughed when I showed him my money.",
		"${price} just to get in? That's robbery!",
		"I just wanted to look inside, but they closed the curtain.",
		"I can hear the music, but I can't afford to go in.",
		"Don't they have a cheaper price for people like me?",
		"I'm too poor to have a good time.",
	},
	fun_none = {
		"There's nothing to do here but work and sleep.",
		"I watched the tide come in. That was my whole evening.",
		"For fun, I sit. Sometimes I stand.",
		"Why doesn't somebody open a cantina on this island?",
		"Nothing exciting ever happens on this island!",
		"We were so bored last night that we watched a moth fly around the lamp.",
		"The big event this week was a goat on a roof.",
		"There's nowhere to go on a Saturday night!",
		"I've heard my neighbor's stories a hundred times.",
		"We play cards every night, even though half of them are missing.",
		"I go to bed early. There's nothing else to do.",
	},
	fun = {
		"I haven't had a good time in ages.",
		"I'm so bored that I started talking to the chickens.",
		"I could really use a dance, or at least a drink.",
		"A tourist asked me what's fun here. I had no idea.",
		"I went out last night. I was home by eight.",
		"The same songs and the same people, every single night!",
		"I live on a holiday island and I still need a holiday!",
		"I went out to have fun, but it was boring.",
		"I've already done everything there is to do on this island!",
		"I went out to meet new people, but it was the same old ones!",
		"We do the same thing for fun every single week.",
	},
	faith_none = {
		"There's no church, so I just pray at home.",
		"My sins are piling up and there's no priest!",
		"A church would be nice. I'd even sit at the front.",
		"I pray out loud. People think I'm talking to myself.",
		"How can a whole island not have a church?",
		"There's no priest, so an old woman leads our prayers.",
		"My cousin had to get married without a priest.",
		"I put on my good clothes on Sunday, but there's no church.",
		"I pray at home. I hope God can hear me.",
		"We buried my uncle without a priest, and I hope he's at peace.",
	},
	faith = {
		"The church was full again, so I prayed outside.",
		"We need a bigger church. I can never get a seat.",
		"I got to church late and had to stand the whole time.",
		"I haven't confessed in months. It's a long list.",
		"Mass is always over before I can get there.",
		"I keep meaning to go to church, but I never make it.",
		"I always miss half the service because the church is so far away.",
		"I have a candle for my saint, but I can't get to church.",
		"There's a new priest? I haven't been to church in so long!",
		"I've missed a lot of Sundays. I hope God forgives me.",
		"My neighbor goes to church and prays for me too.",
	},
	job = {
		"All day at work I dream about the beach.",
		"My job is boring and my boss is even worse.",
		"I work at the {work}. I'd rather not talk about it.",
		"There must be easier ways to earn ${pay}!",
		"I thought my shift would never end today.",
		"I'm good at my job. That's the sad part.",
		"I start waiting for Friday on Monday morning.",
		"I asked for a raise, and they gave me more work!",
		"Somebody has to do my job. Why me?",
		"${pay} a month at the {work}? It's not worth it!",
		"I do the work of two people and get paid for one.",
		"I dreamed about work all night. They should pay me for that!",
		"The best part of my job is going home.",
		"I tell my sister that I like the {work}. I'm lying.",
		"I try to look busy when the boss walks by. It's exhausting!",
		"I walk to work as slowly as I can.",
	},
	pollution_home = {
		"I can taste the air here. That can't be good.",
		"I hung out white sheets and they came back gray!",
		"I remember when you could see the hills from here.",
		"Something is always burning around here.",
		"The fish taste like the factory now.",
		"The smoke makes me cough all night long.",
		"I sweep up the soot every day, and it comes right back.",
		"I keep the windows shut, but the smell still gets in.",
		"The water near my house is orange, and that can't be good.",
		"The tomatoes by my door look strange. I'm not eating those!",
		"The wind blows all the smoke right to the {home}.",
		"Even the mosquitoes don't want to live here!",
		"Everybody on my street is coughing, even the rooster.",
		"I wake up with soot in my nose every morning.",
		"Visitors always ask about the smell. What smell?",
		"They say smoke means progress. I can't breathe!",
	},
	respect = {
		"I waved at El Presidente and got nothing back.",
		"I'd like to give El Presidente a piece of my mind!",
		"My portrait of El Presidente hides a hole in the wall.",
		"I have some suggestions for El Presidente. A lot of them!",
		"I only clap at the speeches because everyone else does.",
		"El Presidente is good at promises and nothing else.",
		"Who put El Presidente in charge, anyway?",
		"They named a street after El Presidente. It's full of holes.",
		"If I hear one more speech from El Presidente, I'll scream!",
		"El Presidente looks younger on every new portrait.",
		"I took off my hat for El Presidente, but only because I was hot.",
		"I have nothing nice to say about El Presidente.",
		"Where did El Presidente get all those medals?",
		"El Presidente loves the people? I haven't noticed.",
		"When El Presidente says 'sacrifice', I hide my money.",
	},
	housing = {
		"The wind blows right through my walls.",
		"My roof is going to fall on my head one day!",
		"There are eleven of us living in two rooms!",
		"I have a home, but it's not a good one.",
		"The landlord says the damp is included in the rent.",
		"My home is so small that I can't stand up straight.",
		"There's a hole in my floor. Watch your step!",
		"I can hear my neighbor sneeze through the wall.",
		"My walls are damp, and so is my bed.",
		"My cousin came to stay for a week. That was two years ago!",
		"Something lives in my ceiling, and I'm afraid to look.",
		"There's a mushroom growing next to my bed!",
		"The {home} leaks every time it rains.",
		"The landlord looked at the crack in my wall and left.",
		"All I can see from my window is another window.",
		"It's so crowded at the {home}, I can't even turn around.",
		"I'd love to have a room all to myself.",
		"The paint is the only thing holding my wall up.",
		"There's a fountain at the Palace. At home we carry our water in a bucket.",
	},
	content = {
		"Life is good! What's the catch?",
		"I have food, a roof and a job. What else do I need?",
		"I have no complaints today. That's a first!",
		"Viva El Presidente! I mean it today.",
		"I'm happy. Please don't tell the tax office.",
		"Things are going well for me, and I hope it lasts.",
		"Rum or coffee? That's my biggest problem today.",
		"The sun is out and so am I.",
		"Somebody should thank El Presidente for me.",
		"I slept well, I ate well, and nobody shouted at me.",
		"I'm doing fine, and for once it's true.",
		"I like it here. I think I'll stay.",
		"I still have money left this month. Is that normal?",
		"Nothing bad happened today. I hope tomorrow is the same.",
		"I've been humming the same song all day. I like that song.",
		"I wasn't even mad when the rooster woke me at four.",
		"I have everything I need.",
		"Hot coffee and fresh bread. What a good morning!",
		"I'm in no hurry today.",
		"I said good morning to everybody today, even the soldiers.",
		"I sat down and did nothing for an hour. It was great!",
		"I took the long way home today, just because.",
		"I'm already making plans for next year!",
		"A mango fell right at my feet. It's my lucky day!",
		"I laughed so hard today, my belly hurts.",
		"I don't have any big worries this week.",
		"I had a long nap in my hammock. What a nice day!",
		"I wish this day would never end.",
		"I gave a coin to a poor man at the dock. It felt good.",
		"Yesterday was a good day, and so is today!",
		"I've been smiling all day and I don't know why.",
		"The rain waited until my washing was dry. Lucky me!",
		"My hammock, the sea and no worries!",
		"I used to think about leaving this island. Not anymore!",
		"What a good week! I hope the next one is just as good.",
	},
	c_home = {
		"Mama says we're on a list for a house. When is it our turn?",
		"There's a hole in our roof and the rain gets on my bed.",
		"Papa says it's bad that I can see the stars from my bed.",
		"Papa made our house out of old boards.",
		"When it rains we all sleep in the dry corner.",
		"A man came and counted us, but he didn't give us a house.",
		"We don't have an address. How do we get letters?",
		"Mama, when are we going to have a house?",
		"The wind took our door again. Papa went to get it.",
		"The goat next door has a better roof than we do!",
		"My friend's house has stairs! I want stairs too.",
		"Mama says we'll have a real house soon. How long is soon?",
	},
	c_food = {
		"I'm hungry. Mama says there will be food tomorrow.",
		"I drew a picture of a big dinner, and now I'm even hungrier.",
		"I asked Mama for more, but there wasn't any.",
		"Mama says she's not hungry, but I think she is.",
		"The soup is mostly water again.",
		"I know where all the mango trees are!",
		"My tummy is making noises. Can everybody hear it?",
		"Papa cut the bread really small today.",
		"I licked my plate clean and I'm still hungry.",
		"I'm saving half my bread for later.",
		"It's hard to sleep when I'm hungry.",
	},
	c_care = {
		"I keep coughing. When is the doctor coming?",
		"Grandma put smelly stuff on my chest. It didn't help.",
		"My tooth hurts, but I'm not telling Papa.",
		"What does a doctor look like? I've never seen one.",
		"Mama keeps feeling my forehead. She looks worried.",
		"I have thirty-one spots! I counted them.",
		"I gave my cold to everybody in our house. Sorry!",
		"Mama makes me drink tea with leaves in it. Yuck!",
		"Mama prays for me every night. I hope I get better.",
		"I have to stay in bed until I'm better. It's so boring!",
	},
	c_safety = {
		"I'm not allowed outside after dark. It's not fair!",
		"Mama holds my hand very tight when we walk home.",
		"Mama says I can't play outside after dark.",
		"When there's shouting outside, we lie on the floor.",
		"Papa puts the table against the door at night.",
		"I found a knife in the road! Mama made me leave it there.",
		"I saw a man climb out of a window with a radio!",
		"The big boys took my marbles! I want them back.",
		"Somebody stole our hen. I miss her.",
	},
	c_content = {
		"I caught a crab today and named him General!",
		"I'm going to be El Presidente when I grow up. Or a pirate!",
		"No school today! Best day of my life!",
		"I ate five mangoes today, all by myself!",
		"I'm the fastest runner on my whole street!",
		"Mama says I'm growing like a weed.",
		"I found the best stick in the whole world!",
		"When I grow up I want a hat like El Presidente's.",
		"I lost a tooth today! Do you want to see it?",
		"The dog comes when I call him now. Sometimes.",
		"I dug a big hole today. Tomorrow I'll make it bigger!",
		"Mama was singing today. I like it when she sings.",
		"I caught a lizard, and then I let it go.",
		"Papa took me fishing! We didn't catch anything.",
		"I have a secret place. Don't tell anybody!",
		"I can whistle now! Everybody wants me to stop.",
		"Grandma told me the story about the shark again.",
		"I played in the rain all day!",
		"It's almost my birthday! I hope I get a bicycle.",
		"I raced a boat along the beach and I almost won!",
		"I have eleven bottle caps. I'm rich!",
		"I got to stay up late last night!",
		"Nobody yelled at me today.",
	},
	overwhelmed = {
		"I have so many problems, I don't know where to start.",
		"I can't even think about tomorrow.",
		"Why does everything bad happen at once?",
		"I made it through today. That's enough for now.",
		"Even after sleeping all night, I'm still tired.",
		"It's just one problem after another!",
		"I'm too tired to worry anymore.",
		"People say it could be worse. How?",
		"I'd be happy with just one less problem.",
		"Every day is harder than the one before.",
		"I need help with everything!",
	},
	pollution_work = {
		"I come home from work so dirty, my dog barks at me.",
		"The air at the {work} makes me cough.",
		"There's dust all over my lunch again.",
		"The boss says the smell means business is good.",
		"I tie a rag over my face at work. It's black by lunch.",
		"I could find the {work} by the smell alone.",
		"Even the birds stay away from the place where I work.",
		"This job is bad for my lungs.",
		"The puddles at work are green. Is that normal?",
		"I can still taste the smoke when I get home from work.",
	},
	ugly = {
		"I live on an island, and I can't even see the sea!",
		"The only green thing on my street is a shutter.",
		"We had one tree on our street, and they cut it down!",
		"I have a great view of a wall.",
		"I planted a flower, and it's the only one on our street.",
		"Gray walls, gray road, gray everything!",
		"I saw a butterfly on my street! I think it was lost.",
		"They paved over the last bit of grass.",
		"The postcards show palm trees. Where are they?",
	},
	luxury = {
		"I've had the same bar of soap since Christmas.",
		"I keep dreaming about those shoes in the shop window.",
		"I'd like a cigar that I didn't find on the ground.",
		"My good shirt is also my only shirt.",
		"I can't buy anything nice with ${pay} a month.",
		"My sister's perfume bottle has been empty for years.",
		"Just once, I'd like to buy something I don't need!",
		"I wish I had a radio like my neighbors.",
		"I couldn't even buy my niece a ribbon for her birthday.",
		"I'm tired of mending my old clothes.",
		"Coffee with sugar? Only on Sundays.",
		"A little chocolate would make me so happy.",
	},
	pollution_here = {
		"I'm holding my breath until I get out of here!",
		"This smoke is making my eyes water.",
		"Is that a cloud or is it smoke?",
		"I can taste the air here. Yuck!",
		"I put on a clean shirt this morning. Look at it now!",
		"Why is the water here three different colors?",
		"I have to breathe through my sleeve here.",
		"What's that smell? Did something die here?",
		"The smoke is so thick, I said hello to a lamp post.",
		"I'm going to smell like this all day.",
	},
	unsafe_here = {
		"I hear footsteps behind me. I'd better walk faster!",
		"Just keep walking and look tough...",
		"Why are those men looking at my shoes?",
		"I'd better hold on to my wallet around here.",
		"All the shutters are closed. That's a bad sign.",
		"I don't like this street. I should have gone another way.",
		"Somebody just whistled, so I'm getting out of here!",
		"All the streetlamps here are broken.",
		"That man in the doorway gives me the creeps.",
	},
	pretty_here = {
		"It's so pretty here. I'm going to take my time.",
		"I hope nobody ever builds anything here.",
		"A nice breeze and some shade. What more do I need?",
		"This looks just like a postcard!",
		"Tourists pay for this view, and I get it for free!",
		"The light is so pretty through the palm trees.",
		"I could stand here and look at this all day.",
		"I forgot all my worries for a minute.",
		"It smells like flowers and the sea here.",
	},
	presidente_near_fan = {
		"El Presidente is right there! How do I look?",
		"El Presidente's hat is even bigger than on the posters!",
		"El Presidente waved, and I waved back with both hands!",
		"I can see El Presidente's medals from here!",
		"Wait until I tell everybody I saw El Presidente!",
		"I always stand up straight when El Presidente goes by.",
		"Viva El Presidente! Viva!",
	},
	presidente_near_foe = {
		"There's El Presidente. I'll just look the other way.",
		"I'm smiling at El Presidente, but I don't mean it.",
		"I only bowed because the guards were watching.",
		"I have a lot to say to El Presidente, but I don't dare.",
		"Those bodyguards are looking at me. Stay calm!",
		"Oh no, it's El Presidente! Quick, look busy!",
		"I had to cheer for El Presidente. I hope it sounded real.",
	},
	presidente_near = {
		"El Presidente just walked right past me!",
		"Hey, isn't that El Presidente over there?",
		"So that's why they cleaned the street! El Presidente is here.",
		"Should I ask El Presidente about the holes in my street?",
		"El Presidente's bodyguards have really nice shoes.",
		"I wonder what El Presidente has for lunch.",
		"All this fuss for one person!",
		"My neighbor won't believe that I saw El Presidente.",
	},
	hurricane = {
		"I'm hiding under the table until this wind stops.",
		"Even the palm trees are lying down!",
		"The radio told us to stay inside, and then it went dead.",
		"I just saw a chicken fly past in the wind!",
		"I hope something is left standing after this hurricane.",
	},
	tornado = {
		"That tornado is coming this way!",
		"The tornado took my wheelbarrow!",
		"The tornado took one house and left the next one. Why?",
		"I'm staying in this ditch until the tornado is gone.",
		"My neighbor's roof is in my yard, so where's mine?",
	},
	tsunami = {
		"The sea just pulled back from the beach. That can't be good.",
		"A big wave is coming! Everybody run uphill!",
		"There's a fishing boat in the middle of the street!",
		"The water came right into the houses.",
		"I never knew I could climb a palm tree that fast.",
	},
	volcano = {
		"The volcano is smoking. Is it supposed to do that?",
		"There's ash in my hair, my soup and my shoes.",
		"I don't like how warm the ground feels under my feet.",
		"Even the goats are running away from the volcano.",
		"Lava! I'm not staying to look at it.",
	},
	earthquake = {
		"The ground is shaking! Where do I go?",
		"All the dogs barked, and then everything shook.",
		"There's a crack in my wall. I can see the neighbors through it.",
		"I'm staying in the middle of the road, where nothing can fall on me.",
		"I've never prayed so much in one minute.",
	},
	drought = {
		"The corn only came up to my ankles this year.",
		"One cloud all day, and not a drop of rain.",
		"The pond is all mud now. Poor ducks.",
		"Everybody is praying for rain, even the people who never pray.",
		"I get one cup of water to wash with. One cup!",
		"Dust, dust, dust. When will it rain?",
	},
	fire = {
		"We need more buckets! The fire is spreading!",
		"So much smoke! Whose house is burning?",
		"People are carrying their furniture out into the street.",
		"I can feel the heat of the fire from all the way over here.",
		"Everybody ran to the fire. Some of them even helped.",
	},
	oilspill = {
		"The whole beach is black with oil.",
		"The sea smells like a gas station.",
		"The poor birds can't fly with all that oil on them.",
		"Who's going to buy fish that taste like oil?",
		"I went to the beach, and now my feet are black.",
		"They say oil is worth money. Not on my beach!",
	},
	uprising = {
		"They're shooting in the street, so I'm hiding under the bed.",
		"Both sides say they fight for me. Can't they do it somewhere else?",
		"I don't care who wins. I just want the shooting to stop.",
		"A man with a rifle asked whose side I'm on. Yours, I said.",
		"I need bread, but there's shooting outside.",
		"I put my mattress against the window, just in case.",
	},
	fired_recently = {
		"They said they didn't need me anymore. It still hurts.",
		"I trained a new man for a week. Then he got my job!",
		"I tell everybody I quit. I didn't quit.",
		"I still can't believe they fired me.",
		"The boss shook my hand, and then he fired me.",
		"They fired me, but I still wake up at five.",
		"They fired me! After everything I did for them!",
	},
	evicted_recently = {
		"They put my bed out in the street!",
		"It took them ten minutes to throw me out of my home.",
		"They said they needed my house, as if I didn't need it too!",
		"I still walk past my old house sometimes.",
		"At least they didn't break my furniture when they evicted me.",
		"One hour! That's all the time I got to pack.",
		"I don't know why I kept the key to my old house.",
	},
	arrested_before = {
		"They arrested me and then let me go without ever saying why.",
		"The police know my name now. I don't like it.",
		"The police asked me questions for two days. I was so tired.",
		"The police gave back my belt, but not my watch.",
		"I never want to see the inside of a cell again.",
		"I signed a paper to get out of jail, and I don't even know what it said.",
		"When people ask where I was, I don't say prison.",
		"They let me out for good behavior. It's hard to keep up!",
	},
	crime_work = {
		"I'm a thief now. At least I don't have a boss.",
		"Nobody would give me a job, so I became a thief.",
		"I'll stop stealing when somebody gives me a job.",
		"I only steal what I need. Well, almost.",
		"I told my mother I work at the docks.",
		"Everybody I rob is as poor as I am!",
		"All this stealing and running! My knees hurt.",
		"Nobody cared about me until I started stealing.",
		"I always say good evening before I rob somebody.",
		"I'm not a bad person, I'm just out of work.",
	},
	in_prison = {
		"At least they feed me in prison.",
		"I have a roof, a bed and a locked door.",
		"The guards count us every morning. Where would we go?",
		"They keep saying I'll get out soon.",
		"Nobody will tell me what I did!",
		"The guards look as bored as I am.",
		"I'm counting the days on the wall.",
		"My window looks out on a wall.",
		"Somebody in here snores all night long.",
		"This is the first roof I've had that doesn't leak.",
		"I miss home even more since {spouse} came to visit me today.",
		"{spouse} writes to me, but the guards read it first.",
		"The priest came to see us today. He didn't stay long.",
		"Somebody wrote 'I am innocent' on the wall. Me too!",
		"We get one hour a day in the yard. I walk in circles.",
		"I have to look at El Presidente's picture all day in here.",
		"They took my watch at the gate, so what time is it?",
		"I dreamed I was home again.",
	},
	in_camp = {
		"They call it a camp. Where are the hammocks?",
		"There's a man with a rifle watching me work.",
		"I work from sunrise to sunset, and nobody pays me.",
		"They say this work is good for me. I'm just tired.",
		"I always wanted steady work, but not like this!",
		"I wish I could sit down like the guard.",
		"At night I can see the lights of town. I want to go home.",
	},
	arrested_now = {
		"I'm coming, I'm coming! No need to push.",
		"Let go of my arm! I'm not running away.",
		"I'm under arrest, and I have to walk there too!",
		"There must be some mistake!",
		"Everybody is staring at me! This is so embarrassing.",
		"Wait! I left a pot on the stove!",
		"What did I do? Somebody tell me!",
	},
	family_arrested = {
		"They came at night and arrested one of us.",
		"They said it was only for a few questions.",
		"I bring food to the prison. I hope the guards hand it over.",
		"Nobody will say why they arrested one of my family.",
		"The neighbors don't talk to us since the arrest.",
		"I wish they'd let us visit the prison more often.",
		"There's an empty chair at our table.",
	},
	family_killed = {
		"We buried one of our family. Everybody knows how it happened.",
		"I can't give away the clothes of the one we lost.",
		"They killed one of my family, and I'm afraid to talk about it.",
		"There was no trial. They didn't even send a letter.",
		"I go to the grave every Sunday.",
		"We don't say the name at home anymore. It hurts too much.",
		"Some nights I still wait for the one who won't come home.",
		"They told me it was an accident. I was afraid to ask more.",
	},
	saw_killing = {
		"I didn't see anything. I wasn't even there!",
		"I heard the shots and stayed inside.",
		"Somebody I knew was killed, and nobody talks about it.",
		"I don't walk past that corner anymore, because somebody died there.",
		"Don't ask me what happened on our street.",
		"I can't forget what I saw that day.",
		"I should have helped. I was too afraid.",
	},
	bribed = {
		"El Presidente sent me some money. What a great leader!",
		"I took the bribe. Who wouldn't?",
		"El Presidente bought my loyalty. I should have asked for more!",
		"They paid me to keep quiet, so I'm keeping quiet.",
		"I felt bad about the bribe until I counted it.",
		"I bought new shoes with El Presidente's money.",
	},
	family_bribed = {
		"Somebody in my family took a bribe. Dinner is better now.",
		"Nobody at home complains about El Presidente since the money came.",
		"We have a new radio, and I know who paid for it.",
		"It's dirty money, but it buys good food.",
		"Where did my family get all this money? I'd better not ask.",
	},
	medal = {
		"They gave me a medal! What did I do?",
		"I wear my medal every day so nobody forgets.",
		"They pinned the medal right into my chest. Ouch!",
		"I can't buy bread with a medal.",
		"I look at my medal every night. I'm so proud!",
	},
	heretic = {
		"The priest called us heretics in front of everybody!",
		"The neighbors cross themselves when they see me.",
		"The priest says I'm going to hell.",
		"I'm not a heretic! I just missed a few Sundays.",
		"The church won't let me in. I hope God still will.",
	},
	protested = {
		"I went to the protest, but I hid my face behind my sign.",
		"We shouted at the palace all day. Nobody came out.",
		"I stayed at the back of the protest, close to the way out.",
		"I lost my voice at the protest, and nothing changed.",
		"A policeman wrote down my name at the protest. Uh-oh.",
		"So many people came to the protest! I'm not alone.",
		"I'll shout at the Palace all day. I just want to be home before dark.",
	},
	movies = {
		"In the movie El Presidente won the war alone!",
		"El Presidente is much taller in the movies.",
		"Everybody clapped after the movie. I was afraid not to.",
		"The island looked so nice in the movie. Where is that place?",
		"It's so nice and cool in the cinema. What was the movie about?",
	},
	speech = {
		"Two hours in the hot sun for a speech!",
		"El Presidente promised us everything. When do we get it?",
		"The speech was all about the future, but what about today?",
		"I couldn't hear a word of the speech, but I clapped.",
		"Somebody fainted during the speech. Lucky!",
		"El Presidente says we're one big family. That's why we argue.",
		"I wanted to leave the speech, but the soldiers were watching.",
	},
	voted_for = {
		"A policeman helped me vote for El Presidente. How kind!",
		"I voted for El Presidente. Was there anybody else on the list?",
		"I voted for El Presidente, and I hope the police know it!",
		"I voted for El Presidente, and we won!",
		"I voted for El Presidente. I hope I don't regret it.",
		"They gave me free rice for my vote. I love elections!",
	},
	prohibition = {
		"No more rum? What did we do to deserve this?",
		"The coffee at the bar tastes a lot like rum these days.",
		"I haven't had a drink since the ban. Not in public, anyway.",
		"We make the rum, but we can't drink it!",
		"The police poured all the rum into the sea. I almost cried.",
	},
	martial_law = {
		"There's a soldier on every corner. I try to smile.",
		"I have to be home by nine. I'm not a child!",
		"No elections until it's safe. When will that be?",
		"The soldiers checked my papers twice, and I was only buying bread.",
		"If the soldiers are here to protect me, why am I so scared?",
		"It's so quiet with the army in the streets. Too quiet.",
	},
	book_bbq = {
		"I hid my books under the bed. Don't tell anybody!",
		"I never liked reading until they burned the books.",
		"I've never seen books burn before. It made me sad.",
		"A soldier asked if I had any books. I said I can't read.",
		"Today they burn the books. What's next?",
		"The whole town smells like burned paper.",
	},
	contraception_ban = {
		"Another baby on the way next door. That makes six!",
		"The government wants more babies, but who's going to feed them?",
		"So many babies! Nobody on our street can sleep.",
		"The midwife never gets a day off now.",
		"How many children does El Presidente want us to have?",
	},
	conscription = {
		"The boy next door is a soldier now. He's so young!",
		"The army is looking for young men. They're all hiding.",
		"Everybody's son is in uniform now.",
		"My cousin got drafted. He says they shout all day.",
		"Who will work the fields if the army takes all the men?",
	},
	secret_police = {
		"There's no secret police. The secret police told me so!",
		"I'm nice to everybody now. Anybody could be a spy.",
		"My neighbor was gone for a week, and he won't say where he was.",
		"That man in the dark glasses is following me again!",
		"That car has been parked on my street for three days.",
	},
	wiretapping = {
		"What's that clicking on my phone?",
		"On the phone we only talk about the weather now.",
		"I hope the police enjoy listening to my aunt on the phone.",
		"Bad news? Don't tell me on the phone!",
		"I complained on the phone, and then the police came.",
		"They can't tap my phone. I don't have one!",
	},
	inquisition = {
		"I never miss church now. They check!",
		"A priest asked me about my neighbors. I said nothing.",
		"I confess every week now, just to be safe.",
		"I'm not a heretic! At least I don't think so.",
		"The church was full on Sunday because everybody is scared.",
		"I buried my lucky charms before the priests could find them.",
	},
	food_for_people = {
		"Double rations! I can't eat another bite.",
		"We had food left over after dinner! That never happens.",
		"Two plates for everybody! Long live El Presidente!",
		"They gave me double at the market. I thought it was a mistake.",
		"Even the dog is getting fat on double rations.",
		"We eat twice as much now. I hope the food doesn't run out.",
	},
	social_security = {
		"The old woman next door finally gets a pension.",
		"They pay people for being old now!",
		"Everybody visits my old uncle now that he's got a pension.",
		"The old men have money now. They still complain.",
		"Now they even pay students to study!",
	},
	literacy = {
		"Soon everybody on the island will know how to read!",
		"My neighbor's grandmother is learning to read at seventy!",
		"My neighbor can finally write his own name.",
		"I have to hide my letters now that everybody can read.",
		"The first word in the schoolbook is 'Presidente'.",
	},
	mardi_gras = {
		"I danced with somebody in a mask. Who was it?",
		"Three days of drums! I love carnival!",
		"There's a trumpet player asleep on my doorstep.",
		"I danced so much at carnival that my feet hurt.",
		"Even the grumpy people are dancing at carnival.",
	},
	tax_cut = {
		"They cut my taxes. Now I can buy one more mango!",
		"Taxes went down. Why didn't the prices?",
		"Even the tax collector was smiling today.",
		"Lower taxes! I could get used to this.",
		"The government is taking less of my money. What's the catch?",
	},
	free_houses = {
		"No more rent! I can't believe it.",
		"The rent collector has nothing to do now. Good!",
		"If houses are free, I want a bigger one!",
		"I still save up for the rent every month out of habit.",
		"Free houses for everybody! Where do I stand in line?",
	},
	print_money = {
		"Bread costs more every time I buy it!",
		"I have more money than ever, and I can't buy anything!",
		"El Presidente looks good on the new money. Too bad it's worthless.",
		"A mango cost a dollar last week. Now it costs three!",
		"My savings are worth less every day.",
		"The ink on the new money comes off on my fingers!",
	},
	nuclear_test = {
		"What was that big flash out at sea?",
		"They're testing bombs near our island? Who said yes to that?",
		"That bomb shook the whole island!",
		"They told us not to look at the bomb. I looked.",
		"Somebody got paid for that bomb test. It wasn't me.",
	},
	anti_litter = {
		"They fined me for dropping a mango skin!",
		"I don't want a fine, so where can I put this banana peel?",
		"The streets are so clean now!",
		"My hat fell off, and they fined me for littering!",
		"They fine us for littering. Who's going to fine the goats?",
	},
	sensitivity = {
		"The policeman asked about my feelings. That was strange.",
		"The police say please now, but they still arrest you.",
		"A policeman said sorry to me today! I nearly fainted.",
		"The police are so polite now. I don't trust it.",
		"I like watching the police try to be nice.",
	},
	same_sex_marriage = {
		"My cousin married the man he loves. I cried all day!",
		"Two women on our street got married. The whole street danced!",
		"There was a wedding today with two grooms. What a party!",
		"Two brides at one wedding, and the best cake I ever ate!",
		"The two men next door got married. They look so happy.",
	},
	papal_visit = {
		"I saw the Pope! Well, I saw his hat.",
		"The Pope blessed us all! I feel better already.",
		"They fixed the road for the Pope. He should come every year!",
		"I was so close to the Pope! I'll never forget it.",
		"The Pope waved at me! El Presidente waved too.",
	},
	national_day = {
		"They told us to celebrate, so I'm celebrating!",
		"A day off for everybody! I love this holiday.",
		"They gave me a flag and told me when to wave it.",
		"I sang the anthem, but I only know the first part.",
		"What are we celebrating again?",
		"I love the fireworks! My dog hates them.",
	},
	polit_education = {
		"Today's lesson was that everything is fine.",
		"They taught me the correct opinions today. I took notes.",
		"Every answer on the test was 'El Presidente'. I passed!",
		"Nobody asks questions in political class. We know better.",
		"I always fall asleep in political class.",
	},
	ideology_book = {
		"El Presidente's book has nice pictures, all of El Presidente.",
		"I tell everybody I finished El Presidente's book. I didn't.",
		"Two hundred pages of El Presidente's thoughts! Do I have to?",
		"Will there be a test on El Presidente's book?",
		"I keep El Presidente's book where visitors can see it.",
	},
	amnesty = {
		"My neighbor is back from prison. He's so thin.",
		"The rebels came down from the hills. They look just like us.",
		"They let the prisoners go. Their mothers are so happy.",
		"They forgave everybody! Even the rebels?",
		"My new neighbor used to be a rebel. He's very nice.",
	},
	air_standards = {
		"The factory owners are angry about the new rules. Good!",
		"The factory finally got in trouble for its smoke.",
		"I can smell the sea again! And the fish market too.",
		"The air is so clear today. I can see the whole street!",
		"My washing is still white when it dries!",
	},
	pay_low = {
		"I can count my pay on one hand.",
		"My pay is so small I thought the envelope was empty.",
		"I earn ${pay} a month, and it's gone in a week.",
		"That's the average pay on this island? It isn't mine!",
		"I asked for a raise. The boss is still laughing.",
		"All this work for so little money!",
		"I have a job, and I'm still poor.",
		"The boss at the {work} says we're family. I'd rather have money.",
		"The {work} pays me ${pay}. That has to be a mistake!",
		"Somebody on this island is rich. It isn't me.",
		"I go to the market just to look.",
		"I tell my family I earn more than ${pay}.",
		"Payday! I'm rich until tomorrow.",
		"They promised me a raise. I'm still waiting.",
		"With this pay I can retire when I'm a hundred and ten.",
		"Who would rob me when I only make ${pay} a month?",
		"My shoes have holes in them. Maybe I can buy new ones next year.",
		"Presidente says we should save money. Save which money?",
		"The Palace is lit all night. I go to bed early to save my candle.",
	},
	pay_high = {
		"${pay} a month! I can't stop telling people.",
		"I earn good money. Don't tell the neighbors!",
		"Now that I earn good money, I have a lot of cousins.",
		"I can buy the good rum every week!",
		"I earn more than most people here, and it feels great!",
		"Money isn't everything, but it sure helps.",
		"I feel bad that the farmers work harder than me and still earn less.",
		"I bought new shoes, and the old ones are still fine!",
		"I make ${pay} a month! I'd better not tell the neighbors.",
		"The shopkeeper is very nice to me now that I have money.",
		"I paid for everybody's drinks last week. I can afford it!",
		"I make ${pay} a month, so I even have some savings.",
		"I earn more than my father ever did.",
		"I have my own tailor now!",
	},
	rent_heavy = {
		"It feels like I only work to pay the rent.",
		"I got paid today. The rent took it already.",
		"The rent is ${rent} and I make ${pay}. How am I supposed to eat?",
		"I can hardly pay for the {home} anymore.",
		"The rent went up again, but my pay didn't.",
		"I could find a cheaper place, but it would be a shack.",
		"This roof costs me a fortune!",
		"After the rent I only have money left for rice.",
		"Rent day again! Maybe they'll forget about me.",
	},
	commute_far = {
		"I should find a job closer to home.",
		"I leave home in the dark and come back in the dark.",
		"I'm tired before I even get to work!",
		"I have to get up before the rooster to get to work.",
		"I ate my lunch on the way to work again.",
		"It's such a long walk to work that I need new shoes again.",
		"I cross the whole island every day to get to work.",
		"Who put the {work} so far away?",
		"Every morning I think about turning around and going home.",
	},
	commute_near = {
		"I live next to my job, and I'm still late!",
		"I can see the {work} from my bed. I wish I couldn't.",
		"I can go home for lunch every day!",
		"No long walk for me. I work right around the corner.",
		"I live so close to work that the boss comes and wakes me up.",
	},
	married = {
		"{spouse} snores like a factory, but I'd miss it.",
		"{spouse} always gives me the bigger half of the mango.",
		"{spouse} worries too much about me.",
		"{spouse} tells our wedding story wrong every time.",
		"{spouse} always sings in the kitchen. I love it.",
		"We argue all the time, but I'd marry the same person again.",
		"Somebody at home knows just how I like my coffee.",
		"I'm married, so I lose every argument.",
		"We only have one good chair at home, so we take turns.",
	},
	kids = {
		"One mango for {kids} children. This won't end well.",
		"I have {kids} children and only two hands!",
		"I count the children every night. All here!",
		"The youngest always gets the old clothes.",
		"The children are too quiet. What did they break?",
		"Which of my {kids} children took my hat?",
		"I told the children money doesn't grow on trees. They went to look.",
		"My children fight all day and sleep like angels.",
		"My children eat like soldiers!",
		"I used to sleep late. Then I had children.",
	},
	one_kid = {
		"I only have one child, and I worry all day long.",
		"My child wants a little brother or sister. We'll see.",
		"My child thinks I'm the strongest person on the island!",
		"My child drew a picture of me. Do I look like that?",
		"How can one child make such a mess?",
	},
	single = {
		"Another dinner for one.",
		"Everybody keeps asking when I'll get married.",
		"Nobody is waiting for me at home.",
		"They always put me next to the priest at weddings.",
		"I'd like to get married, but I've met everybody here already.",
		"I have the whole hammock to myself!",
	},
	pregnant = {
		"The baby kicked again! I can't wait to meet it.",
		"Everybody at the market tries to guess if it's a boy or a girl.",
		"I'm eating for two now, and we both want guava.",
		"I can't see my feet anymore! Are they still there?",
		"I hope my baby will be happy on this island.",
	},
	young_adult = {
		"I'm {age} and I know everything!",
		"I'm old enough to vote now. I feel so important.",
		"The old folks always say everything was better before.",
		"Maybe I'll leave this island one day. Maybe I'll run it!",
		"At {age} my father had his own boat, and I can't even swim.",
		"I'm a grown-up now, but everybody still calls me a kid!",
		"I have big plans. I just need some money first.",
		"Why does everybody older than me give me advice?",
	},
	student = {
		"I hope the teacher doesn't call on me today.",
		"I'm too big for these school desks.",
		"I hope this diploma gets me a better job.",
		"I read all night, and now I don't remember any of it.",
		"So many books to read! My head hurts.",
		"Exams are next week. I've started praying.",
	},
	no_schooling = {
		"I sign my name with an X. It's a very good X.",
		"There's a new notice on the wall, and I wish I could read it.",
		"I count on my fingers. It works fine up to ten.",
		"I never got to go to school. I wonder what it's like.",
		"I never went to school, but I know when it's going to rain.",
		"People who can read get all the easy jobs.",
		"I can't read the newspaper, but I like the pictures.",
	},
	educated = {
		"I can't read my own diploma because it's in Latin.",
		"The whole street brings me their letters to read.",
		"I went to college, but my family still doesn't listen to me.",
		"My mother tells everybody that I went to college.",
		"I can name every capital in the world! Nobody ever asks.",
		"Did I really study all those years for this?",
	},
	immigrant = {
		"I came here from {country} for the sunshine.",
		"I miss {country}. I never thought I'd say that.",
		"Everybody here just calls me the one from {country}.",
		"My family in {country} keeps asking if I eat enough.",
		"Nobody here knows where {country} is.",
		"People always ask me where I'm from.",
		"I came here with one suitcase and a big dream.",
		"Last night I dreamed about my old country.",
		"I finally know all the words to the anthem!",
		"The food here is strange, but I'm getting used to it.",
		"The customs man asked if I had any cockroaches. I said not on me.",
	},
	retired = {
		"I'm retired, but I still wake up before dawn.",
		"My pension came today! I'm going to buy something nice.",
		"I worked all my life. Now I get to sit down.",
		"The pension isn't much, but it always comes.",
		"I like watching the young ones go to work.",
		"I have so much free time now. What do I do with it?",
	},
	retired_poor = {
		"I retired, but nobody told my stomach.",
		"I worked for forty years and all I got was a handshake.",
		"I don't get a pension. I live off my neighbors.",
		"Who's going to feed me now that I'm too old to work?",
		"My savings won't last much longer. What do I do then?",
		"I sit in the shade all day. At least that's free.",
		"When will El Presidente give us old folks a pension?",
	},
	smart = {
		"People say I think too much. I'll have to think about that.",
		"Nobody wants to play dominoes with me because I always win.",
		"Everybody comes to me with their problems.",
		"I don't believe everything I read in the newspaper.",
		"Does anybody else on this island ever think?",
	},
	dim = {
		"People always have to explain things to me twice.",
		"I'm a little slow, but I get there in the end.",
		"I lost at dominoes again. I still like playing.",
		"I don't worry about much. I sleep like a baby.",
		"I didn't understand a word of that, but I nodded.",
		"I'm no good with books, but I'm great with chickens.",
	},
	brave = {
		"When something goes bang, I go and look.",
		"I told a soldier to get off my foot!",
		"Everybody is afraid of that big dog. I pet him every day.",
		"I'm not afraid of anything! Well, maybe snakes.",
		"Why is everybody so scared all the time?",
	},
	timid = {
		"I heard a noise last night. I hid under the blanket.",
		"I'd complain, but somebody might hear me.",
		"I always cross the street when I see a dog.",
		"That rooster scares me every single morning.",
		"I was too shy to tell them they gave me the wrong change.",
		"Is somebody following me? I'd better walk faster.",
		"The lamp on my corner came on. I might go out after all.",
	},
	leader = {
		"Somebody has to take charge. It's usually me.",
		"Why does everybody always follow me?",
		"If you want something done right, ask me.",
		"The whole street wants me to talk to the landlord.",
		"I've been bossing people around since I was six.",
	},
	follower = {
		"Somebody else can decide. I'll just help.",
		"I saw a line, so I got in it. What is it for?",
		"Don't ask me. What does everybody else think?",
		"You go first. I'll be right behind you.",
		"I agreed with everybody at the meeting. It's easier that way.",
	},
	f_capitalists = {
		"I'm going to start my own business one day!",
		"I check the price of sugar every morning.",
		"I want to own a factory. Two would be even better!",
		"If it's free, it can't be any good.",
	},
	f_communists = {
		"I call everybody comrade, even the baker.",
		"Our party meetings are so long! Everybody has to give a speech.",
		"We should all share everything! My neighbor can go first.",
	},
	f_intellectuals = {
		"There are four of us in the book club and only one book.",
		"I wrote a letter to the newspaper, but they didn't print it.",
		"We argued about politics until midnight.",
		"This island needs more libraries and fewer parades!",
	},
	f_religious = {
		"I got to church before the priest this morning!",
		"I pray for the whole island every night.",
		"There's too much dancing on this island.",
		"I never miss a saint's day, and there are a lot of them.",
	},
	f_militarists = {
		"I polish my boots every Sunday.",
		"I love a good parade! Everybody marching in step!",
		"Stand up straight when the flag goes by!",
	},
	f_environmentalists = {
		"I planted a tree today. I hope the goats don't eat it.",
		"There are fewer pelicans every year. Does anybody care?",
		"I pick up trash on the beach, but there's always more.",
	},
	f_nationalists = {
		"Tropico for Tropicans, I say!",
		"I only buy shoes made in Tropico, even if they hurt.",
		"The tourists can look around, but then they should go home.",
		"I have the biggest flag on the whole street!",
	},
	f_loyalists = {
		"El Presidente knows best!",
		"I have a portrait of El Presidente in every room.",
		"Why do people complain? El Presidente built this town!",
		"I love my goat so much that I named it after El Presidente.",
	},
	good_home = {
		"My roof doesn't leak! Not even a little.",
		"I love living in the {home}!",
		"I have a door that locks and windows that open. I'm happy.",
		"The walls are so thick that I can't hear the neighbors.",
		"I have a real floor! I sweep it every day.",
		"My home is nice enough to invite the priest for dinner.",
		"We have a whole room just for sitting!",
		"I put up a shelf today, so now I need things to put on it.",
		"I love coming home at the end of the day.",
		"There's running water in the {home}!",
		"Even my mother couldn't find anything wrong with my house.",
		"The roof of the {home} never leaks.",
		"I have room for guests now. I hope they don't all come!",
		"The wind blew all night, and my house is still standing.",
		"I painted my door blue. It looks beautiful!",
		"I never want to move out of the {home}.",
		"It's so nice and cool inside my house.",
	},
	well_fed = {
		"I was so full that I couldn't finish my plate!",
		"Meat on Sunday and fish on Friday. I eat like a king!",
		"I can't remember the last time I was hungry.",
		"My shirt is getting tight. The food is just too good.",
		"Fish, fruit and then a nap. This is the life!",
		"What should I eat today? There's so much to choose from.",
		"I know what's for supper tonight, and I can't wait!",
		"I cooked pork with my neighbor today. Delicious!",
		"We had cheese at lunch today. Cheese!",
		"I had fresh papaya for breakfast.",
		"I ate so much that I need a nap.",
		"I don't worry about food anymore.",
		"There was too much pepper in the soup, but I ate it all.",
		"I eat three times a day now!",
		"My belt is getting tight. Life is good!",
	},
	good_doctor = {
		"I went to the clinic with a cough and they fixed it!",
		"The medicine tastes awful, but it works.",
		"The doctor told me to rest more. What a great doctor!",
		"My doctor knows me by name.",
		"I hardly had to wait at the clinic today.",
		"The doctor says I'm in great shape!",
		"The doctor listened to my chest and said I'm fine.",
		"The doctors here even wash their hands!",
		"The pills worked! I feel like new.",
		"I got a candy after my shot, just like the kids.",
		"The doctor pulled the right tooth this time!",
		"The nurse is so nice, I almost like being sick.",
		"It's good to know there's a doctor nearby.",
		"The doctor says no more rum. I want another doctor!",
	},
	feels_safe = {
		"I forgot to lock my door and nothing was stolen!",
		"The policeman on my street looks bored. That's good!",
		"I walked home in the dark and I wasn't scared at all.",
		"Somebody stole a bicycle here once. They brought it back.",
		"I lent my neighbor a ladder and I got it back!",
		"It's so quiet on our street at night.",
		"I lost my door key, and I'm not even worried.",
		"Our watchdog sleeps all night. So do I.",
		"The children on our street can play outside after dark.",
		"The only crime on our street is my neighbor's trumpet.",
		"When somebody knocks at night, I just open the door.",
		"The police only come to our street when they're lost.",
		"I fell asleep on a bench, and nobody stole my wallet!",
		"I sleep with all my windows open.",
	},
	free = {
		"The newspaper made fun of El Presidente and nobody got arrested!",
		"I said what I think of the government, and I'm still here!",
		"I complained about the government to a policeman. He agreed!",
		"I can listen to any radio station I want.",
		"I can read any book I like. Nobody checks.",
		"It feels good to say what I think out loud.",
		"My neighbor and I argue about politics all day long.",
		"I wrote a complaint and signed my real name!",
		"I can vote for anyone I want.",
		"I told a joke about El Presidente, and everybody laughed!",
		"Nobody opens my letters before I do.",
		"I said the government is wrong, and nothing happened to me!",
		"I can say what I think here.",
		"I don't think anyone is spying on me.",
		"I say what I think, and I sleep well at night.",
	},
	good_fun = {
		"I danced so much that my feet hurt.",
		"There's music somewhere every night, so when do people sleep?",
		"I went out on Friday and came home on Saturday.",
		"The band played my favorite song twice!",
		"I won at cards last night. Drinks are on me!",
		"I laughed so hard at the show that I cried.",
		"I've seen the same show twice, and I'd go again!",
		"I danced all night in my best shirt!",
		"I think the singer winked at me last night.",
		"I sang all the way home last night. Sorry, neighbors!",
		"My feet hurt and my voice is gone. What a night!",
		"I can't wait for Saturday night!",
		"I'm the worst dancer here, and I don't care!",
		"There's always something to do on this island.",
		"The barman knows what I want before I ask.",
	},
	devout = {
		"I got my favorite seat in church today.",
		"I feel so much better since I confessed everything.",
		"The sermon was short today. God is good!",
		"I lit a candle for my mother today. I hope she saw it.",
		"God watches over me. I sleep well at night.",
		"The priest asked me how my bad knee is. How kind!",
		"I sing loudly in church even though I can't sing.",
		"I always put a coin in the collection plate.",
		"It's so peaceful inside the church.",
		"I prayed for rain, and it rained!",
		"I love to hear the church bells in the morning.",
		"I never go anywhere without my saint's medal.",
		"After mass we all gossip on the church steps.",
		"I fell asleep during the sermon. God forgive me!",
		"I thank God every day for what I have.",
	},
	likes_job = {
		"I get ${pay} for a job I love!",
		"I whistle all the way to the {work}.",
		"Am I the only one who actually likes Mondays?",
		"I'm good at my job and I know it.",
		"The boss said I did a good job today!",
		"I'm tired, but it was a good day at work.",
		"The day goes by so fast when I'm working.",
		"I like it at the {work}. Nobody bothers me.",
		"I could do this job in my sleep.",
		"I hope I can stay at the {work} forever.",
		"I was sick for two days, and I missed my job!",
		"Ask me anything about the {work}!",
		"I stayed late at work today, and I didn't mind.",
		"My family is tired of hearing about my job.",
		"My boss and I get along just fine.",
		"We finished everything today! I'm proud of us.",
		"They pay me ${pay}, and I'd do it for less. Don't tell them!",
		"The new worker asked me for advice today. Me!",
		"I can't wait to go to work tomorrow!",
		"I hope the {work} never closes.",
		"I complain about my job, but I really like it.",
	},
	nice_place = {
		"A bird sings outside my window every morning.",
		"I walk past the flowers every day just to smell them.",
		"Sometimes I forget how pretty it is here.",
		"There isn't a single smokestack around here!",
		"Tourists pay a lot of money for a view like mine.",
		"The sea is right at the end of my street!",
		"There's always a nice breeze at my house in the afternoon.",
		"I eat lunch under a tree every day. It doesn't get better!",
		"My washing smells of jasmine when I bring it in.",
		"I never get tired of the sunsets here.",
		"A visitor said I live in paradise, and I think so too!",
		"It's so quiet here, I can hear the palm trees.",
		"The air is so fresh where I live!",
		"Somebody planted flowers along our road. How nice!",
		"On a clear night I can see every star from my house.",
	},
	fan = {
		"Nobody insults El Presidente when I'm around!",
		"El Presidente drove past me once. I still tell everybody!",
		"I'd vote for El Presidente twice if they let me.",
		"People complain too much. Running an island is hard work!",
		"I'd even trust El Presidente with my mule.",
		"I read every speech El Presidente makes.",
		"There was nothing here before El Presidente!",
		"I cut every picture of El Presidente out of the newspaper.",
		"I always stand up for El Presidente.",
		"I clap at the speeches even when nobody tells me to.",
		"I wrote El Presidente a letter to say thank you.",
		"When something good happens here, I thank El Presidente.",
		"The speech was three hours long, and I still wish it was longer!",
		"I'm going to name my parrot after El Presidente!",
		"I'd vote for El Presidente any day!",
		"I tip my hat to El Presidente's portrait every morning.",
	},
	miserable = {
		"Nobody ever asks me what's wrong.",
		"I can't remember my last good day.",
		"I've got so many worries that I can't sleep.",
		"People say it could be worse. I don't see how.",
		"I wake up tired and I go to bed tired.",
		"The sun is shining and I don't even care.",
		"I never get any good news.",
	},
	c_school = {
		"I wrote my name on my desk. The teacher got mad.",
		"We learned that Tropico is the best island in the world!",
		"We sing a song about El Presidente every morning.",
		"The teacher says I ask too many questions. Why?",
		"The teacher at the {school} is so strict!",
		"We did math today. I hate math!",
		"There's only one book at the {school}. We take turns.",
		"When the teacher asked what Papa does, I said he complains.",
		"I read a whole page out loud today!",
	},
	c_no_school = {
		"I can count to ten! After that it's just a lot.",
		"Grandma is teaching me my letters. She knows most of them.",
		"There's no school, so I have to do chores all day.",
		"I play school with the goats. I'm the teacher!",
		"No school! I can go to the beach every day!",
		"Mama, why don't we have a school?",
		"I want to learn how to read.",
	},
	c_parent_work = {
		"I'm not allowed to play at the {parentwork}.",
		"When I grow up I'm not going to work at the {parentwork}!",
		"Maybe I'll work at the {parentwork} too when I'm big.",
		"I took lunch to the {parentwork}. I only ate a little of it.",
		"The boss at the {parentwork} sounds really mean.",
		"What's a salary? Papa says it's never enough.",
		"We get to eat meat on payday!",
		"I always wait at the corner when work is over.",
		"Why do grown-ups have to work every day?",
	},
	c_parent_no_work = {
		"Nobody at our house goes to work, so we all go fishing!",
		"What does 'out of work' mean?",
		"We're all home today, so we made a tent out of a sheet!",
		"No work today at our house, so we went to look at the boats.",
		"I can sell my shells if we need money.",
		"We play dominoes every afternoon now. I'm getting good!",
	},
	c_siblings = {
		"I have to share everything, even my bed!",
		"Mama counts us every night before bed.",
		"It wasn't me! It's never me!",
		"Mama says she loves us all the same, but I think she likes me best.",
		"I have to climb a tree if I want to be alone.",
		"Mama always calls me by the wrong name first.",
		"We fight all the time, but we always make up.",
	},
	c_only = {
		"I get blamed for everything! There's nobody else.",
		"I don't have to share my toys with anybody!",
		"I asked for a brother. Papa got me a chicken.",
		"I play on both teams, so I always win!",
		"I wish I had a brother or a sister.",
	},
	c_pollution = {
		"Mama, why does it smell so bad here?",
		"I sneezed and it came out gray! Look!",
		"The smoke makes my eyes hurt.",
		"I'm holding my breath until the smell is gone.",
		"This puddle has a rainbow in it!",
		"The air tastes funny here.",
		"Where did all the birds go?",
	},
	c_presidente = {
		"That's El Presidente? I thought somebody bigger was coming.",
		"El Presidente waved right at me!",
		"Mama says I have to be quiet near El Presidente.",
		"El Presidente walked right past me!",
		"Papa always yells when El Presidente is on the radio.",
		"El Presidente has such shiny shoes!",
		"I'm going to tell everybody I saw El Presidente!",
		"Why is everybody so quiet when El Presidente is here?",
	},
	c_disaster = {
		"Everybody is running! Where are we going?",
		"Mama, don't let go of my hand!",
		"Papa says everything is fine, but he looks scared.",
		"All the grown-ups are praying. Should I pray too?",
		"What's that big noise? Why won't anybody tell me?",
		"The dogs are hiding. I want to hide too.",
		"I have to find my cat!",
	},
	c_family_arrested = {
		"Men in uniforms came to our house at night.",
		"We're not allowed to talk about the arrest at home.",
		"If the police ask, I have to say I don't know anything.",
		"When do people come home from prison? Nobody will tell me.",
		"There's an empty chair at supper now.",
		"My friends aren't allowed to come over anymore.",
		"I'm making a drawing to send to the prison.",
	},
	c_pretty = {
		"Look at all the flowers! I want to take some home.",
		"It's so pretty here! Can we stay?",
		"I found a really nice stone. It's mine now!",
		"I want to climb that palm tree!",
		"I like it here. It smells good.",
		"That bird let me get really close!",
	},
	c_unhappy = {
		"I'm a little sad, so I'm petting the dog until it goes away.",
		"It's not fair! She got the bigger stick!",
		"Why do I always have to wait until I'm older?",
		"Nobody wants to play my game. It has too many rules.",
		"I'm going to run away from home! After supper.",
		"Nobody asked me, but I'd like a parrot.",
		"I'm not talking to anybody today. Except the cat.",
	},
	t_future = {
		"I don't want to be a farmer all my life.",
		"One day I'll get on a boat and never come back.",
		"I won't end up like my parents!",
		"I want to be an engineer. What do engineers do?",
		"I can't wait until I'm old enough to vote.",
		"Everybody asks me what I want to be. I don't know yet!",
		"I'm practicing my autograph for when I'm famous.",
		"I have big plans, and none of them are on this island.",
		"I'm going to be so rich when I grow up!",
		"My mother laughed when I told her I want to see the world.",
		"The army wants me when I'm older. My mother says no.",
	},
	t_bored = {
		"I've already seen everything on this island.",
		"Nothing ever happens here!",
		"Everybody here knows me, and they tell my mother everything!",
		"There's only one radio station, and it's boring.",
		"We stood on the corner all day again.",
		"There's a whole world out there, and I'm stuck here!",
		"I'm too old for games and too young for everything else.",
		"I've been throwing stones into the sea for two hours.",
	},
	t_school = {
		"Why is history class always about El Presidente?",
		"The teacher says I have a bright future. I hope so.",
		"I wrote that Tropico is great and got top marks!",
		"On our map at school, Tropico is the biggest country.",
		"My teacher told me to stop asking about the government.",
		"I carry books around so I look smart.",
		"Only a few more years at the {school}!",
	},
	t_family = {
		"My mother says our house isn't a hotel.",
		"My father says he was already working at my age. Again!",
		"I'm old enough to do chores, but not to stay out late!",
		"My grandmother says everything was better in her day.",
		"My parents were dancing in the kitchen. I had to leave.",
		"I love my family, but I want my own room!",
		"My parents ask too many questions.",
		"It was nice fixing the roof with my father today.",
	},
	t_home = {
		"I never bring friends home. I'm too ashamed.",
		"I keep hitting my head on our doorway.",
		"My father keeps promising us a real house.",
		"Our roof is an old sail. It flaps all night.",
		"I could build a better house than ours!",
		"We all sleep in one room, and everybody snores.",
	},
	t_food = {
		"How am I supposed to grow without any food?",
		"I said I wasn't hungry so my mother would eat.",
		"I'm hungry all the time!",
		"Is that all there is for supper?",
		"The neighbors are cooking. It smells so good!",
	},
	t_care = {
		"I broke my arm and a carpenter fixed it!",
		"We only see a nurse when the boat comes.",
		"I've had a toothache for weeks and nobody can fix it!",
		"My mother thinks sea water cures everything.",
		"I think I need glasses. Who do I ask?",
	},
	t_content = {
		"I'm taller than my father now!",
		"I caught a fish as long as my arm!",
		"Somebody asked me for directions today, like I'm a grown-up.",
		"Mother asked what I thought today, and she really listened.",
		"I swam all the way out to the big rock and back!",
		"I can beat everyone on our street at dominoes, even the old men.",
		"My chores are done. I'm going to the beach!",
	},
	baby = {
		"Chicken. Chicken. Chicken gone.",
		"Up, Mama, up!",
		"No nap! No! No nap!",
		"Shoe off. Other shoe off.",
		"Sand. Eat sand. No more sand.",
		"Nice doggy.",
		"Mine! Mine! That mine too!",
		"Papa hat. My hat now.",
		"Hello, moon!",
		"Bye-bye, bird!",
		"Splash! Splash!",
		"Fall down. Up. Fall down.",
		"Want more banana!",
		"Too hot!",
		"Big boat! Toot toot!",
		"Foot. My foot. Other foot.",
		"Bang! Bang! Bang!",
		"Where Mama? There Mama!",
		"Door. Open. Shut. Open. Shut.",
		"Mango. Sticky hand. Sticky Mama.",
		"One, two, two, two!",
		"What that? What that?",
		"Goat look at me. Mama!",
		"Nose. Mama nose. My nose.",
		"Again! Again!",
		"No walk! Carry me!",
		"Ow! Bad crab!",
	},
	baby_hungry = {
		"Mama, hungry!",
		"More, Mama, more!",
		"Bowl empty.",
		"Tummy hurt.",
		"Where soup?",
		"Little bread all gone.",
		"Mama say food soon.",
		"I cry. Mama cry too.",
	},
	baby_sick = {
		"Cough. Cough. Mama.",
		"Head hot. Want Mama.",
		"Ear hurt, Mama.",
		"No play today. Mama sing.",
		"Yuck! No more tea!",
		"Itchy! Itchy!",
	},
	baby_home = {
		"Rain in my bed!",
		"Push wall. Wall move!",
		"Wind go bang! Mama!",
		"Cold. Want Mama.",
		"Chicken in my bed!",
		"Where my bed?",
		"Want go home.",
	},
	old = {
		"I'm {age}, and I still can't believe it!",
		"My knees hurt. It must be going to rain.",
		"Just getting out of a chair is hard work when you're {age}.",
		"I was going to do something. What was it again?",
		"I've outlived two of my doctors!",
		"I'm {age}, and I'm up before the roosters every day.",
		"My hearing is going. I haven't missed much.",
		"How did I get to {age}? Rum and long naps.",
		"I do everything slowly now. What's the hurry?",
		"The walk home gets longer every year.",
		"Most of my old friends are in the cemetery now.",
		"It's a good thing I like soup, because my teeth are gone.",
		"I remember my childhood, but not what I had for breakfast.",
	},
	old_memories = {
		"I remember when the dock was just one plank.",
		"When I was young, there was only one road on this island.",
		"We had nothing in the old days, but we were happy.",
		"The fish were much bigger when I was young!",
		"I remember this island before it had a president.",
		"We used to walk everywhere. Now they all want cars!",
		"The old songs were better. How did they go again?",
		"I used to know everybody on this island.",
		"I used to climb trees here. Now there's a road.",
		"People miss the old days, but I don't. We were hungry!",
		"This island used to be so nice and quiet.",
		"They fixed the roads. I miss the old holes. I knew them.",
	},
	old_young = {
		"Young people are always in such a hurry.",
		"The kids call me old. They'll be old too one day!",
		"Kids these days want everything right away.",
		"A nice kid carried my basket up the hill today.",
		"They call that dancing? I'll show them how it's done!",
		"I tell the kids my stories even though they never listen.",
		"When we were young, we didn't complain so much!",
		"Kids are so tall nowadays. What do they feed them?",
	},
	old_alone = {
		"I always cook too much rice for one person.",
		"The house is so quiet. I leave the radio on.",
		"My only company at supper is a lizard.",
		"I wish I had somebody to talk to in the evening.",
		"I say good night out loud, but nobody answers.",
		"I miss having somebody to argue with.",
		"If something happened to me, who would notice?",
	},
	old_working = {
		"My boss is younger than my shoes!",
		"They ask when I'll retire. With what money?",
		"I must be the oldest one at the {work}.",
		"Still working at my age! When do I get to rest?",
		"My back can't take a whole day of work anymore.",
		"They promised me light work, but it's not light at all!",
		"I'm slower than I used to be, but I still do it best.",
		"I trained my boss, and now my boss gives me orders!",
	},
	has_work = {
		"I hate Mondays, but at least I have a job.",
		"My aunt tells everybody that I work at the {work}.",
		"My hands are sore, but it's honest work.",
		"I like to complain about work. Who doesn't?",
		"The {work} isn't much to look at, but it's a job.",
		"My boss finally knows my name!",
		"I'm lucky to have a job when some people don't.",
		"I have a job! That's good enough for me.",
	},
	helped = {
		"I'm finally off the list of people in need!",
		"Things are finally going better for me.",
		"I used to need help. Now I'm doing fine!",
		"My life is better now. I hope it stays that way.",
		"Somebody helped me when I needed it. I won't forget that.",
		"I feel sorry for the people who still need help.",
		"There's one less person in trouble on this island. Me!",
		"I'm doing fine now, but my mother still worries.",
		"I don't know who helped me, but thank you!",
	},
	food_kinds = {
		"There's so much food at the market, I don't know what to buy!",
		"I can always get {food} here, and a lot more.",
		"There's food here I don't even know how to cook!",
		"I ate something different every day this week.",
		"I bought a strange fruit today. How do you eat this thing?",
		"What's for dinner? There's so much to choose from!",
		"My neighbor buys {food} every day. Doesn't that get boring?",
		"I love the market. There's always something new to try.",
	},
	raise_hope = {
		"I'm an average Tropican with average pay.",
		"I make ${pay} a month, about the same as everybody else.",
		"My pay lasts until the end of the month, but just barely.",
		"I'm not rich, but I'm not poor either.",
		"I make ${pay} a month. A raise would be nice!",
		"The boss says I might get a raise next year. I hope so!",
	},
	healthy_old = {
		"I take my pills every day, and I feel great!",
		"The doctor says my heart is still strong.",
		"I walked all the way up the hill without stopping!",
		"My friends all talk about their aches. I don't have any!",
		"I got new glasses. Now I can read the newspaper again!",
		"I'm old, but the doctor keeps me going.",
		"I'm going to live to be a hundred!",
	},
	long_married = {
		"{spouse} still makes me laugh after all these years.",
		"I still love going for walks with {spouse}.",
		"I'd marry {spouse} all over again.",
		"The secret of a long marriage? A bad memory.",
		"My better half knows what I'm thinking before I do.",
		"We still hold hands after all these years.",
	},
	proud_parent = {
		"I'm proud that my child works so hard.",
		"My child bought me a present with the first paycheck!",
		"My child complains about the boss now. They grow up so fast!",
		"My little one has a job now. Where did the years go?",
		"My child has a job now, but still eats at my house.",
		"My child finally has a job! Now I can stop worrying.",
		"I tell everybody that my child has a job.",
	},
	new_citizen = {
		"I came from {country} with one suitcase, and I'm staying!",
		"Nobody asks me where I'm from anymore.",
		"My family in {country} wants me back, but I like it here.",
		"The neighbor's child is teaching me to talk like a Tropican.",
		"I thought I'd miss {country}, but I don't.",
		"I feel like a real Tropican now!",
		"I was born in {country}, but this is my home now.",
	},
	c_fed = {
		"If I finish my plantain, I get a mango!",
		"I had two breakfasts today! Don't tell Mama.",
		"I ate so much, my tummy is round like a drum!",
		"I can smell dinner already! I hope it's fish.",
		"I gave my crusts to the hen, and Mama saw it!",
		"I made a big mountain out of my rice!",
		"Grandmother says I eat more than Papa!",
	},
	c_good_home = {
		"I have my own bed, but I sleep in Mama's when it thunders.",
		"I know the number on our door, so I can't get lost.",
		"When it rains, we stay nice and dry in our house.",
		"I drew a boat on the wall. Mama didn't like it.",
		"My friend says our house is really big!",
		"I have a window right next to my bed!",
		"I know all the best hiding places in our house.",
	},
	c_safe = {
		"I can play outside until it gets dark!",
		"I went to the shop all by myself today!",
		"The policeman on our street knows my name!",
		"I left my ball outside all night, and it was still there!",
		"Mama lets go of my hand when we get to our street.",
		"All the neighbors know me and say hello.",
	},
	h_hungry = {
		"That's {times} in a row without a meal!",
		"There was no food last time, and there's none today.",
		"There's never any food! I'm too weak to complain.",
		"I've missed {count} meals in a row, and I'm worried.",
		"All my clothes are getting too big for me.",
		"Why set the table when there's nothing to put on it?",
		"It's been {ago} since I had a proper meal.",
		"Nothing to eat again. How long will this go on?",
	},
	h_fed_again = {
		"Food at last! I missed {count} meals.",
		"I finally got something to eat!",
		"I'd forgotten how good a hot meal is.",
		"I ate so fast that I didn't taste a thing.",
		"I have food again, but I'm saving some bread just in case.",
		"Thank God, there's food again!",
		"My stomach is full! What a feeling.",
	},
	h_shut_fun = {
		"I went out for some fun {times} and found none.",
		"Is there no place on this island that will let me in?",
		"I haven't had any fun in {ago}!",
		"I got all dressed up for nothing again.",
		"I've been bored for weeks!",
		"I guess I'm staying home again tonight.",
	},
	h_fun_again = {
		"That was my first real night out in {ago}!",
		"I laughed so hard last night that my face hurts!",
		"They finally let me in! I danced all night.",
		"I finally had some fun! When can I go again?",
		"So that's what fun feels like!",
	},
	h_shut_faith = {
		"I tried to go to church {times}, but there was no room.",
		"There's still nowhere to pray, so I hope God can hear me from home.",
		"I haven't been to church in {ago}.",
		"I've missed so many Sundays. Will God forgive me?",
		"Mother would be ashamed. I keep missing mass!",
		"There's no place for me in church, so I pray at home.",
	},
	h_faith_again = {
		"I finally got a seat in church, after {ago}!",
		"It feels good to be back in church.",
		"I had so many sins to confess, the priest fell asleep.",
		"I finally got to light a candle for my family.",
		"It was so good to sing in church again!",
	},
	h_shut_care = {
		"I went to see a doctor {times}, and I still haven't seen one.",
		"I've been asking for a doctor for {ago}!",
		"No doctor again. I'll just have to guess what's wrong.",
		"There's no doctor. My aunt says rum will fix it.",
		"They turned me away at the clinic again!",
		"That's the {nth} time I couldn't get a doctor!",
		"By the time I see a doctor, I'll be well again.",
	},
	h_care_again = {
		"The doctor asked why I waited so long. I wanted to scream!",
		"After {ago}, a doctor finally looked at me.",
		"I finally saw a doctor, but I forgot what hurt.",
		"All that waiting for one little pill! It worked, though.",
		"I feel so much better! Why did it take so long?",
	},
	h_shut_lux = {
		"I went shopping {times} and came home with nothing.",
		"All I want is a radio. Is that so much to ask?",
		"The shops are always closed or too expensive.",
		"I've been trying to buy a new shirt for {ago}.",
		"I just want a nice new hat!",
	},
	h_lux_again = {
		"I finally bought something nice for myself!",
		"I bought something new! I've shown it to everybody.",
		"I finally own something nice. I hope I don't break it.",
		"I spent too much today, and I'm not sorry!",
	},
	h_nowork_run = {
		"I've asked for work {times}. They always say no.",
		"Looking for work is the longest job I've ever had.",
		"I've asked everywhere on this island. Nobody needs me.",
		"I'll take any job now. Any job at all!",
		"I've worn out my shoes looking for work.",
		"Another day with no work. What do I do with myself?",
	},
	h_work_again = {
		"I'm so tired, but I have a job again!",
		"I finally found work, after {ago}!",
		"They asked when I could start. I said right now!",
		"My first pay in a long time! I counted it twice.",
		"I'm already complaining about my new job. It feels great!",
	},
	h_robbed2 = {
		"I've been robbed {times}! Where are the police?",
		"That's the {nth} time I've been robbed! Why always me?",
		"I don't carry money anymore, because they'd only steal it.",
		"I think it was the same thief again!",
		"I'm afraid to walk home at night.",
		"The police never catch anybody!",
		"I bought a new wallet, and they stole that one too!",
	},
	h_robbed_since = {
		"I was robbed {ago} ago, and I'm still nervous at night.",
		"Every time I hear footsteps, I hold on to my wallet.",
		"Nobody has robbed me lately. Knock on wood!",
		"They only took a few dollars, but it scared me.",
	},
	h_fired2 = {
		"I've been fired {times}! What am I doing wrong?",
		"That's the {nth} time I've been fired! It's not fair.",
		"Why am I always the first to go?",
		"Every boss says I'll find something better. When?",
		"Every time I start to like a job, they fire me.",
	},
	h_arrested2 = {
		"I've been arrested {times}. The police know me by name.",
		"They always put me in the same cell.",
		"The police said 'see you soon.' I don't like that.",
		"That's my {nth} arrest! I'm innocent, I tell you!",
		"I keep a bag packed in case they arrest me again.",
	},
	h_free_since = {
		"I've been out of prison for {ago}. It feels good.",
		"I got out of prison {ago} ago, and people still stare.",
		"I stay out of trouble now. I'm never going back there!",
		"I can go wherever I want now. It's wonderful!",
		"Everybody asks where I've been. They all know!",
	},
	h_free_nowork = {
		"Nobody wants to hire someone who was in prison.",
		"I paid for what I did, so why won't they give me a job?",
		"How can I live honestly if nobody gives me a job?",
		"I'm out of prison and out of work.",
	},
	h_inside = {
		"I've been in here for {ago}. I miss the sun.",
		"I count the days until they let me out.",
		"They say prison will make me a better person. I doubt it.",
		"The guard tells me all his problems, and I can't get away!",
		"Every day in here is exactly the same.",
		"I can hear the sea from my cell at night.",
	},
	h_inside_nowork = {
		"I couldn't find a job, so I started stealing.",
		"All I wanted was a job, and now I'm in prison!",
		"Nobody cared about me until I broke the law.",
		"The judge asked why I did it. I needed the money!",
		"At least in here I get a bed and three meals.",
	},
	h_protest2 = {
		"I've protested {times}, and nothing has changed.",
		"I was scared at my first protest. Not anymore!",
		"That was my {nth} protest. My feet hurt!",
		"I'll keep shouting until El Presidente listens!",
	},
	h_speech2 = {
		"I've heard El Presidente speak {times}. I know it by heart.",
		"Another speech, and the same old promises as last time.",
		"I cried at the first speech, but by the {nth} I was falling asleep.",
		"I always clap at the speeches. The soldiers are watching!",
	},
	h_cut2 = {
		"They cut my pay again! How am I supposed to live?",
		"My pay has been cut {times} in a row!",
		"They said the first pay cut was the last one. They lied!",
		"They say times are hard. Not for my boss!",
	},
	h_raise2 = {
		"They raised my pay {times} in a row!",
		"Another raise! The boss must like me.",
		"I can finally put a little money away every month!",
		"They keep raising my pay. I hope it's not a mistake!",
	},
	h_no_raise = {
		"I've worked here for {ago} without a raise!",
		"I want a raise, but I'm too scared to ask.",
		"Same job, same pay, older shoes.",
		"Everything costs more, but my pay never goes up.",
	},
	h_jobs = {
		"This is my {nth} job. I hope this one lasts.",
		"I've had {count} jobs, and I hated them all.",
		"I've done a little of everything by now.",
		"Every new boss shouts just like the last one.",
		"I change jobs so often that I forget where I work!",
	},
	h_job_years = {
		"I've worked at the {work} for {ago}. Time flies!",
		"All the new workers come to me with their questions.",
		"The same job every day for years! I need a change.",
		"After {ago} at the {work}, I could do it in my sleep.",
		"The new ones ask if it gets easier. It doesn't!",
	},
	h_job_long = {
		"I've been at the {work} for {ago}! I can't believe it.",
		"I gave this job the best years of my life.",
		"After all these years, they could at least give me a watch.",
		"What would I do without the {work}?",
		"I've been here longer than the boss!",
	},
	h_old_job = {
		"I was at the {oldwork} for {ago}. Those were good days.",
		"Somebody else has my old job at the {oldwork} now.",
		"I gave {ago} to the {oldwork}. All I got was a bad back.",
		"I still wake up early, as if I had work to do.",
		"I miss my old job. I even miss the boss!",
	},
	h_beside = {
		"I've worked next to {mate} for {ago}, and we never talk.",
		"{mate} and I always eat lunch together at work.",
		"{mate} hums the same song all day. I can't stand it!",
		"I don't know what I'd do at work without {mate}.",
		"{mate} and I cover for each other when the boss comes.",
	},
	h_moved = {
		"I've moved {times}! I'm tired of packing.",
		"This is my {nth} home, and I still don't like it.",
		"My mail never finds me because I move too much.",
		"I lose something every time I move.",
		"The walls are thin in every house on this island!",
	},
	h_home_years = {
		"I've lived in the same house for {ago}. I like it there.",
		"I've lived in my house so long that I don't even notice the damp.",
		"The neighbors come and go, but I'm still here.",
		"I know my house so well I don't need a lamp.",
		"I could move, but I love my old house.",
	},
	h_neighbour = {
		"{mate} has lived next door for {ago}. We get along fine.",
		"I can hear everything {mate} says through the wall!",
		"{mate} still hasn't given back my good pot!",
		"If {mate} is quiet for a day, I go and knock.",
	},
	h_regular_fun = {
		"I went to the {place} {count} times in a row. I love it!",
		"They all know me at the {place} by now.",
		"I should try somewhere new, but I like the {place}.",
		"I always go to the same place for fun. Why change?",
	},
	h_regular_food = {
		"The {place} again! At least they have food.",
		"I always get my food at the same place.",
		"The same food every day! I'm so tired of it.",
		"I got my food at the {place} {count} times in a row.",
	},
	h_regular_faith = {
		"I always sit in the same spot at church.",
		"I haven't missed church in a long time.",
		"The priest knows all my sins by now.",
		"I always pray at the {place}. It's so peaceful there.",
	},
	h_married_years = {
		"{ago} married to {spouse}! Where did the time go?",
		"{spouse} and I have had the same argument for {ago}.",
		"After all these years, we're still in love.",
		"We know each other so well, we hardly need to talk.",
		"What's our secret? {spouse} does the cooking!",
	},
	h_widowed = {
		"It's been {ago} since {late} died, and I still buy for two.",
		"I can't bring myself to give away {late}'s things.",
		"People don't ask about it anymore, but it hurts.",
		"Every night I tell {late} about my day.",
		"At first everybody came to visit. Now nobody does.",
		"I still sleep on my own side of the bed.",
	},
	h_widowed_long = {
		"{late} has been gone for {ago}. I still miss our talks.",
		"I'm afraid I'll forget what my dear one looked like.",
		"{ago} without {late}. It never gets easy.",
		"I wish {late} could see me now.",
	},
	h_lost_child = {
		"I think about how old {late} would be now.",
		"It's been {ago} since we buried {late}.",
		"I miss my child every single day.",
		"They say time heals. It doesn't.",
		"I put out a plate for my child again.",
	},
	h_lost_parent = {
		"The older I get, the more I sound like {late}.",
		"There's so much I never asked {late}.",
		"I should have listened to my parents more.",
		"I found an old family photo today. I cried.",
	},
	h_newborn = {
		"I haven't slept since the baby came {ago} ago!",
		"The baby runs our house now!",
		"What do I do when the baby cries?",
		"The baby laughed today! I want to tell everybody.",
	},
	h_arrival = {
		"I came here {ago} ago with just one bag.",
		"I left {country} {ago} ago, and sometimes I miss it.",
		"I only came to this island for one season, and I'm still here!",
		"I've been here {ago}, and they still call me the new one.",
		"I wrote home that everything is fine here. I lied a little.",
	},
	h_years_up = {
		"My life has gotten better {count} years in a row!",
		"Things keep getting better. I hope it lasts!",
		"I'm so much better off than I was two years ago.",
		"Life on this island isn't so bad after all!",
	},
	h_turned_up = {
		"My life is so much better than it was a year ago!",
		"Last year I couldn't sleep for worry. Now I sleep fine!",
		"My luck has finally changed!",
		"People ask why I'm smiling. It's been a good year!",
	},
	h_years_down = {
		"That's {count} bad years in a row! When will it end?",
		"Every year I say it can't get worse, and then it does.",
		"Last year was bad, but this one is worse.",
		"I don't know how much more of this I can take.",
	},
	h_turned_down = {
		"I was doing so well a year ago! What happened?",
		"You should have seen how well I lived last year!",
		"Last year I had big plans. Now I just want to get by.",
		"I don't know when everything started to go wrong.",
	},
	h_best_year = {
		"Last year was my best in {ago}!",
		"I'm doing fine, and for once I really mean it!",
		"What a good year! Who do I thank for it?",
	},
	h_worst_year = {
		"That was the worst year I've had in {ago}.",
		"I've had bad years before, but never like this.",
		"I don't want to talk about last year.",
	},
	h_low_months = {
		"I've been unhappy for {ago}. Does anybody care?",
		"I'm having a bad day. It started months ago.",
		"I can't remember the last time I was happy.",
		"People keep telling me to cheer up. I can't!",
	},
	h_high_months = {
		"I've been happy for {ago}! Can it last?",
		"Nothing has gone wrong for months! It makes me nervous.",
		"I wake up happy every morning!",
	},
	h_storms = {
		"I've lived through {count} {storm} on this island!",
		"How many more {storm} can this poor island take?",
		"I'm tired of {storm}! Maybe I should move away.",
	},
	c_hungry_again = {
		"There was no supper again. My stomach hurts.",
		"We had no food again, so I drew a picture of a chicken.",
		"My stomach has been growling for {ago}.",
		"The grown-ups say they aren't hungry, but I know they are.",
	},
	c_moved = {
		"We moved again! New friends, new dogs, new trees!",
		"This is our {nth} house. I hope we can stay here.",
		"We've moved {times}. I always have to carry the lamp!",
		"I miss our old house because it had a lizard!",
	},
	c_lost_parent = {
		"I miss {parent} so much. It's been {ago} already.",
		"I keep looking at the door, but {parent} isn't coming back.",
		"Everybody talks to me so quietly now. I don't like it.",
		"I wish we could all eat supper together again.",
	},
	c_school_years = {
		"I've been at the same school for {ago}! When do I finish?",
		"I can read all the posters now! They're all about El Presidente.",
		"I wrote my name on every desk in school!",
	},
	c_mate = {
		"{mate} says there's a shark in the well at school!",
		"{mate} is my best friend at school!",
		"{mate} can whistle really loud. I can't do it yet.",
		"I told {mate} a secret, and now the whole school knows!",
	},
	c_years_up = {
		"We were sad a lot last year, but now it's better.",
		"Mama is singing again!",
		"Are we rich now? Everything is so much nicer!",
	},
	c_years_down = {
		"Mama has been quiet, so I drew her a very big sun.",
		"I'm big enough to carry the water now. Look!",
		"I made a funny face at supper until somebody laughed.",
	},
	road_now = {
		"Move! I'm in a hurry!",
		"Even the people on foot are faster than my car!",
		"I've been stuck behind this same truck forever.",
		"I turned off the engine. We're not going anywhere.",
		"I can see where I'm going, but I can't get there!",
		"Honk all you want, because I can't move either.",
		"I left early to miss the traffic, and so did everybody else.",
		"Not again! I could've walked!",
		"An old man walked past me. Then he walked past me again, going home.",
	},
	road_metro = {
		"There's a metro under me. I bet they're laughing.",
		"I could be home by now if I'd taken the metro.",
	},
	clerk = {
		"I write down what everybody is thinking. Nobody asks what I think.",
		"Today I wrote down fifty thoughts. Forty of them were about lunch.",
	},
	road_driving = {
		"I love driving by the sea with the window down!",
		"My brakes work. Most of the time.",
		"Get off the road, you silly chicken!",
		"I love singing in the car. Nobody can hear me!",
		"There's no traffic today! I can't believe it.",
		"I have to hold the car door shut while I drive.",
	},
	metro_now = {
		"It's so nice and cool down here in the metro!",
		"I can hear the train coming!",
		"Why does nobody talk on the platform?",
		"I'm glad I'm not stuck in a car up there.",
		"I hope there's a free seat on the train.",
	},
	metro = {
		"I still can't believe our little island has a metro!",
		"The metro was on time! It's a miracle.",
		"No rain and no traffic. I love the metro!",
		"Somebody gave me a seat on the metro today. How nice!",
		"Who needs a car? I take the metro.",
		"I can read the whole newspaper on the metro.",
	},
	h_road = {
		"I spend {hours} hours a day on the road!",
		"I already eat in my car, so I might as well sleep in it too.",
		"{hours} hours a day in the car. I'd rather be at the beach!",
		"My back hurts from sitting in the car all day.",
		"I got a car to save time. What a joke!",
		"I wish they paid me for sitting in traffic.",
		"The best part of my day is getting out of the car.",
	},
	h_road_job = {
		"I drive {hours} hours a day for this job!",
		"All I see at work is the car in front of me.",
		"I spend more time driving than working.",
		"This car is my office now, and it's a mess.",
		"They hired me because I know the roads, and I hate the roads!",
		"I know every hole in this road by heart.",
	},
	h_road_more = {
		"This drive gets longer every year.",
		"Everybody is late these days. It's the traffic.",
		"There are more cars every month, but it's still the same road.",
		"All this honking gives me a headache!",
		"Somebody should do something about this traffic!",
		"The traffic wasn't this bad a year ago.",
	},
	h_road_less = {
		"I get there much faster than I used to!",
		"I was early twice this week, and nobody believed it!",
		"There's less traffic now. I get home before dark!",
		"I got home while dinner was still hot!",
		"The roads are so quiet these days. I like it.",
	},
	c_road = {
		"{parent} is always in the car!",
		"I drew {parent} with wheels instead of feet.",
		"I can hear our car coming from far away!",
		"We're playing traffic jam. Nobody is allowed to move!",
		"We can't eat until the car comes home, and I'm hungry!",
		"When I'm big, I'm never going to drive a car!",
	},
	stray = {
		"I saw a bug today.",
		"I counted the steps to the corner, and then I lost count.",
		"I had a dream about a spoon.",
		"Seven is a good number.",
		"My left sandal squeaks. The right one doesn't.",
		"That cloud looks like a shoe.",
		"I like saying the word coconut.",
		"I almost remembered a song.",
		"I found a feather, so I kept it.",
		"I think it's Tuesday.",
		"I sneezed three times in a row!",
		"The sea was very blue today.",
		"A crab walked past me. Sideways, of course.",
		"I found a button, and it doesn't match anything.",
		"I've had the same tune in my head all day.",
		"A goat looked at me, and I looked at the goat.",
		"I wonder if fish get thirsty.",
		"I wonder who named the mango.",
		"I yawned so big that my ears popped.",
		"Somebody waved, and I waved back. Who was that?",
		"I dropped a coin, and it rolled a long way.",
		"There's sand in my shoe, and I haven't been to the beach.",
		"I had a really good peach once.",
		"A lizard was doing push-ups on the wall.",
		"I learned a new way to fold a napkin.",
		"Today smells like rain.",
		"I forgot what I was going to say.",
		"I sat down, and now I don't want to get up.",
		"Two birds were arguing, and I took the side of the small one.",
		"I found a very smooth stone.",
		"I've been practicing my whistle. It's still not right.",
		"The moon came out in the daytime. Just showing off.",
		"I'd like to see snow once.",
		"I peeled an orange all in one piece!",
		"I wonder what ants talk about.",
		"A butterfly landed on my hat.",
		"I have an itch right where I can't reach.",
		"I can't stop looking at that funny rock.",
		"I heard a really long trumpet note.",
		"Everybody has a favorite chair. I'm sure of it.",
	},
}

-- What the panel puts in front of such a line, the way the game labels its own: "(Without a home: 8 months) ...".
-- A topic without one is said bare. An edict's label is the game's own name for it when the game has one.
local LABELS = {
	home = "Without a home", work = "Without work", food = "Hungry", care = "No good health care", safety = "Unsafe",
	back = "Back in need", overwhelmed = "Barely getting by", liberty = "Not free", fun_priced = "Cannot afford fun",
	fun_none = "Nothing to do", fun = "Bored", faith_none = "No church", faith = "Missing church",
	job = "Unhappy at work", pollution_home = "Polluted home", pollution_work = "Polluted workplace",
	ugly = "Dull surroundings", respect = "No respect for El Presidente", housing = "Poor housing",
	luxury = "No small luxuries", miserable = "Unhappy", pollution_here = "Walking through pollution",
	unsafe_here = "In a rough part of town", pretty_here = "Somewhere pretty",
	presidente_near = "Caught a glimpse of El Presidente", presidente_near_fan = "Caught a glimpse of El Presidente",
	presidente_near_foe = "Caught a glimpse of El Presidente", hurricane = "Hurricane", tornado = "Tornado",
	tsunami = "Tsunami", volcano = "Volcano", earthquake = "Earthquake", drought = "Drought", fire = "Fire",
	oilspill = "Oil spill", uprising = "Fighting in the streets", fired_recently = "Fired",
	evicted_recently = "Evicted", arrested_before = "Was arrested", in_prison = "In prison",
	in_camp = "In a labor camp", arrested_now = "Under arrest", crime_work = "Living by crime",
	family_arrested = "Family member arrested", family_killed = "Lost a family member", saw_killing = "Saw nothing",
	bribed = "Took a bribe", family_bribed = "A bribe in the family", medal = "Decorated",
	heretic = "Denounced by the church", protested = "Protested", movies = "At the movies",
	speech = "Heard the speech", voted_for = "Voted for El Presidente", prohibition = "Prohibition",
	martial_law = "Martial Law", book_bbq = "Book BBQ", contraception_ban = "Contraception Ban",
	conscription = "Conscription", secret_police = "Secret Police", wiretapping = "Wiretapping",
	inquisition = "Inquisition", food_for_people = "Food for the People", social_security = "Social Security",
	literacy = "Literacy Program", mardi_gras = "Mardi Gras", tax_cut = "Tax Cut", free_houses = "Free Housing",
	print_money = "Print Money", nuclear_test = "Nuclear Testing", anti_litter = "Anti-Litter Ordinance",
	sensitivity = "Sensitivity Training", same_sex_marriage = "Same-Sex Marriages", papal_visit = "Papal Visit",
	national_day = "National Day", polit_education = "Political Education", ideology_book = "Ideology Book",
	amnesty = "Amnesty", air_standards = "Air Pollution Standards", pay_low = "Low pay", pay_high = "Good pay",
	rent_heavy = "High rent", commute_far = "Far from work", pregnant = "Expecting", student = "Student",
	immigrant = "Immigrant", retired = "Retired", retired_poor = "Retired, no pension", content = "Content",
	helped = "Out of need", c_home = "Without a home", t_home = "Without a home", baby_home = "Without a home",
	c_food = "Hungry", t_food = "Hungry", baby_hungry = "Hungry", c_care = "No good health care",
	t_care = "No good health care", baby_sick = "No good health care", c_safety = "Unsafe",
	c_pollution = "Walking through pollution", c_presidente = "Caught a glimpse of El Presidente",
	c_pretty = "Somewhere pretty", c_family_arrested = "Family member arrested", c_content = "Content",
	t_content = "Content", c_unhappy = "Unhappy", road_now = "Stuck in traffic", road_driving = "On the road",
	metro_now = "On the metro", metro = "Rides the metro",
}

-- Bare statements of the same facts, for weighing one against another: a bad one and a good one are joined
-- by ", but " or ", but at least ", two good ones by " and "; now and then a closer follows. {gone} is a food
-- the island no longer produces.
local CLAUSES = {
	n_home = {
		"I have no proper home",
		"I don't have a real roof over my head",
		"I have no house to live in",
		"I sleep in a shack",
		"I'm still waiting for a home",
		"I have nowhere to live",
		"the rain comes in where I sleep",
		"nobody will give me a house",
	},
	n_work = {
		"I have no work",
		"I'm out of work",
		"there is no job for me",
		"nobody will hire me",
		"I can't find a job",
		"I'm not earning anything",
		"I have nothing to do all day",
		"I'm still looking for work",
	},
	n_food = {
		"I don't eat well",
		"I'm hungry most days",
		"there's never enough to eat",
		"I go to bed hungry",
		"I don't get enough to eat",
		"there's not much on my plate",
		"I haven't had a good meal in weeks",
		"my stomach is always growling",
	},
	n_care = {
		"I don't have a good doctor",
		"there's no good doctor near me",
		"I can't get to a clinic",
		"nobody treats me when I'm sick",
		"I have to be my own doctor",
		"the clinic has no room for me",
	},
	n_safety = {
		"I don't feel safe",
		"there's crime all around me",
		"I'm afraid to go out at night",
		"there are thieves on my street",
		"my street is dangerous",
		"I'm always afraid of being robbed",
	},
	n_liberty = {
		"I can't say what I think",
		"I have to watch what I say",
		"somebody is always listening",
		"I keep my opinions to myself",
		"I'm not free to speak my mind",
		"I have to whisper in my own house",
	},
	n_fun = {
		"there's nothing to do here",
		"I'm bored every night",
		"this island is so boring",
		"I have nowhere to go at night",
		"nothing ever happens on this island",
		"I can't remember the last time I had fun",
	},
	n_faith = {
		"I can't get to church",
		"I haven't been to church in months",
		"there's no room for me in church",
		"I have nowhere to pray",
		"I miss going to church",
		"I have to pray at home",
	},
	n_job = {
		"I don't like my job",
		"my job is boring",
		"I hate going to work",
		"my job is wearing me out",
		"I can't wait to get off work every day",
		"my job isn't right for me",
	},
	n_housing = {
		"my home is crowded",
		"my walls are damp",
		"my house is falling apart",
		"my home is a dump",
		"everything in my house is broken",
		"there's no room at home",
	},
	n_pollution = {
		"the air at home is dirty",
		"there's smoke all over my house",
		"my neighborhood stinks",
		"I breathe in smoke all night",
		"my clean clothes smell like smoke",
		"I can't open a window at home",
	},
	n_respect = {
		"I don't think much of El Presidente",
		"I don't like El Presidente",
		"I'm not impressed with El Presidente",
		"I don't trust El Presidente",
		"El Presidente has let me down",
		"I wouldn't vote for El Presidente",
	},
	n_luxury = {
		"I can't buy anything nice",
		"there's nothing nice in the shops",
		"I never get to treat myself",
		"I can't get a new shirt",
		"I never have anything nice",
		"all my things are old",
	},
	n_pay = {
		"the pay is bad",
		"my pay is too low",
		"I earn very little",
		"the wages are terrible",
		"my pay doesn't go far",
		"they pay me next to nothing",
		"I'm always broke by the end of the month",
		"I can't save any money",
	},
	n_rent = {
		"the rent is too high",
		"the rent takes a third of my pay",
		"I pay too much rent",
		"most of my money goes to rent",
		"the landlord gets a third of my pay",
		"I can hardly pay the rent",
	},
	n_far = {
		"my job is far away",
		"I live too far from work",
		"it is a long walk to work",
		"I work on the other side of the island",
		"it takes me all morning to get to work",
		"my job is a long way from home",
		"I have to walk for hours to get to work",
	},
	n_road = {
		"I lose hours every day on the road",
		"I spend all day in my car",
		"I'm late every day because of the traffic",
		"the traffic here is terrible",
		"I'm always stuck in traffic",
		"I spend my evenings in traffic",
	},
	n_gone = {
		"I haven't had {gone} in a while",
		"I can't get {gone} anymore",
		"the market has no more {gone}",
		"I miss {gone}",
		"nobody sells {gone} anymore",
		"I haven't had {gone} in months",
		"I can't find {gone} anywhere",
	},
	n_old = {
		"my knees hurt",
		"I'm not young anymore",
		"I'm getting forgetful",
		"I can't climb hills like I used to",
		"my back hurts every morning",
		"I keep forgetting things",
	},
	n_alone = {
		"I'm not married",
		"I'm lonely",
		"I have nobody to come home to",
		"I sleep alone",
		"nobody waits up for me at night",
		"I'm still not married",
	},
	p_home = {
		"my home is a good one",
		"I live in a good house",
		"my home is comfortable",
		"I like the house I live in",
		"I have a nice house",
		"I'm proud of my house",
		"there's nothing wrong with my house",
		"my house is warm and dry",
	},
	p_roof = {
		"I have a real roof over my head",
		"I don't live in a shack",
		"I sleep under a proper roof",
		"I have four real walls",
		"I have a real house to come home to",
		"I have my own front door",
	},
	p_work = {
		"I have a job",
		"I have work to go to",
		"there's always work for me",
		"I'm not lazy",
		"I go to work every morning",
		"I'm not out of work",
	},
	p_food = {
		"I eat well",
		"there's always food on my table",
		"I never go to bed hungry",
		"my plate is always full",
		"I eat three meals a day",
		"I have plenty to eat",
		"I eat something different every day",
		"the food is good",
	},
	p_care = {
		"I have a good doctor",
		"the doctor sees me when I'm sick",
		"there's a good clinic nearby",
		"I'm in good health",
		"I can see a doctor when I need one",
		"the clinic takes good care of me",
	},
	p_safety = {
		"my street is quiet",
		"I feel safe at night",
		"nobody gets robbed on my street",
		"I can walk home safely at night",
		"I don't have to lock my door",
		"there's hardly any crime around here",
	},
	p_liberty = {
		"I can say what I think",
		"I'm free to speak my mind",
		"nobody tells me what to think",
		"I can read what I like",
		"nobody is spying on me",
		"I can complain all I want",
	},
	p_fun = {
		"there's plenty to do at night",
		"I have a lot of fun here",
		"the nights here are fun",
		"there's always music somewhere",
		"I love going out at night",
		"I have somewhere to go on Saturdays",
	},
	p_faith = {
		"I get to church every Sunday",
		"there's always room for me in church",
		"I love my church",
		"I'm happy with my church",
		"the church is always there for me",
		"I never miss church",
	},
	p_job = {
		"I like my work",
		"I like my job",
		"I enjoy my work",
		"my job is right for me",
		"I'm happy at work",
		"I don't mind Mondays",
		"my day at work goes by fast",
		"I wouldn't change jobs",
		"I like what I do for a living",
	},
	p_place = {
		"I live somewhere pretty",
		"I have a great view",
		"my part of the island is nice",
		"the air is fresh where I live",
		"there are trees all around me",
		"the birds wake me up in the morning",
	},
	p_respect = {
		"I respect El Presidente",
		"I trust El Presidente",
		"El Presidente is doing a good job",
		"I like El Presidente",
		"El Presidente has my vote",
		"I have faith in El Presidente",
	},
	p_pay = {
		"the pay is good",
		"I'm paid well",
		"I earn good money",
		"the money is good",
		"my pay is great",
		"I earn more than most",
		"I have money left over every month",
		"I'm making good money",
		"I don't have to count every penny",
	},
	p_near = {
		"I live right next to my job",
		"my walk to work is short",
		"work is just down the street",
		"I can be at work in a minute",
		"I never have far to walk to work",
		"I work right around the corner",
	},
	p_metro = {
		"the metro takes me across town",
		"I have the metro",
		"the metro gets me there fast",
		"the metro saves me a long walk",
		"I can take the metro",
	},
	p_kind = {
		"I can always get {food}",
		"the market never runs out of {food}",
		"I can buy {food} any day of the week",
		"we always have {food}",
		"I can find {food} at any stall",
		"the island always has {food}",
		"I can eat {food} whenever I want",
	},
	p_spouse = {
		"I have {spouse}",
		"{spouse} makes me happy",
		"{spouse} is always there for me",
		"I have {spouse} to come home to",
		"{spouse} still loves me",
		"I'm married to {spouse}",
	},
	p_kids = {
		"I have my children",
		"my children are happy to see me",
		"my children make me laugh",
		"I'm proud of my children",
		"my children are growing up well",
		"I have a family",
	},
	p_kid = {
		"I have my child",
		"my child is happy to see me",
		"my child makes me laugh",
		"I'm proud of my child",
		"my child is growing up well",
		"I have a family",
	},
	p_helped = {
		"I'm off the list of people in need",
		"I'm not in need anymore",
		"things are better than they were",
		"my name is off the list of the needy",
		"I don't need help anymore",
		"the worst is over",
	},
	p_pension = {
		"I have a pension",
		"my pension comes every month",
		"my pension always comes",
		"the government pays me a pension",
		"I'm retired",
		"I don't have to work anymore",
	},
	but_closers = {
		"You can't have everything.",
		"It could be worse.",
		"I guess I can't complain.",
		"That's life.",
		"Oh well.",
		"I'll manage.",
		"I try not to think about it.",
		"That's Tropico for you.",
		"It will have to do.",
		"I try to look on the bright side.",
		"It is what it is.",
		"It's always something.",
		"I'm not complaining!",
		"Ask me again tomorrow.",
	},
	and_closers = {
		"Life is good!",
		"What more could I want?",
		"I'm so lucky!",
		"Viva Tropico!",
		"I hope it stays that way!",
		"Things are looking up!",
		"I can't believe it!",
		"I love this island!",
		"Not bad at all!",
		"I have nothing to complain about.",
		"What a life!",
		"I could get used to this!",
		"My neighbors are jealous!",
		"I'm a happy Tropican!",
	},
}

-- From the diary. YEAR: a year in one sentence ("In one year I lost my job, was robbed and got married. ..."), AGAIN:
-- the newest line about a thing that keeps happening. {times} twice, three times; {count} two, three; {nth} second,
-- third. The topics that begin h_ (and c_ for children) in the list above come from the diary too; more words there:
-- {ago} how long, {late} who died, {mate} somebody who works, lives or studies beside them, {place}, {oldwork}.
local YEAR = {
	open = {
		"In one year",
		"In twelve months",
		"In a single year",
		"This past year",
	},
	fired = {
		"lost my job",
		"was let go",
	},
	robbed = {
		"was robbed",
	},
	arrested = {
		"was arrested",
	},
	kin_arrested = {
		"saw one of my family arrested",
	},
	widowed = {
		"lost my spouse",
		"buried {late}",
	},
	lost_child = {
		"buried a child",
	},
	lost_parent = {
		"lost a parent",
	},
	cut = {
		"had my pay cut",
	},
	raise = {
		"got a raise",
	},
	house = {
		"moved into a new house",
		"got a real house",
	},
	married = {
		"got married",
	},
	baby = {
		"had a child",
	},
	job = {
		"found work",
	},
	graduated = {
		"finished school",
	},
	close_bad = {
		"I'm glad it's over!",
		"What else can go wrong?",
		"I can't take much more of this.",
		"I should ask the priest to bless me.",
		"I need a drink.",
	},
	close_good = {
		"I hope it stays this way!",
		"I'm so lucky!",
		"What did I do to deserve all this?",
		"I could get used to this!",
	},
	close_mixed = {
		"I don't know if I should laugh or cry.",
		"What a year!",
		"You win some, you lose some.",
		"That's life, I guess.",
	},
	close_life = {
		"Where did the time go?",
		"I've seen a lot.",
		"And I'm not done yet!",
		"That's my life so far.",
		"I'd do it all again.",
	},
}

local AGAIN = {
	["no food"] = {
		"Nothing to eat, {times} in a row now.",
		"No food again. I'm so hungry!",
		"Still nothing to eat. How long can this go on?",
		"That's the {nth} missed meal in a row!",
	},
	["no service: Fun"] = {
		"Nowhere to go again. That's {times} in a row.",
		"That's the {nth} night with nothing to do!",
		"No luck again. And I combed my hair!",
	},
	["no service: Faith"] = {
		"Still no church with room for me. That's {times} in a row.",
		"I had to pray outside again.",
		"That's the {nth} time I couldn't get into church.",
	},
	["no service: Health"] = {
		"No doctor again. That's {times} in a row.",
		"I asked for a doctor for the {nth} time. Nothing!",
		"Nobody could see me again. What does it take?",
	},
	["no service: Lux"] = {
		"There's still nothing I can buy. I looked {times}.",
		"I went to look at nice things again. Looking is free.",
		"Still nothing to buy. My money is getting bored.",
		"I came home with nothing again. At least it was easy to carry.",
		"Nothing again. At the shop they just shake their heads at me.",
	},
	["no work"] = {
		"No work again. That makes {times} in a row.",
		"I asked for work for the {nth} time. They said no.",
		"Still no work. I'm running out of places to ask.",
	},
	["can not find home"] = {
		"I've looked for a home {times}, and I still don't have one.",
		"That's the {nth} time I've looked for a home. Nothing!",
		"No house again. I'll try tomorrow.",
	},
	["am robbed"] = {
		"Robbed again. That makes {times}.",
		"Robbed for the {nth} time! Where are the police?",
		"Robbed again! What do I have left to take?",
	},
	fired = {
		"Fired again. That makes {times}.",
		"Fired for the {nth} time! What am I doing wrong?",
		"Fired again. I was only just getting used to it.",
	},
	arrested = {
		"Arrested again. That makes {times}.",
		"Arrested for the {nth} time! What did I do now?",
		"Arrested again. They know me by name now.",
	},
	["salary increase"] = {
		"Another raise, {times} in a row! I must be good.",
		"They raised my pay again! I feel rich.",
	},
	["salary decrease"] = {
		"Another pay cut, {times} in a row. This has to stop!",
		"They cut my pay for the {nth} time. How will I live?",
	},
}

---------------------------------------------------------------------------------------------------
-- the person as they are when the panel is drawn

local function seed_of(c)
	local n = (c.birth_year or 0) * 12 + (c.birth_month or 0)
	local name = c.name
	if type(name) == "string" then
		for i = 1, #name do n = (n * 31 + string.byte(name, i)) % 1000003 end
	end
	return n
end

local forget_words	-- set below: what was kept of the lines in use before

local function shown_name(o)	-- what the game calls a building
	local name = o and o.display_name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

local function first_name(o)	-- a person's first name, as the panel shows it
	local name = o and o.name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

-- How words are put together. What stands here is English; a language in t4citizens_lang.lua brings its own (see there
-- for what each one is).
local NUMBER = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
local NTH = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth" }
local function english_number(n) return NUMBER[n] or tostring(n) end
local COUNTED = { jobs = { "job", "jobs" }, moves = { "move", "moves" }, married = { "wedding", "weddings" }, baby = { "birth", "births" },
	robbed = { "robbery", "robberies" }, arrested = { "arrest", "arrests" }, dead = { "funeral", "funerals" }, protest = { "protest", "protests" } }
local ENGLISH = {
	names = true,
	number = english_number,
	times = function(n) return n == 1 and "once" or n == 2 and "twice" or english_number(n) .. " times" end,
	nth = function(n)
		if NTH[n] then return NTH[n] end
		local two, one = n % 100, n % 10
		return n .. ((two >= 11 and two <= 13) and "th" or one == 1 and "st" or one == 2 and "nd" or one == 3 and "rd" or "th")
	end,
	span = function(m)	-- "a month", "five months", "a year", "eighteen months", "three years"
		if m <= 1 then return "a month" end
		if m < 12 then return english_number(m) .. " months" end
		if m < 18 then return "a year" end
		if m < 24 then return "a year and a half" end
		return english_number(m / 12) .. " years"
	end,
	hours = english_number,
	counted = function(n, what) return english_number(n) .. " " .. COUNTED[what][n == 1 and 1 or 2] end,
	country = function(origin)	-- how a birthplace reads after "from"
		return origin == "US" and "the US" or origin == "USSR" and "the USSR" or origin == "EU" and "Europe" or origin == "Bahamas" and "the Bahamas"
			or origin == "ArabLeague" and "the Middle East" or origin
	end,
	food = { Corn = "corn", Papaya = "papayas", Banana = "bananas", Pineapple = "pineapples", Beef = "beef",
		["Smoked Beef"] = "smoked beef", ["Goat Cheese"] = "goat cheese", Fish = "fish" },
	storm = { hurricane = "hurricanes", tornado = "tornadoes", tsunami = "tsunamis", volcano = "eruptions",
		earthquake = "earthquakes", drought = "droughts" },
	mama = "Mama", papa = "Papa",
	but = ", but ", but_least = ", but at least ", both = " and ",	-- between the halves of a pair
	last = " and ",	-- before the last thing in a list
	year = " I ",	-- "In one year I ..."
	since = function(year) return "Since " .. year .. ": " end,
	repeated = function(what, times) return what .. " " .. times end,	-- "was robbed twice"
}
local SAY = ENGLISH
local second_form = {}	-- "fünf Monate" -> "fünf Monaten", for {ago2}
local function span(m)
	local text, other = SAY.span(m)
	if other then second_form[text] = other end
	return text
end
-- the label of a line from the diary: "Robbed {times}" in the game's language; nothing when the language has none
local function put_label(text) return not SAY.labels and text or SAY.labels and SAY.labels[text] or nil end

-- What the lines of another language say of themselves, for the checks below that look for a word in the English ones:
-- "<gm>..." a job, pay, a marriage or drink (g), a mother (m), a father (p), school (s).
local GROWN_WORDS = { "work", "job", "boss", "foreman", "pay", "wage", "wife", "husband", "married", "my child",
	"rum", "drink", "cantina", "rent", "landlord" }
local WORDS_OF = { m = { "mother", "Mother", "Mama" }, p = { "father", "Father", "Papa" }, s = { "chool", "eacher", "lesson" } }
local function tells_of(text, what)
	if SAY ~= ENGLISH then
		local marks = string.match(text, "^<(%l+)>")
		return marks and string.find(marks, what, 1, true) and true or false
	end
	local list = WORDS_OF[what]
	if not list then list, text = GROWN_WORDS, string.lower(text) end
	for i = 1, #list do if string.find(text, list[i], 1, true) then return true end end
	return false
end

-- the player's own translations (ui4k.lua reads them) take the place of these lines, once for each set of words
local function use_own(bank, lang)
	local own = rawget(_G, "T4OwnWords")
	if not own then return end
	local done = {}
	local function walk(t)
		if done[t] then return end
		done[t] = true
		local new = {}
		for k, v in pairs(t) do
			if type(v) == "string" then
				local mark, bare = string.match(v, "^(<%l+>)(.*)$")	-- (a mark for the game, never shown)
				local line = own(lang, v, bare or v)
				if line and mark and not string.find(line, "^<%l+>") then line = mark .. line end
				if line and line ~= v then new[k] = line end
			elseif type(v) == "table" then walk(v) end
		end
		for k, v in pairs(new) do t[k] = v end
	end
	walk(bank)
end

local OWN_BANK
function take_words(lang)
	if not OWN_BANK then OWN_BANK = { MORE = MORE, MORE_CHILD = MORE_CHILD, MORE_TOURIST = MORE_TOURIST, GOING_TO_WORK = GOING_TO_WORK,
		TAILS = TAILS, TOPICS = TOPICS, LABELS = LABELS, CLAUSES = CLAUSES, YEAR = YEAR, AGAIN = AGAIN, SAY = ENGLISH } end
	local bank, yes = OWN_BANK, true
	if string.lower(lang) ~= "english" then
		local pack = type(G.PACKS) == "table" and G.PACKS[lang]
		if type(pack) == "function" then	-- made the first time it is wanted
			local ok, made = pcall(pack)
			if not ok then print("[T4CITIZENS] " .. lang .. ": " .. tostring(made)) end
			pack = ok and type(made) == "table" and made or false
			G.PACKS[lang] = pack
		end
		if type(pack) == "table" then bank = pack else yes = G.any_language and true or false end
	end
	if yes and not bank.own_used then
		bank.own_used = true
		local ok, err = pcall(use_own, bank, lang)
		if not ok then print("[T4CITIZENS] own translations: " .. tostring(err)) end
	end
	if SAY ~= bank.SAY then
		MORE, MORE_CHILD, MORE_TOURIST, GOING_TO_WORK = bank.MORE, bank.MORE_CHILD, bank.MORE_TOURIST, bank.GOING_TO_WORK
		TAILS, TOPICS, LABELS, CLAUSES, YEAR, AGAIN = bank.TAILS, bank.TOPICS, bank.LABELS, bank.CLAUSES, bank.YEAR, bank.AGAIN
		SAY = bank.SAY
		if forget_words then forget_words() end
	end
	return yes
end

local function months_text(n)
	if n < 24 then return n .. " months" end
	local y, m = n / 12, n % 12
	return y .. " years" .. (m == 1 and " and 1 month" or m > 1 and (" and " .. m .. " months") or "")
end

-- the lowest pay that gets a Tropican into a working building that serves a need ("Fun", "Faith"; Classes/Buildings/
-- Service.lua, ServiceWorkplace:CanUse); nothing when no working building serves it
local function door_price(need)
	local list, low = rawget(_G, "WorkplaceList") or {}, nil
	for i = 1, #list do
		local o = list[i]
		if o.need == need and type(o.entrance_min) == "number" then
			local ok, works = pcall(o.IsWorking, o)
			if ok and works and (not low or o.entrance_min < low) then low = o.entrance_min end
		end
	end
	return low
end

local function alive(o)	-- a building or a person that is still there
	if type(o) ~= "table" then return false end
	local ok, valid = pcall(IsValid, o)
	return ok and valid and true or false
end
local function living(o)	-- a person who is still there and not dead (the game's IsDead is for people only)
	if not alive(o) then return false end
	local dead = rawget(_G, "IsDead")
	if type(dead) == "function" then
		local ok, is = pcall(dead, o)
		if ok and is then return false end
	end
	return true
end

-- something the game timed (fired_time, last_time_arrested ...) happened less than `span` ago
local function within(t, span)
	if type(t) ~= "number" then return false end
	local d = GameTime() - t
	return d >= 0 and d < span
end

-- Is this standing car one of a line? Two more that stand close by make one; a single car waits at a corner.
local function in_a_line(car)
	local ok, n = pcall(function()
		local count = 0
		for _, other in ipairs(GetObjects{ classes = "RoadVehicle", area = car:GetPos(), arearadius = 2500 }) do
			if other ~= car and other.speed == 0 then count = count + 1 end
		end
		return count
	end)
	return ok and n >= 2
end
local function has_metro()
	local ok, n = pcall(function() return CountBuildingsAndScaffs("MetroStation", UIPlayer, true) end)
	return ok and type(n) == "number" and n > 0
end

-- a number the game keeps about a place (all on a scale of about 0 to 100); nothing when it cannot be read
local function pollution_at(pos)
	local ok, v = pcall(function() return GetGridValue(Grids.Pollution.grid, GridsDesc.Pollution.grid_step, pos) end)
	return ok and type(v) == "number" and v or nil
end
local function safety_at(pos)
	local ok, v = pcall(GetAreaEffect, "Safety", pos)
	return ok and type(v) == "number" and v or nil
end
local function beauty_at(pos)
	local ok, v = pcall(GetBeautyCondition, pos)
	return ok and type(v) == "number" and v or nil
end
local function place_of(o)	-- where a building or a person stands; nothing when it is nowhere
	if type(o) ~= "table" then return end
	local ok, pos = pcall(o.GetLogicPos or o.GetPos, o)
	if not ok or not pos then return end
	local ok2, none = pcall(InvalidPos)
	if ok2 and pos == none then return end
	return pos
end

-- the island's average pay, worked out once for one moment of the game (the game's own sum walks everybody)
local pay_when, pay_avg = false, 0
-- island-wide figures are worked out again after a few days of game time, not at every look
local function stale(when, now)
	return when == false or now < when or now - when > 5000
end
local function average_pay()
	local now = GameTime()
	if stale(pay_when, now) then
		local ok, v = pcall(GetCitizensAverageSalary)
		pay_when, pay_avg = now, ok and type(v) == "number" and v or 0
	end
	return pay_avg
end

-- the kinds of food the island has produced in the last twelve months, and the kinds it once produced and no
-- longer does (the game counts the first for how well people are fed: Citizen:GetFoodHappinessValue)
local food_when, food_have, food_gone = false, {}, {}
local function island_foods()
	local now = GameTime()
	if stale(food_when, now) then
		food_when, food_have, food_gone = now, {}, {}
		local foods, player = rawget(_G, "Foods"), rawget(_G, "UIPlayer")
		if type(foods) == "table" and player then
			for i = 1, #foods do
				local word = SAY.food[foods[i]] and foods[i]
				if word then
					local ok, year = pcall(player.GetBalanceValue, player, "yearly", "output_production", foods[i])
					local ok2, ever = pcall(player.GetBalanceValue, player, "total", "output_production", foods[i])
					if ok and type(year) == "number" and year > 0 then
						food_have[#food_have + 1] = word
					elseif ok2 and type(ever) == "number" and ever > 0 then
						food_gone[#food_gone + 1] = word
					end
				end
			end
		end
	end
	return food_have, food_gone
end

---------------------------------------------------------------------------------------------------
-- chance
--
-- Everything true of a person goes into one list, each with a weight, and one is drawn. The draw is a race:
-- every topic gets its own number from the person, the season and the click, and waits a time that falls with
-- its weight; the first one in is said. A topic's chance is its share of all the weight, and a topic that
-- comes or goes (the person walks out of the smoke) changes what is said only if it was, or becomes, the winner.
-- Whole numbers only: the game's Lua has no fractions.

-- a thousand times -ln((k + 0.5) / 128), k = 0 .. 127
local RACE = {
	5545, 4447, 3936, 3599, 3348, 3147, 2980, 2837, 2712, 2601, 2501, 2410, 2326, 2249, 2178, 2111,
	2049, 1990, 1934, 1882, 1832, 1784, 1739, 1695, 1653, 1613, 1575, 1538, 1502, 1468, 1434, 1402,
	1371, 1340, 1311, 1282, 1255, 1228, 1201, 1176, 1151, 1126, 1103, 1079, 1057, 1034, 1013, 991,
	970, 950, 930, 910, 891, 872, 854, 836, 818, 800, 783, 766, 749, 733, 717, 701,
	685, 670, 655, 640, 625, 611, 596, 582, 568, 555, 541, 528, 515, 502, 489, 476,
	464, 451, 439, 427, 415, 404, 392, 380, 369, 358, 347, 336, 325, 314, 303, 293,
	282, 272, 262, 252, 242, 232, 222, 212, 203, 193, 184, 175, 165, 156, 147, 138,
	129, 120, 111, 103, 94, 86, 77, 69, 60, 52, 44, 36, 28, 20, 12, 4,
}
local function mix(a, b)	-- two numbers into one under 1000003
	local h = ((a % 1000003) * 1103 + b % 1000003) % 1000003
	return (h * 2039 + 7) % 1000003
end
local key_numbers = {}
local function key_number(key)
	local n = key_numbers[key]
	if not n then
		n = 7
		for i = 1, #key do n = (n * 31 + string.byte(key, i)) % 1000003 end
		key_numbers[key] = n
	end
	return n
end
local function race_place(h, k)	-- 1 .. 128, evenly, and not in step for two different k
	local t = ((h % 46337) + 1) * ((k % 46337) + 1)
	local m = (t / 256) % 1000003
	local t2 = ((m % 46337) + 1) * (((m / 46337 + k + h / 46337) % 46337) + 1)
	return 1 + (t2 / 4096) % 128
end

local function month_length()
	local len = rawget(_G, "MonthLength")
	return type(len) == "number" and len > 0 and len or 1
end
local function year_length()
	local len = rawget(_G, "YearLength")
	return type(len) == "number" and len > 0 and len or 12 * month_length()
end

---------------------------------------------------------------------------------------------------
-- a line, with the person's own words put in

-- "{pay}" and the like; nothing when a word is missing
local function fill(text, words)
	if not text then return end
	local missing = false
	if SAY ~= ENGLISH then text = string.gsub(text, "^<%l+>", "") end
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = words[k]
		if k == "ago2" and words.ago then v = second_form[words.ago] or words.ago end
		if v == nil then missing = true return "" end
		return tostring(v)
	end)
	-- "cansad[o|a]": as a man or as a woman says it
	if SAY ~= ENGLISH and string.find(out, "[", 1, true) then
		out = string.gsub(out, "%[([^%[%]|]*)|([^%[%]|]*)%]", function(he, she) return words.she and she or he end)
	end
	if not missing then return out end
end

-- one line out of a list, the same one for the same number; a line that cannot be filled in gives way to the next
-- One line of a list, or nil. The language file invites players to take lines out, and this game ends on "% 0".
local function nth_of(list, n)
	if list and #list > 0 then return list[1 + n % #list] end
end
local function pick(list, first, n, words, fits)
	local count = #list - first + 1
	if count < 1 then return end
	for try = 0, count - 1 do
		local raw = list[first + (n + try) % count]
		if not fits or fits(raw) then
			local text = fill(raw, words)
			if text then return text end
		end
	end
end

local function capital(text)
	local first = SAY.capital and SAY.capital[string.sub(text, 1, 2)]	-- (é, ś and the like are two bytes long)
	if first then return first .. string.sub(text, 3) end
	if not string.find(text, "^[a-z]") then return text end	-- (a byte of a longer letter, Korean say, must stay as it is)
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end
-- a label inside a longer one: only its first letter gets small, and none at all where nouns keep their capital (German)
local function small(text)
	if SAY.keeps_capitals or not string.find(text, "^[A-Z]") then return text end
	return string.lower(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

---------------------------------------------------------------------------------------------------
-- the diary: what has happened to each person, so that a pattern can be spoken of
--
-- The game forgets: it keeps a person's last eight events and nothing before them. The diary keeps, for every
-- Tropican, how often a thing has happened, how many times in a row, and since when: meals missed, doors found
-- closed, robberies, jobs, homes, who died and when, whether the years are getting better. It only listens. It
-- changes nothing about what people do.
--
-- It is one table in the saved game (GlobalVar), so it goes on where it was after a load, and a save made with it
-- loads without this file. It begins when this file first sees an island. What it cannot know it does not say: a
-- person who was there before has jobs and homes "since before the diary", and lines with a number are left out.
--
--   D.P[person]  their page:
--     b, new        the month the page began; true when their whole life here is on it (they came or were born later)
--     n, t          how often each thing happened, and the month it last did (robbed, fired, arrested ...)
--     r[need]       { times in a row it was not to be had, the month that began }
--     got[need]     { how many times it had not been, the month that began, the month it was had again }
--     at[need]      { the place, times in a row they went there }
--     a[id]         how many in a row (or in all) it was when the game last logged this id; only from two
--     w, wm, wn, wp the place they work at, the month they began (nothing: before the diary), its name, the pay then
--     old           the job before: { name, months }
--     h, hm         where they live and since when      jobs, moves   how many they have begun
--     jail, out     the month they went to prison (true: before the diary), the month they were last let out
--     sc, scm       a child's school and since when     sm            the month they married
--     late, kid, par  who died: { name, month, gender }
--     ev            the last few things worth telling: { month, what }
--     s, k          this year's happiness added up, and the months in it;  y  last year's average, y2 the one before
--     up, down      years in a row better or worse than the one before;  ny, best, worst  years known and their ends
--     lo, hi        months in a row unhappy (under 40) and happy (65 or more)
--     rd            game time spent in a car since the last look; rs, rk  their share of time on the road, in ten
--                   thousandths, evened out over about six months, and the months it is made of
--   D.road        the same share for all grown people together, month by month, the last eighteen
--   D.isl[kind]  the months in which a disaster of that kind began

if rawget(_G, "GlobalVar") and type(rawget(_G, "PersistableGlobals")) == "table" then
	if not PersistableGlobals.g_T4CitizenDiary then GlobalVar("g_T4CitizenDiary", false) end
end

local remember, again_line, wrap_diary, island_event, year_line, life_line, time_on_road	-- what the rest of the file uses
do

local function month_now()
	local len = rawget(_G, "MonthLength")
	return GameTime() / (type(len) == "number" and len > 0 and len or 1)
end
local function keeping() return G.diary and G.thoughts and not G.stopped and speaks() end

local function diary(create)
	local D = rawget(_G, "g_T4CitizenDiary")
	if type(D) ~= "table" or D.v ~= 1 or type(D.P) ~= "table" or type(D.isl) ~= "table" then
		if not create then return end
		D = { v = 1, from = month_now(), looked = false, P = {}, isl = {} }
		rawset(_G, "g_T4CitizenDiary", D)
	end
	return D
end
local function page(D, c)
	local p = D.P[c]
	if not p then
		p = { b = month_now(), new = D.looked and true or nil }
		D.P[c] = p
	end
	return p
end
local function sub(p, k)	-- a part of a page, made when first needed
	local t = p[k]
	if type(t) ~= "table" then t = {} p[k] = t end
	return t
end
local function count(p, what, m)
	local n, t = sub(p, "n"), sub(p, "t")
	n[what], t[what] = (n[what] or 0) + 1, m
	return n[what]
end
local EVENTS_KEPT = 6
local function event(p, what, m)
	local ev = sub(p, "ev")
	ev[#ev + 1] = { m, what }
	if #ev > EVENTS_KEPT then table.remove(ev, 1) end
end
local function was_dead(o)
	local dead = rawget(_G, "IsDead")
	local ok, is = pcall(dead, o)
	return ok and is and true or false
end
local function same_place(p, need, bld)
	if not bld then return end
	local at = sub(p, "at")
	local was = at[need]
	if type(was) == "table" and was[1] == bld then was[2] = was[2] + 1 else at[need] = { bld, 1 } end
end
local function missed(p, need, id, m)
	local r = sub(p, "r")
	local run = r[need]
	if type(run) ~= "table" then run = { 0, m } r[need] = run end
	run[1] = run[1] + 1
	sub(p, "a")[id] = run[1] >= 2 and run[1] or nil
end
local function had(p, need, m)
	local run = type(p.r) == "table" and p.r[need]
	if type(run) == "table" then
		if run[1] >= 2 then sub(p, "got")[need] = { run[1], run[2], m } end
		p.r[need] = nil
	end
end

-- the place a person is on the way to: the game looks it up (Citizen:FindService) just before it logs the errand
local found = setmetatable({}, { __mode = "k" })

-- what is worth telling about a year, and whether it is good or bad
local EVENT_IS = { fired = "bad", robbed = "bad", arrested = "bad", kin_arrested = "bad", widowed = "bad", lost_child = "bad",
	lost_parent = "bad", cut = "bad", raise = "good", house = "good", married = "good", baby = "good", job = "good",
	graduated = "good" }

local HEARD	-- the game's id -> what the diary makes of it: function(page, person, month, id)
local function told(what, again)	-- counted, and told about
	return function(p, c, m, id)
		local n = count(p, what, m)
		if again then sub(p, "a")[id] = n >= 2 and n or nil end
		if EVENT_IS[what] then event(p, what, m) end
	end
end
local function gone(need) return function(p, c, m, id) missed(p, need, id, m) end end
local function going(need) return function(p, c, m, id) same_place(p, need, found[c]) end end
local function got(need) return function(p, c, m, id) had(p, need, m) end end
local function pay_change(what, other)
	return function(p, c, m, id)
		if type(p.t) == "table" and p.t[what] == m then return end	-- five clicks on the arrow are one raise
		count(p, what, m)
		local r = sub(p, "r")
		r[other] = nil
		local run = r[what]
		if type(run) ~= "table" then run = { 0, m } r[what] = run end
		run[1] = run[1] + 1
		sub(p, "a")[id] = run[1] >= 2 and run[1] or nil
		event(p, what, m)
	end
end
local function protested(p, c, m) count(p, "protest", m) end
HEARD = {
	["no food"] = gone("Food"), ["suppling food"] = going("Food"), ["going to satisfy need: Food"] = got("Food"),
	["no service: Fun"] = gone("Fun"), ["going to satisfy need: Fun"] = going("Fun"), ["need satisfied: Fun"] = got("Fun"),
	["no service: Faith"] = gone("Faith"), ["going to satisfy need: Faith"] = going("Faith"), ["need satisfied: Faith"] = got("Faith"),
	["no service: Health"] = gone("Health"), ["need satisfied: Health"] = got("Health"),
	["no service: Lux"] = gone("Lux"), ["need satisfied: Lux"] = got("Lux"),
	["no work"] = gone("Work"), ["can not find home"] = gone("Home"), ["going to rest"] = got("Home"),
	["am robbed"] = told("robbed", true), ["arrested"] = told("arrested", true), ["fired"] = told("fired", true),
	["family member arrested"] = told("kin_arrested"), ["graduate"] = told("graduated"), ["watch speech"] = told("speech"),
	["salary increase"] = pay_change("raise", "cut"), ["salary decrease"] = pay_change("cut", "raise"),
	["start protest"] = protested, ["start students protest"] = protested, ["start environmentalists protest"] = protested,
	["start teacher protest"] = protested,
	["got married"] = function(p, c, m) count(p, "married", m) p.sm = m event(p, "married", m) end,
	["gave birth"] = function(p, c, m)
		count(p, "baby", m)
		event(p, "baby", m)
		local D, father = diary(), c.spouse
		if D and living(father) then
			local q = page(D, father)
			count(q, "baby", m)
			event(q, "baby", m)
		end
	end,
	["new house"] = function(p, c, m) count(p, "house", m) event(p, "house", m) end,
	["spouse death"] = function(p, c, m)
		count(p, "widowed", m)
		event(p, "widowed", m)
		local s = c.spouse
		p.late, p.sm = { type(s) == "table" and s.name or false, m }, nil
	end,
	["child death"] = function(p, c, m)
		count(p, "lost_child", m)
		event(p, "lost_child", m)
		local name = false
		for i = 1, type(c.children) == "table" and #c.children or 0 do
			local k = c.children[i]
			if type(k) == "table" and was_dead(k) then name = k.name or name end
		end
		p.kid = { name, m }
	end,
	["parent death"] = function(p, c, m)
		count(p, "lost_parent", m)
		event(p, "lost_parent", m)
		local a = c.parent
		local b = type(a) == "table" and a.spouse or nil
		local who = type(a) == "table" and was_dead(a) and a or type(b) == "table" and was_dead(b) and b or nil
		p.par = { who and who.name or false, m, who and who.gender or false }
	end,
}

-- Time on the road: exact, from the moment the game puts a person into a car to the moment it lets them out
-- (Unit:OnEnterCar, Unit:OnExitCar). Who sits in a car just now is not saved: after a load that one trip is not
-- counted. A ride on the metro is over when the game asks for the next step from inside a station (Unit:GoTo).
local wheel = setmetatable({}, { __mode = "k" })	-- person -> in a car since (game time)
local function into_car(c) wheel[c] = GameTime() end
local function road_so_far(c, stays)	-- the time since they got in, or since the last look
	local since, now = wheel[c], GameTime()
	wheel[c] = stays and since and now or nil
	return since and now > since and now - since or 0
end
local function out_of_car(c)
	local ms = road_so_far(c, false)
	if ms > 0 then
		local p = page(diary(true), c)
		p.rd = (p.rd or 0) + ms
	end
end
local ROAD_MONTHS = 18
local function road_month(D, c, p, first)	-- once a month, a grown person
	local len = rawget(_G, "MonthLength")
	local ms = (p.rd or 0) + road_so_far(c, true)
	p.rd = nil
	if alive(c.car) then wheel[c] = wheel[c] or GameTime() else wheel[c] = nil end	-- (in a car since before we listened)
	if first or type(len) ~= "number" or len < 1000 then return end	-- (the first month is not a whole one)
	local share = Min(10000, ms * 10 / (len / 1000))
	p.rk = Min((p.rk or 0) + 1, 99)
	p.rs = p.rk == 1 and share or ((p.rs or 0) * 5 + share) / 6
	D.rsum, D.rn = (D.rsum or 0) + share, (D.rn or 0) + 1
end
-- the island's last six months and the twelve before them (nothing: not known yet)
local function island_road(D)
	local list = type(D.road) == "table" and D.road or {}
	local n = #list
	local function mean(a, b)
		local sum = 0
		for i = a, b do sum = sum + list[i] end
		return b >= a and sum / (b - a + 1) or 0
	end
	if n == 0 then return end
	return mean(Max(1, n - 5), n), n >= 12 and mean(1, n - 6) or nil
end
-- how much of their time a person spends in a car, in ten thousandths; have they been on the metro lately
function time_on_road(c)
	local D = keeping() and diary()
	local p = D and D.P[c]
	if not p then return 0, false end
	local rode = type(p.t) == "table" and p.t.metro
	return (p.rk or 0) >= 3 and p.rs or 0, rode and month_now() - rode <= 2 or false
end
local LONG_ROAD = 1250	-- three hours a day

local function hear(c, id)
	local f = HEARD[id]
	if f then f(page(diary(true), c), c, month_now(), id) end
end

-- one person, once a month: where they work and live, and how they are
local function look_in(D, c, m)
	local p = page(D, c)
	local first = p.m == nil	-- the first look: what is found was there before, unless the person is new
	p.m = m
	local known = (not first or p.new) and m or nil
	local place = alive(c.workplace) and c.workplace or false
	if c.is_child then
		if p.sc ~= place then p.sc, p.scm = place, known end
		p.w = nil
	else
		p.sc, p.scm = nil, nil
		if c.is_student then place = false end
		if p.w == nil then p.w = false end
		if p.w ~= place then
			local idle = not p.w
			if p.w and p.wn and p.wm then p.old = { p.wn, m - p.wm } end
			p.w = place
			if place then
				p.wm, p.wn, p.wp = known, place.display_name, c.salary
				if known then p.jobs = (p.jobs or 0) + 1 end
				if known and idle then event(p, "job", m) end	-- (from one job to the next is not finding work)
				had(p, "Work", m)
			else
				p.wm, p.wn, p.wp = nil, nil, nil
			end
		end
	end
	local home = alive(c.home) and c.home or false
	if p.h ~= home then
		if home then
			p.hm = known
			if p.homed and known then p.moves = (p.moves or 0) + 1 end	-- (the first home is not a move)
			p.homed = true
		else
			p.hm = nil
		end
		p.h = home
	end
	local cell = c.prison
	if cell then	-- (set at the arrest; inside is who stands in the building's own list)
		if not p.jail and type(cell.customers) == "table" and table.find(cell.customers, c) then p.jail = known or true end
	elseif p.jail then
		p.jail, p.out = nil, m
	end
	if type(p.at) == "table" then	-- a place that was pulled down is not kept
		for need, at in pairs(p.at) do
			if not alive(at[1]) then p.at[need] = nil end
		end
	end
	if c.is_toddler then return end
	if not c.is_child then road_month(D, c, p, first) end
	local ok, v = pcall(c.GetOverallHappiness, c)
	if not ok or type(v) ~= "number" then return end
	p.lo = v < 40 and (p.lo or 0) + 1 or nil
	p.hi = v >= 65 and (p.hi or 0) + 1 or nil
	p.s, p.k = (p.s or 0) + v, (p.k or 0) + 1
	if m % 12 == 11 then	-- the year is over
		if p.k >= 9 then
			local avg = p.s / p.k
			local last = p.y
			if last then
				p.up = avg >= last + 2 and (p.up or 0) + 1 or nil
				p.down = avg <= last - 2 and (p.down or 0) + 1 or nil
			end
			p.is_best = p.best and avg > p.best + 2 or nil
			p.is_worst = p.worst and avg < p.worst - 2 or nil
			if not p.best or avg > p.best then p.best = avg end
			if not p.worst or avg < p.worst then p.worst = avg end
			p.ny, p.y2, p.y = (p.ny or 0) + 1, last, avg
		end
		p.s, p.k = 0, 0
	end
end

local function look_at_all()
	local player = rawget(_G, "UIPlayer")
	if not player then return end
	local m = month_now()
	local D = diary(true)
	-- months were missed (the file was away or switched off): "in a row" cannot be said any more, so a new diary
	if D.m and (m < D.m or m - D.m > 2) then
		rawset(_G, "g_T4CitizenDiary", false)
		D = diary(true)
	end
	if D.m == m then return end
	D.m = m
	local list, here = player:GetCitizens(), {}
	D.rsum, D.rn = 0, 0
	for i = 1, #list do
		here[list[i]] = true
		look_in(D, list[i], m)
	end
	for c in pairs(D.P) do
		if not here[c] then D.P[c] = nil end
	end
	if D.rn > 0 then
		local road = sub(D, "road")
		road[#road + 1] = D.rsum / D.rn
		if #road > ROAD_MONTHS then table.remove(road, 1) end
	end
	D.rsum, D.rn = nil, nil
	D.looked = true
end

function OnMsg.NewMonth()
	if not keeping() then return end
	local ok, err = pcall(look_at_all)
	if not ok then fail(err) end
end

-- A person who changes jobs, grows up or retires is a new object to the game: the old one is copied and taken away
-- (Classes/Needs.lua, Citizen:CloneInNewClass). The page goes along.
function OnMsg.CitizenCloned(old, new)
	local D = diary()
	if D and old and new and D.P[old] then D.P[new], D.P[old] = D.P[old], nil end
	if old and new and wheel[old] then wheel[new], wheel[old] = wheel[old], nil end
end

-- Another game is loaded: a save made without the diary must not get the one of the city played before.
function OnMsg.PersistLoad(data)
	if type(data) == "table" and data.g_T4CitizenDiary == nil then rawset(_G, "g_T4CitizenDiary", false) end
	for c in pairs(wheel) do wheel[c] = nil end	-- (people of the city played before)
end

function island_event(topic)	-- a disaster was announced
	if not keeping() then return end
	local D = diary(true)
	local list = sub(D.isl, topic)
	list[#list + 1] = month_now()
end

---------------------------------------------------------------------------------------------------
-- the diary read back

local function number(n) return SAY.number(n) end
local function times(n) return SAY.times(n) end
local function nth(n) return SAY.nth(n) end
local function text_of(name)	-- a name as the game stores it, in words
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
end

-- somebody who has been at the same place as long: a real person, by name
local function mate_of(D, c, list, field, since, least, turn, taken)
	local m, fit = month_now(), {}
	for i = 1, type(list) == "table" and #list or 0 do
		local o = list[i]
		if o ~= c and not taken[o] and living(o) and o.people_group == "Tropicans" then
			local q = D.P[o]
			if q and first_name(o) then
				local both = m - Max(since or m, q[field] or q.b)
				if both >= least then fit[#fit + 1] = { o, q[field] and both or false } end
			end
		end
	end
	if #fit == 0 then return end
	local one = fit[1 + turn % #fit]
	return first_name(one[1]), one[2] and span(one[2]) or nil
end

-- a year told in one sentence: "I lost my job, was robbed and buried Rosa."
local function year_told(p, m, st, want)
	local ev = type(p.ev) == "table" and p.ev or {}
	local list, by, bad, good = {}, {}, 0, 0
	for i = 1, #ev do
		local when, what = ev[i][1], ev[i][2]
		if m - when < 12 and YEAR[what] then
			if by[what] then
				by[what] = by[what] + 1
			else
				by[what] = 1
				list[#list + 1] = what
				if EVENT_IS[what] == "bad" then bad = bad + 1 else good = good + 1 end
			end
		end
	end
	-- a move or a new job on the same day as the wedding is one thing, not three
	local kind = bad >= 2 and good == 0 and "bad" or good >= 2 and bad == 0 and "good" or bad >= 1 and good >= 1 and "mixed" or nil
	if not kind then return end
	return { kind = kind, list = list, by = by, bad = bad, good = good }
end
local function joined(parts)
	local text = parts[1]
	for i = 2, #parts do text = text .. (i == #parts and SAY.last or ", ") .. parts[i] end
	return text
end
function year_line(y, words, n)
	local parts = {}
	for i = Max(1, #y.list - 3), #y.list do	-- the last four things at most
		local what = y.list[i]
		local part = fill(nth_of(YEAR[what], n / (i * 3 + 1)), words) or fill(nth_of(YEAR[what], 0), words)
		if part then
			if y.by[what] >= 2 and (what == "robbed" or what == "fired" or what == "arrested") then part = SAY.repeated(part, times(y.by[what]), y.by[what], what) end
			parts[#parts + 1] = part
		end
	end
	if #parts < 2 then return end
	local open = nth_of(YEAR.open, n / 5)
	return open and open .. SAY.year .. joined(parts) .. ". " .. (fill(nth_of(YEAR["close_" .. y.kind], n / 7), words) or "")
end
-- a life in numbers: "Since 1954: three jobs, two homes and one robbery."
local function life_told(D, p)
	local parts, n = {}, p.n or {}
	local function put(k, what) if (k or 0) >= 1 then parts[#parts + 1] = SAY.counted(k, what) end end
	put(p.jobs, "jobs")
	put(p.moves, "moves")
	put(n.married, "married")
	put(n.baby, "baby")
	put(n.robbed, "robbed")
	put(n.arrested, "arrested")
	put((n.widowed or 0) + (n.lost_child or 0) + (n.lost_parent or 0), "dead")
	put(n.protest, "protest")
	if #parts < 3 then return end
	return parts
end
function life_line(parts, year, n, words)
	local some = {}
	for i = 1, Min(#parts, 4) do some[i] = parts[1 + (n + i) % #parts] end
	return SAY.since(year) .. joined(some) .. ". " .. (fill(nth_of(YEAR.close_life, n / 7), words) or "")
end

-- everything the diary makes true of a person: past(topic, weight, words, label)
-- (a label may hold the same words in braces as the line)
function remember(c, st, keep)
	local function past(topic, weight, words, label) keep(topic, weight, words, label and put_label(label)) end
	local D = keeping() and diary()
	local p = D and D.P[c]
	if not p then return end
	local m = month_now()
	local n, t, r, had_again = p.n or {}, p.t or {}, p.r or {}, p.got or {}
	local free = not (c.prison or c.arrested or c.inside_labor_camp)	-- in prison nobody goes out for supper or to church
	local function run(need) local x = r[need] return x and x[1] or 0, x and span(m - x[2]) end
	local function ago(k) return t[k] and m - t[k] or 100000 end
	local function on(need, least, topic, weight, label)
		local k, since = run(need)
		if free and k >= least then keep(topic, weight + Min(k * 4, 24), { times = times(k), count = number(k), nth = nth(k), ago = since }, put_label(label) and put_label(label) .. (put_label(", {times} in a row") or "")) end
	end
	local function again(need, least, topic, weight, label)
		local x = had_again[need]
		if free and x and x[1] >= least and m - x[3] <= 5 then past(topic, weight, { count = number(x[1]), times = times(x[1]), ago = span(Max(1, x[3] - x[2])) }, label) end
	end
	local adult = st.band == "adult"
	local name_of = text_of

	------------------------------------------------------------ the young
	if not adult then
		on("Food", 2, "c_hungry_again", 24, "Nothing to eat")
		if (p.moves or 0) >= 2 then past("c_moved", 10, { times = times(p.moves), nth = p.new and nth(p.moves + 1) or nil }, "Moved") end
		local dead = p.par
		if dead then
			past("c_lost_parent", m - dead[2] < 24 and 45 or 16, { parent = dead[3] == "Female" and SAY.mama or dead[3] == "Male" and SAY.papa or nil,
				ago = m > dead[2] and span(m - dead[2]) or nil }, "Lost a parent")
		end
		if st.school and p.sc then
			local long = m - (p.scm or p.b)
			if long >= 24 then past("c_school_years", 10, { ago = p.scm and span(long) or nil }, "Same school") end
			local mate = mate_of(D, c, p.sc.customers, "scm", p.scm or p.b, 6, mix(st.seed, m / 6), {})
			if mate then past("c_mate", 16, { mate = mate }, false) end
		end
		do	-- a mother or father who is always on the road
			local a = living(c.parent) and c.parent or nil
			local b = a and living(a.spouse) and a.spouse or nil
			local x, y = a and time_on_road(a) or 0, b and time_on_road(b) or 0
			local who = Max(x, y) >= LONG_ROAD and (x >= y and a or b)
			if who then past("c_road", 16, { parent = who.gender == "Female" and SAY.mama or SAY.papa }, "A parent always on the road") end
		end
		if (p.up or 0) >= 1 and p.y and p.y2 and p.y - p.y2 >= 8 then past("c_years_up", 12, {}, "Better than last year") end
		if (p.down or 0) >= 1 and p.y and p.y2 and p.y2 - p.y >= 8 then past("c_years_down", 14, {}, "Worse than last year") end
		return
	end

	------------------------------------------------------------ the same thing again and again, and the end of it
	on("Food", 2, "h_hungry", 40, "Nothing to eat")
	on("Fun", 2, "h_shut_fun", 14, "Nowhere to go")
	on("Faith", 2, "h_shut_faith", 12, "No church")
	on("Health", 2, "h_shut_care", 24, "No doctor")
	on("Lux", 3, "h_shut_lux", 6, "No small luxuries")
	if not p.w and c:IsKindOf("Unemployed") then on("Work", 3, "h_nowork_run", 24, "Asked for work") end
	again("Food", 2, "h_fed_again", 45, "Food again")
	again("Fun", 2, "h_fun_again", 24, "Fun again")
	again("Faith", 2, "h_faith_again", 20, "Church again")
	again("Health", 2, "h_care_again", 34, "A doctor at last")
	again("Lux", 3, "h_lux_again", 12, "A small luxury at last")
	if p.w then again("Work", 3, "h_work_again", 40, "Work at last") end

	if (n.robbed or 0) >= 2 then
		past("h_robbed2", ago("robbed") < 24 and 34 or 14, { times = times(n.robbed), nth = nth(n.robbed) }, "Robbed {times}")
	elseif n.robbed and ago("robbed") >= 12 then
		past("h_robbed_since", ago("robbed") < 60 and 14 or 6, { ago = span(ago("robbed")) }, "Robbed once")
	end
	if (n.fired or 0) >= 2 then past("h_fired2", ago("fired") < 24 and 28 or 10, { times = times(n.fired), nth = nth(n.fired) }, "Fired {times}") end
	if (n.arrested or 0) >= 2 then
		past("h_arrested2", ago("arrested") < 24 and 34 or 16, { times = times(n.arrested), nth = nth(n.arrested) }, "Arrested {times}")
	end
	if not free then
		if p.jail and not (alive(c.prison) and c.prison:IsKindOf("LaborCamp")) then	-- (the lines are about a cell)
			local long = type(p.jail) == "number" and m - p.jail or nil
			if not long or long >= 2 then past("h_inside", 60, { ago = long and span(long) or nil }, long and "In prison: {ago}" or "In prison") end
			if c:IsKindOf("Criminal") then past("h_inside_nowork", 60, {}, "Before prison") end
		end
	elseif p.out and m > p.out then
		past("h_free_since", m - p.out < 24 and 40 or 16, { ago = span(m - p.out) }, "Out of prison")
		if not p.w and not c.is_retiree then past("h_free_nowork", 40, { ago = span(m - p.out) }, "Out of prison, no work") end
	end
	if (n.protest or 0) >= 2 then past("h_protest2", ago("protest") < 24 and 18 or 8, { times = times(n.protest), nth = nth(n.protest) }, "Protested {times}") end
	if (n.speech or 0) >= 2 then past("h_speech2", ago("speech") < 24 and 12 or 5, { times = times(n.speech), nth = nth(n.speech), count = number(n.speech) }, "Heard {count} speeches") end

	------------------------------------------------------------ work and pay
	local cuts, raises = run("cut"), run("raise")
	if p.w and cuts >= 2 and ago("cut") < 36 then past("h_cut2", 24, { times = times(cuts), nth = nth(cuts) }, "Pay cut {times}") end
	if p.w and raises >= 2 and ago("raise") < 36 then past("h_raise2", 16, { times = times(raises) }, "Raised {times}") end
	if (p.jobs or 0) >= 3 then past("h_jobs", 12, { count = p.new and number(p.jobs) or nil, nth = p.new and nth(p.jobs) or nil }, "Changed jobs") end
	if p.w then
		local long = m - (p.wm or p.b)
		local ago_text = p.wm and span(long) or nil
		if long >= 96 then past("h_job_long", 14, { ago = ago_text }, ago_text and "Same job: {ago}" or "Same job")
		elseif long >= 36 then past("h_job_years", 11, { ago = ago_text }, ago_text and "Same job: {ago}" or "Same job") end
		if p.wm and long >= 48 and type(p.wp) == "number" and type(c.salary) == "number" and c.salary <= p.wp then
			past("h_no_raise", 12, { ago = ago_text }, "No raise in {ago}")
		end
		if long >= 24 then
			local mate, both = mate_of(D, c, p.w.workers, "wm", p.wm or p.b, 24, mix(st.seed, m / 6), {})
			if mate then past("h_beside", 13, { mate = mate, ago = p.wm and both or nil }, false) end
		end
	elseif p.old and p.old[2] >= 36 then
		past("h_old_job", 20, { oldwork = name_of(p.old[1]), ago = span(p.old[2]) }, "Used to work")
	end

	------------------------------------------------------------ the road: the more the whole island drives, the more it is spoken of
	if free then
		local mine, all, before = time_on_road(c), island_road(D)
		all = all or 0
		if mine >= LONG_ROAD then
			local hours = SAY.hours(Min((mine * 24 + 5000) / 10000, 18))	-- (stuck for the whole month: nobody would believe 24)
			if c.working_car then	-- the game gives them the car: teamsters, police, builders, firemen, soldiers
				past("h_road_job", 14, { hours = hours }, "Drives for the job, {hours} hours a day")
			else
				past("h_road", 8 + Min(40, all / 50) + Min(20, mine / 200), { hours = hours }, "On the road {hours} hours a day")
			end
		end
		if before and mine >= 400 then	-- (an hour a day)
			if all >= 300 and all * 4 >= before * 5 then past("h_road_more", 14 + Min(30, all / 60), {}, "More time in traffic than last year")
			elseif before >= 300 and all * 4 <= before * 3 then past("h_road_less", 20, {}, "Less time in traffic than last year") end
		end
	end

	------------------------------------------------------------ home and habits
	local shack = p.h and p.h:IsKindOf("Shack")
	if (p.moves or 0) >= 3 then past("h_moved", 12, { times = times(p.moves), nth = p.new and nth(p.moves + 1) or nil }, "Moved {times}") end
	if p.h and not shack and free then
		local long = m - (p.hm or p.b)
		if long >= 60 then past("h_home_years", 9, { ago = p.hm and span(long) or nil }, p.hm and "Same home: {ago}" or "Same home") end
		if long >= 36 then
			local family = {}
			if c.spouse then family[c.spouse] = true end
			if c.parent then family[c.parent] = true end
			local mate, both = mate_of(D, c, p.h.tenants, "hm", p.hm or p.b, 36, mix(st.seed + 1, m / 6), family)
			if mate then past("h_neighbour", 11, { mate = mate, ago = p.hm and both or nil }, false) end
		end
	end
	local function regular(need, least, topic, weight, label)
		local at = p.at and p.at[need]
		if free and at and at[2] >= least and alive(at[1]) then
			local place = shown_name(at[1])
			past(topic, weight, { place = place, count = number(at[2]), times = times(at[2]) }, label)
		end
	end
	regular("Fun", 3, "h_regular_fun", 11, "A regular")
	regular("Food", 4, "h_regular_food", 6, "A regular")
	regular("Faith", 3, "h_regular_faith", 9, "A regular")

	------------------------------------------------------------ the family
	if living(c.spouse) and p.sm and m - p.sm >= 36 then
		past("h_married_years", 14, { ago = span(m - p.sm) }, "Married {ago}")
	end
	if p.late and m > p.late[2] then
		local since = m - p.late[2]
		local words, label = { late = name_of(p.late[1]), ago = span(since) }, "Widowed: {ago}"
		if since < 36 then past("h_widowed", since < 12 and 60 or 34, words, label) else past("h_widowed_long", living(c.spouse) and 5 or 14, words, label) end
	end
	if p.kid and m > p.kid[2] then
		local since = m - p.kid[2]
		past("h_lost_child", since < 24 and 50 or 18, { late = name_of(p.kid[1]), ago = span(since) }, "Lost a child")
	end
	if p.par and m > p.par[2] then
		local since = m - p.par[2]
		past("h_lost_parent", since < 24 and 24 or 8, { late = name_of(p.par[1]), ago = span(since) }, "Lost a parent")
	end
	if n.baby and ago("baby") >= 1 and ago("baby") < 14 then past("h_newborn", 26, { ago = span(ago("baby")) }, "A baby in the house") end
	if p.new and st.foreign and m - p.b >= 12 then
		past("h_arrival", 12, { ago = span(m - p.b) }, "Arrived {ago} ago")
	end

	------------------------------------------------------------ how the years go
	if (p.up or 0) >= 2 then past("h_years_up", 18, { count = number(p.up) }, "Better every year")
	elseif p.up and p.y2 and p.y - p.y2 >= 12 then past("h_turned_up", 20, {}, "Better than last year") end
	if (p.down or 0) >= 2 then past("h_years_down", 24, { count = number(p.down) }, "Worse every year")
	elseif p.down and p.y2 and p.y2 - p.y >= 12 then past("h_turned_down", 24, {}, "Worse than last year") end
	if (p.ny or 0) >= 4 then
		if p.is_best and p.y >= 55 then past("h_best_year", 16, { ago = span(p.ny * 12) }, "Best year so far") end
		if p.is_worst and p.y < 55 then past("h_worst_year", 22, { ago = span(p.ny * 12) }, "Worst year so far") end
	end
	if (p.lo or 0) >= 6 then past("h_low_months", 18 + Min(p.lo, 24), { ago = span(p.lo) }, "Unhappy: {ago}") end
	if (p.hi or 0) >= 18 then past("h_high_months", 12, { ago = span(p.hi) }, "Happy: {ago}") end
	local kind, most = nil, 1
	for topic in pairs(ENGLISH.storm) do
		local list, k = D.isl[topic], 0
		for i = 1, type(list) == "table" and #list or 0 do if list[i] >= p.b then k = k + 1 end end
		if k > most or (k == most and kind and topic < kind) then kind, most = topic, k end
	end
	if kind then past("h_storms", 12, { count = number(most), nth = nth(most), storm = SAY.storm[kind] }, false) end

	local y = year_told(p, m, st)
	if y then
		local all = y.bad + y.good
		st.year = y
		past("h_year", all >= 3 and 44 or 24, { late = p.late and name_of(p.late[1]) or nil }, y.kind == "bad" and "A bad year" or y.kind == "good" and "A good year" or "Quite a year")
	end
	if m - p.b >= 72 then
		local life = life_told(D, p)
		if life then
			local ok, year = pcall(function() return InitialYear + p.b / 12 end)
			st.life = { life, ok and year or nil }
			if ok then past("h_life", 12, {}, false) end
		end
	end
end

-- "for the third time running": the newest line about a thing that keeps happening
function again_line(c, st, id, slot_seed)
	local list = AGAIN[id]
	local D = list and st.band == "adult" and keeping() and diary()
	local p = D and D.P[c]
	local k = p and type(p.a) == "table" and p.a[id]
	if not k then return end
	return pick(list, 1, st.seed + slot_seed + k * 31, { times = times(k), nth = nth(k), count = number(k), she = st.words.she })
end

local log_hooked, find_hooked, road_hooked = false, false, false
function wrap_diary(games_own)
	local unit = rawget(_G, "Unit")
	local log = type(unit) == "table" and rawget(unit, "LogThought")
	if type(log) == "function" and log_hooked ~= unit then
		log_hooked = unit
		log = games_own(log)
		local ours = function(self, id, ...)
			if HEARD[id or false] and self.people_group == "Tropicans" and keeping() then
				local ok, err = pcall(hear, self, id)
				if not ok then fail(err) end
			end
			return log(self, id, ...)
		end
		G.inner[ours] = log
		unit.LogThought = ours
	end
	-- in and out of cars, and the metro (none of these three waits, so nothing of ours ends up in a saved game)
	if type(unit) == "table" and road_hooked ~= unit then
		road_hooked = unit
		local function also(name, what)
			local fn = rawget(unit, name)
			if type(fn) ~= "function" then return end
			fn = games_own(fn)
			local ours = function(self, ...)
				if self:HasMember("people_group") and self.people_group == "Tropicans" and keeping() then	-- (cows and El Presidente come by here too)
					local ok, err = pcall(what, self)
					if not ok then fail(err) end
				end
				return fn(self, ...)
			end
			G.inner[ours] = fn
			unit[name] = ours
		end
		also("OnEnterCar", into_car)
		also("OnExitCar", out_of_car)
		also("ShouldUseMetro", function(c)
			if alive(c.holder) and c.holder:IsKindOf("MetroStation") then sub(page(diary(true), c), "t").metro = month_now() end
		end)
	end
	local citizen = rawget(_G, "Citizen")
	local find = type(citizen) == "table" and rawget(citizen, "FindService")
	if type(find) == "function" and find_hooked ~= citizen then
		find_hooked = citizen
		find = games_own(find)
		local ours = function(self, ...)
			local bld = find(self, ...)
			found[self] = bld or nil
			return bld
		end
		G.inner[ours] = find
		citizen.FindService = ours
	end
end

-- for a test: a person's page, and the diary itself
function T4CitizenPage(c)
	local D = diary()
	return D and D.P[c], D
end
function T4CitizenLook()	-- the monthly look once more
	local D = diary()
	if D and D.m then D.m = D.m - 1 look_at_all() end
end

end

---------------------------------------------------------------------------------------------------
-- everything true of a person

local NEEDS = { "home", "work", "food", "care", "safety" }
local NEED_OF = {	-- the topic that speaks of a need -> the need whose months and numbers go into its line
	home = "home", work = "work", food = "food", care = "care", safety = "safety",
	c_home = "home", c_food = "food", c_care = "care", c_safety = "safety",
	t_home = "home", t_food = "food", t_care = "care",
}
local FACTIONS = { "capitalists", "communists", "intellectuals", "religious", "militarists", "environmentalists",
	"nationalists", "loyalists" }
-- the game's flag, our topic, whether it is the kind people run from, and the most months one can last
local DISASTERS = {
	{ "Hurricane", "hurricane", true, 2 }, { "Tornadoes", "tornado", true, 2 }, { "Tsunami", "tsunami", true, 2 },
	{ "Volcano", "volcano", true, 2 }, { "Earthquake", "earthquake", true, 2 }, { "Drought", "drought", false, 18 },
	{ "OilSpill", "oilspill", false, 18 },
}
-- The game's flag alone is not believed: a save made while the ground shook can keep its flag for ever. A
-- disaster counts when the game was also heard announcing it, in this sitting, not too long ago.
local ANNOUNCED = { Hurricane = "hurricane", Tornado = "tornado", TornadoOutbreak = "tornado", Tsunami = "tsunami",
	Volcano = "volcano", Earthquake = "earthquake", Drought = "drought", OilSpill = "oilspill" }
G.began = G.began or {}	-- our topic -> the game time it was announced
function OnMsg.DisasterStart(kind)
	local topic = ANNOUNCED[kind or false]
	if topic then
		G.began[topic] = GameTime()
		local ok, err = pcall(island_event, topic)
		if not ok then fail(err) end
	end
end
function OnMsg.DisasterEnd(kind)
	local topic = ANNOUNCED[kind or false]
	if topic then G.began[topic] = nil end
end
local EDICTS = {
	{ "Prohibition", "prohibition" }, { "MartialLaw", "martial_law" }, { "BookBBQ", "book_bbq" },
	{ "ContraceptionBan", "contraception_ban" }, { "Conscription", "conscription" }, { "SecretPolice", "secret_police" },
	{ "Wiretapping", "wiretapping" }, { "Inquisition", "inquisition" }, { "FoodforthePeople", "food_for_people" },
	{ "SocialSecurity", "social_security" }, { "LiteracyProgram", "literacy" }, { "MardiGras", "mardi_gras" },
	{ "TaxCut", "tax_cut" }, { "FreeHouses", "free_houses" }, { "PrintMoney", "print_money" },
	{ "NuclearTestingApprovalAct", "nuclear_test" }, { "AntiLitterOrdnance", "anti_litter" },
	{ "SensitivityTraining", "sensitivity" }, { "SameSexMarriages", "same_sex_marriage" }, { "PapalVisit", "papal_visit" },
	{ "NationalDay", "national_day" }, { "PolitEducation", "polit_education" }, { "IdeologyBook", "ideology_book" },
	{ "Amnesty", "amnesty" }, { "AirPollutionStandards", "air_standards" },
}
local EDICT_OF = {}
for i = 1, #EDICTS do EDICT_OF[EDICTS[i][2]] = EDICTS[i][1] end
-- no more than this much weight for all the topics of one kind together, so that five edicts in force, or a
-- long list of small good things, do not crowd out the rest of a life
local CAP = { edict = 16, faction = 10, character = 8, good = 45, self = 60, old = 30 }

if not TOPICS.c_day and MORE_CHILD["wander"] then TOPICS.c_day = MORE_CHILD["wander"] end	-- (a language's own: assemble.py)

-- How a person is treated: "toddler" (to the game: under four), "child" (four to twelve), "teen" (thirteen and
-- still a child to the game), "adult". And their age in years, when it can be told.
local function band_of(c)
	local ok, age = pcall(c.Age, c)
	age = ok and type(age) == "number" and age or nil
	if c.is_toddler then return "toddler", age end
	if c.is_child then return (age and age >= 13) and "teen" or "child", age end
	return "adult", age
end

-- Everything a line may want to know about the person:
--   st.band, st.age       how old (see band_of)
--   st.seed               the same number for the same person
--   st.words              what goes into the braces
--   st.needs              the five needs the person is in, st.need the first of them, st.months / st.many by need
--   st.topics             everything true of the person: { key, weight, kind }
--   st.bad, st.good       the same person's facts as clauses for "but" and "and"
-- (Somebody under arrest or locked up speaks of that and of nothing else: no supper at home, no Sunday walk.)
local CUSTODY = { arrested_now = true, in_prison = true, in_camp = true, h_inside = true, h_inside_nowork = true, h_arrested2 = true }
local function look_at(c)
	local st = { seed = seed_of(c), words = {}, needs = {}, months = {}, many = {}, topics = {}, bad = {}, good = {} }
	st.band, st.age = band_of(c)
	local band, age = st.band, st.age
	local adult, child, teen, toddler = band == "adult", band == "child", band == "teen", band == "toddler"
	local w, T = st.words, st.topics
	w.she = c.gender == "Female" or nil
	local function add(key, weight, kind)
		if TOPICS[key] and weight and weight > 0 then T[#T + 1] = { key = key, w = weight, kind = kind } end
	end
	local function bad(key) if CLAUSES[key] then st.bad[#st.bad + 1] = key end end
	local function good(key) if CLAUSES[key] then st.good[#st.good + 1] = key end end

	-- what the diary knows (see remember): a topic that brings its own words and its own label
	local function past(key, weight, words, label)
		if TOPICS[key] or key == "h_year" or key == "h_life" then
			T[#T + 1] = { key = key, w = weight, words = words, label = label }
		end
	end

	local people = rawget(_G, "g_T4PEOPLE")
	local line = type(people) == "table" and type(people.poor_below) == "number" and people.poor_below or 40
	local hp = type(c.happiness) == "table" and c.happiness or {}
	local function val(h) return type(hp[h]) == "number" and hp[h] or nil end
	local function low(h) local v = val(h) return v ~= nil and v < line end
	local function high(h) local v = val(h) return v ~= nil and v >= 70 end
	local function sore(h) local v = val(h) or line return 20 + (line - v) + (v < 10 and 30 or 0) end	-- how much a low feeling weighs
	local overall
	do
		local ok, v = pcall(c.GetOverallHappiness, c)
		overall = ok and type(v) == "number" and v or nil
	end
	local year, month = year_length(), month_length()

	-- home, work, pay
	local home = alive(c.home) and c.home or nil
	local shack = home and home:IsKindOf("Shack")
	local real_home = home and not shack
	local work = alive(c.workplace) and c.workplace or nil
	local pay = 0
	do
		local ok, v = pcall(c.GetSalary, c)
		if ok and type(v) == "number" then pay = v end
	end
	if pay > 0 then w.pay = pay end
	if adult then w.work = shown_name(work) end
	if real_home then w.home = shown_name(home) end
	if age then w.age = SAY.age and SAY.age(age) or age end

	-- the five needs, as the people page counts them
	local needs = st.needs
	if not real_home then needs[#needs + 1] = "home" end
	if adult and c:IsKindOf("Unemployed") then needs[#needs + 1] = "work" end
	if low("FoodQuality") then needs[#needs + 1] = "food" end
	if low("HealthCare") then needs[#needs + 1] = "care" end
	if low("CrimeSafety") then needs[#needs + 1] = "safety" end
	st.need = needs[1]
	local in_need = {}
	for i = 1, #needs do in_need[needs[i]] = true end
	-- the people page's record of this person, if that file is counting
	local was_helped, back = false, false
	do
		local d = rawget(_G, "g_T4PeopleData")
		local p = SAY == ENGLISH and type(d) == "table" and type(d.P) == "table" and d.P[c]	-- (what is said about that page's records is written in English only)
		if type(p) == "table" then
			for i = 1, #NEEDS do
				local need = NEEDS[i]
				if in_need[need] then
					local since = p[need]
					if type(since) == "number" and type(d.month) == "number" then
						local wait = d.month - since + 1
						if wait >= 2 then st.months[need] = wait end
					end
					if p["was_" .. need] then back = back or need end
					local many = type(d.now) == "table" and d.now[need]
					if type(many) == "number" and many >= 3 then st.many[need] = many end
				elseif p["was_" .. need] then
					was_helped = true
				end
			end
		end
	end
	st.back = back

	-- where they are standing, when they are out of doors
	local here = (not c.holder) and place_of(c) or nil
	local smoke_here = here and (pollution_at(here) or 0) >= 45
	local presidente
	do
		local avatar = rawget(_G, "g_Avatar")
		if here and living(avatar) and not avatar.holder then
			local there = place_of(avatar)
			if there then
				local ok, far = pcall(here.Dist2D, here, there)
				if ok and type(far) == "number" and far <= 6000 then presidente = true end
			end
		end
	end
	local alarm, disasters = false, {}	-- is it the kind people run from; the topics of the ones going on
	do
		local d = rawget(_G, "Disasters")
		local active = type(d) == "table" and type(d.active) == "table" and d.active
		if active then
			local now = GameTime()
			for i = 1, #DISASTERS do
				local d = DISASTERS[i]
				local on = active[d[1]]
				if type(on) == "table" then on = #on > 0 end	-- tornadoes: a list of them
				local began = G.began[d[2]]
				if on and type(began) == "number" and now >= began and now - began <= d[4] * month then
					disasters[#disasters + 1] = d[2]
					if d[3] then alarm = true end
					if adult then add(d[2], 80, "place") end
				end
			end
			-- buildings on fire: the game keeps the list of them
			if type(active.Fires) == "table" and #active.Fires > 0 then
				disasters[#disasters + 1] = "fire"
				if adult then add("fire", 30, "place") end
			end
		end
		local fight = rawget(_G, "g_Conflict")
		if type(fight) == "table" and fight.type ~= "street_riots" then	-- an uprising, a rebel attack, a coup
			disasters[#disasters + 1] = "uprising"
			alarm = true
			if adult then add("uprising", 100, "place") end
		end
	end

	------------------------------------------------------------ the very young
	if not adult then
		-- what a child's line may take for granted: a mother, a father (the game's parent and that parent's
		-- husband or wife), a school
		local parent = living(c.parent) and c.parent or nil
		local other = parent and living(parent.spouse) and parent.spouse or nil
		st.mama = (parent and parent.gender == "Female") or (other and other.gender == "Female") or false
		st.papa = (parent and parent.gender == "Male") or (other and other.gender == "Male") or false
		st.school = (child or teen) and work and true or false
		st.fits = function(text)
			return (st.mama or not tells_of(text, "m")) and (st.papa or not tells_of(text, "p"))
		end
	end
	if toddler then
		add("baby", 30)
		if low("FoodQuality") then add("baby_hungry", 20) end
		if low("HealthCare") then add("baby_sick", 20) end
		if not real_home then add("baby_home", 20) end
		return st
	end

	------------------------------------------------------------ children and teens
	if child or teen then
		local function need_weight(need) return 25 + Min(st.months[need] or 0, 20) end
		add("c_day", teen and 15 or 25)	-- an ordinary day: what a child thinks about when nothing is the matter
		if in_need.home then add(teen and "t_home" or "c_home", need_weight("home"), "need") end
		if in_need.food then add(teen and "t_food" or "c_food", need_weight("food"), "need") end
		if in_need.care then add(teen and "t_care" or "c_care", need_weight("care"), "need") end
		if work then
			w.school = shown_name(work)
			local ok, open = pcall(work.IsWorking, work)
			if ok and open then add(teen and "t_school" or "c_school", 12) end
		elseif child and age and age >= 6 then
			add("c_no_school", 14)
		end
		local parent = living(c.parent) and c.parent or nil
		if parent then
			local pw = alive(parent.workplace) and parent.workplace or nil
			if child then
				if pw and not parent.is_child then
					w.parentwork = shown_name(pw)
					add("c_parent_work", 10)
				elseif parent:IsKindOf("Unemployed") then
					add("c_parent_no_work", 14)
				end
				local kin = 0
				if type(parent.children) == "table" then
					for i = 1, #parent.children do
						if living(parent.children[i]) then kin = kin + 1 end
					end
				end
				if kin > 1 then add("c_siblings", 8) else add("c_only", 6) end
			else
				add("t_family", 10)
			end
		end
		if teen then
			add("stray", 14, "self")
			add("t_future", 14)
			add("t_bored", low("Entertainment") and 20 or 8)
		end
		local pretty = here and (beauty_at(here) or 0) >= 75
		if child then
			if in_need.safety then add("c_safety", 30, "need") end
			if smoke_here then add("c_pollution", 60, "place") end
			if presidente then add("c_presidente", 45, "place") end
			if pretty then add("c_pretty", 20, "place") end
			if alarm then add("c_disaster", 80, "place") end
			if within(c.last_time_family_arrested, 5 * year) then
				add("c_family_arrested", within(c.last_time_family_arrested, year) and 50 or 20)
			end
		else
			-- thirteen and over: what grown people say about a place, less the lines that need a job or a marriage
			if in_need.safety then add("safety", 30, "need") end
			if smoke_here then add("pollution_here", 60, "place") end
			if presidente then
				local respect = val("Respect") or 50
				add(respect >= 60 and "presidente_near_fan" or respect < line and "presidente_near_foe" or "presidente_near", 70, "place")
			end
			if pretty then add("pretty_here", 20, "place") end
			for i = 1, #disasters do add(disasters[i], disasters[i] == "fire" and 30 or 80, "place") end
		end
		if child then
			if high("FoodQuality") then add("c_fed", 10, "good") end
			if real_home and high("Housing") then add("c_good_home", 10, "good") end
			if high("CrimeSafety") then add("c_safe", 8, "good") end
		end
		if overall and overall >= 55 then
			add(teen and "t_content" or "c_content", 20, "good")
		elseif overall and overall < 40 and #needs == 0 then
			add(child and "c_unhappy" or "t_bored", 20)
		end
		remember(c, st, past)
		return st
	end

	------------------------------------------------------------ adults
	local old = age and age >= 60
	local retired = c:IsKindOf("Retiree")
	local spouse = living(c.spouse) and c.spouse or nil
	if spouse then w.spouse = first_name(spouse) end

	add("stray", 26)	-- nothing in particular: not every thought is about something

	-- the five needs
	local heavy = #needs >= 3
	for i = 1, #needs do
		local need = needs[i]
		local months = st.months[need] or 0
		local weight = 50 + Min(months, 40)	-- one need: about one thought in three; it does not grow without end
		if need == "food" and (val("FoodQuality") or line) < 15 then weight = weight * 3 end
		if need == "home" and not home then weight = weight + 15 end
		if heavy then weight = weight * 2 end
		add(need, weight, "need")
		bad("n_" .. need)
	end
	if heavy then add("overwhelmed", 250, "need") end
	if back then add("back", 35, "need") end

	-- what they are unhappy with
	if low("Liberty") then add("liberty", sore("Liberty"), "feeling") bad("n_liberty") end
	if low("Entertainment") then
		local price = door_price("Fun")
		if not price then
			add("fun_none", sore("Entertainment"), "feeling")
		elseif pay < price then
			w.price = price
			add("fun_priced", sore("Entertainment"), "feeling")
		else
			add("fun", sore("Entertainment"), "feeling")
		end
		bad("n_fun")
	end
	if low("Religion") then
		add(door_price("Faith") and "faith" or "faith_none", sore("Religion"), "feeling")
		bad("n_faith")
	end
	if work and low("JobSatisfaction") then add("job", sore("JobSatisfaction"), "feeling") bad("n_job") end
	if real_home and low("Housing") then add("housing", sore("Housing"), "feeling") bad("n_housing") end
	if low("Respect") then add("respect", sore("Respect"), "feeling") bad("n_respect") end
	if low("Cosset") then add("luxury", sore("Cosset") / 2, "feeling") bad("n_luxury") end
	local smoke_home = real_home and (pollution_at(place_of(home)) or 0) >= 45
	local smoke_work = work and (pollution_at(place_of(work)) or 0) >= 45
	local dull = low("Environment")
	if smoke_home then add("pollution_home", 25 + (dull and sore("Environment") or 0), "feeling") bad("n_pollution") end
	if smoke_work then add("pollution_work", 20 + (dull and sore("Environment") or 0), "feeling") end
	if dull and not smoke_home and not smoke_work then add("ugly", sore("Environment"), "feeling") end

	-- where they are standing
	if here then
		local at_own = (smoke_home and c.holder == home) or (smoke_work and c.holder == work)
		if smoke_here and not at_own then add("pollution_here", 70, "place") end
		if (safety_at(here) or 100) < 30 then add("unsafe_here", 40, "place") end
		if (beauty_at(here) or 0) >= 75 then add("pretty_here", 20, "place") end
		if presidente then
			local respect = val("Respect") or 50
			add(respect >= 60 and "presidente_near_fan" or respect < line and "presidente_near_foe" or "presidente_near", 70, "place")
		end
	end

	-- what has happened to them
	local jailed = c.prison or c.inside_labor_camp or c.arrested
	if jailed then	-- (the game marks a person as arrested until they are through the gate)
		if c.arrested and not c.inside_labor_camp then add("arrested_now", 220, "record")
		elseif c.inside_labor_camp or alive(c.prison) and c.prison:IsKindOf("LaborCamp") then add("in_camp", 220, "record")
		else add("in_prison", 220, "record") end
	end
	if not jailed and c:IsKindOf("Criminal") then add("crime_work", 90, "record") end	-- a line of work like another
	if within(c.fired_time, 6 * month) then add("fired_recently", 50, "record") end
	if within(c.evicted_time, 6 * month) then add("evicted_recently", 50, "record") end
	if not jailed and within(c.last_time_arrested, 5 * year) then
		add("arrested_before", within(c.last_time_arrested, year) and 50 or 20, "record")
	end
	if within(c.last_time_family_arrested, 5 * year) then
		add("family_arrested", within(c.last_time_family_arrested, year) and 40 or 15, "record")
	end
	if within(c.last_time_family_killed, 5 * year) then
		add("family_killed", within(c.last_time_family_killed, year) and 120 or 40, "record")
	elseif within(c.near_kill, 3 * year) then
		add("saw_killing", within(c.near_kill, year) and 55 or 25, "record")
	end
	if within(c.last_time_bribed, 3 * year) or within(c.last_time_bribed_during_strike, 3 * year) then add("bribed", 20, "record") end
	if within(c.last_time_family_bribed, 3 * year) then add("family_bribed", 12, "record") end
	if within(c.last_time_given_medal, 3 * year) then add("medal", 20, "record") end
	if c.heretic or within(c.last_time_family_heretic, 5 * year) then add("heretic", 30, "record") end
	if within(c.protest_time, year) then add("protested", 20, "record") end
	if within(c.last_time_at_movies, year) then add("movies", 10, "record") end
	if within(c.speech_time, 3 * month) then add("speech", 30, "record") end
	if c.positive_vote then add("voted_for", 8, "record") end

	-- the laws in force
	do
		local on = rawget(_G, "ActiveEdicts")
		if type(on) == "table" then
			for i = 1, #EDICTS do
				if on[EDICTS[i][1]] then add(EDICTS[i][2], 10, "edict") end
			end
		end
	end
	local pension = type(rawget(_G, "ActiveEdicts")) == "table" and ActiveEdicts.SocialSecurity

	-- money and home
	local avg = average_pay()
	local pay_low = work and pay > 0 and avg > 0 and pay * 100 < avg * 65
	local pay_high = work and pay > 0 and avg > 0 and pay * 100 > avg * 150
	if pay_low then add("pay_low", 16, "self") bad("n_pay") end
	if pay_high then add("pay_high", 10, "good") good("p_pay") end
	if work and pay > 0 and not pay_low and not pay_high then add("raise_hope", 6, "self") end
	local rent = home and type(home.rent) == "number" and home.rent or 0
	if real_home and rent > 0 and pay > 0 and not (type(rawget(_G, "ActiveEdicts")) == "table" and ActiveEdicts.FreeHouses) then
		w.rent = rent
		if rent * 10 >= pay * 3 then add("rent_heavy", 14, "self") bad("n_rent") end
	end
	-- on the road and under it
	local road, rides = time_on_road(c)
	if alive(c.car) and not jailed then
		if c.car.speed ~= 0 then add("road_driving", 40, "place")
		elseif in_a_line(c.car) then	-- (a car that merely stops at a corner is not stuck in traffic)
			add("road_now", 110, "place")
			if has_metro() then add("road_metro", 30, "place") end
		end
	elseif alive(c.holder) and c.holder:IsKindOf("MetroStation") then add("metro_now", 60, "place")
	elseif rides then add("metro", 14, "good") end
	if rides then good("p_metro") end
	if road >= 1250 and not c.working_car then bad("n_road") end
	if real_home and work and road < 400 and not c.car then	-- (the lines about a long way to work are about walking it)
		local a, b = place_of(home), place_of(work)
		if a and b then
			local ok, far = pcall(a.Dist2D, a, b)
			if ok and type(far) == "number" then
				if far >= 20000 then add("commute_far", 12, "self") bad("n_far")
				elseif far <= 4000 then add("commute_near", 5, "self") good("p_near") end
			end
		end
	end

	-- family
	local kids, grown, grown_working, widowed = 0, 0, false, false	-- kids: the ones still children
	if type(c.thoughts) == "table" then
		for i = 1, (type(c.MaxThoughtsLog) == "number" and c.MaxThoughtsLog or 8) do
			if c.thoughts[i] == "spouse death" then widowed = true end
		end
	end
	if type(c.children) == "table" then
		for i = 1, #c.children do
			local k = c.children[i]
			if living(k) then
				if k.is_child or k.is_toddler then
					kids = kids + 1
				else
					grown = grown + 1
					if alive(k.workplace) then grown_working = true end
				end
			end
		end
	end
	if spouse then
		add("married", 10, "self")
		if w.spouse then good("p_spouse") end
		if age and age >= 50 and w.spouse then add("long_married", 10, "good") end
	elseif age and age >= 30 and kids + grown == 0 and not widowed then
		-- as far as the game can tell, never married: nobody of theirs has died lately and they have no children
		add("single", 8, "self")
		bad("n_alone")
	end
	if kids >= 2 then w.kids = kids add("kids", 10, "self") elseif kids == 1 then add("one_kid", 8, "self") end
	if kids >= 2 then good("p_kids") elseif kids == 1 then good("p_kid") end
	if grown_working then add("proud_parent", 8, "good") end
	if c.is_pregnant then add("pregnant", 30, "self") end

	-- age and standing
	if age and age >= 18 and age <= 24 then add("young_adult", 8, "self") end
	if c:IsKindOf("Student") then add("student", 14, "self") end
	local schooling = c.education
	if (schooling == "None" or not schooling) and age and age >= 18 and not c:IsKindOf("Student") then add("no_schooling", 8, "self") end	-- (a student is getting some)
	if schooling == "College" then add("educated", 8, "self") end
	if work and schooling and schooling ~= "None" and mix(st.seed, 131) % 300 == 0 then add("clerk", 14, "self") end
	local origin = c.origin
	local nations = rawget(_G, "Nations")
	if type(origin) == "string" and origin ~= "Tropico" and type(nations) == "table" and nations[origin] then
		w.country = SAY.country(origin)
		st.foreign = true
		add("immigrant", 10, "self")
		if overall and overall >= 60 then add("new_citizen", 10, "good") end
	end
	if retired then
		add(pension and "retired" or "retired_poor", pension and 14 or 20, "self")
		if pension then good("p_pension") end
	end
	if old then
		add("old", 14, "old")
		if not st.foreign then add("old_memories", 8, "old") end	-- they speak of the island long ago
		add("old_young", 6, "old")
		if not spouse then add("old_alone", 10, "old") end
		if work and not retired then add("old_working", 12, "old") end
		if high("HealthCare") then add("healthy_old", 10, "good") end
		bad("n_old")
	end

	-- character: the game's three numbers, each from 0 to 5
	local function trait(v, top, bottom)
		if type(v) ~= "number" then return end
		if v >= 5 then add(top, 6, "character") elseif v <= 0 then add(bottom, 6, "character") end
	end
	trait(c.intelligence, "smart", "dim")
	trait(c.courage, "brave", "timid")
	trait(c.leadership, "leader", "follower")

	-- politics
	if type(c.factions) == "table" then
		for i = 1, #FACTIONS do
			local level = c.factions[FACTIONS[i]]
			if level then add("f_" .. FACTIONS[i], 4 + (type(level) == "number" and level or 0) * 2, "faction") end
		end
	end

	-- what is going well
	if real_home then
		if high("Housing") then add("good_home", 10, "good") good("p_home")
		elseif #needs > 0 then good("p_roof") end
	end
	if work then
		if high("JobSatisfaction") then add("likes_job", 10, "good") good("p_job")
		else
			add("has_work", 5, "good")
			if #needs > 0 then good("p_work") end
		end
	end
	if high("FoodQuality") then add("well_fed", 10, "good") good("p_food") end
	if high("HealthCare") then add("good_doctor", 10, "good") good("p_care") end
	if high("CrimeSafety") then add("feels_safe", 10, "good") good("p_safety") end
	if high("Liberty") then add("free", 10, "good") good("p_liberty") end
	if high("Entertainment") then add("good_fun", 10, "good") good("p_fun") end
	if high("Religion") then add("devout", 10, "good") good("p_faith") end
	if high("Environment") then add("nice_place", 10, "good") good("p_place") end
	if (val("Respect") or 0) >= 70 then add("fan", 10, "good") good("p_respect") end
	if was_helped and #needs == 0 then add("helped", 25, "good") good("p_helped") end
	local have, gone = island_foods()
	if #have >= 1 and not in_need.food then
		w.food = SAY.food[have[1 + mix(st.seed, 3) % #have]]
		good("p_kind")
		if #have >= 5 then add("food_kinds", 8, "good") end
	end
	if #gone >= 1 then
		local kind = gone[1 + mix(st.seed, 5) % #gone]
		w.gone = SAY.gone and SAY.gone[kind] or SAY.food[kind]
		bad("n_gone")
	end
	if overall then
		if overall >= 60 then add("content", 18, "good")
		elseif overall < 35 and #needs == 0 then add("miserable", 25, "feeling") end
	end

	remember(c, st, past)
	if jailed then
		local n = 0
		for i = 1, #T do
			if CUSTODY[T[i].key] then n = n + 1 T[n] = T[i] end
		end
		for i = #T, n + 1, -1 do T[i] = nil end
		return st
	end

	-- one thing weighed against another
	if #st.bad >= 1 and #st.good >= 1 and CLAUSES.but_closers then T[#T + 1] = { key = "but", w = 30, kind = "pair" } end
	if #st.good >= 2 and CLAUSES.and_closers then T[#T + 1] = { key = "and", w = 22, kind = "pair" } end
	return st
end

-- one topic out of everything true of the person (see "chance"); `turn` is the season and the click
local function draw_topic(st, turn)
	local T = st.topics
	if #T == 0 then return end
	local sums = {}
	local past, pasts, rest = 0, 0, 0
	for i = 1, #T do
		local kind = T[i].kind
		if kind and CAP[kind] then sums[kind] = (sums[kind] or 0) + T[i].w end
		if T[i].words then past, pasts = past + T[i].w, pasts + 1 end
	end
	for kind, sum in pairs(sums) do rest = rest + Min(sum, CAP[kind]) end
	for i = 1, #T do if not T[i].words and not CAP[T[i].kind or false] then rest = rest + T[i].w end end
	-- What the diary knows gets a share that grows with how much there is: one thing to tell is about one click in
	-- seven, five or more are one in three, and never much more than that.
	local share = Min(Max(past, rest * (Min(pasts, 5) + 1) / 12), Max(20, rest * 6 / 10))
	local best, at
	for i = 1, #T do
		local t = T[i]
		local weight = t.w
		local cap = t.kind and CAP[t.kind]
		if t.words then weight = Max(1, MulDivRound(weight, share, past))
		elseif cap and sums[t.kind] > cap then weight = Max(1, MulDivRound(weight, cap, sums[t.kind])) end
		t.said = weight
		local wait = RACE[race_place(turn, key_number(t.key))] * 1000 / weight
		if not best or wait < best then best, at = wait, i end
	end
	return T[at].key, T[at]
end

-- A complaint goes best with a comfort of the same kind: "The job is far, but the pay is good."
local GOES_WITH = {
	n_far = { "p_pay", "p_job", "p_metro" }, n_road = { "p_pay", "p_job", "p_home", "p_spouse" }, n_pay = { "p_job", "p_near" }, n_job = { "p_pay", "p_near" },
	n_rent = { "p_home", "p_place", "p_safety" }, n_gone = { "p_kind" }, n_housing = { "p_place", "p_safety", "p_near" },
	n_pollution = { "p_home", "p_near", "p_pay" }, n_home = { "p_work", "p_job", "p_pay" },
	n_work = { "p_home", "p_roof", "p_spouse" }, n_old = { "p_pension", "p_kids", "p_kid", "p_spouse", "p_care" },
	n_alone = { "p_job", "p_home" }, n_fun = { "p_pay", "p_safety" }, n_luxury = { "p_pay", "p_food" },
	n_liberty = { "p_safety" }, n_respect = { "p_liberty" }, n_safety = { "p_home", "p_pay" },
	n_care = { "p_food" }, n_food = { "p_care" }, n_faith = { "p_fun" },
}
-- two comforts that say the same thing twice
local SAME_THING = { p_work = { p_pay = true, p_near = true, p_job = true }, p_home = { p_roof = true } }
local function same_thing(a, b)
	return a == b or (SAME_THING[a] and SAME_THING[a][b]) or (SAME_THING[b] and SAME_THING[b][a]) or false
end

-- "The job is far, but the pay is good." / "The pay is good and the street is quiet."
local function pair_line(st, kind, n)
	local words = st.words
	local function clause(key, k)
		local list = CLAUSES[key]
		return list and pick(list, 1, k, words)
	end
	local text
	if kind == "but" then
		local a, b = st.bad[1 + n % #st.bad], st.good[1 + (n / 7) % #st.good]
		-- three times in four, a pair that belongs together, when the person has one
		if (n / 5) % 4 ~= 0 then
			if not st.matched then
				local has, list = {}, {}
				for i = 1, #st.good do has[st.good[i]] = true end
				for i = 1, #st.bad do
					local with = GOES_WITH[st.bad[i]]
					for j = 1, with and #with or 0 do
						if has[with[j]] then list[#list + 1] = { st.bad[i], with[j] } end
					end
				end
				st.matched = list
			end
			if #st.matched > 0 then
				local m = st.matched[1 + (n / 19) % #st.matched]
				a, b = m[1], m[2]
			end
		end
		-- what the island has stopped growing goes with what it still grows
		if a == "n_gone" and CLAUSES.p_kind and words.food then b = "p_kind" end
		local first, second = clause(a, n / 13), clause(b, n / 29)
		if not first or not second then return end
		text = capital(first) .. ((n / 3) % 2 == 0 and SAY.but or SAY.but_least or SAY.but) .. second .. "."
		if (n / 11) % 3 == 0 then text = text .. " " .. (fill(nth_of(CLAUSES.but_closers, n / 17), words) or "") end
	else
		local count = #st.good
		local i = n % count
		local j = (i + 1 + (n / 7) % (count - 1)) % count
		for try = 1, count do	-- not the same thing twice ("I have a job and I like my job")
			if not same_thing(st.good[1 + i], st.good[1 + j]) then break end
			j = (j + 1) % count
		end
		if same_thing(st.good[1 + i], st.good[1 + j]) then return end
		local first, second = clause(st.good[1 + i], n / 13), clause(st.good[1 + j], n / 29)
		if not first or not second then return end
		text = capital(first) .. SAY.both .. (SAY.both_apart and capital(second) or second) .. "."
		if (n / 11) % 3 == 0 then text = text .. " " .. (fill(nth_of(CLAUSES.and_closers, n / 17), words) or "") end
	end
	return text
end

-- the line on the person's mind: one topic, by chance, out of everything true of them
local function mind_line(c, st, turn)
	local topic, entry = draw_topic(st, turn)
	st.topic = topic
	if not topic then return end
	local words = st.words
	local n = mix(turn, 77)
	if entry.words then	-- from the diary: its words go over the person's own
		words = setmetatable(entry.words, { __index = st.words })
		local text
		if topic == "h_year" then text = year_line(st.year, words, n)
		elseif topic == "h_life" then text = life_line(st.life[1], st.life[2], n, words)
		else text = pick(TOPICS[topic], 1, n, words, st.fits) end
		if not text then return end
		local label = entry.label and fill(entry.label, words)
		return (label and "(" .. label .. ") " or "") .. capital(text)
	end
	if topic == "but" or topic == "and" then return pair_line(st, topic, n) end
	local need = NEED_OF[topic] or (topic == "back" and st.back) or nil
	words.months, words.many = nil, nil
	if need then
		words.months = st.months[need] and months_text(st.months[need]) or nil
		words.many = st.many[need]
	end
	local fits = st.fits
	if st.band == "teen" and string.sub(topic, 1, 2) ~= "t_" and string.sub(topic, 1, 2) ~= "c_" then
		fits = function(text)
			return not tells_of(text, "g") and st.fits(text)
		end
	end
	local text = pick(TOPICS[topic], 1, n, words, fits)
	if not text and st.band == "toddler" then text = pick(TOPICS[topic], 1, n, words) end
	if not text then return end
	local label = LABELS[topic]
	if EDICT_OF[topic] then label = shown_name(rawget(_G, "Edict" .. EDICT_OF[topic])) or label end	-- the game's own name for it
	if not label then return text end
	if topic == "back" and LABELS[st.back] then label = label .. ", " .. small(LABELS[st.back]) end
	if need and words.months then label = label .. ": " .. words.months end
	return "(" .. label .. ") " .. text
end

---------------------------------------------------------------------------------------------------
-- the thought the panel asks for

-- the last person looked at, so that the eight lines of one panel are written from one look
local seen_who, seen_when, seen_roll, seen = false, false, false, false

local labels = {}	-- id -> the "(Label) " the game puts in front of its own text for it, or ""
local function label_of(id)
	local label = labels[id]
	if label then return label end
	label = ""
	local own = EventToText[id]
	if type(own) == "table" then own = own[1] end
	if type(own) == "string" then
		local ok, text = pcall(Translatef, own)
		if ok and type(text) == "string" then
			local found = string.match(text, "^(%b())")
			if found then label = found .. " " end
		end
	end
	labels[id] = label
	return label
end

-- "going to work" is said by the job: the lines of the person's own trade, then the ones anybody can say
local work_lines = {}
function forget_words() work_lines, seen_who = {}, false end
local function lines_for(c, id)
	if id == "going to work" then
		for i = 1, #GOING_TO_WORK do
			local class = GOING_TO_WORK[i][1]
			if c:IsKindOf(class) then
				local list = work_lines[class]
				if not list then
					list = {}
					for j = 2, #GOING_TO_WORK[i] do list[#list + 1] = GOING_TO_WORK[i][j] end
					local all = MORE[id] or {}
					for j = 1, #all do list[#list + 1] = all[j] end
					work_lines[class] = list
				end
				return list
			end
		end
	end
	return MORE[id]
end

local function turn_of(st)
	local span = month_length() * Max(1, type(G.mind_months) == "number" and G.mind_months or 3)
	local season = (GameTime() + st.seed % span) / span
	return mix(mix(st.seed, season), G.roll or 0)
end

local function state_of(c)
	local now = GameTime()
	if seen_who ~= c or seen_when ~= now or seen_roll ~= G.roll then
		local st = look_at(c)
		st.line = G.on_my_mind and mind_line(c, st, turn_of(st)) or false
		seen_who, seen_when, seen_roll, seen = c, now, G.roll, st
	end
	return seen
end

-- one of the game's own texts for an id, or one of ours, by number
local function one_of(c, index, id, slot, seed, list, only_ours, words, game, fits)
	local own = EventToText[id]
	local n_own = only_ours and 0 or (type(own) == "table" and #own or (own and 1 or 0))
	local n_ours = list and #list or 0
	if n_ours == 0 or n_own + n_ours < 2 then return game(c, index) end
	local n = (seed + slot * 7919) % (n_own + n_ours)
	if n < n_own then
		local text = type(own) == "table" and own[n + 1] or own
		if type(text) ~= "string" then return game(c, index) end
		return Translatef(text)
	end
	local text = pick(list, 1, n - n_own, words, fits)
	if not text then return game(c, index) end
	return text, true
end

local function slot_of(c, index)
	local log, max = c.thoughts, c.MaxThoughtsLog
	if type(log) ~= "table" or type(max) ~= "number" or index > max then return end
	local slot = 1 + (max + c.thoughts_index - index) % max
	return slot, log[slot]
end

-- where the log would only say that somebody went to eat or to bed, now and then (one time in five) it is a line about
-- nothing at all instead: "I saw a bug today." A child's only when going to bed or to play.
local IDLE = { ["going to rest"] = true, ["going to satisfy need: Food"] = true, ["going to satisfy need: Fun"] = true,
	["going to satisfy need: Faith"] = true }
local IDLE_CHILD = { ["going to rest"] = true, ["going to satisfy need: Fun"] = true }

local function thought(c, index, game)
	if G.test_fail then return G.test_fail.made_to_fail.on_purpose end	-- only a test sets this (true: a real error)
	local st = state_of(c)
	if st.line then
		if index == 1 then return st.line end
		index = index - 1
	end
	local slot, id = slot_of(c, index)
	if not id then return end
	if st.band == "toddler" then
		-- whatever the game logged for somebody under four (it logs which party they support), a toddler says
		-- what a toddler says
		local list = TOPICS.baby
		if not list then return game(c, index) end
		return pick(list, 1, st.seed + slot, st.words, st.fits) or pick(list, 1, st.seed + slot, st.words)
	end
	local idle, list = st.band == "child" and IDLE_CHILD or IDLE, nil
	if st.band == "child" then list = MORE_CHILD.wander else list = TOPICS.stray end
	if list and idle[id] then
		local n = mix(st.seed, slot * 37 + 5)
		if n % 5 == 0 then
			local text = pick(list, 1, n / 5, st.words, st.fits)
			if text and text ~= st.line then return text end
		end
	end
	if st.band ~= "adult" then
		-- a child says what was written for a child (the game's own lines were written for grown people); a child
		-- of thirteen or more says either, where the game's line can be a young person's
		local kid = MORE_CHILD[id]
		if not kid then return game(c, index) end
		local fits = st.fits
		if not st.school and id ~= "high school: study" then
			fits = function(text)
				return not tells_of(text, "s") and st.fits(text)
			end
		end
		local text, ours = one_of(c, index, id, slot, st.seed, kid, CHILD_ONLY[id] or st.band == "child", st.words, game, fits)
		if ours then text = label_of(id) .. text end
		if text == st.line then return game(c, index) end	-- never the same words twice in one panel
		return text
	end
	-- the newest line about something that keeps happening says so
	st.again = st.again or {}
	if st.again[id] == nil then st.again[id] = slot end
	if st.again[id] == slot then
		local text = again_line(c, st, id, slot)
		if text then return label_of(id) .. capital(text) end
	end
	local text, ours = one_of(c, index, id, slot, st.seed, lines_for(c, id), false, st.words, game)
	if not ours then return text end
	-- a few words more on the newest line about going somewhere, for one person in two
	if st.tail_slot == nil then
		st.tail_slot = false
		for i = 1, c.MaxThoughtsLog do
			local s, other = slot_of(c, i)
			if s and TAIL_IDS[other or false] then st.tail_slot = s break end
		end
	end
	if slot == st.tail_slot and (st.seed + slot) % 2 == 0 then
		local tails = TAILS[st.need or (st.topic == "content" and "content") or ""]
		if tails and not (st.need == "food" and id == "going to satisfy need: Food") then
			text = text .. " " .. (fill(nth_of(tails, st.seed + slot * 13), st.words) or "")
		end
	end
	return label_of(id) .. text
end

-- a tourist: more ways to say what the game logs, and nothing else
local function tourist_thought(c, index, game)
	local slot, id = slot_of(c, index)
	if not id then return end
	local list = MORE_TOURIST[id]
	if not list then return game(c, index) end
	local text, ours = one_of(c, index, id, slot, seed_of(c), list, false, { she = c.gender == "Female" or nil }, game)
	if ours then return label_of(id) .. text end
	return text
end

local unit_hooked, panel_hooked = false, false
local function games_own(fn)
	local hops = 0
	while G.inner[fn] and hops < 20 do fn, hops = G.inner[fn], hops + 1 end
	return fn
end
local function wrap_thoughts()
	local unit = rawget(_G, "Unit")
	local get = type(unit) == "table" and rawget(unit, "GetThought")
	if type(get) == "function" and unit_hooked ~= unit then
		unit_hooked = unit
		get = games_own(get)
		local ours = function(self, index, ...)
			if G.thoughts and not G.stopped and speaks() and type(index) == "number" and rawget(_G, "EventToText") then
				local group = self.people_group
				local say = group == "Tropicans" and thought or (group == "Tourists" and G.tourists) and tourist_thought
				if say then
					local ok, text = pcall(say, self, index, get)
					if ok then return text end
					fail(text)
				end
			end
			return get(self, index, ...)
		end
		G.inner[ours] = get
		unit.GetThought = ours
	end
	-- every click on a person is a new draw of what is on their mind
	local panel = rawget(_G, "InfoPanelThoughts")
	local set = type(panel) == "table" and rawget(panel, "SetObject")
	if type(set) == "function" and panel_hooked ~= panel then
		panel_hooked = panel
		set = games_own(set)
		local ours = function(self, ...)
			G.roll = ((G.roll or 0) + 1) % 1000000
			return set(self, ...)
		end
		G.inner[ours] = set
		panel.SetObject = ours
	end
end

---------------------------------------------------------------------------------------------------
-- for a test

-- what the panel would show for a person (newest first), and what the game alone would show
function T4CitizenThoughts(c)
	local unit = rawget(_G, "Unit")
	local get = games_own(unit.GetThought)
	local ours, games = {}, {}
	for i = 1, c.MaxThoughtsLog + 1 do
		local text = c:GetThought(i)
		if not text then break end
		ours[#ours + 1] = text
	end
	for i = 1, c.MaxThoughtsLog do
		local text = get(c, i)
		if not text then break end
		games[#games + 1] = text
	end
	return ours, games
end
-- the line on a person's mind right now (nothing when there is none), the topic it comes from, their first need
-- and how old they are treated as
function T4CitizenMind(c)
	local st = look_at(c)
	local text = mind_line(c, st, turn_of(st))
	return text, st.topic, st.need, st.band
end
-- everything true of a person right now: { key, w (its weight), said (its weight after the caps), kind }
function T4CitizenTopics(c)
	local st = look_at(c)
	draw_topic(st, turn_of(st))
	return st.topics, st
end
-- every line a person could say about one topic right now (filled in), and its label
function T4CitizenSay(c, topic)
	local st, out = look_at(c), {}
	local words = st.words
	local need = NEED_OF[topic] or (topic == "back" and st.back) or nil
	if need then
		words.months = st.months[need] and months_text(st.months[need]) or nil
		words.many = st.many[need]
	end
	if topic == "but" or topic == "and" then
		if (topic == "but" and #st.bad >= 1 and #st.good >= 1) or (topic == "and" and #st.good >= 2) then
			for n = 0, 39 do out[#out + 1] = pair_line(st, topic, mix(n, 5)) or "[not said]" end
		end
		return out
	end
	for i = 1, #st.topics do	-- a topic from the diary: with the words it brings
		local entry = st.topics[i]
		if entry.key == topic and entry.words then
			local with, list = setmetatable(entry.words, { __index = words }), TOPICS[topic] or {}
			if topic == "h_year" then for n = 0, 9 do out[#out + 1] = year_line(st.year, with, mix(n, 5)) end
			elseif topic == "h_life" then for n = 0, 5 do out[#out + 1] = life_line(st.life[1], st.life[2], mix(n, 5), with) end end
			for k = 1, #list do
				local text = fill(list[k], with)
				out[#out + 1] = text and capital(text) or ("[not said: " .. list[k] .. "]")
			end
			return out, entry.label and fill(entry.label, with)
		end
	end
	local list = TOPICS[topic] or {}
	for i = 1, #list do out[#out + 1] = fill(list[i], words) or ("[not said: " .. list[i] .. "]") end
	return out, LABELS[topic]
end
-- as if the player had clicked somebody again
function T4CitizenClick()
	G.roll = ((G.roll or 0) + 1) % 1000000
	return G.roll
end
-- every way this person could say one of the game's ids right now (ours only, filled in)
function T4CitizenWays(c, id)
	local st, out = look_at(c), {}
	local young = st.band ~= "adult" or (st.age and st.age < 18)
	local list = c.people_group == "Tourists" and MORE_TOURIST[id] or (young and MORE_CHILD[id]) or lines_for(c, id)
	for i = 1, list and #list or 0 do
		out[#out + 1] = fill(list[i], st.words) or ("[not said: " .. list[i] .. "]")
	end
	return out
end
-- how much there is to say, and what is wrong with the bank (ids the game does not know, topics without lines)
function T4CitizenLanguage(what)	-- does this game's language have the lines (what == "names": and the added names)? (t4rules.lua asks)
	return speaks() and not not (what ~= "names" or SAY.names)
end
function T4CitizenBank()
	local n = { ids = 0, lines = 0, child_ids = 0, child_lines = 0, tourist_ids = 0, tourist_lines = 0,
		topics = 0, topic_lines = 0, clauses = 0, wrong = {} }
	local known = rawget(_G, "EventToText") or {}
	local function count(bank, ids, lines)
		for id, list in pairs(bank) do
			n[ids], n[lines] = n[ids] + 1, n[lines] + #list
			if not known[id] then n.wrong[#n.wrong + 1] = "no such id: " .. tostring(id) end
			if #list == 0 then n.wrong[#n.wrong + 1] = "no lines: " .. tostring(id) end
		end
	end
	count(MORE, "ids", "lines")
	count(MORE_CHILD, "child_ids", "child_lines")
	count(MORE_TOURIST, "tourist_ids", "tourist_lines")
	for i = 1, #GOING_TO_WORK do n.lines = n.lines + #GOING_TO_WORK[i] - 1 end
	for _, list in pairs(TAILS) do n.lines = n.lines + #list end
	for key, list in pairs(TOPICS) do
		n.topics, n.topic_lines = n.topics + 1, n.topic_lines + #list
		if #list == 0 then n.wrong[#n.wrong + 1] = "no lines: " .. tostring(key) end
	end
	for key in pairs(LABELS) do
		if not TOPICS[key] then n.wrong[#n.wrong + 1] = "a label without a topic: " .. tostring(key) end
	end
	for id in pairs(CHILD_ONLY) do
		if not MORE_CHILD[id] then n.wrong[#n.wrong + 1] = "children only, and no lines for children: " .. tostring(id) end
	end
	for _, list in pairs(CLAUSES) do n.clauses = n.clauses + #list end
	return n
end

---------------------------------------------------------------------------------------------------
-- QUOTES: more of them on the loading screen
--
-- The game keeps its quotes in one list (tips.data, Game/tips.lua) and draws a few by chance each time a loading
-- screen opens. These are added to that list, in the game's own form: the quote, an empty line, the name between
-- two stars. The game has each of its quotes in the list twice (developer 0 and 1) and draws from all of them, so
-- these go in twice too, or they would come up half as often. They are in English unless the
-- mod's language file has them in its own (G.QUOTES, lang/<Language>/quotes.txt, the same order). Where each one comes from stands behind it; add
-- one only with a solid source, word for word, as one unbroken passage (nothing joined, nothing left out). To add a quote, add a line.
local function add_quotes()
	local list = rawget(_G, "tips") and tips.data
	if not G.quotes or type(list) ~= "table" or rawget(list, "T4Quotes") then return end
	local QUOTES = {
		{ "There are many humorous things in the world; among them the white man's notion that he is less savage than the other savages.", "Mark Twain" },	-- Following the Equator, 1897, chapter 21
		{ "It is by the goodness of God that in our country we have those three unspeakably precious things: freedom of speech, freedom of conscience, and the prudence never to practice either of them.", "Mark Twain" },	-- Following the Equator, 1897, head of chapter 20 (Pudd'nhead Wilson's New Calendar)
		{ "Sometimes the poor are praised for being thrifty. But to recommend thrift to the poor is both grotesque and insulting. It is like advising a man who is starving to eat less.", "Oscar Wilde" },	-- The Soul of Man under Socialism, 1891
		{ "Corporation, n. An ingenious device for obtaining individual profit without individual responsibility.", "Ambrose Bierce" },	-- The Devil's Dictionary, 1911
		{ "Conservative, n. A statesman who is enamored of existing evils, as distinguished from the Liberal, who wishes to replace them with others.", "Ambrose Bierce" },	-- The Devil's Dictionary, 1911
		{ "I asked a man in prison once how he happened to be there and he said he had stolen a pair of shoes. I told him if he had stolen a railroad he would be a United States Senator.", "Mother Jones" },	-- Autobiography, 1925, chapter 10
		{ "This island is made mainly of coal and surrounded by fish. Only an organizing genius could produce a shortage of coal and fish at the same time.", "Aneurin Bevan" },	-- speech in Blackpool, 24 May 1945 (Daily Herald, 25 May 1945)
		{ "What is the burgling of a bank to the founding of a bank?", "Bertolt Brecht" },	-- The Threepenny Opera, 1928, act 3, scene 3, translated by Vesey and Bentley
		{ "Who here doesn't wish for the debt to be canceled outright? Whoever doesn't, can leave, get into his plane and go straight to the World Bank to pay!", "Thomas Sankara" },	-- speech in Addis Ababa, 29 July 1987, translated from French (marxists.org)
		{ "I invoked the Fifth Amendment very loudly. You know I am an actor, and I have medals for diction.", "Paul Robeson" },	-- before the House Un-American Activities Committee, 12 June 1956 (hearing transcript)
		{ "P.S. Say howdy to George Carter, and thank him for taking the pistol from you when you were shooting at me.", "Jourdon Anderson, to his former owner" },	-- letter of 7 August 1865 (Wikisource)
		{ "Nothing would please me more, but who else would pump the oil that we need?", "Muammar Gaddafi, asked if he would expel the Americans" },	-- Time, 2 April 1973
		{ "The Alliance for Progress is an alliance between one millionaire and many beggars.", "Fidel Castro" },	-- New York Times, 7 November 1964, p. 26
		{ "In the land of my birth I cannot vote, whereas a young person of eighteen can vote. And why? Because he or she possesses that wonderful biological attribute - a white skin.", "Desmond Tutu" },	-- Guardian Weekly, 8 April 1984
		{ "The authorities liked to say that we received a balanced diet; it was indeed balanced - between the unpalatable and the inedible.", "Nelson Mandela" },	-- Long Walk to Freedom, 1995
		{ "I tell them that I was also a terrorist yesterday, but, today, I am admired by the very people who said I was one.", "Nelson Mandela" },	-- Larry King Live, 16 May 2000
		{ "No... I will land in New York like this. I have a moral one... A moral vest. It's strong.", "Fidel Castro, asked about his bulletproof vest" },	-- on the plane to New York, October 1979 (PBS, American Experience: Fidel Castro, transcript)
		{ "I love the government like I love myself.", "Donald Trump" },	-- cabinet meeting, 26 March 2026 (transcript, American Presidency Project)
	}
	local tongue = rawget(_G, "g_T4Tongue")	-- (t4_lang.lua has set it: its name is read before this file's)
	local own = tongue and type(G.QUOTES) == "table" and G.QUOTES[tongue]
	if own and #own == #QUOTES then QUOTES = own end
	for i = 1, #QUOTES do
		local text = QUOTES[i][1] .. "\n\n<image ui/starsmall.tga>" .. QUOTES[i][2] .. "<image ui/starsmall.tga>"
		for developer = 0, 1 do list[#list + 1] = { link = "", developer = developer, text = text } end
	end
	list.T4Quotes = #QUOTES
end

---------------------------------------------------------------------------------------------------
-- HISTORY: a person's panel lists their last thirty thoughts, not eight, and scrolls through them with the mouse
-- wheel or its bar. They keep forty, and a line said twice is listed once, so the thirty are thirty different ones. It opens at the bottom, on what is on their mind now. (The game keeps them on each person in a
-- ring of MaxThoughtsLog entries and saves them with the city. A city saved with this and opened without the mod
-- still loads; the game shows eight of the entries it finds.)
do
	local KEEP, SHOW = 40, 30

	-- a ring of eight from before, part way round: in a ring of thirty the oldest would drop out of sight until the
	-- person had thought enough new things, so it is laid out oldest first
	local function straighten(c)
		local log, at = c.thoughts, c.thoughts_index
		if type(log) ~= "table" or #log ~= 8 or type(at) ~= "number" or at >= 8 then return end
		local new = {}
		for i = 1, 8 do new[i] = log[1 + (at + i - 1) % 8] end
		c.thoughts, c.thoughts_index = new, 8
	end

	local function show_all(self)
		local person, text = self.object, self.idtxtThoughts
		if person.MaxThoughtsLog == KEEP then straighten(person) end
		local list, said = {}, {}
		for i = 1, KEEP + 1 do	-- (one more: what is on their mind stands before the log)
			local line = person:GetThought(i)
			if not line or #list > SHOW then break end
			if not said[line] then
				said[line] = true
				table.insert(list, 1, i == 1 and "<color 0 0 0>" .. line .. "</color>" or line)
			end
		end
		if not text.scroll then
			text:SetScrollBar(true)
			-- the pictures of the info panel's own bar (its buttons give the bar its width: none, and it is not seen)
			text:SetScrollButtonImage("UI/scrollbuttonsvertical.tga")
			text:SetScrollThumbImage("UI/scrollthumbvertical.tga")
			text:SetScrollBackImage("ui/scroll back vertical.tga")
			text.scroll:SetButtonImageType("ababb")
			-- The engine lines the bar's line and knob up with the left edge of its arrows, which are wider: they go
			-- under the middle of the arrows, again every time the bar is laid out anew.
			local bar, lay_out = text.scroll, text.scroll.RecalcSize
			function bar:RecalcSize()
				lay_out(self)
				local line = self.ctrlSlider
				local room = self.btnPrev:GetSize():x() - line:GetSize():x()
				if room > 1 then line:SetPos(point(self:GetPos():x() + room / 2, line:GetPos():y())) end
			end
			bar:RecalcSize()
		end
		-- the panel redraws itself every second: stay where the reader has scrolled to, unless that is the bottom
		-- or this is somebody else
		local page = text:GetSize():y()
		local follow = self.t4_person ~= person or -text.ptScroll:y() >= text:GetTextHeight() - page - 4
		self.t4_person = person
		text:SetText(table.concat(list, "\n"))
		local over = Max(text:GetTextHeight() - page, 0)
		if follow then text:SetScroll(point(0, -over)) end
		-- (not the bar's own autohide: a bar the game has hidden that way never comes back)
		if text.scroll then text.scroll:SetVisible(over > 0) end
	end

	local function longer_memory()
		local unit = rawget(_G, "Unit")
		if type(unit) == "table" then unit.MaxThoughtsLog = KEEP end
		local panel = rawget(_G, "InfoPanelThoughts")
		local update = type(panel) == "table" and rawget(panel, "Update")
		if type(update) ~= "function" then return end
		while G.inner[update] do update = G.inner[update] end
		local function ours(self, ...)
			local ok, err = pcall(show_all, self)
			if ok then return end
			print("[T4CITIZENS] thought list: " .. tostring(err))
			return update(self, ...)
		end
		G.inner[ours] = update
		panel.Update = ours
	end

	function OnMsg.ClassesGenerate()
		longer_memory()
	end
	function OnMsg.Autorun()
		longer_memory()
	end
end

---------------------------------------------------------------------------------------------------
-- names
--
-- MORE_NAMES is added to the game's Spanish lists (names.lua: Names.Spanish.Male, .Female, .Family), which name
-- islanders and arrivals from Spain, Cuba, Puerto Rico and Venezuela; a name the game already has is not added
-- twice. WIDER holds the rest of the Caribbean: an islander named from one of these gets both names from it.
-- Real names in ordinary use, written without accents as the game's own are. To add a name, add a name.

local MORE_NAMES = {
	Male = {
		"Abdon", "Abelardo", "Abraham", "Adalberto", "Adrian", "Agapito", "Albino", "Alcibiades", "Alcides", "Alexis",
		"Alirio", "Alvaro", "Amado", "Amador", "Anastasio", "Andres", "Anibal", "Aniceto", "Anselmo", "Apolinar",
		"Ariel", "Aristides", "Arnaldo", "Arnulfo", "Artemio", "Atilio", "Baldomero", "Belisario", "Benigno",
		"Bernardino", "Bienvenido", "Blas", "Bonifacio", "Braulio", "Candido", "Caonabo", "Casimiro", "Catalino",
		"Caupolican", "Ceferino", "Cirilo", "Cosme", "Crescencio", "Crisanto", "Cuauhtemoc", "Cuitlahuac", "Dagoberto",
		"Delfin", "Dimas", "Dionisio", "Edgar", "Edison", "Edmundo", "Edwin", "Eladio", "Eleuterio", "Eliecer", "Elmer",
		"Elpidio", "Emeterio", "Enriquillo", "Epifanio", "Erasmo", "Eulogio", "Eusebio", "Eustaquio", "Evaristo",
		"Evelio", "Ezequiel", "Fabricio", "Facundo", "Faustino", "Fausto", "Federico", "Felix", "Filiberto",
		"Florentino", "Franklin", "Freddy", "Froilan", "Fulgencio", "Gabino", "Galvarino", "Gaspar", "Gervasio",
		"Gilberto", "Guaicaipuro", "Guarionex", "Gumersindo", "Heliodoro", "Heraclio", "Herminio", "Higinio", "Hilario",
		"Hipolito", "Homero", "Honorio", "Horacio", "Huascar", "Ildefonso", "Indalecio", "Inocencio", "Isaac", "Isaias",
		"Isidoro", "Israel", "Joel", "Jonas", "Justino", "Justo", "Juvenal", "Juventino", "Ladislao", "Laureano",
		"Lautaro", "Lazaro", "Leoncio", "Leonidas", "Liborio", "Lino", "Lisandro", "Lucas", "Luciano", "Marcelino",
		"Margarito", "Matias", "Maximiliano", "Maximino", "Medardo", "Melquiades", "Milton", "Misael", "Nahuel",
		"Natalio", "Nazario", "Nelson", "Nemesio", "Nestor", "Nicanor", "Noe", "Norberto", "Obdulio", "Olegario", "Omar",
		"Onesimo", "Orestes", "Oscar", "Otoniel", "Ovidio", "Pastor", "Policarpo", "Ponciano", "Primitivo", "Rene",
		"Romualdo", "Rosendo", "Rufino", "Ruperto", "Rutilio", "Sabino", "Salomon", "Samuel", "Saturnino", "Saul",
		"Segundo", "Severino", "Severo", "Simon", "Sixto", "Tenoch", "Teodoro", "Tiburcio", "Tirso", "Tito", "Tobias",
		"Tonatiuh", "Tucapel", "Ubaldo", "Urbano", "Valeriano", "Valerio", "Venancio", "Ventura", "Victoriano",
		"Victorino", "Walter", "Washington", "Wenceslao", "Wilfredo", "Wilson", "Zacarias", "Zenon",
	},
	Female = {
		"Adalgisa", "Aleida", "Altagracia", "Amalia", "Amparo", "Anacaona", "Anastasia", "Andrea", "Angeles", "Angelina",
		"Antonieta", "Apolonia", "Aurelia", "Ayelen", "Azucena", "Balbina", "Belkis", "Benigna", "Bienvenida",
		"Bonifacia", "Camelia", "Candida", "Casilda", "Cayetana", "Celina", "Celsa", "Cira", "Citlali", "Clotilde",
		"Coral", "Coromoto", "Corina", "Daisy", "Damaris", "Delia", "Dionisia", "Edith", "Elba", "Elda", "Elida", "Elsa",
		"Elva", "Emilia", "Emma", "Encarnacion", "Enriqueta", "Erendira", "Ernestina", "Estela", "Ester", "Etelvina",
		"Eugenia", "Eusebia", "Evangelina", "Evelia", "Fabiola", "Fatima", "Faustina", "Felicia", "Felicita", "Fidelia",
		"Flor", "Flora", "Florencia", "Florinda", "Georgina", "Gertrudis", "Gisela", "Gladys", "Griselda", "Guillermina",
		"Haydee", "Herminia", "Hilda", "Idalia", "Ignacia", "Iliana", "Ines", "Inocencia", "Iris", "Isaura", "Isidora",
		"Isolina", "Itzel", "Ivette", "Ivonne", "Ixchel", "Jesusa", "Joaquina", "Julieta", "Justina", "Leonarda",
		"Leonila", "Libertad", "Lidia", "Ligia", "Lilia", "Liliana", "Lina", "Lorena", "Lorenza", "Luciana", "Lucila",
		"Lucinda", "Lucrecia", "Luzmila", "Magaly", "Margot", "Mariana", "Marianela", "Maricarmen", "Marlene", "Martina",
		"Matilde", "Melania", "Migdalia", "Milagros", "Millaray", "Minerva", "Miriam", "Natalia", "Natividad", "Nayeli",
		"Nelida", "Nelly", "Nicolasa", "Nicte", "Nidia", "Nilda", "Nilsa", "Ninfa", "Nora", "Norma", "Obdulia", "Odalys",
		"Olga", "Olivia", "Onelia", "Oralia", "Otilia", "Paulina", "Paz", "Petra", "Piedad", "Placida", "Purificacion",
		"Rafaela", "Rayen", "Regina", "Ricarda", "Rosalba", "Rosalia", "Rosaura", "Rosenda", "Rufina", "Sagrario",
		"Salome", "Sandra", "Sara", "Saturnina", "Serafina", "Severina", "Simona", "Socorro", "Sonia", "Telma",
		"Teofila", "Tibisay", "Tranquilina", "Ursula", "Valentina", "Valeria", "Vicenta", "Victorina", "Vilma",
		"Virtudes", "Visitacion", "Xochitl", "Yadira", "Yajaira", "Yolanda", "Zenaida", "Zoila", "Zoraida", "Zulema",
		"Zulma", "Zunilda",
	},
	Family = {
		"Abreu", "Acevedo", "Acosta", "Aguirre", "Alarcon", "Aldana", "Alicea", "Almonte", "Alvarado", "Anaya",
		"Andrade", "Apaza", "Aponte", "Aquino", "Aranda", "Arevalo", "Armas", "Arriaga", "Arrieta", "Arroyo", "Arteaga",
		"Avila", "Ayala", "Baez", "Balam", "Barrios", "Batz", "Beltre", "Bencomo", "Benitez", "Bermudez", "Betancourt",
		"Blanco", "Bravo", "Brito", "Burgos", "Bustamante", "Caal", "Caballero", "Cabral", "Cabrera", "Camacho",
		"Campos", "Canche", "Cano", "Canul", "Carmona", "Carrasco", "Carrillo", "Carrion", "Casillas", "Catrileo",
		"Cauich", "Cayuqueo", "Chable", "Chambi", "Chan", "Chicaiza", "Chirino", "Choc", "Choque", "Cintron", "Cisneros",
		"Cocom", "Colque", "Condori", "Contreras", "Cordero", "Corona", "Correa", "Cotto", "Crespo", "Cuautle", "Cubas",
		"Cuevas", "Curbelo", "Cutipa", "Darias", "Davila", "De Jesus", "De la Cruz", "De la Rosa", "De Leon",
		"De los Santos", "Del Valle", "Despaigne", "Dominguez", "Dorta", "Duran", "Dzul", "Ek", "Elizondo", "Epieyu",
		"Espinosa", "Espinoza", "Esquivel", "Estrada", "Febles", "Feliz", "Figueroa", "Frias", "Fuentes", "Fumero",
		"Gallegos", "Galvan", "Gamboa", "Garay", "Goicoechea", "Gonzalez", "Guaman", "Guerra", "Guerrero", "Guillen",
		"Huallpa", "Huaman", "Huanca", "Huenchullan", "Ibarra", "Iturralde", "Iznaga", "Jauregui", "Lantigua", "Lara",
		"Larrea", "Layme", "Leal", "Lema", "Limachi", "Liriano", "Lizarraga", "Lozano", "Lugo", "Luna", "Machin",
		"Maldonado", "Mamani", "Marin", "Marrero", "Matos", "May", "Mederos", "Mejia", "Melendez", "Mendizabal",
		"Mercado", "Miranda", "Molina", "Montalvo", "Montanez", "Montero", "Montes", "Montoya", "Monzon", "Mora",
		"Morejon", "Morera", "Morocho", "Mota", "Nahuelpan", "Namuncura", "Navarro", "Negron", "Noda", "Nunez", "Ocampo",
		"Ocasio", "Ochoa", "O'Farrill", "Ogando", "Olivares", "Oquendo", "Oramas", "Osorio", "Otero", "Pacheco",
		"Padilla", "Padron", "Pagan", "Painemal", "Palacios", "Paredes", "Parra", "Pech", "Pedroso", "Peguero",
		"Peralta", "Perdomo", "Pichardo", "Pimentel", "Pineda", "Polanco", "Poma", "Ponce", "Popoca", "Prieto",
		"Pushaina", "Quesada", "Quezada", "Quinones", "Quintana", "Quintero", "Quiroz", "Quispe", "Rangel", "Reynoso",
		"Rijo", "Rincon", "Rivero", "Robles", "Rojas", "Rondon", "Rosado", "Rosales", "Rubio", "Saavedra", "Saenz",
		"Salas", "Sandoval", "Santana", "Sepulveda", "Serrano", "Solis", "Soriano", "Sosa", "Sotomayor", "Suarez",
		"Tabares", "Tapia", "Tavarez", "Tejada", "Tejera", "Ticona", "Toledo", "Trejo", "Trevino", "Tzul", "Ugarte",
		"Urbina", "Uriana", "Uriarte", "Valenzuela", "Valverde", "Varela", "Vazquez", "Velazquez", "Velez", "Vera",
		"Veras", "Viera", "Villalobos", "Villanueva", "Villarreal", "Vizcaino", "Xicotencatl", "Yanes", "Yupanqui",
		"Zabala", "Zamora", "Zarate", "Zavala", "Zulueta", "Zuniga",
	},
}

local WIDER = {
	ANGLO = {
		Male = {
			"Alton", "Alvin", "Ansel", "Anthony", "Arnold", "Aubrey", "Barrington", "Basil", "Bertram", "Byron", "Carlton",
			"Cecil", "Cedric", "Clement", "Cleveland", "Clifton", "Clive", "Clyde", "Conrad", "Courtney", "Cuthbert",
			"Cyril", "Delroy", "Desmond", "Devon", "Donovan", "Dudley", "Egbert", "Elroy", "Elton", "Emmanuel", "Errol",
			"Everton", "Ewart", "Ezekiel", "Fitzroy", "Garfield", "Garnet", "George", "Gladstone", "Glenroy", "Herbert",
			"Horace", "Hubert", "Ivor", "Joseph", "Keith", "Kelvin", "Kenneth", "Lancelot", "Lennox", "Leroy", "Lester",
			"Lincoln", "Livingston", "Lloyd", "Marcus", "Maurice", "Mervyn", "Neville", "Nigel", "Noel", "Norman", "Oswald",
			"Owen", "Percival", "Rawle", "Reginald", "Roderick", "Roland", "Rudolph", "Rupert", "Selwyn", "Seymour",
			"Sheldon", "Stanley", "Trevor", "Tyrone", "Vernon", "Vincent", "Wendell", "Wesley", "Wilbert", "Winston",
			"Wycliffe",
		},
		Female = {
			"Agatha", "Agnes", "Althea", "Angella", "Annette", "Avril", "Beryl", "Beverley", "Blossom", "Celeste", "Cicely",
			"Clarice", "Claudette", "Constance", "Cynthia", "Daphne", "Dawn", "Doreen", "Dorothy", "Dulcie", "Edna",
			"Elaine", "Enid", "Esmie", "Ethel", "Eulalie", "Eunice", "Evadne", "Faith", "Fay", "Florence", "Grace",
			"Gwendolyn", "Hazel", "Hermine", "Hyacinth", "Icilda", "Ivy", "Jacqueline", "Janet", "Jennifer", "Joan", "Joy",
			"Joyce", "Juliet", "June", "Kathleen", "Lorna", "Lucille", "Lurline", "Marjorie", "Maud", "Mavis", "Maxine",
			"Merle", "Mildred", "Millicent", "Muriel", "Myrtle", "Nadine", "Olive", "Paulette", "Pearl", "Phyllis",
			"Prudence", "Rosalind", "Ruby", "Sharon", "Sheila", "Sybil", "Thelma", "Una", "Valerie", "Velma", "Verna",
			"Violet", "Vivienne", "Winifred", "Winsome", "Yvonne",
		},
		Family = {
			"Adams", "Adderley", "Albury", "Alexander", "Alleyne", "Anderson", "Archer", "Armstrong", "Bailey", "Bain",
			"Baptiste", "Beckford", "Beckles", "Belisle", "Benn", "Bennett", "Bethel", "Blackman", "Blake", "Braithwaite",
			"Brown", "Browne", "Bryan", "Butler", "Cameron", "Campbell", "Carrington", "Cartwright", "Charles", "Chase",
			"Clarke", "Codrington", "Cumberbatch", "Daley", "Davis", "De Freitas", "De Souza", "Dixon", "Douglas",
			"Edwards", "Ferguson", "Forde", "Francis", "Fraser", "Garbutt", "Gayle", "Gillett", "Gittens", "Grant",
			"Griffith", "Harewood", "Henry", "Hinds", "Holder", "Hyde", "Hylton", "Jackson", "James", "Johnson", "Jones",
			"Jordan", "Joseph", "Kendall", "King", "Knowles", "Lashley", "Lawrence", "Lewis", "Lightbourne", "Marshall",
			"Maynard", "McDonald", "McFarlane", "McIntosh", "McKenzie", "McLean", "Moore", "Morgan", "Morrison", "Munroe",
			"Murray", "Palmer", "Parris", "Payne", "Phillips", "Pierre", "Pinder", "Powell", "Prescod", "Reid", "Richards",
			"Roberts", "Robinson", "Rolle", "Samuels", "Saunders", "Scott", "Sealy", "Simmons", "Sinclair", "Skeete",
			"Smith", "Springer", "Stewart", "Strachan", "Stubbs", "Taylor", "Thomas", "Thompson", "Tillett", "Trotman",
			"Usher", "Walker", "Wallace", "Warner", "Watson", "Whyte", "Williams", "Worrell", "Wright", "Yearwood", "Young",
		},
	},
	HAITI = {
		Male = {
			"Alcide", "Alix", "Andre", "Anselme", "Antoine", "Armand", "Auguste", "Camille", "Charlemagne", "Clement",
			"Clovis", "Constant", "Dieudonne", "Dieuseul", "Edmond", "Edouard", "Emile", "Emmanuel", "Etienne", "Eugene",
			"Fabrice", "Felix", "Fernand", "Francois", "Frantz", "Fritz", "Gaston", "Georges", "Gerard", "Gesner",
			"Gilbert", "Guy", "Henri", "Herve", "Hubert", "Jacques", "Jean", "Jean-Baptiste", "Jean-Claude", "Jean-Marie",
			"Jean-Pierre", "Jean-Robert", "Joseph", "Jules", "Julien", "Lesly", "Lionel", "Louis", "Luc", "Lucien",
			"Ludovic", "Marc", "Marcel", "Mathieu", "Maurice", "Maxime", "Michel", "Moise", "Odilon", "Olivier", "Pascal",
			"Patrick", "Paul", "Philippe", "Pierre", "Prosper", "Raoul", "Raymond", "Rene", "Reynold", "Roger", "Roland",
			"Serge", "Sylvain", "Thierry", "Victor", "Wilfrid", "Wilner", "Yves", "Yvon",
		},
		Female = {
			"Adeline", "Agathe", "Agnes", "Aline", "Amelie", "Anais", "Andree", "Angelique", "Anne-Marie", "Antoinette",
			"Bernadette", "Berthe", "Carmelle", "Carole", "Cecile", "Celestine", "Chantal", "Christiane", "Claire",
			"Claudette", "Clemence", "Colette", "Danielle", "Denise", "Edwige", "Eliane", "Elise", "Ernestine", "Esther",
			"Eugenie", "Evelyne", "Fabienne", "Florence", "Francoise", "Gabrielle", "Genevieve", "Georgette", "Germaine",
			"Ghislaine", "Gisele", "Guerda", "Helene", "Henriette", "Huguette", "Irene", "Jacqueline", "Jeanne",
			"Jeannette", "Josephine", "Josette", "Julienne", "Laurette", "Leonie", "Liliane", "Louise", "Lucienne",
			"Madeleine", "Magalie", "Marcelle", "Marguerite", "Marie", "Marie-Ange", "Marie-Carmel", "Marie-Claire",
			"Marie-Lourdes", "Marie-Therese", "Marlene", "Marthe", "Martine", "Maryse", "Micheline", "Mireille", "Monique",
			"Myriam", "Nadege", "Nicole", "Odette", "Paulette", "Philomene", "Raymonde", "Regine", "Renee", "Rolande",
			"Rosalie", "Rose", "Rose-Marie", "Roseline", "Simone", "Solange", "Suzanne", "Sylvie", "Therese", "Viviane",
			"Yanick", "Yolande", "Yvette", "Yvonne", "Yvrose",
		},
		Family = {
			"Altidor", "Antoine", "Augustin", "Baptiste", "Bastien", "Beauvais", "Belizaire", "Bellegarde", "Benoit",
			"Bernard", "Bien-Aime", "Blanc", "Bonhomme", "Cadet", "Calixte", "Casimir", "Celestin", "Charles", "Cherubin",
			"Chery", "Cineas", "Clerveaux", "Coicou", "Damas", "Delva", "Denis", "Desir", "Desrosiers", "Destin",
			"Dorsainvil", "Dorvil", "Dumas", "Duperval", "Durand", "Etienne", "Exantus", "Fils-Aime", "Fortune", "Gabriel",
			"Germain", "Gilles", "Guerrier", "Guillaume", "Hilaire", "Honore", "Hyppolite", "Isidore", "Jean",
			"Jean-Charles", "Jean-Louis", "Jeanty", "Jerome", "Joachim", "Joseph", "Labossiere", "Lafleur", "Laguerre",
			"Lamour", "Laurent", "Leblanc", "Leger", "Legros", "Lherisson", "Louis", "Louissaint", "Lubin", "Marcelin",
			"Marcellus", "Marie-Sainte", "Menard", "Metellus", "Michel", "Milfort", "Mondesir", "Morisseau", "Narcisse",
			"Noel", "Normil", "Octave", "Paul", "Petit-Frere", "Philogene", "Pierre", "Pierre-Louis", "Polynice",
			"Prophete", "Raphael", "Remy", "Romain", "Saint-Fleur", "Saint-Hilaire", "Saint-Jean", "Saint-Juste",
			"Saint-Louis", "Sainte-Rose", "Saintil", "Salomon", "Sylvestre", "Theodore", "Thomas", "Toussaint", "Valcourt",
			"Vital", "Zamor", "Zephirin",
		},
	},
	INDO = {
		Male = {
			"Abdul", "Amar", "Anand", "Anil", "Ashok", "Aziz", "Balram", "Basdeo", "Bisram", "Deonarine", "Dhanraj",
			"Dinesh", "Farouk", "Feroze", "Ganesh", "Hardeo", "Hari", "Hassan", "Indar", "Ishmael", "Jagdish", "Jairam",
			"Kamal", "Khalil", "Kishore", "Krishna", "Latchman", "Mahadeo", "Mahendra", "Motilal", "Mustapha", "Narine",
			"Naresh", "Navin", "Nazim", "Nizam", "Parsram", "Prakash", "Prem", "Rafiq", "Raj", "Rajendra", "Rajesh",
			"Rajkumar", "Ramdeo", "Ramesh", "Ramnarine", "Rasheed", "Ravi", "Roopnarine", "Sahadeo", "Sanjay", "Satnarine",
			"Shiva", "Sookdeo", "Sunil", "Suresh", "Vijay", "Vishnu", "Yusuf",
		},
		Female = {
			"Ameena", "Anjali", "Asha", "Basmatie", "Bibi", "Chandra", "Chandrawatie", "Devika", "Dhanmatie", "Drupatie",
			"Farida", "Fatima", "Fazeela", "Geeta", "Indira", "Indra", "Indrani", "Jameela", "Jasodra", "Kamala", "Khadija",
			"Kowsilla", "Lakshmi", "Leela", "Lilawatie", "Mala", "Meena", "Nafeeza", "Nalini", "Parbatie", "Radha",
			"Radhika", "Rajkumarie", "Rasheeda", "Rookmin", "Roshni", "Salima", "Savitri", "Seeta", "Shakuntala", "Shanti",
			"Sharda", "Sita", "Sumintra", "Sunita", "Sushila", "Tara", "Usha", "Vidya", "Zalina", "Zobeida", "Zorina",
		},
		Family = {
			"Adhin", "Ali", "Autar", "Baboeram", "Bacchus", "Baksh", "Baldewsingh", "Beharry", "Bhagwandin", "Bhikharie",
			"Bisnauth", "Boodhoo", "Boodram", "Dass", "Dookhan", "Gafoor", "Gopaul", "Gosine", "Hira", "Hosein", "Hussain",
			"Jagessar", "Jaggernauth", "Jagmohan", "Jaikaran", "Jhagroo", "Kalloo", "Khan", "Kissoon", "Lalla", "Lutchman",
			"Mahabier", "Mahabir", "Maharaj", "Mangal", "Mangroo", "Maraj", "Mohamed", "Mohammed", "Mohan", "Mungal",
			"Mungra", "Mungroo", "Nandlall", "Narain", "Persad", "Persaud", "Raghoebarsing", "Ragoonanan", "Ragoonath",
			"Rahaman", "Rahim", "Rambaran", "Ramcharan", "Ramdass", "Ramdeen", "Ramdin", "Ramkissoon", "Ramlal", "Ramlogan",
			"Ramnath", "Ramoutar", "Rampersad", "Ramphal", "Ramroop", "Ramsamooj", "Ramsaran", "Ramsaroop", "Ramsingh",
			"Samaroo", "Sankar", "Sardjoe", "Seecharan", "Seepersad", "Shah", "Sharma", "Singh", "Sinanan", "Sital",
			"Sookhoo", "Sooknanan", "Sookram", "Sukhdeo", "Teelucksingh", "Tewari", "Tewarie",
		},
	},
	BRAZIL = {
		Male = {
			"Ademir", "Adriano", "Afonso", "Agenor", "Alceu", "Almir", "Altair", "Americo", "Antonio", "Aparecido",
			"Benedito", "Celso", "Clovis", "Damiao", "Domingos", "Evaldo", "Expedito", "Francisco", "Geraldo", "Gilson",
			"Guilherme", "Heitor", "Helio", "Henrique", "Inacio", "Joao", "Joaquim", "Jorge", "Jose", "Juarez", "Jurandir",
			"Lauro", "Lourenco", "Luiz", "Manoel", "Marcos", "Mauro", "Moacir", "Nivaldo", "Osmar", "Otavio", "Paulo",
			"Pedro", "Raimundo", "Reginaldo", "Roberto", "Rogerio", "Rubens", "Sebastiao", "Severino", "Ubirajara",
			"Ubiratan", "Valdemar", "Valdir", "Vitor", "Wagner", "Waldir", "Zeferino",
		},
		Female = {
			"Adelaide", "Alzira", "Amelia", "Ana", "Aparecida", "Araci", "Aurea", "Beatriz", "Benedita", "Carolina",
			"Cecilia", "Celia", "Clarice", "Conceicao", "Creusa", "Dirce", "Diva", "Dulce", "Edite", "Edna", "Eunice",
			"Fatima", "Francisca", "Geralda", "Gilda", "Graca", "Helena", "Iara", "Iolanda", "Iracema", "Irene", "Isabel",
			"Ivone", "Jacira", "Janaina", "Jandira", "Joana", "Josefa", "Jurema", "Jussara", "Lindalva", "Lourdes", "Lucia",
			"Luiza", "Luzia", "Madalena", "Margarida", "Maria", "Marlene", "Marli", "Marta", "Neide", "Neusa", "Nilza",
			"Noemia", "Odete", "Olga", "Raimunda", "Regina", "Rita", "Rosa", "Rosangela", "Sebastiana", "Severina", "Sonia",
			"Teresinha", "Vania", "Vera", "Vilma", "Zelia", "Zilda", "Zuleica", "Zulmira",
		},
		Family = {
			"Aguiar", "Almeida", "Alves", "Amaral", "Andrade", "Antunes", "Araujo", "Azevedo", "Barbosa", "Barros",
			"Bastos", "Bezerra", "Bittencourt", "Borges", "Brandao", "Brito", "Camargo", "Campos", "Carneiro", "Carvalho",
			"Cavalcanti", "Chaves", "Correia", "Costa", "Coutinho", "Cunha", "Dantas", "Dias", "Diniz", "Domingues",
			"Esteves", "Fagundes", "Faria", "Farias", "Fernandes", "Ferreira", "Fonseca", "Fontes", "Freitas", "Galvao",
			"Gomes", "Goncalves", "Guedes", "Guimaraes", "Leite", "Lemos", "Lima", "Lobo", "Lopes", "Macedo", "Machado",
			"Maciel", "Magalhaes", "Marques", "Martins", "Matos", "Medeiros", "Melo", "Mesquita", "Miranda", "Monteiro",
			"Moraes", "Moreira", "Mota", "Moura", "Muniz", "Nascimento", "Neves", "Nobrega", "Nogueira", "Nunes",
			"Oliveira", "Pacheco", "Padilha", "Paixao", "Passos", "Pedrosa", "Pereira", "Pimentel", "Pires", "Portela",
			"Prado", "Ramos", "Reis", "Rezende", "Ribeiro", "Rocha", "Rodrigues", "Sales", "Sampaio", "Santana", "Santos",
			"Saraiva", "Silva", "Simoes", "Siqueira", "Soares", "Sobral", "Souza", "Tavares", "Teixeira", "Teles",
			"Trindade", "Valente", "Vasconcelos", "Veiga", "Viana", "Vieira", "Vilela",
		},
	},
	DUTCH = {
		Male = {
			"Adriaan", "Albert", "Anton", "Arnold", "Cornelis", "Dirk", "Eduard", "Edsel", "Efrain", "Erwin", "Frans",
			"Frederik", "Gerard", "Glenn", "Hendrik", "Henk", "Hensley", "Herman", "Hubert", "Humphrey", "Jacob", "Jan",
			"Johan", "Johannes", "Karel", "Lodewijk", "Ludwig", "Marius", "Orlando", "Pieter", "Ramon", "Raymond",
			"Rignald", "Ronald", "Roy", "Ruben", "Rudolf", "Rudy", "Stanley", "Theo", "Wilfred", "Willem", "Wim",
		},
		Female = {
			"Anna", "Astrid", "Beatrix", "Carmen", "Catharina", "Cornelia", "Cynthia", "Diana", "Elisabeth", "Elvira",
			"Emma", "Geertruida", "Glenda", "Hendrika", "Henriette", "Ilse", "Ingrid", "Irma", "Johanna", "Joyce",
			"Juliana", "Lilian", "Lucia", "Margaretha", "Maria", "Marijke", "Maritza", "Marlene", "Mavis", "Mercedes",
			"Mildred", "Muriel", "Nydia", "Olga", "Petronella", "Ruth", "Sonja", "Sophie", "Sylvia", "Thea", "Wilhelmina",
			"Wilma", "Xiomara", "Yvonne",
		},
		Family = {
			"Aboikoni", "Abraham", "Arends", "Balentien", "Bernadina", "Boekhoudt", "Booi", "Breeveld", "Cairo", "Cicilia",
			"Cijntje", "Constancia", "Croes", "Curiel", "De Vries", "Defares", "Derby", "Dirksz", "Domacasse", "Eersel",
			"Emanuels", "Emerenciana", "Erasmus", "Esajas", "Figaroa", "Geerman", "Girigorie", "Goedschalk", "Goilo",
			"Henriquez", "Hooi", "Hoost", "Irodikromo", "Isenia", "Janga", "Jansen", "Jesurun", "Kartodikromo", "Kensmil",
			"Kirindongo", "Koolman", "Koorndijk", "Kross", "Lacle", "Leeflang", "Leito", "Martina", "Martis", "Mercelina",
			"Misiedjan", "Obispo", "Olijfveld", "Ooft", "Oostburg", "Pansa", "Pawirodikromo", "Pieters", "Pietersz",
			"Pinas", "Pinedo", "Pocorni", "Ras", "Refos", "Rier", "Rojer", "Semeleer", "Senior", "Slagveer", "Solognier",
			"Sordam", "Sprockel", "Statia", "Thiel", "Thielman", "Tromp", "Van Dijk", "Vrede", "Vrolijk", "Wekker",
			"Werleman", "Wernet", "Wever", "Wijngaarde", "Wijntuin", "Winklaar", "Winter", "Wongsodikromo", "Yarzagaray",
			"Zaandam", "Zeegelaar",
		},
	},
}

-- arrivals from these countries are always named from their own list (the game names them in Spanish)
local HOME_LIST = { Jamaica = "ANGLO", Bahamas = "ANGLO", Haiti = "HAITI" }
-- of the islanders named from the wider lists, how many in a hundred from each
local WIDER_SHARE = { { "ANGLO", 35 }, { "HAITI", 25 }, { "BRAZIL", 16 }, { "INDO", 12 }, { "DUTCH", 12 } }

local function loc(text)	-- the way the game stores a name the player types in (HGE/core/lib.lua, AddLocID)
	return "[[][" .. text .. "][]]"
end

local names_added = 0
local function add_names()
	local all = rawget(_G, "Names")
	if type(all) ~= "table" or not G.names or G.stopped or not speaks() or not SAY.names then return end
	local lists = all.Spanish
	if type(lists) ~= "table" or rawget(lists, "t4citizens") then return end
	for group, more in pairs(MORE_NAMES) do
		local list = lists[group]
		if type(list) == "table" then
			local have = {}
			for i = 1, #list do
				local name = list[i]
				if type(name) == "string" then have[string.match(name, "%]%[(.-)%]%[") or name] = true end
			end
			for i = 1, #more do
				if not have[more[i]] then
					list[#list + 1] = loc(more[i])
					have[more[i]] = true
					names_added = names_added + 1
				end
			end
		end
	end
	lists.t4citizens = true
end

-- which of the wider lists a new person is named from; nothing: the game's own choice stands
local function wider_list(unit)
	local from = HOME_LIST[unit.origin or false]
	if from then return WIDER[from] end
	if unit.origin ~= "Tropico" then return end
	local one_in = G.wider_caribbean or 0
	if one_in < 1 or AsyncRand(one_in) ~= 0 then return end
	local n = AsyncRand(100)
	for i = 1, #WIDER_SHARE do
		if n < WIDER_SHARE[i][2] then return WIDER[WIDER_SHARE[i][1]] end
		n = n - WIDER_SHARE[i][2]
	end
end

local function wider_name(unit)
	local list = wider_list(unit)
	local first = list and list[unit.gender]
	if not first or #first == 0 or #list.Family == 0 then return end
	local name = first[1 + AsyncRand(#first)]
	local family = list.Family[1 + AsyncRand(#list.Family)]
	for try = 1, 4 do	-- Pierre is a first name and a family name in Haiti; not both for one person
		if family ~= name then break end
		family = list.Family[1 + AsyncRand(#list.Family)]
	end
	unit.name = loc(name)
	unit.family_names = loc(family)
	return true
end

local function wrap_names()
	local fn = rawget(_G, "NameUnit")
	if type(fn) ~= "function" or G.inner[fn] then return end
	local ours = function(unit, ...)
		fn(unit, ...)
		if G.names and not G.stopped and speaks() and SAY.names then
			local ok, err = pcall(wider_name, unit)
			if not ok then fail(err) end
		end
	end
	G.inner[ours] = fn
	rawset(_G, "NameUnit", ours)
end

-- for a test: how many names were added to the game's Spanish lists, and how many there are in the wider lists
function T4CitizenNames()
	local wider = 0
	for _, list in pairs(WIDER) do
		wider = wider + #list.Male + #list.Female + #list.Family
	end
	return names_added, wider
end
-- for a test: name a person again as a new arrival from `origin` would be named (the person is changed)
function T4CitizenRename(unit, origin)
	local was = unit.origin
	unit.origin = origin or was
	NameUnit(unit)
	unit.origin = was
	return unit.name, unit.family_names
end

---------------------------------------------------------------------------------------------------

local function hook()
	local ok, err = pcall(wrap_thoughts)
	if not ok then fail(err) end
	ok, err = pcall(wrap_diary, games_own)
	if not ok then fail(err) end
	ok, err = pcall(add_names)
	if not ok then fail(err) end
	ok, err = pcall(wrap_names)
	if not ok then fail(err) end
	ok, err = pcall(add_quotes)
	if not ok then fail(err) end
end

function OnMsg.ClassesGenerate()
	hook()
end

function OnMsg.Autorun()
	hook()
	local unit = rawget(_G, "Unit")
	print("[T4CITIZENS] thoughts " .. tostring(G.thoughts and unit_hooked == unit and unit ~= nil) .. ", names added " ..
		tostring(names_added) .. ", quotes " .. tostring(rawget(_G, "tips") and tips.data and tips.data.T4Quotes) .. ", wider names " .. tostring(G.inner[rawget(_G, "NameUnit")] ~= nil) ..
		", game language " .. tostring(select(2, pcall(rawget(_G, "GetLanguage")))) .. ", in use " .. tostring(speaks()))
end

-- t4citizens.lua - part of "Tropico 4 Megamod"
--
-- More to read when a citizen is clicked, and more names for the people who arrive.
--
-- THOUGHTS. The game keeps, for every person, the last eight things that happened to them as short ids
-- ("going to work", "no food", "fired"; Classes/Units/Unit.lua, LogThought), and turns an id into words only
-- when the panel is drawn (Unit:GetThought, from its table EventToText in thoughts.lua: 196 ids, 456 texts,
-- and a person always gets the same text for the same id). This file stands in for GetThought:
--   * each id has more ways to be said (the bank below, next to the game's own texts), and a person no longer
--     says the same thing every time;
--   * the words are put together when the panel is drawn, from the person as they are at that moment: the name
--     of the place they work at, their pay, and now and then a few words about how they are doing;
--   * the newest line is what is on the person's mind right now, written from their own numbers: without a
--     home, without work, hungry, no doctor, unsafe, and after those whatever they are least happy with. When
--     the people page (t4people.lua) is installed its count is used too: how many months the person has been
--     waiting, how many others are in the same need, whether they were helped once and are back.
-- Nothing is written into the saved game: the ids the game logs are the game's own, so a save loads the same
-- with or without this file.
--
-- NAMES. The game's name lists (names.lua: first names for men and women and family names, by language) get
-- more entries, and about one new arrival in ten gets a first name and a family name that belong together
-- ("Modesto Sueldo", "Sandy Beach"). People who are already on the island keep their names. A name is stored
-- on the person as the game stores a name the player types in, so it also loads without this file.
--
-- If something here fails, the game's own thought or name is used; after three failures the file switches
-- itself off until the game is started again.

g_T4CITIZENS = rawget(_G, "g_T4CITIZENS") or {}
local G = g_T4CITIZENS
local function default(k, v) if G[k] == nil then G[k] = v end end
default("thoughts", true)		-- false: the game's own thoughts
default("on_my_mind", true)		-- false: no line about how the person is doing right now
default("names", true)			-- false: the game's own name lists (new arrivals only; nobody is renamed)
default("joke_names", 10)		-- one new arrival in this many gets a first and family name that belong together (0: none)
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
	},
	["salary decrease"] = {
		"They cut my pay, so I'm going to work less too.",
		"Less money for the same work? No, thank you!",
		"They cut my pay, but they didn't cut my rent.",
		"How am I going to tell my family about this pay cut?",
		"I can't tighten my belt any more than this!",
		"I only make ${pay} now. I want my old pay back!",
	},
	["fired"] = {
		"They fired me, and I was just getting good at it!",
		"I lost my job today. What do I tell my family?",
		"I hope I find a new job before the money runs out.",
		"I was fired today, but at least I can sleep in tomorrow.",
		"They said it was not personal. It felt personal.",
		"I worked so hard for them, and they fired me anyway!",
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
	},
	["no service: Faith"] = {
		"There's no church here, so I prayed in the yard.",
		"I couldn't find a priest, so I confessed to the bartender.",
		"Where is a person supposed to pray around here?",
		"I wanted to go to church, but I couldn't get in.",
		"I guess I'll light a candle at home and pray there.",
		"I hope God can hear me without a church.",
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
	},
	["no work"] = {
		"No work today, and no work yesterday either.",
		"I asked everywhere, but nobody needs another worker.",
		"Nobody is hiring. I'd hire me!",
		"How hard can it be to find a job on this island?",
	},
	["can not find home"] = {
		"All the good houses are already taken.",
		"I can't afford anything better than what I have.",
		"No luck again, so I guess I'm staying where I am.",
		"I must have looked at every house on this island!",
	},
	["wander"] = {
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
	},
	["suppling food"] = {
		"The whole family is hungry. I'd better hurry!",
		"I hope there's something good left at the market.",
		"There's nothing to eat at home, so I'm off to the market!",
		"What am I going to cook for everybody tonight?",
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
	},
	["going to satisfy need: Health"] = {
		"I have so many things to tell the doctor today.",
		"I hope there's no line at the doctor's today.",
		"My aunt says it's nothing, but I want to see a doctor.",
		"I'm going to the doctor. I hope the needle is small.",
	},
	["going to satisfy need: Faith"] = {
		"I always feel better after I go to church.",
		"I'm going to pray for a good harvest.",
		"I'm off to church, because I have a lot to be thankful for.",
		"Time to confess my sins. This may take a while.",
	},
	["going to satisfy need: Fun"] = {
		"Work is over. Where's the music?",
		"Tonight I'm going to dance until I drop!",
		"I've waited all week for this!",
		"What I need is a cold drink and some good company.",
		"I'm going out tonight. Don't wait up!",
	},
	["going to work"] = {
		"I swear the {work} gets farther away every day.",
		"Another day at the {work}.",
		"Somebody has to do the work, and it's always me.",
		"Time to go to work and look busy.",
		"If I'm late for work, I'll blame the traffic.",
		"Time to earn my ${pay}.",
		"Is my day off over already?",
	},
	["going to emigrate"] = {
		"I'm taking the next boat out of here!",
		"Goodbye, Tropico! I won't miss you.",
		"My bags are packed and I'm not coming back!",
		"There must be a better island than this one.",
	},
	["low happiness"] = {
		"This isn't the life I wanted.",
		"I've had bad years, but this one is the worst.",
		"I tell everybody I'm fine, but I'm not.",
		"If things get any worse, I'm going to scream!",
		"I wish I could start all over again.",
	},
	["high happiness"] = {
		"I've been whistling all day long!",
		"Good food, good friends, good life!",
		"If this is a dream, don't wake me up!",
		"For once, I can't think of anything to complain about!",
		"Life is sweet on this island.",
	},
	["low respect"] = {
		"I'm sick of seeing El Presidente's face everywhere.",
		"I could run this island better than El Presidente!",
		"They say El Presidente loves the people. I don't see it.",
		"Another speech, another empty promise.",
		"El Presidente isn't getting my vote!",
	},
	["high respect"] = {
		"El Presidente always knows what's best for us.",
		"El Presidente is a great leader. And what a hat!",
		"El Presidente is the best thing that ever happened to us!",
		"I could listen to El Presidente all day!",
		"El Presidente is wise and kind, and probably listening.",
	},
	["new house"] = {
		"My new home even has a real door!",
		"I'm going to miss my old neighbors now that I've moved.",
		"I just moved in and I've already lost my keys!",
		"I like the new place. The roof doesn't even leak!",
		"New house, new life!",
	},
	["got married"] = {
		"We're married! I can't stop smiling.",
		"We're married! The whole street came to the party.",
		"Now that I'm married, I'd better learn to cook.",
	},
	["got pregnant"] = {
		"There's a baby on the way and nothing is ready!",
		"I'm having a baby! I hope it sleeps at night.",
	},
	["gave birth"] = {
		"The baby is here! Loud, hungry and perfect.",
		"The baby is finally here! I'll never sleep again.",
	},
	["grew up"] = {
		"I'm all grown up now. When does the fun start?",
		"I'm old enough to stay out late now!",
	},
	["new job"] = {
		"A new job at last! I hope the pay is good.",
		"I hope this new job is better than the last one.",
		"It's my first day at the {work}. I'm so nervous!",
	},
	["graduate"] = {
		"I graduated! My mother is going to cry all day.",
		"I got my diploma! It's going right on the wall.",
		"What am I supposed to do now that school is finally over?",
	},
	["high school: study"] = {
		"Oh no, I forgot to do my homework!",
		"School again? But I went yesterday!",
		"I hope the teacher doesn't ask me anything today.",
	},
	["college: study"] = {
		"I can always catch up on my sleep during the lecture.",
		"I only go to the university for the cafeteria.",
		"My head hurts from all this studying.",
		"I'm going to the library. It's nice and quiet there.",
	},
	["need satisfied: Health"] = {
		"The doctor says I'm going to live!",
		"The doctor fixed me up. I feel as good as new!",
		"That medicine tasted awful, but I think it worked.",
	},
	["need satisfied: Faith"] = {
		"I feel so much lighter after church.",
		"That was a good sermon. I only fell asleep once.",
		"My sins are forgiven! Time for some new ones.",
	},
	["need satisfied: Fun"] = {
		"What a night! I'm going to regret it tomorrow.",
		"I danced until my feet hurt!",
		"I haven't laughed like that in years!",
		"That was fun! I should really go out more often.",
	},
	["can't protest"] = {
		"I made a protest sign, but I'm too scared to use it.",
		"I'd join the protest, but I don't want to go to jail.",
		"I'm so angry! Shh, somebody might hear me.",
	},
	["start protest"] = {
		"Enough is enough! I'm going out there to protest!",
		"I made my own protest sign. I hope I spelled it right.",
	},
	["end protest"] = {
		"I shouted so much today that I lost my voice.",
		"The protest is over. I hope somebody listened.",
	},
	["watch protest"] = {
		"A protest! I'd better not stand too close.",
		"I agree with that protester, but I'm not going to say so.",
	},
	["watch speech"] = {
		"Is this the part where we're supposed to clap?",
		"I just nod at everything El Presidente says.",
	},
	["arrested"] = {
		"I didn't do anything! Not today, anyway.",
		"You've got the wrong person!",
	},
	["am robbed"] = {
		"Help! I've been robbed!",
		"The thief took everything I had, which wasn't much.",
	},
	["no service: Lux"] = {
		"I finally have money, and there's nothing to buy!",
		"The shops on this island sell nothing but junk.",
		"Everybody deserves something nice once in a while.",
		"All I want is one nice hat!",
	},
	["need satisfied: Lux"] = {
		"I bought something shiny, and I love it already!",
		"I can't wait to show this off to the neighbors!",
		"I treated myself today. I deserve it!",
	},
	["family member arrested"] = {
		"They took one of my family away, and nobody will say where.",
		"Someone in my family is in jail. I'm so worried.",
	},
	["spouse death"] = {
		"My darling is gone. The house is too quiet now.",
		"I set out two plates again, out of habit.",
	},
	["parent death"] = {
		"I lost one of my folks, and I wasn't ready to say goodbye.",
	},
	["robbing"] = {
		"It's nothing personal. Now hand over the money!",
		"Give me your wallet! And your shoes!",
	},
	-- a new job, by the job
	["become Constructor"] = { "I'm a builder now. Somebody hand me a hammer!", "I'm going to build the best houses on the island!" },
	["become Teamster"] = { "I haul things for a living now. My back hurts already.", "They gave me my very own wheelbarrow!" },
	["become Soldier"] = { "They gave me a rifle and a terrible haircut.", "I'm a soldier now. Who do I salute?" },
	["become Cadet"] = { "I'm a cadet now. So far I've only peeled potatoes." },
	["become Policeman"] = { "I am the law now. Mother is proud and the neighbors are nervous." },
	["become Teacher"] = { "I'm a teacher now. Why are they all looking at me?", "Good morning, class. Sit down and be quiet!" },
	["become Professor"] = { "I'm a professor now. I should buy a pipe." },
	["become Doctor"] = { "I'm a doctor now, and suddenly my whole family is sick." },
	["become General"] = { "I'm a general now! Just look at all these medals!" },
	["become Lumberjack"] = { "I'm a lumberjack now. Watch out, trees!" },
	["become Miner"] = { "I'm a miner now. Goodbye, sunshine!", "They handed me a pick and pointed at a hole." },
	["become Native"] = { "They pay me to wear feathers and dance for the tourists." },
	["become Farmer"] = { "I'm a farmer now. I just hope something grows.", "I've never grown anything in my life!" },
	["become Rebel"] = { "I've joined the rebels. Don't tell my mother!", "From now on, El Presidente is going to hear from me!" },
	["become Fireman"] = { "I'm a fireman now. I look great in the helmet!" },
	["become CustomsOfficer"] = { "I'm a customs officer now. Open that suitcase!" },
	["become Ranger"] = { "I'm a ranger now. It's just me and the trees." },
	["become StockBroker"] = { "I trade stocks now. I have no idea what they are." },
	["become SWAT Member"] = { "I'm on the SWAT team now. This helmet is so cool!" },
	["become Office Worker Male"] = { "I have a desk! And a chair that spins!" },
	["become Office Worker Female"] = { "I have a desk! And a chair that spins!" },
	["become Minister Economy"] = { "I'm Minister of Economics now. Where's the money?" },
	["become Minister Education"] = { "I'm Minister of Education now. No more homework!" },
	["become Minister Defence"] = { "As Minister of Defense, I should get my own tank!" },
	["become Minister Interior"] = { "I'm Minister of the Interior. What does that mean?" },
	["become Minister ForeignAffairs"] = { "As Minister of Foreign Affairs, I should buy a map." },
	["work Minister Economy"] = { "I changed some numbers and saved the economy!" },
	["work Minister Education"] = { "Today I banned all the books I can't understand." },
	["work Minister Defense"] = { "I inspected the troops. Both of them." },
	["work Minister Interior"] = { "I signed forty papers today and didn't read one." },
	["work Minister ForeignAffairs"] = { "The best part of my job is the embassy parties." },
	-- taking a side
	["capitalists supporter"] = { "I'm with the Capitalists now. I want to be rich!" },
	["communists supporter"] = { "We should share everything, starting with the Palace!" },
	["intellectuals supporter"] = { "I read a book. Now I have opinions." },
	["religious supporter"] = { "God first. Then lunch." },
	["militarists supporter"] = { "A strong army keeps us safe. And I love the parades!" },
	["environmentalists supporter"] = { "They want to cut down my favorite tree. Never!" },
	["nationalists supporter"] = { "Tropico for Tropicans! But the tourists can keep paying." },
	-- at work, for the jobs the game gives a thought of their own
	["work Constructor"] = {
		"If this house falls down, I'll blame the plans.",
		"Is this wall supposed to lean?",
		"We'll finish on time, I promise!",
	},
	["work Teamster"] = {
		"My back is killing me!",
		"I carried this all the way up the hill. Wrong house!",
		"Why is everything so heavy today?",
	},
	["work Soldier"] = {
		"Still guarding. Still nothing to report.",
		"I've already polished these boots three times today.",
		"I've been standing here so long my legs fell asleep.",
	},
	["work Cadet"] = {
		"One day I'll be a real soldier and stop peeling potatoes.",
		"Left, right, left... or was it right?",
	},
	["work Policeman"] = {
		"It's quiet today. Too quiet.",
		"I'm watching you. And you. Especially you.",
		"Keep walking. This is police business.",
	},
	["work Teacher"] = {
		"Today we learn the alphabet. Again.",
		"A student asked a good question today! I almost fainted.",
		"Be quiet and sit down! Please?",
	},
	["work Professor"] = {
		"Half of my students slept through my lecture.",
		"I've been writing the same book for ten years.",
	},
	["work Doctor"] = {
		"Take two of these and don't call me in the morning.",
		"Next patient, please! Make it quick.",
		"I must have washed my hands a hundred times today.",
	},
	["work General"] = {
		"What this army needs is more medals!",
		"The troops love me. I ordered them to.",
	},
	["work Lumberjack"] = {
		"Timber! I love saying that.",
		"One more tree and I'm going home.",
		"My arms are so sore from chopping wood all day.",
	},
	["work Miner"] = {
		"Back down the hole. See you tonight!",
		"I found something! Oh, it's just another rock.",
		"It's dark and dusty down here, but at least it pays.",
	},
	["work Native"] = {
		"I'm only a native until five o'clock.",
		"The tourists took my picture, and I forgot to smile!",
	},
	["work Farmer"] = {
		"The soil is good this year, but my back is sore.",
		"Grow faster, little plants!",
		"We could really use some rain around here.",
	},
	["work Fireman"] = {
		"There are no fires today. I'm a little disappointed.",
		"Our fire truck is the shiniest thing on the island!",
	},
	["work CustomsOfficer"] = {
		"Anything to declare? Come on, there must be something!",
		"Stamp, stamp, stamp, all day long...",
	},
	["work Ranger"] = {
		"I counted all the parrots today, and one is missing!",
		"I love nature, but I can't stand the mosquitoes.",
	},
	["work StockBroker"] = {
		"Buy low, sell high. Or was it the other way?",
		"The market is up! No, wait, it's down...",
	},
	["work SWAT Member"] = {
		"I'm always ready for action, but nothing ever happens.",
		"My helmet is too tight and I can't hear a thing.",
	},
	["work Office Worker Male"] = {
		"All day I move papers from one pile to another.",
		"The typewriter is broken again. No work for me today!",
	},
	["work Office Worker Female"] = {
		"All day I move papers from one pile to another.",
		"The typewriter is broken again. No work for me today!",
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
-- One entry for each state a person can be in: the label, and the ways to say it. The first state that is
-- true is the one on the person's mind: the five needs of the people page first, then the feeling the person
-- is least happy with, then being content. More words in braces here; a line whose word cannot be filled in
-- is not used:
--   {months}  how long the person has been in this need, as the people page counted it ("14 months")
--   {many}    how many people were in the same need at the last count
--   {price}   the lowest pay that gets a person in somewhere fun      {pay}  their pay

local MIND = {
	home = { "Without a home",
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
	},
	work = { "Without work",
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
	},
	food = { "Hungry",
		"I went to bed hungry and woke up hungry.",
		"I'm too hungry to do anything today.",
		"I keep dreaming about a big plate of pineapple.",
		"There are {many} of us going hungry on this island!",
		"I haven't had a good meal in {months}.",
		"All I had for dinner last night was half a banana.",
		"I'm so thin you can count my ribs.",
		"They say everyone on this island eats well. I don't!",
		"When do we get some real food on this island?",
	},
	care = { "No good health care",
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
	},
	safety = { "Unsafe",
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
	},
	back = { "Back in need",
		"Things were finally going well, and now this.",
		"I really thought my bad days were over.",
		"I can't believe I'm right back where I started.",
		"It was good while it lasted.",
		"They helped me once. Can they do it again?",
		"Here we go again...",
	},
	liberty = { "Not free",
		"I keep my opinions to myself these days.",
		"I love El Presidente! Did the police hear that?",
		"Freedom of speech is guaranteed. Freedom after speech, less so.",
		"I looked over my shoulder before thinking this.",
		"I whisper everything now, even when I'm alone.",
		"Somebody opens all my letters before I get to them.",
		"Why bother voting? We all know who is going to win.",
		"I never talk about the government with the neighbors.",
	},
	fun_priced = { "Cannot afford fun",
		"It costs ${price} to get in? I only make ${pay}!",
		"I listen to the music from outside. It's free.",
		"I can't pay ${price} for one night out!",
		"Everyone is out having fun, and I can't afford it.",
		"Fun starts at ${price}. I stop at ${pay}.",
		"All the fun on this island is for rich people!",
	},
	fun_none = { "Nothing to do",
		"There's nothing to do here but work and sleep.",
		"I watched the tide come in. That was my whole evening.",
		"For fun, I sit. Sometimes I stand.",
		"Why doesn't somebody open a cantina on this island?",
		"Nothing exciting ever happens on this island!",
	},
	fun = { "Bored",
		"I haven't had a good time in ages.",
		"I'm so bored that I started talking to the chickens.",
		"I could really use a dance, or at least a drink.",
		"A tourist asked me what's fun here. I had no idea.",
		"I went out last night. I was home by eight.",
		"The same songs and the same people, every single night!",
		"I live on a holiday island and I still need a holiday!",
	},
	faith_none = { "No church",
		"There's no church, so I just pray at home.",
		"My sins are piling up and there's no priest!",
		"A church would be nice. I'd even sit at the front.",
		"I pray out loud. People think I'm talking to myself.",
		"How can a whole island not have a church?",
	},
	faith = { "Missing church",
		"The church was full again, so I prayed outside.",
		"We need a bigger church. I can never get a seat.",
		"I got to church late and had to stand the whole time.",
		"I haven't confessed in months. It's a long list.",
		"Mass is always over before I can get there.",
		"I keep meaning to go to church, but I never make it.",
	},
	job = { "Unhappy at work",
		"All day at work I dream about the beach.",
		"My job is boring and my boss is even worse.",
		"I work at the {work}. I'd rather not talk about it.",
		"There must be easier ways to earn ${pay}!",
		"I thought my shift would never end today.",
		"I'm good at my job. That's the sad part.",
	},
	surroundings = { "Dirty surroundings",
		"I can taste the air here. That can't be good.",
		"I hung out white sheets and they came back gray!",
		"I remember when you could see the hills from here.",
		"Something is always burning around here.",
		"The fish taste like the factory now.",
		"The smoke makes me cough all night long.",
	},
	respect = { "No respect for El Presidente",
		"I waved at El Presidente and got nothing back.",
		"I'd like to give El Presidente a piece of my mind!",
		"My portrait of El Presidente hides a hole in the wall.",
		"I have some suggestions for El Presidente. A lot of them!",
		"I only clap at the speeches because everyone else does.",
	},
	housing = { "Poor housing",
		"The wind blows right through my walls.",
		"My roof is going to fall on my head one day!",
		"There are eleven of us living in two rooms!",
		"I have a home, but it's not a good one.",
		"The landlord says the damp is included in the rent.",
		"My home is so small that I can't stand up straight.",
	},
	content = { "Content",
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
	},
}
-- a child's mind: the needs a child knows about
local MIND_CHILD = {
	home = { "Without a home",
		"Mama says we're on a list for a house. When is it our turn?",
		"There's a hole in our roof and the rain gets on my bed.",
		"Papa says it's bad that I can see the stars from my bed.",
		"Papa made our house out of old boards.",
	},
	food = { "Hungry",
		"I'm hungry. Mama says there will be food tomorrow.",
		"I drew a picture of a big dinner, and now I'm even hungrier.",
		"I asked Mama for more, but there wasn't any.",
	},
	care = { "No good health care",
		"I keep coughing. When is the doctor coming?",
		"Grandma put smelly stuff on my chest. It didn't help.",
	},
	safety = { "Unsafe",
		"I'm not allowed outside after dark. It's not fair!",
		"Mama holds my hand very tight when we walk home.",
	},
	content = { "Content",
		"I caught a crab today and named him General!",
		"I'm going to be El Presidente when I grow up. Or a pirate!",
		"No school today! Best day of my life!",
		"I ate five mangoes today, all by myself!",
		"I'm the fastest runner on my whole street!",
		"Mama says I'm growing like a weed.",
		"I found the best stick in the whole world!",
		"When I grow up I want a hat like El Presidente's.",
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

local function shown_name(o)	-- what the game calls a building
	local name = o and o.display_name
	if type(name) == "string" and name ~= "" then
		local ok, text = pcall(Translate, name)
		if ok and type(text) == "string" and text ~= "" then return text end
	end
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

local NEEDS = { "home", "work", "food", "care", "safety" }
local FEELINGS = {	-- the feeling, and the state it puts on a person's mind
	{ "Liberty", "liberty" }, { "Entertainment", "fun" }, { "Religion", "faith" }, { "JobSatisfaction", "job" },
	{ "Environment", "surroundings" }, { "Respect", "respect" }, { "Housing", "housing" },
}

-- Everything a line may want to know about the person: st.need (one of the five, or nothing), st.mind (the state
-- on their mind, or nothing), st.words (what goes into the braces), st.seed (the same number for the same person).
local function look_at(c)
	local st = { seed = seed_of(c), words = {} }
	local people = rawget(_G, "g_T4PEOPLE")
	local line = type(people) == "table" and type(people.poor_below) == "number" and people.poor_below or 40
	local hp = type(c.happiness) == "table" and c.happiness or {}
	local function low(h) return type(hp[h]) == "number" and hp[h] < line end
	local home = c.home
	local no_home = (not home) or home:IsKindOf("Shack")
	st.child = c.is_child and true or false
	local w = st.words
	local pay = c:GetSalary()
	if type(pay) == "number" and pay > 0 then w.pay = pay end
	w.work = shown_name(c.workplace)
	-- the five needs, as the people page counts them
	local need
	if no_home then need = "home"
	elseif c:IsKindOf("Unemployed") then need = "work"
	elseif low("FoodQuality") then need = "food"
	elseif low("HealthCare") then need = "care"
	elseif low("CrimeSafety") then need = "safety" end
	st.need = need
	local mind = need
	if need then
		-- the people page's record of this person, if that file is counting
		local d = rawget(_G, "g_T4PeopleData")
		if type(d) == "table" and type(d.P) == "table" then
			local p = d.P[c]
			local since = type(p) == "table" and p[need]
			if type(since) == "number" and type(d.month) == "number" then
				local wait = d.month - since + 1
				if wait >= 2 then w.months = months_text(wait) end
				if p["was_" .. need] and not st.child then mind = "back" end
			end
			local many = type(d.now) == "table" and d.now[need]
			if type(many) == "number" and many >= 3 then w.many = many end
		end
	elseif not st.child then
		-- the feeling the person is least happy with
		local worst
		for i = 1, #FEELINGS do
			local h = FEELINGS[i][1]
			if low(h) and (not worst or hp[h] < hp[worst[1]]) and not (h == "Housing" and no_home) then worst = FEELINGS[i] end
		end
		if worst then
			mind = worst[2]
			if mind == "fun" then
				local price = door_price("Fun")
				if not price then
					mind = "fun_none"
				elseif w.pay and w.pay < price then
					mind, w.price = "fun_priced", price
				end
			elseif mind == "faith" and not door_price("Faith") then
				mind = "faith_none"
			end
		end
	end
	if not mind then
		local ok, all = pcall(c.GetOverallHappiness, c)
		if ok and type(all) == "number" and all >= 60 then mind = "content" end
	end
	st.mind = mind
	return st
end

-- "{pay}" and the like; nothing when a word is missing
local function fill(text, words)
	local missing = false
	local out = string.gsub(text, "{(%w+)}", function(k)
		local v = words[k]
		if v == nil then missing = true return "" end
		return tostring(v)
	end)
	if not missing then return out end
end

-- one line out of a list, the same one for the same number; a line that cannot be filled in gives way to the next
local function pick(list, first, n, words)
	local count = #list - first + 1
	if count < 1 then return end
	for try = 0, count - 1 do
		local text = fill(list[first + (n + try) % count], words)
		if text then return text end
	end
end

local function month_now()
	local len = rawget(_G, "MonthLength")
	return type(len) == "number" and len > 0 and GameTime() / len or 0
end

local function mind_line(c, st)
	local bank = st.child and MIND_CHILD or MIND
	local entry = bank[st.mind]
	if not entry and st.mind == "back" then entry = bank[st.need] end
	if not entry then return end
	local words = st.words
	local text = pick(entry, 2, st.seed + month_now(), words)
	if not text then return end
	local label = entry[1]
	if st.mind == "back" and MIND[st.need] then label = label .. ", " .. string.lower(MIND[st.need][1]) end
	if words.months and st.need then label = label .. ": " .. words.months end
	return "(" .. label .. ") " .. text
end

---------------------------------------------------------------------------------------------------
-- the thought the panel asks for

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

local function lines_for(c, id)
	if id == "going to work" then
		for i = 1, #GOING_TO_WORK do
			if c:IsKindOf(GOING_TO_WORK[i][1]) then return GOING_TO_WORK[i], 2 end
		end
	end
	local list = MORE[id]
	if list then return list, 1 end
end

-- the last person looked at, so that the eight lines of one panel are written from one look
local seen_who, seen_when, seen = false, false, false
local function state_of(c)
	local now = GameTime()
	if seen_who ~= c or seen_when ~= now then
		local st = look_at(c)
		st.line = G.on_my_mind and st.mind and mind_line(c, st) or false
		seen_who, seen_when, seen = c, now, st
	end
	return seen
end

local function thought(c, index, game)
	if G.test_fail then return G.test_fail.made_to_fail.on_purpose end	-- only a test sets this (true: a real error)
	local st = state_of(c)
	if st.line then
		if index == 1 then return st.line end
		index = index - 1
	end
	local log, max = c.thoughts, c.MaxThoughtsLog
	if not log or index > max then return end
	local slot = 1 + (max + c.thoughts_index - index) % max
	local id = log[slot]
	if not id then return end
	local list, first = lines_for(c, id)
	local own = EventToText[id]
	local n_own = type(own) == "table" and #own or (own and 1 or 0)
	local n_ours = list and (#list - first + 1) or 0
	if n_own + n_ours < 2 then return game(c, index) end
	local n = (st.seed + slot * 7919) % (n_own + n_ours)
	if n < n_own then
		local text = type(own) == "table" and own[n + 1] or own
		if type(text) ~= "string" then return game(c, index) end
		return Translatef(text)
	end
	local text = pick(list, first, n - n_own, st.words)
	if not text then return game(c, index) end
	-- a few words more on the newest line about going somewhere, for one person in two
	if st.tail_slot == nil then
		st.tail_slot = false
		for i = 1, max do
			local s = 1 + (max + c.thoughts_index - i) % max
			if TAIL_IDS[log[s] or false] then st.tail_slot = s break end
		end
	end
	if slot == st.tail_slot and (st.seed + slot) % 2 == 0 then
		local tails = TAILS[st.need or (st.mind == "content" and "content") or ""]
		if tails and not (st.need == "food" and id == "going to satisfy need: Food") then text = text .. " " .. tails[1 + (st.seed + slot * 13) % #tails] end
	end
	return label_of(id) .. text
end

local unit_hooked = false
local function games_own(fn)
	local hops = 0
	while G.inner[fn] and hops < 20 do fn, hops = G.inner[fn], hops + 1 end
	return fn
end
local function wrap_thoughts()
	local unit = rawget(_G, "Unit")
	local get = type(unit) == "table" and rawget(unit, "GetThought")
	if type(get) ~= "function" or unit_hooked == unit then return end
	unit_hooked = unit
	get = games_own(get)
	local ours = function(self, index, ...)
		if G.thoughts and not G.stopped and type(index) == "number" and rawget(_G, "EventToText")
			and self.people_group == "Tropicans" and type(self.happiness) == "table" then
			local ok, text = pcall(thought, self, index, get)
			if ok then return text end
			fail(text)
		end
		return get(self, index, ...)
	end
	G.inner[ours] = get
	unit.GetThought = ours
end

-- for a test: what the panel would show for a person (newest first), and what the game alone would show
function T4CitizenThoughts(c)
	local unit = rawget(_G, "Unit")
	local get = games_own(unit.GetThought)
	local ours, games = {}, {}
	for i = 1, c.MaxThoughtsLog do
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
-- for a test: the line on a person's mind right now (nothing when there is none), and the state it comes from
function T4CitizenMind(c)
	local st = look_at(c)
	return st.mind and mind_line(c, st), st.mind, st.need
end
-- for a test: every way this person could say one of the game's ids right now (ours only, filled in)
function T4CitizenWays(c, id)
	local st, out = look_at(c), {}
	local list, first = lines_for(c, id)
	for i = first or 1, list and #list or 0 do
		out[#out + 1] = fill(list[i], st.words) or ("[not said: " .. list[i] .. "]")
	end
	return out
end
-- for a test: how much there is to say
function T4CitizenBank()
	local ids, lines, minds = 0, 0, 0
	for _, list in pairs(MORE) do ids, lines = ids + 1, lines + #list end
	for i = 1, #GOING_TO_WORK do lines = lines + #GOING_TO_WORK[i] - 1 end
	for _, list in pairs(TAILS) do lines = lines + #list end
	for _, list in pairs(MIND) do minds = minds + #list - 1 end
	for _, list in pairs(MIND_CHILD) do minds = minds + #list - 1 end
	return ids, lines, minds
end

---------------------------------------------------------------------------------------------------
-- names
--
-- More entries for the game's lists (names.lua: Names[language].Male, .Female, .Family). A name the list
-- already has is not added twice. The Spanish lists are the ones Tropicans and their neighbors are named from;
-- the American ones name every second tourist.

local MORE_NAMES = {
	Spanish = {
		Male = {
			-- names a grandfather had
			"Anacleto", "Apolinar", "Bartolo", "Bonifacio", "Candelario", "Casimiro", "Cayetano", "Ceferino", "Cipriano",
			"Crescencio", "Dionisio", "Eleuterio", "Epifanio", "Eustaquio", "Evaristo", "Fulgencio", "Gumersindo",
			"Hermenegildo", "Hilario", "Indalecio", "Leocadio", "Macario", "Melquiades", "Nepomuceno", "Nicanor",
			"Olegario", "Pancracio", "Pascual", "Policarpo", "Primitivo", "Procopio", "Prudencio", "Remigio",
			"Robustiano", "Saturnino", "Serapio", "Sinforoso", "Telesforo", "Tiburcio", "Toribio", "Venancio",
			"Wenceslao", "Zacarias", "Zenon",
			-- names a father heard on the radio
			"Washington", "Jefferson", "Franklin", "Edison", "Darwin", "Newton", "Homero", "Socrates", "Aristoteles",
			"Napoleon", "Lenin", "Elvis", "Usnavy", "Yosvani", "Yunior", "Maikel", "Osmani", "Yoandri",
		},
		Female = {
			"Agapita", "Anacleta", "Bartola", "Benigna", "Brigida", "Candelaria", "Casilda", "Cayetana", "Clotilde",
			"Crescencia", "Dominga", "Dorotea", "Eduviges", "Eufemia", "Eufrasia", "Eulalia", "Eustaquia", "Faustina",
			"Filomena", "Genoveva", "Gertrudis", "Gumersinda", "Herminia", "Hortensia", "Leocadia", "Macaria",
			"Maximina", "Nicanora", "Obdulia", "Pancracia", "Pascuala", "Petronila", "Policarpa", "Primitiva",
			"Prudencia", "Remedios", "Restituta", "Robustiana", "Saturnina", "Sinforosa", "Tiburcia", "Transito",
			"Ursula", "Venancia", "Visitacion", "Zenaida", "Zoila",
			"Libertad", "America", "Victoria", "Angustias", "Socorro", "Consuelo", "Milagros", "Esperanza", "Caridad",
			"Usnavi", "Yusimi", "Yadira", "Yamile", "Dayami", "Leidy", "Yoani", "Mileidy", "Yanet", "Odalys", "Madeinusa",
		},
		Family = {
			-- family names people really have
			"Cabeza de Vaca", "Ladron de Guevara", "Verdugo", "Calvo", "Gordo", "Delgado", "Feo", "Bello", "Bueno", "Malo",
			"Alegre", "Bravo", "Manso", "Leal", "Valiente", "Cortes", "Rubio", "Seisdedos", "Matamoros", "Buenrostro",
			"Cienfuegos", "Bocanegra", "Barriga", "Paniagua", "Vinagre", "Buenavida", "Buendia", "Caballero", "Escudero",
			"Hidalgo", "Marques", "Conde", "Duque", "Rey", "Infante", "Obispo", "Abad", "Sacristan", "Guerra", "Paz",
			-- and some that only Tropico has
			"Del Ron", "De la Siesta", "De la Hamaca", "Machete", "Papaya", "Mojito", "Caramba", "Guapo", "Bongo",
			"Tabaco", "Bigotes", "Panza", "Sinsombrero", "Pocapaga", "Malapaga", "Dormilon", "Bailon", "Comilon",
			"Parrandero", "Tranquilo",
		},
	},
	American = {
		Male = { "Chip", "Chuck", "Biff", "Skip", "Tripp", "Buck", "Hank", "Earl", "Gus", "Mort", "Herb", "Norm", "Walt", "Wilbur" },
		Female = { "Peggy", "Midge", "Trudy", "Dot", "Flo", "Bunny", "Mitzi", "Babs", "Gladys", "Myrtle", "Edna", "Mabel" },
		Family = { "Fannypack", "Sunburn", "Moneybags", "Overpacker", "Biggs", "Tipwell", "Snapshot", "Lobsterback",
			"Longlunch", "Checkout" },
	},
}

-- A first name and a family name that belong together. Spanish ones are said aloud to be heard; the American
-- ones are for the tourists.
local JOKES = {
	Spanish = {
		Male = {
			{ "Armando", "Paredes" }, { "Armando", "Bronca" }, { "Aquiles", "Baeza" }, { "Elmer", "Curio" },
			{ "Esteban", "Quito" }, { "Alan", "Brito" }, { "Elvis", "Tek" }, { "Aitor", "Tilla" }, { "Omar", "Garita" },
			{ "Mario", "Neta" }, { "Elton", "Tito" }, { "Juan", "Tanamera" }, { "Domingo", "Feriado" },
			{ "Santos", "Cielos" }, { "Angel", "Caido" }, { "Justo", "Tiempo" }, { "Casimiro", "Buenavista" },
			{ "Maximo", "Esfuerzo" }, { "Modesto", "Sueldo" }, { "Prudencio", "Callado" }, { "Severo", "Castigo" },
			{ "Inocencio", "Culpable" }, { "Amado", "Lider" }, { "Generoso", "Soborno" }, { "Segundo", "Lugar" },
			{ "Primitivo", "Moderno" }, { "Bienvenido", "Turista" }, { "Pascual", "Quiera" }, { "Salvador", "Naufragio" },
			{ "Fortunato", "Pobre" }, { "Placido", "Ruido" }, { "Librado", "Preso" }, { "Benigno", "Malo" },
			{ "Leon", "Manso" }, { "Clemente", "Verdugo" }, { "Abundio", "Escaso" },
		},
		Female = {
			{ "Dolores", "Fuertes" }, { "Luz", "Cuesta" }, { "Lola", "Mento" }, { "Susana", "Oria" }, { "Elsa", "Pato" },
			{ "Elena", "Nito" }, { "Ana", "Conda" }, { "Aurora", "Boreal" }, { "Rosa", "Espinosa" }, { "Blanca", "Nieves" },
			{ "Estela", "Gartija" }, { "Zoila", "Vaca" }, { "Elba", "Lazo" }, { "Elsa", "Capunta" }, { "Helen", "Chufe" },
			{ "Soledad", "Compania" }, { "Paz", "Guerra" }, { "Remedios", "Caseros" }, { "Esperanza", "Perdida" },
			{ "Socorro", "Urgente" }, { "Milagros", "Pendientes" }, { "Angustias", "Diarias" }, { "Prudencia", "Extrema" },
			{ "Victoria", "Segura" }, { "Libertad", "Condicional" }, { "Dulce", "Amargo" }, { "Caridad", "Ajena" },
			{ "Consuelo", "Escaso" }, { "Clara", "Oscura" }, { "Alba", "Tarde" }, { "Luz", "Apagada" },
			{ "Amparo", "Ninguno" }, { "Felicidad", "Breve" }, { "Bienvenida", "Turista" },
		},
	},
	American = {
		Male = {
			{ "Rich", "Mann" }, { "Bill", "Overdue" }, { "Rusty", "Nail" }, { "Sonny", "Day" }, { "Will", "Power" },
			{ "Justin", "Time" }, { "Barry", "Cuda" }, { "Al", "Fresco" }, { "Cliff", "Hanger" }, { "Chuck", "Wagon" },
			{ "Stan", "Still" }, { "Mark", "Down" }, { "Phil", "Graves" }, { "Jim", "Shorts" }, { "Tad", "Pole" },
		},
		Female = {
			{ "Sandy", "Beach" }, { "Holly", "Day" }, { "Summer", "Breeze" }, { "Penny", "Wise" }, { "Crystal", "Waters" },
			{ "Paige", "Turner" }, { "Robin", "Banks" }, { "Ella", "Vator" }, { "Anna", "Conda" }, { "Misty", "Waters" },
			{ "Coral", "Reef" }, { "Marina", "Dock" }, { "Rose", "Bush" }, { "Olive", "Branch" }, { "Sue", "Venir" },
		},
	},
}

local function loc(text)	-- the way the game stores a name the player types in (HGE/core/lib.lua, AddLocID)
	return "[[][" .. text .. "][]]"
end

local names_added = 0
local function add_names()
	local all = rawget(_G, "Names")
	if type(all) ~= "table" or not G.names or G.stopped then return end
	for language, groups in pairs(MORE_NAMES) do
		local lists = all[language]
		if type(lists) == "table" and not rawget(lists, "t4citizens") then
			for group, more in pairs(groups) do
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
	end
end

local function joke_name(unit)
	local one_in = G.joke_names or 0
	if one_in < 1 or AsyncRand(one_in) ~= 0 then return end
	local nations = rawget(_G, "Nations")
	local nation = type(nations) == "table" and nations[unit.origin]
	local list = JOKES[nation and nation.language or "Spanish"]
	list = list and list[unit.gender]
	if not list or #list == 0 then return end
	local name = list[1 + AsyncRand(#list)]
	unit.name, unit.family_names = loc(name[1]), loc(name[2])
	return true
end

local function wrap_names()
	local fn = rawget(_G, "NameUnit")
	if type(fn) ~= "function" or G.inner[fn] then return end
	local ours = function(unit, ...)
		fn(unit, ...)
		if G.names and not G.stopped then
			local ok, err = pcall(joke_name, unit)
			if not ok then fail(err) end
		end
	end
	G.inner[ours] = fn
	rawset(_G, "NameUnit", ours)
end

-- for a test: how many names were added to the game's lists, and how many pairs there are
function T4CitizenNames()
	local pairs_ = 0
	for _, by in pairs(JOKES) do
		for _, list in pairs(by) do pairs_ = pairs_ + #list end
	end
	return names_added, pairs_
end

---------------------------------------------------------------------------------------------------

local function hook()
	local ok, err = pcall(wrap_thoughts)
	if not ok then fail(err) end
	ok, err = pcall(add_names)
	if not ok then fail(err) end
	ok, err = pcall(wrap_names)
	if not ok then fail(err) end
end

function OnMsg.ClassesGenerate()
	hook()
end

function OnMsg.Autorun()
	hook()
	local unit = rawget(_G, "Unit")
	print("[T4CITIZENS] thoughts " .. tostring(G.thoughts and unit_hooked == unit and unit ~= nil) .. ", names added " ..
		tostring(names_added) .. ", paired names " .. tostring(G.inner[rawget(_G, "NameUnit")] ~= nil))
end

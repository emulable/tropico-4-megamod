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


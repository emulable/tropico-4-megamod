-- A built set inside the city: the strip. The long avenue through the middle of Heaven Island 2, west of the big
-- crossing, as it is in the save but with its apartment blocks, clinic, offices and garage taken away and places to
-- go out put up instead, set back a little so that there is a wide pavement for people. The road stays.
-- test-scripts/lib/stage.lua says what each line means. Every place is in centimeters from `origin`, which is the crossing:
-- one stands there and looks west down the avenue, x is to the right (north) and y comes toward the viewer.
--   bash tools/beside.sh <test copy> 8 ref-set-strip
-- For a look at it in daylight add: rules = { sky = "h12" }
return {
	save = "Heaven Island 2",
	origin = { 154199, 74100 }, backdrop = { 129300, 74100 },
	clear = { { -3000, -24450, -600, -450 }, { -4400, -24450, -600, -22800 }, { 600, -24450, 2950, -850 } },
	keep = { "MuseumOfModernArt" },
	paving = { { "square1", 500, -24500, 1250, -500 }, { "square1", -1250, -24500, -500, -500 } },
	rows = {
		-- the south side, on the viewer's left, from the crossing westward
		{ from = { -1100, -600 }, to = { -1100, -24400 }, facing = "right", gap = 250,
			"Nightclub", "Cabaret", { "MovieTheater", door = 2 }, "LuxuryHotel", "Casino", "GourmetRestaurant", "Spa",
			"SkyscraperHotel", "SouvenirShop", "Hotel" },
		-- the north side, in two parts: the museum of modern art between them stays where it is
		{ from = { 1100, -900 }, to = { 1100, -4700 }, facing = "left", gap = 250, "Casino", "Pub" },
		{ from = { 1100, -7500 }, to = { 1100, -24400 }, facing = "left", gap = 250,
			"SkyscraperHotel", "Cabaret", "Nightclub", "Casino", "Hotel", { "MovieTheater", door = 2 }, "GourmetRestaurant" },
	},
	people = {
		{ "doors", 7 },
		{ "sit", "*", 5 },
		{ "mingle", 560, -24000, 1000, -700, 90 },
		{ "mingle", -1000, -24000, -560, -700, 90 },
	},
	views = {
		-- from the street, in first person: { x, y, look at x, look at y, pitch }
		{ name = "strip_first", street = { 0, -300, 0, -24000, 6 } },
		{ name = "strip_first_far", street = { 150, -9000, 0, -24000, 7 } },
		{ name = "strip_pavement", street = { -800, -1500, -300, -20000, 8 } },
		{ name = "strip_first_back", street = { 0, -23500, 0, 0, 6 } },
		-- from a balcony over the crossing
		{ name = "strip_high", eye = { 0, 2500, 2200 }, at = { 0, -9000, 600 } },
		-- from the air: the avenue as a slanting line with the lit fronts of one side, and straight down with the road upright
		{ name = "strip_diagonal", eye = { 2700, 600, 3600 }, at = { -700, -9500, 300 } },
		{ name = "strip_diagonal_south", eye = { -3000, 900, 3800 }, at = { 500, -9500, 300 } },
		{ name = "strip_plan", eye = { 0, -9400, 11000 }, at = { 0, -10000, 0 } },
	},
}

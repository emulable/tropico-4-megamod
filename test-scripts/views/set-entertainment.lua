-- A built set: a court for going out in the evening, on the open ground between the city and the south beach.
-- The cabaret stands in the middle of the back row with the pub and the fine restaurant beside it; the cinema and a
-- cocktail bar close the left side, the nightclub and a small restaurant the right; a little park fills the middle.
-- No road anywhere. test-scripts/lib/stage.lua says what each line means. Every place is in centimeters from `origin`,
-- x to the right and y toward the viewer, with the city straight behind.
--   bash tools/beside.sh <test copy> 8 ref-set-entertainment
-- For a look at it in daylight add: rules = { sky = "h12" }
return {
	save = "Heaven Island 2",
	origin = { 175500, 124000 }, backdrop = { 149400, 79500 },
	paving = { { "square1", -4900, -3900, 5700, 3550 } },
	buildings = {
		-- the back row, doors to the front (people below name these by their number: 1 to 7)
		{ "Cabaret", 0, -2200, "front" },
		{ "Pub", -1800, -2050, "front" },
		{ "GourmetRestaurant", 2150, -1820, "front" },
		-- the sides, doors to the middle. (The small restaurant's door is in its one bare wall: that goes outward.)
		{ "Restaurant", 3900, 2300, "right" },
		{ "CocktailBar", -3880, 2400, "right" },
		{ "Nightclub", 4400, 300, "left" },
		{ "MovieTheater", -4140, -300, "right", door = 2 },	-- (its second door is the one under the sign)
		-- the park: a fountain with benches round it (9 to 14), a flowering tree, flower beds
		{ "FountainBig", 0, 1150 },
		{ "BeachPropsBench_01_decor", 850, 1150, { 0, 1150 } }, { "BeachPropsBench_01_decor", 425, 1886, { 0, 1150 } },
		{ "BeachPropsBench_01_decor", -425, 1886, { 0, 1150 } }, { "BeachPropsBench_01_decor", -850, 1150, { 0, 1150 } },
		{ "BeachPropsBench_01_decor", -425, 414, { 0, 1150 } }, { "BeachPropsBench_01_decor", 425, 414, { 0, 1150 } },
		{ "DLC_Garden_01", -2000, 1300 }, { "DLC_Garden_02", 2050, 1350 },
		{ "Statues_02", -1250, 100 }, { "Statues_05", 1250, 100 },
		-- pots by the cabaret's door, palms in the corners
		{ "StreetPots_01", -520, -650 }, { "StreetPots_01", 520, -650 },
		{ "StreetPots_07", -2950, -1750 }, { "StreetPots_09", 3800, -1400 },
		{ "StreetPots_04", -2700, 3420 }, { "StreetPots_06", 3450, 3450 },
		-- and palms behind the back row, so that the roofs do not stand against bare sand
		{ "StreetPots_09", -3500, -3600 }, { "StreetPots_08", -2300, -3500 }, { "StreetPots_07", -1000, -3600 },
		{ "StreetPots_09", 1050, -3600 }, { "StreetPots_08", 2400, -3400 }, { "StreetPots_07", 3900, -3500 },
	},
	people = {
		-- a crowd at the cabaret's door, and two of the house to greet it
		{ "watch", 0, -650, 0, -1200, 9, models = { "Banker", "Journalist_F", "Tourist_M", "Tourist_F", "Student_M", "Student_F", "Professor", "Retiree_M", "Retiree_F" } },
		{ "one", -160, -1050, "Showgirl", "idle", 90 }, { "one", 170, -1030, "Showgirl", "talk", 80 },
		-- outside the pub and the restaurants
		{ "chat", -1900, -800, 4 }, { "chat", -1300, -700, 3 }, { "chat", 2000, -850, 3 }, { "chat", 2700, -700, 2 },
		{ "chat", -2950, 2500, 3 }, { "chat", 3000, 2500, 3 }, { "one", -1480, -1020, "Barmaid", "idleTray", 70 },
		-- waiting to get into the nightclub, and three who have started already
		{ "watch", 3050, 300, 3400, 300, 8, models = { "SpringBreak_Tourist_M", "SpringBreak_Tourist_F", "Student_M", "Student_F", "Tourist_M", "Tourist_F" } },
		{ "one", 2900, 1050, "TouristSlob_M", "dance", { 3100, 1200 } }, { "one", 3100, 1200, "TouristSlob_F", "dance", { 2900, 1050 } },
		{ "one", 3050, 900, "SpringBreak_Tourist_F", "cheer", { 2950, 1100 } },
		-- and into the cinema
		{ "watch", -2950, -300, -3300, -300, 7 },
		-- by the fountain
		{ "one", 640, 1750, "Mother", "idle", { 0, 1150 } }, { "one", 560, 1690, "Child_M", "cheer", { 0, 1150 } },
		{ "one", -610, 640, "Retiree_M", "idle", { 0, 1150 } }, { "one", -540, 580, "Child_F", "idle", { 0, 1150 } },
		-- at the tables and on the benches
		{ "sit", 2, 8 }, { "sit", 3, 12 }, { "sit", 4, 8 }, { "sit", 5, 6 },
		{ "sit", 9, 2 }, { "sit", 10, 2 }, { "sit", 11, 1 }, { "sit", 12, 2 }, { "sit", 13, 2 }, { "sit", 14, 1 },
		-- and everybody else, coming and going
		{ "mingle", -2800, -1000, 2800, 0, 46 },
		{ "mingle", -3200, 300, -2850, 2600, 8 },
		{ "mingle", 2800, -300, 3250, 2600, 8 },
		{ "mingle", -2800, 2250, 2800, 3300, 44 },
		{ "mingle", -1450, 150, -1000, 2200, 10 },
		{ "mingle", 1000, 150, 1450, 2200, 10 },
	},
	views = {
		{ name = "street_high", eye = { 0, 5600, 1900 }, at = { 0, -300, 400 } },
		{ name = "street_low", eye = { -900, 3900, 300 }, at = { -100, -600, 520 } },
		{ name = "corner", eye = { 3900, 4300, 1500 }, at = { -600, -300, 300 } },
		{ name = "above", eye = { 0, 2400, 7000 }, at = { 0, 300, 0 } },
		{ name = "cabaret", eye = { 850, 350, 300 }, at = { -50, -1250, 500 } },
		{ name = "pub", eye = { -700, -150, 330 }, at = { -1900, -1700, 250 } },
		{ name = "park", eye = { -2700, 2500, 550 }, at = { 300, 900, 200 } },
		{ name = "cinema", eye = { -1500, -100, 380 }, at = { -3700, -300, 500 } },
		{ name = "cocktails", eye = { -2600, 3350, 400 }, at = { -3700, 1300, 250 } },
		{ name = "nightclub", eye = { 1300, 250, 400 }, at = { 3600, 350, 520 } },
		{ name = "restaurant", eye = { 2500, 3100, 340 }, at = { 3800, 2300, 250 } },
	},
}

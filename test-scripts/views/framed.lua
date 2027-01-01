-- Parts of the city from the air, each framed after a rule that good aerial photographs of cities follow; the line
-- above each view says which. Heaven Island 2, in the last sunlight of the day: long shadows, warm walls, color in the
-- sky. framed-night.lua is the same at night.
--   bash tools/beside.sh <test copy> 8 ref-framed
return {
	save = "Heaven Island 2",
	rules = { sky = "h18" },
	views = {
		-- straight down, for what has a large footprint: the palace in the middle with its avenue level below it
		{ name = "palace_plan", eye = { 164840, 72700, 21000 }, at = { 164840, 72000, 9730 } },
		-- straight down: the stadium
		{ name = "stadium_plan", eye = { 154395, 106000, 25500 }, at = { 154395, 105459, 9730 } },
		-- a street as the line that leads the eye: the row of hotels running up to the statue on the rock
		{ name = "hotel_row", eye = { 127300, 91500, 13800 }, at = { 126300, 72000, 11000 } },
		-- the tall thing off to one side and all of it in the picture, no horizon: the needle with the wheel
		{ name = "needle_wheel", eye = { 130500, 103700, 27000 }, at = { 141600, 90900, 12300 } },
		-- near, middle and far: the roller coaster and the water park, slanting across the picture
		{ name = "water_park", eye = { 163000, 70500, 16500 }, at = { 157300, 61500, 9730 } },
		-- the horizon a third of the way down, the towers against the evening sky
		{ name = "skyline_sunset", eye = { 175000, 80000, 14500 }, at = { 141000, 90000, 9000 } },
	},
}

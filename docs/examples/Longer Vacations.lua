-- Tourists can stay longer before they fly home. An example to copy: one option in Mod Options, page Other Mods.
--
-- Put this file into %APPDATA%\Tropico 4\4K UI Scaling\Add-ons and start the game. The line above is what the page shows
-- about the file. Everything else about options is in TROPICO-4-MODDING-GUIDE.md, "Adding an option to Mod Options".

T4RulesExtra = rawget(_G, "T4RulesExtra") or {}
T4RulesExtra[#T4RulesExtra + 1] =
{
	id = "example_vacation",	-- your own name in front keeps it apart from other people's options
	name = "Tourist vacations",
	text = "How long tourists stay on your island.",
	steps = { { 11, "Default" }, { 18, "Longer" }, { 24, "Longest" } },	-- { value, text }; the first one is the game's own
	apply = function(months)
		TouristsVacationMonths = months	-- the game's own number (Classes/Units/Tourist.lua)
	end,
}

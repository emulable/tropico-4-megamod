local N = { "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf" }
local NTH = { "ersten", "zweiten", "dritten", "vierten", "fünften", "sechsten", "siebten", "achten", "neunten", "zehnten", "elften", "zwölften" }
local WHAT = { jobs = { "eine Stelle", "Stellen" }, moves = { "ein Umzug", "Umzüge" }, married = { "eine Hochzeit", "Hochzeiten" },
	baby = { "ein Baby", "Babys" }, robbed = { "ein Überfall", "Überfälle" }, arrested = { "eine Verhaftung", "Verhaftungen" },
	fired = { "eine Kündigung", "Kündigungen" },
	dead = { "eine Beerdigung", "Beerdigungen" }, protest = { "ein Protest", "Proteste" } }
local function number(n) return N[n] or tostring(n) end
local SAY = {
	names = true, number = number, keeps_capitals = true,
	times = function(n) return n == 1 and "einmal" or N[n] and N[n] .. "mal" or n .. "-mal" end,
	nth = function(n) return NTH[n] or n .. "." end,
	span = function(m)
		if m <= 1 then return "einen Monat", "einem Monat" end
		if m < 12 then return number(m) .. " Monate", number(m) .. " Monaten" end
		if m < 18 then return "ein Jahr", "einem Jahr" end
		if m < 24 then return "anderthalb Jahre", "anderthalb Jahren" end
		return number(m / 12) .. " Jahre", number(m / 12) .. " Jahren"
	end,
	hours = function(n) return number(n) .. " Stunden" end,
	counted = function(n, what) return n == 1 and WHAT[what][1] or number(n) .. " " .. WHAT[what][2] end,
	country = function(o) return ({ England = "England", US = "den USA", Germany = "Deutschland", Italy = "Italien", France = "Frankreich",
		Spain = "Spanien", USSR = "der Sowjetunion", Cuba = "Kuba", Jamaica = "Jamaika", ["Puerto Rico"] = "Puerto Rico", Haiti = "Haiti",
		Venezuela = "Venezuela", EU = "Europa", China = "China", ArabLeague = "dem Mittleren Osten" })[o] end,
	food = { Corn = "Mais", Papaya = "Papayas", Banana = "Bananen", Pineapple = "Ananas", Beef = "Rindfleisch",
		["Smoked Beef"] = "Räucherfleisch", ["Goat Cheese"] = "Ziegenkäse", Fish = "Fisch" },
	storm = { hurricane = "Hurrikane", tornado = "Tornados", tsunami = "Tsunamis", volcano = "Vulkanausbrüche", earthquake = "Erdbeben",
		drought = "Dürren" },
	mama = "Mama", papa = "Papa", but = ", aber ", both = ", und ", last = " und ", year = ": ",
	since = function(year) return "Seit " .. year .. ": " end,
	repeated = function(_, _, n, kind) return number(n) .. " " .. WHAT[kind][2] end,
	capital = { ["ä"] = "Ä", ["ö"] = "Ö", ["ü"] = "Ü" },
}
local YEAR = {
	open = { "In einem einzigen Jahr", "In zwölf Monaten" },
	fired = { "eine Kündigung" }, robbed = { "ein Überfall" }, arrested = { "eine Verhaftung" }, kin_arrested = { "eine Verhaftung in der Familie" },
	widowed = { "ein Todesfall", "der Tod von {late}" }, lost_child = { "der Tod meines Kindes" }, lost_parent = { "ein Trauerfall in der Familie" },
	cut = { "eine Lohnkürzung" }, raise = { "eine Lohnerhöhung" }, house = { "ein neues Zuhause" }, married = { "eine Hochzeit" },
	baby = { "ein Baby" }, job = { "eine neue Arbeit" }, graduated = { "ein Schulabschluss" },
	close_bad = { "Gut, dass es vorbei ist!", "Was kommt als Nächstes?", "Viel mehr halte ich nicht aus.", "Darauf brauche ich einen Rum." },
	close_good = { "Hoffentlich bleibt das so!", "So viel Glück!", "Daran könnte ich mich gewöhnen!" },
	close_mixed = { "Ich weiß nicht, ob ich lachen oder weinen soll.", "Was für ein Jahr!", "So ist das Leben." },
	close_life = { "Wo ist nur die Zeit geblieben?", "Das ist mein Leben bisher.", "Und ich bin noch nicht fertig!" },
}

local N = { "jeden", "dwa", "trzy", "cztery", "pięć", "sześć", "siedem", "osiem", "dziewięć", "dziesięć", "jedenaście", "dwanaście" }
local OF = { "jednego", "dwóch", "trzech", "czterech", "pięciu", "sześciu", "siedmiu", "ośmiu", "dziewięciu", "dziesięciu", "jedenastu", "dwunastu" }
local NTH = { "pierwszy", "drugi", "trzeci", "czwarty", "piąty", "szósty", "siódmy", "ósmy", "dziewiąty", "dziesiąty", "jedenasty", "dwunasty" }
local WHAT = { jobs = { "praca", "prace", "prac" }, moves = { "przeprowadzka", "przeprowadzki", "przeprowadzek" }, married = { "ślub", "śluby", "ślubów" },
	baby = { "dziecko", "dzieci", "dzieci" }, robbed = { "kradzież", "kradzieże", "kradzieży" }, arrested = { "aresztowanie", "aresztowania", "aresztowań" },
	fired = { "zwolnienie z pracy", "zwolnienia z pracy", "zwolnień z pracy" },
	dead = { "pogrzeb", "pogrzeby", "pogrzebów" }, protest = { "protest", "protesty", "protestów" } }
local function number(n) return N[n] or tostring(n) end
local function form(n) return n == 1 and 1 or n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 12 or n % 100 > 14) and 2 or 3 end	-- 1, 2-4, 5 and more
local ONE = { jobs = "jedna", moves = "jedna", robbed = "jedna", baby = "jedno", arrested = "jedno", fired = "jedno" }	-- the others are "jeden"
local TWO = { jobs = "dwie", moves = "dwie", robbed = "dwie" }	-- the others are "dwa"
local CHILDREN = { "jedno", "dwoje", "troje", "czworo", "pięcioro", "sześcioro", "siedmioro", "ośmioro", "dziewięcioro", "dziesięcioro" }
local function some(n, what)	-- "jeden ślub", "dwie prace", "troje dzieci"
	return (what == "baby" and CHILDREN[n] or n == 1 and ONE[what] or n == 2 and TWO[what] or number(n)) .. " " .. WHAT[what][form(n)]
end
local SAY = {
	names = true, number = tostring,
	times = function(n) return n == 1 and "raz" or number(n) .. " razy" end,
	nth = function(n) return NTH[n] or n .. "." end,
	span = function(m)
		if m <= 1 then return "miesiąc", "miesiąca" end
		if m < 12 then return number(m) .. (form(m) == 2 and " miesiące" or " miesięcy"), OF[m] .. " miesięcy" end
		if m < 18 then return "rok", "roku" end
		if m < 24 then return "półtora roku", "półtora roku" end
		local y = m / 12
		return number(y) .. (form(y) == 2 and " lata" or " lat"), (OF[y] or tostring(y)) .. " lat"
	end,
	hours = function(n) return n == 1 and "godzinę" or n == 2 and "dwie godziny" or number(n) .. (form(n) == 2 and " godziny" or " godzin") end,
	counted = some,
	age = function(n) return n .. (n == 1 and " rok" or form(n) == 2 and " lata" or " lat") end,
	country = function(o) return ({ England = "z Anglii", US = "ze Stanów Zjednoczonych", Germany = "z Niemiec", Italy = "z Włoch", France = "z Francji",
		Spain = "z Hiszpanii", USSR = "z ZSRR", Cuba = "z Kuby", Jamaica = "z Jamajki", Bahamas = "z Bahamów", ["Puerto Rico"] = "z Portoryko",
		Haiti = "z Haiti", Venezuela = "z Wenezueli", EU = "z Europy", China = "z Chin", ArabLeague = "z Bliskiego Wschodu" })[o] end,
	food = { Corn = "kukurydzę", Papaya = "papaje", Banana = "banany", Pineapple = "ananasy", Beef = "wołowinę",
		["Smoked Beef"] = "wędzoną wołowinę", ["Goat Cheese"] = "kozi ser", Fish = "ryby" },
	gone = { Corn = "kukurydzy", Papaya = "papai", Banana = "bananów", Pineapple = "ananasów", Beef = "wołowiny",
		["Smoked Beef"] = "wędzonej wołowiny", ["Goat Cheese"] = "koziego sera", Fish = "ryb" },
	storm = { hurricane = "huragany", tornado = "tornada", tsunami = "tsunami", volcano = "erupcje", earthquake = "trzęsienia ziemi", drought = "susze" },
	mama = "Mama", papa = "Tata", but = ", ale ", but_least = ", ale przynajmniej ", both = " i ", last = " i ", year = ": ",
	since = function(year) return "Od " .. year .. " roku: " end,
	repeated = function(_, _, n, kind) return some(n, kind) end,
	capital = { ["ś"] = "Ś", ["ż"] = "Ż", ["ź"] = "Ź", ["ł"] = "Ł", ["ć"] = "Ć", ["ó"] = "Ó" },
}
local YEAR = {
	open = { "W ciągu roku", "W jeden rok" },
	fired = { "zwolnienie z pracy" }, robbed = { "kradzież" }, arrested = { "aresztowanie" }, kin_arrested = { "aresztowanie w rodzinie" },
	widowed = { "śmierć ukochanej osoby" }, lost_child = { "śmierć dziecka" }, lost_parent = { "śmierć rodzica" },
	cut = { "obniżka pensji" }, raise = { "podwyżka" }, house = { "nowy dom" }, married = { "ślub" },
	baby = { "narodziny dziecka" }, job = { "nowa praca" }, graduated = { "koniec szkoły" },
	close_bad = { "Co jeszcze może pójść źle?", "Mam już dość.", "Muszę się napić." },
	close_good = { "Oby tak dalej!", "Ale mam szczęście!", "[Mógłbym|Mogłabym] się do tego przyzwyczaić!" },
	close_mixed = { "Nie wiem, czy śmiać się, czy płakać.", "Co za rok!", "Takie jest życie." },
	close_life = { "Kiedy to zleciało?", "To całe moje życie.", "A to jeszcze nie koniec!" },
}

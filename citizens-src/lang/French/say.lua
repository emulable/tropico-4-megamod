local N = { "un", "deux", "trois", "quatre", "cinq", "six", "sept", "huit", "neuf", "dix", "onze", "douze" }
local NTH = { "première", "deuxième", "troisième", "quatrième", "cinquième", "sixième", "septième", "huitième", "neuvième", "dixième", "onzième", "douzième" }
local WHAT = { jobs = { "un emploi", "emplois" }, moves = { "un déménagement", "déménagements" }, married = { "un mariage", "mariages" },
	baby = { "une naissance", "naissances" }, robbed = { "un vol", "vols" }, arrested = { "une arrestation", "arrestations" },
	dead = { "un enterrement", "enterrements" }, protest = { "une manifestation", "manifestations" } }
local function number(n) return N[n] or tostring(n) end
local SAY = {
	names = true, number = number,
	times = function(n) return n == 1 and "une fois" or number(n) .. " fois" end,
	nth = function(n) return NTH[n] or n .. "e" end,
	span = function(m)
		if m <= 1 then return "un mois" end
		if m < 12 then return number(m) .. " mois" end
		if m < 18 then return "un an" end
		if m < 24 then return "un an et demi" end
		return number(m / 12) .. " ans"
	end,
	hours = function(n) return n == 1 and "une heure" or number(n) .. " heures" end,
	counted = function(n, what) return n == 1 and WHAT[what][1] or number(n) .. " " .. WHAT[what][2] end,
	country = function(o) return ({ England = "d'Angleterre", US = "des Etats-Unis", Germany = "d'Allemagne", Italy = "d'Italie", France = "de France",
		Spain = "d'Espagne", USSR = "d'URSS", Cuba = "de Cuba", Jamaica = "de Jamaïque", Bahamas = "des Bahamas", ["Puerto Rico"] = "de Puerto Rico",
		Haiti = "d'Haïti", Venezuela = "du Venezuela", EU = "d'Europe", China = "de Chine", ArabLeague = "du Moyen-Orient" })[o] end,
	food = { Corn = "du maïs", Papaya = "des papayes", Banana = "des bananes", Pineapple = "de l'ananas", Beef = "du bœuf",
		["Smoked Beef"] = "du bœuf fumé", ["Goat Cheese"] = "du fromage de chèvre", Fish = "du poisson" },
	gone = { Corn = "de maïs", Papaya = "de papayes", Banana = "de bananes", Pineapple = "d'ananas", Beef = "de bœuf",
		["Smoked Beef"] = "de bœuf fumé", ["Goat Cheese"] = "de fromage de chèvre", Fish = "de poisson" },
	storm = { hurricane = "les ouragans", tornado = "les tornades", tsunami = "les tsunamis", volcano = "les éruptions",
		earthquake = "les séismes", drought = "les sécheresses" },
	mama = "Maman", papa = "Papa", but = ", mais ", but_least = ", mais au moins ", both = " et ", last = " et ", year = ", ",
	since = function(year) return "Depuis " .. year .. " : " end,
	repeated = function(what, times) return what .. " " .. times end,	-- "on m'a volé deux fois"
	capital = { ["é"] = "E", ["è"] = "E", ["ê"] = "E", ["à"] = "A", ["â"] = "A", ["ç"] = "C", ["î"] = "I", ["ô"] = "O" },	-- as the game writes them
}
local YEAR = {	-- "En un an, j'ai perdu mon travail et on m'a volé deux fois. J'ai besoin d'un verre."
	open = { "En un an", "En douze mois", "En une seule année" },
	fired = { "j'ai perdu mon travail" }, robbed = { "on m'a volé[|e]" }, arrested = { "on m'a arrêté[|e]" }, kin_arrested = { "un proche a été arrêté" },
	widowed = { "j'ai perdu l'amour de ma vie", "j'ai perdu {late}" }, lost_child = { "j'ai enterré mon enfant" }, lost_parent = { "j'ai perdu un parent" },
	cut = { "mon salaire a baissé" }, raise = { "j'ai eu une augmentation" }, house = { "j'ai déménagé" }, married = { "je me suis marié[|e]" },
	baby = { "j'ai eu un enfant" }, job = { "j'ai trouvé du travail" }, graduated = { "j'ai eu mon diplôme" },
	close_bad = { "Qu'est-ce qui m'attend encore ?", "Je n'en peux plus.", "J'ai besoin d'un verre." },
	close_good = { "Pourvu que ça dure !", "Quelle chance !", "Je pourrais m'y habituer !" },
	close_mixed = { "Je ne sais pas si je dois rire ou pleurer.", "Quelle année !", "C'est la vie." },
	close_life = { "Comme le temps passe !", "Voilà où j'en suis.", "Et ce n'est pas fini !" },
}

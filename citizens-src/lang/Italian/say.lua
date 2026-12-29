local N = { "uno", "due", "tre", "quattro", "cinque", "sei", "sette", "otto", "nove", "dieci", "undici", "dodici" }
local NTH = { "prima", "seconda", "terza", "quarta", "quinta", "sesta", "settima", "ottava", "nona", "decima", "undicesima", "dodicesima" }
local WHAT = { jobs = { "un lavoro", "lavori" }, moves = { "un trasloco", "traslochi" }, married = { "un matrimonio", "matrimoni" },
	baby = { "una nascita", "nascite" }, robbed = { "un furto", "furti" }, arrested = { "un arresto", "arresti" },
	fired = { "un licenziamento", "licenziamenti" },
	dead = { "un funerale", "funerali" }, protest = { "una protesta", "proteste" } }
local function number(n) return N[n] or tostring(n) end
local SAY = {
	names = true, number = number,
	times = function(n) return n == 1 and "una volta" or number(n) .. " volte" end,
	nth = function(n) return NTH[n] end,
	span = function(m)
		if m <= 1 then return "un mese" end
		if m < 12 then return number(m) .. " mesi" end
		if m < 18 then return "un anno" end
		if m < 24 then return "un anno e mezzo" end
		return number(m / 12) .. " anni"
	end,
	hours = function(n) return number(n) .. " ore" end,
	counted = function(n, what) return n == 1 and WHAT[what][1] or number(n) .. " " .. WHAT[what][2] end,
	country = function(o) return ({ England = "dall'Inghilterra", US = "dagli Stati Uniti", Germany = "dalla Germania", Italy = "dall'Italia",
		France = "dalla Francia", Spain = "dalla Spagna", USSR = "dall'URSS", Cuba = "da Cuba", Jamaica = "dalla Giamaica", Bahamas = "dalle Bahamas",
		["Puerto Rico"] = "da Puerto Rico", Haiti = "da Haiti", Venezuela = "dal Venezuela", EU = "dall'Europa", China = "dalla Cina",
		ArabLeague = "dal Medio Oriente" })[o] end,
	food = { Corn = "granturco", Papaya = "papaia", Banana = "banane", Pineapple = "ananas", Beef = "carne", ["Smoked Beef"] = "carne affumicata",
		["Goat Cheese"] = "formaggio di capra", Fish = "pesce" },
	storm = { hurricane = "uragani", tornado = "tornado", tsunami = "tsunami", volcano = "eruzioni", earthquake = "terremoti", drought = "siccità" },
	mama = "Mamma", papa = "Papà", but = ", ma ", but_least = ", ma almeno ", both = " e ", last = " e ", year = ": ",
	since = function(year) return "Dal " .. year .. ": " end,
	repeated = function(_, _, n, kind) return number(n) .. " " .. WHAT[kind][2] end,
	capital = { ["è"] = "È" },
}
local YEAR = {
	open = { "In un anno", "In dodici mesi" },
	fired = { "un licenziamento" }, robbed = { "un furto" }, arrested = { "un arresto" }, kin_arrested = { "un arresto in famiglia" },
	widowed = { "una grave perdita", "la morte di {late}" }, lost_child = { "la morte di un figlio" }, lost_parent = { "un lutto in famiglia" },
	cut = { "un taglio della paga" }, raise = { "un aumento" }, house = { "una casa nuova" }, married = { "un matrimonio" },
	baby = { "un bambino" }, job = { "un nuovo lavoro" }, graduated = { "un diploma" },
	close_bad = { "Cos'altro può andare storto?", "Non ne posso più.", "Ho bisogno di bere qualcosa." },
	close_good = { "Speriamo che duri!", "Che fortuna!", "Potrei farci l'abitudine!" },
	close_mixed = { "Non so se ridere o piangere.", "Che anno!", "Così è la vita." },
	close_life = { "Come vola il tempo!", "Questa è la mia vita finora.", "E non è ancora finita!" },
}

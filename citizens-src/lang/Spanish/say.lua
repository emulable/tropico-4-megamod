local N = { "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once", "doce" }
local NTH = { "primera", "segunda", "tercera", "cuarta", "quinta", "sexta", "séptima", "octava", "novena", "décima", "undécima", "duodécima" }
local WHAT = { jobs = { "un trabajo", "trabajos" }, moves = { "una mudanza", "mudanzas" }, married = { "una boda", "bodas" },
	baby = { "un nacimiento", "nacimientos" }, robbed = { "un robo", "robos" }, arrested = { "un arresto", "arrestos" },
	fired = { "un despido", "despidos" },
	dead = { "un funeral", "funerales" }, protest = { "una protesta", "protestas" } }
local function number(n) return N[n] or tostring(n) end
local SAY = {
	names = true, number = number,
	times = function(n) return n == 1 and "una vez" or number(n) .. " veces" end,
	nth = function(n) return NTH[n] end,
	span = function(m)
		if m <= 1 then return "un mes" end
		if m < 12 then return number(m) .. " meses" end
		if m < 18 then return "un año" end
		if m < 24 then return "un año y medio" end
		return number(m / 12) .. " años"
	end,
	hours = function(n) return number(n) .. " horas" end,
	counted = function(n, what) return n == 1 and WHAT[what][1] or number(n) .. " " .. WHAT[what][2] end,
	country = function(o) return ({ England = "Inglaterra", US = "Estados Unidos", Germany = "Alemania", Italy = "Italia", France = "Francia",
		Spain = "España", USSR = "la URSS", Cuba = "Cuba", Jamaica = "Jamaica", Bahamas = "las Bahamas", ["Puerto Rico"] = "Puerto Rico",
		Haiti = "Haití", Venezuela = "Venezuela", EU = "Europa", China = "China", ArabLeague = "Oriente Medio" })[o] end,
	food = { Corn = "maíz", Papaya = "papayas", Banana = "plátanos", Pineapple = "piñas", Beef = "ternera",
		["Smoked Beef"] = "ternera ahumada", ["Goat Cheese"] = "queso de cabra", Fish = "pescado" },
	storm = { hurricane = "huracanes", tornado = "tornados", tsunami = "tsunamis", volcano = "erupciones", earthquake = "terremotos",
		drought = "sequías" },
	mama = "Mamá", papa = "Papá", but = ", pero ", but_least = ", pero al menos ", both = " y ", last = " y ", year = ": ",
	since = function(year) return "Desde " .. year .. ": " end,
	repeated = function(_, _, n, kind) return number(n) .. " " .. WHAT[kind][2] end,
	capital = { ["é"] = "É", ["á"] = "Á", ["ú"] = "Ú", ["ó"] = "Ó", ["í"] = "Í" },
}
local YEAR = {
	open = { "En un año", "En doce meses" },
	fired = { "un despido" }, robbed = { "un robo" }, arrested = { "un arresto" }, kin_arrested = { "un arresto en la familia" },
	widowed = { "una gran pérdida", "la muerte de {late}" }, lost_child = { "la muerte de un hijo" }, lost_parent = { "un duelo en la familia" },
	cut = { "un recorte de sueldo" }, raise = { "un aumento" }, house = { "una casa nueva" }, married = { "una boda" },
	baby = { "un bebé" }, job = { "un trabajo nuevo" }, graduated = { "un diploma" },
	close_bad = { "¿Qué más puede salir mal?", "Ya no puedo más.", "Necesito un trago." },
	close_good = { "¡Ojalá siga así!", "¡Qué suerte!", "¡Podría acostumbrarme a esto!" },
	close_mixed = { "No sé si reír o llorar.", "¡Qué año!", "Así es la vida." },
	close_life = { "¡Cómo pasa el tiempo!", "Esa es mi vida hasta ahora.", "¡Y todavía no he terminado!" },
}

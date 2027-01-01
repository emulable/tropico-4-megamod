-- Egyptian Arabic. A counted thing has four forms: one, two, three to ten, and eleven or more.
local N = { "واحد", "اتنين", "تلاتة", "أربعة", "خمسة", "ستة", "سبعة", "تمانية", "تسعة", "عشرة", "حداشر", "اتناشر" }
local SHORT = { [3] = "تلات", [4] = "أربع", [5] = "خمس", [6] = "ست", [7] = "سبع", [8] = "تمن", [9] = "تسع", [10] = "عشر" }
local function number(n) return N[n] or tostring(n) end
local function of(n, one, two, few, many)
	if n <= 1 then return one end
	if n == 2 then return two end
	if n <= 10 then return SHORT[n] .. " " .. few end
	return n .. " " .. many
end
local WHAT = { jobs = { "شغلانة", "شغلانتين", "شغلانات", "شغلانة" }, moves = { "نقلة", "نقلتين", "نقلات", "نقلة" },
	married = { "جوازة", "جوازتين", "جوازات", "جوازة" }, baby = { "مولود", "مولودين", "مواليد", "مولود" },
	robbed = { "سرقة", "سرقتين", "سرقات", "سرقة" }, arrested = { "حبسة", "حبستين", "حبسات", "حبسة" },
	dead = { "جنازة", "جنازتين", "جنازات", "جنازة" }, protest = { "مظاهرة", "مظاهرتين", "مظاهرات", "مظاهرة" } }
local SAY = {
	names = false, number = number,	-- (the game's own Arabic names; the mod's added names are in Latin letters)
	times = function(n) return of(n, "مرة", "مرتين", "مرات", "مرة") end,
	nth = function(n) return tostring(n) end,	-- the lines say "المرة رقم {nth}", so no ordinal has to agree
	span = function(m)
		if m < 12 then return of(m, "شهر", "شهرين", "شهور", "شهر") end
		if m < 18 then return "سنة" end
		if m < 24 then return "سنة ونص" end
		return of(m / 12, "سنة", "سنتين", "سنين", "سنة")
	end,
	hours = function(n) return of(n, "ساعة", "ساعتين", "ساعات", "ساعة") end,
	counted = function(n, what) local w = WHAT[what] return of(n, w[1], w[2], w[3], w[4]) end,
	country = function(o) return ({ England = "إنجلترا", US = "أمريكا", Germany = "ألمانيا", Italy = "إيطاليا", France = "فرنسا",
		Spain = "إسبانيا", USSR = "الاتحاد السوفيتي", Cuba = "كوبا", Jamaica = "جامايكا", Bahamas = "جزر البهاما",
		["Puerto Rico"] = "بورتوريكو", Haiti = "هايتي", Venezuela = "فنزويلا", EU = "أوروبا", China = "الصين",
		ArabLeague = "الشرق الأوسط" })[o] end,
	food = { Corn = "ذرة", Papaya = "بابايا", Banana = "موز", Pineapple = "أناناس", Beef = "لحمة",
		["Smoked Beef"] = "لحمة مدخنة", ["Goat Cheese"] = "جبنة معيز", Fish = "سمك" },
	gone = { Corn = "ذرة", Papaya = "بابايا", Banana = "موز", Pineapple = "أناناس", Beef = "لحمة",
		["Smoked Beef"] = "لحمة مدخنة", ["Goat Cheese"] = "جبنة معيز", Fish = "سمك" },
	storm = { hurricane = "أعاصير", tornado = "أعاصير قمعية", tsunami = "موجات تسونامي", volcano = "ثورات بركان",
		earthquake = "زلازل", drought = "سنين جفاف" },
	mama = "ماما", papa = "بابا", but = "، بس ", but_least = "، بس على الأقل ", both = " و", last = " و", year = "، ",
	since = function(year) return "من سنة " .. year .. ": " end,
	repeated = function(what, times) return what .. " " .. times end,
}
local YEAR = {
	open = { "في سنة واحدة", "في اتناشر شهر", "السنة اللي فاتت" },
	fired = { "اترفدت" }, robbed = { "اتسرقت" }, arrested = { "اتقبض عليا" }, kin_arrested = { "حد من أهلي اتقبض عليه" },
	widowed = { "خسرت حب عمري", "{late} راح مني" }, lost_child = { "دفنت ضنايا" }, lost_parent = { "خسرت حد من أبويا وأمي" },
	cut = { "مرتبي قل" }, raise = { "خدت علاوة" }, house = { "نقلت بيت جديد" }, married = { "اتجوزت" }, baby = { "خلفت" },
	job = { "لقيت شغل" }, graduated = { "اتخرجت" },
	close_bad = { "الحمد لله إنها خلصت!", "هو لسه فيه إيه تاني؟", "أنا خلاص جبت آخري.", "لازم أروح للقسيس يباركني.", "[عايز|عايزة] لي بق روم." },
	close_good = { "يا رب تفضل كده!", "يا بختي!", "هو أنا عملت إيه حلو عشان ده كله؟", "الواحد ياخد على كده!" },
	close_mixed = { "مش [عارف|عارفة] أضحك ولا أعيط.", "دي كانت سنة!", "يوم لك ويوم عليك.", "أهي الدنيا كده." },
	close_life = { "العمر جري إمتى؟", "ياما شفت.", "ولسه ماخلصتش!", "وأدي حياتي لحد دلوقتي.", "ولو رجع بيا الزمن هعمل كده تاني." },
}

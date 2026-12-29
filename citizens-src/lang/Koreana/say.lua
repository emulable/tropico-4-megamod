-- (nine is written 9: the game itself never uses the second syllable of the Korean word)
local N = { "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", false, "열", "열한", "열두" }
local WHAT = { jobs = { "직장 ", "곳" }, moves = { "이사 ", "번" }, married = { "결혼 ", "번" }, baby = { "아이 ", "명" }, robbed = { "강도 ", "번" },
	arrested = { "체포 ", "번" }, fired = { "해고 ", "번" }, dead = { "장례식 ", "번" }, protest = { "시위 ", "번" } }
local SAY = {
	names = false, number = tostring,
	times = function(n) return N[n] and N[n] .. " 번" or n .. "번" end,
	nth = function(n) return N[n] or tostring(n) end,
	span = function(m)
		if m <= 1 then return "한 달" end
		if m < 12 then return N[m] and N[m] .. " 달" or m .. "개월" end
		if m < 18 then return "1년" end
		if m < 24 then return "1년 반" end
		return m / 12 .. "년"
	end,
	hours = function(n) return N[n] and N[n] .. " 시간" or n .. "시간" end,
	counted = function(n, what) return WHAT[what][1] .. n .. WHAT[what][2] end,
	country = function(o) return ({ England = "영국", US = "미국", Germany = "독일", Italy = "이탈리아", France = "프랑스", Spain = "스페인", USSR = "소련",
		Cuba = "쿠바", Jamaica = "자메이카", Bahamas = "바하마", ["Puerto Rico"] = "푸에르토리코", Haiti = "아이티", Venezuela = "베네수엘라",
		EU = "유럽", China = "중국", ArabLeague = "중동" })[o] end,
	food = { Corn = "옥수수", Papaya = "파파야", Banana = "바나나", Pineapple = "파인애플", Beef = "소고기", ["Smoked Beef"] = "훈제 소고기",
		["Goat Cheese"] = "염소 치즈", Fish = "생선" },
	storm = { hurricane = "허리케인", tornado = "토네이도", tsunami = "지진해일", volcano = "화산 폭발", earthquake = "지진", drought = "가뭄" },
	mama = "엄마", papa = "아빠", but = ". 그래도 ", both = ". 그리고 ", last = ", ", year = ": ",
	since = function(year) return year .. "년부터 지금까지: " end,
	repeated = function(what, times) return what .. " " .. times end,
}
local YEAR = {
	open = { "1년 사이에", "열두 달 동안" },
	fired = { "해고" }, robbed = { "강도" }, arrested = { "체포" }, kin_arrested = { "가족 체포" },
	widowed = { "사별" }, lost_child = { "자식의 죽음" }, lost_parent = { "부모님의 죽음" },
	cut = { "임금 인하" }, raise = { "임금 인상" }, house = { "새집" }, married = { "결혼" },
	baby = { "아기" }, job = { "취직" }, graduated = { "졸업" },
	close_bad = { "또 무슨 일이 생기려고?", "더는 못 버티겠어.", "술이나 한잔해야겠다." },
	close_good = { "계속 이랬으면 좋겠다!", "나 정말 운이 좋네!", "이런 생활이라면 좋지!" },
	close_mixed = { "웃어야 할지 울어야 할지.", "정말 대단한 한 해였어!", "사는 게 다 그렇지." },
	close_life = { "세월 참 빠르다.", "이게 지금까지 내 인생이야.", "아직 끝난 게 아니야!" },
}

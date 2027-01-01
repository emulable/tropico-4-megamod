# Puts mod/t4citizens.lua together: head.lua + the banks (the first version's lines and the writers' files) +
# engine.lua + the name lists + names_code.lua. Run it again after any change to a part.
import io, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from parse import parse
from v1bank import load
OUT = sys.argv[1]
def read(name): return io.open(os.path.join(here, name), "r", encoding="utf-8").read().replace("\r\n", "\n")
def have(name): return os.path.exists(os.path.join(here, name))
v1, v1src = load(os.path.join(here, "t4citizens.v1.lua"))
problems = []

def merge(into, order, key, lines):
    if key not in into: into[key] = []; order.append(key)
    for t in lines:
        if t not in into[key]: into[key].append(t)

# ---- ids
MORE, more_order = {}, []
for k, l in v1["MORE"]: merge(MORE, more_order, k, l)
for f in ("ids_adult_1.lua", "ids_adult_2.lua"):
    for k, l in parse(os.path.join(here, f)): merge(MORE, more_order, k, l)
MORE.pop("Death: Suicide", None)
more_order = [k for k in more_order if k in MORE]
CHILD, child_order = {}, []
for k, l in parse(os.path.join(here, "ids_child.lua")): merge(CHILD, child_order, k, l)
TOURIST, tourist_order = {}, []
for k, l in parse(os.path.join(here, "ids_tourist.lua")): merge(TOURIST, tourist_order, k, l)
CHILD_ONLY = ["suppling food", "going to satisfy need: Fun", "need satisfied: Fun", "no service: Lux", "need satisfied: Lux",
    "can not find home", "low respect", "high respect", "watch protest", "am robbed", "going to emigrate",
    "capitalists supporter", "communists supporter", "intellectuals supporter", "religious supporter",
    "militarists supporter", "environmentalists supporter", "nationalists supporter"]
for k in CHILD_ONLY:
    if k not in CHILD: problems.append("children only, no child lines: " + k)

# ---- topics
TOPICS, topic_order = {}, []
V1KEY = {"surroundings": "pollution_home"}
LABELS = {}
for k, l in v1["MIND"]:
    key = V1KEY.get(k, k)
    merge(TOPICS, topic_order, key, l[1:])
for k, l in v1["MIND_CHILD"]:
    merge(TOPICS, topic_order, "c_" + k, l[1:])
for f in ("topics_a.lua", "topics_b.lua", "topics_c.lua", "topics_d.lua", "topics_g.lua", "past.lua", "road.lua"):
    if have(f):
        for k, l in parse(os.path.join(here, f)): merge(TOPICS, topic_order, k, l)
    else: problems.append("missing " + f)
STRAY = dict(parse(os.path.join(here, "stray.lua")))    # pointless little thoughts (stray.lua says where each goes)
merge(MORE, more_order, "wander", STRAY["wander"])
merge(CHILD, child_order, "wander", STRAY["child_wander"])
merge(TOPICS, topic_order, "stray", STRAY["stray"])
FIX = {
    "If El Presidente asks, tell him I said thank you. If he does not ask, tell him anyway.":
        "If El Presidente asks, say I said thank you. If nobody asks, say it anyway.",
}
for bank in (MORE, CHILD, TOURIST, TOPICS):
    for k in bank: bank[k] = [FIX.get(t, t) for t in bank[k]]
LABELS = {
    "home": "Without a home", "work": "Without work", "food": "Hungry", "care": "No good health care", "safety": "Unsafe",
    "back": "Back in need", "overwhelmed": "Barely getting by",
    "liberty": "Not free", "fun_priced": "Cannot afford fun", "fun_none": "Nothing to do", "fun": "Bored",
    "faith_none": "No church", "faith": "Missing church", "job": "Unhappy at work", "pollution_home": "Polluted home",
    "pollution_work": "Polluted workplace", "ugly": "Dull surroundings", "respect": "No respect for El Presidente",
    "housing": "Poor housing", "luxury": "No small luxuries", "miserable": "Unhappy",
    "pollution_here": "Walking through pollution", "unsafe_here": "In a rough part of town", "pretty_here": "Somewhere pretty",
    "presidente_near": "Caught a glimpse of El Presidente", "presidente_near_fan": "Caught a glimpse of El Presidente",
    "presidente_near_foe": "Caught a glimpse of El Presidente",
    "hurricane": "Hurricane", "tornado": "Tornado", "tsunami": "Tsunami", "volcano": "Volcano", "earthquake": "Earthquake",
    "drought": "Drought", "fire": "Fire", "oilspill": "Oil spill", "uprising": "Fighting in the streets",
    "fired_recently": "Fired", "evicted_recently": "Evicted", "arrested_before": "Was arrested", "in_prison": "In prison", "in_camp": "In a labor camp", "arrested_now": "Under arrest", "crime_work": "Living by crime",
    "family_arrested": "Family member arrested", "family_killed": "Lost a family member", "saw_killing": "Saw nothing",
    "bribed": "Took a bribe", "family_bribed": "A bribe in the family", "medal": "Decorated",
    "heretic": "Denounced by the church", "protested": "Protested", "movies": "At the movies", "speech": "Heard the speech",
    "voted_for": "Voted for El Presidente",
    "prohibition": "Prohibition", "martial_law": "Martial Law", "book_bbq": "Book BBQ", "contraception_ban": "Contraception Ban",
    "conscription": "Conscription", "secret_police": "Secret Police", "wiretapping": "Wiretapping", "inquisition": "Inquisition",
    "food_for_people": "Food for the People", "social_security": "Social Security", "literacy": "Literacy Program",
    "mardi_gras": "Mardi Gras", "tax_cut": "Tax Cut", "free_houses": "Free Housing", "print_money": "Print Money",
    "nuclear_test": "Nuclear Testing", "anti_litter": "Anti-Litter Ordinance", "sensitivity": "Sensitivity Training",
    "same_sex_marriage": "Same-Sex Marriages", "papal_visit": "Papal Visit", "national_day": "National Day",
    "polit_education": "Political Education", "ideology_book": "Ideology Book", "amnesty": "Amnesty",
    "air_standards": "Air Pollution Standards",
    "pay_low": "Low pay", "pay_high": "Good pay", "rent_heavy": "High rent", "commute_far": "Far from work",
    "pregnant": "Expecting", "student": "Student", "immigrant": "Immigrant", "retired": "Retired",
    "retired_poor": "Retired, no pension", "content": "Content", "helped": "Out of need",
    "c_home": "Without a home", "t_home": "Without a home", "baby_home": "Without a home",
    "c_food": "Hungry", "t_food": "Hungry", "baby_hungry": "Hungry",
    "c_care": "No good health care", "t_care": "No good health care", "baby_sick": "No good health care",
    "c_safety": "Unsafe", "c_pollution": "Walking through pollution", "c_presidente": "Caught a glimpse of El Presidente",
    "c_pretty": "Somewhere pretty", "c_family_arrested": "Family member arrested", "c_content": "Content", "t_content": "Content",
    "c_unhappy": "Unhappy",
    "road_now": "Stuck in traffic", "road_driving": "On the road", "metro_now": "On the metro", "metro": "Rides the metro",
}
for k in LABELS:
    if k not in TOPICS: problems.append("label without topic: " + k)
ENGINE_KEYS = (set(re.findall(r'add\("([a-z_]+)"', read("engine.lua")))
    | set(re.findall(r'\{ "[A-Z][A-Za-z]+", "([a-z_]+)"[^}]*\}', read("engine.lua")))
    | set(re.findall(r'"([a-z_]+)"', " ".join(re.findall(r'add\(([^\n]*? (?:and|or) [^\n]*?), \d', read("engine.lua")))))
    | set("f_" + f for f in re.findall(r'"([a-z]+)"', re.search(r'local FACTIONS = \{(.*?)\}', read("engine.lua"), re.S).group(1))))
ENGINE_KEYS.discard("f_")
ENGINE_KEYS |= {k for k in re.findall(r'"([hc]_[a-z_0-9]+)"', read("diary.lua"))} - {"h_year", "h_life"}
ENGINE_KEYS.add("fire")
ENGINE_KEYS.discard("c_day")  # the engine fills it from the children's "wander" lines
ENGINE_KEYS |= {"f_" + f for f in "capitalists communists intellectuals religious militarists environmentalists nationalists loyalists".split()}
ENGINE_KEYS |= {"presidente_near_fan", "presidente_near_foe", "presidente_near", "t_home", "c_home", "t_food", "c_food", "t_care", "c_care",
    "t_school", "c_school", "t_content", "c_content", "c_unhappy", "t_bored", "retired", "retired_poor", "faith", "faith_none", "smart", "dim",
    "brave", "timid", "leader", "follower"}
ENGINE_KEYS |= set(["home", "work", "food", "care", "safety"])
for k in sorted(ENGINE_KEYS):
    if k not in TOPICS: problems.append("the engine asks for a topic with no lines: " + k)
for k in topic_order:
    if k not in ENGINE_KEYS: problems.append("lines for a topic the engine never asks for: " + k)

# ---- clauses
CLAUSES, clause_order = {}, []
if have("clauses.lua"):
    for k, l in parse(os.path.join(here, "clauses.lua")): merge(CLAUSES, clause_order, k, l)
else: problems.append("missing clauses.lua")
eng = read("engine.lua")
for k in set(re.findall(r'(?:bad|good)\("([np]_[a-z_]+)"\)', eng)) | {"n_home", "n_work", "n_food", "n_care", "n_safety"}:
    if CLAUSES and k not in CLAUSES: problems.append("the engine asks for a clause with no lines: " + k)
for k in clause_order:
    if k not in eng and not k.startswith("n_"): problems.append("clauses the engine never asks for: " + k)

# ---- the diary's other lines: a year in one sentence, and "again"
YEAR, year_order = {}, []
for k, l in parse(os.path.join(here, "year.lua")): merge(YEAR, year_order, k, l)
for k in year_order:
    if "{" in YEAR[k][0]: problems.append("year.lua: the first line of %s needs a word" % k)
AGAIN, again_order = {}, []
for k, l in parse(os.path.join(here, "again.lua")): merge(AGAIN, again_order, k, l)
for k in again_order:
    if '["%s"]' % k not in read("diary.lua"): problems.append("again.lua: the diary does not listen for " + k)
# these always have the word they need: a person's name
ALWAYS = {"h_beside", "h_neighbour", "c_mate", "h_storms"}

# ---- every line once more
ALLOWED = set("work pay home rent spouse kids age country months many price parentwork school food gone ago times count nth late mate place oldwork parent storm hours".split())
count = 0
for name, bank in (("MORE", MORE), ("MORE_CHILD", CHILD), ("MORE_TOURIST", TOURIST), ("TOPICS", TOPICS), ("CLAUSES", CLAUSES), ("YEAR", YEAR), ("AGAIN", AGAIN)):
    for k, lines in bank.items():
        if not lines: problems.append("%s[%s] is empty" % (name, k))
        for t in lines:
            count += 1
            if any(ord(ch) > 126 or ord(ch) < 32 for ch in t) or '"' in t or "\\" in t: problems.append("characters: [%s] %s" % (k, t))
            for w in re.findall(r"\{(\w+)\}", t):
                if w not in ALLOWED: problems.append("unknown word {%s}: [%s] %s" % (w, k, t))
            if "{" in re.sub(r"\{\w+\}", "", t) or "}" in re.sub(r"\{\w+\}", "", t): problems.append("stray brace: [%s] %s" % (k, t))
            if len(t) > 150: problems.append("long (%d): [%s] %s" % (len(t), k, t))
        nobrace = [t for t in lines if "{" not in t]
        if name not in ("CLAUSES", "YEAR", "AGAIN") and k not in ALWAYS and not nobrace: problems.append("%s[%s]: every line needs a word" % (name, k))

def lua_key(k): return k if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", k) else '["%s"]' % k
def emit(name, bank, order):
    out = ["local %s = {" % name]
    for k in order:
        out.append("\t%s = {" % lua_key(k))
        for t in bank[k]: out.append('\t\t"%s",' % t)
        out.append("\t},")
    out.append("}")
    return "\n".join(out) + "\n"
def emit_flat(name, d):
    out, row = ["local %s = {" % name], "\t"
    for k in d:
        item = '%s = "%s", ' % (lua_key(k), d[k])
        if len(row) + len(item) > 116: out.append(row.rstrip()); row = "\t"
        row += item
    if row.strip(): out.append(row.rstrip())
    out.append("}")
    return "\n".join(out) + "\n"
def emit_names(name, lists):
    out = ["local %s = {" % name]
    def group(indent, key, names):
        rows, row = ["%s%s = {" % (indent, key)], indent + "\t"
        for n in names:
            item = '"%s", ' % n
            if len(row) + len(item) > 116: rows.append(row.rstrip()); row = indent + "\t"
            row += item
        if row.strip(): rows.append(row.rstrip())
        rows.append(indent + "},")
        return rows
    for k, v in lists:
        if isinstance(v, dict):
            out.append("\t%s = {" % k)
            for g in ("Male", "Female", "Family"): out += group("\t\t", g, v[g])
            out.append("\t},")
        else: out += group("\t", k, v)
    out.append("}")
    return "\n".join(out) + "\n"

# ---- names
names_part = ""
if have("names.lua"):
    src = read("names.lua")
    NAMES = {}
    for m in re.finditer(r"(?m)^([A-Z]+) = \{\n(.*?)^\},?\n", src, re.S):
        groups = {}
        for g in re.finditer(r"(?m)^\t(Male|Female|Family) = \{(.*?)\n\t\},", m.group(2), re.S):
            groups[g.group(1)] = re.findall(r'"([^"]*)"', g.group(2))
        NAMES[m.group(1)] = groups
    game = io.open(r"C:\Games\Tropico 4\Packs\boot\persist\Game\Game\names.lua", "r", encoding="utf-8", errors="replace").read().replace("\r\n", "\n")
    sp = game[game.index("Spanish"):]
    own = {}
    for g in ("Male", "Female", "Family"):
        m = re.search(r"\b%s\s*=\s*\{(.*?)\n\t\}," % g, sp, re.S)
        own[g] = set(re.findall(r"\]\[(.*?)\]\[", m.group(1))) if m else set()
    RULERS = set("Castro Batista Trujillo Duvalier Somoza Pinochet Noriega Peron Stroessner Guevara Fidel Videla Chavez Zapata Villa Bolivar Allende Ortega Maduro Franco Stalin Lenin Hitler Mussolini".split())
    for lang in ("SPANISH", "ANGLO", "HAITI", "INDO", "BRAZIL", "DUTCH"):
        if lang not in NAMES: problems.append("names: no list " + lang); continue
        for g in ("Male", "Female", "Family"):
            lst, seen, clean = NAMES[lang].get(g, []), set(), []
            for n in lst:
                if any(ord(ch) > 126 or ord(ch) < 32 for ch in n) or not re.match(r"^[A-Za-z][A-Za-z' -]*$", n): problems.append("names: characters: %s %s %s" % (lang, g, n)); continue
                if n in seen: continue
                if lang == "SPANISH" and n in own[g]: continue
                if g == "Family" and n in RULERS: problems.append("names: ruler's family name dropped: %s %s" % (lang, n)); continue
                seen.add(n); clean.append(n)
            NAMES[lang][g] = clean
            if len(clean) < 20: problems.append("names: short list %s %s (%d)" % (lang, g, len(clean)))
    names_part = ("""---------------------------------------------------------------------------------------------------
-- names
--
-- MORE_NAMES is added to the game's Spanish lists (names.lua: Names.Spanish.Male, .Female, .Family), which name
-- islanders and arrivals from Spain, Cuba, Puerto Rico and Venezuela; a name the game already has is not added
-- twice. WIDER holds the rest of the Caribbean: an islander named from one of these gets both names from it.
-- Real names in ordinary use, written without accents as the game's own are. To add a name, add a name.

""" + emit_names("MORE_NAMES", [(g, NAMES["SPANISH"][g]) for g in ("Male", "Female", "Family")]) + "\n"
        + emit_names("WIDER", [(l, NAMES[l]) for l in ("ANGLO", "HAITI", "INDO", "BRAZIL", "DUTCH")]) + """
-- arrivals from these countries are always named from their own list (the game names them in Spanish)
local HOME_LIST = { Jamaica = "ANGLO", Bahamas = "ANGLO", Haiti = "HAITI" }
-- of the islanders named from the wider lists, how many in a hundred from each
local WIDER_SHARE = { { "ANGLO", 35 }, { "HAITI", 25 }, { "BRAZIL", 16 }, { "INDO", 12 }, { "DUTCH", 12 } }
""")
    ncount = {l: tuple(len(NAMES[l][g]) for g in ("Male", "Female", "Family")) for l in NAMES}
else:
    problems.append("missing names.lua")
    ncount = {}
    names_part = "local MORE_NAMES = { Male = {}, Female = {}, Family = {} }\nlocal WIDER = {}\nlocal HOME_LIST = {}\nlocal WIDER_SHARE = {}\n"

# ---- the first version's small tables, as they were
i = v1src.index('-- "going to work", for the jobs that have no thought of their own in the game')
j = v1src.index("---------------------------------------------------------------------------------------------------\n-- the bank: what is on a person's mind right now")
small = v1src[i:j]

text = read("head.lua") + """---------------------------------------------------------------------------------------------------
-- the bank: more ways to say what the game logs
--
-- One list for each of the game's ids. A line is said without the "(Label)" the game puts in front: that is
-- taken from the game's own text, in the game's language. Words in braces are filled in from the person when
-- the panel is drawn; a line whose word cannot be filled in is not used:
--   {work}  the place the person works at        {pay}  their pay
-- To add a line, add a line.

""" + emit("MORE", MORE, more_order) + """
-- The same ids as a child or a teenager says them (and anybody under eighteen who already works).
local MORE_CHILD = """ + emit("X", CHILD, child_order)[len("local X = "):] + """
-- For these ids the game's own text is a grown-up's thought (a party, a robbery, a mortgage), so somebody young
-- says only the lines above.
local CHILD_ONLY = {
""" + "".join('\t["%s"] = true,\n' % k for k in CHILD_ONLY) + """}

-- The tourists' ids.
local MORE_TOURIST = """ + emit("X", TOURIST, tourist_order)[len("local X = "):] + "\n" + small + """---------------------------------------------------------------------------------------------------
-- the bank: what is on a person's mind right now
--
-- One list for each thing that can be true of a person (see look_at below for when each one is). More words
-- in braces here; a line whose word cannot be filled in is not used:
--   {months}  how long the person has been in this need, as the people page counted it ("14 months")
--   {many}    how many people were in the same need at the last count
--   {price}   the lowest pay that gets a person in somewhere fun      {pay} their pay      {rent} their rent
--   {work}    where they work     {home} where they live     {spouse} their husband's or wife's first name
--   {kids}    how many children they have     {age} their age     {country} where they were born
--   {food}    a food the island produces      {school}, {parentwork}  a child's school, a parent's workplace
-- Keys beginning c_ are said by children, t_ by teenagers, baby by those under four; the rest by adults.

""" + emit("TOPICS", TOPICS, topic_order) + """
-- What the panel puts in front of such a line, the way the game labels its own: "(Without a home: 8 months) ...".
-- A topic without one is said bare. An edict's label is the game's own name for it when the game has one.
""" + emit_flat("LABELS", LABELS) + """
-- Bare statements of the same facts, for weighing one against another: a bad one and a good one are joined
-- by ", but " or ", but at least ", two good ones by " and "; now and then a closer follows. {gone} is a food
-- the island no longer produces.
""" + emit("CLAUSES", CLAUSES, clause_order) + """
-- From the diary. YEAR: a year in one sentence ("In one year I lost my job, was robbed and got married. ..."), AGAIN:
-- the newest line about a thing that keeps happening. {times} twice, three times; {count} two, three; {nth} second,
-- third. The topics that begin h_ (and c_ for children) in the list above come from the diary too; more words there:
-- {ago} how long, {late} who died, {mate} somebody who works, lives or studies beside them, {place}, {oldwork}.
""" + emit("YEAR", YEAR, year_order) + "\n" + emit("AGAIN", AGAIN, again_order) + "\n" + read("engine.lua").replace("--@diary.lua\n", read("diary.lua")) + "\n" + read("quotes.lua") + read("history.lua") + names_part + read("names_code.lua")
io.open(OUT, "w", encoding="utf-8", newline="\n").write(text)
print("written %s: %d lines of text, %d bytes" % (OUT, text.count("\n"), len(text)))
print("ids %d (%d lines), child ids %d (%d), tourist ids %d (%d), topics %d (%d), clauses %d (%d); every line checked: %d" % (
    len(MORE), sum(map(len, MORE.values())), len(CHILD), sum(map(len, CHILD.values())), len(TOURIST), sum(map(len, TOURIST.values())),
    len(TOPICS), sum(map(len, TOPICS.values())), len(CLAUSES), sum(map(len, CLAUSES.values())), count))
print("the diary: %d lines of topics, %d of years, %d of again" % (sum(len(TOPICS[k]) for k, l in parse(os.path.join(here, "past.lua"))), sum(map(len, YEAR.values())), sum(map(len, AGAIN.values()))))
print("names:", ncount)
few = [(k, len(v)) for k, v in MORE.items() if len(v) < 2]
print("ids with fewer than two of ours:", few)
for p in problems: print("PROBLEM:", p)

# python -I citizens-src/lang/who.py : who is thinking each line of lines.txt, and why (the owner, 2026-12-31: the
# translator is told whether it is a child's, a grown person's, an old or a pregnant person's thought, and what is going
# on, and translates every line with that motive). Writes who.txt: number|who|what is going on|English.
# The descriptions follow the conditions in ../engine.lua (look_at, draw_topic); change them together.
import io, os, re, sys

sys.stdout.reconfigure(encoding="utf-8")
HERE = os.path.dirname(os.path.abspath(__file__))

ADULT = "grown person"
GROWN = "grown person, or a teenager"
CHILD = "child of 4 to 12"
TEEN = "teenager of 13 or more"
BABY = "toddler under 4"
OLD = "person of 60 or more"

# TOPICS: key -> (who, what is going on)
T = {
    "stray": (GROWN, "about nothing at all: an idle, innocent little thought; keep it small and plain, with no point to it"),
    "baby": (BABY, "just being a toddler: baby talk"), "baby_hungry": (BABY, "the food is bad"),
    "baby_sick": (BABY, "no proper doctor"), "baby_home": (BABY, "the family has no real house"),
    "c_day": (CHILD, "an ordinary day, nothing the matter"), "c_home": (CHILD, "the family has no house, or only a shack"),
    "c_food": (CHILD, "not enough good food"), "c_care": (CHILD, "no proper doctor"), "c_school": (CHILD, "goes to school"),
    "c_no_school": (CHILD, "six or older with no school to go to"), "c_parent_work": (CHILD, "talking about a parent's job"),
    "c_parent_no_work": (CHILD, "a parent has no work"), "c_siblings": (CHILD, "has brothers or sisters"),
    "c_only": (CHILD, "an only child"), "c_safety": (CHILD, "crime around them; scared"), "c_pollution": (CHILD, "standing in smoke and dirt"),
    "c_presidente": (CHILD, "El Presidente is standing right there"), "c_pretty": (CHILD, "standing somewhere pretty"),
    "c_disaster": (CHILD, "a disaster or fighting is going on now"), "c_family_arrested": (CHILD, "someone in the family was arrested"),
    "c_fed": (CHILD, "eats well"), "c_good_home": (CHILD, "lives in a good house"), "c_safe": (CHILD, "feels safe"),
    "c_content": (CHILD, "happy"), "c_unhappy": (CHILD, "unhappy without knowing why"),
    "c_hungry_again": (CHILD, "has gone hungry several times lately"), "c_lost_parent": (CHILD, "has lost a mother or father; gentle, never a joke at the dead"),
    "c_mate": (CHILD, "about a school friend or classmate"), "c_moved": (CHILD, "the family moved house"), "c_road": (CHILD, "a parent spends all day on the road"),
    "c_school_years": (CHILD, "has been at school a while"), "c_years_down": (CHILD, "several bad years at home"), "c_years_up": (CHILD, "several good years at home"),
    "t_home": (TEEN, "no real house"), "t_food": (TEEN, "not enough good food"), "t_care": (TEEN, "no proper doctor"),
    "t_school": (TEEN, "goes to high school"), "t_family": (TEEN, "about their parents"), "t_future": (TEEN, "about growing up"),
    "t_bored": (TEEN, "bored"), "t_content": (TEEN, "doing fine"),
    "home": (ADULT, "complaint: has no real house"), "work": (ADULT, "complaint: has no work"),
    "food": (ADULT, "complaint: not enough good food; hunger"), "care": (ADULT, "complaint: no proper doctor"),
    "safety": (GROWN, "complaint: crime; does not feel safe"), "overwhelmed": (ADULT, "three or more bad troubles at once"),
    "back": (ADULT, "a trouble that had been fixed has come back"), "liberty": (ADULT, "complaint: no freedom; careful what they say"),
    "fun": (ADULT, "complaint: nothing fun"), "fun_none": (ADULT, "complaint: nowhere at all to have fun"),
    "fun_priced": (ADULT, "complaint: a night out costs more than they earn"),
    "faith": (ADULT, "misses church: too few churches or places"), "faith_none": (ADULT, "misses church: there is none"),
    "job": (ADULT, "dislikes their job"), "housing": (ADULT, "dislikes the house they have"),
    "respect": (ADULT, "does not think much of El Presidente"), "luxury": (ADULT, "wants something nice to buy"),
    "pollution_home": (ADULT, "smoke and dirt where they live"), "pollution_work": (ADULT, "smoke and dirt where they work"),
    "pollution_here": (GROWN, "standing in smoke and dirt right now"), "ugly": (ADULT, "the island looks ugly"),
    "unsafe_here": (GROWN, "standing somewhere dangerous right now"), "pretty_here": (GROWN, "standing somewhere pretty right now"),
    "presidente_near": (GROWN, "El Presidente is walking close by"), "presidente_near_fan": (GROWN, "adores El Presidente, who is right there"),
    "presidente_near_foe": (GROWN, "cannot stand El Presidente, who is right there"),
    "arrested_now": (ADULT, "under arrest at this moment"), "in_camp": (ADULT, "in a labor camp"), "in_prison": (ADULT, "in prison"),
    "crime_work": (ADULT, "a criminal by trade, speaking of it as ordinary work"), "fired_recently": (ADULT, "was fired lately"),
    "evicted_recently": (ADULT, "was put out of their house lately"), "arrested_before": (ADULT, "was arrested some time ago"),
    "family_arrested": (ADULT, "someone in the family was arrested"), "family_killed": (ADULT, "someone in the family was killed; grief, no joke at the dead"),
    "saw_killing": (ADULT, "saw someone killed; shaken"), "bribed": (ADULT, "was given money by El Presidente"),
    "family_bribed": (ADULT, "someone in the family was given money"), "medal": (ADULT, "was given a medal"),
    "heretic": (ADULT, "the church has declared them (or family) a heretic"), "protested": (ADULT, "joined a protest this year"),
    "movies": (ADULT, "saw a film this year"), "speech": (ADULT, "heard El Presidente speak lately"), "voted_for": (ADULT, "voted for El Presidente"),
    "pay_low": (ADULT, "paid much less than others"), "pay_high": (ADULT, "paid much more than others"), "raise_hope": (ADULT, "ordinary pay, hoping for a raise"),
    "rent_heavy": (ADULT, "rent eats a third of the pay"), "road_driving": (ADULT, "driving their car now"), "road_now": (ADULT, "stuck in traffic now"),
    "road_metro": (ADULT, "stuck in traffic and thinking of the metro"), "metro_now": (ADULT, "waiting at a metro station"), "metro": (ADULT, "rides the metro"),
    "commute_far": (ADULT, "walks a long way to work"), "commute_near": (ADULT, "lives next to work"),
    "married": (ADULT, "married, about their husband or wife"), "long_married": ("person of 50 or more", "married a long time"),
    "single": (ADULT, "30 or older, never married"), "kids": (ADULT, "a parent of several young children"), "one_kid": (ADULT, "a parent of one young child"),
    "proud_parent": (ADULT, "a parent whose grown child has a job"), "pregnant": ("pregnant woman", "about being pregnant"),
    "young_adult": ("young person of 18 to 24", "about being young and grown"), "student": (ADULT, "a college student"),
    "no_schooling": (ADULT, "never went to school"), "educated": (ADULT, "went to college"), "clerk": (ADULT, "a rare odd one: an office worker who records everybody's thoughts"),
    "immigrant": (ADULT, "came from another country"), "new_citizen": (ADULT, "came from abroad and is glad of it"),
    "retired": (OLD, "retired, with a pension"), "retired_poor": (OLD, "retired with no pension"),
    "old": (OLD, "about being old"), "old_memories": (OLD, "remembering the island long ago"), "old_young": (OLD, "about young people today"),
    "old_alone": (OLD, "old with no husband or wife"), "old_working": (OLD, "still working at this age"), "healthy_old": (OLD, "in good health"),
    "smart": (ADULT, "very clever"), "dim": (ADULT, "not at all clever; be kind about it"), "brave": (ADULT, "very brave"),
    "timid": (ADULT, "very timid"), "leader": (ADULT, "likes to take charge"), "follower": (ADULT, "goes along with others"),
    "good_home": (ADULT, "likes their house"), "likes_job": (ADULT, "likes their job"), "has_work": (ADULT, "has a job, neither good nor bad"),
    "well_fed": (ADULT, "eats well"), "good_doctor": (ADULT, "has a good doctor"), "feels_safe": (ADULT, "feels safe"),
    "free": (ADULT, "feels free"), "good_fun": (ADULT, "has a good time"), "devout": (ADULT, "content in their faith"),
    "nice_place": (ADULT, "likes how the place looks"), "fan": (ADULT, "admires El Presidente"), "helped": (ADULT, "a trouble of theirs was fixed lately; grateful"),
    "food_kinds": (ADULT, "many kinds of food on the island"), "content": (ADULT, "happy"), "miserable": (ADULT, "unhappy without one clear reason"),
}
for f, who in (("capitalists", "money and business"), ("communists", "the workers"), ("environmentalists", "nature"),
               ("intellectuals", "schools and free speech"), ("loyalists", "El Presidente, heart and soul"), ("militarists", "the army"),
               ("nationalists", "the island for islanders"), ("religious", "the church")):
    T["f_" + f] = (ADULT, "a supporter of the %s; cares about %s" % (f, who))
for d in ("hurricane", "tornado", "tsunami", "volcano", "earthquake", "drought", "oilspill", "fire", "uprising"):
    T[d] = (GROWN, {"uprising": "there is fighting on the island now", "fire": "buildings are burning now", "oilspill": "there is oil on the beaches",
                    "drought": "no rain, the crops are failing"}.get(d, "a %s is happening now; frightened" % d))
LAWS = ("prohibition martial_law book_bbq contraception_ban conscription secret_police wiretapping inquisition food_for_people "
        "social_security literacy mardi_gras tax_cut free_houses print_money nuclear_test anti_litter sensitivity same_sex_marriage "
        "papal_visit national_day polit_education ideology_book amnesty air_standards").split()
for k in LAWS:
    T.setdefault(k, (ADULT, "a law of El Presidente's is in force: %s" % k.replace("_", " ")))

# the diary: something from this person's own past
PAST = {
    "h_hungry": "has missed several meals in a row", "h_fed_again": "eats again after going without", "h_shut_fun": "went out for fun and was turned away",
    "h_fun_again": "first night out in a long while", "h_shut_faith": "could not get into church", "h_faith_again": "got into church again",
    "h_shut_care": "could not get to see a doctor", "h_care_again": "saw a doctor at last", "h_shut_lux": "found nothing to buy",
    "h_lux_again": "bought something nice at last", "h_nowork_run": "keeps being turned down for work", "h_work_again": "has a job again",
    "h_robbed2": "has been robbed more than once", "h_robbed_since": "was robbed a while ago and is still nervous", "h_fired2": "has been fired more than once",
    "h_arrested2": "has been arrested more than once", "h_free_since": "out of prison for a while", "h_free_nowork": "out of prison and nobody will hire",
    "h_inside": "has been locked up for a while", "h_inside_nowork": "locked up after taking to crime for lack of work", "h_protest2": "has protested more than once",
    "h_speech2": "has heard many of El Presidente's speeches", "h_cut2": "pay cut again", "h_raise2": "raise after raise", "h_no_raise": "years with no raise",
    "h_jobs": "has had several jobs", "h_job_years": "the old hand at work", "h_job_long": "has given a job many years", "h_old_job": "retired, misses or remembers the old job",
    "h_beside": "about the workmate beside them", "h_moved": "has moved house often", "h_home_years": "years in the same house", "h_neighbour": "about the neighbour",
    "h_regular_fun": "always goes to the same place for fun", "h_regular_food": "always buys food at the same place", "h_regular_faith": "always the same seat at church",
    "h_married_years": "many years married", "h_widowed": "lost their husband or wife not long ago; grief, plain and gentle",
    "h_widowed_long": "widowed long ago; still misses them", "h_lost_child": "lost a child; grief, plain and gentle, never a joke",
    "h_lost_parent": "lost a mother or father long ago", "h_newborn": "a new baby in the house", "h_arrival": "came to the island some time ago",
    "h_years_up": "several good years in a row", "h_turned_up": "life is much better than a year ago", "h_years_down": "several bad years in a row",
    "h_turned_down": "life is much worse than a year ago", "h_best_year": "last year was the best in a long time", "h_worst_year": "last year was the worst in a long time",
    "h_low_months": "unhappy for months", "h_high_months": "happy for months", "h_storms": "has lived through several storms or disasters",
    "h_road": "spends hours a day on the road", "h_road_job": "drives all day for the job", "h_road_more": "the trip keeps getting longer", "h_road_less": "the trip got much quicker",
}
for k, v in PAST.items():
    T[k] = (ADULT, v)

# CLAUSES: half-sentences put together by the game
N = {"home": "no house", "work": "no work", "food": "not enough food", "care": "no doctor", "safety": "not safe", "liberty": "not free", "fun": "no fun",
     "faith": "no church", "job": "a bad job", "housing": "a poor house", "pollution": "smoke and dirt", "respect": "no faith in El Presidente",
     "luxury": "nothing nice", "pay": "low pay", "rent": "high rent", "far": "a long way to work", "road": "hours on the road",
     "gone": "a food the island no longer grows", "old": "old age", "alone": "living alone"}
P = {"home": "a good house", "roof": "at least a roof", "work": "at least a job", "food": "enough to eat", "care": "a good doctor", "safety": "feeling safe",
     "liberty": "feeling free", "fun": "good times", "faith": "a church to go to", "job": "a job they like", "place": "a pretty place", "respect": "a President they admire",
     "pay": "good pay", "near": "work close by", "metro": "the metro", "kind": "a food they like", "spouse": "their husband or wife", "kids": "their children",
     "kid": "their child", "pension": "a pension", "helped": "help that came"}

EVENT = {  # MORE and MORE_CHILD: what has just happened or what they are doing
    "salary increase": "just got a raise", "salary decrease": "just had pay cut", "fired": "just got fired", "no food": "went to eat and found nothing",
    "no work": "looked for work and found none", "can not find home": "looked for a house and found none", "wander": "out walking, nothing in particular",
    "going to rest": "going to bed", "suppling food": "going to fetch food for the household", "going to work": "on the way to work", "going to emigrate": "leaving the island for good",
    "low happiness": "very unhappy", "high happiness": "very happy", "low respect": "has lost respect for El Presidente", "high respect": "thinks highly of El Presidente",
    "new house": "just moved into a new house", "got married": "just got married", "got pregnant": "just found out she is pregnant", "gave birth": "just had a baby",
    "grew up": "just became a grown-up", "new job": "just started a new job", "graduate": "just graduated", "high school: study": "studying at high school",
    "college: study": "studying at college", "can't protest": "wants to protest and is not allowed", "start protest": "starting a protest", "end protest": "the protest is over",
    "watch protest": "watching a protest go by", "watch speech": "listening to El Presidente's speech", "arrested": "being arrested now", "am robbed": "being robbed now",
    "family member arrested": "a relative has just been arrested", "spouse death": "husband or wife has just died; grief, no joke at the dead",
    "parent death": "mother or father has just died; grief, no joke at the dead", "child death": "their child has just died; grief, plain, never a joke",
    "robbing": "a robber in the act", "run away": "running away from fighting", "run_away": "running away", "shootout": "in a gunfight", "shootoutP": "in a gunfight",
    "killed in battle": "last words in a battle", "defend palace": "defending the palace", "attack palace": "attacking the palace", "attack building": "attacking a building",
    "fight against coup": "fighting against a coup", "fight for coup": "fighting for a coup", "fight against uprising": "fighting against an uprising",
    "fight for uprising": "fighting in an uprising", "fighting Person": "a civilian in a fight", "fighting Soldier": "a soldier in a fight", "fighting Rebel": "a rebel in a fight",
    "street riots native": "a native rioting", "street riots foreigners": "a foreigner rioting",
}


def event(key, child):
    who = CHILD if child else ADULT
    if key in EVENT:
        return ("woman" if key in ("got pregnant", "gave birth") and not child else who), EVENT[key]
    m = re.match(r"(no service|need satisfied|going to satisfy need): (\w+)", key)
    if m:
        need = {"Health": "a doctor", "Faith": "church", "Fun": "some fun", "Food": "a meal", "Lux": "something nice"}[m[2]]
        return who, {"no service": "went for %s and could not get it", "need satisfied": "has just had %s",
                     "going to satisfy need": "on the way to get %s"}[m[1]] % need
    if key.startswith("become "):
        return who, "has just become a %s" % key[7:]
    if key.startswith("work "):
        return who, "at work as a %s" % key[5:]
    if key.endswith(" supporter"):
        return who, "a supporter of the %s" % key[:-10]
    m = re.match(r"(start|end) (\w+) protest", key)
    if m:
        return who, "%ss: the protest is %s" % (m[2].rstrip("s"), "starting" if m[1] == "start" else "over")
    if key.startswith("Death: "):
        return who, "the last thought of someone dying (cause: %s); gentle or wry, never mocking" % key[7:]
    return who, key


TOUR = {"slob": "a sloppy package tourist", "eco": "a nature tourist", "spring": "a student on spring break", "wealthy": "a rich tourist",
        "child": "a tourist child", "": "a tourist"}


def who(table, key):
    if table == "TOPICS":
        return T[key]
    if table == "CLAUSES":
        if key.endswith("_closers"):
            return ADULT, "a short remark after %s" % ("a complaint weighed against a comfort" if key == "but_closers" else "two comforts")
        kind, k = key.split("_", 1)
        return ADULT, "half-sentence, %s: %s (the game joins two with 'but' or 'and')" % (("COMPLAINT", N[k]) if kind == "n" else ("COMFORT", P[k]))
    if table == "MORE":
        return event(key, False)
    if table == "MORE_CHILD":
        return event(key, True)
    if table == "MORE_TOURIST":
        kind = next((k for k in ("slob", "eco", "spring", "wealthy", "child") if key.endswith(k)), "")
        rest = key[:-len(kind)].strip() if kind else key
        return TOUR[kind], "on holiday: " + rest
    if table == "GOING_TO_WORK":
        return ADULT, "a %s on the way to work" % key
    if table == "TAILS":
        return ADULT, "a short last sentence added after a thought about %s" % {"content": "being happy"}.get(key, key)
    if table == "AGAIN":
        return ADULT, "it has happened to them again: %s" % EVENT.get(key, key.replace("no service: ", "no "))
    raise KeyError(table)


out, missing = [], set()
for line in io.open(os.path.join(HERE, "lines.txt"), encoding="utf-8").read().split("\n"):
    if line.count("|") < 3:
        continue
    n, table, sit, en = line.split("|", 3)
    key = re.sub(r" \d+$", "", sit)
    try:
        w, what = who(table, key)
        if table == "MORE_CHILD" and key == "wander":
            what = "an ordinary day: out, playing, or a silly little thought"
    except KeyError:
        missing.add((table, key))
        continue
    out.append("%s|%s|%s|%s" % (n, w, what, en))
if missing:
    sys.exit("no description for: %s" % sorted(missing))
io.open(os.path.join(HERE, "who.txt"), "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
print("described", len(out), "lines")

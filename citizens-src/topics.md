# Situations a person can be in ("topics")

When the player clicks a citizen, the mod looks at that person's own numbers, collects every topic below that is
true for them, and picks ONE by weighted chance to be the newest thought. So a line must make sense knowing ONLY
that its topic is true for this person. Read `style.md` first.

Each topic: `key` - who says it - when it is true - words you may use in braces - how many NEW lines to write.
Existing lines for a key (do not repeat their ideas) are in
`C:\Games\Tropico 4\ui4k-dev\mod\t4citizens.lua`, in the tables `MIND` and `MIND_CHILD`.

Output shape, one entry per key:

```lua
	home = {
		"Line.",
		"Line.",
	},
```

---

## PART A: needs, feelings, places  (file `topics_a.lua`)

Speakers: adults of any age (18 and up) unless noted.

The five needs (the mod's almanac page counts these every month; people know they are counted):

- `home` - has no home or lives in a shack - `{months}` `{many}` - 14 new lines (14 exist). Common: wide variety.
- `work` - unemployed - `{months}` `{many}` - 12 new (12 exist).
- `food` - poorly fed - `{months}` `{many}` - 12 new (11 exist).
- `care` - no good health care - `{months}` `{many}` - 10 new (13 exist).
- `safety` - lives or works where crime is high - `{months}` `{many}` - 10 new (10 exist).
- `back` - was helped out of a need once and is in it again - none - 6 new (6 exist).
- `overwhelmed` - three or more of the five needs at once (for example no home, no work and hungry). Life is
  nothing but getting through the day. Said plainly, tired more than funny - none - 10 new.

Feelings (the game scores each person's satisfaction; these are the low ones):

- `liberty` - feels unfree: watched, censored, afraid to speak - none - 10 new (8 exist).
- `fun_priced` - places of entertainment exist but their pay is under the cheapest entrance - `{price}` `{pay}`
  - 6 new (6 exist).
- `fun_none` - no place of entertainment on the island works - none - 6 new (5 exist).
- `fun` - bored: entertainment exists and they are still unhappy with it - none - 6 new (8 exist).
- `faith_none` - no working church on the island - none - 5 new (5 exist).
- `faith` - churches exist but they cannot get to one often enough - none - 5 new (7 exist).
- `job` - unhappy with their job - `{work}` `{pay}` - 10 new (6 exist).
- `pollution_home` - their home stands in polluted air or water (factory, mine, dump, power plant nearby) -
  `{home}` - 8 new.
- `pollution_work` - their workplace stands in pollution - `{work}` - 8 new.
- `ugly` - nothing pleasant around where they live and work (no trees, no sea, no gardens; not pollution) -
  none - 6 new.
- `respect` - little respect for El Presidente - none - 8 new (5 exist).
- `housing` - has a home but a poor one (crowded, damp, falling apart) - `{home}` - 10 new (6 exist).
- `luxury` - cannot get small luxuries: nothing in the shops, or nothing they can afford - `{pay}` - 8 new.

Where they are standing at the moment of the click:

- `pollution_here` - walking through polluted air right now (not necessarily where they live) - none - 10 new.
  Things they notice: the smell, the taste, eyes, the colour of the sky or the water, their clothes.
- `unsafe_here` - walking through a part of town where crime is high - none - 8 new.
- `pretty_here` - walking somewhere beautiful (shore, palms, gardens) - none - 8 new. Small pleasures, still dry.
- `presidente_near_fan` - El Presidente is a few steps away right now and this person respects El Presidente
  - none - 6 new. A glimpse: the hat, the wave, the car, the bodyguards.
- `presidente_near_foe` - El Presidente is a few steps away and this person has little respect - none - 6 new.
  Careful, quiet, looking busy.
- `presidente_near` - El Presidente is a few steps away; no strong feeling - none - 6 new.

Disasters happening on the island right now (4 new lines each):

- `hurricane`, `tornado`, `tsunami`, `volcano`, `earthquake`, `drought`, `fire` (buildings burning), `oilspill`
  (oil on the beaches), `uprising` (fighting in the streets between rebels or the army and the government).

---

## PART B: what has happened to them, and the laws in force  (file `topics_b.lua`)

Speakers: adults of any age.

Their record (the game remembers these on each person):

- `fired_recently` - was fired in the last six months - none - 6 new.
- `evicted_recently` - was evicted from their home in the last six months - none - 6 new.
- `arrested_before` - was arrested within the last five years and is out now - none - 6 new.
- `in_prison` - is in prison or a labor camp right now - none - 6 new.
- `family_arrested` - a member of their family was arrested within the last five years - none - 6 new.
- `family_killed` - a member of their family was killed on the government's order within the last five years -
  none - 6 new. Sincere and quiet, not jokes. They cannot say who did it out loud.
- `saw_killing` - someone near them was killed on the government's order within the last three years - none -
  6 new. They saw nothing. They were not there.
- `bribed` - took a bribe from El Presidente within the last three years - none - 6 new.
- `family_bribed` - a member of their family took such a bribe - none - 4 new.
- `medal` - was given a medal within the last three years - none - 5 new.
- `heretic` - they or their family were denounced by the church (inquisition, anathema) - none - 5 new.
- `protested` - took part in a protest within the last year - none - 5 new.
- `movies` - saw a film at the cinema within the last year; the films flatter El Presidente - none - 5 new.
- `speech` - stood in the crowd for one of El Presidente's speeches within the last three months - none - 6 new.
- `voted_for` - voted for El Presidente in the last election - none - 5 new.

Edicts in force (laws El Presidente has signed; 4 new lines each, from an ordinary person's side):

- `prohibition` - alcohol is banned.
- `martial_law` - soldiers on the streets, no elections.
- `book_bbq` - books are being burned.
- `contraception_ban` - contraception is banned; families grow.
- `conscription` - men are drafted into the army.
- `secret_police` - a secret police exists.
- `wiretapping` - telephones are tapped.
- `inquisition` - the church hunts heretics with the government's blessing.
- `food_for_people` - double rations for everyone.
- `social_security` - pensions for the old and grants for students.
- `literacy` - a literacy program; everyone is being taught to read.
- `mardi_gras` - a carnival is on.
- `tax_cut` - taxes were cut.
- `free_houses` - housing is free; nobody pays rent.
- `print_money` - the government is printing money; prices climb.
- `nuclear_test` - a foreign power tests nuclear bombs near the island, with permission.
- `anti_litter` - littering is fined.
- `sensitivity` - the police are taking sensitivity training.
- `same_sex_marriage` - same-sex marriage is legal. Warm and ordinary: a wedding in the street, a cousin
  marrying, the cake. No jokes at the couple's expense.
- `papal_visit` - the Pope is visiting.
- `national_day` - a national day of celebration was declared.
- `polit_education` - political education classes are held for citizens.
- `ideology_book` - a book of El Presidente's thoughts is handed to everyone.
- `amnesty` - an amnesty: rebels and prisoners are forgiven.
- `air_standards` - air pollution standards were imposed on factories.

---

## PART C: who they are, and what is going well  (file `topics_c.lua`)

Speakers: adults of any age unless noted. These are the everyday thoughts that keep people from talking about
their biggest problem all the time. They must still be about the stated fact.

Money and home:

- `pay_low` - has a job and earns well under the island's average pay - `{pay}` `{work}` - 16 new. Common.
- `pay_high` - earns well over the island's average - `{pay}` - 6 new. Slightly smug, or guilty.
- `rent_heavy` - rent takes a third or more of their pay - `{rent}` `{pay}` `{home}` - 8 new.
- `commute_far` - lives far from where they work - `{work}` - 8 new. (The one place for "I should find a job
  closer to home.")
- `commute_near` - lives next to where they work - `{work}` - 4 new.

Family:

- `married` - has a husband or wife - `{spouse}` - 8 new. Affectionate grumbling. Use `{spouse}` in about half.
- `kids` - has two or more children - `{kids}` - 8 new.
- `one_kid` - has exactly one child - none - 4 new.
- `single` - is 30 or older with no spouse - none - 5 new.
- `pregnant` - is expecting a baby - none - 4 new.

Age and standing:

- `young_adult` - is 18 to 24 - `{age}` - 6 new.
- `student` - an adult studying at high school or college - none - 6 new.
- `no_schooling` - an adult who never went to school - none - 6 new.
- `educated` - finished college - none - 5 new.
- `immigrant` - was born in another country and came to Tropico - `{country}` - 8 new. Use `{country}` in half.
- `retired` - retired, and a pension is paid (social security is in force) - none - 5 new.
- `retired_poor` - retired, and there is no pension - none - 6 new.

Character (the game gives each person three attributes from 0 to 5):

- `smart` - top intelligence - none - 4 new.
- `dim` - lowest intelligence; they know it and are cheerful about it; never cruel - none - 4 new.
- `brave` - top courage - none - 4 new.
- `timid` - lowest courage - none - 4 new.
- `leader` - top leadership - none - 4 new.
- `follower` - lowest leadership - none - 4 new.

Politics (the faction they belong to; 3 new lines each, an ordinary member's everyday view, not a manifesto):

- `f_capitalists`, `f_communists`, `f_intellectuals`, `f_religious`, `f_militarists`, `f_environmentalists`,
  `f_nationalists`, `f_loyalists` (devoted followers of El Presidente).

What is going well (the high scores; dry contentment, small and specific):

- `good_home` - lives in a good home - `{home}` - 6 new.
- `well_fed` - eats well and with variety - none - 6 new.
- `good_doctor` - has good health care - none - 5 new.
- `feels_safe` - lives and works where crime is low - none - 5 new.
- `free` - feels free to speak, read and listen to the radio - none - 5 new.
- `good_fun` - happy with the entertainment on the island - none - 5 new.
- `devout` - happy with their church life - none - 5 new.
- `likes_job` - likes their job - `{work}` `{pay}` - 8 new.
- `nice_place` - lives and works somewhere pleasant - none - 5 new.
- `fan` - respects El Presidente highly - none - 6 new.
- `content` - content overall - none - 10 new (16 exist).
- `miserable` - unhappy overall with no single cause on top - none - 6 new.

---

## PART D: the young and the old  (file `topics_d.lua`)

Read the "Ages" section of `style.md` twice. A wrong age is the worst mistake in this part.

Children, 4 to 12 (they repeat what adults say without quite understanding it):

- `c_home` - the family has no home or lives in a shack - none - 8 new (4 exist in MIND_CHILD.home).
- `c_food` - poorly fed - none - 6 new (3 exist).
- `c_care` - no good health care - none - 6 new (2 exist).
- `c_safety` - lives where crime is high - none - 5 new (2 exist).
- `c_school` - goes to school - `{school}` - 8 new.
- `c_no_school` - there is no school for them - none - 6 new.
- `c_parent_work` - their mother or father has a job - `{parentwork}` - 8 new. Use `{parentwork}` in half.
- `c_parent_no_work` - their parent is out of work - none - 5 new.
- `c_siblings` - has brothers or sisters - none - 6 new.
- `c_only` - has no brothers or sisters - none - 4 new.
- `c_pollution` - walking through polluted air right now - none - 5 new.
- `c_presidente` - El Presidente is a few steps away right now - none - 6 new.
- `c_disaster` - a disaster (storm, earthquake, fire, eruption) is happening on the island - none - 5 new.
  Do not name the kind of disaster.
- `c_family_arrested` - someone in their family was arrested - none - 5 new. A child's-eye view; not jokes at
  the child's expense.
- `c_pretty` - walking somewhere beautiful - none - 5 new.
- `c_content` - a content child - none - 12 new (8 exist in MIND_CHILD.content).
- `c_unhappy` - an unhappy child, no single cause - none - 6 new.

Teens, 13 to 17:

- `t_future` - thinking about what comes after school - none - 8 new.
- `t_bored` - bored on a small island - none - 6 new.
- `t_school` - goes to school - `{school}` - 6 new.
- `t_family` - family life seen from 15 - none - 6 new.
- `t_home` - the family has no home or lives in a shack - none - 5 new.
- `t_food` - poorly fed - none - 4 new.
- `t_care` - no good health care - none - 4 new.
- `t_content` - a content teen - none - 6 new.

Toddlers, 0 to 3 (tiny, literal, a few words; see style.md):

- `baby` - any toddler, any time - none - 24 new.
- `baby_hungry` - a poorly fed toddler - none - 6 new.
- `baby_sick` - a toddler with no good health care - none - 5 new.
- `baby_home` - a toddler whose family has no home or lives in a shack - none - 5 new.

Elders, 60 and over (these are extra topics; elders also get every adult topic):

- `old` - being old - `{age}` - 12 new. Use `{age}` in a third.
- `old_memories` - how the island used to be - none - 8 new.
- `old_young` - what they think of the young - none - 6 new.
- `old_alone` - old with no spouse - none - 5 new. Mostly sincere.
- `old_working` - 60 or over and still working - `{work}` - 6 new.

---

## PART G: more of what is going well, and the "but" and "and" lines  (files `topics_g.lua`, `clauses.lua`)

Citizens need plenty of positive things to say, and lines that weigh one thing against
another: "The job is far, but the pay is good." "I have not had pineapple in a while, but at least I can always
get bananas." and, for two good things, "The pay is good and the street is quiet."

### G1. More positive lines  (file `topics_g.lua`, same shape as the other parts)

First read `topics_c.lua` in this folder (another writer's finished lines for the keys below) and the `content`
entry of `MIND` in `C:\Games\Tropico 4\ui4k-dev\mod\t4citizens.lua`. Write NEW lines that do not repeat their
ideas. Positive does not mean gushing: it is dry contentment, small and specific, a person a little surprised
that something works. The turn at the end may be suspicion of good luck, or simply a small plain pleasure.

More lines for existing keys (adults; conditions as in PART C):

- `good_home` `{home}` 8 new - `well_fed` 8 new - `good_doctor` 8 new - `feels_safe` 8 new - `free` 8 new -
  `good_fun` 8 new - `devout` 8 new - `likes_job` `{work}` `{pay}` 10 new - `nice_place` 8 new - `fan` 8 new -
  `content` 10 new - `pay_high` `{pay}` 6 new

New keys (adults):

- `has_work` - has a job (nothing else known about it) - `{work}` - 8 new. Plain gratitude with a dry edge.
- `helped` - the island's count once listed them as in need (no home, no work, hungry, no doctor or unsafe) and
  now lists them in none - none - 10 new. They are off the list and notice it. Do not name which need it was.
- `food_kinds` - the island produces many kinds of food - `{food}` (one kind they can always get, written so it
  reads as the object of a verb: "corn", "bananas", "fish", "goat cheese", "smoked beef") - 8 new. Use `{food}`
  only as an object, never as the subject of a verb ("I can always get {food}", not "{food} is plentiful").
- `raise_hope` - earns about the island's average pay, neither low nor high - `{pay}` - 6 new.
- `healthy_old` - 60 or over with good health care - none - 6 new.
- `long_married` - 50 or over and married - `{spouse}` - 6 new. Use `{spouse}` in half.
- `proud_parent` - has a grown child who has a job - none - 6 new.
- `new_citizen` - an immigrant who is content on the island - `{country}` - 6 new. Use `{country}` in half.

Children (4 to 12; read the Ages rules):

- `c_fed` - a child who eats well - none - 6 new.
- `c_good_home` - a child who lives in a good home - none - 6 new.
- `c_safe` - a child who lives where it is safe - none - 5 new.

### G2. Clauses for "but" and "and"  (file `clauses.lua`)

The game will join two CLAUSES, each true of the person, into one sentence:

- one bad thing and one good thing:  `[Bad], but [good].`  or  `[Bad], but at least [good].`
- two good things:  `[Good] and [good].`

and, one time in three, add a short CLOSER sentence after it.

A clause is a bare statement of the fact, and has to work in every one of those positions. So, for every clause:

- a complete clause with its own subject and verb, 3 to 9 words: "the job is far", "I like the work"
- starts with a small letter unless the first word is "I", "El Presidente" or a brace word; the game puts the
  capital on the first clause itself
- no punctuation at all: no comma inside it, no full stop at the end
- does not begin with "but", "and", "at least", "although", "still", "so" or "also", and does not contain
  "at least" or "but"
- present tense, plain, no joke inside the clause: the humour comes from the pairing and from the closer
- test every good clause by reading it in all three places: after "but", after "but at least", and on either
  side of "and". Test every bad clause before ", but".

Shape, as in the other files:

```lua
	n_far = {
		"the job is far",
		"work is a long walk from home",
	},
```

Bad clauses (6 each unless noted):

- `n_home` has no home or lives in a shack (8) - `n_work` out of work (8) - `n_food` poorly fed (8) -
  `n_care` no good health care - `n_safety` lives or works where crime is high - `n_liberty` feels unfree -
  `n_fun` bored, nothing to do - `n_faith` cannot get to a church - `n_job` dislikes their job -
  `n_housing` has a home but a poor one - `n_pollution` home stands in polluted air - `n_respect` thinks little
  of El Presidente - `n_luxury` cannot get small luxuries - `n_pay` low pay (8) - `n_rent` rent takes a third of
  their pay - `n_far` lives far from work -
  `n_gone` a food the island no longer produces: uses `{gone}` as the object of a verb, in every clause
  ("I have not had {gone} in a while", "nobody has seen {gone} in a year") - `n_old` is 60 or over (knees,
  memory) - `n_alone` 30 or over with no spouse

Good clauses (6 each unless noted):

- `p_home` lives in a good home (8) - `p_roof` has a real roof over their head (not a shack) - `p_work` has a
  job - `p_food` eats well (8) - `p_care` has a good doctor - `p_safety` lives where crime is low -
  `p_liberty` feels free to speak - `p_fun` likes the entertainment on the island - `p_faith` happy with their
  church - `p_job` likes their job (8) - `p_place` lives somewhere pleasant - `p_respect` respects
  El Presidente - `p_pay` good pay (8) - `p_near` lives next to their work -
  `p_kind` a food the island always has: uses `{food}` as the object of a verb, in every clause
  ("I can always get {food}", "we never run out of {food}") - `p_spouse` is married: uses `{spouse}`, their
  husband's or wife's first name, in every clause ("{spouse} is waiting at home") - `p_kids` has children -
  `p_helped` used to be counted as in need and is not any more - `p_pension` retired and a pension is paid

Closers (file `clauses.lua` too): short deadpan sentences, 3 to 9 words, with their capital and full stop,
each of which must fit after ANY sentence of that kind, whatever the two clauses were:

- `but_closers` - after any "[Bad], but [good]." - 14. The speaker's dry view of the trade:
  "It evens out, they tell me."
- `and_closers` - after any "[Good] and [good]." - 14. A person not used to two good things at once:
  "I am trying not to get used to it."

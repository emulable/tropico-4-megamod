# More ways to say what the game already logs ("ids")

The game logs short event ids on each person ("going to work", "no food", "fired") and turns an id into words
when the panel is drawn. The file `ids.txt` in this folder lists all 196 ids with the game's own texts
(`game:`) and the alternatives the mod already has (`ours:`). A text may begin with a label in round brackets,
"(Can't Satisfy: Health) ..."; the game adds that label itself, so never write it. Read `style.md` first.

A line here is said at the moment the event happens ("I am off to eat"), by a person about whom you know only
that the event happened. Match the sentiment of the game's own text for that id.

Output shape, one entry per id, only NEW lines (never repeat or paraphrase a `game:` or `ours:` line):

```lua
	["no food"] = {
		"Line.",
		"Line.",
	},
```

---

## PART E: adults  (file `ids_adult.lua`)

For every id in `ids.txt` EXCEPT the ones listed under "leave out" below, write new lines so that the id ends
up with AT LEAST 3 `ours:` lines in total, and these common ones with at least 16 in total:

  wander, going to rest, going to satisfy need: Food, going to satisfy need: Fun, going to satisfy need: Faith,
  going to satisfy need: Health, no service: Health, no service: Faith, no service: Fun, no service: Lux,
  no food, no work, can not find home, going to work, low happiness, high happiness, low respect, high respect,
  salary increase, salary decrease, fired, new house, suppling food

Notes on particular ids:

- "going to work": may use `{work}` (their workplace) and `{pay}`; at least half the lines without braces.
- "work <Job>" ids are said while working at that job; "become <Job>" on the first day of that job.
- "Death: <cause>" ids are the person's last thought. The game's own are gallows humour ("I guess all that
  sugar did me in..."). Keep that register: brief, dry, no gore. 2 new lines each.
- "spouse death", "child death", "parent death", "family member arrested": sincere, quiet, no jokes.
- Fighting ids ("fighting ...", "fight for/against ...", "defend palace", "attack palace", "attack building",
  "killed in battle", "run away", "street riots ..."): short shouted or muttered lines. 2 new each.
- Faction ids ("... supporter"): the moment they decide which faction they lean to.
- "robbing", "run_away", "shootout" are said by a criminal; "shootoutP" by a policeman.

Leave out: every id with no `game:` text; and the tourists' ids, which are PART F: every id beginning with
"arrival", "check in hotel", "idle ", "leave island", "no attractions", "visit attraction", "on beach",
"guided tour", "Going to ".

---

## PART F: children and tourists  (files `ids_child.lua`, `ids_tourist.lua`)

Read the "Ages" section of `style.md` twice.

`ids_child.lua` - said by a child of 4 to 17 (write so it fits the whole range: no baby talk, no adult
concerns). For each id below write at least 5 new lines (8 for the first four). Where the game's own text is an
adult's thought (factions, luxuries, respect, work), the child's line is the child's version of it: what they
overheard at home, what it means for them.

  wander, going to rest, going to satisfy need: Food, no food,
  suppling food, going to satisfy need: Health, going to satisfy need: Faith, going to satisfy need: Fun,
  no service: Health, no service: Faith, no service: Fun, no service: Lux, need satisfied: Health,
  need satisfied: Faith, need satisfied: Fun, need satisfied: Lux, high school: study, new house,
  can not find home, low happiness, high happiness, low respect, high respect, watch speech, watch protest,
  am robbed, family member arrested (sincere), parent death (sincere, 3 lines), going to emigrate,
  capitalists supporter, communists supporter, intellectuals supporter, religious supporter,
  militarists supporter, environmentalists supporter, nationalists supporter

`ids_tourist.lua` - said by a foreign tourist on holiday (adults for the plain ids; a child of about 6 to 12
for the ids ending in "child"). Tourists are comfortable outsiders: sunburn, cameras, the hotel, the prices,
not noticing how the islanders live, or noticing for one second. For EVERY tourist id that has a `game:` text
(those beginning with "arrival", "check in hotel", "idle ", "leave island", "no attractions",
"visit attraction", "on beach", "guided tour") write 3 new lines. The four "arrival"/"idle" kinds are: slob
(cheap package tourist), eco (nature lover), spring (student on spring break), wealthy.

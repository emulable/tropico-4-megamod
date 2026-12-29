# Where the lines of English.txt are seen

`English.txt` has every text of the almanac's **People in Need** page. A translation (`German.txt`, `French.txt`, `Spanish.txt`, `Italian.txt`, `Polish.txt`, `Russian.txt`, `Koreana.txt`, `Japanese.txt`) has the same lines in the same order: line 20 is line 20. `python -I people-src/build.py` checks the files and puts them into `mod/t4people.lua`; `--check` changes nothing. The page is then switched on in that language.

## What stands in braces

| Written | What comes out |
| --- | --- |
| `{n}` | A value: a number, a finished list, or a name out of the game. Every such slot of the English line has to be in the translation once, in any order. |
| `{n:person\|people}` | Only a word, chosen by the number `n`; the number itself is `{n}`. Write as many as your language has forms, or none at all: `{n} {n:человек\|человека\|человек}`, `{n} {n:Stelle\|Stellen}`. An ending alone works too: `Stelle{n:\|n}`. |

You may choose words by **any** number of the line, also where the English does not: the English `{died} died` may need `{died:умер\|умерли\|умерли}`.

| Language | The first word is for | The second for | The third for |
| --- | --- | --- | --- |
| English, German, Italian, Spanish | 1 | everything else, 0 too | |
| French | 0 and 1 | everything else | |
| Russian | 1, 21, 31, 101 ... (not 11) | 2-4, 22-24 ... (not 12-14) | 0, 5-20, 25 ... |
| Polish | 1 only | 2-4, 22-24 ... (not 12-14) | 0, 5-21, 25 ... |
| Korean, Japanese | everything (one word is enough) | | |

Slots that need care:

- **`{share}`** is ` (76%)` with its own space in front, or nothing at all. Put it directly behind the word it belongs to, without a space: `{n:person|people}{share}.` How the brackets and the percent sign look is line 41.
- **`{list}`** is a finished list: "a home 3, work 2" or "Tenement 12, House 3, and others". It is best kept behind a colon, or in the one place described below.
- **`{name}`** and **`{mode}`** are the game's own words (a building, a prison's working mode), already in the player's language and always in their basic form.
- **`{who}`** is one of the seven beginnings in lines 248-254. See "Headlines".
- **`{line}`** is 40 (for safety and pollution of an area also 60 and 50), **`{top}`** is 59.
- Money is written as the game writes it in that language: `${pay}` in English, German, Russian, Korean and Japanese, `{pay} $` in French, Spanish and Italian, `{pay}$` in Polish.

Do not begin or end a line with a space. `<...>` tags do not occur in these lines and must not be added. Whole sentences are put behind one another by the page itself, with a space between them, so each has to stand by itself.

## The lines

A row label stands on the left half of a page, about 24 characters wide, with one or two numbers to its right; longer ones break into a second line, so keep them as short as the English. The pages have no tooltips and no chart titles (a line in the graph is known by the color of the tick beside its row); every row opens a report in the page's own place.

| Lines | Where | What goes in, and an example |
| --- | --- | --- |
| 1-15 | **Row labels** of the page "People in Need", from top to bottom. The first is also the row on the People tab, a link on the other two pages and the page's title; the next five, "Where People Live", "Help That Lasted a Year" and "Incarceration" are also titles of their pages or reports; "Report on Needs Met / Unmet" are the titles of the two written reports. The last line is not a label but the number beside "Help That Lasted a Year". | "(12 Months)": in the last twelve months. `{percent}%`: "85%" |
| 16-21 | **Row labels** of the page "Where People Live"; all but "No Home at All" and the last are also report titles. "Areas Between": neither high-crime nor safe. "No Home at All": people without even a shack. | |
| 22-28 | **Row labels** of the page "Incarceration". "Had Been There Before": of the people sent to prison, those who had been in prison before. The last two are also report titles. | |
| 29-31 | **Row labels** on the game's own Unemployment page (Economy tab). "Found Work": people who found work. | |
| 32-36 | **Titles** of reports, at the top of the page (one line, not much longer than the English). | |
| 37-40 | How lists are joined. The first joins every list; "or" is only used in line 175 ("No one is recorded ..."); "and others" ends a list of more than four buildings; the last is one entry: a building and a number. | "Tenement 12, House 3, Apartment 2, Mansion 1, and others" |
| 41 | The share behind a number, see `{share}` above. | "(76%)" |
| 42-46 | **Entries of a list**, a noun and a number: what people were in need of. They stand behind "By need:", "Died in need of:", "Left in need of:" and in brackets behind a number of people. | "By need: a home 12, work 3, health care 1." |
| 47-49 | A sentence in many reports, while there is nothing counted yet. | |
| 50-53 | **Report "People in Need"**: sentences. `{n}` of `{all}` people. "Tick a box": the box beside each row that draws it on the graph. | "12 of 340 people are recorded in need, because they have no home, ..." |
| 54-58 | First sentence of the **reports on the five needs** (home, work, food, health care, safety). "Satisfaction" is the game's word for a citizen's happiness with one thing. | "5 people are recorded poorly fed, since their own satisfaction with food is under 40." |
| 59-63 | The same sentence when it is nobody. | |
| 64-66 | Second sentence of those reports: the longest anyone has been waiting. Three ways, by the length: up to 23 months, whole years, years and months. `{years}` is always 2 or more. | "The longest wait on record is 2 years and 1 month." |
| 67-70 | Next paragraph of those reports. The numbers are people. The three sentences after the first follow it when they are not 0. | "This year 11 people have been helped, 5 have newly come into need, and 0 have come back into need after being helped. 2 people turned to crime. 1 person died and 0 left the island while they were still waiting." "Need" is the one need the report is about. |
| 71-80 | **Report "Without a Home"**. "Homeless" is the game's own row on the Economy page: use the word your language's game has there. `{list}`: buildings with the number of people. | "The homes on the island have room for 21 more families. 8 of the 36 adults without a home earn too little to be admitted to any open home. This is because a household's pay must be three times the rent." |
| 81-84 | **Report "Without Work"**. The first three are also used in "Jobs Created and Lost". `{plain}` is part of `{n}`. "Living by crime": people who have turned to crime for a living. | "21 jobs are open, including 5 that require no schooling." |
| 85-89 | **Reports "Poor Food", "Poor Health Care" and "Unsafe"**. "In that time": the twelve months of the line before it. The sentences on meals and on criminals are also used in "Report on Needs Unmet". | "7 people have a home where safety is under 40." |
| 90-96 | **Reports "People Helped" and "Back in Need"**. The first two say what the report records and begin with its title. `{list}`: see lines 42-46. | "This year it is 57 people so far. By need: a home 5, work 11." ("It" is the number of people helped, or back in need.) |
| 97-102 | **Report "Help That Lasted a Year"**: of `{all}` people whose twelve months are up, `{n}` did not fall back. The third line (without "Counted this year") is also in "Back in Need" and the two written reports. | "Counted this year, help lasted a full year for 34 of 40 people (85%)." "6 people were back in need sooner, after 5 months on average." |
| 103-108 | **Report "Left or Died in Need"**. | "Those who died were in need of: a home 2, food 1." |
| 109-114 | **Report "Jobs Created and Lost"**. `{made}`, `{lost}`: places of work. `{list}`: buildings with the number of places. | "Jobs were created at: Farm 12, Clinic 3." |
| 115-122 | **Report "Who Lives Where"** (its title is "Where People Live"): one paragraph for each kind of area. The two sentences on children and pay follow the area's own and are also used in the next reports. Three of the area lines are also used in the two written reports. | "High-crime areas: 7 people have a home there (18%). That is 2 children, 4 adults and 1 retired person. The average pay is $12." |
| 123-130 | First sentence of the **report on one kind of area**; the second four are for nobody. | "7 people (18%) have a home where the game's number for safety is under 40." |
| 131-134 | The other sentences of that report. The first follows "The average pay is $12." | "On the whole island it is $10." |
| 135-143 | **Report "Incarceration"**. `{again}` is part of `{n}`. `{list}`: lines 144-146. | "3 of 340 people (1%) are in prison at present, 2 for crime and 1 on other grounds." |
| 144-146 | **Entries of the list** in "The term for a person sent there today is:": building (and its working mode), and the length of the term. | "Prison (Convict Labor) 3 years, Labor Camp for life" |
| 147-154 | **Report "Turned to Crime"**. The last three are one sentence, by the length of time (see lines 64-66). "They" in the sentence with the colon: the people living by crime; the lines 155-162 follow it. | "5 people live by crime at present. In the last twelve months 2 people turned to crime and 11 found a job." |
| 155-162 | **Rows of a comparison** in the reports "The Year Before Prison" and "Turned to Crime": what `{n}` of the `{all}` people in prison (or living by crime) had gone without, and the percentage among everybody else. One row under the other, so not much longer than the English. | "Poor health care: 3 of 5 (60%), compared with 20% of other adults." |
| 163-167 | **Report "The Year Before Prison"**. | "This is on record for 3 of 5." |
| 168-173 | **Report "After Prison"**: people who were let out. "Both": a job and a home. | "4 of 6 (67%) have a home." |
| 174-175 | **"Report on Needs Met"**. The first has the people helped and what they were in need of. The second is used when some needs have nobody in them; its `{list}` is made of the lines 176-180, joined with ", " and "or". | "5 people have been helped this year (a home 3, work 2)." "No one is recorded without a home, poorly fed or unsafe." |
| 176-180 | **Entries** of that one list and of nothing else, so they can take whatever form your sentence in the line before needs. | |
| 181-184 | More sentences of "Report on Needs Met". The last one stands there when there is nothing else. | "5 jobs that require no schooling are open." |
| 185-188 | Both written reports: this year beside last year. | "These numbers are up since last year: without work 12 (from 3), living in polluted areas 40 (from 21)." |
| 189-195 | **Entries of the list** in "Up / Down since last year": people now, and last year. | "without work 12 (from 3)" |
| 196-204 | **"Report on Needs Unmet"**: one paragraph for each need, beginning with the need and a colon. The sentences without a colon follow the one before them. | "Work: 11 people are without work while 2 jobs are open, all of which require schooling." |
| 205-209 | The same report. | "Back in need: 5 people who were helped have returned to need this year (a home 1, food 4)." |
| 210-211 | The same report: one wait, or several. `{list}` is made of the next lines. | "Longest waits on record: without a home for 2 years and 1 month, unsafe for 14 months." |
| 212-226 | **Entries of that list**: a need and how long, three ways each (see lines 64-66). Only used there. | |
| 227-240 | Both written reports: how people feel about other things, happy and unhappy in turn. | "Liberty: 21 people are unhappy with their liberty (53%)." |
| 241-247 | "Report on Needs Unmet". Those about buildings and pay follow the sentence on entertainment or religion: "any" is entertainment, "of them" are the unhappy. "Eliminated": killed on the palace's order. The last one stands there when there is nothing else. | "5 of them earn less than the cheapest entrance, $11." |
| 248-254 | **The beginnings of headlines**, by the share of everyone: "People" (no share known), under 5%, under 20%, under 50%, under 85%, under 100%, all. | |
| 255-350 | **Headlines of "Report on Needs Unmet"**, see below. | "Many people cannot afford the rent." |
| 351-392 | **Headlines of "Report on Needs Met"**. | "Most people are moving into homes." |

## Headlines

The first line of the two written reports is a headline in color: one to two of these sentences. In English they are joined into one ("Many people cannot afford the rent and are bored."); in every other language they are printed as you write them, one after the other.

`{who}` is replaced by one of lines 248-254, always a group of people and always in the form you gave it there. If your sentence needs another form, write all seven out in it, in the order of those lines, and leave `{who}` away:

    У {who:людей|немногих людей|некоторых людей|многих людей|большинства людей|почти всех людей|всех людей} нет работы.

Lines that begin with "People" and have no `{who}` are always about people in general.

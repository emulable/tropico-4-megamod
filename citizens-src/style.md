# Writing lines for Tropico 4 citizens: the brief every writer follows

**Read first:** the chapter "Writing in the game's voice" in `docs/TROPICO-4-MODDING-GUIDE.md`. It says what this game laughs at, how a line is built, how to be sharp without being mean, and what a language model wants to write and what is wanted instead. It counts for every language.

We are adding lines to a mod for the 2011 game Tropico 4 (a banana-republic city builder: the player is "El
Presidente" of a small Caribbean island in the Cold War years, 1950 onward). When the player clicks a citizen, a
panel shows the last few things that person thought, each one or two short sentences in the first person. The
mod gives every thought more ways to be said, and writes one extra thought from the person's own situation.

Keep them as plain as the game's own.

## The voice (rewritten 2026-12-27)

The model is the game's own text: `Game/thoughts.lua`, 444 thoughts, half of them under 57 characters, about 11 words,
mostly one sentence. Read a hundred of them before writing one. The first version of these lines ran to 72 characters
and two or three sentences, and the player found them too detailed, too fancy and written-sounding.

- 30 to 65 characters. Never over 80. One sentence about half the time, two short ones otherwise.
- Say the thing straight out: "I've been looking for work for weeks." "The rent is too high!" A feeling, a complaint, a
  hope or one quick joke that everybody gets at first reading.
- Everyday words, and contractions as people talk: I'm, don't, can't, it's.
- Exclamation marks and questions are fine now and then. The game uses both.
- Sad things are said simply and kindly. Never mock the person for their trouble.
- Every line fits the situation it stands under, and stands alone.
- Funny is welcome, quick is a must. If it takes a second look, write it plainer.

Not wanted: three-beat stories with a twist, a clerk or cousin or goat brought in to carry the joke, balanced or mirrored
sentences, wise sayings and paradoxes, odd exact details, feelings given to objects, a last sentence that explains or
tops the joke.

Lines the player liked, and the upper limit of clever (one line in five at most):

- "I passed the same palm tree three times. We are friends now."
- "I waited for a doctor. Then I got better out of boredom."
- "They said it was not personal. It felt personal."
- "Fun starts at $12. I stop at $5."
- "I am good at my job. That is the sad part."

For variety, take a different construction each time: "How the jokes are put together" in the guide. A citizen's line stays
short and plain, so a slip, a comfort that makes it worse or a shrug fits better than a sales pitch.

## What to avoid

- Corny or cringey: puns, wordplay on names, "LOL"-style punchlines, rhymes, modern
  slang, internet humour, pop-culture references, anything winking at the player. No "amigo", "ay caramba",
  sombreros, or other tourist-brochure Spanish. No stereotypes about any group.
- Sermons, slogans, morals, political theory, or words like "system", "oppression", "inequality",
  "marginalized", "framework". These are ordinary people talking about their day.
- Repeating one joke shape. If three lines in a row end with "I checked.", rewrite two of them. Vary the
  shapes: understatement, a small concrete image, a comparison, a quoted remark from a mother or a clerk, plain
  sincerity.
- The same idea as a line that is already in the bank for that entry (the existing lines are listed for you).
- Real people, brands, or anything after about 1990. El Presidente is never "he" or "she": say "El Presidente".
- Crude or sexual content, slurs, jokes about a person's race, sex, religion or disability.
- A double quote character inside a line, a backslash, or any character that is not plain ASCII. Use a single
  quote for quoted speech: 'You again,' he said.
- Semicolons and dashes used as pauses. Use a full stop.

## Ages

Every line is said by a person of a stated age group, and has to sound like that age:

- toddler (0 to 3): a few words of baby-level thought ("Mama. Ball. Mama again."), or an adult narrator's
  deadpan seen from toddler height is NOT wanted. Keep it tiny and literal.
- child (4 to 12): what a child notices and repeats from adults without understanding it. Mama, Papa,
  grandmother, school, games, animals. No jobs, pay, rent, politics of their own, romance, drinking.
- teen (13 to 17): bored, proud, waiting to be grown; school, chores, the future. Still no drinking or romance.
- adult (18 to 59): work, pay, rent, family, the government.
- elder (60 and over): knees, memory, how it was, the pension, the young.

## Words filled in by the game

Some lines can contain a word in braces that the game fills in from the person. Use a word only where your
assignment lists it, write it exactly as shown, and for every entry write most of the lines WITHOUT any braces
(a line with a word is skipped when the word is missing).

- `{work}` the building they work at, as the game names it: "Farm", "Construction Office", "Cannery". Write
  "the {work}".
- `{pay}` their monthly pay, a number. Write "${pay}".
- `{home}` the building they live in: "Tenement", "Country House", "Apartment Block". Write "the {home}".
- `{rent}` their rent, a number. Write "${rent}".
- `{spouse}` their husband's or wife's first name.
- `{kids}` how many children they have (2 or more), a number.
- `{age}` their age in years, a number.
- `{country}` where they came from, ready to follow "from": "Cuba", "the US".
- `{months}` how long they have been in this need: "8 months", "2 years and 3 months".
- `{many}` how many people on the island are in the same need, a number of 3 or more.
- `{price}` the lowest pay that gets a person into any place of entertainment, a number. Write "${price}".
- `{parentwork}` (children) the building their mother or father works at. Write "the {parentwork}".
- `{school}` (children) their school, as the game names it. Write "the {school}".

## The file you write

Plain Lua table entries, exactly in the shape your assignment shows, tab-indented, one line of text per row:

```lua
	key_or_id = {
		"First line.",
		"Second line.",
	},
```

Write ONLY your output file, at the path your assignment gives. Do not edit any other file, do not start the
game, do not run tests. When done, reply with: the file path, how many entries and lines you wrote, and anything
you were unsure about. Before you finish, re-read every line once against "What to avoid" and cut or rewrite
the weak ones: fewer good lines are better than many flat ones, but meet the minimum count for every entry.

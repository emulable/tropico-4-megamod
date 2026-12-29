# Translating the citizens' thoughts: the rules every translator follows

**Read first:** the chapter "Writing in the game's voice" in `C:/Games/Tropico 4/ui4k-dev/docs/TROPICO-4-MODDING-GUIDE.md`. It says what this game laughs at, how a line is built, how to be sharp without being mean, and what a language model wants to write and what is wanted instead. It counts for every language.

Tropico 4 (2011) is a banana-republic city builder: the player is El Presidente of a small Caribbean island, 1950
onward. Click a citizen and a panel shows the last things that person thought, each one or two short sentences in the
first person. A mod adds about 3,300 such lines in English. They now go into the game's other languages.

**The one thing that matters: no line may sound awkward or translated.** Keep the translation conservative where
there is any doubt. So:

- Say what a real person of that age would say in your language in that situation. Translate the meaning, not the words.
- As short and plain as the English. Everyday spoken language. No slang that dates or is regional, no fancy words.
- If a joke or an idiom does not carry over, write a plain line with the same feeling. If you still have a doubt,
  write a single `-` in place of the line: it is then left out in your language, and nothing breaks. Leaving out one
  line in ten is fine, one in five is fine for the hard groups. Try to keep at least two lines for each situation.
- Two lines of one situation must not come out the same. If they would, leave one out.
- Read `ref` first (its path is in your assignment): the game's own thoughts in English and in your language, and the
  game's own words for buildings, laws and groups. Use the game's words. Match how those thoughts talk: how casual
  they are, how they write quotes, exclamation marks, money, and what they call El Presidente and the Tropicans.
- Neutral, standard language: German for all German-speaking countries, French of France, Spanish as the game writes
  it, and so on.

## Who is speaking

Each situation starts with a line `# table | key | said by: ... | about: ...`. The age matters: a child of four to
twelve sounds like one, and talks to nobody formally. "about" is the game's own line or the label for that situation.

The speaker can be a man or a woman, a boy or a girl. Where your grammar shows it, first look for a natural wording
that doesn't. Where there is none, write both endings in square brackets, the man's first:
`Estoy cansad[o|a].` `Je suis content[|e].` `Stracił[em|am] pracę.` `Ich bin [Rentner|Rentnerin].`
The game picks one. Use this only for the SPEAKER. A husband, wife, child, neighbor or boss may be either, so choose
wording that fits both, or leave the line out. (Children speaking of Mama or Papa: those are what they are.)

## Words filled in by the game

A word in braces is filled in by the game. Keep it exactly, or drop it if the sentence reads better without. Never use
one that the English line doesn't have (`{ago2}` may stand for `{ago}`). What each becomes in your language is in the
table in your assignment. Leave the line out if it cannot be made to fit every value.

- `{spouse}`, `{late}` (somebody who died), `{mate}` (a coworker, neighbor or classmate): a first name, man or woman.
- `{pay}`, `{rent}`, `{price}`: a number. Write the money the way the game does in your language, with `$`.
- `{kids}`: a number, 2 or more. `{age}`: a number.

## Half sentences (table CLAUSES)

These are joined in pairs by the game, one from each of two situations: "My knees hurt, but the food is good." Keys
beginning `n_` are complaints, `p_` are good things. A complaint stands first, then the joining word, then a good thing. Two good
things are joined with "and". The joining words of your language are in your assignment. So each half must be a complete
main clause that works before AND after the joining word:

- no full stop, comma, question or exclamation mark; begin with a small letter unless the word always has a capital;
- don't begin with "but", "and", "also", "at least" or the like; don't use words that refer to the other half.
- `but_closers` and `and_closers` are ordinary short sentences that come after such a pair.

Table TAILS: a short second sentence, added after a line like "I'm going to eat." or "Off to church."

## Not wanted

- Anything crude, any stereotype, any modern internet slang. El Presidente's sex: avoid "he" or "she" for El Presidente where it
  is easy, the way the game does.
- Dashes or semicolons as pauses, three dots more than now and then, curly quotes, emoji.
- Explaining the joke. Making the line longer or cleverer than the English.

## The files

Your assignment names the part files (`partN.txt`). For each, write `citizens-src/lang/<Language>/partN.txt`, UTF-8:
one row for every numbered row, `0123|your line` or `0123|-`, in the same order, no `#` rows needed. Work part by part
and after each one run the checker, and fix what it reports:

    python -I citizens-src/lang/check.py <Language> partN

When all your parts are written, read each of your files once more from top to bottom as a player would, without the
English in mind, and fix or drop (`-`) whatever sounds stiff. Write nothing else, change no other file, start no game.
Reply with: how many lines written, how many left out, and anything the next reader should know. Keep it short.

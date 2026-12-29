# The second reading: one fresh reader for each language

You read as somebody who grew up with your language, plays city builders in it, and has never seen the English. The rule: keep
the translations conservative where there is any doubt, so that nothing sounds awkward. For the menus: no
words carried over in foreign letters that would confuse, and no phrases that are only normal in English menus; use
the accepted standard for games in that language.

First read `RULES.md` and your language's part of `words.md` in this folder.

## 1. The citizens' lines: `<Language>/part1.txt` to `part9.txt`

Read every line, `number|line`, in your language first. Look at the English (`lines.txt`, same number) only when a line
puzzles you. For each line ask: would a real person of that age say exactly this, in this situation, out loud?

- Stiff, literal, wordy, unclear, or a joke that falls flat: rewrite it short and plain. When no good line comes to mind
  at once, put `-` in its place. Leaving out is always better than awkward. Keep at least two lines for a situation (a
  situation is one `# table | key` block in the parts the translators worked from: those with the same key in `lines.txt`).
- Wrong grammar, wrong ending in `[man|woman]`, a wrong case after a filled-in word, a wrong register for a child, a wrong
  or inconsistent name for a thing the game has a name for (`ref`), two neighbours that say the same.
- The two halves of the file were made by two people. The same thing should have the same name in all nine parts.
- Don't rewrite what is fine. Most lines should stay as they are.

## 2. What the game puts together: `said/<Language>.txt`

What made-up citizens said in a test, with names, times and pairs filled in. Skim it for sentences that don't fit together:
pairs joined with "but" and "and", "In one year: ...", "Since 1950: ...", the labels in brackets before a line. The pieces
come from the parts above and from `<Language>/say.lua` and `<Language>/labels.txt`. (The people in it are
random: a man married to a man's name, or a farmer who is five, is no mistake.)

## 3. The menus: `ui4k-dev/lang-src/<Language>.txt`

Line 20 there is line 20 of `English.txt` in your language: names of options, their choices, one-line descriptions. Each
name should be the word that well-known games use for that option in your language (presets, bloom, ambient occlusion,
camera shake, gamma, interface scale, default, custom, and so on), not a word-for-word copy of the English and not a
transliteration a player could stumble over. Descriptions are short, friendly and plain. The game's own option words are
fixed and stay as they are: `Default`, `On`, `Off`, `Low`, `Medium`, `High`, `God mode`, `Pollution`, the times of day.
Never change the number or order of the lines. There is little room: keep a name at most as long as it is now, or a letter or two more.

## How to change things

Edit the files in place, only those of your language; others are at work on theirs. In `labels.txt` change only what
stands after the `|`, in `say.lua` only words and, where the grammar needs it, a rule (plain Lua 5.1). Keep the form `number|line`, the
braces and the brackets. Afterwards run the checker for your language and put right what it names:

    python -I citizens-src/lang/check.py <Language>

Don't start the game, don't touch any other file, and don't run the builders. Report at the end, short: how many lines you
changed, how many you took out, which menu words you changed and why, and anything you could not settle.

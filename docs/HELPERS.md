# Working on a game mod with AI helpers

These are suggestions for anyone modding Tropico 4, or another well known game, with an AI coding assistant that can start helpers of its own. The numbers come from this project, run in Claude Code, with prices and behavior as of December 2026, so check them again before you count on them.

## What a helper costs

A helper starts with nothing from your chat. It gets its instructions, its tools, the project's `CLAUDE.md` if there is one, and whatever you write to it, and all of that is paid for again with every new helper. We measured about 52,000 tokens before a helper had read a single file, and the helpers that searched or reviewed code used 80,000 to 145,000.

After that, every step a helper takes reads everything it's holding again. Most of that comes out of a cache at a fraction of the price, but a helper that takes twenty steps still costs several times one that takes three.

Your own chat is usually the most expensive reader of all, because it reads its whole history again on every reply. Start a new chat for a new subject, and have helpers write long results to files and answer you in a few lines.

## Who does what

| Job | Who | Why |
|---|---|---|
| A few lines of code, a lookup, a single command | the chat you're already in | a helper would cost more to start than the job does |
| Putting known facts into documents, renaming, sorting, simple searches | Sonnet at low effort | it's cheap and does what a clear brief says |
| Checking many texts for one simple thing | Haiku | very cheap, but it needs a forced answer for every item and it invents some |
| Searching the web, reading lots of code, writing test scripts | Sonnet | a good price for work with many steps |
| New code that hooks into the game, design, and reviewing what's been built | Fable, or Opus | they find faults that nobody asked them about |
| Translating or writing lines that have to be funny | Opus at high effort | the voice is worth the extra cost |

Scripts cost nothing to run, so anything that can be counted, merged or compared by a script shouldn't be given to a model at all.

## One helper or a new one

Sending a second job to a helper you already have is cheaper when the job is about the same files and you send it within a few minutes, while the cache is still warm (five minutes for a helper, unless you change it). Start a new one when the next job is about something else, because an old helper reads all its old work again on every step. Two to four related pieces in one helper has worked well here. Haiku is the exception, since its price goes up five times once a request passes 100,000 tokens, so give it one modest job and let it finish.

A very small job is never worth a helper. Save them up and send them together.

## What to tell a helper

A helper that doesn't know why it's doing something will do the nearest ordinary thing, and then you pay to have it done again. Put these in the brief, in this order.

1. **What this is.** "A mod for Tropico 4, a city building game from 2011. Its scripts are Lua."
2. **Why the job matters and what would make it good.** For example: "The player wants the city to look lit by itself at night, so no lamp may show as a dot or a spotlight."
3. **The files to read**, and the one section of the [modding guide](TROPICO-4-MODDING-GUIDE.md) that covers the subject, instead of the whole guide.
4. **The traps** for this job (the lists below).
5. **What not to do**, such as editing other files, starting the game or committing.
6. **What to send back**, and how short.

### Fable and Opus

Give them the goal, what you've already ruled out, and room to disagree. Ask for an opinion on the bigger picture as well as the answer. A review of the whole lighting code took one Fable helper three and a half minutes, and it found a test script that was measuring nothing, which the model that wrote it had missed. They don't need the steps spelled out. They do need to be told what has only been guessed and what has been measured, or they'll build on a guess.

### Sonnet

Give it the facts to work from, the exact files, and what done looks like. It does well with a clear list and less well when it has to guess what you meant. Tell it not to add anything beyond the facts.

### Haiku

Give it one kind of question and make it answer every line, with a fixed set of answers to choose from. It will find most of what's there and also report things that aren't, so treat its finds as candidates for someone else to check. In our runs it was poor at saying what type a thing was, and leaving its effort setting alone worked best.

## Traps to mention for Tropico 4

Copy the ones that fit the job.

- The game's Lua has whole numbers only, 32 bits, so big multiplications overflow. See [the Lua dialect](TROPICO-4-MODDING-GUIDE.md#the-lua-dialect-and-its-traps).
- People are replaced by new objects when they change jobs or grow up, so anything you keep about a person has to move with them. See [Citizens](TROPICO-4-MODDING-GUIDE.md#citizens).
- Anything a mod creates or changes in the city can end up in the saved game. A save has to load without the mod.
- Many settings and functions look useful and do nothing. See [the list](TROPICO-4-MODDING-GUIDE.md#things-that-look-useful-but-do-nothing).
- Reading a member an object doesn't have logs an error each time, which can slow the game badly.
- A change can pass every check that runs without the game and still be wrong in the game, so look at it in the game. See [Testing without playing](TROPICO-4-MODDING-GUIDE.md#testing-without-playing).

## Prices

In US dollars per million tokens. A subscription counts usage in its own way, so use these to compare jobs with each other.

| Model | Input | Read from cache | Output |
|---|---|---|---|
| Haiku 5.5, requests under 100,000 tokens | 0.10 | 0.01 | 0.50 |
| Sonnet 5.6 | 2 | 0.10 | 10 |
| Opus 5.6 | 4 | 0.20 | 20 |
| Fable 5.2 | 8 | 0.20 | 40 |

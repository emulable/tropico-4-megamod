# `<Language>/say.lua`: how each language puts words together

build.py copies these into mod/t4citizens_lang.lua.
What each entry is for (the English ones stand in engine.lua, table ENGLISH):
  names      true: the mod's added names fit this game's names (they are in Latin letters)
  number, times, nth, span, hours, counted: a number, "twice", "second", a stretch of time (and its form after
             "seit" or "od"), hours with their unit, "three jobs". nil: no such form here, and the line is not used
  country    where somebody is from, in the form words.md promises the translators; nil: no line names it
  food, gone the foods, and their form after "no more"
  but, but_least, both: between the halves of a pair. both_apart: the second half is a sentence of its own
  last       before the last thing in a list    year, since, repeated: for the year and the life in one sentence
  capital    capital letters for letters of two bytes at the beginning of a line
  YEAR       as year.lua, but things and not deeds: "In one year: a wedding and a robbery. What a year!"

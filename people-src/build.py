"""Puts the translations of the People in Need page into mod/t4people.lua.

    python -I people-src/build.py            (--check: change nothing, only say whether the file is up to date)

Each language is a text file here with the same lines as English.txt: line 20 of German.txt is line 20 of English.txt in
German. The files are named after the game's own language names (Korean is "Koreana"). PLACES.md says where each line is
seen and what goes into the braces. The tables land between the two marker lines at the end of t4people.lua, and the
page is switched on in every language that has one; everything else in that file is left alone.

The English lines are the texts marked in t4people.lua with S("...") or W"...". The build stops when one of them is
missing from English.txt or a line there is not used, and when a translation has a line too many or too few, an empty
line, other slots than the English line, or stray braces.
"""
import io
import os
import re
import sys
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
TARGET = os.path.join(os.path.dirname(HERE), "mod", "t4people.lua")
BEGIN = "-- [words begin] made by people-src/build.py: change people-src/*.txt, not these lines"
END = "-- [words end]"
FORMS = {"Russian": 3, "Polish": 3, "Koreana": 1, "Japanese": 1}   # how many words {n:...} can have; the others have two
WHO = 7                                                            # and {who:...}: People, A few people, ... All people
SLOT = re.compile(r"\{(\w+)(?::([^{}]*))?\}")
LUA = re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|(?P<text>"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\')|(?P<word>[A-Za-z_]\w*)|(?P<sign>\.\.|[^\s])', re.S)


def lines(name):
    with io.open(os.path.join(HERE, name + ".txt"), encoding="utf-8-sig") as f:
        text = f.read()
    if not text.endswith("\n"):
        text += "\n"
    return text.split("\n")[:-1]


def quoted(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def used(source):
    """The texts marked in the Lua file, in its order. A "!" in front (see the headlines there) is not part of the text."""
    found, tokens = [], [m for m in LUA.finditer(source) if m.group("text") or m.group("word") or m.group("sign")]
    for i, m in enumerate(tokens):
        if m.group() not in ("S", "W"):
            continue
        j = i + 1
        if j < len(tokens) and tokens[j].group() == "(":
            j += 1
        if j >= len(tokens) or not tokens[j].group("text"):
            continue
        text = re.sub(r"\\(.)", r"\1", tokens[j].group()[1:-1]).lstrip("!")
        if j + 1 < len(tokens) and tokens[j + 1].group() == "..":
            sys.exit("t4people.lua: this text is put together from pieces: " + text)
        if text not in found:
            found.append(text)
    return found


def slots(text):
    """The values a line prints, the values it chooses words by, and what is wrong with its braces."""
    printed, chosen = Counter(), []
    for name, words in SLOT.findall(text):
        if words:
            chosen.append((name, words.count("|") + 1))
        else:
            printed[name] += 1
    return printed, chosen, re.search(r"[{}|]", SLOT.sub("", text)) or re.search(r"\{\w+:\}", text)


def problem(language, english, own):
    """What is wrong with one translated line, or nothing."""
    if not own.strip():
        return "is empty"
    if own != own.strip():
        return "has spaces around it"
    want, by, _ = slots(english)
    got, chosen, stray = slots(own)
    if stray:
        return "has a stray brace or bar"
    names = set(want) | set(name for name, _ in by)
    for name, words in chosen:
        if name not in names:
            return "has a slot the English line does not have: {%s:...}" % name
        if name == "who":
            if words != WHO:
                return "has %d words in {who:...}, there are %d" % (words, WHO)
            got["who"] += 1
        elif words > FORMS.get(language, 2):
            return "has %d words in {%s:...}, %s has %d" % (words, name, language, FORMS.get(language, 2))
    if got != want:
        return "has the slots %s, the English line %s" % (sorted(got.elements()), sorted(want.elements()))
    if " {share}" in own:
        return "has a space before {share}, which brings its own"
    if sorted(re.findall(r"<[^>]*>?", own)) != sorted(re.findall(r"<[^>]*>?", english)):
        return "has other tags than the English line"


def main():
    check = "--check" in sys.argv    # change nothing, only say whether the file is up to date
    with io.open(TARGET, encoding="utf-8", newline="") as f:
        source = f.read()
    nl = "\r\n" if "\r\n" in source else "\n"
    source = source.replace("\r\n", "\n")
    before, found, rest = source.partition(BEGIN + "\n")
    after = rest.partition(END + "\n")[2] if found else ""
    english, texts = lines("English"), used(before + after)
    wrong = ["English.txt has a line twice: " + t for t, n in Counter(english).items() if n > 1]
    wrong += ["not in English.txt: " + t for t in texts if t not in english]
    wrong += ["not used in t4people.lua: " + t for t in english if t not in texts]
    wrong += ["English.txt, line %d has stray braces or spaces" % (i + 1) for i, t in enumerate(english) if slots(t)[2] or t != t.strip()]
    if wrong:
        sys.exit("\n".join(wrong))
    out, languages = [BEGIN], sorted(f[:-4] for f in os.listdir(HERE) if f.endswith(".txt") and f != "English.txt")
    for name in languages:
        own = lines(name)
        if len(own) != len(english):
            wrong.append("%s.txt has %d lines, English.txt has %d" % (name, len(own), len(english)))
        found_here = [(i + 1, problem(name, *pair)) for i, pair in enumerate(zip(english, own))]
        wrong += ["%s.txt, line %d %s" % (name, i, what) for i, what in found_here if what]
        out.append("WORDS[%s] = {" % quoted(name.lower()))
        out += ["\t[%s] = %s," % (quoted(a), quoted(b)) for a, b in zip(english, own)]
        out.append("}")
    if wrong:    # (of all languages: somebody else may be at work on another one)
        sys.exit("\n".join(wrong))
    out.append(END)
    if not found:
        before = before.rstrip("\n") + "\n\n"
    text = before + "\n".join(out) + "\n" + after
    if check:
        if text != source:
            sys.exit("run people-src/build.py again for t4people.lua")
        print("the texts in t4people.lua are up to date: %d, in %d other languages" % (len(english), len(languages)))
        return
    with io.open(TARGET, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", nl))
    print("t4people.lua: %d texts in %d other languages%s" % (len(english), len(languages), ": " + ", ".join(languages) if languages else ""))


if __name__ == "__main__":
    main()

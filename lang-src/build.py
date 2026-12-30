"""Puts the menu translations into the mod's files.

    python -I lang-src/build.py            (--check: change nothing, only say whether they are up to date)

Each language is a text file here with the same lines as English.txt: line 20 of German.txt is line 20 of English.txt
in German. The files are named after the game's own language names (Korean is "Koreana"). An English line that is
missing from the mod's files, a missing line or a line too many stops the build. The tables land between the two
marker lines at the end of each .lua file; everything else in those files is left alone.
"""
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.join(os.path.dirname(HERE), "mod")
BEGIN = "-- [words begin] made by lang-src/build.py: change lang-src/*.txt, not these lines"
END = "-- [words end]"
# the texts of the other files; every other line belongs to Mod Options (t4rules.lua)
OTHERS = {
    "ui4k.lua": ["UI Size", "Borderless", "(not installed)", "GitHub releases"],
    "t4cursor.lua": ["Cursor Size", "Cursor Shadow", "Original", "On", "Off"],
    "t4gfx.lua": ["Extreme", "Maximum", "Max", "Reload to apply", "Recommended"],
    "t4fonts.lua": ["couldn't be copied into the game's folder",
                    "not a TrueType font",
                    "several fonts in one file",
                    "can't be read",
                    "some letters are missing",
                    "still zipped",
                    "too big",
                    "too wide",
                    "too tall",
                    "This is not a TrueType font, and the game can draw no other kind. Many fonts come in both kinds, so look for the .ttf file of this one.",
                    "There are several fonts in this file, and the game can only read files with one.",
                    "This file is still zipped. Unzip it here, and the game will find the fonts that were in it.",
                    "This file is damaged or incomplete, and it could crash the game. Download it again, or get the font from another place.",
                    "The game stopped while it was taking in this font. To let it try once more, give the file another name.",
                    "This file is too big for the game's memory.",
                    "These letters, numbers or signs are missing, or they are empty:",
                    "The letters are too wide for the menus. Even at the smallest size, long lines would lose their ends.",
                    "Some strokes reach so far up or down that the letters themselves would be too small to read.",
                    "So the font is not used, but the file itself was not changed."],
    "t4walk.lua": ["First Person", "Menu", "W A S D: walk, Shift: run, mouse: look around",
                   "Exit", "No Interruptions",
                   "Turns off the HUD completely. Messages wait until you leave. Press Esc or Back to leave.",
                   "Autosaves your game.", "Save your game first.",
                   "Do you want to leave first person?", "Not while they are indoors."],
}


def lines(name):
    with io.open(os.path.join(HERE, name + ".txt"), encoding="utf-8") as f:
        text = f.read()
    if not text.endswith("\n"):
        text += "\n"
    return text.split("\n")[:-1]


def quoted(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    check = "--check" in sys.argv    # change nothing, only say whether the files are up to date
    stale = []
    english = lines("English")
    if len(set(english)) != len(english):
        sys.exit("English.txt has a line twice")
    languages = sorted(f[:-4] for f in os.listdir(HERE) if f.endswith(".txt") and f != "English.txt")
    table = {}
    for name in languages:
        own = lines(name)
        if len(own) != len(english):
            sys.exit("%s.txt has %d lines, English.txt has %d" % (name, len(own), len(english)))
        for i, text in enumerate(own):
            if not text.strip() or text != text.strip():
                sys.exit("%s.txt, line %d is empty or has spaces around it" % (name, i + 1))
        if name == "Arabic":    # the game does not join Arabic letters: the file is in ordinary letters, the mod gets joined ones
            sys.path.insert(0, HERE)
            from arabic_shape import shape
            own = [shape(text) for text in own]
        table[name] = dict(zip(english, own))
    only_others = set(sum(OTHERS.values(), []))
    for file in ["t4rules.lua"] + sorted(OTHERS):
        path = os.path.join(MOD, file)
        with io.open(path, encoding="utf-8", newline="") as f:
            source = f.read()
        nl = "\r\n" if "\r\n" in source else "\n"
        source = source.replace("\r\n", "\n")
        before, found, rest = source.partition(BEGIN + "\n")
        after = rest.partition(END + "\n")[2] if found else ""
        body = before + after
        wanted = OTHERS.get(file) or [t for t in english if quoted(t) in body or "'" + t + "'" in body]
        if file == "t4rules.lua":
            lost = [t for t in english if t not in wanted and t not in only_others]
            if lost:
                sys.exit("not in t4rules.lua: " + " | ".join(lost))
        else:
            lost = [t for t in wanted if t not in body]
            if lost:
                sys.exit("not in %s: %s" % (file, " | ".join(lost)))
        out = [BEGIN]
        for name in languages:
            out.append("WORDS[%s] = {" % quoted(name.lower()))
            out += ["\t[%s] = %s," % (quoted(t), quoted(table[name][t])) for t in wanted if table[name][t] != t]
            out.append("}")
        out.append(END)
        if not found:
            before = before.rstrip("\n") + "\n\n"
        text = before + "\n".join(out) + "\n" + after
        if check:
            if text != source:
                stale.append(file)
            continue
        with io.open(path, "w", encoding="utf-8", newline="") as f:
            f.write(text.replace("\n", nl))
        print("%s: %d texts in %d languages" % (file, len(wanted), len(languages)))
    if stale:
        sys.exit("run lang-src/build.py again for: " + ", ".join(stale))


if __name__ == "__main__":
    main()

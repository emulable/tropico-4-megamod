# Checks one language of the citizens' lines: python -I citizens-src/lang/check.py <Language> [part1 part2 ...]
# lines.txt is the list of English lines (number|table|situation|English); <Language>/partN.txt holds number|line.
import io, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
sys.stdout.reconfigure(encoding="utf-8")
PARTS = {}	# part -> the numbers in it
def read(p): return io.open(os.path.join(here, p), encoding="utf-8-sig").read().replace("\r\n", "\n").split("\n")
LINES = {}
for row in read("lines.txt"):
    if row:
        no, table, key, text = row.split("|", 3)
        LINES[no] = (table, key, text)
for row in read("parts.txt"):
    if row:
        name, first, last = row.split()
        PARTS[name] = [n for n in LINES if first <= n <= last]
LETTERS = dict(row.split("\t", 1) for row in read("letters.txt") if row)
def check(lang, parts):
    bad, wrote, left = [], 0, 0
    said, count = {}, {}
    for part in parts:
        path = os.path.join(here, lang, part + ".txt")
        if not os.path.exists(path): bad.append("no file " + path); continue
        rows = {}
        for i, row in enumerate(read(os.path.join(lang, part + ".txt")), 1):
            if not row.strip() or row.startswith("#"): continue
            m = re.match(r"^(\d{4})\|(.*)$", row)
            if not m: bad.append("%s row %d: not number|line: %s" % (part, i, row[:60])); continue
            if m.group(1) in rows: bad.append("%s: %s is there twice" % (part, m.group(1)))
            rows[m.group(1)] = m.group(2)
        for no in PARTS[part]:
            if no not in rows: bad.append("%s: %s is missing: %s" % (part, no, LINES[no][2])); continue
            table, key, english = LINES[no]
            text = rows[no]
            count.setdefault((table, key), 0)
            if text.strip() == "-": left += 1; continue
            wrote += 1
            count[(table, key)] += 1
            say = lambda what: bad.append("%s: %s [%s] %s" % (no, what, key, text))
            if text != text.strip() or "  " in text or not text: say("spaces")
            allowed = set(re.findall(r"\{(\w+)\}", english))
            if "ago" in allowed: allowed.add("ago2")
            for w in re.findall(r"\{(\w+)\}", text):
                if w not in allowed: say("the English line has no {%s}" % w)
            plain = re.sub(r"\{\w+\}", "", text)
            if "{" in plain or "}" in plain: say("stray brace")
            if lang == "Arabic" and re.search(r"[\u0621-\u064a][\[{]|[\]}][\u0621-\u064a]", text): say("mid-word ending, or a letter stuck to a filled-in word")
            plain = re.sub(r"\[[^\[\]|]*\|[^\[\]|]*\]", "", plain)
            if re.search(r"[\[\]|]", plain): say("ending in brackets must be [man|woman]")
            odd = sorted({ch for ch in re.sub(r"\{\w+\}", "", text) if ch not in LETTERS[lang] and ch not in "{}[]|" and not (lang == "Koreana" and "\uac00" <= ch <= "\ud7a3") and ch not in "ëï"})	# (the game's Korean font, NanumGothic, has every syllable, and Gnuolane has ë and ï: looked up in the font files)
            if odd: say("the game never uses %s in this language" % " ".join("%s(U+%04X)" % (c, ord(c)) for c in odd))
            if ";" in text or " - " in text or "--" in text: say("dash or semicolon")
            if len(text) > (60 if lang == "Koreana" else 115): say("long (%d)" % len(text))
            if table == "CLAUSES" and "closers" not in key and re.search(r"[.!?,]", text): say("a half sentence has no marks")
            if (table, key, text) in said: say("the same as %s" % said[(table, key, text)])
            said[(table, key, text)] = no
            if text == english and len(english) > 12: say("still English")
    few = ["%s %s" % k for k, n in count.items() if n == 0]
    for b in bad: print("  " + b)
    if few: print("  situations with no line at all (allowed, but look again): " + ", ".join(few))
    print("%s %s: %d lines, %d left out, %d to fix" % (lang, " ".join(parts), wrote, left, len(bad)))
    return len(bad)
if __name__ == "__main__":
    sys.exit(1 if check(sys.argv[1], sys.argv[2:] or sorted(PARTS)) else 0)

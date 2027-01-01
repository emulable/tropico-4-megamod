# Puts mod/t4citizens_lang.lua together: the citizens' lines in the game's other languages.
#   python -I citizens-src/lang/build.py [languages ...]     (after citizens-src/assemble.py; all seven when none is named)
#   lines.txt      the English lines that were translated, numbered: number|table|situation|English
#   <Language>/    the translations, number|line; "-" or no row: left out in that language
#   <Language>/say.lua      numbers, time spans, foods and the like (SAY.md says what is what)
#   <Language>/labels.txt   what stands in brackets before a line
# An English line that has changed or gone since it was translated takes its translations out with it (they are named).
import io, os, re, sys
sys.stdout.reconfigure(encoding="utf-8")
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here))
ALL = ("German", "French", "Spanish", "Italian", "Polish", "Koreana", "Arabic")
sys.path.insert(0, os.path.join(root, "arabic")); from shape import shape    # (joins Arabic letters: the game draws them one by one)
langs = [a for a in sys.argv[1:] if a in ALL] or ALL
def read(p): return io.open(p, encoding="utf-8-sig").read().replace("\r\n", "\n")
bank = read(os.path.join(root, "mod", "t4citizens.lua"))
problems = []

# ---- what stands in the English file now
def table(name):
    m = re.search(r"(?m)^local %s = \{\n(.*?)^\}" % name, bank, re.S); out, key = set(), None
    for line in m.group(1).split("\n"):
        t = line.strip()
        k = re.match(r'^(?:\["(.+)"\]|([A-Za-z_]\w*)) = \{$', t)
        if k: key = k.group(1) or k.group(2); continue
        q = re.match(r'^"(.*)",$', t)
        if q: out.add((key, q.group(1)))
    return out
TABLES = ("MORE", "MORE_CHILD", "MORE_TOURIST", "GOING_TO_WORK", "TAILS", "TOPICS", "CLAUSES", "AGAIN")
NOW = {n: table(n) for n in TABLES if n not in ("GOING_TO_WORK", "TAILS")}
work = re.search(r"local GOING_TO_WORK = \{\n(.*?)\n\}", bank, re.S).group(1)
tails = re.search(r"local TAILS = \{\n(.*?)\n\}", bank, re.S).group(1)
NOW["GOING_TO_WORK"] = {(row[0], t) for row in (re.findall(r'"([^"]*)"', l) for l in work.split("\n")) if row for t in row[1:]}
NOW["TAILS"] = {(None, t) for t in re.findall(r'"([^"]*)"', tails)}
LINES, gone = [], []
for row in read(os.path.join(here, "lines.txt")).split("\n"):
    if not row: continue
    no, name, key, text = row.split("|", 3)
    if (key, text) in NOW[name] or name == "TAILS" and (None, text) in NOW[name]: LINES.append((no, name, key, text))
    else: gone.append((no, key, text))
for g in gone: print("changed or gone in English, left out: %s [%s] %s" % g)

# ---- marks for the checks of the engine that look for a word in the English line (engine.lua: tells_of)
grown = re.search(r"local GROWN_WORDS = \{(.*?)\}", bank, re.S).group(1)
GROWN = re.findall(r'"([^"]+)"', grown)
WORDS = {k: re.findall(r'"([^"]+)"', v) for k, v in re.findall(r"(\w) = \{([^}]*)\}", re.search(r"local WORDS_OF = \{(.*)\}\n", bank).group(1))}
def marks(name, key, english):
    out = ""
    if name == "TOPICS" and any(w in english.lower() for w in GROWN): out += "g"
    if name in ("TOPICS", "MORE_CHILD"):
        for k in "mp":
            if any(w in english for w in WORDS[k]): out += k
        if name == "MORE_CHILD" and any(w in english for w in WORDS["s"]): out += "s"
    return "<%s>" % out if out else ""

SAY, LABEL, order = {}, {}, []
for l in ALL:
    SAY[l], LABEL[l] = read(os.path.join(here, l, "say.lua")).strip("\n"), {}
    for row in read(os.path.join(here, l, "labels.txt")).split("\n"):
        if not row or row.startswith("#"): continue
        if row.count("|") != 1: problems.append("%s/labels.txt: %s" % (l, row)); continue
        english, own = row.split("|")
        if english not in order: order.append(english)
        if own: LABEL[l][english] = own
TOPIC_LABELS = dict(re.findall(r'(\w+) = "([^"]*)"', re.search(r"local LABELS = \{(.*?)\n\}", bank, re.S).group(1)))
DIARY = set(re.findall(r'"([^"\n]+)"', bank[bank.index("function remember(c, st, keep)"):bank.index("function again_line")]))
for t in order:
    if t not in TOPIC_LABELS.values() and t not in DIARY: problems.append("labels.txt: nothing in the mod says '%s'" % t)

def quote(t): return '"%s"' % t.replace("\\", "\\\\").replace('"', '\\"')
def name_of(k): return k if re.match(r"^[A-Za-z_]\w*$", k) and k not in ("and", "or", "not", "end", "if", "for", "in", "do") else '["%s"]' % k
def typeset(lang, t):    # the game puts a space that cannot break before these marks in French; Arabic letters are joined
    if lang == "Arabic": return shape(t)
    return re.sub(r" ([!?:$])", "\u00a0\\1", t) if lang == "French" else t
out = [read(os.path.join(here, "head.lua"))]
for lang in langs:
    rows = {}
    for f in sorted(f for f in os.listdir(os.path.join(here, lang)) if re.match(r"part\d+\.txt$", f)):
        for row in read(os.path.join(here, lang, f)).split("\n"):
            m = re.match(r"^(\d{4})\|(.*)$", row)
            if m and m.group(2).strip() not in ("", "-"): rows[m.group(1)] = m.group(2).strip()
    tables, n = {t: {} for t in TABLES}, 0
    for no, name, key, english in LINES:
        if no in rows: tables[name].setdefault(key, []).append(marks(name, key, english) + typeset(lang, rows[no])); n += 1
    say = typeset(lang, SAY[lang]) if lang not in ("French", "Arabic") else re.sub(r'"[^"\n]*"', lambda m: typeset(lang, m.group(0)), SAY[lang])
    out.append("G.PACKS.%s = function()\n%s\nSAY.labels = {" % (lang, say))
    out += ["\t[%s] = %s," % (quote(t), quote(typeset(lang, LABEL[lang][t]))) for t in order if t in LABEL[lang] and t in DIARY]
    out.append("}\nlocal T = { SAY = SAY, YEAR = YEAR }\nT.LABELS = {")
    out += ["\t%s = %s," % (k, quote(typeset(lang, LABEL[lang][t]))) for k, t in TOPIC_LABELS.items() if t in LABEL[lang] and k in tables["TOPICS"]]
    out.append("}")
    for t in TABLES:
        out.append("T.%s = {" % t)
        for k, l in tables[t].items():
            if t == "GOING_TO_WORK": out.append("\t{ %s, %s }," % (quote(k), ", ".join(map(quote, l))))
            else: out.append("\t%s = {\n%s\n\t}," % (name_of(k), "\n".join("\t\t%s," % quote(x) for x in l)))
        out.append("}")
    out.append('T.TOPICS.c_day = T.TOPICS.c_day or T.MORE_CHILD["wander"]\nreturn T\nend\n')
    print("%s: %d of %d lines" % (lang, n, len(LINES)))
# the loading-screen quotes (../quotes.lua) in a language that has them: <Language>/quotes.txt, "quote|who", same order
english_quotes = len(re.findall(r'(?m)^\t\t\{ ".*", ".*" \},', read(os.path.join(root, "citizens-src", "quotes.lua"))))
for lang in langs:
    if os.path.exists(os.path.join(here, lang, "quotes.txt")):
        rows = [r for r in read(os.path.join(here, lang, "quotes.txt")).split("\n") if r and not r.startswith("#")]
        if len(rows) != english_quotes or any(r.count("|") != 1 for r in rows):
            problems.append("%s/quotes.txt: %d rows for %d quotes, each 'quote|who'" % (lang, len(rows), english_quotes))
            continue
        out.append("G.QUOTES = G.QUOTES or {}\nG.QUOTES.%s = {" % lang)
        out += ["\t{ %s, %s }," % tuple(quote(typeset(lang, x.strip())) for x in r.split("|")) for r in rows]
        out.append("}\n")
        print("%s: %d quotes" % (lang, len(rows)))
text = "\n".join(out)
io.open(os.path.join(root, "mod", "t4citizens_lang.lua"), "w", encoding="utf-8", newline="\n").write(text)
print("written mod/t4citizens_lang.lua: %d bytes" % len(text.encode("utf-8")))
for p in problems: print("PROBLEM:", p)
sys.exit(1 if problems else 0)

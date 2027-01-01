# python -I citizens-src/lang/new_lines.py : the English lines changed or added on 2026-12-31. Changes each old line in
# its source file and gives every new line its own number at the end of lines.txt (so an old translation of a changed
# line is left out by build.py, and the new one is translated as part11). Run once.
import glob, io, os, re, sys
sys.stdout.reconfigure(encoding="utf-8")
here = os.path.dirname(os.path.abspath(__file__)); src = os.path.dirname(here)
sys.path.insert(0, src)
from parse import parse
NEW = {
 # children: cheerful unless something is happening to their bodies
 992: "I scraped my knee, and now I have a very good scab.", 993: "It's too hot to do anything but lie on the floor.",
 994: "It was a bad day until I found a blue rock.", 995: "My shoes pinch, so I'm going barefoot like a goat.",
 996: "I got a splinter, and I was very brave. Mostly.", 997: "I had a grumpy day, so I drew a grumpy fish.",
 2398: "I'm a little sad, so I'm petting the dog until it goes away.", 2399: "It's not fair! She got the bigger stick!",
 2401: "Nobody wants to play my game. It has too many rules.", 2403: "Nobody asked me, but I'd like a parrot.",
 2404: "I'm not talking to anybody today. Except the cat.",
 2877: "Mama has been quiet, so I drew her a very big sun.", 2878: "I'm big enough to carry the water now. Look!",
 2879: "I made a funny face at supper until somebody laughed.",
 2345: "Nobody at our house goes to work, so we all go fishing!", 2347: "We're all home today, so we made a tent out of a sheet!",
 2348: "No work today at our house, so we went to look at the boats.", 2350: "We play dominoes every afternoon now. I'm getting good!",
 2859: "We moved again! New friends, new dogs, new trees!", 2434: "My parents were dancing in the kitchen. I had to leave.",
 941: "I have a ball, so I'm playing with the wall. The wall is winning.", 1041: "We're going on a boat! I hope there are dolphins.",
 1044: "I told all my friends I'll send them a picture of snow.", 1009: "My family has a funny name for El Presidente. I can't say it.",
 # an old person has no grandmother to ask
 51: "There's no doctor, so I'll ask the old woman next door.", 62: "My neighbor says rum cures everything. We'll see.",
 220: "My neighbor's medicine made it worse. I need a doctor!", 320: "Everybody says El Presidente is a thief. They're right!",
}
rows = [r for r in io.open(os.path.join(here, "lines.txt"), encoding="utf-8").read().split("\n") if r]
old = {int(r.split("|", 1)[0]): r.split("|", 3) for r in rows}
last = max(old)
if any(r.split("|", 3)[3] == NEW[51] for r in rows):
    sys.exit("already done")
files = [p for p in glob.glob(os.path.join(src, "*.lua")) if os.path.basename(p) not in ("engine.lua", "stray.lua", "head.lua", "diary.lua", "history.lua", "quotes.lua", "names.lua", "names_code.lua")]
text = {p: io.open(p, encoding="utf-8").read() for p in files}
added = []
for n, line in NEW.items():
    no, table, key, english = old[n]
    needle = '"%s"' % english
    hit = [p for p in files if needle in text[p]]
    if not hit:
        print("NOT FOUND in any source:", n, english)
        continue
    for p in hit:
        text[p] = text[p].replace(needle, '"%s"' % line)
    added.append((table, key, line))
for p in files:
    if text[p] != io.open(p, encoding="utf-8").read():
        io.open(p, "w", encoding="utf-8", newline="\n").write(text[p])
        print("changed", os.path.basename(p))
stray = dict(parse(os.path.join(src, "stray.lua")))
for name, table, key in (("stray", "TOPICS", "stray"), ("wander", "MORE", "wander"), ("child_wander", "MORE_CHILD", "wander")):
    added += [(table, key, line) for line in stray[name]]
for i, (table, key, line) in enumerate(added, last + 1):
    rows.append("%04d|%s|%s|%s" % (i, table, key, line))
io.open(os.path.join(here, "lines.txt"), "w", encoding="utf-8", newline="\n").write("\n".join(rows) + "\n")
p = os.path.join(here, "parts.txt")
s = io.open(p, encoding="utf-8").read().rstrip("\n")
io.open(p, "w", encoding="utf-8", newline="\n").write(s + "\npart11 %04d %04d\n" % (last + 1, last + len(added)))
print("part11: %04d to %04d, %d lines (%d changed, %d stray)" % (last + 1, last + len(added), len(added), len([1 for n in NEW]), sum(len(v) for v in stray.values())))

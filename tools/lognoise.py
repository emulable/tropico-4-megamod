"""Counts the reports in the game's log that name a file of the mod: a script asked for something that is not there.
The game goes on after each of them, but writing thousands takes seconds.   python -I tools/lognoise.py [log]"""
import re, sys
from collections import Counter
lines = open(sys.argv[1] if len(sys.argv) > 1 else "last-run.log", encoding="utf-8", errors="replace").read().split("\n")
count = Counter()
for i, line in enumerate(lines):
    if re.match(r"(Access of an undefined|bad argument|Attempt to use an undefined|attempt to )", line):
        for step in lines[i + 1:i + 8]:
            if "end of stack" in step: break
            m = re.search(r"\\((?:t4\w+|ui4k)\.lua\(\d+\))", step)
            if m: count[line[:80] + "  <-  " + m.group(1)] += 1; break
print("log reports that name a file of the mod:", sum(count.values()))
for what, n in count.most_common(12): print("  ", n, what)

"""The game's Lua has a fault that later ones do not: (a or b) and true or false gives a, not true, if a is neither nil nor
false (measured in the game with test-scripts/lua-or.lua). This finds the places; write not not (a or b). tools/minilua.py does it right,
so no other check here would notice."""
import glob, re, sys
bad = 0
for path in sorted(glob.glob("mod/*.lua")):
    text = open(path, encoding="utf-8").read()
    for m in re.finditer(r"\)\s+and\s+true\s+or\b", text):
        i, depth, outer = m.start(), 0, ""
        while True:	# back to the bracket this one closes, keeping only what stands in it directly
            c = text[i]
            if c == ")": depth += 1
            elif c == "(":
                depth -= 1
                if depth == 0: break
            elif depth == 1: outer = c + outer
            i -= 1
        before = text[:i].rstrip()
        call = re.search(r"[\w\])\"']$", text[:i]) and not re.search(r"\b(and|or|not|return|in|if|while|until|elseif)$", before)
        if not call and re.search(r"\bor\b", outer):
            bad += 1
            print("WRONG  %s:%d: (a or b) and true or ...: this game's Lua gives a" % (path, text.count("\n", 0, m.start()) + 1))
print("no (a or b) and true or false: right" if not bad else "FAILED offline/true-or.py")
sys.exit(1 if bad else 0)

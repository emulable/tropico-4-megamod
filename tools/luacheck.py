# Rough structure check for Lua files (no Lua interpreter on this PC): block words and brackets must balance.
#   python -I tools/luacheck.py file.lua [file.lua ...]
import re, sys
def strip(src):
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                j = src.find("]" + m.group(1) + "]", i)
                j = n if j < 0 else j + len(m.group(1)) + 2
                out.append("\n" * src[i:j].count("\n")); i = j
            else:
                j = src.find("\n", i); j = n if j < 0 else j
                i = j
        elif c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                j += 2 if src[j] == "\\" else 1
            out.append('""'); i = j + 1
        elif src.startswith("[[", i) or re.match(r"\[=+\[", src[i:]):
            m = re.match(r"\[(=*)\[", src[i:])
            j = src.find("]" + m.group(1) + "]", i)
            j = n if j < 0 else j + len(m.group(1)) + 2
            out.append('""' + "\n" * src[i:j].count("\n")); i = j
        else:
            out.append(c); i += 1
    return "".join(out)
bad = 0
for p in sys.argv[1:]:
    s = strip(open(p, encoding="utf-8").read())
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    for ln, line in enumerate(s.split("\n"), 1):
        for tok in re.findall(r"[A-Za-z_][A-Za-z_0-9]*|[()\[\]{}]", line):
            if tok in ("function", "if", "do", "repeat") or tok in "([{":
                stack.append((tok, ln))
            elif tok in ("end", "until") or tok in ")]}":
                if not stack:
                    print("%s:%d: '%s' closes nothing" % (p, ln, tok)); bad += 1; continue
                top, tl = stack.pop()
                ok = (tok == "end" and top in ("function", "if", "do")) or (tok == "until" and top == "repeat") or (tok in pairs and pairs[tok] == top)
                if not ok:
                    print("%s:%d: '%s' closes '%s' opened at line %d" % (p, ln, tok, top, tl)); bad += 1
    for top, tl in stack:
        print("%s: '%s' opened at line %d is never closed" % (p, top, tl)); bad += 1
    print("%s: %s" % (p, "structure ok" if not bad else "PROBLEMS"))
sys.exit(1 if bad else 0)

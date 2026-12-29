import io, re
def table_text(src, name):
    i = src.index("local %s = {" % name)
    j = i + len("local %s = " % name)
    depth, k, instr = 0, j, False
    while True:
        ch = src[k]
        if instr:
            if ch == "\\": k += 1
            elif ch == '"': instr = False
        elif ch == '"': instr = True
        elif ch == "-" and src[k + 1] == "-":
            k = src.index("\n", k)
            continue
        elif ch == "{": depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0: return src[j:k + 1]
        k += 1
def entries(text):
    """a Lua table literal of string lists -> [(key or None, [strings])]"""
    out, depth, k, n = [], 0, 0, len(text)
    key, cur = None, None
    while k < n:
        ch = text[k]
        if ch == '"':
            m = re.compile(r'"((?:[^"\\]|\\.)*)"').match(text, k)
            s = m.group(1)
            k = m.end()
            if depth == 2: cur.append(s)
            elif depth == 1:
                # ["key"] = {
                m2 = re.compile(r'\]\s*=\s*').match(text, k)
                assert m2, text[k - 40:k + 40]
                key = s; k = m2.end()
            continue
        if ch == "-" and text[k + 1] == "-":
            k = text.index("\n", k); continue
        if ch == "{":
            depth += 1
            if depth == 2: cur = []
        elif ch == "}":
            if depth == 2: out.append((key, cur)); key, cur = None, None
            depth -= 1
        elif depth == 1:
            m = re.compile(r'([A-Za-z_][A-Za-z0-9_]*)\s*=\s*').match(text, k)
            if m: key = m.group(1); k = m.end(); continue
        k += 1
    return out
def load(path):
    src = io.open(path, "r", encoding="utf-8").read().replace("\r\n", "\n")
    return {name: entries(table_text(src, name)) for name in ("MORE", "GOING_TO_WORK", "TAILS", "MIND", "MIND_CHILD")}, src
if __name__ == "__main__":
    import os
    b, src = load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "t4citizens.v1.lua"))
    for name in b: print(name, len(b[name]), sum(len(l) for _, l in b[name]))
    for k, l in b["MIND"]: print("  MIND", k, "|", l[0], "|", len(l) - 1)
    for k, l in b["MIND_CHILD"]: print("  MIND_CHILD", k, "|", l[0], "|", len(l) - 1)
    for k, l in b["MIND"]:
        if k == "surroundings":
            for t in l: print("     ", t)
    for name in b:
        for k, l in b[name]:
            for t in l:
                if re.search(r"\b(he|him|his|she|her)\b", t) and "Presidente" in t: print("  PRONOUN [%s %s] %s" % (name, k, t))

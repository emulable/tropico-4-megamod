import io, re, sys, os
def parse(path):
    """fragment file -> ordered list of (key, [lines]); raises on a row it does not understand"""
    out, cur = [], None
    for no, raw in enumerate(io.open(path, "r", encoding="utf-8").read().split("\n"), 1):
        line = raw.rstrip("\r")
        s = line.strip()
        if s == "" or s.startswith("--"):
            continue
        m = re.match(r'^(?:\["(.+)"\]|([A-Za-z_][A-Za-z0-9_]*)) = \{$', s)
        if m:
            assert cur is None, (path, no, "entry inside entry")
            cur = (m.group(1) or m.group(2), [])
            continue
        if s == "},":
            assert cur is not None, (path, no)
            out.append(cur); cur = None
            continue
        m = re.match(r'^"(.*)",$', s)
        if m and cur is not None:
            cur[1].append(m.group(1))
            continue
        raise AssertionError((path, no, line))
    assert cur is None, (path, "unclosed")
    return out
if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    ids = set(re.findall(r'^ID: (.+)$', io.open(os.path.join(here, "ids.txt"), encoding="utf-8").read(), re.M))
    seen = {}
    for name in sys.argv[1:]:
        entries = parse(os.path.join(here, name))
        n = sum(len(l) for _, l in entries)
        print("== %s: %d entries, %d lines" % (name, len(entries), n))
        keys = [k for k, _ in entries]
        for k in set(keys):
            if keys.count(k) > 1: print("   DUPLICATE KEY", k)
        for k, lines in entries:
            if name.startswith("ids_") and k not in ids: print("   UNKNOWN ID", k)
            toks = set()
            for t in lines:
                toks.update(re.findall(r"\{(\w+)\}", t))
                probs = []
                if any(ord(ch) > 126 or ord(ch) < 32 for ch in t): probs.append("non-ascii")
                if '"' in t or "\\" in t: probs.append("quote/backslash")
                if len(t) > 125: probs.append("long %d" % len(t))
                if ";" in t or " - " in t or "--" in t: probs.append("pause")
                if re.search(r"\b(he|she|his|her|him)\b[^.]*Presidente|Presidente[^.]*\b(he|she|his|her|him)\b", t): probs.append("pronoun near Presidente?")
                if t in seen: probs.append("same line as in %s [%s]" % seen[t])
                seen[t] = (name, k)
                if name == "clauses.lua" and not k.endswith("closers"):
                    if re.search(r"[.,!?]", t) or re.match(r"(but|and|at least|although|still|so|also)\b", t) or (t[0].isupper() and not re.match(r"(I\b|El Presidente|\{)", t)): probs.append("clause form")
                if probs: print("   [%s] %s  <- %s" % (k, t, ", ".join(probs)))
            if toks: print("   words in [%s]: %s" % (k, " ".join(sorted(toks))))

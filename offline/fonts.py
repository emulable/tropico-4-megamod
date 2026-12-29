"""Fonts with something wrong with them, made from one of the mod's own, and what mod/t4fonts.lua says to each.
    python -I offline/fonts.py [folder]     (the folder keeps the files; without one they go away again)"""
import os, struct, subprocess, sys, tempfile, zipfile

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOOD = open(os.path.join(HERE, "fonts-src", "AtkinsonHyperlegible-Regular.ttf"), "rb").read()


def tables(d):
    n = struct.unpack(">H", d[4:6])[0]
    return {bytes(d[12 + 16 * i:16 + 16 * i]): (struct.unpack(">II", d[20 + 16 * i:28 + 16 * i]), 12 + 16 * i) for i in range(n)}


def letters(d):
    q, m = tables(d)[b"cmap"][0][0], {}
    for i in range(struct.unpack(">H", d[q + 2:q + 4])[0]):
        p, e, o = struct.unpack(">HHI", d[q + 4 + 8 * i:q + 12 + 8 * i])
        a = q + o
        if struct.unpack(">H", d[a:a + 2])[0] != 4:
            continue
        c = struct.unpack(">H", d[a + 6:a + 8])[0] // 2
        col = lambda k: struct.unpack(">%dH" % c, d[a + 14 + 2 * c * k + (2 if k else 0):a + 14 + 2 * c * (k + 1) + (2 if k else 0)])
        for j, (E, A, D, R) in enumerate(zip(col(0), col(1), col(2), col(3))):
            for u in range(A, min(E, 65534) + 1):
                if R:
                    at = a + 16 + 6 * c + 2 * j + R + 2 * (u - A)
                    g = struct.unpack(">H", d[at:at + 2])[0]
                    g = (g + D) % 65536 if g else 0
                else:
                    g = (u + D) % 65536
                if g:
                    m[u] = g
    return m


def with_letters(d, m):       # the same font with other letters in its index
    d, us = bytearray(d), sorted(m)
    c = len(us) + 1
    f = lambda v: struct.pack(">%dH" % len(v), *v)
    body = f(us + [65535]) + f([0]) + f(us + [65535]) + f([(m[u] - u) % 65536 for u in us] + [1]) + f([0] * c)
    new = struct.pack(">HHHHI", 0, 1, 3, 1, 12) + struct.pack(">7H", 4, 14 + len(body), 0, 2 * c, 0, 0, 0) + body
    rec = tables(d)[b"cmap"][1]
    d += b"\0" * (-len(d) % 4)
    d[rec + 8:rec + 16] = struct.pack(">II", len(d), len(new))
    return bytes(d + new)


def glyph(d, u):              # where the drawing of a letter begins, and where its place is written
    t, g = tables(d), letters(d)[u]
    at = t[b"loca"][0][0]
    if struct.unpack(">H", d[t[b"head"][0][0] + 50:t[b"head"][0][0] + 52])[0]:
        return t[b"glyf"][0][0] + struct.unpack(">I", d[at + 4 * g:at + 4 * g + 4])[0], at + 4 * g, 4
    return t[b"glyf"][0][0] + 2 * struct.unpack(">H", d[at + 2 * g:at + 2 * g + 2])[0], at + 2 * g, 2


def changed(d, at, new):
    return d[:at] + new + d[at + len(new):]


def make(folder):
    M, T = letters(GOOD), tables(GOOD)
    out = {}
    out["good.ttf"] = GOOD, "", ""
    out["cut short.ttf"] = GOOD[:len(GOOD) * 6 // 10], "kind", ""
    out["a web page.ttf"] = b"<!DOCTYPE html><html><head><title>Not found</title></head><body>" + b"404 " * 100, "kind", ""
    out["empty.ttf"] = b"", "kind", ""
    out["web.woff"] = b"wOFF" + GOOD[4:2000], "web", ""
    out["web2.woff2"] = b"wOF2" + GOOD[4:2000], "web", ""
    out["postscript.otf"] = b"OTTO" + GOOD[4:2000], "outlines", ""
    out["several.ttc"] = b"ttcf" + GOOD[4:2000], "collection", ""
    out["wrong places.ttf"] = changed(GOOD, glyph(GOOD, 65)[1], b"\xff\xfe\xfd\xfc"[:glyph(GOOD, 65)[2]]), "kind", ""
    # a letter that is put together from itself
    at = glyph(GOOD, 82)[0]
    out["round and round.ttf"] = changed(GOOD, at, struct.pack(">h4hHHbb", -1, 0, 0, 500, 700, 2, M[82], 0, 0)), "kind", ""
    out["no numbers.ttf"] = with_letters(GOOD, {u: g for u, g in M.items() if not 48 <= u <= 57}), "letters", "0 1 2 3 4 5 6 7 8 9"
    out["capitals only.ttf"] = with_letters(GOOD, {u: g for u, g in M.items() if u < 97}), "letters", "a b c d e f g h i j k l ..."
    out["letters that are not there.ttf"] = with_letters(GOOD, {u: g + (5000 if u == 36 else 0) for u, g in M.items()}), "letters", "$"
    (h, _), (hh, _) = T[b"hmtx"], T[b"hhea"]
    n = struct.unpack(">H", GOOD[hh[0] + 34:hh[0] + 36])[0]
    wide = bytearray(GOOD)
    for i in range(n):
        wide[h[0] + 4 * i:h[0] + 4 * i + 2] = struct.pack(">H", struct.unpack(">H", GOOD[h[0] + 4 * i:h[0] + 4 * i + 2])[0] * 9 // 4)
    # broad or small on the whole: taken in all the same, and marked for the Fonts page (WARNS below)
    out["wide.ttf"] = bytes(wide), "", None
    out["tall.ttf"] = changed(GOOD, glyph(GOOD, 124)[0] + 2, struct.pack(">4h", 0, -1800, 100, 2600)), "", None
    # one letter wider than a whole line: more than the game can draw, so this one stays out
    out["one huge letter.ttf"] = changed(GOOD, glyph(GOOD, 87)[0] + 2, struct.pack(">4h", 0, 0, 4000, 700)), "wide", None
    out["a large sign.ttf"] = changed(GOOD, glyph(GOOD, 8364)[0] + 2, struct.pack(">4h", 0, 0, 4000, 700)), "", ""
    for name, (d, _, _) in out.items():
        open(os.path.join(folder, name), "wb").write(d)
    with zipfile.ZipFile(os.path.join(folder, "still packed.zip"), "w") as z:
        z.writestr("inside.ttf", GOOD[:3000])
    out["still packed.zip"] = None, "zip", ""
    return out


def main():
    keep = sys.argv[1] if len(sys.argv) > 1 else None
    with tempfile.TemporaryDirectory() as temp:
        folder = keep or temp
        want = make(folder)
        test = os.path.join(temp, "cases.lua")
        with open(test, "w", encoding="utf-8", newline="\n") as f:
            f.write("CASES = {\n")
            for name, (_, trouble, detail) in want.items():
                f.write('\t{ "%s", "%s", %s },\n' % (name, trouble, "false" if detail is None else '"%s"' % detail))
            f.write('}\nFOLDER = "%s/"\ndofile("offline/fonts-part.lua")\n' % folder.replace("\\", "/"))
        r = subprocess.run([sys.executable, "-I", os.path.join("tools", "minilua.py"), "run", test], cwd=HERE)
        sys.exit(r.returncode)


if __name__ == "__main__":
    main()

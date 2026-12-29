"""For the 'ink' scenario: where each logged line's letters start and end in the screenshot, next to the width
MeasureText gave.   python -I ink.py <ui4k-dev folder> [scale]"""
import re, sys, os, glob, struct, zlib

def read(path):
    d = open(path, "rb").read()
    pos, w, h, idat = 8, 0, 0, []
    while pos < len(d):
        n, t = struct.unpack_from(">I4s", d, pos)
        body = d[pos + 8: pos + 8 + n]
        if t == b"IHDR": w, h = struct.unpack_from(">II", body)
        elif t == b"IDAT": idat.append(body)
        pos += 12 + n
    raw = zlib.decompress(b"".join(idat))
    stride = w * 3 + 1
    return w, h, [raw[y * stride + 1: (y + 1) * stride] for y in range(h)]

dev = sys.argv[1]
scale = int(sys.argv[2]) if len(sys.argv) > 2 else 1
W, H, rows = read(glob.glob(os.path.join(dev, "last-shot_*_ink.png"))[0])
print("line  measured  ink-from  ink-to   text")
for line in open(os.path.join(dev, "last-run.log"), encoding="latin-1"):
    m = re.search(r"INK line (\d+) y (\d+) h (\d+) measured (\d+) text '(.*)'", line)
    if not m: continue
    i, y, h, meas, text = int(m[1]), int(m[2]) * scale, int(m[3]) * scale, int(m[4]) * scale, m[5]
    lo, hi = None, None
    for yy in range(y, min(H, y + h)):
        row = rows[yy]
        for x in range(W):
            if row[x * 3] > 150 and row[x * 3 + 1] > 170 and row[x * 3 + 2] > 190:   # lighter than the background
                if lo is None or x < lo: lo = x
                if hi is None or x > hi: hi = x
    x0 = 20 * scale
    print("%4d  %8d  %8s  %6s   %s" % (i, meas, lo - x0 if lo is not None else "-", hi - x0 + 1 if hi is not None else "-", text))

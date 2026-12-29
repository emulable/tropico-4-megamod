"""Reads last-run.log's 'OUTLINE case' lines and the matching screenshots, and reports for each case whether the
fill (white) and the outline (black) were drawn.   python -I outline_check.py <ui4k-dev folder> [scale]"""
import re, sys, os, glob, struct, zlib

def read(path):  # the plain 8-bit RGB, filter-0 PNGs that tga2png.py writes
    d = open(path, "rb").read()
    pos, w, h, idat = 8, 0, 0, []
    while pos < len(d):
        n, t = struct.unpack_from(">I4s", d, pos)
        body = d[pos + 8: pos + 8 + n]
        if t == b"IHDR":
            w, h = struct.unpack_from(">II", body)
        elif t == b"IDAT":
            idat.append(body)
        pos += 12 + n
    raw = zlib.decompress(b"".join(idat))
    stride = w * 3 + 1
    return w, h, [raw[y * stride + 1: (y + 1) * stride] for y in range(h)]

dev = sys.argv[1]
# real pixels per logged unit: 2 with the mod at 4K, or a fraction such as 45/16 for a larger UI size
scale = 1
if len(sys.argv) > 2:
    num, _, den = sys.argv[2].partition("/")
    scale = int(num) / int(den or 1)
cases = []
for line in open(os.path.join(dev, "last-run.log"), encoding="latin-1"):
    m = re.search(r"OUTLINE case page (\d+) size (\d+) off (\d+) chars (\d+) x (\d+) y (\d+) w (\d+) h (\d+)", line)
    if m: cases.append(tuple(int(v) for v in m.groups()))
pages = {}
print("size off chars  width height   area   white  black   verdict")
for page, size, off, chars, x, y, w, h in cases:
    if page not in pages:
        f = glob.glob(os.path.join(dev, "last-shot_*_outline%d.png" % page))
        pages[page] = read(f[0]) if f else None
    img = pages[page]
    if not img: continue
    W, H, rows = img
    white = black = 0
    x0, x1 = max(0, int((x - off) * scale)), min(W, int((x + w + off) * scale))
    for yy in range(max(0, int((y - off) * scale)), min(H, int((y + h + off) * scale))):
        row = rows[yy][x0 * 3: x1 * 3]
        for i in range(0, len(row), 3):
            r, g, b = row[i], row[i + 1], row[i + 2]
            if r > 225 and g > 225 and b > 225: white += 1
            elif r < 30 and g < 30 and b < 30: black += 1
    verdict = "ok" if white > 50 and (black > 50 or off == 0) else ("OUTLINE ONLY" if black > 50 else ("FILL ONLY" if white > 50 else "NOTHING"))
    print("%4d %3d %5d %6d %6d %7d %7d %6d   %s" % (size, off, chars, w, h, w * h, white, black, verdict))

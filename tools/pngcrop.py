"""Crop regions out of PNGs written by tga2png.py and put them side by side in one PNG.
usage: pngcrop.py out.png [--div N] in1.png[:x0,y0,x1,y1] in2.png[:x0,y0,x1,y1] ...
Only reads the plain 8-bit RGB, filter-0 PNGs that tga2png.py writes (no PIL on this machine)."""
import struct, sys, zlib

def read(path):
    d = open(path, "rb").read()
    pos, w, h, idat = 8, 0, 0, []
    while pos < len(d):
        n, t = struct.unpack_from(">I4s", d, pos)
        body = d[pos + 8: pos + 8 + n]
        if t == b"IHDR":
            w, h, depth, ctype = struct.unpack_from(">IIBB", body)
            assert depth == 8 and ctype == 2
        elif t == b"IDAT":
            idat.append(body)
        pos += 12 + n
    raw = zlib.decompress(b"".join(idat))
    stride = w * 3 + 1
    return w, h, [raw[y * stride + 1: (y + 1) * stride] for y in range(h)]

def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

args = sys.argv[2:]
div = 1
if args[0] == "--div":
    div = int(args[1]); args = args[2:]
tiles = []
for a in args:
    path, _, rect = a.rpartition(":") if a.count(":") > 1 or (a.count(":") == 1 and not a[1:3] == ":/" and not a[1:3] == ":\\") else (a, "", "")
    if not path:
        path, rect = a, ""
    w, h, rows = read(path)
    x0, y0, x1, y1 = (int(v) for v in rect.split(",")) if rect else (0, 0, w, h)
    tile = [bytes(rows[y][x0 * 3: x1 * 3]) for y in range(y0, y1, div)]
    if div > 1:
        tile = [b"".join(r[i: i + 3] for i in range(0, len(r), 3 * div)) for r in tile]
    tiles.append((len(tile[0]) // 3, len(tile), tile))
gap = 6
W = sum(t[0] for t in tiles) + gap * (len(tiles) - 1)
H = max(t[1] for t in tiles)
out = []
for y in range(H):
    row = bytearray()
    for i, (tw, th, tile) in enumerate(tiles):
        if i: row += b"\xff\x00\xff" * gap
        row += tile[y] if y < th else b"\x00" * (tw * 3)
    out.append(b"\x00" + bytes(row))
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"".join(out), 6)) + chunk(b"IEND", b"")
open(sys.argv[1], "wb").write(png)
print("wrote %s %dx%d" % (sys.argv[1], W, H))

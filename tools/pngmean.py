"""Mean brightness of PNGs written by tga2png.py (plain 8-bit RGB), and the share of nearly white pixels.
usage: pngmean.py a.png b.png ...   (samples every 8th pixel of every 8th row)"""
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
    return w, h, raw, stride

for path in sys.argv[1:]:
    w, h, raw, stride = read(path)
    total = n = white = 0
    for y in range(0, h, 8):
        row = raw[y * stride + 1: (y + 1) * stride]
        for x in range(0, w, 8):
            r, g, b = row[x * 3], row[x * 3 + 1], row[x * 3 + 2]
            lum = (r * 299 + g * 587 + b * 114) // 1000
            total += lum; n += 1
            if min(r, g, b) >= 235: white += 1
    print("%-70s mean brightness %5.1f of 255, nearly white %5.1f%%" % (path.split("/")[-1], total / n, 100.0 * white / n))

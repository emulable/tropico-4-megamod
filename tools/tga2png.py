"""Convert an uncompressed 24/32-bit TGA (as written by the game) to PNG. usage: tga2png.py in.tga out.png [scale_divisor]"""
import struct, sys, zlib

data = open(sys.argv[1], "rb").read()
idlen, cmap, itype = data[0], data[1], data[2]
w, h, bpp, desc = struct.unpack_from("<HHBB", data, 12)
assert itype == 2 and bpp in (24, 32), (itype, bpp)
n = bpp // 8
off = 18 + idlen
div = int(sys.argv[3]) if len(sys.argv) > 3 else 1
top_down = bool(desc & 0x20)
rows = []
ow, oh = w // div, h // div
for oy in range(oh):
    y = oy * div
    sy = y if top_down else (h - 1 - y)
    row = data[off + sy * w * n: off + (sy + 1) * w * n]
    px = bytearray(ow * 3)
    px[0::3] = row[2::n * div][:ow]
    px[1::3] = row[1::n * div][:ow]
    px[2::3] = row[0::n * div][:ow]
    rows.append(b"\x00" + bytes(px))

def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", ow, oh, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b"")
open(sys.argv[2], "wb").write(png)
print("tga %dx%d %dbpp top_down=%s -> png %dx%d" % (w, h, bpp, top_down, ow, oh))

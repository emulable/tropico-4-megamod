"""Minimal reader for Haemimont .hpk archives (Tropico 3/4 era, ZLIB chunks).

usage:
  hpk.py list <file.hpk> [substring-filter]
  hpk.py extract <file.hpk> <outdir> [substring-filter]
  hpk.py cat <file.hpk> <path-inside>
"""
import os
import struct
import sys
import zlib


class Hpk:
    def __init__(self, path):
        self.f = open(path, "rb")
        hdr = self.f.read(36)
        (magic, self.data_offset, self.frags_per_file, _u2, self.resid_off,
         self.resid_cnt, _u5, self.fs_off, self.fs_len) = struct.unpack("<4s8I", hdr)
        if magic != b"BPUL":
            raise ValueError("not an hpk: %r" % magic)
        self.f.seek(self.fs_off)
        raw = self.f.read(self.fs_len)
        n = self.fs_len // 8
        vals = struct.unpack("<%dI" % (n * 2), raw[: n * 8])
        frags = [(vals[i * 2], vals[i * 2 + 1]) for i in range(n)]
        k = self.frags_per_file
        self.entries = [frags[i:i + k] for i in range(0, len(frags), k)]

    def raw(self, index):
        """Concatenated raw bytes of filesystem entry `index` (1-based)."""
        out = []
        for off, ln in self.entries[index - 1]:
            if ln:
                self.f.seek(off)
                out.append(self.f.read(ln))
        return b"".join(out)

    def read(self, index):
        data = self.raw(index)
        if data[:4] == b"ZLIB":
            inflated, chunk = struct.unpack_from("<II", data, 4)
            if inflated == 0 or len(data) < 16:
                return b""
            first = struct.unpack_from("<I", data, 12)[0]
            nchunks = (first - 12) // 4
            offs = list(struct.unpack_from("<%dI" % nchunks, data, 12)) + [len(data)]
            out = []
            left = inflated
            for i in range(nchunks):
                piece = data[offs[i]:offs[i + 1]]
                want = min(chunk, left)
                if len(piece) == want:
                    out.append(piece)
                else:
                    out.append(zlib.decompress(piece))
                left -= want
            return b"".join(out)
        if data[:4] in (b"LZ4 ", b"ZSTD"):
            raise NotImplementedError(data[:4])
        return data

    def walk(self, index=1, prefix=""):
        data = self.raw(index)
        pos = 0
        while pos + 10 <= len(data):
            idx, typ, nlen = struct.unpack_from("<IIH", data, pos)
            pos += 10
            name = data[pos:pos + nlen].decode("latin-1")
            pos += nlen
            path = prefix + name
            if typ == 1:
                yield from self.walk(idx, path + "/")
            else:
                size = sum(ln for _o, ln in self.entries[idx - 1])
                yield path, idx, size


def main(argv):
    cmd, path = argv[1], argv[2]
    h = Hpk(path)
    if cmd == "list":
        flt = argv[3].lower() if len(argv) > 3 else ""
        for p, _i, size in h.walk():
            if flt in p.lower():
                print("%10d  %s" % (size, p))
    elif cmd == "extract":
        out = argv[3]
        flt = argv[4].lower() if len(argv) > 4 else ""
        n = 0
        for p, i, _size in h.walk():
            if flt in p.lower():
                dst = os.path.join(out, p.replace("/", os.sep))
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                with open(dst, "wb") as o:
                    o.write(h.read(i))
                n += 1
        print("extracted %d files" % n)
    elif cmd == "cat":
        want = argv[3].lower()
        for p, i, _size in h.walk():
            if p.lower() == want:
                sys.stdout.buffer.write(h.read(i))
                return
        sys.exit("not found: " + argv[3])


if __name__ == "__main__":
    main(sys.argv)

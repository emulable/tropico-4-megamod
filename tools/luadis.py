"""Lua 5.1 bytecode lister (luac -l style) for Haemimont builds (lua_Number = int32).

usage: luadis.py <file.lua> [--consts]   (--consts: only constants per function)
"""
import struct
import sys

OPS = ["MOVE", "LOADK", "LOADBOOL", "LOADNIL", "GETUPVAL", "GETGLOBAL", "GETTABLE",
       "SETGLOBAL", "SETUPVAL", "SETTABLE", "NEWTABLE", "SELF", "ADD", "SUB", "MUL",
       "DIV", "MOD", "POW", "UNM", "NOT", "LEN", "CONCAT", "JMP", "EQ", "LT", "LE",
       "TEST", "TESTSET", "CALL", "TAILCALL", "RETURN", "FORLOOP", "FORPREP",
       "TFORLOOP", "SETLIST", "CLOSE", "CLOSURE", "VARARG"]
ABx = {"LOADK", "GETGLOBAL", "SETGLOBAL", "CLOSURE"}
AsBx = {"JMP", "FORLOOP", "FORPREP"}


class R:
    def __init__(self, data):
        self.d = data
        self.p = 0
        h = data[:12]
        assert h[:4] == b"\x1bLua" and h[4] == 0x51, h
        self.int_sz, self.sizet_sz, self.ins_sz, self.num_sz, self.integral = h[7], h[8], h[9], h[10], h[11]
        self.p = 12

    def take(self, n):
        b = self.d[self.p:self.p + n]
        self.p += n
        return b

    def byte(self):
        return self.take(1)[0]

    def int(self):
        return struct.unpack("<i", self.take(4))[0]

    def sizet(self):
        return struct.unpack("<I" if self.sizet_sz == 4 else "<Q", self.take(self.sizet_sz))[0]

    def string(self):
        n = self.sizet()
        if n == 0:
            return None
        return self.take(n)[:-1].decode("latin-1")

    def number(self):
        raw = self.take(self.num_sz)
        if self.integral:
            return struct.unpack("<i" if self.num_sz == 4 else "<q", raw)[0]
        return struct.unpack("<f" if self.num_sz == 4 else "<d", raw)[0]


def func(r):
    f = {"source": r.string(), "line": r.int(), "lastline": r.int(), "nups": r.byte(),
         "nparams": r.byte(), "vararg": r.byte(), "stack": r.byte()}
    f["code"] = [struct.unpack("<I", r.take(4))[0] for _ in range(r.int())]
    ks = []
    for _ in range(r.int()):
        t = r.byte()
        if t == 0:
            ks.append(None)
        elif t == 1:
            ks.append(bool(r.byte()))
        elif t == 3:
            ks.append(r.number())
        elif t == 4:
            ks.append(r.string())
        else:
            raise ValueError("const type %d" % t)
    f["k"] = ks
    f["protos"] = [func(r) for _ in range(r.int())]
    f["lines"] = [r.int() for _ in range(r.int())]
    f["locs"] = [(r.string(), r.int(), r.int()) for _ in range(r.int())]
    f["ups"] = [r.string() for _ in range(r.int())]
    return f


def kstr(f, i):
    v = f["k"][i]
    return repr(v) if not isinstance(v, str) else '"%s"' % v


def rk(f, x):
    return ("K:" + kstr(f, x - 256)) if x >= 256 else "R%d" % x


def dump(f, name="main", consts_only=False, out=sys.stdout):
    out.write("\nfunction <%s> params=%d ups=%d stack=%d protos=%d\n" % (
        name, f["nparams"], f["nups"], f["stack"], len(f["protos"])))
    if consts_only:
        out.write("  K: " + ", ".join(kstr(f, i) for i in range(len(f["k"]))) + "\n")
    else:
        for pc, ins in enumerate(f["code"]):
            op = ins & 0x3F
            a = (ins >> 6) & 0xFF
            c = (ins >> 14) & 0x1FF
            b = (ins >> 23) & 0x1FF
            bx = ins >> 14
            nm = OPS[op] if op < len(OPS) else "OP%d" % op
            if nm in ABx:
                if nm == "CLOSURE":
                    arg = "R%d = closure(F%d)" % (a, bx)
                elif nm == "SETGLOBAL":
                    arg = "_G[%s] = R%d" % (kstr(f, bx), a)
                else:
                    arg = "R%d = %s%s" % (a, "_G." if nm == "GETGLOBAL" else "", kstr(f, bx))
            elif nm in AsBx:
                arg = "R%d -> %d" % (a, pc + 1 + bx - 131071)
            elif nm in ("GETTABLE",):
                arg = "R%d = R%d[%s]" % (a, b, rk(f, c))
            elif nm == "SETTABLE":
                arg = "R%d[%s] = %s" % (a, rk(f, b), rk(f, c))
            elif nm == "SELF":
                arg = "R%d = R%d:[%s]" % (a, b, rk(f, c))
            elif nm in ("EQ", "LT", "LE", "ADD", "SUB", "MUL", "DIV", "MOD", "POW"):
                arg = "A=%d %s %s" % (a, rk(f, b), rk(f, c))
            elif nm == "CALL":
                arg = "R%d(args=%d) rets=%d" % (a, b - 1, c - 1)
            else:
                arg = "A=%d B=%d C=%d" % (a, b, c)
            out.write("  %4d  %-9s %s\n" % (pc, nm, arg))
    for i, p in enumerate(f["protos"]):
        dump(p, "%s.F%d" % (name, i), consts_only, out)


if __name__ == "__main__":
    data = open(sys.argv[1], "rb").read()
    r = R(data)
    top = func(r)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    print("header: int=%d size_t=%d instr=%d number=%d integral=%d  source=%s" % (
        r.int_sz, r.sizet_sz, r.ins_sz, r.num_sz, r.integral, top["source"]))
    dump(top, consts_only="--consts" in sys.argv)

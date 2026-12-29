"""Read a Windows minidump of a 32-bit process and print what is needed to locate a crash:
the exception, the faulting thread's registers, the modules, and a stack scan
(every stack word that points into a loaded module, as module+offset).

    python -I minidump.py crash.dmp [--stack N] [--modules] [--around]

No symbols are used; offsets are relative to each module's load address.
"""
import struct
import sys

THREAD_LIST, MODULE_LIST, MEMORY_LIST, EXCEPTION, SYSTEM_INFO, MEMORY64_LIST = 3, 4, 5, 6, 7, 9

FAST_FAIL = {2: "stack cookie check failure (/GS)", 3: "corrupt list entry", 4: "incorrect stack", 5: "invalid arg",
             7: "fatal app exit (abort)", 9: "range check failure", 10: "unsafe registry access",
             50: "heap metadata corruption", 0x32: "heap metadata corruption"}
CODES = {0xC0000005: "access violation", 0xC0000409: "fast fail / stack buffer overrun", 0xC0000374: "heap corruption",
         0xC0000094: "integer divide by zero", 0xC00000FD: "stack overflow", 0x80000003: "breakpoint"}


class Dump:
    def __init__(self, path):
        self.d = open(path, "rb").read()
        sig, ver, nstreams, dir_rva = struct.unpack_from("<4sIII", self.d, 0)
        if sig != b"MDMP":
            raise SystemExit("not a minidump")
        self.streams = {}
        for i in range(nstreams):
            stype, size, rva = struct.unpack_from("<III", self.d, dir_rva + 12 * i)
            self.streams[stype] = (rva, size)
        self.modules = self._modules()
        self.memory = self._memory()
        self.threads = self._threads()

    def _string(self, rva):
        (n,) = struct.unpack_from("<I", self.d, rva)
        return self.d[rva + 4:rva + 4 + n].decode("utf-16-le", "replace")

    def _modules(self):
        out = []
        if MODULE_LIST not in self.streams:
            return out
        rva, _ = self.streams[MODULE_LIST]
        (n,) = struct.unpack_from("<I", self.d, rva)
        for i in range(n):
            base, size, _chk, stamp, name_rva = struct.unpack_from("<QIIII", self.d, rva + 4 + 108 * i)
            out.append((base, size, self._string(name_rva).split("\\")[-1], stamp))
        return sorted(out)

    def _memory(self):
        ranges = []  # (start, size, file offset)
        if MEMORY_LIST in self.streams:
            rva, _ = self.streams[MEMORY_LIST]
            (n,) = struct.unpack_from("<I", self.d, rva)
            for i in range(n):
                start, size, off = struct.unpack_from("<QII", self.d, rva + 4 + 16 * i)
                ranges.append((start, size, off))
        if MEMORY64_LIST in self.streams:
            rva, _ = self.streams[MEMORY64_LIST]
            n, off = struct.unpack_from("<QQ", self.d, rva)
            for i in range(n):
                start, size = struct.unpack_from("<QQ", self.d, rva + 16 + 16 * i)
                ranges.append((start, size, off))
                off += size
        return ranges

    def _threads(self):
        out = {}
        if THREAD_LIST not in self.streams:
            return out
        rva, _ = self.streams[THREAD_LIST]
        (n,) = struct.unpack_from("<I", self.d, rva)
        for i in range(n):
            tid, _s, _pc, _p, _teb, stack_start, stack_size, stack_rva, ctx_size, ctx_rva = struct.unpack_from(
                "<IIIIQQIIII", self.d, rva + 4 + 48 * i)
            out[tid] = dict(stack_start=stack_start, stack_size=stack_size, stack_rva=stack_rva, ctx_rva=ctx_rva, ctx_size=ctx_size)
        return out

    def read(self, addr, size):
        for start, rsize, off in self.memory:
            if start <= addr < start + rsize:
                n = min(size, start + rsize - addr)
                return self.d[off + addr - start:off + addr - start + n]
        return b""

    def module_of(self, addr):
        for base, size, name, _ in self.modules:
            if base <= addr < base + size:
                return name, addr - base
        return None

    def where(self, addr):
        m = self.module_of(addr)
        return "%s+0x%x" % m if m else "(no module)"

    def context(self, rva):
        names = ["Edi", "Esi", "Ebx", "Edx", "Ecx", "Eax", "Ebp", "Eip", "SegCs", "EFlags", "Esp", "SegSs"]
        return dict(zip(names, struct.unpack_from("<12I", self.d, rva + 156)))


def main(argv):
    if len(argv) < 2:
        raise SystemExit(__doc__)
    path = argv[1]
    nstack = int(argv[argv.index("--stack") + 1]) if "--stack" in argv else 40
    dump = Dump(path)
    print("==", path.replace("\\", "/").split("/")[-1])
    if "--modules" in argv:
        for base, size, name, stamp in dump.modules:
            print("  %08x-%08x %s" % (base, base + size, name))
    if EXCEPTION not in dump.streams:
        raise SystemExit("no exception stream")
    rva, _ = dump.streams[EXCEPTION]
    tid, _align, code, flags, _rec, addr, nparams, _a2 = struct.unpack_from("<IIIIQQII", dump.d, rva)
    params = struct.unpack_from("<15Q", dump.d, rva + 40)[:nparams]
    ctx_size, ctx_rva = struct.unpack_from("<II", dump.d, rva + 160)
    print("exception 0x%08x (%s) at 0x%08x = %s, thread %d" % (code, CODES.get(code, "?"), addr, dump.where(addr), tid))
    if params:
        extra = ""
        if code == 0xC0000409:
            extra = "  -> " + FAST_FAIL.get(params[0], "fast-fail code %d" % params[0])
        if code == 0xC0000005 and len(params) >= 2:
            extra = "  -> %s address 0x%08x" % ({0: "read of", 1: "write to", 8: "execute at"}.get(params[0], "?"), params[1])
        print("parameters: " + " ".join("0x%x" % p for p in params) + extra)
    ctx = dump.context(ctx_rva)
    print("registers: " + " ".join("%s=%08x" % (k, ctx[k]) for k in ("Eip", "Esp", "Ebp", "Eax", "Ebx", "Ecx", "Edx", "Esi", "Edi")))
    print("eip is in " + dump.where(ctx["Eip"]))

    t = dump.threads.get(tid)
    if not t:
        raise SystemExit("faulting thread not in thread list")
    stack = dump.d[t["stack_rva"]:t["stack_rva"] + t["stack_size"]]
    base = t["stack_start"]
    print("stack: 0x%08x..0x%08x (%d bytes saved)" % (base, base + len(stack), len(stack)))

    print("-- frame-pointer chain")
    ebp, seen = ctx["Ebp"], 0
    while base <= ebp < base + len(stack) - 8 and seen < 30:
        nxt, ret = struct.unpack_from("<II", stack, ebp - base)
        print("  ebp %08x  return %08x  %s" % (ebp, ret, dump.where(ret)))
        if nxt <= ebp:
            break
        ebp, seen = nxt, seen + 1

    print("-- stack scan from esp (words that point into a module)")
    start = max(ctx["Esp"], base)
    shown = 0
    for off in range(start - base, len(stack) - 3, 4):
        (v,) = struct.unpack_from("<I", stack, off)
        m = dump.module_of(v)
        if m:
            print("  [esp+0x%04x] %08x  %s+0x%x" % (base + off - ctx["Esp"], v, m[0], m[1]))
            shown += 1
            if shown >= nstack:
                break
    if "--around" in argv:
        print("-- raw stack near esp")
        for off in range(start - base, min(start - base + 256, len(stack) - 3), 16):
            words = struct.unpack_from("<4I", stack, off)
            print("  %08x: %s" % (base + off, " ".join("%08x" % w for w in words)))


if __name__ == "__main__":
    main(sys.argv)

# Tests patch-exe.ps1 on COPIES of the exe; the game's own Tropico4.exe is only read.
#   python -I tools/test_patcher.py [work folder]
# Needs backup/Tropico4.exe.original. Prints one line per check and exits 1 if any failed.
import concurrent.futures, hashlib, os, random, re, shutil, struct, subprocess, sys, tempfile, threading, time

DEV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATCHER = os.path.join(DEV, "patch-exe.ps1")
ORIG = open(os.path.join(DEV, "backup", "Tropico4.exe.original"), "rb").read()
GAME_EXE = os.path.join(os.path.dirname(DEV), "Tropico4.exe")
work = tempfile.mkdtemp(prefix="patcher-", dir=sys.argv[1] if len(sys.argv) > 1 else None)
failed = []

def h(s): return bytes.fromhex(s)
def sha(b): return hashlib.sha256(b).hexdigest()[:12]
def read(p): return open(p, "rb").read()

# the letter sites: context before, original bytes, patched bytes, context after
LETTERS = [
    ("L1", h("558BECB8"), h("2C100000"), h("AC800000"), h("E8")),
    ("L2", h("8D95"), h("D4EFFFFF"), h("D4FEFFFF"), h("D9542404D91C246A")),
    ("L3", h("D91C246A"), h("40"), h("80"), h("56575250E8")),
    ("L4", b"", h("8BD0C1E206"), h("6BD0806690"), h("2BF08D1C8B")),
    ("L5", h("8D9415"), h("D4EFFFFF"), h("D4FEFFFF"), b""),
    ("L6", h("83C2"), h("40"), h("80"), h("FF4D1075")),
]
ROAD = re.compile(rb"\xE8(....)\x84\xC0\x74\x0A\x8D\x43\x02\x5F\x5E\x5B\x8B\xE5\x5D\xC3\xE8(....)\x84\xC0\x74\x0C\xB8\x01\0\0\0\x5F\x5E\x5B\x8B\xE5\x5D\xC3\xE8(....)\x84\xC0\x74\x0C\xB8\x03\0\0\0\x5F\x5E\x5B\x8B\xE5\x5D\xC3", re.S)
# the window sites: created (22 bytes), mode changed (50 bytes, six addresses), first value of the variable that takes over
WIN_VAR = 0x8808DC                                # hr.ShowCollisionsRange in the GOG exe
MAKE = h("8AC324010FBEC0F7D81BC052250000326F050000CE10")
MOVE = re.compile(rb"\xF6\x05(....)\x01\x74\x29\xA1(....)\x83\x25(....)\xFE\x68\0\0\xCE\x10\x6A\xF0\x50\xC7\x05(....)\0\0\xCE\x10\xFF\x15(....)\xE8(....)", re.S)
# the road picture sites: the longer list of switches in unused room at the end of .rdata, and the two places that name the old ones
NEAR_TEXT = (b"|TRANSITION|ROAD|tcMul q,h=OUT.pos.z=mul(wpos,ViewProjection).z-min(2/max(OUT.pos.w,.3),OUT.pos.w-mul(wpos,ViewProjection).z<1"
             b"?.04*(OUT.pos.w-mul(wpos,ViewProjection).z):9),i=q=4,j\0")
# what the mod files look for in the exe (mod/ui4k.lua and mod/t4roads.lua), taken from the files themselves
CONTRACT = []
for name, var in (("ui4k.lua", "GLYPH_FIX"), ("t4roads.lua", "SWITCH_BYTES")):
    text = open(os.path.join(DEV, "mod", name), encoding="utf-8").read()
    block = re.search(var + r"\s*=\s*\{(.*?)\}", text, re.S).group(1)
    CONTRACT += [bytes.fromhex(x) for x in re.findall(r'"([0-9A-F ]+)"', block)]
text = open(os.path.join(DEV, "mod", "t4gfx.lua"), encoding="utf-8").read()
block = re.search(r'LONG_LIST\s*=\s*\{(.*?)\}', text).group(1)     # (decimal escapes: "\104\0")
CONTRACT += [bytes(int(n) for n in x.split("\\")[1:]) for x in re.findall(r'"((?:\\\d+)+)"', block)]
assert len(CONTRACT) == 9

def sections(d):
    pe = struct.unpack_from("<I", d, 0x3C)[0]
    n, osz = struct.unpack_from("<H", d, pe + 6)[0], struct.unpack_from("<H", d, pe + 20)[0]
    base = struct.unpack_from("<I", d, pe + 24 + 28)[0]
    out = []
    for i in range(n):
        o = pe + 24 + osz + 40 * i
        vs, va, rs, raw = struct.unpack_from("<IIII", d, o + 8)
        out.append((d[o:o + 8].rstrip(b"\0").decode("latin1"), base + va, raw, rs, o))
    return out
def addr(d, off):
    for _, va, raw, rs, _ in sections(d):
        if raw <= off < raw + rs: return va + off - raw
def text_of(d):
    s = [s for s in sections(d) if s[0] == ".text"][0]
    return s[2], s[2] + s[3]
def once(d, b):
    a, z = text_of(d)
    i = d.find(b, a, z)
    assert i >= 0 and d.find(b, i + 1, z) < 0, b.hex()
    return i

OLD_SITES = ("L1", "L2", "L3", "L4", "L5", "L6", "road")       # all that version 2 of the patcher changed
WINDOW = ("make", "move", "first")
NEAR = ("text", "use1", "use2")
SHADERS = ("memory", "source", "names")                       # version 5: shaders above 2 GB
LIGHTS = ("room", "setup", "full")                            # version 6: the list of lights, 200 places -> 10,000
LIGHT_RX = (re.compile(rb"\x68(....)\xE8....\x83\xC4\x04.{1,3}?\x74.\x0F\x57\xC0\xBA(....)\x8D\x48\x38", re.S),
            re.compile(rb"\x40\x81\xC3\xB0\0\0\0\x89\x45.(?:\x8B.)?\x3D(....)\x7D", re.S))
# the call that makes a shader (its flags are the second push), from memory and from text; then the values asked for by name
FX = {"memory": re.compile(rb"\x57\x6A\0\x68\0\x08(.)\0\x6A\0\x6A\0\x52\x50\x51\xE8", re.S),
      "source": re.compile(rb"\x57\x6A\0\x68\0\x08(.)\0\x8D\x45.\x50\x8B\x45\x0C\x8D\x8D....\x51\x8B\x0D....\x52\x50\x51\xE8", re.S)}
FX_NAMES = re.compile(rb"\x8B\x46\x10\x57\xC7\x03\0\0\0\0\x8B\x08\x8B\x91\xDC\0\0\0\x68(....)\x50\xFF\xD2\x8B\x46\x10\x8B\x08\x8B\x91\xD8\0\0\0\x53\x68(....)\x50\xFF\xD2"
                      rb"\x83\x3F\0\x5F\x5B\x75\x3F\xC7\x86\xE0\x01\0\0\0\0\0\0\x80\x3D(....)\0\x74\x2C\x68(....)\x68(....)\xE8(....)\x83\xC4\x08\x84\xC0\x75\x16"
                      rb"\x8B\x46\x2C\x50\x68(....)\x68(....)\xE8(....)\x83\xC4\x0C", re.S)
def patch_by_hand(d, var_addr, sites=OLD_SITES + WINDOW + NEAR + SHADERS + LIGHTS, win_addr=WIN_VAR):
    """an independent second implementation of the patch"""
    d = bytearray(d)
    v = struct.pack("<I", win_addr)
    if "make" in sites:
        i = once(bytes(d), MAKE)
        d[i:i + 22] = h("52B800000080F6C3017505A1") + v + b"\x90" * 6
    if "move" in sites:
        a, z = text_of(d); m, = MOVE.finditer(bytes(d), a, z)
        flags, hwnd, flags2, style, setlong, rel = m.groups()
        assert flags == flags2 and m.end() - m.start() == 50
        rel = struct.pack("<i", struct.unpack("<i", rel)[0] + 3)           # the call sits three bytes earlier
        d[m.start():m.end()] = (h("8B0D") + v + h("3B0D") + style + h("7424") + h("8325") + flags + h("FE") + h("890D") + style + h("516AF0")
                                + h("FF35") + hwnd + h("FF15") + setlong + h("E8") + rel + b"\x90" * 3)
    if "first" in sites:
        i = once(bytes(d), b"\xC7\x05" + v + struct.pack("<I", 100))
        d[i + 6:i + 10] = h("0000CE10")
    if set(sites) & set(NEAR):
        head, = [s for s in sections(d) if s[0] == ".rdata"]
        room = head[2] + (struct.unpack_from("<I", d, head[4] + 8)[0] + 3) // 4 * 4
        orig = bytes(d)
        for name, old in (("use1", b"|ROAD"), ("use2", b"|TRANSITION|ROAD")):
            if name in sites:
                assert orig.count(b"\0" + old + b"\0") == 1
                i = once(orig, b"\x68" + struct.pack("<I", addr(orig, orig.find(b"\0" + old + b"\0") + 1)))
                d[i + 1:i + 5] = struct.pack("<I", addr(orig, room) + NEAR_TEXT.find(old + b"|tcMul"))
        if "text" in sites:
            assert not any(d[room:room + len(NEAR_TEXT)])
            d[room:room + len(NEAR_TEXT)] = NEAR_TEXT
    for name, rx in FX.items():
        if name in sites:
            m, = rx.finditer(bytes(d), *text_of(d))
            assert m.group(1) == b"\0"
            d[m.start(1)] = 2
    if "names" in sites:
        m, = FX_NAMES.finditer(bytes(d), *text_of(d))
        vs, ps, *message = m.groups()
        ask = lambda text, push, call: h("8B46108B0868") + text + h("6A0050FF5124") + push + h("508B46108B0850FF91") + call + h("000000")   # GetParameterByName, then GetValue
        new = (h("832300") + ask(vs, h("57"), h("DC")) + ask(ps, h("53"), h("D8")) + h("833F005F5B752E") + h("C786E001000000000000") + h("EB22") + b"".join(message)).ljust(m.end() - m.start(), b"\x90")
        assert len(new) == m.end() - m.start()
        d[m.start():m.end()] = new
    for name, rx, group, old, new in (("room", 0, 1, 35200, 1760000), ("setup", 0, 2, 199, 9999), ("full", 1, 1, 200, 10000)):
        if name in sites:
            m, = LIGHT_RX[rx].finditer(bytes(d), *text_of(d))
            assert m.group(group) == struct.pack("<I", old)
            d[m.start(group):m.end(group)] = struct.pack("<I", new)
    for name, pre, old, new, post in LETTERS:
        if name in sites:
            i = once(bytes(d), pre + old + post) + len(pre)
            d[i:i + len(new)] = new
    if "road" in sites:
        a, z = text_of(d)
        m = list(ROAD.finditer(bytes(d), a, z))
        assert len(m) == 1
        at = m[0].start(); base = addr(d, at)
        target = [base + p + 5 + struct.unpack("<i", m[0].group(k + 1))[0] for k, p in enumerate((0, 19, 40))]
        call = lambda k, p: b"\xE8" + struct.pack("<i", target[k] - (base + p + 5))
        new = (call(0, 0) + h("84C07523") + call(1, 9) + h("84C0751F") + h("813D") + struct.pack("<I", var_addr) + h("90010000") + h("751F")
               + call(2, 30) + h("84C074168D4303EB088D4302EB038D43015F5E5B8BE55DC39090"))
        assert len(new) == 61
        d[at:at + 61] = new
    return bytes(d)

def run(exe, *flags, bak=None):
    r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", PATCHER, *flags, "-Exe", exe, "-BackupDir", bak or os.path.join(here.dir, "bak")],
                       capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr
def copy(name, data):
    p = os.path.join(here.dir, name)
    open(p, "wb").write(data)
    return p
def check(name, ok, detail=""):
    if not ok: failed.append(name)
    here.lines.append(("ok    " if ok else "FAILED") + "  " + name + ("" if ok else "   " + str(detail).strip()[:600]))
jobs, here = [], threading.local()                 # each job has its own folder and collects its own lines
def job(f): jobs.append(f); return f
def alone(f):
    here.dir, here.lines = tempfile.mkdtemp(dir=work), []
    try: f()
    except Exception as e: check(getattr(f, "__name__", "job") + " broke off", False, repr(e))
    return "".join(x + "\n" for x in here.lines)
def refused(*a, **k): jobs.append(lambda: refuse(*a, **k))
def refuse(name, data, needle, *flags, bak=None):
    p = copy("refuse.exe", data)
    code, out = run(p, *flags, bak=bak)
    check(name, code == 1 and "Refused" in out and needle in out and read(p) == data and not os.path.exists(p + ".new"), out)

VAR = 0x8A67E8                                    # const.RoadWidth in the GOG exe
WANT = patch_by_hand(ORIG, VAR)
CACHE_W, CACHE_H = ORIG.find(h("C70588378800") + struct.pack("<I", 2048)) + 6, ORIG.find(h("C7059C378800") + struct.pack("<I", 1024)) + 6
def with_cache(d, w, hh):
    d = bytearray(d); struct.pack_into("<I", d, CACHE_W, w); struct.pack_into("<I", d, CACHE_H, hh); return bytes(d)
V2 = patch_by_hand(ORIG, VAR, OLD_SITES)          # what version 2 of the patcher left (installed copies of 2026-12)
V3 = patch_by_hand(ORIG, VAR, OLD_SITES + WINDOW)  # what version 3 left (2026-12-27)
V4 = patch_by_hand(ORIG, VAR, OLD_SITES + WINDOW + NEAR)  # what version 4 left (2026-12-27)
V5 = patch_by_hand(ORIG, VAR, OLD_SITES + WINDOW + NEAR + SHADERS)  # what version 5 left (2026-12-28)
OLDER = with_cache(V2, 4096, 2048)                # what version 1 of the patcher left

game_before = sha(read(GAME_EXE))
print("work folder:", work)
print("original", sha(ORIG), " patched should be", sha(WANT), " older patch", sha(OLDER))

# --- the normal life of the patch
@job
def life():
    p = copy("a.exe", ORIG)
    code, out = run(p, "-Status")
    check("status of the original: original", code == 0 and "is: original\n" in out.replace("\r", "") and read(p) == ORIG, out)
    code, out = run(p)
    check("apply to the original: exactly the expected bytes", code == 0 and read(p) == WANT, out)
    check("a backup of the original was written", read(os.path.join(here.dir, "bak", "Tropico4.exe.original")) == ORIG)
    check("what the mod looks for: 0 times in the original, once in the patched exe",
          all(ORIG.count(c) == 0 for c in CONTRACT) and all(WANT.count(c) == 1 for c in CONTRACT), [(c.hex(), ORIG.count(c), WANT.count(c)) for c in CONTRACT])
    code, out = run(p)
    check("apply again: nothing to do", code == 0 and "Nothing to do" in out and read(p) == WANT, out)
    code, out = run(p, "-Restore")
    check("restore: the original, and it says so", code == 0 and read(p) == ORIG and "identical to the backup" in out, out)
    code, out = run(p, "-Restore")
    check("restore again: nothing to do", code == 0 and "Nothing to do" in out and read(p) == ORIG, out)
@job
def older_versions():
    p = copy("b.exe", OLDER)
    code, out = run(p)
    check("version 1's patch: apply gives the same result", code == 0 and "partly patched" in out and read(p) == WANT, out)
    p = copy("b.exe", V2)
    code, out = run(p, bak=os.path.join(here.dir, "nobak2"))
    check("version 2's patch: apply adds the window sites, makes no backup of it", code == 0 and "partly patched" in out and read(p) == WANT
          and not os.path.exists(os.path.join(here.dir, "nobak2")), out)
    p = copy("b.exe", V3)
    code, out = run(p, bak=os.path.join(here.dir, "nobak3"))
    check("version 3's patch: apply adds the road picture sites, makes no backup of it", code == 0 and "partly patched" in out and read(p) == WANT
          and not os.path.exists(os.path.join(here.dir, "nobak3")), out)
    p = copy("b.exe", V4)
    code, out = run(p, bak=os.path.join(here.dir, "nobak4"))
    check("version 4's patch: apply adds the shader sites, makes no backup of it", code == 0 and "partly patched" in out and read(p) == WANT
          and not os.path.exists(os.path.join(here.dir, "nobak4")), out)
    p = copy("b.exe", V5)
    code, out = run(p, bak=os.path.join(here.dir, "nobak5"))
    check("version 5's patch: apply adds the light sites, makes no backup of it", code == 0 and "partly patched" in out and read(p) == WANT
          and not os.path.exists(os.path.join(here.dir, "nobak5")), out)
    p = copy("b.exe", V5)
    code, out = run(p, "-Restore")
    check("version 5's patch: restore gives the original", code == 0 and read(p) == ORIG, out)
    p = copy("b.exe", V4)
    code, out = run(p, "-Restore")
    check("version 4's patch: restore gives the original", code == 0 and read(p) == ORIG, out)
    p = copy("b.exe", V3)
    code, out = run(p, "-Restore")
    check("version 3's patch: restore gives the original", code == 0 and read(p) == ORIG, out)
    p = copy("b.exe", V2)
    code, out = run(p, "-Restore")
    check("version 2's patch: restore gives the original", code == 0 and read(p) == ORIG, out)
    p = copy("b.exe", with_cache(WANT, 4096, 2048))
    code, out = run(p)
    check("all sites and the old text cache: apply puts the cache back", code == 0 and "older patch" in out and read(p) == WANT, out)
    p = copy("b.exe", OLDER)
    code, out = run(p, "-Restore", bak=os.path.join(here.dir, "nobak"))
    check("version 1's patch: restore gives the original, without any backup", code == 0 and read(p) == ORIG and "No backup" in out, out)

# --- half-done patches
def half_done(site):
    part = patch_by_hand(ORIG, VAR, (site,))
    p = copy("c.exe", part); code, out = run(p)
    p2 = copy("c2.exe", part); code2, out2 = run(p2, "-Restore")
    check("only %s patched: apply finishes it, restore undoes it" % site,
          code == 0 and "partly patched" in out and read(p) == WANT and code2 == 0 and read(p2) == ORIG, out + out2)
for site in OLD_SITES + WINDOW + NEAR + SHADERS + LIGHTS: jobs.append(lambda site=site: half_done(site))

# --- refusals: always unchanged
a, z = text_of(ORIG)
pad = ORIG.find(b"\xCC" * 13, once(ORIG, LETTERS[0][1] + LETTERS[0][2] + LETTERS[0][4]) + 0x3000, z) + 1   # filler between two functions, far away
def put(d, at, b): return d[:at] + b + d[at + len(b):]
for name, pre, old, new, post in LETTERS:
    whole = pre + old + post
    i = once(ORIG, whole)
    refused("%s doubled" % name, put(ORIG, z - 0x200, whole), "is found 2 times")
    refused("%s with unknown bytes" % name, put(ORIG, i + len(pre), bytes([old[0] ^ 1]) + old[1:]), "problem:")
i = once(ORIG, LETTERS[4][1] + LETTERS[4][2])
refused("a letter site in another function", put(put(ORIG, i, b"\x90" * 7), pad, LETTERS[4][1] + LETTERS[4][2]), "inside one function")
m = ROAD.search(ORIG, a, z)
refused("road test doubled", put(ORIG, z - 0x200, m.group(0)), "'road terrain test' is found 2 times")
refused("road test with unknown bytes", put(ORIG, m.start() + 9, b"\x44"), "'road terrain test' is found 0 times")
v = ORIG.find(b"\xC7\x05" + struct.pack("<II", VAR, 400), a, z)
refused("const.RoadWidth not 400", put(ORIG, v + 6, struct.pack("<I", 300)), "it must be 400")
refused("the variable's name missing", ORIG.replace(b"const.RoadWidth\0", b"const.RoadWidtX\0"), "the name is found 0 times")
pe = struct.unpack_from("<I", ORIG, 0x3C)[0]
movable = put(put(ORIG, pe + 24 + 70, struct.pack("<H", 0x8140)), pe + 22, struct.pack("<H", 0x0122))
refused("an exe Windows may move", movable, "different address each time")
tls = [s for s in sections(ORIG) if s[0] == ".tls"][0]
wrapped = put(put(ORIG, tls[4], b".bind\0\0\0"), a, bytes(b ^ 0x5A for b in ORIG[a:z]))
refused("scrambled code with a .bind section", wrapped, "Steam's wrapper")
refused("scrambled code: restore refuses too", wrapped, "Refused", "-Restore")
refused("not an exe", b"hello" * 1000, "not a 32-bit PE exe")

# --- window sites that are not there: everything else is patched, the script says why the window is not, restore works
i = once(ORIG, MAKE); mv = MOVE.search(ORIG, a, z)
first = once(ORIG, b"\xC7\x05" + struct.pack("<II", WIN_VAR, 100))
def without_window(name, data, needle):
    p = copy("w.exe", data); code, out = run(p, bak=os.path.join(here.dir, "bak-w"))
    done = read(p); code2, out2 = run(p, "-Restore", bak=os.path.join(here.dir, "bak-w")); code3, out3 = run(p, "-Status")
    check(name + ": the rest is patched and restored", code == 0 and done == patch_by_hand(data, VAR, OLD_SITES + NEAR + SHADERS + LIGHTS) and "no borderless full screen in this build" in out and needle in out
          and code2 == 0 and read(p) == data and code3 == 0 and "is: original (" in out3, out + out2 + out3)
for name, data, needle in (
        ("window created: unknown bytes", put(ORIG, i + 4, b"\x0E"), "'window created' is found 0 times"),
        ("window created: doubled", put(ORIG, z - 0x200, MAKE), "'window created' is found 2 times"),
        ("mode change: unknown bytes", put(ORIG, mv.start() + 7, b"\x75"), "'window mode changed' is found 0 times"),
        ("mode change: two different flag addresses", put(ORIG, mv.start() + 16, b"\xF8"), "neither original nor patched"),
        ("first value not 100", put(ORIG, first + 6, b"\x65"), "neither original nor patched"),
        ("the variable is used by the game", put(ORIG, pad, b"\xA1" + struct.pack("<I", WIN_VAR)), "is used in 2 places"),
        ("the variable's name missing", ORIG.replace(b"hr.ShowCollisionsRange\0", b"hr.ShowCollisionsRangX\0"), "the name is found 0 times")):
    jobs.append(lambda c=(name, data, needle): without_window(*c))
half = patch_by_hand(ORIG, VAR, ("make",))
refused("half a window patch whose other half is unknown", put(half, mv.start() + 7, b"\x75"), "'window mode changed' is found 0 times")

# --- road picture sites that are not there, or shaders of another build: the same
RD, = [s for s in sections(ORIG) if s[0] == ".rdata"]
RD_USED = struct.unpack_from("<I", ORIG, RD[4] + 8)[0]
use1 = once(ORIG, b"\x68" + struct.pack("<I", addr(ORIG, ORIG.find(b"\0|ROAD\0") + 1)))
def without_near(name, data, needle, pack=None):
    p = copy("n.exe", data)
    if pack is not None:
        os.makedirs(os.path.join(here.dir, "Packs", "boot", "persist")); open(os.path.join(here.dir, "Packs", "boot", "persist", "Shaders.hpk"), "wb").write(pack)
    code, out = run(p, bak=os.path.join(here.dir, "bak-n"))
    done = read(p); code2, out2 = run(p, "-Restore", bak=os.path.join(here.dir, "bak-n")); code3, out3 = run(p, "-Status")
    check(name + ": the rest is patched and restored", code == 0 and done == patch_by_hand(data, VAR, OLD_SITES + WINDOW + SHADERS + LIGHTS) and "roads near the eye stay as they are" in out and needle in out
          and code2 == 0 and read(p) == data and code3 == 0 and "is: original (" in out3, out + out2 + out3)
for c in (("road picture: something in the unused room", put(ORIG, RD[2] + RD_USED + 40, b"\x01"), "'road picture, text' has bytes"),
          ("road picture: no room", put(ORIG, RD[4] + 8, struct.pack("<I", RD[3] - 100)), "there is no room"),
          ("road picture: the list of switches missing", ORIG.replace(b"\0|ROAD\0", b"\0|ROAX\0"), "'|ROAD' is found 0 times"),
          ("road picture: used twice", put(ORIG, pad, ORIG[use1:use1 + 5]), "the use of '|ROAD' is found 2 times"),
          ("road picture: other shaders", ORIG, "the game's shaders are not the ones", b"another pack")):
    jobs.append(lambda c=c: without_near(*c))
refused("half a road picture patch whose other half is unknown", put(patch_by_hand(ORIG, VAR, ("text",)), use1, b"\x90"), "the use of '|ROAD' is found 0 times")
@job
def own_shaders():
    pack = os.path.join(os.path.dirname(DEV), "Packs", "boot", "persist", "Shaders.hpk")
    os.makedirs(os.path.join(here.dir, "Packs", "boot", "persist")); shutil.copy(pack, os.path.join(here.dir, "Packs", "boot", "persist"))
    p = copy("s.exe", ORIG); code, out = run(p)
    check("with the game's own shaders next to it: patched", code == 0 and read(p) == WANT, out)
    open(os.path.join(here.dir, "Packs", "boot", "persist", "Shaders.hpk"), "ab").write(b"x")
    code, out = run(p, "-Restore")
    check("the shaders changed afterwards: restore still works", code == 0 and read(p) == ORIG, out)

# --- another text cache size is left alone, and such an exe is not taken for the original
@job
def odd_cache():
    odd = with_cache(ORIG, 3072, 1024)
    p = copy("d.exe", odd)
    code, out = run(p, bak=os.path.join(here.dir, "bak-odd"))
    check("odd cache size: patched, cache left, no backup made", code == 0 and read(p) == with_cache(WANT, 3072, 1024) and "no backup" in out
          and not os.path.exists(os.path.join(here.dir, "bak-odd", "Tropico4.exe.original")), out)

# --- a backup of something else is kept
@job
def other_backup():
    bad = os.path.join(here.dir, "bak-bad"); os.mkdir(bad); open(os.path.join(bad, "Tropico4.exe.original"), "wb").close()
    p = copy("e.exe", ORIG)
    code, out = run(p, bak=bad)
    names = sorted(os.listdir(bad))
    check("a different file in the backup's place is kept, the backup gets its own name", code == 0 and read(p) == WANT and len(names) == 2
          and os.path.getsize(os.path.join(bad, names[0])) == 0 and read(os.path.join(bad, names[1])) == ORIG, (names, out))
    code, out = run(p, "-Restore", bak=bad)
    check("restore finds that backup", code == 0 and read(p) == ORIG and "identical to the backup" in out, out)

# --- the exe is open in another program
@job
def held_open():
    p = copy("f.exe", ORIG)
    with open(p, "rb"):
        code, out = run(p)
        check("exe held open: refused in plain words, no leftovers", code == 1 and "could not be replaced" in out and not os.path.exists(p + ".new"), out)
    check("exe held open: unchanged", read(p) == ORIG)

# --- another build: the same code and names, everything at other addresses and offsets
def other_build(seed, window, near):
    rnd = random.Random(seed)
    base = rnd.choice((0x400000, 0x10000000))
    fill = lambda n: bytes(rnd.choice(b"\x90\xCC\x8B\x51\x33\x74\x6A\x89") for _ in range(n))
    letter = ORIG[once(ORIG, LETTERS[0][1] + LETTERS[0][2] + LETTERS[0][4]):][:0x206]
    names = {b"const.RoadWidth": 400, b"hr.uiTextureWidth": 2048, b"hr.uiTextureHeight": 1024}
    if window: names[b"hr.ShowCollisionsRange"] = 100
    ro = fill(rnd.randrange(64, 900)); where = {}
    for n in rnd.sample(sorted(names), len(names)):
        where[n] = len(ro) + 1; ro += b"\0" + n + b"\0" + fill(rnd.randrange(40, 400))
    if near:
        for old in (b"|ROAD", b"|TRANSITION|ROAD"): where[old] = len(ro) + 1; ro += b"\0" + old + b"\0" + fill(rnd.randrange(40, 200))
    tsize, raw_t = 0x9000, 0x600
    va_t, va_r, va_d = 0x3000, 0x20000, 0x31000
    tx = bytearray(fill(tsize)); spots = [0x400 + 0x1000 * k + rnd.randrange(0, 0x700) for k in range(8)]; spots, uses = rnd.sample(spots, 8), spots
    tx[spots[0]:spots[0] + len(letter)] = letter
    targets = [base + va_t + rnd.randrange(0, tsize) for _ in range(3)]
    road = bytearray(m.group(0))
    for k, pos in enumerate((0, 19, 40)): struct.pack_into("<i", road, pos + 1, targets[k] - (base + va_t + spots[1] + pos + 5))
    tx[spots[1]:spots[1] + 61] = road
    var = {}
    for k, n in enumerate(sorted(names)):
        obj = base + va_d + 0x40 * rnd.randrange(1, 60) + 0x1000 * k
        var[n] = obj + 16
        code = b"\x68" + struct.pack("<I", base + va_r + where[n]) + fill(rnd.randrange(0, 12)) + b"\xC7\x05" + struct.pack("<II", obj, base + va_r) + b"\xC7\x05" + struct.pack("<II", obj + 16, names[n])
        tx[spots[2 + k]:spots[2 + k] + len(code)] = code
    if window:
        tx[spots[6]:spots[6] + 22] = MAKE
        at = lambda: struct.pack("<I", base + va_d + rnd.randrange(0x5000, 0x9000))
        flags, hwnd, style, slot = at(), at(), at(), at()
        here = base + va_t + spots[7]
        tx[spots[7]:spots[7] + 50] = (h("F605") + flags + h("017429A1") + hwnd + h("8325") + flags + h("FE680000CE106AF050C705") + style + h("0000CE10FF15") + slot
                                      + b"\xE8" + struct.pack("<i", base + va_t + rnd.randrange(0, tsize) - (here + 50)))
    if near:
        for k, old in enumerate((b"|ROAD", b"|TRANSITION|ROAD")):
            at_ = uses[3 * k] + 0xA00; tx[at_:at_ + 5] = b"\x68" + struct.pack("<I", base + va_r + where[old])
    used = len(ro); ro = ro.ljust(0x2000, b"\0")
    head = bytearray(0x600)
    head[0:2] = b"MZ"; struct.pack_into("<I", head, 0x3C, 0x80); head[0x80:0x84] = b"PE\0\0"
    struct.pack_into("<HHIIIHH", head, 0x84, 0x14C, 2, 0, 0, 0, 0xE0, 0x0123)
    struct.pack_into("<H", head, 0x98, 0x10B); struct.pack_into("<I", head, 0x98 + 28, base); struct.pack_into("<H", head, 0x98 + 70, 0x8100)
    for k, (n, vs, v, rs, raw) in enumerate(((b".rdata", (0x1F00 + seed if near else 0x2000), va_r, 0x2000, raw_t + tsize), (b".text", tsize, va_t, tsize, raw_t))):
        struct.pack_into("<8sIIII", head, 0x98 + 0xE0 + 40 * k, n, vs, v, rs, raw)
    return bytes(head) + bytes(tx) + ro, var[b"const.RoadWidth"], var.get(b"hr.ShowCollisionsRange")
def other(seed):
    made, var, wvar = other_build(seed, seed != 6, seed != 5)   # the sixth has no window code at all, the fifth no road switches
    want = patch_by_hand(made, var, OLD_SITES + (WINDOW if wvar else ()) + (NEAR if seed != 5 else ()), wvar or 0)
    p = copy("other%d.exe" % seed, made)
    code, out = run(p, bak=os.path.join(here.dir, "bak-other%d" % seed))
    ok = code == 0 and read(p) == want
    code2, out2 = run(p, "-Restore", bak=os.path.join(here.dir, "bak-other%d" % seed))
    check("made-up build %d (road variable at 0x%X): patched and restored" % (seed, var), ok and code2 == 0 and read(p) == made and var != VAR, out + out2)

for seed in range(1, 7): jobs.append(lambda seed=seed: other(seed))

# --- the game is running (a stand-in: ping.exe copied under the game's name); alone, since every other run would refuse
def game_running():
    ps = lambda c: subprocess.run(["powershell", "-NoProfile", "-Command", c], capture_output=True, text=True).stdout.strip()
    if ps("@(Get-Process -Name Tropico4 -ErrorAction SilentlyContinue).Count") != "0":
        here.lines.append("skipped  the game is really running, so the stand-in test was not run")
    else:
        os.mkdir(os.path.join(here.dir, "run"))
        fake = os.path.join(here.dir, "run", "Tropico4.exe")
        shutil.copy(os.path.join(os.environ["SystemRoot"], "System32", "PING.EXE"), fake)
        proc = subprocess.Popen([fake, "-n", "60", "127.0.0.1"], stdout=subprocess.DEVNULL, creationflags=0x08000000)
        try:
            time.sleep(1)
            p = copy("g.exe", ORIG); q = copy("g2.exe", WANT)
            code, out = run(p); code2, out2 = run(q, "-Restore")
            check("game running: apply and restore refuse", code == 1 and code2 == 1 and "is running" in out and "is running" in out2 and read(p) == ORIG and read(q) == WANT, out + out2)
        finally:
            proc.terminate(); proc.wait()

# --- all of it, eight at a time
with concurrent.futures.ThreadPoolExecutor(8) as pool:
    for f in [pool.submit(alone, j) for j in jobs]: print(f.result(), end="", flush=True)
print(alone(game_running), end="")
here.lines = []
frame = re.search(r"FRAME, NO_FRAME = (-?\d+), (-?\d+)", open(os.path.join(DEV, "mod", "ui4k.lua"), encoding="utf-8").read())
check("ui4k.lua looks for the number the patch writes", frame and [int(v) & 0xFFFFFFFF for v in frame.groups()] == [0x10CE0000, 0x90000000], frame and frame.groups())
known = open(os.path.join(DEV, "release-src", "setup.ps1"), encoding="utf-8").read()
check("Setup knows both exes by name", all(hashlib.sha256(b).hexdigest().upper() in known for b in (ORIG, WANT)))
check("the game's own Tropico4.exe was not touched", sha(read(GAME_EXE)) == game_before)
print("\n".join(here.lines))
print("\n%s" % ("ALL PASSED" if not failed else "%d FAILED: %s" % (len(failed), "; ".join(failed))))
shutil.rmtree(work, ignore_errors=True)
sys.exit(1 if failed else 0)

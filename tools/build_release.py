"""Builds the release package: release/megamod/ and release/Tropico-4-Megamod-v<version>.zip.

  python -I tools/build_release.py

Sources: mod/*.lua and patch-exe.ps1 (copied byte for byte), release-src/ (setup.ps1, the .cmd, README.txt;
written with Windows line ends). The "Manual install" tree holds the script files in every folder the game
may read them from.
"""
import hashlib, os, re, shutil, sys, urllib.parse, zipfile

DEV = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(DEV, "release-src")
OUT = os.path.join(DEV, "release")
NAME = "Tropico 4 Megamod"
HOME = "megamod"                  # the mod's folder inside the game folder (setup.ps1 $HomeName)
PKG = os.path.join(OUT, NAME)
LUA = ["ui4k.lua", "t4cursor.lua", "t4gfx.lua", "t4start.lua", "t4roads.lua", "t4traffic.lua", "t4people.lua", "t4citizens.lua",
       "t4citizens_lang.lua", "t4rules.lua", "t4walk.lua", "t4touch.lua", "t4fonts.lua",
       "t4_lang.lua", "t4_rtl.lua", "_t4keep.lua"]
TREES = ["ex", "Update1", "Megalopolis", "PirateHaven", "Vigilante", "Voodoo", "Propaganda", "EastPoint", "NuclearTakedown"]
PLACES = ["game/core", "Packs/boot/persist/Game/Game/core"] + [t + "/game/core" for t in TREES]
MANUAL = "Manual install (copy contents into game folder)"
# The address of the GitHub repository, e.g. "https://github.com/<name>/tropico-4-4k-ui-scaling"; the readme sends
# bug reports to its Issues page. Empty until the repository exists: the readme then names the download page.
REPO = "https://github.com/emulable/tropico-4-megamod"

def report():
    if REPO:
        assert re.fullmatch(r"https://github\.com/[A-Za-z0-9-]+/[A-Za-z0-9._-]+", REPO), REPO
        lines = ["Post it here (GitHub, free account needed):", "", "  " + REPO + "/issues", "",
                 "or on the page you downloaded this from."]
    else:
        lines = ["Post it on the page you downloaded this from."]
    assert all(len(l) <= 75 for l in lines), lines
    return "\n".join(lines)

def sha(path):
    return hashlib.sha256(open(path, "rb").read()).hexdigest()

def text(name, **fill):
    s = open(os.path.join(SRC, name), "rb").read().decode("ascii")       # fails on anything that is not plain ASCII
    s = s.replace("\r\n", "\n")
    for k, v in fill.items():
        assert "@" + k + "@" in s, k
        s = s.replace("@" + k + "@", v)
    assert not re.search(r"@[A-Z_]+@", s), "unfilled placeholder in " + name
    return s.replace("\n", "\r\n").encode("ascii")

def put(rel, data):
    path = os.path.join(PKG, *rel.split("/"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(data)

def main():
    version = re.search(r'^\$Version = "([^"]+)"', open(os.path.join(SRC, "setup.ps1")).read(), re.M).group(1)
    if os.path.isdir(PKG):
        assert os.path.basename(PKG) == NAME and os.path.dirname(PKG) == OUT
        shutil.rmtree(PKG)
    put(NAME + " Setup.cmd", text(NAME + " Setup.cmd"))
    put("Update Tropico 4 Megamod.cmd", text("Update Tropico 4 Megamod.cmd"))
    put("Add Your Own Music.cmd", text("Add Your Own Music.cmd"))
    put("Reset Graphics Settings.cmd", text("Reset Graphics Settings.cmd"))
    put("README.txt", text("README.txt", REPORT=report()))
    if REPO:    # for people whose game does not start: the same page the game's "Report a Problem" opens, with the questions in it
        ask = "**What happened?**\n\n\n**What did you expect?**\n\n\n**Does it happen every time?**\n\n\n**Steam or GOG? Windows, Steam Deck, Linux or Mac?**\n\n\n---\nMod: " + version + " (reported from outside the game)"
        put("Report a Problem.url", ("[InternetShortcut]\r\nURL=" + REPO + "/issues/new?body=" + urllib.parse.quote(ask, safe="") + "\r\n").encode("ascii"))
    in_game = re.search(r'^G\.mod_version = "([^"]+)"', open(os.path.join(DEV, "mod", "t4rules.lua"), encoding="utf-8").read(), re.M).group(1)
    assert in_game == version, "t4rules.lua says version %s, Setup says %s" % (in_game, version)
    put("install-deck-linux-mac.sh", text("install-deck-linux-mac.sh").replace(b"\r\n", b"\n"))    # (a shell wants plain line ends)
    put("scripts/setup.ps1", text("setup.ps1"))
    words = os.path.join(SRC, "lang")    # Setup's texts, one file a language, line for line with English.txt
    english = open(os.path.join(words, "English.txt"), encoding="utf-8-sig").read().splitlines()
    asked = {t.replace('""', '"') for t in re.findall(r'\(L "((?:[^"`]|""|`.)*)"', open(os.path.join(SRC, "setup.ps1")).read())}
    assert not asked - set(english), "not in release-src/lang/English.txt: %s" % sorted(asked - set(english))[:3]
    for f in sorted(os.listdir(words)):
        data = open(os.path.join(words, f), "rb").read()
        own = data.decode("utf-8-sig").splitlines()
        assert len(own) == len(english), "%s has %d lines, English.txt %d" % (f, len(own), len(english))
        for i, (e, t) in enumerate(zip(english, own)):
            assert t.strip() and sorted(re.findall(r"\{\d\}", e)) == sorted(re.findall(r"\{\d\}", t)), "%s, line %d: empty, or other {0} marks than the English" % (f, i + 1)
        put("scripts/lang/" + f, data)
    fonts = os.path.join(DEV, "fonts-src")      # free fonts, each .ttf as its maker published it, with <same name>.LICENSE.txt beside it
    for f in sorted(os.listdir(fonts)) if os.path.isdir(fonts) else []:
        if not f.endswith((".ttf", ".LICENSE.txt")): continue       # (SOURCES.md, and the folders of languages that are not in the mod yet)
        assert not f.lower().endswith((".ttf", ".otf")) or os.path.isfile(os.path.join(fonts, f.rsplit("-", 1)[0].rsplit(".", 1)[0] + ".LICENSE.txt")), "no licence beside " + f
        data = open(os.path.join(fonts, f), "rb").read()
        put("fonts/" + f, data)
        put(MANUAL + "/" + HOME + "/fonts/" + f, data)
    for n in ("chinese", "russian", "arabic"):    # the game's texts in the three added languages (translate/pack.py)
        data = open(os.path.join(DEV, "language", n + ".lua"), "rb").read()
        put("language/" + n + ".lua", data)
        put(MANUAL + "/" + HOME + "/language/" + n + ".lua", data)
    put("scripts/patch-exe.ps1", open(os.path.join(DEV, "patch-exe.ps1"), "rb").read())
    dll, src = os.path.join(DEV, "patch-dll", "faultrep.dll"), os.path.join(DEV, "patch-dll")
    built_from = [f for f in os.listdir(src) if f.endswith((".cpp", ".h", ".def"))]
    assert os.path.isfile(dll) and all(os.path.getmtime(dll) >= os.path.getmtime(os.path.join(src, f)) for f in built_from), \
        "patch-dll/faultrep.dll is missing or older than its source: run patch-dll/build.cmd"
    put("scripts/faultrep.dll", open(dll, "rb").read())
    put("scripts/paint.ps1", text("paint.ps1"))
    put("scripts/night-shaders.ps1", text("night-shaders.ps1"))
    for f in LUA:
        data = open(os.path.join(DEV, "mod", f), "rb").read()
        put("mod/" + f, data)
        for p in PLACES:
            put(MANUAL + "/" + p + "/" + f, data)
    zpath = os.path.join(OUT, "Tropico-4-Megamod-v%s.zip" % version)
    files = []
    for root, _, names in os.walk(PKG):
        for n in names:
            full = os.path.join(root, n)
            files.append((os.path.relpath(full, OUT).replace(os.sep, "/"), full))
    files.sort()
    with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for arc, full in files:
            z.write(full, arc)
    with zipfile.ZipFile(zpath) as z:
        assert z.testzip() is None
        names = z.namelist()
    top = [n for n in names if n.count("/") <= 2 and MANUAL not in n]
    print("version", version)
    print("package:", PKG)
    for n in top:
        print("  ", n)
    print("   %s/%s/  %d files in %d folders" % (NAME, MANUAL, sum(MANUAL in n for n in names), len(PLACES)))
    for f in LUA:
        print("   mod/%-20s %s" % (f, sha(os.path.join(PKG, "mod", f))[:16]))
    print("   patch-exe.ps1 identical to the tested one:", sha(os.path.join(PKG, "scripts", "patch-exe.ps1")) == sha(os.path.join(DEV, "patch-exe.ps1")))
    print("zip:", zpath, os.path.getsize(zpath), "bytes,", len(names), "files, sha256", sha(zpath)[:16])

if __name__ == "__main__":
    main()

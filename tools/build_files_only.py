"""Builds the download without installer and program fix: release/Tropico-4-Megamod-v<version>-files-only.zip.

  python -I tools/build_files_only.py

For places that hold back programs and scripts (Nexus). The zip is laid out as the game folder is, so it is
copied straight in: the mod's .lua files, its fonts, the three translations and a readme. ui4k.lua gets
FILES_ONLY = true, which leaves the interface unscaled without the program fix. The full package is not touched.
"""
import os, re, sys, zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_release as B

def read(*parts):
    with open(os.path.join(B.DEV, *parts), "rb") as f:
        return f.read()

def main():
    version = re.search(rb'^\$Version = "([^"]+)"', read("release-src", "setup.ps1"), re.M).group(1).decode()
    files = {}
    for name in B.LUA:
        data = read("mod", name)
        if name == "ui4k.lua":
            assert data.count(b"local FILES_ONLY = false") == 1
            data = data.replace(b"local FILES_ONLY = false", b"local FILES_ONLY = true")
        for place in B.PLACES:
            files[place + "/" + name] = data
    for name in sorted(os.listdir(os.path.join(B.DEV, "fonts-src"))):
        if name.endswith((".ttf", ".LICENSE.txt")):
            files[B.HOME + "/fonts/" + name] = read("fonts-src", name)
    for name in ("chinese", "russian", "arabic"):
        files[B.HOME + "/language/" + name + ".lua"] = read("language", name + ".lua")
    files["Tropico 4 Megamod README.txt"] = B.text("README-files-only.txt", REPORT=B.report())
    assert all(n.endswith((".lua", ".ttf", ".txt")) for n in files)      # nothing that runs outside the game
    path = os.path.join(B.OUT, "Tropico-4-Megamod-v%s-files-only.zip" % version)
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for name in sorted(files):
            z.writestr(name, files[name])
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
    print("zip:", path, os.path.getsize(path), "bytes,", len(files), "files, sha256", B.sha(path)[:16])

main()

"""A test copy's clean state: remember it once, put it back as often as wanted.

    python -I tools/reset_copy.py save <folder>      the copy as it is now counts as clean
    python -I tools/reset_copy.py restore <folder>   put it back

<folder> is a test copy as tools/beside.sh takes it: t4copy (the game), t4home (its settings) and hidden.ps1.
There is no third copy of the game behind this. <folder>/clean holds a list of the files and, packed, only what cannot
be had again from the real game: the files that differ from it, and the settings, saves and profiles in t4home. The
real game is only read. A file is always removed before it is written, so a hard link is never written through.
"""
import json
import os
import shutil
import sys
import zipfile

REAL = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SKIP_COPY = {"ui4k-dev"}                                  # (beside.sh makes it anew for every run)
SKIP_HOME = {"logs", "crashes", "ShaderCache"}            # (the game makes these again)


def files(top, skip_dirs):
    for folder, dirs, names in os.walk(top):
        dirs[:] = [d for d in dirs if d not in skip_dirs]
        for name in names:
            path = os.path.join(folder, name)
            yield os.path.relpath(path, top).replace("\\", "/"), path


def stamp(path):
    s = os.stat(path)
    return [s.st_size, int(s.st_mtime)]


def same_bytes(a, b):
    if os.path.getsize(a) != os.path.getsize(b):
        return False
    with open(a, "rb") as x, open(b, "rb") as y:
        while True:
            one = x.read(1 << 20)
            if one != y.read(1 << 20):
                return False
            if not one:
                return True


def home_files(home):
    for rel, path in files(home, SKIP_HOME):
        if not rel.lower().endswith(".bik"):              # (the game's own films, over 100 MB, never changed)
            yield rel, path


def save(root):
    copy, home, clean = (os.path.join(root, n) for n in ("t4copy", "t4home", "clean"))
    os.makedirs(clean, exist_ok=True)
    listed, own = {}, []
    for rel, path in files(copy, SKIP_COPY):
        listed[rel] = stamp(path)
        real = os.path.join(REAL, rel)
        if not (os.path.isfile(real) and same_bytes(path, real)):
            own.append((rel, path))
    with zipfile.ZipFile(os.path.join(clean, "own.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        for rel, path in own:
            z.write(path, rel)
    with zipfile.ZipFile(os.path.join(clean, "home.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        for rel, path in home_files(home):
            z.write(path, rel)
    with open(os.path.join(clean, "files.json"), "w", encoding="utf-8") as f:
        json.dump(listed, f)
    packed = sum(os.path.getsize(os.path.join(clean, n)) for n in os.listdir(clean))
    print("saved: %d files listed, %d of them its own, %.0f MB kept" % (len(listed), len(own), packed / 1e6))


def put(path, write):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.lexists(path):
        os.remove(path)
    write(path)


def restore(root):
    copy, home, clean = (os.path.join(root, n) for n in ("t4copy", "t4home", "clean"))
    with open(os.path.join(clean, "files.json"), encoding="utf-8") as f:
        listed = json.load(f)
    removed = back = 0
    missing = []
    for rel, path in list(files(copy, SKIP_COPY)):
        if rel not in listed:
            os.remove(path)
            removed += 1
    shutil.rmtree(os.path.join(copy, "ui4k-dev"), ignore_errors=True)
    with zipfile.ZipFile(os.path.join(clean, "own.zip")) as z:
        own = set(z.namelist())
        for rel, was in listed.items():
            path = os.path.join(copy, rel)
            if os.path.isfile(path) and stamp(path) == was:
                continue
            real = os.path.join(REAL, rel)
            if rel in own:
                def write(to, rel=rel, was=was):
                    with z.open(rel) as src, open(to, "wb") as dst:
                        shutil.copyfileobj(src, dst)
                    os.utime(to, (was[1], was[1]))
            elif os.path.isfile(real):
                def write(to, real=real):
                    shutil.copy2(real, to)
            else:
                missing.append(rel)
                continue
            put(path, write)
            back += 1
    for rel, path in list(home_files(home)):
        os.remove(path)
    with zipfile.ZipFile(os.path.join(clean, "home.zip")) as z:
        z.extractall(home)
    shutil.rmtree(os.path.join(home, "AppData", "Roaming", "Tropico 4", "logs"), ignore_errors=True)
    shutil.rmtree(os.path.join(home, "AppData", "Roaming", "Tropico 4", "crashes"), ignore_errors=True)
    print("restored: %d files put back, %d extra ones removed, settings and saves as saved" % (back, removed))
    if missing:
        print("NOT restored, gone from the real game too: " + ", ".join(missing[:10]))


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("save", "restore"):
        sys.exit(__doc__)
    root = os.path.abspath(sys.argv[2])
    for part in ("t4copy", "t4home", "hidden.ps1"):
        if not os.path.exists(os.path.join(root, part)):
            sys.exit("not a test copy (no %s): %s" % (part, root))
    if os.path.normcase(os.path.join(root, "t4copy")) == os.path.normcase(REAL):
        sys.exit("that is the real game")
    (save if sys.argv[1] == "save" else restore)(root)


if __name__ == "__main__":
    main()

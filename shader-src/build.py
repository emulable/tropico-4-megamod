"""Puts shader-src/picture.fx and glow.fx into mod/t4gfx.lua, each between its two marker lines.

    python -I shader-src/build.py          (--check: change nothing, only say whether it is up to date)

The mod writes the text to a file of its own when it is needed (AppData/4K UI Scaling/picture_<sum>.fx) and the game
compiles it. The sum in the name is the text's own, so a changed effect is a new file and never meets a saved shader
of the old one.
"""
import io
import os
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = os.path.join(os.path.dirname(HERE), "mod", "t4gfx.lua")
EFFECTS = (("picture", "picture.fx", "PICTURE_NAME", "PICTURE"), ("glow", "glow.fx", "GLOW_NAME", "GLOW_FX"))


def main():
    with io.open(LUA, encoding="utf-8", newline="") as f:
        source = f.read()
    nl = "\r\n" if "\r\n" in source else "\n"
    new = source.replace("\r\n", "\n")
    for mark, name, name_var, text_var in EFFECTS:
        begin = "-- [%s begin] made by shader-src/build.py: change shader-src/%s, not these lines\n" % (mark, name)
        end = "-- [%s end]\n" % mark
        with io.open(os.path.join(HERE, name), encoding="ascii") as f:
            text = f.read().replace("\r\n", "\n")
        if "]==]" in text or len(text) > 60000:    # (the engine takes 64 KB at most)
            sys.exit(name + " cannot be put into a Lua text")
        before, found, rest = new.partition(begin)
        if not found or end not in rest:
            sys.exit("t4gfx.lua has no place for " + name)
        made = 'local %s = "%s_%08x.fx"\nlocal %s = [==[\n%s]==]\n' % (name_var, mark, zlib.crc32(text.encode("ascii")), text_var, text)
        new = before + begin + made + end + rest.partition(end)[2]
    new = new.replace("\n", nl)
    if new == source:
        print("the effects in t4gfx.lua are up to date")
    elif "--check" in sys.argv:
        sys.exit("t4gfx.lua has an older effect: run shader-src/build.py")
    else:
        with io.open(LUA, "w", encoding="utf-8", newline="") as f:
            f.write(new)
        print("t4gfx.lua: effects put in")


main()

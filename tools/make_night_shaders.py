"""Writes the list of shader edits of tools/groundfade.py into release-src/night-shaders.ps1, which is what Setup runs on a
player's computer (players have no Python). Change groundfade.py, then run this.

    python -I tools/make_night_shaders.py            (--check: change nothing, only say whether it is up to date)
"""
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
os.environ.pop("T4_LEAST", None)
os.environ.pop("T4_BUSH", None)
import groundfade

TARGET = os.path.join(os.path.dirname(HERE), "release-src", "night-shaders.ps1")
BEGIN = "# [edits begin] made by tools/make_night_shaders.py from tools/groundfade.py: change that file, not these lines"
END = "# [edits end]"


def table():
    out = [BEGIN, "$Edits = [ordered]@{}"]
    for name, edits in groundfade.CHANGED.items():
        pairs = []
        edits(lambda old, new: pairs.extend((old, new)))
        for text in pairs:
            assert text.isascii() and not any(line.startswith("'@") for line in text.split("\n"))
        # old, new, old, new ... ; a here-string drops its last line break, so a text that ends in one gets an empty line
        out.append('$Edits["%s"] = @(' % name)
        out.append("@'\n" + "\n'@, @'\n".join(pairs) + "\n'@")
        out.append(")")
    out.append(END)
    return "\n".join(out)


def main(argv):
    with io.open(TARGET, encoding="utf-8", newline="") as f:
        text = f.read()
    crlf = "\r\n" in text
    text = text.replace("\r\n", "\n")
    a, b = text.index("# [edits begin]"), text.index(END) + len(END)
    new = text[:a] + table() + text[b:]
    if argv[1:] == ["--check"]:
        if new != text:
            sys.exit("release-src/night-shaders.ps1 is not what tools/groundfade.py makes")
        print("the shader edits in night-shaders.ps1 are up to date")
        return
    if crlf:
        new = new.replace("\n", "\r\n")
    with io.open(TARGET, "w", encoding="utf-8", newline="") as f:
        f.write(new)
    print("night-shaders.ps1 written")


if __name__ == "__main__":
    main(sys.argv)

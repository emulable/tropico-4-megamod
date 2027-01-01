# One line per traffic test run, read from the game's logs.
#   python -I tools/trafficsum.py [N]        the N most recent logs (default 12)
#   python -I tools/trafficsum.py since HH:MM   logs of today's/tonight's runs started at or after that time (crossing midnight ok)
# Every run found is also kept in traffic-results.tsv (one row per log file).
import os, re, sys, glob
logs = sorted(glob.glob(os.path.join(os.environ["APPDATA"], "Tropico 4", "logs", "*.log")))
arg = sys.argv[1:]
if arg and arg[0] == "since":
    hh, mm = arg[1].split(":")
    key = hh + "." + mm
    # log names: YYYYMMDD-HH.MM.SS-xxxx.log ; take logs from the last 16 hours of names at/after the time
    last = os.path.basename(logs[-1])[:8]
    def after(name):
        b = os.path.basename(name)
        d, t = b[:8], b[9:14]
        return (d == last and (t >= key or key > os.path.basename(logs[-1])[9:14])) or (d < last and t >= key and d >= str(int(last) - 1))
    logs = [l for l in logs if after(l)]
else:
    logs = logs[-int(arg[0]) if arg else -12:]
def num(pat, s, d="-"):
    m = re.search(pat, s)
    return m.group(1) if m else d
rows = []
for l in logs:
    s = open(l, encoding="utf-8", errors="replace").read()
    if "TEST: RESULT" not in s: 
        if "TEST: loading" in s: rows.append((os.path.basename(l)[9:17], "NO RESULT (run did not finish)", [], ""))
        continue
    label = num(r"TEST: RESULT ([^:\n]+): watched", s)
    game_s = num(r"watched \d+ s real, (\d+) s game", s)
    early = "EARLY " if "STOPPED EARLY" in s else ""
    done = num(r"RESULT PEOPLE: trips to a building started \d+, completed (\d+)", s)
    metres = num(r"all together (\d+) m in", s)
    secs = num(r"all together \d+ m in (\d+) s", s)
    speed = "%.2f" % (int(metres) / max(int(secs), 1)) if metres != "-" else "-"
    arrived = num(r"RESULT people in cars:[^\n]*?reached the destination (\d+)", s)
    short = num(r"RESULT people in cars:[^\n]*?put out short of it (\d+)", s)
    stuck = num(r"RESULT drives started \d+, ended \d+, removed as stuck (\d+)", s)
    trip = num(r"in a straight line in (\d+) s", s)
    wait = num(r"([\d.]+) s waiting inside the building", s)
    road = num(r"([\d.]+) s on the road", s)
    stand = num(r"of that ([\d.]+) s standing", s)
    inside = num(r"RESULT cars on average:[^\n]*?([\d.]+) standing INSIDE a junction", s)
    standing = num(r"RESULT cars on average:[^\n]*?([\d.]+) standing on a road", s)
    queue = num(r"waiting inside buildings for their turn ([\d.]+)", s)
    errs = num(r"RULE ERRORS (\d+)", s, "0")
    last_err = num(r"RULE ERRORS \d+ \(([^\n]*)\)\)?", s, "")
    counts = "held %s turn %s moving %s vanished %s" % (num(r"way out (\d+) times", s, "0"), num(r"to give a turn (\d+)", s, "0"), num(r"faster crossing car (\d+)", s, "0"), num(r"time limit (\d+)", s, "0")) + " rerouted " + num(r"around a jam (\d+)", s, "0") + " unseen " + num(r"removed off screen (\d+)", s, "0") + " walked " + num(r"because of a queue (\d+)", s, "0") + " metro rides " + num(r"RESULT METRO: rides (\d+)", s, "-")
    probe = num(r"PROBE: ([^\n]+)", s, "")
    lua_err = len(re.findall(r"t4traffic\.lua\(|trafficwatch\.lua\(", s))
    if lua_err: counts += "; SCRIPT ERROR LINES %d" % lua_err
    vals = [game_s, done, metres, speed, arrived, short, stuck, trip, wait, road, stand, standing, inside, queue]
    rows.append((os.path.basename(l)[9:17], early + label, vals, counts + ("; ERRORS " + errs + " " + last_err if errs != "0" else "") + ("; " + probe if probe else "")))
head = ["game s", "trips", "metres", "m/s", "car arr", "put out", "stuck", "car s", "wait", "road", "stand", "st.road", "st.junc", "queue"]
print("%-8s %-62s " % ("time", "run") + " ".join("%7s" % h for h in head))
for t, label, vals, extra in rows:
    print("%-8s %-62s " % (t, label[:62]) + " ".join("%7s" % v for v in vals) + ("   " + extra if extra else ""))
# keep
keep = "traffic-results.tsv"
have = set()
if os.path.exists(keep):
    have = set(line.split("\t")[0] for line in open(keep, encoding="utf-8"))
with open(keep, "a", encoding="utf-8", newline="\n") as f:
    if not have: f.write("\t".join(["log", "run"] + head + ["counters"]) + "\n")
    for l in logs:
        b = os.path.basename(l)
        for t, label, vals, extra in rows:
            if b[9:17] == t and b not in have and vals:
                f.write("\t".join([b, label] + vals + [extra]) + "\n")

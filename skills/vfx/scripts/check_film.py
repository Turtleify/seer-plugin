"""Everything a script can check in one film of an effect, in one go.
   python check_film.py film.mp4 --at 1.0,1.7,2.4 [--from 0.8 --to 8] [--out check]
--at: the seconds at which something is meant to hit. Pops and flashes away from those moments are reported as faults.
Saves one strip of pictures per impact. Exit code 1 when there is something to fix. Needs ffmpeg and numpy."""
import argparse, concurrent.futures as cf, os, re, subprocess, sys

here = os.path.dirname(os.path.abspath(__file__))
p = argparse.ArgumentParser()
p.add_argument("film"); p.add_argument("--at", default=""); p.add_argument("--out", default="check")
p.add_argument("--from", dest="a", type=float, default=0.0); p.add_argument("--to", dest="b", type=float)
o = p.parse_args()
if not os.path.isfile(o.film): sys.exit("no such film: " + o.film)
at = [float(x) for x in o.at.split(",") if x.strip()]
os.makedirs(o.out, exist_ok=True)


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf8", errors="replace")
    return r.returncode, r.stdout, r.stderr


probe = run(["ffprobe", "-v", "error", "-show_entries", "format=duration:stream=codec_type", "-of", "csv=p=0", o.film])[1]
end = o.b or float(re.findall(r"\d+\.\d+", probe)[-1])
sound = "audio" in probe


def strip(t):  # 0.1 s before the impact to 0.6 s after it
    f = os.path.join(o.out, "hit_%05.2f.jpg" % t)
    return f, run(["ffmpeg", "-v", "error", "-y", "-ss", str(max(0, t - 0.1)), "-t", "0.8", "-i", o.film, "-vf",
                   "fps=15,scale=640:-2,tile=4x3", "-frames:v", "1", "-q:v", "3", f])


with cf.ThreadPoolExecutor(2) as pool:
    flow = pool.submit(run, [sys.executable, "-X", "utf8", os.path.join(here, "flow.py"), o.film, str(o.a), str(end)])
    mix = sound and pool.submit(run, [sys.executable, "-X", "utf8", os.path.join(here, "../../sfx/scripts/check_mix.py"), o.film,
                                      os.path.join(o.out, "sound.png")])
    strips = list(pool.map(strip, at))
    flow, mix = flow.result(), mix and mix.result()

faults, notes = [], []
if flow[0]: faults.append("the flow check itself failed: " + flow[2].strip()[-200:])


def line(name):
    m = re.search(re.escape(name) + r"[^\n]*?\): *([^\n]*)|" + re.escape(name) + r"[^\n:]*: *([^\n]*)", flow[1])
    return (m.group(1) or m.group(2) or "") if m else ""


meant = lambda t: any(-0.05 <= t - x <= 0.35 for x in at)
pops = [float(x) for x in re.findall(r"(\d+\.\d+):\d+", line("pops"))]
flashes = [float(x) for x in re.findall(r"\d+\.\d+", line("flashes"))]
odd = sorted({t for t in pops + flashes if not meant(t)})
if at and odd: faults.append("jumps no impact explains at " + ", ".join("%.2f" % t for t in odd))
if not at: notes.append("no --at given, so pops were not compared with the impacts: " + (line("pops") or "none"))
groups = []  # flashes in neighbouring frames are one flash to the eye
for t in flashes:
    if not groups or t - groups[-1][-1] > 0.07: groups.append([t])
    else: groups[-1].append(t)
starts = [g[0] for g in groups]
for i, t in enumerate(starts):
    if sum(t <= u < t + 1 for u in starts) > 3 and not (i and starts[i - 1] > t - 1): faults.append("more than three whole-screen flashes in the second from %.2f" % t)
still = line("still")
if still and still != "none": notes.append("nothing moves at " + still + " (fine between moves or in a planned hold)")
if mix:
    if mix[0]: faults.append("the sound check itself failed: " + mix[2].strip()[-200:])
    num = lambda pat: (lambda m: float(m.group(1)) if m else None)(re.search(pat, mix[1]))
    peak, side, mono, flat = num(r"true peak \['(-?[\d.]+)"), num(r"left minus right (-?[\d.]+)"), num(r"lost in mono (-?[\d.]+)"), num(r"flat-topped samples (\d+)")
    if None in (peak, side, mono, flat): faults.append("the sound report could not be read")
    else:
        if peak > -2: faults.append("true peak %.1f dB, above -2" % peak)
        if flat: faults.append("%d clipped samples" % flat)
        if abs(side) > 3: faults.append("one side is %.1f dB louder" % abs(side))
        if mono >= 3: faults.append("%.1f dB lost in mono" % mono)
elif not sound: notes.append("the film has no sound track, so sound was not checked")
for f, r in strips:
    if r[0] or not os.path.isfile(f): faults.append("no pictures for " + f)

print("FIX:" if faults else "Nothing to fix that a script can see.")
for x in faults: print(" -", x)
for x in notes: print("note:", x)
print("look at:", ", ".join(f.replace("\\", "/") for f, _ in strips) or "no strips (give --at)")
sys.exit(1 if faults else 0)

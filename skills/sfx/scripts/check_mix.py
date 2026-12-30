"""Look at the finished sound of a recording, since you cannot hear it.

    python check_mix.py clip.mp4 out.png [--events "ignite=1.3,blast=9.2" --anchor blast]

Saves a picture (time across, low pitch at the bottom, brighter is louder) and prints loudness,
clipping, every sharp hit, silences, and the level of each band every quarter second.
With --events (seconds from the effect's start) and --anchor (the event with the loudest attack)
it lines the plan up with the recording and says how far the nearest sound is from each event.
Needs ffmpeg and numpy.
"""
import argparse, re, subprocess
import numpy as np

RATE = 48000
a = argparse.ArgumentParser()
a.add_argument("clip"); a.add_argument("out"); a.add_argument("--events", default=""); a.add_argument("--anchor")
a = a.parse_args()

raw = subprocess.run(["ffmpeg", "-v", "error", "-i", a.clip, "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.float32).reshape(-1, 2)
mono = x.mean(1)
db = lambda v: 20 * np.log10(np.maximum(v, 1e-6))
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a.clip, "-lavfi", "aformat=channel_layouts=mono,showspectrumpic=s=1600x500:scale=log:fscale=log:drange=90:legend=1", "-frames:v", "1", a.out], check=True)

stats = subprocess.run(["ffmpeg", "-hide_banner", "-i", a.clip, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True, errors="replace").stderr
tail = stats[stats.rfind("Summary:"):]
print("loudness", re.findall(r"I:\s+(\S+ LUFS)", tail)[:1], "true peak", re.findall(r"Peak:\s+(\S+ dBFS)", tail)[:1],
      "| flat-topped samples", int((np.abs(x) > 0.999).sum()), "| left minus right %.1f dB" % (db(np.std(x[:, 0])) - db(np.std(x[:, 1]))),
      "| lost in mono %.1f dB" % (db(np.sqrt((x ** 2).mean())) - db(np.std(mono))))

HOP = 480  # 10 ms
n = len(mono) // HOP
level = db(np.sqrt((mono[: n * HOP].reshape(n, HOP) ** 2).mean(1)))
W = 2048
edges = [20, 150, 2000, 6000, 20000]
freq = np.fft.rfftfreq(W, 1 / RATE)
bands = np.zeros((n, 4))
padded = np.pad(mono, (W // 2, W))
for i in range(n):
    s = np.abs(np.fft.rfft(padded[i * HOP : i * HOP + W] * np.hanning(W))) ** 2
    for b in range(4):
        bands[i, b] = s[(freq >= edges[b]) & (freq < edges[b + 1])].sum()
bands = 10 * np.log10(bands / W ** 2 * 8 + 1e-12)

before = np.array([level[max(0, i - 8) : max(1, i - 1)].mean() for i in range(n)])
rise = np.where(level > -45, level - before, 0)
hits = [i for i in range(1, n) if rise[i] > 7 and rise[i] == rise[max(0, i - 12) : i + 13].max()]
offset = 0.0
events = {k: float(v) for k, v in (e.split("=") for e in a.events.split(",") if e)}
if a.anchor:
    offset = max(range(n), key=lambda i: rise[i] + level[i]) / 100 - events[a.anchor]
    print("effect starts %.2f s into the clip" % offset)
print("sharp hits (effect time, rise dB):", ", ".join("%.2f +%d" % (i / 100 - offset, rise[i]) for i in hits))
quiet, start = [], None
for i in range(n + 1):
    if i < n and level[i] < -55:
        start = i if start is None else start
    elif start is not None:
        if i - start > 10: quiet.append("%.2f-%.2f" % (start / 100 - offset, i / 100 - offset))
        start = None
print("silence:", ", ".join(quiet) or "none")
for name, t in events.items():
    near = min(hits, key=lambda i: abs(i / 100 - offset - t), default=None)
    i = int((t + offset) * 100)
    was, now = level[max(0, i - 20) : max(1, i - 3)].mean(), level[i : i + 25].max() if i < n else -120
    print("  %-12s %.2f  level %.0f -> %.0f dB  nearest hit %s" % (name, t, was, now, "none" if near is None else "%+d ms" % round((near / 100 - offset - t) * 1000)))
print("time   all  low body high air")
for i in range(0, n - 24, 25):
    print("%5.2f %5.0f %4.0f %4.0f %4.0f %4.0f" % (i / 100 - offset, level[i : i + 25].max(), *bands[i : i + 25].max(0)))

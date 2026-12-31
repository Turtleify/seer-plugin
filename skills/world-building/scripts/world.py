"""Turn a written plan of a place into terrain: preview it, check it, and pack it for Roblox Studio.

    python world.py PLAN.json [-o OUTDIR] [--fast]      preview pictures + report (seconds, no Studio needed)
    python world.py PLAN.json -o OUTDIR --pack          also writes NAME.rbxmx (World.luau reads it) and prints how to load it
    python world.py --example                           prints a small plan to start from

Studs everywhere, x and z on the ground, y up. One terrain cell is 4 studs, so nothing thinner than about 8 studs survives.
Needs numpy and Pillow; --pack also needs zstd: built into Python 3.14, on older ones `python -m pip install zstandard`. --studio (with --pack) copies the pack to Studio on this computer. A failed check exits with 1.
"""
import base64, heapq, json, math, os, sys, time
import numpy as np
from PIL import Image, ImageDraw

CELL = 4.0
F = np.float32

EXAMPLE = {
    "name": "Cove", "seed": 4, "size": 512, "floor": -96, "ceiling": 160, "sea": 0, "seabed": -40,
    "shapes": [
        {"type": "land", "points": [[-150, -90], [-40, -150], [120, -110], [160, 40], [60, 140], [-110, 110]], "height": 34, "falloff": 46},
        {"type": "peak", "at": [60, -60], "radius": 110, "height": 70, "profile": "mesa"},
        {"type": "flat", "at": [-60, 30], "radius": 40, "height": 22, "blend": 40},
        {"type": "path", "points": [[-150, 70], [-60, 30], [20, 20], [60, -40]], "width": 12},
        {"type": "stack", "at": [-190, -120], "radius": 18, "height": 60},
    ],
    "noise": {"height": 14, "scale": 150, "ridged": 0.4, "warp": 40}, "erosion": 0.5,
    "points": {"spawn": [-60, 30], "goals": {"top": [60, -40]}, "landmark": [60, 95, -60]},
    "palette": {"grass": [92, 132, 62], "grass_dry": [142, 146, 74], "grass_deep": [58, 100, 58], "path": [150, 122, 84], "sand": [216, 196, 150],
                "sand_wet": [160, 140, 104], "rock": [122, 116, 112], "rock_dark": [82, 78, 82], "scree": [134, 126, 112]},
    "props": [{"name": "Tree", "count": 30, "on": ["grass", "grass_deep"], "slope": [0, 28], "height": [8, 200], "spacing": 14, "cluster": 0.7, "scale": [0.8, 1.35]}],
}
BASE = {"grass": "Grass", "grass_dry": "Grass", "grass_deep": "LeafyGrass", "path": "Ground", "sand": "Sand", "sand_wet": "Sand", "rock": "Rock",
        "rock_dark": "Slate", "scree": "Limestone", "snow": "Snow", "mud": "Mud", "ice": "Glacier", "lava": "CrackedLava", "basalt": "Basalt"}


# ---------------------------------------------------------------- noise
class Noise:
    def __init__(self, seed):
        r = np.random.default_rng(seed)
        self.p = np.tile(r.permutation(512), 3).astype(np.int32)
        a = r.random((512, 3)) * 2 - 1
        self.g = (a / np.linalg.norm(a, axis=1, keepdims=True)).astype(F)

    def __call__(self, x, y, z=None):  # gradient noise, about -1..1
        z = np.zeros((), F) if z is None else z
        xi, yi, zi = np.floor(x), np.floor(y), np.floor(z)
        fx, fy, fz = (x - xi).astype(F), (y - yi).astype(F), (z - zi).astype(F)
        xi, yi, zi = (v.astype(np.int32) & 511 for v in (xi, yi, zi))
        s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
        u, v, w = s(fx), s(fy), s(fz)
        out = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    h = self.p[self.p[self.p[xi + dx & 511] + (yi + dy & 511)] + (zi + dz & 511)] & 511
                    g = self.g[h]
                    d = g[..., 0] * (fx - dx) + g[..., 1] * (fy - dy) + g[..., 2] * (fz - dz)
                    out = out + d * (u if dx else 1 - u) * (v if dy else 1 - v) * (w if dz else 1 - w)
        return out * 1.6

    def fbm(self, x, y, octaves=5, ridged=0.0):
        t, a, n = 0, 1.0, 0.0
        for i in range(octaves):
            v = self(x * 2**i + 17.3 * i, y * 2**i - 9.1 * i)
            t = t + a * ((1 - ridged) * v + ridged * (1 - 2 * np.abs(v)))
            n += a; a *= 0.5
        return t / n


smooth = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))


def to_line(X, Z, pts):
    """distance to a polyline, and how far along it (0..1) the nearest point is"""
    pts = np.asarray(pts, float)[:, :2]
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); run = np.concatenate([[0], np.cumsum(seg)]); total = max(run[-1], 1e-6)
    best, along = np.full(X.shape, 1e9), np.zeros(X.shape)
    for i in range(len(pts) - 1):
        a, d = pts[i], pts[i + 1] - pts[i]
        t = np.clip(((X - a[0]) * d[0] + (Z - a[1]) * d[1]) / max(d @ d, 1e-9), 0, 1)
        q = np.hypot(X - a[0] - t * d[0], Z - a[1] - t * d[1]); m = q < best
        best[m] = q[m]; along[m] = ((run[i] + t * seg[i]) / total)[m]
    return best, along


def inside(X, Z, pts):
    r = np.zeros(X.shape, bool); n = len(pts)
    for i in range(n):
        (x1, z1), (x2, z2) = pts[i][:2], pts[(i + 1) % n][:2]
        if z1 != z2: r ^= ((z1 > Z) != (z2 > Z)) & (X < (x2 - x1) * (Z - z1) / (z2 - z1) + x1)
    return r


def curve(pts, step=6.0):
    """a smooth line through the given points (Catmull-Rom), so paths and rivers bend instead of having corners"""
    p = [np.asarray(q, float) for q in pts]
    if len(p) < 3: return np.array(p)
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; out = []
    for i in range(1, len(p) - 2):
        n = max(2, int(np.linalg.norm(p[i + 1] - p[i]) / step))
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t**3))
    return np.array(out + [p[-2]])


def blur(a, n=1):
    for _ in range(n):
        b = np.pad(a, 1, mode="edge")
        a = (b[1:-1, 1:-1] * 4 + (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) * 2 + b[:-2, :-2] + b[2:, 2:] + b[:-2, 2:] + b[2:, :-2]) / 16
    return a


def slope_of(H):
    gx, gz = np.gradient(H, CELL)
    return np.degrees(np.arctan(np.hypot(gx, gz)))


def bilinear(A, x, z):
    n, m = A.shape
    x, z = np.clip(x, 0, n - 1.001), np.clip(z, 0, m - 1.001); i, j = x.astype(int), z.astype(int); u, v = x - i, z - j
    return A[i, j] * (1 - u) * (1 - v) + A[i + 1, j] * u * (1 - v) + A[i, j + 1] * (1 - u) * v + A[i + 1, j + 1] * u * v


def erode(H, amount, seed, sea):
    """rain: thousands of drops run downhill together, dig where they are fast and drop soil where they slow down"""
    r = np.random.default_rng(seed); n, m = H.shape; H = H.copy(); wet = np.zeros_like(H)
    for _ in range(max(1, int(14 * amount))):
        k = n * m // 10; x, z = r.random(k) * (n - 2), r.random(k) * (m - 2); dx = dz = np.zeros(k); v = np.ones(k); water = np.ones(k); soil = np.zeros(k)
        for _ in range(40):
            h = bilinear(H, x, z); gx, gz = bilinear(H, x + 1, z) - h, bilinear(H, x, z + 1) - h
            dx, dz = dx * 0.35 - gx * 0.65, dz * 0.35 - gz * 0.65; q = np.hypot(dx, dz) + 1e-6; dx, dz = dx / q, dz / q
            x2, z2 = np.clip(x + dx, 0, n - 2), np.clip(z + dz, 0, m - 2); fall = bilinear(H, x2, z2) - h
            can = np.maximum(-fall, 0.02) * v * water * 1.6; can[h < sea] = 0
            give = np.where((fall > 0) | (soil > can), np.where(fall > 0, np.minimum(fall, soil), (soil - can) * 0.3), -np.minimum((can - soil) * 0.3, np.maximum(-fall, 0)))
            i, j = x.astype(int), z.astype(int); u, w = x - i, z - j
            for a, b, c in ((i, j, (1 - u) * (1 - w)), (i + 1, j, u * (1 - w)), (i, j + 1, (1 - u) * w), (i + 1, j + 1, u * w)): np.add.at(H, (a, b), np.clip(give, -1.5, 1.5) * c * amount)
            np.add.at(wet, (i, j), water); soil = soil - give; v = np.sqrt(np.clip(v * v - fall * 0.5, 0.05, 9)); water = water * 0.96; x, z = x2, z2
        H = H * 0.7 + blur(H) * 0.3
    return H, blur(np.log1p(wet), 1)


# ---------------------------------------------------------------- the place
class World:
    def __init__(self, plan, fast=False):
        self.plan = plan; self.name = plan.get("name", "World"); seed = plan.get("seed", 1)
        self.n = n = int(plan["size"] // CELL); self.sea = plan.get("sea", 0); self.floor = plan.get("floor", -96); self.top = plan.get("ceiling", 192)
        self.noise = Noise(seed); c = (np.arange(n) + 0.5) * CELL - plan["size"] / 2
        self.c = c; self.X, self.Z = np.meshgrid(c, c, indexing="ij"); self.solids = []; self.flat = np.zeros((n, n)); self.pathway = np.zeros((n, n))
        self.river = np.full((n, n), -1e9); self.lakes, self.rivers = [], []
        self.ground(); self.volume(); self.paint(); self.scatter()

    def ground(self):
        P, X, Z, N = self.plan, self.X, self.Z, self.noise; nz = P.get("noise", {}); s = nz.get("scale", 160)
        H = np.full(X.shape, float(P.get("seabed", P.get("base", 0)))); warp = nz.get("warp", 0)
        wx, wz = N(X / s + 5, Z / s) * warp, N(X / s, Z / s + 9) * warp  # every edge is bent, so no outline looks drawn with a ruler
        x, z = X + wx * 0.5, Z + wz * 0.5; late = []
        for q in P.get("shapes", []):
            t = q["type"]
            if t == "land":
                d, _ = to_line(x, z, q["points"] + q["points"][:1]); d = np.where(inside(x, z, q["points"]), d, -d)
                f = q.get("falloff", 40); H = np.maximum(H, H + (q["height"] - H) * smooth(d / f * 0.5 + 0.5))
            elif t == "peak":
                d = np.hypot(x - q["at"][0], z - q["at"][1]) / q["radius"]; pr = q.get("profile", "dome")
                k = {"dome": smooth(1 - d), "cone": np.clip(1 - d, 0, 1) ** 1.25, "mesa": smooth((1 - d) / 0.42)}[pr]; H = H + q["height"] * k
            elif t == "ridge":
                d, a = to_line(x, z, curve(q["points"])); H = H + q["height"] * np.clip(1 - d / q["width"], 0, 1) ** 1.3 * (0.75 + 0.25 * N(a * 6, a * 0 + 3))
            elif t == "cut":
                d, _ = to_line(x, z, curve(q["points"])); k = smooth((1 - d / q["width"]) / q.get("wall", 0.6)); H = H + (np.minimum(H, q["to"]) - H) * k if "to" in q else H - q["depth"] * k
            elif t in ("flat", "path", "river", "beach", "lake"): late.append(q)
            else: self.solids.append(q)
        land = smooth((H - self.sea + 12) / 24)
        H = H + nz.get("height", 0) * N.fbm((X + wx) / s, (Z + wz) / s, 6, nz.get("ridged", 0)) * (0.35 + 0.65 * land)
        self.wet = np.zeros_like(H)
        if P.get("erosion", 0): H, self.wet = erode(H, P["erosion"], P.get("seed", 1), self.sea)
        for q in sorted(late, key=lambda q: ("lake", "river").index(q["type"]) + 1 if q["type"] in ("lake", "river") else 0):  # what people use is shaped last, so weather cannot ruin it; then still water, then what runs out of it
            t = q["type"]
            if t == "flat":
                d = np.hypot(x - q["at"][0], z - q["at"][1]); k = smooth(1 - (d - q["radius"]) / q.get("blend", 40)); H = H + (q["height"] - H) * k; self.flat = np.maximum(self.flat, k)
            elif t == "beach":
                d, _ = to_line(x, z, curve(q["points"])); k = smooth(1 - (d - q["width"] * 0.4) / (q["width"] * 0.6)); lie = self.sea + np.clip((H - self.sea) * 0.16, -7, 5) + 0.8; H = H + (lie - H) * k; self.flat = np.maximum(self.flat, k)
            elif t == "lake": H = self.lake(H, q)
            elif t == "river": H = self.stream(H, q)
            else:
                line = curve(q["points"]); d, a = to_line(X, Z, line); u = (line[:, 0] - self.c[0]) / CELL, (line[:, 1] - self.c[0]) / CELL
                h = bilinear(H, *u); run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line[:, :2], axis=0), axis=1))]); w = q["width"]
                g = math.tan(math.radians(q.get("max_slope", 24))); lo, hi = h.copy(), h.copy()  # cut and fill until nothing is steeper than asked
                for e in range(1, len(h)): hi[e] = min(hi[e], hi[e - 1] + g * (run[e] - run[e - 1])); lo[e] = max(lo[e], lo[e - 1] - g * (run[e] - run[e - 1]))
                for e in range(len(h) - 2, -1, -1): hi[e] = min(hi[e], hi[e + 1] + g * (run[e + 1] - run[e])); lo[e] = max(lo[e], lo[e + 1] - g * (run[e + 1] - run[e]))
                h = np.maximum((lo + hi) / 2, self.sea + 1.5) if not q.get("under_water") else (lo + hi) / 2; h = np.convolve(np.pad(h, 3, mode="edge"), np.ones(7) / 7, "valid"); bed = np.interp(a, run / run[-1], h)
                k = smooth(1 - (d - w * 0.5) / q.get("blend", w * 1.6)); H = H + (bed - H) * k; self.pathway = np.maximum(self.pathway, smooth(1 - (d - w * 0.3) / (w * 0.35))); self.flat = np.maximum(self.flat, k)
        self.H = H

    def lake(self, H, q):
        """still water lies level: one height for the whole lake, a bowl under it, a rim that holds it everywhere. A pond is a small lake"""
        (ax, az), r = q["at"], q["radius"]; f = np.random.default_rng(int(abs(ax) * 7 + abs(az) * 3) + 1).random(3) * 6.28; edge = lambda a: r * (1 + 0.15 * np.sin(2 * a + f[0]) + 0.08 * np.sin(3 * a + f[1]) + 0.05 * np.sin(5 * a + f[2]))
        dx, dz = self.X - ax, self.Z - az; R = edge(np.arctan2(dz, dx)); p = np.hypot(dx, dz) / R; out = (p - 1) * R; ring = (p > 0.95) & (p < 1.25); level = float(q.get("level", np.percentile(H[ring], 25))); deep = q.get("depth", min(5 + r * 0.22, 26))
        k = smooth(1 - (out - 6) / (r * 0.7 + 14)); H = np.where(out > 0, np.maximum(H, H + (level + 2.4 - H) * k), H); H = np.where(out > 0, np.minimum(H, level + 1 + out * 0.55 + np.maximum(out - 24, 0) * 1.6), H)
        H = np.where(out <= 4, np.minimum(H, level + out * 0.35), H); H = np.where(p < 1, level - deep * np.clip(1 - p * p, 0, 1) ** 0.65, H)
        self.river = np.where(out < 1, level, self.river); self.flat = np.maximum(self.flat, smooth(1 - (out - 8) / 20)); self.wet = np.maximum(self.wet, k * 3)
        self.lakes.append({"at": [ax, az], "level": round(level, 2), "depth": deep, "radius": r, "edge": [round(float(edge(a)), 1) for a in np.arange(48) * math.tau / 48]}); return H

    def stream(self, H, q):
        """running water only goes down. Gentle ground: long quiet reaches. Steeper: pools joined by steps. A cliff: a waterfall with a deep pool dug under it"""
        w, dep = q["width"], q.get("depth", 6); line = curve(q["points"], 3.0)[:, :2]; seg = np.linalg.norm(np.diff(line, axis=0), axis=1); run = np.concatenate([[0], np.cumsum(seg)]); s = np.arange(0, run[-1], 2.0); px, pz = np.interp(s, run, line[:, 0]), np.interp(s, run, line[:, 1])
        g = np.minimum.accumulate(bilinear(H, (px - self.c[0]) / CELL, (pz - self.c[0]) / CELL)) - 1.0; start = min(self.lakes, key=lambda l: math.hypot(l["at"][0] - px[0], l["at"][1] - pz[0]), default=None)
        first = 0
        if start and math.hypot(start["at"][0] - px[0], start["at"][1] - pz[0]) < start["radius"]: g = np.minimum(g, start["level"]); now = start["level"]; first = int(np.argmax(np.hypot(px - start["at"][0], pz - start["at"][1]) > start["radius"] * 1.05))
        else: now = g[0]
        g = np.maximum(g, self.sea + 0.2); S = np.zeros(len(s)); pool = q.get("pool", 2.2) * w; last = first * 2.0 - pool * 0.5; falls = []; least = q.get("step", 4.0); plunge = np.zeros(len(s))
        for i in range(len(s)):
            if i > first: now -= 0.012 + (min(max(now - g[i] - 0.4, 0) * 0.08, 0.16) if i * 2 > first * 2 + 8 else 0)  # 0.6 %: enough to see which way it runs; more where the ground drops away, so it never runs along the top of a wall
            if now - g[i] > least and s[i] - last > pool: low = max(self.sea + 0.2, g[min(i + int(pool * 0.3), len(s) - 1)]); falls.append([i, now - low]); now = low; last = s[i]
            now = max(now, self.sea + 0.2); S[i] = now
        for i, drop in falls: u = s - s[i]; plunge = np.maximum(plunge, np.where(u > 0, np.exp(-((u - w * 0.45) / (w * 0.5)) ** 2) * min(drop * 0.35, 8), 0))
        d, a = to_line(self.X, self.Z, np.stack([px, pz], 1)); at = np.clip((a * (len(s) - 1)).round().astype(int), 0, len(s) - 1); top, hole = S[at], plunge[at]; half = w * 0.5 * (1 + 0.16 * self.noise(self.X / 23, self.Z / 23)) + hole * 0.6; out = d - half; own = (at > 0) | (d < w)
        pond = blur((self.river > -1e8).astype(float), 1) > 0.02; bank = np.where((top > self.sea + 1.6) & ~pond, top + 1.1, -1e9); k = smooth(1 - (out - 4) / (w * 1.3)); H = np.where((out > 0) & own & (bank > H), H + (bank - H) * k, H); H = np.where((out > 0) & own, np.minimum(H, top + 1.2 + out * 0.8 + np.maximum(out - 14, 0) * 2), H)
        H = np.where((out <= 0) & own, np.minimum(H, top - (dep + hole) * np.clip(1 - (d / half) ** 2, 0, 1) ** 0.5 + 0.4), H); self.river = np.where((out < 2) & own & (self.river < -1e8), top, self.river); self.wet = np.maximum(self.wet, smooth(1 - out / w) * 4); self.flat = np.maximum(self.flat, smooth(1 - out / 10) * (hole < 1))
        rows = []; i = max(first - 3, 0); drops = {i: d for i, d in falls}  # what the water script draws: x, z, height, how steep, metres of fall below this lip
        while i < len(s):
            if i in drops:
                D = drops[i]; L = max(2.0, min(D * 0.32, 9)); y = S[i - 1] if i else S[i] + D
                for u in (0, 0.25, 0.5, 0.75, 1): x_ = s[i] - 1 + L * u; rows.append([round(float(np.interp(x_, s, px)), 2), round(float(np.interp(x_, s, pz)), 2), round(float(y - D * u ** 1.8), 2), 1, round(D, 1) if u == 0 else 0])
                i += int(L / 2) + 1; continue
            rows.append([round(float(px[i]), 2), round(float(pz[i]), 2), round(float(S[i]), 2), 0, 0]); nxt = min([k for k in drops if k > i], default=len(s)); i += min(3, max(1, nxt - i)) if nxt - i != 1 else 1
        self.rivers.append({"width": w, "depth": dep, "rows": rows, "falls": [[round(float(px[i]), 1), round(float(S[i]), 1), round(float(pz[i]), 1), round(D, 1)] for i, D in falls]}); return H

    def arrival(self):
        """seconds a wave needs from deep water to every point near the shore. It slows down as the ground rises, so waves bend toward the beach and bunch up by themselves"""
        d = self.sea - self.G; n = self.n; T = np.where(d > 26, 0.0, 1e9); v = np.sqrt(26 * np.clip(d, 1.2, 40)); heap = [(0.0, i, j) for i, j in zip(*np.nonzero((T == 0) & (blur((d <= 26).astype(float)) > 0)))]; heapq.heapify(heap)
        while heap:
            t, i, j = heapq.heappop(heap)
            if t > T[i, j]: continue
            for a, b, c in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414)):
                x, y = i + a, j + b
                if 0 <= x < n and 0 <= y < n and d[x, y] > -9:
                    u = t + c * CELL * 2 / (v[i, j] + v[x, y])
                    if u < T[x, y] - 1e-6: T[x, y] = u; heapq.heappush(heap, (u, x, y))
        bad = T > 1e8; T[bad] = T[~bad].max() if (~bad).any() else 0; return blur(T, 2)

    def volume(self):
        """the solid itself: the ground, plus what a height picture cannot hold (arches, stacks, caves, rough layered cliffs)"""
        N, P, n = self.noise, self.plan, self.n; self.y = y = np.arange(self.floor + CELL / 2, self.top, CELL); H = self.H; sl = slope_of(blur(H)); m = len(y)
        steep = smooth((sl - 34) / 20) * (1 - self.flat); lean = np.cos(np.radians(np.minimum(sl, 78)))
        D = ((H[:, None, :] - y[None, :, None]) * lean[:, None, :]).astype(F); X3 = np.broadcast_to(self.X[:, None, :], D.shape); Z3 = np.broadcast_to(self.Z[:, None, :], D.shape); Y3 = np.broadcast_to(y[None, :, None], D.shape)
        cliff = P.get("cliffs", {}); rough = cliff.get("rough", 5); band = cliff.get("layer", 15)
        for q in self.solids:
            t = q["type"]
            if t == "stack":
                (cx, cz), r, h = q["at"], q["radius"], q["height"] + self.sea
                f = np.clip((Y3 - self.floor) / (h - self.floor), 0, 1); wob = r * (1.12 - 0.42 * f) * (1 - 0.16 * np.exp(-((Y3 - self.sea - 3) / 5) ** 2)); a = np.arctan2(Z3 - cz, X3 - cx)
                d = np.minimum(wob * (1 + 0.14 * np.sin(a * 3 + cx) + 0.07 * np.sin(a * 7 + cz)) - np.hypot(X3 - cx, Z3 - cz), h - Y3); steep = np.maximum(steep, smooth(1 - (np.hypot(self.X - cx, self.Z - cz) - r * 1.3) / 8)); D = np.maximum(D, d)
            elif t in ("arch", "cave"):
                pts = curve(q["points"], 8.0); d = np.full(D.shape, -1e9, F); r = q["radius"]; rr = np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(r)), r) if isinstance(r, list) else np.full(len(pts), r)
                lo, hi = pts.min(0) - rr.max() - 16, pts.max(0) + rr.max() + 16; sx = slice(*np.clip(np.searchsorted(self.c, [lo[0], hi[0]]), 0, n)); sz = slice(*np.clip(np.searchsorted(self.c, [lo[2], hi[2]]), 0, n)); sy = slice(*np.clip(np.searchsorted(y, [lo[1], hi[1]]), 0, m)); box = (sx, sy, sz)
                bx, by, bz = X3[box], Y3[box], Z3[box]; b = np.full(bx.shape, -1e9, F)
                for i in range(len(pts) - 1):
                    A, V = pts[i], pts[i + 1] - pts[i]; k = np.clip(((bx - A[0]) * V[0] + (by - A[1]) * V[1] + (bz - A[2]) * V[2]) / max(V @ V, 1e-9), 0, 1)
                    b = np.maximum(b, (rr[i] + (rr[i + 1] - rr[i]) * k - np.sqrt((bx - A[0] - V[0] * k) ** 2 + ((by - A[1] - V[1] * k) * q.get("flatten", 1)) ** 2 + (bz - A[2] - V[2] * k) ** 2)).astype(F))
                if t == "arch":
                    e = 9.0; g = np.maximum(e - np.abs(D[box] - b), 0) / e; D[box] = np.maximum(D[box], b) + g * g * e * 0.25  # melts into the ground it stands on
                    near = (b.max(1) > -10); steep[sx, sz] = np.maximum(steep[sx, sz], near * 1.0)
                else: D[box] = np.minimum(D[box], -b)
            else: raise SystemExit(f"unknown shape type: {t}")
        near = np.abs(D) < 18; ix, iy, iz = np.nonzero(near); st = steep[ix, iz]; go = st > 0.02; ix, iy, iz, st = ix[go], iy[go], iz[go], st[go]
        px, py, pz = self.c[ix], y[iy], self.c[iz]; sag = N(px / 90, pz / 90) * band * 1.4 + (px * 0.05 + pz * 0.03)
        k = (py + sag) / band; ledge = np.abs((k % 1) - 0.5) * 2; hard = N(np.floor(k) * 0.73, np.floor(k) * 0.31 + 4)          # layers: some stick out, some are eaten away
        col = 1 - 2 * np.abs(N(px / 17, py / 95, pz / 17)); lump = N(px / 34, py / 40, pz / 34); D[ix, iy, iz] += (st * rough * (0.75 * hard + 0.5 * (0.5 - ledge) + 0.55 * col - 0.2 + 0.8 * lump)).astype(F)
        self.D = D; self.steep = steep; O = np.clip(D / CELL + 0.5, 0, 1); O[:, 0] = 1; self.O = O
        solid = O > 0.5; self.T = np.where(solid.any(1), y[m - 1 - solid[:, ::-1].argmax(1)], self.floor)      # top of the ground, arches included
        i = np.clip(((self.T - y[0]) / CELL).astype(int), 0, m - 1); a, b = np.meshgrid(np.arange(n), np.arange(n), indexing="ij"); up = O[a, np.minimum(i + 1, m - 1), b]; self.T = self.T + (O[a, i, b] - 0.5) * CELL * 0.5 + up * CELL * 0.5
        self.cover = (np.diff(solid.astype(np.int8), axis=1) == 1).any(1)
        first = y[np.clip((~solid).argmax(1) - 1, 0, m - 1)]; self.G = np.where(self.cover, first + CELL * 0.5, self.T)      # what people walk on: under an arch it is the ground, not the arch

    def paint(self):
        P, N, X, Z, T, sea = self.plan, self.noise, self.X, self.Z, self.T, self.sea; pal = P["palette"]; self.names = list(pal); at = {k: i for i, k in enumerate(self.names)}
        pick = lambda *a: next((at[k] for k in a if k in at), 0); sl = slope_of(T); self.slope = sl; g1, g2 = N.fbm(X / 85, Z / 85, 4), N.fbm(X / 40 + 40, Z / 40, 3)
        M = np.full(X.shape, pick("grass", self.names[0]))
        M[g1 + 0.004 * (T - sea) > 0.3] = pick("grass_dry", "grass"); M[(g2 + self.wet * 0.12 > 0.42) & (sl < 30)] = pick("grass_deep", "grass")
        if "snow" in at: M[(T + g1 * 24 > P.get("snowline", 1e9)) & (sl < 48)] = at["snow"]
        shore = T - sea + g2 * 3; M[(shore < P.get("sand_to", 7)) & (sl < 32)] = pick("sand", "path"); M[(T - sea < 1.6) & (sl < 32)] = pick("sand_wet", "sand"); M[T - sea < -14] = pick("sand_wet", "sand")
        foot = blur((sl > 46).astype(float), 3) > 0.3; M[foot & (sl > 20) & (sl <= 42)] = pick("scree", "rock"); M[self.pathway + g2 * 0.35 > 0.5] = pick("path", "sand")
        M[(sl + g2 * 7 > 41) | (T - sea < 1.6) & (sl >= 32)] = pick("rock"); M[self.river > -1e8] = pick("mud", "sand_wet", "path"); self.M = M
        # inside the solid: rock everywhere, a skin of the surface paint where the surface faces up
        O, y = self.O, self.y; gx, gy, gz = np.gradient(self.D, CELL); up = -gy / np.sqrt(gx * gx + gy * gy + gz * gz + 1e-6); near = (self.D < 7)
        V = np.full(O.shape, pick("rock"), np.uint8); X3, Z3 = X[:, None, :], Z[:, None, :]; Y3 = y[None, :, None]; tilt = N(X3 / 90, Z3 / 90) * 18 + g2[:, None, :] * 4
        V[np.broadcast_to(((Y3 + tilt) / P.get("cliffs", {}).get("layer", 15) % 3) < 0.9, O.shape)] = pick("rock_dark", "rock"); V[np.broadcast_to((Y3 < sea + 4 + g2[:, None, :] * 3), O.shape) & (up < 0.75)] = pick("rock_dark", "rock")
        skin = near & (up > 0.76 + 0.07 * g2[:, None, :]); base = np.broadcast_to(M[:, None, :], O.shape); soft = np.isin(base, [at[k] for k in at if not k.startswith("rock")]); V = np.where(skin & soft, base, V)
        ledge = skin & ~soft & (Y3 > sea + 9); V[ledge] = pick("grass", "scree"); self.V = V.astype(np.uint8)

    def scatter(self):
        """many tries per thing; it stays only where it would really grow, in groups, with room around it"""
        P, r, out = self.plan, np.random.default_rng(P0 := self.plan.get("seed", 1) + 77), []; self.props = out; taken = {}; half = P["size"] / 2 - 8; nrm = np.gradient(self.T, CELL)
        for q in P.get("props", []):
            on = {self.names.index(k) for k in q.get("on", self.names) if k in self.names}; want, got = q["count"], 0; sp = q.get("spacing", 8); cl = q.get("cluster", 0.5); lay = q.get("layer", "main"); grid = taken.setdefault(lay, {}); g = 16.0; off = len(out) * 0.37 + 3
            pts = r.random((want * 60, 2)) * 2 * half - half; dens = self.noise.fbm(pts[:, 0] / 95 + off, pts[:, 1] / 95 - off, 3) * 0.5 + 0.5; keep = r.random(len(pts)) < np.where(cl > 0, smooth((dens - 0.5 * cl) / 0.35), 1)
            streams = [(curve(s["points"]), s["width"]) for s in P["shapes"] if s["type"] == "river"]
            near = q.get("near"); lines = [curve(s["points"]) for s in P["shapes"] if s["type"] == near] if near in ("path", "river") else None
            for x, z in pts[keep]:
                if any(math.hypot(x - l["at"][0], z - l["at"][1]) < l["radius"] * 1.12 for l in self.lakes): continue
                if any(np.hypot(l[:, 0] - x, l[:, 1] - z).min() < w * 0.6 + sp * 0.5 for l, w in streams): continue  # nothing grows in the current
                i, j = int((x + P["size"] / 2) // CELL), int((z + P["size"] / 2) // CELL); s, h = self.slope[i, j], self.T[i, j] - self.sea
                if self.M[i, j] not in on or not q.get("slope", [0, 35])[0] <= s <= q.get("slope", [0, 35])[1] or not q.get("height", [-1e9, 1e9])[0] <= h <= q.get("height", [-1e9, 1e9])[1]: continue
                if not q.get("on_path") and self.pathway[i, j] > 0.1 or self.cover[i, j] and not q.get("on_arch", False): continue
                if any(math.hypot(x - a, z - b) < c for a, b, c in P.get("keep_clear", [])): continue
                if near == "cliff_foot" and not (self.slope[max(i - 4, 0):i + 5, max(j - 4, 0):j + 5].max() > 52): continue
                if lines and min(np.hypot(l[:, 0] - x, l[:, 1] - z).min() for l in lines) > q.get("reach", 30): continue
                scale = r.uniform(*q.get("scale", [0.85, 1.2])); rad = sp * 0.5 * scale; ci, cj = int(x // g), int(z // g); reach = int((rad + 30) // g) + 1
                if any(math.hypot(x - a, z - b) < rad + c for u in range(ci - reach, ci + reach + 1) for v in range(cj - reach, cj + reach + 1) for a, b, c in grid.get((u, v), ())): continue
                grid.setdefault((ci, cj), []).append((x, z, rad)); lean = q.get("lean", 0.2); nx, nz = -nrm[0][i, j] * lean, -nrm[1][i, j] * lean
                yaw = math.degrees(math.atan2(-nrm[0][i, j], -nrm[1][i, j])) + r.uniform(-14, 14) if q.get("face") == "downhill" else r.uniform(0, 360)
                out.append((q["name"], x, bilinear(self.T, np.array([(x - self.c[0]) / CELL]), np.array([(z - self.c[0]) / CELL]))[0], z, yaw, scale, nx, nz)); got += 1
                if got >= want: break
            q["placed"] = got

    # ------------------------------------------------------------ checks
    def check(self):
        P, T, n = self.plan, self.T, self.n; res = []; ok = lambda name, good, text: res.append((name, good, text)); pt = P.get("points", {}); cell = lambda p: (int((p[0] + P["size"] / 2) // CELL), int((p[-1] + P["size"] / 2) // CELL))
        limit = P.get("walk_slope", 46); T = self.G; self.gslope = np.where(self.cover, np.minimum(slope_of(blur(T)), slope_of(self.H)), self.slope); walk = (self.gslope < limit) & (T > self.sea - 4)
        if "spawn" in pt:
            s = cell(pt["spawn"]); seen = np.zeros((n, n), bool); seen[s] = walk[s]; ok("spawn", bool(walk[s]) and T[s] > self.sea, f"stands on {self.names[self.M[s]]}, {T[s] - self.sea:.0f} studs above the water, slope {self.slope[s]:.0f} degrees")
            step = np.zeros((n, n), int); k = 0; edge = seen
            while edge.any() and k < 4 * n:
                k += 1; new = np.zeros_like(seen)
                for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    e = np.roll(edge, (dx, dz), (0, 1)); climb = np.abs(T - np.roll(T, (dx, dz), (0, 1))) < CELL * math.tan(math.radians(limit)) + 1; new |= e & climb
                new &= walk & ~seen; new[0] = new[-1] = False; new[:, 0] = new[:, -1] = False; seen |= new; step[new] = k; edge = new
            for name, g in pt.get("goals", {}).items():
                c = cell(g); d = step[c] * CELL * 0.8; ok(f"way to {name}", bool(seen[c]), f"about {d / 16:.0f} s of walking" if seen[c] else f"cannot be walked to: slope there {self.gslope[c]:.0f} degrees")
            dry = T > self.sea; ok("room to walk", (seen & dry).sum() > 0.25 * dry.sum(), f"{100 * (seen & dry).sum() / max(dry.sum(), 1):.0f}% of the land can be reached on foot")
            if "landmark" in pt:
                L = np.array(pt["landmark"], float); names = {"spawn": pt["spawn"], **pt.get("goals", {})}; sees = []; hid = ""
                for name, g in names.items():
                    a = np.array([g[0], T[cell(g)] + 5, g[-1]]); t = np.linspace(0.03, 0.94, 300)[:, None]; q = a + (L - a) * t; q = q[(np.abs(q[:, [0, 2]]) < P["size"] / 2 - 8).all(1)]
                    i, j = ((q[:, k] + P["size"] / 2) // CELL for k in (0, 2)); v = np.clip(((q[:, 1] - self.floor) // CELL).astype(int), 0, len(self.y) - 1); block = np.nonzero(self.O[i.astype(int), v, j.astype(int)] > 0.6)[0]; hid = hid or (f"{name} is blocked at {q[block[0]].round().astype(int).tolist()}" if len(block) and np.linalg.norm(q[block[0]] - L) >= P.get("landmark_size", 60) else ""); sees.append((name, not len(block) or np.linalg.norm(q[block[0]] - L) < P.get("landmark_size", 60)))
                ok("landmark in view", sees[0][1], (f"{hid}; " if hid else "") + ", ".join(f"{a}: {'seen' if b else 'hidden'}" for a, b in sees))
        T = self.T
        cross = (self.pathway > 0.6) & (self.river > -1e8)
        if cross.any(): i, j = (int(np.median(k)) for k in np.nonzero(cross)); ok("path meets river", True, f"near x {self.c[i]:.0f}, z {self.c[j]:.0f}: build a bridge or stepping stones there")
        rim = np.concatenate([T[1], T[-2], T[:, 1], T[:, -2]]); ok("edge of the world", bool((rim < self.sea - 3).all()) or P.get("edge_hidden", False), "under water all round" if (rim < self.sea - 3).all() else "land reaches the edge: players will see where the world stops")
        land = T > self.sea; share = np.bincount(self.M[land], minlength=len(self.names)) / max(land.sum(), 1); top = share.argmax(); ok("ground variety", share[top] < 0.62 and (share > 0.03).sum() >= 4, ", ".join(f"{a} {100 * b:.0f}%" for a, b in sorted(zip(self.names, share), key=lambda q: -q[1]) if b > 0.005))
        lo, hi = np.percentile(T[land], [5, 99]); ok("tall and low", hi - lo > 40, f"land rises {hi - lo:.0f} studs from low to high")
        for r in self.rivers: y = [q[2] for q in r["rows"]]; ok("river runs downhill", all(b <= a + 1e-6 for a, b in zip(y, y[1:])) and len(y) > 1, f"from {y[0]:.0f} down to {y[-1]:.0f} studs, falls of {', '.join(f'{f[3]:.0f}' for f in r['falls']) or 'none'}")
        for l in self.lakes: a = np.arange(48) * math.tau / 48; e = np.array(l["edge"]) + 5; rim = bilinear(self.T, (l["at"][0] + np.cos(a) * e - self.c[0]) / CELL, (l["at"][1] + np.sin(a) * e - self.c[0]) / CELL); low = (rim < l["level"] - 0.5).mean(); ok("lake is held", low < 0.15, f"level {l['level']:.0f}, {100 * low:.0f}% of its rim is lower (only the outflow may be)")
        flat = (self.slope[land] < 6).mean(); ok("not a tabletop", flat < P.get("max_flat", 0.45), f"{100 * flat:.0f}% of the land is nearly level")
        for q in P.get("props", []): ok(f"{q['name']}", q["placed"] >= 0.6 * q["count"], f"{q['placed']} of {q['count']} found a place")
        return res

    # ------------------------------------------------------------ pictures
    def colours(self):
        c = np.array([self.plan["palette"][k] for k in self.names], float)[self.M]; T = self.T; gx, gz = np.gradient(T, CELL); nn = np.stack([-gx, np.ones_like(T), -gz], -1); nn /= np.linalg.norm(nn, axis=-1, keepdims=True); sun = np.array([-0.55, 0.62, 0.56]); lit = np.clip(nn @ sun, 0, 1)
        shade = np.zeros(T.shape, bool)
        for k in range(1, 60):
            dx, dz = int(round(-0.7 * k)), int(round(0.7 * k)); q = np.roll(T, (-dx, -dz), (0, 1)); shade |= q > T + k * CELL * 0.79
        c = c * (0.42 + 0.72 * np.where(shade, 0, lit))[..., None]; d = np.clip((self.sea - T) / 34, 0, 1)[..., None]; w = np.array([74, 178, 178]) * (1 - d) + np.array([18, 74, 110]) * d; c = np.where((T < self.sea)[..., None], c * 0.25 * (1 - d) + w * (0.75 + 0.25 * d), c); c = np.where((self.river > T)[..., None], np.array([70, 150, 160]), c)
        return np.clip(c, 0, 255)

    def eye(self, at, look, W=960, HH=540, fov=70, high=5):
        """what someone standing there sees; a column renderer, so arches show as walls"""
        C = self.C; half = self.plan["size"] / 2; a = np.array(at, float); base = max(float(bilinear(self.T, np.array([(a[0] - self.c[0]) / CELL]), np.array([(a[-1] - self.c[0]) / CELL]))[0]), self.sea) if len(at) == 2 else a[1] - high; ey = base + high; ang = math.atan2(look[-1] - a[-1], look[0] - a[0]); f = HH / 2 / math.tan(math.radians(fov / 2)); hz = HH / 2 + f * math.tan(math.atan2((look[1] if len(look) == 3 else ey) - ey, math.hypot(look[0] - a[0], look[-1] - a[-1])))
        img = np.zeros((HH, W, 3)); g = np.linspace(0, 1, HH)[:, None, None]; img[:] = np.array([120, 170, 214]) * (1 - g) + np.array([222, 226, 218]) * g; bottom = np.full(W, HH); u = (np.arange(W) - W / 2) / f; rows = np.arange(HH)[:, None]; d = 3.0; fog = np.array([206, 218, 220])
        while d < self.plan["size"] * 1.6:
            x, z = a[0] + d * (math.cos(ang) - u * math.sin(ang)), a[-1] + d * (math.sin(ang) + u * math.cos(ang)); i, j = (x + half) / CELL - 0.5, (z + half) / CELL - 0.5; inn = (np.abs(x) < half) & (np.abs(z) < half); h = np.where(inn, np.maximum(bilinear(self.T, i, j), self.sea), self.sea); ii, jj = np.clip(i.round().astype(int), 0, self.n - 1), np.clip(j.round().astype(int), 0, self.n - 1)
            col = np.where(inn[:, None], C[ii, jj], np.array([18, 74, 110])); top = np.clip(hz - (h - ey) / d * f, 0, HH).astype(int); m = (rows >= top) & (rows < bottom); k = 1 - math.exp(-d / 1500); lo, hi = top.min(), bottom.max(); img[lo:hi] = np.where(m[lo:hi, :, None], col * (1 - k) + fog * k, img[lo:hi]) if hi > lo and m.any() else img[lo:hi]; bottom = np.minimum(bottom, top); d *= 1.006; d += 0.4
        return Image.fromarray(img.astype(np.uint8))

    def pictures(self, out):
        os.makedirs(out, exist_ok=True); s = 960; top = Image.fromarray(self.colours().transpose(1, 0, 2).astype(np.uint8)).resize((s, s), Image.BICUBIC); d = ImageDraw.Draw(top); k = s / self.plan["size"]; to = lambda p: ((p[0] + self.plan["size"] / 2) * k, (p[-1] + self.plan["size"] / 2) * k)
        shade = {}
        for q in self.props: c = shade.setdefault(q[0], tuple(int(v) for v in np.random.default_rng(len(shade) + 3).integers(20, 120, 3))); x, y = to((q[1], q[3])); r = max(1, 1.6 * q[5]); d.ellipse([x - r, y - r, x + r, y + r], fill=c)
        p = self.plan.get("points", {})
        for name, g in {"spawn": p.get("spawn"), **p.get("goals", {}), "landmark": p.get("landmark")}.items():
            if g: x, y = to(g); d.ellipse([x - 5, y - 5, x + 5, y + 5], outline=(255, 255, 255), width=2); d.text((x + 8, y - 6), name, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
        views = self.plan.get("views") or ([[p["spawn"], p["landmark"]]] if "spawn" in p and "landmark" in p else []); self.C = self.colours(); small = len(views) > 2; pics = [self.eye(a, b, *((480, 270) if small else (960, 540))) for a, b in views[:4]]; sheet = Image.new("RGB", (s + (960 if pics else 0), max(s, 540 * ((len(pics) + 0)) if len(pics) < 3 else 1080)), (12, 12, 16)); sheet.paste(top, (0, 0))
        for i, q in enumerate(pics): sheet.paste(q, (s + (i % 2) * 480, (i // 2) * 270) if len(pics) > 2 else (s, i * 540))
        path = os.path.join(out, self.name + "_preview.jpg"); sheet.save(path, quality=90); return path

    # ------------------------------------------------------------ for Studio
    def pack(self, out):
        squeeze = zstd()
        from xml.sax.saxutils import escape
        O = np.round(self.O * 255).astype(np.uint8); R = np.clip((self.river[:, None, :] - self.y[None, :, None]) / CELL + 0.5, 0, 1); R[:, :, :] *= (self.river > -1e8)[:, None, :] * bool(self.plan.get("river_water", False)); S = np.broadcast_to(np.clip((self.sea - self.plan.get("sea_drop", 0) - self.y[None, :, None]) / CELL + 0.5, 0, 1), O.shape); W = np.round(np.maximum(R, S if self.plan.get("sea_water", True) else 0) * 255).astype(np.uint8); W[O == 255] = 0
        depth = np.clip(np.round((self.sea - self.G) * 3 + 128), 0, 255).astype(np.uint8)       # for the ocean: 128 is the water line, 3 steps a stud
        blobs = {"Solid": O, "Paint": self.V, "Water": W, "Depth": depth, "Shore": self.arrival().astype("<f4")}; kinds = sorted({q[0] for q in self.props}); P = np.array([[kinds.index(q[0]), *q[1:]] for q in self.props], "<f4") if self.props else np.zeros((0, 8), "<f4"); blobs["Props"] = P; items = []; ref = iter(range(10**6))
        val = lambda name, text: f'<Item class="StringValue" referent="R{next(ref)}"><Properties><string name="Name">{name}</string><string name="Value">{text}</string></Properties></Item>'
        for name, a in blobs.items():
            raw = np.ascontiguousarray(a).tobytes(); b = base64.b64encode(squeeze(raw)).decode(); items.append(f'<Item class="Folder" referent="R{next(ref)}"><Properties><string name="Name">{name}</string></Properties>' + "".join(val(i + 1, b[k:k + 180000]) for i, k in enumerate(range(0, len(b), 180000))) + "</Item>")
        info = {"size": [self.n, len(self.y), self.n], "floor": self.floor, "sea": self.sea, "half": self.plan["size"] / 2, "kinds": kinds, "props": len(P), "lakes": self.lakes, "rivers": self.rivers, "points": self.plan.get("points", {}), "paint": [{"name": k, "base": self.plan.get("base_material", {}).get(k, BASE.get(k, "Rock")), "color": self.plan["palette"][k]} for k in self.names]}
        code = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "World.luau"), encoding="utf8").read(); mod = f'<Item class="ModuleScript" referent="R{next(ref)}"><Properties><string name="Name">Build</string><ProtectedString name="Source">{escape(code)}</ProtectedString></Properties></Item>'
        doc = f'<roblox version="4"><Item class="Folder" referent="W"><Properties><string name="Name">{self.name}</string></Properties>{val("Info", escape(json.dumps(info)))}{mod}{"".join(items)}</Item></roblox>'; path = os.path.join(out, self.name + ".rbxmx"); open(path, "w", encoding="utf8").write(doc); return path


def zstd():  # whichever zstd this Python has
    try: from compression import zstd as z; return lambda raw: z.compress(raw, 12)
    except ImportError: pass
    try: from backports import zstd as z; return lambda raw: z.compress(raw, 12)
    except ImportError: pass
    try: import zstandard as z; return z.ZstdCompressor(level=12).compress
    except ImportError: sys.exit("--pack needs zstd. Run: python -m pip install zstandard   (or use Python 3.14)")


def main():
    a = sys.argv[1:]
    if "--example" in a: print(json.dumps(EXAMPLE, indent=1)); return
    if not a: raise SystemExit(__doc__)
    if "--pack" in a: zstd()  # say it now, not after the work
    t = time.time(); plan = json.load(open(a[0], encoding="utf8")); out = a[a.index("-o") + 1] if "-o" in a else os.path.dirname(os.path.abspath(a[0])); w = World(plan)
    print("picture:", w.pictures(out)); bad = 0
    for name, good, text in w.check(): print(("ok   " if good else "FAIL ") + f"{name}: {text}"); bad += not good
    if "--pack" in a:
        p = w.pack(out); print("pack:", p, f"{os.path.getsize(p) / 1e6:.1f} MB")
        if "--studio" in a:
            from ground_textures import to_studio
            if to_studio([p]): print(f"load in Studio: game:GetObjects('rbxasset://textures/vfxpreview/{os.path.basename(p)}')[1]")
            else: bad += 1
    elif "--studio" in a: print("--studio only works together with --pack")
    print(f"{time.time() - t:.0f} s"); sys.exit(1 if bad else 0)


if __name__ == "__main__": main()

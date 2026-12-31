"""Seamless ground and water textures, made from numbers: no engine defaults, no stock pictures.

    python ground_textures.py OUTDIR [recipe ...] [--size 1024] [--seed 1] [--studio]
Recipes: leaves rock stone strata grass soil sand foam ripples calm puff ring. Each writes NAME_c (colour), NAME_n (normal), NAME_r (roughness); foam has see-through gaps.
Colours stay pale and nearly grey on purpose: the terrain slot's own colour tints them, so one rock serves every cliff in the game.
They are starting recipes. Change the numbers, or paint your own, until they match the style of the place.
Needs numpy and Pillow. --studio copies them where Studio on this computer can load them, and prints the addresses (upload for a real game).
"""
import json, os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def cloud(n, r, low, high, power=1.6, stretch=(1, 1)):  # noise that wraps by itself: random waves between two sizes
    f = np.fft.fftfreq(n) * n; q = np.hypot(f[:, None] * stretch[1], f[None] * stretch[0]); a = np.where((q >= low) & (q <= high), np.maximum(q, 1.0) ** -power, 0)
    v = np.fft.ifft2(a * np.exp(2j * np.pi * r.random((n, n)))).real; return v / (np.abs(v).max() + 1e-9)


def cells(n, r, k, wx=0, wy=0):  # nearest and second nearest point, wrapping; also which cell
    y, x = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij"); x, y = (x + wx) * k, (y + wy) * k; px, py = r.random((k, k)), r.random((k, k)); ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    d1 = np.full((n, n), 9.0); d2 = d1.copy(); who = np.zeros((n, n), int); ox, oy = d1 * 0, d1 * 0
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            i, j = (ix + a) % k, (iy + b) % k; dx, dy = ix + a + px[j, i] - x, iy + b + py[j, i] - y; d = np.hypot(dx, dy); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); who = np.where(m, j * k + i, who); ox, oy = np.where(m, dx, ox), np.where(m, dy, oy); d1 = np.where(m, d, d1)
    return d1, d2, who, ox, oy


S = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
unit = lambda h: (h - h.min()) / (np.ptp(h) + 1e-9)


def normal(h, strength):
    gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength; v = np.stack([-gx, gy, np.ones_like(h)], -1); return v / np.linalg.norm(v, axis=-1, keepdims=True) * 0.5 + 0.5


def ramp(h, stops): return np.stack([np.interp(h, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], -1)


def soft(h, px, n):  # wrapping blur
    f = np.fft.fftfreq(n); return np.fft.ifft2(np.fft.fft2(h) * np.exp(-2 * (np.pi * px) ** 2 * (f[:, None] ** 2 + f[None] ** 2))).real


def rock(n, r):  # painted stone: soft patches of light and shade under slanted brush strokes. No cracks or cells: over a whole cliff they read as tiles. The shapes of the cliff do the work
    big, brush = unit(cloud(n, r, 1, 7, 1.3)), cloud(n, r, 4, 46, 1.25, (0.45, 1)); h = unit(big + 0.45 * brush + 0.25 * cloud(n, r, 10, 60, 1.1, (1, 0.5))); c = ramp(S(h), [(0, (178, 170, 178)), (0.5, (210, 202, 196)), (1, (242, 234, 220))])
    return c, normal(h, n / 110), 0.94 - 0.04 * h


def stone(n, r):  # for loose rocks you stand next to: chipped faces with crisp ridges, a few cracks, fine grain. (rock is for whole cliffs; from up close its brush strokes look like cloth)
    def chips(k, bend):
        d1, d2, who, ox, oy = cells(n, r, k, cloud(n, r, 2, 9) * bend, cloud(n, r, 2, 9) * bend); m = k * k; a = r.random(m) * 6.283; return (np.cos(a)[who] * ox + np.sin(a)[who] * oy) * (0.4 + 0.6 * r.random(m))[who] + 0.5 * r.random(m)[who], d2 - d1
    big, edge = chips(4, 0.11); small, _ = chips(11, 0.05); crack = np.clip(1 - edge / 0.04, 0, 1) * S(cloud(n, r, 2, 6) * 4 - 1.1)  # few and broken off: a closed net of cracks looks like brickwork
    h = unit(soft(big + 0.3 * small, n / 420, n) + 0.07 * cloud(n, r, 6, 90, 1.1)); light = unit(np.roll(soft(h, n / 256, n), 3, 0) - np.roll(soft(h, n / 256, n), -3, 0)); c = ramp(np.clip(0.5 * unit(big) + 0.3 * unit(cloud(n, r, 1, 8, 1.2)) + 0.5 * (light - 0.5) + 0.12, 0, 1), [(0, (164, 156, 166)), (0.5, (210, 202, 196)), (1, (246, 238, 224))])
    return c * (1 - 0.2 * soft(crack, n / 700, n))[..., None], normal(h - 0.03 * crack, n / 85), 0.95 - 0.04 * h


def strata(n, r):  # layered stone: soft bands of different hardness, a shaded line under each
    y = np.arange(n)[:, None] / n; w = cloud(n, r, 1, 5) * 0.05; k = (y + w) * 6; e = np.floor(k) % 6; t = k % 1; hard = r.permutation(np.linspace(0, 1, 6))[e.astype(int)]
    h = unit(soft(0.6 * hard + 0.3 * S(t / 0.3) * S((1 - t) / 0.12), n / 380, n) + 0.16 * cloud(n, r, 3, 40, 1.2, (0.35, 1))); c = ramp(h, [(0, (168, 160, 170)), (0.5, (206, 198, 194)), (1, (244, 236, 220))]); return c, normal(h, n / 100), 0.93 - 0.05 * h


def grass(n, r):
    im = Image.new("RGB", (n, n), (196, 204, 168)); hh = Image.new("L", (n, n), 30); d, e = ImageDraw.Draw(im), ImageDraw.Draw(hh); lean = cloud(n, r, 1, 5); N = 9000; tone = cloud(n, r, 2, 14)
    for i in range(N):  # blades from deep to top; what lies on top is lighter
        t = i / N; x, y = r.random(2) * n; L = n * r.uniform(0.024, 0.05); a = -1.57 + lean[int(y), int(x)] * 1.5 + r.normal(0, 0.55); w = n * r.uniform(0.0026, 0.0048); dx, dy = np.cos(a) * L, np.sin(a) * L; px, py = -np.sin(a) * w, np.cos(a) * w; v = 0.8 + 0.12 * t + r.normal(0, 0.018) + 0.12 * tone[int(y), int(x)]; col = tuple(int(min(255, max(0, q * v))) for q in (250, 255, 216)); z = int(60 + 190 * t)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if -60 < x + ox < n + 60 and -60 < y + oy < n + 60: p = [(x + ox - px, y + oy - py), (x + ox + px, y + oy + py), (x + ox + dx * 0.6 + px * 0.7, y + oy + dy * 0.6 + py * 0.7), (x + ox + dx, y + oy + dy)]; d.polygon(p, fill=col); e.polygon(p, fill=z)
    h = soft(np.asarray(hh, float) / 255, 0.8, n); return np.asarray(im, float), normal(h, n / 1400), 0.94 - 0.1 * h


def soil(n, r):
    w = cloud(n, r, 2, 12) * 0.03; h = unit(cloud(n, r, 2, 16, 1.4)) * 0.5; stone = np.zeros((n, n)); tint = np.ones((n, n))
    for k, size, some in ((7, 0.3, 0.35), (15, 0.3, 0.3)): d1, d2, who, ox, oy = cells(n, r, k, w, w); on = r.random(k * k)[who] < some; b = np.sqrt(np.clip(1 - (d1 / (size * (0.7 + 0.5 * r.random(k * k)[who]))) ** 2, 0, 1)) * on; stone = np.maximum(stone, b * (9 / k) ** 0.5); tint = np.where(b > 0, 0.86 + 0.3 * r.random(k * k)[who], tint)
    h = h + stone * 0.6; hollow = unit(h - soft(h, n / 60, n)); c = ramp(hollow, [(0, (168, 156, 142)), (0.45, (200, 188, 170)), (0.7, (222, 212, 196)), (1, (252, 246, 234))]); return c * tint[..., None], normal(h, n / 80), 0.94 - 0.06 * (stone > 0.1)


def sand(n, r):
    y = np.arange(n)[:, None] / n; w = cloud(n, r, 1, 8) * 0.9 + cloud(n, r, 6, 20) * 0.22; t = (y * 15 + w * 1.7) % 1; rip = np.where(t < 0.68, S(t / 0.68), S((1 - t) / 0.32)) * (0.55 + 0.45 * unit(cloud(n, r, 1, 5))); g = r.normal(0, 1, (n, n)); h = rip * 0.6 + 0.08 * soft(g, 0.7, n); c = ramp(unit(rip + 0.25 * cloud(n, r, 1, 9)), [(0, (212, 203, 190)), (0.5, (230, 222, 209)), (1, (250, 244, 232))]) + g[..., None] * 5; return c, normal(h, n / 420), 0.93 - 0.08 * rip


def foam(n, r):  # loose patches full of round dark holes, breaking up into specks at their edges, like the back of a real wave
    wx, wy = cloud(n, r, 2, 12) * 0.05 + cloud(n, r, 12, 50) * 0.012, cloud(n, r, 2, 12) * 0.05 + cloud(n, r, 12, 50) * 0.012; a = np.zeros((n, n)); patch = unit(cloud(n, r, 1, 7, 1.1)); fine = cloud(n, r, 40, 220, 0.6)
    for k, low, soft_, p in ((9, 0.16, 0.2, 1.0), (21, 0.13, 0.2, 0.9), (47, 0.1, 0.24, 0.7)):  # what is left between the holes
        d1, d2, who, *_ = cells(n, r, k, wx, wy); hole = 0.6 + 0.7 * r.random(k * k)[who]; a = np.maximum(a, p * (1 - S(((d2 - d1) / hole - low * (1.15 * patch - 0.25)) / soft_)))
    a = np.clip((a * (0.35 + 0.95 * S((patch - 0.25) / 0.45)) + fine * 0.42 * patch - 0.2) * 1.35, 0, 1); h = soft(a, 1.0, n); return np.dstack([np.full((n, n, 3), 255.0) - (1 - a[..., None]) * np.array([40, 20, 10]), a * 255]), normal(h, n / 120), 0.95 - 0.1 * a


def ripples(n, r):  # wind chop: many small smooth waves added up, mostly running one way, crests a little sharper than troughs. Folded noise draws worms here
    f = np.fft.fftfreq(n) * n; ky, kx = np.meshgrid(f, f, indexing="ij"); q = np.hypot(kx, ky); along = np.abs(kx * 0.94 + ky * 0.34) / np.maximum(q, 1)
    w = np.where((q >= 5) & (q <= 70), np.maximum(q, 1) ** -1.9 * (0.12 + along ** 2), 0); v = np.fft.ifft2(w * np.exp(2j * np.pi * r.random((n, n)))).real; h = unit(np.exp(0.45 * v / v.std()).clip(0, 4))
    return ramp(h, [(0, (228, 234, 240)), (1, (255, 255, 255))]), normal(h, n / 22), np.clip(0.36 - 0.08 * h, 0.26, 1)


def calm(n, r):  # the same chop, much lower and longer: lakes and ponds, where the wind has no room
    c, _, ro = ripples(n, r); f = np.fft.fftfreq(n) * n; ky, kx = np.meshgrid(f, f, indexing="ij"); q = np.hypot(kx, ky); w = np.where((q >= 3) & (q <= 26), np.maximum(q, 1) ** -2.0 * (0.5 + np.abs(kx) / np.maximum(q, 1)), 0); v = np.fft.ifft2(w * np.exp(2j * np.pi * r.random((n, n)))).real; h = unit(v); return c, normal(h, n / 70), np.full_like(h, 0.22)


def puff(n, r):  # one ragged ball of spray for a particle
    y, x = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij"); d = np.hypot(x, y); v = cloud(n, r, 2, 40, 1.2); a = np.clip((1 - d * 1.15 + v * 0.75) * 1.4, 0, 1) ** 1.5 * np.clip((1 - d) * 5, 0, 1); a = np.clip(a * (0.75 + 0.6 * cloud(n, r, 20, 120, 0.7)), 0, 1); return np.dstack([np.full((n, n, 3), 255.0), a * 255]), normal(a, 1), 1 - a * 0


def ring(n, r):  # one ripple spreading over the water, broken and uneven
    y, x = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij"); d = np.hypot(x, y) + cloud(n, r, 2, 14) * 0.05; v = unit(cloud(n, r, 2, 26, 1.1)); a = np.exp(-((d - 0.82) / 0.035) ** 2) + 0.45 * np.exp(-((d - 0.62) / 0.03) ** 2); a = np.clip(a * S((v - 0.3) / 0.35), 0, 1) * (np.hypot(x, y) < 0.97); return np.dstack([np.full((n, n, 3), 255.0), a * 255]), normal(a, 1), 1 - a * 0


def leaves(n, r):  # the leaf sheet for nature_kit.py: 4 x 4 cells. Rows 1-3: leaf clusters, 6 steps from deep shade to sun, two shapes each. Row 4: a palm frond (2 cells), bark, soft inner shade
    z = 2; N = n * z; q = N // 4; im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im); steps = [(44, 96, 84), (58, 116, 82), (82, 138, 78), (112, 160, 76), (146, 182, 80), (184, 202, 96)]; mid = lambda a, b, t: tuple(int(x + (y - x) * t) for x, y in zip(a, b))
    def leaf(x, y, a, L, W, c):  # pointed, with a light side, a shaded side and a fine rib
        u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]); prof = [(0, 0), (0.18, 0.55), (0.42, 1), (0.68, 0.72), (0.88, 0.28), (1, 0)]; o = np.array([x, y])
        for s_, k in ((1, 1.07), (-1, 0.93)): d.polygon([tuple(o + u * L * t + v * W * w * s_) for t, w in prof] + [tuple(o)], fill=tuple(int(min(255, e * k)) for e in c) + (255,))
        d.line([tuple(o + u * L * 0.08), tuple(o + u * L * 0.85)], fill=tuple(int(min(255, e * 1.16)) for e in c) + (255,), width=max(1, q // 150))
    for k in range(12):
        s_ = k // 2; cx, cy = (k % 4 + 0.5) * q, (k // 4 + 0.5) * q; c = steps[s_]; low = steps[max(0, s_ - 1)]
        for ring_, m, reach in ((0, 11, 0.24), (1, 9, 0.13), (2, 5, 0.03)):
            for i in range(m): a = i * 6.283 / m + r.normal(0, 0.16) + ring_ * 0.4; L = q * r.uniform(0.19, 0.235); leaf(cx + np.cos(a) * q * reach, cy + np.sin(a) * q * reach, a + r.normal(0, 0.22), L, L * 0.3, mid(mid(low, c, 0.35 + 0.3 * ring_), c, r.random() * 0.5))
    y = 3.5 * q
    for i in range(46):  # frond: leaflets sweep towards the tip, longest in the middle
        t = i / 45; x = q * (0.05 + 1.72 * t); L = q * 0.45 * (np.sin(np.pi * (0.12 + 0.8 * t)) ** 0.6); c = mid(steps[1], steps[4], 0.15 + 0.75 * t)
        for s_ in (1, -1): leaf(x, y, s_ * (1.15 - 0.65 * t + r.normal(0, 0.05)), L * r.uniform(0.9, 1.06), q * 0.026, mid(c, steps[3 if s_ > 0 else 2], 0.35))
    d.line([(q * 0.01, y), (q * 1.85, y)], fill=(150, 160, 88, 255), width=q // 34)
    for i in range(q): t = i / q; d.line([(2 * q, 3 * q + i), (3 * q, 3 * q + i)], fill=mid((168, 134, 104), (84, 64, 58), t) + (255,))
    for i in range(38): x, y0 = 2 * q + r.random() * q, 3 * q + r.random() * q * 0.8; d.line([(x, y0), (x + r.normal(0, q * 0.02), y0 + q * r.uniform(0.08, 0.24))], fill=(104, 80, 68, 255) if i % 2 else (176, 144, 112, 255), width=q // 60)
    for i in range(q): d.line([(3 * q, 3 * q + i), (4 * q, 3 * q + i)], fill=mid(steps[2], steps[0], i / q) + (255,))
    a = np.asarray(im.resize((n, n), Image.LANCZOS), float).copy(); al = a[..., 3:] / 255; f = np.zeros((n, n, 3)); w = np.zeros((n, n, 1))  # clear pixels get the colour of the leaf next to them, or every edge shows a dark line
    for px in (2, 6, 18): b = np.dstack([soft(a[..., k] * al[..., 0], px, n) for k in range(3)]); m = soft(al[..., 0], px, n)[..., None]; f = np.where((w < 0.02) & (m > 0.004), b / np.maximum(m, 1e-3), f); w = np.maximum(w, m)
    a[..., :3] = np.where(al > 0.6, a[..., :3], f); return a, normal(al[..., 0] * 0, 1), 0.96 - al[..., 0] * 0


RECIPES = dict(leaves=leaves, rock=rock, stone=stone, strata=strata, grass=grass, soil=soil, sand=sand, foam=foam, ripples=ripples, calm=calm, puff=puff, ring=ring)


def to_studio(files, sub=""):
    """copy files to where Studio on this computer can load them; False (and a clear line) when there is no Studio"""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "vfx", "scripts"))
    from vfxtex import _studio_texture_dirs
    dirs, setup = _studio_texture_dirs(), os.path.expanduser("~/.seer/setup.json")  # setup.json: written by the start skill's doctor.py
    if os.path.exists(setup): dirs.append(os.path.join(json.load(open(setup, encoding="utf8")).get("studio_content") or "", "textures"))
    dirs = {os.path.normcase(os.path.realpath(d)): d for d in dirs if os.path.isabs(d) and os.path.isdir(d)}.values()
    if not dirs: print("Studio not found, nothing copied: install Roblox Studio and open it once, then run ../../start/scripts/doctor.py"); return False
    for d in dirs:
        d = os.path.join(d, "vfxpreview", sub); os.makedirs(d, exist_ok=True)
        for f in files: shutil.copy(f, d)
    return True


def main():
    a = sys.argv[1:]
    if not a: raise SystemExit(__doc__)
    opt = lambda k, d: int(a[a.index(k) + 1]) if k in a else d; n, seed = opt("--size", 1024), opt("--seed", 1); out = a[0]; os.makedirs(out, exist_ok=True); names = [q for q in a[1:] if q in RECIPES] or list(RECIPES); sheet = Image.new("RGB", (330 * len(names), 660)); files = []
    for i, name in enumerate(names):
        c, nn, ro = RECIPES[name](n, np.random.default_rng(seed)); c = np.clip(c, 0, 255).astype(np.uint8); im = Image.fromarray(c); parts = {"c": im, "n": Image.fromarray((nn * 255).astype(np.uint8)), "r": Image.fromarray((np.clip(ro, 0, 1) * 255).astype(np.uint8))}
        for k, p in parts.items(): f = os.path.join(out, f"{name}_{k}.png"); p.save(f); files.append(f)
        q = c[..., :3].astype(int); seam = np.abs(q[0] - q[-1]).mean() / (np.abs(np.diff(q[: n // 2], axis=0)).mean() + 1e-6); print(f"{name}: mean {q.mean():.0f}, seam {seam:.2f} (about 1 is invisible)")
        t = im.convert("RGBA"); t = Image.alpha_composite(Image.new("RGBA", t.size, (24, 84, 116, 255)), t).convert("RGB"); two = Image.new("RGB", (2 * n, 2 * n)); [two.paste(t, (u * n, v * n)) for u in (0, 1) for v in (0, 1)]; sheet.paste(two.resize((328, 328), Image.LANCZOS), (i * 330, 0)); sheet.paste(t.crop((0, 0, 328, 328)), (i * 330, 330))
    sheet.save(os.path.join(out, "sheet.jpg"), quality=92)
    if "--studio" in a:
        if not to_studio(files, "ground"): sys.exit(1)
        print("rbxasset://textures/vfxpreview/ground/NAME_c.png")


if __name__ == "__main__": main()

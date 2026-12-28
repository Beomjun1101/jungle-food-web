"""Draws the leafy twigs that treetops are made of, at true size: one cell = 1.3 m of twig.
python3 tools/build_sprays.py        writes assets/trees/sprays.png
Rows: simple leaves / pinnate leaves / hand-shaped leaves / feathery leaves and flowers. The twig enters at the bottom middle."""
import os, math
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/trees/sprays.png")
CELL, SS = 512, 2
N = CELL * SS
rng = np.random.default_rng(11)


class Cell:
    def __init__(self):
        self.rgb = np.zeros((N, N, 3), np.float32)
        self.a = np.zeros((N, N), np.float32)

    def leaf(self, at, ang, L, W, col, light=1.0, tipw=0.55, veins=9, lobes=0, bent=0.0):
        """at: base in 0..1 (y up), ang: direction in radians, L, W: length and full width in cell units"""
        dx, dy = math.cos(ang), math.sin(ang)
        R = L * 1.1 + W
        x0, x1 = (np.clip([at[0] - R, at[0] + R], 0, 1) * N).astype(int)
        y0, y1 = (np.clip([at[1] - R, at[1] + R], 0, 1) * N).astype(int)
        if x1 - x0 < 2 or y1 - y0 < 2: return
        X, Y = np.meshgrid((np.arange(x0, x1) + .5) / N - at[0], (np.arange(y0, y1) + .5) / N - at[1])
        t = (X * dx + Y * dy) / L
        s = (-X * dy + Y * dx) - bent * L * t * t
        tt = np.clip(t, 0, 1)
        half = W * .5 * np.sin(np.pi * tt ** (tipw * 1.35)) ** .8 * (1 - .25 * tt)
        if lobes: half = half * (.72 + .28 * np.abs(np.cos(tt * np.pi * lobes)))
        half = np.maximum(half, 1e-6)
        u = s / half
        inside = (t > 0) & (t < 1) & (np.abs(u) < 1)
        if not inside.any(): return
        rib = np.exp(-(s / (W * .022 + .0009)) ** 2)
        vein = np.maximum(0, np.cos((tt * veins - np.abs(u) * .55) * 2 * np.pi)) ** 14 * (1 - np.abs(u) ** 3)
        fold = np.where(u > 0, 1.13, .86) * (1 - .22 * np.abs(u) ** 2.5)
        shade = light * fold * (.86 + .2 * tt) * (1 + .22 * vein)
        c = np.asarray(col, np.float32)[None, None] * shade[..., None]
        c = c * (1 - .55 * rib[..., None]) + np.array([.60, .68, .34]) * light * .55 * rib[..., None]
        # brown tip and edge on some leaves
        if rng.random() < .16: c = np.where(((tt > .86) | (np.abs(u) > .93))[..., None], np.array([.42, .30, .15]) * light, c)
        win = self.rgb[y0:y1, x0:x1]; aw = self.a[y0:y1, x0:x1]
        win[inside] = c[inside]; aw[inside] = 1

    def stem(self, p, q, w0, w1, col):
        p, q = np.asarray(p, float), np.asarray(q, float)
        n = max(2, int(np.hypot(*(q - p)) * N))
        for i in range(n):
            f = i / (n - 1); c = p + (q - p) * f; r = max(1.0, (w0 + (w1 - w0) * f) * N * .5)
            x0, x1, y0, y1 = int(c[0] * N - r), int(c[0] * N + r) + 1, int(c[1] * N - r), int(c[1] * N + r) + 1
            if x0 < 0 or y0 < 0 or x1 > N or y1 > N: continue
            sh = np.linspace(.7, 1.15, x1 - x0)[None, :, None]
            self.rgb[y0:y1, x0:x1] = np.asarray(col)[None, None] * sh; self.a[y0:y1, x0:x1] = 1


def green(v=1.0):
    h = rng.uniform(-1, 1)
    return np.array([.235 + .06 * h, .365 + .025 * h, .125 - .02 * h]) * v * rng.uniform(.82, 1.18)

BARK = (.33, .27, .18)

def twig(cell, n=9, sway=.10, side=.30, reach=.80):
    """A main twig with side twigs. Returns points along them: (place, direction, how far out)"""
    pts, p, a = [], np.array([.5, .005]), math.pi / 2
    step = reach / n
    for i in range(n):
        a += rng.normal(0, sway); a += (math.pi / 2 - a) * .3
        q = p + np.array([math.cos(a), math.sin(a)]) * step
        cell.stem(p, q, .013 * (1 - i / n) + .004, .013 * (1 - (i + 1) / n) + .004, BARK)
        pts.append((q.copy(), a, i / n))
        if side and 0 < i < n - 1:
            s = 1 if i % 2 else -1
            b = a + s * rng.uniform(.75, 1.05); r = q.copy(); L = side * rng.uniform(.7, 1.1) * (1 - .45 * i / n)
            m = 4
            for k in range(m):
                b += rng.normal(0, .08) - s * .05
                e = r + np.array([math.cos(b), math.sin(b)]) * L / m
                cell.stem(r, e, .006, .004, BARK); pts.append((e.copy(), b, .3 + k / m)); r = e
        p = q
    pts.append((p, a, 1.0))
    return pts

def simple(L, W, tip):
    c = Cell(); pts = twig(c)
    todo = []
    for i, (p, a, f) in enumerate(pts):
        for s in (-1, 1):
            todo.append((p, a + s * rng.uniform(.55, 1.05), L * rng.uniform(.7, 1.12), W * rng.uniform(.8, 1.1)))
    todo.append((pts[-1][0], pts[-1][1], L, W))
    paint(c, todo, tip); return c

def paint(c, todo, tip, **k):
    order = rng.permutation(len(todo))
    for j, i in enumerate(order):   # leaves behind get less light
        p, a, L, W = todo[i]
        c.leaf(p, a, L, W, green(), .62 + .46 * j / len(order), tip, bent=rng.uniform(-.12, .12), **k)

def pinnate(pairs, L, W, leaves=9):
    c = Cell(); pts = twig(c, 7, .1, 0, .60)
    todo = []
    for i, (p, a, f) in enumerate(pts):
        for s in ((-1, 1) if i else ()):
            b = a + s * rng.uniform(.65, 1.1); R = .36 * rng.uniform(.75, 1.1) * (1 - .25 * f); r = p
            for k in range(pairs):
                b -= s * .03; e = r + np.array([math.cos(b), math.sin(b)]) * R / pairs
                c.stem(r, e, .004, .003, (.36, .40, .19)); r = e
                g = math.sin((k + 1.4) / (pairs + 1.4) * math.pi) * .5 + .55
                for q in (-1, 1): todo.append((e, b + q * rng.uniform(.95, 1.2), L * g * rng.uniform(.9, 1.1), W * g))
            todo.append((r, b, L * .9, W * .9))
    todo.append((pts[-1][0], pts[-1][1], L, W)); paint(c, todo, .55, veins=7); return c

def hand(fingers, L, W, lobes=0, spread=2.1, heads=7):
    c = Cell(); pts = twig(c, 6, .08, .22, .68)
    pick = [pts[i] for i in sorted(rng.choice(len(pts), min(heads, len(pts)), replace=False))] + [pts[-1]]
    for h, (p, a, f) in enumerate(pick):
        b = a + rng.uniform(-.9, .9); e = p + np.array([math.cos(b), math.sin(b)]) * rng.uniform(.03, .08)
        e = np.clip(e, .12, .88); c.stem(p, e, .005, .004, (.36, .40, .19))
        light = .66 + .42 * h / len(pick); col = green()
        for k in rng.permutation(fingers):
            t = (k / (fingers - 1) - .5) * 2 * spread
            c.leaf(e, b + t, L * (1 - .28 * abs(t) / spread) * rng.uniform(.92, 1.06), W, col * rng.uniform(.93, 1.07), light, .62, 11, lobes)
    return c

def flowers():
    c = Cell(); pts = twig(c, 8, .1, .26)
    for p, a, f in [pts[i] for i in rng.permutation(len(pts))]:
        for k in range(rng.integers(3, 7)):
            e = p + rng.normal(0, .035, 2); light = rng.uniform(.68, 1.05)
            for m in range(5): c.leaf(e, m * math.tau / 5 + rng.uniform(0, .5), .036, .030, (.88, .84, .86), light, .7, 3)
            y, x = int(e[1] * N), int(e[0] * N); r = 5
            if r < x < N - r and r < y < N - r and c.a[y, x]: c.rgb[y - r:y + r, x - r:x + r] = (.80, .66, .30)
    return c

cells = [[simple(.155, .062, .55), simple(.125, .058, .60), simple(.185, .060, .50), simple(.105, .052, .62)],
         [pinnate(6, .115, .040), pinnate(8, .085, .030), pinnate(4, .15, .058), pinnate(5, .125, .046)],
         [hand(7, .17, .050), hand(9, .25, .075, 0, 2.6, 4), hand(6, .16, .058), hand(9, .23, .085, 0, 2.7, 4)],
         [pinnate(15, .040, .011), pinnate(18, .034, .009), flowers(), flowers()]]
im = np.zeros((4 * CELL, 4 * CELL, 4), np.float32)
for r, row in enumerate(cells):
    for q, c in enumerate(row):
        a = c.a.reshape(CELL, SS, CELL, SS).mean((1, 3))
        rgb = (c.rgb * c.a[..., None]).reshape(CELL, SS, CELL, SS, 3).mean((1, 3)) / np.maximum(a, 1e-4)[..., None]
        i = ndimage.distance_transform_edt(a < .3, return_distances=False, return_indices=True)
        rgb = rgb[tuple(i)]     # leaf colour runs on under the empty parts, so far leaves get no dark rim
        g = np.zeros_like(a); g[3:-3, 3:-3] = 1
        im[r * CELL:(r + 1) * CELL, q * CELL:(q + 1) * CELL] = np.dstack([rgb, a * g])[::-1]
        print(r, q, "covers %.0f%%" % (a.mean() * 100))
Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(OUT, optimize=True)

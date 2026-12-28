"""The app icon: an ocelot's eye in the dark forest. -> icon.png"""
import numpy as np, os
from PIL import Image
n = 1024; y, x = np.mgrid[0:n, 0:n] / n - .5; rng = np.random.default_rng(3)
r = np.hypot(x, y); a = np.arctan2(y, x)
sm = lambda e0, e1, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - e0) / (e1 - e0), 0, 1))
mix = lambda p, q, t: p * (1 - t[..., None]) + np.array(q) * t[..., None]
streak = sum(np.sin(a * k + p) * w for k, p, w in [(61, .3, .5), (97, 2., .3), (143, 4., .2)])
fur = np.sin(a * 190 + 9 * np.sin(r * 22)) * .5 + .5
img = np.ones((n, n, 3)) * np.array([.72, .48, .23]); img *= (.72 + .28 * fur)[..., None]
img = mix(img, [.93, .86, .72], sm(.0, .12, y - .22) * .8)
for cx, cy, s in [(-.40, -.36, .11), (.40, -.38, .12), (.0, -.44, .09), (-.44, .30, .10), (.45, .28, .10), (-.2, .46, .08), (.24, .47, .08)]:
    d = np.hypot((x - cx) * 1.1, y - cy) / s + .06 * np.sin(np.arctan2(y - cy, x - cx) * 3 + cx * 9)
    img = mix(img, [.07, .045, .03], sm(.55, .68, d) * (1 - sm(1., 1.14, d)))
lid = np.abs(y + .02 * np.cos(x * 6)) / (.27 * np.sqrt(np.clip(1 - (x / .43) ** 2, 1e-4, 1)))
lid = np.where(np.abs(x) < .43, lid, 9.)
img = mix(img, [.05, .03, .02], 1 - sm(1.1, 1.24, lid))
iris = np.stack([.80 - .5 * r + .10 * streak, .60 - .35 * r + .10 * streak, .12 + .05 * streak], -1)
eye = iris * (1.15 - 1.4 * np.clip(r - .12, 0, 1))[..., None]
eye = mix(eye, [.03, .025, .02], sm(.255, .30, r))
pup = np.hypot(x / .062, y / .215); eye = mix(eye, [.008, .010, .008], 1 - sm(.92, 1.04, pup))
eye *= (.55 + .45 * sm(-.27, -.05, y))[..., None]
g = np.exp(-(((x + .09) / .045) ** 2 + ((y + .11) / .055) ** 2)); eye = eye + g[..., None] * np.array([.9, 1., .92])
img = np.where((lid < 1.1)[..., None], eye, img)
q = np.maximum(np.abs(x), np.abs(y)); k = (np.abs(x / .41) ** 5 + np.abs(y / .41) ** 5) ** .2
alpha = 1 - sm(.99, 1.0, k)
Image.fromarray((np.dstack([np.clip(img, 0, 1), alpha]) * 255).astype('uint8')).save(os.path.join(os.path.dirname(__file__), '..', 'icon.png'))

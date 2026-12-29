# Birds, bats, snakes, fish, rays and dolphins. Loaded by build_animals.py.
def lerp(a, b, t): return a + (b - a) * t

def wing(b, sh, half, chord, sweep=.25, slot=0, bat=False, tip=.35, nc=22, nr=7):
    """Spread wing in three parts (upper arm, forearm, hand); the game folds it."""
    for s, sd in ((1, "r"), (-1, "l")):
        root = sh * V(s, 1, 1); J = [root, root + V(half * .24 * s, .0, chord * .10), root + V(half * .54 * s, 0, -chord * .06), root + V(half * s, 0, half * sweep)]
        n = "w" + sd; b.bone(n + "1", "chest", J[0]); b.bone(n + "2", n + "1", J[1]); b.bone(n + "3", n + "2", J[2])
        at = lambda t: (J[0] + (J[1] - J[0]) * t / .24 if t < .24 else J[1] + (J[2] - J[1]) * (t - .24) / .30 if t < .54 else J[2] + (J[3] - J[2]) * (t - .54) / .46)
        r = chord * .055
        b.cone(n + "1", J[0], J[1], r * 1.7, r * 1.1, k=r, fur=.6); b.cone(n + "2", J[1], J[2], r * 1.1, r * .8, k=r, fur=.5); b.cone(n + "3", J[2], lerp(J[2], J[3], .55), r * .8, r * .35, k=r, fur=.3)
        cols, bones = [], []
        for c in range(nc):
            t = c / (nc - 1); lead = at(t); w = chord * (lerp(1.0, .92, t / .54) if t < .54 else lerp(.92, tip, ((t - .54) / .46) ** 1.6))
            if bat: w *= 1 - .22 * abs(np.sin(t * np.pi * 4))
            elif t > .54: w *= 1 - slot * .5 * (c % 2)
            back = V(s * lerp(0, .55, max(0, t - .5) * 2), 0, 1); back /= np.linalg.norm(back)
            cols.append([lead + back * w * u + V(0, -chord * .10 * u * u, 0) for u in np.linspace(0, 1, nr)])
            bones.append((n + "1", n + "2", min(1, max(0, (t - .16) / .12))) if t < .40 else (n + "2", n + "3", min(1, max(0, (t - .48) / .12))))
        g = np.array(cols).transpose(1, 0, 2)
        if s < 0: g = g[:, ::-1]; bones = bones[::-1]
        sheet(b, g, bones, thick=chord * .004)

def bird(L=.30, r=.060, neck=.07, nr=.030, na=.7, head=.030, beak=.030, b0=.012, b1=.003, hook=.0, wide=.92, half=.34, chord=.15, tail=.15, tw=.06, forkd=0., leg=.09, lr=.006, toe=.030, eyer=.0050,
         slot=0., tip=.35, sweep=.25, crest=0., deep=1.05, bare=0., talon=0., beakflat=.8, casque=0., discs=0., ruff=0., detail=100):
    b = Body(); hp, ch = V(0, 0, L * .20), V(0, r * .25, -L * .16)
    b.bone("hips", None, hp); b.bone("chest", "hips", ch); nb = ch + V(0, r * .35, -r * .5); hd = nb + V(0, np.sin(na), -np.cos(na)) * neck
    b.bone("neck", "chest", nb); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -head * .3, -head * .5))
    b.ball("chest", ch + V(0, -r * .08, r * .3), (r * .95, r * deep, L * .30), k=r * .6); b.ball("hips", hp + V(0, r * .02, 0), (r * .74, r * .80, L * .26), k=r * .8)
    b.cone(("chest", "neck"), ch + V(0, r * .15, 0), lerp(nb, hd, .5), r * .72, nr * 1.05, k=r * .5, fur=1 - bare); b.cone(("neck", "head"), lerp(nb, hd, .3), hd, nr * 1.1, nr * .95, k=nr, fur=1 - bare, skin=bare)
    b.ball("head", hd + V(0, 0, -head * .15), (head * wide, head * .95, head * 1.18), k=head * .4, fur=.5 * (1 - bare), skin=bare)
    if discs:
        for s in (1, -1): b.ball("head", hd + V(s * head * .45, head * .05, -head * .75), (head * .62, head * .72, head * .28), k=head * .25, fur=.6)
    bb = hd + V(0, -head * .12, -head * .95); n = 4; p = bb
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; q = bb + V(0, -hook * beak * t1 ** 2, -beak * t1)
        b.cone("head", p, q, lerp(b0, b1, t0 ** 1.3), lerp(b0, b1, t1 ** 1.3), k=b1 * .5, skin=2, fur=0, flat=beakflat); p = q
    b.cone("jaw", bb + V(0, -b0 * .75, 0), bb + V(0, -b0 * .55, -beak * (.62 if hook > .3 else .92)), b0 * .55, b1 * .7, k=b1 * .3, skin=2, fur=0, flat=beakflat)
    if casque: b.ball("head", bb + V(0, b0 * 1.1, -beak * .1), (b0 * .5, casque, b0 * 1.2), k=b0 * .3, skin=2, fur=0)
    side = hd + V(0, head * .22, -head * .42); lo, hi = 0., head * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .40, 0, 0) + (V(-head * .25, 0, -head * .25) if discs else 0), eyer)
    if crest:
        for i in range(9):
            a = -.3 + i * .16; g = [[hd + V(0, head * .8 * np.cos(a * .8), head * (a * .9 - .2)) + V(x * head * .12, np.cos(a) * crest * head * u, np.sin(a) * crest * head * u) for x in (-1, 0, 1)] for u in np.linspace(0, 1, 4)]
            sheet(b, g, ["head"] * 3, dark=.6)
    if ruff:                                                            # a fan of nape feathers around the back of the head: second colour, mark colour at the rims
        m = 13; c = m * 4 + 1; g, dk = [], []; o = hd + V(0, -head * .10, head * .35)
        for u in np.linspace(0, 1, 9):
            row = []
            for i in range(c):
                a = lerp(-2.0, 2.0, i / (c - 1)); e = abs(((i / 4) % 1) - .5) * 2         # e: 1 between two feathers, 0 in the middle of one
                d = V(np.sin(a), np.cos(a), .55 + .15 * u) / 1.2; row.append(o + d * head * (.45 + ruff * u * (1 - .16 * e ** 3) * (1 - .10 * abs(a))))
                rim = max(np.clip((u - .72) / .13, 0, 1), .8 * (e > .9) * (u > .35)); dk.append(rim)
            g.append(row)
        sheet(b, g, ["head"] * c, thick=head * .02)
        for x in b.extra[-2:]: x[4][:, 0] = .7; x[4][:, 1] = dk
    wing(b, ch + V(r * .72, r * .45, -r * .1), half, chord, sweep, slot, tip=tip)
    tb = hp + V(0, r * .25, L * .20); b.bone("tail0", "hips", tb)
    g = []
    for u in np.linspace(0, 1, 7):
        row = []
        for x in np.linspace(-1, 1, 13):
            le = tail * (1 - forkd * (1 - abs(x)) * .6) * (1 - .12 * abs(x)); row.append(tb + V(x * tw * lerp(.35, 1, u), -.10 * tail * u * u + .10 * tw * (1 - x * x) , le * u))
        g.append(row)
    sheet(b, g, ["tail0"] * 13, thick=tw * .01)
    for s, sd in ((1, "r"), (-1, "l")):
        n = "h" + sd; A = hp + V(r * .45 * s, -r * .30, -r * .2); B = A + V(0, -leg * .38, -leg * .16); C = B + V(0, -leg * .28, leg * .30); D = C + V(0, -leg * .46, -leg * .06)
        for i, (q, pa) in enumerate(zip((A, B, C, D), ("hips", n + "1", n + "2", n + "3"))): b.bone(n + str(i + 1), pa, q)
        b.cone(n + "1", A, B, r * .42, lr * 1.9, k=r * .3); b.cone(n + "2", B, C, lr * 1.9, lr, k=lr, fur=.5); b.cone(n + "3", C, D, lr, lr * .9, k=lr * .5, skin=2, fur=0)
        for a in (-.5, 0, .5, 3.14):
            T = D + V(np.sin(a) * toe * s, -lr * .3, -np.cos(a) * toe * (1 if a < 3 else .7)); b.cone(n + "4", D, T, lr * .75, lr * .5, k=lr * .3, skin=2, fur=0); spike(b, n + "4", T, V(0, -max(talon, lr) * .9, -max(talon, lr) * .8), max(talon * .28, lr * .4), dark=.8)
    return b, detail

def pipe(b, bones, pts, rads, mat=.5, dark=0., low=.3, n=7):
    """A tube with its own paint: one bone name, or one per point."""
    tube(b, [bones] * len(pts) if isinstance(bones, str) else bones, pts, rads, mat, n); b.extra[-1][4][:, 0] = low; b.extra[-1][4][:, 1] = dark

def fine_legs(b, lr, toe, mat=.5):
    """Bare thin shins and toes, in place of the soft ones, which break up when they are this thin."""
    thin = [s + str(i) for s in ("hr", "hl") for i in (2, 3, 4)]
    b.prims = [q for q in b.prims if q["bone"] not in thin]; b.extra = [e for e in b.extra if not (isinstance(e[0], str) and e[0] in thin)]
    for s, n in ((1, "hr"), (-1, "hl")):
        A, B, C, D = (b.pos(n + i) for i in "1234")
        pipe(b, [n + "1", n + "2", n + "2", (n + "2", n + "3", .5), n + "3", n + "4"], [lerp(A, B, .7), B, lerp(B, C, .8), C, lerp(C, D, .2), D], [lr * 1.7, lr * 1.6, lr * 1.15, lr * 1.4, lr, lr], mat)
        for a in (-.5, 0, .5, 3.14):
            t = V(np.sin(a) * s, 0, -np.cos(a)) * toe * (1 if a < 3 else .7); up = V(0, lr, 0)
            pipe(b, n + "4", [D, D + t * .45 + up * .3, D + t * .85, D + t - up * .5], [lr * .95, lr * .75, lr * .6, lr * .15], mat)

def fine_bill(b, head, beak, r, curve=0., lower=.5):
    b.prims = [q for q in b.prims if not (q["skin"] == 2 and q["bone"] in ("head", "jaw"))]
    p = b.pos("head") + V(0, -head * .12, -head * .5); L = beak + head * .45; T = (0, .25, .5, .75, .93, 1.)
    line = lambda y, l: [p + V(0, y * (1 - .6 * t) - curve * beak * t * t, -l * t) for t in T]
    pipe(b, "head", line(r * .25, L), [r * (1 - .72 * t) for t in T[:5]] + [r * .10], .5)
    pipe(b, "jaw", line(-r * .45, L * .97), [r * .8 * (1 - .75 * t) for t in T[:5]] + [r * .08], lower)

def ramp(x, a, c): t = np.clip((x - a) / (c - a), 0, 1); return t * t * (3 - 2 * t)

def of_wing(e): return not isinstance(e[0], str) and str(e[0][0]).startswith(("w", "('w"))
def of_tail(e): return not isinstance(e[0], str) and e[0][0] == "tail0"

def hummingbird():
    """Zones: skin = the shining throat, second = tail, mark = wings and tail tips."""
    h = .0068; b, _ = bird(L=.044, r=.0084, neck=.0125, nr=.0062, na=.6, head=h, beak=.021, b0=.0010, b1=.0004, half=.064, chord=.020, tail=.032, tw=.012, forkd=.55, leg=.011, lr=.0005, toe=.005, eyer=.0014, tip=.25, sweep=.35)
    fine_legs(b, .00042, .0045); fine_bill(b, h, .021, .00105, .05); hd = b.pos("head")
    for e in b.extra:
        if of_wing(e): e[4][:, 0] = .5; e[4][:, 1] = 1
        elif of_tail(e): e[4][:, 0] = np.where(e[4][:, 0] > .99, .95, .72)
    def tint(v, nm, c, w):
        d = (v - hd) / h
        throat = ramp(d[:, 1] + d[:, 2] * .55, .10, -.25) * ramp(d[:, 1] - d[:, 2] * .3, -3.2, -2.5) * ramp(nm[:, 2], .35, 0)
        c[:, 2] = np.where(w("hr1", "hl1") > .5, 0, throat * .25); return c
    b.tint = tint; return b, 100

def heron():
    """The agami heron: a dagger of a bill, a very long bent neck and short legs. Skin = lores and legs, mark = the pale plumes and throat line."""
    h, nr = .021, .0125; b, _ = bird(L=.235, r=.042, neck=.270, nr=nr, na=1.05, head=h, wide=.80, beak=.140, b0=.0070, b1=.0010, half=.33, chord=.16, tail=.10, tw=.036, leg=.175, lr=.004, toe=.055, eyer=.0042)
    fine_legs(b, .0038, .058, .25); fine_bill(b, h, .140, .0072, 0, .25)
    b.prims = [q for q in b.prims if q["bone"] not in (("chest", "neck"), ("neck", "head"))]
    ch, nb, hd = b.pos("chest"), b.pos("neck"), b.pos("head"); ax = (hd - nb) / np.linalg.norm(hd - nb); side = V(0, ax[2], -ax[1])       # side points up and back
    at = lambda t: lerp(nb, hd, t) + side * -.030 * np.sin(2 * np.pi * t) * min(1, (1 - t) * 3, t * 3 + .2); N = 12
    rad = lambda t: lerp(.030, nr, ramp(t, 0, .38)) * lerp(1, .92, t)
    b.cone("chest", ch + V(0, .004, .010), at(0), .036, rad(0), k=.030)
    for i in range(N): b.cone(("neck", "head") if i == N - 1 else "neck", at(i / N), at((i + 1) / N), rad(i / N), rad((i + 1) / N), k=.006)
    for i in range(8):                                                  # long loose plumes of the nape
        x = (i - 3.5) / 3.5; L = .085 + .03 * np.cos(i * 2.4); p = hd + V(x * h * .45, h * .62, h * .55)
        pipe(b, "head", [p, p + V(x * .004, .004, L * .3), p + V(x * .009, -.006, L * .62), p + V(x * .012, -.030, L * .95)], [.0016, .0015, .0011, .0003], .75, 1., .5, 5)
    for e in b.extra:
        if of_wing(e) or of_tail(e): e[4][:, 0] *= .78
    def tint(v, nm, c, w):
        t = np.clip((v - nb) @ ax / np.linalg.norm(hd - nb), -.5, 1.2); d = (v - hd) / h; neck = np.maximum(w("neck"), w("head"))
        c[:, 0] = np.maximum(c[:, 0], neck * .95); c[:, 0] *= 1 - ramp(d[:, 1], .15, .45) * ramp(t, .9, .97)           # dark crown
        line = ramp(np.abs(v[:, 0]), lerp(.016, .0065, ramp(t, 0, .4)), lerp(.009, .0030, ramp(t, 0, .4))) * ramp(nm[:, 2], -.25, -.55) * ramp(t, -.12, .02) * ramp(d[:, 2], -.9, -.6)
        c[:, 1] = line * neck; c[:, 2] = .25 * ramp(d[:, 2], -.55, -.80) * ramp(d[:, 1], -.75, -.45) * ramp(d[:, 1], .50, .25) * w("head"); return c
    b.tint = tint; return b, 150

def hoatzin():
    """Skin = the bare blue face, second = crest and flight feathers, mark = pale streaks and the broad tip of the tail."""
    h = .025; b, _ = bird(L=.230, r=.054, neck=.155, nr=.022, na=1.0, head=h, beak=.022, b0=.011, b1=.004, hook=.25, half=.38, chord=.21, tail=.29, tw=.080, leg=.110, lr=.0075, toe=.045, eyer=.0050); hd = b.pos("head")
    for i in range(13):                                                 # loose spiky crest, spread a little to both sides
        a = -.45 + i * .125; x = (i % 3 - 1) * .16; d = V(x, np.cos(a), np.sin(a)); f = V(0, -np.sin(a), np.cos(a)); L = h * (2.5 - .5 * abs(i - 5) / 6); root = hd + V(x * h * 1.2, h * .74 * np.cos(a * .8), h * (a * .8 - .15))
        o = f * .8 + V(.6 if i % 2 else -.6, 0, 0)
        sheet(b, [[root + d * L * u + f * L * .18 * u * u + o * y * h * .15 * (1.05 - u) for y in (-1, 0, 1)] for u in np.linspace(0, 1, 5)], ["head"] * 3, thick=h * .012); b.extra[-1][4][:, 0] = b.extra[-2][4][:, 0] = .74
    for e in b.extra:
        if of_wing(e): e[4][:, 0] *= .85
        elif of_tail(e):                                                # dark to four fifths, then the pale tip with a clear edge
            p = e[1].reshape(7, 13, 3); lo, hi = p[4].copy(), p[5].copy(); p[4], p[5] = lerp(lo, hi, .80), lerp(lo, hi, .95); e[4][:, 0] = np.repeat([0, 0, 0, 0, 0, 1, 1], 13)
    def tint(v, nm, c, w):
        d = (v - hd) / h; face = ramp(np.linalg.norm((d - V(0, .10, -.75)) * V(0, 1, .85), axis=1), .78, .55) * w("head"); leg = w("hr1", "hl1", "hr2", "hl2", "hr3", "hl3", "hr4", "hl4") > .5
        c[:, 2] = np.where(leg, np.where(c[:, 2] > .16, .5, 0), np.maximum(c[:, 2], face * .25))        # no blue ring where feathers end on the leg
        c[:, 0] = np.where(leg, .3, c[:, 0] * (1 - .55 * w("hips"))); return c                             # buff breast, dark belly
    b.tint = tint; return b, 130

def ape_head(b, k, drop, eyer, snout):
    """A monkey's head in place of the general one: a flat bare face, both eyes looking forward, a short muzzle (snout, in skulls)."""
    b.prims = [q for q in b.prims if q["bone"] not in ("head", "jaw")]; b.extra = [e for e in b.extra if e[0] != "head"]
    hd = b.pos("head"); f = V(0, -np.sin(drop), -np.cos(drop)); up = V(0, np.cos(drop), -np.sin(drop)); at = lambda x, u, z: hd + V(x * k, 0, 0) + up * u * k + f * z * k
    b.ball("head", at(0, .06, .28), (k * .94, k * .92, k * 1.04), k=k * .5, fur=.6)
    for s in (1, -1): b.ball("head", at(s * .52, -.34, .55), k * .52, k=k * .4, fur=.7)
    b.ball("head", at(0, -.05, .98), (k * .66, k * .56, k * .40), k=k * .25, fur=.2)
    b.ball("head", at(0, -.36, 1.12), (k * .44, k * .30, k * snout), k=k * .22, fur=0)
    b.ball("jaw", at(0, -.68, 1.02), (k * .42, k * .22, k * snout), k=k * .12, fur=0)
    def front(x, u):                                                    # the skin of the face, coming from the front
        lo, hi = .5, 3.
        for _ in range(24):
            m = (lo + hi) / 2
            if field(at(x, u, m)[None], b.prims)[0] < 0: lo = m
            else: hi = m
        return at(x, u, lo)
    eye(b, front(.31, .08) - f * eyer * .35, eyer)
    for e, s in zip(b.extra[-2:], (1, -1)):
        look = V(s * .22, 0, -1); e[4][:, 0] = np.clip((e[2] @ look) / np.linalg.norm(look) * .5 + .5, 0, 1)
    for s in (1, -1): vs, ns, fs = ball_mesh(front(s * .15, -.24) - f * k * .035, V(.09, .07, .06) * k, 6); b.extra.append(("head", vs, ns, fs, np.tile([0, 0, 1, 0], (len(vs), 1))))      # nostrils, wide apart

def ape_zones(b, skull, drop, saddle, tail_pale):
    """Bare face; R (the belly colour) also covers head, arms and legs, so that the back stands out like a saddle."""
    hd = b.pos("head"); f = V(0, -np.sin(drop), -np.cos(drop)); up = V(0, np.cos(drop), -np.sin(drop)); tails = [n for n, _, _ in b.bones if n.startswith("tail")]
    limbs = [s + str(i) for s in ("fr", "fl", "hr", "hl") for i in (2, 3, 4)]
    def tint(v, nm, c, w):
        d = (v - hd) / skull; q = np.stack([d[:, 0] / .60, (d @ up + .28) / .66], 1); face = ramp(np.linalg.norm(q, axis=1), 1.10, .90) * ramp(d @ f, .60, .80) * (w("head", "jaw") > .4)
        c[:, 0] = np.maximum(c[:, 0], np.clip(w("head", "jaw", "ear_r", "ear_l", *limbs) + .75 * w("fr1", "fl1", "neck") + .45 * w("hr1", "hl1"), 0, 1) * saddle)
        t = sum(w(n) * i for i, n in enumerate(tails)) / (len(tails) - 1); on = w(*tails) > .5
        c[:, 0] = np.where(on, 1 - tail_pale * ramp(t, .35, .65), c[:, 0]); c[:, 1] = np.where(on, 0, c[:, 1])
        c[:, 2] = np.maximum(c[:, 2], face * .25); c[:, 3] *= 1 - face; return c
    b.tint = tint

def howler():
    k = .056; b, d = monk(L=.34, sh=.33, hh=.32, cr=.092, br=.074, neck=.085, np_=.62, nr=.054, skull=k, wide=.95, snout=.034, s0=.036, s1=.026, tail=.56, t0=.021, t1=.014, jowl=1.05, leg=.030, arm=.030, paw=.014, pawl=.062, eyer=.0070, eyef=.80, eyeh=.16, ear=(.016, .020, .5), fur=1.3)
    ape_head(b, k, .10, .0068, .72); hd = b.pos("head"); b.ball("jaw", hd + V(0, -k * 1.02, -k * .62), (k * .74, k * .86, k * .72), k=k * .35); b.ball("neck", hd + V(0, -k * 1.05, k * .15), (k * .74, k * .80, k * .80), k=k * .5)       # the beard over the huge voice box
    ape_zones(b, k, .10, 1., 1.); return b, 128

def woolly():
    k = .060; b, d = monk(L=.32, sh=.31, hh=.31, cr=.090, br=.090, deep=1.2, neck=.075, np_=.70, nr=.052, skull=k, wide=1.0, snout=.016, s0=.032, s1=.025, tail=.58, t0=.025, t1=.016, jowl=.80, leg=.032, arm=.030, paw=.014, pawl=.060, eyer=.0074, eyef=.80, eyeh=.14, ear=(.014, .017, .5), fur=1.2)
    ape_head(b, k, .10, .0072, .42); ape_zones(b, k, .10, .95, .3); return b, 124

def iguana():
    """Crest highest on the nape. The bone "flap" carries the throat fan and cheek shields of the green iguana.
    They are built twenty times too small, hidden in the throat; only a coat with parts=flap:20 shows them."""
    k = .0215; b, d = liz(cr=.033, br=.035, deep=1.25, sh=.08, hh=.08, neck=.045, np_=.38, nr=.0225, skull=k, wide=.86, snout=.027, s0=.0185, s1=.0125, drop=.16, tail=.48, t0=.020, t1=.002, tailflat=.8, leg=.0115, arm=.0100, paw=.0060, pawl=.026, claws=.007, jowl=1.05, eyer=.0036)
    hd, nb, ch, hp = b.pos("head"), b.pos("neck"), b.pos("chest"), b.pos("hips"); tail = [b.pos("tail%d" % i) for i in range(5)]
    path = [(hd + V(0, 0, k * .3), "neck"), (nb, "neck"), (ch, "chest"), (lerp(ch, hp, .5), "spine"), (hp, "hips")] + [(p, "tail%d" % i) for i, p in enumerate(tail)]
    N = 44
    for i in range(N):
        t = i / (N - 1) * (len(path) - 1); j = min(int(t), len(path) - 2); p = lerp(path[j][0], path[j + 1][0], t - j); bone = path[j][1] if t - j < .5 else path[j + 1][1]
        lo, hi = 0., .08                                                # walk up to the skin
        for _ in range(20):
            m = (lo + hi) / 2
            if field((p + V(0, m, 0))[None], b.prims)[0] < 0: lo = m
            else: hi = m
        H = .0185 * (ramp(i, -3, 3) * (1 - .62 * ramp(i, 7, 24)) * (1 - .75 * ramp(i, 24, N))); spike(b, bone, p + V(0, lo - .0015, 0), V(0, H, H * .55), H * .20 + .0006, dark=0.)
    b.bone("flap", "head", hd + V(0, -k * .5, 0))
    g = []                                                              # the fan hangs from chin to breast
    for u in np.linspace(0, 1, 7): g.append([lerp(hd + V(0, -k * .45, -k * 1.5), nb + V(0, -.020, -.006), x) + V(0, -.040 * u * np.sin(np.pi * min(1, x * .80 + .12)) ** .8, -.004 * u) for x in np.linspace(0, 1, 13)])
    sheet(b, g, ["flap"] * 13, mat=0., thick=.0009); b.extra[-1][4][:, 0] = b.extra[-2][4][:, 0] = .8
    for s in (1, -1):
        c = hd + V(0, -k * .42, -k * .30); lo, hi = 0., k * 2
        for _ in range(24):
            m = (lo + hi) / 2
            if field((c + V(m * s, 0, 0))[None], b.prims)[0] < 0: lo = m
            else: hi = m
        vs, ns, fs = ball_mesh(c + V((lo - .0004) * s, 0, 0), V(.0024, .0076, .0076)); b.extra.append(("flap", vs, ns, fs, np.tile([.5, 0, .25, 0], (len(vs), 1))))
    root = b.pos("flap")
    for e in b.extra:
        if (e[0] if isinstance(e[0], str) else e[0][0]) == "flap": e[1][:] = root + (e[1] - root) / 20
    return b, 190

def bat(L=.075, r=.017, head=.0125, snout=.008, ear=(.007, .014), leaf=.006, half=.21, chord=.085, eyer=.0016, detail=100):
    b = Body(); hp, ch = V(0, 0, L * .28), V(0, 0, -L * .18); hd = V(0, r * .5, -L * .60)
    b.bone("hips", None, hp); b.bone("chest", "hips", ch); b.bone("neck", "chest", lerp(ch, hd, .5)); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -head * .4, -head * .5))
    b.cone(("chest", "hips"), ch, hp, r, r * .72, k=r); b.cone(("chest", "neck"), ch, hd, r * .85, head * .8, k=r * .6); b.ball("head", hd, (head * .95, head * .9, head * 1.1), k=head * .4, fur=.7)
    b.cone("head", hd + V(0, -head * .2, -head * .6), hd + V(0, -head * .3, -head * .6 - snout), head * .55, head * .38, k=head * .3, fur=.2, dark=.4)
    for s in (1, -1):
        d = V(.55 * s, 1, -.1); d /= np.linalg.norm(d); b.ball("head", hd + V(head * .55 * s, head * .6, 0) + d * ear[1] * .45, (ear[0] * .7, ear[1] * .6, ear[0] * .28), k=head * .15, fur=0, skin=1, rot=rot("z", -.45 * s))
    if leaf: spike(b, "head", hd + V(0, 0, -head * .6 - snout), V(0, leaf, -leaf * .1), leaf * .35, mat=.25)
    eye(b, hd + V(head * .72, head * .15, -head * .62), eyer); wing(b, ch + V(r * .8, r * .4, -r * .3), half, chord, .12, bat=True, tip=.12)
    for s, sd in ((1, "r"), (-1, "l")):
        n = "h" + sd; A = hp + V(r * .5 * s, -r * .2, 0); q = [A, A + V(.006 * s, -.004, .008), A + V(.008 * s, -.006, .018), A + V(.008 * s, -.006, .024)]
        for i in range(4): b.bone(n + str(i + 1), "hips" if i == 0 else n + str(i), q[i])
        b.cone(n + "1", q[0], q[1], .003, .002, k=.003); b.cone(n + "2", q[1], q[2], .002, .0014, k=.001); b.cone(n + "4", q[2], q[3], .0016, .0012, k=.001)
    return b, detail

def snake(L=1.2, r=.017, head=.020, hw=1.0, neck=.62, tail=.12, n=26, eyer=.0030, blunt=1., detail=420, flat=1., eyeh=.22):
    b = Body(); z = lambda t: -L / 2 + L * t
    R = lambda t: r * (lerp(neck, 1, min(1, t / .18)) if t < .18 else 1) * (1 if t < 1 - tail * 2 else max(.10, ((1 - t) / (tail * 2)) ** .75))
    for i in range(n): b.bone("s%d" % i, None if i == 0 else "s%d" % (i - 1), V(0, R(i / n), z((i + .0) / n)))
    b.bone("head", "s0", V(0, r * .7, z(0))); b.bone("jaw", "head", V(0, r * .5, z(0) - head * .4))
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n; b.cone(("s%d" % i, "s%d" % min(n - 1, i + 1)), V(0, R(t0), z(t0)), V(0, R(t1), z(t1)), R(t0), R(t1), k=r * .15, fur=0, flat=flat)
    c = V(0, r * .72, z(0) - head * .9)
    b.ball("head", c, (head * hw, head * .58, head * 1.35), k=head * .4, fur=0); b.ball("head", c + V(0, -head * .06, -head * .95), (head * .60 * hw, head * .42, head * .75 * blunt), k=head * .4, fur=0)
    side = c + V(0, head * eyeh, -head * .70); lo, hi = 0., head * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .45, 0, 0), eyer); return b, detail

def fish(L=.20, d=.050, w=.022, head=.32, snout=.35, jaw=0., tail=.05, th=.07, fork=.4, dorsal=(.35, .70, .035), anal=(.55, .78, .025), pect=.035, eyer=.0060, ped=.30, barb=0, adipose=0, fluke=False, detail=120, beak=0., eyeh=.25, belly=.5, full=1.15, pelv=0., lips=0., soft=.10, broad=0.):
    b = Body(); z = lambda t: -L / 2 + L * t
    names = ["head", "hips", "tail0", "tail1", "tail2"]; b.bone("hips", None, V(0, 0, z(.38))); b.bone("chest", "hips", V(0, 0, z(.30))); b.bone("head", "chest", V(0, 0, z(.22))); b.bone("jaw", "head", V(0, -d * .2, z(.10)))
    for i, t in enumerate((.52, .68, .84)): b.bone("tail%d" % i, "hips" if i == 0 else "tail%d" % (i - 1), V(0, 0, z(t)))
    H = lambda t: d * .5 * (np.sin(np.pi * min(1, (t / head)) * .5) ** (.35 + snout) if t < head else lerp(1, ped, ((t - head) / (1 - head)) ** full))
    N = 16; seg = ["head"] * 4 + ["hips"] * 4 + ["tail0"] * 3 + ["tail1"] * 3 + ["tail2"] * 2
    for i in range(N):
        t0, t1 = i / N, (i + 1) / N; h0, h1 = max(H(t0), d * .05), H(t1); y = lambda t: (belly - .5) * -d * .3 * np.sin(np.pi * t)
        b.cone((seg[i], seg[min(N - 1, i + 1)]), V(0, y(t0), z(t0)), V(0, y(t1), z(t1)), h0, h1, k=d * soft, fur=0, flat=w / d)
    if broad:                                                           # electric eel: a low, wide head and a lower jaw that reaches past the upper one
        b.ball("head", V(0, d * .06, z(.038)), (w * .5 * broad, d * .25, L * .036), k=d * .16, fur=0); b.ball("jaw", V(0, -d * .15, z(.034)), (w * .47 * broad, d * .15, L * .038), k=d * .03, fur=0)
    if jaw: b.ball("jaw", V(0, -d * .18, z(.07)), (w * .42, d * .16, L * .09), k=d * .05, fur=0)
    if beak: b.cone("head", V(0, -d * .05, z(.05)), V(0, -d * .12, z(0) - beak), d * .13, d * .06, k=d * .08, fur=0); b.cone("jaw", V(0, -d * .17, z(.06)), V(0, -d * .20, z(0) - beak * .95), d * .10, d * .05, k=d * .02, fur=0); b.ball("head", V(0, d * .20, z(.13)), (w * .42, d * .30, L * .07), k=d * .2, fur=0)
    if lips: b.ball("head", V(0, -d * .07, z(.012)), (w * .30, max(d * .022, L * .009), L * lips), k=d * .02, skin=1, fur=0)   # a dark line where the mouth closes
    side = V(0, d * .5 * eyeh, z(head * .42)); lo, hi = 0., w * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .62, 0, 0), eyer)
    bn = lambda t: "hips" if t < .52 else "tail0" if t < .68 else "tail1" if t < .84 else "tail2"
    if broad:                                                           # a fin along the whole tail bends exactly as the body does, or a gap opens between them
        def bn(t): i = min(N - 1, int(t * N)); f = t * N - i; return (seg[i], seg[min(N - 1, i + 1)], f * f * (3 - 2 * f))
    def fin(a, e, h, up):
        ts = np.linspace(a, e, 14); g = [[V(0, up * (H(t) * (.75 if broad else .92) + h * u * (min(1, .15 + (t - a) * 9) if broad else 1) * np.sin(np.pi * min(1, .25 + .75 * (1 - (t - a) / (e - a))) * .55) ), z(t) + h * u * .5) for t in ts] for u in np.linspace(0, 1, 5)]
        sheet(b, g, [bn(t) for t in ts], thick=w * .01)
    if dorsal: fin(*dorsal, 1)
    if anal: fin(*anal, -1)
    if pelv:   # the pair of fins under the belly
        for s in (1, -1): sheet(b, [[V(s * (w * .14 + pelv * u * .28), -H(.42 + x * .07) * .90 - (belly - .5) * d * .3 - pelv * u * .72, z(.42 + x * .07) + pelv * u * (.62 + .25 * (1 - x))) for x in (0, .33, .67, 1)] for u in np.linspace(0, 1, 5)], ["hips"] * 4, thick=w * .01)
    if adipose: fin(.80, .88, adipose, 1)
    g = []
    for u in np.linspace(0, 1, 6):
        row = []
        for x in np.linspace(-1, 1, 15):
            o = x * lerp(d * ped * .45, th * .5, u); zz = z(.985) + tail * u * (1 - fork * (1 - abs(x) ** 1.3)); row.append(V(o, 0, zz) if fluke else V(0, o, zz))
        g.append(row)
    sheet(b, g, ["tail2"] * 15, thick=w * .01)
    root = .28 if broad else .42
    for s, sd in ((1, "r"), (-1, "l")):
        b.bone("w%s1" % sd, "chest", V(w * root * s, -d * .18, z(head * .95)))
        g = [[V(w * root * s + pect * u * .75 * s, -d * .18 - pect * u * .35, z(head * .95) + pect * (u * .75 + x * .42 * (.4 + .6 * np.sin(np.pi * min(1, u * .8 + .1))))) for x in np.linspace(-.5, .5, 6)] for u in np.linspace(0, 1, 6)]
        sheet(b, g, ["w%s1" % sd] * 6, thick=w * .01)
        for i in range(barb):
            p = V(w * .25 * s, -d * .05 * (i + 1), z(.02)); dr = V(s * (.7 - .3 * i), -.35 - .2 * i, .25 + .5 * i); spike(b, "head", p, dr * L * .16, d * .018, mat=.25, dark=.3)
    return b, detail

def outward(b):
    """Turns the faces of all sheets and tubes the way their normals look, so that light falls on the side that is seen."""
    for i in range(len(b.extra)):
        bn, v, n, f, col = b.extra[i]; t = v[f]
        if (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * n[f].mean(1)).sum() < 0: b.extra[i] = (bn, v, n, f[:, ::-1], col)

def tube(b, bones, pts, radii, mat=.25, n=7):
    """A thin round limb through some points; bones = one name (or a shared pair) per point."""
    pts = np.array(pts, float); d = np.gradient(pts, axis=0); vs, ns, bn, fs = [], [], [], []
    for i, p in enumerate(pts):
        w = d[i] / np.linalg.norm(d[i]); x = np.cross(w, V(.1, 1, .2)); x /= np.linalg.norm(x); y = np.cross(w, x)
        for j in range(n): o = x * np.cos(j * 2 * np.pi / n) + y * np.sin(j * 2 * np.pi / n); vs.append(p + o * radii[i]); ns.append(o); bn.append(bones[i])
    for i in range(len(pts) - 1):
        for j in range(n): q, r = i * n + j, i * n + (j + 1) % n; fs += [[q, q + n, r], [r, q + n, r + n]]
    for at, w, turn in ((0, pts[0] - pts[1], 1), (len(pts) - 1, pts[-1] - pts[-2], -1)):      # round both ends off
        w = w / np.linalg.norm(w); c = len(vs); vs.append(pts[at] + w * radii[at] * .8); ns.append(w); bn.append(bones[at])
        for j in range(n): fs.append([c, at * n + j, at * n + (j + 1) % n][::turn])
    b.extra.append((bn, np.array(vs), np.array(ns), np.array(fs), np.tile([.4, 0, mat, 0], (len(vs), 1))))

def small_bat(L=.075, r=.0165, head=.0112, half=.21, chord=.082, eyer=.0016, detail=92):
    """A bat with a fine body, and wings of skin held by an arm and three fingers. The ears and the leaf on the nose have
    bones of their own, so that a coat can make them smaller or leave the leaf out (ears=, leaf=)."""
    b = Body(); hp, ch = V(0, 0, L * .28), V(0, 0, -L * .18); hd = V(0, r * .45, -L * .60)
    b.bone("hips", None, hp); b.bone("chest", "hips", ch); b.bone("neck", "chest", lerp(ch, hd, .5)); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -head * .4, -head * .5))
    b.cone(("chest", "hips"), ch, hp, r, r * .70, k=r); b.cone(("chest", "neck"), ch, hd, r * .85, head * .85, k=r * .6)
    b.ball("head", hd, (head * .95, head * .92, head * 1.08), k=head * .4, fur=.7)
    n0 = hd + V(0, -head * .22, -head * .6); n1 = n0 + V(0, -head * .06, -head * .72)
    b.cone("head", n0, n1, head * .58, head * .40, k=head * .35, fur=.25)
    b.cone("jaw", n0 + V(0, -head * .38, 0), n1 + V(0, -head * .34, head * .12), head * .36, head * .22, k=head * .08, fur=.2)
    nose = n1 + V(0, head * .10, -head * .30); b.ball("head", nose, (head * .30, head * .22, head * .16), k=head * .10, skin=1, fur=0)
    for s, sd in ((1, "r"), (-1, "l")):
        base = hd + V(head * .62 * s, head * .55, head * .05); d = V(.42 * s, 1, .05); d /= np.linalg.norm(d); R = rot("z", -.40 * s) @ rot("y", -.45 * s)
        b.bone("ear_" + sd, "head", base)
        b.ball("ear_" + sd, base + d * .0052, (.0052, .0085, .0021), k=.0018, fur=0, skin=1, rot=R); b.ball("ear_" + sd, base + d * .0066 + R @ V(0, 0, -.0019), (.0036, .0062, .0017), k=.0008, rot=R, sub=True)
    # the leaf: a small upright spear of skin
    b.bone("leaf", "head", nose + V(0, 0, head * .1)); lf = nose + V(0, head * .06, 0)
    sheet(b, [[lf + V(x * .0024 * (np.sin(np.pi * (.22 + .78 * u)) ** .8 + .02), .0074 * u, .0012 * u - .0006 * (1 - x * x)) for x in np.linspace(-1, 1, 7)] for u in np.linspace(0, 1, 9)], ["leaf"] * 7, mat=.25, thick=.0003)
    # the eye sits in the skin of the head
    side = hd + V(0, head * .12, -head * .66); lo, hi = 0., head * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .30, 0, 0), eyer)
    for s, sd in ((1, "r"), (-1, "l")):
        root = ch + V(r * .62 * s, r * .4, -r * .3); n = "w" + sd
        P = lambda x, z: root + V(s * x * half, -.05 * z * chord + .10 * chord * np.sin(np.pi * np.clip(z, 0, 1)) * np.sin(np.pi * np.clip(x, 0, 1)), z * chord)      # a place on the skin of the wing
        J = [P(0, 0), P(.24, .10), P(.54, -.12)]
        for i in range(3): b.bone(n + str(i + 1), "chest" if i == 0 else n + str(i), J[i])
        share = lambda x: ("chest", n + "1", np.clip(x / .07, 0, 1)) if x < .12 else (n + "1", n + "2", np.clip((x - .17) / .12, 0, 1)) if x < .40 else (n + "2", n + "3", np.clip((x - .48) / .10, 0, 1))
        # trailing edge: from the ankle to the tips of the fifth, fourth and third finger, hollow between them
        tips = [(0., .62), (.60, .98), (.82, .78), (1., .22)]
        def trail(x):
            for (x0, z0), (x1, z1) in zip(tips, tips[1:]):
                if x <= x1 + 1e-9: t = (x - x0) / (x1 - x0); return lerp(z0, z1, t) - .16 * np.sin(np.pi * t) * (1 if x0 else 1.1)
        lead = lambda x: -.12 * np.sin(np.pi * .5 * min(1, x / .54)) if x < .54 else lerp(-.12, .22, ((x - .54) / .46) ** 1.7)
        xs = np.unique(np.concatenate([np.linspace(0, .60, 15), np.linspace(.60, .82, 7), np.linspace(.82, 1, 7)]))
        g = np.array([[P(x, lerp(lead(x), trail(x), u)) for x in xs] for u in np.linspace(0, 1, 8)]); bn = [share(x) for x in xs]
        xx = np.tile(xs, 8)
        if s < 0: g = g[:, ::-1]; bn = bn[::-1]; xx = np.tile(xs[::-1], 8)
        sheet(b, g, bn, thick=chord * .003)
        for e in b.extra[-2:]: e[4][:, 0] = .72 + .22 * np.clip((xx - .90) / .08, 0, 1)      # one colour all over, only the tips may differ
        a = r * .20
        tube(b, [share(x) for x in (0, .12, .24)], [J[0], lerp(J[0], J[1], .5), J[1]], [a * 1.5, a * 1.15, a]); tube(b, [share(x) for x in (.24, .39, .54)], [J[1], lerp(J[1], J[2], .5), J[2]], [a, a * .85, a * .7])
        for x1, z1 in tips[1:]:
            pts, bo = [], []
            for t in np.linspace(0, 1, 7):
                x = lerp(.54, x1, t); z = lead(x) if x1 == 1. else lerp(-.12, z1, t); pts.append(P(x, z)); bo.append(share(x))
            tube(b, bo, pts, np.linspace(a * .55, a * .16, 7), n=5)
        tube(b, [n + "2"] * 3, [J[2], J[2] + V(.002 * s, -.001, -.006), J[2] + V(.003 * s, -.004, -.011)], [a * .5, a * .4, a * .15], n=5)      # the thumb
        n = "h" + sd; A = hp + V(r * .45 * s, -r * .25, 0); q = [A, A + V(.007 * s, -.004, .006), A + V(.007 * s, -.012, .012), A + V(.007 * s, -.014, .013)]
        for i in range(4): b.bone(n + str(i + 1), "hips" if i == 0 else n + str(i), q[i])
        b.cone(n + "1", q[0], q[1], .0036, .0024, k=.004, fur=.6); b.cone(n + "2", q[1], q[2], .0023, .0015, k=.001, fur=.3)
        for i in range(-1, 2): b.cone(n + "4", q[3], q[3] + V(i * .0022, -.0010, -.0052), .0012, .0008, k=.001, fur=0, skin=1)
    outward(b); return b, detail

def bonytongue(up=1., eyeat=(.07, .5), mouth=((.012, .0), (.10, -.5)), lip=.03, chin=0., pelv=(.4, .05), **k):
    """Arapaima and arowana: a fish with a flat back up to the mouth. up = how far the mouth is lifted to the line of the back (0..1);
    eyeat and mouth = places on the head (part of the length, height from -1 belly to 1 back); chin = length of two barbels."""
    b, detail = fish(**k); L, d, w, head = k["L"], k["d"], k["w"], k["head"]; z = lambda t: -L / 2 + L * t
    ring = sorted([(q["a"][2], q["ra"]) for q in b.prims if q["t"] == "c"] + [(z(1), b.prims[15]["rb"])])
    H = lambda zz: np.interp(zz, [q[0] for q in ring], [q[1] for q in ring])
    lift = lambda zz: up * (d * .5 - H(zz)) if zz < z(head) else 0.
    for q in b.prims:
        for e in ("a", "b", "c"):
            if e in q: q[e] = q[e] + V(0, lift(q[e][2]), 0)
    def skin(t, y, out=0.):      # a place on the side of the head
        p = V(0, lift(z(t)) + y * H(z(t)), z(t)); lo, hi = 0., w * 2
        for _ in range(24):
            m = (lo + hi) / 2
            if field((p + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
            else: hi = m
        return p + V(lo + out, 0, 0)
    b.extra = b.extra[2:]; eye(b, skin(*eyeat, -k["eyer"] * .55), k["eyer"])
    (t0, y0), (t1, y1) = mouth
    for s in (1, -1):
        rows = [[skin(lerp(t0, t1, u), lerp(y0, y1, u ** .8) + o * lip * (1.2 - u), d * .004) * V(s, 1, 1) for u in (np.linspace(0, 1, 12) if s > 0 else np.linspace(1, 0, 12))] for o in (1, -1)]
        sheet(b, rows, ["head"] * 12, mat=.25, thick=d * .001)
        if chin: p = V(w * .10 * s, lift(z(.01)) - H(z(.01)) * .5, z(.012)); tube(b, ["head"] * 6, [p + V(s * .22 * u, .10 * u - .28 * u * u, -u) * chin for u in np.linspace(0, 1, 6)], np.linspace(d * .022, d * .007, 6), n=5)
        t, h = pelv; y = -H(z(t)) * .86
        g = [[V(s * (w * .16 + h * u * .30), y - h * u * .42, z(t) + h * (u * .85 + x * .34 * np.sin(np.pi * min(1, .2 + u * .7)))) for x in np.linspace(-.5, .5, 6)] for u in np.linspace(0, 1, 6)]
        sheet(b, g, ["hips" if t < .52 else "tail0"] * 6, thick=w * .01)
    outward(b); return b, detail

def angel(L=.075, d=.070, w=.0110):
    """Angelfish: a flat disc with a pointed face, tall swept-back sails above and below, and two long threads."""
    b, detail = fish(L=L, d=d, w=w, eyer=.0042, dorsal=None, anal=None, pect=.018, tail=.027, th=.040, fork=.15, head=.48, snout=.65, ped=.24)
    z = lambda t: -L / 2 + L * t; bn = lambda t: "hips" if t < .52 else "tail0" if t < .68 else "tail1" if t < .84 else "tail2"
    ts = np.linspace(0, 1, 18)
    for up in (1, -1):
        a, e, tip = .44, .95, V(0, up * d * 1.28, z(1.18))
        edge = lambda t: d * .5 * (1 if t < .48 else lerp(1, .24, ((t - .48) / .52) ** 1.15)) * .86
        root = [V(0, up * edge(a + (e - a) * x), z(a + (e - a) * x)) for x in ts]
        out = [lerp(root[0] + V(0, up * .004, 0), tip, (x / .55) ** .9) if x < .55 else lerp(tip, root[-1] + V(0, up * .005, .006), ((x - .55) / .45) ** .45) for x in ts]
        g = [[lerp(root[j], out[j], u) for j in range(18)] for u in np.linspace(0, 1, 7)]
        dark = [[.95 * np.exp(-((x - .56) / .12) ** 2) for x in ts] for _ in range(7)]          # the broad band runs on into both sails
        sheet(b, g, [bn(a + (e - a) * x) for x in ts], dark=dark, thick=w * .01)
    for s in (1, -1):
        p0 = V(s * w * .16, -d * .45, z(.40)); g = []
        for u in np.linspace(0, 1, 9): c = p0 + V(s * .003 * u, -d * .78 * u, .030 * u * u); g.append([c + V(0, 0, x * lerp(.0030, .0004, u)) for x in (-1, 0, 1)])
        sheet(b, g, ["hips"] * 3, thick=w * .012)
    return b, detail

def raptor(brow=.17, tuft=1.35, **k):
    """An eagle: a bony ridge that shades the eye, legs and toes that a coat can paint feathered or bare, and a crest in two parts:
    the bone "topknot" carries the middle feathers, "crest" those at the sides, so that parts= can make a double, a pointed or a short crest."""
    b, detail = bird(**k); hd, head = b.pos("head"), k["head"]
    for q in b.prims:
        if q["bone"] in ("hr3", "hl3", "hr4", "hl4"): q["skin"], q["fur"] = 0, .2
    for s in (1, -1): b.cone("head", hd + V(s * head * .50, head * .50, -head * .98), hd + V(s * head * .80, head * .50, -head * .05), head * brow, head * brow * .8, k=head * .15, fur=.5)
    for n in ("topknot", "crest"): b.bone(n, "head", hd + V(0, head * .55, head * .30))
    for x, a, l in ((0, .75, 1.), (-.18, 1.05, .8), (.18, 1.05, .8), (-.42, .85, .9), (.42, .85, .9), (-.62, .55, .8), (.62, .55, .8)):
        d = V(x * .6, np.sin(a), np.cos(a)); d /= np.linalg.norm(d); w = np.cross(d, V(1, 0, 0)) + V((.45 if abs(x) < .3 else 1.3) * (1 if x >= 0 else -1), 0, 0); w /= np.linalg.norm(w)
        root = hd + V(x * head * .8, head * (.62 - abs(x) * .22), head * .33)
        g = [[root + d * tuft * head * l * u + V(0, 0, tuft * head * .22 * u * u) + w * y * head * .30 * (.55 + .9 * u) * np.sqrt(max(.02, 1 - u ** 3)) for y in np.linspace(-1, 1, 5)] for u in np.linspace(0, 1, 7)]
        sheet(b, g, ["topknot" if abs(x) < .3 else "crest"] * 5, dark=.75, thick=head * .006)
    return b, detail

def disc(L=.140, d=.122, w=.030, front=.45, rear=.80, ped=.036, tail=.030, th=.046, fork=.0, eyer=.0068, eyet=.19, eyeh=.06, jaw=0, pect=.030, pelvic=.034, adipose=None, streamer=0., detail=84,
         dorsal=((.24, .004, .002), (.34, .010, .004), (.55, .015, .007), (.76, .022, .014), (.90, .022, .020), (.965, .010, .010)), anal=((.44, .004, .002), (.52, .011, .004), (.66, .016, .008), (.80, .022, .014), (.90, .022, .020), (.965, .010, .010))):
    """A deep fish as flat as a plate, its outline drawn slice by slice. Fins are lists of (place along the body, height, how far they sweep back).
    streamer = length of the long first fin rays above and below; they hang on bones of that name, so parts=streamer:0 leaves them out."""
    b = Body(); z = lambda t: -L / 2 + L * t
    b.bone("hips", None, V(0, 0, z(.38))); b.bone("chest", "hips", V(0, 0, z(.30))); b.bone("head", "chest", V(0, 0, z(.22))); b.bone("jaw", "head", V(0, -d * .08, z(.10)))
    for i, t in enumerate((.52, .68, .84)): b.bone("tail%d" % i, "hips" if i == 0 else "tail%d" % (i - 1), V(0, 0, z(t)))
    top = .48                                                           # the deepest place
    def H(t): return max(ped * .5 * min(1, t / .1), d * .5 * (np.sin(np.pi * .5 * min(1, t / top)) ** front if t < top else max(0, np.cos(np.pi * .5 * (t - top) / (1.0 - top))) ** rear))
    fb = lambda t: ("hips", "tail0", max(0, (t - .40) / .20)) if t < .60 else ("tail0", "tail1", (t - .60) / .16) if t < .76 else ("tail1", "tail2", min(1, (t - .76) / .14))
    N = 34                                                              # upright slices, each a thin lens
    for i in range(N):
        t = .008 + (i + .5) / N * .985; h = H(t); q = fb(t); bone = "head" if t < .24 else q[0] if q[2] < .5 else q[1]
        b.ball(bone, V(0, 0, z(t)), (max(w * .5 * (h / (d * .5)) ** .75, ped * .16), h, L / N * 1.7), k=L * .022, fur=0)
    if jaw: b.cone("jaw", V(0, -d * .10, z(.10)), V(0, -d * .035, z(-.012)), d * .055, d * .035, k=d * .04, fur=0, flat=.7)
    side = V(0, d * eyeh, z(eyet)); lo, hi = 0., w * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .62, 0, 0), eyer)
    def fin(pts, up, ray=0.):
        q = np.array(pts); ts = np.linspace(q[0, 0], q[-1, 0], 25); hs, sw = np.interp(ts, q[:, 0], q[:, 1]), np.interp(ts, q[:, 0], q[:, 2])
        g = [[V(0, up * (H(t) * .93 + h * u), z(t) + s * u ** 1.4) for t, h, s in zip(ts, hs, sw)] for u in np.linspace(0, 1, 7)]
        sheet(b, g, [fb(t) for t in ts], thick=w * .01)
        if not ray: return
        c = max(0, int(np.argmax(hs)) - 2); edge = g[-1][c:c + 5]; mid = (edge[0] + edge[-1]) / 2; n = b.bone("streamer_" + ("up" if up > 0 else "down"), "hips" if ts[0] < .5 else "tail0", mid)
        r = [[mid + (e - mid) * (1 - u * .93) + V(0, up * ray * .66 * u * (1 - .25 * u), ray * .78 * u ** 1.25) for e in edge] for u in np.linspace(0, 1, 10)]
        sheet(b, r, [n] * 5, thick=w * .01)
        for k in (-2, -1): b.extra[k] = ([fb(t) for t in ts[c:c + 5]] + b.extra[k][0][5:],) + b.extra[k][1:]      # the first row stays on the fin
    fin(dorsal, 1, streamer); fin(anal, -1, streamer * .85)
    if adipose: fin(adipose, 1)
    g = []
    for u in np.linspace(0, 1, 7):
        g.append([V(0, x * lerp(ped * .42, th * .5, u ** .8), z(.965) + (tail + L * .035) * u * (1 - fork * (1 - abs(x) ** 1.3)) - tail * .22 * (1 - fork) * u * x ** 4) for x in np.linspace(-1, 1, 15)])
    sheet(b, g, ["tail2"] * 15, thick=w * .01)
    for s, sd in ((1, "r"), (-1, "l")):
        A = V(w * .40 * s, -d * .06, z(.36)); b.bone("w%s1" % sd, "chest", A)
        sheet(b, [[A + V(pect * u * .60 * s, pect * x * .55 * (.35 + .65 * np.sin(np.pi * min(1, u * .8 + .1))) - pect * u * .12, pect * u * .80) for x in np.linspace(-1, 1, 7)] for u in np.linspace(0, 1, 6)], ["w%s1" % sd] * 7, thick=w * .01)
        P = V(w * .16 * s, -H(.40) * .94, z(.40)); sheet(b, [[P + V(pelvic * .12 * u * s, -pelvic * (.62 * u - .10 * x), pelvic * (.75 * u + .22 * x * (1 - u * .85))) for x in np.linspace(0, 1, 4)] for u in np.linspace(0, 1, 6)], ["hips"] * 4, thick=w * .01)
    return b, detail

def ray(L=.40, w=.38, h=.045, tail=.42, detail=130):
    b = Body(); b.bone("hips", None, V(0, 0, 0)); b.bone("chest", "hips", V(0, 0, -L * .15)); b.bone("head", "chest", V(0, h * .3, -L * .2)); b.bone("jaw", "head", V(0, 0, -L * .3))
    for s, sd in ((1, "r"), (-1, "l")): b.bone("w%s1" % sd, "hips", V(w * .20 * s, 0, 0)); b.bone("w%s2" % sd, "w%s1" % sd, V(w * .36 * s, 0, 0))
    b.ball("hips", V(0, 0, 0), (w * .30, h, L * .50), k=.04, fur=0)
    for s, sd in ((1, "r"), (-1, "l")): b.ball("w%s1" % sd, V(w * .24 * s, -h * .2, 0), (w * .20, h * .5, L * .42), k=.05, fur=0); b.ball("w%s2" % sd, V(w * .38 * s, -h * .25, 0), (w * .13, h * .28, L * .32), k=.05, fur=0); b.ball("head", V(w * .10 * s, h * .85, -L * .20), h * .42, k=.02, fur=0)
    eye(b, V(w * .125, h * 1.02, -L * .22), h * .26); p = V(0, 0, L * .42); pr = "hips"
    for i in range(5): q = p + V(0, 0, tail / 5); bn = b.bone("tail%d" % i, pr, p); b.cone(bn, p, q, lerp(h * .42, h * .06, i / 5), lerp(h * .42, h * .06, (i + 1) / 5), k=.01, fur=0); p, pr = q, bn
    spike(b, "tail2", V(0, h * .1, L * .42 + tail * .45), V(0, h * .3, .05), h * .06, dark=.2); return b, detail

def manatee(L=2.20, d=.60, w=.66, detail=130):
    """A barrel with a small head, a square drooping muzzle, two long flippers and one round flat tail."""
    b = Body(); z = lambda t: -L / 2 + L * t
    b.bone("hips", None, V(0, 0, z(.42))); b.bone("chest", "hips", V(0, 0, z(.32))); b.bone("head", "chest", V(0, 0, z(.20))); b.bone("jaw", "head", V(0, -d * .20, z(.10)))
    for i, t in enumerate((.56, .70, .82)): b.bone("tail%d" % i, "hips" if i == 0 else "tail%d" % (i - 1), V(0, 0, z(t)))
    T = [0.06, .13, .20, .28, .37, .47, .57, .67, .76, .84]; H = [.17, .24, .285, .39, .475, .50, .465, .37, .25, .15]
    seg = ["head", "head", "chest", "hips", "hips", "tail0", "tail0", "tail1", "tail2"]
    for i in range(9): b.cone((seg[i], seg[min(8, i + 1)]), V(0, 0, z(T[i])), V(0, 0, z(T[i + 1])), d * H[i], d * H[i + 1], k=d * .10, fur=0, flat=w / d)
    b.ball("head", V(0, -d * .10, z(.045)), (w * .155, d * .150, L * .040), k=d * .09, fur=0)               # the muzzle hangs down over the plants
    for s in (1, -1): b.ball("head", V(w * .085 * s, -d * .165, z(.038)), (w * .085, d * .105, L * .030), k=d * .05, fur=0, dark=.15)
    b.ball("jaw", V(0, -d * .205, z(.085)), (w * .11, d * .06, L * .040), k=d * .05, fur=0)
    for s in (1, -1): b.ball("head", V(w * .055 * s, d * .005, z(.018)), (w * .020, d * .016, L * .006), k=d * .01, fur=0, dark=.75)      # nostrils
    side = V(0, d * .10, z(.105)); lo, hi = 0., w
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - .0080 * .62, 0, 0), .0080)
    g = []                                                              # the tail: a round paddle
    for u in np.linspace(0, 1, 10):
        half = lerp(d * .15, w * .42, np.sin(np.pi * min(1, u * .5 / .62)) ** .8) if u < .62 else w * .42 * np.sqrt(max(0, 1 - ((u - .62) / .385) ** 2))
        g.append([V(x * half, d * .05 * (1 - abs(x)) * (1 - u), z(.80) + L * .20 * u) for x in np.linspace(-1, 1, 15)])
    sheet(b, g, ["tail2"] * 15, thick=d * .035)
    b.cone("tail2", V(0, 0, z(.82)), V(0, 0, z(.95)), d * .13, d * .03, k=d * .06, fur=0, flat=1.5)
    for s, sd in ((1, "r"), (-1, "l")):
        n = "w%s1" % sd; A = V(w * .33 * s, -d * .22, z(.27)); B = A + V(.10 * s, -.13, .10); C = B + V(.03 * s, -.10, .17)
        b.bone(n, "chest", A); b.cone(n, A, B, d * .105, d * .095, k=d * .06, fur=0, flat=.55); b.cone(n, B, C, d * .095, d * .055, k=d * .04, fur=0, flat=.45)
    return b, detail

def on_skin(b, p, d, far):
    """Walks from p, inside the body, along d until the skin is found."""
    p, d = np.array(p, float), np.array(d, float); lo, hi = 0., far
    for _ in range(24):
        m = (lo + hi) / 2
        if field((p + d * m)[None], b.prims)[0] < 0: lo = m
        else: hi = m
    return p + d * lo

def hermit():
    """Closed curved bill, and two long middle tail feathers on their own bone."""
    h, r, beak, lr = .0074, .0100, .036, .0006
    b, _ = bird(L=.048, r=r, neck=.012, nr=.0068, na=.6, head=h, beak=beak, b0=.0014, b1=.0005, half=.062, chord=.020, tail=.030, tw=.0105, forkd=-.7, leg=.010, lr=lr, toe=.005, eyer=.0013, tip=.25, sweep=.35)
    b.crisp = .003; hd, tb = b.pos("head"), b.pos("tail0")
    thin = ("hr2", "hl2", "hr3", "hl3", "hr4", "hl4")
    b.prims = [q for q in b.prims if q["skin"] != 2 and q["bone"] not in thin]
    b.extra = [e for e in b.extra if not (isinstance(e[0], str) and e[0] in thin)]
    t = np.linspace(0, 1, 12); z0 = hd + V(0, -h * .12, -h * .80); arc = lambda low, long: [z0 + V(0, -low - .20 * beak * u * u, -beak * long * u) for u in t]
    tube(b, ["head"] * 12, arc(0, 1), .0013 * (1 - t) + .00045 * t, .5, 8); tube(b, ["jaw"] * 12, arc(.0009, .97), .0010 * (1 - t) + .00030 * t, .25, 8)
    for s, sd in ((1, "r"), (-1, "l")):
        n = "h" + sd; B, C, D = (b.pos(n + i) for i in "234"); tube(b, [n + "2"] * 2, [B, C], [lr * 1.5, lr], .5); tube(b, [n + "3"] * 2, [C, D], [lr, lr], .5)
        for a in (-.5, 0, .5, 3.14): tube(b, [n + "4"] * 3, [D, D + V(np.sin(a), -.1, -np.cos(a)) * .0045, D + V(np.sin(a) * .0055, -.0016, -np.cos(a) * .0055)], [lr, lr * .8, lr * .2], .5)
    b.bone("tail1", "tail0", tb); g = [[tb + V(x * (.0022 - .0012 * u), .0009 - .0055 * u * u, .054 * u) for x in (-1, -.5, 0, .5, 1)] for u in np.linspace(0, 1, 10)]
    sheet(b, g, ["tail1"] * 5, thick=.0001)
    return b, 125

def guan():
    """Long neck and tail, a hanging red throat, red legs and a short bushy crest."""
    h = .025; b, d = bird(L=.27, r=.066, neck=.155, nr=.022, na=1.0, head=h, beak=.025, b0=.0085, b1=.003, hook=.30, half=.38, chord=.21, tail=.36, tw=.080, forkd=-.25, leg=.170, lr=.0075, toe=.050, eyer=.0050)
    b.crisp = .003; hd = b.pos("head")
    b.ball("head", hd + h * V(0, -1.15, -.30), h * V(.30, .85, .55), k=h * .25, skin=1, fur=0)
    b.ball("head", hd + h * V(0, .55, .55), h * V(.55, .50, .95), k=h * .4, fur=.8)
    for q in b.prims:
        if q["bone"] in ("hr3", "hl3", "hr4", "hl4"): q["skin"] = 1
    return b, d

def hatchet(L=.045, d=.027, w=.0085):
    """A straight back over a deep thin keel, long wing-like side fins set high."""
    b = Body(); z = lambda t: -L / 2 + L * t; T = np.linspace(0, 1, 21); b.crisp = .003
    top = np.interp(T, [0, .08, .20, .40, .62, .80, 1], [.0, .06, .10, .12, .11, .07, .02]); low = np.interp(T, [0, .05, .12, .22, .34, .44, .54, .64, .74, .86, 1], [-.07, -.18, -.38, -.62, -.82, -.88, -.80, -.60, -.38, -.20, -.13])
    b.bone("hips", None, V(0, 0, z(.38))); b.bone("chest", "hips", V(0, 0, z(.30))); b.bone("head", "chest", V(0, 0, z(.22))); b.bone("jaw", "head", V(0, -d * .1, z(.08)))
    for i, t in enumerate((.56, .70, .84)): b.bone("tail%d" % i, "hips" if i == 0 else "tail%d" % (i - 1), V(0, 0, z(t)))
    bn = lambda t: "head" if t < .22 else "hips" if t < .54 else "tail0" if t < .69 else "tail1" if t < .84 else "tail2"
    P = [V(0, (a + c) * d / 2, z(t)) for a, c, t in zip(top, low, T)]; R = (top - low) * d / 2
    for i in range(20): b.cone((bn(T[i]), bn(T[i + 1])), P[i], P[i + 1], R[i], R[i + 1], k=d * .06, fur=0, flat=w / d)
    b.cone("hips", V(0, -d * .10, z(.16)), V(0, -d * .06, z(.80)), w * .50, w * .22, k=d * .10, fur=0)      # thicker along the spine than at the keel
    b.low = lambda v, _: np.clip(.62 - (v[:, 1] - d * .005) / (d * .16), 0, 1)
    eye(b, on_skin(b, V(0, -d * .10, z(.13)), V(1, 0, 0), w) - V(.0024 * .60, 0, 0), .0024)
    def fin(a, e, tall, up, lean):
        ts = np.linspace(a, e, 12); root = [on_skin(b, V(0, (np.interp(t, T, top) + np.interp(t, T, low)) * d / 2, z(t)), V(0, up, 0), d) for t in ts]
        sheet(b, [[r + V(0, up * (tall * u * (1 - .75 * i / 11) - .0006), tall * u * lean) for i, r in enumerate(root)] for u in np.linspace(0, 1, 5)], [bn(t) for t in ts], thick=w * .01)
    fin(.63, .76, .0065, 1, .7); fin(.58, .95, .0045, -1, .5)
    g = [[V(0, x * lerp(d * .07, .0085, u) - d * .05, z(.975) + .0125 * u * (1 - .5 * (1 - abs(x) ** 1.2))) for x in np.linspace(-1, 1, 15)] for u in np.linspace(0, 1, 6)]
    sheet(b, g, ["tail2"] * 15, thick=w * .01)
    for s, sd in ((1, "r"), (-1, "l")):
        A = (on_skin(b, V(0, -d * .20, z(.32)), V(1, 0, 0), w) - V(.0006, 0, 0)) * V(s, 1, 1); b.bone("w%s1" % sd, "chest", A)
        g = [[A + V(s * .0125 * u, .0075 * u + .0030 * u * u, .0165 * u + .0060 * x * (1 - .85 * u ** 1.5) + .003 * u * u) for x in np.linspace(-.5, .5, 6)] for u in np.linspace(0, 1, 9)]
        sheet(b, g, ["w%s1" % sd] * 6, thick=w * .008)
    return b, 100

def anteater():
    """A long tube of a head, strong forearms and a tail like a hanging plume."""
    b, d = rod(L=.52, sh=.41, hh=.37, cr=.105, br=.105, deep=1.25, neck=.18, np_=.05, nr=.072, skull=.050, wide=.8, snout=.330, s0=.040, s1=.019, drop=.22, ear=(.014, .018, .5), tail=.68, t0=.070, t1=.050, tlift=-.30, tcurl=.02, tailflat=.45, leg=.045, arm=.052, paw=.032, claws=.045, eyer=.0060, digits=3, footdark=.2, whisk=0)
    b.cone(("chest", "hips"), V(0, .505, -.20), V(0, .470, .24), .030, .034, k=.05, flat=.6)       # the mane along the back
    for i in range(6):
        p = b.pos("tail%d" % i); q = b.pos("tail%d" % (i + 1)) if i < 5 else p + (p - b.pos("tail4")); m = (p + q) / 2; deep = [.125, .160, .175, .165, .130, .075][i]
        b.ball("tail%d" % i, V(0, max(m[1] - .05, deep * .92 + .03), m[2] + .02), (.036, deep, .105), k=.07)
    return b, d

def gecko(broad=False):
    """The slim day gecko with thin toes; or the heavy night one with a wide head, toe pads and a turnip tail."""
    if broad: b, _ = liz(cr=.029, br=.029, deep=.75, neck=.028, nr=.022, skull=.0245, wide=1.12, snout=.022, s0=.020, s1=.012, jowl=1.05, tail=.20, t0=.013, t1=.004, leg=.0105, arm=.0095, paw=.0095, pawl=.012, claws=0, eyer=.0066)
    else: b, _ = liz(cr=.0205, br=.0205, deep=.95, neck=.026, nr=.0155, skull=.0165, snout=.021, s0=.0135, s1=.0070, tail=.25, t0=.0125, t1=.0028, leg=.0070, arm=.0062, paw=.0055, pawl=.010, claws=0, eyer=.0050)
    b.crisp = .003; feet = ("fr4", "fl4", "hr4", "hl4"); seen = set(); keep = []
    for q in b.prims:                               # the short toes of the common body go, the palm stays
        if q["bone"] in feet and q["t"] == "e":
            if q["bone"] in seen: continue
            seen.add(q["bone"])
        keep.append(q)
    b.prims = keep; long, thin, pad = (.019, .0036, .0062) if broad else (.021, .0028, .0030)
    for n in feet:
        c = next(q["c"] for q in b.prims if q["bone"] == n and q["t"] == "e"); s = 1 if n[1] == "r" else -1
        for i in range(5):
            a = (-.75 + i * .55) * s; T = V(c[0] + np.sin(a) * long, .0036, c[2] - np.cos(a) * long * (.8 if i in (0, 4) else 1.))
            b.cone(n, V(c[0], .0055, c[2]), T, thin * 1.15, thin, k=.002, fur=0); b.ball(n, T, (pad, .0034, pad), k=.002, fur=0)
    if broad:       # the fat tail
        p, q = b.pos("tail1"), b.pos("tail2"); b.cone(("tail0", "tail1"), p, q, .021, .023, k=.014, fur=0, flat=1.15); b.cone(("tail2", "tail3"), q, b.pos("tail3"), .023, .013, k=.012, fur=0, flat=1.15)
    return b, 165

SHAPES.update({
    "manatee": lambda: manatee(),
    "songbird": lambda: bird(L=.085, r=.021, neck=.018, nr=.013, head=.0125, beak=.014, b0=.0035, b1=.0008, half=.115, chord=.055, tail=.055, tw=.018, leg=.038, lr=.0012, toe=.013, eyer=.0024),
    "manakin": lambda: bird(L=.060, r=.018, neck=.012, nr=.012, head=.012, beak=.008, b0=.0036, b1=.0010, half=.090, chord=.045, tail=.026, tw=.013, leg=.026, lr=.0010, toe=.010, eyer=.0024),
    "antpitta": lambda: bird(L=.072, r=.031, neck=.016, nr=.021, na=.9, head=.0185, beak=.019, b0=.0042, b1=.0010, half=.072, chord=.055, tail=.018, tw=.012, leg=.072, lr=.0022, toe=.018, eyer=.0038, detail=95),
    "hummingbird": lambda: hummingbird(),
    "hermit": lambda: hermit(),
    "topaz": lambda: bird(L=.055, r=.0130, neck=.013, nr=.0085, na=.6, head=.0085, beak=.022, b0=.0015, b1=.0005, half=.078, chord=.024, tail=.110, tw=.010, forkd=1.2, leg=.010, lr=.0007, toe=.006, eyer=.0018, tip=.25, sweep=.35),
    "macaw": lambda: bird(L=.26, r=.064, neck=.055, nr=.045, na=.8, head=.044, beak=.046, b0=.027, b1=.004, hook=.85, half=.52, chord=.17, tail=.48, tw=.034, forkd=-.9, leg=.085, lr=.009, toe=.032, eyer=.0050, talon=.012),
    "parrot": lambda: bird(L=.17, r=.052, neck=.030, nr=.038, na=.85, head=.034, beak=.028, b0=.019, b1=.003, hook=.85, half=.33, chord=.13, tail=.105, tw=.036, leg=.060, lr=.007, toe=.024, eyer=.0045, talon=.008),
    "parakeet": lambda: bird(L=.095, r=.026, neck=.018, nr=.019, na=.85, head=.0185, beak=.014, b0=.0100, b1=.0016, hook=.85, half=.185, chord=.065, tail=.075, tw=.016, forkd=-.6, leg=.032, lr=.0035, toe=.013, eyer=.0028, talon=.005),
    "fan_parrot": lambda: bird(L=.17, r=.037, neck=.030, nr=.028, na=.85, head=.029, beak=.024, b0=.016, b1=.003, hook=.85, half=.30, chord=.12, tail=.165, tw=.036, leg=.050, lr=.0068, toe=.022, eyer=.0046, ruff=1.45, detail=125),
    "toucan": lambda: bird(L=.21, r=.054, neck=.060, nr=.036, na=.75, head=.036, beak=.165, b0=.030, b1=.010, hook=.16, half=.33, chord=.15, tail=.16, tw=.040, leg=.085, lr=.007, toe=.032, eyer=.0052, beakflat=.55),
    "aracari": lambda: bird(L=.16, r=.036, neck=.045, nr=.025, na=.75, head=.026, beak=.095, b0=.0175, b1=.0055, hook=.16, half=.24, chord=.11, tail=.150, tw=.026, forkd=-.6, leg=.060, lr=.005, toe=.024, eyer=.0042, beakflat=.60),
    "hoatzin": lambda: hoatzin(),
    "curassow": lambda: bird(L=.36, r=.092, neck=.190, nr=.036, na=1.05, head=.035, beak=.040, b0=.018, b1=.005, hook=.35, half=.48, chord=.28, tail=.33, tw=.095, leg=.250, lr=.0095, toe=.060, eyer=.0060, casque=.030),
    "guan": lambda: guan(),
    "trumpeter": lambda: bird(L=.24, r=.078, neck=.200, nr=.028, na=1.1, head=.028, beak=.030, b0=.010, b1=.003, half=.38, chord=.22, tail=.05, tw=.040, leg=.330, lr=.008, toe=.045, eyer=.0060),
    "tinamou": lambda: bird(L=.24, r=.082, neck=.110, nr=.024, na=1.0, head=.022, beak=.024, b0=.006, b1=.002, half=.34, chord=.18, tail=.045, tw=.040, leg=.160, lr=.007, toe=.032, eyer=.0055),
    "kingfisher": lambda: bird(L=.125, r=.038, neck=.025, nr=.028, na=.7, head=.028, beak=.070, b0=.0100, b1=.0014, half=.23, chord=.095, tail=.085, tw=.026, leg=.030, lr=.004, toe=.015, eyer=.0040, crest=.7),
    "heron": lambda: heron(),
    "sunbittern": lambda: bird(L=.18, r=.038, neck=.140, nr=.014, na=.8, head=.019, beak=.060, b0=.0060, b1=.0012, half=.32, chord=.18, tail=.15, tw=.050, leg=.130, lr=.004, toe=.030, eyer=.0040),
    "owl": lambda: bird(L=.22, r=.082, neck=.020, nr=.068, na=1.1, head=.062, beak=.020, b0=.010, b1=.002, hook=1.0, wide=1.1, half=.46, chord=.21, tail=.16, tw=.060, leg=.110, lr=.010, toe=.034, eyer=.0130, discs=1, talon=.018, slot=.3),
    "potoo": lambda: bird(L=.26, r=.062, neck=.015, nr=.056, na=.7, head=.052, beak=.016, b0=.014, b1=.003, hook=1.0, wide=1.15, half=.46, chord=.17, tail=.25, tw=.045, leg=.035, lr=.007, toe=.022, eyer=.0140, beakflat=1.6),
    "vulture": lambda: bird(L=.36, r=.098, neck=.115, nr=.036, na=.8, head=.036, beak=.055, b0=.0155, b1=.005, hook=.55, half=.86, chord=.34, tail=.24, tw=.090, leg=.190, lr=.011, toe=.055, eyer=.0055, bare=.9, slot=.9, tip=.6),
    "eagle": lambda: raptor(L=.34, r=.082, neck=.080, nr=.047, na=.85, head=.047, beak=.040, b0=.0165, b1=.0035, hook=.95, half=.61, chord=.34, tail=.42, tw=.075, leg=.200, lr=.0145, toe=.055, eyer=.0080, talon=.036, slot=.8, tip=.6),
    "bat": lambda: small_bat(), "bat_large": lambda: bat(L=.11, r=.022, head=.0165, snout=.017, ear=(.011, .026), leaf=.010, half=.42, chord=.16, eyer=.0022), "bat_nectar": lambda: bat(L=.055, r=.012, head=.0090, snout=.012, ear=(.005, .009), leaf=.004, half=.125, chord=.055, eyer=.0013),
    "snake": lambda: snake(), "viper": lambda: snake(L=1.1, r=.024, head=.029, hw=1.12, neck=.45, tail=.09, eyer=.0030), "boa": lambda: snake(L=2.4, r=.046, head=.040, hw=.95, neck=.60, tail=.10, eyer=.0042, detail=440),
    "treeboa": lambda: snake(L=1.6, r=.021, head=.027, hw=1.05, neck=.45, tail=.14, eyer=.0042, flat=.75), "anaconda": lambda: snake(L=4.6, r=.105, head=.070, hw=.95, neck=.62, tail=.11, eyer=.0066, eyeh=.36, detail=400), "coral": lambda: snake(L=.9, r=.0125, head=.0135, hw=1.05, neck=.88, tail=.07, eyer=.0011, detail=480), "swampeel": lambda: snake(L=.9, r=.018, head=.0165, hw=.85, neck=1.0, tail=.22, eyer=.0013), "tetra": lambda: fish(L=.030, d=.0085, w=.0045, eyer=.0016, dorsal=(.42, .58, .007), anal=(.55, .82, .005), pect=.006, tail=.008, th=.011), "hatchet": lambda: hatchet(), "angelfish": lambda: angel(), "discus": lambda: disc(), "cichlid": lambda: fish(L=.240, d=.115, w=.050, eyer=.0085, dorsal=(.26, .93, .034), anal=(.58, .93, .036), pect=.045, tail=.068, th=.086, fork=-.22, head=.38, ped=.38, full=2.1, pelv=.050, lips=.055), "pencil": lambda: fish(L=.045, d=.0065, w=.0045, eyer=.0015, dorsal=(.52, .64, .007), anal=(.74, .84, .005), pect=.006, tail=.008, th=.011), "knife": lambda: fish(L=.220, d=.028, w=.011, eyer=.0016, dorsal=None, anal=(.22, .96, .010), pect=.014, tail=.006, th=.004, ped=.05, head=.22), "curimata": lambda: fish(L=.330, d=.105, w=.055, eyer=.0085, dorsal=(.40, .56, .060), anal=(.76, .86, .030), pect=.050, tail=.088, th=.120, fork=.55, adipose=.012, ped=.27, full=1.5, pelv=.045, lips=.022), "wimple": lambda: disc(L=.130, d=.094, w=.022, front=.55, rear=.95, ped=.022, tail=.030, th=.052, fork=.5, eyer=.0056, eyet=.17, eyeh=.12, jaw=1, pect=.024, pelvic=.012, streamer=.080, adipose=((.83, .003, .001), (.87, .006, .003), (.93, .005, .004)),
        dorsal=((.43, .003, .001), (.49, .027, .016), (.55, .025, .016), (.63, .017, .013), (.71, .008, .007)), anal=((.57, .003, .001), (.63, .020, .013), (.72, .015, .012), (.82, .010, .009), (.94, .006, .005))),
    "piranha": lambda: fish(L=.230, d=.135, w=.045, eyer=.0085, dorsal=(.45, .68, .038), anal=(.62, .92, .026), pect=.036, tail=.046, th=.100, fork=.35, jaw=1, snout=.12, head=.36, adipose=.014), "tambaqui": lambda: fish(L=.620, d=.330, w=.120, eyer=.0160, dorsal=(.48, .68, .080), anal=(.70, .90, .060), pect=.090, tail=.110, th=.220, fork=.4, snout=.15, head=.36, adipose=.030),
    "matrincha": lambda: fish(L=.460, d=.125, w=.062, eyer=.0110, dorsal=(.48, .60, .050), anal=(.66, .90, .032), pect=.060, tail=.090, th=.130, fork=.55, jaw=1, adipose=.014), "catfish": lambda: fish(L=.950, d=.170, w=.190, eyer=.0085, dorsal=(.33, .45, .110), anal=(.70, .82, .060), pect=.150, tail=.150, th=.220, fork=.45, barb=3, snout=.02, head=.26, ped=.26, adipose=.040, eyeh=.75),
    "pleco": lambda: fish(L=.300, d=.055, w=.075, eyer=.0050, dorsal=(.30, .58, .090), anal=(.74, .82, .026), pect=.080, tail=.085, th=.110, fork=.3, snout=.1, head=.30, ped=.22, adipose=.012, eyeh=.8), "candiru": lambda: fish(L=.045, d=.0040, w=.0036, eyer=.0005, dorsal=(.70, .80, .003), anal=(.72, .82, .003), pect=.004, tail=.005, th=.005, fork=0, ped=.6),
    "arapaima": lambda: bonytongue(up=.62, eyeat=(.075, .42), mouth=((.008, .30), (.072, -.35)), lip=.05, pelv=(.60, .100), L=2.05, d=.335, w=.255, eyer=.0170, dorsal=(.72, .955, .100), anal=(.75, .955, .090), pect=.170, tail=.130, th=.180, fork=-.3, snout=.34, jaw=0, ped=.42, head=.24),
    "arowana": lambda: bonytongue(up=.92, eyeat=(.066, .42), mouth=((.010, .45), (.095, -.62)), lip=.045, chin=.055, pelv=(.37, .080), L=.780, d=.128, w=.050, eyer=.0125, dorsal=(.58, .97, .040), anal=(.44, .97, .050), pect=.130, tail=.045, th=.058, fork=-.3, snout=.12, jaw=0, ped=.30, head=.24),
    "eel": lambda: fish(L=1.70, d=.150, w=.115, eyer=.0050, dorsal=None, anal=(.15, .99, .050), pect=.070, tail=.02, th=.03, fork=0, ped=.22, head=.10, snout=.15, eyeh=.5, soft=.01, broad=1.08, detail=220), "leaffish": lambda: fish(L=.085, d=.045, w=.010, eyer=.0035, dorsal=(.35, .92, .014), anal=(.55, .92, .014), pect=.012, tail=.014, th=.020, fork=-.2, head=.42, snout=.7, barb=1), "ray": lambda: ray(), "dolphin": lambda: fish(L=1.75, d=.470, w=.430, eyer=.0100, dorsal=(.48, .84, .055), anal=None, pect=.420, tail=.240, th=.520, fork=.45, fluke=True, beak=.28, snout=.15, head=.34, ped=.20, eyeh=.15), "tucuxi": lambda: fish(L=1.20, d=.280, w=.240, eyer=.0100, dorsal=(.48, .64, .150), anal=None, pect=.180, tail=.160, th=.360, fork=.45, fluke=True, beak=.12, snout=.15, head=.36, ped=.20, eyeh=.15),
})
def skin_tube(b, pts, radii, bones, mat=.25, dark=.2, n=7):
    """A thin round limb through the given points, too fine for the soft shapes. One bone (or a blend) per point."""
    P = [np.array(p, float) for p in pts]; vs, ns, bs, fs = [], [], [], []
    for i, p in enumerate(P):
        w = P[min(len(P) - 1, i + 1)] - P[max(0, i - 1)]; w /= np.linalg.norm(w)
        x = np.cross(w, V(.05, 1, .02)); x /= np.linalg.norm(x); y = np.cross(w, x)
        for j in range(n): o = x * np.cos(j * 2 * np.pi / n) + y * np.sin(j * 2 * np.pi / n); vs.append(p + o * radii[i]); ns.append(o); bs.append(bones[i])
    for i in range(len(P) - 1):
        for j in range(n): q = i * n + j; r = i * n + (j + 1) % n; fs += [[q, q + n, r], [r, q + n, r + n]]
    for end, out, turn in ((0, P[0] - P[1], 1), (len(P) - 1, P[-1] - P[-2], -1)):       # closed at both ends
        c = len(vs); vs.append(P[end] + out / np.linalg.norm(out) * radii[end] * .6); ns.append(out / np.linalg.norm(out)); bs.append(bones[end])
        fs += [[c, end * n + j, end * n + (j + 1) % n][::turn] for j in range(n)]
    ns = np.array(ns); b.extra.append((bs, np.array(vs), ns, np.array(fs), np.stack([np.clip(.5 - ns[:, 1] * .75, 0, 1), np.full(len(vs), dark), np.full(len(vs), mat), np.zeros(len(vs))], 1)))
def outward(b):
    """Turn every added face the way its normal points, or it is lit from the wrong side and looks black."""
    for i, (bn, v, n, f, c) in enumerate(b.extra):
        f = np.array(f); t = v[f]; wrong = (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * n[f].mean(1)).sum(1) < 0
        f[wrong] = f[wrong][:, ::-1]; b.extra[i] = (bn, v, n, f, c)
def fine_bat(L=.105, r=.021, head=.0150, wide=.95, snout=.020, s0=.0085, s1=.0055, ear=(.011, .028), point=0., earout=.45, leaf=.013, lips=0., half=.42, chord=.15, eyer=.0019, leg=.026, foot=.012, claw=.004, tailskin=.6, detail=74):
    """A bat with ears and wings of thin skin: the arm and the long fingers carry the wing, which reaches from the shoulder to the ankle."""
    b = Body(); hp, ch, hd = V(0, 0, L * .28), V(0, 0, -L * .16), V(0, r * .42, -L * .50)
    b.bone("hips", None, hp); b.bone("chest", "hips", ch); b.bone("neck", "chest", lerp(ch, hd, .5)); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -head * .4, -head * .5))
    b.cone(("chest", "hips"), ch, hp, r, r * .62, k=r); b.ball("chest", ch + V(0, -r * .08, 0), (r * 1.02, r * .98, r * 1.35), k=r * .5)
    b.cone(("chest", "neck"), ch, hd, r * .85, head * .85, k=r * .6); b.ball("head", hd, (head * wide, head * .92, head * 1.10), k=head * .4, fur=.7)
    a, e = hd + V(0, -head * .12, -head * .60), hd + V(0, -head * .30, -head * .85 - snout)
    b.cone("head", a, e, s0, s1, k=head * .35, fur=.2, dark=.12, flat=1.1); b.cone("jaw", a + V(0, -s0 * .80, 0), e + V(0, -s1 * .95, s1 * .8), s0 * .62, s1 * .60, k=s1 * .35, fur=.2, dark=.12, flat=1.1)
    for s in (1, -1):
        if lips: b.ball("head", lerp(a, e, .72) + V(s * s1 * .75, -s1 * .55, 0), (lips * .75, lips, lips * 1.15), k=lips * .5, fur=.1, dark=.15)      # full upper lips, hanging like a bulldog's
        b.ball("head", e + V(s * s1 * .42, s1 * .25, -s1 * .75), s1 * .42, k=s1 * .25, fur=0, dark=.35)
    side = hd + V(0, head * .14, -head * .62); lo, hi = 0., head * 2
    for _ in range(24):
        m = (lo + hi) / 2
        if field((side + V(m, 0, 0))[None], b.prims)[0] < 0: lo = m
        else: hi = m
    eye(b, side + V(lo - eyer * .40, 0, 0), eyer)
    def leafy(base, up, across, back, w, h, tip, cup, thick):      # an upright leaf of skin: round or pointed, hollow in front
        g = []
        for u in np.linspace(0, .985, 9):
            p = lerp(.62, 1, u / .4) if u < .4 else lerp(np.sqrt(1 - ((u - .4) / .6) ** 2), 1 - ((u - .4) / .6) ** 1.25, tip)
            g.append([base + up * h * u + across * w * x * p + back * w * cup * p * (1 - x * x) for x in np.linspace(-1, 1, 7)])
        sheet(b, g, ["head"] * 7, mat=.25, dark=0, thick=thick)
    for s in (1, -1):
        up = V(earout * s, 1, .05); up /= np.linalg.norm(up); ac = V(1, -earout * s, .35 * s); ac /= np.linalg.norm(ac)
        leafy(hd + V(head * .60 * wide * s, head * .50, head * .10), up, ac, V(0, 0, 1), ear[0], ear[1], point, .75, head * .02)
    if leaf: leafy(e + V(0, s1 * .55, -s1 * .30), V(0, .95, .30), V(1, 0, 0), V(0, 0, 1), leaf * .34, leaf, 1., .3, head * .02)
    # legs: thin, with long toes that end in hooked claws
    low = leg * .62; knee = []
    for s, sd in ((1, "r"), (-1, "l")):
        n = "h" + sd; A = hp + V(r * .40 * s, -r * .15, r * .1); q = [A, A + V(leg * .30 * s, -low * .35, leg * .30), A + V(leg * .34 * s, -low * .90, leg * .62), A + V(leg * .34 * s, -low, leg * .72)]
        for i in range(4): b.bone(n + str(i + 1), "hips" if i == 0 else n + str(i), q[i])
        f = foot * .10 + r * .02
        skin_tube(b, q, [f * 2.0, f * 1.35, f, f * 1.1], [n + "1", (n + "1", n + "2", .5), (n + "2", n + "3", .5), n + "4"])
        for i in range(5):
            o = (i - 2) / 2; T = q[3] + V(o * foot * .40, -foot * .12, foot * (.80 - .12 * abs(o))); skin_tube(b, [q[3], T], [f * .62, f * .45], [n + "4"] * 2, n=5); spike(b, n + "4", T, V(0, -claw * .75, claw * .65), claw * .17, dark=.9)
    # wings: one sheet from the flank over the fifth and fourth finger to the tip, hollowed between them
    ank = V(r * .40 + leg * .30, -low * .45, hp[2] + r * .1 + leg * .55)
    for s, sd in ((1, "r"), (-1, "l")):
        root = ch + V(r * .72, r * .35, -r * .35); n = "w" + sd; m = V(s, 1, 1)
        J = [root, root + V(half * .22, 0, chord * .20), root + V(half * .50, 0, -chord * .06), root + V(half * .97, 0, half * .20)]
        b.bone(n + "1", "chest", J[0] * m); b.bone(n + "2", n + "1", J[1] * m); b.bone(n + "3", n + "2", J[2] * m)
        front = lambda x: np.interp(x, [j[0] for j in J], [j[2] for j in J])
        sag = lambda p: V(p[0], p[1] - .10 * chord * (max(0, p[2] - front(p[0])) / chord) ** 2, p[2])
        F5, F4 = J[2] + V(half * .03, 0, chord * .98), J[2] + V(half * .25, 0, chord * .86)
        cols, bones = [], []
        for t in np.linspace(0, 1, 29):
            if t < .5: v = t / .5; ld = lerp(J[0], J[1], v / .44) if v < .44 else lerp(J[1], J[2], (v - .44) / .56); tr = lerp(ank, F5, v); d = .20 * np.sin(np.pi * v)
            else:
                v = (t - .5) / .5; ld = lerp(J[2], J[3], v)
                tr, d = (lerp(F5, F4, v / .5), .11 * np.sin(np.pi * v / .5)) if v < .5 else (lerp(F4, J[3], (v - .5) / .5), .16 * np.sin(np.pi * (v - .5) / .5))
            tr = lerp(tr, ld, d); row = [lerp(ld, tr, u) for u in np.linspace(0, 1, 9)]
            cols.append([(sag(p) if t > .06 else p) * m for p in row])
            bones.append("hips" if t == 0 else ("hips", n + "1", min(1, t / .12)) if t < .16 else (n + "1", n + "2", min(1, max(0, (t - .17) / .10))) if t < .36 else (n + "2", n + "3", min(1, max(0, (t - .46) / .08))))
        g = np.array(cols).transpose(1, 0, 2)
        if s < 0: g = g[:, ::-1]; bones = bones[::-1]
        sheet(b, g, bones, thick=chord * .003)
        f = chord * .030; w1, w2, w3 = n + "1", n + "2", n + "3"
        skin_tube(b, [p * m for p in (J[0], lerp(J[0], J[1], .9), lerp(J[1], J[2], .12), lerp(J[1], J[2], .92), lerp(J[2], J[3], .06), lerp(J[2], J[3], .5), J[3])], [f * 1.5, f * 1.05, f * 1.05, f * .75, f * .62, f * .38, f * .16], [w1, (w1, w2, .4), (w1, w2, .8), (w2, w3, .3), w3, w3, w3])
        for T in (F5, F4): skin_tube(b, [sag(lerp(J[2], T, u)) * m for u in (0, .33, .66, .99)], [f * .55, f * .42, f * .30, f * .14], [w3] * 4, n=6)
        spike(b, w3, J[2] * m, V(s * half * .012, chord * .03, -chord * .13), f * .50, mat=.25, dark=.5)      # the free thumb
    # the skin between the legs
    g = []
    for u in np.linspace(0, 1, 5):
        g.append([V(x * lerp(r * .45, ank[0], u), lerp(-r * .1, ank[1], u), lerp(hp[2] + r * .1, ank[2] + leg * tailskin * (1 - x * x) - leg * .45 * (1 - tailskin) * (1 - x * x), u)) for x in np.linspace(-1, 1, 11)])
    sheet(b, g, ["hips"] * 11, thick=chord * .003)
    outward(b); return b, detail
def caiman(ridge=True):
    """Low and long, with a flat broad snout, eyes on top of the head and rows of keeled plates that run together on the tail."""
    b, detail = liz(L=.25, cr=.042, br=.044, deep=.72, sh=.062, hh=.062, neck=.052, np_=-.22, nr=.027, skull=.0235, wide=1.28, snout=.088, s0=.0165, s1=.0105, drop=.03, tail=.40, t0=.032, t1=.004, tlift=-.13, tcurl=.02, tailflat=.6,
        leg=.016, arm=.013, paw=.010, pawl=.022, eyer=.0045, eyeh=.72, eyef=.18, crest=0, footdark=.1, tipdark=.2, jowl=.9)
    hd, hp = b.pos("head"), b.pos("hips")
    b.ball("head", hd + V(0, -.0030, -.058), (.0245, .0105, .050), k=.012, fur=0); b.ball("head", hd + V(0, -.0060, -.100), (.0185, .0095, .020), k=.010, fur=0)      # the snout, as broad as a shovel
    b.ball("jaw", hd + V(0, -.0165, -.060), (.0225, .0070, .052), k=.004, fur=0); b.ball("head", hd + V(0, .0035, -.109), (.0085, .0065, .0080), k=.006, fur=0, dark=.15)      # lower jaw; nostrils on a bump
    for s in (1, -1): b.ball("jaw", hd + V(.0205 * s, -.0130, .004), (.0115, .0110, .022), k=.010, fur=0)      # jaw muscles
    ys = np.linspace(.15, .02, 261)
    def ground(x, z):      # the skin above this place, and which way it faces
        d = field(np.stack([np.full(261, x), ys, np.full(261, z)], 1), b.prims); y = ys[np.argmax(d < 0)]; p = V(x, y, z); h = .002
        n = V(*(field((p + h * V(i == 0, i == 1, i == 2))[None], b.prims)[0] - field((p - h * V(i == 0, i == 1, i == 2))[None], b.prims)[0] for i in range(3))); return p, n / np.linalg.norm(n)
    vs, ns, fs = [], [], []
    def keel(x, z, w, l, h):
        p, up = ground(x, z); ac = np.cross(up, V(0, 0, 1)); ac /= np.linalg.norm(ac); al = np.cross(ac, up); al *= np.sign(al[2])
        c = [p - up * .0025 + ac * w * i + al * l * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f, e = p + up * h * .45 - al * l * .7, p + up * h + al * l * .75
        for t in ((c[0], c[1], f), (c[1], c[2], e), (c[1], e, f), (c[2], c[3], e), (c[3], c[0], f), (c[3], f, e)):
            m = np.cross(t[1] - t[0], t[2] - t[0]); m /= np.linalg.norm(m); t = t if m @ up > 0 or m @ (sum(t) / 3 - p) > 0 else t[::-1]
            m = np.cross(t[1] - t[0], t[2] - t[0]); m /= np.linalg.norm(m); m = m + up * .6; fs.append([len(vs), len(vs) + 1, len(vs) + 2]); vs.extend(t); ns.extend([m / np.linalg.norm(m)] * 3)
    for i in range(16):
        z = -.112 + i * .0155
        for x in (.0065, .0195, .0310): keel(x, z, .0055, .0072, .0042 if x < .03 else .0032); keel(-x, z, .0055, .0072, .0042 if x < .03 else .0032)
    for z in (-.168, -.155, -.142):
        for s in (1, -1): keel(.0070 * s, z, .0058, .0066, .0048)      # shields on the nape
    end = hp[2] + .044 + .40
    for i in range(23):
        z = .140 + i * .0155; t = (z - hp[2]) / (end - hp[2])
        if z > end - .02: break
        if t < .52:
            for s in (1, -1): keel(s * lerp(.0150, .0050, t / .52), z, .0030, .0076, lerp(.0055, .0100, t / .52))
        else: keel(0, z, .0022, .0078, lerp(.0125, .0050, (t - .52) / .48))
    vs, ns = np.array(vs), np.array(ns); W, _ = paint(b, vs, ns); top = np.argsort(-W, 1)[:, :2]; names = [x[0] for x in b.bones]
    bones = [(names[i], names[j], W[k, j] / (W[k, i] + W[k, j])) for k, (i, j) in enumerate(top)]
    b.extra.append((bones, vs, ns, np.array(fs), np.tile([0., 0, 0, 0], (len(vs), 1))))
    if ridge:      # the "spectacles": a low bow of bone in front of the eyes
        skin_tube(b, [ground(x, hd[2] - .0245 - .005 * (1 - (x / .0125) ** 2))[0] for x in np.linspace(-.0125, .0125, 9)], [.0012, .0019, .0022, .0023, .0023, .0023, .0022, .0019, .0012], ["head"] * 9, mat=0, dark=0, n=6)
    outward(b); return b, detail
# These take the place of the first bats above: the spectral bat, the nectar bat and the fishing bat.
SHAPES.update({
    "bat_large": lambda: fine_bat(), "bat_nectar": lambda: fine_bat(L=.048, r=.0095, head=.0066, wide=.90, snout=.0095, s0=.0036, s1=.0022, ear=(.0042, .0085), leaf=.0042, half=.115, chord=.052, eyer=.0011, leg=.011, foot=.006, claw=.0018, tailskin=.15), "bat_fisher": lambda: fine_bat(L=.095, r=.0185, head=.0125, wide=1.0, snout=.0075, s0=.0085, s1=.0055, ear=(.0055, .0240), point=1., earout=.75, leaf=0, lips=.0052, half=.330, chord=.095, eyer=.0016, leg=.036, foot=.026, claw=.009, tailskin=1.),
})

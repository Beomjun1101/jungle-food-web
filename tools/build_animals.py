"""Builds the animal bodies: soft shapes blended like flesh, a skeleton, and paint zones.
Each shape becomes assets/animals/<shape>.glb. Coats are painted in the game, per species.
Run: python3 tools/build_animals.py [shape ...]
Forward is -Z, up is Y, metres. Vertex colour: R belly, G dark parts, B material (0 fur, .25 skin,
.5 horn/shell/beak, .75 wing, 1 eye), A fur length. UV/UV2 hold the resting position."""
import json, os, struct, sys
import numpy as np
from skimage.measure import marching_cubes
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V = lambda *a: np.array(a, float)

class Body:
    def __init__(s):
        s.bones, s.prims, s.extra = [], [], []
    def bone(s, name, parent, pos):
        s.bones.append((name, parent, np.array(pos, float))); return name
    def pos(s, n): return next(b[2] for b in s.bones if b[0] == n)
    def idx(s, n): return next(i for i, b in enumerate(s.bones) if b[0] == n)
    # a tapered limb from a to b; flat squashes it sideways
    def cone(s, bone, a, b, ra, rb, k=.03, dark=0, skin=0, fur=1., flat=1., sub=False):
        s.prims.append(dict(t="c", bone=bone, a=np.array(a, float), b=np.array(b, float), ra=ra, rb=rb, k=k, dark=dark, skin=skin, fur=fur, flat=flat, sub=sub))
    def ball(s, bone, c, r, k=.03, dark=0, skin=0, fur=1., rot=None, sub=False):
        s.prims.append(dict(t="e", bone=bone, c=np.array(c, float), r=np.array(r, float) * np.ones(3), k=k, dark=dark, skin=skin, fur=fur, rot=rot, sub=sub))

def sdf(p, q):
    if q.get("rim"): return np.maximum(field(p, q["of"]), q["rim"](p))   # a shell, open below its rim
    if q["t"] == "c":
        a, b = q["a"], q["b"]; d = b - a; L = max(d @ d, 1e-9)
        f = np.array([1 / q["flat"], 1, 1])
        t = np.clip(((p - a) @ d) / L, 0, 1)
        v = (p - a - t[:, None] * d) * f
        return np.sqrt((v * v).sum(1)) - (q["ra"] + (q["rb"] - q["ra"]) * t)
    v = p - q["c"]
    if q["rot"] is not None: v = v @ q["rot"]
    k0 = np.sqrt(((v / q["r"]) ** 2).sum(1)); k1 = np.sqrt(((v / q["r"] ** 2) ** 2).sum(1)) + 1e-9
    return k0 * (k0 - 1) / k1

def field(p, prims):
    d = np.full(len(p), 1e3)
    for q in prims:
        e = sdf(p, q); k = q["k"]
        if q["sub"]:
            h = np.clip(k - np.abs(d + e), 0, None) / k; d = np.maximum(d, -e) + h * h * k * .25
        else:
            h = np.clip(k - np.abs(d - e), 0, None) / k; d = np.minimum(d, e) - h * h * k * .25
    return d

def rot(axis, a):
    c, s = np.cos(a), np.sin(a)
    return dict(x=np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), y=np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), z=np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]]))[axis]

def polygonise(b, detail):
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for q in b.prims:
        if q["sub"]: continue
        for c, r in ([(q["a"], q["ra"]), (q["b"], q["rb"])] if q["t"] == "c" else [(q["c"], q["r"].max())]):
            lo, hi = np.minimum(lo, c - r), np.maximum(hi, c + r)
    size = (hi - lo).max(); h = size / detail; lo -= h * 4; hi += h * 4
    lo[0], hi[0] = min(lo[0], -hi[0]), max(hi[0], -lo[0])
    n = np.ceil((hi - lo) / h).astype(int) + 1
    # coarse pass first: only cells near the surface are worked out finely
    ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    if hasattr(b, "fine"):     # cells half as long in front of this place, so that a face keeps its shape on a coarse body
        ax[2] = np.concatenate([np.arange(lo[2], b.fine, h * .5), np.arange(b.fine, hi[2] + h, h)]); n[2] = len(ax[2])
    s = 4; ca = [a[::s] for a in ax]
    g = np.stack(np.meshgrid(*ca, indexing="ij"), -1).reshape(-1, 3)
    cd = field(g, b.prims).reshape([len(a) for a in ca])
    vol = np.repeat(np.repeat(np.repeat(cd, s, 0), s, 1), s, 2)[:n[0], :n[1], :n[2]]
    ix = np.argwhere(np.abs(vol) < h * s * 1.9)
    pts = np.stack([ax[i][ix[:, i]] for i in range(3)], -1)
    out = np.concatenate([field(c, b.prims) for c in np.array_split(pts, max(1, len(pts) // 60000))])
    vol[ix[:, 0], ix[:, 1], ix[:, 2]] = out
    v, f, _, _ = marching_cubes(vol, 0, spacing=(h, h, h))
    v += lo
    if hasattr(b, "fine"): v[:, 2] = np.interp((v[:, 2] - lo[2]) / h, np.arange(n[2]), ax[2])
    e = h * .5
    nm = np.stack([field(v + V(*(e if j == i else 0 for j in range(3))), b.prims) - field(v - V(*(e if j == i else 0 for j in range(3))), b.prims) for i in range(3)], -1)
    nm /= np.linalg.norm(nm, axis=1, keepdims=True) + 1e-9
    tri = v[f]; cr = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    if (cr * nm[f].mean(1)).sum() < 0: f = f[:, ::-1]
    return v, nm, f

def paint(b, v, nm):
    pr = [q for q in b.prims if not q["sub"]]
    D = np.stack([sdf(v, q) for q in pr], 1)
    size = np.ptp(v, axis=0).max()
    W = np.zeros((len(v), len(b.bones)))
    soft = np.exp(-np.clip(D - D.min(1, keepdims=True), 0, None) / (size * .011)); soft /= soft.sum(1, keepdims=True)
    for i, q in enumerate(pr):
        if isinstance(q["bone"], tuple):  # shared along its length
            b0, b1 = q["bone"]; d = q["b"] - q["a"]; t = np.clip(((v - q["a"]) @ d) / (d @ d), 0, 1); t = t * t * (3 - 2 * t)
            W[:, b.idx(b0)] += soft[:, i] * (1 - t); W[:, b.idx(b1)] += soft[:, i] * t
        else: W[:, b.idx(q["bone"])] += soft[:, i]
    if hasattr(b, "weigh"): W = b.weigh(v, W)      # a shape may share its skin out among the bones itself
    if hasattr(b, "crisp"):     # sharp edges between feathers and bare skin
        soft = np.exp(-np.clip(D - D.min(1, keepdims=True), 0, None) / (size * b.crisp)); soft /= soft.sum(1, keepdims=True)
    get = lambda key: (soft * np.array([q[key] for q in pr])).sum(1)
    belly = np.clip(.5 - nm[:, 1] * .75, 0, 1)
    if hasattr(b, "low"): belly = b.low(v, belly)     # flat fish: by height, not by which way the skin faces
    col = np.stack([belly, get("dark"), get("skin") * .25, get("fur")], 1)
    return W, np.clip(col, 0, 1)

def ball_mesh(c, r, n=10):
    vs, fs = [], []
    for i in range(n + 1):
        for j in range(n * 2 + 1):
            a, o = np.pi * i / n, np.pi * j / n
            vs.append([np.sin(a) * np.cos(o), np.cos(a), np.sin(a) * np.sin(o)])
    for i in range(n):
        for j in range(n * 2):
            q = i * (n * 2 + 1) + j; w = n * 2 + 1
            fs += [[q, q + 1, q + w], [q + 1, q + w + 1, q + w]]
    vs = np.array(vs); return vs * r + c, vs, np.array(fs)

def eye(b, c, r, bone="head"):
    for s in (1, -1):
        cc = np.array(c, float) * V(s, 1, 1); v, n, f = ball_mesh(cc, r)
        # the middle of the iris looks out and forward; R keeps the angle so the game can draw a pupil
        look = V(s * .80, .10, -.62); look /= np.linalg.norm(look)
        col = np.stack([np.clip((n @ look) * .5 + .5, 0, 1), n[:, 1] * .5 + .5, np.ones(len(v)), np.zeros(len(v))], 1)
        b.extra.append((bone, v, n, f, col))

def spike(b, bone, a, d, r, mat=.5, dark=1., n=6):
    a, d = np.array(a, float), np.array(d, float); L = np.linalg.norm(d); w = d / L
    x = np.cross(w, V(.3, .9, .2)); x /= np.linalg.norm(x); y = np.cross(w, x); vs, ns = [], []
    for t in (0, .5):
        for i in range(n):
            o = x * np.cos(i * 2 * np.pi / n) + y * np.sin(i * 2 * np.pi / n); vs.append(a + d * t + o * r * (1 - t * .6)); ns.append(o)
    vs.append(a + d); ns.append(w); fs = []
    for i in range(n):
        j = (i + 1) % n; fs += [[i, n + i, j], [j, n + i, n + j], [n + i, 2 * n, n + j]]
    m = len(vs); b.extra.append((bone, np.array(vs), np.array(ns), np.array(fs), np.tile([.3, dark, mat, 0], (m, 1))))

def sheet(b, grid, bones, mat=.75, dark=None, thick=.0):
    """Wing, fin or feather: a grid of points, seen from both sides. bones = one name per column."""
    g = np.array(grid, float); R, C = g.shape[:2]
    du = np.gradient(g, axis=0); dv = np.gradient(g, axis=1); n = np.cross(du, dv); n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    for side in (1, -1):
        fs = []
        for i in range(R - 1):
            for j in range(C - 1):
                q = i * C + j; t = [[q, q + 1, q + C], [q + 1, q + C + 1, q + C]]
                fs += t if side > 0 else [x[::-1] for x in t]
        rr, cc = np.meshgrid(np.linspace(0, 1, R), np.linspace(0, 1, C), indexing="ij")
        dk = np.zeros((R, C)) if dark is None else np.array(dark, float) * np.ones((R, C))
        col = np.stack([rr.ravel(), dk.ravel(), np.full(R * C, mat), cc.ravel()], 1)
        b.extra.append(([bones[j] for i in range(R) for j in range(C)], (g + n * thick * side).reshape(-1, 3), (n * side).reshape(-1, 3), np.array(fs), col))

def write(name, b, detail):
    v, nm, f = polygonise(b, detail) if b.prims else (np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3), int))
    W, col = paint(b, v, nm) if b.prims else (np.zeros((0, len(b.bones))), np.zeros((0, 4)))
    if hasattr(b, "tint"): col = np.clip(b.tint(v, nm, col, lambda *names: sum(W[:, b.idx(n)] for n in names)), 0, 1)      # a shape may move its own paint zones
    rest = v
    for bn, ev, en, ef, ec in b.extra:
        # the way round a face must agree with its normals, or light falls on it from the wrong side
        ef = np.array(ef, int).reshape(-1, 3); ev = np.asarray(ev, float); en = np.asarray(en, float)
        wrong = (np.cross(ev[ef[:, 1]] - ev[ef[:, 0]], ev[ef[:, 2]] - ev[ef[:, 0]]) * en[ef].sum(1)).sum(1) < 0
        ef = np.where(wrong[:, None], ef[:, ::-1], ef)
        w = np.zeros((len(ev), len(b.bones)))
        if isinstance(bn, str): w[:, b.idx(bn)] = 1
        else:
            for i, x in enumerate(bn):
                if isinstance(x, tuple): w[i, b.idx(x[0])] = 1 - x[2]; w[i, b.idx(x[1])] += x[2]
                else: w[i, b.idx(x)] = 1
        f = np.concatenate([f, ef + len(v)]); v = np.concatenate([v, ev]); nm = np.concatenate([nm, en]); W = np.concatenate([W, w]); col = np.concatenate([col, ec])
    top = np.argsort(-W, 1)[:, :4]; tw = np.take_along_axis(W, top, 1)
    if tw.shape[1] < 4: top = np.pad(top, ((0, 0), (0, 4 - top.shape[1]))); tw = np.pad(tw, ((0, 0), (0, 4 - tw.shape[1])))
    tw /= tw.sum(1, keepdims=True)
    buf, views, acc = b"", [], []
    def add(a, ct, ty, target=None, mm=False, norm=False):
        nonlocal buf
        a = np.ascontiguousarray(a); d = a.tobytes(); d += b"\0" * (-len(d) % 4)
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=len(d), **({"target": target} if target else {}))); buf += d
        acc.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=ty, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if mm else {}), **({"normalized": True} if norm else {})))
        return len(acc) - 1
    F = np.float32
    q8 = np.round(tw * 255).astype(int); q8[:, 0] += 255 - q8.sum(1); q8 = q8.astype(np.uint8)
    at = dict(POSITION=add(v.astype(F), 5126, "VEC3", 34962, True), NORMAL=add(nm.astype(F), 5126, "VEC3", 34962), TEXCOORD_0=add(v[:, :2].astype(F), 5126, "VEC2", 34962),
              TEXCOORD_1=add(np.stack([v[:, 2], np.zeros(len(v))], 1).astype(F), 5126, "VEC2", 34962), COLOR_0=add(np.round(np.clip(col, 0, 1) * 255).astype(np.uint8), 5121, "VEC4", 34962, norm=True),
              JOINTS_0=add(top.astype(np.uint8), 5121, "VEC4", 34962), WEIGHTS_0=add(q8, 5121, "VEC4", 34962, norm=True))
    ind = add(f.astype(np.uint32).reshape(-1), 5125, "SCALAR", 34963)
    P = np.stack([x[2] for x in b.bones]); ib = np.tile(np.eye(4), (len(P), 1, 1)); ib[:, 3, :3] = -P
    ibm = add(ib.astype(F).reshape(-1, 16), 5126, "MAT4")
    nodes = [dict(name=n, translation=(p - (b.pos(pa) if pa else 0)).tolist(), children=[i for i, c in enumerate(b.bones) if c[1] == n] or None) for n, pa, p in b.bones]
    nodes = [{k: x for k, x in n.items() if x is not None} for n in nodes]
    nodes.append(dict(name="Body", mesh=0, skin=0))
    j = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[i for i, c in enumerate(b.bones) if c[1] is None] + [len(nodes) - 1])], nodes=nodes,
             meshes=[dict(primitives=[dict(attributes=at, indices=ind)])], skins=[dict(joints=list(range(len(b.bones))), inverseBindMatrices=ibm)], buffers=[dict(byteLength=len(buf))], bufferViews=views, accessors=acc)
    js = json.dumps(j).encode(); js += b" " * (-len(js) % 4)
    d = os.path.join(ROOT, "assets/animals"); os.makedirs(d, exist_ok=True)
    with open(f"{d}/{name}.glb", "wb") as o:
        o.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(buf), b"BIN\0") + buf)
    body = f[:len(f) - sum(len(e[3]) for e in b.extra)] if b.extra else f
    t = v[body]; kg = abs(np.einsum("ij,ij->i", t[:, 0], np.cross(t[:, 1], t[:, 2])).sum() / 6) * 1000 + getattr(b, "more_kg", 0)
    hd = b.pos("head")
    return len(v), len(f), dict(kg=round(float(kg), 5), length=round(float(np.ptp(v[:, 2])), 4), height=round(float(v[:, 1].max()), 4), head=[round(float(x), 4) for x in hd])

# ------------------------------------------------------------------------------ four-legged bodies
def quad(L=.5, sh=.4, hh=.42, cr=.085, br=.08, deep=1.25, neck=.13, np_=.55, nr=.055, skull=.058, wide=1., snout=.06, s0=.036, s1=.022, drop=.25, ear=(.028, .045, .5), ear_out=.55,
         tail=.4, t0=.022, t1=.010, tcurl=.0, tlift=-.5, leg=.030, arm=.027, paw=.024, pawl=.05, hock=.26, sprawl=0., eyer=.0095, eyef=.52, eyeh=.25, fur=1., fpaw=1., bulk=1., hump=0., rump=1.1, claws=.0,
         digits=4, shell=None, whisk=0, tipdark=1., footdark=.5, nose=.011, trunk=0., tailflat=1., crest=0., tusk=0., neckfur=1., detail=118, jowl=.8, earfold=0., face=0., muzzledark=0., antler=0.,
         square=0., tuft=0., toefur=.08, squat=1., toes=0., tufts=0.):      # blunt end of the snout, a capuchin's horns of hair (bones tuft_r, tuft_l), hair on the toes
    b = Body(); u = L
    ch, hp = V(0, sh, -L / 2), V(0, hh, L / 2)
    top = lambda t: ch * (1 - t) + hp * t + V(0, hump * np.sin(np.pi * t), 0)
    b.bone("hips", None, hp); b.bone("spine", "hips", top(.66)); b.bone("chest", "spine", top(.33)); 
    nb = ch + V(0, cr * .45, -cr * .5); nd = V(0, np.sin(np_), -np.cos(np_)); hd = nb + nd * neck
    b.bone("neck", "chest", nb); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -skull * .35, -skull * .4))
    # trunk of the body
    b.ball("hips", hp + V(0, -br * .10, 0), (br * .92, br * 1.05 * rump, br * 1.35), k=br * .8, fur=fur)
    b.cone(("chest", "hips"), top(.10) + V(0, -cr * .28, 0), top(.92) + V(0, -br * .16, 0), cr * .93, br * .93, k=br * .9, fur=fur, flat=squat)
    b.ball("spine", top(.62) + V(0, -br * .18, 0), (br * .99 * squat, br * deep * .97, L * .40), k=br * .8, fur=fur)
    b.ball("chest", top(.22) + V(0, -cr * .22, 0), (cr * squat, cr * deep, L * .38), k=cr * .8, fur=fur)
    b.cone(("chest", "neck"), nb + V(0, -cr * .35, cr * .4), nb + nd * neck * .45, cr * .78, nr * 1.12, k=cr * .6, fur=fur * neckfur)
    b.cone(("neck", "head"), nb + nd * neck * .2, hd + V(0, -skull * .1, 0), nr * 1.15, nr * .95, k=nr * .6, fur=fur * neckfur)
    # head
    f = V(0, -np.sin(drop), -np.cos(drop)); up = V(0, np.cos(drop), -np.sin(drop))
    b.ball("head", hd + f * skull * .35, (skull * .92 * wide, skull * .9, skull * 1.15), k=skull * .5, fur=.45 * fur)
    for s in (1, -1): b.ball("head", hd + f * skull * .75 + V(s * skull * .48 * wide, -skull * .22, 0), skull * .52 * jowl, k=skull * .4, fur=.4 * fur)
    sb = hd + f * skull * .95 - up * skull * .22; st = sb + f * snout
    b.cone("head", sb, st, s0, s1, k=skull * .45, fur=.2 * fur, flat=1.12, dark=muzzledark)
    b.cone("jaw", sb - up * s0 * .75 - f * skull * .3, st - up * s1 * .95 - f * s1 * .9, s0 * .62, s1 * .55, k=s1 * .5, fur=.25 * fur, flat=1.1)
    if trunk: b.cone("head", st, st + f * trunk * .6 - V(0, trunk * .8, 0), s1 * .95, s1 * .7, k=s1, fur=.1); st = st + f * trunk * .6 - V(0, trunk * .8, 0)
    if face: b.ball("head", hd + f * skull * .92 - up * skull * .05, (skull * .62 * wide, skull * .66, skull * .50), k=skull * .2, skin=1, fur=0)
    if square: b.ball("head", st - f * s1 * .1, (s1 * .98, s1 * 1.12, s1 * square), k=s1 * .5, fur=.2 * fur)
    if nose: b.ball("head", st + f * s1 * .75 + up * s1 * .35, (nose * 1.25, nose * .8, nose * .8), k=nose * .5, dark=1, skin=1, fur=0)
    ec = hd + f * skull * (.35 + eyef * 1.1) + up * skull * (eyeh + .1); ex = V(skull * .60 * wide, 0, 0)
    for s in (1, -1): b.ball("head", ec + ex * s * 1.0, eyer * 1.7, k=eyer * 1.4, dark=.30, fur=.05)
    lo_, hi_ = 0.0, skull * 2.2   # walk outwards until the skin is found
    side = ec * 1.0 + f * eyer * .3
    for _ in range(26):
        mid_ = (lo_ + hi_) / 2
        if field((side + V(mid_, 0, 0))[None], b.prims)[0] < 0: lo_ = mid_
        else: hi_ = mid_
    eye(b, side + V(lo_ - eyer * .42, 0, 0), eyer)
    # ears
    ew, el, er = ear
    if el > 0:
        for s, sd in ((1, "r"), (-1, "l")):
            en = "ear_" + sd; base = hd + up * skull * .62 + V(s * skull * .58 * wide, 0, 0) - f * skull * .05
            d = (up * 1.0 + V(s * ear_out, 0, 0) - f * earfold); d /= np.linalg.norm(d); b.bone(en, "head", base)
            m = base + d * el * .42
            zx = np.cross(d, f); zx /= np.linalg.norm(zx); zz = np.cross(zx, d); Rm = np.stack([zx, d, zz], 1)
            b.ball(en, m, (ew, el * .62, max(ew * .34, L / detail * 1.5)), k=ew * .5, rot=Rm, dark=.55 * tipdark, fur=.25)
            b.ball(en, m + f * ew * .42 + d * el * .02, (ew * .66, el * .46, ew * .34), k=ew * .25, rot=Rm, sub=True)
    if tuft:
        for s, sd in ((1, "r"), (-1, "l")):
            root = hd + f * skull * .35 + up * skull * .72 + V(s * skull * .42, 0, 0); b.bone("tuft_" + sd, "head", root)
            b.cone("tuft_" + sd, root, root + up * skull * (.28 + tuft) + V(s * skull * .16, 0, 0), skull * .24, skull * .07, k=skull * .2, fur=.6 * fur)
    # tail
    p = hp + V(0, br * .45, br * 1.0); a = tlift; prev = "hips"; n = 9 if tail > .15 and abs(tcurl) > .1 else 6
    tcurl = tcurl * 5 / n
    for i in range(n if tail > .02 else 0):
        q = p + V(0, np.sin(a), np.cos(a)) * tail / n; bn = b.bone("tail%d" % i, prev, p)
        r0 = t0 + (t1 - t0) * i / n; r1 = t0 + (t1 - t0) * (i + 1) / n
        b.cone(bn, p, q, r0, r1, k=r0 * .5, dark=(1. if i == n - 1 else .0) * tipdark, fur=fur * .9, flat=tailflat)
        p, prev, a = q, bn, a + tcurl
    # legs: x offset, joints
    for front in (1, 0):
        root = ch if front else hp; H = root[1]; r = arm if front else leg; R_ = cr if front else br; par = "chest" if front else "hips"
        for s, sd in ((1, "r"), (-1, "l")):
            n = ("f" if front else "h") + sd; x = R_ * .62 * squat; out = sprawl * H
            if front:
                A = root + V(x * s, -cr * .25, cr * .1); 
                B = V((x + out * .9) * s, H * (.52 - .10 * sprawl), root[2] + H * .10); C = V((x + out * 1.0) * s, H * .13, root[2] - H * .02); 
            else:
                A = root + V(x * s, -br * .15, 0)
                B = V((x + out * .9) * s, H * (.52 - .08 * sprawl), root[2] - H * .10); C = V((x + out * 1.0) * s, H * hock, root[2] + H * .13)
            D = V(C[0], paw * .75, C[2] - (H * .03 if front else H * .10)); pl = pawl * (fpaw if front else 1.); E = D + V(out * .15 * s, -paw * .1, -pl)
            b.bone(n + "1", par, A); b.bone(n + "2", n + "1", B); b.bone(n + "3", n + "2", C); b.bone(n + "4", n + "3", D)
            b.ball(n + "1", A * .72 + B * .28, V(r * 1.15, H * .19, r * (2.0 if not front else 1.6)), k=r * 1.6, fur=fur)
            b.cone(n + "1", A, B, r * 1.6, r * 1.06, k=r * 1.3, fur=fur * .8)
            b.cone(n + "2", B, C, r * 1.02 * bulk, r * .70 * bulk, k=r * .8, dark=footdark * .4, fur=fur * .45)
            b.cone(n + "3", C, D, r * .70 * bulk, r * .66 * bulk, k=r * .7, dark=footdark * .7, fur=.25 * fur)
            b.ball(n + "4", D * .5 + E * .5 + V(0, paw * .1, 0), (paw * 1.0, paw * .68, pl * .62 + paw * .3), k=paw * .5, dark=footdark, fur=.15)
            for i in range(digits):
                o = (i - (digits - 1) / 2) / max(1, digits - 1); T = E + V(o * paw * 1.7, -paw * .12, abs(o) * paw * .5)
                b.ball(n + "4", T, (paw * .32, paw * .36, paw * .62), k=paw * .18, dark=footdark, fur=toefur)
                if toes: spike(b, n + "4", T + V(0, 0, paw * .3), V(o * toes * 1.1, -T[1] + paw * .12, -toes * (1. if front else 1.35) * (1 - abs(o - .12 * s) * .7)), paw * .30, mat=0, dark=.1)     # long thin toes
                elif claws: spike(b, n + "4", T + V(0, 0, -paw * .45), V(0, -paw * .35, -claws), paw * .17, dark=.7)
    if shell:
        kind, sx, sy, sz, off = shell
        c = top(.5) + V(0, off, 0); b.ball("spine", c, (sx, sy, sz), k=.012 * L / .3, skin=2, fur=0)
        if kind == "flat": b.ball("spine", c - V(0, sy * .55, 0), (sx * .95, sy * .35, sz * .97), k=.02 * L, skin=2, fur=0)
    if crest:
        for i in range(16): spike(b, ["neck", "chest", "spine", "hips"][i // 4], top(-.15 + i * .075) + V(0, (cr * deep * .80 if i > 2 else nr * 1.1) - crest * .1, 0), V(0, crest, crest * .7), crest * .22, dark=.6)
    if tufts:      # bunches of thorn-like scales on both sides of the neck
        for s in (1, -1):
            for i in range(9): spike(b, "neck" if i < 5 else "chest", nb + V(s * nr * (.80 + .10 * (i % 3)), nr * (.45 - .45 * (i % 3)), (i // 3 - 1) * nr * .55), V(s * tufts, tufts * (.5 - .3 * (i % 3)), tufts * .5), tufts * .20, mat=0, dark=.2, n=4)
    if tusk: 
        for s in (1, -1): spike(b, "jaw", sb + f * snout * .55 + V(s * s0 * .8, -s0 * .5, 0), V(s * tusk * .3, -tusk, 0), tusk * .22, dark=0)
    if antler:   # single spikes without branches, leaning back, as brocket deer wear them
        for s in (1, -1): spike(b, "head", hd + up * skull * .66 + V(s * skull * .36, 0, 0), up * antler + V(s * skull * .25, 0, antler * .5), .0115, dark=0, n=8)
    if whisk:
        for s in (1, -1):
            for i in range(6): spike(b, "head", st - f * s1 * .5 + V(s * s1 * .95, (i % 3 - 1) * s1 * .3, 0), V(s * whisk, (i % 3 - 1.2) * whisk * .3, whisk * (.1 + .12 * (i // 3))), whisk * .006, dark=0, n=3)
    return b, detail

CAT = dict(L=.44, sh=.36, hh=.39, cr=.080, br=.074, deep=1.35, neck=.13, np_=.62, nr=.055, skull=.058, wide=1.04, snout=.026, s0=.037, s1=.028, drop=.14, ear=(.028, .046, .5), ear_out=.75, tail=.34, t0=.021, t1=.015, tlift=-1.0, tcurl=.22,
           leg=.032, arm=.030, paw=.027, pawl=.045, eyer=.0118, eyef=.55, eyeh=.22, claws=0, whisk=.085, footdark=.12, nose=.0085, jowl=1.05)
def cat(**k): d = dict(CAT); d.update(k); return quad(**d)
def dog(brush=.026, **k):
    """A dog's tail: thin at the root, bushy in the middle."""
    b, detail = cat(**k); tails = [q for q in b.prims if str(q["bone"]).startswith("tail")]; n = len(tails)
    for i, q in enumerate(tails): q["ra"] += brush * np.sin(np.pi * (i / n) ** .8); q["rb"] += brush * np.sin(np.pi * ((i + 1) / n) ** .8)
    return b, detail
RODENT = dict(fpaw=.45, L=.34, sh=.21, hh=.27, cr=.075, br=.092, deep=1.15, neck=.05, np_=.35, nr=.055, skull=.052, wide=.9, snout=.055, s0=.036, s1=.022, drop=.32, ear=(.020, .024, .5), tail=.02, leg=.024, arm=.017, paw=.013, pawl=.05, hock=.16, eyer=.0095, eyef=.35, eyeh=.35, digits=3, rump=1.15, whisk=.05, footdark=.6, claws=.008)
def rod(**k): d = dict(RODENT); d.update(k); return quad(**d)
def rat(**k):
    """The long tail is one bare round tube, half skin and half back colour: too thin for the soft body, which would need a far finer mesh."""
    b, detail = rod(**k); tails = [q for q in b.prims if str(q["bone"]).startswith("tail")]; b.prims = [q for q in b.prims if not str(q["bone"]).startswith("tail")]
    q = tails[0]; pts, rad, bones = [q["a"] + (q["a"] - q["b"]) * .5], [q["ra"] * 1.25], ["hips"]
    for i, q in enumerate(tails):
        pts += [q["a"], (q["a"] + q["b"]) / 2]; rad += [q["ra"], (q["ra"] + q["rb"]) / 2]; bones += [("hips" if i == 0 else tails[i - 1]["bone"], q["bone"], .5), q["bone"]]
    pts.append(tails[-1]["b"]); rad.append(tails[-1]["rb"] * .6); bones.append(tails[-1]["bone"])
    tube(b, bones, pts, rad, mat=.165, n=9); return b, detail
def armoured(front=(.150, -.085, .083), rear=(.166, .165, .098), wide=1.13, rim=.098, dig=.030, **k):
    """An armadillo: a shell from shoulder to rump that hangs over the flanks. front, rear = height, place, radius of the shell; dig = longest claw.
    It is painted as body, so that a coat can draw its small plates, bands and pale rim."""
    b, detail = rod(**{**dict(fur=0, whisk=0, digits=4, footdark=.2, nose=.008), **k})
    down = V(0, -.034, .0)      # the tail comes out from under the shell
    b.bones = [(n, pa, q + down if n.startswith("tail") else q) for n, pa, q in b.bones]
    for q in b.prims:
        if str(q["bone"]).startswith("tail"): q["a"] = q["a"] + down; q["b"] = q["b"] + down
    f, r = V(0, front[0], front[1]), V(0, rear[0], rear[1])
    b.prims.append(dict(t="e", bone=("chest", "hips"), a=f, b=r, c=(f + r) / 2, r=np.ones(3) * ((r - f)[2] / 2 + rear[2]), of=[
                            dict(t="c", a=f, b=r, ra=front[2], rb=rear[2], flat=wide, k=.01, sub=False), dict(t="e", c=(f + r) / 2 + V(0, .012, 0), r=V(rear[2] * wide * .98, rear[2] * 1.10, .165), k=.05, rot=None, sub=False)],      # the back is arched
                        rim=lambda p: rim + .55 * (p[:, 2] - .03) ** 2 - p[:, 1], k=.004, dark=0, skin=0, fur=0, rot=None, sub=False))
    for n in ("fr4", "fl4"):
        paw = k.get("paw", RODENT["paw"]); E = b.pos(n) + V(0, -paw * .1, -k.get("pawl", RODENT["pawl"]) * k["fpaw"])
        for x, l in ((0, 1.), (-.6, .62), (.6, .62)): spike(b, n, E + V(x * paw, paw * .25, 0), V(0, -paw * .55, -dig * l), paw * (.34 if x == 0 else .24), dark=.5)
    return b, detail
HOOF = dict(L=.62, sh=.62, hh=.68, cr=.125, br=.125, deep=1.2, neck=.27, np_=.75, nr=.062, skull=.062, wide=.88, snout=.13, s0=.040, s1=.025, drop=.45, ear=(.032, .07, .5), ear_out=1.1, tail=.10, t0=.018, t1=.012, tlift=-.8, leg=.036, arm=.030, paw=.020, pawl=.022, hock=.36, eyer=.015, eyef=.35, eyeh=.25, digits=2, footdark=.8, nose=.016)
def hoof(**k): d = dict(HOOF); d.update(k); return quad(**d)
def shift(b, bone, d):
    """Moves a small part, such as an ear, together with its bone."""
    b.bones = [(n, pa, q + d if n == bone else q) for n, pa, q in b.bones]
    for q in b.prims:
        if q["bone"] == bone: q["c"] = q["c"] + d
def paca():
    """A paca: a heavy, blunt head with swollen cheeks and round ears, on a barrel of a body."""
    b, d = rod(L=.40, sh=.21, hh=.245, cr=.102, br=.112, deep=1.12, hump=.022, neck=.085, np_=-.12, nr=.080, skull=.074, wide=.92, snout=.054, s0=.062, s1=.045, drop=.36, jowl=1.18, ear=(.024, .040, .5), ear_out=.9, leg=.029, arm=.024, bulk=1.05, paw=.017, eyer=.0125, eyef=.40, eyeh=.36, nose=.014, whisk=.075, claws=.010, detail=84)
    for s, n in ((1, "ear_r"), (-1, "ear_l")): shift(b, n, V(.004 * s, .022, .0))
    return b, d
def pig(**k):
    """A peccary: a long wedge of a head that ends in a flat snout disc, upright ears, and thin legs under a bristly body."""
    b, d = hoof(**k); f = V(0, -np.sin(k["drop"]), -np.cos(k["drop"])); up = V(0, f[2] * -1, f[1])
    disc = next(q for q in b.prims if q["dark"] == 1 and q["skin"] == 1); r = k["s1"]
    disc.update(c=disc["c"] - up * r * .30 + f * r * .12, r=V(r * 1.12, r * 1.05, r * .34), rot=np.stack([V(1, 0, 0), up, -f], 1), k=r * .3, dark=.6)
    for s in (1, -1): b.ball("head", disc["c"] + f * r * .34 + V(s * r * .42, 0, 0), r * V(.20, .30, .30), k=r * .1, sub=True)
    for n in ("ear_r", "ear_l"): shift(b, n, V(0, .035, 0))
    for q in b.prims:
        if str(q["bone"])[:2] in ("fr", "fl", "hr", "hl"): q["fur"] *= {"1": .6, "2": .3, "3": .1, "4": .0}[q["bone"][2]]
    return b, d
MONK = dict(face=1., L=.26, sh=.25, hh=.27, cr=.062, br=.052, deep=1.15, neck=.05, np_=.75, nr=.036, skull=.043, wide=.98, snout=.012, s0=.023, s1=.017, drop=.10, ear=(.013, .017, .5), ear_out=1.6, tail=.42, t0=.013, t1=.009, tlift=.3, tcurl=.42, leg=.021, arm=.019, paw=.011, pawl=.05, hock=.10, eyer=.0072, eyef=.62, eyeh=.12, digits=4, footdark=.6, nose=.006, jowl=.7)
def monk(**k): d = dict(MONK); d.update(k); return quad(**d)
LIZ = dict(L=.17, sh=.055, hh=.055, cr=.026, br=.026, deep=.85, neck=.03, np_=.15, nr=.020, skull=.018, wide=1., snout=.026, s0=.014, s1=.007, drop=.05, ear=(0, 0, 0), tail=.36, t0=.016, t1=.002, tlift=-.10, tcurl=.02, leg=.0085, arm=.0075, paw=.0050, pawl=.018, hock=.2, sprawl=1.0, eyer=.0035, eyef=.4, eyeh=.45, fur=0, digits=5, claws=.005, nose=0, footdark=.1, tipdark=.2, whisk=0, detail=150)
def liz(**k): d = dict(LIZ); d.update(k); return quad(**d)
def anole(**k):
    """A slim lizard with its throat fan half open: a thin half disc under throat and neck."""
    b, detail = liz(**k); hd = b.pos("head"); y0, z0, z1 = hd[1] - .008, hd[2] - .020, hd[2] + .045
    g = [[V(0, y0 - .001 * x * 5 - .030 * u * np.sin(np.pi * x) ** .7, z0 + (z1 - z0) * x + .006 * u) for x in np.linspace(0, 1, 13)] for u in np.linspace(0, 1, 5)]
    sheet(b, g, ["head"] * 5 + ["neck"] * 8, thick=.0004); return b, detail

def frog(L=.052, cr=.019, br=.017, skull=.0185, wide=1.15, eyer=.0052, leg=.0072, arm=.0048, pad=.0026, long=1., low=0., web=0., toes=4, eyex=.78, eyey=.58, snout=0., detail=92):
    b = Body(); hp, ch, hd = V(0, .015 - low * .004, L * .42), V(0, .029 - low * .008, -L * .22), V(0, .036 - low * .010, -L * .52)
    b.bone("hips", None, hp); b.bone("spine", "hips", hp * .6 + ch * .4); b.bone("chest", "spine", ch); b.bone("neck", "chest", hd * .6 + ch * .4); b.bone("head", "neck", hd); b.bone("jaw", "head", hd + V(0, -.006, -.004))
    b.cone(("hips", "chest"), hp, ch, br * .72, cr * .95, k=.012, fur=0); b.ball("spine", hp * .45 + ch * .55 + V(0, -.004, 0), (cr * 1.02, cr * .80, L * .42), k=.012, fur=0)
    b.ball("head", hd + V(0, .001, -.003), (skull * wide, skull * .70, skull * 1.05), k=.010, fur=0); b.ball("jaw", hd + V(0, -.0065, -.004), (skull * wide * .92, skull * .42, skull * .98), k=.004, fur=0)
    for s in (1, -1): b.ball("head", hd + V(s * skull * (eyex - .12) * wide, skull * (eyey - .06), -skull * .22), eyer * 1.22, k=.004, dark=.1, fur=0)
    if snout: b.cone("head", hd, hd + V(0, -.0008, -snout), skull * .66, skull * .42, k=.006, fur=0, flat=wide * 1.1)
    eye(b, hd + V(skull * eyex * wide, skull * eyey, -skull * .34), eyer * 1.02)
    for s, sd in ((1, "r"), (-1, "l")):
        A = hp + V(.009 * s, .002, .002); B = hp + V(.026 * s, .010, -.030 * long); C = hp + V(.021 * s, -.004, .010); D = V(.027 * s, .0035, hp[2] - .012); E = V(.036 * s, .0015, hp[2] - .034 * long); n = "h" + sd
        for i, (q, pa) in enumerate(zip((A, B, C, D), ("hips", n + "1", n + "2", n + "3"))): b.bone(n + str(i + 1), pa, q)
        b.cone(n + "1", A, B, leg * 1.25, leg * .82, k=.005, fur=0); b.cone(n + "2", B, C, leg * .80, leg * .55, k=.002, fur=0); b.cone(n + "3", C, D, leg * .5, leg * .42, k=.002, fur=0)
        for i in range(toes):
            T = E + V((i - 1) * .0065 * s * 3 / (toes - 1), 0, abs(i - 1.7) * .005); b.cone(n + "4", D, T, leg * .33, leg * .15, k=.0014, fur=0, dark=.12); b.ball(n + "4", T, (pad, pad * .6, pad), k=.001, fur=0)
        A = ch + V(.013 * s, -.006, .002); B = ch + V(.024 * s, -.013, .008); C = V(.021 * s, .006, ch[2] - .004); D = V(.021 * s, .003, ch[2] - .007); n = "f" + sd
        for i, (q, pa) in enumerate(zip((A, B, C, D), ("chest", n + "1", n + "2", n + "3"))): b.bone(n + str(i + 1), pa, q)
        b.cone(n + "1", A, B, arm * 1.15, arm * .85, k=.005, fur=0); b.cone(n + "2", B, C, arm * .85, arm * .62, k=.002, fur=0); b.cone(n + "3", C, D, arm * .62, arm * .6, k=.002, fur=0)
        for i in range(4):
            T = D + V((i - 1.3) * .005 * s, -.0015, -.010 + abs(i - 1.5) * .003); b.cone(n + "4", D, T, arm * .42, arm * .24, k=.0014, fur=0, dark=.12); b.ball(n + "4", T, (pad, pad * .6, pad), k=.001, fur=0)
    return b, detail

SHAPES = {
    "cat": lambda: cat(toefur=.2), "cat_slim": lambda: cat(toefur=.2, nose=.0120, eyef=.72, L=.42, cr=.068, br=.062, sh=.31, hh=.33, tail=.46, t0=.022, t1=.018, skull=.049, eyer=.0135),
    "cat_long": lambda: cat(toefur=.2, nose=.0125, eyef=.68, L=.46, sh=.27, hh=.30, cr=.062, br=.058, neck=.13, nr=.045, skull=.041, snout=.030, ear=(.020, .024, .5), tail=.46, eyer=.0085),
    "cat_puma": lambda: cat(L=.46, sh=.38, hh=.43, cr=.080, br=.074, skull=.050, tail=.46, t0=.021, t1=.018, eyer=.0095, ear=(.024, .036, .5), toefur=.2, nose=.0130, eyef=.72),
    "cat_heavy": lambda: cat(L=.46, sh=.35, hh=.35, cr=.100, br=.090, deep=1.3, nr=.078, neck=.11, skull=.072, wide=1.1, snout=.038, s0=.044, s1=.031, leg=.045, arm=.047, paw=.038, pawl=.05, tail=.28, t0=.022, t1=.016, eyer=.0105, ear=(.028, .036, .5), jowl=1.15, toefur=.2, nose=.0155),
    "tayra": lambda: cat(L=.46, sh=.24, hh=.27, cr=.060, br=.058, neck=.14, nr=.050, skull=.043, snout=.045, s0=.029, s1=.018, ear=(.017, .016, .5), ear_out=1.1, tail=.38, t0=.027, t1=.020, eyer=.0065, claws=.012, digits=5, footdark=.7, nose=.009),
    "dog": lambda: dog(L=.46, sh=.33, hh=.34, cr=.078, br=.070, np_=.72, skull=.048, snout=.082, s0=.030, s1=.017, ear=(.025, .032, .5), tail=.36, t0=.020, t1=.010, tlift=-.95, tcurl=.10, leg=.023, arm=.021, paw=.020, eyer=.0072, claws=.010, footdark=.6, nose=.011, whisk=.03),
    "raccoon": lambda: cat(L=.38, sh=.29, hh=.33, cr=.072, br=.079, deep=1.25, neck=.095, np_=.48, nr=.055, skull=.053, wide=1.08, snout=.056, s0=.030, s1=.014, ear=(.023, .033, .5), ear_out=.9, tail=.36, t0=.029, t1=.022, leg=.027, arm=.024, paw=.022, eyer=.0085, digits=5, claws=.010, footdark=.8, nose=.011, hock=.14, pawl=.060, detail=100),
    "coati": lambda: cat(L=.40, sh=.25, hh=.30, cr=.074, br=.078, neck=.10, skull=.044, snout=.105, s0=.028, s1=.013, drop=.10, ear=(.015, .017, .5), ear_out=1.0, tail=.56, t0=.027, t1=.015, tlift=1.28, tcurl=.03, muzzledark=.55, eyer=.0068, digits=5, claws=.020, footdark=.8, nose=.012, hock=.14, pawl=.055),
    "otter": lambda: cat(L=.56, sh=.16, hh=.165, cr=.074, br=.078, deep=1.0, hump=.012, neck=.12, np_=.22, nr=.066, skull=.050, wide=1.14, snout=.024, s0=.036, s1=.028, ear=(.012, .012, .5), ear_out=1.6, tail=.42, t0=.056, t1=.016, tlift=-.22, tcurl=.03, tipdark=.4, tailflat=1.55, leg=.028, arm=.026, paw=.034, pawl=.055, eyer=.0068, eyeh=.45, digits=5, footdark=.35, nose=.012, whisk=.065),
    "opossum": lambda: (bare_tail(rod(L=.28, sh=.145, hh=.165, cr=.060, br=.068, hump=.012, neck=.055, nr=.048, snout=.074, s0=.032, s1=.012, skull=.044, ear=(.025, .032, .5), ear_out=1.1, tail=.38, t0=.015, t1=.006, tlift=-.3, tcurl=.08, eyer=.0085, digits=5, footdark=.7, nose=.009, whisk=.05)[0]), 112),
    "mouse_opossum": lambda: (bare_tail(rod(L=.22, sh=.115, hh=.135, cr=.046, br=.050, hump=.010, snout=.044, s0=.026, s1=.010, skull=.041, ear=(.028, .034, .5), ear_out=1.3, tail=.50, t0=.010, t1=.0035, tlift=-.2, tcurl=.15, eyer=.0130, digits=5, footdark=.1, nose=.007, whisk=.06)[0], 2), 118),
    "rat": lambda: rat(L=.20, sh=.100, hh=.125, cr=.042, br=.051, neck=.045, nr=.035, skull=.032, wide=.95, snout=.040, s0=.022, s1=.010, ear=(.017, .025, .5), ear_out=.95, tail=.37, t0=.0075, t1=.0030, tlift=-.35, tcurl=.07, leg=.016, arm=.0105, paw=.0085, pawl=.036, eyer=.0078, digits=4, footdark=.1, nose=.006, whisk=.055, detail=80),
    "tapeti": lambda: rod(L=.24, sh=.145, hh=.17, cr=.058, br=.078, deep=1.2, neck=.05, np_=.75, nr=.046, skull=.041, wide=.88, snout=.030, s0=.031, s1=.019, drop=.30, ear=(.017, .074, .5), ear_out=.32, earfold=.55, tail=.03, t0=.020, t1=.014, tlift=.4, leg=.024, arm=.015, paw=.0125, pawl=.055, hock=.12, eyer=.0110, eyef=.35, eyeh=.32, footdark=.05, tipdark=.6, claws=0, nose=.006, whisk=.05),
    "agouti": lambda: rod(L=.34, sh=.240, hh=.292, cr=.076, br=.086, rump=1.03, neck=.075, np_=.55, nr=.054, skull=.058, snout=.056, s0=.042, s1=.027, ear=(.021, .031, .5), ear_out=.7, leg=.021, arm=.016, paw=.012, pawl=.045, hock=.32, eyer=.0110),
    "acouchi": lambda: rod(L=.34, sh=.225, hh=.272, cr=.076, br=.084, rump=1.03, neck=.065, np_=.55, nr=.054, skull=.061, snout=.052, s0=.042, s1=.026, ear=(.022, .031, .5), ear_out=.8, tail=.14, t0=.0085, t1=.0075, tlift=.65, tipdark=0, leg=.021, arm=.016, paw=.012, pawl=.045, hock=.32, eyer=.0125),
    "paca": lambda: paca(),
    "capybara": lambda: rod(L=.62, sh=.40, hh=.45, cr=.165, br=.172, deep=1.22, rump=1.05, neck=.12, np_=.50, nr=.122, skull=.092, wide=.86, snout=.095, s0=.092, s1=.074, square=.70, jowl=1., drop=.10, ear=(.032, .070, .5), leg=.050, arm=.042, paw=.034, pawl=.07, hock=.2, eyer=.0120, eyeh=.55, digits=3, nose=.024, whisk=.05),
    "armadillo": lambda: armoured(L=.32, sh=.132, hh=.155, cr=.064, br=.074, skull=.032, snout=.092, s0=.023, s1=.0095, drop=.42, neck=.055, nr=.032, ear=(.015, .050, .5), ear_out=.28, tail=.44, t0=.026, t1=.003, tlift=-.62, tcurl=.13, tipdark=.35, fpaw=.8, leg=.022, arm=.019, claws=.014, eyer=.0048, eyef=.30),
    "armadillo_broad": lambda: armoured(front=(.146, -.080, .092), rear=(.154, .165, .104), wide=1.20, rim=.092, dig=.075, L=.32, sh=.130, hh=.140, cr=.072, br=.080, skull=.038, snout=.066, s0=.029, s1=.0165, drop=.40, neck=.05, nr=.040, ear=(.016, .021, .5), ear_out=1.0, tail=.33, t0=.026, t1=.004, tlift=-.55, tcurl=.13, tipdark=.35, fpaw=.9, leg=.027, arm=.027, paw=.017, claws=.014, eyer=.0046, eyef=.30),
    "giant_anteater": lambda: anteater(),
    "tamandua": lambda: tamandua(), "sloth": lambda: sloth(), "monkey_small": lambda: squirrel_monkey(), "marmoset": lambda: marmoset(), "night_monkey": lambda: night_monkey(), "capuchin": lambda: monk(sh=.21, hh=.235, neck=.055, np_=.95, skull=.047, drop=.04, snout=.010, jowl=.85, tail=.40, t0=.014, t1=.010, tlift=.95, tcurl=-.40, tuft=.25, footdark=.15, tipdark=.4, toefur=.2, eyer=.0066, eyef=.74), "saki": lambda: monk(cr=.070, br=.062, nr=.056, neck=.04, skull=.045, tail=.42, t0=.030, t1=.028, tcurl=.06, tlift=-.6, ear=(0, 0, 0), fur=2.), "silky_anteater": lambda: silky_anteater(),
    "uakari": lambda: monk(cr=.072, br=.064, nr=.050, skull=.046, tail=.13, t0=.022, t1=.018, tcurl=0, fur=1.8, ear=(.016, .022, .5)),
    "howler": lambda: howler(), "woolly": lambda: woolly(),
    "spider_monkey": lambda: spider_monkey(),
    "kinkajou": lambda: cat(L=.35, sh=.165, hh=.185, cr=.066, br=.070, deep=1.15, neck=.055, np_=.40, nr=.052, skull=.050, wide=1.10, snout=.024, s0=.031, s1=.019, drop=.18, ear=(.020, .026, .5), ear_out=1.3, tail=.54, t0=.024, t1=.015, tlift=-.15, tcurl=.24, tipdark=.25, leg=.029, arm=.027, paw=.023, pawl=.042, hock=.14, eyer=.0140, eyef=.60, eyeh=.18, digits=5, claws=.012, footdark=.25, nose=.013, whisk=.05),
    "deer": lambda: hoof(L=.60, sh=.60, hh=.67, cr=.125, br=.132, deep=1.28, hump=.025, neck=.22, np_=.72, nr=.068, skull=.066, snout=.125, s0=.044, s1=.025, drop=.50, ear=(.034, .088, .5), leg=.034, arm=.028, bulk=.62, paw=.022, pawl=.026, rump=1.15, tail=.12, t0=.022, tipdark=0, nose=.021, antler=.095), "peccary": lambda: pig(L=.41, sh=.40, hh=.395, cr=.124, br=.116, deep=1.36, hump=.03, neck=.13, np_=-.12, nr=.101, skull=.088, wide=.80, snout=.150, s0=.070, s1=.036, drop=.50, jowl=1.05, ear=(.028, .060, .5), ear_out=.6, tail=.02, leg=.029, arm=.026, bulk=.72, paw=.018, pawl=.022, hock=.32, eyer=.0095, nose=.026, fur=1.6, neckfur=1.35, detail=88),
    "tapir": lambda: hoof(L=.90, sh=.78, hh=.84, cr=.235, br=.245, deep=1.2, neck=.28, np_=.55, nr=.170, skull=.115, wide=.78, snout=.200, s0=.085, s1=.045, drop=.38, trunk=.095, ear=(.040, .062, .5), ear_out=.6, tail=.07, t0=.022, t1=.015, leg=.078, arm=.070, paw=.050, pawl=.05, hock=.30, eyer=.0130, digits=3, nose=0, fur=.35),
    "lizard": lambda: liz(L=.175, sh=.050, hh=.052, cr=.024, br=.025, deep=.95, neck=.040, nr=.0205, skull=.0185, wide=.92, snout=.034, s0=.0150, s1=.0068, tail=.52, t0=.019, t1=.0018, leg=.0100, arm=.0072, pawl=.016, jowl=.95, toes=.024, detail=170), "gecko": lambda: gecko(), "anole": lambda: anole(cr=.0175, br=.0170, leg=.0075, arm=.0066, tail=.38, t0=.010, t1=.0015, skull=.016, snout=.030, sh=.055, hh=.060, deep=1.1), "gecko_broad": lambda: gecko(True), "treerunner": lambda: liz(L=.135, sh=.044, hh=.044, cr=.021, br=.020, deep=.85, squat=1.6, neck=.022, np_=.25, nr=.019, skull=.0215, wide=1.12, snout=.017, s0=.0165, s1=.0095, jowl=1.1, tail=.31, t0=.0125, t1=.0016, leg=.0090, arm=.0082, sprawl=1.35, pawl=.014, toes=.027, crest=.0055, tufts=.008, eyer=.0042),
    "tegu": lambda: liz(cr=.034, br=.036, neck=.045, nr=.027, skull=.021, snout=.036, s0=.019, s1=.010, tail=.34, t0=.025, t1=.003, sh=.07, hh=.07, leg=.013, arm=.011),
    "iguana": lambda: iguana(),
    "caiman": lambda: caiman(),
    "tortoise": lambda: liz(L=.24, sh=.10, hh=.10, cr=.055, br=.055, neck=.085, np_=.25, nr=.022, skull=.026, snout=.012, s0=.018, s1=.011, tail=.03, t0=.010, t1=.004, leg=.026, arm=.024, paw=.020, pawl=.016, sprawl=.35, digits=4, claws=.008, eyer=.0050, shell=("flat", .125, .105, .180, .030)),
    "turtle": lambda: liz(L=.24, sh=.055, hh=.055, cr=.045, br=.045, neck=.070, np_=.20, nr=.020, skull=.024, snout=.018, s0=.016, s1=.008, tail=.03, t0=.008, t1=.003, leg=.018, arm=.018, paw=.016, pawl=.030, sprawl=1.3, digits=4, claws=.007, eyer=.0048, shell=("flat", .135, .058, .185, .022)),
    "frog": lambda: frog(cr=.0140, br=.0135, skull=.0135, wide=1.08, eyer=.0040, leg=.0058, arm=.0038, pad=.0020, toes=5, eyex=.72, eyey=.50, snout=.0130), "treefrog": lambda: frog(cr=.0150, br=.0125, skull=.0185, wide=1.18, eyer=.0066, leg=.0056, arm=.0040, pad=.0042, long=1.15),
    "toad": lambda: frog(cr=.0250, br=.0235, skull=.0205, wide=1.35, eyer=.0050, leg=.0088, arm=.0068, pad=.0022, long=.8, low=1.),
}
exec(open(os.path.join(ROOT, "tools/animal_plans.py")).read()) if os.path.exists(os.path.join(ROOT, "tools/animal_plans.py")) else None

if __name__ == "__main__":
    from multiprocessing import Pool
    names = sys.argv[1:] or list(SHAPES)
    def go(n):
        b, d = SHAPES[n](); return n, write(n, b, d)
    with Pool(4) as p:
        path = os.path.join(ROOT, "data/shapes.json"); info = json.load(open(path)) if os.path.exists(path) else {}
        for n, (v, f, i) in p.imap_unordered(go, names): print("%-16s %6d points %6d triangles  %.4f kg" % (n, v, f, i["kg"])); info[n] = i
        json.dump(dict(sorted(info.items())), open(path, "w"), indent=0)

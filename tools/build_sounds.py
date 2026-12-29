"""Makes from mathematics the sounds that no free recording was found for. -> assets/sounds/*.ogg
Real recordings come from tools/build_recordings.py; what stands in tools/recordings.json is left alone here."""
import numpy as np, subprocess, os, sys, json
from scipy.signal import butter, sosfilt
SR = 32000; OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')
rng = np.random.default_rng(11)
T = lambda d: np.arange(int(d * SR)) / SR
def noise(d): return rng.standard_normal(int(d * SR))
def band(x, lo, hi, o=2): return sosfilt(butter(o, [lo, min(hi, SR * .48)], 'band', fs=SR, output='sos'), x)
def low(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def env(d, a=.01, r=.05):
    t = T(d); return np.minimum(1, t / a) * np.minimum(1, (d - t) / r).clip(0)
def tone(f, d, harm=(1,), vib=0., vr=6.):
    """f: list of (time share, Hz) the pitch glides through"""
    t = T(d); fr = np.interp(t / d, [p[0] for p in f], [p[1] for p in f]) * (1 + vib * np.sin(2 * np.pi * vr * t))
    ph = 2 * np.pi * np.cumsum(fr) / SR
    return sum(h * np.sin(ph * (i + 1)) for i, h in enumerate(harm))
def rough(x, hz, depth=.8):
    n = len(x); return x * (1 - depth + depth * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(hz * (1 + .15 * low(rng.standard_normal(n), 20) * 20)) / SR)))
def formant(x, fs, q=6): return sum(band(x, f * (1 - 1 / q), f * (1 + 1 / q)) for f in fs)
def at(parts, d):
    o = np.zeros(int(d * SR))
    for t, x in parts:
        i = int(t * SR); x = x[:max(0, len(o) - i)]; o[i:i + len(x)] += x
    return o
def echo(x, tail=.7, wet=.25):
    """the forest answers: a short, dark reverb"""
    n = int(tail * SR); ir = low(rng.standard_normal(n), 2600) * np.exp(-np.arange(n) / SR * 7); ir /= np.sqrt((ir ** 2).sum())
    d = np.concatenate([x, np.zeros(n)]); m = len(d) + n
    return d + wet * np.fft.irfft(np.fft.rfft(d, m) * np.fft.rfft(ir, m), m)[:len(d)]
def loop(x, f=2.):
    n = int(f * SR); w = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y
def save(name, x, peak=.8):
    x = np.asarray(x); x = x / (np.abs(x).max() + 1e-9) * peak
    p = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, name + '.ogg')], input=x.astype('<f4').tobytes())
    assert p.returncode == 0, name
S = {}
# ---------------------------------------------------------------- the air of the forest
def bed_day():
    d = 26; t = T(d); x = low(noise(d), 500) * .10 * (1 + .5 * np.sin(2 * np.pi * t / 13))
    for f, r, a in [(5200, 118, .05), (6900, 171, .035), (4300, 87, .03)]:     # cicadas swell and fade
        x += band(noise(d), f * .94, f * 1.06) * (.5 + .5 * np.sin(2 * np.pi * r * t)) * a * np.clip(np.sin(2 * np.pi * t / rng.uniform(9, 15) + rng.uniform(0, 6)), 0, 1) ** 1.5 * 3
    for i in range(34):                                                         # far birds, each phrase different
        f = rng.uniform(1500, 4200); n = rng.integers(1, 5); g = rng.uniform(.8, 1.3); a = rng.uniform(.01, .05)
        x += at([(rng.uniform(0, d - 2) if k == 0 else 0, 0 * t[:1]) for k in range(1)], d)
        s = rng.uniform(0, d - 2)
        x += at([(s + k * rng.uniform(.13, .22), low(tone([(0, f), (.5, f * g), (1, f * rng.uniform(.8, 1.2))], .11) * env(.11, .02, .05), 3500) * a) for k in range(n)], d)
    return loop(x)
def bed_night():
    d = 26; t = T(d); x = low(noise(d), 350) * .07
    for i in range(9):                                                          # crickets and katydids, each on its own beat
        f = rng.uniform(3300, 7400); beat = rng.uniform(1.1, 5.5); pulses = rng.uniform(24, 60); duty = rng.uniform(.25, .7)
        gate = low(((t * beat + rng.random()) % 1 < duty).astype(float), 60)
        x += np.sin(2 * np.pi * f * t) * gate * (.5 + .5 * np.sin(2 * np.pi * pulses * t)) * rng.uniform(.012, .04) * (.7 + .3 * np.sin(2 * np.pi * t / rng.uniform(6, 13)))
    for i in range(60):
        f = rng.choice([900, 1250, 1900, 2500]) * rng.uniform(.95, 1.05)
        x += at([(rng.uniform(0, d - 1), tone([(0, f * .9), (1, f * 1.1)], .09, (1, .3)) * env(.09, .01, .05) * rng.uniform(.01, .05))], d)
    return loop(x)
def rain():
    d = 16; x = band(noise(d), 900, 9000) * .3 + low(noise(d), 700) * .3
    x += at([(rng.uniform(0, d - .1), tone([(0, f := rng.uniform(700, 2600)), (1, f * 1.3)], .03) * env(.03, .002, .02) * rng.uniform(.05, .4)) for i in range(420)], d)
    return loop(x)
def stream():
    d = 16; x = band(noise(d), 250, 1600) * .16
    for i in range(1500):
        f = rng.uniform(350, 1500); q = rng.uniform(.02, .07)
        x += at([(rng.uniform(0, d - .1), tone([(0, f), (1, f * rng.uniform(1.1, 1.7))], q) * env(q, .004, q * .6) * rng.uniform(.02, .16))], d)
    return loop(x)
def bed_dawn():
    d = 30; x = low(noise(d), 450) * .03                                       # the dawn choir: many birds, each with its own song
    for b in range(15):
        f = rng.uniform(1300, 5200); n = rng.integers(2, 8); gap = rng.uniform(.09, .24); far = rng.uniform(.012, .06); glide = rng.uniform(.75, 1.35); up = rng.uniform(.96, 1.05); s = rng.uniform(0, 4)
        while s < d - 3:
            x += at([(s + k * gap * rng.uniform(.95, 1.05), tone([(0, f * up ** k), (.5, f * up ** k * glide), (1, f * up ** k * rng.uniform(.85, 1.15))], gap * .75, (1, .12)) * env(gap * .75, .012, gap * .3) * far) for k in range(n)], d)
            s += rng.uniform(2.5, 7)
    for i in range(3):                                                          # howler monkeys, a kilometre away
        s = rng.uniform(1, d - 9); q = rng.uniform(4, 7)
        x += at([(s, low(rough(noise(q), 48), 420, 3) * env(q, 1.5, 2.) * .22)], d)
    return loop(echo(x, .9, .35)[:int(d * SR)])
def bed_noon():
    d = 28; t = T(d); x = low(noise(d), 300) * .03
    for i in range(6):                                                          # cicadas: a dry whine that climbs, holds and falls
        f = rng.uniform(4300, 8200); s0 = rng.uniform(0, 14); per = rng.uniform(10, 19); r = rng.uniform(140, 260)
        ph = ((t + s0) % per) / per; e = np.clip(ph / .25, 0, 1) * np.clip((.8 - ph) / .2, 0, 1)
        x += (band(noise(d), f * .97, f * 1.03) * 3 + np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * r * t)) * .35) * (.55 + .45 * np.sin(2 * np.pi * r * t)) * e * rng.uniform(.03, .07)
    return loop(x)
def bed_frogs():
    d = 28; x = low(noise(d), 260) * .02
    for b in range(17):                                                         # every frog keeps its own beat and pitch
        kind = rng.integers(0, 4); beat = rng.uniform(.45, 2.8); far = rng.uniform(.012, .06); s = rng.uniform(0, 3); f = [rng.uniform(2300, 3100), rng.uniform(800, 1250), rng.uniform(420, 600), rng.uniform(1500, 1900)][kind]
        while s < d - 1:
            if kind == 0: c = tone([(0, f), (1, f * 1.1)], .06, (1, .2)) * env(.06, .008, .03)
            elif kind == 1: c = rough(tone([(0, f), (1, f * 1.3)], .17, (1, .6, .3)), 120, .6) * env(.17, .01, .06)
            elif kind == 2: c = rough(tone([(0, f), (1, f * 1.05)], .7, (1, .5, .3)), 26, .95) * env(.7, .1, .2)
            else: c = tone([(0, f), (.3, f * 1.5), (1, f)], .1, (1, .1)) * env(.1, .01, .04)
            x += at([(s, c * far)], d)
            s += beat * rng.uniform(.85, 1.2) * (4 if rng.random() < .06 else 1)
    return loop(echo(x, .6, .3)[:int(d * SR)])
def drip():
    d = 18; x = low(noise(d), 500) * .01
    for i in range(110):
        f = rng.uniform(600, 2400); q = rng.uniform(.02, .06)
        x += at([(rng.uniform(0, d - .2), (tone([(0, f * 1.4), (.3, f), (1, f * 1.2)], q, (1, .2)) + band(noise(q), 800, 5000) * .3) * env(q, .001, q * .7) * rng.uniform(.03, .3))], d)
    return loop(echo(x, .4, .2)[:int(d * SR)])
def bed_under():
    d = 22; t = T(d); x = low(noise(d), 160) * .9 * (1 + .35 * np.sin(2 * np.pi * t / 11)) + low(noise(d), 420) * .16
    for i in range(70):                                                         # bubbles, and stones that turn in the current
        f = rng.uniform(220, 700); q = rng.uniform(.03, .09)
        x += at([(rng.uniform(0, d - .2), tone([(0, f), (1, f * rng.uniform(1.2, 1.9))], q) * env(q, .008, q * .6) * rng.uniform(.01, .06))], d)
    return loop(x)
def thunder(near):
    d = 6.5; t = T(d); x = low(noise(d), 90 if not near else 160, 2) * np.interp(t, [0, .15, .9, 2.2, 3.1, 6.5], [0, 1, .5, .8, .35, 0]) * 6
    if near: x += at([(.02 + k * rng.uniform(.03, .09), band(noise(.25), 200, 5000) * env(.25, .002, .22) * rng.uniform(.4, 1)) for k in range(7)], d)
    return x * (1 + .5 * low(noise(d), 5) * 20).clip(.2, 2)
S.update(bed_day=bed_day, bed_night=bed_night, rain=rain, stream=stream, bed_dawn=bed_dawn, bed_noon=bed_noon, bed_frogs=bed_frogs, drip=drip, bed_under=bed_under, thunder_near=lambda: thunder(True), thunder_far=lambda: thunder(False))
# ---------------------------------------------------------------- voices
def growl(d, f0, f1, r, fs): return formant(rough(tone([(0, f0), (.4, f1), (1, f0 * .8)], d, [1 / (i + 1) for i in range(18)]) + noise(d) * .5, r), fs, 3) * env(d, .06, d * .4)
S['macaw'] = lambda: echo(at([(k * .42, formant(rough(tone([(0, 520), (.3, 760), (1, 480)], .36, [1 / (i + 1) ** .5 for i in range(14)]) + noise(.36) * .8, 95), [1500, 2600, 3600], 3) * env(.36, .02, .1)) for k in range(3)], 1.4))
S['toucan'] = lambda: echo(at([(k * .5, tone([(0, 900), (.3, 1250), (1, 820)], .3, (1, .35, .15)) * env(.3, .03, .12) * (1 - .05 * k)) for k in range(5)], 2.7))
S['antbird'] = lambda: echo(at([(k * .19 * (1 - k * .02), tone([(0, 2900 - 110 * k), (1, 2350 - 110 * k)], .13, (1, .1)) * env(.13, .01, .05)) for k in range(8)], 1.5))
S['hummingbird'] = lambda: at([(k * .11, tone([(0, 7800), (1, 6100)], .045) * env(.045, .004, .02)) for k in range(5)], .6)
S['kingfisher'] = lambda: echo(at([(k * .062, band(noise(.05), 2200, 5200) * env(.05, .004, .02) + tone([(0, 3400), (1, 2600)], .05) * env(.05, .004, .02) * .5) for k in range(17)], 1.2))
S['owl'] = lambda: echo(at([(p, tone([(0, 330), (.2, 390), (1, 345)], q, (1, .12)) * env(q, .06, .12)) for p, q in [(0, .22), (.36, .22), (.72, .22), (1.0, .5)]], 1.6), 1.2, .4)
S['harpy'] = lambda: echo(tone([(0, 2300), (.15, 2900), (1, 1700)], .9, (1, .25), .01, 9) * env(.9, .04, .4), 1.2, .4)
S['hoatzin'] = lambda: echo(at([(k * .55, formant(rough(noise(.4) + tone([(0, 160), (1, 120)], .4, [1] * 8), 45), [500, 1100], 3) * env(.4, .05, .2)) for k in range(3)], 1.8))
S['curassow'] = lambda: echo(at([(k * .8, tone([(0, 105), (.5, 135), (1, 98)], .7, (1, .4, .1)) * env(.7, .15, .3)) for k in range(3)], 2.5), 1.2, .3)
S['piha'] = lambda: echo(at([(0, tone([(0, 1500), (1, 2100)], .28) * env(.28, .05, .05) * .6), (.36, tone([(0, 1700), (.25, 4300), (.5, 2100), (1, 3200)], .62, (1, .25)) * env(.62, .02, .1))], 1.1), 1.6, .5)
S['tinamou'] = lambda: echo(at([(0, tone([(0, 1250), (1, 1290)], .9, (1, .05), .006, 5) * env(.9, .2, .2)), (1.05, tone([(0, 1290), (.5, 1420), (1, 1240)], .8, (1, .05), .02, 11) * env(.8, .1, .3))], 1.95), 1.6, .5)
S['frog'] = lambda: at([(k * .14, tone([(0, 2600), (1, 2900)], .06, (1, .2)) * env(.06, .008, .03)) for k in range(7)], 1.05)
S['treefrog'] = lambda: echo(at([(k * .33, rough(tone([(0, 850), (1, 1150)], .16, (1, .7, .4, .2)), 130, .6) * env(.16, .01, .06)) for k in range(3)], 1.1), .5, .2)
S['toad'] = lambda: rough(tone([(0, 520), (1, 560)], 1.7, (1, .5, .3)), 24, .95) * env(1.7, .3, .3)
S['howler'] = lambda: echo(at([(0, growl(3.4, 130, 260, 62, [420, 800, 1500])), (2.7, growl(2.4, 120, 230, 55, [400, 760, 1400]) * .8)], 5.2), 1.8, .5)
S['capuchin'] = lambda: echo(at([(k * .24, tone([(0, 1900), (.4, 2900), (1, 1700)], .17, (1, .5, .2)) * env(.17, .01, .07)) for k in range(4)], 1.1))
S['squirrelmonkey'] = lambda: echo(at([(k * .17, tone([(0, 6200), (.5, 7600), (1, 5600)], .09, (1, .2)) * env(.09, .01, .04)) for k in range(5)], .95))
S['jaguar'] = lambda: echo(at([(k * .52, growl(.42, 75, 105, 34, [300, 620, 1200]) * (.6 + .4 * np.sin(k / 6 * np.pi))) for k in range(7)], 3.8), 1.4, .35)
S['cat'] = lambda: growl(1.1, 180, 240, 48, [700, 1400, 2300])
S['peccary'] = lambda: at([(k * .21 + rng.uniform(0, .05), growl(.16, 95, 130, 40, [350, 800])) for k in range(4)] + [(1.0 + k * .07, band(noise(.02), 1500, 5000) * env(.02, .001, .01) * .4) for k in range(5)], 1.5)
S['caiman'] = lambda: echo(growl(1.9, 48, 66, 22, [120, 260, 480]), 1., .3)
S['dolphin'] = lambda: band(noise(.7), 500, 5000) * np.exp(-T(.7) * 7)
S['coati'] = lambda: at([(k * .16, tone([(0, 3300), (1, 4300)], .07, (1, .3)) * env(.07, .01, .03)) for k in range(4)], .75)
S['deer'] = lambda: band(noise(.35), 600, 4200) * np.exp(-T(.35) * 11) * np.minimum(1, T(.35) / .012)
S['rat'] = lambda: at([(k * .11, tone([(0, 7000), (1, 8800)], .05) * env(.05, .006, .02)) for k in range(3)], .4)
S['hiss'] = lambda: band(noise(1.3), 2500, 9000) * env(1.3, .25, .5)
# ---------------------------------------------------------------- your body
def step(): return at([(rng.uniform(0, .07), band(noise(q := rng.uniform(.015, .05)), rng.uniform(700, 1800), rng.uniform(3500, 9000)) * env(q, .003, q * .7) * rng.uniform(.2, 1)) for i in range(7)] + [(0, low(noise(.05), 220) * env(.05, .004, .03) * 1.2)], .16)
for i in range(5): S[f'step{i}'] = step
S['leap'] = lambda: band(noise(.4), 300, 2200) * np.sin(np.pi * T(.4) / .4) ** 2
S['land'] = lambda: at([(0, low(noise(.2), 160) * np.exp(-T(.2) * 22) * 6), (0, step()), (.04, step())], .35)
S['bite'] = lambda: at([(0, band(noise(.05), 900, 5000) * env(.05, .002, .03)), (.03, low(noise(.14), 500) * env(.14, .01, .08) * 2.5)], .25)
S['eat'] = lambda: at([(k * .38 + rng.uniform(0, .08), band(noise(.12), 400, 2600) * env(.12, .01, .06) * rng.uniform(.5, 1)) for k in range(6)], 2.5)
# The air rush belongs to the flick. The short, wet tap only comes with a catch.
S['tongue'] = lambda: band(noise(.054), 1400, 7000) * env(.054, .002, .035)
S['tongue_touch'] = lambda: at([(0, band(noise(.03), 600, 3000) * env(.03, .001, .02)), (.006, low(noise(.05), 700) * env(.05, .002, .03) * 2.0)], .064)
S['gulp'] = lambda: at([(0, tone([(0, 210), (.5, 120), (1, 260)], .16, (1, .5, .25)) * env(.16, .02, .08)), (.05, low(noise(.12), 600) * env(.12, .03, .06))], .24)
S['heart'] = lambda: at([(0, tone([(0, 62), (1, 42)], .13) * env(.13, .01, .08)), (.24, tone([(0, 52), (1, 38)], .15) * env(.15, .01, .1) * .7)], .5)
S['splash'] = lambda: band(noise(.8), 400, 6000) * np.exp(-T(.8) * 6) + at([(rng.uniform(.1, .7), tone([(0, 500), (1, 1100)], .04) * env(.04, .004, .02) * .5) for i in range(14)], .8)
def wind():
    d = 30; t = T(d); g = .45 + .3 * np.sin(2 * np.pi * t / 15) + .25 * np.sin(2 * np.pi * t / 6 + 1); x = band(noise(d), 120, 900) * g * .5      # gusts in the crowns
    return loop(x + band(noise(d), 1500, 7000) * g ** 2 * .22)                    # and the leaves that answer
S['wind'] = wind
S['flap'] = lambda: at([(0, band(noise(.13), 180, 1500) * np.sin(np.pi * T(.13) / .13) ** 1.5), (.02, band(noise(.09), 1500, 6000) * np.sin(np.pi * T(.09) / .09) ** 2 * .35)], .17)
S['buzz'] = lambda: rough(tone([(0, 205), (.3, 228), (.7, 212), (1, 196)], 1.6, [1 / (i + 1) ** .8 for i in range(14)], .02, 9), 31, .25) * np.sin(np.pi * T(1.6) / 1.6) ** 1.2
S['rustle'] = lambda: at([(rng.uniform(0, .42), band(noise(q := rng.uniform(.02, .09)), rng.uniform(1200, 2600), rng.uniform(5000, 11000)) * env(q, .006, q * .7) * rng.uniform(.2, 1)) for i in range(16)], .55)
S['crack'] = lambda: echo(at([(p, band(noise(.05), 500, 9000) * env(.05, .0008, .045) * a + low(noise(.05), 400) * env(.05, .001, .04) * a) for p, a in [(0, .6), (.11, .4), (.17, 1.), (.31, .5), (.36, .35)]], .5), .8, .3)
S['crash'] = lambda: echo(at([(0, low(noise(.35), 130) * np.exp(-T(.35) * 12) * 7)] + [(rng.uniform(0, .5), band(noise(.06), 700, 7000) * env(.06, .002, .05) * rng.uniform(.2, .9)) for i in range(22)], .8), .6, .2)
S['zap'] = lambda: rough(band(noise(.5), 300, 6000) + tone([(0, 120), (1, 100)], .5, [1] * 9) * .4, 95, .95) * env(.5, .003, .15)
S['tapir'] = S['harpy']
S['danger'] = lambda: at([(0, low(noise(.9), 90) * np.exp(-T(.9) * 5) * 7 + tone([(0, 58), (1, 44)], .9, (1, .5, .2)) * env(.9, .01, .6)), (.34, tone([(0, 52), (1, 40)], .9, (1, .5)) * env(.9, .01, .6) * .8)], 1.35)
REAL = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'recordings.json')))
S = {n: f for n, f in S.items() if n not in REAL}
for n in (sys.argv[1:] or S): save(n, S[n](), .5 if n.startswith('bed') or n == 'wind' else .8)
print(len(S), 'sounds')

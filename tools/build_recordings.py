"""Real recordings of the forest and its animals -> assets/sounds/*.ogg and docs/SOUNDS.md.
Every recording is free to use (public domain, CC0 or CC BY); who made it stands in docs/SOUNDS.md.
    python tools/build_recordings.py [names]     downloads into a folder beside the project's build, cuts, cleans and saves
Sounds that no free recording was found for are made by tools/build_sounds.py."""
import json, os, subprocess, sys, urllib.request
import numpy as np
from scipy.signal import butter, sosfiltfilt, stft, istft
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = ROOT + '/assets/sounds'; RAW = os.environ.get('RAW', ROOT + '/build/recordings'); SR = 44100
LIST = json.load(open(ROOT + '/tools/recordings.json'))

def fetch(r):
    p = os.path.join(RAW, r['file'])
    if not os.path.exists(p):
        os.makedirs(os.path.dirname(p), exist_ok=True)
        q = urllib.request.Request(r['url'], headers={'User-Agent': 'sound-build/1.0'}); open(p, 'wb').write(urllib.request.urlopen(q, timeout=90).read())
    return p
def read(p, a, d, ch):
    o = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(d), '-i', p, '-ac', str(ch), '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(o, '<f4').reshape(-1, ch).T.astype(float)
def band(x, lo, hi):
    if lo: x = sosfiltfilt(butter(4, lo, 'high', fs=SR, output='sos'), x)
    if hi and hi < SR / 2: x = sosfiltfilt(butter(4, hi, 'low', fs=SR, output='sos'), x)
    return x
def clean(x, much):
    """Takes the steady hiss and the insects behind a call away: what is there in the quiet moments is turned down."""
    f, t, z = stft(x, SR, nperseg=2048, noverlap=1536); a = np.abs(z); floor = np.percentile(a, 25, axis=1, keepdims=True)
    g = np.clip((a / (floor * 2.2 + 1e-9)) - 1, 0, 1); k = np.ones(5) / 5
    g = np.apply_along_axis(lambda v: np.convolve(v, k, 'same'), 1, g); g = np.apply_along_axis(lambda v: np.convolve(v, k, 'same'), 0, g)
    return istft(z * (1 - much + much * g), SR, nperseg=2048, noverlap=1536)[1][:len(x)]
def call(r):
    parts = []
    for a, b in r['cut']:
        x = band(read(fetch(r), max(0, a - .25), b - a + .5, 1)[0], r.get('lo', 120), r.get('hi', 0)); x = clean(x, r.get('clean', .85))
        i = int(min(a, .25) * SR); x = x[i:i + int((b - a) * SR)].copy(); n = min(len(x) // 3, int(.06 * SR)); w = np.linspace(0, 1, n); x[:n] *= w; x[-2 * n:] *= np.linspace(1, 0, len(x[-2 * n:]))
        parts += [x, np.zeros(int(r.get('gap', 0) * SR))]
    x = np.concatenate(parts); top = np.percentile(np.abs(x), 99.7); return np.tanh(x / top * .75)[None] * .85
def bed(r):
    a, b = r['cut'][0]; f = 3.; x = np.array([band(c, r.get('lo', 60), r.get('hi', 0)) for c in read(fetch(r), a, b - a, 2)])
    n = int(f * SR); w = np.linspace(0, 1, n); y = x[:, :-n].copy(); y[:, :n] = y[:, :n] * np.sqrt(w) + x[:, -n:] * np.sqrt(1 - w)      # end and beginning flow into each other
    return np.tanh(y / (np.sqrt((y ** 2).mean()) * 9)) * .8
def save(n, x, q):
    p = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', str(len(x)), '-i', '-', '-map_metadata', '-1', '-ar', '32000', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{n}.ogg'], input=x.T.astype('<f4').tobytes()); assert p.returncode == 0, n
def credits():
    s = '# Recordings\n\nReal sounds in the game, cut and cleaned from these recordings. Thank you to everyone who made them.\nThe other sounds are made by `tools/build_sounds.py`.\n\n| Sound | What | Recorded by | Licence | Source |\n|---|---|---|---|---|\n'
    for n in sorted(LIST): r = LIST[n]; s += f"| {n} | {r['what']} | {r['by']} | {r['licence']} | <{r['page']}> |\n"
    open(ROOT + '/docs/SOUNDS.md', 'w').write(s)
if __name__ == '__main__':
    for n in sys.argv[1:] or LIST:
        r = LIST[n]; save(n, bed(r) if r.get('loop') else call(r), r.get('q', 1 if r.get('loop') else 3))
    credits(); print(len(sys.argv[1:] or LIST), 'recordings')

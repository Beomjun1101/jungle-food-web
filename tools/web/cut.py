"""Cuts the game data into pieces that keep their name while their content stays the same.
A new version then only sends the few pieces that changed; the browser keeps all the others.
Usage: cut.py <folder with index.pck, index.wasm and index.js>"""
import glob, hashlib, json, os, struct, sys

SMALL, LARGE = 256 << 10, 6 << 20

def ends_of_files(b):
    """Where each packed file ends. Cuts are made only there, so a changed file never moves the others."""
    magic, form, _, _, _, flags, base = struct.unpack_from('<4s5IQ', b, 0)
    assert magic == b'GDPC', 'not a Godot pack'
    at = 32
    if form >= 3:
        at = struct.unpack_from('<Q', b, 32)[0]
    else:
        at = 32 + 64
    n = struct.unpack_from('<I', b, at)[0]
    at += 4
    out = []
    for _ in range(n):
        long = struct.unpack_from('<I', b, at)[0]
        name = b[at + 4:at + 4 + long].rstrip(b'\0').decode()
        at += 4 + long
        where, size = struct.unpack_from('<QQ', b, at)
        at += 36
        out.append((base + where if flags & 2 else where, size, name))
    return sorted(out)

def cuts(b):
    """Big files stand alone; small ones share a piece that ends where the content says so."""
    out, start = [0], 0
    for where, size, name in ends_of_files(b):
        if size > SMALL and where > start:      # what came before it is closed first
            out.append(where); start = where
        end = where + size
        if size > SMALL or end - start > LARGE or (end - start > SMALL and hashlib.sha256(name.encode()).digest()[0] < 24):
            out.append(end); start = end
    if out[-1] != len(b): out.append(len(b))
    return out

o = sys.argv[1]
read = lambda n: open(os.path.join(o, n), 'rb').read()
b, wasm = read('index.pck'), read('index.wasm')
for f in glob.glob(o + '/forest-*.bin') + glob.glob(o + '/jungle-*') + glob.glob(o + '/p-*.bin'): os.remove(f)
marks, parts = cuts(b), []
for x, y in zip(marks, marks[1:]):
    for at in range(x, y, LARGE):
        piece = b[at:min(y, at + LARGE)]
        n = 'p-%s.bin' % hashlib.sha256(piece).hexdigest()[:16]
        open(os.path.join(o, n), 'wb').write(piece)
        parts.append([n, len(piece)])
assert sum(p[1] for p in parts) == len(b)
engine = 'jungle-' + hashlib.sha256(wasm + read('index.js')).hexdigest()[:10]     # the engine itself almost never changes
for f in glob.glob(o + '/index.*'):
    if f.endswith(('.js', '.wasm')): os.rename(f, o + '/' + engine + os.path.basename(f)[5:])
page = open('tools/web/page.html').read().replace('/*PARTS*/', json.dumps(parts)[1:-1]).replace('/*WASM*/0', str(len(wasm))).replace('/*NAME*/', engine).replace('/*MB*/', str(round((len(b) + len(wasm)) / 1048576)))
open(o + '/index.html', 'w').write(page)
print('%d pieces, %.1f MB, and the engine %.1f MB' % (len(parts), len(b) / 1048576, len(wasm) / 1048576))

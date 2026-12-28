#!/bin/bash
# Usage: tools/web/build.sh <path to godot>      Makes the browser version in build/web.
# Works on a copy, with lighter models and smaller pictures, so the app keeps its full quality.
set -e
cd "$(dirname "$0")/../.."
G="$1"; W=build/web_src; O="$PWD/build/web"
mkdir -p "$W" "$O"
tar cf - --exclude=./build --exclude=./.godot --exclude=./.git --exclude=./docs --exclude=./tests --exclude=node_modules . | tar xf - -C "$W"
[ -d tools/web/node_modules ] || (cd tools/web && npm install --silent)
cp -r tools/web/node_modules "$W/tools/web/"; touch "$W/tools/.gdignore"
cd "$W"
ls assets/animals/*.glb | xargs -P 4 -n 14 node tools/web/slim.mjs 0.3 0.002
ls assets/plants/*/*.gltf | xargs -P 4 -n 4 node tools/web/slim.mjs 0.35 0.004
for f in $(grep -rl 'importer="texture"' assets --include=*.import); do
  case $f in assets/textures/*) size=1024;; *) size=512;; esac
  sed -i "s/^compress\/mode=.*/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.8/; s/^process\/size_limit=.*/process\/size_limit=$size/" "$f"
done
grep -rl 'importer="scene"' assets --include=*.import | xargs sed -i 's/^meshes\/create_shadow_meshes=.*/meshes\/create_shadow_meshes=false/'
sed -i 's/^meshes\/ensure_tangents=.*/meshes\/ensure_tangents=false/' assets/animals/*.import
"$G" --headless --path . --import > import.log 2>&1 || true
"$G" --headless --path . --export-release Web "$O/index.html" 2>&1 | grep -E "ERROR" | head || true
cd ../..
# Hosts limit the size of one file, so the game data is cut into parts and the page puts them together again.
python3 - "$O" <<'P'
import os, sys, glob, hashlib
o = sys.argv[1]; size = 16 << 20; parts = []
b = open(o + '/index.pck', 'rb').read(); wasm = open(o + '/index.wasm', 'rb').read()
# one name for one version: a browser can never mix files of two versions
name = 'jungle-' + hashlib.sha256(b + wasm + open(o + '/index.js', 'rb').read()).hexdigest()[:10]
for f in glob.glob(o + '/forest-*.bin') + glob.glob(o + '/jungle-*'): os.remove(f)
for i in range(0, len(b), size):
    n = '%s.%d.bin' % (name, i // size + 1); open(o + '/' + n, 'wb').write(b[i:i + size]); parts.append('["%s", %d]' % (n, len(b[i:i + size])))
for f in glob.glob(o + '/index.*'):
    if f.endswith(('.js', '.wasm')): os.rename(f, o + '/' + name + os.path.basename(f)[5:])
h = open('tools/web/page.html').read().replace('/*PARTS*/', ', '.join(parts)).replace('/*WASM*/0', str(len(wasm))).replace('/*NAME*/', name).replace('/*MB*/', str(round((len(b) + len(wasm)) / 1048576)))
open(o + '/index.html', 'w').write(h)
P
cp tools/web/cover.jpg "$O/"; rm -f "$O/index.pck" "$O/index.png" "$O/index.icon.png" "$O/index.apple-touch-icon.png"
ls -la "$O"

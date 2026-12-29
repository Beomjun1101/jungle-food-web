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
python3 tools/web/cut.py "$O"
cp tools/web/cover.jpg "$O/"; rm -f "$O/index.pck" "$O/index.png" "$O/index.icon.png" "$O/index.apple-touch-icon.png"
ls -la "$O"

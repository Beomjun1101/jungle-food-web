#!/bin/bash
# Gets everything that is needed to change, test and build the game on Linux (Ubuntu or Debian). Needs the internet, about 5 minutes.
# Safe to run again: it keeps what is there.      bash tools/dev/setup.sh [--no-browser]
set -e
cd "$(dirname "$0")/../.."; . tools/dev/env.sh; mkdir -p "$JUNGLE_TOOLS"
R=https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable
SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
need=; for p in unzip:unzip curl:curl xvfb-run:xvfb ffmpeg:ffmpeg python3:python3 node:nodejs npm:npm; do command -v ${p%%:*} > /dev/null || need="$need ${p##*:}"; done
python3 -c "import ensurepip" 2> /dev/null || need="$need python3-venv"
[ -e /usr/share/vulkan/icd.d/lvp_icd.x86_64.json ] || [ -e /usr/share/vulkan/icd.d/lvp_icd.json ] || need="$need mesa-vulkan-drivers libvulkan1 libgl1-mesa-dri"
[ -z "$need" ] || { $SUDO apt-get update -qq; $SUDO apt-get install -y -qq $need > /dev/null; }
if [ ! -x "$G" ]; then curl -sSfL "${R}_linux.x86_64.zip" -o "$JUNGLE_TOOLS/g.zip"; unzip -qo "$JUNGLE_TOOLS/g.zip" -d "$JUNGLE_TOOLS"; rm "$JUNGLE_TOOLS/g.zip"; fi
T=~/.local/share/godot/export_templates/4.8.stable
if [ ! -e "$T/web_nothreads_release.zip" ]; then
  mkdir -p "$T"; curl -sSfL "${R}_export_templates.tpz" -o "$JUNGLE_TOOLS/t.zip"
  unzip -qoj "$JUNGLE_TOOLS/t.zip" 'templates/version.txt' 'templates/web_*' 'templates/linux_release.x86_64' 'templates/macos.zip' 'templates/windows_release_x86_64.exe' -d "$T"; rm "$JUNGLE_TOOLS/t.zip"
fi
[ -x "$PY" ] || python3 -m venv "$JUNGLE_TOOLS/venv"
"$PY" -m pip install -q numpy scipy scikit-image pillow fonttools
[ -e "$KO_FONT" ] || { curl -sSfL https://registry.npmjs.org/@expo-google-fonts/noto-sans-kr/-/noto-sans-kr-0.4.4.tgz | tar xz -C "$JUNGLE_TOOLS" package/400Regular/NotoSansKR_400Regular.ttf; mv "$JUNGLE_TOOLS/package/400Regular/NotoSansKR_400Regular.ttf" "$KO_FONT"; rm -r "$JUNGLE_TOOLS/package"; }
(cd tools/web && npm install --silent --no-audit --no-fund)
if [ "$1" != --no-browser ] && ! node -e "require('playwright')" 2> /dev/null; then
  mkdir -p "$JUNGLE_TOOLS/node"; (cd "$JUNGLE_TOOLS/node" && npm install --silent --no-audit --no-fund playwright && npx playwright install --with-deps chromium > /dev/null)
fi
"$G" --headless --path . --import > /dev/null 2>&1 || true
"$G" --headless --path . -s tests/check_scripts.gd 2>&1 | tail -1
echo "READY.  . tools/dev/env.sh   sets \$G (Godot) and \$PY (Python)."

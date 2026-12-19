#!/usr/bin/env bash
set -euo pipefail

# Run from the trusted main checkout; arguments are absolute paths.
project=$1
site=$2
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"

release=4.5.1-stable
base="https://github.com/godotengine/godot-builds/releases/download/$release"
editor="Godot_v${release}_linux.x86_64.zip"
bundle="Godot_v${release}_export_templates.tpz"
templates="$XDG_DATA_HOME/godot/export_templates/4.5.1.stable"
fetch() {
  curl --proto '=https' --proto-redir '=https' --fail --silent --show-error --location \
    --retry 3 --connect-timeout 15 --max-time 360 "$1" --output "$work/$2"
  printf '%s  %s\n' "$3" "$work/$2" | sha256sum --check --status
}

fetch "$base/$editor" "$editor" 02ec53d1cc7dbb9cc6355393c61b9ab43d1244751a124f10248a4802830788cd
fetch "$base/$bundle" "$bundle" 1998af37f1387684e2c211cdb483daf492fc64dc6b12096bddcdca25b6910c86
unzip -q "$work/$editor" -d "$work"
mkdir -p "$templates"
# Installing only this template also makes a threaded/custom-template export fail closed.
unzip -qj "$work/$bundle" templates/web_nothreads_release.zip templates/version.txt -d "$templates"
godot="$work/Godot_v${release}_linux.x86_64"
[[ "$("$godot" --version)" == 4.5.1.stable.official.f62fdbde1 ]]
for name in LICENSE COPYRIGHT; do
  case $name in
    LICENSE) digest=b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80 ;;
    COPYRIGHT) digest=2039020f520ebd55592070ede2ef38dfbc28a6550140008da004143872789e5d ;;
  esac
  fetch "https://raw.githubusercontent.com/godotengine/godot/$release/$name.txt" "Godot-$name.txt" "$digest"
done

mkdir "$site"
mkdir "$site/3d"
cp -- index.html ./*.css ./*.js "$site/"
touch "$site/.nojekyll"
if ! "$godot" --headless --path "$project" --editor --import > "$work/import.log" 2>&1 ||
   ! "$godot" --headless --path "$project" --export-release Web "$site/3d/index.html" > "$work/export.log" 2>&1 ||
   grep -Eq '^((SCRIPT )?ERROR:)' "$work/import.log" "$work/export.log"; then
  echo 'Godot import or Web export failed; reproduce locally with the pinned editor and template.' >&2
  exit 1
fi

# Check required relative runtime files and verify the exact nonthreaded WASM.
for suffix in html js pck wasm audio.worklet.js audio.position.worklet.js; do
  test -s "$site/3d/index.$suffix"
done
grep -Fq 'src="index.js"' "$site/3d/index.html"
grep -Fq '"executable":"index"' "$site/3d/index.html"
unzip -p "$templates/web_nothreads_release.zip" godot.wasm | cmp - "$site/3d/index.wasm"
for file in index.html ./*.css ./*.js; do cmp "$file" "$site/${file##*/}"; done
for file in "$site"/3d/*; do
  case ${file##*/} in
    index.html|index.js|index.pck|index.wasm|index.audio.worklet.js|index.audio.position.worklet.js|index.png|index.icon.png|index.apple-touch-icon.png) ;;
    *) echo 'Unexpected file in Web export.' >&2; exit 1 ;;
  esac
  if grep -aqF -e "$project" -e "$site" -e "$work" "$file"; then
    echo 'Build path found in Web export.' >&2
    exit 1
  fi
done

cp -- "$work/Godot-LICENSE.txt" "$work/Godot-COPYRIGHT.txt" "$site/3d/"
cp -- "$project/fonts/LICENSE.txt" "$site/3d/Liberation-OFL.txt"
cp -- "$project/fonts/ArenaSymbols-OFL.txt" "$site/3d/ArenaSymbols-OFL.txt"
printf '%s\n' \
  'Arena din Lumea de Dincolo — Web distribution notices' \
  'Godot 4.5.1: see Godot-LICENSE.txt and Godot-COPYRIGHT.txt.' \
  'Fonts: see Liberation-OFL.txt and ArenaSymbols-OFL.txt.' \
  'Romanian synthetic voices use Piper Mihai. Model card (dataset: CC0):' \
  'https://huggingface.co/rhasspy/piper-voices/raw/main/ro/ro_RO/mihai/medium/MODEL_CARD' \
  'The speech model and training data are not included.' > "$site/3d/NOTICE.txt"

# Pages' Actions artifact uses tar; stay below its 1 GB recommended limit.
bytes=$(du -sb "$site" | cut -f1)
(( bytes < 999000000 ))
printf 'Verified Pages files: %s bytes before compression.\n' "$bytes"

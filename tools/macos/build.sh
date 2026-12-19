#!/usr/bin/env bash
# Cross-export on Linux; never imports or writes inside the supplied snapshot.
set -euo pipefail
umask 022
if (( $# != 3 )); then
    echo 'Usage: GODOT=/absolute/path/to/godot build.sh SNAPSHOT VERIFIED_INPUTS NEW_OUTPUT_DIR' >&2
    exit 2
fi
: "${GODOT:?Set GODOT to the absolute path to the official 4.5.1 editor}"
[[ "$GODOT" = /* && "$(uname -s)" = Linux ]]
snapshot=$(realpath "$1")
inputs=$(realpath "$2")
[[ -f "$snapshot/godot/project.godot" && ! -e "$snapshot/godot/.godot" && ! -e "$snapshot/godot/override.cfg" ]]
script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
out=$(realpath -m "$3")
if [[ "$out" = "$snapshot" || "$out" = "$snapshot/"* ]]; then
    echo 'Choose an output directory outside the source snapshot.' >&2
    exit 2
fi
mkdir -m 700 -- "$out"
export HOME="$out/home" XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config" XDG_CACHE_HOME="$out/cache"
mkdir -p "$HOME" "$out/stage/Licenses" "$out/check"
cd "$inputs"
sha256sum -c <<'CHECKSUMS'
8da2ef1f33ca326fb8201d5b9a0548528fcd487b5115ded692a1c59c0b640fd0  macos.zip
b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80  Godot-LICENSE.txt
2039020f520ebd55592070ede2ef38dfbc28a6550140008da004143872789e5d  Godot-COPYRIGHT.txt
CHECKSUMS
[[ "$("$GODOT" --version)" = 4.5.1.stable.official.f62fdbde1 ]]
templates="$XDG_DATA_HOME/godot/export_templates/4.5.1.stable"
mkdir -p "$templates"
cp macos.zip "$templates/"
cp Godot-LICENSE.txt Godot-COPYRIGHT.txt "$out/stage/Licenses/"
cp "$snapshot/godot/fonts/"*.txt "$out/stage/Licenses/"
chmod 644 "$out/stage/Licenses/"*.txt
cp -R "$snapshot/godot" "$out/project"
# Universal export requires both texture families. Only change the staged copy.
awk '!/^textures\/vram_compression\/import_(s3tc_bptc|etc2_astc)=/ {
    print
    if ($0 == "[rendering]") {
        print "textures/vram_compression/import_s3tc_bptc=true"
        print "textures/vram_compression/import_etc2_astc=true"
    }
}' "$out/project/project.godot" > "$out/project/project.godot.tmp"
mv "$out/project/project.godot.tmp" "$out/project/project.godot"

run_godot() {
    local log=$1
    shift
    if ! "$GODOT" --headless "$@" > "$out/$log.log" 2>&1 ||
       grep -Eq '^(ERROR:|SCRIPT ERROR:)|Invalid UID|Built-in CodeSign failed' "$out/$log.log"; then
        echo "Godot $log failed; see $out/$log.log" >&2
        return 1
    fi
}
run_godot import --path "$out/project" --import
app=ArenaDincolo.app
run_godot export --path "$out/project" --export-release macOS "$out/stage/$app"
archive=ArenaDincolo-macOS-universal.zip
(cd "$out/stage" && zip -q -r "$out/stage/$archive" "$app" Licenses)
unzip -tq "$out/stage/$archive"
unzip -q "$out/stage/$archive" -d "$out/check"
bundle="$out/check/$app/Contents"
exe=$(python3 -c 'import plistlib,sys; print(plistlib.load(sys.stdin.buffer)["CFBundleExecutable"])' < "$bundle/Info.plist")
[[ -x "$bundle/MacOS/$exe" && -s "$bundle/_CodeSignature/CodeResources" ]]
llvm-lipo "$bundle/MacOS/$exe" -verify_arch arm64 x86_64
cd "$out/check"
pack="$bundle/Resources/$exe.pck"
run_godot pack --main-pack "$pack" --script "$script_dir/verify_pack.gd" -- "$snapshot/godot"
run_godot smoke --main-pack "$pack" --quit-after 10
mv "$out/stage/$archive" "$out/"
(cd "$out" && sha256sum "$archive" > "$archive.sha256")
printf 'Artifact: %s/%s\n' "$out" "$archive"

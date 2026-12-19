# macOS universal QA build

`ArenaDincolo-macOS-universal.zip` contains `ArenaDincolo.app` and a `Licenses/` folder. Keep them together when handing off the ZIP. The app uses the official Godot 4.5.1 Universal 2 release template (native `arm64` and `x86_64`). It is **ad hoc signed for QA**, not Developer ID signed or notarized. Gatekeeper can reject a downloaded copy; do not disable Gatekeeper or remove quarantine to test it. This is not a public release.

| Setting | Value |
| --- | --- |
| Bundle identifier | `io.github.lihor-hub.arena-din-lumea-de-dincolo` |
| Marketing / build version | `0.1.0` / `1` (both set in the macOS preset) |
| Target | macOS 13 Ventura or newer, on a Mac with Metal 3 support |
| Renderer | Forward+; Godot 4.5.1 defaults to Metal on macOS. Intel CPU support does not imply Metal 3 support. Compatibility rendering and older systems are not part of this build's QA target. |
| Saves and preferences | `~/Library/Application Support/ArenaDincolo/`: `juramant.json`, `juramant-2.json`, `juramant-3.json`, `controls.cfg` (not inside the app; replacing it preserves them) |

## Build another snapshot

Use Linux with `bash`, `curl`, `git`, `tar`, `zip`/`unzip`, `python3`, GNU checksums, and `llvm-lipo`. Use the non-.NET Godot 4.5.1 editor for the build host. The example uses its Linux x86-64 build. Run from the repository root. Existing copies of the archives can be reused after the same checks; the complete template archive is about 1.36 GB.

```bash
set -euo pipefail
work=$(mktemp -d)
mkdir "$work/inputs" "$work/source"
release=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
(
  cd "$work/inputs"
  curl -fLO "$release/SHA512-SUMS.txt"
  printf '%s  SHA512-SUMS.txt\n' 3e330c660b0d6dc21e57508ae34ba0f77d66007173ea3d9e99adc7af37a6d4c7 | sha256sum -c
  editor=Godot_v4.5.1-stable_linux.x86_64
  templates=Godot_v4.5.1-stable_export_templates.tpz
  curl -fLO "$release/$editor.zip"
  curl -fLO "$release/$templates"
  awk -v editor="$editor.zip" -v templates="$templates" '$2 == editor || $2 == templates' SHA512-SUMS.txt | sha512sum -c
  unzip -q "$editor.zip"
  unzip -p "$templates" templates/macos.zip > macos.zip
  upstream=https://raw.githubusercontent.com/godotengine/godot/4.5.1-stable
  curl -fL "$upstream/LICENSE.txt" -o Godot-LICENSE.txt
  curl -fL "$upstream/COPYRIGHT.txt" -o Godot-COPYRIGHT.txt
)

ref=$(git rev-parse HEAD)  # Use a reviewed commit that includes the macOS preset.
git archive --format=tar "$ref" | tar -xf - -C "$work/source"
GODOT="$work/inputs/Godot_v4.5.1-stable_linux.x86_64" \
  bash "$work/source/tools/macos/build.sh" "$work/source" "$work/inputs" "$work/output"
```

Include the updated art and its `.import`/`.uid` sidecars in the snapshot. Do not copy `.godot/` into it. The script starts a fresh import in a private copy, enables both texture families for the universal export in that copy only, verifies the exact template and Godot notice hashes, exports and signs the app, and tests the actual ZIP and its extracted PCK. `output/` contains the ZIP, a SHA-256 sidecar, and the build logs. Pack verification compares voice banks and font notices byte-for-byte, resolves imported asset UIDs, loads assets/scenes, and boots the packed game headlessly on Linux. This reproduces the package, not its exact ZIP timestamps or bytes.

## Native QA checklist (one Apple Silicon Mac, one Intel Metal 3 Mac)

1. Verify the SHA-256 against the handoff value (`shasum -a 256 ArenaDincolo-macOS-universal.zip`), then extract with Archive Utility. Check Finder shows the app and that the four license notices are present beside it.
2. From the extracted directory, check the bundle without changing security policy:
   ```bash
   app=ArenaDincolo.app
   plutil -lint "$app/Contents/Info.plist"
   exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")
   test -x "$app/Contents/MacOS/$exe"
   lipo -archs "$app/Contents/MacOS/$exe"  # x86_64 and arm64
   codesign --verify --deep --strict --verbose=2 "$app"
   codesign -dv --verbose=4 "$app"  # Signature=adhoc; check Identifier
   spctl --assess --type execute --verbose=4 "$app"  # may reject under local policy
   ```
3. Try a Finder launch. Record any Gatekeeper rejection and stop where policy blocks the launch. If permitted, confirm Activity Monitor reports Apple on Apple Silicon (not Rosetta) and Intel on Intel. Record hardware, macOS version, and renderer; verify Forward+/Metal in the startup log (`~/Library/Application Support/ArenaDincolo/logs/` with the default logging settings).
4. Check the title, menu, Romanian glyphs, controller/keyboard input, fullscreen, and a duel. Sample valley and later-region models/shaders and music; check Romanian dialogue, lip sync, replay, and mute. Record any pink/blank materials, stutter, or audio gaps. Packaging checks do not replace these on-device observations.
5. Use a separate macOS test user or back up existing saves first. Create a save, change a preference, quit, reopen, and check the slot and preferences persist in the path above. Try a second slot without disturbing the first.

References: [Godot macOS export](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_macos.html), [Godot system requirements](https://docs.godotengine.org/en/4.5/about/system_requirements.html), [Godot data paths](https://docs.godotengine.org/en/4.5/tutorials/io/data_paths.html), [Godot distribution notices](https://docs.godotengine.org/en/4.5/about/complying_with_licenses.html), [Apple bundles](https://developer.apple.com/library/archive/documentation/CoreFoundation/Conceptual/CFBundles/BundleTypes/BundleTypes.html), [Apple Metal support](https://support.apple.com/en-us/102894), [Apple signing and Gatekeeper](https://developer.apple.com/library/archive/technotes/tn2206/_index.html), [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

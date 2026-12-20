#!/usr/bin/env python3
"""Import policy for the Cast House GLBs in godot/atelier/cast_house/generated/.

Every generated GLB gets a tracked `.glb.import` with:
  meshes/create_shadow_meshes=false   Cast House parts are small overlays. Godot's separate
                                      shadow meshes add ~20 MiB to every PCK and change no
                                      pixels: shadows still render from the regular mesh.
  meshes/generate_lods=true           LODs stay on. Without them the 230-part crowd draws
                                      4x the primitives.
  gltf/embedded_image_handling=3      Only for GLBs that embed images. Embeds them
                                      uncompressed, so importing writes no PNGs into the tree.

Only these keys are touched. UIDs, dest paths and every other import option stay as they are.
Nothing outside the Cast House folder changes, so the rest of the game keeps Godot's defaults
(regular scenes keep their shadow meshes).

GLB names carry a content hash, so a rebuild or an art fix creates new files. This tool writes
a seed sidecar for each new GLB (with gltf/naming_version=2, as a fresh import would pick). Godot
keeps the seed's [params] on first import, fills in its defaults and assigns the UID. It also
removes sidecars whose GLB is gone.

  import_policy.py [--generated DIR]           apply (idempotent), then run a Godot import
  import_policy.py [--generated DIR] --check   exit 1 on any missing, orphan or off-policy sidecar
"""
import argparse
import json
from pathlib import Path
import struct
import sys

sys.dont_write_bytecode = True

DEFAULT_GENERATED = Path(__file__).resolve().parents[3] / "godot/atelier/cast_house/generated"

FORCED = {
    "meshes/create_shadow_meshes": "false",
    "meshes/generate_lods": "true",
}
TEXTURED = {"gltf/embedded_image_handling": "3"}
# Seeds only. Godot reads a sidecar without this key as a legacy import and uses naming
# version 0, while a fresh import (and every tracked sidecar) uses 2.
SEED_ONLY = {"gltf/naming_version": "2"}


def glb_image_count(path: Path) -> int:
    data = path.read_bytes()
    magic, _version, _length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        raise ValueError(f"{path.name}: not a GLB")
    chunk_len, chunk_type = struct.unpack_from("<I4s", data, 12)
    if chunk_type != b"JSON":
        raise ValueError(f"{path.name}: first chunk is not JSON")
    return len(json.loads(data[20:20 + chunk_len]).get("images", []))


def wanted(glb: Path) -> dict:
    want = dict(FORCED)
    if glb_image_count(glb):
        want.update(TEXTURED)
    return want


def seed_text(want: dict) -> str:
    lines = ["[remap]", "", 'importer="scene"', "", "[params]", ""]
    lines += [f"{k}={v}" for k, v in sorted(want.items())]
    return "\n".join(lines) + "\n"


def params(text: str) -> dict:
    out, section = {}, None
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
        elif section == "params" and "=" in s:
            k, v = s.split("=", 1)
            out[k] = v
    return out


def rewrite(text: str, want: dict) -> str:
    """Set the wanted [params] keys in place; append missing ones at the end of [params]."""
    lines = text.splitlines()
    section, seen, params_end = None, set(), None
    for i, line in enumerate(lines):
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
            continue
        if section == "params":
            if s:
                params_end = i
            k = s.split("=", 1)[0]
            if "=" in s and k in want:
                lines[i] = f"{k}={want[k]}"
                seen.add(k)
    missing = [f"{k}={v}" for k, v in sorted(want.items()) if k not in seen]
    if missing:
        if params_end is None:
            lines += ["", "[params]", ""]
            params_end = len(lines) - 1
        lines[params_end + 1:params_end + 1] = missing
    return "\n".join(lines) + "\n"


def problems(gen: Path) -> list:
    glbs = sorted(gen.glob("*.glb"))
    out = []
    for glb in glbs:
        side = glb.with_name(glb.name + ".import")
        if not side.exists():
            out.append(f"{glb.name}: no .glb.import")
            continue
        text = side.read_text(encoding="utf-8")
        have = params(text)
        for k, v in {**SEED_ONLY, **wanted(glb)}.items():
            if have.get(k) != v:
                out.append(f"{side.name}: {k}={have.get(k)} (want {v})")
        if "uid=" not in text:
            out.append(f"{side.name}: no uid yet (run a Godot import)")
    names = {g.name for g in glbs}
    for side in sorted(gen.glob("*.glb.import")):
        if side.name[:-len(".import")] not in names:
            out.append(f"{side.name}: orphan (GLB is gone)")
    return out


def apply(gen: Path) -> dict:
    stats = {"seeded": 0, "updated": 0, "unchanged": 0, "removed": 0}
    names = set()
    for glb in sorted(gen.glob("*.glb")):
        names.add(glb.name)
        side = glb.with_name(glb.name + ".import")
        want = wanted(glb)
        if not side.exists():
            side.write_text(seed_text({**SEED_ONLY, **want}), encoding="utf-8")
            stats["seeded"] += 1
            continue
        old = side.read_text(encoding="utf-8")
        new = rewrite(old, want)
        if new != old:
            side.write_text(new, encoding="utf-8")
            stats["updated"] += 1
        else:
            stats["unchanged"] += 1
    for side in sorted(gen.glob("*.glb.import")):
        if side.name[:-len(".import")] not in names:
            side.unlink()
            stats["removed"] += 1
    return stats


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--generated", type=Path, default=DEFAULT_GENERATED)
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    gen = args.generated.resolve()
    n = len(list(gen.glob("*.glb")))
    if args.check:
        bad = problems(gen)
        for line in bad:
            print("POLICY:", line)
        print(f"import policy: {n} GLBs, {len(bad)} problems")
        return 1 if bad else 0
    stats = apply(gen)
    print(f"import policy: {n} GLBs {stats}")
    if stats["seeded"] or stats["updated"]:
        print("Run a Godot import next: godot --headless --path godot --editor --import")
    return 0


if __name__ == "__main__":
    sys.exit(main())

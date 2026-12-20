#!/usr/bin/env python3
"""Validarea și asamblarea pachetelor locale ale Casei distribuției."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parents[1]
MODULE = Path("atelier/cast_house")
LIMIT = 12 * 1024**2
FOLK = {"head", "torso", "hips", "upper_l", "upper_r", "elbow_l", "elbow_r",
        "wrist_l", "wrist_r", "ankle_l", "ankle_r"}
FIGHTER = {"head", "chest", "upper_l", "upper_r", "elbow_l", "elbow_r", "ankle_l", "ankle_r"}
TRACE = {"sanda", "ionut", "grajdar", "zmeu_tanar", "strigoi", "muma", "zgrip", "apa",
         "zmeu_batran", "nefartatul", "fartatul", "petru_taietor", "paznic_cioburi"}
BOUTS = {
    "duel": {"zmeu_tanar", "strigoi", "muma", "zgrip", "zmeu_batran"},
    "court_bout": {"iovan"},
    "copper_bout": {"maica"},
    "glass_bout": {"paznic_cioburi"},
    "beyond_bout": {"zmeu_batran", "lazar"},
}
INTERIOR = {"toader", "grigore", "manea", "radu", "logofat"}
VALE_EXTRA = {"grajdar", "mihai"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_pairs(items):
    result = {}
    for key, value in items:
        require(key not in result, f"Câmp duplicat: {key}")
        result[key] = value
    return result


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_pairs)


def routes(canon, key):
    role = canon["roles"][key]
    result = {name: FIGHTER for name, keys in BOUTS.items() if key in keys}
    if key in TRACE:
        result["trace"] = {"ground"}
    if key in canon["runtime_outdoors"].values() or key in VALE_EXTRA:
        result["vale"] = FOLK
    if key in INTERIOR:
        result["interior"] = FOLK
    for region in role.get("profiluri_Folk_regionale", {}):
        result[region] = FOLK
    if FOLK in result.values():
        result["folk"] = FOLK
    return result


def check_text(value, limit):
    require(isinstance(value, str) and 0 < len(value) <= limit and value == value.strip()
            and value == unicodedata.normalize("NFC", value)
            and not any(unicodedata.category(char).startswith("C") for char in value),
            f"Text românesc NFC pe un singur rând, maximum {limit} de caractere.")


def glb_json(data):
    require(len(data) >= 20, "GLB incomplet.")
    signature, version, total, length, kind = struct.unpack_from("<4sIIII", data)
    require((signature, version, total, kind) == (b"glTF", 2, len(data), 0x4E4F534A)
            and 20 + length + 8 <= total, "GLB 2.0 cu geometrie binară încorporată.")
    binary_size, binary_kind = struct.unpack_from("<II", data, 20 + length)
    require(binary_kind == 0x004E4942 and 28 + length + binary_size == total,
            "Exportă un singur bloc binar GLB.")
    return json.loads(data[20:20 + length], object_pairs_hook=unique_pairs)


def asset_bytes(path):
    data = path.read_bytes()
    model = glb_json(data)
    for field in ("animations", "skins", "cameras", "extensionsUsed", "extensionsRequired"):
        require(not model.get(field), f"{path.name}: export de plasă statică, fără {field}.")
    require(model.get("meshes") and model.get("nodes"), f"{path.name}: lipsește geometria.")
    require(all("uri" not in entry for field in ("buffers", "images") for entry in model.get(field, [])),
            f"{path.name}: împachetează toate resursele în GLB.")
    return data


def package(folder, canon):
    key = folder.name
    require(key in canon["roles"] and folder.is_dir() and not folder.is_symlink(),
            f"Cheie sau dosar invalid: {folder}")
    size = 0
    for entry in folder.rglob("*"):
        require(not entry.is_symlink() and (entry.is_file() or entry.is_dir()), f"Fișier invalid: {entry}")
        if entry.is_file():
            size += entry.stat().st_size
    require(size < LIMIT, f"{key}: pachetul trebuie să aibă sub 12 MiB.")
    sheet = read_json(folder / "role.json")
    require(isinstance(sheet, dict) and set(sheet) == {"schema", "id", "story", "visual"}
            and type(sheet["schema"]) is int and sheet["schema"] == 1 and sheet["id"] == key,
            f"{key}: antet role.json invalid.")
    story = sheet["story"]
    require(isinstance(story, dict) and story and set(story) <= {"title", "after"},
            f"{key}: story acceptă title și after.")
    if "title" in story:
        check_text(story["title"], 58)
    if "after" in story:
        after = story["after"]
        require(isinstance(after, list) and len(after) == 2, f"{key}: after are două texte, pentru 0 și 1.")
        for line in after:
            check_text(line, 180)
    visual = sheet["visual"]
    allowed = routes(canon, key)
    require(isinstance(visual, dict) and visual and set(visual) <= set(allowed),
            f"{key}: forme acceptate: {', '.join(allowed)}")
    models = {}
    for form, pieces in visual.items():
        require(isinstance(pieces, dict) and pieces and set(pieces) <= allowed[form],
                f"{key}/{form}: puncte acceptate: {', '.join(sorted(allowed[form]))}")
        for filename in pieces.values():
            require(isinstance(filename, str) and re.fullmatch(r"[a-z0-9][a-z0-9_-]*\.glb", filename),
                    f"{key}: folosește un nume GLB local cu litere mici.")
            if filename not in models:
                models[filename] = asset_bytes(folder / filename)
    return sheet, models


def emit(project, packages, lazy=True):
    module = project / MODULE
    module.mkdir(parents=True, exist_ok=True)
    assets = module / "generated"
    assets.mkdir(exist_ok=True)
    roles = {}
    for sheet, models in packages:
        key = sheet["id"]
        paths = {}
        for filename, data in models.items():
            digest = hashlib.sha256(data).hexdigest()[:20]
            path = assets / f"{key}_{digest}.glb"
            if not path.exists():
                path.write_bytes(data)
            else:
                require(path.read_bytes() == data, f"Resursă generată deja modificată: {path.name}")
            paths[filename] = "res://" + path.relative_to(project).as_posix()
        roles[key] = {"story": sheet["story"], "visual": {
            form: {socket: paths[filename] for socket, filename in pieces.items()}
            for form, pieces in sheet["visual"].items()
        }}
    # Referințele explicite păstrează resursele și la export după dependențe.
    def encode_role(role):
        story = json.dumps(role["story"], ensure_ascii=False, sort_keys=True)
        forms = []
        for form, pieces in sorted(role["visual"].items()):
            mounts = ", ".join((f'{json.dumps(socket)}: {json.dumps(path)}' if lazy else f'{json.dumps(socket)}: preload({json.dumps(path)})')
                               for socket, path in sorted(pieces.items()))
            forms.append(f'    {json.dumps(form)}: {{{mounts}}}')
        visuals = ",\n".join(forms)
        return f'{{"story": {story}, "visual": {{\n{visuals}\n  }}}}'

    entries = [f"  {json.dumps(key)}: {encode_role(role)}" for key, role in sorted(roles.items())]
    encoded = "{\n" + ",\n".join(entries) + "\n}"
    index = module / "index.gd"
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=module, delete=False) as handle:
        handle.write("extends RefCounted\n# Generat din pachetele aprobate.\nconst ROLES := " + encoded + "\n")
    Path(handle.name).replace(index)


def launch(godot, flags, project, env, seconds):
    engine = [godot] if isinstance(godot, str) else godot
    command = [*engine, "--path", str(project), *flags]
    completed = subprocess.run(command, env=env, cwd=project, timeout=seconds,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    require(completed.returncode != 75, "Lacătul GPU este ocupat.")
    for line in completed.stdout.splitlines():
        if line.startswith(("ERROR:", "SCRIPT ERROR:", "Validat", "Salvat")):
            print(line)
    require(completed.returncode == 0 and not re.search(r"^(?:SCRIPT )?ERROR:", completed.stdout, re.M),
            "Procesul Godot a raportat erori:\n" + "\n".join(completed.stdout.splitlines()[-25:]))


def validate(godot, packs, preview=None, software=False):
    with tempfile.TemporaryDirectory(prefix="cast-validare-") as folder:
        scratch = Path(folder)
        project = scratch / "project"
        project.mkdir()
        (project / "project.godot").write_text(
            'config_version=5\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n',
            encoding="utf-8")
        emit(project, packs)
        shutil.copyfile(ROOT / "tools/model_check.gd", project / "model_check.gd")
        shutil.copyfile(REPO / "godot/fonts/LiberationSerif-Bold.ttf", project / "title.ttf")
        env = os.environ.copy()
        for var, name in (("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"),
                          ("XDG_CACHE_HOME", "cache"), ("TMPDIR", "tmp")):
            env[var] = str(scratch / name)
            (scratch / name).mkdir()
        launch(godot, ["--headless", "--editor", "--import"], project, env, 90)
        flags = ["--script", "res://model_check.gd"]
        if preview is None:
            launch(godot, ["--headless", *flags], project, env, 45)
        else:
            env.update(DISPLAY=os.environ.get("CAST_DISPLAY", ":78"),
                       XAUTHORITY=os.environ.get("CAST_XAUTHORITY", ""))
            lock = os.environ.get("CAST_GPU_LOCK", "")
            engine = ["flock", "-w", "48", "-E", "75", lock, godot]
            if software:
                env.update(LIBGL_ALWAYS_SOFTWARE="1", GALLIUM_DRIVER="llvmpipe", LP_NUM_THREADS="2")
                engine = godot
            image = scratch / "preview.png"
            launch(engine, [*flags, "--", str(image)], project, env, 58)
            os.link(image, preview)
            print(f"Previzualizare salvată în {preview}.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("CAST_GODOT", shutil.which("godot") or "godot"))
    commands = parser.add_subparsers(dest="command", required=True)
    for action in ("routes", "check", "preview"):
        sub = commands.add_parser(action)
        sub.add_argument("key")
        if action == "preview":
            sub.add_argument("--software", action="store_true", help="Randare CPU Mesa pe afișajul dedicat")
    args = parser.parse_args()
    canon = read_json(ROOT / "canon/roles.json")
    require(args.key in canon["roles"], f"Cheie necunoscută: {args.key}")
    if args.command == "routes":
        for form, sockets in routes(canon, args.key).items():
            print(form, ", ".join(sorted(sockets)))
        return
    base = ROOT / "roles" / args.key
    pack = package(base, canon)
    output = base / "preview.png" if args.command == "preview" else None
    if output:
        require(not output.exists() and not output.is_symlink(), "Există deja preview.png.")
    validate(args.godot, [pack], output, getattr(args, 'software', False))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)

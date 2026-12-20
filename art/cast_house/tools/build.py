#!/usr/bin/env python3
"""Portable, reproducible end-to-end build pipeline for Cast House (71 roles -> 230 GLBs).

Runs cleanly with zero transient /tmp or /var/tmp dependencies:
  Stage 0: Export canonical Godot rig rulers via the 10 role rigla.gd scripts on a
           clean overlay-free copy of godot/ (private XDG/TMPDIR).
  Stage 1: Run all 71 Blender (bpy) role generator scripts in isolated per-role work dirs,
           package via cast_house.py, and apply story fixes (fixes/observatii-revizuite.json).
  Stage 2: Run tools/refine_assets.py in Blender (bpy) to apply the 32 surgical refinements
           across 18 roles and emit final lazy index.gd + 230 GLBs into target godot/.
  Stage 3: Run tools/refine_art_fixes.py (bpy, byte-deterministic) for the art fit corrections
           on seven roles: 13 slot replacements + Toma's new wrist_r hammer = 231 GLBs.
           Inputs: the Stage-2 output and fixes/art-geom/*.json.gz (runtime base geometry
           exported by tools/export_actors.gd). Record: fixes/art-refinements.json.

Prerequisites:
  - Python 3.11+ with Blender module `bpy==4.5.3` and `numpy` (`--bpy-python`)
  - Godot 4.5.1 headless binary (`--godot`)
"""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

TOOLS_DIR = Path(__file__).resolve().parent
CAST_HOUSE_DIR = TOOLS_DIR.parent
DEFAULT_REPO = CAST_HOUSE_DIR.parents[1]

sys.dont_write_bytecode = True  # keep the source tree clean
sys.path.insert(0, str(TOOLS_DIR))
import cast_house as ch  # noqa: E402
import import_policy  # noqa: E402
import parity  # noqa: E402


ART_SCRIPT = TOOLS_DIR / "refine_art_fixes.py"
ART_GEOM = CAST_HOUSE_DIR / "fixes/art-geom"
ART_RECORD = CAST_HOUSE_DIR / "fixes/art-refinements.json"
STAGE2_GLBS = 230
FINAL_GLBS = 231

RIGLA_ROLES = [
    "dobra", "gavril", "iovan", "lazar", "maica",
    "oana", "sandu", "sima", "smaranda", "toma",
]


def private_env(base_dir: Path) -> dict:
    env = os.environ.copy()
    for var, sub in (
        ("TMPDIR", "tmp"),
        ("XDG_DATA_HOME", "xdg/data"),
        ("XDG_CONFIG_HOME", "xdg/config"),
        ("XDG_CACHE_HOME", "xdg/cache"),
        ("XDG_STATE_HOME", "xdg/state"),
    ):
        d = base_dir / sub
        d.mkdir(parents=True, exist_ok=True)
        env[var] = str(d)
    env["PYTHONDONTWRITEBYTECODE"] = "1"
    return env


def run_checked(cmd, cwd, env, timeout=180, label=""):
    res = subprocess.run(
        [str(c) for c in cmd],
        cwd=str(cwd),
        env=env,
        timeout=timeout,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    if res.returncode != 0:
        tail = "\n".join(res.stdout.splitlines()[-40:])
        raise RuntimeError(f"[{label}] exit {res.returncode}:\n{tail}")
    return res.stdout


def find_main_script(role_dir: Path) -> Path:
    pys = [p for p in sorted(role_dir.glob("*.py")) if p.name not in ("masura.py", "plic.py")]
    if len(pys) != 1:
        raise RuntimeError(f"Expected exactly 1 generator script in {role_dir}, found {pys}")
    return pys[0]


def prepare_rigla_project(repo_godot: Path, rigla_proj: Path, godot_bin: str, env: dict):
    """Create a clean overlay-free copy of godot/ for canonical ruler export."""
    if rigla_proj.exists():
        shutil.rmtree(rigla_proj)
    shutil.copytree(
        repo_godot,
        rigla_proj,
        ignore=shutil.ignore_patterns(".godot", ".cache", "__pycache__", "generated"),
    )
    # Ensure Cast House index is empty so rulers measure only canonical base actors
    idx = rigla_proj / "atelier/cast_house/index.gd"
    if idx.exists():
        idx.write_text("extends RefCounted\nconst ROLES := {}\n", encoding="utf-8")
    # Run headless import once so canonical heads/rig GLBs are imported cleanly
    run_checked(
        [godot_bin, "--headless", "--path", rigla_proj, "--editor", "--import"],
        cwd=rigla_proj,
        env=env,
        timeout=240,
        label="godot-import-rigla-base",
    )


def export_rulers(rigla_proj: Path, rulers_root: Path, godot_bin: str, env: dict):
    """Run all 10 role rigla.gd scripts against the clean base Godot project."""
    rulers_root.mkdir(parents=True, exist_ok=True)
    for role in RIGLA_ROLES:
        src_gd = CAST_HOUSE_DIR / "roles" / role / "rigla.gd"
        dst_gd = rigla_proj / f"_cast_rigla_{role}.gd"
        shutil.copy2(src_gd, dst_gd)
        out_dir = rulers_root / role
        out_dir.mkdir(parents=True, exist_ok=True)
        arg = str(out_dir / "rigle.json") if role == "sandu" else str(out_dir)
        run_checked(
            [godot_bin, "--headless", "--path", rigla_proj, "--script", f"res://{dst_gd.name}", "--", arg],
            cwd=rigla_proj,
            env=env,
            timeout=120,
            label=f"rigla:{role}",
        )
        dst_gd.unlink()


def build_single_role(
    role: str,
    work_roles: Path,
    rulers_root: Path,
    repo_godot: Path,
    bpy_python: str,
    env: dict,
    regen_oana_masuri: bool,
):
    src_role = CAST_HOUSE_DIR / "roles" / role
    dst_role = work_roles / role
    if dst_role.exists():
        shutil.rmtree(dst_role)
    shutil.copytree(src_role, dst_role)

    heads = repo_godot / "art/atelier/heads"
    voinic = repo_godot / "art/voinic.glb"
    script = find_main_script(dst_role)
    rig_dir = rulers_root / role

    # Special pre-step for oana: regenerate masuri.json from rigla GLBs if requested
    if role == "oana" and regen_oana_masuri:
        for glb in sorted(rig_dir.glob("*.glb")):
            pts = rig_dir / f"{glb.stem}.pts.json"
            run_checked(
                [bpy_python, dst_role / "plic.py", "--", glb, pts],
                cwd=dst_role,
                env=env,
                timeout=120,
                label=f"oana:plic:{glb.name}",
            )
        run_checked(
            [sys.executable, dst_role / "masura.py", rig_dir, dst_role / "masuri.json"],
            cwd=dst_role,
            env=env,
            timeout=60,
            label="oana:masura",
        )

    # Exact per-role invocation contract
    if role == "clopotar_vale":
        cmd = [bpy_python, script, heads / "villager.glb"]
    elif role == "grajdar":
        cmd = [bpy_python, script, heads / "villager.glb"]
    elif role == "lina":
        cmd = [bpy_python, script, heads / "scribe.glb"]
    elif role == "stanca":
        cmd = [bpy_python, script, heads / "steward.glb"]
    elif role == "nae":
        cmd = [bpy_python, script, heads / "watch.glb", heads / "court_nae.glb"]
    elif role == "tecla":
        cmd = [bpy_python, script, heads / "sheep.glb"]
    elif role == "veta":
        cmd = [bpy_python, script, heads / "abbey.glb", "--ieșire", dst_role]
    elif role == "sima_negustor":
        cmd = [bpy_python, script, "--", dst_role]
    elif role == "dobra":
        cmd = [bpy_python, script, rig_dir, dst_role]
    elif role == "gavril":
        cmd = [bpy_python, script, "--", rig_dir, dst_role]
    elif role == "iovan":
        cmd = [bpy_python, script, "--", rig_dir, heads / "watch.glb", dst_role]
    elif role == "lazar":
        cmd = [bpy_python, script, "--", rig_dir, voinic, dst_role]
    elif role == "maica":
        cmd = [bpy_python, script, "--", rig_dir, dst_role]
    elif role == "oana":
        cmd = [bpy_python, script]
    elif role == "sandu":
        cmd = [bpy_python, script, rig_dir / "rigle.json"]
    elif role == "sima":
        cmd = [bpy_python, script, "--", rig_dir, dst_role]
    elif role == "smaranda":
        cmd = [bpy_python, script, rig_dir, dst_role]
    elif role == "toma":
        cmd = [bpy_python, script, "--", rig_dir, heads / "forge.glb"]
    else:
        cmd = [bpy_python, script]

    t0 = time.monotonic()
    run_checked(cmd, cwd=dst_role, env=env, timeout=240, label=f"gen:{role}")
    dt = time.monotonic() - t0
    return role, dt


def package_stage1(work_roles: Path, stage1_godot: Path, canon: dict):
    fixes_path = CAST_HOUSE_DIR / "fixes/fixes.json"
    fixes = json.loads(fixes_path.read_text(encoding="utf-8"))
    fixes.pop("_source", None)

    packs = []
    for key in sorted(canon["roles"]):
        sheet, models = ch.package(work_roles / key, canon)
        fx = fixes.get(key, {})
        if "story" in fx:
            sheet["story"] = fx["story"]
        for line in [sheet["story"].get("title", "")] + sheet["story"].get("after", []):
            if line:
                ch.check_text(line, 180)
        packs.append((sheet, models))

    ch.emit(stage1_godot, packs, lazy=True)
    return len(packs)


def main():
    ap = argparse.ArgumentParser(description="Rebuild all 71 Cast House roles -> 231 GLBs (Stage 1, 2 and 3)")
    ap.add_argument("--repo", type=Path, default=DEFAULT_REPO, help="Repository root containing godot/ and art/")
    ap.add_argument("--out-godot", type=Path, default=None, help="Target godot/ dir (default: <repo>/godot)")
    ap.add_argument("--bpy-python", default=os.environ.get("CAST_BPY_PYTHON", sys.executable),
                    help="Python interpreter with bpy==4.5.3 and numpy")
    ap.add_argument("--godot", default=os.environ.get("CAST_GODOT", shutil.which("godot") or "godot"),
                    help="Godot 4.5.1 binary for headless rigla.gd ruler export")
    ap.add_argument("--work-dir", type=Path, default=None, help="Private scratch work directory")
    ap.add_argument("--jobs", type=int, default=4, help="Parallel Blender worker count")
    ap.add_argument("--skip-refine", action="store_true", help="Emit Stage-1 only (skip Stage-2 refine_assets.py)")
    ap.add_argument("--keep-work", action="store_true", help="Preserve temporary work directory")
    ap.add_argument("--manifest-out", type=Path, default=None, help="Write Stage-2 refine_manifest.json here")
    ap.add_argument("--art-manifest-out", type=Path, default=None, help="Write the Stage-3 art manifest here")
    ap.add_argument("--stage1-out", type=Path, default=None, help="Optional path to keep Stage-1 godot output")
    ap.add_argument("--check", action="store_true",
                    help="Rebuild into the work dir and compare slot-by-slot with the committed catalog; exit 1 on any real difference")
    ap.add_argument("--check-report", type=Path, default=None, help="Write the --check parity report JSON here")
    ap.add_argument("--tolerance", type=float, default=1e-4, help="--check geometric tolerance in metres")
    ap.add_argument("--no-regen-oana-masuri", action="store_true",
                    help="Use tracked oana/masuri.json instead of regenerating via rigla.gd+plic.py+masura.py")
    args = ap.parse_args()

    repo = args.repo.resolve()
    repo_godot = repo / "godot"
    out_godot = (args.out_godot or repo_godot).resolve()
    if args.check and args.out_godot:
        ap.error("--check builds into the work dir; do not pass --out-godot")

    tmp_ctx = None
    if args.work_dir is None:
        tmp_ctx = tempfile.TemporaryDirectory(prefix="cast-build-")
        work = Path(tmp_ctx.name)
    else:
        work = args.work_dir.resolve()
        work.mkdir(parents=True, exist_ok=True)
    os.chmod(work, 0o700)

    env = private_env(work)
    if args.check:
        out_godot = work / "check-godot"
        if out_godot.exists():
            shutil.rmtree(out_godot)
    canon = ch.read_json(CAST_HOUSE_DIR / "canon/roles.json")
    all_roles = sorted(canon["roles"].keys())
    assert len(all_roles) == 71, f"Expected 71 canon roles, got {len(all_roles)}"

    t_start = time.monotonic()
    print(f"[0/5] Preparing clean overlay-free Godot project for {len(RIGLA_ROLES)} rigla.gd exporters...")
    rigla_proj = work / "rigla-godot"
    rulers_root = work / "rulers"
    prepare_rigla_project(repo_godot, rigla_proj, args.godot, env)
    export_rulers(rigla_proj, rulers_root, args.godot, env)
    print(f"      Exported {len(RIGLA_ROLES)} ruler sets in {time.monotonic() - t_start:.1f}s.")

    t1 = time.monotonic()
    print(f"[1/5] Generating base GLBs for all {len(all_roles)} roles using {args.jobs} workers...")
    work_roles = work / "roles"
    work_roles.mkdir(parents=True, exist_ok=True)
    done = 0
    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        futs = {
            pool.submit(
                build_single_role,
                role, work_roles, rulers_root, repo_godot, args.bpy_python, env,
                not args.no_regen_oana_masuri,
            ): role
            for role in all_roles
        }
        for fut in as_completed(futs):
            role, dt = fut.result()
            done += 1
            if done % 15 == 0 or done == len(all_roles):
                print(f"      [{done:2d}/{len(all_roles)}] completed (latest: {role} in {dt:.1f}s)")
    print(f"      All {len(all_roles)} roles generated in {time.monotonic() - t1:.1f}s.")

    t2 = time.monotonic()
    print("[2/5] Packaging Stage-1 catalog (71 roles + 4 story fixes, lazy index.gd)...")
    stage1_godot = (args.stage1_out.resolve() if args.stage1_out else work / "stage1-godot")
    if stage1_godot.exists():
        shutil.rmtree(stage1_godot)
    stage1_godot.mkdir(parents=True)
    n_packs = package_stage1(work_roles, stage1_godot, canon)
    s1_gen = stage1_godot / "atelier/cast_house/generated"
    s1_idx = stage1_godot / "atelier/cast_house/index.gd"
    s1_glbs = sorted(s1_gen.glob("*.glb"))
    print(f"      Stage-1 emitted: {n_packs} keys, {len(s1_glbs)} GLBs in {time.monotonic() - t2:.1f}s.")
    assert len(s1_glbs) == 230, f"Expected 230 Stage-1 GLBs, got {len(s1_glbs)}"

    target_gen = out_godot / "atelier/cast_house/generated"
    target_idx = out_godot / "atelier/cast_house/index.gd"
    target_gen.mkdir(parents=True, exist_ok=True)
    # refine_assets.py deletes refined GLBs with their sidecars before rebuilding them under the
    # same content-hash names. Keep the sidecars so those parts keep their UIDs.
    sidecars = {p.name: p.read_bytes() for p in target_gen.glob("*.glb.import")}

    if args.skip_refine:
        for p in list(target_gen.glob("*.glb")):
            p.unlink()
        for p in s1_glbs:
            shutil.copy2(p, target_gen / p.name)
        shutil.copy2(s1_idx, target_idx)
        print("[3/5] Skipped Stage-2 refinements (--skip-refine).")
    else:
        t3 = time.monotonic()
        print("[3/5] Applying Stage-2 surgical refinements (32 GLBs across 18 roles)...")
        refine_cmd = [
            args.bpy_python,
            TOOLS_DIR / "refine_assets.py",
            "--before-dir", s1_gen,
            "--before-index", s1_idx,
            "--out-dir", target_gen,
            "--out-index", target_idx,
            "--tmp-dir", work / "refine-tmp",
        ]
        if args.manifest_out:
            refine_cmd += ["--manifest-out", args.manifest_out.resolve()]
        out = run_checked(refine_cmd, cwd=work, env=env, timeout=300, label="stage2:refine_assets")
        for line in out.splitlines():
            if line.startswith(("REFINED ", "DONE:")):
                print("     ", line)
        print(f"      Stage-2 completed in {time.monotonic() - t3:.1f}s.")

    expected = STAGE2_GLBS
    art_identical = None
    if not args.skip_refine:
        t4 = time.monotonic()
        print("[4/5] Applying Stage-3 art fit corrections (tools/refine_art_fixes.py, 14 jobs)...")
        art_manifest = (args.art_manifest_out.resolve() if args.art_manifest_out else work / "art-manifest.json")
        art_manifest.parent.mkdir(parents=True, exist_ok=True)
        out = run_checked(
            [args.bpy_python, ART_SCRIPT, "--godot", out_godot, "--geom", ART_GEOM, "--manifest", art_manifest],
            cwd=work, env=env, timeout=600, label="stage3:refine_art_fixes",
        )
        for line in out.splitlines():
            if line.startswith(("index.gd updated", "   -> ")):
                print("     ", line.strip())
        art_identical = art_manifest.read_bytes() == ART_RECORD.read_bytes()
        print(f"      Stage-3 completed in {time.monotonic() - t4:.1f}s; manifest "
              f"{'identical to' if art_identical else 'DIFFERS from'} fixes/art-refinements.json.")
        expected = FINAL_GLBS

    print("[5/5] Verifying final output invariants...")
    idx_txt = target_idx.read_text(encoding="utf-8")
    assert "preload(" not in idx_txt, "index.gd must be lazy (0 preload calls)"
    refs = sorted(set(re.findall(r'res://atelier/cast_house/generated/([^"]+)', idx_txt)))
    on_disk = sorted(p.name for p in target_gen.glob("*.glb"))
    assert len(refs) == expected and refs == on_disk, f"Mismatch: refs={len(refs)} disk={len(on_disk)} expected={expected}"
    for name in on_disk:
        ch.asset_bytes(target_gen / name)
    print(f"OK: {len(on_disk)}/{expected} valid GLB 2.0 static meshes, 0 preload(), total {time.monotonic() - t_start:.1f}s.")

    status = 0
    if not args.check:
        restored = 0
        for name, data in sidecars.items():
            side = target_gen / name
            if (target_gen / name[:-len(".import")]).exists() and not side.exists():
                side.write_bytes(data)
                restored += 1
        print(f"Restored {restored} sidecars of GLBs rebuilt under the same name.")
        # New GLB names get seed sidecars; Godot keeps their [params] on the next import.
        stats = import_policy.apply(target_gen)
        print(f"Import policy (tools/import_policy.py): {stats}. Next: godot --headless --path godot --editor --import")

    if args.check:
        bad = import_policy.problems(repo_godot / "atelier/cast_house/generated")
        for line in bad:
            print("  POLICY:", line)
        print(f"CHECK: import policy {len(bad)} problems in committed sidecars")
        if bad:
            status = 1
        committed = repo_godot / "atelier/cast_house"
        rep = parity.report(committed / "index.gd", committed / "generated", target_idx, target_gen, args.tolerance)
        if args.check_report:
            args.check_report.write_text(json.dumps(rep, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        counts = dict(rep["counts"])
        print(f"CHECK: {rep['slots']} slots {counts}; {rep['unique_identical_glbs']}/{rep['unique_ref_glbs']} GLBs byte-identical")
        if art_identical is not None:
            print(f"CHECK: Stage-3 art manifest {'identical to' if art_identical else 'differs from'} the committed record")
        for slot, row in rep["non_identical"].items():
            print(f"  {slot}: {row['class']} (max deviation {row['max_deviation']}) {'; '.join(row['differs_in'])}")
        if counts.get("different"):
            status = 1

    if tmp_ctx is not None and not args.keep_work:
        tmp_ctx.cleanup()
    return status


if __name__ == "__main__":
    sys.exit(main())

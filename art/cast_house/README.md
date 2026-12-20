# Cast House sources

This folder rebuilds every Cast House overlay in `godot/atelier/cast_house/`: 71 character keys, 104 forms, 241 mounted slots and 231 GLB files. The game loads them on demand through `layers.gd` and the generated `index.gd`.

- `canon/roles.json`: the 71 identities, their forms and canonical anchors. [`canon/director.md`](canon/director.md) gives the shared direction.
- `roles/<key>/`: what each author handed over: `role.json`, the Blender generator, notes, probes and test logs. 59 keys come from the first Cast House round and 12 from the second (arena-director) round.
- `history/`: historical notes for each role. The museum and library links in them are documentary references only.
- `fixes/fixes.json`: the director's story fixes for `marin`, `paznic_cioburi`, `stanca` and `zmeu_batran`. `fixes/stage2-refinements.json` records the 32 Stage-2 slot replacements (old GLB → new GLB). `fixes/art-refinements.json` records the 14 Stage-3 art fit corrections (13 replacements and Toma's new `wrist_r` hammer), and `fixes/art-geom/` holds their runtime base-geometry inputs (exported by `tools/export_actors.gd`).
- `tools/`: the pipeline. [`CONTRACT.md`](CONTRACT.md) is the original authoring brief. See [PROVENANCE.md](PROVENANCE.md) for rights.

## Requirements

- Godot **4.5.1 stable** (headless), the same as the game.
- Python 3.11 with the `bpy==4.5.3` module and `numpy`, for example `uv venv && uv pip install bpy==4.5.3 numpy`.

Point the pipeline at them with `--godot` and `--bpy-python`, or with `CAST_GODOT` and `CAST_BPY_PYTHON`. Run it in a private scratch directory; it sets its own `TMPDIR` and `XDG_*` there.

## Rebuild

```sh
python3 art/cast_house/tools/build.py --bpy-python "$CAST_BPY_PYTHON" --godot "$CAST_GODOT" --work-dir "$SCRATCH/cast"
```

1. Copy `godot/` into the work dir with an empty catalog, import it, and export the canonical rig rulers with the ten `roles/*/rigla.gd` scripts.
2. Run the 71 generators. Their only file inputs are tracked GLBs (`godot/art/atelier/heads/*.glb`, `godot/art/voinic.glb`) and those rulers.
3. Package the role folders with `tools/cast_house.py`, apply `fixes/fixes.json`, and write the Stage-1 catalog.
4. Run `tools/refine_assets.py` (Stage 2: 32 slots across 18 characters), then write `index.gd` and the 230 GLBs into `godot/atelier/cast_house/`.
5. Run `tools/refine_art_fixes.py` (Stage 3: art fit corrections on seven roles, byte-deterministic, 231 GLBs) and compare its manifest with `fixes/art-refinements.json`.

Without `--check`, the build writes into the repository and applies the import policy (below) to the generated folder. Afterwards run `godot --headless --path godot --editor --import` and commit the `.glb.import` files.

## Check reproducibility

```sh
python3 art/cast_house/tools/build.py --bpy-python "$CAST_BPY_PYTHON" --godot "$CAST_GODOT" \
  --work-dir "$SCRATCH/cast" --check --check-report "$SCRATCH/parity.json"
```

`--check` also fails if a committed sidecar breaks the import policy. It builds in the work dir and compares each slot with the committed catalog (`tools/parity.py`). A slot is *identical* (same bytes), *equivalent* (same nodes, meshes, materials, images and vertex/triangle counts, with every vertex attribute and triangle centroid within `--tolerance`, default 0.1 mm), or *different*. The check exits 1 on any *different* slot.

Expect about 215 of the 231 GLBs to match byte for byte. The rest come out *equivalent*, with triangle order or float noise below 3e-7 m. Blender 4.5.3 is not bit-deterministic for bevel, join and triangulation on those meshes. It still varies with one CPU, with ASLR off and with a fixed `PYTHONHASHSEED`. Which files vary changes from run to run (usually `ana`, `rada`, `serban`, `stanca`, `sanda`, `petru_taietor` and refinements built on them). The generators' own random streams are seeded and stable.

The committed GLBs are the tested Stage-3 set. A full rebuild into `godot/` renames the files that came out *equivalent* rather than identical. Use `--check` to prove reproducibility, and rebuild in place only when sources change.

## Import settings

Every GLB has a tracked `.glb.import`. `tools/import_policy.py` owns three settings and leaves every other option, the UIDs and the rest of the game alone:

- `meshes/create_shadow_meshes=false` on all Cast House parts. Godot's separate shadow meshes cost about 20 MiB in every PCK (and the same in Web memory, which keeps the PCK in RAM) and change no pixels: the parts still cast shadows from their regular mesh. Regular game scenes keep their shadow meshes.
- `meshes/generate_lods=true` on all parts. Without LODs the 230-part crowd draws four times the primitives.
- `gltf/embedded_image_handling=3` (embed uncompressed) on the 21 GLBs with procedural textures, like the Horezu buildings, so importing writes no PNG files into the tree.

GLB names carry a content hash, so a rebuild or an art fix renames parts. For a GLB without a sidecar the tool writes a seed (the settings above plus `gltf/naming_version=2`, as a fresh import would pick). Godot keeps it on the first import, fills in its defaults and assigns the UID. The tool also deletes sidecars whose GLB is gone. After changing GLBs by hand:

```sh
python3 art/cast_house/tools/import_policy.py          # idempotent
godot --headless --path godot --editor --import
python3 art/cast_house/tools/import_policy.py --check  # exit 1 on a missing, orphan or off-policy sidecar
godot --headless --path godot -s tests/cast_house_import_test.gd
```

`tests/cast_house_import_test.gd` checks the imported result: no shadow mesh on any Cast House mesh, shadow casting on, LODs present, textures embedded, and shadow meshes still present on regular static scenes.

## Manifests

```sh
python3 art/cast_house/tools/manifests.py --probe report.json --out "$SCRATCH/manifests"
```

This writes `registru.json`, `reconciliere.json` and `cast-71-quantification.{json,md}` from canon, `index.gd`, the GLBs and the Stage-2 and Stage-3 records. For `--probe`, copy `tools/cast_recovery_test.gd` into `tests/` of a scratch copy of `godot/`, import, and run `godot --headless --path <copy> --script res://tests/cast_recovery_test.gd -- report.json`. `tools/cast_traces_test.gd` checks the 13 ground traces the same way. The manifests give each identity its own note. `mihai` is the hunter's child, not the player avatar. `grigore` (the scribe), `grajdar` (the manor stableman) and the ride module's Grigore the stablehand are three different people, and the last is not a Cast House key.

## Validate one role

`python3 art/cast_house/tools/cast_house.py routes|check|preview <key>` reads `roles/<key>/`. Run the generator there first, because `check` and `preview` need its GLBs. Delete the GLBs afterwards. Role notes link to some GLBs and preview renders. The renders were not kept with the sources; regenerate them with `preview`.

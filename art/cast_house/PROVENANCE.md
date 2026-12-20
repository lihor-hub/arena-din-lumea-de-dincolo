# Cast House provenance and rights

All 231 GLBs in `godot/atelier/cast_house/generated/` are original procedural work for this project. The scripts in `roles/*/` generate them with Blender's Python module. Like the other procedural art in this repository, they need no external asset and no redistribution licence.

| What | Source | Rights |
|---|---|---|
| Geometry, materials and vertex colours | `roles/<key>/*.py`, using only `bpy`, `bmesh`, `mathutils`, `numpy` and the Python standard library | Original to this project |
| 45 textures embedded in 21 GLBs (`ana`, `costea`, `ignat`, `nefartatul`, `rada`, `serban`, `vochita`) | Drawn pixel by pixel with `bpy.data.images.new` in those generators | Original to this project |
| Fit references | Tracked `godot/art/atelier/heads/*.glb`, `godot/art/voinic.glb`, and rulers exported from the game rig by `roles/*/rigla.gd` | Project assets. The heads `tools/build.py` and the role scripts read are adult heads (`abbey`, `court_nae`, `forge`, `scribe`, `sheep`, `steward`, `villager`, `watch`), which use the atelier's original section topology ([art/atelier/heads/README.md](../atelier/heads/README.md)). The rulers come from adult actors. No generator reads the three MPFB-derived child heads (`child`, `mihai`, `marioara`; MPFB credit and [CC0 1.0 text](../atelier/heads/MPFB-CC0.md) in that README). The `mihai` and `marioara` overlays only mount on them at runtime. Generators use fit references for measurement and fitting only. No head or Fighter mesh is exported. |
| Stage-2 refinements | `tools/refine_assets.py`: re-imports Stage-1 GLBs and adds or reshapes original geometry | Original to this project |
| Stage-3 art fit corrections | `tools/refine_art_fixes.py` (character art lane, 2026-12-20): re-imports seven roles' Stage-2 GLBs and refits or adds original geometry. Its inputs `fixes/art-geom/*.json.gz` are vertex data of the game's own runtime actors (`folk.gd` parts and the adult head meshes they mount), exported by `tools/export_actors.gd` and used only as fitting helpers. They are not exported. No MPFB-derived child head is among the inputs | Original to this project |
| Historical reference | Museum, archive and library records linked from `history/` and the role notes (cimec, Biblioteca Digitală, Muzeul Satului and others) | Documentary only. No photos, scans, traced embroidery or third-party meshes are included ([CONTRACT.md](CONTRACT.md)). |

Every GLB says `Khronos glTF Blender I/O v4.5.48` with no copyright field, like the other procedural GLBs in the repository. No file was downloaded, bought or scanned.

## Origin of the sources

The 71 role folders were preserved, with SHA-256 hashes, from the two authoring rounds: 59 keys from the first Cast House round and 12 (`dobra`, `gavril`, `iovan`, `lazar`, `maica`, `oana`, `petru_taietor`, `sandu`, `serban`, `sima`, `smaranda`, `toma`) from the arena-director round. They are byte-for-byte as handed over, except for these edits:

- `clopotar_vale/modele.py`, `grajdar/modele.py`, `lina/modelare.py`, `stanca/croi.py`: read the reference head from the argument or from `godot/art/atelier/heads/` instead of a private `src/` snapshot.
- `mircea/modelare.py`: the director's court cap fix (thinner band, 32 curls instead of 47). The script then burns the random draws of the dropped curls, so the vale helmet and both coats keep the author's original output.
- Six role notes: links into the old `src/` snapshot now point to the repository, and the Blender path names `$CAST_BPY_PYTHON`.

Preview renders and each author's local GLB outputs were not kept with the sources. `tools/build.py` regenerates the GLBs; `tools/cast_house.py preview` renders a role.

The role notes keep their handover text, but links to those missing renders, `dovezi/` folders and local GLB names were removed on 2026-12-21. Each affected note opens with an archival note that lists the missing files. Shipped GLBs are named by content hash in `godot/atelier/cast_house/generated/` and change when regenerated, so notes refer to a part by role and `form/socket` from `roles/<key>/role.json`.

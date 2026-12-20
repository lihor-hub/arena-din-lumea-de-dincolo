#!/usr/bin/env python3
"""Regenerate the Cast House handoff manifests from the committed catalog.

Inputs: canon/roles.json, fixes/fixes.json, roles/*/role.json, godot/atelier/cast_house/{index.gd,generated/},
plus the Stage-2 and Stage-3 (art) refinement records (old -> new GLB per slot) and, optionally, a fresh
tests/cast_recovery_test.gd report for runtime geometry.

Outputs (in --out): registru.json, reconciliere.json, cast-71-quantification.{json,md}.
"""
import argparse
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
REPO = ROOT.parents[1]
sys.dont_write_bytecode = True  # keep the source tree clean
sys.path.insert(0, str(TOOLS))
import cast_house as ch  # noqa: E402

# The second authoring round (arena-director); the other 59 keys come from the first Cast House round.
ROUND2 = {"dobra", "gavril", "iovan", "lazar", "maica", "oana", "petru_taietor", "sandu", "serban", "sima", "smaranda", "toma"}

# Identity notes that earlier manifests got wrong or left ambiguous.
IDENTITY = {
    "mihai": "Child, son of Petru the hunter (legend.Mihai, child base + Tailor.MIHAI). Not the player avatar.",
    "petru": "Petru the hunter, Mihai's father. Not the woodcutter (petru_taietor).",
    "petru_taietor": "Petru the woodcutter: trace-only key, distinct from petru (the hunter).",
    "grigore": "Grigore the scribe (Grigore, grămăticul), Toader's clerk, interior form only. "
               "Distinct from grajdar and from the ride module's Grigore the stablehand.",
    "grajdar": "The manor stableman (Grăjdarul conacului), unnamed, shares the villager actor with clopotar_vale only "
               "when the quest names him. Not Grigore the stablehand near Murg.",
    "clopotar_vale": "Old bell-ringer, default villager actor outdoors; the stableman swap uses the grajdar key.",
    "mircea": "Voivode Mircea (fort/court). The director's court.head cap fix now lives in roles/mircea/modelare.py; "
              "Stage 2 then replaced court.head and court.torso.",
}
NON_CAST_ACTORS = [{
    "actor": "GrigoreGrăjdarul",
    "name": "Grigore, grăjdarul",
    "where": "godot/ride/farm.gd, godot/ride/stablehand.gd (ride module, since 06498ed)",
    "cast_house": "Not a Cast House key and gets no overlays: godot/ride/ has no reference to atelier/cast_house; "
                  "runtime check in review thr_scqf4ixnv8 found 0 overlays.",
}]


def glb_stats(path):
    data = path.read_bytes()
    model = ch.glb_json(data)
    tris = sum(model["accessors"][p["indices"]]["count"] // 3 for m in model["meshes"] for p in m["primitives"])
    return {"bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(), "tris": tris,
            "images": len(model.get("images", []))}


def read_index(path):
    text = path.read_text(encoding="utf-8")
    roles = {}
    for m in re.finditer(r'^  "([a-z_]+)": \{"story": (\{.*?\}), "visual": \{\n(.*?)\n  \}\}', text, re.M | re.S):
        forms = {}
        for fm in re.finditer(r'^    "([a-z_]+)": \{(.*)\},?$', m.group(3), re.M):
            forms[fm.group(1)] = dict(re.findall(
                r'"([a-z_]+)": (?:preload\()?"res://atelier/cast_house/generated/([a-z_0-9]+\.glb)"', fm.group(2)))
        roles[m.group(1)] = {"story": json.loads(m.group(2)), "visual": forms}
    return roles


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--repo", type=Path, default=REPO)
    ap.add_argument("--refine", type=Path, default=ROOT / "fixes/stage2-refinements.json",
                    help="Stage-2 refinement record (old_glb/new_glb per slot) for the committed GLBs")
    ap.add_argument("--art", type=Path, default=ROOT / "fixes/art-refinements.json",
                    help="Stage-3 art record (refine_art_fixes.py manifest: old/new GLB per slot)")
    ap.add_argument("--probe", type=Path, help="cast_recovery_test.gd JSON report for the same catalog")
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args()

    cast = args.repo / "godot/atelier/cast_house"
    canon = ch.read_json(ROOT / "canon/roles.json")
    fixes = json.loads((ROOT / "fixes/fixes.json").read_text(encoding="utf-8"))
    fixes.pop("_source", None)
    index = read_index(cast / "index.gd")
    refine = json.loads(args.refine.read_text(encoding="utf-8"))["items"]
    probe = json.loads(args.probe.read_text(encoding="utf-8")) if args.probe else None
    on_disk = sorted(p.name for p in (cast / "generated").glob("*.glb"))
    referenced = sorted({g for r in index.values() for f in r["visual"].values() for g in f.values()})
    if sorted(canon["roles"]) != sorted(index) or on_disk != referenced:
        raise SystemExit("index.gd, canon and generated/ disagree")
    stats = {name: glb_stats(cast / "generated" / name) for name in on_disk}
    art_items = json.loads(args.art.read_text(encoding="utf-8"))["items"] if args.art.exists() else []
    art = {}
    for item in art_items:
        art.setdefault(item["role"], {})[f'{item["form"]}.{item["socket"]}'] = item
        if index[item["role"]]["visual"][item["form"]].get(item["socket"]) != item["new"]:
            raise SystemExit(f"art record does not match index.gd for {item['role']}/{item['form']}.{item['socket']}")
    refined = {}
    for item in refine:
        slot = f'{item["form"]}.{item["socket"]}'
        refined.setdefault(item["role"], {})[slot] = item
        later = art.get(item["role"], {}).get(slot)
        final = later["new"] if later and later["old"] == item["new_glb"] else item["new_glb"]
        if index[item["role"]]["visual"][item["form"]][item["socket"]] != final:
            raise SystemExit(f"refine record does not match index.gd for {item['role']}/{item['form']}.{item['socket']}")

    registry, reconciliation, rows = [], [], []
    for key in sorted(canon["roles"]):
        role, entry = canon["roles"][key], index[key]
        sheet = ch.read_json(ROOT / "roles" / key / "role.json")
        generator = sorted(p.name for p in (ROOT / "roles" / key).glob("*.py") if p.name not in ("masura.py", "plic.py"))
        glbs = sorted({g for f in entry["visual"].values() for g in f.values()})
        slot_count = sum(len(f) for f in entry["visual"].values())
        forms = sorted(entry["visual"])
        origin = "arena-director round 2" if key in ROUND2 else "cast-house round 1"
        registry.append({
            "id": key, "name": role["nume"], "origin": origin, "generator": generator,
            "forms": sheet["visual"],
            "generated": glbs,
            "bytes": sum(stats[g]["bytes"] for g in glbs),
            "glb": {g: stats[g] for g in glbs},
        })
        lookups = sorted(k for k in (probe or {}).get("lookups", {}) if k.split("/")[0] == key)
        reconciliation.append({
            "id": key, "name": role["nume"], "rank": role["rol_rang"], "offer": role["oferta"],
            "identity_note": IDENTITY.get(key),
            "origin": origin,
            "story_fix": "fixes/fixes.json" if key in fixes else None,
            "story_matches_role_json": entry["story"] == (fixes.get(key, {}).get("story") or sheet["story"]),
            "forms": forms,
            "refined_slots": {slot: {"old_glb": it["old_glb"], "new_glb": it["new_glb"],
                                     "tris": [it["before"]["tris"], it["after"]["tris"]]}
                              for slot, it in sorted(refined.get(key, {}).items())},
            "art_slots": {slot: {"old_glb": it["old"], "new_glb": it["new"], "tris": it["tris"], "fix": it["fix"]}
                          for slot, it in sorted(art.get(key, {}).items())},
            "entry_identical_to_stage1": key not in refined and key not in art,
            "scene_lookups": lookups,
            "bout_rigs": sorted(k for k in (probe or {}).get("bouts", {}) if k.split(":")[0] == key),
            "geometry": {k: probe["geometry"][k] for k in lookups if k in probe["geometry"]} if probe else None,
            "interaction": (probe or {}).get("interactions", {}).get(key),
        })
        rows.append({
            "id": key, "name": role["nume"], "origin": origin, "forms": forms, "form_count": len(forms),
            "non_folk_forms": len([f for f in forms if f != "folk"]), "folk_forms": int("folk" in forms),
            "has_trace": "trace" in forms, "slots": slot_count, "glb_parts": len(glbs),
            "refined_glbs": len(refined.get(key, {})),
            "art_glbs": len(art.get(key, {})),
            "disk_bytes": sum(stats[g]["bytes"] for g in glbs),
            "unique_tris": sum(stats[g]["tris"] for g in glbs),
            "slot_tris": sum(stats[g]["tris"] for f in entry["visual"].values() for g in f.values()),
            "note": IDENTITY.get(key, ""),
        })

    summary = {
        "characters_keys": len(rows),
        "with_body": sum(1 for r in rows if r["forms"] != ["trace"]),
        "trace_only": sorted(r["id"] for r in rows if r["forms"] == ["trace"]),
        "visual_forms_total": sum(r["form_count"] for r in rows),
        "visual_forms_non_folk": sum(r["non_folk_forms"] for r in rows),
        "visual_forms_folk_fallback": sum(r["folk_forms"] for r in rows),
        "visual_forms_traces": sum(r["has_trace"] for r in rows),
        "slots_total": sum(r["slots"] for r in rows),
        "glb_parts_total": len(on_disk),
        "refined_characters": len(refined),
        "refined_glb_parts": len(refine),
        "art_characters": len(art),
        "art_glb_parts": len(art_items),
        "art_new_slots": sum(1 for it in art_items if not it["old"]),
        "generated_total_bytes": sum(s["bytes"] for s in stats.values()),
        "unique_glb_tris": sum(s["tris"] for s in stats.values()),
        "slot_tris": sum(r["slot_tris"] for r in rows),
        "glbs_with_embedded_images": sum(1 for s in stats.values() if s["images"]),
        "embedded_images": sum(s["images"] for s in stats.values()),
        "non_cast_actors": NON_CAST_ACTORS,
    }
    if probe:
        summary["probe"] = {k: probe[k] for k in ("keys", "failure_count")} | {
            "lookups": len(probe["lookups"]), "bouts": len(probe["bouts"]), "interactions": len(probe["interactions"]),
            "spoilers": len(probe["spoilers"]), "unreached": len(probe["unreached"])}

    args.out.mkdir(parents=True, exist_ok=True)
    dump = lambda name, data: (args.out / name).write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    dump("registru.json", registry)
    dump("reconciliere.json", {"non_cast_actors": NON_CAST_ACTORS, "roles": reconciliation})
    dump("cast-71-quantification.json", {"summary": summary, "characters": rows})
    md = ["# Cast House: 71 characters", "",
          f"- Keys: **{summary['characters_keys']}** ({summary['with_body']} with a body, trace-only: {', '.join(summary['trace_only'])})",
          f"- Forms: **{summary['visual_forms_total']}** = {summary['visual_forms_non_folk']} region/mode forms "
          f"(incl. {summary['visual_forms_traces']} traces) + {summary['visual_forms_folk_fallback']} `folk` fallbacks; "
          f"{summary['slots_total']} mounted slots",
          f"- GLBs: **{summary['glb_parts_total']}** ({summary['generated_total_bytes']:,} bytes; {summary['unique_glb_tris']:,} unique tris, "
          f"{summary['slot_tris']:,} counted per slot); {summary['refined_glb_parts']} refined in Stage 2 across {summary['refined_characters']} characters; "
          f"{summary['art_glb_parts']} art fit corrections in Stage 3 across {summary['art_characters']} characters "
          f"({summary['art_new_slots']} new slot); "
          f"{summary['embedded_images']} procedural PNGs embedded in {summary['glbs_with_embedded_images']} GLBs",
          "- Not a Cast House key: Grigore, grăjdarul (`GrigoreGrăjdarul`, ride module), 0 overlays.", "",
          "| # | Key | Name | Origin | Forms | Slots | GLBs | Refined | Art | Unique tris | Note |",
          "|---:|---|---|---|---|---:|---:|---:|---:|---:|---|"]
    for n, r in enumerate(rows, 1):
        md.append(f"| {n} | `{r['id']}` | {r['name']} | {r['origin']} | {', '.join(r['forms'])} | {r['slots']} | "
                  f"{r['glb_parts']} | {r['refined_glbs']} | {r['art_glbs']} | {r['unique_tris']:,} | {r['note']} |")
    (args.out / "cast-71-quantification.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print(json.dumps({k: v for k, v in summary.items() if k != "non_cast_actors"}, ensure_ascii=False))


if __name__ == "__main__":
    main()

# Citește rigla și scrie vârfurile în coordonate Godot, pe plasă.
import bpy, sys, json
from pathlib import Path
src, dst = sys.argv[sys.argv.index("--")+1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
out = {}
dg = bpy.context.evaluated_depsgraph_get()
for o in bpy.context.scene.objects:
    if o.type != "MESH": continue
    m = o.evaluated_get(dg).to_mesh()
    pts = []
    for v in m.vertices:
        w = o.matrix_world @ v.co
        pts.append([round(w.x,4), round(w.z,4), round(-w.y,4)])
    out[o.name] = pts
Path(dst).write_text(json.dumps(out))
print("plase", len(out))

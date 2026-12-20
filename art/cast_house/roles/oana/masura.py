# Măsoară riglele Oanei și scrie tabelele de croi (coordonate Godot, spațiul articulației).
# 1. godot --headless --path <copie>/godot --script res://rigla.gd -- <rigle>
# 2. pentru fiecare GLB: python-ul Blender cu plic.py -- <rigla>.glb <rigla>.pts.json
# 3. python3 masura.py <rigle> [masuri.json]
import json, math, sys
R = sys.argv[1]
def load(n): return json.load(open(f"{R}/{n}.pts.json"))
out = {}
# --- Cap: anvelopa sferică în jurul centrului C, fără nodul canonic (18, 19, 20).
C = (0.0, 0.10, -0.01)
AZ = [i*7.5 for i in range(48)]
EL = [-55 + 5*i for i in range(30)]
pts = []
for n in ("repaus_head", "lucru_head"):
    for k, v in load(n).items():
        if not k.startswith("head"): continue
        if int(k.split("__")[-1]) in (18, 19, 20): continue
        pts += v
grid = [[0.0]*len(EL) for _ in AZ]
for x, y, z in pts:
    dx, dy, dz = x-C[0], y-C[1], z-C[2]
    r = math.sqrt(dx*dx+dy*dy+dz*dz)
    a = math.degrees(math.atan2(dx, dz)) % 360
    e = math.degrees(math.asin(dy/r))
    for i, A in enumerate(AZ):
        da = min(abs(a-A), 360-abs(a-A))
        if da > 6: continue
        for j, E in enumerate(EL):
            if abs(e-E) <= 4: grid[i][j] = max(grid[i][j], r)
# Golurile se umplu din vecini; apoi dilatare cu max pe 3x3 ca să nu rămână adâncituri.
for it in range(6):
    for i in range(len(AZ)):
        for j in range(len(EL)):
            if grid[i][j] == 0:
                nb = [grid[(i+di) % len(AZ)][j+dj] for di in (-1,0,1) for dj in (-1,0,1)
                      if 0 <= j+dj < len(EL) and grid[(i+di) % len(AZ)][j+dj] > 0]
                if nb: grid[i][j] = sum(nb)/len(nb)
# Dilatare numai pe azimut: pe verticală, binurile de ±4° se suprapun deja.
dil = [[max(grid[(i+di) % len(AZ)][j] for di in (-1,0,1))
        for j in range(len(EL))] for i in range(len(AZ))]
out["cap"] = {"C": C, "az": AZ, "el": EL, "r": [[round(v, 4) for v in row] for row in dil]}
# Nodul și cozile canonice, pentru învelire.
for k, v in load("repaus_head").items():
    if k.startswith("head") and int(k.split("__")[-1]) in (18, 19, 20):
        out[f"nod{int(k.split('__')[-1])}"] = v
# --- Trunchi: fața tunicii și fusta în toate cele trei faze.
fata = {}
fusta = {}
brate = []
for n in ("repaus_torso", "lucru_torso", "vorba_torso"):
    for k, v in load(n).items():
        own = k.split("__")[0]
        if "FittedTunic" in k or (own == "torso" and "Mantle" not in k):
            for x, y, z in v:
                if z < 0: continue
                key = (round(x/0.02), round(y/0.02))
                fata[key] = max(fata.get(key, -1), z)
        if "PleatedSkirt" in k or own == "hips":
            for x, y, z in v:
                key = (round(x/0.02), round(y/0.02))
                fusta[key] = max(fusta.get(key, -1), z)
        if own in ("upper_l", "upper_r", "elbow_l", "elbow_r", "wrist_l", "wrist_r"):
            brate += [[x, y, z] for x, y, z in v[::2]]
out["fata"] = [[k[0], k[1], round(v, 4)] for k, v in fata.items()]
out["fusta"] = [[k[0], k[1], round(v, 4)] for k, v in fusta.items()]
json.dump(out, open(f"{R}/croi.json", "w"))
if len(sys.argv) > 2:
    păstrat = {"cap": out["cap"], "nod": [out["nod18"], out["nod19"], out["nod20"]],
               "fata": [p for p in out["fata"] if abs(p[0]) <= 8 and -2 <= p[1] <= 33],
               "fusta": [p for p in out["fusta"] if -9 <= p[0] <= -1 and -12 <= p[1] <= 8]}
    json.dump(păstrat, open(sys.argv[2], "w"), separators=(",", ":"))
json.dump(brate, open(f"{R}/brate.json", "w"))
print("cap", len(pts), "fata", len(fata), "fusta", len(fusta), "brate", len(brate))

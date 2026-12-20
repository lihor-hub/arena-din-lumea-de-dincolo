#!/usr/bin/env python3
"""Slot-paired parity between two Cast House catalogs (index.gd + generated/).
Classes: identical (bytes) | equivalent (same nodes/meshes/materials/images, per-primitive
same vertex+triangle counts, every vertex attribute and triangle centroid within TOL of a
counterpart, both directions) | different (with the measured max deviation)."""
import json, re, struct, sys, hashlib, math
from collections import Counter, defaultdict
from pathlib import Path
def slots(index):
    out = {}; key = None
    for line in Path(index).read_text(encoding='utf-8').splitlines():
        m = re.match(r'  "([a-z_]+)": \{"story"', line)
        if m: key = m.group(1); continue
        m = re.match(r'    "([a-z_]+)": \{(.*)\}', line)
        if m and key:
            for sock, path in re.findall(r'"([a-z_]+)": (?:preload\()?"res://atelier/cast_house/generated/([^"]+)"', m.group(2)):
                out[(key, m.group(1), sock)] = path
    return out
def load(p):
    d = Path(p).read_bytes(); jl = struct.unpack_from('<I', d, 12)[0]
    return json.loads(d[20:20+jl]), d[28+jl:]
FMT = {5126: 'f', 5123: 'H', 5125: 'I', 5121: 'B'}; K = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = K[a['type']]
    vals = struct.unpack_from('<%d%s' % (a['count']*k, FMT[a['componentType']]), b, v.get('byteOffset', 0) + a.get('byteOffset', 0))
    return [vals[x*k:(x+1)*k] for x in range(a['count'])]
def nearest_max(P, Q, cell):
    """max over p in P of distance to nearest q in Q (grid hashed)."""
    g = defaultdict(list)
    for q in Q: g[tuple(math.floor(c / cell) for c in q)].append(q)
    worst = 0.0
    for p in P:
        k = tuple(math.floor(c / cell) for c in p); best = math.inf
        for off in range(3 ** len(k)):
            o = []; t = off
            for _ in k: o.append(t % 3 - 1); t //= 3
            for q in g.get(tuple(a + d for a, d in zip(k, o)), ()):
                best = min(best, max(abs(x - y) for x, y in zip(p, q)))
        worst = max(worst, best)
        if worst == math.inf: break
    return worst
def model(p):
    j, b = load(p); prims = {}
    for mi, m in enumerate(j['meshes']):
        for pi, pr in enumerate(m['primitives']):
            attrs = {n: acc(j, b, i) for n, i in pr['attributes'].items()}
            idx = [x[0] for x in acc(j, b, pr['indices'])]
            pos = attrs['POSITION']
            cent = [tuple(sum(pos[idx[t+s]][c] for s in range(3)) / 3 for c in range(3)) for t in range(0, len(idx), 3)]
            prims[(m.get('name'), pi)] = (pr.get('material'), attrs, cent)
    imgs = []
    for im in j.get('images', []):
        v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0)
        imgs.append((im.get('name'), hashlib.sha256(b[o:o+v['byteLength']]).hexdigest()))
    skel = {k: j.get(k) for k in ('asset', 'scene', 'scenes', 'nodes', 'materials', 'textures', 'samplers')}
    skel['meshes'] = [m.get('name') for m in j['meshes']]
    return skel, prims, imgs
def compare(a, c, tol):
    sa, pa, ia = model(a); sc, pc, ic = model(c); why = []; dev = 0.0
    if sa != sc: why.append('scene/node/material json')
    if ia != ic: why.append('images')
    if set(pa) != set(pc): why.append('primitive set'); return why, None
    for k in pa:
        ma, aa, ca = pa[k]; mc, ac, cc = pc[k]
        if ma != mc or set(aa) != set(ac): why.append(f'{k}: material/attributes'); continue
        if len(ca) != len(cc) or any(len(aa[n]) != len(ac[n]) for n in aa): why.append(f'{k}: counts'); continue
        for n in sorted(aa):
            dev = max(dev, nearest_max(aa[n], ac[n], 1e-3), nearest_max(ac[n], aa[n], 1e-3))
        dev = max(dev, nearest_max(ca, cc, 1e-3), nearest_max(cc, ca, 1e-3))
    if dev > tol: why.append(f'deviation {dev:.3g} > {tol:g}')
    return why, dev
def report(ref_i, ref_d, new_i, new_d, tol=1e-4):
    A, B = slots(ref_i), slots(new_i)
    if set(A) != set(B):
        raise ValueError(f'slot sets differ: {sorted(set(A) ^ set(B))}')
    res = {}; memo = {}
    for s in sorted(A):
        a, c = Path(ref_d, A[s]), Path(new_d, B[s])
        if a.read_bytes() == c.read_bytes(): res[s] = ('identical', A[s], B[s], [], 0.0); continue
        why, dev = memo.setdefault((a, c), compare(a, c, tol))
        res[s] = ('equivalent' if not why else 'different', A[s], B[s], why, dev)
    return {'tolerance_m': tol, 'slots': len(res), 'counts': Counter(v[0] for v in res.values()),
        'unique_ref_glbs': len(set(A.values())), 'unique_new_glbs': len(set(B.values())),
        'unique_identical_glbs': len({v[1] for v in res.values() if v[0] == 'identical'}),
        'non_identical': {'/'.join(k): {'class': v[0], 'reference': v[1], 'rebuilt': v[2], 'differs_in': v[3], 'max_deviation': v[4]}
                          for k, v in res.items() if v[0] != 'identical'}}
if __name__ == '__main__':
    tol = float(sys.argv[5]) if len(sys.argv) > 5 else 1e-4
    print(json.dumps(report(*sys.argv[1:5], tol=tol), indent=1, ensure_ascii=False))

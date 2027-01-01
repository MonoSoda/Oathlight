"""Vereinfacht Figuren fuer den Blick von weit oben: fern.py <Ordner> [Dreiecke]
Kanten fallen dort zusammen, wo sich die Form am wenigsten aendert. Farbe, Kennzeichen und Glied haengen am Dreieck,
deshalb laufen Farben nicht ineinander und Arme und Beine bewegen sich wie beim Vorbild."""
import sys, glob, json, heapq, os
import numpy as np
folder = sys.argv[1]; goal = int(sys.argv[2]) if len(sys.argv) > 2 else 330

MORE = dict(guard=470, spear=380) # Wappen und Helme brauchen etwas mehr

def simplify(d, goal):
    V = np.array(d['v']); I = np.array(d['i']).reshape(-1, 3)
    # Nur Ecken mit gleichem Glied und gleichem Kennzeichen gehoeren zusammen
    key = {}; pos = []; ident = []
    for i, p in enumerate(d['v']):
        k = (*[round(x, 4) for x in p], round(d['c'][i][3], 3), round(d['u'][i][0], 3))
        if k not in key: key[k] = len(pos); pos.append(np.array(p))
        ident.append(key[k])
    tris = [[ident[i] for i in t] for t in I]; corner = [list(t) for t in I]
    live = [len(set(t)) == 3 for t in tris]
    # Zusammenhaengende Teile: Klingen, Bogen, Arme und Beine behalten genug Dreiecke, Knoepfe und Naehte duerfen ganz wegfallen
    root = list(range(len(pos)))
    def find(x):
        while root[x] != x: root[x] = root[root[x]]; x = root[x]
        return x
    for t in tris:
        root[find(t[0])] = find(t[1]); root[find(t[1])] = find(t[2])
    part = [find(i) for i in range(len(pos))]; low = {}; high = {}; left = {}
    for i, r in enumerate(part): low[r] = np.minimum(low.get(r, pos[i]), pos[i]); high[r] = np.maximum(high.get(r, pos[i]), pos[i])
    for t, on in zip(tris, live): left[part[t[0]]] = left.get(part[t[0]], 0) + on
    size = {r: float(np.linalg.norm(high[r] - low[r])) for r in low}
    least = {r: 12 if size[r] > 0.42 else (8 if size[r] > 0.27 else 0) for r in low}
    Q = [np.zeros((4, 4)) for _ in pos]; at = [set() for _ in pos]; edge = {}
    def plane(n, p, w, vs):
        q = np.append(n, -n @ p); q = np.outer(q, q) * w
        for v in vs: Q[v] += q
    def shade(t): return np.array(d['c'][corner[t][0]][:3])
    for t, tri in enumerate(tris):
        if not live[t]: continue
        a, b, c = [pos[v] for v in tri]; n = np.cross(b - a, c - a); area = np.linalg.norm(n)
        if area < 1e-9: live[t] = False; continue
        plane(n / area, a, area * (3.0 if size[part[tri[0]]] > 0.27 else 1.0), tri)
        for v in tri: at[v].add(t)
        for k in range(3): edge.setdefault(tuple(sorted((tri[k], tri[(k + 1) % 3]))), []).append(t)
    for (u, v), ts in edge.items():
        # Raender und Farbgrenzen halten
        w = 6.0 if len(ts) == 1 else (14.0 * np.abs(shade(ts[0]) - shade(ts[1])).sum() if len(ts) == 2 else 0.0)
        if w > 0.05:
            a, b = pos[u], pos[v]; e = b - a; t = tris[ts[0]]; n = np.cross(pos[t[1]] - pos[t[0]], pos[t[2]] - pos[t[0]])
            m = np.cross(e, n); s = np.linalg.norm(m)
            if s > 1e-9: plane(m / s, a, w * (e @ e), (u, v))
    stamp = [0] * len(pos); heap = []
    def push(u, v):
        q = Q[u] + Q[v]; best = None
        for p in (pos[u], pos[v], (pos[u] + pos[v]) / 2):
            h = np.append(p, 1.0); cost = h @ q @ h
            if best is None or cost < best[0] - 1e-12: best = (cost, p)
        long = np.sum((pos[u] - pos[v]) ** 2)
        heapq.heappush(heap, (best[0] + long * 2e-4, u, v, stamp[u], stamp[v], tuple(best[1])))
    for u, v in edge: push(u, v)
    count = sum(live)
    while count > goal and heap:
        _, u, v, su, sv, p = heapq.heappop(heap)
        if stamp[u] != su or stamp[v] != sv or not at[u] or not at[v] or left[part[u]] <= least[part[u]]: continue
        p = np.array(p); flip = False
        for w in (u, v):
            for t in at[w]:
                tri = tris[t]
                if u in tri and v in tri: continue
                old = [pos[x] for x in tri]; new = [p if x == w else pos[x] for x in tri]
                a = np.cross(old[1] - old[0], old[2] - old[0]); b = np.cross(new[1] - new[0], new[2] - new[0])
                if a @ b < 0.15 * np.linalg.norm(a) * np.linalg.norm(b): flip = True; break
            if flip: break
        if flip: continue
        pos[u] = p; Q[u] = Q[u] + Q[v]
        for t in list(at[v]):
            tri = tris[t]
            if u in tri:
                live[t] = False; count -= 1; left[part[u]] -= 1
                for x in tri: at[x].discard(t)
            else:
                tri[tri.index(v)] = u; at[u].add(t)
        at[v].clear(); stamp[u] += 1; stamp[v] += 1
        for w in {x for t in at[u] for x in tris[t]} - {u}: push(*sorted((u, w)))
    out = {k: [] for k in 'vncu'}
    for t, tri in enumerate(tris):
        if not live[t]: continue
        a, b, c = [pos[x] for x in tri]; n = np.cross(b - a, c - a); n = n / max(np.linalg.norm(n), 1e-9)
        first = np.array(d['n'][corner[t][0]])
        if n @ first < 0: n = -n # Godot dreht andersherum
        for k in range(3):
            o = corner[t][k]; m = np.array(d['n'][o]) * 0.5 + n * 0.5; m = m / max(np.linalg.norm(m), 1e-9)
            out['v'].append([round(float(x), 4) for x in pos[tri[k]]]); out['n'].append([round(float(x), 4) for x in m]); out['c'].append(d['c'][o]); out['u'].append(d['u'][o])
    # Ecken mit gleichem Ort, gleicher Farbe und aehnlichem Licht teilen sich eine Richtung: Dann speichert Godot sie nur einmal
    same = {}
    for i in range(len(out['v'])): same.setdefault((*out['v'][i], *out['c'][i], *out['u'][i]), []).append(i)
    for spots in same.values():
        heaps = []
        for i in spots:
            n = np.array(out['n'][i])
            for h in heaps:
                if n @ h[0] > 0.55 * np.linalg.norm(h[0]): h[0] = h[0] + n; h[1].append(i); break
            else: heaps.append([n, [i]])
        for n, who in heaps:
            n = [round(float(x), 4) for x in n / max(np.linalg.norm(n), 1e-9)]
            for i in who: out['n'][i] = n
    return out, sum(1 for t in I), count

for f in sorted(glob.glob(folder + '/*.json')):
    if f.endswith('_fern.json'): continue
    out, was, now = simplify(json.load(open(f)), max(goal, MORE.get(os.path.basename(f)[:-5], 0))); json.dump(out, open(f[:-5] + '_fern.json', 'w')); print(os.path.basename(f)[:-5], was, '->', now)

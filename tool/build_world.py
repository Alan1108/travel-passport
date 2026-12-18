"""Build assets/data/world.json from Natural Earth 110m admin-0 GeoJSON.
Usage: python3 -I tool/build_world.py <ne_110m_admin_0_countries.geojson> assets/data/world.json
"""
import json, sys, math

NAME_FIX = {'France': 'FR', 'Norway': 'NO', 'N. Cyprus': None, 'Somaliland': None,
            'Kosovo': 'XK', 'Taiwan': 'TW'}

def code_of(p):
    for k in ('ISO_A2', 'ISO_A2_EH'):
        v = p.get(k)
        if v and len(v) == 2 and v.isalpha():
            return v
    return NAME_FIX.get(p.get('NAME'))

def perp(p, a, b):
    dx, dy = b[0]-a[0], b[1]-a[1]
    if dx == dy == 0:
        return math.hypot(p[0]-a[0], p[1]-a[1])
    return abs(dy*p[0]-dx*p[1]+b[0]*a[1]-b[1]*a[0]) / math.hypot(dx, dy)

def rdp(pts, eps):
    if len(pts) < 3:
        return pts
    m, idx = 0, 0
    for i in range(1, len(pts)-1):
        d = perp(pts[i], pts[0], pts[-1])
        if d > m:
            m, idx = d, i
    if m > eps:
        return rdp(pts[:idx+1], eps)[:-1] + rdp(pts[idx:], eps)
    return [pts[0], pts[-1]]

def ring(r):
    pts = [[round(x, 1), round(y, 1)] for x, y in r]
    out = []
    for p in pts:
        if not out or out[-1] != p:
            out.append(p)
    if len(out) > 1 and out[0] == out[-1]:
        out.pop()
    if len(out) < 3:
        return None
    out = rdp(out + [out[0]], 0.12)[:-1]
    return out if len(out) >= 3 else None

src, dst = sys.argv[1], sys.argv[2]
d = json.load(open(src))
res = []
for f in d['features']:
    p = f['properties']; c = code_of(p)
    if not c:
        continue
    g = f['geometry']
    polys = g['coordinates'] if g['type'] == 'MultiPolygon' else [g['coordinates']]
    rings = []
    for poly in polys:
        r = ring(poly[0])  # outer rings only
        if r:
            rings.append(r)
    if rings:
        res.append({'code': c, 'name': p.get('NAME') or p.get('ADMIN'), 'rings': rings})
json.dump({'countries': res}, open(dst, 'w'), separators=(',', ':'), ensure_ascii=False)
print(len(res), 'countries')

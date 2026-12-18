#!/usr/bin/env python3
"""Build assets/data/cities.json from GeoNames cities15000.txt.

Usage: python3 -I tool/build_cities.py path/to/cities15000.txt [out.json]
Keeps cities >= MIN_POP plus national/regional capitals (PPLC, PPLA).
Output rows: [asciiname, alpha2, lat, lon, population, admin1 (province/state, ascii)].
Usage: python3 -I tool/build_cities.py cities15000.txt out.json admin1CodesASCII.txt
"""
import csv, json, sys

MIN_POP = 100_000
MIN_POP_CAPITAL = 15_000
src = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else 'assets/data/cities.json'
ADMIN = {}
if len(sys.argv) > 3:
    with open(sys.argv[3], encoding='utf-8') as f:
        for line in f:
            k, _, a, _ = line.rstrip('\n').split('\t')
            ADMIN[k] = a
ALIASES = {'Santiago de Queretaro': 'Queretaro'}
rows, seen = [], set()
with open(src, encoding='utf-8', newline='') as f:
    for r in csv.reader(f, delimiter='\t', quoting=csv.QUOTE_NONE):
        name, cc, fcode, pop = r[2] or r[1], r[8], r[7], int(r[14] or 0)
        name = ALIASES.get(name, name)
        keep = pop >= MIN_POP or (fcode in ('PPLC', 'PPLA') and pop >= MIN_POP_CAPITAL)
        if not keep:
            continue
        key = (name.lower(), cc, round(float(r[4]), 0), round(float(r[5]), 0))
        if key in seen:
            continue
        seen.add(key)
        rows.append([name, cc, round(float(r[4]), 2), round(float(r[5]), 2), pop, ADMIN.get(cc + '.' + r[10], '')])
rows.sort(key=lambda x: -x[4])
with open(out, 'w', encoding='utf-8') as f:
    json.dump(rows, f, ensure_ascii=False, separators=(',', ':'))
print(len(rows), 'cities')

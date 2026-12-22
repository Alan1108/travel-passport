"""Add a Spanish name ("name_es") to every entry of assets/data/countries.json.

Names come from Unicode CLDR through Apple Foundation
(Locale("es").localizedString(forRegionCode:)), so this needs macOS with
`swift` on the PATH. Run from the repo root:

    python3 tool/add_country_names_es.py
"""
import json
import subprocess
import tempfile

PATH = 'assets/data/countries.json'
OVERRIDES = {'CI': 'Costa de Marfil'}

SWIFT = r'''
import Foundation
let es = Locale(identifier: "es")
for c in CommandLine.arguments.dropFirst() {
  print("\(c)\t\(es.localizedString(forRegionCode: c) ?? "")")
}
'''

with open(PATH, encoding='utf-8') as f:
    countries = json.load(f)

with tempfile.NamedTemporaryFile('w', suffix='.swift', delete=False) as s:
    s.write(SWIFT)
out = subprocess.run(['swift', s.name, *[c['code'] for c in countries]],
                     check=True, capture_output=True, text=True).stdout
names = dict(line.split('\t', 1) for line in out.splitlines() if '\t' in line)

for c in countries:
    name = OVERRIDES.get(c['code']) or names.get(c['code'], '').strip()
    c['name_es'] = name or c['name']

with open(PATH, 'w', encoding='utf-8') as f:
    json.dump(countries, f, ensure_ascii=False, indent=0)
print(f'{len(countries)} countries, name_es added')

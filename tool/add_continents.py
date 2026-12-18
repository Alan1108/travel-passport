#!/usr/bin/env python3
"""Adds a 'continent' field to assets/data/countries.json. Run from repo root."""
import json
M = {
 'Africa': "DZ AO BJ BW BF BI CM CV CF TD KM CG CD CI DJ EG GQ ER SZ ET GA GM GH GN GW KE LS LR LY MG MW ML MR MU YT MA MZ NA NE NG RE RW ST SN SC SL SO ZA SS SH SD TZ TG TN UG EH ZM ZW TF",
 'Asia': "AF AM AZ BH BD BT IO BN KH CN CX CC CY GE HK IN ID IR IQ IL JP JO KZ KW KG LA LB MO MY MV MN MM NP KP OM PK PS PH QA SA SG KR LK SY TW TJ TH TL TR TM AE UZ VN YE",
 'Europe': "AX AL AD AT BY BE BA BG HR CZ DK EE FO FI FR DE GI GR GG VA HU IS IE IM IT JE XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SJ SE CH UA GB GS",
 'North America': "AI AG AW BS BB BZ BM BQ VG CA KY CR CU CW DM DO SV GL GD GP GT HT HN JM MQ MX MS NI PA PR BL KN LC MF PM VC SX TT TC US UM VI",
 'South America': "AR BO BR CL CO EC FK GF GY PY PE SR UY VE",
 'Oceania': "AS AU CK FJ PF GU KI MH FM NR NC NZ NU NF MP PW PG PN WS SB TK TO TV VU WF",
 'Antarctica': "AQ",
}
code2 = {}
for cont, s in M.items():
    for c in s.split():
        assert c not in code2, c
        code2[c] = cont
p = 'assets/data/countries.json'
data = json.load(open(p))
missing = [c['code'] for c in data if c['code'] not in code2]
assert not missing, missing
extra = set(code2) - {c['code'] for c in data}
print('extra (not in file, harmless):', extra)
for c in data: c['continent'] = code2[c['code']]
json.dump(data, open(p, 'w'), ensure_ascii=False, indent=0)
print('mapped', len(data))

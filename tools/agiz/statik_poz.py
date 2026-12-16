#!/usr/bin/env python3
"""G33b: lip_sync.gd POZ tablosundan tutulan, vurgulu tek vizemin oyun pozunu (LipSync.statik_poz ile aynı formül) üretir
→ tools/agiz/statik_poz.json {vizem: [çene, yuvarlak, geniş]}. AGIZBIRIM (tests/_agiz33b/birim.gd) oyundakiyle karşılaştırır."""
import os, re, json
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
s = open(os.path.join(K, "scripts", "npc", "lip_sync.gd")).read()
blok = s[s.index("const POZ := ["):]
blok = blok[:blok.index("\n]")]
sat = re.findall(r"\[([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\],\s*# (\w+)", blok)
olu = float(re.search(r"const CENE_OLU := ([0-9.]+)", s).group(1))
AD = {"DINLENME": "SESSIZ", "KAPALI": "MBP", "F": "F", "YUVARLAK_O": "O", "YUVARLAK_U": "U", "GENIS_E": "E", "GENIS_I": "I",
      "ACIK": "A", "ORTA": "ORTA", "DIS": "DIS"}
out = {}
for x, y, z, ad in sat:
    x, y, z = float(x), float(y), float(z)
    x = min(max((x - olu) / (1 - olu), 0.0), 1.0)
    y *= 0.5 + 0.5 * min(x / 0.4, 1.0)
    z *= 0.35 + 0.65 * min(x / 0.5, 1.0)
    out[AD[ad]] = [round(x, 4), round(y, 4), round(z, 4)]
sira = ["A", "E", "I", "O", "U", "ORTA", "DIS", "F", "MBP", "SESSIZ"]
json.dump({k: out[k] for k in sira}, open(os.path.join(K, "tools", "agiz", "statik_poz.json"), "w"), indent=1)
print("STATIK", json.dumps({k: out[k] for k in sira}))

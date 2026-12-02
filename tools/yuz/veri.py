#!/usr/bin/env python3
"""olcu.json → scripts/npc/g_deri_yuz_veri.gd (oyunun okuduğu model başına yüz ölçüleri)."""
import os, json
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
olc = json.load(open(os.path.join(K, "tools", "yuz", "olcu.json")))
sat = []
for ad in sorted(olc):
    r = olc[ad]
    if not r.get("yuz"):
        continue
    kap = r.get("kapak") or [None, None]
    # KARAR 2: kırpma elle doğrulanan ya da kapak denetiminden geçen modelde; geçmeyende 0 (kırpma yok)
    kok = bool(r.get("kapak_ok"))   # elle doğrulanmış olsa da kapak geometri denetiminden geçmeli
    kap = [round(x, 4) if (x is not None and kok) else 0.0 for x in kap]
    genlik = 1.0 if r.get("dogrulandi") else 0.7
    sat.append('\t"%s": {"ipd": %.5f, "kapak": [%s, %s], "boyali": "%s", "genlik": %.2f, "cene": %.4f, "dogrulandi": %s},' % (
        ad, r["ipd"], kap[0], kap[1], r.get("boyali") or "", genlik, r.get("jaw_aci", 0.30), "true" if r.get("dogrulandi") else "false"))
yaz = ["extends RefCounted", "## ÜRETİLDİ: tools/yuz/veri.py (tools/yuz/olcu.json). Elle düzenleme; aracı koşun.",
       "## ipd: göz arası (model birimi, poz ölçeği), kapak: göz kapağı kapanma açısı (0: kırpma yok), boyali: dokuda",
       "## boyalı ifade (gülümseme kapalı), genlik: otomatik (elle doğrulanmamış) modelde düşük genlik, cene: tam açık çene\n## açısı (rad; çene ucu boyun %2'si iner).", "const M := {"] + sat + ["}", ""]
open(os.path.join(K, "scripts", "npc", "g_deri_yuz_veri.gd"), "w").write("\n".join(yaz))
print("VERI model=%d" % len(sat))

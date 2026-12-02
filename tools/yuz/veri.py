#!/usr/bin/env python3
"""olcu.json → scripts/npc/g_deri_yuz_veri.gd (oyunun okuduğu model başına yüz ölçüleri)."""
import os, sys, json
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(K, "tools", "yuz"))
from sayfa import POZ
olc = json.load(open(os.path.join(K, "tools", "yuz", "olcu.json")))
sat = []
yok = []
for ad in sorted(olc):
    r = olc[ad]
    if not r.get("yuz"):
        yok.append('\t"%s": "%s",' % (ad, str(r.get("neden", "")).replace('"', "'")))
        continue
    kap = r.get("kapak") or [None, None]
    # KARAR 2: kırpma elle doğrulanan ya da kapak denetiminden geçen modelde; geçmeyende 0 (kırpma yok)
    kok = bool(r.get("kapak_ok"))
    kap = [round(x, 4) if (x is not None and kok) else 0.0 for x in kap]
    genlik = 1.0 if r.get("dogrulandi") else 0.7
    sat.append('\t"%s": {"ipd": %.5f, "kapak": [%s, %s], "boyali": "%s", "genlik": %.2f, "cene": %.4f, "dogrulandi": %s, '
               '"acik": %.3f, "dar": %s, "ucgen_ek": %d},' % (
        ad, r["ipd"], kap[0], kap[1], r.get("boyali") or "", genlik, r.get("jaw_aci", 0.30), "true" if r.get("dogrulandi") else "false",
        r.get("acik_cene_yuzde", 0.0), "true" if r.get("dar") else "false", int(r.get("ucgen_ek", 0))))


def gd(v):
    if isinstance(v, dict):
        return "{" + ", ".join('"%s": %s' % (k, gd(x)) for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "Vector3(%s)" % ", ".join(repr(float(x)) for x in v)
    return repr(float(v))


poz = ["const POZ_PY := {"] + ['\t"%s": %s,' % (k, gd(v)) for k, v in POZ.items()] + ["}"]
yaz = ["extends RefCounted", "## ÜRETİLDİ: tools/yuz/veri.py (tools/yuz/olcu.json). Elle düzenleme; aracı koşun.",
       "## ipd: göz arası (model birimi, poz ölçeği), kapak: göz kapağı kapanma açısı (0: kırpma yok), boyali: dokuda",
       "## boyalı ifade (gülümseme kapalı), genlik: otomatik (elle doğrulanmamış) modelde düşük genlik, cene: tam açık çene",
       "## açısı (rad; G31b: tam açık = min(çene ucu boyun %1,5'i, dudak açıklığı 0,45 × dudak genişliği)), acik: tam açık",
       "## çene ucu inişi (boyun %'si), dar: dudak sınırı bağlayıcı (dar ağız), ucgen_ek: araç eki üçgen sayısı.",
       "const M := {"] + sat + ["}", "## Yüzü olmayan modeller (neden); YUZTEST bunları hata saymaz, verisi olmayan ötekini sayar",
       "const YUZ_YOK := {"] + yok + ["}", "## tools/yuz/sayfa.py POZ (g_deri_yuz.gd POZ ile eşitliği YUZTEST denetler)"] + poz + [""]
open(os.path.join(K, "scripts", "npc", "g_deri_yuz_veri.gd"), "w").write("\n".join(yaz))
print("VERI model=%d yuz_yok=%d" % (len(sat), len(yok)))

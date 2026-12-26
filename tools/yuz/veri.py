#!/usr/bin/env python3
"""olcu.json → scripts/npc/g_deri_yuz_veri.gd (oyunun okuduğu model başına yüz ölçüleri)."""
import os, sys, json
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(K, "tools", "yuz"))
from sayfa import POZ
olc = json.load(open(os.path.join(K, "tools", "yuz", "olcu.json"), encoding="utf8"))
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
    # G31c (madde 5, DÜZELTME 6–7): konuşma çarpanı — sesli karelerde (LipSync > 0,05) ağız ağırlığı ortalaması ≈ 0,27
    # (sahip.gd ölçüsü, gerçek ses); hedef konuşma ortalaması %1,0 → çarpan = 1 / (0,27 × tam açık %), 1–3 arası (ağırlık
    # 1'e kırpılır: tepede ağız tam açık). Sesle ölçülmüş model: olcu.json konusma_carpan
    acik_ = float(r.get("acik_cene_yuzde") or 1.45)
    konusma = float(r.get("konusma_carpan") or min(max(1.0 / (0.27 * max(acik_, 0.3)), 1.0), 3.0))
    sat.append('\t"%s": {"ipd": %.5f, "kapak": [%s, %s], "boyali": "%s", "genlik": %.2f, "cene": %.4f, "dogrulandi": %s, '
               '"acik": %.3f, "dar": %s, "ucgen_ek": %d, "konusma": %.2f, "kose_o": %.2f, "kose_e": %.2f, "kose_g": %.2f, "cene_a": %.3f, "yuvarlak_k": %.3f%s},' % (
        ad, r["ipd"], kap[0], kap[1], r.get("boyali") or "", genlik, r.get("jaw_aci", 0.30), "true" if r.get("dogrulandi") else "false",
        r.get("acik_cene_yuzde", 0.0), "true" if r.get("dar") else "false", int(r.get("ucgen_ek", 0)), konusma,
        float(r.get("kose_o", 1.0)), float(r.get("kose_e", 1.0)), float(r.get("kose_g", 1.0)), float(r.get("cene_a", 0.8)),
        float(r["agiz_yar"]) / float(r["ipd"]) / 0.40 if r.get("agiz_yar") else 1.0,
        (', "g33c": true' if r.get("g33c") else "")
        + ("".join(', "%s": %.2f' % (a, float(r[a])) for a in ("kose_on", "kose_ic", "kis") if a in r))
        + (', "dudak": [%.3f, %.3f, %.3f]' % tuple((x / 255.0) ** 2.2 for x in r["dudak_renk"]) if "dudak_renk" in r else "")))


# Başka ekibin elle eklediği, olcu.json'da kaydı olmayan satır (1815 erleri gibi) silinmez, sona taşınır
VERI = os.path.join(K, "scripts", "npc", "g_deri_yuz_veri.gd")
EK = []
if os.path.exists(VERI):
    for x in open(VERI, encoding="utf8").read().split("const M := {")[-1].split("\n}")[0].splitlines():
        ad = x.split('"')[1] if x.startswith('\t"') else ""
        if ad and ad not in olc:
            EK.append(ad)
            sat.append(x)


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
       "## çene ucu inişi (boyun %'si), dar: dudak sınırı bağlayıcı (dar ağız), ucgen_ek: araç eki üçgen sayısı,",
       "## konusma: G31c konuşma çarpanı (ağız ağırlıkları × konusma, 1'e kırpılır; g_deri_yuz.gd _uygula).",
       "## kose_o / kose_e: G33 vizem köşe (agiz_o yuvarlak / agiz_e geniş) çarpanı; köşe oynarken perde taşan modelde < 1",
       "## (tools/agiz/kose_sinir.py).",
       "## yuvarlak_k: G33b O/U köşe içe ötelemesi çarpanı (ağız yarı genişliği / 0,40 ipd; tools/yuz/sayfa.py yuvarlak_k).",
       "## kose_g: G33b açık ağızda (konuşurken) gülümseme köşesi çarpanı (tools/agiz/kose_sinir.py).",
       "## g33c: G33c ağız geometrisi (tools/yuz/agiz3.py: dudak rulosu, cep, diş yayı, dil; oyun içi ağız boyaması yok).",
       "## cene_a: G33b vizem A'nın tam çene ağırlığı (A'da yakın karede dudak arası ≈ yüz boyunun 0,078'i; tools/agiz/cene_a.py).",
       "## kose_on / kose_ic: agizR O/U (agiz_o, vz_O, vz_U) köşe öne / içe ötelemesi (ipd; yoksa POZ: 0,16 / −0,26;",
       "## tests/_agizR/kose_ou.py: YUZTASMA artırmayan en büyük öne, içe −0,18…−0,26 içinde en küçük D).",
       "## kis: ağzı yanlış yerde kesilmiş, yeniden kesilemeyen modelde açıklık çarpanı (olcu.json kis; YUZ_KIS0=1 kapatır).",
       "## dudak: kapalı dudağın rengi (doğrusal; tools/yuz/dudak_renk.py): açık ağızda dudak şeridi bununla boyanır.",
       "const M := {"] + sat + ["}", "## Yüzü olmayan modeller (neden); YUZTEST bunları hata saymaz, verisi olmayan ötekini sayar",
       "const YUZ_YOK := {"] + yok + ["}", "## tools/yuz/sayfa.py POZ (g_deri_yuz.gd POZ ile eşitliği YUZTEST denetler)"] + poz + [""]
open(VERI, "w", encoding="utf8", newline="\n").write("\n".join(yaz))
print("VERI model=%d yuz_yok=%d%s" % (len(sat), len(yok), "  olcu.json'da olmayip korunan: " + ", ".join(EK) if EK else ""))

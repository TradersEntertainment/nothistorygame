#!/usr/bin/env python3
"""AĞIZ PANOSU (oyunsuz): konuşan her modelin ağzı dinlenmede ve A, O, E pozunda, önden, 25° ve 75° yandan, yüz yakınından tek
sayfada. Pozlar ve model ayarları oyundakiyle aynı (scripts/npc/g_deri_yuz_veri.gd M, lip_sync.gd POZ). Ağız yamalı modeller
(g_deri_yuz_yama_veri.gd ACI) burada çizilmez: onların şekilleri karışım şekli, yalnız oyun içi panoda (tests/_cevre/yuz_pano).
Kullanım: agiz_pano.py <çıktı klasörü> [ad ...]   (YUZ_KADRO: kadro klasörü)
Çıktı: <klasör>/pano_NN.jpg (sayfada 10 model)"""
import os, sys, re, json
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, doku, cizdoku, ON, rot_y
from sayfa import uygula, poz_karisim

KOD = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts", "npc"))
# lip_sync.gd POZ: çene, yuvarlak, geniş
SES = {"A": (1.0, 0.0, 0.25), "O": (0.70, 0.80, 0.0), "E": (0.68, 0.0, 0.80)}
PLAN = [(0, "-"), (0, "A"), (0, "O"), (0, "E"), (25, "A"), (75, "-"), (75, "A")]      # (bakış açısı, poz); 75: bıyığın önüne taşan ağız yandan görünür
BOY = 230


def veri():
    """g_deri_yuz_veri.gd M → {ad: ayar}"""
    M = {}
    for s in open(os.path.join(KOD, "g_deri_yuz_veri.gd"), encoding="utf8"):
        e = re.match(r'\s*"([^"]+)": (\{.*\}),?\s*$', s)
        if e and "\"ipd\"" in s:
            M[e.group(1)] = json.loads(e.group(2))
    return M


def parca_veri(klasor):
    """Yeni kesimin ölçüleri (yuz.py --parca çıktıları) → M satırı: veri.py ile aynı kural"""
    M = {}
    for f in os.listdir(klasor):
        if not f.endswith(".json"):
            continue
        for ad, r in json.load(open(os.path.join(klasor, f))).items():
            if not r.get("yuz"):
                continue
            acik = float(r.get("acik_cene_yuzde") or 1.45)
            M[ad] = dict(ipd=r["ipd"], kapak=[0.0, 0.0], genlik=1.0 if r.get("dogrulandi") else 0.7, cene=r.get("jaw_aci", 0.30),
                         konusma=min(max(1.0 / (0.27 * max(acik, 0.3)), 1.0), 3.0), kose_o=float(r.get("kose_o", 1)), kose_e=float(r.get("kose_e", 1)),
                         cene_a=float(r.get("cene_a", 0.8)), yuvarlak_k=float(r["agiz_yar"]) / float(r["ipd"]) / 0.40 if r.get("agiz_yar") else 1.0)
    return M


def yamali():
    t = open(os.path.join(KOD, "g_deri_yuz_yama_veri.gd"), encoding="utf8").read()
    return set(json.loads(re.search(r"const ACI := (\{.*?\})", t).group(1)))


def olc_yap(v):
    """oyunun ayarı → sayfa.py ölçü sözlüğü"""
    ipd = v["ipd"] * v.get("genlik", 1.0)
    return dict(ipd=ipd, jaw_aci=v["cene"], kapak=v.get("kapak", [0, 0]), agiz_yar=v.get("yuvarlak_k", 1.0) * 0.40 * ipd,
                kose_on=v.get("kose_on", 0.16), kose_ic=v.get("kose_ic", -0.26))


def poz(v, ses):
    c, o, e = SES[ses]
    kis = v.get("kis", 1.0)
    return dict(agiz_ac=c * v["cene_a"] * kis, agiz_o=o * v["kose_o"] * kis, agiz_e=e * v["kose_e"] * kis)


def bir(ad_v):
    ad, v = ad_v
    try:
        m = yukle(ad)
        tex = doku(m)
        k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
        kas = (k("Kas_R") + k("Kas_L")) / 2; agz = (k("Agiz_R") + k("Agiz_L")) / 2
        mer = kas * 0.42 + agz * 0.58
        ol = max(np.linalg.norm(kas - agz) * 1.05, v["ipd"] * 1.5)
        sec = np.linalg.norm(m["P"] - mer, axis=1) < ol * 2.2
        tri = m["I"][sec[m["I"]].any(1)]
        olc = olc_yap(v)
        sat = []
        for a, ses in PLAN:
            R = ON @ rot_y(a).T if a else ON
            q = mer @ R.T
            P = m["P"] if ses == "-" else uygula(m, poz_karisim(ad, olc, poz(v, ses)))
            sat.append(cizdoku(P, tri, m["UV"], tex, R, (q[0], q[1]), ol, boy=BOY, vc=m["C"])[0])
        im = Image.fromarray(np.concatenate(sat, 1))
        ImageDraw.Draw(im).text((4, 3), "%s%s" % (ad, "" if v.get("dogrulandi") else " *"), fill=(255, 255, 0))
        return ad, np.asarray(im), ""
    except Exception as e:
        return ad, None, repr(e)


if __name__ == "__main__":
    cik = sys.argv[1]; os.makedirs(cik, exist_ok=True)
    M = veri(); Y = yamali()
    if os.environ.get("YUZ_PARCA"):      # yeni kesim: ölçüler parça dosyalarından, modeller YUZ_KADRO klasöründen
        Mp = parca_veri(os.environ["YUZ_PARCA"]); M.update(Mp); sys.argv += sorted(Mp) if len(sys.argv) < 3 else []
    adlar = sys.argv[2:] or [a for a in sorted(M) if a not in Y]
    with Pool(int(os.environ.get("IS", "8"))) as p:
        son = p.map(bir, [(a, M[a]) for a in adlar], chunksize=1)
    ims = [i for _, i, _ in son if i is not None]
    for a, i, h in son:
        if i is None:
            print("YOK", a, h)
    N = int(os.environ.get("SAYFA", "10"))
    for s in range(0, len(ims), N):
        Image.fromarray(np.concatenate(ims[s:s + N], 0)).save(os.path.join(cik, "pano_%02d.jpg" % (s // N)), quality=90)
    print("PANO", len(ims), "model")

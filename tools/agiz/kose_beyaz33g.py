#!/usr/bin/env python3
"""G33g BEYAZ KÖŞE ÇİZGİSİ — BÜTÜN KADRO, ÖNCE/SONRA (figüran2 = osm_ulema: kapalıya yakın konuşmada köşede ince beyaz çizgi).
kose_cizgi33g.py yalnız dudak çokgeni DIŞINDAKİ dişi sayar; figüran2 çizgisi ise çokgen İÇİNDE, köşeye kadar uzanan parlak diş
şerididir. Bu araç renkli çizer (doku × COLOR_0, ortak.cizdoku) ve oyundaki diş gölgesini (g_deri_yuz.gd dis_golge(): kapalıya
yakın 0,38, çene vizemi 0,10→0,45 arası 1,0'a, yuvarlaklıkta ×(1 − 0,6 × o)) diş üçgenlerine doğrusal uzayda uygular.
Köşe dişi (DIS_KOSE: dar aralıkta diş merkezden uzaklıkla × 0,25'e) de uygulanır. Ölçü: KÖŞE bölgesinde (ağız yarı genişliğinin dış %45'i) çevre teninden PARLAK (ışık > ten medyanı + 8) diş pikseli.
  önce: yedek GLB (--once=<klasör>) + G33f POZ (agiz_o DudakUst +0,045) + diş gölgesi yok
  sonra: kadro GLB + bugünkü sayfa.POZ + diş gölgesi
  python3 tools/agiz/kose_beyaz33g.py --once=<klasör> [--is=N] [--kare=<klasör>] [ad ...]
Satır: KOSEBEYAZ model=<ad> once=<px> sonra=<px> en_kotu=<poz@açı>; son: KOSEBEYAZ_TOPLAM (yeni = sonra > once + 4)"""
import os, sys, json, copy
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from PIL import Image
from ortak import yukle, doku, cizdoku, ON, rot_y
import sayfa
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
# vizem çenesi (A = 1) cinsinden küçük/orta açıklık pozları (figüran kıpırtısı, sohbet, orta vizem, gülümseme, O)
POZ = {"kip03": {"agiz_ac": 0.03}, "kip10": {"agiz_ac": 0.10}, "soh15e": {"agiz_ac": 0.15, "agiz_e": 0.7},
       "orta": {"agiz_ac": 0.196, "agiz_e": 0.121}, "soh20g": {"agiz_ac": 0.20, "gulumse": 0.35},
       "soh25e": {"agiz_ac": 0.25, "agiz_e": 0.7}, "soh30o": {"agiz_ac": 0.30, "agiz_o": 0.7}}
ACI = [0, 15, -15, 30, -30]
BOY = 192
ONCE = None
KARE = None
POZ_YENI = copy.deepcopy(sayfa.POZ)
POZ_ESKI = copy.deepcopy(sayfa.POZ)
POZ_ESKI["agiz_o"]["DudakUst"]["t"] = [0.17, 0.045, 0.0]
POZ_ESKI["agiz_o"]["Agiz"]["t"] = [0.16, 0.0, -0.36]     # G33f köşe içe (G33g tur 3: 0,26)
# G33g tur 2: g_deri_yuz.gd ile aynı (DIS_KAPALI 0,38 → 0,22, DIS_YUV 0,6 → 0,75; kararan diş sıcak: × mix((1, 0,72, 0,66), 1, an))
DIS_KAPALI, DIS_ACIK, DIS_YUV, DIS_KOSE = 0.22, (0.10, 0.45), 0.75, 0.25
DIS_PARLAK = 0.78     # G33h tur 1 (g_deri_yuz.gd DIS_PARLAK; G33g tur 3: 0,86)
SICAK = np.array([1.0, 0.72, 0.66], np.float32)


def ss(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def dis_golge(ac, o):
    return (DIS_KAPALI + (1 - DIS_KAPALI) * ss(DIS_ACIK[0], DIS_ACIK[1], ac)) * (1 - DIS_YUV * min(max(o / 0.8, 0), 1))


def srgb2lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin2srgb(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - 0.055)


def olc(ad, o, m, tex, sinif, gol, kareler, etiket):
    ipd = float(o["ipd"])
    ust = np.array(m["g31b"]["dudak_ust"])
    mc = 0.5 * (m["P"][ust[0]] + m["P"][ust[-1]])
    ko = float(o.get("kose_o", 1.0)); ke = float(o.get("kose_e", 1.0)); ca = float(o.get("cene_a", 0.8))
    top = 0; en = (-1, "-")
    for pz, ag0 in POZ.items():
        ag = {k: (x * ko if k == "agiz_o" else x * ke if k == "agiz_e" else x * ca if k == "agiz_ac" else x) for k, x in ag0.items()}
        P2 = uygula(m, poz_karisim(ad, o, ag))
        f = dis_golge(ag0.get("agiz_ac", 0.0), ag0.get("agiz_o", 0.0)) if gol else 1.0
        for aci in ACI:
            R = ON @ rot_y(aci).T
            q = mc @ R.T
            ol = 1.0 * ipd
            img, tid, _ = cizdoku(P2, m["I"], m["UV"], tex, R, (q[0], q[1]), ol, boy=BOY, isik=True, vc=m["C"])
            sc = np.where(tid >= 0, sinif[np.maximum(tid, 0)], -1)
            c = img.astype(np.float32) / 255.0
            Q = P2 @ R.T
            sx = (Q[ust, 0] - q[0]) / ol * (BOY / 2) + BOY / 2
            xs = np.arange(BOY)[None, :].repeat(BOY, 0)
            cx = 0.5 * (sx.min() + sx.max()); yg = 0.5 * (sx.max() - sx.min())
            if gol:
                # köşe dişi (g_deri_yuz.gd DIS_KOSE): dar aralıkta merkezden uzaklığa göre (u = |x − orta| / (yarı genişlik × 1,15))
                kg = 1.0 - ss(DIS_ACIK[0], DIS_ACIK[1], ag0.get("agiz_ac", 0.0))
                u = np.abs(xs - cx) / max(yg * 1.15, 1e-6)
                # G33g tur 3: köşe dişi terimi bütün dişe (oyunda agiz_m düzelince; tur 2 çekimindeki etkin davranış) ve diş
                # parlaklığı × DIS_PARLAK (üst dudak altı / alt yay gölgesi yalnız koyulaştırır: burada yok, sayı üst sınır)
                fk = np.full((BOY, BOY), f * DIS_PARLAK * (1.0 + (DIS_KOSE - 1.0) * kg), np.float32)
            else:
                fk = np.full((BOY, BOY), f, np.float32)
            d = sc == 2
            ton = (SICAK + (1.0 - SICAK) * f) if gol else np.ones(3, np.float32)
            c[d] = lin2srgb(srgb2lin(c[d]) * fk[d][:, None] * ton[None])
            L = c @ np.array([0.299, 0.587, 0.114], np.float32) * 255
            kose = np.abs(xs - cx) > 0.55 * yg
            ten = L[sc == 0]
            if ten.size < 50:
                continue
            tm = float(np.median(ten))
            n = int(((sc == 2) & kose & (L > tm + 8)).sum())
            top += n
            if n > en[0]:
                en = (n, "%s@%d" % (pz, aci))
                if KARE is not None:
                    kareler[etiket] = (np.clip(c * 255, 0, 255).astype(np.uint8), pz, aci)
    return top, en[1]


def sinif_yap(m):
    ex = m["g31b"]
    s = np.zeros(len(m["I"]), np.int8)
    a, b = ex["perde_tri"]; s[a:b] = 1
    if ex.get("rulo_tri"):
        a, b = ex["rulo_tri"]; s[a:b] = 3
    if ex.get("dil_tri"):
        a, b = ex["dil_tri"]; s[a:b] = 1
    a, b = ex["dis_tri"]; s[a:b] = 2
    return s


def bir(ad):
    o = json.load(open(OLCU))[ad]
    kareler = {}
    sonuc = {}
    for etiket, yol, poz, gol in (("once", os.path.join(ONCE, ad + ".glb"), POZ_ESKI, False), ("sonra", None, POZ_YENI, True)):
        m = yukle(ad, yol)
        if "perde_tri" not in m["g31b"] or "dis_tri" not in m["g31b"]:
            return ad, 0, 0, "-"
        sayfa.POZ.clear(); sayfa.POZ.update(copy.deepcopy(poz))
        sonuc[etiket] = olc(ad, o, m, doku(m), sinif_yap(m), gol, kareler, etiket)
    if KARE is not None and kareler:
        os.makedirs(KARE, exist_ok=True)
        sira = [kareler[k][0] for k in ("once", "sonra") if k in kareler]
        Image.fromarray(np.concatenate(sira, 1)).save(os.path.join(KARE, "%s_beyaz.png" % ad))
    return ad, sonuc["once"][0], sonuc["sonra"][0], sonuc["sonra"][1]


if __name__ == "__main__":
    isci = next((int(a[5:]) for a in sys.argv[1:] if a.startswith("--is=")), 2)
    ONCE = next((a[7:] for a in sys.argv[1:] if a.startswith("--once=")), None)
    KARE = next((a[7:] for a in sys.argv[1:] if a.startswith("--kare=")), None)
    if not ONCE:
        sys.exit("--once=<önce GLB klasörü> gerekli")
    adlar = [a for a in sys.argv[1:] if not a.startswith("--")]
    olc_ = json.load(open(OLCU))
    adlar = adlar or sorted(a for a, r in olc_.items() if r.get("yuz"))
    t_o = t_s = 0; yeni = []
    with Pool(isci) as pl:
        for ad, no, ns, en in pl.imap(bir, adlar):
            t_o += no; t_s += ns
            if ns > no + 4:
                yeni.append(ad)
            print("KOSEBEYAZ model=%s once=%d sonra=%d en_kotu=%s" % (ad, no, ns, en), flush=True)
    print("KOSEBEYAZ_TOPLAM model=%d once=%d sonra=%d yeni_kusur=%d %s" % (len(adlar), t_o, t_s, len(yeni), ",".join(yeni)))

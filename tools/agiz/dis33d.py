#!/usr/bin/env python3
"""G33d-2 Faz B: DİŞ YAYI. Oyun içi şeritlerde dişler "ortada tek küçük blok" okunuyordu: yay yarı genişliği ağız yarı
genişliğinin ≈ 0,55'i, yanlar 0,27–0,36 ipd geriye kaçıyordu; hafif yandan bakınca yayın bir yanı cebin yan duvarının ve
rulonun arkasına düşüyordu (Faz 0 kök 3, simetri).
Burada (dis_tri köşeleri, üst = çenesiz, alt = çeneli):
  - yay GENİŞLER: z ortadan × GEN (yarı genişlik ≈ 0,75 W; köşenin 0,85 W çevresine girmez),
  - yanlara GERİ KAÇIŞ azalır: sütunun önden derinliği × KAC (yay sığlaşır, açıklığın orta %60'ında dişler görünür),
  - köşelere doğru KOYULAŞIR: COLOR_0 rgb × (1 − KOYU · s²) (alfa etiketi aynen),
  - her köşe dinlenmede önden ışınla derinin en az PAY ipd gerisinde kalır (dis_ayar.py ile aynı).
Model başına KADEME: en güçlü ayar, vizem pozlarında önden ve 3/4'ten YUZTASMA'yı (yeni tanım) artırmayan.
Bir kez (extras.g33d_dis). Kullanım: dis33d.py [--is=N] [--kuru] ad ..."""
import os, sys, json
from multiprocessing import Pool
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
os.environ.setdefault("OMP_NUM_THREADS", "1")
import numpy as np
from ortak import yukle, KADRO
from glb import ekle, yaz
from yuz import sikistir
import agiz3 as A3
import tasma_denetim as TD

# (yarı genişlik hedefi / W, geri kaçış çarpanı)
KADEME = [(0.78, 0.45), (0.72, 0.55), (0.66, 0.65), (0.61, 0.8),
          # yan dişler köşe kemiğine bağlı (O/U'da yay köşeyle daralır): yukarıdakiler O/U/F'de taşırırsa
          (0.78, 0.45, 0.9), (0.72, 0.55, 0.9), (0.66, 0.65, 0.9), (0.61, 0.8, 0.9), (0.58, 0.9, 0.9)]
# kademe kabulü: taşma artışı ≤ TASMA_PAY piksel (tek cep pikseli kıpırtısı; YUZTASMA toplamı ayrıca denetlenir)
TASMA_PAY = 3
# DIS_KOSESIZ=1: köşe kemiğine bağlı kademeler atlanır (macar_elci: yan diş köşesi dikişte ayrıldı, YUZTEST dikis)
if os.environ.get("DIS_KOSESIZ") == "1":
    KADEME = [k for k in KADEME if len(k) < 3]
KOYU = 0.45
PAY = 0.012
OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")


def uygula(ad, ayar, giris, cikis):
    gen_, kac_ = ayar[:2]
    kose_ = ayar[2] if len(ayar) > 2 else 0.0
    m = yukle(ad, giris)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    g = ex.get("g31b", {})
    o = json.load(open(OLCU))[ad]
    ipd = o["ipd"]; W = o["agiz_yar"]
    P = m["P"].copy(); I = m["I"]; C = m["C"].copy()
    Wt = m["W"].copy(); Jt = m["J"].copy()
    a0, a1 = g["dis_tri"]
    v = np.unique(I[a0:a1])
    jw = (m["W"] * (m["J"] == m["adlar"].index("Jaw"))).sum(1)
    ek0 = min(x[0] for k, x in g.items() if k.endswith("_tri") and x[1] > x[0])
    for grup in (v[jw[v] < 0.5], v[jw[v] >= 0.5]):
        if len(grup) < 3:
            continue
        zm = float(np.mean(P[grup, 2]))
        yar = max(float(np.max(np.abs(P[grup, 2] - zm))), 1e-9)
        f = max(gen_ * W / yar, 1.0)
        # sütunun önü: aynı satırda (y yakın) ortadaki köşelerin derinliği; kaçış = ön − x
        for i in grup:
            s = (P[i, 2] - zm) / yar
            # yan dişler köşe kemiğini izler (O/U'da köşeler içe gelince yay da daralır; F/E'de yerinde)
            if kose_ > 0 and abs(s) > 0.25:
                wa = kose_ * ((abs(s) - 0.25) / 0.75) ** 1.5
                kn = "Agiz_R" if (P[i, 2] - zm) > 0 else "Agiz_L"
                if kn in m["adlar"]:
                    ki = m["adlar"].index(kn)
                    Wv = Wt[i] * (1 - wa); Jv = Jt[i].copy()
                    if ki in Jv:
                        Wv[list(Jv).index(ki)] += wa
                    else:
                        sl = int(np.argmin(Wv)); Wv = Wv.copy()
                        Wv[sl] = 0.0; Wv = Wv / max(Wv.sum(), 1e-9) * (1 - wa)
                        Jv[sl] = ki; Wv[sl] = wa
                    Wt[i] = Wv; Jt[i] = Jv
            ayni = grup[np.abs(P[grup, 1] - P[i, 1]) < 0.02 * ipd]
            on = float(np.max(P[ayni, 0])) if len(ayni) else P[i, 0]
            kac = on - P[i, 0]
            P[i, 0] = on - kac_ * kac
            P[i, 2] = zm + (P[i, 2] - zm) * f
            C[i, :3] *= (1.0 - KOYU * s * s)
        X, T, _ = A3.isin(P, I, np.arange(ek0), P[grup, 1], P[grup, 2])
        for k, i in enumerate(grup):
            if T[k] >= 0 and P[i, 0] > X[k] - PAY * ipd:
                P[i, 0] = X[k] - PAY * ipd
    at = m["pr"]["attributes"]
    at["POSITION"] = ekle(j, b, P.astype(np.float32), "VEC3", 5126, 34962)
    if kose_ > 0:
        jc = j["accessors"][at["JOINTS_0"]]["componentType"]
        at["JOINTS_0"] = ekle(j, b, Jt.astype(np.uint8 if jc == 5121 else np.uint16), "VEC4", jc, 34962)
        at["WEIGHTS_0"] = ekle(j, b, Wt.astype(np.float32), "VEC4", 5126, 34962)
    ct = j["accessors"][at["COLOR_0"]]["componentType"]
    if ct == 5121:
        at["COLOR_0"] = ekle(j, b, np.round(np.clip(C, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at["COLOR_0"]]["normalized"] = True
    else:
        at["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    ex["g33d_dis"] = list(ayar)
    j2, b2 = sikistir(j, b)
    yaz(cikis, j2, b2)


def tasma(ad, yol, poz_basina=False):
    o = json.load(open(OLCU))[ad]
    t = 0; d = {}
    for pz in [p for p in TD.POZLAR if p.startswith("vz_")] + ["agiz_o", "agiz_e"]:
        s = TD.denetle(ad, o, yol=yol, secim=[(pz, a) for a in (0, 45, -45)])
        if s is not None:
            t += s[0] + s[1]; d[pz] = s[0] + s[1]
    return (t, d) if poz_basina else t


def bir(arg):
    ad, kuru = arg
    yol = os.path.join(KADRO, ad + ".glb")
    m = yukle(ad, yol)
    if not m["g31b"].get("dis_tri") or m["j"].get("extras", {}).get("g33d_dis"):
        return ad, None, None, None
    t0, d0 = tasma(ad, yol, True)
    gec = os.path.join(KADRO, "." + ad + ".dis33d.glb")
    sec = None; ts = t0
    for ayar in KADEME:
        uygula(ad, ayar, yol, gec)
        t, d = tasma(ad, gec, True)
        # G33d-2: POZ BAŞINA da artmaz (toplam düşerken F'de diş dudak dışına çıkıyordu: biz_erkek2, vezir2, kasim)
        if t <= t0 + TASMA_PAY and all(d[p] <= d0.get(p, 0) + TASMA_PAY for p in d):
            sec = ayar; ts = t
            break
    if sec is not None and not kuru:
        os.replace(gec, yol)
    elif os.path.exists(gec):
        os.remove(gec)
    return ad, sec, t0, ts


if __name__ == "__main__":
    isci = 1; adlar = []; kuru = False
    for a in sys.argv[1:]:
        if a.startswith("--is="):
            isci = int(a[5:])
        elif a == "--kuru":
            kuru = True
        else:
            adlar.append(a)
    with Pool(isci) as pl:
        for ad, sec, t0, ts in pl.imap_unordered(bir, [(a, kuru) for a in adlar]):
            print("DIS33D model=%s ayar=%s tasma_once=%s tasma_sonra=%s" % (ad, sec, t0, ts), flush=True)

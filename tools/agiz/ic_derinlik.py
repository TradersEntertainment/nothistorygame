#!/usr/bin/env python3
"""G33d-2 Faz B: AĞIZ İÇİ DERİNLİK. Kör incelemede (Faz B ara kontrol) ağız içi "düz koyu delik, derinlik yok" okunuyordu.
Ağız içi (rulo + cep + dil: g31b rulo_tri / perde_tri / dil_tri köşeleri; dişler hariç) COLOR_0 rgb çarpanı derinliğe
göre degrade olur: dudağın hemen arkası (rulo, cebin ön duvarı) ÖN × (açık, sıcak), cebin dibi ARKA × (koyu ama siyah
değil); dil DIL ×. Alfa etiketleri, konum, ağırlık DEĞİŞMEZ. Bir kez (extras.g33d_ic).
  python3 tools/agiz/ic_derinlik.py [--cikti=<klasör>] [--zorla] ad ..."""
import os, sys, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz"))
import numpy as np
from ortak import yukle
from glb import ekle, yaz
from yuz import sikistir

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "yuz", "olcu.json")
ON_K = 1.30      # rulo / ön duvar
ARKA_K = 0.90    # cep dibi
DERIN = 0.30     # ipd: ön → arka degrade uzunluğu
DIL_K = 1.35


def isle(ad, cikti=None, zorla=False):
    o = json.load(open(OLCU))[ad]
    m = yukle(ad)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if ex.get("g33d_ic") and not zorla:
        return "ICDERIN model=%s atlandi" % ad
    g = m["g31b"]; I = m["I"]; P = m["P"]; C = m["C"].copy(); ipd = float(o["ipd"])
    if not g.get("perde_tri"):
        return "ICDERIN model=%s perde_yok" % ad
    vs = set()
    for k in ("rulo_tri", "perde_tri"):
        a, z = g.get(k, [0, 0]); vs |= set(np.unique(I[a:z]).tolist())
    dil = set()
    if g.get("dil_tri"):
        a, z = g["dil_tri"]; dil = set(np.unique(I[a:z]).tolist())
    if g.get("dis_tri"):
        a, z = g["dis_tri"]; vs -= set(np.unique(I[a:z]).tolist())
    vs -= dil
    v = np.array(sorted(vs)); dv = np.array(sorted(dil), int)
    on = float(np.max(P[v, 0]))
    d = np.clip((on - P[v, 0]) / (DERIN * ipd), 0, 1)
    f = ON_K + (ARKA_K - ON_K) * d
    C[v, :3] = np.clip(C[v, :3] * f[:, None], 0, 1)
    if len(dv):
        C[dv, :3] = np.clip(C[dv, :3] * DIL_K, 0, 1)
    at = m["pr"]["attributes"]
    ct = j["accessors"][at["COLOR_0"]]["componentType"]
    if ct == 5121:
        at["COLOR_0"] = ekle(j, b, np.round(C * 255).astype(np.uint8), "VEC4", 5121, 34962)
        j["accessors"][at["COLOR_0"]]["normalized"] = True
    else:
        at["COLOR_0"] = ekle(j, b, C.astype(np.float32), "VEC4", 5126, 34962)
    ex["g33d_ic"] = [ON_K, ARKA_K, DIL_K]
    j2, b2 = sikistir(j, b)
    yaz(os.path.join(cikti, ad + ".glb") if cikti else m["yol"], j2, b2)
    return "ICDERIN model=%s kose=%d dil=%d" % (ad, len(v), len(dv))


if __name__ == "__main__":
    cik = None; zorla = False; adlar = []
    for a in sys.argv[1:]:
        if a.startswith("--cikti="):
            cik = a[8:]
        elif a == "--zorla":
            zorla = True
        else:
            adlar.append(a)
    for ad in adlar:
        print(isle(ad, cik, zorla), flush=True)

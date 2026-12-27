#!/usr/bin/env python3
"""G33d dudak rulosu normali (agiz33d_ayar.py'den sonra, bir kez: extras.g33d_normal).

Kök (İmparator 12b önce şeridi, arkadan ışık): rulonun (COLOR_0 alfası 254) normalleri ağız içine göre kurulmuş
(üst rulo aşağı, alt rulo yukarı bakar). Karakter malzemesi gölge almaz, ışık toon: güneş konuşanın arkasında/üstündeyken
yüz gölgede kalırken alt rulo tam ışık alıp dudağın çevresinde parlak kırmızı bir "neon çizgi" çiziyordu (Giustiniani'deki
"ince kırmızı çizgi" de bu). Rulo köşesinin normali en yakın kesik (dudak kenarı) deri köşesinin normaline çekilir
(RULO_N_PAY); rulo dudağın devamı gibi gölgelenir. Rengi agiz33d_ayar.py IC_RULO artırımı geri alınır (× 1 / IC_RULO).
Geometri, ağırlık, UV değişmez; deri köşeleri değişmez. Kullanım: agiz33d_normal.py --dizin=D ad..."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import ekle, yaz
from yuz import sikistir
from agiz33d_ayar import IC_RULO

RULO_N_PAY = 0.85

dizin = KADRO
adlar = []
for a in sys.argv[1:]:
    if a.startswith("--dizin="):
        dizin = a[8:]
    else:
        adlar.append(a)
for ad in adlar:
    yol = os.path.join(dizin, ad + ".glb")
    m = yukle(ad, yol)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    g = ex.get("g31b", {})
    if not g.get("g33c") or ex.get("g33d_normal"):
        print("G33DNORMAL model=%s atlandi" % ad); continue
    P = m["P"]; N = m["N"].copy(); C = m["C"].copy()
    a_ = np.round(C[:, 3] * 255).astype(int)
    kes = np.array(sorted(set(g["dudak_ust"]) | set(g["dudak_alt"])))
    r = np.nonzero(a_ == 254)[0]
    if len(r) and len(kes):
        d = ((P[r, None, :] - P[None, kes, :]) ** 2).sum(-1)
        en = kes[np.argmin(d, 1)]
        n = RULO_N_PAY * N[en] + (1 - RULO_N_PAY) * N[r]
        N[r] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        if ex.get("g33d_ayar"):
            C[r, :3] = np.clip(C[r, :3] / IC_RULO, 0, 1)
    at = m["pr"]["attributes"]
    at["NORMAL"] = ekle(j, b, N.astype(np.float32), "VEC3", 5126, 34962)
    at["COLOR_0"] = ekle(j, b, np.round(np.clip(C, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962)
    j["accessors"][at["COLOR_0"]]["normalized"] = True
    ex["g33d_normal"] = RULO_N_PAY
    j2, b2 = sikistir(j, b)
    yaz(yol, j2, b2)
    print("G33DNORMAL model=%s rulo=%d" % (ad, len(r)), flush=True)

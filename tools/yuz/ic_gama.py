#!/usr/bin/env python3
"""G33c (Faz C): araçtan çıkmış G33c GLB'lerinde ağız içi (COLOR_0 alfası 253 cep/dil, 254 rulo) köşe rengini agiz3.IC_GAMA
üssüyle açar (araç artık bunu kendisi yapar; bu betik öncesinde üretilmiş GLB'ler için, bir kez: extras.g33c_ic_gama).
Geometri, ağırlık, UV değişmez. Kullanım: ic_gama.py ad..."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, KADRO
from glb import ekle, yaz
from agiz3 import IC_GAMA
from yuz import sikistir

for ad in sys.argv[1:]:
    yol = os.path.join(KADRO, ad + ".glb")
    m = yukle(ad, yol)
    j, b = m["j"], m["b"]
    ex = j.setdefault("extras", {})
    if not ex.get("g31b", {}).get("g33c") or ex.get("g33c_ic_gama"):
        print("ICGAMA model=%s atlandi" % ad); continue
    C = m["C"].copy()
    a = np.round(C[:, 3] * 255).astype(int)
    s = (a == 253) | (a == 254)
    C[s, :3] = np.clip(C[s, :3], 0, 1) ** IC_GAMA
    at = m["pr"]["attributes"]
    at["COLOR_0"] = ekle(j, b, np.round(np.clip(C, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962)
    j["accessors"][at["COLOR_0"]]["normalized"] = True
    ex["g33c_ic_gama"] = IC_GAMA
    j2, b2 = sikistir(j, b)
    yaz(yol, j2, b2)
    print("ICGAMA model=%s kose=%d" % (ad, int(s.sum())))

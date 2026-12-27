#!/usr/bin/env python3
"""El ve parmak bölgesinin köşe sayısı (ağırlık > 0,5): kadro modelinin el ağı kalitesinin kaba ölçüsü (0.99.144 Fatih dersi:
kürek el 395/373, sağlam Nihat2 721/663, Theodoros 808/777). Hem oyundaki adlandırma (R_/L_ + Thumb.., Hand, Avuc) hem
Tripo v3.0 mixamo adlandırması (mixamorig:RightHandThumb1 ..) okunur.
Kullanım: elsay.py <model.glb | kadro_adı> ...   → ELSAY satırları"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import oku, acc

KADRO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "g", "kadro"))
PARMAK = ["Thumb", "Index", "Middle", "Ring", "Pinky"]


def yan_bul(ad):
    a = ad.split(":")[-1]
    if a.startswith("R_") or a.startswith("Right"):
        return "R"
    if a.startswith("L_") or a.startswith("Left"):
        return "L"
    return ""


def say(yol):
    j, b = oku(yol)
    sk = j["skins"][0]
    jn = [j["nodes"][i].get("name", "") for i in sk["joints"]]
    tur = []
    for ad in jn:
        a = ad.split(":")[-1]
        yan = yan_bul(ad)
        if any(p in a for p in PARMAK):
            tur.append(yan + "p")
        elif a.endswith("Hand") or "Avuc" in a:
            tur.append(yan + "e")
        else:
            tur.append("")
    tur = np.array(tur)
    sonuc = {"Rp": 0, "Lp": 0, "Re": 0, "Le": 0}
    top = 0
    for me in j["meshes"]:
        for pr in me["primitives"]:
            P = acc(j, b, pr["attributes"]["POSITION"])
            top += len(P)
            if "JOINTS_0" not in pr["attributes"]:
                continue
            J = acc(j, b, pr["attributes"]["JOINTS_0"]).astype(int)
            W = acc(j, b, pr["attributes"]["WEIGHTS_0"]).astype(float)
            if W.max() > 1.5:
                W = W / (255.0 if W.max() <= 255 else 65535.0)
            for k in sonuc:
                w = np.zeros(len(P))
                for c in range(J.shape[1]):
                    w += W[:, c] * (tur[J[:, c]] == k)
                sonuc[k] = int((w > 0.5).sum())
    return top, sonuc


if __name__ == "__main__":
    for a in sys.argv[1:]:
        yol = a if a.endswith(".glb") else os.path.join(KADRO, a + ".glb")
        top, s = say(yol)
        print("ELSAY %s kose=%d parmak R=%d L=%d el R=%d L=%d" % (os.path.basename(yol), top, s["Rp"], s["Lp"], s["Re"], s["Le"]))

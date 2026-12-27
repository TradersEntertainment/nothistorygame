#!/usr/bin/env python3
"""etek_agirlik.py <girdi.glb> <cikti.glb> [--pay 0.9] [--arka 0.15]
G38 A7. Yere uzanan, altında ayrı bacak ağı OLMAYAN etek (bizans_pecheli) için kalçanın altındaki deri ağırlığı.
Kök: Tripo eteği iki bacağa bölüyor (sol yarısı yalnız sol, sağ yarısı yalnız sağ bacak) ve etek ucunun iç kapağını ayaklara
bağlıyor (bizans_pecheli: 1200 köşe). Yürürken ayak geriye kalkınca kapak eteğin arkasından kopuk parçalar halinde savruluyor.
Çözüm: kalçanın altındaki her köşe tek düzgün alandan ağırlık alır: leğen + iki bacak. Bacakların toplam payı önde --pay, arkada
--arka (duvak ve eteğin arkası); dizin üstü uyluk, altı baldır (otururken etek dizden aşağı iner); sol/sağ bölünmesi yanal konumla
yumuşak geçer. Ayak payı kalmaz.
Kol/el ağırlığı (kumas_sarkit'in duvakta bıraktığı pay) aynen kalır. Dinlenme pozu, köşe, üçgen, UV, renk değişmez."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from glb import oku, acc, yaz
from el_onar import yerinde


def ss(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def main(a):
    def sec(n, v):
        return float(a[a.index(n) + 1]) if n in a else v
    pay, arka = sec("--pay", 0.9), sec("--arka", 0.15)
    j, b = oku(a[0])
    sk = j["skins"][0]
    ad = [j["nodes"][i]["name"] for i in sk["joints"]]
    ib = acc(j, b, sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    yer = lambda n: np.linalg.inv(ib[ad.index(n)])[:3, 3]
    uL, uR, hp = yer("L_Thigh"), yer("R_Thigh"), yer("Pelvis")
    kol = np.array([any(q in n for q in ("Clavicle", "Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc")) for n in ad])
    say = 0
    for m in j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            V = acc(j, b, at["POSITION"]).astype(float)
            J = acc(j, b, at["JOINTS_0"]).astype(int)
            W = acc(j, b, at["WEIGHTS_0"]).astype(float)
            Y = np.zeros((len(V), len(ad)))
            for k in range(4):
                np.add.at(Y, (np.arange(len(V)), J[:, k]), W[:, k])
            t = ss((hp[1] + 0.03 - V[:, 1]) / 0.16)                 # kalçadan aşağı: eski ağırlıktan alana
            on = ss((V[:, 0] - (hp[0] - 0.19)) / 0.22)              # 0 arkada, 1 önde (model +X'e bakar)
            u = arka + (pay - arka) * on
            # dizin altı baldırla (otururken etek dizden iner). Payı bölgeye göre kesmek (yalnız önde ya da duvak dışında baldır)
            # eteği yandan yırtıyordu: baldır/uyluk oranı yalnız yüksekliğe bağlı, duvağın ucu --arka küçük olduğu için sakin
            dz = ss((yer("L_Calf")[1] + 0.09 - V[:, 1]) / 0.18)
            yari = abs(uL[2] - uR[2]) * 0.5
            s = ss((V[:, 2] - (uL[2] + uR[2]) * 0.5) / (np.sign(uL[2] - uR[2]) * yari * 5.0) + 0.5)     # 1 solda
            A = np.zeros_like(Y)
            A[:, ad.index("Pelvis")] = 1 - u
            for y, q in (("L_", s), ("R_", 1 - s)):
                A[:, ad.index(y + "Thigh")] = u * q * (1 - dz)
                A[:, ad.index(y + "Calf")] = u * q * dz
            kp = Y[:, kol].sum(1)
            G = np.where(kol[None, :], Y, Y * (1 - t[:, None]) + (1 - kp)[:, None] * t[:, None] * A)
            J2, W2 = J.copy(), W.copy()
            for i in np.nonzero(t > 1e-3)[0]:
                en = np.argsort(-G[i])[:4]
                w = G[i, en]
                J2[i] = np.where(w > 0, en, 0)
                W2[i] = w / w.sum()
                say += 1
            jt = j["accessors"][at["JOINTS_0"]]["componentType"]
            yerinde(j, b, at["JOINTS_0"], J2.astype(np.uint16 if jt == 5123 else np.uint8))
            yerinde(j, b, at["WEIGHTS_0"], W2.astype(np.float32))
    yaz(a[1], j, b)
    print("ETEK", a[1], "köşe", say)


main(sys.argv[1:])

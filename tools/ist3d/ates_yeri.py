# ates_yeri.py — ATILIM_P6 md. 2: sağ öndeki ateş güneşli duvarın önünden karşı evin gölgeli dibine geçer; altındaki is, duvar isi ve değme gölgeleri aynı kayıtta taşınır (P6).
#  Ateşin oyundaki eşlenmesi scripts/world/ist/ist3d_ates.gd `YER`. fallen_city.gd'nin ateş listesi, rastgele sırası ve çarpışması değişmez: taşınan yalnız çizimdir.
#  Gölge: gunduz_duman güneşinde (3,5; −24,7) evin gölgesindedir (golge.i3d'den ışınla bakıldı); arkasındaki duvar parçası z −25,6…−23,9 arasında kapısız.
import numpy as np

ESKI, YENI = (-3.7, -27.0), (3.5, -24.7)
# parça → (eski yer, yeni yer, dönüş, değme gölgesinin yarıçapı)
ESYA = {"esya_isdil_c": ((-4.476, -26.55), (4.476, -24.75), -90, 0), "esya_bez_mavi": ((3.56, -24.72), (-3.52, -26.95), 14, .62), "esya_tozu_bez_mavi": ((3.56, -24.72), (-3.52, -26.95), 14, 0),
        "esya_sepet_b": ((-2.42, -22.62), (-1.32, -22.05), 78, .46), "esya_tozu_sepet_b": ((-2.42, -22.62), (-1.32, -22.05), 78, 0)}      # sepet yatık tekerin göbeğiyle aynı bakış çizgisindeydi: "göbekte duran küre" (kamera 1)


def _otur(P, m, d, sor):
    """m köşeleri d kadar kayar, yerin yeni kotuna göre oturur (eski yerdeki aralığı korunur)"""
    for i in np.where(m)[0]:
        a = sor(P[i, 0], P[i, 2]); P[i, 0] += d[0]; P[i, 2] += d[1]; b = sor(P[i, 0], P[i, 2])
        P[i, 1] = (b[0] if b else 0.) + (min(max(P[i, 1] - a[0], .002), .03) if a else .004)


def kur(Y, E, _ag, ag, sor):
    d = np.subtract(YENI, ESKI); n = 0
    for k in ("k0", "k1"):
        a = ag("yol_is31_11", k)
        if a is not None:
            P = a["P"].astype(float).copy(); _otur(P, np.ones(len(P), bool), d, sor); _ag["yol_is31_11", k] = {**a, "P": P.astype("<f4")}; n += len(P)
    for o in E:
        if o["ad"] in ESYA and abs(o["yer"][0] - ESYA[o["ad"]][0][0]) < .1 and abs(o["yer"][2] - ESYA[o["ad"]][0][1]) < .1:
            (x0, z0), (x, z), don, R = ESYA[o["ad"]]; b = sor(x, z); o["yer"] = [x, o["yer"][1] if "isdil" in o["ad"] or not b else b[0] + .004, z]; o["donus_y"] = don
            for q in Y if R else ():
                for k in ("k0", "k1") if q["ad"].startswith("yol_golge31_") else ():
                    a = ag(q["ad"], k)
                    if a is None:
                        continue
                    P = a["P"].astype(float).copy(); I = np.asarray(a["I"]).reshape(-1, 3); m = (np.hypot(P[:, 0] - x0, P[:, 2] - z0) < R)[I].all(1)
                    if m.any():
                        v = np.zeros(len(P), bool); v[I[m].ravel()] = True; v[np.unique(I[~m])] = False      # komşu halkayla ortak köşe yerinde kalır
                        _otur(P, v, (x - x0, z - z0), sor); _ag[q["ad"], k] = {**a, "P": P.astype("<f4"), "I": np.concatenate([I[~m], I[v[I].all(1)]]).astype(a["I"].dtype)}; n += v.sum()
    print("  ateş yeri: %d köşe taşındı" % n)

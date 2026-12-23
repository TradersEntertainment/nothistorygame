# yayilma_dalga.py — dalga 4 ve 5'in (deniz surları, Blakherna, Galata) yükü, teslim edilmiş sur parçalarının gerçek üçgeninden; dalga 1–8'in paket toplamı.
#   python3 tools/ist3d/yayilma_dalga.py <p2 cikti>
# Hat boyları: harita_sur.md §1.4 (ist/geo.gd'den); ölçüler deniz_set, marmara_sur, halic_sur, blak_set, galata_sur. Eşikler evlerle aynı: 25 / 110 m. Kadraj yatay ±54°.
# Örtme sayılmaz, duvarın arka yüzü de sayılır: üst sınır.
import json, math, os, sys
import numpy as np

A = {q["ad"]: q for q in json.load(open(sys.argv[1] + "/parcalar.json"))["parca"]}
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def ort(on, k):
    v = [q["kademe"][k]["ucgen"] for a, q in A.items() if a.startswith(on) and "yari" not in a and k in q["kademe"]]
    return float(np.mean(v)) if v else 0.0


U = {a: np.array([ort(a, k) for k in ("k0", "k1", "k2")]) for a in ("sur_yuz25", "sur_kaide125", "sur_tepe075", "sur_kork18", "sur_dis", "sur_kose05", "sur_mazgal")}
m2 = U["sur_yuz25"] / 12.5
tepe = np.array([np.mean([A[f"kule31_{y}_tepe"]["kademe"][k]["ucgen"] for y in ("sol", "sag")]) for k in ("k0", "k1")] + [60.0])
yuz = lambda h: U["sur_kaide125"] + U["sur_tepe075"] + (h - 2.0) * 5.0 * m2                 # 5 m'lik sütun, tek yüz
# ad: boy, duvar yüksekliği, kule (en, çıkıntı, yükseklik), kule aralığı, diş adımı
HAT = {"Marmara": (2650, 12.0, (8.0, 7.6, 14.5), 58, 1.7), "Haliç": (1862, 9.0, (7.0, 7.0, 14.0), 32, 1.6), "Blakherna": (291, 12.0, (8.0, 8.0, 17.0), 20, 1.9), "Galata": (770, 10.0, (7.0, 7.0, 13.0), 32, 1.6)}
print("%-10s %6s | %-24s | %-34s | çizim" % ("hat", "m", "110 m dilim k1 / k2 (bin)", "yol üstünde duruş k0+k1+k2 (bin)"))
for ad, (L, H, (e, c, h), S, d) in HAT.items():
    sut = 2 * yuz(H) + 2 * 5 / 1.8 * U["sur_kork18"] + 5 / d * U["sur_dis"]
    kul = ((e + 2 * c) * h + e * c) * m2 + 4 * h / 2.5 * U["sur_kose05"] + 4 * U["sur_mazgal"] + tepe * (e + c) / 21
    dil = 22 * sut + 110 / S * kul
    x = np.arange(-L / 2, L / 2, 5) + 2.5; t = np.zeros(3); hc = [set(), set()]; kl = 0
    for X, R, B in [(q, 2.5, sut) for q in x] + [(q, e / 2, kul) for q in np.arange(-L / 2, L / 2 + 1, S)]:      # oyuncu sur yolunda x = 0, hat boyunca (+x) bakar
        if X < -max(6, R):
            continue
        u = max(abs(X) - R, 0); s = 0 if u <= 25 else 1 if u <= 110 else 2
        t[s] += B[s]
        if s:
            hc[s - 1].add(int(X // (27.5 if s == 1 else 220)))
        elif R > 2.5:
            kl += 1
    print("%-10s %6d | %6.0f / %4.1f %10s | %4.0f + %3.0f + %2.0f = %4.0f %8s | %d" % (ad, L, dil[1] / 1e3, dil[2] / 1e3, "", *(t / 1e3), t.sum() / 1e3, "", 13 + 2 * kl + len(hc[0]) + len(hc[1])))
print("bütün hat (7,8 km) k2: %.0f bin üçgen" % (sum((L / 5 * (2 * yuz(H) + 2 * 5 / 1.8 * U["sur_kork18"] + 5 / d * U["sur_dis"]))[2] for L, H, _, _, d in HAT.values()) / 1e3))
b = lambda y: sum(os.path.getsize(os.path.join(r, f)) for r, _, F in os.walk(y) for f in F)
im = os.path.join(KOK, ".godot/imported"); T = 0.0
for ad, uz in (("ist_renk", ".s3tc.ctexarray"), ("ist_nrk", ".s3tc.ctexarray"), ("ist_isci", ".bptc.ctexarray"), ("uzak_renk", ".s3tc.ctex"), ("uzak_nrk", ".s3tc.ctex"), ("ist_ince", ".s3tc.ctex"), ("ist_makro", ".ctex"), ("ist_palet", ".ctex"), ("puf_a", ".ctex"), ("puf_b", ".ctex"), ("alev", ".ctex"),
               ("gok_bulut.", ".s3tc.ctex"), ("gok_bulut_yan", ".s3tc.ctex"), ("gok_firtina", ".s3tc.ctex"), ("gok_tul", ".s3tc.ctex")):
    v = [os.path.getsize(os.path.join(im, f)) for f in os.listdir(im) if f.startswith(ad) and f.endswith(uz)] or [os.path.getsize(os.path.join(im, f)) for f in os.listdir(im) if f.startswith(ad) and f.endswith("ctex")]
    T += max(v, default=0); print("  doku %-14s %6.2f MB" % (ad, max(v, default=0) / 1e6))
print("dokular %.1f MB · cadde ağları %.1f MB" % (T / 1e6, b(os.path.join(KOK, "assets/ist3d/cadde")) / 1e6))

# yayilma_sur.py — sur ve sokak zemini dalgalarının yükü, teslim edilmiş parçaların gerçek üçgeninden.
#   python3 tools/ist3d/yayilma_sur.py <p2 cikti> <p3 cikti> <p5 cikti> <sehir_dok.json> [liste.json]
# Sur ölçüleri: scripts/world/ist/surlar.gd dims(1.0). Dilim = 110 m, 5 m'lik sütunlar; k0 ≤ 25 m, k1 ≤ 110 m, k2 ötesi (evlerle aynı eşikler). Kadraj: yatay ±54°.
# Örtme sayılmaz (duvarın arka yüzü de sayılır): üst sınırdır. Kıyas satırları HARITA_SUR §5.1'in ölçümüdür, burada yeniden ölçülmedi.
import json, math, os, sys
import numpy as np

P2, P3, P5, DOK = sys.argv[1:5]
LISTE = sys.argv[5] if len(sys.argv) > 5 else "assets/ist3d/liste.json"
oku = lambda c: {q["ad"]: q for q in json.load(open(c + "/parcalar.json"))["parca"]}
A, K, Z = oku(P2), oku(P3), oku(P5)


def ort(M, on, k):                                                                   # bir ailenin çeşit ortalaması
    v = [q["kademe"][k]["ucgen"] for a, q in M.items() if a.startswith(on) and "yari" not in a and k in q["kademe"]]
    return float(np.mean(v)) if v else 0.0


U = {a: [ort(A, a, k) for k in ("k0", "k1", "k2")] for a in ("sur_yuz25", "sur_kaide125", "sur_tepe075", "sur_kork18", "sur_dis", "sur_kose05", "sur_mazgal", "sur_silme025")}
m2 = [U["sur_yuz25"][i] / 12.5 for i in range(3)]
kule = lambda ek, k: np.mean([A[f"kule31_{y}_{ek}"]["kademe"][k]["ucgen"] for y in ("sol", "sag")])


def yuz(h):                                                                          # 5 m'lik sütun, h yüksekliğinde bir duvar yüzü: kaide + sıralar + tepe
    return [U["sur_kaide125"][i] + U["sur_tepe075"][i] + (h - 2.0) * 5.0 * m2[i] for i in range(3)]


top = lambda *v: [sum(x) for x in zip(*v)]
kat = lambda n, v: [n * x for x in v]
SUTUN = {                                                                            # 5 m boyda, (z ortası, üçgenler)
    "iç sur": (0.0, top(kat(2, yuz(12.0)), kat(2 * 5 / 1.8, U["sur_kork18"]), kat(5 / 1.7, U["sur_dis"]), kat(1, U["sur_silme025"]))),
    "dış sur": (18.8, top(kat(2, yuz(8.5)), kat(5 / 1.8, U["sur_kork18"]), kat(5 / 1.7, U["sur_dis"]))),
    "hendek": (40.0, top(kat(2, yuz(6.0)), kat(5 / 1.7, U["sur_dis"]))),
}
alan = lambda a: [a * x for x in m2]
IC = top(alan((9 + 12) * 19 + 9 * 7), kat(4 * 19 / 2.5, U["sur_kose05"]), kat(6, U["sur_mazgal"]), [kule("tepe", "k0"), kule("tepe", "k1"), 60])
DIS = top(alan((4.5 + 8) * 13 + 4.5 * 4.5), kat(4 * 13 / 2.5, U["sur_kose05"]), kat(4, U["sur_mazgal"]), [.45 * kule("tepe", "k0"), .45 * kule("tepe", "k1"), 40])
print("SUR birim: yüz üçgen/m² k0 %.0f k1 %.1f k2 %.2f" % tuple(m2))
for a, (_, v) in SUTUN.items():
    print("  5 m %-8s k0 %6.0f k1 %5.0f k2 %4.0f" % (a, *v))
print("  iç kule  k0 %6.0f k1 %5.0f k2 %4.0f\n  dış kule k0 %6.0f k1 %5.0f k2 %4.0f" % (*IC, *DIS))
dil = [22 * sum(v[i] for _, v in SUTUN.values()) + 2 * IC[i] + 2 * DIS[i] for i in range(3)]
print("  110 m dilim: hepsi k0 %.0f bin · hepsi k1 %.0f bin · hepsi k2 %.1f bin (bugün yakın 67,7 · orta 9,6 · uzak 2,6 bin)" % tuple(x / 1e3 for x in dil))

# --- duruşlar: 1.100 m düz hat ortasında oyuncu; kule 55 m'de bir, dış kuleler aralarda
OBJ = [(x + 2.5, z, 2.5, *v) for z, v in SUTUN.values() for x in range(-550, 550, 5)] + [(x, 5.5, 5, *IC) for x in range(-550, 551, 55)] + [(x + 27.5, 22, 3, *DIS) for x in range(-550, 550, 55)]
O = np.array(OBJ)
HUC = np.floor(O[:, 0] / 27.5).astype(int)
print("DURUŞ (kara suru; oyuncu yeri z, bakış): üçgen bin ve çizim")
for ad, z, yon in (("iç sur yolu, sur boyunca", 0, 0), ("iç sur yolu, ovaya", 0, 90), ("peribolos, sur boyunca", 9, 0), ("peribolos, dış sura", 9, 90), ("peribolos, iç sura", 9, -90), ("hendek kıyısı, sura", 32, -90), ("ova 60 m, sura", 100, -90), ("şehir yanı 14 m, sura", -14, 90)):
    v = O[:, :2] - [0, z]
    u = np.linalg.norm(v, axis=1)
    d = np.array([math.cos(math.radians(yon)), math.sin(math.radians(yon))])
    g = (u <= 6) | (np.degrees(np.arccos(np.clip(v @ d / np.maximum(u, 1e-6), -1, 1))) <= 54 + np.degrees(np.arcsin(np.clip(O[:, 2] / np.maximum(u, 2.6), 0, 1))))
    s = np.where(u <= 25, 0, np.where(u <= 110, 1, 2))
    t = [O[g & (s == i)][:, 3 + i].sum() / 1e3 for i in range(3)]
    ck = 13 if (g & (s == 0)).any() else 0                                           # k0: parça türü başına bir çoklu ağ (yüz 4, kaide 2, tepe 2, korkuluk, diş, köşe, mazgal, silme)
    c1 = len(set(HUC[g & (s == 1)])); c2 = len(set((HUC[g & (s == 2)] // 8)))        # k1: 27,5 m'lik hücre başına tek ağ; k2: 220 m başına tek ağ
    kl = (g & (s == 0) & (O[:, 2] > 2.6)).sum()
    print("  %-26s k0 %4.0f + k1 %4.0f + k2 %3.0f = %4.0f · çizim %3d (bugün 148–188)" % (ad, *t, sum(t), ck + 2 * kl + c1 + c2))

# --- dosya
kok = os.path.dirname(LISTE) + "/cadde/"
L = json.load(open(LISTE))["bolge"]["cadde"]["dugum"]
b = {}
for g in ("k0", "k1"):
    q = [(os.path.getsize(kok + d["ad"] + ".res"), d["ucgen"]) for d in L if d["ad"].endswith(g) and os.path.exists(kok + d["ad"] + ".res")]
    b[g] = sum(x for x, _ in q) / sum(x for _, x in q)
mb = lambda *v: sum(x * b[g] for x, g in v) / 1e6
ortak = mb(*[(q["kademe"][k]["ucgen"], k) for a, q in A.items() if not q["yerinde"] for k in ("k0", "k1") if k in q["kademe"]])
kapi = mb(*[(q["kademe"][k]["ucgen"], k) for q in K.values() for k in ("k0", "k1") if k in q["kademe"]])
print("DOSYA (bayt/üçgen k0 %.1f k1 %.1f): ortak yüz parçaları %.1f MB · iç kule türü %.1f · dış kule türü %.1f · Romanos kapı takımı %.1f MB" % (b["k0"], b["k1"], ortak, mb((IC[0], "k0"), (IC[1], "k1")), mb((DIS[0], "k0"), (DIS[1], "k1")), kapi))
hat = {"kara": 2193, "Blakherna": 291, "Marmara": 2650, "Haliç": 1862, "Galata": 770}
print("HAT (m):", hat, "toplam", sum(hat.values()), "· k1 dilim ağı çalışma anında birleştirilir; hazır dosya olsaydı kara için %.0f MB" % mb((2193 / 110 * dil[1], "k1")))

# --- sokak zemini
kap = lambda a: (Z[a]["ust"][0] - Z[a]["alt"][0]) * (Z[a]["ust"][2] - Z[a]["alt"][2])
dos = [a for a in Z if a.startswith("yol_doseme25")]
y0, y1 = (sum(Z[a]["kademe"][k]["ucgen"] for a in dos) / sum(kap(a) for a in dos) for k in ("k0", "k1"))
Y = json.load(open(DOK))["sokak"]
boy = lambda s: float(np.linalg.norm(np.diff(np.array(s["pts"], float), axis=0), axis=1).sum())
T = {}
for s in Y:
    q = T.setdefault(s.get("tur", "?"), [0, 0.0, 0.0]); q[0] += 1; q[1] += boy(s); q[2] += boy(s) * s["w"]
print("SOKAK: döşeme üçgen/m² k0 %.0f k1 %.1f" % (y0, y1))
for t, (n, l, a) in sorted(T.items(), key=lambda x: -x[1][2]):
    w = a / max(l, 1)
    print("  %-12s %4d sokak %6.1f km  en %4.1f m · göz önünde: 25 m k0 %5.0f + 110 m'ye k1 %5.0f üçgen" % (t, n, l / 1e3, w, 25 * w * y0, 85 * w * y1))
print("  toplam %.1f km, %.0f bin m²" % (sum(q[1] for q in T.values()) / 1e3, sum(q[2] for q in T.values()) / 1e3))

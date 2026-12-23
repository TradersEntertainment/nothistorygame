# yayilma_olc.py — şehre yayılmanın yükü: şehrin gerçek ev yerleri ve sokaklarında göz hizası duruşlarda, bugünkü şehir (v2) ile kitin çizim ve üçgeni.
#   python3 tools/ist3d/yayilma_olc.py <sehir_dok.json> <ev_plan_292.json> <p4 cikti klasörü> [liste.json]
# Üçgen: v2 = oyunun ürettiği ağdan sayıldı; kit = teslim edilmiş on sağlam evin (k0 üçgen / dış yüzey m²) oranı × her türün planındaki yüzey (tavan 16.000).
# Örtme (evin arkasında kalan ev) hesaba katılmaz: iki taraf da aynı yolla sayılır, sayılar üst sınırdır. Yalnız evler; zemin, sur, anıt, gölge haritası ayrı yazılır.
import json, os, sys
import numpy as np

DOK, PLAN, P4 = sys.argv[1:4]
LISTE = sys.argv[4] if len(sys.argv) > 4 else "assets/ist3d/liste.json"
D, E = json.load(open(DOK)), json.load(open(PLAN))["evler"]
P = {q["ad"]: q for q in json.load(open(f"{P4}/parcalar.json"))["parca"]}
alan = lambda p: 2 * (p["D"] + p["L"]) * p["H"] + p["D"] * p["L"] * (1.15 if p["cati"] == "kiremit" else 1.0)
var = [(alan(e["plan"]), {k: v["ucgen"] for k, v in P[a]["kademe"].items()}) for e in E if (a := "ev_" + e["anahtar"].replace("|", "_")) in P]
oran = sum(k["k0"] for _, k in var) / sum(a for a, _ in var)
k1, k2 = (np.mean([k[q] for _, k in var]) for q in ("k1", "k2"))
kg = np.mean([k["g"] for _, k in var if "g" in k] or [0])
K0 = {e["anahtar"]: (P["ev_" + e["anahtar"].replace("|", "_")]["kademe"]["k0"]["ucgen"] if "ev_" + e["anahtar"].replace("|", "_") in P else min(16000, alan(e["plan"]) * oran)) for e in E}
ort0 = float(np.mean(list(K0.values())))
# dosya: yayındaki .res'lerin bayt/üçgeni
L = {d["ad"]: d for d in json.load(open(LISTE))["bolge"]["cadde"]["dugum"]}
kok = os.path.dirname(LISTE) + "/cadde/"
bu = {}
for g in ("k0", "k1", "k2"):
    q = [(os.path.getsize(kok + a + ".res"), d["ucgen"]) for a, d in L.items() if a.startswith("ev31") and a.endswith(g) and os.path.exists(kok + a + ".res")]
    bu[g] = sum(b for b, _ in q) / max(1, sum(u for _, u in q))
S = sorted(E, key=lambda e: -e["adet"])
print("EV: teslim %d · üçgen/m² %.1f · k0 ortalama %.0f (tavanda %d) · k1 %.0f · k2 %.0f · gölge %.0f" % (len(var), oran, ort0, sum(v >= 16000 for v in K0.values()), k1, k2, kg))
print("bayt/üçgen: k0 %.1f k1 %.1f k2 %.1f" % (bu["k0"], bu["k1"], bu["k2"]))
for n in (50, 100, 150, 292):
    T = S[:n]
    u = [sum(K0[e["anahtar"]] for e in T), n * k1, n * k2, n * kg]
    b = (u[0] * bu["k0"] + u[1] * bu["k1"] + u[2] * bu["k2"] + u[3] * bu["k1"]) / 1e6
    print("PAKET en sık %3d tür: k0 %.2f M üçgen · %.1f MB · evlerin %%%.0f'i" % (n, u[0] / 1e6, b, 100 * sum(e["adet"] for e in T) / sum(e["adet"] for e in E)))

C = np.array([[e[0], e[1]] for e in D["ev"]])
tk = [f"{e[3]}|{e[4]}" for e in D["ev"]]
ag = {k.replace("ev|", ""): v for k, v in D["ag"].items()}
V = np.array([[ag[t][l][0] for l in range(3)] for t in tk], float)
Y = np.array([[ag[t][l][1] for l in range(3)] for t in tk], int)
A0 = np.array([K0.get(t, ort0) for t in tk])


def hucre(b):
    h = np.floor(C / b).astype(int)
    t, i = np.unique(h, axis=0, return_inverse=True)
    i = i.reshape(-1)
    mn = np.full((len(t), 2), 1e9); mx = -mn
    np.minimum.at(mn, i, C - 6); np.maximum.at(mx, i, C + 6)
    return i, (mn + mx) / 2, np.linalg.norm(mx - mn, axis=1) / 2


H48, H144, H400 = hucre(48.0), hucre(144.0), hucre(400.0)


def tur_hucre(H):                                                                    # v2 orta ve uzak: hücre × tür başına bir çoklu ağ
    k = np.array([hash(t) for t in tk])
    _, i = np.unique(np.stack([H[0], k], 1), axis=0, return_inverse=True)
    i = i.reshape(-1); n = i.max() + 1
    mn = np.full((n, 2), 1e9); mx = -mn
    np.minimum.at(mn, i, C - 6); np.maximum.at(mx, i, C + 6)
    ilk = np.zeros(n, int); ilk[i] = np.arange(len(C))
    return i, (mn + mx) / 2, np.linalg.norm(mx - mn, axis=1) / 2, ilk


T144, T400 = tur_hucre(H144), tur_hucre(H400)
yari = np.radians(54.0)                                                              # oyun kamerası: dikey 75°, 16:9 → yatay ≈ 107°


def gor(m, r, g, d):
    v = m - g
    u = np.linalg.norm(v, axis=1)
    a = np.arccos(np.clip((v @ d) / np.maximum(u, 1e-6), -1, 1))
    return (u <= r) | (a <= yari + np.arcsin(np.clip(r / np.maximum(u, r + 1e-6), 0, 1))), u


rng = np.random.default_rng(1453)
DUR = []
for s in D["sokak"]:
    p = np.array(s["pts"], float)
    if len(p) < 2:
        continue
    for i in range(len(p) - 1):
        n = max(1, int(np.linalg.norm(p[i + 1] - p[i]) / 25))
        for j in range(n):
            d = p[i + 1] - p[i]
            if np.linalg.norm(d) > .1:
                DUR.append((p[i] + d * (j + .5) / n, d / np.linalg.norm(d) * (1 if rng.random() < .5 else -1), s.get("ad", "")))
i = rng.choice(len(DUR), min(2500, len(DUR)), replace=False)
R = []
for k in i:
    g, d, _ = DUR[k]
    a48, u48 = gor(H48[1], H48[2], g, d)
    ge, ue = gor(C, 6.0, g, d)
    # --- bugünkü şehir: 70 m içi hücre başına tek ağ (≈ 4 malzeme yüzü), 70–430 m tür × 144 m çoklu ağ, ötesi tür × 400 m çoklu ağ
    y = a48 & (u48 <= 70)
    c = 4 * y.sum(); t = V[y[H48[0]], 0].sum()
    for (ii, m, r, ilk), l, lo, hi in ((T144, 1, 70, 430), (T400, 2, 430, 1e9)):
        a, u = gor(m, r, g, d)
        a &= (u > lo) & (u <= hi)
        c += Y[ilk[a], l].sum(); t += V[a[ii], l].sum()
    # --- kit: 25 m içi ev başına düğüm (k0), 110 m'ye dek 48 m hücresi başına tek ağ (k1), ötesi 144 m hücresi başına tek ağ (k2); tek malzeme
    y0 = ge & (ue <= 25)
    ku = np.linalg.norm(H48[1] - g, axis=1)
    yakin = a48 & (ku <= 110)
    karma = yakin & (ku <= 25 + H48[2])                                              # içinde k0'a geçen ev olabilecek hücre: evler tek tek
    e1 = karma[H48[0]] & ge & ~y0
    kc = y0.sum() + e1.sum() + (yakin & ~karma).sum()
    kt = A0[y0].sum() + k1 * (e1.sum() + (yakin & ~karma)[H48[0]].sum())
    a144, u144 = gor(H144[1], H144[2], g, d)
    uz = ~yakin[H48[0]] & a48[H48[0]]
    h_ = np.unique(H144[0][uz])
    kc += len(h_); kt += k2 * uz.sum()
    R.append([c, t, kc, kt, y0.sum(), A0[y0].sum(), (np.linalg.norm(C - g, axis=1) <= 45).sum()])
R = np.array(R, float)
q = lambda j: tuple(np.percentile(R[:, j], [50, 95, 100]))
print("DURUŞ %d (şehrin %d sokağında, göz hizası, sokak boyunca)" % (len(R), len(D["sokak"])))
for ad, j, b in (("v2 çizim", 0, 1), ("v2 üçgen bin", 1, 1e3), ("kit çizim", 2, 1), ("kit üçgen bin", 3, 1e3), ("  25 m içinde ev", 4, 1), ("  k0 üçgen bin", 5, 1e3), ("  gölge menzilinde ev", 6, 1)):
    print("%-22s ortanca %8.0f   %%95 %8.0f   en çok %8.0f" % (ad, *(v / b for v in q(j))))
print("fark (kit − v2), aynı duruş: çizim %%95 %+.0f en çok %+.0f · üçgen bin %%95 %+.0f en çok %+.0f" % (np.percentile(R[:, 2] - R[:, 0], 95), (R[:, 2] - R[:, 0]).max(), np.percentile(R[:, 3] - R[:, 1], 95) / 1e3, (R[:, 3] - R[:, 1]).max() / 1e3))

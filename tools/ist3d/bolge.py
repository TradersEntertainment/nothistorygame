#!/usr/bin/env python3
# bolge.py — IST3D bölge kurucu (P6). Ekiplerin teslim klasörlerinden (parcalar.json, dizim_*.json, *.i3d) oyunun dilimlerini birleştirir:
#   python3 tools/ist3d/bolge.py <teslim kökü> <ara klasör> [--yertutucu=<klasör>]
#     teslim kökü: içinde pN/devir/ist3d/pN/cikti olan klasör · ara klasör: birleşik .i3d + plan.json (sonra cevir.gd → .res + liste.json)
#   --yertutucu=<klasör>: teslim edilmemiş evler için P4'ün üretecinin ARA çıktısı (CIKTI=<klasör> python3 p4/arac/yanik.py 1 2 3 9 10 11 12):
#     ev31_NN_k0.i3d + _g. liste.json'da `yer_tutucu` diye durur, oyun bunu ANCAK sınama anahtarıyla (--ist3d-ara) kurar.
# Birleştirme çevrim dışıdır (oyunda ana iş parçacığında ağ işi yok). Kademe düzeni ŞARTNAME §2.5: uzak kademe yakının `ebeveyn`idir (visibility_parent).
import json, os, sys, hashlib
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from i3d import oku, yaz, tasi, birlestir

KOK, ARA = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
YT = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--yertutucu=")), None)
os.makedirs(ARA, exist_ok=True)
PAKET = {f"p{n}": f"{KOK}/p{n}/devir/ist3d/p{n}/cikti" for n in (2, 3, 4, 5)}
PARCA, KAYNAK, EKSIK = {}, {}, []
for p, d in PAKET.items():
    if not os.path.exists(d + "/parcalar.json"):
        EKSIK.append(p)
        continue
    for q in json.load(open(d + "/parcalar.json"))["parca"]:
        q["paket"], q["dizin"] = p, d
        assert q["ad"] not in PARCA, "aynı ad iki pakette: " + q["ad"]
        PARCA[q["ad"]] = q


def dizim(p, ad):
    y = f"{PAKET[p]}/{ad}"
    if not os.path.exists(y):
        return []
    j = json.load(open(y))
    assert j["cerceve"] == "31o", y
    return j["ornek"]


_ag = {}
def ag(ad, k):
    q = PARCA[ad]["kademe"].get(k)
    if q is None:
        return None
    if (ad, k) not in _ag:
        y = PARCA[ad]["dizin"] + "/" + q["dosya"]
        m = hashlib.md5(open(y, "rb").read()).hexdigest()
        if q.get("md5") and q["md5"] != m:
            print("UYARI md5 parcalar.json ile tutmuyor:", ad, k)
        KAYNAK[q["dosya"]] = {"paket": PARCA[ad]["paket"], "md5": m, "ucgen": int(q["ucgen"])}
        _ag[ad, k] = oku(y)
    return _ag[ad, k]


def ornek(o, k):
    """dizim kaydının kademesi; istenen kademe yoksa bir yakındaki (k2 → k1 → k0)"""
    for q in {"k0": ("k0", "k1"), "k1": ("k1", "k0"), "k2": ("k2", "k1", "k0")}[k]:
        a = ag(o["ad"], q)
        if a is not None:
            m = PARCA[o["ad"]].get("malzeme", "kit")
            return tasi(a, o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)), None if m == "temas" else o.get("ton", .5))
    raise KeyError(o["ad"])


def yerinde(ad, poz=None):
    y = PARCA[ad]["pozlar"][poz] if poz else {"yer": [0, 0, 0], "donus_y": 0}
    return {"ad": ad, "yer": y["yer"], "donus_y": y["donus_y"], "olcek": [1, 1, 1], "ton": .5}


DUGUM = []
def dugum(ad, L, malzeme="kit", bas=0.0, bas_pay=0.0, ebeveyn=None, golge=False, grup="", son=0.0, son_pay=0.0):
    """L: hazır ağ listesi → tek ağ, tek yüzey, tek düğüm"""
    a = birlestir(L)
    b = yaz(f"{ARA}/{ad}.i3d", a, ad=ad)
    DUGUM.append({"ad": ad, "malzeme": malzeme, "bas": bas, "bas_pay": bas_pay, "son": son, "son_pay": son_pay, "ebeveyn": ebeveyn, "golge": golge, "grup": grup, "ucgen": b["ucgen"], "alt": b["alt"], "ust": b["ust"]})


def yari_kosegen(L):
    P = np.concatenate([q["P"] for q in L])
    return float(np.linalg.norm(P.max(0) - P.min(0)) / 2)


def kademeli(ad, O, malzeme="kit", k0=None, k2=False, grup=""):
    """O: dizim kayıtları. k0: yakın kademenin bittiği uzaklık (düğüm merkezinden); None = yerinde parça kuralı (11 m + yarı köşegen)"""
    if not O:
        return
    A0, A1 = [ornek(o, "k0") for o in O], [ornek(o, "k1") for o in O]
    if k0 is None:
        k0 = 11.0 + yari_kosegen(A1)
    u0, u1 = sum(len(a["I"]) for a in A0), sum(len(a["I"]) for a in A1)
    e2 = None
    if k2:
        e2 = f"{ad}_k2"
        dugum(e2, [ornek(o, "k2") for o in O], malzeme, 60.0, 4.0, None, grup=grup)
    if u0 == u1:                                                                     # tek kademe
        dugum(f"{ad}_k1", A1, malzeme, 0.0, 0.0, e2, grup=grup)
        return
    dugum(f"{ad}_k1", A1, malzeme, round(k0, 2), 2.0, e2, grup=grup)
    dugum(f"{ad}_k0", A0, malzeme, 0.0, 0.0, f"{ad}_k1", grup=grup)


def sev(a, y0=-0.05, tut=lambda P: P[:, 2] < -3.8):
    """P6 dikişi: açık kenarı havada biten toprak levhanın (yol_etek31) kenarına yere inen şev ekler. tut: şev alacak kenar köşeleri.
    Şev kendi levhasının UV (x/2, z/2), renk ve katmanıyla sürer; levhanın kendisine dokunulmaz."""
    P, I = a["P"], a["I"]
    _, w = np.unique(np.round(P, 3), axis=0, return_inverse=True)
    w = w.reshape(-1)
    say = {}
    for t in I:
        for k in range(3):
            i, j = int(t[k]), int(t[(k + 1) % 3])
            say.setdefault((min(w[i], w[j]), max(w[i], w[j])), []).append((i, j, int(t[(k + 2) % 3])))
    kenar = [v[0] for v in say.values() if len(v) == 1]
    ok = tut(P) & (P[:, 1] > y0 + 0.02) & (np.abs(P[:, 0]) < 29.95)
    kenar = [(i, j, o) for i, j, o in kenar if ok[i] and ok[j]]
    dis = {}
    for i, j, o in kenar:
        d = P[j] - P[i]
        n = np.array([d[2], 0, -d[0]])
        n *= -np.sign(np.dot(n, P[o] - P[i])) / max(np.linalg.norm(n), 1e-9)
        for v in (i, j):
            dis[w[v]] = dis.get(w[v], 0) + n
    K = sorted({v for i, j, _ in kenar for v in (i, j)})
    y = {v: q for q, v in enumerate(K)}
    n = np.array([dis[w[v]] / max(np.linalg.norm(dis[w[v]]), 1e-9) for v in K])
    U, h = P[K], (P[K][:, 1] - y0)[:, None]
    A = U + n * (h * 1.3 + 0.10)
    A[:, 1] = y0
    N = n * 0.6 + np.array([0, 0.8, 0])
    m = len(K)
    F = []
    for i, j, o in kenar:
        p, q = y[i], y[j]
        for t in ((p, q, m + q), (p, m + q, m + p)):
            V = np.concatenate([U, A])[list(t)]
            F.append(t if np.cross(V[2] - V[0], V[1] - V[0])[1] > 0 else t[::-1])       # Godot sarımı: (c−a)×(b−a) yukarı bakmalı
    PP = np.concatenate([U, A]).astype("<f4")
    b = {"P": PP, "N": np.concatenate([a["N"][K] * 0.5 + N * 0.5, N]).astype("<f4"), "UV": (PP[:, [0, 2]] / 2).astype("<f4"), "UV2": None,
         "C": np.concatenate([a["C"][K]] * 2), "O": np.concatenate([a["O"][K]] * 2), "I": np.array(F, "<i4")}
    b["N"] /= np.linalg.norm(b["N"], axis=1, keepdims=True)
    return birlestir([a, b])


# Koridorun iki duvar dibinde sur dibi eteğinin çarpışma üçgenleri 9–26 cm yükselir (SurDibiEtekGovde; tests/_ist/ist3d_yuz bunu buldu).
ETEK_KORIDOR = [[(-2.39, .26, 6.36), (-1.89, .17, 6.86), (-3.73, .31, 8.03)], [(-1.89, .17, 6.86), (-3.22, .18, 8.69), (-3.73, .31, 8.03)], [(-1.89, .17, 6.86), (-1.39, .09, 7.36), (-3.22, .18, 8.69)],
                [(-1.39, .09, 7.36), (-2.71, .09, 9.36), (-3.22, .18, 8.69)], [(3.44, .17, 8.40), (1.91, .17, 6.84), (2.41, .26, 6.34)], [(3.44, .17, 8.40), (3.01, .09, 8.97), (1.91, .17, 6.84)], [(3.01, .09, 8.97), (1.41, .09, 7.34), (1.91, .17, 6.84)]]


def yigin(isr, d=0.12):
    """P6: o üçgenlerin görünen karşılığı: duvar dibine sürüklenmiş toprak (üst yüzü çarpışmada, kenarı yere yayılır). Renk ve katman yol_toprak25_a'nın toprağı."""
    x = np.arange(0.70, 2.72, d)
    z = np.arange(5.4, 10.4, d)
    X, Z = np.meshgrid(x * isr, z, indexing="ij")
    Q = np.stack([X.ravel(), Z.ravel()], 1)
    h = np.full(len(Q), -9.0)
    for t in ETEK_KORIDOR:
        T = np.array(t)
        if np.sign(T[0, 0]) != isr:
            continue
        A, B, C = T[:, [0, 2]]
        M = np.linalg.inv(np.stack([B - A, C - A], 1))
        uv = (Q - A) @ M.T
        k = np.clip(uv, 0, 1)
        s = np.maximum(k.sum(1), 1)
        k = k / s[:, None]
        e = np.linalg.norm(A + k @ np.stack([B - A, C - A]) - Q, axis=1)
        y = T[0, 1] + k @ (T[1:, 1] - T[0, 1])
        h = np.maximum(h, y - 0.006 - 2.2 * e)                     # üçgenin dışında yere iner
    g = 0.012 * np.sin(Q[:, 0] * 7.1 + Q[:, 1] * 3.3) * np.sin(Q[:, 1] * 5.7 - Q[:, 0] * 2.1)
    h = np.maximum(h - 0.006 + g * (h < 0.08), -0.05).reshape(X.shape)
    P = np.stack([X, h, Z], -1)
    gx, gz = np.gradient(h, d * isr, d)
    N = np.stack([-gx, np.ones_like(h), -gz], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    n0, n1 = X.shape
    i = np.arange(n0 * n1).reshape(n0, n1)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    I = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, e], 1)])
    P, N = P.reshape(-1, 3), N.reshape(-1, 3)
    I = I[P[I][:, :, 1].max(1) > -0.03]                                            # yerin altında kalan hücreler gitsin
    V = P[I[0]]
    if np.cross(V[2] - V[0], V[1] - V[0])[1] < 0:
        I = I[:, ::-1]
    kul = np.unique(I)
    y = np.full(len(P), -1); y[kul] = np.arange(len(kul))
    C = np.tile(np.array([150, 18, 60, 118], np.uint8), (len(kul), 1))                # koridorun içi: gök payı az
    return {"P": P[kul].astype("<f4"), "N": N[kul].astype("<f4"), "UV": (P[kul][:, [0, 2]] / 2).astype("<f4"), "UV2": None, "C": C, "O": np.full(len(kul), 18, "<f4"), "I": y[I].astype("<i4")}


# ---------------------------------------------------------------- 1. duvar kolları (P2): 6,5 m'lik iki dilim; k0 yalnız kaide + iki sıra + tepe takımı
G = {}                                                                               # gölge gövdeleri
if "p2" not in EKSIK:
    D = dizim("p2", "dizim_duvar31.json")
    def orta_x(o):
        a = ag(o["ad"], "k1")
        b = tasi(a, o["yer"], o["donus_y"], o["olcek"])["P"]
        return abs((b[:, 0].min() + b[:, 0].max()) / 2)
    for yan in ("sag", "sol"):
        for i, (x0, x1) in enumerate(((17.0, 23.5), (23.5, 30.0))):
            O = [o for o in D if o["grup"].endswith(yan) and x0 <= orta_x(o) < x1]
            ust = lambda o: 6.3 < o["yer"][1] < 12.1                                 # 6,25 m'nin üstündeki sıralar her uzaklıkta k1
            ad = f"sur_kol_{yan}{i + 1}"
            dugum(ad + "_k2", [ornek(o, "k2") for o in O], "kit", 60.0, 4.0, None, grup="sur")
            dugum(ad + "_k1", [ornek(o, "k1") for o in O], "kit", 16.0, 2.0, ad + "_k2", grup="sur")
            dugum(ad + "_k0", [ornek(o, "k1" if ust(o) else "k0") for o in O], "kit", 0, 0, ad + "_k1", grup="sur")
        for p in ("alt", "ust", "tepe"):
            kademeli(f"kule_{yan}_{p}", [yerinde(f"kule31_{yan}_{p}")], grup="sur")
        kademeli(f"kule_{yan}_sancak", [yerinde(f"kule31_{yan}_sancak")], "kumas", grup="sur")
        if f"kule31_{yan}_iz" in PARCA:
            kademeli(f"kule_{yan}_iz", [yerinde(f"kule31_{yan}_iz")], PARCA[f"kule31_{yan}_iz"].get("malzeme", "temas"), grup="sur")
        if f"duvar31_{yan}_iz" in PARCA:
            kademeli(f"sur_kol_{yan}_iz", [yerinde(f"duvar31_{yan}_iz")], PARCA[f"duvar31_{yan}_iz"].get("malzeme", "temas"), k0=20.0, grup="sur")
        G.setdefault("golge_sur", []).extend(ag(f"{a}31_{yan}", "g") for a in ("duvar", "kule"))
# ---------------------------------------------------------------- 2. kapı takımı (P3): 31o'da kanatlar açık durur
if "p3" not in EKSIK:
    for p in ("yuz", "oda", "koridor_on", "koridor_arka", "dis"):
        kademeli(f"kapi_{p}", [yerinde(f"kapi_romanos_{p}")], grup="kapi")
        G.setdefault("golge_kapi", []).append(ag(f"kapi_romanos_{p}", "g"))
    for y in ("sol", "sag"):
        o = yerinde(f"kapi_romanos_kanat_{y}", "acik")
        o["yer"] = [o["yer"][0] + (0.026 if y == "sag" else -0.026), *o["yer"][1:]]      # demir kuşak ve halka çarpışma kutusundan 1,9–2,6 cm taşıyordu (ist3d_yuz): kanat duvara 2,6 cm yanaşır (arkasında 8 cm boş)
        kademeli(f"kapi_kanat_{y}", [o], grup="kapi")
        G["golge_kapi"].append(tasi(ag(o["ad"], "g"), o["yer"], o["donus_y"]))
# ---------------------------------------------------------------- 3. zemin ve eşya (P5): 10 m'lik dilimler
if "p5" not in EKSIK:
    Y, E = dizim("p5", "dizim_yol31.json"), dizim("p5", "dizim_esya31.json")
    for o in Y + E:                                                                  # 1 mm yukarı: taş üstü ≤ +1,0, derz tabanı ≥ −3,0 cm (ist3d_yuz ölçtü: +0,9 / −3,1)
        o["yer"] = [o["yer"][0], o["yer"][1] + 0.001, o["yer"][2]]
    mal = lambda o: PARCA[o["ad"]].get("malzeme", "kit")
    kucuk = lambda o: o["ad"].startswith(("esya_ot_", "esya_cali_", "esya_tas_a", "esya_tas_b", "esya_tas_c", "esya_temas_ot_", "esya_temas_tas_"))   # ot ve çakıl: ayrı, kısa kademe
    def merkez(o):
        P = tasi(ag(o["ad"], "k0"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)))["P"]
        return (P.min(0) + P.max(0)) / 2
    DIL = [("kapi", -3.9, 1.0), ("koridor", 1.0, 16.5), ("a", -14.0, -3.9), ("b", -24.0, -14.0), ("c", -40.0, -24.0)]
    M = {id(o): merkez(o) for o in Y + E}
    etek = [o for o in Y if o["ad"] == "yol_etek31"]
    if etek:
        dugum("yol_etek_k1", [sev(ornek(etek[0], "k1"))], "kit", 40.0, 2.0, grup="yol")
        dugum("yol_etek_k0", [sev(ornek(etek[0], "k0"))], "kit", 0, 0, "yol_etek_k1", grup="yol")
    # kapı eşiğinin iki yanındaki 1–2 cm'lik aralıktan boşluk görünüyordu (kamera 6): altına toprak
    dugum("yol_esik_alti", [ornek({"ad": "yol_toprak25_b", "yer": [-2.5, -0.047, z], "donus_y": 0, "olcek": [1, 1, 0.32], "ton": .5}, "k1") for z in (-3.80, 0.95)], "kit", grup="yol")
    dugum("yol_koridor_toprak", [yigin(1), yigin(-1)], "kit", grup="yol")
    # P6 tabanı: evlerin altı, arkası ve sur dibi ile kaldırım arasındaki açık yer (eski döşeme levhasının yeri). P5'in toprak karosu, 3,5 cm aşağıda
    for y, isr in (("sag", 1), ("sol", -1)):
        T = [{"ad": f"yol_toprak25_{'abc'[(i * 2 + k + (isr > 0)) % 3]}", "yer": [4.40 + 5 * i if isr > 0 else -9.40 - 5 * i, -0.035, -4.85 - 2.5 * k], "donus_y": 0, "ton": .5} for i in range(2) for k in range(12)]
        kademeli(f"yol_taban_{y}_yakin", [o for o in T if o["yer"][2] > -12 and abs(o["yer"][0] + 2.5) < 8], k0=16.0, grup="yol")
        dugum(f"yol_taban_{y}", [ornek(o, "k1") for o in T if not (o["yer"][2] > -12 and abs(o["yer"][0] + 2.5) < 8)], "kit", grup="yol")
    for ad, z0, z1 in DIL:
        S = [o for o in Y + E if o not in etek and z0 <= M[id(o)][2] < z1 and abs(M[id(o)][0]) <= 12]
        for m in ("kit", "temas", "kumas"):
            kademeli(f"yol_{ad}_{m}", [o for o in S if mal(o) == m and not kucuk(o)], m, k0=16.0, grup="yol")
            for y, f in (("sol", lambda x: x < 0), ("sag", lambda x: x >= 0)):
                kademeli(f"ot_{ad}_{y}_{m}", [o for o in S if mal(o) == m and kucuk(o) and f(M[id(o)][0])], m, k0=12.0, grup="yol")
    for i, (x0, x1) in enumerate(((-31, -20.5), (-20.5, -12), (12, 20.5), (20.5, 31))):      # sur dibi: sokağın dışındaki etek otu
        S = [o for o in Y + E if o not in etek and x0 <= M[id(o)][0] < x1]
        for m in ("kit", "temas"):
            kademeli(f"ot_etek{i + 1}_{m}", [o for o in S if mal(o) == m], m, k0=12.0, grup="yol")
    G.setdefault("golge_yol", []).extend(tasi(ag(o["ad"], "g"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1))) for o in E if "g" in PARCA[o["ad"]]["kademe"])
# ---------------------------------------------------------------- 4. evler (P4)
EV = ["ev31_01", "ev31_02", "ev31_03", "ev31_09", "ev31_10", "ev31_11", "ev31_12"]
yer_tutucu = []
OD = {o["ad"]: o for o in dizim("p4", "dizim_ev31.json")}
for e in EV:
    if e not in PARCA or e not in OD:
        EKSIK.append(e)
        continue
    o = OD[e]
    if ag(e, "k2") is not None:
        dugum(e + "_k2", [ornek(o, "k2")], "kit", 110.0, 4.0, None, grup="ev")
    if ag(e, "k1") is not None:
        dugum(e + "_k1", [ornek(o, "k1")], "kit", 25.0, 2.0, e + "_k2" if ag(e, "k2") is not None else None, grup="ev")
    dugum(e + "_k0", [ornek(o, "k0")], "kit", 0, 0, e + "_k1" if ag(e, "k1") is not None else None, grup="ev")
    if ag(e, "g") is not None:
        G.setdefault("golge_ev", []).append(tasi(ag(e, "g"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1))))
SANCAK = [o for ad, o in OD.items() if ad not in EV] if "p4" not in EKSIK else []
SANCAK = [o for o in dizim("p4", "dizim_ev31.json") if o["ad"] not in EV] if SANCAK else []
for m in ("kumas", "kit", "temas"):
    kademeli(f"ev_ek_{m}", [o for o in SANCAK if PARCA[o["ad"]].get("malzeme", "kit") == m], m, k0=25.0, grup="ev")
OLC = {"ev31_%02d" % q["no"]: q for q in json.load(open(f"{KOK}/p1/devir/ist3d/ortak/olcu_31o.json"))["evler"]}
if YT:
    for ad in [e for e in EV if e in EKSIK and os.path.exists(f"{YT}/{e}_k0.i3d")]:
        q = OLC[ad]                                                                  # evin +z yüzü sokağa bakar, gövde ortası |x| 7,5 (P4 yanik.py `yerel`)
        yer, don = (7.5 * q["yan"], 0, q["z_orta"]), -90.0 * q["yan"]
        dugum(ad + "_k0", [tasi(oku(f"{YT}/{ad}_k0.i3d"), yer, don)], "kit", grup="ev")
        G.setdefault("golge_ev", []).append(tasi(oku(f"{YT}/{ad}_g.i3d"), yer, don))
        yer_tutucu.append(ad)
        EKSIK.remove(ad)
for ad, L in G.items():
    dugum(ad, L, "golge", golge=True, grup="golge")
# yürünen yüzün sınaması için yalnız zemin parçaları (moloz, ot, taş, sahte gölge olmadan): tests/_ist/ist3d_zemin.res
if "p5" not in EKSIK:
    Z = [o for o in Y if mal(o) == "kit" and o["ad"].startswith(("yol_doseme", "yol_kenar", "yol_ara"))]
    yaz(f"{ARA}/_zemin.i3d", birlestir([ornek(o, "k0") for o in Z] + ([ag("kapi_romanos_dis", "k0")] if "p3" not in EKSIK else []) + [yigin(1), yigin(-1)]), ad="_zemin")
ev_plan = {k: [q["yan"], q["z_orta"], q["uzunluk"], q["h"], q["durum"]] for k, q in OLC.items()}
plan = {"bolge": "cadde", "cerceve": "31o", "plan": {k: v for k, v in ev_plan.items() if k in EV}, "eksik": EKSIK, "yer_tutucu": yer_tutucu, "dugum": DUGUM, "kaynak": KAYNAK}
json.dump(plan, open(f"{ARA}/plan.json", "w"), ensure_ascii=False, indent=1)
kul = {a for a, k in _ag}
print("KULLANILMAYAN parça:", sorted(a for a in PARCA if a not in kul) or "yok")
t = lambda f: sum(d["ucgen"] for d in DUGUM if f(d))
print("BOLGE cadde dugum=%d k0=%d k1=%d k2=%d golge=%d eksik=%s yer_tutucu=%s" % (len(DUGUM), t(lambda d: d["ad"].endswith("_k0")), t(lambda d: d["ad"].endswith("_k1")), t(lambda d: d["ad"].endswith("_k2")), t(lambda d: d["golge"]), EKSIK, yer_tutucu))

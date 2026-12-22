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
        G.setdefault("golge_sur", []).extend(ag(f"{a}31_{yan}", "g") for a in ("duvar", "kule"))
# ---------------------------------------------------------------- 2. kapı takımı (P3): 31o'da kanatlar açık durur
if "p3" not in EKSIK:
    for p in ("yuz", "oda", "koridor_on", "koridor_arka", "dis"):
        kademeli(f"kapi_{p}", [yerinde(f"kapi_romanos_{p}")], grup="kapi")
        G.setdefault("golge_kapi", []).append(ag(f"kapi_romanos_{p}", "g"))
    for y in ("sol", "sag"):
        o = yerinde(f"kapi_romanos_kanat_{y}", "acik")
        kademeli(f"kapi_kanat_{y}", [o], grup="kapi")
        G["golge_kapi"].append(tasi(ag(o["ad"], "g"), o["yer"], o["donus_y"]))
# ---------------------------------------------------------------- 3. zemin ve eşya (P5): 10 m'lik dilimler
if "p5" not in EKSIK:
    Y, E = dizim("p5", "dizim_yol31.json"), dizim("p5", "dizim_esya31.json")
    mal = lambda o: PARCA[o["ad"]].get("malzeme", "kit")
    kucuk = lambda o: o["ad"].startswith(("esya_ot_", "esya_cali_", "esya_tas_a", "esya_tas_b", "esya_tas_c", "esya_temas_ot_", "esya_temas_tas_"))   # ot ve çakıl: ayrı, kısa kademe
    def merkez(o):
        P = tasi(ag(o["ad"], "k0"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)))["P"]
        return (P.min(0) + P.max(0)) / 2
    DIL = [("kapi", -3.9, 1.0), ("koridor", 1.0, 16.5), ("a", -14.0, -3.9), ("b", -24.0, -14.0), ("c", -40.0, -24.0)]
    M = {id(o): merkez(o) for o in Y + E}
    etek = [o for o in Y if o["ad"] == "yol_etek31"]
    kademeli("yol_etek", etek, k0=40.0, grup="yol")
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
ev_plan = {k: [q["yan"], q["z_orta"], q["uzunluk"], q["h"], q["durum"]] for k, q in OLC.items()}
plan = {"bolge": "cadde", "cerceve": "31o", "plan": {k: v for k, v in ev_plan.items() if k in EV}, "eksik": EKSIK, "yer_tutucu": yer_tutucu, "dugum": DUGUM, "kaynak": KAYNAK}
json.dump(plan, open(f"{ARA}/plan.json", "w"), ensure_ascii=False, indent=1)
t = lambda f: sum(d["ucgen"] for d in DUGUM if f(d))
print("BOLGE cadde dugum=%d k0=%d k1=%d k2=%d golge=%d eksik=%s yer_tutucu=%s" % (len(DUGUM), t(lambda d: d["ad"].endswith("_k0")), t(lambda d: d["ad"].endswith("_k1")), t(lambda d: d["ad"].endswith("_k2")), t(lambda d: d["golge"]), EKSIK, yer_tutucu))

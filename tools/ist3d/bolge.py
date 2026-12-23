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
from sade import sade, seyrelt
import ates_yeri, cuval, degme, derz, ev_ince, ev_son, kaburga, kapi_bas, mesale, moloz, odun, serpinti, tas_dil, sancak, uv_onar, varis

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


def sade_sakla(a, m):
    """sadeleşmiş leke ara klasörde saklanır (aynı teslim yeniden takılırken 30 sn yerine 3 sn). Anahtar: teslim dosyası + sade.py"""
    y = f"{ARA}/_sade_{m}_{hashlib.md5(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sade.py'), 'rb').read()).hexdigest()[:8]}.npz"
    if not os.path.exists(y):
        q = sade(a)
        np.savez(y, **{k: v for k, v in q.items() if isinstance(v, np.ndarray)})
    n = np.load(y)
    return {**a, **{k: n[k] for k in n.files}}


_ag = {}
def ag(ad, k):
    q = PARCA[ad]["kademe"].get(k)
    if q is None:
        return None
    if (ad, k) not in _ag:
        if ad in cuval.YUVA:                                                          # P5'in yığın çuvalı yerine ağzı bağlı çuval (cuval.py); yeri, dönüşü P5'in
            _ag[ad, k] = cuval.uret(ad, k)
            KAYNAK[q["dosya"]] = {"paket": "p6", "md5": "", "ucgen": len(_ag[ad, k]["I"])}
            return _ag[ad, k]
        y = PARCA[ad]["dizin"] + "/" + q["dosya"]
        m = hashlib.md5(open(y, "rb").read()).hexdigest()
        if q.get("md5") and q["md5"] != m:
            print("UYARI md5 parcalar.json ile tutmuyor:", ad, k)
        KAYNAK[q["dosya"]] = {"paket": PARCA[ad]["paket"], "md5": m, "ucgen": int(q["ucgen"])}
        _ag[ad, k] = oku(y)
        if k == "k0" and PARCA[ad]["paket"] == "p5":
            _ag[ad, k] = seyrelt(_ag[ad, k], ad)
        if k == "k0" and PARCA[ad]["paket"] == "p5" and PARCA[ad].get("malzeme") == "temas":        # yer lekesi: örtmesi en çok %2,5 bozulur (sade.py ölçer)
            _ag[ad, k] = sade_sakla(_ag[ad, k], m)
        if os.environ.get("MOLOZ_YENI") == "1" and ad in moloz.YIGIN and k in ("k0", "k1"):      # P5 53. adımdan beri yığın taşı tok ve yatık: yenileme kapalı
            _ag[ad, k] = moloz.yenile(_ag[ad, k], ad, k)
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
    if malzeme == "kit" and grup in ("sur", "kapi", "ev"):                                # KARAR 6: taş başına renk, dolu harç, akıntı (tas_dil.py)
        a = tas_dil.uygula(a, ad, grup, arazi)
        if ad.startswith("kule_alt"):                                                 # yontu taşın göbeğini çarpışma düzleminin 1,3 cm önüne çıkarıyordu (IST3DYUZ): 8 mm'den sonrası üçte bire iner
            P_ = a["P"]; d_ = -4.25 - P_[:, 2]; m_ = (d_ > .008) & (d_ < .035) & (np.abs(P_[:, 0]) > 3.3); P_[m_, 2] = -4.25 - (.008 + (d_[m_] - .008) * .3)
            a = kule_son(a, ad)
        if ad.startswith("kapi_agiz"):                                                # sövenin yontulmuş göbeği ve mermer mil taşı kapı boşluğuna 1,2 cm ve 1,5 mm giriyordu (IST3DYUZ)
            P_ = a["P"]; k_ = a["O"].astype(int) & 31; m_ = (k_ < 4) & (np.abs(P_[:, 0]) < 2.5) & (np.abs(P_[:, 0]) > 2.45) & (P_[:, 1] < 2.3); P_[m_, 0] = np.sign(P_[m_, 0]) * (2.5 - (2.5 - np.abs(P_[m_, 0])) * .55)
            m_ = (k_ == 4) & (P_[:, 1] < .13); P_[m_, 1] -= .006
        if grup == "ev":
            a = ev_son.uygula(a, ad)
        if ad.startswith("kapi_agiz"):
            a = kaburga.ekle(kapi_bas.ekle(a), ad)
        a = uv_onar.onar(derz.yon(derz.kes(a, ad) if ad.endswith("_k0") else a, ad), ad)
    if malzeme == "kumas":
        a = tas_dil.bez(a, ad)
    if malzeme == "kit" and grup == "yol":                                             # nemli toprak yer lekesinin altında zifte dönüyordu (ara 11, kamera 6 ve 2): toprakta nem ≤ 10
        o_ = a["O"].astype(int); t_ = np.isin(o_ & 31, (18, 19)); n_ = np.minimum((o_ >> 12) & 63, 10); a["O"] = np.where(t_, (o_ & ~(63 << 12)) | (n_ << 12), o_).astype(a["O"].dtype)
    b = yaz(f"{ARA}/{ad}.i3d", a, ad=ad)
    DUGUM.append({"ad": ad, "malzeme": malzeme, "bas": bas, "bas_pay": bas_pay, "son": son, "son_pay": son_pay, "ebeveyn": ebeveyn, "golge": golge, "grup": grup, "ucgen": b["ucgen"], "alt": b["alt"], "ust": b["ust"]})


def sec_ucgen(a, m):
    """m: üçgen seçimi → yalnız o üçgenlerin ağı"""
    I = np.asarray(a["I"]).reshape(-1, 3)[m]; t, y = np.unique(I, return_inverse=True)
    return {**{x: (a[x][t] if a.get(x) is not None else None) for x in ("P", "N", "UV", "UV2", "C", "O")}, "I": y.reshape(-1, 3).astype("<i4")}


def yiginmi(a):
    """yara parçasının üçgenlerinden yığında olanlar: parçanın bağlı gövdesi sur yüzünün 25 cm önüne taşıyorsa ve tabanı 3 m'nin altındaysa"""
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); c = kaburga.parca(a, kaburga.bag(a["P"])); n = c.max() + 1; on, alt = np.full(n, 9e9), np.full(n, 9e9)
    np.minimum.at(on, c, P[:, 2]); np.minimum.at(alt, c, P[:, 1]); return ((on < -4.25) & (alt < 3.0))[c[I[:, 0]]]


def kule_son(a, ad):
    """3_tas'ın ön taşında kireç dokusunun kıvrık fosil çizgisi iki göze de "tel gibi" okundu (tur U): o taşın doku yeri kayar"""
    P = a["P"]; c = kaburga.parca(a, kaburga.bag(P)); T = np.unique(np.concatenate([c[((a["O"].astype(int) & 31) < 3) & (np.abs(P - q) < [.12, .06, .03]).all(1)] for q in ([3.63, 1.38, -4.255], [4.18, 1.16, -4.256])])); m = np.isin(c, T)
    a["UV"] = a["UV"].copy(); a["UV"][m] += np.array([.31, .17], "<f4"); print("  kule_son", ad, len(T), "taşın dokusu kaydı")
    o = a["O"].astype(int); m = ((o & 31) == 16) & (((o >> 5) & 127) == 0) & (a["C"][:, 2] == 235) & (a["C"][:, 3] == 60)      # taş çatlağı kömür katmanındaydı: "kalemle çizilmiş siyah çizgi" (tur V, iki göz); taşın kendi gölgesi rengi
    a["C"] = a["C"].copy(); a["C"][m, 2] = 150; a["C"][m, 3] = 46; a["O"] = np.where(m, (o & ~0xFFF) | 2 | (66 << 5), o).astype(a["O"].dtype); print("  kule_son", ad, "çatlak köşesi", int(m.sum()))
    return birlestir([a] + [kopuk(*x) for x in KOPUK]) if ad.endswith("_k0") else a


# P2'nin kopuk köşeleri yalnız harç düzlemi bırakıyordu: iki göze de "koyu üçgen boşluk / yama" (komsu 33). Deliğe kopan yerin kaba yüzü oturur: (köşeler, dış normal)
KOPUK = [([(3.585, 4.054, -4.248), (3.982, 3.917, -4.248), (3.577, 3.881, -4.248)], (0, 0, -1)), ([(3.487, 3.573, -4.248), (3.387, 3.586, -4.248), (3.386, 3.493, -4.248), (3.471, 3.491, -4.248)], (0, 0, -1)),
         ([(3.302, 6.354, -4.216), (3.302, 6.386, -3.966), (3.302, 6.135, -3.976), (3.302, 5.913, -4.124), (3.302, 6.049, -4.222)], (-1, 0, 0))]


def kopuk(K, n):
    """deliği dolduran kırık taş: ortası çevresinden 1 cm önde, kenarı 5 cm derine iner; kendi içinde 2 halka"""
    K, n = np.array(K, float), np.array(n, float); m = K.mean(0); r = np.random.default_rng(int(abs(m[0] * 1000 + m[1] * 100))); L = []
    for i in range(len(K)):                                                           # kenar 4'e bölünür, kıyısı düzensiz
        for t in np.arange(4) / 4:
            q = K[i] * (1 - t) + K[(i + 1) % len(K)] * t; L.append(q + (m - q) * (.05 + .06 * r.random() * (t > 0)))
    L = np.array(L); k = len(L); ic = m + (L - m) * .55 + n * (.004 + .008 * r.random((k, 1))); P = np.concatenate([L - n * .05, L, ic, [m + n * .009]]); T = []
    for i in range(k):
        j = (i + 1) % k; T += [(i, j, k + j), (i, k + j, k + i), (k + i, k + j, 2 * k + j), (k + i, 2 * k + j, 2 * k + i), (2 * k + i, 2 * k + j, 3 * k)]
    T = np.array(T); g = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); ys = P[T].mean(1) - (m - n * .04); t = (g * ys).sum(1) > 0; T[t] = T[t][:, ::-1]
    V = P[T].reshape(-1, 3); g = np.cross(V[1::3] - V[::3], V[2::3] - V[::3]); g = -np.repeat(g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12), 3, 0); N = .55 * g + .45 * n; N /= np.linalg.norm(N, axis=1, keepdims=True)
    U = np.stack([V[:, 2] if abs(n[0]) > .5 else V[:, 0], V[:, 1]], 1) / 2 + r.random(2)
    return {"P": V.astype("<f4"), "N": N.astype("<f4"), "UV": U.astype("<f4"), "UV2": None, "C": np.tile(np.array([148, 150, 60, 84], np.uint8), (len(V), 1)), "O": np.full(len(V), 2 | (52 << 5), "<f4"), "I": np.arange(len(V)).reshape(-1, 3).astype("<i4")}


def yari_kosegen(L):
    P = np.concatenate([q["P"] for q in L])
    return float(np.linalg.norm(P.max(0) - P.min(0)) / 2)


def kademeli(ad, O, malzeme="kit", k0=None, k2=False, grup="", ek=()):
    """O: dizim kayıtları. k0: yakın kademenin bittiği uzaklık (düğüm merkezinden); None = yerinde parça kuralı (11 m + yarı köşegen).
    ek: hazır ağlar; iki kademeye de girer (az üçgenli, hep görünen yer parçaları kendi çizimini tutmasın)"""
    ek = [q for q in ek if len(q["I"])]
    if not O and not ek:
        return
    A0, A1 = [ornek(o, "k0") for o in O] + ek, [ornek(o, "k1") for o in O] + ek
    if k0 is None:
        k0 = 10.0 + yari_kosegen(A1)
    u0, u1 = sum(len(a["I"]) for a in A0), sum(len(a["I"]) for a in A1)
    e2 = None
    if k2:
        e2 = f"{ad}_k2"
        dugum(e2, [ornek(o, "k2") for o in O], malzeme, 60.0, 4.0, None, grup=grup)
    if u0 == u1:                                                                     # tek kademe
        dugum(f"{ad}_k1", A1, malzeme, 0.0, 0.0, e2, grup=grup)
        return
    dugum(f"{ad}_k1", A1, malzeme, round(k0, 2), .5 if malzeme == "temas" else 1.0, e2, grup=grup)
    dugum(f"{ad}_k0", A0, malzeme, 0.0, 0.0, f"{ad}_k1", grup=grup)


def dilimle(a, z0, z1):
    """ağın z0 ≤ üçgen ortası < z1 olan parçası"""
    z = a["P"][a["I"]].mean(1)[:, 2]
    I = a["I"][(z >= z0) & (z < z1)]
    t, yeni = np.unique(I, return_inverse=True)
    return {**{k: (a[k][t] if a.get(k) is not None else None) for k in ("P", "N", "UV", "UV2", "C", "O")}, "I": yeni.reshape(-1, 3).astype("<i4")}


_Z = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "zemin_31o.json")))
_ZH = np.array(_Z["h"])


def arazi(x, z):
    """Kitin çevresinde görünmeye devam eden eski zeminin yüksekliği (ikidoğrusal)"""
    u = np.clip((np.asarray(x, float) - _Z["x0"]) / _Z["d"], 0, _ZH.shape[0] - 1.001)
    v = np.clip((np.asarray(z, float) - _Z["z0"]) / _Z["d"], 0, _ZH.shape[1] - 1.001)
    i, j = u.astype(int), v.astype(int)
    a, b = u - i, v - j
    return (_ZH[i, j] * (1 - a) + _ZH[i + 1, j] * a) * (1 - b) + (_ZH[i, j + 1] * (1 - a) + _ZH[i + 1, j + 1] * a) * b


def etek(U, n, kenar, N0, C0, O0, genis=2.4):
    """P6 dikişi: açık kenarı havada biten toprağın kenarından (U: köşeler, n: dışa bakan yatay birim, kenar: köşe çiftleri) eski araziye inen şev
    (kit) ve onun dibinden dışa doğru sönen toprak kuşağı (temas: COLOR.a örtme). Dönen: (şev, kuşak)"""
    L = np.full(len(U), 0.2)
    for _ in range(6):
        A = U + n * L[:, None]
        L = np.maximum(U[:, 1] - arazi(A[:, 0], A[:, 2]), 0) * 1.5 + 0.12
    A[:, 1] = arazi(A[:, 0], A[:, 2]) - 0.01
    h = np.maximum(U[:, 1] - A[:, 1], 0)
    halka = [U]
    for t in (0.3, 0.7):                                                       # S eğrisi: üstte yuvarlanır, dipte yayılır
        q = U + (A - U) * t
        q[:, 1] = U[:, 1] - h * (t * t * (3 - 2 * t))
        halka.append(q)
    halka.append(A)
    k = np.minimum(h / np.maximum(L, 1e-3), 1.2)[:, None]
    nn = [N0 * 0.6 + np.array([0, 0.4, 0])] + [n * k * g + np.array([0, 1.0, 0]) for g in (1.0, 1.0, 0.3)]
    dis = [(-0.25, 1.0), (genis * 0.35, 0.75), (genis * 0.7, 0.35), (genis, 0.0)]
    kusak = []
    for d, _ in dis:
        q = A + n * d
        q[:, 1] = arazi(q[:, 0], q[:, 2]) + 0.02 if d > 0 else (A[:, 1] + 0.02 + h * 0.06)
        kusak.append(q)
    up = np.tile(np.array([0, 1.0, 0]), (len(U), 1))

    def ag_(R, NN, ort):
        m = len(U)
        P = np.concatenate(R).astype("<f4")
        F = []
        for i, j in kenar:
            for r in range(len(R) - 1):
                a, b = r * m, (r + 1) * m
                for t in ((a + i, a + j, b + j), (a + i, b + j, b + i)):
                    V = P[list(t)]
                    F.append(t if np.cross(V[2] - V[0], V[1] - V[0])[1] > 0 else t[::-1])       # Godot sarımı: (c−a)×(b−a) yukarı bakmalı
        N = np.concatenate(NN)
        C = np.concatenate([C0] * len(R)).copy()
        if ort is not None:
            C[:, 3] = np.repeat([255 * o if C0.dtype.kind == "u" else o for o in ort], m)
        return {"P": P, "N": (N / np.linalg.norm(N, axis=1, keepdims=True)).astype("<f4"), "UV": (P[:, [0, 2]] / 2).astype("<f4"), "UV2": None,
                "C": C, "O": np.concatenate([O0] * len(R)), "I": np.array(F, "<i4")}
    return ag_(halka, nn, None), ag_(kusak, [up] * len(dis), [o for _, o in dis])


def sev(a, tut=lambda P: P[:, 2] < -3.8):
    """yol_etek31'in açık kenarını bulur, etek() ile araziye indirir. Levhanın kendisine dokunulmaz. Dönen: (levha + şev, kuşak)"""
    P, I = a["P"], a["I"]
    _, w = np.unique(np.round(P, 3), axis=0, return_inverse=True)
    w = w.reshape(-1)
    say = {}
    for t in I:
        for k in range(3):
            i, j = int(t[k]), int(t[(k + 1) % 3])
            say.setdefault((min(w[i], w[j]), max(w[i], w[j])), []).append((i, j, int(t[(k + 2) % 3])))
    ok = tut(P)
    kenar = [v[0] for v in say.values() if len(v) == 1]
    kenar = [(i, j, o) for i, j, o in kenar if ok[i] and ok[j]]
    dis, ilk = {}, {}
    for i, j, o in kenar:
        d = P[j] - P[i]
        n = np.array([d[2], 0, -d[0]])
        n *= -np.sign(np.dot(n, P[o] - P[i])) / max(np.linalg.norm(n), 1e-9)
        for v in (i, j):
            dis[w[v]] = dis.get(w[v], 0) + n * np.hypot(d[0], d[2])
            ilk.setdefault(w[v], v)
    K = sorted(ilk)                                                            # kaynaklı köşe başına bir köşe
    y = {v: q for q, v in enumerate(K)}
    n = np.array([dis[v] for v in K])
    U = P[[ilk[v] for v in K]].astype(float)
    kom = {}
    for i, j, _ in kenar:
        kom.setdefault(y[w[i]], []).append(y[w[j]])
        kom.setdefault(y[w[j]], []).append(y[w[i]])
    for _ in range(8):                                                         # dalgalı kenarda halkalar birbirine girmesin: yön kenar boyunca yumuşar
        n = np.array([n[q] + 0.5 * sum(n[k] for k in kom[q]) for q in range(len(K))])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    v = [ilk[k] for k in K]
    s, kusak = etek(U, n, [(y[w[i]], y[w[j]]) for i, j, _ in kenar], a["N"][v], a["C"][v], a["O"][v])
    return birlestir([a, s]), kusak


# Koridorun iki duvar dibinde sur dibi eteğinin çarpışma üçgenleri 9–26 cm yükselir (SurDibiEtekGovde; tests/_ist/ist3d_yuz bunu buldu).
ETEK_KORIDOR = [[(-2.39, .26, 6.36), (-1.89, .17, 6.86), (-3.73, .31, 8.03)], [(-1.89, .17, 6.86), (-3.22, .18, 8.69), (-3.73, .31, 8.03)], [(-1.89, .17, 6.86), (-1.39, .09, 7.36), (-3.22, .18, 8.69)],
                [(-1.39, .09, 7.36), (-2.71, .09, 9.36), (-3.22, .18, 8.69)], [(3.44, .17, 8.40), (1.91, .17, 6.84), (2.41, .26, 6.34)], [(3.44, .17, 8.40), (3.01, .09, 8.97), (1.91, .17, 6.84)], [(3.01, .09, 8.97), (1.41, .09, 7.34), (1.91, .17, 6.84)]]


def dis_kapi(k):
    """Dış kapının içi çarpışmada 17 cm yüksek (z 16,00…18,60; bugünkü eşik taşı), P3'ün tabanı 0'da: taban eşik kotuna çıkar, önüne kapı gözünün kendi
    eşik taşları konur. Yoksa oyuncu orada havada durur ve eşiğin gizlediği yıkık köprü çukuru tünelden görünür."""
    a = dict(ag("kapi_romanos_dis", k))
    P = a["P"] = a["P"].copy()
    T = P[a["I"]]
    tab = (abs(T[:, :, 0]) <= 2.502).all(1) & (T[:, :, 1] > -0.05).all(1) & (T[:, :, 1] < 0.046).all(1)
    v = np.unique(a["I"][tab])
    P[v, 1] += 0.1715
    P[v, 2] = 16.10 + (P[v, 2] - P[v, 2].min()) * (18.59 - 16.10) / (P[v, 2].max() - P[v, 2].min())
    o = ag("kapi_romanos_oda", k)
    T = o["P"][o["I"]]
    e = (abs(T[:, :, 0]) < 2.56).all(1) & (T[:, :, 1] < 0.12).all(1) & (T[:, :, 2] < -3.84).all(1)
    kul, y = np.unique(o["I"][e], return_inverse=True)
    es = {q: (o[q][kul].copy() if o[q] is not None else None) for q in ("P", "N", "UV", "UV2", "C", "O")}
    es["I"] = y.reshape(-1, 3).astype("<i4")
    es["P"] += np.array([0, 0.170 - es["P"][:, 1].max(), 15.985 - es["P"][:, 2].min()], "<f4")
    return [a, es]


def yigin_kot(Q, isr):
    """Q (x, z) noktalarında toprağın kotu: çarpışma üçgeninin üstünde onun yüzü, dışında 10 cm'de iner (IST3DYUZ kenar payı 12 cm), ötesine 8 mm'lik toprak düzensiz bir kıyıyla 35–65 cm yayılır"""
    dal = lambda f, a: np.sin(Q[:, 0] * f + Q[:, 1] * f * .47 + a) * np.sin(Q[:, 1] * f * .81 - Q[:, 0] * f * .33 + 2.1 * a)
    en = 0.50 + 0.10 * dal(4.1, .3) + 0.07 * dal(9.7, 1.9)
    h = np.full(len(Q), -9.0)
    for t in ETEK_KORIDOR:
        T = np.array(t)
        if np.sign(T[0, 0]) != isr:
            continue
        A, B, C = T[:, [0, 2]]
        k = np.clip((Q - A) @ np.linalg.inv(np.stack([B - A, C - A], 1)).T, 0, 1)
        k = k / np.maximum(k.sum(1), 1)[:, None]
        e = np.linalg.norm(A + k @ np.stack([B - A, C - A]) - Q, axis=1)
        y = T[0, 1] + k @ (T[1:, 1] - T[0, 1])
        b, y2 = np.clip(e / 0.10, 0, 1), np.clip(e / en, 0, 1)
        h = np.maximum(h, np.maximum(y * (1 - b * b * (3 - 2 * b)), 0.014 - 0.048 * y2 ** 3))
    return h - 0.006 + (0.008 * dal(7.1, .7) + 0.005 * dal(17.3, 2.6)) * (h > 0.02)


def yigin(isr, d=0.08):
    """P6: o üçgenlerin görünen karşılığı: duvar dibine sürüklenmiş toprak (üst yüzü çarpışmada, kenarı yere yayılır). Renk ve katman yol_toprak25_a'nın toprağı."""
    x = np.arange(0.60, 2.72, d)
    z = np.arange(5.2, 10.6, d)
    X, Z = np.meshgrid(x * isr, z, indexing="ij")
    Q = np.stack([X.ravel(), Z.ravel()], 1)
    h = np.maximum(yigin_kot(Q, isr), -0.05).reshape(X.shape)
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
    C = np.tile(np.array([150, 18, 118, 84], np.uint8), (len(kul), 1))                # koridorun içi: gök payı az
    return sade({"P": P[kul].astype("<f4"), "N": N[kul].astype("<f4"), "UV": (P[kul][:, [0, 2]] / 2).astype("<f4"), "UV2": None, "C": C, "O": np.full(len(kul), 18, "<f4"), "I": y[I].astype("<i4")}, (.005,), egik=True)


# ---------------------------------------------------------------- 1. duvar kolları (P2): 6,5 m'lik iki dilim; k0 yalnız kaide + iki sıra + tepe takımı
G = {}                                                                               # gölge gövdeleri
def levha(x0, x1, y0, y1, z, kat=7):
    P = np.array([[x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z]], "<f4")
    I = np.array([[0, 2, 1], [0, 3, 2]], "<i4")
    if np.cross(P[I[0][2]] - P[I[0][0]], P[I[0][1]] - P[I[0][0]])[2] > 0:       # yüzü şehre (−z) baksın
        I = I[:, ::-1]
    return {"P": P, "N": np.tile(np.array([0, 0, -1], "<f4"), (4, 1)), "UV": P[:, [0, 1]] / 2, "UV2": None, "C": np.tile(np.array([20, 20, 200, 128], np.uint8), (4, 1)),
            "O": np.full(4, float(kat), "<f4"), "I": I}


if "p2" not in EKSIK:
    D = dizim("p2", "dizim_duvar31.json")
    def orta_x(o):
        a = ag(o["ad"], "k1")
        b = tasi(a, o["yer"], o["donus_y"], o["olcek"])["P"]
        return abs((b[:, 0].min() + b[:, 0].max()) / 2)
    for yan in ("sag", "sol"):
        for i, (x0, x1) in enumerate(((17.0, 30.0),)):                              # sokaktan hep k1; tek çizim
            O = [o for o in D if o["grup"].endswith(yan) and x0 <= orta_x(o) < x1]
            O += [yerinde(q) for q in (f"duvar31_{yan}_yara",) if q in PARCA]               # kuşatma yarasının içi (P2 YARA_PAKETI): kolun kendi çiziminde
            ust = lambda o: 6.3 < o["yer"][1] < 12.1                                 # 6,25 m'nin üstündeki sıralar her uzaklıkta k1
            ad = f"sur_kol_{yan}{i + 1}"
            dugum(ad + "_k2", [ornek(o, "k2") for o in O], "kit", 60.0, 4.0, None, grup="sur")
            dugum(ad + "_k1", [ornek(o, "k1") for o in O], "kit", 16.0, 1.0, ad + "_k2", grup="sur")
            A0 = [ornek(o, "k1" if ust(o) else "k0") for o in O if not o["ad"].endswith("_yara")]; Y0 = []
            for o in O:                                                              # yaranın dibindeki döküntü duvar yüzü değil moloz yığınıdır (P2 tur 38, sur yüzünden 1,4 m öne taşar): öbür yığınlar gibi "yol" grubunda, kendi düğümünde
                if o["ad"].endswith("_yara"):
                    q = ornek(o, "k0"); y_ = yiginmi(q); A0.append(sec_ucgen(q, ~y_)); Y0.append(sec_ucgen(q, y_))
            dugum(ad + "_k0", A0, "kit", 0, 0, ad + "_k1", grup="sur")
            if Y0 and len(Y0[0]["I"]):
                dugum(f"sur_yigin_{yan}_k0", [derz.yon(tas_dil.uygula(birlestir(Y0), f"sur_yigin_{yan}_k0", "sur", arazi), ad)], "kit", 0, 0, ad + "_k1", grup="yol")
        G.setdefault("golge_sur", []).extend(ag(f"{a}31_{yan}", "g") for a in ("duvar", "kule"))
    # iki kule tek çizim (sokaktan ikisi hep birlikte görünür). Merkez kulelerin ortasına kaydığı için yakın kademe 18,6 → 15 ve 20 → 17 m: kuleye uzaklık aynı kalır
    # P6 astarı: taş eklerindeki 1–2 piksellik çatlaklardan arkadaki eski duvar görünüyordu (IST3DKAPSAM, kamera 5): yüzlerin 1 m arkasına koyu harç levhası.
    # Üst kulenin çiziminde: düğümün ortası 3,4 m alçalır, yakın kademesi o yüzden 17 → 14,7 m (kuleye uzaklık aynı kalır)
    ASTAR = [levha(2.95, 17.0, -0.3, 12.0, -3.46), levha(-17.0, -2.95, -0.3, 12.0, -3.46), levha(3.75, 17.0, 12.0, 19.45, -3.46), levha(-17.0, -3.75, 12.0, 19.45, -3.46), levha(-2.95, 2.95, 6.2, 12.0, -3.46)]
    def tavan(x0, x1, z0, z1, y):                                                      # aşağı bakan levha: eski damın altı yeni kule tepesinin silmesi altından 2 piksel görünüyordu (IST3DKAPSAM)
        a_ = levha(x0, x1, z0, z1, 0.0); P_ = a_["P"].copy(); a_["P"] = np.stack([P_[:, 0], np.full(len(P_), y), P_[:, 1]], 1).astype("<f4"); a_["N"] = np.tile(np.array([0, -1, 0], "<f4"), (len(P_), 1))
        T_ = a_["P"][a_["I"][0]]; R_ = levha(x0, x1, z0, z1, 0.0); K_ = R_["P"][R_["I"][0]]
        if (np.cross(T_[1] - T_[0], T_[2] - T_[0])[1] > 0) != (np.cross(K_[1] - K_[0], K_[2] - K_[0])[2] > 0):      # sarım, düşey levhanınkiyle aynı kural
            a_["I"] = a_["I"][:, ::-1].copy()
        return a_
    ASTAR += [tavan(3.40, 10.30, -3.45, 3.60, 19.09), tavan(-10.30, -3.40, -3.45, 3.60, 19.09)]
    for ad, P_, k0_ in (("alt", ("alt",), 15.0), ("ust", ("ust", "tepe"), 14.7)):
        kademeli(f"kule_{ad}", [yerinde(f"kule31_{yan}_{p}") for yan in ("sag", "sol") for p in P_], k0=k0_, grup="sur", ek=ASTAR if ad == "ust" else ())
    # duvar dibinin toprak lekesi (katman 18) kir 0,8 ile gölgede zifiri iniyordu: kir en çok 0,30, örtme en çok 0,55; akan iz (katman 7) kir 1 → 0,65.
    # (kamera 3'ün lacivert şeridi bundan değildi, ışıktandı: golgelendirici.py SEKME.) P2 kendi parçasında düşürünce bu satırlar boşa düşer
    for ad in [f"{a}31_{yan}_iz" for a in ("kule", "duvar") for yan in ("sag", "sol") if f"{a}31_{yan}_iz" in PARCA]:
        for k in ("k0", "k1"):
            q = ag(ad, k)
            kt = q["O"].astype(int) & 31
            q["C"] = q["C"].copy()
            for no, kir, ort in ((18, 76, 140), (7, 166, 255)):
                q["C"][kt == no, 2] = np.minimum(q["C"][kt == no, 2], kir)
                q["C"][kt == no, 3] = np.minimum(q["C"][kt == no, 3], ort)
    kademeli("sur_iz", [yerinde(a) for yan in ("sag", "sol") for a in (f"kule31_{yan}_iz", f"duvar31_{yan}_iz") if a in PARCA], "temas", k0=18.0, grup="sur")
    kademeli("sur_dip", [yerinde(f"duvar31_{yan}_dip") for yan in ("sag", "sol") if f"duvar31_{yan}_dip" in PARCA], k0=24.0, grup="yol")      # surdan dökülmüş kırık (P2 tur 36)
# ---------------------------------------------------------------- 2. kapı takımı (P3): 31o'da kanatlar açık durur
if "p3" not in EKSIK:
    AGIZ = []                                                                       # kapı ağzı: ön yüz + oda + iki kanat tek çizim; koridorun iki yarısı tek çizim
    for p in ("yuz", "oda", "koridor_on", "koridor_arka", "dis"):
        if p in ("yuz", "oda"):
            AGIZ.append(yerinde(f"kapi_romanos_{p}"))
        elif p == "koridor_on":
            kademeli("kapi_koridor", [yerinde("kapi_romanos_koridor_on"), yerinde("kapi_romanos_koridor_arka")], grup="kapi")
        elif p == "dis":
            dugum("kapi_dis_k1", dis_kapi("k1"), "kit", round(11.0 + yari_kosegen([ag("kapi_romanos_dis", "k1")]), 2), 2.0, None, grup="kapi")
            dugum("kapi_dis_k0", dis_kapi("k0"), "kit", 0, 0, "kapi_dis_k1", grup="kapi")
        G.setdefault("golge_kapi", []).append(ag(f"kapi_romanos_{p}", "g"))
    for y in ("sol", "sag"):
        o = yerinde(f"kapi_romanos_kanat_{y}", "acik")
        o["yer"] = [o["yer"][0] + (0.026 if y == "sag" else -0.026), *o["yer"][1:]]      # demir kuşak ve halka çarpışma kutusundan 1,9–2,6 cm taşıyordu (ist3d_yuz): kanat duvara 2,6 cm yanaşır (arkasında 8 cm boş)
        AGIZ.append(o)
        G["golge_kapi"].append(tasi(ag(o["ad"], "g"), o["yer"], o["donus_y"]))
    kademeli("kapi_agiz", AGIZ, grup="kapi")
# ---------------------------------------------------------------- 3. zemin ve eşya (P5): 10 m'lik dilimler
if "p5" not in EKSIK:
    Y, E = dizim("p5", "dizim_yol31.json"), dizim("p5", "dizim_esya31.json")
    E = [o for o in E if not o["ad"].startswith("esya_tozu_cuval")]                     # eski çuvalın üstüne biçilmiş toz kabuğu: yeni çuvalda (cuval.py) havada tül gibi kalıyordu
    ates_yeri.kur(Y, E, _ag, ag, serpinti.yuzey([ornek(o, "k0") for o in Y if o["ad"].startswith(("yol_etek", "yol_toprak", "yol_doseme", "yol_kenar", "yol_ara"))]))
    for c in [ornek(o, "k0") for o in E if o["ad"] in cuval.YUVA]:                          # zemine serili tozdaki eski temas halkası yeni çevreye göre
        for o in Y:
            for k in ("k0", "k1") if o["ad"].startswith(("yol_golge31_", "yol_toz31_")) else ():
                a_ = ag(o["ad"], k)
                if a_ is not None:
                    _ag[o["ad"], k] = cuval.yer_golgesi(a_, tasi(a_, o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)))["P"], c)
    mal = lambda o: PARCA[o["ad"]].get("malzeme", "kit")
    # koridorun duvar dibindeki toprağın üstünde sıvadan dökülmüş taş ve kırık (yığın tanınsın; P5'in kendi parçaları)
    zar = np.random.default_rng(1453)
    for isr in (1, -1):
        for i in range(16):
            q = np.array([[isr * (2.45 - 1.25 * zar.random() ** 1.6), 6.1 + 3.1 * zar.random()]])
            h = float(yigin_kot(q, isr)[0])
            if h > 0.03:
                E.append({"ad": f"esya_tas_{'abfdabcb'[i % 8]}", "yer": [float(q[0, 0]), h - 0.012, float(q[0, 1])], "donus_y": float(zar.random() * 360), "olcek": [1, 1, 1], "ton": float(.35 + .4 * zar.random())})
    kucuk = lambda o: o["ad"].startswith(("esya_ot_", "esya_cali_", "esya_tas_a", "esya_tas_b", "esya_tas_c", "esya_temas_ot_", "esya_temas_tas_"))   # ot ve çakıl: ayrı, kısa kademe
    def merkez(o):
        P = tasi(ag(o["ad"], "k0"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)))["P"]
        return (P.min(0) + P.max(0)) / 2
    DIL = [("kapi", -3.9, 16.5), ("a", -14.0, -3.9), ("b", -24.0, -14.0), ("c", -40.0, -24.0)]
    dugum("mesale_ev", [ornek(o, "k0") for o in mesale.kur(PARCA, _ag)], "kit", grup="yol")
    E += odun.kur(PARCA, _ag, ag)                                                     # ateşin yakıtı: yanık odun, köz, kurum (odun.py)
    M = {id(o): merkez(o) for o in Y + E}
    etek_ = [o for o in Y if o["ad"] == "yol_etek31"]
    KUSAK, TABAN, YAKIN = [], [], []                                                            # TABAN: hep görünen az üçgenli yer parçaları, tek çizim
    if etek_:
        e0, kusak = sev(ornek(etek_[0], "k0"))
        TABAN.append(e0)
        KUSAK.append(kusak)
    # kapı eşiğinin iki yanındaki 1–2 cm'lik aralıktan boşluk görünüyordu (kamera 6): altına toprak
    TABAN += [ornek({"ad": "yol_toprak25_b", "yer": [-2.5, -0.047, z], "donus_y": 0, "olcek": [1, 1, 0.32], "ton": .5}, "k1") for z in (-3.80, 0.95)] + [yigin(1), yigin(-1)]
    # P6 tabanı: evlerin altı, arkası ve sur dibi ile kaldırım arasındaki açık yer (eski döşeme levhasının yeri). P5'in toprak karosu, 2 cm aşağıda (gerçek bölümde arazi −0,03'te)
    for y, isr in (("sag", 1), ("sol", -1)):
        T = [{"ad": f"yol_toprak25_{'abc'[(i * 2 + k + (isr > 0)) % 3]}", "yer": [4.40 + 5 * i if isr > 0 else -9.40 - 5 * i, -0.020 - 0.001 * ((i + k) % 2), -4.86 - 2.5 * k], "donus_y": 0, "olcek": [1.004, 1, 1.008], "ton": .5} for i in range(2) for k in range(12)]
        for o in T:                                                                    # karonun çukuru arazinin (−0,03) altına inmesin
            for k_ in ("k0", "k1"):
                a_ = ag(o["ad"], k_)
                if a_ is not None and not a_.get("duz"):
                    a_["P"] = a_["P"].copy()
                    a_["P"][:, 1] = np.maximum(a_["P"][:, 1], -0.004)
                    a_["duz"] = True
        YAKIN += [o for o in T if o["yer"][2] > -12 and abs(o["yer"][0] + 2.5) < 8]
        TABAN += [ornek(o, "k1") for o in T if not (o["yer"][2] > -12 and abs(o["yer"][0] + 2.5) < 8)]
        z = np.arange(-34.85, -4.0, 1.25)                                               # karoların evlerin arkasındaki dış kenarı (x ±14,4)
        U = np.stack([np.full(len(z), 14.4 * isr), np.full(len(z), -0.020), z], 1)
        k = ornek(T[0], "k1")
        s_, ku = etek(U, np.tile([float(isr), 0, 0], (len(z), 1)), [(i, i + 1) for i in range(len(z) - 1)], np.tile([0, 1.0, 0], (len(z), 1)), np.repeat(k["C"][:1], len(z), 0), np.repeat(k["O"][:1], len(z), 0))
        TABAN.append(s_)
        KUSAK.append(ku)
    # karo aralarından alttaki arazi (evlerin altı, 5 piksel) ve kapı ile koridorun altındaki eski ağ (2 piksel) görünüyordu (IST3DKAPSAM): altlarına toprak
    k = ornek({"ad": "yol_toprak25_a", "yer": [0, 0, 0], "donus_y": 0, "olcek": [1, 1, 1], "ton": .5}, "k1")
    def yer_levha(x0, x1, z0, z1, y, d=2.5):
        X, Z = np.meshgrid(np.linspace(x0, x1, int((x1 - x0) / d) + 2), np.linspace(z0, z1, int((z1 - z0) / d) + 2), indexing="ij")
        P = np.stack([X.ravel(), np.full(X.size, y), Z.ravel()], 1).astype("<f4")
        i = np.arange(X.size).reshape(X.shape)
        a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
        I = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, e], 1)])
        if (np.cross(P[I[0][2]] - P[I[0][0]], P[I[0][1]] - P[I[0][0]])[1] > 0) != (np.cross(k["P"][k["I"][0][2]] - k["P"][k["I"][0][0]], k["P"][k["I"][0][1]] - k["P"][k["I"][0][0]])[1] > 0):
            I = I[:, ::-1]                                                              # karonun yüz yönüyle aynı
        return {"P": P, "N": np.tile(np.array([0, 1, 0], "<f4"), (len(P), 1)), "UV": P[:, [0, 2]] / 2, "UV2": None, "C": np.repeat(np.median(k["C"], 0)[None].astype(k["C"].dtype), len(P), 0),
                "O": np.full(len(P), np.median(k["O"]), "<f4"), "I": I.astype("<i4")}
    TABAN += [yer_levha(4.45, 14.35, -34.7, -3.9, -0.0268), yer_levha(-14.35, -4.45, -34.7, -3.9, -0.0268), yer_levha(-3.6, 3.6, -3.95, 18.5, -0.06),
              yer_levha(3.3, 4.5, -34.7, -3.9, -0.10), yer_levha(-4.5, -3.3, -34.7, -3.9, -0.10)]      # kaldırımla ev dibi arasındaki ince yarıktan arazi görünüyordu (kapsam, kamera 2)
    # Hep görünen az üçgenli yer (evlerin altı, sur dibi eteği, toprak kuşağı) ayrı çizim tutmaz: ortası hangi dilime düşüyorsa onun ağına girer.
    # Ot ve çakıl da dilimin kendi ağında (yakın kademe ikisinde 15 m). GOZ_ISIK_K5 madde 3: kamera 5 ve 8'in fazla çizimi
    TABAN_, KUSAK_ = birlestir(TABAN), birlestir(KUSAK)
    # boş kalan köşelere hazır döküntü, taş ve ot (serpinti.py)
    yer_ = serpinti.yuzey([ornek(o, "k0") for o in Y + E + YAKIN if o["ad"].startswith(("yol_etek", "yol_toprak", "yol_doseme", "yol_kenar", "yol_ara"))] + TABAN)
    for o, m_ in serpinti.yerlestir(PARCA, _ag, ag, tasi, yer_, lambda ad: PARCA[ad].get("malzeme", "kit")) + moloz.kur(PARCA, _ag, yer_):
        E.append(o); M[id(o)] = m_
    SINIR = {"kapi": (-3.9, 1e9), "c": (-1e9, -24.0)}
    for ad, z0, z1 in DIL:
        S = [o for o in Y + E if o not in etek_ and z0 <= M[id(o)][2] < z1 and abs(M[id(o)][0]) <= 12]
        for m in ("kit", "temas", "kumas"):
            if m == "kumas":                                                            # yerdeki bezler tek çizim (b dilimi)
                if ad != "b":
                    continue
                S = [o for o in Y + E if o not in etek_ and abs(M[id(o)][0]) <= 12]
            zz = SINIR.get(ad, (z0, z1)) if m == "kit" else {"a": (z0, 1e9), "b": (z0, z1), "c": (-1e9, z1), "kapi": (0, 0)}[ad]      # kuşağın kapı yanına düşen 48 üçgeni a dilimine
            ek = [dilimle({"kit": TABAN_, "temas": KUSAK_}[m], *zz)] if m != "kumas" else []
            if m == "temas":                                                              # ot ve çakılın yer gölgesi tek kademeli, az üçgenli
                ek += [ornek(o, "k0") for o in S if mal(o) == m and kucuk(o)]
                ek += degme.kur(yer_, z0, z1)                                             # sokaktaki kişilerin ayak altı
                if ad == "a":                                                             # sur dibi eteğinin otu da bu dilimin yanında
                    ek += [ornek(o, "k0") for o in Y + E if o not in etek_ and mal(o) == m and 12 <= abs(M[id(o)][0]) < 31]
            kademeli(f"yol_{ad}_{m}", [o for o in S if mal(o) == m and not (kucuk(o) and m == "temas")] + (YAKIN if (ad, m) == ("a", "kit") else []), m, k0=9.5 if m == "temas" else 15.0, grup="yol", ek=ek)
    for i, (x0, x1) in enumerate(((-31, -12), (12, 31))):      # sur dibi: sokağın dışındaki etek otu
        S = [o for o in Y + E if o not in etek_ and x0 <= M[id(o)][0] < x1]
        kademeli(f"ot_etek{i + 1}_kit", [o for o in S if mal(o) == "kit"], "kit", k0=12.0, grup="yol")
    G.setdefault("golge_yol", []).extend(tasi(ag(o["ad"], "g"), o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1))) for o in E if "g" in PARCA[o["ad"]]["kademe"])
# ---------------------------------------------------------------- 4. evler (P4)
EV = ["ev31_01", "ev31_02", "ev31_03", "ev31_09", "ev31_10", "ev31_11", "ev31_12"]
yer_tutucu = []
OD = {o["ad"]: o for o in dizim("p4", "dizim_ev31.json")}
def ev_boya(a, no=0):
    """P4 evinin köşe rengine iki ayar (ağ aynı): (1) dökülen sıvanın kırık kalınlığı (katman 12, yüzü cepheye dik) taze kireçtir: kir ≤ 0,16, ton yukarı; kir 0,45–0,66 iken
    ağız kahverengi muşamba kıvrımı gibi okunuyordu (kamera 4). (2) Kapıdan ve pencereden görünen oda (göğü ve yeri az gören iç sıva) yanık evin içidir: ışığı × 0,6, kir ≥ 0,35;
    dışarıyla aynı aydınlıkta temiz fon gibi duruyordu. P4 kendi parçasında düzeltince bu adım boşa düşer."""
    C, k = a["C"].copy(), a["O"].astype(int) & 31
    q = (k == 12) & (np.abs(a["N"][:, 0]) < .55) & (not ev_ince.yeni(a))
    C[q, 2] = np.minimum(C[q, 2], 40)
    C[q, 3] = np.maximum(C[q, 3], 165)
    ic = np.isin(k, (10, 11, 12, 13)) & (np.abs(a["P"][:, 0]) > 4.85) & (a["P"][:, 1] < 6.2) & (C[:, 0].astype(int) + C[:, 1] < 165)
    C[ic, :2] = (C[ic, :2] * .6).astype(np.uint8)
    C[ic, 2] = np.maximum(C[ic, 2], 90)
    # (3) alta bakan yüz (denizlik, söve, kemer karnı, kiriş altı): yerden seken ışıkla üst yüz kadar aydınlıktı, denizlik duvardan kopuk asılı çubuk okunuyordu (ara 9, kamera 7)
    alt = np.isin(k, (0, 1, 2, 5, 6, 14, 15)) & (a["N"][:, 1] < -.6)
    C[alt, :2] = (C[alt, :2] * .42).astype(np.uint8)
    C[alt, 2] = np.maximum(C[alt, 2], 95)
    # (4) pencerenin 20 cm arkasını kapatan düz sıva levhası (ev 3, kamera 5): karanlık oda olarak okunsun
    lev = np.isin(k, (10, 11)) & (((a["O"].astype(int) >> 5) & 127) == 18) & (np.abs(np.abs(a["P"][:, 0]) - 4.697) < .02) & (np.abs(a["N"][:, 0]) > .9)
    C[lev, :2] = 9; C[lev, 2] = 250; C[lev, 3] = 10
    a["O"] = np.where(lev, 16., a["O"]).astype(a["O"].dtype)                             # yanık katman: güneş vursa da kara
    # (5) kapı eşiği: alt yüzü toprağın 1–5 cm üstünde kalan taş (katman 8) yere gömülür; altından ışık sızıyordu (ara 9, kamera 6)
    P = a["P"].copy(); w = ev_ince.bag(P); c = ev_ince.parca(a, w); es = (k == 8)
    for j in np.unique(c[es & (P[:, 1] < .06)]):
        q = es & (c == j); yb = P[q, 1].min()
        if .004 < yb < .06:
            P[q & (P[:, 1] < yb + .03), 1] -= .09
    # (6) kapı kalası: aralıktaki 1–1,5 cm'lik siyah şerit tahtayı çizilmiş gösteriyordu; kalas iki yana 4 mm genişler (ara 10, kamera 6)
    for j in np.unique(c[(k == 14) & (P[:, 1] < 2.6)]):
        q = c == j; e = np.ptp(P[q], 0); yn = 2 if e[2] > e[0] else 0
        if e[1] > 1.2 and .10 < e[yn] < .30 and e.min() < .06:
            o = P[q, yn].mean(); P[q, yn] = o + (P[q, yn] - o) * (1 + .009 / e[yn])
    # (7) aynı döküntü biçimi bütün evlerde yineleniyordu: ikinci evin sıva dokusu aynalı, ikisi de kaydırılmış
    U = a["UV"].copy(); sv = np.isin(k, (10, 11, 12)); ks = .37 * (1 + no) + .13 * (P[:, 0].mean() > 0)
    U[sv, 0] = (U[sv, 0] * (-1 if no else 1) + ks).astype(U.dtype); U[sv, 1] = (U[sv, 1] + .5 * ks).astype(U.dtype)
    return {**a, "C": C, "P": P, "UV": U}


CIFT = [("ev31_01", "ev31_02"), ("ev31_03",), ("ev31_09", "ev31_10"), ("ev31_11", "ev31_12")]      # aynı yanda bitişik iki ev tek çizim; kademe uzaklığı çiftin ortasından
for c in CIFT:
    EKSIK += [e for e in c if e not in PARCA or e not in OD]
    c = [e for e in c if e in PARCA and e in OD]
    if not c:
        continue
    ad = "_".join([c[0]] + [e[-2:] for e in c[1:]])
    var = lambda k: all(ag(e, k) is not None for e in c)
    for e in c:                                                                       # ağırlıklı normal, ufalanan sıva ağzı, aşınmış köşe (ev_ince.py)
        for k in ("k0", "k1"):
            if ag(e, k) is not None:
                _ag[e, k] = ev_ince.ince(ag(e, k), k == "k0")
    if var("k2"):
        dugum(ad + "_k2", [ev_ince.egrilt(ornek(OD[e], "k2"), 0) for e in c], "kit", 110.0, 4.0, None, grup="ev")
    if var("k1"):
        dugum(ad + "_k1", [ev_ince.egrilt(ev_boya(ornek(OD[e], "k1"), i_), 2.4) for i_, e in enumerate(c)], "kit", 25.0, 2.0, ad + "_k2" if var("k2") else None, grup="ev")
    dugum(ad + "_k0", [ev_ince.egrilt(ev_ince.mentese(ev_boya(ornek(OD[e], "k0"), i_))) for i_, e in enumerate(c)], "kit", 0, 0, ad + "_k1" if var("k1") else None, grup="ev")
    for e in c:
        if ag(e, "g") is not None:
            G.setdefault("golge_ev", []).append(ev_ince.egrilt(tasi(ag(e, "g"), OD[e]["yer"], OD[e].get("donus_y", 0), OD[e].get("olcek", (1, 1, 1))), 2.4))
SANCAK = [o for ad, o in OD.items() if ad not in EV] if "p4" not in EKSIK else []
SANCAK = [o for o in dizim("p4", "dizim_ev31.json") if o["ad"] not in EV] if SANCAK else []
def sancak_ag(o, no):
    """ev sancağı: P4'ün eski kalıbıysa bezi aşağı sarkıtılır (sancak.py), değilse olduğu gibi. Dönen: (ağ, yerel hâli)"""
    a, q = ag(o["ad"], "k0"), PARCA[o["ad"]]
    if sancak.tanir(q["dizin"] + "/" + q["kademe"]["k0"]["dosya"]):
        a = sancak.sark(a, no, -np.sign(np.sin(np.radians(o.get("donus_y", 0)))))        # rüzgâr −x: dumanla bir
    elif q.get("malzeme") == "kumas" and np.sin(np.radians(o.get("donus_y", 0))) > .5:
        a = sancak.ayna(a)
    return tasi(a, o["yer"], o.get("donus_y", 0), o.get("olcek", (1, 1, 1)), o.get("ton", .5))


for m in ("kumas", "kit", "temas"):
    L_ = [o for o in SANCAK if PARCA[o["ad"]].get("malzeme", "kit") == m]
    if m == "kumas" and "p2" not in EKSIK and all(len(ornek(o, "k0")["I"]) == len(ornek(o, "k1")["I"]) for o in L_):      # kule sancakları da aynı çizimde (22 m yukarıda: sokaktan hep k1'di)
        BEZ = [sancak_ag(o, i) for i, o in enumerate(L_)]
        G.setdefault("golge_ev", []).extend(sancak.govde(b_) for b_ in BEZ)                 # sancağın da gölgesi düşer
        dugum("ev_sancak_kumas", BEZ + [ornek(yerinde(f"kule31_{yan}_sancak"), "k1") for yan in ("sag", "sol")], m, grup="ev")
        continue
    if m == "kumas" and "p2" not in EKSIK:
        kademeli("kule_sancak", [yerinde(f"kule31_{yan}_sancak") for yan in ("sag", "sol")], "kumas", grup="sur")
    kademeli(f"ev_sancak_{m}", L_, m, k0=25.0, grup="ev")
VARIS = varis.kur(KOK)
if VARIS:
    dugum("dis_varis_kit", VARIS, "kit", grup="dis")                                   # kemerin ucu: yol, ağaç, çadır (varis.py)
OLC = {"ev31_%02d" % q["no"]: q for q in json.load(open(f"{KOK}/p1/devir/ist3d/ortak/olcu_31o.json"))["evler"]}
if YT:
    for ad in [e for e in EV if e in EKSIK and os.path.exists(f"{YT}/{e}_k0.i3d")]:
        q = OLC[ad]                                                                  # evin +z yüzü sokağa bakar, gövde ortası |x| 7,5 (P4 yanik.py `yerel`)
        yer, don = (7.5 * q["yan"], 0, q["z_orta"]), -90.0 * q["yan"]
        dugum(ad + "_k0", [tasi(oku(f"{YT}/{ad}_k0.i3d"), yer, don)], "kit", grup="ev")
        G.setdefault("golge_ev", []).append(tasi(oku(f"{YT}/{ad}_g.i3d"), yer, don))
        yer_tutucu.append(ad)
        EKSIK.remove(ad)
for p_, d_ in PAKET.items():                                                       # paket teslimini kendi "ara" diye işaretlediyse yayın onu kurmaz (--ist3d-ara kurar)
    y_ = f"{d_}/liste.json"
    if os.path.exists(y_):
        j_ = json.load(open(y_))
        yer_tutucu += [q["ad"] for q in (j_.get("parca") or []) if q.get("yer_tutucu") and q["ad"] in PARCA and any(a == q["ad"] for a, _ in _ag)]
GOLGE = []
for ad, L in G.items():
    GOLGE += L
import golge_kapat
# akşam güneşi (yaw −95) yanık evin (ev31_02) iki penceresinden ve açık arkasından geçip karşı evde yuvarlak lekeler bırakıyordu (7_kuleler_aksam): evin içine yalnız gölgede duran perde
p_ = np.array([[-7.4, 3.9, -21.2], [-7.4, 6.3, -21.2], [-7.4, 6.3, -13.9], [-7.4, 3.9, -13.9]], "<f4")
GOLGE.append({"P": p_, "N": np.tile(np.float32([1, 0, 0]), (4, 1)), "UV": np.zeros((4, 2), "<f4"), "UV2": None, "C": np.zeros((4, 4), "u1"), "O": np.zeros(4, GOLGE[0]["O"].dtype), "I": np.array([[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]], GOLGE[0]["I"].dtype)})
g_ = birlestir(GOLGE); p_, i_ = golge_kapat.kapat(g_["P"], g_["I"], [(-46, 130), (-9, -95), (-38, -150)])      # ist3d_gun.gd: gunduz_duman, aksam, gece
GOLGE.append({"P": p_, "N": np.tile(np.float32([0, 1, 0]), (len(p_), 1)), "UV": np.zeros((len(p_), 2), "<f4"), "UV2": None, "C": np.zeros((len(p_), 4), "u1"), "O": np.zeros(len(p_), g_["O"].dtype), "I": i_})
dugum("golge", GOLGE, "golge", golge=True, grup="golge")                              # gölge gövdeleri tek çizim (gölge haritasının her diliminde bir)
# yürünen yüzün sınaması için yalnız zemin parçaları (moloz, ot, taş, sahte gölge olmadan): tests/_ist/ist3d_zemin.res
if "p5" not in EKSIK:
    Z = [o for o in Y if mal(o) == "kit" and o["ad"].startswith(("yol_doseme", "yol_kenar", "yol_ara"))]
    yaz(f"{ARA}/_zemin.i3d", birlestir([ornek(o, "k0") for o in Z] + (dis_kapi("k0") if "p3" not in EKSIK else []) + [yigin(1), yigin(-1)]), ad="_zemin")
ev_plan = {k: [q["yan"], q["z_orta"], q["uzunluk"], q["h"], q["durum"]] for k, q in OLC.items()}
plan = {"bolge": "cadde", "cerceve": "31o", "plan": {k: v for k, v in ev_plan.items() if k in EV}, "eksik": EKSIK, "yer_tutucu": yer_tutucu, "dugum": DUGUM, "kaynak": KAYNAK}
json.dump(plan, open(f"{ARA}/plan.json", "w"), ensure_ascii=False, indent=1)
kul = {a for a, k in _ag}
print("KULLANILMAYAN parça:", sorted(a for a in PARCA if a not in kul) or "yok")
t = lambda f: sum(d["ucgen"] for d in DUGUM if f(d))
print("BOLGE cadde dugum=%d k0=%d k1=%d k2=%d golge=%d eksik=%s yer_tutucu=%s" % (len(DUGUM), t(lambda d: d["ad"].endswith("_k0")), t(lambda d: d["ad"].endswith("_k1")), t(lambda d: d["ad"].endswith("_k2")), t(lambda d: d["golge"]), EKSIK, yer_tutucu))

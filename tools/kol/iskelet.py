#!/usr/bin/env python3
"""iskelet.py [ad ...] — G28b: kol modeline parmak iskeleti (numpy; KARARLARIM 1).

Adımlar (hepsi ağdan ölçülür; olc.py çerçeveyi verir):
  1. Çerçeve: PCA ana ekseni, el ucu, avuç normali, sağ/sol (sol çıkan aynalanır). Birleşme ağacı (dirsek ağzından
     jeodezik uzaklığın üst-düzey kümeleri): her parmak bir yaprak, ölüm köşesi parmak arası ağ.
  2. Başparmak: ağı en derinde (bileğe en yakın) olan yaprak. Öteki yapraklar yanal sıraya göre işaret, orta, yüzük,
     serçe (fazlası: altıncı parmak, serçeyi izler).
  3. Parmak ekseni: uçtan jeodezik halkaların ağırlık merkezleri. Eklemler: halka eninin (kesit) yerel en küçükleri
     (DIP, PIP pencerelerinde); MCP: parmak ekseninin uzantısında el sırtı yüksekliğinin enbüyüğü (boğum tümseği).
     Ölçüm tutmazsa (belirgin daralma yok) oransal yedek, raporda işaretlenir.
  4. Bilek: manşet ağzı (kesit yarıçapının sıçradığı yer) ile boğum hizası arasındaki en dar deri kesiti.
  5. Ölçek: boğum hizasında avuç eni (başparmak hariç) = HandRig.PALM_W; bilek orijinde.
  6. Ağırlık: kumaş (doku rengi kümesi) → Kol; parmak köşeleri yalnız kendi parmak kemikleri + avuç (komşu parmak = 0);
     avuçta boğum yakını iki komşu parmağın kök kemiği arasında yanal karışım; bilek geçişi ±1,2 cm.
  7. Dirsek uzantısı (KARARLARIM 3): kesik dirsek ucundan devam eden kol borusu, dokusu kolun son bandından (aynalı
     tekrar), Kol kemiğine bağlı.
  8. Yaz: assets/models/g/kol/iskeletli/<ad>.glb (iskelet + deri, doku aynı) ve ölçü json'u.
"""
import os, sys, json, io
import numpy as np
from scipy.sparse.csgraph import dijkstra, connected_components

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import KOK, KOLLAR, yukle, doku, ekle, yaz, oku  # noqa: E402
from olc import olc, birlesme_agaci, grafik, PALM_W  # noqa: E402

CIKTI = os.path.join(KOK, "assets", "models", "g", "kol", "iskeletli")
PARMAK_AD = ["Isaret", "Orta", "Yuzuk", "Serce", "Altinci"]
UZANTI = 0.30            # dirsek ucundan devam eden boru (m)


def egri_min(d, w, lo, hi):
    """d'ye göre w profilinin [lo, hi] penceresindeki en belirgin yerel en küçüğü. Döner (konum, belirginlik)."""
    s = (d >= lo) & (d <= hi)
    if s.sum() < 3:
        return None, 0.0
    ds, ws = d[s], w[s]
    k = int(np.argmin(ws))
    # belirginlik: pencerenin iki yanındaki enbüyüklere göre derinlik (en küçüğünün oranı)
    sol = ws[:k + 1].max(); sag = ws[k:].max()
    bel = (min(sol, sag) - ws[k]) / max(ws[k], 1e-9)
    if k == 0 or k == len(ws) - 1:
        bel = 0.0
    return float(ds[k]), float(bel)


def duzgun(x, n=2):
    for _ in range(n):
        x = np.convolve(np.r_[x[0], x, x[-1]], [0.25, 0.5, 0.25], "valid")
    return x


def kisa_yay(a, b):
    """a birim vektörünü b'ye çeviren en kısa dönüş (3x3)."""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b)
    v = np.cross(a, b); c = float(a @ b)
    if c < -0.9999:
        return -np.eye(3)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def euler_yxz(deg):
    """Godot rotation_degrees (YXZ sırası) → 3x3."""
    x, y, z = np.radians(deg)
    Rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Ry @ Rx @ Rz


def kumas_maskesi(o, tex):
    """Köşe başına deri mi kumaş mı: parmak uçları (kesin deri) ve dirsek yarısı (kesin kumaş) renk kümelerine en yakın."""
    m = o["m"]; kid = o["kid"]
    a = np.asarray(tex).astype(np.float64) / 255.0
    uv = m["UV"]
    x = np.clip((uv[:, 0] % 1.0) * a.shape[1], 0, a.shape[1] - 1).astype(int)
    y = np.clip((uv[:, 1] % 1.0) * a.shape[0], 0, a.shape[0] - 1).astype(int)
    renk_t = a[y, x]                                      # tam köşe dizisi
    ns = kid.max() + 1
    renk = np.zeros((ns, 3)); say = np.zeros(ns)
    np.add.at(renk, kid, renk_t); np.add.at(say, kid, 1)
    renk /= np.maximum(say, 1)[:, None]
    return renk


def kmeans(X, k, it=20, tohum=0):
    rng = np.random.default_rng(tohum)
    C = X[rng.choice(len(X), k, replace=False)]
    for _ in range(it):
        lab = ((X[:, None, :] - C[None]) ** 2).sum(2).argmin(1)
        for i in range(k):
            if (lab == i).any():
                C[i] = X[lab == i].mean(0)
    return C


def kur(ad, ciz_yol=None):
    o = olc(ad)
    Q = o["Q"].copy(); G = o["G"]; dg = o["dg"]; kid = o["kid"]; Iw = o["Iw"]
    if not o["sag"]:
        Iw = Iw[:, ::-1]
    n = len(Q)
    # ---- 1-2. parmak yaprakları
    agac = birlesme_agaci(G, dg)
    L = dg.max()
    yap = [x for x in agac if x[2] > 0.035 * L]
    z = Q[:, 2]
    yap = [x for x in yap if z[x[0]] < z.min() + 0.3 * (z.max() - z.min())]
    olumlu = [x for x in yap if np.isfinite(x[2])]
    # başparmak: ağı (ölüm köşesi) en derinde (z en büyük)
    bp = max(olumlu, key=lambda x: z[x[1]])
    dort = [x for x in yap if x is not bp]
    # sağ/sol (gerçek başparmakla): başparmak ucu öteki uçların +X yanındaysa sol el → aynala
    sag = bool(o["sag"])
    if Q[bp[0], 0] > np.mean([Q[x[0], 0] for x in dort]):
        Q[:, 0] = -Q[:, 0]
        Iw = Iw[:, ::-1]
        sag = not sag
    dort.sort(key=lambda x: Q[x[0], 0])        # −X'ten +X'e: işaret, orta, yüzük, serçe (+ altıncı)
    if len(dort) < 4:
        raise SystemExit(f"{ad}: {len(dort)} parmak bulundu")
    # ---- parmak bölgeleri (ölüm düzeyinin üstündeki bağlı küme)
    def bolge(uc, esik):
        s = dg > esik
        sub = G[s][:, s]
        nc, lab = connected_components(sub, directed=False)
        idx = np.where(s)[0]
        k = lab[np.searchsorted(idx, uc)]
        return idx[lab == k]
    webler = [dg[x[1]] for x in dort if np.isfinite(x[2])]
    parmaklar = []
    for x in dort:
        esik = dg[x[1]] if np.isfinite(x[2]) else max(webler)
        parmaklar.append(dict(uc=int(x[0]), web=int(x[1]) if np.isfinite(x[2]) else None, esik=esik, kume=bolge(int(x[0]), esik)))
    bpd = dict(uc=int(bp[0]), web=int(bp[1]), esik=dg[bp[1]], kume=bolge(int(bp[0]), dg[bp[1]]))
    # ---- 3. parmak ekseni ve eklemler (birim uzayda; ölçek sonra)
    def eksen(p, adim=0.004):
        dt = dijkstra(G, indices=p["uc"], limit=0.6 * L)
        k = p["kume"]
        d = dt[k]; Lf = d.max()
        bins = np.arange(0, Lf + adim, adim)
        mer, gen, dd = [], [], []
        for a_, b_ in zip(bins[:-1], bins[1:]):
            s = k[(d >= a_) & (d < b_)]
            if len(s) < 4:
                continue
            c = Q[s].mean(0)
            mer.append(c); dd.append((a_ + b_) / 2)
            gen.append(np.linalg.norm(Q[s] - c, axis=1).mean())
        return np.array(dd), np.array(mer), duzgun(np.array(gen)), Lf, dt
    olcu = {}
    for i, p in enumerate(parmaklar):
        dd, mer, gen, Lf, dt = eksen(p)
        p.update(dd=dd, mer=mer, gen=gen, Lf=Lf, dt=dt)
        dip, b1 = egri_min(dd, gen, 0.15 * Lf, 0.42 * Lf)
        pip, b2 = egri_min(dd, gen, 0.45 * Lf, 0.85 * Lf)
        yontem = []
        if dip is None or b1 < 0.01:
            dip = 0.29 * Lf; yontem.append("DIP oran")
        if pip is None or b2 < 0.01:
            pip = 0.64 * Lf; yontem.append("PIP oran")
        p.update(dip_d=dip, pip_d=pip, bel=(b1, b2), yontem=yontem)
    # başparmak ekseni
    dd, mer, gen, Lf, dt = eksen(bpd)
    bpd.update(dd=dd, mer=mer, gen=gen, Lf=Lf, dt=dt)
    ip, b1 = egri_min(dd, gen, 0.22 * Lf, 0.55 * Lf)
    bpd["yontem"] = []
    if ip is None or b1 < 0.01:
        ip = 0.38 * Lf; bpd["yontem"].append("IP oran")
    bpd.update(ip_d=ip, bel=(b1,))

    def noktada(p, d):
        k = np.searchsorted(p["dd"], d)
        k = int(np.clip(k, 1, len(p["dd"]) - 1))
        t = (d - p["dd"][k - 1]) / max(p["dd"][k] - p["dd"][k - 1], 1e-9)
        return p["mer"][k - 1] * (1 - t) + p["mer"][k] * t

    # parmak doğrultusu (uçtan köke): halka merkezlerine doğru uydur (0,25..1 Lf)
    def dogru(p):
        s = (p["dd"] > 0.25 * p["Lf"])
        M = p["mer"][s]
        c = M.mean(0)
        u = np.linalg.svd(M - c)[2][0]
        if u @ (p["mer"][-1] - p["mer"][0]) < 0:
            u = -u
        return c, u                          # u: uçtan köke
    # MCP: el sırtındaki boğum tümseği bu ağlarda gürültüden ayrılmıyor (tools/kol ölçüm notu). Yanal yer ölçülür: parmak
    # arası ağlar (ölüm köşeleri) arasının ortası; uçtakiler bir aralık yarısı dışarıda. Derinlik: ölçülen serbest boy
    # (uç → ağ, Lf) ve falanks oranı P1:P2:P3 = 1:0,63:0,45 (ağ, P1'in %40'ı avuçta kalır): Lf = 1,68·P1.
    webx = sorted(Q[p["web"], 0] for p in parmaklar if p["web"] is not None)
    if len(webx) != len(parmaklar) - 1:
        raise SystemExit(f"{ad}: ağ sayısı {len(webx)}")
    ara = (webx[-1] - webx[0]) / max(len(webx) - 1, 1)
    sinir = [webx[0] - ara] + list(webx) + [webx[-1] + ara]
    P1_ort = np.mean([p["Lf"] for p in parmaklar[:4]]) / 1.68        # boğum yayı ağ yayını izler: ortak ağ gerisi
    for i, p in enumerate(parmaklar):
        c, u = dogru(p)
        P1 = p["Lf"] / 1.68
        if "PIP oran" in p["yontem"]:
            p["pip_d"] = p["Lf"] - 0.6 * P1
        if "DIP oran" in p["yontem"]:
            p["dip_d"] = 0.45 * P1
        uc_ = Q[p["uc"]]
        web_p = uc_ + u * (u @ (noktada(p, p["Lf"]) - uc_))       # ağ hizasında eksen noktası
        q = web_p + u * (0.4 * P1_ort)
        q[0] = 0.5 * (sinir[i] + sinir[i + 1])
        r_ = Q - q
        sec = (np.abs(r_[:, 2]) < 0.006) & (np.abs(r_[:, 0]) < 0.4 * ara)
        y = 0.5 * (Q[sec, 1].max() + Q[sec, 1].min()) if sec.sum() > 3 else q[1]
        mcp = np.array([q[0], y, q[2]])
        pip = noktada(p, p["pip_d"]); dip = noktada(p, p["dip_d"])
        p["yontem"].append("MCP: x ağ ortası, z oran")
        p.update(J=[mcp, pip, dip, Q[p["uc"]]], P1=P1)
    # MCP'ler ortak eksende (ortalama y, z): kıvrım eksenleri paralel ve eş merkezli olunca parmak arası ağ köşesindeki
    # iki kök kemiği karışımı aynı noktaya düşer (doğrusal deri karışımının ağda yırtılma yapmaması için; anatomideki
    # boğum yayı ~5 mm, görünmez)
    my = np.mean([p["J"][0][1] for p in parmaklar]); mzz = np.mean([p["J"][0][2] for p in parmaklar])
    for p in parmaklar:
        p["J"][0] = np.array([p["J"][0][0], my, mzz])
    # başparmak: MCP = ağ hizası, CMC = eksen uzantısında bileğe en yakın nokta (bilek bulununca)
    c, u = dogru(bpd)
    bpd["u"] = u
    bpd["mcp"] = noktada(bpd, bpd["Lf"])
    bpd["ip"] = noktada(bpd, bpd["ip_d"])
    # ---- 4. bilek: kesit profili (z boyunca)
    tex = doku(o["m"])
    renk = kumas_maskesi(o, tex)
    tum_parmak = np.unique(np.concatenate([p["kume"] for p in parmaklar] + [bpd["kume"]]))
    deri_ref = kmeans(renk[tum_parmak], 3)
    zr = z.max() - z.min()
    dirsek = np.where(z > z.max() - 0.35 * zr)[0]
    kumas_ref = kmeans(renk[dirsek], 5, tohum=1)
    # kumaş merkezlerinden deriye çok yakın olanı ele (dirsek yarısında deri yok)
    dd_ = ((renk[:, None, :] - np.vstack([deri_ref, kumas_ref])[None]) ** 2).sum(2)
    deri = dd_.argmin(1) < 3
    # avuç bölgesinde parmak kümeleri kesin deri; kumaş yalnız boğumların bilek tarafında olabilir
    knuck_z = np.mean([p["J"][0][2] for p in parmaklar])
    deri[tum_parmak] = True
    deri[z < knuck_z] = True
    # bağlı küçük kumaş adacıklarını (deride leke) temizle: kumaş = dirsekle bağlı kumaş bileşeni
    s = ~deri
    nc, lab = connected_components(G[s][:, s], directed=False)
    idx = np.where(s)[0]
    ana_k = np.bincount(lab).argmax()
    kumas = np.zeros(n, bool); kumas[idx[lab == ana_k]] = True
    deri = ~kumas
    # manşet ağzı: boğumdan bileğe doğru kumaşın başladığı en küçük z
    # manşet ağzı: boğumdan dirseğe tararken kesitte kumaş köşesi oranının %50'yi geçtiği ilk yer
    manset_z = None
    for zz in np.arange(knuck_z, z.max(), 0.003):
        sec = np.abs(z - zz) < 0.003
        if sec.sum() > 10 and kumas[sec].mean() > 0.5:
            manset_z = zz
            break
    kumas &= z > manset_z - 0.03                  # manşetin çok önündeki "kumaş" lekeleri deridir
    deri = ~kumas
    # deri kesit eni (yanal X aralığı) boğumla manşet arasında, en dar yer
    zs = np.linspace(knuck_z, manset_z + 0.02, 40)
    en = []
    for zz in zs:
        sec = deri & (np.abs(z - zz) < 0.004)
        en.append(np.ptp(Q[sec, 0]) if sec.sum() > 5 else np.inf)
    en = np.array(en)
    # bilek: boğumdan en az avuç boyunun yarısı geride; manşetin 1,5 cm içinden fazla değil
    bilek_yontem = "en dar deri kesiti"
    k = int(np.argmin(en))
    bilek_z = zs[k]
    sec = deri & (np.abs(z - bilek_z) < 0.006)
    bilek = np.array([Q[sec, 0].mean(), (Q[sec, 1].max() + Q[sec, 1].min()) / 2, bilek_z])
    # başparmak CMC (trapez eklemi): boğumdan bileğe yolun %78'inde, o hizadaki deri kesitinin başparmak kenarından enin
    # %22'si içeride, avuç kalınlığının avuç tarafı çeyreğinde (kesit ölçülür)
    z_cmc = bilek_z + 0.22 * (knuck_z - bilek_z)
    sec = deri & (np.abs(z - z_cmc) < 0.006)
    sec[bpd["kume"]] = False
    xs_, ys_ = Q[sec, 0], Q[sec, 1]
    cmc = np.array([xs_.min() + 0.22 * np.ptp(xs_), ys_.min() + 0.3 * np.ptp(ys_), z_cmc])
    bpd["J"] = [cmc, bpd["mcp"], bpd["ip"], Q[bpd["uc"]]]
    # ---- 5. ölçek: boğum hizasında avuç eni (başparmak kümesi hariç)
    # Kesit boğum hizasının biraz bilek tarafında (açık parmak aralığından bağımsız); yanal sınır işaret ve serçe MCP'sinden
    # birer parmak yarıçapı (halka eni ölçüsü) dışarısı: başparmak kökü ve tenar sayılmaz.
    yr_ = [float(np.interp(0.8 * p["Lf"], p["dd"], p["gen"])) for p in parmaklar]
    x_sol = parmaklar[0]["J"][0][0] - 1.25 * yr_[0]
    x_sag = parmaklar[-1]["J"][0][0] + 1.25 * yr_[-1]
    z_en = knuck_z + 0.15 * (bilek_z - knuck_z)
    sec = deri & (np.abs(z - z_en) < 0.004)
    sec[bpd["kume"]] = False
    sec &= (Q[:, 0] > x_sol) & (Q[:, 0] < x_sag)
    avuc_en = np.ptp(Q[sec, 0])
    olcek = PALM_W / avuc_en
    def cev(v):
        return (np.asarray(v) - bilek) * olcek
    Qm = cev(Q)
    for p in parmaklar:
        p["Jm"] = [cev(j) for j in p["J"]]
    bpd["Jm"] = [cev(j) for j in bpd["J"]]
    zm = Qm[:, 2]
    dirsek_z = zm.max()
    # ---- 6. kemikler (HandRig uzayı: global bağ matrisleri)
    kem = []            # (ad, ebeveyn, global 4x4)
    def M4(R, t):
        M = np.eye(4); M[:3, :3] = R; M[:3, 3] = t; return M
    kem.append(("Kol", -1, M4(np.eye(3), [0, 0, dirsek_z])))
    kem.append(("El", 0, M4(np.eye(3), [0, 0, 0])))
    for i, p in enumerate(parmaklar):
        ad_ = PARMAK_AD[i]
        ust = 1
        J = p["Jm"]
        for b in range(3):
            d = J[b + 1] - J[b]
            R = kisa_yay(np.array([0, 0, -1.0]), d)
            kem.append((f"{ad_}{b + 1}", ust, M4(R, J[b])))
            ust = len(kem) - 1
    N0 = euler_yxz([-20, 10, -30])
    J = bpd["Jm"]
    ust = 1
    for b in range(3):
        d = J[b + 1] - J[b]
        z0 = N0 @ np.array([0, 0, -1.0])
        R = kisa_yay(z0, d) @ N0
        kem.append((f"Bas{b + 1}", ust, M4(R, J[b])))
        ust = len(kem) - 1
    ad2i = {k_[0]: i for i, k_ in enumerate(kem)}
    nb = len(kem)
    # ---- ağırlıklar
    W = np.zeros((n, nb))
    # el ve kol: z ile geçiş (deri); kumaş = Kol
    gecis = 0.012
    t_el = np.clip((zm - (-gecis)) / (2 * gecis), 0, 1)         # 0: el, 1: kol
    W[:, ad2i["El"]] = 1 - t_el
    W[:, ad2i["Kol"]] = t_el
    W[kumas, :] = 0; W[kumas, ad2i["Kol"]] = 1
    # parmak kümeleri: yalnız kendi zinciri (+ köke yakın avuç)
    def zincir(Jm, adlar, kume, kok_yumus):
        P_ = Qm[kume]
        # her köşe için zincir segmentine izdüşüm parametresi
        seg = []
        for b in range(3):
            a_, c_ = Jm[b], Jm[b + 1]
            d_ = c_ - a_; l2 = d_ @ d_
            t_ = np.clip(((P_ - a_) @ d_) / l2, 0, 1)
            dist = np.linalg.norm(P_ - (a_ + t_[:, None] * d_), axis=1)
            seg.append((t_, dist))
        dist = np.stack([s_[1] for s_ in seg], 1)
        tt_ = np.stack([s_[0] for s_ in seg], 1)
        en_ = dist.argmin(1)
        w = np.zeros((len(kume), 3))
        w[np.arange(len(kume)), en_] = 1
        # eklem sınırında yumuşak geçiş: segment b'nin başında (t<0.15) b-1 ile karış
        for b in range(1, 3):
            s_ = en_ == b
            a_ = np.clip(tt_[s_, b] / 0.18, 0, 1) * 0.5 + 0.5
            w[s_, b] = a_; w[s_, b - 1] = 1 - a_
            s2 = en_ == b - 1
            a2 = np.clip((1 - tt_[s2, b - 1]) / 0.18, 0, 1) * 0.5 + 0.5
            w[s2, b - 1] = a2; w[s2, b] = 1 - a2
        Wk = np.zeros((len(kume), nb))
        for b in range(3):
            Wk[:, ad2i[adlar[b]]] = w[:, b]
        # kök segmentin başı (MCP öncesi) avuçla karışır
        s0 = (en_ == 0)
        a0 = np.clip(tt_[s0, 0] / kok_yumus, 0, 1) if kok_yumus > 0 else np.ones(s0.sum())
        Wk[s0] *= a0[:, None]
        Wk[s0, ad2i["El"]] += 1 - a0
        W[kume] = Wk
    for i, p in enumerate(parmaklar):
        zincir(p["Jm"], [f"{PARMAK_AD[i]}{b + 1}" for b in range(3)], p["kume"], 0.0)
    zincir(bpd["Jm"], ["Bas1", "Bas2", "Bas3"], bpd["kume"], 0.0)
    pk = np.zeros(n, bool)
    for p in parmaklar:
        pk[p["kume"]] = True
    pk[bpd["kume"]] = True
    # Harmonik ağırlık (Laplace, eşit kenar): sabit kümeler arasında yüzey boyunca yumuşak geçiş. Sabitler:
    #   parmak/başparmak kümeleri (kendi zinciri: komşu parmak ağırlığı = 0), kumaş ve bilek gerisi deri (Kol),
    #   avuç çekirdeği (boğum yayının 2,5 cm bilek tarafı, bilekten 1,2 cm ileri, başparmak tarak kemiğinden uzak: El),
    #   başparmak tarak kemiği çevresi (CMC–MCP doğrusuna 1,2 cm, MCP yarısı: Bas1).
    # başparmak kümesinin ağa yakın bandı (ağdan jeodezik 1,5 cm) serbest: başparmak–avuç geçişi geniş (ağ gerilmesin)
    bk = bpd["kume"]
    d_web = dijkstra(G, indices=bpd["web"], limit=0.04 / olcek)
    bant = bk[d_web[bk] * olcek < 0.015]
    pk_sabit = pk.copy(); pk_sabit[bant] = False
    # manşet ağzı bandı (ağızdan 1,5 cm) serbest: bilek bükülünce ağız biraz esner, deri–kumaş sınırı yırtılmaz
    manset_m = (manset_z - bilek[2]) * olcek
    kumas_sabit = kumas & (zm > manset_m + 0.015)
    sabit = pk_sabit | kumas_sabit
    bg = (zm > max(0.012, manset_m + 0.015)) & ~pk_sabit
    W[bg, :] = 0; W[bg, ad2i["Kol"]] = 1
    sabit |= bg
    mx = np.array([p["Jm"][0][0] for p in parmaklar])
    mz = np.array([p["Jm"][0][2] for p in parmaklar])
    zk = np.interp(Qm[:, 0], mx, mz)
    cm, mc = bpd["Jm"][0], bpd["Jm"][1]
    d_ = mc - cm; l2 = d_ @ d_
    tb = np.clip(((Qm - cm) @ d_) / l2, 0, 1)
    db = np.linalg.norm(Qm - (cm + tb[:, None] * d_), axis=1)
    from scipy.spatial import cKDTree
    uz_pk = cKDTree(Qm[pk]).query(Qm)[0]
    uz_bp = cKDTree(Qm[bk]).query(Qm)[0]                 # parmak kümelerine uzaklık (çekirdek onlara değmez)
    cek = (~sabit) & (zm < -0.012) & (zm > zk + 0.025) & (db > 0.026) & (uz_pk > 0.02) & (uz_bp > 0.03)
    W[cek, :] = 0; W[cek, ad2i["El"]] = 1
    tar = (~sabit) & (~cek) & (db < 0.012) & (tb > 0.5)
    W[tar, :] = 0; W[tar, ad2i["Bas1"]] = 1
    sabit = sabit | cek | tar
    from scipy.sparse import diags
    from scipy.sparse.linalg import splu
    A = G.copy().tocsr(); A.data[:] = 1.0
    Lp = (diags(np.asarray(A.sum(1)).ravel()) - A).tocsc()
    serbest = np.where(~sabit)[0]; sab = np.where(sabit)[0]
    if len(serbest):
        Lff = Lp[serbest][:, serbest].tocsc()
        Lfc = Lp[serbest][:, sab]
        lu = splu(Lff)
        W[serbest] = lu.solve(-(Lfc @ W[sab]))
    W[np.abs(W) < 1e-4] = 0
    # en büyük 4
    W = np.maximum(W, 0)
    # 8 etki (glTF JOINTS_0/1): 4'e kırpmak komşu köşelerde farklı kemik düşürüp ağda süreksizlik yapıyordu
    J4 = np.argsort(-W, 1)[:, :8]
    W4 = np.take_along_axis(W, J4, 1)
    W4[W4 < 0.005] = 0
    W4 /= W4.sum(1, keepdims=True)
    # ---- ölçütler (DÜZELTME 14a): parmak köşesinde komşu parmak kemiği ağırlığı
    komsu_max = 0.0
    for i, p in enumerate(parmaklar):
        kendi = {ad2i[f"{PARMAK_AD[i]}{b + 1}"] for b in range(3)} | {ad2i["El"]}
        for v in p["kume"]:
            for jj, ww in zip(J4[v], W4[v]):
                if ww > 0 and jj not in kendi:
                    komsu_max = max(komsu_max, float(ww))
    sonuc = dict(ad=ad, sag_mi=sag, olcek=float(olcek), avuc_en_birim=float(avuc_en),
                 parmak_sayisi=len(parmaklar), kemik=[k_[0] for k_ in kem],
                 kol_boyu=float(dirsek_z), komsu_parmak_agirlik_max=komsu_max,
                 bilek_yontem=bilek_yontem, manset_z=float((manset_z - bilek[2]) * olcek))
    for i, p in enumerate(parmaklar):
        Jm = p["Jm"]
        sonuc[PARMAK_AD[i]] = dict(
            mcp=np.round(Jm[0], 4).tolist(), boy=[round(float(np.linalg.norm(Jm[b + 1] - Jm[b])), 4) for b in range(3)],
            yontem=p["yontem"], belirginlik=[round(x, 3) for x in p["bel"]])
    Jm = bpd["Jm"]
    sonuc["Bas"] = dict(cmc=np.round(Jm[0], 4).tolist(), boy=[round(float(np.linalg.norm(Jm[b + 1] - Jm[b])), 4) for b in range(3)],
                        yontem=bpd["yontem"])
    sonuc["avuc_boyu"] = float(-np.mean([p["Jm"][0][2] for p in parmaklar[:4]]))
    _orta = (np.abs(zm + sonuc["avuc_boyu"] / 2) < 0.01) & (np.abs(Qm[:, 0]) < 0.015) & deri & ~pk
    sonuc["avuc_ic_y"] = float(Qm[_orta, 1].min())
    sonuc["avuc_sirt_y"] = float(Qm[_orta, 1].max())
    sonuc["avuc_kalinlik"] = float(np.ptp(Qm[(np.abs(zm + sonuc["avuc_boyu"] / 2) < 0.004) & deri & ~pk, 1]))
    return dict(sag=sag, o=o, Qm=Qm, Iw=Iw, kid=kid, kem=kem, J4=J4, W4=W4, kumas=kumas, sonuc=sonuc, tex=tex,
                parmaklar=parmaklar, bpd=bpd, olcek=olcek, bilek=bilek)


def uzanti(r, P, N, UV, I):
    """Dirsek ucundan devam eden kol (KARARLARIM 3): kolun dirseğe yakın son bandının kendi üçgenleri (UV'leriyle; doku
    adası bozulmaz) dirsek düzleminde aynalanarak art arda kopyalanır (aynalı, düz, aynalı...: bitişik kopyaların sınırı
    aynı eğri). Her kopya biraz geniş (üst kola doğru açılır) ve boyca %8 uzun: bir sonraki öncekinin ağzını örter, ek
    yeri açılmaz. P, N, UV, I: yazılacak tam ağ (HandRig yereli)."""
    zmax = P[:, 2].max()
    bant_a, bant_b = zmax - 0.075, zmax - 0.012
    c = P[(P[:, 2] > bant_a) & (P[:, 2] < bant_b), :2].mean(0)
    # dış yüzey: bant içindeki, normali eksenden dışa bakan üçgenler (iç astar ve ağız kapağı içe/eksene bakar)
    t3 = P[I]
    bantta = ((t3[:, :, 2] > bant_a) & (t3[:, :, 2] < bant_b)).all(1)
    nn = np.cross(t3[:, 1] - t3[:, 0], t3[:, 2] - t3[:, 0])
    nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
    dr = t3.mean(1)[:, :2] - c
    dr /= np.linalg.norm(dr, axis=1, keepdims=True) + 1e-12
    tri = I[bantta & ((nn[:, :2] * dr).sum(1) > 0.2)]
    kul = np.unique(tri)
    yeni_i = -np.ones(len(P), np.int64); yeni_i[kul] = np.arange(len(kul))
    V0 = P[kul]; N0 = N[kul]; U0 = UV[kul]; T0 = yeni_i[tri]
    L = bant_b - bant_a
    Vs, Ns, Us, Ts = [], [], [], []
    n0 = 0
    adet = int(np.ceil(UZANTI / L)) + 1
    for k in range(adet):
        V = V0.copy(); Nn = N0.copy(); T = T0.copy()
        if k % 2 == 0:                     # aynalı: z' = bant_b + (bant_b − z)
            V[:, 2] = 2 * bant_b - V[:, 2]
            Nn[:, 2] = -Nn[:, 2]
            T = T[:, ::-1]
            z0 = bant_b + k * L
            V[:, 2] += k * L
        else:
            V[:, 2] += (k + 1) * L
        orta = bant_b + (k + 0.5) * L
        V[:, 2] = orta + (V[:, 2] - orta) * 1.08
        gen = 1.01 + 0.035 * (k + 1)
        V[:, :2] = c + (V[:, :2] - c) * gen
        Vs.append(V); Ns.append(Nn); Us.append(U0); Ts.append(T + n0)
        n0 += len(V)
    return np.vstack(Vs), np.vstack(Ns), np.vstack(Us), np.vstack(Ts)

def yaz_glb(r, yol, doku_boyu=None):
    o = r["o"]; m = o["m"]; kid = r["kid"]
    sag = r["sag"]
    P = r["Qm"][kid].astype(np.float32)
    # normaller: aynı dönüş (+ ayna)
    R = o["R"]
    N = m["N"] @ R.T
    if not sag:
        N[:, 0] = -N[:, 0]
    N /= np.linalg.norm(N, axis=1, keepdims=True)
    I = m["I"] if sag else m["I"][:, ::-1]
    UV = m["UV"]
    J4 = r["J4"][kid]; W4 = r["W4"][kid]
    # dirsek uzantısı
    V2, N2, UV2, I2 = uzanti(r, P.astype(np.float64), N, UV, I)
    base = len(P)
    P = np.vstack([P, V2]).astype(np.float32)
    N = np.vstack([N, N2]).astype(np.float32)
    UV = np.vstack([UV, UV2]).astype(np.float32)
    I = np.vstack([I, I2 + base])
    j2 = np.zeros((len(V2), 8), np.int64); w2 = np.zeros((len(V2), 8)); w2[:, 0] = 1
    J4 = np.vstack([J4, j2]); W4 = np.vstack([W4, w2])
    j, b = oku(os.path.join(KOK, "assets", "models", "g", "kol", r["o"]["ad"] + ".glb"))
    # görüntüyü koru, geri kalan veriyi yeniden yaz
    im = j["images"][0]
    bv = j["bufferViews"][im["bufferView"]]
    resim = bytes(b[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])
    mime = im.get("mimeType", "image/jpeg")
    if doku_boyu:
        from PIL import Image
        t = Image.open(io.BytesIO(resim)).convert("RGB").resize((doku_boyu, doku_boyu), Image.LANCZOS)
        bio = io.BytesIO(); t.save(bio, "JPEG", quality=92); resim = bio.getvalue(); mime = "image/jpeg"
    jn = {"asset": {"version": "2.0", "generator": "tools/kol/iskelet.py (G28b)"}, "buffers": [{"byteLength": 0}],
          "bufferViews": [], "accessors": [], "scene": 0}
    bn = bytearray()
    ip = ekle(jn, bn, P, "VEC3", 5126, 34962)
    inn = ekle(jn, bn, N, "VEC3", 5126, 34962)
    iuv = ekle(jn, bn, UV, "VEC2", 5126, 34962)
    ij = ekle(jn, bn, J4[:, :4].astype(np.uint16), "VEC4", 5123, 34962)
    iw = ekle(jn, bn, W4[:, :4].astype(np.float32), "VEC4", 5126, 34962)
    ij1 = ekle(jn, bn, J4[:, 4:8].astype(np.uint16), "VEC4", 5123, 34962)
    iw1 = ekle(jn, bn, W4[:, 4:8].astype(np.float32), "VEC4", 5126, 34962)
    ii = ekle(jn, bn, I.reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963)
    while len(bn) % 4:
        bn.append(0)
    off = len(bn); bn.extend(resim)
    jn["bufferViews"].append({"buffer": 0, "byteOffset": off, "byteLength": len(resim)})
    jn["images"] = [{"bufferView": len(jn["bufferViews"]) - 1, "mimeType": mime, "name": r["o"]["ad"] + "_doku"}]
    jn["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    jn["textures"] = [{"sampler": 0, "source": 0}]
    jn["materials"] = [{"name": r["o"]["ad"], "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0,
                                                                     "roughnessFactor": 0.9}}]
    jn["meshes"] = [{"name": r["o"]["ad"], "primitives": [{"attributes": {"POSITION": ip, "NORMAL": inn, "TEXCOORD_0": iuv,
                                                                        "JOINTS_0": ij, "WEIGHTS_0": iw,
                                                                        "JOINTS_1": ij1, "WEIGHTS_1": iw1}, "indices": ii, "material": 0}]}]
    # düğümler: 0 = kök (Kol düzeni), kemikler 1.., mesh düğümü son
    kem = r["kem"]
    nodes = [{"name": r["o"]["ad"], "children": []}]
    G_ = [k_[2] for k_ in kem]
    from glb import mat_trs
    for i, (ad_, ust, M) in enumerate(kem):
        loc = M if ust < 0 else np.linalg.inv(G_[ust]) @ M
        t, q, s = mat_trs(loc)
        nodes.append({"name": ad_, "translation": [float(x) for x in t], "rotation": [float(x) for x in q]})
    for i, (ad_, ust, M) in enumerate(kem):
        if ust < 0:
            nodes[0]["children"].append(i + 1)
        else:
            nodes[ust + 1].setdefault("children", []).append(i + 1)
    ibm = np.stack([np.linalg.inv(M).T.reshape(-1) for M in G_]).astype(np.float32)   # sütun öncelikli
    iib = ekle(jn, bn, ibm, "MAT4", 5126)
    nodes.append({"name": r["o"]["ad"] + "_deri", "mesh": 0, "skin": 0})
    nodes[0]["children"].append(len(nodes) - 1)
    jn["nodes"] = nodes
    jn["skins"] = [{"name": "kol", "joints": list(range(1, len(kem) + 1)), "inverseBindMatrices": iib, "skeleton": 1}]
    jn["scenes"] = [{"nodes": [0]}]
    yaz(yol, jn, bn)


def main():
    adlar = [a for a in sys.argv[1:] if not a.startswith("-")] or KOLLAR
    doku_boyu = None
    for a in sys.argv[1:]:
        if a.startswith("--doku="):
            doku_boyu = int(a.split("=")[1])
    os.makedirs(CIKTI, exist_ok=True)
    hepsi = {}
    for ad in adlar:
        r = kur(ad)
        yaz_glb(r, os.path.join(CIKTI, ad + ".glb"), doku_boyu)
        hepsi[ad] = r["sonuc"]
        print(json.dumps(r["sonuc"], ensure_ascii=False))
    yol = os.path.join(CIKTI, "olcu.json")
    eski = json.load(open(yol)) if os.path.exists(yol) else {}
    eski.update(hepsi)
    json.dump(eski, open(yol, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()

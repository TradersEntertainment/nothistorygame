"""Kol modelinin ölç-ve-düzelt adımı (G28b DÜZELTME 1).

Ağ birim kutuda ve eğik geliyor. Buradan çıkan dönüşüm modeli HandRig yereline taşır:
  parmaklar −Z, el sırtı +Y (avuç −Y), başparmak −X (sağ el), bilek orijinde, ölçek: avuç eni (işaret–serçe kök
  dış kenarı) = HandRig.PALM_W (0,078 m). Sol çıkan model aynalanır (x → −x, sargı ters).

Hepsi ağdan ölçülür:
  ana eksen      : köşelerin PCA'sı (en uzun eksen)
  el ucu         : eksenin iki ucundan dar olanı (kesit yarıçapı)
  parmak uçları  : dirsek ağzından yüzey boyu (jeodezik) uzaklığın yerel enbüyükleri (5 tane)
  başparmak      : uçlardan ekseni boyunca en geride kalan (el bileğine en yakın)
  avuç düzlemi   : el bölgesi köşelerinin eksene dik PCA'sı (en küçük = avuç normali)
  avuç yönü      : başparmak kökü ve parmak uçları avuç tarafına sarkar (iki işaret de aynı olmalı)
  sağ/sol        : el sırtı +Y ve parmaklar −Z iken başparmak −X'te ise sağ el
"""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

from ortak import yukle, kaynat

PALM_W = 0.078


def kenarlar(I):
    e = np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]])
    e = np.sort(e, 1)
    return np.unique(e, axis=0)


def grafik(Pw, E):
    w = np.linalg.norm(Pw[E[:, 0]] - Pw[E[:, 1]], axis=1)
    n = len(Pw)
    return coo_matrix((np.r_[w, w], (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(n, n)).tocsr()


def yerel_max(G, d, yaricap, kume=None):
    """d'nin jeodezik yaricap içindeki yerel enbüyükleri (büyükten küçüğe)."""
    sira = np.argsort(-d)
    if kume is not None:
        sira = sira[np.isin(sira, kume)]
    secilen = []
    yasak = np.zeros(len(d), bool)
    for v in sira:
        if yasak[v]:
            continue
        secilen.append(v)
        dv = dijkstra(G, indices=v, limit=yaricap)
        yasak |= np.isfinite(dv)
        if len(secilen) >= 12:
            break
    return secilen


def birlesme_agaci(G, f):
    """f'nin üst-düzey kümelerinin birleşme ağacı (yüksekten alçağa). Döner: [(doğum köşesi, ölüm köşesi, kalıcılık)].
    En uzun yaşayan (genel enbüyük) ölmez: kalıcılık = inf."""
    n = len(f)
    sira = np.argsort(-f)
    ana = -np.ones(n, np.int64)
    dogum = np.zeros(n, np.int64)
    G = G.tocsr()

    def bul(x):
        while ana[x] != x:
            ana[x] = ana[ana[x]]
            x = ana[x]
        return x
    olen = []
    for v in sira:
        ana[v] = v; dogum[v] = v
        for u in G.indices[G.indptr[v]:G.indptr[v + 1]]:
            if ana[u] < 0:
                continue
            a, b = bul(v), bul(u)
            if a == b:
                continue
            # genç olan (doğum değeri küçük) ölür
            if f[dogum[a]] < f[dogum[b]]:
                a, b = b, a
            if dogum[b] != v:
                olen.append((dogum[b], v, f[dogum[b]] - f[v]))
            ana[b] = a
    kok = bul(sira[0])
    olen.append((dogum[kok], sira[-1], np.inf))
    return sorted(olen, key=lambda x: -x[2])


def olc(ad, rapor=True):
    m = yukle(ad)
    P = m["P"]
    kid = kaynat(P, 1e-5)                         # dikiş köşeleri tek
    ns = kid.max() + 1
    Pw = np.zeros((ns, 3)); Pw[kid] = P
    Iw = kid[m["I"]]
    E = kenarlar(Iw)
    E = E[E[:, 0] != E[:, 1]]
    G = grafik(Pw, E)
    c = Pw.mean(0)
    X = Pw - c
    w, V = np.linalg.eigh(np.cov(X.T))
    a = V[:, -1]
    t = X @ a
    # el ucu: uçlardaki %12'lik dilimlerde ortalama kesit yarıçapı küçük olan
    def yr(s):
        Y = X[s] - np.outer(t[s], a)
        return np.sqrt((Y ** 2).sum(1)).mean()
    L = t.max() - t.min()
    if yr(t > t.max() - 0.12 * L) > yr(t < t.min() + 0.12 * L):
        a = -a; t = -t
    # a: dirsekten parmak ucuna. Dirsek ağzı: en geri %2
    kaynak = np.where(t < t.min() + 0.02 * L)[0]
    dg = dijkstra(G, indices=kaynak, min_only=True)
    dg[~np.isfinite(dg)] = 0
    # parmak uçları: el bölgesinde (öndeki %45) jeodezik yerel enbüyükler
    el = np.where(t > t.max() - 0.45 * L)[0]
    agac = birlesme_agaci(G, dg)
    agac = [x for x in agac if x[0] in set(el.tolist())][:5]
    uc = [int(x[0]) for x in agac]
    ag = [int(x[1]) for x in agac]                  # ölüm köşesi: parmak arası ağ (en uzun parmakta yok)
    kal = [float(x[2]) for x in agac]
    U = Pw[uc]
    # avuç düzlemi: el bölgesi köşelerinin eksene dik bileşenleri
    Xe = X[el] - np.outer(t[el], a)
    w2, V2 = np.linalg.eigh(np.cov(Xe.T))
    # V2[:, 0] ≈ a (sıfır özdeğer). Kalanlardan küçük = avuç normali, büyük = yanal
    sirali = [V2[:, k] for k in np.argsort(w2) if abs(V2[:, k] @ a) < 0.5]
    nrm, yan = sirali[0], sirali[1]
    # başparmak: uçlar içinde eksen boyu (t) en küçük olan
    tu = (U - c) @ a
    bp = int(np.argmin(tu))
    # avuç yönü: başparmak ucu ve dört parmak ucu normalin hangi yanında (el bölgesi ortalamasına göre)
    ort = Xe.mean(0)
    bp_n = ((U[bp] - c) - ort) @ nrm
    pu = [k for k in range(5) if k != bp]
    pu_n = np.mean([((U[k] - c) - ort) @ nrm for k in pu])
    # avuç tarafı = başparmak ucunun bulunduğu yan (rest pozunda başparmak avuca doğru gelir)
    avuc = np.sign(bp_n) if abs(bp_n) > 1e-6 else np.sign(pu_n)
    Y = -avuc * nrm                                  # el sırtı +Y
    Z = -a                                           # parmaklar −Z
    Xa = np.cross(Y, Z)                              # sağ elli düzen
    # başparmak −X'te mi?
    bp_x = (U[bp] - c) @ Xa - np.mean([(U[k] - c) @ Xa for k in pu])
    sag = bp_x < 0
    R = np.array([Xa, Y, Z])                         # satırlar: yeni eksenler
    Q = (Pw - c) @ R.T
    if not sag:
        Q[:, 0] = -Q[:, 0]
    # ölçek: dört parmağın kök hizasında avuç eni. Kök hizası: dört parmak ucunun ortalaması − parmak boyu tahmini; kesin
    # ölçü iskelette; burada parmak uçlarının yanal aralığı + bir parmak eni oranıyla değil, kesit eniyle: parmak ağı
    # (komşu parmakların birleştiği yer) bulunur, oradan 0,5 cm bilek tarafında kesit eni.
    Uq = Q[uc]
    if not sag:
        pass
    return dict(ag=ag, kal=kal, m=m, kid=kid, Pw=Pw, Iw=Iw, E=E, G=G, c=c, R=R, sag=sag, Q=Q, uc=uc, bp=bp, dg=dg, a=a,
                bp_n=bp_n, pu_n=pu_n, Uq=Uq, ad=ad)


if __name__ == "__main__":
    import sys
    from ortak import KOLLAR
    for ad in (sys.argv[1:] or KOLLAR):
        o = olc(ad)
        print(ad, "sag" if o["sag"] else "SOL", "bp_n %.3f pu_n %.3f" % (o["bp_n"], o["pu_n"]),
              "bp", o["bp"], "kal", np.round(o["kal"], 3).tolist())

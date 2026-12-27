#!/usr/bin/env python3
"""avlu_diz.py (F2): P15'in saray parçalarını huzur avlusuna dizer, tek ağda birleştirir, kapanma payını YERİNDEKİ hâle göre yeniden sayar.
  P15=<…/devir/ist3d/p15> CIKTI=<ara klasör> python3 avlu_diz.py [yapi] [zemin]
Kök: EMPEROR_POS (byz_city.gd), Godot ekseni. Çıktı: avlu_yapi_{k0,k1,g}.i3d, avlu_zemin_{k0,k1}.i3d → cevir_f2.gd ile .res.
Neden tek ağ: P15'in parçaları kapanmayı kendi başına saymış; revak çatısının altındaki cephe açık gök alıyordu (öğle ortası gibi parlak).
Birleşince cephe, sütun, revak ve döşeme birbirini görür; çizim sayısı da 30 yerine 3."""
import os, sys, numpy as np
BU = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, BU)
P15 = os.environ["P15"]; CIKTI = os.environ["CIKTI"]; sys.path.insert(0, P15+"/arac")
import i3d, kit15
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
CK = P15+"/cikti"; os.makedirs(CIKTI, exist_ok=True)
# cephe: 16 m yüz, 7 modül (ortadaki tam tahtın arkasında, iki yanı bakışık); P15'in önerisi 6 idi, taht iki modülün ekinde kalıyordu
CEP = ["c", "a", "kapi", "b", "kapi", "a", "c"]; NC = len(CEP); EN = 16.0/NC
SUT = "abaaba"
def yerler(k):
    """(parça, yer, dönüş, ölçek)"""
    L = []
    for i, q in enumerate(CEP):
        L += [(f"saray_cephe25_{q}", (-4.5, 0, 8-EN*i), 90, (EN/2.5, 1, 1)), ("saray_govde25", (-4.5, 0, 8-EN*i), 90, (EN/2.5, 1, 1))]
    L += [("saray_cephe_uc", (-4.5, 0, 8), 90, (1, 1, 1)), ("saray_cephe_uc", (-5.5, 0, -8), 270, (1, 1, 1))]
    L += [("saray_govde_uc", (-4.5, 0, 8), 90, (1, 1, 1)), ("saray_govde_uc", (-13.1, 0, -8), 270, (1, 1, 1))]
    L += [("saray_avlu24", (-4.5, 0, 6-2.4*i), 90, (1, 1, 1)) for i in range(5)]
    L += [("saray_avlu24_uc", (-4.5, 0, z), 90, (1, 1, 1)) for z in (6, -6)]
    L += [("saray_set", (-3.6, 0, 0), 0, (1, 1, 1))]                                     # taht basamağı: çarpışması _build_palace'taki kutuyla aynı
    L += [(f"saray_sutun30_{q}", (-1.5, 0, 6-2.4*i), 90*(i % 4), (1, 1, 1)) for i, q in enumerate(SUT)]
    return L
def oku(ad, k):
    y = f"{CK}/{ad}_{k}.i3d"
    if not os.path.exists(y): return None
    a = i3d.oku(y); a = dict(a); a["UV2"] = a["UV2"] if a["UV2"] is not None else None; return a
def topla(L, k):
    q = []
    for ad, yer, d, o in L:
        a = oku(ad, k)
        if a is None and k == "k1": a = oku(ad, "k0")
        if a is not None: q.append(i3d.tasi(a, yer, d, o))
    return i3d.birlestir(q)
def kat(a): return a["O"].astype(np.int64) & 31
def parcalar(a):
    n = len(a["P"]); I = a["I"]; w = np.unique(np.round(a["P"]*2e3).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)
    e = w[I]; m = w.max()+1; c = connected_components(coo_matrix((np.ones(2*len(I)), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 2]])), shape=(m, m)), directed=False)[1]
    return c[w]
def pay(a, engel, zemin=0., isin=160):
    """COLOR.r gök, .g yer payı: a'nın köşeleri, engel (P, I listesi) içinde"""
    P = a["P"].astype(float); D = a["I"][:, [0, 2, 1]]; Q, T, b = [], [], 0
    for e in engel: Q.append(e["P"]); T.append(e["I"][:, [0, 2, 1]]+b); b += len(e["P"])
    r, g = kit15.isik(P, a["N"].astype(float), D, (), zemin, isin, golge=(np.concatenate(Q).astype(float), np.concatenate(T)) if Q else None)
    C = a["C"].copy(); C[:, 0] = np.clip(np.rint(r*255), 0, 255); C[:, 1] = np.clip(np.rint(g*255), 0, 255); a["C"] = C; return a
def yaz(ad, a): b = i3d.yaz(f"{CIKTI}/{ad}.i3d", a, ad=ad); print(ad, b["ucgen"], b["alt"], b["ust"], os.path.getsize(f"{CIKTI}/{ad}.i3d")//1024, "KB", flush=True)
def boya(a):
    """31 (uzak sayfa) olan üçgenler oyunda yok: koyu ahşaba/taşa çevir"""
    m = kat(a) == 31
    if m.any(): print("  uzak sayfa köşesi", m.sum(), "/", len(m)); a["O"] = a["O"].copy(); a["O"][m] = 15; a["UV"] = a["UV"].copy(); a["UV"][m] = a["P"][m][:, [2, 1]]/2
    a["UV2"] = None; return a
def gur(P, f, t=0.): return .5+.5*kit15.gur(P, f, t)          # 0…1
def kemer_ustu(a, r, lod=0):
    """revak kemerlerinin tepesinden geçen taş sırası (y 4,535–4,740): P15'in sırası üst ve alt aralığı doğrudan birleştirdiği için derzler yatıyor, taşlar sivriliyordu.
    Yerine dik derzli taş; kemerin üstünde alt kenarı kemer sırtını izler"""
    c = parcalar(a); K = kat(a); P = a["P"]; n = c.max()+1; lo = np.full((n, 3), 9e9); hi = -lo; np.minimum.at(lo, c, P); np.maximum.at(hi, c, P); kk = np.zeros(n, int); kk[c] = K; I = a["I"]
    sil = np.isin(kk, (0, 1, 2, 3)) & (np.abs(lo[:, 1]-4.535) < .03) & (np.abs(hi[:, 1]-4.739) < .03) & (lo[:, 0] > -1.9) & (np.abs((lo[:, 2]+hi[:, 2])/2) < 5.72); a = dict(a, I=I[~sil[c[I[:, 0]]]]); ag = kit15.Ag(); R, ym, y0, y1, d = 1.018, 3.62, 4.541, 4.735, .005
    for on in (1, -1):
        cf = kit15.Cer((-1.5+on*.28, 0, on*5.70), (0, 0, -on)); w = 11.40; us = []; u = 0.
        for i in range(5):                                             # göz ekseni −4,8 … 4,8
            m = 5.70+(-4.8+2.4*i); q = .43; kn = sorted(r.uniform(-.03, .03, 2)+[-.15, .15]); us += [m-q]+[m+z for z in kn]+[m+q]
            if i < 4: g = r.uniform(.42, .58); us += [m+q+(2.4-2*q)*(j/4+r.uniform(-.02, .02)) for j in (1, 2, 3)]
        us = [0., .42]+us+[w-.42, w]; us = sorted(us); us = [u for i, u in enumerate(us) if i == 0 or u-us[i-1] > .12]
        alt = lambda u: (lambda z: max(y0, ym+np.sqrt(max(R*R-z*z, 0))+.010) if abs(z) < .47 else y0)(((u-5.70+6.0) % 2.4)-1.2)
        for u0, u1 in zip(us[:-1], us[1:]): kit15.tas(ag, cf, np.array([(u0+d, alt(u0+d)), (u1-d, alt(u1-d)), (u1-d, y1), (u0+d, y1)]), r, None, lod, pah=.010, sade=True, kir=.03)
    P, N, UV, _, K, D = ag.bir(); b = {"P": P.astype(np.float32), "N": N.astype(np.float32), "UV": UV.astype(np.float32), "UV2": None, "C": np.rint(np.clip(np.c_[np.full((len(P), 2), .5), K[:, 3], K[:, 2]], 0, 1)*255).astype(np.uint8), "O": (np.rint(K[:, 0])+32*np.rint(K[:, 1])).astype(np.float32), "I": D[:, [0, 2, 1]].astype(np.int32)}
    print("  kemer üstü: silinen", sil.sum(), "yeni", len(D)); a = {k: v for k, v in a.items() if k != "b"}; return i3d.birlestir([a, b])
def sakin(a, r, bol=.40):
    """cephe örgüsü (F2 1. tur, iki eleştirmen: "taş lekeleri iri ve sert karşıtlıklı, yamalı"): koyu ve gri taşların çoğu küfekiye döner, taş taşa ton farkı kısılır, geniş bloklar ikiye bölünür.
    Bölme: parça yatay ekseninde iki yarıya daralır; doku ölçüsü aynı kalsın diye UV parçanın kendi doğrusal eşleminden yeniden okunur"""
    c = parcalar(a); K = kat(a); P = a["P"].astype(float); n = c.max()+1; lo = np.full((n, 3), 9e9); hi = -lo; np.minimum.at(lo, c, P); np.maximum.at(hi, c, P); s = hi-lo; w = np.maximum(s[:, 0], s[:, 2]); kk = np.zeros(n, int); kk[c] = K
    tas = np.isin(kk, (0, 1, 2, 3)) & (lo[:, 1] > .02) & (w < 1.5) & (s[:, 1] < .75); tug = np.isin(kk, (5, 6)); u = r.random(n); yeni = kk.copy()
    yeni[tas & (kk == 3)] = np.where(u < .30, 2, np.where(u < .50, 0, 3))[tas & (kk == 3)]; yeni[tas & (kk == 1)] = np.where(u < .22, 2, np.where(u < .40, 0, 1))[tas & (kk == 1)]
    O = np.rint(a["O"]).astype(np.int64); O = O-K+yeni[c]; pal = O//32 % 128; O = np.where(tas[c] & (pal > 0), O-32*pal, O); C = a["C"].copy(); t = C[:, 3]/255.; t = np.where(tas[c], .42+(t-.45)*.62, np.where(tug[c], .26+t*.55, t)); C[:, 3] = np.rint(np.clip(t, 0, 1)*255); kr = C[:, 2].astype(float); C[:, 2] = np.rint(np.where(tas[c], kr*.6, kr)); a = dict(a, O=O.astype(np.float32), C=C)
    b = np.flatnonzero(tas & (w > bol) & (s[:, 1] > .11)); ek = []; P = P.copy(); UV = a["UV"].astype(float).copy(); sirala = np.argsort(c, kind="stable"); bas = np.searchsorted(c[sirala], np.arange(n+1)); I = a["I"]; Ic = c[I[:, 0]]; Is = np.argsort(Ic, kind="stable"); Ib = np.searchsorted(Ic[Is], np.arange(n+1)); nv = len(P)
    for i in b:
        v = sirala[bas[i]:bas[i+1]]; e = 0 if s[i, 0] > s[i, 2] else 2; p = P[v]; A = np.c_[p, np.ones(len(v))]; X, *_ = np.linalg.lstsq(A, UV[v], rcond=None)
        if np.abs(A@X-UV[v]).max() > .06: continue                    # yan yüzleri ayrı eşlenmiş: dokunma
        if max(np.hypot(p[:, e]-q[i, e], p[:, 1]-w_[i, 1]).min() for q in (lo, hi) for w_ in (lo, hi)) > .045: continue   # kemere göre kesilmiş taş: bölününce üçgene düşüp harcı açıyordu
        m = lo[i, e]+w[i]*r.uniform(.40, .60); g = .006; q1, q2 = p.copy(), p.copy(); q1[:, e] = lo[i, e]+(p[:, e]-lo[i, e])*(m-g-lo[i, e])/w[i]; q2[:, e] = hi[i, e]-(hi[i, e]-p[:, e])*(hi[i, e]-m-g)/w[i]
        P[v] = q1; UV[v] = np.c_[q1, np.ones(len(v))]@X; f = I[Is[Ib[i]:Ib[i+1]]]; ek.append((v, q2, np.c_[q2, np.ones(len(v))]@X+r.random(2), nv+np.searchsorted(np.sort(v), f), np.argsort(v), r.normal(0, .05))); nv += len(v)
    if ek:
        V = np.concatenate([e[0][e[4]] for e in ek]); a = {k: (np.concatenate([a[k], a[k][V]]) if isinstance(a.get(k), np.ndarray) and k in ("N", "C", "O") else a[k]) for k in a}; a["C"][len(P):, 3] = np.clip(a["C"][len(P):, 3]+255*np.concatenate([np.full(len(e[0]), e[5]) for e in ek]), 0, 255); a["P"] = np.concatenate([P]+[e[1][e[4]] for e in ek]).astype(np.float32); a["UV"] = np.concatenate([UV]+[e[2][e[4]] for e in ek]).astype(np.float32); a["I"] = np.concatenate([I]+[e[3] for e in ek]).astype(np.int32)
    print("  sakin: taş", tas.sum(), "bölünen", len(ek), "/", len(b)); return a
# ---------------------------------------------------------------- yapı
def yapi():
    for k in ("k0", "k1"):
        a = sakin(kemer_ustu(boya(topla(yerler(k), k)), np.random.default_rng(12), 0 if k == "k0" else 1), np.random.default_rng(44), .52 if k == "k0" else 9.); e = [i3d.oku(f"{CIKTI}/{q}.i3d") for q in ("huzur_sus",) if os.path.exists(f"{CIKTI}/{q}.i3d")]; a = pay(a, e, 0., 160 if k == "k0" else 96)
        # dip kiri ve revak isi: yağmurun sıçradığı ilk 45 cm, tavan altında kandil isi
        P, C = a["P"], a["C"].astype(float); n = gur(P, .9); kir = C[:, 2]/255
        kir = np.clip(kir+.30*np.clip(1-P[:, 1]/.45, 0, 1)*(P[:, 1] < .5)*(.6+.8*n)+.16*kit15.ss(P[:, 1], 4.4, 5.8)*(P[:, 0] < -1.2)*(P[:, 0] > -4.6)*(P[:, 1] < 6.0)*(.5+n), 0, 1)
        C[:, 2] = kir*255; a["C"] = np.rint(C).astype(np.uint8); yaz("avlu_yapi_"+k, a)
    g = topla(yerler("g"), "g"); yaz("avlu_yapi_g", g)
# ---------------------------------------------------------------- döşeme
X0, X1, Z0, Z1 = -4.5, 13.0, -12.5, 12.5          # c'ye göre: cephe yüzünden avlunun doğu ucuna
def kirp(a, m):
    """m: köşe maskesi; üç köşesi de tutulan üçgenler kalır"""
    I = a["I"][m[a["I"]].all(1)]; u = np.unique(I); y = -np.ones(len(m), int); y[u] = np.arange(len(u)); return {k: (None if v is None else y[I].astype(v.dtype) if k == "I" else v[u]) if isinstance(v, np.ndarray) or v is None else v for k, v in a.items()}
def otlar(r, n, yer):
    """P15 avlu taşının derz otlarını (katman 20) yeni yerlere serper"""
    L = []
    for ad in ("yol_avlu25_c", "yol_avlu25"):
        a = oku(ad, "k0"); m = kat(a) == 20
        if m.any(): a = kirp(a, m); c = parcalar(a); L += [kirp(a, c == i) for i in range(c.max()+1)]
    L = [a for a in L if len(a["I"]) >= 2]; print("  ot örneği", len(L)); q = []
    for x, z in yer:
        a = L[int(r.integers(len(L)))]; a = {k: (v.copy() if isinstance(v, np.ndarray) else v) for k, v in a.items()}; o = a["P"].mean(0); o[1] = 0; a["P"] = (a["P"]-o).astype("<f4"); w = r.uniform(.8, 1.7); q.append(i3d.tasi(a, (x, -.004, z), float(r.uniform(0, 360)), (w, w*r.uniform(.8, 1.2), w)))
    return i3d.birlestir(q)
def zemin():
    for k in ("k0", "k1"):
        L = []; ek = []
        for i in range(4):
            for j in range(10):
                t_ = (i*5+j*3) % 4 in (1, 2); q = "_b" if j in (4, 5) and i > 0 or (i == 2 and j in (3, 6)) else "_c" if j in (0, 1, 8, 9) or i == 0 else ""
                L.append(("yol_avlu25"+q, (X0-2.5+5*i+(5 if t_ else 0), 0, Z0+2.5*j+1.25), 180 if t_ else 0, (1, 1, 1))); ek.append({"_b": .13, "_c": -.10, "": 0.}[q]+.05*((i*7+j*3) % 3-1))
        L_ = [oku(q[0], k) for q in L]; pt = np.concatenate([np.full(len(a["P"]), e) for a, e in zip(L_, ek)]); a = boya(i3d.birlestir([i3d.tasi(a, q[1], q[2], q[3]) for a, q in zip(L_, L)])); a["ek"] = pt; a = kirp(a, a["P"][:, 0] > X0-.8); pt = a.pop("ek")
        c = parcalar(a); m = c.max()+1; K = kat(a); P = a["P"].copy(); C = a["C"].astype(float)
        rr = np.random.default_rng(7); ton = rr.normal(0, .09, m); otur = rr.normal(0, .0020, m)-np.where(rr.random(m) < .05, .005, 0); egx, egz = rr.normal(0, .0028, (2, m)); mer = np.stack([np.bincount(c, P[:, i], m) for i in range(3)], 1)/np.maximum(np.bincount(c, minlength=m), 1)[:, None]
        dg_ = np.isin(K, (7, 18, 19)); ust = (P[:, 1] > -.022) & (K != 20) & ~dg_; P[:, 1] += ust*(otur[c]+egx[c]*(P[:, 0]-mer[c, 0])+egz[c]*(P[:, 2]-mer[c, 2])); P[:, 1] = np.where(K == 20, P[:, 1], np.minimum(P[:, 1], .012)); en_ = np.full(m, -9.); np.maximum.at(en_, c, np.where(K == 20, -9., P[:, 1])); P[:, 1] += ust*np.where(en_ > -.05, np.maximum(-.006-en_, 0), 0)[c]; en_ = np.maximum(en_, -.006); yz = (K != 20) & (P[:, 1] > -.036) & ~dg_; P[:, 1] = np.where(yz, en_[c]+(P[:, 1]-en_[c])*.38, np.where(dg_, np.clip(P[:, 1], -.0185, -.0165), P[:, 1])); a["P"] = P.astype("<f4")
        # aşınma: meydandan tahta uzanan yol açık ve cilalı, kenarlar ve duvar dibi koyu, revak altı az tozlu
        x, z = P[:, 0], P[:, 2]; n1, n2 = gur(P, .35), gur(P, 1.6, 3.); yol = np.exp(-(z/2.3)**2)*kit15.ss(x, -3, 1); ken = kit15.ss(np.abs(z)+1.6*(n1-.5)*2, 5.0, 11)
        C[:, 3] = np.clip(C[:, 3]+255*(pt+ton[c]+.10*yol-.12*ken+.12*(n1-.5)*2), 0, 255)
        kir = C[:, 2]/255+.12+.20*ken+.24*np.clip((n1-.50)*3, 0, 1)+.16*np.clip((n2-.55)*3, 0, 1)-.12*yol+.22*np.exp(-np.maximum(x+4.5, 0)/.35)
        tug = (K == 5) | (K == 6); kir += np.where(tug, .16+.30*(rr.random(m)[c]-.4), 0)
        for i in range(6): kir += .30*np.exp(-np.maximum(np.hypot(x+1.5, z-6+2.4*i)-.40, 0)/.12)
        C[:, 2] = np.clip(kir, 0, .85)*255; a["C"] = np.rint(C).astype(np.uint8); G = [a]
        # derz dolgusu: levhaların arasını dolduran toprak ve harç; duvar dibinden ve derzden boşluk görünmez
        nx, nz = (34, 48) if k == "k0" else (8, 10); X, Z = np.meshgrid(np.linspace(X0-.8, X1+.01, nx+1), np.linspace(Z0-.02, Z1+.02, nz+1), indexing="ij"); T = np.stack([X, 0*X, Z], -1).reshape(-1, 3); g = kit15.gur(T, 1.7); n = len(T)
        from scipy.spatial import cKDTree; us = (K != 20) & ~dg_ & (a["N"][:, 1].astype(float) > .9*np.abs(a["N"].astype(float)).max()) & (P[:, 1] > -.022); ag_, _j = cKDTree(P[us][:, [0, 2]]).query(T[:, [0, 2]], 10); T[:, 1] = np.clip(P[us][:, 1][_j].min(1)-.007+.0012*g, -.0165, -.010)       # dolgu en yakın levhanın üstünden 7 mm aşağıda; −0,02'deki dünya zemininin (_build_fill) hep üstünde: altından açık renk sızmaz
        i = (np.arange(nx)[:, None]*(nz+1)+np.arange(nz)).ravel(); I = np.concatenate([np.stack([i, i+nz+1, i+nz+2], 1), np.stack([i, i+nz+2, i+1], 1)])          # Godot sırası
        g2 = gur(T, 3.3, 5.); Cd = np.stack([np.full(n, 200), np.zeros(n), 110+90*g2, 60+70*gur(T, .8)], 1); G.append(dict(P=T.astype("<f4"), N=np.tile(np.array([0, 1, 0], a["N"].dtype), (n, 1)), UV=(T[:, [0, 2]]/2).astype(a["UV"].dtype), UV2=None, C=np.rint(np.clip(Cd, 0, 255)).astype(np.uint8), O=np.full(n, 18, a["O"].dtype), I=I.astype(a["I"].dtype)))
        if k == "k0":                                                     # derzlerde ot: kenarlarda ve duvar dibinde sık, yolda yok
            r = np.random.default_rng(22); kn = np.flatnonzero((K != 20) & (np.abs(P[:, 1]) < .012)); yer = []
            while len(yer) < 210:
                p = P[kn[int(r.integers(len(kn)))]]; w = .05+.95*kit15.ss(abs(p[2]), 3.2, 8.5); w = max(w, .9*(p[0] < -4.1)*(abs(p[2]) > 1.6)); w *= not (p[0] < -4.45)
                if r.random() < w: yer.append((p[0], p[2]))
            G.append(otlar(r, 0, yer))
        a = i3d.birlestir(G); e = [topla(yerler("k1"), "k1")]+[i3d.oku(f"{CIKTI}/{q}.i3d") for q in ("huzur_sus",) if os.path.exists(f"{CIKTI}/{q}.i3d")]; a = pay(a, e, None, 128); yaz("avlu_zemin_"+k, a)
if __name__ == "__main__":
    S = sys.argv[1:] or ["yapi", "zemin"]
    for s in S: globals()[s]()

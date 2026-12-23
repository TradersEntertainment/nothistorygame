# tas_dil.py — KARAR 6: şehrin taşı Haliç suruyla aynı dilde (P6'nın yerleştirme payı). Ağ biçimi ekiplerindir; burada yalnız taş başına renk, harcın derinliği, kir ve nem yazılır.
#  tas: %12 koyu, %8 mavi-gri, %6 pas, %22 sıcak, %18 orta; komşu taşın tonu belirgin ayrılır. Renk palet ekinden (48–61, `palet_ek`), katman dokusuna dokunulmaz.
#  harc: yüzü taşın en çok 1,8 cm gerisinde (ara 12: 1,2 cm yontulmuş kıyıyla aynı düzleme düşüyordu), taştan koyu. tugla: beş koyu ton.
#  sira: sıralar ±1 cm eğrilir (yerin yavaş fonksiyonu; komşu ağlarda aynı).
#  iz: konsol, diş dibi ve kuşak altından inen akıntı kiri; dipte 60 cm nem. Akıntının ince teli gölgelendiricide.
# Ekip kendi parçasında aynısını yapınca (P1 harç/tuğla rengi, P2–P4 ton) ilgili satır kalkar.
import numpy as np
import catlak
import yontu
from ev_ince import bag, gur3, kat, yeni
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

EK = {48: (.735, .69, .625), 49: (.80, .805, .795), 50: (.945, .87, .77), 51: (1., .965, .90), 52: (.885, .85, .785),       # taş: koyu, mavi-gri, pas, sıcak, orta
      53: (.70, .67, .64),                                                                                             # harç
      54: (.72, .77, .79), 55: (.57, .65, .69), 56: (.86, .90, .80), 57: (.65, .68, .65), 58: (.50, .56, .60), 59: (.75, .77, .76),     # tuğla beş ton; 59: uzak sayfadaki kuşak
      60: (.545, .175, .155), 61: (.255, .355, .225), 62: (.52, .455, .37), 63: (.66, .59, .455),
      64: (.44, .55, .38), 65: (.33, .43, .37), 66: (.40, .32, .25), 67: (.60, .52, .40), 68: (.50, .24, .19)}                                            # bez: güneşte solmuş, isli kırmızı, yeşil; yerdeki mavi bez leke okunuyordu, ham keten (44, 45, 46 yerine)


def palet_ek(yol):
    from PIL import Image
    im = Image.open(yol).convert("RGB")
    for i, r in EK.items():                                                          # P1 bu numaraları kullanırsa çakışma: ortak/ref/katman_palet.json 47'de biter
        im.putpixel((i, 0), tuple(round(v * 255) for v in r))
    im.save(yol)


def rast(M, t):                                                                      # parça ortasından 0–1 sayı; k0 ve k1'in ortası birkaç mm ayrılsa da neredeyse aynı
    g = gur3(M, .9, t)
    x = (g[:, 0] * 1.7 + g[:, 1] * 2.3 + g[:, 2]) * 1.9
    return .5 + np.arcsin(np.sin(x)) / np.pi


def tasci(a, sec):
    """sec köşelerinin yalnız kendi üçgenleriyle bağlı parçaları (−1: seçilmeyen)"""
    w = bag(a["P"]); I = w[a["I"][sec[a["I"]].all(1)]]
    n = w.max() + 1
    g = coo_matrix((np.ones(len(I) * 2), (np.r_[I[:, 0], I[:, 1]], np.r_[I[:, 1], I[:, 2]])), (n, n))
    c = connected_components(g, False)[1][w]
    return np.where(sec, c, -1)


def geri(P, N, I, i, it, w, ti, pay=.003):
    """öne itilen harç, üstüne düştüğü hiçbir taş yüzünün önüne geçmez: geride duran taş varsa o üçgenin köşeleri geri alınır (yoksa taşın üstünde siyah kırık gibi harç üçgeni çıkıyordu)"""
    from scipy.spatial import cKDTree
    yer = np.full(len(P), -1); yer[i] = np.arange(len(i)); T = I[(yer[I] >= 0).all(1)]; H = yer[T]; T = T[it[H].max(1) > 1e-4]; H = yer[T]
    if not len(T):
        return it
    Q = P[ti]; Nq = N[ti]; ag = cKDTree(Q); it = it.copy(); IS = []
    for t, h in zip(T, H):
        A = P[t]; n = np.cross(A[1] - A[0], A[2] - A[0]); al = np.linalg.norm(n)
        if al < 1e-9:
            continue
        n = n / al; n = n if n @ N[t].sum(0) > 0 else -n; m = A.mean(0); j = np.array(ag.query_ball_point(m, np.linalg.norm(A - m, axis=1).max() + .06), int)
        if not len(j):
            continue
        q = Q[j]; de = (q - A[0]) @ n; o = (Nq[j] @ n > .6) & (de > -.004) & (de < .10)     # taşın ön yüz köşesi (derz içindeki arka kenar değil)
        q, de = q[o], de[o]
        if not len(q):
            continue
        e1, e2 = A[1] - A[0], A[2] - A[0]; r = q - A[0]; a11, a12, a22 = e1 @ e1, e1 @ e2, e2 @ e2; b1, b2 = r @ e1, r @ e2; dt = a11 * a22 - a12 * a12
        if dt < 1e-12:
            continue
        b = (a22 * b1 - a12 * b2) / dt; c = (a11 * b2 - a12 * b1) / dt; o = (b > -.08) & (c > -.08) & (b + c < 1.08)
        if o.any():
            IS.append((h, np.clip(np.stack([1 - b[o] - c[o], b[o], c[o]], 1), 0, 1), de[o]))
    for _ in range(12):
        en = 0.
        for h, B, de in IS:
            f = (B @ it[h] - (np.maximum(de, 0) - pay)).max()
            if f > 1e-4:
                it[h] = np.maximum(it[h] - f, 0); en = max(en, f)
        m = np.full(w.max() + 1, 9.); np.minimum.at(m, w, it); it = np.minimum(it, m[w])      # kaynaklı köşeler birlikte
        if en < 2e-4:
            break
    return it


def uygula(a, ad, grup, arazi=None):
    if grup == "ev" and yeni(a):                                                       # P4'ün yeni evi: taşının rengi, yontusu ve çatlağı kendinden (KARAR 6); burada yalnız derz gerçek harç olur
        O = a["O"].astype(int); k = O & 31; pal = (O >> 5) & 127
        O = np.where((k == 12) & (pal == 8), (O & ~0xFFF) | 7 | (53 << 5), O); C = a["C"].copy()
        # P4 sakin sıvayı kireç katmanı 2'yle, boyasız veriyor: o koca duvar "tek taş" sanılıp sarartılıyor, üstüne keski izi biniyordu (is gözünün çevresinde cetvelle kesilmiş açık leke). İki boyu da 1 m'yi geçen parça sıvadır → palet 70 (beyaz; gölgelendirici onu sıva sayar)
        q = tasci(a, (k == 2) & (pal == 0)); mq = q >= 0
        if mq.any():
            nq = q.max() + 1; lo, hi = np.full((nq, 3), 9e9), np.full((nq, 3), -9e9); np.minimum.at(lo, q[mq], a["P"][mq].astype(float)); np.maximum.at(hi, q[mq], a["P"][mq].astype(float)); siv = np.sort(hi - lo, 1)[:, 1] > 1.0
            gok = np.bincount(q[mq], C[mq, 0].astype(float), nq) / np.maximum(np.bincount(q[mq], minlength=nq), 1); w_ = mq & (siv & (gok < 62))[np.maximum(q, 0)]
            C[w_, :2] = (C[w_, :2] * .55).astype(np.uint8); C[w_, 3] = np.minimum(C[w_, 3] * .55, 120).astype(np.uint8)      # evin içi loş: açık kapıdan parlak pembe düz duvar görünüyordu (GOZ_P4_46 md. 3)
            w_ = mq & siv[np.maximum(q, 0)]; O[w_] |= 70 << 5; pal = (O >> 5) & 127; print("  tas_dil", ad, "kireç sıva", int(siv.sum()), "yüz")
        # evin eğriliği arka tahtaya işlememiş, kapının önündeki tahtaları koyu üçgen olarak deliyordu: 2 cm içeri
        Py = a["P"].copy(); q = tasci(a, (k == 14) & (pal == 34)); mq = q >= 0
        if mq.any():
            nq = q.max() + 1; lo, hi = np.full((nq, 3), 9e9), np.full((nq, 3), -9e9); np.minimum.at(lo, q[mq], Py[mq].astype(float)); np.maximum.at(hi, q[mq], Py[mq].astype(float)); d = hi - lo; kp = (d[:, 0] < .12) & (d[:, 1] > 1.2) & (d[:, 2] > .6)
            w_ = mq & kp[np.maximum(q, 0)]; Py[w_, 0] += np.sign(Py[w_, 0]) * .02; print("  tas_dil", ad, "kapı arkası", int(kp.sum()))
        c = tasci(a, np.isin(k, (0, 1, 2, 3)) & (pal == 0)); m = c >= 0                    # dökülen sıvanın altındaki taş sıvayla aynı renkteydi, "ince çizgiyle çerçevelenmiş çıkartma" okunuyordu (ara 12)
        if m.any():
            P = a["P"].astype(float); say = np.maximum(np.bincount(c[m]), 1); M = np.stack([np.bincount(c[m], P[m, j]) / say for j in range(3)], 1); r = rast(M, 81)
            p = np.select([r < .20, r < .30], [48, 49], 52); O[m] |= p[c[m]] << 5; C[m, 3] = np.clip(C[m, 3].astype(float) - 6 + 30 * (rast(M, 82) - .5)[c[m]], 40, 255)
        return {**a, "P": Py, "O": O.astype(a["O"].dtype), "C": C}
    P = a["P"].astype(float); k = kat(a); O = a["O"].astype(int); C = a["C"].copy(); Py = a["P"].copy(); ev = grup == "ev"
    pal = (O >> 5) & 127
    # --- taş
    sec = np.isin(k, (0, 1, 2, 3)) & (pal == 0); tas_no = None
    if sec.any():
        c = tas_no = tasci(a, sec); n = c.max() + 1; m = c >= 0; say = np.maximum(np.bincount(c[m], minlength=n), 1)
        M = np.stack([np.bincount(c[m], P[m, j], n) / say for j in range(3)], 1)
        en = np.full((n, 3), 9e9); ek = -en
        np.minimum.at(en, c[m], P[m]); np.maximum.at(ek, c[m], P[m])
        boy = (ek - en).max(1)
        kume = gur3(M, .16, 71)[:, 0] * .10                                          # koyular yer yer öbeklenir
        r, t = np.clip(rast(M, 72) + kume, 0, 1), rast(M, 73)
        p = np.select([r < .10, r < .14, r < .20, r < .46, r < .68], [48, 49, 50, 51, 52], 0)
        ust = np.zeros(n, bool); ust[c[m]] = k[m] == 2; ust0 = ust.copy(); ust &= np.bincount(c[m], C[m, 3], n) / say > 85; p = np.where(ust & np.isin(p, (0, 51)), 52, np.where(ust0 & np.isin(p, (0, 49)), 50, p))       # en açık katman (2) tek başına bembeyaz sırıtıyordu (ara 9)
        if ev:
            p = np.where((p == 48) & (t < .4), 52, p)
        p = np.where((p == 48) & (boy > .75) & (M[:, 1] < 3), 52, p)                # göz hizasındaki iri taş gölgede çamur gibi kararıyordu (ara 9, kamera 3)
        p = np.where((boy > 3.2) | (say < 5), 0, p)
        p2 = ad.startswith(("kule", "sur_kol"))                                         # P2 2ad55c02'den beri kendi taş rengini KARAR 6'ya göre veriyor: burada yalnız açık/orta ayrımı kalır
        if p2:
            p = np.where(np.isin(p, (48, 49, 50)), 0, p)
        # P1 2901d684'ten beri katman 1 mavi-gri taşın kendisi: eski parçalarda (P3, P4) her üç taştan biriydi, sekizde bire iner; kalanı sıcak paletle yarı mavi
        mavi = np.zeros(n, bool); mavi[c[m]] = k[m] == 1; dnm = mavi & (p2 | (rast(M, 75) < .30)) & (p != 48)
        p = np.where(dnm & np.isin(p, (0, 49)), 51, p); g = m.copy(); g[m] = (mavi & ~dnm)[c[m]]; O[g] &= ~31
        O[m] = O[m] | (p[c[m]] << 5)
        C[m, 3] = np.clip(C[m, 3].astype(float) + ((t - .5) * (12 if p2 else 34 if not ev else 28) - 6 * ust)[c[m]], 48, 255)
        if not ev:                                                                     # her taş kendi yüzüne bakar (3–6°): uzaktan duvar çizgili kâğıt gibi düzdü (ara 11); ışık taş taş değişir, üçgen eklenmez
            e = np.stack([rast(M, 76), rast(M, 77), rast(M, 78)], 1) - .5; iri = (boy > .16) & (boy < 3.2); N = a["N"].astype(float); Y = (e * iri[:, None])[c[m]]; Y -= (Y * N[m]).sum(1)[:, None] * N[m]
            N[m] += .24 * Y; N[m] /= np.linalg.norm(N[m], axis=1)[:, None]; a = {**a, "N": N.astype(a["N"].dtype)}
    if grup == "kapi":                                                                 # kanadın altındaki mermer mil taşı bembeyaz levha gibiydi: isli, basılmış taş
        m = (k == 4) & (pal == 0) & (P[:, 1] < .4)
        O[m] = O[m] | (48 << 5); C[m, 2] = np.maximum(C[m, 2], 120)
        if tas_no is not None:                                                         # kanatla söve arasındaki 2–14 cm'lik dönüş taşı: ışıkta soluk şerit gibi sırıtıyordu; derz gölgesindedir (ara 10)
            w_ = bag(a["P"]); c_ = tasci(a, np.isin(k, (0, 1, 2, 3))); s_ = c_ >= 0; n_ = c_.max() + 1; lo = np.full((n_, 3), 9.); hi = -lo; np.minimum.at(lo, c_[s_], P[s_]); np.maximum.at(hi, c_[s_], P[s_])
            dar = (np.sort(hi - lo, 1)[:, 1] < .15) & (np.abs(lo[:, 0] + hi[:, 0]) / 2 < 2.68) & (np.abs(lo[:, 0] + hi[:, 0]) / 2 > 2.45) & (hi[:, 1] < 2.4); m = s_ & dar[np.maximum(c_, 0)]
            O[m] = (O[m] & ~0xFE0) | (48 << 5); C[m, :2] = (C[m, :2] * .5).astype(np.uint8); C[m, 2] = 150; C[m, 3] = 60
    m = (k == 1) & np.isin(pal, (2, 4)) & ad.startswith(("kule", "sur_kol"))               # P2'nin koyu taşı katman 1 × palet 2: gölgede petrol yeşili okunuyordu; aynı koyuluk, sıcak katman
    O[m] &= ~31
    m = (k == 8) & (pal == 0) & ad.startswith(("kule", "sur_kol")); O[m] |= 52 << 5            # duvardaki düz taş (katman 8) gölgede leylak kaçıyordu
    # --- tuğla
    sec = np.isin(k, (5, 6)) & (pal == 0)
    if sec.any():
        c = tasci(a, sec); n = c.max() + 1; m = c >= 0; say = np.maximum(np.bincount(c[m], minlength=n), 1)
        M = np.stack([np.bincount(c[m], P[m, j], n) / say for j in range(3)], 1)
        p = 54 + np.minimum((rast(M * 2.1, 74) * 5).astype(int), 4)
        O[m] = O[m] | (p[c[m]] << 5)
    if not ev and ad.startswith(("kule", "kapi", "sur_kol")):
        m = (k == 31) & (pal == 0)
        O[m] = O[m] | (59 << 5)
    # --- harç: renk ve derinlik. Taşın ÖNÜNDE duran katman 7 (eski sıva kalıntısı) harç değildir: olduğu gibi kalır
    h = (k == 7) & (pal == 0)
    T = np.isin(k, (0, 1, 2, 3, 5, 6))
    if h.any() and T.sum() > 50:
        from scipy.spatial import cKDTree
        N = a["N"].astype(float); i = np.where(h)[0]; ti = np.where(T)[0]
        dd, j = cKDTree(P[ti]).query(P[i], 24, distance_upper_bound=.75)
        ok = np.isfinite(dd); q = ti[np.minimum(j, len(ti) - 1)]
        ok &= np.einsum("ijk,ik->ij", N[q], N[i]) > .80
        on = np.einsum("ijk,ik->ij", P[q] - P[i][:, None], N[i])                       # taş yüzü harcın kaç m önünde
        ham = np.where(ok & (np.abs(on) < .10), on, np.nan)
        say = np.isfinite(ham).sum(1); var = say >= 5
        ort = np.zeros(len(i)); ort[var] = np.nanmedian(ham[var], axis=1)
        c = tasci(a, h)[i]; _, c = np.unique(c, return_inverse=True); c = c.reshape(-1)
        sn = np.bincount(c, np.where(var, ort, 0)) / np.maximum(np.bincount(c, var.astype(float)), 1)
        kal = (sn < -.002)[c] & (not ev)                                                    # kalıntı
        O[i[~kal]] |= 53 << 5
        if not ad.endswith("_k2"):
            on = np.where(ham > -.004, ham, np.nan); var = (np.isfinite(on).sum(1) >= 5) & ~kal
            oy = np.zeros(len(i)); oy[var] = np.nanpercentile(on[var], 35, axis=1)
            it = np.clip(oy - .018, 0, .030)
            w = bag(a["P"])[i]; sw = np.bincount(w, it); sw /= np.maximum(np.bincount(w), 1)      # kaynaklı köşeler birlikte gider
            it = geri(P, N, a["I"], i, sw[w], bag(a["P"])[i], np.where(T & (~np.isin(k, (5, 6))))[0])
            # dış köşede harcın iki yüzü birden öne gelir (N·d = it, kaynaklı köşe başına en küçük kareler): tek tek itilince köşe yerinde kalıyor, duvar ucu basamak basamak görünüyordu
            nw = w.max() + 1; A = np.zeros((nw, 3, 3)); b_ = np.zeros((nw, 3)); np.add.at(A, w, N[i][:, :, None] * N[i][:, None, :]); np.add.at(b_, w, N[i] * it[:, None])
            A += np.eye(3) * (.02 * np.bincount(w)[:, None, None] + 1e-9); D = np.linalg.solve(A, b_[:, :, None])[:, :, 0]; bo = np.linalg.norm(D, axis=1, keepdims=True); D *= np.minimum(1, .034 / np.maximum(bo, 1e-9))
            Py[i] = (P[i] + D[w]).astype(Py.dtype)
            print("  harç", ad, "itilen %d/%d ort %.1f mm, kalıntı %d" % ((it > .001).sum(), len(i), 1000 * it[it > .001].mean() if (it > .001).any() else 0, kal.sum()))
    # --- akıntı ve dip nemi (sur, kapı)
    if not ev:
        N = a["N"].astype(float); dik = np.abs(N[:, 1]) < .75; tm = np.isin(k, (0, 1, 2, 3, 5, 6, 7, 31)) & dik
        x = P[:, 0] + P[:, 2]
        dal = lambda f, t: .5 + .5 * np.sin(x * f + t) * np.sin(x * f * .37 + 1.7 * t)
        kir = np.zeros(len(P))
        for y, g, boy in UST(P):
            d = y - P[:, 1]
            kir = np.maximum(kir, np.where((d > 0) & (d < boy * 2), g * np.exp(-np.maximum(d, 0) / (boy * .55)) * (.25 + .75 * dal(2.3, y)), 0))
        ic = (np.abs(P[:, 0]) < 2.6) & (P[:, 1] < 6.5)                                # geçit içi yağmur görmez
        kir[ic] *= .25
        C[tm, 2] = np.clip(np.maximum(C[tm, 2], C[tm, 2] * .6 + 255 * kir[tm]), 0, 215)
        if arazi is not None:
            yer = np.maximum(arazi(P[:, 0], P[:, 2]), 0) if ad != "kapi_dis" else np.zeros(len(P))
            e = P[:, 1] - np.where(np.abs(P[:, 0]) < 9.5, 0, yer)
            u = np.clip(1 - e / (.45 + .45 * dal(1.7, 3.)), 0, 1) * tm * (e > -.3)
            nm = np.maximum((O >> 12) & 63, (u * 14).astype(int))
            nm = np.where(np.isin(k, (18, 19, 20)), nm, np.rint(nm * .62).astype(int))      # P1'in yeni nemi daha koyu ve yosunlu
            O = (O & ~(63 << 12)) | (nm << 12)
            m = tm & (e < 1.3); C[m, 2] = (C[m, 2] * (.55 + .35 * np.clip(e[m] / 1.3, 0, 1))).astype(np.uint8)      # dipte nem bandı var, kir ayrıca karartmasın
        # --- sıra eğriliği
        s = np.clip((P[:, 1] - .15) / 1.2, 0, 1)
        Py[:, 1] += (s * (.0085 * np.sin(x * .83 + .6 * np.sin(P[:, 1] * .7)) + .0045 * np.sin(x * 2.9 + P[:, 1] * 1.3) + .0020 * np.sin(x * 9.1 + P[:, 1] * 3.1))).astype(Py.dtype)
    else:
        nm = (O >> 12) & 63; O = np.where(np.isin(k, (18, 19, 20)), O, (O & ~(63 << 12)) | (np.rint(nm * .6).astype(int) << 12))
    if ad.startswith("kule_alt"):                                                      # ara geçit: karşısındaki badanalı duvar ışığı geri verir (2,3 m); taş çamur gibi kararıyordu (ara 10, kamera 3)
        m = (np.abs(P[:, 0]) > 2.9) & (np.abs(P[:, 0]) < 8.5) & (P[:, 1] < 4.5) & (a["N"][:, 2] < -.3) & (P[:, 2] < -3.6)
        C[m, :2] = np.clip(C[m, :2] * 1.30, 0, 255).astype(np.uint8)
    a = {**a, "P": Py, "C": C, "O": O.astype(a["O"].dtype)}
    if tas_no is None or not ad.endswith("_k0"):
        return a
    a, tas_no = yontu.tas(a, tas_no, ad) if not ev else yontu.kiris(*yontu.tas(a, tas_no, ad))                                               # göze yakın taşta gerçek kabartı (ara 10)
    return catlak.ekle(a, tas_no, rast)


def UST(P):
    """suyun aktığı kotlar: (y, güç, iz boyu m)"""
    kule = np.abs(P[:, 0]).max() > 5.3
    return [(18.3, .62, 2.6), (12.1, .55, 1.8), (9.2, .30, .9), (6.6, .32, .9)] if kule else [(12.1, .60, 2.2), (9.6, .30, .9), (6.6, .32, .9)]


def bez(a, ad):
    """sancak ve yer bezi: temiz, parlak tek renk yerine boyası sönmüş, tozlu kumaş"""
    O = a["O"].astype(int); C = a["C"].astype(float); P = a["P"].astype(float); pal = (O >> 5) & 127
    for e, y in ((44, 60), (45, 61), (46, 62)):
        O = np.where(pal == e, (O & ~0xFE0) | (y << 5), O)
    if ad.startswith("yol"):                                                           # yerde: kenarına çamur, sırtına toz
        g = gur3(P, 1.3, 81)
        C[:, 2] = np.clip(C[:, 2] + 45 * np.clip(g[:, 0], -.6, 1.2) + 30, 0, 235)
        C[:, 3] = np.clip(C[:, 3] * .6 + 60 + 26 * g[:, 1], 40, 200)
    return {**a, "O": O.astype(a["O"].dtype), "C": np.rint(C).astype(np.uint8)}

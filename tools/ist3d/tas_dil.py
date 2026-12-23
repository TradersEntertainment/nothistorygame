# tas_dil.py — KARAR 6: şehrin taşı Haliç suruyla aynı dilde (P6'nın yerleştirme payı). Ağ biçimi ekiplerindir; burada yalnız taş başına renk, harcın derinliği, kir ve nem yazılır.
#  tas: %12 koyu, %8 mavi-gri, %6 pas, %22 sıcak, %18 orta; komşu taşın tonu belirgin ayrılır. Renk palet ekinden (48–61, `palet_ek`), katman dokusuna dokunulmaz.
#  harc: yüzü taşın en çok 1,2 cm gerisinde, taştan koyu. tugla: beş koyu ton.
#  sira: sıralar ±1 cm eğrilir (yerin yavaş fonksiyonu; komşu ağlarda aynı).
#  iz: konsol, diş dibi ve kuşak altından inen akıntı kiri; dipte 60 cm nem. Akıntının ince teli gölgelendiricide.
# Ekip kendi parçasında aynısını yapınca (P1 harç/tuğla rengi, P2–P4 ton) ilgili satır kalkar.
import numpy as np
import catlak
from ev_ince import bag, gur3, kat
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

EK = {48: (.735, .69, .625), 49: (.79, .81, .815), 50: (.93, .845, .73), 51: (1., .965, .90), 52: (.885, .85, .785),       # taş: koyu, mavi-gri, pas, sıcak, orta
      53: (.70, .67, .64),                                                                                             # harç
      54: (.80, .70, .68), 55: (.64, .58, .58), 56: (.92, .80, .68), 57: (.72, .60, .54), 58: (.56, .50, .50), 59: (.80, .73, .70),     # tuğla beş ton; 59: uzak sayfadaki kuşak
      60: (.545, .175, .155), 61: (.255, .355, .225), 62: (.245, .285, .355)}                                          # bez: güneşte solmuş, isli kırmızı, yeşil, mavi (44, 45, 46 yerine)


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


def uygula(a, ad, grup, arazi=None):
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
        p = np.select([r < .12, r < .20, r < .26, r < .48, r < .66], [48, 49, 50, 51, 52], 0)
        if ev:
            p = np.where((p == 48) & (t < .4), 52, p)
        p = np.where((boy > 3.2) | (say < 5), 0, p)
        O[m] = O[m] | (p[c[m]] << 5)
        C[m, 3] = np.clip(C[m, 3].astype(float) + ((t - .5) * (46 if not ev else 34))[c[m]], 0, 255)
    if grup == "kapi":                                                                 # kanadın altındaki mermer mil taşı bembeyaz levha gibiydi: isli, basılmış taş
        m = (k == 4) & (pal == 0) & (P[:, 1] < .4)
        O[m] = O[m] | (48 << 5); C[m, 2] = np.maximum(C[m, 2], 120)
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
            it = np.clip(oy - .012, 0, .030)
            w = bag(a["P"])[i]; sw = np.bincount(w, it); sw /= np.maximum(np.bincount(w), 1)      # kaynaklı köşeler birlikte gider
            Py[i] = (P[i] + sw[w][:, None] * N[i]).astype(Py.dtype)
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
            nm = np.maximum((O >> 12) & 63, (u * 30).astype(int))
            O = (O & ~(63 << 12)) | (nm << 12)
        # --- sıra eğriliği
        s = np.clip((P[:, 1] - .15) / 1.2, 0, 1)
        Py[:, 1] += (s * (.0085 * np.sin(x * .83 + .6 * np.sin(P[:, 1] * .7)) + .0045 * np.sin(x * 2.9 + P[:, 1] * 1.3) + .0020 * np.sin(x * 9.1 + P[:, 1] * 3.1))).astype(Py.dtype)
    a = {**a, "P": Py, "C": C, "O": O.astype(a["O"].dtype)}
    return catlak.ekle(a, tas_no, rast) if tas_no is not None and ad.endswith("_k0") else a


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

#!/usr/bin/env python3
# W19-K1 stüdyo çözümlemesi (tests/_w19k1/gecis.gd CSV'si). Kullanım: gecis_olc.py <kol.csv> [senaryo]
# El hızı: göğse (iki omuzun ortası) göre, kişinin kendi uzayında; iki elin büyüğü (m/sn) ve kare başı yer değiştirme (cm).
# Ayak kayması: ayak bileği temas boyunca (o pencerenin en alçak yüksekliğinin 1,5 cm içinde, en az 3 kare) dünya yatayında
# temas başından en çok uzaklaşma (cm); ayakta duranda pencere boyunca bileğin yatay kayması.
import sys, csv, collections
import numpy as np


def oku(yol):
    kisi = collections.OrderedDict()
    for r in csv.DictReader(open(yol)):
        kisi.setdefault(r["model"] + "#" + r["rol"] + "#" + str(len([k for k in kisi if k.startswith(r["model"] + "#" + r["rol"])])), None)
    return kisi


def yukle(yol):
    satir = list(csv.DictReader(open(yol)))
    # Aynı model birden çok kez olabilir (salınım): kare başına sıra ile ayır
    kisiler = collections.OrderedDict()
    onceki_k = None
    sira = 0
    for r in satir:
        k = int(r["k"])
        if k != onceki_k:
            sira = 0
            onceki_k = k
        ad = "%s#%d" % (r["model"], sira)
        sira += 1
        kisiler.setdefault(ad, []).append(r)
    return kisiler


def v3(rs, p):
    return np.array([[float(r[p + c]) for c in "xyz"] for r in rs])


def seri(rs):
    t = np.array([float(r["t"]) for r in rs])
    H = {y: v3(rs, "h" + y) for y in "LR"}
    E = {y: v3(rs, "e" + y) for y in "LR"}
    S = {y: v3(rs, "s" + y) for y in "LR"}
    F = {y: v3(rs, "f" + y) for y in "LR"}
    n = len(rs)
    hiz = np.full(n, np.nan)
    sic = np.full(n, np.nan)
    for i in range(1, n):
        dt = t[i] - t[i - 1]
        if dt <= 1e-5:
            continue
        d = max(np.linalg.norm(H[y][i] - H[y][i - 1]) for y in "LR")
        hiz[i] = d / dt
        sic[i] = d * 100.0
    w2 = np.array([float(r["w2"]) for r in rs])
    return dict(t=t, H=H, E=E, S=S, F=F, hiz=hiz, sic=sic, w2=w2,
                talk=np.array([int(r["talk"]) for r in rs]), lock=np.array([int(r["lock"]) for r in rs]),
                v=np.array([float(r["v"]) for r in rs]), esb=np.array([float(r["esb"]) for r in rs]),
                fidl=np.array([float(r["fidl"]) for r in rs]), fidk=np.array([int(r["fidk"]) for r in rs]),
                ra=np.array([float(r["ra_x"]) for r in rs]), la=np.array([float(r["la_x"]) for r in rs]),
                elbas=np.array([float(r.get("elbas", "9")) for r in rs]), anim=[r["anim"] for r in rs])


def pen(s, t0, t1):
    return (s["t"] >= t0) & (s["t"] <= t1)


def tepe(s, t0, t1):
    m = pen(s, t0, t1)
    if not m.any():
        return (np.nan, np.nan, np.nan)
    h = np.where(m, s["hiz"], -1)
    j = int(np.nanargmax(h))
    return (s["hiz"][j], np.nanmax(np.where(m, s["sic"], -1)), s["t"][j])


def ayak_dur(s, t0, t1):
    # Ayakta duranda bileğin yatay kayması (cm): pencere boyunca başlangıca göre en çok
    m = pen(s, t0, t1)
    en = 0.0
    for y in "LR":
        f = s["F"][y][m]
        if len(f) < 2:
            continue
        d = np.linalg.norm((f - f[0])[:, [0, 2]], axis=1)
        en = max(en, float(d.max()))
    return en * 100.0


def ayak_temas(s, t0, t1):
    # Yürüyende basan ayağın temas boyunca kayması (cm): [en çok, ortanca, temas sayısı]
    m = pen(s, t0, t1)
    kay = []
    for y in "LR":
        f = s["F"][y][m]
        if len(f) < 4:
            continue
        miny = f[:, 1].min()
        bas = -1
        for i in range(len(f) + 1):
            yer = i < len(f) and f[i, 1] < miny + 0.015
            if yer and bas < 0:
                bas = i
            elif not yer and bas >= 0:
                if i - bas >= 3:
                    p0 = f[bas]
                    kay.append(max(np.linalg.norm((f[j] - p0)[[0, 2]]) for j in range(bas, i)))
                bas = -1
    if not kay:
        return (np.nan, np.nan, 0)
    return (max(kay) * 100.0, float(np.median(kay)) * 100.0, len(kay))


def gecisler(s):
    # Katman geçişleri (0 < w2 < 1 süren kareler, bir önceki ve sonraki kare dahil): [t0, t1, yön, ayak yer değiştirme cm,
    # ayak tepe hızı cm/sn, el tepe m/sn]
    w = s["w2"]
    t = s["t"]
    out = []
    i = 1
    n = len(w)
    while i < n:
        if 0.0 < w[i] < 1.0 or (w[i] != w[i - 1] and (w[i] in (0.0, 1.0))):
            a = i - 1
            j = i
            while j + 1 < n and 0.0 < w[j] < 1.0:
                j += 1
            b = min(j, n - 1)
            yon = "1>2" if w[b] > w[a] else "2>1"
            dmax = 0.0
            vmax = 0.0
            for y in "LR":
                f = s["F"][y]
                dmax = max(dmax, float(np.linalg.norm((f[b] - f[a])[[0, 2]])))
                for k in range(a + 1, b + 1):
                    dt = t[k] - t[k - 1]
                    if dt > 1e-5:
                        vmax = max(vmax, float(np.linalg.norm((f[k] - f[k - 1])[[0, 2]])) / dt)
            out.append((t[a], t[b], yon, dmax * 100.0, vmax * 100.0, float(np.nanmax(s["hiz"][a + 1:b + 1])) if b > a else np.nan))
            i = b + 1
        else:
            i += 1
    return out


def ayak_kayma(s, t0, t1):
    # Yerdeki ayağın kayması: her karede alçaktaki ayak (pencerenin en alçak yüksekliğinin 1,5 cm içindeyse) yerde sayılır;
    # o karede (önceki kareye göre) dünya yatayında yer değiştirmesi kaymadır. [toplam cm, cm/sn, tek kare en çok cm]
    m = np.where(pen(s, t0, t1))[0]
    if len(m) < 2:
        return (np.nan, np.nan, np.nan)
    miny = min(s["F"]["L"][m][:, 1].min(), s["F"]["R"][m][:, 1].min())
    top = 0.0
    en = 0.0
    for i in m[1:]:
        y = "L" if s["F"]["L"][i][1] <= s["F"]["R"][i][1] else "R"
        if s["F"][y][i][1] > miny + 0.015 or s["F"][y][i - 1][1] > miny + 0.015:
            continue
        d = float(np.linalg.norm((s["F"][y][i] - s["F"][y][i - 1])[[0, 2]]))
        top += d
        en = max(en, d)
    sure = s["t"][m[-1]] - s["t"][m[0]]
    return (top * 100.0, top * 100.0 / max(sure, 1e-6), en * 100.0)


def kol_aci(s, y, m):
    # Üst kol (omuz->dirsek) kişinin uzayında: yana açılma (önden, derece; dışa +) ve öne-arka (yandan, öne +)
    u = s["E"][y][m] - (s["S"][y][m] - (s["S"]["L"][m] + s["S"]["R"][m]) * 0.5)
    isaret = 1.0 if (s["S"][y][m][:, 0] - (s["S"]["L"][m][:, 0] + s["S"]["R"][m][:, 0]) * 0.5).mean() > 0 else -1.0
    abd = np.degrees(np.arctan2(u[:, 0] * isaret, -u[:, 1]))
    fwd = np.degrees(np.arctan2(u[:, 2], -u[:, 1]))
    return abd, fwd


def periyot(t, x):
    x = x - x.mean()
    z = [t[i - 1] + (t[i] - t[i - 1]) * (-x[i - 1]) / (x[i] - x[i - 1]) for i in range(1, len(x)) if x[i - 1] < 0 <= x[i]]
    if len(z) < 2:
        return np.nan
    return float(np.median(np.diff(z)))


def konus(K):
    print("== konus: satır başı/sonu (göğse göre el; tepe m/sn, kare başı en çok cm @t) ve ayakta ayak kayması (cm)")
    pencere = [("bas1", 2.0, 3.2), ("son1", 5.0, 8.0), ("bas2", 9.0, 10.2), ("bosluk", 11.5, 12.85), ("son3", 14.0, 16.9)]
    ozet = collections.defaultdict(list)
    for ad, rs in K.items():
        s = seri(rs)
        sat = "  %-16s" % ad
        for p, a, b in pencere:
            hz, sc, tt = tepe(s, a, b)
            ozet[p].append(hz)
            sat += " %s %.2f/%.1f@%.2f" % (p, hz, sc, tt)
        # Katman 1'e varış (w2=0) satır sonundan sonra kaç sn
        for p, a, b in [("son1", 5.0, 9.0), ("son3", 14.0, 16.9)]:
            m = pen(s, a, b) & (s["w2"] <= 0.0)
            sat += " %s_k1=%s" % (p, ("%.2f" % (s["t"][m][0] - a)) if m.any() else "-")
        # stamp el tepesi: göğse göre el y'nin en büyüğü (sağ/sol hangisi kalktıysa)
        m = pen(s, 17.0, 19.5)
        st = max(s["H"]["L"][m][:, 1].max(), s["H"]["R"][m][:, 1].max())
        ozet["stamp"].append(st)
        sat += " stamp_y=%.3f" % st
        hz, sc, tt = tepe(s, 20.0, 24.0)
        ozet["wave"].append(hz)
        sat += " wave %.2f/%.1f@%.2f" % (hz, sc, tt)
        print(sat)
        g = gecisler(s)
        print("     gecisler: " + "; ".join("%.2f-%.2f %s ayak %.1fcm tepe %.0fcm/sn el %.2f" % x for x in g if x[0] < 17.0))
    for p in ozet:
        v = np.array(ozet[p])
        print("  OZET %-7s med %.3f max %.3f" % (p, np.nanmedian(v), np.nanmax(v)))
    # Ayakta (v < 0,1) ayak bileğinin tek karede yatay sıçraması > 4 cm: katman sınıfına göre (0 / geçiş / 2), 0-16,9 sn
    sinif = collections.Counter()
    sure = collections.Counter()
    for ad, rs in K.items():
        s = seri(rs)
        for i in range(1, len(rs)):
            if s["t"][i] > 16.9 or s["v"][i] > 0.1:
                continue
            w = s["w2"][i]
            c = "k1" if w <= 0.0 else ("k2" if w >= 1.0 else "gecis")
            sure[c] += 1
            d = max(np.linalg.norm((s["F"][y][i] - s["F"][y][i - 1])[[0, 2]]) for y in "LR")
            if d > 0.04:
                sinif[c] += 1
    print("  AYAK tek kare > 4 cm (ayakta): " + " ".join("%s %d/%d kare" % (c, sinif[c], sure[c]) for c in ("k1", "gecis", "k2")))


def yuru(K):
    print("== yuru: yürürken konuşma (3,3-6,0), konuşma->yürüme (8,0-9,5); kol periyodu sn, yana açılma (min-max), öne pp, w2")
    for ad, rs in K.items():
        s = seri(rs)
        for etk, a, b in [("yuru", 1.8, 3.0), ("yuru_konus", 3.6, 6.0), ("yuru2", 9.3, 11.0)]:
            m = pen(s, a, b)
            sat = "  %-16s %-10s w2 med %.2f max %.2f" % (ad, etk, np.median(s["w2"][m]), s["w2"][m].max())
            for y in "LR":
                abd, fwd = kol_aci(s, y, m)
                sat += " | %s per %.2f yana %.0f..%.0f pp %.0f" % (y, periyot(s["t"][m], fwd), abd.min(), abd.max(), fwd.max() - fwd.min())
            hz, sc, tt = tepe(s, a, b)
            km = ayak_temas(s, a, b)
            ak = ayak_kayma(s, a, b)
            sat += " | el tepe %.2f/%.1f | temas kay en %.1f ort %.1f n=%d | yerdeki ayak %.1f cm %.1f cm/sn tek %.1f" % (
                hz, sc, km[0], km[1], km[2], ak[0], ak[1], ak[2])
            print(sat)
        g = gecisler(s)
        print("  %-16s gecisler: " % ad + "; ".join("%.2f-%.2f %s ayak %.1fcm tepe %.0fcm/sn el %.2f" % x for x in g))
        for etk, a, b in [("konus_bas", 3.0, 3.6), ("durus", 6.0, 7.5), ("konus_son", 8.0, 8.3), ("kon>yuru", 8.0, 9.5), ("durus2", 11.0, 12.5)]:
            hz, sc, tt = tepe(s, a, b)
            km = ayak_temas(s, a, b)
            m = pen(s, a, b)
            ak = ayak_kayma(s, a, b)
            print("  %-16s %-10s el tepe %.2f/%.1f@%.2f w2 %.2f..%.2f | yerdeki ayak %.1f cm %.1f cm/sn tek %.1f" % (
                ad, etk, hz, sc, tt, s["w2"][m].min(), s["w2"][m].max(), ak[0], ak[1], ak[2]))


def kipir(K):
    print("== kipir: zorla 'başını kaşır' 1,0 ve 6,0 sn (2 sn); el tepe m/sn, kare başı cm, eşya-baş ve el-baş en az (m), tür")
    for ad, rs in K.items():
        s = seri(rs)
        for a in (1.0, 6.0):
            hz, sc, tt = tepe(s, a, a + 2.6)
            m = pen(s, a, a + 2.6)
            e = s["esb"][m]
            e = e[e >= 0]
            print("  %-22s t=%.1f tur=%s el tepe %.2f/%.1f@%.2f esya-bas %s el-bas %.3f w2 %.2f" % (
                ad, a, sorted(set(s["fidk"][m].tolist())), hz, sc, tt, ("%.3f" % e.min()) if len(e) else "-",
                s["elbas"][m].min(), s["w2"][m].min()))


def salinim(K):
    print("== salinim: bebek kol x (arm_r/arm_l) dizileri, 2-24 sn; kişiler arası ve sağ-sol korelasyon")
    X = []
    for ad, rs in K.items():
        s = seri(rs)
        m = pen(s, 2.0, 24.0)
        X.append((ad, s["ra"][m], s["la"][m], s["fidl"][m] <= 0.0))
        print("  %-18s sag std %.3f sol std %.3f sag-sol r=%.2f fid=%d" % (ad, s["ra"][m].std(), s["la"][m].std(),
              np.corrcoef(s["ra"][m], s["la"][m])[0, 1], int((s["fidl"][m] > 0).sum())))
    n = min(len(x[1]) for x in X)
    rr = []
    for i in range(len(X)):
        for j in range(i + 1, len(X)):
            for yi in (1, 2):
                rr.append(np.corrcoef(X[i][yi][:n], X[j][yi][:n])[0, 1])
    rr = np.abs(np.array(rr))
    print("  kisiler arasi |r|: ort %.2f med %.2f max %.2f (n=%d)" % (rr.mean(), np.median(rr), rr.max(), len(rr)))
    # Yalnız salınım: ikisinin de kıpırdanmadığı kareler (kıpırdanma rastgele, eşzamanlı salınımı örter)
    rr = []
    for i in range(len(X)):
        for j in range(i + 1, len(X)):
            b = X[i][3][:n] & X[j][3][:n]
            if b.sum() < 30:
                continue
            for yi in (1, 2):
                rr.append(np.corrcoef(X[i][yi][:n][b], X[j][yi][:n][b])[0, 1])
    rr = np.abs(np.array(rr))
    if len(rr):
        print("  yalniz salinim |r|: ort %.2f med %.2f max %.2f (n=%d)" % (rr.mean(), np.median(rr), rr.max(), len(rr)))


if __name__ == "__main__":
    K = yukle(sys.argv[1])
    sn = sys.argv[2] if len(sys.argv) > 2 else "konus"
    {"konus": konus, "yuru": yuru, "kipir": kipir, "salinim": salinim}[sn](K)

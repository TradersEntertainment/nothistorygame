#!/usr/bin/env python3
"""G35 ağız ölçüsü (GOZ_A43_2 madde 2 ve 5), GLB'den, oyun açılmadan. Birim: gerçek mm (1 mm = 0,00056 model birimi).
  python3 tools/agiz35/olcu43.py [model…] [--glb=<dizin>/y_%s.glb] [--tablo]
kayma : iki ağız köşesinin orta noktasının, burun ucundan çeneye inen çizgiden yanal sapması; bütün şekillerdeki en büyüğü.
        Burun ve çene ortası yüzeyin yatay kesitinden: en ileri noktanın 6 mm gerisindeki iki yanın ortası (tek köşeye bağlı değil).
14°   : aynı nokta yakın çekimin 14° yan bakışında, çizgiye göre: yayvan e ile büzük u arasında ağız ortası ekranda kaç mm oynuyor
cene  : tam "a"da iç dudak aralığı, çene ucunun inişi, oranı (sakallıda çene ucu = sakalın çene hizası)
biyik : u'da bıyığın ağız köşesi dışında kalan yarısının ortası, köşenin içe gelişinin yüzde kaçı kadar toplanıyor
14° ayrıntı: +sağ; e ve u'nun çizgiden sapması ayrı ayrı (e'de köşeler yanakta, derindedir: yandan bakışta doğal olarak kayar)"""
import json, os, sys
import numpy as np
B = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, B)
import sekil  # noqa: E402
import yuzey  # noqa: E402,F401  (glb yolunu ekler)
from glb import acc, oku  # noqa: E402

AY = json.load(open(os.path.join(B, "ayar.json"))); MM = 1 / 0.00056
KAL = next((a[6:] for a in sys.argv if a.startswith("--glb=")), os.path.join(B, "..", "..", "assets", "models", "g", "kadro", "%s.glb"))


def fark(j, b, i, n):
    ac = j["accessors"][i]
    D = acc(j, b, i).astype(float).copy() if "bufferView" in ac else np.zeros((n, 3))
    if "sparse" not in ac:
        return D
    sp = ac["sparse"]; bv = j["bufferViews"][sp["indices"]["bufferView"]]; t = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32}[sp["indices"]["componentType"]]
    ix = np.frombuffer(bytes(b), t, sp["count"], bv.get("byteOffset", 0) + sp["indices"].get("byteOffset", 0)); bv = j["bufferViews"][sp["values"]["bufferView"]]
    D[ix] = np.frombuffer(bytes(b), np.float32, sp["count"] * 3, bv.get("byteOffset", 0) + sp["values"].get("byteOffset", 0)).reshape(-1, 3)
    return D


def onyuz(P, I, a, n=240, yari=0.075):
    """önden derinlik haritası x(t, s), ızgara"""
    Z = np.full((n, n), -9.0); s, t = (P[:, 2] - a["z0"] + yari) / (2 * yari) * n, (P[:, 1] - a["y0"] + yari) / (2 * yari) * n
    for tr in I:
        x, y = s[tr], t[tr]
        if x.max() < 0 or x.min() > n or y.max() < 0 or y.min() > n or P[tr, 0].max() < 0.02:
            continue
        x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 2, n), max(int(y.min()), 0), min(int(y.max()) + 2, n)
        de = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
        if x1 <= x0 or y1 <= y0 or abs(de) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        w1 = ((X - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (Y - y[0])) / de; w2 = ((x[1] - x[0]) * (Y - y[0]) - (X - x[0]) * (y[1] - y[0])) / de; w0 = 1 - w1 - w2
        z = np.where((w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6), w0 * P[tr[0], 0] + w1 * P[tr[1], 0] + w2 * P[tr[2], 0], -9.0)
        Z[y0:y1, x0:x1] = np.maximum(Z[y0:y1, x0:x1], z)
    g = (np.arange(n) + 0.5) / n * 2 * yari - yari
    return Z, g


def orta(Z, g, t0, t1, geri):
    """t0..t1 satırlarında en ileri satırın iki yanı, en ileri noktanın geri kadar arkasında: (orta s, t, x)"""
    r = np.nonzero((g > t0) & (g < t1))[0]; m = np.abs(g) < 0.045
    k = r[np.argmax(np.where(m, Z[r], -9).max(1))]; son = []
    for i in (k - 1, k, k + 1):
        z = np.where(m, Z[i], -9); p = int(np.argmax(z)); L = z[p] - geri; a = p
        while a > 0 and z[a] > L:
            a -= 1
        c = p
        while c < len(g) - 1 and z[c] > L:
            c += 1
        son.append((g[a] + g[c]) / 2)
    return float(np.mean(son)), float(g[k]), float(np.where(m, Z[k], -9).max())


def olc(ad):
    a = AY[ad]; j, b = oku(KAL % ad); adl = [j["nodes"][n]["name"] for n in j["skins"][0]["joints"]]; ji = adl.index("Jaw"); mx, my = a["mente"]

    def al(m):
        p = j["meshes"][m]["primitives"][0]; at = p["attributes"]; W = acc(j, b, at["WEIGHTS_0"]).astype(float); W /= W.sum(1, keepdims=True)
        return p, acc(j, b, at["POSITION"]).astype(float), (W * (acc(j, b, at["JOINTS_0"]) == ji)).sum(1), acc(j, b, at["TEXCOORD_0"])

    def don(Q, w, th):
        R = Q.copy(); x, y = Q[:, 0] - mx, Q[:, 1] - my; c, s = np.cos(-th), np.sin(-th)
        R[:, 0] = mx + x * c - y * s; R[:, 1] = my + x * s + y * c
        return Q * (1 - w[:, None]) + R * w[:, None]
    p0, P0, w0, _ = al(0); s0, t0 = P0[:, 2] - a["z0"], P0[:, 1] - a["y0"]
    Z, g = onyuz(P0, acc(j, b, p0["indices"]).reshape(-1, 3).astype(int), a)
    bs, bt, bx = orta(Z, g, 0.012, 0.055, 6 / MM); cs, ct, cx = orta(Z, g, -0.045, -0.022, 6 / MM)
    if a.get("sakal_cene"):
        cs = bs                                                                     # çene uzun sakalın altında: çizgi burun ucundan dik iner
    o = cs + (bs - cs) * (0 - ct) / (bt - ct); ox = cx + (bx - cx) * (0 - ct) / (bt - ct)
    p, P, w, UV = al(-1); sek = j["meshes"][-1]["extras"]["targetNames"]
    ag = np.nonzero(UV[:, 0] * 1024 < 650)[0]; v = np.round((UV[ag, 1] * 512 - 4) / 504, 3); K = P[ag]
    r = [q for q in np.unique(v) if (v == q).sum() >= 40 and np.ptp(K[v == q][:, 2]) > 0.012]
    h = ag[v == min(r, key=lambda q: np.ptp(K[v == q][:, 1]))]                      # temas satırı: dururken üstü altına en yakın
    kay, eg, son = {}, {}, {}
    for k in sek:
        if k == "DUD":
            continue
        D = fark(j, b, p["targets"][sek.index(k)]["POSITION"], len(P)); d = sekil.DURUM[k] | a.get("durum", {}).get(k, {}); th = d["cene"] * a["cene"]
        T = don(P + D, w, th); R = T[h]; s = R[:, 2] - a["z0"]; i0, i1 = int(np.argmin(s)), int(np.argmax(s))
        kay[k] = (s[i0] + s[i1]) / 2 - o; eg[k] = kay[k] * np.cos(np.radians(14)) - ((R[i0, 0] + R[i1, 0]) / 2 - ox) * np.sin(np.radians(14))
        son[k] = (T, s[i1])
        if k == "A":
            q = np.abs(s - (s[i0] + s[i1]) / 2) < 0.003; ac = np.ptp(R[q][:, 1])
            c = np.nonzero((np.abs(s0) < 0.018) & (t0 < -0.020) & (t0 > -0.045) & (P0[:, 0] > cx - 0.014))[0]
            ce = np.percentile(-(don(P0, w0, th)[c, 1] - P0[c, 1]), 80)
    by = None
    if a.get("biyik"):
        from boya import egri
        yr = (a["biyik"]["yar"] + (P[h, 2] - a["z0"]).max()) / 2; tt = float(egri(a["biyik"]["ust"], yr) + egri(a["biyik"]["alt"], yr)) / 2
        q = ag[np.argsort(np.hypot(P[ag, 2] - a["z0"] - yr, P[ag, 1] - a["y0"] - tt))[:6]]
        kd = (P[h, 2] - a["z0"]).max() - son["U"][1]; by = 100 * (P[q, 2] - son["U"][0][q, 2]).mean() / max(kd, 1e-6)
    en = max(kay, key=lambda k: abs(kay[k]))
    return dict(model=ad, kayma=kay[en] * MM, sekil=en, oyna=(eg["U"] - eg["E"]) * MM, ee=eg["E"] * MM, eu=eg["U"] * MM, aralik=ac * MM, cene=ce * MM, oran=100 * ce / max(ac, 1e-6), biyik=by)


if __name__ == "__main__":
    tb = "--tablo" in sys.argv
    if tb:
        print("| model | en büyük kayma (mm, şekil) | 14° yandan e (mm) | u (mm) | a: aralık (mm) | a: çene inişi (mm) | oran | bıyık ucu |\n|---|---|---|---|---|---|---|---|")
    for ad in [x for x in sys.argv[1:] if not x.startswith("--")] or [x for x in AY if not x.startswith("_")]:
        r = olc(ad); by = "–" if r["biyik"] is None else "%%%.0f" % r["biyik"]
        print(("| %s | %+.2f (%s) | %+.1f | %+.1f | %.1f | %.1f | %%%.0f | %s |" if tb else "%-13s kayma=%+.2f mm (%s) 14° e %+.1f u %+.1f | a aralık %.1f çene %.1f oran %%%.0f | bıyık %s") %
              (ad, r["kayma"], r["sekil"], r["ee"], r["eu"], r["aralik"], r["cene"], r["oran"], by))

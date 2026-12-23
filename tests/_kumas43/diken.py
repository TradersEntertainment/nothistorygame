"""KUMAŞ 43 diken taraması: yeni ağırlıkla dış çizgiden çıkan, hamda olmayan ince iğneler (delinme ölçüsü bunları görmez).
   python3 tests/_kumas43/diken.py <poz> <çözüm> [ad,...]   -> model, hareket, kare, yön, iğnenin boyu (cm; hamdaki en uzun), üçgenler"""
import os, sys
import numpy as np
from scipy import ndimage as nd
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../tools/model")]
import olc
import kumas43 as K

EN, BOY = 5, 5.0       # piksel (200/m: 2,5 cm'den ince), cm


def ince(b, s):
    """ince çıkıntılar: (boy cm, maske)"""
    d = b >= 0; f = d & ~nd.binary_opening(d, np.ones((EN, EN))); l, n = nd.label(f, np.ones((3, 3))); r = []
    for i, w in enumerate(nd.find_objects(l)):
        by = np.hypot(w[0].stop - w[0].start, w[1].stop - w[1].start) / s * 100
        if by > BOY:
            r.append((by, i + 1, w))
    return sorted(r, reverse=True), l


def tara(m, d, adim=2, s=200.0, yon=np.arange(8) * 45.0):
    A = K.Ag(m); g = K.pay_koy(d["isr"])[A.g] if "isr" in d else None; no = np.nonzero(~d["atik"])[0]; F = m.F[no]; r = []
    for k in range(0, len(m.kare), adim):
        P = olc.deri(d["V"], d["J"], d["W"].astype(float), m.MW[k]); H = olc.deri(m.V, m.J, m.W, m.MW[k]); N = olc.normal_kare(m, d["J"], d["W"], k)
        for y in yon:
            B = olc.bakis(y, 10.0); X = P @ B.T; Z = H @ B.T
            if g is not None:
                X[:, 2] += olc.geri_kare(g, P[:, 1], N, B)
            T = np.r_[X[:, :2], Z[:, :2]]; x0, y0 = T.min(0) - 0.05; w, h = [int(q * s) + 20 for q in np.ptp(T, axis=0)]
            b = K._ust(X, F, x0, y0, w, h, s).reshape(h, w); c = K._ust(Z, m.F, x0, y0, w, h, s).reshape(h, w)
            u, l = ince(b, s)
            if not u:
                continue
            hd = nd.binary_dilation(c >= 0, iterations=6); v = ince(c, s)[0]; hb = v[0][0] if v else 0.0
            for by, i, pn in u:
                q = l[pn] == i
                if hd[pn][q].mean() < 0.5 and by > hb + 2:          # hamda orada bir şey yoktu
                    r.append((by, m.kare[k][0], k, y, hb, np.unique(no[b[pn][q]])[:6].tolist()))
    return sorted(r, reverse=True)


if __name__ == "__main__":
    dz, ck = sys.argv[1:3]
    for ad in (sys.argv[3].split(",") if len(sys.argv) > 3 else sorted(f[:-4] for f in os.listdir(ck) if f.endswith(".npz"))):
        m = olc.yukle(dz, ad); r = tara(m, dict(np.load(os.path.join(ck, ad + ".npz"))))
        print("%-20s %d %s" % (ad, len(r), " | ".join("%s k%d y%d %.0f cm (ham %.0f) %s" % (q[1], q[2], q[3], q[0], q[4], q[5]) for q in r[:4]) if r else "temiz"), flush=True)

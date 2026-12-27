#!/usr/bin/env python3
"""G33d SİMETRİ ve DİŞ ölçüsü (Python önizleme, oyunun pozlarıyla; tools/agiz/onizleme.py çizicisi).

Önden (0°) yakın kare, vizem pozları (statik_poz.json × model cene_a / kose_o / kose_e):
  W            : ağız açıklığı (cep + rulo + diş + dil, en büyük bileşen) yan uzunluğu (piksel)
  kose_fark    : |sol köşenin yüz orta çizgisine uzaklığı − sağ köşeninki| / W   (hedef ≤ 0,08, A/E/I/O)
  merkez_kay   : açıklığın ağırlık merkezinin orta çizgiden kayması / W
  Orta çizgi: iki göz merkezinin (olcu.json goz3) ortası, izdüşümde.
  dis_orta60   : A/E/I'da açıklığın ORTADAKİ %60'ının sütunlarından diş pikseli görünenlerin oranı (hedef 1,0 ≈ ≥ 0,9)
  dis_genislik : diş görünen sütunların yan uzunluğu / W ("ortada tek parça": < 0,35)
  dis_kose     : köşelerin 0,12 W içinde diş pikseli (hedef 0)
  python3 tests/_agiz33d/simetri.py [--kare=DIZIN] [--olcu=parca.json] [--yol=GLB] ad ...
Satır: SIMETRI model=<ad> A: ... E: ... ; son satır SIMETRI_OZET"""
import json, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "agiz"))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "yuz"))
import numpy as np
import onizleme as OZ
from ortak import yukle, doku

VZ = ["A", "E", "I", "O", "U"]


def olc_kare(img, sc, orta_x):
    from scipy.ndimage import binary_fill_holes, label
    ic = (sc == 1) | (sc == 2) | (sc == 4)
    if ic.sum() < 20:
        return None
    lab_, n = label(ic)
    if n > 1:
        bo = np.bincount(lab_.ravel())[1:]
        ic = lab_ == (1 + int(np.argmax(bo)))
    ic = binary_fill_holes(ic)
    ys, xs = np.nonzero(ic)
    x0, x1 = xs.min(), xs.max() + 1
    W = float(x1 - x0)
    sol = orta_x - x0
    sag = x1 - orta_x
    kf = abs(sol - sag) / W
    mk = (xs.mean() + 0.5 - orta_x) / W
    dis = (sc == 2) & ic
    kol = dis.any(0)
    a0 = int(round(x0 + 0.2 * W)); a1 = int(round(x1 - 0.2 * W))
    orta60 = float(kol[a0:a1].mean()) if a1 > a0 else 0.0
    dx = np.nonzero(kol)[0]
    dg = float(dx.max() - dx.min() + 1) / W if len(dx) else 0.0
    k = int(round(0.12 * W))
    dkose = int(dis[:, x0:x0 + k].sum() + dis[:, x1 - k:x1].sum())
    # yükseklik/genişlik (O/U yuvarlaklığı)
    h = float(ic[:, int((x0 + x1) / 2)].sum())
    return dict(W=W, kf=kf, mk=mk, orta60=orta60, dg=dg, dkose=dkose, hw=h / W)


def bir(ad, olc, yol=None, kare_dir=None):
    m = yukle(ad, yol)
    if not m["g31b"].get("dudak_ust"):
        return None
    tex = doku(m)
    vz = OZ.vizem_pozlari(olc)
    goz = np.array(olc["goz3"]).mean(0)
    out = {}
    kare = []
    for v in VZ:
        ag, ek = vz[v]
        Mk = OZ.SY.poz_karisim(ad, olc, ag, m=m, ek=ek)
        P2 = OZ.SY.uygula(m, Mk)
        N2 = OZ.uygula_n(m, Mk, m["N"])
        R, mer, ol = OZ.cerceve(m, olc, P2, 0, 320, 2.2)
        img, sc, _ = OZ.ciz(m, P2, N2, tex, R, mer, ol, 320, OZ.sinif_dizisi(m))
        q = goz @ R.T
        orta_x = (q[0] - mer[0]) / ol * 160 + 160
        out[v] = olc_kare(img, sc, orta_x)
        if kare_dir:
            im = img.copy()
            im[:, int(orta_x)] = (0, 255, 255)
            kare.append(im)
    if kare_dir:
        from PIL import Image
        os.makedirs(kare_dir, exist_ok=True)
        Image.fromarray(np.concatenate(kare, 1)).save(os.path.join(kare_dir, ad + ".simetri.png"))
    return out


def main():
    kare_dir = None; yol = None; adlar = []; ek = {}
    for a in sys.argv[1:]:
        if a.startswith("--kare="):
            kare_dir = a[7:]
        elif a.startswith("--yol="):
            yol = a[6:]
        elif a.startswith("--olcu="):
            ek = json.load(open(a[7:]))
        else:
            adlar.append(a)
    olc = json.load(open(OZ.OLCU))
    for k, v in ek.items():
        o = dict(olc.get(k, {})); o.update(v); olc[k] = o
    kotu_kf = 0; kotu_dis = 0; n = 0
    for ad in adlar:
        r = bir(ad, olc[ad], yol if len(adlar) == 1 else None, kare_dir)
        if r is None:
            print("SIMETRI model=%s yok" % ad); continue
        n += 1
        par = []
        for v in VZ:
            d = r[v]
            if d is None:
                par.append("%s: kapali" % v); continue
            s = "%s: W=%d kose_fark=%.3f merkez_kay=%+.3f h/W=%.2f" % (v, d["W"], d["kf"], d["mk"], d["hw"])
            if v in ("A", "E", "I"):
                s += " dis_orta60=%.2f dis_genislik=%.2f dis_kose=%d" % (d["orta60"], d["dg"], d["dkose"])
            par.append(s)
        kf = max(r[v]["kf"] for v in VZ if r[v])
        do = min(r[v]["orta60"] for v in ("A", "E", "I") if r[v])
        kotu_kf += kf > 0.08
        kotu_dis += do < 0.6
        print("SIMETRI model=%s en_kose_fark=%.3f en_az_dis_orta60=%.2f | %s" % (ad, kf, do, " | ".join(par)), flush=True)
    print("SIMETRI_OZET model=%d kose_fark>0,08: %d  dis_orta60<0,6: %d" % (n, kotu_kf, kotu_dis))


if __name__ == "__main__":
    main()

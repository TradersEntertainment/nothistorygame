#!/usr/bin/env python3
"""agizR TANI ölçüsü: tests/_agizR/tani.gd kareleri (poz_<deneme>_<poz>.png + günlükteki "TANI POZ" satırı) için ağız kutusu
(ağız ortası ± 0,6 mw yatay, ± 0,45 mw dikey; agizO uzak_renk.py ile aynı kutu) renk ölçüsü:
  en_koyu  = parlaklığı en düşük %20 pikselin ortalama sRGB'si (uzak_renk.py "en koyu %20"), G/R;
  en_kizil = R − (G+B)/2'si en büyük %20 pikselin ortalaması (kızıl leke), HSV doygunluğu;
  ten      = kutunun ortancası; yanak = ağzın iki yanı (± 0,9 mw) ortancası;
  ruj_doy / ruj_ton = iç kutuda (± 0,5 mw, ± 0,3 mw) doygunluğu yanaktan en çok fazla %20 pikselin doygunluk farkı / ton
             farkı (derece; + = yanaktan kırmızıya): dudağın "ruj" okunması.
Kullanım: python3 -I tests/_agizR/tani_olc.py <tani çıktı dizini> [<günlük>]   (günlük varsayılan <dizin>.log)"""
import colorsys, os, re, sys
import numpy as np
from PIL import Image


def L(c):
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


def olc(png, ax, ay, mw, x0, y0):
    im = np.asarray(Image.open(png).convert("RGB")).astype(float)
    cx, cy = ax - x0, ay - y0
    mw = max(mw, 4.0)
    a0, a1 = int(cx - 0.6 * mw), int(cx + 0.6 * mw) + 1
    b0, b1 = int(cy - 0.45 * mw), int(cy + 0.45 * mw) + 1
    b = im[max(b0, 0):b1, max(a0, 0):a1].reshape(-1, 3)
    n = max(int(0.2 * len(b)), 1)
    kara = b[np.argsort(L(b))[:n]].mean(0)
    kz = b[:, 0] - 0.5 * (b[:, 1] + b[:, 2])
    kir = b[np.argsort(-kz)[:n]].mean(0)
    med = np.median(b, 0)
    s_kir = colorsys.rgb_to_hsv(*(kir / 255.0))[1]
    # yanak teni (ağzın iki yanı, ± 0,9 mw, 0,3 mw kare; ortanca) ve RUJ ölçüsü: iç kutuda (± 0,5 mw, ± 0,3 mw) doygunluğu
    # yanaktan en çok fazla %20 pikselin doygunluk farkı ve ton (hue) farkı (derece; + = kırmızıya/mora)
    def kutu(x, y, rx, ry):
        return im[max(int(y - ry), 0):int(y + ry) + 1, max(int(x - rx), 0):int(x + rx) + 1].reshape(-1, 3)
    yan = np.concatenate([kutu(cx - 0.9 * mw, cy - 0.1 * mw, 0.15 * mw, 0.15 * mw), kutu(cx + 0.9 * mw, cy - 0.1 * mw, 0.15 * mw, 0.15 * mw)])
    yan = np.median(yan, 0) if len(yan) else med
    hy, sy, _ = colorsys.rgb_to_hsv(*(yan / 255.0))
    ic = kutu(cx, cy, 0.5 * mw, 0.3 * mw) / 255.0
    hsv = np.array([colorsys.rgb_to_hsv(*c) for c in ic])
    fark = hsv[:, 1] - sy
    k = max(int(0.2 * len(ic)), 1)
    sec = np.argsort(-fark)[:k]
    dh = (((hsv[sec, 0] - hy) * 360.0 + 180.0) % 360.0) - 180.0
    return dict(en_koyu=[int(round(x)) for x in kara], gr_koyu=round(float(kara[1] / max(kara[0], 1)), 2),
                en_kizil=[int(round(x)) for x in kir], doy_kizil=round(s_kir, 2), ten=[int(round(x)) for x in med], n=len(b),
                yanak=[int(round(x)) for x in yan], ruj_doy=round(float(fark[sec].mean()), 2), ruj_ton=round(float(-dh.mean()), 1))


def main():
    d = sys.argv[1].rstrip("/")
    log = sys.argv[2] if len(sys.argv) > 2 else d + ".log"
    for ln in open(log, errors="replace"):
        m = re.match(r"TANI POZ (\S+) (\S+) ax=([\d.]+) ay=([\d.]+) mw=([\d.]+) x0=(-?\d+) y0=(-?\d+) s=([\d.]+) uzak=([\d.]+)", ln)
        if not m:
            continue
        dn, pz = m.group(1), m.group(2)
        ax, ay, mw, x0, y0 = float(m.group(3)), float(m.group(4)), float(m.group(5)), int(m.group(6)), int(m.group(7))
        png = os.path.join(d, "poz_%s_%s.png" % (dn, pz))
        if not os.path.exists(png):
            continue
        r = olc(png, ax, ay, mw, x0, y0)
        print("TANIOLC %-10s %-8s mw=%5.1f uzak=%s en_koyu=%-14s G/R=%.2f en_kizil=%-15s doy=%.2f ten=%s yanak=%s ruj_doy=%+.2f ruj_ton=%+.1f" % (
            dn, pz, mw, m.group(9), tuple(r["en_koyu"]), r["gr_koyu"], tuple(r["en_kizil"]), r["doy_kizil"], tuple(r["ten"]),
            tuple(r["yanak"]), r["ruj_doy"], r["ruj_ton"]))


if __name__ == "__main__":
    main()

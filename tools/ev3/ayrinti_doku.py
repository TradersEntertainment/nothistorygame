#!/usr/bin/env python3
"""G29b Faz C (DÜZELTME 13): ev3 yakın plan ayrıntı dokusu — izotropik sıva + taş, 512 px, döşenebilir, yalnız
parlaklık (L8, ortalama 0,5). Oyunda ~1,2 m'ye döşenir (GorselDil KURAL "ev3"); renk modelin kendi dokusundan.
Kullanım: python3 tools/ev3/ayrinti_doku.py assets/textures/ev3_ayrinti.png"""
import sys
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(1453)


def fft_gurultu(us, f0, f1):
    """Döşenebilir (periyodik) bant sınırlı gürültü: genlik ~ f^-us, f0..f1 döngü/doku"""
    fx = np.fft.fftfreq(N) * N
    fy = np.fft.fftfreq(N) * N
    f = np.sqrt(fx[None, :] ** 2 + fy[:, None] ** 2)
    a = np.where((f >= f0) & (f <= f1), 1.0 / np.maximum(f, 1.0) ** us, 0.0)
    faz = np.exp(2j * np.pi * rng.random((N, N)))
    g = np.real(np.fft.ifft2(a * faz))
    return (g - g.mean()) / (g.std() + 1e-9)


def voronoi_kenar(n):
    """Döşenebilir Voronoi: taş derzleri (kenara uzaklık)"""
    p = rng.random((n, 2)) * N
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    d1 = np.full((N, N), 1e9, np.float32)
    d2 = np.full((N, N), 1e9, np.float32)
    for (px, py) in p:
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d = np.sqrt((xx - px - ox) ** 2 + (yy - py - oy) ** 2)
                m = d < d1
                d2 = np.where(m, d1, np.minimum(d2, d))
                d1 = np.where(m, d, d1)
    return d2 - d1


siva = 0.55 * fft_gurultu(1.1, 2, 40) + 0.25 * fft_gurultu(0.6, 40, 160)
kenar = voronoi_kenar(26)
derz = 1.0 - np.clip(kenar / 5.0, 0.0, 1.0)          # derz ~5 px (~1,2 cm)
tas = 0.35 * fft_gurultu(1.4, 6, 60)
d = 0.5 + 0.10 * siva + 0.10 * tas + 0.06 * fft_gurultu(0.3, 120, 250) - 0.22 * derz ** 2
d = d - d.mean() + 0.5
d = np.clip(d, 0.0, 1.0)
Image.fromarray((d * 255.0 + 0.5).astype(np.uint8), "L").save(sys.argv[1], optimize=True)
print("AYRINTI", sys.argv[1], "ort=%.3f std=%.3f" % (d.mean(), d.std()))

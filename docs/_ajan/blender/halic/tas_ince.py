#!/usr/bin/env python3
"""Taşın ince dokusu (512², dikişsiz, 0,9 m'ye döşenir): R tane, oyuk ve keski izi (0,5 = nötr), G,B eğim (normal xy). dis_isik.gd `ince` katmanı.
Kaldırım ve mazgal dokuları iri biçimi veriyordu ama yakında düz boya gibi kalıyordu. python3 tas_ince.py <çıktı.webp>"""
import sys, numpy as np
from PIL import Image
N = 512; r = np.random.default_rng(39)
def oktav(s):      # dikişsiz bant gürültüsü: beyaz gürültü, frekansta Gauss bandı
    f = np.fft.fftfreq(N) * N; k = np.hypot(*np.meshgrid(f, f)); z = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) * np.exp(-((np.log2(np.maximum(k, 1)) - np.log2(N / s)) / 0.55) ** 2)).real
    return z / z.std()
yy, xx = np.mgrid[0:N, 0:N]
def uz(x, y): return (xx - x + N / 2) % N - N / 2, (yy - y + N / 2) % N - N / 2
h = 0.30 * oktav(5) + 0.42 * oktav(11) + 0.45 * oktav(26) + 0.35 * oktav(70)
renk = 0.055 * oktav(3) + 0.060 * oktav(7) + 0.050 * oktav(22) + 0.045 * oktav(60)
for _ in range(330):      # oyuklar: küçüğü çok, irisi az
    x, y = r.uniform(0, N, 2); a = 1.2 + 5.5 * r.random() ** 3.2; e = r.uniform(0.55, 1); t = r.uniform(0, np.pi); u, v = uz(x, y)
    d = np.hypot(u * np.cos(t) + v * np.sin(t), (v * np.cos(t) - u * np.sin(t)) / e) / a; g = np.exp(-d ** 4)
    h -= 2.4 * g * min(a / 3, 1.4); renk -= 0.22 * g; renk += 0.07 * np.exp(-((d - 1.35) / 0.3) ** 2) * (v < 0)
for _ in range(16):      # keski izi öbekleri: kısa, birbirine yakın yönde çizikler
    cx, cy = r.uniform(0, N, 2); t0 = r.uniform(0, np.pi)
    for _ in range(int(r.integers(4, 10))):
        x, y = cx + r.normal() * 34, cy + r.normal() * 34; t = t0 + r.normal() * 0.10; L = r.uniform(8, 26); u, v = uz(x, y)
        g = np.exp(-(((u * np.cos(t) + v * np.sin(t)) / L) ** 4)) * np.exp(-((v * np.cos(t) - u * np.sin(t)) / r.uniform(0.8, 1.5)) ** 2)
        h -= 0.9 * g; renk -= 0.075 * g
for _ in range(5):      # kılcal çatlak
    x, y = r.uniform(0, N, 2); t = r.uniform(0, 2 * np.pi)
    for i in range(int(r.integers(60, 170))):
        t += r.normal() * 0.16; x += 1.4 * np.cos(t); y += 1.4 * np.sin(t); X, Y = int(x) % N, int(y) % N
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                w = np.exp(-((x - int(x) - dx) ** 2 + (y - int(y) - dy) ** 2) / 0.6); h[(Y + dy) % N, (X + dx) % N] -= 1.0 * w; renk[(Y + dy) % N, (X + dx) % N] -= 0.10 * w
renk -= renk.mean()
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
o = np.stack([0.5 + renk, 0.5 - 0.5 * np.clip(gx * 0.55, -1, 1), 0.5 + 0.5 * np.clip(gy * 0.55, -1, 1)], -1)
Image.fromarray((np.clip(o, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sys.argv[1], quality=88, method=6)
print(sys.argv[1], renk.std().round(3), gx.std().round(3))

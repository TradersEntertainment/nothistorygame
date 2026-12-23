#!/usr/bin/env python3
"""Korkuluk dibindeki harç ve toprak dolgusu: döşenebilir 512² renk / orm / normal (halic3d.gd _dip_dolgu). Ses: kum tanesi + çakıl + koyu nem."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
N = 512; r = np.random.default_rng(8); g = lambda s: (lambda x: (x - x.mean()) / x.std())(gaussian_filter(r.standard_normal((N, N)), s, mode="wrap"))
h = 0.5 * g(14) + 0.35 * g(4) + 0.16 * g(1.2); renk = np.array([134, 117, 88.0]) * (1 + 0.10 * g(26) + 0.07 * g(5) + 0.06 * g(0.8))[..., None]
Y, X = np.mgrid[0:N, 0:N].astype(float)
for i in range(230):      # gömülü çakıl ve harç kırığı
    cx, cy = r.uniform(0, N, 2); b = r.choice([3, 4.5, 6.5, 9.5], p=[.45, .3, .18, .07]); a = r.uniform(0, 3.14); e = r.uniform(0.6, 1)
    dx = (X - cx + N / 2) % N - N / 2; dy = (Y - cy + N / 2) % N - N / 2; u = dx * np.cos(a) + dy * np.sin(a); v = (-dx * np.sin(a) + dy * np.cos(a)) / e
    d = np.sqrt(u * u + v * v) / b * (1 + 0.12 * np.sin(3 * np.arctan2(v, u) + i)); m = np.clip((1 - d) * b * 0.7, 0, 1); ton = np.array(r.choice([[158, 142, 112], [128, 118, 98], [172, 156, 124], [118, 98, 76]])) * r.uniform(0.85, 1.05)
    renk = renk * (1 - 0.8 * m[..., None]) + ton * 0.8 * m[..., None]; renk *= (1 - 0.28 * np.exp(-((d - 1.12) / 0.16) ** 2))[..., None]; h = np.maximum(h, h * (1 - m) + m * (1.0 + 0.22 * b * np.sqrt(np.clip(1 - d * d, 0, 1))))
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.9; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.9; n = np.dstack([-gx, gy, np.ones_like(h) * 2.2]); n /= np.linalg.norm(n, axis=2)[..., None]
ao = np.clip(0.88 + 0.10 * (h - gaussian_filter(h, 9, mode="wrap")), 0.5, 1)
D = sys.argv[1] + "/assets/models/g/halic/sur/dip_"
Image.fromarray(np.clip(renk, 0, 255).astype("u1")).save(D + "renk.webp", quality=88); Image.fromarray((np.dstack([ao, np.full_like(ao, 0.93), 0 * ao]) * 255).astype("u1")).save(D + "orm.webp", quality=85); Image.fromarray(((n * 0.5 + 0.5) * 255).astype("u1")).save(D + "normal.webp", quality=90)

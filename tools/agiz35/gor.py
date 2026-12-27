#!/usr/bin/env python3
"""G35 ölçü resmi: modelin ağız çevresi tam önden, 5 mm ızgarayla (ayar.json girdisi elle bundan ölçülür).
  python tools/agiz35/gor.py <model> <çıktı.png> [--yari=0.036]
Izgara ayar.json'daki (z0, y0) merkezinden, girdi yoksa tools/yuz/olcu.json 'agiz3' orta noktasından; ayarda varsa kesim eğrisi
(yeşil), maske (sarı) ve bıyık (mavi) üstüne çizilir. Standart çıktıya orta çizginin ve ±10 mm'nin x (ön) profili yazılır."""
import json
import os
import sys

import bpy  # noqa: F401
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yama  # noqa: E402
from yuzey import KADRO, KOK, Yuzey, deri_ucgen, doku, yaricap  # noqa: E402

B = os.path.dirname(os.path.abspath(__file__))
ad, cikti = sys.argv[1], sys.argv[2]
sec = dict(a[2:].split("=", 1) for a in sys.argv[3:])
yari = float(sec.get("yari", 0.036)); n = 180; BOY = 900
A = json.load(open(os.path.join(B, "ayar.json"))); ay = dict(A.get(ad, {}))
o = json.load(open(os.path.join(KOK, "tools", "yuz", "olcu.json")))[ad]
ay.setdefault("z0", (o["agiz3"][0][2] + o["agiz3"][2][2]) / 2); ay.setdefault("y0", o["agiz3"][1][1])
m = yama.yukle_temiz(ad, os.path.join(KADRO, ad + ".glb"))
I = m["I"][deri_ucgen(m)]
Y = Yuzey(m, I, ay)
g = (np.arange(n) + 0.5) / n * 2 * yari - yari
S, T = np.meshgrid(g, g[::-1])
X, Tr, Ba = Y.x(S.ravel(), T.ravel())
tex = doku(m); tex = np.asarray(tex)[..., :3].astype(float); H, W = tex.shape[:2]
ok = Tr >= 0
uv = np.zeros((len(X), 2)); uv[ok] = (m["UV"][I[Tr[ok]]] * Ba[ok][..., None]).sum(1)
px = np.clip((uv[:, 0] % 1) * W, 0, W - 1).astype(int); py = np.clip((uv[:, 1] % 1) * H, 0, H - 1).astype(int)
c = tex[py, px]; c = c * (255 if c.max() <= 1.01 else 1); c[~ok] = 0
x = X.reshape(n, n); gy, gx = np.gradient(x, 2 * yari / n)
nr = np.stack([np.ones_like(gx), gy, -gx], -1); nr /= np.linalg.norm(nr, axis=-1, keepdims=True)
gol = np.nan_to_num(0.55 + 0.45 * np.clip(nr @ (np.array([0.75, 0.55, 0.35]) / 1.0), 0, 1), nan=1.0)
ren = Image.fromarray(np.clip(c.reshape(n, n, 3), 0, 255).astype(np.uint8)).resize((BOY, BOY), Image.LANCZOS)
sek = Image.fromarray(np.clip(gol * 230, 0, 255).astype(np.uint8)).convert("RGB").resize((BOY, BOY), Image.BICUBIC)
q = lambda s, t: ((s + yari) / (2 * yari) * BOY, (yari - t) / (2 * yari) * BOY)
for im in (ren, sek):
    d = ImageDraw.Draw(im)
    for k in range(-int(yari * 1000) // 5, int(yari * 1000) // 5 + 1):
        v = k * 0.005; r = (255, 60, 60) if k == 0 else (90, 90, 90)
        d.line([q(v, -yari), q(v, yari)], fill=r); d.line([q(-yari, v), q(yari, v)], fill=r)
        d.text((q(v, 0)[0] + 2, 2), str(k * 5), fill=(0, 0, 0)); d.text((2, q(0, v)[1] + 1), str(k * 5), fill=(0, 0, 0))
    if "kesim" in ay:
        ph = np.linspace(0, 2 * np.pi, 121); r = yaricap(ph, ay["kesim"])
        d.line([q(a * np.cos(b), a * np.sin(b)) for a, b in zip(r, ph)], fill=(0, 200, 0), width=2)
    for p in ay.get("maske", []):
        for sg in (1, -1):
            d.polygon([q(sg * a, b) for a, b in p], outline=(230, 200, 0))
    for e in ("ust", "alt"):
        if "biyik" in ay:
            for sg in (1, -1):
                d.line([q(sg * a, b) for a, b in ay["biyik"][e]], fill=(40, 90, 255), width=2)
W2 = Image.new("RGB", (2 * BOY, BOY)); W2.paste(ren, (0, 0)); W2.paste(sek, (BOY, 0)); W2.save(cikti)
print("GOR %s z0=%.4f y0=%.4f cene=%.3f" % (ad, ay["z0"], ay["y0"], o.get("jaw_aci", 0)))
t = np.arange(-0.03, 0.0301, 0.003)
for s in (-0.012, 0.0, 0.012):
    xx, _, _ = Y.x(np.full(len(t), s), t)
    print("s=%+.0f mm:" % (s * 1000), " ".join("%+.0f:%.1f" % (a * 1000, b * 1000) for a, b in zip(t, xx)))

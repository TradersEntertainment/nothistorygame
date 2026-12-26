#!/usr/bin/env python3
"""KAPALI DUDAĞIN RENGİ: ağız açılınca görünen dudak şeridi (alfa 254) bu renge boyanır (g_deri_yuz.gd agiz_dudak_renk).
Ölçü: kesik çizgisinin 0,015-0,075 göz arası altında (alt dudak), ağzın orta %60'ında, kapalı yüzün kendi dokusu.
  dudak_renk.py <pano.jpg> [--yaz] [ad…]   (YUZ_KADRO: kadro klasörü)   --yaz: olcu.json dudak_renk (sRGB); ardından veri.py
Kıl altında kalan ya da tenle aynı görünen dudak: tenin gül tonu (YEDEK). ELLE: panoda yanlış çıkanın rengi (sRGB)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, doku, cizdoku, ON
from agiz3 import isin, doku_bilin
from agiz_pano import veri

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
YEDEK = (0.70, 0.44, 0.42)      # ten x (dogrusal)
ELLE = {}
lin = lambda c: (np.asarray(c, float) / 255.0) ** 2.2
srgb = lambda l: np.clip(np.asarray(l, float), 0, 1) ** (1 / 2.2) * 255.0
par = lambda l: float(np.dot(l, (0.2126, 0.7152, 0.0722)))


def olc(ad, v):
    m = yukle(ad); f = np.asarray(doku(m), float)[..., :3]; f = f * 255.0 if f.max() <= 1.001 else f
    a = np.round(m["C"][:, 3] * (255.0 if m["C"].max() <= 1.001 else 1.0)).astype(int)
    P, I, ipd = m["P"], m["I"], v["ipd"] / 1.0
    k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
    agz = (k("Agiz_R") + k("Agiz_L")) / 2; yar = abs(k("Agiz_R")[2] - k("Agiz_L")[2]) / 2
    r = P[a == 254]
    if len(r) < 8:
        return None
    deri = np.nonzero((a[I] == 255).all(1) | (a[I] < 250).all(1))[0]
    yak = np.abs(P[I[deri]].mean(1) - agz).max(1) < ipd * 2.2
    deri = deri[yak]

    def al(Y, Z):
        X, T, B = isin(P, I, deri, Y, Z); ok = T >= 0
        if not ok.any():
            return np.zeros((0, 3))
        uv = (m["UV"][I[T[ok]]] * B[ok][:, :, None]).sum(1)
        return lin(doku_bilin(f, uv))
    zz = agz[2] + np.linspace(-0.6, 0.6, 13) * yar
    kes = np.array([np.median(r[np.argsort(np.abs(r[:, 2] - z))[:4], 1]) for z in zz])
    sira = [al(kes - d * ipd, zz) for d in np.arange(0.015, 0.08, 0.012)]
    d = np.concatenate(sira); d = d[np.argsort(d @ np.array([0.2126, 0.7152, 0.0722]))] if len(d) else np.zeros((1, 3))
    dudak = np.median(d[int(len(d) * 0.45):max(int(len(d) * 0.9), 1)], 0) if len(d) > 4 else np.median(d, 0)      # dudak arasının koyu çizgisi sayılmaz
    ten = np.concatenate([al(np.full(5, agz[1] + 0.45 * ipd), agz[2] + s * ipd * np.linspace(0.45, 0.7, 5)) for s in (-1, 1)])
    ten = np.median(ten, 0) if len(ten) else np.array([0.55, 0.32, 0.2])
    if par(ten) < 0.10 or ten[1] > ten[0] * 0.85:      # yanakta gözlük, sakal ya da gölge ölçülmüş
        ten = np.array([0.50, 0.28, 0.19])
    son = dudak.copy(); ne = "olcu"
    if ad in ELLE:
        son = lin(ELLE[ad]); ne = "elle"
    elif par(dudak) < 0.42 * par(ten) or dudak[1] > dudak[0] * 0.74 or par(dudak) < 0.035:      # bıyık, sakal ya da ağız çizgisi
        son = ten * np.array(YEDEK); ne = "kil"
    elif dudak[1] / max(dudak[0], 1e-4) > 0.90 * ten[1] / max(ten[0], 1e-4):
        son = dudak * np.array([0.94, 0.74, 0.72]); ne = "ten"
    q = ON @ agz
    sec = np.linalg.norm(P - agz, axis=1) < ipd * 3
    im = cizdoku(P, I[sec[I].any(1)], m["UV"], doku(m), ON, (q[0], q[1]), ipd * 1.1, boy=200, vc=m["C"])[0]
    serit = np.zeros((200, 60, 3), np.uint8)
    for i, c in enumerate((ten, dudak, son)):
        serit[i * 67:(i + 1) * 67] = srgb(c)
    im = Image.fromarray(np.concatenate([np.asarray(im)[..., :3], serit], 1)); ImageDraw.Draw(im).text((3, 3), "%s %s" % (ad, ne), fill=(255, 255, 0))
    return [round(float(x), 1) for x in srgb(son)], ne, np.asarray(im)


if __name__ == "__main__":
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]
    M = veri(); o = json.load(open(OLCU, encoding="utf8")); kar = []; say = {}
    for ad in arg[1:] or sorted(M):
        if ad not in o or not M[ad].get("g33c"):
            continue
        try:
            s = olc(ad, M[ad])
        except Exception as e:
            print("HATA", ad, type(e).__name__, e); continue
        if s is None:
            print("rulo yok", ad); continue
        o[ad]["dudak_renk"] = s[0]; say[s[1]] = say.get(s[1], 0) + 1; kar.append(s[2])
    kar += [np.zeros_like(kar[0])] * (-len(kar) % 10)
    Image.fromarray(np.concatenate([np.concatenate(kar[i:i + 10], 1) for i in range(0, len(kar), 10)])).save(arg[0], quality=88)
    if "--yaz" in sys.argv:
        json.dump(o, open(OLCU, "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1, sort_keys=True)
    print(say)

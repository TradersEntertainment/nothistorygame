#!/usr/bin/env python3
"""GİYSİ RENGİ YÜZE SIZMIŞ MI: yüzün (burun altı, bıyık, dudak, yanak) dokusunda tene, kıla ait olmayan doygun mavi/yeşil/mor
leke arar; renk çeşidi üretilirken kızıl bıyık ucunun da "giysi" sayılıp maviye dönmesi gibi. Yüz kemiğine bağlı deriye bakar.
  boya_sizinti.py ara <pano.jpg> [ad…]          : lekeli modeller, lekeli doku payı ve önden resmi
  boya_sizinti.py sil <çıktı klasörü> ad…       : lekeli yere renk çeşidinin (_c1, _c2) türediği asıl dokuyu (_Color_) geri koyar, jpg yazar"""
import os, sys, glob, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
from ortak import yukle, doku, cizdoku, ON, KADRO
from agiz_pano import veri


def yuz_uv(ad, v, boy, ek=0):
    """Yüzün önündeki derinin dokudaki maskesi"""
    m = yukle(ad); P, I, ipd = m["P"], m["I"], v["ipd"]
    k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
    agz = (k("Agiz_R") + k("Agiz_L")) / 2
    c = P[I].mean(1) - agz
    n = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    a = np.round(m["C"][:, 3] * (255.0 if m["C"].max() <= 1.001 else 1.0)).astype(int)
    t = (np.abs(c[:, 2]) < 0.95 * ipd) & (c[:, 1] > -0.30 * ipd) & (c[:, 1] < 0.75 * ipd) & (c[:, 0] > -0.9 * ipd) & ((a[I] > 254) | (a[I] < 237)).all(1)
    w, h = boy; im = Image.new("L", (w, h)); d = ImageDraw.Draw(im)
    for u in m["UV"][I[t]]:
        d.polygon([(float(x % 1.0) * w, float(y % 1.0) * h) for x, y in u], fill=255, outline=255)
    return m, agz, np.asarray(im) > 0


def leke(f, mas):
    r, g, b = f[..., 0].astype(float), f[..., 1].astype(float), f[..., 2].astype(float)
    return mas & (np.maximum(b, g) > r * 1.12) & (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b) > 16)


def resim(m, agz, ipd, tex, yazi):
    q = ON @ agz; sec = np.linalg.norm(m["P"] - agz, axis=1) < ipd * 3
    im = Image.fromarray(np.asarray(cizdoku(m["P"], m["I"][sec[m["I"]].any(1)], m["UV"], tex, ON, (q[0], q[1]), ipd * 1.1, boy=220, vc=m["C"])[0])[..., :3])
    ImageDraw.Draw(im).text((3, 3), yazi, fill=(255, 255, 0)); return np.asarray(im)


def jpgler(ad):
    return sorted(p for p in glob.glob(os.path.join(KADRO, ad + "_*.jpg")) if os.path.basename(p)[len(ad) + 1:].startswith(("Color", "c1", "c2")))


if __name__ == "__main__":
    is_, cikti, *adl = sys.argv[1:]; M = veri(); kar = []
    for ad in adl or sorted(M):
        for p in jpgler(ad):
            f = np.asarray(Image.open(p).convert("RGB"))
            try:
                m, agz, mas = yuz_uv(ad, M[ad], (f.shape[1], f.shape[0]))
            except Exception as e:
                print("HATA", ad, type(e).__name__, e); break
            l = leke(f, mas); pay = l.sum() / max(mas.sum(), 1)
            if is_ == "ara":
                if pay > 0.0008:
                    print("%s %.3f" % (os.path.basename(p), pay)); kar.append(resim(m, agz, M[ad]["ipd"], f, "%s %.3f" % (os.path.basename(p)[:22], pay)))
                continue
            if not l.any() or "Color" in os.path.basename(p):
                continue
            from scipy import ndimage as nd
            t = np.asarray(Image.open([q for q in jpgler(ad) if "Color" in os.path.basename(q)][0]).convert("RGB").resize((f.shape[1], f.shape[0]), Image.LANCZOS))
            fark = np.abs(f.astype(int) - t.astype(int)).max(-1) > 6
            l = l | (fark & nd.binary_dilation(mas, iterations=6))      # yüzde renk çeşidi olmaz: lekenin soluk kenarı ve koyu yeri de
            yum = np.maximum(nd.gaussian_filter(nd.binary_dilation(l, iterations=4).astype(float), 2.0), l.astype(float))[..., None]
            y = np.clip(f * (1 - yum) + t * yum, 0, 255).astype(np.uint8)
            os.makedirs(cikti, exist_ok=True); Image.fromarray(y).save(os.path.join(cikti, os.path.basename(p)), quality=93, subsampling=0)
            print("silindi", os.path.basename(p), "%.3f -> %.3f" % (pay, leke(y, mas).sum() / max(mas.sum(), 1)))
            kar += [resim(m, agz, M[ad]["ipd"], f, ad + " once"), resim(m, agz, M[ad]["ipd"], y, "sonra")]
    if kar:
        kar += [np.zeros_like(kar[0])] * (-len(kar) % 8)
        Image.fromarray(np.concatenate([np.concatenate(kar[i:i + 8], 1) for i in range(0, len(kar), 8)])).save(cikti if is_ == "ara" else os.path.join(cikti, "pano.jpg"), quality=88)

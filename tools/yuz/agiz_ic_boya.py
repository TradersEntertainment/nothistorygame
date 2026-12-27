#!/usr/bin/env python3
"""AĞIZ İÇİ RENGİ: dokusu ya da kaftan rengi sonradan değişen modelde ağız içi (diş, dil, duvar) kumaş renginde kalır: bütün ağız içi
köşeleri tek doku noktasına bakar, o nokta yeni dokuda başka bir şeydir ve köşe rengi kaftan tonuyla boyanmıştır. Bu araç o köşeleri
bulur (ağız kemiklerinin çevresinde aynı UV'yi paylaşan en büyük küme), UV'lerini dokunun açık ve düz bir noktasına taşır, renklerini koyu kırmızı ve diş akına çevirir.
Kaftanın, yüzün ve öteki köşelerin UV'si değişmez.   agiz_ic_boya.py <çıktı klasörü> ad…   (YUZ_KADRO'dan okur)"""
import os, sys, struct, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, doku


def erisim(m, ad):
    j = m["j"]; a = j["accessors"][m["pr"]["attributes"][ad]]; bv = j["bufferViews"][a["bufferView"]]
    tip = {5126: ("<f4", 4), 5121: ("u1", 1), 5123: ("<u2", 2)}[a["componentType"]]; n = {"VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    return bv.get("byteOffset", 0) + a.get("byteOffset", 0), bv.get("byteStride") or n * tip[1], tip[0], n, a


def main():
    cik = sys.argv[1]; os.makedirs(cik, exist_ok=True)
    for ad in sys.argv[2:]:
        m = yukle(ad); T = np.asarray(doku(m)).astype(float) / 255; H, W = T.shape[:2]
        k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
        A = (k("Agiz_R") + k("Agiz_L")) / 2; kas = (k("Kas_R") + k("Kas_L")) / 2; ipd = float(np.linalg.norm(k("Kas_R") - k("Kas_L")))
        yk = np.nonzero(np.linalg.norm(m["P"] - A, axis=1) < ipd * .8)[0]; d = collections.defaultdict(list)
        for i in yk:
            d[tuple(m["UV"][i].round(4))].append(i)
        uv0 = max(d, key=lambda u: len(d[u])); v = np.array(d[uv0])
        if len(v) < 40:
            print("ICBOYA", ad, "ağız içi kümesi yok", len(v)); continue
        # açık ve düz doku noktası (kayış, gömlek): rengi köşe rengi verir, diş akı ten rengini aşabilsin
        o = np.nonzero(~np.isin(np.arange(len(m["P"])), v))[0]; y = (m["UV"][o][:, 1] * H).astype(int) % H; x = (m["UV"][o][:, 0] * W).astype(int) % W
        kom = np.stack([T[np.clip(y + a, 0, H - 1), np.clip(x + b, 0, W - 1)] for a in (-6, 0, 6) for b in (-6, 0, 6)])
        puan = kom.min(0).min(1) - 2.0 * (kom.max(0) - kom.min(0)).max(1); uvt = m["UV"][o[int(np.argmax(puan))]]
        tp = T[int(uvt[1] * H) % H, int(uvt[0] * W) % W]
        C = m["C"][v][:, :3]; p0 = T[int(uv0[1] * H) % H, int(uv0[0] * W) % W]
        par = (C * p0).mean(1); par = (par - par.min()) / max(par.max() - par.min(), 1e-6)      # koyu duvar 0 … diş 1
        dis = par > float(os.environ.get("DIS_ESIK", ".85"))
        # köşe rengi doğrusal çarpandır: hedefler de doğrusal (yeni kesimin duvarı ve dişiyle aynı)
        lin = np.where(tp <= .04045, tp / 12.92, ((tp + .055) / 1.055) ** 2.4)
        hedef = np.where(dis[:, None], np.array([.60, .54, .44]) * (.7 + .3 * par[:, None]), np.array([.045, .014, .010]) + np.array([.085, .026, .018]) * np.minimum(par[:, None], .5) / .5)
        yc = np.clip(hedef / np.maximum(lin, .02), 0, 1)
        o, st, tip, n, a = erisim(m, "TEXCOORD_0"); b = bytearray(m["b"])
        assert tip == "<f4"
        for i in v:
            struct.pack_into("<2f", b, o + st * int(i), float(uvt[0]), float(uvt[1]))
        o, st, tip, n, a = erisim(m, "COLOR_0"); en = {"u1": 255, "<u2": 65535, "<f4": 1}[tip]
        for i, c in zip(v, yc):
            q = np.array([round(x * en) if en > 1 else x for x in c]).astype(tip).tobytes(); b[o + st * int(i):o + st * int(i) + len(q)] = q
        ham = open(m["yol"], "rb").read(); jl = struct.unpack_from("<I", ham, 12)[0]; bas = 20 + jl + 8
        yeni = ham[:bas] + bytes(b) + ham[bas + len(b):]
        assert len(yeni) == len(ham)
        open(os.path.join(cik, ad + ".glb"), "wb").write(yeni)
        print("ICBOYA %s köşe=%d diş=%d uv=%s renk=%s" % (ad, len(v), dis.sum(), uvt.round(3), (tp * 255).astype(int)))


if __name__ == "__main__":
    main()

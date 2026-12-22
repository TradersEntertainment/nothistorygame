#!/usr/bin/env python3
"""agizR: OYUNCU KAMERASINDA ağız rengi (agizO tasarim/uzak_renk.py'nin aynısı + kapalı/ünsüz kareler + ten).
Sürümler: once = m58b (agizO cekim/once_*), basi = agizQ başı (agizO cekim/sonra_* = G33h r3), sonra = agizR çekimi
(/root/is/w20/agizR/cekim/sonra_*). Her sürümde konuşurken çene ≥ 0,25 (AÇIK) ve çene < 0,10 (KAPALI/ünsüz) kareler;
ağız ortası (ax, ay × ölçek) çevresinde 1,2 mw × 0,9 mw kutu. en_koyu: parlaklıkça en koyu %20 piksel ortalaması (sRGB),
G/R oranı; en_kizil: R − (G+B)/2 en büyük %20; ten: kutu dışı yanak halkasının ortancası (ağız üstünde/yanında).
Kullanım: python3 -I uzak_renk_r.py [--surumler=once,basi,sonra] [--isler=nihat3_1080,tolga14_1080]"""
import csv, os, subprocess, sys, colorsys, json
import numpy as np
from PIL import Image

KOK = {"once": "/root/is/w20/agizO/cekim/once_%s", "basi": "/root/is/w20/agizO/cekim/sonra_%s",
       "r1": "/root/is/w20/agizR/cekim/sonra_%s", "r2": "/root/is/w20/agizR/cekim/r2_sonra_%s",
       "sonra": "/root/is/w20/agizR/cekim/r3_sonra_%s"}   # agizR tur 3: sonra = r3 (r2 = tur 2 çekimi)
OUT = "/dev/shm/agizR/uzak_renk"
ISLER = [("hikmet", "1080"), ("hikmet", "1440"), ("imparator", "1080"), ("theodoros", "1080"), ("giustiniani", "1080"),
         ("fatih12", "1080"), ("fatih12", "1440")]
MW = {}


def kareler(video, idx, d):
    os.makedirs(d, exist_ok=True)
    sel = "+".join("eq(n\\,%d)" % i for i in idx)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", video, "-vf", "select='%s'" % sel, "-vsync", "0",
                    os.path.join(d, "k%04d.png")], check=True)
    return [os.path.join(d, "k%04d.png" % (i + 1)) for i in range(len(idx))]


def L(c):
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


# agizR'de seçilen yeni replikler (nihat3, tolga14): önce = m58b çekimi agizR cekim/once_*, basi yok
YENI = ("nihat3", "tolga14")


def olc(ad, cz, surum, kip):
    if ad in YENI and surum == "basi":
        return None
    k = ("/root/is/w20/agizR/cekim/once_%s" % cz) if (ad in YENI and surum == "once") else (KOK[surum] % cz)
    basy = "%s/ham/%s_oyun.bas" % (k, ad)
    if not os.path.exists(basy):
        return None
    bas = int(open(basy).read().strip())
    vid = "%s/video/%s_oyun.mp4" % (k, ad)
    csvy = "%s/ham/%s/olcu_oyun.csv" % (k, ad)
    if not os.path.exists(vid) or not os.path.exists(csvy):
        return None
    def uy(r):
        c = float(r["cene"])
        if kip == "yuvarlak":   # agizR tur 3: O/U kareleri (çene ≥ 0,20 ve yuvarlaklık ≥ 0,5; "kara yuvarlak delik" notu)
            return c >= 0.20 and float(r.get("yuvarlak") or 0) >= 0.5
        return c >= 0.25 if kip == "acik" else c < 0.10
    rows = [r for r in csv.DictReader(open(csvy)) if r.get("ax") and int(r["kare"]) >= bas and r["konusuyor"] == "1"
            and r.get("kaynak") in ("ses", "saat", "metin") and uy(r) and float(r["ax"]) > 0]
    W = 1920 if cz == "1080" else 2560
    s = W / 1280.0
    nfr = int(subprocess.run(["ffprobe", "-v", "error", "-count_packets", "-select_streams", "v:0", "-show_entries",
                              "stream=nb_read_packets", "-of", "csv=p=0", vid], capture_output=True, text=True).stdout.strip() or 0)
    rows = [r for r in rows if 0 <= int(r["kare"]) - bas < nfr][:40]
    if not rows:
        return None
    idx = [int(r["kare"]) - bas for r in rows]
    yollar = kareler(vid, idx, "%s/%s_%s_%s_%s" % (OUT, ad, cz, surum, kip))
    kara = []; kir = []; ten = []; gr = []
    for r, y in zip(rows, yollar):
        if not os.path.exists(y):
            continue
        im = np.asarray(Image.open(y).convert("RGB")).astype(float)
        ax, ay = float(r["ax"]) * s, float(r["ay"]) * s
        if r.get("mw"):
            mw = max(float(r["mw"]) * s, 4.0)
            MW[(ad, cz)] = mw
        else:
            mw = MW.get((ad, cz), 12.0)
        x0, x1 = int(ax - 0.6 * mw), int(ax + 0.6 * mw) + 1
        y0, y1 = int(ay - 0.45 * mw), int(ay + 0.45 * mw) + 1
        b = im[y0:y1, x0:x1].reshape(-1, 3)
        if len(b) < 9:
            continue
        n = max(int(0.2 * len(b)), 1)
        lb = L(b)
        kk = b[np.argsort(lb)[:n]].mean(0)
        kara.append(kk)
        gr.append(kk[1] / max(kk[0], 1.0))
        kz = b[:, 0] - 0.5 * (b[:, 1] + b[:, 2])
        kir.append(b[np.argsort(-kz)[:n]].mean(0))
        # ten: ağızın iki yanındaki yanak (1,0–1,6 mw yana, ±0,3 mw dikey)
        t = np.concatenate([im[int(ay - 0.3 * mw):int(ay + 0.3 * mw) + 1, int(ax + sg * 1.0 * mw):int(ax + sg * 1.6 * mw) + 1:1].reshape(-1, 3)
                            if sg > 0 else
                            im[int(ay - 0.3 * mw):int(ay + 0.3 * mw) + 1, int(ax - 1.6 * mw):int(ax - 1.0 * mw) + 1].reshape(-1, 3)
                            for sg in (1, -1)])
        if len(t):
            ten.append(np.median(t, 0))
        os.remove(y)   # tam kare yalnız ölçü için (bellek: /dev/shm)
    if not kara:
        return None
    kara = np.array(kara); kir = np.array(kir); ten = np.array(ten) if ten else np.zeros((1, 3))
    m = kara.mean(0)
    h, sv, v = colorsys.rgb_to_hsv(*(m / 255.0))
    return dict(ad=ad, coz=cz, surum=surum, kip=kip, kare=len(kara), en_koyu_srgb=[round(x) for x in m],
                g_r=round(float(m[1] / max(m[0], 1.0)), 2), doygunluk=round(sv, 2),
                en_kizil_srgb=[round(x) for x in kir.mean(0)], ten_srgb=[round(x) for x in np.median(ten, 0)],
                koyu_ten_L=round(float(L(m) / max(L(np.median(ten, 0)), 1.0)), 2),
                mw_px=round(float(MW.get((ad, cz), 0)), 1))


if __name__ == "__main__":
    sr = ["once", "basi", "sonra"]
    isler = ISLER
    for a in sys.argv[1:]:
        if a.startswith("--surumler="):
            sr = a.split("=", 1)[1].split(",")
        if a.startswith("--isler="):   # ör. --isler=nihat3_1080,tolga14_1080
            isler = [tuple(x.rsplit("_", 1)) for x in a.split("=", 1)[1].split(",")]
    # m58b (once) CSV'sinde mw yok: ağız eni önce agizQ çekimlerinden (sonra, basi) alınır
    sira = [x for x in ("sonra", "basi") if x in sr] + [x for x in sr if x not in ("sonra", "basi")]
    for ad, cz in isler:
        for s in sira:
            for kip in ("acik", "kapali", "yuvarlak"):
                try:
                    print("UZAKRENK " + json.dumps(olc(ad, cz, s, kip), ensure_ascii=False), flush=True)
                except Exception as ex:
                    print("UZAKRENK_HATA %s %s %s %s %r" % (ad, cz, s, kip, ex), flush=True)

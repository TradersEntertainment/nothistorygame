#!/usr/bin/env python3
# agizR tur 2: g_deri_yuz.gd _konum_suz'un Python kopyası (r1 ve r2 kuralları). 12b oyun çekiminde cek.gd BAS'ı
# kaçırınca Engine.time_scale = HIZ (6) kalıyor: dt = 0,2 > 0,1 → süzgeç her karede ham konuma oturuyor, CSV'deki
# konum = HAM konum. Bu ham diziyi dt = 1/30 (oyun hızı) ile iki süzgeçten geçirip geri kare sayar.
# Kullanım: konum_oynat.py <olcu_oyun.csv> [--hiz=1.0]
import csv, sys
SICRA, BUYUK, ILERI_KARE, GERI, ILERI, ILERI_K = 0.25, 1.0, 15, 0.6, 0.3, 0.1


def suz(hamlar, dt, hiz, r2):
    kz, say, cik = -1.0, 0, []
    for ham in hamlar:
        ileri = ham - kz > SICRA
        say = say + 1 if ileri else 0
        if r2:
            otur = kz < 0 or ham - kz < -SICRA or ham - kz > BUYUK or (ileri and say >= ILERI_KARE)
        else:
            otur = kz < 0 or abs(ham - kz) > SICRA
        if otur or dt <= 0 or dt > 0.1:
            kz, say = ham, 0
            cik.append(kz)
            continue
        adim = dt * hiz
        t = kz + adim
        f = ham - t
        t += max(f, -GERI * adim) if f < 0 else min(f * ILERI_K, ILERI * adim)
        kz = max(t, kz)
        cik.append(kz)
    return cik


def geri(d):
    return [i for i in range(1, len(d)) if d[i] < d[i - 1] - 1e-6]


yol = sys.argv[1]
hiz = float(next((a.split("=")[1] for a in sys.argv[2:] if a.startswith("--hiz=")), 1.0))
s = [r for r in csv.DictReader(open(yol)) if r["kaynak"] == "ses"]
k = [int(r["kare"]) for r in s]
h = [float(r["konum"]) for r in s]
print("HAM satir=%d geri=%d geri_kare=%s" % (len(h), len(geri(h)), [k[i] for i in geri(h)]))
for ad, r2 in (("r1", False), ("r2", True)):
    c = suz(h, 1 / 30, hiz, r2)
    g = geri(c)
    sap = [c[i] - h[i] for i in range(len(h))]
    son = [abs(x) for x in sap[30:]] or [0]
    print("OYNAT_%s dt=1/30 geri=%d geri_kare=%s sapma_son_maks=%.3f ilk40_maks=%.3f" % (
        ad, len(g), [k[i] for i in g], max(son), max(abs(x) for x in sap[:40])))

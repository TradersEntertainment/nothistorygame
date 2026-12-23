# kapi2.py — yüz kapısı (KARAR 9, ATILIM_P1 2. iş). Eski §3.4 sakinlik kapısının yerine geçer: alt VE üst sınır.
#   python3 kapi2.py <tas|doseme|siva> <kare> <px/m> x0 y0 x1 y1 [x0 y0 x1 y1 …]   kutuların ortancası; kutu TEK yüz olmalı (derz, kenar, gölge sınırı girmez), güneşli, 3 m ve 8 m
#   python3 kapi2.py --olu <kare> …                                               ölü karo payı (hedef ≤ %2)
#   python3 kapi2.py --sina                                                       aracın kendi sınaması: Haliç taşı geçer; P2 taşı, P4 sıvası, P5 döşemesi, hedef_on_tas kalır
# ince < 1,2 cm · orta 1,2–5 cm · iri > 5 cm: doğrusal parlaklığın bant sapması / ortalaması (ortak/gurultu.py ile aynı süzgeç, 260 px/m'ye getirilerek).
# ölü karo: kare 1600 px ene getirilir, gök dışındaki 20×20 karolarda log2 parlaklığın 1–8 px çaplı (σ 0,5–4) bandının sapması 0,05'ten küçük olanların payı.
import os, sys, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G, label
KAPI = {"tas": ((.09, .13), (.08, .11)), "doseme": ((.08, .12), (.07, .09)), "siva": ((.05, .08), (.05, .08))}; OLU = 2.0; EN_AZ = 180    # px/m: bundan seyrek karede ince bant ölçülmez
def olc(im, pm):
    """im: PIL kırpık; (ince, orta, iri)"""
    im = im.convert("L"); k = 260 / pm; im = im.resize((max(8, round(im.width * k)), max(8, round(im.height * k))), Image.LANCZOS)
    a = (np.asarray(im, np.float32) / 255) ** 2.2; o = a.mean(); f = lambda s: G(a, s) if s else a; b = lambda p, q: float((f(p) - f(q))[2:-2, 2:-2].std() / o)
    return b(0, 1.5), b(1.5, 6), float(f(6).std() / o)
def olu(yol):
    im = Image.open(yol).convert("RGB"); im = im.resize((1600, round(im.height * 1600 / im.width)), Image.LANCZOS); c = np.asarray(im, np.float32) / 255; g = np.log2(np.maximum((c ** 2.2) @ np.array([.2126, .7152, .0722]), 1e-3))
    m = (c[..., 2] > c[..., 0] * 1.02) & (c[..., 2] > .45) | (c.min(-1) > .72) & (c[..., 2] > c[..., 0] * .93); l, _ = label(m); u = np.unique(l[0]); gok = np.isin(l, u[u > 0])    # gök: üst kenara bağlı mavi ya da bulut beyazı
    b = G(g, .5) - G(g, 4); o = [b[y:y + 20, x:x + 20].std() < .05 for y in range(0, g.shape[0] - 19, 20) for x in range(0, 1581, 20) if gok[y:y + 20, x:x + 20].mean() <= .3]; return 100 * float(np.mean(o))
def hukum(yuz, L, pm):
    m = np.median(np.array(L), 0); (a, b), (c, d) = KAPI[yuz]; n = []
    if pm >= EN_AZ and not a <= m[0] <= b: n.append("ince " + ("eksik" if m[0] < a else "fazla"))
    if not c <= m[1] <= d: n.append("orta " + ("eksik" if m[1] < c else "fazla"))
    return m, n
f3 = lambda x: ("%.3f" % x).replace(".", ",")
def yaz(ad, yuz, L, pm):
    m, n = hukum(yuz, L, pm); (a, b), (c, d) = KAPI[yuz]; print(f"KAPI2 {yuz:6s} {ad:34s} ince {f3(m[0])}{'' if pm >= EN_AZ else '*'} ({a}–{b}) · orta {f3(m[1])} ({c}–{d}) · iri {f3(m[2])} · {len(L)} yer · " + ("GECTI" if not n else "KALDI: " + ", ".join(n)) + ("" if pm >= EN_AZ else "  (* kare seyrek, ince sayılmadı)")); return not n
if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "--olu":
        for y in a[1:]: p = olu(y); print(f"KAPI2 ölü karo {os.path.basename(y):34s} %{p:.1f} ".replace(".", ",", 0) + ("GECTI" if p <= OLU else "KALDI") + f" (≤ %{OLU:g})")
    elif a[0] == "--sina":
        R = os.path.dirname(os.path.abspath(__file__)) + "/kapi2_ref/"; K = {}
        for f in sorted(os.listdir(R)): ad, yuz, pm, _ = f[:-4].split("__"); K.setdefault((ad, yuz), []).append((olc(Image.open(R + f), float(pm)), float(pm)))
        ok = True
        for (ad, yuz), q in K.items(): g = yaz(ad, yuz, [l for l, _ in q], min(p for _, p in q)); ok &= g == (ad == "namlu")
        print("KAPI2 SINA", "GECTI" if ok else "KALDI", "(beklenen: yalnız namlu geçer)"); sys.exit(not ok)
    else:
        yuz, yol, pm = a[0], a[1], float(a[2]); q = list(map(int, a[3:])); im = Image.open(yol); sys.exit(not yaz(os.path.basename(yol), yuz, [olc(im.crop(q[i:i + 4]), pm) for i in range(0, len(q), 4)], pm))

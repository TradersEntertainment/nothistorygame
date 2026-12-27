#!/usr/bin/env python3
"""Elle ağız/göz işareti → olcu.json 3B nirengisi (agiz3, goz3, kas3, burun_agiz). Otomatik 'sablon' nirengisi birçok modelde
ağzı burnun altına, bıyığın üstüne ya da çeneye koyuyordu; doğru dudak çizgisi önden çizimde gözle işaretlenir.
  isaretle.py sayfa <çıktı> [ad…]   : ızgaralı ağız ve göz sayfaları (bugünkü nirengi kırmızı artı); koordinat 0…100
  isaretle.py yaz [ad…]             : isaret.json'daki işaretleri modelin yüzeyine düşürür, olcu.json'a yazar
isaret.json: {ad: {"agiz": [[x,y] sağ köşe, orta, sol köşe], "goz": [[x,y] sağ, sol]}}. Çerçeveler:
  agiz: merkez = kaş kemikleri ortası − 1,35 ipd (+ kay), yarı genişlik 0,95 ipd;  goz: merkez = eski goz3 ortası, 1,15 ipd.
İşaret, çizildiği andaki kemik/ipd değerlerini de saklar ("cer"): model yeniden kesilse de aynı noktaya düşer.
Sonra: yuzsuz.py + YUZ_KAYNAK_DIZIN ile yuz.py (yeniden keser), veri.py (oyun verisi)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle, doku, cizdoku, ON
B = os.path.dirname(os.path.abspath(__file__))
OLCU = os.path.join(B, "olcu.json"); ISARET = os.path.join(B, "isaret.json")
KAY = {"arkeolog_3024": (0, 1.45), "rehber_2187b": (0, .75), "roma_lejyoner": (0, .4), "biz_mizrakci": (0, .25), "deniz": (0, -.1)}


def cerceve(ad, m, r):
    """(ağız merkezi, yarı genişlik), (göz merkezi, yarı genişlik) — modelin bugünkü kemik/nirengisinden"""
    k = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
    ipd = float(r["ipd"]); kas = (k("Kas_R") + k("Kas_L")) / 2
    g = KAY.get(ad, (0, 0))
    if r.get("goz3"):
        G = np.array(r["goz3"], float)
    else:
        G = np.array([k("Kas_R"), k("Kas_L")]); G[:, 1] -= 0.25 * ipd
    return ([kas[0], kas[1] - 1.35 * ipd - g[1] * ipd, kas[2] + g[0] * ipd], 0.95 * ipd), (list(G.mean(0)), 1.15 * ipd)


def ciz(m, mer, ol, boy, tex=None):
    mer = np.array(mer, float)
    tri = m["I"][(np.linalg.norm(m["P"] - mer, axis=1) < ol * 3.2)[m["I"]].any(1)]
    q = mer @ ON.T
    return cizdoku(m["P"], tri, m["UV"], tex if tex is not None else np.zeros((4, 4, 3), np.uint8), ON, (q[0], q[1]), ol, boy=boy,
                   vc=m["C"] if tex is not None else None, isik=False, zdon=True), q


def dusur(m, mer, ol, xy, boy=400):
    """Çerçevedeki (0…100) noktayı yüzeye düşür: 3B nokta"""
    r, q = ciz(m, mer, ol, boy); z = r[-1]
    inv = np.linalg.inv(ON) if ON.shape == (3, 3) else ON.T
    c = []
    for x, y in xy:
        i, j = int(np.clip(x / 100 * boy, 0, boy - 1)), int(np.clip(y / 100 * boy, 0, boy - 1))
        w = z[max(j - 2, 0):j + 3, max(i - 2, 0):i + 3]; w = w[w > -1e8]
        d = float(np.median(w)) if w.size else float(q[2])
        c.append(inv @ np.array([q[0] + (x / 50 - 1) * ol, q[1] - (y / 50 - 1) * ol, d]))
    return c, z, q


def burun_ucu(m, goz_y, agiz, ipd):
    """Göz ile ağız arasında orta çizgide en önde duran nokta (y)"""
    mer = [agiz[0], 0.5 * (goz_y + agiz[1]), agiz[2]]; ol = 0.75 * ipd
    r, q = ciz(m, mer, ol, 200); z = r[-1]
    orta = z[:, 92:108].max(1); ys = q[1] - ((np.arange(200) + .5) / 100 - 1) * ol
    uy = (ys < goz_y - 0.35 * (goz_y - agiz[1])) & (ys > agiz[1] + 0.15 * (goz_y - agiz[1])) & (orta > -1e8)
    return float(ys[uy][np.argmax(orta[uy])]) if uy.any() else None


def yaz(adlar):
    olc = json.load(open(OLCU, encoding="utf8")); isa = json.load(open(ISARET, encoding="utf8")); n = 0
    for ad in adlar or sorted(isa):
        s = isa[ad]; r = olc.setdefault(ad, dict(ad=ad, yuz=True)); m = yukle(ad)
        if "ipd" not in r:
            r["ipd"] = s["ipd"]
        if "cer" not in s:
            s["cer"] = [[list(map(float, a)), float(b)] for a, b in cerceve(ad, m, r)]
        (am, ao), (gm, go) = s["cer"]
        if "goz_ag" in s and "goz_cer" not in s:      # göz eski goz3 çerçevesinin dışında: merkez kaş − 1,25 ipd, 1,1 ipd
            kk = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
            kas = (kk("Kas_R") + kk("Kas_L")) / 2
            s["goz_cer"] = [[float(kas[0]), float(kas[1] - 1.25 * r["ipd"]), float(kas[2])], 1.1 * float(r["ipd"])]
        if "goz_ag" in s:
            (gm, go), s["goz"] = s["goz_cer"], s["goz_ag"]
        if "goz" in s:
            G = dusur(m, gm, go, s["goz"])[0]
            ipd = abs(G[0][2] - G[1][2])
            K = dusur(m, G[0] * .5 + G[1] * .5, 1.15 * ipd, [[50 + 50 * (g[2] - (G[0][2] + G[1][2]) / 2) * yon(m) / (1.15 * ipd), 50 - 50 * ((g[1] + 0.30 * ipd) - (G[0][1] + G[1][1]) / 2) / (1.15 * ipd)] for g in G])[0]
            r["goz3"] = [[round(float(x), 5) for x in g] for g in G]; r["kas3"] = [[round(float(x), 5) for x in g] for g in K]; r["ipd"] = round(float(ipd), 5)
        if not r.get("goz3"):
            kk = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
            r["kas3"] = [[round(float(x), 5) for x in kk(n)] for n in ("Kas_R", "Kas_L")]
            r["goz3"] = [[a[0], round(a[1] - 0.25 * r["ipd"], 5), a[2]] for a in r["kas3"]]
        if "agiz" not in s and not r.get("agiz3"):      # ölçüsü olmayan kopya model: bugünkü ağız kemikleri
            kk = lambda n: m["bag"][m["adlar"].index(n)][:3, 3]
            r["agiz3"] = [[round(float(x), 5) for x in p] for p in (kk("Agiz_R"), (kk("Agiz_R") + kk("Agiz_L")) / 2 * [0, 1, 1] + [kk("DudakUst")[0], 0, 0], kk("Agiz_L"))]
            r["burun_agiz"] = round(0.45 * (0.5 * (r["goz3"][0][1] + r["goz3"][1][1]) - r["agiz3"][1][1]), 5)
        if "agiz" in s:
            A = dusur(m, am, ao, s["agiz"])[0]
            gy = 0.5 * (r["goz3"][0][1] + r["goz3"][1][1]); by = burun_ucu(m, gy, A[1], float(r["ipd"]))
            r["agiz3"] = [[round(float(x), 5) for x in a] for a in A]
            h = gy - A[1][1]; r["burun_agiz"] = round(float(np.clip((by - A[1][1]) if by else 0.45 * h, 0.35 * h, 0.55 * h)), 5)
            r["agiz_yontem"] = "elle"
        r["elle3"] = True; n += 1
        print("ISARET %-22s ipd=%.4f agiz_y=%s burun=%.4f yar=%.4f" % (ad, r["ipd"], r["agiz3"][1][1], r["burun_agiz"], abs(r["agiz3"][0][2] - r["agiz3"][2][2]) / 2))
    json.dump(olc, open(OLCU, "w", encoding="utf8"), ensure_ascii=False, indent=1, sort_keys=True)
    json.dump(isa, open(ISARET, "w", encoding="utf8"), ensure_ascii=False, indent=0, sort_keys=True)
    print("ISARET yazildi", n)


def yon(m):
    """ekran +x'in model z'sindeki yönü"""
    return 1.0 if ON[0][2] > 0 else -1.0


def oyun_ipd(ad):
    """olcu.json'da kaydı olmayan model: oyundaki ölçüsü (g_deri_yuz_veri.gd)"""
    from agiz_pano import veri
    return float(veri()[ad]["ipd"])


def sayfa(cik, adlar):
    from PIL import Image, ImageDraw
    olc = json.load(open(OLCU, encoding="utf8"))
    adlar = adlar or sorted(a for a in olc if olc[a].get("yuz"))
    BY, C, R = 364, 4, 4
    for s in range(0, len(adlar), C * R // 2):
        o = Image.new("RGB", (C * (BY + 4), R * (BY + 4))); d = ImageDraw.Draw(o)
        for i, ad in enumerate(adlar[s:s + C * R // 2]):
            m = yukle(ad); r = olc.get(ad) or {"ipd": oyun_ipd(ad)}; tex = doku(m)
            for t, (mer, ol) in enumerate(cerceve(ad, m, r)):
                j = i * 2 + t; x, y = (j % C) * (BY + 4), (j // C) * (BY + 4)
                img, q = ciz(m, mer, ol, BY, tex); o.paste(Image.fromarray(img[0]), (x, y))
                for g in range(10, 100, 10):
                    for a in ((x, y + BY * g / 100, x + 12, y + BY * g / 100), (x + BY * g / 100, y + BY - 10, x + BY * g / 100, y + BY)):
                        d.line(a, fill=(0, 255, 255))
                    d.text((x + 14, y + BY * g / 100 - 6), str(g), fill=(255, 255, 0))
                for p in r.get("agiz3" if t == 0 else "goz3") or []:
                    e = np.array(p) @ ON.T; X = x + BY / 2 * (1 + (e[0] - q[0]) / ol); Y = y + BY / 2 * (1 - (e[1] - q[1]) / ol)
                    d.line((X - 7, Y, X + 7, Y), fill=(255, 0, 0), width=2); d.line((X, Y - 7, X, Y + 7), fill=(255, 0, 0))
                d.text((x + 2, y), ad, fill=(255, 255, 0))
        o.save("%s_%02d.jpg" % (cik, s // (C * R // 2)), quality=90)


if __name__ == "__main__":
    {"sayfa": lambda a: sayfa(a[0], a[1:]), "yaz": yaz}[sys.argv[1]](sys.argv[2:])

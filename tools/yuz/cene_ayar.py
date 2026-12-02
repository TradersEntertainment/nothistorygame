#!/usr/bin/env python3
"""G31b DÜZELTME 7: tam açık çene açısı, YAZILMIŞ GLB'nin gerçek derisiyle (son ağırlıklar, oyundaki doğrusal deri) ölçülerek
ayarlanır: çene ucu inişi (bütün köşelerin en büyük inişi, YUZTEST'in ölçtüğü) boyun %1,45'i (ölçüt %1,2–1,6), ama dudak
açıklığı (alt dudak ortası − üst dudak ortası) 0,6 × dudak genişliğini (G31c; G31b 0,45; olcu.json dudak_sinir) geçmez (dar ağız; ölçüt alt sınırı %0,6).
Açı yalnız veride (olcu.json jaw_aci → g_deri_yuz_veri.gd cene); GLB değişmez. 0,5 rad tavanı raporlanır (sessiz kırpma yok).
Kullanım: cene_ayar.py [ad...]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from ortak import yukle
from sayfa import uygula, poz_karisim

OLCU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "olcu.json")
HEDEF = 0.0145
DAR_ALT = 0.0062


def olc(m, r, t):
    o = dict(r); o["jaw_aci"] = t
    P2 = uygula(m, poz_karisim(r["ad"], o, {"agiz_ac": 1.0}))
    cene = float((m["P"][:, 1] - P2[:, 1]).max())
    ex = m["g31b"]
    u = ex["dudak_ust"][len(ex["dudak_ust"]) // 2]; a = ex["dudak_alt"][len(ex["dudak_alt"]) // 2]
    acik = float((P2[u, 1] - P2[a, 1]) - (m["P"][u, 1] - m["P"][a, 1]))
    return cene, acik


def coz(f, hedef):
    lo, hi = 0.0, 0.5
    if f(hi) < hedef:
        return hi, True
    for _ in range(30):
        mid = 0.5 * (lo + hi)
        if f(mid) < hedef:
            lo = mid
        else:
            hi = mid
    return 0.5 * (lo + hi), False


def ayarla(m, r):
    """Yazılmış GLB (m) ve ölçü (r: ad, ipd, agiz_yar, [dudak_sinir]) → (açı, dar, dar_alt, tavan, çene inişi, dudak açıklığı).
    G31c: yuz.py taşma döngüsü de bunu kullanır (denetlenen açı = oyundaki açı)."""
    boy = float(m["P"][:, 1].max())
    gen = 2 * r["agiz_yar"]
    t1, tav1 = coz(lambda t: olc(m, r, t)[0], HEDEF * boy)
    sinir = float(r.get("dudak_sinir") or 0.6)     # G31c: 0,45 → 0,6 (model başına geçersiz kılınabilir)
    t2, tav2 = coz(lambda t: olc(m, r, t)[1], sinir * gen)
    t = min(t1, t2); dar = t2 < t1
    dar_alt = False
    if dar and olc(m, r, t)[0] < DAR_ALT * boy:
        # çok dar ağız: ölçüt alt sınırı (%0,6) için dudak sınırı biraz aşılır (raporlanır)
        t, _ = coz(lambda t_: olc(m, r, t_)[0], DAR_ALT * boy); dar_alt = True
    tavan = t >= 0.4999
    c, a = olc(m, r, t)
    return t, dar, dar_alt, tavan, c, a


if __name__ == "__main__":
    o = json.load(open(OLCU))
    adlar = sys.argv[1:] or sorted(a for a, r in o.items() if r.get("yuz"))
    for ad in adlar:
        r = o[ad]
        if not r.get("yuz"):
            continue
        m = yukle(ad)
        boy = float(m["P"][:, 1].max())
        gen = 2 * r["agiz_yar"]
        t, dar, dar_alt, tavan, c, a = ayarla(m, r)
        r.update(jaw_aci=round(t, 4), dar=bool(dar), dar_alt=dar_alt, tavan=bool(tavan),
                 acik_cene_yuzde=round(100 * c / boy, 3), acik_dudak_yuzde=round(100 * a / boy, 3), acik_oran=round(a / gen, 3))
        print("CENE %s aci=%.4f cene=%.2f%% dudak/genislik=%.2f dar=%s%s%s" % (ad, t, 100 * c / boy, a / gen, dar,
              " dar_alt" if dar_alt else "", " TAVAN" if tavan else ""))
    json.dump(o, open(OLCU, "w"), ensure_ascii=False, indent=1, sort_keys=True)

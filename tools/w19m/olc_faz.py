#!/usr/bin/env python3
"""W19-M tepki evreleri (onarım 1): kalkış / tutuş / dönüş / sonrası el hızı tepeleri ve kilit süresinin tabana oranı.
Kullanım: python3 -B olc_faz.py <st/ad> <fps> [taban_st]
Evreler günlükteki işaretlerden (koşu GDERI_EMOTEIZ=1 ile): EMOTE bas (ef = motor karesi), EMOTEIZ kalk (tween başı, hız
çarpanı), EMOTEIZ donus.
Kalkış penceresi tween başından nominal kalkış süresi / hız + 2 kare; tutuş kalkış sonundan dönüş başına; dönüş dönüş başından
kilidin kalktığı kareye; sonrası kilit kalktıktan 1 sn. Hızlar iki elin büyüğü (kişi uzayı, m/s); kare_cm = sonrası penceresinde
elin GÖVDEYE (boyun) göre kare başı yer değiştirmesi (katman 1 girişinde modelin dikey kayması adım 3 / G34 alanı; ayrı yazılır).
Alt sınır (alt): kalkış ve dönüşte elin aldığı yol (Lk, Ld, m; iki elin büyüğü) SINE tepe ölçütlerinde (kalkış 5, dönüş 3 m/s:
tepe = π/2 × yol / süre) en kısa sürelerle + katman 2 bekleyişi (0,13 sn) + kalkış ile dönüş arasındaki en kısa tutuş 0:
kilidin bu yollarla inebileceği en kısa süre; alt/taban > 1,3 ise ölçüt (≤ 1,3 × taban) bu hareketle sağlanamaz.
alt2: alt + hareketin kendi içeriği (kalkış bitişinden dönüş başına: el sallama, yumruk, yüze kapama; tabandaki gibi)
"""
import csv, re, sys
import numpy as np

# Kalkış adımının süresi (sn, hız 1): onarım 2 cheer 0,3 (EMOTE_KALK_SEV), wave 0,52 + sallama kalkışın %60'ında 2 × 0,14 = 0,6
KALK = {"surprise": 0.36, "cheer": 0.3, "wave": 0.6, "point": 0.33, "shrug": 0.27, "arms_cross": 0.45, "laugh": 0.25,
        "facepalm": 0.45, "think": 0.5, "stamp": 0.33}
TABAN = {"surprise": 0.87, "cheer": 0.67, "wave": 1.17, "point": 1.33, "shrug": 0.83, "arms_cross": 2.50, "laugh": 1.47,
         "facepalm": 1.07, "think": 1.50}
d = sys.argv[1]
fps = float(sys.argv[2])
rows = list(csv.DictReader(open(d + "/kol.csv")))
log = open(d + "/log.txt").read().splitlines()
by = {}
for r in rows:
    by.setdefault(r["model"], []).append(r)
ofs = None
olay = []
kalk = {}
don = {}
for l in log:
    m = re.match(r"EMOTE bas (\d+) (\S+) (\S+) (\d+) olcek=\S+ ef=(\d+)", l)
    if m:
        k, mod, tur, no, ef = int(m.group(1)), m.group(2), m.group(3), int(m.group(4)), int(m.group(5))
        if ofs is None:
            ofs = ef - k
        olay.append((k, mod, tur, no))
    m = re.match(r"EMOTEIZ kalk (\d+) (\S+) hiz=(\S+) (\S+)", l)
    if m:
        kalk.setdefault(m.group(2), []).append((int(m.group(1)) - (ofs or 0), float(m.group(3)), m.group(4)))
    m = re.match(r"EMOTEIZ donus (\d+) (\S+) yol=(\S+) sure=(\S+)", l)
    if m:
        don.setdefault(m.group(2), []).append((int(m.group(1)) - (ofs or 0), float(m.group(4))))


def yol(R, a, b):
    """[a, b] karelerinde iki elin aldığı yolun büyüğü (m, kişi uzayı)"""
    ks = {int(r["k"]): r for r in R}
    en = 0.0
    for y in ("hL", "hR"):
        t = 0.0
        for k in range(a + 1, b + 1):
            if k in ks and k - 1 in ks:
                t += np.linalg.norm(np.array([float(ks[k][y + c]) - float(ks[k - 1][y + c]) for c in "xyz"]))
        en = max(en, t)
    return en


def hiz(R, a, b, rel=False):
    """R satırları, [a, b) karelerinde iki elin kare başı hızının büyüğü (m/s); rel: boyna göre (cm/kare döner)"""
    ks = {int(r["k"]): r for r in R}
    en = 0.0
    for k in range(a + 1, b):
        if k not in ks or k - 1 not in ks:
            continue
        p, q = ks[k - 1], ks[k]
        for y in ("hL", "hR"):
            dv = np.array([float(q[y + c]) - float(p[y + c]) for c in "xyz"])
            if rel:
                dv -= np.array([float(q["n" + c]) - float(p["n" + c]) for c in "xyz"])
            en = max(en, np.linalg.norm(dv) * (100.0 if rel else fps))
    return en


print("%-10s %-15s %5s %5s %5s %5s %5s %5s %5s %5s %6s %5s %5s %5s %5s %5s %5s" % ("tur", "model", "hiz", "kilit", "oran", "kalk", "tutus", "donus", "don_s", "sonra", "s_cm", "bekle", "tween", "Lk", "Ld", "alt", "alt2"))
ozet = {}
for (k0, mod, tur, no) in olay:
    R = by.get(mod, [])
    ks = [int(r["k"]) for r in R]
    lk = {int(r["k"]): int(r["lock"]) for r in R}
    on = next((k for k in range(k0, k0 + int(3 * fps)) if lk.get(k, 0) > 0), None)
    if on is None:
        print("%-10s %-15s (kilit yok: klip)" % (tur, mod))
        continue
    off = next((k for k in range(on, on + int(6 * fps)) if lk.get(k, 1) == 0), on)
    kl = [x for x in kalk.get(mod, []) if on - 2 <= x[0] <= off]
    dn = [x for x in don.get(mod, []) if on <= x[0] <= off + 1]
    if not kl:
        continue
    t0, hz, _ = kl[0]
    t1 = t0 + int(round(KALK.get(tur, 0.3) / hz * fps)) + 2
    d0 = dn[0][0] if dn else off
    ds = dn[0][1] if dn else 0.0
    vk = hiz(R, t0 - 1, min(t1, d0))
    vt = hiz(R, t1, d0) if d0 > t1 + 1 else float("nan")
    vd = hiz(R, d0 - 1, off + 1)
    vs = hiz(R, off, off + int(fps))
    sc = hiz(R, off, off + int(fps), rel=True)
    kil = (off - on) / fps
    oran = kil / TABAN.get(tur, kil)
    Lk = yol(R, t0, min(t1, d0))
    Ld = yol(R, d0, off)
    alt = 0.13 + np.pi / 2 * Lk / 5.0 + np.pi / 2 * Ld / 3.0
    alt2 = alt + max(0.0, (d0 - min(t1, d0)) / fps)
    print("%-10s %-15s %5.2f %5.2f %5.2f %5.2f %5.2f %5.2f %5.2f %5.2f %6.1f %5.2f %5.2f %5.2f %5.2f %5.2f %5.2f" % (tur, mod, hz, kil, oran, vk, vt, vd, ds, vs, sc,
          (t0 - on) / fps, (d0 - t0) / fps, Lk, Ld, alt / TABAN.get(tur, 1.0), alt2 / TABAN.get(tur, 1.0)))
    o = ozet.setdefault(tur, [9, 0, 0, 0, 0, 0, 0, 9])
    o[6] = max(o[6], alt / TABAN.get(tur, 1.0))
    o[7] = min(o[7], alt2 / TABAN.get(tur, 1.0))
    o[0] = min(o[0], oran)
    o[1] = max(o[1], oran)
    o[2] = max(o[2], vk)
    o[3] = max(o[3], vd)
    o[4] = max(o[4], vs)
    o[5] = max(o[5], sc)
print("OZET tur: oran min-max | kalkis max | donus max | sonra max | sonra cm/kare (govdeye) max | alt/taban max | alt2/taban min")
for t, o in ozet.items():
    print("  %-10s %.2f-%.2f | %.2f | %.2f | %.2f | %.1f | %.2f | %.2f" % (t, o[0], o[1], o[2], o[3], o[4], o[5], o[6], o[7]))

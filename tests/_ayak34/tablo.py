#!/usr/bin/env python3
"""G34: AYAKKAYMA günlüklerinden bölüm × tür × durum tablosu (benzersiz kişi sayısı) + kök ipuçları.
Kullanım: tablo.py <günlük dizini> [ikinci dizin: önce|sonra karşılaştırma]"""
import sys, os, re, collections
DUR = ["yuru", "dur", "don", "konus", "tasi", "is"]
TUR = ["ayak_kayma", "ayak_havada", "ayak_gomuk"]
pat = re.compile(r"^VISAUDIT(?:_ADAY)? (ayak_kayma|ayak_havada|ayak_gomuk) (\S+) (\S+) ([\d.]+) (\w+) (.*)$")

def oku(d):
    t = {}
    for f in sorted(os.listdir(d)):
        if not f.endswith(".log"):
            continue
        b = f[:-4]
        s = collections.defaultdict(set)
        sonuc = "?"
        for line in open(os.path.join(d, f), errors="replace"):
            m = pat.match(line)
            if m:
                tur, sahne, kisi, hiz, durum, ek = m.groups()
                s[(tur, durum)].add(kisi)
                kat = re.search(r"katman=(\d)", ek)
                s[(tur, "k" + (kat.group(1) if kat else "?"))].add(kisi)
            elif "AUTOTEST PASS" in line:
                sonuc = "PASS"
            elif "AUTOTEST FAIL" in line and sonuc != "PASS":
                sonuc = "FAIL"
        t[b] = (sonuc, s)
    return t

def anahtar(b):
    m = re.match(r"(\d+)(.*)", b)
    return (int(m.group(1)), m.group(2)) if m else (999, b)

def satirlar(t, t2=None):
    out = ["| bölüm | sonuç | " + " | ".join("kayma " + d for d in DUR) + " | havada | gömük | kayma k1/k2 |",
           "|---" * (len(DUR) + 5) + "|"]
    top = collections.Counter(); top2 = collections.Counter()
    for b in sorted(set(t) | set(t2 or {}), key=anahtar):
        def h(tt, tur, d):
            return len(tt[b][1].get((tur, d), ())) if b in tt else 0
        cells = []
        def cell(tur, d):
            a = h(t, tur, d); top[(tur, d)] += a
            if t2 is not None:
                c = h(t2, tur, d); top2[(tur, d)] += c
                return "%d → %d" % (a, c)
            return str(a)
        for d in DUR:
            cells.append(cell("ayak_kayma", d))
        hv = sum(h(t, "ayak_havada", d) for d in DUR); gm = sum(h(t, "ayak_gomuk", d) for d in DUR)
        top[("havada", "")] += hv; top[("gomuk", "")] += gm
        if t2 is not None:
            hv2 = sum(h(t2, "ayak_havada", d) for d in DUR); gm2 = sum(h(t2, "ayak_gomuk", d) for d in DUR)
            top2[("havada", "")] += hv2; top2[("gomuk", "")] += gm2
            cells += ["%d → %d" % (hv, hv2), "%d → %d" % (gm, gm2)]
        else:
            cells += [str(hv), str(gm)]
        kk = "%d/%d" % (h(t, "ayak_kayma", "k1"), h(t, "ayak_kayma", "k2"))
        if t2 is not None:
            kk += " → %d/%d" % (h(t2, "ayak_kayma", "k1"), h(t2, "ayak_kayma", "k2"))
        son = t[b][0] if b in t else "-"
        if t2 is not None:
            son += " → " + (t2[b][0] if b in t2 else "-")
        out.append("| %s | %s | %s | %s |" % (b, son, " | ".join(cells), kk))
    tc = [str(top[("ayak_kayma", d)]) + ((" → %d" % top2[("ayak_kayma", d)]) if t2 is not None else "") for d in DUR]
    hv = str(top[("havada", "")]) + ((" → %d" % top2[("havada", "")]) if t2 is not None else "")
    gm = str(top[("gomuk", "")]) + ((" → %d" % top2[("gomuk", "")]) if t2 is not None else "")
    out.append("| **toplam** | | %s | %s | %s | |" % (" | ".join(tc), hv, gm))
    return out

t = oku(sys.argv[1])
t2 = oku(sys.argv[2]) if len(sys.argv) > 2 else None
print("\n".join(satirlar(t, t2)))

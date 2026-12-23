#!/usr/bin/env python3
"""tablo.py <son_olcu klasörü> <belge klasörü>: 158 model × hareket tablosu (önce > sonra). tablo.csv her şeyi, tablo.md özeti tutar.
oran: kumaşın dış yüzünün dışında kalan bacak + astar (gövde siluetinin %'si, en kötü kare ve yön); yama: bunun göze batan, dışarıda
görünen bacağa bağlı olmayan, karşıt renkli parçası; kesik: kumaşın bacağın içine girdiği görünen çizgi (cm)."""
import csv
import json
import os
import sys

HAR = ["dur", "konus", "kalkis", "yuru", "yuru_hizli", "kos", "comel", "otur"]
AD = dict(dur="durma", konus="konuşma", kalkis="kalkış", yuru="yürüme", yuru_hizli="hızlı yürüme", kos="koşma", comel="çömelme", otur="oturma")
d, ck = sys.argv[1:3]
R = {f[:-5]: json.load(open(os.path.join(d, f))) for f in sorted(os.listdir(d)) if f.endswith(".json")}
har = HAR + sorted({h for r in R.values() for h in r["once"]} - set(HAR))
with open(os.path.join(ck, "tablo.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["model", "hareket"] + [q + "_" + z for q in ("oran", "goz", "yama", "kesik") for z in ("once", "sonra")] + ["kare", "yon"])
    for a, r in R.items():
        for h in har:
            if h in r["once"]:
                o, s = r["once"][h], r["sonra"][h]
                w.writerow([a, h] + ["%.3f" % x[q] for q in ("oran", "goz", "yama", "kesik") for x in (o, s)] + [s["kare"], s["yon"]])


def en(r, z, q, hs=None):
    return max([e[q] for h, e in r[z].items() if hs is None or h in hs] or [0])


s = ["# KUMAŞ 43: 158 model × hareket", "", "Gövde siluetinin yüzdesi, her hareketin en kötü karesi ve yönü (8 yön), önce > sonra. Bütün hareketler ve sütunlar: `tablo.csv`.", ""]
s += ["| hareket | en kötü model önce | en kötü model sonra | ortalama önce > sonra | yama ortalaması önce > sonra | %0,1'i aşan model önce > sonra |", "|---|---|---|---|---|---|"]
for h in har:
    m = [a for a in R if h in R[a]["once"]]
    ko, ks = (max(m, key=lambda a: R[a][z][h]["oran"]) for z in ("once", "sonra"))
    ort = lambda z, q: sum(R[a][z][h][q] for a in m) / len(m)
    s.append("| %s | %s %.2f | %s %.2f | %.3f > %.3f | %.3f > %.3f | %d > %d |" % (AD.get(h, h), ko, R[ko]["once"][h]["oran"], ks, R[ks]["sonra"][h]["oran"], ort("once", "oran"), ort("sonra", "oran"), ort("once", "yama"), ort("sonra", "yama"),
             *[sum(R[a][z][h]["yama"] > 0.1 for a in m) for z in ("once", "sonra")]))
s += ["", "Son sütun göze batan yamayı sayar.", "", "| model | " + " | ".join(AD[h] for h in HAR) + " | öbür hareketler | yama (hepsi) | kesik cm (hepsi) |", "|---|" + "---|" * (len(HAR) + 3)]
for a in sorted(R, key=lambda a: -en(R[a], "once", "oran")):
    r = R[a]
    g = lambda h: "%.2f > %.2f" % (r["once"][h]["oran"], r["sonra"][h]["oran"]) if h in r["once"] else "-"
    di = [h for h in r["once"] if h not in HAR]
    s.append("| %s | " % a + " | ".join(g(h) for h in HAR) + " | %.2f > %.2f | %.2f > %.2f | %.0f > %.0f |" % tuple(en(r, z, q, hs) for q, hs in (("oran", di), ("yama", None), ("kesik", None)) for z in ("once", "sonra")))
open(os.path.join(ck, "tablo.md"), "w").write("\n".join(s) + "\n")
hata = {a: r["hata"] for a, r in R.items() if r.get("hata")}
print("model %d hata %s" % (len(R), hata))
print("\n".join(s[4:4 + 2 + len(har)]))

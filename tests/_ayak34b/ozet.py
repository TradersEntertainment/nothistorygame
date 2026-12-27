#!/usr/bin/env python3
"""G34b: AYAKKAYMA günlüklerinden tür × durum özeti (benzersiz kişi): ayak_kayma/havada/gomuk, tek ölçüm aralığı
(_tekkare), sahnenin yerleştirmesi (ayak_kok_*) ve G34c'nin açılışı (_acilis) ayrı. Kullanım: ozet.py <günlük dizini> [ikinci dizin]
Çıktı: markdown tablo (dizin başına bir sütun grubu) ve bölüm bölüm KESIN sayılan satır sayısı."""
import sys, os, re, collections
DUR = ["yuru", "dur", "don", "konus", "tasi", "is"]
pat = re.compile(r"^VISAUDIT(_ADAY)? (ayak_\w+) (\S+) (\S+) ([\d.]+) (\w+) ")

def oku(d):
    say = collections.defaultdict(set)
    bolum = collections.Counter()
    for f in sorted(os.listdir(d)):
        if not f.endswith(".log") and not f.endswith(".txt"):
            continue
        for line in open(os.path.join(d, f), errors="replace"):
            m = pat.match(line)
            if not m:
                continue
            aday, tur, sahne, kisi, hiz, durum = m.groups()
            say[(tur, durum)].add((f, kisi))
            if not tur.startswith("ayak_kok") and not tur.endswith("_tekkare") and not tur.endswith("_acilis") and durum != "is":
                bolum[f.rsplit(".", 1)[0]] += 1
    return say, bolum

dirs = sys.argv[1:]
veri = [oku(d) for d in dirs]
turler = sorted({t for v, _ in veri for (t, _) in v})
print("| tür | durum | " + " | ".join(os.path.basename(d.rstrip("/")) for d in dirs) + " |")
print("|---|---|" + "---|" * len(dirs))
for t in turler:
    for du in DUR:
        n = [len(v.get((t, du), ())) for v, _ in veri]
        if any(n):
            print("| %s | %s | %s |" % (t, du, " | ".join(map(str, n))))
print()
for d, (_, b) in zip(dirs, veri):
    print("KESIN sayılan (iş, _tekkare, ayak_kok_ dışı) %s: toplam %d; %s" % (os.path.basename(d.rstrip("/")), sum(b.values()),
          ", ".join("%s %d" % kv for kv in sorted(b.items()))))

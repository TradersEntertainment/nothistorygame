#!/usr/bin/env python3
"""HIZ 44: karma dökümü kıyasının kimlikten bağımsız hâli. Kişilerin fazı ve tohumu get_instance_id()'den türüyor (kol salınımı,
rig, yüz); betiğe hiç çağrılmayan bir işlev eklemek ya da yeni betik yüklemek bile kimlikleri kaydırıp dökümü tabandan ayırabilir.
Bu araç bir KOPYA ağaçta o yerleri aynı sabitle değiştirir: taban ve yeni kod ikisi de böyle koşulunca fark yalnız hesaptandır.
Kullanım: python3 tests/_hiz44/kimliksiz.py KOPYA_AĞAÇ   (oyun ağacında ÇALIŞTIRMA: scripts/npc/*.gd yerinde değişir;
kopya: takilma_kur.py ya da scripts klasörünün kopyası). İki kopyada da aynı sayıda "faz yeri" yazmalı."""
import glob, os, re, sys

kok = os.path.abspath(sys.argv[1])
if os.path.exists(os.path.join(kok, ".git")):
    sys.exit("git ağacı: kopya ver")
n = 0
for p in glob.glob(os.path.join(kok, "scripts/npc/*.gd")):
    s = open(p, encoding="utf8").read()
    y, a = re.subn(r"(?<![\w.])(?:\w+\.)?get_instance_id\(\)(?=\s*[%/&])", "4242", s)
    y, b = re.subn(r"hash\((?:\w+\.)?get_instance_id\(\)\)", "hash(4242)", y)
    if a + b:
        open(p, "w", encoding="utf8").write(y)
        n += a + b
print("faz yeri", n)

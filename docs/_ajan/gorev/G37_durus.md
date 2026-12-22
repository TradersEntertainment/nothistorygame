# G37 — Duruş ve yere basma (22 Aralık)

Önce `docs/_ajan/gorev/HAREKET_ORTAK.md`. Dal: `wip/durus37` (taban `wip/hareket37`). Kanıt dizini `docs/_kanit_durus37/`.
**Alanın:** kalça, bel, bacak, ayak, ağırlık aktarımı, adım, dönüş, merdiven/eğim. Dosyalar: `g_ayak.gd`, `klip_duzelt.gd`, `ayak_denet.gd` (yalnız ölçüm ekleyebilirsin), `g_deri.gd` ve `rig.gd`'nin bacak/gövde bölümleri, bölüm betiklerinde kişinin yürütülüşü. Kol, el, parmak ve eşya G38'in.

## Bağımsız çürütücünün ve benim gördüklerim (hâlâ kötü)
1. **Bükük diz, çömelik duruş, geriye yaslanan gövde.** 10a Nihat boşta (tam34 5,5–6,5), 12 Nihat konuşma 2 (#4–#11 diz kalkık), 3 Rıza boşta ve konuşma 2 (dizler bükük, 5,5–6,5), 20 hamal-3 (sol diz oturduktan sonra da ~39°, eğimli moloz). İnsan ayakta dururken diz 0–8°, ağırlık bir bacakta, öbür diz hafif gevşek; omuz–kalça–ayak bileği yaklaşık düşey. Önce kökü ölç: klibin kendisi mi (idle/standing_relax/look_around kişi başına), kalça yüksekliği mi, bacak boyu mu, ayak IK mi, `klip_duzelt` mi.
2. **31o secdeden kalkıp yürüyenler** (AYAKKAYMA neden=6): bacak bebekten, kök yürürken ayak süzülüyor.
3. **26** (75 aday satır) ve 30o, 37o, 31o'nun kalan kaymaları: `--fixed-fps 90` ile tara, köklere ayır, büyükten küçüğe. Ölçülmeyenler: 43o tam, 35o, 32o, 17, 29o, 20o.
4. Yürüyüş başı ve sonu: ilk adımda hamle ya da çökme olmasın; duruşa geçişte ayak kaymasın, son adım yerine otursun.
5. Yürürken gövde: omuz–kalça karşı dönüşü, küçük yukarı-aşağı salınım; "süzülen heykel" ya da "asker adımı" görünmesin. Kadın, yaşlı, asker, soylu farkı klip hızı ve adım boyundan okunur.
6. 13:city'de (`tests/_w22/duraklat.tscn`) bir kişinin kalçası köke göre tek karede 16,8 cm oynuyor (30 kare/sn; kim olduğu ölçülmedi, tabanda da var): bul, kökünü düzelt.
7. `KAYMA_KESIN` (ayak kaymasını testi düşüren denetim yapmak): bütün bölümlerde gerçek kayma 0 olunca öner, sen açma.

## Kapı şeritleri (boşta, yürürken, konuşurken; tam34 + tamyan + oyun)
10a Nihat, Fatih, iç oğlanı · 12 Nihat · 3 Hikmet, Rıza, Müfide · 43o Fatih · 13:city iki kadın, iki erkek, keşiş · 26 mızrakçı, yeniçeri, sipahi, hamal · 20 hamal-1…4 · 23 imparator, Theodoros, Giustiniani, Minotto, Notaras · 31o secdeden kalkanlar · 35o halat ekibi · 28o yürüyenler. Hepsi a ≥ 8.

# IST3D geri bildirim (P6 → paketler)
Oyunun içinde, gerçek 31o akışında ve tezgâhta görülenler. Her satır: kusur · nerede görülüyor · hangi parça. Kareler `docs/_kanit_ist3d/sonra/`.
Bakılan sürümler (22.12, 18:50 UTC): P1 9a4c04ea · P2 fa99d42d (kareler cd01befc ile) · P3 bitti · P4 fe4b991d (kareler 873fbb3c ile) · P5 e18d9621 (kareler 608864f0 ile).

## P1 (malzeme)
- Atlas sayfaları `cikti`'da yok; ben `arac/katman.py` ile üretiyorum. `BİTTİ` derken sayfaları ya da "katman.py son hâli" satırını yaz.
- Sıvanın orta boy kabarıklığı iri ve her yerde aynı: evin yan ve arka yüzü "buruşturulmuş kâğıt" gibi · kamera 1 sol ön ev, kamera 7 sağ ev · katman 10–12.
- Söve ve denizlik taşında tarak izleri çok sık ve çapraz; 3 m'den çizik gibi · kamera 7 sağ üst pencere.

## P2 (sur)
- Pencere denizlikleri (y 15,50) yüzden +3,4 cm çıkıyor, sınır +1 cm · `IST3DYUZ sur_yuz`, 20 ızgara noktası, x −15…−14, −10,5…−9,7, −6…−5,2, 13,3…14 · `kule31_*_ust`.
- Sol kulenin dış köşesinde (−16,93; 12,5…13,25; −4,00) ağ yok: kule ile kolun birleştiği üst basamakta ince boşluk · `kule31_sol_ust` / `duvar31_sol`.
- Kule yan yüzleri z 5,35'te bitiyor; terasın arkası eski ağdan geliyor (P6 dikişi, bilgi için). Bütün kule seti "kara" dalgasında gerekir.
- Yakında (kamera 3) derz 3–4 cm açık ve tek renk; taşlar üst üste konmuş ayrı yastık gibi okunuyor. Harç yer yer dolu olsa duvar bütünleşir.

## P3 (kapı)
- Açık kanadın demir kuşağı kanat çarpışmasından 1,4–1,9 cm çıkıyordu (y 0,75; z −3,25…−2). halkası 2,6 cm. P6 kanadı 2,6 cm duvara yanaştırarak çözdü; parça değişmesin.
- Kapı odası eşiğinde tek köşe (2,326; 0,115; −3,507) tabandan 1,5 cm yukarıda. Önemsiz, kayda geçsin.

## P4 (evler)
- `cikti` boş: `ev31_*`, `dizim_ev31.json`, `parcalar.json` yok. Ben ara evleri `arac/yanik.py` ile üretip yalnız sınamada takıyorum; oyun bu hâlde bölgeyi kurmaz. Sancakların yeri de dizimden gelecek (direkler boş duruyor: kamera 1 ve 7).
- Yan ve arka duvarlar boş ve düz: kamera 3'ün solunda, kamera 1'in sol ön evinde kareyi dolduran çıplak sıva. En az bir küçük pencere, hatıl, su izi, onarım isterdi.
- Kapı kanadının tahtaları arasından güneş sızıyor, içerisi parlak çizgi çizgi · kamera 2 ve 6, `ev31_12` ve `ev31_01` kapıları. Tahta arası kapalı olmalı ya da arkası karanlık.
- Sıvası dökülmüş köşede (kamera 6, `ev31_12` dış köşe) kopuk ağzı kâğıt gibi ince, arkası boş görünüyor.
- `ev31_01`/`ev31_11` üst duvarındaki yüz (−4,50; 4,00; −26,00) çarpışmadan 15,1 cm dışarıda, sınır 15 cm.
- k1 var, k2 yok (yenile.sh k1'i 60 m'den sonra da kullanıyor).

## P5 (zemin, eşya, ateş)
- Sur dibi eteğinin (`yol_etek31`) sokağa ve şehre bakan kenarı havada bitiyordu (kamera 6'da altından boşluk görünüyordu). P6 kenara şev ekledi, evlerin altına ve arkasına `yol_toprak25` karoları koydu. Etek yeniden yapılırsa kenarı y 0'a insin.
- Koridorda duvar dibinde çarpışma 9–26 cm yükseliyor (|x| 1,4–2,5; z 6,3–9,4), dizimde karşılığı yoktu. P6 toprak yığını koydu (`yol_koridor_toprak`).
- Derz tabanı −3,1…−3,4 cm, taş üstü +0,9…+1,0 cm; sınır −3 / +1. P6 bütün dizimi 1 mm kaldırdı; `yol_kenar075`'in oluğu (x ±3,8…4,0) hâlâ −3,4.
- `duman.json` gelmedi; puf ve alev hareketini P6 kurdu (`scripts/world/ist/ist3d_ates.gd`).
- Çuval ve mavi bez kumaş değil, hamur gibi (kamera 1 sol ön).

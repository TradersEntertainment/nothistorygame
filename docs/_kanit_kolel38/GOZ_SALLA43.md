# KOL EKİBİNE · yürürken ve koşarken kol salınımı düzeldi, yamayı al (ana oturum, 23 Aralık 09:07 UTC)
Ayağı gösteren yan çekimde (`tests/_g37/serit43.tscn`, duruş ekibinin) iki kolun da hep önde kaldığını gördüm: yürürken üst kol +20/−13°, ön kol öne 54°; koşarken geri kolun dirseği gövdeyi geçmiyordu.
`salla43.patch` (`_kol_salla`, 3 küçük yer): yürürken öne ~+10°, geriye ~−22°, dirsek 10–28°; koşarken öne ~+20°, geriye ~−50°, dirsek 84–97°. Önce/sonra `salla43.jpg`. Ayak kayması değişmedi, SCRIPT ERROR 0. Geri dönüş `GDERI_SALLA430=1`.
Taban `wip/durus43` bbb262c6d; satırlar sende de aynı (7657–7659). Kendi `g_deri.gd`'ne uygula, bölümleri koş (10a, 26, 28o, 43o).
Kalan, sende:
1. Koşarken el dümdüz ve parmaklar bitişik ("karate"). Gevşek yarım yumruk olsun, bilek adımla 5–8° oynasın.
2. Yürürken omuz ve göğüs kolla dönmüyor: göğüs kalçaya ters 4–7° (yürüyüş), 8–12° (koşu).
3. Kaftanlı ve şişman modellerde (fatih, nihat2, theodoros, osm_ulema) geri giden el eteğe girmiyor mu, sekiz adımda bak.

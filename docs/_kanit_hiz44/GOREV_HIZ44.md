# HIZ 44 (23 Aralık 16:11 UTC): karakter kodu hızlanacak, görüntü bir piksel değişmeyecek
**Ölçülen (gerçek makine, i9-11900K + RTX 3090, 1080p en yüksek, bölüm 12, bot ve denetim kapalı):** orta kare ~21 ms (~47 FPS). Ekran kartı 2 ms, çizim 2,5 ms. `scripts/npc/g_deri.gd` kapatılınca 14 ms geri geliyor: 16 karakter, **kişi başı ~0,9 ms**. Orta sınıf bir işlemcide 30 FPS'in altı demek. Dosya 18.675 satır GDScript ve her yakın kişi için her karede çalışıyor.

Dal `wip/hiz44` (temeli `wip/birlesik44`). Yalnız kendi dalına gönder. Durum: `docs/_kanit_hiz44/durum.md`.

## Hedef (sırayla kapı)
1. Yakın kişi: karede ≤ **0,20 ms**'nin bu makinedeki karşılığı, yani bugünkünün **en çok 1/4'ü**; ara hedef 1/2. Uzak ya da ekran dışı kişi ≤ 1/20.
2. En kötü kare: 12, 26, 13:city, 43o, 20'de tek karede sıçrama (kurulum, önbellek, kanıt araması) ≤ ortancanın 2 katı.
3. **Görüntü aynı:** eski ve yeni kod aynı girdiyle yan yana koşar; bütün kemiklerin dünya konumu ≤ 0,2 mm, dönüşü ≤ 0,05°. 158 model × dur, yürü, koş, dön, konuş, otur, eşya tut, tırman. Kare farkı da bakılır. Görsel indirim, hareketi seyrekleştirme, kişiyi basitleştirme YASAK; ekran dışındaki ya da birkaç piksellik kişi başka.

## Yol
1. **Önce ölç.** Parça parça süre (animasyon okuma, aktarım, IK, kavrama, sarkık kol, yen/kumaş, ayak kilidi, yüz, denetimler): durma, yürüme, konuşma, eşya tutma için ayrı ayrı. Yazılımla çizimli makinede de betik süresi ölçülür (`--headless`, `Time.get_ticks_usec`). Tablo `olcu.md`. Masaüstü istasyonu aynı dökümü gerçek makinede çıkarıyor: `mstrbought` `wip/masaustu` `devir/masaustu/sonuc/fps/`.
2. **Bedava olanlar:** yayında çalışan denetim ve kanıt aramaları (oyuncuda kapalı, testte açık kalır; test kapısı gevşemez), her karede kurulan sözlük, dizi ve metin anahtarları, aynı karede birden çok okunan kemik pozu, `has_environment` bayrakları, değişmeyen girdide yeniden hesap.
3. **Yapı:** kemik pozları tek tipli dizide bir kez okunur, bir kez yazılır; sabitler kurulumda; durağan kişinin (girdisi değişmeyen) kol çözümü yeniden kullanılır.
4. **Yetmezse yerli kod:** sıcak matematik (aktarım, IK, yen, kumaş) `GDExtension` (C++, godot-cpp 4.4) olur. Şartlar: Windows, Linux, macOS üçü de yayında derlenir (`release.yml`'e adım önerisi ayrı dosyada; o dosyaya dokunma), kütüphane yüklenmezse GDScript yolu aynen çalışır, iki yolun sonucu madde 3 kapısından geçer. Başlamadan `durum.md`'ye gerekçe ve ölçüyle yaz, onay bekleme.
5. Aynı kalıbı `rig.gd`, `person.gd`, `kavrama.gd`, `g_deri_kumas.gd`, yüz kodunda ve kalabalıkta da ara: hepsinin payı tabloda olsun.

## Birlikte çalışma
- Başka ekipler `g_deri.gd`'yi hâlâ değiştiriyor (B44 birleştiriyor; sırada kumaş, dik duruş, gerçek kayıt kolları). Küçük, tek işlevlik kayıtlar yap; yeni kod mümkünse yeni dosyada; iki saatte bir `wip/birlesik44`'ü al, çakışmayı sen çöz. Her kayıtta davranış aynı kalsın ki B44 istediği an alabilsin.
- Kapatma anahtarı: `GDERI_HIZ0=1` eski yolu verir (kıyas testi bunu kullanır).
- Her adımda: PARSECHECK, el_esya, klip_dongu, AYAKKAYMA, bölüm 3, 10a, 12:nihat, 13:city, 26, 43o PASS, SCRIPT ERROR 0.
- Kurallar: `docs/_ajan/ajan_kurallari.md`. Soru sorma, Türkçe yaz, sık gönder. En çok 4 yardımcı ajan. Main, PR, ücretli hizmet, ses üretimi, oturum ve zamanlayıcı araçları yasak. Sahte ölçüm yok.

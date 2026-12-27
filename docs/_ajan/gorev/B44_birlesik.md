# BİRLEŞTİRME VE SINAMA 44 (ana oturum, 23 Aralık 13:45 UTC)

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). Ortam kurulumu ve genel kurallar: `docs/_ajan/gorev/HAREKET_ORTAK.md` (kurulum bölümü) ve bu dosyanın sonu.

Dalın: `wip/birlesik44`. Tabanı = ortak karakter ağacı `wip/birlesik42` (bc288f07b) + kod incelemesinin 38 kusurundan 36'sının onarımı (e4e8386f2; başsız sınamaları geçti, **bölüm testi koşulmadı, görüntüye bakılmadı**). Bu dal yeni ortak ağaç olacak; dört karakter ekibi ve sonra yayın bunun üstüne kurulacak. Bu yüzden ölçü: hatasız, geri gitmeyen.

## İş 1: onarımın bölüm testi (önce bu)
- `PARSECHECK` (`tests/parse_check.tscn`, `ortak=6`), sonra `--headless … --chapter=N --autotest[=çeşit]`: **3, 10a, 12:nihat, 13:city, 17, 20, 21o, 22, 23, 26, 26o, 28o, 31o, 32o, 36b, 37o, 39o, 43o**. Çeşitler `tests/run_tests.sh`'ten.
- Temiz sayılır: `AUTOTEST PASS`, SCRIPT ERROR 0, satır başında `VISAUDIT `, `KAVRAMAAUDIT `, `ESYAAUDIT` (sorun), `YUKLEMEAUDIT_KESIN `, `HAREKETAUDIT ` 0. Bilinmeyen bölüm adı artık `AUTOTEST FAIL` verir (eskiden sessizce 15 açılıyordu).
- Özellikle bak: 26'da yedek bölük aralıkları (itilen kişi artık zincirleme itmiyor); 31o'da ev içinde sürenin dolması; 26o'da kova bırakma; 39o'da dikiş sırasında sürenin dolması.
- Düşen satırın kökünü bul, düzelt; denetimi gevşetme. Aynı kusuru taban dalda da koş ki bizim mi eski mi belli olsun.

## İş 2: görüntü
Onarım duran herkese nefes ve ağırlık aktarımı getirdi (kodda vardı, çalışmıyordu). `tests/_g37/serit43` ile önce (bc288f07b) / sonra: Hikmet, Nihat, Fatih, yeniçeri, bir kadın; ayakta 8 sn (önden ve yandan), yürüyüşten konuşmaya geçiş, dönüş. Kendin tam boy bak; nefes abartılı, omuz düşüklüğü sakat gibi duruyorsa küçült. İki taze kör eleştirmen (yalnız kare) önce/sonrayı adsız puanlar; sonra ≥ önce olmalı.

## İş 3: dört ekibin son hâlini al
Sırayla ve her birinden sonra PARSECHECK + 6 bölüm: `wip/agiz43` (t17b; 18 modelin yeni GLB'si, halil2/niko2/sehzade2 yaması da orada) → `wip/durus43` → `wip/kolel43` → `wip/kumas43` (durum.md son satırı "PARSECHECK PASS" olan kayıt; büyük çözüm sürüyorsa bekle, öbürleriyle devam et).
- `g_deri.gd` ve `rig.gd`'de çakışma çıkacak: iki tarafın DAVRANIŞI da kalır. `g37_anahtar` listesi birleşimdir. `Kumas43.uygula` `_etek_kur`'un en sonunda kalır. Bilek ve avuç yönü görünen elden (`_goz_yon`) alınır, el kemiğinden değil.
- Modeller değişince yeniden içe aktar; `_agiz35.png` yeni GLB ile eşleşmeli (yoksa ağız boyası eski modelin). Katalog `bayt` güncel.
- Çakışmayı "ours/theirs" ile topluca geçme; her birini oku, `durum.md`'ye bir satır yaz.

## İş 4: ana oturumdan gelecek yamalar
Her iş başında `git fetch` ile kendi dalını çek: `docs/_ajan/gorev/B44_yama_*.diff` ve `B44_not_*.md` gelebilir (kamburluk alanı, gerçek insan kaydından kollar, Hikmet ve Nihat duruşu, fes). Gelince uygula, sına, `durum.md`'ye yaz.

## İş 5: bilinen açıklar (kökten)
1. Fatih koşarken ~1,4 sn'de bir 5,2–5,7 cm kalça sıçraması (klibin döngü eki olabilir).
2. Fatih yürürken konuşmaya geçişin son karesinde sol el 12°, bilek 14° tek karede dönüyor.
3. Geçişin ortasında oyun duraklatılıp sürdürülünce ilk karede kol 13–23° atlıyor (süre sayacı duraklatmayı da sayıyor: `_kol_salla`, `_kol_sark3` ve benzerleri).
4. "hand_in_coat" sol kolu yürümeye başlarken karede 20,5° atlıyor.
5. 31o'da ip kangalı ele alınınca etkileşim kutusu kamerayla geliyor olabilir (istem ekranda kalıyor mu, bak).
6. Kural: bulduğun her kusuru bütün oyunda ara (aynı kalıp başka dosyada, başka kişide, başka bölümde).

## İş 6: tam paket
İş 1–5 bitince `tests/run_tests.sh`'in tamamı (parçalı, aynı anda en çok 2–3 koşu; yavaş makinede yanlış düşen bölümü tek başına bir kez daha koş). fail 0, denetim 0.

## Sınır
- Replik, ses, denge, karakter yüzü ve modeli değişmez. KUTU YASAĞI, havada duran ve iç içe geçen yok, tek görsel dil, dış çizgi kapalı.
- Yalnız `wip/birlesik44`'e gönder; `main`, `wip/birlesik42` ve ekip dallarına gönderme; PR yok. Sık kaydet (konteyner düşebilir). Kayda model kimliği yazma.
- Yasak: ses üretimi, Tripo ve ücretli hizmet, internetten görsel indirme, oturum/zamanlayıcı araçları, `pkill`, denetim susturma, `git clean`, git ayarı.
- Asla kaydedilmez: `*_agiz35.png`, `_Color_*.jpg(.import)`, `*.glb.import`'un kendiliğinden değişenleri, `docs/**/*.import`, hata ayıklama satırları.
- Durum: `docs/_kanit_birlesik44/durum.md` (UTC saat · ne bitti · sayı · ne kaldı). Her iş bitince `İŞ N TAMAM` satırı; en sonda `BİTTİ`.

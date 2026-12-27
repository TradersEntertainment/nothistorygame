# KARAR 12 · Saray kapalı bir TAHT SALONU olur (23 Aralık, 18:57 UTC)

**Sahibi, 23. bölüm için aynen:** "bu saray niye açık her yeri". Haklı. `_build_palace` bir duvar, altı sütun ve bir taht kuruyor;
öbür üç yan ve üst hiç yok. İmparator elçiyi sokakta kabul ediyor. Yeni kit de aynı açık planı güzelleştirdi. Bundan önce
yazılan "avlu" kararları (GOZ_F2_1, GOZ_F2_2, ANA_KARAR) bu noktada geçersizdir.

## Ne kurulur
Dört yanı duvarlı, üstü örtülü kabul salonu (triklinos). Kapıdan girilir. Sokaktan bakan bir SARAY BİNASI görür.

- **Ölçü (hub yereli, c = EMPEROR_POS):** iç hacim x c−4,5 … c+10,5 · z c−7,8 … c+7,8. 23. bölümde herkes bunun içinde duruyor
  (x 0,4…8,0 · z −6,4…+6,7), oyuncu en uzakta c+8,0'da doğuyor (6b, `_alana_git`). Sınırı kurmadan ÖLÇ: kuzeyde zindan hücresi
  (z −30…−22), konsey masası (c + (3; 0; −6,5), arkasındaki Notaras z −21,55), güneyde servi/dolgu evleri. Yer yetmiyorsa
  konsey masası salonun içine doğru kayar; duvar kimsenin içinden geçmez.
- **Kapı:** doğu yüzünün ortası (z = −14), saray–sur caddesinin ekseninde. En az 2,4 m geniş, 3,6 m yüksek, iki kanat İÇERİ açık durur.
  Oyuncu serbestçe girip çıkar, hiçbir bölüm yolu kapanmaz. Kapının iki yanında birer nöbetçi.
- **İçerisi:** taht batı duvarında yarım kubbeli bir apsis içinde. Şimdiki revak sütunları iki sıra iç sütun olur, orta sahın
  yüksek, yanlar alçak. Ahşap kirişli ya da kasetli tavan. Üst sıra kemerli pencereler (alçı kafesli), içeri eğik gün ışığı
  düşer. Duvar altı renkli mermer levha, üstü altın zeminli mozaik ya da fresk. Asılı halka kandiller. Halı, taht, sayeban,
  perde, sancak, şamdan, masa olduğu gibi taşınır.
- **Dışarısı:** P15'in Tekfur cephesi SOKAĞA bakan doğu yüzüne geçer. Öbür üç yüz aynı dilde, sade. Kiremit ya da kurşun çatı.
  Uzak görünüş de (`far_hub`, `sehir.gd` 2455 ve 2506) aynı binayı gösterir: 43o'nun yüksek kamerasından çatısı olan bir saray görünür.
- **Işık:** gündüz pencereden gelen gün + kandil; gece (10h) yalnız kandil, şamdan ve kapıdan mavi gece. Salon karanlıkta boğulmaz:
  yüzler okunur. KARAR 5 ve 7 geçerli.

## Değişmeyenler
Seslendirilen replikler, denge, kişilerin yeri ve etkileşim noktaları. "Bak, saray. Kaftanını düzelt." (D10H_L_04) kapının
ÖNÜNDE çalar: oyuncu eşikte, salon karşısında. Seslendirilmeyen tek yazı değişir: `UI_OBJ6B_EMPEROR` →
"Sarayda, taht salonunda İmparator'un huzuruna çık" / "Go before the Emperor in the throne hall of the palace".

## Sokaktan kimse girmez
Sahibinin karesinde huzurun ortasından sıradan bir kadın geçiyor ve "E · Konuş: Kadın" yazıyordu. Yürüyenler, tezgâhlar, kediler
salonun içine ve kapının 3 m önüne giremez; `_RESERVED` ve yürüyüş alanları buna göre.

## Kanıt
1. Kareler: sahibinin bakışı (girdi/sahip_23.jpg) · kapıdan tahta · tahttan kapıya · tavan ve pencere (30° yukarı) · yan sahın ·
   kapının dışından sokak yüzü · 43o yüksek kamera · 10h gece huzuru.
2. Kendi çevresinde 360° dönüş (8 kare): hiçbir yönde açık yan, gökyüzü sızıntısı, duvar–tavan aralığı yok.
3. 6 (bütün byz çeşitleri), 7, 10h, 12b, 13=city, 23, 23=osm, 24, 43o ×2 PASS; WALKTHRU, VISAUDIT, overlap 0.
4. Kapıdan içeri ve dışarı oyuncu yürüyüşü. İki yeni kör eleştirmen ≥8 (KARAR 10).
Üçgen bütçesi: salon içi ≤1,2 M görünür. Duvarlar dışarıyı örttüğü için şehir içeriden çizilmez (occluder); kare süresini önce/sonra yaz.

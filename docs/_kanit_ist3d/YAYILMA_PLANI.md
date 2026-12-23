# Şehre yayılma planı, ölçüyle

23 Aralık. Aynı parçalarla (P1–P5'in teslimi, P6'nın yerleştirmesi) 31o'daki 40 m'lik caddeden bütün şehre. Sıra `ŞARTNAME §8`'in dalga sırasıdır; burada her dalganın üçgeni, çizimi ve dosya boyu ölçülmüş birimlerle yeniden hesaplandı.

Etiketler: **[Ö]** bu dalda ölçüldü · **[H]** ölçülmüş birimden hesap · **[ÖR]** önceki raporda ölçülmüş, burada yinelenmedi · **[T]** tahmin. **Gerçek ekran kartında kare süresi: ÖLÇÜLMEDİ** (bu makinede yazılım çizicisi var).

Sayıları yeniden üretmek için:
```
python3 tools/ist3d/yayilma_olc.py <sehir_dok.json> <ev_plan_292.json> <p4 cikti>
python3 tools/ist3d/yayilma_sur.py <p2 cikti> <p3 cikti> <p5 cikti> <sehir_dok.json>
```

## 0. Sonuç

1. **Çizim çağrısı engel değil, kazanç.** Kit tek malzemeyle çizildiği için sokakta 2.060 → 64 (ortanca), 3.448 → 117 (%95) ev çizimi; surda 148–188 → 9–22.
2. **Üçgen artıyor ama sınırın içinde.** Sokakta ev payı %95 duruşta +535 bin, en çok +737 bin; sur yolunda sur payı en çok 373 bin. Sorun, bugün zaten 5 M üçgeni aşan kalabalık bölümlerdir (0, 20, 25, 26): oralarda önce kalabalık hafifler.
3. **Dosya boyu tek gerçek darboğaz.** 292 ev türünün hepsi yakın hâliyle 67,5 MB eder, bütçesi 44 MB. Karar: yakın hâl (k0) yalnız en sık **150 türe** (evlerin %95'i, 33,1 MB); kalan 142 tür orta hâliyle ve komşu türün yakın hâliyle kurulur.
4. **1b + 2 + 3 tek sürümde açılır** (surdan şehir, sokaktan sur görünür). Dal bitince değil, üç bayrak birden yeşil olunca.

## 1. Ölçülmüş birimler [Ö]

| Birim | k0 (≤25 m) | k1 (25–110 m) | k2 (ötesi) |
|---|---|---|---|
| Ev (292 türün ortalaması) | 9.593 üçgen (30 tür 16.000 tavanında) | 864 | 120 |
| Duvar yüzü, m² başına | 155 | 19,8 | 0,16 |
| İç kule (bütünü) | 93 bin (üst sınır) | 14,5 bin | 134 |
| Dış kule (bütünü) | 41 bin (üst sınır) | 6,7 bin | 69 |
| Romanos kapı takımı | 44,6 bin | 11 bin | – |
| Sokak döşemesi, m² başına | 137 | 20 | uzak sayfa |
| Dosya, bayt/üçgen (sıkıştırılmış `.res`) | 19,6 (evde 21,3) | 20,5 (evde 24,8) | 26,1 |

31o'da bugün duran hâl: 54 düğüm, k0 754 bin · k1 144 bin · k2 2,5 bin üçgen, 17,2 MB; sekiz kamerada bütün kare üçgeni kitsize göre +274…+470 bin (sınır +600), çizim hepsinde ≤ kitsiz.

## 2. Evler (dalga 3): 8.529 ev, 292 tür, 1.097 sokak

2.500 rastgele göz hizası duruşta, yalnız evlerin payı, örtme sayılmadan **[Ö/H]**:

| | ortanca | %95 | en çok |
|---|---|---|---|
| Bugün (v2), çizim | 2.060 | 3.448 | 3.968 |
| Kit, çizim | **64** | **117** | **153** |
| Bugün, üçgen | 237 bin | 431 bin | 508 bin |
| Kit, üçgen | 363 bin | 958 bin | 1.128 bin |
| 25 m içinde ev (k0) | 5 | 10 | 17 |
| Gölge menzilinde ev | 37 | 52 | 69 |

Aynı duruşta fark: çizim %95 −91 (en kötü +5), üçgen %95 +535 bin, en kötü +737 bin.

Paket:

| Yakın hâli üretilen tür | MB | Evlerin payı |
|---|---|---|
| en sık 50 | 9,0 | %63 |
| 100 | 20,9 | %86 |
| **150 (öneri)** | **33,1** | **%95** |
| 292 | 67,5 | %100 |

Kalan 142 tür (evlerin %5'i, çoğu tek kopya): k1 + k2 kendi planından (142 × 984 üçgen × 25 bayt ≈ 3,5 MB), k0'ı aynı tip ve kat sayısında en yakın ölçülü türden, eni ±%6'ya dek ölçeklenerek. Eşleşmeyenler üretime eklenir; liste üretimden önce `ev_plan_292.json`'dan çıkarılır.

## 3. Surlar (dalga 2 ve 4)

110 m'lik kara dilimi: hepsi k1 175 bin, hepsi k2 1,7 bin üçgen; bugün yakın 67,7 · orta 9,6 · uzak 2,6 bin **[ÖR]**. Oyuncunun durduğu yerlerden, kuşak (iç sur + dış sur + hendek + kuleler), örtme sayılmadan **[H]**:

| Duruş | k0 | k1 | k2 | toplam üçgen | çizim | bugün çizim [ÖR] |
|---|---|---|---|---|---|---|
| İç sur yolu, boyuna | 234 bin | 132 bin | 7 bin | **373 bin** | 22 | 148–188 |
| İç sur yolu, ovaya | 221 | 56 | 0 | 277 | 21 | |
| Peribolos, boyuna | 235 | 131 | 7 | 372 | 22 | |
| Peribolos, dış sura | 208 | 23 | 0 | 231 | 19 | |
| Hendek kıyısı, sura | 115 | 71 | 0 | 186 | 17 | |
| Ova 60 m, sura | 0 | 209 | 2 | 211 | 9 | |
| Şehir yanı 14 m, sura | 262 | 99 | 0 | 360 | 21 | |

Bugün aynı kesimin payı 191–213 bin üçgen **[ÖR]**: artış en çok +180 bin.

Dosya: ortak yüz, kaide, tepe, korkuluk, diş, köşe, mazgal, silme parçaları **0,7 MB** (7,8 km surun tamamı aynı parçalardan). İç kule türü 2,1 MB × 3 plan, dış kule türü 0,9 MB × 2, Romanos kapısı 1,1 MB; öteki 8 kapı aynı söve ve kemer parçalarından, yaklaşık 1 MB'ar **[T]**.

Kural: k0 parçaları **çoklu ağ** (parça türü başına bir çizim), k1 yüzleri 27,5 m'lik hücre başına **çalışma anında tek ağa** birleştirilir. Hazır birleşik k1 dosyası yapılmaz: yalnız kara suru 72 MB ederdi.

Üretilecek eksik parçalar (P2/P3): 8,5 m'lik dış sur için 1,5 m'lik ara sıra; iki dış kule ve üç iç kule planı; sekiz kapının kemer çapları; hendek yüzü ve rampa; merdiven; gedik uçları. Deniz (3,4 m dönem), Haliç, Galata (0,46 m sıra) için ayrı diş ölçüleri.

## 4. Sokak zemini (dalga 3 ile): 66,2 km, 326 bin m²

| Tür | adet | km | ortalama en | göz önünde k0 (25 m) | k1 (110 m'ye) |
|---|---|---|---|---|---|
| ara sokak | 900 | 49,0 | 4,4 m | 14,9 bin | 7,4 bin |
| basamaklı | 88 | 6,3 | 4,5 | 15,5 | 7,7 |
| yol | 56 | 5,4 | 5,5 | 18,9 | 9,4 |
| Mese | 3 | 2,9 | 15,0 | 51,2 | 25,5 |
| savunma | 50 | 2,7 | 4,0 | 13,7 | 6,8 |

Döşeme çoklu ağla dizilir, modül köşeleri sokak eksenine bükülür (v2 sokakları ~7 m'lik kırık çizgi). 31o'nun yer tozu, çatlağı ve isi yere özel biçildi (yol k0'ının 467 bin üçgeni, 9 MB, 40 m için): **şehre böyle taşınmaz**, 66 km için ~15 GB ederdi. Şehirde toz ve kir köşe renginden ve dört ortak `temas` parçasından gelir.

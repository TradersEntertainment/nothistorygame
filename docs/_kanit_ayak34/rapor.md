# G34 — yere basma: rapor

Dal `wip/ayak34` (taban `wip/aa27fix` a3d6cd17). Yöntem: [`yontem.md`](yontem.md). Fazlar: [`durum.md`](durum.md).
Sahibin sözü: "genel olarak tüm karakterlerde … yere basma fiziği bozuk, karakterler yere basmıyor kayıyor".

## Özet

| Ölçüt | Durum |
|---|---|
| AYAKKAYMA denetimi (gerçek zemin, her kare, ≤ 25 m) | **VAR** (`scripts/npc/ayak_denet.gd`); `_denetle` ayak bölümü de gerçek zemine göre |
| Bütün bölümler taraması önce → sonra (62 koşu) | kayma: yürü **104 → 37**, dur **190 → 9**, dön **27 → 6**, konuş **24 → 4**, taşı **77 → 25**; havada **66 → 61**; gömük **94 → 19** (iş: 224 → 196). Hedef 0'dı: **TUTMADI** (aşağıda kalanlar) |
| ADAY → KESIN | **YAPILMADI** (kalan satırlar 0 olmadan KESIN testi düşürür; `AyakDenet.KAYMA_KESIN` false) |
| Deney sahnesi (8 durum × Nihat2/Fatih/asker) | sonra: **24/24 videoda AYAKKAYMA satırı 0** (önce: 24'ün 21'inde satır) |
| Görsel kapı (iki inceleyici ≥ 8, üç ölçüt) | **TUTMADI.** 4 tur, her turda iki YENİ kör inceleyici. Son tur: düz zeminde yürü/konuş/taşı/yavaş/duruş Nihat2 ve askerde H 8–9, G 7–8; merdiven 5–6, eğim 5–7, dönüşün başı 5–6, Fatih "c" 5–7 |
| Hedefli testler ×2, GDERI=0 ×1 | aşağıda ("Testler") |
| Tam paket | aşağıda ("Testler") |
| Başarım (10a, 13) | betik süresi 10a 13,15 → 12,18 ms, 13: 10,10 → 10,66 ms (gürültü düzeyinde); GAyak + bacak IK 0,17–0,26 ms/kare |

## Ne değişti (kısa)
1. **Alt gövde ayrımı:** konuşan, jest yapan, eşya taşıyan, bakan (katman 2) kişide bacaklar artık bebeğin donuk
   bacakları değil, modelin yürüyüş/boşta animasyonu + ayak kilidi. Bacağı gerçekten kullananlar (oturma, çömelme,
   binme, duruş takımı, sahne betiğinin oynattığı bacak) bebekten.
2. **Duruşta kilit + yordamsal adım:** duran ayak dünyaya (taşıyıcıya) kilitli; gövde dönünce/kişi kayınca yerinde kalır,
   eşiği aşınca kavisle adım atar (sırayla iki ayak, dönüşte dönüşün ilerisine).
3. **Yürüyüş:** basma animasyonun döngü maskesinden (düşük kare hızında da), kilit, topuk kalkışı, bırakılan farkın
   havada sönmesi, iki ayak birden havada kalmaz, salınan ayak salınımda yere değmez.
4. **Hız eşlemesi:** kişinin kendi hızı; yavaş yürüyüş de yürüme döngüsüyle (0,12 m/sn üstü, adım %30'a dek kısalır),
   koşuda adım uzar, yan/geri yürüyüş, merdivende kısa adım.
5. **Kök hareketli animasyon (Fatih):** walk/run'da kalça bir döngüde 1,5 birim ileri gidip başa dönüyordu (gövde her
   adımda ±0,75 birim fırlıyordu, doğal hız ölçümü bozuktu): kalça yatayda sabit, hız kalçaya göre ölçülür.
6. **Zemin:** ayak başına ışın (taban ortası, topuk, burun), eğime dönme, basamak kenarı, kenarda ayak köke çekilir,
   leğen alçak ayağa iner (erim sınırıyla).
7. **Yakında yürüyen her karede** güncellenir (seyrek karede model kökle katı gidiyordu).

## Bütün bölümler taraması (AYAKKAYMA, kişi × tür × durum sayısı)
Koşul: `tests/_ayak34/tara.sh`, 62 koşu (`run_tests.sh` bölüm listesi + 1), `--autotest`, `--max-fps 20`, **3 paralel**
(4 paralelde bu makinenin belleği yetmiyor). Ölçülen kişi-kare: önce 750 552 (takılma 38 715), sonra 813 988 (takılma
39 121). Önce = taban kodu + yalnız denetim kancası (aynı denetim). Bölüm bölüm tablo: [`tablo_once_sonra.md`](tablo_once_sonra.md);
ayrı ayrı [`once.txt`](once.txt), [`sonra.txt`](sonra.txt); süzülmüş günlükler [`gunluk/`](gunluk/).

| tür / durum | önce | sonra |
|---|---|---|
| kayma yürü | 104 | 37 |
| kayma dur | 190 | 9 |
| kayma dön | 27 | 6 |
| kayma konuş | 24 | 4 |
| kayma taşı | 77 | 25 |
| kayma iş (oturma, çömelme, sahne betiği; hedef dışı) | 224 | 196 |
| havada | 66 | 61 |
| gömük | 94 | 19 |

Kalanların kökü:
- **Kuşatma bölümleri (26, 26o, 37o, 31o, 29o, 32o, 33o):** havada satırlarının çoğu (26/26o/37o 32 kişi, ortanca 6,7 cm):
  moloz, barikat, sur basamakları, görünen ama çarpışmasız ağlar ve kenarlar. Rampada koşan askerlerde yürü kayması.
- **Çok düşük kare hızı:** 31o bu makinede 2–5 kare/sn koşuyor (takılma karesi ölçülenden fazla); bir yürüyüş
  sütununda aynı "1,05 m" satırı her askerde (kök kare başına 0,5 m gidiyor). Oyun hızında görülmez; tablo yine de sayar.
- **Taşıyıcılar (20, 20o, 26 başı):** yükle yürüyüp duran figüranlarda 2–6 kişi.

## Görsel kapı
Videolar [`video/`](video/) (önce_*, sonra_*, 30 kare/sn), şeritler [`kare/`](kare/) (12 ardışık kare, üçte bir; sol
ayağa yakın kamera + temas işareti, sağ oyun kamerası). Taban puanları: [`puan_once.md`](puan_once.md);
turlar: [`puan_tur1.md`](puan_tur1.md), [`puan_tur2.md`](puan_tur2.md), [`puan_tur3.md`](puan_tur3.md),
[`puan_tur4.md`](puan_tur4.md). Her turda iki YENİ inceleyici, kör (nötr ad, karışık sıra; tur 1'de 9 taban şeridi
karışık).

Durum başına (a kayma / b basma / c doğallık), iki inceleyicinin ortalaması:

| durum | taban | tur 4 (son) |
|---|---|---|
| kalkış / duruş | 6,0 / 7,2 / 5,8 | 7,1 / 8,2 / 7,2 |
| dönüş | 6,0 / 7,7 / 4,7 | 5,5 / 8,0 / 5,8 |
| yavaş yaklaşma | 3,2 / 7,2 / 3,0 | 7,7 / 8,2 / 7,2 |
| konuşarak yürüme | 5,3 / 7,0 / 5,3 | 7,5 / 8,2 / 7,3 |
| taşıyarak yürüme | 5,3 / 7,0 / 5,2 | 7,5 / 8,2 / 7,3 |
| eğim | 3,8 / 5,8 / 5,4* | 6,2 / 6,3 / 7,0 |
| merdiven | 4,3 / 5,1 / 4,9* | 5,5 / 5,5 / 5,7 |
| engebe | 4,3 / 5,8 / 5,6* | 7,2 / 7,2 / 7,2 |
(* taban eğim/merdiven/engebe: ilk çekim (A, B) ve ikinci çekim (tur 1 kör karışık) puanlarının ortalaması. Tablo
`puan_*.md`'lerden hesaplandı.)

**Hâlâ kötü (≥ 8 olmayan):**
- **Merdiven (5–6):** inceleyiciler basan ayağın basamak kenarında/üstünde, işaretin alt basamakta durduğunu görüyor;
  yan ve alçak kamera da basamak kenarını yanıltıcı gösteriyor. Kenar mantığı (üç ışın, ayak tek basamağa) var ama
  ayağın model üzerindeki boyu (bilek–burun ~ 20 cm) burun ışınından (14 cm) uzun olabilir; çözülmedi.
- **Eğim (5–7):** 56'da işaretler yokuşta tabanın altında/gerisinde görünüyor (taban eğime 24°'ye dek dönüyor; 15°'lik
  yokuşta ayak burnu/topuğu yine de birkaç cm açık), 77–80'de yokuş aşağı küçük kayma.
- **Dönüşün başı (5–6):** ilk dönüş adımında 34. karede küçük kayma ve dizlerin birbirine yaklaşması (dönüşte basan
  ayak dünyada sabit, kalça döner; kutup animasyondan).
- **Fatih "c" (5–7):** yeniden üretilen Fatih'in yürüyüş animasyonu 15–20° öne eğik (kalça 5–10°, omurga 6–7°), baş
  adımda 10 cm iniyor, kaftan açılıp iç astarı (turuncu parçalar) görünüyor: ayak işi değil, animasyon/kumaş; kapsam
  dışı (sahibine not: Fatih'in walk/run'ı yeniden üretilmeli ya da kök hareketsiz dışa aktarılmalı).

## Testler
| test | sonuç |
|---|---|
| Ayrıştırma (398 betik) | **PASS** |
| Hedefli ×2 (1, 3, 8y, 9, 10a, 12, 12b, 13, 17, 20, 23, 24, 26, 31o, 43o; `tests/_ayak34/hedefli.sh TEKRAR=2`) | **30/30 ok**: AUTOTEST PASS, VISAUDIT 0, KAVRAMAAUDIT 0, SCRIPT ERROR 0 |
| GDERI=0 ×1 (1, 13, 26) | **3/3 ok** (giydirilen model 0, eski bebek yolu) |
| Tam paket (`tests/run_tests.sh`, 4 parça) | 4 parça, toplam 459 AUTOTEST PASS (115+115+115+114); TIMEOUT, SCRIPT ERROR, VISAUDIT, KAVRAMAAUDIT, WALKTHRU, YUKLEMEAUDIT_KESIN, HELDAUDIT, AUTOTEST FAIL hepsi 0. Menü dönüşü 2/2 PASS (chapter26, chapter20o). Her parçadaki `fail=1` tabandan gelen `check_keys` hatası (`EKSIK DSHOT_GECIKME`, aşağıya bkz.). Parça 0 menü dönüşünden sonra arka plan süre sınırında (2 sa) kesildi; geri kalan son denetimler parça 1–3'te PASS. |

**Tabandan gelen `check_keys` hatası:** `tests/check_keys.py`, `scripts/ui/hud.gd:2805`'teki ortam değişkeni adını
(`DSHOT_GECIKME`) metin anahtarı sanıp `EKSIK` basıyor; her parçanın ön denetiminde `fail=1` buradan. Taban kodunda
(`wip/aa27fix`, `once` kopyası) da aynı (rc=1); `hud.gd`'nin o satırı başka işin, bu görevde dokunulmadı.

## Oyun içi sokak figüranları (8y, 13, 26)
`tests/_ayak34/sokak_video.sh` (bölüm gerçek akışında açılır, GDeri'li figüran izlenir; yakın alçak kamera + temas
işareti | oyun kamerası). Videolar `video/{once,sonra}_sokak_{8y,13,26}.mp4`, şeritler `kare/serit_*_sokak_*_1.jpg`.
Bu makinede yazılımsal GL ile kare başına birkaç saniye sürdüğü için her bölümde bir kişi, 1,6–4 sn.

| bölüm | izlenen | önce (AYAKKAYMA satırı) | sonra |
|---|---|---|---|
| 8y | Niko (duruyor) | 0; temas işareti bilekte gidip geliyor | 0; iki taban yerde, işaret sabit |
| 13 | keşiş (taşıyarak yürüyor) | **2** (keşiş taşı 1,0 m/sn; duran mızrakçı 0,79 m/sn) | **0**; adımlar ve basış görünür |
| 26 | mızrakçı (kuşatma kalabalığında koşuyor) | 0 | 0 |

## Başarım
Ekransız, hikâye kipinde 45 sn, `--max-fps 30`, makine boşken (`tests/_ayak34/basarim.sh`; `--ayak-olc` betik süresi
ortalaması yükleme dahil, `AYAK34PERF`). Günlükler [`basarim/`](basarim/).

| bölüm | betik ms/kare önce | sonra | GAyak + IK µs/kare | GAyak'lı kişi/kare | ışın/kare |
|---|---|---|---|---|---|
| 10a | 13,15 | 12,18 | 255 | 1,92 | 0,49 |
| 13 | 10,10 | 10,66 | 168 | 1,00 | 0,31 |

Kişi başına ~0,13–0,17 ms (iki bacak IK'sı + kilit + hedef). Işın yalnız ≤ 25 m ve görünende; kalabalık sahnede
(26) yakındaki yürüyenler her karede güncellendiği için maliyet kişi sayısıyla artar (ölçülmedi).

## Kapsam notları
- **Atlar, hayvanlar:** dokunulmadı.
- **Kalabalık katmanları:** Crowd/PoseCrew yer değiştirmeyen MultiMesh; NightArmy oynanış alanı dışında 4 karelik koşu.
- **GDERI=0 (eski bebekler):** GAyak çalışmaz (GDeri yok); yol tabanınkiyle aynı.
- `scripts/npc/g_ayak.gd` YENİ dosya (görev listesinde yoktu; ayak işinin kendisi, g_deri.gd'nin büyümesini ve öbür
  işlerle çakışmayı önlemek için ayrı).
- İçe aktarma: bu makinede tam `--import` bellek yetmediği için sesler hariç yapıldı (`assets/audio/voice/.gdignore`
  geçici, silindi); `run_tests.sh` başındaki içe aktarma adımı atlanarak (sarmalayıcı) koşuldu.

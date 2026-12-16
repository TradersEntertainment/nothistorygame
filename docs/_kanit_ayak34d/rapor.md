# G34d — yere basma 4. tur: rapor

Dal `wip/ayak34d`, taban `8e61ee542e368280dc861ad862058acb30a654a4`. Fazlar ve ara ölçüler: [`durum.md`](durum.md).
Sahibin sözü: "genel olarak tüm karakterlerde … yere basma fiziği bozuk, karakterler yere basmıyor kayıyor".

## Özet (dürüst)

| Ölçüt | Hedef | Sonuç |
|---|---|---|
| Taşıyarak/konuşarak yürüme, kalkış (ağ tabanından temas kayması) | ≤ 2 cm | **Büyük ölçüde tuttu.** Taban → sonra en büyük: taşıma Nihat2 107 → 3,3, Fatih 121 → 1,8, asker 107 → 3,9; konuşma 42–74 → 1,3–2,9; kalkış 45–93 → 1,5–3,0 cm. Ortanca 0,2–1,2 cm ([`olcu/taban_kayma_taban.md`](olcu/taban_kayma_taban.md), [`olcu/taban_kayma_A1.md`](olcu/taban_kayma_A1.md)) |
| Sabit hız 1,0–2,2 m/sn, 4 model | ≤ 2 cm | **Tuttu:** en büyük ≤ 1,6 cm (taban p90 35–106 cm). 2,4 m/sn (koşu) Nihat2/asker ortanca 1,7–2,4 cm, en büyük 3,7–4,1 (taban 15–17): sınırda |
| Çocuk | ≤ 2 cm | **Ölçülemedi**: ölçü aracının derilenmiş taban noktaları biz_cocuk'ta altı karenin beşinde 2–10 m yukarıda çıkıyor (araç sınırı). biz_kadin2'nin elbisesinde ayak ağı seçilemiyor (G34c'de de) |
| Merdiven inişi (Nihat2, Fatih, asker) | burun sürtmez, basılı ayak basamakta | İniş Nihat2 46,9 → 1,4, Fatih 25,5 → 1,6, asker 36,0 → 12,6 (tek temas; p90 1,6) cm. Basılı tabanın basamağa girdiği kare 53/244/18 → 1/0/0; salınan tabanın girdiği kare asker 13 → 10, Fatih 13 → 3 ([`olcu/merdiven_olcu.md`](olcu/merdiven_olcu.md)) |
| Yürürken dönüş sonu | basılı ayak kaymaz | 13–87 cm → 3,5–6,4 cm (ayak parmak kökü üstünde, topuk kalkık döner; en çok 34° bacak burulması) |
| Yerinde dönüşte ayak arası | ≥ 10 cm | G34c ölçüsünde yan en az ≥ 9,8 cm (merdiven Fatih 7,1: dar10 8 kare, taban 6) |
| Fatih (yokuş, merdiven, dönüş) | dik, inceleyici "çömelik" demez | **TUTMADI.** Ölçüde dik (gövde eğikliği −0,5°, Nihat2 −6,4°; diz bükümü Nihat2 aralığında, leğen inmiyor) ama iki inceleyici de "çömelik, geniş dizli, emekler gibi" (c 2–4) diyor, taban ile AYNI puan |
| KESIN | hedefli ×2 ve paket temiz | **Açılmadı** (`KAYMA_KESIN = false`): sonra hâlâ hedefli bölümlerde satır var (26: 54) |
| AYAKKAYMA 62 koşu (aynı ağ tabanı denetimi, taban|sonra aynı anda) | | KESIN'de sayılan **415 → 181** ([`tarama/ozet_once_sonra.md`](tarama/ozet_once_sonra.md)) |
| Başarım 26 (GAyak + IK) | taban35 + %10'a yaklaş; gerilemesin | Bu tabana göre gerilemedi: taban 5930–6362 µs, sonra 6314 µs (ilk sürüm 7279'du); betik 74 → 69 ms ([`basarim/`](basarim/)). taban35 ile ölçülmedi |
| Görsel kapı (iki kör inceleyici) | her şerit ≥ 7 | **TUTMADI: 10/27.** Ortalama 6,51 → 6,66; yalnız ayak (a) 6,13 → 6,56. Taşıma +1,2–1,3, Nihat2 kalkış +1,3 ([`kor/puan_tablo.md`](kor/puan_tablo.md)) |
| check_keys | `sorun: 0` | `anahtar: 7009 sorun: 0` |
| `tests/_karakter/ayak_kayma` (bilekle) | hata 0 | hata=0 |
| Tam paket (parçalı, 8 parça) | fail 0 | **AUTOTEST FAIL/TIMEOUT 0, SCRIPT ERROR 0** (509 PASS satırı), menüye dönüş 2/2, parse PASS, KLIPDONGU hata 0 (158 model), ELESYA 0, ayak_kayma 0. Parçalar `fail=1`: hepsi TABANDA DA çıkan ya da yük (6 paralel) sınıfları — aşağıda |
| GDERI=0 ×1 (1, 13, 26) | | 3/3 PASS, satır 0 |

## Kökler ve ne değişti

Ölçü G34c'nin bilek ölçüsü yerine **modelin ağ tabanından** (`tests/_ayak34d/taban_kayma.gd`: derilenmiş 19 taban noktası; bir
nokta zeminin 1,5 cm içindeyken aldığı yatay yol, temas başına en uzunu). Bilek ölçüsü G34c'de "kayma yok" diyordu; ağ tabanı
taban kodda düz yolda bile 35–106 cm gösterdi. Kökler (kare izi `TABAN34D_IZ=1`):

1. **Salınımda parmak ucu yerde (asıl kök).** Salınan ayak 60–70° burun aşağı; bilek animasyonun yüksekliğinde olduğundan parmak
   ucu bütün salınımda zeminin 0,5–2,5 cm üstünde (taşırken 2,7 cm içinde) 50–100 cm ileri gidiyordu. İnceleyicinin "işaret yerde,
   ayak ileride" gördüğü bu. → `SAL_PAY`: tabanın (topuk, parmak kökü, parmak ucu, ağdan) en alçak noktası salınımda zeminden
   en az 3,5 cm yukarıda; ilerleme klibin basma maskesinden (`GDeri._sal_ilerle`), başında ve sonunda söner.
2. **Bilekte kilit.** Topuk kalkarken bilek yerinde kalıyor, parmak ucu zemine giriyor; kilit parmak hâlâ yerdeyken bırakılıp
   kalan fark ilk karede hızla sönüyor, parmağı 4–5 cm sürüyordu. → **Dayanaklı kilit** (`_dayanak`): basılı ayak yerdeki
   noktası (topuk → parmak kökü → uç) çevresinde yuvarlanır; kilit animasyonun tabanı 2 cm kalkınca bırakılır; fark taban
   kalkarken söner.
3. **Katman 2'de parmak kemiği dinlenmede** (`_yazilan`): taşırken düz parmak burun aşağı ayakta 4–6 cm zemine giriyordu. → bacak
   animasyondan iken parmak animasyonun (`_parmak34_mi`).
4. **Duran ayak eğik** (boşta klibinin gevşek ayağı): parmak 6 cm zeminde. → `_duzle`: ökçe–parmak kökü çizgisi zemine paralel,
   dayanak çevresinde düzelir (uzak/seyrek kişide de, önbellekli).
5. **Yürürken dönüş sonu.** Animasyonun basılı ayağı gövdeyle bir basışta 50–70° dönüyor; KOP aşılınca öbür ayak havadayken
   bırakılıp `_iki_havada` her karede yeniden bastırıyordu: ayak yerde süpürüyordu. → öbür ayak havadayken KOP yok; basılı ayağın
   yönü kilitte kalır, bacak en çok 34° burulur, fazlası parmak üstünde topuk 17° kalkık döner; fark salınımda söner.
6. **Merdiven inişi.** Salınan ayağın zemini aşağı basamağa inerken uç/topuk üst basamaktan geçiyordu. → yakın kişide topuk ve
   ucun altındaki gerçek zemin ayrıca sorulur, salınım başında en az 3 cm pay; inişe kalkışta erime çekilen ayak da kalkar.
7. **Denetim.** AYAKKAYMA bilekle ölçüyordu; dayanaklı kilitte bilek yuvarlanırken kalkıp ilerlediği için yanlış "havada/kayma"
   veriyordu. → `ayak_denet.gd` ağ tabanından (`GAyak.taban_dunya`), kayma = yere değen taban noktalarının en yavaşının hızı;
   `AYAKKAYMA_BILEK=1` eski ölçü. Taramada taban kopyasına yalnız bu ölçü aracı eklendi (iki sürüm aynı araçla).

Birleşmenin açık soruları: `_govde_duzelt` (bebeğin yordamsal salınımı) ile `klip_duzelt` SALINIM_K (klibin kalça inişi) farklı
şeyleri düzeltiyor; `_dongu_duzelt` kök kaymasını klipte, `_hip_sabitle` kalan ortalama farkı çıkarıyor: üst üste binme yok.
`_kosu_mu`, KLIPDONGU, W19 K1 kol/katman satırlarına dokunulmadı (değişen yalnız GAyak, denetim ve GDeri'nin G34 bacak satırları).
Bayrak `GAYAK_PIVOT0`: G34d taban modelini kapatır (eski bilek kilidi).

## Görsel kapı
27 deney şeridi × taban/sonra (kalkış ve duruş ayrı; konuşarak, taşıyarak, merdiven çıkış/iniş, yerinde ve yürürken dönüş,
yokuş × Nihat2/Fatih/asker), iki bağımsız kör inceleyici (nötr ad, ayrı karışık sıra; anahtarlar `kor/anahtar_*.json`, puanlar
`kor/puan_*.txt`). Şeritler [`kare/`](kare/), videolar [`video/`](video/) (seçme). Sonuç [`kor/puan_tablo.md`](kor/puan_tablo.md):
**10/27 şerit ≥ 7 (TUTMADI)**. Kalan kökler (inceleyicilerin ortak bulguları):
- **Fatih duruşu (c 2–4)**: geniş dizli, alçak, "emekler gibi" — merdiven, kalkış/duruş, konuşma, yürürken dönüş. Taban ile
  aynı; ölçüde gövde dik ve diz bükümü Nihat2 aralığında. Kök büyük olasılıkla modelin/klibin kendisi (dizler dışa, kısa boyun,
  kaftanın çan biçimi oyun kamerasında); bu turda düzeltilmedi.
- **Merdiven çıkışı (Nihat2, asker a 5–6)**: işaret basamakta kalırken ayak üstünde "asılı" ya da bir basamak ötede (taban ile
  aynı puan; işaret aracı tabanın en alçak noktası 2,5 cm'nin içindeyken duruyor, basamak kenarında ölçü belirsiz).
- **Konuşarak/taşıyarak işaret geride (a 4–6)**: taşımada belirgin düzeldi (+1,2–1,3) ama inceleyiciler hâlâ birkaç karede işaretin
  ayağın gerisinde kaldığını yazıyor (işaret taban ortasına konuyor; ayak dayanakta yuvarlanınca orta ilerliyor).
- Yürürken dönüş sonunda bacaklar açık/çapraz (Nihat2 −1,0, Fatih −0,67): topuk kalkık dönüşün son karesi.
Oyun içi şeritler (8y, 13, 26 kalabalık/rampa, 43o Fatih): koşulamadı — 13'te sokak aracı kare yazmadı (kare=0), ilk denemede
bellek yetmedi; süre nedeniyle bırakıldı.

## Testler
`check_keys` sorun 0; GDERI=0 ×1 3/3. Tam paket (`SHARDS=8`, `MAXFPS=20`, son kod kopyasından, 6 parça aynı anda; günlük
süzmesi [`paket/`](paket/)): AUTOTEST FAIL/TIMEOUT ve SCRIPT ERROR hiçbir parçada yok. Parçaları düşüren satırlar:
- `KAVRAMAAUDIT esya=cimdik kisi=fatih` (13; 0, 1, 3, 5, 7. parça): **taban kopyasında da çıkıyor** (`--chapter=12 --autotest=next`
  tabanda avuç 0,439, sonrada 0,337); el-kol alanı.
- `VISAUDIT float … SPK_NAPOLEON` (17, 0. parça): **tabanda da çıkıyor** (aynı koşu).
- `GORUNMEZSINIR` 30o (6, 7. parça): **tabanda da çıkıyor** (`--chapter=30o --autotest=sprint/stonehit`).
- `KAVRAMAAUDIT esya=spear kisi=azap2 is=crouch` (2, 4, 5. parça; bacak bebekten, GAyak kapalı): tek başına 31o late taban ve
  sonrada temiz (yük altında oynak).
- `YUKLEMEAUDIT_KESIN` (yükleme süresi) ve `STREETCHECK` (kare süresi oranı): 6 parça aynı anda koşarken makine yükü.
KESIN kapalı olduğu için ayrı "hedefli ×2" koşulmadı; hedefli bölümlerin hepsi tam pakette ve taramada PASS.

## Yöntem notları
- İçe aktarma bellekten iki kez öldü; geçici `.gdignore` ile parçalı (ses, kadro/seri/ev3), hepsi silindi, kaydedilmedi; kaftan
  dokusu geri alındı.
- Karşılaştırma kopyaları `tests/_ayak34d/kopya.sh` (scripts/ commit'ten, ölçü araçları çalışma ağacından, tar ile).
- Bilekle yapılan ilk tarama denetim ağ tabanına geçince durduruldu; geçerli tarama ikisi de ağ tabanıyla.

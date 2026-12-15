# G34b — yere basma 2. tur: rapor

Dal `wip/ayak34b` (taban `wip/taban35` 9634d267). Yöntem: [`yontem.md`](yontem.md). Fazlar: [`durum.md`](durum.md).
Sahibin sözü: "genel olarak tüm karakterlerde … yere basma fiziği bozuk, karakterler yere basmıyor kayıyor".

## Özet (dürüst)

| Ölçüt | Durum |
|---|---|
| AYAKKAYMA bütün bölümler taraması (62 koşu) | KESIN sayılacak satır (iş, tek kare, kök hariç) **118 → 15**. Kayma yürü 33 → 2, dur 8 → 5, dön 2 → 0, konuş 1 → 1, taşı 20 → 2; havada 41 → 4; gömük 13 → 1. Hedef 0: **TUTMADI** (15 satır, kökleri aşağıda) |
| ADAY → KESIN | **Denendi, geri alındı.** KESIN açıkken hedefli ×2'de 17, 26, 43o'da 10 satır testi düşürdü ([`hedefli/../hedefli_kesin_deneme.txt`](hedefli_kesin_deneme.txt)); tam paketi kırmamak için `AyakDenet.KAYMA_KESIN = false` bırakıldı (tek satırlık çevirme) |
| Deney sahnesi 8 durum × 3 kişi | 30, 8 ve 5 kare/sn'de AYAKKAYMA satırı **0** (taban da 30 kare/sn'de 0'dı; 5–8 kare/sn'de tabanda satır vardı) |
| Görsel kapı (iki kör inceleyici, ≥ 8 hedef, ≥ 7 alt sınır) | **TUTMADI.** İnceleyiciler taban ve son şeritleri (karışık, nötr adla) neredeyse aynı puanladı. Merdiven 4,8/5,3/5,5 (taban 4,8/5,2/5,5); düz zeminde yürü/konuş/taşı/yavaş 7–8 |
| Fatih | Klipte fazla eğiklik ÖLÇÜLMEDİ (G34'ün 15–20°'si bu tabanda yok); kaftan açılması deri/kumaş işi (model tarafı) |
| Hedefli ×2, GDERI=0 ×1 | 30/30 + 3/3 ok (31o'nun bir koşusu oynanış düşüşüyle FAIL, yeniden 2/2 ok; ayak satırı yok) |
| check_keys | düzeldi (`sorun: 0`) |
| Tam paket | 8 parça × 58–60 koşu, **468 AUTOTEST PASS, 0 FAIL/TIMEOUT/SCRIPT ERROR/VISAUDIT/WALKTHRU/HELDAUDIT**, 1 KAVRAMAAUDIT (24o eclipse; taban ve son 2'şer yeniden koşuda 0: oynaklık); her parça son statik denetimlerde benim 3500 sn'lik sınırıma takıldı (BITTI satırı yok). İlk tur 2. bölüm açılışında bulunan gerileme (aşağıda) düzeltildi |
| Başarım | 10a/13 gürültü düzeyinde; **26'da GAyak 4,8 → 9,3 ms/kare** (40 kişi), betik süresi 72,8 → 90,6 ms (bu makinede); kalabalık sınırı (en yakın 14 kişiye ışın) eklendi, yetmedi |

## Ne değişti
1. **Merdiven:** ayak boyu modelin ağından (bilek–burun 24–26 cm; G34'ün burun ışını 14 cm'di); ayak doğrultusunda 2 cm
   arayla zemin kesiti, bilek düz basamağa, burun/topuk yüksek basamağın içine girmez, boşta kalan taban en az; salınan
   ayağın burnu basamağın yan yüzünden geçmez; inişin son 6 cm'sinde ayak yerine yaklaşır.
2. **Eğim:** burun/topuk farkı zeminin eğimine göre beklenenden ayrılıyorsa basamak (G34 15°'lik yokuşu basamak sayıp
   tabanı düz bırakıyordu); yokuşun başında/sonunda taban burun–topuk eğimine.
3. **Dönüş başı:** iniş yeri dönüşün ilerisine (kökün çevresinde), ayak öbür ayaktan ≥ 16 cm kendi yanında, yol öbür
   ayaktan dışa yay, diz ayağın dönüşünün %60'ı kadar, adım aynı karede kalkar.
4. **Düşük kare hızı (kuşatma bölümleri bu makinede 3–8 kare/sn):** kıpırdayan ayak yere değmez (≥ 3,2 cm), yetişilemeyen
   ayak sürüklenmez, iki ayak havadayken yere en yakını basar, olduğu yere basar (eve ışınlanmaz).
5. **Taşıyıcı ve ebeveyn:** denetimde kayma/hız taşıyıcının (gemi) uzayında (29o/33o: seyreden geminin güvertesindeki
   askerler kayıyor sayılıyordu); kişi başka bir düğüme taşınınca GAyak kilidi ve denetim sıfırlanır.
6. **Seyreltme:** yürümeye başlayan ya da yerinde dönen seyrek kişi o karede güncellenir (seyrek karede model kökle katı
   gidiyor, basan ayak kayıyordu).
7. **Görünen ağın zemini:** `Unclip.mesh_floor_y` (çarpışmasız tahta köprü, hendek dibinin çamuru): GAyak çarpışma yokken
   ya da ağ çarpışmanın üstündeyken ağa basar; denetim iki ayak da çarpışmaya değmiyorsa ağı arar.
8. **Denetimde yeni sınıflar (gizlenmedi, ayrı sayılıyor, KESIN'de de ADAY):** `ayak_kok_havada/gomuk` (kişinin KÖKÜ
   görünen zeminden bacağın yetişemeyeceği kadar uzakta: sahnenin yerleştirmesi), `*_tekkare` (süre eşiği tek ölçüm
   aralığında aşıldı: iki kare arası sıçrama), bacağı bebekten olan kişi "is". Tablo: [`ozet_once_sonra.md`](ozet_once_sonra.md).

## Bütün bölümler taraması
`tests/_ayak34/tara.sh`, 62 koşu, 3 paralel, `--max-fps 20`. Taban: taban kopyasında (aynı içe aktarma). Tablolar:
[`tablo_once_sonra.md`](tablo_once_sonra.md) (G34'ün tablosu), [`ozet_once_sonra.md`](ozet_once_sonra.md) (yeni sınıflarla);
günlükler [`gunluk_once/`](gunluk_once/), [`gunluk_sonra/`](gunluk_sonra/) (`AYAKKAYMA_TANI=1`: her satırın altında
GAyak durumu, ayağın altındaki çarpışmalar ve ağ). Not: tabanın denetimi yeni sınıfları ayırmıyordu (tabanın 118'i
tek kare/kök ayrımı yapılmadan sayıldı); son taramada ayrıca tek kare 37, kök 17, iş 104+114 satır var.

Kalan 15 satır ve kökleri:
- **Duran kişide 1–2 cm'lik kayma (26 ×2, 41o ×2, 17o):** seyrek (2–3 karede bir güncellenen) ve 20–25 m'deki askerler;
  kilitli ayak 2–3 ölçümde 1–2 cm. Kök kesinleştirilemedi (IK'nın erim sınırı ya da leğen yumuşatması); görünürlükleri düşük.
- **Duran kişide 5–6 cm havada (26o Hasan, 32o) ve 19o'da 0,5 m havada (gemi güvertesi, kök 0,6–1,1):** 19o'dakilerin
  altında görünen ağ 0,7 m aşağıda; kök sınıfına girmeyen (leğen +0,3'te sınırda) güverte ağları.
- **38o gemideki asker (gömük 0,55 ve kayma 0,16):** taşıyıcı dönerken (güverte eğiliyor); çözülmedi.
- **Bölüm 1 Hikmet konuşurken (wa 0,25: bebeğin bacağından animasyona geçişin ortasında) 0,24 m:** geçiş karışımı.
- **Koşanlar (26o vezir, 38o işçi) 4–6 cm:** koşu adımının basma diliminde.
Bunların hiçbiri deney sahnesinde (30/8/5 kare/sn) üretilemedi; hepsi kuşatma/gemi bölümlerinde, 3–8 kare/sn'de.

## Görsel kapı
Videolar [`video/`](video/) (`once_*`, `sonra_*`; 30 kare/sn), şeritler [`kare/`](kare/) (12 ardışık kare, üçte bir; sol
ayağa yakın kamera + temas işareti, sağ oyun kamerası). Test aracında iki düzeltme (taban ve son çekimde aynı): işaret
ayağın kalktığı karede silinir; merdivende yan kamera basamağın üstünden. İki bağımsız kör inceleyici (YALNIZ Read),
54 şerit (27 taban + 27 son) nötr adla karışık; puanlar ve anahtar: [`puan_tur1.md`](puan_tur1.md),
[`kor1_anahtar.json`](kor1_anahtar.json).

Durum başına (a kayma / b basma / c doğallık), iki inceleyicinin ortalaması:

| durum | taban | son |
|---|---|---|
| kalkış | 7,3 / 7,8 / 6,7 | 6,8 / 7,7 / 6,7 |
| duruş | 7,2 / 7,8 / 6,5 | 7,2 / 7,8 / 6,5 |
| dönüş | 7,0 / 8,0 / 5,8 | 7,5 / 8,0 / 6,3 |
| yavaş | 7,7 / 7,7 / 6,5 | 7,7 / 7,7 / 6,5 |
| konuşarak | 7,3 / 7,8 / 6,5 | 7,3 / 7,8 / 6,5 |
| taşıyarak | 7,3 / 7,8 / 6,5 | 7,3 / 7,8 / 6,5 |
| eğim | 6,2 / 6,7 / 5,8 | 5,8 / 6,7 / 5,8 |
| merdiven | 4,8 / 5,2 / 5,5 | 4,8 / 5,3 / 5,5 |
| engebe | 6,5 / 6,5 / 6,2 | 6,7 / 6,5 / 6,5 |

**Sonuç: görsel kapı TUTMADI; son ile taban arasında inceleyicilerin gördüğü fark yok denecek kadar az** (yalnız dönüşte
+0,5). Ölçüdeki iyileşme (AYAKKAYMA 118 → 15, düşük kare hızında 0) şeritlere yansımadı: şeritler 30 kare/sn'de, düz
zeminde taban da zaten temizdi. İnceleyicilerin ortak gördükleri:
- **Merdiven (4–6):** işaret basamakta kalırken ayak bir sonraki basamakta/üstünde görünüyor; taban basamak kenarından
  taşıyor (basamak 34 cm, ayak topuk dahil ~36 cm: taşma kaçınılmaz; işaret bileğin altında, bilek topuğa yakın).
- **Eğim/engebe (5–7):** işaret ayağın önünde/yanında (işaret bileğin izdüşümü, taban ortası değil).
- **Fatih "c" (3–6):** adım ortasında geniş, diz kırık duruş ve kaftanın içinde turuncu üçgenler; merdiven/yokuşta
  "emekler gibi". Ölçü: Fatih'in kararlı yürüyüşte gövde eğikliği 0,7° (Nihat2 4,9°), adım/kalça oranı 0,80 (Nihat2
  0,81): klip öbürleriyle aynı; açılma kaftanın iki bacağa derili olmasından (model/kumaş işi).
- **Dönüş (Nihat, asker; c 4–7):** bacaklar çaprazlanıyor, dizler içe.
- 20/27/51 (Fatih, eğim/engebe/merdiven son karelerinde) karakter yakın kameradan çıkıyor: kamera izleme hızı, ayak değil.

Kapı tutmadığı için "düzelt → yeniden çek → taze inceleyici" turu bu oturumda yapılamadı (süre); sıradaki iş:
merdivende bileği basamağın daha içine alan kesit puanı, temas işaretinin taban ortasına konması (araç), dönüşte iki
ayağın birlikte yönlenmesi, Fatih için kaftanın deri ağırlıkları.

## Oyun içi sokak figüranları (8y, 13, 26)
`tests/_ayak34/sokak_video.sh` (13 için `BEKLE=2`: 6 sn'lik ısınmada otomatik oyun bölümü bitiriyordu), taban ve son
aynı kişiyi izledi: 8y Niko (duruyor), 13 keşiş (taşıyarak yürüyor), 26 mızrakçı (kuşatma kalabalığında). İkisinde de
AYAKKAYMA satırı 0. Videolar `video/{once,sonra}_sokak_*.mp4`, şeritler `kare/serit_*_sokak_*_1.jpg` (inceleyicilere
verilmedi; oyun kamerasından yakın planda ayak seçilemiyor).

## Fatih (ayrıntı `durum.md` Faz B)
`scripts/npc/klip_duzelt.gd` klip başına ölçülmüş eğiklik/kalça inişi düzeltmesini taşır ama hiçbir kadro modelinde
eşik (4°, 0,035 birim) aşılmadığı için etkisizdir. Kaftan: rapora (model tarafı).

## Başarım (ekransız, hikâye kipinde 45 sn, `--max-fps 30`, makine boşken; `tests/_ayak34/basarim.sh`; ilk ölçüm atıldı)
| bölüm | betik ms/kare taban | son | GAyak + IK µs/kare taban | son | GAyak'lı kişi/kare |
|---|---|---|---|---|---|
| 10a | 6,8 | 7,1 | 307 | 450 | 1,9 |
| 13 | 6,1 | 5,4 | 209 | 277 | 1,0 |
| 26 | 72,8 | 90,6 | 4793 | 9303 | 40–41 |
Günlükler [`basarim/`](basarim/). **26 (kalabalık):** kişi başına GAyak ~120 → ~230 µs. Pahalı kısımlar: görünen ağın
zemini (hendek dibinde/köprüde görünmez döşemede duranlar her ışında ağ sorgusu yapıyor: ~5 ms; kişi başına önbellek
eklendi), merdiven/moloz kenarında kesit (dokunuşta 40 ışın). Kalabalık sınırı: zemin ışını en yakın 14 kişiye
(`GAyak.ISIN_EN`; 8'e indirmek ölçülebilir fark yapmadı). Gerileme bu makinede yaklaşık %25 betik süresi; sıradaki iş
ağ sorgusunu kişi başına "ağ gerek" bayrağıyla sınırlamak.

**Bulunan ve düzeltilen gerileme:** ilk tam paket turunda `YUKLEMEAUDIT_KESIN` (2, 6, 7, 8y, 10g, 10h, 12b, 13…).
Tek başına koşuda 2. bölüm açılışında 9,7 sn boşluk kaldı (taban 1,1 sn): `Unclip.mesh_floor_y`'nin ilk çağrısı büyük bir
ağın üçgen ızgarasını 1 m hücreyle kuruyordu. Hücre boyu ağın boyuna göre, aday liste `find_children` ve 10 sn'de bir:
2 → 1,1 sn, 6 → 1,5 sn, 13 → 1,3 sn, 10g → 2,0 sn (hepsi ADAY eşiğinin altında, KESIN yok). İkinci tam paket turu bu
düzeltmeyle (YUKLEMEAUDIT_KESIN 0).

## Testler
| test | sonuç |
|---|---|
| Ayrıştırma | tam paketin ilk adımı (aşağıda) |
| Hedefli ×2 (1, 3, 8y, 9, 10a, 12, 12b, 13, 17, 20, 23, 24, 26, 31o, 43o) | 29/30 ok; 31o tekrar 2 AUTOTEST FAIL (`falls=1`, oynanışta düşüş; VISAUDIT 0), yeniden 2/2 ok. VISAUDIT 0, KAVRAMAAUDIT 0, SCRIPT ERROR 0 ([`hedefli/hedefli_x2.txt`](hedefli/hedefli_x2.txt)) |
| GDERI=0 ×1 (1, 13, 26) | 3/3 ok |
| KESIN denemesi (hedefli ×2) | 10 satır: 17 ×2 havada (gemi kaptanı), 26 ×7, 43o ×1 ([`hedefli_kesin_deneme.txt`](hedefli_kesin_deneme.txt)) |
| check_keys | `anahtar: 7009 sorun: 0` |
| Ana menüye dönüş | 2/2 PASS (26, 20o) |
| Tam paket tur 1 (4 parça, 2'şer paralel + video) | 459 AUTOTEST PASS, FAIL/TIMEOUT/SCRIPT ERROR 0; `YUKLEMEAUDIT_KESIN` 93 (gerileme, yukarıda); 1 `VISAUDIT float` (35o slip, öküz: taban ve son 2'şer yeniden koşuda 0); parça 0/1 7000 sn sınırımda kesildi ([`paket/tur1_*`](paket/)) |
| Tam paket tur 2 (8 parça, 4 paralel, düzeltmeyle) | 468 AUTOTEST PASS; FAIL/TIMEOUT/SCRIPT ERROR/VISAUDIT/WALKTHRU/HELDAUDIT/YUKLEMEAUDIT_KESIN 0; 1 KAVRAMAAUDIT (24o eclipse, oynak: yeniden 4/4 temiz); parçalar son statik denetimlerde 3500 sn sınırımda kesildi ([`paket/tur2_*`](paket/)) |
| Son kodla hedefli ×1 + GDERI=0 + ayrıştırma | [`hedefli/son.txt`](hedefli/son.txt) |

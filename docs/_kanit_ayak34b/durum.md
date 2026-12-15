# G34b durum: BİTTİ

Dal `wip/ayak34b` (taban `wip/taban35` 9634d267). G34'ün kanıtları: `docs/_kanit_ayak34/`.

## Faz 0: G34 kanıtları okundu; taban taraması ve taban şeritleri
- G34 rapor/durum/yöntem/tablo/puan_tur4 okundu (kalanlar: merdiven, eğim, dönüş başı, Fatih "c", AYAKKAYMA kalanları,
  kalabalık başarımı, check_keys).
- Taban (9634d267) AYAKKAYMA taraması: `tests/_ayak34/tara.sh`, 62 koşu, 3 paralel; tablo [`tablo_once.md`](tablo_once.md),
  süzülmüş günlükler [`gunluk_once/`](gunluk_once/). Toplam (kişi × tür × durum): kayma yürü 33, dur 8, dön 2, konuş 1,
  taşı 20 (iş 165); havada 41; gömük 13. (15: iki koşuda da 300 sn'de AUTOTEST satırı yok, tabanda da.)
- Taban şeritleri/videoları: taban kopyası (git archive 9634d267 + aynı içe aktarma) üzerinde, test aracının (sahne.gd)
  G34b sürümüyle (işaret aynı karede silinir, merdivende yan kamera basamağın üstünden, ayrıntı `yontem.md`) çekildi:
  `video/once_*`, `kare/serit_once_*`.

## Faz 0: TAMAM

## Faz A: merdiven + eğim + dönüş başı
- **Ayak boyu modelin ağından** (`GAyak.ayak_olcu`: sol ayak/parmak kemiğine > 0,5 ağırlıklı köşeler, bağ pozunda):
  bilek → burun ucu Nihat2 0,132, yeniçeri 0,129, Fatih 0,118 birim (dünyada ≈ 24–26 cm; G34'ün burun ışını 14 cm'di),
  topuk Nihat2 0,050, yeniçeri 0,032 birim.
- **Eğim ≠ basamak:** burun/topuk yüksekliği ortadaki zeminin eğimine göre beklenenden ayrılıyorsa basamak (15°'lik
  yokuşta burun 14 cm önde 3,8 cm yüksek: G34 bunu basamak sayıp tabanı düz bırakıyor, ayağı kaydırıyordu).
- **Merdiven kesiti** (`GAyak._kesit_yer`): ayak doğrultusunda 2 cm arayla zemin kesiti; bilek düz bir basamakta (±2 cm),
  burun ve topuk o basamaktan yüksek hiçbir basamağın içinde değil; boşta kalan taban boyu + kayma en az. Basamak (34 cm)
  ayaktan (bilek–burun 26 + topuk 10 cm) kısa: çıkarken topuk boşlukta, bilek basamağın 2–5 cm içinde.
- **Salınan ayağın burnu** basamağın yan yüzünden geçmez (burun ışını; yükselişte 3 karede, bir karede değil);
  inişin son 6 cm'sinde ayak basacağı yere yatayda yaklaşır.
- **Dönüş başı:** iniş yeri dönüşün ilerisine (kökün çevresinde), ayak kendi yanında ve öbür ayaktan ≥ 16 cm (sağ ayağın
  yeni evi solun eski yerine düşüyordu: ayakkabılar üst üste), yol öbür ayağın yanından geçiyorsa dışa doğru yay, diz
  ayağın dikey eksen dönüşünün %60'ı kadar (`GAyak.diz_yonu`), adım bu karede kalkar.
- Deney sahnesinde (8 durum × Nihat2/Fatih/asker) 30, 8 ve 5 kare/sn'de AYAKKAYMA satırı 0.

## Faz A: TAMAM

## Faz B: Fatih, kalan AYAKKAYMA satırları, check_keys
### Fatih (ölçüldü; `tests/_ayak34b/klip_olc.tscn`, sahne `EGIKOLC=1`)
- Klip ölçüsü (iskelet uzayı, dinlenmeye göre, döngü ortalaması): **walk** omurga (kalça→boyun) eğikliği Fatih +2,7°,
  Nihat2 +2,6°, yeniçeri +2,6°; kalça −7,0° / −7,1° / −7,2° (üçü aynı). **run** üçünde de +36,6–36,7°. Fatih'in yürüme
  klibi öbürlerinden eğik DEĞİL; tek farkı kök hareketi (kalça bir döngüde 1,57 birim ilerliyor; G34'te sabitlendi).
- Oyunda (dünya, kararlı yürüyüş, 1,7–2,5 sn): gövde eğikliği Fatih ort. **0,7°** (0,0–1,5), Nihat2 4,9° (2,7–5,9); baş
  yüksekliği salınımı Fatih **5,7 cm**, Nihat2 14,3 cm. G34'ün "15–20° öne eğik, baş adımda 10 cm iniyor" ölçüsü bu
  tabanda yeniden üretilemedi (kök hareketi düzeltmesinden önceki ölçü olmalı).
- `scripts/npc/klip_duzelt.gd`: klip başına ölçülmüş eğiklik (> 4°) ve kalça inişi (> 0,035 birim) düzeltmesi; Fatih dahil
  hiçbir kadro modelinde eşik aşılmıyor, bu yüzden etkisiz (koruma olarak duruyor, ölçüyü `KLIPDBG=1` basar).
- **Kaftan açılması:** adım boyu/kalça yüksekliği oranı Fatih 0,80, Nihat2 0,81, yeniçeri 0,81 (aynı). Açılma kaftanın
  bacaklara derili olmasından (uzun etek iki bacağa bölünüyor, içteki turuncu astar yüzleri görünüyor): **kumaş/deri
  ağırlığı işi** (model tarafı) gerekiyor; animasyon/ayak işiyle giderilemez. Rapora yazıldı.

### check_keys
`tests/check_keys.py`: `OS.get/has/set/unset_environment("…")` çağrısının ilk argümanı metin anahtarı sayılmaz
(`hud.gd`'nin `DSHOT_GECIKME`'si). Sonuç: `anahtar: 7009 sorun: 0`, rc 0.

### Kalan AYAKKAYMA satırları
Kökler ve yapılanlar `rapor.md`'de (taşıyıcı uzayı, ebeveyn değişimi, seyreltme, düşük kare hızı, görünen ağın zemini,
kök/tek kare/iş ayrımı). Tarama: KESIN sayılacak satır 118 → 15.

## Faz B: TAMAM (hedef 0 tutmadı: 15 satır, kökleri rapor.md'de)

## Faz C: KESIN, tarama, videolar, inceleme, testler, başarım
- KESIN denendi (hedefli ×2'de 10 satır testi düşürdü), `KAYMA_KESIN = false` bırakıldı.
- Son tarama, 24 video + 3 sokak videosu (taban ve son), kör inceleme tur 1 (iki inceleyici): görsel kapı TUTMADI
  (taban ile son arasında fark yok denecek kadar az; merdiven 4–6, Fatih c 3–6).
- Hedefli ×2, GDERI=0 ×1, tam paket (iki tur; ilk turda bulunan açılış gerilemesi düzeltildi), son kodla hedefli ×1:
  temiz. Başarım: 26'da GAyak 4,8 → 9,3 ms/kare (gerileme, raporda).
- Ayrıntı: [`rapor.md`](rapor.md).

## Faz C: TAMAM (görsel kapı ve KESIN tutmadı)

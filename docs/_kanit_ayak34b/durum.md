# G34b durum: SÜRÜYOR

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

# G30 Faz 0 — 13 modelin ölçümü ve git/kal tablosu

Araçlar: `tests/_hayvan30/olcum.gd` (ham GLB: ağaç, kemik zincirleri, animasyon), `HayvanModel.olcum()` (oyunda kullanılan
ölçüm; HAYVANOLC satırı), `tests/_hayvan30/studyo.tscn -- mod=olc` (HAYVANBOY, AYAKKAYMA). Ham çıktı:
`docs/_kanit_hayvan30/olcum_ham.txt`.

## Modelin yapısı (13 model)
- Hepsi 1 birim uzun eksene normalize (katalog). 11'i iskeletli (`Armature/Skeleton3D`, tek derili ağ, tek doku 1024²),
  animasyon `preset_quadruped_walk` (2,6 sn, içinde **3 adım döngüsü**, ~0,87 sn), döngü kipi kapalı (kod sarar).
- Kemik adları `tripo::X` → Godot'da `tripo__X`; zincirler `Root`, `Spine_n`, `Head_n`, `Tail_n`, `0_Left/Right_Limb_n`,
  `1_Left/Right_Limb_n` ve adsız `bone_n` (yele/kulak/püskül). Kök kemiği dönük (öküzde ~115°): iskelet uzayı ağ uzayından
  kaymış; bütün ölçüler CPU derilemesiyle model kökü uzayında yapılır.
- **Gövde ekseni +Z'ye hizalı değil** (ön ve arka toynak çiftinin ortaları farklı x'te): `yaw` sütunu. Model bu açıyla
  döndürülüp iki çift ortası x = z = 0'a gelir (`O["hiza"]`). Bu yapılmadan 35o köprüsünde öküz toynağı kalastan taşıyordu.
- Ön ayarlı yürüyüş tırıs benzeri (çapraz çift birlikte basar); ayak yalnız 4–9 cm kalkar, dört ayağın birden yerde olduğu
  kare yok → **durma pozu = dinlenme (bağ) pozu**, yürüyüşe 0,3 sn karışarak girer, 0,4 sn'de çıkar.
- Basan ayağın gövdeye göre geri hızı adım içinde iki kat değişiyor ve ayak yana salınıyor (adımda 10–30 cm kayma) →
  **ayak kilidi**: (1) yol–zaman tablosu: o an kendi yükseklik aralığında en alçaktaki ayak gövde hızıyla geri gidecek
  biçimde animasyon zamanı gövdenin aldığı yoldan okunur; (2) yanal düzeltme: bacağın üst kemiği ileri eksen çevresinde
  döner, basan ayak düz hatta kalır.

## Ölçüm (model birimi; H çağrı yerindeki etkin cidago)

| Model | iskelet | yaw° | cidago | eyer (oturma) | ön/arka z | kayma (br/sn) | H (m) | ölçek | Kararlı yürüyüş kayması en/ort (cm/adım) | Karar |
|---|---|---|---|---|---|---|---|---|---|---|
| at_sipahi | 62 kemik, 4 bacak | 11,7 | 0,701 | 0,604 | ±0,256 | 0,504 | 1,66 | 2,367 | **1,3 / 0,7** | GİT (Horse) |
| at_sultan | 52, 4 | 6,6 | 0,693 | 0,586 | ±0,253 | 0,413 | 1,66 | 2,394 | **1,5 / 0,8** | GİT (Sultan'ın atı, boyasız) |
| at_yuk | 40, 4 | 12,8 | 0,687 | 0,736 | ±0,246 | 0,360 | 1,50 | 2,182 | 8,3 / 3,3 | KAL (oyunda kullanılmıyor; kayma ölçütü aşıyor) |
| okuz | 32, 4 | 24,0 | 0,668 | — | ±0,237 | 0,531 | 1,48 | 2,216 | **1,2 / 0,7** | GİT (Ox, kızak, konvoy) |
| manda | 24, 4 | 27,6 | 0,705 | — | ±0,261 | 0,469 | 1,38 | 1,957 | **2,6 / 0,8** | GİT (oyunda kullanım yeri yok) |
| katir | 54, 4 | 21,4 | 0,705 | 0,719 | ±0,241 | 0,455 | 1,38 | 1,957 | **1,7 / 1,0** | GİT (oyunda kullanım yeri yok; heybeli) |
| esek | 29, **3 bacak** | 20,6 | 0,662 | 0,619 | ±0,221 | 0,349 | 1,08 | 1,631 | 6,3 / 2,6 | KAL: iskelette sağ arka bacak yok (o bacak yürürken kayıyor) → `model_iste` |
| deve | 41, zincirler karışık | −7,9 | 0,818 | 0,814 | ±0,142 | — | 1,78 | 2,175 | yürüyüş bozuk (54) | GİT yalnız durağan/yatan (oyunda yürüyen deve yok: 10, ordugâh) |
| keci | 34, zincirler karışık | 2,3 | 0,881 | — | ±0,329 | — | 0,72 | 0,817 | yürüyüşte gövde yumağa dönüyor | KAL (Goat yürür/kaçar) → `model_iste` |
| koyun | 29, 4 | 27,5 | 0,738 | — | ±0,285 | 0,453 | 0,70 | 0,948 | **0,8 / 0,4** | GİT (ordugâh, ağıl, İstanbul katmanı) |
| kopek | 38, zincirler karışık | 5,1 | 0,578 | — | ±0,171 | 0,245 | 0,56 | 0,969 | yürüyüşte gövde bükülüyor | KAL (İstanbul'da yürür) → `model_iste` |
| kedi | iskeletsiz, y'de ortalı | — | — | — | — | — | — | — | — | KAL (KARAR 2) |
| tavuk | iskeletsiz, y'de ortalı | — | — | — | — | — | — | — | — | KAL (KARAR 2) |

Ölçek hedefi: çağrı yerindeki etkin H = modelin cidagosu (ön bacak çiftinin üstündeki sırtın en yüksek köşesi, baş
zinciri hariç, dinlenme pozu, hizalı uzay). `HAYVANBOY ... fark` aynı ölçümle %0; bağımsız denetim (sahnedeki derili ağdan)
Faz C raporunda.

Kareler: `docs/_kanit_hayvan30/kare/studyo/<tür>_{once,sonra}_{yan,34}.png`, `<tür>_yuru_{0..3}.png`, binici
`binici_{sipahi,sultan}_*.png`.

## Binici (Horse)
- Eyer, örtü, gem ve dizgin modelin içinde (at_sipahi: kırmızı-altın örtü; at_sultan: yeşil-kırmızı-altın örtü). Ayrı eyer
  parçası gerekmedi. Model dizgini boyna yatık; binicinin avucuna giden iki ince deri kayış (`Horse._dizgin_guncelle`,
  yuvarlak kesit, dış hatsız) eklendi: el–dizgin 0 cm (yapı gereği).
- Oturma noktası: sırt profilinde (orta hat) ön ve arka kaşın arasındaki en alçak nokta (`eyer`, `eyer_u`).
- Binici yerleşimi: binicinin GDeri iskeleti giyilince bir kez uyluk eklemlerinin kökün yerelindeki yeri ölçülür; kök,
  eklemler oturma noktasının 9 cm üstünde olacak yere konur. Binici eyer kemiğinin katı hareketiyle (adım, sırt eğimi) ve
  AyakEgim'le (zemin eğimi) taşınır.
- Ölçüm (BINICI satırı, oturma kemiği–eyer yüzü): sipahi −0,7 cm, Sultan +1,7 cm (ölçüt ±2 cm). Yürürken tek örnekte
  sipahi +5,7 cm (adımın tepe karesi; rapor §5).

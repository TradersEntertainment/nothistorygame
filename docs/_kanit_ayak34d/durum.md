# G34d durum: BİTTİ

Dal `wip/ayak34d`, taban `8e61ee542e368280dc861ad862058acb30a654a4` (birleşik ağaç: G34c ayak + G33c ağız + W19 el-kol).
`wip/aa27fix` dalında `docs/_ajan/gorev/G34d_ek.md` yok (faz başlarında bakıldı).

## Faz 0: kanıtlar, ağ tabanından kayma ölçüsü, kökler
- Ortam: Godot 4.4.1 içe aktarması iki kez bellekten öldü (her seferinde baştan); dosya sistemi önbelleği ancak bir koşu
  tamamlanınca yazılıyor. Parçalı içe aktarma (geçici `.gdignore`: ses, sonra kadro/seri/ev3 modelleri; hepsi silindi,
  kaydedilmedi). Kaftan dokusu (`kol_tolga_kaftan_..._doku.jpg`) içe aktarmada değişti, geri alındı.
- Yeni ölçü: `tests/_ayak34d/taban_kayma.gd` (deney sahnesinde `TABAN34D=1`): G34c ölçü aracının AĞDAN derilenmiş 19 taban
  noktası; bir nokta zeminin 1,5 cm içindeyken aldığı yatay yol toplanır, ayağın her teması için en uzun yol = temas
  kayması. `TABAN34D_IZ=1` kare başına iz (en alçak nokta, topuk, burun, GAyak kilidi). Koşucu `tests/_ayak34d/olc.sh`,
  özet `taban_ozet.py`. Taban kopyası `tests/_ayak34c/kopya.sh` (scripts/ commit'ten, testler çalışma ağacından).
- Taban ölçüsü (taban = 8e61ee54, aynı araç; `olcu/taban_kayma_taban.md`): düz yolda sabit hızda (1,0–2,2 m/sn) Nihat2, asker,
  Fatih'te temas başına kaymanın p90'ı 35–106 cm (!), Theodoros 1,5–2 cm. Kalkış, konuşarak, taşıyarak, yürürken dönüşte
  en büyük 42–121 cm. G34c'nin bilek ölçüsü bunları göremiyordu (bilek kilitliydi).
- **Kökler (kare izi `TABAN34D_IZ=1`, Nihat2):**
  1. **Salınımda parmak ucu yerde (asıl kök):** salınan ayak 60–70° burun aşağı; bilek animasyonun yüksekliğinde olduğundan
     parmak ucu bütün salınım boyunca zeminin 0,5–2,5 cm üstünde (taşırken 2,7 cm İÇİNDE) 50–100 cm ileri gidiyor. İnceleyicinin
     "işaret yerde kalırken ayak ileride" gördüğü bu (işaret aracı tabanın en alçak noktası 2,5 cm'nin içindeyken duruyor).
  2. **Bilekte kilit:** basılı ayak bilekten kilitli; topuk kalkarken parmak ucu geriye/zemine (−2,4 cm) giriyor; kilit bilek
     BIRAK kadar kalkınca (parmak yerde) bırakılıyor, kalan fark (animasyonun bileği 19 cm önde) EK_T'nin ilk karesinde
     hızla sönüp yerdeki parmağı 4–5 cm ileri sürüyor.
  3. **Taşırken (katman 2) parmak kemiği dinlenmede:** `_yazilan` döngüsü katman 2'de parmak kemiğini dinlenme pozuna
     yazıyor, ayak ise animasyon + IK: burun aşağı ayakta düz parmak 4–6 cm zemine giriyor (duruşta da: gevşek ayak).
  4. **Duran ayak eğik:** boşta klibinin gevşek ayağı burun aşağı (topuk 4,5 cm yukarı), bilek zemin yüksekliğinde: parmak ucu
     zeminin içinde (taşırken 6 cm).
  5. **Yürürken dönüş sonu:** animasyonun basılı ayağı gövdeyle dönüyor (bir basışta 50–70°) ve KOP (32 cm) aşılınca öbür ayak
     havadayken bırakılıyor; `_iki_havada` onu her karede salınımın dönüşüyle yeniden bastırıyor: ayak yerde topuk çevresinde
     dönüp parmak ucu 20–30 cm süpürüyor.
- Birleşmenin açık soruları: `_govde_duzelt` (bebek gövdesinin salınımı, katman 1) ile `klip_duzelt` SALINIM_K (klibin kalça
  inişi) aynı şeyi düzeltmiyor (ilki bebeğin yordamsal salınımı, ikincisi Tripo klibinin); `_dongu_duzelt` klibin kök
  kaymasını kaynakta çıkarıyor, `_hip_sabitle` kalan ortalama farkı: üst üste değil. Konuşarak yürüyen katman 1'de (W19 K1):
  taban ölçüsünde konuşarak yürüme taşımadan farklı değil (kök 1 ve 2 ikisinde de).
- Çocuk (biz_cocuk) ölçülemedi: ölçü aracının derilenmiş taban noktaları altı karede beşinde 2–10 m yukarıda çıkıyor (araç
  sınırı; hareketli ölçüde yok). biz_kadin2'nin elbisesinden ayak ağı seçilemiyor (G34c'de de): yerine Theodoros (etekli).

## Faz 0: TAMAM

## Faz A: yürüme, kalkış, dönüş sonu, koşu (tek sahip: klip + hız + IK)
`scripts/npc/g_ayak.gd` (bayrak `GAYAK_PIVOT0`: eski bilek kilidi), `g_deri.gd` (G34 bacak satırları: salınım ilerlemesi,
parmak kemiği):
- **Taban noktaları ağdan** (`_off_kur`, model başına önbellek): ölçü aracıyla aynı seçim, ayak ekseninde 9 dilim.
- **Dayanaklı kilit** (`_dayanak`): basılı ayak yerdeki bir noktası çevresinde döner (topuk → parmak kökü → uç), başka nokta
  zemine girerse dayanak ona geçer; kilit animasyonun tabanının en alçak noktası 2 cm kalkınca bırakılır.
- **Salınımda taban payı** (`SAL_PAY` 3,5 cm, basma maskesinden salınım ilerlemesiyle; bırakılan fark sönerken de): tabanın
  (parmak ucu dahil) en alçak noktası zeminden yukarıda. Fark artık ilk karede değil taban kalkarken söner.
- **Parmak kemiği** katman 2'de bacak animasyondan iken animasyonun (`_parmak34_mi`).
- **Duran ayak düz** (`_duzle`): kip 1'de taban zemine yaslanır, dayanak çevresinde düzelir.
- **Dönüş:** basılı ayağın yönü kilitte kalır (bacak en çok 34° burulur; fazlası ayak parmak üstünde, topuk 17° kalkık döner);
  bırakılınca kalan fark salınımda söner. Öbür ayak havadayken KOP'la bırakma yok.
- Ölçü (`olcu/taban_kayma_A1.md`): sabit hızda 1,0–2,2 m/sn bütün modellerde en büyük ≤ 1,6 cm (taban 35–108); kalkış,
  konuşma ≤ 3 cm; taşıma ≤ 3,9 (Theodoros 5,0); yürürken dönüş 3,5–6,4 cm (taban 13–87). Kalanlar: 2,4 m/sn (koşu bandı)
  Nihat2/asker ortanca 1,7–2,4; yerinde dönüş asker 0,7 → 3,2 (gerileme).
- Sonraki adımlar (aynı faz): yerinde dönüşte asker/Theodoros 2,7–3,4 cm: GAyak'ın ayağı kıpırtısız (dayanak ve tahmini
  uç sabit), ağın topuğu/ucu bacak burulmasıyla (baldıra/bükülme kemiğine derili köşeler) kayıyor; bu sınır kabul edildi.
  Koşu 2,4 m/sn Nihat2/asker ortanca 1,7–2,4 cm (taban 14,8–17,4): iniş karesinde yuvarlanma.

## Faz A: TAMAM

## Faz B: merdiven inişi, Fatih, KESIN, başarım
- **Merdiven** (`olcu`, `tests/_ayak34d/olc.sh`; taban → sonra, temas kayması en büyük cm): iniş Nihat2 46,9 → 1,7, Fatih
  25,5 → 1,8, asker 36,0 → 12,6 (bir temas: parmak ucu basamak kenarından aşağı düşerken; p90 1,7); çıkış Nihat2 27,3 → 1,6,
  Fatih 40,5 → 4,8, asker 31,0 → 2,1; yokuş Fatih 14,5 → 1,5. Kök: salınan ayağın zemini (`zs`) inişte aşağı basamağa
  inerken parmak ucu/topuk üst basamağın içinden geçiyordu; merdivende (yakın kişide) topuk ve parmak ucunun önceki
  karedeki yerlerinin altındaki zemin ayrıca sorulur, salınımın başında en az 3 cm pay. Merdivenden inişe kalkışta erime
  çekilen salınan ayak da yerden kalkar.
- **Fatih:** gövde eğikliği (kalça→boyun, yürürken) ort −0,3..−0,7° (Nihat2 −6,4°: Fatih daha dik), diz bükümü yokuşta 48°
  (Nihat2 46°), leğen inişi yokuşta +1,6 cm (inmiyor). Ölçüde "çömelme" yok; başın kökten yüksekliği Fatih'te kalçasına
  göre kısa (gövde boyu modelin kendisi: kalça 0,94, baş 1,47; Nihat2 0,88 / 1,52). Görsel karar inceleyicide.
- **Başarım (26, aynı makine, art arda; `basarim/`):** GAyak + IK taban 5930–6362 µs, sonra 6314 µs (ilk sürüm 7279: uzak/
  seyrek kişide taban modeli kapatıldı, duran ayakta önbellek, karede tek taban hesabı); betik 74,0–74,5 → 68,9 ms.
- **AYAKKAYMA denetimi ağ tabanından** (`scripts/npc/ayak_denet.gd`, `GAyak.taban_dunya`): bilek yerine çizilecek pozun taban
  noktaları; yükseklik = tabanın en alçak noktası, kayma = zemine değen (iki ölçümde de) taban noktalarının yatay hızının en
  küçüğü (yuvarlanan/dayanağında dönen ayakta yerdeki nokta yerinde). Ölçülemeyen modelde bilek (eski). `AYAKKAYMA_BILEK=1`
  eski ölçü. Bilekle ölçen denetim dayanaklı kilitte (bilek yuvarlanırken 5–8 cm ilerleyip kalkıyor) yanlış "havada/kayma"
  veriyordu (1. bölüm Hikmet: 0 → 6 satır). Tarama iki sürümde de AYNI denetimle: taban kopyasına yalnız ölçü aracı
  (`taban_dunya`, `_off_kur`) eklendi (`/tmp` kopyası; davranışa dokunmaz). `tests/_karakter/ayak_kayma` (bilekle) hata=0.
- **Tarama (62 koşu, taban | sonra AYNI ANDA, aynı ağ tabanı denetimiyle; `tarama/ozet_once_sonra.md`):** KESIN'de sayılan
  satır **415 → 181**; bölüm bölüm yalnız 22'de 0 → 1, öbürleri azaldı ya da aynı. Tür: taşırken gömük 105 → 20, duran
  gömük 121 → 60, yürürken kayma 49 → 22, taşırken kayma 63 → 30; taşırken havada 8 → 15 (arttı; çoğu 26 rampa).
  Sonradan (duran ayak uzak kişide de düz) 26: 62 → 54.
- **KESIN: açılmadı** (`KAYMA_KESIN = false`). Hedefli listede sonra hâlâ satır var (26: 54, 31o: 7, 12/17: 3, 1/3/9/20/43o:
  1); açılırsa hedefli ×2 düşer. Kalan 26 satırlarının kökleri: hendek dibi askerleri 10–29 cm gömük (G34c'de de; sahnenin
  yükselen dolgusu ve ışınsız kişi), nöbetçilerin duran ayağında 3–7 cm parmak (uzak kişide yeni düzleme ile 36 → 14),
  rampada taşıyanların kayması.

## Faz B: TAMAM (KESIN açılmadı; Fatih ölçüde dik, görsel karar inceleyicide)

## Faz C: tarama, şeritler, inceleme, testler, rapor
- Tarama: `tarama/` (415 → 181). Şeritler 27 × 2 (`kare/`), seçme videolar (`video/`).
- Kör inceleme (2 bağımsız): 10/27 şerit ≥ 7 — kapı TUTMADI; ortalama 6,51 → 6,66, ayak (a) 6,13 → 6,56. Kök: Fatih duruşu
  (tabanla aynı), merdiven çıkışında işaret/basamak, işaret aracı. Ayrıntı `rapor.md`.
- Oyun içi şeritler koşulamadı (13'te araç kare yazmadı; bellek).
- check_keys sorun 0, GDERI=0 3/3; tam paket (8 parça): AUTOTEST FAIL/TIMEOUT 0, SCRIPT ERROR 0, KLIPDONGU/ELESYA/ayak_kayma
  hata 0, menüye dönüş 2/2; parçaları düşüren satırlar tabanda da çıkan (Fatih kavrama, Napolyon float, 30o görünmez sınır) ya da
  yük sınıfları (`rapor.md`).

## Faz C: TAMAM (görsel kapı 10/27 TUTMADI, KESIN açılmadı; kökler rapor.md'de)

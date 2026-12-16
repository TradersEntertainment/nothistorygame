# G34d durum: SÜRÜYOR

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

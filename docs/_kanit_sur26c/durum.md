# G26c durum: BİTTİ

Dal `wip/sur26c` (taban `wip/ist2-birlesik` 359e2dac4). Rapor: `rapor.md` (Faz D).

## Faz 0: TAMAM
- Paket `wip/gmekan-paket` 2000ad5a2 birleştirildi (sur4 kuleleri). Paneller (`sur_ic_panel4`, `sur_dis_panel4`) pakette yok.
- Kurucu haritası, model ölçüleri, uyum tablosu, eksen çarpanları, pilot planı: `olcum.md` (ham ölçü `olcum_ham.txt`;
  araçlar `tests/_sur26c/glb_olc.py`, `tests/_sur26c/uyum_tablo.py`).
- Bulgu: kara surlarında ölçüye ve sur yoluna birlikte uyan kule modeli yok (kapı/geçit/ağız modelde yok ya da oran ±%10 dışı);
  tek temiz eşleşme Marmara kulesi ↔ `deniz_kule_kare` (%4). Pilot Marmara'ya alındı; kara surları prosedürel + model iste.

## Faz A: TAMAM
- Paket `wip/gmekan-paket` f51705a6 birleştirildi (döşenebilir paneller `sur_ic_panel4`, `sur_dis_panel4`). Ölçüm (`olcum.md` §2b):
  kalınlık −%26/−%29 (±%10 dışı) ve dış korkuluğun dendan boşlukları sur yolu düzeyine iniyor (çarpışma korkuluğu 1,2 m
  sürekli: görünmez duvar olurdu) → KARARLARIM 1 yedek yolu: gövdeler prosedürel.
- Eski G26 pilotu (`*2` dilim/kule kabuğu, `_gm_perde`, `_gm_kule`, `mer.resize`, `_gm_gizle`) `surlar.gd`'den kaldırıldı
  (DÜZELTME 1). Kara kulesi yuvaları yeni kite (`scripts/world/ist/sur_kit.gd`) bağlı: tip kurucunun formülünden, ölçü ±%10 +
  yol şartı (iç kule sur yolu kapısı, dış kule teras ağzı) sınanır; bugünkü modellerin hiçbiri tutmadığından prosedürel kalır,
  `SurKit.kalan`'a yazılır (bayrak açıkken).
- Pilot kesim Marmara (v2): 181 kule `deniz_kule_kare` (eksen başına host ölçeği, sapma %2,7), çarpışma kutuları birebir.
  Sonda: teras farkı 0,001 m (≤ 0,05), yan yüz 0,082 m (≤ 0,15), taban 0 (havada değil). Ton: gündüz %4,4, gece mutlak 0,000
  (`ton.md`). Uzak katman (lod 2) dişli siluet, orta katman (lod 1) diş sırası. Kareler `kare/marmara/` (önce_/sonra_/gece_).
- Ret ölçütleri kareleri (G26 pilotunun 01–10 açıları, `GMODEL_SUR=1`): `kare/ret/` — kara surları tek üslup prosedürel,
  asılı/havada parça yok.
- Mekân: Edirne camisi ve yeni saray dokulu (siluet aynı), 21o lağım tüneli toprak yüz + tavan kalası (Faz C'de kareyle).

## Faz B: TAMAM
- Paket `wip/gmekan-paket` f50af6c2 birleştirildi (yuvaya oturtulmuş iç kuleler `sur_ic_kule_kare3k`, `sur_ic_kule_sekiz4k`;
  ev kiti). İç kuleler doğrulandı (sur yolu kapısı açık, teras 19,00 / 18,88) ama teras korkuluğu gövdenin İÇİNDE (1,35 /
  0,75 m), oyunun çarpışma korkuluğu DIŞINDA (+0,46): kule tepesi eşyaları ve yürüyen oyuncu model korkuluğuna girerdi;
  çarpışmadaki oda 7,6 × 9,75, modeldeki tünel 2,2 m → kurulmaz, kit `yan_kapi_12+teras_dis` şartıyla eler (`olcum.md` §2c).
- Kesim durumu (KARARLARIM 5): Marmara AÇIK (kabul); kara surları (yeni set, v2, eski dünya), Haliç geçitli kuleleri, bölüm deniz
  setleri, Blakherna, Galata KAPALI/prosedürel — uyan model yok ya da kare/yol doğrulaması yapılmadı (rapor §1–2, §6).
- k ≠ 1'de kit sınanmaz (DÜZELTME 3): `surlar.gd` `_kit_*`, `marmara_sur.gd` `_k`.
- Sözleşme altılısı varsayılan ve `GMODEL_SUR=1` koşularında birebir (testler/denetim_*).

## Faz C: TAMAM (kısmi; kalanlar raporda)
- Edirne (34o): Üç Şerefeli camisi ve yeni saray dokulu (kesme taş, mermer şerefe, kurşun kubbe/külah), siluet aynı.
- Lağım (21o): kazılmış toprak duvar (çarpışma yüzünün ardında eğri, kabarık), toprak taban, tavan kalasları ve boyuna kirişler.
- Büro (Bölüm 3): "tavanda çift armatür" = alarm çakarları floresanlarla aynı hatta; çakarlar duvara, floresanların arasına.
- Otağ, Lykos köprüsü, Tekfur, ordugâh meydanı, Bukoleon açısı, Küçük Ayasofya köşesi: yapılmadı (gerekçe ve öneri rapor §5).

## Faz D: TAMAM
- Tam paket dört parça: 454 AUTOTEST PASS, FAIL 0, VISAUDIT 0, YUKLEMEAUDIT_KESIN 0; bulunan ZFIGHT (21o, G26b'den) giderildi;
  aralıklı SCRIPT ERROR "Nil → PackedVector3Array" (önceden var olan yükleme yarışı) açık kalem, tekrarlarda temiz.
- Sözleşme altılısı (varsayılan, `GMODEL_SUR=1`, son kod) birebir; bayrak açık 43 sur/mekân bölümü PASS; ZFIGHT 62 sahne 0.
- Başarım: Marmara çizim +%0…2,5, üçgen +%0,9…6,7; yükleme chapter24 +0,3…3,5 s.
- Rapor `rapor.md` (hedef tablosu, kesim/parça/ölçü, testler, başarım, kalanlar, model iste); sahibine on kare `kare/sahip_*`.

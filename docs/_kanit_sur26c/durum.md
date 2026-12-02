# G26c durum: SÜRÜYOR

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

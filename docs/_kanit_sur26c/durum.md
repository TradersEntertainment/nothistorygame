# G26c durum: SÜRÜYOR

Dal `wip/sur26c` (taban `wip/ist2-birlesik` 359e2dac4). Rapor: `rapor.md` (Faz D).

## Faz 0: TAMAM
- Paket `wip/gmekan-paket` 2000ad5a2 birleştirildi (sur4 kuleleri). Paneller (`sur_ic_panel4`, `sur_dis_panel4`) pakette yok.
- Kurucu haritası, model ölçüleri, uyum tablosu, eksen çarpanları, pilot planı: `olcum.md` (ham ölçü `olcum_ham.txt`;
  araçlar `tests/_sur26c/glb_olc.py`, `tests/_sur26c/uyum_tablo.py`).
- Bulgu: kara surlarında ölçüye ve sur yoluna birlikte uyan kule modeli yok (kapı/geçit/ağız modelde yok ya da oran ±%10 dışı);
  tek temiz eşleşme Marmara kulesi ↔ `deniz_kule_kare` (%4). Pilot Marmara'ya alındı; kara surları prosedürel + model iste.

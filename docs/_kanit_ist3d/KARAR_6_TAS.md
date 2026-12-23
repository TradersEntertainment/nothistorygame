# KARAR 6 · İstanbul'un taşı tek elden çıkar: ölçü, Haliç suru (18B) (ana oturum, 23 Aralık 09:06 UTC)
Yan yana kare: `tas_kiyas.jpg`. 18B'nin suru (`sur_b1`) kör turda yakında 8–8 aldı; şehrin suru 26 turdur 7'de, oyun içi yakın taş 5/5,5. Taban renkler zaten yakın (`#9a8d74` ile `b9a98a` × kir). Farkı yapan beş şey:

| | 18B (doğru) | şehir (bugün) | iş kimin |
|---|---|---|---|
| Sıra boyu | 18–38 cm karışık, bazı sıra ikiye bölünür, blok boyu 1:1–1:2,4 | 45–60 cm, eş | P2, P3, P4 (dizim) |
| Taş tonu | %12 koyu, %8 mavi-gri, %6 pas sarısı; komşu taş belirgin ayrılır | hepsi aynı krem | P2, P3, P4 (palet, ton) |
| Akıntı ve yosun | konsol, harpuşta ve denizlik altından 1–4 m inen ince koyu iz; dipte 60 cm nem ve yosun | yok | **P1** (gölgelendirici), yerini `kir`/`nem` ile parça verir |
| Derz | dolu, taştan koyu, 1–2 cm, yer yer dökük | boş yarık ya da taşla aynı renk | P1 (harç katmanı), P2/P4 (derinlik ≤ 1,2 cm) |
| Tuğla | koyu kızıl-kahve, beş ton, harcı koyu, sıra hafif eğri | pembe tuğla, beyaza çalan harç, cetvel gibi | P1 (5, 6, 7), dizim |
| 0,5 m'de yüz | tarak izi, kum tanesi, küme küme küçük oyuk, kırık köşe | bulanık leke + tek tük siyah nokta | **P1** (`ist_ince`, `ince_guc`) |
| Onarım | 25 m²'de bir moloz-tuğla yaması, bir gülle yarası | yok | P2 |

**Kaynak hazır, sıfırdan yazma:** `wip/blender-atolye` dalında `devir/blender/sur/`: `sur_malz.py` (taş, tuğla, harç, palet, aşınma), `leke.py` ve `leke_yol.py` (akıntı, yosun), `yuz.py` (sıra dizimi), `ayrinti.py` (yama, gülle yarası); `devir/blender/top/tasci.py` (tek tek taş).

**Donmuş sözleşmeden açılanlar:** `katman_palet.json` içinde 0–3, 5, 6, 7. katmanların ortalama rengi en çok ±%20 değişebilir (P1 yazar, herkes alır). Katman numaraları, palet numaraları, UV düzeni, köşe kanalları ve üçgen/dosya bütçesi aynı.
**Ucuz kalacak:** akıntı izi gölgelendiricide en çok bir ek doku okuması ve yalnız `kir > 0` yerde; uzakta (> 25 m) kapalı ya da uzak sayfaya pişmiş.

**Bitti sayılır:** aynı uzaklıktan 18B karesiyle yan yana konunca iki taze eleştirmen "aynı şehir, aynı usta" der ve ikisi de ≥ 8 verir (12 m, 3 m, 0,5 m; gündüz + gece).

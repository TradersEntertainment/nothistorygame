# G26b rapor — Mekânlar: G26'nın görsel kusurları, iç mekânlar tek üslupta (sur kiti bu turda yok: G26c)

Dal `wip/mekan26b` (taban `wip/ist2-birlesik` a7060bb9; `wip/mekan26` 7a42905b ve `wip/gmekan-paket` ba14d74d birleştirildi).
Kareler `kare/`, test çıktıları `testler/`, ölçü tablosu `olcum.md`, durum `durum.md`. Araçlar `tests/_mekan26b/`:

- `kare.tscn` (G26 `kare.gd` üstüne): bölümün gerçek akışında (`pace=1`, yükleme bitince dünya durur) aynı noktadan TAM BOY kare;
  `bebek=` ile ölçek cetveli (çıplak `Person`, tepe ≈ 1,78 m), `sis=` ile Büro sis evresi sabit, `anit=` ile şehir anıtı;
- `kareler.sh` + `bakislar.tsv`: bütün kanıt kareleri tek komutla (bakışlar gözle yeniden kuruldu: "yaklaşık aynı açı", DÜZELTME 32);
- `olcum_tablo.py`, `sonda.tscn` (yüzey sondası: masa üstü, kızak yatağı, köprü güvertesi), `anit_olc.tscn` (anıtların çıkan ölçüsü);
- `testler.sh` (tam / mekan / yukleme / denetim).

Kural özeti: her model katalogdaki gerçek ölçüsüyle (`GModel.gercek_hedef`; DÜZELTME 4), istisnalar DÜZELTME 33'teki tabloya göre
(toplar, oynanışa bağlı eşya, Night.tent yarıçapı, Zemin.Ortu, arşiv raf yuvası oyun ölçüsünde; şehir anıtları yuva ölçüsünde).

<!-- BÖLÜMLER AŞAĞIDA DOLDURULUR -->

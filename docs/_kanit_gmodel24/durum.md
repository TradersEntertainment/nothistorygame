# G24 durum: SÜRÜYOR

- [x] Dal `wip/gmodel24` (taban acbae062), Godot 4.4.1, içe aktarma, PARSECHECK PASS
- [x] `scripts/world/gmodel.gd` (GModel): yükleme önbelleği, ölçek/oturtma, dış hat ölçek düzeltmesi, 4 dışbükey çarpışma,
      lod>0 dış hatsız/gölgesiz/çarpışmasız, gece ay ışığı tabanı, konma (aşağı ışın), kopuk parça temizliği
- [x] `scripts/world/gmodel_esleme.gd`: 41 tekil + 4 bileşik (6 parça); ayak izleri ölçümden (tests/_model/gmodel24_olc.tscn),
      yönler dört yan karesinden ve modül kurallarından
- [x] `sehir.gd` bağlama, `_bakeable` istisnası, Ayasofya, konma kapakları
- [x] Sonda (tests/_ist/gmodel24_kare.tscn sonda=1): GMSONDA OZET hata=0, GMODEL ozet eslenen=yuklenen
- [ ] Yakın kareler önce/sonra (koşuyor)
- [ ] Bölüm testleri ×2, denetimler, yükleme, başarım
- [ ] Rapor
- Kesildi: Eugenios kulesi (bileşik; görev konması + merdiven + zincir ucu)

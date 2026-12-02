# G26 durum: BİTTİ

Dal `wip/mekan26`, taban `wip/ist2-birlesik` = 023dfbc4.

## Faz 0: TAMAM
- Ölçüm turu: 154 model (sur, ordugah, ordugah_ornek, ortu, otag_ici, buro, edirne, arsiv, lagim, istanbul2026 ve DÜZELTME 2'deki 19 seri model), `tests/_mekan26/olc.tscn`; tablo `olcum.md`, paftalar `kare/olcum/`.
- Altyapı: `GModel` kabuk seçeneği (`kabuk`: dış hat + gölge, çarpışmasız, `no_walk`), `koy()` (bayrak + `var_mi` denetimli), `coklu()` (MultiMesh, hücreli, pişmiş ağa LOD), `pismis_ag()`, `birlik()`; `gmodel_kat` metası → GorselDil kategorisi; `World1453.bake` G-model istisnası (kök kopyalanır, pişmez).
- GorselDil kararı (KARAR 8) kareyle sınandı: v2 dışı dış mekânda yalnız modele uygulanınca çadırlar çevreden koyu kalıyor (`kare/birlik/`); varsayılan v2'de otomatik, v2 dışında `gd` ile elle.

## Faz B: TAMAM
- Ordugâh: `Night.tent` → `cadir_can` (çarpışma silindiri aynı); `Scenery.camp` yakın çadırlar (oynanış alanına ≤ 140 m) → `cadir_can`/`cadir_koni`/`cadir_subay`, paşa köşkü → `ordugah_cadir_buyuk`, sancak/tuğ; uzak çadırlar bugünkü ağ (KARAR 9). CampDay: otağ (`otag`), tuğlar, mehter davulları, sancaklar, kazanlar, ok hedefleri, saman yığınları, Urban'ın ocağı ve körüğü. Dressing: saman ve odun yığını (rastgele sıra korunur). v2 obası ve tek çadırlar (lod 0/1).
- Zemin örtüsü: 13 model türü (`Zemin.Ortu`, ayrı tohum, yol maskesi, çarpışmasız).
- Kareler `kare/ordugah/` (Bölüm 9 önce/sonra), `kare/birlik/` (GorselDil kararı).

## Faz C: TAMAM
- Otağ içi (12), Bizans arşivi (10a), Büro (3), Edirne döküm yeri (34o), lağım (21o), sokak 2026 (5), hırdavatçı (8), garaj (1). Kareler `kare/ic/`.
- Yapılmayanlar (gerekçeli, rapor §1/§5): Edirne sarayı (karlı kapı modeli), karşı lağım (21), Bölüm 5 minibüsü (izinli dosya dışı), etkileşimli Büro eşyası.

## Faz A: TAMAM (pilot)
- `wip/gsur-paket` birleştirildi (11 model içe aktarıldı ve ölçüldü).
- G24 anıtları: bukoleon2, tekfur2, kopru2, polyeuktos2, aya_irini2 eşlendi (`kare/anit/`).
- Sur pilotu (KARAR 1) Mesoteikhion kesiminde, `GMODEL_SUR=1` ile: dış sur perdesi `sur_dis_sur_dilim2` (dilim sayısı yuvarlanır, yalnız x ±%15), dış/iç kuleler model kabuğu; çarpışma kaynakta aynı. Kareler `kare/sur_pilot/` (sol önce, sağ pilot). Kabul düzeyinde değil (iki üslup, havada kalan kule ayrıntıları): şehre yayılmadı, varsayılan kapalı.

## Faz D: TAMAM
- Tüm bölümler ×2 (459 PASS ×2), mekân bölümleri ×2 (22/22 ×2), sözleşme altılısı birebir, CITYCHECK/STREET/WALK/FLIGHT/MAP/MENU PASS; ayrıntı `rapor.md` §3.
- Yükleme önce/sonra/sonra2 (önden iş parçacıklı model yükleme eklendi), başarım tablosu `rapor.md` §4; küçük iç mekânlarda bütçe aşımı açıkça yazıldı.
- Karakter modelleriyle kareler `kare/gderi/` (10 kare). ISTBOS ölçülmedi (başsız koşmuyor); `docs/PERF.md` dokunulmadı.

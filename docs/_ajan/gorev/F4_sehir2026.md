# F4 — 2026 şehri: hırdavatçı ve önü, servis durağı, sigorta ofisi

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Oyuncu 8'de gece hırdavatçıda Büro ajanlarına yakalanmadan parça toplar; 15'te (oyunun **sonu**) pazartesi sabahı durağa ve ofise döner.

## Neden
Envanterde (E41) oyunun en ilkel yerleri: hepsi kutu. İki kör eleştirmenin puanları: ofis 2,5 / 2,5 · durak 3 / 3 · hırdavatçının içi 3,5 · önü 3,5. Bugünkü kareler `docs/_kanit_envanter41/sayfa_sehir2026.jpg`. "Oda bomboş gri duvar, düz tavan; ortada tek parça kahverengi kutu masa", "binalar dokusuz pastel kutular, servis tekerlekli beyaz kutu", "tezgâhtaki yazarkasa, defter, abajur düz boyalı kutu ve koni". 2026'nın öteki yerleri (yatak odası, garaj, sokak) yenileniyor; bunlar yanlarında başka oyundan kalmış gibi duracak. Ofis ve durak kısa sürer ama **oyunun son görüntüsüdür**.

**Geçme notu:** aşağıdaki **sekiz karenin hepsi iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Her tura yeni eleştirmen, yalnız tam boy kareye bakar, sürümü bilmez. Aynı kusur iki tur üst üste yazılırsa ayarı bırak, o parçayı sıfırdan kur.

## Taban
Dalın `wip/f4-sehir2026` (tek dalın); tabanını ana oturum verir. **Dil hazır, kopyala ve geliştir** (yalnız oku, `git show origin/wip/<dal>:<yol>`):
- `wip/garaj-atolye`: `docs/_ajan/blender/{garaj,kut}/` (kit, malzeme, pişirme), `scripts/level/mekan_model.gd`, `tests/_cevre/garaj_kare.gd` · `wip/sokak-atolye`: `docs/_ajan/blender/sokak/` (cephe, kaldırım, asfalt, gece ışığı, `pismis.py`): **hırdavatçının önü ve durak bu dilde** · `wip/yatak-atolye`: `docs/_ajan/blender/yatak/` · `wip/buro-atolye`: masa, dolap, lamba, pencere manzarası.
- Oyundaki modeller: `assets/models/g/istanbul2026/` (`istanbul2026_gri_minibus`, `_hirdavat_rafi`, `_hirdavat_tezgahi`, `_simit_tezgahi`, `_kedi_evi`, `_cop_konteyneri`, `_eski_otomobil`, `_sokak_lambasi`; önce dükkânda kullanılmayanlara bak), `mekan2/` (`dukkan_rafi_1977`, `sokak_lambasi_1977`, `elektrik_diregi_1977`, `beton_direk_2026`).

## Yapılacaklar (puanı en çok düşürenden)
1. **Hırdavatçının içi** (`hardware_store.gd _build_room` 165, `_build_shelves` 216, `_build_counter` 277): tıklım tıklım bir mahalle hırdavatçısı: çekmeceli vida dolabı, asılı alet, boya kutusu, hortum, kablo makarası, takvim, borç defteri, tüplü yazarkasa; karo zemin aşınmış, floresan titrer (`tubes`, `lights` aynı düğümler). Raflardan çıkan lacivert üçgenler (8, t0021) ve okunmayan kırmızı duvar yazısı gider.
2. **Raftaki yedi parça** (`_build_parts` 303, `PARTS`: `capacitor`, `antenna`, `glass`, `tape`, `cutter`, `laminator`, `raincoat`): oyuncunun aradığı şey bunlar; hepsi ilkel kutu ve silindir, gerçek nesne olsun. Yer, etkileşim ve parlayan halka aynı.
3. **Hırdavatçının önü** (`_build_street` 77): gece; ıslak asfalt, neon yansıması, inik kepenkler, çöp, levha, kablo, yanan ve sönük pencereler, uyuyan kedi.
4. **Ofis** (`monday.gd _build_office` 389, `_office_decor` 335): açık ofis: asma tavan, panel ışık, şehir manzaralı pencere, bölme, ekran, kablo, bitki, su sebili, yapışkan not; toplantı masası ayaklı. Işık soğuk ve sıkıcı ama **güzel** (şakanın yarısı bu). Yazılar aynı metin, aynı yer.
5. **Durak** (`_build_city` 69, `_build_stop` 228): sabah güneşi, gerçek cepheler, camlı durak, büfe, gazete bayii, otobüs (`bus` düğümü kayar, tekerleği döner), ağaç, güvercin, trafik levhası. Dünya sonucuna göre değişen yazılar (`_texts()`, `stop_sign`, `board`, `headline`), `final_id` izleri ve çeşme aynı yerde ve okunur.
6. `props.gd:84-96` ters kabuk çizgisini kullanma: köşeli parçada parçalanıyor.

### Sözleşme (değişmez; metre, kendi yerelinde)
- **Hırdavatçı:** SPAWN (0;0;5), kapı z 0, arka duvar z −16, yarı en 7, tavan 3,4; kapı açıklığı x ±1; reyonlar 1×2,2×7,1 (x −4…−3, −0,5…0,5, 3…4; z −12,7…−5,6), **boyu değişmez, ajanların görüşü (`blocked`) ve yolu (`path`, `obstacles`) bundan okunur**; tezgâh 1×1,05×3,2 (5;·;−2,6); CEMIL (6,2;0;−2,6); arka kasa 1,8×0,9×0,8 (4,6;·;−14,8); çay sehpası (−5,9;·;−2,2); telefon (4,8;1,11;−1,75); minibüs çarpışması 1,9×2×5,4 (−5,5;·;6,4). Etkileşim `phone`, `cemil`, `part:<id>` 0,8³. Sokak sınırları x ±20,4, z 19,4.
- **Durak:** STOP (0;0;0), zemin 60×30; kamera (1,5;6) → (−4;1,8;−1); otobüs (−9,5;0;1,2)'ye gelir, −14 m gider; Büfe 3×2,6×2, bayi 1,6×1,1×0,7, çeşme 2,2×2,4×0,8 bugünkü yerlerinde.
- **Ofis:** (200;0;0), 20×3,2×16; masalar 1,6×0,75×0,8; TOLGA_DESK (203;0;−2); toplantı masası 3×0,75×1,4 (205,5;0;4,5); MEET_CAM (205,3;0;1,7); müdürün tahtası z 7,8; dolaplar x −9,4.
- Bütün çarpışma kutuları, kişilerin yeri, replik, ses, denge aynen. Yeni kod `scripts/level/sehir2026_kit.gd` (`class_name` yok, `preload`); eski işlevde yalnız çağrı. Model yoksa eski hâl kurulur.

## Kare aracı ve sekiz kare
`tests/_cevre/sehir2026_kare.{gd,tscn}`; göz y 1,62, fov 72, 1600×900. İlk iş bugünkü sekiz kare + başlangıç notu.
1. `dukkan_onu` (0;5) → (0;2,6;−4) · 2. `minibus` (0;5) → (−5,5;1,4;6) · 3. `tezgah` (4;−2,4) → (6,2;1,5;−2,6) · 4. `reyon` (4;−2,4) → (4,2;1,3;−8) · 5. `arka` (1,5;−13,5) → (−2;1,2;−4) · 6. `durak` (1,5;6) → (−4;1,8;−1) · 7. `masa` (205,5;1) → (203;0,9;−2) · 8. `toplanti` (205,3;1,7) → (205,6;1,2;7,5).

## Denetim ve bütçe
- Bugünkü çizim: hırdavatçı 319 (en çok 728), önü 364 (449), ofis 391 (575), durak 509. Hiçbir karede artmaz (çoklu ağ, pişmiş atlas). Üçgen ≤ 250 bin/yer; paket ≤ 45 MB.
- Her gönderimden önce: PARSECHECK PASS; 8 (`=heist`, `=caught`, `=ride`, `=late`, `=call`), 15 (`=wrong`, `=missed`, `=recruit`, `=leblebi`, `=w8`, `=w13`, `=newmodel`) `--autotest` PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0.
- Godot 4.4.1; ilk iş `--headless --import` (`assets/audio/voice` için geçici `.gdignore`, KAYDETME). Blender: `pip install bpy==5.3.1 numpy scipy pillow`. ALBEDO/EMISSION'a doğrusal değer yazma.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, ücretli hizmet, hazır model/fotoğraf, gerçek marka; `*.import` (kendi eklediğin modelinki hariç), `_Color_*.jpg`, izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma/silindir görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim; ikinci bir görsel dil. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_f4/durum.md` (ilk satır `# F4 durum: SÜRÜYOR` / `BİTTİ`; her adımda UTC saat, ne bitti, puanlar, hâlâ kötü olan); kareler `docs/_kanit_f4/kare/turN/`; `rapor.md` (ölçüler, puan tablosu, dürüst "hâlâ kötü"); kaynak betikler `docs/_ajan/blender/sehir2026/`. Sahte ölçüm yazma; kötüyse kötü yaz.

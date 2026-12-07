# G30 durum: BİTTİ

Dal: `wip/hayvan30` (taban `wip/hayvan30-taban` 06742cc5). Godot 4.4.1 (resmî paket), başsız + xvfb (`--rendering-driver opengl3`).
Not: projenin ilk içe aktarması bu makinede 3 kez bellek sınırında (~13,5 GB, sızıntı) öldürüldü; her kaynağın hedef
dosyası var (18 156 `.import`, eksik 0), oyun ve testler bununla koşuyor.

## Faz 0: TAMAM
- Envanter: `envanter.md` (yakın/çoklu, sınıf, bölüm, etkin H).
- 13 modelin ölçümü: `olcum.md` (+ `olcum_ham.txt`). Bulgular: kemikler `tripo__`, kök kemiği dönük, **gövde ekseni +Z'ye
  hizalı değil (2–28°)**, ön ayarlı yürüyüş tırıs benzeri (dört ayak birden yerde değil), basan ayak hız ve yanal salınım
  yüzünden adımda 10–30 cm kayıyordu.
- `HayvanModel` (`scripts/npc/hayvan_model.gd`): hizalama, gerçek ölçek (etkin H = cidago), dinlenme pozu, yürüyüşe karışma,
  ayak kilidi (yol–zaman tablosu + yanal düzeltme), soluma/kuyruk/baş (otla, böğür), yatma, eyer/gem noktaları, don ve
  örtü boyama (`assets/shaders/hayvan_boya.gdshader`), gece dolgusu (GDeri kuralı). Bayrak `HAYVAN=0` / `--hayvan=0`;
  `GMODEL=0` da kapatır.
- Pişirici (`scripts/npc/hayvan_pisir.gd`): kemik pozunu tek ağa CPU derileme, katman tavanı 1500/400/120 üçgen
  (LOD basamağından), dokulu ağ, köşe rengine pişmiş birikim, iki kareli ağ (İstanbul katmanı), önbellek tuzu.
- Denetim onarımı (DÜZ. 1, `tests/_denetim17/denetim17.gd`): derili ağda en alçak nokta kemik pozundan (CPU derileme);
  **iç içe** denetimi (`VISAUDIT icice`: gövde katının ya da başka hayvanın içinde). Eşikler aynı. KESIN["hayvan"] Faz C'de.
- Git/kal tablosu (`olcum.md`): GİT at, at_sultan, okuz, manda, katir, koyun, deve (yalnız durağan); KAL esek, keci,
  kopek, at_yuk (iskelet/klip kusuru → `model_iste.md`), kedi, tavuk (KARAR 2).
- At + öküz pilotu:
  - Yakın: `Horse` (Sultan'ın atı binici Fatih ise `at_sultan`), `Ox`, kızak öküzleri (`slipway`), 28o `_bake_ox` atlar.
  - Binici: eyer–kalça −0,7 / +1,7 cm, el–dizgin 0 (dizgin kayışı); kareler `kare/studyo/binici_*`.
  - Ayak kayması (kararlı yürüyüş, en kötü adım): at 1,3, Sultan atı 1,5, öküz 1,2 cm (ölçüt 3).
  - Uzak: `CanliKit.birikim` modele yönlenir (ordugâh Bld, hipodrom, `Scenery` at sıraları, 28o uzak sürü, ayrıntı
    kitaplığı, İstanbul katmanı `m_<tür>`).
  - Bölüm kareleri: `kare/bolum/26_kapi_sultan_{once,sonra}.jpg`, `35o_*`, `2_*`, `28o_*` (önce: HAYVAN=0).
  - Koşular (GDERI=1, MAXFPS=20): 26 PASS, 35o PASS (VISAUDIT 0), 28o PASS, 2 PASS; 35o kalas gövdesi görünen ağa bağlandı
    (öküz kalasa gömülüyordu).
  - Başarım (aynı bakış, önce → sonra): 35o öküz yakın planı çizim 751 → 289, üçgen 506 k → 785 k; 28o yakın 3645 → 3566,
    70 m 840 → 784; 2 kızak 1497 → 1399.
- Açık: boyunduruk/araba hâlâ kutu ve modelli öküzün boynunun üstünde havada (Faz B, KARAR 4); İstanbul katmanı ve
  hipodrom kareleri Faz B'de.

## Faz A: TAMAM
- Binek: at (sipahi, Sultan), binici oturuşu ve dizgin; 32o, 34o, 35o, 36b, 29 PASS, VISAUDIT 0. Kareler `kare/bolum/34o_*`,
  `29_*`, `26_kapi_sultan_*`. Deve (10, ordugâh) durağan model; 10 PASS.
- Yük: katır modeli GİT ama oyunda kullanım yeri yok; eşek ve yük atı KAL (iskelet/kayma) → `model_iste.md`.
- Denetim genişletmesi Faz 0'da (derili ağ, iç içe).

## Faz B: TAMAM
- Öküz/manda/koyun GİT; keçi, köpek KAL (yürüyüş klibi bozuk).
- Boyunduruk modeli (`edirne_okuz_boyunduruk`) boyun üstünde: 35o konvoy, 28o takımları, kızak (2). Boyun noktası ön
  profilden (üçgen kesişimi).
- 35o arabaları `kagni2` (dönen tekerlek; bölümün kullandığı noktalar metada). 35o kalas gövdesi görünen ağa bağlandı.
- Uzak/çoklu: canli_kit birikimi modele yönlenir (ordugâh, hipodrom, Scenery, 28o sürü); İstanbul katmanı `m_at`,
  `m_koyun` (iki kareli dokulu ağ, `ist_hayvan`); ayrıntı kitaplığı. Başarım: rapor §4 (çizim hiçbir bakışta artmadı).

## Faz C: TAMAM
- Ayrıntı kitaplığında KAL türler canli_kit gövdesi (kutu kalktı).
- `KESIN["hayvan"] = true`. Tam paket 3 tur (459 koşu):
  - 1. tur: 26/26o at havada, kum katalog atı, yük altında boş dizi → toynak teması, gerçek custom_aabb, korumalar.
  - 2. tur: tavuk iç içe (7, 10z) → katı/tavuk kaçınma. Düzeltme tur koşarken yapıldı (kural ihlali; tur karışık).
  - 3. tur (dondurulmuş 83f8ea19): 458/459 PASS; 43o tavuk gagası katıda → gövde orta+gaga+kuyruk (0ed4a387);
    15 `=people` bir kez çıktısız, CITYCHECK 24 bir kez sivil 7 (rastgele, ilgisiz, tekrarda temiz); parça 0 makine
    yeniden başlayınca z-fight taramasında kesildi → ayrıca koşuldu, 62 sahne temiz.
- Son durumda hayvanlı bölümler (31 × model ×2 + HAYVAN=0 ×1): 93/93 PASS; model yolunda hayvan bulgusu yok.
- Yükleme ölçümü ve rapor: `rapor.md` (6 bölüm).
- Açık: son düzeltmeden sonra tam paket baştan koşulmadı (ilgili bölümler ve hayvanlı bölümler yeniden koşuldu).

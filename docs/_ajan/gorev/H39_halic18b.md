# H39 — Bölüm 18B, Haliç: top mevzisi, sur ve gördüğü her şey (22 Aralık)

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). Bölüm 18B'de oyuncu Haliç surunun üstünde küçük topu doldurup Osmanlı'nın köprüsüne ateş eder.

## Neden
Sahibi bu sahnenin eski suruna bakıp "sur mesela kötü durmuyor mu burda" dedi. Surun top mevzisi (yüz, konsollu yol, iki kule, kapı) ve top Blender'da taş taş yeniden çizildi, doğru ışık toplamı takıldı; o bölüm güçlü. **Ama arkasındaki her şey hâlâ eski oyun:** düz turuncu kutu saray, soluk yandaki surlar, pastel kutu evler, şerit desenli su, boş ova. Bugünkü kareler `docs/_kanit_halic39/once/` (oyuncu, yan, boydan, kayik, disdan). Bu sahne yeni İstanbul'un ikinci örnek yeri olacak.

**Geçme notu:** aşağıdaki **sekiz karenin hepsi, iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Ulaşana dek sürdür; her tura yeni eleştirmen, yalnız tam boy kareye bakarlar, sürümü bilmezler. Kendin de her kareyi tam boy aç.

## Taban ve dosyalar
Dal `wip/halic39` (senin tek dalın); tabanı `wip/hareket37` + sur ve top:
- `scripts/chapter18b.gd`, `scripts/world/ist/{sur_aile,sur_18b_veri,tas_kit,dis_isik}.gd`, `scripts/level/look.gd`
- `assets/models/g/sur_b1/` (sur ailesi), `assets/models/g/top/` (toplar ve mevzi eşyası)
- Kare aracı `tests/_cevre/sur_kare.tscn`: `YALNIZ=<adlar> xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 res://tests/_cevre/sur_kare.tscn -- out=<dizin>`. Kameralar oyuncu, tas, yan, boydan, namlu, kayik, disdan. **İkisini sen ekle:** `sehir` (mevzinin arkasından şehre, göz boyu) ve `kopru` (topun nişan aldığı köprü başı, fov 35).
- Puanlanan sekiz kare: oyuncu, yan, boydan, namlu, kayik, disdan, sehir, kopru.

## Hazır parçalar (başka depo, yalnız okuma)
`git clone --depth 1 https://github.com/TradersEntertainment/mstrbought /root/ms` (genel). Önce `devir/ist3d/SARTNAME.md` (§0, §4–§7, §9, §11), `KARAR_1.md`, `KARAR_2.md` (ışık toplamı), `KARAR_3.md` + `KARAR_3_EK.md`, `BULUT_KOK.md`. Teslimler dallarda (`git fetch --depth 1 origin wip/<dal>` + `git archive FETCH_HEAD <klasör> | tar -x -C <dizin>`); ekipler sürüyor, arada bir yeniden al:

| Dal, klasör | Sana gereken |
|---|---|
| `wip/blender-atolye` `devir/atolye/` | Haliç deniz surunun düz kolu, kule, kıyı: **yandaki ve uzaktaki surlar** |
| `wip/ist3d-p11` `devir/ist3d/p11/` | çadırlar, otağ, ordugâh dizimi (`ordugah3d.gd`), **köprü** (`kopru.glb`), **gemi/kayık** (`gemi.glb`), sancak, duman |
| `wip/ist3d-p12` `devir/ist3d/p12/` | anıtlar: `tekfur.glb`, `blakherna.glb`, `pammakaristos.glb`, `khora.glb`, `galata_kulesi.glb` … yerleri `parcalar.json`, `uzak_yer.json` |
| `wip/ist3d-p4` `devir/ist3d/p4/` | evler (k0/k1/k2) ve uzak ev sayfaları |
| `wip/ist3d-p10`, `-p9`, `-p8`, `-p1` | ova zemini, ağaçlar, gök, malzeme sayfaları ve gölgelendirici |

Yükleyici ve çevirici bu deponun `wip/ist3d-oyun` dalında (`scripts/world/ist/ist3d*.gd`, `docs/_kanit_ist3d/`): oku, dosyaları `git show` ile al, **değiştirme**; eksiğini `docs/_kanit_halic39/geri_bildirim.md`'ye paket paket yaz.

## Yapılacaklar (sıra puanı en çok düşürene göre)
1. **Turuncu kutu** (`disdan`, `kayik`): `horn_world.gd _blachernae()` → `Blachernae.shell_parts(…, "palace")`. Yerine P12'nin Tekfur Sarayı ve Blakherna; aynı yer, gerçek ölçü. Çarpışma aynı kalır.
2. **Yandaki surlar** (`kayik` iki yan, `yan` sol): soluk ve başka bir taş dili. Mevzinin ailesiyle aynı taş, aynı kuşak, aynı ton; ek yeri görünmez. Yakın 60 m gerçek ağ, ötesi kademeli.
3. **Su** (`kayik`, `oyuncu`): eşit aralıklı şerit deseni, köpük ve yansıma yok. Haliç sakin sudur: iki üç ölçekte kırık dalga, göğün ve surun yumuşak yansıması, sur dibinde koyulma ve ince köpük, güneş yolu, uzakta sakinleşen yüzey. Suya saplanmış okların dibinde halka.
4. **Karşı kıyı ve ordugâh** (`oyuncu`, `boydan`, `kopru`): boş bej tepe, tek kalıp çadır, prizma ağaç. P10 zemini, P11 ordugâhı (öbek öbek, aralarında yol, at, ateş, duman, sancak), P9 ağaçları; ufukta katmanlı pus. Köprünün başı ve toplanan malzeme P11 ağıyla.
5. **Şehir** (`boydan` sağ, `sehir`): pastel kutu evler, boş çayır. P4 evleri + P9 ağaç ve bostan; anıtlar yerinde; tekrar okunmaz.
6. **Mevzide kalan eskiler:** beyaz-mavi çuvallar, tek tek fıçı ve sepetler, eski kılıç/yay tutan askerlerin arkasında duran ilkel eşya. `g/top/` içindeki yeni eşya diliyle değiştir; ilkel hiçbir şey kalmaz. Askerler ve yüzleri değişmez.
7. **Mevzinin kendi kusurları** (benim gözüm): sur yüzünde koyu akıntı lekeleri fazla ve birbirine benziyor; `disdan`daki iki yuvarlak gülle yarası taşa saplanmış düğme gibi (kırık taş, çatlak ve dökülmüş toz olsun); gölgede kalan yüzde kontrast düşük. Ailenin Blender kaynağı `wip/blender-atolye` `devir/atolye/`; oyuna alış betiği `mstrbought` `claude/vigilant-dirac-q0wd2q` dalında `devir/w21/sur/al_sur.py`.
8. **Işık bütünlüğü:** gök, güneş, gölge, pus ve sis bütün parçalarda aynı; hiçbir parça "ayrı oyundan gelmiş" görünmez.

## Dokunma
Topun doldurma/ateşleme/geri tepme mekaniği ve duman-alev efekti (`cannon_crew.gd`, `top_vfx.gd`, `gun_drill*`): ayrı bir iş, ana oturumda sürüyor; `chapter18b.gd`'de yalnız çevre kuran satırları değiştir. Karakterler, yüzler, replikler, sesler, denge, yürüyüş ve çarpışma aynı kalır.

## Ortam ve denetim
- Godot 4.4.1 linux (`github.com/godotengine/godot/releases/download/4.4.1-stable/`). İlk iş `--headless --import` (uzun, bellek yer; `assets/audio/voice` için geçici `.gdignore`, KAYDETME).
- Blender gerekirse `pip install bpy==5.3.1 numpy scipy pillow` (Python 3.13).
- Işık: gölge kuran ışık bu çizicide ayrı geçişte sRGB'de toplanır; `dis_isik.gd` düzeltir. ALBEDO ve EMISSION'a doğrusal değer yazma. Gölge eğimi 0,10 / 3,0.
- Başarım: `kayik` bugün 5.207 çizim, `oyuncu` 1.490. Hedef: hiçbir karede bugünkünden çok değil, `kayik` ≤ 2.500 (çoklu ağ, birleşik ağ).
- Paket boyu: bu dalın yeni varlıkları toplam ≤ 60 MB.
- Her gönderimden önce: PARSECHECK PASS; 18b, 18, 38o, 17o, 4b, 19, 29 `--autotest` PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0. Öbür Haliç bölümleri aynı kodu kullanır: ya orada da daha iyi görünür (kare ile göster) ya da onlara dokunmaz.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, Tripo ve ücretli hizmet, hazır model/fotoğraf; `assets/audio/**/*.import`, `_Color_*.jpg`, `*.glb.import` (kendi eklediğin modellerinki hariç), izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_halic39/durum.md`: ilk satır `# H39 durum: SÜRÜYOR` / `BİTTİ`; her adımda bir satır (UTC saat, ne bitti, puanlar, hâlâ kötü olan). Kareler `docs/_kanit_halic39/kare/turN/` (JPG, 1600×900). `rapor.md`: kökler, ölçüler, puan tablosu, dürüst "hâlâ kötü". Kaynak betikler `docs/_ajan/blender/halic/`. Sahte ölçüm yazma; kötüyse kötü yaz.

# B40 — Osmanlı bataryası: Urban'ın dev topunun mevzisi (22 Aralık)

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). 20. bölümde (Osmanlı yolu) oyuncu dev topu doldurup surlara ateş eder; 28o, 32o ve 37o'da aynı mevzide oynanır, kara surlu bütün bölümlerde uzaktan görünür.

## Neden
Topun ateşi, dumanı ve geri tepmesi baştan yapıldı ve güçlü. Ama iki kör eleştirmen aynı şeyi yazdı: "sahnenin geri kalanı daha ucuz bir oyundan". Mevzi bugün kodla dizilmiş ilkel kutular: **kuşatma mevzisinin zemini kaldırım taşı desenli tek levha**, sepet siperler birbirinin kopyası düz silindirler, barut fıçıları siyah silindirler, siperlik düz kalaslar, küp düz silindir, arkadaki çit iki ip. Hepsi tek işlevde: `scripts/level/land_walls.gd` `_great_gun_model()` (kızak ve namlu hariç hepsi senin) + `build_great_gun()` (çit). Bir kez doğru yapınca dört bölüm birden düzelir.

**Geçme notu:** aşağıdaki **sekiz karenin hepsi iki taze kör Opus 5.6 eleştirmenden ≥ 8/10** (10 = yüksek bütçeli canlandırma filmi karesi; 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz). Her tura yeni eleştirmen, yalnız tam boy kareye bakar, sürümü bilmez. Kendin de her kareyi tam boy aç. Aynı kusur iki tur üst üste yazılırsa ayar değil, o parçayı sıfırdan kur. Ortalaman iki tur üst üste 0,2'den az oynuyorsa cilayı bırak, en çok yazılan tek kusura git.

## Taban
Dal `wip/batarya40` (tek dalın). Tabanı `wip/hareket37` + Blender sur ailesi + `assets/models/g/top/` (küçük top, mevzi eşyası: fıçı, torba, kova, kepçe, gülle yığını, **gabion**) + `scripts/world/ist/{tas_kit,dis_isik,sur_aile}.gd`. Önce bunları kullan; eksiğini yap.
Başka depodan yalnız okuma: `git clone --depth 1 https://github.com/TradersEntertainment/mstrbought /root/ms` (genel). Oku: `devir/ist3d/SARTNAME.md` (§0, §4–§7, §9, §11), `KARAR_1…4.md`, `KARAR_3_EK.md`, `BULUT_KOK.md`. Teslimler dallarda (`git fetch --depth 1 origin wip/<dal>` + `git archive FETCH_HEAD <klasör> | tar -x -C <dizin>`):
- `wip/ist3d-p10` `devir/ist3d/p10/`: ova zemini, toprak ve yol sayfaları (oyunun zemin dili bu olacak)
- `wip/ist3d-p11` `devir/ist3d/p11/`: çadır, sancak, ordugâh dizimi, ateş ve duman
- `wip/ist3d-p1`: malzeme sayfaları ve `ist3d.gdshader` (KARAR 4 içinde)
- `wip/top-dokumhane` `devir/toplar/cikti/`: `mevzi_esya.*`; **dev topun yenisi `dev_namlu.*`, `dev_kizak.*` orada çıkacak** (başka ekip yapıyor, sen yapma; çıkınca al, tak, kendi karelerini onunla çek)
- `devir/blender/top/`, `devir/blender/toplar/`: taş, tunç, demir, meşe malzemeleri ve pişirme hattı (kopyalayarak geliştir)

## Yapılacaklar
1. **Zemin** (bugün `Props.solid(24 × 0,4 × 20)` "cobble"): sıkışmış toprak; topun altında kalın döşeme kalasları (kızak bunların üstünde 77 cm geri kayar, kayma izi ve gres), tekerlek ve ayak izi, saman, dökülmüş barut, kül, taş kırığı, kuru çamur; kenarları ovaya karışır, dikdörtgen levha gibi bitmez. Üst yüz y = 0 (± 3 cm), çarpışma levhası aynen kalır.
2. **Toprak dolu sepetler (gabion)** x ± 5,2…7,7, z −6,4, iki sıra üst üste: gerçek örme (dal geçişi okunur), üstünde taşan toprak ve ot, en az 4 ayrı biçim, ezilmiş ve ok saplanmış olanlar; aralarında toprak torba ve kazık. Siperin arkasında toprak tabya: mevzi boşlukta duran iki yığın gibi değil, kazılmış bir hat gibi görünsün.
3. **Siperlik** (`Screen` düğümü: menteşe y 4,3, z −6,5; en 7,4, boy 4,1; `rotation.x` 0 → 78° kalkar): kalın yontma kalaslar, dövme demir kuşak ve iri çivi, dış yüzde ok ve gülle yaraları, is. Direkler (x ± 4,25, 5,6 m), payanda, kiriş, makaralar, halatlar, bocurgat: gerçek geçme ve bağ; halat makaradan geçer, bocurgata sarılır, boşlukta bitmez.
4. **Barut deposu ve gülleler:** fıçılar (x −3,5, z 1,0…3,4), gülle yığını (x 4,4…5,2, z −1,2…0,3), zeytinyağı küpü (x −3,4, z −2), tapa sepeti, su fıçısı, kepçe ve harbiler, tente ya da deri örtü. Her şey yere basar, birbirine yaslanır, temas gölgesi vardır.
5. **Arkadaki çit ve seyirci hattı** (`build_great_gun`, z 11,6): ip çit yerine kazıklı halat, sırık, sancak; arkasında çiğnenmiş yol.
6. **Komşu bataryalar** (`siege_field.gd`, 20o'dan sağda solda görünenler): aynı parçaların sade kademesi; tek kalıp görünmesin.
7. **Tahta** (`chapter20o.gd _build_tally`: "BUGÜN · 7 ATIŞ"): yazı ve çizik düzeni aynı, kendisi gerçek tahta.

### Sözleşme (değişmez)
Düğüm adları ve yerleri: `Carriage`, `Pivot`, `Pivot/Muzzle`, `Screen` (makara/halat hareketi varsa `Screen`e bağlı). Çarpışma kutuları (`solids` listesi ve `build_great_gun`) aynen. Doldurma, ateş, geri tepme, efekt, replik, ses, kişilerin yeri ve denge değişmez. Barut torbası, tapa ve gülle alma yerleri `cannon_crew.gd`'den okunur: görünen eşya oyuncunun eğildiği yerde dursun. Kod yeni dosyada: `scripts/world/ist/batarya_kit.gd` (`class_name` YOK, `preload`); `_great_gun_model()`'de yalnız çağrı ve eski ilkellerin kaldırılması. Model yoksa eski hâl kurulur.

## Kare aracı ve sekiz kare
`tests/_cevre/batarya_kare.{gd,tscn}` yaz (`sur_kare` kalıbı; oyunun kendi 20o sahnesi: `SurSetSahne`, `make_day()`, komşu bataryalar açık). Yerler top köküne göre, metre, göz y 1,65, fov 72:
1. `kuyruk` (3,2; 7,5) → (0; 1,6; −4): oyuncunun ateş ettiği yer · 2. `agiz` (−3,0; −4,9) → namlu ağzı: doldurma yeri · 3. `siper` (4,5; −2) → siperlik ve sepetler · 4. `depo` (−1,2; 6) → fıçılar ve küp · 5. `boydan` (15; y 6,5; 3) → (0; 3; −5,5), siperlik açık, arkada sur · 6. `kapak` (9; y 3; 7) → (−1; 1,8; −8), siperlik kapalı · 7. `aksam` = `kuyruk`, 20o'nun akşamı · 8. `gece` = `boydan`, 32o'nun gecesi (meşale).
İlk iş: bugünkü sekiz kareyi `docs/_kanit_batarya40/once/` altına koy, iki eleştirmenle başlangıç notunu al. Gökteki karşı surun soluk ve oyuncak durması senin işin değil (başka ekip); kareyi ona göre kadrajlama, olduğu gibi çek.

## Ortam ve denetim
- Godot 4.4.1 linux (`github.com/godotengine/godot/releases/download/4.4.1-stable/`). İlk iş `--headless --import` (uzun, bellek yer; `assets/audio/voice` için geçici `.gdignore`, KAYDETME). Blender: `pip install bpy==5.3.1 numpy scipy pillow` (Python 3.13).
- Işık: gölge kuran ışık bu çizicide ayrı geçişte sRGB'de toplanır; `dis_isik.gd` düzeltir. ALBEDO ve EMISSION'a doğrusal değer yazma. Gölge eğimi 0,10 / 3,0. Kir ve is COLOR ile veriliyorsa geçiş kenarı dokuyla yırtılır (KARAR 4).
- Bütçe: mevzi (top hariç) ≤ 60 bin üçgen, ≤ 25 çizim; uzak kademe ≤ 4 bin, ≤ 3 çizim; paket ≤ 30 MB.
- Her gönderimden önce: PARSECHECK PASS; 20o, 28o, 32o, 37o, 26, 26o, 36 `--autotest` PASS, SCRIPT ERROR 0, VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, Tripo ve ücretli hizmet, hazır model/fotoğraf; `assets/audio/**/*.import`, `_Color_*.jpg`, `*.glb.import` (kendi eklediğin modellerinki hariç), izlenmeyen `.uid` kaydetmek; **denetim gevşetmek ya da susturmak**; KUTU (ilkel kutu/prizma/silindir görünen herhangi bir şey); havada duran herhangi bir şey; görsel indirim. `cannon_crew.gd`, `top_vfx.gd`, `top_tepme.gd`, `gun_drill*` ve küçük topa dokunma. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_batarya40/durum.md`: ilk satır `# B40 durum: SÜRÜYOR` / `BİTTİ`; her adımda bir satır (UTC saat, ne bitti, puanlar, hâlâ kötü olan). Kareler `docs/_kanit_batarya40/kare/turN/` (JPG, 1600×900). `rapor.md`: ölçüler, puan tablosu, dürüst "hâlâ kötü". Kaynak betikler `docs/_ajan/blender/batarya/`. Sahte ölçüm yazma; kötüyse kötü yaz.

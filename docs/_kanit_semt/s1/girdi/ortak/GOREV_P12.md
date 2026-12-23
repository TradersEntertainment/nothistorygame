# IST3D · paket P12 — anıtlar: Tekfur ve Blakherna sarayları, kiliseler, forumlar, Galata Kulesi (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453 İstanbul, nisan sonu, Godot 4.4.1, `gl_compatibility`, birinci şahıs). Yeni sur AAA düzeyinde: `girdi/oyun_disdan.jpg` (oyunun içinden). Aynı karede arkada duran **düz turuncu kutu** Blakherna Sarayı'nın bugünkü hâli. Şehrin bütün anıtları ya kutulardan ya da kaba hazır modellerden. Hepsi Blender'da kodla yeniden çizilecek.

Kaynaklar `girdi/` içinde: yerler ve ölçüler `ISTANBUL_YERLER.csv`, `ISTANBUL_1453.md`; bugünkü kurucular (`*.gd.txt`: ölçü, ayak izi, kapı ve tırmanma yerleri). Oyun ölçüsü gerçeğin yaklaşık yarısıdır (`k = 0.5`; her kurucunun kendi ölçüsünü esas al): **ayak izi, yükseklik, kapı ve basılan yüzeyler bugünkü çarpışmayla aynı kalır (±10 cm)**, yalnız görünüş değişir.

## İş (bu sırayla)
1. **Blakherna Sarayı** (`landmarks1453.gd.txt` `_blachernae_palace`: 26 × 16 × 14 m gövde + kule; 18B'de surun 35 m arkasında) ve **Tekfur Sarayı** (`kuzeybati_saray.gd.txt` `build_tekfur`): üç kat, tuğla ve beyaz taş almaşık örgü, kemer alınlıklarında geometrik süs, sütunlu zemin kat, kurşun/kiremit çatı, sarayın bir kısmı bakımsız.
2. **Ayasofya dış kabuğu** (kubbe, yarım kubbeler, payandalar, kurşun örtü, solgun kızıl-sarı sıva; 1453'te minare YOK, kubbede haç var), **Aya İrini**.
3. **Kiliseler:** Havariyun (beş kubbe), Pantokrator (üçlü), Khora, Pammakaristos, Studios (bazilika), Polyeuktos yıkıntısı; ayrıca üç genel mahalle kilisesi (küçük kapalı haç, tek nefli, yıkık).
4. **Forumlar ve sütunlar:** Konstantin sütunu, Theodosius (Tauri) sütunu ve zafer takı kalıntısı, Marcianus sütunu, Augustaion'daki Iustinianos sütunu ve atlı heykel; **Bozdoğan Kemeri** (tekrarlanan göz modülü + uç); **Hipodrom:** Dikilitaş, Örme Sütun, Yılanlı Sütun, sphendone, yıkık oturma basamakları.
5. **Bukoleon** (deniz cephesi, sütunlu balkon), Büyük Saray yıkıntıları, **Altın Kapı** (Yedikule; çift kule, üç kemer), **Galata Kulesi**.

## Nasıl
- Tek üslup: yeni sur. Taş ve tuğla sıraları gerçekten örülmüş (yüksek ağ → düşük ağa pişirme): kemer taşları, silmeler, pencere söveleri, kurşun levha dikişleri, sıva dökülmüş yerden görünen tuğla, su izleri, yosun, otlar. Düz tek renk yüzey YASAK. Kubbeler pürüzsüz (kenarı köşeli değil).
- Ortak modüller (kemerli pencere, sütun ve başlık, silme, kiremit ve kurşun parçası, tuğla kuşak) tek sefer yapılır, bütün anıtlar kullanır. Ortak atlas sayısı ≤ 6 (2048², renk + normal xy/pürüz/örtme), toplam ≤ 40 MB.
- Kademe: yakın (≤ 60 m) ≤ 18.000 üçgen (Ayasofya ≤ 35.000), orta (≤ 250 m) ≤ 3.500, uzak (ötesi) ≤ 400. Üçü aynı siluet ve ton (yan yana kareyle kanıtla).
- Çıktı: anıt başına `cikti/<ad>.glb` (`_k0`, `_k1`, `_k2` düğümleri; sıfır noktası bugünkü kurucununkiyle aynı, y = 0 zemin), atlaslar, `parcalar.json` (ad, kurucu işlev, ayak izi, tepe, üçgen, atlas). Yakın kademede kapı açıklığı gerçekten açık ya da kapalı kanatlı.
- **Kanıt (Godot'tan, 1920 × 1080, bugünkünün aynı karesi yanında; bugünkü hâli `girdi`deki kurucudan sade kutularla kurabilirsin):** her anıt 25 m'den göz hizası, 120 m'den, 500 m'den; Blakherna için 18B bakışı (surun 16 m önünden, 9,6 m yüksekteki yolun üstünden görünen üst iki kat); `gunduz`, `aksam`, `gece` (birkaç pencerede kandil).

Sıra: önce Blakherna + Tekfur; ikisi 8 alınca Ayasofya, sonra öbürleri. Her biten anıt ayrı teslimdir (hepsini bekleme).

## Kurulum
- Python 3.13 + `pip install bpy==5.3.1 numpy scipy pillow` (sistem Python'u 3.13 değilse `uv`). `mathutils`'ten önce `import bpy`.
- Godot 4.4.1 linux ikilisi: `https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`. Çizim: `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <proje> --rendering-driver opengl3`. Kendi küçük deneme projeni kur (oyun deposu gerekmez); `project.godot` için `devir/ist3d/ortak/ref/project.godot` + `renderer/rendering_method="gl_compatibility"`, `anti_aliasing/quality/msaa_3d=2`.
- Ortak dil ve hedef: `devir/ist3d/SARTNAME.md` §0, §4 (GUN tablosu: sabah, gunduz, duman, ikindi, aksam, gece, firtina), §9.4; `devir/ist3d/ortak/hedef_on_oyuncu.jpg`.

## Bilinen tuzaklar (ölçüldü)
- Compatibility çizicisi, gölgelendiricinin ALBEDO/EMISSION çıktısını sRGB sayar: `source_color` ile doğrusala çevrilen değer iki kez dönüşür. Örnek gölgelendiricideki `dog()`/`cik()` çiftini kullan ya da çıktıyı bilinen gri kartla sına.
- `hint_depth_texture` MSAA ile çalışıyor; `hint_screen_texture` pahalı. BC7 yok sayma: doku içe aktarması BC1/BC3. CUSTOM0 RGBA8'de yalnız x kanalı geçer.
- Gölge: güneş `shadow_bias` 0,10, `shadow_normal_bias` 3,0.
- Gerçek ekran kartı yok (yazılım çizicisi): kare süresini değil, doku okuma sayısı, üçgen ve çizim sayısını yaz.

- **Işık toplama:** `KARAR_2.md` zorunlu (gölgeli güneş ayrı geçişte sRGB'de toplanır; `is_l`, `T`, `Ti`, `poz`, `son`; çarpan katmanlarda `kat`). Çalışan örnek: `girdi/dis_isik.gd.txt`. Deneme sahnen glow + adjustment AÇIK olsun.
- Kabartmada parlama kumlanması: pürüzü normalin türeviyle büyüt (`dis_isik` içindeki örnek).

## Kurallar
- **Geçme notu 8/10**: üretimde görev almamış iki Opus 5.6 eleştirmen (kendi alt ajanların; yalnız tam boy kareye ve hedef karelere bakarlar) her karede en az 8 verene dek sürdür. Kareleri sen de tam boy aç. Kötüyse kötü yaz.
- Yalnız bu depo, yalnız `wip/ist3d-p12` dalı, yalnız `devir/ist3d/p12/` altına yaz. PR açma, başka dala gönderme, oyun deposuna dokunma. Tripo/ElevenLabs/ücretli hizmet, hazır fotoğraf ve hazır model yok. Zamanlayıcı kurma. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- KUTU YASAĞI (düz kutu, silindir, koni görünen hiçbir şey yok), HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL (surlarla aynı), görsel indirim yok.
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. .blend/EXR gönderme; tek dosya ≤ 8 MB; kareler JPG 1920 × 1080.
- `devir/ist3d/p12/durum.md`: her adımda bir satır (UTC saat, ne bitti, iki eleştirmenin puanı, hâlâ kötü olan). Bitince son satır `P12: BİTTİ`. Sahte ölçüm yazma.

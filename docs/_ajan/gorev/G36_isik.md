# G36 — Kişiler ve bütün oyun için doğru ışık (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453), Godot **4.4.1**, `gl_compatibility`. Sahibi dedi ki: "şu an karakterler çevreye de tam uymuyor olabilir karakter sonradan eklendi" ve sonra "karakterleri koruyup yeni ışık vermek evet". Yani: **yüzler, modeller, dokular AYNI kalır; ışık değişir.**
Kalite kapısı sahibinden: iki kör Opus 5.6 eleştirmen (kendi alt ajanların; kodu ve hangisinin yeni olduğunu bilmezler) oyuncunun gördüğü karelerde **en az 8/10** verene dek sürdür.

## Bulunan kök (ölçüldü, kesin)
Compatibility çizicisi **gölge düşüren** ışığı ayrı geçişte, ekran eğrisinden (Filmic + sRGB) SONRA ekler: ekranda `T(ortam) + T(güneş)`, doğrusu `T(ortam + güneş)`.
Boş projede mat levha: ortam 0,447, gölgeli güneş 0,796 → ekranda **1,000** (kırpık); gölgesiz (doğru) **0,851**; aşağıdaki düzeltmeyle **0,855**. Ölçüm betiği: `docs/_kanit_isik36/olc_toplama.gd` (sahneye tek Node3D + bu betik; 200×150 xvfb'de 1 dakikada biter).
Sonuç oyunun her yerinde: güneş gören yüz/taş beyaza yanıyor, ışık-gölge sınırı sert ve plastik, kişi mekâna yapıştırılmış gibi. Düzeltme `light()` içinde yapılabilir, çünkü `fragment()` iki geçişte de çalışır ve ortam payını bilir:

```glsl
varying vec3 is_l;                         // fragment: ortam + ışıma (doğrusal)
vec3 T(vec3 x)  { ... Filmic + poz + cik ... }      // tam kod olc_toplama.gd içinde
vec3 Ti(vec3 y) { ... tersi ... }
void light() {
	vec3 g = <ışık modeli: LIGHT_COLOR / PI * sarmalı lambert * ATTENUATION>;
	vec3 al = max(ALBEDO_dogrusal, vec3(1e-3));
	DIFFUSE_LIGHT += max(Ti(T(is_l + al * g) - T(is_l)), vec3(0.0)) / al;
}
```
Motorun ek geçiş kodu: önce sis `(1 − fog.a)`, sonra `exposure`, sonra ton eşleme, sonra sRGB, sonra `+=`. Gölge düşürmeyen lambalar taban geçişinde doğrusal toplanır (onlarda düzeltme YAPILMAZ; `light()` hangi geçişte olduğunu bilmez: gölgesiz lambada `is_l` zaten aynı toplamdadır → ayırt etmenin yolunu bul: ör. taban geçişinde ALBEDO/`is_l` bayrağı, `LIGHT_IS_DIRECTIONAL` + küresel "güneş gölgeli mi" değişkeni. Ölçerek kanıtla.)

İkinci bilgi: Compatibility `ALBEDO` ve `EMISSION` çıktısını sRGB sayıp doğrusala kendisi çevirir (`source_color` okunan doku ve `cik()`): bkz. `scripts/level/mekan_model.gd` `KOD_RENK` (`dog()`, `cik()`).

## Elindeki ağaç
Dal `wip/isik36`: ağız 9. tur kodu + ilk "yeni ışık" (`scripts/npc/kisi_isik.gd`; `GDERI_ISIK0=1` eski görünüş) + Blender mekânlarının yükleyicileri (modelleri bu dalda YOK, kendiliğinden eskiye düşer). `scripts/level/look.gd` güneş/ortam/gölge ayarlarının ortak yeri.
Kişi çizimi: `scripts/npc/g_deri.gd` (gövde malzemeleri), `g_deri_yuz.gd` (yüz gölgelendiricisi, `ShaderMaterial`), `g_deri_pisir.gd` / `hayvan_pisir.gd` / `world/ist/ordugah_kisi.gd` (kalabalık), `horse.gd`, `kavrama.gd` ve `player/esya_model.gd` (tutulan eşya), `player/hand_rig.gd` (oyuncunun elleri).

## İş
**A. Kişi gölgelendiricisi.** Tek aile (`scripts/shaders/kisi_*.gdshader(inc)`; `class_name` ekleme): gövde, yüz, el, tutulan eşya, hayvan, kalabalık aynı ışık işlevlerini kullanır. Bugünkü `BaseMaterial3D`'ler buna çevrilir (doku, renk, köşe rengi, metal, pürüz, saydamlık, çift yüz, kenar rengi korunur).
 1. Doğru toplama (yukarıdaki). `poz`, `beyaz`, ton eğrisi türü (oyunda çoğu Filmic/beyaz 1, poz 0,82–1,15; bir yerde AgX, bir yerde beyaz 8) küresel değişkenden gelir; Environment kurulunca/değişince tek yerden güncellenir (`Look` ya da küçük bir yardımcı; her bölümde elle ayar yok).
 2. Yarım küre ortam: üstten gök/tavan rengi, alttan zeminin sektirdiği renk (ortalaması bugünkü ortamla aynı; Environment'ın ortam rengi + zemin tonundan türetilir). Kişi, bastığı yerin rengini alsın: çimende hafif yeşil, taşta sıcak gri, gece mavi, mekân lambasında sıcak.
 3. Ten: sarmalı ve sıcak geçiş (kulak/burun/parmak kenarında hafif kızıllık), alın-burun parıltısı pürüzle; kumaş: kadife kenar, yün mat; metal: gök yansıması basit iki renkle. Boya gibi beyaz parıltı yok.
 4. Kendi gölgesi: şapka altı, çene altı, koltuk altı, etek içi için köşe başına ortam örtmesi (yüklemede ışın atarak pişir ve önbelleğe al; ağ önbelleği `g_deri_pisir.gd` kalıbı). Yüzde ağız/göz çevresine dokunma (yüz deformasyonu var; örtme yumuşak ve düşük frekanslı).
 5. Ayak altı temas gölgesi: gölge sapması ayağın altında ince ışık çizgisi bırakıyorsa yumuşak çarpan leke (yalnız yerdeyken, zemine yapışık; basamakta/otururken/atta yanlış yere düşmez).
**B. Bütün oyun.** `BaseMaterial3D` kullanan çevre (Props, Kit, IstSokak, SiegeField…) için ortak çevirici: malzemeyi tek ortak gölgelendiriciye çevirir (önbellekli; aynı ayarlı malzemeler tek malzeme) ya da `Look` içinde kurulumdan sonra ağacı gezip çevirir. MultiMesh, pişmiş ağ, saydam, ışımalı, su ve gök hariç/ayrı ele alınır. Önce ÖLÇ: bugünkü ve düzeltmeli kareler, kare süresi, malzeme sayısı.
   Kişi doğru toplanıp çevre yanık kalırsa ikisi yine uymaz: A ile B aynı sürümde açılır.
**C. Yeniden denge.** Doğru toplama güneşi koyultur: `Look`'taki ortak güneş/ortam/poz tek yerden yeniden ayarlanır. Hedef ekran değerleri (sRGB): güneşte açık taş 0,68–0,78, gölgede 0,28–0,38; güneşte ten kırpılmaz (en parlak 0,92); gece ay ışığında kişi okunur ama gündüz gibi değil. Bölüm bölüm elle ayar değil, ortak kural + gerekiyorsa sayılı istisna.

## Kapsam dışı (başka ekipler çalışıyor; dosyalarına YALNIZ malzeme satırı için dokun)
Ağız şekli ve dudak (`G35`), kol/ayak hareketi (`rig.gd`, `g_ayak.gd`, `kavrama.gd` hareket mantığı), Blender mekânları, yeni İstanbul kiti (kendi gölgelendiricisi aynı formülü alıyor: `is_l`/`T`/`Ti` adlarını aynı tut), toplar. Hitler eski bebek olarak kalır (yeni ışığı alır). Konuşma kamerası değişmez. Yüz dokuları ve modeller değişmez. Replik, denge, sahne düzeni değişmez.

## Kanıt
- Kareler oyunun içinden, oyuncunun kamerasından: 10a (Nihat, Fatih, iç oğlanı; açık hava güneş), 13 `city` (kalabalık), 26 (sur, gündüz savaş), 43o (Fatih, ova), 18b (sur üstü, deniz), 20 (gece mevzi), 17 `edirne_legend` (saray içi), 3 (büro, iç mekân). Aynı an, aynı kamera, önce (`GDERI_ISIK0=1` + eski çevre) / sonra; PNG'den yan yana.
  Kare alma: `tests/_agizR`, `tests/_karakter`, `tests/_cevre` ve `docs/_ajan` altındaki örnekler; xvfb + `--rendering-driver opengl3`. `--write-movie` MJPEG renkleri bozar: tek kareyi görünümden PNG al.
- Eleştirmene sor: kişi o ışıkta mı duruyor, ten canlı mı, taş/kumaş inandırıcı mı, yanan ya da çamurlaşan yer var mı, iki kişi aynı dünyadan mı. Her kareye ayrı puan. 8'in altındaki her kare için kök → düzelt → taze eleştirmen.
- Başarım: 26 ve 13'te kare süresi artışı ≤ %10 (aynı kap, art arda üçer ölçüm); üçgen/çizim sayısı artmaz.
- `tests/parse_check.tscn` PASS; `--autotest` ile 3, 10a, 12:nihat, 13=city, 17=edirne_legend, 20, 26, 43o PASS, `VISAUDIT`/`KAVRAMAAUDIT`/`YUZTASMA` yeni satır yok, `SCRIPT ERROR` 0.

## Kurallar
- KUTU YASAĞI, havada duran hiçbir şey yok, tek görsel dil. Denetim gevşetilmez, test susturulmaz. Görsel/model indirme yok; Tripo, ElevenLabs ya da ücretli servis yok.
- Yalnız `wip/isik36` dalına gönder; PR açma; main'e ve başka dallara dokunma. `docs/_kanit_isik36/` altına kareler (JPG ≤ 1600 px, toplam ≤ 25 MB) ve `durum.md` (her adımda saat, ne bitti, iki eleştirmenin puanı, hâlâ kötü olan). Bitince `G36: BİTTİ` + nasıl birleştirileceğini anlatan `BIRLESTIRME.md` (dokunulan dosya/satırlar; öbür ekiplerin dallarıyla çakışmasın diye değişiklikler küçük parçalı).
- Her doğrulanmış adımda kaydet ve gönder (kap kapanabilir). Uzun komutu arka plana al ve böl. Zamanlayıcı kurma. `git clean`, `.git` elle yazma yok. Yardımcı ajan serbest (Opus 5.6, en çok 4 aynı anda). Sahte ölçüm yazma; ölçemediğini "ölçülmedi" diye yaz.
- Geri dönüş yolu: `GDERI_ISIK0=1` bugünkü yayınlanmış görünüşü birebir vermeli (önce kareleri bununla alınır).

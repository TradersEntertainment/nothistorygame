# S2 yardımcı brifingi — 1453 Haliç semtlerini kurmak

Sen Haliç'in iki yakasındaki semtleri kuran ekipten birisin. Oyun: Godot 4.4.1, GDScript, birinci şahıs, 1453 İstanbul'u. İş: hazır kit parçalarını (taş-tuğla surlar, evler, tezgâhlar, ağaçlar) her semtin KENDİ kimliğiyle dizmek; semt, yazısı okunmadan karesinden tanınmalı. Türkçe yaz. Soru sorma; kararı sen ver, raporuna yaz.

## Önce oku (bu sırayla, ~10 dk)
1. Bu dosya baştan sona.
2. `docs/_kanit_semt/s2/GOREV_S2.md`: "Kimlik" tablosunda ve "Yer ve iş" tablosunda kendi satırların, "Eski dünyada kurma yolu", kabul ve yasak bölümleri.
3. `docs/_kanit_semt/s2/girdi/halic_kuzey.md` ya da `girdi/dis_kiyilar.md` içinde kendi semtlerinin maddeleri (grep ile bul; hepsini okuma).
4. Örnek betik `scripts/world/ist/semt/ozel_khora.gd`, dizim kitaplığı `scripts/world/ist/semt/s2_diz.gd`, sur giydirici `scripts/world/ist/semt/s2_sur.gd` + `ozel_halic_suru.gd` (Haliç surunun bütün dış yüzü ZATEN yeni dilde).
5. Parça listesi `docs/_kanit_semt/s2/arac/parcalar.txt` (ölçüleriyle) ve parça vitrini `$S/kare/vitrin/m1.jpg … m5.jpg` + tek tek `vitrin_*.jpg` (bak; ne neye benziyor bil).
6. Eski dünyada çalışacaksan `docs/_kanit_semt/s1/kanca.md`.

## Ortam (her Bash çağrısının başında)
```
cd /home/user/nothistorygame; S=/tmp/claude-0/s/545219986531/scratchpad
export VERI=$S/veri PYTHONPATH=$S/pyek IZGARA=$S/izgara DOK=$S/veri/dok PYTHONDONTWRITEBYTECODE=1
```
- Konumlar **v2 metresi**: x doğu, z güney; gerçek (e, n) metresinden x = e·0,35, z = −n·0,35. Parçalar 1:1 (bir ev ≈ 5 × 8 m).
- **Harita ve denetim** (1 sn): `python3 docs/_kanit_semt/s2/arac/denet.py <x> <z> <yarıçap> $S/harita/<ad>.png` → 10 m ızgaralı plan (bej boş arsa, gri yol, mavi su, turuncu ev, mor eser, ince çizgi eski katı kutular, mavi/yeşil senin parçaların, yeşil sayı kot). Dizimi haritadan yap, körlemesine koordinat yazma. `python3 …/denet.py "<SEMT adı>"` → çakışma listesi (IC eski katıya girmiş, YOL sokağı kapatmış, SU, BIRBIRI). Dizilmiş parçaların dökümü `$S/veri/dok/<semt>.json`'a her çekimde kendiliğinden yazılır.
- **Kare çek**: `SURE=560 docs/_kanit_semt/s2/arac/iste.sh out=$S/kare/<sen> kamera=<senin kamera dosyan> sec=<anahtar> [kare=g1,t60] [isik=gunduz,gece] [grup=v2|39o|19|…] [taze=1]` (Bash zaman aşımını 600000 ver). Ekranlı Godot TEK sunucudur, ekipçe paylaşılır; sıraya girersin. Kendi Godot'unu ekranlı AÇMA, `--import` ÇALIŞTIRMA. Betiğin (`ozel_*.gd`, `s2_*.gd`) her istekte tazelenir; `taze=1` yalnız `yer_*`, `profil_*`, `scripts/level/*` ya da oyun kodu değiştiyse. Eski dünya grubu bölüm adıdır; dünya değişimi ~60–90 sn sürer, aynı dünyanın karelerini topluca iste. Dünya baştan açmak pahalıdır: önce harita ve denetimle doğrula, bir seferde çok değişiklikle çek.
- Söz dizimi denetimi (ekransız, 40 sn): `$S/godot/godot --headless --path . res://tests/parse_check.tscn` (son satır PASS). İstekte `Parse Error` satırı da görünür.
- Kamera dosyası biçimi: `{"<anahtar>": {"g1": {"grup":"v2","e":…,"n":…,"h":1.7,"bak":[e,n],"bak_h":3,"fov":70}, "g2": …, "t60": {…"h":60…}}}`; `e, n` yerine v2 metresiyle `"x":…, "z":…, "bak":[x,z]` da yazılır. Kendi dosyan `docs/_kanit_semt/s2/kamera_<sen>.json` (t60 ve merkez hazır; `aday=1` isteği sokak noktası önerir). Eski dünya bölümü için `docs/_kanit_semt/s2/arac/cek.gd` `_bak`'a bak. g1, g2 göz yüksekliği 1,7 m; en az biri semtin anıtını GÖSTERMEZ; t60 60 m yukarıdan ~45°.

## Dizim dili (`s2_diz.gd`)
`var d := Diz.new("Balat", 31)`; `d.koy(parca, x, z, don, {…})`, `d.bitki`, `d.serp`, `d.ev` (temeliyle), `d.sira` (yol boyunca ev sırası), `d.sokak`, `d.sokaklar(x, z, yarıçap, tur)`, `d.meydan`, `d.duvar`, `d.tas_duvar`, en sonda `d.bitir(ebeveyn)`. Yön derece: 0 → ön yüz (+z) güneye, 90 doğuya, 180 kuzeye, 270 batıya. **Bütün ev, tezgâh, dükkân ve yüz parçalarının önü +z'dir.** Eski dünya: `Diz.bolge("Petrion", "petrion", tohum, zemin_y)` + `const DUNYA := "eski"`, konumlar bölge yerelinde; eski çizimi kapatmak `Diz.gizle(kok, ["Ev*"])` ya da kendi `scripts/level` dosyanda `layers = 0` (yalnız semt bayrağı açıkken; `visible = false` YASAK).
- Betiğin başında `const SEMT := "<geo.gd'deki yeni ad>"` ve `const PARCA := [kullandığın bütün parça adları]` (döngüde seçilenler dahil). `GIZLE := ["eser kimliği"]` eski v2 eserinin çizimini kapatır, çarpışması kalır: yerine aynı ayak izinde yeni parça koy.
- `carp: "ekle"` = katı yeni yapı (yalnız boş arsada; `ev` ve `duvar` kendiliğinden). Eski çarpışma kutularının üstüne yalnız görüntü koyarsan `carp: "yok"`.
- Var olan sıradan şehir evleri (haritada turuncu) S1'in işidir; yenisini S1 giydirecek. Sen boş arsaları, sokak döşemesini, meydanı, silueti, meslek kümelerini, bitkiyi, kıyıyı kurarsın. Kit evlerini boş arsalara koy ki göz hizasındaki kareye yeni dil hâkim olsun.
- Profil (`profil_s2a.gd`, `profil_s2b.gd`) ve yer kayıtları (`yer_s2a.gd`, `yer_s2b.gd`) ana ekibindir. Profilde değişmesini istediğini raporuna yaz. Yer kaydındaki bir parçayı kendi betiğine alıyorsan kimliğini (`önek*` olur) `docs/_kanit_semt/s2/yardim/devir_<sen>.txt`'ye satır satır yaz, sonra `python3 docs/_kanit_semt/s2/arac/yer_yaz.py` çalıştır, `taze=1` iste.

## Nasıl güzel olur
- **Kompozisyon:** kare = ön planda okunur bir küme (tezgâh, araba, kuyu, kayık…), orta planda sokak ya da meydan kenarı, arkada semtin silueti. Boş toprak düzlüğü en sık kusur: döşeme, kenarda ot, duvar dibinde yığın, gölge veren ağaç koy.
- Tekrarı kır: evleri 3–5 türden karıştır, aralık ve cephe çizgisini oynat, aynı parça yan yana iki kez aynı yönde durmasın. 60 m karesinde kışla sırası görünmesin.
- Semtin beş işareti (siluet, duvar ve çatı, zemin, meslek, bitki) karede SAYILABİLMELİ. Mesleği 2–3 kümeyle anlat, çöplük gibi serpme.
- Havada duran, yere gömülen, iç içe giren hiçbir şey olmayacak. Eğimde `ev` temel koyar; uzun parçayı `egik: true` yatır.
- **KUTU YASAĞI**: yer tutucu küp, düz renk levha, ikinci bir görsel dil yok. Parçası olmayan şeyi koyma ya da kendi ağını modelle: `s2_<ad>.gd` içinde, kit malzemesiyle (`Kit.ag("…").surface_get_material(0)`), pahlı ve ayrıntılı; toplam ≤ 1 MB, yeni doku yok.
- Dönem yasağı: minare ve cami, Eyüp türbesi, kavuklu mezar taşı, Yedikule, yalı, Fenerli konakları, Pammakaristos'ta Patrikhane, Balat'ta Yahudi mahallesi, sokak lambası, çini kubbe, lale, domates, mısır, patates.
- Bütçe: göz hizasında semtin payı ≤ 600 çizim, ≤ 1,3 M üçgen; bütün kare ≤ 6000 çizim, ≤ 5 M üçgen (CEK KARE satırında yazar).

## Kurallar
- Yalnız kendi dosyalarını yaz (listesi görevinde). Kanca dosyalarına (`semt_*.gd`), `s2_diz.gd`'ye, `s2_sur.gd`'ye, araçlara, başkasının `ozel_`'ine dokunma; eksik bulursan raporuna yaz ya da kendi betiğinde çöz.
- git komutu çalıştırma (kayıt ve gönderme ana ekibin). Silme, taşıma yok; `rm -rf`, `mv`, `cp -r` değişkenli yol yasak; süreç öldürme yok. Ücretli hizmet, internetten görsel ya da model yok; dışarıya hiçbir şey gönderme.
- Replik, ses, denge, karakter değişmez; çarpışma yalnız boş arsada eklenir; kapıların yeri değişmez; oyun koduna sınama kancası konmaz; denetimler susturulmaz.
- Üstünden geçilen yollar (oyuncunun yürüdüğü yer) yeni katıyla kapanmaz: `denet.py` YOL satırı 0 olmalı.

## Çalışma sırası: ÖNCE GENİŞLİK
1. Bütün semtlerinin haritasına bak, her semt için 5 işaretin nerede, hangi parçayla kurulacağını 3–4 satır planla.
2. Her semte ilk hâlini kur (siluet + zemin + 2–3 meslek kümesi + bitki + boş arsaya ev), kameraları seç, bir kez çek, karelere BAK, en kötü 2–3 kusuru düzelt. Sonra ötekine geç.
3. Bütün semtler ilk hâline varınca en zayıftan başlayarak ikinci tur.
4. Her semt sonunda `docs/_kanit_semt/s2/yardim/<sen>.md`'ye 3–6 satır: ne kuruldu, kare adları, kalan kusur, kendi puanın (1–10, dürüst; 8 = hazır oyunun gerçek ekran görüntüsü sanılır).
Bitince son mesajın en çok 300 kelime: semt semt durum ve puan, ana ekipten istenen, bilinen kusur. Ölçmediğini "ölçülmedi" diye yaz.

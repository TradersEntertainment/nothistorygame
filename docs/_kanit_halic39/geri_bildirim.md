# H39: yükleyici ve paketler için geri bildirim

18B'ye takarken karşılaşılan eksikler. Her satır "ne oldu, bu dalda ne yaptım, pakette ne düzelmeli" sırasıyla. Buradaki çözümler yalnız `wip/halic39` dalındadır; paketlerin kendisine dokunulmadı.

## Bütün paketler
- **Güneş enerjisi.** Paketlerin gölgelendiricileri güneş 2,344 kabulüyle ayarlanmış, 18B'nin sahne güneşi 1,25. Hiçbir şey yapılmazsa yeni parçalar mevziden koyu kalıyor. Burada her malzemeye `gunes_kat = 2.344 / 1.25` veriliyor. Yükleyici bu katsayıyı sahnenin güneşinden kendisi hesaplamalı.
- **Derinlik ters.** Bu çizicide derinlik dokusu ters: uzak = 0. "1 = uzak" sayan her gölgelendirici, nesnenin kenarında yanlış komşuyu seçiyor.
- **Tek kanallı görüntü.** `L8` dokuda gölgelendirici alfayı 1 okuyor. Aşınma ya da yol maskesi `RGBA8` olmalı, değer yalnız kırmızıda.

## Yükleyici (`wip/ist3d-oyun`, `ist3d*.gd`)
- Başsız çizici (`--headless`) çoklu ağın dönüşümlerini saklamıyor. Pişirme `xvfb` + `opengl3` ile yapılmalı; başsız pişen sahnede nesneler sessizce kayboluyor.

## P8 gök ve su
- `su.gdshader`: komşu derinlik `max` ile seçiliyordu; tekne, fıçı ve mazgal kenarında beyaz çizgi çıkıyordu. Ters derinlikte doğrusu `min`. Burada düzeltildi (`docs/_ajan/blender/halic/topla.py`).
- Listeli `cisim` yansıması tekneden kopuk bir kalas çiziyor. Burada liste boş verilip yansıma derinlikten okunuyor.
- Sur yansıması (`kiyi_duvar`) taşın kendi renginde, düz bir örtü olarak dönüyor: alçak gözde suyun yarısı çamur gibi. `su_yama.py` yansımayı koyultup göğe bakan dalga yüzleriyle bölüyor. Aynı yama 5–20 m yüksekten bakışta tek renk kalan yüzeye dalga sırtı ekliyor ve köpüğü duvarın düzlemine değil taş topuğun kenarına koyuyor.
- `gun.json`, P5'in güneş satırından eski; iki paket ayrı güneş veriyor.

## P9 ağaç
- `agac_boy` k0 ağına bağlı. Yalnız uzak kademe alınınca boy hesaplanamıyor.

## P10 zemin
- Arazi canlı kurulunca bölüm açılışını uzatıyor; üç kademeyi karo başına pişirmek de çok yer tutuyor. Burada kamera uzaklığına göre tek kademe seçilip pişirildi (`pisik/kiyi.scn` 9,9 MB, `pisik/sehir.scn` 3,3 MB).
- `kiyi` biçiminin su çizgisi yalnız z'ye bağlıydı, kıyı cetvelle çekilmiş gibi duruyordu. Burada x boyunca denize uzanan burunlar eklendi (`_kiyi_h`). Arazi paketi kıyı çizgisini kendisi kıvırmalı.
- Yol maskesi yukarıdaki `L8` sorunu yüzünden bütün zemini kahverengi yapıyordu.

## P11 ordugâh, köprü, gemi
- `ist_su_izi.gdshader` ve `gemi_su.json` pakette yok, betik ikisini de istiyor. Burada tekne ve fıçının su çizgisindeki kesiti ağdan okunup çevresine köpük şeridi seriliyor (`_su_halka`, `su_izi.gdshader`).
- Köprü tahtası, top kundağı ve adamların giysisi aynı kahverengi; top köprüde kayboluyor. `ist_esya.gdshader`'a `boya` ayarı eklendi, köprü ağarmış tahtaya çekildi.
- `ordugah3d.gd` yakın kademeyi (`_k0`) olmazsa olmaz sayıyor; alınmayınca parça boş kalıyor. Burada k1'e iniyor.
- Normal dokusunun uzantısı betikte sabit (`_nrk.png`). Boyu düşürmek için webp'e çevrilince betiği de değiştirmek gerekti; uzantı ayar olmalı.
- `oba` ve `yollar` canlı kurulamayacak kadar yavaş; pişirmek gerekti.
- Geminin burnu +x, oyundaki eski gemilerinki +z. Belgede yazmıyor.

## P12 anıtlar
- Ağlar ve dokular tek sahne için büyük. 60 MB sınırına sığması için dokular küçültülüp webp'e çevrildi, uzak anıtlarda uzak kademe kullanıldı.

## P1 malzeme sayfaları
- Katman dokuları dalda yok; yalnız gölgelendirici var. Kullanılamadı.

## Atölye (sur ailesi, `g/sur_b1`)
- **Temas yüzleri siyah.** Ortam kapanması taşlar üst üste dururken pişmiş. Oyunda komşusu olmayan yüz simsiyah kalıyor (başlık taşlarının ucu, basamak yanları). `acik_yuz.py` gerçek dizilişte her karanlık noktadan ışın atıp yalnız açıkta kalanı aydınlatıyor. Doğrusu, açık uçlu parçayı komşusuz pişirmek.
- **Pişirme delikleri.** Dokularda küçük siyah adacıklar var. `pisik_delik.py` dolduruyor.
- **Havada duran taşlar.** Yıkık kule tepesinde (`kule_tepe2`) iki taş kırığı hiçbir yere değmiyor. `havada_tas.py` kaldırdı.
- **4 cm boşluk.** Korkuluk taşlarının altıyla yol arasında boşluk var; alttan su görünüyordu. `_dip_dolgu` harç şeridiyle kapatıyor.
- Aileyi baştan almak yaklaşık 170 MB tutuyor. Yalnız değişen dokular işlendi.

## Oyunun ortak kodu (dokunulmadı, bildiriyorum)
- `g_deri.gd _gece`: ortam ışığı enerjisi 0,9 ve üstüyse karakterlere kalın siyah çizgi açılıyor. 18B'de enerji bu yüzden 0,85'te tutuldu. Eşik gece ile gündüzü ayırmıyor.
- `Vfx.dust` ve `spear_loop.gd` içindeki taş tozu küre parçacık. Suya düşen taşta krem renkli toplar gibi duruyordu; suda olanı `su_olay.gd` damla sıçramasıyla değiştiriyor. Karadaki toz efekti aynı.
- **Kalabalığın uzak kademesi.** `Crowd` pişmiş ağının sadeleştirilmiş kademelerinde UV korunmuyor; üçgenler atlasın başka yerinden renk çekip uzakta kırmızı beyaz lekelere dönüyor. 150 m ötesinde de oyuncak asker ağına geçiyor. 18B'de `uzak_kisi.gd` rengi köşeye yazıp dokuyu bırakıyor; model ve yüz aynı.
- **Ordugâhın sivilleri** (`side: "C"`) için kadro modeli atanmamış, eski bebek görünüyor. 18B'de hazır Osmanlı tipleri veriliyor.
- **Motor hatası (Godot 4.4.1).** `RenderingServer.mesh_get_surface(...)["lods"]` bozuk iç içe dizi döndürüyor; doğrusu `mesh.get("_surfaces")[0]["lods"]`.
- `hayvan_model.gd` toynak ışını çarpışma arar. Görünen zeminle çarpışma zemini ayrıysa hayvanı yerin altına indiriyor. 18B'de poz verilip `_process` kapatılıyor.

## Birleşik ağaç (`wip/birlesik42`)
- **Kişiler kıpkırmızı.** `scripts/shaders/isik.gdshaderinc` beş küresel değer, `isik.gd` bir küresel doku bekliyor (`is_t0`, `is_ust`, `is_alt`, `is_gun`, `is_sis`, `is_zemin`). Bunlar `project.godot`'un `[shader_globals]` bölümünde tanımlanır; bölüm `wip/isik36`'da var, birleşik dala taşınmamış. Tanımsızken her kişi düz kırmızı çiziliyor. Başsız koşular bunu göstermez (`isik.gd` başsızda kurulmaz), bu yüzden testler temiz görünür. Burada bölüm aynen eklendi; birleşik dala da girmeli.
- `isik.gd _renk_ayari` gündüz sahnesinin pus yoğunluğunu ve karşıtlığını değiştiriyor. Tonunu kendisi kuran sahne ("kendi_tonu" işareti, `look.gd` de tanıyor) dışarıda bırakıldı.

## P8 (30. tur)
- `su.gdshader` ekran dokusunu bir işlevin içinden okuyordu; bu çizicide derlenmiyor (`color_buffer undeclared`). Örnekler `fragment()` içinde alınıp diziyle taşınıyor.
- Parlama açıkken motor kareyi sRGB'den sonra dörtte bir parlaklıkta saklıyor. Ekrandan okunan renk ×4 yapılmazsa yansıma kapkara çıkıyor.

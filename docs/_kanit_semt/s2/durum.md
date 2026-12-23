# S2 · Haliç'in iki yakası — durum
**DURDU: 23 Aralık 2026, 19:15 UTC** (`DUR.md`: kota). Dalda `DEVAM.md` görünmeden iş yapılmaz; görününce önce `git pull`.

## Nerede kaldık (bu dosyayı hiç görmemiş biri için)
Bütün semtlerin **ilk hâli dizildi** (31 semt ve küçük tepe yerleri). Hiçbir semt henüz kör eleştirmene gitmedi, yani **kabul edilen semt: 0**. Bayrak `--semt=hepsi --semt-arsa=1` ile açılır; bayraksız oyun değişmez.
- S1'in KANCA 1c'si (P4 evleri, P10 zemin, P9 ağaç ve ot) 18:56'da birleşti. S1'in ondan sonraki 4 kaydı (sokak modülleri 6 m ızgaraya oturur, P11 çadırları) **birleşmedi**: ilk iş budur.
- Kareler `kare_son/` altında (960 × 540 taslak). `yeni_zemin/`: 19:00 sonrası, doğru zeminle (Galata ×5, zincir uçları, Kasımpaşa, kızak, Hasköy, Eyüp, Pera bağları, Haliç ucu, Balat, Fener, Ayakapı, Platea, Zeugma). `eski_zemin/`: öncekiler; P10 dokusu içe aktarılmadığı için **zemini beyaz**, kusur sayılmaz (Vigla, Venedik, Perama, Amalfi, Pisa, on tepe semti, Petrion, Blakhernai, Ayvansaray, bölüm kareleri).
- Yardımcıların kendi devir notları: `yardim/y1.md` … `y4.md`.

## Sıradaki üç adım
1. **Birleştir, denetle.** `arac/birlestir.sh`; `arac/ayris.sh`; sonra SEMTARSA'nın kalan 2 kalemini kapat: `Venedik_duvar1 × duvar3` ve `duvar2 × duvar5`. Neden: `s2_diz.gd` `tas_duvar` 18:50'den beri uçları yarım kalınlık uzatıyor, çarpışma kutusu da uzuyor. Çözüm: kutu uzatılmamış a–b arasından hesaplansın ya da iki duvar aynı `kimlik`i alsın.
2. **Bütün semtleri yeni zeminle çek** (önce tepeler: hiç çekilmediler): `iste.sh … isik=gunduz,gece kare=g1,g2,t60 taze=1`. Kendi gözünle ayıkla, kameraları dondur, `kamera_ana/y1…y4.json`'u `kamera.json`'da birleştir.
3. **Kör puan** (KARAR 10; `girdi/ortak/kor_set.py`, soru `girdi/ortak/ELESTIRI_SORUSU.md`): semt başına g1 gündüz, t60 gündüz, g1 gece, 1920 × 1080; her set iki taze eleştirmen. Ardından tanınma sınavı ve tam sınama listesi.

## Komutlar
```
export S=<çalışma klasörü> PYTHONPATH=$S/pyek IZGARA=$S/izgara DOK=$S/veri/dok PARCA=<mstrbought wip/ist3d-* ağaçları> PYTHONDONTWRITEBYTECODE=1 GODOT=$S/godot/godot VERI=$S/veri
pip install --target $S/pyek numpy scipy shapely pillow        # kap silindiyse
mkdir -p $S/veri $S/veri2 && tar -C $S -xzf docs/_kanit_semt/s2/arac/veri/izgara.tgz        # yerleşim ızgarası (yeniden üretmek: arac/izgara.tscn -- out=…)
$GODOT --headless --path . --import ; python3 docs/_kanit_semt/s2/arac/ithal.py               # eksik=0 olmalı, yoksa zemin beyaz çizilir
docs/_kanit_semt/s2/arac/birlestir.sh                                                          # S1'in dalını al
docs/_kanit_semt/s2/arac/sunucu.sh &                                                           # tek ekranlı Godot, çekim kuyruğu
docs/_kanit_semt/s2/arac/iste.sh out=$S/kare/x sec=petra,vefa kare=g1,t60 isik=gunduz kamera=docs/_kanit_semt/s2/kamera_ana.json taze=1
docs/_kanit_semt/s2/arac/basiz.sh res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1 > $S/arsa.txt; python3 docs/_kanit_semt/s2/arac/arsa_oz.py $S/arsa.txt
docs/_kanit_semt/s2/arac/basiz.sh SURE=1800 res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi [--semt-arsa=1]
docs/_kanit_semt/s2/arac/kaydet.sh ileti.txt <değişen betikler> docs/_kanit_semt/s2           # yer dosyalarını kayıttaki kitle yazar, gönderir
```
`kaydet.sh` yukarıdaki değişkenler yoksa sessizce yanlış yer dosyası gönderir (18:54'te oldu, düzeltildi). `arac/ek/` tek seferlik küçük araçlardır (yolları elle düzelt).

## Kör puan tablosu
Kör puan: **31 semtin hepsinde ölçülmedi**, tanınma sınavı da yapılmadı. Aşağıdaki sayılar kuran kişinin kendi tahminidir, kabul yerine geçmez.
| Öbek | Kendi tahminimiz |
|---|---|
| Tepeler (ana ekip, eski zeminli kare) | Aetios 7 · Aspar 7 · Zeyrek 6 (18:20 tahmini); Khora, Kaligaria, Petra, Pammakaristos, Havariyun, Vefa, Mese kuzey ve küçük tepe yerleri: puan verilmedi. Güçlü kareler: Kaligaria g1, Pammakaristos g1, Aspar g2, Aetios g1, Mese kuzey. Zayıf: Petra g1 ve g2, Kaligaria g2 |
| Y1 (eski zeminli kare) | Petrion bölüm 39o 8, v2 7 · Blakhernai v2 7,5, bölüm 30 8 · Ayvansaray puansız (dış yanı görülmedi) |
| Y2 | Galata iskelesi 8 · çarşı 7 · sur dibi 7 · Kastellion 7 · Neorion 6,5 (eski zemin) · kule 6 · Prosphorion 5 · Pera 4 · terk Ceneviz 4 |
| Y3 | Eyüp 8,5 · Hasköy 8,5 · Pera bağları 8 · Kasımpaşa 8 · Haliç ucu 7,5 · kızak 7,5 |
| Y4, öbek 7 (yeni zemin) | Fener 8 · Balat 7 · Ayakapı 7 · Zeugma 7 · Platea 6 |
| Y4, öbek 6 (eski kare, son hâli görülmedi) | Venedik 7 · Amalfi 7 · Perama 6 · Pisa 6 · Vigla 5 |

## Sınamaların son hâli
| Sınama | Sonuç |
|---|---|
| Ayrışma (`ayris.sh`) | 19:11 (Y3): 80 betik, hata 0. Sonrasında Y1 bir düzenlemeyi geri aldı; ondan sonra **koşulmadı** |
| PARSECHECK | 18:57 birleşmeden sonra PASS, 491 betik |
| SEMTARSA | **FAIL**, son koşu kutu 1733: ev 0 · yol 0 · alan 0 · konma 0 · su 0 · **yer 2** (yukarıdaki iki Venedik duvarı) |
| SEMTCARP, arsa kapalı | Y4'ün koşusu: eklenen 0 · silinen 0 · değişen 0 |
| SEMTCARP, arsa açık | benim eski koşum (saati yazılmadı): silinen 0 · değişen 0 (eklenen 1371); Vefa, Petra, küçük tepe yerleri ve KANCA 1c'den **sonra koşulmadı** |
| SEMTYUZ (eski dünya yüzleri) | Y2: üç bölgede **FAIL** (10g kötü 373, 19 kötü 61, 4b kötü 67) |
| Bölüm koşuları, bayrak kapalı | Y3: 2, 17o, 18, 31o, 10g, 27 PASS · Y1: 39o, 38o, 30, 30o PASS · Y2: 19, 19o, 29, 29o PASS · 4, 13: koşulmadı; 17 yarıda kesildi |
| Bölüm koşuları, `--semt=hepsi --semt-arsa=1` | Y3'ün altısı PASS (18:53–19:03) · Y1: 39o, 30, 30o PASS · 17, 19, 19o, 29, 29o son kodla koşulmadı. Y1 ve Y2'nin koşuları KANCA 1c'den **önce** |
| Bayrak kapalıyken oyun birebir aynı mı | Y2: **kanıtlanmadı**; 4b'de 1, 39o'da 21–22 satır fark (rastgele kayık ve kutu sırası gibi duruyor), son `horn_world.gd` düzenlemesinden sonra bakılmadı |
| Önbellek (kapalı→açık→kapalı), tur, sur, uçuş ve yürüyüş sınamaları, bağlayıcı satırların tamamı | **koşulmadı** |

## Bilinen kusurlar
- **Kara ot ve çakıl öbekleri** her v2 karesinde: S1'in `semt_ortu.gd`'si, `istek.md` 19:10 madde 0 (neden: güçlü şüphe, ölçülmedi).
- **Sokak modülü havada**: 6.846 modülün 233'ü 0,4 m'den yukarıda (ölçüldü, S1'in 6 m ızgara kaydından önce). Birleştirince `arac/ek/yolbak.tscn` ile yinele.
- **Avlu duvarı düz bej**, eski ordugâh çadırı, hayvan ve çit kara çizgili eski dil: S1'e yazıldı ya da onun sırasında.
- **Bozdoğan Kemeri** eski düz dokulu; ölçüsü ve istenen parça `istek.md`'de.
- **Galata iskelesi:** çarklı vinç suyun üstünde boşta duruyor gibi. **Hasköy g2, Pera g1:** orta alan boş.
- **Üçgen bütçesi** (kare ≤ 5 M): eski ölçüde Petra g2 8,4 M, Pammakaristos g1 5,5 M; yeni karelerde Platea g2 5,6 M, Pera bağları g1 5,6 M. `--semt=0` ile fark alınmadı.
- **Yükleme:** SEMTKUR 12–14 sn (makine yük altında), çoğu Haliç suru modülleri (16.309). S1 hücre başına birleştirip saklamayı istiyor; yapılmadı.
- **Hiç koşulmamış düzenleme:** Y3'ün 19:10 işi (`s2_kuzey.gd` hafifletme ve kuru taş baba, `ozel_pera_bag.gd`, `ozel_halic_ucu.gd` köprü parçaları); geri alma yolu `yardim/y3.md`'de.
- **17 kapısının** turuncu alınlığı ve kızıl kanadı açık semtte de eski dilde (`sea_walls.gd` `_build_gate`).
- **Ayakapı'da Theodosia'nın** apsisi güneye bakıyor, doğuya dönmeli (`yer_s2b`, `arac/yer_yaz.py`).
- **Kıyı ahşabı ve ağları koyu** (`s2_kiyi.gd` köşe renkleri; neden ölçülmedi).
- **Küçük tepe yerleri** (`ozel_tepe_kucuk.gd`: Pantepoptes, Lips, Polyeuktos, Kalenderhane, Markianos) yazıldı, **hiç görülmedi**.
- Çekim aracı, merceğe 4 m'den yakın *yürüyen* kişiyi o kare için gizler (`cek.gd` `_onumdekiler`); henüz denenmedi. Kanıt karelerinde böyle olduğu söylenmeli.

---

# Günlük
Saatler UTC, 23 Aralık 2026. Ölçülmeyen "ölçülmedi" diye yazılır.

## Kararlar (iki kol)
- **Sıra.** Kanca (S1, `wip/semt-omurga`) gelene dek: profil, yer verisi, kamera, bugünkü kareler, eski dünya düğüm listeleri, hazır parçalarla dizim denemesi. Deneme yükleyicisi `arac/` altındadır; oyuna bağlanmaz, kancanın yerine geçmez.
- **Semt adları** `halic_kuzey.md` §4'ün 21 adıdır (S1'in 1b-1 maddesi aynı listeyi kullanıyor). Bugünkü adlar da (Fener, Kariye (Khora), Zeugma (Unkapanı) …) aynı satıra bağlandı; ad düzelince bu eşlemeler zararsız kalır.
- **Yahudi evleri** (CSV "Pera tarafı"): yeri belirsiz, ayrı mahalle kurulmaz. Santa Maria Draperis ve Taşkızak tersanesi bilerek yapılmaz.
- **Gündüz ışığı** `gunduz_duman` satırıdır (dönüş −46/130, KARAR 7).

- **Kanca 1a alındı** (16:52, `ff705a1f6`). Yer kayıtlarını `arac/yer_yaz.py` üretir; `yer_s2*.gd` elle değiştirilmez. Kayda yalnız S1'in aldığı parçalar girer.
- **Zincir:** bugünkü `zincir` çarpışma hattı durur, çizimi 12 m'lik P17 dilimleriyle değişir (17 dilim, Galata rıhtımına dek). Eugenios kulesinden ve Kastellion'dan birer kol bu hatta bağlanır. Hat ile kule arasındaki uyumsuzluk böylece `--semt-yer` olmadan kapanır.
- **Kastellion'un yeri:** v2 (−103, −509), Galata deniz surunun güneydoğu köşesi. İlk düşünülen yer (rıhtımın batısı) bağlı filonun üstüne geliyordu; gemiler taşınmaz.
- **İskele mahalleleri boş arsaydı:** Venedik, Pisa/Amalfi ve terk Ceneviz iskelesinin yerinde bugün yalnız çıplak toprak var (eser ayak izi dairesi, eğim ≈ %25). `arac/arsa.py` eş yükselti boyunca sokak ve tek yanlı ev sırası diziyor: 52 + 65 + 30 ev, `carp:"ekle"`, `--semt-arsa` arkasında; hiçbir katıya, yola (≥ 1,6 m) ve suya (≥ 6 m) girmiyor.
- **Dönem notu:** v2'de `halic_yahudi` eseri Haliç kıyısında bir Yahudi mahallesi kuruyor (yeri tartışmalı, görev yazısı ayrı mahalle istemiyor). Yapıları Vigla'nın odun iskelesine çevrilecek.
- Aspar'ın bugünkü ayak izi (152 × 97) kalır.

## Kol A (eski dünya, Galata, kuzey yaka)
- 16:26 · `profil_s2a.gd`: 13 satır (Blakhernai, Ayvansaray, Petrion, Neorion, Prosphorion, Galata ×3, Pera bağları, Kasımpaşa, Hasköy, Eyüp, Haliç ucu). Puan: ölçülmedi.

- 16:50 · Zincir, Eugenios kulesi, çıkrık evi ve Kastellion ilk kez dizildi (deneme yükleyicisi, 960 × 540). Kendi gözüm: siluet ve zincir yazısız okunuyor. Kötü olan: komşu Haliç suru düz sarı levha; Kastellion'un kuzeydoğusunda bir geminin gövdesi hisara değiyor. Puan: ölçülmedi.
- 17:25 · Kancayla ilk kareler (960 × 540, `--semt=hepsi --semt-arsa=1`): 222 kayıt 0,34 sn'de dizildi. Zincir takımı yerinde. **Haliç suru giydiriliyor:** `ozel_halic_suru.gd` + ortak `s2_sur.gd`, P16'nın 3,1 m'lik taş modüllerini eski surun ölçüsüne örer; çarpışma ve merdivenler eskisi. P16 kayda girene dek kapalı kalır (`SEMT EKSIK`). Puan: ölçülmedi.

## Kol B (suru içi kıyı ve tepeler)
- 16:26 · `profil_s2b.gd`: 21 satır (Kaligaria … Pisa). Puan: ölçülmedi.

- 16:50 · Venedik, Pisa ve terk Ceneviz iskelesi: ilk ev sıraları (deneme). Göz hizasında dar Latin sokağı okunuyor; tepeden bakınca tek tip çatı sırası gibi, kırılması gerek. Puan: ölçülmedi.

- 17:27 · **Khora'nın ilk hâli** (`ozel_khora.gd`): taş-tuğla çevre duvarı, hücre sıraları, avlu döşemesi, badem ve kuru taş çit, sur dibinde ağıl ve mülteci sundurması. Kilisenin çevresi göz hizasında yeni dilde; doğudaki kır hâlâ boş. Puan: ölçülmedi (kendi gözüm 6,5).
- 17:27 · **Dört yardımcı genişlik turunda** (`YARDIMCI.md`): Y1 Petrion, Blakhernai, Ayvansaray · Y2 zincir uçları, Neorion, Galata · Y3 kuzey yaka, Pera tarlaları, Haliç ucu · Y4 Vigla … Zeugma. Tepeler (Khora, Kaligaria, Petra, Pammakaristos, Aspar, Aetios, Zeyrek, Havariyun, Vefa, Mese kuzey kolu) bende.

- 18:20 · **On tepe semti dizildi, bir kez çekildi** (960 × 540). Kiliseler P17'nin ölçüye uyan gövdeleriyle: Havariyun, Pantokrator, Petra, Pammakaristos, Khora, Tekfur, Vefa, Pantepoptes, Lips, Kalenderhane. Kendi gözüm: Aetios 7, Aspar 7, Zeyrek 6,5, Kaligaria 6,5, Havariyun 6, Pammakaristos 6, Petra 5, Vefa 5,5, Mese kuzey ölçülmedi. Kör puan: ölçülmedi. En kötü ortak kusur: eski kitin düz yeşil ağacı ve eski eşyası yeni dilin içinde (S1'e yazıldı).
- **Havariyun eni 0,62 ile dar, boyu 0,97:** tepesi bugünkü konma kapağına (47,1 m) denk gelir, caddenin kuzey kolu açık kalır. Kapak taşınırsa düzgün 0,66 yapılır.
- **Zemin:** S1'in `semt_yol.gd`'si (P15 döşemesi) açılınca benim `d.sokaklar`'ım susar; taş, çamur ve basamak ağırlıkları semt kimliğine göre profillerde. Meydan, avlu ve teras döşemesi benden.
- **Çakışma sınaması** (`semt_arsa`, bütün S2): ilk koşu ev 7 · yol 35 · konma 11 · yer 203; son koşu ev 6 · yol 20 · konma 4 · yer 36. Kapı henüz geçilmedi.

## Ortam notları
- **Çekim sunucusu** (`arac/sunucu.sh` + `iste.sh`): tek ekranlı Godot açık kalır, betik değişince yalnız o semt yeniden dizilir; taslak kare 5–7 sn. `arac/denet.py`: ızgaralı plan ve çakışma denetimi, 1 sn. `arac/parcalar.txt`: ölçülü parça listesi.
- Tam `--import` 16 GB'ta son evrede bellekten düşüyor; içe aktarma çıktıları o ana dek tamam. Sonraki küçük içe aktarmalar sorunsuz.
- `IST3DCARP`, `IST3DYUZ`, `IST3DKAPSAM` bu dalda baştan `FAIL kit kurulmadı` (P1 dokusu ve bölge ağları dalda yok). Taban budur; P6'nın kiti gelince yeniden alınır.

## Hazır olmayan parçalar (18:20 bakışı)
Polyeuktos'un ölçüye uyan gövdesi yok, eski hâliyle duruyor. Petrion caddesinin `petrion_*` evleri P4'te bekliyor (`istek.md`). P17'nin kilise takımı `ADAY` yazılmadan alındı; değişirse `birlestir.sh` yeniden çevirir.

S2: KALAN bütün semtler (kabul edilen 0; kör puan ölçülmedi). DUR notuyla 23 Aralık 19:2x UTC'de durdu; sürdürme: bu dosyanın başı.

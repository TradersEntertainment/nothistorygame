# S2 · Haliç'in iki yakası — durum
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

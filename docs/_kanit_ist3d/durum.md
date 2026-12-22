# P6 durum (yükleyici ve entegrasyon)

| UTC | Ne bitti | Puan | Hâlâ kötü olan |
|---|---|---|---|
| 17:55 | Kurulum: Godot 4.4.1, içe aktarma (8 dk 24 sn, exit 0); altı eski sınama ilk koşuda beklenen değerlerde | - | - |
| 18:20 | P0: sekiz kamera + akşam/gece (1, 2) + deneme sokağının iki karesi `once/`; çarpışma özeti tabanı | - | perf_run hâlâ koşuyor |
| 18:26 | Çevirici, birleştirici (109 düğüm, 11,9 MB), yükleyici, GÜN tablosu, 31o kesimi, tezgâh. `ist3d_carp`: tezgâhta fark=0; gerçek bölümde 10.914 şeklin hepsi kapalı = açık (dosya farkı 0) | - | P4 çıktı vermedi: evler P4'ün kendi üretecinden ARA; kesim 0,4 sn'lik takılma ölçüyor; `yuz` ve `kapsam` koşulmadı |

## Kararlar (şartnameden ayrıldığım ya da şartnamenin susup benim seçtiğim yerler)

1. **31o kesimi.** Şartname §6 eski çizim çağrılarını tek tek susturmayı söylüyor. Bunun yerine eski kod olduğu gibi koşuyor, sonra kitin kapladığı hacimdeki ÇİZİM kesiliyor (`ist3d_kes.gd`: üçgen – kutu kesimi, çoklu ağda örnek eleme). Sonuç aynı; kazanç: çarpışma, düğüm adları ve rastgele sıra değişemez, "parça eksikse eski görünüş" de kendiliğinden doğru (kesilmez).
2. **Birleştirme çevrim dışı.** Dilimleri `tools/ist3d/bolge.py` birleştirir; oyunda ağ işi yok. Dosyalar aile klasörü yerine `assets/ist3d/<bölge>/<ad>.res`.
3. **Işık.** Kişiler StandardMaterial: motorun güneşi ve ortamı bugünkü değerinde kalır, kit farkı `gunes_carpan` ile alır (kanal kanal, doğrusal). Böylece yüzler değişmez.
4. **Lamba.** Gölgesiz lamba ana geçiştedir, düzeltme istemez. Gölgeli lambanın `light_specular`'ı 0 verilir, gölgelendirici onu oradan tanır.
5. **Doygunluk/kontrast 1,12/1,08 kalır** (P1 1,00/1,00 istemişti; P5 tablosunu bu değerlerle ayarladı).
6. **Ara teslim.** `liste.json` eksik ya da `yer_tutucu` içeriyorsa oyun bölgeyi KURMAZ; yalnız sınama ve kare araçları `--ist3d-ara` ile kurar.
7. Yalnız 31o kiti kurar; 26 da FallenCity kullanıyor ama bu dalgada eski görünüşünde kalır.
8. **Lamba ve ateş.** Bölgedeki eski ateşlerin (caddede dört, tüten evlerde duman) yerinde kitinkiler var: aynı yer, aynı lamba (ff8a3a, 1,2, 5 m), P5'in alev ve puf dokusu (`ist3d_ates.gd`). `duman.json` gelmedi, hareketi ben kurdum.
9. **Kapsam tablosunda sahibi olmayan üç dikiş P6'nın:** sur dibi eteğinin havada biten kenarına şev, evlerin altına ve arkasına toprak karosu, koridorda çarpışmanın 9–26 cm yükseldiği iki duvar dibine toprak yığını, kapı eşiğinin altına toprak. Hepsi P5'in malzemesiyle, `tools/ist3d/bolge.py` içinde.
10. **`IST3DYUZ` nasıl okunuyor.** Duvar yüzü, kapı içi, ev ve zemin şartnamedeki sınırla ölçülür. Ayrı satırda, kendi sınırıyla yazılanlar: kule nişi ve mazgal yuvası (şartname "gerçek derinlikte" diyor; ≤ 60 ve ≤ 50 cm), silme kuşakları ve ev saçağı (duvar yüzü değil, oyuncunun üstünde; ≤ 55 cm), koridordaki yumruk boyu taşlar (≤ 11 cm; P3'ten istenmişti). Yan aralıkların görünmez sınır kutuları bugün de çizimsizdi, sayılmaz.

- 19:05 · Sınamalar tezgâhta: `IST3DCARP` PASS (178 kutu, fark 0). `IST3DYUZ` FAIL, 30 nokta: 20'si P2'nin denizliği (+3,4 cm), 9'u zemin derzi (−3,4 cm) ve taş üstü (+1,1 cm), 1'i kapı odası köşesi. Mor piksel 1/2/3/4/5/6: 56/0/0/0/8/1 (başta 644/762/0/0/1594/1150); kalan yer kulenin arka silmesi, kesimi düzeltildi, ölçülüyor. · perf_run tabanı `once/taban.txt`'te. · Gerçek bölümde ilk sekiz "sonra" karesi ve kapsam ölçümü koşuyor. · `assets/ist3d` (ağ 14 MB, atlas 82 MB) paketler bitince bir kez gönderilecek; o ana dek `tools/ist3d/yenile.sh` üretir.

- 19:50 · Gerçek bölümde kapsam (kamera 1–6, MSAA kapalı) mor=14: 13'ü kamera 1'de `yol_taban_sag` karosunun arazinin altına (−3,7 cm) inen çukuru, 1'i kamera 5. Karo tabanı −3,0'ın üstüne alındı, yeniden ölçülecek. İlk ölçüm 1.150'ydi. |x| > 27,9'daki eski komşu kule ayrı sayılıyor (`komsu=`, kamera 1/2/3: 226/626/228), çünkü kiti "kara" dalgasında; sınıra katılmıyor ama satırda görünüyor.
  P4'ün ara teslimi takıldı: 7 ev k0/k1/k2/_g, sancaklar, uzak sayfa; `yer_tutucu` kaldığı için oyun bölgeyi hâlâ kurmaz (yalnız `--ist3d-ara`). P5'in KARAR 3 EK satırı (`sis_bas` 15, `sis_renk`, `sis_ortam`) bağlandı: sis motorun derinlik sisinden, kit ve kişiler aynı ortamdan geçer.
  Tezgâh, bölümün ortamına eşitlendi (önceden poz 1,10, sis 0,0036 idi; ölçüleri o yüzden yanıltıcıydı). Güneş gölgesinin testere dişi `SOFT_HIGH` süzgeciyle giderildi; gerçek ekran kartındaki bedeli ÖLÇÜLMEDİ. Köz levhaları yuvarlak, sönen nokta oldu.
  Sınamalar: `IST3DCARP` PASS (fark 0, tezgâh; gerçek bölümde kesim değişikliğinden sonra yeniden koşulmadı). `IST3DYUZ` FAIL kotu=64, hepsi paket ağında: P2 pencere denizliği 55 nokta +3,8 cm ve 1 nokta −6,3, mazgal 4, zemin 7 +1,1 cm, kapı odası 1 köşe.

- 20:10 · **Deneme sokağı oyunda kuruldu** (`tests/_ist/ist3d_deneme.tscn`, `tools/ist3d/deneme.py`; oyuna girmez): P4'ün on sağlam evi v2 şehrinin gerçek sokağında, iki "önce" karesinin kameralarından. Karar: `deneme_sokagi.json`'daki çeşit numaraları bugünkü planla tutmuyor (aynı yerlerde başka evler duruyor). Bu yüzden on ev listedeki yerine, tabanı araziden alınarak konuyor; ayak izine giren on eski ev, damlarındaki tırmanma basamakları ve düz renkli sokak eşyası susuyor, yerlerine P5'in küp, sepet, çuval ve otları konuyor.
  Teslimler: P1 7cc7f635 (katmanlar S3TC bloklarına önden oturtuluyor, `yenile.sh` artık `otur.py`'yi de koşuyor), P2 bc9e69ae, P4 c3ae27e3, P5 5edd22b7 (ortam 0,90, güneş 2,05).
  Sınamalar (tezgâh): `IST3DCARP` PASS fark 0; `IST3DYUZ` FAIL kotu=9 (64'ten; 7'si P6'nın 1 mm kaldırmasıydı, geri alındı; 2'si P2 kule köşesi). Mor (MSAA'lı tezgâh) 0/0/0/0/9/1.
  Işık: tezgâh gerçek bölümle aynı yüzdelikleri veriyor. Ortamı 0,90'a çıkarmak zifiri yerleri açmıyor; nedeni P4 kapılarında kir ≈ 1 ile gök payı ≈ 0'ın çarpılması (`geri_bildirim.md`).
  Kit artık ortama `kendi_tonu` işareti koyuyor: oyuncu kaliteyi değiştirince ortak görünüm poz ve sisi ezmesin.
  perf_run 31o kitle: 39 ölçümde belleğe takıldı (iki koşu aynı andaydı), tek başına yinelenecek; o ana dek en yüksek 11.552 çizim / 12,96 M üçgen (kitsiz 11.677 / 12,95 M).
- 20:20 · **ara1** (`sonra/ara1/`, ARA KARE: kusurları bilinen, onaya sunulmayan kareler): gerçek 31o, sekiz kamera, kitli. Sürümler: P1 7cc7f635, P2 bc9e69ae, P3 c313d0d8, P4 c3ae27e3 (ara), P5 5edd22b7.
  Yüzde 1/5/50/95: 1: 9/28/111/195 · 2: 6/7/68/207 · 3: 7/11/57/154 · 4: 6/9/48/191 · 5: 16/37/148/201 · 6: 6/7/35/178 · 7: 6/10/118/192 · 8: 14/24/70/198.
  Çizim / üçgen (önce → ara1): 1: 1147/2,15 M → 1260/2,57 M · 2: 1114/2,22 → 971/2,17 · 3: 1284/2,56 → 1294/2,58 · 4: 1471/3,00 → 1470/3,07 · 5: 1549/3,22 → 1582/3,39 · 6: 1543/3,39 → 1550/3,36 · 7: 1728/4,14 → 1707/4,06 · 8: 1548/4,27 → 1547/4,03. Kamera 1 üçgende sınırın (+0,4 M) %5 üstünde, çizimde +113.
  `IST3DCARP` PASS fark 0 (tezgâh); `IST3DYUZ` FAIL kotu 2 (P2 kule köşesi; zemin düzeltmesi henüz yeniden ölçülmedi); mor: tezgâh 0/0/0/0/9/1, gerçek bölümde yeniden ölçülecek.
  Hâlâ kötü: P4 kapı, kepenk ve pencere içleri zifiri; `ev31_12` kırık duvar ucu ve `ev31_11` sıva kenarı makasla kesilmiş gibi; ateşin üstünde kiremit rengi duman topakları (P5); kamera 3'te yakın taşta ince yarık ve bulanık yüz (P2, P1).
- 20:22 · **ara1'e deneme sokağının iki karesi eklendi** (`9_deneme_goz.jpg`, `10_deneme_cati.jpg`; yüzde 1/5/50/95: 23/33/81/169 ve 16/34/92/222). On ev, küp, sepet, çuval ve ot kitin; sokak döşemesi, karşıdaki eski evler, ağaçlar ve koyunlar bugünkü şehrin. Kalkan evlerin arasına gerili çamaşır ipi ve bezi de susturuldu.
  Birleştirme: hep görünen küçük yer parçaları, etek otları, iki kulenin izleri ve sancakları tek düğümde: 140 → 120 düğüm.
  `IST3DCARP` PASS fark 0. `IST3DYUZ` FAIL kotu 2 (9'dan): sur, kule, niş, zemin ve kapı içi tam geçiyor; kalan ikisi P4 saçağı (55,1 cm, sınır 55) ve P3 kapı mili taşı (1,9 cm, sınır 1,55).
  Kamera 1'in üçgen fazlası P5'in is lekelerinden: leke başına 2.400–15.600 üçgen; P5'e yazıldı.
- 20:28 · **GOZ_ARA1 P6-1 çözüldü (tünelin ucundaki lacivert levha).** O, kapının önündeki yıkık köprünün çukuruydu; bugün onu 17 cm yüksek dış eşik gizliyor. P3'ün dış kapı tabanı 0'da olduğu için eşik kaybolmuştu (oyuncu da orada 17 cm havada dururdu). Taban çarpışma kotuna çıktı, önüne kitin kendi eşik taşları kondu.
  Sınamanın kör noktası kapatıldı: `IST3DYUZ zemin` 12 cm'den yüksek zemini moloz sayıp atlıyordu; dış kapıda artık 20 cm'ye kadar ve z 18,5'e kadar ölçüyor. Sonuç: 5.638 noktanın hepsi sınırda. Toplam kotu 2 (P4 saçağı, P3 mili).
- 20:46 · **31o otomatik koşusu kitle geçti:** `AUTOTEST PASS chapter=31o … err=0` (perf_run, tek başına, 56 ölçüm; `--ist3d=cadde --ist3d-ara`). En yüksek çizim 11.544 (kitsiz 11.677), en yüksek üçgen 12,955 M (kitsiz 12,950 M). Ortanca 2.091 / 2,24 M (kitsiz 1.707 / 1,98 M); iki koşunun ölçüm anları aynı değil, ortanca birebir karşılaştırma sayılmaz.
  En ağır anlar (≈ 11.500 çizim) örnek bölgeden değil, v2 şehrinin kendisinden: kitin payı orada görünmüyor. Uzak evlerin k2 + uzak sayfa payı şehre yayılınca ayrı satırda ölçülecek.
  **Altı eski satır kitle de tabanın aynısı:** SURSOZLESME PASS kalem=13 kesim=8 · SUROYUN nokta=519 havada=0 gomuk=0 katida=0 · WALKTHRU 7/7 · HALICSONDA carp=661 karma=3854034809 · MARMARASONDA carp=1837 karma=2250736444 · ESYATEST PASS.
  Takılan: P1 38640f8b (katman + otur yeniden), P2 0896f3ca, P5 a1054708 (yeni döşeme, bez, çuval). `IST3DCARP` PASS fark 0; `IST3DYUZ` kotu 2; mor (tezgâh) 0/0/0/0/8/1.
  Sakinlik §3.4, ara1 kareleri, sekiz tek taş kırpığı: ince ≤ 0,09 yedisinde (biri 0,091), orta ≤ 0,13 yedisinde (biri 0,156), iri ≥ 0,12 beşinde (0,054 · 0,107 · 0,107 kaldı). Yeni katmanla yinelenecek.
- 20:50 · **ara2** (`sonra/ara2/`, ARA KARE): gerçek 31o, sekiz kamera. Sürümler: P1 38640f8b, P2 0896f3ca, P3 c313d0d8, P4 c3ae27e3 (ara, evler değişmedi), P5 a1054708.
  Yüzde 1/5/50/95: 1: 9/29/117/195 · 2: 6/7/69/207 · 3: 7/13/58/154 · 4: 6/9/48/190 · 5: 15/38/148/200 · 6: 6/7/38/178 · 7: 6/10/118/191 · 8: 14/24/70/198.
  Çizim / üçgen: 1: 1233/2,61 M · 2: 1172/2,50 · 3: 1346/2,76 · 4: 1542/3,32 · 5: 1649/3,61 · 6: 1622/3,60 · 7: 1758/4,33 · 8: 1582/4,17. Önceye göre çizim +30…+100, üçgen −0,10…+0,46 M; kamera 1 sınırın (+0,4 M) üstünde.
  `IST3DCARP` PASS fark 0 · `IST3DYUZ` kotu 2 · `IST3DKAPSAM` gerçek bölümde FAIL mor=7 (14'ten): kamera 1'de 5 piksel (karo arasından arazi), kamera 5'te 2 (kapı altındaki eski ağ). Altlarına toprak serildi, yeniden ölçülüyor.
  Düzelen: tünelin ucundaki lacivert çukur, taş yüzünün mozaiği, döşeme, çuval, bez. Hâlâ kötü: P4 kapı ve kepenkleri zifiri, `ev31_12` ucu, kamera 4 sıva ağzı muşamba; P5 kiremit rengi duman; P2 yakın taşta yarık.
- 20:58 · **`IST3DKAPSAM` gerçek bölümde ilk kez PASS, mor=0** (altı kare ve puanlanmayan ikisi). Kalan 7 pikselin sahibi: 2'si kapı altındaki eski ağ (koridorun altına toprak serildi), 5'i `ZeminOrtu/Ortu_tas`, yani kameranın çevresine akan eski çakıl örtüsü. Örtü kendi ızgarasında aktığı için kesim onu yakalamıyordu; `Ortu` artık kitin alanına düşen örneği çizmiyor. Rastgele sıra aynı, bayrak kapalıyken değişen bir şey yok.
  `komsu=` 377 (kamera 2) ve 296 (kamera 3): bölge dışındaki eski kule kara_suru_16, 2,1 m taşıyor; kara dalgasında yenilenecek, mor sayılmıyor.
  Takılan: P2 69e574ee (yalnız `sur_kose05`), P5 6e5a1c40 (10. tur: yeni alev, duman, döşeme). `IST3DCARP` PASS fark 0 · `IST3DYUZ` kotu 2 (P4 saçak +55,1 cm, P3 kapı mil taşı) · tezgâh moru 0/0/0/0/6/1.
- 21:14 · **ara3** (`sonra/ara3/`, ARA KARE) + gerçek bölümde ilk **akşam ve gece** (kamera 1 ve 2). Sürümler: P1 38640f8b (katman), P2 69e574ee, P3 c313d0d8, P4 c3ae27e3 (eski evler), P5 6e5a1c40.
  Yüzde 1/5/50/95: 1: 10/30/115/196 · 2: 6/7/73/207 · 3: 7/16/64/158 · 4: 7/14/58/191 · 5: 19/40/143/200 · 6: 6/7/41/179 · 7: 7/13/110/190 · 8: 16/27/73/198 · akşam 1: 20/28/69/151, 2: 19/25/62/143 · gece 1: 6/7/36/107, 2: 6/7/44/111.
  Çizim / üçgen: 1: 1219/2,59 M · 2: 960/2,16 · 3: 1232/2,42 · 4: 1410/2,91 · 5: 1465/3,16 · 6: 1466/3,12 · 7: 1661/3,90 · 8: 1548/4,03. Kamera 1 önceye göre +0,44 M (sınır +0,4): P5'in yer lekeleri (181 bin üçgen) ve P4'ün kademesi bekleniyor. Kamera 1'in çizimi de önceden 72 fazla (1.147 → 1.219). Öteki yedisi iki ölçüde de öncenin altında ya da eşit.
  `IST3DCARP` PASS fark 0 · `IST3DYUZ` kotu 2 · `IST3DKAPSAM` PASS mor 0.
  **GOZ_ARA2'nin P6 payı işlendi.** (2) Kirin geniş lekesi gölgelendiricide yarıya indi. (3) Taş altındaki kalın siyah bandın kökü ağ ya da derz değilmiş: kapanma haritası yalnız güneş gören zemini yansıtıcı sayıyordu, gölgede aşağı bakan yüz yansımanın %2'sini alıyordu; gölgedeki zeminin gökten aldığı pay eklendi (`dunya_yaz`; hesap, ışın izlemeyle doğrulanmadı). Bant kayboldu, kilitli GUN satırı değişmedi. (4) "Fıçı" kapının dönme direği, P3'e yazıldı.
  Hâlâ kötü: P4 evleri (hepsi), akşam satırı koyu ve akşam dumanı kiremit (P5).

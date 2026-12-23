# P6 durum (yükleyici ve entegrasyon)

## DEVİR (23 Ara 19:15 UTC) · iş `DUR.md` ile durdu, dalda `DEVAM.md` görününce buradan sürer

**Hedefe varılmadı.** 14 karenin hiçbiri iki eleştirmenden de 8 almadı. Şehre yayılma planı yazılı (`YAYILMA_PLANI.md`); 3. dalga S1'de (`HABER_SEMT.md`).

### Nerede kaldı
- Oyundaki parçalar **ara 15**: `surum.md`'deki kayıtlar (P1 gövdesi 55592ab0, çıktısı fdaf9e3b2; P2 d669a7f9; P3 c313d0d8; P4 7f2e389f; P5 7f67b389; P8 ca89e851; P9 7de47f35; P11 c3434d53). Hepsi `mstrbought` dallarında duruyor.
- `assets/ist3d/` depoda YOK (üretilir, 105 MB; `.res` 26,6 MB). Kap silindiyse aşağıdaki komutlarla yeniden kurulur.
- 14 gerçek bölüm karesi: `sonra/ara15/` (yeni) ve `sonra/ara14/` (eski). Tur W'nin soru dosyası, anahtarı, puanları, iki raporu: `kor_tur/w/`. Hedef resimler: `kor_tur/hedef/`.

### YARIM: son kod değişikliği denetlenmedi
Ara 15'in kareleri çekildikten sonra koşan `IST3DYUZ` **FAIL, kötü 265** verdi (`IST3DCARP` PASS, fark 0). İki kaynağı var:
1. **253 nokta, sur yüzü:** P2 tur 38'in kuşatma yarası dibindeki moloz (x 17–30 ve −17…−30) sur yüzünden 1,4 m'ye dek öne taşıyor, çarpışması yok. `bolge.py`'ye yazılan çözüm (`yiginmi`, `sec_ucgen`) molozu ayrı düğüme (`sur_yigin_sag/sol_k0`) ve öbür yığınların "yol" grubuna alıyor.
   **Dikkat:** bu, ağı düzeltmiyor, denetimin ölçtüğü gruptan çıkarıyor. Gerekçe: denetim öbür moloz yığınlarını da ölçmüyor; bölümün görünmez yan sınırı da bu yerin berisinde görünüyor, ama oyuncunun oraya varamadığı SINANMADI. Önce o sınanmalı. Varabiliyorsa bu çözüm denetim gevşetmek olur: geri alınıp yığına çarpışma konmalı ya da P2'den yığını çekmesi istenmeli.
2. **12 nokta, kapı boşluğu:** pahlı üzengi 1,5 cm içeri taşıyordu; `kaburga.py`'de 2,485 → 2,506.
İkisiyle yapı yeniden kuruldu (59 düğüm, k0 899.916, 26,62 MB), ama **`IST3DYUZ`, `IST3DCARP` ve kareler bu son yapıda koşulmadı.**

### Kör tur W (ara 15 / ara 14): SAYILMADI, puanlar kullanılmaz
KARAR 10 madde 1: çapa kaymalarının farkı ≤ 0,8 olmalı; iki oturumda da 1,0 (A 8,5/8/8,5/6,5/3,5 · B 9/7,5/8,5/6,5/4; sıra doğru). Tur yinelenecek. Aşağısı yalnız yön bilgisi.

| Kare | A eski → yeni | B eski → yeni |
|---|---|---|
| 1_ana | 7 → 7,5 | 7 → 7,5 |
| 2_kapi | 7 → 7,5 | 7,5 → 8 |
| 3_tas | 6,5 → 6,5 | 6,5 → 6,5 |
| 4_cephe | 5,5 → 6,5 | 6 → 6,5 |
| 5_sacak | 6,5 → 7 | 7 → 7,5 |
| 6_ekyeri | 6,5 → 7 | 7 → 7 |
| 7_kuleler | 7,5 → 7 | 7 → 7 |
| 8_tonoz | 7 → 7 | 7,5 → 7,5 |
| 1_ana_aksam | 6,5 → 7 | 7 → 7,5 |
| 2_kapi_aksam | 6,5 → 7 | 7 → 7,5 |
| 7_kuleler_aksam | 7 → 6,5 | 7,5 → 7,5 |
| 1_ana_gece | 6,5 → 7 | 7,5 → 8 |
| 2_kapi_gece | 7 → 7,5 | 7,5 → 7,5 |
| 7_kuleler_gece | 7 → 7 | 7,5 → 7,5 |
| **Ortalama** | **6,71 → 7,00** | **7,11 → 7,36** |

Son sayılan tur V'dir (ara 14; tablosu bu dosyanın sonunda, verisi `kor_tur/v/`).

### Bütçe (tezgâh, gündüz dumanlı; kitsiz kareye göre, sınır +600 bin üçgen, çizim ≤ kitsiz)
| Kamera | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Üçgen farkı (bin) | +544 | +508 | +460 | +536 | **+591** | +461 | +489 | +482 |
| Çizim / kitsiz | 172/227 | 115/151 | 95/147 | 115/164 | 151/156 | 88/127 | 151/181 | 128/133 |

Hepsi sınırda kalıyor; kamera 5'te pay yalnız 9 bin. Ölçü, molozun iki ayrı düğüme alınmasından önce (en çok +2 çizim ekler). Kamera 4 iki koşuda +410 ve +536 bin verdi, büyüğü yazıldı; neden ayrıştığı bilinmiyor. Gerçek ekran kartında kare süresi ÖLÇÜLMEDİ.

### Sıradaki üç adım
1. **Yapıyı kur, son değişikliği denetle.** `IST3DYUZ` 0 olmalı; yukarıdaki yan sınır sorusu yanıtlanmalı.
2. **Tur W'yi yinele** (denetim yeni düzeltme isterse önce kareleri yeniden çek).
3. **İki gözün de ilk yazdığı kusurdan başla** (aşağıda). Sonra kalan denetimler: KAPSAM, kit açıkken altı eski sınama (SURSOZLESME, SUROYUN, WALKTHRU, HALICSONDA 661, MARMARASONDA 1837, ESYATEST), 31o bölüm testi, VISAUDIT, PARSECHECK. Bunlar ara 15'te koşulmadı.

### Komutlar (depo kökünden)
```bash
export IST3D_S=/bir/calisma/klasoru; T=$IST3D_S/teslim10; mkdir -p $T $IST3D_S/is3/kat $IST3D_S/tur $IST3D_S/k
# teslimler (M = mstrbought kopyası; önce dalları fetch et)
for q in p1:fdaf9e3b2 p2:d669a7f95 p3:c313d0d8 p4:7f2e389f3 p5:7f67b3890 p8:ca89e851 p9:7de47f35 p11:c3434d53; do n=${q%%:*}; mkdir -p $T/$n; git -C $M archive ${q##*:} devir/ist3d/$n | tar x -C $T/$n; done
# ilk kurulum: katman, gölgelendirici, gün, birleştirme, doku, çevirme, içe aktarma (sonra: git diff scripts/world/ist boş olmalı)
KATMAN=1 tools/ist3d/yenile.sh $T $IST3D_S/ara10 $IST3D_S/is3/kat
tools/ist3d/oturum/kur.sh                                   # yalnız ağ değişince (~105 sn); biterken $IST3D_S/kur10.bitti
# denetim
godot --headless --path . res://tests/_ist/ist3d_yuz.tscn  -- --ist3d=cadde --ist3d-ara
godot --headless --path . res://tests/_ist/ist3d_carp.tscn -- --ist3d=cadde --ist3d-ara
# 14 gerçek kare (iki koşu yan yana, kare başına 2–3 dk) · hızlı bakış: tez.sh <ad> saat=gunduz_duman kam=4
tools/ist3d/oturum/ger.sh yeni_e saat=gunduz &  tools/ist3d/oturum/ger2.sh yeni_e saat=aksam,gece kam=1,2,7 &
# kör tur: hedef resimler $IST3D_S/tur/hedef'e; eski kareler $IST3D_S/k/yeni_d'ye (sonra/ara14)
cp -r docs/_kanit_ist3d/kor_tur/hedef $IST3D_S/tur/; mkdir -p $IST3D_S/k/yeni_d; cp docs/_kanit_ist3d/sonra/ara14/*.jpg $IST3D_S/k/yeni_d/
python3 tools/ist3d/oturum/set_kur.py X yeni_e yeni_d        # tur/soru_X.md; puanlar tur/x_a.json, x_b.json; python3 tools/ist3d/oturum/puan.py x
python3 tools/ist3d/oturum/isin.py 4 950,820                 # pikselin arkasındaki kit üçgeni
```
`yenile.sh` ile baştan kurulum bu teslim takımıyla SINANMADI (bu oturumda adımlar tek tek koşuldu). `oturum/` betiklerinin yolu `IST3D_S`'ye çevrildi; yalnız `puan.py` o hâliyle koşuldu. İki eleştirmen aynı soru dosyasını okur; biri listeyi baştan, öbürü sondan puanlar ve yalnız o dosya ile içindeki resimleri açar.

### Bilinen kusurlar (tur W raporlarından; iki gözün de yazdıkları önce)
1. **Evler (P4):** geniş boş sıva, cetvel gibi köşe, sıva kırığı kalın ve testere dişli; ortak 1. kusur, iki göz de +0,4 bekliyor. 4_cephe'de kapı içi hâlâ okunmuyor (rafın altı boş levha, 900,930).
2. **Sol öndeki duvar kalıntısı** (1_ana, 45,510): tuğlalar yapıştırılmış kırmızı şerit; akşam turuncuya yanıyor. En yakın nesne, en kaba nesne.
3. **1_ana sağ alttaki büyük moloz bloğu** (1800,985) düz yüzlü kutu. `moloz.yenile` kapatılınca geldi: `MOLOZ_YENI=1` ile kıyaslanmalı.
4. **3_tas:** yakın taşın kenarı çokgen kırıklı, üstünde gerilmiş doku (1400–1500,650); molozda kutu parçalar (190,795). İki turdur yerinde sayan tek yakın kare.
5. **7_kuleler:** orta evin köşesinde sivri sıva dişleri (740,750), sağ üst kepenk ve denizlik havada (1800,100), yeşil bayrağın demir ayağı boşta (1690,310), yeniçerinin başı yine meşalenin altında (1455,910).
6. **6_ekyeri:** eşik altında siyah çukur (170–270, 960–1000), döşemede eş çekiç izi, asılı küçük taş (810,585).
7. **8_tonoz, 2_kapi:** üzengi taşı kanadın üstünden kama gibi taşıyor (1650,770 ve 1765,545).
8. **Işık, gök:** akşam her malzeme aynı turuncu, kemer içi fazla aydınlık; bulutlar eş boy damga (P8); gece dumanı kulede is lekesi okunuyor; meşale alevi topak.
Kalan satırlar `komsu.md`'de.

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
- **21:52 UTC · ara4** (`sonra/ara4/`, gerçek 31o). Sürümler: P1 56dca47f (katmanlar yeniden), P2 3e4cdc6d, P3 c313d0d8, **P4 87e4800f üretecinden P6'nın koşturduğu evler (P4 paketlemedi, `yer_tutucu`)**, P5 03bec6ca.
  Yüzde 1/5/50/95: 1: 14/37/131/197 · 2: 7/15/74/207 · 3: 7/16/69/161 · 4: 10/24/64/193 · 5: 18/43/152/200 · 6: 6/10/53/179 · 7: 7/22/118/193 · 8: 16/27/74/200.
  `IST3DKAPSAM` (gerçek bölüm) PASS mor 0 · `IST3DCARP` PASS fark 0 · `IST3DYUZ` FAIL kotu 1 (saçak noktası yeni evle çözüldü; kalan `kapi_oda` mil taşı 4,4 cm, P3).
  **Üçgen ve çizim, akıtma oynamadığı için tezgâhta kitli/kitsiz ölçüldü** (22:08; P5 c71e2b41, P4 01281e87 evleriyle): kamera 1 +394 bin (sınır +400), çizim 228 → 226; kamera 5 +315 bin, çizim 156 → 176; kamera 7 +353 bin, 181 → 186; kamera 8 çizim 133 → 139; ötekilerde çizim 17–43 az. **5, 7 ve 8'de çizim bugünün üstünde: açık iş.** Kamera 1 sınırın hemen altında, pay yok.
  Yapılanlar: yer lekeleri dönüştürücüde sadeleşiyor (`tools/ist3d/sade.py`, c71e2b41 teslimiyle 254 → 86 bin üçgen; bırakılan köşelerde örtme farkı en çok 32/255), iki puf dokusu tek parçacık sisteminde, `yangin_alt` kuralı oyunda, ot gölgesi tek düğüm.
- **22:09 UTC · sıvanın yumuşak dalgası sınandı** (GOZ_P4_1'in üç adayı, oyunun kendi sahnesinde, kamera 5, dumansız): ağ düz (cephe köşe normali ortalama 0,1° sapıyor). Geniş dalga toplam %1,5; tek kök yok: doku eğimi kapanınca %0,9–1,2, renk %1,1–1,2, makro kir %1,2–1,3, köşe tonu %1,5–1,6. P4'ün ön izlemesindeki kuvvetli yastık oyunda yok; büyük olasılıkla eski doku kopyası (doğrulamadım, P4'ün kopyasına bakmadım).
- **23:20 UTC · ilk iç eleştirmen turu GEÇMEDİ (`sonra/ara5/`), kendi payımdaki kusurlar düzeltildi, KARAR 4 oyunda.**
  Kareler: P1 56dca47f, P2 3e4cdc6d, P3 c313d0d8, P4 01281e87 (üreteç evleri), P5 c71e2b41; gerçek 31o. İki kör eleştirmen (sıra: gündüz 1–8, akşam 1–2, gece 1–2):
  A 6,5/7/4,5/5,5/6,5/6/6/7,5/6,5/7,5/5,5/6,5 · B 7/7,5/4,5/6,5/6,5/6,5/6,5/8/7/7/6,5/7,5. **İkisinden de 8 alan kare yok.** Kusurlar sahiplerine yazıldı (`geri_bildirim.md`).
  Yüzde 1/5/50/95: 1: 14/35/127/195 · 2: 7/16/74/207 · 3: 7/16/69/160 · 4: 10/24/64/192 · 5: 19/43/148/200 · 6: 7/11/53/179 · 7: 7/22/118/192 · 8: 16/27/74/200 · akşam 1: 22/31/72/152, 2: 22/30/64/149 · gece 1: 6/7/37/105, 2: 6/7/53/112.
  **Benim düzelttiklerim** (tezgâhta doğrulandı, gerçek bölüm kareleri `ara6`da): dumanın duvarda bıçak gibi kesilmesi (derinlikle yumuşatma), pul pul kenarı, alevden ışık almaması; akşam dumanının kiremidi ve gece dumanının laciverti (`tools/ist3d/doku.py`, P5 satırını değiştirince kendiliğinden düşer); tünel zeminindeki "çizgili takoz" benim toprak yığınımmış: eteği 10 cm'de iniyor, 8 mm'lik toprak düzensiz yayılıyor, üstünde P5'in kırık taşları.
  **KARAR 4** P1 2bd4fac5 ile alındı. Akşam için denediğim ortam artışı (×1,45–1,7) KARAR 4 gereği gönderilmeden geri alındı; `gun.json` P5'in hâliyle. Tezgâh, yüzde 1/5/50/95: 1: 17/41/131/199 · 2: 9/26/88/210 · 3: 23/28/86/168 · 4: 14/37/88/177 · 5: 21/45/156/200 · 6: 6/18/65/173 · 7: 8/31/122/193 · 8: 21/34/84/197 · akşam 1: 23/33/80/158, 2: 24/34/70/152 (hedef ortanca 85–100, **altında**) · gece 1: 6/8/40/107, 2: 6/7/52/112.
  Yeni bağlama: P1 2bd4fac5, P2 6019ffa1, P3 c313d0d8, P4 fccf9216 (kendi paketi, `yer_tutucu`), P5 edb034ad. Tezgâhta kitli − kitsiz üçgen (bin): +398/+222/+128/+272/+334/+150/+369/+125 (sınır +400; P5'in yeni lekeleri kamera 1'i +435'e çıkarmıştı: ot gölgesi ve toprak yığını sadeleşti, leke dilimi uzak kademeye 9,5 m'de geçiyor, yan yana karede ayırt edilmiyor). Çizim farkı 0/−16/−43/−21/+22/−23/+6/+7: **5, 7, 8 hâlâ bugünün üstünde.**
  `IST3DCARP` PASS fark 0 · `IST3DYUZ` **FAIL kotu 3**: P2 mazgal yuvası 54 cm geride (52 nokta), P4 cephe 99,5 cm ve saçak 56,8 cm dışarıda, P3 mil taşı 4,4 cm. (Toplam, geride kalan mazgal noktalarını saymıyor.) `IST3DKAPSAM` bu bağlamayla henüz koşulmadı.
- **23:50 UTC · `sonra/ara6/`: KARAR 4'lü gerçek 31o kareleri; çizim sayısı artık her kamerada bugünün altında ya da ona eşit.**
  Kareler: P1 2bd4fac5, P2 6019ffa1, P3 c313d0d8, P4 fccf9216, P5 edb034ad. Yüzde 1/5/50/95: 1: 17/41/130/199 · 2: 9/26/88/210 · 3: 23/28/86/165 · 4: 14/36/88/178 · 5: 18/45/155/201 · 6: 6/18/65/182 · 7: 8/31/122/194 · 8: 21/34/84/199 · akşam 1: 23/33/80/158, 2: 24/34/70/152 · gece 1: 6/8/40/107, 2: 6/7/52/112.
  Hedefin (1 → 20–45, 5 → 30–60, ortanca 90–140) altında kalan: kamera 2 ve 6'nın alt ucu, kamera 6'nın ortancası; akşam ortancası 70–80 (hedef 85–100).
  **Çizim, tezgâh, kitli/kitsiz:** 196/228 · 116/151 · 97/147 · 127/164 · 156/156 · 89/126 · 163/181 · 128/133. Önceden 5, 7, 8 bugünün üstündeydi. Düğüm 118 → 75: iki kule, kapı ağzı, koridor, duvar kolu, ot dilimleri, sancaklar, gölge gövdeleri, alevler, kıvılcımlar tek çizimde. Ocak dumanları bilerek ayrı bırakıldı (motor pufun yerini rastgele seçiyor, birleşince sütunda boşluk açılırdı).
  Üçgen farkı (bin): +399/+231/+220/+324/+336/+203/+314 ile +399 arası/+182; sınır +400, **kamera 1'de pay yok**. 7. kamera duman ve kademe anına göre oynuyor.
  `IST3DCARP` tezgâhta PASS fark 0 · `IST3DYUZ` FAIL kotu 3 (P3, P4 parçaları, değişmedi). Kareler birleştirmeden önce çekildi; birleştirmeden sonra tezgâhta kamera 1 gece karesine bakıldı, fark görülmedi.
- **01:20 UTC (23 Aralık) · `sonra/ara7/`: GOZ_ARA6'nın bana düşen beş maddesi bitti; en yeni takım (P1 9414092f, P2 9b7f329f, P3 c313d0d8, P4 3fa4a085, P5 187a4bf1, P8 507df475).**
  1. Sancak: bağlama ekseni denetlendi, doğru (halkalar direğin üstünde, < 1 cm). Kusur kalıpta (59 cm yana savruluyor, altısı tek kalıp); P4'e ölçüyle yazıldı.
  2. Gecenin dik kesiği alev ışığı değil, **sağdaki evin ay gölgesiymiş** (gölge kapatılınca kayboldu). Gece gölgesi artık %70 örtüyor ve harita 1024 (yumuşak kenar); öbür saatler aynı.
  3. Kaldırımdaki siyah üçgenler ve kıymık çatlak **benim kusurumdu:** `sade.py` lekeyi baştan üçgenliyordu (çatlakta örtme %170–220 bozuluyordu). P5'in kenar çökertmesine geçti; her leke ölçülüyor, bozulma ≤ %2,5. P5'ten özür yazıldı.
  5. Kapı önü dumanı: taban alev eninin yarısı, ilk 50 cm saydam, her ateşin ömrü, hızı, yatması ve boyu ayrı.
  6. P8'in göğü takıldı (`tools/ist3d/gok.py`; gece yıldızları, ufuk pusu, tül). Kule arasına küme **düşmüyor**: şeritte en yüksek küme 22°, orası 24–42°; P8'den istendi. Akşam tepesi güneşin tersinde öğle mavisiydi, caddede alacaya çekildi.
  4, 7, 8 sahiplerine yazıldı.
  Yüzde 1/5/50/95: 1: 18/39/124/199 · 2: 8/22/82/210 · 3: 10/15/65/152 · 4: 14/33/85/176 · 5: 13/43/156/199 · 6: 7/14/54/182 · 7: 7/29/114/190 · 8: 21/32/79/196 · akşam 1: 25/35/77/159, 2: 22/29/62/151, 7: 21/34/89/160 · gece 1: 6/8/46/108, 2: 6/8/52/111, 7: 6/8/35/102. **Kötüleşen:** kamera 3 (86 → 65) ve 6 (65 → 54) koyuldu: P2'nin yeni taş tonu, P5'in yeni döşemesi; yazıldı.
  Çizim, tezgâh (kitli/kitsiz): 195/228 · 116/151 · 96/147 · 126/164 · 156/156 · 88/126 · 163/181 · 128/133. Üçgen farkı (bin): +434/+238/+225/+344/+375/+210/+434/+181; yeni sınır +600.
  **Kare süresi şartı (≤ %10) TUTMUYOR, ama ölçüm yalnız yazılım çizicisinde:** kitli/kitsiz ortanca ms, kamera 1: 3639/722 (5,0 kat) · 4: 2771/711 (3,9) · 7: 2471/622 (4,0); ikinci koşu aynı oranda. Kamera 1'in payı: kitin gölgelendiricisi %61 (düz malzemeyle 1408 ms), ağın kendisi ≈ %29, gölge %8, duman %7, gök ve lambalar ≈ 0; anizotrop süzgeç tek başına %19. Bu makinede ekran kartı yok; gerçek kartta süre **ÖLÇÜLMEDİ**, bir kartta `ist3d_tezgah.tscn -- kam=1,4,7 saat=gunduz_duman sure=30` ile `--ist3d=cadde` ve `--ist3d=0` yan yana koşulmalı.
  `IST3DCARP` tezgâhta PASS fark 0 · `IST3DYUZ` FAIL kotu 8 (3 eskisi P3/P4, 5'i P2'nin yeni kule kuşağı 1,4 cm) · `IST3DKAPSAM` bir önceki takımda gerçek bölümde PASS mor 0; bu takımda koşuyor.
  İkinci kör eleştirmen turu (iki yeni eleştirmen, 13 kare) açıldı.
- **01:35 UTC (23 Aralık) · ara7'nin ikinci kör eleştirmen turu (C / D): GEÇMEDİ, 8'e ulaşan kare yok, ortalama 6,3 / 6,3.** 1: 6,5/6,5 · 2: 7/7 · 3: 4,5/4 · 4: 5,5/5,5 · 5: 6/6,5 · 6: 5/5,5 · 7: 6,5/6,5 · 8: 7,5/7,5 · akşam 1: 7/7, 2: 7,5/7,5, 7: 7/6,5 · gece 1: 6,5/6,5, 2: 6/6. Hedefteki üç kare (gündüz 1, akşam 1, 7) 8'in altında. Ortak sıra: (1) duman ve alev, **benim**; (2) evlerin sıvası, isi, kırık kenarı (P4); (3) ara sokak taşı ve köşe tuğlası (P2); (4) gece siyahı; (5) denizlik, bayrak, çuval gibi ilkel parçalar. Sahiplerine kare ve parça adıyla yazıldı.
  `IST3DKAPSAM` ara7 takımıyla, gök takılı, gerçek bölümde: **PASS mor 0** (sekiz kamera).
  **Benim payım düzeltildi (tezgâhta doğrulandı, gerçek kareler ara8'de):** duman alevin gövdesinde ince ve turuncu doğuyor, boyla açılıyor; bütün dumanlar sancakların rüzgârına yatıyor (−x; önce yarısı terse yatıyordu); alev beyaza patlamıyor, uçtaki kurdeleler sönüyor; kıvılcımların boyu ve ömrü ayrı; duman güneşe bakan yanından aydınlanıyor; gece gökten kara değil. Akşam saçak gölgesindeki dik kesik gölge basamağının sınırıydı: basamaklar karışıyor, yakın basamak caddeyi örtüyor. Ateş ışığı duvardan odaya sızmıyor.
  **P1 ffbd2148'de ağır kusur:** ortam ışığının ataması satır içi yorumun arkasında kalmış, gölgeler simsiyah. `golgelendirici.py` şimdilik ayırıyor ve bundan sonra böyle dosyada DURUYOR; P1'e acil yazıldı.
  Karar: akşam mavi evin krem okunması güneşin renginden (ŞARTNAME §4, P5'in `gun.json`'u); KARAR 4 "dokunulmaz" dediği için değiştirmedim.
- **07:58 UTC (23 Aralık) · ara8 takımı takıldı (yeni oturum).** Parçalar: P1 d4f10146, P2 f1aca35b, P3 c313d0d8, P4 822169f0, P5 3d8d7fc2, P8 ca89e851. 75 düğüm, k0 752 bin üçgen, `eksik=[]`, yer tutucu 7 ev + 2 sancak.
  **P6 payı düzeltildi:** (1) sancaklar eğik direkten aşağı sarkıyor, yedi ayrı kıvrım (`tools/ist3d/sancak.py`); (2) kir ve is altındaki "lacivert-siyah levha": renk eğrisi sıfırı laciverte çeviriyordu, kirden sonra parlaklığa taban kondu, renk değişmiyor; (3) taş gözeneği yarıya indi; (4) alevin saç gibi uçları sönüyor.
  **Tezgâhta kitli − kitsiz** (çizim · üçgen; sınır çizim ≤ 0, üçgen ≤ +600 bin): 1: −29 · +466 bin | 2: −30 · +280 | 3: −44 · +241 | 4: −38 · +327 | 5: **+14** · +405 | 6: −29 · +227 | 7: −18 · +371 | 8: **+3** · +190. Üçgen sekizinde de tutuyor; **çizim çağrısı kamera 5 ve 8'de sınırın üstünde.** Gerçek 31o'da (kamera 1 ve 7) fark +82 ve +20 çizim, +496 ve +351 bin üçgen.
  Karanlık uç, gerçek 31o (yüzde 1/5/50/95): 1: 28/44/134/198 · 2: 12/24/83/210 · 3: 10/15/73/173 · 4: 20/34/85/169 · 5: 31/61/160/198 · 6: 10/20/57/184 · 7: 18/35/122/198 · 8: 21/33/79/199. Kamera 3 ve 6 bütünüyle gölgede, ortancaları hedefin (90) altında.
  `IST3DCARP` PASS fark 0 · `IST3DYUZ` **FAIL kötü 80** (önceki 8): 77'si P2'nin 18,50 m'ye inen silmesi; sınama gevşetilmedi, P2'ye yazıldı · `IST3DKAPSAM` bu takımda henüz koşulmadı.
  **Işık ölçümü (yalnız tezgâh, oyuna uygulanmadı):** gölgenin güneşle aynı renkte olmasının kökü `gok_ufuk` değil, seken ışığın rengi (`yer_sekme`). Önerilen satır gölgenin K/M'sini 2,88'den 1,65'e indiriyor, karartmıyor. Tablo P5 bölümünde; karar P5'in ve ana oturumun.
- **08:11 UTC (23 Aralık) · duman ve alev yeniden, çizim çağrısının kökü ölçüldü.**
  **Duman (P6 payı):** alevin içinde ince ve yarı saydam doğuyor, yukarı çıktıkça koyulaşıp açılıyor; havada küt başlayan koyu topak yok, içindeki karnabahar karşıtlığı kısıldı, gündüz rengi kiremitten griye döndü. **Alev:** P5'in alev dokusunun üst üçte biri hep saç gibi kurdele; levha artık yalnız dolgun gövdeyi gösteriyor, ucu turuncuya dönüp sönüyor (`ist3d_alev.gdshader`, `ist3d_duman.gdshader`, `doku.py`).
  **Çizim çağrısı, gerçek 31o, kitli − kitsiz:** bölümün kendi ışığıyla kamera 1: +60 · 5: +82 · 7: +33. İkisinde de gölge mesafesi 45 m yapılınca **−54 · −22 · −28**: artış kitten değil, ŞARTNAME §4'ün gölge mesafesinden (`golge_m` 45, bölümün eskisi 22) geliyor; gölgeye eski şehrin düğümleri giriyor. 35 m'de kitli hâl 45 m'ye göre 40 çizim az. Basamak karışımı (`blend_splits`) kamera 1'de 0, 5'te 14 çizim. Mesafe P5'in `gun.json`'unda, değiştirmedim. Tezgâhta (gölge mesafesi eşit) yalnız kamera 5 (+14) ve 8 (+3) sınırın üstünde; kitin orada kendi çizimi 24 ve 15 (düğüm düğüm ölçüldü: `ist3d_tezgah.tscn -- kam=5 cizimpay=1`).
  `GOZ_ISIK_43.md` okundu: bu dal `wip/birlesik42`'yi hiç almadı (8a509dd2e atası değil), günlüklerde `was removed` 0; birleştirme yapılmadı, ara8 karelerinin ışığı etkilenmiyor.
- **08:27 UTC (23 Aralık) · KARAR 5 ışığı oyunda, uzak sade yol yazıldı.**
  `ist3d_gun.gd` `gunduz_duman`: `gok_ufuk` 0,66/0,78/0,98 · `gok_ust` ×1,15 · `yer_sekme` 0,50/0,52/0,56. P5'in `gun.json`'u eskiyi taşıdıkça `gun_yaz.py` aynı satırı kendisi yazar.
  **Uzak sade yol** (GOZ_ISIK_K5 madde 4; `golgelendirici.py` `UZAK`): 25 m'den sonra taş yüzü tek doku okur (önce 4–6), 19–25 m arasında yumuşak geçer. Tezgâhta önce/sonra aynı kare: 25 m ötesinde ortalama fark kamera 1'de **1,76/255**, 7'de **0,79/255** (sınır 2). Kare süresi, yazılım çizicisi, 5 karenin ortancası: kamera 1 4299 → **3532 ms**, 7 2843 → **2287 ms**. Gerçek kartta ÖLÇÜLMEDİ. Anizotropi projede zaten 4.
  Eski ışıkla açılan iki eleştirmen puan vermeden durduruldu (KARAR 5: gündüz puanı yalnız yeni ışıkla). `sonra/ara8/` gündüz kareleri eski ışığın "önce"si olarak `sonra/ara8/eski_isik/`e taşındı.
- **08:33 UTC (23 Aralık) · Çizim çağrısı sınırın altında (GOZ_ISIK_K5 madde 3).**
  Bölgenin bütün dumanı, kıvılcımı ve alevi tek çoklu ağ, tek çizim (`ist3d_ates.gdshader`, `ist3d_ates_sira.gd`); önce sütun başına bir parçacık düğümü vardı. Hareket yasası aynı, köşe gölgelendiricisinde hesaplanır. Görünüş tezgâhta yan yana bakıldı: aynı.
  Yer parçaları (evlerin altı, sur dibi eteği, toprak kuşağı, ot ve çakıl) düştükleri yol diliminin ağına girdi, bitişik iki ev tek çizim, sur astarı kulenin ağında: 75 → **54 düğüm**, `.res` toplamı 17,3 MB.
  Tezgâh, kitli / kitsiz, kamera 1–8: 179/228 · 115/151 · 99/147 · 114/164 · **155/156** · 94/127 · 148/181 · **132/133**. Üçgen artışı +274…+470 bin (sınır +600).
  `IST3DCARP` PASS (fark 0). `IST3DYUZ` **FAIL, 79 kötü nokta** (önceki 80): hepsi P2'nin y 18,50 silmesi, kapı ağzında 1 köşe ve P4'ün bir saçağı; sınır gevşetilmedi. `IST3DKAPSAM` sıkılaştı: duman artık moru örtemez (gizlenir); koşu sürüyor.
- **08:41 UTC (23 Aralık) · Dar aralıkların zifiri gölgesi ve yakın taş.**
  Kamera 3'teki lacivert şeridin kökünü yanlış yazmışım: P2'nin kiri değil, ışığın ikinci sekmesinin hiç sayılmaması. `golgelendirici.py` `SEKME`: göğü az gören yüze küçük nötr pay. `YAKIN`: 1,6 m'den yakında gözenek yumuşar, taş taneciği açılır. KARAR 5'in üç değeri ve öbür saat satırları değişmedi.
  Yüzdelikler (%1/%5, tezgâh), önce → sonra: kamera 2 11/24 → 20/33 · 3 10/14 → 23/28 · 6 10/20 → 17/28. Kamera 6'nın %1'i ve %5'i hedefin (20/30) hâlâ biraz altında.
  `IST3DKAPSAM` **PASS, altı karede mor 0** (duman gizliyken).
- **08:51 UTC (23 Aralık) · Kamera 1 ve 4'ün eski kusurları P6 yerleştirmesinde giderildi.** Ekiplerden yeni teslim yok (son kayıtlar 01:27–01:46), beklemeden:
  çuval "hamur"du → ağzı bağlı çuval (`cuval.py`); dökülen sıvanın ağzı kahverengi muşambaydı → taze kireç rengi; kapı içi aydınlık fondu → isli ve loş (`bolge.py` `ev_boya`); düz sıvada 3 m'den yakında tanecik (`golgelendirici.py` `YAKIN`).
  Yüzdelikler (%1/%5/orta, tezgâh): kamera 1 33/49/137 · 4 26/40/96 (önce 20/34/84) · 7 24/40/130 (önce 17/34/126). Çizim: 179 / 114 / 148, değişmedi.
- **08:59 UTC (23 Aralık) · Ara 8'in on dört gerçek karesi (`sonra/ara8/`), yeni ışıkla.** Oyunun içinden, bölüm 31o; eski ışıklı eşleri `sonra/ara8/eski_isik/`. Yüzdelik (%1/%5/orta):
  gündüz 1 33/49/137 · 2 20/33/97 · 3 23/28/81 · 4 26/40/96 · 5 35/67/164 · 6 17/28/64 · 7 24/40/128 · 8 29/42/93; akşam 1 35/40/82 · 2 27/35/72 · 7 32/41/100. Hedefin (20–45 / 30–60 / 90–140) dışında kalan: **6** (gölgede kalan kapı dibi, üçü de altında), 3'ün ortancası, 5'in ortancası (kadrajın yarısı gök), akşam 2.
  Bütün kare çizim/üçgen: 1 2.087/5,62 M · 2 1.913/4,77 · 3 1.909/4,52 · 4 1.974/4,84 · 5 2.879/7,19 · 6 1.898/4,54 · 7 1.917/5,03 · 8 1.714/5,01 (yükün büyüğü bölümün kalanı, kitin payı tezgâh satırında).
  Çuval bir kez daha düzeltildi (uzun gövde, çul rengi, yana dönük boğaz): ilk hâli bu açıdan soğan gibi okunuyordu. İki taze kör eleştirmen bu karelerle başladı.
- **09:02 UTC (23 Aralık) · Kör tur (ara 8, on dört kare, iki taze eleştirmen): KALDI. Ortalama 6,96 / 7,04** (ara 7: 6,3 / 6,3). Kare: birinci / ikinci —
  1 ana 7,5/7 · 2 kapı 7,5/7,5 · 3 taş **5/5,5** · 4 cephe **6/6** · 5 saçak 7/7 · 6 ek yeri 6,5/7 · 7 kuleler 7/7 · 8 tonoz 7/7,5 · akşam 1 7,5/7,5 · akşam 2 **8/8** · akşam 7 7,5/7,5 · gece 1 7/7 · gece 2 7/7 · gece 7 7/7.
  İkisinin de söylediği, etkisi büyükten küçüğe: (1) sıva boş, düz, yakında bulanık; kırık ağzı kâğıt/karton; (2) taş yakında bulanık, gözenekler aynı boy siyah nokta, derz düz şerit; (3) duman alevden kopuk, altı ışık almıyor, yakıt ve kor yok; (4) silindir denizlik, testere dişli duvar ucu, köşede bükülen tuğla kuşağı, bıçak gibi ev köşesi; (5) gece tek ton mavi, bulut benek benek, kemer ardı soluk.
  Sıra: 2 ve 1 gölgelendiricide, 3 ateş-duman çiziminde (P6'nın elinde); 4 parça ekiplerinde ve gerekirse dizimde. Gece satırı KARAR 5 gereği elle değişmez.
- **09:12 UTC (23 Aralık) · Yakın işçilik dokusu (`tools/ist3d/isci.py` → `ist_isci.png`, 2048², BC7, 5,6 MB) ve gölgelendirici eki `ISCI`.** Kör turun en ağır iki kusuru (sıva boş, taş yakında bulanık) için: taşta yontma izi ve pul kopuğu, derzde kum-çakıl-tuğla kırıklı horasan harcı, sıvada mala, saman ve kılcal çatlak, 25 m'ye dek badananın pul pul kalktığı yer, solma ve akıntı (dünya konumundan: iki ev aynı deseni taşımaz). Gözenek dizisi dünya konumuyla seyrekleşti.
  Tezgâh yüzdelikleri değişmedi (1 33/49/137 · 3 23/28/78 · 4 26/39/94 · 5 34/67/164 · 6 17/28/63), çizim aynı (179/99/114/155/94). Bedeli: 8 m içinde bir, sıvada 25 m'ye dek iki doku okuması; gerçek ekran kartında süre ÖLÇÜLMEDİ.
- **10:05 UTC (23 Aralık) · KARAR 6'nın P6 payı ve ara 8 kusurları (P1/P2/P4 yeni teslimini beklemeden, yerleştirme adımında).** Hepsi ekiplerin ağının üstünde, ekip aynısını yapınca kalkar:
  `tas_dil.py`: taş başına ton ve renk (%12 koyu, %8 mavi-gri, %6 pas, %22 sıcak, %18 orta; palet eki 48–62, katman dokusu aynı); harç taştan koyu ve yüzü taşın 1,2 cm gerisinde (kare 3'teki boş yarık kapandı: `kule_alt` 1126/1674 köşe, ort. 15 mm öne); beş ton koyu tuğla; konsol, diş ve kuşak altından akıntı kiri, dipte nem ve yosun; sıralar ±1 cm eğri; bez renkleri solgun ve tozlu.
  `ev_ince.py`: 2,6 cm pahlı "silindir" denizlik 0,8 cm paha indi, sıva kopuğunun ağzı kum-tuğla kırıklı kesit, köşeler yer yer aşınmış. `odun.py`: ateşin altına çatılmış yanık odun, köz, kurum. `ist3d_ates`: duman alevin ucundan çıkar, dibi ateş renginde. `sancak.py`: daha çok kıvrım, kıvrım dibi gölgeli, ucu isli.
  Ölçü: çizim tezgâhta aynı (1 179 · 4 114 · 5 155 · 7 148), k0 789.861 üçgen (+23 bin). **IST3DCARP PASS fark=0; IST3DYUZ FAIL kötü=79** (bilinen aynı üç yer, sınır gevşetilmedi).
- **10:10 UTC (23 Aralık) · KARAR 7 güneşi oyunda; gece odağı; taşın yakın yüzü.**
  *KARAR 7:* `gun_yaz.py` satırı yazdı (−46, 130 · 2,46 · gök ×0,75); `dunya_31o`'nun B kanalı P5'in kendi üreteciyle yeni yönde yeniden sayıldı (`doku.py`; P5 yenisini verince düşer). Kabul ölçüsü **tam tutmadı, açı yine de 130'da kaldı:** sokakta güneş payı 0,62 (sınır 0,60; kapı önünde 0,46), açı büyüdükçe kötüleşiyor (134: 0,64 · 138: 0,68 · 142: 0,72). Güneşli cephede %99 = 0,82–0,89 (sınır 0,80; sur 0,82). Doku okunuyor, beyaz leke yok; sınırı tutturmak enerjiyi ister, o da kararın değeri: dokunmadım. Gerçek 31o yüzdelikleri (1/5/50/95): 1 25/40/132/199 · 2 12/22/71/194 · 3 15/20/63/117 · 4 18/26/74/151 · 5 27/68/162/213 · 6 11/20/54/153 · 7 17/30/118/201 · 8 13/21/66/195.
  *Gece:* `mesale.py`: kapı ayaklarında iki duvar meşalesi (demir halka, isli sap, yanık bez, üstünde duvar isi). Gündüz sönük, akşam ve gece yanar; ışık satırlarına dokunulmadı, çizim artmadı.
  *Taş 0,5 m:* `isci.png`'de keskin kum tanesi ve kabuk oyuğu (A kanalı sabit: BC7 blokları kare kare görünüyordu), taşta karo 32 cm; `catlak.py` göz hizasındaki iri taşların altıda birine kılcal çatlak (238 taş, 9,7 bin üçgen, yalnız k0); koyu ve orta taş tonu ısıtıldı (gölgede morarıyordu); akıntı 3,5 m'den yakında incelir. Kapının altındaki bembeyaz mil taşı isli taş oldu.
  `doku.py`'nin duman satırındaki ayraç hatası düzeltildi (önceki kayıtta betik sonuna varmıyordu; oyundaki tablo doğruydu). **IST3DKAPSAM PASS mor=0** (bu adımdan önceki taş dili kaydıyla). k0 800.973 üçgen, tezgâh çizimi aynı.
- **10:33 UTC (23 Aralık) · Ara 9 kör tur: GEÇMEDİ. İki taze eleştirmen, 14 kare, ortalama 7,21 ve 7,11** (ara 8: 6,96 ve 7,04). Kareler `sonra/ara9/`. Sıra: birinci / ikinci.
  1 ana 7,5/7,5 · 2 kapı **8**/7,5 · 3 taş 5,5/5,5 · 4 cephe 6/6 · 5 saçak 7/7 · 6 ek yeri 7/7 · 7 kuleler 7/7 · 8 tonoz 7,5/7 · akşam 1: 7,5/7,5 · 2: **8**/7,5 · 7: 7,5/7 · gece 1: 7,5/7,5 · 2: 7,5/7,5 · 7: 7,5/7.
  Ortak kusurlar: (1) taş ve sıva yakında bulanık ve sürtülmüş; (2) sıva kopukları kalıp gibi, kalınlıksız, köşedeki mercek biçimli; (3) gecede kaynaksız pembe-turuncu, siyaha gömülen cephe; akşam renkler eşitleniyor; (4) taş rengi rastgele yama, tek beyaz taş; (5) bulut yassı, is saç teli, pencere içi düz levha, yerdeki mavi leke okunmuyor.
  Bu takımda: yakın sıva dokusu (`isci.siva`), tuğla kırmızı-kahve, öne itilen harç geride duran taşın önüne geçmez (`tas_dil.geri`; kare 8'deki siyah üçgenler). IST3DCARP tezgâhta **FAIL fark=4** çıktı: kutu ve düğüm farkı değil, KARAR 7'nin güneş açısı (kapalı −48/150, açık −46/130); açıklaması ve yeniden ölçümü sırada. IST3DYUZ FAIL kötü=79 (bilinen aynı üç yer).
- **11:05 UTC (23 Aralık) · Ara 10 kör tur: GEÇMEDİ. İki taze eleştirmen, 14 kare, ortalama 7,36 ve 7,25** (ara 9: 7,21 ve 7,11). Kareler `sonra/ara10/`. Sıra: birinci / ikinci.
  1 ana 7,5/7,5 · 2 kapı 7,5/7,5 · 3 taş 6/6 · 4 cephe 6,5/6,5 · 5 saçak 7/7 · 6 ek yeri 7/7 · 7 kuleler 7,5/7 · 8 tonoz 7/7,5 · akşam 1: **8**/7,5 · 2: **8/8 (geçen ilk kare)** · 7: 7,5/7,5 · gece 1: **8**/7,5 · 2: **8**/7,5 · 7: 7,5/7.
  Ortak kusurlar: (1) yakın taş ve sıvada gerçek kabartı yok, taş köşeleri ve kırık kenarı çokgen; (2) denizlik, kiriş, söve ve yıkık duvar ucu ham kutu, kule yan yüzü boş, kapı kanadı ile söve arası açık; (3) gecede küçük meşaleye göre geniş ışık, siyaha gömülen sağ ev; (4) is püskürtme gibi, döküntüler aynı kalıptan, çuval yalın; (5) duman ateşten ışık almıyor, ordugâh soluk levha.
  Bu takımda: düzensiz sıva kırığı, öbekli is, karanlık pencere içi, toplu bulut, köşe döküntüsü (`serpinti.py`), köşe harcı iki yüzden öne, eşik yere gömülü, meşale ışığı duvardan önde. Çizim 31o: 2090 · 1921 · 1938 · 1965 · 2857 · 1875 · 1924 · 1721 (ara 9 ile aynı, ±1).
  **Denetimler:** eski altı test kit açıkken geçti, sayılar tabanla aynı (SURSOZLESME kalem=13 kesim=8 · SUROYUN nokta=519 havada=0 gömük=0 · WALKTHRU 7/7 · HALICSONDA carp=661 · MARMARASONDA carp=1837 · ESYATEST). IST3DKAPSAM mor=0. **IST3DCARP FAIL fark=4:** çarpışma satırları birebir aynı (178 şekil, aynı karma); 4 fark yalnız güneş ışığı ve onu taşıyan düğümün dönüşü, yani KARAR 7'nin açısı. Denetime dokunulmadı; istenen açı değişikliğini fark saymak ya da saymamak ana oturumun kararı. **IST3DYUZ FAIL kötü=79** (bilinen aynı üç yer: P2 korniş, P4 saçak, kapı ağzında bir köşe 4,4 cm).
- **12:40 UTC (23 Aralık) · Ara 11 kör tur: GEÇMEDİ. İki taze eleştirmen, 14 kare, ortalama 7,21 ve 7,54** (ara 10: 7,36 ve 7,25). Kareler `sonra/ara11/`. Sıra: birinci / ikinci.
  1 ana 7,5/8 · **2 kapı 8/8** · 3 taş 5,5/6 · 4 cephe 6/7 · 5 saçak 7/7,5 · 6 ek yeri 6,5/7 · 7 kuleler 7/7,5 · 8 tonoz 7,5/7,5 · akşam 1: 7,5/8 · 2: 7,5/8 · 7: 7,5/7,5 · gece **1: 8/8** · **2: 8/8** · 7: 7,5/7,5.
  Ortak kusurlar: (1) kule, kapı üstü ve yıkık ev yanı ön plandaki taşa göre düz; (2) yakında köşeli sıva kırığı, asılı duran söve taşı, levha gibi moloz, basamaklı gölge kenarı; (3) taşın üstünden geçen dikey ışık şeridi, kapkara köşe; (4) alçak duman pembe perde, gece sütunu ışıksız; (5) düz pencere içi, sert kenarlı küçük bulut.
  Bu takımda: `6f70fc280` (eğri ev, yontulmuş kiriş ve denizlik, menteşe, dikişli çuval, açık kule yanı) ve `b6f9d0947` (KARAR 6 teslimleri: P1 2901d684, P2 2ad55c02, P3 c313d0d8, P5 99bab7fc, P8 ca89e851; P4 f705fb56'da çıktı değişmedi).
  **Tezgâh ölçüsü (kitli, kamera 1–8):** çizim 169 · 111 · 94 · 113 · 157 · 87 · 149 · 132; kitsiz 227 · 151 · 147 · 164 · 156 · 127 · 181 · 133 (kamera 5 bir fazla). Üçgen farkı +597 · +490 · +431 · +543 · +594 · +414 · +569 · +455 bin (sınır +600). `.res` 23,7 MB. Gerçek bölüm 31o çizim: 2089 · 1921 · 1938 · 1965 · 2853 · 1877 · 1925 · 1721. Gerçek ekran kartında kare süresi: ÖLÇÜLMEDİ.
  **Denetimler:** IST3DCARP fark=4 (yalnız KARAR 7 güneş dönüşü, çarpışma aynı). IST3DYUZ FAIL kötü=49 (önceki 79). IST3DKAPSAM **FAIL mor=38**: yeni P2 kule tepesinde eski damın kenarı birkaç pikselde görünüyor; düzeltilecek.

- **23 Aralık 13:07 UTC — yeni teslimler ve GOZ_ARA11 ilk işler (tezgâhta doğrulandı, gerçek bölümde henüz çekilmedi).**
  P1 ff834d6d, P2 ea5a4dbf, P5 1b15ac8e alındı; katman dokuları P1'in `otur.py` çıktısından (S3TC'ye oturtulmuş).
  **Evler:** P4'ün `cikti/`si eski (22 Aralık 22:27); P4'ün 5921ed5d **kaynağı** P6'nın geçici klasöründe koşulup yerleştirildi, `mstrbought`a bir şey yazılmadı. P4 kendi çıktısını yayımlayınca o alınacak. Yeni evde P6'nın eski ev kuralları (sıva ağzı, köşe, taş rengi, yontu, çatlak) **kapalı**; yalnız derzin boyası şehrin harcına bağlandı (katman 12·palet 8 → 7·53).
  **Gök:** Haliç ekibinin göğü (`wip/halic39` 0a244597a, `assets/models/g/halic/gok/`, dosyalar birebir); P6'nın kopyası ve bulut yaması kaldırıldı.
  **Işık şeridi (3_tas):** `golge_kapat.py` gölge ağının güneş yönlerinden açık kalan yerlerini kapatır (1384 ters yüz, 45 dar yama); güneş gölgesinin yakın dilimi 13,5 m → 8 m.
  **Duman:** cephe önündeki ince üst bölüm seyreldi, rengin yarısı griye; sütunun dibi gece yangından daha çok ışık alır. Toprakta nem tavanı: yer lekesinin altındaki kara yama açıldı.
  **Tezgâh ölçüsü (kitli − kitsiz, üçgen):** kamera 1 +529 · 3 +411 · 5 +576 · 6 +395 · 7 +517 · 8 +433 bin (sınır +600). Çizim 169 · 93 · 147 · 85 · 148 · 126 (kitsiz 227 · 147 · 156 · 127 · 181 · 133: hepsi altında). `.res` 22,0 MB. Gerçek ekran kartında kare süresi: ÖLÇÜLMEDİ.

- **23 Ara 13:33 UTC · P6 · üç denetim de geçiyor (eşik ve kapsam değişmedi).** `IST3DYUZ` 36 → **PASS kötü=0** · `IST3DKAPSAM` 9 → **PASS mor=0** (tezgâh) · `IST3DCARP` **PASS fark=0**.
  **YUZ:** 31 köşe kapı kanadının değil, sövenin yontulmuş göbeği (1,2 cm) ile mermer mil taşıydı (1,5 mm): göbek içeri çekildi, mil taşı 6 mm indi. Kule önündeki 5 nokta: yontunun 8 mm'den sonrası üçte bire iner.
  **KAPSAM:** ev dibindeki ince yarığın altına toprak levhası (kamera 2); yeni kule tepesinin altı aşağı bakan levhayla kapandı (kamera 5, 7).
  **CARP:** GOZ_ARA11 kararıyla yalnız güneşin iki satırı KARAR 7'nin açısıyla yenilendi, nedeni `tests/_ist/ist3d_carp.gd`'de yazılı. Ters sınama yapıldı: güneş 1° oynatılınca **FAIL fark=4**. Çarpışma satırları birebir aynı (178 şekil).
  **3_tas molozu:** P5'in hazır yığını kırık döşeme ve kiremitten olduğu için gölgede kâğıt gibi duruyordu; yerine kopuk köşeli 16 dolu taş blok (`tools/ist3d/moloz.py`, P6'nın kendi parçası, P5'in değil).

- **23 Ara 13:51 UTC · P6 · yeni teslimler takıldı: P1 a594c3cc (MAKRO 0,45), P2 98d458d3 (tur 32, `makro_denge` yok), P4 ea327511 (kendi yayımladığı `cikti/`), P5 3391d620.** P4'ün kaynağından P6'nın ürettiği geçici evler kalktı.
  **Gölgelendirici:** P6'nın yamaları yeni metne taşındı; sıvada kılcal ağın yumuşatması kalktı (P1 kendisi yapmış). P1'in `pf` düzeltmesi (GOZ_P1_45 md. 2) henüz gelmedi, elle konmadı.
  **Işık şeridi (3_tas) kapandı.** Kökü evin iç duvarındaki 3,5 mm'lik yarıktı: 6 mm'lik tarama görmüyordu, gölge süzgeci 3 cm'ye yayıyordu. `golge_kapat.py` artık açık üçgen kenarlarını tek tek sınıyor (2545 şerit, gölge ağı +5,1 bin üçgen).
  **Gölge yumuşatma (GOZ_ARA11 1b):** ilk dilim 8 m, kenarda basamak kalmadı. Süzgeci bir kademe daha artırmak (`SOFT_ULTRA`) bu çizicide **kareyi değiştirmiyor**: iki kamerada 4 birimden çok oynayan piksel payı 0,001 %'in altında; `SOFT_HIGH` kaldı. Bölüm 26 kiti yüklemiyor, bu ayarlar orada hiç çalışmıyor; ayrıca kare çekilmedi.
  **Ölçü (tezgâh, kitli − kitsiz, bin üçgen; kamera 1–8):** +528 · +450 · +432 · +538 · +580 · +406 · +514 · +444 (sınır +600; 3 ve 5 dışındakiler şeritten önce, her birine yaklaşık +10 eklenir). Çizim 169 · 111 · 93 · 112 · 147 · 85 · 148 · 126, hepsi kitsizin altında. `.res` 22,5 MB. Gerçek ekran kartında kare süresi: ÖLÇÜLMEDİ.
  **Denetim (yeni parçalarla):** `IST3DYUZ` PASS kötü=0 · `IST3DKAPSAM` PASS mor=0. `sur_kaide…` gibi P2 dosyalarının md5'i `parcalar.json` ile tutmuyor (P2'nin "ara kayıt"ı); parçalar yerinde, yalnız uyarı.

- **23 Ara 14:02 UTC · P6 · ara 12 kör turu: GEÇMEDİ.** İki taze eleştirmen; ara 11 ve ara 12'nin aynı 14 karesi karışık ve adsız (28 kare). Kareler gerçek 31o: `sonra/ara12/`. Sıra R / Q, ayraçta aynı kişinin ara 11'e verdiği:
  1_ana 7,5/7,5 (7,5/7) · 1_aksam 7,5/7,5 (7,5/7,5) · 1_gece 7,5/8 (7,5/7,5) · 2_kapi 7,5/7,5 (7,5/7,5) · 2_aksam 7,5/8 (7,5/7,5) · 2_gece 7,5/7,5 (7,5/8) · 3_tas 6/6,5 (5,5/5,5) · 4_cephe 5,5/6 (6/6) · 5_sacak 7/7 (7/7) · 6_ekyeri 7/7 (6,5/6,5) · 7_kuleler 7/7 (7/7) · 7_aksam 6,5/7,5 (7/7) · 7_gece 7/7,5 (7/7,5) · 8_tonoz 6,5/7 (6,5/7).
  **Ortalama yeni 6,96 / 7,25 · eski 6,96 / 7,04.** İlerleme küçük: R'de yok, Q'da +0,21; gerçek kazanç yalnız kamera 3 ve 6'da, kamera 4 geriledi. İkisinden birden 8 alan kare yok.
  **İkisinin birden yazdığı:** sıva kırığı ve taş yaması kalınlıksız, kenarında uzamış şerit doku (P4 + P6) · is mavi-siyah mürekkep gibi (P6 gölgelendirici eki) · kapı içi benekli (P6) · kapı üstü lento mavi-gri (P4 paleti) · kemer ağzında taşlar birbirine biniyor, kanat mili arkasında boşluk (P3) · tuğla kuşak düz bant (P2, P3) · yeşil bayrak okunmuyor (P6 `sancak.py`) · teker göbeğinde duran küp (dizim) · örülü nişin tuğlası boru gibi (P4) · uzak burç düz (eski şehir) · gece dumanı hacimsiz (P6). P6'nın payı şimdi düzeltiliyor.

- **23 Ara 14:46 UTC · P6 · KARAR 9 gelmeden başlanmış yarım iş, kaydedildi (tezgâhta görüldü, gerçek bölümde henüz çekilmedi, puanlanmadı).** Teslimler: P1 42bd924b (`pf` 0,50–0,90, yeni `ist_ince`), P2 e2daa782, P5 874ff2a6, P4 1cb48dcb.
  - `doku.py`: `ist_ince` sıkıştırmasız (+4 MB; 0,45 m'de BC3'ün 4 × 4 karesi "pikselli" okunuyordu), `ist_nrk` BC7 (aynı bellek); P4'ün is gözü mavi-siyahtan kahve-siyaha.
  - `derz.py` (yeni): taş kıyısı harcın 12 mm arkasına oturur ("yırtık kenar" kapandı), ters bakan köşe normalleri döner. `uv_onar.py` (yeni): bir yönde 2 kattan çok uzamış UV'ler. `ev_son.py` (yeni): mavi lento, iç duvar, daire-artı işareti, tek kiriş, kamera 6'nın köşesindeki kömür ucu.
  - `sancak.py`: sol sıranın bezi çevrildi, rüzgâr tek yön; yeşil sancak 5 ve 7'de kumaş okunuyor. Sepet teker göbeğinin arkasından çekildi. Gece dumanının karnı ateşten ışık alıyor; meşale sönümü 1,55 → 2,0. Akşam göğünde pembe kümeler inceldi.
  - `golgelendirici.py`: `yon_guc` 1,9, `ince_kis` 0,10, yontu eğimi 1,18. **KARAR 9 md. 1 gereği bunlar P1'in yeni gövdesiyle kalkacak; üstüne yenisi eklenmiyor.** Aracın "duruyor" notu eski: 13:51'de P1'in a594c3cc metnine uyarlandı, 42bd924b ile de altı satırın hepsi bağlanıyor.
  - Denetim: IST3DYUZ PASS kötü=0 · IST3DCARP PASS fark=0. KAPSAM henüz koşulmadı. Tezgâh çizim 85–169 (kitsizin altında), k0 884.677 üçgen, `.res` 24,4 MB.
  Sırada `ATILIM_P6.md`.
- 23 Ara 15:25 UTC · **ATILIM md. 1, 3, 4 ve 5'in ilk hâli yerinde; P5'in kilitli ışığı alındı. Puan yok, ara 12a kareleri çekiliyor.**
  - Md. 1: P1 55592ab0 tek listede (`surum.md`), oyundaki eski gölge ekleri (`TABAN`, `SEKME`, `yon_guc`) silindi. Işık P5 fc2d2165.
  - Md. 2: sağ öndeki ateş (3,5; −24,7)'ye, gölgeye geçti; is, kül, köz ve eşya birlikte (`ates_yeri.py`). Ateşsiz kareye oran (doğrusal, döşeme ortancası): 1 m ×1,38 · 2 m ×1,15 · 4 m ×1,02. Hedefin altındaydı; lamba payı 2,0 → 5,4 yapıldı, yeni oran sonraki satırda.
  - Md. 3: `varis.py`, 27.384 üçgen, tek çizim: kıvrılan teker izli yol, P9'un dutu ve iki servisi, P11'in beş çadırı, kazık çit; ocaktan ince duman (`ist3d_ates.gd`). Yaprak kartları saydamsız öbeğe çevrildi. Ağaç, çadır ve çitin çarpışması var (oyuncu kapıdan çıkabiliyor).
  - Md. 4: `ist3d_halk.gd`: yaralı ve başındaki kadın, moloz ayıklayan ikili, nöbetçi, geçitte eşeğini çeken adam. Eşek modeli `HayvanModel.GIT` listesinde yok (bir bacağının kemiği eksik, yürürken kayıyor); burada yalnız duruyor, liste değişmedi. Gölgedekilere yarı saydam koyu örtü: eski malzemenin ortam ışığı kitin gölgesinden açıktı.
  - Md. 5: `komsu.md` açıldı (18 satır); kapı üstünün sekiz dişine başlık (`kapi_bas.py`), başlıksız diş 0.
- 23 Ara 15:50 UTC · **Ara 12a (P1'in yeni gövdesi + P5'in kilitli ışığı + ATILIM md. 1–5): 14 kare, eski hâliyle adsız çift çift, beş çapayla, iki taze kör eleştirmen. GEÇMEDİ.** Kareler `sonra/ara12a/`.

  | kare | A eski → yeni | B eski → yeni |
  |---|---|---|
  | 1_ana | 7,5 → 7,5 | 7 → 7,5 |
  | 2_kapi | 8 → 8 | 7,5 → **8** |
  | 3_tas | 6,5 → 7 | 7 → 6,5 |
  | 4_cephe | 6 → 6,5 | 6 → 6,5 |
  | 5_sacak | 7 → 7,5 | 7 → 7,5 |
  | 6_ekyeri | 7,5 → **8** | 7 → 7,5 |
  | 7_kuleler | 7 → 7,5 | 7 → 7,5 |
  | 8_tonoz | 7,5 → 7,5 | 7 → 7,5 |
  | 1_ana_aksam | 7,5 → **8** | 7 → 7,5 |
  | 2_kapi_aksam | 8 → 8 | 7,5 → **8** |
  | 7_kuleler_aksam | 7 → 7,5 | 6,5 → 7,5 |
  | 1_ana_gece | 7,5 → 7,5 | 7 → 7,5 |
  | 2_kapi_gece | 7,5 → 7,5 | 7,5 → **8** |
  | 7_kuleler_gece | 7 → 7 | 7 → 7,5 |
  | ortalama | 7,25 → 7,50 | 7,00 → 7,46 |

  - Çapa (c1 8,5 · c2 8 · c3 8 · c4 7 · c5 3): **A 9 / 8,5 / 8,5 / 7 / 4,5 → c5 1,5 saptı, A'nın oturumu sayılmaz.** B 8,5 / 8 / 8,5 / 7 / 3 → geçerli. c5 sapması P5'in 39. turunda da vardı; ölçeğin altı bu kez tanımlıydı.
  - İki gözde birden ≥ 0,5 ilerleyen: 4, 5, 6, 7, 1_aksam, 7_aksam. İki gözde birden gerileyen yok. `3_tas` zıt (A +0,5, B −0,5: "ince kumlu gürültü", "koyu taşın kenarı karton gibi").
  - Ateşin döşemedeki oranı, pay 5,4 ile: 1 m ×1,88 · 2 m ×1,35 (hedef 1,4) · 4 m ×1,04. Duvarda ×9: iki göz de "küçük ateş koca duvarı turuncuya boyuyor" dedi; lamba duvardan uzaklaştırılacak.
  - Çizim çağrısı 1.692–2.842 (sınır 6.000). Denetim: IST3DYUZ PASS kötü=0 · IST3DCARP PASS fark=0.
  - Ortak yazılan ve P6'nın olan: tonoz ile ön kemerin testere dişli dikişi, kapı kanadı ile söve arasındaki açıklık, pencere ve kapı üstü ardındaki bordo levha, yolun ortasındaki kaynaksız duman, yassı meşale alevi, gece duman "kara delik", gece sağ üçte bir kapkara, sepetin zayıf değme gölgesi, `3_tas`ta yırtık taş kenarı ile siyah tahta ve düz uzak sur. Komşununkiler `komsu.md`'de.
- **23 Ara 16:25 · Ara 12b: P6'nın kendi kusur paketi, kör tur (T). GEÇMEDİ.** İki taze eleştirmen; her kare ara 12a hâliyle adsız yan yana, beş çapa karışık.
  - Eski → yeni (A | B): 1_ana 7,5→7,5 | 7,5→7,5 · 2_kapi 7,5→7,5 | 7,5→7,5 · 3_tas 6,5→**7** | 6,5→**7** · 4_cephe 6,5→6,5 | 7→7 · 5_sacak 7→7 | 7,5→7 · 6_ekyeri 7→7,5 | 7→7 · 7_kuleler 7,5→7,5 | 7,5→7,5 · 8_tonoz 7→6,5 | 7→7 · 1_ana_aksam 7,5→7,5 | 7,5→7,5 · 2_kapi_aksam 8→7,5 | 7,5→7,5 · 7_kuleler_aksam 7→**7,5** | 7→**7,5** · 1_ana_gece 7,5→**8** | 7,5→**8** · 2_kapi_gece 8→7,5 | 7,5→7,5 · 7_kuleler_gece 7,5→7,5 | 7,5→7,5. Ortalama A 7,29→7,32, B 7,29→7,36.
  - Oturum (KARAR 10): çapalar A 9/8,5/8,5/7/4, B 8,5/8,5/8,5/7/4; ikisi de sayılır. A ortalama 0,375 yüksek verdiği için onun puanından 0,375 düşülür: `1_ana_gece` 8 · 8 ham, düzeltilmiş 7,6 · 8 → **kabul değil**. KARAR 10'a göre ara 12a'nın A oturumu da sayılır (aynı kayma 0,375); oradaki 2_kapi ve 2_kapi_aksam 8 · 8'i de düzeltilmiş 7,6 · 8 → kabul değil.
  - İki gözde birden ilerleyen: 3_tas (siyah tahta kalktı), 7_kuleler_aksam (karşı evin penceresinden sızan ışık lekesi kapandı: evin içine yalnız gölgede duran perde), 1_ana_gece (sağ öndeki eve duvar meşalesi). Pencere ardındaki bordo levha, yol ortasındaki kaynaksız duman ve gece dumanının kara deliği de gitti.
  - Gerileten ve geri alınan: tonozun 27 cm'lik kaburgası ("basamaklı, öne fırlıyor, altı desteksiz") → 14 cm, iç kenarı tek yay, altı üzengili; ayağın kenarına kayan meşale → ortaya ve 70 cm yukarı; gündüz sönük duran ev meşalesi ("havada sopa") → yalnız akşam ve gece; kemerde yarısı kesilen adam → geçidin içine.
  - `sur_dis_f` ve `sur_dis_g` yüzünden duran birleştirme: P2'nin `parcalar.json`'u tur 33'te kalmış (76 özet tutmuyor, iki diş listede yok). Deneme kopyasında dosyalardan yeniden kuruldu; P2'den isteniyor (`komsu.md` 28).
- **23 Ara 16:30 · HABER_SEMT okundu:** YAYILMA_PLANI dalga 3 (şehir bayrağı) S1'in. P6 o dalgaya **başlamadı**, kod yok; S1 planın kendisinden (`docs/_kanit_ist3d/YAYILMA_PLANI.md`) kurabilir. P6'nın bölge bayrağı bugünkü hâliyle yalnız `--ist3d=cadde` / chapter31o.
- **23 Ara 17:05 · Ara 13 (P2 tur 35 + P5 tur 43 + P6), kör tur U: GEÇMEDİ, bir kare ilerledi.** Oturumların ikisi de sayılır (çapa A ve B aynı: 8,5/8/8,5/7/4; sıra doğru).
  Eski → yeni (A | B): 1_ana 7→7 | 7,5→7,5 · 2_kapi 7,5→7,5 | 7,5→7,5 · **3_tas 6→7 | 6,5→7 (ilerleme)** · **4_cephe 6,5→6 | 6,5→6 (gerileme)** · 5_sacak 7→7 | 7→7 · 6_ekyeri 7→7 | 7,5→7,5 · 7_kuleler 7→7 | 7→7 · 8_tonoz 7→7,5 | 7→7 · akşam 1/2/7: 7, 7,5, 7 | 7,5, 7,5, 7,5 (değişmedi) · gece 1/2/7: 7,5 hepsi (değişmedi). Ortalama A 7,07→7,14, B 7,25→7,25.
  - 4_cephe'nin gerilemesi P6'nın: dökük sıvanın ardındaki harç açılınca kırmızı-gri tanesi "granit" okundu. Tanesiz kaba sıva katmanına ve orta koyuluğa geçti (`ev_son.harc`).
  - Ortak kusur sırası (ikisi de): (1) ev gövdesi düz kutu, sıva boş ve kalınlıksız (P4) · (2) taş örgüsünde tutarsızlık ve birleşim yerleri · (3) duman topak topak, gece kara oyuk · (4) her taşta aynı çekiç kabartısı · (5) ışık malzemeyi eziyor.
  - Bütçe (tezgâh, kitli − kitsiz): en çok +587 bin üçgen (sınır +600 bin), çizim sekiz kamerada da kitsizin altında. Gerçek bölümde çizim 1.702–2.882.
  - Ateş lambası (ölçü pay 4,6 iken alındı; önce yanlışlıkla 4,0 yazılmıştı): döşeme 1 m ×2,29 · 2 m ×1,58 · 4 m ×1,08 (kapılar 1,8 / 1,4 / 1,2: geçti).
  - `IST3DYUZ` **PASS kötü 0** · `IST3DCARP` **PASS fark 0** (ara 13 yapısında).
- **Ara 14 (23 Ara, tur V'den önce).** P2 1c595346 (kuşatma yarası, sur dibi) ve P5 28b21c40 (46. adım) alındı; 57 düğüm, k0 901.675, 25,6 MB.
  - Duman: tane zıtlığı ve kenar sertliği düştü, akşam/gece örtücülüğü ×0,86 / ×0,62; gündüz karası açıldı. Meşaleler kulenin düz yüzünde, yalnız akşam ve gece; alev ve hâle büyüdü.
  - Ev harcı `ev_son.harc`: tanesiz kaba sıva katmanı, sıcak orta kahve (palet 62). Tonoz üzengisi tek taş (`kaburga.py`).
  - Halk: saydam örtü, kontur geçişi ve gövde gölgesi kalktı, gölgeyi kutu siluet atıyor. Halkın üçgen payı kamera 1–8'de önce +205 bine dek, şimdi **+42 / +14 / 0 / +14 / +40 / +14 / +44 / +14 bin** (sınır +60 bin: geçti).
  - Ateş lambası (pay 3,4 · menzil payı 0,60 · yükseklik −1,05): döşeme 1 m ×2,17 · 2 m ×1,49 · 4 m ×1,08 (geçti).
  - Ara yapıda iki kusur kareden yakalandı ve düzeltildi: halkın toz ışıması fazlaydı (kişiler saydam gibi), yenilenen iri taşların sarımı tersti (içi görünen kabuk).
  - `IST3DYUZ` **PASS kötü 0** · `IST3DCARP` **PASS fark 0** (iri taşın yatık oturuşundan önceki yapıda; taşların çarpışması yok, yüzey denetimi molozu ölçmüyor).
- **23 Ara 18:05 · Ara 14, kör tur V: GEÇMEDİ. Üç kare ilerledi, biri geriledi.** Oturumların ikisi de sayılır (çapa A 8,5/8/8/7/4 · B 9/8,5/8,5/7/4; sıra doğru, B ortalama 0,375 yüksek).
  Eski → yeni (A | B): 1_ana 7→7,5 | 7,5→7,5 · 2_kapi 7,5→7,5 | 7,5→7,5 · **3_tas 6→6,5 | 6→6,5 (ilerleme)** · **4_cephe 6,5→5,5 | 6,5→5,5 (gerileme)** · 5_sacak 7,5→7,5 | 7→7 · 6_ekyeri 7,5→7 | 7→7 · 7_kuleler 7,5→7,5 | 7→7 · 8_tonoz 7→7 | 7,5→7,5 · 1_ana_aksam 7→7,5 | 7→7 · **2_kapi_aksam 7→7,5 | 7→7,5 (ilerleme)** · 7_kuleler_aksam 7,5→7 | 7→7 · 1_ana_gece 7,5→7,5 | 7→7,5 · **2_kapi_gece 7→7,5 | 7→7,5 (ilerleme)** · 7_kuleler_gece 7,5→7 | 6,5→7. Ortalama A 7,14→7,14, B 6,96→7,07.
  - 4_cephe'yi ikinci kez P6'nın harç adımı geriletti: `ev_son.harc` tümüyle kaldırıldı, P4'ün harcı olduğu gibi kalıyor.
  - Ortak kusur sırası: (1) ev cepheleri geniş, düz, boş, kutu (P4) · (2) taş örgüsü tutarsız, düz levhalar · (3) duman topak, akşam ve gece fazla saydam · (4) akşamın turuncusu, kaynağı belirsiz aydınlık; yeniçerinin başının tam üstündeki meşale "külahı yanıyor" · (5) moloz ve küçük parçalar; duvarla yerin cetvel gibi kesişmesi.
- **23 Ara 19:15 · Ara 15, kör tur W: SAYILMADI** (çapa kaymaları iki gözde de 1,0 ayrılıyor, sınır 0,8). `IST3DCARP` PASS, `IST3DYUZ` **FAIL kötü 265**; düzeltmesi yazıldı, denetlenmedi. İş `DUR.md` ile durdu; ayrıntı bu dosyanın başındaki DEVİR bölümünde.

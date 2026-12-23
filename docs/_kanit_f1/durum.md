# F1 durum: DURDU (kota, `DUR.md`, 23 Aralık 19:10 UTC) · bitmedi, sürecek
Dal `wip/f1-ordugah44`. Kareler `docs/_kanit_f1/kare/`, kare aracı `tests/_cevre/ordugah_kare.tscn` (BOLUM=…, YALNIZ=…).

## NEREDE KALDIM (23 Aralık 19:11 UTC) — önce burayı oku
**Bitip karesi çekilenler (kör puanı YOK):** dökümhane (10b), mutfak, meydan, yeni gök/ağaç/ot/duman. Hiçbir yeni kare eleştirmene verilmedi; "8/10 geçti" denecek tek kare yok.
**Modellendi, pişti, kodda bağlı ama HİÇ GÖRÜLMEDİ, test edilmedi:** esir alanı (`ord_esir`), pazar (`ord_pazar`), ağıl (`ord_agil`). Dosyaları `assets/models/g/ordugah_yakin/`, önizlemeleri `kare/onizleme/`. Kod (`camp.gd`, `camp_day.gd`) modeli bulunca kendiliğinden kurar: bu kayıtla birlikte bölüm 4, 6, 8y ve 11'de ilk kez devreye girerler.
**Siper pazarı (8y):** yeni tezgâh, mal ve tente kodda bağlı, karesi ve testi yok; siperin geri kalanına başlanmadı. Otağın önü ve gece (11) yarım: fener yolu, halat, meşale, kamp ateşi kodu yazıldı, karesi hiç çekilmedi.

**Son kayıttaki kod yarımdır ve bölüm testinden GEÇİRİLMEDİ.** Son tam test (18/18 PASS, SCRIPT ERROR 0) `b4f504179` kaydının kodu içindir: `gunluk/c2.txt`. Sonraki kod için yalnız PARSECHECK PASS (418 betik) var.
Son kayıtla değişenler: `ordugah_kademe.gd` (yeni), `ordugah_hava.gd`, `ordugah_yakin_kit.gd`, `camp_day.gd`, yeni mutfak/bez/meydan modelleri.

### Sıradaki üç adım
1. **Kademe yöneticisini bitir** (`scripts/world/ist/ordugah_kademe.gd`): üçgeni çok düşürdü ama kendisi yavaş ölçüldü: 10b'de kare başına ortalama 27 ms, en çok 179 ms, 1.694 küme (yazılım çizicisi 4 çekirdeği doldururken,
   ilk 100 kare, ağ yüklemesi dâhil; yerleşik hâli ölçülmedi). Oyunda takılma yapabilir. Ölçüm: `ORDUKADEME=2` (`KADEMEHIZ` satırı), kapatma: `ORDUKADEME=0`.
   İlk bakılacak: küme sayısı (şehir ve sur düğümleri ordugâh bölgesinin dışında bırakılabilir), ilk karelerdeki `_topla` (ağ dizilerini ana iş parçacığında okuyor), `_dagit`in uzak kümede erken çıkışı.
2. **Beyaz leke** (`akis` karesi, ocağın sağı, ağacın önü): sıcak hava perdesi `ISI` (`ordugah_yakin_kit.gd`). Ekran kopyasında saydam çizilen gök ve yaprak yok, yerinde ham gök ×4 var. Parlaklık eşiği (1,5–1,9) YETMEDİ. En yalın çözüm: perdeyi yalnız
   ocağın ağzının önüne, arkasında gök/ağaç olmayan yere küçültmek ya da kaldırmak. Sonra tam test, sonra dökümhane + mutfak + meydan için iki taze kör eleştirmen (eski kare aynı oturumda).
3. **Esir alanı, pazar ve ağılın ilk karelerini çek, kusurlarını gider** (`4:esir`, `6:mutfak_yan`). `ord_agil.glb` ve `ord_pazar.glb` henüz içe aktarılmadı (`.import` yok): önce `godot --headless --path . --import`.

### Komutlar (araçlar `docs/_kanit_f1/arac/`, çalışma klasörü `S`, yoksa `/tmp/f1`)
```
export S=/tmp/f1; mkdir -p $S; A=docs/_kanit_f1/arac
godot --headless --path . res://tests/parse_check.tscn                      # PARSECHECK
BEKLE=6 ISIN=100 DOKUM=1 bash $A/kare.sh $S/k1 10b:dokum,akis 6:giris,mutfak,mutfak_yan,top,otag 11:gece 4:esir 8y:siper   # kare + üçgen dökümü
bash $A/dok.sh 10b 5 dokum                                                  # ekransız üçgen dökümü
bash $A/nokta.sh 6 "-13,-13,2"                                              # o noktadaki düğümler
bash $A/kit.sh $S/kit keci "1.6,1,1.6>0,0.6,0@40"                            # tek parça sahnesi (keci | iz | parca; ayrıntı ordugah_kit.gd başında)
bash $A/snap.sh; DIZIN=$S/snap PAR=3 bash $A/test.sh t1 4 4=market 4=caught 6 6=byz 7 7=form 8y 9 10 10b 10z 11 13 16 24o 25 43o
python3 $A/kor.py t1 $S/k1 dokum,akis,mutfak docs/_kanit_f1/kare/once dokum,akis,mutfak    # kör klasörler $S/e/t1_a, t1_b + anahtar
```
Blender: kaynaklar `docs/_ajan/blender/ordugah/` (ordugah1…6, kume, malzeme, yuz, araz, pisir, ord_paket). Bağımlılıkları: `wip/batarya40` dalında `docs/_ajan/blender/batarya/` ve mstrbought `wip/top-dokumhane` dalında `devir/blender/` (garaj/kit, malz, toplar).
Hepsi `/root/is/blender/toplar` altında bekleniyor. Pişirme: `python3 pisir.py ord_mutfak 3072 16`, paket: `python3 ord_paket.py ord_mutfak`. Boy ve örnek sayısı küme küme `pisir.py`/`kume.py` içinde; süreler `gunluk/kuyruk.txt` (küme başına 2–31 dk).
Pişmiş PNG'ler (296 MB) depoya KONMADI; paketlenmiş webp/jpg'leri burada. Daha küçük paket gerekirse yeniden pişirmek ya da webp'den küçültmek gerekir.

### Kör puan tablosu
| kare | önce A | önce B | yeni | çizim önce → şimdi | üçgen önce → şimdi |
|---|---|---|---|---|---|
| dokum | 4,50 | 5,00 | ölçülmedi | 1.763 → 780 | 4.258.145 → 1.939.912 |
| akis | 4,50 | 5,00 | ölçülmedi | 2.006 → 897 | 4.605.736 → 2.183.579 |
| giris | 4,00 | 4,00 | ölçülmedi | 1.547 → 567 * | 3.372.516 → 2.843.159 * |
| mutfak | 4,25 | 4,75 | ölçülmedi | 1.403 → 1.273 ** | 3.202.726 → 2.210.527 ** |
| mutfak_yan | 4,00 | 3,75 | ölçülmedi | 4.103 → 2.012 * | 6.684.573 → 4.667.514 * |
| top | 5,50 | 5,75 | ölçülmedi | 1.339 → 1.304 ** | 2.887.420 → 1.723.883 ** |
| otag | 4,00 | 4,50 | ölçülmedi | 1.041 → 374 * | 2.289.127 → 1.736.801 * |
| gece | 3,75 | 4,50 | ölçülmedi | 446 → ölçülmedi | 1.677.769 → ölçülmedi |
| esir | 2,25 | 2,25 | ölçülmedi | 907 → ölçülmedi | 1.227.454 → ölçülmedi |
| siper | 2,25 | 2,50 | ölçülmedi | 1.468 → ölçülmedi | 3.645.733 → ölçülmedi |

\* kademenin bir önceki sürümüyle (şehir evleri çift çiziliyordu), \*\* ilk sürümüyle ölçüldü; son sürümle yeniden ölçülecek. Motorun sayacı ön derinlik geçişini ve gölgeyi de sayar: ekrandaki üçgenin yaklaşık iki katıdır.
**GOZ_F1_3 hedefi (10b sahnesi en çok 600 bin) TUTMUYOR: 1,94 milyon.** Kalan büyük kalemler: uzak arazi ağı 86 bin, uzak renkli çadırlar, 1.160 uzak servi 58 bin, `Ortu_tas` 49 bin, yakın kit (ord_dokum 31 bin, ord_ocak 24 bin, ord_meydan 39 bin, ord_sofra 42 bin: tek parça sınırı 25 bini aşanlar var), canlı kişiler.

### Bilinen kusurlar
- `akis`: ocağın sağında beyaz leke (yukarıda). `dokum`: tabelanın sağ ucunda aynı lekenin izi. `akis` sağ kenar: ağaçların altında koyu, erimiş görünen bir sıra (sade ağ, hangi eşya olduğu bulunmadı).
- `mutfak_yan`: sağ altta köşeli düz kaya (`scenery.gd` ground_detail, `Nature.rock`; KUTU YASAĞI); yerde beyaz düz taşlar. Mutfakta aşçının başlığı ve önlüğü çok beyaz.
- `giris`: ön plan boş toprak. `otag`: önü boş, sol öndeki masanın iki kirişi ayaktan taşıyor, yeşil sancaklar düz, beyaz çıta çit düz.
- `top`: topun üstünde kahverengi düz levha (tabelanın arkası olabilir, bakılmadı). Kule ve büyük kazan (büyük ahşap yapı) eski model.
- Keçi: yuvarlatılmış gövde + kıl (`kil_giydir`) yazıldı, görülmedi, oyunda çağrılmıyor.
- GOZ_F1_2'nin istediği 6a, 9, 10, 10z, 16, 24o, 25, 43o karelerinde gökte yeşil çokgen kaldı mı: BAKILMADI. `ordugah_ocak.gd` ve `scenery.gd` düz daire dumanları duruyor.
- VISAUDIT'te 5 "ADAY burulma" satırı (Chapter4 hasan, Chapter8y biz_mizrakci ×2, osmanli_isci ×2): dokunulmayan kişiler; tabanda da olup olmadığı doğrulanmadı.
- Varlık sınırı (40 MB) AŞILDI: `assets/models/g/ordugah_yakin/` 52 MB. Paket kalitesi (`ord_paket.py`, en çok normal dokular) düşürülecek.

## Önce (birlesik44 tabanı), 16:42–16:56 UTC
İki taze kör eleştirmen, çapalar karışık ve adsız. İki oturum da sayılıyor: sıra doğru, çapa kaymaları A 0,0 / −0,25 / −0,25 / −0,5, B −0,25 / −0,5 / −0,25 / 0 (fark 0,5).

| kare | A | B | çizim | üçgen |
|---|---|---|---|---|
| giris | 4,00 | 4,00 | 1.547 | 3.372.516 |
| mutfak | 4,25 | 4,75 | 1.403 | 3.202.726 |
| mutfak_yan | 4,00 | 3,75 | 4.103 | 6.684.573 |
| dokum | 4,50 | 5,00 | 1.763 | 4.258.145 |
| akis (ek) | 4,50 | 5,00 | 2.006 | 4.605.736 |
| top | 5,50 | 5,75 | 1.339 | 2.887.420 |
| otag | 4,00 | 4,50 | 1.041 | 2.289.127 |
| gece | 3,75 | 4,50 | 446 | 1.677.769 |
| esir | 2,25 | 2,25 | 907 | 1.227.454 |
| siper (8y) | 2,25 | 2,50 | 1.468 | 3.645.733 |

Çizim/üçgen kendi kare aracımla ölçüldü. Görev yazısındaki bütçe sayıları (meydan 2.450, mutfak 2.580, dökümhane 4.320) başka araçtandır; karşılaştırma hep aynı araçla yapılır.
İkisinin de ilk yazdıkları: daire duman, düz kahverengi ocak kutusu ve sarı levha, havada duran DÖKÜMHANE yazısı, beyaz kazan ve beyaz çuvallar, düz tente, düz tabela ve direk, topak ağaç, dikenli ot, kutu gövdeli figürler, esir alanı ve siper pazarı baştan sona düz kutu.

## Kararlar
- Gök, ağaç, duman ve alev Haliç ekibinin (`wip/halic39`) parçaları, değiştirilmeden. Gök, `env.sky`'a dokunmadan uzak perdeye çizilir (`isik.gd` göğün renklerini okuyor).
- Işık `wip/batarya40`'ın `dis_isik.gd`'si, dosya aynen. Onun `isik.gd`/`look.gd` değişiklikleri ortak dosya olduğu için ALINMADI.
- `scripts/chapter10b.gd` `wip/kolel43` sürümü. Kalıbın görünen gövdesi benim parçam (kolel43 kalıbı yakında bulanık); tutuş noktaları ve pota aynen.
- `scripts/level/stage.gd`: yalnız `grip_hold`'a iki seçimli değer eklendi (`lean`, `_tut`), çünkü kolel43'ün 10b'si altı değerle çağırıyor. Birleşince kolel43'ünki geçerli.
- `ORDUGAH0=1` ortam değişkeni yeni parçaları kapatır, eski hâl kurulur.

## Akış
- 17:05 UTC · Gök, ağaç, duman ve ot bağlandı (bölüm 6, 10b, 11). Puanı henüz ölçülmedi. giris üçgeni 3.372.516 → 3.518.412 arttı; ağaç uzaklık eşiğiyle düşürülecek.
- 17:05 UTC · Ocak ve tabela pişti; kalıp, çukur, vinç, takım askısı pişiyor. Mutfak parçaları modellendi, pişmedi.
- 17:46 UTC · Ocak, döküm takımı ve sofra takımı pişti ve bağlandı. 10b kareleri çekildi (`kare/tur1/`). Kutu ocak, sarı levha, sarı şerit ve daire duman kalktı. Puan henüz ölçülmedi.
- 17:58 UTC · İki kusur bulundu ve düzeltildi: (1) sıcak hava perdesi göğü bembeyaz gösteriyordu (ekran kopyası saydam göğü içermiyor); (2) uzaktaki kalabalık sadeleşmiyordu: başlangıç ağı sadeleştiriciye yanlış veriliyordu. Ekransız dökümde `dokum` 7,71 milyondan 4,20 milyon üçgene indi; ekranlı ölçüm henüz yok.
- 18:02 UTC · Ana oturumun GOZ_F1_2 notu okundu. Kutu ocak: yeni tuğla ocakla kalktı. Gökteki yeşil çokgenler eski ağaçların uzak ağıydı; ağaçların tamamı değiştiği için 6, 9, 10, 10z, 16, 24o, 25, 43o'da da kalkması gerekir, bu bölümlerin karesi henüz çekilmedi.
- 18:06 UTC · At ayak izi, çarık izi ve tekerlek izi toprağa basılmış ize çevrildi (eskiden düz kara lekelerdi). Karesi henüz çekilmedi.
- 18:35 UTC · Yeni mutfak ve meydan bölüm 6'da ilk kez göründü (`kare/tur1/`). Puan ölçülmedi.
- 18:39 UTC · Esir alanı, pazar ve ağıl parçaları pişti (`gunluk/kuyruk.txt`); karesi çekilmedi.
- 19:08 UTC · Kademe yöneticisi: çadır, figür ve eşya uzaklığına göre dört ağ. 10b dokum 6.851.667 → 1.939.912 üçgen. Uzak figürlerdeki benek, rengi dokudan köşeye alınarak kalktı. Yavaşlık sorunu açık.
- 19:11 UTC · `DUR.md` notu üzerine çekim durduruldu, eldeki her şey gönderildi. `DEVAM.md` görünene kadar iş yok.

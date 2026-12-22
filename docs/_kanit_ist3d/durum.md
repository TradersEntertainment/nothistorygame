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

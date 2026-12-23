# B44 durum: DURDU (`DUR.md`, 23 Aralık 19:10 UTC) · dalda `DEVAM.md` görünene kadar yeni iş yok

## KALDIĞIM YER (19:12)
**Şeritler ve 456'lık paket için temiz kayıt: 8e0b18ae7** (23/23 bölüm, denetim 0). Ondan sonraki tek kod değişikliği aşağıdaki YARIM kayıttır.

### YARIM kayıt: `GDERI_GORUNUR0` (`g_deri.gd`, `g_deri_kumas.gd`)
`GOZ_B44_1`'deki "kendi başınıza hızlandırmayın" notunu görmeden yaptım; ilk ikisi hata onarımı, süre kazancı onların sonucu. İstenmezse bu kayıt tek başına geri alınabilir.
- **Yeniden görünen kişi yanlış pozla çiziliyordu**: gizliyken animasyon ilerliyor, aktarım yapılmıyor; seyreltilen kişi görününce sırası gelene dek (5 kareye kadar) ham pozda kalıyordu. Yük taşıyanın dirseği 35–50° yanlış, 37o'da 110 kez. Aynı kök W19'da yalnız yen için yamalanmıştı. Artık göründüğü karede tam güncellenir
- **Boşuna güncellenen iskelet**: "kıpırdadı mı" eşiği (0,9999999) tek duyarlıklı sayının hata payındaydı; duran dirsek atlanan karelerin %25'inde kıpırdamış sayılıyor, pencereli oyunda iskelet yeniden güncelleniyordu (20 ve 37o'da "değişti" denenlerin %99'u gürültü). Dirsek, etek, pelerin: `is_equal_approx`
- Atlanan karede dirsek, etek ve yer payı artık hesaplanmaz · birden çok ağı olan modelde yer payı yalnız ilk ağa yazılıyordu, şimdi hepsine
- Geçti: PARSECHECK 416 · 3, 10a, 12:nihat, 13:city, 17, 20, 22, 23, 26, 28o, 31o, 37o, 39o:late PASS, SCRIPT ERROR 0, denetim 0 · anahtar kapalıyken 10a PASS
- **Koşmadı**: el_esya, ayak_kayma, klip_dongu, 23'lük kümenin kalanı (21o, 26:hold, 26:hold_lose, 26o, 26o:lose, 31o:late, 32o, 36b, 39o, 43o); göz bakışı yapılmadı

### Sıradaki üç adım
1. Dalı çek, `DEVAM.md`'yi oku. YARIM kaydın eksik koşularını tamamla.
2. `GOZ_B44_2` sırası: `wip/durus43` 721d91b01 → `wip/kolel43` 8df5c44bf → `wip/agiz43` 8ab1103b0 · sonra HIZ 44'ün ALINABİLİR kayıtları (29648ea7d, 941a3d990, 3c56dbd69, f14e05d1e, dd5925b4f, be2ed611b; 13ab3c050 + 6fc95bd4e birlikte; e0d5c27df hariç), değerini `karma` sınamasında doğrula. 17 Radu, 28o Urban, 13 halay, 30 merdiven ekibine gözle bak.
3. 23 bölüm + üç denetim → yeni `ŞERİTLER ÇEKİLEBİLİR <kayıt>` satırı. Ardından yerelden gelecek yamalar birer birer (kalkan, Hikmet ve Nihat'ın duruşu, konuşma kolları, şapka, top), `İŞ 3 TAMAM`, `İŞ 5 TAMAM`, `BİTTİ`.

### Komutlar
Ortam `docs/_ajan/gorev/HAREKET_ORTAK.md`'deki gibi (Godot `/root/godot/`, ilk içe aktarma ~9 dk). Araçlar `arac/`'ta, `/root/is` altında çalışır:
```
mkdir -p /root/is/log && cp docs/_kanit_birlesik44/arac/* /root/is/ && chmod +x /root/is/*.sh
git worktree add --detach /root/is/bir origin/wip/birlesik44      # çalışma ağacı; içe aktarması gerekir (--import)
cd /root/is && ./dkopya.sh u9                                     # ayrık sınama kopyası (varlıklar bir'e bağlı)
KOSUT=2 ./ci.sh /root/is/u9 set24 3 10a 12:nihat 13:city 17 20 21o 22 23 26 26:hold 26:hold_lose 26o 26o:lose 28o 31o 31o:late 32o 36b 37o 39o 39o:late 43o     # log/set24/ozet.txt
./den.sh u9 parse tests/parse_check.tscn
./den.sh u9 el tests/_karakter/el_esya.tscn; ./den.sh u9 klip tests/_karakter/klip_dongu.tscn; ./den.sh u9 kay tests/_karakter/ayak_kayma.tscn
./gonder.sh                                                       # bir'deki kaydı uzaktakiyle birleştirip gönderir
```
- `hepsi.sh` (bütün kadro, açıyla) ve `yakin.sh` (yakın kare) `arac/{hepsi,sirt}.{gd,tscn}.txt` sahnelerini ister: `.txt`'siz adla sınama kopyasının `tests/_g37/`'sine konur, ürüne girmez
- Süre: `arac/sure_olc.diff` sınama kopyasına uygulanır, kopyalar **aynı anda** koşturulur, `SUREOLC` satırı okunur (ayrı anda ölçülen iki koşu arasında makine %10–17 oynuyor) · `arac/sapma_olc.diff`: atlanan karede çizilen pozun sapması
- Profil: HIZ 44'ün `tests/_hiz44/profil.py`'si, iki çıktının farkı `arac/profkiy.py a.txt b.txt 40`

### Kör puanlar (İş 2, iki eleştirmen, ayak / gövde, 10 üzerinden)
| tur | 1. önce → sonra | 2. önce → sonra |
|---|---|---|
| 1 | 6,40 / 6,67 → 6,87 / 6,87 | 7,03 / 6,77 → 7,23 / 6,73 |
| 2 | 6,43 / 6,57 → 6,90 / 6,57 | 6,87 / 6,70 → 7,40 / 6,73 |
| 3 | 6,50 / 6,80 → 6,97 / 6,87 | 6,97 / 6,97 → 7,30 / 7,00 |

Hedef olan 8'e hiçbir tur varmadı. Dik duruş ve kumaş verisi bu turlardan sonra geldi, kör puanı yok.

### Süre (HIZ ekibine)
`GDeri._tum`, µs/kişi, üç ağaç aynı anda, başsız; 26 iki turun ortalaması, 13:city yalnız 30 kare sayıyor (kaba):

| | taban (İş 3 öncesi) | 8e0b18ae7 | YARIM kayıt |
|---|---:|---:|---:|
| 26 (115 kişi) | 258 | 287 (+%11) | 279 (+%8) |
| 13:city (41 kişi) | 419 | 476 (+%13) | 424 (+%1) |

Sınır +%10. 26'nın profilinde yeni gelen yük (ms/kare, 167 kişi): `_dirsek_don` 0,86 · `etek_guncelle` 0,59 · `_yer_yaz` 0,40 · `_diz_yon` 0,25 · `_taban_v` +0,18 (çağrı 109 → 169) · `_egil_basar` 0,14. Yakın sahnede ayrıca `_onculuk` + `_onculuk_geri` 0,21 (16 kişi), `_topuk_uzat` 0,09, `_egim_y` (430–800 çağrı; düz yerde sonucu hep 0). İlk üçü YARIM kayıtta yalnız tam karede çalışıyor.

### Bilinen kusurlar
- Hikmet ve Nihat'ın duruşu (Nihat geriye yaslanıyor, çenesi önde): yerelde, dokunulmadı
- 140° dönüp yürürken ayağın kalkışında tek karelik kayma: Fatih 6,9 / 2,8 cm, Urban 6,8 / 5,2 (toplam / en çok)
- Fatih konuşurken toplanma adımında ayağı 14,6°/kare dönüyor (durus43'ün ağacında da)
- Kumaş: Tolga hızlı yürüyüşte %0,85 (dik duruştan önce 0,64) · `giustiniani` ölçülemedi (araç ek pelerin kemiğini tanımıyor)
- Kişi, kendi hesabından sonra aynı karede görünür yapılırsa ilk karesi hâlâ sapabilir (10a Nihat, dirsek 12–13°, tek kare) · 25 m'den uzakta etek kemiği atlanan karede 1–3° geride
- 17'nin sandalında oturaklar (`chapter17.gd:786`) ve kadırga oturakları `Props.box`
- Kareler: `kare/on_*.jpg` ve `kare/arka_*.jpg` (158 model; üst sıra dik duruş kapalı, alt sıra açık), `kare/migfer.jpg`

## Kayıt (eskiden yeniye)
UTC saat · ne bitti · sayı · ne kaldı

- 13:55 · içe aktarma (864 GLB) · 8 dk 39 sn · `docs/` ve `assets/audio/voice` için geçici `.gdignore` (kaydedilmez)
- 13:56 · PARSECHECK (onarım ağacı 9578a9b6) · `PASS scripts=413 ortak=6` · İş 1 bölümleri üçerli koşuyor

## İş 3: çakışmalar (dosya · ne vardı · nasıl çözüldü)

### agiz43 (8691eb22)
- `g_deri_yuz.gd` `kur` · onarım çene tablosunu modele göre alıyor, ağız ekibi `ic_m` işaretini koyuyor · ikisi de kaldı
- `g_deri_yuz_yama.gd` `yaz` · onarım çağıranın dizisine yazmayı kesmişti, ağız ekibi uzak dudak payını biçime bağladı ve `ic_m`, `pay` ekledi · pay yerel değişkende (`dud`), dizi değişmez
- `g_deri_yuz_yol.gd` `_sus_hiz` · onarım son durakta taşan sınavı düzeltti, ağız ekibi kısa susta (`SUS_KISA`) rampayı ağırlaştırdı · sınır denetimi önce, rampa sonra
- `g_deri_yuz_yol.gd` `_ham` · onarımın uzak hız/dar payı ile ekibin uzun orta sesi · uzun orta, rampadan önce eklenir; uzak payı ikisine de işler

### durus43
- `g_deri.gd` `_son` · onarım oturma geçişini gerçek süreyle ilerletiyor, ekip etek sırasını ekledi · önce `_otur_gecis(_sdt)`, sonra `_etek_ser()`
- `g_deri.gd` `_eylem` · onarım eylemi devralanın payını saklıyor, ekip gövde kaymasını (`govde_ofs`) ve eğilme duruşunu ekledi · devralma kaydı durur, gövde kayması geri alma kolunda yeniden yazılır, durma süresi eğilme açıkken bu karenin yolundan sayılır
- `g_deri.gd` `_ayak34_hazir_ic` · dinlenme artık 0..1 pay, ekip ayak düzlemini eğimle çarpıyor · iki çarpan birlikte
- `docs/_ajan/gorev/DEVAM43.md` · iki ekip notu · ikisi de kaldı

### kolel43 (15880f22)
- `g_deri.gd` `g37_anahtar` · üç ayrı ek · birleşim (73 ad)
- `docs/_ajan/gorev/DEVAM43.md` · iki not · ikisi de kaldı
- `assets/models/g/kadro/fatih.glb` · kol ekibi gövde ağını (kol altı), ağız ekibi yüz ağını değiştirmiş · gövde kol ekibinden, yüz ağı ve dokusu ağız ekibinden (`tools/model/yuz_tasi.py`); denetim: gövde kol ekibininkiyle, yüz ağız ekibininkiyle bire bir aynı, animasyon ve düğümler aynı
- `kadro_katalog.json` · 22 modelin `bayt`'ı eski kalmıştı (pişmiş kalabalık eski ağı okuyabilirdi) · `tools/model/katalog_bayt.py --yaz`, sonra fark=0

### kumas43 (455d6e68; son satırında PARSECHECK PASS)
- `g_deri.gd` iskelet kurulumu · iki taraf da kemik ekliyor · ikisi de: önce dirsek, sonra etek kemikleri
- `g_deri.gd` ağ önbelleği anahtarı · iki taraf da ek yazmış · ikisi de anahtarda
- `g_deri.gd _etek_kur` sonu · dirsek bölmesi ve kumaş düzeltmesi · dirsek önce, `Kumas43.uygula` en sonda
- `g_deri.gd _son` · aktarım atlanan karede iki kemik takımı · ikisi de güncellenir
- `g_deri.gd` dosya sonu · iki ayrı işlev · ikisi de
- `g_deri_pisir.gd` tuz listesi · bizde ikili betik (.gdc) okuması, onlarda yeni dosya · ikisi de (`g_deri_kumas.gd` listede)
- Birleşmenin kendi tuzağı: `_etek_skin` anahtarı yalnız model ve ağ adıydı, dirsek ve yen kemikleri bağ sayısını değiştiriyor · bağ sayısı anahtara eklendi
- **Model verisi (`assets/models/g/kadro/kumas/`) o dalda henüz yok**: veri gelene kadar kod etkisiz (kapı kendiliğinden kapalı) · PARSECHECK PASS 414, ortak 6

### agiz43, ikinci alış (83d3760f, 15:26)
- `g_deri_yuz_yama.gd yaz` · onarım çağıranın dizisine yazmıyor (susan kişide "değişmediyse yazma" kapısı), ekip u/ü'nün içini ve uzak dudak çizgisini ayarladı · ikisi de: yeni ayarlar, dudak dolgunluğu ayrı değişkende
- `fatih.glb` · yine gövde kol ekibinden, yüz ağızdan (`yuz_tasi.py`)
- **Gölge önbelleğinin anahtarı tek** (`B44_not_ao.md`) · ekibin elle üretilen `IZ` listesi, `iz.py` ve `yama.py`'deki yazımı kaldırıldı · `kisi_ao` anahtarına ağın kendi imzası giriyor (`_etek_agirlik`'in anahtarı: `_glb_imza` + etek, yen, omuz, kumaş, yama geçişleri), yani yalnız model dosyası değil ağı değiştiren her geçiş de eski gölgeyi geçersiz kılar · ekibin kesim halkası düzeltmesi (`ao_esle`: yama halkası gövdenin örtmesini alır) duruyor
- `kadro_katalog.json` · 18 modelin `bayt`'ı yeniden yazıldı

### durus43, sekizinci paket (139a51a5, 14:42)
- `g_ayak.gd` durunca havadaki ayak · onarım (DURIN) ayağı indiği yere basıyor, ekip (INERAYAK) yayı ve süreyi kalan yükseklik ile yoldan buluyor · ikisi de: iniş yeri DURIN'den, yay ve süre INERAYAK'tan; tek süre değişkeni (`adim_t`), DURIN'in kendi süresi yalnız INERAYAK kapalıyken
- `g_ayak.gd _dur` adımın başladığı poz · onarım eriminden çıkmış ayağı (ADIMGOR), ekip bekleyen arka ayağı (BEKLE) göründüğü pozdan kaldırıyor · iki koşul birlikte
- `g_ayak.gd _yuru` bırakılan ayak · ekip parmak ucunu çizilecek yana dönüşle buluyor (TOPUKGEC), onarım farkı baştan söndürüyor (SAVUR) · ikisi de
- `g_deri.gd _ayak34_hazir_ic` · onarım dayanak pozunu duruşun ağırlığıyla karıştırıyor (DURGEC), ekip eğilmede gövde kaymasını düşüyor · ikisi de
- `g_deri.gd g37_anahtar` · dokuz yeni ad (ADIMTOPUK, AGIRLIK, BEKLE, TOPUKGEC, INERAYAK, ADIMBOY, KIRPHEP, KALKADIM, KOSINIS) · birleşim
- `tests/_g37/serit43.gd` · iki tarafın yeni sahneleri · ikisi de

### kolel43, ikinci alış (959328e3, 14:37)
- `g_deri.gd g37_anahtar` · üç yeni ad (TEMAS, SANDIKALT, DAVUL) · birleşim (98 ad)

## İş 5: bilinen açıklar

### 5.3 duraklatma (kapandı)
- Kök · "son hesaptan bu yana geçen süre" motorun kare sayısıyla ölçülüyordu; duraklatmada kare sayısı akıyor, sürünce ilk karede süre 0,25 sn'ye kırpılıp geçiş atlıyordu
- Düzeltme · `GDeri._kare_no()`: kişinin işlemediği kareler düşülür (kol salınımı, sarkıtma, yen, parmak, kalkan, yük, el anlık pozu)
- Aynı kalıp başka yerlerde · duvar saatiyle süren görünen hareket ve bekleyişler oyun saatine (`GameState.play_time`) geçti: yazı eli, yontma, etek rüzgârı, kürek, yedek bölük ritmi, talim, alet sallama, 2/4/8/13/26/31o, tırmanış el titremesi, bakış dönüşü. 4'ün 5 sn'lik tutulması duraklatmada da ilerliyordu
- Ölçü (`tests/_onar/A2_goz` sen=sakla, sürdürmenin ilk karesi, üst kol) · nihat2 20,3 → 2,9° · fatih 22,6 → 2,5° · yeniçeri sol el 19,6 → 3,6°

### 5.2 yürüyüşten konuşmaya geçişin son karesi (kapandı)
- Kök · bilek ve ön kol düzeltmesi hız sınırlı söner; ağırlık 0,2 sn'de sıfıra inince döngü kalan düzeltmeyi (14,5°) tek karede bırakıyordu
- Düzeltme · çıkış, sınırlayıcının kalanını da bekler (`_duz_kalan`, `GDERI_DUZKALAN0=1` eskisi)
- Ölçü · fatih sol bilek 13,8 → 3,4° · nihat2 sağ bilek 14,5 → 2,1° (hikmet, yeniçeri ≤ 3,6°)

### 5.4 paltosunda el ve öbür işler (kapandı)
- Kök 1 · yürüyüş dalı kolları doğrudan yazıyor, iş pozu en hızlı adımla başlıyordu · `Rig._dvr_basla/_dvr_uygula/_is_k` (`GDERI_POZDEVIR0`): yürüyüşe girerken bırakılan pozdan 0,4 sn'de devralınır
- Kök 2 · yürürken iş verilince bilek düzeltmesi bir karede siliniyordu · söner (`GDERI_ISSON0`)
- Ölçü (sen=isli, nihat2/fatih/cengiz, derece/kare) · yürüyüş başı el 23 → 7 · iş verilmesi bilek 33 → 4 · durma ön kol 18 → 9
- Aynı kusur öbür işlerde (tabanda da var) · yük, itme, çekiç: işin el hedefi bir karede açılıp kapanıyordu, erim sınırını 1 mm aşan el IK'den açılara dönüyordu · bırakma karışımı işlere bağlandı, erim sınırı sürekli (`GDERI_BKIS0`) · yük bırakma 88 → 8, yük alma 58 → 12, çekiç başı 77 → 24 · tırmanış dışarıda (26'da eli basamaktan çekiyordu, KAVRAMAAUDIT 6)

### Aramada bulunan bacak kusurları (tabanda da var, kapandı)
- Durunca öndeki diz bir karede geriye kırılıyordu (nihat2 57°/44 cm) · diz yönü klibin bütün bacağından alınır (`_diz_yon`, `GDERI_DIZYON0`) · 57 → 13°
- Duran Fatih'in geride kalan ayağı tek karede 54° düzleniyordu · topuk kalkışının üst sınırı aşılınca eğim korunur, adım görünen yerinden başlar (`GDERI_ADIMGOR0`) · 54 → 6°
- Yürüyüş başında baldır kendi ekseninde 15-35° dönüyordu · bacağın dayanak pozu duruş ile klip arasında 0,4 sn'de karışır (`GDERI_DURGEC0`) · 35 → 13°
- Yeni yürüyüşün ilk karesinde ayak eski yürüyüşün yönüne dönüyordu (25°) · kilit yönü yürüyüş başında unutulur · 25 → 12°

### 5.1 Fatih koşusunda kalça sıçraması (kapandı)
- Kök · Fatih'in koşu klibi yerinde değil; ilerleme ilk anahtardan son anahtara doğrusal çıkarılıyor, açık döngünün son → ilk aralığındaki yol ve ilk anahtarın zaman kaydırması hesaba katılmıyordu
- Düzeltme · dikişteki yol iki komşu aralığın hızından, δ payıyla (`_dikis_payi`, `GDERI_KOKDIKIS0`)
- Ölçü (A2 sen=kos) · kalça 6,3 → 1,6 cm/kare (3,6 m/sn), 5,6 → 1,5 (2,6 m/sn); nihat2 1,2 · 474 klibin taramasında (walk/run/idle, bütün kadro) kök kaymalı klip yalnız Fatih'in walk ve run'ı

### 5.5 31o ip kangalı (kapandı)
- Kusur gerçekti · kangalın etkileşim kutusu kamerayla geliyor, ön yüzü gözün 12 cm önünde kalıyordu: bakış ışını hep ona çarpıyor, istem ekranda kalıyor, öbür etkileşimler kesiliyordu · kutu alınırken silinir
- Bütün oyunda aynı kalıp (kameraya bağlanan ve etkileşim kutusu olan nesne) tarandı: 50 bağlama yeri, başka yok

### 26'da oyuncunun yüzüne duran taşıyıcı (kapandı)
- Belirti: Giustiniani merdiven repliğini söylerken bir taşıyıcı oyuncunun 40 cm önünde durup onu örtüyordu (VISAUDIT personhidden, üç koşunun ikisinde)
- Kök: görüş çizgisi ölçüsü çizginin ilk %5'ini saymıyordu; 6,7 m'lik çizgide bu, gözün önündeki 34 cm. Pay kaldırıldı, yalnız gözün arkası sayılmaz (`hud.gd sightline_gap`)
- Aynı pay başka yerlerde: `wall_fight.gd` (taşıyıcı, işçi), `person.gd sight_blocked`, `chapter20.gd` · üçü de düzeltildi; `walker.gd` ve `duelist.gd` zaten doğru

## İş 2: görüntü (önce bc288f07b / sonra bu dal)
- Çekim: `serit43`, 5 kişi (Hikmet, Nihat, Fatih, yeniçeri, Bizanslı kadın) × durma 8 sn, durup konuşma, 90° dönme; önden 3/4 ve yandan, 12'şer kare
- Kendi bakışım: nefes ölçülü, düşük omuz sakat durmuyor (küçültme gerekmedi); dönüşte ayaklar artık dolanmıyor, Fatih'in elleri birbirini tutuyor
- 1. kör tur (iki eleştirmen, 30 adsız şerit, ayak / gövde): önce 6,40 / 6,67 → sonra 6,87 / 6,87 · önce 7,03 / 6,77 → sonra 7,23 / 6,73 · ama iki gerçek gerileme gösterdiler, ikisi de kökten kapatıldı:
  - **Fırlayan ayak** (bütün yürüyenlerde): durus43'ün itiş evresinden sonra ayak 0,26 sn'lik yavaş başlayan bir eğriyle kapanıyor, gövdeye göre 6 m/sn'ye çıkıyordu (eskiden 3,1). Yol kalan salınıma yayıldı: Hikmet 6,0 → 3,8, Fatih 5,5 → 3,8 m/sn (1,3 m/sn'de); 0,7 m/sn'de 3,6 → 2,3; 2,0 m/sn'de 7,2 → 5,4. İtiş evresi duruyor (`GDERI_SAVUR0`)
  - **Kaz adımı** (Fatih; tabanda da vardı): yürüyüş, ayak inmek üzereyken bitince ayak 6 cm'den yeniden 12 cm'ye kalkıp 0,3 sn sonra basıyordu. Şimdi 0,17 sn'de tek inişle basar, arkadaki ayak toplanır (`GDERI_DURIN0`)
  - **İleri uzanan el** (Hikmet, Nihat): kolel43'ün görünen bilek ekseni eli öne eğik ön kolun çizgisine diziyordu; gevşek el artık düşeye yaklaşır, düşeyi geçmez (`GDERI_SARKEL0`)
- 2. kör tur (iki yeni eleştirmen): önce 6,43 / 6,57 → sonra 6,90 / 6,57 · önce 6,87 / 6,70 → sonra 7,40 / 6,73 · ikisi de aynı gerilemeyi gösterdi, kapatıldı:
  - **Dönüş sonunda yana yıkılan gövde** (herkeste): durus43'ün omuz eğimi klibin kendi eğimine biniyor, ayaklar adımdayken de sürüyordu. Omuz çizgisi (dinlenmeye göre) kadında 8,4°, yeniçeride 6,4° idi (eskiden 3,3°). Eğim yarıya indi, adımda omuz düzelir, adım bitince yavaşça döner: dönüş sonunda kadın 6,9 → 3,7°, yeniçeri 4,9 → 1,8°, Nihat 3,0 → 0,2° (`GDERI_CANOMUZ0`)
- 3. kör tur (iki yeni eleştirmen, son hâl): önce 6,50 / 6,80 → sonra 6,97 / 6,87 · önce 6,97 / 6,97 → sonra 7,30 / 7,00 · yana yıkılma bir daha geçmedi; tek tutarlı gerileme Nihat'ın duruşu, kapatıldı:
  - **Dizleri bükük, kalçası geride duran Nihat**: 5.2'de diz doğru yöne (öne) çevrilince duruşun 11°'lik bükümü görünür oldu. Kök daha derinde: 158 modelde düz çizilmiş bacağın diz kemiği çizgiden -15..+16° sapıyor (Nihat -6,5°). Büküm artık modelin kendi düz bacağından sayılır, leğen yüksekliği de aynı açıdan (`GDERI_DIZDIN0`) · bütün kadroda geçerli
- Ölçü: ayak kayması 0 (beş koşu), el_esya 0, klip_dongu 0 (158 model), kare sıçraması 14° üstü yok (yürüme, durma, konuşma; 1,2 ve 0,7 m/sn)
- **İŞ 2 TAMAM** (15:17)

## İş 4: ana oturumun yamaları
- 14:38 · `B44_not_masaustu.md` alındı · `tests/check_outcomes.py` Windows yaması uygulandı (76 sonuç, okunmayan 0) · `.github/workflows/release.yml` main'deki son hâline getirildi (c7fff8fea ile aynı)
- Paketlenmeyen yolu yükleyen ürün kodu arandı (`tests/`, `tools/`, `docs/`, `installer/`) · `preload` yok · `load` olan yerlerin hepsi ya `ResourceLoader.exists` ile korunuyor ya da yalnız sınama çeşidinde çalışıyor (6 `=byzyuru`, 12b `=yuru`, 20 `--kim=`, hud `LAYOUTAUDIT`)
- Not gereği 456 koşuluk tam paketi masaüstü istasyonu koşuyor; burada değişen dosyaların bölümleri koşulur

## İş 3 test (agiz43 + durus43 + kolel43)
- Üç birleşme arka arkaya yapıldı, testler üçünün üstünde bir kez koştu (her birinin ardından ayrı koşu yapılmadı)
- 14:25 · PARSECHECK PASS 413, ortak 6 · 0372e28c'de 26, 13:city, 31o, 12:nihat, 37o, 3: hepsi PASS, SCRIPT ERROR 0, denetim 0

- 15:14 · yürüyüş ve omuz düzeltmeleriyle (149dd2fc): 26, 20, 20:hit, 12:nihat, 13:city, 3, 37o, 23, 10a, 31o, 43o · hepsi PASS, SCRIPT ERROR 0, denetim 0
- 15:27 · diz düzeltmesi ve kumaş koduyla (8a5c348b sonrası): 12:nihat, 3, 37o, 10a, 22, 28o, 31o, 39o, 43o, 20, 13:city, 26 · hepsi PASS, SCRIPT ERROR 0, denetim 0

### İkinci alış (agiz43 83d3760f + durus43 139a51a5 + kolel43 959328e3) sonrası
- **Sessiz çakışma** (git göstermedi, PARSECHECK yakaladı): `Yama.gunduz` artık sayı alıyor · `g_deri_yuz.gd` kapısı `Yama.ortam(_yama) * 0.02` ile ölçer; yanak gölgesi eşlemesi konuşmayan kişide de çalışsın diye `_yama_adim`'dan çağrılır
- **Yerde kayan ayak, kökü benim `SAVUR` düzeltmem** · farkın sönüşü bırakılıştan 0,05 sn sonra başlıyor, parmak daha yerdeyken ayak sürükleniyordu · artık çizilen tabanın yerden yüksekliğiyle (1,2–3 cm) başlar; döngü basışta derken erimden çıkan ayak da havadaki payını alır
  - Ölçü (`serit43`, 10 yürüyüş/dönüş/koşu/durma kipi × 6 kişi, toplam / en çok cm/kare ortalaması): 4,83 / 1,87 → **1,27 / 0,55** (durus43'ün kendi ağacı 1,41 / 0,53) · salınımın en hızlı anı 4–5 m/sn (kapalıyken 5–7): fırlama geri gelmedi
  - Kalan: 140° dönüp yürürken Fatih 6,9 / 2,8 ve Urban 6,8 / 5,2 (ekip ağacında 4,2 / 1,7 ve 2,0 / 0,7): ayağın kalkışında tek kare
- **37o halatçıları** · ipi bırakan ya da yeni varan azap kolu inmeden yeniden uzanınca iki geçiş üst üste biniyor, gövde asılırken eller 25–60 cm geride kalıyordu (düşük kare hızında KAVRAMAAUDIT 4 satır; normalde de 2 kare) · kol önce iner, sonra uzanır (`HALAT_DUR`) · 7 kare/sn'de ve normal hızda 0
- **17 şehzade** · koltuk altındaki kitaba el 0,2 sn geç geliyordu (benim `BKIS` geçişim) · kolun taşıdığı eşyada geçiş yok
- KAVRAMAAUDIT'e dokunulmadı: "yolda olan el ölçülmesin" denendi, denetim gevşetmek olacağı için bırakıldı
- Fatih konuşurken toplanma adımında ayağı 14,6°/kare dönüyor · durus43'ün `ADIMTOPUK`'u (topuk 61° kalkıkken adım), onların ağacında da aynı; eğri pürüzsüz, dokunulmadı
- 16:47 · PARSECHECK `PASS scripts=414 ortak=6` · ayak_kayma 0 · klip_dongu 0 (158) · el_esya 0 (136)
- Bölümler, SAVUR düzeltmesinden önce: 2, 4, 5, 8y, 10a, 10b, 10g, 22, 29, 30o, 31o, 32o, 33o, 34o, 17o, 18 · sonra: 3, 10a, 12:nihat, 13:city, 17, 26, 28o, 33o, 37o · hepsi PASS, SCRIPT ERROR 0, denetim 0 (17 ve 37o yukarıdaki iki düzeltmeden sonra)

### Not 3: kumaş verisi, kolel43, durus43'ün 9. paketi, dik duruş
**ŞERİTLER ÇEKİLEBİLİR 8e0b18ae7**

- Dördü nottaki sırayla alındı. Çakışmalar:
  - `g37_anahtar` (üç kez): birleşim, şimdi 105 ad (`ISAGIR`, `EGIMDUR`, `EGIMTABAN`, `YOKUS`, `DIKSIRT`, `YATYER` eklendi)
  - `g_deri.gd` `_durus_sal`: çalışanın çöken dizi (durus43 `isa`), modelin kendi düz bacağından ölçülen bükümün (`DIZDIN`) üstüne biner
  - `g_ayak.gd`: iki yeni alan kümesi yan yana · benim yerden kesilme payım da artık eğik yüzeyden ölçülür (`_zs_yer`)
  - Sessiz olan: kolel43'ün kalem → kitap geçişi ile benim `BKIS` geçişim aynı satırda · koltuk altındaki kitabı taşıyan kolda benimki susar, onlarınki sürer
  - Dik duruş yaması alanı astardan ve kumaştan **önce** uyguluyordu; kumaş verisi köşeleri özgün yerlerinden tanıdığı için kumaştan **sonraya** alındı. Astar kopyaları alanla gider, modelin kendi astarının ek payını almaz. Önbellek anahtarı tek (`_glb_imza`)
- **Kumaş puanı** (`tests/_kumas43`, 157 model; durma, kalkış, yürüyüş, hızlı yürüyüş; 8 yön, en kötü karenin ortalaması), dik duruş kapalı → açık: delinen pay %0,318 → 0,325 · göze batan yama %0,137 → 0,138 · kesişme 5,9 → 6,0 cm. Kumaş verisi olmadan 1,11 / 0,52 / 12,3. En çok artan Tolga: %0,64 → 0,85, yalnız 1,9 m/sn'de, yama yok. `giustiniani` ölçülemedi (araç ek pelerin kemiğini tanımıyor); aynı gövdenin `giustiniani2`'si 1,11 → 1,21
- **Göz**: 158 modele önden ve arkadan, dik duruş kapalı ve açık bakıldı · tek gerileme peçeli Bizanslı kadın: örtü omuz arkasında deliniyordu. Payı 0,35'e indirildi (`durus_olc.py` `AZ`), delik eski boyuna döndü. Oyunda yalnız 14'te, otururken var · `dikdurus_once_sonra.jpg` (üst eski, alt yeni)
- Yatan kişi yere oturuyor, eller karnında
- **Miğferdeki tel halka** (`B44_not_migfer.md`): `biz_muhafiz`'de gövdeye bağsız 68 üçgenlik sorguç şeridi, uzakta üçgen tele dönüyordu · silindi (`tools/model/ada_sil.py`), başka hiçbir dizi değişmedi · 158 modelin başında kopuk ince ada tarandı: dışarı sarkan başka yok, kalanlar ağız içi, gözlük, diş ve sorguç taşı
- **26 merdiven**: merdivene yeni geçen erin tutacağı basamak omzunun 3,7 cm önündeyken kol oraya katlanamıyor, el 2,6 cm açıkta tutuyor sayılıyordu (her kare ölçülen bir koşuda tek kare). Kavrama uzak erimde uygulanmıyordu, artık yakın erimde de uygulanmaz · denetim değişmedi
- 18:12 · PARSECHECK `PASS scripts=416 ortak=6` · klip_dongu 0 (158, kumaş uyarısı yok) · el_esya 0 (136) · ayak_kayma 0 · düz yolda ayak ölçüsü aynı (1,27 / 0,55 cm)
- Üç ekip birleşince: 20, 8y, 30o, 10b, 17, 37o · dik duruşla: 3, 12:nihat, 13:city, 22, 14, 28o, 10a, 26 · **son ağaçta 23 bölümlük küme: 23/23 PASS**, SCRIPT ERROR 0, denetim 0 · miğferden sonra 23 ve 26 yeniden, temiz
- Ekiplere: 17'nin sandalında oturaklar (`chapter17.gd:786`) ve kadırga oturakları hâlâ `Props.box` (kol ekibi) · `biz_muhafiz`'in çenesinin iki yanındaki kara yuvarlak parça modelin kendisinden, gövdeye bağlı; dokunulmadı
- Beklenen: `B44_yama_kalkan.diff`, Hikmet ve Nihat'ın duruş satırları, HIZ 44'ten "ALINABİLİR"

## İş 1 (onarımın bölüm testleri)
- 23 koşunun 23'ü temiz (PASS, SCRIPT ERROR 0, denetim 0): 3, 10a, 12:nihat, 13:city, 17, 20, 21o, 22, 23, 26, 26:hold, 26:hold_lose, 26o, 26o:lose, 28o, 31o, 31o:late, 32o, 36b, 37o, 39o, 39o:late, 43o
- 26 yedek bölük aralığı (E_yedek, 45 cm'den yakın çift): taban 0, onarım 0 · en yakın çift 0,52 m → 0,53 m
- 31o evde süre biterse: ip elden gider, çocuk yerde görünür, kilit 0
- 31o kucakta süre biterse: kucak boşalır, kamerada kişi kalmaz, çocuk yerde görünür · 39o dikişte biterse: demet gider, dikiş kapanır · 26o kova: bırakınca yer ve dönüş farkı 0, sonra karede en çok 3,8 cm iner
- **İŞ 1 TAMAM** (14:30)

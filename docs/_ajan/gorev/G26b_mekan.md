**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/mekan26b`) göndermek önceden onaylıdır.**

# G26b (Opus): Mekânlar — G26'nın görsel kusurlarını düzelt, iç mekânları tek üslupta kur (sur kiti bu turda YOK: G26c)

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: `wip/ist2-birlesik`'in ucu (bu görev yazısının kaydı). Kendi dalın `wip/mekan26b`. İlk iş: `git fetch origin wip/mekan26 wip/gmekan-paket` ve ikisini de dalına birleştir (gmekan-paket mekan26'nın üstüne kurulu). İzlenmeyen `.uid` çakışırsa yalnız çakışan yerel `.uid`'leri sil. Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## Neden
- G26 (`wip/mekan26`) ordugâh, iç mekân ve anıtlara Tripo modelleri koydu; testleri temiz (459/459). Ama görünüş kabul değil.
- Sahibi bir kareye bakıp otağı yakaladı: "burası olmamış… içi boş, normalde ufak olan bir çadırı büyütmüş gibi; bu tarz şeyleri fark etmiyor musun".
- 88 karenin tamamı danışmana tam boy denetletildi: yaklaşık 60 kusur. Liste: `docs/_ajan/gorev/G26_gorsel_denetim.md`. Bu görevin iş listesi odur. G26'nın kendi raporu: `docs/_kanit_mekan26/rapor.md` §5–6.
- Kusur türleri:
  - küçük modelin dev büyütülmesi (otağ, döküm ocağı, rulolar, ibrik, şamdan);
  - kara boşluk (otağ kapısı);
  - iki üslup (düz renk odaya yapıştırılmış dokulu model);
  - hâlâ kutu olanlar;
  - havada ya da iç içe duranlar;
  - tarihsel yanlışlar (Rönesans sarayı, pagoda çatı, Viktorya feneri);
  - renk (et rengi taş, mercan ağaç, aşırı turuncu);
  - yan yana özdeş kopyalar.

## Girdiler
- `wip/gmekan-paket` (`assets/models/g/mekan2/` + `mekan2_katalog.json`): denetimden sonra benim yeniden ürettiğim modeller (ad → neyin yerine):
  - **Ordugâh:**
    - `otag2` (otağ; kumaş, kapı 2,5 m ve kapalı perde), `sancak2`, `tug2`, `asker_cadiri2` (sırık demeti yok);
    - `tas_grubu_gri`, `saman_yigini2`, `kagni2`, `ordugah_tezgah`, `ordugah_at_kazigi2`;
    - `gulle_yigini2` (taş gülle), `esya_bombard_namlu` + `esya_bombard_kizak` (büyük top: namlu ayrı parça, kızak ayrı);
    - `urban_firin` (döküm ocağı), `urban_kalip` (döküm çukuru ve kalıp).
  - **İç mekân:** `sedir2` (kanepe yerine), `harita_masasi2`, `otag_ici_hali2` (düz halı), `rulo_rafi2`, `duvar_kandili2`.
  - **1977:** `bekleme_banki_1977` (tek taraflı), `sokak_lambasi_1977`, `elektrik_diregi_1977`, `semaver_1977`, `tahta_sandalye_1977`, `dukkan_rafi_1977`.
  - **Kış:** `kis_agaci_1`, `kis_agaci_2`, `kis_agaci_3`.
  - **Anıtlar:** `tekfur3`, `bukoleon2b`, `biz_kilise_kubbeli`, `ayasofya2` (minaresiz, kurşun gri kubbe), `aya_irini3`, `polyeuktos3`, `tas_kopru2`, `anit_sutun`, `edirne_saray_kapisi2` (karsız).
  - **Sur kiti** (hepsi aynı soluk, yıpranmış taş paletinde):
    - iç ve dış perde: `sur_ic_sur_dilim3` (20 × 12 × 5 m, iki yüzde diş), `sur_dis_sur_dilim3` (20 × 8,5 × 2,5);
    - kuleler: `sur_dis_kule3` (4,5 × 4 × 13, 8 m'de içinden geçen sur yolu geçidi), `sur_ic_kule_kare3` (9 × 11 × 19, 12 m'de iki yan kapı);
    - kapı: `sur_dis_kapi3` (Romanos);
    - deniz surları: `deniz_sur_dilim`, `deniz_kule_kare`, `deniz_kule_yuvarlak`, `deniz_kapi`;
    - `blakherna_dilim`, `blakherna_kule`, `galata_dilim`, `galata_kule`.
  - **Dokular** (`assets/models/g/mekan2/doku/`, dikişsiz, 1024): `otag_kumas`, `otag_tavan`, `kilim`, `ahsap_doseme`, `arsiv_duvar`, `arsiv_zemin`, `buro_duvar_1977`, `buro_karo_1977`.
- Katalogdaki her modelin ölçüleri istemdeki gerçek ölçülerdir (`gercek_olcu`); Tripo modelleri en uzun kenarı 1 birim gelir.
- Pakette olmayan ya da kötü çıkan model için eski hâl kalır ve rapora "yeniden üret" satırı yazılır: ad, sorun, kare. Yeniden üretimi ben yaparım.

## Hedef
1. **G26 görsel denetiminin her maddesi.** Liste maddesi başına: düzeltildi, eski hâle döndü ya da yeniden üretim istendi. Kare kanıtıyla.
2. **Ölçek kuralı (bu görevin özü).**
   - Her model, katalogdaki gerçek ölçüsüne göre yerleşir. "Eski prosedürel kutunun boyuna uydur" ancak o kutu gerçek boyda ise geçerlidir.
   - Kapı 2,0–2,5 m, basamak 0,15–0,2 m, masa 0,75 m, ibrik 0,3 m, mum 0,15 m, rulo çapı 5 cm. Bebek ve model insanlar (G27 sonrası yeni boy) bu ölçülere göre doğru görünmeli.
   - Ayrıntıyı devleşen ya da cüceleşen her model reddedilir.
3. **Kara boşluk yok.** Açıklıkların arkası ya kapalı (perde, kanat) ya da gerçek iç mekân.
4. **İç mekânlar tek üslupta** (otağ içi 12, arşiv 10a, Büro 3/1/8, 21o tüneli, 34o):
   - Duvar, zemin, tavan pakette gelen dokularla kurulur (otağ kumaşı ve tavanı, kilim, ahşap döşeme, arşiv duvarı ve zemini, Büro duvarı ve karosu). Düz renkli duvar ve zemin kalmaz.
   - Mobilya ve eşya modelle. Yerine model gelmeyen kutu kalırsa o odada eski hâl tutulur: oda başına ya hep ya hiç.
   - Büro'nun 1977 renkleri eski tonunda kalır (G26'da somona dönmüştü).
5. **Ordugâh:**
   - Yan yana en çok iki özdeş kopya; sancak, tuğ ve renk ile çeşit.
   - Minyatür çadır ve turuncu topaklar yok. Kutu tezgâh, sandık ve arabalar modelle.
   - Ordugâhtaki Avrupalı asker kaldırılır.
   - Büyük top `esya_bombard_namlu` + `esya_bombard_kizak`.
6. **Anıtlar:**
   - Tekfur kuleden 2 m ayrı ve avlu duvarı gerçek boyda.
   - Köprünün altında su şeridi geri gelir. Sütun minareye benzemez.
   - Ayasofya ve Aya İrini kurşun gri kubbeli, eski ölçeğinden küçük değil.
   - Polyeuktos parsele sığar.
7. **Sur kiti** (G26'nın pilotu kabul edilmedi; yeni modüler parçalar):
   - Kara surlarında (yeni set `SurSet`/`SurSetSahne`/`SurOyun` + eski dünya `EskiSur`) prosedürel görünür ağın yerine dilim ve kuleler döşenir:
     - dilim sayısı yuvarlanır; yalnız boy ekseninde ±%15 esneme;
     - kule kurucusuna bağlı ayrıntılar (ahşap çıkma, sandık, fıçı, mazgal) modelin yüzeyine taşınır ya da kaldırılır: havada hiçbir şey kalmaz;
     - sur yolu dış kulenin geçidinden, iç kulenin yan kapılarından geçer (oyuncu modelin içinde kalmaz).
   - Çarpışma, yürünen yüzeyler, mazgal ve merdiven noktaları, gedik aşamaları bugünkü kutularda kalır; sözleşme altılısı birebir aynı.
   - Deniz surları (`DenizSet`), Blakherna ve Galata aynı yöntemle.
   - Bir kesimde tutmazsa o kesim prosedürel kalır; kesim kesim rapora yazılır.
   - Sur kiti ancak bütün kesimlerde tek üslup sağlanırsa varsayılan olur. Sağlanmazsa `GMODEL_SUR=1` arkasında kalır ve rapor "kalan" listesini verir.
8. **Tek görsel dil:**
   - GorselDil kuralı ve modellerin çevreyle ışık, kontur, doygunluk uyumu.
   - Aşırı turuncu ve doygun dokular soluklaştırılır (malzeme ayarı; doku dosyası değişmez).

## Dışında
- Karakterler, eller, eşya kavrama G27'nin (`scripts/npc/`, `Items.attach_tool`, `Soldier`, `Duelist`…). Oyuncunun eli ve eşyaları G28'in (`scripts/player/`, `Items.build`, `cannon_crew.gd`). Dokunma.
- Şehir evleri (IstEvler) sonraki görev (G29).
- `assets/models/g/` altında yeni üretim yok; modeller benden gelir.
- Replik, ses, müzik, denge, bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_mekan26b/kare/`)
- Denetim listesindeki her kare için aynı açıdan sonra karesi: `G26` sonra ↔ `G26b` sonra.
- Her yerleştirilen model en az bir karede insan ölçeğiyle: yanında bebek ya da `--gderi=1` model insan, göz hizasında.
- Sur kiti:
  - kesim başına ovadan, hendek kıyısından, sur yolundan, peribolostan;
  - geçit ve kapı içinden geçerken;
  - gece.
- `sahip_*`: sahibine gösterilecek 10 kare.
- **Kendi denetimin:** her kareyi açıp şu listeyle bak ve rapora karenin satırını yaz:
  1. ölçek;
  2. kara boşluk;
  3. iki üslup;
  4. kutu;
  5. havada ya da iç içe;
  6. tarih;
  7. renk;
  8. özdeş kopya;
  9. boş sahne;
  10. öncekinden kötü mü.

  Ben ayrıca danışmana denetletirim; onun bulduğu her kusur ret sebebidir.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS.
- Bütün bölümler ×2 (`GDERI=0`), `MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh`, k = 0..3: fail 0, denetim 0.
- Mekân bölümleri `GDERI=1` ile ×1: 1, 3, 4, 5, 8, 9, 10, 10a, 11, 12, 13, 17, 20, 21o, 26, 26o, 34o, 43o.
- Sözleşme altılısı birebir: SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837.
- CITYCHECK 24/31o, STREETCHECK, WALKCHECK, FLIGHTCHECK, MAPCHECK, ZFIGHT, menüye dönüş.
- Yükleme süresi ve başarım önce|sonra (G26 §4 biçimi); YUKLEMEAUDIT_KESIN 0.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim;
  - görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma.

## Fazlar (her biri `docs/_kanit_mekan26b/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: birleştirmeler + paket ölçü tablosu (`olcum.md`: ad, katalog gerçek ölçü, model kutusu, ön yön, kat) + sur pilotunun kapatılması doğrulaması.
- A: ordugâh + anıtlar.
- B: iç mekânlar (oda başına ya hep ya hiç).
- C: sur kiti (kara, deniz, Blakherna, Galata).
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G26b durum: BİTTİ`.

## Rapor (`docs/_kanit_mekan26b/rapor.md`)
1. Denetim listesi tablosu (madde → sonuç → kare).
2. Eşleme ve ölçü tablosu.
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar (dürüst).
6. "Yeniden üret" ve "model iste".

## Süre
2–3 gün.

## DÜZELTMELER ve KARARLARIM
Danışmanın düzeltmeleri: `docs/_ajan/gorev/G26b_duzeltmeler.md` (34 madde, dosya:satır kanıtlı). Yukarıdakilerle çelişirse onlar geçerli. Onlarla aşağıdakiler çelişirse aşağıdakiler geçerli (en son söz).

## KARARLARIM (1 Aralık 15:00)
1. **Sur kiti bu görevde YOK.** Hedef 7 ve Faz C çıkar. Sur kiti ayrı görev (G26c): önce tek kesimde pilot ve kare kabulü, sonra yayılma; eksik parçalar o görevden önce üretilecek (sekizgen ve altıgen iç kule, yarım yuvarlak dış kule, kapı kulesi, Galata dilimi, Blakherna'ya uyan dilim). Sur pilotu G26'daki gibi `GMODEL_SUR` arkasında kapalı kalır; sen yalnız kapalılığını doğrularsın (Faz 0). Fazlar: 0, A (ordugâh + anıtlar), B (iç mekânlar), D.
2. **Otağ yuvarlak:** `otag3` (14 m çap, duvar 4 m, tepe 9,5 m, kapı 2,5 × 1,6 kapalı perdeli, iki direkli saçak). `otag2` (dikdörtgen) kullanılmaz. `otag3` gelmediyse otağ G26 öncesi kurucuda kalır ("model bekliyor").
3. **Sur kuleleri** G26c'nin.
4. **Toplar oyun boyunda** (tarihî Şahi ≈ 8 m; kusur sayılmaz). Namlu `esya_bombard_namlu`, kızak `esya_bombard_kizak` (mekan2'de kopya).
5. **"En çok iki özdeş kopya" yalnız kahraman eşya için.** Çadır, örtü, arşiv rafı için dönüş ve ton çeşidi yeter.
6. **Büro:** duvar ve zemin dokulu + durağan mobilya modelli; etkileşimli eşya (çekmece, daktilo, saat, pnömatik tüp) prosedürel kalabilir. "Oda başına ya hep ya hiç" Büro için bu biçimde uygulanır.
7. **Büro duvarı:** doku yalnız koridorda, tonu bugünkü krem/petrol yeşiline çekilir; odalar bugünkü desenle kalır. "Somon" önce çekim farkı olarak doğrulanır.
8. **Direkler ve lambalar prosedürel** (aşağıdaki SON DURUM'a bakın): `sokak_lambasi_1977`, `elektrik_diregi_1977`, `beton_direk_2026` pakette YOK.
9. **Anıt kimlikleri:**
   - `anit_sutun` (mor somaki, tunç kuşaklı) = Çemberlitaş → `konstantin_sutun` yerine.
   - `arkadius` bugünkü hâlinde kalır (minareye benzediği karede yeniden üretim isteği: "Arkadios sütunu, sarmal kabartmalı mermer"; rapora yaz, model benden).
   - `sergios` (Küçük Ayasofya) dilimli "balkabağı" kubbesi tarihe uygundur: model kalır. Yalnız rengi soldurulur (`doygunluk`), sura giren köşesi ve yamukluğu düzeltilir.
   - `biz_kilise_kubbeli` zorunlu değil: prosedürel kurulan genel bir küçük kilise varsa (`kiliseler_manastir.gd`) onun yerine konabilir; yoksa kullanılmaz.
   - "Ayasofya ile Aya İrini arasındaki küçük kubbeli yapı": kimliğini `M26DOKUM` ile bul; modeli yoksa prosedürel kalır, rapora yaz.
10. **Tekfur ve köprü bileşik:** Tekfur'da avlu duvarı, köprüde su + rampa + çarpışma eski kurucudan; model yalnız gövde. Köprü güvertesi 1,6 m'de kalır.
11. **Yükleme bütçesi:** bölüm başına mutlak ≤ +0,4 sn ya da ≤ +%15 (hangisi büyükse).
12. **Model insanla kanıt:** G26b G27'yi beklemez (DÜZELTME 34).
13. **Paket:** `wip/gmekan-paket` `wip/mekan26`'nın üstüne kurulu. Yeni modeller `assets/models/g/mekan2/` altında, kayıtları doğrudan `assets/models/g/katalog.json`'da: `gercek` (`boy`, `uzun`, `kisa`, m), `ref`, `doygunluk`, `kategori: "mekan2"`. Dokular `assets/models/g/mekan2/doku/`. Kötü ya da eksik çıkan her model "yeniden üret" satırı.

## SON DURUM (1 Aralık 17:15; benim görsel denetimimden sonra; yukarıdakilerle çelişirse bu geçerli)
- **Paket:** `wip/gmekan-paket` ba14d74d. 49 model + 8 doku (`otag_kumas`, `otag_tavan`, `kilim`, `ahsap_doseme`, `arsiv_duvar`, `arsiv_zemin`, `buro_duvar_1977`, `buro_karo_1977`). Kayıtlar `assets/models/g/katalog.json`'da (`mekan2_katalog.json` yok). `durum` alanı "onayli" ya da şüphe notu.
- **`otag3` ikinci üretim** (ilkinde kapının önünde beyaz üçgen perde vardı). Kapı perdesi ve iki direkli saçak doğru. Tepede alem yok: tepeye prosedürel yaldızlı alem (≈ 0,8 m) koy. Koni ucu soluk.
- **Reddedilenler** (iki üretimde de ince gövdenin üstü arka plan rengiyle beyaz dokulandı): `sokak_lambasi_1977`, `elektrik_diregi_1977`, `beton_direk_2026`.
  - Bunları prosedürel kur: silindir/konik gövde + kol + izolatör ya da lamba başı, gerçek ölçüde (6–9 m), PBR doku (ahşap, boyalı çelik, beton). Bina değil, ince donatı; KUTU YASAĞI'na girmez.
  - G26'nın direği varsa inceltilip bu tarife getirilir.
- **Şüpheliler** (katalog `durum`'da not):
  - `sur_dis_kule3`: G26c'nin; dokunma.
  - `kis_agaci_3`: dallar tümüyle beyaz; yalnız uzakta.
  - `anit_sutun`: üst tamburlar soluk; yakın plan verme.
- **Tripo modellerinin ortak zayıfı:** uzun ince parçaların üst ucu soluk ya da beyazımsı dokulu olabilir (tuğ, çadır tepeleri, sütun başı).
  - Her yerleşimde oyunun ışığında, göz hizasından ve tepeden kare al.
  - Sırıtıyorsa: `doygunluk`/ton ayarı ya da küçük prosedürel tepe parçası (alem, kapak).
- **Evler** (`ev2`, 32 model) bu paketlerde YOK; G29'un işi.
- **Kredi azaldı.** Yeniden üretim isteğini rapora "yeniden üret: ad — neden — istem önerisi" satırıyla yaz; ben sırayla üretirim. Beklerken o yerleşimi eski kurucuda bırak.

## DÜZELTME (1 Aralık 17:35; SON DURUM'un iki maddesi yanlıştı)
- Direkler REDDEDİLMEDİ. "Üstü beyaz dokulu" yargısı benim stüdyomun hatasıydı: `Look.apply_env`, stüdyo ortamına parıltı ekliyordu ve açık zeminde ince parçalar beyaza boğuluyordu (`tests/_model/esya_kare.gd` düzeltildi).
- `sokak_lambasi_1977`, `elektrik_diregi_1977` ve `beton_direk_2026` pakette (`wip/gmekan-paket` 8c9327d7, ikinci üretimler). Modeli kullan; prosedürel kurduysan modelle değiştir.
- `sur_dis_kule3`'teki kemer tarifteki sur yolu geçidi; `anit_sutun` tam. Tek şüpheli `kis_agaci_3` (kar fazla).
- "İnce parçaların üst ucu soluk" uyarısı da aynı stüdyo hatasından; oyunun ışığında kendi karene güven.

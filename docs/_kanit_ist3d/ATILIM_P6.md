# ATILIM · P6 oyuna birleştirme (23 Aralık)

**Kök neden:** Parçalar 7–7,5'e geldi ama kareyi 8 yapan üç şeyin sahibi yok: işe yarayan ışık, dolu varış yeri ve insan. Bundan sonra sahibi sizsiniz; ara başına ilerleyen tek ekip de sizsiniz (6,3 → 7,4).

Kareler: `docs/_kanit_ist3d/sonra/ara11/`. İki gözde de 8 alan üçü: `2_kapi`, `1_ana_gece`, `2_kapi_gece`. En zayıfları `3_tas` (5,5 / 6) ve `4_cephe` (6 / 7): bunları P1, P2 ve P4 düzeltecek, siz yamamayın.

## İşler (sırayla)
1. **Ortak kurulum ve tek sürüm listesi.** P1'in yeni gövdesi gelince `golgelendirici.py`'den `SEKME`, `TABAN`, `ISCI` ve `ince_kis` kalkar (P1 kendi içine alıyor; bugün oyun ile ekip tezgâhları ayrı gölge gösteriyor). `UZAK` (kamera 1'de 4.299 → 3.532 ms) ve `YAMA` sizde kalır. Oyundaki dosyada makro hâlâ 1,15; yeni sürümle 0,45 olur.
   **Araç bugün duruyor:** `golgelendirici.py` P1'in `a594c3cc` ve `42bd924b` sürümlerinde altı satırı bulamıyor (`TABAN` 1, `SEKME` 1, `UZAK` 1, `ISCI` 3); hepsi yalnız `ff834d6d`'de tutuyor. Yeni sürümü almadan `UZAK`'ı yeniden bağlayın. P1'in yeni katmanı da 19–25 m'de sönecek, `UZAK` ile aynı yerde.
   **Bitti:** `docs/_kanit_ist3d/surum.md`'de P1, P2, P4, P5 ve gök için birer commit numarası; `1_ana`, `4_cephe`, `7_kuleler` kameralarında oyun ile P4 tezgâhı arasında 50'den koyu piksel farkı ≤ 5 puan.
2. **Sağ öndeki ateş gölgeye geçer ve çevresini aydınlatır.** Ateşin yeri ve ışığı yalnız sizindir. Güneşli duvarın önünden gölgeli kapı ağzına ya da ev dibine; altında 0,3–0,6 m is, 20–40 köz.
   - İs, kül ve köz P5'in ağıdır (`yol_is31_N`, `yol_kul31_N`; dünya yerinde pişmiş, dizimde yeri 0). Ateşle **aynı kayıtta** taşınır: dizimdeki satırına öteleme yazılır. Yeni is ağı yapılmaz.
   - Yer `ist3d_ates.gd` `kur()` içinde eşlenir; `fallen_city.gd`'nin `fires` listesi ve rastgele sırası değişmez.
   - Bugünkü lamba (enerji 0,7, menzil 5,5 m, 55 cm yukarıda) gölgeli döşemede hesapça 1 m'de 1,7–2,4, 2 m'de 1,15–1,3 kat verir: 2 m hedefi için yalnız bu lambanın payı ~2 katına, yüksekliği ~90 cm'ye çıkar. `isik_enerji` tablosu (P5) değişmez; duman gölgesi de onu okuyor.
   Kanıt: `1_ana.jpg`'de alev güneşli duvarın önünde kayboluyor, yanındaki döşeme yalnız ×1,03–1,08. Gölgedeki ateş (`4_cephe.jpg`) aynı alevle okunuyor.
   **Bitti:** döşeme ve duvar ateşsiz kareye göre 1 m'de ≥ 1,8 kat, 2 m'de ≥ 1,4 kat, 4 m'de ≤ 1,2 kat; `1_ana_gece` eskisinden düşük puan almaz.
3. **Kemerin ucu dolu olsun.** Bugün soluk pembe çadır lekesi ve gökle aynı tonda kazık çit.
   Kanıt: `2_kapi.jpg`, `6_ekyeri.jpg`, `7_kuleler.jpg`.
   Kıvrılan bir yol, iki ağaç, üç dört belirgin çadır, bir ince duman. Pus aynı yönde kalır, yalnız bu parçaların kendi değeri koyulur. Bugün çadır gökten **açık** (1,3 kat), çit eşit: ikisi de gökten koyu yapılır, daha açık yapılırsa beyaza yanar. Güneşli çadır yüzü açık kalabilir, gölgeli yüzü ve ağzı koyudur.
   Oyuncu kapıdan çıkıp oraya varabiliyorsa yol, ağaç ve çadır çarpışmasıyla konur; varamıyorsa uzak düzeydir. Çadırlar P11'in modelidir, kutu ya da düz levha değil.
   **Bitti:** ağaç ve çadırın gölgeli yüzü gökten ≥ 1,6 kat koyu; kazık çit ≥ 1,3 kat koyu (bugün 1,0–1,1); kemer ağzının en az üçte birinde orta koyulukta biçim var.
4. **Sokağa insan ve bir hayvan.** Hazır kadro ve hazır işlerle: 12–22 m'de en az üç, istenirse daha geride bir kişi (40 m'de boyu yalnız 33 px, 22 m'de 60), iş yaparken (kova taşıyan, moloz ayıklayan, yaralıya eğilen, nöbetçi), bir eşek ya da köpek. 12 m'den yakına yeni duruşlar (ortak karakter ağacı) gelmeden kişi konmaz.
   Kanıt: `1_ana.jpg`: bütün cadde boş. `7_kuleler` bunun ölçüsü olamaz: 30° yukarı bakıyor, 18 m'den yakın yer karede yok, kişilerin yalnız başı alttan kesik görünür.
   Yer: caddenin z −19…−9 arası (`1_ana` kamerasına 12–22 m). `7_kuleler` aynı aralığın içinden baktığı için orada kesik baş çıkarsa kişi kenara alınır ya da çömelen iş verilir.
   **Bitti:** `1_ana`'da en az üç kişi okunuyor (boyu ≥ 60 px), `7_kuleler`'de kesik baş 0; hepsi bir işe ya da birine bakıyor; oyuncunun yolu, yanık ev ve Kadri'nin kazanı değişmedi; bölüm 31o testi, VISAUDIT ve PARSECHECK PASS; toplam çizim ≤ 6.000 ve üçgen, **kişisiz kareye göre** en çok +60 bin. Toplam 5 milyon sınırı bugün zaten aşık (ara 8: kamera 1'de 5,62, 5'te 7,19, 7'de 5,03 milyon); bu, kişilerin değil bölümün eski işidir, listeye ayrı satır olarak yazılır.
5. **Sahipsiz işleri al, tek kusur listesi tut.** P3 kapandı: kapı üstü dişlerinin başlığı ve kapı kanadı artık sizin. Bütün ekiplerin komşu kusurları `docs/_kanit_ist3d/komsu.md`'ye bir satır düşer: sahip, kare, tarih, kapandı mı.
   **Bitti:** kapı üstünde başlıksız diş 0; listede iki aradır açık kalan satır 0 ya da sahibine yeniden yazılmış; kit üçgeni ≤ +600 bin (13:07'de en çok +576, ara 11'de +597). Yer is lekesinden değil zeminden açılır: is ağını `sade.py` zaten küçültüyor (bugün 2.101–11.031), asıl yük ot 104.743, çakıl 78.200, derz 72.830. Azaltma P5'ten istenir, siz oyunda silmezsiniz.

Işık oranları ara 11 karelerinde ölçüldü; ateşin yeni yeri ve kemer ucu çizilmedi.

## Artık yapılmayacak
- Yaklaşan ekip teslimi varken taşı, sıvayı ya da harcı oyunda gölgelendirici ekiyle düzeltmek.
- Duman, sancak ve moloz çoğaltmak; gökyüzünü yeniden ayarlamak (Haliç göğü kilitli).
- Gölgeyi pozla açmak; `yer_sekme`'yi P5'ten ayrı değiştirmek.
- Yarım ekip teslimlerini tek tek almak: P1 + P5 ışığı bir kerede, P2 + P4 + P5 zemini bir kerede alınır.

## Puanlama
- **Kareler:** ara 11'in 14 karesi, kamera ve ad aynı, `ara12/`. Bütün ekiplerin son hükmü bu sahnedir.
- **İki basamak:** `ara12a` yalnız P1 + ışık + sizin işleriniz; `ara12b` ayrıca P2 + P4 + P5 parçaları. Hangi ekibin neyi değiştirdiği böyle ayrılır.
- **Komşudan arındırma:** düşük kalan karede ikinci soru "en çok hangi parça bozuyor: yer, duvar, ev, gök, kişi?" Cevap listeye sahibinin adıyla yazılır; kabul bütün karenin puanıyladır.
- **Gürültü:** aynı eleştirmen `ara11` ve `ara12` karesini adsız, yan yana görür; en az iki kare çifti, iki eleştirmen. İlerleme = ikisinde de aynı yönde ≥ 0,5; değilse o değişiklik geri alınır. 8/8 olan üç kare her sete girer: birinin iki gözde de düşmesi gerilemedir.
- **Çapa:** adsız `namlu.jpg` (8,5), `sehir.jpg` (8), `tur14_den_ev55.jpg` (7), eski `13_sokak_once` (3). Biri 0,5'ten çok kayarsa oturum sayılmaz.
- **Kabul aynı:** iki taze kör eleştirmen, her kare ≥ 8. Gevşetilmez.

## Sınama (çürütücü, 23 Aralık)
**Değişen**
- Madde 1: P1'in bugünkü dosyasında aracınızın duracağı ve `UZAK` ile `YAMA`'nın kalacağı eklendi.
- Madde 2: ateşin altındaki is ve kül P5'in ağı, birlikte taşınmazsa ateşsiz leke kalır; ışık hedefi bugünkü lambayla tutmuyordu, hesabı ve değişecek iki değer yazıldı; 4 m sınırı duvarda da tutsun diye 1,2 oldu.
- Madde 3: çadır bugün gökten koyu değil açık; "≥ 1,6 kat" yönsüzken beyaza doğru da okunabilirdi.
- Madde 4: `7_kuleler` sokağı göstermiyor (kamera hesabı ve karenin kendisi), ölçü `1_ana`'ya alındı; "40 m'ye kadar" ile "boyu ≥ 60 px" birlikte olmuyordu (odak ~771 px). "Üçgen ≤ 5 milyon" bugün de tutmadığı için fark olarak yazıldı.
- Madde 5: is lekesinin üçgen sayısı 22 Aralık'tan kalmaydı.
**Yeniden ölçülen, tutan:** gök/çadır 1,28, gök/çit 1,10 · üç karenin 8 / 8 puanı, ortalama 7,21 / 7,54 · `SEKME` 0,12, `yon_guc` 1,15, `ince_kis` 0,55, makro 1,15.
**Ölçülmedi:** yanındaki döşemenin ×1,03–1,08'i. +60 bin üçgen payı önerimdir, kadronun modeliyle bir kez ölçülür.

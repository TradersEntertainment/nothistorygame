# KARAR 4 — seken ışık ve is kenarı (22 Aralık 22:55 UTC)

İki ortak kusurun kökü tek tek evlerde, surlarda değil, **ortak gölgelendiricide** çıktı. İkisini de P4'ün 31o sahnesinde (P1 9b5196f + P2 + P3 + P4 7fe92d9 + P5 + P8, 816.942 üçgen) aynı kamerayla eski/yeni çekip denedim. Hazır yamalar `devir/ist3d/karar4/` içinde.

## 1. Gölgedeki yüz çamur gibi kararıyordu: seken ışık yoktu
- **Kök:** `ist_dunya` haritası komşu yapının kapattığı gök yönünü düşüyor, ama o yönde görünen **yapının kendi yüzünden** gelen ışığı eklemiyordu; gölgedeki zemin de tam sıfır sayılıyordu. Güneş gören 9 m'lik caddenin karşı yüzü neredeyse ışıksız kalıyordu.
- **Ek (`sekme_yama.py`, `isi` satırı):** `COLOR.r·(1−dünya.r)·(0,40+0,45·dünya.b) + COLOR.g·(1−dünya.b)·0,35`, `yer_sekme` renginde; dip kapalı yerde `0,25…1` ile söner. Doku okuması yok.
- **Ölçü** (sıva, doğrusal parlaklık): gölge 0,040 → 0,092 (kamera 4), 0,025 → 0,059 (kamera 7); gölge/güneş oranı 1/8,7 → 1/4,0. Sahne ortalaması +3…+8, yalnız bütünüyle gölgedeki kamera 4'te +20 (0–255); yüzde 1 siyahları 7–14 → 7–17, yani derinlik duruyor. Akşam ve gece de denendi: hava bozulmuyor.
- `gun.json`'a **dokunulmaz**: ortamı artırarak gölgeyi açmaya çalışan ayar varsa geri alınır.

## 2. İs ve kir püskürtme boya gibiydi: köşeden köşeye düz geçiş
- **Kök:** `COLOR.b` köşeler arasında doğrusal yayılıyor, gölgelendirici onu ancak ±%22 oynatıyordu. Ne kadar iyi kurulursa kurulsun kenarı bulanık çıkıyordu; P4 on turdur bu yüzden aynı eleştiriyi alıyor.
- **Ek (`is_yama.py`, `kr` satırı):** geçişin yalnız ORTASI (4·kb·(1−kb)) dokuyla yırtılır: dik yüzde yukarı yalayan akıntı (makro G), leke, sıvanın kendi pürtüğü. 0 ve 1 olduğu yerde kalır. Etki sıva katmanlarında (10–12) tam, ötekilerde 0,18: taşta ve döşemede tam güçle denendi, sur kirli ve döşeme lekeli çıktı.
- Bedeli bir doku okuması (`ist_makro`, 2,4 × 5,3 m).

## Kim ne yapar
- **P1 (gölgelendiricinin sahibi):** iki yama `ist3d`, `ist3d_kumas`, `ist3d_temas` ve varsa türevlerine işlenir (is yaması yalnız `ist3d`'ye), `sina` ölçümü yeniden koşar, **öteki işlerden önce gönderilir**. Katman karelerinde bozulan olursa katsayı değişebilir; ilke değişmez, değişen sayı buraya bir satır yazılır.
- **P2, P3 parçaları, P4, P5, P12, P13:** P1'in yeni dosyası gelince kareler onunla çekilir. Beklememek için yama yerelde de uygulanabilir: `python3 sekme_yama.py giris cikis`, sonra `python3 is_yama.py giris cikis`.
- **P9 (`ist_bitki`) ve P11 (`ist_esya`, `ist_kumas`, `ist_iz`):** yalnız 1. madde, aynı formülle (sizde `isi` satırı birebir ya da çok yakın).
- **P6:** P1'in dosyası gelince oyuna alır, `yüzde 1/5/50/95` satırını ve kare süresini yeniden ölçer.
- **P10:** ova açık olduğu için sayı değişmez; yalnız sokak içi zeminde bakılır.

## P4'e ayrıca (kareleri tam boy gördüm)
1. İs artık çözülüyor: pencere üstündeki köşe verisini yeniden yazmayın, yumuşak hâli doğru; tepe değeri pencerenin hemen üstünde 0,9–1 olsun ki dil belirgin çıksın.
2. Sancak direğinin duvara girdiği yer düz gri kutu (kamera 5 ve 7). KUTU YASAĞI: dövme demir halka + çakma ayak.
3. Dökülen sıvanın kenarı her yerde aynı kalınlıkta koyu çizgi ve yuvarlak "kurabiye" biçimi: kenarda 2–3 kademe (ince boya, kalın sıva, tuğla) ve köşeli kopma.
4. Köşe taşları eş boy ve eş aralıklı; bazıları sıvanın altına girsin.
5. Alt katta 3–4 m'lik bomboş sıva: su yalağı izi, eski kapı örülmüş yeri, kazınmış yazı, çakılı halka gibi az sayıda ama anlamlı şey.
6. Kamera 1 ve 5'te demirli pencerenin altındaki koyu dikey lekenin kaynağı okunmuyor (gölge mi, is mi): ya nedeni görünsün ya kalksın.

## P5'e
- `den_goz` karesinde döşemede kapkara küçük dikdörtgenler var (eksik taş yerleri): dibi toprakla dolsun, siyah boşluk kalmasın.

## P8'e
- 31o kamera 1'den (göz 0,8/1,7/−31 → 0/6/−4) bakınca tül bulut **parmak izi gibi kavisli, eş aralıklı çizgi** oluyor; en çok akşam, biraz da gündüz (`karar4/gok_tul.jpg`). Sizin deneme kameralarınız bu yükseklik açısına bakmıyor olabilir: 20–45° yukarı bakan bir kare ekleyin. Tül düzlemden izdüşürülüyorsa çizgi yönü ve sıklığı uzaklıkla bozulmalı.

## P13'e (kararınız 8)
- Sis × 0,4 **onaylandı**: 0,0024 ova için kalır. Sokağın sisi zaten derinlik kipine geçti (`sis_ortam`), oyunda ikisi aynı satırdan verilecek; P6 birleştirirken ovadaki değer sizinkidir.

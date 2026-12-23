# P12 kit kılavuzu — yeni bir anıt nasıl yapılır

Örnek al: `tekfur.py` (saray, avlu), `ayasofya.py` (kubbeli yapı), `blakherna.py`. Önce onlardan birini baştan sona oku; bu dosya yalnız haritadır.
Python: `/root/is/v/bin/python` (depo kökü `devir/ist3d/p12/arac` içinden çalıştır). Godot: `/root/is/godot/Godot_v4.4.1-stable_linux.x86_64`.

## Akış (bir anıt)
1. **Ölç.** `girdi/*.gd.txt` içindeki kurucuyu oku: ayak izi, tepe, kapı yerleri ve ölçüleri, basılan yüzeyler. Ana ölçü ±10 cm korunur; yalnız görünüş değişir. `k = 0.5` ile çağrılan kurucularda ölçüyü `k` ile hesapla. Kurucu eksikse siluet kaydını (`landmarks1453` `skyline`, satır 930–1010) esas al ve bunu dosyanın başına ve teslim notuna yaz.
2. **Kur.** `<ad>.py`: `def kur(lod): A = Ag(lod, tohum); …; return A` ve sonda `parca.cikar("<ad>", kur, "<kurucu işlev>", tepe, [[x0, z0, x1, z1], …], [18000, 3500, 400], None, "not", px=16.)`.
3. `python <ad>.py` → `cikti/<ad>.glb` (`<ad>_k0/_k1/_k2`), `parcalar.json` kaydı, uzak atlasa yer (f ya da g; kilitli, koşut çalışır). Çıktıdaki üçgenler sınırı aşarsa GLB yine yazılır ama teslim edilemez.
4. **Bak.** `python tur.py <ad> gunduz 012` → `/root/is/p12/tur/<ad>_k0|1|2.jpg`, sekiz yön. Tek tek deneme: `python bak.py <ad> gunduz:0:25:60:55`. Gölgede ışık lekesi: `python sizinti.py <ad> 0 5`. Üçgen nereye gidiyor: `python say.py <ad> 0`.
5. **Kanıt.** `kanit.json`'a kayıt; `SUREC=2 python kanit.py <ad> yakin`, sonra `uzak`, sonra `lod` → `kareler/<ad>_*.jpg`, komşulu sahnede (P8 gök, P9 bitki, P10 toprak). `hepsi` deme: süre sınırına takılır.
   `yon_uzak`: 120 m, 500 m ve kademe karelerinin açısı (varsayılan yon[0]). 60 m karesi en yakın yüze göredir (`yari` + 60).
   Alanlar: `bugun` (bugünkü kurucu: `"bugun:<işlev>"` → `godot/bugun_landmarks.gd`; `"bugunkb:<işlev>"` → `godot/bugun_kb.gd`; yoksa oraya sade kutularla işlev EKLE), `parca` (birden çok GLB'yse), `tepe`, `yari` (merkezden en yakın yüze), `yakin` (25 m yerine), `bak` (bakılan y), `yon` ([iki açı]: anıttan göze, derece, 0 = +x, 90 = +z), `fov`, `orta`.
6. Kareyi **tam boy** aç, kusuru düzelt, tekrarla.

## Eksenler
Godot: x sağ, y yukarı, z öne; başlangıç noktası bugünkü kurucununkiyle aynı, y = 0 zemin. Duvar zeminin altına −0,6'ya iner. Güneş gündüz yaklaşık (0,34; 0,74; −0,58) yönündedir: +x ve −z yüzleri güneşli.
`Yuz`: duvar takımı. `s` dışarıdan bakınca soldan sağa, `y` yukarı, `d` içeri. Yüz açısı 0 = −z, 90 = +x, 180 = +z, 270 = −x. `N, D, S, B = yuzler(A, x0, x1, z0, z1)` (N: −z, s = x1−x · D: +x, s = z1−z · S: +z, s = x−x0 · B: −x, s = z−z0).
Yol alan işler (`silme`, `sil`, `mazgal`, `kursun_dudak`, `dip_ot`): dış taraf gidişin SAĞINDA; kapalı dikdörtgen için `dikdortgen(x0, x1, z0, z1)`, çokgen için `kilise.cokyol(...)`. Açık yolda yön elle verilir ve en sık yanılınan yerdir: **+z yüzü → −x'e git; −z yüzü → +x'e git; +x yüzü → +z'ye git; −x yüzü → −z'ye git.** Ters verilen silme içeri bakar: altında gök görünen ince yarık çıkar.
`cati(A, P)`: P[0]→P[1] saçak, dışarıdan bakınca soldan sağa; P[2], P[3] mahya. `kose_tas(A, x, z, açı, …)`: 45 = −z/+x köşesi, 135 = +x/+z, 225 = +z/−x, 315 = −x/−z. `A.ic((x, y, z), açı)` ile yerel takım açılır.

## Duvar düzeni
Önce açıklıklar, sonra duvar: `Y.pencere / Y.kapi / Y.kor_kemer / yama / dokukler` deliği açar, en son `Y.duvar(s0, s1, [(y0, y1, şablon), …])` boşluğu örer. Kör kemerin dönüşü yeni bir `Yuz`'dür: içini ayrıca `k.duvar(...)` ile ör.
Şablonlar: a `almasik, tugla, suslu_a, suslu_b, kesme` · b `siva, mermer, moloz` · c `kursun, kiremit, ahsap, sutun_mermer, granit, porfir, tunc_s` · d `kemer_t, kemer_m` (tuğla / almaşık kemer), `silme_d, silme_o, kirpi`, gözler `pen_mermer, pen_cam, pen_tahta, pen_kirik, pen_demir, kapi_a, kapi_b, baslik_k, baslik_s, levha_h, konsol_y, karanlik, altin, ot_a, ot_b`.
`Y.kir = 1.` zemin kiri, `Y.su += [(y, güç)]` o yükseklikten inen su izi: her silmenin, denizliğin altına koy.
Köşeler: `kose_tas`. Kat arası: `sil(A, yol, çıkıntı, y0, y1, "silme_d")`. Saçak: `silme(..., "kirpi")` + `cati` + `sacak` + `mahya` (kiremit) ya da `kursun_dudak` + `kursun_egim` + `kursun_mahya` (kurşun). Kubbe: `kilise.kubbeli / kasnak / dalgali_kubbe`, apsis: `kilise.apsis`, beşik çatı: `kilise.semer`. Döner parça: `torna(A, c, [(yarıçap, y), …], dilim, şablon)`; sütun: `sutun(A, c, y0, y1, r, govde, baslik)`. Yıkık kenar: `mazgal(..., yikik=)`, `yama`, `moloz` şablonu; ot: `ot`, sarmaşık: `sarmasik` (yalnız 0. kademe; öbürleri resimden alır).

## Kademe kuralı (en çok hata burada çıktı)
- Üç kademede AYNI kod yolu, aynı `goz()` / `yak()` çağrı sırası: yoksa pencereler ve yanan kandiller kademeden kademeye değişir. Kit işlevleri `A.lod`'a göre kendi sadeleşir; `if lod == 0` yalnız küçük kabartı, ot, dikme için.
- 1. ve 2. kademenin duvarı 0. kademeden pişer (`pisir.py`): duvarı orada da `Y.duvar` ile, daha az bantla ver. Silueti değiştiren hiçbir şeyi (kubbe, kasnak, mazgal, saçak, sütun) kademede yok etme, sadeleştir.
- Bütçe düğmeleri: `A.yuva` (1. kademede gerçek yuvası olan en küçük pencere, m²), `A.dilim` (kemer dilimi), `kor_kemer(k1=False)`, `ic_kutle(uzak=False)`, `lamba` (uzakta yalnız yanan cam).
- `ic_kutle(A, x0, x1, z0, z1, y0, y1)`: gövdenin içine karanlık kapalı kütle. Her kapalı gövdeye koy; yoksa güneş içeriden sızıp gölgede leke yapar.
- Kandil: birkaç pencere (her altı–yedi pencereden biri), hepsi değil.

- Bütçe örnekleri (0. kademe): `sacak(ara=0.6–0.74, R=0.12)` (varsayılan 0,515 uzun saçakta 3000+ üçgen), `mahya(adim=1.1)`, `kose_tas(sira=0.6–0.72)`, `A.kn = 7` (kör kemer dilimi), `A.pn = 5` (pencere dilimi), `kasnak(kose=0)` köşe sütunçesiz, `girinti=0` düz yüzlü, `apsis(sutunce=False, kseg=26, khalka=6)`, `kubbeli(seg=36, halka=5–7)`. Görünmeyen döşemeyi `ust` ile düz geç. Büyük kiliseye örnek: `ayairini.py` (17.9 bin).
- `ic_kutle(pay=…)`: kütle duvardan pay kadar içeride. Nişin derinliği + pencerenin `d2`'si pay'dan BÜYÜKSE pencere simsiyah görünür (0,30 + 0,30 → pay ≥ 0,75). Çokgen apsiste kütlenin köşesi duvarı delmesin.
- Yandaki kütleye yaslanan kanat, kütlenin 30 cm İÇİNE girer; tam değen kenardan ışık sızar.
- Kör kemerin alt kenarı süpürgeliğin (`silme … kesme`) arkasında başlar; yoksa altında kara boşluk kalır.
- Bir kütleye çocuk takım (`KY`, `GY`, `T`…) kullanıyorsan doğru yüze yazdığını kareyle doğrula: yanlış yüze konan dikme havada direk olur.

## Kit eklentileri (tekfur ve blakherna'dan sonra gelenler)
- Açık kapı: `Y.kapi(..., goz=None, d=0.9)`: örülü, derinliği olan yan yüz; içini karanlık bir perdeyle kapat (`ayasofya.perde`). Kapalı kapı `kapi_a / kapi_b`.
- `pencere(cerceve="silme_d")` mermer çerçeve; `tek=True` tek göz; `d2` cam derinliği. Kepenkli pencere (`pen_tahta`) kendiliğinden kandilsizdir.
- Dökülmüş sıva: `dokuk_dip(Y, s0, s1, y0, h, uc=(1, 1))` zeminden yükselen nem, `dokuk_sac(Y, s0, s1, y1, h)` saçak altı, `dokuk(...)` tek parça. Nedensiz leke koyma: su nereden iner, nem nereden çıkarsa orası dökülür. Az sayıda büyük, birkaç küçük.
- `dip_ot(A, yol, kapali=False, boy=0.40)`: duvar dibinde seyrek ot. Kapı önü boş kalır. `sarmasik(...)`: üç tur "yapıştırma" diye eleştirildi; yıkıntı dışında KULLANMA.
- `doseme`, `merdiven`, `mazgal(yikik=…)`: örnek `tekfur.py`. Küre, haç: `alem`.
- `taslar(şablon)`: şablondaki gerçek taşların yeri; tek taş gereken her yerde bunu kullan, dokudan rastgele kesme.
- Metalde (kurşun, tunç) pürüz ≥ 0,64: altı cam sayılır ve kandil ışığı alır.

## Işık
Işık satırı P5'indir (`gun.json`); ayar değiştirerek puan arama, kusur parçadadır. Akşam ve gece gölge yüzü serin, güneş yüzü sıcak olur; bunu gölgelendirici yapar, sen dokunma.

## Görünüş kuralları (eleştirmenler buna bakar)
Düz kutu, silindir, koni görünen hiçbir şey yok. Havada duran hiçbir şey yok. Kubbe pürüzsüz. Düz tek renk yüzey yok. Dökülmüş sıvada altındaki tuğla görünür (`dokukler`). Taş dizisi kemerin üstünde kesilir, köşede kenetlenir. Yıkık yerde duvarın kalınlığı ve moloz çekirdeği görünür; kenar basamaklıdır, düz kesik değil. Uzakta tekrar okunmasın: pencere türünü, onarımı, sarmaşığı yüzden yüze değiştir. 1453: yer yer bakımsız ama ayakta; minare yok; kilisede haç var.

## Koşut çalışma kuralları
- Yalnız kendi `<ad>.py` dosyalarına, `kanit.json`'daki kendi kaydına ve `godot/bugun_kb.gd`'nin sonuna ekleyeceğin işleve yaz. `mimari.py, kilise.py, pisir.py, parca.py, kanit.py, sablon.py, duzen.py`, gölgelendiriciler ve a–d atlasları ORTAK: değiştirme. Yeni ortak işlev gerekiyorsa kendi dosyanda yaz (ya da `<paket>_ortak.py`); ortak bir hata bulursan raporla.
- `kanit.json`'u kısa bir python ile oku-değiştir-yaz (başkası da yazıyor; dosyayı elde tutma). Aynı anda en çok 2 Godot (`SUREC=2`). `cikti/uzak_yer.json` ve `parcalar.json` kilitle yazılır, elle dokunma.
- git'e dokunma: kaydı ve göndermeyi ana yürütücü yapar.
- Uzak atlas dar: `px` 16 yerine büyük yalın yapıda 10–12 ver.

## 22.12 gecesi eklenenler
- `doseme(A, x0, x1, z0, z1, kenar=(...))`: kapı önünde dağılmış döşeme (zemin y ≈ 0,012). `yikinti(A, [(x, z, yayılma, adet)], tohum)`: duvar dibine düşmüş, yarı gömülü taşlar. Her anıtın kapı önüne ilkini (300–500 üçgen), iki–dört köşesine ikincisini koy: yapı çayıra bırakılmış maket gibi durmasın.
- `sutun_kit.py`: tek tek örülmüş taş `blok(A, M, s0, s1, y0, y1, …)` (`M = Duz(yuz)` ya da `Silindir`), `tas_kaide`, `profil`, `basamak`, `tambur`, `korint`, kabartma `heykel_figur` / `oyma`, bronz yontu `yontu` + `yontu_koy`. Örnek: `sutunlar.py` (bir betikte birkaç anıt: `/root/is/p12/ben/kurs.sh sutunlar.py <ad>`).
- `A.dok_s` (varsayılan 0,030): sıva döküğü kenarının sadeleştirmesi; büyük yapıda 0,06 üçgen kazandırır ama kenar sert okunur.
- Bugünkü hâl için kendi dosyanı aç: `godot/bugun_anit.gd` örnek (`"bugunan:<işlev>"`), ya da `godot/bugun_kb.gd` sonuna ekle.
- `bak.py` uzaklığı BAŞLANGIÇ NOKTASINDAN ölçülür: 25 m için yarı eni ekle.
- Komşular (gök, bitki, toprak) 22:13'te yenilendi: `/root/is/komsu`. Eleştirmene gidecek kareler bu sürümle çekilir.

## 23.12 eklenenler (EK_3)
- **Kız Kulesi:** `python kiz_kulesi.py a|b`. Kaya eteği `kaya.py`'den (`h` atlası). `A.yalin = True`: bu parçalar f/g uzak atlasına pişmez, k1 ve k2 a–d ile h'den okur. k2 kütleleri `kutle2`; yalın kademede taş şablonu dikine uzarsa eni de aynı oranda büyür (`mimari.duvar`), yoksa taş dikey çizgiye döner.
- **Üsküdar:** `python uskudar.py mescit|iskele|avlu|kiyi|cekek|yelkenli|yerlesim`. `yerlesim` yalnız `cikti/uskudar.json` yazar (ev, ağaç, avlu, kıyı öbeği, yanan pencere, gece feneri). Ağ sahnede kurulur: `godot/koy.gd`.
- **Kanıt sahnesinde ada:** `kanit.json` `ada` alanı. `koy` köyün yönü (derece), `uzak` uzaklığı, `koye: true` su ayarını köyün uzaklığına göre seçer (köy tek başına çekilirken), `yansi` / `guc` / `guc_uzak` / `boy` / `boy_uzak` / `tepe` / `tepe_uzak` suya düşen yansıma, `marti`, `yelkenli`. Yalnız kanıt karesi içindir, oyuna gitmez.
- **Mahalle halkası:** `kanit.json` `"mahalle": 0..1` anıtın çevresine P4 evleri dizer. Anıtın önünü ve gölgesini kapatmaz.
- **Işık:** P5'in kilitli `gun.json`'ı olduğu gibi okunur, çarpan konmaz. Yalnız sis payı bizim (`cek.gd` `SIS`). Tek iş için `"sis": {"gece": 0.002}` yazılabilir.
- **Çekim süzgeci:** `KIP=aksam,gece ESKI=0 SUREC=1 python kanit.py <ad> [yakin|uzak|lod|<kare adı>]`.
- **Yüz kapısı:** P1'in `kapi2.py`'si (`git show origin/wip/ist3d-p1:devir/ist3d/p1/arac/kapi2.py`); `--olu <kare>…` ölü karo payı ≤ %2.
- **Kör puan:** soru `ELESTIRI_SORUSU.md`; set `python kor_set.py <klasör> <tohum> <kare>…`; sonuç `python kor_set.py oku <klasör> <puan.json>…` (`NOT=B` karenin bütünü, öntanım yalnız yapı). Çapalar kendiliğinden girer; anahtar klasörün dışındadır.
- **Tuzaklar (köy):** `kiz_kulesi.kayik(..., su)` gövdeyi `su` yüksekliğine oturtur; karadaki kayıkta 0 ver. Uzak su düzlemi yakınla aynı yükseklikte olmalı (`komsu_ada._kur_deniz`): 30 cm fark tekneyi havada bırakır. Gölge menzili `isik()` içinde kurulur, `sahne()`de kurulursa ezilir.
- **Dip otu:** `p12.gdshaderinc` `KESIK` dalı; yaprak kartının ışığı iki yüzden geçer, parlaması yoktur.

extends RefCounted
## G34 YERE BASMA (GDeri modelinin ayakları; sahibi: "genel olarak tüm karakterlerde … yere basma fiziği bozuk,
## karakterler yere basmıyor kayıyor"). Bacakların hedefini kurar; IK'yı GDeri uygular (iki kemikli _ik).
##
## Bacaklar modelin kendi animasyonundan gelir (katman 1, ve katman 2'de ayakta/yürürken: konuşan, jest yapan, eşya
## taşıyan da). Bu modül animasyonun ayağını DÜNYAYA bağlar:
##   kip 2 (yürü/koş: walk/run animasyonu): animasyonun ayağı en alçak noktasına inince o yer ebeveyn uzayında (taşıyıcı:
##     gemi, kayık) kilitlenir; kilitliyken bilek orada kalır, ayak kalkınca kilit farkı havada söner. Adım boyu ve
##     doğrultusu hızla eşlenir (GDeri: yavaşta kısa adım, yan/geri yürüyüşte adım hız doğrultusunda).
##   kip 1 (dur ve 0,35 m/sn altı yavaş hareket: boşta animasyonu): iki ayak dünyaya kilitli. Gövde dönünce ya da kişi
##     kayınca ayak yerinde kalır; ayağın animasyondaki yeri ("ev") ADIM_D'den uzaklaşınca ya da ayak ADIM_ACI'dan çok
##     dönünce ayak kalkar, kavisle yeni yerine basar (yordamsal adım; aynı anda tek ayak, sırayla). Yavaş yürüyüşte
##     adımlar kendiliğinden ardışık gelir (iniş yeri hızla öngörülür): kısa adımlı yürüme.
## Zemin: ayak başına ışın (Unclip.floor_hit: görünen/basılabilir zemin), taban ortası, topuk ve burun. Bilek tabanın
## zemin yüksekliğine; taban zemin eğimine döner (EGIM_EN'e dek); basamak kenarında ayak üst basamağa alınır (burun
## basamağın içinde, topuk havada kalmaz). Leğen (model) alçak ayağın zeminine iner, bacak yetişmiyorsa yetişecek kadar
## (diz kırılır). Işın yalnız yakın (ISIN_LOD) ve görünen kişide; ötekinde zemin modelin taban düzlemi sayılır.

const Evre := preload("res://scripts/veri/evre.gd")
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const Unclip_ := preload("res://scripts/npc/unclip.gd")

## Kilit: animasyonun ayağı en alçak noktasının bu kadar üstüne (model birimi; kadro modellerinde bacak 0,44–0,52 birim,
## dünyada ≈ ×2: 2,3 cm / 4,8 cm) inince basar, BIRAK'ı aşınca kalkar.
## Kilitliyken bilek animasyonun topuk kalkışı kadar yükselir (yatayda yerinde): topuk kalkarken bilek ileri gidiyor,
## taban yerde kayıyordu; kalkış bilek ≈ 5 cm yükselince (taban yerden ayrılmış)
## W19Y4: koşudan duruşta geride kalan ayağın adımı başlarken leğen o ayağın eski yerine yetişmek için bir karede 20-39 cm
## iniyordu (adımın ilk yarısında ayak havada; leğen yalnız inen yarıda). GAYAK_PELADIM0=1: eskisi
static var _pel_adim := not OS.has_environment("GAYAK_PELADIM0")
const PEL_YATAY := 0.08
## f43 DURUŞ EVİ (inceleme: Fatih "durunca çömeliyor, emekler gibi"): yordamsal adımın hedefi adımın başladığı karedeki ev
## (H: animasyonun bileği). Yürüyüş biterken (kip 2 → 1) GDeri walk'tan boşta klibine KARISIM'la (0,2 sn) geçiyor; o sürede H
## hâlâ walk pozunda: geçişte salınan ayak walk pozunun gerideki yerine (kalkis: −0,15 → −0,30 m, adım 0,55 → 0,71 BÜYÜYOR),
## karışım başında atılan adım yarım yere (+0,40 → +0,30) gidiyor, toplanma 3 adım / 0,6–0,8 sn sürüyor, geride kilitli ayak
## leğeni 6–8 cm indiriyordu. Geçişten sonraki DUR_EV_T sn'de adım gereği ve hedefi "duruş evi"nden: ayak uyluk başlarının
## ortasının altında (ileri-geri farkı sıfır; boşta pozunun ayakları da kalçanın altında, ±2 cm), yanı animasyonun (H)
## yanı; hız öngörüsü yok (kişi durdu, gecikmeli hız). GAYAK_DURTOP0=1: eskisi
static var _durtop := not OS.has_environment("GAYAK_DURTOP0")
const DUR_EV_T := 0.25
## W19 FX-B YÜRÜYÜŞ BAŞI (3 Hikmet "duruştan yürüyüşe geçişte derin hamle/çömelme"; iz fx/B oyun/s3iz/log_3.txt,
## AYAK34DBG): duran kişinin yordamsal adımı inişindeyken (adim 0,98) yürüyüş başlayınca _gecis(2) ayağı salınıma atıyordu,
## kalan fark (animasyonun walk bileğine uzaklığı) 0,36 m. Fark sönmeden ayak basmadığı için (alçak değil) ayak 0,75 sn
## yerin 3-10 cm üstünde süzülüyor, öbür (kilitli) ayak dayanaklı kilitte "öbür ayak havada" kuralıyla bırakılamıyor:
## gövde 0,6 m ilerlerken geride parmak ucunda kalıyordu (bilek yerden 37 cm); salınan ayağın uzak hedefi leğeni sınırsız
## indiriyordu (hedef -0,56 m, PEL_ALT'a kırpıldı; baş 1,43 -> 0,95 m). Şimdi: inişteki adım (adim >= ADIM_BITIR) olduğu
## yerde biter (basar, iki ayak yerde: yürüyüş öbür ayağı KOP/basma dilimiyle bırakır; adim 0,8'de kavis 4-5 cm); basmayan (salınan, adımdaki) ayağın
## YATAY uzaklığından gelen leğen inişi de PEL_YATAY ile sınırlı (kalanı ayak erime çekilir, aşağıda); tek dayanakta
## (öbür ayak havada) kilitli ayağın animasyon evinden geride kalışından gelen iniş de (koşu başı). GDERI_FXB0=1: eskisi
static var _fxb := not OS.has_environment("GDERI_FXB0")
## W20 FX-F YÜRÜYÜŞ BAŞI LEĞEN: FX-B'nin basmayan ayak kuralı (PEL_YATAY 8 cm) yürüyüş başında hâlâ tek karede 8 cm iniş
## bırakıyordu (3 Hikmet; oyun içi iz fx/B/oyun/s3iz3 f=254: kip 2, sol basılı, sağ salınıma atılmış ek=0,376 m, leğen
## hedefi tam -0,080 = PEL_YATAY; f=253 kip 1 inişteki adımda -0,046). Havadaki (salınan/adımdaki) ayak gövdeyi taşımaz:
## gerçek yürüyüşte leğen salınan bacak için inmez, ayak bacağın erimine çekilir (aşağıdaki "yetişemeyen ayak" dalı).
## Basmayan ayağın yatay uzaklığından gelen iniş PEL_YATAY_SAL'la (1,5 cm) sınırlı; zemin farkı (merdiven, eğim) yine sınırsız.
## GDERI_FXF0=1: eskisi (PEL_YATAY)
static var _fxf := not OS.has_environment("GDERI_FXF0")
const PEL_YATAY_SAL := 0.015
const ADIM_BITIR := 0.8
## W19 FX-B: dayanaklı kilit öbür ayak havadayken de bu uzaklıkta bırakılır (iki ayak havada kalırsa _iki_havada alçaktakini
## olduğu yere bastırır): kilitli ayak gövdenin 0,6 m gerisinde parmak ucunda kalmaz
const KOP_EN := 0.5
## G37 SABİT DURUŞ (GDeri._durus37): bacak boyları (m), diz hedefleri (rad), leğenin yatıklığı (rad; + : s = 0 yanı yukarı)
var durus := false
var boy := [0.0, 0.0]
var diz_h := [0.1, 0.2]
var durus_inis := 0.0
var rol := 0.0
var rol0 := 0.0                 # iskeletin dinlenmedeki yatıklığı (iki uyluk başının yükseklik farkı: Nihat2'de 6°)
var _tf_son := [0.0, 0.0]
var gecikme := 0.0      # G37: basılı ayağın klipteki evinden geride kalışı (ebeveyn uzayı m; _yuru)
var yuru_pay := 0.01      # G37: yürürken leğenin klibe eklenen yüksekliği (ebeveyn uzayı m)
var topuk_f := [0.0, 0.0]      # bu karede erim için kalkan topuk (rad)
var _kal_y := NAN               # uyluk başları ortasının köke göre yumuşatılmış yüksekliği (dünya m)
const ROL_EN := 0.11            # leğenin toplam yatıklığı (rad, 6,3°)
const DURUS_HD := 0.3           # duran ayak kalçadan bacak boyunun en çok bu kadarı uzakta sayılır (kalanı adım kapatır)
var _dur_t := 9.0               # kip 2 → 1 geçişinden beri (sn)
var _kc := Vector3.INF          # bu karenin uyluk başları ortası (ebeveyn uzayı)
const TEMAS := 0.012
const BIRAK := 0.025
## Yordamsal adım (dünya m × ölçek): evden uzaklık, dönüş açısı (rad, ≈26°), süre (sn), tepe yüksekliği, iki adım arası
const ADIM_D := 0.11
## G37: duruşta öndeki ayak evinin bu kat ADIM_D ötesindeyse de yerinde kalır (17 cm; insan durunca ön ayağını geri çekmez)
const SON_TOL := 1.55
var tol := [1.0, 1.0]
var kalan := Vector3.ZERO
const ADIM_ACI := 0.45
const ADIM_T := 0.28
const ADIM_H := 0.08
const ADIM_ARA := 0.03
const ADIM_ARA_DON := 0.08
## Yavaş yürüyüşte (kişi ilerliyor) adım: evden bu kadar uzaklaşınca, iniş yeri hızın bu kadar saniyesi önde (kısa
## sürtünme adımı değil, belirgin adım); yerinde dönüşte iniş açısı dönüş hızının bu kadar saniyesi ileride
const ADIM_D_YURU := 0.15
const ONDE_T := 0.7
const DONUS_T := 0.5
## G34c: yerinde dönüşte sıradaki ayak bu kadar hatada (1: tam eşik) adım atar
const DONUS_ESIK := 0.6
const DON_ONDE := 1.15       # rad; öncü ayak dönüşün en çok bu kadar ilerisine basar
## G34b: duruşta inen ayak öbür ayaktan yana doğru en az bu kadar uzakta (m × ölçek)
const AYRIM := 0.16
## G34b: kıpırdayan ayağın yerden en az yüksekliği (m × ölçek; denetimin temas payı 2,5 cm, havada eşiği 4 cm)
const YUKSEL := 0.032
## Yürüyüşte kilit bu kadar (× ölçek) ayrılırsa bırakılır (dönüşte ani doğrultu değişimi); kalan fark havada söner
const KOP := 0.32
const SALIM := 0.14
## Işın: kameraya uzaklık sınırı (G34b: denetimin 25 m'sinden biraz geniş: sınırda kamera kıpırdayınca ayak ışınsız kalıp
## denetimde gömük görünüyordu); kökün üstünden/altından aranan zemin
const ISIN_LOD := 27.0
const DUZ_TABAN := ["hand_in_coat"]
const DIK_SICRA := 0.25      # m: tek karede bu kadar alçalıp yükselen kişi yerine konmuştur, ayak kilidi eski yükseklikte kalmaz
const ISIN_UST := 0.5
const ISIN_ALT := 0.9
## Leğenin inişi/çıkışı sınırı (m)
const PEL_ALT := -0.45
const PEL_UST := 0.3
## Taban en çok bu kadar eğilir (rad, ≈24°)
const EGIM_EN := 0.42
## Topuk ve burun ışını (bilekten, kişinin önü doğrultusunda; m × ölçek); bu kadar farkta basamak kenarı sayılır
const TOPUK := 0.05
const BURUN := 0.14
const BASAMAK := 0.035
## G43 YOKUŞ BASAMAK DEĞİL: 35 cm önü 3,5 cm'den farklı her yer basamak sayılıyordu: 6 dereceden dik her yokuşta yürüyüş merdiven
## kipine geçip yere basma kurallarını (düz taban, itiş, topuk sınırı) kapatıyor, adımı %40 kısaltıyordu; basan ayağın topuğu kalça
## daha ayağın üstündeyken 5 cm havadaydı. İki noktanın yüzey eğimi farkı açıklıyorsa yokuştur. GDERI_YOKUS0=1: eskisi
static var _yokus43 := not OS.has_environment("GDERI_YOKUS0")
const YOKUS_NY := 0.92         # daha dik yüzey (23 derece): merdivenin rampa çarpışması, basamak sayılır
const YOKUS_HATA := 0.02

func _yokus_mu(a0: Array, a1: Array, d: Vector3) -> bool:
	var n0: Vector3 = a0[1]
	var n1: Vector3 = a1[1]
	if not _yokus43 or n0.y < YOKUS_NY or n1.y < YOKUS_NY:
		return false
	return absf(float(a1[0]) - float(a0[0]) - (_egim_y(n0, d) + _egim_y(n1, d)) * 0.5) < YOKUS_HATA * _ks
## G34d DAYANAK (yürüyüşte basan ayak): kilit BİLEKTE değil tabanın yere değen noktasında (topuk ya da parmak kökü). G34c'de
## bilek yatayda yerinde tutuluyordu: topuk kalkarken (ayak burun aşağı dönerken) bilek yerinde kaldığı için parmak ucu
## geriye/yere giriyor, kilit bilek BIRAK kadar kalkınca (parmak hâlâ yerde) bırakılıyor ve kalan fark (bilek ile
## animasyonun öne geçmiş bileği arası) EK_T'de sönerken parmak ucu yerde 5–15 cm ileri sürünüyordu (inceleyici: "işaret
## yerde, ayak ileride"). Şimdi ayak dayanak noktası çevresinde yuvarlanır (topuk basışından parmak köküne: öbür nokta
## zemine inince dayanak ona geçer), kilit animasyonun tabanının en alçak noktası DAYANAK_BIRAK'ı aşınca (parmak da
## kalkınca) bırakılır. GAYAK_PIVOT0: eski (bilek) kilit
const DAYANAK_BIRAK := 0.02
## G34d SALINIMDA TABAN PAYI: salınan ayağın TABANININ (topuk, parmak kökü, parmak ucu; ağdan) en alçak noktası zeminden en az
## bu kadar (m × ölçek) yukarıda; salınımın başında ve sonunda (döngünün basma maskesinden ilerleme) yumuşakça 0'a iner. Nihat2
## yürüyüşünde salınan ayak 60–70° burun aşağı: bilek animasyonun yüksekliğindeyken parmak ucu bütün salınım boyunca
## yerden 0,5–2,5 cm (taşırken 2,7 cm İÇİNDE) 50 cm ileri gidiyordu (taban ölçüsü, tests/_ayak34d/taban_kayma.gd)
const SAL_PAY := 0.035
static var _pivot0 := OS.has_environment("GAYAK_PIVOT0")
static var _dbg_taban := OS.has_environment("GAYAK_DBG_TABAN")

var g                         # GDeri
var kip := 0                  # 0 yok, 1 dur, 2 yürü
var bas := [false, false]     # ayak kilitli (ebeveyn uzayında)
var zorla := [false, false]   # G34b: iki ayak havadayken zorla basan ayak (öbürü inene dek kilitli)
var p_bas := [Vector3.ZERO, Vector3.ZERO]
var q_bas := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var n_bas := [Vector3.UP, Vector3.UP]
var adim := [-1.0, -1.0]      # yordamsal adımın ilerlemesi (0..1; < 0 yok)
var a_bas := [Vector3.ZERO, Vector3.ZERO]
var a_son := [Vector3.ZERO, Vector3.ZERO]
var a_qa := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var a_qb := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var a_h := [ADIM_H, ADIM_H]
var a_yan := [Vector3.ZERO, Vector3.ZERO]      # G34b: adımın yolu öbür ayaktan dışa doğru bu kadar eğilir (yayın tepesinde)
var ek := [Vector3.ZERO, Vector3.ZERO]          # salınımda sönen kilit farkı (ebeveyn uzayı)
var ek0 := [Vector3.ZERO, Vector3.ZERO]         # bırakıldığı andaki fark
const EK_AZ := 0.13
var sal_o := [-1.0, -1.0]                       # önceki karedeki sal_u
var ek_u := [1.0, 1.0]                          # farkın sönüşü (0..1): ayak kavisle animasyonun yerine gider
var zs := [NAN, NAN]                            # salınan ayağın altındaki zemin (yumuşatılmış, ebeveyn uzayı)
var zg := [0.0, 0.0]                            # bu karede ayağın zemini (ebeveyn uzayı y)
var hedef := [Vector3.ZERO, Vector3.ZERO]       # bilek hedefi (ebeveyn uzayı)
var hedef_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var son := [Vector3.INF, Vector3.INF]           # bir önceki karenin hedefi
var son_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var piv := [-1, -1]                             # G34d: basan ayağın dayanağı (0 topuk, 1 parmak kökü; -1 yok)
var piv_p := [Vector3.ZERO, Vector3.ZERO]       # dayanağın yerdeki noktası (ebeveyn uzayı)
var piv_n := [0, 0]                             # dayanak bu kadar karedir sürüyor
var _off: Array = []                            # [s] -> [topuk, parmak kökü, parmak kemiği, parmak ucu (parmak kemiğinin yerel uzayında), parmak kökünün ayaktaki yeri]
var yon_k := [NAN, NAN]                        # G34d: basılı ayağın kilitteki yönü (rad; NAN yok)
var yon_e := [0.0, 0.0]                         # basılı ayağa uygulanan yön farkı (rad, dikey eksende)
var yon_e0 := [0.0, 0.0]                        # bırakıldığındaki fark (salınımda söner)
var yon_u := [1.0, 1.0]
var topuk_k := [0.0, 0.0]
var _duz_n := [0, 0]
var _vs_son: Array = [[], []]
var _dur_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _dur_p := [Vector3.INF, Vector3.INF]
var _dur_h := [Vector3.ZERO, Vector3.ZERO]
var _duz_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]                       # dönüşte topuk kalkışının ağırlığı
## Basılı ayakta bacağın en çok burulması (rad, ≈34°) ve dönüşte topuğun kalkış açısı (rad, ≈12°)
const YON_EN := 0.6
const TOPUK_KALK := 0.3
var yon_sal := [0.0, 0.0]
var sal_u := [-1.0, -1.0]                       # G34d: salınımın ilerlemesi (0..1, basma maskesinden; < 0 basma ya da bilinmiyor)
var dbg_pay := [0.0, 0.0]
var ev_h := [Vector3.ZERO, Vector3.ZERO]      # klipteki evler (son karede)
var dbg_lw := [0.0, 0.0]
## Bir önceki karede IK'nın bilek hedefine yetişemediği kadar (m; GDeri yazar): duran ayak hedefine erişemiyorsa adım atar
var ik_hata := [0.0, 0.0]
var dbg_pel := [0.0, 0.0, 0.0, 0.0]
var pel := 0.0
var vel := Vector3.ZERO
var yaw_hiz := 0.0      # gövdenin dikey eksende dönüş hızı (rad/sn): yerinde dönüşte adım ileriye
## Önde basamak (yürüyüş yönünde 35 cm önün zemini kökünkinden BASAMAK'tan çok farklı): 0..1, yumuşak. GDeri bununla
## merdivende adımı kısaltır (tam adımda salınan ayak iki basamak yukarıya uzanıp bacak yatay kalıyordu)
var merdiven := 0.0
var _mr_t := 0.0
var _mr_h := 0.0
static var _mr_log := OS.get_environment("GAYAK_MERDIVEN") == "1"
var _mr_yazildi := false
var _yaw := INF
var isin := true
## G34c UCUZ KİP: kameradan UCUZ_D'den uzak ya da seyrek güncellenen kişide taban yalnız bilek ışınıyla (burun/topuk ışını,
## basamak kesiti, salınan ayağın burun ışını, önde basamak bakışı yok): 26'nın kalabalığında GAyak'ın yarısı uzaktaki
## askerlerin kesitine/ağ sorgusuna gidiyordu; o uzaklıkta basamak kenarındaki birkaç cm görünmez
const UCUZ_D := 15.0
var ucuz := false
## G34c: YAKIN_D'den uzakta salınan ayağın zemini düzlemden (yukarıda), inişe yaklaşma yalnız merdivende
const YAKIN_D := 8.0
var orta := false
var uzak_son := 0.0
var _kz_t := 0.0
var _kz_y := NAN
## Kilit başlarken (kip 0 → 1/2) ayakların dünyadaki yeri (modelin son karesi): ayak oradan kilitlenir, evine adımla gider
var baslangic: Array = []
var baslangic_q: Array = []
## G34c: modelin son karesindeki ayak evine bu kadar yakınsa oradan kilitlenir (G34b 0,6: ilk karenin bağ pozundaki
## ayağı da kabul ediyordu); uzaksa evine basar
const BASLANGIC_D := 0.25
var _ilk := true
## G34c: GAyak'ın yaşı (sn): denetim açılışı (modelin bağ pozundan ilk animasyon pozuna karışması) ayrı sayar
var yas := 0.0
var _dur_lw := [0.0, 0.0]
## G34c: basamağa sığmak için ayağın dışa dönüşü (rad, dikey eksen; ebeveyn uzayı)
var yaw_ek := [0.0, 0.0]
## G34c: kişinin sol ayağının sırası (0/1)
var sol_s := 0
var _h_son: Array = []
var _acilis_t := 0.0
var _lp_acilis := Vector3.INF
## Yürüyüşte animasyonun zamanından basma (GDeri: döngü maskesi; null: yükseklik eşiği)
var basma: Array = [null, null]
var _ara := 0.0
var _son_adim := -1
static var _isbek44 := not OS.has_environment("GDERI_ISBEK0")
const IS_BEKLE := 0.8       # sn (bir vuruştan uzun)
## BOŞUNA ADIM: ayak zaten evindeyken bacağın erimi için istenen adım aynı yere basıyor, erim yine aşılıyor, işçi saniyede iki üç kez
## yerinde adım atıp kalçasını sallıyordu (testere, süpürge, kürek: 30 sn'de 35-89 adım). Evindeki ayak basılı kalır
static var _bosuna44 := not OS.has_environment("GDERI_BOSUNA0")
var _is_bek := 0.0
var _isb_son := false
var _lp := Vector3.INF
var _par_id := -1
var _pt := Transform3D.IDENTITY
var _pi := Transform3D.IDENTITY
var _pq := Quaternion.IDENTITY
var _fwd := Vector3.BACK
var _root := Vector3.ZERO
var tbs := PackedFloat32Array([0.07, 0.07])      # iki ayağın bilek kemiği–taban payı (dünya m); GDeri yazar (G37: ayrı ayrı)
var _sc := 1.0       # modelin dünya ölçeği (model birimi → m)
var _ks := 1.0       # kişinin ölçeği (çocukta < 1): metre cinsinden eşikler bununla
## G34b: bilekten burun ucuna / topuğa (m, ölçek 1'de; modelin ağından, ayak_olcu)
var _burun := BURUN
var _topuk := TOPUK
var _boy_ok := false
## Zemin önbelleği (ayak başına): son sorgunun xz'si, sonucu, yaşı
var _zc_p := [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
var _zc := [[], [], [], [], [], [], [], []]
var _zc_t := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
## Ölçüm (başarım): bu karedeki ışın sayısı (statik toplam)
static var isin_say := 0
## G34c başarım dökümü (AYAK34PROF=1): bölüm başına µs ve çağrı sayısı, 5 sn'de bir "AYAK34PROF" satırı
static var prof := OS.get_environment("AYAK34PROF") == "1"
static var _pr := {}
static var _pr_t := 0

static func _pr_ekle(ad: String, us: int) -> void:
	var a: Array = _pr.get(ad, [0, 0])
	a[0] += us
	a[1] += 1
	_pr[ad] = a
	var now := Time.get_ticks_msec()
	if _pr_t == 0:
		_pr_t = now
	elif now - _pr_t >= 5000:
		var t := ""
		for k in _pr:
			t += " %s=%d/%d" % [k, _pr[k][0], _pr[k][1]]
		print("AYAK34PROF ms=%d%s mz_ag=%d mz_ucgen=%d mz_aday=%d mz_kur_us=%d mz_kur=%d" % [now - _pr_t, t, Unclip_.mz_say[0], Unclip_.mz_say[1], Unclip_.mz_say[2], Unclip_.mz_say[3], Unclip_.mz_say[4]])
		Unclip_.mz_say = [0, 0, 0, 0, 0]
		_pr.clear()
		_pr_t = now

## G34b KALABALIK: zemin ışını en çok ISIN_EN kişiye, kameraya en yakınlara (26'da 25 m içinde 40 kişi: GAyak kare başına
## 12 ms'ye çıkıyordu). Bir önceki karede ışın isteyenlerin uzaklıkları sıralanır, ISIN_EN'inci uzaklık bu karenin sınırı
## olur; ötekiler modelin taban düzleminde (G34'ün ışınsız yolu)
const ISIN_EN := 14
static var _iz_f := -1
static var _iz_d: Array = []
static var _iz_sinir := ISIN_LOD

static func isin_izin(d: float) -> bool:
	if d > ISIN_LOD:
		return false
	if Sira.acik and not Sira.isin0:      # karede yalnız birkaç kişi soruyor: en yakın 14'ü bütün kişilerden sıra seçer
		return d <= Sira.isin_sinir
	var f := Engine.get_process_frames()
	if f != _iz_f:
		_iz_f = f
		if _iz_d.size() > ISIN_EN:
			_iz_d.sort()
			_iz_sinir = float(_iz_d[ISIN_EN - 1]) + 0.5
		else:
			_iz_sinir = ISIN_LOD
		_iz_d.clear()
	_iz_d.append(d)
	return d <= _iz_sinir


func _init(gd) -> void:
	g = gd


func sifirla() -> void:
	kip = 0
	bas = [false, false]
	zorla = [false, false]
	adim = [-1.0, -1.0]
	ek = [Vector3.ZERO, Vector3.ZERO]
	ek_u = [1.0, 1.0]
	zs = [NAN, NAN]
	son = [Vector3.INF, Vector3.INF]
	piv = [-1, -1]
	piv_n = [0, 0]
	_zc_p = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	_lp = Vector3.INF
	vel = Vector3.ZERO
	_kal_y = NAN
	yuru_pay = 0.01 * _ks
	rol = 0.0


## Ebeveyn uzayında p'nin altındaki zemin [y, normal] (ebeveyn uzayı). Işın kapalıysa ya da zemin yoksa taban düzlemi.
func _isin(p: Vector3, duz_y: float) -> Array:
	if not isin:
		return [duz_y, Vector3.UP, false]
	var w := _pt * Vector3(p.x, _root.y, p.z)
	isin_say += 1
	var t0 := Time.get_ticks_usec() if prof else 0
	var h := Unclip_.floor_hit(g.kisi, w, ISIN_UST, ISIN_ALT, true)
	if prof:
		_pr_ekle("isin", Time.get_ticks_usec() - t0)
	if h.is_empty() or (_pi * Vector3(w.x, float(h[0]), w.z)).y < _root.y - 0.35 * _ks:
		# Kökün altında görünen çarpışma yok ya da 35 cm'den çok aşağıda: kişi görünen ama çarpışmasız bir ağın üstünde
		# (26: hendeğin üstündeki tahta köprü, hendek dibinin çamuru; sur yolu ağı) ya da kenarda. G34b: o ağın yüzeyi
		# aranır (Unclip.mesh_floor_y); kökün ±35 cm'sinde yoksa ayak aşağıdaki çarpışmaya inmez (G34/Ayak kuralı: 26'da
		# döşeme ağındakiler 50 cm gömülüyordu), modelin taban düzleminde kalır
		isin_say += 1
		var zm := _ag_zemin(w)
		if not is_nan(zm):
			var ym := (_pi * Vector3(w.x, zm, w.z)).y
			if absf(ym - _root.y) <= 0.35 * _ks:
				return [ym, Vector3.UP, true]
		return [duz_y, Vector3.UP, false]
	var y := (_pi * Vector3(w.x, float(h[0]), w.z)).y
	var n := (_pi.basis * (h[1] as Vector3)).normalized()
	if n.y < 0.55:
		n = Vector3.UP
	if _ag_ustte:
		# G34b: bu kişinin altında görünen ağ çarpışmanın üstünde (26: hendek dibinin çamur ağı görünmez döşemenin 10–13 cm
		# üstünde): ayak ağın yüzeyine
		isin_say += 1
		var zm := _ag_zemin(w)
		if not is_nan(zm):
			var ym := (_pi * Vector3(w.x, zm, w.z)).y
			if ym > y + 0.005 and ym - _root.y <= 0.35 * _ks:
				return [ym, Vector3.UP, true]
	return [y, n, true]


## G34b: görünen ağın zemini (Unclip.mesh_floor_y) önbellekli: sorgu pahalı (26'da sorgu başına ~140 µs), duran ayak ve
## kesit aynı noktaları defalarca soruyordu. G34c: önbellek BÜTÜN kişilere ortak (dünya, 10 cm × 20 cm yükseklik hücresi,
## 1 sn: 26'da hendek dolgusu yükseliyor; 10 sn'lik önbellekte ayaklar dolgunun 4–12 cm içinde kalıyordu): kişi başına 1 sn'lik önbellek kalabalıkta (26) kare başına ~40 sorgu bırakıyordu
static var _agz := {}
static var _agz_t := 0

func _ag_zemin(w: Vector3) -> float:
	var t := Time.get_ticks_msec()
	if t - _agz_t > 1000:
		_agz_t = t
		_agz.clear()
	var k := Vector3i(roundi(w.x * 10.0), roundi(w.y * 5.0), roundi(w.z * 10.0))
	if _agz.has(k):
		return _agz[k]
	isin_say += 1
	var t0 := Time.get_ticks_usec() if prof else 0
	var r := Unclip_.mesh_floor_y(g.kisi, Vector3(w.x, k.y / 5.0, w.z), ISIN_UST + 0.1, ISIN_ALT + 0.1)
	if prof:
		_pr_ekle("ag", Time.get_ticks_usec() - t0)
	_agz[k] = r
	return r


## G34b: kişinin altında görünen ağ çarpışmanın 2 cm'den çok üstünde mi (saniyede bir, ışın açıkken)
var _ag_ustte := false
var _ag_t := 1.0 + randf()     # ilk denetim açılıştan sonra

func _ag_denetle(dt: float) -> void:
	_ag_t -= dt
	if _ag_t > 0.0 or not isin:
		return
	_ag_t = 1.0 + randf() * 0.2
	var t0 := Time.get_ticks_usec() if prof else 0
	_ag_denetle_ic()
	if prof:
		_pr_ekle("agdenet", Time.get_ticks_usec() - t0)


func _ag_denetle_ic() -> void:
	var w := _pt * _root
	var h := Unclip_.floor_hit(g.kisi, w, ISIN_UST, ISIN_ALT)
	# Kök görünen bir çarpışmanın üstündeyse (olağan durum) ağ aranmaz: ağ sorgusu pahalı (ilk sorgu sahnenin ağ listesini
	# ve ağın üçgen ızgarasını kurar; bölüm açılışında her kişide çağrılınca 2'de 9 sn'lik takılma yapıyordu)
	if not h.is_empty() and absf(float(h[0]) - w.y) < 0.03:
		_ag_ustte = false
		return
	var zm := Unclip_.mesh_floor_y(g.kisi, w, 0.3, ISIN_ALT)
	_ag_ustte = not is_nan(zm) and (h.is_empty() or zm > float(h[0]) + 0.02)


## Taban için zemin: orta (bilek altı), topuk ve burun. Burun ya da topuk daha yüksek bir basamağın içine düşüyorsa
## (basamak kenarı) kenar üç ışınla bulunur ve ayak kenardan en az kayacak yöne, tümüyle tek basamağa alınır (topuk
## havada, burun basamağın içinde kalmaz). Dönüş [taban xz'si (kaymış olabilir), y, normal].
## G34c: taban zemini önbelleği (kişi başına; 2 cm × 2 cm × ~6°, 0,5 sn): salınan ayak inişin son 6 cm'sinde her karede
## basacağı yeri soruyordu (merdivende her karede kesit)
var _tzc := {}
var _tzc_t := 0.0

func _taban_zemin(p: Vector3, duz_y: float, s := -1) -> Array:
	var t0 := Time.get_ticks_usec() if prof else 0
	var r: Array
	if isin:
		var t := Evre.saat()
		if t - _tzc_t > 0.5:
			_tzc_t = t
			_tzc.clear()
		var k := Vector4i(roundi(p.x * 50.0), roundi(p.z * 50.0), roundi(_root.y * 20.0), roundi(atan2(_fwd.x, _fwd.z) * 10.0) * 4 + s + 1)
		if _tzc.has(k):
			var c: Array = _tzc[k]
			r = [p + (c[0] as Vector3), c[1], c[2], c[3]]
		else:
			r = _taban_zemin_ic(p, duz_y, s)
			_tzc[k] = [(r[0] as Vector3) - p, r[1], r[2], r[3] if r.size() > 3 else 0.0]
	else:
		r = _taban_zemin_ic(p, duz_y, s)
	if r.size() < 4:
		r = [r[0], r[1], r[2], 0.0]
	if prof:
		_pr_ekle("taban", Time.get_ticks_usec() - t0)
	return r


func _taban_zemin_ic(p: Vector3, duz_y: float, s := -1) -> Array:
	var m := _isin(p, duz_y)
	if isin and not m[2]:
		# Ayağın altı boşluk ya da kökün çok altı (kişi bir kenarda, sur yolunun ucunda): ayak kalçanın altına doğru, kökün
		# zeminine çekilir (havada asılı kalmaz; Ayak'ın kenar kuralı)
		for k in [0.5, 1.0]:
			var q := p.lerp(Vector3(_root.x, p.y, _root.z), k)
			var mq := _isin(q, duz_y)
			if mq[2]:
				return [q, mq[0], mq[1]]
	if not isin or not m[2] or ucuz or (orta and merdiven <= 0.0):
		return [p, m[0], m[1]]
	var f := _fwd * _ks
	var my: float = m[0]
	var burun := _burun * _ks
	var topuk := _topuk * _ks
	var t := _isin(p + f * burun, duz_y)
	var h := _isin(p - f * topuk, duz_y)
	# G34b: burun/topuk yüksekliği ortadaki zeminin EĞİMİNE göre beklenenden farklıysa basamak kenarıdır. Yokuşta (15°)
	# burun 14 cm önde 3,8 cm yüksek: eski ölçü (düz farka göre) yokuşu basamak sayıyor, tabanı düz bırakıp ayağı
	# kaydırıyordu (inceleme: "yokuşta işaretler tabanın altında/gerisinde, ayak havada")
	var mn: Vector3 = m[1]
	var e_t := _egim_y(mn, f * burun)
	var e_h := _egim_y(mn, -f * topuk)
	var on: bool = t[2] and float(t[0]) - (my + e_t) > BASAMAK
	var arka: bool = h[2] and float(h[0]) - (my + e_h) > BASAMAK
	# G34c: burun ya da topuk AŞAĞI bir basamağın üstünde boşta (taban basamaktan taşıyor): G34b bunu "kenarın üstünde"
	# sayıp tabanı düz bırakıyordu, burun basamağın ön kenarından havaya taşıyordu (merdiven şeridi #59, #62). Kesitle ayak
	# basamağın üstüne alınır
	# Yalnız bilek düz bir basamaktayken (eğik zeminde/rampada değil: 26o'da rampada kesit ayağı aşağı düzlüğe alıyordu)
	var tasar: bool = mn.y > 0.985 and ((t[2] and (my + e_t) - float(t[0]) > BASAMAK) or (h[2] and (my + e_h) - float(h[0]) > BASAMAK))
	if not on and not arka and not tasar:
		var n: Vector3 = mn
		if t[2] and h[2] and mn.y > 0.999:
			# Ortası düz ama burun ve topuk tutarlı bir eğimde (yokuşun başı/sonu): taban o eğime
			var d := (f * (burun + topuk))
			var dy := float(t[0]) - float(h[0])
			if absf(dy) <= BASAMAK * 1.5:
				var yan := Vector3.UP.cross(d).normalized()
				var n2 := (d + Vector3(0, dy, 0)).cross(yan).normalized()
				if n2.y < 0.0:
					n2 = -n2
				n = n2
		return [p, my, n]
	# G34b KENAR: ayak doğrultusunda 2 cm arayla zemin kesiti çıkarılır; bilek (taban ortası) kesitte öyle bir yere
	# konur ki altı düz bir basamak (bilek ±2 cm aynı basamak), burnu ve topuğu hiçbir yerde o basamaktan YÜKSEK bir
	# basamağın içine girmez (taşan topuk/burun aşağı basamağın üstünde serbest kalabilir: merdiven çıkarken topuk
	# boşlukta, inerken burun). Ayağın boyu modelin ağından (kadro modellerinde bilek–burun 24–26 cm, basamaklar çoğu 30–35
	# cm: G34'te sabit 14 cm'lik burun ışını kenarı kaçırıyor, bilek alt basamakta kalıp taban basamak kenarında asılı
	# duruyordu). En az kayan yer seçilir; bulunamazsa ayak yüksek basamağa, tabanı kenara dayalı.
	return _kesit_yer(p, duz_y, f, burun, topuk, my, maxf(my, float(t[0]) if on else float(h[0])), s)


const KESIT_AD := 0.02
const KESIT_EN := 0.22

func _kesit_yer(p: Vector3, duz_y: float, f: Vector3, burun: float, topuk: float, my: float, yedek_y: float, s := -1) -> Array:
	var t0 := Time.get_ticks_usec() if prof else 0
	var r := _kesit_yer_ic(p, duz_y, f, burun, topuk, my, yedek_y, s)
	if prof:
		_pr_ekle("kesit", Time.get_ticks_usec() - t0)
	return r


func _kesit_yer_ic(p: Vector3, duz_y: float, f: Vector3, burun: float, topuk: float, my: float, yedek_y: float, s := -1) -> Array:
	# G34c: kaba kesit (4 cm) + basamak kenarlarının ikiye bölmeyle inceltilmesi (0,5 cm) + çözümsel yerleştirme. G34b'nin
	# 2 cm'lik kesiti (41 ışın) hem pahalıydı hem kenarı 2 cm hatayla buluyordu (burun basamaktan taşıyordu)
	var fn := f / maxf(_ks, 0.001)      # birim doğrultu (f = _fwd × ölçek)
	var ad := KESIT_AD * 2.0 * _ks
	var x0 := -(topuk + KESIT_EN * _ks)
	var n := int(ceil((burun + topuk + 2.0 * KESIT_EN * _ks) / ad)) + 1
	var ys := PackedFloat32Array()
	ys.resize(n)
	for i in n:
		var r := _isin(p + fn * (x0 + i * ad), duz_y)
		ys[i] = float(r[0]) if r[2] else -INF
	# Düzlükler (ardışık örnekler arası fark ≤ BASAMAK): [y, a, b, A, B]
	var bas_i := 0
	var kenar := {}      # örnek aralığı → inceltilmiş kenar konumu
	var duz: Array = []
	for i in range(1, n + 1):
		if i < n and ys[i] != -INF and ys[i - 1] != -INF and absf(ys[i] - ys[i - 1]) <= BASAMAK:
			continue
		var i0 := bas_i
		var i1 := i - 1
		bas_i = i
		if ys[i0] == -INF:
			continue
		var y: float = ys[(i0 + i1) / 2]
		# Düzlüğün kenarları (a arkada, b önde) ve iki yandaki YÜKSEK zeminin başlangıcı (A, B): taban o yükseğin içine girmez
		var a := x0 + i0 * ad - ad * 0.5 if i0 == 0 else _kenar(kenar, i0 - 1, p, fn, x0, ad, duz_y, ys)
		var b := x0 + i1 * ad + ad * 0.5 if i1 == n - 1 else _kenar(kenar, i1, p, fn, x0, ad, duz_y, ys)
		var A := -INF
		for j in range(i0 - 1, -1, -1):
			if ys[j] > y + BASAMAK:
				A = _kenar(kenar, j, p, fn, x0, ad, duz_y, ys)
				break
		var B := INF
		for j in range(i1 + 1, n):
			if ys[j] > y + BASAMAK:
				B = _kenar(kenar, j - 1, p, fn, x0, ad, duz_y, ys)
				break
		duz.append([y, a, b, A, B])
	# G34c DIŞA AÇIK BASIŞ: basamak ayaktan kısaysa (asker çizmesi 38–40 cm, basamak 34 cm: çıkarken topuk 7 cm boşta) ayak
	# dışa döndürülerek (en çok ~20°) basamağa sığdırılır; dönüş yalnız yanı bilinen (iniş/adım) ayakta
	var en := [INF, 0.0, yedek_y, 0.0]
	for aci: float in ([0.0, 0.2, 0.35, 0.45] if s >= 0 else [0.0]):
		var k := cos(aci)
		# Ağdan ölçülen boy kemiğe ağırlıklı köşelerden: burun ucu ve topuk kıvrımı 1'er cm pay
		var r := _duzluk_sec(duz, burun * k + 0.01 * _ks, topuk * k + 0.01 * _ks, my)
		if float(r[0]) < float(en[0]) - 0.005 * _ks:
			en = [r[0], r[1], r[2], aci]
		if float(r[3]) <= 0.02 * _ks:
			break
	if float(en[0]) == INF:
		return [p, yedek_y, Vector3.UP, 0.0]
	var yaw := float(en[3]) * (1.0 if s == sol_s else -1.0)
	return [p + fn * float(en[1]), en[2], Vector3.UP, yaw]


## Düzlüklerden (kesit) bileğin en iyi yeri: [puan (boşta kalan boy + kayma/2), bileğin kesitteki yeri, basamak y]
func _duzluk_sec(duz: Array, burun: float, topuk: float, my: float) -> Array:
	var en_iyi := INF
	var en_c := 0.0
	var en_y := 0.0
	var en_bos := INF
	for d: Array in duz:
		var y: float = d[0]
		var a: float = d[1]
		var b: float = d[2]
		var A: float = d[3]
		var B: float = d[4]
		# Bilek düzlüğün üstünde (1 cm içeride), taban yüksek zeminin dışında (topukta 2 cm, burunda 0,5 cm pay: ağdan ölçülen
		# boy ayak kemiğine > 0,5 ağırlıklı köşelerden; çizmenin topuğu baldıra derili, ölçüden uzun: askerin topuğu inişte
		# üst basamağın yan yüzüne giriyordu)
		var lo := maxf(a + 0.01 * _ks, A + topuk + 0.01 * _ks)
		var hi := minf(b - 0.01 * _ks, B - burun - 0.005 * _ks)
		if lo > hi:
			continue
		# Tabanın boşta kalan boyu en az: basamak ayaktan uzunsa taban tümüyle içeride, kısaysa topuk içeride burun taşar
		# (inerken; çıkarken burun yüksek basamağa dayalı, topuk taşar)
		var c: float
		if b - a >= burun + topuk and maxf(lo, a + topuk) <= minf(hi, b - burun):
			c = clampf(0.0, maxf(lo, a + topuk), minf(hi, b - burun))
		else:
			c = clampf(a + topuk, lo, hi)
		var bos := maxf(0.0, a - (c - topuk)) + maxf(0.0, (c + burun) - b)
		# G34c: bileğin altındaki düzlükten uzak basamak cezalı (26o: rampada iniş yeri 40 cm aşağıdaki düzlüğe kayıyor,
		# ayak görünen zeminin içine giriyordu); 30 cm'den uzak düzlük aday değil
		if absf(y - my) > 0.3 * _ks:
			continue
		var puan := bos + absf(c) * 0.5 + absf(y - my) * 0.3
		if puan < en_iyi:
			en_iyi = puan
			en_c = c
			en_y = y
			en_bos = bos
	return [en_iyi, en_c, en_y, en_bos]


## Kesitte i ile i+1 örnekleri arasındaki basamak kenarı (ikiye bölme, 3 adım: 0,5 cm)
func _kenar(kenar: Dictionary, i: int, p: Vector3, fn: Vector3, x0: float, ad: float, duz_y: float, ys: PackedFloat32Array) -> float:
	if kenar.has(i):
		return kenar[i]
	var l := x0 + i * ad
	var r := l + ad
	var yl: float = ys[i]
	for k in 3:
		var m := (l + r) * 0.5
		var h := _isin(p + fn * m, duz_y)
		if h[2] and absf(float(h[0]) - yl) <= BASAMAK:
			l = m
		else:
			r = m
	kenar[i] = (l + r) * 0.5
	return kenar[i]


## G34c: p (s ayağının hedefi) öbür ayağın (o) kendi yanında, gövdenin yanal ekseninde en az CAPRAZ_EN uzakta; değilse
## yanal yönde itilir
const CAPRAZ_EN := 0.10
## G43: itme 60 cm sınırında birden açılıyordu: keskin köşede (150°) yaklaşan ayak basarken tek karede 22 cm yana sıçrıyordu.
## Artık 60 cm'den 42 cm'ye yumuşak açılır. GDERI_YURUDON0=1: eskisi
static var _yurudon43 := not OS.has_environment("GDERI_YURUDON0")

func _yanda_tut(s: int, p: Vector3, o: Vector3) -> Vector3:
	var sol := Vector3.UP.cross(_fwd).normalized()
	var isaret := 1.0 if s == sol_s else -1.0
	var lat := Vector3(p.x - o.x, 0.0, p.z - o.z).dot(sol) * isaret
	# Yalnız öbür ayağın yakınında (yatayda 60 cm) ve en çok 20 cm itilir (26'da uzak kalmış öbür ayağa göre 1 m itilen
	# taşıyıcının ayağı yerde sürükleniyordu)
	if lat < CAPRAZ_EN * _ks and _xz(p, o) < 0.6 * _ks:
		p += sol * isaret * minf(CAPRAZ_EN * _ks - lat, 0.2 * _ks) * (1.0 - smoothstep(0.42 * _ks, 0.6 * _ks, _xz(p, o)) if _yurudon43 else 1.0)
	return p


func _yawq(s: int) -> Quaternion:
	return Quaternion(Vector3.UP, float(yaw_ek[s])) if absf(float(yaw_ek[s])) > 0.001 else Quaternion.IDENTITY


## Önbellekli tek ışın (salınım, dururken tazeleme)
func _zemin_tek(s: int, p: Vector3, duz_y: float, dt: float, esik: float, yas: float) -> Array:
	_zc_t[s] -= dt
	var cp: Vector3 = _zc_p[s]
	if cp.x != INF and _zc_t[s] > 0.0 and Vector2(cp.x - p.x, cp.z - p.z).length() < esik and not (_zc[s] as Array).is_empty():
		return _zc[s]
	_zc_p[s] = p
	_zc_t[s] = yas
	_zc[s] = _isin(p, duz_y)
	return _zc[s]


## Eğimli düzlemde (normal n) yatay d ötedeki noktanın yükseklik farkı
static func _egim_y(n: Vector3, d: Vector3) -> float:
	if n.y < 0.5:
		return 0.0
	return -(n.x * d.x + n.z * d.z) / n.y


static func _egim(n: Vector3) -> Quaternion:
	if n.y > 0.9999:
		return Quaternion.IDENTITY
	var q := Quaternion(Vector3.UP, n.normalized())
	var a := q.get_angle()
	if a > EGIM_EN:
		q = Quaternion.IDENTITY.slerp(q, EGIM_EN / a)
	return q


static func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Kare başı: animasyonun bacak verisinden bu karenin bilek hedeflerini ve leğenin inişini kurar.
##   ev: animasyonun bilek noktası (dünya; adım boyu/doğrultusu eşlenmiş), ev_q: ayak kemiğinin dünya dönüşü,
##   kalk: ayağın animasyonda en alçak noktasından yüksekliği (model birimi), duz_w: modelin taban düzlemi (dünya y),
##   kalca: uyluk başları (dünya), erim: bacak boyu (dünya m). Dönüş: leğenin inişi (dünya m; model bu kadar kaydırılır).
func hazirla(dt: float, yuru: bool, ev: Array, ev_q: Array, kalk: Array, duz_w: float, kalca: Array, erim: float,
		isin_acik: bool, uzak := 0.0) -> float:
	var t0 := Time.get_ticks_usec() if prof else 0
	ucuz = uzak > UCUZ_D or int(g._seyrek) > 1
	uzak_son = uzak
	orta = uzak > YAKIN_D
	var r := _hazirla_ic(dt, yuru, ev, ev_q, kalk, duz_w, kalca, erim, isin_acik)
	if prof:
		_pr_ekle("hazirla", Time.get_ticks_usec() - t0)
	return r


func _hazirla_ic(dt: float, yuru: bool, ev: Array, ev_q: Array, kalk: Array, duz_w: float, kalca: Array, erim: float,
		isin_acik: bool) -> float:
	var tp0 := Time.get_ticks_usec() if prof else 0
	var kisi: Node3D = g.kisi
	dt = minf(dt, 0.25)     # takılma karesinde (yükleme, 0,3–0,4 sn) adım bir karede bitip yeniden başlamasın
	var par := kisi.get_parent() as Node3D
	_pt = par.global_transform if par else Transform3D.IDENTITY
	_pi = _pt.affine_inverse()
	_pq = Quaternion(_pt.basis.orthonormalized())
	_sc = g._dunya_olcek()
	_ks = _sc / maxf(float(g.olcek), 0.01)
	if not _boy_ok:
		_boy_ok = true
		var o := ayak_olcu(g.skel, String(g.ad))
		if o.size() == 3:
			_burun = clampf(float(o[0]) * float(g.olcek), 0.08, 0.3)
			_topuk = clampf(float(o[1]) * float(g.olcek), 0.03, 0.14)
	_root = g.govde_kok()      # G37: görünen gövdenin yeri (gövde eylemsizliği; bayrak kapalıyken kök)
	# Sandalyenin üstünde duran (14 Napolyon): dar oturağın kenar kuralı iki ayağı ortaya toplayıp bacakları çaprazlıyordu
	isin = isin_acik and not String(g.rig.activity) in DUZ_TABAN
	var bb: Basis = g.rig.body.global_basis
	_fwd = _pi.basis * bb.z
	_fwd.y = 0.0
	_fwd = _fwd.normalized() if _fwd.length() > 0.001 else Vector3.BACK
	var par_id := par.get_instance_id() if par else 0
	if _lp.x == INF or _root.distance_to(_lp) > 1.0 or par_id != _par_id or absf(_root.y - _lp.y) > DIK_SICRA * _ks:
		# Işınlanma ya da G34b: kişi başka bir düğüme taşındı (kilitli yerler eski ebeveynin uzayındaydı: ayak bir
		# karede metrelerce sıçrıyordu, 26'da yük taşıyan kafile)
		sifirla()
		_par_id = par_id
	elif dt > 0.0:
		var v := (_root - _lp) / dt
		v.y = 0.0
		vel = v if g._eylem37 else vel.lerp(v, clampf(dt * 10.0, 0.0, 1.0))
	_lp = _root
	# İş başında dönüş, kökün dönüşüdür: süpürürken, karıştırırken gövdenin sağa sola burulması yerinde dönüş sayılıyor, gövde her
	# savuruşta "son basan ayağın" üstüne 11 cm kayıp geri geliyordu
	var isb: bool = _isbek44 and g.is_basinda()
	var yf := _fwd
	if isb:
		yf = _pi.basis * (g.kisi as Node3D).global_basis.z
	if isb != _isb_son:
		_isb_son = isb
		_yaw = INF
	var yaw := atan2(yf.x, yf.z)
	if _yaw != INF and dt > 0.0:
		yaw_hiz = lerpf(yaw_hiz, wrapf(yaw - _yaw, -PI, PI) / dt, clampf(dt * 10.0, 0.0, 1.0))
	_yaw = yaw
	# Taban düzlemi kişinin durduğu noktada ölçülür: dünya başlangıcında (0, y, 0) ölçülünce yalpalayan kayıkta 1°'lik yatıklık
	# 150 m ötede 2–3 m'lik hata oluyordu, ayaklar başın hizasına kalkıyordu (19o'da kıçtaki reis)
	var kok_w := _pt * _root
	var duz_y := (_pi * Vector3(kok_w.x, duz_w, kok_w.z)).y if _pt.basis.y.normalized().y > 0.99 else _root.y
	# G34c IŞINSIZ KİŞİNİN ZEMİNİ: ışın hakkı olmayan (en yakın ISIN_EN kişinin dışında kalan) kişide ayaklar modelin taban
	# düzlemindeydi; 26'da hendek dolgusu yükselirken duran askerlerin ayakları 10–30 cm toprağın içinde kalıyordu. Kökün
	# altındaki görünen zemin 0,5 sn'de bir tek ışınla (çok uzak kişide değil); 40 cm'den yakınsa taban düzlemi o
	if not isin_acik and uzak_son < ISIN_LOD + 15.0:
		_kz_t -= dt
		if _kz_t <= 0.0:
			_kz_t = 0.5 + randf() * 0.1
			var w0 := _pt * _root
			var h0 := Unclip_.floor_hit(g.kisi, w0, ISIN_UST, ISIN_ALT, true)
			_kz_y = (_pi * Vector3(w0.x, float(h0[0]), w0.z)).y if not h0.is_empty() else NAN
		if not is_nan(_kz_y) and absf(_kz_y - duz_y) < 0.4 * _ks:
			duz_y = _kz_y
	else:
		_kz_t = 0.0
	var H: Array = [_pi * (ev[0] as Vector3), _pi * (ev[1] as Vector3)]
	var HQ: Array = [_pq.inverse() * (ev_q[0] as Quaternion), _pq.inverse() * (ev_q[1] as Quaternion)]
	# G34c: hangi ayak kişinin solu (zincirin "l"/"r" yanı modelde aynalı olabilir): uyluk başlarından
	var yd := (_pi.basis * ((kalca[0] as Vector3) - (kalca[1] as Vector3))).dot(Vector3.UP.cross(_fwd).normalized())
	if absf(yd) > 0.03 * _ks:
		sol_s = 0 if yd > 0.0 else 1
	# Önde basamak var mı (yarım saniyede bir, ışın açıkken)
	_mr_t -= dt
	if _mr_t <= 0.0:
		_mr_t = 0.25
		var mr_h := 0.0
		if isin and vel.length() > 0.2 * _ks:
			var vd := vel.normalized()
			var a0 := _isin(_root, _root.y)
			var a1 := _isin(_root + vd * 0.35 * _ks, _root.y)
			if a0[2] and a1[2] and absf(float(a1[0]) - float(a0[0])) > BASAMAK and not _yokus_mu(a0, a1, vd * 0.35 * _ks):
				mr_h = 1.0
		_mr_h = mr_h
	merdiven = move_toward(merdiven, _mr_h, dt * 4.0)
	if _mr_log and merdiven >= 0.99 and not _mr_yazildi:
		# G34c tanı (GAYAK_MERDIVEN=1): oyunda basamak çıkan/inen kişiyi bulmak için (görsel kapının oyun içi merdiveni)
		_mr_yazildi = true
		var kam := (g.kisi as Node3D).get_viewport().get_camera_3d()
		print("GAYAK_MERDIVEN %s %s at=%s kam=%.1f t=%d" % [g.ad, (g.kisi as Node).get_tree().current_scene.scene_file_path.get_file(),
			(g.kisi as Node3D).global_position.snapped(Vector3.ONE * 0.1), kam.global_position.distance_to((g.kisi as Node3D).global_position) if kam else -1.0, Time.get_ticks_msec()])
	_ag_denetle(dt)
	var yeni := 2 if yuru else 1
	# G34c AÇILIŞ: modelin ilk karelerinde animasyon bağ pozundan boşta pozuna karışarak geliyor (Nihat2'de sol bilek ilk
	# karede kalçanın 40 cm yanında, 8 karede evine iniyor). G34b ayakları ilk karenin evine kilitliyor, o yer "bastığı yer
	# evi" sayılıp adım 1 sn erteleniyordu: her sahnenin açılışında duran kişi bir bacağı yana açık, geniş duruyordu. Kilit
	# başlamadan (kip 0) evler karede 1 cm'den çok kıpırdıyorsa (kök dururken) ayak animasyonda kalır (en çok 1 sn)
	yas += dt
	var oynuyor := false
	if kip == 0 and _h_son.size() == 2 and yas < 1.0 and dt > 0.0 and _xz(_root, _lp_acilis) < 0.01 * _ks:
		for s in 2:
			# Karışımda bilek 1–3 m/sn gidiyor; boşta animasyonun kendi kıpırtısı < 0,1 m/sn (8 kare/sn'de karede 1 cm'yi
			# aşıyordu: kip 0'da kalan ayak boşta 4–6 cm kayıyordu)
			if (H[s] as Vector3).distance_to(_h_son[s]) / dt > 0.3 * _ks:
				oynuyor = true
	_lp_acilis = _root
	_h_son = [H[0], H[1]]
	if _ilk or oynuyor:
		_ilk = false
		_acilis_t += dt
		baslangic = []
		for s in 2:
			var hh: Vector3 = H[s]
			# Kıpırdayan ayak yere değmez (YUKSEL; denetimde açılışta 25–48 cm "kayma" sayılıyordu)
			if son[s] != Vector3.INF and _xz(hh, son[s]) > 0.005 * _ks:
				hh.y = maxf(hh.y, duz_y + tbs[s] + YUKSEL * _ks)
			hedef[s] = hh
			hedef_q[s] = HQ[s]
			zg[s] = duz_y
			son[s] = hh
		pel = 0.0
		return 0.0
	if kip == 0 and baslangic.size() == 2:
		var hv := [false, false]
		if g._bacakgec37 and not yuru and baslangic_q.size() == 2:
			# G37: havadaki ayak (yerden 4 cm'den yukarıda, evinden 0,9 m'den yakın) olduğu yerden adımla iner; ikisi de havadaysa alçaktaki basar
			for s in 2:
				var b0 := _pi * (baslangic[s] as Vector3)
				hv[s] = b0.y - (H[s] as Vector3).y > 0.04 * _ks and b0.distance_to(H[s]) < 0.9 * _ks
			if hv[0] and hv[1]:
				hv[0 if (baslangic[0] as Vector3).y < (baslangic[1] as Vector3).y else 1] = false
		for s in 2:
			var b := _pi * (baslangic[s] as Vector3)
			if hv[s]:
				son[s] = b
				son_q[s] = _pq.inverse() * (baslangic_q[s] as Quaternion)
				_adim_baslat(s, b, son_q[s], H[s], HQ[s], duz_y, Vector3.ZERO)
				continue
			if _xz(b, H[s]) < BASLANGIC_D * _ks:
				var tz := _taban_zemin(b, duz_y, s)
				p_bas[s] = Vector3(b.x, float(tz[1]) + tbs[s], b.z)
				n_bas[s] = tz[2]
				q_bas[s] = _duzle(s, _egim(tz[2]) * (HQ[s] as Quaternion), tz[2])
				bas[s] = true
				son[s] = p_bas[s]
				son_q[s] = q_bas[s]
		baslangic = []
	var tf: Array = topuk_f
	topuk_f = [0.0, 0.0]
	_tf_son = tf
	_kc = _pi * (((kalca[0] as Vector3) + (kalca[1] as Vector3)) * 0.5)
	_dur_t += dt
	# G37 SON ADIM: kök durdu, gövde kalan yolu kapatıyor (GDeri.ey_kalan): adımlar varılacak yerdeki eve
	kalan = g.ey_kalan() if yeni == 1 else Vector3.ZERO
	if kalan != Vector3.ZERO:
		H = [(H[0] as Vector3) + kalan, (H[1] as Vector3) + kalan]
	if yeni != kip:
		if yeni == 1 and kip == 2:
			_dur_t = 0.0
			if _durtop:
				_ara = 0.0      # f43: önceki duruştan kalan bekleme (_ara 0,25: kip 2'de sayılmıyor) ilk toplanma adımını 0,1–0,25 sn erteliyordu
		tol = [1.0, 1.0]
		_gecis(yeni, H, HQ, duz_y)
	var tp1 := Time.get_ticks_usec() if prof else 0
	if kip == 2:
		_yuru(dt, H, HQ, kalk, duz_y)
		sal_o = [float(sal_u[0]), float(sal_u[1])]
		_iki_havada(duz_y)
	else:
		_dur(dt, H, HQ, duz_y, kalca, erim, kalk)
	var tp2 := Time.get_ticks_usec() if prof else 0
	if prof:
		_pr_ekle("h_bas", tp1 - tp0)
		_pr_ekle("h_kip%d" % kip, tp2 - tp1)
	# G34b YERDEKİ AYAK KAYMAZ: bu karede yatayda kıpırdayan (> 1 cm ve > 25 cm/sn) ayak yere değmez, en az YUKSEL kalkar. Salınımın
	# yere yakın uçları, bırakılan farkın sönüşü ve kip geçişi, düşük kare hızında (31o: 5–6 kare/sn) animasyonun bir karede
	# ilerlediği ev: ayak tabanı yerde sürünüyordu
	for s in 2:
		if son[s] == Vector3.INF:
			continue
		if kip == 2 and bas[s] and int(piv_n[s]) >= 2:
			continue      # G34d: dayanak çevresinde yuvarlanan basılı ayak (bilek yatayda gider, taban yerinde)
		var hs: Vector3 = hedef[s]
		var zemin: float = float(zg[s]) + tbs[s]
		var dd := _xz(hs, son[s])
		if dd > 0.01 * _ks and dd > 0.25 * _ks * dt and hs.y - zemin < YUKSEL * _ks:
			hs.y = zemin + YUKSEL * _ks
			hedef[s] = hs
	# G34c DURUŞTA ERİM: boşta animasyonda bir bacağın bileği öbürünün en alçak yerinden 3–4 cm yukarıda (Nihat2: ağırlık
	# bacağı düz, gevşek bacak bükük): G34b ikisini de yere bastırınca düz bacak yetişemiyor, leğen 4–8 cm iniyor, iki diz
	# kırılıyordu (sağ diz 34° → 53°). Duran (kilitli) ayak yetişemediği kadar, en çok temas payı (2,5 cm) yükselir; kalanı
	# leğen
	if durus and kip == 1:
		return _durus_pel(dt, kalca)
	if rol != 0.0:
		rol = move_toward(rol * exp(-dt / 0.12), 0.0, dt * 0.02)
	var er: Array = [boy[0] * YURU_ERIM, boy[1] * YURU_ERIM] if _erim37 else [erim, erim]
	if kip == 1 and bas[0] and bas[1] and adim[0] < 0.0 and adim[1] < 0.0:
		var ek_y := [0.0, 0.0]
		for s in 2:
			if not bas[s] or adim[s] >= 0.0:
				continue
			var T := _pt * (hedef[s] as Vector3)
			var K: Vector3 = kalca[s]
			var hd := _xz(T, K)
			if hd < er[s]:
				ek_y[s] = clampf(K.y - sqrt(er[s] * er[s] - hd * hd) - T.y, 0.0, 0.025 * _ks)
		# İki ayak birden kalkmaz: ortak kısım leğene kalır
		var ort: float = minf(ek_y[0], ek_y[1]) if bas[0] and bas[1] and adim[0] < 0.0 and adim[1] < 0.0 else 0.0
		for s in 2:
			if float(ek_y[s]) - ort > 0.0:
				var hh: Vector3 = hedef[s]
				hh.y += float(ek_y[s]) - ort
				hedef[s] = hh
	# Leğen: alçak ayağın zeminine (ama ayak hedefi bacağın erimini aşmasın)
	var gmin: float = minf(zg[0], zg[1])
	if _egimtaban43 and kip == 2 and merdiven <= 0.0:
		# Yokuşta leğen iki ayağın alçağına değil kalçanın altındaki yüzeye göre: arkada salınan ayağın zemini 8 cm aşağıdayken
		# basan diz 47-57 derece bükük (çömelik) çıkılıyordu
		var ko := _pi * (((kalca[0] as Vector3) + (kalca[1] as Vector3)) * 0.5)
		gmin = minf(float(zg[0]) + _egim_y(n_bas[0] if bas[0] else zn[0], ko - (hedef[0] as Vector3)),
				float(zg[1]) + _egim_y(n_bas[1] if bas[1] else zn[1], ko - (hedef[1] as Vector3)))
	var hedef_pel := (_pt * Vector3(_root.x, gmin, _root.z)).y - duz_w
	if _erim37 and kip == 2:
		# Basan ayak kalçanın altından geçerken dizi YURU_DIZ'e getiren pay (yavaş ortalama: klibin kendi yaylanması kalır)
		for s in 2:
			var T0 := _pt * (hedef[s] as Vector3)
			var hd0 := _xz(T0, kalca[s])
			if bas[s] and not bas[1 - s] and hd0 < 0.1 * _ks:
				var kos := _kosuyor()
				var r0: float = float(boy[s]) * cos((KOS_DIZ if kos else YURU_DIZ) * 0.5)
				var ger := T0.y + sqrt(r0 * r0 - hd0 * hd0) - (kalca[s] as Vector3).y - hedef_pel
				yuru_pay = lerpf(yuru_pay, clampf(ger, 0.0, (KOS_PAY_EN if kos else YURU_PAY_EN) * _ks), 1.0 - exp(-dt / (0.08 if kos else 0.35)))
		hedef_pel += yuru_pay * clampf(vel.length() / (0.6 * _ks), 0.0, 1.0)
	for s in 2:
		if _pel_adim and float(adim[s]) >= 0.0 and float(adim[s]) < 0.5:
			continue      # W19Y4: kalkan (adımın ilk yarısı) ayak için leğen inmez: ayak erime çekilip yerden kalkar (aşağıda)
		var T := _pt * (hedef[s] as Vector3)
		var K: Vector3 = kalca[s]
		var hd := _xz(T, K)
		if _pel_adim and ((kip == 1 and bas[s]) or (_fxb and not bas[s])):
			# W19Y4: duran kişide kilitli ayağın YATAY uzaklığından gelen iniş PEL_YATAY'la sınırlı (koşudan duruşta gövde
			# geride kalan ayaktan uzaklaşınca leğen erim sınırında 20-40 cm iniş/çıkış arasında karede salınıyordu); kalanı
			# ayak erime çekilir (aşağıda), sıradaki adımla yetişir. Zemin farkından gelen iniş (merdiven, eğim) sınırsız
			# W19 FX-B: basmayan (salınan/adımdaki) ayakta da (yürüyüş başında uzak hedefli salınan ayak leğeni 56 cm indiriyordu)
			var yatay: float = er[s] - sqrt(maxf(er[s] * er[s] - hd * hd, 0.0))
			var py := PEL_YATAY_SAL if _fxf and not bas[s] else PEL_YATAY      # W20 FX-F: havadaki ayak leğeni indirmez
			hedef_pel = minf(hedef_pel, T.y + er[s] - K.y - minf(yatay, py * _ks))
		elif hd < er[s]:
			var ip := T.y + sqrt(er[s] * er[s] - hd * hd) - K.y
			# W20 FX-F: iki ayak basılıyken de (koşu başında iki kilitli ayak gövdenin gerisinde: 3 Hikmet oyun içi iz sonra/s3
			# f=965 leğen -0,171, baş 1,42 -> 1,28 m) ve pay PEL_YATAY_SAL (yürüyüş başında tek dayanakta -0,069/-0,073/-0,080:
			# geride kalan ayak için gerçek yürüyüşte leğen inmez, topuk kalkar / ayak bırakılır). GDERI_FXF0=1: eskisi
			if _fxb and kip == 2 and bas[s] and (_fxf or not bas[1 - s]):
				# W19 FX-B TEK DAYANAK: öbür ayak havadayken (dayanaklı kilit KOP'la bırakılmaz) kilitli ayağın animasyon
				# evinden (H) geride kalışından gelen iniş PEL_YATAY'la sınırlı: evin kendi gereği (koşu/yürüyüş döngüsü) ve
				# zemin farkı sınırsız. 3 Hikmet yuru2 koşu başında geride kalan sol ayak leğeni 39 cm indiriyordu (diz yere
				# değecek kadar; iz oyun/s3iz2 f=488-490); kalanı ayak erime çekilir (aşağıda), basma dilimi bitince bırakılır
				var Th := _pt * Vector3((H[s] as Vector3).x, (hedef[s] as Vector3).y, (H[s] as Vector3).z)
				var hdh := _xz(Th, K)
				var ih := Th.y + sqrt(maxf(er[s] * er[s] - hdh * hdh, 0.0)) - K.y
				ip = maxf(ip, minf(ih, 0.0) - (PEL_YATAY_SAL if _fxf else PEL_YATAY) * _ks)
			hedef_pel = minf(hedef_pel, ip)


	dbg_pel = [(_pt * Vector3(_root.x, gmin, _root.z)).y - duz_w, hedef_pel, duz_w, _pt.origin.y + _root.y]
	hedef_pel = clampf(hedef_pel, PEL_ALT, PEL_UST)
	pel = lerpf(pel, hedef_pel, clampf(dt * (25.0 if hedef_pel < pel else 8.0), 0.0, 1.0))
	# Bacağın yetişemediği ayak (gövde bir karede ayağın erimini aştı: itilme, ani dönüş, düşük kare hızı; G34b: leğenin
	# inişi sınırda, 26'da rampada) IK'da kalçanın peşinden yerde sürüklenir: hedef, leğeni inmiş kalçanın eriminin içine ve
	# yerden YUKSEL yukarı alınır (sürüklenen ayak yere değmez)
	for s in 2:
		var T := _pt * (hedef[s] as Vector3)
		var K: Vector3 = (kalca[s] as Vector3) + Vector3(0.0, pel, 0.0)
		var uz := T - K
		if _erim37 and bas[s] and adim[s] < 0.0 and uz.length() > er[s] * 1.0005 and _topuk_uzat(s, K, er[s]):
			continue
		if bas[s] and uz.length() > er[s] * 1.0005 and _kosuyor():
			# G43: koşuda itişin sonunda bacak uzanamıyorsa (topuk da kalktı) ayak yerden kopar: erime çekilip 2 kare gövdeyle
			# birlikte yerde 7-10 cm sürükleniyordu. Fark salınımda söner
			bas[s] = false
			kopuk[s] = _inis43
			zs[s] = (p_bas[s] as Vector3).y - tbs[s]
			zs_h[s] = p_bas[s]
			var kp := _kilit_yeri(s)
			_birak(s, kp - Vector3((H[s] as Vector3).x, kp.y, (H[s] as Vector3).z))
		if uz.length() > er[s] * (1.0005 if _erim37 else 1.002) and uz.length() > 0.001:
			var yh: Vector3 = _pi * (K + uz.normalized() * float(er[s]) * (1.0 if _erim37 else 0.999))
			# Az eksik (< 4 cm: leğenin inişi bir karede yetişmedi) ayak yalnız erime çekilir; çok eksik ayak yerden de kalkar
			# G34d: salınan ayak (yürüyüşte) da: merdivenden inişe kalkışta erime çekilen salınan ayak topuğu basamakta 20 cm sürünüyordu
			if uz.length() - er[s] > 0.04 * _ks or (kip == 2 and not bas[s] and _dayanak_ok(s)):
				yh.y = maxf(yh.y, float(zg[s]) + tbs[s] + YUKSEL * _ks)
			hedef[s] = yh
	_kal_y = ((kalca[0] as Vector3).y + (kalca[1] as Vector3).y) * 0.5 + pel - (_pt * _root).y
	return pel


## G37 SABİT DURUŞ: leğenin yüksekliği ve yatıklığı iki dizin hedef açısından çözülür. Her bacak için uyluk başının çıkması
## gereken yükseklik (bilek hedefi + bacağın o dizle boyu); ikisinin farkı leğenin yatıklığına (en çok ROL_EN), kalanı alçak
## olana: taşıyan diz düz kalır, eğimde yukarıdaki ayağın dizi kırılır. Adımda (bir ayak havada) yalnız basan bacak taşır.
## Uyluk başlarının köke göre yüksekliği yumuşatılır (leğenin ötelemesi değil: klip ve katman geçişinde taban değişir)
func _durus_pel(dt: float, kalca: Array) -> float:
	var p := [0.0, 0.0]
	var K0: Vector3 = kalca[0]
	var K1: Vector3 = kalca[1]
	var D := maxf(_xz(K0, K1), 0.05 * _ks)
	for s in 2:
		var T := _pt * (hedef[s] as Vector3)
		var r: float = float(boy[s]) * cos(float(diz_h[s]) * 0.5)
		var hd := minf(_xz(T, kalca[s]), float(boy[s]) * DURUS_HD)
		# Yatay uzaklıktan gelen iniş en çok DURUS_INIS: kalanı topuk kalkarak karşılanır (_topuk_uzat)
		p[s] = T.y + r - minf(r - sqrt(r * r - hd * hd), DURUS_INIS * _ks) - (kalca[s] as Vector3).y
	var hv0: bool = float(adim[0]) >= 0.0
	var hv1: bool = float(adim[1]) >= 0.0
	var taban := (K0.y - K1.y) / D
	var a := rol
	if not hv0 and not hv1:
		a = clampf(taban + (float(p[0]) - float(p[1])) / D, rol0 - ROL_EN, rol0 + ROL_EN) - taban
	var ilk := is_nan(_kal_y)
	rol = a if ilk else lerpf(rol, a, 1.0 - exp(-dt / 0.15))
	var y0: float = float(p[0]) - rol * D * 0.5
	var y1: float = float(p[1]) + rol * D * 0.5
	var pt := minf(y0, y1)
	if hv0 != hv1:
		pt = y1 if hv0 else y0
	pt -= durus_inis
	var orta := (K0.y + K1.y) * 0.5
	var ky := (_pt * _root).y
	var hy := orta + pt - ky
	_kal_y = hy if ilk else lerpf(_kal_y, hy, 1.0 - exp(-dt * (16.0 if hy < _kal_y else 9.0)))
	pel = clampf(_kal_y + ky - orta, PEL_ALT, PEL_UST)
	dbg_pel = [pt, pel, rol, taban]
	# Yetişemeyen ayak erime çekilir (gövde bir karede uzaklaştı); çok eksikse yerden de kalkar (sürünmez)
	for s in 2:
		var K: Vector3 = (kalca[s] as Vector3) + Vector3(0.0, pel + rol * D * (0.5 if s == 0 else -0.5), 0.0)
		var uz := _pt * (hedef[s] as Vector3) - K
		var en := float(boy[s]) * DURUS_ERIM
		if uz.length() > en:
			if bas[s] and adim[s] < 0.0 and _topuk_uzat(s, K, en):
				continue
			var yh := _pi * (K + uz.normalized() * en)
			if uz.length() - en > 0.04 * _ks:
				yh.y = maxf(yh.y, float(zg[s]) + tbs[s] + YUKSEL * _ks)
			hedef[s] = yh
	return pel


const DURUS_ERIM := 0.9992
const DURUS_INIS := 0.022

## G37 YÜRÜYEN BACAĞIN ERİMİ: 0,985 boy = diz 20° (erim sınırındaki basan bacak hiç düzelmiyor, kalça onun için iniyordu; insanda
## basan diz topuk vuruşunda ve itişte 5°, ortada 8-20°). Bacak başına gerçek boyun YURU_ERIM'i (diz 8°), kalça klibinkinden
## YURU_DIK yüksek. GDERI_ERIM0=1: eskisi
static var _erim37 := not OS.has_environment("GDERI_ERIM0")
const YURU_ERIM := 0.9975
## G37 PARMAK BIRAKMA: klibin parmak ucu salınım başında yere yakın geçtiğinden kilit salınımın %37'sine dek sürüyordu (bilek
## 26 cm yukarıda, parmak yerde çakılı, sonra ayak ileri fırlıyordu). Döngü salınımdayken kilit en çok BIRAK_U'ya dek;
## bırakılan ayak salınım payıyla (yerden 3 cm) geçer. GDERI_BIRAK0=1: eskisi
static var _birak37 := not OS.has_environment("GDERI_BIRAK0")
const BIRAK_U := 0.08
## Salınan ayak salınımın son %14'üne dek yerden SAL_PAY yukarıda: klip ayağı ileri giderken (2-3 m/sn) yere 1-2 cm'ye indirip
## 4-6 kare yerde süzdürüyordu (31o cemaati, denetçi: ayak_kayma). GDERI_INIS0=1: eskisi (%72'den sonra iner)
static var _uzak37 := not OS.has_environment("GDERI_UZAKTABAN0")
static var _inis37 := not OS.has_environment("GDERI_INIS0")
const INIS_U := 0.86
const YURU_DIZ := 0.21      # yürürken basışın ortasında dizin hedef açısı (rad, 12°)
const YURU_PAY_EN := 0.05
## G43: koşu klibinde basan diz gövde üstünden geçerken 65-72° (çömelik koşu; insanda 40-45°): leğen o kadar yükselir
const KOS_DIZ := 0.75
const KOS_PAY_EN := 0.13
const TOPUK_EN := 0.95      # rad, topuk kalkışının açısı en çok

## G37 TOPUK KALKIŞI: basılı ayak bacağın eriminin gerisinde kaldıysa (yürüyüş başı, itiş) yerde sürüklenmez, leğen de inmez:
## tabanın yere değen ön noktası yerinde, topuk ayağın yan ekseninde bacak yetişene dek kalkar (insan da öyle iter). Yetişmiyorsa
## false (çağıran ayağı erime çeker)
func _topuk_uzat(s: int, K: Vector3, en: float) -> bool:
	if not _taban_ok(s):
		return false
	var q0: Quaternion = hedef_q[s]
	var h0: Vector3 = hedef[s]
	var Ky := _pi * K
	if Vector3(h0.x - Ky.x, 0.0, h0.z - Ky.z).dot(_fwd) > 0.0:
		return false      # öndeki ayak: topuğunun üstünde (parmak ucunda yükselmez)
	var vs0 := _taban_v(s, q0)
	var z0 := INF
	var ny: Vector3 = n_bas[s] if _egimtaban43 else Vector3.UP
	for v: Vector3 in vs0:
		z0 = minf(z0, h0.y + v.y - _egim_y(ny, v))      # bileğin altındaki zemin
	var y := _ayak_yon(s, q0)
	var yan := Vector3.UP.cross(Vector3(sin(y), 0.0, cos(y)))
	var az := 0.0
	var cok := TOPUK_EN
	var sonuc := []
	var n := vs0.size()
	for k in 7:
		var f := cok if k == 0 else (az + cok) * 0.5
		var q := Quaternion(yan, f) * q0
		var vs := _taban_v(s, q)
		var i := n - 1
		for j in range(n / 2, n):
			if (vs[j] as Vector3).y - _egim_y(ny, vs[j]) < (vs[i] as Vector3).y - _egim_y(ny, vs[i]):
				i = j
		var yer: Vector3 = h0 + (vs0[i] as Vector3)
		yer.y = z0 + _egim_y(ny, vs0[i])
		var a := yer - (vs[i] as Vector3)
		if (_pt * a).distance_to(K) <= en:
			sonuc = [a, q, f]
			cok = f
		elif k == 0:
			# Topuk en çok kalktığında da yetişmeyen ayak o eğimle bacağın ucuna çekilir; dümdüz tabana dönünce ayak tek karede 54°
			# savruluyordu (duran Fatih). Koşuda ayak kopar (çağıran). GDERI_ADIMGOR0=1: eskisi
			if _adimgor0 or _kosuyor():
				return false
			sonuc = [_pi * (K + (_pt * a - K).normalized() * en), q, f]
			break
		else:
			az = f
	hedef[s] = sonuc[0]
	hedef_q[s] = sonuc[1]
	topuk_f[s] = sonuc[2]
	return true


## G43 ADIMIN ORTASINDA KALKIŞ: dönüş adımındaki ayağın yüksekliği (7 cm) farka, salınımın zeminine ve paya ayrı ayrı ekleniyordu:
## yürüyüş başlayınca ayak bir karede 0'dan 15-20 cm'ye fırlıyordu (kör tur 2: 3 Hikmet, 10a yeniçeri "bacak sıçraması"). Yükseklik
## yalnız _kg_y'de. GDERI_KALKADIM0=1: eskisi
static var _kalkadim43 := not OS.has_environment("GDERI_KALKADIM0")

func _gecis(yeni: int, H: Array, HQ: Array, duz_y: float) -> void:
	for s in 2:
		if yeni == 2:
			# Önceki yürüyüşten kalan kilit yönü bayat: arada duruş adımıyla dönmüş ayak ilk karede eski yöne (27°) sıçrıyordu
			if not _adimgor0:
				yon_k[s] = NAN
				yon_e[s] = 0.0
			if _fxb and adim[s] >= ADIM_BITIR and son[s] != Vector3.INF:
				# W19 FX-B: inişteki adım olduğu yerde biter (yerdeki yüksekliği adımın hedefinden): ayak basar
				adim[s] = -1.0
				var pb := Vector3((son[s] as Vector3).x, (a_son[s] as Vector3).y, (son[s] as Vector3).z)
				p_bas[s] = pb
				q_bas[s] = son_q[s]
				piv[s] = -1
				piv_n[s] = 0
				bas[s] = true
				_birak(s, Vector3.ZERO)
				hedef[s] = pb
				zg[s] = pb.y - tbs[s]
			elif adim[s] >= 0.0:
				# Yordamsal adımın ortasında yürüyüş başladı: ayak salınımda, kalan fark havada söner
				adim[s] = -1.0
				bas[s] = false
				var fk: Vector3 = (son[s] as Vector3) - (H[s] as Vector3) if son[s] != Vector3.INF else Vector3.ZERO
				if _kalkadim43 and _kalkgec43 and yeni == 2:
					fk.y = 0.0
				_birak(s, fk)
				zs[s] = (son[s] as Vector3).y - tbs[s] if son[s] != Vector3.INF else NAN
				zs_h[s] = son[s]
				if _kalkadim43 and _kalkgec43 and yeni == 2 and not is_nan(float(zg[s])):
					zs[s] = zg[s]
		else:
			if bas[s]:
				if yeni == 1 and kip == 2 and _durtop and bas[1 - s] and adim[1 - s] < 0.0 and son[s] != Vector3.INF and _yuvarlanmis(s) \
						and not _agirlik_bekle(1 - s):
					# f43: topuğu kalkık (parmak üstünde itişteki) ayak duruşta adımla kalkıp duruş evine iner (bkz. _yuvarlanmis)
					_adim_baslat(s, son[s], son_q[s], _dur_evi(s, H[s]), HQ[s], duz_y, Vector3.ZERO)
					continue
				bekle[s] = yeni == 1 and kip == 2 and _agirlik_bekle(1 - s)
				if bekle[s] and _taban_ok(s):
					par_q[s] = g.skel.get_bone_pose_rotation(int((_off[s] as Array)[1]))
				q_bas[s] = son_q[s] if son[s] != Vector3.INF else HQ[s]
				if int(piv[s]) >= 0 and son[s] != Vector3.INF:
					# G34d: dayanakla yuvarlanmış ayak olduğu yerde kalır (bilek kilit yerine geri sıçramaz)
					p_bas[s] = Vector3((son[s] as Vector3).x, (p_bas[s] as Vector3).y, (son[s] as Vector3).z)
				piv[s] = -1
				piv_n[s] = 0
			elif son[s] != Vector3.INF:
				if not bas[1 - s] and adim[1 - s] < 0.0 and s == 0 and son[1] != Vector3.INF \
						and (son[1] as Vector3).y < (son[0] as Vector3).y:
					continue      # iki ayak da havadaydı: önce alçaktaki (sağ) basar, sol sonra adımla iner (aşağıda)
				if not bas[1 - s] and adim[1 - s] < 0.0:
					# G34b: iki ayak da havada (yürüyüşün uçuş anı, düşük kare hızı): alçaktaki ayak olduğu yere basar,
					# öbürü adımla iner (ikisi birden adım atınca 0,3 sn iki ayak da havada kalıyordu: 26 rampa)
					var tz := _taban_zemin(son[s], duz_y, s)
					var tp: Vector3 = tz[0]
					p_bas[s] = Vector3(tp.x, float(tz[1]) + tbs[s], tp.z)
					n_bas[s] = tz[2]
					yaw_ek[s] = float(tz[3])
					q_bas[s] = _yawq(s) * _egim(tz[2]) * (HQ[s] as Quaternion)
					bas[s] = true
					continue
				# Salınımdaki ayak (yürüyüş bitti): yeni yerine adımla iner (f43: duruş evine)
				_adim_baslat(s, son[s], son_q[s], _dur_evi(s, H[s]) if yeni == 1 else H[s], HQ[s], duz_y, _inis_payi(s, H[s]) if yeni == 1 else Vector3.ZERO)
				if yeni == 1:
					_inise_gec(s)
	if yeni == 2 and kip == 1 and _kalkgec43:
		_kg_u = 0.0
		for s in 2:
			_kg_q[s] = son_q[s] if son[s] != Vector3.INF else null
			_kg_p[s] = _parmak_son[s] if son[s] != Vector3.INF else null
			_kg_y[s] = clampf((son[s] as Vector3).y - float(zg[s]) - tbs[s], 0.0, 0.15 * _ks) if son[s] != Vector3.INF else 0.0
	if yeni == 1 and not bas[0] and adim[0] < 0.0 and son[0] != Vector3.INF:
		_adim_baslat(0, son[0], son_q[0], _dur_evi(0, H[0]), HQ[0], duz_y, _inis_payi(0, H[0]))
		_inise_gec(0)
	kip = yeni


## G44 DURUŞTA İNİŞ: yürüyüş, öndeki ayak inmek üzereyken biterse yeni bir adım başlıyordu: ayak yerden 6 cm'deyken yeniden 12
## cm'ye kalkıyor, 20 cm geri gelip 0,3 sn sonra basıyordu (Fatih'in "kaz adımı"; durduktan sonra fazladan ayak kalkışı).
## Salınımın sonundaki ayak yeniden kalkmaz: indiği yere, duruşta yerinde kalabileceği kadar önde (SON_TOL) basar ve kısa
## sürede iner. GDERI_DURIN0=1: eskisi
static var _durin44 := not OS.has_environment("GDERI_DURIN0")
const DURIN_U := Vector2(0.4, 0.75)      # salınımın bu ilerlemesinden sonra iniş sayılır (arası yumuşak)
const DURIN_T := 0.17

func _inis_orani(s: int) -> float:
	return smoothstep(DURIN_U.x, DURIN_U.y, float(sal_o[s])) if _durin44 and kip == 2 and merdiven <= 0.0 else 0.0


func _inis_payi(s: int, h: Vector3) -> Vector3:
	var k := _inis_orani(s)
	if k <= 0.0 or son[s] == Vector3.INF:
		return Vector3.ZERO
	return _fwd * clampf(((son[s] as Vector3) - _dur_evi(s, h)).dot(_fwd), 0.0, 0.9 * SON_TOL * ADIM_D * _ks) * k


func _inise_gec(s: int) -> void:
	var k := _inis_orani(s)
	if k <= 0.0 or adim[s] < 0.0:
		return
	a_h[s] = float(a_h[s]) * (1.0 - 0.9 * k)
	if _adt[s] == null:      # INERAYAK açıkken süre ve yay oradan (kalan yola ve yüksekliğe göre), iniş yeri buradan
		adim_t[s] = lerpf(ADIM_T, DURIN_T, k)
	tol[s] = SON_TOL


## f43: duruştan hemen sonra (DUR_EV_T) ayağın gideceği yer: h'nin uyluk başları ortasına göre ileri-geri farkı sıfırlanır (yanı
## kalır). Bayrak kapalıysa ya da geçişin dışında h
func _dur_evi(s: int, h: Vector3) -> Vector3:
	if durus:
		return h      # G37: duruş evi sabit (klibin geçiş pozundan değil)
	if not _durtop or _dur_t >= DUR_EV_T or _kc == Vector3.INF:
		return h
	var on := Vector3(h.x - _kc.x, 0.0, h.z - _kc.z).dot(_fwd)
	return h - _fwd * on


## f43 YUVARLANMIŞ AYAK DURUŞTA: yürüyüş biterken (kip 2 → 1) parmak üstüne yuvarlanmış (dayanak tabanın ön yarısında,
## topuk YUV_TOPUK'tan yukarıda) basılı ayak eskiden kilitte kalıyordu: dayanak sıfırlanıp bilek kilidi son hedefin yatayına
## (eski yükseklikle) konunca ilk boşta karesinde yeniden kurulan dayanak ve ayağın ilk kare düzleşmesi ya da hemen başlayan
## toplanma adımının kilit yerinden çıkışı parmak ucunu yerde 2,5–5 cm ileri itiyordu (taban kayması: merdiven fatih
## 10,2 cm, tasi nihat 3,0 cm; ayak itişte kalkmak üzereyken durulunca). Şimdi öbür ayak basılıysa bu ayak bulunduğu
## pozdan (son hedef ve dönüşü) adımla kalkar ve duruş evine iner (insan da itişteki ayağı öne getirip toplanır).
## GAYAK_DURTOP0=1: eskisi
const YUV_TOPUK := 0.03

func _yuvarlanmis(s: int) -> bool:
	var vs: Array = _vs_son[s]
	var p := int(piv[s])
	if p < 0 or p >= vs.size():
		return false
	return p >= vs.size() / 2 and (vs[0] as Vector3).y - (vs[p] as Vector3).y > YUV_TOPUK * _ks


## Kilit bırakıldı: kalan fark (ayağın animasyondaki yerine uzaklığı) EK_T'de kavisle söner (yerde sürünmez)
const EK_T := 0.26

func _birak(s: int, e: Vector3) -> void:
	piv[s] = -1
	piv_n[s] = 0
	yon_k[s] = NAN
	if e == Vector3.ZERO:
		# basış: salınımda kalan yön farkıyla başlar (sıçrama yok)
		yon_e[s] = yon_sal[s]
		yon_e0[s] = 0.0
	else:
		yon_e0[s] = yon_e[s]
		yon_e[s] = 0.0
	yon_u[s] = 0.0
	yon_sal[s] = yon_e0[s]
	topuk_k[s] = 0.0
	if e.length() > 0.9 * _ks:
		e = Vector3.ZERO      # bacak boyundan uzak fark (ışınlanma, sahne kesmesi): ayak yerine geçer
	ek[s] = e
	ek0[s] = e
	ek_u[s] = 0.0 if e.length() > 0.01 * _ks else 1.0


## G43 KALKIŞ GEÇİŞİ: duruştan yürüyüşe geçilen karede basılı ayağın topuğu klipteki yüksekliğine (3-7,5 cm), öbür ayak salınım
## payına (4-6 cm) tek karede çıkıyordu. Tabanın eğimi ve kalkışı duruştaki hâlinden klibinkine KG_T sn'de geçer.
## GDERI_KALKGEC0=1: eskisi
static var _kalkgec43 := not OS.has_environment("GDERI_KALKGEC0")
const KG_T := 0.18
var _kg_u := 1.0
var _kg_q: Array = [null, null]
var _kg_y: Array = [0.0, 0.0]
var _kg_p: Array = [null, null]
var _parmak_son: Array = [null, null]      # son çizilen karede parmak kemiğinin yerel dönüşü (duruşta)

## G43 İTİŞ EVRESİ: basma maskesi TOPUĞUN kalktığı anda bitiyor (bilek yükselince), kilit de ardından salınımın %8'inde
## bırakılıyordu: öbür ayak basarken bu ayak düz tabanla yerden kopuyor, iki ayak birden hiç yerde durmuyordu (çift destek
## bütün kadroda döngünün %0-8'i; insanda 0,5 m/sn'de %35, 1,3'te %22, 2'de %12). Yürüyüşte parmak ucu, öbür ayak basana ve
## hıza göre bir süre daha geçene dek yerde kalır (topuk klibin açısıyla yuvarlanarak kalkar); basılı tabanın klipteki yükselişi
## yok sayılır. Bırakılan ayağın PARMAK UCU durduğu yerden kalkar: önce yükselir (BRK_T), sonra klibin yoluna EK_T'de katılır; topuk
## bu sırada dönmeyi sürdürür (bilek sabitlenince ayak havada bir an asılı kalıp fırlıyordu; kilit farkı klibin hızına
## eklenince de parmak yerdeyken bir karede 2-6 cm sürünüyordu).
## Koşuda ve basamakta eskisi. GDERI_ITIS0=1: eskisi
static var _itis43 := not OS.has_environment("GDERI_ITIS0")
static var _titre43 := not OS.has_environment("GDERI_DONKADANS0")
const ITIS_BEKLE := 0.22      # öbür ayak daha basmadıysa salınımın en çok bu ilerlemesine dek
const ITIS_SON := 0.42
const ERKEN_U := 0.88
const BRK_T := 0.08
const BRK_QT := 0.2
## G44 SAVURMA: itişten bırakılan ayak kalan yolu hep EK_T'de (0,26 sn) ve yavaş başlayan bir eğriyle kapatıyordu: önce geride
## asılı kalıyor, sonra 0,15 sn'de 58 cm fırlıyordu (gövdeye göre 6 m/sn; itişten önce ve insanda 1,3 m/sn'lik yürüyüşte ~3).
## Yol artık kalan salınımın tamamına yayılır ve parmak yerden KESİLİNCE başlar (çizilen tabanın yüksekliğinden, SAVUR_Y): süreyle
## başlayınca daha yere değen parmak sürükleniyordu (dönüp yürüyen Nihat 9 cm/kare, biz_kadin2 düz yolda 4 cm). GDERI_SAVUR0=1: eskisi
static var _savur44 := not OS.has_environment("GDERI_SAVUR0")
const SAVUR_U := 0.95         # salınımın bu ilerlemesinde klibin yolunda
const SAVUR_Y := Vector2(0.012, 0.03)      # m: taban bu kadar yükselince fark sönmeye, çıkış noktası gövdenin hızına katılmaya başlar
const SAVUR_P := 2.5          # farkın sönüş üssü (önce hızlı: gövdeye göre en hızlı an klibin kendisine yakın kalır)
var sv_u := [0.0, 0.0]        # farkın sönüşü (0..1)
var sv_g := [0.0, 0.0]        # yerden kesilme payı (0..1, geri inmez)

func _savur_pay(s: int) -> float:
	if son[s] != Vector3.INF and not is_nan(float(zs[s])) and float(sv_g[s]) < 1.0:
		var dip := _dip_n(_taban_v(s, son_q[s]), zn[s])      # çizilen dönüşüyle (topuğu kalkık), yokuşta eğik yüzeyden
		var y := ((son[s] as Vector3).y + dip - _zs_yer(s, son[s])) / _ks if dip < INF else 0.0
		# Hiç yükselmeyen (sürtünen) ayak salınımın sonunda sıçramasın
		sv_g[s] = maxf(float(sv_g[s]), maxf(smoothstep(SAVUR_Y.x, SAVUR_Y.y, y), smoothstep(BRK_T, BRK_T * 2.0, float(brk_t[s]))))
	return sv_g[s]


var itis := [NAN, NAN]        # öbür ayak bastığı anda bu ayağın salınım ilerlemesi
var alt_e := [INF, INF]       # bu basışta tabanın klipteki en alçak hâli
var brk_t := [9.0, 9.0]       # kilit bırakılalı (sn)
var brk_p: Array = [null, null]      # itişten bırakılan parmak ucunun yeri (ebeveyn uzayı), taban noktası ve dönüş farkı
var brk_i := [0, 0]
var brk_q: Array = [null, null]

func _itiyor(s: int) -> bool:
	return _itis43 and merdiven <= 0.0 and String(g._anim) == "walk"

## Basma dilimi bitmiş basılı ayağın parmağı daha yerde mi
func _itis_surer(s: int) -> bool:
	var u: float = sal_u[s]
	if u < 0.0:
		return true
	if not bas[1 - s]:
		return u < ITIS_BEKLE
	if is_nan(float(itis[s])):
		itis[s] = u
	# Bir çift destek diliminin döngüye oranı (0,17 / 0,11 / 0,06: 0,5 / 1,3 / 2 m/sn) bölü salınımın oranı (0,53)
	return u < minf(ITIS_SON, float(itis[s]) + clampf(0.39 - 0.14 * vel.length() / _ks, 0.1, 0.33))


## Yerdeki parmağın üstünde topuk klibin serbest salınım açısına (70-80°) dek dikiliyor (yavaş yürüyüşte balerin ayağı): açı
## hıza göre ITIS_A'ya yumuşakça yaklaşır (insanda parmak kalkışında 45-60°). Bacak yetişmiyorsa _topuk_uzat gerektiği kadar kaldırır
const ITIS_A := Vector2(0.72, 1.05)      # 0,5 ve 1,5 m/sn'de

## Tabanın (d: parmak kökünden topuğa) bastığı yüzeye göre açısı (rad, topuk yukarı +)
func _taban_acisi(s: int, d: Vector3) -> float:
	var en := Vector2(d.x, d.z).length()
	var a := atan2(d.y, en)
	return a - atan2(_egim_y(n_bas[s], d), en) if _egimtaban43 else a


func _itis_egim(s: int, q: Quaternion) -> Quaternion:
	var vs := _taban_v(s, q)
	var d: Vector3 = (vs[0] as Vector3) - (vs[vs.size() / 2 + 1] as Vector3)
	var a := _taban_acisi(s, d)
	var en := lerpf(ITIS_A.x, ITIS_A.y, clampf(vel.length() / _ks - 0.5, 0.0, 1.0))
	var a0 := en * 0.55
	if a <= a0:
		return q
	var b := a0 + (en - a0) * (1.0 - exp(-(a - a0) / (en - a0)))
	var y := _ayak_yon(s, q)
	return Quaternion(Vector3.UP.cross(Vector3(sin(y), 0.0, cos(y))), b - a) * q


## G43 TOPUK KALÇA GEÇİNCE KALKAR: klibin evresi ile kökün yolu ayrılınca (yavaş kalkış, koşudan yürüyüşe iniş, dönüp yürüme) tek
## basan ayak kalça daha üstündeyken klibin itiş açısındaydı: kişi 0,6 sn parmak ucunda asılı kalıyordu (kör tur 2: 26 mızrakçı,
## 28o Urban, 10a yeniçeri). Topuğun açısı kalçanın bileği ne kadar geçtiğiyle sınırlı; düzenli yürüyüşte sınır klibin üstünde
## kalır. Bacak yetişmiyorsa _topuk_uzat yine kaldırır. GDERI_TOPUKGEC0=1: eskisi
static var _topukgec43 := not OS.has_environment("GDERI_TOPUKGEC0")
const TG_D0 := 0.17           # m
const TG_D1 := 0.38
const TG_A := Vector2(0.09, 1.15)      # rad


func _topuk_sinir(s: int, q: Quaternion) -> Quaternion:
	if not _topukgec43 or _kc == Vector3.INF:
		return q
	var vs := _taban_v(s, q)
	var d: Vector3 = (vs[0] as Vector3) - (vs[vs.size() / 2 + 1] as Vector3)
	var a := _taban_acisi(s, d)
	if a <= TG_A.x:
		return q
	var yn := Vector3(vel.x, 0.0, vel.z)
	yn = yn.normalized() if yn.length() > 0.15 * _ks else _fwd
	var gec := (_kc - (p_bas[s] as Vector3)).dot(yn) / _ks
	var en := lerpf(TG_A.x, TG_A.y, clampf((gec - TG_D0) / (TG_D1 - TG_D0), 0.0, 1.0))
	if a <= en:
		return q
	var y := _ayak_yon(s, q)
	return Quaternion(Vector3.UP.cross(Vector3(sin(y), 0.0, cos(y))), en - a) * q


func _itis_birak(s: int, kp: Vector3) -> void:
	brk_t[s] = 0.0
	sv_u[s] = 0.0
	sv_g[s] = 0.0
	brk_p[s] = null
	brk_q[s] = null
	if _itiyor(s) and _dayanak_ok(s) and Vector3(ek0[s]) != Vector3.ZERO:
		var vs := _taban_v(s, son_q[s])
		var i := vs.size() - 1
		for j in range(vs.size() / 2, vs.size()):
			if (vs[j] as Vector3).y < (vs[i] as Vector3).y:
				i = j
		brk_i[s] = i
		brk_p[s] = kp + (vs[i] as Vector3)
		ek_u[s] = 0.0


func _yuru(dt: float, H: Array, HQ: Array, kalk: Array, duz_y: float) -> void:
	var kgw := 0.0
	if _kg_u < 1.0:
		_kg_u = minf(1.0, _kg_u + dt / KG_T)
		kgw = 1.0 - smoothstep(0.0, 1.0, _kg_u)
		HQ = HQ.duplicate()
		for s in 2:
			if _kg_q[s] != null:
				HQ[s] = (HQ[s] as Quaternion).slerp(_kg_q[s], kgw)
			if _kg_p[s] != null and _taban_ok(s):
				# Parmak kemiği klipte 40° yukarı: taban düzken burun tek karede 6-7 cm kalkıyordu
				var pi: int = (_off[s] as Array)[1]
				g.skel.set_bone_pose_rotation(pi, g.skel.get_bone_pose_rotation(pi).slerp(_kg_p[s], kgw))
	# G37: basılı ayağın klipteki evinden gidiş yönünde geride kalışı (en az geride olanınki); kalkışta kadans buna göre (GDeri)
	gecikme = 0.0
	if vel.length() > 0.1 * _ks:
		var vy := Vector3(vel.x, 0.0, vel.z).normalized()
		var g0 := INF
		for s in 2:
			if bas[s]:
				g0 = minf(g0, Vector3((H[s] as Vector3) - (p_bas[s] as Vector3)).dot(vy))
		gecikme = g0 if g0 != INF else 0.0
	for s in 2:
		var h: Vector3 = H[s]
		var lw: float = lerpf(maxf(0.0, float(kalk[s])) * float(g.olcek), float(_kg_y[s]), kgw)
		dbg_lw[s] = lw
		ev_h[s] = h
		var temas := float(kalk[s]) < (BIRAK if bas[s] else TEMAS)
		# G34d: dayanaklı kilitte animasyonun tabanının en alçak noktasının kendi zemininden yüksekliği (parmak ucu kalkana dek kilit)
		var dok := _dayanak_ok(s)
		# Animasyonun taban noktaları bu karede bir kez (başarım): basılı ayağın dönüşü bunların döndürülmüşü
		var vsa: Array = _taban_v(s, HQ[s]) if dok else []
		var alt := 0.0
		if dok:
			var dp := INF
			for v: Vector3 in vsa:
				dp = minf(dp, v.y)
			alt = maxf(0.0, lw + dp + tbs[s])
		if basma[s] != null:
			# Döngünün basma dilimi (kare hızından bağımsız); topuk kalkışı (BIRAK) kilitliyken sürer
			temas = bool(basma[s]) or (bas[s] and float(kalk[s]) < BIRAK)
			if dok and _itiyor(s):
				temas = bool(basma[s]) or (bas[s] and _itis_surer(s))
				if bas[s]:
					alt = minf(alt, float(alt_e[s]))
					alt_e[s] = alt
			elif dok:
				temas = bool(basma[s]) or (bas[s] and alt < DAYANAK_BIRAK * _ks and not (_birak37 and float(sal_u[s]) > BIRAK_U))
			# İnişin son dilimi: tabanı yere değmiş ayak klibin basma dilimini beklemez (gövdenin hızıyla bir iki kare yerde sürünüyordu)
			if dok and _itis43 and merdiven <= 0.0 and float(sal_u[s]) > ERKEN_U and (bas[s] or _indi(s, h)):
				temas = true
		# G43 DÖNÜŞ ADIMI: yavaş geri dönüşte basılı ayak evinden KOP'tan uzak kaldıysa havadaki ayak CABUK_T sn'de iner; geride
		# kalan bir sonraki karede kalkıp yerine gider (dönen gövdenin 50 cm gerisinde sürükleniyordu: 37o, 20 cm)
		var gec: bool = _inis43 and not bas[s] and bas[1 - s] and vel.length() < CABUK_V * _ks and _xz(p_bas[1 - s], ev_h[1 - s]) > KOP * _ks
		# Koşul bozulunca indirme payı da CABUK_T'de geri açılır (ayak tek karede salınım yüksekliğine sıçramasın); basan ayakta sıfır
		cabuk[s] = 0.0 if bas[s] else move_toward(float(cabuk[s]), 1.0 if gec else 0.0, dt / CABUK_T)
		if float(cabuk[s]) > 0.0:
			lw *= 1.0 - float(cabuk[s])
		if bas[1 - s]:
			zorla[s] = false
		elif zorla[s] and bas[s] and _xz(p_bas[s], h) < KOP * _ks:
			temas = true      # G34b: öbür ayak inene dek bu ayak yerde kalır (_iki_havada), topuğu da kalkmaz
			lw = 0.0
			alt = 0.0
		if kopuk[s]:
			# (basılıysa bayattır: arada durulmuş, yeniden koşuluyor)
			kopuk[s] = not bas[s] and _kosuyor() and bool(basma[s]) and float(ek_u[s]) < 1.0
			if kopuk[s]:
				temas = false      # yerine uçmaya devam eder
		var simdi := false
		if temas and not bas[s] and float(ek_u[s]) < 1.0:
			var alcak: bool = son[s] != Vector3.INF and not is_nan(zs[s]) and (son[s] as Vector3).y - _zs_yer(s, son[s]) - tbs[s] < 0.03 * _ks
			# G43: topukla inen ayağın bileği yerden 4-6 cm yukarıda: "alçak" sayılmıyor, yere değen ayak yeniden kalkıyordu (kalkışın
			# ilk adımı). Ölçü bilek değil taban
			if _itis43 and dok and not alcak:
				alcak = _indi(s, h)
			# G43: evinden KOP'a yakın uzaklıktaki ayak öbürü yerdeyken basmaz: bir sonraki karede yeniden kopuyor, iki ayak kare kare
			# el değiştirip yerde titriyordu (yürürken dönüş)
			if bas[1 - s] and (not alcak or (_titre43 and son[s] != Vector3.INF and _xz(son[s], h) > KOP * 0.85 * _ks)):
				temas = false      # bırakılan fark sönmeden yeniden basmaz (ayak yerine otursun)
			else:
				# Öbür ayak da havada (iki ayak birden havada kalmaz) ya da ayak zaten yere inmiş (G34b: yerde kalan farkı
				# sönerken ayak yerde sürünüyordu): ayak olduğu yere hemen basar
				simdi = true
		elif temas and not bas[s] and dok and _indi(s, h):
			simdi = true
		if float(cabuk[s]) >= 1.0 and son[s] != Vector3.INF:
			temas = true
			simdi = true
			zorla[s] = true
			cabuk[s] = 0.0
		if temas:
			if not bas[s]:
				# Öbür ayak da havadayken basan ayak OLDUĞU YERE basar (uzak da olsa: G34b, düşük kare hızında animasyonun
				# evi bir karede 40 cm ilerliyordu; eve basınca yerdeki ayak bir karede ışınlanıyordu, 5 kare/sn'de kayma)
				var bp: Vector3 = (son[s] as Vector3) if simdi and son[s] != Vector3.INF else h
				if bas[1 - s]:
					bp = _yanda_tut(s, bp, p_bas[1 - s])
				var tz := _taban_zemin(Vector3(bp.x, h.y, bp.z), duz_y, s)
				var tp: Vector3 = tz[0]
				p_bas[s] = Vector3(tp.x, float(tz[1]) + tbs[s], tp.z)
				n_bas[s] = tz[2]
				yaw_ek[s] = float(tz[3])
				bas[s] = true
				itis[s] = NAN
				alt_e[s] = INF
				_birak(s, Vector3.ZERO)
			# G34d: öbür ayak havadayken basan ayak KOP'la bırakılmaz (yürürken dönüşte animasyonun evi 32 cm'den uzaklaşınca
			# bırakılıyor, _iki_havada her karede salınımdaki dönüşüyle yeniden bastırıyordu: ayak yerde dönüp süpürüyordu)
			var yuv: bool = _itis43 and dok and float(sal_u[s]) >= 0.0      # yuvarlanan ayakta bileğin kendisi (topuk kalkışı 10-15 cm öne alır)
			if _xz(_kilit_yeri(s) if yuv else p_bas[s], h) > KOP * _ks and (bas[1 - s] or not dok or (_fxb and _xz(p_bas[s], h) > KOP_EN * _ks)):
				bas[s] = false
				kopuk[s] = _inis43
				var kp := _kilit_yeri(s)
				_birak(s, kp - Vector3(h.x, kp.y, h.z))
				zs[s] = (p_bas[s] as Vector3).y - tbs[s]
				zs_h[s] = p_bas[s]
				_itis_birak(s, kp)
			else:
				hedef_q[s] = _yawq(s) * _egim(n_bas[s]) * (HQ[s] as Quaternion)
				if dok:
					hedef_q[s] = _yon_tut(s, hedef_q[s], dt)
					if _itiyor(s) and float(sal_u[s]) >= 0.0:
						hedef_q[s] = _itis_egim(s, hedef_q[s])
					if _itiyor(s):
						hedef_q[s] = _topuk_sinir(s, hedef_q[s])
					var rq: Quaternion = (hedef_q[s] as Quaternion) * (HQ[s] as Quaternion).inverse()
					var vsq: Array = []
					for v: Vector3 in vsa:
						vsq.append(rq * v)
					hedef[s] = _dayanak(s, hedef_q[s], alt, vsq)
				else:
					hedef[s] = (p_bas[s] as Vector3) + Vector3(0, lw, 0)
				zg[s] = (p_bas[s] as Vector3).y - tbs[s]
				continue
		if bas[s]:
			bas[s] = false
			var kp := _kilit_yeri(s)
			_birak(s, kp - Vector3(h.x, kp.y, h.z))
			zs[s] = (p_bas[s] as Vector3).y - tbs[s]
			zs_h[s] = p_bas[s]
			_itis_birak(s, kp)
		# Salınan ayağın zemini: altı ve 25 cm önü (basamak kenarına gelmeden yükselir); yükselişte anında, inişte yumuşak
		# G34c: düz zeminde (önde basamak yok) salınan ayağın zemini 12 cm'de bir sorulur (5 cm'de bir: hızlı yürüyüşte her
		# karede ışın + ağ sorgusu)
		# G34c: orta uzaklıkta (YAKIN_D'den uzak) düz yolda (önde basamak yok) 20 cm'de bir (26'nın kalabalığında yürüyen her
		# kişi kare başına 4–6 ışın atıyordu). Basan ayağın düzleminden kestirim denendi: 26'nın molozunda salınan ayak
		# zeminin içinden geçiyordu (denetimde kayma/gömük), geri alındı
		var esik := 0.05 * _ks if merdiven > 0.0 else (0.2 * _ks if orta else 0.12 * _ks)
		var detay := isin and (merdiven > 0.0 or not orta)
		var z := _zemin_tek(s, h, duz_y, dt, esik, 0.4)
		var zy: float = z[0]
		# Yokuşta salınan ayağın açıklığı eğik yüzeyden: önündeki yokuş engel değil (uyluk 72-81 dereceye kalkıyordu)
		zn[s] = z[1] if _egimtaban43 and merdiven <= 0.0 else Vector3.UP
		zy += _egim_y(zn[s], h - (_zc_p[s] as Vector3))
		if zs_h[s] != Vector3.INF:
			zs[s] = _zs_yer(s, h)      # NAN kalır
		zs_h[s] = h
		var onde_mi := (h - Vector3(_root.x, h.y, _root.z)).dot(_fwd) > -0.05 * _ks
		if detay and not ucuz:
			# G34b: salınan ayağın BURNU da altındaki zeminin üstünde kalır (burun bilekten 24–26 cm önde: bilek ışını
			# basamağın önünde kalırken burun basamağın yan yüzünden geçiyordu). Yüksekteyken ve kalçanın önüne geçmişken
			# daha önü (en çok 25 cm): basamak kenarına gelmeden kalkar. Arkadaki ayak önündeki basamağa göre kaldırılınca
			# geriye fırlatılmış gibi duruyordu (G34 inceleme: "rear leg flung back"): fazladan bakış yalnız öndeyken
			var on := _burun * _ks
			if lw > 0.03 * _ks and onde_mi:
				on += clampf(lw / (0.1 * _ks), 0.0, 1.0) * 0.25 * _ks
			var za := _zemin_tek(s + 2, h + _fwd * on, duz_y, dt, esik, 0.4)
			var na: Vector3 = za[1] if zn[s] != Vector3.UP else Vector3.UP
			zy = maxf(zy, float(za[0]) + _egim_y(na, h + _fwd * on - (_zc_p[s + 2] as Vector3)) - _egim_y(zn[s], _fwd * on))
		if is_nan(zs[s]) or zy > float(zs[s]) + 0.25 * _ks:
			zs[s] = zy
		elif zy > float(zs[s]):
			zs[s] = lerpf(zs[s], zy, clampf(dt * 25.0, 0.0, 1.0))      # yükselişte çok hızlı ama bir karede değil
		else:
			zs[s] = lerpf(zs[s], zy, clampf(dt * 10.0, 0.0, 1.0))
		# Fark ayak yerden kalkınca söner (yerdeyken sönerse taban yerde kayar)
		var kav := 0.0
		var pay_ek := 0.0
		if float(ek_u[s]) < 1.0:
			var e0: Vector3 = ek0[s]
			var du := dt / EK_T
			var su0: float = sal_o[s]
			if _titre43 and dok and _itis43 and merdiven <= 0.0 and su0 >= 0.0 and float(sal_u[s]) > su0 and su0 < ERKEN_U:
				# G43: sık adımda (dönüş, geç kalan ayak) salınım EK_T'den kısa: fark sönmeden inen ayak yerde 8-20 cm savruluyordu.
				# Fark kalan salınımda biter (en çok EK_AZ'lık hızla)
				if _savur44 and brk_p[s] != null:
					du = clampf((1.0 - float(ek_u[s])) * (float(sal_u[s]) - su0) / maxf(SAVUR_U - su0, 0.01), 0.0, dt / EK_AZ)
				else:
					du = clampf((1.0 - float(ek_u[s])) * (float(sal_u[s]) - su0) / maxf(ERKEN_U - su0, 0.01), du, dt / EK_AZ)
			var u_e := float(ek_u[s])
			ek_u[s] = minf(1.0, u_e + du)
			var u: float = ek_u[s]
			ek[s] = e0 * (1.0 - u) * (1.0 - u)      # önce hızlı söner: ayak geride asılı kalıp geriye fırlamış görünmesin
			if dok:
				# G34d: parmak ucu bırakılırken hâlâ yere yakın: fark önce taban kalkarken durur, sonra söner (ilk karede hızlı
				# sönüş yerdeki parmağı 4–5 cm ileri sürüyordu); taban fark sönerken en az pay_ek yukarıda
				ek[s] = e0 * (1.0 - smoothstep(0.1, 1.0, u))
				pay_ek = clampf(Vector2(e0.x, e0.z).length() * 0.25, 0.025 * _ks, 0.05 * _ks) * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.75, 1.0, u))
				if brk_p[s] != null:
					brk_t[s] = float(brk_t[s]) + dt
					if _savur44:
						var sg := _savur_pay(s)
						brk_p[s] = (brk_p[s] as Vector3) + Vector3(vel.x, 0.0, vel.z) * dt * sg
						sv_u[s] = float(sv_u[s]) + (1.0 - float(sv_u[s])) * clampf((u - u_e) / maxf(1.0 - u_e, 0.001), 0.0, 1.0) * sg
					var qy := Quaternion(Vector3.UP, float(yon_e0[s])) * (HQ[s] as Quaternion)
					if brk_q[s] == null:
						brk_q[s] = (son_q[s] as Quaternion) * qy.inverse()
					HQ[s] = Quaternion.IDENTITY.slerp(brk_q[s], 1.0 - smoothstep(0.0, BRK_QT, float(brk_t[s]))) * (HQ[s] as Quaternion)
					# Taban, bu karede çizilecek yana dönüşüyle (yon_sal): dönüşsüz bulunan parmak ucu tek karede 1-1,3 cm yana atlıyordu
					var ys := 0.0
					if _topukgec43 and absf(float(yon_e0[s])) > 0.0001 and float(yon_u[s]) < 1.0:
						ys = float(yon_e0[s]) * (1.0 - smoothstep(0.0, 1.0, minf(1.0, float(yon_u[s]) + dt / EK_T)))
					vsa = _taban_v(s, Quaternion(Vector3.UP, ys) * (HQ[s] as Quaternion))
					var bp0: Vector3 = (brk_p[s] as Vector3) - (vsa[int(brk_i[s])] as Vector3)
					var kal := 1.0 - smoothstep(0.1, 1.0, u)
					if _savur44:
						kal = pow(1.0 - float(sv_u[s]), SAVUR_P)
					ek[s] = Vector3(bp0.x - h.x, 0.0, bp0.z - h.z) * kal
					pay_ek = 0.0
			# Kavis: animasyonun kendi kalkışı yetmiyorsa ayak en az bu kadar kalkar (uzun fark yüksek)
			var kh := clampf(Vector2(e0.x, e0.z).length() * 0.3, 0.03 * _ks, 0.06 * _ks)
			kav = maxf(0.0, kh * sin(PI * u) - lw)      # yalnız animasyonun kalkışı yetmeyen kadar (diz abartılı kalkmasın)
		else:
			ek[s] = Vector3.ZERO
		hedef[s] = Vector3(h.x, _zs_yer(s, h + (ek[s] as Vector3)) + tbs[s] + lw + kav, h.z) + (ek[s] as Vector3)
		# G34b: inişin son 6 cm'sinde ayak, basacağı yerin kenar düzeltmesine (_taban_zemin: merdivende bilek basamağın
		# üstüne) yatayda yaklaşır: iniş karesinde ayak yerinde sıçramaz
		if isin and not ucuz and merdiven > 0.0 and onde_mi and lw < 0.06 * _ks and float(ek_u[s]) >= 1.0:
			var tz := _taban_zemin(Vector3(h.x, h.y, h.z), duz_y, s)
			var d: Vector3 = (tz[0] as Vector3) - h
			if Vector2(d.x, d.z).length() > 0.005 * _ks:
				var w := 1.0 - clampf(lw / (0.06 * _ks), 0.0, 1.0)
				var hh: Vector3 = hedef[s]
				hh.x += d.x * w
				hh.z += d.z * w
				hh.y = maxf(hh.y, float(tz[1]) + tbs[s] + lw)
				hedef[s] = hh
		if basma[s] != null and not bool(basma[s]):
			# Döngü salınımda diyorsa ayak yere değmez (en az 3 cm): salınımın ortasında yere sürtüp yeniden kalkıyordu
			var hy: Vector3 = hedef[s]
			hy.y = maxf(hy.y, _zs_yer(s, hy) + tbs[s] + lerpf(0.03 * _ks, float(_kg_y[s]), kgw))
			hedef[s] = hy
		dbg_pay[s] = 0.0
		if dok:
			# G34d: tabanın (parmak ucu dahil) en alçak noktası zeminden en az salınım payı kadar yukarıda
			var pay := maxf(_sal_pay(s), pay_ek) * (1.0 - kgw)
			# Döngü basışta derken eriminden çıkıp bırakılan ayak da havadadır: payı sıfır kalınca parmak ucunun hedefi 4 cm yerin altına
			# iniyor, ayak yerde kare başına 9 cm sürükleniyordu (geri dönüp yürüyen Nihat, yeniçeri)
			if _savur44 and brk_p[s] != null and float(sal_u[s]) < 0.0:
				pay = maxf(pay, SAL_PAY * _ks * (1.0 - smoothstep(0.75, 1.0, float(ek_u[s]))))
			if brk_p[s] != null and float(brk_t[s]) < BRK_T:
				var bu := smoothstep(0.0, BRK_T, float(brk_t[s]))
				var hb: Vector3 = hedef[s]
				hb.y = lerpf((brk_p[s] as Vector3).y - (vsa[int(brk_i[s])] as Vector3).y, hb.y, bu)
				hedef[s] = hb
				pay *= bu
			var mr: bool = merdiven > 0.0 and isin and not ucuz and not orta and son[s] != Vector3.INF
			if pay > 0.0 or mr:
				var hy2: Vector3 = hedef[s]
				var tv: Array = vsa
				var dip := _dip_n(tv, zn[s])
				var gerek := _zs_yer(s, hy2) + pay - dip
				if mr:
					# G34d MERDİVENDE: topuk ve parmak ucu altlarındaki GERÇEK zeminin (önceki karedeki yerlerinin) üstünde: inişte
					# salınan ayağın zemini (zs) aşağı basamağa inerken parmak ucu üst basamağın kenarından 2–6 cm içeri giriyordu
					var vh: Vector3 = tv[0]
					var vt: Vector3 = tv[tv.size() - 1]
					var zh: Array = _zemin_tek(4 + s * 2, (son[s] as Vector3) + vh, duz_y, dt, 0.04 * _ks, 0.3)
					var zt: Array = _zemin_tek(5 + s * 2, (son[s] as Vector3) + vt, duz_y, dt, 0.04 * _ks, 0.3)
					var su: float = sal_u[s] if float(sal_u[s]) >= 0.0 else 0.5
					var pm := maxf(pay, 0.03 * _ks * (1.0 - smoothstep(0.6, 0.95, su)))
					gerek = maxf(gerek, maxf(float(zh[0]) - vh.y, float(zt[0]) - vt.y) + maxf(pm, 0.01 * _ks))
				if gerek > hy2.y:
					dbg_pay[s] = gerek - hy2.y
					hy2.y = gerek
					hedef[s] = hy2
				if _dbg_taban:
					print("GAYAK_SAL s=%d gerek=%.3f hedef=%s topuk=%s zs=%.3f dip=%.3f" % [s, gerek, str((_pt * (hedef[s] as Vector3)).snapped(Vector3.ONE * 0.001)), str((_pt * ((hedef[s] as Vector3) + (tv[0] as Vector3))).snapped(Vector3.ONE * 0.001)), float(zs[s]), dip])
		# G34c ÇAPRAZ YOK (yürürken dönüşte Fatih'in salınan ayağı basan ayağın öbür yanına geçiyordu): salınan ayak basan
		# ayağın kendi yanında, gövdenin soluna/sağına en az CAPRAZ_EN
		if bas[1 - s]:
			# G43: kilitten çıkan ayak itişi birden almaz (dönüşten sonra çapraz kalmış ayak bırakıldığı karede 13-17 cm yana
			# fırlıyordu): itiş farkın sönüşüyle birlikte girer
			var yt := _yanda_tut(s, hedef[s], p_bas[1 - s])
			hedef[s] = (hedef[s] as Vector3).lerp(yt, smoothstep(0.0, 0.7, float(ek_u[s]))) if _titre43 and dok else yt
		hedef_q[s] = HQ[s]
		yon_sal[s] = 0.0
		if dok and absf(float(yon_e0[s])) > 0.0001 and float(yon_u[s]) < 1.0:
			yon_u[s] = minf(1.0, float(yon_u[s]) + dt / EK_T)
			yon_sal[s] = float(yon_e0[s]) * (1.0 - smoothstep(0.0, 1.0, float(yon_u[s])))
			hedef_q[s] = Quaternion(Vector3.UP, float(yon_sal[s])) * (HQ[s] as Quaternion)
		zg[s] = _zs_yer(s, hedef[s])


## G34d: dayanaklı kilit kullanılabilir mi (ayak/parmak kemiği ve taban ölçüsü)
func _dayanak_ok(s: int) -> bool:
	# Uzak/seyrek kişide (ucuz kip: ışın da yalnız bilekte) yürüyüşte taban modeli yok (başarım): eski bilek kilidi
	# G37: 15 m'den uzakta ama her karede güncellenen kişide taban modeli açık (31o cemaati, tellal: denetçinin bütün kayma
	# satırları bu kişilerdendi; bilek kilidinde topuk yerin 1-2 cm üstünde 2-3 m/sn süzülüyordu). GDERI_UZAKTABAN0=1: eskisi
	if ucuz and not (_uzak37 and int(g._seyrek) <= 1):
		return false
	return _taban_ok(s)


## Taban modeli var mı (duran ayakta uzak kişide de: düzleme ve dayanak önbellekli, ucuz)
func _taban_ok(s: int) -> bool:
	if _pivot0:
		return false
	if _off.is_empty():
		_off_kur()
	return (_off[s] as Array).size() == 7


## G34d TABAN NOKTALARI modelin AĞINDAN (tests/_ayak34c/olcu.gd ile aynı seçim): ayak/parmak kemiğine ≥ 0,5 ağırlıklı ya da
## bileğin 1 cm altındaki, bileğe yatayda 0,2 birimden yakın köşeler; ayağın uzun ekseni (bilek → parmak kökü) boyunca TABAN_N
## dilimin her birinde en alçak köşe. Nokta: [parmak ağırlığı, ayak kemiğinin yerel uzayında, parmak kemiğinin yerel uzayında]
## (dinlenme pozunda; model birimi). Model başına bir kez (önbellek). Tahmini parmak ucu (burun boyunun 0,9'u) Nihat2'de
## taşırken burun aşağı ayakta ağın ucundan 4 cm yukarıda kalıyordu
const TABAN_N := 9
static var _taban_onb := {}

func _off_kur() -> void:
	_off = [[], []]
	var sk: Skeleton3D = g.skel
	if sk == null:
		return
	var key := String(g.ad)
	if key != "" and _taban_onb.has(key):
		_off = _taban_onb[key]
		return
	var bacak: Array = [null, null]
	for z: Dictionary in g._zincir:
		if z["tur"] == "bacak":
			bacak[0 if z["yan"] == "l" else 1] = z["kem"]
	if bacak[0] == null or bacak[1] == null:
		return
	var ilgili := {}
	for s in 2:
		var fi: int = (bacak[s] as Array)[2]
		ilgili[fi] = true
		ilgili[(bacak[s] as Array)[1]] = true
		for c in sk.get_bone_children(fi):
			ilgili[c] = true
	# Köşeler: [dinlenme konumu (iskelet uzayı), {kemik: ağırlık}]
	var kose: Array = []
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		var skin := mi.skin
		if skin == null or mi.mesh == null:
			continue
		var bk: Array = []
		for b in skin.get_bind_count():
			var bn := skin.get_bind_name(b)
			bk.append(sk.find_bone(bn) if bn != "" else skin.get_bind_bone(b))
		for si in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bs = ar[Mesh.ARRAY_BONES]
			var ws = ar[Mesh.ARRAY_WEIGHTS]
			if bs == null or ws == null or vs.is_empty():
				continue
			var k := int(bs.size() / vs.size())
			for vi in vs.size():
				var ilgi := false
				for j in k:
					if float(ws[vi * k + j]) > 0.0 and ilgili.has(bk[int(bs[vi * k + j])]):
						ilgi = true
						break
				if not ilgi:
					continue
				var p := Vector3.ZERO
				var ag := {}
				for j in k:
					var w := float(ws[vi * k + j])
					if w <= 0.0:
						continue
					var b := int(bs[vi * k + j])
					var kb: int = bk[b]
					ag[kb] = float(ag.get(kb, 0.0)) + w
					p += (sk.get_bone_global_rest(kb) * (skin.get_bind_pose(b) * vs[vi])) * w
				kose.append([p, ag])
	var u0 := sk.get_bone_global_rest((bacak[0] as Array)[0]).origin
	var u1 := sk.get_bone_global_rest((bacak[1] as Array)[0]).origin
	var lat := Vector3(u0.x - u1.x, 0.0, u0.z - u1.z).normalized()
	var c := (u0 + u1) * 0.5
	for s in 2:
		var fi: int = (bacak[s] as Array)[2]
		var ch := sk.get_bone_children(fi)
		if ch.is_empty():
			continue
		var ti: int = ch[0]
		var fr := sk.get_bone_global_rest(fi)
		var tr := sk.get_bone_global_rest(ti)
		var il := Vector3(tr.origin.x - fr.origin.x, 0.0, tr.origin.z - fr.origin.z)
		if il.length() < 0.01 or il.length() > 0.3:
			continue
		il = il.normalized()
		var bol: Array = []
		for kk: Array in kose:
			var v: Vector3 = kk[0]
			var ag: Dictionary = kk[1]
			var wf := float(ag.get(fi, 0.0)) + float(ag.get(ti, 0.0))
			if Vector2(v.x - fr.origin.x, v.z - fr.origin.z).length() > 0.2:
				continue
			if wf < 0.5 and v.y > fr.origin.y - 0.01:
				continue
			if v.y > fr.origin.y + 0.02:
				continue
			if ((v - c).dot(lat) > 0.0) != (s == 0):
				continue
			bol.append(kk)
		if bol.size() < 10:
			continue
		var lo := INF
		var hi := -INF
		for kk: Array in bol:
			var x := ((kk[0] as Vector3) - fr.origin).dot(il)
			lo = minf(lo, x)
			hi = maxf(hi, x)
		var dil: Array = []
		dil.resize(TABAN_N)
		for kk: Array in bol:
			var x := ((kk[0] as Vector3) - fr.origin).dot(il)
			var i := clampi(int((x - lo) / maxf(hi - lo, 0.001) * TABAN_N), 0, TABAN_N - 1)
			if dil[i] == null or (kk[0] as Vector3).y < ((dil[i] as Array)[0] as Vector3).y:
				dil[i] = kk
		var rq := Quaternion(fr.basis.orthonormalized()).inverse()
		var tq := Quaternion(tr.basis.orthonormalized()).inverse()
		var pts: Array = []
		for i in TABAN_N:
			if dil[i] == null:
				continue
			var v: Vector3 = (dil[i] as Array)[0]
			var ag: Dictionary = (dil[i] as Array)[1]
			var top := 0.0
			for kb in ag:
				top += float(ag[kb])
			var wt := float(ag.get(ti, 0.0)) / maxf(top, 0.0001)
			pts.append([wt, rq * (v - fr.origin), tq * (v - tr.origin), v.y])
		if pts.size() < 3:
			continue
		# Dinlenmede (ayakta) yere değen iki nokta: arka ve ön yarının en alçağı (ökçeli çizmede ökçe ve parmak kökü)
		var ib := 0
		var i_on := pts.size() - 1
		for i in pts.size():
			if i < pts.size() / 2:
				if float(pts[i][3]) < float(pts[ib][3]):
					ib = i
			elif float(pts[i][3]) < float(pts[i_on][3]):
				i_on = i
		_off[s] = [pts, ti, rq * (tr.origin - fr.origin), rq * Vector3.UP, rq * il, ib, i_on]
	if key != "":
		_taban_onb[key] = _off


## Animasyonun tabanının (topuk, parmak kökü, parmak ucu) en alçak noktasının kendi zemininden yüksekliği (dünya m; 0: yerde)
func _anim_alt(s: int, hq: Quaternion, lw: float) -> float:
	return maxf(0.0, lw + _taban_dip(s, hq) + tbs[s])


## Basılı ayağın bileği: dayanak noktası (topuk, parmak kökü ya da parmak ucu) yerdeki yerinde kalır, ayak q dönüşüyle onun
## çevresinde döner; başka bir nokta zemine girerse dayanak ona geçer (topuktan parmak köküne, parmak ucuna yuvarlanma).
## alt: animasyonun tabanı bütünüyle yerden kalkmışsa o kadar yukarı (parmak ucu kalkarken)
func _dayanak(s: int, q: Quaternion, alt: float, vs_ver: Array = []) -> Vector3:
	var vs: Array = vs_ver if not vs_ver.is_empty() else _taban_v(s, q)
	_vs_son[s] = vs
	var pb: Vector3 = p_bas[s]
	var n: Vector3 = n_bas[s]
	var z0 := pb.y - tbs[s]
	if int(piv[s]) < 0:
		# Basış: animasyonda en alçakta kalan nokta dayanak, ayak kilit yerindeyken (bilek p_bas'ta) onun yerdeki izdüşümü
		var en := 0
		for i in vs.size():
			if (vs[i] as Vector3).y < (vs[en] as Vector3).y:
				en = i
		piv[s] = en
		var p0: Vector3 = pb + (vs[en] as Vector3)
		piv_p[s] = Vector3(p0.x, z0 + _egim_y(n, p0 - pb), p0.z)
		piv_n[s] = 0
	piv_n[s] = int(piv_n[s]) + 1
	var a: Vector3 = (piv_p[s] as Vector3) - (vs[int(piv[s])] as Vector3)
	# Zemine en çok giren öbür nokta dayanak olur
	var en_j := -1
	var en_d := 0.0
	var en_p := Vector3.ZERO
	for j in vs.size():
		if j == int(piv[s]):
			continue
		var op: Vector3 = a + (vs[j] as Vector3)
		var d := op.y - (z0 + _egim_y(n, op - pb))
		if d < en_d:
			en_d = d
			en_j = j
			en_p = Vector3(op.x, op.y - d, op.z)
	if en_j >= 0:
		piv[s] = en_j
		piv_p[s] = en_p
		a = en_p - (vs[en_j] as Vector3)
	a.y += alt
	if _dbg_taban:
		var en := INF
		var en_i := -1
		for j in vs.size():
			var y := a.y + (vs[j] as Vector3).y - (z0 + _egim_y(n, a + (vs[j] as Vector3) - pb))
			if y < en:
				en = y
				en_i = j
		print("GAYAK_TABAN kip=%d an=%s s=%d piv=%d en=%.3f i=%d a=%s uc=%s" % [kip, g._anim, s, piv[s], en, en_i, str((_pt * a).snapped(Vector3.ONE * 0.001)), str((_pt * (a + (vs[vs.size() - 1] as Vector3))).snapped(Vector3.ONE * 0.001))])
	return a


## Tabanın noktaları bilekten (dünya m), topuktan buruna: ayak dönüşü q, parmak kemiğinin animasyondaki yerel dönüşüyle
func _taban_v(s: int, q: Quaternion, parmak: Variant = null) -> Array:
	var o: Array = _off[s]
	var tq: Quaternion = g.skel.get_bone_pose_rotation(int(o[1])) if parmak == null else parmak
	var tj: Vector3 = o[2]
	var r: Array = []
	for pt: Array in o[0]:
		var wt: float = pt[0]
		var v: Vector3 = pt[1] as Vector3
		if wt > 0.0:
			v = v.lerp(tj + tq * (pt[2] as Vector3), wt)
		r.append(q * v * _sc)
	return r


## G34d DURAN AYAK DÜZ: duran (kip 1) ayağın tabanı zemine yaslanır (taban düzleminin dikmesi zeminin dikmesine; dikey
## eksende dönüşü animasyonun). Nihat2'nin boşta klibinde gevşek ayak burun aşağı (topuk 4,5 cm yukarı), taşırken bu eğiklik
## 23°: bilek zemin yüksekliğinde kaldığı için parmak ucu 6 cm zeminin içinde duruyordu (taban ölçüsü)
func _duzle(s: int, q: Quaternion, n: Vector3, parmak: Variant = null) -> Quaternion:
	if not _taban_ok(s):
		return q
	var o: Array = _off[s]
	var u: Vector3 = q * (o[3] as Vector3)
	var hn := _egim(n) * Vector3.UP
	if u.length() < 0.001:
		return q
	# Yanal eğim ayağın dinlenmedeki dikmesinden; boyuna eğim tabanın dinlenmede yere değen iki noktasından (ökçe-parmak
	# kökü çizgisi zemine paralel: G34d ilk sürümü dikmeyi tam hizalıyordu, asker çizmesinde burun 4,8 cm kalkık duruyordu)
	if u.normalized().dot(hn) < 0.99999:
		q = Quaternion(u.normalized(), hn) * q
	var vs := _taban_v(s, q, parmak)
	var d: Vector3 = (vs[int(o[6])] as Vector3) - (vs[int(o[5])] as Vector3)
	var dp := d - hn * d.dot(hn)
	if d.length() > 0.01 and dp.length() > 0.01 and d.normalized().dot(dp.normalized()) < 0.99999:
		q = Quaternion(d.normalized(), dp.normalized()) * q
	return q


## G43 DURUŞTA PARMAK: itişte yukarı bükülü parmakla (25-40°) başlayan toplanma adımının iniş açısı o bükük tabandan "düz"leniyordu;
## parmak 0,4 sn'de dinlenmeye dönünce ayak burun aşağı 8 cm iniyor, taban 4,5 cm zemine girip geri itiliyordu (durup hemen
## eğilen kişi). Duruşta düzlem parmağın dinlenmedeki yerinden. GDERI_PARMAKDUZ0=1: eskisi
static var _parmakduz43 := not OS.has_environment("GDERI_PARMAKDUZ0")

func _parmak_dur(s: int) -> Variant:
	if not (_parmakduz43 and durus) or not _taban_ok(s):
		return null
	return g.skel.get_bone_rest(int((_off[s] as Array)[1])).basis.get_rotation_quaternion()


## Ölçüm (tests/_g37): ayağın tabanının kendi zemininden yüksekliği (ebeveyn uzayı m)
func taban_alt(s: int) -> float:
	return (hedef[s] as Vector3).y + _taban_dip(s, hedef_q[s]) - float(zg[s]) if _taban_ok(s) else NAN


## Salınan ayağın tabanının en alçak noktası bilekten ne kadar aşağıda (dünya m, eksi)
func _taban_dip(s: int, q: Quaternion) -> float:
	var en := INF
	for v: Vector3 in _taban_v(s, q):
		en = minf(en, v.y)
	return en


## Salınımdaki taban payı (m): ilerlemenin ilk %12'sinde yükselir, %72'den sonra iner (topuk basışına)
func _sal_pay(s: int) -> float:
	var u: float = sal_u[s]
	if u < 0.0:
		return 0.0
	if _inis37:
		return SAL_PAY * _ks * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(INIS_U, 1.0, u))
	return SAL_PAY * _ks * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.72, 0.97, u))


## G34d BASILI AYAĞIN YÖNÜ: yürürken dönüşte animasyonun basılı ayağı gövdeyle birlikte dönüyor (90°'lik dönüşte bir basışta
## 50–60°): ayak topuğunun çevresinde dönüp parmak ucu yerde 20–30 cm süpürüyordu (ölçü: yurudon). Basılı ayağın yönü
## kilitteki yönünde kalır; yalnız ayak parmak kökü/ucu üstündeyken ve topuk kalkmışken (yerde küçük bir nokta) animasyonun
## yönüne döner. Bırakılınca kalan fark salınımda (EK_T) söner
func _ayak_yon(s: int, q: Quaternion) -> float:
	var f: Vector3 = q * ((_off[s] as Array)[4] as Vector3)
	return atan2(f.x, f.z)


func _yon_tut(s: int, qa: Quaternion, dt: float) -> Quaternion:
	var y := _ayak_yon(s, qa)
	if is_nan(float(yon_k[s])):
		yon_k[s] = y + float(yon_e[s])
	var hedef_e := wrapf(float(yon_k[s]) - y, -PI, PI)
	var serbest := false
	if int(piv[s]) >= 0 and son[s] != Vector3.INF and (_vs_son[s] as Array).size() > 0:
		var vs: Array = _vs_son[s]      # önceki karenin taban noktaları (başarım)
		var n := vs.size()
		# dayanak tabanın ön yarısında ve topuk 2 cm'den yukarıda
		serbest = int(piv[s]) >= n / 2 and (vs[0] as Vector3).y - (vs[int(piv[s])] as Vector3).y > 0.02 * _ks
	var tasan := 0.0
	if serbest:
		yon_e[s] = move_toward(float(yon_e[s]), 0.0, dt * 4.0)
		yon_k[s] = y + float(yon_e[s])
	else:
		yon_e[s] = hedef_e
		# Bacak en çok YON_EN burulur; fazlası ayağın parmak kökü üstünde dönmesi (topuk kalkar, yerdeki nokta küçük)
		if absf(hedef_e) > YON_EN:
			tasan = absf(hedef_e) - YON_EN
			yon_e[s] = signf(hedef_e) * YON_EN
			yon_k[s] = y + float(yon_e[s])
	if _dbg_taban:
		print("GAYAK_YON s=%d y=%.3f k=%.3f e=%.3f serbest=%s" % [s, y, float(yon_k[s]), float(yon_e[s]), str(serbest)])
	var q := Quaternion(Vector3.UP, float(yon_e[s])) * qa if absf(float(yon_e[s])) > 0.0001 else qa
	topuk_k[s] = move_toward(float(topuk_k[s]), 1.0 if tasan > 0.0 or serbest else 0.0, dt * 6.0)
	if float(topuk_k[s]) > 0.0:
		# Topuk kalkışı: ayak yan ekseni çevresinde burun aşağı (en çok TOPUK_KALK)
		var f: Vector3 = q * ((_off[s] as Array)[4] as Vector3)
		f.y = 0.0
		if f.length() > 0.001:
			var yan := Vector3.UP.cross(f.normalized())
			q = Quaternion(yan, TOPUK_KALK * float(topuk_k[s])) * q
	return q


## G34d DENETİM: modelin ÇİZİLECEK pozundaki taban noktaları (dünya; topuktan buruna), ayak ve parmak kemiğinin son pozundan
## (AyakDenet). Ölçülemeyen modelde [] (denetim bilekle ölçer)
func taban_dunya(s: int) -> Array:
	if _off.is_empty():
		_off_kur()
	if (_off[s] as Array).size() != 7:
		return []
	var sk: Skeleton3D = g.skel
	var fi := -1
	for z: Dictionary in g._zincir:
		if z["tur"] == "bacak" and (0 if z["yan"] == "l" else 1) == s:
			fi = (z["kem"] as Array)[2]
	if fi < 0:
		return []
	var gx := sk.global_transform
	var fg := gx * sk.get_bone_global_pose(fi)
	var q := Quaternion(fg.basis.orthonormalized())
	var scl := gx.basis.get_scale().y
	var o: Array = _off[s]
	var tq: Quaternion = sk.get_bone_pose_rotation(int(o[1]))
	var tj: Vector3 = o[2]
	var r: Array = []
	for pt: Array in o[0]:
		var wt: float = pt[0]
		var v: Vector3 = pt[1] as Vector3
		if wt > 0.0:
			v = v.lerp(tj + tq * (pt[2] as Vector3), wt)
		r.append(fg.origin + q * v * scl)
	return r


## Bırakılan kilidin bileği (dayanakla yuvarlanmışsa son karenin hedefi, değilse kilit yeri)
func _kilit_yeri(s: int) -> Vector3:
	if int(piv[s]) >= 0 and son[s] != Vector3.INF:
		return son[s]
	return p_bas[s]


## G34b: yürüyüşte iki ayak birden havadaysa (kip geçişi, düşük kare hızında döngünün iki basma dilimi arası atlandı)
## yere en yakın ayak olduğu yerin zeminine basar ve öbür ayak inene dek orada kalır (5 kare/sn'de yokuşun başında iki
## ayak 0,4 sn 10–12 cm havada kalıyordu)
## G43 KOŞUDA UÇUŞ: koşu klibinin iki ayağı da salınımda olduğu dilim (uçuş evresi) hata sayılıp salınan ayak o karede yere
## vuruluyordu (taban 6,9 cm'den 0'a bir karede): uçuş yok, gövde alçak hamlede sürükleniyor, basılı ayak klibin çok gerisinde
## kalıyordu. Koşuda klip iki ayağı da havada tutuyorsa ayak indirilmez. GDERI_UCUS0=1: eskisi
static var _ucus43 := not OS.has_environment("GDERI_UCUS0")

func _kosuyor() -> bool:
	return _ucus43 and kip == 2 and g._anim == "run" and basma[0] != null and basma[1] != null


## G43 İNİŞ: (1) tabanı yere 1,5 cm kalmış ayak klibin o karedeki evine basıyordu; gövde dönerken ya da hızlanırken ev karede
## 11-22 cm ilerliyor, ayak yere değerken o kadar sürükleniyordu: artık indiği yere basar (ev çok uzaktaysa eskisi gibi).
## (2) Koşuda gövdenin çok gerisinde kalıp bırakılan ayak, öbürü de havada diye olduğu yere yeniden vuruluyor ve bacak boyu
## yetmediğinden sürükleniyordu: evine uçmaya devam eder. GDERI_YEREIN0=1: eskisi
static var _inis43 := not OS.has_environment("GDERI_YEREIN0")
const CABUK_T := 0.1
const CABUK_V := 1.3
var cabuk := [0.0, 0.0]
var kopuk := [false, false]      # koşuda erimi aşıp bırakıldı: bu basma diliminde olduğu yere yeniden basmaz (bas/bırak titriyordu)
var zn := [Vector3.UP, Vector3.UP]      # salınan ayağın altındaki yüzeyin normali
var zs_h := [Vector3.INF, Vector3.INF]  # zs'nin ölçüldüğü yer (yokuşta yükseklik ayağın kendi yerine taşınır)

## Salınan ayağın zemini p'nin altında
func _zs_yer(s: int, p: Vector3) -> float:
	return float(zs[s]) + (_egim_y(zn[s], p - (zs_h[s] as Vector3)) if zs_h[s] != Vector3.INF else 0.0)
const INIS_Y := 0.015
const INIS_EN := 0.25

func _indi(s: int, h: Vector3) -> bool:
	if not _inis43 or son[s] == Vector3.INF or is_nan(zs[s]) or merdiven > 0.0:
		return false
	return (son[s] as Vector3).y + _dip_n(_taban_v(s, hedef_q[s]), zn[s]) - _zs_yer(s, son[s]) < INIS_Y * _ks and _xz(son[s], h) < INIS_EN * _ks


func _iki_havada(duz_y: float) -> void:
	if bas[0] or bas[1] or son[0] == Vector3.INF or son[1] == Vector3.INF:
		return
	if _kosuyor() and (not bool(basma[0]) or kopuk[0]) and (not bool(basma[1]) or kopuk[1]):
		return
	var s := 0
	if not is_nan(zs[0]) and not is_nan(zs[1]):
		s = 0 if (hedef[0] as Vector3).y - _zs_yer(0, hedef[0]) <= (hedef[1] as Vector3).y - _zs_yer(1, hedef[1]) else 1
	var hp: Vector3 = hedef[s]
	if _inis43 and _kosuyor() and _xz(hp, ev_h[s]) > KOP * _ks:
		return
	if bas[1 - s]:
		hp = _yanda_tut(s, hp, p_bas[1 - s])
	var tz := _taban_zemin(hp, duz_y, s)
	var tp: Vector3 = tz[0]
	p_bas[s] = Vector3(tp.x, float(tz[1]) + tbs[s], tp.z)
	n_bas[s] = tz[2]
	yaw_ek[s] = float(tz[3])
	bas[s] = true
	zorla[s] = true
	_birak(s, Vector3.ZERO)
	hedef[s] = _dayanak(s, hedef_q[s], 0.0) if _dayanak_ok(s) else p_bas[s]
	zg[s] = float(tz[1])


func _dur(dt: float, H: Array, HQ: Array, duz_y: float, kalca: Array, erim: float, kalk: Array = [0.0, 0.0]) -> void:
	for s in 2:
		if not bas[s] and adim[s] < 0.0:
			# İlk kare (ya da kilitsiz kalan ayak): evine basar
			var tz := _taban_zemin(H[s], duz_y, s)
			var tp: Vector3 = tz[0]
			p_bas[s] = Vector3(tp.x, float(tz[1]) + tbs[s], tp.z)
			n_bas[s] = tz[2]
			yaw_ek[s] = float(tz[3])
			q_bas[s] = _duzle(s, _yawq(s) * _egim(tz[2]) * (HQ[s] as Quaternion), tz[2], _parmak_dur(s))
			bas[s] = true
			piv[s] = -1
	for s in 2:
		if adim[s] >= 0.0:
			adim[s] = float(adim[s]) + dt / float(adim_t[s])
			if adim[s] >= 1.0:
				adim[s] = -1.0
				bas[s] = true
				p_bas[s] = a_son[s]
				q_bas[s] = a_qb[s]
				piv[s] = -1
				# G43 ADIMTOPUK: dönüşte iki adım arasında iki ayak yerde, ağırlık yeni basan ayağa geçer
				_ara = ADIM_ARA_DON if _adimtopuk43 and durus and (absf(yaw_hiz) > 0.3 or absf(g.don_kalan()) > 0.1) else ADIM_ARA
				_son_adim = s
				ik_hata[s] = 0.0      # adım sırasındaki ölçüm bayat
			else:
				if _donadim43 and float(adim[s]) < DONADIM_U:
					_adim_tazele(s, H, HQ, duz_y, dt)
				_adim_kare(s, adim[s])
				continue
		# Basan ayağın eğimi (yürüyüşten kalan burun aşağı ya da topuk kalkık duruş) yavaşça evin düzlüğüne iner; ayağın
		# yerdeki doğrultusu (dikey eksende dönüşü) değişmez (yerinde dönmez)
		var hq0: Quaternion = _egim(n_bas[s]) * (HQ[s] as Quaternion)
		# G34d: düzleme düzeltmesi dört karede bir (boşta klibi yavaş; başarım)
		_duz_n[s] = int(_duz_n[s]) - 1
		if int(_duz_n[s]) <= 0:
			_duz_n[s] = 4
			_duz_q[s] = _duzle(s, hq0, n_bas[s], _parmak_dur(s)) * hq0.inverse()
		var hq: Quaternion = (_duz_q[s] as Quaternion) * hq0
		var fark: Quaternion = hq * (q_bas[s] as Quaternion).inverse()
		var tw := Quaternion(0.0, fark.y, 0.0, fark.w)
		if tw.length() > 0.0001 and not bekle[s]:
			var duz: Quaternion = tw.normalized().inverse() * hq
			q_bas[s] = (q_bas[s] as Quaternion).slerp(duz, clampf(dt * 6.0, 0.0, 1.0))
		# (G34c: animasyonun gevşek ayağının kalkışını korumak denendi: iki ayak ağırlık aktarırken birlikte kalkıp denetimde
		# "havada" oluyordu; geri alındı. Leğenin inişini aşağıdaki duruşta erim ayarı sınırlar)
		# G34d: tabanın yere değen noktası (topuk/parmak kökü) yerinde, ayak eğimi düzelirken onun çevresinde döner
		if _taban_ok(s):
			# Duran ayağın dönüşü ve kilit yeri değişmediyse önceki sonuç (başarım: kalabalıkta çoğu kişi duruyor)
			var qb: Quaternion = q_bas[s]
			if not bekle[s] and int(piv[s]) >= 0 and (_dur_q[s] as Quaternion).dot(qb) > 0.999999 and (_dur_p[s] as Vector3) == (p_bas[s] as Vector3):
				hedef[s] = _dur_h[s]
			else:
				hedef[s] = _dayanak(s, qb, 0.0)
				_dur_q[s] = qb
				_dur_p[s] = p_bas[s]
				_dur_h[s] = hedef[s]
		else:
			hedef[s] = p_bas[s]
		hedef_q[s] = q_bas[s]
		zg[s] = (p_bas[s] as Vector3).y - tbs[s]
	# Zemin tazelemesi (kalas kalktı, fıçı kondu, G34b: hendek dolgusu yükseldi): duran ayak 0,3–0,4 sn'de bir; değiştiyse
	# ayak yeni zemine (1,5 m/sn; G34'te 1 sn'de bir ve 0,5 m/sn: 26'da yükselen dolgunun içinde ayak 0,1–0,2 m gömük kalıyordu)
	for s in 2:
		if bas[s] and isin:
			var z := _zemin_tek(s, p_bas[s], duz_y, dt, 0.02 * _ks, 0.3 + randf() * 0.1)
			var zy: float = z[0]
			if absf(zy + tbs[s] - (p_bas[s] as Vector3).y) > 0.012 and absf(zy + tbs[s] - (p_bas[s] as Vector3).y) < 0.3:
				var pb: Vector3 = p_bas[s]
				pb.y = move_toward(pb.y, zy + tbs[s], dt * 1.5)
				p_bas[s] = pb
	# Adım gereği: duran ayak evinden ADIM_D'den uzak, ADIM_ACI'dan çok dönük ya da bacak erimini aşıyor
	_ara -= dt
	if adim[0] >= 0.0 or adim[1] >= 0.0 or _ara > 0.0:
		return
	var en := 0.0
	var en_s := -1
	var ilerliyor := vel.length() > 0.08 * _ks and kalan == Vector3.ZERO
	var hatalar := [0.0, 0.0]
	# G37: gövdenin daha döneceği açı biliniyor (GDeri.don_kalan): ev ve yön dönüşün ilerisinde, öncü ayak baştan oraya basar
	var dk: float = clampf(g.don_kalan(), -DON_ONDE, DON_ONDE)
	if absf(dk) > 0.1 and not ilerliyor:
		var dq := Quaternion(Vector3.UP, dk)
		var H2: Array = [H[0], H[1]]
		for s in 2:
			H2[s] = _root + dq * ((H[s] as Vector3) - _root)
		H = H2
		HQ = [dq * (HQ[0] as Quaternion), dq * (HQ[1] as Quaternion)]
	else:
		dk = 0.0
	# f43: duruştan hemen sonra adım gereği ve hedefi duruş evinden (H hâlâ walk pozunda), hız öngörüsü yok
	var dur_ev := _durtop and _dur_t < DUR_EV_T and _kc != Vector3.INF
	if dur_ev:
		ilerliyor = false
	for s in 2:
		var h: Vector3 = _dur_evi(s, H[s]) if dur_ev else H[s]
		var hata := _xz(p_bas[s], h) / ((ADIM_D_YURU if ilerliyor else ADIM_D) * _ks)
		var aci := ((HQ[s] as Quaternion) * (q_bas[s] as Quaternion).inverse()).get_angle()
		if aci > PI:
			aci = TAU - aci
		if durus:
			# G37: yalnız ayağın yerdeki yönü (düzlenmiş tabanın eğimi adım gereği değil)
			var fa := (HQ[s] as Quaternion) * (q_bas[s] as Quaternion).inverse()
			aci = absf(wrapf(2.0 * atan2(fa.y, fa.w), -PI, PI))
		hata = maxf(hata, aci / ADIM_ACI)
		var T := _pt * (p_bas[s] as Vector3)
		if durus:
			# G37: leğen bacağın düz boyuna göre çözülür; adım gereği yalnız ayağın kalçadan YATAY uzaklığından
			var tl := 1.0
			if kalan != Vector3.ZERO and hata >= 1.0 and hata < SON_TOL and aci < ADIM_ACI and (Vector3((p_bas[s] as Vector3).x - h.x, 0.0, (p_bas[s] as Vector3).z - h.z)).dot(kalan) > 0.0:
				tol[s] = SON_TOL      # son adımın biraz ötesine basmış öndeki ayak yerinde kalır (geri çekilmez)
			tl = tol[s]
			var bosuna: bool = _bosuna44 and kalan == Vector3.ZERO and not ilerliyor and dk == 0.0 and absf(yaw_hiz) < 0.3 \
					and aci < ADIM_ACI and hata < (0.95 if _isb_son else 0.4)
			if not bosuna and (_xz(T, (kalca[s] as Vector3) + _pt.basis * kalan) > float(boy[s]) * DURUS_HD or (kalan == Vector3.ZERO and float(ik_hata[s]) > 0.03 * _ks)):
				hata = maxf(hata, 2.0)
			elif hata >= 1.0:
				hata = hata / tl if hata < tl else hata
		elif (T - (kalca[s] as Vector3)).length() > erim * 0.995 or float(ik_hata[s]) > 0.012 * _ks:
			hata = maxf(hata, 2.0)
		hatalar[s] = hata
		# Eşitte (ikisi de adım istiyor) en son adım atmayan ayak: ayaklar sırayla (biri geride sürünmez)
		if hata > en or (hata >= 1.0 and en >= 1.0 and s != _son_adim and en_s == _son_adim):
			en = hata
			en_s = s
	# G34c DÖNÜŞ SIRASI (inceleme: "dönüşte sol bacak sağın arkasından çaprazlanıyor, dizler içe"): yerinde dönüşte önce
	# dönüş yönündeki ayak dışa açılır, sonra öbürü getirilir, sırayla; eşik düşük (ayak gövdeden çok geri kalmasın).
	# yaw_hiz > 0 sola dönüş
	if (absf(yaw_hiz) > 0.3 or dk != 0.0) and not ilerliyor:
		var lead := sol_s if (dk if dk != 0.0 else yaw_hiz) > 0.0 else 1 - sol_s
		var sira := lead if _son_adim != lead else 1 - lead
		if float(hatalar[sira]) >= DONUS_ESIK:
			en_s = sira
			en = maxf(1.0, float(hatalar[sira]))
		elif float(hatalar[1 - sira]) >= 1.0:
			en_s = 1 - sira
			en = float(hatalar[1 - sira])
	# İŞ BAŞINDA AYAK YERİNDE: kök duruyorken alet sallayan gövdenin dönüşü ayağın evini eşiğin üstüne çıkarıp geri alıyor, ayak her
	# vuruşta yeniden basıyor, gövde de onunla yana gidiyordu (9 Kadri). Gereklilik IS_BEKLE boyunca sürmedikçe adım atılmaz
	if en < 1.0:
		_is_bek = 0.0
	elif _isbek44 and not ilerliyor and dk == 0.0 and absf(yaw_hiz) < 0.3 and g.is_basinda():
		_is_bek += dt
		if _is_bek < IS_BEKLE:
			return
	if en < 1.0:
		bekle = [false, false]
	if en >= 1.0 and en_s >= 0 and _agirlik_bekle(1 - en_s):
		bekle[en_s] = true
		return
	if en >= 1.0 and en_s >= 0:
		# İniş yeri ve açısı hızla öngörülür: yavaş yürüyüşte ayak önde iner (belirgin adım), dönüşte dönüşün ilerisine
		var hq: Quaternion = HQ[en_s]
		var hp: Vector3 = _dur_evi(en_s, H[en_s]) if dur_ev else H[en_s]
		var ho: Vector3 = _dur_evi(1 - en_s, H[1 - en_s]) if dur_ev else H[1 - en_s]
		var yan := Vector3(hp.x - ho.x, 0.0, hp.z - ho.z)
		if absf(yaw_hiz) > 0.3 and dk == 0.0:
			var qy := Quaternion(Vector3.UP, clampf(yaw_hiz * DONUS_T, -0.8, 0.8))
			hq = qy * hq
			# G34b: iniş YERİ de dönüşün ilerisine (kökün çevresinde): yalnız açı öngörülünce ayak eski evine basıyor,
			# gövde dönmeyi sürdürünce öbür ayağın önüne düşüp bacaklar çaprazlanıyordu
			var r := Vector3(_root.x, hp.y, _root.z)
			hp = r + qy * (hp - r)
			yan = qy * yan
		# G34b: ayak kendi yanında ve öbür (basan) ayaktan en az AYRIM uzakta iner (yerinde dönüşte evler kökün çevresinde
		# döndüğü için sağ ayağın yeni evi solun eski yerine düşüyor, ayakkabılar üst üste biniyordu)
		if bas[1 - en_s] and yan.length() > 0.01:
			var yn := yan.normalized()
			var o: Vector3 = p_bas[1 - en_s]
			var ay := Vector3(hp.x - o.x, 0.0, hp.z - o.z).dot(yn)
			var en_az := AYRIM * _ks
			if ay < en_az:
				hp += yn * (en_az - ay)
		var kalkik: bool = (float(_tf_son[en_s]) > 0.0 or bekle[en_s]) and son[en_s] != Vector3.INF      # G37: topuğu kalkık ayak olduğu pozdan adım atar
		bekle[en_s] = false
		# Bacağın eriminden çıkan basılı ayak görüntüde zaten çekilip kalkmıştır (_durus_pel); adım eski kilit yerinden başlayınca
		# ayak tek karede oraya sıçrıyordu (duran Fatih'in geride kalan ayağı 20 cm, 54°). GDERI_ADIMGOR0=1: eskisi
		if not _adimgor0 and not kalkik and son[en_s] != Vector3.INF:
			kalkik = (son[en_s] as Vector3).distance_to(p_bas[en_s]) > 0.01 * _ks
		_adim_baslat(en_s, son[en_s] if kalkik else p_bas[en_s], son_q[en_s] if kalkik else q_bas[en_s], hp, hq, duz_y, Vector3.ZERO if dur_ev or kalan != Vector3.ZERO else vel * ONDE_T)
		# G34b: adım bu karede başlar (ayak bu karede kalkar): erime yetişemeyen ya da dönen ayak bir kare daha yerde
		# kalınca IK onu yerde sürüklüyordu (düşük kare hızında 0,2 sn'lik tek karede 30 cm kayma)
		if adim[en_s] >= 0.0:
			_adim_kare(en_s, clampf(dt / float(adim_t[en_s]), 0.0, 0.5))


## G43 DÖNÜŞ ADIMI TAZELENİR (10a Nihat, 0,3 sn ayak çakılı, sonra bacaklar çapraz): sahne kökü yumuşatarak döndürünce (lerp_angle)
## ilk adım atılırken dönüşün yalnız ilk 15°'si biliniyordu; ayak oraya basıyor, gövde 50-90° daha dönüyordu. Havadaki ayağın
## ineceği yer gövdenin o an daha döneceği açıya göre güncellenir. GDERI_DONADIM0=1: eskisi
static var _donadim43 := not OS.has_environment("GDERI_DONADIM0")
const DONADIM_U := 0.75

func _adim_tazele(s: int, H: Array, HQ: Array, duz_y: float, dt: float) -> void:
	var dk: float = clampf(g.don_kalan(), -DON_ONDE, DON_ONDE)
	if absf(dk) < 0.1 or (vel.length() > 0.08 * _ks and kalan == Vector3.ZERO):
		return
	var dq := Quaternion(Vector3.UP, dk)
	var h: Vector3 = _root + dq * ((H[s] as Vector3) - _root)
	if bas[1 - s]:
		var ho: Vector3 = _root + dq * ((H[1 - s] as Vector3) - _root)
		var yan := Vector3(h.x - ho.x, 0.0, h.z - ho.z)
		if yan.length() > 0.01:
			var yn := yan.normalized()
			var o: Vector3 = p_bas[1 - s]
			h += yn * maxf(0.0, AYRIM * _ks - Vector3(h.x - o.x, 0.0, h.z - o.z).dot(yn))
	if _xz(h, a_son[s]) < 0.02 * _ks:
		return
	var tz := _taban_zemin(h, duz_y, s)
	var tp: Vector3 = tz[0]
	var w := 1.0 - exp(-dt * 18.0)
	a_son[s] = (a_son[s] as Vector3).lerp(Vector3(tp.x, float(tz[1]) + tbs[s], tp.z), w)
	n_bas[s] = tz[2]
	yaw_ek[s] = float(tz[3])
	a_qb[s] = (a_qb[s] as Quaternion).slerp(_duzle(s, _yawq(s) * _egim(tz[2]) * dq * (HQ[s] as Quaternion), tz[2], _parmak_dur(s)), w)


## G43 ADIMDA TOPUK: yerinde adımda (dönüş, toplanma) ayak düz tabanla havalanıp yere paralel süzülüyor, düz tabanla iniyordu
## (kör tur 2: 10a Nihat, 13:city, 31o çocuk: "adımdan çok yerinde çevrilme"). Önce topuk kalkar, parmak ucu ADT_U0'a dek yerde
## dönme noktasıdır; öne inen ayak topukla, yana/geriye inen parmak köküyle basar. Yol bileğin değil parmak ucunun yoludur, yükseklik
## tabanın en alçak noktasından ölçülür. GDERI_ADIMTOPUK0=1: eskisi
static var _adimtopuk43 := not OS.has_environment("GDERI_ADIMTOPUK0")
const ADT_U0 := 0.16
const ADT_KALK := 0.35         # rad, topuğun kalkışı (20°)
const ADT_ONE := 0.16          # rad, öne inişte burun yukarı
const ADT_GERI := 0.1          # rad, geriye/yana inişte burun aşağı
## HAVADAKİ AYAK İNER: yürürken/koşarken durulunca havada kalan ayak yerden kalkan ayağın yayıyla (0,28 sn, 3-5 cm daha yukarı)
## iniyordu: önünde birkaç santim varken 0,3 sn asılı kalıyor, kişi tek ayağının parmak ucunda bekliyordu (28o Urban). Yay ayağın
## bulunduğu yükseklik kadar kısalır, süre kalan yola göre; hızla başlar. GDERI_INERAYAK0=1: eskisi
static var _inerayak43 := not OS.has_environment("GDERI_INERAYAK0")
const INER_AZ := 0.45
var adim_t := [ADIM_T, ADIM_T]
var _adt := [null, null]       # [yerden mi, kalkış açısı, iniş açısı, taban açıklığı, parmak ucunun kalkıştaki yeri, tabanın kalkıştaki yüksekliği]

## G43 EĞİMDE TABAN: tabanın yüksekliği ve eğikliği yatay düzlemden ölçülüyordu; yokuşa bakan ayakta en alçak nokta topuk olduğundan
## topuk kalkıp burun inince burun topuğun yüksekliğine çekiliyor, yokuşun 5-9 cm içinden geçiyordu (adım; duran kişinin arka ayağı
## da iki kare arasında yerin içine girip çıkıyordu). Açıklık, topuk uzatma ve topuk sınırı artık ayağın altındaki eğik yüzeyden. GDERI_EGIMTABAN0=1: eskisi
static var _egimtaban43 := not OS.has_environment("GDERI_EGIMTABAN0")

static func _dip_n(vs: Array, n: Vector3) -> float:
	var en := INF
	for v: Vector3 in vs:
		en = minf(en, v.y - _egim_y(n, v))
	return en


func _adt_kur(s: int, yerden: bool, n0 := Vector3.UP) -> void:
	_adt[s] = null
	adim_t[s] = ADIM_T
	if not (_adimtopuk43 and durus) or not _taban_ok(s):
		return
	var v0 := _taban_v(s, a_qa[s])
	var yol := (a_son[s] as Vector3) - (a_bas[s] as Vector3)
	var cikis := maxf(0.0, yol.y) * 0.5
	yol.y = 0.0
	var d := yol.length() / _ks
	var don := absf(wrapf(_ayak_yon(s, a_qb[s]) - _ayak_yon(s, a_qa[s]), -PI, PI))
	var y1 := _ayak_yon(s, a_qb[s])
	var ileri := yol.normalized().dot(Vector3(sin(y1), 0.0, cos(y1))) if d > 0.01 else 0.0
	var buyuk := clampf(d / 0.18 + don * 0.5, 0.35, 1.0)
	if not _egimtaban43:
		n0 = Vector3.UP
	elif not yerden:
		n0 = n_bas[s]      # havadaki ayak: inilecek yüzey
	var h0 := (a_bas[s] as Vector3).y + _dip_n(v0, n0)
	var yay := clampf(d * 0.25 + don * 0.03, 0.03, 0.05) * _ks + cikis
	if not yerden and _inerayak43:
		var yuk := maxf(0.0, h0 - ((a_son[s] as Vector3).y - tbs[s]))
		yay = maxf(0.0, yay - yuk)
		adim_t[s] = ADIM_T * clampf(maxf(d / 0.3, yuk / _ks / 0.12), INER_AZ, 1.0)
	_adt[s] = [yerden, ADT_KALK * buyuk if yerden else 0.0, lerpf(ADT_GERI, -ADT_ONE, clampf(ileri * 0.5 + 0.5, 0.0, 1.0)) * buyuk,
		yay, (a_bas[s] as Vector3) + (v0[v0.size() - 1] as Vector3), h0, n0]


func _adt_kare(s: int, u: float) -> void:
	var a: Array = _adt[s]
	var u0 := ADT_U0 if a[0] else 0.0
	var e := smoothstep(u0, 1.0, u) if a[0] or not _inerayak43 else sin(u * PI * 0.5)
	var qf: Quaternion = (a_qa[s] as Quaternion).slerp(a_qb[s], e)
	var yon := _ayak_yon(s, qf)
	var eg := float(a[1]) * smoothstep(0.0, 0.24, u) * (1.0 - smoothstep(0.32, 0.72, u)) \
			+ float(a[2]) * smoothstep(0.5, 0.8, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var q := Quaternion(Vector3(cos(yon), 0.0, -sin(yon)), eg) * qf
	var v1 := _taban_v(s, a_qb[s])
	var n0: Vector3 = a[6]
	var n1: Vector3 = n_bas[s] if _egimtaban43 else Vector3.UP
	var n := n0.lerp(n1, e).normalized()
	var dip1 := _dip_n(v1, n1)
	var vs := _taban_v(s, q)
	var dip := _dip_n(vs, n)
	var son1: Vector3 = a_son[s]
	var p: Vector3 = (a[4] as Vector3).lerp(son1 + (v1[v1.size() - 1] as Vector3), e) + (a_yan[s] as Vector3) * sin(PI * e) - (vs[vs.size() - 1] as Vector3)
	var y1 := son1.y - tbs[s]
	var bas0: Vector3 = a_bas[s]
	zg[s] = lerpf(float(a[5]) + _egim_y(n0, p - bas0), y1 + _egim_y(n1, p - son1), e)
	p.y = float(zg[s]) + float(a[3]) * sqrt(maxf(sin(PI * clampf((u - u0) / (1.0 - u0), 0.0, 1.0)), 0.0)) - dip + (son1.y - (y1 - dip1)) * e
	hedef[s] = p
	hedef_q[s] = q


## G43 ARKA AYAK BEKLER: kök durunca öndeki ayak basar basmaz arka ayak kalkıyordu; kalça hâlâ basan ayağın 20-31 cm gerisinde
## yaklaşırken kişi tek ayakla geriye yaslı kalıyordu (kör tur 2: 10a yeniçeri "geriye oturur gibi"). Arka ayağın parmak ucu, kalça
## basan ayağa BEKLE_GERI kadar yaklaşana ya da gövdenin yolu bitene dek yerde. GDERI_BEKLE0=1: eskisi
static var _bekle43 := not OS.has_environment("GDERI_BEKLE0")
const BEKLE_GERI := 0.08
const BEKLE_YOL := 0.03
var bekle := [false, false]      # topuğu kalkık bekleyen arka ayak (düzleşmez)
var par_q: Array = [null, null]  # beklerken parmağın itişteki bükülü dönüşü
var par_w := [0.0, 0.0]          # ağırlığı: beklerken 1, sonra 0,15 sn'de söner

## GDeri duruşta parmağı dinlenmeye çekerken sorar: bekleyen ayağın parmağı bükülü kalır (düzelen parmak ucu 2,7 cm zemine girip
## sürünüyordu)
func parmak_bekle(s: int, q: Quaternion, dt: float) -> Quaternion:
	if par_q[s] == null:
		return q
	par_w[s] = 1.0 if bekle[s] else move_toward(float(par_w[s]), 0.0, dt / 0.15)
	if float(par_w[s]) <= 0.0:
		par_q[s] = null
		return q
	return q.slerp(par_q[s], float(par_w[s]))


func _agirlik_bekle(basan: int) -> bool:
	if not _bekle43 or not durus or not bas[basan] or not bas[1 - basan] or kalan.length() < BEKLE_YOL * _ks:
		return false
	return ((p_bas[basan] as Vector3) - _kc).dot(kalan.normalized()) > BEKLE_GERI * _ks


## Yordamsal adımın u anındaki (0..1) hedefi
func _adim_kare(s: int, u: float) -> void:
	adim[s] = u
	if _adt[s] != null:
		_adt_kare(s, u)
		return
	var e := smoothstep(0.0, 1.0, u)
	var p: Vector3 = (a_bas[s] as Vector3).lerp(a_son[s], e)
	# Dolgun kavis (kalkış ve inişte hızlı yükselir): ayak yatayda giderken yerde sürünmez
	p.y += float(a_h[s]) * sqrt(maxf(sin(PI * u), 0.0))
	# G34b: yol öbür ayağın yanından geçiyorsa dışa doğru yay (dönüşte bacaklar çaprazlanmasın)
	p += (a_yan[s] as Vector3) * sin(PI * e)
	hedef[s] = p
	hedef_q[s] = (a_qa[s] as Quaternion).slerp(a_qb[s], e)
	zg[s] = lerpf((a_bas[s] as Vector3).y, (a_son[s] as Vector3).y, e) - tbs[s]


static var _adimgor0 := OS.has_environment("GDERI_ADIMGOR0")

func _adim_baslat(s: int, p0: Vector3, q0: Quaternion, h: Vector3, hq: Quaternion, duz_y: float, onde: Vector3) -> void:
	var tz := _taban_zemin(h + onde, duz_y, s)
	var tp: Vector3 = tz[0]
	var p1 := Vector3(tp.x, float(tz[1]) + tbs[s], tp.z)
	if kip == 1 and p0.distance_to(p1) < 0.03 * _ks and q0.angle_to(_egim(tz[2]) * hq) < ADIM_ACI * 0.5:
		# Gidilecek yer bastığı yer (ev boşlukta, ayak kenara çekildi): adım yok, bir süre bekler
		bas[s] = true
		p_bas[s] = p0
		_ara = 0.25      # G34c: 1 sn'lik bekleme açılışta yanlış evde 1 sn duruş bırakıyordu
		return
	tol[s] = 1.0
	var n0: Vector3 = n_bas[s]
	a_bas[s] = p0
	a_son[s] = p1
	a_qa[s] = q0
	yaw_ek[s] = float(tz[3])
	a_qb[s] = _duzle(s, _yawq(s) * _egim(tz[2]) * hq, tz[2], _parmak_dur(s))
	piv[s] = -1
	n_bas[s] = tz[2]
	# Kısa adım alçak, uzun adım ve basamak yüksek kalkar
	var d := _xz(p0, p1)
	var don := q0.angle_to(a_qb[s] as Quaternion)
	a_h[s] = clampf(d * 0.45 + don * 0.06, 0.06 * _ks, ADIM_H * _ks) + maxf(0.0, p1.y - p0.y) * 0.5
	# G34b: öbür ayak yola 16 cm'den yakınsa yol dışa doğru eğilir (dönüşte adım öbür bacağın önünden/içinden geçiyordu)
	a_yan[s] = Vector3.ZERO
	if bas[1 - s] and d > 0.02 * _ks:
		var o: Vector3 = p_bas[1 - s]
		var ab := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
		var t := clampf(Vector3(o.x - p0.x, 0.0, o.z - p0.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var en_yakin := Vector3(p0.x, 0.0, p0.z) + ab * t
		var uz := Vector3(en_yakin.x - o.x, 0.0, en_yakin.z - o.z)
		var esik := 0.16 * _ks
		if uz.length() < esik and t > 0.05 and t < 0.95:
			var yon := uz.normalized() if uz.length() > 0.001 else Vector3.UP.cross(ab).normalized()
			a_yan[s] = yon * (esik - uz.length())
	adim[s] = 0.0
	_adt_kur(s, bas[s], n0)
	bas[s] = false
	zg[s] = p0.y - tbs[s]


## IK sonrası: bu karenin hedefi bir sonraki kareye (kip geçişi, adımın başlangıcı)
func bitir() -> void:
	for s in 2:
		son[s] = hedef[s]
		son_q[s] = hedef_q[s]
		if _kalkgec43 and kip == 1 and _taban_ok(s):
			_parmak_son[s] = g.skel.get_bone_pose_rotation(int((_off[s] as Array)[1]))


## G34b DİZ YÖNÜ (inceleme: "dönüşün başında dizler birbirine yaklaşıyor"): yerinde dönüşte basan ayak dünyada sabit,
## kalça döner; diz animasyonun (kalçaya bağlı) düzleminde kalınca ayak dışa, diz içe bakıyordu. Diz, ayağın hedef
## dönüşü ile animasyondaki dönüşü arasındaki dikey eksen farkı kadar döndürülür (diz ayağın baktığı yöne). İskelet
## uzayında: diz = uyluk doğrultusu (animasyon), q_hedef/q_anim ayak kemiğinin dönüşleri. Fark küçükse ZERO (IK'nın
## kendi düzlemi).
func diz_yonu(diz: Vector3, q_hedef: Quaternion, q_anim: Quaternion) -> Vector3:
	var f := q_hedef * q_anim.inverse()
	var tw := Quaternion(0.0, f.y, 0.0, f.w)
	if tw.length() < 0.0001:
		return Vector3.ZERO
	tw = tw.normalized()
	var a := tw.get_angle()
	if a > PI:
		a = TAU - a
	if a < 0.06:
		return Vector3.ZERO
	# Diz ayağın dönüşünün yarısı kadar döner (tamamı: içe dönük kalan ayakta diz içe düşüp bacaklar X oluyordu)
	return (Quaternion.IDENTITY.slerp(tw, DIZ_PAY) * diz) * 20.0


## Ayağın dikey eksendeki dönüşünden dize düşen pay (diz_yonu'nun dönüşü; GDeri._diz_yon bütün bacağı bununla döndürür)
func diz_burgu(q_hedef: Quaternion, q_anim: Quaternion) -> Quaternion:
	var f := q_hedef * q_anim.inverse()
	var tw := Quaternion(0.0, f.y, 0.0, f.w)
	return Quaternion.IDENTITY if tw.length() < 0.0001 else Quaternion.IDENTITY.slerp(tw.normalized(), DIZ_PAY)


const DIZ_PAY := 0.6


## G34b AYAK BOYU (inceleme: merdivende "basan ayak basamak kenarında/üstünde"): bilekten burun ucuna ve topuğa yatay
## uzaklık (iskelet/model birimi), modelin derili ağından ölçülür: sol ayak ve parmak kemiğine > 0,5 ağırlıklı köşeler,
## dinlenme pozunda (bağ pozu → kemiğin dinlenmesi), ayağın önü (bilek → parmak kökü) doğrultusunda. Model başına bir
## kez (önbellek). Ölçülemezse [] (sabit BURUN/TOPUK).
static var _boy_onbellek := {}

static func ayak_olcu(sk: Skeleton3D, anahtar := "") -> Array:
	if anahtar != "" and _boy_onbellek.has(anahtar):
		return _boy_onbellek[anahtar]
	var sonuc: Array = []
	var fi := sk.find_bone("L_Foot")
	var ti := sk.find_bone("L_ToeBase")
	var ci := sk.find_bone("L_Calf")
	if fi >= 0 and ti >= 0:
		var fr := sk.get_bone_global_rest(fi)
		var tr := sk.get_bone_global_rest(ti)
		var ileri := Vector3(tr.origin.x - fr.origin.x, 0.0, tr.origin.z - fr.origin.z)
		if ileri.length() > 0.001:
			ileri = ileri.normalized()
			var en := -1e9
			var az := 1e9
			var alt := 1e9
			for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
				var skin := mi.skin
				if skin == null or mi.mesh == null:
					continue
				# Bağ indeksi → bu iki kemikten biri mi
				var bag := {}
				for b in skin.get_bind_count():
					var bn := skin.get_bind_name(b)
					var bi := sk.find_bone(bn) if bn != "" else skin.get_bind_bone(b)
					if bi == fi or bi == ti or (bi == ci and ci >= 0):
						bag[b] = bi
				if bag.is_empty():
					continue
				for si in mi.mesh.get_surface_count():
					var ar := mi.mesh.surface_get_arrays(si)
					var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
					var bs = ar[Mesh.ARRAY_BONES]
					var ws = ar[Mesh.ARRAY_WEIGHTS]
					if bs == null or ws == null or vs.is_empty():
						continue
					var k := int(bs.size() / vs.size())
					for vi in vs.size():
						var w := 0.0
						var b0 := -1
						for j in k:
							var bb := int(bs[vi * k + j])
							if bag.has(bb) and float(ws[vi * k + j]) > 0.0:
								if bag[bb] != ci:
									w += float(ws[vi * k + j])
								if b0 < 0:
									b0 = bb
						if b0 < 0:
							continue
						var p: Vector3 = sk.get_bone_global_rest(bag[b0]) * (skin.get_bind_pose(b0) * vs[vi])
						# G34c: ayak kemiğine < 0,5 ağırlıklı köşe de bileğin altındaysa ve yatayda bileğe 0,2 birimden yakınsa ayağındır
						# (çizmenin topuğu baldıra derili: asker çizmesi ölçüden 3–4 cm uzun, merdivende topuk boşta kalıyordu)
						if w < 0.5 and (p.y > fr.origin.y - 0.01 or Vector2(p.x - fr.origin.x, p.z - fr.origin.z).length() > 0.2):
							continue
						var d := p - fr.origin
						var x := d.x * ileri.x + d.z * ileri.z
						en = maxf(en, x)
						az = minf(az, x)
						alt = minf(alt, p.y)
			if en > -1e8:
				sonuc = [en, -az, fr.origin.y - alt]
	if anahtar != "":
		_boy_onbellek[anahtar] = sonuc
	return sonuc


## Dünya hedefleri (GDeri IK'sı için)
func hedef_w(s: int) -> Vector3:
	return _pt * (hedef[s] as Vector3)


func hedef_qw(s: int) -> Quaternion:
	return _pq * (hedef_q[s] as Quaternion)

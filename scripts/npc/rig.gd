class_name Rig
extends RefCounted
## Yordamsal karakter animasyonu (Person, Hikmet, Soldier ortak).
## Yürüme hızı konumun kareler arası değişiminden ölçülür: tween'le taşınan (uçan, yürütülen) karakterler
## de kendiliğinden yürür. Boşta nefes, bakınma, göz kırpma; konuşurken baş sallama ve kol jestleri.
## emote() tepki animasyonlarını oynatır; o sırada ve lock > 0 iken uzuvlara dokunulmaz.

const Evre := preload("res://scripts/veri/evre.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")

var owner: Node3D
var body: Node3D
var head: Node3D
var arm_l: Node3D
var halay_offset := 0.0      # halayda/alkışta ritim kayması (herkes aynı vuruşta ama kıpır kıpır)
var halay_bpm := 104.0
## Halayın ortak vuruşu (rad): sahnenin saati (level/halay_el.gd) sürer, herkes aynı vuruşta basar; hız değişince vuruş kesilmez.
## Saat yoksa (15: tek başına oynayan Hikmet) kişi kendi vuruşunu biriktirir. Önceden herkes kendi rastgele _t'siyle oynuyordu
static var halay_faz := 0.0
static var halay_kare := -99
var _hfaz := -1.0

func _halay_vurus(delta: float) -> float:
	if Engine.get_process_frames() - halay_kare <= 2:
		_hfaz = halay_faz
	else:
		if _hfaz < 0.0:
			_hfaz = _t * TAU * halay_bpm / 60.0 * 0.5
		_hfaz += delta * TAU * halay_bpm / 60.0 * 0.5
	return _hfaz

var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D        # isteğe bağlı eklemler (CharKit): diz ve dirsek
var knee_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var eyes: Node3D          # isteğe bağlı: göz kırpma
var brows: Node3D         # isteğe bağlı: kaş
var arm_rest_z := 0.1     # kolların gövdeden açıklığı (dinlenme)
var lock := 0
## Sokak gözü (scripts/street_eye.gd): bu kadar saniye oyuncuya bakar (uzaktan da; baş omuz üstünden döner, gövde dönmez)
var stare_t := 0.0
var bak_yer := Vector3.INF      # stare_t sürerken oyuncu yerine bakılan dünya noktası (scripts/npc/sohbet.gd her 0,12 sn'de yazar)
## Konuşanın o andaki söz vurgusu (0-1; tepe vurgulu hecede). Yüz katmanı okur (kaş). Konuşmayanda 0
var vurgu := 0.0
## Bekleyen baş onayları: [kalan gecikme (sn), güç (rad)]; başı _konus_bas katmanı oynatır
var _onaylar: Array = []
var _jyer := randf()            # süren jestin yeri: 0 içte ve yüksek, 1 alçak ve dışa açık (KonusGovde.YER_*); başladığı an
var _jyer_b := -1e9
var _jgez := Vector3.ZERO      # tutulan elin o anki kayması (KonusGovde.GEZ)
var _jgez_t := 0.0
## KONUŞMA BAŞI (ortak parça konus_govde.gd, Bas): bas_ek = vurgu ve onay inişi (rad, başın kendi uzayında; GDeri iki katmanda da ekler)
const UzakSira := preload("res://scripts/npc/kisi_sirasi.gd")
const KonusGovde := preload("res://scripts/npc/konus_govde.gd")
var bas_ek := Vector3.ZERO
var _kb: KonusGovde.Bas = null


## Kilitsiz küçük baş sallama (dinleyenin "evet"i): guc rad (0,08-0,15), gecikme sn. Kolu, işi ve kilidi etkilemez
func onay(guc := 0.11, gecikme := 0.0) -> void:
	if _onaylar.size() < 3:
		_onaylar.append([maxf(gecikme, 0.0), clampf(guc, 0.0, 0.2)])


## Her kare bir kez: konuşanın ya da onaylayanın başı ilerler (yay iki kez yürümez)
func _konus_bas(delta: float, talking: bool) -> void:
	if not KonusGovde.KONUS_BAS or head == null:
		_onaylar.clear()
		return
	if not talking and _onaylar.is_empty() and (_kb == null or not _kb.suruyor) and (stare_t <= 0.0 or not KonusGovde.JEST_TUR):
		vurgu = 0.0
		bas_ek = Vector3.ZERO
		return
	if _kb == null:
		_kb = KonusGovde.Bas.new(self)
	_kb.adim(delta, talking)


## Konuşan başın yazıldığı yer (ayakta, atlı, kolları tutulan); eskiden beş ayrı sinüs kopyasıydı
func _konus_bas_yaz(delta: float) -> void:
	if not KonusGovde.KONUS_BAS or _kb == null:
		head.rotation = head.rotation.lerp(Vector3(sin(_t * 5.2) * 0.07, sin(_t * 1.3) * 0.12, sin(_t * 2.1) * 0.04), clampf(delta * 4.0, 0.0, 1.0))
		return
	head.rotation = _kb.yaz(head.rotation)
	if not model_kol:
		head.rotation += bas_ek      # modelsiz bebekte ek katman yok


## Kendi bakışını kuran yerler için yalnız söz payı (öbek, yana yatış, kaçış). Rig.update'i yürümeyen kişide burada ilerler
func konus_bas_payi(delta: float) -> Vector3:
	if not KonusGovde.KONUS_BAS:
		return Vector3(sin(_t * 5.2) * 0.05, sin(_t * 1.3) * 0.05, 0.0)
	if _kb == null or _kb.kare < Engine.get_process_frames() - maxi(1, UzakSira.ara):
		_konus_bas(delta, true)
	return _kb.ek


var speed := 0.0
## Sürekli iş hareketi: "" (yok), "sit" (tabureye), "sit_ground" (yere bağdaş), "stir" (kazan karıştırır),
## "hammer" (çekiç), "chop" (doğrar), "write" (yere oturmuş yazar), "paint" (fırça), "carry" (önünde yük; yürürken de),
## "dig" (bel/kürekle kazar), "sweep" (süpürür), "saw" (testere) — aleti Person/Soldier.give_tool verir (yayma P0),
## "whittle" (taburede oturur, sol elde sopa, sağ elde bıçak: sopayı kendinden dışarı doğru yontar; Person araçları verir).
## Konuşurken el işleri durur (oturuşlar sürer), konuşma bitince devam eder.
var activity := ""
## G37: ayakta belden öne eğilme (rad) ve kalçanın alçalması (m); modelde GDeri._bel_egil çizer, bebeğin gövdesi dik kalır
var bel_egim := 0.0
var bel_cok := 0.0
## Donuk duruşun (STATIC_POSES) bu kişiye özel hâli, aynı sırayla 10 sayı (+ istenirse gövdenin y ve z yeri). Boşsa tablo
var poz_ek: Array = []
## Kalkan başın üstünde (ok yağmuru): 0 yok, 1 sol kol (sağ el serbest: kova), 2 iki kol. Yürürken de sürer.
var shield_up := 0
## W20 FX-F ANİ DÖNÜŞ: GDeri'nin gövdeye (body) yazdığı dikey eksen farkı (rad): kişinin kökü tek karede dönünce gövde
## (model ve eldeki eşyalar) eski yönden doğal hızla döner (GDeri._donus_yumusat). _set_xz gövdede bu farkı korur (0 iken
## davranış eskisi; GDERI_FXF0=1 iken hep 0)
var yaw_ofs := 0.0
## Kürek evresi (0..1, 0 = pala suya girer), "row" işi için; -1 ise kendi temposuyla çeker, ROW_REST ise kürek
## başında dinlenir (kayık durgun). Kürek tutan kürekçinin kollarını ve küreği OarGrip yönetir.
var row_phase := -1.0
const ROW_REST := -2.0
## El feneri tutan sağ kol (Person.equip("flashlight")): kol öne uzanmış, fener ileri ve biraz aşağı yanar; yürürken,
## dururken ve konuşurken kol yerinde kalır (yalnız sol kol sallanır ve jest yapar).
var beam_arm := false

var _t := 0.0
var _last_pos := Vector3.INF
var _dt := 1.0 / 60.0      # son update'in süresi (sn)
var _hiz_dt := 0.0         # son hız ölçümünden bu yana geçen süre
var _walk_phase := 0.0
var _blink_t := 2.0
var _eyes_shut := 0.0
var _look_t := 1.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _gesture_t := 0.0
var _gesture := Vector4.ZERO      # sağ kol x, sağ kol z, sol kol x, sol kol z
var _gesture_el := Vector2.ZERO   # model jestinde dirsekler (sağ, sol)
## 0.99.138 (sahibi: "kollar açık, A-pozunda"): kişiye GDeri modeli giydirildi. Bebeğin konuşma jestleri iri, yuvarlak
## gövdesi için kolları yana açıyordu (0,6 rad); ince modelde aynı açı kolları T/A pozuna kaldırıyordu. Modelde jestler
## elleri gövdenin önüne getirir: kol az açılır, dirsek bükülür (JEST_MODEL).
var model_kol := false
## Koltuğun altında eşya (Person.tuck): sol kol gövdeye yakın, hafif açık (eşyanın kalınlığı kadar), ön kol biraz önde;
## yürürken az sallanır, konuşurken jest yalnız sağ kolla
var tuck_l := false
const TUCK_Z := 0.16
const TUCK_EL := -0.55
## Model jestleri: [sağ kol x, sağ açılma, sol kol x, sol açılma, sağ dirsek, sol dirsek, sağ burulma, sol burulma,
## sağ avuç, sol avuç]. Açılma dinlenme açıklığının (arm_rest_z) üstüne, dışa +: GDeri dinlenme açıklığını geri aldığından
## modelde kolun gövdeden açılması budur (her sınıfta aynı). Burulma üst kolun kendi ekseninde (dışa +: ön kol dışa açılır),
## avuç ön kol ekseninde (+: avuç yukarı); ikisini GDeri uygular (bebekte karşılıkları yok).
## 0.99.144 (17 Nihat, "penguen": dirsekler gövdeye yapışık, ön kollar bel hizasında ileri, bilek geriye bükük, el kalçada):
## eski z mutlaktı; dinlenme açıklığı geri alınınca kol gövdeye dönüyor, _kol_sark kalanı da içe çekiyordu (Nihat'ta üst kol
## 9-22° içe, dirsek göğsün önünde gövdeye yapışık); 1,1 rad bükük dirsek ön kolu bel hizasında ileri uzatıyordu. Şimdi üst
## kol 13-20° açık ve biraz önde, bilek düz, avuç yukarıya dönük; jest yapmayan kol gevşek sarkar. Jest yapan ön kol dışa
## 25-50° açılır (burulma): öne açılınca (dışa ≤ 25°) sağ kol 3/4 kameraya doğru uzanıyor, el ön kolsuz kalçada görünüyordu
## (17 ve 10a 1on34 karelerinin "tabanca eli"; Nihat'ta sağ ön kolun 3/4'ten görünen boyu 0,12-0,21 → 0,47-0,54).
## inceleme13 (43o Fatih yandan, iki ajan 4/5: "iki kol uyurgezer gibi kaskatı ve paralel öne uzanmış"): iki elli jestler
## (1 ve 4) ayna gibi simetrikti; şimdi sağ kol önde ve daha bükük, sol daha yanda ve alçak.
## inceleme14 (43o Fatih konuşurken, iki ajan 5–6/10 ve sahibi: "eli çok açık"; "A-pozu, kollar açık ve kaskatı"): üst kol
## 13–16° açık, ön kol 20° dışa burulmuş, avuç 50° yukarıydı: ön kol yatay dışarı uzanıyor, el omuz genişliğinin dışında avuç
## yukarı "tepsi sunar" gibi duruyordu (ölçü: avucun yukarı bileşeni 0,58–0,84). Şimdi üst kol 7° açık ve önde, dirsek 70°,
## ön kol gövdenin önünde, avuç içe-yukarı çapraz (Fatih'te yukarı bileşen 0,1–0,25). Soldaki dirsek değeri sağdakinden
## 0,2 rad büyük: aynı bebek bükümünde modelin bu dirseği 15–25° az bükülüyor (aktarımda; Fatih 71°/96°, Nihat 83°/96°).
## k22 (43o Fatih konuşurken, uzak kol 3/4'ten yine "açık"): ön kollar dümdüz öne uzanıyordu; el, omuz yarı genişliğinin
## 1,35–1,85 katı dışarıdaydı (sarkan elinki 1,6–1,7: kaftanın kalçası), 3/4 açıdan uzak el gövdenin dışında kalıyordu.
## Şimdi ön kol üst kol ekseninde 23–40° içe dönük (burulma eksi), dirsek biraz daha bükük ve kol daha az önde: jest yapan
## el gövdenin önünde, omuz çizgisinin içinde (0,5–1,0), omuzdan 0,33–0,41 m önde, göğüs-bel hizasında; avuçlar
## birbirine bakar. Öne-yana gösterme (eski 3) kaldırıldı: konuşmada rastgele seçilince eli gövdeden uzağa atıyordu.
## inceleme15 (43o Fatih konuşurken, iki ajan ve sahibi: "eli çok açık", eller "uyurgezer gibi önde"): üst kol öndeydi (x
## eksi) ve eller omuzdan 0,32–0,41 m önde, göğüs-yaka hizasındaydı. Şimdi üst kol gövdenin yanında (x artı), dirsek bükük:
## ön kol öne ve içe, el göğsün altında-bel önünde (omuzdan 0,20–0,31 m önde, 0,27–0,41 m aşağıda). Avuç dönüşü modele göre
## ayrıca (GDeri.JEST_AVUC: Fatih'in avucu dinlenmede öbür modellerden ~25° ters yuvarlanmış).
const JEST_MODEL_TEMEL := [
	[0.05, 0.08, -0.06, 0.04, -1.45, -0.35, -0.85, 0.0, 0.42, 0.1],     # sağ el göğsün altında açıklar, sol kol gevşek
	[0.08, 0.08, 0.13, 0.12, -1.4, -1.6, -0.75, -0.65, 0.42, 0.32],     # iki el bel önünde (asimetrik)
	[-0.06, 0.04, 0.1, 0.1, -0.35, -1.65, 0.0, -0.7, 0.1, 0.42],       # sol el göğsün altında açıklar
	[0.0, 0.08, -0.06, 0.04, -1.55, -0.35, -0.7, 0.0, 0.28, 0.1],       # sağ el biraz yüksekte vurgular
	[0.1, 0.1, 0.14, 0.14, -1.3, -1.45, -0.75, -0.55, 0.32, 0.26],      # küçük, eller bel önünde (asimetrik)
	# W19K2 (plan adım 5; W18C: sözlük fiilen tek poz, 0 ile 3 aynı avuç-yukarı sunma, 1 ile 4 aynı): konuşma planının
	# (_jplan_obekler) sözlüğü 5-10 (8-10: 0-2'nin plan sürümleri); eski rastgele seçici (JEST_SECIM, 0-4) ve jest_kare
	# tanısı 0-4'ü AYNEN kullanır. Ölçüler (tests/_w19k2 poz_yer.py, bilek omza göre; el_kam.gd pozlar= AV_ICINDE):
	# - Kesme pozları burulma -0,45/-0,4 ile bileği omuz çizgisinin yalnız 2-10 cm içine götürüyordu (W18CV); içe burulma
	#   -0,7/-0,65 eli gövdenin önünde tutar (hedef: omuz çizgisinin >= 8 cm içi, <= 0,27 m önde).
	# - Sol kol x 0,1-0,13'te Fatih'in sol bileği omuzdan 0,28-0,31 m öndeydi (sonra_a1/a6): sol üst kol geride (0,2).
	# - Eski dirsek/açılmayla (0: -1,45/0,08) cübbeli kişilerde el karın önünde cübbenin içinde (theodoros %100 / 3,8 cm,
	#   osm_ulema %98 / 10 cm). Dirsek -1,75'te ön kol içe döner, el orta çizgide göğse değer (av/k2): bunun yerine açılma
	#   0,12-0,2 (el gövdenin önünde, yanda) ve dirsek -1,55/-1,7 (sol dirsek modelde az bükülür, yukarıdaki not).
	#   Sol açılma 0,22-0,26'da theodoros temiz ama Fatih'in bileği omuz çizgisinin 5-6 cm içinde: 0,12-0,16 (sonra_a8).
	# W19K2 tur 1 (çürütücü k2v1 poz.py, ağırlık >= 0,9 kareleri): Fatih'in bileği 7/9/10 sol ve 8 sağda 0,27-0,30 m önde,
	# nihat2'nin 5 sağ ve 9 sol bileği omuz çizgisinin 6,5-7,9 cm içinde. Sol üst kol 0,2 -> 0,23 geride, 8 sağ üst kol -0,02
	# -> 0,01, 5 sağ açılma 0,12 -> 0,1, 9 sol açılma 0,15 -> 0,12. Sonra (f_A/f_A5, 30 fps): p50 hepsi tutar ama Fatih 7 sol
	# -0,081 (sınırda) ve 8 sağ ileri maks 0,271: 7 ve 9 sol burulma -0,65 -> -0,7 (10'daki gibi; 10 sol açılma 0,16 ile
	# -0,098), 8 sağ üst kol 0,01 -> 0,03. 5 sağ burulma -0,7 kalır: nihat2'de p50 -0,085/-0,082 (vuruşta -0,069'a dek);
	# -0,78 onu -0,103'e alıyor ama osm_ulema'nın eli vuruşta cübbeye giriyor (zorlamalı AV 8/45 kare, %81 / 9 cm; -0,7'de 0/31)
	[0.09, 0.1, -0.06, 0.04, -1.6, -0.35, -0.7, 0.0, 0.0, 0.1],         # 5 sağ dik el "kesme" (avuç içe, vuruşa uygun)
	# "ben/biz": Rig 'l' kolu modelin ANATOMİK SAĞ kolu (W18CV: 'r' alanlarıyla el göğse Fatih'in sol eliyle geliyordu).
	# Kol x 0'da cübbeli üç kişide el göğüs giysisinin içinde (%64-100): üst kol önde (-0,22), dirsek -1,9.
	[-0.06, 0.04, -0.22, 0.1, -0.35, -1.9, 0.0, -1.25, 0.1, 0.0],       # 6 sol (anatomik sağ) el göğse ("ben/biz")
	[-0.06, 0.04, 0.23, 0.12, -0.35, -1.65, 0.0, -0.7, 0.1, 0.0],       # 7 sol dik el "kesme"
	[0.03, 0.2, -0.06, 0.04, -1.55, -0.35, -0.85, 0.0, 0.42, 0.1],      # 8 sağ el göğsün altında açıklar
	[0.08, 0.14, 0.23, 0.12, -1.55, -1.7, -0.75, -0.7, 0.42, 0.32],     # 9 iki el bel önünde (asimetrik)
	[-0.06, 0.04, 0.23, 0.16, -0.35, -1.7, 0.0, -0.7, 0.1, 0.42],       # 10 sol el göğsün altında açıklar
]
## G38 JEST YÜKSEKLİĞİ (kök, "jest eli yarı yumruk", ikinci pay): ön kol yatay ve içe dönük uzanıyordu; dinleyenden (oyun) ve 3/4
## önden (on34) bakınca uzak el tam kameraya doğruluyor, parmaklar kendi boyunca görünüyordu. Ölçü (tests/_k38/el_secim: elin ve
## parmağın kameraya dik düşen boy oranı): nihat2 8 L_ on34 aynası 0,21/0,24, karşıdan 0,49/0,40; 10 R_ on34 parmak 0,12. Dirsek
## 0,1-0,4 rad daha bükük (ön kol yataydan 5° yerine 25-30° yukarı), avuç biraz daha içe: 0,59 / 0,67; parmaklar yukarı-öne
## yelpaze açılır, başparmak ayrı okunur. On beş modelde kareyle bakıldı (cübbelilerde el giysinin dışında). [öğe, alan, fark]
## GDERI_JESTYUK0=1: eskisi
const JEST_YUK := [[5, 4, -0.25], [7, 5, -0.3], [8, 4, -0.35], [8, 8, -0.2], [9, 4, -0.4], [9, 8, -0.2], [9, 5, -0.1], [9, 9, 0.1],
	[10, 5, -0.35], [10, 9, -0.2]]
static var JEST_MODEL: Array = _jest_tablo()


static func _jest_tablo() -> Array:
	var t: Array = JEST_MODEL_TEMEL.duplicate(true)
	if not OS.has_environment("GDERI_JESTYUK0"):
		for f: Array in JEST_YUK:
			t[f[0]][f[1]] += float(f[2])
	if KonusGovde.DINLEN:
		for i in 2:
			t[9][1 + i * 2] += KonusGovde.IKI_AC.x
			t[9][6 + i] += KonusGovde.IKI_AC.y
			t[9][4 + i] += KonusGovde.IKI_AC.z
	t.append_array(KonusGovde.POZ_EK)      # 11-16: sözün türünden (soru, işaret, ret)
	return t


## Jest seçim ağırlıkları ve jesti yapan el (iki elli jestler azınlıkta: çoğu konuşmacı tek eliyle anlatır, öbür el
## dinlenir). Yeni jest %70 olasılıkla önceki jestin eliyle yapılır (el her 1–2 sn'de değişmesin). JEST_SECIM yalnız ilk
## beş pozu seçer (eski dal); 5-10 konuşma planının.
const JEST_SECIM := [0.30, 0.12, 0.22, 0.24, 0.12]
const JEST_EL := ["r", "iki", "l", "r", "iki", "r", "l", "l", "r", "iki", "l", "r", "l", "r", "l", "r", "l",
		"r", "l", "r", "l", "r", "l", "l"]      # 11 ve sonrası KonusGovde.POZ_EK
var _jest_gi := -1
## Model jestinin ağırlığı (GDeri okur): konuşurken JEST_SON'da 1'e çıkar, jest bitince (konuşma, yürüme, iş) JEST_SONUS'ta
## söner; _t ile ölçülür (kol dalı çalışmasa da söner). Ağırlık kadar bilek düzleşir, burulma/avuç uygulanır, _kol_sark gevşer.
const JEST_SON := 0.4
## Sönüş daha yavaş: konuşma bitince bebeğin kolu dinlenmeye ~1 sn'de iner (kf = k·0,35); ağırlık 0,4 sn'de sönünce ön
## kolun içe burulması kol hâlâ bükükken kalkıyor, ön kol dışa savruluyordu (43o Fatih, k22: söz bitiminde el kalçanın
## 35 cm yanında, kol yana açık)
const JEST_SONUS := 0.9
var _jest_w := 0.0                # _jest_son anındaki ağırlık
var _jest_son := -1e9
var _gesture_ek := Vector4.ZERO   # model jestinde: sağ burulma, sol burulma, sağ avuç, sol avuç
var jest_ek := Vector4.ZERO       # _gesture_ek'e yumuşakça gider (GDeri okur)


## Model jestinin ağırlığı (0-1); yan verilince o kol jest yapmıyorsa (fener kolu, koltuk altı) 0. Kalkanda jest yok.
func jest_agirlik(yan := "") -> float:
	if not model_kol or shield_up > 0 or (yan == "r" and (beam_arm or _held != null)) or (yan == "l" and tuck_l):
		return 0.0
	# GDERI_TUTJEST0 ile eşyayla konuşmada eski dal işliyorsa ağırlık onun (HEAD) formülünden: yayın ağırlığı o dalda
	# güncellenmiyor, kilit (lock 1) _jw_tut'u tazeleyince sol el 0,9'da donuyordu (çürütücü k2v1)
	var wr := clampf(_jest_w - (_t - _jest_son) / JEST_SONUS, 0.0, 1.0)
	var wl := wr
	if JP_ACIK and _jy.size() == 12 and _jw_eski_t < maxf(_jy_son, _jyw_son):
		# W19K2: el başına ağırlık (W18C: iki el için aynı değerdi; tek elle anlatırken boştaki kol da sarkmıyor, burulma ve
		# avuç dönüşü alıyordu). Sağ _jy[10], sol _jy[11]; "" ikisinin büyüğü.
		wr = maxf(_jw_el(10), _jdon_w(0))
		wl = maxf(_jw_el(11), _jdon_w(1))
	# Tepki kilidi bu karenin update'inden SONRA bitti (tween'ler düğümlerin _process'inden sonra işler; emote()'un
	# "lock -= 1"i orada): yay ancak gelecek karede devralır, arada GDeri _son (frame_pre_draw) kilitsiz ve ağırlık ~0
	# görüp baş üstündeki kolu tek karede sarkıtıyordu, gelecek karede dönüş yolu (ağırlık 1) kolu yine kaldırıyordu
	# (W19K2 tur 1 t1_3 Hikmet D3_H_17 on34 #7 kollar aşağıda, #8 yine baş üstünde; HEAD once_3 #7 aynı tek kare). O
	# arada (son update kilitliydi, şimdi kilit yok) ağırlık, yayın gelecek update'te vereceği değerdir (dönüş
	# başlayacaksa 1). Yay hiç işlemediyse de (satırın başında tepki: D3_H_17 Hikmet'in bölümdeki ilk satırı, _jy boş;
	# bu dal yukarıdaki koşulun içindeyken t3_3 #7 yine aşağıdaydı). Yalnız yay bu karede işlemediyse (kilit yutuyordu):
	# eşya elde konuşurken (_tutarken_jest) yay her karede işler, yeniden başlama ve dönüş olmaz; bu geçersiz konuşurken eşya
	# bırakılan karede 'r' ağırlığını tek kare 1 yapıyordu (çürütücü k2v2 jo_birak: jwr 1,00 -> 0,00). Bebek gizliyken
	# (katman 1) dönüş kurulmaz (_jdon_kur): ağırlık değiştirilmez
	if JP_ACIK and JP_DON and lock == 0 and _jkilit_acik and _jy_son < _t - 0.001 and not _bebek_gizli():
		if _jdon_baslar(0):
			wr = 1.0
		if _jdon_baslar(1):
			wl = 1.0
	return wr if yan == "r" else (wl if yan == "l" else maxf(wr, wl))


## W19K2 KONUŞMA JESTİ (plan adım 4; sahibi: "tüm karakterlerde el kol hareketleri bozuk ... ciddi eleştiriler").
## Ölçü (W18C jo_once3/jo_once_dig, 6 model, gerçek ses süreleriyle): konuşurken iki el satırın yalnız %1-5'inde iniyordu;
## jest 0,9-2 sn'de bir rastgele değişiyor (noktalamaya hiza şans düzeyinde); JEST_MODEL 0 ile 3 aynı avuç-yukarı poz 2-3 sn
## donuk; üstel geçiş (g = delta*5) ilk karede tam hız (el 4,3 m/s'ye dek); iki kolda sürekli 0,95 Hz bob; "Oku." (0,8 sn)
## gibi tek sözcükte bile kol kalkıyordu. Şimdi jest planı satırın metninden ve seslendirmesinden kurulur (HUD.simdiki):
## satır noktalamada öbeklere bölünür, öbek sınırları gerçek ses duraklarına oturtulur (satırın mp3'ü, jest_ses_coz); satıra
## 1-3 açıklama jesti düşer, öbür öbeklerde eller önde-aşağıda dinlenir; jest yapan elde vurgulu hecede (sesin enerji
## tepesi) küçük vuruş, tutuşta iki frekanslı canlılık, dinlenen elde nefes; kısa satırda kol jesti yok. Geçişler kritik
## sönümlü yayla (hız ve ivme sürekli) ve hız sınırlı. HUD satırı yoksa (sahne betiği talking'i, ortam sohbeti) aynı
## kurallar uydurma öbeklerle. GDERI_JPLAN0=1: eski rastgele seçici.
static var JP_ACIK := not OS.has_environment("GDERI_JPLAN0")
## Plan adım 5 (plan sözlüğü 5-10 ve "ben/biz" eşleşmesi); GDERI_JPOZ0=1: plan yalnız 0/2 (tek el) ve 1 (iki el) seçer
static var JP_POZ := not OS.has_environment("GDERI_JPOZ0")
## W19 FX-A: KONUŞMA BAŞI JESTİ. Şeritlerde (10a fatih/nihat, 12 nihat, 3 rıza konus) konuşmanın ilk 0,6-0,8 sn'sinde hiç
## jest yoktu: satır başında 0,3 sn dinlenme (_jilk) + JP_HAZIR, ilk öbek seçimde -2 cezalı, 2,2 sn'den kısa satırda yarı
## yarıya jestsiz. İnsan konuşmaya çoğunlukla bir hazırlık hareketiyle girer: satır başı dinlenmesi FXA_ILK (kol 0,1 sn'de
## kalkmaya başlar, ~0,4 sn'de pozda), ilk öbek seçimde öne (+FXA_ILK_PUAN), 1,2 sn'den uzun satırda en az bir jest.
## GDERI_FXA0=1: eskisi
static var _fxa0 := OS.has_environment("GDERI_FXA0")
## W20 FX-D: bayrak (GDERI_FXD0=1: alan D'nin bütün değişiklikleri kapalı; GDeri ile aynı ortam değişkeni)
static var _fxd0 := OS.has_environment("GDERI_FXD0")
## W20 FX-D GİZLİ JEST (onarım; çürütücü engel 2, 10a Nihat D10A_N_INTRO süpürme): konuşarak yürüyen durunca GDeri kolları
## _yuru_t (0,25 sn) daha katman 1'de tutar (katman() 1). Yay o arada görünmezken jesti kaldırıyordu (jl 0,10 -> 0,55, kol
## katman 1'de taban itişiyle yana açık: uab 8 -> 18°), sonra kol karışımı (_w2k 0 -> 1, 0,43 sn) bebeğe yarı kalkmış jestle
## geçince el önce öne sonra içe kayıp ön kol yatay yana süpürüyordu (onarim/olc/sup_iz2.txt 3,625-4,258). Bebek gizliyken
## konuşma yayı işlemez: kol görününce yay dinlenmeden (gizli/ağırlık ~0 dalı) başlar, kalkış karışımla birlikte görünür.
## GDERI_FXDGIZ0=1: eskisi
static var _gizjest0 := OS.has_environment("GDERI_FXDGIZ0")
var _fxd_giz_son := -1e9
const FXA_ILK := 0.1
const FXA_ILK_PUAN := 3.0
## W19 FX-A: satır başındaki kısa öbek sonraki öbekle birleşir, aradaki durak bundan kısaysa (sn); bkz. _jplan_obekler
const FXA_ILK_BIRLES := 0.6
## Satır sesinin çözümlemesi (jest_ses_coz); GDERI_JSES0=1: öbek ve vurgu zamanları yalnız metinden (_jplan_metin'in
## durak modeli)
static var JP_SES := not OS.has_environment("GDERI_JSES0")
## Jest öbek başından bu kadar önce kalkmaya başlar: kol durakta kalkar, vurgu heceye denk gelir. Yay ~0,1 sn gecikir;
## W18C 0,3 ile jest değişimi tepesi 3. karede (0,1 sn), el öbek başında pozda.
static var JP_HAZIR := KonusGovde.HAZIR if KonusGovde.DINLEN else 0.3
## Yay açısal frekansı (1/sn): poza ~0,35 sn (11), dinlenmeye ~0,5 sn (7,5) (W18C jo_sonra3d: jest değişimi en çok 2,15 m/s)
const JP_OM := 11.0
const JP_OM_IN := 7.5
## El ağırlığı kanalı kol kanallarından yavaş (ω × 0,6): GDeri burulmayı jest_ek × ağırlık uygular; W18C'nin 0,9'unda
## dönüşte 0,2 sn'de burulma %34'e iniyor, dirsek %56 bükük kalıyordu (W18CV: ön kol dışa savrulma riski, k22 kusuru)
const JP_OM_W := 0.6
## Kol kanallarında açısal hız sınırı (rad/s): W18CV jo_em1, tepki sonrası 2,6 rad'lık farkta yay 4 m/s süpürüyordu
## (tek kare 14 cm); 4 rad/s omzun 0,55 m'lik koluyla bilekte ~2,2 m/s (adım 4 ölçütü: jest değişimi <= 2,2 m/s). W19K2
## sonra_a9: en uzun yol göğüsten (gi 6) dinlenmeye, 4 rad/s'de 2,22 m/s (tek kare 7,3 cm): 3,7
const JP_HIZ := 3.7
## Yay bundan uzun aralıkta (sn) alt adımlarla değil hedefe oturarak ilerler (bkz. _jyay): ω 7,5'te 0,5 sn'de kalan fark
## %11, 11'de %3; en çok 30 alt adım
const JP_YAY_EN := 0.5
## Konuşurken dinlenme: kol gövdenin yanında, dirsek az bükük (el kalçanın önünde) [JEST_MODEL düzeni]. Ölçü (jo_olc,
## theodoros/nihat2/fatih, bilek omza göre): W18C'nin [-0,04 .., dirsek -0,3/-0,45]'inde el Tripo idle'dan 7-12 cm önde ve
## 3-4 cm yukarıdaydı (satır sonunda katman 1'e geçişte 0,2 sn'de bu kadar kayar); kol 0, dirsek -0,2/-0,32 ile ~5 cm önde.
const JP_DIN := [0.0, 0.03, 0.0, 0.03, -0.2, -0.32, 0.0, 0.0, 0.0, 0.0]
const JP_UNLU := "aeıioöuüâîûy"
## Metin modeli (sesi bilinmeyen satır: seslendirmesiz, GDERI_JSES0, çözümleme JS_BEKLE'de gelmedi). 5817 Türkçe replikte
## (W19K2 tur 1, ses_cizelge.py durakları) noktalamadaki ortalama durak, durak olmayanlar 0 sayılarak: nokta/soru 0,38,
## iki nokta/noktalı virgül/ünlem ~0,3, üç nokta 0,6, virgül 0,19 (%29'unda durak yok; ortanca hatayı en aza indiren
## 0,12); durak öncesi hece uzaması 0,06 sn; hece süresi önündeki ünsüzle (1 + 0,3 × ünsüz); seste baş sessizlik 0,06,
## son 0,07 sn (p50). Virgül önceki sınırdan 5 heceden az sonraysa öbeği bölmez (7'de hiza 0,003 iyi ama 4,4 sn'lik
## D10A_N_INTRO tek öbekte kalıp hic 0,66). W18C'nin eşit ünlü modeli (noktalama bir hece yeri): öbek başı - gerçek konuşma
## başı |fark| p50 0,31 sn (k2v1'in 0,31-0,32'si), kalkış 0,33; bu model 0,21 / 0,23 (p90 0,78 -> 0,76; 14,4 bin sınır).
## Kalan hata satır içi konuşma hızı değişimi: metinden bilinemez, ses varken çözümleme kullanılır.
const JM_DURAK := {".": 0.38, "?": 0.38, "!": 0.3, ":": 0.3, ";": 0.3, "…": 0.6, "—": 0.3, ",": 0.12}
const JM_UZAMA := 0.06
const JM_UNSUZ := 0.3
const JM_VIRGUL := 5
const JM_BAS := 0.06
const JM_KUY := 0.07
## Duraklar satıra sığmazsa hece en az bu kadar (sn) kalır, duraklar orantılı kısalır
const JM_HECE_EN := 0.09
## Rakam başına hece (Türkçe okunuşu: "1453" bin dört yüz elli üç 6, "12" on iki 3). W19K2 tur 1 (fT, Rıza D3_R_11 "1453 mü?
## Bakayım... Fötr şapka, yelek, daktilo. Paket bu.", 8,2 sn): rakam 0 hece sayılınca "1453 mü?"nün 1,4 sn'lik konuşması
## 1 heceye düşüyor, sesin durakları noktalamaya bir sınır kayık eşleniyordu; tek jest kaldı, hiç 0,70 (ölçüt %15-60)
const JM_RAKAM := 1.5
## Konuşulan bölüt en az bu kadar (sn; hece ~0,1 sn ve üstü): daha kısası (nefes, tık) iki durağı ayırmaz. D3_R_11'de
## 1,87-1,93'teki 0,06 sn'lik tık "Bakayım"ın durağını bir sonraki noktalamaya kaydırıyordu
const JS_BOLUT := 0.1
## "ben/biz" (gi 6, el göğse). EN karşılıkları da (seslendirme iki dilde; W18CV: yalnız Türkçe listeyle İngilizcede hiç
## tetiklenmiyordu)
const JP_BEN := ["ben", "beni", "benim", "bana", "bende", "benden", "biz", "bizi", "bizim", "bize", "bizde", "bizden",
		"kendim", "kendimiz", "i", "me", "my", "myself", "mine", "we", "us", "our", "ours", "ourselves"]
## Tek jest en çok bu kadar tutulur, sonra el iner (W18CV sB konus2: 1,6-2,6 sn kıpırtısız tutuş "donuk")
static var JP_UZUN := KonusGovde.UZUN if KonusGovde.DINLEN else 1.8
## Vuruş genliği (rad, dirsekte; kola 0,3×): W18CV gerçek sese hiza ortanca 0,33 sn sapmayla 0,18-0,3 rad'lık vuruş
## dinlenen elde 9-14 cm öne seğirme yapıyordu; vuruş artık yalnız jest yapan elde ve ses tepesine oturur. 0,07 rad (bilekte
## ~2 cm) 12 fps şeritte seçilmiyordu (W19K2 sonra_10a): 0,1
static var JP_VURUS := KonusGovde.VURUS_GUC if KonusGovde.OMUZ else 0.1
## Tutuşta yol (rad; kol x, dirsek): el jest boyunca yarım sinüsle ~5 cm kalkıp döner (açıklayan el yerinde durmaz). W19K2
## sonra_10a nihat konus: tek jest 0,9-2,9 sn aynı pozda, canlılıkla bile şeritte heykel. Yalnız yukarı: aşağı yol cübbeli
## kişilerde eli karındaki giysiye sokar (el_kam pozlar). Kol öne (-0,05) fatih'te bileği 0,278 m öne taşıdı (poz_yer
## sonra_a10, ölçüt <= 0,27): kol hafif geri, el dirsekten kalkar. Plan öğesinin 4. alanı genlik çarpanı (0,5-1).
const JP_KAY := [0.04, -0.22]
## Tutuşta canlılık (rad, dirsekte; kola 0,7×): iki frekans 0,7 ve 1,9 Hz, kişiye özgü evre (W18CV: 0,035/0,02 rad
## görünmüyordu, tutulan jest gözle heykel). Plan ölçütü tutuşta el hızı medyanı 0,15-0,4 m/s; 0,045/0,03 ve kola 0,5×
## ile 0,11-0,14 m/s ölçüldü (jo_olc sonra_a2). 0,04/0,04 ile en kısa kollu saniye 0,145-0,147 (k2v1 pAL, W19K2 tur 1 f2_B;
## öbürleri 0,17-0,24): 0,045
const JP_CANLI := [0.045, 0.045]
## Dinlenen elde salınım (rad): kol öne-arkaya ve dirsek AYNI evrede (dirsek 0,4 rad geriden: ön kol kolu izler), kol yana
## aynı frekansta çeyrek dönem kaymış: bilek küçük bir elips çizer (sarkık kolun sarkaç salınımı, kişi başına 0,78-0,86 Hz).
## W18CV: dinlenen el std 3-14 mm (Tripo idle'da 27-58 mm, heykel gibi). W19K2 tur 0 (0,045/0,04/0,03 rad, 0,5/0,9/0,55 Hz,
## üç ayrı frekans): std p50 24-30 ama en düşük bölüt 11,9-18,8 mm (çürütücü k2v1, ölçüt >= 20). Kök: öne-arka ve dirsek
## bileği aynı yöne taşır; ayrı frekansta birbirini dönem dönem söndürüyordu; doğrusal salınımın kısa penceredeki std'si
## evreye bağlı, elipsinki değil (benzetim: 1 sn pencerede en düşük 22,5 -> 25,2 mm). El hızı tepesi ~0,2 m/s (tutulan
## jestin 0,15-0,4 m/s'sinden sakin). 1 Hz'in altında: HEAD'in iki kolda eş evreli 0,95 Hz bob'u "titreşim" sayılmıştı.
## Ölçü (W19K2 tur 1 n8, iki set + tohum 5, çürütücünün din tanımı): en düşük 29,3 / 32,1 / 27,1 mm, p50 33-35.
const JP_NEFES := [0.05, 0.04, 0.035]
const JP_NEFES_F := [0.78, 0.86]
## Nefesin açılma süresi (sn; salınımın yarım dönemi ~0,6)
const JP_NEFES_GIR := 0.5
var _jy := PackedFloat32Array()   # yay: 4 kol açısı (mutlak), 2 dirsek, 4 ek (burulma, avuç), 2 el ağırlığı
var _jv := PackedFloat32Array()
var _jy_son := -1e9               # kol yayının son işlediği _t
var _jyw_son := -1e9              # ağırlık/burulma yayının (konuşma sonrası sönüş) son işlediği _t
var _jw_tut := -1e9               # ağırlıkların son "canlı" anı (yay ya da kilit); sonra 0,5 sn'de söner
var _jplan: Array = []            # [t0, t1, gi, yol] satır başından sn (t0: kol pozda; JP_HAZIR önce kalkar)
var _jvur: Array = []             # [t, el, guc] vuruşlar
var _jbas := 0.0                  # planın _t'si (satır başı)
var _json := 0.0                  # planın sonu (satırda: sesin son enerjili anı)
var _jgenel := false              # metinsiz (uydurma öbekli) plan
var _jart := 0                    # üst üste jestli öbek
var _konus0 := false
var _jilk := 0.3                  # planın ilk jestinden önceki dinlenme (sn); bkz. _jplan_kur
var _jkilit := -1.0               # konuşurken süren tepki/eşya kilidinin başladığı satır anı (lt); yoksa -1
var _jdon := PackedFloat32Array() # dönüş: yay yeniden başlarken görünen kol pozu (6 kanal); bkz. _jdon_kur
var _jdon_c := PackedFloat32Array() # GDERI_JDON0 dönüşünün ara pozu
var _jdon_kol := [false, false]   # dönen kollar ('r', 'l')
var _jdon_ust := [false, false]   # dönüş başında kol kalkıktı (_jdon_yuksek): yol biçimi ona göre (bkz. JP_DON_YAN)
var _jdon_ek := Vector4.ZERO      # dönüş başında görünen burulma/avuç (jest_ek); kalkık kolda dirsekle birlikte yayınkine geçer
var _jdon_t := -1e9
var _jdon_sure := 0.0
var _el_baskin := ""
## G38 EL DİLİ (GOZ_43_1 md. 6: "konuşurken hep sağ kol, hep aynı jest; parmak bitişik; omuz ve gövde katılmıyor"). Kişinin kimliğinden
## (konuşan adı, model) belirlenimci: baskın eli, iki elli anlatma payı, el biçimi alışkanlığı, genliği. Jestin el biçimi plan
## kurulurken seçilir (0 açık, 1 kesme, 2 cımbız, 3 işaret), GDeri parmaklara yazar; vurguda el açılır, arada gevşer. Gövde ve
## boştaki kol vurguya katılır. GDERI_ELDILI0=1: eskisi
static var EL_DILI := not OS.has_environment("GDERI_ELDILI0")
var _dil := {}
var jest_bicim := PackedInt32Array([0, 0])      # Rig 'r', 'l' elinin süren jestteki biçimi (GDeri okur)
var sert := false                               # buyuran kişi (KonusGovde.SERT; GDeri kurar)
var jest_vur := Vector2.ZERO                    # o elde vurgu (0-1; GDeri okur)

func _el_dili() -> Dictionary:
	if _dil.is_empty():
		var kim := ""
		if owner != null:
			kim = str(owner.get_meta("spk", owner.get_meta("gderi_model", owner.name)))
		var r := RandomNumberGenerator.new()
		r.seed = hash("el" + kim)
		_dil = {"baskin": "l" if r.randf() < 0.7 else "r", "tek": r.randf_range(0.55, 0.75), "iki": r.randf_range(0.14, 0.42),
			"kesme": r.randf_range(0.5, 1.5), "cimbiz": r.randf_range(0.4, 1.6), "isaret": r.randf_range(0.2, 1.0),
			"genlik": r.randf_range(0.8, 1.2), "ac": r.randf_range(0.0, 0.05), "dirsek": r.randf_range(-0.08, 0.06)}
	return _dil


## Jestin el biçimi: kesme pozlarında kesme ve cımbız, açıklama pozlarında açık el ve cımbız ağır basar; ünlemde işaret
func _el_bicimi(gi: int, nk: String) -> int:
	if not EL_DILI or gi in [0, 1, 2, 3, 4, 6]:
		return 0
	if gi >= 17:
		return KonusGovde.POZ_EK_BICIM[gi - 17]
	if gi >= 11:
		return KonusGovde.TUR_BICIM[["soru", "isaret", "ret"][(gi - 11) / 2]]
	var d := _el_dili()
	var w := [1.0, 0.0, 0.0, 0.0]
	if gi in [5, 7]:
		w = [0.35, 1.1 * float(d["kesme"]), 0.7 * float(d["cimbiz"]), 0.25 * float(d["isaret"])]
	elif gi in [8, 10]:
		w = [1.2, 0.2, 0.6 * float(d["cimbiz"]), 0.15 * float(d["isaret"])]
	else:
		w = [1.0, 0.5 * float(d["kesme"]), 0.0, 0.0]
	if nk == "!" and gi != 9:
		w[3] += 0.7 * float(d["isaret"])
	if nk == "?":
		w[0] += 1.0
	var x := randf() * (float(w[0]) + float(w[1]) + float(w[2]) + float(w[3]))
	for i in 4:
		x -= float(w[i])
		if x <= 0.0:
			return i
	return 0
var _jfaz := -1.0
var _jhud_t0 := -1                # planı kurulan HUD satırının t0'ı
var _jses_bek: Array = []         # ses çözümlemesini bekleyen satır [hs, sur, _t]; bkz. _jplan_kur
var _jplan_say := 0               # kurulan plan sayısı (ölçü araçları planı bundan izler)
var _jw_eski_t := -1e9            # GDERI_TUTJEST0: eski tutuş dalının son işlediği _t (ağırlık o dalın formülünden)
var _jkonus_son := -1e9           # talking'in son doğru olduğu _t (JP_SON_TUT)
var _jkilit_acik := false         # son update konuşurken kilitli geçti (lock > 0); kilit ondan sonra biterse bkz. jest_agirlik
var _jy_bas_t := -1e9             # yayın son yeniden başladığı _t (nefes oradan JP_NEFES_GIR'de açılır)
var _jyalniz_t := -1e9            # 'r' kolunun son eşyada (yalniz_sol) olduğu _t
var _jbirak := PackedFloat32Array() # konuşurken bırakılan eşyanın 'r' kol pozu (x, z, dirsek); bkz. _konus_jest
var _jbirak_t := -1e9
var _jbirak_sure := 0.0


## El ağırlığı kanalı (10 sağ, 11 sol): yay bir süredir işlemiyorsa 0,05 sn sonra 0,5 sn'de söner; kilit (tepki, eşya)
## sürerken son değerinde kalır (W18CV: kilitte sönünce kol kalkıkken burulma kalkıyor, kilit bitince GDeri _kol_sark tam
## güçle açılıyordu); kilitten sonra yay ya da _jest_son_yay devralır.
func _jw_el(i: int) -> float:
	return clampf(_jy[i] - maxf(0.0, _t - maxf(_jw_tut, maxf(_jy_son, _jyw_son)) - 0.05) / 0.5, 0.0, 1.0)


## Her kare (update başında): konuşma başında ve HUD'da bu kişinin yeni satırı açılınca plan kurulur. W18CV: plan yalnız
## talking'in yükselen kenarında kurulunca aynı kişinin art arda satırlarında (_th/_n yardımcıları, say_chain: talking hiç
## düşmez) ikinci satır boyunca hiç jest yoktu; talking satır açılmadan yükselince de gerçek satır uydurma plana düşüyordu.
func _jest_satir(talking: bool) -> void:
	_jkilit_acik = lock > 0 and talking
	if lock > 0:
		_jw_tut = _t
	# Kilit jesti yutuyor: konuşurken kilit var ve yay işlemiyor (eşyayı tutarken lock 1'de _tutarken_jest yayı işletir).
	# Kilit bitince ya da yay yeniden işleyince (lock 2→1: tepki bitti, eşya elde) yutulan jest yeniden konur
	if lock > 0 and talking and _t - _jy_son > 0.1:
		if _jkilit < 0.0:
			_jkilit = _t - _jbas
	elif _jkilit >= 0.0:
		if talking and _konus0 and JP_ACIK:
			_jplan_kilit_sonu()
		_jkilit = -1.0
	if talking:
		_jkonus_son = _t
	elif _konus0:
		_jtut_sec()
	if talking and (not _konus0 or _hud_yeni_satir()):
		_jplan_kur()
		_jkilit = 0.0 if lock > 0 and _t - _jy_son > 0.1 else -1.0
	elif not _jses_bek.is_empty():
		# Satırın ses çözümlemesi geldi (ya da JS_BEKLE aşıldı: plan metinden): plan şimdi kurulur, zamanları satır başına göre
		var hs: Array = _jses_bek[0]
		if not talking:
			_jses_bek = []
		elif _ses_coz_al(_ses_yol(String(hs[2]))) != null or _t - float(_jses_bek[2]) > JS_BEKLE:
			var sur: Array = _jses_bek[1]
			_jses_bek = []
			_jplan.clear()
			_jplan_metin(String(hs[0]), float(hs[1]), String(hs[2]))
			_jplan_sur(sur)
	_konus0 = talking


## SÖZ BİTİNCE EL HEMEN DÜŞMEZ: iki kol birden iniyordu. Son jestin tek eli bir an kalır (soruda cevabı bekler), öbürü önce iner
var _jtut_son := -1e9
var _jtut_gi := -1
var _jtut_el := ""

func soz_tut() -> bool:
	return _t < _jtut_son and lock == 0 and speed < 0.2 and not _konus0


func _jtut_sec() -> void:
	_jtut_son = -1e9
	if not KonusGovde.JEST_TUR or not JP_ACIK or _jy.size() != 12 or _jgenel or lock > 0:
		return
	var lt := _t - _jbas
	for j: Array in _jplan:
		if lt >= float(j[0]) and lt < float(j[1]) + 0.5:
			_jtut_gi = int(j[2])
	if _jtut_gi < 0:
		return
	_jtut_el = JEST_EL[_jtut_gi] if JEST_EL[_jtut_gi] != "iki" else _el_baskin
	if _jw_el(10 if _jtut_el == "r" else 11) > 0.35:
		var s := KonusGovde.TUT_SORU if _jtut_gi in [11, 12] else KonusGovde.TUT_SON
		_jtut_son = _t + randf_range(s.x, s.y)


## Kilit (tepki, eşya) konuşurken bitti: kilitle çakışan jest yutulmuş sayılır, kilidin bitişinden JP_HAZIR sonra yeniden
## konur (en az 0,8 sn, sonraki jeste 0,45 sn ve sesin sonuna 0,35 sn pay kalırsa). W19K2 sonra_12 nihat konus (D12_N_01,
## 5,6 sn, form elde): sahne notu "(Bir form uzatır)" offer kilidi (lock 2, lt 0-1,5, sonra eşya lock 1) planın ilk jestini
## (0,82-1,83) yuttu; kalan 0,3 sn'lik kuyruk kalk-in seğirmesiydi, kuyruk atlanınca (_konus_jest) şeridin 3 sn'sinde jest
## kalmadı.
func _jplan_kilit_sonu() -> void:
	var lt := _t - _jbas
	var i := -1
	for k in _jplan.size():
		if float(_jplan[k][1]) > _jkilit and float(_jplan[k][0]) - JP_HAZIR < lt:
			i = k        # kilitle çakışan son jest
	if i < 0:
		return
	var a0 := lt + JP_HAZIR
	var son := 1e9
	if i + 1 < _jplan.size():
		son = float(_jplan[i + 1][0]) - JP_HAZIR - 0.45
	if _json > 0.0:
		son = minf(son, _json - 0.35)
	var a1 := minf(maxf(float(_jplan[i][1]), a0 + 0.8), son)
	if a1 - a0 >= 0.6:
		_jplan[i][0] = a0
		_jplan[i][1] = a1


static var _hud_wr: WeakRef = null


func _hud() -> Node:
	var h: Node = _hud_wr.get_ref() if _hud_wr != null else null
	if h == null or not h.is_inside_tree():
		if owner == null or not owner.is_inside_tree():
			return null
		h = owner.get_tree().get_first_node_in_group("hud")
		_hud_wr = weakref(h) if h != null else null
	return h


## HUD'da bu kişinin plan kurulduğundan beri açılmış yeni satırı var mı
func _hud_yeni_satir() -> bool:
	var hud := _hud()
	if hud == null or hud.get("line_open") != true:
		return false
	var s = hud.get("simdiki")
	if not (s is Dictionary) or int(s.get("t0", -1)) == _jhud_t0:
		return false
	var k = s.get("kisi")
	return k != null and is_instance_valid(k) and k == owner


func _jplan_kur() -> void:
	# Satır başında 0,3 sn dinlenme katman geçişi için; konuşma sürerken (el hâlâ kalkıkken, art arda satır) yok: ilk jest hemen
	# kalkar (W19K2 sonra_3 müfide konus2: önceki satırın jesti sönerken ağırlık 0,8→0,4→1,0, el yarıya inip yeniden kalktı)
	_jilk = 0.0 if _konus0 and _jy.size() == 12 and maxf(_jw_el(10), _jw_el(11)) > 0.2 else (0.3 if _fxa0 else FXA_ILK)
	# Konuşma sürerken kurulan plan (önceki replik açıkken talking yükselip uydurma plan kurulmuş, kendi satırı sonra açıldı;
	# ya da art arda satır) süren jesti kesmez: el kalkmışken iniyor, satır planıyla yeniden kalkıyordu (W19K2 sonra_12
	# nihat konus: formu gösterirken sol el 0,35 sn kalkıp ağırlık 0,69'da indi, "seğirme"). Süren jest sonuna dek ya da yeni planın
	# ilk jestine dek korunur.
	var sur: Array = []
	if _konus0:
		var lt0 := _t - _jbas
		for j: Array in _jplan:
			if lt0 >= float(j[0]) - JP_HAZIR and lt0 < float(j[1]):
				sur = [float(j[0]) + _jbas, float(j[1]) + _jbas, int(j[2]), float(j[3]) if j.size() > 3 else 1.0, int(j[4]) if j.size() > 4 else 0]
				break
	if not _fxd0:
		# W20 FX-D: önceki planın son biten jesti (mutlak) satır sınırındaki kısmi tutuş için (bkz. _fxd_kismi)
		var lt1 := _t - _jbas
		for j: Array in _jplan:
			if float(j[1]) <= lt1 and (_fxd_onc.is_empty() or float(j[1]) + _jbas > float(_fxd_onc[0])):
				_fxd_onc = [float(j[1]) + _jbas, int(j[2])]
	_jbas = _t
	_jplan.clear()
	_jvur.clear()
	_json = 0.0
	_jart = 0
	_jgenel = false
	_jses_bek = []
	if _el_baskin == "":
		# Baskın el çoğunlukla anatomik sağ (Rig 'l'; W18CV: W18C'nin %75 'r'si konuşanların çoğunu solak yapıyordu)
		_el_baskin = str(_el_dili()["baskin"]) if EL_DILI else ("l" if randf() < 0.8 else "r")
	if _jfaz < 0.0:
		_jfaz = randf() * TAU
	var hs := _hud_satir()
	_fxa3_satir = float(hs[1]) if hs.size() == 3 else 0.0
	if hs.size() == 3 and float(hs[1]) > 0.0:
		if JP_SES and String(hs[2]) != "" and _ses_coz_al(_ses_yol(String(hs[2]))) == null:
			# Ses çözümlemesi iş parçacığında (~1 ms / ses sn; çoğunlukla sonraki kare): plan _jest_satir'da kurulur; o ana
			# dek süren jest sürer
			_jses_bek = [hs, sur, _t]
			if not sur.is_empty():
				_jplan = [[float(sur[0]) - _jbas, float(sur[1]) - _jbas, sur[2], sur[3], sur[4]]]
			return
		_jplan_metin(String(hs[0]), float(hs[1]), String(hs[2]))
	else:
		_jgenel = true
		_jgenel_son = _sohbet_kalan()
		_jplan_uzat()
	_jplan_sur(sur)


## Önceki planın süren jesti (sur: [t0, t1, gi, yol] mutlak _t) yeni planla birleşir
func _jplan_sur(sur: Array) -> void:
	_jplan_say += 1
	if not sur.is_empty():
		var s1: float = float(sur[1]) - _jbas
		# Yeni planın ilk jesti süren jestle çakışıyor ya da hemen ardından (< 0,45 sn ara: inip kalkma) kalkıyorsa süren jest
		# onun kalkışına dek sürer, el inmeden yeni poza geçer; çakışan jesti düşürmek satırın ilk jestini yutuyordu (W19K2
		# sonra_3 müfide konus2: önceki satırın jesti 0,3 sn'de bitip el indi, D3_M_05'in 3 sn'sinde jest kalmadı). Aynı tek
		# elli poz art arda gelmez: eşi poza geçer (bkz. _jplan_obekler)
		var yeni: Array = [[float(sur[0]) - _jbas, s1, sur[2], sur[3], sur[4]]]
		if not _jplan.is_empty() and float(_jplan[0][0]) - JP_HAZIR < s1 + 0.45:
			if not _fx3a0:
				_fxa3_ayni_el(int(sur[2]))
			yeni[0][1] = float(_jplan[0][0]) - JP_HAZIR
			if float(yeni[0][1]) <= 0.0:
				yeni.clear()
			s1 = -1e9
		for i in _jplan.size():
			var j: Array = _jplan[i]
			if i == 0 or float(j[0]) - JP_HAZIR >= s1 + 0.45:
				if i == 0 and int(j[2]) == int(sur[2]) and JP_POZ:
					j[2] = {8: 5, 5: 8, 10: 7, 7: 10, 6: 10}.get(int(j[2]), int(j[2]))
				yeni.append(j)
		_jplan = yeni


## W20 FX-A: süren jestin hemen ardından gelen yeni planın ilk jesti (tek elli) öbür elle ise aynı ele aktarılır (pozun öbür el
## karşılığı ve vuruşları). Talking satır HUD'da açılmadan yükselince uydurma plan bir eli kaldırıyor, 0,3 sn sonra satırın planı
## öbür eli seçince iki ön kol birden önde kalıyordu (3 Rıza D3_R_13 tam34 #0-#5 "boksör": jl 0,43 -> 0,79 iken jr 0 -> 0,69).
const JEST_ES := {0: 2, 2: 0, 3: 2, 5: 7, 7: 5, 8: 10, 10: 8, 6: 8}

func _fxa3_ayni_el(sgi: int) -> void:
	var j: Array = _jplan[0]
	var g := int(j[2])
	var e0: String = JEST_EL[sgi]
	var e1: String = JEST_EL[g]
	if e0 == e1 or e0 == "iki" or e1 == "iki" or not JEST_ES.has(g):
		return
	j[2] = int(JEST_ES[g])
	for v: Array in _jvur:
		if v[1] == e1 and float(v[0]) > float(j[0]) - 0.5 and float(v[0]) < float(j[1]) + 0.3:
			v[1] = e0


## HUD'un şimdiki satırı bu kişininse [metin, süre, anahtar]. Konuşanı bulunamayan satır (kisi null) yeni açılmışsa (600 ms)
## konuşmaya başlayanın sayılır.
func _hud_satir() -> Array:
	var hud := _hud()
	if hud == null or hud.get("line_open") != true:
		return []
	var s = hud.get("simdiki")
	if not (s is Dictionary) or (s as Dictionary).is_empty():
		return []
	var k = s.get("kisi")
	var benim: bool = (k != null and is_instance_valid(k) and k == owner) \
			or ((k == null or not is_instance_valid(k)) and Time.get_ticks_msec() - int(s.get("t0", 0)) < 600)
	if not benim:
		return []
	_jhud_t0 = int(s.get("t0", -1))
	var anahtar := str(s.get("anahtar", ""))
	# Seslendirmesi olmayan satırda (iç ses, not) ses anahtarı boş: süre metinden, zamanlama metin modelinden
	return [TranslationServer.translate(anahtar), float(s.get("sure", 0.0)), anahtar if s.get("ses") == true else ""]


## Satır sesinin durak ve vurgu çizelgesi çalışma anında satırın kendi mp3'ünden çıkarılır (iş parçacığında; ~1 ms / ses
## sn, 8,7 sn'lik replik 9 ms). W19K2 tur 0 çizelgeyi tools/jest/ses_cizelge.py'nin JSON'undan okuyordu: tools/ dışa
## aktarılmadığından dağıtılan oyunda çizelge yoktu (çürütücü k2v1: çizelgesiz hiza p50 0,31-0,32 sn, ölçüt <= 0,2) ve ilk
## okuma 48 ms sürüyordu. Tanım ses_cizelge.py'ninki (20 ms RMS zarfı, sesin tepe düzeyinin JS_ESIK altı sessiz; durak
## >= JS_DURAK; her ses öbeğinde 60 ms yumuşatılmış zarfın en güçlü iki tepesi, aralarında >= JS_TEPE_ARA); 312 replikte
## (W19K2 tur 1) çizelgeye fark: ses başı 0, sonu p90 15 ms, durak sonu p50 8 ms / p90 23 ms.
const JS_PEN := 0.02
## -35 dB: W18CV ses_durak.py ve ses_cizelge.py ile aynı (-30'da yumuşak hece sonları, ş/f, durak sanılıyordu)
const JS_ESIK := -35.0
## Hece arası kapanma (p, t, k) 0,05-0,08 sn; cümle arası durağın en kısası 0,12 sn (D10A)
const JS_DURAK := 0.1
## Komşu hece (~0,17 sn) ayrı vurgu değil
const JS_TEPE_ARA := 0.25
## Çözümleme beklenirken plan en çok bu kadar gecikir (sn); aşılırsa plan metinden kurulur. Satır başında ilk jestten önce
## 0,3 sn dinlenme var (_jilk)
const JS_BEKLE := 0.25
## mp3 yolu -> [bas, son, duraklar, tepeler] (dosya zamanı; sessizse []) ya da {id, kutu} (çözümleme sürüyor)
static var _ses_coz := {}


## Satırın seslendirme dosyası (HUD.voice_stream ile aynı yol)
static func _ses_yol(anahtar: String) -> String:
	return "res://assets/audio/voice/%s/%s.mp3" % [TranslationServer.get_locale().substr(0, 2), anahtar]


## Çözümleme hazırsa sonucu ([] : ses yok), sürüyorsa null; başlamamışsa iş parçacığında başlatır (null)
static func _ses_coz_al(yol: String) -> Variant:
	var v = _ses_coz.get(yol)
	if v == null:
		var akim: AudioStream = load(yol) as AudioStream if ResourceLoader.exists(yol) else null
		if akim == null:
			_ses_coz[yol] = []
			return []
		# Bitmiş ama beklenmemiş görevler (satır çözümleme gelmeden kapandı: _jest_satir _jses_bek'i bırakır) burada beklenir:
		# WorkerThreadPool bir görevin kaydını wait_for_task_completion'a dek tutar (çürütücü k2v2)
		for y in _ses_coz.keys():
			var e = _ses_coz[y]
			if e is Dictionary and WorkerThreadPool.is_task_completed(int(e["id"])):
				Bekle.gorev(int(e["id"]))
				_ses_coz[y] = e["kutu"]
		var kutu := []
		var karis := AudioServer.get_mix_rate()
		var id := WorkerThreadPool.add_task(func() -> void: kutu.append_array(jest_ses_coz(akim, karis)), false, "jest_ses")
		_ses_coz[yol] = {"id": id, "kutu": kutu}
		return null
	if v is Dictionary:
		if not WorkerThreadPool.is_task_completed(int(v["id"])):
			return null
		Bekle.gorev(int(v["id"]))
		_ses_coz[yol] = v["kutu"]
		return v["kutu"]
	return v


## Sesin [bas, son, duraklar [[a, b]], tepeler [[t, dB]]]'i (dosya zamanı, sn) ya da [] (ses yok). İş parçacığında çalışır:
## yalnız akımı ve karış hızını kullanır. Akım 8 kat hızda karıştırılır (zarf için örnekleme yeter: 5,5 kHz'de 20 ms 110
## örnek)
static func jest_ses_coz(akim: AudioStream, karis: float) -> Array:
	var pb := akim.instantiate_playback()
	if pb == null:
		return []
	var hiz := 8.0
	var oran := karis / hiz
	var n := maxi(1, int(round(oran * JS_PEN)))
	var pen := float(n) / oran
	var g := PackedFloat32Array()     # pencere gücü (toplam)
	var top := 0.0
	var say := 0
	var kalan := int(akim.get_length() * oran) + n
	pb.start(0.0)
	while pb.is_playing() and kalan > 0:
		var a: PackedVector2Array = pb.mix_audio(hiz, mini(kalan, 8192))
		if a.is_empty():
			break
		kalan -= a.size()
		for v in a:
			top += v.x * v.x + v.y * v.y
			say += 1
			if say == n:
				g.append(top)
				top = 0.0
				say = 0
	pb.stop()
	var gm := 0.0
	for x in g:
		gm = maxf(gm, x)
	if g.size() < 3 or gm <= 1e-12:
		return []
	var db := PackedFloat32Array()
	db.resize(g.size())
	for i in g.size():
		db[i] = 10.0 * log(g[i] / gm + 1e-12) / log(10.0)
	var i0 := -1
	var i1 := -1
	for i in db.size():
		if db[i] > JS_ESIK:
			if i0 < 0:
				i0 = i
			i1 = i
	if i0 < 0:
		return []
	var bas := i0 * pen
	var son := (i1 + 1) * pen
	var dur: Array = []
	var i := i0
	while i <= i1:
		if db[i] <= JS_ESIK:
			var j := i
			while j <= i1 and db[j] <= JS_ESIK:
				j += 1
			if (j - i) * pen >= JS_DURAK:
				dur.append([i * pen, j * pen])
			i = j
		else:
			i += 1
	var ob: Array = []
	var t := bas
	for d: Array in dur:
		ob.append([t, float(d[0])])
		t = float(d[1])
	ob.append([t, son])
	var tep: Array = []
	for o: Array in ob:
		var a0 := int(float(o[0]) / pen)
		var a1 := mini(int(float(o[1]) / pen) + 1, db.size())
		var yer: Array = []
		for k in range(maxi(a0 + 1, 2), mini(a1 - 1, db.size() - 2)):
			var y := (db[k - 1] + db[k] + db[k + 1]) / 3.0
			if y >= (db[k - 2] + db[k - 1] + db[k]) / 3.0 and y > (db[k] + db[k + 1] + db[k + 2]) / 3.0 and y > JS_ESIK + 10.0:
				yer.append([k, y])
		yer.sort_custom(func(p: Array, q: Array) -> bool: return float(p[1]) > float(q[1]))
		var sec: Array = []
		for p: Array in yer:
			var uzak := true
			for q: Array in sec:
				if absi(int(q[0]) - int(p[0])) * pen < JS_TEPE_ARA:
					uzak = false
			if uzak:
				sec.append(p)
			if sec.size() == 2:
				break
		sec.sort_custom(func(p: Array, q: Array) -> bool: return int(p[0]) < int(q[0]))
		for p: Array in sec:
			tep.append([(int(p[0]) + 0.5) * pen, float(p[1])])
	return [bas, son, dur, tep]


## Satırın sesi: [bas, son, duraklar, tepeler] oyun zamanında (voice_speed'e bölünmüş) ya da []
func _ses_bilgi(anahtar: String) -> Array:
	if not JP_SES or anahtar == "":
		return []
	var v = _ses_coz_al(_ses_yol(anahtar))
	if not (v is Array) or (v as Array).size() < 4:
		return []
	var h := GameState.voice_speed()
	var dur: Array = []
	for d: Array in v[2]:
		dur.append([float(d[0]) / h, float(d[1]) / h])
	var tep: Array = []
	for p: Array in v[3]:
		tep.append([float(p[0]) / h, float(p[1])])
	return [float(v[0]) / h, float(v[1]) / h, dur, tep]


## Satır metninden öbekler [t0, t1, hece, noktalama, vurgu zamanları, ben]. Ünlü dizisi YuzDuygu.unluler kurallarıyla.
## Sesi varsa: heceler yalnız konuşulan süreye (duraklar dışı) yayılır, noktalama sınırları en yakın gerçek durağa oturur,
## eşleşmeyen uzun durak (>= 0,2 sn; cümle içi soluk) öbeği böler, vurgu öbekteki en güçlü ses tepesi; süre sesin son
## enerjili anı (W18CV: "Oku." mp3'ünün yalnız 0,02-0,30 sn'si ses).
func _jplan_metin(metin: String, sure: float, anahtar: String) -> void:
	var t := RegEx.create_from_string("\\([^)]*\\)|\\[[^\\]]*\\]").sub(metin, "", true).to_lower()
	var hk: Array[int] = []           # hece -> kelime
	var hag := PackedFloat32Array()   # hece ağırlığı (metin modeli): 1 + JM_UNSUZ × önündeki ünsüz
	var uns := 0
	var rak := 0.0                    # rakam hecesi birikimi (JM_RAKAM)
	var sinir: Array = []             # [hece sayısı, noktalama]
	var kelime := {}
	var kel := 0
	var bos := true
	var cur := ""
	for ch in t:
		if not ch in " ,.;:!?…-—\n\"":
			cur += ch
		if ch in JP_UNLU:
			hk.append(kel)
			hag.append(1.0 + JM_UNSUZ * uns)
			uns = 0
			bos = false
		elif ch in " ,.;:!?…-—\n" and not bos:
			if ch in ",.;:!?…—":
				sinir.append([hk.size(), ch])
			kelime[kel] = cur
			cur = ""
			kel += 1
			bos = true
			rak = 0.0
		elif ch in "!?" and not sinir.is_empty() and int(sinir[-1][0]) == hk.size():
			sinir[-1][1] = ch          # "...!" / ".?": son vurgu işareti
		elif ch in "0123456789":
			rak += JM_RAKAM
			while rak >= 1.0:
				hk.append(kel)
				hag.append(1.0 + JM_UNSUZ)
				rak -= 1.0
			bos = false
		elif ch.to_upper() != ch:
			uns += 1
	kelime[kel] = cur
	var H := hk.size()
	var ses := _ses_bilgi(anahtar)
	var bas := 0.0
	var son := sure
	if not ses.is_empty():
		bas = minf(float(ses[0]), sure)
		son = clampf(float(ses[1]), bas, sure)
	elif anahtar != "" and sure > 1.0:
		bas = JM_BAS
		son = sure - JM_KUY
	_json = son
	if KonusGovde.KONUS_BAS and head != null:
		if _kb == null:
			_kb = KonusGovde.Bas.new(self)
		_kb.satir(metin, bas, son, ses, _t - _jbas)
	# Kısa satır ("Oku.", "...Evet?"): kol jesti yok (baş ve ağız)
	if H <= 4 or son < 1.4:
		return
	var son_nk := "."
	if not sinir.is_empty() and int(sinir[-1][0]) == H:
		son_nk = String(sinir[-1][1])
	# İç sınırlar: [hece, noktalama, önceki öbeğin bitişi, sonrakinin başı] (zaman -1: henüz yok)
	var ic: Array = []
	for s: Array in sinir:
		if int(s[0]) > 0 and int(s[0]) < H and (ic.is_empty() or int(ic[-1][0]) != int(s[0])):
			ic.append([int(s[0]), String(s[1]), -1.0, -1.0])
	# Hece zamanı: sesli satırda konuşulan süreye eşit (durak sessiz), sessizde satıra eşit (noktalama bir hece yeri)
	var bol: Array = []               # konuşulan bölütler [t0, t1]
	if not ses.is_empty():
		var tt := bas
		for d: Array in ses[2]:
			if float(d[1]) >= son:
				break
			if float(d[0]) > tt + JS_BOLUT:
				bol.append([tt, float(d[0])])
			tt = maxf(tt, float(d[1]))
		bol.append([tt, son])
	var S := 0.0
	for b: Array in bol:
		S += float(b[1]) - float(b[0])
	var zaman := func(f: float) -> float:     # konuşmanın f kesrindeki gerçek zaman
		if bol.is_empty() or S <= 0.0:
			return f * son
		var k := f * S
		for b: Array in bol:
			var L := float(b[1]) - float(b[0])
			if k <= L:
				return float(b[0]) + k
			k -= L
		return son
	if not bol.is_empty():
		# Duraklar sınırlara: her durağın konuşma kesrine en yakın boş noktalama sınırı (sırayı bozmadan, kesir farkı < 0,18)
		var once := 0.0
		var son_i := -1
		var yeni: Array = []
		for bi in bol.size() - 1:
			once += float(bol[bi][1]) - float(bol[bi][0])
			var g := once / S
			var en := -1
			for j in range(son_i + 1, ic.size()):
				if absf(float(ic[j][0]) / H - g) < 0.18 and (en < 0 or absf(float(ic[j][0]) / H - g) < absf(float(ic[en][0]) / H - g)):
					en = j
			if en >= 0:
				ic[en][2] = float(bol[bi][1])
				ic[en][3] = float(bol[bi + 1][0])
				son_i = en
			elif float(bol[bi + 1][0]) - float(bol[bi][1]) >= 0.2:
				var h := clampi(int(round(g * H)), 1, H - 1)
				yeni.append([h, ",", float(bol[bi][1]), float(bol[bi + 1][0])])
		# Konuşmada durağı olmayan noktalama sınırı öbeği bölmez (TH_01 "Arşiv... biraz dağınık": ses durmadan sürüyor,
		# jest söz ortasında kalkıyordu)
		var duz: Array = []
		for c: Array in ic:
			if float(c[2]) >= 0.0:
				duz.append(c)
		for y: Array in yeni:
			var var_mi := false
			for c: Array in duz:
				if int(c[0]) == int(y[0]):
					var_mi = true
			if not var_mi:
				duz.append(y)
		duz.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		# Hece sırasıyla zaman sırası çelişen sınır düşer (eşlenmemiş durağın hecesi kesirden tahmin: eşlenen sınırın
		# ötesine düşebiliyor, öbek eksi süreli kalıyordu; D3_R_11 11. hece 5,2 sn, 12. hece 4,55 sn)
		ic = []
		for c: Array in duz:
			if ic.is_empty() or float(c[2]) > float(ic[-1][3]):
				ic.append(c)
	if ses.is_empty() and not ic.is_empty():
		# Metin modeli: sınır zamanı = baş + önceki hecelerin ağırlıklı süresi + önceki duraklar (+ uzama); hece süresi satırın
		# kalan konuşma süresinden. Kısa öbekteki virgül bölmez
		var kul: Array = []
		var hp := 0
		for c: Array in ic:
			if String(c[1]) == "," and int(c[0]) - hp < JM_VIRGUL:
				continue
			kul.append(c)
			hp = int(c[0])
		var cw := PackedFloat32Array([0.0])
		for w in hag:
			cw.append(cw[-1] + w)
		var top := 0.0
		for c: Array in kul:
			top += float(JM_DURAK.get(String(c[1]), 0.3)) + JM_UZAMA
		var k := 1.0
		if son - bas - top < JM_HECE_EN * cw[H] and top > 0.0:
			k = maxf(0.0, son - bas - JM_HECE_EN * cw[H]) / top
		var r := (son - bas - top * k) / cw[H]
		var acc := 0.0
		for c: Array in kul:
			var p := float(JM_DURAK.get(String(c[1]), 0.3))
			c[2] = bas + r * cw[int(c[0])] + acc + JM_UZAMA * k
			c[3] = float(c[2]) + p * k
			acc += (p + JM_UZAMA) * k
		ic = kul
	_jtep = (ses[3] as Array).map(func(p): return float(p[0])) if ses.size() > 3 else []
	var obekler: Array = []
	var h0 := 0
	var t0 := bas
	for i in ic.size() + 1:
		var h1: int = int(ic[i][0]) if i < ic.size() else H
		var t1: float = son
		var nk := son_nk
		var t_sonra := son
		if i < ic.size():
			nk = String(ic[i][1])
			if float(ic[i][2]) >= 0.0:
				t1 = float(ic[i][2])
				t_sonra = float(ic[i][3])
			else:
				t1 = zaman.call(float(h1) / H)
				t_sonra = t1
		var ns := h1 - h0
		if ns > 0 and t1 > t0:
			# Vurgu: en çok heceli sözcüğün son hecesi (Türkçe sözcük vurgusu çoğunlukla sonda); ünlemde ilk sözcük de; sesi
			# varsa öbeğin en güçlü bir-iki enerji tepesi
			var ks := {}          # kelime -> [hece sayısı, son hece]
			for j in range(h0, h1):
				if not ks.has(hk[j]):
					ks[hk[j]] = [0, j]
				ks[hk[j]][0] += 1
				ks[hk[j]][1] = j
			var vur: Array = []
			var tep: Array = []
			if not ses.is_empty():
				for p: Array in ses[3]:
					if float(p[0]) >= t0 and float(p[0]) <= t1:
						tep.append(p)
				tep.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
			if not tep.is_empty():
				vur.append(float(tep[0][0]))
				if (nk == "!" or ns >= 9) and tep.size() > 1:
					vur.append(float(tep[1][0]))
			else:
				var sira: Array = ks.values()
				sira.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
				var hz := func(j: int) -> float:
					return t0 + (float(j - h0) + 0.5) / ns * (t1 - t0)
				vur.append(hz.call(int(sira[0][1])))
				if nk == "!" and sira.size() > 1:
					vur.append(hz.call(int(ks.values()[0][1])))
				elif ns >= 9 and sira.size() > 1:
					vur.append(hz.call(int(sira[1][1])))
			vur.sort()
			var ben := false
			for w in ks.keys():
				if String(kelime.get(w, "")) in JP_BEN:
					ben = true
			var tur: Array = KonusGovde.soz_turu(ks, kelime, nk, ben) if KonusGovde.JEST_TUR else ["", -1]
			obekler.append([t0, t1, ns, nk, vur, ben, tur[0], t0 + (float(int(tur[1]) - h0) + 0.5) / ns * (t1 - t0) if int(tur[1]) >= 0 else t0])
		h0 = h1
		t0 = t_sonra
	_jplan_obekler(obekler, son)


## Öbeklere jest ve vuruş dağıtımı. Açıklama jesti sayısı satır süresinden (~3 sn'de bir, 1-3; 1,4-2,2 sn'lik satırda
## yarı yarıya bir; metinsizde jest ve dinlenme sırayla): öbekler hece sayısı (+ soru/ünlem, + "ben/biz") ağırlığıyla seçilir;
## seçilmeyen öbekte eller dinlenir. Vuruş yalnız jest yapan elde.
func _jplan_obekler(obekler: Array, sure: float) -> void:
	var r_dolu := beam_arm or (_held != null and not _held_read) \
			or (not _doluel0 and _held == null and _el_dolu(1))       # Rig 'r' kolu fenerde/eşyada: jest 'l' eliyle
	var l_dolu := tuck_l or (not _doluel0 and _el_dolu(0))
	# W19 FX-A: satır başındaki kısa öbek ("Yönetmelik" 0,04-0,66, "Bay Tolga." 0-0,82, "Nihat Bey." 0,02-0,56 sn) aşağıdaki
	# 0,6 sn tutma süzgecinde düşüyor, ilk jest ikinci öbekle kalkıyordu (tests/_fxa/plan_olc: ilk kalkış D3_R_13 0,60,
	# D3_M_05 0,46, D10A_N_01 1,04 sn; şerit s43/a3 riza konus2 jr 0,5 sn'de). Konuşan insan ilk sözcükte kalkan eli kısa
	# soluk boyunca tutar: ilk öbek süzgeçte düşüyor ve sonraki FXA_ILK_BIRLES içinde başlıyorsa ikisi tek öbek. GDERI_FXA0=1: eskisi
	if not _fxa0 and not _jgenel and obekler.size() >= 2:
		var o0: Array = obekler[0]
		var o1: Array = obekler[1]
		var tut0 := minf(float(o0[1]) + 0.15, sure - 0.35) - maxf(float(o0[0]), _jilk + JP_HAZIR)
		if (int(o0[2]) < 3 or tut0 < 0.6) and float(o1[0]) - float(o0[1]) < FXA_ILK_BIRLES:
			var bir: Array = [o0[0], o1[1], int(o0[2]) + int(o1[2]), o1[3], (o0[4] as Array) + (o1[4] as Array),
					bool(o0[5]) or bool(o1[5])] + ((o0 if String(o0[6]) != "" else o1).slice(6) if o0.size() > 6 and o1.size() > 6 else [])
			obekler = [bir] + obekler.slice(2)
	var hedef_n := 0
	if _jgenel:
		hedef_n = 0               # sayı yok: sırayla (aşağıda)
	elif sure >= 2.2:
		hedef_n = clampi(int(round(sure / 3.0 + randf_range(-0.3, 0.3))), 1, 3)
	elif randf() < 0.5 or (not _fxa0 and sure >= 1.2):
		hedef_n = 1
	var aday: Array = []
	for k in obekler.size():
		var o: Array = obekler[k]
		# Jest en az 0,6 sn tutulabilmeli (satır sonundan 0,35 sn önce iner): yoksa kalkıp hemen inen kol seğirme gibi
		if int(o[2]) < 3 or minf(float(o[1]) + 0.15, sure - 0.35) - maxf(float(o[0]), _jilk + JP_HAZIR) < 0.6:
			continue
		var a := float(o[2]) + (3.0 if o[3] in ["?", "!"] else 0.0) + (0.0 if k != 0 or _jgenel else (-2.0 if _fxa0 else FXA_ILK_PUAN)) \
				+ (2.0 if o[5] and JP_POZ else 0.0) + (KonusGovde.TUR_PUAN if KonusGovde.JEST_TUR and o.size() > 6 and String(o[6]) != "" else 0.0)
		aday.append([a * randf_range(0.6, 1.4), k])
	aday.sort_custom(func(x, y): return x[0] > y[0])
	var secili := {}
	if _jgenel:
		# Uydurma öbeklerde jest ve dinlenme sırayla (önceki öbek jestliyse dinlenmeyle başlar): tur 0 öbeklerin yarısını
		# (1-2) rastgele seçiyordu, konuşma sürdükçe (art arda satır) dinlenme payı 0,21-0,76 (HUD'suz D10A_TH_01 0,76;
		# çürütücü k2v1, ölçüt %15-60); kapsamayla seçince 0,08-0,67 (W19K2 tur 1 fh0_A)
		for x: Array in aday:
			if (int(x[1]) + (1 if _jart > 0 else 0)) % 2 == 0:
				secili[int(x[1])] = true
		aday.clear()
	# Kapsama: satırda iki elin de dinlendiği pay ~%50'yi geçmesin (plan ölçütü %15-60; sayı yalnız süreden gelince tek jestli
	# 3,8 ve 7,4 sn'lik satırlarda 0,64-0,66 ölçüldü: jo_olc sonra_a3); ikinci jest kalkık payı %75'in üstüne çıkarmaz (3,1 sn'lik
	# F_3'te iki jest birleşip satır boyu kalkık: hic 0,13, sonra_b5). Üç öbek art arda jest yok (_jart)
	var kap := 0.0
	var kis := {}                     # öbek -> en uzun jest (sn): kapsama tavanına sığsın diye kısaltılan
	for i in aday.size():
		var k: int = aday[i][1]
		if secili.size() >= hedef_n and (kap >= 0.5 * sure or secili.size() >= 4):
			break
		if (secili.has(k - 1) and (secili.has(k - 2) or secili.has(k + 1))) or (secili.has(k + 1) and secili.has(k + 2)):
			continue
		var ok: Array = obekler[k]
		var ka0 := maxf(float(ok[0]), _jilk + JP_HAZIR)
		var ks := minf(minf(float(ok[1]) + 0.15, sure - 0.35), ka0 + JP_UZUN) - ka0 + JP_HAZIR
		if not secili.is_empty() and kap + ks > 0.75 * sure:
			# Tavanı aşan jest atlanmaz, sığdığı kadar kısalır (en az 0,6 sn): metin modelinde 4,4 sn'lik D10A_N_INTRO
			# "Zaman Bürosu, Denetçi Nihat Zamanoğlu. Çalışıyorsunuz demek." tek jestte kalıp hiç 0,62-0,67 (W19K2 tur 1 fj4).
			# Kısalan jestin inişi de (kalkışı kadar, JP_HAZIR) tavana sayılır: saymayınca jest satır sonuna dek sürüp 3,1 sn'lik
			# D10A_F_3'te hiç 0,11/0,17, 4,2 sn'lik D12_N_03'te 0,13 (ölçüt >= 0,15; W19K2 tur 1 f5_B/f5_A, fT5)
			var sig := 0.75 * sure - kap - 2.0 * JP_HAZIR
			if sig < 0.6:
				continue
			kis[k] = sig
			ks = sig + JP_HAZIR
		secili[k] = true
		kap += ks
	for k in obekler.size():
		var o: Array = obekler[k]
		var t0: float = o[0]
		var t1: float = o[1]
		var ns: int = o[2]
		var nk: String = o[3]
		var gi := -1
		if secili.has(k) and _jart < 2 and (_doluel0 or not r_dolu or not l_dolu):      # iki eli dolu olan yalnız başıyla anlatır
			# "ben/biz" öbeği iki el almaz (D43O_F_02 "Biz çocuk değiliz": %10'luk iki el gi 6'nın önüne geçti, sonra_a6)
			if not r_dolu and not l_dolu and ns >= 6 and (k > 0 or _jgenel or (EL_DILI and sure >= 2.6)) and not (o[5] and JP_POZ) \
					and ((nk == "?" and randf() < 0.45 and not KonusGovde.JEST_TUR) or randf() < (float(_el_dili()["iki"]) * (KonusGovde.IKI_PAY if KonusGovde.JEST_TUR else 1.0) if EL_DILI else 0.1)):
				gi = 9 if JP_POZ else 1   # iki el (4, Fatih'te anatomik sağ bilek omuz çizgisinin yalnız 3 cm içinde: poz_yer)
			else:
				var el := _el_baskin if randf() < (float(_el_dili()["tek"]) if EL_DILI else 0.8) else ("l" if _el_baskin == "r" else "r")
				if not _jplan.is_empty() and float(_jplan[-1][1]) > t0 - (0.45 if EL_DILI else 0.8) and JEST_EL[int(_jplan[-1][2])] in ["r", "l"]:
					el = JEST_EL[int(_jplan[-1][2])]       # süren jestin eli
				if o[5] and JP_POZ and not l_dolu and randf() < 0.75:
					el = "l"                                # "ben/biz": anatomik sağ el göğse
				if r_dolu:
					el = "l"
				elif l_dolu:
					el = "r"
				if not JP_POZ:
					gi = 2 if el == "l" else 0
				elif el == "l":
					gi = 6 if o[5] else (7 if randf() >= 0.55 else 10)
				else:
					gi = 5 if randf() >= 0.5 else 8
				# Aynı tek elli poz art arda gelmesin (robot tekrarı): kesme <-> açıklama
				if not _jplan.is_empty() and int(_jplan[-1][2]) == gi and t0 - float(_jplan[-1][1]) >= 0.7 and JP_POZ:
					gi = {8: 5, 5: 8, 10: 7, 7: 10, 6: 10}.get(gi, gi)
			var tur: String = o[6] if o.size() > 6 else ""
			if gi >= 0 and tur != "":
				var tel: String = JEST_EL[gi] if JEST_EL[gi] != "iki" else _el_baskin
				if tur == "isaret" and nk == "?" and t1 - float(o[7]) > 0.7 and maxf(t0, _jilk + JP_HAZIR) + 0.6 < float(o[7]) + 0.35:
					# "Bu şehir alınacak mı?": el önce yönü gösterir, sonra avuç açılıp cevabı bekler
					var ta := maxf(t0, _jilk + JP_HAZIR)
					t0 = float(o[7]) + 0.35
					_jplan.append([ta, t0 - JP_HAZIR, KonusGovde.TUR_POZ["isaret"][tel], randf_range(0.5, 1.0), 3])
					_jvur.append([float(o[7]) - 0.05, tel, JP_VURUS])
					tur = "soru"
				gi = KonusGovde.TUR_POZ[tur][tel]
			if gi >= 0 and KonusGovde.DINLEN and JP_POZ:
				gi = _jpoz_sec(JEST_EL[gi], tur, bool(o[5]), _jbas + t0)
		if gi >= 0:
			var a0 := maxf(t0, _jilk + JP_HAZIR)        # ilk 0,3 sn dinlenme (katman geçişi)
			var a1 := minf(minf(minf(t1 + 0.15, sure - 0.35), a0 + JP_UZUN), a0 + float(kis.get(k, JP_UZUN)))
			if KonusGovde.JEST_TUR and nk == "?" and k == obekler.size() - 1 and not _jgenel:
				a1 = maxf(sure, a0 + 0.6) + 9.0      # soru: el söz bitene dek inmez, sonra _jtut_sec
			if a1 - a0 >= 0.6:
				if not _jplan.is_empty() and int(_jplan[-1][2]) == gi and a0 - float(_jplan[-1][1]) < 0.7:
					# Aynı jest süren öbekte sürer; JP_UZUN'u aşacaksa kesilmez, eşi poza geçer (FORM_6: birleşen jest 1,8 sn'de
					# kesilip öbeğin vuruşu jestin dışında kalmıştı, sonra_a3)
					var es: int = {8: 5, 5: 8, 10: 7, 7: 10, 6: 10, 9: 7 if _el_baskin == "l" else 5}.get(gi, gi) if JP_POZ else gi
					if a1 - float(_jplan[-1][0]) <= JP_UZUN + 0.3 or es == gi:
						_jplan[-1][1] = minf(a1, float(_jplan[-1][0]) + JP_UZUN + 0.3)
						a1 = float(_jplan[-1][1])
					else:
						gi = es
						_jplan.append([a0, a1, gi, randf_range(0.5, 1.0), _el_bicimi(gi, nk)])
				else:
					_jplan.append([a0, a1, gi, randf_range(0.5, 1.0), _el_bicimi(gi, nk)])
				_jart += 1
				var bel: String = JEST_EL[gi] if JEST_EL[gi] != "iki" else _el_baskin
				var ilk_v := true
				for tv: float in o[4]:
					if tv > a0 - 0.1 and tv < a1:
						_jvur.append([tv - 0.05, bel, JP_VURUS * (1.25 if nk == "!" else 1.0) * (KonusGovde.VURUS_ILK if ilk_v or not KonusGovde.JEST_TUR else KonusGovde.VURUS_SONRA)])
						ilk_v = false
			else:
				gi = -1
		if gi < 0:
			_jart = 0
	if KonusGovde.JEST_TUR and not _jgenel and not (r_dolu and l_dolu):
		_jplan_bosluk(obekler, sure, r_dolu, l_dolu)
	if KonusGovde.DINLEN:
		_jplan_ara_vur()
	if sert:
		for i in _jplan.size():
			var g: int = KonusGovde.SERT_POZ.get(int(_jplan[i][2]), int(_jplan[i][2]))
			if i > 0 and int(_jplan[i - 1][2]) == g:
				g = KonusGovde.SERT_ES.get(g, g)
			_jplan[i][2] = g
			_jplan[i][4] = 0 if g == 6 else 1      # el düz ve bitişik
	# Kısa arada (< 0,45 sn) el inip hemen yeniden kalkmasın (seğirme): önceki jest sonrakinin hazırlığına dek tutulur
	for i in range(_jplan.size() - 1):
		var ara := float(_jplan[i + 1][0]) - JP_HAZIR - float(_jplan[i][1])
		if ara > 0.0 and ara < 0.45:
			_jplan[i][1] = float(_jplan[i + 1][0]) - JP_HAZIR


## AYNI JEST İKİ KEZ GELMEZ: kişinin son sözlerinde kullandığı pozlar (poz -> son kullanıldığı _t). KonusGovde.SOHBET_ARA susunca silinir
var _jgec := {}
var _jgec_son := -1e9


func _jpoz_sec(el: String, tur: String, ben: bool, an: float) -> int:
	if _t - _jgec_son > KonusGovde.SOHBET_ARA:
		_jgec.clear()
	_jgec_son = maxf(_jgec_son, an)
	var son := _jgec.duplicate()
	for j: Array in _jplan:
		son[int(j[2])] = maxf(float(son.get(int(j[2]), -1e9)), _jbas + float(j[0]))
	var gosteren := _held != null and not _held_read
	var esya: Node = _held.get_child(0) if gosteren and _held.get_child_count() > 0 else null
	if esya != null and el == "l" and not son.has(KonusGovde.SATIR) and esya.has_meta("_gd_yaprak") and not esya.has_meta("_gd_goster_yok") \
			and (esya.get_meta("_gd_yaprak") as AABB).size != Vector3.ZERO and an - _jbas > 1.2:
		return KonusGovde.SATIR
	if ben and el == "l" and not gosteren and not son.has(KonusGovde.KALP):
		return KonusGovde.KALP
	if tur != "" and el != "iki" and not son.has(KonusGovde.TUR_POZ[tur][el]):
		return KonusGovde.TUR_POZ[tur][el]
	if el == "iki":
		if not son.has(9):
			return 9
		el = _el_baskin
	var en := -1e9
	var gi := -1
	for g: int in KonusGovde.GENEL_POZ[el]:
		# En uzun süredir gelmeyen; öbür elin aynı biçimi de yakın zamanda gelmediyse
		var p := minf(an - float(son.get(g, -1e9)), 60.0) + 0.6 * minf(an - float(son.get(KonusGovde.POZ_ES[g], -1e9)), 10.0) + randf_range(0.0, 4.0)
		if p > en:
			en = p
			gi = g
	return gi


## Jest içinde el 1 sn'den uzun aynen durmaz: sesin öbür tepelerinde (yoksa eşit aralıkla) küçük vuruşlar
var _jtep: Array = []

func _jplan_ara_vur() -> void:
	for j: Array in _jplan:
		_jgec[int(j[2])] = maxf(float(_jgec.get(int(j[2]), -1e9)), _jbas + float(j[0]))
		var el: String = JEST_EL[int(j[2])] if JEST_EL[int(j[2])] != "iki" else _el_baskin
		var vur: Array = []
		for v: Array in _jvur:
			if v[1] == el and float(v[0]) > float(j[0]) - 0.15 and float(v[0]) < float(j[1]) + 0.1:
				vur.append(float(v[0]))
		var son := minf(float(j[1]), _json - 0.1 if _json > 0.0 else 1e9)
		var aday: Array = _jtep.filter(func(x): return x > float(j[0]) - 0.05 and x < son)
		var t := float(j[0]) + randf_range(0.05, 0.25)
		while t < son:
			aday.append(t)
			t += randf_range(0.55, 0.8)
		for a: float in aday:
			if vur.all(func(x): return absf(x - (a - 0.05)) >= KonusGovde.ARA_VUR):
				vur.append(a - 0.05)
				_jvur.append([a - 0.05, el, JP_VURUS * randf_range(KonusGovde.ARA_VUR_GUC.x, KonusGovde.ARA_VUR_GUC.y)])


## Söz sürerken eller KonusGovde.DIN_EN'den uzun dinlenmez (Firuz 33o: 3 sn el kemerde konuşuyordu): araya, o sırada söylenen öbeğin
## vurgularıyla tek elli kısa jest konur. Sessiz araya ve satırın son 0,35 sn'sine konmaz
func _jplan_bosluk(obekler: Array, sure: float, r_dolu: bool, l_dolu: bool) -> void:
	for tur in (maxi(6, int(sure)) if KonusGovde.DINLEN else 6):
		var t := 0.0
		var yer := -1
		var yeni: Array = []
		for i in _jplan.size() + 1:
			var arada := i < _jplan.size()
			var son: float = float(_jplan[i][0]) if arada else sure - 0.35
			if son - t > KonusGovde.DIN_EN:
				for o: Array in obekler:
					var bek := randf_range(0.7, 1.2) if i > 0 else 0.0
					if KonusGovde.DINLEN and i > 0:
						# Ara kısaysa ya da öbür el boşsa inen elin ardından hemen başlar; uzunsa el önce dinlenir
						bek = 0.3 if son - t < 2.2 or (not r_dolu and not l_dolu and randf() < 0.5) else randf_range(0.8, 1.1)
					var a0 := maxf(maxf(float(o[0]) - (0.25 if KonusGovde.DINLEN else 0.0), t + bek), _jilk + JP_HAZIR)
					var a1 := minf(minf(float(o[1]) + 0.15, son - (JP_HAZIR if arada else 0.0)), a0 + randf_range(KonusGovde.BOSLUK_SN.x, KonusGovde.BOSLUK_SN.y))
					if a1 - a0 >= 0.6:
						yer = i
						yeni = [a0, a1, o]
						break
			if yer >= 0 or not arada:
				break
			t = maxf(t, float(_jplan[i][1]))
		if yer < 0:
			return
		var el := _el_baskin if randf() < 0.6 else ("l" if _el_baskin == "r" else "r")
		if yer >= 2 and JEST_EL[int(_jplan[yer - 1][2])] == JEST_EL[int(_jplan[yer - 2][2])] and JEST_EL[int(_jplan[yer - 1][2])] != "iki" \
				and randf() < KonusGovde.EL_DEGIS:
			el = "r" if JEST_EL[int(_jplan[yer - 1][2])] == "l" else "l"
		if KonusGovde.DINLEN and yer > 0 and float(yeni[0]) - float(_jplan[yer - 1][1]) < 0.6 and JEST_EL[int(_jplan[yer - 1][2])] != "iki":
			el = "r" if JEST_EL[int(_jplan[yer - 1][2])] == "l" else "l"
		el = "l" if r_dolu else ("r" if l_dolu else el)
		var gi := (7 if randf() < 0.5 else 10) if el == "l" else (5 if randf() < 0.5 else 8)
		if (yer > 0 and int(_jplan[yer - 1][2]) == gi) or (yer < _jplan.size() and int(_jplan[yer][2]) == gi):
			gi = {8: 5, 5: 8, 10: 7, 7: 10}[gi]
		if yeni[2].size() > 6 and String(yeni[2][6]) != "":
			gi = KonusGovde.TUR_POZ[yeni[2][6]][el]
		if KonusGovde.DINLEN:
			gi = _jpoz_sec(el, String(yeni[2][6]) if yeni[2].size() > 6 else "", bool(yeni[2][5]), _jbas + float(yeni[0]))
		_jplan.insert(yer, [yeni[0], yeni[1], gi, randf_range(0.5, 1.0), _el_bicimi(gi, String(yeni[2][3]))])
		var ilk := true
		for tv: float in yeni[2][4]:
			if tv > float(yeni[0]) - 0.1 and tv < float(yeni[1]):
				_jvur.append([tv - 0.05, el, JP_VURUS * (KonusGovde.VURUS_ILK if ilk else KonusGovde.VURUS_SONRA)])
				ilk = false


## Metinsiz konuşmada dinlenme öbeği en çok bu kadar (sn; jest öbeği 0,9-2,2). Dinlenme de 2,2 sn'ye çıkınca art arda
## satırda (talking düşmez, plan sürer) 3,1 sn'lik satır dinlenmeyle başlayıp hiç 0,73 (W19K2 tur 1 fh1_A D43O_F_02; ölçüt
## %15-60). 0,9'un altında el inmeden kalkar (jestler arası < 0,45 sn tutulur)
const JP_GENEL_DIN := 1.4


## Ortam sohbetinde (Person.chatting, _ambient_chat) konuşmanın sonu biliniyor (Person._chat_t, 2,5-5,5 sn): uydurma plan
## oraya dek kurulur (_jplan_obekler'in satır sonu payıyla el sondan 0,35 sn önce dinlenmede), 1,4 sn'den kısa sohbette kol
## jesti yok (HUD'lu yolun kısa satır kuralı). Sonu bilinmeyen metinsiz konuşmada kol konuşma bitince jestte kalabiliyor,
## GDeri katmanı 0,2 sn'de Tripo'ya geçerken bilek tek karede 13,5 cm (çürütücü k2v2 pA_hud0; HEAD aynı satırda 15,3).
## Satır başından sn; yoksa -1
var _jgenel_son := -1.0


func _sohbet_kalan() -> float:
	if owner == null or owner.get("chatting") != true or owner.get("talking") == true:
		return -1.0
	var k = owner.get("_chat_t")
	return float(k) if k != null and float(k) > 0.0 else -1.0


## Metinsiz konuşma (sahne betiği, ortam sohbeti): 3 uydurma öbek daha; jestli ve dinlenen öbek sırayla (_jplan_obekler)
func _jplan_uzat() -> void:
	var t := maxf(_json, 0.0)
	var son := _jgenel_son if _jgenel_son > 0.0 else 1e9
	if _jgenel_son > 0.0 and (_jgenel_son < 1.4 or son - t < 0.9):
		_json = maxf(_json, son)
		return
	var obekler: Array = []
	var off := 1 if _jart > 0 else 0
	for i in 3:
		if t >= son - 0.35:
			break
		var d := randf_range(0.9, 2.2) if (i + off) % 2 == 0 else randf_range(0.9, JP_GENEL_DIN)
		# Satır başındaki jest öbeği kol ancak _jilk + JP_HAZIR'da pozdayken en az 0,6 sn tutulacak kadar uzun (satır sonu
		# 0,15 sn payıyla): kısa çıkınca _jplan_obekler'in süzgecinde düşüyor, satır ~2,4 sn dinlenmeyle başlayıp hiç 0,68
		# (W19K2 tur 1 fh2_A D10A_TH_WRONG_2 planı yalnız [2,46-3,60]; ölçüt <= 0,60)
		if t <= 0.0 and (i + off) % 2 == 0:
			d = maxf(d, _jilk + JP_HAZIR + 0.6 - 0.15 + 0.05)
		var ns := int(d / 0.17)
		obekler.append([t, t + d, ns, "." if randf() < 0.7 else ",", [t + d * randf_range(0.55, 0.85)], false])
		t += d + 0.25
	_jplan_obekler(obekler, son if _jgenel_son > 0.0 else t + 100.0)
	_json = t


## KOLUN GEÇİŞİ (KonusGovde.GECIS): yay bütün eklemleri aynı anda ve hemen en hızlı hâlinde başlatıyordu (0,25 sn). Kol başına, hedefi
## değişince: önce omuz, sonra dirsek, en son bilek; süre açıyla uzar (0,35-0,6 sn); büyük kalkışta kol önce azıcık geri gider, sonda azıcık
## aşıp oturur. Yay yalnız kalan köşeleri yumuşatır
const JR_IX := [[0, 1, 4, 6, 8, 10], [2, 3, 5, 7, 9, 11]]
var _jr_a := PackedFloat32Array()
var _jr_h := PackedFloat32Array()
var _jr_c := PackedFloat32Array()
var _jr_t := [-1e9, -1e9]
var _jr_s := [0.4, 0.4]
var _jr_b := [false, false]


func _jrampa(hd: PackedFloat32Array) -> PackedFloat32Array:
	if _jr_c.size() != 12 or _jy_bas_t == _t:
		_jr_a = _jy.duplicate()
		_jr_h = _jy.duplicate()
		_jr_c = _jy.duplicate()
	var o := hd.duplicate()
	for k in 2:
		var ix: Array = JR_IX[k]
		var f := absf(hd[ix[5]] - _jr_h[ix[5]]) * 0.4
		for n in 3:
			f = maxf(f, absf(hd[ix[n]] - _jr_h[ix[n]]))
		if f > 0.12:
			var yol := 0.0
			for n in 6:
				_jr_a[ix[n]] = _jr_c[ix[n]]
				if n < 3:
					yol = maxf(yol, absf(hd[ix[n]] - _jr_c[ix[n]]))
			_jr_t[k] = _t
			_jr_s[k] = clampf(KonusGovde.GECIS.x + KonusGovde.GECIS.y * yol, KonusGovde.GECIS.z, KonusGovde.GECIS.w)
			_jr_b[k] = hd[ix[2]] < _jr_c[ix[2]] - 0.5
		for n in 6:
			var u: float = (_t - float(_jr_t[k]) - float(KonusGovde.SIRA[n])) / float(_jr_s[k])
			var s := smoothstep(0.0, 1.0, u)
			if _jr_b[k] and n < 5 and u > 0.0:
				if u < 0.3:
					s -= KonusGovde.GECIS_ON * sin(PI * u / 0.3)
				elif u > 0.8 and u < 1.5:
					s += KonusGovde.GECIS_SON * sin(PI * (u - 0.8) / 0.7)
			o[ix[n]] = lerpf(_jr_a[ix[n]], hd[ix[n]], s)
	_jr_h = hd
	_jr_c = o
	return o


## Kritik sönümlü yay (60 Hz alt adım): kanal 0-9 hız sınırlı (JP_HIZ), 10-11 (el ağırlığı) ω × JP_OM_W. JP_YAY_EN'den
## uzun aralıkta (görüş dışında biriken rig_dt: seyrek güncellenen kalabalık) yay hedefte durur: alt adım sayısı delta'yla
## büyüyordu, konuşan kişide 30 sn'lik tek update 4,2 ms (çürütücü k2v2 perf3; HEAD 0,05 ms)
func _jyay(delta: float, hd: PackedFloat32Array, om: float, bas := 0) -> void:
	if delta > JP_YAY_EN:
		for i in range(bas, 12):
			_jy[i] = hd[i]
			_jv[i] = 0.0
		return
	var adim := maxi(1, int(ceil(delta * 60.0)))
	var h := delta / adim
	for _s in adim:
		for i in range(bas, 12):
			var o := om if i < 10 else om * JP_OM_W
			_jv[i] += (o * o * (hd[i] - _jy[i]) - 2.0 * o * _jv[i]) * h
			if i < 10:
				_jv[i] = clampf(_jv[i], -JP_HIZ, JP_HIZ)
			_jy[i] += _jv[i] * h


## Yay devralışında dönüş (tepki kilidi konuşurken bitti; kol kalkık ya da açık kaldı). W19K2 tur 0 bunu emote() sonunda
## kilit sürerken sabit dinlenme pozuna tek aşamalı Euler dönüşüyle yapıyordu: kilit 2,2 katına uzuyor
## (surprise 0,85 -> 1,85 sn; plan adım 8 ölçütü <= 1,3x) ve baş üstünden inen kollar yanda tam T-pozundan geçiyordu
## (3 hikmet konus on34 #12-#13, eller gövdeden ~60 cm; plan "Reddedilen D": sabit dinlenmeye Euler dönüşü). Şimdi kilit
## HEAD'deki gibi biter (emote'a dokunulmaz; adım 8 birleşince tepki kendi önceki pozuna döner ve bu dal ancak küçük bir
## farkı kapatır) ve konuşma yayı görünen pozdan devralır:
## - Yol: başlangıç (P0) -> yayın o anki çıktısı (P1), açı uzayında düz (kol, yana açıklık ve dirsek aynı ilerlemeyle):
##   baş üstündeki kol kendi açıklık düzleminde önden-yandan iner, el yüksekliği tekdüze azalır, dirsek açık kalır.
##   W19K2 tur 1 çekim pozluydu (JP_DON_ARA, dirsek -1,3; yana açıklık yolun ilk %60'ında kapanıyordu): açıklık önce
##   kapanınca kol baş üstünde dikleşip yükseliyor, sonra bükülen dirsekle eller yüzün önünden "pençe" gibi geçiyordu; ağırlık
##   yolun %55'inde sönünce GDeri _kol_sark yarı inmiş kolu yana savuruyordu (çürütücü k2v2, 3 hikmet konus şeridi #9-#17,
##   ~1,2 sn çırpınma, puan 5).
## - Süre: en uzun kol yolunun açısı / JP_DON_HIZ (JP_DON_EN..JP_DON_UZUN); ilerleme smoothstep (uçlarda hız 0).
## - Dönen kolun jest ağırlığı yolun JP_DON_SARK'ına dek 1, sonra 0'a iner (jest_agirlik): GDeri _kol_sark ağırlık kadar
##   gevşer; ağırlık 0'ken baş üstündeki kolu tek karede sarkıtıyordu (W19K2 hik_s2: yay karışımı tek başına 27,8 m/s).
## GDERI_JDON0=1: eski düz geçiş (smoothstep, ağırlıksız).
static var JP_DON := not OS.has_environment("GDERI_JDON0")
## Kol "yukarıda": omuz x bundan küçük (el omuz hizasına yakın ya da üstünde; W19K2 tur 1 bebek açısı -> bilek yoklaması,
## Hikmet: x -1,57'de el omuz hizasında önde)
const JP_DON_YUKSEK := -1.2
## Dönen kolun ağırlığı yolun bu kesrine dek 1 (sonra söner): kol o noktada dinlenmeye ~%15 açıda (baş üstünden x ~-0,4,
## yana açıklık dinlenmenin ~0,07 rad dışında: _kol_sark'ın KOL_SARK_EN'i 0,18 altında, dokunmaz). Tur 1'in 0,55'inde kol
## yarı yoldayken (el bel hizasında, yanda) ağırlık sönüyor, _kol_sark onu yana itiyordu (k2v2 şerit #16-#19, jl 0,98 -> 0,22)
const JP_DON_SARK := 0.85
## Süre = en uzun kol yolu (rad, açı uzayında P0 -> P1) / JP_DON_HIZ. Surprise V'sinden (x -2,6, açıklık 0,5) dinlenmeye
## ~2,65 rad. W19K2 tur 2 (D3_H_17, jest hedefli 'l' kolu): 2,8 ile 0,95 sn, bilek tepesi 2,32 m/s; 2,4 ile 1,86 / 1,98.
## Dönüş satır sonundan taşınca (Müfide "Oku." surprise, k1 kolları dinlenene dek katman 2'de tutuyor) 2,4'te tepe 2,08 / 2,32
## (adım 17 konuşma sonu ölçütü < 2): 1,9 ile 1,73 / 1,92, D3_H_17 1,80 / 1,74 (1,35 sn; t2bK2, t2_hikG)
const JP_DON_HIZ := 1.9
const JP_DON_EN := 0.25
## Üst sınır: 2,65 rad / 1,9 = 1,39 sn sığsın (1,2 süreyi kırpıp tepe hızı %16 artırırdı)
const JP_DON_UZUN := 1.4
## Kalkık koldan dönüşün biçimi (açı uzayında düz yolun üstüne). Hepsi aynı ilerlemeyle giderken kol omuz hizasından
## geçerken bilek 26 cm yanda (önden bakışta yana açık kol) ve jest hedefli kolun dirseği kol daha yukarıdayken bükülüp el
## başın yanından geçiyordu (W19K2 tur 2 t2_hik, D3_H_17). Açıklık 1 - (1 - b)² ile kapanınca omuz hizasında 23 cm
## (t2_hikG; oyunda 3 hikmet konus t7_3 #14-#20 önden kollar yatay açık), yolun ilk 0,4'ünde kapanınca 18 cm
## (t2_hikH0.4), yolun ortasında dinlenmenin 0,12 rad içine inince 12 cm = dinlenmedeki yanal (11 cm): kol yandan değil
## önden iner; 0,2 ile 7 cm, ama jest hedefli kol orta çizgiyi 11 cm geçiyor (0,12 ile 10, önce 9). Yükselen kare yok,
## tepe 1,80/1,74 m/s (t2_hikI0.12; burulma/avuç harmanıyla t3_hik 1,80/1,83). Omuz silkme gibi kalkık olmayan kol bu
## biçimi almaz (kol yanda iner; dirsek gövdeye yaklaşmasın)
const JP_DON_YAN := 0.4
const JP_DON_ICE := 0.12
## Konuşma bitince kollar bu kadar (sn) daha konuşma yayında kalır (plan yok: dinlenmeye iner). GDeri katmanı konuşma bitince
## 0,2 sn'de bebekten Tripo boşta animasyonuna geçer; bu sırada boşta dalının kıpırdanması (_fidget) bebeğin kolunu öne-yukarı
## kaldırıyor (x -1,26), karışımda bilek tek karede 17 cm (W19K2 n8_A fatih D10A_F_3 sonu 17,2, n8_B 17,3; çürütücü k2v1
## 16,9; HEAD 14-15 cm). Katman inene dek yay sürünce aynı satır sonu 5,0 cm (r1_B). GDERI_JDON0 ile kapalı.
const JP_SON_TUT := 0.3


func _jdon_kur(bas: PackedFloat32Array, gizli: bool) -> void:
	_jdon_sure = 0.0
	_jdon_kol = [false, false]
	_jdon_ust = [false, false]
	if gizli:
		return
	if not JP_DON:
		var uzak := 0.0
		for i in 6:
			uzak = maxf(uzak, absf(bas[i] - _jy[i]))
		if uzak > 0.3:
			_jdon = bas
			_jdon_c = PackedFloat32Array([0, 0, 0, 0, 0, 0])
			for i in 6:
				_jdon_c[i] = (bas[i] + _jy[i]) * 0.5
			_jdon_kol = [true, true]
			_jdon_t = _t
			_jdon_sure = clampf(uzak / 3.0, 0.3, 0.9)
		return
	_jdon = bas
	_jdon_ek = jest_ek
	var en := 0.0
	for k in 2:
		var ix: Array = [0, 1, 4] if k == 0 else [2, 3, 5]
		var fark := 0.0
		var L := 0.0
		for i: int in ix:
			fark = maxf(fark, absf(bas[i] - _jy[i]))
			L += pow(bas[i] - _jy[i], 2.0)
		if fark <= 0.05:
			continue
		_jdon_kol[k] = true
		_jdon_ust[k] = _jdon_yuksek(bas, k)
		en = maxf(en, sqrt(L))
	if _jdon_kol[0] or _jdon_kol[1]:
		_jdon_t = _t
		_jdon_sure = clampf(en / JP_DON_HIZ, JP_DON_EN, JP_DON_UZUN)


## Bebek görünmüyor: GDeri modeli Tripo animasyonundan sürüyor (katman 1)
func _bebek_gizli() -> bool:
	var gd: Node = owner.get_node_or_null("GDeri") if owner else null
	return gd != null and gd.has_method("katman") and gd.katman() == 1


func _jdon_suruyor() -> bool:
	return JP_DON and ((_jdon_sure > 0.0 and (_jdon_kol[0] or _jdon_kol[1]) and _t - _jdon_t < _jdon_sure) \
			or (_jbirak_sure > 0.0 and _t - _jbirak_t < _jbirak_sure))


## Kol yukarıda ya da yana çok açık (k: 0 'r', 1 'l'; bas: [sağ x, sağ z, sol x, sol z, ...])
func _jdon_yuksek(bas: PackedFloat32Array, k: int) -> bool:
	var sg := 1.0 if k == 0 else -1.0
	return bas[2 * k] < JP_DON_YUKSEK or absf(bas[2 * k + 1] - sg * arm_rest_z) > 0.8


## Dinlenme pozu (k kolu: omuz x, z, dirsek); yay bundan başlar (bkz. _konus_jest)
func _jdin(k: int) -> PackedFloat32Array:
	if k == 0:
		return PackedFloat32Array([JP_DIN[0], arm_rest_z + JP_DIN[1], JP_DIN[4]])
	return PackedFloat32Array([JP_DIN[2], -arm_rest_z - JP_DIN[3], JP_DIN[5]])


## Ağırlığı tam olmayan (< JP_DON_TAM) kol yana JP_DON_ACIK'tan çok açıksa da dinlenmeden başlar ve dönüş yoluyla iner:
## tepki (shrug) kolu yana açıp dirseği bükerken o elin ağırlığı düşüktü (0,16: önceki öbekte dinleniyordu); kilit bitince
## GDeri _kol_sark açıklığın KOL_SARK_EN (0,18) üstünü (1 - ağırlık) kadar tek karede kapatıyordu (W19K2 tur 2 t2bK_shrug
## 'l' bilek 7,0 cm/kare; çürütücü k2v2 pK_shrug 6,3; HEAD tK_shrug 9,9). Şimdi o kare 1,0 cm, iki kol birlikte iner (t2bK2)
const JP_DON_ACIK := 0.18
const JP_DON_TAM := 0.9


## Yay yeniden başlarken k kolu dinlenme pozundan mı başlar (görünen pozdan değil): ağırlığı ~0, kol kalkık ya da ağırlık
## tam değilken yana açık
func _jdin_bas(k: int, bas: PackedFloat32Array, w: float) -> bool:
	if w < 0.1:
		return true
	if not JP_DON:
		return false
	var sg := 1.0 if k == 0 else -1.0
	return _jdon_yuksek(bas, k) or (w < JP_DON_TAM and sg * bas[2 * k + 1] - arm_rest_z > JP_DON_ACIK)


## Yay şimdi yeniden başlasa k kolunda dönüş yolu (_jdon_kur) başlar mı: başlangıç dinlenmeden ve görünen poz ondan uzak
func _jdon_baslar(k: int) -> bool:
	var bas := PackedFloat32Array([arm_r.rotation.x, arm_r.rotation.z, arm_l.rotation.x, arm_l.rotation.z,
			elbow_r.rotation.x if elbow_r else 0.0, elbow_l.rotation.x if elbow_l else 0.0])
	if not _jdin_bas(k, bas, _jw_el(10 + k) if _jy.size() == 12 else 0.0):
		return false
	var din := _jdin(k)
	var ix: Array = [0, 1, 4] if k == 0 else [2, 3, 5]
	for j in 3:
		if absf(bas[ix[j]] - din[j]) > 0.05:
			return true
	return false


## Dönen kolun ağırlık tabanı: yolun JP_DON_SARK'ına dek 1, sonra 0'a iner (bkz. _jdon_kur)
func _jdon_w(k: int) -> float:
	if not JP_DON or _jdon_sure <= 0.0 or not _jdon_kol[k]:
		return 0.0
	return 1.0 - smoothstep(JP_DON_SARK, 1.0, smoothstep(0.0, _jdon_sure, _t - _jdon_t))


## Gövdenin jestten önce davranması için: planın t anındaki jestinde (r, l) kollarının payı
func _jest_ileri(t: float, yalniz_sol: bool) -> Vector2:
	for j: Array in (_jplan if _konus0 else []):
		if t >= float(j[0]) - JP_HAZIR and t < float(j[1]):
			var jel: String = JEST_EL[int(j[2])]
			if (_holding[1] and jel != "l") or (_holding[0] and jel != "r"):
				return Vector2.ZERO
			return Vector2(1.0 if jel != "l" and not yalniz_sol else 0.0, 1.0 if jel != "r" else 0.0)
	return Vector2.ZERO


## t anındaki vurgu (0-1; r, l)
func _vurgu_ileri(t: float) -> Vector2:
	var o := Vector2.ZERO
	for v: Array in _jvur:
		var a: float = KonusGovde.Bas._darbe(t - float(v[0]), 0.16, 0.28) * float(v[2]) / JP_VURUS
		if v[1] == "r":
			o.x = maxf(o.x, a)
		else:
			o.y = maxf(o.y, a)
	return o


var kadraj_disi := false       # GDeri yazar: oyuncunun kamerasında görünmüyor (jest üç karede bir ilerler)
var _kdr_t := 0.0
var _kdr_n := 0


## Konuşurken kollar (model): plana göre hedef poz, yay, vuruş, tutuşta canlılık, dinlenen elde nefes.
## yalniz_sol: Rig 'r' eli eşya gösteriyor (_tutarken_jest), o kola dokunulmaz.
func _konus_jest(delta: float, yalniz_sol := false) -> void:
	if kadraj_disi and _jy.size() == 12:
		_kdr_t += delta
		_kdr_n += 1
		if _kdr_n < 3:
			_jy_son = _t
			_jw_tut = _t
			return
	delta = maxf(delta, _kdr_t) if _kdr_n > 0 else delta
	_kdr_t = 0.0
	_kdr_n = 0
	if _jy.size() != 12:
		_jy.resize(12)
		_jv.resize(12)
		_jy.fill(0.0)
		_jv.fill(0.0)
	if not (_fxd0 or _gizjest0) and not yalniz_sol and _bebek_gizli():
		_fxd_giz_son = _t
		return      # W20 FX-D GİZLİ JEST: kol görünmüyor (katman 1); yay görününce dinlenmeden başlar
	if _t - delta - _jy_son > 0.001:
		# Yay bir süre işlemedi (yeni konuşma, tepki kilidi, yürüme): kol kanalları şimdiki açılardan hızsız başlar (sıçrama
		# yok); ağırlık/burulma _jest_son_yay'dan sürüyorsa olduğu gibi, yoksa şimdiki değerlerinden
		var w10 := _jw_el(10)
		var w11 := _jw_el(11)
		_jy[0] = arm_r.rotation.x
		_jy[1] = arm_r.rotation.z
		_jy[2] = arm_l.rotation.x
		_jy[3] = arm_l.rotation.z
		_jy[4] = elbow_r.rotation.x if elbow_r else 0.0
		_jy[5] = elbow_l.rotation.x if elbow_l else 0.0
		# W20 FX-D GİZLİ JEST: önceki kare bebek gizli olduğu için atlandıysa da gizli sayılır (bebeğin kolu yürüyüş dalının
		# son pozunda kalmıştı; ondan dönüş yolu kurulunca ağırlık 6 kare 1'e çıkıp kol sarkıtmadan kopuyordu, sup_iz3)
		var gizli := _bebek_gizli() or (not (_fxd0 or _gizjest0) and _t - delta - _fxd_giz_son <= 0.001)
		# Bebek görünmüyordu (model Tripo boşta animasyonunda) ya da kolun jest ağırlığı ~0 (GDeri kolu sarkıtıyor): bebeğin
		# kolu görünmez bir pozda (kıpırdanma _fidget, sahne pozu) olabilir; oradan başlayan yay ağırlık kalkınca kolu o
		# pozdan geçirip savuruyordu (jo_olc sonra_a3 Fatih F_3 satır başı 8,8 m/s, bilek 0,53 m önde; W19K2 sonra_3 Hikmet
		# D3_H_17: gerinme pozundan kol yana açılıp baş üstünden göğse indi). O kol dinlenme pozundan başlar (Tripo
		# dinlenmesine ~5 cm)
		var bas := _jy.slice(0, 6)
		# Kalkık kol (tepki pozu) jest ağırlığı taşısa da dinlenmeden başlar ve _jdon_kur'un önden yoluyla iner: yay baş
		# üstündeki kolu kendi kanallarında indirirken ağırlık (0,16) GDeri _kol_sark'ı tutmuyor, kol tek karede 92 cm
		# sarkıyordu (W19K2 tur 1 pK_surprise: Müfide "Oku." satırının başında surprise, sol kol)
		for k in 2:
			if gizli or _jdin_bas(k, bas, w10 if k == 0 else w11):
				var din := _jdin(k)
				var ix: Array = [0, 1, 4] if k == 0 else [2, 3, 5]
				for j in 3:
					_jy[ix[j]] = din[j]
		# Görünen kol (katman 2) yayın başlangıcından uzaksa (tepki pozu: "surprise" kollar baş üstünde) çıktı o pozdan yaya
		# ortak bir ilerlemeyle geçer (_jdon_kur): sıçramada bilek tek karede 28-30 m/s iniyordu (W19K2 jo hik_s1, D3_H_17
		# surprise sonu; HEAD'de de şerit s11 #8→#9), yayı o pozdan başlatınca kanallar ayrı hızlarda yakınsayıp kol yana
		# açılıp baş üstünden göğse iniyordu (sonra_3_v1)
		_jdon_kur(bas, gizli)
		_jy_bas_t = _t
		for i in 6:
			_jv[i] = 0.0
		if _t - delta - _jyw_son > 0.001:
			_jy[6] = jest_ek.x
			_jy[7] = jest_ek.y
			_jy[8] = jest_ek.z
			_jy[9] = jest_ek.w
			for i in range(6, 12):
				_jv[i] = 0.0
		_jy[10] = w10
		_jy[11] = w11
	if not yalniz_sol and _t - delta - _jyalniz_t <= 0.001 and JP_DON and not _bebek_gizli():
		# Eşya konuşurken bu karede bırakıldı (_tutarken_jest'ten çıkış): 'r' kolu tutuş pozundan (yay kanalları onu izliyordu)
		# yayın çıktısına JP_DON_HIZ'la düz geçer. Yalnız yayla kol x 3,6 rad/s'lik sınırda inip bilek 8-9 cm/kare (2,7 m/s)
		# gidiyordu (W19K2 tur 2 t2a_birak2)
		_jbirak = PackedFloat32Array([_jy[0], _jy[1], _jy[4]])
		var din := _jdin(0)
		var L := sqrt(pow(_jy[0] - din[0], 2.0) + pow(_jy[1] - din[1], 2.0) + pow(_jy[4] - din[2], 2.0))
		_jbirak_t = _t
		_jbirak_sure = clampf(L / JP_DON_HIZ, JP_DON_EN, JP_DON_UZUN)
	_jy_son = _t
	_jw_tut = _t
	var lt := _t - _jbas
	if _jgenel and _konus0 and lt > _json - 0.5:
		_jplan_uzat()
	var gi := -1
	var kay := 0.0
	var j0 := -1e9
	var j1 := 1e9
	for j: Array in (_jplan if _konus0 else []):
		if lt >= float(j[0]) - JP_HAZIR and lt < float(j[1]):
			# El daha inikken jestin bitmesine 0,6 sn'den az kalmışsa kalkmaz: tepki/eşya kilidi (sahne notu "(Bir form uzatır)"
			# offer, lock 2) jestin başını yutunca kalan kuyruk 0,3 sn'lik kalk-in seğirmesi oluyordu (W19K2 sonra_12 nihat konus:
			# ağırlık 0,7'de iniş)
			var jel: String = JEST_EL[int(j[2])]
			var jw: float = maxf(_jy[10], _jy[11]) if jel == "iki" else (_jy[10] if jel == "r" else _jy[11])
			if float(j[1]) - lt < 0.6 and jw < 0.3:
				continue
			# Ortam sohbetinde (figüran) eli dolu kol jest yapmaz: mızraklı nöbetçi arkadaşıyla konuşurken iki kolunu kaldırıp
			# mızrağı yatırıyordu (36b poterna). Baş ve gövde konuşmayı sürdürür
			if ((_holding[1] and jel != "l") or (_holding[0] and jel != "r")) and owner != null \
					and ((not _doluel0 and _held == null) or (owner.get("chatting") == true and owner.get("talking") != true)):
				continue
			gi = int(j[2])
			j0 = float(j[0])
			j1 = float(j[1])
			var bc := int(j[4]) if j.size() > 4 else 0
			if (jel == "r" or jel == "iki"):
				jest_bicim[0] = bc
			if (jel == "l" or jel == "iki"):
				jest_bicim[1] = bc
			if j.size() > 3 and gi != 6:
				kay = sin(PI * clampf((lt - float(j[0])) / maxf(float(j[1]) - float(j[0]), 0.6), 0.0, 1.0)) * float(j[3])
			break
	var tut_ := gi < 0 and soz_tut()
	if tut_:
		gi = _jtut_gi
	if KonusGovde.JEST_ZORLA >= 0:
		gi = KonusGovde.JEST_ZORLA
	if gi < 0 and not _konus0:
		_jtut_gi = -1
	var src: Array = JEST_MODEL[gi] if gi >= 0 else JP_DIN
	var hd := PackedFloat32Array([src[0], arm_rest_z + src[1], src[2], -arm_rest_z - src[3], src[4], src[5], src[6], src[7],
			src[8], src[9], 0.0, 0.0])
	var el: String = JEST_EL[gi] if gi >= 0 else ""
	if KonusGovde.JEST_TUR and el == "iki" and (tut_ or lt < j0 + KonusGovde.ES_GEC.x - JP_HAZIR or lt > j1 - KonusGovde.ES_GEC.y):
		el = _jtut_el if tut_ else _el_baskin      # iki el aynı anda kalkıp inmez
	hd[10] = 1.0 if (el == "r" or el == "iki") else 0.0
	hd[11] = 1.0 if (el == "l" or el == "iki") else 0.0
	if EL_DILI and gi >= 5 and gi != 6:
		var dl := _el_dili()
		kay *= float(dl["genlik"])
		if (el == "r" or el == "iki"):
			hd[1] += float(dl["ac"])
			hd[4] += float(dl["dirsek"])
		if (el == "l" or el == "iki"):
			hd[3] -= float(dl["ac"])
			hd[5] += float(dl["dirsek"])
	if (el == "r" or el == "iki"):
		hd[0] += JP_KAY[0] * kay
		hd[4] += JP_KAY[1] * kay
	if (el == "l" or el == "iki"):
		hd[2] += JP_KAY[0] * kay
		hd[5] += JP_KAY[1] * kay
	if KonusGovde.JEST_TUR and gi >= 0:
		# Tutulan el donmaz: ara sıra birkaç santim yer değiştirir; ret jesti yana süpürür
		if _t >= _jgez_t or _t < _jgez_t - 2.0:
			_jgez_t = _t + randf_range(KonusGovde.GEZ_SN.x, KonusGovde.GEZ_SN.y)
			_jgez = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 0.7), randf_range(-1.0, 1.0)) * KonusGovde.GEZ
		if j0 > -1e8 and absf(_jbas + j0 - _jyer_b) > 0.05:
			_jyer_b = _jbas + j0
			_jyer = randf_range(0.65, 1.0) if _jyer < 0.5 else randf_range(0.0, 0.3)
			if gi in [13, 14] and _kb != null:
				_kb.goster(1.0 if gi == 13 else -1.0)
			if KonusGovde.DINLEN and _kb != null:
				if gi in KonusGovde.BUYUK:
					_kb.agirlik(1.0 if (JEST_EL[gi] if gi != 9 else _el_baskin) == "r" else -1.0)
				if gi == KonusGovde.SATIR:
					_kb.esyaya_bak(minf(j1 - lt, 1.6))
		if gi in [5, 7, 8, 10]:
			# Öbür elinde eşya gösterenin boş eli hep alçakta ve açıkta: yüksekte kâğıdın arkasında kalıyor, dirseği yana açılıyordu
			var yr := KonusGovde.YER_YUKSEK.lerp(KonusGovde.YER_ALCAK, maxf(_jyer, 0.65) if yalniz_sol else (minf(_jyer, 0.25) if sert else _jyer))
			if el != "l":
				hd[0] += yr.x
				hd[1] += yr.y
				hd[4] += yr.z
				hd[6] += yr.w
			if el != "r":
				hd[2] += yr.x
				hd[3] -= yr.y
				hd[5] += yr.z
				hd[7] += yr.w
		var sup := 0.0
		if gi in [15, 16] and j0 > -1e8:
			sup = KonusGovde.RET_YOL * lerpf(-1.0, 1.0, smoothstep(j0 - 0.1, j0 + 0.5, lt))
		if el != "l":
			hd[0] += _jgez.x
			hd[4] += _jgez.y
			hd[6] += _jgez.z + sup
		if el != "r":
			hd[2] += _jgez.x
			hd[5] += _jgez.y
			hd[7] += _jgez.z + sup
		if KonusGovde.DINLEN and not gi in [KonusGovde.KALP, KonusGovde.SATIR]:
			# Tutulan kol yavaşça gevşer: tepede asılı kalmaz (soruda cevabı beklerken de)
			var gv := smoothstep(KonusGovde.GEVSE.x, KonusGovde.GEVSE.y, lt - j0) * KonusGovde.GEVSE.z
			if el != "l":
				hd[0] = lerpf(hd[0], JP_DIN[0], gv * 0.6)
				hd[4] = lerpf(hd[4], JP_DIN[4], gv)
				hd[8] *= 1.0 - gv
			if el != "r":
				hd[2] = lerpf(hd[2], JP_DIN[2], gv * 0.6)
				hd[5] = lerpf(hd[5], JP_DIN[5], gv)
				hd[9] *= 1.0 - gv
	# Tek elli jestte öbür kol dinlenme pozunda kalır (sözlüğün o kol için değeri x -0,06, dirsek -0,35: öbür el anlatırken
	# dinlenen kol 0,15 rad kayıyordu, nefesle ters düşünce std 13,6 mm; W19K2 tur 1 n7, nihat2 'r' 25,3-26,5 sn)
	if el == "r":
		hd[2] = JP_DIN[2]
		hd[3] = -arm_rest_z - JP_DIN[3]
		hd[5] = JP_DIN[5]
	elif el == "l":
		hd[0] = JP_DIN[0]
		hd[1] = arm_rest_z + JP_DIN[1]
		hd[4] = JP_DIN[4]
	if not (_fxd0 or _fx3a0):
		hd = _fxa3_tutus(lt, gi, hd)      # W20 FX-A: TUTUŞ (kol başına mandal)
	elif gi < 0 and not _fxd0:
		hd = _fxd_kismi(lt, hd)
	if activity in SEATED:
		var od_r := false
		var od_l := false
		if KonusGovde.DINLEN and activity in ["sit", "sit_ground"] and not _halk0:
			# Anlatmayan el dizinde kalır (susarkenki yeri); jest yüksekliğinde havada bekliyordu
			var od := _otur_din()
			if el == "" or el == "l":
				hd[0] = od[1].x
				hd[1] = od[1].y
				hd[4] = od[1].z
			if el == "" or el == "r":
				hd[2] = od[0].x
				hd[3] = od[0].y
				hd[5] = od[0].z
			od_r = el == "" or el == "l"
			od_l = el == "" or el == "r"
		# Oturan konuşurken jest dizlerin üstünde, önde ve gövdeye yakın; burulma yok (eski daldaki gibi)
		if not od_r:
			hd[0] = minf(hd[0], -0.6)
			hd[1] = clampf(hd[1], -0.2, 0.22)
		if not od_l:
			hd[2] = minf(hd[2], -0.6)
			hd[3] = clampf(hd[3], -0.22, 0.2)
		hd[6] = 0.0
		hd[7] = 0.0
		var hk := _hafif_kol()
		if hk >= 0:
			var ep := _esya_diz(delta, true)
			hd[0 if hk == 1 else 2] = ep.x
			hd[1 if hk == 1 else 3] = ep.y if hk == 1 else -ep.y
			hd[4 if hk == 1 else 5] = ep.z
	if yalniz_sol:
		hd[10] = 0.0
		if KonusGovde.JEST_TUR and gi >= 0:
			hd[2] += KonusGovde.GOSTER[0]
			hd[3] -= KonusGovde.GOSTER[1]
			hd[5] = maxf(hd[5] + KonusGovde.GOSTER[2], KonusGovde.GOSTER_DIRSEK)
			hd[7] = minf(hd[7], -0.1) + KonusGovde.GOSTER[3]
	if KonusGovde.DINLEN:
		_jyay(delta, _jrampa(hd), KonusGovde.GECIS_OM)
	else:
		_jyay(delta, hd, JP_OM if gi >= 0 else JP_OM_IN)
	if yalniz_sol:
		# Eşya elde ('r' kolu hold_item'ın pozunda; bu dal o kola yazmaz): 'r' kanalları kolun görünen açılarını hızsız izler.
		# İzlemeyince yay onları JP_DIN'e yakınsatıyordu; konuşurken eşya bırakılınca (release_item; Handover.take_from 0,9 sn
		# tutup bırakır) yay yeniden başlamadığından kol tek karede JP_DIN'e atlıyordu: 'r' bilek 53-60 cm / 18 m/s (W19K2 tur 2,
		# çürütücü k2v2 jo_birak birak1-4; HEAD'in g = delta*5 lerp'i 15 cm). Şimdi bırakınca yay kolu tutuş pozundan indirir
		_jy[0] = arm_r.rotation.x
		_jy[1] = arm_r.rotation.z
		_jy[4] = elbow_r.rotation.x if elbow_r else 0.0
		_jv[0] = 0.0
		_jv[1] = 0.0
		_jv[4] = 0.0
		_jyalniz_t = _t
		if KonusGovde.DINLEN:
			for i: int in [0, 1, 4]:
				_jr_a[i] = _jy[i]
	# Vuruş (asimetrik çan: hecenin önünde kalkar, hecede iner) yalnız jest yapan elde
	var vr := 0.0
	var vl := 0.0
	for v: Array in _jvur:
		var d := lt - float(v[0])
		if d < -0.45 or d > 0.35:
			continue
		var sg := 0.12 if d < 0.0 else 0.08
		var a := float(v[2]) * (KonusGovde.vurus(d - 0.05) if KonusGovde.OMUZ else exp(-d * d / (2.0 * sg * sg)))      # -0,05: plan heceden o kadar önce
		if v[1] == "r":
			vr += a
		else:
			vl += a
	var wr := clampf(_jy[10], 0.0, 1.0)
	var wl := clampf(_jy[11], 0.0, 1.0)
	vr *= wr
	vl *= wl
	# Tutuşta canlılık (jest elinde, iki frekans: 0,7 ve 1,9 Hz) ve dinlenen elde nefes; evre kişiye özgü
	var c1 := TAU * 0.7 * _t + _jfaz
	var c2 := TAU * 1.9 * _t + _jfaz * 2.0
	var cr: float = (JP_CANLI[0] * sin(c1) + JP_CANLI[1] * sin(c2)) * wr
	var cl: float = (JP_CANLI[0] * sin(c1 + 1.3) + JP_CANLI[1] * sin(c2 + 2.1)) * wl
	var n1 := TAU * lerpf(JP_NEFES_F[0], JP_NEFES_F[1], fposmod(_jfaz * 1.3, 1.0)) * _t + _jfaz
	var n2 := n1 - 0.4
	var n3 := n1 + PI * 0.5
	# (1 - w²): ağırlık kanalı yavaş söner (ω × 0,6); nefes jestten inen elde erken başlasın (1 - w ile inişten sonraki 1-2 sn
	# kıpırtısızdı: std 11-15 mm)
	# Yay yeniden başlayınca ve eşya bırakılınca nefes JP_NEFES_GIR'de açılır: kanallar görünen pozdan başlar, salınım o
	# karede tam genlikle eklenince bilek tek karede en çok ~4 cm kayabilir (hesap: omuz 0,05 ve 0,035 rad × ~0,6 m kol, dirsek
	# 0,04 rad × ~0,3 m ön kol; ölçü değil)
	var nr := Vector3(JP_NEFES[0] * sin(n1), JP_NEFES[1] * sin(n2), JP_NEFES[2] * sin(n3)) * (1.0 - wr * wr) \
			* smoothstep(0.0, JP_NEFES_GIR, _t - maxf(_jy_bas_t, _jyalniz_t))
	var nl := Vector3(JP_NEFES[0] * sin(n1 + 2.4), JP_NEFES[1] * sin(n2 + 2.4), JP_NEFES[2] * sin(n3 + 2.4)) * (1.0 - wl * wl) \
			* smoothstep(0.0, JP_NEFES_GIR, _t - _jy_bas_t)
	var ko := PackedFloat32Array([_jy[0] - vr * 0.3 + cr * 0.7 + nr.x, _jy[1] + nr.z, _jy[2] - vl * 0.3 + cl * 0.7 + nl.x,
			_jy[3] - nl.z, _jy[4] - vr + cr + nr.y, _jy[5] - vl + cl + nl.y])
	if EL_DILI:
		# Boştaki kol vurguya hafifçe katılır; gövde anlatan elin omzunu öne verir, vurguda öne kapanır, arada ağırlık değiştirir
		var es := KonusGovde.VURUS_ES if KonusGovde.OMUZ else Vector2(0.35, 0.15)
		ko[4] -= vl * es.x * (1.0 - wr)
		ko[5] -= vr * es.x * (1.0 - wl)
		ko[0] -= vl * es.y * (1.0 - wr)
		ko[2] -= vr * es.y * (1.0 - wl)
		jest_vur = Vector2(clampf(vr / JP_VURUS, 0.0, 1.0), clampf(vl / JP_VURUS, 0.0, 1.0))
		if lock == 0 or yalniz_sol:
			var gn: float = float(_el_dili()["genlik"]) * (0.5 if activity in SEATED else 1.0)
			gk = Vector3(0.01 + 0.035 * maxf(wr, wl) + 0.5 * maxf(vr, vl), 0.12 * (wl - wr) + 0.025 * sin(c1 * 0.31 + 0.7),
					0.035 * (wr - wl) + 0.012 * sin(c1 * 0.23)) * gn
			gk_hiz = 5.5
			if KonusGovde.OMUZ:
				if _jg == null:
					_jg = KonusGovde.Jest.new()
				_jg.adim(self, delta, _jest_ileri(lt + KonusGovde.JG_ILERI, yalniz_sol), _vurgu_ileri(lt + KonusGovde.JG_VUR_ILERI - 0.05),
						Vector2(0.025 * sin(c1 * 0.31 + 0.7), 0.012 * sin(c1 * 0.23)), gn,
						Vector2(0.0 if _holding[1] or yalniz_sol else 1.0, 0.0 if _holding[0] or arm_shield != null else 1.0))
	var bek := PackedFloat32Array([1.0, 1.0])
	if _jdon_sure > 0.0:
		# Dönüş: başlangıç pozundan (P0) yayın çıktısına (P1) açı uzayında düz, ilerleme smoothstep (hız ve ivme uçlarda 0).
		# GDERI_JDON0: eski geçiş (P0 ile yayın başlangıcının ortasından ikinci derece Bezier)
		var b0 := smoothstep(0.0, _jdon_sure, _t - _jdon_t)
		for k in 2:
			if JP_DON and _jdon_kol[k] and _jdon_ust[k]:
				bek[k] = smoothstep(0.3, 1.0, b0)
		for i in 6:
			if _jdon_kol[0 if i in [0, 1, 4] else 1]:
				if JP_DON:
					# Kalkık kolda (_jdon_ust) yana açıklık (1, 3) yolun JP_DON_YAN'ında kapanır ve yolun ortasında dinlenmenin
					# JP_DON_ICE içine iner, dirsek (ve aşağıda burulma/avuç) yolun %30'undan sonra bükülür; öbür kolda (omuz
					# silkme, sunma) hepsi aynı ilerlemeyle
					var k := 0 if i in [0, 1, 4] else 1
					var bi := b0
					if _jdon_ust[k] and i in [1, 3]:
						bi = smoothstep(0.0, JP_DON_YAN, b0)
					elif _jdon_ust[k] and i in [4, 5]:
						bi = bek[k]
					ko[i] = lerpf(_jdon[i], ko[i], bi)
					if _jdon_ust[k] and i in [1, 3]:
						ko[i] -= (1.0 if i == 1 else -1.0) * JP_DON_ICE * sin(PI * b0)
				else:
					ko[i] = (1.0 - b0) * (1.0 - b0) * _jdon[i] + 2.0 * (1.0 - b0) * b0 * _jdon_c[i] + b0 * b0 * ko[i]
		if b0 >= 1.0:
			_jdon_sure = 0.0
	if _jbirak_sure > 0.0 and not yalniz_sol:
		var bb := smoothstep(0.0, _jbirak_sure, _t - _jbirak_t)
		for j in 3:
			ko[[0, 1, 4][j]] = lerpf(_jbirak[j], ko[[0, 1, 4][j]], bb)
		if bb >= 1.0:
			_jbirak_sure = 0.0
	if KonusGovde.JEST_TUR and _jdon_sure <= 0.0:
		# Vurguda kalkan el çeneyi ve ağzı örtmez (dirsek en çok bu kadar bükülür)
		ko[4] = maxf(ko[4], -(KonusGovde.EL_TAVAN + ko[0]))
		ko[5] = maxf(ko[5], -(KonusGovde.EL_TAVAN + KonusGovde.EL_TAVAN_SOL + ko[2]))
	if not beam_arm and not yalniz_sol:
		_set_xz(arm_r, ko[0], ko[1])
		_elbow(elbow_r, ko[4])
	if tuck_l:
		var g := clampf(delta * 5.0, 0.0, 1.0)
		_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, g), lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, g))
		_elbow(elbow_l, TUCK_EL, g)
	else:
		_set_xz(arm_l, ko[2], ko[3])
		_elbow(elbow_l, ko[5])
	jest_ek = Vector4(_jy[6], _jy[7], _jy[8], _jy[9])
	if KonusGovde.DINLEN:
		# Bilek vuruşa katılır
		jest_ek.z += KonusGovde.VUR_BILEK * vr / JP_VURUS
		jest_ek.w += KonusGovde.VUR_BILEK * vl / JP_VURUS
	# Kalkık koldan dönüşte burulma/avuç yayınkine dirsekle birlikte geçer: yay onları dönüşün ilk 0,4 sn'sinde jest hedefine
	# (D3_H_17 'l' burulma -0,70) götürüyor, kol daha baş üstündeyken dönüp el baş hizasında avuç öne, parmaklar yukarı
	# kalkıyordu (W19K2 tur 2 t8_3 3 hikmet konus on34 #13-#16; t2_hikK0)
	if bek[0] < 1.0:
		jest_ek.x = lerpf(_jdon_ek.x, jest_ek.x, bek[0])
		jest_ek.z = lerpf(_jdon_ek.z, jest_ek.z, bek[0])
	if bek[1] < 1.0:
		jest_ek.y = lerpf(_jdon_ek.y, jest_ek.y, bek[1])
		jest_ek.w = lerpf(_jdon_ek.w, jest_ek.w, bek[1])
	_jest_gi = gi


## W20 FX-A TUTUŞ (FX-D KISMİ DİNLENME'nin yerine; çürütücü 2 engel 1, 10a Nihat D10A_N_01 on34 #0-#3): _fxd_kismi satır başında
## önceki planın son jestini, ekranda ne göründüğüne bakmadan, ağırlık 1 ile yazıyordu: (i) JEST_MODEL'in açılması (z) ve
## yarıya inen burulması ön kolu kalçadan 20-25 cm YANA açıyordu, (ii) bırakma kararı BİTEN jestten sayılan süreye (1,5 sn)
## bağlıydı: kol yeni satır başlarken iniyor, 0,2 sn sonra yeniden kalkıyordu (jl 1,0 -> 0,48 -> 0,85; stüdyo jo_taban_1 nihat2
## t 12,73: bilek 24 cm inip kalkıyor). Şimdi kol başına mandal, karar jestin bittiği anda bir kez:
## - Tutulur: kol O ANDA kalkıksa (jest ağırlığı > TUT_W) ve aynı kolun SONRAKİ jestine kalan süre TUT_KISA'dan kısaysa;
##   satırda başka jest yoksa aynı kişinin sonraki satırı en erken satır sonundan TUT_SATIR sonra gelir: o süre sayılır, satır
##   gelmezse TUT_PAY sonra bırakılır. Yoksa TAM iner. Bırakılan kol o jeste dek yeniden tutulmaz (histerezis TUT_PAY); yalnız
##   inişin başındayken (ağırlık > TUT_W) yeni planın jesti TUT_YAKIN'dan yakınsa yeniden mandallanır (yarım iniş olmasın).
## - Poz: üst kol gövdenin yanında (x ve z dinlenmede), yalnız dirsek yarı bükük (jest anındakinin TUT_DIRSEK'i; hiçbir zaman
##   daha bükük değil: tutuş kolu KALDIRMAZ), burulma jestinki (ön kol karnın önünde kalır), avuç gevşer, ağırlık artmaz.
## GDERI_FX3A0=1: eskisi (_fxd_kismi)
static var _fx3a0 := OS.has_environment("GDERI_FX3A0")
const TUT_W := 0.6
const TUT_KISA := 1.3
const TUT_PAY := 0.3
const TUT_SATIR := 0.4
var _fxa3_satir := 0.0            # satırın süresi (sn; HUD'un verdiği, sesin sondaki sessizliği dahil), uydurma planda 0
const TUT_YAKIN := 0.6
const TUT_DIRSEK := 0.72
const TUT_IN := 0.6
## kol (0 'r', 1 'l') -> [jestte mi, tutuluyor mu, tutuşun başı (_t), x, z, dirsek, burulma, avuç, ağırlık, en geç bırakma (_t)]
var _fxa3_kol := [[false, false, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [false, false, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]]


func _fxa3_tutus(lt: float, gi: int, hd: PackedFloat32Array) -> PackedFloat32Array:
	for k in 2:
		var y := "r" if k == 0 else "l"
		var s: Array = _fxa3_kol[k]
		if gi >= 0 and JEST_EL[gi] in [y, "iki"]:
			s[0] = true
			s[1] = false
			continue
		# Bu kolun sonraki jestinin kalkışına kalan süre (bilinmiyorsa INF)
		var kal := INF
		for j: Array in (_jplan if _konus0 else []):
			if JEST_EL[int(j[2])] in [y, "iki"] and float(j[1]) > lt:
				kal = minf(kal, float(j[0]) - JP_HAZIR - lt)
		var bilinir := kal < INF
		if not bilinir:
			# Satırda bu kolun jesti kalmadı: sonraki satır en erken (satırın sonu + satır arası)
			kal = (maxf(maxf(_json, _fxa3_satir) - lt, 0.0) if _konus0 else 0.0) + TUT_SATIR
		var ix: Array = [0, 1, 4, 6, 8, 10] if k == 0 else [2, 3, 5, 7, 9, 11]
		var w := _jy[ix[5]]
		var tut := false
		if s[0]:
			s[0] = false
			tut = w > TUT_W and kal < TUT_KISA
		elif s[1]:
			# Bilinen jest gelince bırakma anı ona göre uzar (kalkana dek); bilinmiyorsa mandaldaki an
			if bilinir and kal < TUT_KISA:
				s[9] = _t + kal + TUT_PAY
			if (bilinir and kal > TUT_KISA + TUT_PAY) or _t > float(s[9]):
				s[1] = false
		elif w > TUT_W and bilinir and kal < TUT_YAKIN:
			tut = true
		if tut:
			s[1] = true
			s[2] = _t
			s[9] = _t + maxf(kal, 0.0) + TUT_PAY
			for c in 6:
				s[3 + c] = _jy[ix[c]]
		if not s[1]:
			continue
		var din := _jdin(k)
		var b := smoothstep(0.0, TUT_IN, _t - float(s[2]))
		hd[ix[0]] = lerpf(float(s[3]), din[0], b)
		hd[ix[1]] = lerpf(float(s[4]), din[1], b)
		# dirsek (eksi: bükük): dinlenmeye TUT_DIRSEK kadar iner, daha bükülmez
		hd[ix[2]] = maxf(float(s[5]), lerpf(float(s[5]), din[2], (1.0 - TUT_DIRSEK) * b))
		hd[ix[3]] = float(s[6])
		hd[ix[4]] = float(s[7]) * (1.0 - 0.5 * b)
		hd[ix[5]] = minf(float(s[8]), 1.0)
	return hd


## W20 FX-D KISMİ DİNLENME: iki jest arası JP_KISMI_ARA'dan kısa ve sonraki jest aynı eli (elleri) kullanıyorsa el sarkmaz:
## önceki jestin pozundan dinlenmeye JP_KISMI_PAY kadar iner (bel önünde, dirsek yarı bükük), ağırlık 1'de kalır. Eskiden
## 0,45 sn'den uzun arada hedef dinlenme pozu ve ağırlık 0'dı: kol yayla sarkıp (ω 7,5) sonraki jeste yeniden kalkıyor,
## ağırlık 1 -> 0,48 -> 0,98 çukur yapıyordu (10a nihat konus jl; W19 FX-A kalan 9). İnsan aynı anlatım birimindeki jestler
## arasında elleri tam indirmez (kısmi geri çekilme), uzun durakta indirir. Değişmiş hd döner (yalnız tutulan kolun
## kanalları: x, z, dirsek, burulma, avuç, ağırlık)
const JP_KISMI_ARA := 1.5
const JP_KISMI_PAY := 0.5
## Sn: önceki jestin pozundan kısmi poza geçiş (smoothstep; yay ayrıca yumuşatır)
const JP_KISMI_IN := 0.5
var _fxd_onc: Array = []          # W20 FX-D: önceki planın son biten jesti [mutlak bitiş, gi]


func _fxd_kismi(lt: float, hd: PackedFloat32Array) -> PackedFloat32Array:
	# Önceki (biten) jest ve sonraki jest (planda). Yeni satırın ilk jestinden önce önceki jest önceki planın son biten jestidir
	# (_fxd_onc, mutlak): satır sınırında kol iniyordu (jo_sonra nihat2 D10A_N_01 -> D12_N_03: jest 7,2'de bitti, sonraki 8,03'te;
	# ağırlık 0,08'e, el 15,5 cm indi). Sonraki jest bilinmiyorsa (satır sonu yakın, satır arası) tutuş JP_KISMI_ARA'yla sınırlı
	var p1 := -1e9
	var pg := -1
	var n0 := 1e9
	var ng := -1
	for j: Array in _jplan:
		if float(j[1]) <= lt:
			if float(j[1]) > p1:
				p1 = float(j[1])
				pg = int(j[2])
		elif float(j[0]) - JP_HAZIR > lt and float(j[0]) - JP_HAZIR < n0:
			n0 = float(j[0]) - JP_HAZIR
			ng = int(j[2])
	if pg < 0 and _fxd_onc.size() == 2:
		p1 = float(_fxd_onc[0]) - _jbas
		pg = int(_fxd_onc[1])
	if pg < 0 or lt - p1 >= JP_KISMI_ARA:
		return hd
	if ng >= 0:
		if n0 - p1 >= JP_KISMI_ARA:
			return hd
	elif _konus0 and not (_json > 0.0 and _json - p1 < JP_KISMI_ARA):
		return hd
	var ej: String = JEST_EL[pg]
	var en: String = JEST_EL[ng] if ng >= 0 else ej
	var src: Array = JEST_MODEL[pg]
	var k := smoothstep(0.0, JP_KISMI_IN, lt - p1) * JP_KISMI_PAY
	# kol başına: [x, z, dirsek, burulma, avuç, ağırlık] kanalları ve dinlenme değerleri
	for e: Array in [["r", [0, 1, 4, 6, 8, 10], [JP_DIN[0], arm_rest_z + JP_DIN[1], JP_DIN[4]], [src[0], arm_rest_z + src[1], src[4], src[6], src[8]]],
			["l", [2, 3, 5, 7, 9, 11], [JP_DIN[2], -arm_rest_z - JP_DIN[3], JP_DIN[5]], [src[2], -arm_rest_z - src[3], src[5], src[7], src[9]]]]:
		var y: String = e[0]
		if not (ej in [y, "iki"] and en in [y, "iki"]):
			continue
		var ix: Array = e[1]
		var din: Array = e[2]
		var js: Array = e[3]
		for c in 5:
			var d0: float = din[c] if c < 3 else 0.0
			hd[ix[c]] = lerpf(float(js[c]), d0, k)
		hd[ix[5]] = 1.0
	return hd


## Konuşmuyorken: el ağırlıkları ve burulma yayla söner (kollar boşta dalında iner)
func _jest_son_yay(delta: float) -> void:
	if not JP_ACIK or _jy.size() != 12 or (_jy[10] < 0.001 and _jy[11] < 0.001 and absf(_jv[10]) + absf(_jv[11]) < 0.001):
		return
	if _t - delta - maxf(_jy_son, _jyw_son) > 0.001:
		var w10 := _jw_el(10)
		var w11 := _jw_el(11)
		for i in range(6, 12):
			_jv[i] = 0.0
		_jy[10] = w10
		_jy[11] = w11
	_jyw_son = _t
	_jw_tut = _t
	var hd := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	_jyay(delta, hd, JP_OM_IN, 6)
	jest_ek = Vector4(_jy[6], _jy[7], _jy[8], _jy[9])


## Sağ elde gösterilen eşya varken konuşma (hold_item, okuma değil): yalnız sol kol anlatır, arada dinlenir; sağ kol ve
## baş eşyada kalır (kilit sürer)
var _tj_dinlen := false
## Plan adım 17 (elde eşyayla konuşmada adım 4'ün planı ve yayı); GDERI_TUTJEST0=1: eski seçici ve bob
static var JP_TUT := not OS.has_environment("GDERI_TUTJEST0")

func _tutarken_jest(delta: float) -> void:
	if JP_ACIK and JP_TUT:
		# W19K2 (plan adım 17; W18D: Müfide konuşma sonu lock=1 dalında el 4,0-4,3 m/s): rastgele seçici + bob yerine
		# konuşma planı ve yay; sağ kol eşyada kalır, plan bu kolu 'r' dolu sayar
		_konus_jest(delta, true)
		return
	_jw_eski_t = _t
	_gesture_t -= delta
	if _gesture_t <= 0.0:
		_gesture_t = randf_range(1.2, 2.4)
		_tj_dinlen = randf() < 0.35
		var gi := _jest_sec(true)
		_jest_gi = gi
		var j: Array = JEST_MODEL[gi]
		_gesture = Vector4(j[0], arm_rest_z + j[1], j[2], -arm_rest_z - j[3])
		_gesture_el = Vector2(j[4], j[5])
		_gesture_ek = Vector4(0.0, j[7], 0.0, j[9])
	var g := clampf(delta * 5.0, 0.0, 1.0)
	if _tj_dinlen:
		# Dinlenen sol kol sarkar; jest ağırlığı JEST_SONUS'ta söner
		_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, g * 0.5), lerpf(arm_l.rotation.z, -arm_rest_z, g * 0.5))
		_elbow(elbow_l, -0.14, g * 0.5)
		return
	var bob := sin(_t * 6.0) * 0.035
	_set_xz(arm_l, lerpf(arm_l.rotation.x, _gesture.z - bob, g), lerpf(arm_l.rotation.z, _gesture.w, g))
	_elbow(elbow_l, _gesture_el.y - bob, g)
	jest_ek = jest_ek.lerp(_gesture_ek, g)
	var jw := clampf(_jest_w - (_t - delta - _jest_son) / JEST_SONUS, 0.0, 1.0)
	_jest_w = minf(1.0, jw + delta / JEST_SON)
	_jest_son = _t


## Ağırlıklı jest seçimi; tek elli jestte el %70 olasılıkla korunur. sol: yalnız sol elli jestler (sağ elde eşya)
func _jest_sec(sol := false) -> int:
	var onceki: String = JEST_EL[_jest_gi] if _jest_gi >= 0 else ""
	var koru := onceki in ["r", "l"] and randf() < 0.7
	var top := 0.0
	var aday: Array = []
	for i in JEST_SECIM.size():
		if sol and JEST_EL[i] != "l":
			continue
		if not sol and koru and JEST_EL[i] != onceki:
			continue
		aday.append(i)
		top += float(JEST_SECIM[i])
	var r := randf() * top
	for i: int in aday:
		r -= float(JEST_SECIM[i])
		if r <= 0.0:
			return i
	return aday[-1]


## Kolun jest burulması ve avuç dönüşü (rad): Vector2(burulma, avuç)
func jest_kol(yan: String) -> Vector2:
	return Vector2(jest_ek.x, jest_ek.z) if yan == "r" else Vector2(jest_ek.y, jest_ek.w)


var _brow_y0 := 0.0
## Yüz ifadesi (konuşulan repliğe göre, bkz. mood_of): "", "happy", "angry", "surprised", "sad", "worried", "skeptic".
var mood := ""
var mouth_x := 1.0        # ağız genişliği çarpanı (gülümseme geniş, üzgün/şaşkın dar); Person/Hikmet/Soldier okur
var _m_brow := 0.0
var _m_roll := 0.0
var _m_eye := 1.0
const MOODS := {
	# [kaş yüksekliği, kaş eğimi (bir kaş kalkık), göz açıklığı, ağız genişliği]
	"": [0.0, 0.0, 1.0, 1.0],
	"happy": [0.012, 0.0, 0.72, 1.4],
	"angry": [-0.024, 0.0, 0.7, 1.1],
	"surprised": [0.038, 0.0, 1.3, 0.75],
	"sad": [0.018, 0.0, 0.8, 0.75],
	"worried": [0.026, 0.0, 1.12, 0.85],
	"skeptic": [0.008, 0.2, 0.85, 0.9],
}
## Sabit pozlar: [gövde eğimi, sol bacak, sağ bacak, sol diz, sağ diz, sol kol, sağ kol, sol dirsek, sağ dirsek, kol açıklığı]
## (bacak/kol x: eksi öne; diz artı bükük; dirsek eksi bükük)
const STATIC_POSES := {
	"run_a": [0.3, -0.8, 0.55, 0.45, 1.15, 0.65, -0.95, -0.4, -1.3, 0.05],
	"run_b": [0.3, 0.55, -0.8, 1.15, 0.45, -0.95, 0.65, -1.3, -0.4, 0.05],
	# Adımlar arası geçiş (ayaklar yan yana, arkadaki diz bükük): koşu run_a → run_m → run_b → run_m
	"run_m": [0.28, -0.2, 0.05, 0.95, 0.4, -0.15, -0.2, -0.85, -0.85, 0.05],
	# Meşaleyle koşu: sağ kol meşaleyi başın üstünde tutar, sol kol sallanır
	"run_ta": [0.26, -0.8, 0.55, 0.45, 1.15, 0.65, -2.3, -0.4, -0.45, 0.05],
	"run_tb": [0.26, 0.55, -0.8, 1.15, 0.45, -0.95, -2.3, -1.3, -0.45, 0.05],
	"run_tm": [0.24, -0.2, 0.05, 0.95, 0.4, -0.15, -2.3, -0.85, -0.45, 0.05],
	"leap": [0.38, -1.15, 0.85, 0.35, 1.0, -1.7, -1.3, -0.3, -0.6, 0.35],
	"climb_a": [0.1, -1.0, -0.15, 1.5, 0.35, -2.75, -1.9, -0.35, -1.3, 0.1],
	"climb_b": [0.1, -0.15, -1.0, 0.35, 1.5, -1.9, -2.75, -1.3, -0.35, 0.1],
	"aim": [0.0, -0.12, 0.18, 0.1, 0.15, -1.45, -1.5, 0.0, -2.2, 0.05],
	"fall": [-0.5, -0.9, -0.3, 0.8, 0.3, -2.6, -2.2, -0.5, -0.7, 0.6],
	# Surdaki mızraklı: siperden aşağı bakar, mızrakla dürter (a: geri çekilmiş, b: uzanmış), taş atar
	"lean_down": [0.42, 0.1, -0.12, 0.15, 0.2, -1.0, -1.1, -0.6, -0.5, 0.1],
	"thrust_a": [0.4, 0.15, -0.25, 0.2, 0.3, -0.9, -0.45, -0.8, -1.5, 0.1],
	"thrust_b": [0.62, 0.15, -0.25, 0.2, 0.3, -1.3, -1.75, -0.4, -0.1, 0.1],
	"throw_up": [-0.12, 0.05, -0.05, 0.1, 0.1, -2.9, -2.9, -0.35, -0.35, 0.2],
	"throw_down": [0.5, 0.05, -0.05, 0.1, 0.1, -1.4, -1.4, -0.1, -0.1, 0.2],
	# Yerde yatan (ölü/yaralı): gövde düz, bacaklar uzanmış, kollar iki yana açık (kök düğüm yere yatırılır)
	"dead": [0.0, -0.08, 0.12, 0.15, 0.05, -0.2, -0.5, -0.25, -0.15, 1.1],
	# Siper: çömelmiş, gövde öne eğik, baş aşağıda (kalkan varsa başın üstünde tutulur)
	"crouch": [0.2, -1.5, -1.35, 2.3, 2.1, -0.9, -0.9, -1.2, -1.2, 0.15],
	# Deri germe (22o): iki kol yukarıda kenarı tutar / geriye yaslanıp kenarı çeker / çömelip alt kenarı aşağı çeker
	"stretch_up": [-0.08, -0.25, 0.2, 0.25, 0.1, -2.6, -2.6, -0.3, -0.3, 0.25],
	"stretch_pull": [-0.2, -0.5, 0.35, 0.35, 0.2, -1.5, -1.45, -0.2, -0.2, 0.1],
	"stretch_low": [0.3, -1.4, -1.25, 2.2, 2.0, -1.2, -1.2, -0.3, -0.3, 0.15],
}
## ASCI 44, boşta duran kimse kalmasın (sahibi: "sağda solda dimdik duran asker olmamalı, etrafıyla sohbet etmeli ya da
## gökyüzünü izlemeli"): ayaktaki insanın gündelik duruşları. Kalabalıkta (Crowd) donuk pişer, canlı kişide yumuşak geçer
## ve nefesle, elle oynar. [gövde, baş, sol kol, sağ kol, (sol, sağ dirsek), (sol, sağ bacak x), (sol, sağ diz)]
const HALK_POZ := {
	"sohbet_el": [Vector3(0.03, 0.0, 0.025), Vector3(0.03, 0.12, 0.05), Vector3(-0.42, 0.3, -0.05), Vector3(-0.5, -0.2, 0.12),
		Vector2(-0.95, -1.35), Vector2(-0.04, 0.07), Vector2(0.04, 0.14)],
	"sohbet_iki_el": [Vector3(0.05, 0.0, -0.02), Vector3(0.02, -0.1, -0.05), Vector3(-0.45, 0.12, -0.12), Vector3(-0.5, -0.12, 0.12),
		Vector2(-1.15, -1.3), Vector2(0.07, -0.05), Vector2(0.14, 0.04)],
	"sohbet_dinle": [Vector3(0.0, 0.0, -0.03), Vector3(0.09, -0.1, 0.09), Vector3(-0.3, 0.5, 0.0), Vector3(-0.3, -0.5, 0.0),
		Vector2(-1.15, -1.1), Vector2(0.06, -0.06), Vector2(0.16, 0.03)],
	"sohbet_gul": [Vector3(0.0, 0.0, 0.02), Vector3(-0.2, 0.08, 0.06), Vector3(-0.1, 0.0, -0.14), Vector3(-0.42, -0.5, 0.0),
		Vector2(-0.25, -1.55), Vector2(-0.05, 0.05), Vector2(0.06, 0.12)],
	"goge_bak": [Vector3(0.0, 0.0, 0.0), Vector3(-0.55, 0.06, 0.0), Vector3(0.38, -0.5, 0.12), Vector3(0.38, 0.5, -0.12),
		Vector2(-0.55, -0.55), Vector2(-0.05, 0.05), Vector2(0.04, 0.08)],
	# Sağ el kaşın üstünde siper: dirsek omuz hizasında yanda (eskiden el yüzü kapatıyor, boş el öne uzanıp açık duruyordu)
	"goge_siper": [Vector3(0.0, 0.0, 0.02), Vector3(-0.4, 0.0, 0.04), Vector3(-0.08, 0.0, -0.1), Vector3(-0.79, -0.82, 2.01),
		Vector2(-0.35, -2.25), Vector2(-0.04, 0.06), Vector2(0.04, 0.1)],
	"goge_isaret": [Vector3(0.0, 0.0, -0.02), Vector3(-0.45, 0.05, 0.0), Vector3(-0.08, 0.0, -0.12), Vector3(-2.3, 0.0, 0.12),
		Vector2(-0.3, -0.12), Vector2(-0.1, 0.1), Vector2(0.04, 0.1)],
}
## Göğe bakarken göğsün geriye açılması (rad). Bel ve göğüs toplamı en çok 8° geri gider
const GOGUS_AC := -0.04
const _STERN := ["SPK_FATIH", "SPK_URBAN", "SPK_KADRI", "SPK_AGA", "SPK_SOLDIER", "SPK_MUFIDE", "SPK_CANDARLI", "SPK_MANAGER"]


func _init(p_owner: Node3D, parts: Dictionary) -> void:
	owner = p_owner
	body = parts.get("body")
	head = parts.get("head")
	arm_l = parts.get("arm_l")
	arm_r = parts.get("arm_r")
	leg_l = parts.get("leg_l")
	leg_r = parts.get("leg_r")
	knee_l = parts.get("knee_l")
	knee_r = parts.get("knee_r")
	elbow_l = parts.get("elbow_l")
	elbow_r = parts.get("elbow_r")
	eyes = parts.get("eyes")
	brows = parts.get("brows")
	arm_rest_z = parts.get("arm_rest_z", 0.1)
	if brows:
		_brow_y0 = brows.position.y
	_t = randf() * 10.0
	_blink_t = randf_range(0.5, 4.0)
	Ayak.ayarla()
	Kumas.ayarla()
	if p_owner != null:
		p_owner.set_meta("rig_bekci", Bekci.new(self))


## BELLEK44: Ayak ve Kumas rig'i, rig de onları tutar; başvuru sayacı bu döngüyü çözemez, silinen her kişinin rig'i oyun
## kapanana dek bellekte kalıyordu. Bekçi kişinin metasında durur, kişi silinince döngüyü koparır (kişi ağaçtan çıkıp
## başka yere takılırsa dokunmaz: ayak kilidi sürer).
class Bekci:
	var r: WeakRef
	func _init(rg: Rig) -> void:
		r = weakref(rg)
	func _notification(ne: int) -> void:
		if ne == NOTIFICATION_PREDELETE:
			var rg: Rig = r.get_ref() if r else null
			if rg != null:
				rg.ayak = null
				rg.kumas = null


## Kelime parçası başka bir kelimeden mi geliyor: "gül" → "gülle", "sad" (İngilizce) → "sadece, masada"
static func _yanlis_parca(notes: String, at: int, w: String) -> bool:
	if w == "gül":
		return notes.substr(at, 5) == "gülle"
	var once := notes.substr(at - 1, 1) if at > 0 else " "
	var sonra := notes.substr(at + w.length(), 1)
	return not (once in [" ", "("] and sonra in ["", " ", ",", ".", ";", "l"])


## Replikten yüz ifadesi: önce sahne notu ("(Gülerek)", "(Sinirle)"...), sonra noktalama ve kim konuştuğu.
## Tolga'nın varsayılanı gergin/endişeli (sesi öyle), sert karakterler ünlemde kızgın görünür.
static func mood_of(speaker_key: String, text: String) -> String:
	var notes := ""
	for m in RegEx.create_from_string("\\(([^)]*)\\)").search_all(text):
		notes += m.get_string(1).to_lower() + " "
	var body := RegEx.create_from_string("\\([^)]*\\)|\\[[^\\]]*\\]").sub(text, "", true).strip_edges()
	var low := body.to_lower()
	for pair in [["happy", ["gül", "sırıt", "keyif", "sevin", "neşe", "laugh", "grin", "smil", "chuckl"]],
			["angry", ["kızg", "kızar", "kızd", "kızıyor", "sinir", "öfke", "bağır", "hiddet", "haykır", "angr", "furious", "shout", "yell", "snap"]],
			["surprised", ["şaşır", "şaşkın", "irkil", "dehşet", "panik", "korku", "shock", "surpris", "panic", "startl", "horrif"]],
			["sad", ["üzgün", "iç çek", "gözleri dol", "hüzün", "boynu", "sad", "sigh", "tear", "gloom"]],
			["skeptic", ["şüphe", "kaşını", "süz", "suspic", "eyebrow", "doubt", "squint"]]]:
		for w in pair[1]:
			var at := notes.find(w)
			if at < 0:
				continue
			if w in ["gül", "sad"] and _yanlis_parca(notes, at, w):
				continue      # "gülle", "sadece" yüz ifadesi değildir
			# Olumsuz fiil sayılmaz: "(gülümsemez)", "(kızmadan)"
			var end := notes.find(" ", at)
			var word := notes.substr(at, (end if end >= 0 else notes.length()) - at).rstrip(",.;")
			if word.ends_with("mez") or word.ends_with("maz") or word.ends_with("meden") or word.ends_with("madan") or " not " in notes:
				continue
			return pair[0]
	for w in ["harika", "mükemmel", "süper", "bravo", "haha", "ahaha", "yaşasın", "great", "wonderful", "perfect", "hooray"]:
		if w in low:
			return "happy"
	var stern := speaker_key in _STERN
	if "?!" in body or "!?" in body:
		return "angry" if stern else "surprised"
	if "!" in body:
		if stern:
			return "angry"
		return "surprised" if body.length() < 45 else "happy"
	if "…" in body or "..." in body:
		return "skeptic" if stern else "worried"
	if "?" in body:
		return "skeptic" if stern or speaker_key == "SPK_NIHAT" else "worried"
	if speaker_key == "SPK_TOLGA":
		return "worried"
	return ""


## ext=false: el/ayak bilekleri bu karede sürülmez (CityLife uzaktakiler için; bilekler son açılarında kalır)
func update(delta: float, talking: bool, busy: bool, ext := true) -> void:
	if ayak:
		ayak.geri_al()
	if Ayak.olc_acik:
		Ayak.olc_tick()
	if Yigilma.olc_acik:
		Yigilma.olc_tick()
	if Kumas.olc_acik:
		Kumas.olc_tick()
	yuruyor = false
	if _edz_n != null and activity != "sit":
		_esya_diz_birak()
	if JP_ACIK and model_kol:
		_jest_satir(talking)
	_konus_bas(delta, talking)
	gk = Vector3.ZERO
	gk_omuz = Vector4.ZERO
	_bakti = false
	_update_core(delta, talking, busy)
	if stare_t > 0.0 and not _bakti:
		_bakan_bas(delta, talking or busy or lock > 0)
	if JESTESYA and is_instance_valid(_jest_esya) and body != null:
		_jest_esya.basis = (_jest_esya.get_parent() as Node3D).global_basis.orthonormalized().inverse() \
				* body.global_basis.orthonormalized() * _jest_dik
	if _held_read and is_instance_valid(_held):
		# G38: okunan eşyada yalnız saat ve ağırlık; yerini GDeri kurar (_okunan_yerlestir, OKU_SALLA)
		_ke_w = move_toward(_ke_w, 1.0 if talking and not _held.has_meta("gd_devir") else 0.0, delta / KE_GECIS)
		_ke_t += delta
	if _held != null and not _held_read and is_instance_valid(_held) and body != null:
		# Gösterilen eşya gövdeye göre dik ve öne dönük (ön kolun açısını izlemez): kol -0,9'a inince kâğıt göğüs önünde
		# tepsi gibi yatıyor, karşıdaki yalnız kenarını görüyordu; termos, bardak da yan yatıyordu (0.99.141 kareleri).
		# Kolu kullanan tepki (yeme, işaret; hold_item'ın kendi kilidinin üstünde bir kilit) sürerken eşya yumuşakça ön
		# kolun uzantısına döner: Kadri tadarken kaşık dik kalıp elden 17 cm uzaklaşıyordu (10z)
		var par := _held.get_parent() as Node3D
		if par != null:
			# W19M onarım (Ö4): elden ele uzatan verenin kilidi (Person._uzat) eşyayı ön kola yatırmaz (dik kalır)
			var dik: bool = lock - emote_govde <= 1 or _yudumda or (DIK_DEVIR and owner.get("_devir_veren") == true)
			var dik_hiz := delta * 5.0
			if DIK_SINIR:
				var qa := held_dik_aci()
				if qa > 0.05:
					dik_hiz = minf(dik_hiz, minf(DIK_ACI_HIZ * delta, DIK_KARE_EN) / qa)
			_held_dik = move_toward(_held_dik, 1.0 if dik and not _held_on_kol else 0.0, dik_hiz)
			_held.basis = held_basis().scaled(_held.basis.get_scale())
			if FXE_KONUS_ESYA:
				_konus_esya(delta, talking and dik)
			if _held.has_meta("devir_q"):
				# GDeri'li kişide dönüşü karenin sonunda GDeri yürütür (kol tween'lerinden sonra); burada son yerinde tutulur
				var gd = (owner as Node).get_node_or_null("GDeri")
				_devir_don(delta, gd == null or int(gd.get("_son_kare")) < Engine.get_process_frames() - maxi(1, UzakSira.ara))
	if ext:
		if not busy and owner != null and owner.is_inside_tree() and Ayak.etkin:
			if ayak == null:
				ayak = Ayak.new(self)
			# Stage.grip_hold tutuşu (iskelet kilitli: çekiç, balta, halat): ayaklar izdüşüm kipinde yere basar; tutuşun öne
			# eğilmesi IK'dan önce (tween onu sonra yeniden yazar: aynı değer). Fizik-3: 26 =hold öne basan ayağın burnu
			# 11–13 cm gömüktü (IK kilitli kişide her karede kapanıyordu)
			var tutus := lock > 0 and owner.has_meta("grip_lean")
			if tutus and float(owner.get_meta("grip_lean")) != 0.0:
				body.rotation.x = float(owner.get_meta("grip_lean"))
			ayak.uygula(delta, yuruyor, tutus)
		if GameState.autotest and owner != null and owner.is_inside_tree():
			AyakDenet.tick(owner)
		extremities()
		if lock == 0 and DurusKit.var_mi(activity):
			DurusKit.bilekler(self)
		kumas_tick(delta)
	_egim_denet(delta)


## GİYSİ KUMAŞI (scripts/npc/kumas.gd): kaftan/etek/pelerin/yen sallanır. Kumaşı olmayan kişide bir kez bakılır, sonra
## hiçbir şey yapmaz. Rig.update'in sonunda; Rig.update'siz iş pozlarında (Soldier: halat, kürek) sahibinin _process'inden.
const Kumas := preload("res://scripts/npc/kumas.gd")
var kumas: Kumas
var _kumas_bakti := false

func kumas_tick(delta: float) -> void:
	if kumas == null:
		if _kumas_bakti or not Kumas.etkin:
			return
		_kumas_bakti = true
		var k := Kumas.new(self)
		if not k._ok:
			return
		kumas = k
	kumas.uygula(delta)


## AYAK YERLEŞTİRME (scripts/npc/ayak.gd): kameraya yakın kişilerde her ayak kendi zeminine basar (iki kemikli IK),
## kalça alçak ayağa göre iner, taban zemin eğimine döner; basan ayak yürürken kilitli. ayak: kişi başı durum (ilk
## yakın karede kurulur). yuruyor: bu karede yürüyüş salınımı kuruldu. faz_hiz: yürüyüş evresinin hızı (rad/sn).
const Ayak := preload("res://scripts/npc/ayak.gd")
const AyakDenet := preload("res://scripts/npc/ayak_denet.gd")
const Yigilma := preload("res://scripts/npc/yigilma.gd")
var ayak: Ayak
var yuruyor := false
var faz_hiz := 0.0


## W19Y (plan adım 14, w18 bv): dirseğinde eşya (silah: esya_tur; alet: Items.attach_tool'un tool_kind'i) var mı
static func _esyali(el: Node3D) -> bool:
	if el == null:
		return false
	for c in el.get_children():
		if c.has_meta("esya_tur") or c.has_meta("tool_kind"):
			return true
	return false


## Oturanın hafif eşyası (KonusGovde.EsyaDiz): tutan kol (0 "l", 1 "r"; -1: yok ya da eşya hafif değil), o karedeki poz
var _edz = null
var _edz_kare := -1
var _edz_p := Vector3.ZERO

var _edz_n: Node3D = null            # dizde duran eşya ve kendi yeri
var _edz_y := Transform3D.IDENTITY

func _hafif_kol() -> int:
	if not KonusGovde.ESYA_DIZ or activity != "sit" or _held != null:
		return -1
	var o := -1
	for s in 2:
		var el := elbow_l if s == 0 else elbow_r
		if el == null:
			continue
		for c in el.get_children():
			if c is Node3D and (c as Node3D).visible and str(c.get_meta("esya_tur", "")) in KonusGovde.HAFIF_ESYA and c != _jest_esya:
				if o >= 0:
					return -1
				o = s
				if c != _edz_n:
					_esya_diz_birak()
					_edz_n = c
					_edz_y = _edz_n.transform
	return o


func _esya_diz_birak() -> void:
	if is_instance_valid(_edz_n):
		_edz_n.transform = _edz_y
	_edz_n = null


func _esya_diz(delta: float, konus: bool) -> Vector3:
	if _edz == null:
		_edz = KonusGovde.EsyaDiz.new()
	var n := Engine.get_process_frames()
	if n != _edz_kare:
		_edz_kare = n
		var w: float = _edz.adim(delta, konus)
		w = KonusGovde.ESYA_DIZ_ZORLA if KonusGovde.ESYA_DIZ_ZORLA >= 0.0 else w
		_edz_p = _edz.kol(w)
		if is_instance_valid(_edz_n) and body != null:
			var b := (_edz_n.get_parent() as Node3D).global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
			var e: float = float(KonusGovde.DIZ_EGIM.get(str(_edz_n.get_meta("esya_tur", "")), 0.0)) * lerpf(_edz.yat, 1.0, w)
			_edz_n.transform = Transform3D(Basis(b.x.normalized(), e) * _edz_y.basis, _edz_y.origin + b * KonusGovde.DIZ_ESYA * w)
	return _edz_p


## W19Y (adım 14): gösterilen eşyayla yürüdü, durunca bacak/beden toplanacak (_tut_topla)
var _tut_yurudu := false
## Eşyayla yürümeye giriş ağırlığı (0 -> 1, TUT_GIRIS sn) ve önceki karenin hızı. Yürüyüş dalı bacak/kol x'ini doğrudan
## yazar (normal yürüyüşte katman 1 klibi örter); katman 2'deki eşya gösterende bacak bayat _walk_phase'ten tek karede
## açılıyordu (yv1 tut_olc: kare başı 0,14-0,25 rad, kararlı yürüyüşte 0,07) ve _tutarken_jest pozundaki boş kol yürüyüş
## salınımına sıçrıyordu. Girişte yazım ağırlığı max(k, smoothstep(_tut_w)): ilk karelerde yumuşak izler, TUT_GIRIS sonunda
## tam salınım (kararlı yürüyüş birebir aynı)
var _tut_w := 0.0
var _tut_v := 0.0
const TUT_GIRIS := 0.3
## W19Y (adım 14, yv2 birak_yuru): eşyayı bırakış ağırlığı (release_item'da 0, TUT_GIRIS sn'de 1). Bırakıp hemen yürüyende
## GDeri katman 2'de kalırken (bırakıştan sonra 3 kare, sonra KARISIM) yürüyüş dalı tutuş pozundaki kolu ve toplanmış bacağı
## salınıma tek karede yazıyordu: arm_r x -0,82 -> 0,15 rad, modelin sol eli 0,32 boy/kare (yv2 tut_olc birak_yuru 0,306-0,324;
## HEAD'de 0,276-0,292). Bu sürede yazım ağırlığı max(k, smoothstep(_birak_w)) (eşyayla yürümeye girişteki _tut_w gibi)
var _birak_w := 1.0


## Eşya gösteren durunca bacakları, bedeni ve boş kolu (arm_l: _tutarken_jest'in dinlenme pozu) dik duruşa toplar;
## toplanmadıysa true (sürsün). kol_dinamik tdur: boş kol salınımın son açısında (4-6°) kalıp bırakışta el sıçraması HEAD'in
## 0,26'sından 0,30 boy/kareye çıkıyordu
func _tut_topla(k: float, kol := true) -> bool:
	var kz := -arm_rest_z - (TUCK_Z if tuck_l else 0.0)
	if arm_l and kol:
		_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, k), lerpf(arm_l.rotation.z, kz, k))
		_elbow(elbow_l, TUCK_EL if tuck_l else -0.14, k)
	if leg_l:
		_set_xz(leg_l, lerpf(leg_l.rotation.x, 0.0, k), lerpf(leg_l.rotation.z, 0.0, k))
	if leg_r:
		_set_xz(leg_r, lerpf(leg_r.rotation.x, 0.0, k), lerpf(leg_r.rotation.z, 0.0, k))
	_knee(knee_l, 0.0, k)
	_knee(knee_r, 0.0, k)
	body.position.y = lerpf(body.position.y, 0.0, k)
	_set_xz(body, lerpf(body.rotation.x, 0.0, k), lerpf(body.rotation.z, 0.0, k))
	var en := absf(body.rotation.x) + absf(body.rotation.z) + absf(body.position.y) * 10.0
	if arm_l and kol:
		en += absf(arm_l.rotation.x) + absf(arm_l.rotation.z - kz)
	for n: Node3D in [leg_l, leg_r, knee_l, knee_r]:
		if n:
			en += absf(n.rotation.x) + absf(n.rotation.z)
	# 0,03: _set_xz/_knee/_elbow 0,0004'ten küçük adımı yazmaz, k≈0,27'de her eklem ~0,0015 rad'da durur; 11 terimle toplam
	# 0,01'in üstünde kalıp toplama hiç bitmiyordu (yv1 tut_olc: hikmet/asker tut_dur2 sonunda _tut_yurudu açık kaldı)
	return en > 0.03


## Kalıcı geri dönüş bayrakları (W19Y adım 14): GDERI_HELD0 (silahlı yürüyüşte iki kol da kısık), GDERI_TUTYURU0 (eşya
## tutan yürüyüş dalına girmez)
static var _held0 := OS.has_environment("GDERI_HELD0")
static var _tutyuru0 := OS.has_environment("GDERI_TUTYURU0")
static var _tutjest0 := OS.has_environment("RIG_TUTJEST0")
static var _birak0 := OS.has_environment("GDERI_BIRAK0")      # W19Y: bırakışta yürüyüş yazımı rampasız (HEAD)


## Yürüyüş kadansı (rad/sn, iki adım bir tur): basan ayak kaymasın diye adım boyu hızdan (bacak 0,66 m: yürürken
## ~0,45 m, koşarken ~1,2 m). Eski formül (3 + 1,6·hız) ayağı yürüyüşün yarı hızında geri götürüyordu (ayak kayıyordu).
static func kadans(v: float) -> float:
	if not Ayak.etkin:
		return 3.0 + v * 1.6
	var adim := clampf(0.2 + 0.2 * v, 0.28, 1.2)
	return PI * v / adim


## DURUŞ takımı (scripts/npc/durus_kit.gd): eklem açılarıyla kurulan oturma/yatma/iş duruşları (bağdaş, diz üstü,
## çömelme, yan/sırtüstü uzanma, kütüğe oturma, kazan karıştırma…; adlar DurusKit.ADLAR). Kişinin kökü YATIRILMAZ;
## gövde kalçadan bükülür, bacak ve kollar IK ile zemine/hedefe uzanır. Eski işlerin (sit_ground, doze, stir…)
## davranışı aynı kalır. _durus: takımın kişi başına durumu (geçiş zamanı, eşyalar, denetim).
const DurusKit := preload("res://scripts/npc/durus_kit.gd")
## Kalabalık pişirme önbelleği (Crowd._cache_path) rig.gd'nin içeriğini tuzlar ama durus_kit.gd'yi saymaz: duruş
## takımında pişmiş görünümü değiştiren her değişiklikte bu sayı artırılır (yoksa diskte eski duruş kalır).
const DURUS_SURUM := 3
var _durus := {}
## Eğim denetimi (POSEAUDIT tilt, susturulamaz): kişinin kökü dünya dikeyinden 20°'den çok sapmışsa bir kez yazar.
## Bilinçli düşme/taşınma/uyuma/uçma işleri hariç (açık liste).
const EGIM_SERBEST := ["fly", "hover", "swim", "fall", "dead", "lie", "sleep"]
## Etkinlik adı vermeden kökü bilerek yatıran düşme/taşınma sahneleri (açık liste): [kişinin üst düğümünün betiği,
## kişinin face_id'si ("" = hepsi)].
##   wall_fight.gd: ateş alan asker koşar, sonra yüzüstü düşer (_burn, ~1,45 rad)
##   chapter26.gd giustiniani: vurulur, sırtüstü moloza düşer, sedyeyle poternaya taşınır (_carry_pose, ~90°)
const EGIM_SERBEST_SAHNE := [["res://scripts/level/wall_fight.gd", ""], ["res://scripts/chapter26.gd", "giustiniani"]]
var _egim_t := 0.0
var _egim_bildi := false


func _egim_denet(delta: float) -> void:
	_egim_t -= delta
	if _egim_t > 0.0 or _egim_bildi or owner == null or not owner.is_inside_tree():
		return
	_egim_t = 0.5
	var up := owner.global_basis.y.normalized()
	var deg := rad_to_deg(acos(clampf(up.dot(Vector3.UP), -1.0, 1.0)))
	if deg > 20.0 and not activity in EGIM_SERBEST:
		var par := owner.get_parent()
		var ps: String = (par.get_script() as Script).resource_path if par and par.get_script() else ""
		for e: Array in EGIM_SERBEST_SAHNE:
			if ps == e[0] and (e[1] == "" or str(owner.get("face_id")) == e[1]):
				return
		_egim_bildi = true
		print("POSEAUDIT tilt %s %.0f %s (%s/%s)" % [owner.name, deg, activity, par.get_parent().name if par and par.get_parent() else "", par.name if par else ""])


## El ve ayak bilekleri (CharKit'in üçüncü eklemleri): ayak tabanı karakterin zeminine paralel kalır (baldır ne açıda
## olursa olsun; yürürken basan ayak düz, otururken taban yerde); el önkolun salınımını hafif gecikmeyle izler, elde
## eşya varken düz durur. Yatan (ölü, uyuyan) bedende ikisi de nötr. LimbAnim de her karenin sonunda çağırır.
## Ucuz tutulur (şehirde onlarca kişi): düğümler bir kez bulunur, açılar yerel dönüşlerin toplamından, eldeki eşya
## denetimi seyrek.
var _ext_ready := false
var _ankles: Array = [null, null]
var _wrists: Array = [null, null]
var _holding: Array = [false, false]
## G38 TEMAS: elin değdiği yer, kol başına (0 sol, 1 sağ): [çerçeve düğümü ya da null, nokta, eksen, yarıçap, normal, kare, itiyor mu].
## Stage.grip yazar, GDeri modelin elini oraya götürür (eskiden yalnız bebeğin kolu gidiyordu; modelin kolu onun açılarını taklit
## ediyor, omzu ve boyu başka olduğundan el tutulan şeyin bir karış yanında kalıyordu)
var temas: Array = [[], []]
var _hold_check := 0
## Son yazılan açılar (düğüme yalnız değişince yazılır: her yazış alt ağacın dönüşümünü kirletir)
var _ank_v := PackedFloat32Array([0.0, 0.0])
var _wr_v := PackedFloat32Array([0.0, 0.0])


## Yalnız ayak bilekleri (taban zemine paralel; ayak IK'nın taban eğimiyle). Stage.grip_hold tutuş duruşunda IK'dan sonra
## çağırır (el bilekleri iki kez yumuşatılmasın).
func ayak_bilekleri() -> void:
	if not _ext_ready:
		return
	var bx := body.rotation.x if body else 0.0
	_ayak_bilek(bx, absf(bx) > 0.9 or (body != null and absf(body.rotation.z) > 0.9))


func _ayak_bilek(bx: float, lying: bool) -> void:
	for side in 2:
		var an: Node3D = _ankles[side]
		if an:
			var leg := leg_l if side == 0 else leg_r
			var kn := knee_l if side == 0 else knee_r
			var pitch := bx + (leg.rotation.x if leg else 0.0) + kn.rotation.x
			var av := 0.0 if lying else clampf(-pitch + (ayak.ank_ek[side] if ayak and ayak.mod > 0 else 0.0), -0.75, 0.9)
			if absf(av - _ank_v[side]) > 0.004:
				_ank_v[side] = av
				an.rotation.x = av


func extremities() -> void:
	if ayak:
		ayak.bayatsa_birak()     # bu karede IK çalışmadıysa (Rig.update'siz iş pozu) eski yazdıkları kalmasın
	if not _ext_ready:
		_ext_ready = true
		for side in 2:
			var kn := knee_l if side == 0 else knee_r
			if kn:
				_ankles[side] = kn.get_node_or_null("Ankle")
			var el := elbow_l if side == 0 else elbow_r
			if el:
				_wrists[side] = el.get_node_or_null("Wrist")
	var bx := body.rotation.x if body else 0.0
	var lying := absf(bx) > 0.9 or (body != null and absf(body.rotation.z) > 0.9)
	_hold_check -= 1
	var recheck := _hold_check <= 0
	if recheck:
		_hold_check = 12
	_ayak_bilek(bx, lying)
	for side in 2:
		var wr: Node3D = _wrists[side]
		if wr:
			var el := elbow_l if side == 0 else elbow_r
			if recheck:
				var h := false
				for c in el.get_children():
					if c != wr and c is Node3D and String(c.name) != "Baked" and (c as Node3D).visible and not c.has_meta("not_held") \
							and not (HOLD_YOKLA and c.is_queued_for_deletion()):
						h = true
						break
				_holding[side] = h
			var arm := arm_l if side == 0 else arm_r
			var target := 0.0
			if not _holding[side] and not lying and arm:
				target = clampf(-(arm.rotation.x + el.rotation.x) * 0.16, -0.3, 0.3) + 0.06
			if absf(target - _wr_v[side]) > 0.015:      # adım değil kalan fark: yüksek tazelemede adım küçülür, bilek 3° eksik kalırdı
				var wv := lerpf(_wr_v[side], target, 1.0 - pow(0.8, _dt * 60.0))
				_wr_v[side] = wv
				wr.rotation.x = wv
	if arm_shield != null:
		_fit_arm_shield()


## Önkola takılı kalkan (düellocu, düello ikizi, kalkanlı asker): bağlama düğümü her karede önkolun dış yüzüne oturur;
## yüzü karakterin önüne (rakibe) bakar, gövdeden dışarı doğru hafif yatar. Önkol ve el kalkanın arkasında kalır.
## Önkolun kendi ekseni çevresindeki burulması animasyonda tanımsız: sabit bağlamada kimi pozda (siper) kalkan kolun
## göğüs tarafına düşüyor, el ve yen kalkanın önünden görünüyordu; yalnız "gövdeden dışarı" alınınca da yana açılan kolda
## kalkan tepsi gibi yatıyordu. Kalkana dokunan sarsıntılar (darbe savrulması) bağlamanın çocuğunu döndürür.
var arm_shield: Node3D
## Gövdeden dışarı eğilim (önün yanında): düellocu 0,35; sırada duran kalkanlı asker biraz daha yana açık
var arm_shield_out := 0.35
var _shield_out := Vector3.ZERO
## Önkol ekseninden kalkan merkezine uzaklık: kol (0,056), yen (0,068) ve başparmak (0,077) kalkanın arka yüzünün gerisinde
const ARM_SHIELD_GAP := 0.105


## Kalkanı GDeri modelin koluna koyuyor (kol_kalkan.gd): bebeğin ön koluna göre yerleşmez
var kalkan_modelde := false

func _fit_arm_shield() -> void:
	if not is_instance_valid(arm_shield) or elbow_l == null or arm_shield.get_parent() != elbow_l:
		arm_shield = null
		return
	if kalkan_modelde:
		return
	var inv := elbow_l.global_transform.affine_inverse()
	var ot := (owner as Node3D).global_transform
	# Önkol ekseni yerel Y: yönler bu eksene dik düzleme izdüşürülür (ön, kol öne uzanınca kendiliğinden söner)
	var fwd := (inv.basis * ot.basis.z).normalized()
	var out := (Vector3(0, -0.15, 0) - inv * (ot * Vector3(0, 1.1, 0))).normalized()
	fwd.y = 0.0
	out.y = 0.0
	var o := fwd + out * arm_shield_out
	if o.length_squared() < 0.0025:
		o = Vector3(0, 0, 1)
	o = o.normalized()
	if _shield_out != Vector3.ZERO and _shield_out.dot(o) > -0.3:
		o = _shield_out.lerp(o, 1.0 - pow(0.65, _dt * 60.0)).normalized()
	_shield_out = o
	arm_shield.transform = Transform3D(Basis(Vector3.UP.cross(o), Vector3.UP, o), Vector3(0, -0.17, 0) + o * ARM_SHIELD_GAP)


## POZDAN YÜRÜYÜŞE / İŞE GEÇİŞ (paltosunda el yürümeye başlayan: iki kol tek karede 11-21°, el 23°): yürüyüş dalı kolları doğrudan
## yazar, iş pozu ise ilk karede en hızlı (k) başlar. Yürüyüşe girerken dört kol pivotu bıraktığı pozdan DEVIR_T'de devralınır;
## işe yürürken ya da boş dururken girilince yazım ağırlığı DEVIR_T / 2'de açılır (hızlı dövüş ve düşme pozları hariç).
## GDERI_POZDEVIR0=1: eskisi
static var _pozdevir0 := OS.has_environment("GDERI_POZDEVIR0")
const DEVIR_T := 0.4
const DEVIR_HIZLI := ["thrust_a", "thrust_b", "throw_down", "fall", "dead", "leap", "run_a", "run_b", "climb_a", "climb_b"]
var _dal := 0              # son karede yazan dal (0 yok, 1 yürüyüş, 2 iş, 3 öbürleri)
var _dvr_t := 9.0          # yürüyüşe girişten beri (sn)
var _dvr_q: Array = []
var _is_t := 9.0           # işe girişten beri (sn)

func _dvr_pivlar() -> Array:
	return [arm_l, arm_r, elbow_l, elbow_r]

func _dvr_basla() -> void:
	if _pozdevir0:
		return
	if _dal > 1:
		_dvr_t = 0.0
		_dvr_q.clear()
		for n: Node3D in _dvr_pivlar():
			_dvr_q.append(n.quaternion if n != null else Quaternion.IDENTITY)
	_dal = 1

func _dvr_uygula() -> void:
	if _dvr_t >= DEVIR_T:
		return
	_dvr_t += _dt
	var w := 1.0 - smoothstep(0.0, 1.0, clampf(_dvr_t / DEVIR_T, 0.0, 1.0))
	if w <= 0.0:
		return
	var i := 0
	for n: Node3D in _dvr_pivlar():
		if n != null:
			n.quaternion = n.quaternion.slerp(_dvr_q[i], w)
		i += 1

func _is_k(k: float) -> float:
	if _pozdevir0:
		return k
	if _dal != 2:
		_is_t = 0.0 if _dal != 0 and not activity in DEVIR_HIZLI else 9.0
		_dal = 2
	_is_t += _dt
	return k * clampf(0.15 + _is_t / (DEVIR_T * 0.5), 0.0, 1.0)


const YURUMEZ_IS := ["sit", "sit_ground", "write", "row", "swim", "ride", "halay", "halay_lead", "fly", "hover", "whittle", "read_ground", "doze", "write_desk", "sit_astride",
	"fall", "dead"]      # yana kayarak düşen, taşınan ölü havada adım atmaz
const OTURAN_IS := ["sit", "sit_ground", "write", "row", "ride", "whittle", "read_ground", "doze", "write_desk", "sit_astride"]

func _update_core(delta: float, talking: bool, busy: bool) -> void:
	if _uyku_z and activity != "doze" and poz_ek.size() < 12 and body:
		body.position.z = lerpf(body.position.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		if absf(body.position.z) < 0.002:
			body.position.z = 0.0
			_uyku_z = false
	_t += delta
	_dt = delta
	var k := clampf(delta * 8.0, 0.0, 1.0)
	# Taşıyıcısına göre (yerel) konum: gemide, kayıkta, arabada duranlar taşıyıcı ilerlerken yürümez
	var gp := owner.position
	# Fizik adımında (60 Hz) yürütülen kişi yüksek tazelemede çoğu karede kımıldamaz; yer değişimi tek kareye bölününce 240 Hz'de
	# 4 kat çıkıp 8'e kırpılıyordu (koşan yarı hızda ölçülüyordu). Adım, son ölçümden bu yana geçen süreye bölünür
	_hiz_dt += delta
	var dist := Vector2(gp.x - _last_pos.x, gp.z - _last_pos.z).length() if _last_pos != Vector3.INF else 0.0
	if dist > 0.0001 or _hiz_dt > 0.9 * owner.get_physics_process_delta_time() or _last_pos == Vector3.INF:
		_tut_v = speed      # W19Y (adım 14): önceki ölçümün hızı (eşyayla yürümeye girişte yavaşlama denetimi; konuşurken de güncel)
		if _hiz_dt > 0.0 and dist < maxf(2.0, 8.0 * _hiz_dt) and _last_pos != Vector3.INF:   # daha büyük sıçrama ışınlanmadır, yürüme sayılmaz
			speed = lerpf(speed, minf(dist / _hiz_dt, 8.0), clampf(_hiz_dt * 6.0, 0.0, 1.0))
		_last_pos = gp
		_hiz_dt = 0.0
	# Göz kırpma
	if eyes:
		var goz := eyes.scale
		var yeni := goz      # değişmeyen ölçü düğüme yazılmaz (açık duran gözde her kare yazılıyordu)
		if _eyes_shut > 0.0:
			_eyes_shut -= delta
			yeni.y = 0.06
		else:
			_blink_t -= delta
			if _blink_t <= 0.0:
				_blink_t = randf_range(2.2, 5.5)
				yeni.y = 0.12
			elif goz.y < _m_eye:
				yeni.y = minf(_m_eye, goz.y + delta * 9.0)
			else:
				yeni.y = lerpf(goz.y, _m_eye, clampf(delta * 6.0, 0.0, 1.0))
		if yeni != goz:
			eyes.scale = yeni
	# İfade: hedefe yumuşakça geçer; replik bitince (mood "") nötre döner
	var mt: Array = MOODS.get(mood, MOODS[""])
	var km := clampf(delta * 5.0, 0.0, 1.0)
	_m_brow = lerpf(_m_brow, mt[0], km)
	_m_roll = lerpf(_m_roll, mt[1], km)
	_m_eye = lerpf(_m_eye, mt[2], km)
	mouth_x = lerpf(mouth_x, mt[3], km)
	if brows and lock == 0:
		var by := 0.012 * absf(sin(_t * 2.3)) if talking else 0.0
		var kas := brows.position
		var kas_y := Vector3(kas.x, lerpf(kas.y, _brow_y0 + by + _m_brow, k), kas.z)
		if kas_y != kas:
			brows.position = kas_y
		var kas_d := brows.rotation
		var kas_dy := Vector3(kas_d.x, kas_d.y, _m_roll)
		if kas_dy != kas_d:
			brows.rotation = kas_dy
	if lock == 1 and not busy and talking and model_kol and _held != null and not _held_read and not tuck_l and arm_l != null \
			and activity == "" and not _tutjest0:
		# inceleme15 (12, Nihat formu gösterirken konuşuyor: "kollar kaskatı, jest yok"): sağ elde gösterilen eşya varken
		# (hold_item, okuma değil) sol el anlatır; sağ kol ve baş eşyada kalır
		# W19Y (adım 14): eşyayla yürürken konuşmaya geçende bacak/beden toplanır (kol _tutarken_jest'te)
		if _tut_yurudu:
			_tut_yurudu = _tut_topla(k, false)
		_tut_w = 0.0
		_tutarken_jest(delta)
		if KonusGovde.KONUS_BAS and _kb != null and head != null:
			_konus_bas_yaz(delta)      # baş da konuşur (eşyaya bir bakış, sonra muhataba); bu dalda hiç yazılmıyordu
		return
	# W19Y (plan adım 14): gösterilen eşyayı tutarken (hold_item: lock 1, okuma değil) YÜRÜYEN yürüyüş dalından geçer
	# (bacak adımı, boş arm_l'nin salınımı); arm_r/elbow_r (bebeğin r'si = modelin anatomik SOL kolu) ve baş eşyada kalır.
	# Önce lock > 0 burada dönüyordu: kol_dinamik tyuru (1,25 m/sn) iki kol öne-arka pp 0°, bacak adımı yok (3 Hikmet
	# tepsiyle kayarak yürüyordu). Okuyarak yürüme ve eşyayla konuşma (_tutarken_jest, yukarıda) değişmez
	var tut := lock == 1 and not busy and _held != null and not _held_read and activity == "" and not _tutyuru0
	# Yavaşlarken (konuşarak yürüyüp duran: rig.speed sönüyor) yürüyüş dalına GİRİLMEZ: girilse 0,1-0,2 sn bacak açılıp kapanır,
	# el 0,04-0,07 boy/kare sıçrar (yv1 tut_dur3); önceki karede yürüyüş dalında olan (_tut_w > 0) sürer. _tut_yurudu burada
	# ölçüt değil: toplama sürerken de açık, yavaşlayan konuşmacıyı yürüyüşe sokuyordu
	var tut_yuru := tut and speed > 0.35 and (_tut_w > 0.0 or speed >= _tut_v * 0.995)
	_tut_w = minf(1.0, _tut_w + delta / TUT_GIRIS) if tut_yuru else 0.0
	_birak_w = minf(1.0, _birak_w + delta / TUT_GIRIS)
	if tut_yuru:
		_tut_yurudu = true
	elif tut and _tut_yurudu:
		# Eşyayla yürüyüp durunca bacaklar toplanır, beden dikleşir (yürüyüş dalının son pozunda donmasın); hiç yürümeyen
		# gösterenin duruşu HEAD'deki gibi el sürülmeden kalır
		_tut_yurudu = _tut_topla(k)
		return
	else:
		_tut_yurudu = false
	if (lock > 0 and not tut_yuru) or busy:
		return
	if DurusKit.var_mi(activity):
		DurusKit.uygula(self, delta, talking)
		return
	elif not _durus.is_empty():
		DurusKit.birak(self, delta)
	# Oturan ya da suda olan (kayıkta taşınan kürekçi, yüzen) yürümez: taşınmak adım sayılmaz
	if speed > 0.35 and not activity in YURUMEZ_IS:
		faz_hiz = kadans(speed)
		_walk_phase += delta * faz_hiz
		yuruyor = true
		_dvr_basla()
		var amp := clampf(speed / 3.0, 0.35, 1.0)
		var run := clampf((speed - 3.2) / 2.0, 0.0, 1.0)
		var sw := sin(_walk_phase)
		# W19Y (adım 14): eşya gösterenin yürüyüşe girişinde yazım ağırlığı (yukarıda _tut_w), eşyayı bırakıştan sonra
		# TUT_GIRIS boyunca _birak_w ile; öbür yürüyüşlerde 1 (değişmez)
		var gk := maxf(k, smoothstep(0.0, 1.0, _tut_w)) if tut_yuru else 1.0
		if not tut_yuru and _birak_w < 1.0:
			gk = maxf(k, smoothstep(0.0, 1.0, _birak_w))
		# Her eksen ayrı yazılınca alt ağaç iki kez dolaşılır: x ve z tek yazışta
		if leg_l:
			_set_xz(leg_l, lerpf(leg_l.rotation.x, sw * (0.55 + run * 0.2) * amp, gk), lerpf(leg_l.rotation.z, 0.0, k))
		if leg_r:
			_set_xz(leg_r, lerpf(leg_r.rotation.x, -sw * (0.55 + run * 0.2) * amp, gk), lerpf(leg_r.rotation.z, 0.0, k))
		# Diz: bacak öne salınırken bükülür, basarken düzleşir (koşuda daha çok)
		_knee(knee_l, (0.12 + maxf(0.0, sin(_walk_phase - 1.3)) * (0.75 + run * 0.7)) * amp, gk)
		_knee(knee_r, (0.12 + maxf(0.0, sin(_walk_phase - 1.3 + PI)) * (0.75 + run * 0.7)) * amp, gk)
		var carrying := activity == "carry" and arm_l != null and arm_r != null     # yük taşıyan kol sallamaz (yük ellerde kalır)
		# Elinde mızrak/kazma/kılıç olan kolunu az sallar ve dirseğini az bükür: uzun eşya dirsekle birlikte döner, tam
		# sallanınca (koşuda dirsek 1,2 rad) sap gövdeyi ve başı deliyordu
		var held := 0.3 if owner != null and owner.has_meta("armed") else 1.0
		# W19Y (plan adım 14): kısma yalnız eşyalı kola (kalkan ya da dirsekte eşya; eşya bulunamazsa sağ). Önce iki kola
		# birden: kol_dinamik ayuru (armed) iki kol öne-arka pp 6°, mızraklı/kılıçlı askerin boş kolu kaskatı
		var held_l := held
		var held_r := held
		if held < 1.0 and not _held0:
			var sol := arm_shield != null or _esyali(elbow_l)
			var sag := _esyali(elbow_r) or not sol
			held_l = held if sol else 1.0
			held_r = held if sag else 1.0
		if arm_l and not carrying and tuck_l:
			_set_xz(arm_l, -sw * 0.08 * amp, lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, k))
		elif arm_l and not carrying and arm_shield != null and KALKAN_KOSU and is_instance_valid(arm_shield):
			_kalkan_kosu(sw, amp, run, k)
		elif arm_l and not carrying:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, -sw * (0.45 + run * 0.25) * amp * held_l, gk), lerpf(arm_l.rotation.z, -arm_rest_z - 0.02, k))
		if arm_r and not beam_arm and not carrying and not tut_yuru:
			_set_xz(arm_r, lerpf(arm_r.rotation.x, sw * (0.45 + run * 0.25) * amp * held_r, gk), lerpf(arm_r.rotation.z, arm_rest_z + 0.02, k))
		# Dirsek: yürürken hafif, koşarken belirgin bükük; öne salınan kol biraz daha bükülür
		if not carrying and tuck_l:
			_elbow(elbow_l, TUCK_EL, k)
		elif not carrying:
			if arm_shield == null or not KALKAN_KOSU:
				_elbow(elbow_l, -(0.25 + run * 1.0 + maxf(0.0, -sw) * 0.25) * amp * held_l, k)
			if not beam_arm and not tut_yuru:
				_elbow(elbow_r, -(0.25 + run * 1.0 + maxf(0.0, sw) * 0.25) * amp * held_r, k)
		# Adımda iki kez inip kalkma, kalça yalpası, koşuda öne eğilme; baş sarsıntıyı dengeler
		body.position.y = lerpf(body.position.y, (absf(sw) * 0.035 - 0.012 * run) * amp, gk)
		_set_xz(body, lerpf(body.rotation.x, (0.06 + run * 0.14) * amp - (yuk_egim if activity == "carry" else 0.0), k), lerpf(body.rotation.z, sw * 0.035 * amp, k))
		if head and not tut_yuru:     # W19Y (adım 14): eşya gösteren yürürken de başı eşyada kalır (hold_item'ın eğişi)
			var wg := _player_glance() if stare_t > 0.0 else Vector3.INF      # sokak gözü: yürürken de başını çevirir
			head.rotation = head.rotation.lerp(wg if wg != Vector3.INF else Vector3(-0.04 * run - absf(sw) * 0.03, 0, -sw * 0.03), k)
		if activity == "carry" and arm_l and arm_r:
			_carry_arms(k)
		elif activity == "push" and arm_l and arm_r:
			_push_arms(k)
		_shield_arms(k)
		_beam_arm(k)
		_dvr_uygula()
		return
	if activity != "" and _activity(delta, talking, _is_k(k)):
		return
	if activity == "":
		_dal = 3
	# Durunca bacaklar toplanır, beden dikleşir; nefes (oturanlarda oturuş korunur)
	if not activity in OTURAN_IS:
		# Ağırlık aktarma: yavaşça bir bacağa yüklenir, öbür diz hafif bükülür
		var shift := sin(_t * 0.45) + 0.35 * sin(_t * 0.17 + 1.3)      # iki ritim: aynı salınım tekrar etmesin
		if leg_l:
			_set_xz(leg_l, lerpf(leg_l.rotation.x, 0.0, k), lerpf(leg_l.rotation.z, 0.0, k))
		if leg_r:
			_set_xz(leg_r, lerpf(leg_r.rotation.x, 0.0, k), lerpf(leg_r.rotation.z, 0.0, k))
		# Nefes ve ağırlık aktarma görünür olsun (eskiden 6 mm / 0,02 rad: normal uzaklıkta kıpırtısız görünüyordu)
		_knee(knee_l, maxf(0.0, shift) * 0.2, k)
		_knee(knee_r, maxf(0.0, -shift) * 0.2, k)
		var breath := sin(_t * 1.55)
		body.position.y = lerpf(body.position.y, breath * 0.011 - absf(shift) * 0.008, k)
		_set_xz(body, lerpf(body.rotation.x, breath * 0.014, k), lerpf(body.rotation.z, shift * 0.035, k))
	# Bakınma; konuşurken başını sallar
	if head:
		_look_t -= delta
		if _look_t <= 0.0:
			_look_t = randf_range(2.0, 5.0)
			_look_yaw = randf_range(-0.45, 0.45) if randf() < 0.6 else 0.0
			_look_pitch = randf_range(-0.12, 0.08)
		var ht := Vector3(_look_pitch, _look_yaw, 0.0)
		var at_player := _player_glance()
		if at_player != Vector3.INF:
			ht = at_player
		if talking:
			_konus_bas_yaz(delta)
		else:
			head.rotation = head.rotation.lerp(ht, clampf(delta * 4.0, 0.0, 1.0))
	if arm_l == null or arm_r == null:
		return
	# Kollar: konuşurken jest (öne uzatma, açma, havaya kaldırma), boşta hafif salınım. Tanı aracı jesti _gesture_t = 100
	# ile sabitlerse (tests/_karakter/jest_kare) eski dal: sabit poz.
	if (talking or _jdon_suruyor() or soz_tut() or (JP_DON and _t - maxf(_jkonus_son, minf(_jtut_son, _t)) < JP_SON_TUT)) and JP_ACIK and model_kol and _gesture_t < 30.0:
		# Konuşma dönüş sürerken biterse dönüş yarıda kesilmez (boşta dalı kolu kendi lerp'iyle alıyordu); konuşma bitince
		# kollar JP_SON_TUT boyunca yayla dinlenmeye iner
		_konus_jest(delta)
	elif talking:
		_gesture_t -= delta
		if _gesture_t <= 0.0:
			_gesture_t = randf_range(0.9, 2.0)
			var gi := _jest_sec() if model_kol else randi() % 5
			_jest_gi = gi
			if model_kol:
				var j: Array = JEST_MODEL[gi]
				_gesture = Vector4(j[0], arm_rest_z + j[1], j[2], -arm_rest_z - j[3])
				_gesture_el = Vector2(j[4], j[5])
				_gesture_ek = Vector4(j[6], j[7], j[8], j[9])
			else:
				match gi:
					0: _gesture = Vector4(-0.9, 0.25, 0.0, -0.1)
					1: _gesture = Vector4(-0.5, 0.6, -0.5, -0.6)
					2: _gesture = Vector4(0.0, 0.1, -0.8, -0.3)
					3: _gesture = Vector4(-1.3, 0.1, 0.0, -0.1)
					_: _gesture = Vector4(-0.2, 0.15, -0.2, -0.15)
		# Vurgu salınımı (modelde küçük: 0,08 rad kol ve dirsekte eli ±4–5 cm oynatıyordu, el titrer gibiydi)
		var bob := sin(_t * 6.0) * (0.035 if model_kol else 0.08)
		var g := clampf(delta * 5.0, 0.0, 1.0)
		var ge := _gesture
		if activity in SEATED:
			# Oturan konuşurken kolu aşağı sarkıtınca eli koltuğa, yandaki koltuğa ya da yanındakine giriyordu
			# (Büro bekleme salonu: sohbet hiç durmuyor). Jest dizlerin üstünde, önde ve gövdeye yakın kalır.
			ge = Vector4(minf(ge.x, -0.6), clampf(ge.y, -0.2, 0.22), minf(ge.z, -0.6), clampf(ge.w, -0.22, 0.2))
		if not beam_arm:
			_set_xz(arm_r, lerpf(arm_r.rotation.x, ge.x + bob, g), lerpf(arm_r.rotation.z, ge.y, g))
			# Jestte dirsek: kol öne gidince önkol kalkar (açıklayan bir el)
			_elbow(elbow_r, (_gesture_el.x if model_kol else -0.35 + ge.x * 0.6) + bob, g)
		if tuck_l:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, 0.0, g), lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, g))
			_elbow(elbow_l, TUCK_EL, g)
		else:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, ge.z - bob, g), lerpf(arm_l.rotation.z, ge.w, g))
			_elbow(elbow_l, (_gesture_el.y if model_kol else -0.35 + ge.z * 0.6) - bob, g)
		if model_kol:
			# Oturanda burulma yok: eller dizlerin üstünde kalır (öbür kola, koltuğa dönmez)
			var ek := _gesture_ek
			if activity in SEATED:
				ek = Vector4(0.0, 0.0, ek.z, ek.w)
			jest_ek = jest_ek.lerp(ek, g)
			# Önceki karenin ağırlığı (konuşma arasında sönmüş olabilir) + bu karenin artışı
			var jw := clampf(_jest_w - (_t - delta - _jest_son) / JEST_SONUS, 0.0, 1.0)
			_jest_w = minf(1.0, jw + delta / JEST_SON)
			_jest_son = _t
	else:
		_jest_son_yay(delta)
		var sway := sin(_t * 1.8) * 0.05
		# sw_l: sol kolun salınımı (eski: sağın aynası -sway)
		var sw_l := -sway
		# W19 K1: boşta dalı yeniden başladı (konuşma araya girdi; tepki, iş ve yürüyüş _fidget'te sıfırlar): yarıda kesilen
		# kıpırdanma sürmez. Satır başında kesilen kıpırdanma satır sonunda zarfın ortasından sürüyor, GDeri kol beklemesini
		# atlıyordu (w19 k1v1 kod okuması)
		if _KIPIR and _t - delta - _bos_son > 0.001:
			_fid_left = 0.0
		var fg := _fidget(delta)            # arada kıpırdanma: Vector4(sağ x, sağ z, sol x, sol z) + dirsekler
		var kf := k * 0.35
		# Dinlenme pozu (salınım ve kıpırdanma bunun üstüne): [sağ kol x, z, sol kol x, z], [sağ, sol dirsek]
		var dk := Vector4(0.0, arm_rest_z, 0.0, -arm_rest_z)
		var de := Vector2(-0.14, -0.14)
		if _KIPIR:
			if _sw_f <= 0.0:
				_salinim_kur()
			sway = sin(_t * _sw_f) * _sw_a
			sw_l = sin(_t * _sw_f * SW_SOL_F + _sw_p) * _sw_a * SW_SOL_A
			# Kare hızından bağımsız (clamp(delta × 2,8) düşük kare hızında doyuyordu; w18 D-eksik 9)
			kf = 1.0 - exp(-KIPIR_KF * delta)
			# Dinlenmeye dönüş iki aşamalı (ara hedef de dinlenmeye aynı hızla gider): jestten, tepkiden ya da yürüyüşten
			# dönen kol sıfır hızla başlar. Tek aşamalı lerp hızı ilk karede tepeye çıkarıyordu: satır sonunda el 1/15 sn'de
			# 6-7 cm (0,9-1,1 m/s; st/s1_konus). Salınım ve kıpırdanma (zarflı) tek aşamada kalır: genlikleri küçülmesin
			if _t - delta - _bos_son > 0.001:
				_bos_kol = Vector4(arm_r.rotation.x - sway, arm_r.rotation.z, arm_l.rotation.x - sw_l, arm_l.rotation.z)
				_bos_el = Vector2((elbow_r.rotation.x if elbow_r else -0.14) + sway, (elbow_l.rotation.x if elbow_l else -0.14) + sw_l)
			_bos_son = _t
			_bos_kol = _bos_kol.lerp(dk, kf)
			_bos_el = _bos_el.lerp(de, kf)
			dk = _bos_kol
			de = _bos_el
		if not beam_arm:
			_set_xz(arm_r, lerpf(arm_r.rotation.x, dk.x + sway + fg[0], kf), lerpf(arm_r.rotation.z, dk.y + fg[1], kf))
			_elbow(elbow_r, de.x - sway + fg[4], kf)
		if tuck_l:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, sw_l * 0.3, kf), lerpf(arm_l.rotation.z, -arm_rest_z - TUCK_Z, kf))
			_elbow(elbow_l, TUCK_EL, kf)
		else:
			_set_xz(arm_l, lerpf(arm_l.rotation.x, dk.z + sw_l + fg[2], kf), lerpf(arm_l.rotation.z, dk.w + fg[3], kf))
			_elbow(elbow_l, de.y - sw_l + fg[5], kf)
	_shield_arms(k)
	_beam_arm(k)


## G38 (26, koşan muhafız): ön kolunda kalkanla yürüyen ve koşan. Kol, boş kol gibi sallanmaz: üst kol gövdenin yanında hafif
## önde, dirsek bükük, ön kol gövdenin önünden içe; kalkan göğsün ve karnın önünde-yanında durur, adımla birkaç cm oynar.
## Yürürken biraz daha aşağıda. [yürü, koş]: üst kol öne (rad), dikey eksende içe, dirsek. GDERI_KALKANKOSU0=1: eskisi (sarkık kol)
static var KALKAN_KOSU := not OS.has_environment("GDERI_KALKANKOSU0")
const KK_ON := [-0.12, -0.3]
const KK_IC := [0.45, 0.55]
const KK_DIRSEK := [-1.05, -1.35]

func _kalkan_kosu(sw: float, amp: float, run: float, k: float) -> void:
	var h := Vector3(lerpf(KK_ON[0], KK_ON[1], run) - sw * 0.09 * amp, lerpf(KK_IC[0], KK_IC[1], run), -arm_rest_z - 0.04)
	arm_l.quaternion = arm_l.quaternion.slerp(Quaternion.from_euler(h), k)
	_elbow(elbow_l, lerpf(KK_DIRSEK[0], KK_DIRSEK[1], run) + absf(sw) * 0.06 * amp, k)


## Kalkanı başın üstünde tutan kol(lar): kol dik yukarı ve biraz içe; el kalkanın tam ortasının altında (tek elle)
## ya da iki el ortanın iki yanında. Kollar kısa (karikatür oranı): kalkan başın üstünü aşsın diye kaldırılan kol
## hafifçe uzar. Kalkan (shield_node) her karede elin üstüne, yatay (biraz öne eğik) yerleştirilir: havada durmaz.
var shield_node: Node3D


func _shield_arms(k: float) -> void:
	if shield_up <= 0 or arm_l == null:
		if arm_l and arm_l.scale != Vector3.ONE:
			arm_l.scale = Vector3.ONE
			if arm_r:
				arm_r.scale = Vector3.ONE
		return
	# Yürüme/koşu her karede kolları salladığından kalkan kolu yumuşatılmadan yerine konur (yoksa göğüste kalır)
	k = 1.0
	var two := shield_up >= 2 and arm_r != null
	var st := 1.2 if two else 1.27
	var phi := 0.25 if two else 0.42
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-PI + 0.05, 0, phi), k)
	arm_l.scale = arm_l.scale.lerp(Vector3(1, st, 1), k)
	_elbow(elbow_l, 0.0, k)
	if two:
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-PI + 0.05, 0, -phi), k)
		arm_r.scale = arm_r.scale.lerp(Vector3(1, st, 1), k)
		_elbow(elbow_r, 0.0, k)
	# W19 kapı: model giyende kalkanı GDeri modelin başının üstüne koyar, eller alttan tutar (GDeri._kalkan_yerlestir): bebeğin
	# uzamış elinin üstüne konunca model kolları dümdüz havadaydı, kalkan başın 30-40 cm üstünde
	if shield_node and is_instance_valid(shield_node) and elbow_l and body and not model_kol:
		var hand := elbow_l.global_transform * Vector3(0, -0.27, 0)
		if two and elbow_r:
			hand = (hand + elbow_r.global_transform * Vector3(0, -0.27, 0)) * 0.5
		var up := body.global_basis.y.normalized()
		shield_node.global_position = hand + up * 0.09
		shield_node.global_basis = body.global_basis.orthonormalized() * Basis.from_euler(Vector3(-PI * 0.5 + 0.12, 0, 0))


## Dönüşün x ve z'si tek yazışta; ikisi de yerindeyse hiç yazılmaz
## Havada savrulan/düşen (activity "fall"; patlamada, surdan, merdivenden): kollar yukarı savrulur ve çırpınır, bacaklar
## ayrı ayrı tepinir, gövde geriye kaykılır, baş geride. Kişiden kişiye evre ve genlik farklı (aynı kalıp tahta duruş
## değil). Zaman durunca (donma karesi) o anki duruşta kalır. Eski: tek sabit duruş (STATIC_POSES "fall").
func _savrulma(k: float) -> void:
	var sd := float(Evre.no(owner) % 997) if owner else 0.0
	var ph := sd * 0.37
	var a := 0.7 + fmod(sd * 0.13, 0.5)
	var t := _t * (7.5 + fmod(sd, 3.0))
	body.rotation.x = lerpf(body.rotation.x, -0.3 - 0.15 * sin(t * 0.5 + ph), k)
	body.rotation.z = lerpf(body.rotation.z, 0.12 * sin(ph), k)
	if leg_l:
		leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.7 + sin(t + ph) * 0.55 * a, 0, -0.18 - 0.1 * sin(t * 0.7)), k)
	if leg_r:
		leg_r.rotation = leg_r.rotation.lerp(Vector3(0.1 + sin(t + ph + PI) * 0.55 * a, 0, 0.18 + 0.1 * sin(t * 0.8)), k)
	_knee(knee_l, 0.8 + 0.5 * sin(t * 1.3 + ph), k)
	_knee(knee_r, 0.5 + 0.5 * sin(t * 1.3 + ph + 2.0), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.3 + sin(t * 1.1 + ph) * 0.8 * a, 0, -0.55 - 0.35 * sin(t * 0.9 + ph)), k)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.0 + sin(t * 1.1 + ph + 2.4) * 0.8 * a, 0, 0.55 + 0.35 * sin(t * 0.8)), k)
	_elbow(elbow_l, -0.4 - 0.5 * (0.5 + 0.5 * sin(t * 1.7 + ph)), k)
	_elbow(elbow_r, -0.4 - 0.5 * (0.5 + 0.5 * sin(t * 1.5 + ph + 1.0)), k)
	if head:
		head.rotation = head.rotation.lerp(Vector3(-0.35, 0.2 * sin(ph), 0), k)
	body.position.y = lerpf(body.position.y, 0.0, k)


## G38 MIZRAK DÜRTÜŞÜ (MizrakHamle): gövde ve bacak. h −1 geri çekilmiş, 1 uzanmış; e sapın aşağı eğimi (rad): surdan aşağı
## dürten daha çok eğilir. Ayaklar kökün yerelinde sabit (sol önde, sağ arkada), dizler iki kemikli çözümle: ağırlık arka
## ayaktan öne geçer, basan ayak kaymaz. Kalça ve omuz döner: geride mızraklı omuz geride, itişte öne savrulur.
var hamle_h := 0.0
var hamle_e := 0.0
const HAMLE_ON := 0.25       # ön ayak (kökten, m)
const HAMLE_ARKA := -0.24

func _hamle(k: float) -> void:
	var a := clampf(hamle_h * 0.5 + 0.5, 0.0, 1.0)
	var dik := clampf(hamle_e / 0.6, 0.0, 1.0)
	var kk := minf(k * 1.8, 1.0)
	var egil := lerpf(0.03, 0.2, a) + dik * 0.1
	var don := lerpf(0.62, -0.05, a)
	body.rotation = Vector3(lerpf(body.rotation.x, egil, kk), lerp_angle(body.rotation.y, don, kk), lerpf(body.rotation.z, 0.0, kk))
	body.position.y = lerpf(body.position.y, lerpf(-0.03, -0.075, a), kk)
	_hamle_bacak(leg_l, knee_l, Vector3(-0.1, 0.0, HAMLE_ON), kk)
	_hamle_bacak(leg_r, knee_r, Vector3(0.13, 0.0, HAMLE_ARKA), kk)
	if arm_l and arm_r:
		# Kolların görünen pozunu GDeri kurar (sap modelin omzuna göre); bebeğin kolları yalnız sapın yanında kalır
		arm_l.rotation = arm_l.rotation.lerp(Vector3(lerpf(-0.9, -1.3, a), 0, -arm_rest_z - 0.1), kk)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(lerpf(-0.45, -1.75, a), 0, arm_rest_z + 0.1), kk)
		_elbow(elbow_l, lerpf(-0.8, -0.4, a), kk)
		_elbow(elbow_r, lerpf(-1.5, -0.1, a), kk)
	if head:
		# Baş hedefe bakar: gövde dönse de yüz öne, dürterken aşağı
		head.rotation = head.rotation.lerp(Vector3(-egil * 0.6 + hamle_e * 0.35, -don * 0.85, 0), kk)
	_shield_arms(k)


func _hamle_bacak(leg: Node3D, knee: Node3D, ayak: Vector3, k: float) -> void:
	if leg == null or knee == null:
		return
	var ust := -knee.position.y
	var bilek := maxf(leg.position.y - ust * 2.0, 0.0)
	var v := body.transform.affine_inverse() * (ayak + Vector3(0, bilek, 0)) - leg.position
	var d := clampf(Vector2(v.y, v.z).length(), 0.1, ust * 2.0 * 0.998)
	var b := acos(clampf(d / (2.0 * ust), 0.0, 1.0))        # iki kemik eşit: uyluk ve baldır doğrudan b kadar açılır
	leg.rotation = leg.rotation.lerp(Vector3(-atan2(v.z, -v.y) - b, 0, asin(clampf(v.x / maxf(d, 0.1), -0.5, 0.5))), k)
	_knee(knee, 2.0 * b, k)


func _set_xz(n: Node3D, x: float, z: float) -> void:
	var r := n.rotation
	# W20 FX-F: gövdenin GDeri'nin yazdığı dönüş farkı (yaw_ofs) korunur (yoksa aşağıdaki dal onu karede %30 sıfıra çekiyordu)
	var y0 := yaw_ofs if n == body and yaw_ofs != 0.0 and absf(r.y - yaw_ofs) < 0.01 else 0.0
	var fy := absf(r.y - y0)
	if fy > 5e-5 and fy < 0.8 and (n == body or n == arm_l or n == arm_r):
		# Gövdede ve kolda kalan küçük dikey pay (mızrak dürtüşünde gövde, kalkanlı yürüyüşte ya da kavuşukken kol) zamanla söner:
		# karede %30 silinince ilk karede 7-9° atlıyordu. x ve z de en çok 10 rad/sn: yürüyüş dalı onları doğrudan yazar, kavuşuk
		# koldan yürümeye başlayanın kolu tek karede 26-48° sıçrardı
		var en := 10.0 * _dt
		n.rotation = Vector3(r.x + clampf(x - r.x, -en, en), _sonen_y(r.y, y0), r.z + clampf(z - r.z, -en, en))
		return
	if fy > 0.01:
		# 0.99.139: bağdaştan kalkış (bacak Y'de büyük açıda): Euler bileşenleri tek tek sıfırlanırsa bacak garip
		# ara pozlardan geçer; kuaterniyonla hedefe yumuşakça döner (60 Hz'de karede 0,3)
		n.quaternion = n.quaternion.slerp(Quaternion.from_euler(Vector3(x, 0.0, z)), 1.0 - pow(0.7, _dt * 60.0))
		return
	if absf(r.x - x) + absf(r.z - z) > 0.0004:
		n.rotation = Vector3(x, r.y, z)


## Artık dikey dönüşün bu kareki değeri: y0'a zamanla iner ve tam oturur (GDeri._donus_yumusat gövdeyi ancak sıfırdayken yumuşatır)
func _sonen_y(y: float, y0: float) -> float:
	y = y0 + (y - y0) * exp(-8.0 * _dt)
	return y if absf(y - y0) > 0.002 else y0


func _knee(n: Node3D, a: float, k := 1.0) -> void:
	if n:
		var r := n.rotation.x
		var v := lerpf(r, a, k)
		if absf(v - r) > 0.0004:     # yerine oturmuşsa yazılmaz (her yazış alt ağacı dolaşır)
			n.rotation.x = v


## Yük taşıma kolları: önde tutulan yük (iki kol öne) ya da omuzda kalas (sağ el omuzdaki kalası tutar, sol kol serbest).
## W20 FX-E (3. tur, #3b): önünde ağır yük taşıyan gövdesini hafifçe geriye verir (rad; yükün ağırlığı ayakların üstüne gelir).
## Person.carry yazar (yük türüne göre); yürüyüşün öne eğimini (0,06) geri alır. GDERI_FX3E0=1 / GDERI_FX3EEGIM0=1: 0
var yuk_egim := 0.0

func _carry_arms(k: float) -> void:
	if owner and owner.has_meta("shoulder_load"):
		arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.75, 0, 0.3), k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.15, 0, -0.12), k)
		_elbow(elbow_r, -1.7, k)
		_elbow(elbow_l, -0.3, k)
		return
	# Kollar öne ve içe: eller yükün iki yanında (x ≈ ±0.25), yük gövdeden açıkta (Person.carry load_z)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.72, 0, -0.2), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.72, 0, 0.2), k)
	_elbow(elbow_l, -0.95, k)
	_elbow(elbow_r, -0.95, k)


## W20 FX-E (#53, 20 gedikteki işçiler: hamal modeli, sırtta çanta): tek elli tokmak/balta işinde BOŞ sol kol öne-dışa
## açıktı (tokmak omuz -0,8 öne/-0,25 dışa, dirsek -0,7; balta -0,85/-0,1, dirsek -0,9): GDeri IS_KOL'da boş el de bebeğin
## avucuna gittiğinden modelin uzun kolu bel hizasında öne-yana dümdüz, avuç açık havada ("T kol"; çürütücü: 20 hamal-1/2
## bos on34). Gerçekte tek elle vuran işçinin boş kolu yanında sarkar: gövde işe eğikken kol dikeyde kalır (omuz açısı
## gövdenin eğimini geri alır), dirsek hafif bükük, el uyluğun önünde; vuruşla (vur 0..1: kaldırış) gövdenin tepkisiyle
## birkaç derece geri-ileri gider. GDERI_FXE0=1 / GDERI_FXEISKOL0=1: eski pozlar
static var FXE_ISKOL := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEISKOL0")
## Tokmağın en yüksek kalkışı (omuz açısı, rad; eskisi 2,5)
const ISKOL_KALK := 1.95

## W20 FX-E (3. tur, #3c: 20 gedikteki hamallar) GERÇEK VURUŞ. Çürütücü 2: "tokmak bel hizasında BOŞLUĞA vuruyor, kalkan üst kol
## başın yanında biçimsiz et kütlesi; balta göğsün önünde havayı kesiyor, ağzı yüzün önünden geçiyor". Kök: "hammer"/"chop"
## pozları hedefsiz açı salınımıydı; vurulacak bir iş yoktu (WallFight.add_builders yalnız kişiyi koyuyordu). is_hedef verilince
## (dünya noktası) vuruş açıları aletin GERÇEK ucundan çözülür (_vurus_coz): vuruş anında uç hedefe değer; kaldırışta üst kol en
## çok VURUS_OMUZ (omuz hizasının altında), alet omzun dışında (kol dışa VURUS_DIS açık) kalkar, savuruş düzlemi yüzün
## dışından geçer. GDERI_FX3E0=1 / GDERI_FX3EHAMAL0=1: hedef verilmez (eski salınım)
var is_hedef := Vector3.INF
var is_alet: Node3D = null
var is_dondu := false         # işinden yana döndü (Person: yanına gelene bakıyor): alet iner, boşluğa vurmaz
var is_dinlen := false        # işi var ama vuracak yeri yok (WallFight._is_kur): alet elinde bekler
var is_uc := Vector3.ZERO      # aletin vuran ucu (aletin yereli; görünen ağından ölçülür)
var _vr_ag := 0                # ölçülen görünen ağ (model sonradan takılır: GDeri kavrama)
var _vr_olcu: Array = []       # is_uc'un ölçüldüğü ağlar ve alete göre yerleri (değişmediyse köşeler yeniden okunmaz)
var _vr_don := 0.0             # gövdenin köke göre son dönüşü (kare kare)
var _vr_w := 0.0               # beklemeden vuruşa geçiş ağırlığı
var _vr := []                  # vuruş açıları [omuz x, omuz z, dirsek x, gövde y dönüşü] ve hedefi
const VURUS_OMUZ := 1.1
const VURUS_DIS := 0.55
const VURUS_KABAR := 0.16      # kalkışın ortasında dirsek gövdeden bu kadar daha açılır
const VURUS_AC := 0.28         # vuruşta kolun en az dışa açıklığı: dirsek giysinin / çanta kayışının içinden geçmez
## W20 FX-E onarım (20 hamal-1/3 on34, çürütücü engel: "çanta kayışı üst kola testere gibi giriyor"): hamal modelinde kayış omzun
## önünden koltuk altına iner; üst kol gövdeye 12-20° açıkken pazının içi kayışın İÇİNDEN geçiyor, iki kaba ağın kesişimi yırtık deri
## gibi görünüyordu (çizilen ağın çevrimdışı çözümü, E/model/ten2.py: vuruşta +12°, kalkışta +20° açıklıkta kesişim görünmüyor;
## iri, sırtı yüklü adamın kolu zaten bu kadar açık durur). GDERI_FX3E0=1 / GDERI_FX3EKOLAC0=1: eski açıklık
static var FX3E_KOLAC := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EKOLAC0")
## Kol açılınca uç dışa kayar ve kazığa yetişmez: üst kol kendi ekseninde İÇE döner (dirsek dışta, ön kol işe doğru; gerçek vuruş),
## çözücü omuz öne / üst kol dönüşü / dirsek üçlüsünü arar. Yetişmeyen işte açıklık bir basamak iner. Aletin yüzü (ağzı) çözülen
## kola göre sapın çevresinde işe düz çevrilir (sabit SAP_DON yalnız eski kola uyuyordu)
const KOLAC_VUR := [0.5, 0.36, 0.28]       # vuruşta üst kolun dışa açıklığı (rad), sırayla denenir
const KOLAC_KALK := 0.95                    # tepede omuz z'si
## Vuruş boyunca gövde eğimi 0,12 rad'ın ALTINDA kalır: GDeri._bacak_anim_mi eğik gövdede yere basmayı bırakıyor. Eğim 0,20 ile 0,08
## arasında salınınca ayak kilidi her vuruşta açılıp yeniden kuruluyordu: ayak 15-25 cm yana adım atıp yerde geri kayıyordu
## (20, tokmakçı ve baltacı: 25 sn'de 3,2 / 3,5 m kayma; eski salınımda 0,3 m)
## W20 FX-E onarım (çürütücü engel: 20 hamal-3 hep dizleri bükük, öne devrilecek gibi): gövde kökten (ayak bileğinden) eğiliyor; 0,11
## rad'da kalça 10 cm öne kayıyor, hamalın gövdesi zaten kökün 18 cm önünde: kalça basan ayakların 20-25 cm önündeydi (is_yer
## IS_AYAK=1: işçi 2 kalça z 0,23, ayaklar -0,05 / 0,04). Kalçadan eğmek (gövdeyi geri kaydırmak) denendi: ayakların evi de gövdeyle
## kaydı, kayma 0,1 -> 0,8 m. Gövde vuruş boyunca dik ve sabit (0,03), işi kol görür; iş 10 cm yakında (WallFight.DIK_PAY).
## GDERI_FX3E0=1 / GDERI_FX3EDIK0=1: 0,05-0,11 rad salınan eğim
static var FX3E_DIK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EDIK0")
static var VURUS_EGIM := 0.03 if FX3E_DIK else 0.11
static var VURUS_EGIM_SAL := 0.0 if FX3E_DIK else 0.06   # kaldırışta gövde bu kadar doğrulur
## W20 FX-E onarım: hedef bel üstündeyken (20: kazık başı 0,82-0,89 m) ön kol yataya yaklaşıyor, alet ona sabit açıda: tokmağın yüzü
## kazığa 14-21° eğik iniyordu (kenarıyla vuruyordu). Gerçek vuruşta fark bilekten gelir: vuruşta bilek işe doğru bükülür (en çok
## VBILEK_EN), kaldırışta geri kurulur (VBILEK_KUR), iniş sonunda açılır. GDERI_FX3E0=1 / GDERI_FX3EVBILEK0=1: sap ön kola hep sabit
static var FX3E_VBILEK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EVBILEK0")
const VBILEK_EN := 0.3
const VBILEK_KUR := 0.3
var _vr_sap = null             # aletin çözümden önceki yönü (her çözüm buradan başlar: pay birikmez)
var _vr_alt: Node3D = null     # onun aleti
var _vr_duz := Basis.IDENTITY  # aletin bilek payı katılmamış yönü (vuruş çözümünden)
var _vr_byt := 0.0             # vuruş anındaki bilek payı (rad, aletin yan ekseninde)
const VURUS_PAY := 0.07        # çözülen vuruşta ucun hedefe en çok uzaklığı (m); fazlası boşluğa vurmaktır

## G38 GÖVDE KATILIMI: gövdenin (omurga) kalçaya göre istenen dönüşü (rad: x öne, y dönme, z yana); GDeri._gk_uygula süzer ve
## omurgaya paylaştırır. Her kare sıfırdan yazılır (animate başında ZERO); iş ve jest dalları doldurur. gk_hiz: yayın hızı (1/sn)
var gk := Vector3.ZERO
var gk_hiz := 9.0
## Omuzların jest payı (rad): sol yukarı, sol öne, sağ yukarı, sağ öne ("l"/"r": Rig kolları). GDeri köprücüğe yazar
var gk_omuz := Vector4.ZERO
var _jg: KonusGovde.Jest = null

## Tek elle vuruş (tokmak, çekiç, balta): kaldırırken vuran omuz geri ve yukarı, inişte gövde kolun önünden döner ve öne kapanır
func _gk_vurus(kalk: float, guc := 1.0) -> void:
	gk = Vector3(lerpf(0.17, -0.06, kalk), lerpf(-0.12, 0.34, kalk), lerpf(-0.05, 0.09, kalk)) * guc
	gk_hiz = 16.0


func _vurus_var() -> bool:
	return is_hedef != Vector3.INF and is_instance_valid(is_alet) and arm_r != null and elbow_r != null \
			and is_alet.get_parent() == elbow_r


## Aletin vuran ucu: görünen ağının sap ucundaki (+z) yarısında en alçak (-y: vuran ağız) köşelerinin ortası
func _vurus_uc() -> void:
	var inv := is_alet.global_transform.affine_inverse()
	var v := PackedVector3Array()
	var olcu: Array = []
	_vr_ag = 0
	for m in is_alet.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		_vr_ag += int(mi.get_instance_id() % 1000003)
		olcu.append([mi.mesh, inv * mi.global_transform])
	# Aynı ağlar alete göre aynı yerdeyse uç da aynıdır (hedef değişince ya da kişi dönünce köşeler baştan okunuyordu)
	var ayni := not olcu.is_empty() and olcu.size() == _vr_olcu.size()
	for i in (olcu.size() if ayni else 0):
		ayni = ayni and olcu[i][0] == _vr_olcu[i][0] and (olcu[i][1] as Transform3D).is_equal_approx(_vr_olcu[i][1])
	if ayni:
		return
	_vr_olcu = olcu
	for o: Array in olcu:
		var ag: Mesh = o[0]
		var x: Transform3D = o[1]
		for si in ag.get_surface_count():
			var a := ag.surface_get_arrays(si)
			if not a.is_empty() and a[Mesh.ARRAY_VERTEX] != null:
				for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
					v.append(x * q)
	var zen := -INF
	for q in v:
		zen = maxf(zen, q.z)
	var alt := INF
	for q in v:
		if q.z > zen * 0.55:
			alt = minf(alt, q.y)
	var top := Vector3.ZERO
	var n := 0
	for q in v:
		if q.z > zen * 0.55 and q.y < alt + 0.012:
			top += q
			n += 1
	if n > 0:
		is_uc = top / n


## Vuruş anının açıları: aletin ucu hedefe en yakın (kaba ızgara, sonra inceltme). Gövde VURUS_EGIM eğik
func _vurus_coz() -> void:
	if FX3E_VBILEK:
		if _vr_alt != is_alet:
			_vr_alt = is_alet
			_vr_sap = is_alet.basis
		is_alet.basis = _vr_sap
		_vr_byt = 0.0
	_vurus_coz_sap()
	_vr_duz = is_alet.basis
	if not FX3E_KOLAC or _vr.is_empty() or float(_vr[4]) > VURUS_PAY:
		return
	for i in (4 if FX3E_VBILEK else 2):
		# Vuruş anında yüzün (aletin -y'si) dünyada aşağıya açısı, sapın çevresinde
		var ks := [body.rotation, arm_r.rotation, elbow_r.rotation]
		body.rotation.x = VURUS_EGIM
		arm_r.rotation = Vector3(float(_vr[0]), float(_vr[7]), float(_vr[1]))
		elbow_r.rotation = Vector3(float(_vr[2]), 0, 0)
		var asagi := is_alet.global_basis.orthonormalized().inverse() * Vector3.DOWN
		body.rotation = ks[0]
		arm_r.rotation = ks[1]
		elbow_r.rotation = ks[2]
		var don := clampf(Vector2(0, -1).angle_to(Vector2(asagi.x, asagi.y)), -0.7, 0.7)
		var yat := 0.0      # yüzün sap boyunca eğimi (sap yatay değil): bilekten, toplam en çok VBILEK_EN
		if FX3E_VBILEK:
			yat = clampf(_vr_byt + atan2(-asagi.z, Vector2(asagi.x, asagi.y).length()), -VBILEK_EN, VBILEK_EN) - _vr_byt
		if absf(don) < 0.03 and absf(yat) < 0.03:
			return
		var eb := is_alet.basis
		var ev := _vr
		var ed := [_vr_duz, _vr_byt]
		_vr_duz = (_vr_duz.orthonormalized() * Basis(Vector3.BACK, don)).scaled(eb.get_scale())
		_vr_byt += yat
		_vurus_bilek(0.0)
		_vurus_coz1()
		if float(_vr[4]) > maxf(float(ev[4]) + 0.01, 0.03):
			is_alet.basis = eb
			_vr = ev
			_vr_duz = ed[0]
			_vr_byt = ed[1]
			return


## Aletin yönü: vuruşta (kalk 0) çözülen bilek payı, kalkışta (kalk 1) geri kurulmuş bilek
func _vurus_bilek(kalk: float) -> void:
	is_alet.basis = (_vr_duz.orthonormalized() * Basis(Vector3.RIGHT, lerpf(_vr_byt, -VBILEK_KUR if FX3E_VBILEK else 0.0, kalk))).scaled(_vr_duz.get_scale())


func _vurus_coz_sap() -> void:
	_vurus_coz1()
	# Hedef bel üstündeyse (fıçının tepesindeki kazık) sap önkola daha dik tutulur: en iyi erişen sap açısı kalır
	var sm: Array = is_alet.get_meta("sap", [])
	if sm.is_empty() or float(_vr[4]) < 0.03:
		return
	var sc := is_alet.basis.get_scale()
	var en: Array = _vr
	var esap: Basis = is_alet.basis
	for sap: float in [0.7, 0.4, 0.1, -0.2]:
		is_alet.basis = (Basis(Vector3.RIGHT, sap) * Basis(Vector3.BACK, float(sm[1]))).scaled(sc)
		_vurus_coz1()
		if float(_vr[4]) < float(en[4]) - 0.01:
			en = _vr
			esap = is_alet.basis
	_vr = en
	is_alet.basis = esap


func _vurus_coz1() -> void:
	if FX3E_KOLAC:
		var eni: Array = []
		for ac: float in KOLAC_VUR:
			_vurus_coz_ac(ac)
			if eni.is_empty() or float(_vr[4]) < float(eni[4]) - 0.01:
				eni = _vr
			if float(eni[4]) < 0.03:
				break
		_vr = eni
		return
	var ks := [body.rotation, arm_r.rotation, elbow_r.rotation]
	body.rotation.x = VURUS_EGIM
	var en := [-0.7, 0.1, -0.4]
	var enm := INF
	var adim := [0.15, 0.1, 0.15]
	for tur in 4:
		var m: Array = en.duplicate()
		var n := 7 if tur == 0 else 2
		for i in range(-n, n + 1):
			for j in range(-n if tur > 0 else -3, (n if tur > 0 else 3) + 1):
				for l in range(-n, n + 1):
					var ax := clampf(float(m[0]) + i * float(adim[0]), -1.25, 0.1)
					var az := clampf(float(m[1]) + j * float(adim[1]), VURUS_AC, 0.6)
					var ex := clampf(float(m[2]) + l * float(adim[2]), -1.9, -0.12)
					arm_r.rotation = Vector3(ax, 0, az)
					elbow_r.rotation = Vector3(ex, 0, 0)
					var d := (is_alet.global_transform * is_uc).distance_to(is_hedef) + absf(ex + 0.45) * 0.004
					if d < enm:
						enm = d
						en = [ax, az, ex]
		for a in 3:
			adim[a] = float(adim[a]) * 0.4
	body.rotation = ks[0]
	arm_r.rotation = ks[1]
	elbow_r.rotation = ks[2]
	_vr = [en[0], en[1], en[2], is_hedef, enm, owner.global_transform, body.rotation.y, 0.0]


## Üst kol dışa ac kadar açıkken uca en yakın [omuz öne, üst kolun kendi ekseninde dönüşü, dirsek]
func _vurus_coz_ac(ac: float) -> void:
	var ks := [body.rotation, arm_r.rotation, elbow_r.rotation]
	body.rotation.x = VURUS_EGIM
	# Arama düğüm yazmadan: ucun üst kol çerçevesindeki yeri yalnız dirseğe bağlı, omuz yalnız çevirir (ölçüldü: 6,4 ms → 1,2 ms, sonuç aynı)
	var uc := elbow_r.global_transform.affine_inverse() * (is_alet.global_transform * is_uc) * elbow_r.scale
	var ust := (arm_r.get_parent() as Node3D).global_transform
	var om := ust * arm_r.position
	var en := [-0.7, 0.0, -0.4]
	var enm := INF
	var adim := [0.15, 0.15, 0.15]
	for tur in 4:
		var m: Array = en.duplicate()
		var n := 7 if tur == 0 else 2
		var exs := PackedFloat32Array()
		var ucs := PackedVector3Array()
		for l in range(-n, n + 1):
			var ex := clampf(float(m[2]) + l * float(adim[2]), -1.9, -0.12)
			exs.append(ex)
			ucs.append((elbow_r.position + uc.rotated(Vector3.RIGHT, ex)) * arm_r.scale)
		for i in range(-n, n + 1):
			var ax := clampf(float(m[0]) + i * float(adim[0]), -1.25, 0.1)
			var bx := ust.basis * Basis.from_euler(Vector3(ax, 0, ac))
			for j in range(-mini(n, 6), mini(n, 6) + 1):
				var don := clampf(float(m[1]) + j * float(adim[1]), -0.9, 0.9)
				var b := bx * Basis(Vector3.UP, don)
				var ek := absf(don) * 0.004
				for l in exs.size():
					var d := (om + b * ucs[l]).distance_to(is_hedef) + absf(exs[l] + 0.45) * 0.004 + ek
					if d < enm:
						enm = d
						en = [ax, don, exs[l]]
		for a in 3:
			adim[a] = float(adim[a]) * 0.4
	var e := (Basis.from_euler(Vector3(float(en[0]), 0, ac)) * Basis(Vector3.UP, float(en[1]))).get_euler()
	body.rotation = ks[0]
	arm_r.rotation = ks[1]
	elbow_r.rotation = ks[2]
	_vr = [e.x, e.z, en[2], is_hedef, enm, owner.global_transform, body.rotation.y, e.y]


func _vurus(k: float, tempo: float, bukum: float) -> void:
	# Gövde köke göre dönüyorsa (GDeri._donus_yumusat: kökün ani dönüşü gövdeye 0,45 sn'de geçer) vuruş dönüş bitince çözülür:
	# dönerken çözülünce kök yerinde olduğundan bir daha çözülmüyordu (20o tokmakçı: uç hedeften 1,31 m uzakta, alet hep elde bekliyor)
	var don := absf(angle_difference(_vr_don, body.rotation.y)) > 0.002
	_vr_don = body.rotation.y
	if don:
		_vr = []
		_vr_w = 0.0
		_vurus_dinlen(k)
		return
	if not _vr.is_empty():
		# Kişi yerinden oynadıysa (itilme, dönüş) açılar yeni yerinden
		var g0: Transform3D = _vr[5]
		if g0.origin.distance_to(owner.global_position) > 0.03 or g0.basis.z.angle_to(owner.global_basis.z) > 0.04 \
				or absf(angle_difference(float(_vr[6]), body.rotation.y)) > 0.04:
			_vr = []
	if _vr.is_empty() or _vr[3] != is_hedef or Engine.get_process_frames() % 30 == 0:
		var ag := 0
		for m in is_alet.find_children("*", "MeshInstance3D", true, false):
			if (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).is_visible_in_tree():
				ag += int(m.get_instance_id() % 1000003)
		if _vr.is_empty() or _vr[3] != is_hedef or (ag != _vr_ag and ag != 0):
			_vurus_uc()
			_vurus_coz()
	if float(_vr[4]) > VURUS_PAY:
		_vr_w = 0.0
		_vurus_dinlen(k)      # uç hedefe yetişmiyor: havaya vurmaz
		return
	var ph := fmod(_t * tempo, 1.0)
	# Kaldırış yavaş, tepede kısa duruş, hızlanan iniş, vuruşta kısa duraklama ve sekme
	var kalk := 0.0
	if ph < 0.12:
		kalk = 0.0
	elif ph < 0.58:
		kalk = smoothstep(0.12, 0.58, ph)
	elif ph < 0.67:
		kalk = 1.0
	elif ph < 0.86:
		kalk = 1.0 - pow((ph - 0.67) / 0.19, 1.9)      # G38: iniş 0,16 -> 0,22 sn (GOZ_43_1 md. 5: ara poz yoktu)
	else:
		kalk = 0.07 * sin((ph - 0.86) / 0.14 * PI)
	# Kaldırışta önce dirsek bükülür (alet gövdeye yakın kalkar), inişte omuz önden gider, bilek kamçısı
	var kd := pow(kalk, 0.8)
	_vr_w = 1.0 if _vr_w > 0.97 else lerpf(_vr_w, 1.0, k * 0.5)      # beklemeden vuruşa yumuşak giriş (tek karede sıçrama yok)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(lerpf(float(_vr[0]), -VURUS_OMUZ, kalk), lerpf(float(_vr[7]), 0.0, kalk),
			lerpf(float(_vr[1]), maxf(KOLAC_KALK, float(_vr[1])) if FX3E_KOLAC else VURUS_DIS, kalk) + VURUS_KABAR * sin(kalk * PI)), _vr_w)
	_elbow(elbow_r, lerpf(float(_vr[2]), minf(-bukum, float(_vr[2]) - 0.25), kd), _vr_w)
	if FX3E_VBILEK:
		_vurus_bilek(kalk)
		is_alet.basis = (_vr_sap as Basis).orthonormalized().slerp(is_alet.basis.orthonormalized(), _vr_w).scaled(_vr_duz.get_scale()) if _vr_w < 0.999 else is_alet.basis
	var egim := VURUS_EGIM - VURUS_EGIM_SAL * kalk
	body.rotation.x = egim if absf(body.rotation.x - egim) < 0.08 else lerpf(body.rotation.x, egim, k)
	_is_bos_kol(egim, kalk, k)
	_gk_vurus(kalk, _vr_w)
	if head:
		head.rotation = head.rotation.lerp(Vector3(0.38, 0.3, 0), k)


## Vuracak yer yokken: alet eli belin önünde, öbür kol sarkık
func _vurus_dinlen(k: float) -> void:
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.12, 0, 0.42 if FX3E_KOLAC else 0.2), k)
	_elbow(elbow_r, -0.75, k)
	body.rotation.x = lerpf(body.rotation.x, 0.02, k)
	_is_bos_kol(0.02, 0.0, k)
	if head:
		head.rotation = head.rotation.lerp(Vector3(0.1, sin(_t * 0.4) * 0.25, 0), k)


func _is_bos_kol(egim: float, vur: float, k: float) -> void:
	# Dünyada dikeyin biraz önü: gövde egim kadar öne eğikse (+x) sarkık kol gövdeyle geriye döner; omuz -x'e (öne) o kadar
	# açılır (stüdyo tepsi_kare t1-t2: +egim'de el kalçanın arkasında, -egim'de önünde). Tokmak kalkarken kol biraz geri
	var x := -egim - 0.08 + vur * 0.06
	arm_l.rotation = arm_l.rotation.lerp(Vector3(x, 0, -arm_rest_z + 0.02), k)
	_elbow(elbow_l, -0.32 - vur * 0.08, k)


## Önündeki arabanın tutamağını iki eliyle kavrar (Kurye Zeki): yürürken de, dururken de
func _push_arms(k: float) -> void:
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.9, 0, 0.1), k)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
	_elbow(elbow_r, -0.35, k)
	_elbow(elbow_l, -0.35, k)


## Eli kişinin yerelindeki noktaya uzatır (omuz-dirsek-avuç, iki kemik): dirsek aşağıda ve dışarıda kalır.
func _el_uzan(kol: Node3D, dirsek: Node3D, hedef: Vector3, k: float, kz := 0.06) -> void:
	if kol == null or dirsek == null:
		return
	var ust: Node3D = kol.get_parent()
	var s := kol.position
	# Giyilen modelin kolu bebeğinkinden uzundur: modelin avucu hedeften ne kadar sapıyorsa hedef o kadar kaydırılır
	var dg := owner.global_transform * hedef
	var gd := owner.get_node_or_null("GDeri")
	if gd and gd.has_method("avuc") and bool(gd.get("giyildi") if gd.get("giyildi") != null else true):
		var av: Array = gd.avuc("r" if kol == arm_r else "l")
		if (av[1] as Vector3).is_finite():
			var kay: Vector3 = kol.get_meta("uzan_kay", Vector3.ZERO)
			kay = (kay + (dg - (av[1] as Vector3)) * kz).limit_length(0.35)
			kol.set_meta("uzan_kay", kay)
			dg += kay
	var h: Vector3 = ust.global_transform.affine_inverse() * dg - s
	var l1 := dirsek.position.length()
	var l2 := (dirsek.get_meta("hand", Vector3(0, -0.3, 0)) as Vector3).length()
	var d := clampf(h.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var e := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var bos := Vector3(0, -l1 - l2 * cos(e), l2 * sin(e))          # kol sarkıkken avucun yeri
	var q := Quaternion(bos.normalized(), h.normalized())
	var yan := signf(s.x) if absf(s.x) > 0.01 else 1.0
	q = Quaternion(h.normalized(), yan * DIRSEK_DIS) * q
	kol.quaternion = kol.quaternion.slerp(q, k)
	_elbow(dirsek, -e, k)


## Giyilen modelin kendi omzu ve kol boyuyla uzanış: geri besleme birikmediği için hızlı el yolunda (haç) el yana kaçmaz.
## Dönüş kapanışı: [omuz (dünya), üst kol, ön kol + avuç (m)]; model yoksa boş
func _model_kol(sol: bool) -> Array:
	var gd := owner.get_node_or_null("GDeri")
	if gd == null or not gd.has_method("giyili") or not gd.giyili():
		return []
	var sk := gd.get("skel") as Skeleton3D
	for z: Dictionary in gd.get("_zincir"):
		if z["tur"] == "kol" and z["yan"] == ("l" if sol else "r"):
			var o: Array = []
			for i in 2:
				o.append(sk.global_transform * sk.get_bone_global_pose(int(z["kem"][i])).origin)
			var av: Vector3 = gd.avuc("l" if sol else "r")[1]
			if not av.is_finite():
				return []
			return [o[0], (o[1] as Vector3).distance_to(o[0]), (o[1] as Vector3).distance_to(av)]
	return []


func _el_uzan_m(kol: Node3D, dirsek: Node3D, hedef: Vector3, k: float) -> void:
	var m := _model_kol(kol == arm_l)
	if m.is_empty():
		_el_uzan(kol, dirsek, hedef, k)
		return
	var ust: Node3D = kol.get_parent()
	var ters := ust.global_transform.affine_inverse()
	var olc := ters.basis.get_scale().y
	var h: Vector3 = ters * (owner.global_transform * hedef) - ters * (m[0] as Vector3)
	var l1: float = m[1] * olc
	var l2: float = m[2] * olc
	var d := clampf(h.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var e := PI - acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var q := Quaternion(Vector3(0, -l1 - l2 * cos(e), l2 * sin(e)).normalized(), h.normalized())
	q = Quaternion(h.normalized(), (signf(kol.position.x) if absf(kol.position.x) > 0.01 else 1.0) * DIRSEK_DIS) * q
	kol.quaternion = kol.quaternion.slerp(q, k)
	_elbow(dirsek, -e, k)


static var DIRSEK_DIS := 0.5
## Alkış: avuçların buluştuğu yer (orta çizgiden yana, omuzdan aşağı, öne) ve her elin açılması (m)
static var ALKIS := Vector3(0.018, 0.22, 0.31)
const ALKIS_AC := 0.13


func _elbow(n: Node3D, a: float, k := 1.0) -> void:
	if n:
		var r := n.rotation.x
		var v := lerpf(r, a, k)
		if absf(v - r) > 0.0004:
			n.rotation.x = v


## Fener tutan sağ kol: üst kol öne 60°, ön kol neredeyse yatay (ikisi birlikte 83°: ışık 7° aşağı), el göğsün önünde
func _beam_arm(k: float) -> void:
	if not beam_arm or arm_r == null:
		return
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.05, 0, 0.06), k)
	_elbow(elbow_r, -0.4, k)


## İş hareketi; true dönerse normal boşta/konuşma animasyonu atlanır.
## Konuşurken de kolları iş duruşunda kalanlar: gazeteyi tutan (Sabri), arabayı iten (Zeki), elleri arkada ceza
## köşesindeki (Hitler; konuşma jestiyle kolları önündeki duvara giriyordu)
## Oturuş etkinlikleri (konuşma jesti bunlarda kısıtlanır: el koltuğa/banka girmesin)
const SEATED := ["sit", "sit_ground", "write", "row", "whittle", "read_ground", "doze", "write_desk", "sit_astride"]
## Yerde bağdaş kuranlar (bacak pivotlarının bağdaş açıları; _activity)
const BAGDAS := ["sit_ground", "write", "read_ground"]
const BAGDAS_L := Vector3(-0.310813, -2.38778, 1.465995)
const BAGDAS_R := Vector3(-0.310813, 2.38778, -1.465995)
const BAGDAS_DIZ := 2.629
## 0.99.144 inceleme13 (28o Fatih atta konuşurken, iki ajan 4/4): binici konuşma jestine geçip dizgini bırakıyordu (kol
## omuz hizasında öne dümdüz, el açık; dizgin avucun altından geçiyordu). Eyerde eller dizginde kalır
const NEFES := {"nefesli": [Vector3(0.03, 1.44, 0.27), Vector3(-0.03, 1.33, 0.38)], "kamera": [Vector3(0.095, 1.55, 0.24), Vector3(-0.095, 1.55, 0.24)]}
const HOLD_WHILE_TALKING := ["hold_paper", "nefesli", "kamera", "push", "hands_behind", "doze", "sit_astride", "ride", "halay", "halay_lead"]

## İki elin arasında taşınan sini (Person "between_hands"): kollar konuşma ya da tepki için inerse sini karnın içine giriyor (17e Radu)
func _yuk_elde() -> bool:
	var c = owner.get("_carried") if owner != null else null
	return c is Node3D and is_instance_valid(c) and (c as Node3D).has_meta("between_hands")



## ASCI 44: gündelik duruş (HALK_POZ). Canlıda anlatan el söze göre oynar, dinleyenin başı arada sallanır, göğe bakan salınır;
## kalabalıkta (Crowd._pose) son kare pişer.
## ÇEŞİT: aynı duruştaki komşular tıpatıp ve aynı anda kıpırdıyordu. Kişinin yerinden: yarısı aynalı (eli dolu olan değil), eğimi ve hızı
## az farklı, sohbette dinlenen eli yanında ya da kuşağında (eskiden boşa öne uzanıyordu); göğü gösteren kol arada iner.
## GDERI_CESIT=0: eskisi
var halk_ayna := false
var _halk_c := -1
static var _halk0 := OS.get_environment("GDERI_CESIT") == "0"

## Sohbet ya da göğe bakma duruşundan başka duruşa geçince gövdenin ve bacağın eğimi geri alınır (kollar kavuşuk, eller arkada, kâğıt,
## alkış gibi duruşlar gövdeyi yazmaz: 6° geri ve dizi kırık kalıyorlardı)
var _halk_iz := 0.0

func _halk_birak(k: float, delta: float) -> void:
	_halk_iz -= delta
	body.rotation.x = lerpf(body.rotation.x, 0.0, k)
	body.rotation.z = lerpf(body.rotation.z, 0.0, k)
	if activity in SEATED:
		return
	if leg_l:
		leg_l.rotation = leg_l.rotation.lerp(Vector3.ZERO, k)
	if leg_r:
		leg_r.rotation = leg_r.rotation.lerp(Vector3.ZERO, k)
	_knee(knee_l, 0.0, k)
	_knee(knee_r, 0.0, k)


func _halk_poz(p: Array, k: float) -> void:
	var g: Vector3 = p[0]
	var b: Vector3 = p[1]
	var kl: Vector3 = p[2]
	var kr: Vector3 = p[3]
	var d: Vector2 = p[4]
	var bx: Vector2 = p[5]
	var dz: Vector2 = p[6]
	var _t := self._t
	if not _halk0:
		if _halk_c < 0:
			var yr: Vector3 = body.global_position if body.is_inside_tree() else Vector3.ZERO
			_halk_c = absi(hash(Vector2i(roundi(yr.x * 5.0), roundi(yr.z * 5.0))))
			halk_ayna = _halk_c % 2 == 1 and not _esyali(elbow_l) and not _esyali(elbow_r) and (arm_shield == null)
			if _dik_tutar(1) and not _el_dolu(0):
				halk_ayna = true      # sağında asa olan öbür eliyle anlatır
		_t *= 0.82 + 0.07 * float(_halk_c / 2 % 6)
		var gn := 0.8 + 0.09 * float(_halk_c / 12 % 5)
		g = Vector3(g.x * gn, g.y, g.z * gn)
		b = Vector3(b.x * gn, b.y * (2.0 - gn), b.z * gn)
		bx *= gn
		if activity == "sohbet_el":      # anlatmayan el: yanda ya da kuşağın önünde
			var yanda := _halk_c / 60 % 2 == 0
			kl = Vector3(-0.06, 0.0, -0.1) if yanda else Vector3(-0.28, 0.5, 0.0)
			d.x = -0.3 if yanda else -1.12
		elif activity == "goge_isaret":
			var in_ := smoothstep(0.1, 0.5, sin(_t * 0.55))      # başta gösterir (donuk kalabalık da), sonra kol iner, yine kalkar
			kr = kr.lerp(Vector3(-0.1, 0.0, 0.12), in_)
			d.y = lerpf(d.y, -0.3, in_)
		if halk_ayna:
			g = Vector3(g.x, -g.y, -g.z)
			b = Vector3(b.x, -b.y, -b.z)
			var es := kl
			kl = Vector3(kr.x, -kr.y, -kr.z)
			kr = Vector3(es.x, -es.y, -es.z)
			d = Vector2(d.y, d.x)
			bx = Vector2(bx.y, bx.x)
			dz = Vector2(dz.y, dz.x)
	var sal := sin(_t * 0.7) * 0.02
	var el := 0.0
	var ell := 0.0      # aynalı kişide anlatan kol soldur
	var dik_l := _dik_tutar(0)
	var dik_r := _dik_tutar(1)
	if dik_l:
		kl = Vector3(-0.05, 0.0, -0.12)
		d.x = -0.22
	if dik_r:
		kr = Vector3(-0.05, 0.0, 0.12)
		d.y = -0.22
	if activity in ["sohbet_el", "sohbet_iki_el"]:
		el = sin(_t * 2.3) * 0.14 + sin(_t * 3.7 + 1.0) * 0.08
	elif activity == "sohbet_gul":
		el = sin(_t * 9.0) * 0.03
	var bas := sin(_t * 1.9) * 0.05 * maxf(0.0, sin(_t * 0.6)) if activity.begins_with("sohbet") else 0.0
	body.rotation.x = lerpf(body.rotation.x, g.x + (el * 0.5 if activity == "sohbet_gul" else 0.0), k)
	body.rotation.z = lerpf(body.rotation.z, g.z + sal, k)
	if leg_l:
		leg_l.rotation = leg_l.rotation.lerp(Vector3(bx.x, 0, -0.07 - sal), k)
	if leg_r:
		leg_r.rotation = leg_r.rotation.lerp(Vector3(bx.y, 0, 0.07 - sal), k)
	_knee(knee_l, dz.x, k)
	_knee(knee_r, dz.y, k)
	var ob := -el * 0.8 if activity == "sohbet_iki_el" else 0.0      # öbür kol
	ell = ob
	if halk_ayna and not _halk0:
		ell = el
		el = ob
	if dik_l:
		ell = 0.0
	if dik_r:
		el = 0.0
	arm_l.rotation = arm_l.rotation.lerp(kl + Vector3(ell, 0, 0), k)
	arm_r.rotation = arm_r.rotation.lerp(kr + Vector3(el, 0, 0), k)
	_elbow(elbow_l, d.x - ell * (0.8 if halk_ayna else 1.25), k)
	_elbow(elbow_r, d.y - el * (1.25 if halk_ayna else 0.8), k)
	body.position.y = lerpf(body.position.y, sin(_t * 1.6) * 0.006, k)
	# Göğe bakan ve gülen: gövde ayaktan değil göğüsten az açılır, kalanını boyun alır (sahibi: "geriye yaslanık" olmasın)
	if activity.begins_with("goge") or activity == "sohbet_gul":
		gk.x = GOGUS_AC
	if head:
		head.rotation = head.rotation.lerp(b + Vector3(bas, sin(_t * 0.43) * 0.1, 0), k * 0.6)


## OTURUŞ 44 (sahibi 24 Aralık: "insanlar çok kötü", "dimdik duran asker olmasın, doğal olsun"): yerde oturan herkes iki kolunu
## sopa gibi yere uzatıp dimdik oturuyordu. Dört ayrı oturuş, kişinin yerine göre seçilir: eller dizde, eller kucakta kavuşuk ve öne
## eğik, bir el dizde öbürü kucakta, bir elin üstüne geriye yaslanmış. Baş arada yanındakine, ateşe, göğe döner. GDERI_OTUR44=0: eskisi
## [kol_l, kol_r, dirsek (l, r), gövde (öne x, yana z)]
static var OTUR44 := OS.get_environment("GDERI_OTUR44") != "0"
const OTUR_CESIT := [
	[Vector3(-0.44, 0.06, -0.3), Vector3(-0.47, -0.06, 0.3), Vector2(-0.44, -0.4), Vector2(0.07, 0.0)],
	[Vector3(-0.28, 0.44, -0.02), Vector3(-0.28, -0.44, 0.02), Vector2(-0.92, -0.98), Vector2(0.17, 0.0)],
	[Vector3(-0.26, 0.46, -0.02), Vector3(-0.5, -0.06, 0.32), Vector2(-0.98, -0.38), Vector2(0.1, 0.05)],
	[Vector3(-0.5, 0.05, -0.28), Vector3(0.5, 0.0, 0.3), Vector2(-0.42, -0.08), Vector2(-0.16, -0.05)],
]
## ÇEŞİT: taburede, bankta, iskemlede oturan iki elini avucu yukarı boşta tutuyordu (2'nin gemicisi). Ön kol uyluğun üstüne iner: eller
## dizde, kucakta kavuşuk, biri dizde öbürü kucakta. Elinde eşyası olan eski duruşunda kalır
const SIT_CESIT := [
	[Vector3(-0.2, 0.0, -0.15), Vector3(-0.17, 0.0, 0.17), Vector2(-0.98, -0.94), Vector2(0.04, 0.0)],
	[Vector3(-0.34, 0.42, -0.03), Vector3(-0.36, -0.42, 0.03), Vector2(-0.9, -0.96), Vector2(0.15, 0.0)],
	[Vector3(-0.2, 0.46, -0.03), Vector3(-0.18, -0.03, 0.18), Vector2(-1.06, -0.92), Vector2(0.07, 0.03)],
	[Vector3(-0.13, 0.4, -0.05), Vector3(-0.12, -0.44, 0.04), Vector2(-1.0, -1.06), Vector2(0.0, -0.02)],
]
var otur_cesit := -1      # -1: kişinin yerinden seçilir

## Oturanın susarkenki kolları: [sol, sağ] (üst kol öne, yana, dirsek)
func _otur_din() -> Array:
	var yer := activity == "sit_ground"
	if (yer and not OTUR44) or (not yer and (_holding[0] or _holding[1] or _esyali(elbow_l) or _esyali(elbow_r))):
		return [Vector3(-0.5, -0.22, -0.25), Vector3(-0.5, 0.22, -0.25)] if yer else [Vector3(-0.35, -0.15, -0.9), Vector3(-0.35, 0.15, -0.9)]
	_otur_cesit_sec()
	var o: Array = (OTUR_CESIT if yer else SIT_CESIT)[otur_cesit]
	return [Vector3(o[0].x, o[0].z, (o[2] as Vector2).x), Vector3(o[1].x, o[1].z, (o[2] as Vector2).y)]


func _otur_cesit_sec() -> void:
	if otur_cesit < 0:
		var y: Vector3 = body.global_position if body.is_inside_tree() else Vector3.ZERO
		otur_cesit = absi(int(floor(y.x * 3.7) * 31 + floor(y.z * 2.9) * 17)) % OTUR_CESIT.size()


func _otur_kol(k: float, delta: float, tablo: Array = OTUR_CESIT) -> void:
	_otur_cesit_sec()
	var o: Array = tablo[otur_cesit]
	var ev := float(otur_cesit) * 1.7
	var nef := sin(_t * 1.5 + ev) * 0.012
	body.rotation.x = lerpf(body.rotation.x, (o[3] as Vector2).x + nef, k)
	body.rotation.z = lerpf(body.rotation.z, (o[3] as Vector2).y + sin(_t * 0.31 + ev) * 0.02, k)
	arm_l.rotation = arm_l.rotation.lerp(o[0], k)
	arm_r.rotation = arm_r.rotation.lerp(o[1], k)
	_elbow(elbow_l, (o[2] as Vector2).x, k)
	_elbow(elbow_r, (o[2] as Vector2).y, k)
	if head:
		# Bakış birkaç saniyede bir yer değiştirir (sürekli sallanan baş değil)
		var d := floorf((_t + ev * 3.0) / 4.3)
		var a := sin(d * 12.9898 + ev * 7.1)
		var b := sin(d * 78.233 + ev * 3.3)
		var hed := Vector3(-(o[3] as Vector2).x * 0.7 + (0.2 if b > 0.2 else (-0.1 if b < -0.75 else 0.03)), a * 0.55, a * 0.06)
		head.rotation = head.rotation.lerp(hed, clampf(delta * 2.4, 0.0, 1.0))


var _uyku_z := false      # "doze" gövdeyi 56 cm geri aldı: iş bitince geri gelir (kişi bastığı yerin gerisinde kalıyordu)

func _activity(delta: float, talking: bool, k: float) -> bool:
	if activity == "ride":
		# Eyerde: bacaklar iki yana açık ve aşağıda, dizler hafif bükük; atın adımıyla gövde hafifçe sallanır
		body.position.y = lerpf(body.position.y, -0.3, k)
		body.rotation.x = lerpf(body.rotation.x, 0.05 + sin(_t * 5.0) * 0.02, k)
		if leg_l:
			leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.85, 0, -0.5), k)
		if leg_r:
			leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.85, 0, 0.5), k)
		_knee(knee_l, 1.1, k)
		_knee(knee_r, 1.1, k)
	var sitting := activity in SEATED
	if sitting:
		var drop := -0.22 if activity in ["sit", "row", "whittle", "doze", "write_desk", "sit_astride"] else -0.56
		body.position.y = lerpf(body.position.y, drop, k)
		# "doze": masaya kapanıp uyuklar (gövde öne yatık, nefesle hafif kalkıp iner). Gövdenin dönme noktası
		# ayaklardaydı: öne yatınca bütün gövde tabureden kayıp masanın içine giriyordu; kalça (0,69) çevresinde döner.
		var lean := 0.08 if activity in ["write", "read_ground", "write_desk", "sit_astride"] else (0.95 + sin(_t * 0.8) * 0.025 if activity == "doze" else 0.0)
		body.rotation.x = lerpf(body.rotation.x, lean, k)
		if activity == "doze":
			body.position.y = lerpf(body.position.y, drop + 0.69 * (1.0 - cos(lean)), k)
			body.position.z = lerpf(body.position.z, -0.69 * sin(lean), k)
			_uyku_z = true
		var bagdas := activity in BAGDAS
		if bagdas:
			# 0.99.139 BAĞDAŞ: uyluklar dışa-öne neredeyse yatay, baldırlar öbür uyluğun altına yatay girer (dizler dışta,
			# ayaklar karşı dizin altında). Eski poz uyluğu öne yatay, baldırı dik geri katlıyordu: diz üstü/çömelme; modelli
			# kişi ayaklarının üstünde, minderden havada çömelmiş görünüyordu (17e ders: şehzade ve Gürânî). Açılar
			# gövde uzayında uyluk (±0,75; -0,1; 0,66), baldır (∓0,92; -0,06; -0,22) yönünden çözüldü (YXZ).
			if leg_l:
				leg_l.quaternion = leg_l.quaternion.slerp(Quaternion.from_euler(BAGDAS_L), k)
			if leg_r:
				leg_r.quaternion = leg_r.quaternion.slerp(Quaternion.from_euler(BAGDAS_R), k)
		else:
			if leg_l:
				leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.45, 0, -0.6 if activity == "sit_astride" else (-0.18 if not activity in ["sit", "whittle", "doze", "write_desk"] else -0.1)), k)
			if leg_r:
				leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.45, 0, 0.6 if activity == "sit_astride" else (0.18 if not activity in ["sit", "whittle", "doze", "write_desk"] else 0.1)), k)
		# Taburede baldırlar aşağı sarkar; yerde bağdaş: dizler katlanır
		var kb := 1.45 if activity in ["sit", "row", "whittle", "doze", "write_desk", "sit_astride"] else (BAGDAS_DIZ if bagdas else 2.3)
		_knee(knee_l, kb, k)
		_knee(knee_r, kb, k)
	if (talking and not activity in HOLD_WHILE_TALKING and not (activity == "carry" and _yuk_elde())) or arm_l == null or arm_r == null:
		# Konuşurken oturuş sürer, kollar ve baş normal konuşma jestine döner (elindekini bırakamayanlar hariç)
		return false
	var t := _t
	# Hücum pozları (Crowd ile pişirilir; merdivendekiler canlı): run_a/run_b koşu adımının iki ucu, leap siperden
	# ya da hendek kenarından sıçrayış, climb_a/climb_b merdivende sırayla el ve ayak.
	if activity == "fall" and Yigilma.etkin:
		_savrulma(clampf(k * 2.5, 0.0, 1.0))
		return true
	if activity == "hamle":
		_hamle(k)
		return true
	if STATIC_POSES.has(activity):
		var sp: Array = STATIC_POSES[activity] if poz_ek.is_empty() else poz_ek
		body.rotation.x = lerpf(body.rotation.x, sp[0], k)
		body.rotation.z = lerpf(body.rotation.z, 0.0, k)
		if absf(body.rotation.y - yaw_ofs) > 5e-5:      # "hamle"den kalan dönüş (yaw_ofs: GDeri'nin payı korunur)
			body.rotation.y = _sonen_y(body.rotation.y, yaw_ofs)
		if leg_l:
			leg_l.rotation = leg_l.rotation.lerp(Vector3(sp[1], 0, -0.04), k)
		if leg_r:
			leg_r.rotation = leg_r.rotation.lerp(Vector3(sp[2], 0, 0.04), k)
		_knee(knee_l, sp[3], k)
		_knee(knee_r, sp[4], k)
		arm_l.rotation = arm_l.rotation.lerp(Vector3(sp[5], 0, -arm_rest_z - sp[9]), k)
		arm_r.rotation = arm_r.rotation.lerp(Vector3(sp[6], 0, arm_rest_z + sp[9]), k)
		_elbow(elbow_l, sp[7], k)
		_elbow(elbow_r, sp[8], k)
		if head:
			head.rotation = head.rotation.lerp(Vector3(-sp[0] * 0.6, 0, 0), k)
		# Çömelince kalça iner, ayaklar yerde kalır (bacaklar gövdeye bağlı: gövde az eğilir)
		body.position.y = lerpf(body.position.y, float(sp[10]) if sp.size() > 10 else (-0.46 if activity in ["crouch", "stretch_low"] else 0.0), k)
		if sp.size() > 11:      # kişiye özel duruş gövdeyi öne/geriye de taşır (39o: dizlerinin üstüne yığılmış adam)
			body.position.z = lerpf(body.position.z, float(sp[11]), k)
			_uyku_z = true      # duruş bitince gövde yerine döner
		_shield_arms(k)
		return true
	if HALK_POZ.has(activity):
		_halk_poz(HALK_POZ[activity], k)
		_halk_iz = 1.2
		return true
	if _halk_iz > 0.0:
		_halk_birak(k, delta)
	match activity:
		"halay", "halay_lead":
			# Halay (halay_bpm, varsayılan 104 vuruş/dk): omuz omuza, serçe parmaklar komşunun elinde (kollar yana ve omuz hizasında),
			# her vuruşta dizler kırılır, omuzlar titrer; iki adım sağa bir adım sola. Halaybaşı sağ elinde mendil sallar.
			var beat := _halay_vurus(delta) + halay_offset
			var dip := maxf(0.0, sin(beat * 2.0))
			body.position.y = lerpf(body.position.y, -0.04 * dip, k * 2.0)
			body.rotation.z = sin(beat * 4.0) * 0.05
			body.rotation.x = lerpf(body.rotation.x, 0.04, k)
			var step := sin(beat)
			if leg_l:
				leg_l.rotation = Vector3(maxf(0.0, step) * -0.35, 0, -0.12 - maxf(0.0, -step) * 0.15)
			if leg_r:
				leg_r.rotation = Vector3(maxf(0.0, -step) * -0.35, 0, 0.12 + maxf(0.0, step) * 0.15)
			_knee(knee_l, 0.15 + dip * 0.35 + maxf(0.0, step) * 0.4)
			_knee(knee_r, 0.15 + dip * 0.35 + maxf(0.0, -step) * 0.4)
			var sh := sin(beat * 4.0) * 0.06
			arm_l.rotation = Vector3(-0.35 + sh, 0, -1.15)
			_elbow(elbow_l, -0.7)
			arm_r.rotation = Vector3(-0.35 - sh, 0, 1.15)
			_elbow(elbow_r, -0.7)
			if activity == "halay_lead":
				# Mendil dıştaki boş elde: komşuya yakın kol kalkıyor, dış kol havada açık duruyordu
				arm_l.rotation = Vector3(-2.7, 0, -0.35 - sin(t * 9.0) * 0.35)
				_elbow(elbow_l, -0.25 + sin(t * 9.0) * 0.2)
			if talking:
				_hold_head(delta, true)      # halayın başında konuşan Hikmet oynamayı bırakmaz (13)
			elif head:
				head.rotation = head.rotation.lerp(Vector3(-0.05 + dip * 0.05, sin(beat * 0.5) * 0.2, 0), k)
		"clap":
			# Alkış: eller göğüs önünde, ritimle birleşir
			# (kollar iki yana açıktı, vuruşta daha da açılıyordu: avuçlar hiç birleşmiyordu)
			var c := absf(sin(_halay_vurus(delta) + halay_offset))
			var om := arm_r.position.y
			_el_uzan(arm_r, elbow_r, Vector3(ALKIS.x + c * ALKIS_AC, om - ALKIS.y, ALKIS.z), minf(1.0, k * 2.5))
			_el_uzan(arm_l, elbow_l, Vector3(-ALKIS.x - c * ALKIS_AC, om - ALKIS.y + 0.02, ALKIS.z + 0.01), minf(1.0, k * 2.5))
			body.position.y = lerpf(body.position.y, sin(t * 5.4) * 0.008, k)
		"row":
			if row_phase <= ROW_REST + 0.5:
				# Kürek başında dinlenir: eller dizlerde, gövde dik
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55, 0, 0.14), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55, 0, -0.14), k)
				_elbow(elbow_r, -0.75, k)
				_elbow(elbow_l, -0.75, k)
				body.rotation.x = lerpf(body.rotation.x, 0.06, k)
				if head:
					head.rotation = head.rotation.lerp(Vector3(-0.05, 0, 0), k)
				return true
			# Kürek: kollar önde yakalar, gövde geriye yaslanıp çeker (row_phase dışarıdan: kürekçiler birlikte)
			var ph := row_phase if row_phase >= 0.0 else fmod(t * 0.7, 1.0)
			var pull := sin(ph * PI) if ph < 0.5 else 0.0
			var ret := 1.0 - (ph - 0.5) * 2.0 if ph >= 0.5 else 1.0
			var reach := clampf(ret - pull, 0.0, 1.0)
			arm_r.rotation = Vector3(lerpf(-0.5, -1.35, reach), 0, 0.12)
			arm_l.rotation = Vector3(lerpf(-0.5, -1.35, reach), 0, -0.12)
			_elbow(elbow_r, lerpf(-1.5, -0.2, reach))
			_elbow(elbow_l, lerpf(-1.5, -0.2, reach))
			body.rotation.x = lerpf(-0.16, 0.26, reach)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.1, 0, 0), k)
		"fly":
			# Uçuş (Nihat'ın Kaldırma Formu Z-9): kollar öne uzanır, bacaklar bitişik ve hafif geride, baş yukarı
			# (gövdeyi yataya yakın eğen, bu kişiyi taşıyan düğümdür)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.85, 0, 0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.7 + sin(t * 1.3) * 0.08, 0, -0.18), k)
			_elbow(elbow_r, -0.1, k)
			_elbow(elbow_l, -0.25, k)
			if leg_l:
				leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.15 + sin(t * 2.0) * 0.05, k)
			if leg_r:
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.2 - sin(t * 2.0) * 0.05, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.75, 0, 0), k)
		"hover":
			# Z-9 uçuş platformunda ayakta: dizler hafif kırık, kollar dengede yana açık, bir el şapkayı tutar gibi
			# yukarıda; hafif salınım (taşıyan düğüm yön verir ve dönüşte yatar)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.35 + sin(t * 1.7) * 0.06, 0, 0.75), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.6, 0, -0.35), k)
			_elbow(elbow_r, -0.35, k)
			_elbow(elbow_l, -1.9, k)
			if leg_l:
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.12, k)
				leg_l.rotation.z = lerpf(leg_l.rotation.z, -0.05, k)       # bacaklar dışa (eskiden içe: çaprazlaşıyordu)
			if leg_r:
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.1, k)
				leg_r.rotation.z = lerpf(leg_r.rotation.z, 0.05, k)
			body.rotation.x = lerpf(body.rotation.x, 0.08, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.05, sin(t * 0.6) * 0.15, 0), k)
		"swim":
			# Suda kulaç: el öne uzanır, suya girer, bedenin yanından geriye çeker, dirsek kırık yandan sudan çıkar (iki kol
			# yarım tur arayla). Kollar iki yanda havada titriyordu. Sıçrama ve halka: yuzme.gd yuzucu (Person.set_activity)
			for q: Array in [[arm_r, elbow_r, 1.0, 0.0], [arm_l, elbow_l, -1.0, 0.5]]:
				var u := fposmod(t * 0.62 + float(q[3]), 1.0)
				var kx := 0.0
				var kz := 0.12
				var kd := -0.25
				if u < 0.58:
					var c := smoothstep(0.0, 1.0, u / 0.58)
					kx = lerpf(-1.95, 0.45, c)
					kd = -0.2 - 0.55 * sin(PI * c)
				else:
					var c := smoothstep(0.0, 1.0, (u - 0.58) / 0.42)
					kx = lerpf(0.45, -1.95, c)
					kz = 0.12 + 1.75 * sin(PI * c)      # el omuzdan yukarı kalkar: suyun üstünde görünür
					kd = -0.2 - 0.95 * sin(PI * c)
				(q[0] as Node3D).rotation = (q[0] as Node3D).rotation.lerp(Vector3(kx, 0, kz * float(q[2])), clampf(delta * 14.0, 0.0, 1.0))
				_elbow(q[1], kd, clampf(delta * 14.0, 0.0, 1.0))
			body.rotation.x = lerpf(body.rotation.x, 0.34, k)
			body.rotation.z = lerpf(body.rotation.z, 0.1 * sin(t * 0.62 * TAU), k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.42, sin(t * 0.62 * TAU) * 0.2, 0), k)
		"ride":
			# Dizgin: iki el önde, alçakta. inceleme14 (28o Fatih atta, iki ajan 4–6/10: "iki kol dirsekte kilitli, zombi
			# gibi öne uzanmış", "tavuk kanadı"): üst kol 43° öne, dirsek 57° → ön kol yukarı, eller göğüs hizasında ve omuz
			# genişliğinde açıktı. Binicide üst kol gövdenin yanında hafif önde, dirsek ~80° bükük, eller eğerin önünde
			# bel hizasında; ön kollar içe döner (GDeri BINIS_BURULMA), eller birbirine yaklaşır
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.32, 0, 0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.32, 0, -0.12), k)
			_elbow(elbow_r, -1.3, k)
			_elbow(elbow_l, -1.3, k)
			if head and talking:
				# W17B: konuşan atlı başını sallar (_hold_head'in konuşma başı); 28o'da Fatih konuşurken başı yalnız yavaşça
				# bakınıyordu (0,04 rad, 12 s'lik dönem)
				_konus_bas_yaz(delta)
			elif head:
				head.rotation = head.rotation.lerp(Vector3(sin(t * 0.5) * 0.04, sin(t * 0.3) * 0.25, 0), clampf(delta * 2.0, 0.0, 1.0))
		"sit", "sit_ground":
			# Eller dizlerde. 0.99.139: bağdaşta dizler dışta ve önde (sit_ground): kol aşağı-öne-dışa, dirsek hafif bükük;
			# taburede dizler önde (eski poz). Bağdaşta eski poz elleri dizlerin arasında boşlukta öne uzatıyordu (17e ders)
			var yer := activity == "sit_ground"
			if yer and OTUR44:
				_otur_kol(k, delta)
				return true
			if not yer and not _halk0 and not _holding[0] and not _holding[1] and not _esyali(elbow_l) and not _esyali(elbow_r):
				_otur_kol(k, delta, SIT_CESIT)
				return true
			var hk := -1 if yer else _hafif_kol()
			if hk != 1:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.5, 0, 0.22) if yer else Vector3(-0.35, 0, 0.15), k)
				_elbow(elbow_r, -0.25 if yer else -0.9, k)
			if hk != 0:
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.5, 0, -0.22) if yer else Vector3(-0.35, 0, -0.15), k)
				_elbow(elbow_l, -0.25 if yer else -0.9, k)
			if hk >= 0:
				var ep := _esya_diz(delta, false)
				var ek := arm_l if hk == 0 else arm_r
				ek.rotation = ek.rotation.lerp(Vector3(ep.x, 0.0, ep.y if hk == 1 else -ep.y), k)
				_elbow(elbow_l if hk == 0 else elbow_r, ep.z, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(sin(t * 0.5) * 0.05, sin(t * 0.37) * 0.3, 0), clampf(delta * 2.0, 0.0, 1.0))
		"doze":
			# Kollar masanın üstünde öne uzanık, baş ikisinin arasında yanağı üstünde (gövde 0,95 rad öne yatık: kolun
			# gövdeye göre -2,5 rad'ı dünyada masaya paralel)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-2.45, 0, 0.32), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.45, 0, -0.32), k)
			_elbow(elbow_r, -0.35, k)
			_elbow(elbow_l, -0.35, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.35, 0.0, 0.45), k)
		"nefesli", "kamera":
			# İki el yüzün önündeki eşyada (NEFES: elin kişinin yerelindeki yeri): zurna/klarnet çalar, makineyi gözüne tutar.
			# Yer kişiden okunur: set_meta("el_hedef", [sağ, sol])
			var nf: Array = owner.get_meta("el_hedef", NEFES[activity])
			var ofk := Vector3(0, sin(t * 5.2) * 0.004, 0) if activity == "nefesli" else Vector3.ZERO
			_el_uzan(arm_r, elbow_r, (nf[0] as Vector3) + ofk, k)
			_el_uzan(arm_l, elbow_l, (nf[1] as Vector3) - ofk, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.05, 0, sin(t * 0.9) * 0.02) if activity == "nefesli" else Vector3(0.02, 0, 0), k)
		"hold_paper":
			# Gazeteyi iki eliyle yüzünün önünde tutar (Kayıp Eşya'nın Sabri'si); konuşurken göğsüne indirir, üstünden bakar
			# (gazete Bureau'da bu iki yüksekliğe göre iner/kalkar)
			if talking:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55, -0.3, 0.05), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55, 0.3, -0.05), k)
				_elbow(elbow_r, -1.05, k)
				_elbow(elbow_l, -1.05, k)
			else:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.85, -0.25, 0.05), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.85, 0.25, -0.05), k)
				_elbow(elbow_r, -1.35, k)
				_elbow(elbow_l, -1.35, k)
				if head:
					head.rotation = head.rotation.lerp(Vector3(0.12, sin(t * 0.3) * 0.05, 0), k)
		"sit_astride":
			# Sandalyeye ters, ata biner gibi oturur (Nasreddin Hoca): bacaklar sırtlığın iki yanında, kollar sırtlığın
			# üstünde kavuşuk; konuşurken de bu duruş korunur (kol sallarsa sırtlığa girer)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.95, -0.45, -0.1), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0.45, 0.1), k)
			_elbow(elbow_r, -0.75, k)
			_elbow(elbow_l, -0.75, k)
			return _hold_head(delta, talking)
		"hands_behind":
			# Eller arkada kavuşuk (ceza köşesi): kollar geriye ve içe, dirsekler hafif bükük
			arm_r.rotation = arm_r.rotation.lerp(Vector3(0.38, 0.5, -0.12), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(0.38, -0.5, 0.12), k)
			_elbow(elbow_r, -0.55, k)
			_elbow(elbow_l, -0.55, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return _hold_head(delta, talking)
		"arms_folded":
			# Kollar göğüste kavuşuk, kendinden emin duruş (Büro: Cengiz Han). Göğüs nefesle hafif kalkar.
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.4, -0.6, -0.3), k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.47, 0.6, 0.3), k)
			_elbow(elbow_r, -1.95, k)
			_elbow(elbow_l, -1.95, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return false if head == null else _idle_head(delta)
		"hand_in_coat":
			# Napolyon'un meşhur duruşu: sağ el yeleğin içinde göğüste, sol kol arkada. Kişinin sağı arm_l (kadro modelinde
			# yelekteki eli GDeri "koyun" tutar; arm_r'de kalan eski açı öbür eli yüzünün önünde açık havada tutuyordu)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.38, 0.5, 0.22), k)
			_elbow(elbow_l, -1.9, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(0.35, 0, 0.18), k)
			_elbow(elbow_r, -0.5, k)
			body.position.y = lerpf(body.position.y, sin(t * 1.6) * 0.008, k)
			return false if head == null else _idle_head(delta)
		"push":
			_push_arms(k)
			body.rotation.x = lerpf(body.rotation.x, 0.08, k)
			return false if head == null else _idle_head(delta)
		"write", "write_desk":
			if activity == "write_desk" and owner.has_meta("el_hedef"):
				# Daktilocu: iki el tuşların üstünde, sırayla vurur. Yer kişiden okunur: set_meta("el_hedef", [sağ, sol])
				# (sabit açıyla sol ön kol masanın tablasına giriyordu)
				var yh: Array = owner.get_meta("el_hedef")
				_el_uzan(arm_r, elbow_r, (yh[0] as Vector3) + Vector3(sin(t * 2.1) * 0.02, maxf(sin(t * 11.0), 0.0) * 0.014, 0), k)
				_el_uzan(arm_l, elbow_l, (yh[1] as Vector3) + Vector3(sin(t * 1.7 + 1.0) * 0.02, maxf(-sin(t * 11.0), 0.0) * 0.014, 0), k)
			else:
				arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.05 + sin(t * 11.0) * 0.04, 0, 0.12 + sin(t * 2.3) * 0.08), k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
				_elbow(elbow_r, -0.5 + sin(t * 11.0) * 0.08, k)
				_elbow(elbow_l, -0.6, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.38, sin(t * 0.4) * 0.08, 0), k)
		"stir":
			arm_r.rotation = Vector3(-0.8 + sin(t * 3.0) * 0.22, 0, 0.3 + cos(t * 3.0) * 0.22)
			_elbow(elbow_r, -0.7 + cos(t * 3.0) * 0.2, k)
			_elbow(elbow_l, -1.15, k)      # boş el karnın önünde (yana uzanıp havada açık duruyordu)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.3, 0.5, 0), k)
			body.rotation.x = lerpf(body.rotation.x, 0.14, k)
			body.position.y = lerpf(body.position.y, sin(t * 3.0) * 0.01, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.3, sin(t * 0.6) * 0.15, 0), k)
		"read_ground":
			# Bağdaş kurmuş okur: kitap kucakta (Person verir), iki el kenarlarında; arada sağ el sayfayı çevirir
			var flip := fmod(t * 0.18, 1.0)
			var reach := smoothstep(0.88, 0.94, flip) * (1.0 - smoothstep(0.96, 1.0, flip))
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.62, 0, -0.08), k)
			_elbow(elbow_l, -0.75, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.62 - reach * 0.25, 0, 0.08 - reach * 0.3), k)
			_elbow(elbow_r, -0.75 - reach * 0.2, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.42, sin(t * 0.25) * 0.06, 0), k)
		"whittle":
			# Yontma: sol el sopayı dizlerin üstünde öne eğik tutar; sağ el bıçağı sopa boyunca kendinden dışarı çeker
			# (yavaş itiş, hızlı geri dönüş), baş işe eğik, arada sopayı çevirip bakar
			var ph := fmod(t * 0.9, 1.0)
			var push := smoothstep(0.0, 0.7, ph) if ph < 0.7 else 1.0 - (ph - 0.7) / 0.3
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0, -0.02 + sin(t * 0.35) * 0.04), k)
			_elbow(elbow_l, -1.15, k)
			arm_r.rotation = Vector3(lerpf(-0.75, -1.05, push), 0, lerpf(0.05, -0.12, push))
			_elbow(elbow_r, lerpf(-1.45, -0.95, push))
			body.rotation.x = lerpf(body.rotation.x, 0.16, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.45, -0.12 + sin(t * 0.3) * 0.08, 0), k)
		"chop", "hammer" when is_dinlen or is_dondu:
			_vurus_dinlen(k)
		"chop" when _vurus_var():
			_vurus(k, 0.95, 1.0)
		"hammer" when _vurus_var():
			_vurus(k, 0.85, 1.0)
		"chop":
			arm_r.rotation = Vector3(-0.7 - absf(sin(t * 8.0)) * 0.25, 0, 0.2)
			_elbow(elbow_r, -0.6 - absf(sin(t * 8.0)) * 0.5)
			body.rotation.x = lerpf(body.rotation.x, 0.1, k)
			if FXE_ISKOL:
				_is_bos_kol(0.1, absf(sin(t * 8.0)), k)
			else:
				_elbow(elbow_l, -0.9, k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.85, 0, -0.1), k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, sin(t * 0.5) * 0.1, 0), k)
		"hammer":
			var ph := fmod(t * 1.4, 1.0)
			var swing := -2.5 + pow(ph, 3.0) * 1.9 if ph < 0.85 else -0.6 - (ph - 0.85) / 0.15 * 1.9
			var kalk := 0.0
			if FXE_ISKOL:
				# W20 FX-E (#53): tokmak baş hizasına kalkar (omuz en çok ISKOL_KALK); -2,5 rad'da (143°) üst kol başın üstünde
				# arkaya, el başın arkasında, modelin omzu deri bükümüyle kesik görünüyordu (20 hamal-1 on34/yan #1-#7). Evre de
				# gerçek vuruş sırasında: yavaş kaldırış (0-0,55), tepede kısa duruş, hızlanan iniş (0,65-0,8), vuruşta kısa
				# sekme. Eskisinde kol yavaş iniyor, ph 0,85'te tek karede 0,73 rad sıçrıyor, 0,1 sn'de geri kalkıyordu
				if ph < 0.55:
					kalk = smoothstep(0.0, 0.55, ph)
				elif ph < 0.65:
					kalk = 1.0
				elif ph < 0.8:
					kalk = 1.0 - pow((ph - 0.65) / 0.15, 2.0)
				else:
					kalk = 0.05 * sin((ph - 0.8) / 0.2 * PI)
				swing = lerpf(-0.6, -ISKOL_KALK, kalk)
				arm_r.rotation = Vector3(swing, 0, 0.15)
				_elbow(elbow_r, -0.2 - 1.15 * kalk)
			else:
				arm_r.rotation = Vector3(swing, 0, 0.15)
				# Çekiç kalkarken dirsek bükülür, inerken kol açılır
				_elbow(elbow_r, -1.3 * (1.0 - clampf((swing + 2.5) / 1.9, 0.0, 1.0)) - 0.2)
			body.rotation.x = lerpf(body.rotation.x, 0.18, k)
			if FXE_ISKOL:
				_gk_vurus(kalk, 0.85)
				_is_bos_kol(0.18, kalk, k)
			else:
				_elbow(elbow_l, -0.7, k)
				arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.8, 0, -0.25), k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, 0, 0), k)
		"paint":
			arm_r.rotation = Vector3(-1.2 + sin(t * 2.2) * 0.2, 0, 0.3 + sin(t * 1.3) * 0.15)
			_elbow(elbow_r, -0.5 + sin(t * 2.2) * 0.3, k)
			_elbow(elbow_l, -1.2, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.5, 0, -0.35), k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(-0.05, sin(t * 0.5) * 0.1, sin(t * 0.8) * 0.1), k)
		"dig":
			# Bel/kürekle kazar (Items "shovel"; sol el sapta: Items._tool_loop): bastırır, kaldırır, yana savurur.
			# Faz kişiden kişiye _t ile değişir (yan yana kazanlar aynı anda inmez).
			var ph := fmod(t * 0.45, 1.0)
			var push := smoothstep(0.0, 0.3, ph) * (1.0 - smoothstep(0.42, 0.62, ph))
			var toss := smoothstep(0.66, 0.8, ph) * (1.0 - smoothstep(0.86, 1.0, ph))
			# Gövde kürekten ağır: bastırırken yavaş eğilir, toprağı kaldırırken yavaş doğrulur (0,4 sn'de 10 derece, baş saniyede 2 m gidiyordu)
			var agir := smoothstep(0.0, 0.36, ph) * (1.0 - smoothstep(0.44, 0.92, ph))
			body.rotation.x = lerpf(body.rotation.x, 0.2 + agir * 0.13 - toss * 0.04, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55 - toss * 0.55 + push * 0.2, 0, 0.16 + toss * 0.12), k)
			_elbow(elbow_r, -0.95 + push * 0.45, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.9, 0, -0.1), k)
			_elbow(elbow_l, -0.4, k)
			_knee(knee_l, 0.12 + push * 0.3, k)
			_knee(knee_r, 0.05 + push * 0.12, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.4 - toss * 0.2, toss * 0.25, 0), k)
		"sweep":
			# Süpürür (Items "broom"; sol el sapta): kollar önde aşağıda, süpürge yerde iki yana gider gelir
			var sw := sin(t * 2.6)
			body.rotation.x = lerpf(body.rotation.x, 0.2, k)
			arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.55 + sw * 0.08, 0, 0.12 + sw * 0.28), k * 2.0)
			_elbow(elbow_r, -0.75, k)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.8, 0, -0.1), k)
			_elbow(elbow_l, -0.35, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.35, sw * 0.12, 0), k)
		"saw":
			# Testere (Items "saw"): sağ kol ileri-geri iter çeker, sol el kütüğün üstüne dayalı, gövde işe eğik
			var sp := sin(t * 4.2)
			body.rotation.x = lerpf(body.rotation.x, 0.3, k)
			arm_r.rotation = Vector3(-0.85 - sp * 0.25, 0, 0.1)
			_elbow(elbow_r, -0.75 + sp * 0.55)
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.95, 0, -0.25), k)
			_elbow(elbow_l, -0.55, k)
			if head:
				head.rotation = head.rotation.lerp(Vector3(0.4, 0, 0), k)
		"carry":
			_carry_arms(k)
			if yuk_egim > 0.0:
				body.rotation.x = lerpf(body.rotation.x, -yuk_egim * 0.7, k)
			# Yük taşıyan da nefes alır, ağırlığını yükün altında hafifçe değiştirir (yoksa bütünüyle donuk duruyordu)
			if speed < 0.2:
				var br := sin(_t * 1.7)
				body.position.y = lerpf(body.position.y, br * 0.012, k)
				body.rotation.z = lerpf(body.rotation.z, sin(_t * 0.5) * 0.03, k)
			return false if head == null else _hold_head(delta, talking)
		_:
			return false
	return true


## Boşta kıpırdanma (kalabalık donuk durmasın): 6-16 sn'de bir, 1,2-2,4 sn süren küçük bir hareket. Kol hedeflerine
## eklenen farklar döner: [sağ kol x, sağ kol z, sol kol x, sol kol z, sağ dirsek, sol dirsek]. Konuşurken, sahne bir
## iş verdiyse (activity), kilitliyken (emote) ya da yürürken olmaz.
var _fid_t := -1.0
var _fid_left := 0.0
var _fid_kind := -1
var _fid_top := 0.0            # W19 K1: süren kıpırdanmanın toplam süresi (zarf)
## W19 K1 (adım 1): GDeri yazar: model Tripo katmanında (w2 = 0), bebeğin kolu görünmüyor. O sürede kıpırdanma yok: katman
## 1'de bebekte gizli süren "başını kaşır" (kol -2,55) konuşma, tepki ya da eşya girişinde açığa çıkıyordu (buro_riza satır
## başı el 1/15 sn'de 28 cm göğse; st/deneme 4,27 m/s, w18 C5). Görünür katman 1'de Tripo idle zaten kıpırdıyor. Katman
## 1'e dönerken (kollar dinlenmeyi beklerken) de true: kıpırdanma kol beklemesini kesmesin
var katman1 := false
## W19 K1 (adım 15; sahibi: "el kol hareketleri bozuk", Büro figüranı eşyayı başına sokuyordu): kapatma GDERI_KIPIR0=1
static var _KIPIR := not OS.has_environment("GDERI_KIPIR0")
## Kıpırdanma zarfı: giriş ve çıkış bu kadar sn smoothstep. Basamak tür ve tek aşamalı lerp elin hızını ilk karede tepeye
## çıkarıyordu (Büro: Evliya, Sokrates, Kolomb, Diyojen 4,4-4,8 m/s; el 2 karede ~90 cm başa, w18 d r1/r2)
const FID_ZARF := 0.7
## Boşta kollar dinlenme hedefine bu hızla (1/sn) yaklaşır: eski k × 0,35 = delta × 2,8 (60 fps'te aynı)
const KIPIR_KF := 2.8
## Kişiye özgü boşta salınımı: herkes aynı sin(_t × 1,8) × 0,05'le, sağ ve sol ayna (yürür gibi zıt) sallanıyordu (w18 A7).
## Frekans (rad/sn) ve genlik (rad) aralığı; sol kolun frekans ve genlik oranı (ayna değil, kendi evresiyle). Ortalama
## genlik eskisi kadar (sağ 0,0475, sol 0,038 rad): "kaskatı" şikâyeti geri gelmesin
const SW_F := Vector2(1.3, 2.2)
const SW_A := Vector2(0.035, 0.06)
const SW_SOL_F := 0.9
const SW_SOL_A := 0.8
var _sw_f := 0.0
var _sw_a := 0.05
var _sw_p := 0.0
## Boşta dalının dinlenmeye dönüş ara hedefi (iki aşamalı) ve dalın son çalıştığı _t
var _bos_kol := Vector4.ZERO
var _bos_el := Vector2.ZERO
var _bos_son := -1e9
const FIDGETS := [
	[-2.55, 0.12, 0.0, 0.0, -2.1, 0.0],    # başını kaşır (sağ kol yukarı, önkol başa katlanır)
	[-0.75, -0.25, -0.75, 0.25, -1.3, -1.3], # ellerini ovuşturur (önde buluşur)
	[0.0, 0.0, -0.45, 0.1, 0.0, -0.7],     # sol el kuşağı düzeltir
	[0.4, -0.12, 0.4, 0.12, 0.0, 0.0],     # kollar arkada (dinlenir)
	[-0.2, 0.22, -0.2, -0.22, -0.3, -0.3], # omuz silkeler, gerinir
]


func _fidget(delta: float) -> Array:
	var none := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if lock > 0 or emote_hazir > 0 or activity != "" or speed > 0.2 or katman1:
		_fid_left = 0.0
		return none
	if _fid_t < 0.0:
		_fid_t = randf_range(3.0, 14.0)
	if _fid_left > 0.0:
		_fid_left -= delta
		if _KIPIR:
			# Dışarıdan zorlanan kıpırdanma (overlap_check/idle_gallery yalnız _fid_kind ve _fid_left = 99 yazar, _fid_top'u
			# değil): zarf yok, poz tam (k1v3 engeli: zarf 0 çıkıp denetim boşta pozunu ölçüyordu)
			var env := 1.0
			if _fid_top >= _fid_left:
				env = smoothstep(0.0, 1.0, minf((_fid_top - _fid_left) / FID_ZARF, _fid_left / FID_ZARF))
			var f: Array = FIDGETS[_fid_kind]
			return [f[0] * env, f[1] * env, f[2] * env, f[3] * env, f[4] * env, f[5] * env]
		return FIDGETS[_fid_kind]
	_fid_t -= delta
	if _fid_t <= 0.0:
		_fid_t = randf_range(6.0, 16.0)
		_fid_kind = randi() % FIDGETS.size()
		# Elinde uzun eşya (mızrak, kılıç, kalkan, kazma) olan başını kaşımaz, elleri arkaya/önde ovuşturmaz: eşya
		# başa, eteğe ve gövdeye girerdi; yalnız omuz silkme (4) kalır
		if owner != null and owner.has_meta("armed"):
			_fid_kind = FIDGETS.size() - 1
		elif _KIPIR:
			_fid_kind = _fid_sec(_fid_kind)
		_fid_left = randf_range(1.2, 2.4)
		_fid_top = _fid_left
	return none


## W19 K1 (adım 15): eşyalı kol kıpırdanmada kullanılmaz (figüran eşyası _holding: Diyojen'in feneri, Galileo'nun dürbünü,
## Sokrates'in asası). Yalnız "armed" metasına bakılıyordu: sağ elinde fener olan Diyojen başını kaşırken fener başın içine
## giriyordu (w18 dv f0 #27-#48). Bebeğin sağ eli (_holding[1]) doluysa yalnız sol kol (2 kuşak) ya da omuz (4), sol eli ya
## da iki eli doluysa omuz. "Başını kaşır" (0) seçilmez: bebeğin kol açısı modelde eli başa götürmüyor. HEAD'de (-2,55) el
## omuz arkasına katlanıp iki kez sıçrıyordu; plandaki -2,2 (dirsek -2,1, 1,6 sn) ile el omuzdan 0,13-0,25 m aşağıda, 0,11-0,19 m
## önde, avuç açık ~1,5 sn "el uzatma" pozu (el-baş en az 0,41-0,43 m; w19 k1v1 st/m_p_kipir_*). Poz taraması (x -2,0..-2,8,
## z -1,3..+0,5, dirsek -0,9..-2,3; w19 k1 st/kasi1-4) hiçbir değerde eli başa değdirmedi (el-baş >= 0,30 m): üst kol
## burulması ya da baş kemiğine IK gerekir. Seçim türden ve Rig zamanından (rastgele sayı çekilmez: sahnelerin rastgele
## dizisi değişmesin)
func _fid_sec(kind: int) -> int:
	var r: bool = _holding[1]
	var l: bool = _holding[0]
	var izin: Array = [1, 2, 3, 4]
	if l:
		izin = [4]
	elif r:
		izin = [2, 4]
	return kind if kind in izin else int(izin[int(absf(_t) * 7.0) % izin.size()])


## W19 K1 (adım 15): kişiye özgü salınım değerleri (kişinin rastgele başlangıç evresi _t'den: rastgele dizisi değişmez)
func _salinim_kur() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(_t)
	_sw_f = r.randf_range(SW_F.x, SW_F.y)
	_sw_a = r.randf_range(SW_A.x, SW_A.y)
	_sw_p = r.randf_range(0.8, 2.4)


## Oyuncu yakındaysa (4,5 m) ve önündeyse başını ona çevirir (insan gibi: yanından geçene bakar). Baş yerel dönüşü
## döner; değilse Vector3.INF.
static var _player_ref: Node3D
var _glance_t := 0.0
var _glance_on := false


## Tuhaflık görenin (stare_t: StreetEye) başı işi ne olursa olsun döner: oturan, sohbet eden, elleri arkada, yük taşıyan kişide
## bakma isteği hiç okunmuyor ve silinmiyordu (iş bitince, olay geçmişken bakıyordu)
var _bakti := false            # bu karede _player_glance bakış isteğini işledi
var _bakis := Vector3.ZERO
var _bakis_t := -9.0

func _bakan_bas(delta: float, mesgul: bool) -> void:
	var b := _player_glance()
	if not _bakti:
		stare_t -= delta
		return
	if mesgul or b == Vector3.INF or activity in ["nefesli", "kamera"]:
		return
	if _t - _bakis_t > delta * 2.5:
		_bakis = head.rotation
	_bakis_t = _t
	_bakis = _bakis.lerp(b, 1.0 - exp(-5.0 * delta))
	head.rotation = _bakis


func _player_glance() -> Vector3:
	if head == null or owner == null or not owner.is_inside_tree():
		return Vector3.INF
	if activity in ["sleep", "lie", "doze", "swim"]:
		return Vector3.INF      # uyuyan oyuncuya bakmaz
	if bak_yer != Vector3.INF:
		if stare_t <= 0.0:
			bak_yer = Vector3.INF
		else:
			stare_t -= _dt
			_bakti = true
			var by := owner.global_transform.basis.inverse() * (bak_yer - head.global_position)
			var bd := Vector2(by.x, by.z).length()
			return Vector3(clampf(-atan2(by.y, bd), -0.35, 0.4), clampf(atan2(by.x, by.z), -1.05, 1.05), 0.0) if bd > 0.2 else Vector3.INF
	if _player_ref == null or not is_instance_valid(_player_ref) or not _player_ref.is_inside_tree():
		_player_ref = owner.get_tree().get_first_node_in_group("player") as Node3D
		if _player_ref == null:
			return Vector3.INF
	var cam = _player_ref.get("camera")
	var eye: Vector3 = (cam as Node3D).global_position if cam is Node3D else _player_ref.global_position + Vector3(0, 1.6, 0)
	var d := owner.global_transform.basis.inverse() * (eye - head.global_position)
	var flat := Vector2(d.x, d.z).length()
	# Sokak gözü (StreetEye): tuhaflık gören 30 m'ye kadar, omzunun üstünden de dönüp bakar
	if stare_t > 0.0:
		stare_t -= _dt
		_bakti = true
		if flat > 0.4 and flat < 30.0:
			return Vector3(clampf(-atan2(d.y, flat), -0.35, 0.3), clampf(atan2(d.x, d.z), -1.3, 1.3), 0.0)
	# Bakış ara sıra kesilir (hep dik dik bakmasın): yakınken 3-6 sn bakar, 1-3 sn bırakır
	_glance_t -= _dt
	if _glance_t <= 0.0:
		_glance_on = not _glance_on
		_glance_t = randf_range(3.0, 6.0) if _glance_on else randf_range(1.0, 3.0)
	if flat > 4.5 or flat < 0.4 or not _glance_on:
		return Vector3.INF
	var yaw := atan2(d.x, d.z)
	if absf(yaw) > 1.7:
		return Vector3.INF               # arkasında: dönüp bakmaz
	var pitch := -atan2(d.y, flat)
	return Vector3(clampf(pitch, -0.35, 0.3), clampf(yaw, -0.9, 0.9), 0.0)


## Kolları bir duruşta tutulan etkinlikler (eller arkada, sandalyeye ters): konuşurken de kollar yerinde kalır, yalnız
## baş konuşur. false dönerse genel kod konuşma jestini kollara uygulayıp duruşu bozuyordu (Hitler'in kolları duvara).
func _hold_head(delta: float, talking: bool) -> bool:
	if head == null:
		return true
	if not talking:
		return _idle_head(delta)
	_konus_bas_yaz(delta)
	return true


func _idle_head(delta: float) -> bool:
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = randf_range(2.0, 5.0)
		_look_yaw = randf_range(-0.45, 0.45) if randf() < 0.6 else 0.0
	head.rotation = head.rotation.lerp(Vector3(0, _look_yaw, 0), clampf(delta * 4.0, 0.0, 1.0))
	return true


## Tepki animasyonları: "surprise", "laugh", "shrug", "wave", "nod", "facepalm", "cheer", "point" (işaret),
## "arms_cross" (kol kavuşturma), "swing" (değnek savurma) ve ötekiler (aşağıda).
## Yalnız gövdeyi/başı oynatan tepkiler (kollar serbest; GDeri boşta kol sarkıklığını bunlarda da uygular)
const GOVDE_EMOTE := ["bow", "lean", "nod"]
var emote_govde := 0          # süren gövde tepkisi sayısı (lock'un bu kadarı kolları tutmaz)


## W19: kilitli tepki ya da el ele vermeden önce katman 1'deki kişinin bebek kolları dinlenme pozuna (kıpırdanma biter)
func kol_dinlen() -> void:
	var sw := sin(_t * 1.8) * 0.05
	# Tek çağrıdır, kilitte sürmez: _set_xz'nin zamanla sönen dikey payı kolda kalırdı
	arm_r.rotation = Vector3(sw, 0, arm_rest_z)
	arm_l.rotation = Vector3(-sw, 0, -arm_rest_z)
	_elbow(elbow_r, -0.14 - sw)
	_elbow(elbow_l, -0.14 + sw)
	_fid_left = 0.0


## W19M onarım (çürütücü mv1 küçük; bölüm 7 fes çıkarma): tepkinin tepe anı (şapka tepkisinde el başta). tepede
## işi o an yapar, kol ondan sonra iner. Önceden tepki bitince (el göğüsten dinlenmeye inmişken) baştaki şapka kendiliğinden
## değişiyordu. Tepki tepeye varmadan biterse iş sonunda yapılır. İş tepkinin sahibini silmemeli (tween onunla ölür, await
## dönmez: bölüm 4'te fes düğüm değiştirdiği için tepede yapılmaz). GDERI_SAPKATEPE0=1: eski sıra (tepki, sonra iş)
signal emote_tepe(kind: String)

func tepede(kind: String, is_: Callable) -> void:
	if OS.has_environment("GDERI_SAPKATEPE0"):
		await emote(kind)
		is_.call()
		return
	var yapildi := [false]
	var f := func(_k: String):
		if not yapildi[0]:
			yapildi[0] = true
			is_.call()
	emote_tepe.connect(f, CONNECT_ONE_SHOT)
	await emote(kind)
	if emote_tepe.is_connected(f):
		emote_tepe.disconnect(f)
	if not yapildi[0]:
		is_.call()

func emote(kind: String) -> void:
	if not owner.is_inside_tree() or arm_l == null or arm_r == null:
		return
	if EMOTE_YENI:
		await _emote_yeni(kind)
		return
	if kind == "kahkaha":
		kind = "laugh"      # güçlü gülme (W19 adım 12): klibi yoksa ya da eski yolda bebeğin gülmesi
	lock += 1
	var govde := kind in GOVDE_EMOTE
	if govde:
		emote_govde += 1
	var tw := owner.create_tween()
	_emote_tw(kind, tw)
	await tw.finished
	lock -= 1
	if govde:
		emote_govde -= 1


## G43 EĞİLME KALÇADAN: gövdenin dönme noktası ayaktaydı (zemin); selamda bütün kişi tahta gibi bilekten devriliyor, kalça 34 cm
## öne gidiyor, ayaklar kayıp zemine giriyordu (lab egil/duregil: toplam 4-94 cm). Gövde kalça çevresinde döner, kalça ağırlık
## için az geri gider (EGIL_GERI), bacaklar dik kalır. GDERI_EGIL0=1: eskisi
static var EGIL43 := not OS.has_environment("GDERI_EGIL0")
const EGIL_GERI := 1.25

## Yaylı duruşun (GDeri._eylem) gövdeye o an yazdığı geçici geride kalış (kişi uzayı, m). Gövdenin yerini oynatan sahne betiği
## "eski yer"i bununla saklarsa iş bitince gövde kalıcı olarak kökün gerisinde kalır (3 Hikmet: 23 cm)
var govde_ofs := Vector2.ZERO

func govde_gecikme() -> Vector3:
	return Vector3(govde_ofs.x, 0.0, govde_ofs.y) if EGIL43 else Vector3.ZERO


## Eğilen betiğin döneceği poz [yer, dönüş]: gövde yaylı gecikmesiz, bacaklar dik (yürürken durup eğilen kişinin bacağı adım
## ortasında saklanıyor, iş bitince oraya dönüyordu)
func dik_poz(n: Node3D) -> Array:
	if EGIL43:
		if n == body:
			var y := n.position - govde_gecikme()
			if ayak != null and ayak._has_w and is_equal_approx(n.position.y, ayak._w_by):
				y.y = ayak._fk_by      # ayak IK'sının geçici leğen inişi saklanmaz
			return [y, n.rotation]
		if n in [leg_l, leg_r, knee_l, knee_r]:
			return [n.position, Vector3.ZERO]
	return [n.position, n.rotation]


func _egil_poz(w: float, derin: float, b0: Array, giris: bool) -> void:
	var e := derin * w
	var h := leg_l.position.y
	var ge: Vector3 = (b0[1] as Vector3) * (1.0 - w) if giris else Vector3.ZERO
	body.rotation.x = e
	body.position = Vector3(ge.x, float(b0[0]) * (1.0 - w if giris else 0.0) + h * (1.0 - cos(e)), ge.z - h * sin(e) * EGIL_GERI)
	leg_l.rotation = (b0[2] as Vector3).lerp(Vector3(-e, 0, 0), w) if giris else Vector3(-e, 0, 0)
	leg_r.rotation = (b0[3] as Vector3).lerp(Vector3(-e, 0, 0), w) if giris else Vector3(-e, 0, 0)
	if knee_l != null and knee_r != null:
		knee_l.rotation.x = lerpf(float(b0[4]), 0.0, w) if giris else 0.0
		knee_r.rotation.x = lerpf(float(b0[5]), 0.0, w) if giris else 0.0


## Sahne betiğinin eğdirdiği kişi (10g Fatih'in baş selamı, 17o kova fırlatan er): kökü döndürmek ayakları da zemine sokuyordu,
## gövde kalçadan eğilir. derin < 0: geriye
func egil(derin: float, giris: float, cikis: float) -> void:
	if not EGIL43 or leg_l == null or leg_r == null or knee_l == null or knee_r == null:
		var tk := owner.create_tween()
		tk.tween_property(owner, "rotation:x", derin, giris)
		tk.tween_property(owner, "rotation:x", 0.0, cikis)
		await tk.finished
		return
	lock += 1
	emote_govde += 1
	var b0 := [body.position.y, govde_gecikme(), leg_l.rotation, leg_r.rotation, knee_l.rotation.x, knee_r.rotation.x]
	var tw := owner.create_tween()
	tw.tween_method(_egil_poz.bind(derin, b0, true), 0.0, 1.0, giris).set_trans(Tween.TRANS_SINE)
	tw.tween_method(_egil_poz.bind(derin, b0, false), 1.0, 0.0, cikis).set_trans(Tween.TRANS_SINE)
	await tw.finished
	lock -= 1
	emote_govde -= 1


## Tepkinin tween adımları (GDERI_EMOTE0 ile eski yol; yeni yolda yeniden kurulan tepkiler _emote_yeni_tw'de)
func _emote_tw(kind: String, tw: Tween) -> void:
	match kind:
		"surprise":
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-2.6, 0, 0.5), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-2.6, 0, -0.5), 0.15)
			_tw_elbows(tw, -0.45, 0.15)
			tw.tween_property(body, "rotation:x", -0.12, 0.15)
			if head:
				tw.tween_property(head, "rotation:x", -0.2, 0.15)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.03, 0.15)
			tw.set_parallel(false)
			tw.tween_interval(0.7)
		"laugh":
			# Göbeğini tutarak güler
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.35, 0, 0.3), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-0.35, 0, -0.3), 0.15)
			_tw_elbows(tw, -1.35, 0.15)
			tw.set_parallel(false)
			for i in 6:
				tw.tween_property(body, "rotation:x", 0.12, 0.09)
				tw.tween_property(body, "rotation:x", -0.04, 0.09)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.25, 0.3)
		"shrug":
			tw.set_parallel(true)
			# Klasik omuz silkme: kollar yanda, önkollar yukarı, avuçlar açık
			tw.tween_property(arm_r, "rotation", Vector3(-0.15, 0, 0.45), 0.2)
			tw.tween_property(arm_l, "rotation", Vector3(-0.15, 0, -0.45), 0.2)
			_tw_elbows(tw, -1.55, 0.2)
			tw.tween_property(body, "position:y", body.position.y + 0.03, 0.2)
			if head:
				tw.tween_property(head, "rotation:z", 0.2, 0.2)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.02, 0.2)
			tw.set_parallel(false)
			tw.tween_interval(0.6)
		"wave":
			# Kol kalkar, el dirsekten sallanır
			tw.tween_property(arm_r, "rotation", Vector3(-2.5, 0, 0.45), 0.2)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation", Vector3(-0.35, 0, 0), 0.2)
				for i in 3:
					tw.tween_property(elbow_r, "rotation:z", 0.55, 0.14)
					tw.tween_property(elbow_r, "rotation:z", -0.45, 0.14)
				tw.tween_property(elbow_r, "rotation:z", 0.0, 0.1)
			else:
				for i in 3:
					tw.tween_property(arm_r, "rotation:z", 0.7, 0.14)
					tw.tween_property(arm_r, "rotation:z", 0.1, 0.14)
		"cross_self":
			# Haç çıkarır (Ortodoks): el alına, göğsüne, sağ omzuna, sol omzuna
			for spec: Array in [[Vector3(-1.2, 0, -0.05), -2.3], [Vector3(-0.55, 0, -0.05), -1.8], [Vector3(-0.85, 0, 0.12), -2.1],
					[Vector3(-0.85, 0, -0.42), -2.1]]:
				tw.tween_property(arm_r, "rotation", spec[0], 0.22).set_trans(Tween.TRANS_SINE)
				if elbow_r:
					tw.parallel().tween_property(elbow_r, "rotation:x", spec[1], 0.22)
				tw.tween_interval(0.08)
			if head:
				tw.tween_property(head, "rotation:x", 0.25, 0.2)
				tw.tween_property(head, "rotation:x", 0.0, 0.3)
		"wink":
			# Göz kırpar, başka birine: baş yana döner ve eğilir, gözler bir an kısılır
			if head:
				tw.tween_property(head, "rotation", Vector3(0.0, 0.55, 0.18), 0.18)
				tw.tween_callback(func(): _eyes_shut = 0.22)
				tw.tween_interval(0.5)
				tw.tween_property(head, "rotation", Vector3.ZERO, 0.25)
			else:
				tw.tween_interval(0.5)
		"nod":
			if head:
				for i in 2:
					tw.tween_property(head, "rotation:x", 0.3, 0.14)
					tw.tween_property(head, "rotation:x", -0.05, 0.14)
			else:
				tw.tween_interval(0.5)
		"facepalm":
			# El gerçekten yüze gider: kol öne, dirsek tam bükük
			tw.tween_property(arm_r, "rotation", Vector3(-1.25, 0, -0.35) if elbow_r else Vector3(-2.2, 0, -0.6), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.1, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.3, 0.25)
			tw.tween_interval(0.8)
		"cheer":
			var y0 := owner.position.y
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-2.9, 0, 0.2), 0.15)
			tw.tween_property(arm_l, "rotation", Vector3(-2.9, 0, -0.2), 0.15)
			_tw_elbows(tw, -0.3, 0.15)
			if knee_l and knee_r:
				tw.tween_property(knee_l, "rotation:x", 0.6, 0.15)
				tw.tween_property(knee_r, "rotation:x", 0.6, 0.15)
			# Sevinçle sıçrar: havadayken denetçi onu "havada duran" saymasın
			owner.set_meta("airborne", true)
			owner.set_meta("sekme", true)      # yerden 5-25 cm: ayak kilidi (GDeri._bb_kilit) sürer
			tw.tween_property(owner, "position:y", y0 + 0.25, 0.15)
			tw.set_parallel(false)
			tw.tween_property(owner, "position:y", y0, 0.2)
			tw.tween_callback(func():
				if is_instance_valid(owner):
					owner.remove_meta("airborne")
					owner.remove_meta("sekme"))
			tw.tween_interval(0.3)
		"bow", "lean":
			# Saygıyla eğilme / öne eğilme (bir şeye bakmak için)
			var deep := 0.38 if kind == "bow" else 0.26
			if EGIL43:
				var b0 := [body.position.y, govde_gecikme(), leg_l.rotation, leg_r.rotation, knee_l.rotation.x, knee_r.rotation.x]
				tw.tween_method(_egil_poz.bind(deep, b0, true), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
				if head:
					tw.parallel().tween_property(head, "rotation:x", 0.2, 0.3)
				tw.tween_interval(0.7 if kind == "bow" else 1.2)
				tw.tween_method(_egil_poz.bind(deep, b0, false), 1.0, 0.0, 0.35).set_trans(Tween.TRANS_SINE)
				return
			tw.tween_property(body, "rotation:x", deep, 0.3).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.2, 0.3)
			tw.tween_interval(0.7 if kind == "bow" else 1.2)
			tw.tween_property(body, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		"sip", "eat", "sniff", "sip_su":
			# El ağza/buruna gider: yudum (bardak), yeme (bir tane), koklama (boş el)
			# "sip_su": 1453'te su, kil bardaktan. Elinde testi olan ondan içer (_hand_prop ikinci eşya açmaz)
			# Sağ eli dolu olan (7'nin mızraklı nöbetçileri) sol eliyle içer: bardak mızrağın üstüne biniyordu
			var sol := elbow_l != null and arm_l != null and kind != "sniff" and _held == null and _el_dolu(1) and not _el_dolu(0) \
					and not elbow_r.get_children().any(func(c: Node) -> bool: return c.has_meta("icilen"))
			var kol := arm_l if sol else arm_r
			var dirsek := elbow_l if sol else elbow_r
			var prop := _hand_prop({"sip": "cup", "sip_su": "su", "eat": "bite"}.get(kind, ""), sol)
			if kind == "sip_su":
				kind = "sip"
			tw.tween_property(kol, "rotation", Vector3(-1.15, 0, 0.3 if sol else -0.3), 0.25)
			if dirsek:
				tw.parallel().tween_property(dirsek, "rotation:x", -2.0, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.12 if kind == "sip" else 0.05, 0.25)
			if kind == "sip":
				tw.tween_callback(Audio.sfx_at.bind("tea_sip", body, -10.0))
			var reps := 2 if kind == "eat" else 1
			for i in reps:
				tw.tween_interval(0.35)
				if kind == "eat" and dirsek:
					tw.tween_property(dirsek, "rotation:x", -1.4, 0.15)
					tw.tween_property(dirsek, "rotation:x", -2.0, 0.15)
			tw.tween_interval(0.5 if kind != "eat" else 0.2)
			if prop:
				tw.tween_callback(_prop_kaldir.bind(prop))
		"stir_cup":
			# Bardaktaki çayı kaşıkla karıştırır, sonra bir yudum
			var cup := _hand_prop("cup")
			Audio.sfx_at("tea_stir", body, -8.0)   # kaşık bardakta döner, sonunda kenara iki kez vurur
			tw.tween_property(arm_r, "rotation", Vector3(-0.95, 0, -0.25), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.35, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.25, 0.25)
			for i in 4:
				tw.tween_property(arm_l, "rotation", Vector3(-0.9, 0, 0.2), 0.12)
				tw.tween_property(arm_l, "rotation", Vector3(-0.8, 0, 0.35), 0.12)
			tw.tween_property(arm_r, "rotation", Vector3(-1.15, 0, -0.3), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.0, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.12, 0.25)
			tw.tween_callback(Audio.sfx_at.bind("tea_sip", body, -10.0))
			tw.tween_interval(0.6)
			if cup:
				tw.tween_callback(_prop_kaldir.bind(cup))
		"offer", "offer2", "offer_cup":
			# Bir şey uzatır (kalem, form, mektup, çay bardağı) ya da iki eliyle tartar
			var prop2 := _hand_prop("paper" if kind == "offer" else "cup") if kind != "offer2" else null
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.35, 0, 0.05), 0.3)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.25, 0.3)
			if kind == "offer2":
				tw.tween_property(arm_l, "rotation", Vector3(-1.35, 0, -0.05), 0.3)
				if elbow_l:
					tw.tween_property(elbow_l, "rotation:x", -0.25, 0.3)
			tw.tween_property(body, "rotation:x", 0.08, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(1.1)
			if prop2:
				tw.tween_callback(_prop_kaldir.bind(prop2))
		"read":
			# Kâğıdı iki eliyle tutar, başını eğip okur; elinde zaten bir şey varsa (küp, mektup) ona bakar, kâğıt çıkmaz
			var paper: Node3D = _hand_prop("paper_oku" if JESTESYA else "paper") if _held == null else null
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.95, 0, -0.3), 0.3)
			tw.tween_property(arm_l, "rotation", Vector3(-0.95, 0, 0.3), 0.3)
			_tw_elbows(tw, -1.2, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", 0.32, 0.3)
			tw.set_parallel(false)
			if head:
				for i in 2:
					tw.tween_property(head, "rotation:y", 0.12, 0.45)
					tw.tween_property(head, "rotation:y", -0.12, 0.45)
				tw.tween_property(head, "rotation:y", 0.0, 0.2)
			if paper:
				tw.tween_callback(_prop_kaldir.bind(paper))
		"phone":
			# Telefonu eline alıp ekrana bakar (ekran yüzünü aydınlatır)
			var ph := _hand_prop("phone")
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.2, 0, -0.3), 0.3)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.95, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", 0.3, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(3.4)
			if ph:
				tw.tween_callback(_prop_kaldir.bind(ph))
		"write":
			# Önünde yazar/imzalar: el küçük daireler çizer
			var pen := _hand_prop("pen")
			tw.tween_property(arm_r, "rotation", Vector3(-0.85, 0, -0.25), 0.25)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.05, 0.25)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.35, 0.25)
			for i in 5:
				tw.tween_property(arm_r, "rotation:z", -0.12, 0.1)
				tw.tween_property(arm_r, "rotation:z", -0.32, 0.1)
			if pen:
				tw.tween_callback(_prop_kaldir.bind(pen))
		"stamp":
			tw.tween_property(arm_r, "rotation", Vector3(-1.4, 0, -0.1), 0.2).set_ease(Tween.EASE_OUT)
			tw.tween_property(arm_r, "rotation:x", -0.6, 0.08)
			tw.tween_interval(0.25)
		"sigh":
			var y1 := body.position.y
			tw.tween_property(body, "position:y", y1 + 0.025, 0.4).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.15, 0.4)
			tw.tween_property(body, "position:y", y1 - 0.015, 0.6).set_trans(Tween.TRANS_SINE)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.3, 0.6)
			tw.tween_interval(0.4)
			tw.tween_property(body, "position:y", y1, 0.3)
		"tearful":
			# Başı düşer, eliyle gözünü siler
			if head:
				tw.tween_property(head, "rotation:x", 0.28, 0.3)
			tw.parallel().tween_property(arm_r, "rotation", Vector3(-1.3, 0, -0.4), 0.3)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -2.15, 0.3)
			for i in 2:
				tw.tween_property(arm_r, "rotation:z", -0.25, 0.18)
				tw.tween_property(arm_r, "rotation:z", -0.45, 0.18)
			tw.tween_interval(0.6)
		"hat":
			# Şapkasını çıkarıp göğsüne bastırır
			tw.tween_property(arm_r, "rotation", Vector3(-2.75, 0, 0.1), 0.3)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.7, 0.3)
			tw.tween_callback(func(): emote_tepe.emit("hat"))     # W19M: el baştayken şapka değişir (Person.emote_tepede)
			tw.tween_interval(0.25)
			tw.tween_property(arm_r, "rotation", Vector3(-0.9, 0, -0.35), 0.35)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -1.6, 0.35)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.2, 0.35)
			tw.tween_interval(1.0)
		"point":
			# İşaret eder: kol omuz hizasında öne uzanır, dirsek düz; bir an tutar, iner
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-1.5, 0, 0.12), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if elbow_r:
				tw.tween_property(elbow_r, "rotation:x", -0.08, 0.22)
			tw.tween_property(body, "rotation:x", 0.06, 0.22)
			tw.set_parallel(false)
			tw.tween_interval(1.1)
		"arms_cross":
			# Kollarını kavuşturur (somurtkan dinleyiş): iki önkol göğsün önünde üst üste
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", Vector3(-0.55, 0, -0.42), 0.3)
			tw.tween_property(arm_l, "rotation", Vector3(-0.62, 0, 0.42), 0.3)
			_tw_elbows(tw, -1.75, 0.3)
			if head:
				tw.tween_property(head, "rotation:x", -0.08, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(2.2)
		"swing":
			# Değnek kalkar ve iner: kol başın üstüne gider, bir an durur, hızla öne savrulur
			tw.tween_property(arm_r, "rotation", Vector3(-2.9, 0, 0.25), 0.28).set_trans(Tween.TRANS_SINE)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.9, 0.28)
			tw.parallel().tween_property(body, "rotation:x", -0.12, 0.28)
			tw.tween_interval(0.18)
			tw.tween_property(arm_r, "rotation", Vector3(-0.85, 0, 0.1), 0.12).set_ease(Tween.EASE_IN)
			if elbow_r:
				tw.parallel().tween_property(elbow_r, "rotation:x", -0.1, 0.12)
			tw.parallel().tween_property(body, "rotation:x", 0.22, 0.12)
			tw.tween_interval(0.5)
			tw.tween_property(body, "rotation:x", 0.0, 0.3)
		"whisper", "think":
			# Fısıltı: öne eğilip elini ağzına siper eder. Düşünme: eli çenede, baş yana
			var hand_z := 0.35 if kind == "whisper" else -0.3
			tw.set_parallel(true)
			if kind == "whisper":
				tw.tween_property(body, "rotation:x", 0.14, 0.3)
				tw.tween_property(arm_l, "rotation", Vector3(-1.25, 0, hand_z), 0.3)
				if elbow_l:
					tw.tween_property(elbow_l, "rotation:x", -2.0, 0.3)
			else:
				tw.tween_property(arm_r, "rotation", Vector3(-1.05, 0, hand_z), 0.3)
				if elbow_r:
					tw.tween_property(elbow_r, "rotation:x", -2.05, 0.3)
			if head:
				tw.tween_property(head, "rotation:z", 0.15, 0.3)
			tw.set_parallel(false)
			tw.tween_interval(1.2)
		_:
			tw.tween_interval(0.1)


## ---------------------------------------------------------------------------------------------------------------------
## W19M (plan adım 8; w18 inceleme D1/D3, C9): tepki kalkışı, tepe ve dönüşü. Eski tepki 0,15 sn DOĞRUSAL tween'le
## kalkıyor (kalkış tepesi 9-18 m/s; stüdyo a_e15), tepede tamamen donuyor (el hızı 0,01-0,04 m/s), bitişte kol son
## pozda bırakılıp kilit kalkınca GDeri'nin sarkıtması ve katman karışımı kolu TEK KAREDE ~1 m çakıyordu (13-18 m/s);
## aynı tepki her kişide kare kare aynıydı (tepe karesi farkı 0). Yeni yol: kişiye göre gecikme, hız ve açı payı;
## SINE kalkış; tepe bekleyişinde kol gerçekten iner ya da kıpırdar; bitişte kilit bırakılmadan önceki poza iki aşamalı
## dönüş. GDERI_EMOTE0=1 eski yol.
static var EMOTE_YENI := not OS.has_environment("GDERI_EMOTE0")
## W19M onarım (çürütücü mv1 küçük): kalkış en az EMOTE_KALK_EN sn (plan); kısa kalkışlı tepkilerde kişisel hız (EMOTE_HIZ
## en çok 1,15) buna göre kısılır: silkme 0,27 / 1,15 = 0,235, gülme 0,25 / 1,15 = 0,217 sn oluyordu. Uzun kalkışlar
## (≥ 0,33) 1,15'te de ≥ 0,287. Silkme ve gülmenin kalkışı küçük (omuz 0,15-0,35 rad): uzatınca kilit tabanın 1,3 katını aşıyordu
const EMOTE_KALK_EN := 0.28
## Ölçü günlüğü (tools/w19m/olc_faz.py okur): GDERI_EMOTEIZ=1 iken tween başı ve dönüş başı motor karesiyle yazılır
static var EMOTE_IZ := OS.has_environment("GDERI_EMOTEIZ")
const EMOTE_KALK_SILK := 0.27
const EMOTE_KALK_GUL := 0.25
const EMOTE_KISA := {"shrug": EMOTE_KALK_SILK, "laugh": EMOTE_KALK_GUL, "cheer": 0.3}
## Süren tepkinin adı ve sayacı (GDeri, adım 12: modelin Tripo tepki klibi; iç içe tepkide en son başlayan)
var emote_tur := ""
var emote_say := 0
## Dönüşsüz tepkiler: yalnız başı/gövdeyi oynatıp kendileri geri getirenler
const EMOTE_DONUS_YOK := ["bow", "lean", "nod", "wink", "sigh"]
## Başlangıç gecikmesi üst sınırı (sn): kalabalıkta (20o bütün ekip cheer) aynı anda verilen tepki aynı karede kalkmasın.
## 0,18'de tepe karesi modeller arasında ±1 kare kayıyordu (w18 d e1), 0,35 ile ≥ 2 kare (stüdyo e15)
const EMOTE_GEC := 0.35
## Aynı karede tepki verenler gecikme aralığında altın oranla sıralanır (0, 0,38, 0,76, 0,15 ... × EMOTE_GEC, ±0,03 pay):
## düz rastgele gecikmeyle üç kişiden ikisi tepkilerin üçte birinde aynı karede kalkıyordu (stüdyo p4_e15: surprise, cheer,
## think tepe karesi farkı 1)
const EMOTE_SIRA := 0.381966
static var _em_kare := -1
static var _em_sira := 0
## Kişiye göre hız çarpanı aralığı (0,62 yavaşlatma reddedildi: surprise kilidi 0,8'den 2,1 sn'ye çıkıyordu, w18 dv r_fix)
const EMOTE_HIZ := Vector2(0.85, 1.15)
## Kol açılarına kişiye göre pay (rad; z'de yarısı: kol gövdeye girmesin)
const EMOTE_PAY := 0.12
## Katman 1'deki (Tripo idle) kişide bebek kolu karışım bebeğe en az bu kadar geçince kalkar: karışımın ortasında kalkan
## kol ara karede T pozu veriyordu (w18 dv r_fix Hikmet #0, w2 0,54). En çok EMOTE_W2_SN beklenir (görünmeyen kişi)
const EMOTE_W2 := 0.7
const EMOTE_W2_SN := 0.4
## Tepki bitince kıpırdanma en az bu kadar (sn) ertelenir (kişi katman 1'e iner: orada kıpırdanma görünmez)
const EMOTE_FID_ERTELE := 2.0
## Tripo tepki klibinin bekleyiş payı (sn): klip süresi akmazsa (GDeri işlemiyor) Rig en çok süre + bu kadar bekler
const EMOTE_KLIP_PAY := 1.0
## Dönüş süresi elin yolundan (W19M onarım 1): bebeğin elinin dönüş eğrisi boyunca EMOTE_ORNEK noktada ölçülen SINE hız
## tepesi (modelin elinin düz yolunun bebeğinkine oranı EMOTE_OLC içinde çarpılır) EMOTE_DON_V olacak kadar, [EMOTE_DON_EN,
## EMOTE_DON_UST] içinde; kişinin hız çarpanı dönüşe uygulanmaz. Düz uzaklık × 1,15 tahmini dirseği açılan dönüşte eli
## az sayıyordu (think: tahmin 2,5, ölçü 3,0-4,0 m/s; r2_e30/r3_e30). Planın açı × 0,28 ve 0,45-0,7 sn'si kalkık kolda 3 m/s'yi aşıyordu (stüdyo
## p1_e15: wave 3,7-3,9, cheer 4,5-5,1 m/s); açıyla 0,3 × (omuz + dirsek / 2), 0,45-0,95 sn ise dirseği katlı tepkilerde
## (yüze el, çeneye el: dirsek 2 rad açılır ama el 0,8 m gider) dönüşü gereksiz uzatıp kilidi tabanın 2 katına çıkarıyordu
## (mv1: facepalm 1,07 -> 2,03-2,10 sn, son tepe 2,3-2,45 m/s). EMOTE_DON_V 2,5: model eli bebeğinkinden %10-15 hızlı
## (asker_yeniceri), ölçüt < 3 m/s
const EMOTE_DON_V := 2.75
## Kalkık koldaki (Bezier) dönüşte: tahmin el hızını %5-15 az sayıyor (r5_e30 cheer/wave: 2,5 hedefle 2,7-2,9 m/s; Euler
## arası dönüşte 2,5 hedefle 2,2-2,4 m/s, EMOTE_DON_V 2,75)
const EMOTE_DON_V_KALKIK := 2.5
const EMOTE_ORNEK := 12
const EMOTE_OLC := Vector2(0.8, 1.5)
## En kısa dönüş 0,4 sn (planın 0,45'i; W19M onarım 2): cheer pozunda el yolu ~0,7 m, yamukla 0,4 sn'de tepe ~2,4 m/s;
## 0,45 ile kilit 0,30 + 0,08 + 0,45 + kare yuvarlaması 0,86-0,90 sn (ölçüt 0,87)
const EMOTE_DON_EN := 0.4
const EMOTE_DON_UST := 0.85
## Kalkık kol (x bundan küçük: omuz hizasının üstü) eklem uzayında ikinci derece Bezier ile iner; denetim noktası üst kol
## EMOTE_ARA_X, dirsek EMOTE_ARA_D, z = dinlenme + EMOTE_YANA (eğri bu noktaya varmaz, ona çekilir: ortada üst kol -0,8,
## dirsek -1,6). Önkol iniş boyunca yukarı katlı kalır, el göğsün önünden aşağı süzülür. Doğrudan Euler arası düz kolu öne
## yatay geçiriyordu ("zombi kol", w18 dv e1 wave #47-#48); planın ara pozu (x × 0,55, z = dinlenme + 0,5, dirsek -1,2) de
## (stüdyo p7_e15: cheer 9, wave 4 kare Z). Tarama (iki parçalı kol 0,27 + 0,30 m, cheer/wave başlangıcı): omuz hizasında
## elin öne uzaklığı ≤ 0,40 m (zombi eşiği kol boyunun %80'i 0,46), el tepesi 2,3 m/s; yana savrulma (T) yok
const EMOTE_KALKIK := -1.4
const EMOTE_YANA := 0.2
const EMOTE_ARA_X := -0.3
const EMOTE_ARA_D := -2.9
## W19M onarım 2 (çürütücü mv2: kilit ≤ tabanın 1,3 katı 5/9 tepkide tutmuyordu): katman 1'deki kişinin katman 2'ye geçiş
## bekleyişi (EMOTE_W2, plan adım 8) kilitten ÖNCE, hazırlıkta: bebek kolu dinlenmede, GDeri katman 2'ye geçer (_k1_mi),
## bacak IK'da (_bacak_kuyruk), kıpırdanma yok. Kilit kol tween'iyle başlar. Planın kendi en küçük süreleriyle (bekleyiş
## 0,13-0,17 + kalkış 0,28 + dönüş 0,45 sn) cheer bekleyiş kilitte sayılınca tutuşsuz bile 0,86-0,90 sn (taban 0,67 × 1,3 = 0,87):
## bekleyiş, gecikme gibi tepkinin başlangıcıdır. GDERI_EMOTEHAZIR0=1: bekleyiş kilidin içinde (onarım 1)
static var EMOTE_HAZIR := not OS.has_environment("GDERI_EMOTEHAZIR0")
var emote_hazir := 0
## W19M onarım 2: dönüşün hız eğrisi kosinüs rampalı yamuk (hızlanma ve yavaşlama kesirleri x, y): tepe hız ortalamanın
## 1 / (1 - (x + y) / 2) katı (SINE 1,57). Aynı tepe hızla süre %9 kısa: kilit ölçütü (≤ 1,3 × taban) kalkış < 5 ve
## dönüş < 3 m/s ile SINE'de cheer ve wave'de tutmuyordu (onarım 1 alt sınır: cheer ≥ 1,81 ×). Kalkış SINE kalır: kısa
## kalkışta (0,28-0,3 sn) hızlanma rampası 1,7 kare, el ilk karede tepe hıza çıkıp ikinci fark 11-12 cm (t2_e30 cheer).
## Yavaşlama hızlanmadan uzun:
## kol poza ve dinlenmeye yumuşak oturur (bırakmadan 2 kare önce el ≤ 6 cm/kare; mv2: asker point dönüş sonu 6,1 cm).
## Hız sürekli (rampa kosinüs). Yavaşlama 0,4: 0,3'te dönüşün son 3 karesi tepe hızda kalıyordu, bırakmadan 2 kare önce
## asker point 7,7 cm/kare (t1_e30, 30 fps). Tepe ortalamanın 1,43 katı. GDERI_EMOTEYAMUK0=1: SINE (onarım 1)
static var EMOTE_YAMUK := not OS.has_environment("GDERI_EMOTEYAMUK0")
const EMOTE_RAMPA := Vector2(0.2, 0.4)
var _em_aktif := 0
var _em_once := {}
var _em_kol := false
var _em_hiz := 1.0
var _em_j := Vector4.ZERO
var _em_sol := false


func _emote_yeni(kind: String) -> void:
	emote_say += 1
	emote_tur = kind
	var govde := kind in GOVDE_EMOTE
	var kare := Engine.get_process_frames()
	if kare != _em_kare:
		_em_kare = kare
		_em_sira = 0
	var gec := clampf(fposmod(_em_sira * EMOTE_SIRA, 1.0) + randf_range(-0.03, 0.03), 0.0, 1.0) * EMOTE_GEC
	_em_sira += 1
	if gec > 0.02:
		# Bekleyiş sahibin tween'iyle: kişi silinirse tween de gider, bu iş sürmez (kilit henüz alınmadı)
		var tg := owner.create_tween()
		tg.tween_interval(gec)
		await tg.finished
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		return
	var gd := owner.get_node_or_null("GDeri")
	var klip_sn: float = float(gd.tepki_klip(kind)) if gd != null and gd.has_method("tepki_klip") else 0.0
	if klip_sn > 0.0:
		# Modelin kendi Tripo klibi (katman 1) oynuyor: bebek kolu kilitlenmez; klip bitene (ya da kesilene) dek beklenir.
		# W19M onarım 2 (çürütücü mv2): bekleyiş klibin süresi + EMOTE_KLIP_PAY ile sınırlı (GDeri işlemezse sahne takılmasın)
		var no := emote_say
		var bek := 0.0
		while is_instance_valid(gd) and gd.tepki_suruyor() and bek < klip_sn + EMOTE_KLIP_PAY:      # W19M4: GDeri silinebilir
			var tk := owner.create_tween()
			tk.tween_interval(0.05)
			await tk.finished
			bek += 0.05
		if emote_say == no and _em_aktif == 0:
			emote_tur = ""
		return
	if kind == "kahkaha":
		kind = "laugh"      # güçlü gülmenin klibi yok (ya da kişi katman 1'e uygun değil): bebeğin gülmesi
	if not EMOTE_HAZIR:
		lock += 1
		if govde:
			emote_govde += 1
	if gd != null and gd.get("_w2") != null and float(gd.get("_w2")) <= 0.0:
		# Katman 1'de (Tripo idle) bebek kolu görünmez ama kıpırdanma ya da salınım ortasında olabilir (stüdyo p1_e15: nihat2
		# kıpırdanması sürerken kalkan tepki o poza dönüyor, katman 1'e geçişte el 3 karede 0,5 m düşüyordu): tepki dinlenme
		# pozundan başlar, ona döner
		kol_dinlen()
	if gd != null and gd.get("_w2") != null:
		var bek := 0.0
		if EMOTE_HAZIR:
			emote_hazir += 1
		while is_instance_valid(gd) and float(gd.get("_w2")) < EMOTE_W2 and bek < EMOTE_W2_SN:
			var tb := owner.create_tween()
			tb.tween_interval(0.01)
			await tb.finished
			bek += maxf(owner.get_process_delta_time(), 0.01)
		if EMOTE_HAZIR:
			emote_hazir -= 1
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		if not EMOTE_HAZIR:
			# W19M4: ağaçtan çıkan (yeniden eklenebilen) kişi kilitli kalmasın
			lock = maxi(0, lock - 1)
			if govde:
				emote_govde = maxi(0, emote_govde - 1)
		return
	if EMOTE_HAZIR:
		lock += 1
		if govde:
			emote_govde += 1
	if _em_aktif == 0:
		_em_once = _em_poz()
		_em_el0 = _em_el()
		_em_kol = false
	_em_aktif += 1
	if not kind in EMOTE_DONUS_YOK:
		_em_kol = true
	_em_hiz = randf_range(float(EMOTE_HIZ_EN.get(kind, EMOTE_HIZ.x)) if EMOTE_HAZIR else EMOTE_HIZ.x,
			float(EMOTE_HIZ_UST.get(kind, EMOTE_HIZ.y)) if EMOTE_HAZIR else EMOTE_HIZ.y)
	if EMOTE_KISA.has(kind):
		_em_hiz = minf(_em_hiz, float(EMOTE_KISA[kind]) / EMOTE_KALK_EN)
	_em_j = Vector4(randf_range(-EMOTE_PAY, EMOTE_PAY), randf_range(-EMOTE_PAY, EMOTE_PAY) * 0.5,
		randf_range(-EMOTE_PAY, EMOTE_PAY), randf_range(-EMOTE_PAY, EMOTE_PAY) * 0.5)
	# Tek kollu tepki (el sallama, işaret, yüz, çene): çoğunlukla anatomik SAĞ el (bebeğin arm_l'si; arm_r modelin sol
	# kolu). Sağ elde eşya (_held), fener ya da koltuk altında eşya varsa boş el
	_em_sol = randf() < 0.75
	if _held != null or beam_arm or (not _doluel0 and _el_dolu(1) and not _el_dolu(0)):
		_em_sol = true
	elif tuck_l or (not _doluel0 and _el_dolu(0)):
		_em_sol = false
	var tw := owner.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.set_speed_scale(_em_hiz)
	if EMOTE_IZ:
		print("EMOTEIZ kalk %d %s hiz=%.3f %s" % [Engine.get_process_frames(), str(owner.get_meta("gderi_model", owner.name)), _em_hiz, kind])
	var acik := kind == "surprise" and not _fxd0
	if acik:
		irk_acik += 1      # W20 FX-D: irkilen el açık (GDeri _fxd_parmak); dönüş başlayınca kapanmaya başlar
	# Dik eşya tutan kol tepkiye katılmaz: tepki o kolun yerine boş bir düğümü oynatır
	var kol0 := [arm_l, elbow_l, arm_r, elbow_r]
	var bos: Array[Node3D] = []
	if not kind in DIK_SERBEST:
		var yuk := not _doluel0 and _yuk_elde()
		if yuk or _dik_tutar(1):
			arm_r = _yedek_kol(arm_r, bos)
			elbow_r = _yedek_kol(elbow_r, bos)
		if yuk or _dik_tutar(0):
			arm_l = _yedek_kol(arm_l, bos)
			elbow_l = _yedek_kol(elbow_l, bos)
	if not bos.is_empty():
		dik_kilit += 1
	if not _emote_yeni_tw(kind, tw):
		_emote_tw(kind, tw)
	arm_l = kol0[0]
	elbow_l = kol0[1]
	arm_r = kol0[2]
	elbow_r = kol0[3]
	await tw.finished
	for b in bos:
		if is_instance_valid(b):
			b.queue_free()
	if acik:
		irk_acik = maxi(0, irk_acik - 1)
	if is_instance_valid(owner) and owner.is_inside_tree() and _em_aktif == 1 and _em_kol:
		var dw := _emote_donus(_em_once, IRK_DON_EN if acik else 0.0)
		await dw.finished
	_yudumda = false      # dönüşte de dik kalsın: kilit sürerken kap ön kolla dönüp ters geliyordu
	_em_aktif -= 1
	lock -= 1
	if not bos.is_empty():
		dik_kilit -= 1
	if govde:
		emote_govde -= 1
	if _em_aktif == 0:
		emote_tur = ""
		# Tepkiden hemen sonra kıpırdanma başlamaz: kilit kalkınca kişi 0,3-0,5 sn daha katman 2'de (dönüşün _dis_t tutuşu);
		# sayacı dolmuş kıpırdanma o arada başlayıp eli 45 cm kaldırıyor, katman inişinde tek karede 24 cm düşürüyordu (r4_e30
		# fatih laugh sonrası)
		_fid_left = 0.0
		_fid_t = maxf(_fid_t, EMOTE_FID_ERTELE)


## Tepkiden önceki poz (dönüş hedefi): kollar, dirsekler, gövde, baş, dizler
func _em_poz() -> Dictionary:
	var p := {"ar": arm_r.rotation, "al": arm_l.rotation, "bx": body.rotation, "by": body.position.y}
	if elbow_r:
		p["er"] = elbow_r.rotation
	if elbow_l:
		p["el"] = elbow_l.rotation
	if head:
		p["h"] = head.rotation
	if knee_l and knee_r:
		p["kl"] = knee_l.rotation.x
		p["kr"] = knee_r.rotation.x
	return p


## Modelin iki eli kişinin uzayında (GDeri giyili değilse boş): dönüş süresinde modelin elinin yolunun bebeğinkine oranı
var _em_el0: Array = []


func _em_el() -> Array:
	var gd = owner.get_node_or_null("GDeri")
	if gd == null or not gd.has_method("giyili") or not gd.giyili():
		return []
	var out := []
	for y in ["l", "r"]:
		var p: Vector3 = gd.el_konumu(y)
		if p == Vector3.INF:
			return []
		out.append(owner.to_local(p))
	return out


## Bebeğin avucu (dünya; dönüşümler bu karede yeniden hesaplanır)
func _em_bebek_el(d: Node3D) -> Vector3:
	return d.global_transform * (d.get_meta("hand", Vector3(0, -0.3, 0)) as Vector3)


## Kişiye göre açı payı eklenmiş kol hedefi (sol: bebeğin arm_l'si; z payı dışa doğru yarım)
func _ek(v: Vector3, sol: bool) -> Vector3:
	return v + (Vector3(_em_j.z, 0.0, -_em_j.w) if sol else Vector3(_em_j.x, 0.0, _em_j.y))


## Tek kollu tepkinin kolu, dirseği ve z işareti (arm_l'de dışa -z)
func _em_tek() -> Array:
	return [arm_l, elbow_l, -1.0] if _em_sol and arm_l != null else [arm_r, elbow_r, 1.0]


## Kilit bırakılmadan önceki poza SINE dönüş; kalkık kol önce dirsekten bükülüp yana açılır
func _emote_donus(once: Dictionary, en_az := 0.0) -> Tween:
	# Dönüş süresi: bebeğin elinin dönüş eğrisi boyunca EMOTE_ORNEK noktada (Bezier ya da Euler arası) SINE hız tepesi, modelin
	# elinin bu dönüşteki düz yolunun bebeğinkine oranıyla ölçeklenip EMOTE_DON_V'yi aşmayacak süre
	var tepe := 0.0
	var b_duz := 0.0
	var v_don := EMOTE_DON_V
	for e: Array in [[arm_r, elbow_r, "ar", "er", 1.0], [arm_l, elbow_l, "al", "el", -1.0]]:
		var a: Node3D = e[0]
		var d: Node3D = e[1]
		if d == null:
			continue
		var a0 := a.rotation
		var d0 := d.rotation
		var h: Vector3 = once.get(e[2], a0)
		var dh: Vector3 = once.get(e[3], d0)
		var ara := Vector3(EMOTE_ARA_X, h.y, float(e[4]) * (arm_rest_z + EMOTE_YANA))
		var kalkik := a0.x < EMOTE_KALKIK
		if kalkik:
			v_don = EMOTE_DON_V_KALKIK
		var p0 := _em_bebek_el(d)
		var onc := p0
		for i in range(1, EMOTE_ORNEK + 1):
			var t := float(i) / EMOTE_ORNEK
			if kalkik:
				_em_egri(t, a, d, a0, ara, h, d0, Vector3(EMOTE_ARA_D, 0.0, 0.0), dh)
			else:
				a.rotation = a0.lerp(h, t)
				d.rotation = d0.lerp(dh, t)
			var p := _em_bebek_el(d)
			tepe = maxf(tepe, p.distance_to(onc) * EMOTE_ORNEK * em_hiz((float(i) - 0.5) / EMOTE_ORNEK))
			onc = p
		b_duz = maxf(b_duz, p0.distance_to(onc))
		a.rotation = a0
		d.rotation = d0
	var olc := 1.0
	var el := _em_el()
	if not el.is_empty() and el.size() == _em_el0.size() and b_duz > 0.05:
		var m_duz := 0.0
		for i in el.size():
			m_duz = maxf(m_duz, (el[i] as Vector3).distance_to(_em_el0[i]))
		olc = clampf(m_duz / b_duz, EMOTE_OLC.x, EMOTE_OLC.y)
	var sure := clampf(tepe * olc / v_don, EMOTE_DON_EN, EMOTE_DON_UST)
	sure = maxf(sure, en_az)      # W20 FX-D: irkilmenin dönüşü en az IRK_DON_EN
	if EMOTE_IZ:
		print("EMOTEIZ donus %d %s yol=%.3f sure=%.3f" % [Engine.get_process_frames(), str(owner.get_meta("gderi_model", owner.name)), olc, sure])
	var dw := owner.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for e: Array in [[arm_r, elbow_r, "ar", "er", 1.0], [arm_l, elbow_l, "al", "el", -1.0]]:
		var a: Node3D = e[0]
		var d: Node3D = e[1]
		var h: Vector3 = once.get(e[2], a.rotation)
		var dh: Vector3 = once.get(e[3], d.rotation) if d else Vector3.ZERO
		if a.rotation.x < EMOTE_KALKIK:
			# Tek tween, eklem uzayında ikinci derece Bezier (denetim noktası ara poz): hız her yerde sürekli. İki ayrı
			# aşamada (EASE_IN + EASE_OUT) el ara pozda yön değiştiriyordu: tek kare ikinci farkı 20 cm (p8_e15 cheer/wave)
			var ara := Vector3(EMOTE_ARA_X, h.y, float(e[4]) * (arm_rest_z + EMOTE_YANA))
			var d0: Vector3 = d.rotation if d else Vector3.ZERO
			var mt := dw.tween_method(_em_egri_z.bind(a, d, a.rotation, ara, h, d0, Vector3(EMOTE_ARA_D, 0.0, 0.0), dh), 0.0, 1.0, sure)
			if EMOTE_YAMUK:
				mt.set_trans(Tween.TRANS_LINEAR)
		else:
			_tk(dw, a, "rotation", h, sure)
			if d:
				_tk(dw, d, "rotation", dh, sure)
	_tk(dw, body, "rotation", once.get("bx", body.rotation), sure)
	_tk(dw, body, "position:y", float(once.get("by", body.position.y)), sure)
	if head:
		_tk(dw, head, "rotation", once.get("h", head.rotation), sure)
	if brows:
		_tk(dw, brows, "position:y", _brow_y0, sure)
	if knee_l and knee_r and once.has("kl"):
		_tk(dw, knee_l, "rotation:x", float(once["kl"]), sure)
		_tk(dw, knee_r, "rotation:x", float(once["kr"]), sure)
	return dw


## Dönüş Bezier'i zamanda yamuk eğriyle (EMOTE_YAMUK; değilse tween'in SINE'i t'yi zaten biçer)
func _em_egri_z(t: float, a: Node3D, d: Node3D, a0: Vector3, a1: Vector3, a2: Vector3, d0: Vector3, d1: Vector3, d2: Vector3) -> void:
	_em_egri(em_yamuk(t) if EMOTE_YAMUK else t, a, d, a0, a1, a2, d0, d1, d2)


## Büyük kalkış (kol omuz hizasının üstüne): üst kol SINE ile hedefe kalkarken dirsek önce (sürenin EMOTE_KALK_ON'ında)
## EMOTE_KALK_D'ye katlanır, sonra hedefine açılır: el omuz hizasını geçerken önkol yukarıda, el çenenin önündedir. Doğrudan
## Euler arası dirseği açık düz kolu omuz hizasında öne/yana yatay geçiriyordu (çürütücü mv1 goz/stu: cheer #2, wave #2 "kol
## yana dümdüz"; e_olc Z cheer 3-5, wave 2-3 kare); kol ve dirsek aynı Bezier'de (denetim dirsek -1,7) katlanma geç kalıyor,
## el omuz hizasında kol boyunun %84'ü önde geçiyordu (r3_e30 cheer: 2-3 kare Z). -2,0'a katlanınca el yolu uzayıp kalkış
## tepesi 5,8-6,2 m/s (r4_e30; Z 0); -1,6 ve sürenin yarısı
const EMOTE_KALK_D := -1.6
const EMOTE_KALK_ON := 0.5


func _em_kalk(tw: Tween, a: Node3D, d: Node3D, hedef: Vector3, dh: float, sure: float) -> void:
	tw.parallel().tween_property(a, "rotation", hedef, sure)
	if d == null:
		return
	if dh <= EMOTE_KALK_D:
		tw.parallel().tween_property(d, "rotation", Vector3(dh, 0.0, 0.0), sure * EMOTE_KALK_ON)
		return
	tw.parallel().tween_property(d, "rotation", Vector3(EMOTE_KALK_D, 0.0, 0.0), sure * EMOTE_KALK_ON)
	tw.parallel().tween_property(d, "rotation", Vector3(dh, 0.0, 0.0), sure * (1.0 - EMOTE_KALK_ON)).set_delay(sure * EMOTE_KALK_ON)


## Yamuk eğrinin konumu (0..1 -> 0..1; EMOTE_RAMPA): kosinüs hızlanma, sabit hız, kosinüs yavaşlama
static func em_yamuk(t: float) -> float:
	var a1 := EMOTE_RAMPA.x
	var a2 := EMOTE_RAMPA.y
	var v := 1.0 / (1.0 - (a1 + a2) * 0.5)
	t = clampf(t, 0.0, 1.0)
	if t < a1:
		return v * (t * 0.5 - a1 / TAU * sin(PI * t / a1))
	if t <= 1.0 - a2:
		return v * (a1 * 0.5 + t - a1)
	var u := 1.0 - t
	return 1.0 - v * (u * 0.5 - a2 / TAU * sin(PI * u / a2))


## Eğrinin t'deki hızı (ortalama 1): yamukta tepe 1 / (1 - (x + y) / 2), SINE'de π/2 × sin(π t)
static func em_hiz(t: float) -> float:
	if not EMOTE_YAMUK:
		return PI * 0.5 * sin(PI * clampf(t, 0.0, 1.0))
	var a1 := EMOTE_RAMPA.x
	var a2 := EMOTE_RAMPA.y
	var v := 1.0 / (1.0 - (a1 + a2) * 0.5)
	if t < a1:
		return v * 0.5 * (1.0 - cos(PI * t / a1))
	if t <= 1.0 - a2:
		return v
	return v * 0.5 * (1.0 - cos(PI * (1.0 - t) / a2))


## Dönüş tween'i: yamukta doğrusal zaman + em_yamuk; değilse tween'in SINE'i. Kalkış SINE kalır: 0,28-0,3 sn'lik kalkışta
## yamuğun hızlanma rampası 1,7 kare, el ilk karede tepe hıza çıkıp ikinci fark 11-12 cm (t2_e30 cheer)
func _tk(tw: Tween, n: Object, prop: String, val: Variant, sure: float) -> PropertyTweener:
	var pt := tw.tween_property(n, prop, val, sure)
	if EMOTE_YAMUK:
		pt.set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(em_yamuk)
	return pt


## Dönüş eğrisi: t'de A -> (ara) -> B ikinci derece Bezier (kol ve dirsek Euler açıları)
func _em_egri(t: float, a: Node3D, d: Node3D, a0: Vector3, a1: Vector3, a2: Vector3, d0: Vector3, d1: Vector3, d2: Vector3) -> void:
	var u := 1.0 - t
	a.rotation = a0 * (u * u) + a1 * (2.0 * u * t) + a2 * (t * t)
	if d:
		d.rotation = d0 * (u * u) + d1 * (2.0 * u * t) + d2 * (t * t)


## Yeni yolda yeniden kurulan tepkiler (pozlar ve süreler). Döner: false ise eski adımlar (SINE, hız ve dönüşle) kullanılır.
## Süreler: büyük kalkışlarda el tepe hızı < 5 m/s (EASE_IN_OUT tepe = π/2 × yol/süre) ve hız çarpanı 1,15'te bile ≥ 0,28 sn
## (EMOTE_KALK); kilit (katman bekleyişi 0,17 + tween / hız + dönüş) hız çarpanı 0,85'te tabanın ≤ 1,3 katı olacak kadar kısa
## (W19M onarım 1, çürütücü mv1: kilit tabanın 1,3-3,8 katıydı). cheer ve wave'de bu sınır kalkış < 5 ve dönüş < 3 m/s ile
## birlikte tutmaz (yol 1,0-1,3 m: kalkış ≥ 0,35-0,41, dönüş ≥ 0,52-0,68 sn; taban 0,67 ve 1,17 sn): onlarda en kısa kilit.
const EMOTE_KALK := 0.33
## W19M onarım 2 (çürütücü mv2: kilit cheer 2,69-3,09, wave 1,56-1,85, facepalm 1,24-1,50 × taban): yamuk eğriyle kalkış süreleri
## (aynı tepe hızla SINE'nin %88'i). cheer pozu: üst kol öne, dirsek bükük, eller göğüs-omuz hizasında (dirsekler gövdenin
## yanında). Açıklık z 0,12 (surprise gibi): 0,3'te eller omuzdan 9-13 cm dışarıdaydı, 0,12'de 8-13 (fe15t/fe15u fatih, kişi
## uzayı; GDeri dinlenme açıklığını düşer). t1_e30'da üst kol -0,75 / dirsek -2,1 ile el yolu 1,02-1,11 m,
## kalkış 5,1-5,45 m/s, kilit 1,59-1,69 × taban; t2_e30'da -0,3 / -2,35 ile el yolu 0,93-1,03, kilit 1,24-1,30 ama kalkış
## 4,9 m/s ve tepede 0,06 sn'lik çekme tek karede 7 cm (ikinci fark): çekme yok, kol tepeden dönüşe geçer (sekme ve baş canlı)
const EMOTE_KALK_SEV := 0.3
const EMOTE_SEV_X := -0.45
const EMOTE_SEV_Z := 0.12
const EMOTE_SEV_D := -1.95
## El sallama: kol omuz hizasının altında (-1,25: dönüş Euler arası, kalkık kolun yan Bezier'i değil); t1_e30'da -1,5 ile el
## yolu 1,22-1,38 m, kalkış 5,4-5,5 m/s, dönüş 0,79-0,85 sn
const EMOTE_KALK_SALLA := 0.52
const EMOTE_SALLA_BAS := 0.6
const EMOTE_SALLA_X := -1.25
const EMOTE_SALLA_D := -1.65
## İrkilmede tutuşun inişi (sn). W19M onarım 2: 0,05 sn'de el tepeden sonra 1 kare 3,4 cm iner, 1 kare durur, dönüşe geçerdi
## (t5_e30 fatih/nihat2: 1,1 -> 3,4 -> 0,7 -> 4,0 cm/kare titrek). Hazırlık kilidin dışında (EMOTE_HAZIR) olunca bütçe arttı:
## (kalkış 0,36 + iniş) / hız + dönüş (0,44-0,53, t6_e30) ≤ 1,13 sn (taban 0,87 × 1,3); 0,15'te hız 1,0 ile kilit 1,07 sn (t6_e30),
## hız 0,85'te ~1,13 (sınırda). 0,1'de en yavaş kişide ~1,07; el 3 karede ~4 cm iner
const EMOTE_IRK_IN := 0.1
## Yüze el: 0,42'de asker_yeniceri kalkışı 5,01 m/s (t1_e30)
const EMOTE_KALK_YUZ := 0.45
## Yüze elin alında kayması (sn). 0,15'te asker_yeniceri hız 0,886 ile kilit 1,40 sn (t9_e30; taban 1,07 × 1,3 = 1,39): (0,45 +
## kayma) / hız + dönüş (el yolu 1,27-1,30 m, 0,69-0,71 sn). 0,1'de hız 0,85 ile ~1,36
const EMOTE_YUZ_KAY := 0.1
## Kişisel hız çarpanının tepkiye göre alt sınırı (EMOTE_HIZ 0,85-1,15 içinde): cheer'in kilidi 0,87 sn'ye (taban 0,67 × 1,3)
## ancak hız ≥ 1'de sığar; kalkış hız 1,15'te 0,3 / 1,15 = 0,26 sn (plan ≥ 0,28: EMOTE_KALK_EN kısar)
const EMOTE_HIZ_EN := {"cheer": 1.0, "wave": 1.0}
## Üst sınır (EMOTE_HIZ.y 1,15 yerine): kalkış el tepesi hızla doğru orantılı; uzun kollu asker_yeniceri'de hız 1,113 ile wave
## 4,99 m/s (t8_e30), hız 1,087 ile facepalm 4,69 (t7_e30); hızla orantılayınca 1,15'te wave 5,16, facepalm 4,96-5,26
## (t7/t9; plan < 5). 1,08 / 1,05'te ≤ 4,85 / 4,80
const EMOTE_HIZ_UST := {"wave": 1.08, "facepalm": 1.05}
## W20 FX-D İRKİLME ZAMANLAMASI: 3 D3_H_17 (Hikmet) şeridinde el kalçadan göğse 2-3 karede fırlıyor, tepede 0,1 sn durup
## 0,4-0,5 sn'de iniyordu (kalkış 0,45 sn SINE: hız ortada tepe, varışta yine sert yavaşlama; tutuş EMOTE_IRK_IN 0,1;
## dönüş elin yolundan EMOTE_DON_EN 0,4'e). İnsan irkilmesi: hızlı başlar, göğse yavaşlayarak varır (hız tepesi yolun
## ilk üçte birinde: _fxd_irk_e, hız ve ivme iki uçta 0), el göğüste bir an kalıp hafifçe iner (IRK_TUT), sonra yavaş
## bırakılır (IRK_DON_EN). El açık (irk_acik: GDeri parmakları açar). GDERI_FXD0=1: W19 FX-A dalı
const IRK_KALK := 0.6
const IRK_TUT := 0.55
const IRK_DON_EN := 0.85
var irk_acik := 0


## Hız profili t(1-t)² (tepe t = 1/3): konum 6t² - 8t³ + 3t⁴
static func _fxd_irk_e(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (6.0 - 8.0 * t + 3.0 * t * t)


## W20 FX-D İRKİLME 2 (onarım; çürütücü önemli, 3 Hikmet D3_H_17 6,5: "öbür kol düz, kalçanın ~10 cm dışında; kalkış 0,2-0,25
## sn'de bitiyor"). Ölçü (onarim/olc/irk_i0.txt, kol_olc H:hikmet emote=3:surprise): kilit başında sarkıtma kalkınca öbür kol
## bebeğin dinlenme açıklığına döner, hedefi (x -0,18, z 0,05 dışa) ve gecikmeli/yavaş başlayan eğrisi onu tutmuyordu: sol el
## 0,17 sn'de yan 27,1 -> 36,9 cm dışa, sonra 30,7'de (dinlenmenin 3,6 cm dışı) kaldı; baskın el 0,2 sn'de h 0,24 -> 0,72
## (yolun %75'i). Öbür kol öne ve içe (uyluğun önü, dirsek bükük) gecikmesiz, hızlı başlayan eğriyle (sarkıtmanın bıraktığı
## yeri hemen alır); baskın kol IRK_KALK2 sn'de _fxd_irk_e ile smoothstep'in ortalamasıyla (hız tepesi yolun ~%40'ında).
## GDERI_FXDIRK0=1: W20 FX-D tur 1 dalı
static var _irk0 := OS.has_environment("GDERI_FXDIRK0")
const IRK_KALK2 := 0.75
const IRK_O := Vector3(-0.26, 0.09, -0.8)       # öbür kol: x, içe z, dirsek (kalkış)
const IRK_O_TUT := Vector3(-0.22, 0.09, -0.7)    # öbür kol tutuşta


static func _fxd_irk_e2(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 0.5 * (_fxd_irk_e(t) + t * t * (3.0 - 2.0 * t))


static func _fxd_irk_o(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 2.5)


## YUDUM: kol sabit açılarla kalkıyordu; elindeki kap ağza değil başın yanına gidiyor ve yan yatıyordu (24o çorba kâsesi, 10z, 17o).
## Artık kabın kenarı dudağa gelir, kap iniş bitene dek dik kalır. Kap bebeğin ön koluna bağlıdır: kol bebeğin ölçüsüyle çözülür,
## modelin eli kabı kavramasından izler. Ağız, modelin dudak kemiği (yoksa baş kemiğinin önü)
static var YUDUM_YENI := not OS.has_environment("RIG_YUDUM0")
var _yudumda := false
var _yd_bas := Vector3.INF
var _yd_kap := [Vector3.ZERO, 0.035, 0.09]      # kabın ortası (kabın yereli), yarıçapı, boyu

## Parmak ucundaki lokmanın yeri [dünya noktası, yüzün yönü, ağza varış 0-1]: GDeri._uc_tut eli buna koyar
var yudum_uc: Array = []
var _yd_lokma := false      # parmak ucundaki lokma (yutulduktan sonra da el ağızdan iner)
var yudum_yan := -1      # ağza giden el (0 sol, 1 sağ): GDeri dirseğini gövdenin dışında tutar
var yudum_t := 0.0       # kalkışın neresinde (0-1)
var yudum_q = null       # kalkışta modelin elinin dönüşü (iskelet uzayı); el tutuşa buradan döner
var _yd_el: Array = []   # kalkışta modelin eli [avuç, parmak ucu] (kişinin yereli), son çizilen kareden
var _yd_bekle := 0       # gizli kap için modelin eli okunana dek geçen adım
var _yd_kare := 0
const LOKMA_ON := 0.014      # lokmanın ortası dudaktan bu kadar önde
const LOKMA_YAY := 0.12      # yolda el karnın önünden bu kadar açılır


## Bu el başka bir işte mi: elinde eşya, kucağında yük, tuttuğu yer ya da çalışan kol (modelden okunur, kişiye göre kural yok)
func _el_mesgul(side: int) -> bool:
	if _el_dolu(side) or (owner != null and is_instance_valid(owner.get("_carried"))):
		return true
	if not (temas[side] as Array).is_empty() and Engine.get_process_frames() - int(temas[side][5]) <= maxi(2, UzakSira.ara):
		return true
	var gd := owner.get_node_or_null("GDeri") if owner != null else null
	return gd != null and gd.has_method("el_mesgul") and gd.el_mesgul("l" if side == 0 else "r")


## yeni: kap bu hareketle belirdi. İlk adımda görünür ve modelin elinin gerçekten durduğu yerden kalkar (bebeğin elinden başlayınca el bir
## karede 60 cm sıçrıyordu)
func _yudum_olc(kap: Node3D, solda := false, yeni := false) -> void:
	yudum_uc = []
	yudum_t = 0.0
	yudum_q = null
	yudum_yan = 0 if solda else 1
	_yd_el = []
	_yd_ag = []
	_yd_bekle = 0
	_yudumda = true
	_yd_lokma = is_instance_valid(kap) and str(kap.get_meta("esya_tur", "")) == "lokma"
	var agac := owner.get_tree() if is_instance_valid(owner) and owner.is_inside_tree() else null
	if agac != null and not agac.process_frame.is_connected(_agiz_oku):
		agac.process_frame.connect(_agiz_oku)
	_yudum_kap(kap)
	if yeni and is_instance_valid(kap) and agac != null and owner.has_node("GDeri"):
		kap.visible = false
		_yd_bekle = 3
		hold_yokla()


func _yudum_kap(kap: Node3D) -> void:
	_yd_bas = Vector3.INF
	_yd_kap = [Vector3.ZERO, 0.035, 0.09]
	if not is_instance_valid(kap) or not kap.is_inside_tree():
		return
	var ters := kap.global_transform.affine_inverse()
	var kutu := AABB()
	var ilk := true
	for m: MeshInstance3D in kap.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.is_visible_in_tree():
			var k: AABB = (ters * m.global_transform) * m.get_aabb()
			kutu = k if ilk else kutu.merge(k)
			ilk = false
	if not ilk:
		var olc := kap.global_basis.get_scale().y
		_yd_kap = [kutu.get_center(), clampf(minf(kutu.size.x, kutu.size.z) * 0.5 * olc, 0.02, 0.1), clampf(kutu.size.y * olc, 0.03, 0.2)]


var _yd_ag: Array = []


## Kare başı: önceki karenin çizilmiş ağzı (kişinin yereli); yudum bitince kendini söker
func _agiz_oku() -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not _yudumda:
		var agac := Engine.get_main_loop() as SceneTree
		if agac.process_frame.is_connected(_agiz_oku):
			agac.process_frame.disconnect(_agiz_oku)
		yudum_yan = -1
		yudum_uc = []
		return
	if owner.get_tree().paused:
		return
	var gd := owner.get_node_or_null("GDeri")
	if Engine.get_process_frames() - _yd_kare > maxi(2, UzakSira.ara):      # yudum bitti, kol iniyor: dirsek kendi yönüne yumuşak döner
		yudum_t = move_toward(yudum_t, 0.0, 0.06)
		yudum_uc = []      # eski ağız noktası elde kalan lokmayı çekmesin
	if _yd_bekle > 0 and _yd_el.is_empty() and gd != null and gd.has_method("giyili") and gd.giyili():
		var av: Array = gd.avuc("l" if yudum_yan == 0 else "r")
		if av.size() > 1:
			_yd_el = [owner.to_local(av[1]), owner.to_local((av[1] as Vector3) * 2.0 - (av[0] as Vector3))]
			yudum_q = gd.el_donusu("l" if yudum_yan == 0 else "r")
	var ay := _agiz_yeri()
	_yd_ag = [owner.to_local(ay[0]), (owner.global_basis.inverse() * (ay[1] as Vector3)).normalized()]


## Dudak kemiği olmayan modelde ağzın baş kemiğine göre yeri (dudaklı 11 modelin ölçülen ortalaması; 13 cm aşağıda sayılıyordu)
const AGIZ_PAY := Vector3(0, 0.08, 0.13)


const SIPER := Vector3(0.115, 0.15, -0.03)      # ağızdan şapkanın siperine (m): yana, yukarı, öne; parmak uçları orada
const SIPER_EL := 0.17                        # bilekten parmak ucuna (m)
const ElIk := preload("res://scripts/level/el_ik.gd")
var _siper := [0.0, false]


## Şapkaya dokunan el (w: 0 dinlenmede, 1 siperde). Modelin eli derinin son yazımından sonra tam oraya gider (el_ik.gd): dirsek
## yanda ve aşağıda, parmaklar siperin kenarında, avuç yüze dönük
func _siper_eli(w: float, solda: bool) -> void:
	_siper = [w, solda]
	if w > 0.0 and not RenderingServer.frame_pre_draw.is_connected(_siper_ciz):
		RenderingServer.frame_pre_draw.connect(_siper_ciz, CONNECT_ONE_SHOT)


func _siper_ciz() -> void:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not owner.is_visible_in_tree():
		return
	var k := ElIk.kol(owner.get_node_or_null("GDeri"), "l" if _siper[1] else "r")
	if k.is_empty():
		return
	var ay := _agiz_yeri()
	var on: Vector3 = ay[1]
	var yan := owner.global_basis.x.normalized()
	yan *= signf((ElIk.omuz(k) - owner.global_position).dot(yan))      # başın ortasından elin olduğu yana
	var uc := (ay[0] as Vector3) + yan * SIPER.x + Vector3.UP * SIPER.y + on * SIPER.z
	var parmak := (Vector3.UP - yan * 0.62 - on * 0.1).normalized()
	ElIk.uygula(k, uc - parmak * SIPER_EL, yan * 0.9 - Vector3.UP + on * 0.25, parmak, -yan * 0.5 - on, smoothstep(0.0, 1.0, float(_siper[0])))
	ElIk.bitir(k)


## [ağız, yüzün yönü] (dünya)
func _agiz_yeri() -> Array:
	var ileri := owner.global_basis.z.normalized()
	var gd := owner.get_node_or_null("GDeri")
	if gd != null and gd.has_method("giyili") and gd.giyili():
		var sk := gd.get("skel") as Skeleton3D
		var bi := sk.find_bone("Head") if sk else -1
		if bi >= 0:
			var bas := sk.global_transform * sk.get_bone_global_pose(bi).origin
			var di := sk.find_bone("DudakAlt")
			if di < 0:
				return [bas + owner.global_basis * AGIZ_PAY, ileri]
			var ag := sk.global_transform * sk.get_bone_global_pose(di).origin
			var y := (ag - bas) * Vector3(1, 0, 1)
			return [ag, y.normalized() if y.length() > 0.03 else ileri]
	return [head.global_position + owner.global_basis * Vector3(0, -0.06, 0.13), ileri]


func _yudum(t: float, solda: bool, kap) -> void:      # kap tipsiz: içerken silinen kabı motor tipli parametreye vermiyor, el havada kalıyordu
	var kol := arm_l if solda else arm_r
	var dirsek := elbow_l if solda else elbow_r
	if kol == null or dirsek == null or head == null or not owner.is_inside_tree():
		return
	_yudumda = true
	_yd_kare = Engine.get_process_frames()
	if _yd_bekle > 0 and _yd_el.is_empty():      # modelin eli ancak çizilmiş kareden okunur (_agiz_oku, sonraki kare başı)
		_yd_bekle -= 1
		return
	yudum_t = t
	if _yd_bas == Vector3.INF:
		_yd_bas = _em_bebek_el(dirsek)
		_yd_bas = owner.to_local(_yd_bas)
		if is_instance_valid(kap) and not kap.visible:
			kap.visible = true
			hold_yokla()
			if not _yd_el.is_empty():
				_yd_bas = _yd_el[1 if str(kap.get_meta("esya_tur", "")) == "lokma" else 0]
		else:
			yudum_q = null
	# Ağız, çizilen son kareden: kare ortasında modelin iskeleti ham canlandırma pozundadır (ağız 20 cm yanda okunuyordu)
	var agac := owner.get_tree()
	if not agac.process_frame.is_connected(_agiz_oku):
		_yd_ag = []
		agac.process_frame.connect(_agiz_oku)
	var ay: Array = [owner.to_global(_yd_ag[0]), owner.global_basis * (_yd_ag[1] as Vector3)] if not _yd_ag.is_empty() else [head.global_position + owner.global_basis * Vector3(0, -0.06, 0.13), owner.global_basis.z.normalized()]
	var hedef: Vector3 = (ay[0] as Vector3) + (ay[1] as Vector3) * (float(_yd_kap[1]) + 0.005) - Vector3(0, float(_yd_kap[2]) * 0.5 - 0.012, 0)
	if _yd_lokma:
		var ic := owner.to_local((ay[0] as Vector3) + (ay[1] as Vector3) * LOKMA_ON)
		yudum_uc = [owner.to_global(_yd_bas.lerp(ic, t) + Vector3(0, 0, LOKMA_YAY * sin(PI * t))), ay[1], t]
	var dik := body.global_basis.orthonormalized()
	var pay := Vector3.ZERO      # kabın ortası avuçtan ne kadar ötedeyse el o kadar geride kalır
	kol.set_meta("uzan_kay", Vector3.ZERO)
	for _i in 4:
		var yer := _yd_bas.lerp(owner.to_local(hedef - pay), t) + Vector3(0, 0, 0.06 * sin(PI * t))
		_el_uzan(kol, dirsek, yer, 1.0, 0.0)
		if is_instance_valid(kap):
			pay = (kap.global_position + dik * ((_yd_kap[0] as Vector3) * kap.global_basis.get_scale().y) - _em_bebek_el(dirsek)).limit_length(0.3)
	head.rotation.x = lerpf(head.rotation.x, 0.06, t)


func _emote_yeni_tw(kind: String, tw: Tween) -> bool:
	var tek := _em_tek()
	var K: Node3D = tek[0]
	var D: Node3D = tek[1]
	var zs: float = tek[2]
	var sol := K == arm_l
	match kind:
		"cross_self" when elbow_l != null and not elbow_l.has_meta("bos_kol") and not _el_dolu(0):
			_hac_n = []
			tw.tween_method(_hac, 0.0, 1.0, HAC_SN).set_trans(Tween.TRANS_LINEAR)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.24, HAC_SN * 0.45).set_delay(HAC_SN * 0.2)
		"sip", "sip_su", "eat" when YUDUM_YENI and (kind == "eat" or _held == null) and head != null and arm_r != null and elbow_r != null and not elbow_r.has_meta("bos_kol"):
			# Sağ eli dolu olan (7'nin mızraklı nöbetçileri) sol eliyle içer; elinde içilen kap olan ondan
			var icilen := elbow_r.get_children().any(func(c: Node) -> bool: return c.has_meta("icilen"))
			var sag_dolu := _held == null and not icilen and _el_mesgul(1)
			var solda := elbow_l != null and arm_l != null and sag_dolu and not _el_mesgul(0)
			if sag_dolu and not solda:      # boş eli yok (sepet, sandık, kürek taşıyan): yalnız başını eğer; kolu göğsünün içinden geçiyordu
				tw.tween_property(head, "rotation:x", 0.1, 0.3)
				tw.tween_interval(0.5)
				return true
			var kap: Node3D = _hand_prop({"sip_su": "su", "eat": "bite"}.get(kind, "cup"), solda)
			var bardak := kap
			if kap == null:
				kap = _held
			for c in elbow_r.get_children():
				if kap == null and c is Node3D and c.has_meta("icilen"):
					kap = c
			if kap == null and _el_dolu(1) and not solda:      # iki eli de dolu: silahı ağzına götürmez
				tw.tween_property(head, "rotation:x", 0.1, 0.3)
				tw.tween_interval(0.5)
				return true
			_yudum_olc(kap, solda, bardak != null)
			if kind == "eat":      # iki lokma: el ağza gider, biraz iner, yine gider (yumruk çenenin 25 cm yanında kalıyordu)
				tw.tween_method(_yudum.bind(solda, kap), 0.0, 1.0, 0.4)
				tw.tween_method(_yudum.bind(solda, kap), 1.0, 1.0, 0.25)
				tw.tween_method(_yudum.bind(solda, kap), 1.0, 0.6, 0.2)
				tw.tween_method(_yudum.bind(solda, kap), 0.6, 1.0, 0.2)
				tw.tween_method(_yudum.bind(solda, kap), 1.0, 1.0, 0.25)
				if bardak:
					tw.tween_callback(_prop_kaldir.bind(bardak))
					# Lokma yutulunca el kalktığı yere iner: bebeğin ağza kalkmış kolu modele açıyla aktarılınca el başın üstüne çıkıyordu (4'te Hasan)
					tw.tween_method(_yudum.bind(solda, null), 1.0, 0.0, 0.35)
				return true
			tw.tween_method(_yudum.bind(solda, kap), 0.0, 1.0, 0.5)
			tw.tween_callback(Audio.sfx_at.bind("tea_sip", body, -10.0))
			tw.tween_method(_yudum.bind(solda, kap), 1.0, 1.0, 0.75)
			# Bardak ağızda yok olmaz: kalktığı yere iner (ağızdan dönen kol yana savruluyordu)
			tw.tween_method(_yudum.bind(solda, kap), 1.0, 0.0, 0.4)
			if bardak:
				tw.tween_callback(_prop_kaldir.bind(bardak))
		"cross_self":      # sağ eli dolu: yalnız başını eğer
			if head:
				tw.tween_property(head, "rotation:x", 0.28, 0.4)
				tw.tween_interval(0.35)
			else:
				tw.tween_interval(0.5)
		"surprise" when not _fxd0 and not _fxa0:
			# W20 FX-D: W19 FX-A pozu (baskın el göğse, öbürü uyluk önüne, biraz geç) _fxd_irk_e eğrisiyle; tutuş IRK_TUT
			var O: Node3D = arm_r if K == arm_l else arm_l
			var DO: Node3D = elbow_r if K == arm_l else elbow_l
			var e := _fxd_irk_e if _irk0 else _fxd_irk_e2
			var kalk := IRK_KALK if _irk0 else IRK_KALK2
			tw.set_parallel(true)
			tw.tween_property(K, "rotation", _ek(Vector3(-0.42, -0.32 * zs, -0.15 * zs), sol), kalk).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
			if D:
				tw.tween_property(D, "rotation:x", -1.6, kalk).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
			if _irk0:
				tw.tween_property(O, "rotation", _ek(Vector3(-0.18, 0, 0.05 * -zs), not sol), IRK_KALK * 0.9).set_delay(0.08) \
						.set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
				if DO:
					tw.tween_property(DO, "rotation:x", -0.7, IRK_KALK * 0.9).set_delay(0.08).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
			else:
				# W20 FX-D İRKİLME 2: öbür kol öne/içe, gecikmesiz (z işareti: zs baskın kolun dışı; öbür kolun içi aynı işaret)
				tw.tween_property(O, "rotation", _ek(Vector3(IRK_O.x, 0, IRK_O.y * zs), not sol), kalk * 0.8) \
						.set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(_fxd_irk_o)
				if DO:
					tw.tween_property(DO, "rotation:x", IRK_O.z, kalk * 0.8).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(_fxd_irk_o)
			tw.tween_property(body, "rotation:x", -0.045, kalk).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
			if head:
				tw.tween_property(head, "rotation:x", -0.15, kalk).set_trans(Tween.TRANS_LINEAR).set_custom_interpolator(e)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.03, kalk * 0.6)
			tw.set_parallel(false)
			# Tutuş: el göğüste kalır, gövde ve el yavaşça biraz iner (donuk değil)
			tw.tween_property(K, "rotation", _ek(Vector3(-0.36, -0.3 * zs, -0.15 * zs), sol), IRK_TUT)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -1.5, IRK_TUT)
			if _irk0:
				tw.parallel().tween_property(O, "rotation", _ek(Vector3(-0.14, 0, 0.05 * -zs), not sol), IRK_TUT)
				if DO:
					tw.parallel().tween_property(DO, "rotation:x", -0.6, IRK_TUT)
			else:
				tw.parallel().tween_property(O, "rotation", _ek(Vector3(IRK_O_TUT.x, 0, IRK_O_TUT.y * zs), not sol), IRK_TUT)
				if DO:
					tw.parallel().tween_property(DO, "rotation:x", IRK_O_TUT.z, IRK_TUT)
			tw.parallel().tween_property(body, "rotation:x", -0.03, IRK_TUT)
			if head:
				tw.parallel().tween_property(head, "rotation:x", -0.1, IRK_TUT)
		"surprise" when not _fxa0:
			# W19 FX-A İRKİLME (asimetrik): 3 D3_H_17 şeridinde (iki puanlayıcı 4/4) iki el omuz/çene hizasında ayna simetrisinde
			# ("ta-da", dirsekler yana), el 2 karede kalçadan omza fırlıyordu. İnsan irkilmesi: baskın el göğse (sternum) gelir,
			# öbür el az kalkıp uyluğun önünde kalır ve biraz geç başlar; kalkış 0,45 sn (SINE)
			var O: Node3D = arm_r if K == arm_l else arm_l
			var DO: Node3D = elbow_r if K == arm_l else elbow_l
			tw.set_parallel(true)
			# Baskın el göğsün önüne: üst kol önde ve içe dönük (y, "hand_in_coat"/"arms_folded" pozlarındaki gibi; tepkide
			# burulma yok). W19 FX-A 2. tur: y 0 ile (x -0,55, açılma -0,08) e3 stüdyoda el omuz hizasında yüzün yanında,
			# omuz çizgisinin dışında ("el kaldırma"); 3 D3_H_17 şeridinde göğüs hizasında gövdenin yanında. y -0,42 / dirsek
			# -1,85'te (e4) el çenede, Fatih'te karşı omza dek: y -0,32, dirsek -1,6 (el göğüs önünde)
			tw.tween_property(K, "rotation", _ek(Vector3(-0.42, -0.32 * zs, -0.15 * zs), sol), 0.45)
			if D:
				tw.tween_property(D, "rotation:x", -1.6, 0.45)
			# Öbür kol az kalkar, dirsek az bükük (W19 FX-A 2. tur: x -0,28 / dirsek -1,05 / açılma 0,1'de 3 D3_H_17 şeridinde
			# Hikmet'in sağ eli kalçanın dışında, dirsek yana "tavuk kanadı"; e2 stüdyoda bilek omuz->bilek 12-15° dışarı,
			# üst kol 4-6° içerdeyken: bükülen ön kol dışa açılıyor (tepkide burulma yok)). El uyluğun önünde, gövdeye yakın
			tw.tween_property(O, "rotation", _ek(Vector3(-0.18, 0, 0.05 * -zs), not sol), 0.4).set_delay(0.08)
			if DO:
				tw.tween_property(DO, "rotation:x", -0.7, 0.4).set_delay(0.08)
			tw.tween_property(body, "rotation:x", -0.045, 0.45)
			if head:
				tw.tween_property(head, "rotation:x", -0.15, 0.45)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.03, 0.45)
			tw.set_parallel(false)
			tw.tween_property(K, "rotation", _ek(Vector3(-0.36, -0.3 * zs, -0.15 * zs), sol), EMOTE_IRK_IN)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -1.5, EMOTE_IRK_IN)
			tw.parallel().tween_property(O, "rotation", _ek(Vector3(-0.14, 0, 0.05 * -zs), not sol), EMOTE_IRK_IN)
			if DO:
				tw.parallel().tween_property(DO, "rotation:x", -0.6, EMOTE_IRK_IN)
			tw.parallel().tween_property(body, "rotation:x", -0.03, EMOTE_IRK_IN)
		"surprise":
			# İrkilme: kollar göğsün önüne kalkar (eller göğüs-çene hizasında, dirsek bükük), sonra biraz iner. Eski poz
			# kolları başın üstüne (−2,6) kaldırıyordu: konuşmanın ilk 0,8 sn'si V kol (3, D3_H_17), "çok açık"
			tw.set_parallel(true)
			# Kalkış 0,36: 0,28 sn ile asker_yeniceri (uzun kol) el tepesi 5,55 m/s (p2_e15), 0,33 ile hız 1,04'te 4,56 (r2_e30;
			# hız 1,15'te 5'i aşar)
			# z 0,12 (dinlenme 0,1'e yakın): 0,32'de eller önden omuz dışında baş hizasındaydı (3 D3_H_17 şeridi #2-#8, stüdyo k3_ker
			# fatih/nihat2: "kol çok açık"); GDeri dinlenme açıklığını düştüğünden 0,12 eli göğüs önünde tutar
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.8, 0, 0.12), false), 0.36)
			tw.tween_property(arm_l, "rotation", _ek(Vector3(-0.8, 0, -0.12), true), 0.36)
			_tw_elbows(tw, -1.55, 0.36)
			tw.tween_property(body, "rotation:x", -0.045, 0.36)
			if head:
				tw.tween_property(head, "rotation:x", -0.2, 0.36)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.03, 0.36)
			tw.set_parallel(false)
			# Duruş: eller göğsün önünde biraz iner (planın dirsek -1,6'sı). 0,4 sn ile kilit 1,43-1,50 (mv1). Dirsek -1,3 ve kol
			# -0,62'de jitter'lı kolda el omuz hizasında kol boyunun %83'ü önde kalıyordu (stüdyo p11_e30 fatih: 8 kare "zombi kol")
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.7, 0, 0.1), false), EMOTE_IRK_IN)
			tw.parallel().tween_property(arm_l, "rotation", _ek(Vector3(-0.7, 0, -0.1), true), EMOTE_IRK_IN)
			for e in [elbow_l, elbow_r]:
				if e:
					tw.parallel().tween_property(e, "rotation:x", -1.6, EMOTE_IRK_IN)
			tw.parallel().tween_property(body, "rotation:x", -0.035, EMOTE_IRK_IN)
		"cheer":
			# Sevinç ("Yaşasın!"): iki el dirsekten bükük omuz-çene hizasına kalkar (kollar gövdenin önünde),
			# dizler kırılıp hafifçe sekilir. W19M onarım 2 (çürütücü mv2: kilit tabanın
			# 2,69-3,09 katı): eski poz kolları başın üstüne kaldırıyordu, el yolu kalkışta 1,35-1,53, dönüşte 1,26-1,42 m
			# (olc_faz Lk/Ld); kalkış < 5 ve dönüş < 3 m/s ile kilit en az 1,81-2,02 × taban (taban 0,67 sn, ölçüt 0,87).
			# Eller göğüs-omuz hizasında el yolu ~0,8 m: kalkış 0,3 + dönüş 0,4-0,45 sn
			var y0 := owner.position.y
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", _ek(Vector3(EMOTE_SEV_X, 0, EMOTE_SEV_Z), false), EMOTE_KALK_SEV)
			tw.tween_property(arm_l, "rotation", _ek(Vector3(EMOTE_SEV_X, 0, -EMOTE_SEV_Z), true), EMOTE_KALK_SEV)
			for e in [elbow_l, elbow_r]:
				if e:
					tw.tween_property(e, "rotation:x", EMOTE_SEV_D, EMOTE_KALK_SEV)
			# Diz kırılıp sekme kalkışın içinde (0,3 sn): koşut adımın süresi en uzun tween'dir (t1_e30'da sekme 0,4'te bitip kalkışı
			# uzatıyordu)
			if knee_l and knee_r:
				tw.tween_property(knee_l, "rotation:x", 0.3, 0.12)
				tw.tween_property(knee_r, "rotation:x", 0.3, 0.12)
				tw.tween_property(knee_l, "rotation:x", 0.08, 0.16).set_delay(0.12)
				tw.tween_property(knee_r, "rotation:x", 0.08, 0.16).set_delay(0.12)
			owner.set_meta("airborne", true)
			owner.set_meta("sekme", true)      # yerden 5-25 cm: ayak kilidi (GDeri._bb_kilit) sürer
			tw.tween_property(owner, "position:y", y0 + 0.05, 0.09).set_delay(0.12)
			tw.tween_property(owner, "position:y", y0, 0.09).set_delay(0.21)
			if head:
				tw.tween_property(head, "rotation:x", -0.12, EMOTE_KALK_SEV)
			tw.set_parallel(false)
			tw.tween_callback(func():
				if is_instance_valid(owner):
					owner.remove_meta("airborne")
					owner.remove_meta("sekme"))
		"wave":
			# El sallama: üst kol önde-yanda omuz hizasının biraz altında, dirsek ~85° bükük, önkol dik; el başın yanında
			# dirsekten sallanır (bir buçuk kez). Eski poz dirseği açık kolu başın üstüne kaldırıyordu (-2,35, dirsek -0,45:
			# "selam durur" gibi düz kol, mv1 wave #3-#6); yol uzun, kilit 2,3-2,5 sn (taban 1,17). Kalkış _em_kalk ile
			# yüzün önünden 0,58 sn (0,4 ile hız 1,12'de el tepesi 6,5 m/s, r2_e30; 0,5 ile 6,2, r4_e30)
			# W19M onarım 2: yamuk kalkış, kol omuz hizasının altında (EMOTE_SALLA_X), bir sallama (dışa, sonra geri): üç sallamayla
			# kilit 1,56-1,85 × taban (mv2), bir buçukla 1,45-1,48 (t1_e30)
			# Sallama kalkışın son %40'ında başlar (el gelirken sallanır; ayrı adımda kilit +0,2 sn): dirseğin z'si, _em_kalk'ın
			# dirsek tween'inden sonra eklendiği için onu ezer
			var sk := _ek(Vector3(EMOTE_SALLA_X, 0, 0.5 * zs), sol)
			sk.x = maxf(sk.x, EMOTE_KALKIK + 0.05)
			_em_kalk(tw, K, D, sk, EMOTE_SALLA_D, EMOTE_KALK_SALLA)
			if D:
				tw.parallel().tween_property(D, "rotation:z", 0.45 * zs, 0.14).set_delay(EMOTE_KALK_SALLA * EMOTE_SALLA_BAS)
				tw.parallel().tween_property(D, "rotation:z", -0.1 * zs, 0.14).set_delay(EMOTE_KALK_SALLA * EMOTE_SALLA_BAS + 0.14)
			else:
				for i in 2:
					tw.tween_property(K, "rotation:z", 0.75 * zs, 0.14)
					tw.tween_property(K, "rotation:z", 0.45 * zs, 0.14)
		"point":
			# İşaret: kol omzun altında (el omuzdan ≥ 0,2 m aşağı) öne uzanır, dirsek hafif bükük (omuz hizasında dümdüz kol
			# p2_e15'te 0-4, p7_e15'te 5 kare "zombi"; -1,2 ve vurgu -1,06/-1,2 ile r3_e30 fatih 16 kare); tutarken biraz gevşer
			# Kişisel pay (±0,12) kolu yalnız aşağı oynatır: -1,1'in üstü (r6_e30 nihat2 pay -0,1 ile 4 kare zombi) kapalı
			var pk := _ek(Vector3(-1.1, 0, 0.14 * zs), sol)
			pk.x = maxf(pk.x, -1.1)
			tw.tween_property(K, "rotation", pk, EMOTE_KALK)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -0.18, EMOTE_KALK)
			tw.parallel().tween_property(body, "rotation:x", 0.06, EMOTE_KALK)
			# Tutarken iki vurgu ("şurada!": kol iner, dirsek açılır), sonra gevşer. Genlik 0,18 rad + dirsek 0,24: p2_e15'te
			# 0,12 rad ile tutuş el hızı 0,11 m/s (donuk sınırı 0,15). Üç vurguyla kilit 1,73-1,90 (taban 1,33; mv1). İkinci
			# vurgu -1,1 ve dirsek -0,3 ile nihat2'de el omuzdan 0,25 kol boyu aşağıda kalıp 2 kare "zombi" (r7_e30): -1,03
			for xv: float in [-0.96, -1.03]:
				tw.tween_property(K, "rotation:x", maxf(xv + (_em_j.z if sol else _em_j.x), -1.1), 0.26)
				if D:
					tw.parallel().tween_property(D, "rotation:x", -0.06 if xv > -1.0 else -0.3, 0.26)
		"shrug":
			# Omuz silkme: kollar yanda, önkollar yukarı, avuçlar açık; sonra gevşer. Küçük kalkış (omuz 0,15 rad, el ~0,4 m):
			# 0,27 sn (0,22 ile hız 0,9'da el tepesi 4,06 m/s, r2_e30). Gevşeme 0,1: kilit 0,17 + 0,37 / 0,85 + 0,45 = 1,05 (taban
			# 0,83 × 1,3 = 1,08)
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.15, 0, 0.45), false), EMOTE_KALK_SILK)
			tw.tween_property(arm_l, "rotation", _ek(Vector3(-0.15, 0, -0.45), true), EMOTE_KALK_SILK)
			_tw_elbows(tw, -1.55, 0.27)
			tw.tween_property(body, "position:y", body.position.y + 0.03, 0.27)
			if head:
				tw.tween_property(head, "rotation:z", 0.2, 0.27)
			if brows:
				tw.tween_property(brows, "position:y", _brow_y0 + 0.02, 0.27)
			tw.set_parallel(false)
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.1, 0, 0.38), false), 0.1)
			tw.parallel().tween_property(arm_l, "rotation", _ek(Vector3(-0.1, 0, -0.38), true), 0.1)
			for e in [elbow_l, elbow_r]:
				if e:
					tw.parallel().tween_property(e, "rotation:x", -1.4, 0.1)
			tw.parallel().tween_property(body, "position:y", body.position.y + 0.015, 0.1)
			if head:
				tw.parallel().tween_property(head, "rotation:z", 0.12, 0.1)
		"arms_cross":
			# Kol kavuşturma; beklerken bir kez yerleşir (kol biraz kalkıp iner, dirsek sıkışır): tamamen donuk değil
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.55, 0, -0.42), false), 0.45)
			tw.tween_property(arm_l, "rotation", Vector3(-0.62 + _em_j.z, 0, 0.42), 0.45)
			_tw_elbows(tw, -1.75, 0.45)
			if head:
				tw.tween_property(head, "rotation:x", -0.08, 0.45)
			tw.set_parallel(false)
			# Bekleyiş 0,1 sn + bir yerleşme: kilit tabanın (2,53 sn) altında kalır (p6_e15'te iki yerleşmeyle 3,1-3,6 sn)
			tw.tween_interval(0.1)
			tw.tween_property(arm_r, "rotation:x", -0.42 + _em_j.x, 0.45)
			tw.parallel().tween_property(arm_l, "rotation:x", -0.74 + _em_j.z, 0.45)
			tw.parallel().tween_property(body, "rotation:x", 0.04, 0.45)
			tw.tween_property(arm_r, "rotation:x", -0.58 + _em_j.x, 0.45)
			tw.parallel().tween_property(arm_l, "rotation:x", -0.6 + _em_j.z, 0.45)
			tw.parallel().tween_property(body, "rotation:x", -0.01, 0.45)
		"laugh":
			# Göbeğini tutarak güler. Küçük kalkış (omuz 0,35 rad): 0,25 sn
			tw.set_parallel(true)
			tw.tween_property(arm_r, "rotation", _ek(Vector3(-0.35, 0, 0.3), false), EMOTE_KALK_GUL)
			tw.tween_property(arm_l, "rotation", _ek(Vector3(-0.35, 0, -0.3), true), EMOTE_KALK_GUL)
			_tw_elbows(tw, -1.35, 0.25)
			tw.set_parallel(false)
			# Gövde sarsılması 3 × 0,24 sn (eski 5 × 0,18 sn titreşim gibiydi: el ikinci farkı 15 fps'te 10 cm, p10_e15; dört
			# sarsılmayla kilit 1,97-2,27, taban 1,47 × 1,3 = 1,91; mv1)
			for i in 3:
				tw.tween_property(body, "rotation:x", 0.1, 0.12)
				if head and i == 0:
					# Baş ilk sarsılmayla geriye (son sarsılmaya koşutken o adımı 0,12'den 0,3 sn'ye uzatıyordu: kilit +0,18, r4_e30)
					tw.parallel().tween_property(head, "rotation:x", -0.25, 0.24)
				tw.tween_property(body, "rotation:x", -0.03, 0.12)
		"facepalm":
			# El yüze gider (0,45 sn: 0,34 ile hız 1,11'de el tepesi 6,4 m/s, r2_e30; kol 1,2 rad kalkarken dirsek 2 rad katlanır,
			# el yolu ~1 m), baş bir yana döner, el alında biraz kayar (EMOTE_YUZ_KAY). İki kaymayla kilit 2,03-2,10 sn (taban 1,07;
			# mv1)
			tw.tween_property(K, "rotation", _ek(Vector3(-1.2, 0, -0.35 * zs), sol), EMOTE_KALK_YUZ)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -2.1, EMOTE_KALK_YUZ)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.3, EMOTE_KALK_YUZ)
			tw.tween_property(K, "rotation:x", -1.1 + (_em_j.z if sol else _em_j.x), EMOTE_YUZ_KAY)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -1.95, EMOTE_YUZ_KAY)
			if head:
				tw.parallel().tween_property(head, "rotation:y", 0.14, EMOTE_YUZ_KAY)
		"hat":
			# Şapkaya (fese) dokunur: dirsek bükülü, parmaklar siperin kenarına gider, bir an durur, iner. Kol düz yukarı (-2,75)
			# kalkıyordu: kısa kollu modelde omuzdan kopup göğe uzuyordu (Nihat, 1815). Tepede "emote_tepe" (şapka o an çıkar)
			var ik := D != null and not D.has_meta("bos_kol")
			tw.tween_property(K, "rotation", _ek(Vector3(-1.35, 0, -0.2 * zs), sol), EMOTE_KALK_YUZ)
			if D:
				tw.parallel().tween_property(D, "rotation:x", -2.05, EMOTE_KALK_YUZ)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.14, EMOTE_KALK_YUZ)
			if ik:
				tw.parallel().tween_method(_siper_eli.bind(sol), 0.0, 1.0, EMOTE_KALK_YUZ)
			tw.tween_callback(func() -> void: emote_tepe.emit("hat"))
			if ik:
				tw.tween_method(_siper_eli.bind(sol), 1.0, 1.0, 0.4)
				tw.tween_method(_siper_eli.bind(sol), 1.0, 0.0, 0.45)
				# Kol bu arada göğsün önünden iner: kalkık kalınca dönüşte yana savruluyordu
				tw.parallel().tween_property(K, "rotation", _ek(Vector3(-0.3, 0, -0.12 * zs), sol), 0.45)
				tw.parallel().tween_property(D, "rotation:x", -1.1, 0.45)
			else:
				tw.tween_interval(0.4)
			if head:
				tw.parallel().tween_property(head, "rotation:x", 0.0, 0.4)
		"think":
			# Düşünme: el çeneye gider (üst kol önde-içte, dirsek tam bükük), öbür kol göğsün önünden dirseği tutar
			var O: Node3D = arm_r if sol else arm_l
			var OD: Node3D = elbow_r if sol else elbow_l
			tw.set_parallel(true)
			tw.tween_property(K, "rotation", _ek(Vector3(-1.0, 0, -0.42 * zs), sol), 0.5)
			if D:
				tw.tween_property(D, "rotation:x", -2.35, 0.5)
			tw.tween_property(O, "rotation", _ek(Vector3(-0.45, 0, 0.32 * zs), not sol), 0.5)
			if OD:
				tw.tween_property(OD, "rotation:x", -1.65, 0.5)
			if head:
				tw.tween_property(head, "rotation", Vector3(0.08, 0.0, 0.12 * zs), 0.5)
			tw.set_parallel(false)
			# Bir ovuşturma (0,15 + 0,15): iki ovuşturmayla kilit 2,7 sn (taban 1,53; p6_e15), 0,2 + 0,2 ile hız 0,91'de 2,0 sn
			# (r4_e30). Kalkış 0,5 (0,4 ile hız 1,12'de el tepesi 5,4 m/s, r2_e30)
			tw.tween_property(D if D else K, "rotation:x", -2.12 if D else -0.92, 0.15)
			if head:
				tw.parallel().tween_property(head, "rotation:y", 0.08 * zs, 0.15)
			tw.tween_property(D if D else K, "rotation:x", -2.35 if D else -1.0, 0.15)
			if head:
				tw.parallel().tween_property(head, "rotation:y", -0.04 * zs, 0.15)
		"stamp":
			# Vuruş: kol göğüs hizasına kalkar (SINE, EMOTE_KALK: hız 1,15'te 0,29 sn), hızla bele iner, bir an durur; sonra dönüş.
			# Başın üstüne kalkıyordu; belli bir yere basılacaksa Person.stamp(hedef) ya da ElEsya.bas
			tw.tween_property(arm_r, "rotation", Vector3(-1.4, 0, -0.1), EMOTE_KALK)
			tw.tween_property(arm_r, "rotation:x", -0.6, 0.1).set_ease(Tween.EASE_IN)
			tw.tween_interval(0.2)
		_:
			return false
	return true


## Hareket sırasında elde küçük bir eşya: "cup" (bardak), "bite" (lokma), "paper" (kâğıt), "pen" (kalem).
## Eline bir eşya alır ve inceler (Fatih'e gösterilen eşyalar, okunan mektup): kol kalkar, baş eşyaya eğilir,
## eşya elde yavaşça döner; read: mektup gibi yüzünün önünde düz tutulur. release_item() bırakır.
var _held: Node3D
var _held_tw: Tween
## Elde okunan (read): GDeri modelin iki elini kitabın iki kenarına götürür (0.99.138)
var _held_read := false


## Gözler bir süre kapalı kalır (flaş patlarken gözünü kapatan).
func shut_eyes(sec: float) -> void:
	_eyes_shut = sec
	if eyes:
		eyes.scale.y = 0.06


## Gösterilen eşyanın gövdeye göre dikliği (1: dik, 0: ön kolun uzantısı; kolu kullanan tepkide 0'a iner). Kullanılan alet
## (modelde "on_kol" metası: kaşık) hep ön kolun uzantısındadır: dik tutulan uzun kaşık elden aşağı sarkıyordu (10z)
var _held_dik := 1.0
var _held_on_kol := false

## W19M onarım (Ö4): eldeki eşya düğümünün Rig'in her karede yazdığı yerel dönüşü (gövdeye dik, _held_dik kadar). Person
## receive_from tutuşa kaymayı buna götürür: hold_item'ın birim dönüşüne gidip bitince Rig onu tek karede 107° dikiyordu
## (stüdyo vp1, telefon Fatih'in elinde). GDERI_DIKDEVIR0=1: uzatan verende eşya eskisi gibi ön kola yatar
static var DIK_DEVIR := not OS.has_environment("GDERI_DIKDEVIR0")

## W19M onarım (Ö4): dik ile ön kol uzantısı arası geçiş (_held_dik) ağırlıkta delta × 5 hızla gidiyordu: açı büyükken
## (110°) 1/8 sn'lik karede eşya 65° dönüyordu (oyun r12n3 f463-464: Fatih formu alıp konuşma jestine geçince 64,7° + 45,5°;
## mv1 s12n f466: 77,5°). Geçiş açısal hızla da sınırlı: en çok DIK_ACI_HIZ × dt (rad) ve kare başı DIK_KARE_EN.
## 6 rad/s: 60 fps'te 110° 0,32 sn (eskisi 0,2 sn; Kadri'nin kaşığı gibi elden uzaklaşma kısa kalır). GDERI_DIKHIZ0=1: eski
const DIK_ACI_HIZ := 6.0
## Kare başı en çok (rad; 11,5°): kolun kendi dönüşü üstüne biner (r12n4 f315: uzatan iç oğlanının kolu kalkarken 13° + 2,3°)
const DIK_KARE_EN := 0.2
static var DIK_SINIR := not OS.has_environment("GDERI_DIKHIZ0")


## Dik dönüşün tam açısı (rad): ön kol uzantısından gövdeye dik duruşa
func held_dik_aci() -> float:
	if _held == null or not is_instance_valid(_held) or body == null:
		return 0.0
	var par := _held.get_parent() as Node3D
	if par == null:
		return 0.0
	var a := (par.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()).get_rotation_quaternion().get_angle()
	return minf(a, TAU - a)


func held_basis() -> Basis:
	if _held == null or not is_instance_valid(_held) or body == null:
		return Basis.IDENTITY
	var par := _held.get_parent() as Node3D
	if par == null:
		return Basis.IDENTITY
	var qd := (par.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()).get_rotation_quaternion()
	return Basis(Quaternion.IDENTITY.slerp(qd, _held_dik))


## W19M onarım (Ö4): elden ele alınan kavranan eşya (Person.receive_from) devirdeki dünya dönüşünden (meta "devir_q", her
## ilerleyişte güncellenir) dik dönüşüne (held_basis) kare başı en çok DEVIR_ACI_HIZ × dt (ve DEVIR_KARE_EN) döner; sınır ilk
## DEVIR_ACI_ISIN'da açılır. ilerle=false: yalnız son dönüşünde tutulur (GDeri karenin sonunda ilerletir: kol tween'i Rig'den
## sonra dirseği döndürünce eşya o kadar fazladan dönüyordu, stüdyo vp5 kare başı 22°). Varınca meta kalkar
func _devir_don(delta: float, ilerle: bool) -> void:
	if _held == null or not is_instance_valid(_held) or not _held.has_meta("devir_q"):
		return
	var par := _held.get_parent() as Node3D
	if par == null:
		return
	var pq := par.global_basis.orthonormalized().get_rotation_quaternion()
	var ls := _held.basis.get_scale()
	var q0: Quaternion = _held.get_meta("devir_q")
	if not ilerle:
		_held.basis = Basis(pq.inverse() * q0).scaled(ls)
		return
	var t := float(_held.get_meta("devir_t", 0.0)) + delta
	_held.set_meta("devir_t", t)
	if t < 0.0:
		# W19M onarım 3 (Person.DEVIR_YAKLAS): alanın eli tutuşa yaklaşırken eşya devirdeki dönüşünde durur
		_held.basis = Basis(pq.inverse() * q0).scaled(ls)
		return
	var hb := held_basis()
	var qx := (pq * hb.get_rotation_quaternion()).normalized()
	var aci := q0.angle_to(qx)
	var en := minf(Person.DEVIR_ACI_HIZ * maxf(delta, 1.0 / 120.0), Person.DEVIR_KARE_EN) * clampf(t / Person.DEVIR_ACI_ISIN, 0.15, 1.0)
	if aci <= en:
		_held.remove_meta("devir_q")
		_held.remove_meta("devir_t")
		_held.basis = hb.scaled(ls)
		if _held_tw != null and _held_tw.is_valid() and not _held_tw.is_running():
			_held_tw.play()
		return
	var qn := q0.slerp(qx, en / aci)
	_held.basis = Basis(pq.inverse() * qn).scaled(ls)
	_held.set_meta("devir_q", qn)


## W20 FX-E (#6, 12 Nihat formu gösterir): gösterilen eşyayı tutan kol konuşurken kilitliydi (hold_item'ın tutuş pozu, lock):
## el ve kâğıt 12 karelik şeritte kıpırtısız, konuşan kişinin canlı jestli gövdesinde donuk duruyordu. Gerçekte kâğıdı
## gösteren konuşurken onu söze eşlik eden küçük vuruşlarla oynatır (birkaç cm, 0,5-1 Hz). Tutuş düğümü (dirseğe bağlı;
## GDeri el kâğıdı ondan kavrar, kâğıt çizilen elle gider) konuşurken düşük frekanslı birkaç sinüsün toplamı kadar kayar
## (kişiye göre evre; ağırlık KE_GECIS'te açılıp kapanır). Okunan (iki el), devirde kayan, yere konan eşyaya dokunmaz.
## GDERI_FXE0=1 / GDERI_FXEKONUS0=1: eski yol
static var FXE_KONUS_ESYA := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEKONUS0")
const KE_GECIS := 0.45
const KE_GENLIK := Vector3(0.012, 0.022, 0.014)
var _ke_w := 0.0
var _ke_t := 0.0

func _konus_esya(delta: float, talking: bool) -> void:
	var m: Node = _held.get_child(0) if _held.get_child_count() > 0 else null
	var serbest: bool = not (_held.has_meta("devir_q") or _held.has_meta("devir_kay") or _held.has_meta("gd_devir") \
			or _held.has_meta("fxe_koy") or (m != null and m.has_meta("gd_devir")) or not _held.has_meta("rig_taban") \
			or (owner != null and owner.get("_devir_veren") == true))
	var w0 := _ke_w
	_ke_w = move_toward(_ke_w, 1.0 if talking and serbest else 0.0, delta / KE_GECIS)
	if not serbest or (w0 <= 0.0 and _ke_w <= 0.0):
		return
	_ke_t += delta
	var ph := float(Evre.no(owner) % 997) * 0.37 if owner != null else 0.0
	var t := _ke_t
	var o := Vector3(sin(t * 1.9 + ph), sin(t * 2.7 + ph * 1.3) * 0.6 + sin(t * 1.15 + ph * 0.7) * 0.4,
		sin(t * 1.5 + ph * 0.5)) * KE_GENLIK * smoothstep(0.0, 1.0, _ke_w)
	_held.position = (_held.get_meta("rig_taban") as Vector3) + o


var uzandi := -100000      # elin son uzandığı an (ms; Stage.reach, Person.reach_to): ElEsya.alinir


## Eline alır: oyuncunun önündeyse eşya boş elde belirmez, durduğu yerden ya da kuşaktan çıkar (ElEsya); değilse hemen (tut_ham)
func hold_item(model: Node3D, read := false, spin := true) -> void:
	if ElEsya.canli(self) and ElEsya.alinir(self, model):
		ElEsya.al(owner as Person, model, read, spin)
	else:
		var bel := not owner is Person and ElEsya.alinir(self, model)
		tut_ham(model, read, spin)
		if bel:
			ElEsya._basit_al(self, model)


func tut_ham(model: Node3D, read := false, spin := true) -> void:
	birak_ham()
	_held_on_kol = model.has_meta("on_kol")
	_held_dik = 0.0 if _held_on_kol else 1.0
	if elbow_r == null or arm_r == null or not owner.is_inside_tree():
		return
	lock += 1
	var n := Node3D.new()
	elbow_r.add_child(n)
	# Okurken kitap göğüs hizasında, yüzden bir karış önde, okuyana doğru eğik (eskiden el yüze kadar kalkıyordu:
	# kısa kollu çocukta kitap yüzün içine giriyordu, Edirne kütüphanesi)
	n.position = Vector3(0, -0.3, 0.16) if read else Vector3(0, -0.3, 0.1)
	n.set_meta("rig_taban", n.position)      # W20 FX-E: konuşurken kayan gösterilen eşyanın dayanağı (_konus_esya)
	_ke_w = 0.0
	if model.get_parent():
		model.get_parent().remove_child(model)
	n.add_child(model)
	model.position = Vector3.ZERO
	model.rotation = Vector3(deg_to_rad(-55), 0, 0) if read else Vector3.ZERO
	_held = n
	_held_read = read
	hold_yokla()
	var tw := owner.create_tween().set_parallel(true)
	# Okurken kol yarıya kalkar, ön kol yatay: kitap göğüs hizasında (kol -1,2'ye kalkınca kitap yine çeneyi örtüyordu)
	# Gösterirken de göğüs hizası (0.99.141 Fable: kol -1,15'te gösterilen kâğıt yüzü kapatıyordu)
	tw.tween_property(arm_r, "rotation", Vector3(-0.8 if read else -0.9, 0, -0.35), 0.35)
	tw.tween_property(elbow_r, "rotation:x", -0.95, 0.35)
	# Okuyan kâğıda bakar: baş yalnız eğilirse eşyadan önceki bakınmanın (±0,45 rad) ya da oyuncuya bakışın yanlığında
	# kalıyordu (elde eşya varken lock > 0, update başı yönetmez). inceleme15 10a_nihat_oku_1on34: baş yana, kameraya dönük
	if head:
		if read:
			tw.tween_property(head, "rotation", Vector3(0.42, 0.0, 0.0), 0.35)
		else:
			tw.tween_property(head, "rotation:x", 0.28, 0.35)
	if not read and spin:
		_held_tw = owner.create_tween().set_loops()
		_held_tw.tween_property(model, "rotation:y", TAU, 4.5).from(0.0)


## Bırakır: küçük eşya oyuncunun önünde kuşağa iner (ElEsya.cebe), sonra silinir; değilse hemen (birak_ham)
func release_item() -> void:
	if _held != null and not ElEsya.cebe(self):
		birak_ham()


func birak_ham() -> void:
	if _held == null:
		return
	if _held_tw and _held_tw.is_valid():
		_held_tw.kill()
	_held_tw = null
	if is_instance_valid(_held):
		_held.queue_free()
	hold_yokla()
	_held = null
	_held_read = false
	lock = maxi(0, lock - 1)
	if not _birak0:
		_birak_w = 0.0


## W19 k23 (o2): Rig eldeki eşyayı (_holding) 12 karede bir sayar (extremities). Dirseğe eşya ekleyen ya da çıkaran yollar
## (hold_item, release_item, hareketin el eşyası _hand_prop ve _prop_kaldir) sayımı bir sonraki extremities'e çeker: eskiden
## hold_item'dan sonra 1-12 kare GDeri modelin elini eşyaya götürmüyordu (eşya gizli bebeğin elinde, model eli başka yerde:
## eşya o arada havada); bırakınca da boş el aynı kadar tutuşta kalıyordu. Silinmeyi bekleyen (queue_free) çocuk sayılmaz:
## aynı karede yapılan sayım onu tutulan saymasın. ŞİMDİLİK KAPALI (GDERI_YOKLA1=1 açar): açıkken K1 geçiş karışımı (_kay_w) her
## hold_item'da hemen başlıyor ve karışımda eşyası taşınmayan yollarda (gösterilen yaprak, devir, tepsi, okunan) el eşyadan
## denetime açık karede 2-9 cm ayrılabiliyor (12:nihat iç oğlanı f=110), 12:nihat'ta LOOKAUDIT raw (walk) 6/10 koşuda çıkıyor
## (kapalıyken 0/8); bu yollar W20 FX-E'de (elden ele, eşya) birlikte ele alınacak
## W20 FX-E: VARSAYILAN AÇIK. LOOKAUDIT'in YOKLA ile ilgisi yok: kökü otomatik testte iç oğlanının ışınlanması (OtagHall.page_walk
## FXE_ISIN); kapalıyken de çıkıyor (FXE0 1/2, varsayılan 1/2 koşu). Karışımda eşyası taşınmayan yassı tepsi ve gösterilen
## yaprak artık D ile taşınıyor (GDeri FXE_KAY_TUM); YOKLA açık 12:nihat ×6, 10a, 23, 3 izlerinde (FXEHER, her kare, denetim
## koşulları) eşik üstü ayrılma 0. GDERI_FXE0=1 ya da GDERI_YOKLA0=1: kapalı (eski)
static var HOLD_YOKLA := OS.has_environment("GDERI_YOKLA1") \
		or (not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_YOKLA0"))

## W20 FX-E onarım (3 Hikmet, çürütücü engel): bırakma tween'de olur (extremities bu kare çalışmıştır): _holding bir kare daha
## true kalıyor, GDeri boşalan eli eşyanın yerine gizli bebeğin eline götürüyordu (tek karede bilek 26,5 cm, parmak ucu 51 cm).
## Boşalan el aynı karede boş sayılır (yalnız true -> false; alışta sayım eskisi gibi extremities'te).
## GDERI_FX3E0=1 / GDERI_FX3EBIRAK0=1: eski
static var FX3E_BIRAK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EBIRAK0")

func hold_yokla() -> void:
	if HOLD_YOKLA:
		_hold_check = 0
		if FX3E_BIRAK and _ext_ready:
			for side in 2:
				if _holding[side] and not _el_dolu(side):
					_holding[side] = false


## Ön koldaki eşyayı gösterir ya da gizler (nöbetçi yayını bırakıp kılıcını çeker, sonra yayına döner): el aynı karede haberdar olur.
## Gösterilen eşya kolun son çocuğu olur: GDeri tuttuğunu son çocuk değişince arıyor, görünürlük değişince eski eşyanın kabzasında kalıyordu
func elde_goster(e: Node3D, acik: bool) -> void:
	e.visible = acik
	if acik and e.get_parent() != null and (e.get_parent() == elbow_l or e.get_parent() == elbow_r):
		e.get_parent().move_child(e, -1)
	hold_yokla()


## GÖNDER DİK: asa, sancak, mızrak, meşale ön kola bağlıdır; kol jestle ya da tepkiyle kalkınca gönder baş aşağı dönüyordu (10h
## elçisinin beyaz bayrağı ayağının dibindeydi). Yalnız hold_item eşyası (_held) dolu sayılıyordu. Eli dolu kol konuşma jestine,
## dik eşya tutan kol tepkiye ve sohbet duruşuna katılmaz; öbür el anlatır. GDERI_DOLUEL0=1: eskisi
static var _doluel0 := OS.has_environment("GDERI_DOLUEL0")
var dik_kilit := 0      # süren tepkilerden dolu kola dokunmayanlar (GDeri._dinlen: bu kilitte meşale dik durmayı sürdürür)
const DIK_ESYA := ["spear", "rod", "torch", "axe", "pick", "sap", "sopa"]
const DIK_SERBEST := ["swing", "stamp", "sip", "sip_su", "eat", "sniff"]      # eldekiyle yapılan ya da boş eli kendi seçen

## HAÇ ÇIKARMA: kişinin kendi SAĞ eli (bebeğin arm_l'si; kişi +Z'ye bakar) alnına, göğsüne, sonra Ortodoks sırasıyla sağ omzuna, sol
## omzuna değer. Eski tween sol koldaydı ve el orta çizgiye hiç varmıyordu (7 Niko). Yerler modelin baş kemiğine göre
const HAC_SN := 2.1
const HAC_AN := [0.0, 0.24, 0.31, 0.47, 0.53, 0.69, 0.74, 0.92, 1.0]      # varış ve bekleyiş anları (0–1)
static var HAC_YER := [Vector3(0.0, 0.06, 0.2), Vector3(0.0, -0.36, 0.24), Vector3(-0.13, -0.2, 0.2), Vector3(0.12, -0.2, 0.22)]
var _hac_n: Array = []

func _hac(t: float) -> void:
	if arm_l == null or elbow_l == null:
		return
	if _hac_n.is_empty() or t <= 0.0:
		var gd := owner.get_node_or_null("GDeri")
		var bas := head.global_position if head else arm_l.global_position + Vector3(0, 0.15, 0)
		var el := _em_bebek_el(elbow_l)
		if gd != null and gd.has_method("giyili") and gd.giyili():
			var sk := gd.get("skel") as Skeleton3D
			var bi := sk.find_bone("Head") if sk else -1
			if bi >= 0:
				bas = sk.global_transform * sk.get_bone_global_pose(bi).origin
			var av: Array = gd.avuc("l")
			if (av[1] as Vector3).is_finite():
				el = av[1]
		_hac_n = [owner.to_local(el)]
		for y: Vector3 in HAC_YER:
			_hac_n.append(owner.to_local(bas) + y)
	var p: Vector3 = _hac_n[4]
	for i in 4:
		var a: float = HAC_AN[i * 2]
		var b: float = HAC_AN[i * 2 + 1]
		if t < b:
			var u := smoothstep(a, b, t)
			p = (_hac_n[i] as Vector3).lerp(_hac_n[i + 1], u) + Vector3(0, 0, (0.1 if i == 0 else 0.03) * sin(PI * u))
			break
		elif t < float(HAC_AN[i * 2 + 2]):
			p = _hac_n[i + 1]
			break
	_el_uzan_m(arm_l, elbow_l, p, 1.0)


func _dik_tutar(side: int) -> bool:
	var el := elbow_l if side == 0 else elbow_r
	if _doluel0 or el == null:
		return false
	for c in el.get_children():
		if c is Node3D and (c as Node3D).visible and not c.is_queued_for_deletion() \
				and (c.has_meta("tool_kind") or str(c.get_meta("esya_tur", "")) in DIK_ESYA):
			return true
	return false


func _yedek_kol(k: Node3D, liste: Array[Node3D]) -> Node3D:
	if k == null:
		return null
	var b := Node3D.new()
	b.name = "BosKol"
	b.set_meta("bos_kol", true)
	body.add_child(b)
	b.rotation = k.rotation
	liste.append(b)
	return b


func _el_dolu(side: int) -> bool:
	var el := elbow_l if side == 0 else elbow_r
	if el == null:
		return false
	for c in el.get_children():
		if c != _wrists[side] and c is Node3D and String(c.name) != "Baked" and (c as Node3D).visible and not c.has_meta("not_held") \
				and not c.is_queued_for_deletion():
			return true
	return false


## G38: hareketin el eşyası (yudum bardağı, telefon, uzatılan ya da okunan kâğıt, kalem) ön kola sabit bağlıydı ve kavrama
## tablosunda adı yoktu: ön kol kalkınca bardak yan yatıyor, telefon ve kâğıt açık avucun yanında duruyordu. Eşya artık gövdeye göre
## duruşunda tutulur (bardak dik; telefonun ekranı ve okunan kâğıt yüze; uzatılan kâğıt karşıya; kalemin ucu aşağıya) ve el onu
## kavrama tablosundan tutar. GDERI_JESTESYA0=1: eskisi
static var JESTESYA := not OS.has_environment("GDERI_JESTESYA0") and not OS.has_environment("GDERI_ESYA380")
const JEST_ESYA := {"cup": ["duz", 0.0], "bite": ["lokma", 0.0], "phone": ["duz", -32.0], "paper": ["duz", 0.0],
	"paper_oku": ["duz", 40.0], "pen": ["kalem", 73.0], "su": ["duz", 0.0]}
var _jest_esya: Node3D
var _jest_dik := Basis.IDENTITY


## 1977 ve sonrasının kişisi mi: zaman yolcuları ya da Büro, garaj, 2026 ve 1977 sahnelerinin insanları
func _yeni_cag() -> bool:
	var o: Node = body
	while o != null:
		if o.is_class("Node3D") and str(o.get_meta("spk", "")) in ["SPK_NIHAT", "SPK_HIKMET", "SPK_TOLGA"]:
			return true
		var b: Script = o.get_script()
		if b != null and b.resource_path.get_file() in ["hikmet.gd", "player.gd", "bureau.gd", "garage.gd", "monday.gd", "hardware_store.gd", "street1977.gd", "dugun.gd"]:
			return true
		o = o.get_parent()
	return false


## Hareketin el eşyası (_hand_prop) hareket bitince kalkar; sayım hemen yenilenir (hold_yokla)
func _prop_kaldir(n) -> void:
	if is_instance_valid(n):
		(n as Node).queue_free()
	hold_yokla()


func _hand_prop(kind: String, sol := false) -> Node3D:
	# Bir el iki şey tutmaz: elde eşya (hold_item) varken hareketin kâğıdı/bardağı açılmaz (0.99.144: 12'de Nihat formu
	# gösterirken konuşma hareketi "offer" ikinci bir kâğıt açıyordu; o kâğıt gizli bebeğin elinde havada duruyordu)
	if kind == "" or elbow_r == null or elbow_r.has_meta("bos_kol") or _held != null or (_el_dolu(1) and not sol):      # asa, sancak, testi: _held sayılmaz ama el doludur
		return null
	var n := Node3D.new()
	(elbow_l if sol else elbow_r).add_child(n)
	hold_yokla()
	n.position = Vector3(0, -0.29, 0.04)
	if JESTESYA and JEST_ESYA.has(kind):
		var je: Array = JEST_ESYA[kind]
		n.set_meta("esya_tur", je[0])
		_jest_esya = n
		_jest_dik = Basis(Vector3.RIGHT, deg_to_rad(float(je[1])))
	match kind:
		"cup":
			# İnce belli çay bardağı: tabak, tavşan kanı çay, cam
			Props.cyl(n, 0.05, 0.008, Vector3(0, -0.05, 0), Color("f0ece4"), Vector3.ZERO, 12)
			Props.cyl(n, 0.024, 0.075, Vector3(0, -0.01, 0), Color("a0301a"), Vector3.ZERO, 10, 0.02)
			var glass := Props.cyl(n, 0.028, 0.09, Vector3(0, -0.005, 0), Color(1, 1, 1, 0.3), Vector3.ZERO, 12, 0.022)
			glass.material_override = Props.mat(Color(0.92, 0.96, 1.0, 0.3), 0.0, true, "", false)
			EsyaModel.k38(n, "esya_cay_bardagi", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0)})
		"su":
			Props.cyl(n, 0.034, 0.09, Vector3(0, -0.01, 0), Color("a8643c"), Vector3.ZERO, 12, 0.03)
			EsyaModel.k38_el(n, "kil_bardak")
		"bite":
			Props.ball(n, 0.025, Vector3.ZERO, Color("d9b98a"), Vector3.ONE, 6)
			EsyaModel.k38_el(n, "lokma")
		"phone":
			Props.box(n, Vector3(0.075, 0.012, 0.15), Vector3(0, -0.02, 0.05), Color("1d1f24"), Vector3(-25, 0, 0))
			var scr := Props.box(n, Vector3(0.065, 0.004, 0.13), Vector3(0, -0.012, 0.05), Color("dff4ff"), Vector3(-25, 0, 0), 2.5)
			scr.material_override = Props.mat(Color("dff4ff"), 2.5, false, "", false)
			scr.name = "Ekran"
			# Telefon: ekran üstte (ilkelin eğimi), üst ucu öne; parlayan ekran yüzü kalır
			var eg := Basis(Vector3.RIGHT, deg_to_rad(-25))
			EsyaModel.k38(n, "esya_telefon", {"e": [Vector3(0, 0, -1), Vector3(sin(deg_to_rad(25)), cos(deg_to_rad(25)), 0)], "k": Vector3(0, 0, 1), "y": "merkez", "keep": ["Ekran"]})
			var gl := OmniLight3D.new()
			gl.position = Vector3(0, 0.08, 0.1)
			gl.light_color = Color("cfe8ff")
			gl.light_energy = 1.8
			gl.omni_range = 1.4
			n.add_child(gl)
		"paper", "paper_oku":
			if JESTESYA:
				# Yaprak dik (yazısı +Z'de, karşıdakine); okunurken arkası dönük ve üstü öne yatık: yazısı okuyanın yüzüne
				var dk := Basis(Vector3.UP, PI if kind == "paper_oku" else 0.0)
				Props.box(n, Vector3(0.2, 0.26, 0.004), Vector3(0, 0.1, 0.02), Color("efe6cf"))
				EsyaModel.k38_el(n, "not_yapragi", Transform3D(dk, Vector3(0, 0.1, 0.02)))
				return n
			Props.box(n, Vector3(0.2, 0.004, 0.26), Vector3(0, -0.02, 0.1), Color("efe6cf"))
			EsyaModel.k38_el(n, "not_yapragi", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.02, 0.1)))
		"pen" when not _yeni_cag():
			# 1444 ve 1453'te kamış kalem (şehzade ve kâtipler dolma kalemle yazıyordu); ucu -Y'de, dolma kalemle aynı yöne yatar
			var kd := Basis(Vector3.RIGHT, deg_to_rad(-20))
			Props.cyl(n, 0.0015, 0.16, Vector3(0, -0.02, 0.03), Color("6a4a2c"), Vector3(-20, 0, 0), 6, 0.005)
			EsyaModel.k38_el(n, "kamis_kalem", Transform3D(kd, Vector3(0, -0.02, 0.03)))
		"pen":
			Props.cyl(n, 0.006, 0.14, Vector3(0, -0.02, 0.03), Color("2a2a30"), Vector3(70, 0, 0), 5)
			EsyaModel.k38_el(n, "dolma_kalem", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70)), Vector3(0, -0.02, 0.03)))
	return n


func _tw_elbows(tw: Tween, a: float, t: float) -> void:
	for e in [elbow_l, elbow_r]:
		if e:
			tw.tween_property(e, "rotation:x", a, t)


## İki kemikli kol IK'si: avucu (dirseğin "hand" meta'sı, CharKit.arm) dünyadaki `target` noktasına götürür, dirseği
## `pole` (dünya yönü) tarafına büker. Omuz (arm) ve dirsek (elbow) dönüşlerini yazar; ulaşılamayan hedefe kol düz
## uzanır. Döner: avucun hedefe kalan uzaklığı (m).
static func reach(arm: Node3D, elbow: Node3D, target: Vector3, pole: Vector3) -> float:
	var up_len := -elbow.position.y
	var h: Vector3 = elbow.get_meta("hand", Vector3(0, -up_len - 0.01, 0.01))
	var hl := h.length()
	var sc := arm.global_transform.basis.get_scale().x
	var sh := arm.global_position
	var to := target - sh
	var want := to.length() / maxf(sc, 0.001)
	var d := clampf(want, absf(up_len - hl) + 0.02, up_len + hl - 0.001)
	# Dirsek açısı (kosinüs teoremi; avuç önkol ekseninden biraz önde: psi)
	var c := clampf((up_len * up_len + hl * hl - d * d) / (2.0 * up_len * hl), -1.0, 1.0)
	var th := clampf(acos(c) - atan2(h.z, h.y), -2.6, 0.0)
	# Kolun kendi çerçevesinde avuç ve dirseğin yeri: omuz → avuç yönü (a1), dirseğin o çizgiden sapışı (a2)
	var p := Vector3(0, -up_len, 0) + Basis(Vector3.RIGHT, th) * h
	var a1 := p.normalized()
	var e := Vector3(0, -up_len, 0)
	var a2 := e - a1 * e.dot(a1)
	a2 = a2.normalized() if a2.length() > 0.0001 else Vector3(0, -a1.z, a1.y).normalized()
	# Dünyada: omuz → hedef (b1), dirsek pole tarafına (b2)
	var b1 := to.normalized() if to.length() > 0.0001 else -arm.global_transform.basis.y.normalized()
	var n := pole - b1 * pole.dot(b1)
	if n.length() < 0.0001:
		n = b1.cross(Vector3.RIGHT if absf(b1.x) < 0.9 else Vector3.UP)
	var b2 := n.normalized()
	var r := Basis(b1, b2, b1.cross(b2)) * Basis(a1, a2, a1.cross(a2)).transposed()
	var par := arm.get_parent() as Node3D
	var pb := par.global_transform.basis.orthonormalized() if par else Basis()
	arm.basis = pb.inverse() * r
	elbow.rotation = Vector3(th, 0, 0)
	return absf(want - p.length()) * sc

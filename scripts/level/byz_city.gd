class_name ByzCity
extends Node3D
## Bölüm 6b: Konstantinopolis, surların içi, 23 Nisan 1453 (GDD §9.4).
## Deniz kapısından çıkan taş cadde bir meydana açılır. Meydanın kuzeyinde Logothetes'in
## kançılaryası: koridor boyunca yedi oda, yedi memur, yedi mühür (Bizans Labirenti).
## Doğuda kara surları ve Giustiniani, batıda saray avlusu ve İmparator. Güneydoğuda
## beyaz bayrakla çıkılacak kapı.

const OfisKit := preload("res://scripts/level/ofis.gd")
const MUTFAK := preload("res://scripts/level/mutfak.gd")
const MOLOZ := preload("res://scripts/level/moloz.gd")
const DONANMA := preload("res://scripts/level/donanma.gd")
const GREEK := ["Α", "Β", "Γ", "Δ", "Ε", "Ζ", "Η"]
const START := Vector3(0.0, 0.0, 12.0)
const CELL_START := Vector3(-19.4, 0.0, -26.0)     # hücrenin içi (Bölüm 6: zindan)
const NIKO_CELL := Vector3(-15.8, 0.0, -26.0)      # parmaklı kapının önü
const NIKO_POS := Vector3(1.5, 0.0, -27.0)
const HALL_Z0 := -30.0          # kançılarya ön duvarı
const ROOM_Z0 := -32.5
const ROOM_Z1 := -40.0
const ROOM_W := 4.0
const GIUST_POS := Vector3(26.0, 0.0, -14.0)
const EMPEROR_POS := Vector3(-27.0, 0.0, -14.0)
const EXIT_POS := Vector3(33.0, 0.0, 5.5)

var clerks: Array[Person] = []
var with_cell := false        # yalnız Bölüm 6 kurar: kançılaryanın batısında zindan hücresi
var niko: Person
var nihat: Person
var giustiniani: Person
var emperor: Person
var lights: Array = []
## Nihat'ın uçarak gideceği yerler (yerel): [[id, konum, yarıçap], ...]
var landmarks: Array = []
var _t := 0.0
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _sun: DirectionalLight3D
var _we: WorldEnvironment        # F2: ışık kiti saat değişince bunu yeniden yazar
var _disk: Node
var _cypress_spots: Array[Vector4] = []
## Tek harita: hub iki bölgeye bölünür. "walls": sokak, kançılarya, saray, iç sur ve Romanos Kapısı (kara surlarının
## gerçek yerinde); "aya": Ayasofya, meydanı ve yolu (Ayasofya'nın gerçek yerinde); "all": eski bileşik sahne ve kendi
## panoraması (uçuşlu Bölüm 7, fragman). Parça ayrımı yerel z −45 civarı.
var part := "walls"
var world: SiegeField
## TAŞIMA-10: yeni hub suru (SurHub: yeni surun Romanos kesimi; bölüm 6b, 7b, 10h, 12b). Karar _ready'de sahnedeki bölümden
## (SurHub.sahnede: listede ve `--eskisur` istenmemiş); öbür bölümler ve far_hub eski kutu suru kurar.
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
const BizansIc := preload("res://scripts/world/ist/bizans_ic_kit.gd")      # F2: Blender'da modellenmiş saray (yoksa eski görünüş)
var sur_yeni := false
## G23: uzak hub eski dünyada yeni kalemli surun içinde (SiegeField.yeni_kalem): kutu iç sur, kuleler, mazgallar ve süslü
## kapı kurulmaz (iç suru SiegeField kesintisiz kurar); döşeme iç surun şehir yüzünde biter. İskele ve nöbet yeri kalır.
var eski_yeni := false
var sur_hub: Dictionary = {}

## G22 — BÖLÜNMÜŞ HUB (docs/_ajan/gorev/G22_saray.md). Sahibin kararı: Romanos Kapısı'nın ardında yalnız Giustiniani'nin yeri
## ve kapı kalır; saray avlusu, kançılarya, meydan, cadde ve evleri ~430 m içeri (SurHub.SARAY_OFS, G21'in Lykos şeridinin
## ötesi) taşınır. İç grubun yereli bugünkü hub yereliyle AYNIDIR (START, EMPEROR_POS, HALL_Z0, clerk_x… değişmez): iç
## grup `saray_kok` düğümünde kurulur, düğüm hub yerelinde saray_ofs()'ta durur (döndürülmez). Sur parçası (iç sur, kapı,
## Giustiniani'nin iskelesi, nöbet yeri) ByzCity'nin kendisinde, bugünkü yerinde. Bölme çizgisi yerel x BOLME_X.
## Anahtar bölüm başına (BOLUNEN; `--saray-eski` hepsini eski bileşik düzene döndürür); uzak hub (far_hub, IstSehir)
## her zaman bölünmüş. ic_merkez: iç ağırlıklı bölümlerde (IC_MERKEZ) kök _ready'nin sonunda −saray_ofs() ötelenir: iç
## grup sahne kökenine gelir, bölümlerin yerel sabitleri (START, ROOF_BOUNDS, PERCHES[0..3]…) aynen çalışır; sur tarafı
## (GIUST_POS, EXIT_POS) `city.to_global(...)` ister.
const BOLUNEN := ["6", "7", "10h", "12b", "13", "23", "24"]
const IC_MERKEZ := ["6", "7", "13", "23", "24"]
const BOLME_X := 18.0
## İç grubun yerel dikdörtgeni (saray_kok yereli = bugünkü hub yereli) ve sur parçasınınki (hub yereli)
const IC_RECT := Rect2(-46.0, -48.0, 46.0 + BOLME_X, 70.0)
const SUR_RECT := Rect2(BOLME_X, -48.0, 38.0 - BOLME_X, 70.0)
## YAYA-1: dolaşan halka kapalı tören/konuşma alanları (Dressing "yaya_yok": orada doğmaz, içinden geçmez; süs eşyası aynı).
## HUZUR_AVLU (iç mahalle yereli): taht, revak, muhafız ve erkân sıraları, heyet, konsey masası; doğu ucu x −12,5 (kuzey-güney
## sokağı x −12'de, avlunun iki yanı z −24 ve −4'te açık kalır). KAPI_ONU (hub yereli): çıkış kapısının önü (10h heyetin
## girişi, vedalar). Bölüm kendi alanını `yaya_yok`a ekler (add_child'dan önce; 24'ün alay yolu). Giustiniani'nin yeri
## listede yok: çevresinde yürüyüş düğümü yok, oraya kimse giremiyor (tests/_cevre/yaya_kontrol alan=giust)
const HUZUR_AVLU := Rect2(-33.0, -23.5, 20.5, 19.0)
const KAPI_ONU := Rect2(25.5, -1.0, 10.5, 11.0)
var yaya_yok: Array = []
## Sur yolundaki su fıçısı (6b martı kovalamacasının 5. tüneği; tepesi y 1,27) — nöbet yerinde, kodla sabit kurulur
const FICI_POS := Vector3(21.5, 0.0, -10.5)
var bolunmus := false
var bol_karar := false          # true: bolunmus'u kuran (far_hub, IstSehir) verdi; _ready bölümden karar vermez
var ic_merkez := false
var saray_kok: Node3D
## Geçerli kurulum kökü: kurucular self yerine buna ekler (bölünmüşte iç grup için saray_kok)
var _k: Node3D
var _cypress_ic: Array[Vector4] = []
static var _saray_ofs_v2 := Vector3.INF
static var _saray_ofs_eski := Vector3.INF


func _init() -> void:
	_k = self


## Bu bölüm bölünmüş hub mu (BOLUNEN listesinde, `--saray-eski` istenmemiş)
static func bolunur(bolum: String) -> bool:
	if "--saray-eski" in OS.get_cmdline_user_args():
		return false
	# v2'de yalnız yeni surla (eski kutu sur yolunda hub v2'de başka yerde: bölünmez)
	if IstBaglama.etkin() and not SurHub.yeni(bolum):
		return false
	return bolum in BOLUNEN


## İç grubun (saray_kok) hub yerelindeki yeri: SARAY_OFS + (0, dy, 0). dy iç mahallenin arazi yüksekliği hub y'sine göre:
## v2'de IstGeo.h_ham(saray_v2) − hub_v2().origin.y (≈ −7,6), eski dünyada SiegeField.saray_y() (≈ +5,65; hub y 0 = dünya
## y 0). Hangisi olduğu dünyaya bağlı (anahtara değil: 43o gibi eski dünya bölümleri v2 açıkken de eski dünyadır):
## ByzCity örneği kendi dünyasından bilir (ofs()); dışarıdan saray_ofs_v2 / saray_ofs_eski. Bölümler y yazmaz.
static func saray_ofs_v2() -> Vector3:
	if _saray_ofs_v2 == Vector3.INF:
		var w: Vector3 = SurHub.saray_v2()
		_saray_ofs_v2 = SurHub.SARAY_OFS + Vector3(0.0, IstGeo.h_ham(w.x, w.z) - SurHub.hub_v2().origin.y, 0.0)
	return _saray_ofs_v2


static func saray_ofs_eski() -> Vector3:
	if _saray_ofs_eski == Vector3.INF:
		_saray_ofs_eski = SurHub.SARAY_OFS + Vector3(0.0, SiegeField.saray_y(), 0.0)
	return _saray_ofs_eski


## Bu örneğin dünyasına göre (v2 bağlamalı bölüm ya da IstSehir'in uzak hub'ı: v2; öbürü eski dünya)
var _v2 := false
func ofs() -> Vector3:
	return saray_ofs_v2() if _v2 else saray_ofs_eski()


## İç grup yerelindeki bir nokta → hub yereli (ByzCity düğümünün yereli; ötelenmiş bölümde de)
func saray_konum(v: Vector3) -> Vector3:
	return v + ofs()


## İç grup yerelindeki bir nokta → sahne (global). Bölünmemişte v'nin kendisi (ByzCity global'i).
func ic_global(v: Vector3) -> Vector3:
	if saray_kok != null:
		return saray_kok.to_global(v)
	return to_global(v)


## Sur parçası yerelindeki (hub yereli) bir nokta → sahne (global)
func sur_global(v: Vector3) -> Vector3:
	return to_global(v)


## G22: kararma altında öteki alana yerleştirmeden sonra: v2 arazi çarpışması (320 m'lik pencere) yeni yerde kurulur,
## kalabalık ve akış için karanlıkta ~1 sn beklenir. Bölünmemişte beklemez.
func alan_gecis(p: Vector3) -> void:
	if saray_kok == null:
		return
	if IstBaglama.dunya != null and is_instance_valid(IstBaglama.dunya) and IstBaglama.kok != null and is_instance_valid(IstBaglama.kok):
		IstBaglama.dunya.carpisma_yenile(IstBaglama.kok.to_local(p))
	await get_tree().create_timer(1.0, false).timeout


## İç grubun kök düğümünü kurar (bölünmüşte)
func _saray_kok_kur() -> void:
	saray_kok = Node3D.new()
	saray_kok.name = "SarayKok"
	saray_kok.position = ofs()
	add_child(saray_kok)


## Bu parçada mı (yerel z'ye göre)
func _in_part(z: float) -> bool:
	if part == "walls":
		return z > -46.0
	if part == "aya":
		return z < -40.0
	return true


func _ready() -> void:
	Audio.voice_space("outdoor")
	_build_sky()
	LoadingScreen.nabiz("byzcity")
	if part == "walls":
		sur_yeni = SurHub.sahnede()
		if not bol_karar:
			var bb := IstBaglama.sahne_bolumu()
			bolunmus = bolunur(bb)
			ic_merkez = bolunmus and bb in IC_MERKEZ
	if part == "walls" and bolunmus:
		# G22: bölümün alanı iki dikdörtgen: sur parçası (iç surun şehir yüzüne / eski kutu surun dış yüzüne kadar) ve iç
		# mahalle (hub yerelinde SARAY_OFS'ta). İkisi ayrı verilir (birleşip 430 m'lik tek dikdörtgen olmasın).
		var sr := SUR_RECT
		if sur_yeni:
			sr.size.x = SurHub.HUB_IC_X - sr.position.x
		world = World1453.build(self, "byz_walls", [sr, saray_rect()], false)
	elif part == "walls" and sur_yeni:
		# yeni sur: bölümün alanı iç surun şehir yüzünde biter (peribolos, sur ve ova v2'nin/kesimin)
		world = World1453.build(self, "byz_walls", [Rect2(-46.0, -48.0, 46.0 + SurHub.HUB_IC_X, 70.0)], false)
	elif part == "walls":
		world = World1453.build(self, "byz_walls", [Rect2(-46.0, -48.0, 84.0, 70.0)], false)
	elif part == "aya":
		world = World1453.build(self, "byz_aya", [Rect2(-46.0, -114.0, 64.0, 76.0)], false)
	preload("res://scripts/level/ist_yer.gd").hazirla(Rect2(-46.0, -48.0, 84.0, 70.0))
	# G23 (K6): `--eski-dunya` ile kendi hub'ını eski dünyada kuran bölüm: surlar yeni kalemle (SiegeField) kurulduysa hub
	# kutu iç sur ve kuleleri kurmaz (çifte sur olmasın); süslü çıkış kapısı ve etkileşimi iç surun şehir yüzünde kalır
	if part == "walls" and not sur_yeni and world != null and world != IstBaglama.kok and SiegeField.yeni_kalem_on:
		eski_yeni = true
	if bolunmus:
		_v2 = world != null and world == IstBaglama.kok
		_saray_kok_kur()
	if part != "aya" and bolunmus:
		_kur_bolunmus()
	elif part != "aya":
		_build_ground()
		LoadingScreen.nabiz("byzcity")
		_build_street()
		LoadingScreen.nabiz("byzcity")
		_build_chancery()
		LoadingScreen.nabiz("byzcity")
		_build_walls()
		LoadingScreen.nabiz("byzcity")
		_build_palace()
		LoadingScreen.nabiz("byzcity")
	_build_skyline()
	LoadingScreen.nabiz("byzcity")
	if part != "walls":
		_build_ayasofya_climb()
		LoadingScreen.nabiz("byzcity")
		Ayasofya.build(_k)
		LoadingScreen.nabiz("byzcity")
	_build_fill()
	LoadingScreen.nabiz("byzcity")
	if part == "all":
		_build_far_view()
		LoadingScreen.nabiz("byzcity")
	if part == "walls":
		_k = saray_kok if bolunmus else self
		_walls_edge()
		_k = self
	elif part == "aya":
		_aya_edge()
	if part != "aya":
		_k = saray_kok if bolunmus else self
		_build_hub_people()
		_k = self
		LoadingScreen.nabiz("byzcity")
	Night.mesaleler(self, false)      # şehir gündüz kurulur; make_sunset ve make_night yakar
	if bolunmus:
		_dress_bolunmus()
		# İç ağırlıklı bölüm: iç grup sahne kökenine (Dressing.auto ve servi dikimi fizik karesini bekler: öteleme ondan önce)
		if ic_merkez:
			position = -ofs()
		return
	var drect := Rect2(-44, -110, 88, 138)
	if part == "walls":
		drect = Rect2(-44, -45, 88, 73)
		if sur_yeni:
			# TAŞIMA-10: yeni surun şehir yüzünde etek (OTURTMA, 3 m) var: süs ve yürüyen halk eteğin önünde kalır
			drect.size.x = SurHub.HUB_IC_X - 3.5 - drect.position.x
	elif part == "aya":
		drect = Rect2(-44, -110, 62, 70)
	# Zindan hücresi (Bölüm 6): yürüyen halk parmaklıkların arasından geçiyordu
	var cell_rect: Array = [Rect2(CELL_START.x - 3.0, CELL_START.z - 4.0, 7.5, 8.0)] if with_cell else []
	Dressing.auto(self, {"style": "byz", "seed": 453, "rect": drect, "y_max": 1.0, "walkers": 10, "edge_gap": 2.5, "edge_chance": 0.9,
		"reserved": cell_rect + [Rect2(-14.5, -40.5, 29.0, 10.3), Rect2(-34.0, -25.0, 21.5, 22.0), Rect2(24.0, -24.0, 12.0, 18.0),
			Rect2(27.0, -1.0, 9.0, 9.0), Rect2(-11.0, -72.0, 16.0, 11.0), Rect2(-10.0, 10.5, 6.0, 7.0), Rect2(-37.0, -110.0, 46.0, 52.0),
			Rect2(-16.0, -62.0, 18.0, 22.0), Rect2(-29.0, -59.0, 13.0, 14.0),
			# Ana cadde (Bölüm 24'te ikona alayının yolu, çeşmenin doğusundan kıvrılır): araba, tezgâh konmaz
			Rect2(-2.6, -25.0, 5.2, 33.0), Rect2(-2.6, -21.5, 8.9, 11.0)],
		"yaya_yok": [HUZUR_AVLU, KAPI_ONU] + yaya_yok,
		"people": BYZ_PEOPLE})


## G22: iç mahallenin dikdörtgeni hub yerelinde (World1453 keep, Dressing değil)
static func saray_rect() -> Rect2:
	var o := SurHub.SARAY_OFS
	return Rect2(IC_RECT.position + Vector2(o.x, o.z), IC_RECT.size)


## G22: bölünmüş kurulum — iç grup saray_kok'ta, sur parçası self'te. Sıra bölünmemiş yolla aynı (zemin, cadde,
## kançılarya, sur, saray): genel RNG ve Props önbellekleri aynı sırayla tüketilir.
func _kur_bolunmus() -> void:
	_k = saray_kok
	_build_ground()
	LoadingScreen.nabiz("byzcity")
	_build_street()
	LoadingScreen.nabiz("byzcity")
	_build_chancery()
	LoadingScreen.nabiz("byzcity")
	_k = self
	_build_ground()
	_build_walls()
	_build_nobet()
	LoadingScreen.nabiz("byzcity")
	_k = saray_kok
	_build_palace()
	_k = self
	LoadingScreen.nabiz("byzcity")


## G22: süs ve yürüyen halk iki alanda (Dressing.auto "kok": ışınlar kökün global konumuna göre). İç mahalle bugünkü
## hub'ın tohumu ve sayısıyla; sur parçası kendi tohumuyla (nöbetçi ve işçi; kapı yolu boş).
func _dress_bolunmus() -> void:
	var cell_rect: Array = [Rect2(CELL_START.x - 3.0, CELL_START.z - 4.0, 7.5, 8.0)] if with_cell else []
	var ic := Rect2(-44, -45, 44.0 + BOLME_X - 1.0, 73)
	Dressing.auto(saray_kok, {"style": "byz", "seed": 453, "rect": ic, "y_max": 1.0, "walkers": 10, "edge_gap": 2.5, "edge_chance": 0.9,
		"kok": true,
		"reserved": cell_rect + [Rect2(-14.5, -40.5, 29.0, 10.3), Rect2(-34.0, -25.0, 21.5, 22.0),
			Rect2(-10.0, 10.5, 6.0, 7.0),
			# Ana cadde (Bölüm 24'te ikona alayının yolu, çeşmenin doğusundan kıvrılır): araba, tezgâh konmaz
			Rect2(-2.6, -25.0, 5.2, 33.0), Rect2(-2.6, -21.5, 8.9, 11.0),
			# doğu-batı caddesinin ağzı (G21'in iç yolu buraya bağlanır)
			Rect2(BOLME_X - 6.0, -18.5, 6.0, 8.5)],
		"yaya_yok": [HUZUR_AVLU] + yaya_yok,
		"people": BYZ_PEOPLE})
	var sx1 := (SurHub.HUB_IC_X - 3.5) if sur_yeni else 30.5
	var sr := Rect2(BOLME_X + 0.5, -45, sx1 - BOLME_X - 0.5, 73)
	Dressing.auto(self, {"style": "byz", "seed": 454, "rect": sr, "y_max": 1.0, "walkers": 4, "edge_gap": 2.5, "edge_chance": 0.9,
		"kok": true,
		"reserved": [Rect2(24.0, -24.0, 12.0, 18.0), Rect2(21.0, -12.0, 13.0, 19.0), Rect2(27.0, -1.0, 9.0, 9.0),
			Rect2(FICI_POS.x - 4.0, FICI_POS.z - 2.0, 7.0, 13.0), Rect2(BOLME_X, -18.5, 6.0, 8.5)],
		"yaya_yok": [KAPI_ONU],
		"people": [BYZ_PEOPLE[5], BYZ_PEOPLE[2], BYZ_PEOPLE[6]]})


## G22: kapının önünde nöbet ve ikmal yeri (sur parçası): taş ocak ve kütükler, su fıçısı (6b'de martının 5. tüneği),
## sandıklar, çuval, kalkanlar, bir sıra; nöbetçiler ve işçi. Tek görsel dil: Dressing modelleri ve hub'ın malzemesi.
func _build_nobet() -> void:
	var d := Dressing.new(1456)
	# Su fıçısı: sabit (uyuyan dekor değil; martı tepesine konar): ahşap gövde, iki demir çember, kapak
	var fp := FICI_POS
	MUTFAK.esya(self, "esya_fici", fp, Vector3(0.72, 1.24, 0.72), 25.0)
	MUTFAK.esya(self, "esya/el/esya_kova", fp + Vector3(0.62, 0, 0.3), Vector3(0.32, 0.36, 0.32), 40.0)
	var fb := Props.solid(self, Vector3(0.66, 1.24, 0.66), fp + Vector3(0, 0.62, 0), Color.WHITE)
	fb.get_child(0).visible = false
	# Ocak: taş halka, kütükler, kor; üstünde kazan sehpası
	var oc := fp + Vector3(2.6, 0, 3.4)
	# (altıgen toplar, düz çubuklar ve kara silindir kazandı) taş halka, köz, alev, sacayağı üstünde bakır kazan
	var tas: Array = []
	for k in 9:
		var a := TAU * k / 9.0 + 0.17 * (k % 3)
		var bk := 0.22 + 0.05 * ((k * 5) % 4)
		tas.append(Transform3D(Basis(Vector3.UP, k * 1.9) * Basis.from_scale(Vector3(bk, bk * 0.75, bk * 1.1)), oc + Vector3(cos(a) * 0.62, 0.06, sin(a) * 0.62)))
	MUTFAK.coklu(self, "esya_tas", tas, {"doygunluk": 0.25, "ton": Color(0.6, 0.53, 0.46)})
	MUTFAK.kazan(self, oc, 0.78, 25.0, {"ayak": 0.36})
	var ob := Props.solid(self, Vector3(1.4, 0.4, 1.4), oc + Vector3(0, 0.2, 0), Color.WHITE)
	ob.get_child(0).visible = false
	lights.append(Night.torch(self, fp + Vector3(-0.9, 0, 6.6), 2.6))
	# Sandıklar, çuvallar ve bir sıra (nöbet sırası); duvara dayalı kalkanlar
	d.at(fp + Vector3(-0.2, 0, 5.4), PI * 0.5)
	d.crates(Vector3.ZERO)
	d.at(fp + Vector3(4.6, 0, 6.8), 0.0)
	d.sacks(Vector3.ZERO)
	d.at(fp + Vector3(4.4, 0, 1.2), PI)
	d.bench(Vector3.ZERO)
	d.at(fp + Vector3(1.0, 0, -1.4), 0.0)
	d.firewood(Vector3.ZERO)
	# ASCI 44: duvar yokken yere saplanmış üç düz kırmızı diskti
	d.at(fp + Vector3(7.3, 0, 8.2), PI)
	d.shields_biz(Vector3.ZERO)
	d.build(self)
	# Nöbet yerinin adamları: ocak başında iki nöbetçi, sandık taşıyan bir işçi
	var guards := [[oc + Vector3(-0.9, 0, 0.7), PI * 0.75], [oc + Vector3(0.95, 0, -0.5), -PI * 0.35]]
	for gq in guards:
		var g := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
		g.position = gq[0]
		g.rotation.y = gq[1]
		add_child(g)
	var w := Person.new({"coat": Color("a86a3a"), "pants": Color("5a4028"), "mustache": true, "skin": Color("c89070")})
	w.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
	w.position = fp + Vector3(2.0, 0, 6.4)
	w.rotation.y = PI
	add_child(w)
	if w.is_inside_tree():
		w.carry("crate")         # uzak görünüşte (sahne dışı kurulum) kişiler zaten atılır


## Tek harita: hub'ın (sur parçası) uzak görünüşü. Bölümün kendi yapıları (zemin, cadde ve evleri, çeşme, kançılarya,
## iç sur ve kuleleri, Romanos Kapısı, saray avlusu, kubbeli kiliseler, dolgu evler) sahne dışında aynı kurucularla
## kurulur ve xf ile (yerel → parent) tek ağa pişirilir (World1453.bake); insanlar, ışıklar, yazılar atılır. Hub'ı kendi
## bölümünde kurmayan her tek harita bölümü (World1453.build) bunu çağırır: havadan ve yerden aynı hub.
static func far_hub(parent: Node3D, xf: Transform3D) -> MeshInstance3D:
	var c := ByzCity.new()
	c.part = "walls"
	# G22: uzak hub her zaman bölünmüş (sur parçası + iç mahalle); `--saray-eski` eski bileşik
	c.bolunmus = not ("--saray-eski" in OS.get_cmdline_user_args())
	c.bol_karar = true
	c.eski_yeni = SiegeField.yeni_kalem_on
	if c.bolunmus:
		c._saray_kok_kur()
		c._kur_bolunmus()
	else:
		c._build_ground()
		LoadingScreen.nabiz("byzcity")
		c._build_street()
		LoadingScreen.nabiz("byzcity")
		c._build_chancery()
		LoadingScreen.nabiz("byzcity")
		c._build_walls()
		LoadingScreen.nabiz("byzcity")
		c._build_palace()
	LoadingScreen.nabiz("byzcity")
	c._build_small_skyline()
	LoadingScreen.nabiz("byzcity")
	c._build_fill()
	LoadingScreen.nabiz("byzcity")
	var list: Array = c.find_children("*", "MeshInstance3D", true, false)
	# G22: iki pişirme (sur parçası ve iç mahalle ~430 m arayla): uzaklık katmanı her biri için kendi yerinden
	var parcalar: Array = [list]
	if c.saray_kok != null:
		var ic: Array = c.saray_kok.find_children("*", "MeshInstance3D", true, false)
		var sur: Array = []
		for m in list:
			if not ic.has(m):
				sur.append(m)
		parcalar = [sur, ic]
	var mi: MeshInstance3D = null
	for i in parcalar.size():
		var ad := "FarHub" if i == 0 else "FarHubSaray"
		var hi := World1453.bake(parcalar[i], c, xf, parent, ad, 0.45, 300)
		# Uzaklık katmanı: 300 m'ye kadar dokulu (yerdeki desenler), ötesinde tek yüzeyli düz renkli kopya (çizim 2)
		var lo := World1453.bake(parcalar[i], c, xf, parent, ad + "Lo", 1.2, 300, true)
		hi.visibility_range_end = 300.0
		hi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		lo.visibility_range_begin = 300.0
		lo.set_meta("no_walk", true)            # çarpışma bölümün gövdelerinden (FarHubBody)
		hi.set_meta("no_walk", true)
		if mi == null:
			mi = hi
	_coklu_tasi(c, xf, parent, 300.0)
	# Çarpışma: bölümün kendi gövdeleri (evler, duvarlar, kuleler, çeşme) aynı yerde; yürüyen ve uçan içinden geçmez
	var body := StaticBody3D.new()
	body.name = "FarHubBody"
	for cs: CollisionShape3D in c.find_children("*", "CollisionShape3D", true, false):
		if cs.shape == null or cs.disabled:
			continue
		var rel := Transform3D.IDENTITY
		var cur: Node = cs
		var skip := false
		while cur != null and cur != c:
			if cur is Person or cur is Area3D:
				skip = true
				break
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		if skip:
			continue
		var n := CollisionShape3D.new()
		n.shape = cs.shape
		n.transform = xf * rel
		body.add_child(n)
	mi.add_child(body)
	c.queue_free()
	return mi


## bake yalnız MeshInstance3D pişirir: çoklu örgüler (Giustiniani'nin kalas iskelesi ve masası, kaldırım kenar taşları,
## kilise pencereleri) düşüyor, çarpışmaları kalıyordu (görünmez engel). Aynı ağ + malzeme tek düğümde toplanıp taşınır.
static func _coklu_tasi(kok: Node3D, xf: Transform3D, parent: Node3D, uzak: float) -> void:
	var grup := {}
	for n: MultiMeshInstance3D in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := n.multimesh
		if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.use_custom_data:
			continue
		var rel := Transform3D.IDENTITY
		var cur: Node = n
		var atla := false
		while cur != null and cur != kok:
			if cur is Person or (cur is Node3D and not (cur as Node3D).visible):
				atla = true
				break
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		if atla:
			continue
		var key := "%d|%d|%s" % [mm.mesh.get_instance_id(), n.material_override.get_instance_id() if n.material_override else 0, mm.use_colors]
		if not grup.has(key):
			grup[key] = [n, [], []]
		var say := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		for i in say:
			grup[key][1].append(xf * rel * mm.get_instance_transform(i))
			if mm.use_colors:
				grup[key][2].append(mm.get_instance_color(i))
	for key: String in grup:
		var g: Array = grup[key]
		var src: MultiMeshInstance3D = g[0]
		var ym := MultiMesh.new()
		ym.transform_format = MultiMesh.TRANSFORM_3D
		ym.use_colors = src.multimesh.use_colors
		ym.mesh = src.multimesh.mesh
		ym.instance_count = g[1].size()
		for i in g[1].size():
			ym.set_instance_transform(i, g[1][i])
			if ym.use_colors:
				ym.set_instance_color(i, g[2][i])
		var yn := MultiMeshInstance3D.new()
		yn.name = "FarHubCoklu"
		yn.multimesh = ym
		yn.material_override = src.material_override
		yn.cast_shadow = src.cast_shadow
		yn.visibility_range_end = uzak
		yn.set_meta("no_walk", true)            # çarpışma FarHubBody'de
		parent.add_child(yn)


## Tek harita, sur parçası: kuzeyde (Ayasofya yolunun yerinde) kuşatma barikatı; aralarından geçilir (her yer yürünür:
## ötesi dünyanın şehri, dolgu evler katı)
func _walls_edge() -> void:
	var dr := Dressing.new(1454)
	_open_barricade(dr, Vector3(22.0, 6, 0.3), Vector3(-6.0, 3, -45.2))
	dr.build(_k)


## Tek harita, Ayasofya parçası: yolun ağzı (kançılaryanın arkası) barikatla kapanır; yolun zemini
func _aya_edge() -> void:
	Props.set_pattern(Props.solid(_k, Vector3(32.0, 0.2, 12.0), Vector3(-13.0, -0.1, -45.0), Color.WHITE), Color("fff8ec"), "cobble")
	var dr := Dressing.new(1455)
	_open_barricade(dr, Vector3(19.5, 6, 0.3), Vector3(-7.0, 3, -40.6))
	dr.build(_k)


func _build_hub_people() -> void:
	_build_life()
	LoadingScreen.nabiz("byzcity")
	niko = Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"), "hat": "helm", "mustache": true, "beard": true, "skin": Color("d9a07a")})
	niko.position = NIKO_POS
	_k.add_child(niko)
	Props.interactable(niko, "niko", Vector3(1.0, 1.9, 1.0), Vector3(0, 0.95, 0))
	# Niko'nun "kuzeninin kayığı" (pazarlık mini oyunu): kıyıya çekilmiş küçük kayık ve tabela
	var kb := NIKO_POS + Vector3(2.6, 0, 0.9)
	var hb := Props.solid(_k, Vector3(1.0, 1.0, 3.0), kb + Vector3(0, 0.5, 0), Color.WHITE)
	hb.get_child(0).visible = false
	# çatma ayaklı iki sehpa (çapraz iki ağaç, ortadan bağlı) üstünde kaplama tahtalı küçük kayık
	var seh: Array = []
	for z: float in [-0.8, 0.8]:
		for sx: float in [-1.0, 1.0]:
			seh.append([kb + Vector3(sx * 0.42, -0.02, z + sx * 0.03), kb + Vector3(-sx * 0.3, 0.72, z + sx * 0.03), 0.035])
		seh.append([kb + Vector3(-0.4, 0.42, z), kb + Vector3(0.4, 0.42, z), 0.03])
	MUTFAK.direkler(_k, seh, Color("6b4a30"), 61)
	DONANMA.kayik(_k, kb + Vector3(0, 0.55, 0), 0.0, 0.66, Color("6a4a2c"), Color("8a2b22"), {"tohum": 6})
	var tb := kb + Vector3(-0.6, 0, 1.45)
	MUTFAK.direkler(_k, [[tb + Vector3(0, -0.1, -0.05), tb + Vector3(0.02, 1.68, -0.05), 0.036]], Color("6b4a30"), 62)
	MUTFAK.esya(_k, "esya_kalas", tb + Vector3(0, 1.33, 0), Vector3(1.05, 0.27, 0.045), 0.0, {"ana": "", "ton": Color(1.2, 1.1, 0.95)})
	preload("res://scripts/level/el_yazi.gd").tabela(_k, "ΚΑΪΚΙ · KAYIK", tb + Vector3(0, 1.465, 0.028), 26, Color("2a1a10"), Vector3.ZERO, 0.95)
	Props.interactable(_k, "mg:haggle_niko", Vector3(1.4, 1.2, 2.4), kb + Vector3(0, 0.6, 0))
	_build_council()
	LoadingScreen.nabiz("byzcity")
	if with_cell:
		_build_cell()
		LoadingScreen.nabiz("byzcity")


## Zindan hücresi (yalnız Bölüm 6): kançılaryanın batı köşesinde, duvarlı; doğu yüzü demir parmaklık, kapı aralığı
## Niko'nun önüne bakar. İçinde saman ve bir kova.
func _build_cell() -> void:
	var c := CELL_START
	var ilk := _k.get_child_count()
	var wall := Color("c9b99a")
	var iron := Color("3a3630")
	Props.solid(_k, Vector3(0.4, 3.2, 6.4), c + Vector3(-2.2, 1.6, 0), wall)       # arka duvar (batı)
	Props.solid(_k, Vector3(4.0, 3.2, 0.4), c + Vector3(0, 1.6, -3.2), wall)       # güney duvarı
	Props.solid(_k, Vector3(4.0, 3.2, 0.4), c + Vector3(0, 1.6, 3.2), wall)        # kuzey duvarı
	var bx := c.x + 2.0
	for sz: float in [-1.0, 1.0]:
		for k in 6:
			var z := c.z + sz * (0.8 + k * 0.4)     # kapı aralığı: c.z ± 0.8
			Props.solid(_k, Vector3(0.08, 3.0, 0.08), Vector3(bx, 1.5, z), iron)
	Props.box(_k, Vector3(0.1, 0.12, 6.0), Vector3(bx, 2.9, c.z), iron)            # üst yatay demir
	Props.box(_k, Vector3(2.6, 0.12, 3.4), c + Vector3(-0.8, 0.06, 0.0), Color("d8b860"))   # saman
	Props.cyl(_k, 0.22, 0.5, c + Vector3(0.9, 0.25, -2.1), Color("6a4a2c"), Vector3.ZERO, 8)  # kova
	var lamp := OmniLight3D.new()
	lamp.position = c + Vector3(0, 2.6, 0)
	lamp.light_color = Color("ffd8a0")
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	_k.add_child(lamp)
	BizansIc.zindan(_k, ilk, c)      # F2: taş hücre, dövme demir, saman (yalnız görünüş)


## İçeride mahkûm varken kapı kapalı (Bölüm 7 "Kaçamaz"): kitin ağında kanat menteşesinden dışa açılmış duruyor, geçit ardına kadar
## açıktı. Kanat menteşe ekseninde kapatılır, üstündeki boşluğa demir, geçide çarpışma konur
func hucre_kapat() -> void:
	if has_meta("hucre_kapali"):      # açık dünyada aynı şehirde 6b.3 ve 7: kanat ikinci kez çevrilmez
		return
	set_meta("hucre_kapali", true)
	var c := CELL_START
	var kok: Node3D = saray_kok if saray_kok != null else self
	var mi := find_child("zindan_ic", true, false) as MeshInstance3D
	if mi and mi.mesh:
		var yeni := ArrayMesh.new()
		for y in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(y)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			for i in v.size():
				var p := v[i]
				if p.x < 2.07 or p.x > 2.2 or p.y < 0.055 or p.y > 2.2 or p.z < 0.765 or p.z > 2.45:
					continue
				v[i] = Vector3(4.2 - p.x, p.y, 1.6 - p.z)
				nr[i] = Vector3(-nr[i].x, nr[i].y, -nr[i].z)
				if tg.size() >= i * 4 + 4:
					tg[i * 4] = -tg[i * 4]
					tg[i * 4 + 2] = -tg[i * 4 + 2]
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = nr
			if not tg.is_empty():
				a[Mesh.ARRAY_TANGENT] = tg
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mi.mesh.surface_get_format(y) & (0xfff << Mesh.ARRAY_FORMAT_CUSTOM_BASE))
		mi.mesh = yeni
	for k in 5:
		Props.cyl(kok, 0.014, 0.9, c + Vector3(2.01, 2.57, -0.62 + k * 0.31), Color("3a3630"), Vector3.ZERO, 8)
	Props.cyl(kok, 0.016, 1.62, c + Vector3(2.01, 2.14, 0.0), Color("3a3630"), Vector3(90, 0, 0), 8)
	var gov := Props.solid(kok, Vector3(0.1, 3.0, 1.6), c + Vector3(2.08, 1.5, 0.0), Color.WHITE)
	gov.get_child(0).visible = false
	gov.set_meta("no_climb", true)


## Konsey (yan sahne): saray avlusunun köşesinde masa başında Notaras, Kardinal Isidoros ve Venedik baylosu.
func _build_council() -> void:
	var c := EMPEROR_POS + Vector3(3.0, 0, -6.5)
	var ilk := _k.get_child_count()
	var d := Dressing.new(1453)
	d.at(c, 0.0)
	d.box(Vector3(2.4, 0.08, 1.1), Vector3(0, 0.78, 0), Color("6b4428"))
	for q in [Vector2(-1.05, -0.45), Vector2(1.05, -0.45), Vector2(-1.05, 0.45), Vector2(1.05, 0.45)]:
		d.box(Vector3(0.08, 0.78, 0.08), Vector3(q.x, 0.39, q.y), Color("4a2e1a"))
	d.box(Vector3(2.5, 0.02, 0.5), Vector3(0, 0.83, 0), Color("5a2a6a"))
	d.box(Vector3(0.7, 0.01, 0.5), Vector3(-0.4, 0.85, 0.1), Color("efe6cf"), Vector3(0, 12, 0))
	d.cyl(0.04, 0.3, Vector3(0.6, 0.98, -0.1), Color("d8b040"), Vector3.ZERO, 6)
	d.glow(Vector3(0.04, 0.06, 0.04), Vector3(0.6, 1.16, -0.1), Color("ffd890"))
	d.solid(Vector3(2.4, 0.9, 1.1), Vector3(0, 0.45, 0))
	d.build(_k)
	BizansIc.konsey(_k, ilk, c)      # F2: konsey masası (yalnız görünüş)
	var people := [
		["SPK_NOTARAS", Vector3(0, 0, -1.05), 0.0, {"coat": Color("5a2a6a"), "robe": Color("6a3a7a"), "hat": "kamelaukion", "beard": true, "hair": Color("5a4a3a"), "skin": Color("e0b08a")}],
		["SPK_ISIDORE", Vector3(-1.6, 0, 0.1), PI / 2.0, {"coat": Color("b3262d"), "robe": Color("b3262d"), "hat": "galero", "face": "cardinal", "beard": true, "hair": Color("e8e8e8"), "skin": Color("e8c0a0")}],
		["SPK_BAILO", Vector3(1.6, 0, 0.1), -PI / 2.0, {"coat": Color("a8182a"), "pants": Color("3a2a2a"), "robe": Color("a8182a"), "hat": "berretta", "beard": true, "mustache": true, "hair": Color("6a4a2a")}],
	]
	if BizansIc.salon_var():      # KARAR 12: baylos da duvar yanında; masanın ucundayken kapıdan bakınca sütun onu ortadan kesiyordu
		people[0][1] = Vector3(-0.42, 0, -1.05)
		people[2][1] = Vector3(0.72, 0, -1.07)
		people[2][2] = -0.55
	for pp in people:
		var p := Person.new(pp[3])
		p.position = c + (pp[1] as Vector3)
		p.rotation.y = pp[2]
		p.set_meta("spk", pp[0])
		p.set_meta("eller_onde", "iki")
		_k.add_child(p)
	Props.interactable(_k, "ev:council", Vector3(3.0, 2.0, 2.4), c + Vector3(0, 1.0, 0))


const BYZ_PEOPLE := [
	{"coat": Color("6a3a5a"), "robe": Color("6a3a5a"), "skin": Color("e0b08a"), "hair": Color("3a2a1e"), "skirt": true},
	{"coat": Color("3a5a6a"), "robe": Color("3a5a6a"), "beard": true, "hat": "hood", "skin": Color("d9a07a")},
	{"coat": Color("a86a3a"), "pants": Color("5a4028"), "mustache": true, "skin": Color("c89070")},
	{"coat": Color("7a8a5a"), "robe": Color("7a8a5a"), "skin": Color("e8b894"), "hair": Color("5a3a1e"), "skirt": true, "hat": "bun"},
	{"coat": Color("d8c8a8"), "robe": Color("d8c8a8"), "beard": true, "skin": Color("c89070")},
	{"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")},
	{"coat": Color("5a4a7a"), "pants": Color("3a3a3a"), "hair": Color("2a1e14"), "skin": Color("e8c0a0")},
	{"coat": Color("1e1e22"), "robe": Color("1e1e22"), "beard": true, "hat": "kamelaukion", "hair": Color("8a8a8a"), "skin": Color("e0b08a")},
]


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func _build_sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3f7fc4")
	sm.sky_horizon_color = Color("cfdde6")
	sm.ground_horizon_color = Color("b8b0a0")
	sm.ground_bottom_color = Color("6a604e")
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	_sky_mat = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	e.fog_enabled = true
	e.fog_light_color = Color("c4d0da")
	e.fog_density = 0.0042     # ufku dış dünya dolduruyor: 0.009 iken Galata ve deniz sütlü, ekran soluktu
	e.fog_aerial_perspective = 0.4
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.05
	env.environment = e
	_k.add_child(env)
	_env = e
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	_k.add_child(sun)
	_disk = SkyBody.attach(self, sun)
	BizansIc.isik("gunduz", env, sun, _disk)      # F2: IST3D ışığı ve göğü (kit yoksa dokunmaz)
	_we = env


## Gün batımı (Bölüm 12B · Son Akşam): alçak, turuncu güneş; mor-turuncu gökyüzü.
## Göğü hava durumuna boyar (yağmur, sis, akşam). Kit göğü (ist_gok) gölgelendiricidir ve motorun sisini almaz: bölümler eski
## _sky_mat'i boyayınca fırtınada da siste de gök masmavi kalıyordu. bulut: küme örtüsü, tavan: kapalı fırtına tavanı (0–1).
func gok_boya(tepe: Color, ufuk: Color, isik: Color, golge: Color, bulut := 0.0, tavan := 0.0) -> void:
	if _env == null or _env.sky == null:
		return
	var m := _env.sky.sky_material as ShaderMaterial
	if m == null:
		return
	var v := func(c: Color) -> Vector3:
		var l := c.srgb_to_linear()
		return Vector3(l.r, l.g, l.b)
	# Ortam ışığı da bölümün verdiği renkten: gölgelendirici göğün ışığı küresel ışığa (isik.gd) geçmez, kapalı havada sokak zifiri kalırdı
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	m.set_shader_parameter("tepe", v.call(tepe))
	m.set_shader_parameter("orta", v.call(tepe.lerp(ufuk, 0.5)))
	m.set_shader_parameter("ufuk", v.call(ufuk))
	m.set_shader_parameter("pus", v.call(ufuk))
	m.set_shader_parameter("isik_renk", v.call(isik))
	m.set_shader_parameter("golge_renk", v.call(golge))
	m.set_shader_parameter("hale_renk", v.call(isik))
	for a: Array in [["hale", 0.0], ["ufuk_ates", 0.0], ["ufuk_isi", 0.0], ["kume", bulut], ["sirus", bulut * 0.6], ["obek", 0.0], ["tavan", tavan]]:
		m.set_shader_parameter(a[0], a[1])
	if tavan > 0.0:
		load("res://scripts/level/gok.gd").dikissiz(m.shader)


func make_sunset() -> void:
	Night.mesaleler(self, true)
	_sky_mat.sky_top_color = Color("3a3a78")
	_sky_mat.sky_horizon_color = Color("f0a060")
	_sky_mat.ground_horizon_color = Color("c07850")
	_env.fog_light_color = Color("e8a878")
	_env.fog_density = 0.0035
	_env.ambient_light_energy = 0.4
	_sun.rotation_degrees = Vector3(-9, -95, 0)
	_sun.light_color = Color("ff9a5a")
	_sun.light_energy = 1.3
	BizansIc.isik("aksam", _we, _sun, _disk)
	zemin_gok(Color(0.36, 0.29, 0.26), true)


## Batan güneşte zemin: gök ışığını tümüyle gören yatay yüz (k = gökten ek pay); güneş ufka yakınken toprak, taş ve
## arazi aynı biçimde aydınlansın diye toon dağılımı (düz Lambert yatay zemini mor-siyah bırakıyordu).
var _gok_geri: Array = []        # [malzeme, eski gölgelendirici]: arazi malzemesi bölümler arası ortak, çıkarken geri verilir


func _exit_tree() -> void:
	for g: Array in _gok_geri:
		(g[0] as ShaderMaterial).shader = g[1]
		(g[0] as ShaderMaterial).set_shader_parameter("gok", Vector3.ZERO)
	_gok_geri.clear()


func zemin_gok(k: Color, toon := false) -> void:
	var gor := {}
	var golg := {}
	for desen: String in ["Zemin_*", "Arazi_*"]:
		for n: Node in find_children(desen, "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var ms: Array = [mi.material_override]
			if mi.mesh != null:
				for i in mi.mesh.get_surface_count():
					ms.append(mi.mesh.surface_get_material(i))
			for m: Variant in ms:
				if not (m is ShaderMaterial) or gor.has(m) or (m as ShaderMaterial).shader == null:
					continue
				gor[m] = true
				var sm := m as ShaderMaterial
				if not sm.shader.code.contains("vec3 gok "):
					continue
				_gok_geri.append([sm, sm.shader])
				if toon and sm.shader.code.contains("diffuse_lambert"):
					if not golg.has(sm.shader):
						var ys := Shader.new()
						ys.code = sm.shader.code.replace("diffuse_lambert", "diffuse_toon")
						golg[sm.shader] = ys
					sm.shader = golg[sm.shader]
				sm.set_shader_parameter("gok", Vector3(k.r, k.g, k.b))


## Gece (Bölüm 10H "O gece"): güneş ve gökteki disk söner, gök koyulaşır. Kalabalık ve sokak yerinde kalır.
func make_night() -> void:
	Night.mesaleler(self, true)
	Night.canli_gece(self)
	_sun.visible = false
	for c in get_children():
		if c is SkyBody:
			(c as SkyBody).visible = false
	_sky_mat.sky_top_color = Color("0b1330")
	_sky_mat.sky_horizon_color = Color("2a3560")
	_sky_mat.ground_horizon_color = Color("1c2238")
	_env.fog_light_color = Color("1c2440")
	_env.fog_density = 0.008
	_env.ambient_light_energy = 0.15
	BizansIc.isik("gece", _we, _sun, _disk)
	if _env.sky != null and _env.sky.sky_material is ShaderMaterial:
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR      # gölgelendirici göğün ışığı isik.gd'ye geçmiyor: gölge simsiyahtı


## Gece sokağa çıkılmaz: bu hub'ın gezinen halkı ve sivilleri evine girer, caddedeki çamaşır toplanır; nöbetçiler kalır.
## Kararma altında, make_night'tan sonra; halkını gece de isteyen bölüm çağırmaz
func gece_sokagi() -> void:
	for p in get_tree().get_nodes_in_group("persons"):
		if p is Person and is_ancestor_of(p) and (p.has_meta("walker") or str(p.get_meta("gderi_tip", "")) == "biz_sivil"):
			(p as Person).visible = false
			(p as Person).process_mode = Node.PROCESS_MODE_DISABLED
	for w in find_children("*", "Walker", true, false):
		var p: Person = (w as Walker).person
		if is_instance_valid(p) and not p.visible:
			w.queue_free()
	for c in find_children("Camasir*", "MeshInstance3D", true, false):
		(c as Node3D).visible = false


var _ground_mat: StandardMaterial3D
var _ground_ek: Array = []        # G22: sur parçasının döşemesi


## Yağmurda kaldırım: koyulaşır ve parlar (k 0 kuru, 1 sırılsıklam). Paylaşılan malzeme kopyalanır.
func set_wet(k: float) -> void:
	if _ground_mat == null:
		return
	for m: StandardMaterial3D in [_ground_mat] + _ground_ek:
		# Islak taş koyulaşır, deseni uzakta da seçilir (0,14 pürüz ve 0,85 yansımayla meydan uzaktan kar gibi bembeyazdı); parlayan su birikintileridir
		m.albedo_color = Color("fff8ec").darkened(0.46 * k)
		m.roughness = lerpf(0.9, 0.34, k)
		m.metallic_specular = lerpf(0.2, 0.42, k)


func _build_ground() -> void:
	# TAŞIMA-10: yeni surda döşeme iç surun şehir yüzünde biter (ötesi kesimin peribolosu)
	var gx1 := SurHub.HUB_IC_X if (sur_yeni or eski_yeni) else 45.0
	var gx0 := -45.0
	var gz0 := -50.0
	var gz1 := 30.0
	# G22: iç mahallede döşeme bölme çizgisinde (ve Deniz kapısının yerinde, z 22) biter; sur parçasında bölme çizgisinde başlar
	if bolunmus and _k == saray_kok:
		gx1 = BOLME_X
		gz1 = IC_RECT.end.y
		gz0 = IC_RECT.position.y
	elif bolunmus:
		gx0 = BOLME_X
		gz0 = SUR_RECT.position.y
		gz1 = SUR_RECT.end.y
	var body := Props.solid(_k, Vector3(gx1 - gx0, 0.2, gz1 - gz0), Vector3((gx1 + gx0) * 0.5, -0.1, (gz0 + gz1) * 0.5), Color.WHITE)
	Props.set_pattern(body, Color("fff8ec"), "cobble")
	BizansIc.zemin_kes(body, BizansIc.SALON_ZEMIN if BizansIc.salon_var() else BizansIc.AVLU)      # F2: sarayın kendi döşemesi
	var gmi := body.get_child(0) as MeshInstance3D
	var gm: StandardMaterial3D = load("res://scripts/level/zemin.gd").doseme_kir((gmi.material_override as StandardMaterial3D).duplicate())      # ZEMİN: kir/aşınma
	gmi.material_override = gm
	if bolunmus and _k == self:
		_build_kenar()
	if bolunmus:      # toprakta biten kenarlar: cetvelle kesilmiş gibi durmasın
		KENAR.kur(_k, Vector3(gx0, 0.0, gz1), Vector3(gx1, 0.0, gz1), Vector3.BACK, 2201)
		KENAR.kur(_k, Vector3(gx0, 0.0, gz0), Vector3(gx1, 0.0, gz0), Vector3.FORWARD, 2202)
		if _k == saray_kok:
			KENAR.kur(_k, Vector3(gx0, 0.0, gz0), Vector3(gx0, 0.0, gz1), Vector3.LEFT, 2203)
			KENAR.kur(_k, Vector3(gx1, 0.0, gz0), Vector3(gx1, 0.0, gz1), Vector3.RIGHT, 2204)
		else:
			KENAR.kur(_k, Vector3(gx0 + 0.1, 0.0, gz0), Vector3(gx0 + 0.1, 0.0, gz1), Vector3.LEFT, 2205)      # bordürün önü
	if _ground_mat != null:
		_ground_ek.append(gm)
		return
	_ground_mat = gm
	# Caddenin ortasında taş oluk ve kenar taşları
	# (tek parça düz levha ve 30 m'lik tek kutuydu) aşınmış, boyu ve rengi değişen kesme taşlar
	var rt := RandomNumberGenerator.new()
	rt.seed = 1451
	var tl: Array = []
	for sx: float in [-0.21, 0.21]:
		var gz := -16.0
		while gz < 18.0:
			var L := rt.randf_range(0.3, 0.62)      # uzun kahverengi taşlar yere yatmış kalas gibi okunuyordu
			tl.append([Vector3(sx + rt.randf_range(-0.03, 0.03), -0.13, gz + L * 0.5), Vector3(0.17, rt.randf_range(0.142, 0.156), L - 0.05), rt.randf_range(-1.6, 1.6), Color("a59c8a").darkened(rt.randf_range(0.0, 0.22))])
			gz += L
	for sx: float in [-4.1, 4.1]:
		var gz := -12.0
		while gz < 17.7:
			var L := minf(rt.randf_range(0.55, 1.25), 18.0 - gz)
			tl.append([Vector3(sx + rt.randf_range(-0.02, 0.02), -0.16, gz + L * 0.5), Vector3(rt.randf_range(0.33, 0.39), rt.randf_range(0.262, 0.29), L - 0.03), rt.randf_range(-1.5, 1.5), Color("a39880").darkened(rt.randf_range(0.0, 0.24))])
			gz += L
	MOLOZ.blok(_k, tl, "Kenar_Tasi")
	# (oluk ve kenar taşları düz, pürüzsüz levhaydı: lekeli, aşınmış yüz)
	var ktm := Props.mat(Color(1.35, 1.32, 1.26), 0.0, false, "plaster", false).duplicate() as StandardMaterial3D
	ktm.vertex_color_use_as_albedo = true
	ktm.vertex_color_is_srgb = true
	for n in _k.get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("Kenar_Tasi"):
			(n as MultiMeshInstance3D).material_override = ktm
	# G43: kenar taşı katı (12 cm): çarpışması yoktu, caddeyi enine geçenin (keşiş, hamal) ayağı taşın içine giriyordu; ayak ışını
	# artık taşın üstünü görüyor, oyuncu alçak basamak olarak çıkar (Player.step_up)
	for sx in [-4.1, 4.1]:
		var kt := Props.box(_k, Vector3(0.35, 0.12, 30.0), Vector3(sx, 0.06, 3.0), Color("a89c86"))
		Props.make_solid(kt).set_meta("ground", true)
		kt.mesh = null


## G22b: sur parçası döşemesinin şehir yanındaki keskin kenarı (bölme çizgisi x BOLME_X) yumuşar: alçak yontma bordür
## taşları (döşemenin kenarına 14 cm biner, dış yüzü zemine iner: bölümde döşemenin önündeki 0,35 m'lik oluk ve uçuşta
## 0,12 m'lik düzleme aynı taşla kapanır; tek ağ, çarpışmasız: üstü döşemeden en çok 11 cm yüksek), önünde toprak geçişi
## v2'nin (IstSokak dolgusu: hub yereli x 14…17 toprak), kenarda birkaç eşya (döşemenin üstünde; sokak ağzı, fıçı ve
## kapı yolunun ayrılmış dikdörtgenlerinin dışında).
func _build_kenar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 18022
	var tl: Array = []
	var z := SUR_RECT.position.y + 0.25
	var z1 := SUR_RECT.end.y - 0.25
	while z < z1 - 0.3:
		var L := minf(rng.randf_range(0.75, 1.35), z1 - z)
		var w := rng.randf_range(0.38, 0.52)
		var top := rng.randf_range(0.05, 0.11)
		var col := Color("827766").darkened(rng.randf_range(-0.06, 0.16))      # döşemeden ak duruyordu (yeni kesilmiş kaldırım taşı)
		var cx := BOLME_X + 0.14 - w * 0.5 + rng.randf_range(-0.04, 0.04)
		tl.append([Vector3(cx, -0.45, z + L * 0.5), Vector3(w, 0.45 + top, L - rng.randf_range(0.04, 0.09)), rad_to_deg(rng.randf_range(-0.035, 0.035)), col])
		z += L
	MOLOZ.blok(_k, tl, "Bordur")      # kenarı kırık, dokulu taş (düz renkli pahlı prizmaydı)
	var d := Dressing.new(1457)
	d.at(Vector3(BOLME_X + 0.9, 0, -40.5), PI * 0.5)
	d.firewood(Vector3.ZERO)
	d.at(Vector3(BOLME_X + 0.9, 0, -31.0), 0.0)
	d.sacks(Vector3.ZERO)
	d.at(Vector3(BOLME_X + 1.0, 0, 14.5), PI * 0.5)
	d.crates(Vector3.ZERO)
	d.build(_k)


## İstanbul evi (1453): taş zemin kat (tuğla bantlı), sokağa taşan cumbalı sıvalı üst kat,
## ahşap kirişler, kemerli pencereler ve renkli kepenkler, kiremit çatı.
## front: sokağa bakan yön (+1: +x'e, -1: -x'e). length: sokak boyunca uzunluk (z).
func _house(pos: Vector3, length: float, depth: float, height: float, front: int, idx: int) -> void:
	var h := Node3D.new()
	h.position = pos
	_k.add_child(h)
	var rng := RandomNumberGenerator.new()
	rng.seed = idx * 97 + 13
	var plasters := [Color("e8c890"), Color("d89a78"), Color("efe0c4"), Color("c8a0a0"), Color("b8c4c0"), Color("e0b070")]
	var shutters := [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")]
	var plaster: Color = plasters[idx % plasters.size()]
	var shutter: Color = shutters[(idx * 3) % shutters.size()]
	var gf := 3.0
	var fx := front * depth / 2.0            # sokak cephesinin x'i
	# Zemin kat: kesme taş + tuğla bant (çarpışmalı gövde)
	var base := Props.solid(h, Vector3(depth, gf, length), Vector3(0, gf / 2.0, 0), Color.WHITE)
	base.set_meta("facade", true)
	Props.set_pattern(base, Color("fff4e4"), "ashlar")
	# Üst kat: sokağa 0.7 m taşan cumba, sıvalı
	var up_h := height - gf
	var over := 0.7
	var upper := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(depth + over, up_h, length)
	upper.mesh = bm
	upper.position = Vector3(front * over / 2.0, gf + up_h / 2.0, 0)
	upper.material_override = Kaldirim.sivali(Props.mat(plaster, 0.0, false, "plaster"))
	# Üst kat ve çatı katıdır: serbest tırmanmada (6b) duvara tutunulur, çatıda yürünür. Çatının çarpışması duvarların
	# hizasında biter (saçak çıkıntısı tırmananı tavan gibi tutmasın), sırtı görünen kiremidin biraz altında.
	var ub := StaticBody3D.new()
	ub.name = "Upper"
	h.add_child(ub)
	ub.add_child(upper)
	var ucs := CollisionShape3D.new()
	var ubs := BoxShape3D.new()
	ubs.size = bm.size
	ucs.shape = ubs
	ucs.position = upper.position
	ub.add_child(ucs)
	var rcs := CollisionShape3D.new()
	var conv := ConvexPolygonShape3D.new()
	var rx0 := front * over / 2.0 - (depth + over) / 2.0
	var rx1 := front * over / 2.0 + (depth + over) / 2.0
	var rz := length / 2.0
	var rmid := (rx0 + rx1) * 0.5
	conv.points = PackedVector3Array([Vector3(rx0, height, -rz), Vector3(rx1, height, -rz), Vector3(rmid, height + 1.8, -rz),
		Vector3(rx0, height, rz), Vector3(rx1, height, rz), Vector3(rmid, height + 1.8, rz)])
	rcs.shape = conv
	ub.add_child(rcs)
	# Cephe: IstEvler'in yakın ayrıntısı (temel ve köşe taşı, damarlı kalas, söveli kemer, tahta kapı ve kepenk, oluklu
	# kiremit). Düz kutu kapı, tek levha kepenk ve üçgen prizma çatıydı. Ön yüz çerçevenin +z'si; sonunda tek ağa toplanır
	var on := Node3D.new()
	on.rotation.y = front * PI * 0.5
	h.add_child(on)
	var ah: Color = IstEvler.P_AHSAP[idx % IstEvler.P_AHSAP.size()]
	var pl := {"L": length, "D": depth, "H": height, "gf": gf, "over": over, "tohum": idx * 7 + 2, "bicim": 1, "merdiven": false, "tip": "sira",
		"ust": plaster.darkened(0.2), "ust_desen": "plaster", "ahsap": ah, "kepenk": shutter.lerp(Color("6b5a46"), 0.55)}
	IstEvler._th = IstEvler.Tahta.new()
	IstEvler._duvar_isi(on, pl)
	var fz := depth * 0.5
	for k in 4:
		IstEvler._th.k(Vector3(0.12, 0.12, 0.9), Vector3(-length / 2.0 + 0.5 + k * (length - 1.0) / 3.0, gf - 0.25, fz + 0.35), ah, Vector3(-40, 0, 0))
	var nk := int(length / 0.55)
	for k in nk:
		IstEvler._th.k(Vector3(0.1, 0.11, over + 0.16), Vector3(-length * 0.5 + (k + 0.5) * length / nk, gf - 0.08, fz + over * 0.5 + 0.06), ah)
	IstEvler._th.k(Vector3(length + 0.1, 0.2, 0.18), Vector3(0, gf + 0.05, fz + over), ah)
	# Saçak altında testere dişi tuğla korniş (Bizans işi)
	Props.box(on, Vector3(length + 0.1, 0.07, 0.14), Vector3(0, height - 0.055, fz + over), IstEvler.P_TUGLA)
	Props.box(on, Vector3(length + 0.06, 0.06, 0.08), Vector3(0, height - 0.21, fz + over), IstEvler.P_TUGLA.darkened(0.1))
	var nd := int(length / 0.17)
	for k in nd:
		IstEvler._tas(on, Vector3(0.1, 0.085, 0.1), Vector3(-length * 0.5 + (k + 0.5) * length / nd, height - 0.135, fz + over + 0.02), IstEvler.P_TUGLA, Vector3(0, 45, 0))
	IstEvler._roof(on, length + 0.8, depth + over + 1.0, Vector3(0, height, over * 0.5), IstEvler.P_KIREMIT[idx % IstEvler.P_KIREMIT.size()].lightened(0.12), 0, false, idx)
	# Baca: tuğla, ağzı taş kapaklı
	if rng.randf() < 0.6:
		var bz := rng.randf_range(-1.5, 1.5)
		Props.set_pattern(Props.box(on, Vector3(0.5, 1.4, 0.5), Vector3(-front * bz, height + 1.2, -depth * 0.2), Color.WHITE), Color("a8674a"), "brick")
		Props.box(on, Vector3(0.62, 0.09, 0.62), Vector3(-front * bz, height + 1.93, -depth * 0.2), IstEvler.P_TAS[1])
		Props.box(on, Vector3(0.34, 0.1, 0.34), Vector3(-front * bz, height + 1.98, -depth * 0.2), Color("15110f"))
	# Üst kat pencereleri: kemerli, söveli, parmaklıklı, tahta kepenkli
	var wn := 2 if length < 6.0 else 3
	for k in wn:
		IstEvler._window(on, Vector3(-length / 2.0 + (k + 0.5) * length / wn, gf + up_h * 0.5, fz + over + 0.03), pl, rng, 0, false)
	# Zemin kat: kemerli tahta kapı, küçük demir parmaklıklı pencere, eşik taşı
	var dz := rng.randf_range(-length * 0.2, length * 0.2)
	var dx := -front * dz
	h.set_meta("kapi", Vector3(fx, 0.0, dz))      # açık dünya yolu bu kapıdan girer (yol_satir_p7.gd)
	IstEvler._kapi(on, dx, 1.1, 1.9, fz + 0.01, pl, false, idx % 3 == 0)
	IstEvler._tas(on, Vector3(1.6, 0.14, 0.5), Vector3(dx, 0.07, fz + 0.25), IstEvler.P_TAS[2])
	var sw := dz + (1.6 if dz < 0.0 else -1.6)
	Props.box(on, Vector3(0.5, 0.6, 0.05), Vector3(-front * sw, 1.9, fz + 0.01), Color("1e1a18"))
	Props.cyl(on, 0.25, 0.05, Vector3(-front * sw, 2.2, fz + 0.01), Color("1e1a18"), Vector3(90, 0, 0), 14)
	IstEvler._sove(on, -front * sw, 1.6, 0.25, 0.6, fz, IstEvler.P_TAS[1], 0.12)
	for k in 3:
		Props.box(on, Vector3(0.018, 0.8, 0.018), Vector3(-front * sw - 0.14 + k * 0.14, 1.98, fz + 0.045), Color("2c2a28"))
	IstEvler._th.bitir(on)
	IstEvler._th = null
	IstEvler.topla(on)
	# Kapı yanında duvar kandili: demir kol, zincirle asılı bronz yağ kandili, küçük alev
	if idx % 2 == 0:
		var lx := fx + front * 0.46
		var lz := dz + 0.9
		Props.box(h, Vector3(0.48, 0.035, 0.035), Vector3(fx + front * 0.24, 2.72, lz), Color("26221e"))
		Props.ball(h, 0.03, Vector3(lx, 2.7, lz), Color("26221e"), Vector3(1, 1.4, 1), 5)
		for k in 3:
			var a := k * TAU / 3.0
			Props.cyl(h, 0.005, 0.3, Vector3(lx + cos(a) * 0.045, 2.54, lz + sin(a) * 0.045), Color("26221e"), Vector3(sin(a) * -10, 0, cos(a) * 10), 3)
		Props.ball(h, 0.1, Vector3(lx, 2.36, lz), Color("a8783a"), Vector3(1, 0.42, 1), 8)
		# Alev gündüz sönük (Night.mesaleler yakar); iki kandilin küçük ışığı var ki gece sokağın dibi görünsün
		var alev := Node3D.new()
		alev.name = "KandilAlevi"
		alev.visible = false
		h.add_child(alev)
		Flame.mum(alev, Vector3(lx, 2.395, lz), 0.08)
		var isik: OmniLight3D = null
		if idx == 2 or idx == 6:
			isik = OmniLight3D.new()
			isik.position = Vector3(lx + front * 0.15, 2.5, lz)
			isik.light_color = Color("ffb060")
			isik.light_energy = 0.9
			isik.omni_range = 5.0
			isik.set_meta("base", 0.9)
			isik.visible = false
			h.add_child(isik)
		Night._mesaleler.append([alev, isik, null])
	# Devşirme mermer (spolia): kapının iki yanında antik sütun parçaları ve mermer lento
	if rng.randf() < 0.45:
		# (soluk kutu lento kemerli kapının önünde kapı çerçevesi gibi duruyordu: kalktı; sütunlar gerçek antik gövde)
		for sd in [-0.98, 0.98]:
			load("res://scripts/level/mekan_doku.gd").eskit(Cephe.sutun(h, Vector3(fx + front * 0.16, 0.0, dz + sd), 0.1, 1.95 if sd < 0.0 else 1.3, sd > 0.0))


## İki evin arasındaki dar sokağın (z'de ARA_BOSLUK) üstünde taş-tuğla payanda kemeri: basık yay, iki ucu evlerin
## duvarına oturur. (Sokak boyunca açılıyordu: ayakları 3,5 m yukarıda boşlukta bitiyordu.) Yerel x = dünyanın z'si.
const ARA_BOSLUK := 1.5
func _ara_kemer(p: Vector3) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation.y = PI * 0.5
	_k.add_child(h)
	var yc := ARA_BOSLUK * 0.5
	var ri := 0.98                                  # yayın iç yarıçapı; tepesi 3,95 m
	var oy := 3.95 - ri
	var a0 := acos((yc + 0.04) / ri)
	var n := 13
	var r := ri + 0.17
	for i in n:
		var a := lerpf(a0, PI - a0, (i + 0.5) / n)
		var tugla := i % 2 == 1
		IstEvler._tas(h, Vector3(0.34, r * (PI - 2.0 * a0) / n * 1.1, 1.5 if tugla else 1.54), Vector3(cos(a) * r, oy + sin(a) * r, 0),
			IstEvler.P_TUGLA if tugla else IstEvler.P_TAS[i % 4], Vector3(0, 0, rad_to_deg(a)))
	var rn := RandomNumberGenerator.new()
	rn.seed = int(p.z * 10.0) + 77
	var uc := yc + 0.06                             # taşlar duvarın 6 cm içinde biter
	for kat in 4:      # kemerin omuzları ve üstünde örme taş, harpuşta
		var x := -uc
		while x < uc - 0.02:
			var w := minf(rn.randf_range(0.3, 0.52), uc - x)
			if uc - x - w < 0.14:
				w = uc - x
			if kat > 0 or absf(x + w * 0.5) > 0.3:
				IstEvler._tas(h, Vector3(w - 0.015, 0.2, 1.44), Vector3(x + w * 0.5, 4.18 + kat * 0.21, 0), IstEvler.P_TAS[rn.randi() % 4])
			x += w
	for i in 2:
		IstEvler._tas(h, Vector3(uc - 0.01, 0.09, 1.66), Vector3((i - 0.5) * uc, 4.96, 0), IstEvler.P_TAS[2])
	IstEvler.topla(h)


## Sekizgen mermer havuz: kaideli, silmeli tekne; ortada yivli sütun, kase, su tüküren ağızlar (düz silindirlerdi)
func _cesme(fc: Vector3) -> void:
	var o := OfisKit.new()
	var mr := Color("c2baa8")
	var don := Basis(Vector3.UP, PI / 8.0)
	o.torna(Transform3D(don, fc), [[2.16, 0.0], [2.16, 0.12], [2.04, 0.16], [1.98, 0.22], [1.98, 0.5], [2.03, 0.56], [2.1, 0.6], [2.1, 0.72],
		[2.05, 0.74], [1.76, 0.74], [1.73, 0.7], [1.73, 0.2]], mr, 8)
	for k in 8:      # köşe plasterleri ve ayna taşları
		var a := TAU * k / 8.0      # yüzün ortası (köşelere geliyordu, yarısı taşın içine gömülüydü)
		var b := Basis(Vector3.UP, a)
		o.kutu(Transform3D(b, fc + b * Vector3(0, 0.36, 1.835)), Vector3(1.0, 0.24, 0.03), 0.008, mr.darkened(0.1))
		o.torna(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5), fc + b * Vector3(0, 0.36, 1.85)), [[0.09, 0.0], [0.08, 0.02], [0.03, 0.035], [0.0, 0.04]], mr.lightened(0.05), 14)
	o.torna(Transform3D(Basis(), fc), [[0.42, 0.2], [0.42, 0.32], [0.34, 0.38], [0.36, 0.44], [0.25, 0.5], [0.22, 0.6], [0.2, 1.9], [0.24, 1.96],
		[0.22, 2.0], [0.3, 2.14], [0.52, 2.3], [0.76, 2.42], [0.82, 2.46], [0.8, 2.5], [0.72, 2.47], [0.4, 2.38], [0.1, 2.36]], mr, 28)
	o.torna(Transform3D(Basis(), fc), [[0.1, 2.36], [0.12, 2.5], [0.07, 2.56], [0.13, 2.66], [0.15, 2.76], [0.1, 2.86], [0.03, 2.94], [0.0, 2.98]], Color("a88a42"), 18)
	for k in 12:     # sütunun yivleri
		var a := TAU * k / 12.0
		o.kutu(Transform3D(Basis(Vector3.UP, a), fc + Vector3(sin(a) * 0.212, 1.25, cos(a) * 0.212)), Vector3(0.03, 1.26, 0.02), 0.008, mr.darkened(0.12))
	var ilk := _k.get_child_count()
	o.kur(_k)
	for i in range(ilk, _k.get_child_count()):      # düz beyaz plastik değil, taş dokulu mermer
		if _k.get_child(i) is MeshInstance3D:
			(_k.get_child(i) as MeshInstance3D).material_override = preload("res://scripts/level/moloz.gd").tas_mat()
	for q: Array in [[1.74, 0.6, 8], [0.74, 2.455, 28]]:
		var su := Props.cyl(_k, q[0], 0.02, fc + Vector3(0, q[1], 0), Color("3f6a72"), Vector3(0, 22.5, 0), q[2])
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.2, 0.33, 0.35, 0.86)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = 0.08
		sm.metallic_specular = 0.8
		su.material_override = sm
	var st := SurfaceTool.new()      # kâseden havuza dört ince su
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var y := Vector3(cos(a), 0, -sin(a))
		var d := Vector3(sin(a), 0, cos(a))
		for i in 10:
			for r: Array in [[0, -1], [1, -1], [1, 1], [0, -1], [1, 1], [0, 1]]:
				var t := (i + float(r[0])) / 10.0
				st.set_normal(Vector3.UP)
				st.set_color(Color(0.75, 0.85, 0.88, 0.55 - 0.25 * t))
				st.add_vertex(fc + d * (0.8 + 0.5 * t) + y * float(r[1]) * (0.025 - 0.01 * t) + Vector3.UP * (2.47 - 1.86 * t * t))
	var sw := MeshInstance3D.new()
	sw.mesh = st.commit()
	var wm := StandardMaterial3D.new()
	wm.vertex_color_use_as_albedo = true
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.roughness = 0.1
	sw.material_override = wm
	sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_k.add_child(sw)


func _hayvan(tur: String, p: Vector3, yaw: float) -> void:
	var kd: Dictionary = preload("res://scripts/world/ist/canli_kit.gd").dugum(tur, {"lod": 0, "golge": false})
	var n: Node3D = kd.get("root", null)
	if n == null:
		return
	n.position = p
	n.rotation.y = yaw
	_k.add_child(n)


func _build_street() -> void:
	# Deniz kapısı (başlangıç): surun iç yüzü, kemer ve kule. G22: bölünmüşte kurulmaz (iç mahallenin ortasında 22 m'lik
	# kutu sur olurdu): caddenin güney ucu açık sokak ağzı
	if not bolunmus:
		var gate := Props.solid(_k, Vector3(22, 9, 1.8), Vector3(0, 4.5, 19.2), Color.WHITE)
		Props.set_pattern(gate, Color("fff4e4"), "ashlar")
		Props.box(_k, Vector3(2.4, 3.2, 0.2), Vector3(0, 1.6, 18.25), Color("4a3020"))
		Props.cyl(_k, 1.4, 0.3, Vector3(0, 3.2, 18.25), Color("b0a48c"), Vector3(90, 0, 0), 12)
		var zz := -10.5
		while zz < 11.0:
			Props.make_solid(Props.box(_k, Vector3(0.7, 0.9, 0.9), Vector3(zz, 9.45, 19.2), Color("c8b894")))     # mazgal dişi katı
			zz += 1.6
	# Cadde boyunca evler (iki sıra, aralarda dar sokaklar)
	var heights := [6.2, 7.0, 6.6, 7.4]
	for i in 4:
		_house(Vector3(-7.0, 0, 10.0 - i * 7.0), 5.5, 5.0, heights[i % 4], 1, i)
		_house(Vector3(7.0, 0, 10.0 - i * 7.0), 5.5, 5.0, heights[(i + 2) % 4], -1, i + 5)
	# Evlerin arasındaki dar sokaklarda kemerler
	for i in 3:
		var z := 10.0 - i * 7.0 - 3.5
		for sx in [-7.0, 7.0]:
			_ara_kemer(Vector3(sx, 0, z))
	# Caddenin üstünde çamaşır ipleri
	# (her ipte aynı dört parça aynı sırayla, aynı aralıkla asılıydı; kök boyasının solgun tonları, çoğu boyasız keten)
	var cloth := [Color("e6dcc6"), Color("a8483c"), Color("efe8da"), Color("5c7a94"), Color("cfc2a4"), Color("c9a858"), Color("e6dcc6"), Color("8f7a5c")]
	var ci := RandomNumberGenerator.new()
	ci.seed = 2453
	for k in 3:
		var z: float = [8.3, 1.7, -5.2][k]
		Props.cyl(_k, 0.01, 8.2, Vector3(0, 5.2, z), Color("3a3a3a"), Vector3(0, 0, 90), 3)
		var cx := ci.randf_range(-3.3, -2.5)
		var c := k * 3
		while cx < 3.2:
			Dressing.CAMASIR.asili(_k, Vector3(cx, 5.19, z), ci.randf_range(0.58, 0.82), ci.randf_range(0.66, 0.96), cloth[c % cloth.size()], [0, 3, 1, 0, 2, 1, 3][(c * 3 + k) % 7])
			cx += ci.randf_range(0.92, 1.25) if ci.randf() < 0.7 else ci.randf_range(1.7, 2.4)
			c += 1
	# Meydan: sekizgen havuzlu çeşme, sütun başlığı
	var fc := Vector3(0, 0, -16.0)
	_cesme(fc)
	preload("res://scripts/ses/su_sesi.gd").koy(_k, fc + Vector3(0, 1.2, 0))      # havuz sessiz akıyordu
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 2.0
	cy.height = 0.8
	cs.shape = cy
	col.position = fc + Vector3(0, 0.4, 0)
	col.add_child(cs)
	_k.add_child(col)
	# Güvercinler
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# (kanatları açık, 0,86 m boyunda ve kıpırtısız duruyorlardı: gerçek boyda, eşinen, yaklaşınca havalanan sürü)
	var gk: Array = []
	for k in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.4, 3.6)
		var gp := fc + Vector3(sin(a) * r, 0.1, cos(a) * r)
		rng.randf()
		gk.append(Vector3(gp.x, 0.0, gp.z))
	preload("res://scripts/level/kus_suru.gd").kur(_k, gk, {"ur": 3.0})
	# Pazar tezgâhları (meydanın iki yanında)
	var aw := [Color("b3262d"), Color("d8b040"), Color("3a6a9a"), Color("5a8a4a")]
	var goods := [Color("e0a020"), Color("6a2a4a"), Color("d86a3a"), Color("8aa84a"), Color("e8e0cc")]
	for k in 4:
		# Meydanın evsiz kısmında (cadde evlerinin sonuncusu z -13.75'e kadar iner): batıda -15.2/-20.5, doğuda -19.5/-21.9
		var sp := Vector3(-5.0 if k < 2 else 5.0, 0, ([-15.2, -20.5] if k < 2 else [-19.5, -21.9])[k % 2])
		var face := 1 if k < 2 else -1
		var tz := Props.solid(_k, Vector3(1.0, 0.9, 2.2), sp + Vector3(0, 0.45, 0), Color("7a5a38"))
		tz.get_child(0).visible = false
		# (kutu tezgâh, düz levha tente, altıgen toplardı) damarlı tezgâh, sarkık bez gölgelik, mal; yanında küp ve sepet
		var tg := Node3D.new()
		tg.position = sp
		tg.rotation.y = face * PI * 0.5
		_k.add_child(tg)
		MUTFAK.tezgah_kur(tg, (aw[k] as Color).lerp(Color("8a7a60"), 0.35), ["sebze", "ekmek", "meyve", "balik"][k], 3 + k)
		for c in 2:
			var ap := sp + Vector3(-face * 0.9, 0, -0.6 + c * 1.1)
			MUTFAK.kati(_k, Vector3(0.44, 0.9, 0.44), ap + Vector3(0, 0.45, 0))
			MUTFAK.esya(_k, "esya/el/esya_testi", ap, Vector3(0.5, 0.86, 0.5), 40.0 * c)
	# Caddenin güney ağzında sebzecinin küçük tezgâhı: doğudaki ilk evin duvarında, kaldırımda
	var gs := Vector3(3.92, 0, 11.6)
	var gt := Props.solid(_k, Vector3(0.9, 0.9, 2.1), gs + Vector3(0, 0.45, 0), Color("7a5a38"))
	gt.get_child(0).visible = false
	var gn := Node3D.new()
	gn.position = gs
	gn.rotation.y = -PI * 0.5
	_k.add_child(gn)
	MUTFAK.tezgah_kur(gn, Color("8a7a4e"), "sebze", 9)
	# Yönler: tabelalar
	for d in [[Vector3(-3.0, 0, -20.5), "ΚΑΓΚΕΛΛΑΡΙΑ ↑"], [Vector3(8.5, 0, -18.5), "ΤΕΙΧΗ →"], [Vector3(-8.5, 0, -18.5), "← ΠΑΛΑΤΙΟΝ"]]:
		_yon_tabelasi(d[0], d[1])


## Şehrin silüeti: Ayasofya (1453'te minaresiz), kubbeli kiliseler, Konstantin Sütunu, serviler.
func _build_skyline() -> void:
	if part != "walls":
		_build_aya_exterior()
		LoadingScreen.nabiz("byzcity")
	_build_small_skyline()
	LoadingScreen.nabiz("byzcity")


func _build_aya_exterior() -> void:
	aya_exterior(self)


## Ayasofya'nın dış kabuğu (tek kurucu): bölümün kendi sahnesi (ByzCity, aya parçası) ve tek haritanın uzak görünüşü
## (World1453.far_aya: aynı parçalar birleşik ağa pişirilir) bunu çağırır. host: parçaların ekleneceği düğüm (ByzCity
## yerel çerçevesi: Ayasofya'nın merkezi yerel (−14, −82)).
static func aya_exterior(host: Node3D) -> void:
	var ay := Vector3(-14.0, 0, -82.0)
	var pink := Color("d8a488")
	var lead := Color("8a929c")
	var brick := Color("fff0e6")
	# Gövde: içi gezilebilir kabuk (Ayasofya.build): güneybatı köşesinde galeriye çıkan iç rampanın kulesi,
	# şehre bakan (+z) yüzde narteks ve İmparator Kapısı, karşı uçta (-z) apsis
	# Gövdede iki sıra kemerli pencere ve saçak: kütle düz bir kutu gibi durmasın
	for side in 4:
		var rot := side * 90.0
		var nrm := Basis(Vector3.UP, deg_to_rad(rot)).z
		var tan := Basis(Vector3.UP, deg_to_rad(rot)).x
		# Saçak = çatının korkuluğu (katı): iç yüzü duvarın iç yüzünde, dışa taşmaz (tırmanan oyuncu altına sıkışmasın);
		# üstü kurşun çatıdan 0.6 m yüksek
		Props.solid(host, Vector3(34.1 if side % 2 == 0 else 32.0, 0.7, 1.05), ay + nrm * 16.525 + Vector3(0, 16.7, 0), Color("ecdcc4"), Vector3(0, rot, 0))
		if side % 2 == 1:
			Props.box(host, Vector3(34.4, 0.4, 0.5), ay + nrm * 17.05 + Vector3(0, 8.0, 0), Color("e4d4bc"), Vector3(0, rot, 0))
		for row in [[11.8, 2.6, 1.0], [4.4, 3.0, 1.3]]:
			for i in 7:
				var off := (i - 3) * 3.6
				# Narteks (+z) önünde alt sıra yok; apsis (-z) açıklığının önü boş
				if (side == 0 and row[0] < 8.0) or (side == 2 and absf(off) < 6.0):
					continue
				var wp: Vector3 = ay + nrm * 17.05 + tan * off + Vector3(0, row[0], 0)
				Props.box(host, Vector3(row[2], row[1], 0.2), wp, Color("3a2e34"), Vector3(0, rot, 0))
				Props.ball(host, row[2] * 0.5, wp + Vector3(0, row[1] * 0.5, 0), Color("3a2e34"), Vector3(0.2, 1, 1) if side % 2 == 1 else Vector3(1, 1, 0.2), 8)
	# Gövdeyi bölen kütleler (gerçek Ayasofya gibi): duvar plastırları, kuzey-güney yanlarında basamaklı dev payandalar,
	# çatı kenarlarında kurşun eğik çatılar, kuzey ucunda alçak narteks. Oynanış için çatı (16 m) ve rampa kulesi aynı.
	var dark_brick := brick.darkened(0.1)
	for side in 4:
		var rot := side * 90.0
		var nrm := Basis(Vector3.UP, deg_to_rad(rot)).z
		var tan := Basis(Vector3.UP, deg_to_rad(rot)).x
		for k in 8:
			var off := -12.6 + k * 3.6
			var pp: Vector3 = ay + nrm * 17.15 + tan * off
			if side == 0 or (side == 2 and absf(off) < 6.0):
				continue      # narteks ve rampa kapısının önü; apsis
			# Sığ plastır: duvara tırmanırken kamera içine girmesin
			Props.set_pattern(Props.box(host, Vector3(0.7, 15.6, 0.3), pp + Vector3(0, 7.8, 0) - nrm * 0.05, Color.WHITE, Vector3(0, rot, 0)), dark_brick, "brick")
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var bp := ay + Vector3(sx * 19.0, 0, sz * 8.0)
			# Tepeleri kurşun eğik çatı: üstlerine çıkılıp çatının içinde yürünmesin (yanlarındaki duvara tırmanılır)
			var b1 := Props.solid(host, Vector3(4.0, 12.0, 3.6), bp + Vector3(0, 6.0, 0), Color.WHITE)
			var b2 := Props.solid(host, Vector3(2.6, 18.5, 3.2), bp + Vector3(-sx * 0.6, 9.25, 0), Color.WHITE)
			for bb in [b1, b2]:
				Props.set_pattern(bb, dark_brick, "brick")
				bb.set_meta("no_climb", true)
			Props.prism(host, Vector3(4.2, 1.4, 3.8), bp + Vector3(0, 12.7, 0), lead, Vector3(0, 90, 0)).material_override = Ayasofya.kursun_mat()
			Props.prism(host, Vector3(2.8, 1.2, 3.4), bp + Vector3(-sx * 0.6, 19.1, 0), lead, Vector3(0, 90, 0)).material_override = Ayasofya.kursun_mat()
			Props.box(host, Vector3(0.12, 1.4, 0.7), bp + Vector3(sx * 2.02, 8.0, 0), Color("2a2a30"))
	# Çatı kenarlarında kurşun eğik çatılar (yan nefler): dışta 16 m, timpanona doğru yükselir
	for sx in [-1, 1]:
		var z0 := -12.0
		var z1 := 12.0 if sx > 0 else 4.0     # güneybatıda rampanın çatıya çıktığı yer açık kalır
		var lr := Props.ramp(host, ay + Vector3(sx * 17.0, 16.0, (z0 + z1) * 0.5), ay + Vector3(sx * 12.0, 17.8, (z0 + z1) * 0.5), z1 - z0, lead)
		lr.get_child(0).material_override = Ayasofya.kursun_mat()
		# Uçlarda tuğla alınlık (üçgen): eğik çatının altı açık bir levha gibi görünmesin
		for zz in [z0, z1]:
			var gm := PrismMesh.new()
			gm.size = Vector3(5.0, 1.8, 0.35)
			gm.left_to_right = 0.0 if sx > 0 else 1.0
			var g := MeshInstance3D.new()
			g.mesh = gm
			g.position = ay + Vector3(sx * 14.5, 16.9, zz)
			host.add_child(g)
			Props.set_pattern(g, brick.darkened(0.08), "brick")
	# Narteks ve apsis: Ayasofya.build (içi gezilebilir)
	# Ana kubbe: pencereli kasnak (40 pencere, aralarında payandalar), üstünde sığ, kaburgalı kurşun kubbe
	# Kubbe dış kabukları yalnız üst yarı/kapaksız: içeriden bakınca altın iç kubbenin altında sarkmasınlar
	var drum := Props.cyl(host, 11.0, 3.4, ay + Vector3(0, 17.7, 0), pink, Vector3.ZERO, 40)
	(drum.mesh as CylinderMesh).cap_bottom = false
	(drum.mesh as CylinderMesh).cap_top = false
	drum.material_override = Props.mat(brick, 0.0, false, "brick", false)
	for k in 40:
		var a := TAU * k / 40.0
		Props.box(host, Vector3(0.62, 1.5, 0.2), ay + Vector3(sin(a) * 11.02, 17.9, cos(a) * 11.02), Color("2a2a30"), Vector3(0, rad_to_deg(a), 0))
		var b := a + TAU / 80.0
		if pow(sin(b) * 11.3 / 8.2, 2.0) + pow((absf(cos(b)) * 11.3 - 9.0) / 7.38, 2.0) < 0.62:
			continue      # büyük yarım kubbenin içinde kalır: dışarıdan görünmez, içeride altın yarım kubbeden sarkıyordu
		Props.box(host, Vector3(0.45, 2.8, 0.9), ay + Vector3(sin(b) * 11.3, 17.6, cos(b) * 11.3), brick.darkened(0.12), Vector3(0, rad_to_deg(b), 0))
	# Kubbe eteği silmesi: kapaksız halka (kapaklı silindir içeriden altın kubbenin ortasını örtüyordu)
	var skirt := Props.cyl(host, 11.35, 0.35, ay + Vector3(0, 19.45, 0), Color("ecdcc4"), Vector3.ZERO, 40)
	(skirt.mesh as CylinderMesh).cap_top = false
	(skirt.mesh as CylinderMesh).cap_bottom = false
	# Kontursuz: kontur kabuğu (ters yüzler) içeriden koyu bir kubbe gibi görünüyordu
	_dome_shell(Props.ball(host, 11.1, ay + Vector3(0, 19.5, 0), lead, Vector3(1.0, 0.42, 1.0), 40), lead)
	# Kaburgalar artık kurşunun kendi dikişleri (kursun_kubbe.gd); 60 küçük kutu kubbeden kopuk tahta gibi duruyordu
	# Ana eksende iki büyük yarım kubbe, onlara yaslanan küçük yarım kubbeler (eksedralar); hepsi çatının içinde kalır
	for s in [-1, 1]:
		# İçeri düşen parçalar kesilir (ana kubbenin ve yarım kubbenin içinden gri hilal gibi görünüyorlardı)
		_dome_shell(Props.ball(host, 8.2, ay + Vector3(0, 16.0, s * 9.0), lead, Vector3(1.0, 0.62, 0.9), 28), lead, [Vector3(0, 10.95, 0)], ay)
		for k in 9:
			var a := PI * (k + 0.5) / 9.0 - PI * 0.5
			Props.box(host, Vector3(0.5, 0.9, 0.15), ay + Vector3(sin(a) * 8.16, 16.5, s * (9.0 + cos(a) * 7.36)), Color("2a2a30"), Vector3(0, rad_to_deg(a) if s > 0 else 180.0 - rad_to_deg(a), 0))
		for sx in [-1, 1]:
			_dome_shell(Props.ball(host, 3.8, ay + Vector3(sx * 6.5, 16.0, s * 12.9), lead, Vector3(1.0, 0.62, 0.85), 16), lead, [Vector3(0, 10.95, 0), Vector3(0, 7.1, s * 9.4)], ay)
	# Yan duvarlar (timpanon): kasnağın iki yanında, kemerli pencere dizili büyük duvarlar
	for sx in [-1, 1]:
		var tpos := ay + Vector3(sx * 11.5, 18.2, 0)
		Props.set_pattern(Props.solid(host, Vector3(0.8, 4.4, 13.0), tpos, Color.WHITE), brick, "brick")
		Props.box(host, Vector3(1.0, 0.35, 13.4), tpos + Vector3(0, 2.3, 0), Color("ecdcc4"))
		for row in 2:
			for i in 7:
				var wp := tpos + Vector3(sx * 0.42, -1.0 + row * 1.9, -4.8 + i * 1.6)
				Props.box(host, Vector3(0.1, 1.1, 0.55), wp, Color("2a2a30"))
				Props.ball(host, 0.275, wp + Vector3(0, 0.55, 0), Color("2a2a30"), Vector3(0.3, 1, 1), 8)
	for s in [-1, 1]:
		for sx in [-1, 1]:
			if s > 0:
				continue      # güneybatı: rampa kulesi; güneydoğu: narteks
			# Payanda kuleleri: kubbeyi kapatmayacak kadar alçak, tepesi eğimli
			var tw := Props.solid(host, Vector3(5, 19, 5), ay + Vector3(sx * 16.0, 9.5, s * 16.0), pink)
			Props.set_pattern(tw, brick.darkened(0.06), "brick")
			tw.set_meta("no_climb", true)
			Props.prism(host, Vector3(5.2, 1.4, 5.2), ay + Vector3(sx * 16.0, 19.7, s * 16.0), lead).material_override = Ayasofya.kursun_mat()
	Props.box(host, Vector3(0.2, 2.5, 0.2), ay + Vector3(0, 25.3, 0), Color("d8b040"))
	Props.box(host, Vector3(1.4, 0.2, 0.2), ay + Vector3(0, 26.0, 0), Color("d8b040"))


func _build_small_skyline() -> void:
	var k0 := _k
	if bolunmus:
		_k = saray_kok
	# Kubbeli küçük kiliseler
	for c: Vector3 in KILISELER:
		if _kilise_var(c):
			_mahalle_kilisesi(c)
	# Konstantin Sütunu (porfir, halkalı)
	var cp := Vector3(-22.0, 0, -52.0)
	if part != "walls":
		_column(cp)
	_cypress_list()
	_k = k0


const KILISELER := [Vector3(-17.0, 0, 6.0), Vector3(17.5, 0, 8.0), Vector3(14.0, 0, -48.0)]
const KILISE_YARI := Vector2(4.75, 3.35)      # yerdeki yarı boyu (x, z)


func _kilise_var(p: Vector3) -> bool:
	# G22: bölünmüşte doğu kilisesi (x 13,5…21,5) bölme çizgisinin üstünde: kurulmaz (sur dibinde yapı yok)
	return _in_part(p.z) and not (bolunmus and p.x + 4.0 > BOLME_X)


## Kubbeli küçük mahalle kilisesi, dünyanın kilise kitiyle (IstKB). Hub'da +x batıdır: apsis doğuda (−x), kapı batıda
## (+x). Kapısız, penceresiz, apsissiz ve kuzey-güney uzanan dolu bir tuğla kutuydu.
func _mahalle_kilisesi(p: Vector3) -> void:
	var h := Node3D.new()
	h.position = p + Vector3(0.7, 0, 0)
	h.rotation.y = PI * 0.5                        # kit: apsis −z, kapı +z
	h.set_meta("tohum", int(absf(p.x) * 7.0 + absf(p.z)))
	_k.add_child(h)
	var b := IstKB.new(h, 1.0, 0, "mahalle_kilisesi")
	var st := b.stone
	var hb := 5.4
	var yx := 3.15                                 # gövdenin yarı eni ve yarı boyu
	var yz := 3.7
	b.sb(Vector3.ZERO, Vector3(yx * 2.0, hb, yz * 2.0), st, "ashlar").set_meta("facade", true)
	b.sb(Vector3(0, hb, 0), Vector3(yx * 2.0 + 0.3, 0.14, yz * 2.0 + 0.3), IstKB.TILE, "tiles")
	b.gable(Vector3(0, hb + 0.1, 0), 3.5, 1.5, yz * 2.0 + 0.35, IstKB.TILE, true)
	b.gable(Vector3(0, hb + 0.1, 0), 3.5, 1.5, yx * 2.0 + 0.35, IstKB.TILE, false)
	b.ridge(Vector3(0, hb + 1.6, 0), yz * 2.0 + 0.35)
	b.ridge(Vector3(0, hb + 1.6, 0), yx * 2.0 + 0.35, false)
	# kasnak, saçak halkası, kubbe ve haç
	var ky := hb + 1.0
	var kr := 1.72
	b.sc(Vector3(0, ky, 0), kr, 2.3, st, "ashlar", 12)
	b.sc(Vector3(0, ky + 2.25, 0), kr * 1.09, 0.18, IstKB.STONE_D, "", 12)
	b.dome(Vector3(0, ky + 2.42, 0), kr * 1.06, 1.25, 12, 1.1)
	for i in 12:
		if i % 3 != 1:
			var a := (i + 0.5) * TAU / 12.0
			var yon := Vector3(sin(a), 0, cos(a))
			b.win(Vector3(0, ky + 0.85, 0) + yon * (kr * cos(PI / 12.0)), yon, 0.34, 0.95)
	# apsis: dokuz kenarlı yarım silindir, koni çatı, üç pencere
	b.sc(Vector3(0, 0, -yz), 1.55, 4.1, st, "ashlar", 9)
	b.sc(Vector3(0, 4.1, -yz), 1.68, 0.95, IstKB.TILE, "tiles", 9, 0.05)
	for ad: float in [140.0, 180.0, 220.0]:
		var d2 := Vector3(sin(deg_to_rad(ad)), 0, cos(deg_to_rad(ad)))
		b.win(Vector3(0, 1.5, -yz) + d2 * (1.55 * cos(PI / 9.0)), d2, 0.4, 1.4)
	# batı yüzü: kemerli kapı, üstünde ikiz pencere; yanlarda kemerli pencereler
	b.door(Vector3(0, 0, yz), Vector3(0, 0, 1), 1.4, 2.2)
	for s: float in [-1.0, 1.0]:
		b.win(Vector3(s * 0.36, 3.5, yz), Vector3(0, 0, 1), 0.42, 1.0)
		for wz: float in [-2.3, 0.0, 2.3]:
			b.win(Vector3(s * yx, 2.3, wz), Vector3(s, 0, 0), 0.5, 1.5)
	b.band_ring(Vector3.ZERO, yx, yz, 1.35, 0.14, true)
	b.band_ring(Vector3.ZERO, yx, yz, hb - 0.4)
	b.semantron(Vector3(2.2, 3.1, yz), Vector3(0, 0, 1))
	b.flush()


func _column(cp: Vector3) -> void:
	column_parts(func(kind: String, sz: Vector3, at: Vector3, c: Color, solid: bool) -> void:
		if solid:
			Props.set_pattern(Props.solid(_k, sz, cp + at, Color.WHITE), c, "ashlar")
		elif kind == "box":
			Props.set_pattern(Props.box(_k, sz, cp + at, Color.WHITE), c, "ashlar")
		else:
			Props.cyl(_k, sz.x, sz.y, cp + at, c, Vector3.ZERO, 12))


## Konstantin Sütunu (tek kurucu): kaide, porfir gövde, altın halkalar. emit(tür, boyut, konum, renk, katı); silindirde
## boyut.x yarıçap, boyut.y boy. Bölümün sahnesi (ByzCity._column) ve tek haritanın forumdaki sütunu (HornWorld) kullanır.
const COLUMN_TOP := 29.0          # gövdenin tepesi (kaidenin dibinden)
const COLUMN_UST := 31.1          # başlığın üstü (haç bunun üstünde): kuş konan ve bakılan yer
static func column_parts(emit: Callable) -> void:
	emit.call("box", Vector3(4, 3, 4), Vector3(0, 1.5, 0), Color("e8e0cc"), true)
	emit.call("cyl", Vector3(1.4, 26.0, 0), Vector3(0, 16.0, 0), Color("5a3036"), false)      # porfir: koyu mor kırmızı (güneşte pembe duruyordu)
	for k in 7:
		emit.call("cyl", Vector3(1.5, 0.35, 0), Vector3(0, 5.0 + k * 3.6, 0), Color("d8b040"), false)
	# Tepesi (12. yüzyıl): heykel fırtınada devrilince Manuel Komnenos taş sırası, mermer başlık ve büyük haç koydurdu
	for q: Array in [[2.7, 0.7, 0.35], [2.95, 0.5, 0.95], [3.4, 0.9, 1.65]]:
		emit.call("box", Vector3(q[0], q[1], q[0]), Vector3(0, COLUMN_TOP + float(q[2]), 0), Color("d8ceb8"), false)
	emit.call("box", Vector3(0.26, 3.4, 0.26), Vector3(0, COLUMN_UST + 1.7, 0), Color("b89038"), false)
	emit.call("box", Vector3(0.26, 0.26, 1.9), Vector3(0, COLUMN_UST + 2.35, 0), Color("b89038"), false)


func _cypress_list() -> void:
	# Serviler
	var rng := RandomNumberGenerator.new()
	rng.seed = 330
	for p in [Vector3(-11.5, 0, 14.0), Vector3(11.5, 0, 15.0), Vector3(-12.0, 0, -6.0), Vector3(12.5, 0, -9.0),
			Vector3(-20.0, 0, -22.0), Vector3(-21.0, 0, -6.0), Vector3(20.0, 0, -28.0), Vector3(22.0, 0, 2.0),
			Vector3(-30.0, 0, 8.0), Vector3(-9.5, 0, -44.0), Vector3(9.0, 0, -45.0), Vector3(-34.0, 0, -30.0)]:
		# İnce sokak servisi (eski taban yarıçapı 0,9 m'lik koni yakından dev külah gibiydi; biri de evin çıkmasının
		# içinden çıkıyordu). Bütün yapılar kurulunca boşsa dikilir (_plant_cypresses), çarpışması kendi kutusu.
		if _in_part(p.z):
			var v := Vector4(p.x, p.y, p.z, rng.randf_range(0.95, 1.3))
			# G22: bölünmüşte serviler iç mahallede (sur parçasında ağaç yok)
			if not bolunmus:
				_cypress_spots.append(v)
			elif p.x < BOLME_X - 1.0:
				_cypress_ic.append(v)


## İkon ressamı köşesi: üç ayaklı şövale, üstünde yarım kalmış ikon (altın zemin, hale, figür), boya çanakları,
## palet, yere dayalı bitmiş ikonlar ve küçük bir tabela. Ressam şövaleye bakar (şövale onun önünde, kuzeyde).
func _build_painter(ep: Vector3) -> void:
	var e := ep + Vector3(0, 0, -1.0)
	# Şövale: üç ayak ve tuval rafı
	# (kutulardan pano, kürelerden aziz ve çubuk ayaklardı) yontma ayaklı şövale; panoda boyanmış ikona, alt yarısı daha
	# astar ve kalem çizgisi
	MUTFAK.direkler(_k, [[e + Vector3(-0.42, -0.02, -0.12), e + Vector3(-0.1, 1.92, 0.12), 0.027], [e + Vector3(0.42, -0.02, -0.12), e + Vector3(0.1, 1.92, 0.12), 0.027],
		[e + Vector3(0, -0.02, 0.72), e + Vector3(0, 1.88, 0.14), 0.027]], Color("6b4a30"), 63)
	MUTFAK.kalaslar(_k, [[MUTFAK.kalas_xf(Vector3(0.95, 0.045, 0.13), e + Vector3(0, 0.625, -0.07)), Color("7a5636")]])
	var ic := e + Vector3(0, 1.15, 0.0)
	_ikona(_k, Transform3D(Basis.from_euler(Vector3(deg_to_rad(6.0), PI, 0)), ic + Vector3(0, 0, -0.05)), Vector2(0.78, 0.98), true)
	# Boya sandığı: çanaklarda toz boyalar (lapis mavisi, kırmızı, yeşil, altın varak kutusu)
	var bx := ep + Vector3(0.75, 0, -0.35)
	MUTFAK.sandik(_k, bx, Vector3(0.6, 0.45, 0.4), 0.0)
	var pig := [Color("1f3f9a"), Color("b8322a"), Color("3a7a4a"), Color("e8c040"), Color("f2ead8")]
	var of := OfisKit.new()
	for k in pig.size():
		var pp := bx + Vector3(-0.23 + k * 0.105, 0.452, -0.03 + 0.09 * (k % 2))
		of.torna(Transform3D(Basis(), pp), [[0.022, 0.0], [0.026, 0.004], [0.044, 0.026], [0.047, 0.036], [0.043, 0.036], [0.038, 0.028], [0.0, 0.027]], [Color("a4603c"), Color("94542f"), Color("b0714a")][k % 3], 18)
		of.torna(Transform3D(Basis(), pp + Vector3(0, 0.0275, 0)), [[0.038, 0.0], [0.024, 0.005], [0.0, 0.009]], pig[k], 14)
	# Fırçalar kavanozda
	var kv := bx + Vector3(0.21, 0.452, -0.13)
	of.torna(Transform3D(Basis(), kv), [[0.03, 0.0], [0.045, 0.012], [0.052, 0.055], [0.04, 0.1], [0.046, 0.12], [0.039, 0.12], [0.034, 0.1], [0.0, 0.098]], Color("8a5232"), 18)
	for k in 4:
		var uc := kv + Vector3(-0.05 + k * 0.035, 0.31 + 0.02 * (k % 2), 0.02 * (k % 3) - 0.02)
		of.boru(kv + Vector3(0, 0.08, 0), uc, 0.0045, Color("6a4628"))
		var yf := (uc - kv).normalized()
		of.boru(uc, uc + yf * 0.012, 0.0062, Color("b89a5a"))
		of.boru(uc + yf * 0.012, uc + yf * 0.04, 0.005, [Color("3a2a1e"), Color("8a2b22"), Color("4a3422"), Color("24365e")][k])
	of.kur(_k)
	# Bitmiş ikonlar (sandığa dayalı, yere basar)
	for k in 3:
		var ip := ep + Vector3(-0.9 - k * 0.05, 0.3, -0.2 + k * 0.45)
		_ikona(_k, Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(12.0)) * Basis(Vector3.UP, PI * 0.5), ip), Vector2(0.45, 0.6), false)
	# Tabela: "ΕΙΚΟΝΟΓΡΑΦΟΣ" (ikon ressamı)
	var tb := ep + Vector3(-1.4, 0, 0.6)
	MUTFAK.direkler(_k, [[tb + Vector3(0, -0.1, -0.05), tb + Vector3(0.01, 1.76, -0.05), 0.036]], Color("6b4a30"), 64)
	MUTFAK.esya(_k, "esya_kalas", tb + Vector3(0, 1.415, 0), Vector3(1.15, 0.27, 0.045), 0.0, {"ana": "", "ton": Color(1.3, 1.22, 1.08)})
	preload("res://scripts/level/el_yazi.gd").tabela(_k, "ΕΙΚΟΝΟΓΡΑΦΟΣ", tb + Vector3(0, 1.55, 0.028), 24, Color("5a2a2a"), Vector3.ZERO, 1.0)
	Props.interactable(_k, "npc:painter", Vector3(1.4, 2.0, 1.6), ep + Vector3(0, 1.0, -0.3))


## Pano ikona (xf: panonun ortası, resim +z yüzünde): kenarı pahlı tahta, boyalı yüz (IconArt). yarim: altı astar ve kalem çizgisi
static var _ik_mat: Array = []
static func _ikona(n: Node3D, xf: Transform3D, boy: Vector2, yarim: bool) -> void:
	if _ik_mat.is_empty():
		var tam := IconArt.hodegetria().get_image()
		tam.clear_mipmaps()
		tam.resize(300, 400, Image.INTERPOLATE_LANCZOS)
		for y in 2:
			var im := tam.duplicate() as Image
			if y == 1:
				var g := im.get_width()
				var h := im.get_height()
				for py in range(int(h * 0.46), h):
					for px in g:
						var kiyi := h * (0.56 + 0.045 * sin(px * 0.06) + 0.025 * sin(px * 0.23 + 1.0))
						if py < kiyi:
							continue
						var c := im.get_pixel(px, py)
						var c2 := im.get_pixel(mini(px + 2, g - 1), mini(py + 2, h - 1))
						var fark := absf(c.get_luminance() - c2.get_luminance())
						var as_ := Color("ece3cf").darkened(0.03 * sin(px * 0.7 + py * 0.11) + 0.03)
						im.set_pixel(px, py, as_.lerp(Color("5a4636"), clampf((fark - 0.05) * 6.0, 0.0, 0.8)))
			im.generate_mipmaps()
			var m := StandardMaterial3D.new()
			m.albedo_texture = ImageTexture.create_from_image(im)
			m.roughness = 0.5
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			_ik_mat.append(m)
	var o := OfisKit.new()
	o.kutu(xf, Vector3(boy.x, boy.y, 0.034), 0.007, Color("5c3a22"))
	for s: float in [-1.0, 1.0]:
		o.kutu(xf * Transform3D(Basis(), Vector3(s * (boy.x * 0.5 - 0.022), 0, 0.017)), Vector3(0.044, boy.y, 0.014), 0.005, Color("7a4c2a"))
		o.kutu(xf * Transform3D(Basis(), Vector3(0, s * (boy.y * 0.5 - 0.022), 0.017)), Vector3(boy.x, 0.044, 0.014), 0.005, Color("7a4c2a"))
	o.kur(n)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = boy - Vector2(0.086, 0.086)
	q.name = "Ikona_Yuzu"
	q.mesh = qm
	q.material_override = _ik_mat[1 if yarim else 0]
	q.transform = xf * Transform3D(Basis(), Vector3(0, 0, 0.0185))
	n.add_child(q)


## Dış kubbe: yalnız üst yarı ve kontursuz (Ayasofya'nın içinden bakınca altın kubbeyi örtmesin).
## kes: [Vector3(x, yarıçap, z)…] ay'a göre dikey silindirler; bütünüyle içinde kalan üçgenler atılır.
static func _dome_shell(mi: MeshInstance3D, col: Color, kes: Array = [], ay := Vector3.ZERO) -> void:
	var sm := mi.mesh as SphereMesh
	mi.mesh = Ayasofya.shell_mesh(sm.radius, 1.0, 0.0, TAU, 0.0, PI / 2.0, maxi(16, sm.radial_segments), 8, true)
	if not kes.is_empty():
		var ar := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, v.size(), 3):
			var ic := false
			for k: Vector3 in kes:
				var hep := true
				for j in 3:
					var p := mi.transform * v[i + j] - ay
					hep = hep and Vector2(p.x - k.x, p.z - k.z).length() < k.y
				ic = ic or hep
			if not ic:
				for j in 3:
					st.set_normal(n[i + j])
					st.add_vertex(v[i + j])
		mi.mesh = st.commit()
	KUBBE.giydir(mi, sm.radius)      # kurşun levhalar (düz griydi)


const KUBBE := preload("res://scripts/level/kursun_kubbe.gd")
const Cephe := preload("res://scripts/level/cephe.gd")
const Kaldirim := preload("res://scripts/level/kaldirim.gd")
const KENAR := preload("res://scripts/level/kaldirim_kenar.gd")


## Aralıklı barikat: size/pos boyunca ~9 m'lik kalas perdeler, aralarında 3,5 m geçit. Perdeler katı (2,6 m),
## geçitlerden şehrin geri kalanına yürünür.
func _open_barricade(d: Dressing, size: Vector3, pos: Vector3, piece := 9.0, gap := 3.5) -> void:
	var along_x := size.x > size.z
	var length := maxf(size.x, size.z)
	var n := maxi(1, int(round((length + gap) / (piece + gap))))
	var pl := (length - gap * (n - 1)) / n if n > 1 else length
	if n == 1 and length > piece + gap:
		pl = length - gap
	for i in n:
		var c := -length * 0.5 + pl * 0.5 + i * (pl + gap)
		var p := pos + (Vector3(c, 0, 0) if along_x else Vector3(0, 0, c))
		var sz := Vector3(pl, 2.6, 0.3) if along_x else Vector3(0.3, 2.6, pl)
		var bw := Props.solid(_k, sz, Vector3(p.x, 1.3, p.z), Color.WHITE)
		bw.get_child(0).visible = false
		_barricade(d, sz, Vector3(p.x, 1.3, p.z))


## Kuşatma barikatı: sınır kutusu boyunca kalas perde (sivri uçlu, düzensiz), iki kuşak, payandalar ve dibinde
## sandık ve fıçı. Yalnız görüntü; çarpışmayı sınır kutusu verir. Evlerin içinde kalan kısmı zaten görünmez.
func _barricade(d: Dressing, size: Vector3, pos: Vector3) -> void:
	var along_x := size.x > size.z
	var length := maxf(size.x, size.z)
	d.at(Vector3(pos.x, 0, pos.z), 0.0 if along_x else PI / 2.0)
	var x := -length / 2.0
	var i := 0
	while x < length / 2.0:
		var w := d.rng.randf_range(0.16, 0.24)
		var h := d.rng.randf_range(2.1, 2.6)
		var col: Color = d._pick(Dressing.WOOD)
		var tilt := Vector3(d.rng.randf_range(-3, 3), 0, d.rng.randf_range(-2.5, 2.5))
		d.box(Vector3(w, h, 0.07), Vector3(x + w / 2.0, h / 2.0, 0), col, tilt)
		d.prism(Vector3(w, 0.18, 0.07), Vector3(x + w / 2.0, h + 0.09, 0), col, tilt)
		x += w + 0.015
		i += 1
	for y in [0.55, 1.75]:
		d.box(Vector3(length, 0.12, 0.08), Vector3(0, y, 0.07), Color("5a3e26"))
		d.box(Vector3(length, 0.12, 0.08), Vector3(0, y, -0.07), Color("5a3e26"))
	# Payandalar ve dipte yığın (iki yana, aralıklı)
	var k := -length / 2.0 + 1.2
	while k < length / 2.0 - 0.8:
		var sgn := 1.0 if d.rng.randf() < 0.5 else -1.0
		d.box(Vector3(0.12, 2.0, 0.12), Vector3(k, 0.85, sgn * 0.55), Color("6b4a2e"), Vector3(sgn * 35.0, 0, 0))
		var r := d.rng.randf()
		if r < 0.35:
			var cs := d.rng.randf_range(0.5, 0.7)
			d.crate(Vector3(k + 0.9, 0, -sgn * 0.5), cs, d.rng.randf_range(-15, 15))
			d.solid(Vector3(cs + 0.1, cs, cs + 0.1), Vector3(k + 0.9, cs / 2.0, -sgn * 0.5))
		elif r < 0.6:
			d.barrel(Vector3(k + 0.9, 0, -sgn * 0.5))
			d.solid(Vector3(0.62, 0.84, 0.62), Vector3(k + 0.9, 0.42, -sgn * 0.5))
		elif r < 0.75:
			d.sack(Vector3(k + 0.7, 0, sgn * 0.45))
			d.solid(Vector3(0.6, 0.6, 0.5), Vector3(k + 0.7, 0.3, sgn * 0.45))
		k += d.rng.randf_range(2.2, 3.4)


## Ayasofya'ya tırmanış (yan görev): kançılaryanın arkasından meydana yol, güneybatı köşesindeki kulede galeriye
## çıkan iç rampa (gerçekteki gibi), çatıda tetik. Kubbe ve yarım kubbeler katı: içlerinden geçilmez.
const AYA := Vector3(-14.0, 0, -82.0)
const ROOF_Y := 16.45     # yürünen çatı = görünen kurşun örtü (Ayasofya._roof_grid)

## Çatıdaki yarım kubbe ve iki eksedranın izi (AYA'ya göre): [orta, x yarıçapı, z yarıçapı]
const AYA_KUBBE := [[Vector3(0, 0, 9.0), 8.2, 7.38], [Vector3(6.5, 0, 12.9), 3.8, 3.23], [Vector3(-6.5, 0, 12.9), 3.8, 3.23]]

func _build_ayasofya_climb() -> void:
	# Meydan ve yol zemini (oyun alanı zemini z=-50'de biter)
	Props.set_pattern(Props.solid(_k, Vector3(60, 0.2, 61), Vector3(-14, -0.1, -80.5), Color.WHITE), Color("fff8ec"), "cobble")
	# Sınır: meydan ve yol. Çarpışma yüksek ve görünmez; üstüne görünür bir kuşatma barikatı (kalas perde, payanda,
	# sandık) çizilir ki sokak açık görünüp de yürünemez olmasın (oyuncu: "görünmez engel var")
	var dr := Dressing.new(1453)
	# Meydanın ve yolun kenarında aralıklı barikatlar (geçitlerden şehrin geri kalanına yürünür; batı kenarı açık)
	for spec in [[Vector3(0.3, 6, 46), Vector3(-37, 3, -82)], [Vector3(0.3, 6, 46), Vector3(9, 3, -82)],
			[Vector3(46, 6, 0.3), Vector3(-14, 3, -105)], [Vector3(8.5, 6, 0.3), Vector3(-32.75, 3, -59)],
			[Vector3(6.5, 6, 0.3), Vector3(5.75, 3, -59)], [Vector3(0.3, 6, 18), Vector3(2.5, 3, -50)],
			# Batı: yoldan Konstantin Sütunu'nun dibine açılan köşe
			[Vector3(0.3, 6, 4.5), Vector3(-16.5, 3, -43.25)], [Vector3(12.0, 6, 0.3), Vector3(-22.5, 3, -45.5)],
			[Vector3(0.3, 6, 13.5), Vector3(-28.5, 3, -52.25)]]:
		_open_barricade(dr, spec[0], spec[1])
	dr.build(_k)
	# Kubbe kasnağı ve yarım kubbeler: çatıda yürürken içlerine girilmesin
	var drum := StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 11.8      # kasnak payandaları (11.75 m) dahil: kamera içlerine girmesin
	cyl.height = 12.0
	dcs.shape = cyl
	drum.position = AYA + Vector3(0, 22.0, 0)
	drum.set_meta("no_climb", true)      # görünmez: tırmanılıp kubbenin üstünde havada yürünmesin
	drum.add_child(dcs)
	_k.add_child(drum)
	for sgn in [-1, 1]:
		# Eksedralar dahil; güneyde rampa kulesinin (x < -8) üstüne taşmaz
		var x0 := -8.0 if sgn > 0 else -10.5
		var hd := Props.solid(_k, Vector3(10.5 - x0, 5.0, 7.6), AYA + Vector3((10.5 + x0) * 0.5, 18.5, sgn * 12.6), Color.WHITE)
		hd.get_child(0).visible = false
		# Katısı görünen kurşun kubbelere uyar (tek büyük kutu boş çatıda görünmez duvar oluyordu); güneyde rampa kulesine taşmaz
		Props.elips_kati(hd, AYA_KUBBE.map(func(k: Array) -> Array: return [AYA + (k[0] as Vector3) * Vector3(1, 1, sgn), k[1], k[2]]), 16.0, 21.0, AYA.x - 8.0 if sgn > 0 else -INF)
		hd.set_meta("no_climb", true)
	# Çatının kenarı: saçak korkuluğu (_build_skyline, katı ve görünür)
	# Galeriye çıkan iç rampa (gerçekteki gibi): güneybatı köşesindeki kulenin içinde, orta ayağın çevresinde dönen
	# taş rampa. Basamak yok; İmparatoriçe galeriye atla çıkabilirdi. Kapı güney yüzde zeminde; rampa çatı hizasında
	# biter, sahanlıktan çatıya çıkılır. Dışarıda iskele ya da merdiven yok.
	var brick := Color("fff0e6")
	var inner := Color("e8d8c4")
	var c := AYA + Vector3(-12.5, 0, 12.5)     # kule ortası (x -31..-22, z -74..-65)
	var door_w := 2.6
	# Güney ve batı duvarları (kuzey ve doğu: gövdenin yüzleri), kapı ve üstünde kemer
	var sw := 9.0
	var side_w := (sw - door_w) * 0.5
	for sx in [-1, 1]:
		Props.set_pattern(Props.solid(_k, Vector3(side_w, 16, 0.6), c + Vector3(sx * (door_w * 0.5 + side_w * 0.5), 8, 4.2), Color.WHITE), brick, "brick")
	Props.set_pattern(Props.solid(_k, Vector3(door_w, 12.6, 0.6), c + Vector3(0, 3.4 + 6.3, 4.2), Color.WHITE), brick, "brick")
	# Kapı: mermer söveler, lento, üstünde kemerli alınlık ve eşik; içeride sıcak kandil ışığı (kapı uzaktan seçilsin)
	var marble := Color("ece2d0")
	for sx in [-1, 1]:
		Props.box(_k, Vector3(0.4, 3.4, 0.35), c + Vector3(sx * (door_w * 0.5 + 0.15), 1.7, 4.62), marble)
	Props.box(_k, Vector3(door_w + 0.9, 0.55, 0.35), c + Vector3(0, 3.35, 4.62), marble)
	Props.ball(_k, door_w * 0.55, c + Vector3(0, 3.62, 4.55), Color("3a2e34"), Vector3(1, 0.62, 0.1), 12)
	Props.box(_k, Vector3(door_w + 0.9, 0.16, 0.8), c + Vector3(0, 0.08, 4.7), marble)
	Props.box(_k, Vector3(door_w + 1.2, 0.3, 0.4), c + Vector3(0, 3.65 + door_w * 0.34 + 0.2, 4.62), marble)
	var dl := OmniLight3D.new()
	dl.position = c + Vector3(0, 2.2, 2.6)
	dl.light_color = Color("ffb870")
	dl.light_energy = 1.4
	dl.omni_range = 4.0
	_k.add_child(dl)
	Props.set_pattern(Props.solid(_k, Vector3(0.6, 16, sw), c + Vector3(-4.2, 8, 0), Color.WHITE), brick, "brick")
	# Kulenin çatıdan yükselen üst kısmı (payanda kulesi silüeti): yalnız dış iki yüz
	Props.set_pattern(Props.solid(_k, Vector3(sw, 3, 0.6), c + Vector3(0, 17.5, 4.2), Color.WHITE), brick.darkened(0.06), "brick")
	Props.set_pattern(Props.solid(_k, Vector3(0.6, 3, sw), c + Vector3(-4.2, 17.5, 0), Color.WHITE), brick.darkened(0.06), "brick")
	# Orta ayak ve rampa: 2.5 tur, 16 m
	Props.set_pattern(Props.solid(_k, Vector3(2.4, 16, 2.4), c + Vector3(0, 8, 0), Color.WHITE), inner, "ashlar")
	Props.set_pattern(Props.solid(_k, Vector3(7.8, 0.2, 7.8), c + Vector3(0, -0.05, 0), Color.WHITE), inner, "cobble")
	var n := 60
	var turns := 2.5
	var r := 2.6
	for k in n:
		var a := TAU * turns * k / n
		var b := TAU * turns * (k + 1) / n
		var pa := c + Vector3(sin(a) * r, ROOF_Y * k / n, cos(a) * r)
		var pb := c + Vector3(sin(b) * r, ROOF_Y * (k + 1) / n, cos(b) * r)
		Props.set_pattern(Props.ramp(_k, pa, pb, 1.6, Color.WHITE), inner, "ashlar")
		if k % 10 == 5:
			var l := OmniLight3D.new()
			l.position = (pa + pb) * 0.5 + Vector3(0, 2.0, 0)
			l.light_color = Color("ffc080")
			l.light_energy = 1.1
			l.omni_range = 5.0
			_k.add_child(l)
			lights.append(l)
	# Rampanın ağzından çatıya sahanlık (kuzeye, gövdenin üstüne)
	var top := c + Vector3(0, ROOF_Y, -r)
	Props.solid(_k, Vector3(2.4, 0.2, 2.2), top + Vector3(0, -0.1, -1.9), inner.darkened(0.1))   # rampanın dış kenarından başlar: altından geçilirken baş çarpmaz
	load("res://scripts/level/kule_tepesi.gd").kur(_k)      # rampa çatıdan yukarı, seyir düzlüğüne döner
	# Tabela: kapının yanında
	_yon_tabelasi(c + Vector3(3.2, 0, 6.0), "ΑΝΑΒΑΘΡΑ ↑")
	# Yolun başında yön tabelası (kançılaryanın arkası)
	_yon_tabelasi(Vector3(-6.0, 0, -44.0), "ΑΓΙΑ ΣΟΦΙΑ ↑")
	# Konstantin Sütunu'nda dilek (yan görev) ve meydanda ikon ressamı (yan karakter)
	Props.interactable(_k, "ev:column", Vector3(4.6, 3.0, 4.6), Vector3(-22.0, 1.5, -52.0))
	var ep := Vector3(-32.0, 0, -61.0)   # rampa kapısının ve narteksin önünü kapatmasın
	_build_painter(ep)
	var painter := Person.new({"coat": Color("3a5a8a"), "pants": Color("2a2a30"), "hat": "kamelaukion", "beard": true, "hair": Color("3a2a1e")})
	painter.set_meta("gderi_tip", "biz_saray")      # G25b: kadro modeli tipi
	painter.position = ep
	painter.rotation.y = PI
	_k.add_child(painter)
	painter.set_activity("paint")
	# Çatıda tetik: görev, Tolga'nın cümlesi, aşağıdan bir memurun bağırışı
	# (tepe_tetik: çatıya ya da kule tepesine ayak basınca; yükseklik kutusu rampada ve duvarda asılıyken çalıyordu)
	preload("res://scripts/level/tepe_tetik.gd").kur(_k, AABB(AYA + Vector3(-17.0, 15.6, -17.0), Vector3(34.0, 7.0, 34.0)), func(pl: Player) -> void:
		# Nihat uçarak konarsa Tolga'nın cümlesi yok (seyir defteri kendi repliğini söyler)
		if pl.powers:
			return
		GameState.flags["climbed_ayasofya"] = true
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if hud:
			# Fetih günü ve sonrası (31o, 39o…): şehir Sultan'ın; ne karşıda otağ var ne aşağıda form isteyen Rum memur
			if CityLife.chapter_of(self) in CityLife.CONQUEST:
				hud.bark("SPK_TOLGA", "D_AYA_TOP_AFTER", 5.0)
				return
			# Siste (24) ne surlar ne otağ görünür: "Surlar, Haliç, karşıda Fatih'in otağı" sözü söylenmez
			if _env and _env.fog_enabled and _env.fog_density >= 0.01:
				return
			hud.bark("SPK_TOLGA", "D_AYA_TOP", 5.0)
			get_tree().create_timer(5.2, false).timeout.connect(func():
				if is_instance_valid(hud):
					hud.bark("SPK_CLERK", "D_AYA_CLERK", 4.5)))


## Şehri doldurur: oyun alanlarının dışında kalan her yere ev blokları, çevreye surlar,
## uzağa daha basit çatılar ve ufka tepeler. Uzaktaki evler dış hatsız ve az parçalı çizilir.
const _RESERVED := [
	Rect2(-10.0, -23.0, 20.0, 41.0),   # ana cadde, ilk sıra evler, meydan
	Rect2(-34.0, -18.5, 67.0, 8.5),    # doğu-batı caddesi (saray ↔ surlar), 8 m
	Rect2(-16.0, -42.0, 32.0, 19.0),   # kançılarya ve önündeki revak
	Rect2(29.0, -60.0, 22.0, 85.0),    # kara surları
	Rect2(21.0, -12.0, 13.0, 19.0),    # Giustiniani'den çıkış kapısına giden yol
	Rect2(-34.0, -25.0, 14.0, 22.0),   # saray (salonun doğu ucu x −15,5: aradaki ev _build_fill'de geri çekilir)
	Rect2(-22.0, 1.0, 10.0, 10.0),     # kilise (batı)
	Rect2(12.5, 3.0, 10.0, 10.0),      # kilise (doğu)
	Rect2(9.0, -53.0, 10.0, 10.0),     # kilise (kuzey)
	Rect2(-26.0, -56.0, 8.0, 8.0),     # Konstantin Sütunu
	Rect2(-36.0, -104.0, 44.0, 44.0),  # Ayasofya
	Rect2(-16.0, -62.0, 18.0, 22.0),   # kançılaryanın arkasından Ayasofya meydanına giden yol
]


## Servileri yalnız boş yerlere diker: bir evin, çıkmanın, tezgâhın içine düşen yer atlanır (eskiden ağaç
## yandaki evin alt katından ya da çıkmasının içinden çıkıyordu). Gövde boyunca ince bir silindirle yoklanır.
func _plant_cypresses() -> void:
	if not is_inside_tree():
		return              # uzak görünüş için sahne dışında kuruldu (far_hub): servi dikilmez
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_plant_in(self, _cypress_spots)
	# G22: iç mahallenin servileri kendi kökünde (kökün yereli = hub yereli)
	if saray_kok != null and not _cypress_ic.is_empty():
		_plant_in(saray_kok, _cypress_ic)


func _plant_in(root: Node3D, spots: Array[Vector4]) -> void:
	if spots.is_empty():
		return
	var sp := get_world_3d().direct_space_state
	var shape := CylinderShape3D.new()
	shape.radius = 0.6
	shape.height = 5.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	var xs: Array = []
	for v: Vector4 in spots:
		var base := root.to_global(Vector3(v.x, v.y, v.z))
		# Zemine oturt (eski koniler sokağın 0,8 m üstünde başlıyordu)
		var g := sp.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3(0, 2.0, 0), base + Vector3(0, -3.0, 0)))
		if not g.is_empty():
			base.y = (g["position"] as Vector3).y
		q.transform = Transform3D(Basis.IDENTITY, base + Vector3(0, 0.25 + shape.height * 0.5, 0))
		if not sp.intersect_shape(q, 1).is_empty():
			continue
		xs.append(Transform3D(Basis.from_scale(Vector3(1.0, v.w, 1.0)), root.to_local(base)))
	if xs.is_empty():
		return
	var mi := Scenery.scatter(root, Scenery.cypress_slim_mesh(), xs, [], null, 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if GameState.autotest:
		print("CYPRESS planted=%d skipped=%d" % [xs.size(), spots.size() - xs.size()])


func _reserved(x: float, z: float, pad: float) -> bool:
	for r in _RESERVED:
		var rr: Rect2 = r
		if rr.grow(pad).has_point(Vector2(x, z)):
			return true
	return false


func _fill_mat(color: Color, pattern: String) -> StandardMaterial3D:
	var m := Props.mat(color, 0.0, false, pattern, false)
	return Kaldirim.sivali(m) as StandardMaterial3D if pattern == "plaster" else m


func _fbox(size: Vector3, pos: Vector3, m: Material, rot_y := 0.0, solid := false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = m
	_k.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)


## Ağaç gövdesinin çarpışması (dallar görünür ama içinden geçilmesin): yerden h'ye r yarıçaplı silindir.
func _trunk(p: Vector3, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = p + Vector3(0, h * 0.5, 0)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	body.add_child(cs)
	_k.add_child(body)


## İki dönük dikdörtgen ([orta, yarı en, yarı boy, dönüş]; en yerel x) birbirine değiyor mu
static func _ev_degiyor(a: Array, b: Array, pay: float) -> bool:
	for k: Array in [[a, b], [b, a]]:
		var p: Array = k[0]
		var q: Array = k[1]
		var px := Vector2(cos(p[3]), -sin(p[3]))
		var pz := Vector2(sin(p[3]), cos(p[3]))
		var qx := Vector2(cos(q[3]), -sin(q[3])) * (float(q[1]) + pay)
		var qz := Vector2(sin(q[3]), cos(q[3])) * (float(q[2]) + pay)
		var ara: Vector2 = q[0] - p[0]
		if absf(ara.dot(px)) >= float(p[1]) + pay + absf(qx.dot(px)) + absf(qz.dot(px)):
			return false
		if absf(ara.dot(pz)) >= float(p[2]) + pay + absf(qx.dot(pz)) + absf(qz.dot(pz)):
			return false
	return true


## Kurulmuş evlere değen evin değdiği yüzü geri çekilir, öbür yüzü yerinde kalır (eskiden 1,5 m'ye kadar iç içeydiler).
## pay: üst katın 25 cm taşması ve iki cm aralık. Döner: [orta, en, boy]
static func _ev_sigdir(c: Vector2, w: float, d: float, rot: float, evler: Array) -> Array:
	const PAY := 0.27
	var ux := Vector2(cos(rot), -sin(rot))
	var uz := Vector2(sin(rot), cos(rot))
	for q: Array in evler:
		var ara: Vector2 = q[0] - c
		# hangi yüz: iki yönde de araya göre en az giren
		var gx: float = w * 0.5 + float(q[1]) - absf(ara.dot(ux))
		var gz: float = d * 0.5 + float(q[2]) - absf(ara.dot(uz))
		var adim := 0
		while adim < 24 and _ev_degiyor([c, w * 0.5, d * 0.5, rot], q, PAY):
			adim += 1
			if gx < gz:
				w -= 0.1
				c -= ux * (0.05 * signf(ara.dot(ux)))
			else:
				d -= 0.1
				c -= uz * (0.05 * signf(ara.dot(uz)))
	return [c, w, d]


func _build_fill() -> void:
	# Uzak zemin: oyun alanının ötesine uzanan kaldırım ve toprak
	# Yalnız karada (şehir x -84..36, Haliç kıyısı z 21): 400×400 m'lik levha denizin 18 cm üstünde kalıp suyu
	# açık taş rengiyle örtüyordu (uzaktan ve uçarken "beyaz deniz")
	# Tek haritada yalnız parçanın dikdörtgeni (çevresi dünyanın şehri)
	var fr := Rect2(-84.0, -240.0, 120.0, 261.0)
	if part == "walls":
		fr = Rect2(-46.0, -48.0, 82.0, 69.0)
	elif part == "aya":
		fr = Rect2(-46.0, -114.0, 64.0, 76.0)
	# G22: bölünmüşte uzak zemin iki parça (iç mahalle saray_kok'ta, sur parçası self'te); evlerin yer/boy/renk kararı
	# bölünmemiş dikdörtgenle verilir (rng aynı sırayla çekilir), sur parçasına düşen ev çekildikten sonra atılır
	var k0 := _k
	var atik: Node3D = null
	var atik_dress: Dressing = null
	if bolunmus:
		_k = saray_kok
		# levhalar döşemenin kenarlarından 0,3 m içeride biter (aynı yan düzlemde titreşmesin: ZFIGHT)
		var ir := Rect2(IC_RECT.position + Vector2(0.0, 0.3), Vector2(BOLME_X - 0.3 - IC_RECT.position.x, IC_RECT.size.y - 1.3))
		_fbox(Vector3(ir.size.x, 0.1, ir.size.y), Vector3(ir.get_center().x, -0.07, ir.get_center().y), _fill_mat(Color("b8ad96"), "concrete"))
		_k = self
		var sx1 := (SurHub.HUB_IC_X if (sur_yeni or eski_yeni) else 36.0) - 0.3
		var sx0 := BOLME_X + 0.3
		_fbox(Vector3(sx1 - sx0, 0.1, ir.size.y - 0.6), Vector3((sx1 + sx0) * 0.5, -0.07, ir.get_center().y), _fill_mat(Color("b8ad96"), "concrete"))
		_k = saray_kok
	else:
		_fbox(Vector3(fr.size.x, 0.1, fr.size.y), Vector3(fr.get_center().x, -0.07, fr.get_center().y), _fill_mat(Color("b8ad96"), "concrete"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	var ek_rng := RandomNumberGenerator.new()
	ek_rng.seed = 1205
	var plasters := [Color("e8c890"), Color("d89a78"), Color("efe0c4"), Color("c8a0a0"), Color("b8c4c0"), Color("e0b070"), Color("d8b89a")]
	var roof_m := _fill_mat(Color("fff0e8"), "tiles")
	var stone_m := _fill_mat(Color("fff4e4"), "ashlar")
	var cell := 6.6
	var face_dress := Dressing.new(1204)
	if bolunmus or with_cell:
		atik = Node3D.new()
		atik_dress = Dressing.new(1204)
		atik_dress.rng = face_dress.rng        # aynı sayı dizisi: atılan evin cephesi de diziyi tüketir
	# Kurulmuş yapıların yerdeki dönük dikdörtgenleri [orta, yarı en, yarı boy, dönüş]: yeni ev değerse geri çekilir
	var evler: Array = []
	for ki: Vector3 in KILISELER:
		if _kilise_var(ki):
			evler.append([Vector2(ki.x, ki.z), KILISE_YARI.x, KILISE_YARI.y, 0.0])
	var z := 17.0
	while z > -125.0:
		var x := -74.0
		while x < 34.0:
			var cx := x + rng.randf_range(-0.8, 0.8)
			var cz := z + rng.randf_range(-0.8, 0.8)
			if not _reserved(cx, cz, 2.2) and (part == "all" or fr.grow(-3.0).has_point(Vector2(cx, cz))):
				# Zindan hücresine (Bölüm 6) giren ev de sayıları çekildikten sonra atılır: tabanının üçte biri evin içindeydi
				var hucrede := with_cell and Rect2(CELL_START.x - 3.0, CELL_START.z - 4.0, 7.5, 8.0).grow(3.0).has_point(Vector2(cx, cz))
				var at_ev := hucrede or (bolunmus and cx > BOLME_X - 3.0)
				_k = atik if at_ev else (saray_kok if bolunmus else k0)
				var fd := atik_dress if at_ev else face_dress
				var w := rng.randf_range(4.6, 6.2)
				var d := rng.randf_range(4.6, 6.2)
				var h := rng.randf_range(5.0, 9.5)
				if BizansIc.salon_var() and Rect2(cx - w * 0.5 - 0.6, cz - d * 0.5 - 0.6, w + 1.2, d + 1.2).intersects(BizansIc.SALON_DIS):
					# KARAR 12: salonun güneyindeki evin kuzey yüzü geri çekilir (arada dar geçit), güney yüzü yerinde kalır
					var kes := maxf(BizansIc.SALON_DIS.end.y + 1.0 - (cz - d * 0.5), 0.0)
					d -= kes
					cz += kes * 0.5
				# G18: tek haritanın parçaları ("walls", "aya") oyuncunun yürüdüğü alan: dolgu evlerinin hepsi tam model (taş zemin
				# kat, pencereli cephe, kapı, kiremit). Ölçü hub'ın ortasındaydı (0, −10): "aya" parçasının (24, 25, 26, 31o, 44b)
				# bütün evleri, hub'ın köşeleri penceresiz pastel kutu kalıyordu (KUTU YASAĞI). Uzak hub (far_hub: sahne dışında
				# kurulur, pişirilir) da öyle: açık dünyada yanına yürünüyor; 300 m ötesinde zaten sade kopyası çizilir.
				# Ek evlerin kapı/kepenk seçimi ayrı sayı dizisinden (ana dizi aynı kalır: evlerin yeri, boyu, rengi değişmez).
				var near0 := Vector2(cx, cz).distance_to(Vector2(0, -10)) < 45.0
				var near := near0 or part != "all"
				var rot := deg_to_rad(rng.randf_range(-6, 6))
				var pm: Color = plasters[rng.randi() % plasters.size()]
				if not at_ev:
					var yer := _ev_sigdir(Vector2(cx, cz), w, d, rot, evler)
					cx = yer[0].x
					cz = yer[0].y
					w = yer[1]
					d = yer[2]
					evler.append([yer[0], w * 0.5, d * 0.5, rot])
				# Gövde: yakındakiler taş zemin kat + sıvalı üst kat, uzaktakiler tek parça
				if near:
					var body := StaticBody3D.new()
					body.position = Vector3(cx, 0, cz)
					body.rotation.y = rot
					_k.add_child(body)
					var cs := CollisionShape3D.new()
					var bs := BoxShape3D.new()
					bs.size = Vector3(w, h, d)
					cs.shape = bs
					cs.position = Vector3(0, h / 2.0, 0)
					body.add_child(cs)
					if near0:
						body.set_meta("wall", true)   # görünür duvar sayılsın (sokak dolgusu dibine eşya koyar)
					body.set_meta("facade", true)   # pencereli cephe: üstüne ayrıca süs penceresi konmasın
					_fbox(Vector3(w, 3.0, d), Vector3(cx, 1.5, cz), stone_m, rot)
					_fbox(Vector3(w + 0.5, h - 3.0, d + 0.5), Vector3(cx, 3.0 + (h - 3.0) / 2.0, cz), _fill_mat(pm, "plaster"), rot)
					# Dört cephe: kepenkli pencereler, kat kirişi; bir cephede kapı
					var r2 := rng if near0 else ek_rng
					var door_side := r2.randi() % 4
					var shutter: Color = [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")][r2.randi() % 4]
					for side in 4:
						var fy := rot + side * PI / 2.0
						var half := (d if side % 2 == 0 else w) / 2.0
						var fw := w if side % 2 == 0 else d
						fd.at(Vector3(cx, 0, cz) + Vector3(0, 0, half + 0.01).rotated(Vector3.UP, fy), fy)
						fd.house_face(fw, h, side == door_side, shutter, 3.0, 0.25)
				else:
					_fbox(Vector3(w, h, d), Vector3(cx, h / 2.0, cz), _fill_mat(pm, "plaster"), rot)
					# Uzaktakiler de katı olsun: yürüyen halk evlerin içinden geçmesin
					var fb := StaticBody3D.new()
					fb.position = Vector3(cx, 0, cz)
					fb.rotation.y = rot
					_k.add_child(fb)
					var fcs := CollisionShape3D.new()
					var fbs := BoxShape3D.new()
					fbs.size = Vector3(w, h, d)
					fcs.shape = fbs
					fcs.position = Vector3(0, h / 2.0, 0)
					fb.add_child(fcs)
					fb.set_meta("facade", true)
				# Kiremit çatı (onda biri düz dam). Kimi evde kasnaksız, düz kırmızı bir yarım küre vardı: o evler de kiremitli
				var roll := rng.randf()
				var rise := rng.randf_range(1.2, 1.8)
				var turn := rng.randf() < 0.5
				if roll < 0.9:
					var ck := StaticBody3D.new()      # çatının katısı: dama çıkan kiremidin içine gömülmesin
					ck.position = Vector3(cx, h, cz)
					ck.rotation.y = rot + (PI / 2.0 if turn else 0.0)
					ck.set_meta("facade", true)
					_k.add_child(ck)
					Kit.cati_katisi(ck, Vector3.ZERO, 0.0, (d if turn else w) + 0.9, (w if turn else d) + 0.9, rise + (0.4 if near and Kit.has_village() else 0.0), 0.45)
				if roll < 0.9 and near and Kit.has_village():
					# Yakındakiler: oluklu kiremit (dönükse boyları takas et ki saçak gövdeyi örtsün)
					Kit.roof(_k, Vector3(cx, h, cz), rot + (PI / 2.0 if turn else 0.0), (d if turn else w) + 0.9, (w if turn else d) + 0.9, rise + 0.4)
				elif roll < 0.9:
					var roof := MeshInstance3D.new()
					var prm := PrismMesh.new()
					prm.size = Vector3((d if turn else w) + 0.9, rise, (w if turn else d) + 0.9)      # dönükse boylar takas (saçak gövdeyi örtsün)
					roof.mesh = prm
					roof.position = Vector3(cx, h + prm.size.y / 2.0, cz)
					roof.rotation.y = rot + (PI / 2.0 if turn else 0.0)
					roof.material_override = roof_m
					_k.add_child(roof)
				if rng.randf() < 0.35:
					# düz damda baca dama oturur (çatıya göre konunca 35 cm havada duruyordu)
					_fbox(Vector3(0.5, 1.3, 0.5), Vector3(cx + w * 0.25, h + (1.0 if roll < 0.9 else 0.6), cz), _fill_mat(Color("a8674a"), "brick"), rot)
				# Arada bir servi (yeri şimdilik not edilir; bütün yapılar kurulunca boş olanlara dikilir)
				if rng.randf() < 0.12:
					var tp := Vector3(cx + w / 2.0 + 1.2, 0.8, cz)
					if not _reserved(tp.x, tp.z, 0.5):
						var cv := Vector4(tp.x, tp.y, tp.z, rng.randf_range(0.85, 1.15))
						if not bolunmus and not at_ev:
							_cypress_spots.append(cv)
						elif not at_ev and tp.x < BOLME_X - 1.0:
							_cypress_ic.append(cv)
			x += cell
		z -= cell
	if bolunmus:
		_k = saray_kok
	if atik != null:
		atik.free()
	face_dress.build(_k)
	_k = k0
	_plant_cypresses.call_deferred()
	if part == "aya":
		return
	# G22: bölünmüşte Haliç tarafı suru ve dört kulesi kurulmaz (iç mahallenin ortasında 70 m'lik kutu sur olurdu)
	if bolunmus:
		return
	# Çevre surları: güneyde Haliç tarafı, batıda Marmara tarafı (tek haritada sur parçasının güney duvarı kalır)
	var wall_m := _fill_mat(Color("fff0e0"), "ashlar")
	if part == "walls":
		for seg in [[Vector3(-28.5, 5.0, 19.4), Vector3(35, 10, 2)], [Vector3(27.5, 5.0, 19.4), Vector3(33, 10, 2)]]:
			var wb := Props.solid(_k, seg[1], seg[0], Color.WHITE)
			(wb.get_child(0) as MeshInstance3D).material_override = wall_m
		var kk := -45.0
		while kk < 44.0:
			if absf(kk) > 11.5:
				_fbox(Vector3(0.7, 0.9, 1.0), Vector3(kk, 10.45, 19.4), wall_m, 0.0, true)
			kk += 1.6
		for tx in [-40.0, -18.0, 16.0, 38.0]:
			_fbox(Vector3(6, 15, 6), Vector3(tx, 7.5, 19.4), wall_m, 0.0, true)
		return
	for seg in [[Vector3(-42.5, 5.0, 19.4), Vector3(63, 10, 2)], [Vector3(27.5, 5.0, 19.4), Vector3(33, 10, 2)],
			[Vector3(-80.0, 5.0, -52.0), Vector3(2, 10, 146)]]:
		var body := Props.solid(_k, seg[1], seg[0], Color.WHITE)
		(body.get_child(0) as MeshInstance3D).material_override = wall_m
	var k := -73.0
	while k < 44.0:
		if absf(k) > 11.5:
			_fbox(Vector3(0.7, 0.9, 1.0), Vector3(k, 10.45, 19.4), wall_m, 0.0, true)
		k += 1.6
	# Burçlar katı (surdan şehre 2 m taşar; eskiden içine yürünüyordu)
	for tz in [-120.0, -96.0, -72.0, -48.0, -24.0, 0.0]:
		_fbox(Vector3(6, 15, 6), Vector3(-80.0, 7.5, tz), wall_m, 0.0, true)
	for tx in [-64.0, -40.0, -18.0, 16.0, 38.0]:
		_fbox(Vector3(6, 15, 6), Vector3(tx, 7.5, 19.4), wall_m, 0.0, true)
	# Ufuk, deniz ve sur dışı: _build_far_view (OuterWorld, kuzey mahalleleri, Galata)


## Haliç'in karşısı (uçarak gidilir): Galata ve kulesi, Haliç ağzında zincir, içeride Hristiyan gemileri,
## dışarıda Osmanlı donanması; seyir noktaları.
## ÇALIŞMIYOR (part == "all" artık kurulmuyor): _build_north, _chora ve _build_fill'deki çevre surları da yalnız buradan.
func _build_far_view() -> void:
	var tower := CityPanorama.galata_view(self, Vector3(0, 0, 228.0), PI * 0.5)
	_build_north()
	LoadingScreen.nabiz("byzcity")
	OuterWorld.build(self, {
		"y0": 0.0, "wl": -0.3, "seed": 330, "center": Vector2(0, -150), "extent": 4000.0,
		"inner": [Rect2(-84, -704, 120, 725), Rect2(-384, -704, 300, 569), Rect2(-259, 202, 420, 384)],
		"water": [Rect2(-4200, 21, 8400, 207), Rect2(-4200, -139, 4116, 160), Rect2(-4200, -4200, 3816, 4061), Rect2(-4200, 228, 3941, 700)],
		"camps": [Rect2(70, -1500, 1000, 1470), Rect2(180, 240, 700, 500)],
		"inner_colors": [Color("9a8c72"), Color("9a8c72"), Color("74844c")],
		"towns": [],
	})
	var a := Vector3(-128.0, -0.25, 24.0)
	var b := Vector3(-128.0, -0.25, 226.0)
	CityPanorama.chain(self, a, b, 12.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 428
	for i in 5:
		CityPanorama._ship(self, Vector3(rng.randf_range(-100.0, 60.0), -0.3, rng.randf_range(70.0, 190.0)), rng.randf() * 0.5, Color("e8e0c8"), Color("7a2a2a"))
	for i in 8:
		CityPanorama._ship(self, Vector3(rng.randf_range(-320.0, -190.0), -0.3, rng.randf_range(40.0, 260.0)), rng.randf() * TAU, Color("f0e8d8"), Color("c8262f"))
	landmarks = [
		["AYASOFYA", AYA + Vector3(0, 24.0, 0), 40.0],
		["KONSTANTIN", Vector3(-22.0, 12.0, -52.0), 20.0],
		["BLAKHERNA", Vector3(-30.0, 10.0, -14.0), 22.0],
		["SURLAR", Vector3(40.0, 14.0, -20.0), 24.0],
		["GALATA", to_local(tower), 34.0],
		["ZINCIR", (a + b) * 0.5 + Vector3(0, 6.0, 0), 45.0],
	]


## Kuzey mahalleleri (uçarak gidilir): oynanan sokakların ardında şehir sürer. Hafif tepeli arazi (çarpışmalı),
## sokak ızgarasında evler (CityStream: yaklaşınca ayrıntı), semt kiliseleri, surların dibinde Khora Manastırı;
## doğuda kara surları (iç sur, burçlar, dış sur, hendek) kuzeye uzanır, batıda Marmara deniz surları.
func _build_north() -> void:
	var hf := func(x: float, z: float) -> float:
		var s := smoothstep(0.0, 70.0, -135.0 - z)
		return s * (4.0 + 4.0 * sin(x * 0.03 + 1.0) * cos(z * 0.018))
	var cf := func(x: float, z: float, h: float) -> Color:
		return Color("9a8c72").darkened(0.05 * (sin(x * 0.13) * cos(z * 0.11) + 0.5))
	CityPanorama.terrain(self, -384.0, 36.0, -704.0, -132.0, hf, cf)
	# Oynanan sokakların altında düz zemin (uzaktaki dolgu evler boşlukta durmasın; Nihat aralarına konabilir)
	var core := Props.solid(_k, Vector3(120, 0.2, 154), Vector3(-24.0, -0.22, -56.0), Color("9a8c72"))
	(core.get_child(0) as MeshInstance3D).material_override = Props.mat(Color("9a8c72"), 0.0, false, "", false)
	var chora := Vector3(4.0, 0, -560.0)
	chora.y = hf.call(chora.x, chora.z)
	var stream := CityStream.new()
	stream.name = "Stream"
	_k.add_child(stream)
	CityPanorama.region_lots(stream, self, Rect2(-378, -700, 408, 558), 0.04, 17.0, 13.0, hf, [Rect2(chora.x - 24, chora.z - 26, 48, 52)], 330)
	stream.finish()
	_chora(chora)
	# Surlar: MeshKit (tek örgü) + çarpışma kutuları
	CityStream.materials()
	var k := MeshKit.new()
	var body := StaticBody3D.new()
	_k.add_child(body)
	var stone := Color("d8ccb4")
	var addb := func(pos: Vector3, size: Vector3):
		k.box(Transform3D(Basis(), pos), size, stone)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		body.add_child(cs)
	var z := -40.0
	while z > -700.0:
		var g: float = hf.call(34.0, z)
		addb.call(Vector3(34.0, g + 5.0, z - 12.0), Vector3(3.0, 14.0, 24.0))
		addb.call(Vector3(34.0, g + 7.0, z - 24.0), Vector3(6.5, 18.0, 6.5))
		addb.call(Vector3(45.0, g + 2.5, z - 12.0), Vector3(2.2, 9.0, 24.0))
		for m in 8:
			k.box(Transform3D(Basis(), Vector3(34.0, g + 12.6, z - 1.5 - m * 3.0)), Vector3(3.0, 1.2, 1.2), stone.darkened(0.05))
			k.box(Transform3D(Basis(), Vector3(45.0, g + 7.6, z - 1.5 - m * 3.0)), Vector3(2.2, 1.0, 1.1), stone.darkened(0.05))
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				k.box(Transform3D(Basis(), Vector3(34.0 + sx * 2.6, g + 16.7, z - 24.0 + sz * 2.6)), Vector3(1.2, 1.4, 1.2), stone)
		k.box(Transform3D(Basis(), Vector3(34.0, g + 5.0, z - 12.0 + 0.0)).translated_local(Vector3(1.52, 1.0, 0)), Vector3(0.05, 0.4, 24.0), Color("8a4a36"))
		# Hendek (su)
		k.box(Transform3D(Basis(), Vector3(53.0, g - 0.6, z - 12.0)), Vector3(8.0, 0.2, 24.0), Color("4a6a7a"))
		z -= 24.0
	# Deniz surları: kuzey mahallelerinin batısı (x = -382) ve oynanan sokakların kuzeyi boyunca (z = -137)
	z = -137.0
	while z > -700.0:
		var g: float = hf.call(-382.0, z)
		addb.call(Vector3(-382.0, g + 3.0, z - 10.0), Vector3(2.5, 10.0, 20.0))
		for m in 7:
			k.box(Transform3D(Basis(), Vector3(-382.0, g + 8.6, z - 1.5 - m * 2.8)), Vector3(2.5, 1.1, 1.1), stone.darkened(0.05))
		if int(-z) % 40 < 20:
			addb.call(Vector3(-382.0, g + 5.0, z), Vector3(6.0, 14.0, 6.0))
		z -= 20.0
	var x := -382.0
	while x < -82.0:
		var g: float = hf.call(x, -137.0)
		addb.call(Vector3(x + 10.0, g + 3.0, -137.0), Vector3(20.0, 10.0, 2.5))
		for m in 7:
			k.box(Transform3D(Basis(), Vector3(x + 1.5 + m * 2.8, g + 8.6, -137.0)), Vector3(1.1, 1.1, 2.5), stone.darkened(0.05))
		if int(-x) % 40 < 20:
			addb.call(Vector3(x, g + 5.0, -137.0), Vector3(6.0, 14.0, 6.0))
		x += 20.0
	var mi := MeshInstance3D.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.arrays())
	am.surface_set_material(0, CityStream._mat)
	mi.mesh = am
	_k.add_child(mi)


## Khora (Kariye) Manastırı: tuğla-taş bantlı kilise, pencereli kasnaklı ana kubbe, dış narteks ve iki küçük
## kubbe, yanında şapel (parekklesion), avluda servi ve kuyu.
func _chora(p: Vector3) -> void:
	var brick := Color("b0603f")
	var n := Node3D.new()
	n.position = p
	_k.add_child(n)
	Props.set_pattern(Props.solid(n, Vector3(14, 12, 18), Vector3(0, 5.0, 0), Color.WHITE), brick, "brick")
	Props.cyl(n, 4.6, 3.0, Vector3(0, 12.5, 0), Color("c8a890"), Vector3.ZERO, 16)
	for i in 12:
		var a := TAU * i / 12.0
		Props.box(n, Vector3(0.5, 1.8, 0.1), Vector3(cos(a) * 4.62, 12.6, sin(a) * 4.62), Color("2e2630"), Vector3(0, rad_to_deg(-a) + 90.0, 0))
	Props.ball(n, 4.8, Vector3(0, 14.0, 0), Color("7a8898"), Vector3(1, 0.7, 1), 16)
	Props.set_pattern(Props.solid(n, Vector3(18, 8, 6), Vector3(0, 3.0, 11.5), Color.WHITE), brick.lightened(0.08), "brick")
	for sx in [-5.5, 5.5]:
		Props.cyl(n, 2.0, 1.4, Vector3(sx, 7.6, 11.5), Color("c8a890"), Vector3.ZERO, 12)
		Props.ball(n, 2.1, Vector3(sx, 8.3, 11.5), Color("7a8898"), Vector3(1, 0.7, 1), 12)
	for i in 5:
		var wp := Vector3(-7.2 + i * 3.6, 3.2, 14.55)
		Props.box(n, Vector3(1.6, 2.6, 0.1), wp, Color("2e2630"))
		Props.ball(n, 0.8, wp + Vector3(0, 1.3, 0), Color("2e2630"), Vector3(1, 1, 0.12), 8)
	Props.set_pattern(Props.solid(n, Vector3(6, 9, 16), Vector3(-10.0, 3.5, 1.0), Color.WHITE), brick.darkened(0.05), "brick")
	Props.ball(n, 2.4, Vector3(-10.0, 8.6, 2.0), Color("7a8898"), Vector3(1, 0.7, 1), 12)
	Props.cyl(n, 0.6, 7.5, Vector3(12.0, 3.75, 10.0), Color("2e4a2a"), Vector3.ZERO, 7, 0.05)
	Props.cyl(n, 0.6, 7.0, Vector3(13.5, 3.5, 5.0), Color("2e4a2a"), Vector3.ZERO, 7, 0.05)
	Props.cyl(n, 1.0, 0.9, Vector3(9.0, 0.45, 16.0), Color("d8ccb4"), Vector3.ZERO, 12)


func world_forms() -> Array:
	if world:
		return World1453.flight_data(world)["forms"]
	var gv := get_node("GalataView") as Node3D
	var out: Array = [[1, to_global(AYA + Vector3(0, 31.5, 0))], [8, to_global(Vector3(-128.0, 5.0, 125.0))],
		[11, to_global(Vector3(34.0, 17.6, -34.0))]]
	for f in CityPanorama.galata_form_spots():
		out.append([f[0], gv.to_global(f[1])])
	return out


func world_perches() -> Array:
	if world:
		return World1453.flight_data(world)["perches"]
	var gv := get_node("GalataView") as Node3D
	return [["aya", to_global(AYA + Vector3(0, 28.0, 0)), 9.0],
		["galata", gv.to_global(CityPanorama._on(CityPanorama.GALATA_TOWER) + Vector3(0, 44.6, 0)), 9.5]]


func world_landmarks() -> Array:
	if world:
		return World1453.flight_data(world)["landmarks"]
	var out: Array = []
	for l in landmarks:
		out.append([l[0], to_global(l[1]), l[2]])
	return out


## Sokak hayatı: halk, keşiş, satıcılar, kedi. Satıcılar tezgâhın arkasında, iki amfora arasında durur
## (tezgâhın içinde değil).
func _build_life() -> void:
	var people := [
		[Vector3(-5.95, 0, -15.25), {"coat": Color("6a3a5a"), "robe": Color("6a3a5a"), "skin": Color("e0b08a"), "hair": Color("3a2a1e"), "skirt": true}],
		[Vector3(5.95, 0, -19.55), {"coat": Color("3a5a6a"), "robe": Color("3a5a6a"), "beard": true, "hat": "hood", "skin": Color("d9a07a")}],
		[Vector3(-2.4, 0, -14.2), {"coat": Color("1e1e22"), "robe": Color("1e1e22"), "beard": true, "hat": "kamelaukion", "hair": Color("8a8a8a"), "skin": Color("e0b08a")}],
		[Vector3(2.8, 0, -17.8), {"coat": Color("a86a3a"), "pants": Color("5a4028"), "mustache": true, "skin": Color("c89070")}],
		[Vector3(-2.2, 0, 4.5), {"coat": Color("7a8a5a"), "robe": Color("7a8a5a"), "skin": Color("e8b894"), "hair": Color("5a3a1e"), "skirt": true, "hat": "bun"}],
		[Vector3(2.6, 0, -4.0), {"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")}],
		[Vector3(-3.0, 0, -24.0), {"coat": Color("d8c8a8"), "robe": Color("d8c8a8"), "beard": true, "skin": Color("c89070")}],
		# caddenin güney ağzı bomboştu: kapı önünde laflayan iki komşu, tezgâhının başında sebzeci (alayın 2,6 m'lik şeridi dışında)
		[Vector3(-3.72, 0, 11.75), {"coat": Color("8a6a4a"), "robe": Color("8a6a4a"), "beard": true, "hat": "hood", "skin": Color("d9a07a")}, PI + 0.25],
		[Vector3(-3.5, 0, 10.75), {"coat": Color("4a6470"), "robe": Color("4a6470"), "skin": Color("e8b894"), "hair": Color("5a3a1e"), "skirt": true, "hat": "bun"}, -0.2],
		[Vector3(3.95, 0, 9.95), {"coat": Color("a86a3a"), "pants": Color("5a4028"), "mustache": true, "skin": Color("c89070")}, -PI * 0.42],
	]
	for k in people.size():
		var pp: Array = people[k]
		var person := Person.new(pp[1])
		person.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
		person.position = pp[0]
		person.rotation.y = pp[2] if pp.size() > 2 else (randf_range(-PI, PI) if k > 3 else (PI / 2.0 if pp[0].x < 0 else -PI / 2.0))
		_k.add_child(person)
	# Kedi (çeşmenin kenarında)
	# (kenarın köşesinden taşıyordu: patileri havadaydı) Oturan kedi, doğu yüzünün ortasında
	if GModel.koy(_k, "kedi", Vector3(1.77, 0.74, -15.85), 70.0, {"boy": 0.38}) == null:
		_hayvan("kedi", Vector3(1.77, 0.74, -15.85), 0.0)


# ---------------------------------------------------------------- kançılarya (labirent)

func _build_chancery() -> void:
	var ilk := _k.get_child_count()
	var x0 := -3.5 * ROOM_W
	var x1 := 3.5 * ROOM_W
	var wall_c := Color("d8c8a8")
	# Ön duvar (kapı ortada) ve arka duvar
	# Ön duvar: ortada 2.4 m'lik kapı aralığı, üstünde lento
	_wall(Vector3(-1.2 - x0, 5.0, 0.3), Vector3((x0 - 1.2) / 2.0, 2.5, HALL_Z0), wall_c, true)
	_wall(Vector3(x1 - 1.2, 5.0, 0.3), Vector3((x1 + 1.2) / 2.0, 2.5, HALL_Z0), wall_c, false)
	_wall(Vector3(2.4, 1.8, 0.3), Vector3(0, 4.1, HALL_Z0), wall_c, false)
	_wall(Vector3(x1 - x0, 5.0, 0.3), Vector3(0, 2.5, ROOM_Z1), wall_c, false)
	_wall(Vector3(0.3, 5.0, ROOM_Z1 - HALL_Z0), Vector3(x0, 2.5, (HALL_Z0 + ROOM_Z1) / 2.0), wall_c, false)
	_wall(Vector3(0.3, 5.0, ROOM_Z1 - HALL_Z0), Vector3(x1, 2.5, (HALL_Z0 + ROOM_Z1) / 2.0), wall_c, false)
	Props.solid(_k, Vector3(x1 - x0, 0.3, HALL_Z0 - ROOM_Z1), Vector3(0, 5.1, (HALL_Z0 + ROOM_Z1) / 2.0), Color("b5533a"))
	# Kapının üstünde yazı
	Props.box(_k, Vector3(5.0, 0.7, 0.1), Vector3(0, 4.0, HALL_Z0 + 0.2), Color("8a2b22"))
	preload("res://scripts/level/el_yazi.gd").tabela(_k, "ΛΟΓΟΘΕΤΗΣ · ΑΔΕΙΑΙ ΞΕΝΩΝ", Vector3(0, 4.0, HALL_Z0 + 0.26), 36, Color("f2e6c9"), Vector3.ZERO, 4.6)
	# Cephe: mermer sütunlu revak, alınlık ve kiremit çatı
	for cx in [-12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0, 12.0]:
		var c := Props.solid(_k, Vector3(0.5, 4.6, 0.5), Vector3(cx, 2.3, HALL_Z0 + 1.0), Color.WHITE)
		c.get_child(0).queue_free()
		var shaft := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.26
		cm.bottom_radius = 0.3
		cm.height = 4.4
		cm.radial_segments = 10
		shaft.mesh = cm
		shaft.position = Vector3(0, 0, 0)
		shaft.material_override = Props.mat(Color.WHITE, 0.0, false, "marble")
		c.add_child(shaft)
		Props.box(_k, Vector3(0.8, 0.3, 0.8), Vector3(cx, 4.65, HALL_Z0 + 1.0), Color("e8e0cc"))
		Props.box(_k, Vector3(0.8, 0.2, 0.8), Vector3(cx, 0.1, HALL_Z0 + 1.0), Color("d8d0bc"))
	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(28.6, 0.5, 2.2)
	arch.mesh = am
	arch.position = Vector3(0, 5.05, HALL_Z0 + 0.8)
	arch.material_override = Props.mat(Color.WHITE, 0.0, false, "marble")
	_k.add_child(arch)
	Props.make_solid(Props.prism(_k, Vector3(29.4, 2.2, HALL_Z0 - ROOM_Z1 + 3.0), Vector3(0, 6.4, (HALL_Z0 + ROOM_Z1) / 2.0 + 1.0), Color("b0603c")))      # ASCI 44: düz üçgendi; dama çıkan içine gömülmesin
	Props.ball(_k, 0.5, Vector3(0, 6.4, HALL_Z0 + 2.5), Color("d8b040"), Vector3(1, 1, 0.3), 10)
	_chi_rho(Vector3(0, 6.4, HALL_Z0 + 2.66), 0.0, Color("8a2b22"), 0.7)
	# Odalar: koridorun kuzeyinde, aralarında bölmeler
	for i in 7:
		var cx := x0 + ROOM_W * (i + 0.5)
		if i > 0:
			_wall_in(Vector3(0.2, 5.0, ROOM_Z1 - ROOM_Z0), Vector3(x0 + ROOM_W * i, 2.5, (ROOM_Z0 + ROOM_Z1) / 2.0))
		# Oda ön duvarı (kapı aralığıyla)
		_wall_in(Vector3(1.3, 5.0, 0.2), Vector3(cx - 1.35, 2.5, ROOM_Z0))
		_wall_in(Vector3(1.3, 5.0, 0.2), Vector3(cx + 1.35, 2.5, ROOM_Z0))
		_wall_in(Vector3(1.4, 2.4, 0.2), Vector3(cx, 3.8, ROOM_Z0))
		# Kapı levhası
		Props.box(_k, Vector3(0.7, 0.7, 0.05), Vector3(cx, 3.1, ROOM_Z0 + 0.12), Color("c49a45"))
		preload("res://scripts/level/el_yazi.gd").tabela(_k, GREEK[i], Vector3(cx, 3.1, ROOM_Z0 + 0.16), 64, Color("3a1a10"), Vector3.ZERO, 0.5)
		# Masa, kâğıt yığınları, mühür
		Props.solid(_k, Vector3(2.0, 0.8, 0.8), Vector3(cx, 0.4, ROOM_Z1 + 2.2), Color("7a5a38"))
		for k in 3:
			Props.box(_k, Vector3(0.3, 0.2 + k * 0.15, 0.22), Vector3(cx - 0.7 + k * 0.3, 0.9 + k * 0.07, ROOM_Z1 + 2.1), Color("efe6cf"))
		Props.cyl(_k, 0.06, 0.14, Vector3(cx + 0.6, 0.87, ROOM_Z1 + 2.3), Color("8a2b22"), Vector3.ZERO, 8)
		var l := OmniLight3D.new()
		l.position = Vector3(cx, 3.6, ROOM_Z1 + 2.5)
		l.light_color = Color("ffd8a0")
		l.light_energy = 1.0
		l.omni_range = 5.0
		_k.add_child(l)
		var theo := i == 6
		var robes := [Color("6a3a7a"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a2a"), Color("7a2a3a"), Color("3a4a6a"), Color("5a2a6a")]
		var clerk := Person.new({"coat": robes[i], "pants": robes[i].darkened(0.3), "hat": "kamelaukion", "robe": robes[i],
			"beard": theo or i % 3 == 0, "mustache": true, "hair": Color("8a8a8a") if theo else Color("3a2a1e"), "glasses": theo})
		clerk.set_meta("gderi_tip", "biz_saray")      # G25b: kadro modeli tipi
		clerk.set_meta("spk", "SPK_THEODOROS" if theo else "SPK_CLERK")   # yedinci masa (Η) Theodoros'un
		clerk.position = Vector3(cx, 0, ROOM_Z1 + 1.2)
		_k.add_child(clerk)
		clerks.append(clerk)
		Props.interactable(_k, "clerk:%d" % i, Vector3(2.2, 2.0, 1.6), Vector3(cx, 1.0, ROOM_Z1 + 2.6))
	# Koridordaki Nihat (cameo): fötr şapka, bir sütunun yanında, hayranlıkla
	nihat = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true, "hair": Color("3a2a1e"), "skin": Color("ecb892")})
	nihat.position = Vector3(x1 - 1.5, 0, HALL_Z0 - 1.2)
	nihat.rotation.y = -PI / 2.0
	nihat.set_meta("cameo", true)   # telsizden konuşan Nihat bu değildir (görünürlük denetimi ayırır)
	_k.add_child(nihat)
	Props.interactable(_k, "nihat", Vector3(1.0, 2.0, 1.0), nihat.position + Vector3(0, 1.0, 0))
	var hl := OmniLight3D.new()
	hl.position = Vector3(0, 3.8, HALL_Z0 - 1.2)
	hl.light_color = Color("ffe0b0")
	hl.light_energy = 1.2
	hl.omni_range = 16.0
	_k.add_child(hl)
	BizansIc.kancilarya(_k, ilk)      # F2: cephe, revak, koridor, yedi oda (yalnız görünüş)


## İç bölme duvarı: sıvalı, hafif sarımsı.
func _wall_in(size: Vector3, pos: Vector3) -> void:
	Props.set_pattern(Props.solid(_k, size.abs(), pos, Color.WHITE), Color("efe0c4"), "plaster")


func _wall(size: Vector3, pos: Vector3, _color: Color, _front: bool) -> void:
	Props.set_pattern(Props.solid(_k, size.abs(), pos, Color.WHITE), Color("fff4e4"), "ashlar")


# ---------------------------------------------------------------- kara surları

func _build_walls() -> void:
	if sur_yeni:
		_build_walls_yeni()
		LoadingScreen.nabiz("byzcity")
		return
	if eski_yeni:
		_build_giust_yeri(34.0)
		if world != null:
			_build_gate()            # kendi hub'ı: çıkış kapısı (etkileşim) aynı yerde; uzak hub'da yok
		LoadingScreen.nabiz("byzcity")
		return
	# İç sur: kuleli, tuğla bantlı, önünde ahşap iskele ve topçular
	var x := 34.0
	# Tek haritada dünyanın iç suru bölgenin kenarında (yerel z −48 ve 22) kesilir: iç sur o kenarlara kadar uzar
	var wl := 70.0 if part == "walls" else 60.0
	var wc := -13.0 if part == "walls" else -10.0
	# Romanos Kapısı (dünyanın kara surlarındaki kapı hizasında, World1453.LAND_GATES): iç surda açıklık ve kemer;
	# öte yanı dünyanın peribolosu, dış surun kapısı ve hendeğin geçidi (ova ile şehir arası yürünür)
	var gz := INF
	if part == "walls":
		for g: float in World1453.LAND_GATES:
			var lz: float = (World1453.region("byz_walls").affine_inverse() * Vector3(g, 0.0, -2.3)).z
			if lz > wc - wl * 0.5 + 4.0 and lz < wc + wl * 0.5 - 4.0:
				gz = lz
	if gz == INF:
		Props.set_pattern(Props.solid(_k, Vector3(3.0, 12.0, wl), Vector3(x, 6.0, wc), Color.WHITE), Color("fff0e0"), "ashlar")
	else:
		var z0 := wc - wl * 0.5
		var z1 := wc + wl * 0.5
		# Sur parçaları kapı kulelerinin içinde biter, kemer kulelere gömülür (aynı düzlemde yüz kalmaz)
		for seg: Vector2 in [Vector2(z0, gz - 5.0), Vector2(gz + 5.0, z1)]:
			Props.set_pattern(Props.solid(_k, Vector3(3.0, 12.0, seg.y - seg.x), Vector3(x, 6.0, (seg.x + seg.y) * 0.5), Color.WHITE), Color("fff0e0"), "ashlar")
		Props.set_pattern(Props.solid(_k, Vector3(3.0, 3.4, 7.4), Vector3(x, 10.3, gz), Color.WHITE), Color("f4e4d0"), "ashlar")
	for y in [3.0, 6.5, 10.0]:
		Props.box(_k, Vector3(0.05, 0.4, 60.0), Vector3(x - 1.52, y, -10.0), Color("8a4a36"))
	# Kuleler; kapı varsa ona denk gelen kule kalkar, yerine kapının iki yanında birer kule (açıklığa 5 cm taşar)
	var towers: Array = []
	for z: float in [-34.0, -18.0, -2.0, 14.0]:
		if gz == INF or absf(z - gz) > 9.5:
			towers.append(z)
	if gz != INF:
		towers.append_array([gz - 6.45, gz + 6.45])
	for z: float in towers:
		Props.set_pattern(Props.solid(_k, Vector3(6.0, 16.0, 6.0), Vector3(x, 8.0, z), Color.WHITE), Color("f4e4d0"), "ashlar")
		# Theodosius surlarının kulesi: iç yüzde kemerli pencereler, tepede mazgallar
		for wy in [8.5, 12.5]:
			for dz in [-1.3, 1.3]:
				var wp := Vector3(x - 3.02, wy, z + dz)
				Props.box(_k, Vector3(0.06, 1.3, 0.8), wp, Color("2e2630"))
				Props.ball(_k, 0.4, wp + Vector3(0, 0.65, 0), Color("2e2630"), Vector3(0.15, 1, 1), 8)
		for m in 4:
			for side in [-1, 1]:
				Props.make_solid(Props.box(_k, Vector3(0.9, 0.9, 0.7), Vector3(x - 2.6 + m * 1.73, 16.45, z + side * 2.65), Color("dccab0")))
				Props.make_solid(Props.box(_k, Vector3(0.7, 0.9, 0.9), Vector3(x + side * 2.65, 16.45, z - 2.6 + m * 1.73), Color("dccab0")))
	var zz := -38.0
	while zz < 18.0:
		Props.make_solid(Props.box(_k, Vector3(0.6, 0.9, 0.8), Vector3(x - 1.2, 12.45, zz), Color("bba98a")))
		zz += 1.6
	# Ahşap iskele ve Giustiniani'nin masası (haritalar, sözleşmeler)
	_build_giust_yeri(x)
	_build_gate()
	LoadingScreen.nabiz("byzcity")


## Giustiniani'nin iskelesi, masası, sandıkları ve kendisi (eski ve yeni surda aynı yer: iç surun şehir yüzünün önü)
func _build_giust_yeri(x: float) -> void:
	Props.solid(_k, Vector3(4.0, 0.3, 8.0), Vector3(x - 4.0, 1.2, GIUST_POS.z), Color("7a5a38")).get_child(0).visible = false
	# (tek kalın levha ve dört altıgen çubuktu) kirişli kalas döşeme, çapraz payandalı direkler, sehpa masa, sandıklar
	var kl: Array = []
	for k in 36:
		kl.append([MUTFAK.kalas_xf(Vector3(4.0 + 0.1 * (k % 3), 0.05, 0.21), Vector3(x - 4.0, 1.325 - 0.003 * (k % 2), GIUST_POS.z - 3.89 + k * 0.2222)), Color("8f6f4a").darkened(0.05 * (k * 7 % 5))])
	for sx: float in [-1.8, 0.0, 1.8]:
		kl.append([MUTFAK.kalas_xf(Vector3(0.18, 0.22, 8.0), Vector3(x - 4.0 + sx, 1.19, GIUST_POS.z)), Color("6f5236")])
	MUTFAK.kalaslar(_k, kl)
	var dl: Array = []
	for k in 8:
		var dp := Vector3(x - 5.8 + (k % 2) * 3.6, 0.0, GIUST_POS.z - 3.6 + (k / 2) * 2.4)
		dl.append([dp, dp + Vector3(0, 1.1, 0), 0.095])
		if k < 6:
			dl.append([dp + Vector3(0, 0.12, 0.05), dp + Vector3(0, 1.02, 2.3), 0.045])
	MUTFAK.direkler(_k, dl, Color("6f5236"), 12)
	Props.solid(_k, Vector3(1.6, 0.8, 0.9), GIUST_POS + Vector3(-1.4, 0.4, 1.6), Color("6a4a2c")).get_child(0).visible = false
	var ml: Array = []
	for k in 4:
		ml.append([MUTFAK.kalas_xf(Vector3(1.6, 0.045, 0.22), GIUST_POS + Vector3(-1.4, 0.775, 1.6 - 0.339 + k * 0.226)), Color("9a7850").darkened(0.05 * k)])
	for sx: float in [-0.6, 0.6]:
		ml.append([MUTFAK.kalas_xf(Vector3(0.09, 0.09, 0.8), GIUST_POS + Vector3(-1.4 + sx, 0.71, 1.6)), Color("6f5236")])
		for sz: float in [-0.34, 0.34]:
			ml.append([MUTFAK.kalas_xf(Vector3(0.075, 0.7, 0.075), GIUST_POS + Vector3(-1.4 + sx, 0.35, 1.6 + sz)), Color("6f5236")])
	MUTFAK.kalaslar(_k, ml)
	# Sözleşme kâğıt boyunda (masa kadar bir levhaydı): altta iki yaprak, üstte başlığı ve satırları olan
	for q: Array in [[Vector3(-1.72, 0.8, 1.54), -14.0], [Vector3(-1.4, 0.8, 1.6), 8.0]]:
		Props.box(_k, Vector3(0.3, 0.004, 0.42), GIUST_POS + q[0], Color("efe6cf"), Vector3(0, q[1], 0))
	Props.label(_k, "CONTRATTO", GIUST_POS + Vector3(-1.42, 0.805, 1.46), 11, Color("5a2a2a"), Vector3(-90, 8, 0), 0.25)
	for k in 7:
		Props.box(_k, Vector3(0.22 - 0.05 * float(k == 6), 0.001, 0.004), GIUST_POS + Vector3(-1.4, 0.803, 1.6) + Vector3(0, 0, -0.07 + k * 0.035).rotated(Vector3.UP, deg_to_rad(8.0)), Color("6a5444"), Vector3(0, 8, 0))
	for k in 3:
		Props.solid(_k, Vector3(0.6, 1.0, 0.4), Vector3(x - 3.0, 0.5, GIUST_POS.z + 5.0 + k * 0.9), Color("8a6440")).get_child(0).visible = false      # sandıklar katı
		var ust := 0.0
		for q in 2:
			ust = MUTFAK.sandik(_k, Vector3(x - 3.0, ust, GIUST_POS.z + 5.0 + k * 0.9), Vector3(0.62, 0.5, 0.44), q * 6.0 - 3.0)
	giustiniani = Person.new({"coat": Color("a8aeb6"), "pants": Color("6a2a2a"), "hat": "condottiero", "face": "giustiniani", "beard": true, "mustache": true, "hair": Color("5a3a1e"), "skin": Color("e8b894")})
	giustiniani.position = GIUST_POS
	giustiniani.rotation.y = -PI / 2.0
	_k.add_child(giustiniani)
	Props.interactable(_k, "giustiniani", Vector3(1.2, 2.0, 1.2), GIUST_POS + Vector3(0, 1.0, 0))


## TAŞIMA-10: yeni sur — iç sur, kuleler, kapı, peribolos, dış sur, hendek ve köprü yeni surun Romanos kesiminden (SurHub);
## hub'ın kendi işleri (Giustiniani'nin iskelesi, çıkış kapısının nöbetçileri, meşaleleri ve etkileşimi) aynı yerde.
func _build_walls_yeni() -> void:
	sur_hub = SurHub.kur(self, {"kapi_acik": true, "sehir_alt": true})
	preload("res://scripts/world/ist/sur_oturtma_ag.gd").doseme(self, Rect2(BOLME_X, -48.0, SurHub.HUB_IC_X + 1.0 - BOLME_X, 70.0))
	_build_giust_yeri(34.0)
	var g := EXIT_POS
	var fx := SurHub.HUB_IC_X
	var hw := 1.7
	# Kapının şehir yanı: iki meşale ve iki nöbetçi (kanatlar şehre doğru açık: nöbetçiler kanatların dışında)
	for sz: float in [-1.0, 1.0]:
		lights.append(Night.torch(_k, Vector3(fx - 2.0, 0, g.z + sz * 3.9), 2.6))
		var guard := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
		guard.position = Vector3(fx - 3.0, 0, g.z + sz * 3.3)
		guard.rotation.y = -PI / 2.0
		_k.add_child(guard)
		guard.equip("spear_shield", Color("9a1a22"))      # mızrak ve kalkan ellerinde (yanlarında havada duruyordu)
	Props.interactable(_k, "exit", Vector3(1.4, 3.4, hw * 2.0), Vector3(fx - 0.9, 1.7, g.z))


## Aziz Romanos Kapısı (kara surlarının iç yüzünde, iki kule arasında): şehre giriş ve beyaz bayrakla çıkış.
## Surdan öne taşan kapı yapısı: iki mermer ayak, tuğla ve mermer sıralı yarım daire kemer, kemer üstünde kitabe
## ve haçlı mermer levha, Palaiologos'ların çift başlı kartallı sancakları, surun içine giden karanlık geçit ve
## ucunda gün ışığı, içe açık demir çivili kanatlar, yarı kalkık demir parmaklık, meşaleler, iki nöbetçi.
func _build_gate() -> void:
	var g := EXIT_POS
	var fx := 32.5            # surun iç yüzü
	var hw := 1.7             # geçidin yarı genişliği
	var spring := 4.0         # kemerin üzengisi
	var marble := Color("ece4d4")
	# Karanlık geçit (surun içine gidiyormuş gibi) ve ucunda dışarının ışığı
	var tunnel := Props.box(_k, Vector3(0.05, spring + hw, hw * 2.0), Vector3(fx - 0.02, (spring + hw) / 2.0, g.z), Color("15120f"))
	tunnel.material_override = Props.mat(Color("15120f"), 0.0, false, "", false)
	var glow := Props.box(_k, Vector3(0.04, 2.6, 1.2), Vector3(fx - 0.03, 1.3, g.z), Color("fff1c8"))
	glow.material_override = Props.mat(Color("fff1c8"), 1.6, false, "", false)
	for sz: float in [-1.0, 1.0]:
		# Geçidin yan duvarları (derinlik hissi): önden bakınca içe doğru kararan taşlar
		for k in 3:
			var sh := Props.box(_k, Vector3(0.3, spring, 0.06), Vector3(fx - 0.2 - k * 0.3, spring / 2.0, g.z + sz * (hw - 0.03)), Color("6a5a48").darkened(0.2 + k * 0.2))
			sh.material_override = Props.mat(Color("6a5a48").darkened(0.2 + k * 0.2), 0.0, false, "", false)
	# Önden taşan kapı yapısı: iki mermer ayak (çarpışmalı) ve üstte düz bölüm
	for sz: float in [-1.0, 1.0]:
		var pz := g.z + sz * (hw + 0.6)
		Props.set_pattern(Props.solid(_k, Vector3(1.0, spring + 3.4, 1.2), Vector3(fx - 0.5, (spring + 3.4) / 2.0, pz), Color.WHITE), marble, "marble")
		Props.box(_k, Vector3(1.2, 0.35, 1.4), Vector3(fx - 0.5, spring, pz), Color("d8cdb8"))      # başlık
		Props.box(_k, Vector3(1.2, 0.4, 1.4), Vector3(fx - 0.5, 0.2, pz), Color("c8bca4"))          # kaide
	Props.set_pattern(Props.solid(_k, Vector3(1.0, 2.2, hw * 2.0), Vector3(fx - 0.5, spring + hw + 1.1 + 0.3, g.z), Color.WHITE), Color("fff0e0"), "brick")
	# Kemer: sıra sıra tuğla ve mermer kilit taşları
	for k in 13:
		var a := PI * (k + 0.5) / 13.0
		var pos := Vector3(fx - 0.52, spring + sin(a) * (hw + 0.25), g.z - cos(a) * (hw + 0.25))
		var c := marble if k % 2 == 0 else Color("b8573a")
		Props.box(_k, Vector3(1.04, 0.5, 0.42), pos, c, Vector3(rad_to_deg(a) - 90.0, 0, 0))
	# Kemer içi (timpan): kemerin altı karanlık geçide açık; üstünde mermer korniş
	Props.box(_k, Vector3(1.3, 0.3, hw * 2.0 + 2.6), Vector3(fx - 0.55, spring + hw + 2.37, g.z), marble)
	# Kitabe ve haçlı levha
	Props.box(_k, Vector3(0.08, 0.55, 3.2), Vector3(fx - 1.03, spring + hw + 1.25, g.z), Color("f4efe2"))
	preload("res://scripts/level/el_yazi.gd").tabela(_k, "ΠΥΛΗ ΤΟΥ ΑΓΙΟΥ ΡΩΜΑΝΟΥ", Vector3(fx - 1.08, spring + hw + 1.25, g.z), 30, Color("5a2a2a"), Vector3(0, -90, 0), 3.0)
	Props.box(_k, Vector3(0.08, 0.9, 0.9), Vector3(fx - 1.03, spring + hw + 3.0, g.z), marble)
	Props.box(_k, Vector3(0.1, 0.6, 0.12), Vector3(fx - 1.08, spring + hw + 3.0, g.z), Color("c8a040"))
	Props.box(_k, Vector3(0.1, 0.12, 0.42), Vector3(fx - 1.08, spring + hw + 3.1, g.z), Color("c8a040"))
	# Palaiologos sancakları: kırmızı zemin, altın çift başlı kartal
	for sz: float in [-1.0, 1.0]:
		var bp := Vector3(fx - 1.05, spring + 1.6, g.z + sz * (hw + 0.6))
		Props.box(_k, Vector3(0.04, 3.2, 1.1), bp, Color("9a1a22"))
		Props.box(_k, Vector3(0.05, 0.06, 1.25), bp + Vector3(0, 1.62, 0), Color("c8a040"))
		var eg := bp + Vector3(-0.03, 0.35, 0)
		Props.ball(_k, 0.26, eg, Color("e0b040"), Vector3(0.2, 1.1, 1.0), 8)
		for side: float in [-1.0, 1.0]:
			Props.ball(_k, 0.1, eg + Vector3(0, 0.36, side * 0.15), Color("e0b040"), Vector3(0.2, 1, 1), 6)
			Props.box(_k, Vector3(0.03, 0.2, 0.5), eg + Vector3(0, 0.05, side * 0.36), Color("e0b040"), Vector3(side * 25.0, 0, 0))
		Props.box(_k, Vector3(0.03, 0.12, 0.14), eg + Vector3(0, 0.62, 0), Color("e0b040"))
	# İçe açık, demir çivili kanatlar
	for sz: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(fx - 0.9, 0, g.z + sz * hw)
		leaf.rotation.y = sz * deg_to_rad(-72.0)
		_k.add_child(leaf)
		Props.box(leaf, Vector3(0.14, spring + 0.9, hw), Vector3(0, (spring + 0.9) / 2.0, -sz * hw / 2.0), Color("5a3a22"))
		for yy: float in [0.8, 2.2, 3.6]:
			Props.box(leaf, Vector3(0.17, 0.12, hw), Vector3(0, yy, -sz * hw / 2.0), Color("3a3a3e"))
		for k in 12:
			Props.ball(leaf, 0.035, Vector3(-0.09, 0.5 + (k / 3) * 1.1, -sz * (0.3 + (k % 3) * 0.5)), Color("2a2a2e"), Vector3.ONE, 4)
	# Yarı kalkık demir parmaklık (geçidin tepesinde)
	for k in 7:
		Props.cyl(_k, 0.03, 1.6, Vector3(fx - 0.12, spring + 0.6, g.z - hw + 0.25 + k * (hw * 2.0 - 0.5) / 6.0), Color("2a2a2e"), Vector3.ZERO, 5)
	for yy: float in [0.1, 0.8]:
		Props.box(_k, Vector3(0.06, 0.06, hw * 2.0 - 0.3), Vector3(fx - 0.12, spring + yy, g.z), Color("2a2a2e"))
	# Eşik taşı ve iki basamak
	Props.box(_k, Vector3(2.0, 0.12, hw * 2.0 + 0.6), Vector3(fx - 1.2, 0.06, g.z), Color("b8ae98"))
	# Meşaleler ve nöbetçiler
	for sz: float in [-1.0, 1.0]:
		lights.append(Night.torch(_k, Vector3(fx - 1.4, 0, g.z + sz * (hw + 1.5)), 2.6))
		var guard := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
		guard.position = Vector3(fx - 2.2, 0, g.z + sz * (hw + 1.0))
		guard.rotation.y = -PI / 2.0
		_k.add_child(guard)
		guard.equip("spear_shield", Color("9a1a22"))      # mızrak ve kalkan ellerinde (yanlarında havada duruyordu)
	Props.interactable(_k, "exit", Vector3(1.4, 3.4, hw * 2.0), Vector3(fx - 0.9, 1.7, g.z))


# ---------------------------------------------------------------- saray avlusu

func _build_palace() -> void:
	var c := EMPEROR_POS
	var ilk := _k.get_child_count()
	if BizansIc.salon_var():
		BizansIc.salon_govde(_k, c)      # KARAR 12: kapalı taht salonu (duvar, kapı, sütun, dam)
	else:
		_palace_acik(c)
	Props.solid(_k, Vector3(1.4, 0.4, 1.8), c + Vector3(-3.6, 0.2, 0), Color("c9c0a8"))
	Props.solid(_k, Vector3(0.9, 1.8, 1.2), c + Vector3(-4.0, 1.3, 0), Color("5a2a6a"))
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true, "mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.position = c + Vector3(-2.6, 0, 0)
	emperor.rotation.y = PI / 2.0
	emperor.set_meta("eller_onde", "sag")      # huzurda: sağ el kemerde (konuşurken, eşya alıp verirken çözülür)
	_k.add_child(emperor)
	Props.interactable(_k, "emperor", Vector3(1.2, 2.0, 1.2), emperor.position + Vector3(0, 1.0, 0))
	# Mangala masası (mini oyun): tahta, iki sıra çukur, iki hazine
	var mt := c + Vector3(0.6, 0, 4.2)          # heyetin ve konukların durduğu yerden uzakta (içinden geçen olmasın)
	Props.solid(_k, Vector3(1.1, 0.72, 0.7), mt + Vector3(0, 0.36, 0), Color("6b4428"))
	Props.box(_k, Vector3(0.95, 0.06, 0.4), mt + Vector3(0, 0.75, 0), Color("4a2e1a"))
	for i in 6:
		for row in [-0.09, 0.09]:
			Props.cyl(_k, 0.05, 0.02, mt + Vector3(-0.3 + i * 0.12, 0.785, row), Color("2a1a10"), Vector3.ZERO, 8)
	for sx in [-0.42, 0.42]:
		Props.box(_k, Vector3(0.08, 0.02, 0.3), mt + Vector3(sx, 0.785, 0), Color("2a1a10"))
	Props.cyl(_k, 0.22, 0.45, mt + Vector3(0, 0.22, 0.75), Color("7a5232"), Vector3.ZERO, 8)
	Props.interactable(_k, "mg:mangala", Vector3(1.4, 1.2, 1.2), mt + Vector3(0, 0.8, 0))
	for k in 2:
		var g := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm", "mustache": true})
		g.position = c + (Vector3(-1.9, 0, -2.1 + k * 4.2) if BizansIc.salon_var() else Vector3(-1.0, 0, -2.2 + k * 4.4))      # tahtın yanında
		g.rotation.y = PI / 2.0
		g.set_meta("taht_muhafizi", true)
		_k.add_child(g)
		g.equip("spear_shield", Color("9a1a22"))      # taht muhafızının eli boş olmaz
	var l := OmniLight3D.new()
	l.position = c + Vector3(0, 4.0, 0)
	l.light_color = Color("ffd8a0")
	l.light_energy = 1.2
	l.omni_range = 10.0
	_k.add_child(l)
	if BizansIc.salon_var():
		for k in 2:      # KARAR 12: kapının iki yanında birer nöbetçi, sokağa bakar: biri mızraklı, biri mızraklı ve kalkanlı muhafız
			var n := Garrison.man(_k, c + Vector3(12.15, 0, -2.15 + k * 4.3), PI / 2.0 + (0.10 - k * 0.24), 2301 + k * 3, ["spear", "spear_shield"][k], "",
				["biz_muhafiz2", "biz_muhafiz"][k])
			n.remove_meta("no_talk")
	BizansIc.huzur(_k, ilk, c)      # F2: cephe, revak, döşeme (yalnız görünüş; çarpışma ve kişiler yukarıdaki)


## Eski açık düzen (tek duvar, altı sütun): salon modeli yoksa
func _palace_acik(c: Vector3) -> void:
	var body := Props.solid(_k, Vector3(1.0, 8.0, 16.0), c + Vector3(-5.0, 4.0, 0), Color.WHITE)
	# Blakherna/Tekfur Sarayı cephesi: tuğla ve mermerden dama-elmas desen, kemerli üst pencereler, mermer saçak
	Props.set_pattern(body, Color("fff8f0"), "tekfur")
	Props.box(_k, Vector3(1.3, 0.4, 16.4), c + Vector3(-5.0, 8.1, 0), Color("ece4d4"))
	for k in 5:
		var wp := c + Vector3(-4.48, 6.2, -6.0 + k * 3.0)
		Props.box(_k, Vector3(0.06, 1.3, 0.9), wp, Color("2e2630"))
		Props.ball(_k, 0.45, wp + Vector3(0, 0.65, 0), Color("2e2630"), Vector3(0.14, 1, 1), 8)
	# Sütunlar, mor sancaklar, taht
	for k in 6:
		var z := -6.0 + k * 2.4
		Props.make_solid(Props.cyl(_k, 0.35, 5.0, c + Vector3(-1.5, 2.5, z), Color("e8e0cc"), Vector3.ZERO, 10))      # sütunun içinden yürünmesin
		Props.cyl(_k, 0.36, 0.45, c + Vector3(-1.5, 5.12, z), Color("e0d4bc"), Vector3.ZERO, 10, 0.55)
		Props.box(_k, Vector3(0.9, 0.2, 0.9), c + Vector3(-1.5, 5.45, z), Color("d8c8b0"))
	for z in [-3.0, 3.0]:
		Props.box(_k, Vector3(0.05, 3.0, 1.2), c + Vector3(-4.45, 4.0, z), Color("5a2a6a"))
		_chi_rho(c + Vector3(-4.4, 4.5, z), 90.0, Color("d8b040"), 0.8)


func clerk_x(i: int) -> float:
	return -3.5 * ROOM_W + ROOM_W * (i + 0.5)


## Chi-Rho (☧, Hristos monogramı): Bizans sancaklarının ve kalkanlarının işareti. Harf değil, çizilmiş işaret
## (yazıyla "XP" gibi okunuyordu): çapraz X, ortasından geçen dikme ve dikmenin tepesinde P'nin halkası.
## Yerel +Z'ye bakar; yaw_deg ile döner. s: yükseklik (m).
func _chi_rho(pos: Vector3, yaw_deg: float, col: Color, s: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	_k.add_child(g)
	var w := 0.07 * s
	for a: float in [38.0, -38.0]:
		Props.box(g, Vector3(w, s * 0.95, 0.02), Vector3(0, -0.05 * s, 0), col, Vector3(0, 0, a))
	Props.box(g, Vector3(w, s * 1.2, 0.02), Vector3(0, 0.02 * s, 0.005), col)
	var ring := Props.ring(g, 0.13 * s, 0.13 * s + w, Vector3(0.12 * s, 0.47 * s, 0.005), col, Vector3(90, 0, 0))
	ring.scale = Vector3(1.0, 1.0, 1.15)


## Yol gösteren tahta: iki tahtadan çakılmış, kenarı çıtalı, yüzü badanalı levha; direği köşeli, tepesi pahlı, dibi taşlı
func _yon_tabelasi(p: Vector3, yazi: String) -> void:
	var o := OfisKit.new()
	var ag := Color("6b4a30")
	var yer := func(v: Vector3) -> Transform3D: return Transform3D(Basis(), p + v)
	for sx: float in [-0.92, 0.92]:
		o.kutu(yer.call(Vector3(sx, 1.08, -0.05)), Vector3(0.1, 2.24, 0.09), 0.012, ag.darkened(0.15))
		o.torna(yer.call(Vector3(sx, 2.2, -0.05)), [[0.075, 0.0], [0.08, 0.025], [0.04, 0.07], [0.0, 0.09]], ag.darkened(0.25), 8)
		for k in 5:
			var a := TAU * k / 5.0 + sx
			o.torna(Transform3D(Basis(Vector3.UP, a), p + Vector3(sx + cos(a) * 0.13, 0.0, -0.05 + sin(a) * 0.13)), [[0.09, -0.02], [0.095, 0.04], [0.06, 0.09], [0.0, 0.1]], Color("8f8672").darkened(0.12 * (k % 3)), 7)
	for k in 2:
		o.kutu(yer.call(Vector3(0, 1.79 + k * 0.225, 0)), Vector3(2.34, 0.215, 0.035), 0.008, ag.lightened(0.05 * k))
		o.kutu(yer.call(Vector3(0, 1.79 + k * 0.225, 0.0185)), Vector3(2.24, 0.19, 0.006), 0.003, Color("d9ccaa").darkened(0.04 * k))
	for y: float in [1.665, 2.14]:
		o.kutu(yer.call(Vector3(0, y, 0.008)), Vector3(2.44, 0.05, 0.06), 0.012, ag.darkened(0.2))
	for sx: float in [-1.19, 1.19]:
		o.kutu(yer.call(Vector3(sx, 1.9, 0.008)), Vector3(0.05, 0.5, 0.06), 0.012, ag.darkened(0.2))
	for sx: float in [-0.92, 0.92]:
		for y: float in [1.79, 2.015]:
			o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(sx, y, 0.021)), [[0.016, 0.0], [0.012, 0.007], [0.0, 0.009]], Color("2e2a26"), 8)
	o.golge(p, 0.0, 2.0, 0.3, 0.35, 0.2)
	o.kur(_k)
	if preload("res://scripts/level/el_yazi.gd").yaz(_k, yazi, p + Vector3(0, 1.9, 0.028), 2.0, 0.24, Color("5a2a2a")) == null:
		Props.label(_k, yazi, p + Vector3(0, 1.9, 0.028), 30, Color("5a2a2a"), Vector3.ZERO, 2.2)

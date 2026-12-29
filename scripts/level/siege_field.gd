class_name SiegeField
extends Node3D
## Kara surlarının iki yanı, 1453 Nisan–Mayıs (LandWalls koordinatları: x sur boyunca, +z ovaya; dış sur z 14–16).
## LandWalls'ın 100 metrelik kesitinin dışında kalan her şey buradadır:
##   · sur devamı: iç ve dış sur, kuleler, peribolos, hendek iki yana ufka kadar; yer yer top yarası ve moloz
##   · şehir: iç surun ardında yamaçlara yayılan evler, kiliseler, serviler; uzakta Ayasofya; gece pencereler
##   · ölü bölge (z 36–95): gülle çukurları, dağınık gülleler, taşlar, saplanmış oklar, mantolar ve sepet siperler
##   · Osmanlı siperi (z ~112): hendek, toprak set, önüne eğik kazık çit; setin önünde top bataryaları
##     (sepet siper, kaldırılmış ahşap perde, tunç top, gülle piramidi, barut fıçıları, topçular)
##   · ordu: gündüz sancaklı bölükler, gece ateş başında halkalar; gidip gelen askerler (her kare yürür)
##   · ordugâh: sırtlara yayılan yüzlerce çadır, at sıraları, ocak dumanları; Maltepe'de padişahın kırmızı otağı
## keep: hiçbir şey konmayan dikdörtgenler (x, z). open: yalnız düz zemin izleri (çukur, ok, gülle) konan alanlar.
## assault: son hücum bölümleri (Assault ordusu ortayı doldurur): ortada yakın siper ve bölük yok.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const EXT := 700.0             # arazi ve sur uzantısının yarı genişliği
const WALL_X0 := 50.0          # LandWalls'ın kendi kesiti x ±50'ye kadar
const RAMPART_Z := 112.0
const BATTERY_Z := 99.0
const STONE := Color("cdbd9e")
const WOOD := Color("7a5634")
const WICKER := Color("66502f")
const EARTH := Color("5a4630")
const KUYU_YERI := [Rect2(-619.2, 117.1, 20.2, 16.4), Rect2(40.8, 117.1, 20.2, 15.4)]      # lağım kuyularının ağzı (acikdunya/lagim_agzi.gd): bölük ve ateş düşmez
const GAPS := [-70.0, 70.0, -210.0, 210.0, -350.0, 350.0, -490.0, 490.0, -630.0, 630.0]   # siperdeki geçitler
const LANE_Z := 116.8          # setin hemen ardındaki yol (bölüklerin ve ateşlerin önünde, boş)
const COATS := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a4a"), Color("6a4a3a"), Color("c98a3a")]

var keep: Array = []
var open: Array = []
## Tek harita (World1453): LandWalls'ın kesiti yoksa (Blakherna bölümleri) sur ortası da burada kurulur; surun kuzey ucu
## wall_x_min'de biter (oradan Blakherna suru ve Haliç başlar).
var fill_center := false
var wall_x_min := -EXT
## Düz tutulacak zemin dikdörtgenleri (bölgenin kendi zemini; tepeler içinden çıkmasın)
static var flat_rects: Array = []:
	set(v):
		flat_rects = v
		yer_surum += 1
		_surf_y = PackedFloat64Array()
static var flat_y := -0.03:
	set(v):
		flat_y = v
		yer_surum += 1
		_surf_y = PackedFloat64Array()
## > 0: dünya zemini bölgenin düz alanına bu mesafede yumuşakça iner (tepelerin ortasındaki bölgeler: Petrion, Galata)
static var flat_blend := 0.0:
	set(v):
		flat_blend = v
		yer_surum += 1
		_surf_y = PackedFloat64Array()
## Boş değilse rampa bu dikdörtgenlerden ölçülür (flat_rects o zaman yalnız bölgenin kendi arazisinin altı: dünya batar)
static var blend_rects: Array = []:
	set(v):
		blend_rects = v
		yer_surum += 1
		_surf_y = PackedFloat64Array()
## HIZ A4: surf()'ün 57 × 37 köşesinin yüksekliği (boş ya da NAN: henüz sorulmadı). Düz alanlar (yukarıdaki dört değer) ya da world_on
## yeniden atanınca silinir; bu diziler yerinde değiştirilmez, hep bütün olarak atanır
static var _surf_y := PackedFloat64Array()
## Yukarıdaki düz alanlar ya da world_on yeniden atandıkça artar: arazinin köşelerini saklayanlar (city_surf, HornWorld) buna bakar
static var yer_surum := 0


## Düz alanların çevresinde rampa: h, kenarda fy'ye iner
static func flat_mix(h: float, x: float, z: float, fy: float) -> float:
	if flat_blend <= 0.0:
		return h
	var dmin := INF
	for r: Rect2 in (blend_rects if not blend_rects.is_empty() else flat_rects):
		var dx := maxf(maxf(r.position.x - x, 0.0), x - r.end.x)
		var dz := maxf(maxf(r.position.y - z, 0.0), z - r.end.y)
		dmin = minf(dmin, sqrt(dx * dx + dz * dz))
	# Yalnız tepeler iner; deniz dibi (h < fy) yükselmez
	return minf(h, lerpf(fy, h, smoothstep(0.0, flat_blend, dmin)))
var near_works := true
## Tek harita: Haliç, kıyı surları, şehrin doğu yarısı, Galata, Boğaz ve Marmara (HornWorld) da kurulur
var world := true
var region_name := ""
var horn: HornWorld
var night_build := true
var kip := ""                      # son set_mode ("night" | "dawn" | "day"): küçük harita gündüz sarı, gece gri
## Şehir ve ova zemini kıyılarda suya iner (yalnız tek harita kuruluyken)
static var world_on := false:
	set(v):
		world_on = v
		yer_surum += 1
		_surf_y = PackedFloat64Array()
var assault := false
## Hafif kurulum (ana menünün arkasındaki canlı sahne): ordugâh ve bölükler seyrek, dünyanın uzak kısmı yok
var lite := false
var bombard := false
## Büyük topun mevzisinin yan sepet duvarları arkada açık (LandWalls.gun_gate, Bölüm 28o): kızak ve çeken bölük
## mevziye arkadan, z > GUN_GATE_Z'den girer
var gun_gate := false
const GUN_GATE_Z := 121.3
## Yeni sur seti (SurSetSahne, bölüm bağdaştırıcısı): ova bir düğümle yeni ovaya kaydırılır; sur uzantısı, şehir ve şehir
## arazisi KURULMAZ (yeni kesimin kendi dilimleri ve şehir önü var). Varsayılan false: davranış aynı.
var sur_yeni := false
## G23: eski dünyanın (World1453.build, fill_center) kara surları yeni kalemle (EskiSur). build() karar verir; `--eskisur`
## (çıplak ya da bölüm listede) ve LandWalls'ın kendi alanı (`landwalls`) kutu kalır (K6).
var yeni_kalem := false
static var yeni_kalem_on := false
## Bölümün kendi oynanış alanları (World1453.build: FAR_REGIONS eklenmeden önceki keep); EskiSur ayrıntı düzeyini buna göre seçer
var keep_own: Array = []
const EskiSur := preload("res://scripts/world/ist/eski_sur.gd")
## Sabit kameralı kısa sahne (level/kadraj.gd, dünya ekseninde; World1453.build verir): kareye girmeyen kuşak kurulmaz, alanda
## yürünmez. Boşsa her şey kurulur. KUSAK: adımların yeri (x, z); atlanan adımın zarı çekilmez, sonrakilerin dizilimi değişebilir
var kadraj := {}
const Kadraj := preload("res://scripts/level/kadraj.gd")
const OkToplu := preload("res://scripts/level/ok_toplu.gd")
const KUSAK := {
	"sehir": [Rect2(-EXT, -700.0, EXT * 2.0, 740.0)],      # surlar ve ardı
	"ara": [Rect2(-EXT, 10.0, EXT * 2.0, 100.0)],      # surla mevziler arası
	"mevzi": [Rect2(-EXT, 85.0, EXT * 2.0, 90.0)],      # set, bataryalar, bölükler, topçu çadırları, yollar
	"kiyi": [Rect2(-5000.0, -5000.0, 4310.0, 10000.0), Rect2(690.0, -5000.0, 4310.0, 10000.0), Rect2(-690.0, -5000.0, 1380.0, 4970.0)],
}

var rng := RandomNumberGenerator.new()
var _t := 0.0
var _guns: Array = []          # {muzzle: Vector3, dir: Vector3, t: float}
var _walkers: Array = []       # {mm, i, a, b, k, speed, phase}
var _night: Array[Node3D] = []
var _day: Array[Node3D] = []
var _smoke_root: Node3D
var _flying: Array = []
var _byz_flags: Node3D          # kulelerde Bizans sancakları (fetihten sonra inerler)
var _wall_men: Node3D           # surlarda nöbetçiler (fetihten sonra yoklar)
var wall_crew: PoseCrew         # kuşatma günlerinde dış surun okçuları (ovaya ok atar)
var wall_archers: Array = []    # [dönüşüm, wall_crew dizini, kaftan]: RearLife yakında gerçek okçu yapar
var wall_watch: Array = []      # [dönüşüm, spec, [[mmi, i], ...]]: surdaki öteki savunanlar (yakında canlanır)
var _flag_spots: Array = []
var _ova_dolu: Array = []      # [[yer, yarıçap] …]: bölükler, ateşler, topçu çadırları (ova_yolu boş yer arar)


var _prof_t := 0
func _prof(label: String) -> void:
	if OS.get_environment("WORLD_PROF") == "":
		return
	var now := Time.get_ticks_msec()
	if _prof_t > 0:
		print("PROF ", label, " ", now - _prof_t, "ms")
	_prof_t = now


## Hafif (lite) kurulumda adımlar arasında bir kare beklenir: ana menünün arkasındaki sahne kurulurken pencere donmaz
func _step(label: String) -> void:
	_prof(label)
	LoadingScreen.nabiz("siegefield:" + label)
	if lite and is_inside_tree():
		await get_tree().process_frame


func _gerek(kusak: String) -> bool:
	return kadraj.is_empty() or KUSAK[kusak].any(func(r: Rect2) -> bool: return Kadraj.girer(kadraj, r))


func build() -> void:
	_prof("start")
	rng.seed = 1453407
	_smoke_root = Node3D.new()
	add_child(_smoke_root)
	if world:
		world_on = true
		wall_x_min = maxf(wall_x_min, World1453.WALL_N_X)
		add_to_group(MapView.GROUP)      # harita (MiniMap, WorldMap) bu alanın dönüşümüyle oyuncuyu bulur
	yeni_kalem = not sur_yeni and EskiSur.istek(self)
	yeni_kalem_on = yeni_kalem
	_terrain()
	await _step("_terrain()")
	if not sur_yeni and _gerek("sehir"):
		_wall_extension()
	await _step("_wall_extension()")
	if world:
		horn = HornWorld.new()
		horn.region_name = region_name
		horn.keep = keep
		horn.keep_own = keep_own
		horn.night = night_build
		horn.yalniz_su = not _gerek("kiyi")
		add_child(horn)
		horn.build()
	elif wall_x_min > -EXT and not sur_yeni:
		_horn_end()
	await _step("horn.build()")
	if not sur_yeni and _gerek("sehir"):
		_city()
	await _step("_city()")
	if _gerek("ara"):
		_no_mans_land()
	await _step("_no_mans_land()")
	var mevzi := _gerek("mevzi")
	if mevzi:
		_trench()
	LoadingScreen.nabiz("siegefield_hendek")
	await _step("_trench()")
	if mevzi:
		_batteries()
	await _step("_batteries()")
	if mevzi:
		_great_gun_works()
	await _step("_great_gun_works()")
	if mevzi:
		_troops()
	await _step("_troops()")
	if mevzi:
		_walkers_build()
	await _step("_walkers_build()")
	Scenery.katisiz = not kadraj.is_empty()
	_camp()
	Scenery.katisiz = false
	await _step("_camp()")
	if not lite and not assault and mevzi:
		preload("res://scripts/level/ova_yolu.gd").ova(self, _ova_dolu)      # araba izi, su yolu, at yeri, odun, dinlenen küme
		await _step("ova_yolu")
	_otag()
	await _step("_otag()")
	if not world:
		Flame.from_glow_boxes(self)      # ordugâh ve sur ateşleri turuncu kutu değil alev (tek haritada World1453.build çevirir)
	set_mode("night")


# ---------------------------------------------------------------- zemin

## Ova: sur önünde düz (oynanan alanlar, bataryalar); z 140'tan sonra alçak sırtlar, en arkada Maltepe;
## iki yanda vadinin yamaçları (Lykos vadisi).
## Düz alanda dünya zemini bölgenin altına batar (bölgenin kendi arazisi varsa) ya da bölgenin zemini olur
static func flat_sink() -> float:
	return 2.0 if flat_blend <= 0.0 or not blend_rects.is_empty() else 0.0


## raw: bölgenin düz alanlarını yok say (bölgenin arazisi kenarında dünyayla buluşsun diye)
static func ground(x: float, z: float, raw := false) -> float:
	if not raw:
		for r: Rect2 in flat_rects:
			if blend_rects.is_empty():
				if r.has_point(Vector2(x, z)):
					return flat_y
			# Bölgenin kendi arazisinin altına yalnız dört gözü de bölgenin içinde kalan köşe batar. Kenardaki köşe de batınca
			# dışarıdaki 24 m'lik göz çukura iniyordu: ordugâhın çıkışında 5,3 m'lik uçurum vardı, düşen geri çıkamıyordu
			elif r.grow_individual(-SURF_DX, -SURF_DZ, -SURF_DX, -SURF_DZ).has_point(Vector2(x, z)):
				return flat_y - flat_sink()
	var ax := absf(x)
	var r := smoothstep(135.0, 330.0, z)
	var h := r * (4.0 + 3.0 * sin(x * 0.019 + 0.6) + 2.2 * cos(z * 0.017 + x * 0.011))
	h += smoothstep(320.0, 820.0, z) * 22.0
	h += 16.0 * exp(-(pow((x - 30.0) / 110.0, 2.0) + pow((z - 480.0) / 80.0, 2.0)))
	# Lykos vadisinin yamaçları; kuzey ucunda (Blakherna önü, x < −560) ova yeniden düzleşir (Haliç'e iner)
	h += smoothstep(260.0, 700.0, ax) * smoothstep(40.0, 170.0, z) * 26.0 * (1.0 - smoothstep(-470.0, -600.0, x))
	if world_on:
		# Haliç'in iç kolu (−x) ve Marmara (+x) kıyısında suya iner
		var d := maxf(x - 690.0, World1453.HORN_S_X + 10.0 - x)
		h = lerpf(h, -4.0, smoothstep(-6.0, 12.0, d))
	return flat_mix(h - 0.03, x, z, flat_y)


## G22: saray mahallesinin (ByzCity iç grubu: saray avlusu, kançılarya, meydan; hub yerelinde SurHub.SARAY_OFS) düzlüğü.
## Sabit (flat_rects'ten bağımsız; CityPlan imzası ve _exit_tree sıfırlaması etkilenmez), yalnız tek haritada (world_on).
## İç grubun dünya dikdörtgeni x −146,5…−76,5, z −482,3…−418,3; görünen arazi ve yürüme çarpışması 25 m'lik ızgara:
## düz alan 26 m büyütülür (kenarda döşeme havada/gömük kalmasın), ötesinde 30 m'lik şev doğal araziye iner.
const SARAY_DUZ := Rect2(-172.5, -508.3, 122.0, 116.0)
const SARAY_GECIS := 30.0
const SARAY_MERKEZ := Vector2(-111.5, -450.3)


## Saray düzlüğünün yüksekliği: o noktadaki şehir arazisi (≈ 5,65). Hub yereli y 0 = dünya y 0: iç grubun dy'si budur.
static func saray_y() -> float:
	return _city_ham(SARAY_MERKEZ.x, SARAY_MERKEZ.y)


static func _saray_d(x: float, z: float) -> float:
	var r := SARAY_DUZ
	var dx := maxf(maxf(r.position.x - x, 0.0), x - r.end.x)
	var dz := maxf(maxf(r.position.y - z, 0.0), z - r.end.y)
	return sqrt(dx * dx + dz * dz)


static func _city_ham(x: float, z: float) -> float:
	var r := smoothstep(-100.0, -300.0, z)
	return r * (5.0 + 4.0 * sin(x * 0.012 + 1.3) + 3.0 * cos(z * 0.02)) + smoothstep(-300.0, -700.0, z) * 14.0 * (1.0 - smoothstep(-1300.0, -1700.0, z) * 0.6) - 0.05


## Şehir tarafı: iç surun hemen ardı düz, sonra şehrin tepeleri.
static func city_ground(x: float, z: float) -> float:
	var sd := _saray_d(x, z) if world_on else INF
	if sd <= 0.0:
		return saray_y() - 0.02
	# İç surun ardındaki 100 m düz (Bölüm 26'da Mese'ye giden cadde burada), sonra şehrin tepeleri
	for fr in flat_rects:
		if (fr as Rect2).has_point(Vector2(x, z)):
			return flat_y - 0.02
	var h := _city_ham(x, z)
	if world_on:
		# Kıyı surlarının dışı: Haliç ve Marmara'ya iner
		var d := maxf(World1453.HORN_S_X - x, x - World1453.marmara_x(z))
		d = maxf(d, World1453.TIP.z - z)
		h = lerpf(h, -4.0, smoothstep(0.0, 14.0, d))
	var out := flat_mix(h, x, z, flat_y - 0.02)
	if sd < SARAY_GECIS:
		out = lerpf(saray_y() - 0.02, out, smoothstep(0.0, SARAY_GECIS, sd))
	return out


## Görünen ova ve şehir arazisinin yüzeyi (LowPoly.terrain ızgarası 25 m: ground/city_ground köşeler arasında görünen
## yüzeyden sapar, eşya havada kalır ya da gömülür). Ordugâh, ağaç, çadır, asker bunlara oturur.
static func surf(x: float, z: float) -> float:
	if z < 36.0:
		return ground(x, z)
	# LowPoly.surface_y'nin aynısı; köşe yükseklikleri saklı (uzak askerler her kare aynı köşeleri soruyordu)
	var fx := (x + EXT) / SURF_DX
	var fz := (z - 36.0) / SURF_DZ
	if fx < 0.0 or fz < 0.0 or fx > 56 or fz > 36:
		return ground(x, z)
	if _surf_y.is_empty():
		_surf_y.resize(57 * 37)
		_surf_y.fill(NAN)
	var i := mini(int(fx), 55)
	var j := mini(int(fz), 35)
	var u := fx - i
	var v := fz - j
	var hb := _surf_kose(i + 1, j)
	var hc := _surf_kose(i, j + 1)
	if u + v <= 1.0:
		var ha := _surf_kose(i, j)
		return ha + (hb - ha) * u + (hc - ha) * v
	var hd := _surf_kose(i + 1, j + 1)
	return hd + (hc - hd) * (1.0 - u) + (hb - hd) * (1.0 - v)


const SURF_DX := (EXT + EXT) / 56      # LowPoly.terrain(-EXT, EXT, 36, 900, 56, 36) ızgarası
const SURF_DZ := (900.0 - 36.0) / 36

static func _surf_kose(i: int, j: int) -> float:
	var k := j * 57 + i
	var h := _surf_y[k]
	if is_nan(h):
		h = ground(-EXT + i * SURF_DX, 36.0 + j * SURF_DZ)
		_surf_y[k] = h
	return h


static func city_surf(x: float, z: float) -> float:
	if z < -700.0 or z > -3.0:
		return city_ground(x, z)
	if OS.get_thread_caller_id() != OS.get_main_thread_id():      # saklanan köşeler kilitsiz: iş parçacığı kendisi hesaplar
		return LowPoly.surface_y(x, z, -EXT, EXT, -700.0, -3.0, 56, 28, city_ground)
	if _sehir_surum != yer_surum:
		_sehir_surum = yer_surum
		_sehir_iz = LowPoly.Izgara.new(-EXT, EXT, -700.0, -3.0, 56, 28, city_ground)
	return _sehir_iz.y(x, z)


static var _sehir_iz: LowPoly.Izgara
static var _sehir_surum := -1


func _terrain() -> void:
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		var grass := Color("56663a").lerp(Color("7a7048"), clampf(0.5 + 0.5 * sin(x * 0.043 + z * 0.031), 0.0, 1.0) * 0.55)
		# Ölü bölge ve batarya kuşağı: çiğnenmiş, kararmış toprak
		var trampled := 1.0 - smoothstep(118.0, 170.0, z)
		var c := grass.lerp(Color("5a4a34"), trampled * 0.9).darkened(clampf(steep * 0.6, 0.0, 0.3))
		# Uzak tepeler havanın rengine çalar (hava perspektifi): ufukta koyu bant kalmasın
		return c.lerp(Color("7a8a80"), smoothstep(420.0, 860.0, z) * 0.55)
	load("res://scripts/level/zemin.gd").yore("kusatma", self)      # ZEMİN: yöre paleti
	LoadingScreen.nabiz("siegefield_arazi")
	add_child(LowPoly.terrain(-EXT, EXT, 36.0, 900.0, 56, 36, ground, cf))
	LoadingScreen.nabiz("siegefield_arazi")
	if sur_yeni:
		return
	var ccf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("7a7050").lerp(Color("5a6a40"), clampf(0.5 + 0.5 * sin(x * 0.05 - z * 0.04), 0.0, 1.0) * 0.6).darkened(clampf(steep * 0.5, 0.0, 0.25))
	LoadingScreen.nabiz("siegefield_arazi")
	add_child(LowPoly.terrain(-EXT, EXT, -700.0, -3.0, 56, 28, city_ground, ccf))
	LoadingScreen.nabiz("siegefield_arazi")


# ---------------------------------------------------------------- sur devamı

## İç surun kurulacak aralıkları (|x| a0..b0, sx yönünde): keep dikdörtgenlerinin iç sur hattını kestiği yerler çıkarılır
## Kapıların kestiği aralıklar: sp (|x| a0..b0, sx yönünde) kapı açıklıklarından (yarı genişlik GATE_HW) arındırılır
const GATE_HW := 3.5

func _gate_spans(sx: float, sp0: Vector2) -> Array:
	var spans: Array = [sp0]
	if not world_on:
		return spans
	for g: float in World1453.LAND_GATES:
		var c := sx * g
		var c0 := c - GATE_HW
		var c1 := c + GATE_HW
		var out: Array = []
		for sp: Vector2 in spans:
			if c1 <= sp.x or c0 >= sp.y:
				out.append(sp)
				continue
			if c0 > sp.x:
				out.append(Vector2(sp.x, c0))
			if c1 < sp.y:
				out.append(Vector2(c1, sp.y))
		spans = out
	return spans


## Kapı: iki yanında kule, açıklığın üstünde kemer (iç ve dış surda), hendeğin üstünde dolgu geçit
func _gates(sx: float, a0: float, b0: float) -> void:
	if not world_on:
		return
	for g: float in World1453.LAND_GATES:
		var c := sx * g
		if c - GATE_HW < a0 or c + GATE_HW > b0:
			continue
		var x := sx * c
		# Bölgenin kendi iç suru olan yerde (ByzCity: Romanos Kapısı) iç surun kapısını bölge kurar; burada yalnız dış sur
		var own := _keep_covers_inner(x)
		# Kuleler açıklığa 5 cm taşar: surun ucu kulenin içinde kalır (aynı düzlemde titreşen yüz olmaz)
		for k: float in [-1.0, 1.0]:
			if not own:
				Props.set_pattern(Props.box(self, Vector3(4.0, LandWalls.INNER_H + 4.4, 6.0), Vector3(x + k * (GATE_HW + 1.95), (LandWalls.INNER_H + 4.4) * 0.5, -2.3), Color.WHITE), STONE.darkened(0.06), "ashlar")
			Props.set_pattern(Props.box(self, Vector3(3.0, LandWalls.OUTER_H + 2.4, 4.0), Vector3(x + k * (GATE_HW + 1.45), (LandWalls.OUTER_H + 2.4) * 0.5, 15.0), Color.WHITE), STONE.darkened(0.1), "ashlar")
		if not own:
			Props.set_pattern(Props.box(self, Vector3(GATE_HW * 2.0, 3.0, 3.4), Vector3(x, 10.5, -2.3), Color.WHITE), STONE.darkened(0.12), "ashlar")
		Props.set_pattern(Props.box(self, Vector3(GATE_HW * 2.0, 2.0, 2.0), Vector3(x, 7.0, 15.0), Color.WHITE), STONE.darkened(0.12), "ashlar")
		# Açık kapı kanatları (iç yüzde, iki yana yaslı)
		if not own:
			for k: float in [-1.0, 1.0]:
				Props.box(self, Vector3(0.15, 5.0, 3.2), Vector3(x + k * (GATE_HW - 0.2), 2.5, 0.9), Color("4a3220"))
		# Kapı açıklıklarının altında eşik taşı (surun durduğu şeritte döşeme yok); üstü 2 cm aşağıda, döşemeyle aynı
		# düzlemde titreşmesin
		if not own:
			Props.box(self, Vector3(GATE_HW * 2.0, 0.4, 4.4), Vector3(x, -0.22, -2.3), STONE.darkened(0.2))
		Props.box(self, Vector3(GATE_HW * 2.0, 0.4, 3.0), Vector3(x, -0.22, 15.0), STONE.darkened(0.2))
		# Hendek üstünde dolgu geçit (üstü y 0)
		Props.box(self, Vector3(GATE_HW * 2.0, 3.0, 16.0), Vector3(x, -1.5, 28.0), Color("6a5a40"))


## Keep dikdörtgenlerinden biri iç sur hattını (z −2.3) x'te kesiyor mu (orada iç suru bölge kurar)
func _keep_covers_inner(x: float) -> bool:
	for r: Rect2 in keep:
		if r.position.y <= -2.3 and r.end.y >= -2.3 and x >= r.position.x and x <= r.end.x:
			return true
	return false


## Hendekten çıkış: her ~80 m'de hendeğin dış yüzüne yaslı taş rampa (kapıların yanında yok)
func _ditch_ramps(sx: float, a0: float, b0: float) -> void:
	if not world_on:
		return
	var t := a0 + 40.0
	while t < b0 - 10.0:
		var near := false
		for g: float in World1453.LAND_GATES:
			if absf(sx * t - g) < 20.0:
				near = true
		if not near:
			var x := sx * t
			var r := Props.ramp(self, Vector3(x, -2.9, 33.6), Vector3(x + sx * 9.0, 0.05, 33.6), 3.2, Color.WHITE)
			Props.set_pattern(r, STONE.darkened(0.25), "ashlar")
			var r2 := Props.ramp(self, Vector3(x + sx * 4.0, -2.9, 22.4), Vector3(x + sx * 13.0, 0.05, 22.4), 3.2, Color.WHITE)
			Props.set_pattern(r2, STONE.darkened(0.25), "ashlar")
		t += 80.0


## Surdaki figürlerin çoklu ağdaki kopyalarını bulur (RearLife yakında gerçek savunana çevirince gizler)
func _index_wall_watch(xfs: Array, placed: Array) -> void:
	var at := {}
	for n in placed:
		var mmi := n as MultiMeshInstance3D
		if mmi == null:
			continue
		for i in mmi.multimesh.instance_count:
			var o := mmi.multimesh.get_instance_transform(i).origin
			var k := Vector3i(roundi(o.x * 10.0), roundi(o.y * 10.0), roundi(o.z * 10.0))
			if not at.has(k):
				at[k] = []
			(at[k] as Array).append([mmi, i])
	for i in xfs.size():
		var xf: Transform3D = xfs[i]
		var o := xf.origin
		var k := Vector3i(roundi(o.x * 10.0), roundi(o.y * 10.0), roundi(o.z * 10.0))
		var arm: String = ["spear_shield", "bow", "spear"][i % 3]
		wall_watch.append([xf, {"side": "B", "coat": Garrison.COATS[i % Garrison.COATS.size()], "arm": arm}, at.get(k, [])])


## Dış surun gövdesi: Lykos gediğinde (WallRear.STOCKADE) yıkık, yerinde barikat var
func _outer_spans(sx: float, sp: Vector2) -> Array:
	if sx < 0.0 or not WallRear.stockade_on(self):
		return [sp]
	var c0: float = WallRear.STOCKADE.x
	var c1: float = WallRear.STOCKADE.y
	if c1 <= sp.x or c0 >= sp.y:
		return [sp]
	var out: Array = []
	if c0 > sp.x:
		out.append(Vector2(sp.x, c0))
	if c1 < sp.y:
		out.append(Vector2(c1, sp.y))
	return out


func _in_stockade(x: float, m := 0.0) -> bool:
	return x > WallRear.STOCKADE.x - m and x < WallRear.STOCKADE.y + m and WallRear.stockade_on(self)


func _inner_spans(sx: float, a0: float, b0: float) -> Array:
	var spans: Array = [Vector2(a0, b0)]
	for r: Rect2 in keep:
		if r.position.y > -2.3 or r.end.y < -2.3:
			continue
		var c0 := minf(sx * r.position.x, sx * r.end.x)
		var c1 := maxf(sx * r.position.x, sx * r.end.x)
		var out: Array = []
		for sp: Vector2 in spans:
			if c1 <= sp.x or c0 >= sp.y:
				out.append(sp)
				continue
			if c0 > sp.x:
				out.append(Vector2(sp.x, c0))
			if c1 < sp.y:
				out.append(Vector2(c1, sp.y))
		spans = out
	return spans


func _wall_extension() -> void:
	# G23: eski dünyanın kara surları yeni kalemle (EskiSur). Kutu sur kurulmaz; aşağıdaki döngü aynı rng sırasıyla
	# "kuru" çalışır (kule boyu, sancak, yara, savunan, ateş çekimleri aynı; ordugâh, siper, bölük dizilişi kaymaz).
	var yk := yeni_kalem
	if yk:
		EskiSur.kur(self)
	var len := EXT - WALL_X0
	var d := Dressing.new(71)
	d.chunk = 160.0
	var fd := Dressing.new(70)
	fd.chunk = 160.0
	var merl: Array = []
	var merl_o: Array = []
	var flag_k := 0
	for sx: float in [-1.0, 1.0]:
		var a0 := 0.0 if fill_center else WALL_X0
		var b0 := EXT if sx > 0.0 else minf(EXT, -wall_x_min)
		len = b0 - a0
		var cx := sx * (a0 + len * 0.5)
		if not yk:
			# Zemin: peribolos, dış surun önündeki set, korkuluk, hendek (dibi -3), iki yanı
			Props.box(self, Vector3(len, 0.4, 15.4), Vector3(cx, -0.23, 6.6), Color("6e6452"))   # üstü 3 cm aşağıda: bölgelerin zeminiyle titreşmesin
			Props.box(self, Vector3(len, 0.4, 4.0), Vector3(cx, -0.23, 17.6), Color("6e6452"))
			Props.box(self, Vector3(len, 0.2, 16.0), Vector3(cx, -3.0, 28.0), Color("3a3a30"))
			# Kapılarda (World1453.LAND_GATES) korkuluk, hendek duvarları ve surlar kesilir: ova ile şehir arası yürünür
			var gsp := _gate_spans(sx, Vector2(a0, b0))
			for sp: Vector2 in gsp:
				var gl := sp.y - sp.x
				var gx := sx * (sp.x + gl * 0.5)
				Props.box(self, Vector3(gl, 1.6, 0.8), Vector3(gx, 0.6, 19.15), STONE.darkened(0.1))
				Props.box(self, Vector3(gl, 2.98, 0.6), Vector3(gx, -1.51, 20.0), STONE.darkened(0.3))
				Props.box(self, Vector3(gl, 2.98, 0.6), Vector3(gx, -1.51, 36.0), Color("4a4436"))
				for ow: Vector2 in _outer_spans(sx, sp):
					var ol := ow.y - ow.x
					Props.set_pattern(Props.box(self, Vector3(ol, LandWalls.OUTER_H, 2.0), Vector3(sx * (ow.x + ol * 0.5), LandWalls.OUTER_H * 0.5, 15.0), Color.WHITE), STONE.darkened(0.05), "ashlar")
					Props.occluder(self, Vector3(ol, LandWalls.OUTER_H, 2.0), Vector3(sx * (ow.x + ol * 0.5), LandWalls.OUTER_H * 0.5, 15.0))
			# İç sur (12 m) ve dış sur (8 m). İç sur, bölgenin kendi iç suru olan yerde (ByzCity: Romanos Kapısı) kesilir.
			for span0: Vector2 in _inner_spans(sx, a0, b0):
				for span: Vector2 in _gate_spans(sx, span0):
					var sl := span.y - span.x
					Props.set_pattern(Props.box(self, Vector3(sl, LandWalls.INNER_H, 3.4), Vector3(sx * (span.x + sl * 0.5), LandWalls.INNER_H * 0.5, -2.3), Color.WHITE), STONE, "ashlar")
					Props.occluder(self, Vector3(sl, LandWalls.INNER_H, 3.4), Vector3(sx * (span.x + sl * 0.5), LandWalls.INNER_H * 0.5, -2.3))
			_gates(sx, a0, b0)
			_ditch_ramps(sx, a0, b0)
			var x := a0 + 1.0
			while x < b0:
				if _free(sx * x, -2.3, 0.5):
					merl.append(Transform3D(Basis.from_scale(Vector3(1.2, 1.0, 0.8)), Vector3(sx * x, LandWalls.INNER_H + 0.5, -0.9)))
				x += 2.0
			x = a0 + 0.5
			while x < b0:
				if _in_stockade(sx * x, 0.6):
					x += 1.8
					continue
				merl_o.append(Transform3D(Basis.from_scale(Vector3(1.1, 0.9, 0.7)), Vector3(sx * x, LandWalls.OUTER_H + 0.45, 15.7)))
				x += 1.8
		# İç sur kuleleri (55 m arayla; LandWalls'ın ±24'teki kulelerinin devamı) ve aralarda dış sur kuleleri
		var tx := 24.0 if fill_center else 79.0
		while tx < b0 - 10.0:
			var h := rng.randf_range(17.0, 20.0)
			var wx := sx * tx
			var at_gate := false
			for g: float in World1453.LAND_GATES:
				if world_on and absf(wx - g) < GATE_HW + 7.0:
					at_gate = true
			if at_gate or not _free(wx, -2.3, 5.0):
				tx += 55.0
				continue
			if not yk:
				var body := Props.box(self, Vector3(9.0, h, 8.1), Vector3(wx, h * 0.5, 0.0), Color.WHITE)   # surun iç yüzünden 5 cm taşar (aynı düzlem olmasın)
				Props.set_pattern(body, STONE.darkened(0.03), "ashlar")
				d.box(Vector3(9.8, 0.5, 8.8), Vector3(wx, h + 0.25, 0.0), STONE.darkened(0.12))
				for k in 8:
					var mx := -4.2 + (k % 4) * 2.8
					var mz := -3.8 if k < 4 else 3.8
					d.box(Vector3(1.1, 1.0, 1.0), Vector3(wx + mx, h + 1.0, mz), STONE.darkened(0.08))
				for k in 3:
					d.box(Vector3(0.8, 1.4, 0.1), Vector3(wx - 2.5 + k * 2.5, LandWalls.INNER_H + 2.0, 4.03), Color("1c1814"))
			if rng.randf() < 0.5:
				var fc := Color("8a1a2a") if rng.randf() < 0.5 else Color("d8b040")
				if not yk:
					d.box(Vector3(0.12, 3.2, 0.12), Vector3(wx, h + 2.6, 0.0), Color("3a2a1e"))
					_byz_sancak(fd, Vector3(wx, h + 4.15, 0.0), fc)
					_flag_spots.append(Vector3(wx, h + 3.6, 0.8))
				else:
					# sancak yeni kalemin iç kulesinin tepesinde (çekim sırası aynı; kule x'leri kalemin)
					var tp: Variant = EskiSur.sancak_yeri(sx, flag_k)
					flag_k += 1
					if tp != null:
						var q: Vector3 = tp
						d.box(Vector3(0.12, 3.2, 0.12), q + Vector3(0, 1.6, 0), Color("3a2a1e"))
						_byz_sancak(fd, q + Vector3(0, 3.15, 0.0), fc)
						_flag_spots.append(q + Vector3(0, 2.6, 0.8))
			var ox := sx * (tx + 27.5)
			if absf(ox) < b0 - 6.0 and not yk:
				var oh := LandWalls.OUTER_H + 3.0
				var ob := Props.box(self, Vector3(5.0, oh, 5.0), Vector3(ox, oh * 0.5, 17.0), Color.WHITE)
				Props.set_pattern(ob, STONE.darkened(0.08), "ashlar")
				for k in 4:
					d.box(Vector3(1.0, 0.9, 1.0), Vector3(ox + (k % 2 - 0.5) * 4.0, oh + 0.45, 17.0 + (k / 2 - 0.5) * 4.0), STONE.darkened(0.12))
			tx += 55.0
		# Top yaraları: dış surun dibinde moloz, yüzde is ve oyuk, üstte tahta-fıçı yaması (yeni kalemde: yalnız çekim;
		# kalemin kendi hasar dili var)
		for i in 9:
			var hx := sx * rng.randf_range(a0 + 8.0, b0 - 30.0)
			for k in 7:
				var br := rng.randf_range(0.6, 1.4)
				var bx := hx + rng.randf_range(-2.8, 2.8)
				var by := rng.randf_range(-0.1, 0.5)
				var bz := 17.2 + rng.randf_range(0.0, 1.8)
				var bc := STONE.darkened(rng.randf_range(0.05, 0.3))
				if not yk:
					d.ball(br, Vector3(bx, by, bz), bc, Vector3(1.2, 0.6, 1.0), 6)
			var sw := rng.randf_range(3.0, 5.0)
			var sh := rng.randf_range(2.0, 4.0)
			var syy := rng.randf_range(2.5, 5.0)
			if not yk:
				d.box(Vector3(sw, sh, 0.1), Vector3(hx, syy, 16.03), Color("5a5246"))
				if i % 2 == 0:
					d.box(Vector3(3.6, 0.9, 0.5), Vector3(hx, LandWalls.OUTER_H + 0.45, 15.6), WOOD.darkened(0.2))
					d.cyl(0.35, 0.9, Vector3(hx + 1.2, LandWalls.OUTER_H + 0.45, 15.0), WOOD, Vector3.ZERO, 8)
	if not yk:
		Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(STONE.darkened(0.06), 0.0, false, "ashlar"))
		Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl_o, [], Props.mat(STONE.darkened(0.1), 0.0, false, "ashlar"))
	d.build(self)
	_byz_flags = fd.build(self)
	# Surlarda nöbet tutan savunanlar (uzak siluet; son hücumda Assault kendi savunanlarını koyar)
	var men: Array = []
	var x3 := (4.0 if fill_center else WALL_X0 + 4.0)
	# Yeni kalemde sur yolları: dış sur yolu ve iç sur yolu (kule, merdiven, kapı ve gedik dışı)
	var dy_o := EskiSur.DIS_YOL_Y if yk else LandWalls.OUTER_H
	var dz_o := EskiSur.DIS_YOL_Z if yk else 14.9
	var dy_i := EskiSur.IC_YOL_Y if yk else LandWalls.INNER_H
	var dz_i := EskiSur.IC_YOL_Z if yk else -1.6
	# Kuşatmanın her günü surlar dolu: dış surun yürüyüş yolunda 3–4 m'de bir, iç surda 4–6 m'de bir savunan
	while x3 < EXT - 4.0:
		for sx: float in [-1.0, 1.0]:
			if sx < 0.0 and -x3 < wall_x_min + 4.0:
				continue
			if assault and x3 < 80.0:
				continue
			var ox := sx * (x3 + rng.randf_range(-0.8, 0.8))
			# 1453'te 7–8 bin savunan 22 km sura yetmiyordu: dış sur (asıl hat) Lykos'ta sık, uzaklarda seyrek;
			# iç sura yalnız gözcü kalır
			var dense := WallRear.busy(ox)
			if rng.randf() < 0.15 + 0.6 * dense and _free(ox, 14.9, 2.0) and not _in_stockade(ox, 1.0):
				if not yk or EskiSur.dis_yol_bos(ox, 0.6):
					men.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(ox, dy_o, dz_o)))
				else:
					rng.randf_range(-0.3, 0.3)
			var ix := sx * (x3 + rng.randf_range(1.0, 2.5))
			if rng.randf() < 0.1 and _free(ix, -1.6, 2.0):
				if not yk or EskiSur.ic_yol_bos(ix, 0.6):
					men.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(ix, dy_i, dz_i)))
				else:
					rng.randf_range(-0.3, 0.3)
		x3 += rng.randf_range(2.8, 4.2)
	_wall_men = Node3D.new()
	add_child(_wall_men)
	var far: Array = men
	if world and WallRear.active(self):
		# Kuşatma günleri: dış surdaki okçular ovaya, Osmanlı'nın siperlerine doğru ok atar (poz döngüsü, oklar uçar ve
		# saplanır). Eskiden yayı germiş donup kalıyorlardı.
		far = []
		wall_crew = PoseCrew.new(74)
		OkToplu.kur(wall_crew, OkToplu.TEK)      # attıkları oklar birlikte çizilir
		wall_crew.set_meta("no_walk", true)
		_wall_men.add_child(wall_crew)
		for i in men.size():
			var xf: Transform3D = men[i]
			if i % 3 == 1 and xf.origin.z > 10.0:
				var coat: Color = Garrison.COATS[i % Garrison.COATS.size()]
				wall_crew.add(xf, {"side": "B", "coat": coat, "arm": "bow"}, "archer", -1, Vector2(30.0, 62.0))
				wall_archers.append([xf, wall_crew.size() - 1, coat])
			else:
				far.append(xf)
		wall_crew.build()
	var placed := Garrison.far_men(_wall_men, far, Garrison.COATS)
	if world:
		_index_wall_watch(far, placed)
	# Gece: surlarda nöbet ateşleri
	var nd := Dressing.new(72)
	nd.chunk = 160.0
	var x2 := 40.0
	while x2 < EXT:
		for sx: float in [-1.0, 1.0]:
			if sx < 0.0 and -x2 - 12.0 < wall_x_min:
				continue
			if rng.randf() < 0.85:
				if not yk:
					nd.glow(Vector3(0.35, 0.5, 0.35), Vector3(sx * x2, LandWalls.OUTER_H + 1.3, 15.2), Color("ffb040"))
				elif EskiSur.dis_yol_bos(sx * x2, 0.6):
					nd.glow(Vector3(0.35, 0.5, 0.35), Vector3(sx * x2, EskiSur.DIS_YOL_Y + 1.3, EskiSur.DIS_YOL_Z - 0.2), Color("ffb040"))
			if rng.randf() < 0.7:
				if not yk:
					nd.glow(Vector3(0.4, 0.6, 0.4), Vector3(sx * (x2 + 6.0), LandWalls.INNER_H + 1.4, -1.2), Color("ffb040"))
				elif EskiSur.ic_yol_bos(sx * (x2 + 6.0), 0.6):
					nd.glow(Vector3(0.4, 0.6, 0.4), Vector3(sx * (x2 + 6.0), EskiSur.IC_YOL_Y + 1.4, EskiSur.IC_YOL_Z), Color("ffb040"))
		x2 += 12.0
	_night.append(nd.build(self))


## Surun kuzey ucunun ötesi (tek harita): Haliç'in suyu, kıyı boyunca şehrin Haliç surları, karşıda Osmanlı yakası
## (Kasımpaşa sırtları, çadırlar, demirli kadırgalar). Uzak görünüm; oynanış alanı değil.
func _horn_end() -> void:
	var wx := wall_x_min - 120.0          # Blakherna surunun ucu (Haliç kıyısı)
	var water := Props.box(self, Vector3(1600.0, 0.2, 2600.0), Vector3(wx - 800.0 - 6.0, -1.6, -600.0), Color("2e4a5e"))
	water.material_override = CityPanorama.water_mat()
	# Şehir kıyısı: Haliç surları (kıyı boyunca -z), kuleler; içeride evler (SiegeField şehri) devam eder
	var d := Dressing.new(91)
	d.chunk = 200.0
	var wall := Props.box(self, Vector3(3.0, 10.0, 1500.0), Vector3(wx + 1.5, 5.0, -740.0), Color.WHITE)
	Props.set_pattern(wall, STONE.darkened(0.15), "ashlar")
	var merl: Array = []
	var z := 10.0
	while z > -1500.0:
		var tw := Props.box(self, Vector3(7.0, 14.0, 7.0), Vector3(wx + 2.0, 7.0, z - 22.0), Color.WHITE)
		Props.set_pattern(tw, STONE.darkened(0.2), "ashlar")
		Props.box(self, Vector3(7.2, 0.4, 7.2), Vector3(wx + 2.0, 9.0, z - 22.0), Color("9a5040"))
		for k in 10:
			merl.append(Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 1.2)), Vector3(wx + 0.4, 10.5, z - 2.0 - k * 4.0)))
		z -= 44.0
	Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(STONE.darkened(0.2), 0.0, false, "ashlar"))
	d.box(Vector3(30.0, 1.2, 1700.0), Vector3(wx + 18.0, -0.6, -740.0), Color("7a7050"))
	# Karşı kıyı: alçak sırtlar, çadırlar, ağaçlar, kıyıda kadırgalar
	var far := wx - 320.0
	for i in 26:
		var p := Vector3(far - rng.randf_range(0.0, 500.0), 0, rng.randf_range(-1400.0, 300.0))
		var r := rng.randf_range(90.0, 220.0)
		d.ball(r, Vector3(p.x - r * 0.6, -r * 0.82 + rng.randf_range(14.0, 40.0), p.z), Color("5e6a3e").darkened(rng.randf_range(0.0, 0.25)), Vector3(1.0, 1.0, 1.4), 10)
	for i in 160:
		var p := Vector3(far + rng.randf_range(-60.0, 40.0), 0, rng.randf_range(-1200.0, 200.0))
		d.prism(Vector3(4.0, 3.0, 4.0), p + Vector3(0, 3.0, 0), [Color("e8dcc0"), Color("d8c8a0"), Color("c8262f")][i % 3])
	for i in 14:
		var p := Vector3(far + 70.0 + rng.randf_range(0.0, 60.0), -0.4, rng.randf_range(-1100.0, 100.0))
		d.box(Vector3(4.0, 1.4, 22.0), p, Color("4a3220"))
		d.cyl(0.15, 10.0, p + Vector3(0, 5.5, 0), Color("5a3e26"), Vector3.ZERO, 5)
	d.build(self)
	# Gece: karşı kıyıda ordugâh ateşleri, Haliç surunda nöbet ateşleri
	var nd := Dressing.new(92)
	nd.chunk = 200.0
	for i in 160:
		nd.glow(Vector3(0.9, 1.0, 0.9), Vector3(far + rng.randf_range(-400.0, 40.0), 1.0 + rng.randf_range(0.0, 20.0), rng.randf_range(-1300.0, 250.0)), Color("ffa040"))
	z = 0.0
	while z > -1400.0:
		nd.glow(Vector3(0.4, 0.6, 0.4), Vector3(wx + 2.0, 11.0, z), Color("ffb040"))
		z -= 60.0
	_night.append(nd.build(self))


func _exit_tree() -> void:
	if preload("res://scripts/acikdunya/emanet.gd").tasinir(self):
		return            # dünya sıradaki bölüme taşınıyor: düz alanlar, tek harita ayarı kalır
	genel_sifirla()


static func genel_sifirla() -> void:
	flat_rects = []
	flat_y = -0.03
	flat_blend = 0.0
	blend_rects = []
	world_on = false
	yeni_kalem_on = false


# ---------------------------------------------------------------- şehir

func _city() -> void:
	var nd := Dressing.new(73)
	nd.chunk = 160.0
	if world:
		# Tek harita: evler şehrin planından (CityPlan), sokak kenarına dizili (döşemeyi HornWorld kurar)
		var iz := LowPoly.Izgara.new(-EXT, EXT, -700.0, -3.0, 56, 28, city_ground)
		var free := func(x: float, z: float, margin: float) -> bool:
			return not (absf(x) < 56.0 and z > -46.0 and not fill_center) and _free(x, z, margin, true)
		CityHouses.build(self, CityPlan.houses_in(-700.0, INF), iz.y, free, nd)
	else:
		var houses: Array = []
		var hcols: Array = []
		for i in 2600:
			var x := rng.randf_range(-EXT, EXT)
			var z := -8.0 - pow(rng.randf(), 1.3) * 560.0
			if (absf(x) < 56.0 and z > -46.0 and not fill_center) or not _free(x, z, 4.0, true):
				continue
			var s := Vector3(rng.randf_range(5.0, 11.0), rng.randf_range(4.5, 11.0), rng.randf_range(5.0, 10.0))
			# Görünen (kaba ızgaralı) arazinin üstüne oturur: yamaçta havada kalmaz
			var st := LowPoly.seat(x, z, s.x * 0.6, s.z * 0.6, func(px: float, pz: float) -> float:
				return LowPoly.surface_y(px, pz, -EXT, EXT, -700.0, -3.0, 56, 28, city_ground))
			s.y += st.y
			houses.append(Scenery._t(Vector3(x, st.x, z), Vector3(0, rng.randf_range(-0.3, 0.3), 0), s))
			hcols.append([Color("e8d8c0"), Color("d8c0a0"), Color("c8a888"), Color("e0ccb0"), Color("b89a80")][i % 5])
		Scenery.scatter(self, Scenery.house_mesh(), houses, hcols)
	# Kiliseler (tuğla gövde, pencereli kasnak, kurşun kubbe) ve manastır kuleleri
	var kd := Dressing.new(547)
	kd.chunk = 160.0
	for i in (60 if world else 16):
		var p := Vector3(rng.randf_range(-EXT * 0.8, EXT * 0.8), 0, rng.randf_range(-80.0, -520.0))
		var r := rng.randf_range(5.0, 8.5)
		if world and (not World1453.in_city(p.x, p.z, 20.0) or not _free(p.x, p.z, 12.0, true) or CityPlan.blocked(p.x, p.z, r * 1.6) or WallRear.in_band(p.x, p.z, r * 2.0)):
			continue
		if world and WallRear.in_serit(p.x, p.z, r * 2.0):
			continue                    # G21: Lykos şeridinde ayakta kilise yok (WallRear: yıkık kilise; rng çekimlerinden sonra)
		p.y = city_surf(p.x, p.z) - 0.3
		Scenery.UZAK.kilise(kd, p, r, 0.16 * sin(p.x))      # apsis doğuda (−z)
	kd.build(self)
	if not world:
		Scenery.hagia_sophia(self, Vector3(170, city_surf(170, -560) - 1.0, -560), 1.0)
	var cyp: Array = []
	for i in (1000 if world else 420):
		var x := rng.randf_range(-EXT, EXT)
		var z := rng.randf_range(-12.0, -700.0 if world else -600.0)
		if (absf(x) < 56.0 and z > -46.0 and not fill_center) or not _free(x, z, 4.0, true) or (world and not World1453.in_city(x, z, 10.0)):
			continue
		if world and (CityPlan.blocked(x, z, 1.5) or WallRear.in_band(x, z)):
			continue
		var sc := rng.randf_range(0.9, 1.6)
		cyp.append(Scenery._t(Vector3(x, city_surf(x, z) - 0.1, z), Vector3.ZERO, Vector3(sc, sc * 1.2, sc)))
	Scenery.scatter(self, Scenery.cypress_mesh(), cyp, [])
	# Gece: şehirde yanan pencereler (tek haritada evlerin cephesinde)
	for i in (0 if world else 600):
		var x := rng.randf_range(-EXT, EXT)
		var z := rng.randf_range(-40.0, -560.0)
		if (absf(x) < 56.0 and z > -46.0 and not fill_center) or not _free(x, z, 4.0, true):
			continue
		nd.glow(Vector3(0.7, 0.9, 0.7), Vector3(x, city_surf(x, z) + rng.randf_range(2.0, 6.0), z), Color("ffc870"))
	_night.append(nd.build(self))
	if world:
		_night.append(WallRear.build(self))
		for c in get_children():
			if c is PoseCrew:
				OkToplu.kur(c, OkToplu.TEK)


# ---------------------------------------------------------------- ölü bölge

func _free(x: float, z: float, margin := 1.0, flat := false) -> bool:
	for r in keep:
		if (r as Rect2).grow(margin).has_point(Vector2(x, z)):
			return false
	if not flat:
		for r in open:
			if (r as Rect2).grow(margin).has_point(Vector2(x, z)):
				return false
	return true


func _no_mans_land() -> void:
	# Gülle çukurları (yassı, koyu), dağınık gülleler, saplanmış oklar: düz zemin izleri (open alanlara da girer)
	var craters: Array = []
	var ccols: Array = []
	for i in 160:
		var x := rng.randf_range(-320.0, 320.0)
		var z := rng.randf_range(38.0, 96.0)
		if not _free(x, z, 3.0):            # oynanan alanda kara çukur lekesi olmasın
			continue
		var r := rng.randf_range(1.2, 3.2)
		craters.append(Scenery._t(Vector3(x, 0.0, z), Vector3(0, rng.randf() * TAU, 0), Vector3(r, 1.0, r * rng.randf_range(0.8, 1.2))))
		ccols.append(Color("262219").lerp(Color("3a3326"), rng.randf()))
	if Scenery.HALK0:
		Scenery.scatter(self, Scenery._cyl(1.0, 0.05, 0.85, 10), craters, ccols)
	else:
		Scenery.scatter(self, Mutfak.cukur_ag(), craters, [], Mutfak.cukur_mat())
	var rims: Array = []
	for c: Transform3D in craters:
		rims.append(Transform3D(c.basis.scaled(Vector3(1.15, 1.0, 1.15)), c.origin + Vector3(0, -0.02, 0)))
	if Scenery.HALK0:      # yeni çukurun dudağı kendi ağında
		Scenery.scatter(self, Scenery._cyl(1.0, 0.16, 0.8, 10), rims, [], Props.mat(Color("4a4230")))
	var balls: Array = []
	for i in 90:
		var x := rng.randf_range(-300.0, 300.0)
		var z := rng.randf_range(20.5, 90.0)
		if z < 36.5 and z > 19.5:
			z = rng.randf_range(37.0, 60.0)
		if not _free(x, z, 1.0):
			continue
		var r := rng.randf_range(0.18, 0.34)
		balls.append(Scenery._t(Vector3(x, r * 0.6, z), Vector3.ZERO, Vector3.ONE * r))
	Scenery.scatter(self, Scenery._ball(1.0), balls, [], Props.mat(Color("5e5a52")))
	var arrows: Array = []
	for i in 360:      # ana rastgele sırası eskisi gibi ilerler (sonrakilerin yeri değişmesin)
		var x := rng.randf_range(-260.0, 260.0)
		var z := rng.randf_range(37.0, 72.0)
		if _free(x, z, 0.5, true):
			rng.randf()
			rng.randf()
	var ok_rn := RandomNumberGenerator.new()
	ok_rn.seed = 1453
	for q: Vector2 in Assault.kumele(Rect2(-260.0, 37.0, 520.0, 35.0), 460, ok_rn, 9):
		if _free(q.x, q.y, 0.5, true):
			arrows.append(Vector3(q.x, 0.0, q.y))
	Assault.ok_tarlasi(self, arrows, Vector3(0, 0, 1), 9)      # surdan atılmış
	Scenery.ground_detail(self, Rect2(-300.0, 37.0, 600.0, 80.0), 1800, func(_x: float, _z: float) -> float: return 0.0, Color("7a7448"), 1453,
		func(x: float, z: float) -> bool: return _free(x, z, 1.0, true))      # oynanan alana kaya düşmesin (36b'de yatan Leon'un kolu kayanın içindeydi)
	if not near_works:
		return
	# Mantolar (tekerlekli ahşap perde) ve arkalarında okçular; sepet siper çiftleri
	var d := Dressing.new(74)
	d.chunk = 160.0
	var archers: Array = []
	for i in 26:
		var x := rng.randf_range(-280.0, 280.0)
		var z := rng.randf_range(44.0, 82.0)
		if not _free(x, z, 4.0):
			continue
		var yaw := atan2(x * 0.1, 1.0)            # yerel -z sura bakar; askerler arkada (+z)
		d.at(Vector3(x, 0, z), yaw)
		if i % 3 == 2:
			for k in 3:
				_gabion(d, Vector3(-1.4 + k * 1.4, 0, 0), 0.62, 1.5)
		else:
			if Scenery.HALK0:
				d.box(Vector3(3.2, 2.3, 0.18), Vector3(0, 1.35, 0), WOOD.darkened(0.15), Vector3(-8, 0, 0))
				for k in 5:
					d.box(Vector3(0.1, 2.3, 0.22), Vector3(-1.4 + k * 0.7, 1.35, 0.02), WOOD.darkened(0.35), Vector3(-8, 0, 0))
			else:
				for k in 8:
					var kk := fposmod(k * 0.39 + x * 0.011, 1.0)
					d.kalas(Vector3(0.39, 2.2 + 0.2 * kk, 0.08), Vector3(-1.4 + k * 0.4, 1.33, 0), WOOD.darkened(0.05 + 0.28 * kk), Vector3(-8, 0, 0))
				for hy: float in [0.65, 1.95]:
					d.kalas(Vector3(3.25, 0.14, 0.07), Vector3(0, hy, 0.08 + (1.35 - hy) * 0.14), WOOD.darkened(0.35), Vector3(-8, 0, 0))
			for k in 2:
				d.cyl(0.35, 0.12, Vector3(-1.3 + k * 2.6, 0.35, 0.35), Color("3a2a1e"), Vector3(0, 0, 90), 8)
			d.box(Vector3(0.1, 0.1, 1.4), Vector3(0, 0.9, 0.9), WOOD, Vector3(-40, 0, 0))
		for k in rng.randi_range(1, 3):
			var q := Vector3(x, 0, z) + Basis(Vector3.UP, yaw) * Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(0.9, 1.8))
			archers.append([Transform3D(Basis(Vector3.UP, yaw + PI + rng.randf_range(-0.3, 0.3)), q), COATS[rng.randi() % COATS.size()]])
	d.build(self)
	_soldiers(archers, null, true, "saf")


# ---------------------------------------------------------------- siper ve bataryalar

func _gap(x: float) -> bool:
	if x > -8.0 and x < 26.0:
		return true                                 # büyük topun mazgalı
	if assault and absf(x) < 88.0:
		return true                                 # son hücumda ordu siperin önünde
	for g: float in GAPS:
		if absf(x - g) < 5.0:
			return true                             # geçitler
	return not _free(x, RAMPART_Z, 2.0)


## Kazılmış toprak set: çukurların topaklı toprağı, tonu taze kazılmış nemli toprağa çekilir (açık sarısıyla yakından
## kum tepesi gibi duruyordu)
static var _set_mat: StandardMaterial3D
static func _set_malzeme() -> StandardMaterial3D:
	if _set_mat == null:
		_set_mat = Mutfak.cukur_mat().duplicate()
		_set_mat.albedo_color = Color(0.8, 0.69, 0.58)
		# Çukurların kaya dokusu yatay damarlıdır: setin eteğinde çizgi çizgi uzuyordu. Burada yönsüz kesekli toprak
		var fn := FastNoiseLite.new()
		fn.seed = 31
		fn.frequency = 0.022
		fn.fractal_octaves = 6
		fn.fractal_gain = 0.62
		var rampa := Gradient.new()
		rampa.offsets = PackedFloat32Array([0.0, 0.34, 0.5, 0.68, 1.0])
		rampa.colors = PackedColorArray([Color(0.54, 0.51, 0.47), Color(0.67, 0.64, 0.6), Color(0.84, 0.82, 0.78), Color(0.95, 0.93, 0.9), Color(1, 1, 1)])
		var nt := NoiseTexture2D.new()
		nt.width = 512
		nt.height = 512
		nt.seamless = true
		nt.generate_mipmaps = true
		nt.noise = fn
		nt.color_ramp = rampa
		_set_mat.albedo_texture = nt
		_set_mat.uv1_scale = Vector3.ONE * 0.45
		_set_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		# Siperin içinden 1 m'den bakınca doku bulanık kalıyordu: ikinci, sık katman (kesek, ufak çakıl; 0,5 m'de bir döner)
		_set_mat.albedo_color = Color(0.74, 0.72, 0.69)
		_set_mat.detail_enabled = true
		_set_mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		_set_mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		_set_mat.uv2_triplanar = true
		_set_mat.uv2_scale = Vector3.ONE * 1.9
		for kabart: bool in [false, true]:
			var hn := FastNoiseLite.new()
			hn.seed = 47
			hn.noise_type = FastNoiseLite.TYPE_CELLULAR
			hn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE      # ters çevrilir: yuvarlak kesekler (çatlak ağı düz sıva gibi okunuyordu)
			hn.frequency = 0.034
			hn.fractal_octaves = 3
			hn.fractal_gain = 0.55
			hn.domain_warp_enabled = true
			hn.domain_warp_amplitude = 14.0
			hn.domain_warp_frequency = 0.02
			var dt := NoiseTexture2D.new()
			dt.width = 512
			dt.height = 512
			dt.seamless = true
			dt.generate_mipmaps = true
			dt.noise = hn
			dt.invert = true
			if kabart:
				dt.as_normal_map = true
				dt.bump_strength = 9.0
				_set_mat.detail_normal = dt
			else:
				var dr := Gradient.new()
				dr.offsets = PackedFloat32Array([0.0, 0.16, 0.45, 1.0])
				dr.colors = PackedColorArray([Color(0.5, 0.47, 0.44), Color(0.74, 0.72, 0.69), Color(0.9, 0.88, 0.86), Color(1, 1, 1)])
				dt.color_ramp = dr
				_set_mat.detail_albedo = dt
	return _set_mat


func _trench() -> void:
	var d := Dressing.new(75)
	d.chunk = 160.0
	var stakes: Array = []
	var set_l := {"kesek": [], "tas": [], "kok": [], "ot": [], "ot_r": [], "iz": [], "sepet": [], "cit": [], "torba": []}
	var x := -EXT + 10.0
	var seg_start := x
	var in_seg := false
	while x <= EXT - 10.0:
		var g := _gap(x)
		if not g and not in_seg:
			seg_start = x
			in_seg = true
		if (g or x >= EXT - 10.5) and in_seg:
			var l := x - seg_start
			if l > 2.0:
				var cx := seg_start + l * 0.5
				if not Scenery.HALK0:
					var pn := maxi(1, int(ceil(l / 60.0)))      # parça parça: görüş dışındaki çizilmesin
					for k in pn:
						var sm := MeshInstance3D.new()
						sm.mesh = Mutfak.toprak_set(l / pn + (0.6 if pn > 1 else 0.0), 75 + int(cx) + k)
						if absf(seg_start + (k + 0.5) * l / pn + 12.0) < l / pn * 0.5 + 50.0:
							sm.mesh = _ince_set(sm.mesh, 31 + k)
						sm.material_override = _set_malzeme()
						sm.position = Vector3(seg_start + (k + 0.5) * l / pn, 0, RAMPART_Z)
						sm.set_meta("no_bake", true)
						sm.add_to_group("kusatma_seti")
						add_child(sm)
						if absf(sm.position.x + 12.0) < l / pn * 0.5 + 50.0:
							_set_ayrinti(sm, set_l)
				else:
					d.box(Vector3(l, 0.06, 3.2), Vector3(cx, 0.0, RAMPART_Z - 3.6), Color("2e2820"))
					d.prism(Vector3(4.2, 1.9, l), Vector3(cx, 0.9, RAMPART_Z), EARTH.lightened(0.05), Vector3(0, 90, 0))
					d.box(Vector3(l, 0.12, 0.12), Vector3(cx, 1.2, RAMPART_Z - 2.4), WOOD.darkened(0.2))
			in_seg = false
		if not g and fmod(x + EXT, 0.9) < 0.5:
			var b := Basis(Vector3.RIGHT, deg_to_rad(-22.0)) * Basis.from_scale(Vector3(1, rng.randf_range(0.9, 1.15), 1))
			stakes.append(Transform3D(b, Vector3(x, 0.8, RAMPART_Z - 2.3)))
		x += 0.45
	d.build(self)
	if Scenery.HALK0:
		Scenery.scatter(self, Scenery._cyl(0.08, 2.2, 0.01, 5), stakes, [], Props.mat(WOOD.darkened(0.1)))
	else:      # her kazığın eğimi ve yönü az farklı, dibi toprakta
		# Oyuncunun yürüdüğü kesim (x −62…38): soyulmamış kabuklu, baltayla yontulmuş, boyu ve aralığı tutmayan kazıklar; arada
		# kırık, yatık ve sökülmüş olanlar, üstünden geçen bağ sırıkları. Uzaktakiler tek örgü (cetvelle dizilmiş gibiydi). Tek çizim.
		var rn := RandomNumberGenerator.new()
		rn.seed = 2053
		var yakin: Array = []
		var uzak: Array = []
		var once := Vector3.INF
		for t: Transform3D in stakes:
			if t.origin.x < -62.0 or t.origin.x > 38.0:
				uzak.append(t)
				continue
			var zar := rn.randf()
			var dip := Vector3(t.origin.x + rn.randf_range(-0.24, 0.24), -0.3, RAMPART_Z - 1.87 + rn.randf_range(-0.2, 0.2))
			if zar < 0.06:
				once = Vector3.INF
				continue
			var eg := deg_to_rad(rn.randf_range(13.0, 31.0))
			var yon := Vector3(rn.randf_range(-0.2, 0.2), cos(eg), -sin(eg)).normalized()
			var renk := Color("6b543a").lerp(Color("57493a"), rn.randf())
			if zar < 0.13:      # kırılmış: kısa kök, yanında yatan ucu
				yakin.append([dip, dip + yon * rn.randf_range(0.65, 1.1), 0.07, 0.0, renk])
				yakin.append([dip + Vector3(-0.3, 0.42, -1.0), dip + Vector3(rn.randf_range(0.5, 0.9), 0.4, -1.6), 0.062, 0.22, renk])
				once = Vector3.INF
				continue
			var uc := dip + yon * rn.randf_range(1.95, 2.75)
			yakin.append([dip, uc, rn.randf_range(0.055, 0.085), rn.randf_range(0.2, 0.36), renk])
			var bag := dip + yon * rn.randf_range(1.25, 1.42) + Vector3(0, 0, 0.085)
			if once != Vector3.INF and rn.randf() < 0.82:
				var tasma := (bag - once).normalized() * 0.16
				yakin.append([once - tasma, bag + tasma, 0.028, 0.0, Color("5d4a34")])
			once = bag
		stakes = uzak
		_set_kur(set_l)
		Mutfak.direkler(self, yakin, Color("6b543a"), 53).set_meta("no_walk", true)
		for i in stakes.size():
			var t: Transform3D = stakes[i]
			t.basis = Basis(Vector3.UP, sin(i * 2.3) * 0.22) * Basis(Vector3.FORWARD, cos(i * 1.7) * 0.12) * t.basis
			t.origin.y -= 0.12
			stakes[i] = t
		Scenery.scatter(self, Scenery._cyl(0.085, 2.3, 0.012, 7), stakes, [], Props.mat(WOOD.darkened(0.2)))


## Yakın kesimin ince örgüsü: setin ağı üçe üçe bölünür, kürek kürek atılmış toprağın öbekleri, akmış yerleri ve kırık sırtı
## eklenir (sırtı cetvel çizgisi, yüzü gergin perde gibiydi). Kenar sıraları yerinde kalır: ovaya eskisi gibi karışır.
const SET_SIRA := 31
static func _ince_set(kaba: ArrayMesh, tohum: int) -> ArrayMesh:
	var arr: Array = kaba.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var w := 11
	var nx := v.size() / w - 1
	if v[1].x - v[0].x > 0.4:      # SurfaceTool normal üretirken ilk iki sütunu iç içe dizer (0,0 1,0 0,1 1,1 …): geri açılır
		var v0 := v.duplicate()
		var c0 := c.duplicate()
		for j in w:
			for i in 2:
				v[i * w + j] = v0[j * 2 + i]
				c[i * w + j] = c0[j * 2 + i]
	var izgara := PackedVector3Array()
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.5
	nz.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iu in nx * 3 + 1:
		var i := mini(iu / 3, nx - 1)
		var fu := iu / 3.0 - i
		for iq in SET_SIRA:
			var j := mini(iq / 3, w - 2)
			var fq := iq / 3.0 - j
			var p := v[i * w + j].lerp(v[(i + 1) * w + j], fu).lerp(v[i * w + j + 1].lerp(v[(i + 1) * w + j + 1], fu), fq)
			var r := c[i * w + j].lerp(c[(i + 1) * w + j], fu).lerp(c[i * w + j + 1].lerp(c[(i + 1) * w + j + 1], fu), fq)
			var kenar := smoothstep(0.0, 4.0, float(iq)) * smoothstep(0.0, 4.0, float(SET_SIRA - 1 - iq)) * smoothstep(0.1, 0.7, p.y)
			var obek := nz.get_noise_2d(p.x * 1.3, p.z * 1.6)
			var ufak := nz.get_noise_2d(p.x * 5.5 + 90.0, p.z * 5.5)
			var sirt := smoothstep(1.1, 1.7, p.y)
			# Sırt düz çizgi değil: gülle ve yağmurun indirdiği alçaklar, yeni toprak atılmış yüksekçe yerler
			var bas := smoothstep(0.5, 1.6, p.y)
			p.y += bas * (0.34 * smoothstep(0.1, 0.42, nz.get_noise_2d(p.x * 0.8, 900.0)) - 0.62 * smoothstep(0.08, 0.34, nz.get_noise_2d(p.x * 0.5, 700.0)))
			p.y += kenar * (0.3 * obek + 0.1 * ufak + sirt * 0.2 * nz.get_noise_2d(p.x * 3.2, 400.0))
			p.x += kenar * 0.12 * ufak
			p.z += kenar * 0.16 * nz.get_noise_2d(p.x * 3.0, p.z * 3.0 + 200.0)
			var ton := 1.0 + kenar * clampf(0.55 * ufak + 0.5 * obek, -0.34, 0.22)
			st.set_color(Color(r.r * ton, r.g * ton, r.b * ton, r.a))
			st.add_vertex(p)
			izgara.append(p)
	for i in nx * 3:
		for j in SET_SIRA - 1:
			var p := i * SET_SIRA + j
			for q: int in [p, p + SET_SIRA, p + 1, p + 1, p + SET_SIRA, p + SET_SIRA + 1]:
				st.add_index(q)
	st.generate_normals()
	var ag := st.commit()
	ag.set_meta("izgara", izgara)
	return ag


## Toprak setin yakın yüzü (oyuncunun yürüdüğü kesim): gömülü taş, kopuk kök, kürek izi, kuru ot, ezik sepet. Yerler doğrudan
## setin kendi ağından alınır (düğümlerinin arası), hiçbir şey havada kalmaz. l: tür → liste; _set_kur tek seferde çizer
func _set_ayrinti(sm: MeshInstance3D, l: Dictionary) -> void:
	var v: PackedVector3Array = sm.mesh.get_meta("izgara")
	var w := SET_SIRA
	var nx := (v.size() / w - 1) / 3
	var rn := RandomNumberGenerator.new()
	rn.seed = 911 + int(sm.position.x)
	# u, q kaba örgünün sırasıyla (0…nx, 0…10); ince ağın üçgeni üstünde tam nokta (düzgün ortalama yüzün 5 cm altında kalıyordu)
	var nokta := func(uu: float, qq: float) -> Vector3:
		var u := uu * 3.0
		var q := qq * 3.0
		var i := clampi(int(u), 0, nx * 3 - 1)
		var j := clampi(int(q), 0, w - 2)
		var fu := u - i
		var fq := q - j
		var b10 := v[(i + 1) * w + j]
		var b01 := v[i * w + j + 1]
		if fu + fq <= 1.0:
			var a := v[i * w + j]
			return sm.position + a + (b10 - a) * fu + (b01 - a) * fq
		var b11 := v[(i + 1) * w + j + 1]
		return sm.position + b11 + (b01 - b11) * (1.0 - fu) + (b10 - b11) * (1.0 - fq)
	for n in nx * 9:
		var u := rn.randf() * nx
		var q := rn.randf_range(1.0, 9.6)
		var p: Vector3 = nokta.call(u, q)
		if p.x < -62.0 or p.x > 38.0:
			continue
		var sag: Vector3 = nokta.call(minf(u + 0.2, nx), q) - nokta.call(maxf(u - 0.2, 0.0), q)
		var asagi: Vector3 = nokta.call(u, minf(q + 0.2, 10.0)) - nokta.call(u, maxf(q - 0.2, 0.0))
		var nr := asagi.cross(sag).normalized()
		if nr.y < 0.0:
			nr = -nr
		var mu := maxf(sag.length() / 0.4, 0.2)      # u birimi kaç metre
		sag = sag.normalized()
		var dik := nr.cross(sag).normalized()      # yüzey boyunca, yokuş yönünde
		if dik.y < 0.0:
			dik = -dik
		match n % 9:
			0, 1, 2, 3:
				l["tas"].append([p, 0.05 + 0.26 * pow(rn.randf(), 2.6)])
			4, 5:
				if nr.y < 0.93:      # yüzde: küreğin yan yana kestiği düz dilimler, üstlerinde gölgeli ağız
					var en := rn.randf_range(0.1, 0.13)
					for s in rn.randi_range(2, 4):
						var pp: Vector3 = nokta.call(clampf(u + s * en * 2.2 / mu, 0.0, nx), clampf(q + rn.randf_range(-0.05, 0.05), 0.0, 10.0))
						l["iz"].append([pp + nr * 0.035, sag, dik, nr, en, rn.randf_range(0.24, 0.4), rn.randf()])
			6:
				if nr.y < 0.93 and p.y > 0.4:      # kopuk kök saçakları: bir dipten birkaç kıl
					var o := p - nr * 0.05
					for s in rn.randi_range(2, 4):
						var ucu := p + nr * rn.randf_range(0.05, 0.16) - dik * rn.randf_range(0.04, 0.2) + sag * rn.randf_range(-0.2, 0.2)
						var son := ucu - Vector3(0, rn.randf_range(0.1, 0.36), 0) + sag * rn.randf_range(-0.14, 0.14)
						l["kok"].append([o, ucu, rn.randf_range(0.006, 0.016), 0.0, Color("4e3c2a")])
						l["kok"].append([ucu, son, rn.randf_range(0.003, 0.007), 0.0, Color("5a4632")])
			7, 8:
				if nr.y > 0.8 or rn.randf() < 0.3:
					for t in rn.randi_range(1, 3):
						var s := rn.randf_range(0.2, 0.52)
						var pp: Vector3 = nokta.call(clampf(u + rn.randf_range(-0.25, 0.25), 0.0, nx), clampf(q + rn.randf_range(-0.25, 0.25), 0.0, 9.9))
						l["ot"].append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3(s * 1.1, s, s * 1.1)), pp - Vector3(0, 0.02, 0)))
						l["ot_r"].append(Color("7c7a48").lerp(Color("b09c62"), rn.randf()))
	for n in nx * 90:      # kesek ve çakıl: yüz pürüzsüz bir perde gibi durmasın; irileri dibe yuvarlanmış
		var p: Vector3 = nokta.call(rn.randf() * nx, rn.randf_range(1.2, 9.8))
		if p.x > -40.0 and p.x < 20.0:
			l["kesek"].append([p, 0.03 + (0.1 + 0.08 * (1.0 - smoothstep(0.2, 0.9, p.y))) * pow(rn.randf(), 2.2)])
	# Yüzü tutan çit örgüsü: kazıklara dayalı panolar, eteğe basar, yokuşa yatar. Oyuncunun gezdiği arka yüzde sık, sura bakan
	# yüzde seyrek; kimi kaymış. Aralarda toprağa yarı gömülü torbalar, sırtta torba ve sepet kümeleri (siluet kırılır)
	var arka_ilk := float((nokta.call(nx * 0.5, 1.0) as Vector3).z) > RAMPART_Z
	for yuz in 2:
		var arka := (yuz == 0) == arka_ilk
		var u := rn.randf_range(0.3, 1.5)
		while u < nx - 0.3:
			var alt := INF
			var qa := 0.0
			var qu := 0.0
			for k in 26:      # yüzün dik kesimi: y 0,42 ile 1,4 arası (eteğe konunca yere serili hasır gibi yatıyordu)
				var q := k * 0.2 if yuz == 0 else 10.0 - k * 0.2
				var py: float = (nokta.call(u, q) as Vector3).y
				if alt == INF and py > 0.42:
					alt = py
					qa = q
				if py < 1.4:
					qu = q
				elif alt < INF:
					break
			var a: Vector3 = nokta.call(u, qa)
			var b: Vector3 = nokta.call(u, qu)
			var kucuk := rn.randf() < 0.4
			var en := 1.7 if kucuk else 2.3
			var du := 0.45
			var sg := (nokta.call(minf(u + du, nx), qa) as Vector3) - (nokta.call(maxf(u - du, 0.0), qa) as Vector3)
			var metre := maxf(sg.length() / (2.0 * du), 0.2)      # u birimi kaç metre
			if a.x > -60.0 and a.x < 36.0 and b.y - a.y > 0.45 and rn.randf() < (0.86 if arka else 0.4):
				sg.y *= 0.5
				sg = sg.normalized()
				var dk := (b - a).normalized()
				var dis := sg.cross(dk).normalized()
				if dis.y < 0.0:
					dis = -dis
				dk = dis.cross(sg).normalized()
				if dk.y < 0.0:
					dk = -dk
				var kay := rn.randf_range(-0.06, 0.06) if rn.randf() < 0.75 else rn.randf_range(-0.3, 0.3)
				var bs := Basis(sg.rotated(dis, kay), dk.rotated(dis, kay), sg.cross(dk).normalized())
				l["cit"].append([Transform3D(bs, a + dis * 0.09 - dk * 0.12), kucuk])
				for e: float in [-0.46, 0.02, 0.45]:
					if rn.randf() < 0.85:
						var o := a + bs.x * en * e + dis * 0.14
						l["kok"].append([o - bs.y * 0.3, o + bs.y * rn.randf_range(1.25, 2.0) + dis * rn.randf_range(-0.05, 0.12), rn.randf_range(0.034, 0.05), 0.2, Color("6b543a").lerp(Color("57493a"), rn.randf())])
			elif a.x > -60.0 and a.x < 36.0 and rn.randf() < 0.6:
				for k in rn.randi_range(1, 3):
					var p: Vector3 = nokta.call(clampf(u + rn.randf_range(-0.8, 0.8) / metre, 0.0, nx), lerpf(qa, qu, rn.randf()))
					var e: Vector3 = nokta.call(clampf(u + 0.2, 0.0, nx), qa)
					var egik := Basis(sg.normalized(), clampf((b - a).normalized().y, 0.0, 1.0) * 0.8 * (1.0 if b.z < a.z else -1.0) * signf(sg.x))
					l["torba"].append(Transform3D(egik * Basis(Vector3.UP, rn.randf_range(-0.6, 0.6) + (PI if e.x < a.x else 0.0)), p - Vector3(0, 0.05, 0)))      # eteğe kaymış, yarı gömülü
			u += (en + (rn.randf_range(0.05, 0.5) if rn.randf() < 0.65 else rn.randf_range(0.8, 1.9))) / metre
	for n in maxi(1, int(nx / 7.0)):      # sırtta: iki kat torba, yanında toprak dolu sepet
		var u := (n + rn.randf_range(0.15, 0.85)) * nx / maxf(1.0, int(nx / 7.0))
		var tepe := Vector3.ZERO
		var qt := 5.0
		for k in 13:
			var q := 3.5 + k * 0.25
			var c: Vector3 = nokta.call(u, q)
			if c.y > tepe.y:
				tepe = c
				qt = q
		if tepe.x < -60.0 or tepe.x > 36.0:
			continue
		var adet := rn.randi_range(3, 5)
		var mt := maxf(0.3, absf((nokta.call(minf(u + 0.5, nx), qt) as Vector3).x - (nokta.call(maxf(u - 0.5, 0.0), qt) as Vector3).x))      # u birimi kaç metre
		var sirt := func(x: float) -> Vector3:      # o x'te sırtın en yüksek noktası
			var e := Vector3(x, -INF, 0)
			for k in 13:
				var c: Vector3 = nokta.call(clampf(u + (x - tepe.x) / mt, 0.0, nx), 3.5 + k * 0.25)
				if c.y > e.y:
					e = c
			return e
		var sirt_y := func(x: float) -> float: return (sirt.call(x) as Vector3).y
		# Örülmüş torba duvarı: alt sıra sırtın eğimine yatar, üsttekiler iki torbanın arasına oturur, ucunda biri yığına yaslı
		var alt_sira: Array = []
		for k in adet:
			var yer: Vector3 = sirt.call(tepe.x + (k - (adet - 1) * 0.5) * 0.6)
			var eg := atan2(float(sirt_y.call(yer.x + 0.26)) - float(sirt_y.call(yer.x - 0.26)), 0.52)
			alt_sira.append([yer - Vector3(0, 0.055, 0), clampf(eg, -0.5, 0.5)])
		var kat := 0
		while kat < 3 and alt_sira.size() > 0:
			var ust_sira: Array = []
			for k in alt_sira.size():
				var y0: Vector3 = alt_sira[k][0]
				l["torba"].append(Transform3D(Basis(Vector3.BACK, float(alt_sira[k][1])) * Basis(Vector3.UP, rn.randf_range(-0.16, 0.16) + (PI if rn.randf() < 0.5 else 0.0)) * Basis(Vector3.RIGHT, rn.randf_range(-0.08, 0.08)), y0))
				if k > 0:
					var o0: Vector3 = alt_sira[k - 1][0]
					ust_sira.append([(o0 + y0) * 0.5 + Vector3(rn.randf_range(-0.05, 0.05), 0.165, rn.randf_range(-0.05, 0.05)), clampf(atan2(y0.y - o0.y, y0.x - o0.x), -0.5, 0.5)])
			while ust_sira.size() > 0 and rn.randf() < 0.3 + 0.3 * kat:      # üst sıralar yer yer eksik (yalnız uçtan)
				ust_sira.pop_back()
			if kat == 0:
				var s1: Vector3 = alt_sira.back()[0]
				var d1: Vector3 = sirt.call(s1.x + 0.56)
				if absf(d1.y - s1.y) < 0.3:
					l["torba"].append(Transform3D(Basis(Vector3.BACK, 2.15) * Basis(Vector3.RIGHT, rn.randf_range(-0.2, 0.2)), Vector3(s1.x + 0.47, d1.y + 0.19, s1.z + 0.03)))
			alt_sira = ust_sira
			kat += 1
		for k in rn.randi_range(1, 2):
			var g := tepe + Vector3((adet * 0.5 + 0.35 + k * 0.72) * (1.0 if n % 2 else -1.0), 0, 0)
			g.y = minf(sirt_y.call(g.x), minf(sirt_y.call(g.x - 0.3), sirt_y.call(g.x + 0.3)))      # dibi hiçbir yanda açıkta kalmaz
			if absf(g.y - tepe.y) < 0.45:
				l["sepet"].append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.12, 0.12), rn.randf() * TAU, rn.randf_range(-0.12, 0.12))) * Basis.from_scale(Vector3(0.31, 0.78, 0.31)), g + Vector3(0, 0.1, 0)))
				l["tas"].append([g + Vector3(0.04, 0.44, 0.02), 0.27])
				l["tas"].append([g + Vector3(-0.1, 0.43, -0.08), 0.21])
	for n in maxi(1, nx / 9):
		var p: Vector3 = nokta.call(rn.randf() * nx, [2.4, 9.0, 3.2][n % 3])
		if p.x > -62.0 and p.x < 38.0:
			l["sepet"].append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(0.9, 1.5), rn.randf() * TAU, 0)) * Basis.from_scale(Vector3(0.3, 0.4, rn.randf_range(0.14, 0.2))), p + Vector3(0, 0.05, 0)))


func _set_kur(l: Dictionary) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	# Toprağın kendi taşı: toza bulanmış (sur molozunun açık taşları güneşte beyaz kâğıt gibi parlıyordu). Üç ağ; ufak kesek
	# ayrı düğümde, 26 m'den uzakta çizilmez
	var MOL := preload("res://scripts/level/moloz.gd")
	for ad: String in ["tas", "kesek"]:
		var xs: Array = [[], [], []]
		var rs: Array = [[], [], []]
		for d: Array in l[ad]:
			var i := rn.randi() % 3
			var b: float = d[1]
			xs[i].append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.6, 0.6), rn.randf() * TAU, rn.randf_range(-0.6, 0.6))) * Basis.from_scale(Vector3(b * rn.randf_range(1.0, 1.4), b * rn.randf_range(0.6, 0.9), b)), d[0]))
			rs[i].append(Color("6e5f4b").lerp(Color("85765f") if ad == "tas" else Color("594835"), rn.randf()).darkened(rn.randf() * 0.2))
		for i in 3:
			if (xs[i] as Array).is_empty():
				continue
			var mm := Scenery.scatter(self, MOL.kiriklar()[i], xs[i], rs[i], MOL.kirik_mat())
			mm.set_meta("no_walk", true)
			if ad == "kesek":
				mm.visibility_range_end = 70.0
	if not (l["kok"] as Array).is_empty():
		Mutfak.direkler(self, l["kok"], Color("4e3c2a"), 12).set_meta("no_walk", true)
	if not (l["ot"] as Array).is_empty():
		Scenery.scatter(self, Nature.tuft(), l["ot"], l["ot_r"], Nature.grass_material()).set_meta("no_walk", true)
	if not (l["sepet"] as Array).is_empty():
		Mutfak.sepetler(self, l["sepet"])
	var SP := preload("res://scripts/level/siper.gd")
	for kucuk: bool in [false, true]:
		var xs: Array = []
		for d: Array in l["cit"]:
			if bool(d[1]) == kucuk:
				xs.append(d[0])
		if not xs.is_empty():
			var o: MeshInstance3D = SP.cit(self, Vector3.ZERO, 1.7 if kucuk else 2.3, 1.0 if kucuk else 1.2, 9 if kucuk else 5, false)
			var mm := Scenery.scatter(self, o.mesh, xs, [], o.material_override)
			mm.name = "Set_Cit"
			mm.set_meta("no_walk", true)
			mm.visibility_range_end = 80.0
			o.free()
	preload("res://scripts/level/savas_alani.gd").torbalar(self, l["torba"])      # barut torbası modeli insan boyunda kabak gibi duruyordu
	if (l["iz"] as Array).is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for d: Array in l["iz"]:
		var p: Vector3 = d[0]
		var sg: Vector3 = d[1]
		var dk: Vector3 = d[2]
		var nr: Vector3 = d[3]
		var en: float = d[4]
		var uz: float = d[5]
		# derin ağız (koyu), küreğin parlattığı düz yüz, altta kopan kesek kenarı (açık)
		for s: Array in [[0.0, 0.92, Color(0.13, 0.095, 0.07, 0.0)], [0.03, 1.0, Color(0.13, 0.095, 0.07, 0.95)], [0.07, 1.0, Color(0.2, 0.15, 0.11, 0.6)], [uz * 0.7, 0.92, Color(0.24, 0.185, 0.135, 0.28)], [uz, 0.7, Color(0.36, 0.285, 0.21, 0.0)]]:
			for yn: float in [-1.0, 0.0, 1.0]:
				var c: Color = s[2]
				c.a *= 1.0 if yn == 0.0 else 0.75
				st.set_color(c)
				st.set_normal((nr + dk * 0.35).normalized())
				st.add_vertex(p - dk * (float(s[0]) + 0.025 * absf(yn)) + sg * yn * en * float(s[1]))
		for a in 4:
			for b in 2:
				var q := k + a * 3 + b
				for t: int in [q, q + 3, q + 1, q + 1, q + 3, q + 4]:
					st.add_index(t)
		k += 15
	var mi := MeshInstance3D.new()
	mi.name = "KurekIzi"
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	add_child(mi)


func _batteries() -> void:
	var xs := [-600.0, -520.0, -440.0, -365.0, -295.0, -225.0, -160.0, -100.0, 115.0, 175.0, 240.0, 305.0, 375.0, 450.0, 530.0, 610.0]
	if near_works:
		xs.append_array([-36.0, 58.0])
	var d := Dressing.new(76)
	d.chunk = 160.0
	var gunners: Array = []
	for bx: float in xs:
		var p := Vector3(bx, 0, BATTERY_Z + rng.randf_range(-3.0, 3.0))
		if not _free(p.x, p.z, 7.0):
			continue
		var tgt := Vector3(bx * 0.93, 0, 15.0)
		var yaw := atan2(p.x - tgt.x, p.z - tgt.z)       # yerel -z sura bakar
		var bs := Basis(Vector3.UP, yaw)
		d.at(p, yaw)
		var big := rng.randf() < 0.35
		var r := 0.75 if big else 0.55
		var ln := 5.6 if big else 4.4
		# Toprak döşeme, kızak, tunç namlu, ağız halkası, kuyruk topuzu, kama takozu
		if Scenery.HALK0:
			d.box(Vector3(8.5, 0.05, 11.0), Vector3(0, 0.0, 0.5), Color("54462f"))
		else:      # topun altına serilmiş kalas döşeme (düz kahverengi levhaydı)
			for k in 11:
				var kk := fposmod(k * 0.37 + bx * 0.013, 1.0)
				d.kalas(Vector3(3.5 + kk * 0.5, 0.08, 0.56), Vector3((kk - 0.5) * 0.2, 0.03, -ln * 0.5 - 0.6 + k * 0.62), WOOD.darkened(0.05 + 0.3 * kk), Vector3(0, (kk - 0.5) * 3.0, 0))
		d._sessiz = EsyaModel.acik() and EsyaModel.var_mi("esya_bombard_kizak") and not Scenery.HALK0
		d.box(Vector3(2.4, 0.5, ln + 1.4), Vector3(0, 0.25, 0.2), WOOD.darkened(0.25))
		for k in 3:
			d.box(Vector3(2.9, 0.3, 0.4), Vector3(0, 0.12, -ln * 0.4 + k * ln * 0.4), WOOD.darkened(0.4))
		d._sessiz = false
		# ASCI 44: düz sarı boru yerine ordugâhtaki tunç namlu ve tekerlekli kızak modeli (ağzı yerel -z)
		var tunc := d.esya_c("esya_bombard_namlu", Vector3(0, 0.6 - r * 0.2, -0.3), Vector3(r * 2.4, r * 2.4, ln + 0.6), Basis(Vector3.UP, PI), {"duz": true})
		if tunc:
			d.esya_c("esya_bombard_kizak", Vector3(0, 0.02, 0.2), Vector3(ln + 1.4, 1.35, r * 3.6), Basis(Vector3.UP, -PI * 0.5), {"duz": true})
		d._sessiz = tunc
		d.cyl(r, ln, Vector3(0, 0.6 + r, -0.3), Color("8c5e26"), Vector3(90, 0, 0), 12)
		d.cyl(r * 1.18, 0.4, Vector3(0, 0.6 + r, -0.3 - ln * 0.5), Color("7a5020"), Vector3(90, 0, 0), 12)
		d.cyl(r * 0.8, 0.08, Vector3(0, 0.6 + r, -0.3 - ln * 0.5 - 0.21), Color("15120f"), Vector3(90, 0, 0), 12)
		d.ball(r * 0.6, Vector3(0, 0.6 + r, -0.3 + ln * 0.5 + 0.2), Color("7a5020"))
		d.box(Vector3(1.0, 0.4, 0.9), Vector3(0, 0.7, ln * 0.35), WOOD)
		d._sessiz = false
		# Sepet siper (mazgal açık) ve kaldırılmış ahşap perde
		for k in 6:
			var gx: float = [-4.3, -3.0, -1.7, 1.7, 3.0, 4.3][k]
			_gabion(d, Vector3(gx, 0, -ln * 0.5 - 1.6))
		for sx: float in [-1.2, 1.2]:
			d.cyl(0.1, 3.4, Vector3(sx, 1.7, -ln * 0.5 - 0.8), WOOD.darkened(0.3), Vector3.ZERO, 6)
		if Scenery.HALK0:
			d.box(Vector3(3.0, 2.2, 0.16), Vector3(0, 3.4, -ln * 0.5 - 0.3), WOOD.darkened(0.15), Vector3(-62, 0, 0))
		else:
			# Perde: direklerin üstündeki kirişe menteşeli, öne kaldırılmış yedi kalas; payandalar direkten perdeye
			var kz := -ln * 0.5 - 0.8
			d.kalas(Vector3(3.3, 0.16, 0.16), Vector3(0, 2.62, kz), WOOD.darkened(0.25))
			var yk := Vector3(0, cos(deg_to_rad(62.0)), -sin(deg_to_rad(62.0)))
			for k in 7:
				var kk := fposmod(k * 0.41 + bx * 0.017, 1.0)
				d.kalas(Vector3(0.41, 2.1 + kk * 0.16, 0.06), Vector3(-1.26 + k * 0.42, 2.68, kz) + yk * 1.08, WOOD.darkened(0.02 + 0.28 * kk), Vector3(-62, 0, 0))
			for b: float in [0.35, 1.75]:
				d.kalas(Vector3(2.94, 0.13, 0.05), Vector3(0, 2.62, kz) + yk * b, WOOD.darkened(0.35), Vector3(-62, 0, 0))
			for sx: float in [-1.2, 1.2]:
				var u0 := Vector3(sx, 1.35, kz - 0.02)
				var u1 := Vector3(sx, 2.6, kz) + yk * 1.4
				d.kalas(Vector3(0.09, 0.09, u0.distance_to(u1)), (u0 + u1) * 0.5, WOOD.darkened(0.3), Vector3(rad_to_deg(atan2(u1.y - u0.y, -(u1.z - u0.z))), 0, 0))
		# Gülle piramidi, barut fıçıları ve sundurma, tokmak ve tulumba
		for k in 10:
			var lay := 0 if k < 6 else (1 if k < 9 else 2)
			var idx := k if lay == 0 else (k - 6 if lay == 1 else 0)
			var gp := Vector3(3.0 + (idx % 3) * 0.6 + lay * 0.3, 0.3 + lay * 0.48, 1.4 + (idx / 3) * 0.6 + lay * 0.3)
			if not d.esya_c("esya_gulle", gp - Vector3(0, 0.3, 0), Vector3.ONE * 0.6, Basis(Vector3.UP, k * 1.1)):
				d.ball(0.3, gp, Color("8a8478"))
		for k in 3:
			if not d.esya_c("esya_barut_fici", Vector3(-3.4 + k * 0.72, 0, 2.4), Vector3(0.68, 0.84, 0.68), Basis(Vector3.UP, k * 2.0)):
				d.cyl(0.33, 0.8, Vector3(-3.4 + k * 0.72, 0.4, 2.4), Color("2e2a26"), Vector3.ZERO, 8)
		if Scenery.HALK0:
			d.box(Vector3(3.2, 0.1, 1.8), Vector3(-2.7, 1.5, 2.4), Color("c8b894"), Vector3(12, 0, 0))
		else:      # barutun sundurması: altı tahta, dört direk
			for k in 6:
				d.kalas(Vector3(3.3, 0.05, 0.33), Vector3(-2.7, 1.56 - (k - 2.5) * 0.065, 2.4 + (k - 2.5) * 0.31), WOOD.darkened(0.05 + 0.07 * ((k * 3) % 5)), Vector3(12, 0, 0))
			for sx: float in [-4.2, -1.2]:
				d.cyl(0.05, 1.38, Vector3(sx, 0.69, 3.1), WOOD.darkened(0.3), Vector3.ZERO, 5)
		for sx: float in [-4.2, -1.2]:
			d.cyl(0.05, 1.5, Vector3(sx, 0.75, 1.6), WOOD.darkened(0.3), Vector3.ZERO, 5)
		d.cyl(0.04, 3.2, Vector3(1.8, 0.1, 3.2), WOOD, Vector3(0, 0, 88), 5)
		d.cyl(0.14, 0.3, Vector3(3.4, 0.1, 3.2), WOOD.darkened(0.2), Vector3(0, 0, 90), 8)
		# Topçular
		for k in 5:
			var lp: Vector3 = [Vector3(-1.9, 0, 0.6), Vector3(1.9, 0, 1.2), Vector3(-2.6, 0, 3.4), Vector3(2.6, 0, 3.8), Vector3(0.4, 0, 4.6)][k]
			gunners.append([Transform3D(Basis(Vector3.UP, yaw + PI + rng.randf_range(-0.8, 0.8)), p + bs * lp), COATS[[0, 5, 4, 3, 0][k]]])
		_guns.append({"muzzle": p + bs * Vector3(0, 0.6 + r, -0.3 - ln * 0.5 - 0.4), "dir": bs * Vector3(0, 0, -1),
			"t": rng.randf_range(4.0, 70.0), "big": big})
		Scenery.smoke_column(_smoke_root, p + bs * Vector3(0, 0.5, -ln * 0.5 - 2.0), true)
	d.build(self)
	if Scenery.HALK0:
		_soldiers(gunners)
		return
	# ASCI 44: top başındaki beş kişi bir iştedir: biri eliyle gözünü siper edip surlara bakar, biri çömelmiş, biri oturur,
	# ikisi birbirine dönük konuşur
	var top: Array = []
	for i in gunners.size():
		var t: Transform3D = gunners[i][0]
		var k := i % 5
		if k >= 3:
			var es: Vector3 = (gunners[i + (1 if k == 3 else -1)][0] as Transform3D).origin
			t.basis = Basis(Vector3.UP, atan2(es.x - t.origin.x, es.z - t.origin.z))
		var sp: Dictionary = ([Scenery._H_AZAP, Scenery._H_ISCI, Scenery._H_KIRMIZI, Scenery._H_MAVI, Scenery._H_AZAP][k] as Dictionary).duplicate()
		sp["pose"] = ["goge_siper", "crouch", "sit_ground", "sohbet_el", "sohbet_dinle"][k]
		top.append([t, sp])
	Crowd.place(self, top, true, true)


## Büyük topun (LandWalls.CANNON) mazgalı: ahşap perdenin iki yanında sepet siper sırası, yanlarda sepet duvarlar.
func _great_gun_works() -> void:
	var c := LandWalls.CANNON
	var d := Dressing.new(77)
	d.chunk = 160.0
	for gx: float in [-3.0, -1.7, -0.4, 0.9, 2.2, 3.5, 14.5, 15.8, 17.1, 18.4, 19.7, 21.0]:
		_gabion(d, Vector3(gx, 0, c.z - 7.4), 0.66, 1.7)
	for sx: float in [-4.0, 22.0]:
		var z := c.z - 6.6
		while z < (GUN_GATE_Z if gun_gate else c.z + 10.0):
			_gabion(d, Vector3(sx, 0, z), 0.62, 1.5)
			z += 1.3
		if gun_gate:
			# Sepet sırasının ucunda kalın direk
			Mutfak.direkler(self, [[Vector3(sx, -0.2, GUN_GATE_Z - 0.1), Vector3(sx + 0.03, 2.05, GUN_GATE_Z - 0.12), 0.14]], Color("6b543a"), 61 + int(sx)).set_meta("no_walk", true)
	d.build(self)


## Sepet siper (gabion): örgü sepet, üç çember, üstü toprak tümseği.
func _gabion(d: Dressing, p: Vector3, r := 0.64, h := 1.6) -> void:
	gabion(d, p, r, h, rng.randf_range(0.0, 0.15))


static func gabion(d: Dressing, p: Vector3, r := 0.64, h := 1.6, shade := 0.0) -> void:
	if d.sepet(p, r, h, shade):
		return
	var c := WICKER.darkened(shade)
	d.cyl(r, h, p + Vector3(0, h * 0.5, 0), c, Vector3.ZERO, 10)
	for k in 3:
		d.cyl(r * 1.04, 0.07, p + Vector3(0, h * (0.2 + k * 0.3), 0), c.darkened(0.35), Vector3.ZERO, 10)
	d.ball(r * 0.95, p + Vector3(0, h, 0), EARTH, Vector3(1, 0.32, 1), 8)


## Kuşatma kulesinin ıslak deri kaplaması: tek düz levha değil, üst üste binen, tonları farklı deri parçaları,
## aralarında dikiş çizgileri, üstte ve altta çıta. pos: panelin merkezi; side: yan yüz (x'e bakar).
static func hide_panel(parent: Node3D, pos: Vector3, w: float, h: float, side := false, seed := 3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	if side:
		n.rotation.y = PI * 0.5
	parent.add_child(n)
	if not OS.has_environment("DERI0"):      # ASCI 44: kare yamalar yerine post biçimli ham deriler (level/siper.gd)
		load("res://scripts/level/siper.gd").deri(n, w, h, seed)
		return n
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var tones := [Color("6a4a30"), Color("7a5838"), Color("5e4028"), Color("84603e"), Color("563a24")]
	var cols := maxi(1, int(ceil(w / 1.15)))
	var rows := maxi(1, int(ceil(h / 0.95)))
	var d := Dressing.new(seed)
	for r in rows:
		for c in cols:
			var x := -w * 0.5 + (c + 0.5) * w / cols + rng.randf_range(-0.06, 0.06)
			var y := -h * 0.5 + (r + 0.5) * h / rows
			var t: Color = tones[rng.randi() % tones.size()]
			d.box(Vector3(w / cols + 0.14, h / rows + 0.12, 0.06), Vector3(x, y, -0.02 * ((r + c) % 2)), t, Vector3(0, 0, rng.randf_range(-4.0, 4.0)))
			d.box(Vector3(w / cols * 0.8, 0.025, 0.03), Vector3(x, y + h / rows * 0.5, -0.06), t.darkened(0.45))   # dikiş
	for y: float in [-h * 0.5 + 0.08, h * 0.5 - 0.08]:
		d.box(Vector3(w + 0.1, 0.14, 0.1), Vector3(0, y, -0.07), Color("4a3220"))
	d.build(n)
	return n


## a'dan b'ye sepet siper sırası (bölümlerin kendi alanlarını çevirmek için; görünmez duvarın görünen yüzü).
static func gabion_line(parent: Node3D, a: Vector3, b: Vector3, step := 1.3, seed := 9) -> void:
	var d := Dressing.new(seed)
	d.chunk = 60.0
	var n := maxi(1, int(a.distance_to(b) / step))
	for i in n + 1:
		gabion(d, a.lerp(b, float(i) / n), 0.62, 1.5, d.rng.randf_range(0.0, 0.15))
	d.build(parent)


# ---------------------------------------------------------------- ordu

## [Transform3D, kaftan rengi] listesi → gerçek asker modelinin kopyaları (Crowd; 150 m ötesi siluet).
func _soldiers(list: Array, parent: Node3D = null, solid := true, duzen := "") -> Array:
	var items: Array = []
	var i := 0
	for it in list:
		items.append([it[0], {"side": "O", "coat": it[1], "hat": "bork" if i % 3 != 2 else "turban", "arm": ["spear", "", "spear", "bow"][i % 4]}])
		i += 1
	return Crowd.place(parent if parent else self, items, true, solid, null, duzen)


func _troops() -> void:
	# Setin ardında nöbetçiler (sura bakar)
	var sentries: Array = []
	var x := -EXT + 20.0
	while x < EXT - 20.0:
		if not _gap(x):
			var z := RAMPART_Z + 2.6 + rng.randf_range(-0.3, 0.3)
			sentries.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.2, 0.2)), Vector3(x, 0, z)), COATS[rng.randi() % COATS.size()]])
		x += rng.randf_range(9.0, 16.0)
	_soldiers(sentries, null, true, "saf")
	# Gündüz: sancaklı bölükler (8x5), setle ordugâh arasında
	var day := Node3D.new()
	add_child(day)
	_day.append(day)
	var blocks: Array = []
	var bd := Dressing.new(78)
	bd.chunk = 160.0
	for i in (24 if lite else 90):
		var p := Vector3(rng.randf_range(maxf(-EXT, wall_x_min) + 20.0, EXT - 20.0), 0, rng.randf_range(125.0, 160.0))
		if p.x > -50.0 and p.x < 75.0:
			continue
		if assault and absf(p.x) < 95.0:
			continue
		if not _free(p.x, p.z, 10.0) or _near_gap(p.x, 14.0):
			continue
		var clash := false
		for q: Vector3 in blocks:
			if q.distance_to(p) < 20.0:
				clash = true
		if clash:
			continue
		blocks.append(p)
	var men: Array = []
	for b: Vector3 in blocks:
		var kuyuda := _kuyu_yeri(b, 8.5)      # sayı çekilişi aynı kalsın diye sırası atlanmaz, yalnız dizilmez
		if not kuyuda:
			_ova_dolu.append([b, 8.5])
		var coat: Color = COATS[rng.randi() % COATS.size()]
		var face := PI + rng.randf_range(-0.12, 0.12)
		var bb := Basis(Vector3.UP, face)
		for i in 8:
			for j in 5:
				var lp := _saf(i, j, 8, 5, b.x)
				var q := b + bb * lp
				q.y = surf(q.x, q.z)
				var er := [Transform3D(Basis(Vector3.UP, face + rng.randf_range(-0.38, 0.38)), q), coat]
				if not kuyuda:
					men.append(er)
		if kuyuda:
			rng.randi()
			continue
		var fp := b + bb * Vector3(0, 0, 4.6)
		fp.y = surf(fp.x, fp.z)
		bd.sancak(fp, 5.5, 2.1, 1.4, [Color("b3262d"), Color("2e6a3a"), Color("f0ece0")][rng.randi() % 3])
	_soldiers(men, day, false, "saf" if assault else "")
	bd.build(day)
	# Ateş başı halkaları (gece ateş yanar, gündüz kül ve kazan); halka askerleri her zaman
	var fires := Dressing.new(79)
	fires.chunk = 160.0
	var ash := Dressing.new(80)
	ash.chunk = 160.0
	var ring: Array = []
	var fire_xf: Array = []
	for i in 180:
		var p := Vector3(rng.randf_range(maxf(-EXT, wall_x_min) + 10.0, EXT - 10.0), 0, rng.randf_range(121.5, 170.0))
		if p.x > -50.0 and p.x < 75.0:
			continue
		if assault and absf(p.x) < 90.0 and p.z < 140.0:
			continue
		if not _free(p.x, p.z, 6.0) or _near_gap(p.x, 8.0):
			continue
		var busy := false
		for b: Vector3 in blocks:
			if absf(p.x - b.x) < 10.0 and absf(p.z - b.z) < 7.0:
				busy = true
		if busy:
			continue
		if _kuyu_yeri(p, 2.4):      # çekiliş aynı kalır: öteki ateşler yerinden oynamaz
			for k in rng.randi_range(4, 7):
				rng.randf()
				rng.randf()
				rng.randi()
			continue
		p.y = surf(p.x, p.z)
		fire_xf.append(p)
		_ova_dolu.append([p, 2.4])
		fires.glow(Vector3(0.7, 0.9, 0.7), p + Vector3(0, 0.45, 0), Color("ffa030"))
		fires.glow(Vector3(0.4, 1.3, 0.4), p + Vector3(0, 0.7, 0), Color("ffd070"))
		ash.cyl(0.6, 0.12, p + Vector3(0, 0.06, 0), Color("3a3430"), Vector3.ZERO, 8)
		for k in 6:
			var a := TAU * k / 6.0
			ash.box(Vector3(0.7, 0.14, 0.16), p + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Color("4a3020"), Vector3(0, -rad_to_deg(a), 0))
		var n := rng.randi_range(4, 7)
		for k in n:
			var a := TAU * k / n + rng.randf_range(-0.2, 0.2)
			var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 1.9)
			q.y = surf(q.x, q.z)
			ring.append([Transform3D(Basis(Vector3.UP, atan2(p.x - q.x, p.z - q.z)), q), COATS[rng.randi() % COATS.size()]])
	ash.build(self)
	_night.append(fires.build(self))
	# ASCI 44: ateş başındakiler elde mızrak dimdik ayaktaydı
	if Scenery.HALK0:
		_soldiers(ring, null, false)
	else:
		Crowd.place(self, Scenery.ates_halkasi(ring), true, false)


static func _kuyu_yeri(p: Vector3, r: float) -> bool:
	for k: Rect2 in KUYU_YERI:
		if k.grow(r).has_point(Vector2(p.x, p.z)):
			return true
	return false


## Bölükte bir erin yeri: saflar cetvelle çizilmiş gibi değil (haftalardır siperde bekleyen adamlar): dalgalı sıra, oynak
## aralık. İki kişinin arası ~0,7 m'nin altına inmez.
func _saf(i: int, j: int, cols: int, rows: int, faz: float) -> Vector3:
	return Vector3((i - (cols - 1) * 0.5) * 1.6 + rng.randf_range(-0.42, 0.42) + sin(j * 1.9 + faz) * 0.35, 0,
		(j - (rows - 1) * 0.5) * 1.6 + rng.randf_range(-0.42, 0.42) + sin(i * 0.9 + faz) * 0.5)


## Sancaklı bölük (cols x rows, 1.6 m arayla), sura (-Z) bakar; bölümler kendi alanlarının yanını doldurmak için
## koyar (genel dolgu bölüm alanını boş bırakır).
func formation(c: Vector3, coat: Color, cols := 8, rows := 5, flag := Color("b3262d")) -> void:
	preload("res://scripts/level/ova_yolu.gd").ac(self, Rect2(c.x - cols * 0.8 - 1.0, c.z - rows * 0.8 - 1.0, cols * 1.6 + 2.0, rows * 1.6 + 2.0))
	var men: Array = []
	for i in cols:
		for j in rows:
			var q := c + _saf(i, j, cols, rows, c.x)
			q.y = surf(q.x, q.z)
			men.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.38, 0.38)), q), coat])
	_soldiers(men, null, true, "saf" if assault else "")
	var d := Dressing.new(int(absf(c.x) * 7.0 + c.z))
	d.chunk = 160.0
	var fp := c + Vector3(cols * 0.8 + 0.6, 0, -(rows - 1) * 0.8)
	fp.y = surf(fp.x, fp.z)
	d.sancak(fp, 5.5, 2.1, 1.4, flag)
	d.build(self)


## Gidip gelen askerler: setle ordugâh arasında yürür (gülle, fıçı, su taşır). Her kare güncellenir.
func _walkers_build() -> void:
	for ci in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Crowd.ottoman([Color("b3262d"), Color("6a4a3a"), Color("2f5fa8")][ci], "bork", "")
		mm.instance_count = 18
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Crowd.mat_for(mm.mesh)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		for i in mm.instance_count:
			var a := _walk_point()
			var b := _walk_point(a)
			var w := {"mm": mm, "i": i, "a": a, "b": b, "k": rng.randf(), "speed": rng.randf_range(1.1, 1.6), "phase": rng.randf() * TAU}
			_walkers.append(w)
			_parca_olc(w)
			_place_walker(w)
	_yuru_goz_kur()


func _near_gap(x: float, r: float) -> bool:
	for g: float in GAPS:
		if absf(x - g) < r:
			return true
	return false


## Yürüyenler yalnız boş yollarda gider (bölüklerin, ateşlerin, çadırların içinden geçmesinler):
##   · setin ardındaki yol (z = LANE_Z), büyük topun alanını kesmeden x boyunca
##   · siperdeki geçitlerden ordugâha giden yollar (x = geçit), z 100–148
## Yol, bölümün boş bıraktığı alanlardan (keep: talim meydanı, topun döşemesi) geçmez: askerler talim halkasının ve
## merdiven iskelesinin içinden yürüyordu. Uygun yer bulunmazsa asker o parçada durur.
func _walk_point(from := Vector3.INF) -> Vector3:
	for k in 24:
		var p := _walk_aday(from)
		if not _keep_keser(p if from == Vector3.INF else from, p):
			return p
	return from if from != Vector3.INF else Vector3(-210.0, 0, LANE_Z)


func _keep_keser(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, int(a.distance_to(b) / 1.2))
	for r: Rect2 in keep:
		var g := r.grow(0.5)
		for i in n + 1:
			var q := a.lerp(b, float(i) / n)
			if g.has_point(Vector2(q.x, q.z)):
				return true
	return false


func _walk_aday(from := Vector3.INF) -> Vector3:
	for tries in 40:
		if from != Vector3.INF and absf(from.z - LANE_Z) < 0.8 and rng.randf() < 0.7:
			# Aynı yolda devam (topun alanını geçmeden)
			var x: float = from.x + rng.randf_range(-45.0, 45.0)
			if absf(x) > 380.0 or (from.x < 9.0) != (x < 9.0) or (x > -14.0 and x < 32.0):
				continue
			if assault and absf(x) < 92.0:
				continue
			return Vector3(x, 0, LANE_Z + rng.randf_range(-0.6, 0.6))
		if from != Vector3.INF and _near_gap(from.x, 3.0):
			# Geçit yolunda: ileri geri, ya da setin ardındaki yola çık
			if rng.randf() < 0.5:
				return Vector3(from.x + rng.randf_range(-1.5, 1.5), 0, rng.randf_range(100.0, 148.0))
			return Vector3(from.x, 0, LANE_Z)
		var g: float = GAPS[rng.randi() % 6]
		if assault and absf(g) < 92.0:
			continue
		if rng.randf() < 0.5:
			return Vector3(g + rng.randf_range(-1.5, 1.5), 0, rng.randf_range(100.0, 148.0))
		var x2: float = g + rng.randf_range(-60.0, 60.0)
		if x2 > -14.0 and x2 < 32.0:
			continue
		return Vector3(x2, 0, LANE_Z)
	return Vector3(-210.0, 0, LANE_Z)


func _place_walker(w: Dictionary) -> void:
	var p := (w["a"] as Vector3).lerp(w["b"], float(w["k"]))
	p.y = surf(p.x, p.z) + absf(sin(_t * 6.0 + float(w["phase"]))) * 0.06
	(w["mm"] as MultiMesh).set_instance_transform(int(w["i"]), Transform3D(w["bas"], p))


## HIZ: yolun parçasının boyu ve yönü yalnız parça değişince hesaplanır (her karede hesaplanıyordu)
func _parca_olc(w: Dictionary) -> void:
	var dir := (w["b"] as Vector3) - (w["a"] as Vector3)
	w["l"] = maxf(dir.length(), 1.0)
	w["bas"] = Basis(Vector3.UP, atan2(dir.x, dir.z))


func _update_walkers(delta: float) -> void:
	for w: Dictionary in _walkers:
		w["k"] = float(w["k"]) + delta * float(w["speed"]) / float(w["l"])
		if float(w["k"]) >= 1.0:
			w["a"] = w["b"]
			w["b"] = _walk_point(w["a"])
			w["k"] = 0.0
			_parca_olc(w)
	# HIZ: yürüdükleri alan hiçbir görüntüde yokken yol ilerler, yalnız örnek yazımı (ve zemin sorgusu) atlanır
	_yuru_atla = _yuru_goz != null and not _yuru_goz.is_on_screen()
	if not _yuru_atla:
		for w: Dictionary in _walkers:
			_place_walker(w)


## Gidip gelenlerin alanı (_walk_point: x en çok ±410, z 100-148)
const YURU_KUTU := AABB(Vector3(-430.0, -30.0, 90.0), Vector3(860.0, 70.0, 68.0))
var _yuru_goz: VisibleOnScreenNotifier3D
var _yuru_atla := false

func _yuru_goz_kur() -> void:
	if DisplayServer.get_name() == "headless":      # başsız sunucu görünürlük bildirmez
		return
	_yuru_goz = VisibleOnScreenNotifier3D.new()
	_yuru_goz.aabb = YURU_KUTU
	add_child(_yuru_goz)
	RenderingServer.frame_pre_draw.connect(_yuru_kesme)


## Çizimden hemen önce: kamera bu karede alana döndüyse herkes daha ilk karede yerinde
func _yuru_kesme() -> void:
	if not _yuru_atla or not is_inside_tree() or not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var kutu := global_transform * YURU_KUTU
	for p: Plane in cam.get_frustum():
		if p.distance_to(kutu.get_support(-p.normal)) > 0.0:
			return
	_yuru_atla = false
	for w: Dictionary in _walkers:
		_place_walker(w)


# ---------------------------------------------------------------- ordugâh ve otağ

func _camp() -> void:
	var avoid := [Rect2(-EXT - 50.0, -100.0, EXT * 2.0 + 100.0, 252.0), Rect2(-20.0, 430.0, 100.0, 100.0)]
	if assault:
		avoid.append(Rect2(-100.0, 0.0, 200.0, 175.0))
	if lite:
		Scenery.camp(_smoke_root, Vector3(0, 0, 380), 0.0, 280.0, 600, avoid, surf, 14531, true, false)
	else:
		var uzak := {}      # altı ordugâhın siluetleri birlikte: üst üste binen iki katman aynı hücrede tek çizim
		Scenery.camp(_smoke_root, Vector3(0, 0, 380), 0.0, 280.0, 1100, avoid, surf, 14531, true, true, uzak)
		Scenery.camp(_smoke_root, Vector3(-420, 0, 360), 0.0, 230.0, 480, avoid, surf, 14532, true, true, uzak)
		Scenery.camp(_smoke_root, Vector3(420, 0, 360), 0.0, 230.0, 480, avoid, surf, 14533, true, true, uzak)
		# Sıklaştırma: uzak, çarpışmasız ikinci katman (yükleme süresini büyütmez)
		Scenery.camp(_smoke_root, Vector3(0, 0, 420), 60.0, 300.0, 900, avoid, surf, 24531, true, false, uzak)
		Scenery.camp(_smoke_root, Vector3(-430, 0, 380), 30.0, 240.0, 450, avoid, surf, 24532, true, false, uzak)
		Scenery.camp(_smoke_root, Vector3(430, 0, 380), 30.0, 240.0, 450, avoid, surf, 24533, true, false, uzak)
		Crowd.uzak_kur(_smoke_root, uzak)
	if not assault and _gerek("mevzi"):
		_gunners_camp()
	Scenery.trees(self, Vector3(0, 0, 520), 60.0, 370.0, 300, avoid, surf, 14534)
	for sx: float in [-1.0, 1.0]:
		Scenery.trees(self, Vector3(sx * 450.0, 0, 420), 30.0, 240.0, 160, avoid, surf, 14535 + int(sx))
	# Gece: ordugâhta binlerce ateş (uzaktan ışık noktaları)
	var nd := Dressing.new(81)
	nd.chunk = 160.0
	for i in 1000:
		var x := rng.randf_range(-EXT, EXT)
		var z := rng.randf_range(180.0, 720.0)
		nd.glow(Vector3(0.9, 1.0, 0.9), Vector3(x, surf(x, z) + 0.5, z), Color("ffa040"))
	_night.append(nd.build(self))


## Topçuların ordugâhı: büyük topun arkasında çadırlar, barut çadırı, gülle taşıyan öküz arabaları, sandıklar,
## saman, mızrak sehpaları, atlar; ateş başında oturanlar (20o'da oyuncunun arkası).
func _gunners_camp() -> void:
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8"), Color("b8a888")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	var tents := [Vector3(-34, 0, 142), Vector3(-22, 0, 146), Vector3(-9, 0, 149), Vector3(33, 0, 143), Vector3(46, 0, 147), Vector3(60, 0, 141),
		Vector3(-40, 0, 156), Vector3(-26, 0, 160), Vector3(6, 0, 158), Vector3(22, 0, 157), Vector3(40, 0, 161), Vector3(56, 0, 156)]
	for i in tents.size():
		var tp: Vector3 = tents[i]
		_ova_dolu.append([tp, 3.4])
		tp.y = surf(tp.x, tp.z)
		var t := Night.tent(self, tp, rng.randf_range(1.9, 2.8), colors[i % 4], bands[(i * 3) % 4])
		t.rotation.y = rng.randf() * TAU
	# Barut çadırı ve önünde fıçılar. Onaylı modeller (`ordugah_barut_cadiri`: açık yanında fıçılar duran sundurma çadır;
	# `barut_fici`: fıçı ve sandık yığını); ilkeller sessiz (rastgele sayı sırası aynı akar). İlkel hâli dokusuz bej bir
	# üçgen prizma ve gri silindirlerdi: 28o'da Fatih'in arkasında kutu gibi duruyordu (k22). Çarpışma eskisi gibi yok.
	var d := Dressing.new(84)
	d.chunk = 160.0
	d.at(Vector3(12, surf(12.0, 144.0), 144), 0.1)
	d._sessiz = d.gmodel("ordugah_barut_cadiri", Vector3(0, 0, 0.6), 0.0, {"ayak": Vector2(6.0, 9.0), "boy": 4.2, "kat": "kumas"})
	d.prism(Vector3(6.0, 3.2, 9.0), Vector3(0, 1.6, 0), Color("6a5a48"))
	d.box(Vector3(6.1, 0.3, 9.1), Vector3(0, 0.15, 0), Color("4a3a2a"))
	d._sessiz = d.gmodel("barut_fici", Vector3(-1.6, 0, -2.9), 25.0, {"ayak": Vector2(2.0, 2.0), "boy": 1.9, "kat": "ahsap"})
	for k in 9:
		d.cyl(0.36, 0.9, Vector3(-3.8 + (k % 3) * 0.8, 0.45 + (k / 3) * 0.0, -4.0 - (k / 3) * 0.8), Color("2e2a26"), Vector3.ZERO, 8)
	d._sessiz = false
	var spots := [[Vector3(-14, 0, 137), "_c_crates"], [Vector3(-28, 0, 138), "_c_barrels"], [Vector3(28, 0, 137), "_c_hay"],
		[Vector3(40, 0, 136), "_c_spears"], [Vector3(-4, 0, 152), "_c_firewood"], [Vector3(-46, 0, 144), "_c_sacks"],
		[Vector3(52, 0, 152), "_c_crates"], [Vector3(62, 0, 149), "_c_barrel_pile"], [Vector3(-52, 0, 152), "_c_armory"]]
	for sp in spots:
		_ova_dolu.append([sp[0], 2.2])
		d.at(sp[0], rng.randf() * TAU)
		d.call(sp[1])
	# Gülle arabaları (iki tekerlek, üstünde taş gülleler) ve önlerinde öküz
	# G30d (madde 3; DÜZELTME 9-10): gerçek kağnı modeli (`kagni2`, G26b ordugâh kağnısı kalıbı, ok −z'ye: öküzlere) ve gülle
	# yığını modeli; ilkeller sessiz (rng aynı akar), çarpışma yok (şimdi de yoktu). Öküzler ve boyunduruk Dressing'in kökünün
	# çocuğu: 28o sürüsüyle AYNI dokulu pişmiş ağ ve malzeme, gölgeli (ThraceRoad.gulle_arabasi_kos). Model yoksa ilkel yol aynen.
	var arabalar: Array = []
	var gm_ok := GModel.acik() and GModel.var_mi("kagni2") and HayvanModel.var_mi("okuz")
	for k in 3:
		var p := Vector3([-20.0, 24.0, 48.0][k], 0, [140.0, 139.0, 138.0][k])
		d.at(p, rng.randf_range(-0.4, 0.4))
		_ova_dolu.append([p + Vector3(0, 0, -2.5), 5.0])
		var gk := gm_ok and d.gmodel("kagni2", Vector3(0, 0, -0.85), 180.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85, "kabuk": true}))
		if gk:
			arabalar.append(d._frame)
			var gu := d.gmodel("gulle_yigini2", Vector3(0, 0.78, 0.15), 0.0, {"uyum": "boy", "boy": 0.5, "kat": "tas", "kabuk": true}) if GModel.var_mi("gulle_yigini2") \
				else d.gmodel("esya_gulle", Vector3(0, 0.78, 0.15), 0.0, {"uyum": "boy", "boy": 0.5, "kat": "tas", "kabuk": true})
			if not gu:
				push_warning("G30d: gülle modeli yok (model_iste.md)")
		d._sessiz = gk
		d.box(Vector3(1.8, 0.2, 3.0), Vector3(0, 0.9, 0), WOOD)
		for sx: float in [-1.0, 1.0]:
			d.box(Vector3(0.12, 0.5, 3.0), Vector3(sx * 0.9, 1.15, 0), WOOD.darkened(0.2))
			d.cyl(0.62, 0.14, Vector3(sx * 1.05, 0.62, 0), Color("4a3020"), Vector3(0, 0, 90), 10)
		# G30c (DÜZELTME 9): öküzler kutu gövde + çubuk bacak değil, gerçek modelden pişmiş öküz (CanliKit birikimi: modelli
		# türde HayvanPisir köşe renkli ağı) ve model boyunduruk; ok boyunduruğa uzanır. Aynı Dressing ağına katılır (düğüm
		# sırası, rng çağrıları aynı; çarpışma yok). Model yoksa (HAYVAN=0) canli_kit'in prosedürel öküzü (kutu değil).
		var CKs = load("res://scripts/world/ist/canli_kit.gd")
		var bn: Vector3 = HayvanModel.boyun_noktasi_tur("okuz", 1.48) if HayvanModel.var_mi("okuz") else Vector3(0, 1.45, 0.95)
		var oz := -3.7 - 0.95                       # öküzlerin kökü: sağrı ok ucunun önünde (+Z ileri, burada −z'ye bakar)
		var yz := oz - bn.z                         # boyunduruk (yerel z)
		var ekle := func(acc, lxf: Transform3D) -> void:
			var xf: Transform3D = d._frame * lxf
			var ck := "%d|%d|%s" % [floori(xf.origin.x / d.chunk), floori(xf.origin.z / d.chunk), false]
			if not d._chunks.has(ck):
				d._chunks[ck] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "glow": false}
			var cd: Dictionary = d._chunks[ck]
			var nb := xf.basis.inverse().transposed()
			for i in acc.v.size():
				cd["v"].append(xf * acc.v[i])
				cd["n"].append((nb * acc.n[i]).normalized())
				cd["c"].append((acc.c[i] as Color).srgb_to_linear())
		# ok: arabadan boyunduruğun altındaki halkaya (yuvarlak sırık)
		var o0 := Vector3(0, 0.8, -1.4)
		var o1 := Vector3(0, bn.y - 0.08, yz)
		var od := o1 - o0
		d.cyl(0.06, od.length(), (o0 + o1) * 0.5, WOOD.darkened(0.3), Vector3(rad_to_deg(atan2(od.z, od.y)), 0, 0), 6)
		for b in 4:
			d.ball(0.3, Vector3(-0.4 + (b % 2) * 0.8, 1.3, -0.6 + (b / 2) * 1.2), Color("8a8478"))
		d._sessiz = false
		if gk:
			continue
		for ox in 2:
			var sx := -0.75 + ox * 1.5
			ekle.call(CKs.birikim("okuz", 1, {"renk": Color("6a4a2a") if ox == 0 else Color("8a5a36"), "H": 1.48, "poz": "dur", "tohum": k * 2 + ox}),
				Transform3D(Basis(Vector3.UP, PI), Vector3(sx, 0, oz)))
		var yk = HayvanModel.boyunduruk_acc(1.5, Vector3.ZERO) if HayvanModel.var_mi("okuz") else null
		if yk != null:
			ekle.call(yk, Transform3D(Basis(Vector3.UP, PI), Vector3(0, bn.y, yz)))
		else:
			d.cyl(0.07, 2.4, Vector3(0, bn.y + 0.05, yz), WOOD.darkened(0.3), Vector3(0, 0, 90), 6)
	var kok := d.build(self)
	if not arabalar.is_empty():
		ThraceRoad.gulle_arabasi_kos(kok, arabalar)
	# Ateş başı: oturan topçular
	var fires := Dressing.new(85)
	fires.chunk = 160.0
	var ring: Array = []
	for fp: Vector3 in [Vector3(-16, 0, 154), Vector3(30, 0, 151), Vector3(62, 0, 158)]:
		fires.glow(Vector3(0.7, 0.9, 0.7), fp + Vector3(0, 0.45, 0), Color("ffa030"))
		for k in 5:
			var a := TAU * k / 5.0
			var q := fp + Vector3(cos(a), 0, sin(a)) * 1.7
			ring.append([Transform3D(Basis(Vector3.UP, atan2(fp.x - q.x, fp.z - q.z)), q), COATS[rng.randi() % COATS.size()]])
	_night.append(fires.build(self))
	if Scenery.HALK0:
		_soldiers(ring)
	else:
		Crowd.place(self, Scenery.ates_halkasi(ring), true, true)


## Padişahın otağı (Maltepe): kırmızı çit (zokak) içinde kubbe tepeli büyük çadır, yanında küçük çadırlar,
## kapıda tuğlar.
func _otag() -> void:
	var c := Vector3(30, 0, 480)
	if not _free(c.x, c.z, 10.0):
		return                      # otağ bölgenin kendisinde (ordugâh bölümleri)
	c.y = surf(c.x, c.z)
	var d := Dressing.new(82)
	d.chunk = 160.0
	var red := Color("b3262d")
	var gold := Color("d8b040")
	for side in 4:
		var n := 16 if side % 2 == 0 else 12
		for k in n:
			var along := -1.0 + (k + 0.5) * 2.0 / n
			var p: Vector3
			var yaw := 0.0
			match side:
				0: p = Vector3(along * 22.0, 0, -17.0)
				1: p = Vector3(22.0, 0, along * 17.0); yaw = 90.0
				2: p = Vector3(along * 22.0, 0, 17.0)
				_: p = Vector3(-22.0, 0, along * 17.0); yaw = 90.0
			if side == 0 and absf(p.x) < 3.0:
				continue
			var q := c + p
			q.y = surf(q.x, q.z)
			d.box(Vector3(2.8, 2.6, 0.15), q + Vector3(0, 1.3, 0), red, Vector3(0, yaw, 0))
			d.box(Vector3(2.82, 0.3, 0.17), q + Vector3(0, 2.45, 0), gold, Vector3(0, yaw, 0))
	d.cyl(7.0, 5.0, c + Vector3(0, 2.5, 0), red.darkened(0.05), Vector3.ZERO, 16)
	d.cyl(7.05, 0.5, c + Vector3(0, 4.2, 0), gold, Vector3.ZERO, 16)
	d.cyl(7.6, 4.5, c + Vector3(0, 7.25, 0), red, Vector3.ZERO, 16, 0.05)
	d.ball(0.5, c + Vector3(0, 10.2, 0), gold)
	d.box(Vector3(3.0, 3.4, 0.2), c + Vector3(0, 1.7, -7.0), Color("2a1a14"))
	for k in 4:
		var p := c + Vector3([-14.0, 14.0, -12.0, 12.0][k], 0, [4.0, 4.0, -8.0, -8.0][k])
		p.y = surf(p.x, p.z)
		d.cyl(3.0, 2.6, p + Vector3(0, 1.3, 0), Color("2e6a3a") if k % 2 == 0 else Color("e8dcc0"), Vector3.ZERO, 12)
		d.cyl(3.3, 2.4, p + Vector3(0, 3.8, 0), red, Vector3.ZERO, 12, 0.05)
	for k in 3:
		var p := c + Vector3(-4.0 + k * 4.0, 0, -20.0)
		p.y = surf(p.x, p.z)
		d.cyl(0.09, 9.0, p + Vector3(0, 4.5, 0), Color("3a2a1e"), Vector3.ZERO, 6)
		d.ball(0.35, p + Vector3(0, 9.1, 0), gold)
		d.cyl(0.35, 1.8, p + Vector3(0, 7.9, 0), Color("2a2420"), Vector3.ZERO, 8, 0.3)
	d.build(self)
	var nd := Dressing.new(83)
	nd.chunk = 160.0
	for k in 8:
		var a := TAU * k / 8.0
		nd.glow(Vector3(0.5, 0.7, 0.5), c + Vector3(cos(a) * 24.0, 2.0, sin(a) * 19.0), Color("ffb050"))
	_night.append(nd.build(self))


# ---------------------------------------------------------------- saat ve bombardıman

## Fetihten sonra (26, 26o'da Fatih'in girişi): surlarda Bizans nöbetçisi ve sancağı kalmaz, kulelere Osmanlı
## sancakları çekilir.
func victory() -> void:
	if _wall_men:
		_wall_men.visible = false
	if _byz_flags:
		_byz_flags.visible = false
	var d := Dressing.new(69)
	d.chunk = 160.0
	for p: Vector3 in _flag_spots:
		d.kumas(p + Vector3(0, 0.6, -0.8), 1.8, 1.2, Color("b3262d"), [[0.0, 0.0, 1.0, 0.07, Color("d9c48a")], [0.0, 0.93, 1.0, 1.0, Color("d9c48a")],
			[0.4, 0.32, 0.62, 0.68, Color("e6dfcc")]])
	d.build(self)
	bombard = false


## Kuledeki Bizans sancağı: rüzgârda dalgalanan bez (düz kutu levhaydı). Kırmızısı Palaiologos (altın haç, dört B),
## sarısı kırmızı haçlı. ust: direkteki üst köşe
func _byz_sancak(fd: Dressing, ust: Vector3, renk: Color) -> void:
	var kr := Color("8a1a2a")
	fd.kumas(ust, 1.6, 1.1, renk, Blachernae.palaiologos() if renk.is_equal_approx(kr) else [[0.0, 0.44, 1.0, 0.56, kr], [0.46, 0.0, 0.54, 1.0, kr]])


## "night": ateşler yanar, bölükler çadırda · "dawn": ateşler hâlâ yanar, bölükler dizilmiş · "day": ateş yok.
func set_mode(mode: String) -> void:
	kip = mode
	if horn:
		horn.set_mode(mode)
	CityHouses.gece(mode == "night")
	for n in _night:
		n.visible = mode != "day"
	for n in _day:
		n.visible = mode != "night"
	var col := Color(0.16, 0.17, 0.22, 0.35) if mode == "night" else Color(0.85, 0.83, 0.8, 0.45)
	for p in _smoke_root.find_children("*", "CPUParticles3D", true, false):
		var s := (p as CPUParticles3D).mesh as PrimitiveMesh      # yumuşak topak QuadMesh (Vfx.duman): SphereMesh diye aranınca gündüz de siyah kalıyordu
		if s and s.material is StandardMaterial3D:
			(s.material as StandardMaterial3D).albedo_color = col


func _process(delta: float) -> void:
	_t += delta
	_update_walkers(delta)
	if bombard:
		for g: Dictionary in _guns:
			g["t"] = float(g["t"]) - delta
			if float(g["t"]) <= 0.0:
				g["t"] = rng.randf_range(40.0, 80.0)
				_fire(g)
	for k in range(_flying.size() - 1, -1, -1):
		var f: Array = _flying[k]
		var n: Node3D = f[0]
		f[3] = float(f[3]) + delta / float(f[4])
		var t := minf(float(f[3]), 1.0)
		var a: Vector3 = f[1]
		var b: Vector3 = f[2]
		n.global_position = a.lerp(b, t) + Vector3(0, sin(t * PI) * a.distance_to(b) * 0.12, 0)
		if t >= 1.0:
			# taş gülle patlamaz: kırık taş ve kireç tozu, geldiği yana doğru (alev topu çıkıyordu)
			var geri := a - b
			geri.y = 0.0
			preload("res://scripts/level/gulle_izi.gd").tas(self, b, 0.8, geri.normalized() + Vector3(0, 0.6, 0))
			n.queue_free()
			_flying.remove_at(k)


func _fire(g: Dictionary) -> void:
	var mp: Vector3 = g["muzzle"]
	var dir: Vector3 = g["dir"]
	Vfx.explosion(self, mp + dir * 0.8, 1.1 if g["big"] else 0.8)
	Vfx.dust(self, mp + dir * 2.0 + Vector3(0, 0.5, 0), 1.0)
	var fl := OmniLight3D.new()
	fl.light_color = Color("ffb060")
	fl.light_energy = 8.0
	fl.omni_range = 36.0
	add_child(fl)
	fl.global_position = mp + dir * 1.5
	var tw := fl.create_tween()
	tw.tween_property(fl, "light_energy", 0.0, 0.5)
	tw.tween_callback(fl.queue_free)
	var cam := get_viewport().get_camera_3d()
	var dist := cam.global_position.distance_to(mp) if cam else 200.0
	if dist < 260.0:
		Audio.sfx_at("top", mp, -2.0, rng.randf_range(0.93, 1.0))
	var hit := Vector3(mp.x * 0.93 + rng.randf_range(-6.0, 6.0), rng.randf_range(2.0, 6.5), 16.3)
	var top := Props.ball(self, 0.3, mp, Color("6e6a62"), Vector3.ONE, 14)      # taş gülle (altıgendi)
	var ball: Node3D = EsyaModel.gulle(top)      # model varsa top kaldırılır, dönen düğüm uçar
	if ball == null:
		ball = top
	Vfx.iz(ball)
	ball.add_child(preload("res://scripts/level/ucan_iz.gd").new(0.3, true))
	_flying.append([ball, mp, hit, 0.0, clampf(mp.distance_to(hit) / 70.0, 0.9, 2.2)])

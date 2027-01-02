class_name EdirneYard
extends Node3D
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Ufuk := preload("res://scripts/level/edirne_ufuk.gd")
const Kumas := preload("res://scripts/world/ist/kumas.gd")
## Bölüm 34o (Ocak 1453): Urban'ın Edirne'deki döküm yeri, karlı Tunca kıyısı. docs/OTTOMAN_NEW_A.md §2.2
##   Döküm çukuru (4 m), içinde kil gömlekli namlu; üstte A çatısı, iki uçta çıkrık (tambur, el çarkı, mandal).
##   Batıda gülle oluğu (taşçı tezgâhı → çember kalıp), dibinden işçilerin ateşine inen karlı yamaç.
##   Doğuda kızak yamacı ve dipte buz tutmuş birikinti. Önde atış sahası, 380 m'de kırmızı bezli direk.
##   Arkada Tunca ve Edirne: Üç Şerefeli'nin dört minaresi, kubbeler, saray duvarı, damlar. Hafif kar yağar.
## Dünya: +z atış yönü; güvenlik ipi z = ROPE_Z boyunca (arkası güvenli).

const PIT_HX := 2.2
const PIT_HZ := 5.0
const PIT_Y := -3.6
const BARREL_R := 0.62
const BARREL_LEN := 7.2
const BEAM_Y := 6.5
const BAND_Z := 2.4
const WIND_REAR := Vector3(3.6, 0.0, -6.8)    # Tolga'nın çıkrığı
const WIND_FRONT := Vector3(3.6, 0.0, 6.8)    # ustabaşının çıkrığı
const LIFT := 3.2                              # namlunun yükseleceği boy
const SLED_Y := 0.32                           # kızak kirişlerinin üstü
const ROPE_Z := -9.0
const ROPE_X0 := -16.0
const ROPE_X1 := 24.0
const CHUTE_TOP := Vector3(-26.0, 0.0, -21.0)
const CHUTE_BOT := Vector3(-26.0, 0.0, -1.5)
const CHUTE_UST := 1.3                        # oluğun yukarı ucu yerden (2,6 m'ye yarım tonluk taşı çıkaracak bir şey yoktu)
const RING := Vector3(-26.0, 0.0, 0.2)         # çember kalıp (takozun hemen önü)
const CART := Vector3(-29.0, 0.0, 1.0)
const REJECT := Vector3(-22.6, 0.0, 1.4)
const FIRE := Vector3(-26.0, 0.0, 23.0)
const SLED_TOP := Vector3(28.0, 0.0, 26.0)
const SLED_BOT := Vector3(28.0, 0.0, 56.0)
const POND := Vector3(28.0, 0.0, 63.0)
const POND_R := 6.0
const TARGET := Vector3(0.0, 0.0, 380.0)
const FURNACE := Vector3(13.0, 0.0, -15.0)
const SULTAN_SPOT := Vector3(-5.0, 0.0, -13.0)

const C_SNOW := Color("cdd4dc")
const C_MUD := Color("8a7e70")
const C_CAMUR := Color("5c4735")      # çiğnenmiş avlu: ıslak toprak (gri kahve, zemin dokusunda çakıl çıkıyordu)
const C_WOOD := Color("6a4a2c")
const C_BRONZE := Color("9a7438")
const C_CLAY := Color("9a6a48")
const C_BRICK := Color("8a4a34")

var sun: DirectionalLight3D
var env: WorldEnvironment
var gun: Node3D                     # kök: namlunun ortası (yerel −z namlu ağzı; kök π döner → ağız +z)
var pivot: Node3D
var muzzle: Node3D
var touch_hole: Node3D              # falya (namlunun arka üstü)
var clay: Array[MeshInstance3D] = []
var nicks: Node3D
var chains: Array[MultiMeshInstance3D] = []   # [arka iniş, arka kiriş, arka çıkrık, ön iniş, ön kiriş, ön çıkrık]
var drums: Array[Node3D] = []            # [arka, ön]: el çarkı (dönen)
var pawls: Array[Node3D] = []
var spools: Array[MeshInstance3D] = []   # tamburdaki sarım (kalınlaşır)
var sled: Node3D
var chock: Node3D
var hoist: Node3D
var post: Node3D
var rope_posts: Array[Vector3] = []
var _rope_segs: Array[MeshInstance3D] = []
var deck := false:                   # namlu kızağa inince çukurun üstü kalaslarla kapanır (merdiven kalkar)
	set(v):
		deck = v
		if v and is_instance_valid(_merdiven):
			_merdiven.queue_free()
			_merdiven = null
var _merdiven: Ladder
var _snow: GPUParticles3D
var _t := 0.0


static func ground_y(x: float, z: float) -> float:
	# Çukur (dik kenarlı)
	if absf(x) < PIT_HX and absf(z) < PIT_HZ:
		return PIT_Y
	var h := 0.0
	# Uzak sahada hedef tepesi
	h += 10.0 * smoothstep(220.0, 340.0, z) * (1.0 - smoothstep(420.0, 500.0, z))
	# Tunca'ya inen kıyı (arkada)
	h -= 2.2 * smoothstep(-62.0, -82.0, z)
	# Batı: gülle oluğu düzlüğü (+1 m), dibinden ateşe inen yamaç
	var w := smoothstep(-15.0, -20.0, x) * smoothstep(-40.0, -34.0, x)
	if w > 0.0:
		var hz := lerpf(1.0, -2.4, smoothstep(0.0, 22.0, z))
		hz *= 1.0 - smoothstep(-34.0, -40.0, z)
		h += w * hz
	# Doğu: kızak yamacı (tepe z ~ 24, dipte birikinti)
	var e := smoothstep(16.0, 22.0, x) * (1.0 - smoothstep(34.0, 40.0, x))
	if e > 0.0:
		h += e * 6.0 * smoothstep(60.0, 26.0, z) * smoothstep(8.0, 22.0, z)
	# Birikinti: hafif çukur
	var dp := Vector2(x - POND.x, z - POND.z).length()
	h -= 0.35 * (1.0 - smoothstep(POND_R - 1.0, POND_R + 2.0, dp))
	# Hafif dalga (uzakta)
	var far := smoothstep(60.0, 140.0, Vector2(x, z * 0.6).length())
	# Atış hattında dalga yok (gülle hedef tepesinin düz sırtına düşsün)
	far *= 1.0 - smoothstep(180.0, 240.0, z) * (1.0 - smoothstep(40.0, 90.0, absf(x)))
	# Tunca şeridinde de yok: suyun ve buzun kenarı karın yarım metre üstünde, havada bitiyordu; karşı kıyı buzdan yukarıda
	far *= 1.0 - smoothstep(-58.0, -68.0, z) * (1.0 - smoothstep(-126.0, -142.0, z))
	h += 0.32 * smoothstep(-109.0, -113.0, z)
	# İki yanda karlı sırtlar (atış hattının dışında): ufuk bomboş beyaz bir çizgiydi
	var yan := smoothstep(96.0, 230.0, absf(x)) * smoothstep(-56.0, -8.0, z)
	if yan > 0.0:
		var yn := 0.0 if x < 0.0 else 2.1
		h += yan * (9.0 + 5.0 * sin(z * 0.017 + yn) + 3.0 * sin(z * 0.041 + x * 0.013 + yn * 2.0) + 1.4 * sin(z * 0.09 - x * 0.06))
	h += far * 2.2 * sin(x * 0.021 + 1.3) * cos(z * 0.017)
	return h


## Yürünen yüzey: kalaslar kapandıktan sonra çukurun üstü 0
func floor_y(x: float, z: float) -> float:
	if deck and absf(x) < PIT_HX + 0.3 and absf(z) < PIT_HZ + 0.3:
		return 0.0
	return ground_y(x, z)


const NamluCember := preload("res://scripts/level/namlu_cember.gd")
const CEMBER_YERI := Vector3(1.9, 0.0, 8.7)      # yedek demir çemberlerin yığını (ön çıkrığın önünde)
const CEMBER_R := 0.82      # namluya geçince hemen hiç büyümez (0,64'lük halka takılınca üçte bir büyüyordu)
var cemberler: Array[MeshInstance3D] = []        # alttan üste; 34o: ustabaşı çatlak namluya bunları geçirir


## Dökümhanenin yedek çemberleri: üç halka üst üste, biraz kaymış
func _cember_yigini() -> void:
	for k in 3:
		var h := NamluCember.halka(self, 0.0, CEMBER_R)
		var p := CEMBER_YERI + Vector3([0.0, 0.06, -0.05][k], 0, [0.0, -0.05, 0.07][k])
		h.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad([0.0, 1.5, -2.0][k]), 0.4 * k, 0)), Vector3(p.x, ground_y(p.x, p.z) + 0.035 + 0.062 * k, p.z))
		cemberler.append(h)


var _setler: Array = []          # çukurdan çıkan toprağın yığınları: [ortasının x'i, yükseklik işlevi]

## Yürütülen kişinin ayağının basacağı yer: toprak yığınının üstü de sayılır (yığına dizine kadar gömülerek geçiyorlardı)
func ustu_y(x: float, z: float) -> float:
	var y := floor_y(x, z)
	for s: Array in _setler:
		if absf(x - float(s[0])) < 1.9 and absf(z) < 6.6:
			y = maxf(y, float((s[1] as Callable).call(x, z)))
	return y


func _ready() -> void:
	GModel.on_yukle(["urban_firin", "urban_kalip", "edirne_eski_cami", "edirne_edirne_evi", "edirne_dokum_ocagi", "edirne_korukler", "edirne_komur_yigini", "kis_agaci_1", "kis_agaci_2", "kis_agaci_3"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	_env()
	_ground()
	_pit()
	_frame()
	_gun()
	_cember_yigini()
	_furnaces()
	_chute()
	_sled_hill()
	_range()
	_rope_line()
	_town()
	_trees()
	_snowfall()


func _process(delta: float) -> void:
	_t += delta
	# Güvenlik ipi rüzgârda hafif sallanır
	for i in _rope_segs.size():
		var a: Vector3 = rope_posts[i] + Vector3(0, 0.95, 0)
		var b: Vector3 = rope_posts[i + 1] + Vector3(0, 0.95, 0)
		# yayma P4: iki direk arasında sarkan tek parça ip (eskiden çift dilimler direğin ortasında bitiyordu)
		var sw := Vector3(0, 0, 0.06 * sin(_t * 1.1 + i * 0.7))
		var pts: Array = Stage.sag_points(a, b, 0.2 + 0.04 * sin(_t * 1.7 + i), 6)
		for k in range(1, pts.size() - 1):
			pts[k] = (pts[k] as Vector3) + sw * sin(PI * k / (pts.size() - 1))
		Stage.rope_to(_rope_segs[i], pts)
	var cam := get_viewport().get_camera_3d()
	if cam and _snow:
		_snow.global_position = cam.global_position + Vector3(0, 9.0, 0)


func _env() -> void:
	sun = Night.environment(self, 0.0)
	sun.rotation_degrees = Vector3(-24, 205, 0)
	sun.light_color = Color("fff0e0")
	sun.light_energy = 0.75
	# Gündüz: ay ve yıldızlar yerine güneş diski
	for c in get_children():
		if c is WorldEnvironment:
			env = c
		elif c is SkyBody or (c is MultiMeshInstance3D and c.get_script() != null):
			c.queue_free()
	SkyBody.attach(self, sun, false)
	if env:
		var e := env.environment
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		if sm:
			sm.sky_top_color = Color("8a9cb4")
			sm.sky_horizon_color = Color("dde2e8")
			sm.ground_horizon_color = Color("c8ccd0")
			sm.ground_bottom_color = Color("a8acb0")
		e.ambient_light_color = Color("b8c0cc")
		e.ambient_light_energy = 0.7
		e.tonemap_exposure = 0.95          # gündüz (gece ortamının 1.1 pozlaması karı bembeyaz yakıyordu)
		e.fog_enabled = true
		e.fog_light_color = Color("d8dee6")
		e.fog_density = 0.0035


## İkindi: güneş alçalır, ışık turuncuya döner
func make_afternoon() -> void:
	sun.rotation_degrees = Vector3(-12, 235, 0)
	sun.light_color = Color("ffd8b0")
	sun.light_energy = 0.75
	if env:
		env.environment.fog_light_color = Color("e0d4c8")


# ---------------------------------------------------------------- zemin

func _snow_col(x: float, z: float, y: float, steep: float) -> Color:
	var c := C_SNOW.darkened(0.05 * (0.5 + 0.5 * sin(x * 0.13 + z * 0.07)))
	# Karın ince olduğu yerlerde kuru ot ve toprak lekeleri; rüzgârın süpürdüğü sırtlar
	var patch := 0.5 + 0.5 * sin(x * 0.071 + 1.7) * cos(z * 0.053 - 0.4) + 0.25 * sin(x * 0.23 + z * 0.19)
	c = c.lerp(Color("9a907c"), clampf((patch - 0.82) * 2.2, 0.0, 0.45))
	c = c.lerp(Color("e4e8ee"), clampf(steep * 2.0, 0.0, 0.3))
	# Avluda çiğnenmiş çamurlu kar
	var trod := (1.0 - smoothstep(8.0, 18.0, Vector2(x, z * 0.8).length() + 2.2 * sin(x * 0.61 + z * 0.23) * sin(z * 0.47 - x * 0.19) + 0.9 * sin(x * 1.7 + z * 1.1)))
	c = c.lerp(C_CAMUR, trod * 0.62)
	var kd := maxf(absf(x) - PIT_HX, absf(z) - PIT_HZ)
	if kd < 1.1:
		return C_CAMUR      # çukurun kesiti toprak (dik yüzü karlı kaya dokusu alıyordu)
	# çamur kara doğru yer yer dil dil erir (bir karoda keskin bitiyordu)
	var dil := sin(x * 0.83 + z * 0.37) * sin(z * 0.71 - x * 0.29 + 1.3) + 0.5 * sin(x * 1.9 - z * 1.3)
	c = c.lerp(C_CAMUR, (1.0 - smoothstep(1.1, 4.6, kd + dil * 0.9)) * 0.85)
	# Buz
	if Vector2(x - POND.x, z - POND.z).length() < POND_R:
		c = Color("b8d4e4")
	return c.darkened(clampf(steep * 0.4, 0.0, 0.2))


func _ground() -> void:
	var hf := func(x: float, z: float) -> float:
		# görünen dik kesit bir karo dışarıda, ağız kalaslarının altında: kısa uçlarda toprak kaplamanın önüne taşıp uzuyordu
		return PIT_Y if absf(x) < PIT_HX and absf(z) < PIT_HZ + 0.5 else ground_y(x, z)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return _snow_col(x, z, y, steep)
	# Yakın alan: 1 m ızgara, çarpışma aynı ızgaradan
	load("res://scripts/level/zemin.gd").yore("kar", self, {"cakil_carpan": 0.25, "yamac": 1.0})      # ZEMİN: yöre paleti (Şubat, kar); çiğnenmiş çamur, arnavut kaldırımı değil
	var near := LowPoly.terrain(-60.0, 60.0, -70.0, 100.0, 120, 170, hf, cf, 0.85)
	if OS.has_environment("KAR0"):
		near.material_override = LowPoly.vertex_color_material()
	add_child(near)
	near.set_meta("solid_terrain", true)    # aynı ızgaradan yükseklik gövdesi var (ikinci üçgen gövde gerekmez)
	_height_body(-60.0, 60.0, -70.0, 100.0, 1.0)
	# Uzak alan: dört şerit (kaba)
	for r: Array in [[-600.0, -60.0, -400.0, 600.0, 54, 100], [60.0, 600.0, -400.0, 600.0, 54, 100],
			[-60.0, 60.0, 100.0, 600.0, 24, 100], [-60.0, 60.0, -400.0, -70.0, 12, 33]]:
		var far := LowPoly.terrain(r[0], r[1], r[2], r[3], r[4], r[5], hf, cf, 1.0)
		if OS.has_environment("KAR0"):
			far.material_override = LowPoly.vertex_color_material()
		add_child(far)
		# Çarpışma görünen yüzeyin kendisi (eskiden atış sahasında 5 m'lik ayrı yükseklik haritası vardı, görünen 10 m'lik
		# ızgarayla yarım metreye varan fark: yürüyen havada ya da toprağın içinde)
		LowPoly.solid(far)
	_tracks()


## Kar izleri (yayma P4): kar düz beyaz levhaydı. Çukurun, çıkrıkların, ocakların ve oluğun çevresinde çiğnenmiş kar
## ve ayak izleri, ocaklar önünde kül; ocaklardan çukura, oluktan çukura giden yollarda iz çizgisi. Her tür tek çoklu ağ.
func _tracks() -> void:
	var hf := func(x: float, z: float) -> float: return ground_y(x, z)
	var out_pit := func(x: float, z: float) -> bool: return absf(x) > PIT_HX + 1.5 or absf(z) > PIT_HZ + 1.5      # kalas çerçevede kar izi olmaz
	Nature.ground_detail(self, Rect2(-8.0, -12.0, 16.0, 24.0), "snow_print", 0.9, 3401, hf, out_pit)
	# 3. tur: karda çamur yaması kirli leke gibiydi; yerine sık kar izi. Kül yalnız ocak ağızlarının önünde, seyrek
	Nature.ground_detail(self, Rect2(-7.0, -10.0, 14.0, 20.0), "snow_print", 0.7, 3402, hf, out_pit)
	Nature.ground_detail(self, Rect2(FURNACE.x - 3.0, FURNACE.z + 1.0, 14.0, 2.5), "ash", 0.5, 3403, hf)
	# İz yolları kalas çerçevenin (kenarı 1 m) dışında biter ve çamurlu çizme izidir: çamurun ve kalasın üstünde beyaz yassı
	# lekeler duruyordu
	var izler: Array = [Nature.trail(self, [FURNACE + Vector3(-3.0, 0, 3.0), Vector3(3.4, 0, -7.4), Vector3(0, 0, -7.4)], "footprint", hf, 0.6, 3404, 0.5),
		Nature.trail(self, [CHUTE_BOT + Vector3(2.0, 0, 0), Vector3(-7.0, 0, -1.0)], "footprint", hf, 0.6, 3405, 0.6),
		Nature.trail(self, [WIND_REAR + Vector3(1.6, 0, 0), WIND_FRONT + Vector3(1.6, 0, 0)], "footprint", hf, 0.6, 3406, 0.4)]
	# Avlunun geri kalanı: ip hattı boyunca, oluğun dibinde ve gülle ölçülen yerde seyrek iz ve çiğnenmiş kar
	Nature.ground_detail(self, Rect2(-34.0, -24.0, 62.0, 52.0), "snow_print", 0.16, 3407, hf, out_pit)
	Nature.ground_detail(self, Rect2(CHUTE_BOT.x - 6.0, CHUTE_BOT.z - 4.0, 12.0, 12.0), "snow_print", 0.8, 3408, hf)
	izler.append(Nature.trail(self, [Vector3(ROPE_X0, 0, ROPE_Z + 1.2), Vector3(ROPE_X1, 0, ROPE_Z + 1.2)], "footprint", hf, 0.55, 3409, 0.5))
	izler.append(Nature.trail(self, [CHUTE_TOP + Vector3(2.0, 0, 0), CHUTE_BOT + Vector3(2.0, 0, 0), Vector3(-PIT_HX - 4.6, 0, 0)], "footprint", hf, 0.6, 3410, 0.4))
	# Çizme izi altındakini koyultur: karda mavimsi çukur, çamurda koyu iz (karın üstünde kahverengi düz lekeydi)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color(0.26, 0.31, 0.40, 0.42)
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.roughness = 1.0
	im.metallic_specular = 0.1
	for iz: GeometryInstance3D in izler:
		if iz != null:
			iz.material_override = im
			iz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _height_body(x0: float, x1: float, z0: float, z1: float, step: float) -> void:
	var nx := int(round((x1 - x0) / step)) + 1
	var nz := int(round((z1 - z0) / step)) + 1
	var data := PackedFloat32Array()
	data.resize(nx * nz)
	for j in nz:
		for i in nx:
			data[j * nx + i] = ground_y(x0 + i * step, z0 + j * step) / step
	var hm := HeightMapShape3D.new()
	hm.map_width = nx
	hm.map_depth = nz
	hm.map_data = data
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * step
	body.position = Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
	body.set_meta("adim", "soft")      # dökümhane avlusu: çiğnenmiş toprak
	body.add_child(cs)
	add_child(body)


# ---------------------------------------------------------------- çukur, çatı, çıkrıklar

func _pit() -> void:
	# Kenarları kütükle desteklenmiş (kazık + yatay kalaslar); taban çamur
	preload("res://scripts/level/karadan_kit.gd").taze_toprak(self, Vector3(0, PIT_Y + 0.06, 0), Vector2(PIT_HX * 2.0 - 0.1, PIT_HZ * 2.0 - 0.1), Color("4a3a2c"), 341)
	# Kaplama: üst üste binen, boyları, renkleri ve taşkınlığı ayrı kalaslar; arada kabuklu kazık (düz kahverengi levha ve dört çubuktu)
	var kr := RandomNumberGenerator.new()
	kr.seed = 3419
	var kl: Array = []
	var kd: Array = []
	for side in 4:
		var along_x := side < 2
		var s := -1.0 if side % 2 == 0 else 1.0
		var len := PIT_HX * 2.0 if along_x else PIT_HZ * 2.0
		var n := 4 if along_x else 8
		# Kalasların ardı tahta kaplı (arazinin dik kesitinde kaya dokusu uzuyordu)
		var kap := Vector3(len, -PIT_Y - 0.1, 0.05) if along_x else Vector3(0.05, -PIT_Y - 0.1, len)
		Props.box(self, kap, Vector3(0, PIT_Y * 0.5 - 0.05, s * (PIT_HZ - 0.02)) if along_x else Vector3(s * (PIT_HX - 0.02), PIT_Y * 0.5 - 0.05, 0), Color("2a2019"))
		var y := PIT_Y + 0.02
		while y < -0.2:
			var h := minf(kr.randf_range(0.2, 0.34), -0.1 - y)
			var t0 := -len * 0.5
			while t0 < len * 0.5 - 0.05:
				var u := kr.randf_range(1.5, 3.1)
				if len * 0.5 - t0 - u < 0.8:
					u = len * 0.5 - t0
				var ic := 0.085 + kr.randf_range(0.0, 0.035)      # duvardan içeri
				var ton := C_WOOD.lightened(kr.randf() * 0.14).darkened(kr.randf() * 0.34).lerp(Color("5b5348"), kr.randf() * 0.35)
				ton = ton.darkened(0.3 * (1.0 - smoothstep(PIT_Y, PIT_Y + 1.5, y)))      # dibe doğru ıslak
				var yer := t0 + u * 0.5
				kl.append([Vector3(u - 0.02, h - 0.014, 0.07) if along_x else Vector3(0.07, h - 0.014, u - 0.02),
						Vector3(yer, y + h * 0.5, s * (PIT_HZ - ic)) if along_x else Vector3(s * (PIT_HX - ic), y + h * 0.5, yer), ton])
				t0 += u
			y += h
		for k in n + 1:
			var t := (-len * 0.5 + len * k / n) * 0.985 + kr.randf_range(-0.05, 0.05)
			var pos := Vector3(t, 0, s * (PIT_HZ - 0.24)) if along_x else Vector3(s * (PIT_HX - 0.24), 0, t)
			kd.append([pos + Vector3(0, PIT_Y - 0.1, 0), pos + Vector3(kr.randf_range(-0.03, 0.03), kr.randf_range(0.02, 0.2), kr.randf_range(-0.03, 0.03)), kr.randf_range(0.095, 0.13)])
	Mutfak.kalaslar(self, kl)
	Mutfak.direkler(self, kd, C_WOOD.darkened(0.12), 343)
	# Dökümcülerin çukura inip çıktığı merdiven: 3,6 m'lik çukura düşen de buradan çıkar (dik duvardan çıkılamıyordu)
	_merdiven = Ladder.new((-PIT_Y + 0.95) / cos(deg_to_rad(12.0)), 12.0, C_WOOD.lightened(0.06))
	_merdiven.position = Vector3(-1.4, PIT_Y + 0.05, -PIT_HZ + 0.36 - PIT_Y * tan(deg_to_rad(12.0)))
	_merdiven.inilir = true
	add_child(_merdiven)
	# Çukurun ağzında kalas çerçeve (katı, üstü zemin hizasında): arazi 1 m'lik ızgarada çukura doğru eğimleniyordu,
	# kenarda duran oyuncu ve işçiler yarı boşlukta kalıyordu
	var rim := 1.0
	var ck: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3420
	for sz: float in [-1.0, 1.0]:
		_gizli_kati(Vector3((PIT_HX + rim) * 2.0, 0.14, rim), Vector3(0, -0.05, sz * (PIT_HZ + rim * 0.5)))
	for sx: float in [-1.0, 1.0]:
		_gizli_kati(Vector3(rim, 0.14, PIT_HZ * 2.0), Vector3(sx * (PIT_HX + rim * 0.5), -0.05, 0))
	# Çerçeve tek dev levha değil, yan yana dört kalas (boyları, renkleri ayrı; aralarında çamur)
	for i in 4:
		var o := (i + 0.5) * rim / 4.0
		for s: float in [-1.0, 1.0]:
			ck.append([Vector3((PIT_HX + rim) * 2.0 + rng.randf_range(-0.12, 0.22), 0.12, rim / 4.0 - 0.018), Vector3(rng.randf_range(-0.06, 0.06), -0.04 + rng.randf_range(-0.006, 0.006), s * (PIT_HZ + o)), C_WOOD.lightened(rng.randf() * 0.1).darkened(rng.randf() * 0.25), Vector3(0, rng.randf_range(-0.3, 0.3), 0)])
			ck.append([Vector3(rim / 4.0 - 0.018, 0.12, PIT_HZ * 2.0 - 0.02), Vector3(s * (PIT_HX + o), -0.04 + rng.randf_range(-0.006, 0.006), 0), C_WOOD.lightened(rng.randf() * 0.1).darkened(rng.randf() * 0.25), Vector3(0, rng.randf_range(-0.15, 0.15), 0)])
	Mutfak.kalaslar(self, ck)
	# Çukur kenarında kazılmış toprak setleri
	for sx: float in [-1.0, 1.0]:
		_toprak_set(sx * (PIT_HX + 2.7))


## Görünmeyen katı kutu (görünüşü ayrı kurulan parçaların çarpışması)
func _gizli_kati(boy: Vector3, pos: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var b := Props.solid(self, boy, pos, Color.WHITE, rot)
	(b.get_child(0) as Node3D).visible = false
	return b


## Direk dibinde rüzgârın yığdığı kar: topaklı alçak öbek (düz beyaz diskti)
func _kar_obek(pos: Vector3, r: float, h := 0.16) -> void:
	# Tek yuvarlak alçı tepsisi gibi okunuyordu: rüzgâr yönünde uzun ana öbek, eteğinde küçük ikincisi
	var t := 5 + int(absf(pos.x * 7.0 + pos.z * 3.0))
	var a := 0.5 + fposmod(sin(t * 7.7) * 91.3, 1.0) * 0.7
	for k in 2:
		var n := Moloz.dolgu(self, pos + (Vector3.ZERO if k == 0 else Vector3(cos(a), -0.02, -sin(a)) * r * 1.05), r * (1.0 if k == 0 else 0.7), h * (1.0 if k == 0 else 0.5), C_SNOW, 0, t + k * 31)
		n.rotation.y = a
		n.scale = Vector3(1.45, 1.0, 0.86)
		for c in n.get_children():
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Çukurdan çıkan toprak: karla yer yer örtülü, topaklı alçak set (yassı topun kesiti karda köşeli kahverengi lekeydi)
func _toprak_set(x0: float) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 340 + int(x0)
	nz.frequency = 0.55
	nz.fractal_octaves = 3
	var h := func(x: float, z: float) -> float:
		var u := (x - x0) / 1.35
		var v := z / 5.4
		var k := 1.0 - (u * u + v * v) + nz.get_noise_2d(x, z) * 0.55
		return ground_y(x, z) - 0.12 + maxf(k, 0.0) * 0.52 + (nz.get_noise_2d(x * 3.1, z * 3.1) * 0.09 if k > 0.05 else 0.0)
	_setler.append([x0, h])
	var c := func(x: float, z: float, y: float, steep: float) -> Color:
		var t := Color("6d5644").lerp(Color("54402f"), 0.5 + 0.5 * nz.get_noise_2d(x * 2.3 + 9.0, z * 2.3))
		var kar := clampf(0.35 + nz.get_noise_2d(x * 1.3 + 40.0, z * 1.3) * 2.2 - steep * 1.6, 0.0, 1.0)
		kar = smoothstep(0.4, 0.6, kar)      # yarı karlı ton zemin dokusunda mavi beyaz çakıl çıkıyordu
		return t.lerp(C_SNOW, kar)
	var mi := LowPoly.terrain(x0 - 1.9, x0 + 1.9, -6.6, 6.6, 20, 60, h, c, 1.0)
	mi.remove_from_group("lp_terrain")
	mi.set_meta("no_walk", true)
	add_child(mi)


## Kirişi saran dövme demir kuşak (eksen Z) ve iri başlı çivileri
func _kusak(st: SurfaceTool, c: Vector3, hx: float, hy: float, en: float) -> void:
	for y: Array in [[Vector3(hx * 2.0 + 0.03, 0.016, en), Vector3(0, hy, 0)], [Vector3(hx * 2.0 + 0.03, 0.016, en), Vector3(0, -hy, 0)],
			[Vector3(0.016, hy * 2.0 + 0.03, en), Vector3(hx, 0, 0)], [Vector3(0.016, hy * 2.0 + 0.03, en), Vector3(-hx, 0, 0)]]:
		var bm := BoxMesh.new()
		bm.size = y[0]
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, c + (y[1] as Vector3)))
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			var s := SphereMesh.new()
			s.radius = 0.024
			s.height = 0.034
			s.radial_segments = 7
			s.rings = 3
			st.append_from(s, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), c + Vector3(sx * (hx + 0.01), (k - 0.5) * hy, 0)))


## Tomruğu saran demir çember
func _cember(st: SurfaceTool, c: Vector3, eksen: Vector3, r: float, en: float) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = en
	cm.radial_segments = 16
	cm.rings = 1
	st.append_from(cm, 0, Transform3D(Basis(Quaternion(Vector3.UP, eksen.normalized())), c))


## Halat bağları: hepsi tek ağ. l: [[noktalar, kalınlık], …]
func _ip_baglari(parent: Node3D, l: Array, renk := Color("a88c60")) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for o: Array in l:
		st.append_from(Stage.rope_mesh(o[0], o[1], renk), 0, Transform3D.IDENTITY)
	var mi := MeshInstance3D.new()
	mi.name = "Ip_Baglari"
	mi.set_meta("no_walk", true)
	mi.mesh = st.commit()
	mi.material_override = Stage.rope_material()
	parent.add_child(mi)


func _demir_ag(parent: Node3D, st: SurfaceTool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Demir_Kusak"
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("37332f"))
	parent.add_child(mi)


## Kirişin sırtında kalmış kar: eğri kesitli, yer yer dökülmüş ince şerit (a→b, eksen Z)
func _kar_serit(c: Vector3, en: float, z0: float, z1: float) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := int((z1 - z0) / 0.14)
	var nokta := func(i: int, k: int) -> Vector3:
		var z := z0 + (z1 - z0) * i / n
		var v := clampf(nz.get_noise_1d(z) * 2.6 + 0.62, 0.0, 1.0) * smoothstep(0.0, 0.3, z - z0) * smoothstep(0.0, 0.3, z1 - z)
		var u := k / 6.0 * 2.0 - 1.0
		var g := en * (0.55 + 0.45 * v) * (1.0 + 0.16 * nz.get_noise_2d(z * 3.0, u * 4.0 + 9.0))
		return c + Vector3(u * g, -0.012 + 0.085 * v * pow(maxf(1.0 - u * u, 0.0), 0.55), z)
	for i in n:
		for k in 6:
			var q := [nokta.call(i, k), nokta.call(i, k + 1), nokta.call(i + 1, k + 1), nokta.call(i + 1, k)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[v])
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kiris_Kari"
	mi.set_meta("no_walk", true)
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = C_SNOW
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


const CATAL_Y := 5.66      # iki ayağın birbirini çaprazladığı yükseklik: kiriş çatalın içine oturur
const C_TOMRUK := Color("5d4935")      # yağmurda karda ağarmış tomruk (turuncu boyalı boru gibi okunuyordu)

func _frame() -> void:
	# Vinç: çapraz çatılmış yontma tomruk ayaklar, çatala oturan balta yontusu kiriş, demir kuşaklar, halat bağları
	# (pürüzsüz silindir ve tek kutuydu; birleşim yerlerinde ne geçme ne bağ vardı)
	var agac: Array = []
	var kal: Array = []
	var ip: Array = []
	var dem := SurfaceTool.new()
	dem.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vr := RandomNumberGenerator.new()
	vr.seed = 3421
	for sz: float in [-1.0, 1.0]:
		var z := sz * (PIT_HZ + 0.6)
		for sx: float in [-1.0, 1.0]:
			var foot := Vector3(sx * 3.4, 0.0, z)
			var top := Vector3(0, CATAL_Y, z)
			var leg := Props.cyl(self, 0.18, foot.distance_to(top), (foot + top) * 0.5, C_WOOD, Vector3.ZERO, 8)
			leg.look_at_from_position((foot + top) * 0.5, top, Vector3.FORWARD)
			leg.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			Props.make_solid(leg)       # A ayağının içinden yürünmesin
			leg.visible = false         # görünen: aşağıdaki yontma tomruk
			var yon := (top - foot).normalized()
			var kay := Vector3(0, 0, sx * 0.165)
			agac.append([foot - yon * 0.35 + kay, foot + yon * (7.3 / yon.y) + kay, 0.19])
			var dik := yon.cross(Vector3.BACK).normalized()
			for b in 4:      # kesilmiş dal kökleri
				var a := vr.randf() * TAU
				var yn := (dik * cos(a) + Vector3.BACK * sin(a) + yon * 0.45).normalized()
				var p := foot + yon * (1.1 + b * 1.35 + vr.randf_range(-0.35, 0.35)) + kay
				agac.append([p + yn * 0.13, p + yn * vr.randf_range(0.23, 0.29), vr.randf_range(0.032, 0.05)])
			_cember(dem, foot + yon * 0.85 + kay, yon, 0.212, 0.075)
			_cember(dem, foot + yon * 6.15 + kay, yon, 0.188, 0.06)
		agac.append([Vector3(-2.2, 2.56, z), Vector3(2.2, 2.62, z), 0.105])
		# çaprazın bağı: beş sıra yatay, dört sıra dikey volta
		var c := Vector3(0, CATAL_Y, z)
		var yp: Array = []
		for i in 5 * 12 + 1:
			var a := TAU * i / 12.0
			var dy := lerpf(-0.12, 0.12, i / 60.0)
			yp.append(c + Vector3(cos(a) * (0.235 + 0.6 * absf(dy)), dy, sin(a) * 0.215 + signf(sin(a)) * minf(absf(sin(a)) * 4.0, 1.0) * 0.165))
		ip.append([yp, 0.024])
		var dp: Array = []
		for i in 4 * 12 + 1:
			var a := TAU * i / 12.0
			dp.append(c + Vector3(lerpf(-0.09, 0.09, i / 48.0), cos(a) * 0.41, sin(a) * 0.235 + signf(sin(a)) * minf(absf(sin(a)) * 4.0, 1.0) * 0.165))
		ip.append([dp, 0.024])
		for sx: float in [-1.0, 1.0]:
			# Ayak dibinde kar yığıntısı
			var foot := Vector3(sx * 3.4, 0.0, z)
			# Ayak dibinde kar yığıntısı
			# 4. tur: ayak dibindeki kar yığını yassı ve kar renginde (iri 7 köşeli top gölgede açık kahve düz çokgen gibi
			# görünüyordu)
			_kar_obek(Vector3(foot.x + sx * 0.12, ground_y(foot.x, foot.z) + 0.02, foot.z), 0.46, 0.17)
	# iki parça kiriş ortada yan kalaslarla ve üç kuşakla eklenir (bu boyda tek ağaç taşınmazdı)
	var by := BEAM_Y + 0.1
	var bl := PIT_HZ + 1.0
	kal.append([Vector3(0.42, 0.46, bl - 0.006), Vector3(0, by, -bl * 0.5), C_TOMRUK])
	kal.append([Vector3(0.41, 0.45, bl - 0.006), Vector3(0.004, by - 0.004, bl * 0.5), C_TOMRUK.lightened(0.05)])
	for sx: float in [-1.0, 1.0]:
		kal.append([Vector3(0.07, 0.3, 2.5), Vector3(sx * 0.245, by, 0.05 * sx), C_TOMRUK.darkened(0.14)])
	for z: float in [-0.95, 0.0, 0.95]:
		_kusak(dem, Vector3(0, by, z), 0.285, 0.236, 0.07)
	for z: float in [-bl + 0.16, bl - 0.16, -BAND_Z - 0.34, -BAND_Z + 0.34, BAND_Z - 0.34, BAND_Z + 0.34]:
		_kusak(dem, Vector3(0, by, z), 0.215, 0.236, 0.065)
	_kar_serit(Vector3(0, by + 0.23, 0), 0.2, -bl + 0.05, bl - 0.05)
	# Makaralar (kirişin altında ve uçlarda): iki yanaklı blok, demir mil
	for z: float in [-BAND_Z, BAND_Z, -(PIT_HZ + 0.6), PIT_HZ + 0.6]:
		Props.cyl(self, 0.24, 0.13, Vector3(0, BEAM_Y - 0.25, z), Color("4a3a2a"), Vector3(0, 0, 90), 18)
		for sx: float in [-1.0, 1.0]:
			kal.append([Vector3(0.05, 0.46, 0.2), Vector3(sx * 0.097, BEAM_Y - 0.27, z), C_TOMRUK.darkened(0.2)])
		_cember(dem, Vector3(0, BEAM_Y - 0.25, z), Vector3.RIGHT, 0.03, 0.3)
	# Çıkrıklar: ayaklı sehpa, tambur (sarım), dört kollu el çarkı, mandal dişlisi
	for wp: Vector3 in [WIND_REAR, WIND_FRONT]:
		var w := Node3D.new()
		add_child(w)
		w.position = wp
		for sx: float in [-0.9, 0.9]:
			var dirsek := Props.box(w, Vector3(0.2, 1.3, 0.2), Vector3(sx, 0.65, 0), C_WOOD)
			Props.make_solid(dirsek)
			dirsek.visible = false
			agac.append([wp + Vector3(sx, -0.1, 0), wp + Vector3(sx, 1.44, 0), 0.105])
			agac.append([wp + Vector3(sx, 0.07, -0.95), wp + Vector3(sx, 0.07, 0.95), 0.1])      # taban kirişi
			_cember(dem, wp + Vector3(sx, 1.3, 0), Vector3.UP, 0.112, 0.05)
			for sk: float in [-1.0, 1.0]:      # payanda: tek ayak üstünde duran çıkrık yükü taşımazdı
				agac.append([wp + Vector3(sx, 0.1, sk * 0.8), wp + Vector3(sx, 0.98, sk * 0.06), 0.06])
			_kar_obek(wp + Vector3(sx, 0.01, 0), 0.34, 0.12)
		var tambur := Props.cyl(w, 0.32, 1.6, Vector3(0, 1.05, 0), C_WOOD.lightened(0.1), Vector3(0, 0, 90), 12)
		Props.make_solid(tambur)
		tambur.visible = false
		agac.append([wp + Vector3(-0.79, 1.05, 0), wp + Vector3(0.79, 1.05, 0), 0.31])
		for sx: float in [-0.72, 0.72]:
			_cember(dem, wp + Vector3(sx, 1.05, 0), Vector3.RIGHT, 0.34, 0.06)
		# Sarım: tambura yan yana dolanmış demir zincir (düz gri kovaydı)
		var spool := Props.cyl(w, 0.33, 1.2, Vector3(0, 1.05, 0), C_WOOD.darkened(0.15), Vector3(0, 0, 90), 16)
		_sarim(spool, 0.33, 1.2)
		spools.append(spool)
		var hub := Node3D.new()
		hub.position = Vector3(1.05, 1.05, 0)
		w.add_child(hub)
		Props.cyl(hub, 0.12, 0.25, Vector3.ZERO, C_WOOD.darkened(0.2), Vector3(0, 0, 90), 8)
		for k in 4:
			# G38: elle çevrilen çark kolları yontma ağaç (kutuydu)
			var sb := Basis(Vector3.RIGHT, k * PI * 0.25)
			Slipway.kutuk_ertele = k < 3      # HIZ: dört kolun ağı bir kez, sonuncuyla kurulur
			# Tolga'nın çarkının kolları kısa: namluya bakan gözün önünden geçmez
			var kol := Slipway.kutuk_xf(hub, 0.043, 1.24 if wp == WIND_REAR else 1.5, Transform3D(sb, Vector3.ZERO), Color("8a6440"))
			Slipway.kutuk_ertele = false
			if kol == null:
				var spoke := Props.box(hub, Vector3(0.08, 1.5, 0.08), Vector3.ZERO, C_WOOD.lightened(0.05))
				spoke.basis = sb
		drums.append(hub)
		# Mandal dişlisi (tamburla döner) ve mandal: dişsiz mavi gri bir disk, üstünde havada duran bir çubuktu
		_disli(hub, Vector3(-2.02, 0, 0))
		var dm := SurfaceTool.new()
		dm.begin(Mesh.PRIMITIVE_TRIANGLES)
		_demir(dm, [Vector3(-0.92, 1.1, 0.12), Vector3(-0.97, 1.32, 0.2), Vector3(-1.03, 1.5, 0.31), Vector3(-1.05, 1.57, 0.36)], func(t: float) -> float: return 0.03 - 0.008 * t)
		_demir(dm, [Vector3(-1.13, 1.55, 0.35), Vector3(-0.98, 1.55, 0.35)], func(_t: float) -> float: return 0.03)
		var ayk := MeshInstance3D.new()
		ayk.mesh = dm.commit()
		ayk.material_override = Props.mat(Color("3b3734"))
		w.add_child(ayk)
		var pawl := Node3D.new()
		pawl.position = Vector3(-1.05, 1.55, 0.35)
		w.add_child(pawl)
		var pm := SurfaceTool.new()
		pm.begin(Mesh.PRIMITIVE_TRIANGLES)
		_demir(pm, [Vector3(0, 0, 0.09), Vector3(0, 0.012, -0.12), Vector3(0, 0.012, -0.36), Vector3(0, -0.012, -0.52), Vector3(0, -0.05, -0.6)],
			func(t: float) -> float: return lerpf(0.034, 0.02, t))
		var pmi := MeshInstance3D.new()
		pmi.mesh = pm.commit()
		pmi.material_override = Props.mat(Color("37332f"))
		pawl.add_child(pmi)
		pawl.rotation.x = -0.6
		pawls.append(pawl)
	Mutfak.direkler(self, agac, C_TOMRUK, 3422)
	Mutfak.kalaslar(self, kal)
	_demir_ag(self, dem)
	_ip_baglari(self, ip)
	# yayma P4: halka halka demir zincir (eskiden koyu düz çubuk)
	for i in 6:
		chains.append(Stage.chain(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.09, Color("3a3a40")))


## Mandal dişlisi: testere dişli dövme demir çark, dört kollu (eksen X)
func _disli(parent: Node3D, pos: Vector3) -> void:
	const DIS := 18
	const KAL := 0.028
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nk := func(a: float, r: float, x: float) -> Vector3: return Vector3(x, cos(a) * r, sin(a) * r)
	var dort := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		var ters := (b - a).cross(c - a).dot(n) > 0.0      # Godot: ön yüz saat yönünde
		for v: Vector3 in ([a, c, b, a, d, c] if ters else [a, b, c, a, c, d]):
			st.set_normal(n)
			st.add_vertex(v)
	for i in DIS:
		var a0 := TAU * i / DIS
		var a1 := TAU * (i + 1) / DIS
		var am := (a0 + a1) * 0.5
		for s: float in [-1.0, 1.0]:      # iki yüz: çember
			dort.call(nk.call(a0, 0.29, s * KAL), nk.call(a0, 0.36, s * KAL), nk.call(a1, 0.43, s * KAL), nk.call(a1, 0.29, s * KAL), Vector3(s, 0, 0))
		var d := Vector3(0, cos(am), sin(am))
		dort.call(nk.call(a0, 0.36, -KAL), nk.call(a0, 0.36, KAL), nk.call(a1, 0.43, KAL), nk.call(a1, 0.43, -KAL), d)      # dişin sırtı
		dort.call(nk.call(a1, 0.36, -KAL), nk.call(a1, 0.36, KAL), nk.call(a1, 0.43, KAL), nk.call(a1, 0.43, -KAL), Vector3(0, -sin(a1), cos(a1)))      # dişin alnı
		dort.call(nk.call(a0, 0.29, -KAL), nk.call(a0, 0.29, KAL), nk.call(a1, 0.29, KAL), nk.call(a1, 0.29, -KAL), -d)      # çemberin içi
	for i in 4:      # kollar
		var a := TAU * i / 4.0 + 0.3
		_demir(st, [nk.call(a, 0.05, 0.0), nk.call(a, 0.18, 0.0), nk.call(a, 0.31, 0.0)], func(_t: float) -> float: return 0.026)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("423e3a"))
	mi.position = pos
	parent.add_child(mi)
	Props.cyl(parent, 0.085, 0.13, pos, Color("35312d"), Vector3(0, 0, 90), 12)


## Tamburdaki zincir sarımı: halkaların yan yana sırtları (tek çoklu ağ; tamburun yerelinde, eksen Y)
func _sarim(parent: Node3D, r: float, boy: float) -> void:
	# gerçek halkalı zincir, tambura sarmal dolanır (düz gri körük hortumu gibi görünüyordu)
	var yol: Array = []
	var tur := int(boy / 0.068)
	for i in tur * 14 + 1:
		var a := TAU * i / 14.0
		yol.append(Vector3(cos(a) * (r + 0.035), -boy * 0.5 + 0.05 + (boy - 0.1) * i / (tur * 14.0), sin(a) * (r + 0.035)))
	var z := Stage.chain(parent, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.072, Color("37332f"), 0.22)
	Stage.chain_to(z, yol)


## Zincirleri namlunun kuşaklarına göre yeniden çiz (namlu her kalktığında)
func update_chains() -> void:
	if askilar.is_empty():
		for bz: float in [BAND_Z, -BAND_Z]:
			askilar.append(_aski(bz))
	var bands := [askilar[0].to_global(Vector3(0, KANCA_GOZ, 0)), askilar[1].to_global(Vector3(0, KANCA_GOZ, 0))]
	# gun π döndüğü için yerel +z dünyada −z: arka kuşak bands[0]
	for s in 2:
		var zs := -1.0 if s == 0 else 1.0
		var band: Vector3 = bands[s]
		var pul := Vector3(0, BEAM_Y - 0.3, zs * BAND_Z)
		var end := Vector3(0, BEAM_Y - 0.3, zs * (PIT_HZ + 0.6))
		var wp: Vector3 = (WIND_REAR if s == 0 else WIND_FRONT) + Vector3(0, 1.05, 0)
		Stage.chain_to(chains[s * 3], [band, pul])
		Stage.chain_to(chains[s * 3 + 1], Stage.sag_points(pul, end, 0.04, 6))
		Stage.chain_to(chains[s * 3 + 2], Stage.sag_points(end, wp, 0.06, 8))


## Yükün askısı: namluyu (kalıp dururken kalıbı) alttan saran zincir ilmek, iki ucu bir halkada, halka çengelde. Eskiden
## zincir namlunun sırtında boşta bitiyordu. Namluyla birlikte kalkar; `chains`e de girer (kızakta hepsi birden çözülür).
const KANCA_GOZ := 0.47      # askı kökünden (halkanın ortası) çengelin gözüne

var askilar: Array[Node3D] = []


func _aski(bz: float) -> Node3D:
	var ilmek := Stage.chain(gun, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.085, Color("35312f"), 0.2)
	ilmek.set_meta("bz", bz)
	chains.append(ilmek)
	var kok := Node3D.new()
	ilmek.add_child(kok)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Halka (dikine, çengelin ağzına oturur), çengel (gözden iner, kıvrılır, ucu incelir), üstte göz
	var hal: Array = []
	for i in 17:
		var a := TAU * i / 16.0
		hal.append(Vector3(0, sin(a) * 0.12, cos(a) * 0.085))
	_demir(st, hal, func(_t: float) -> float: return 0.02)
	var cen: Array = [Vector3(0, 0.42, 0), Vector3(0, 0.36, 0), Vector3(-0.02, 0.31, 0), Vector3(-0.07, 0.265, 0)]
	for i in 14:
		var a := deg_to_rad(150.0 + i * 19.0)
		cen.append(Vector3(cos(a) * 0.105, 0.2 + sin(a) * 0.105, 0))
	cen.append(Vector3(0.135, 0.29, 0))
	_demir(st, cen, func(t: float) -> float: return lerpf(0.026, 0.04, smoothstep(0.1, 0.5, t)) * (1.0 - 0.75 * smoothstep(0.72, 1.0, t)))
	var goz: Array = []
	for i in 13:
		var a := TAU * i / 12.0
		goz.append(Vector3(sin(a) * 0.055, KANCA_GOZ - 0.01 + cos(a) * 0.055, 0))
	_demir(st, goz, func(_t: float) -> float: return 0.018)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("3b3532"))
	mi.rotation.y = 0.5
	kok.add_child(mi)
	_aski_boy(ilmek, kok)
	return kok


## İlmeğin boyu: kalıp dururken kilin, kırılınca tuncun çevresinden geçer
func _aski_boy(ilmek: MultiMeshInstance3D, kok: Node3D) -> void:
	var bz: float = ilmek.get_meta("bz")
	var kil := false
	for c in clay:
		if c != null and is_instance_valid(c) and absf(c.position.z - bz) < 0.7:
			kil = true
	var r := BARREL_R + (0.36 if kil else 0.09)
	var d := r + 0.78
	kok.position = Vector3(0, d + 0.1, bz)
	var teg := acos(r / d)
	var yol: Array = [Vector3(0.03, d, bz)]
	for i in 25:
		var a := lerpf(teg, TAU - teg, i / 24.0)
		yol.append(Vector3(sin(a) * r, cos(a) * r, bz))
	yol.append(Vector3(-0.03, d, bz))
	Stage.chain_to(ilmek, yol)


## Dövme demir çubuk: yol boyunca kalınlığı değişen yuvarlak boru
func _demir(st: SurfaceTool, yol: Array, kal: Callable) -> void:
	const N := 8
	var onceki: Array = []
	var yan := Vector3.ZERO
	for i in yol.size():
		var t: Vector3 = ((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)).normalized()
		if yan == Vector3.ZERO:
			yan = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.UP).normalized()
		yan = (yan - t * yan.dot(t)).normalized()
		var dik := t.cross(yan)
		var r: float = kal.call(float(i) / (yol.size() - 1))
		var hal: Array = []
		for k in N:
			var a := TAU * k / N
			var n := yan * cos(a) + dik * sin(a)
			hal.append([(yol[i] as Vector3) + n * r, n])
		if not onceki.is_empty():
			for k in N:
				var k2 := (k + 1) % N
				for v: Array in [onceki[k], hal[k], hal[k2], onceki[k], hal[k2], onceki[k2]]:
					st.set_normal(v[1])
					st.add_vertex(v[0])
		onceki = hal


# ---------------------------------------------------------------- namlu

func _gun() -> void:
	gun = Node3D.new()
	gun.name = "Shahi"
	add_child(gun)
	gun.position = Vector3(0, PIT_Y + 0.1 + BARREL_R, 0)
	pivot = Node3D.new()
	pivot.name = "Pivot"
	gun.add_child(pivot)
	# Namlu (yerel −z ağız): gövde, ağız halkası, kuşaklar, kuyruk
	var body := Props.cyl(pivot, BARREL_R, BARREL_LEN, Vector3.ZERO, C_BRONZE, Vector3(90, 0, 0), 16)
	body.name = "Body"
	Props.cyl(pivot, BARREL_R * 1.18, 0.5, Vector3(0, 0, -BARREL_LEN * 0.5 + 0.25), C_BRONZE.darkened(0.12), Vector3(90, 0, 0), 16)
	Props.cyl(pivot, BARREL_R * 0.62, 0.06, Vector3(0, 0, -BARREL_LEN * 0.5 - 0.02), Color("1a1410"), Vector3(90, 0, 0), 14)
	for z: float in [-BAND_Z, BAND_Z, 0.0]:
		Props.cyl(pivot, BARREL_R * 1.08, 0.18, Vector3(0, 0, z), C_BRONZE.darkened(0.2), Vector3(90, 0, 0), 16)
	Props.ball(pivot, BARREL_R * 0.95, Vector3(0, 0, BARREL_LEN * 0.5), C_BRONZE.darkened(0.1), Vector3(1, 1, 0.5), 12)
	# Şahi'nin kendi namlu modeli (28o, 35o ve ordugâhla aynı top), aynı kutuda: düz sarı silindirdi
	preload("res://scripts/level/namlu_ici.gd").koy(EsyaModel.degistir(pivot, "esya_bombard_namlu", {"e": [Vector3(-1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "y": "merkez"}))
	muzzle = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, 0, -BARREL_LEN * 0.5 - 0.05)
	pivot.add_child(muzzle)
	touch_hole = Node3D.new()
	touch_hole.position = Vector3(0, BARREL_R + 0.02, BARREL_LEN * 0.5 - 0.7)
	pivot.add_child(touch_hole)
	Props.cyl(pivot, 0.05, 0.04, touch_hole.position, Color("1a1410"), Vector3.ZERO, 8)
	nicks = Node3D.new()
	pivot.add_child(nicks)
	# Namlu katı (içinden yürünüyordu); gülle yolu kendi topuna takılmaz
	var nk := CapsuleShape3D.new()
	nk.radius = BARREL_R + 0.04
	nk.height = BARREL_LEN + 0.7
	_kati(pivot, [[nk, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.1))]])
	gun.rotation.y = PI
	# Kil gömlek: 12 parça (üst yarı ve yanlar), altında tunç
	for i in 12:
		var z := -BARREL_LEN * 0.5 + 0.35 + (i % 6) * (BARREL_LEN - 0.7) / 5.0
		var ang := -0.92 if i < 6 else 0.92
		clay.append(_kil_kabuk(ang, 0.6, 1.36, 0.3, z, C_CLAY.darkened(0.06 * ((i * 7) % 3)), 50 + i))
	# Üst sırt
	for k in 3:
		clay.append(_kil_kabuk(0.0, 0.33, 2.44, 0.33, -BARREL_LEN * 0.5 + 1.2 + k * 2.4, C_CLAY.darkened(0.1), 70 + k))
	# Kızak: çukurun üstünden sürülecek iki kiriş ve traversler (başta çukurun yanında)
	sled = Node3D.new()
	add_child(sled)
	sled.position = Vector3(-6.5, 0, 0)
	var kk: Array = []
	var kal: Array = []
	var agac: Array = []
	var ip: Array = []
	var dem := SurfaceTool.new()
	dem.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-0.75, 0.75]:
		kal.append([Vector3(0.34, 0.32, 9.2), Vector3(sx, SLED_Y - 0.16, 0), C_TOMRUK.darkened(0.06 if sx < 0.0 else 0.0)])
		for z: float in [-4.45, -2.7, 0.0, 2.7, 4.45]:
			_kusak(dem, Vector3(sx, SLED_Y - 0.16, z), 0.175, 0.166, 0.07)
		var ks := BoxShape3D.new()
		ks.size = Vector3(0.34, 0.32, 9.2)
		kk.append([ks, Transform3D(Basis.IDENTITY, Vector3(sx, SLED_Y - 0.16, 0))])
	_kati(sled, kk)
	for k in 5:
		var z := -3.6 + k * 1.8
		agac.append([Vector3(-1.13, 0.1, z), Vector3(1.13, 0.1, z), 0.155])
		for sx: float in [-0.75, 0.75]:      # kiriş traverse çapraz halatla bağlı
			var p: Array = []
			for t in 4:
				var u := -0.03 + 0.02 * t
				var c := 1.0 if t % 2 == 0 else -1.0
				for q: Array in [[-0.21, 0.0, -0.2], [-0.19, 0.2, -0.19], [-0.17, 0.337, -0.17], [0.0, 0.341, 0.0], [0.17, 0.337, 0.17], [0.19, 0.2, 0.19], [0.21, 0.0, 0.2], [0.0, -0.1, 0.2 * c]]:
					p.append(Vector3(sx + q[0], q[1], z + float(q[2]) * c + u * 1.6))
			ip.append([p, 0.019])
	Mutfak.direkler(sled, agac, C_TOMRUK.lightened(0.08), 3423)
	Mutfak.kalaslar(sled, kal)
	_demir_ag(sled, dem)
	_ip_baglari(sled, ip)
	update_chains()


func _kati(p: Node3D, l: Array) -> void:
	var b := StaticBody3D.new()
	b.set_meta("ball_through", true)
	b.set_meta("no_climb", true)
	p.add_child(b)
	for s: Array in l:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		b.add_child(cs)


## Kil kalıbın bir parçası: namluyu saran kavisli, kalın, pütürlü kabuk; yüzünde ateşte açılmış çatlaklar ve saman kırığı izleri,
## kenarı kırık. Düğümün kökü parçanın ortası, +Y dışa bakar (kırma ve düşme kodu onu taşır). Eskiden ağaç damarlı düz kutuydu.
func _kil_kabuk(ang: float, yari: float, boy: float, kal: float, z: float, renk: Color, tohum: int) -> MeshInstance3D:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.0
	var ct := FastNoiseLite.new()
	ct.seed = tohum + 5
	ct.noise_type = FastNoiseLite.TYPE_CELLULAR
	ct.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	ct.frequency = 1.0
	var R := BARREL_R + 0.02
	var or_ := R + kal * 0.5
	var NU := 15
	var NV := maxi(12, int(boy / 0.075))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NV + 1:
		for i in NU + 1:
			var u := lerpf(-1.0, 1.0, float(i) / NU)
			var v := lerpf(-1.0, 1.0, float(j) / NV)
			var ic := i == 0 or i == NU or j == 0 or j == NV      # en dış sıra: kabuğun kırık alnı, içe iner
			var kir := nz.get_noise_2d(v * 5.0 + 9.0, signf(u) * 7.0) * 0.1 * absf(u) + nz.get_noise_2d(u * 5.0 - 3.0, signf(v) * 11.0) * 0.07 * absf(v)
			var a := u * yari * (1.0 + kir * (1.0 if absf(u) > 0.8 else 0.4))
			var zz := v * boy * 0.5 * (1.0 + kir * (0.8 if absf(v) > 0.8 else 0.2))
			var c := ct.get_noise_2d(a * R * 3.4, zz * 3.4) + 1.0      # 0: çatlak
			var cat := 1.0 - smoothstep(0.02, 0.13, c)
			var h := kal + nz.get_noise_2d(a * 5.0, zz * 4.2) * 0.05 + nz.get_noise_2d(a * 17.0, zz * 15.0) * 0.014 - cat * 0.045
			h *= 1.0 - 0.28 * maxf(smoothstep(0.72, 1.0, absf(u)), smoothstep(0.86, 1.0, absf(v)))
			if ic:
				h = -0.02
			var rr := R + h
			var saman := 1.0 if nz.get_noise_2d(a * 60.0, zz * 23.0) > 0.42 else 0.0
			var k := renk.lightened(0.14 * maxf(nz.get_noise_2d(a * 3.0, zz * 3.0 + 4.0), 0.0)).darkened(0.22 * maxf(-nz.get_noise_2d(a * 3.0, zz * 3.0 + 4.0), 0.0))
			k = k.lerp(Color("b89a62"), saman * 0.4).darkened(cat * 0.5)
			# alttaki ateşin isi: aşağıya doğru kararır
			k = k.darkened(0.25 * smoothstep(0.6, 1.5, absf(ang + a)))
			st.set_color(k.darkened(0.45) if ic else k)
			st.add_vertex(Vector3(sin(a) * rr, cos(a) * rr - or_, zz))
	for j in NV:
		for i in NU:
			var q := j * (NU + 1) + i
			for t: int in [q, q + NU + 1, q + 1, q + 1, q + NU + 1, q + NU + 2]:
				st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Moloz.tas_mat().duplicate() as StandardMaterial3D
	m.next_pass = null
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.set_meta("no_bake", true)
	pivot.add_child(mi)
	mi.position = Vector3(sin(ang) * or_, cos(ang) * or_, z)
	mi.rotation.z = -ang
	return mi


## Kil parçasını kopar: parça çukura yuvarlanır, altta tunç parlar ve buhar tüter
func break_clay(i: int) -> void:
	if i < 0 or i >= clay.size() or not is_instance_valid(clay[i]):
		return
	var c := clay[i]
	var gp := c.global_position
	c.reparent(self)
	c.global_position = gp
	var dir := Vector3(randf_range(-1.0, 1.0), 0, randf_range(-0.3, 0.3)).normalized()
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", gp + dir * 0.8 + Vector3(0, 0.3, 0), 0.18)
	var land := Vector3(gp.x + dir.x * 1.4, 0, gp.z + dir.z)
	land.y = floor_y(land.x, land.z)
	tw.tween_property(c, "global_position", land + Vector3(0, 0.15, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(c, "rotation", c.rotation + Vector3(randf_range(1, 3), 0, randf_range(1, 3)), 0.45)
	# 4. tur: yere değince kalıp tek dev düz levha (0,9x1,25 m) olarak kalmaz: 3-4 küçük, kalın, düzensiz parçaya
	# ayrılır; parçalar yarı gömülü, üstlerinde kar serpintisi (eskiden karın ortasında sert kenarlı açık kahve çokgen)
	tw.tween_callback(func(): _shatter(c, land))
	clay[i] = null
	for a in askilar:      # kil düşünce ilmek tunca oturur
		_aski_boy(a.get_parent(), a)
	update_chains()
	Vfx.dust(self, gp, 0.35)
	Vfx.steam(self, gp + Vector3(0, 0.1, 0), false, 3.0)
	Audio.sfx("comlek", 0.5, 0.90)


func _shatter(c: Node3D, at: Vector3) -> void:
	if is_instance_valid(c):
		c.visible = false
	var g := Node3D.new()
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 131.0 + at.z * 17.0)
	var n := 3 + rng.randi() % 2
	for k in n:
		var r := rng.randf_range(0.1, 0.22)
		var off := Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
		var p := at + off
		p.y = floor_y(p.x, p.z) + r * 0.12
		var b := Props.ball(g, r, p, C_CLAY.darkened(rng.randf_range(0.0, 0.18)), Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(0.5, 0.8), rng.randf_range(0.8, 1.3)), 6)
		b.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		if k < 2:
			Props.ball(g, r * 0.55, p + Vector3(0, r * 0.45, 0), C_SNOW, Vector3(1.3, 0.35, 1.1), 5)
	Props.bake_static(g, g.get_children())


## Tunçta çentik: parlak çizik
func add_nick(local_z: float) -> void:
	var n := Props.box(nicks, Vector3(0.05, 0.02, 0.35), Vector3(randf_range(-0.2, 0.2), BARREL_R + 0.005, local_z), Color("ffe8a8"),
		Vector3(0, randf_range(-40, 40), 0), 0.8)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- fırınlar, oluk, ateş

func _furnaces() -> void:
	# G26b (DÜZELTME 12): iki özdeş tuğla ocak yerine bir döküm ocağı `urban_firin` (5 × 6 m, bacalı, iki körüklü; ağzı +z,
	# avluya) ve bir döküm çukuru/kalıbı `urban_kalip` (5 × 5 m iskele), gerçek ölçüde; çarpışma model ayak izinde. Duman
	# bacanın ucundan; kömür yığınları aynı.
	if GModel.acik() and GModel.var_mi("urban_firin") and GModel.var_mi("urban_kalip"):
		var fp := FURNACE + Vector3(-0.5, 0, -1.5)
		fp.y = ground_y(fp.x, fp.z)
		var hf := GModel.gercek_hedef("urban_firin", {"on": "+x", "kat": "tas"})
		GModel.koy(self, "urban_firin", fp, 180.0, hf)
		var fb := Props.solid(self, Vector3(6.6, 3.0, 3.4), fp + Vector3(0, 1.5, 0), Color.WHITE)
		fb.get_child(0).visible = false
		fb.set_meta("no_climb", true)
		var u: Array = GModel.ust("urban_firin", hf)
		var tepe: Vector3 = u[1]
		Scenery.smoke_column(self, fp + Vector3(-tepe.x, tepe.y, -tepe.z))
		var kp0 := FURNACE + Vector3(7.5, 0, 0)
		kp0.y = ground_y(kp0.x, kp0.z)
		GModel.koy(self, "urban_kalip", kp0, 0.0, GModel.gercek_hedef("urban_kalip", {"on": "-z", "kat": "ahsap"}))
		var kb2 := Props.solid(self, Vector3(4.4, 3.0, 4.6), kp0 + Vector3(0, 1.5, 0), Color.WHITE)
		kb2.get_child(0).visible = false
		kb2.set_meta("no_climb", true)
		_komur()
		return
	for k in 2:
		var p := FURNACE + Vector3(k * 5.0, 0, 0)
		var f := Props.cyl(self, 1.6, 3.2, p + Vector3(0, 1.6, 0), C_BRICK, Vector3.ZERO, 10, 1.1)
		Props.set_pattern(f, C_BRICK, "brick")
		Props.make_solid(f)
		# G26: tuğla döküm ocağı modeli (ağzı +z, bacalı); çarpışma bugünkü silindir. Duman bacanın ucundan.
		var oc := GModel.koy(self, "edirne_dokum_ocagi", p, 180.0, {"on": "+x", "ayak": Vector2(3.0, 3.3), "boy": 5.2, "kat": "tas"})
		f.visible = oc == null
		if oc == null:
			Props.box(self, Vector3(0.8, 0.9, 0.3), p + Vector3(0, 0.6, 1.5), Color("1a1410"))
		Scenery.smoke_column(self, p + Vector3(0, 5.0 if oc != null else 3.4, 0))
		# Körük
		var kb := Props.box(self, Vector3(0.9, 0.3, 1.4), p + Vector3(1.9, 0.4, 0.4), Color("5a3e2a"), Vector3(0, 30, 10))
		Props.make_solid(kb)
		if GModel.koy(self, "edirne_korukler", p + Vector3(2.05, 0, 0.5), -60.0, {"ayak": Vector2(1.5, 0.9), "boy": 1.3, "kat": "ahsap"}) != null:
			kb.visible = false
	_komur()


func _komur() -> void:
	# Kömür yığınları
	for k in 3:
		var kp := FURNACE + Vector3(-3.0 + k * 1.2, 0.0, 3.4)
		var kt := Props.ball(self, 1.1, kp, Color("2a2626"), Vector3(1.2, 0.6, 1.0), 7)
		Props.make_solid(kt)
		kt.visible = false
	# Odun kömürü: alçak öbek üstünde irili ufaklı yanmış dal parçaları, çevresi kurumlu (altıgen lacivert kayalardı, dibinde kara tepsi)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3470
	var dal: Array = []
	var kurum: Array = []
	for k in 3:
		var kp := FURNACE + Vector3(-3.0 + k * 1.2, 0.0, 3.4)
		kp.y = ground_y(kp.x, kp.z)
		var r: float = [1.15, 0.95, 1.05][k]
		# Kömür tozu: eteği incelerek kara karışan taneli yığın (köşeli kesik kenarlı kahverengi örtü gibiydi)
		var R := r * 1.32
		var Y := 0.78 + 0.12 * (k % 2)
		Kit.kum_yigini(self, kp + Vector3(0, 0.01, 0), R, Y, Color("1d1a18"), 3471 + k)
		var ka := float((3471 + k) % 7) * 0.9
		kurum.append([kp + Vector3(0, 0.03, 0), Vector2(r * 3.6, r * 3.1), Color(0.09, 0.08, 0.075, 0.72), 40.0 * k])
		for i in 85:
			var a := rn.randf() * TAU
			var u := sqrt(rn.randf()) * 1.18
			var q := kp + Vector3(cos(a) * u * r, 0, sin(a) * u * r)
			# yığının yüzü (Kit.kum_yigini ile aynı eğri; kazılan yanı çukur)
			var uu := minf(u * r / R, 1.0)
			var oy := (Vector2(cos(a), sin(a)) * uu - Vector2(cos(ka), sin(ka)) * 0.52).length() / 0.34
			var yk := Y * (0.5 * (1.0 - smoothstep(0.0, 1.0, uu)) + 0.5 * pow(1.0 - uu, 1.5) - 0.3 * exp(-oy * oy * 1.6) * (1.0 - smoothstep(0.75, 1.0, uu))) - 0.02
			var yon := Vector3(rn.randf_range(-1, 1), rn.randf_range(-0.35, 0.45), rn.randf_range(-1, 1)).normalized()
			var b := rn.randf_range(0.06, 0.2) * (1.0 if u < 1.0 else 0.6)
			dal.append([q + Vector3(0, yk + 0.02, 0) - yon * b, q + Vector3(0, yk + 0.05, 0) + yon * b, rn.randf_range(0.022, 0.055)])
	Kit.lekeler(self, kurum)
	Mutfak.direkler(self, dal, Color("1f1c1b"), 3475)


func _chute() -> void:
	var top := CHUTE_TOP + Vector3(0, ground_y(CHUTE_TOP.x, CHUTE_TOP.z) + CHUTE_UST, 0)
	var bot := CHUTE_BOT + Vector3(0, ground_y(CHUTE_BOT.x, CHUTE_BOT.z) + 0.55, 0)
	var len := top.distance_to(bot)
	var pitch := rad_to_deg(atan2(top.y - bot.y, bot.z - top.z))
	var mid := (top + bot) * 0.5
	# Oluk katı (yokuşun altından/içinden geçilmesin)
	# Eğim ters verilmişti: oluğun aşağı ucu yukarı kalkıyor, gülle tahtaların içinden geçiyordu
	_gizli_kati(Vector3(0.9, 0.08, len), mid, Vector3(pitch, 0, 0))
	for sx: float in [-0.45, 0.45]:
		_gizli_kati(Vector3(0.08, 0.28, len), mid + Vector3(sx, 0.12, 0), Vector3(pitch, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3421
	# Oluk: üç uzun taban tahtası, iki yan tahta (ekli), altında kuşaklar
	var eg := Basis.from_euler(Vector3(deg_to_rad(pitch), 0, 0))
	var ol: Array = []
	for b in 4:
		var L := len / 4.0
		var zo := -len * 0.5 + (b + 0.5) * L
		for i in 3:
			ol.append([Vector3(0.285, 0.06, L - 0.012), mid + eg * Vector3((i - 1) * 0.295, 0.0, zo + rng.randf_range(-0.03, 0.03)), C_WOOD.lightened(rng.randf_range(0.02, 0.2)), eg])
		for sx: float in [-0.46, 0.46]:
			ol.append([Vector3(0.07, 0.3 + rng.randf_range(-0.02, 0.03), L - 0.01), mid + eg * Vector3(sx, 0.12, zo), C_WOOD.darkened(rng.randf_range(0.0, 0.2)), eg])
	Mutfak.kalaslar(self, ol)
	# Sehpalar: açık bacaklı, çapraz bağlı yuvarlak direkler
	var sh: Array = []
	for k in 5:
		var p := top.lerp(bot, (k + 0.5) / 5.0)
		var gy := ground_y(p.x, p.z)
		var ust := p.y - 0.1
		var ac := 0.12 + (ust - gy) * 0.16
		for sx: float in [-1.0, 1.0]:
			sh.append([Vector3(p.x + sx * (0.4 + ac), gy - 0.15, p.z), Vector3(p.x + sx * 0.36, ust + 0.02, p.z), 0.062])
		sh.append([Vector3(p.x - 0.62, ust - 0.04, p.z), Vector3(p.x + 0.62, ust - 0.04, p.z), 0.055])
		if ust - gy > 1.0:
			sh.append([Vector3(p.x - 0.4 - ac * 0.7, gy + (ust - gy) * 0.22, p.z + 0.07), Vector3(p.x + 0.4 + ac * 0.25, gy + (ust - gy) * 0.8, p.z + 0.07), 0.04])
	# Tezgâhtan oluğun ağzına iki kızak kütüğü: gülle manivelayla bunların üstünden çıkarılır
	for sx: float in [-0.24, 0.24]:
		sh.append([Vector3(top.x + sx, ground_y(top.x, CHUTE_TOP.z - 1.35) + 0.6, CHUTE_TOP.z - 1.35), Vector3(top.x + sx, top.y + 0.02, CHUTE_TOP.z + 0.1), 0.075])
	Mutfak.direkler(self, sh, Color("6e5236"), 61)
	# Taşçı tezgâhı: kalın kalaslı alçak sehpa, üstünde yontulan gülle; yanında yontulmuşlar, ham taş blokları, yonga
	var bench := CHUTE_TOP + Vector3(0, ground_y(CHUTE_TOP.x, CHUTE_TOP.z), -2.0)
	_gizli_kati(Vector3(2.6, 0.62, 1.4), bench + Vector3(0, 0.31, 0))
	var tz: Array = []
	for i in 4:
		tz.append([Vector3(2.6 + rng.randf_range(-0.08, 0.1), 0.11, 0.33), bench + Vector3(rng.randf_range(-0.04, 0.04), 0.565, -0.51 + i * 0.34), C_WOOD.lightened(rng.randf_range(0.0, 0.18)), Vector3(0, rng.randf_range(-0.5, 0.5), 0)])
	Mutfak.kalaslar(self, tz)
	var ba: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			ba.append([bench + Vector3(sx * 1.12, -0.12, sz * 0.56), bench + Vector3(sx * 1.0, 0.52, sz * 0.46), 0.075])
		ba.append([bench + Vector3(sx * 1.06, 0.2, -0.6), bench + Vector3(sx * 1.06, 0.2, 0.6), 0.045])
	Mutfak.direkler(self, ba, Color("5e452e"), 62)
	is_gulle = bench + Vector3(0.78, 0.62 + 0.3, 0.3)
	_gulle(0.31, is_gulle)
	for k in 4:
		_gulle(0.32, bench + Vector3(-1.75 - (k % 2) * 0.72, 0.31, -0.6 + (k / 2) * 0.72), true)
	_gizli_kati(Vector3(3.0, 1.1, 2.0), bench + Vector3(3.8, 0.5, -0.6))    # taşçının (x +1,6) yanında, içinde değil
	var mermer := Color("bdb8ac")
	Kit.yontma(self, [[bench + Vector3(3.05, -0.06, -0.5), Vector3(1.35, 0.78, 1.25), 4.0, mermer], [bench + Vector3(4.55, -0.06, -0.75), Vector3(1.3, 0.7, 1.45), -7.0, mermer.darkened(0.1)],
		[bench + Vector3(3.7, 0.7, -0.6), Vector3(1.2, 0.55, 1.0), 13.0, mermer.lightened(0.06)], [bench + Vector3(4.5, -0.05, 0.62), Vector3(0.75, 0.46, 0.6), 31.0, mermer.darkened(0.05)]], false, "Tas_HamBlok")
	var yg: Array = []
	for i in 60:
		var a := rng.randf() * TAU
		var q := sqrt(rng.randf()) * 1.5
		var yp := bench + Vector3(1.5 + cos(a) * q, 0, 0.35 + sin(a) * q * 0.8)
		yp.y = ground_y(yp.x, yp.z)
		yg.append([yp, rng.randf_range(0.03, 0.1), false])
	Moloz.serp(self, yg, rng, "Tas_Yonga")
	# Takoz (ağaç kama) ve çember kalıp: iki dikme arasında demir halka
	chock = Node3D.new()
	add_child(chock)
	chock.position = CHUTE_BOT + Vector3(0, ground_y(CHUTE_BOT.x, CHUTE_BOT.z) + 0.55, 0.55)
	Props.prism(chock, Vector3(0.7, 0.25, 0.3), Vector3(0, 0.12, 0), C_WOOD.darkened(0.25))
	EsyaModel.k38_el(chock, "takoz", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.128, 0)))      # yontulmuş meşe kama (düz kahverengi kutuydu); ince ucu gelen güllenin altına bakar
	var rp := RING + Vector3(0, ground_y(RING.x, RING.z), 0)
	var kd: Array = []
	for sx: float in [-0.75, 0.75]:
		kd.append([rp + Vector3(sx, -0.2, 0.3), rp + Vector3(sx, 1.62, 0.3), 0.07])
		kd.append([rp + Vector3(sx * 1.05, 0.0, 0.95), rp + Vector3(sx, 1.05, 0.32), 0.045])
		kd.append([rp + Vector3(sx, 0.95, 0.3), rp + Vector3(signf(sx) * 0.44, 0.95, 0.3), 0.04])
	kd.append([rp + Vector3(-0.9, 1.52, 0.3), rp + Vector3(0.9, 1.52, 0.3), 0.055])
	Mutfak.direkler(self, kd, Color("6e5236"), 63)
	Props.ring(self, 0.38, 0.45, rp + Vector3(0, 0.95, 0.3), Color("4a4846"), Vector3(90, 0, 0))
	# Kabul arabası (kağnı) ve geri yığını
	var cp := CART + Vector3(0, ground_y(CART.x, CART.z), 0)
	if GModel.acik() and GModel.var_mi("kagni2") and GModel.koy(self, "kagni2", cp, 0.0, {"uyum": "olcek", "olcek": 3.5, "on": "-z", "gomme": 0.0, "kat": "ahsap"}) != null:
		_gizli_kati(Vector3(1.6, 0.95, 2.4), cp + Vector3(0, 0.48, 0))
	else:
		Props.make_solid(Props.box(self, Vector3(1.6, 0.5, 2.4), cp + Vector3(0, 0.7, 0), C_WOOD))
	for k in 2:      # sabahtan yüklenmiş iki gülle ("Temiz. Arabaya." denirken araba bomboştu)
		_gulle(0.34, cp + Vector3(0.0, 1.08, 0.42 - k * 0.76))
	for k in 3:
		_gulle(0.3, REJECT + Vector3(-0.4 + (k % 2) * 0.66, ground_y(REJECT.x, REJECT.z) + 0.28, 0.35 * k), true)
	# İşçilerin ateşi (yamaç dibinde): karın üstünde alçak yanar; yanında közden alınmış çorba kazanı, odun
	var fp := FIRE + Vector3(0, ground_y(FIRE.x, FIRE.z), 0)
	var fl := Night.campfire(self, fp, 0.8)
	fl.light_energy = 0.32           # gündüz: karı pembeye, gömlekleri beyaza patlatıyordu
	fl.omni_range = 4.0
	fl.set_meta("base", 0.32)
	for c in fl.get_parent().get_children():      # hale gece içindir: gündüz yalnız alevin dibinde
		if c is MeshInstance3D and (c as MeshInstance3D).mesh == Flame.glow_mesh():
			(c as MeshInstance3D).scale *= 0.4
	if Mutfak.kazan(self, fp + Vector3(1.15, 0, 0.75), 0.62, 20.0, {"ates": false, "ayak": 0.14, "icerik": Color("a8763a")}) == null:
		Props.cyl(self, 0.35, 0.6, fp + Vector3(1.15, 0.3, 0.75), Color("3a3a3e"), Vector3.ZERO, 8)
	var od: Array = []
	for i in 9:
		var s := (i % 5) * 0.17 - 0.3 + (0.08 if i > 4 else 0.0)
		od.append([fp + Vector3(-1.5 + s * 0.4, 0.08 + (i / 5) * 0.14, 1.1 + s), fp + Vector3(-0.85 + s * 0.4, 0.09 + (i / 5) * 0.14, 1.65 + s * 0.8), 0.07])
	Mutfak.direkler(self, od, Color("7a5c3e"), 64)


var is_gulle := Vector3.ZERO       # taşçının tezgâhta yonttuğu gülle


func _gulle(r: float, pos: Vector3, kati := false) -> void:
	var g := Props.ball(self, r, pos, Color("b8b4aa"), Vector3.ONE, 12)
	if kati:
		Props.make_solid(g)
	EsyaModel.gulle(g)      # model ağın yerine geçer (g kalkar): katılık önce kurulur


func chute_top() -> Vector3:
	return CHUTE_TOP + Vector3(0, ground_y(CHUTE_TOP.x, CHUTE_TOP.z) + CHUTE_UST + 0.32, 0)


func chute_bot() -> Vector3:
	return CHUTE_BOT + Vector3(0, ground_y(CHUTE_BOT.x, CHUTE_BOT.z) + 0.55 + 0.32, 0)


# ---------------------------------------------------------------- kızak yamacı, saha, ip

static var _buz_mat: ShaderMaterial


## Donmuş su: koyu mavi gri, parlak; dallanan ak çatlaklar, rüzgârın sürdüğü ince kar; kenarı (köşe saydamlığı) karda erir.
## Eskiden birikinti kardan ayırt edilmiyordu, oyuncu düz karda sebepsiz kayıyordu.
static func _buz() -> ShaderMaterial:
	if _buz_mat:
		return _buz_mat
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
varying vec2 w;
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i).x, h2(i + vec2(1.0, 0.0)).x, f.x), mix(h2(i + vec2(0.0, 1.0)).x, h2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}
float catlak(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	vec2 mg = vec2(0.0); vec2 mr = vec2(0.0); float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)); vec2 r = g + h2(n + g) - f; float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = mg + vec2(float(i), float(j)); vec2 r = g + h2(n + g) - f;
		if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return md;
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 q = w + (vec2(gur(w * 1.7), gur(w * 1.7 + 19.0)) - 0.5) * 0.55;
	float px = fwidth(w.x) + fwidth(w.y);
	float kes = smoothstep(0.35, 0.7, gur(w * 0.45 + 7.0));
	float c1 = 1.0 - smoothstep(0.006, 0.02 + px * 0.5, catlak(q * 0.42));
	float c2 = (1.0 - smoothstep(0.004, 0.022 + px, catlak(q * 1.25 + 5.0))) * kes * 0.55;
	float der = gur(w * 0.8) * 0.6 + gur(w * 2.9) * 0.4;
	vec3 buz = mix(vec3(0.17, 0.27, 0.33), vec3(0.42, 0.55, 0.62), der);
	float kar = smoothstep(0.56, 0.74, gur(vec2(w.x * 0.55 + w.y * 0.2, w.y * 1.5)) * 0.7 + gur(w * 5.0) * 0.3);
	float ak = clamp(max(max(c1 * 0.85, c2), kar * 0.8), 0.0, 1.0);
	ALBEDO = mix(buz, vec3(0.84, 0.88, 0.92), ak);
	ROUGHNESS = mix(0.14, 0.85, ak);
	SPECULAR = 0.55;
	ALPHA = smoothstep(0.05, 0.5, COLOR.a + (gur(w * 3.1) - 0.5) * 0.35 * (1.0 - COLOR.a) * step(0.02, COLOR.a));
}
"""
	_buz_mat = ShaderMaterial.new()
	_buz_mat.shader = sh
	return _buz_mat


## sutun: [[iç kenar, ..., dış kenar] noktaları], saydam: her sıra için köşe saydamlığı; ardışık sütunlar arası örülür
func _buz_ag(sutun: Array, saydam: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m: int = saydam.size()
	for s: Array in sutun:
		for r in m:
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, 1, 1, float(saydam[r])))
			st.add_vertex(s[r])
	for k in sutun.size() - 1:
		for r in m - 1:
			var a := k * m + r
			for i: int in [a, a + 1, a + m, a + 1, a + m + 1, a + m]:
				st.add_index(i)
	var mi := MeshInstance3D.new()
	mi.name = "Buz"
	mi.mesh = st.commit()
	mi.material_override = _buz()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	add_child(mi)


func _sled_hill() -> void:
	# Birikinti: zemini izleyen buz tabakası (kayma alanıyla aynı çember), kenarı girintili
	var bz: Array = []
	for k in 49:
		var a := TAU * (k % 48) / 48.0
		var R := POND_R + 0.35 + 0.35 * sin(a * 3.0 + 0.7) + 0.2 * sin(a * 7.0 + 2.0)
		var s: Array = []
		for f: float in [0.0, 0.2, 0.4, 0.6, 0.8, 0.92, 1.0]:
			var p := POND + Vector3(cos(a), 0, sin(a)) * R * f
			p.y = ground_y(p.x, p.z) + 0.035
			s.append(p)
		bz.append(s)
	_buz_ag(bz, [1.0, 1.0, 1.0, 1.0, 1.0, 0.7, 0.0])
	# Birikintinin kenarı: buz kırıkları ve sazlar
	# Öbek öbek kuru saz: ince saplar, kimi kırılıp eğilmiş, birkaçının ucunda kahverengi başak (on tek kalın çubuktu)
	var rn := RandomNumberGenerator.new()
	rn.seed = 3406
	var sz: Array = []
	for k in 13:
		var a := TAU * (k + rn.randf_range(-0.3, 0.3)) / 13.0
		var o := POND + Vector3(cos(a), 0, sin(a)) * (POND_R + rn.randf_range(0.15, 0.7))
		for j in rn.randi_range(4, 9):
			var p := o + Vector3(rn.randf_range(-0.28, 0.28), 0, rn.randf_range(-0.28, 0.28))
			p.y = ground_y(p.x, p.z) - 0.04
			var h := rn.randf_range(0.55, 1.35)
			var eg := Vector3(rn.randf_range(-0.22, 0.22), 0, rn.randf_range(-0.22, 0.22)) * h * (2.2 if j % 5 == 4 else 1.0)
			var u := p + eg + Vector3(0, h, 0)
			sz.append([p, u, rn.randf_range(0.006, 0.011), 0.05, Color("a08c5c").darkened(rn.randf_range(0.0, 0.25))])
			if j % 3 == 0 and h > 0.9:
				sz.append([u - (u - p).normalized() * 0.02, u + (u - p).normalized() * 0.15, 0.019, 0.03, Color("5c4028")])
	Mutfak.direkler(self, sz, Color("a08c5c"), 341)


func _range() -> void:
	post = Node3D.new()
	add_child(post)
	post.position = TARGET + Vector3(0, ground_y(TARGET.x, TARGET.z), 0)
	# Hedef direği: kabuğu soyulmuş gövde, ucunda rüzgârda dalgalanan kırmızı bez (kaskatı kırmızı kutuydu); dibinde taş yığını
	Mutfak.direkler(post, [[Vector3(0, -0.4, 0), Vector3(0, 9.1, 0), 0.2]], C_WOOD.lightened(0.1), 342)
	Kumas.bayrak(post, Vector3(0.18, 8.85, 0), Vector3.RIGHT, 3.1, 2.05, Color("c0202a"), [], 12, "Hedef_Bezi")
	Kit.yontma(post, [[Vector3(0.5, -0.1, 0.2), Vector3(0.7, 0.45, 0.6), 20.0, Color("8a867c")], [Vector3(-0.45, -0.1, 0.3), Vector3(0.6, 0.4, 0.55), 70.0, Color("7c786e")],
			[Vector3(0.05, -0.1, -0.5), Vector3(0.75, 0.5, 0.55), -15.0, Color("948f84")]])
	# Sahada birkaç çit ve kazık
	var kz: Array = []
	for k in 8:
		var p := Vector3(-30.0 + k * 9.0, 0, 90.0 + (k % 3) * 20.0)
		p.y = ground_y(p.x, p.z)
		kz.append([p + Vector3(0, -0.15, 0), p + Vector3(0.05 * (k % 3 - 1), 1.2, 0.03 * (k % 2)), 0.075])
	Mutfak.direkler(self, kz, C_WOOD, 343)


func _rope_line() -> void:
	var n := 10
	var dk: Array = []
	for k in n + 1:
		var x := lerpf(ROPE_X0, ROPE_X1, float(k) / n)
		var p := Vector3(x, ground_y(x, ROPE_Z), ROPE_Z)
		rope_posts.append(p)
		dk.append([p + Vector3(0, -0.15, 0), p + Vector3(0, 1.12, 0), 0.062])
	Mutfak.direkler(self, dk, C_WOOD.lightened(0.04), 344)
	for k in n:
		_rope_segs.append(Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.02, Color("c8b080")))
		# Direk dibinde sarılı ip (volta)
		Stage.rope_wrap(self, rope_posts[k], 0.08, 0.86, 0.98, 2.0, 0.02, Color("c8b080"))


## Makara: dört ayaklı çatkı (namlu ağzının üstünde; kızakta duran topa göre). Üç ayaklıydı: ikisi kapalı çukurun dibine
## iniyor, biri namlunun tam önünden, güllenin yolundan geçiyordu
func build_hoist(at: Vector3) -> void:
	hoist = Node3D.new()
	add_child(hoist)
	hoist.position = at
	var ay: Array = []
	for a: float in [0.61, PI - 0.61, PI + 0.61, TAU - 0.61]:
		var foot := Vector3(cos(a) * 1.8, -at.y + floor_y(at.x + cos(a) * 1.8, at.z + sin(a) * 1.8), sin(a) * 1.8)
		# ayaklar tepede çatılıp biraz taşar (üçgen piramit gibi tek noktada bitiyordu)
		var ust := Vector3(0, 3.4, 0) + Vector3(cos(a + 1.7), 0, sin(a + 1.7)) * 0.09
		ay.append([foot + Vector3(0, -0.05, 0), ust + (ust - foot).normalized() * 0.32, 0.075])
	Mutfak.direkler(hoist, ay, C_WOOD.lightened(0.05), 345)
	Stage.rope_wrap(hoist, Vector3.ZERO, 0.16, 3.3, 3.48, 4.0, 0.026, Color("b89a6a"))
	Props.cyl(hoist, 0.16, 0.09, Vector3(0, 3.02, 0), Color("4a3a2a"), Vector3(0, 0, 90), 14)
	Stage.rope(hoist, Vector3(0, 3.36, 0), Vector3(0, 3.12, 0), 0.0, 0.022, Color("b89a6a"))


# ---------------------------------------------------------------- Edirne, Tunca, ağaçlar, kar

## Kışın Tunca: kurşuni, ağır akan su; ufka doğru göğün grisini alır, üstünde kıyıdan kopmuş buz parçaları iner
## (yaz denizi gibi düz mavi bir şeritti)
const NEHIR_SH := "shader_type spatial;
render_mode specular_disabled;
varying vec3 wp;
float kh(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float gn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(kh(i), kh(i + vec2(1.0, 0.0)), f.x), mix(kh(i + vec2(0.0, 1.0)), kh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = wp.xz + vec2(TIME * 0.35, 0.0);
	float px = fwidth(wp.x) + fwidth(wp.z);
	float yak = 1.0 - smoothstep(0.25, 1.6, px);
	float dal = gn(a * vec2(0.5, 1.7)) * 0.6 + gn(a * vec2(1.6, 5.0) + 7.0) * 0.4;
	float bak = 1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0);
	vec3 c = mix(vec3(0.030, 0.046, 0.048), vec3(0.30, 0.35, 0.38), clamp(pow(bak, 5.0) * 0.95 + (dal - 0.5) * 0.30 * mix(0.35, 1.0, yak), 0.0, 1.0));
	c = mix(c, vec3(0.075, 0.08, 0.062), 0.35 * gn(a * 0.07));
	float buz = gn(a * vec2(0.11, 0.2) + 31.0) * 0.55 + gn(a * vec2(0.55, 0.8)) * 0.45;
	float kiyi = smoothstep(4.0, 13.0, abs(wp.z + 96.0));      // akıntının ortasında seyrek, kıyıya yakın sık
	float par = smoothstep(0.0, 0.03 + px * 0.05, buz - 0.69 + 0.08 * kiyi);
	c = mix(c, vec3(0.60, 0.67, 0.71) * (0.85 + 0.25 * gn(a * 2.3)), par * 0.92);
	ALBEDO = c;
	ROUGHNESS = 0.6;
}
"


## Kapanan çukurun döşemesi: enine yan yana kalaslar (tek parça düz kahverengi levhaydı). Çarpışmayı bölüm kurar
## parca verilirse n parçadan yalnız o sıra döner (bölüm sıra sıra döşer)
func doseme(parca := -1, kac := 1) -> Node3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3480
	var l: Array = []
	var n := 34
	var en := (PIT_HZ * 2.0 + 0.5) / n
	for i in n:
		var kl := [Vector3(PIT_HX * 2.0 + 0.55 + rn.randf_range(-0.12, 0.12), 0.09, en - 0.012), Vector3(rn.randf_range(-0.05, 0.05), -0.047 + rn.randf_range(-0.004, 0.004), -PIT_HZ - 0.25 + (i + 0.5) * en),
				C_WOOD.lightened(rn.randf_range(0.0, 0.2)).darkened(rn.randf_range(0.0, 0.22)), Vector3(0, rn.randf_range(-0.35, 0.35), 0)]
		if parca < 0 or i * kac / n == parca:
			l.append(kl)
	var m := Mutfak.kalaslar(self, l)
	if m != null:
		m.name = "Doseme"
	return m


func _town() -> void:
	# Tunca: arkada buzlu kenarlı su
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200.0, 34.0)
	w.mesh = pm
	w.position = Vector3(0, -2.0, -96.0)
	var ns := Shader.new()
	ns.code = NEHIR_SH
	var nm := ShaderMaterial.new()
	nm.shader = ns
	w.material_override = nm
	add_child(w)
	for sz: float in [-1.0, 1.0]:
		# Kıyı buzu: suya doğru girintili çıkıntılı (cetvelle kesilmiş beyaz şeritti)
		var by: Array = []
		for k in 241:
			var x := (-600.0 + k * 5.0) * sz      # iki kıyıda da yüzü yukarı baksın
			var en := 5.0 + 1.6 * sin(x * 0.11 + sz) + 1.1 * sin(x * 0.37 + 2.0)
			by.append([Vector3(x, -1.94, -96.0 + sz * 17.5), Vector3(x, -1.94, -96.0 + sz * (17.5 - en * 0.8)), Vector3(x, -1.94, -96.0 + sz * (17.5 - en))])
		_buz_ag(by, [1.0, 1.0, 0.0])
	# Tunca kıyısında görünmez sınır: buzlu nehrin içinden (suyun altından) karşıya yürünmez
	var bank := Props.solid(self, Vector3(1200.0, 8.0, 1.0), Vector3(0, 1.0, -79.5), Color.WHITE)
	bank.get_child(0).visible = false
	bank.set_meta("no_climb", true)
	# Üç Şerefeli Cami (1438–47; 1452'de var, Selimiye değil): kubbe, dört minare (biri üç şerefeli). G26c: siluet ve ölçüler
	# aynı; düz renkli kutu/küre yerine dokulu: beden ve minare gövdeleri kesme taş ("ashlar"; şerefeler mermer), kubbeler ve
	# külahlar kurşun ("concrete": soğuk gri, levha dokusu). Uzak dekor (≥ 200 m), çarpışmasız.
	# ASCI 44: önde Eski Cami'nin (1414) modeli; Üç Şerefeli arkada, sisin içinde siluet
	var eski := GModel.koy(self, "edirne_eski_cami", Vector3(-38.0, ground_y(-38.0, -178.0), -178.0), 20.0, GModel.gercek_hedef("edirne_eski_cami", {"kat": "tas", "gomme": 0.3}), 1)
	var cami := Vector3(-120.0, 0.0, -330.0) if eski else Vector3(-60.0, 0.0, -230.0)
	Ufuk.uc_serefeli(self, cami + Vector3(0, ground_y(cami.x, cami.z), 0))
	# Yeni saray (yapımı süren): mazgallı duvar, külahlı burçlar, Cihannüma, iskeleli yarım kanat
	var saray := Vector3(140.0, 0.0, -170.0)
	Ufuk.saray(self, saray + Vector3(0, ground_y(saray.x, saray.z) - 0.5, 0))
	# Damlar ve kubbeler: şehir kümesi
	var xs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3402
	for i in 220:
		var p := Vector3(rng.randf_range(-320.0, 320.0), 0, rng.randf_range(-320.0, -135.0))
		if p.distance_to(cami) < 40.0 or (absf(p.x - saray.x) < 90.0 and absf(p.z - saray.z) < 40.0):
			continue
		p.y = ground_y(p.x, p.z)
		xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.6, 2.6)), p))
	# Edirne evleri: karlı çatılı, cumbalı ev modeli (kırmızı çatılı oyuncak kutulardı); öndekiler kıyıda sıklaşır
	var ev: Array = []
	for i in 70:
		var q := Vector3(rng.randf_range(-190.0, 190.0), 0, rng.randf_range(-186.0, -118.0))
		if q.distance_to(Vector3(-38.0, 0, -178.0)) < 34.0 or (absf(q.x - saray.x) < 90.0 and absf(q.z - saray.z) < 26.0):
			continue
		var sik := true
		for o: Transform3D in ev:
			if Vector2(o.origin.x - q.x, o.origin.z - q.z).length() < 9.5:
				sik = false
				break
		if sik:
			q.y = ground_y(q.x, q.z)
			ev.append(Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * rng.randf_range(0.85, 1.2)), q))
	# Atış yerinin iki yanında, sırtların eteğinde bağ evleri (ufukta tek dam, tek duman yoktu)
	for o: Array in [[Vector3(118.0, 0, 34.0), 0.5], [Vector3(131.0, 0, 22.0), 2.2], [Vector3(127.0, 0, 51.0), 1.2], [Vector3(146.0, 0, 40.0), 0.1], [Vector3(108.0, 0, 96.0), 1.7],
			[Vector3(122.0, 0, 110.0), 0.4], [Vector3(-112.0, 0, 52.0), 1.1], [Vector3(-125.0, 0, 64.0), 2.7], [Vector3(-121.0, 0, 39.0), 0.3], [Vector3(-139.0, 0, 50.0), 1.9]]:
		var q: Vector3 = o[0]
		q.y = ground_y(q.x, q.z) - 0.25
		ev.append(Transform3D(Basis(Vector3.UP, o[1]), q))
	for q: Vector3 in [Vector3(131.0, 0, 22.0), Vector3(122.0, 0, 110.0), Vector3(-125.0, 0, 64.0)]:
		Scenery.smoke_column(self, Vector3(q.x, ground_y(q.x, q.z) + 6.6, q.z))
	for x: Transform3D in xs:
		var ol := rng.randf_range(0.9, 1.25)
		var sik := true      # evler iç içe girmesin
		for o: Transform3D in ev:
			if Vector2(o.origin.x - x.origin.x, o.origin.z - x.origin.z).length() < 8.5:
				sik = false
				break
		if sik:
			ev.append(Transform3D(x.basis.orthonormalized().scaled(Vector3.ONE * ol), x.origin))
	if GModel.coklu(self, "edirne_edirne_evi", {"uyum": "boy", "boy": 7.0, "kat": "tas", "gomme": 0.2}, ev, false, false, "tas").is_empty():
		Scenery.scatter(self, Scenery.house_mesh(), xs, [], Scenery._vc_mat())
	for k in 8:
		var p := Vector3(rng.randf_range(-260.0, 260.0), 6.0, rng.randf_range(-300.0, -160.0))
		Scenery.smoke_column(self, p)



func _trees() -> void:
	# Sırtların eteğinde ve üstünde çıplak koruluk: ufku ağaç hattı kapatır
	var bos := [Rect2(100.0, 10.0, 56.0, 54.0), Rect2(98.0, 86.0, 34.0, 36.0), Rect2(-148.0, 28.0, 46.0, 48.0)]
	var yer := func(r: RandomNumberGenerator) -> Vector3:
		for d in 12:
			var yn := -1.0 if r.randf() < 0.5 else 1.0
			var z := r.randf_range(-48.0, 250.0)
			var q := Vector3(yn * (92.0 + 120.0 * pow(r.randf(), 1.7)), 0, z)
			if sin(z * 0.05 + yn * 1.4) + 0.6 * sin(z * 0.13 + q.x * 0.04) < -0.25:      # koru kümelenir, arası açık kalır
				continue
			var dolu := false
			for b: Rect2 in bos:
				dolu = dolu or b.has_point(Vector2(q.x, q.z))
			if not dolu:
				return q
		return Vector3(200.0, 0, 180.0)
	Kit.bahar_koru(self, 150, yer, [], func(x: float, z: float) -> float: return ground_y(x, z), [0.55, 0.45], 3404)
	# Çıplak ağaçlar (kış): gövde ve birkaç dal, dallarda kar
	var rng := RandomNumberGenerator.new()
	rng.seed = 3403
	for i in 70:
		var p := Vector3(rng.randf_range(-90.0, 90.0), 0, rng.randf_range(-70.0, 140.0))
		if absf(p.x) < 26.0 and p.z < 130.0 and p.z > -30.0:
			continue
		if Vector2(p.x - POND.x, p.z - POND.z).length() < 12.0 or (p.x > 14.0 and p.x < 42.0 and p.z > 16.0 and p.z < 70.0):
			continue
		if p.x < -14.0 and p.x > -40.0 and p.z > -30.0 and p.z < 30.0:
			continue
		p.y = ground_y(p.x, p.z)
		var h := rng.randf_range(4.0, 7.5)
		var t := Node3D.new()
		add_child(t)
		t.position = p
		var gv := Props.cyl(t, 0.18, h, Vector3(0, h * 0.5, 0), Color("3a2e26"), Vector3.ZERO, 6, 0.1)
		Props.make_solid(gv)     # gövde katı
		# G26: karlı çıplak ağaç modeli (Ocak 1453; dallar modelin); rastgele sıra aynı akar (dalların sayıları çekilir)
		# G26b: üç kış ağacı `kis_agaci_1..3` gerçek boyda (6–8 m, çeşit ±%10); dalları bembeyaz üçüncüsü yalnız uzakta (avludan
		# ≥ 60 m; katalog notu)
		var uzak := Vector2(p.x, p.z - 40.0).length() > 60.0
		var tur := (i * 7 + int(absf(p.x))) % (3 if uzak else 2)
		var ad := "kis_agaci_%d" % (tur + 1)
		var am: Node3D = null
		if GModel.var_mi(ad):
			am = GModel.koy(t, ad, Vector3.ZERO, rad_to_deg(p.x * 0.37 + p.z * 0.11), GModel.gercek_hedef(ad, {"kat": "bitki", "gomme": 0.1, "carpan": lerpf(0.9, 1.1, (h - 4.0) / 3.5)}))
		else:
			am = GModel.koy(t, "edirne_karli_agac", Vector3.ZERO, rad_to_deg(p.x * 0.37 + p.z * 0.11), {"uyum": "boy", "boy": h * 1.05, "kat": "bitki", "gomme": 0.1})
		if am != null:
			gv.visible = false
			for b in 4:
				rng.randf()
				rng.randf_range(0.5, 0.9)
			continue
		for b in 4:
			var a := rng.randf() * TAU
			var by := h * rng.randf_range(0.5, 0.9)
			var br := Props.cyl(t, 0.06, 2.2, Vector3(cos(a) * 0.8, by + 0.6, sin(a) * 0.8), Color("3a2e26"), Vector3(0, -rad_to_deg(a), 50), 5, 0.03)
			br.rotation = Vector3(0, -a, deg_to_rad(50))
			Props.box(t, Vector3(0.6, 0.06, 0.18), Vector3(cos(a) * 0.9, by + 0.9, sin(a) * 0.9), C_SNOW, Vector3(0, -rad_to_deg(a), 0))


func _snowfall() -> void:
	_snow = GPUParticles3D.new()
	_snow.amount = 900
	_snow.lifetime = 7.0
	_snow.preprocess = 6.0
	_snow.visibility_aabb = AABB(Vector3(-30, -14, -30), Vector3(60, 18, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(28.0, 0.5, 28.0)
	pm.direction = Vector3(0.2, -1, 0.1)
	pm.spread = 12.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, -0.3, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	_snow.process_material = pm
	var q := QuadMesh.new()
	# ASCI 44: tane dokusuz kareydi, göze yakın düşeni gökte beyaz kutu gibi duruyordu: kenarı yumuşak, boyu değişen pul
	q.size = Vector2(0.05, 0.05)
	pm.scale_min = 0.5
	pm.scale_max = 1.25
	var gt := GradientTexture2D.new()
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.35, Color(1, 1, 1, 0.8))
	gt.gradient = gr
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.9)
	mat.albedo_texture = gt
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # yüze değen tane erir
	mat.distance_fade_min_distance = 0.5
	mat.distance_fade_max_distance = 2.2
	q.material = mat
	_snow.draw_pass_1 = q
	add_child(_snow)


func set_snow(on: bool) -> void:
	if _snow:
		_snow.emitting = on

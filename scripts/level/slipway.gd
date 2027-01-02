class_name Slipway
extends Node3D
## Bölüm 2 sahnesi: 22 Nisan 1453 sabahı, Galata'nın arkasındaki tepelerden Haliç'e
## inen yağlı kızaklar. Low-poly tepeler, kadırga, askerler ve öküzler, dalgalı Haliç,
## karşı kıyıda tuğla bantlı surlar, kiremit çatılı şehir, Ayasofya (1453'te minaresi
## yoktu), Galata Kulesi, Haliç zinciri, bulutlar ve martılar.
##
## Yokuş "track" düğümünün içinde kuruludur: track'in yerel -Z yönü yokuş aşağıdır.
## s: yokuş boyunca metre (0 = tepe), x: şerit ekseni.

const MUTFAK := preload("res://scripts/level/mutfak.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const SLOPE_DEG := 7.0
const LENGTH := 130.0
const WIDTH := 9.0
const LANES := [-2.4, 0.0, 2.4]
const UST := 36.0               # kızağın başı yokuş yukarı bu kadar uzun: koşu s -32'den LENGTH'e, 160 m

const C_TRACK := Color("7a5b3c")
const C_LOG := Color("8a6440")
const C_SAND := Color("dcc58f")
const C_STONE := Color("d8c7a4")
const C_STONE_DARK := Color("a8916c")
const C_BRICK := Color("a4513a")
const C_ROOF := Color("b5533a")

var track: Node3D
var _capstans: Array[Node3D] = []
var ship: Node3D
var boat: Node3D
var water_y := 0.0
var obstacles: Array = []      # [{s, kind: "rope"/"log"/"block", lanes: [..], node, resolved}]
var _water: MeshInstance3D
var _env: Environment
var _fog_air := {}
var _clouds: Array = []          # [{c, puffs: [[örnek, kayma, ölçek]]}]
var _cloud_mm: MultiMeshInstance3D
var _noise := FastNoiseLite.new()
var _t := 0.0
var _tan := tan(deg_to_rad(SLOPE_DEG))
## Yüzme alanı (Bölüm 2 serbest yüzme): çarpılabilir yüzen şeyler, kayıp fes, amfora noktası
var swim_debris: Array[Node3D] = []
var fez_float: Node3D
var amphora_spot := Vector3.ZERO
var wreck_spot := Vector3.ZERO      # batık kadırga ("Dalgıç": üstüne dalan da sayılır)
var _fish: Array = []           # [{offs: [[örnek, kayma]], center, radius, speed, phase}]
var _fish_mm: MultiMeshInstance3D
var _shafts: Array[Node3D] = []
var _bubble_cols: Array = []
var _underwater_on := true      # ilk dalışa (set_underwater) kadar true
var _balik_kondu := false      # balıklar ilk karede bir kez yerleşir; sonra yalnız gerçekten sualtındayken sürülür (su yüzeyi opak)
var _bob_nodes: Array = []      # [{node, base_y, phase}]
## Tek harita (World1453, bölge "slipway"): kızak Pınarlar Vadisi'nin ağzında Haliç'e iner; karşı şehir, Galata, Haliç,
## zincir ve Osmanlı yakası dünyadan gelir (eskiden sahnenin kendi uydurma karşı kıyısı ve ikinci bir Galata Kulesi vardı)
var in_world := true
var world: SiegeField
var _region := World1453.region("slipway")


func _ready() -> void:
	Audio.voice_space("outdoor")
	_noise.seed = 1453
	_noise.frequency = 0.035
	_noise.fractal_octaves = 3
	_build_sky()
	track = Node3D.new()
	track.rotation_degrees.x = -SLOPE_DEG
	add_child(track)
	water_y = end_point().y - 0.8
	_build_slope()
	_bake_track()
	# Yokuşun iki yanı durağan: birkaç ağ örgüsüne birleşir (Props.bake_static; Bölüm 2'de kare başına ~10 bin çizim
	# çağrısı vardı). Dönen ırgatlar ve askerler birleşmez.
	var first := get_child_count()
	_build_terrain()
	_build_sides()
	Props.bake_static(self, get_children().slice(first))
	_build_ground_detail()
	_build_asirma_yolu()
	# İş ekipleri (ırgatın çektiği kütük kızağı, koşumlu öküzler, fren halatları): hareket eder, birleşmez
	process_priority = 50        # askerlerin kendi pozundan sonra: eller halata, ırgat koluna, kadırganın kıçına
	_build_ship()
	_build_crews()
	_build_obstacles()
	_build_bottom()      # deniz dibi birleştirilmez: yüzerek kıyıya çıkma botu takılıyordu (--autotest=swimshore)
	if not in_world:
		_build_far_shore()
	_build_chain_and_boat()
	_build_clouds_and_gulls()
	_build_swim_scenery()
	_build_shore()
	_build_mist()
	if in_world:
		# Oynanış alanı: yokuş, iki yanındaki tepeler (±110 m), tepenin ardı ve yüzme alanı
		world = World1453.build(self, "slipway", [Rect2(-112.0, -LENGTH - 60.0, 224.0, LENGTH + 60.0 + 162.0)], false)
		# Dünyanın ağaçları ve eşyası dünyanın kendi arazisine göre konur; bu bölgede arazi kızağın arazisi: kıyıda 6 m
		# gömülü bir selvinin tepesi sudan eğik yeşil bir direk gibi çıkıyordu. Gömülenler gizlenir.
		get_tree().create_timer(0.6, false).timeout.connect(_hide_sunk_world)
		get_tree().create_timer(4.0, false).timeout.connect(_hide_sunk_world)


func _process(delta: float) -> void:
	_t += delta
	_work_tick(delta)
	if _cloud_mm:
		var mm := _cloud_mm.multimesh
		for c: Dictionary in _clouds:
			var cp: Vector3 = c["c"]
			cp.x += delta * 1.2
			if cp.x > 320.0:
				cp.x = -320.0
			c["c"] = cp
			for pf: Array in c["puffs"]:
				mm.set_instance_transform(int(pf[0]), Transform3D(pf[2], cp + (pf[1] as Vector3)))
	if _fish_mm and (not _balik_kondu or (_underwater_on and not _fog_air.is_empty())):
		_balik_kondu = true
		var mm := _fish_mm.multimesh
		for f: Dictionary in _fish:
			var a: float = f["phase"] + _t * f["speed"]
			var c: Vector3 = f["center"] + Vector3(cos(a) * f["radius"], sin(a * 3.0) * 0.25, sin(a) * f["radius"] * 0.6)
			var b := Basis(Vector3.UP, -a + (PI if f["speed"] > 0.0 else 0.0))      # baş −z: gidiş yönüne (kuyruk önde yüzüyorlardı)
			for o: Array in f["offs"]:
				var wig := sin(_t * 9.0 + float(o[0])) * 0.15
				mm.set_instance_transform(int(o[0]), Transform3D(b * Basis(Vector3.UP, wig), c + b * (o[1] as Vector3)))
	for b in _bob_nodes:
		var bn: Node3D = b["node"]
		if is_instance_valid(bn):
			bn.position.y = b["base_y"] + sin(_t * 1.4 + b["phase"]) * float(b.get("boy", 0.08))
			bn.rotation.z = sin(_t * 0.9 + b["phase"]) * 0.06


# ---------------------------------------------------------------- koordinatlar

func s_to_world(s: float, x := 0.0, up := 0.0) -> Vector3:
	return track.to_global(Vector3(x, up, -s))


func world_to_s(p: Vector3) -> float:
	return -track.to_local(p).z


func world_to_x(p: Vector3) -> float:
	return track.to_local(p).x


## Yokuş aşağı birim yön (dünya).
func down_dir() -> Vector3:
	return (track.global_transform.basis * Vector3(0, 0, -1)).normalized()


func end_point() -> Vector3:
	return s_to_world(LENGTH)


func swim_start() -> Vector3:
	return end_point() + Vector3(0, 0, -8)


## Kıyıdaki iskelenin altı: 0 (uzak) … 1 (döşemenin altında). Yüzen oraya gelince başını eğer; başı döşemeye 3 cm değip
## iskelenin dibinde 45 sn takılıyordu (çıkış yeri iskelenin öbür yanındaysa hedefe düz yüzen herkes)
func iskele_alti(p: Vector3) -> float:
	var e := end_point()
	var dx := maxf(absf(p.x - (e.x + 22.0)) - 1.02, 0.0)
	var dz := maxf(maxf((e.z - 9.0) - p.z, p.z - (e.z + 0.95)), 0.0)
	return clampf((1.3 - Vector2(dx, dz).length()) / 0.7, 0.0, 1.0)


func shore_point() -> Vector3:
	return end_point() + Vector3(14, 0, -4)


## Zincir yolunun yönü gerçek zincire, ağza doğru: kıyı boyunca, 9-17 m açıktan (şehre doğru boş suya yüzülüyordu)
func chain_point() -> Vector3:
	return end_point() + Vector3(-42, 0, -17)


## Haliç zinciri (dünyanın zinciri, ağızda): kuzey ucundan biraz açıkta, sahnenin yerel koordinatında. Zincir yolunu
## seçen kıyı boyunca ağza yüzer (chain_point yolun başı); oraya varınca buraya geçilir.
func world_chain() -> Vector3:
	var n: Vector3 = World1453.LANDMARKS["chain_n"]
	var sd: Vector3 = World1453.LANDMARKS["chain_s"]
	# Kuzey uçtan 40 m (7. kütük): 0.12'de dip suyun 24 cm altındaydı, dipteki çarpışma yüzeni suyun altına itiyordu
	var p := _region.affine_inverse() * n.lerp(sd, 0.1726)
	return Vector3(p.x, water_y, p.z)


## Zincirin şehir ucu (yerel): zincirin üstünde yürünecek yön
func world_chain_city() -> Vector3:
	var p := _region.affine_inverse() * (World1453.LANDMARKS["chain_s"] as Vector3)
	return Vector3(p.x, water_y + 1.0, p.z)


## Su çizgisinin karaya doğru kayması (m): küçük koy ve burunlar (kıyı cetvelle çizilmiş gibi dümdüzdü). Kızağın ağzı ve
## iskelenin dibi düz kalır, karakolda yalnız hafif oynar.
func kiyi_kay(x: float) -> float:
	var u := x - end_point().x
	var k := clampf(0.55 + 1.1 * sin(u * 0.21 + 0.7) + 0.75 * sin(u * 0.47 + 2.1) + 0.35 * sin(u * 0.93), -0.9, 2.3)
	k = minf(k, lerpf(0.5, 2.3, smoothstep(4.0, 7.0, absf(u - 34.0))))
	# Kızağın yanında girinti ağır ağır başlar: 3 m'lik arazi ızgarasının tek köşesine sığınca kıyı orada dik açılı bir basamaktı
	return k * smoothstep(5.5, 15.5, absf(u)) * smoothstep(1.4, 4.6, absf(u - 22.0))


## Yokuşun iki yanındaki arazinin yüksekliği (dünya x, z).
func ground_h(x: float, z: float) -> float:
	var end_z := end_point().z
	var base := z * _tan
	var edge := WIDTH / 2.0 + 0.4
	var ax := absf(x) - edge
	var h := base - 0.3
	if ax > 0.0:
		var hills := _noise.get_noise_2d(x, z) * minf(ax * 0.35, 5.0)
		h += ax * 0.12 + hills + maxf(0.0, ax - 25.0) * 0.18
	# Tek haritada: kenarlarda ve tepenin ardında dünyanın kuzey kıyı arazisine yumuşakça iner (sınırda uçurum olmasın)
	if in_world:
		var k := maxf(smoothstep(30.0, 100.0, ax), smoothstep(25.0 + UST, 150.0, z))
		if k > 0.0:
			var w := _region * Vector3(x, 0.0, z)
			h = lerpf(h, HornWorld.north_h(w.x, w.z, true) - _region.origin.y, k)
	# Yol ayrımının cebi: kalas döşemenin altında arazi alçalır, otu ve toprağı döşemeyi delmez
	if x > edge - 1.0 and x < CEP_X + 6.0:
		var cs := -z / cos(deg_to_rad(SLOPE_DEG))
		var ck := smoothstep(CEP_S0 - 6.0, CEP_S0 - 1.0, cs) * (1.0 - smoothstep(CEP_S1 + 1.0, CEP_S1 + 6.0, cs)) * (1.0 - smoothstep(CEP_X + 1.5, CEP_X + 6.0, x))
		h = lerpf(h, minf(h, base - 0.45), ck)
	# Karakolun ötesindeki sırt (ve kızağın öbür yanındaki) denize ağır ağır iner: 6 m'de 10 m yükselen kesik piramit gibi bir
	# yardı; yüzen ve fıçıların ardında saklanan hep ona bakıyordu
	var sirt := smoothstep(37.0, 50.0, absf(x - end_point().x))
	if sirt > 0.0:
		h = lerpf(h, minf(h, water_y + 0.7 + (h - water_y) * 0.28), sirt * (1.0 - smoothstep(6.0, 52.0, z - end_z)))
	# Kıyıya yaklaştıkça su seviyesine iner
	var inis := lerpf(6.0, 13.0, sirt)
	var shore := clampf((z - end_z) / inis, 0.0, 1.0)
	if z < end_z + inis:
		# Açığa doğru dip iner: kıyıdan 10 m açığa dek 1,6 m'de dümdüz kalıyordu; zincire yüzen daldığında ayağı dibe değiyor, başı
		# suyun üstünde kalıyordu (devriyenin altından dalış hiç görünmüyordu). Arazinin kenarı da deniz dibinin üstünde asılıydı
		h = lerpf(water_y - 1.6 - 5.0 * smoothstep(6.0, 10.0, end_z - z), h, shore)
	# Kumsal arazinin kendisi (tur 3): kızağın ucunun iki yanında suyun 20 cm üstünde düz kum, önü suya iner. Eskiden düz
	# bir kum kutusu yamacın üçgenleriyle kesişiyor, yamaçta beyaz üçgenler, kumsalda keskin kenarlı nane renkli levha,
	# sualtından bakınca altı karanlık büyük bir plaka görünüyordu. Kutunun çarpışması kalır, görüntüsü gizli.
	# Kumsalın su altı yüzü dik (arazi ızgarası 3,3 m: köşe end_z-3,36'da su 1,25 m derin, -0,03'te kuru kum): yüzme
	# hedefinde (end_z-4,8) su 1,4 m derin kalır; eskiden 0,6 m'lik sığlıkta yüzücü kumun üstünde süzülüyor gibiydi.
	var bx := absf(x - end_point().x)
	if bx < 46.0 and z > end_z - 7.0 and z < end_z + 10.0:
		var beach := water_y + 0.2
		var dz := z - end_z - kiyi_kay(x)
		if dz < -3.4:
			beach = lerpf(water_y - 2.8, water_y - 1.25, smoothstep(-7.0, -3.4, dz))
		elif dz < -0.6:
			beach = lerpf(water_y - 1.25, water_y + 0.2, (dz + 3.4) / 2.8)
		# Rampanın önündeki oluk (kızağın iki arazi şeridi arası): kumsalın yüzü derine iner, düşüş yeri açık su kalır
		if bx < WIDTH / 2.0 + 0.4 and dz < -3.4:
			beach = lerpf(water_y - 1.25, water_y - 2.6, clampf((-3.4 - dz) / 1.6, 0.0, 1.0))
			return beach
		var w := (1.0 - smoothstep(40.0, 46.0, bx)) * (1.0 - smoothstep(end_z + 7.0, end_z + 10.0, z))
		h = maxf(h, lerpf(h, beach, w))
	# Kıyı nöbet yeri (_build_guard_post): yamaca kesilmiş düz set. Dik yamaca tek yükseklikle konunca kayıklar ve çardağın
	# ön direkleri havada, sedir ile ağ toprağın içindeydi
	var nu := x - end_point().x
	if nu > 21.0 and nu < 56.0 and z > end_z - 1.0 and z < end_z + 24.0:
		var nz := z - end_z - kiyi_kay(x)
		var kt := smoothstep(21.0, 25.5, nu) * (1.0 - smoothstep(45.5, 56.0, nu)) * (1.0 - smoothstep(8.5, 24.0, z - end_z)) * smoothstep(-0.6, 0.4, nz)
		h = lerpf(h, minf(h, water_y + 0.32 + 0.05 * maxf(nz, 0.0)), kt)
	# Geçiş kuşağı (yamacın yanları ve ardı): dünyanın 40 m'lik ızgarası bölgenin altında çukura iner, ancak bir sonraki köşede
	# normale döner. Kenarda 5-12 m'lik uçurum vardı; kuşak dünyanın çizilen yüzeyine iner
	if in_world and (absf(x) > KENAR or z > KENAR_ARKA):
		var kk := maxf(smoothstep(KENAR, KUSAK_D if x > 0.0 else KUSAK_B, absf(x)), smoothstep(KENAR_ARKA, KUSAK_ARKA, z))
		h = lerpf(h, _dunya_yuzu(x, z) - 0.12, kk)
	return h


const KENAR := 110.0            # yamacın kendi arazisinin yarı eni
const KENAR_ARKA := 160.0
const KUSAK_D := 154.0          # geçiş kuşağının dış kenarı: dünya ızgarasının ilk çukursuz köşesinin ötesi
const KUSAK_B := 134.0
const KUSAK_ARKA := 165.0


## Dünyanın kuzey kıyı arazisinin çizilen yüzeyi (yerel y), bölgenin altındaki çukur sayılmadan
func _dunya_yuzu(x: float, z: float) -> float:
	var w := _region * Vector3(x, 0.0, z)
	return LowPoly.surface_y(w.x, w.z, -2600.0, -700.0, -2100.0, 900.0, 48, 75, func(px: float, pz: float) -> float: return HornWorld.north_h(px, pz, true)) - _region.origin.y


# ---------------------------------------------------------------- gökyüzü

func _build_sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a7fc4")
	sm.sky_horizon_color = Color("c4dceb")
	sm.ground_horizon_color = Color("c9d8c0")
	sm.ground_bottom_color = Color("6d7f5a")
	sm.sky_energy_multiplier = 0.95
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.62
	e.ambient_light_sky_contribution = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.05
	e.fog_enabled = true
	e.fog_light_color = Color("c7d7e4")
	e.fog_density = 0.0012
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.2
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.05
	e.adjustment_contrast = 1.06
	env.environment = e
	_env = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	# 22 Nisan sabahı: alçak (29°), sıcak, sarı-turuncu güneş; gölgeler eskisinden (34°) uzun. Güneşi yokuşun tepesine
	# (kaçanın arkasına) almak gölge geçişinin çizdiğini iki katına çıkarıyordu (perf: gölge payı %15 → %28); yönü korundu.
	# (yerel -z güney, -x doğu: 150° öğleden sonranın güneybatısıydı; 210° yokuş eksenine göre aynası, güneydoğu.)
	sun.rotation_degrees = Vector3(-29, 210, 0)
	sun.light_color = Color("ffd7a6")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	SkyBody.attach(self, sun)


func _build_clouds_and_gulls() -> void:
	# ASCI 44: küreden yapılma pamuk bulutlar kalktı; gökyüzünün kendi bulutları var
	# Martılar: dünyanın sürüleriyle aynı kuş (üç düz kutuydu; hiç süzülmeden aynı tempoda çırpıyorlardı)
	var end := end_point()
	Gulls.make(self, Vector3(end.x - 5.0, water_y, end.z - 40.0), 7, 26.0, 17.0, 2204)
	Gulls.make(self, Vector3(end.x - 10.0, water_y, end.z - 32.0), 6, 15.0, 13.0, 1204)      # yüzenin üstünde alçaktan


# ---------------------------------------------------------------- yokuş

func _build_slope() -> void:
	# Kızak yolu (çarpışmalı): kalas döşeme. Döşemenin kendisi birleştirilmez (zemin denetimi görünür ağı olan gövdeyi arar)
	var body := Props.solid(track, Vector3(WIDTH, 1.0, LENGTH + 6), Vector3(0, -0.5, -LENGTH / 2.0 + 2), C_TRACK)
	Props.set_pattern(body, C_TRACK, "wood")
	# Kızağın başı (s -32 - UST..-5): kadırga buradan, kütüklerin üstünden kalkar; kıçtaki fren halatlarının kazıkları burada.
	# Eskiden kızak s=-5'te bitiyordu: başlangıçta kadırga, iticileri ve tayfası toprağın 30 cm üstünde duruyordu
	var head := Props.solid(track, Vector3(WIDTH, 1.0, 27.0 + UST), Vector3(0, -0.5, 18.5 + UST * 0.5), C_TRACK)
	Props.set_pattern(head, C_TRACK, "wood")
	for b: StaticBody3D in [body, head]:
		for c in b.get_children():
			if c is MeshInstance3D:
				c.set_meta("no_bake", true)
	# Yanlarda görünmez duvarlar: yalnız kovalamaca sürerken (yol_kapat); sonra yoldan yamaca, yamaçtan yola yürünür
	for side in [-1, 1]:
		# [s0, s1, x]: sağda yol ayrımının cebi kadar açıklık, duvar cebin dış kenarından dolaşır
		var parca: Array = [[-32.0 - UST, LENGTH + 1.0, WIDTH / 2.0]]
		if side > 0:
			parca = [[-32.0 - UST, CEP_S0, WIDTH / 2.0], [CEP_S0, CEP_S1, CEP_X], [CEP_S1, LENGTH + 1.0, WIDTH / 2.0]]
		for w: Array in parca:
			var wall := Props.solid(track, Vector3(0.4, 3.0, w[1] - w[0]), Vector3(side * (w[2] + 0.2), 1.5, -(w[0] + w[1]) * 0.5), Color(0, 0, 0, 0))
			wall.get_child(0).visible = false
			_yan_duvar.append(wall)
	yol_kapat(false)
	# Süs: iki gruba toplanır ve tek ağa pişirilir (_bake_track). _track_gloss: yağdan parlayan kütükler ve yağ izi
	# şeritleri; _track_deco: kirişler, takozlar, kazıklar, yeni/kırık kalaslar, rampa. Eskiden ~120 ayrı mesh (her biri
	# dış çizgisiyle iki çizim) ve ince, yarı gömülü kütükler: yol uzaktan düz bir tahta gibi okunuyordu.
	_track_gloss = Node3D.new()
	track.add_child(_track_gloss)
	_track_deco = Node3D.new()
	track.add_child(_track_deco)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1304
	var log_c := Color("8a5e38")
	var beam_c := Color("5f4329")
	# Ray kirişleri: kütükler bunların üstüne enine yatar (iki iç ray + iki kenar kirişi), kızağın başından suya kadar
	# (kızağın ucunda biter: rampa kısalınca 4 m'si suyun üstünde yatay sopalar gibi kalıyordu)
	for rx: float in [-2.3, 2.3]:
		Props.box(_track_deco, Vector3(0.34, 0.16, LENGTH + 33.0 + UST), Vector3(rx, 0.02, (32.0 + UST - LENGTH - 1.0) / 2.0), beam_c.darkened(0.1))
	for k: Array in [[-1, -32.0 - UST, LENGTH + 1.0], [1, -32.0 - UST, CEP_S0], [1, CEP_S1, LENGTH + 1.0]]:
		Props.box(_track_deco, Vector3(0.3, 0.32, k[2] - k[1]), Vector3(k[0] * (WIDTH / 2.0 - 0.15), 0.16, -(k[1] + k[2]) * 0.5), beam_c)
	_build_cep()
	# Enine yağlı kütükler: kalın, yuvarlak, parlak; uçlarında açık kesit ve iki yanında takoz
	# Oylama 2 ("gri boru gibi"): düz, gök yansıtan silindirler yerine budaklı, hafif eğri, damarlı tomruk (tek ağ)
	var s := -31.0 - 2.6 * floorf(UST / 2.6)
	var tomruk: Array = []
	var yontma: bool = MUTFAK.acik()
	while s < LENGTH:
		if absf(s + 5.6) > 0.9:      # baş ile ana yolun ek yeri
			var lc := log_c.lerp(Color("7e5634"), rng.randf())
			if yontma:
				var yr := (WIDTH - 0.75) * 0.5
				var yon := 1.0 if tomruk.size() % 2 == 0 else -1.0      # kalın uç bir sağda bir solda
				tomruk.append([Vector3(-yr * yon, 0.13, -s), Vector3(yr * yon, 0.13, -s + 0.05 * sin(s * 1.9)), 0.215 + 0.012 * sin(s * 3.3), false, lc.darkened(0.1 + 0.12 * absf(sin(s * 2.1)))])
			else:
				Props.cyl(_track_gloss, 0.22, WIDTH - 0.75, Vector3(0, 0.13, -s), lc, Vector3(0, 0, 90), 10)
			for side in [-1, 1]:
				if yontma:
					for dz: float in [-0.3, 0.3]:
						Props.prism(_track_deco, Vector3(0.26, 0.14, 0.22), Vector3(side * (WIDTH / 2.0 - 0.62), 0.08, -s + dz), Color("6e5234"), Vector3(0, 90, 0))
					continue
				Props.cyl(_track_deco, 0.17, 0.03, Vector3(side * (WIDTH - 0.75) / 2.0, 0.13, -s), Color("d8b98a"), Vector3(0, 0, 90), 10)
				for dz: float in [-0.3, 0.3]:
					Props.prism(_track_deco, Vector3(0.26, 0.14, 0.22), Vector3(side * (WIDTH / 2.0 - 0.62), 0.08, -s + dz), Color("6e5234"), Vector3(0, 90, 0))
		s += 2.6
	if not tomruk.is_empty():
		MUTFAK.direkler(track, tomruk, log_c, 1453).name = "Tomruklar"
	# Yağ izi: her şeritte kesik kesik koyu, parlak şerit (kadırganın kızağının sürüklediği iç yağı)
	var iz := SurfaceTool.new()
	iz.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lx: float in LANES:
		var z0 := rng.randf_range(2.0, 6.0)
		while z0 < LENGTH - 2.0:
			# Şerit kızağın ucunda biter (tur 3, sonda: son şerit 12 m'ye dek kızağın eğiminde uzayıp suya giriyordu; sualtından
			# bakınca tepede koyu, keskin kenarlı büyük bir yamuk levha olarak görünen buydu)
			var ln := minf(rng.randf_range(5.0, 14.0), LENGTH - 1.0 - z0)
			var yw := rng.randf_range(0.6, 1.1)
			var yx := lx + rng.randf_range(-0.25, 0.25)
			if yontma:
				_yag_izi(iz, yx, z0, ln, yw)
			else:
				Props.box(_track_gloss, Vector3(yw, 0.014, ln), Vector3(yx, 0.008, -(z0 + ln * 0.5)), Color("6a4c2c"))
			z0 += ln + rng.randf_range(2.0, 7.0)
	iz.generate_normals()
	var izm := MeshInstance3D.new()
	izm.name = "YagIzi"
	izm.mesh = iz.commit()
	izm.material_override = Nature._soft()
	izm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	izm.set_meta("no_walk", true)
	izm.set_meta("no_bake", true)
	track.add_child(izm)
	# Yer yer yenilenmiş (açık renk) ve kırık (iki parça, uçları kalkık) kalaslar
	for i in 16:
		var ps := rng.randf_range(-28.0, LENGTH - 3.0)
		var px := rng.randf_range(-3.6, 3.6)
		if i % 3 == 0:
			for k in 2:
				var sgn := -1.0 if k == 0 else 1.0
				Props.box(_track_deco, Vector3(0.75, 0.035, 0.26), Vector3(px + sgn * 0.4, 0.03 + 0.02, -ps), Color("5a4026"), Vector3(0, rng.randf_range(-8, 8), sgn * -6.0))
		else:
			Props.box(_track_deco, Vector3(rng.randf_range(1.2, 2.2), 0.03, 0.27), Vector3(px, 0.015, -ps), Color("9a7a4e"))
	# Kenar kazıkları (halatla bağlı ikili kazık)
	for side in [-1, 1]:
		var k := -6.5 * floorf((UST + 26.0) / 6.5)
		while k < LENGTH:
			if side > 0 and k > CEP_S0 - 1.0 and k < CEP_S1 + 1.0:
				k += 6.5
				continue
			Props.cyl(_track_deco, 0.09, 0.9, Vector3(side * (WIDTH / 2.0 + 0.05), 0.3, -k), Color("6b4a2e"), Vector3(0, 0, side * 6.0), 6)
			Props.cyl(_track_deco, 0.1, 0.06, Vector3(side * (WIDTH / 2.0 + 0.05), 0.55, -k), Color("b89a6a"), Vector3.ZERO, 6)
			k += 6.5
	# Kızağın ucu: kalas rampa suya iner ve suyun altında kaybolur (eskiden yol havada kesik bitiyordu); iki yanında kazıklar
	# Rampa su çizgisinin hemen altında biter (tur 3): eskiden 6 m uzayıp suyun altında koyu zeytin rengi büyük bir yamuk
	# levha gibi görünüyordu; su altında yalnız kazıklar kalır (kazıklı iskele gibi)
	var ramp_len := 3.3
	var ang := deg_to_rad(16.0)
	var rc := Vector3(0, -sin(ang) * ramp_len * 0.5 - 0.1, -LENGTH - 1.0 - cos(ang) * ramp_len * 0.5)
	if yontma and GModel.acik():      # enine dizili, boyu ve rengi ayrı kalaslar (tek, dokusuz, açık renk bir levhaydı)
		var rk := Node3D.new()
		rk.name = "RampaKalaslari"
		track.add_child(rk)
		kutuk_ertele = true
		for i in 10:
			var kay := ramp_len * ((i + 0.5) / 10.0 - 0.5)
			var bt := Basis(Vector3.RIGHT, -ang) * Basis(Vector3.UP, 0.006 * sin(i * 5.1))
			kalas_xf(rk, Vector3(WIDTH - 1.0 + 0.16 * sin(i * 2.7), 0.1, ramp_len / 10.0 - 0.02), Transform3D(bt, rc + Basis(Vector3.RIGHT, -ang) * Vector3(0.05 * sin(i * 3.3), 0.04 + 0.008 * sin(i * 1.9), kay)),
				C_LOG.darkened(0.1 + 0.12 * absf(sin(i * 2.1))))
		kutuk_bitir(rk)
	else:
		Props.box(_track_deco, Vector3(WIDTH - 1.0, 0.18, ramp_len), rc, C_TRACK.darkened(0.08), Vector3(-rad_to_deg(ang), 0, 0))
	Props.solid(track, Vector3(WIDTH - 1.0, 0.18, ramp_len), rc, C_TRACK, Vector3(-rad_to_deg(ang), 0, 0)).get_child(0).visible = false
	for rx: float in [-2.3, 2.3]:
		Props.box(_track_deco, Vector3(0.34, 0.22, ramp_len), rc + Vector3(rx, -0.12, 0), beam_c.darkened(0.2), Vector3(-rad_to_deg(ang), 0, 0))
	for i in 3:
		var dd := 1.6 + i * 2.0
		var zz := -LENGTH - 1.0 - cos(ang) * dd
		if dd < ramp_len:
			Props.cyl(_track_gloss, 0.2, WIDTH - 1.4, Vector3(0, -0.1 - sin(ang) * dd + 0.12, zz), Color("6e5030"), Vector3(0, 0, 90), 10)
		for side in [-1, 1]:
			Props.cyl(_track_deco, 0.13, 3.0, Vector3(side * (WIDTH / 2.0 - 0.2), -1.0 - i * 0.4, zz), Color("4e3a26"), Vector3.ZERO, 6)


var _track_gloss: Node3D
var _track_deco: Node3D
var _yan_duvar: Array[StaticBody3D] = []


## Kovalamacada yolun iki yanı kapalıdır (Bölüm 2 açar, kapatır)
func yol_kapat(kapali: bool) -> void:
	for w in _yan_duvar:
		w.collision_layer = 1 if kapali else 0


## Tahtaya sinmiş iç yağı: genişliği değişen, kenarı ve uçları tahtaya eriyen koyu iz; bütün izler tek ağda (kenarı bıçak gibi
## kesik kahverengi çokgendi, tahtanın üstüne yapıştırılmış karton gibi duruyordu)
func _yag_izi(st: SurfaceTool, x: float, z0: float, ln: float, w: float) -> void:
	var n := maxi(6, int(ln / 0.25))
	var once: Array = []
	for i in n + 1:
		var z := z0 + ln * i / n
		var uc := minf(1.0, minf(i, n - i) / 5.0)
		var koyu := 0.66 * uc * (0.72 + 0.28 * sin(z * 1.9 + x * 3.0))
		var orta := x + 0.07 * sin(z * 1.3 + x)
		var en: Array = []      # [nokta, saydamlık]: dış kenar 0, içe doğru koyulaşır
		for sx: float in [-1.0, -0.55, 0.0, 0.55, 1.0]:
			var yari := w * 0.62 * (0.35 + 0.65 * uc) * (0.66 + 0.4 * absf(sin(z * 1.7 + signf(sx) * 1.7 + x)) + 0.1 * sin(z * 5.3 + sx * 4.0))
			en.append([Vector3(orta + sx * yari, 0.011, -z), koyu * (0.0 if absf(sx) > 0.9 else (0.75 if sx != 0.0 else 1.0))])
		if not once.is_empty():
			for k in 4:
				for q: Array in [once[k], en[k], en[k + 1], once[k], en[k + 1], once[k + 1]]:
					st.set_color(Color(0.17, 0.115, 0.06, q[1]))
					st.add_vertex(q[0])
		once = en


## Kızak yolunun süsü tek ağa pişer (kütükler ve yağ izi parlak malzemeyle ayrı): ~250 parça, 3-4 çizim.
func _bake_track() -> void:
	Props.bake_static(_track_gloss, _track_gloss.get_children())
	for c in _track_gloss.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override is StandardMaterial3D:
			var m := (c as MeshInstance3D).material_override as StandardMaterial3D
			m.roughness = 0.6 if MUTFAK.acik() else 0.35      # 0,35 gökyüzünü yansıtıyor, yağ izi kalasta beyaz kâğıt gibi duruyordu
			m.metallic_specular = 0.3 if MUTFAK.acik() else 0.6
	Props.bake_static(_track_deco, _track_deco.get_children())


const YOL_KENARI := WIDTH / 2.0 - 0.2      # yan arazi yolun altından başlar (yolla toprak arasında 30 cm'lik açık yarık vardı)

func _build_terrain() -> void:
	var end_z := end_point().z
	var edge := YOL_KENARI
	_asirma_noktalari()
	var colf := func(x: float, z: float, y: float, steep: float) -> Color:
		var ax := absf(x) - WIDTH / 2.0
		if y < water_y - 0.45:
			return Color("8a946a").srgb_to_linear()      # su altındaki kum: sığlığın dibiyle aynı ton (sualtında parlak turuncu levha olmasın)
		# Kum-çim sınırı (tur 4): düz çizgi değil, girintili çıkıntılı; sınırda iki renk karışır (köşe rengi), kum sıcak ve yamalı
		var k := sand_k(x, z, y)
		var c := Color("2c4d1d").lerp(Color("466426"), clampf(_noise.get_noise_2d(x * 3.1, z * 3.1) * 1.5 + 0.5, 0.0, 1.0))
		if ax < 1.6:
			c = Color("8f6f4a")
		else:
			if steep > 0.35:
				c = c.darkened(0.12)
			if y - z * _tan > 5.0:
				c = c.lerp(Color("5f6238"), 0.35)
			if z > 30.0 + UST:      # aşırma yolunun çiğnenmiş toprağı
				c = c.lerp(Color("8f6f4a"), 0.85 * (1.0 - smoothstep(2.2, 5.4, _asirma_uzak(x, z))))
			if in_world and (absf(x) > KENAR or z > KENAR_ARKA):      # kuşak dünyanın çimen rengine döner
				var w := _region * Vector3(x, 0.0, z)
				var wc := Color("5e6a3e").lerp(Color("7a7048"), (0.5 + 0.5 * sin(w.x * 0.011 + w.z * 0.007)) * 0.5)
				c = c.lerp(wc, maxf(smoothstep(KENAR, KUSAK_D if x > 0.0 else KUSAK_B, absf(x)), smoothstep(KENAR_ARKA, KUSAK_ARKA, z)))
		if k > 0.0:
			return c.lerp(_sand_color(x, z), k)
		return c
	var hf := func(x: float, z: float) -> float: return ground_h(x, z)
	_arazi_renk = colf
	load("res://scripts/level/zemin.gd").yore("kiyi", self, {"su_y": water_y})      # ZEMİN: yöre paleti, kıyı bantları
	var ilk_arazi := get_child_count()
	# köşe normali yumuşak: 3 m'lik üçgenler yamaçta keskin kenarlı açık-koyu üçgenler çiziyordu (renk de eğime bakar)
	add_child(LowPoly.terrain(edge, 110.0, end_z - 10.0, 160.0, 36, 90, hf, colf, 1.0))
	add_child(LowPoly.terrain(-110.0, -edge, end_z - 10.0, 160.0, 36, 90, hf, colf, 1.0))
	# Yokuşun tepesinin arkası (kadırga buradan başlar)
	add_child(LowPoly.terrain(-edge, edge, 4.0, 160.0, 4, 30, hf, colf, 1.0))
	# Rampanın altı ve önü (kızak yolunun iki arazi şeridi arasındaki boşluk): kumsalın su altı yüzü burada da sürer.
	# Eskiden kum kutusu örtüyordu; kutu gizlenince sudan bakınca keskin kenarlı derin bir oluk görünüyordu (tur 3)
	# Sıraları yan şeritlerinkiyle aynı z'de: ayrı aralıkta olunca ek yerinde 1 m'lik dik, köşeli bir kum basamağı kalıyordu
	var ara := (170.0 - end_z) / 90.0
	add_child(LowPoly.terrain(-edge, edge, end_z - 10.0, end_z - 10.0 + ara * 3.0, 4, 3, hf, colf, 1.0))
	if in_world:
		add_child(LowPoly.terrain(KENAR, KUSAK_D, end_z - 10.0, KENAR_ARKA, 15, 90, hf, colf, 1.0))
		add_child(LowPoly.terrain(-KUSAK_B, -KENAR, end_z - 10.0, KENAR_ARKA, 8, 90, hf, colf, 1.0))
		# Arka kenar: köşeleri öndeki şeritlerle aynı x'te (ek yerinde çatlak olmasın)
		for a: Array in [[-KUSAK_B, -KENAR, 8], [-KENAR, -edge, 36], [-edge, edge, 4], [edge, KENAR, 36], [KENAR, KUSAK_D, 15]]:
			add_child(LowPoly.terrain(a[0], a[1], KENAR_ARKA, KUSAK_ARKA + 1.0, a[2], 2, hf, colf, 1.0))
		# Ardından kurulan dünya ortak malzemenin kıyı bandını siler: vadinin zemini kendi kopyasıyla
		var kz: ShaderMaterial = load("res://scripts/level/kiyi_zemin.gd").kur(self, {"su_y": water_y})
		for c: Node in get_children().slice(ilk_arazi):
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = kz
	var ilk := get_child(ilk_arazi) as MeshInstance3D
	_arazi_mal = ilk.material_override if ilk.material_override != null else ilk.get_active_material(0)


## AŞIRMA YOLU: gemilerin Boğaz'dan sırtı aşırıldığı kütüklü yol (dünya: HornWorld._north_shore) vadinin yanında bitiyor, kızağın
## başı 130 m ötede başlıyordu. Son dünya kütüğünden kızağın başına, sırtın ardındaki çukurdan dolaşan yumuşak eğimli kavis.
const ASIRMA := [Vector2(-149.0, 84.6), Vector2(-137.0, 78.0), Vector2(-119.0, 77.0), Vector2(-105.0, 92.0), Vector2(-98.0, 116.0), Vector2(-84.0, 137.0),
	Vector2(-62.0, 133.0), Vector2(-44.0, 116.0), Vector2(-27.0, 96.0), Vector2(-10.0, 75.0), Vector2(-1.0, 54.0), Vector2(0.0, 34.0), Vector2(0.0, 20.0)]
var _asirma := PackedVector2Array()


func _asirma_noktalari() -> void:
	if not in_world or not Landmarks1453.fleet_in_horn(self):
		return
	for i in range(1, ASIRMA.size() - 2):
		for j in 6:
			_asirma.append((ASIRMA[i] as Vector2).cubic_interpolate(ASIRMA[i + 1], ASIRMA[i - 1], ASIRMA[i + 2], j / 6.0))
	_asirma.append(ASIRMA[ASIRMA.size() - 2])


func _asirma_uzak(x: float, z: float) -> float:
	var d := INF
	var p := Vector2(x, z)
	for i in _asirma.size() - 1:
		if absf(_asirma[i].x - x) < 14.0 and absf(_asirma[i].y - z) < 14.0:
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _asirma[i], _asirma[i + 1])))
	return d


func _build_asirma_yolu() -> void:
	if _asirma.is_empty():
		return
	var kut: Array = []
	var cam: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2209
	var top := 0.0
	for i in _asirma.size() - 1:
		top += _asirma[i].distance_to(_asirma[i + 1])
	var ada := 1.6
	var s := 0.0
	var tane := 0
	for i in _asirma.size() - 1:
		var a := _asirma[i]
		var b := _asirma[i + 1]
		var boy := a.distance_to(b)
		var t := (b - a) / boy
		while ada < s + boy:
			var p := a + t * (ada - s)
			if p.y < 33.0 + UST:      # kızağın başı burayı kaplıyor
				break
			var yr := lerpf(2.6, 4.0, ada / top)      # dünyanın 5 m'lik kütüklerinden kızağın 8 m'liklerine
			var n := Vector2(-t.y, t.x).rotated(rng.randf_range(-0.04, 0.04))
			var u := p - n * yr
			var v := p + n * yr
			var yu := surface_h(u.x, u.y) + 0.1
			var yv := surface_h(v.x, v.y) + 0.1
			var kalk := maxf(0.0, surface_h(p.x, p.y) + 0.06 - (yu + yv) * 0.5)      # tümsekte ortası gömülmesin
			kut.append([Vector3(u.x, yu + kalk, u.y), Vector3(v.x, yv + kalk, v.y), 0.2 + 0.012 * sin(ada * 1.7), false, C_LOG.darkened(0.12 + 0.14 * absf(sin(ada * 2.1)))])
			for k in 3:
				cam.append(Vector3(p.x + rng.randf_range(-3.4, 3.4), 0, p.y + rng.randf_range(-3.4, 3.4)))
			ada += lerpf(4.2, 2.6, ada / top)
			tane += 1
		s += boy
	MUTFAK.direkler(self, kut, C_LOG, 1454).name = "AsirmaYolu"
	var hf := func(x: float, z: float) -> float: return surface_h(x, z)
	Nature._scatter_at(self, "mud", cam, 1455, hf)
	Nature._scatter_at(self, "chips", cam.slice(0, cam.size() / 2), 1456, hf)


## Kumsalın kum oranı (1: kum, 0: çim): kıyıdan uzaklaştıkça ve kumsalın doğu-batı uçlarında, gürültüyle oynayan bir sınır
## (girinti ve çıkıntılar, 2-8 m); yükseldikçe (yamaç) çimene döner. Arazi rengi ve kıyı ayrıntıları (ot, çakıl) kullanır.
func sand_k(x: float, z: float, y: float) -> float:
	var end := end_point()
	var dz := z - end.z
	var bx := absf(x - end.x)
	var n1 := _noise.get_noise_2d(x * 4.0 + 13.0, z * 4.0) * 1.7
	var n2 := _noise.get_noise_2d(x * 3.0 - 40.0, z * 3.0 + 9.0) * 1.7
	var kz := clampf((5.0 + n1 * 3.4 - dz) / 3.2, 0.0, 1.0)
	var kx := clampf((37.0 + n2 * 4.0 - bx) / 4.5, 0.0, 1.0)
	var ky := 1.0 - smoothstep(0.7, 2.4, y - water_y)      # kum plato bitince yamaca biraz tırmanır (çimle karışık)
	return minf(minf(kz, kx), ky)


## Sıcak, hafif yamalı kum rengi (zemin gölgelendiricisi köşe rengini doğrusal okur).
func _sand_color(x: float, z: float) -> Color:
	var p := clampf(_noise.get_noise_2d(x * 1.7 + 5.0, z * 1.7 - 3.0) * 1.9 + 0.3, 0.0, 0.8)
	var c := Color("dcbb82").lerp(Color("c08f58"), p)
	return c.lerp(c.srgb_to_linear(), 0.85)


## Zemin ayrıntısı (Nature.ground_detail; her tür tek çoklu ağ): kızağın iki yanında çiğnenmiş çamur şeridi, ayak izleri,
## talaş ve yonga, parlak yağ lekeleri, taş; yamaçlarda ot öbekleri, uzun ot, çalı, taş ve kütük parçaları. Eskiden
## tepeler düz boyalı yeşil, yol kenarı çıplaktı.
func _build_ground_detail() -> void:
	var end_z := end_point().z
	var hf := func(x: float, z: float) -> float: return surface_h(x, z)
	var dry := func(x: float, z: float) -> bool: return surface_h(x, z) > water_y + 0.35
	var z0 := end_z + 7.0
	var z1 := 31.0 + UST
	var seed := 50
	# İki yan tek alanda (her tür tek çoklu ağ): yol şeridi (kenardan 0,3-2,1 m) ve yamaçlar (2,1-29 m)
	var cepte := func(x: float, z: float) -> bool:      # yol ayrımının döşemesinde ot bitmez
		var cs := -z / cos(deg_to_rad(SLOPE_DEG))
		return x > 4.0 and x < CEP_X + 0.6 and cs > CEP_S0 - 0.6 and cs < CEP_S1 + 0.6
	var band_keep := func(x: float, z: float) -> bool: return not cepte.call(x, z) and absf(x) > 4.75 and absf(x) < 6.6 and bool(dry.call(x, z))
	# G30d (DÜZELTME 23): bağlı atların 1,2 m çevresine çalı/ot konmaz (ön bacaklar çalının içindeydi)
	var slope_keep := func(x: float, z: float) -> bool: return not cepte.call(x, z) and absf(x) >= 6.6 and bool(dry.call(x, z)) and not _at_yakin(x, z)
	for kd: Array in [["mud", 0.9], ["footprint", 0.4], ["chips", 0.55], ["grease", 0.14], ["stone", 0.12]]:
		Nature.ground_detail(self, Rect2(-6.6, z0, 13.2, z1 - z0), kd[0], kd[1] * 13.2 / 3.7, seed, hf, band_keep)
		seed += 1
	for kd: Array in [["grass", 0.7], ["tall_grass", 0.08], ["bush", 0.02], ["stone", 0.05], ["log", 0.006], ["chips", 0.03]]:
		var mi := Nature.ground_detail(self, Rect2(-34.0, z0, 68.0, z1 - z0), kd[0], kd[1] * 68.0 / 54.8, seed, hf, slope_keep, 8000)
		if mi and kd[0] in ["grass", "tall_grass", "bush"]:
			_tall_detail.append(mi)
		seed += 1
	# Kızağın başının ardı (kadırga buradan kalktı): çiğnenmiş toprak ve talaş
	Nature.ground_detail(self, Rect2(-4.8, 31.0 + UST, 9.6, 14.0), "mud", 0.5, seed, hf, dry)
	Nature.ground_detail(self, Rect2(-4.8, 31.0 + UST, 9.6, 14.0), "chips", 0.6, seed + 1, hf, dry)


var _tall_detail: Array = []


## Ot, uzun ot ve çalı örnekleri verilen noktaların r metre yakınından kaldırılır (tur 3): kameranın durduğu, yürüdüğü
## ve karakterlerin durduğu yerlerde ekranı kaplayan dev yaprak kalmasın. Chapter2 kıyı yerleri seçilince çağırır.
func clear_detail_near(points: Array, r: float) -> int:
	var n := 0
	for mi: MultiMeshInstance3D in _tall_detail:
		if not is_instance_valid(mi) or mi.multimesh == null:
			continue
		var mm := mi.multimesh
		var xfs: Array = mi.get_meta("xforms", [])
		for i in mm.instance_count:
			var xf: Transform3D = xfs[i] if i < xfs.size() else mm.get_instance_transform(i)
			var o := mi.to_global(xf.origin)
			for p: Vector3 in points:
				if Vector2(o.x - p.x, o.z - p.z).length() < r:
					var gone := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)
					mm.set_instance_transform(i, gone)
					if i < xfs.size():
						xfs[i] = gone
					n += 1
					break
	return n


## Kıyı: ıslak kum bandı, köpük çizgisi, çakıl, yosun, kıyıya vurmuş tahta (Nature.shore_band); kumsalın suya inen eğimi
## (su kıyıda sığlaşıyor gibi görünsün); kızağın suya girdiği rampanın çevresinde köpük; kıyıdaki karakol (çekili
## kayıklar, kuruyan ağlar, çardak, nöbet ateşi, askerlerin geldiği patika). Eskiden kumsal düz açık bej bir şeritti.
func _build_shore() -> void:
	var end := end_point()
	# Kumsal görünen arazinin kendisi (ground_h): ıslak bant ve köpük gerçek su çizgisinde (end_z-0,5 dolayı)
	var beach := func(x: float, z: float) -> float: return surface_h(x, z)
	var off_track := func(x: float, _z: float) -> bool: return absf(x - end.x) > 5.6
	Nature.shore_band(self, Vector3(end.x - 39.0, 0, end.z - 1.0), Vector3(end.x + 39.0, 0, end.z - 1.0), Vector3(0, 0, -1),
		water_y, beach, 91, off_track)
	# Rampanın iki yanında köpük
	var foam: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	for i in 18:
		var fx := end.x + (rng.randf_range(4.0, 5.5) * (1.0 if i % 2 == 0 else -1.0))
		foam.append(Vector3(fx, water_y, end.z - rng.randf_range(2.0, 6.5)))
	for i in 8:
		foam.append(Vector3(end.x + rng.randf_range(-4.0, 4.0), water_y, end.z - rng.randf_range(5.5, 7.5)))
	Nature._scatter_at(self, "foam", foam, 93, func(x: float, z: float) -> float: return water_y)
	# Kumun çimle sınırında ot öbekleri, kumun üstünde çakıl ve yassı taş: sınır çizgi gibi değil, geçişli görünsün (tur 4)
	var sandy := func(lo: float, hi: float) -> Callable:
		return func(x: float, z: float) -> bool:
			var yy := surface_h(x, z)
			var kk := sand_k(x, z, yy)
			return absf(x - end.x) > 5.6 and yy > water_y + 0.12 and kk >= lo and kk <= hi
	var sand_area := Rect2(end.x - 44.0, end.z + 0.5, 88.0, 10.0)
	var sd := 120
	for kd: Array in [["grass", 0.55, 0.02, 0.9], ["pebble", 0.35, 0.3, 1.0], ["stone", 0.05, 0.3, 1.0], ["chips", 0.06, 0.3, 1.0]]:
		Nature.ground_detail(self, sand_area, kd[0], kd[1], sd, beach, sandy.call(kd[2], kd[3]))
		sd += 1
	_build_guard_post(end)
	_build_tomruk(end)


const TOMRUK_X := [6.2, 31.5]      # tomruk havuzunun kızağın ucuna göre başı ve sonu

## Tersanenin tomruk havuzu: kızağa girecek kütükler kıyı boyunca suda bağlı yüzer. Yüzen kumsala buradan çıkamaz, karakolun
## ötesindeki açık kıyıya dolanır.
func _build_tomruk(end: Vector3) -> void:
	var kok := Node3D.new()
	kok.name = "TomrukHavuzu"
	add_child(kok)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2210
	for sira in 3:
		var x: float = TOMRUK_X[0] + sira * 0.9
		while x < TOMRUK_X[1] - 2.0:
			var ln := minf(rng.randf_range(3.0, 4.6), TOMRUK_X[1] - x)      # havuzun ucundan taşmaz: taşanın katısı yoktu, içinden yüzülüyordu
			var r := rng.randf_range(0.21, 0.28)
			var yer := Vector3(end.x + x + ln * 0.5, water_y - 0.08, end.z - 2.7 - sira * 0.58 + rng.randf_range(-0.05, 0.05))
			var don := Vector3(90, 90.0 + rng.randf_range(-2.5, 2.5), 0)
			if kutuk(kok, r, ln, yer, don) == null:
				Props.cyl(kok, r, ln, yer, C_LOG, don, 8)
			x += ln + rng.randf_range(0.1, 0.35)
	# Kütükleri tutan iki bağlama kazığı ve halat: sıranın iki ucunda, ortada (dış köşedeyken yüzenin yüzüne giriyordu); halat kütüklerin üstüne yatar
	for k: float in [TOMRUK_X[0] - 0.3, TOMRUK_X[1] + 0.25]:
		Props.cyl(kok, 0.13, 3.4, Vector3(end.x + k, water_y - 0.7, end.z - 3.3), C_LOG, Vector3(3, 0, -4), 8)
	Props.bake_static(kok, kok.get_children())
	Stage.rope(kok, Vector3(end.x + TOMRUK_X[0] - 0.3, water_y + 0.5, end.z - 3.3), Vector3(end.x + TOMRUK_X[1] + 0.25, water_y + 0.5, end.z - 3.3), 0.36, 0.025)
	var en: float = TOMRUK_X[1] - TOMRUK_X[0]
	# Tomrukların dış kenarından dibe inen ağ (dalyan gibi): dalan da altına giremez. Katısı dibe dek: altına dalan yüzeye
	# çıkamayıp orada kalıyordu
	for k in 3:
		Kit.balik_agi(kok, Vector3(end.x + TOMRUK_X[0] + en * k / 3.0, water_y - 0.12, end.z - 4.32), Vector3(end.x + TOMRUK_X[0] + en * (k + 1) / 3.0, water_y - 0.12, end.z - 4.32), 3.6, Color("7d7252"), 60 + k)
	Props.solid(self, Vector3(en + 1.7, 7.2, 2.0), Vector3(end.x + TOMRUK_X[0] + en * 0.5 + 0.25, water_y - 3.5, end.z - 3.3), Color.WHITE).get_child(0).visible = false


## Kıyı karakolu: yakalanan oyuncunun önünde, askerlerin geldiği yönde (kızaktan uzağa, kıyı boyunca).
func _build_guard_post(end: Vector3) -> void:
	var post := Node3D.new()
	add_child(post)
	var base := Vector3(end.x + 33.0, water_y + 0.2, end.z + 3.5)
	base.y = surface_h(base.x, base.z)      # yamaca kesilmiş set (ground_h); her parça kendi yerinin zeminine oturur
	var otur := func(p: Vector3, ek := 0.0) -> Vector3: return Vector3(p.x, surface_h(p.x, p.z) + ek, p.z)
	# Çardak: dört direk, hasır dam
	# Kutu dam ve kutu sedirdi: kazıklara gerili branda, altında kalas sedir, testi ve kâse
	var ek := Node3D.new()
	add_child(ek)
	MUTFAK.tente(ek, base, Vector2(2.8, 2.2), Color("c2ae84"), Color("7a3a28"))
	var sd: Vector3 = otur.call(base + Vector3(0.3, 0, 0.6))
	MUTFAK.kalaslar(ek, [[Vector3(1.7, 0.045, 0.17), sd + Vector3(0, 0.42, -0.18), Color("7a5a3a")], [Vector3(1.66, 0.045, 0.17), sd + Vector3(0.01, 0.42, 0.0), Color("85633f")],
		[Vector3(1.7, 0.045, 0.17), sd + Vector3(0, 0.42, 0.18), Color("6e5033")]])
	MUTFAK.direkler(ek, [[sd + Vector3(-0.7, -0.12, -0.2), sd + Vector3(-0.66, 0.41, -0.14), 0.035], [sd + Vector3(-0.7, -0.12, 0.2), sd + Vector3(-0.66, 0.41, 0.14), 0.035],
		[sd + Vector3(0.7, -0.12, -0.2), sd + Vector3(0.66, 0.41, -0.14), 0.035], [sd + Vector3(0.7, -0.12, 0.2), sd + Vector3(0.66, 0.41, 0.14), 0.035]], Color("5f4329"), 51)
	MUTFAK.kati(ek, Vector3(1.7, 0.45, 0.54), sd + Vector3(0, 0.22, 0))
	MUTFAK.esya(ek, "esya/el/esya_testi", sd + Vector3(0.62, 0.44, 0.02), Vector3(0.2, 0.34, 0.2), 30.0)
	MUTFAK.esya(ek, "esya/el/esya_corba_kasesi", sd + Vector3(0.3, 0.44, 0.06), Vector3(0.17, 0.075, 0.17), 0.0)
	# Nöbet ateşi: taş halkası, kütükler, kor; üstünde ince duman
	var fire := base + Vector3(-3.2, 0, -1.6)
	fire.y = maxf(water_y + 0.2, surface_h(fire.x, fire.z))
	var tr := RandomNumberGenerator.new()
	tr.seed = 77
	var ts: Array = []
	for a in 9:
		var ang := TAU * a / 9.0
		ts.append([fire + Vector3(cos(ang) * 0.47, -0.01, sin(ang) * 0.47), tr.randf_range(0.17, 0.25), false])
	Moloz.serp(ek, ts, tr, "OcakTasi")
	var od: Array = []
	for a in 6:
		var ang := TAU * a / 6.0 + 0.3
		od.append([fire + Vector3(cos(ang) * 0.36, 0.02, sin(ang) * 0.36), fire + Vector3(-cos(ang) * 0.05, 0.3 + 0.05 * (a % 3), -sin(ang) * 0.05), 0.042])
	MUTFAK.direkler(ek, od, Color("4a3422"), 52)
	var kor := Node3D.new()
	kor.name = "NobetAtesi"
	ek.add_child(kor)
	kor.position = fire
	MUTFAK.koz_yatagi(kor, 0.0, 0.3, 53)
	# Çekili kayıklar (biri ters, biri yan yatık) ve kuruyan ağ
	for k in 2:
		var bp: Vector3 = otur.call(base + (Vector3(4.0, 0, 2.6) if k == 0 else Vector3(-6.6, 0, 2.4)), -0.05)      # kumsalın suya bakan şeridi koşulacak kadar boş
		var hull := LowPoly.hull([
			{"z": -2.6, "w": 0.05, "top": 0.75, "bottom": 0.35},
			{"z": -1.6, "w": 0.6, "top": 0.55, "bottom": -0.05},
			{"z": 0.5, "w": 0.75, "top": 0.5, "bottom": -0.1},
			{"z": 2.0, "w": 0.6, "top": 0.55, "bottom": -0.05},
			{"z": 2.5, "w": 0.35, "top": 0.7, "bottom": 0.2},
		], Color("6b4428"), Color("3f6f8a") if k == 0 else Color("8a3a2a"), 0.4)
		# Zeminin eğimine yatar: burnu ve kıçı aynı anda yere yakın
		var by := 0.6 + k * 0.5
		var yon := Vector3(sin(by), 0, cos(by))
		var on: Vector3 = otur.call(bp - yon * 1.6)
		var art: Vector3 = otur.call(bp + yon * 1.6)
		hull.position = Vector3(bp.x, (on.y + art.y) * 0.5 + 0.09, bp.z)
		hull.basis = Basis.looking_at((on - art).normalized(), Vector3.UP) * Basis(Vector3.BACK, 0.0 if k == 0 else 0.35)
		post.add_child(hull)
		var kb := MUTFAK.kati(ek, Vector3(1.35, 0.72, 4.4), hull.position + Vector3(0, 0.24, 0))
		kb.basis = hull.basis
		Props.cyl(post, 0.025, 2.2, otur.call(bp + Vector3(0.9, 0, 0.2), 0.12), Color("c9a878"), Vector3(0, 30.0 + k * 40.0, 88), 4)
	MUTFAK.direkler(ek, [[otur.call(base + Vector3(-1.03, 0, 2.6), -0.25), base + Vector3(-1.0, 1.95, 2.6), 0.05], [otur.call(base + Vector3(1.43, 0, 2.62), -0.25), base + Vector3(1.4, 1.95, 2.6), 0.05]], Color("6b4a2e"), 54)
	Kit.balik_agi(ek, base + Vector3(-1.0, 1.82, 2.6), base + Vector3(1.4, 1.82, 2.6), 1.3, Color("8a7f5c"), 55)      # düz levhaydı
	Stage.rope(post, base + Vector3(-1.0, 1.85, 2.6), base + Vector3(1.4, 1.85, 2.6), 0.08, 0.018)
	Props.bake_static(post, post.get_children().filter(func(c): return not (c is MeshInstance3D and (c as MeshInstance3D).has_meta("rope"))))
	# Karakoldan kıyı boyunca çiğnenmiş patika (askerler buradan gelir)
	var path := Rect2(end.x + 12.0, end.z + 0.5, 20.0, 2.0)
	var beach := func(x: float, z: float) -> float: return maxf(surface_h(x, z), water_y + 0.2)
	Nature.ground_detail(self, path, "footprint", 0.9, 94, beach)
	Nature.ground_detail(self, path, "wet", 0.25, 95, beach)
	# Görünen alev ve ince, yükselip kaybolan duman (tur 3: eskiden ateşi görünmeyen iri gri duman topları havada asılı
	# duruyordu)
	_post_fire = Node3D.new()
	add_child(_post_fire)
	_post_fire.position = fire
	Flame.add(_post_fire, Vector3(0, 0.1, 0), 0.4, 0.6)
	Vfx.smoke_wisp(_post_fire, fire + Vector3(0, 0.7, 0), 3.2)


var _post_fire: Node3D


## Haliç üstünde ince sabah sisi: suyun hemen üstünde yayvan, kenarı yumuşak, yarı saydam katmanlar (tek çoklu ağ).
func _build_mist() -> void:
	var end := end_point()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.orientation = PlaneMesh.FACE_Y
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.93, 0.9, 0.86, 1.0);
uniform float gece = 0.0;
uniform float yogun = 1.0;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = clamp(1.0 - dot(d, d), 0.0, 1.0);
	float drift = 0.85 + 0.15 * sin(TIME * 0.1 + UV.x * 6.0);
	ALBEDO = tint.rgb * mix(vec3(1.0), vec3(0.07, 0.09, 0.14), gece);      // ışıksız gölgelendirici: gece beyaz parlamasın
	// Yatık dörtgene yandan bakınca ince, boydan boya açık bir çizgi oluyordu (denizdeki göz suya yakın): o açıda söner
	ALPHA = r * r * 0.32 * drift * yogun * smoothstep(0.03, 0.22, abs(dot(NORMAL, VIEW)));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_sis_mat = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 2204
	var xs: Array = []
	for i in 22:
		var p := Vector3(end.x + rng.randf_range(-160, 120), water_y + rng.randf_range(0.6, 3.0), end.z - rng.randf_range(35, 300))
		var sc := Vector3(rng.randf_range(40, 90), 1, rng.randf_range(10, 22))
		xs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(sc), p))
	var mi := Scenery.scatter(self, q, xs, [], m)
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)


func _place_on_ground(node: Node3D, x: float, z: float) -> void:
	node.position = Vector3(x, surface_h(x, z), z)
	add_child(node)


## Görünen arazinin yüzeyi (_build_terrain'in üç ızgarasından biri): ground_h köşeler arasında görünen yüzeyden
## sapar; ırgat askerleri, çadırlar, ağaçlar yamaçta havada kalıyor ya da toprağa gömülüyordu.
func surface_h(x: float, z: float) -> float:
	var end_z := end_point().z
	var edge := YOL_KENARI
	if in_world and absf(x) > KENAR:
		if x > 0.0:
			return _yuzey(3, x, z, KENAR, KUSAK_D, end_z - 10.0, KENAR_ARKA, 15, 90)
		return _yuzey(4, x, z, -KUSAK_B, -KENAR, end_z - 10.0, KENAR_ARKA, 8, 90)
	if x >= edge:
		return _yuzey(0, x, z, edge, 110.0, end_z - 10.0, 160.0, 36, 90)
	if x <= -edge:
		return _yuzey(1, x, z, -110.0, -edge, end_z - 10.0, 160.0, 36, 90)
	if z >= 4.0:
		return _yuzey(2, x, z, -edge, edge, 4.0, 160.0, 4, 30)
	return ground_h(x, z)


## HIZ: LowPoly.surface_y'nin aynısı; duran arazinin köşe yükseklikleri bir kez sorulup saklanır (SiegeField.surf gibi; 64 bit).
## Yürüyen kızaklar ve öküz takımları her karede aynı köşelerin yüksekliğini baştan hesaplatıyordu
var _kose_y: Array[PackedFloat64Array] = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]

func _yuzey(k: int, x: float, z: float, x0: float, x1: float, z0: float, z1: float, nx: int, nz: int) -> float:
	var dx := (x1 - x0) / nx
	var dz := (z1 - z0) / nz
	var fx := (x - x0) / dx
	var fz := (z - z0) / dz
	if fx < 0.0 or fz < 0.0 or fx > nx or fz > nz:
		return ground_h(x, z)
	if _kose_y[k].is_empty():
		var bos := PackedFloat64Array()
		bos.resize((nx + 1) * (nz + 1))
		bos.fill(NAN)
		_kose_y[k] = bos
	var i := mini(int(fx), nx - 1)
	var j := mini(int(fz), nz - 1)
	var u := fx - i
	var v := fz - j
	var s := j * (nx + 1) + i
	var hb := _kose(k, s + 1, x0 + (i + 1) * dx, z0 + j * dz)
	var hc := _kose(k, s + nx + 1, x0 + i * dx, z0 + (j + 1) * dz)
	if u + v <= 1.0:
		var ha := _kose(k, s, x0 + i * dx, z0 + j * dz)
		return ha + (hb - ha) * u + (hc - ha) * v
	var hd := _kose(k, s + nx + 2, x0 + (i + 1) * dx, z0 + (j + 1) * dz)
	return hd + (hc - hd) * (1.0 - u) + (hb - hd) * (1.0 - v)


func _kose(k: int, s: int, x: float, z: float) -> float:
	var y := _kose_y[k][s]
	if is_nan(y):
		y = ground_h(x, z)
		_kose_y[k][s] = y
	return y


## Yokuş boyunca s, kenardan uzaklık -> dünya x, z
func _side_xz(s: float, side: int, dist: float) -> Vector2:
	var p := s_to_world(s, side * (WIDTH / 2.0 + dist))
	return Vector2(p.x, p.z)


func _build_sides() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 22041453
	for side in [-1, 1]:
		# Selviler (gruplar hâlinde)
		for i in 26:
			var ts := rng.randf_range(-5, LENGTH - 4)
			var td := rng.randf_range(5, 40)
			var xz := _side_xz(ts, side, td)
			var tree := Node3D.new()
			_cypress(tree, rng.randf_range(4.0, 8.0))
			if _cepte(ts, side, td, 1.5) or _reserved(ts, side, td, 1.1) or xz.x > end_point().x + 23.0 and xz.x < end_point().x + 47.0 and xz.y < end_point().z + 13.0:
				tree.free()      # kıyı nöbet yerinin seti
				continue
			_place_on_ground(tree, xz.x, xz.y)
		# Çadırlar
		for i in 6:
			var cs2 := 10.0 + i * 20.0 + rng.randf_range(-4, 4)
			var cd2 := rng.randf_range(8, 16)
			if _reserved(cs2, side, cd2, 2.8):
				cd2 += 3.6
			var xz2 := _side_xz(cs2, side, cd2 + (3.0 if _cepte(cs2, side, cd2, 2.6) else 0.0))
			var tent := Node3D.new()
			_tent(tent, rng.randf() > 0.5)
			var ty := rng.randf_range(-20, 20)
			var yol0 := _side_xz(10.0 + i * 20.0, side, 0.0) - xz2
			ty += rad_to_deg(atan2(-yol0.x, -yol0.y))      # kapısı kızak yoluna bakar
			tent.rotation_degrees.y = ty
			# Yamaçta merkezden oturan çadırın bir yanı havada kalıyordu (uzaktan havada beyaz bir levha gibi): en alçak
			# köşeye oturur, yokuş yukarı yanı toprağa girer; altında düzlenmiş toprak (koyu yayvan taban)
			var low := INF
			for cx: float in [-1.3, 1.3]:
				for cz: float in [-1.3, 1.3]:
					var q := Vector3(cx, 0, cz).rotated(Vector3.UP, deg_to_rad(ty))
					low = minf(low, surface_h(xz2.x + q.x, xz2.y + q.z))
			tent.position = Vector3(xz2.x, low - 0.05, xz2.y)
			add_child(tent)
			if tent.has_meta("model"):      # 4 m'lik gerçek çadır: yamaca kesilmiş, kenarı dökülmüş toprak set
				var hi := -INF
				for a in 8:
					hi = maxf(hi, surface_h(xz2.x + cos(a * TAU / 8.0) * 1.9, xz2.y + sin(a * TAU / 8.0) * 1.9))
				tent.position.y = lerpf(low - 0.05, hi, 0.35)
				_duz_set(tent.position)
			else:
				Props.make_solid(Props.cyl(tent, 1.75, 0.9, Vector3(0, -0.38, 0), Color("6e5638"), Vector3.ZERO, 9, 1.95))
			BitkiKit.govde(tent, Vector3.ZERO, 1.7, 2.4)      # içinden yürünmesin (night.gd _tent_body gibi)
		# Kızak ekipleri (ne yaptıkları uzaktan anlaşılsın):
		#   ırgat: dört asker kolları iterek dönen makarayı çevirir, halat kızağa iner
		#   yağcı: kovadan kızak kütüklerine iç yağı atar ("yağlı kızak")
		#   gözcü: yanından geçen Tolga'ya döner, gösterip bağırır
		for i in 9:
			var s3 := 6.0 + i * 13.0
			var coat: Color = [Color("b3262d"), Color("2f5fa8"), Color("3f7a3a"), Color("c98a3a")][i % 4]
			if _cepte(s3, side, 1.0, 3.0):
				continue      # yol ayrımının cebi: ırgat, yağcı, gözcü döşemenin üstüne kurulmaz
			match i % 3:
				0:
					var xz3 := _side_xz(s3, side, 3.2)
					var cap := _capstan(coat)
					# Irgat yamaçta: dönen askerler eğimde yarı havada yarı gömülü dolaşıyordu. Düz kalas döşeme: üstü
					# çemberin en yüksek zemininde, altı en alçağının altına iner
					var hi := -INF
					var lo := INF
					for k in 12:
						var a := TAU * k / 12.0
						var gy := surface_h(xz3.x + cos(a) * 2.5, xz3.y + sin(a) * 2.5)
						hi = maxf(hi, gy)
						lo = minf(lo, gy)
					hi = maxf(hi, surface_h(xz3.x, xz3.y))
					# Ahşap platform (tur 3): kalaslar ve altında iki kiriş, yokuş aşağı yanı kazıklara oturur; çevresinde
					# ırgatı çevirenlerin çiğnediği toprak halkası. Eskiden yamaçtan taşan kalın, düz bej bir pasta dilimiydi.
					var dk := Node3D.new()
					add_child(dk)
					dk.position = Vector3(xz3.x, hi + 0.05, xz3.y)
					dk.rotation.y = rng.randf_range(0.0, PI)
					# Çap 4,8 m: makarayı iterek dönenlerin geride gergin bacağı da kalasa basar (4 m'lik döşemede kenardan
					# boşluğa sarkıyordu)
					for j in 9:
						var u := -2.4 + j * 0.6
						var ln := 2.0 * sqrt(maxf(0.36, 6.25 - u * u)) - rng.randf_range(0.0, 0.15)
						var pc := Color("8a6a44").lerp(Color("a07c50"), rng.randf()).darkened(0.05 if j % 2 == 0 else 0.15)
						Props.box(dk, Vector3(0.56, 0.07, ln), Vector3(u, -0.035, rng.randf_range(-0.06, 0.06)), pc, Vector3(0, rng.randf_range(-1.5, 1.5), 0))
					for bz: float in [-0.95, 0.95]:
						Props.box(dk, Vector3(4.8, 0.14, 0.18), Vector3(0, -0.14, bz), Color("5f4329"))
					# Döşemenin çarpışması (eski dolu dilimin yerine): makarayı çevirenler kalasa basar, zemine inmez
					# (üçgen yüzeyli şekil: Unclip görünen zemin sayar; yoksa dinlenen askerleri araziye indiriyordu)
					var dcol := StaticBody3D.new()
					var dcs := CollisionShape3D.new()
					var dcy := CylinderMesh.new()
					dcy.top_radius = 2.45
					dcy.bottom_radius = 2.45
					dcy.height = 0.14
					dcy.radial_segments = 12
					dcy.rings = 1
					dcs.shape = dcy.create_trimesh_shape()
					dcs.position = Vector3(0, -0.07, 0)
					dcol.add_child(dcs)
					dk.add_child(dcol)
					for k in 6:
						var a := TAU * k / 6.0 + 0.3
						var pp := dk.to_global(Vector3(cos(a) * 2.1, 0, sin(a) * 2.1))
						var gy := surface_h(pp.x, pp.z)
						var ph := (dk.global_position.y - 0.2) - gy + 0.12
						if ph > 0.12:
							Props.cyl(self, 0.09, ph, Vector3(pp.x, gy - 0.12 + ph * 0.5, pp.z), Color("4e3a26"), Vector3.ZERO, 6)
					for k in 16:
						var a := TAU * k / 16.0 + rng.randf_range(-0.15, 0.15)
						var rr := rng.randf_range(2.6, 3.3)
						_deck_mud.append(Vector3(xz3.x + cos(a) * rr, 0, xz3.y + sin(a) * rr))
					cap.position = Vector3(xz3.x, hi + 0.05, xz3.y)
					cap.set_meta("no_bake", true)
					# Irgatın halatı yokuş aşağıdaki kütük kızağına gider (_build_crews); eskiden kızağın kenarındaki
					# bir kazığa, oradan 11 m boşluğa uzanıyordu: hiçbir şeye bağlı değildi
					cap.set_meta("s3", s3)
					cap.set_meta("side", side)
					add_child(cap)
					_capstans.append(cap)
					_bake_capstan(cap)
				1:
					var xz4 := _side_xz(s3, side, 0.9)
					var gr := Soldier.new(coat, "grease", "turban" if i % 2 == 0 else "bork")
					gr.set_meta("no_turn", true)      # kadırgadan geri sıçrarken yüzü kızağa dönük kalır
					_place_on_ground(gr, xz4.x, xz4.y)
					gr.face_toward(s_to_world(s3 + 1.0, 0.0))
					var pail := Node3D.new()
					MUTFAK.esya(pail, "esya/el/esya_yag_kovasi", Vector3.ZERO, Vector3(0.42, 0.42, 0.42), i * 67.0)
					var pxz := _side_xz(s3 - 0.8, side, 1.4)
					_place_on_ground(pail, pxz.x, pxz.y)
					# Kadırga geçerken kovasıyla geri sıçrar (_work_tick)
					var out_xz := _side_xz(s3, side, 2.1)
					_greasers.append({"sol": gr, "home": gr.position, "out": Vector3(out_xz.x, surface_h(out_xz.x, out_xz.y), out_xz.y),
						"s": s3, "away": false})
				_:
					# Takoz çakan (tur 3: eskiden kolları yarı açık, boşta bekleyen gözcü): yere yatırılmış kütüğün altına
					# tokmakla takoz çakar; kaçan yanından geçerken döner, gösterip bağırır; kadırga gelince kaçışır.
					var xz5 := _side_xz(s3, side, 1.6)
					var sol := Soldier.new(coat, "stand", "bork" if i % 2 == 0 else "turban")
					sol.set_meta("spk", "SPK_SOLDIER")       # "Çekil!", "Yakalayın!": kartta en yakın bağıran
					sol.set_meta("no_turn", true)
					_place_on_ground(sol, xz5.x, xz5.y)
					var tt := s_to_world(s3, side * (WIDTH / 2.0 + 0.6))
					sol.face_toward(Vector3(tt.x, sol.global_position.y, tt.z))
					sol.rig.activity = "hammer"
					var ml := _mallet(sol)
					var fwd5 := sol.global_basis.z.normalized()
					var wk := sol.global_position + fwd5 * 0.62
					wk.y = surface_h(wk.x, wk.z)
					# G30d: kütük tek ahşap dilinde (kutuk_xf); GMODEL=0 ilkel silindir
					if kutuk_xf(self, 0.2, 1.8, Transform3D(Basis.from_euler(Vector3(0, atan2(fwd5.x, fwd5.z), PI * 0.5)), wk + Vector3(0, 0.2, 0))) == null:
						var lgn := Props.cyl(self, 0.2, 1.8, wk + Vector3(0, 0.2, 0), C_LOG, Vector3(90, rad_to_deg(atan2(fwd5.x, fwd5.z)) + 90.0, 0), 8)
						lgn.rotation = Vector3(0, atan2(fwd5.x, fwd5.z), PI * 0.5)
					Props.prism(self, Vector3(0.22, 0.14, 0.2), wk + Vector3(0, 0.07, 0) - fwd5 * 0.18, Color("b08a5c"), Vector3(0, rad_to_deg(atan2(fwd5.x, fwd5.z)), 0))
					_spotters.append({"sol": sol, "blown": false, "rot": sol.global_rotation.y, "mallet": ml})
		# Öküz takımları: _build_crews (koşumlu, kütük kızağına bağlı; eskiden kutu öküzler boşta duruyordu)
		# Fıçılar, sandıklar, yağ kovaları, kütük yığınları
		for i in 12:
			var ps := rng.randf_range(4, LENGTH - 6)
			var pd := rng.randf_range(0.9, 3.0)
			# İş alanına (kızak yolu, halat ekibi, yoldan sıçrayanın ineceği yer) düşen eşya biraz öteye kayar. Pay eşyanın
			# yarı boyu kadar (0.99.138: 2,4 m'lik kütük yığını 1 m payla öküz takımının gövdesine giriyordu, VISAUDIT icice);
			# yer bulunamazsa eşya konmaz (rastgele sayı sırası aynı kalsın diye dönüş sayısı yine çekilir)
			var pay: float = [0.75, 0.9, 0.55, 1.6][i % 4]
			if _reserved(ps, side, pd, pay):
				var bos := false
				for kay: float in [-3.6, 3.6, -7.2, 7.2, -10.8, 10.8]:
					if ps + kay > 2.0 and ps + kay < LENGTH - 2.0 and not _reserved(ps + kay, side, pd, pay):
						ps += kay
						bos = true
						break
				if not bos:
					rng.randf_range(0, 360)
					continue
			var xz5 := _side_xz(ps, side, pd)
			var prop := Node3D.new()
			match i % 4:
				0:
					var fc := MeshInstance3D.new()      # sekizgen düz silindirdi: çemberli, karınlı fıçı
					fc.mesh = Props.fici_ag(0.36, 0.82, Color("6f5034"))
					fc.material_override = Props.fici_mat()
					fc.position.y = 0.41
					prop.add_child(fc)
				1:
					MUTFAK.esya(prop, "seri/sandik", Vector3.ZERO, Vector3(0.84, 0.6, 0.64), 0.0, {"doygunluk": 0.3, "ton": Color(0.8, 0.7, 0.58)})
					# Kapağı bombeli modelin üstüne ikinci sandık yamuk oturuyordu: küçük sandık yanında yerde, büyüğün üstünde çuval
					MUTFAK.esya(prop, "seri/sandik", Vector3(0.86, 0, 0.12), Vector3(0.6, 0.45, 0.5), 24.0, {"doygunluk": 0.3, "ton": Color(0.86, 0.76, 0.62)})
					MUTFAK.cuval(prop, Vector3(-0.04, 0.55, 0.0), Vector3(0.56, 0.36, 0.44), 12.0)
				2:
					# Düz siyah silindirdi: kızağa sürülen iç yağının kovası
					MUTFAK.esya(prop, "esya/el/esya_yag_kovasi", Vector3.ZERO, Vector3(0.42, 0.42, 0.42), 0.0)
				3:
					for r in 3:
						for c in 3 - r:
							if kutuk(prop, 0.2, 2.4, Vector3(-0.4 + c * 0.42 + r * 0.21, 0.2 + r * 0.36, 0), Vector3(90, 0, 0)) == null:
								Props.cyl(prop, 0.2, 2.4, Vector3(-0.4 + c * 0.42 + r * 0.21, 0.2 + r * 0.36, 0), C_LOG, Vector3(90, 0, 0), 8)
			prop.rotation_degrees.y = rng.randf_range(0, 360)
			_place_on_ground(prop, xz5.x, xz5.y)
			_kenar_dolu.append(Vector3(ps, side, 1.5))
			Props.solid_model(prop, 0.9)      # fıçı, sandık, kova, kütük yığını: içinden yürünmesin
	# Irgat platformlarının çevresinde çiğnenmiş toprak halkası
	if not _deck_mud.is_empty():
		Nature._scatter_at(self, "mud", _deck_mud, 77, func(x: float, z: float) -> float: return surface_h(x, z))
		Nature._scatter_at(self, "footprint", _deck_mud.slice(0, _deck_mud.size() / 2), 78, func(x: float, z: float) -> float: return surface_h(x, z))
	_build_side_dressing()
	_build_work_stations()
	_build_mesaleler()


var _kenar_dolu: Array[Vector3] = []      # yol kenarında eşya ve iş yeri: [s, yan, yarı boy]
var _mesale: Array = []                   # Night kaydı [alev, ışık, sırık]: gündüz sönük; gün akışı gelince gece yanar (_gece_bagla)


## Yol kenarı meşaleleri: ırgatların başında ve aralarında. Bölüm 2'de (sabah) sönük durur
func _build_mesaleler() -> void:
	for m: Array in [[4.2, -1], [4.2, 1], [43.2, -1], [43.2, 1], [82.2, -1], [82.2, 1], [23.0, 1], [64.0, -1], [121.0, 1], [121.0, -1], [-14.0, -1], [-14.0, 1]]:
		var s := 0.0
		var enb := -INF
		for k in 13:      # yakındaki en boş yer
			var d: float = float(m[0]) + (k / 2 + k % 2) * 0.5 * (1.0 if k % 2 == 0 else -1.0)
			var bos := 3.0
			for q: Vector3 in _kenar_dolu:
				if int(q.y) == int(m[1]):
					bos = minf(bos, absf(q.x - d) - q.z)
			if _reserved(d, int(m[1]), 0.35, 0.2):
				bos -= 2.0
			if bos > enb + 0.05:
				enb = bos
				s = d
		var xz := _side_xz(s, int(m[1]), 0.35)
		Night.torch(self, Vector3(xz.x, surface_h(xz.x, xz.y), xz.y), 2.2)
		_mesale.append(Night._mesaleler.back())
	Night.mesaleler(self, false)


## Gün akışı (acikdunya/gun_akisi.gd) kuruluysa: meşaleler ve nöbet ateşi saatle yanar, sabah sisi saate göre incelir ve kararır.
## Bölüm 2'nin kendisi 22 Nisan sabahıdır; akış yokken hiçbir şey değişmez.
var _akis: Node
var _akis_t := 0.0
var _sis_mat: ShaderMaterial
var _sirik_yanik := false


func _gece_bagla(delta: float) -> void:
	_akis_t -= delta
	if _akis_t > 0.0:
		return
	_akis_t = 0.5
	# kurulu değilse yüklenmez: açık dünya betiklerini oyun sürerken derlemek 0,2 sn takılmaydı (hayat_yakin.gd _saat_oku ile aynı kural)
	var ak = load("res://scripts/acikdunya/gun_akisi.gd").ornek if ResourceLoader.has_cached("res://scripts/acikdunya/gun_akisi.gd") else null
	if not is_instance_valid(ak) or not (ak as Node).is_node_ready():
		return
	if _akis != ak:
		_akis = ak
		for m: Array in _mesale:
			ak.mesale_ekle(m[1], [m[0]])
		if _post_fire:
			var l := OmniLight3D.new()
			l.light_color = Color("ff9a40")
			l.light_energy = 1.3
			l.omni_range = 7.0
			l.set_meta("base", 1.3)
			l.set_meta("gun_disi", true)      # aşağıda elle eklenir (iki kez eşlenmesin)
			l.visible = false
			_post_fire.add_child(l)
			l.position = Vector3(0, 0.9, 0)
			ak.mesale_ekle(l, [], true)
	var gece := 1.0 - smoothstep(-7.0, 0.5, float(ak.y))
	if (gece > 0.5) != _sirik_yanik:
		_sirik_yanik = gece > 0.5
		for m: Array in _mesale:
			if is_instance_valid(m[2]):
				(m[2] as MeshInstance3D).material_override = Night._sirik_mat if _sirik_yanik else MUTFAK.damar_mat()
	if _sis_mat:
		_sis_mat.set_shader_parameter("gece", gece)
		_sis_mat.set_shader_parameter("yogun", 1.0 - 0.75 * smoothstep(9.0, 11.5, float(ak.saat)) * (1.0 - smoothstep(20.0, 22.0, float(ak.saat))))


## G30d: bağlı atların dünya noktaları (yamaç süsü; zemin ayrıntısı bunların çevresini boş bırakır)
var _at_nok: Array = []
const AT_ARA := 2.1


func _at_yakin(x: float, z: float) -> bool:
	for p: Vector3 in _at_nok:
		# atın gövdesi kendi z'si boyunca ±1,2 m (kazık ve baş dahil): 1,2 m çevresi
		if Vector2(x - p.x, z - p.z).length() < 2.4:
			return true
	return false


## Yamaçlar boş kalmasın: yokuş boyunca iki yanda yağ kazanları (katran kaynatan ocaklar), çuval ve sandık
## yığınları, halat kangalları, arabalar, bağlı atlar, işçi kümeleri (tek birleşik ağ örgüsü).
func _build_side_dressing() -> void:
	var d := Dressing.new(1453)
	var rng := d.rng
	var jobs: Array = []          # Crowd öğeleri (iş başındaki figürler)
	var props := Node3D.new()     # işlerin nesneleri (kütük, fırça, kangal, kâğıt): tek ağa pişer
	add_child(props)
	var vig := 0
	for yer: Array in [[-1, 2.0, LENGTH - 4.0], [1, 2.0, LENGTH - 4.0], [-1, -UST - 4.0, 0.0], [1, -UST - 4.0, 0.0]]:
		var side: int = yer[0]
		var s: float = yer[1]
		while s < float(yer[2]):
			var dist := rng.randf_range(3.2, 12.0)
			# Irgat kızağının yolu, öküz kızağı, halat ekipleri: küme oraya düşerse yamaçta biraz daha yukarı çıkar
			if _reserved(s, side, dist, 1.8):
				dist += 3.5
			# Yamacın en düz yeri (kümenin parçaları eğimde havada kalmasın): birkaç uzaklık denenir
			var best_d := dist
			var best_k := INF
			for dd: float in [dist, dist + 1.5, dist - 1.0, dist + 3.0]:
				if dd < 3.0 or _reserved(s, side, dd, 1.8):
					continue
				var q := _side_xz(s, side, dd)
				var k := _tilt(q.x, q.y).length()
				if k < best_k:
					best_k = k
					best_d = dd
			dist = best_d
			var xz := _side_xz(s, side, dist)
			var gp := Vector3(xz.x, surface_h(xz.x, xz.y), xz.y)
			var fy := rng.randf() * TAU
			# Kümenin çerçevesi arazinin eğimine yatar (tur 3): düz çerçevede kurulan sandık, kova, saman yokuş aşağı yanında
			# havada kalıyor ("gölgesi kaymış kutu"), yokuş yukarı yanında gömülüyordu
			var gr := _tilt(xz.x, xz.y)
			var nrm := Vector3(-gr.x, 1.0, -gr.y).normalized()
			var tb := Basis(Vector3.UP, fy)
			var ax := Vector3.UP.cross(nrm)
			if ax.length() > 0.001:
				tb = Basis(ax.normalized(), Vector3.UP.angle_to(nrm)) * tb
			d.at(gp, fy)
			d.set("_frame", Transform3D(tb, gp - nrm * 0.04))
			var to_track := Vector3(-side, 0, 0)
			match rng.randi() % 7:
				0:
					d.hearth(Vector3.ZERO)
					# Ocağın başında biri değnekle közü karıştırır, öbürü kucağında odunla gelir (tur 3: eskiden ikisi de
					# kolları yanda ateşe bakıyordu)
					var fc := gp
					var at1 := gp + Vector3(cos(fy), 0, -sin(fy)) * 0.95
					_job_stir(jobs, props, at1, fc, rng)
					var at2 := gp + Vector3(cos(fy + 2.4), 0, -sin(fy + 2.4)) * 1.7
					_job_carry(jobs, props, at2, (fc - at2).normalized(), "wood", rng)
				1: d._c_sacks()
				2: d._c_barrels()
				3:
					d.rope_coil(Vector3.ZERO)
					d.rope_coil(Vector3(0.8, 0, 0.3))
					d.crates(Vector3(0, 0, 1.0))
				4:
					# Araba yamaçla birlikte 30 derece yan yatıyordu: eğimde altına set düzlenir, araba dik durur
					if gr.length() > 0.14:
						d.set("_frame", Transform3D(Basis(Vector3.UP, fy), gp))
						_duz_set(gp, 0.95)
					d.cart(Vector3.ZERO)
				5:
					var hc := [Color("6a4028"), Color("3a2a1e"), Color("c8b8a0"), Color("8a5a38")]
					for k in 2:
						# G30d (DÜZELTME 23): iki at 2,1 m arayla (1,3 m'de gerçek ölçülü at modelleri iç içe giriyordu); rng
						# çağrıları aynı sırada; atın noktası yamaç çalılarının dışında kalsın diye kaydedilir
						var hp := Vector3(k * AT_ARA, 0, rng.randf_range(-0.3, 0.3))
						d.horse(hp, hc[rng.randi() % hc.size()])
						_at_nok.append(d._frame * hp)
				_:
					# İş başında küçük ekip (eskiden üç asker yan yana, aynı duruşta, kollar yanda bekliyordu)
					var along := Vector3(0, 0, -1).rotated(Vector3.UP, rng.randf_range(-0.4, 0.4))
					match vig % 4:
						0:
							_job_log_pair(jobs, props, gp, along, rng)
						1:
							_job_grease(jobs, props, gp, to_track, rng)
						2:
							_job_carry(jobs, props, gp, to_track.rotated(Vector3.UP, 0.6), "coil", rng)
							_job_hammer(jobs, props, gp + along * 1.6 + to_track * 0.4, -to_track, rng)
						_:
							_job_report(jobs, props, gp, to_track, rng)
					vig += 1
			s += rng.randf_range(5.0, 9.0)
	_is_bitir()
	_seat_instances(d.build(self))
	Crowd.yumusak(self, jobs)
	for c in Crowd.place(self, jobs, true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Props.bake_static(props, props.get_children())


## Arazinin eğimi (x, z yönünde m/m), 1,4 m'lik açıklıkla.
func _tilt(x: float, z: float) -> Vector2:
	return Vector2((surface_h(x + 1.4, z) - surface_h(x - 1.4, z)) / 2.8, (surface_h(x, z + 1.4) - surface_h(x, z - 1.4)) / 2.8)


# ---------------------------------------------------------------- iş başındaki figürler (tur 3)
# Her figürün bir işi ve o işin nesnesi elinde: donmuş kalabalığın (Crowd) eli, pozun pişirildiği karedeki el noktasına
# göre ölçülür (_hands) ve nesne o noktaya konur. Yan yana iki kişi aynı pozda değil.

const JOB_COATS := {"carry": Color("2f5fa8"), "paint": Color("3f7a3a"), "stir": Color("b3262d"), "hammer": Color("c98a3a"),
	"chop": Color("7a5232"), "hold_paper": Color("3f7a3a"), "arms_folded": Color("b3262d"), "whittle": Color("2f5fa8")}
static var _hand_cache := {}


## Crowd figürünün (Soldier, poz pişmiş) iki eli ve dirsekleri, figürün yerelinde: [sol el, sağ el, sol dirsek, sağ dirsek].
## G38: çizilen (pişmiş) modelin elleri (Crowd._eller); aletli işte beşinci: aletin ucu. Bebeğin eli modelinkinden 15-30 cm ayrıydı
func _hands(pose: String, hat := "bork", arm := "") -> Array:
	var ck := "%s|%s|%s" % [pose, hat, arm]
	if _hand_cache.has(ck):
		return _hand_cache[ck]
	if _is_model and GModel.acik():
		var m := Crowd.ottoman(JOB_COATS.get(pose, Color("7a5232")), hat, arm, pose)
		var e: PackedVector3Array = m.get_meta("eller", PackedVector3Array())
		if e.size() >= 5:
			_hand_cache[ck] = Array(e)
			return _hand_cache[ck]
	var sol := Soldier.new(Color.WHITE, "stand", "bork")
	sol.visible = false
	add_child(sol)
	if pose != "" and sol.rig:
		sol.rig.activity = pose
		for i in 60:
			sol.rig.update(0.1, false, false)
	var out: Array = []
	for el: Node3D in [sol.rig.elbow_l, sol.rig.elbow_r]:
		out.append(sol.to_local(el.to_global(el.get_meta("hand", Vector3(0, -0.26, 0.01)))))
	for el: Node3D in [sol.rig.elbow_l, sol.rig.elbow_r]:
		out.append(sol.to_local(el.global_position))
	remove_child(sol)
	sol.queue_free()
	_hand_cache[ck] = out
	return out


func _is_baslik(pose: String) -> String:
	return "turban" if pose in ["carry", "chop", "whittle"] else "bork"


## Figür ekler: at (yerde), yüz yönü face; boy/kilo ölçeği; döndürür: figürün dönüşümü (eller bununla dünyaya çevrilir).
func _fig(jobs: Array, at: Vector3, face: Vector3, pose: String, rng: RandomNumberGenerator, hat := "", arm := "") -> Transform3D:
	var p := Vector3(at.x, surface_h(at.x, at.z), at.z)
	var h := rng.randf_range(0.94, 1.06)
	var w := rng.randf_range(0.92, 1.15)
	var xf := Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)) * Basis.from_scale(Vector3(w, h, w)), p)
	jobs.append([xf, {"side": "O", "coat": JOB_COATS.get(pose, Color("7a5232")), "hat": hat if hat != "" else _is_baslik(pose),
		"arm": arm, "pose": pose}])
	return xf


## G38 (KUTU YASAĞI): donmuş işçilerin elindeki ve dibindeki eşya da modeldir. Aynı eşyanın bütün kopyaları tek çoklu ağ
## (_is_bitir), kutuya oturtulan katalog modeli; aletler figürle birlikte pişer (_is_arac).
## Model yoksa false: çağıran eski ilkeli kurar. GDERI_ISESYA0=1: eskisi
static var _is_model := not OS.has_environment("GDERI_ISESYA0")
const _DUZ_E := [Vector3(1, 0, 0), Vector3(0, 1, 0)]
const IS_ESYA := {
	"esya/el/esya_yag_kovasi": [AABB(Vector3(-0.17, 0, -0.17), Vector3(0.34, 0.44, 0.34)), {"e": _DUZ_E, "k": Vector3(0, 1, 0)}],
	"esya_kazan": [AABB(Vector3(-0.4, 0.14, -0.4), Vector3(0.8, 0.5, 0.8)), {"e": _DUZ_E, "k": Vector3(1, 0, 1)}],
	"esya_barut_torbasi": [AABB(Vector3(-0.2, -0.22, -0.18), Vector3(0.4, 0.5, 0.36)), {"e": _DUZ_E, "k": Vector3(1, 1, 1), "y": "merkez"}],
	"esya_tezkire_acik": [AABB(Vector3(-0.5, -0.5, -0.02), Vector3(1.0, 1.0, 0.04)), {"e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(1, 1, 0), "y": "merkez"}],
}
var _is_xs := {}      # eşya → [Transform3D]


func _is_koy(ad: String, xf: Transform3D) -> bool:
	if not _is_model or not GModel.acik() or not EsyaModel.acik():
		return false
	if not EsyaModel.var_mi(ad):
		return false
	if not _is_xs.has(ad):
		_is_xs[ad] = []
	_is_xs[ad].append(xf)
	return true


## İşin aleti figürle birlikte pişer (Crowd "tool:"): gerçek tutuş, parmaklar sapta. Eller beşliyse (model var) alet elde demektir
func _is_arac(tur: String) -> String:
	return "tool:" + tur if _is_model and GModel.acik() and EsyaModel.acik() else ""


## Yatan kütük: üstü "ust" noktasında; yerden yüksekse iki sehpanın üstünde
func _is_kutuk(props: Node3D, ust: Vector3, side: Vector3, r: float, yari: float) -> void:
	var c := ust - Vector3(0, r, 0)
	c.y = maxf(c.y, surface_h(c.x, c.z) + r)
	_rod(props, c - side * yari, c + side * yari, r, Color("7e5634"), 8)
	var fwd := side.cross(Vector3.UP)
	for k: float in [-0.68, 0.68]:
		var lp := c + side * yari * k
		var gy := surface_h(lp.x, lp.z)
		if lp.y - r - gy < 0.08:
			continue
		for y: float in [-1.0, 1.0]:
			_rod(props, Vector3(lp.x, gy, lp.z) + fwd * y * 0.24, Vector3(lp.x, lp.y - r * 0.6, lp.z) + fwd * y * 0.03, 0.04, Color("5f4329"), 5)


func _is_bitir() -> void:
	for ad: String in _is_xs:
		var m := EsyaModel.kur(ad, IS_ESYA[ad][0], IS_ESYA[ad][1])
		var xs: Array = _is_xs[ad]
		for c: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var ic := c.visible
			var x := c.transform
			var d := c.get_parent()
			while d != m:
				ic = ic and (d as Node3D).visible
				x = (d as Node3D).transform * x
				d = d.get_parent()
			if not ic or c.mesh == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = c.mesh
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, (xs[i] as Transform3D) * x)
			var y := MultiMeshInstance3D.new()
			y.name = "Is_" + ad.get_file()
			y.multimesh = mm
			y.material_override = c.material_override if c.material_override != null else c.get_active_material(0)
			y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			y.set_meta("no_walk", true)
			add_child(y)
		m.free()
	_is_xs.clear()


## İki noktayı birleştiren çubuk (sap, kütük, değnek).
func _rod(parent: Node3D, a: Vector3, b: Vector3, r: float, col: Color, seg := 6) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	# G30d: kütük rengindeki kalın çubuk kütüktür (tek ahşap dili; kutuk_xf)
	if _is_model or (col == C_LOG and r >= 0.15):      # G38: sap, değnek, odun, sehpa ayağı da (düz renkli altıgen çubuktu)
		var yk := d.normalized()
		var xk := yk.cross(Vector3.UP if absf(yk.y) < 0.95 else Vector3.RIGHT).normalized()
		if kutuk_xf(parent, r, d.length(), Transform3D(Basis(xk, yk, xk.cross(yk)), (a + b) * 0.5), col) != null:
			return
	var mi := Props.cyl(parent, r, d.length(), (a + b) * 0.5, col, Vector3.ZERO, seg)
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))


## Kütüğü iki kişi önlerinde taşır: ikisi aynı yöne yürür, kütük dördünün elinde.
func _job_log_pair(jobs: Array, props: Node3D, at: Vector3, along: Vector3, rng: RandomNumberGenerator) -> void:
	var hd := _hands("carry", _is_baslik("carry"))
	var side := Vector3.UP.cross(along).normalized()
	var x1 := _fig(jobs, at - along * 0.9, side, "carry", rng)
	var x2 := _fig(jobs, at + along * 0.9 + side * 0.1, side, "carry", rng)
	var c1: Vector3 = x1 * ((hd[0] + hd[1]) * 0.5)
	var c2: Vector3 = x2 * ((hd[0] + hd[1]) * 0.5)
	var dir := (c2 - c1).normalized()
	_rod(props, c1 - dir * 0.7, c2 + dir * 0.7, 0.17, C_LOG, 8)


## Sehpaya yatırılmış kütüğe kovadan fırçayla iç yağı sürer.
func _job_grease(jobs: Array, props: Node3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator) -> void:
	var arac := _is_arac("brush")
	var hd := _hands("paint", "bork", arac)
	var xf := _fig(jobs, at, face, "paint", rng, "", arac)
	var hand: Vector3 = xf * hd[1]
	var fwd := face.normalized()
	var side := Vector3.UP.cross(fwd).normalized()
	if hd.size() >= 5:
		var uc: Vector3 = xf * hd[4]
		_is_kutuk(props, uc + Vector3(0, -0.01, 0), side, 0.18, 1.1)
		Props.box(props, Vector3(0.5, 0.012, 0.2), uc + Vector3(0, -0.012, 0) - side * 0.3, Color("e8cf7a"))
		var kp := at - fwd * 0.1 + side * 0.55
		_is_koy("esya/el/esya_yag_kovasi", Transform3D(Basis(Vector3.UP, kp.x * 3.0), Vector3(kp.x, surface_h(kp.x, kp.z), kp.z)))
		return
	# Kütük elin önünde, fırçanın ucu kütüğün üstünde
	var top := hand + fwd * 0.28 + Vector3(0, -0.12, 0)
	var ly := top.y - 0.18
	var lc := Vector3(top.x, ly, top.z)
	_rod(props, lc - side * 1.1, lc + side * 1.1, 0.18, Color("7e5634"), 8)
	for k: float in [-0.75, 0.75]:
		var lp := lc + side * k
		var gy := surface_h(lp.x, lp.z)
		_rod(props, Vector3(lp.x, gy, lp.z) - fwd * 0.2, Vector3(lp.x, ly, lp.z), 0.04, Color("5f4329"), 5)
		_rod(props, Vector3(lp.x, gy, lp.z) + fwd * 0.2, Vector3(lp.x, ly, lp.z), 0.04, Color("5f4329"), 5)
	Props.box(props, Vector3(0.5, 0.012, 0.2), lc + Vector3(0, 0.175, 0) - side * 0.3, Color("e8cf7a"))
	_rod(props, hand - Vector3(0, 0.05, 0), top + Vector3(0, 0.03, 0), 0.015, Color("6a4a2c"), 5)
	Props.box(props, Vector3(0.09, 0.06, 0.05), top, Color("d8c090"))
	var bk := at - fwd * 0.1 + side * 0.55
	bk.y = surface_h(bk.x, bk.z)
	if not _is_koy("esya/el/esya_yag_kovasi", Transform3D(Basis(Vector3.UP, bk.x), bk)):
		Props.cyl(props, 0.16, 0.3, bk + Vector3(0, 0.15, 0), Color("6b4a2e"), Vector3.ZERO, 8)
		Props.cyl(props, 0.145, 0.02, bk + Vector3(0, 0.29, 0), Color("e0c878"), Vector3.ZERO, 8)


## Ocağı / kazanı değnekle karıştırır (değnek elden közün içine).
func _job_stir(jobs: Array, props: Node3D, at: Vector3, fire: Vector3, rng: RandomNumberGenerator, uc_y := 0.1) -> void:
	var arac := _is_arac("paddle")
	var hd := _hands("stir", "bork", arac)
	var face := fire - at
	face.y = 0.0
	var xf := _fig(jobs, at, face.normalized(), "stir", rng, "", arac)
	if hd.size() >= 5:
		return
	var hand: Vector3 = xf * hd[1]
	var tip := Vector3(fire.x, surface_h(fire.x, fire.z) + (uc_y if _is_model else 0.1), fire.z)
	_rod(props, hand + (hand - tip).normalized() * 0.15, tip, 0.017, Color("5a3e26"), 5)


## Kucağında yük taşır: "wood" (odun), "coil" (halat kangalı), "sack" (çuval).
func _job_carry(jobs: Array, props: Node3D, at: Vector3, face: Vector3, what: String, rng: RandomNumberGenerator) -> void:
	var hd := _hands("carry", _is_baslik("carry"))
	var xf := _fig(jobs, at, face.normalized(), "carry", rng)
	var c: Vector3 = xf * ((hd[0] + hd[1]) * 0.5)
	var side: Vector3 = (xf * hd[1] - xf * hd[0])
	side = side.normalized() if side.length() > 0.02 else xf.basis.x.normalized()
	match what:
		"wood":
			for k in 3:
				var o := Vector3(0, 0.06 + k * 0.07, 0) + face.normalized() * (0.04 * (k - 1))
				_rod(props, c + o - side * 0.4, c + o + side * 0.4, 0.05, Color("6b4a2e").lerp(Color("8a6440"), k * 0.4), 6)
		"coil":
			Stage.rope_coil(props, c + Vector3(0, -0.02, 0) + face.normalized() * 0.08, 0.24, 4.0, 0.028, Color("b89a6a"))
		_:
			var fc := face.normalized()
			if not _is_koy("esya_barut_torbasi", Transform3D(Basis(Vector3.UP.cross(fc), Vector3.UP, fc), c + Vector3(0, 0.1, 0) + fc * 0.05)):
				Props.ball(props, 0.26, c + Vector3(0, 0.12, 0), Color("c8b088"), Vector3(1.2, 0.8, 0.9), 7)


## Kütüğün altına tokmakla takoz çakar.
func _job_hammer(jobs: Array, props: Node3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator) -> void:
	var arac := _is_arac("mallet")
	var hd := _hands("hammer", "bork", arac)
	var xf := _fig(jobs, at, face.normalized(), "hammer", rng, "", arac)
	var hand: Vector3 = xf * hd[1]
	var elbow: Vector3 = xf * hd[3]
	var fa := (hand - elbow).normalized()
	var fwd := face.normalized()
	var side := Vector3.UP.cross(fwd).normalized()
	# Tokmak: sap önkola dik, ileri; başı ucunda
	var hdir := (fwd - fa * fwd.dot(fa)).normalized()
	if hd.size() < 5:
		_rod(props, hand, hand + hdir * 0.42, 0.022, Color("6a4a2c"), 5)
		_rod(props, hand + hdir * 0.42 - fa * 0.12, hand + hdir * 0.42 + fa * 0.12, 0.075, Color("8a6440"), 8)
	var wk := at + fwd * 0.7
	wk.y = surface_h(wk.x, wk.z)
	_rod(props, wk - side * 0.9 + Vector3(0, 0.2, 0), wk + side * 0.9 + Vector3(0, 0.2, 0), 0.2, C_LOG, 8)
	Props.prism(props, Vector3(0.22, 0.14, 0.2), wk + Vector3(0, 0.07, 0) - fwd * 0.2, Color("b08a5c"), Vector3(0, rad_to_deg(atan2(fwd.x, fwd.z)), 0))


## Yere yatırılmış kütüğü baltayla yonar (balta elde, ağzı kütüğün üstünde).
func _job_chop(jobs: Array, props: Node3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator) -> void:
	var arac := _is_arac("axe")
	var hd := _hands("chop", _is_baslik("chop"), arac)
	var xf := _fig(jobs, at, face.normalized(), "chop", rng, "", arac)
	var hand: Vector3 = xf * hd[1]
	var fwd := face.normalized()
	var side := Vector3.UP.cross(fwd).normalized()
	var wk := at + fwd * 0.75
	wk.y = surface_h(wk.x, wk.z)
	var top := wk + Vector3(0, 0.4, 0)
	if hd.size() >= 5:      # kütük baltanın ağzının altında
		var uc: Vector3 = xf * hd[4]
		wk = Vector3(uc.x, surface_h(uc.x, uc.z), uc.z)
		_is_kutuk(props, uc, side, 0.2, 1.0)
	else:
		_rod(props, wk - side * 1.0 + Vector3(0, 0.2, 0), wk + side * 1.0 + Vector3(0, 0.2, 0), 0.2, Color("7e5634"), 8)
	var hdir := (top - hand).normalized()
	var head := hand + hdir * minf(0.75, hand.distance_to(top))
	if hd.size() < 5:
		_rod(props, hand - hdir * 0.08, head, 0.02, Color("6a4a2c"), 5)
		var hb := Props.box(props, Vector3(0.03, 0.18, 0.2), head, Color("9aa0a8"))
		hb.basis = Basis.looking_at(hdir, Vector3.UP if absf(hdir.y) < 0.95 else Vector3.RIGHT)
	for i in 5:
		var ch := wk + side * rng.randf_range(-0.6, 0.6) + fwd * rng.randf_range(-0.5, 0.4)
		Props.box(props, Vector3(0.1, 0.015, 0.05), Vector3(ch.x, surface_h(ch.x, ch.z) + 0.01, ch.z), Color("d8c090"), Vector3(0, rng.randf() * 180.0, 0))


## Canlı asker soluklanır: elindeki testiden su içer, arada alnının terini siler (Rig "sip"/"facepalm"; _tick_track).
func _drinker(at: Vector3, face: Vector3) -> void:
	var sol := Soldier.new(Color("7a5232"), "stand", "turban")
	sol.set_meta("no_talk", true)
	sol.set_meta("no_turn", true)
	_place_on_ground(sol, at.x, at.z)
	sol.face_toward(sol.global_position + face.rotated(Vector3.UP, 0.7))
	var el: Node3D = sol.rig.elbow_r if sol.rig else null
	if el:
		var jug := Node3D.new()
		el.add_child(jug)
		jug.position = el.get_meta("hand", Vector3(0, -0.26, 0.01)) + Vector3(0, -0.05, 0.05)
		Props.cyl(jug, 0.09, 0.22, Vector3(0, 0, 0), Color("b86a3a"), Vector3.ZERO, 8, 0.07)
		Props.cyl(jug, 0.035, 0.08, Vector3(0, 0.14, 0), Color("a85e32"), Vector3.ZERO, 6)
		EsyaModel.testi(jug)
	_drinkers.append({"sol": sol, "t": randf_range(0.5, 3.0), "k": 0})


var _drinkers: Array = []


## Onbaşıya rapor: biri kâğıdı okur, onbaşı (kızıl börklü) kollarını kavuşturup dinler.
func _job_report(jobs: Array, props: Node3D, at: Vector3, face: Vector3, rng: RandomNumberGenerator) -> void:
	var side := Vector3.UP.cross(face.normalized()).normalized()
	var a1 := at - side * 0.55
	var a2 := at + side * 0.55
	var hd := _hands("hold_paper", "bork")
	var xf := _fig(jobs, a1, (a2 - a1).normalized(), "hold_paper", rng)
	_fig(jobs, a2, (a1 - a2).normalized(), "arms_folded", rng, "azap")
	var c: Vector3 = xf * ((hd[0] + hd[1]) * 0.5)
	var b := Basis.looking_at((a2 - a1).normalized() + Vector3(0, 0.9, 0), Vector3.UP)
	# Yolun planı: iki elin arasını doldurur, kenarları avuçlarda (küçük kâğıt iki elin ortasında boşta duruyordu)
	if _is_koy("esya_tezkire_acik", Transform3D(b * Basis.from_scale(Vector3((xf * hd[0]).distance_to(xf * hd[1]) + 0.05, 0.36, 0.3)), c)):
		return
	var mi := Props.box(props, Vector3(0.26, 0.34, 0.006), c + (a2 - a1).normalized() * 0.03, Color("efe6cf"))
	mi.basis = b


## Dressing kümesi düz bir çerçevede kurulur: yamaçta kümenin kenarındaki sandık, figür 0,3-1 m havada ya da gömülü
## kalıyordu. Her çoklu ağ örneği (üst üste yığılanlar birlikte) altındaki görünen araziye oturur.
func _seat_instances(root: Node) -> void:
	if root == null:
		return
	for c in root.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := c as MultiMeshInstance3D
		if mmi.multimesh == null:
			continue
		var n := mmi.multimesh.instance_count
		var xfs: Array = []
		for i in n:
			xfs.append(WorldWalk.inst_xf(mmi, i))
		# Yığınlar: yatayda 0,6 m'den yakın örnekler birlikte kayar (en alttakine göre)
		var done := {}
		for i in n:
			if done.has(i):
				continue
			var grp := [i]
			for j in range(i + 1, n):
				var a: Vector3 = (xfs[i] as Transform3D).origin
				var b: Vector3 = (xfs[j] as Transform3D).origin
				if not done.has(j) and Vector2(a.x - b.x, a.z - b.z).length() < 0.6:
					grp.append(j)
			var low := INF
			var shift := 0.0
			for k: int in grp:
				done[k] = true
				var w := mmi.global_transform * (xfs[k] as Transform3D).origin
				var lp := to_local(w)
				if lp.y < low:
					low = lp.y
					shift = surface_h(lp.x, lp.z) - lp.y
			if absf(shift) < 0.04 or absf(shift) > 3.0:
				continue
			for k: int in grp:
				var xf: Transform3D = xfs[k]
				xf.origin += mmi.global_transform.basis.inverse() * Vector3(0, shift, 0)
				xfs[k] = xf
				mmi.multimesh.set_instance_transform(k, xf)
		if mmi.has_meta("xforms"):
			mmi.set_meta("xforms", xfs)


## Yolun hemen kenarında, koşu yönünde görülen iş başındaki askerler (eskiden iş kümeleri yoldan 3-12 m yanda kalıyor,
## koşan oyuncu ayrıntı göremiyordu): yağ kazanını karıştıran, kütük taşıyan, takoz çakan, balta vuran, kollarını kavuşturup
## bekleyen; boyları, kiloları, kaftan renkleri farklı. Yanlarında işin aleti: kazan ve kovalar, kütük yığını, tezgâh ve
## talaş. Donmuş kalabalık (Crowd: tek çoklu ağ / tür) + birleşik eşya ağı.
func _build_work_stations() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4221
	var items: Array = []
	var props := Node3D.new()
	add_child(props)
	var s := 9.0
	var k := 0
	var son := LENGTH - 6.0
	while s < son or son > 0.0:
		if s >= son:      # aşağısı bitti: kızağın başında da birkaç iş yeri
			s = -UST - 2.0
			son = 0.0
		var side := -1 if k % 2 == 0 else 1
		var dist := rng.randf_range(1.0, 1.8)
		var near_live := false
		for i in 9:
			if i % 3 != 0 and absf(s - (6.0 + i * 13.0)) < 2.8:
				near_live = true      # yağcı ve gözcü (canlı askerler) burada
		if near_live or _reserved(s, side, dist, 1.4) or _reserved(s + 1.5, side, dist, 1.4):
			s += 2.5
			continue
		var c := _side_xz(s, side, dist)
		var gp := Vector3(c.x, surface_h(c.x, c.y), c.y)
		var to_track := Vector3(-side, 0, 0)
		var along := Vector3(0, 0, -1)
		var kind := k % 4
		_kenar_dolu.append(Vector3(s, side, 2.2))
		match kind:
			0:
				# Yağ kazanı: üç taşın üstünde kara kazan, içi sarı iç yağı, altında kor; iki kova
				var kz := gp + along * 0.6
				var kt: Array = []
				for a in 5:
					var ang := TAU * a / 5.0
					kt.append([kz + Vector3(cos(ang) * 0.36, 0.0, sin(ang) * 0.36), 0.24 + 0.05 * (a % 2), false])
				var ktr := RandomNumberGenerator.new()      # istasyonların rastgele dizisi değişmesin
				ktr.seed = 70 + k
				Moloz.serp(self, kt, ktr, "OcakTasi")
				if not _is_koy("esya_kazan", Transform3D(Basis(Vector3.UP, kz.z), kz)):
					Props.cyl(props, 0.34, 0.42, kz + Vector3(0, 0.38, 0), Color("2a2622"), Vector3.ZERO, 10, 0.4)
				Props.cyl(props, 0.33, 0.03, kz + Vector3(0, 0.6, 0), Color("e8cf7a"), Vector3.ZERO, 22)
				var kor := Node3D.new()      # kazanın altında köz yatağı (turuncu kutuydu)
				add_child(kor)
				kor.position = kz
				MUTFAK.koz_yatagi(kor, 0.0, 0.27, 60 + k)
				MUTFAK.kati(self, Vector3(0.74, 0.62, 0.74), kz + Vector3(0, 0.31, 0))
				for b in 2:
					var bp := gp + along * (-0.5 - b * 0.45) + to_track * 0.3
					if _is_koy("esya/el/esya_yag_kovasi", Transform3D(Basis(Vector3.UP, b * 1.7), bp)):
						continue
					Props.cyl(props, 0.17, 0.3, bp + Vector3(0, 0.15, 0), Color("6b4a2e"), Vector3.ZERO, 8)
					Props.cyl(props, 0.15, 0.02, bp + Vector3(0, 0.29, 0), Color("e0c878"), Vector3.ZERO, 8)
				# Biri kazanı kürekle karıştırır, öbürü kovayla iç yağı taşır (tur 3: eskiden kollar kavuşuk bekliyordu)
				_job_stir(items, props, kz - to_track * 0.6, kz, rng, 0.5)      # ucu yağın içinde (kazanın dibinden çıkıyordu)
				_job_carry(items, props, gp - along * 1.3 - to_track * 0.5, along, "sack", rng)
			1:
				# Kütük yığını: ikisi bir kütüğü birlikte taşır, biri baltayla yonar
				for r in 2:
					for cc in 2 - r:
						var kp := gp + along * 0.2 + to_track * (-0.3 + cc * 0.37 + r * 0.18) + Vector3(0, 0.18 + r * 0.32, 0)
						if kutuk(props, 0.18, 2.2, kp, Vector3(90, 0, 0)) == null:
							Props.cyl(props, 0.18, 2.2, kp, C_LOG, Vector3(90, 0, 0), 8)
				MUTFAK.kati(self, Vector3(0.75, 0.66, 2.2), gp + along * 0.2 - to_track * 0.115 + Vector3(0, 0.33, 0))
				_job_log_pair(items, props, gp - along * 1.6 - to_track * 0.9, along, rng)
				_job_chop(items, props, gp + along * 1.7 - to_track * 0.7, to_track, rng)
			2:
				# Takoz tezgâhı: iki sehpanın üstünde kalas, yanında takoz yığını; tokmakla takoz çakan
				for z: float in [-0.5, 0.5]:
					var sp := gp + along * z - to_track * 0.3
					if not _is_model or kalas_xf(props, Vector3(0.08, 0.6, 0.5), Transform3D(Basis(Vector3.BACK, deg_to_rad(12.0)), sp + Vector3(0, 0.3, 0)), Color("5f4329")) == null:
						Props.box(props, Vector3(0.08, 0.6, 0.5), sp + Vector3(0, 0.3, 0), Color("5f4329"), Vector3(0, 0, 12))
				if not _is_model or kalas_xf(props, Vector3(0.4, 0.08, 1.5), Transform3D(Basis.IDENTITY, gp - to_track * 0.3 + Vector3(0, 0.64, 0)), Color("b08a5c")) == null:
					Props.box(props, Vector3(0.4, 0.08, 1.5), gp - to_track * 0.3 + Vector3(0, 0.64, 0), Color("b08a5c"))
				MUTFAK.kati(self, Vector3(0.45, 0.68, 1.5), gp - to_track * 0.3 + Vector3(0, 0.34, 0))
				for t in 4:
					Props.prism(props, Vector3(0.26, 0.14, 0.22), gp + along * 0.9 + Vector3(t * 0.12, 0.07 + (t % 2) * 0.14, 0), Color("8a6440"), Vector3(0, 90, 0))
				_job_hammer(items, props, gp - to_track * 1.6 + along * 1.2, to_track, rng)
			_:
				# Soluklanan: testiden su içer, alnının terini siler (canlı asker); ya da onbaşıya rapor
				if (k / 4) % 2 == 0:
					_drinker(gp - to_track * 0.6 + along * 0.4, to_track)
					if not _is_koy("esya_barut_torbasi", Transform3D(Basis.IDENTITY, gp + along * 0.4 + Vector3(0, 0.24, 0))):
						Props.ball(props, 0.22, gp + along * 0.4 + Vector3(0, 0.15, 0), Color("c8b088"), Vector3(1, 0.7, 1), 7)
				else:
					_job_report(items, props, gp - to_track * 0.7, to_track, rng)
		s += rng.randf_range(6.0, 9.0)
		k += 1
	_is_bitir()
	Crowd.yumusak(self, items)
	for c in Crowd.place(self, items, true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # gölge geçişi bütçesi
	Props.bake_static(props, props.get_children())


var _deck_mud: Array = []


## Tokmak: sağ elde, sapı önkolu sürdürür, başı ucunda (takoz çakan).
func _mallet(sol: Soldier) -> Node3D:
	var el: Node3D = sol.rig.elbow_r if sol.rig else null
	if el == null:
		return null
	var g := Node3D.new()
	el.add_child(g)
	g.position = el.get_meta("hand", Vector3(0, -0.26, 0.01))
	g.rotation_degrees = Vector3(90, 0, 0)
	Props.cyl(g, 0.022, 0.5, Vector3(0, 0.2, 0), Color("6a4a2c"), Vector3.ZERO, 5)
	Props.cyl(g, 0.08, 0.24, Vector3(0, 0.44, 0), Color("8a6440"), Vector3(90, 0, 0), 8)
	if EsyaModel.k38(g, "esya_tokmak", {"ana": "y", "k": Vector3(0, 1, 0), "y": "merkez"}) != null:
		g.set_meta("esya_tur", "sap")
	return g


func _cypress(parent: Node3D, h: float) -> void:
	# BİTKİ (4. tur): ortak kit servisi (eski: üç koni)
	BitkiKit.ornek(parent, "servi", Vector3.ZERO, 0.8 + h, 0, h * 1.7)
	BitkiKit.govde(parent, Vector3.ZERO, 0.22, 2.2)      # gövdesinden geçilmez


## Yamaçta düzlenmiş set (çadırın, arabanın altı): arazinin kendi malzemesi ve rengiyle, üstü düz, eteği yamacın gerçek yüzüne
## inip kaybolur (düz yeşil, kenarı bıçak gibi bir levhaydı); k: ölçek, 1'de düzlük 2,25 m
var _arazi_renk := Callable()
var _arazi_mal: Material

func _duz_set(o: Vector3, k := 1.0) -> void:
	const N := 28
	var kati := Props.cyl(self, 4.3 * k, 1.7, o + Vector3(0, -0.83, 0), Color("55592f"), Vector3.ZERO, 26, 2.2 * k)
	Props.make_solid(kati)
	kati.visible = false
	var halka: Array = []      # içten dışa: [yarıçap, yamaca karışma]
	for h: Array in [[0.0, 0.0], [1.3, 0.0], [2.25, 0.0], [2.9, 0.22], [3.6, 0.62], [4.3, 0.94], [5.0, 1.0]]:
		var sira: Array = []
		for i in N + 1:
			var a := TAU * (i % N) / N
			var r := k * float(h[0]) * (1.0 + (0.09 * sin(a * 3.0 + o.x) + 0.05 * sin(a * 7.0 + o.z) if float(h[0]) > 2.0 else 0.0))
			var p := Vector3(o.x + cos(a) * r, 0.0, o.z + sin(a) * r)
			var yer := surface_h(p.x, p.z)
			p.y = lerpf(o.y + 0.03, minf(yer, o.y + 0.03), float(h[1])) - 0.1 * smoothstep(0.9, 1.0, float(h[1]))
			sira.append(p)
		halka.append(sira)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in halka.size() - 1:
		for i in N:
			var ic0: Vector3 = halka[j][i]
			var ic1: Vector3 = halka[j][i + 1]
			var d0: Vector3 = halka[j + 1][i]
			var d1: Vector3 = halka[j + 1][i + 1]
			for u: Array in [[ic0, d0, d1], [ic0, d1, ic1]]:
				if (u[0] as Vector3).is_equal_approx(u[2]) or (u[0] as Vector3).is_equal_approx(u[1]):
					continue
				for p: Vector3 in u:
					var c: Color = _arazi_renk.call(p.x, p.z, surface_h(p.x, p.z), 0.1)
					st.set_color(c.lerp(Color("6e5638").srgb_to_linear(), 0.5 * (1.0 - smoothstep(1.9 * k, 3.4 * k, Vector2(p.x - o.x, p.z - o.z).length()))))
					st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "DuzSet"
	mi.mesh = st.commit()
	mi.material_override = _arazi_mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	add_child(mi)


## Ordu çadırı: yuvarlak gövde, renkli kuşak, sivri dam, kapı (Scenery.tent_mesh). Eskiden düz beyaz prizma: yamaçta
## yandan bakınca havada asılı beyaz bir levha gibi okunuyordu.
func _tent(parent: Node3D, red: bool) -> void:
	# Düz beyaz koni ve simsiyah kapı yerine ordugâhtaki gerçek asker çadırları (4, 6, 7'dekiyle aynı)
	var ad := "asker_cadiri2" if red else "cadir_koni"
	# cadir_koni'nin katalogda gerçek ölçüsü yok (gercek_hedef 90 cm'lik oyuncak çadır koyuyordu): 4 m'lik taban
	var hedef := GModel.gercek_hedef(ad, {"on": "+x", "kat": "kumas"}) if red else {"ayak": Vector2(4, 4), "on": "-z", "kat": "kumas"}
	if MUTFAK.acik() and GModel.koy(parent, ad, Vector3.ZERO, 0.0, hedef) != null:
		parent.set_meta("model", true)
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Scenery.tent_mesh(Color("b3262d") if red else Color("2f6a9a"))
	if _tent_mat == null:
		_tent_mat = Props.mat(Color.WHITE).duplicate() as StandardMaterial3D
		_tent_mat.vertex_color_use_as_albedo = true
	mi.material_override = _tent_mat
	mi.scale = Vector3(1.35, 1.25, 1.35)
	parent.add_child(mi)
	Props.box(parent, Vector3(0.5, 0.3, 0.02), Vector3(0.25, 4.45, 0), Color("b3262d"))
	Props.cyl(parent, 0.025, 0.7, Vector3(0, 4.3, 0), Color("4a3020"), Vector3.ZERO, 4)


var _tent_mat: StandardMaterial3D


## Irgat: dikme makara, dört itme kolu ve kolları iterek dönen dört asker ("Turn" döner).
func _capstan(coat: Color) -> Node3D:
	var root := Node3D.new()
	# Irgat tabanı: çapraz iki kalın kiriş (yassı diskti); tambur yontma kütük, halatı sarılı
	MUTFAK.kalaslar(root, [[Vector3(1.5, 0.13, 0.24), Vector3(0, 0.05, 0), Color("6f5a3e"), Vector3(0, 45, 0)], [Vector3(1.5, 0.13, 0.24), Vector3(0, 0.09, 0), Color("63503a"), Vector3(0, -45, 0)]])
	var turn := Node3D.new()
	turn.name = "Turn"
	root.add_child(turn)
	MUTFAK.direkler(turn, [[Vector3(0, 0.1, 0), Vector3(0, 1.18, 0), 0.27]], Color("7a5232"), 61)
	# Makaraya sarılan halatın turları (halat buradan kızağa iner)
	Stage.rope_wrap(turn, Vector3.ZERO, 0.295, 0.4, 0.68, 6.0, 0.028)
	for k in 4:
		var a := k * PI / 2.0
		var d := Vector3(sin(a), 0, cos(a))
		# G38: askerlerin tuttuğu kollar yontma ağaç (altı köşeli düz silindirdi)
		var bar_b := Basis(Vector3.UP.cross(d).normalized(), PI / 2.0)
		kutuk_ertele = k < 3      # HIZ: dört kolun ağı bir kez, sonuncuyla kurulur
		var kol := kutuk_xf(turn, 0.045, 1.5, Transform3D(bar_b, d * 0.95 + Vector3(0, 1.0, 0)), Color("8a6440"))
		kutuk_ertele = false
		if kol == null:
			var bar := Props.cyl(turn, 0.045, 1.5, d * 0.95 + Vector3(0, 1.0, 0), Color("8a6440"), Vector3.ZERO, 6)
			bar.basis = bar_b
		var t := Vector3(cos(a), 0, -sin(a))
		var sol := Soldier.new(coat if k % 2 == 0 else coat.darkened(0.25), "push", "bork" if k % 2 == 0 else "turban")
		# G38: gövde öne yatınca göğüs kökten yarım metre ileride: 0,55'te kol askerin karnından geçiyordu
		sol.position = d * 1.35 - t * IRGAT_GERI
		sol.rotation.y = atan2(t.x, t.z)
		sol.set_meta("no_unclip", true)
		turn.add_child(sol)
	return root


## Irgatın dönen makarası ve kolları tek ağa (askerler hariç): kurulup ağaca girdikten sonra çağrılır.
func _bake_capstan(cap: Node3D) -> void:
	var turn := cap.get_node("Turn") as Node3D
	Props.bake_static(turn, turn.get_children().filter(func(c): return not (c is Soldier)))


# ---------------------------------------------------------------- kadırga

## Kadırganın gövdesi enine ve dikine bu kadar büyük (boyu aynı: BOW ve yakalanma hesabı değişmez). Açılışta kadırga
## yokuşun tepesinde küçücük görünüyordu, "üstüme geliyor" tehdidi okunmuyordu.
const SHIP_K := 1.7


## Gövde çerçevesinden (ölçekli) kadırganın kendi çerçevesine.
func _sk(v: Vector3) -> Vector3:
	return Vector3(v.x * SHIP_K, v.y * SHIP_K, v.z)


## G38 İTME KİRİŞİ: kadırganın beşiğinden kıçın arkasına uzanan iki payanda, üstlerinde enine kütük; itenler buna abanır.
## GDERI_ITMEKIRIS0=1: eskisi (eller kıç aynasında, baş üstünde)
static var ITME_KIRIS := not OS.has_environment("GDERI_ITMEKIRIS0")
const ITME_Y := 1.2          # kirişin yüksekliği (kızaktan; göğüs altı)
const ITME_Z := 8.2          # kirişin yeri (kıç aynasının 0,5 m ardı)
static var IRGAT_GERI := 0.55 if OS.has_environment("GDERI_TEMAS0") else 0.98     # ırgat kolundan iten askerin köküne
const ITME_R := 0.075        # kirişin yarıçapı
const ITME_ARA := 0.74       # itenlerin arası
const ITME_GERI := 1.32      # kirişten iten askerin köküne (gövde öne yatınca omuzlar kökten 0,75 m ileride)


func _itme_kirisi(gemi: Node3D) -> void:
	kutuk_ertele = true      # HIZ: beş parçanın ağı bir kez, sonda
	kutuk(gemi, ITME_R, 2.7, Vector3(0, ITME_Y, ITME_Z), Vector3(0, 0, 90))
	for sx: float in [-1.08, 1.08]:
		# alttan beşiğe inen uzun payanda; üstten kıç bodosuna dayanan kısa takoz (itenlerin arasında)
		for uc: Array in [[Vector3(sx, 0.32, 6.05), Vector3(sx, ITME_Y - 0.09, ITME_Z + 0.06), 0.07],
				[Vector3(sx * 0.343, ITME_Y + 0.04, ITME_Z - 0.02), Vector3(sx * 0.2, 2.42, 7.66), 0.05]]:
			var a: Vector3 = uc[0]
			var b: Vector3 = uc[1]
			var y := (b - a).normalized()
			var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
			kutuk_xf(gemi, uc[2], a.distance_to(b), Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))
		# urgan sargısı: payanda kirişe bağlı
		for k in 4:
			Props.ring(gemi, 0.078, 0.098, Vector3(sx + (k - 1.5) * 0.034, ITME_Y, ITME_Z), Color("b89a6a"), Vector3(0, 0, 90))
	kutuk_bitir(gemi)


func _build_ship() -> void:
	ship = Node3D.new()
	track.add_child(ship)
	var body := Node3D.new()
	body.scale = Vector3(SHIP_K, SHIP_K, 1.0)
	ship.add_child(body)
	_ship_body = body
	var hull := LowPoly.hull([
		{"z": -9.6, "w": 0.06, "top": 2.5, "bottom": 1.5},
		{"z": -8.0, "w": 0.9, "top": 2.15, "bottom": 0.55},
		{"z": -5.0, "w": 1.5, "top": 1.95, "bottom": 0.28},
		{"z": 0.0, "w": 1.72, "top": 1.9, "bottom": 0.22},
		{"z": 4.0, "w": 1.62, "top": 1.95, "bottom": 0.28},
		{"z": 6.5, "w": 1.3, "top": 2.35, "bottom": 0.55},
		{"z": 7.7, "w": 0.85, "top": 2.9, "bottom": 1.1},
	], Color("5b3a22"), Color("7e2420"), 1.78)
	body.add_child(hull)
	# Güverte kalasları, tenteli kıç köşkü, bordayı izleyen küpeşte ve boyalı kalkanlar: KadirgaKosk (gövdeyle ölçeklenir,
	# birleşik ağdan ayrı: damarlı ahşap ve kumaş kendi malzemesinde)
	var ust := Node3D.new()
	ust.name = "UstYapi"
	ust.scale = body.scale
	ship.add_child(ust)
	preload("res://scripts/level/kadirga_kosk.gd").kur(ust)
	# Kıç feneri: direk ucunda camlı fener ve içinde alev (sarı parlak bir toptu)
	Props.cyl(body, 0.04, 0.5, Vector3(0, 3.05, 7.2), Color("3a2a1a"), Vector3.ZERO, 8)
	GModel.koy(ust, "otag_ici_fener", Vector3(0, 3.28, 7.2), 0.0, {"uyum": "boy", "boy": 0.5, "kat": "metal", "gomme": 0.0})
	Flame.mum(ust, Vector3(0, 3.42, 7.2), 0.14)
	# Mahmuz yok (tur 3): pruvadan öne uzanan koyu sopa (sonda: gövdenin "Mahmuz" silindiri; kameraya doğru uzandığı
	# için yandan bakınca gövdeden yana/yukarı fırlamış, havada asılı bir çubuk gibi görünüyordu) kaldırıldı. Kalın
	# gaga denemesi de yakından boynuz gibi okundu. Pruva bodosu yalnız tunç bir başlıkla biter.
	Props.cyl(body, 0.09, 0.22, Vector3(0, 2.5, -9.58), Color("b8862e"), Vector3.ZERO, 6, 0.04)
	# Kürekler içeri alınmış: karada çekilen kadırgada kürekler güverteye yatırılır, iki demet hâlinde bağlanır. Eskiden
	# borda dışına fırlayan 20 çubuk uzaktan kafes/V, yakından yerden çıkan sopalar gibi görünüyordu; bordanın dışında
	# artık hiçbir şey yok.
	# Kürek: sapa doğru incelen yontma sırık + yassı pala; demetler üç yerden urganla sarılı (krem rengi düz disklerdi)
	var kurek: Array = []
	var pala: Array = []
	var bag: Array = []
	for side: float in [-1.0, 1.0]:
		var bx := side * 0.78
		for i in 9:
			var row := i % 3
			var lay := i / 3
			var ox := bx + (row - 1) * 0.1 + lay * 0.05 * side
			var oy := 1.95 + lay * 0.085
			var kz := (i % 2) * 0.3 + (row - 1) * 0.07
			kurek.append([Vector3(ox, oy, -5.1 + kz), Vector3(ox + 0.012 * (row - 1), oy + 0.01 * (i % 2), 1.95 + kz), 0.034])
			pala.append([Vector3(0.17, 0.03, 0.95), Vector3(ox, oy, -5.45 + kz), Color("a5835a").darkened(0.05 * (i % 4)), Vector3(0, 0, (i % 3 - 1) * 5.0)])
		for z: float in [-3.6, -0.6, 1.6]:
			bag.append([bx, side, z])
	MUTFAK.direkler(ust, kurek, Color("a8865c"), 83)
	MUTFAK.kalaslar(ust, pala)
	for b: Array in bag:
		var bx: float = b[0]
		var sd: float = b[1]
		var bz: float = b[2]
		var kose: Array[Vector2] = [Vector2(bx - 0.1, 1.95), Vector2(bx + 0.1, 1.95), Vector2(bx + 0.1 + sd * 0.1, 2.12), Vector2(bx - 0.1 + sd * 0.1, 2.12)]
		var hal: Array = []
		for t in 81:      # halat demetin dış çizgisini sarar (yay gibi üstünde duruyordu)
			var yon := Vector2.from_angle(t * TAU / 20.0)
			var en := kose[0]
			for k: Vector2 in kose:
				if k.dot(yon) > en.dot(yon) + 0.0001:
					en = k
			var q := en + yon * 0.044
			hal.append(Vector3(q.x, q.y, bz + (t / 80.0 - 0.5) * 0.14))
		Stage.rope_to(Stage.rope(ust, hal[0], hal[1], 0.0, 0.013), hal)
	# Direk, latin yelkenin çubuğu ve sarılı yelken, bayraklar (direk tepesinde uzun flama)
	# Yüksek direk (açılışta tepede küçük görünüyordu): direk 12,5 m, gözcü sepeti, çubuk ve sarılı yelken
	# ASCI 44: silindir yelken ve havada duran levha bayraklar vardı; galata/17'deki sarılı latin takım
	preload("res://scripts/level/gemi.gd").latin_takim(body, [], Vector3(0, 1.85, -1.5), 12.4, {"acik": false, "carmih": false, "bayrak": Color("b3262d")})
	Props.cyl(body, 0.32, 0.45, Vector3(0, 12.2, -1.5), Color("7a5232"), Vector3.ZERO, 14, 0.36)
	# Pruva bodosunda ikinci bayrak
	Props.cyl(body, 0.03, 1.4, Vector3(0, 3.1, -9.2), Color("3a2a1a"), Vector3.ZERO, 4)
	preload("res://scripts/world/ist/kumas.gd").bayrak(body, Vector3(0, 3.79, -9.17), Vector3.BACK, 0.7, 0.42, Color("2f5fa8"), [], 8, "Sancak")
	preload("res://scripts/world/ist/kumas.gd").bayrak(body, Vector3(0, 3.69, 6.83), Vector3.BACK, 0.9, 0.5, Color("b3262d"), [], 8, "Sancak")
	Props.cyl(body, 0.03, 1.0, Vector3(0, 3.2, 6.8), Color("3a2a1a"), Vector3.ZERO, 4)
	# Kızak kütükleri
	for i in 5:
		if kutuk(body, 0.2, 4.0, Vector3(0, 0.2, -6.0 + i * 3.0), Vector3(0, 0, 90)) == null:
			Props.cyl(body, 0.2, 4.0, Vector3(0, 0.2, -6.0 + i * 3.0), C_LOG, Vector3(0, 0, 90), 8)
	# Kıçta fren babaları (kalın, tepesi geniş): yokuşun başındaki kazıklara giden iki fren halatı bunlara volta edilir
	for sx: float in [-0.62, 0.62]:
		Props.cyl(body, 0.08, 0.4, Vector3(sx, 3.05, 7.25), Color("4a3422"), Vector3.ZERO, 6)
		Props.cyl(body, 0.11, 0.06, Vector3(sx, 3.27, 7.25), Color("3a2a1a"), Vector3.ZERO, 6)
	# Bütün gövde tek ağ (kadırgayla birlikte kayar): ~90 parça, eskiden her biri ayrı çizim
	Props.bake_static(body, body.get_children())
	# Güvertede bağıran tayfalar
	for p in [Vector3(0.6, 1.9, -5.5), Vector3(-0.7, 1.9, -2.5)]:
		var crew := Soldier.new(Color("2f5fa8"), "point", "turban")
		crew.position = _sk(p)
		crew.rotation_degrees.y = 180
		ship.add_child(crew)
	# Kürek demetinin üstünde oturan tayfa: kadırga yokuştan inerken bacakları sallanır (komik ama okunur)
	var sitter := Soldier.new(Color("c98a3a"), "stand", "turban")
	sitter.set_meta("no_talk", true)
	sitter.set_meta("no_turn", true)
	sitter.set_meta("no_unclip", true)
	sitter.position = _sk(Vector3(0.78, 2.2, 0.6)) + Vector3(0, -0.48, 0)
	sitter.rotation.y = PI * 0.5
	ship.add_child(sitter)
	sitter.rig.activity = "sit"
	# Kıç güvertesinde davulcu: çekenlere tempo tutar (tokmak davulun yüzüne iner: DrumBeat)
	var drummer := Soldier.new(Color("b3262d"), "stand", "bork")
	drummer.set_meta("no_talk", true)
	drummer.position = _sk(Vector3(0.75, 1.9, 3.6))
	ship.add_child(drummer)
	drummer.rotation_degrees.y = 180
	DrumBeat.attach(drummer, Color("c8a070"))
	# Kıçtan iten üç asker: elleri kıçın altındaki itme kirişinde (göğüs hizası), ayakları kızakta (öne yatık, öndeki diz bükük,
	# arkadaki bacak gergin; her karede tabanlar kızağa oturur: Stage.plant_feet). Kadırga kayınca onunla koşar.
	# G38: kıç aynasının alt kenarı 1,87 m'de: eller oradayken üçü de kollarını başının üstüne kaldırıyordu (üst kol 154°)
	var kiris := ITME_KIRIS and GModel.acik()
	if kiris:
		_itme_kirisi(ship)
	for k in 3:
		var px := (-1.0 + k) * (ITME_ARA if kiris else 0.6)
		var pu := Soldier.new([Color("3f7a3a"), Color("c98a3a"), Color("7a5232")][k], "push", "turban")
		pu.set_meta("no_talk", true)
		pu.set_meta("no_turn", true)
		pu.position = Vector3(px, 0.0, ITME_Z + ITME_GERI if kiris else 8.32)
		pu.rotation.y = PI
		ship.add_child(pu)
		_pushers.append(pu)
		if kiris:
			var ey := ITME_Y + 0.03
			_grips.append({"who": pu, "frame": ship, "pts": [Vector3(px - 0.21, ey, ITME_Z + 0.075), Vector3(px + 0.21, ey, ITME_Z + 0.075)],
					"tut": {"r": ITME_R, "kay": Vector3(0, -0.03, -0.075), "it": true}})
			continue
		var gy := 1.97 + k * 0.07       # kıç aynasının alt kenarının hemen üstü (gövde 1,7 kat: ayna 1,87 m'den başlar)
		_grips.append({"who": pu, "frame": ship, "pts": [Vector3(px - 0.2, gy, 7.75), Vector3(px + 0.2, gy, 7.75)], "tut": {"it": true}})
	# Kalabalık güverte: mızraklı askerler borda boyunca, ortada el çırpıp tempo tutanlar (donmuş kalabalık: tek çoklu ağ)
	var deck: Array = []
	var dy := _sk(Vector3(0, 1.9, 0)).y
	for i in 12:
		var z := -7.2 + i * 1.05
		if absf(z - 3.6) < 0.8 or absf(z + 5.5) < 0.6 or absf(z + 2.5) < 0.6 or absf(z - 0.6) < 0.7:
			continue
		var x := (2.05 if i % 2 == 0 else -2.05) + (0.12 if i % 3 == 0 else -0.08)
		# Gövde pruvaya doğru daralır: asker küpeştenin içinde kalsın (pruvadakiler bordanın dışında havada duruyordu)
		var hw := 1.72
		var prof := [[-9.6, 0.06], [-8.0, 0.9], [-5.0, 1.5], [0.0, 1.72], [4.0, 1.62], [6.5, 1.3], [7.7, 0.85]]
		for pi in prof.size() - 1:
			if z >= float(prof[pi][0]) and z <= float(prof[pi + 1][0]):
				hw = lerpf(float(prof[pi][1]), float(prof[pi + 1][1]), (z - float(prof[pi][0])) / (float(prof[pi + 1][0]) - float(prof[pi][0])))
		x = signf(x) * minf(absf(x), hw * SHIP_K - 0.5)
		var spear := i % 3 != 1
		var c: Color = [Color("b3262d"), Color("2f5fa8"), Color("3f7a3a"), Color("c98a3a")][i % 4]
		deck.append([Transform3D(Basis(Vector3.UP, PI + (0.25 if x > 0.0 else -0.25)), Vector3(x, dy, z)),
			{"side": "O", "coat": c, "hat": "bork" if i % 2 == 0 else "turban", "arm": "spear" if spear else "", "pose": "" if spear else "clap"}])
	for c in Crowd.place(ship, deck, true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pruvanın önünde kızakta yuvarlanan iki kütük (kadırga onların üstüne biner; dönüşleri _tick_ship'te)
	for z: float in [-10.6, -12.3]:
		var lg := Node3D.new()
		ship.add_child(lg)
		lg.position = Vector3(0, 0.3, z)
		if kutuk(lg, 0.3, 6.4, Vector3.ZERO, Vector3(0, 0, 90)) == null:      # kabuklu ortak kütük (turuncu, dokuz köşeli bir boruydu)
			Props.cyl(lg, 0.3, 6.4, Vector3.ZERO, Color("8a5e38"), Vector3(0, 0, 90), 9)
			for sx: float in [-3.2, 3.2]:
				Props.cyl(lg, 0.24, 0.03, Vector3(sx, 0, 0), Color("d8b98a"), Vector3(0, 0, 90), 9)
		Props.box(lg, Vector3(0.08, 0.05, 0.5), Vector3(1.2, 0.29, 0), Color("6a4c2c"))
		Props.bake_static(lg, lg.get_children())
		_bow_logs.append(lg)
	# Kızağın üstünde pruvanın ve kızak kütüklerinin kaldırdığı toz (kadırga kayarken): küçük, yumuşak pufçuklar
	_ship_dust = Vfx.dust_trail(ship, Vector3(0, 0.25, -9.5), Vector3(3.0, 0.15, 1.2))
	# Sahte uzun gölge: kadırganın gölgesi yokuş aşağı, yola ve önündeki kaçanın önüne düşer (gerçek gölge sabah güneşinin
	# açısı yüzünden yanda kalıyor; güneşi çevirmek gölge geçişini iki katına çıkarıyordu). Kızağa yapışık, kenarı yumuşak
	# tek ağ; kadırgayla ilerler, kızağın ucuna yaklaşınca kısalır (suyun üstünde asılı kalmaz).
	_ship_shadow = MeshInstance3D.new()
	_ship_shadow.mesh = _shadow_mesh()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.06, 0.05, 0.09, 0.58)
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ship_shadow.material_override = sm
	_ship_shadow_mat = sm
	_ship_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ship_shadow.set_meta("no_walk", true)
	_ship_shadow.set_meta("soft", true)
	_ship_shadow.position = Vector3(0, 0.37, -9.0)
	ship.add_child(_ship_shadow)
	_build_rollers()


## Kaçanla kadırga arasındaki uzaklık (Chapter2 her karede yazar; 99: kovalama yok)
var chase_gap := 99.0
var _rollers: Array = []          # [{n, s, x, r, on}]
var _roll_t := 1.5


## Kadırganın önünden kopup kaçanı geçen kütük ve fıçılar (görüntü; çarpışmasız, şeritlerin arasında ve kenarda):
## kovalama yakınken arada bir pruvanın önünden fırlar, oyuncudan hızlı yuvarlanır, toz kaldırır, ileride kaybolur.
func _build_rollers() -> void:
	for k in 3:
		var n := Node3D.new()
		track.add_child(n)
		var r := 0.22 if k != 1 else 0.33
		if k == 1:
			Props.cyl(n, 0.33, 0.8, Vector3.ZERO, Color("7a5232"), Vector3(0, 0, 90), 10)
			for hx: float in [-0.25, 0.25]:
				Props.cyl(n, 0.345, 0.05, Vector3(hx, 0, 0), Color("4a4d52"), Vector3(0, 0, 90), 10)
		else:
			Props.cyl(n, 0.22, 1.3, Vector3.ZERO, Color("8a5e38"), Vector3(0, 0, 90), 8)
			for sx: float in [-0.65, 0.65]:
				Props.cyl(n, 0.17, 0.02, Vector3(sx, 0, 0), Color("d8b98a"), Vector3(0, 0, 90), 8)
		Props.bake_static(n, n.get_children())
		for c in n.get_children():
			if c is GeometryInstance3D:
				(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_rollers.append({"n": n, "s": 0.0, "x": 0.0, "r": r, "on": false, "dust": 0.0})


func _tick_rollers(delta: float, cam_s: float, bow: float) -> void:
	if _rollers.is_empty():
		return
	_roll_t -= delta
	if _roll_t <= 0.0 and chase_gap < 12.0 and _ship_v > 3.0 and bow < LENGTH - 25.0:
		_roll_t = randf_range(2.2, 3.6)
		for rl: Dictionary in _rollers:
			if not rl["on"]:
				rl["on"] = true
				rl["s"] = bow + 0.6
				rl["x"] = [-3.75, 3.75, -1.2, 1.2].pick_random()
				(rl["n"] as Node3D).visible = true
				Audio.sfx_at("kalas", rl["n"], -17.0)
				break
	for rl: Dictionary in _rollers:
		if not rl["on"]:
			continue
		var n: Node3D = rl["n"]
		var r: float = rl["r"]
		rl["s"] = float(rl["s"]) + 10.5 * delta
		var sv: float = rl["s"]
		n.position = Vector3(float(rl["x"]), r + 0.12 + absf(sin(sv * 1.25)) * 0.14, -sv)
		n.rotation.x -= 10.5 * delta / r
		rl["dust"] = float(rl["dust"]) - delta
		if float(rl["dust"]) <= 0.0:
			rl["dust"] = 0.35
			Vfx.dust_puff(self, n.global_position + Vector3(0, -r, 0), 0.7)
		if sv > cam_s + 28.0 or sv > LENGTH - 1.5:
			rl["on"] = false
			n.visible = false


var _bow_logs: Array[Node3D] = []
var _ship_dust: CPUParticles3D
var _ship_shadow: MeshInstance3D
var _ship_shadow_mat: StandardMaterial3D
const SHADOW_LEN := 34.0


## Kadırganın yokuş aşağı düşen gölgesi (yerel -z ileri, 0'dan -SHADOW_LEN'e): gövdenin geniş gölgesi sivrilerek uzar,
## ardından direğin ve yelken çubuğunun ince uzun gölgesi; kenarlar köşe rengiyle saydamlaşır.
func _shadow_mesh() -> ArrayMesh:
	# Kadırganın siluetine benzer (tur 4): pruvanın sivri gölgesi, ince direk gölgeleri, yelken çubuğu ve yelken. Her parça
	# dışa doğru saydamlaşan 0,9-1,2 m'lik tüy kenarlı (sert şerit yok); parçalar birbirinin üstüne binmez.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Pruva: kıçtan (kızağa gömülü) sivri uca; uç yokuş aşağı
	_feather(st, [Vector2(0.0, -9.0), Vector2(0.9, -7.0), Vector2(1.8, -4.0), Vector2(2.4, -0.5), Vector2(2.4, 3.0),
		Vector2(-2.4, 3.0), Vector2(-2.4, -0.5), Vector2(-1.8, -4.0), Vector2(-0.9, -7.0)], 1.0, 0.9)
	# Ana direk: uzun, ince, uca doğru incelir
	_feather(st, [Vector2(0.3, -9.4), Vector2(0.22, -22.0), Vector2(0.1, -SHADOW_LEN), Vector2(-0.1, -SHADOW_LEN), Vector2(-0.22, -22.0),
		Vector2(-0.3, -9.4)], 0.55, 0.85)
	# Yelken çubuğu ve sarılı yelken: direğin ortasında enine, hafif eğik
	_feather(st, [Vector2(3.3, -14.2), Vector2(3.5, -15.4), Vector2(-3.0, -21.2), Vector2(-3.4, -19.8)], 0.8, 0.55)
	# Küçük ikinci direk ve çubuğu (pruvaya yakın)
	_feather(st, [Vector2(1.1, -9.8), Vector2(1.05, -16.0), Vector2(0.85, -16.0), Vector2(0.9, -9.8)], 0.35, 0.5)
	return st.commit()


## Dışbükey çokgen çekirdek (alfa a) ve çevresinde tüy kenar (f m, alfa 0): köşe rengiyle yumuşak gölge parçası.
static func _feather(st: SurfaceTool, ring: Array, f: float, a: float) -> void:
	var n := ring.size()
	var c := Vector2.ZERO
	for p: Vector2 in ring:
		c += p
	c /= n
	var outer: Array[Vector2] = []
	for i in n:
		var p0: Vector2 = ring[(i + n - 1) % n]
		var p1: Vector2 = ring[i]
		var p2: Vector2 = ring[(i + 1) % n]
		var n1 := (p1 - p0).normalized()
		var n2 := (p2 - p1).normalized()
		var out := Vector2(n1.y, -n1.x) + Vector2(n2.y, -n2.x)
		if out.dot(p1 - c) < 0.0:
			out = -out
		outer.append(p1 + out.normalized() * f)
	var on := Color(1, 1, 1, a)
	var off := Color(1, 1, 1, 0)
	var v3 := func(p: Vector2) -> Vector3: return Vector3(p.x, 0.0, p.y)
	for i in n:
		var j := (i + 1) % n
		for v: Array in [[c, on], [ring[i], on], [ring[j], on], [ring[i], on], [outer[i], off], [ring[j], on], [ring[j], on], [outer[i], off], [outer[j], off]]:
			st.set_color(v[1])
			st.set_normal(Vector3.UP)
			st.add_vertex(v3.call(v[0]))


var _ship_body: Node3D


## Kızak düzleminin (track yerel y = 0) dünya yüksekliği: kıçtan itenlerin tabanı buraya basar.
func track_y(x: float, z: float) -> float:
	var n := track.global_basis.y.normalized()
	var o := track.global_position
	return o.y - (n.x * (x - o.x) + n.z * (z - o.z)) / n.y


func set_ship_s(s: float) -> void:
	ship.position = Vector3(0, 0.0, -s)
	if _haul == null and ship.is_inside_tree():
		_start_haul()


## Arkadan gelen kadırganın sesi (geminin üstünden, 3B): kızakta kütüklerin gürültüsü, ahşap gıcırtısı, halatı
## çeken askerlerin "hey-ya" nidası ve bağrışlar. Önceden kadırga sessizce kayıyordu.
var _haul: AudioStreamPlayer3D


func _start_haul() -> void:
	var st := load("res://assets/audio/sfx/ship_haul.ogg") as AudioStreamOggVorbis
	if st == null:
		return
	st = st.duplicate()
	st.loop = true
	_haul = AudioStreamPlayer3D.new()
	_haul.stream = st
	_haul.bus = "SFX"
	_haul.volume_db = 2.0
	_haul.unit_size = 9.0
	_haul.max_distance = 90.0
	_haul.position = Vector3(0, 2.0, 0)
	ship.add_child(_haul)
	_haul.play()


## Kadırga suya inince (ya da bölüm sonunda) çekiş sesi susar.
func stop_haul() -> void:
	if _haul:
		var tw := _haul.create_tween()
		tw.tween_property(_haul, "volume_db", -40.0, 1.5)
		tw.tween_callback(_haul.stop)


# ---------------------------------------------------------------- engeller

func _build_obstacles() -> void:
	# kind: "rope" (iki yandan gergin halat, zıpla), "kutuk" (geçitteki alçak kütük, zıpla), "log" (şeritleri kapatır),
	# "block" (yolda duran asker), "cekilen" (işçi kenara çeker, yol açılır), "istif" (yol ayrımı: ortayı ve sağı kapatan kereste)
	# Koşu üç bölüm: düz kaçış (s < 42) · yağlı bölge (YAG lekeleri) · yol ayrımı (istif: solda kısa ve kütüklü, sağda cep)
	var plan := [
		[-9.0, "log", [1]],
		[CEKILEN_S, "cekilen", [0, 1]],
		[HALAT_S[0], "rope", [0, 1, 2]],
		[37.0, "log", [0, 1]],
		[HALAT_S[1], "rope", [0, 1, 2]],
		[68.0, "log", [1, 2]],
		[80.0, "block", [0]],
		[ISTIF_S[0], "istif", []],
		[98.0, "kutuk", []],
		[105.0, "kutuk", []],
	]
	for p in plan:
		var s: float = p[0]
		var kind: String = p[1]
		var lanes: Array = p[2]
		var node := Node3D.new()
		track.add_child(node)
		node.position = Vector3(0, 0, -s)
		var o := {"s": s, "kind": kind, "lanes": lanes, "node": node, "resolved": false}
		if kind in ["cekilen", "kutuk", "istif"]:
			call("_kur_" + kind, o)
		match kind:
			"rope":
				_rope_team(o)
			"log":
				# Yola yuvarlanmış iki kütük: kadırganın sivri pruvası gelince iki yana, kızağın kenarına itilir (_work_tick)
				for l in lanes:
					var lg := Node3D.new()
					node.add_child(lg)
					lg.position = Vector3(LANES[l], 0.42, 0)
					if kutuk(lg, 0.42, 2.6, Vector3.ZERO, Vector3(0, 0, 90)) == null:
						Props.cyl(lg, 0.42, 2.6, Vector3.ZERO, C_LOG, Vector3(0, 0, 90), 8)
						Props.cyl(lg, 0.2, 0.02, Vector3(1.31, 0, 0), Color("c9a878"), Vector3(0, 0, 90), 8)
					var to := -1.0 if l == 0 or (l == 1 and lanes.has(2)) else 1.0
					_logs.append({"n": lg, "o": o, "home": lg.position, "to": to, "kicked": false})
			"block":
				for l in lanes:
					var sol2 := Soldier.new(Color("3f7a3a"), "point", "turban")
					sol2.set_meta("spk", "SPK_SOLDIER")
					sol2.set_meta("no_turn", true)
					sol2.position = Vector3(LANES[l], 0.0, 0)
					node.add_child(sol2)
					# Oyuncu yanından geçerken yakalamaya uzanır, kadırga gelince yoldan dışarı sıçrar (_work_tick)
					var out := signf(LANES[l]) if LANES[l] != 0.0 else 1.0
					_blockers.append({"sol": sol2, "o": o, "home": sol2.position, "out": out, "leapt": false, "grabbed": false})
		obstacles.append(o)
	_yag_dok()
	_kacanlar()


const CEKILEN_S := 9.0             # yoldan çekilen kütük
const HALAT_S := [26.0, 56.0]      # halat ekipleri (s≈23,5'teki ek yeri koşanı zıplatır: oraya konmaz)
# Yol ayrımı: sağda yedek döşeme (cep); kızağın ortasını ve sağını kereste istifi kapatır
const CEP_S0 := 86.0
const CEP_S1 := 116.0
const CEP_X := 10.4
const ISTIF_S := [93.0, 109.4]
const ISTIF_X := [-1.2, 4.7]
## Dökülmüş iç yağı: [s, x, yarıçap]
const YAG := [[44.5, -2.2, 1.7], [45.6, 0.9, 1.6], [51.6, 2.6, 1.6], [52.2, -0.6, 1.7], [61.6, 0.4, 1.6], [62.4, -2.6, 1.7],
	[74.2, 0.2, 1.9], [75.4, 3.1, 1.3]]

var _istif: Array = []           # [{n, home, xf, s, on}]
var _cekilen: Array = []
var _kopuk: MeshInstance3D
var _kop_t := -1.0


func _cepte(s: float, side: int, dist: float, pay: float) -> bool:
	return side > 0 and s > CEP_S0 - pay and s < CEP_S1 + pay and dist < CEP_X - WIDTH / 2.0 + pay


## Koşanın gidebildiği en sağ (yol ayrımında cep açılır, sonunda kızağa geri daralır)
func sag_sinir(s: float) -> float:
	var k := smoothstep(CEP_S0, CEP_S0 + 4.0, s) * (1.0 - smoothstep(CEP_S1 - 6.0, CEP_S1 - 1.0, s))
	return lerpf(WIDTH / 2.0 - 0.45, CEP_X - 0.55, k)


## Dökülmüş yağın üstünde mi (Kaygan parçasının "alan"ı)
func yagda(p: Vector3) -> bool:
	var s := world_to_s(p)
	var x := world_to_x(p)
	for y: Array in YAG:
		if Vector2((x - float(y[1])) / float(y[2]), (s - float(y[0])) / (float(y[2]) * 1.15)).length() < 1.0:
			return true
	return false


func _build_cep() -> void:
	var ln := CEP_S1 - CEP_S0
	var en := CEP_X - WIDTH / 2.0
	var z := -(CEP_S0 + CEP_S1) * 0.5
	var c := C_TRACK.lightened(0.07)
	var d := Props.solid(track, Vector3(en, 1.0, ln), Vector3(WIDTH / 2.0 + en * 0.5, -0.5, z), c)
	Props.set_pattern(d, c, "wood")
	for m in d.get_children():
		if m is MeshInstance3D:
			m.set_meta("no_bake", true)
	var kiris := Color("5f4329")
	Props.box(_track_deco, Vector3(0.3, 0.32, ln), Vector3(CEP_X - 0.15, 0.16, z), kiris)
	for s: float in [CEP_S0 + 0.15, CEP_S1 - 0.15]:
		Props.box(_track_deco, Vector3(en, 0.32, 0.3), Vector3(WIDTH / 2.0 + en * 0.5, 0.16, -s), kiris)
	var k := CEP_S0 + 1.0
	var i := 0
	while k < CEP_S1:
		Props.cyl(_track_deco, 0.1, 2.4, Vector3(CEP_X - 0.02, -0.75, -k), Color("4e3a26"), Vector3.ZERO, 6)
		# Yenilenmiş açık kalaslar: cep sonradan eklenmiş yedek döşeme
		Props.box(_track_deco, Vector3(en - 0.5, 0.03, 0.27), Vector3(WIDTH / 2.0 + en * 0.5 - 0.1, 0.015, -k - 0.9), Color("9a7a4e") if i % 2 == 0 else Color("86683f"))
		k += 2.4
		i += 1


## Dökülmüş yağ: sarı, yayvan, kenarı girintili leke ve topaklar; yanında devrilmiş kova
func _yag_dok() -> void:
	var kok := Node3D.new()
	track.add_child(kok)
	# Alt kat geniş ve ince, üst kat topaklanmış don yağı; kenarları yumuşak (tek düz levhaydı, beyaz kâğıt gibi duruyordu)
	for kat in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in YAG.size():
			var y: Array = YAG[j]
			var o := Vector2(y[1], -float(y[0]))
			var r0 := float(y[2])
			if kat == 0:
				_feather(st, _leke(o, r0 * 0.82, j), r0 * 0.24, 0.78)
				continue
			for t in 4:
				var u := TAU * t / 4.0 + j * 1.3
				var q := o + Vector2(cos(u), sin(u)) * r0 * (0.28 + 0.2 * absf(sin(t * 2.7 + j)))
				_feather(st, _leke(q, r0 * (0.16 + 0.05 * (t % 3)), j + t * 3), r0 * 0.13, 0.85)
		var leke := MeshInstance3D.new()
		leke.mesh = st.commit()
		leke.position.y = 0.022 + 0.012 * kat
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color("a98b45") if kat == 0 else Color("cdb878")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.14
		m.metallic_specular = 0.75
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = kat
		leke.material_override = m
		leke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leke.set_meta("no_walk", true)
		kok.add_child(leke)
	for j in range(0, YAG.size(), 2):
		var y: Array = YAG[j]
		var kova := Node3D.new()
		kok.add_child(kova)
		kova.position = Vector3(float(y[1]) + signf(float(y[1]) + 0.01) * (float(y[2]) + 0.1), 0.23, 0.4 - float(y[0]))
		kova.rotation = Vector3(PI * 0.5, 0.7 + j, 0.0)
		MUTFAK.esya(kova, "esya/el/esya_yag_kovasi", Vector3.ZERO, Vector3(0.42, 0.42, 0.42), 0.0)


## Girintili çıkıntılı leke halkası (yayılmış yağ)
func _leke(o: Vector2, r: float, tohum: int) -> Array:
	var h: Array = []
	for a in 30:
		var u := TAU * a / 30.0
		var rr := r * (0.86 + 0.13 * sin(u * 3.0 + tohum) + 0.07 * sin(u * 7.0 + tohum * 2.1))
		h.append(o + Vector2(cos(u) * rr, sin(u) * rr * 1.15))
	return h


## Kızağın üstünde çalışan işçiler: kaçan ve gemi görününce bağırıp kenara atlar (engel değil)
func _kacanlar() -> void:
	var renk := [Color("b3262d"), Color("c98a3a"), Color("3f7a3a"), Color("2f5fa8")]
	var i := 0
	for yer: Vector2 in [Vector2(-1.5, 2.9), Vector2(17.0, -3.0), Vector2(33.0, 3.2), Vector2(49.0, 0.6), Vector2(70.0, -3.1), Vector2(119.5, -2.6)]:
		var sol := Soldier.new(renk[i % 4], "grease" if i % 2 == 0 else "stand", "bork" if i % 2 == 0 else "turban")
		sol.set_meta("no_talk", true)
		sol.set_meta("no_turn", true)
		sol.position = Vector3(yer.y, 0.0, -yer.x)
		track.add_child(sol)
		_blockers.append({"sol": sol, "o": {"s": yer.x, "resolved": true}, "home": sol.position, "out": signf(yer.y), "leapt": false, "grabbed": true, "kacan": true})
		i += 1


## Geçitteki alçak kütük: istifin solundaki dar yolu enine keser
func _kur_kutuk(o: Dictionary) -> void:
	var x0 := -WIDTH / 2.0 + 0.2
	o["x"] = [x0, ISTIF_X[0]]
	var lg := Node3D.new()
	(o["node"] as Node3D).add_child(lg)
	lg.position = Vector3((x0 + ISTIF_X[0]) * 0.5, 0.44, 0)
	# Kabuğu soyulmuş açık renk kütük: kızağın koyu taban kütüklerinden uzaktan ayrılır
	var soyuk := Color("cfa468")
	if kutuk(lg, 0.32, ISTIF_X[0] - x0, Vector3.ZERO, Vector3(0, 0, 90), soyuk) == null:
		Props.cyl(lg, 0.32, ISTIF_X[0] - x0, Vector3.ZERO, soyuk, Vector3(0, 0, 90), 8)
	_logs.append({"n": lg, "o": o, "home": lg.position, "to": -1.0, "kicked": false})


## Kereste istifi: boyuna yatan kütükler, üç bölük, iki kat. Kadırga gelince savrulur (_tick_istif)
func _kur_istif(o: Dictionary) -> void:
	o["x"] = ISTIF_X
	o["son"] = ISTIF_S[1]
	var bolum := 4
	var boy := (float(ISTIF_S[1]) - float(ISTIF_S[0])) / bolum
	var r := 0.49
	var n := int((float(ISTIF_X[1]) - float(ISTIF_X[0])) / (r * 2.0))
	for b in bolum:
		for kat in 2:
			for i in n - kat:
				var lg := Node3D.new()
				track.add_child(lg)
				lg.position = Vector3(float(ISTIF_X[0]) + r + (i + kat * 0.5) * r * 2.0, r + kat * r * 1.74, -(float(ISTIF_S[0]) + (b + 0.5) * boy) + 0.26 * sin(i * 2.3 + b * 1.9 + kat))
				lg.rotation.y = 0.02 * sin(i * 4.7 + b * 2.9)
				var ton := Color("a47a4c").lerp(Color("c79a62"), 0.5 + 0.5 * sin(i * 3.1 + b * 1.7 + kat))
				var kr := r * (0.9 + 0.07 * sin(i * 5.3 + b * 3.7))
				if kutuk(lg, kr, boy - 0.55, Vector3.ZERO, Vector3(90, 0, 0), ton) == null:
					Props.cyl(lg, kr, boy - 0.55, Vector3.ZERO, ton, Vector3(90, 0, 0), 8)
				_istif.append({"n": lg, "home": lg.position, "s": float(ISTIF_S[0]) + b * boy, "on": true, "tw": null})


func _tick_istif(bow: float) -> void:
	# Kaçan yanından geçiyorsa kütükler öbür yana savrulur: dev kütük kameranın önünden geçip yolu kapatıyordu
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	var kacan := 0.0
	if pl and world_to_s(pl.global_position) < float(ISTIF_S[1]) + 6.0:
		kacan = world_to_x(pl.global_position) - (float(ISTIF_X[0]) + float(ISTIF_X[1])) * 0.5
	for l: Dictionary in _istif:
		if not l["on"] or bow < float(l["s"]) - 1.5:
			continue
		l["on"] = false
		var n: Node3D = l["n"]
		var a: Vector3 = l["home"]
		var yan := signf(a.x - 0.4 + randf_range(-0.6, 0.6)) if kacan == 0.0 else -signf(kacan)
		var b := Vector3(yan * randf_range(5.6, 7.4), 0.45, a.z - randf_range(1.0, 7.0))      # kaçışan takozcunun berisine düşer
		var don := Vector3(randf_range(-1.5, 1.5), randf_range(-2.4, 2.4), yan * -4.0)
		var yay := randf_range(1.3, 2.0)
		var tw := n.create_tween()
		tw.tween_method(func(t: float) -> void:
			n.position = a.lerp(b, t) + Vector3(0, sin(t * PI) * yay, 0)
			n.rotation = don * t, 0.0, 1.0, randf_range(0.45, 0.75)).set_ease(Tween.EASE_OUT)
		l["tw"] = tw
		if randf() < 0.3:
			Audio.sfx_at("kalas", n, -7.5)
			Vfx.dust_puff(self, n.global_position, 1.4)


func _istif_kur_geri() -> void:
	for l: Dictionary in _istif:
		if l["tw"] is Tween and (l["tw"] as Tween).is_valid():
			(l["tw"] as Tween).kill()
		l["on"] = true
		(l["n"] as Node3D).position = l["home"]
		(l["n"] as Node3D).rotation = Vector3.ZERO


## Yolu kapatan kütüğü kenardaki işçi halatla çeker, yol açılır (o["acik"])
func _kur_cekilen(o: Dictionary) -> void:
	var s: float = o["s"]
	var lg := Node3D.new()
	track.add_child(lg)
	var ev := Vector3(-1.2, 0.42, -s)
	lg.position = ev
	if kutuk(lg, 0.4, 4.8, Vector3.ZERO, Vector3(0, 0, 90)) == null:
		Props.cyl(lg, 0.4, 4.8, Vector3.ZERO, C_LOG, Vector3(0, 0, 90), 8)
	var adam := Soldier.new(Color("c98a3a"), "haul", "bork")
	adam.set_meta("no_talk", true)
	adam.set_meta("no_turn", true)
	adam.set_meta("no_unclip", true)
	add_child(adam)
	var ip := _rope_make(self, 0.04, Color("c9b48a"))
	var c := {"o": o, "n": lg, "ev": ev, "adam": adam, "ip": ip, "t": 0.0, "on": false}
	_cekilen.append(c)
	_cekilen_yaz(c)


## t: 0 kütük yolda … 1 kenarda
func _cekilen_yaz(c: Dictionary) -> void:
	var t: float = c["t"]
	var s: float = c["o"]["s"]
	var u := smoothstep(0.0, 1.0, t)
	var lg: Node3D = c["n"]
	lg.position = (c["ev"] as Vector3) + Vector3(-5.6 * u, 0.12 * sin(u * PI), 0.0)
	var adam: Soldier = c["adam"]
	var yer := _ground_at(s, -WIDTH / 2.0 - 3.2 - 3.4 * u)
	var uc := track.to_global(lg.position + Vector3(-2.4, 0.1, 0))
	var bel := yer + Vector3(0, Soldier.HALAT_Y, 0)
	adam.global_position = yer
	adam.rope = [uc.lerp(bel, 0.6), bel + Vector3(-Soldier.HALAT_SON, 0.05, 0)]
	if Soldier.HALAT:
		adam.global_position += Vector3(0, 0, Soldier.HALAT_YAN)
		_halata_don(adam)
	else:
		adam.face_toward(Vector3(uc.x, yer.y, uc.z))
	_rope_set(c["ip"], [uc, uc.lerp(bel, 0.6), bel + Vector3(-Soldier.HALAT_SON, 0.05, 0)])


func _tick_cekilen(delta: float, cam_s: float) -> void:
	for c: Dictionary in _cekilen:
		var ds: float = float(c["o"]["s"]) - cam_s
		if not c["on"] and ds < 22.0 and ds > -4.0:
			c["on"] = true
			Audio.sfx_at("zorlan", c["adam"], 4.0)
		if c["on"] and float(c["t"]) < 1.0:
			c["t"] = minf(1.0, float(c["t"]) + delta / 2.2)
			(c["adam"] as Soldier).heave = maxf((c["adam"] as Soldier).heave, 0.6)
			_cekilen_yaz(c)
			c["o"]["acik"] = float(c["t"]) > 0.55
			if float(c["t"]) >= 1.0:
				Audio.sfx_at("kalas", c["n"], -9.0)


func _cekilen_geri() -> void:
	for c: Dictionary in _cekilen:
		c["t"] = 0.0
		c["on"] = false
		c["o"]["acik"] = false
		_cekilen_yaz(c)


## Koşunun sonu: çekme halatı kopar, kırbaç gibi kaçanın yanından öne savrulur; kadırga yan döner
func halat_kop() -> void:
	if _kop_t >= 0.0:
		return
	_kop_t = 0.0
	if _kopuk == null:
		_kopuk = Stage.rope(track, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.055, Color("b89a6a"))
	_kopuk.visible = true
	Audio.sfx("whoosh_fly", -2.0, 0.8)
	Audio.sfx("ip_kop", 2.5, 0.86)
	if ship:
		Audio.sfx_at("tahta_kir", ship, -13.5, 1.24)


## Kopan halat suya düşer ve batar: yüzenin gözünün önünde havada asılı kalıyordu
func halat_bat() -> void:
	if _kop_t < 0.0 or _kopuk == null:
		return
	var tw := create_tween()
	tw.tween_property(_kopuk, "position", _kopuk.position + Vector3(0, -4.5, 0), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_kopuk.visible = false
		_kopuk.position = Vector3.ZERO)


func halat_sifirla() -> void:
	_kop_t = -1.0
	if _kopuk:
		_kopuk.visible = false
	if ship:
		ship.rotation = Vector3.ZERO


func _tick_kopuk(delta: float, bow: float) -> void:
	if _kop_t < 0.0:
		return
	_kop_t += delta
	var t := _kop_t
	ship.rotation = Vector3(0.0, 0.13 * (1.0 - exp(-t * 1.6)) + 0.05 * sin(t * 4.2) * exp(-t * 0.7), 0.075 * sin(t * 3.1) * exp(-t * 0.5) - 0.05 * minf(t, 1.0))
	if t > 1.6:
		return
	var u := clampf(t / 0.9, 0.0, 1.0)
	var pts: Array = []
	var kok := Vector3(2.3, lerpf(2.2, 1.2, u), -bow)
	var ln := 6.0 + 24.0 * (1.0 - pow(1.0 - u, 2.0))
	for i in 15:
		var v := i / 14.0
		var dalga := sin(v * 9.0 - t * 16.0) * v * (1.0 - u * 0.8)
		pts.append(kok + Vector3(1.4 * v + dalga * 1.1, -kok.y * v * u + 0.1 * u + absf(dalga) * 1.3 + (1.0 - u) * 1.4 * v, -ln * v))
	Stage.rope_to(_kopuk, pts)


func reset_obstacles_after(s: float) -> void:
	for o in obstacles:
		if o["s"] > s:
			o["resolved"] = false
			o["cleared"] = false
			(o["node"] as Node3D).visible = true
	# Yakalanınca sahne geri sarılır: halatlar yeniden gerilir, kütükler ve yoldaki askerler yerine döner
	for tm: Dictionary in _rope_teams:
		if tm["o"]["s"] > s:
			_rope_raise(tm)
	for lg: Dictionary in _logs:
		if lg["o"]["s"] > s:
			lg["kicked"] = false
			var n: Node3D = lg["n"]
			n.position = lg["home"]
			n.rotation = Vector3.ZERO
	for b: Dictionary in _blockers:
		if b["o"]["s"] > s:
			b["leapt"] = false
			b["grabbed"] = b.get("kacan", false)
			var sol: Soldier = b["sol"]
			sol.position = b["home"]
			sol.rotation = Vector3.ZERO
			sol.remove_meta("airborne")
	_istif_kur_geri()
	_cekilen_geri()
	halat_sifirla()
	# Kenara sıçramış yağcılar da işlerinin başına döner (yoksa gemi ikinci gelişinde kıpırdamadan dikiliyorlardı)
	for g: Dictionary in _greasers:
		if float(g["s"]) > s and g["away"]:
			var tw = g.get("tw")
			if tw is Tween and (tw as Tween).is_valid():
				(tw as Tween).kill()
			var ys: Soldier = g["sol"]
			ys.global_position = g["home"]
			ys.face_toward(s_to_world(float(g["s"]) + 1.0, 0.0))
			_relax(ys)
			ys.pose = "grease"
			g["away"] = false


# ---------------------------------------------------------------- Haliç

func _build_bottom() -> void:
	var end := end_point()
	# Kum şeridi
	# (önü koyların gerisinde biter: girintide suyun üstünde görünmez kumda yürünmesin; ötesi arazinin kendi çarpışması)
	var sand := Props.solid(self, Vector3(80, 1.0, 4.6), Vector3(end.x, water_y - 0.3, end.z + 4.7), C_SAND)
	Props.set_pattern(sand, C_SAND, "concrete")
	# Görünen kumsal arazinin kendisi (ground_h): kutunun yalnız çarpışması kalır
	for c in sand.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visible = false
	# Dalgalı su (low-poly gölgelendirici)
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 150
	pm.subdivide_depth = 150
	_water.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	sh.set_shader_parameter("shore_z", 1.0e6)      # düz köpük çizgisi girintili kıyıyı izlemez; köpük Nature.shore_band'de
	sh.set_shader_parameter("foam_width", 1.6)           # dar köpük şeridi (4 m'lik şerit suyun üstünde düz soluk bir levha gibiydi)
	_water.material_override = sh
	_water.position = Vector3(end.x, water_y, end.z - 380)
	if in_world:
		_water.free()                 # dünyanın Haliç'i (aynı yükseklikte; iki yüzey titreşirdi)
		_water = null
	else:
		add_child(_water)
	# Deniz tabanı: dalışta aşağıda boşluk değil kum görünür. Tek haritada sığlık (_build_swim_scenery) hepsini örter: kurulmaz
	if not in_world:
		var bed := Props.box(self, Vector3(900, 1.0, 900), Vector3(end.x, water_y - 7.5, end.z - 380.0), Color("6f7f62"))
		bed.material_override = Props.mat(Color("6f7f62"), 0.0, false, "", false)
		for i in 40:
			var r := RandomNumberGenerator.new()
			r.seed = 90 + i
			var rp := Vector3(end.x + r.randf_range(-45, 45), water_y - 7.0, end.z - r.randf_range(4, 80))
			var rock := Props.ball(self, r.randf_range(0.4, 1.3), rp, Color("5d6a55"), Vector3(1.0, 0.6, 1.2), 6)
			rock.material_override = Props.mat(Color("5d6a55"), 0.0, false, "", false)
	# İskele
	# (tek dokulu düz levhaydı, kıyıya değmeden suyun üstünde duruyordu): kirişler, aralıklı döşeme, dibe inen kazıklar; başı kumda
	var isk := Vector3(end.x + 22.0, water_y, end.z)
	var ir := RandomNumberGenerator.new()
	ir.seed = 2208
	var tah: Array = []
	var iz := -9.0
	while iz < 0.9:
		var en := ir.randf_range(0.19, 0.27)
		tah.append([Vector3(2.0 + ir.randf_range(-0.12, 0.16), 0.05, en), isk + Vector3(ir.randf_range(-0.05, 0.05), 0.42 + ir.randf_range(-0.008, 0.008), iz + en * 0.5),
				Color("8a6c4a").darkened(ir.randf_range(0.0, 0.3)), Vector3(0, ir.randf_range(-1.6, 1.6), 0)])
		iz += en + 0.022
	for sx: float in [-0.72, 0.72]:
		tah.append([Vector3(0.14, 0.17, 9.9), isk + Vector3(sx, 0.31, -4.05), Color("5f4730"), Vector3.ZERO])
	MUTFAK.kalaslar(self, tah)
	var kzk: Array = []
	for zz: float in [-8.7, -4.3, -0.6]:      # kıyıya yüzenin düz yolu (z −6) iki kazığın ortasından geçer; -5,9'daki kazığa burun buruna takılıyordu
		for sx: float in [-0.98, 0.98]:
			kzk.append([isk + Vector3(sx * 1.04, -2.6, zz), isk + Vector3(sx, 0.78 + ir.randf_range(-0.1, 0.16), zz + ir.randf_range(-0.05, 0.05)), 0.105])
		kzk.append([isk + Vector3(-1.05, 0.2, zz + 0.12), isk + Vector3(1.05, 0.2, zz + 0.12), 0.06])
	MUTFAK.direkler(self, kzk, Color("5a4430"), 229)
	# Üstünde yürünür: döşemenin altında görünmez katı, kazıklara ince silindir; kıyı ucunda kuma inen iki kalaslık rampa
	Props.solid(self, Vector3(2.04, 0.1, 9.95), isk + Vector3(0, 0.395, -4.03), Color.WHITE).get_child(0).visible = false
	for k: Array in kzk:
		if float(k[2]) > 0.1:
			var ku: Vector3 = k[1]
			BitkiKit.govde(self, Vector3(ku.x, water_y - 2.6, ku.z), 0.11, ku.y - water_y + 2.6)
	var r0 := isk + Vector3(0, 0.43, 0.8)
	var r1 := Vector3(isk.x, surface_h(isk.x, end.z + 2.7) + 0.02, end.z + 2.7)
	var rv := r1 - r0
	var ryaw := rad_to_deg(atan2(rv.y, rv.z))
	var rmp: Array = []
	for sx: float in [-0.52, 0.0, 0.52]:
		rmp.append([Vector3(0.48, 0.05, rv.length()), (r0 + r1) * 0.5 + Vector3(sx, 0, 0), Color("7d6040").darkened(0.12 * absf(sx)), Vector3(-ryaw, 0, 0)])
	MUTFAK.kalaslar(self, rmp)
	var rk := Props.solid(self, Vector3(1.56, 0.06, rv.length()), (r0 + r1) * 0.5, Color.WHITE, Vector3(-ryaw, 0, 0))
	rk.get_child(0).visible = false
	Stage.rope_wrap(self, isk + Vector3(-0.98, 0, -8.7), 0.115, 0.5, 0.62, 3.0, 0.018, Color("b89a6a"))
	# Kıyıda fıçılar (tur 4): suyun hemen üstündeki kuma oturur (eskiden düz kapaklı üç silindir suyun üstünde havada
	# duruyordu); çıkış yerinin gerisinde kalır (iniş seçimi _spot_clear önündeki kutuya bakar)
	var sp := shore_point()
	for i in 3:
		var fx := sp.x - 3.2 + i * 0.85
		_shore_barrel(Vector3(fx, 0.0, end.z + 0.1 + (0.35 if i == 1 else 0.0) + maxf(0.0, kiyi_kay(fx))), i == 2, float(i) * 70.0)
	for i in 2:
		var sol := Soldier.new(Color("b3262d") if i == 0 else Color("2f5fa8"), "stand", "bork")
		# Kıyıdaki ikizler: Hasan (kırmızı) ile Hüseyin (mavi). Gizlice çıkınca onlar konuşur; yakalanınca
		# "Islak bir Frenk casusu!" diyen asker de onlardan biri (kartta en yakını)
		sol.set_meta("spk", "SPK_HASAN" if i == 0 else "SPK_HUSEYIN")
		sol.set_meta("speaker", "SPK_SOLDIER")
		# (denizin üstünde duruyorlardı; çıkışta _place_watchers yanına getirir)
		var sx := sp.x - 5.6 + i * 1.2
		var sz := end.z + 2.4 + maxf(0.0, kiyi_kay(sx))
		sol.position = Vector3(sx, surface_h(sx, sz), sz)
		sol.rotation_degrees.y = 150
		add_child(sol)


## Kıyı fıçısı: tahta tahta, ortası şişkin, demir çemberli, kapaklı; kuma oturur. lying: yan yatık.
func _shore_barrel(at: Vector3, lying: bool, yaw: float) -> void:
	var g := Node3D.new()
	add_child(g)
	var base_y := surface_h(at.x, at.z)
	g.position = Vector3(at.x, base_y - 0.02, at.z)
	g.rotation_degrees.y = yaw
	var h := 0.8
	if MUTFAK.acik():      # düz turuncu silindir ve kutu çıtalardı: karınlı, tahta tahta, çemberli gerçek fıçı (tek ağ)
		var mi := MeshInstance3D.new()
		mi.mesh = Props.fici_ag(0.34, h, Color("6f5034"))
		mi.material_override = Props.fici_mat()
		mi.position = Vector3(0.4, 0.33, 0) if lying else Vector3(0, h * 0.5, 0)
		mi.rotation_degrees.z = 90.0 if lying else 0.0
		g.add_child(mi)
		return
	var wood := Color("8a5f3a")
	var body := Node3D.new()
	g.add_child(body)
	# Şişkin gövde: üç kat (alt, orta, üst), her kat koni gövdeli
	Props.cyl(body, 0.3, h * 0.36, Vector3(0, h * 0.18, 0), wood.darkened(0.08), Vector3.ZERO, 10, 0.34)
	Props.cyl(body, 0.34, h * 0.3, Vector3(0, h * 0.51, 0), wood, Vector3.ZERO, 10, 0.34)
	Props.cyl(body, 0.34, h * 0.36, Vector3(0, h * 0.82, 0), wood.darkened(0.08), Vector3.ZERO, 10, 0.3)
	# Tahta çizgileri: dikey ince koyu şeritler
	for k in 10:
		var a := TAU * k / 10.0 + 0.15
		Props.box(body, Vector3(0.012, h * 0.96, 0.02), Vector3(cos(a) * 0.335, h * 0.5, sin(a) * 0.335), wood.darkened(0.35), Vector3(0, -rad_to_deg(a), 0))
	# Demir çemberler (alt, üst, ortada ikisi)
	for hy: float in [0.1, 0.28, 0.52, 0.7]:
		var r := 0.31 if hy < 0.2 or hy > 0.6 else 0.345
		Props.ring(body, r - 0.012, r + 0.03, Vector3(0, hy, 0), Color("3a3634"), Vector3.ZERO)
	# Kapak: hafif içbükey, koyu halka çerçeveli
	Props.cyl(body, 0.29, 0.03, Vector3(0, h + 0.005, 0), wood.lightened(0.1), Vector3.ZERO, 10)
	if lying:
		body.rotation_degrees = Vector3(0, 0, 90)
		body.position = Vector3(0.4, 0.34, 0)


func _build_far_shore() -> void:
	var first := get_child_count()
	var end := end_point()
	var base_y := water_y
	var far_z := end.z - 150.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# Karşı kıyı zemini
	Props.box(self, Vector3(600, 6, 70), Vector3(end.x, base_y - 2.2, far_z - 33), C_STONE_DARK)
	# Arkadaki tepeler (şehrin yedi tepesi, low-poly)
	var far_noise := FastNoiseLite.new()
	far_noise.seed = 7
	far_noise.frequency = 0.012
	var hf := func(x: float, z: float) -> float:
		var d := clampf((far_z - 40.0 - z) / 180.0, 0.0, 1.0)
		return base_y + 1.0 + d * 26.0 + far_noise.get_noise_2d(x, z) * (4.0 + d * 14.0)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("4a6e30").lerp(Color("6a7640"), clampf(far_noise.get_noise_2d(x * 2.0, z * 2.0) + 0.5, 0.0, 1.0))
		return c.darkened(0.12) if steep > 0.4 else c
	add_child(LowPoly.terrain(end.x - 420, end.x + 420, far_z - 320, far_z - 50, 42, 16, hf, cf))

	# Şehrin evleri: basamak basamak yükselen sıralar
	var walls_c := [Color("efe0c2"), Color("e3c9a0"), Color("d9b48a"), Color("f2e8d6"), Color("dcc0a8"), Color("e8d2b8")]
	for i in 150:
		var hx := rng.randf_range(-200, 200)
		var depth := rng.randf_range(6, 55)
		var hz := far_z - depth
		var ground := base_y + 1.0 + depth * 0.12
		var w := rng.randf_range(4.0, 7.0)
		var h := rng.randf_range(3.5, 7.5)
		var d := rng.randf_range(4.0, 6.5)
		var house := Node3D.new()
		house.position = Vector3(end.x + hx, ground, hz)
		house.rotation_degrees.y = [0.0, 90.0, 8.0, -6.0][i % 4]
		add_child(house)
		Props.box(house, Vector3(w, h, d), Vector3(0, h / 2.0, 0), walls_c[i % walls_c.size()])
		if i % 3 == 0:
			# Ahşap çıkma kat
			Props.box(house, Vector3(w + 0.8, 1.8, d * 0.7), Vector3(0, h + 0.9, 0), Color("8a6440"))
			Props.prism(house, Vector3(w + 1.2, 1.8, d + 0.6), Vector3(0, h + 2.7, 0), C_ROOF)
		else:
			Props.prism(house, Vector3(w + 0.6, 1.8, d + 0.6), Vector3(0, h + 0.9, 0), C_ROOF.lerp(Color("c86a45"), rng.randf()))
	# Kiliseler: kubbeli
	for i in 6:
		var cx := rng.randf_range(-180, 180)
		var cz := far_z - rng.randf_range(15, 50)
		var gy := base_y + 1.0 + (far_z - cz) * 0.12
		var ch := Vector3(end.x + cx, gy, cz)
		Props.box(self, Vector3(10, 8, 12), ch + Vector3(0, 4, 0), Color("d9a67a"))
		Props.cyl(self, 3.2, 2.0, ch + Vector3(0, 9, 0), Color("d9a67a"), Vector3.ZERO, 10)
		Props.ball(self, 3.3, ch + Vector3(0, 10, 0), Color("8e9aa3"), Vector3(1, 0.8, 1), 10)
	# Selviler
	for i in 40:
		var tx := rng.randf_range(-200, 200)
		var tz := far_z - rng.randf_range(5, 55)
		var tree := Node3D.new()
		_cypress(tree, rng.randf_range(6, 11))
		tree.position = Vector3(end.x + tx, base_y + 1.0 + (far_z - tz) * 0.12, tz)
		add_child(tree)

	# Deniz surları: tuğla bantlı taş, burçlar
	Props.box(self, Vector3(420, 9, 3), Vector3(end.x, base_y + 4.5, far_z), C_STONE)
	for band in [2.5, 6.0]:
		Props.box(self, Vector3(420.2, 0.5, 3.1), Vector3(end.x, base_y + band, far_z), C_BRICK)
	var x := -210.0
	while x <= 210.0:
		Props.box(self, Vector3(1.2, 1.2, 3.2), Vector3(end.x + x, base_y + 9.6, far_z), C_STONE)
		if int(x) % 24 == 0:
			var tower := Vector3(end.x + x, base_y, far_z)
			Props.box(self, Vector3(6, 14, 6), tower + Vector3(0, 7.0, 0), C_STONE_DARK)
			for band2 in [3.0, 7.0, 11.0]:
				Props.box(self, Vector3(6.1, 0.5, 6.1), tower + Vector3(0, band2, 0), C_BRICK)
			for cx2 in [-2.2, 0.0, 2.2]:
				Props.box(self, Vector3(1.0, 1.0, 6.2), tower + Vector3(cx2, 14.5, 0), C_STONE_DARK)
		x += 3.0

	# Ayasofya: merkezi kubbe, iki yarım kubbe, payandalar (1453'te minaresi yoktu)
	var hs := Vector3(end.x + 40, base_y + 6.0, far_z - 48)
	var ochre := Color("cc8f63")
	Props.box(self, Vector3(34, 16, 30), hs + Vector3(0, 8, 0), ochre)
	for bx in [-18.0, 18.0]:
		for bz in [-12.0, 12.0]:
			Props.box(self, Vector3(4, 20, 6), hs + Vector3(bx, 10, bz), ochre.darkened(0.08))
	Props.cyl(self, 11.5, 3.0, hs + Vector3(0, 17.5, 0), ochre, Vector3.ZERO, 16)
	Props.ball(self, 11.8, hs + Vector3(0, 19, 0), Color("8e9aa3"), Vector3(1, 0.55, 1), 16)
	for sz in [-13.0, 13.0]:
		Props.ball(self, 8.5, hs + Vector3(0, 15, sz), Color("8e9aa3"), Vector3(1, 0.5, 0.8), 12)
	for i in 12:
		var a := TAU * i / 12.0
		Props.box(self, Vector3(1.2, 1.4, 1.2), hs + Vector3(cos(a) * 11.6, 18.2, sin(a) * 11.6), ochre.darkened(0.05))

	# Galata Kulesi (bu kıyıda, solda)
	var gx := end.x - 58.0
	var gz := end.z + 6.0
	var gt := Vector3(gx, ground_h(gx, gz), gz)
	Props.cyl(self, 4.0, 32.0, gt + Vector3(0, 16, 0), C_STONE_DARK, Vector3.ZERO, 12)
	for band3 in [8.0, 20.0]:
		Props.cyl(self, 4.05, 0.6, gt + Vector3(0, band3, 0), C_STONE_DARK, Vector3.ZERO, 12)
	Props.cyl(self, 4.7, 2.0, gt + Vector3(0, 32, 0), C_STONE_DARK, Vector3.ZERO, 12)
	Props.cyl(self, 4.6, 9.0, gt + Vector3(0, 37.5, 0), Color("6d7f8f"), Vector3.ZERO, 12, 0.2)

	# Karşı kıyı durağan: ~800 parça birkaç ağ örgüsüne birleşir (Props.bake_static; Bölüm 2 kare başına ~10 bin çizim)
	Props.bake_static(self, get_children().slice(first))

func _build_chain_and_boat() -> void:
	# Haliç zinciri: yüzen kütükler ve halkalar (tek haritada dünyanın zinciri ağızdadır; burada kurulmaz)
	var cp := chain_point()
	var a := Vector3(cp.x - 10, water_y, cp.z + 25)
	var b := Vector3(cp.x + 30, water_y, cp.z - 120)
	var n := 0 if in_world else 34
	for i in n:
		var t := float(i) / (n - 1)
		var p := a.lerp(b, t)
		var dir := (b - a).normalized()
		var yaw := rad_to_deg(atan2(dir.x, dir.z))
		if kutuk(self, 0.35, 2.6, p + Vector3(0, 0.1, 0), Vector3(90, yaw, 0)) == null:
			Props.cyl(self, 0.35, 2.6, p + Vector3(0, 0.1, 0), C_LOG, Vector3(90, yaw, 0), 8)
		Props.ring(self, 0.12, 0.2, p + dir * 1.6 + Vector3(0, 0.25, 0), Color("4a4d52"), Vector3(0, yaw, 90))
	# Kayık ve kayıkçı
	boat = Node3D.new()
	add_child(boat)
	var ks := [
		{"z": -2.8, "w": 0.05, "top": 0.75, "bottom": 0.35},
		{"z": -1.8, "w": 0.6, "top": 0.55, "bottom": -0.05},
		{"z": 0.5, "w": 0.75, "top": 0.5, "bottom": -0.1},
		{"z": 2.0, "w": 0.6, "top": 0.55, "bottom": -0.05},
		{"z": 2.6, "w": 0.35, "top": 0.7, "bottom": 0.2},
	]
	boat.add_child(LowPoly.hull(ks, Color("6b4428"), Color("2f5fa8"), 0.4))
	MUTFAK.kalaslar(boat, Kit.kayik_tahta(ks, 0.14, [[0.68, 0.4], [-1.1, 0.42]]))      # döşemesi yoktu: içinden deniz görünüyordu
	# Omurga: sualtından bakınca kayığın altı düz koyu bir yamuk levha gibi görünüyordu (tur 3)
	Props.box(boat, Vector3(0.09, 0.12, 4.4), Vector3(0, -0.14, -0.05), Color("3e2614"))
	var rower := Soldier.new(Color("c98a3a"), "stand", "turban")
	rower.set_meta("spk", "SPK_ROWER")
	rower.position = Vector3(0, 0.1, 0.6)
	rower.scale = Vector3.ONE * 0.9
	boat.add_child(rower)
	rower.rig.activity = "row"                 # oturur, iki elinde birer kürek (OarGrip), kendi temposuyla çeker
	boat.position = Vector3(cp.x + 60, water_y, cp.z + 12)
	var pair: Array = []
	for side: float in [-1.0, 1.0]:
		var oar := OarGrip.make_oar(boat, Vector3(side * 0.72, 0.62, 1.1), side, 0.6, 1.7, 0.035, Vector2(0.45, 0.16), 0.14)
		pair.append([oar, "auto"])
		_boat_oars.append({"oar": oar, "side": side, "out": 1.7, "wet": false})      # pala suya girince halka (_tick_water)
	OarGrip.attach(rower, pair, water_y)
	boat.rotation_degrees.y = 90


# ---------------------------------------------------------------- su efektleri

## Dalış: sualtında yoğun, yeşil-mavi sis (uzaktaki her şey ve gökyüzü kaybolur).
func set_underwater(on: bool) -> void:
	if _fog_air.is_empty():
		_fog_air = {"density": _env.fog_density, "color": _env.fog_light_color, "sky": _env.fog_sky_affect}
	for sh in _shafts:
		sh.visible = on
	_underwater_on = on
	for bc in _bubble_cols:
		if is_instance_valid(bc):
			(bc as Node3D).visible = on
	if on:
		_env.fog_density = 0.07
		_env.fog_light_color = Color("2f8a86")
		_env.fog_sky_affect = 1.0
	else:
		_env.fog_density = _fog_air["density"]
		_env.fog_light_color = _fog_air["color"]
		_env.fog_sky_affect = _fog_air["sky"]
	(load("res://scripts/level/isik.gd") as GDScript).call("hemen")


func _particles(pos: Vector3, amount: int, color: Color, radius: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 5
	p.mesh = m
	var mat := StandardMaterial3D.new()
	Vfx._yakin_sol(mat)      # göze yakın damla solar: dalan oyuncunun ekranını köşeli, soluk bir çokgen kaplıyordu
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = mat
	p.amount = amount
	p.position = pos
	add_child(p)
	return p


## Suya çarpma (tur 4): küçük damlacık demeti ve genişleyen, yuvarlak, yumuşak kenarlı iki köpük halkası, kısa ömürlü.
## Eskiden 15 m'ye açılan dolu bir simit (sert kenarlı beyaz üçgenler, ekranı kaplayan levha) vardı.
func splash(pos: Vector3, big := false) -> void:
	var at := Vector3(pos.x, water_y + 0.1, pos.z)
	# Damlalar küçük ve yarı saydam (2-4 cm), kısa ömürlü (Vfx.splash ile aynı boy: eskiden 9 cm'e varıyordu)
	var drops := _particles(at, 80 if big else 44, Color(0.92, 0.97, 1.0, 0.6), 0.016 if big else 0.013)
	drops.gravity = Vector3(0, -12.0, 0)
	drops.one_shot = true
	drops.explosiveness = 0.92
	drops.lifetime = 0.85
	drops.direction = Vector3.UP
	drops.spread = 32.0
	drops.initial_velocity_min = 2.5 if big else 2.0
	drops.initial_velocity_max = 7.5 if big else 5.0
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.3
	drops.emitting = true
	var k := 1.0 if big else 0.55
	ripple(at, 0.25, 0.9 + 1.7 * k, 0.9, 0.5)
	ripple(at, 0.12, 0.6 + 0.9 * k, 0.6, 0.4)
	get_tree().create_timer(1.6, false).timeout.connect(func():
		if is_instance_valid(drops):
			drops.queue_free())


## Sualtında yükselen kabarcıklar.
func bubbles(pos: Vector3, seconds := 1.2) -> void:
	# Küçük, yuvarlak, yarı saydam, yükseldikçe büyüyen kabarcıklar (tur 3: eskiden düz beyaz çokgenler); yüzeye kadar
	# yükselip söner, sudan dışarı taşmaz
	Vfx.bubbles(self, pos, seconds, clampf(water_y - pos.y, 0.6, 2.0), 26)


# ---------------------------------------------------------------- yüzme alanı

## Batık kadırganın yelkeni: sudan bembeyaz, dümdüz bir üçgen çıkıyordu, ne olduğu anlaşılmıyordu. Islak, kirli, lime lime
## bez; suya yakın yeri yosunlu.
func _batik_yelken(gemi: Node3D) -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform float su_y = 0.0;
varying vec3 yer;
varying vec3 dun;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	yer = VERTEX;
	dun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = yer.zy;
	float n = gur(p * vec2(2.2, 1.3)) * 0.65 + gur(p * vec2(9.0, 3.5)) * 0.35;
	float lime = smoothstep(0.45, 0.8, gur(vec2(p.x * 7.0, p.y * 0.7)));      // dikey yırtıklar
	if (n + lime * 0.24 > 0.74) { discard; }
	float dikis = smoothstep(0.06, 0.0, abs(fract(p.x * 1.6) - 0.5)) * 0.18;
	vec3 c = mix(vec3(0.46, 0.42, 0.33), vec3(0.29, 0.26, 0.21), gur(p * 3.0));
	c *= 1.0 - dikis;
	c = mix(vec3(0.10, 0.14, 0.09), c, smoothstep(-0.1, 0.55, dun.y - su_y + gur(p * 6.0) * 0.25));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("su_y", water_y)
	for n in gemi.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var es := mi.mesh.surface_get_material(i)
			if es != null and es.resource_name == "yelken":
				mi.set_surface_override_material(i, m)
				continue
			var bm := mi.get_active_material(i) as BaseMaterial3D      # Props.model'in kopyası: sudan çıkan direk ıslak ve kararmış
			if bm != null:
				bm.albedo_color = Color(bm.albedo_color.r * 0.34, bm.albedo_color.g * 0.36, bm.albedo_color.b * 0.36)


## Yüzme alanı: sığlık, yosun ormanı, deniz çayırı, batık kadırga, amforalar, balık sürüleri, ışık hüzmeleri
## (sualtı); demirli Osmanlı kadırgaları, yüzen kütük ve fıçılar, kayıp bir fes (yüzey).
func _build_swim_scenery() -> void:
	var end := end_point()
	var start := swim_start()
	var shore := shore_point()
	var yolu := chain_point()                    # yüzme yolu: enkaz ve amfora bunun üstünde
	var chain := end + Vector3(-34, 0, -30)      # sualtı süsü ve batık kadırga: yolun açığında, derinde
	var bed_y := water_y - 4.4
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	# Sığlık: yüzme yollarının altı; dalınca tabanı görürsün
	# Dip kenarsız (tur 3): eskiden 110 × 80 m'lik kutunun keskin kenarı ve altındaki daha derin taban sisin içinde basamak
	# gibi görünüyordu; dip sisin göremediği uzaklığa kadar uzanır
	var shoal := Props.box(self, Vector3(420, 1.0, 340), Vector3(end.x - 12, bed_y - 0.5, end.z - 160), Color("8a946a"))
	shoal.material_override = Props.mat(Color("8a946a"), 0.0, false, "", false)
	var area := Rect2(end.x - 62, end.z - 76, 104, 70)
	# Dip: açık kum (eskiden yeşilimsi düz kutu); yosun demetleri dipte kümeler hâlinde, akıntıda salınır (köşe
	# gölgelendiricisi: Vfx.sway_material); aralarda deniz çayırı. Eskiden 520 dik yeşil çubuk ve 420 çapraz dikdörtgen.
	shoal.material_override = Props.mat(Color("c2b48a"), 0.0, false, "", false)
	var xf: Array = []
	var cols: Array = []
	for cl in 70:
		var cx := rng.randf_range(area.position.x, area.end.x)
		var cz := rng.randf_range(area.position.y, area.end.y)
		for k in rng.randi_range(2, 6):
			var x := cx + rng.randf_range(-1.6, 1.6)
			var z := cz + rng.randf_range(-1.6, 1.6)
			if Vector2(x - start.x, z - start.z).length() < 2.5:
				continue
			var h := rng.randf_range(0.6, 1.25)
			xf.append(_td(Vector3(x, bed_y, z), Vector3(rng.randf_range(-6, 6), rng.randf() * 360.0, rng.randf_range(-6, 6)), Vector3(1, h, 1)))
			cols.append(Color("3f6a32").lerp(Color("7a8a3a"), rng.randf()))
	var weed := Scenery.scatter(self, Nature.seaweed_mesh(), xf, cols, Vfx.sway_material(true))
	weed.set_meta("no_walk", true)
	var tuft := Nature.tuft()
	xf = []
	cols = []
	for i in 380:
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		xf.append(_td(Vector3(x, bed_y, z), Vector3(0, rng.randf() * 360.0, 0), Vector3.ONE * rng.randf_range(0.8, 1.8)))
		cols.append(Color("5a7a3a").lerp(Color("a89a5a"), rng.randf()))
	Scenery.scatter(self, tuft, xf, cols, Nature.grass_material()).set_meta("no_walk", true)
	# Kabarcık sütunları: batığın gövdesinden ve dipteki iki çatlaktan
	for bp: Vector3 in [start.lerp(chain, 0.62) + Vector3(-4.0, 0, 3.0), start + Vector3(-6.0, 0, -12.0), start.lerp(shore, 0.5) + Vector3(2, 0, -3)]:
		_bubble_cols.append(Vfx.bubble_column(self, Vector3(bp.x, bed_y + 0.3, bp.z), 4.0, 12))
	var stone := Scenery._ball(1.0)
	xf = []
	cols = []
	for i in 90:
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var r := rng.randf_range(0.25, 0.9)
		xf.append(_td(Vector3(x, bed_y + r * 0.3, z), Vector3(0, rng.randf() * 360.0, 0), Vector3(r * 1.3, r * 0.6, r)))
		cols.append(Color("6d7466").lerp(Color("a39a80"), rng.randf()))
	Scenery.scatter(self, stone, xf, cols)
	# Batık kadırga: zincir yolunun altında, yan yatmış
	var wreck_at := start.lerp(chain, 0.62) + Vector3(-4.0, 0, 3.0)
	wreck_spot = wreck_at
	var wreck := Props.model(self, "galley", Vector3(wreck_at.x, bed_y + 0.2, wreck_at.z), 35.0, 1.3)
	if wreck:
		wreck.rotation_degrees.z = 28.0
		_batik_yelken(wreck)
	else:
		Props.box(self, Vector3(3.0, 1.2, 10.0), Vector3(wreck_at.x, bed_y + 0.4, wreck_at.z), Color("4a3422"), Vector3(0, 35, 28))
	# Amforalar: enkazın çevresine dağılmış; biri yüzme yolunun hemen altında
	var amph := Scenery.merged([
		[Scenery._cyl(0.18, 0.5, 0.12, 8), Transform3D(), Color("b86a3a")],
		[Scenery._ball(0.2), _td(Vector3(0, -0.2, 0)), Color("b86a3a")],
		[Scenery._cyl(0.06, 0.25, 0.07, 6), _td(Vector3(0, 0.36, 0)), Color("a85e32")],
	])
	xf = []
	for i in 26:
		var p := wreck_at + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
		xf.append(_td(Vector3(p.x, bed_y + 0.2, p.z), Vector3(rng.randf_range(40, 90), rng.randf() * 360.0, 0)))
	amphora_spot = start.lerp(yolu, 0.38) + Vector3(1.5, 0, 0)
	amphora_spot.y = bed_y + 1.6
	xf.append(_td(Vector3(amphora_spot.x, bed_y + 0.7, amphora_spot.z), Vector3(0, 30, 0), Vector3.ONE * 1.6))
	Scenery.scatter(self, amph, xf)
	for i in 5:
		var bp := wreck_at + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		var br := Props.model(self, "barrel", Vector3(bp.x, bed_y, bp.z), rng.randf() * 360.0)
		if br:
			br.rotation_degrees.x = 90.0
	# Balık sürüleri: bütün balıklar tek çoklu ağ (eskiden her balık ve kuyruğu ayrı mesh: ~150 çizim); sürü halkada döner
	var fish := Scenery.merged([[Scenery._ball(0.09), Transform3D(Basis.from_scale(Vector3(0.5, 0.8, 2.0)), Vector3.ZERO), Color.WHITE],
		[Scenery._boxm(Vector3(0.01, 0.12, 0.08)), Transform3D(Basis(), Vector3(0, 0, 0.22)), Color.WHITE]])
	var fx: Array = []
	var fc: Array = []
	for sidx in 9:
		var n := rng.randi_range(7, 12)
		var offs: Array = []
		for k in n:
			offs.append([fx.size(), Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.9, 0.9))])
			fx.append(Transform3D())
			fc.append(Color("e8a040") if sidx % 3 == 0 else Color("b8c8d0").lerp(Color("8aa0aa"), rng.randf()))
		var c := start.lerp(chain if sidx % 2 == 0 else shore, rng.randf_range(0.15, 0.95)) + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		c.y = water_y - rng.randf_range(1.6, 3.2)
		_fish.append({"offs": offs, "center": c, "radius": rng.randf_range(1.5, 4.0),
			"speed": rng.randf_range(0.25, 0.6) * (1.0 if sidx % 2 == 0 else -1.0), "phase": rng.randf() * TAU})
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.vertex_color_is_srgb = true
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fish_mm = Scenery.scatter(self, fish, fx, fc, fmat)
	_fish_mm.set_meta("no_walk", true)
	# Işık hüzmeleri (yalnız sualtındayken görünür): tek çoklu ağ, uca doğru solan, kıpırdayan koniler
	var mid := start.lerp(chain, 0.4).lerp(shore, 0.3)
	var shafts := Vfx.light_shafts(self, Vector3(mid.x, 0, mid.z), Vector2(70, 60), 34, water_y, 6.5, 7)
	shafts.visible = false
	_shafts.append(shafts)
	# Demirli Osmanlı kadırgaları (Haliç'in açığında)
	for gp in [Vector3(-70, 0, -48), Vector3(-92, 0, -70), Vector3(-50, 0, -88), Vector3(30, 0, -64), Vector3(52, 0, -86)]:
		_anchored_galley(end + gp, rng.randf_range(-40, 40))
	# Yüzen enkaz: iki yolun üstünde, bazısı yolun tam ortasında
	for spec in [[shore, 0.42, 1.2], [shore, 0.7, -1.4], [yolu, 0.18, -1.6], [yolu, 0.3, 1.4], [yolu, 0.5, -0.8],
			[yolu, 0.72, 1.8], [yolu, 0.86, -1.2]]:
		var goal: Vector3 = spec[0]
		var side := (goal - start).cross(Vector3.UP).normalized()
		var p: Vector3 = start.lerp(goal, spec[1]) + side * float(spec[2])
		var node := Node3D.new()
		node.position = Vector3(p.x, water_y + 0.05, p.z)
		add_child(node)
		if swim_debris.size() % 2 == 0:
			node.set_meta("kutuk", true)      # "Kütük!" sözü yalnız buna çarpınca (fıçıya çarpan da kütük diyordu)
			var lyaw := rng.randf() * 180.0
			# Açık renkli kesik uçlar ve bir dal güdüğü: sualtından bakınca kütük düz koyu bir levha gibi görünüyordu (tur 3)
			# G30d: dokulu kütüğün alnı halkalı (ayrı açık disk gerekmez)
			var ax := Basis.from_euler(Vector3(deg_to_rad(90.0), deg_to_rad(lyaw), 0.0)) * Vector3.UP
			node.position.y = water_y - 0.13      # ağaç suya gömülür, üstte sırtı kalır (yüzün üstünde duruyordu)
			if kutuk(node, 0.3, 2.6, Vector3.ZERO, Vector3(90, lyaw, 0)) == null:
				Props.cyl(node, 0.3, 2.6, Vector3.ZERO, C_LOG, Vector3(90, lyaw, 0), 10)
				for e: float in [-1.0, 1.0]:
					Props.cyl(node, 0.25, 0.03, ax * 1.3 * e, Color("d8b98a"), Vector3(90, lyaw, 0), 10)
			Props.cyl(node, 0.06, 0.35, ax * 0.4 + Vector3(0, -0.3, 0), Color("6a4c2c"), Vector3(0, 0, 25), 5)
		else:
			var bm := Props.model(node, "barrel", Vector3(0, -0.2, 0), rng.randf() * 360.0)
			if bm:
				bm.rotation_degrees.x = 80.0
			else:
				Props.cyl(node, 0.4, 0.9, Vector3.ZERO, Color("7a5232"), Vector3(90, 0, 0), 10)
		swim_debris.append(node)
		_bob_nodes.append({"node": node, "base_y": node.position.y, "phase": rng.randf() * TAU, "boy": 0.045})
	# Kayıp fes: başlangıçtan biraz sapınca bulunur
	fez_float = Node3D.new()
	var fz := start + Vector3(-8.0, 0, -9.0)
	fez_float.position = Vector3(fz.x, water_y + 0.02, fz.z)
	add_child(fez_float)
	# Gerçek fes modeli, ağzı suda, hafif yan (yan yatınca kesik koni ve püskül görünmüyor, kırmızı elma ya da şamandıra
	# sanılıyordu; sahibinin karesi 26.12)
	var fesk := Node3D.new()
	fesk.rotation_degrees = Vector3(9, 40, 13)
	fez_float.add_child(fesk)
	if MUTFAK.esya(fesk, "esya_yedek_fes", Vector3(0, -0.06, 0), Vector3(0.24, 0.2, 0.24), 20.0) == null:
		Props.cyl(fesk, 0.13, 0.2, Vector3.ZERO, Color("a3262a"), Vector3.ZERO, 20, 0.105)
		Props.cyl(fesk, 0.006, 0.16, Vector3(0.05, 0.12, 0), Color("1a1a1a"), Vector3(0, 0, 60), 6)
	# Islak keçe koyulaşır (kuru kırmızısı güneşte parlıyordu)
	var isl := StandardMaterial3D.new()
	isl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	isl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	isl.albedo_color = Color(0.05, 0.0, 0.01, 0.42)
	for m in fesk.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = isl
	_bob_nodes.append({"node": fez_float, "base_y": fez_float.position.y, "phase": 1.3, "boy": 0.035})


func _anchored_galley(pos: Vector3, yaw: float) -> void:
	var g := Node3D.new()
	g.position = Vector3(pos.x, water_y - 0.4, pos.z)
	g.rotation_degrees.y = yaw
	add_child(g)
	g.add_child(LowPoly.hull([
		{"z": -9.0, "w": 0.06, "top": 2.3, "bottom": 1.4},
		{"z": -6.0, "w": 1.3, "top": 1.9, "bottom": 0.3},
		{"z": 0.0, "w": 1.7, "top": 1.85, "bottom": 0.2},
		{"z": 5.0, "w": 1.4, "top": 2.0, "bottom": 0.4},
		{"z": 7.0, "w": 0.8, "top": 2.7, "bottom": 1.0},
	], Color("5b3a22"), Color("7e2420"), 1.78))
	Props.box(g, Vector3(2.8, 0.1, 11.0), Vector3(0, 1.8, -0.5), Color("b08a5c"))
	for i in 8:
		for side in [-1, 1]:
			Props.cyl(g, 0.04, 3.0, Vector3(side * 2.2, 1.0, -4.0 + i * 1.1), Color("c9a878"), Vector3(0, 0, side * 70), 4)
	Props.bake_static(g, g.get_children())      # tek ağ (inip kalkarken birlikte): eskiden ~21 parça, her biri çizim
	preload("res://scripts/level/gemi.gd").latin_takim(g, [], Vector3(0, 1.85, -1.5), 9.0, {"acik": false, "carmih": false, "bayrak": Color("b3262d")})      # ASCI 44
	MUTFAK.kati(g, Vector3(3.1, 2.4, 14.6), Vector3(0, 0.9, -1.0))
	_bob_nodes.append({"node": g, "base_y": g.position.y, "phase": pos.x * 0.1})


# ---------------------------------------------------------------- iş ekipleri (temas, tepki)
# Eskiden yokuştaki herkes işini havaya yapıyordu: halat çekenlerin elleri boştaydı ve halat iki kazık arasında
# çubuk gibi duruyordu, ırgat halatı hiçbir şeye bağlı değildi, öküzler koşumsuz bekliyordu, kadırgayı kimse itmiyordu,
# kadırga yoldaki kütüklerin ve askerlerin içinden geçiyordu. Burada her işin nesnesi elde ya da bağlı.

## İş alanları (s, kenardan uzaklık): eşya ve süs kümeleri bunlara düşerse kayar. pad: kümenin yarıçapı kadar pay.
func _reserved(s: float, side: int, dist: float, pad: float) -> bool:
	var rects: Array = []
	for s3: float in [6.0, 45.0, 84.0]:
		rects.append(Rect2(s3 - 2.6, 0.6, 13.0, 5.2))          # ırgat güvertesi (çap 4,8) ve kızağın yolu
	for s0: float in OX_S:
		rects.append(Rect2(s0 - 3.2, 3.0, 11.0, 3.4))          # öküzler, arkalarındaki kızak ve yürüdükleri yol
	for os: float in HALAT_S:
		rects.append(Rect2(os - 1.2, 0.0, 3.4, 5.4))           # halat ekibi ve kangalı
	if side < 0:
		rects.append(Rect2(CEKILEN_S - 1.8, 0.0, 3.6, 8.4))    # kenara çekilen kütük ve geri geri çeken işçi (çadırın, selvinin içine giriyordu)
	for s3: float in [19.0, 58.0, 97.0]:
		rects.append(Rect2(s3 - 0.6, 1.5, 1.2, 1.1))           # yağcının geri sıçradığı yer
	for s3: float in [32.0, 71.0, 110.0]:
		rects.append(Rect2(s3 - 1.1, 0.3, 2.2, 1.9))           # takoz çakan ve kütüğü (sandığın içinde duruyordu)
	if side > 0:
		rects.append(Rect2(CEP_S0 - 2.0, 0.0, CEP_S1 - CEP_S0 + 4.0, CEP_X - WIDTH / 2.0 + 1.0))      # yol ayrımının cebi
	for b: Array in [[80.0, -1]]:
		if int(b[1]) == side:
			rects.append(Rect2(float(b[0]) - 1.2, 0.4, 2.4, 2.4))   # yoldan sıçrayan askerin indiği yer
	for r: Rect2 in rects:
		if r.grow(pad).has_point(Vector2(s, dist)):
			return true
	return false


func _hide_sunk_world() -> void:
	if world == null or not is_instance_valid(world):
		return
	var end_z := end_point().z
	var n := 0
	var ters := global_transform.affine_inverse()
	for c in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := c as MultiMeshInstance3D
		if mmi.multimesh == null or not mmi.has_meta("xforms"):
			continue
		var h := mmi.multimesh.mesh.get_aabb().size.y if mmi.multimesh.mesh else 0.0
		# HIZ: yer sınaması önce (dünyadaki örneklerin çoğu burada elenir); dönüşümler ve kayıt ağ başına bir kez okunur
		var xfs: Array = mmi.get_meta("xforms")
		var gt := mmi.global_transform
		var bitki := mmi.multimesh.mesh != null and mmi.multimesh.mesh.has_meta("bitki_kit")
		for i in mmi.multimesh.instance_count:
			var xf: Transform3D = xfs[i] if i < xfs.size() else mmi.multimesh.get_instance_transform(i)
			var o := ters * (gt * xf.origin)
			if o.x > KUSAK_D or o.x < -KUSAK_B or o.z < end_z - 14.0 or o.z > KUSAK_ARKA:
				continue
			if xf.basis.get_scale().length() < 0.05:
				continue
			var yuz := surface_h(o.x, o.z)
			if o.y < yuz - 0.6 and o.y + h > minf(yuz, water_y) - 0.2:
				# Geçiş kuşağındaki ağaç kaybolmaz, kuşağın yüzeyine çıkar (aşırma yolunun üstünde değilse)
				if bitki and (absf(o.x) > KENAR or o.z > KENAR_ARKA) and yuz > water_y + 0.6 and _asirma_uzak(o.x, o.z) > 4.5:
					var yeni := Transform3D(xf.basis, gt.affine_inverse() * (global_transform * Vector3(o.x, yuz - 0.08, o.z)))
					mmi.multimesh.set_instance_transform(i, yeni)
					if i < xfs.size():
						xfs[i] = yeni
						mmi.set_meta("xforms", xfs)
					continue
				WorldWalk.hide_inst(mmi, i)
				n += 1
	if GameState.autotest and n > 0:
		print("SLIPWAY hid %d sunk world instances" % n)


## Öküz takımlarının yeri (s): halat ekiplerinden ve ırgat kızaklarının yolundan uzakta (eskiden 24, 62, 100: ilki
## 26'daki halat ekibinin kangalının üstündeydi)
const OX_S := [30.0, 62.0, 96.0]
var _grips: Array = []          # [{who, frame, pts}]: eller her karede bu noktalara iner (frame'in yerelinde)
var _rope_teams: Array = []
var _logs: Array = []
var _blockers: Array = []
var _greasers: Array = []
var _spotters: Array = []
var _sleds: Array = []
var _oxen: Array = []
var _motes: CPUParticles3D
var _teams: Array = []           # öküz takımları: {team, herder, side, s0, s, start, end}
var _pushers: Array[Soldier] = []
var _brakes: Array = []
var _snubbers: Array[Soldier] = []
var _push_ph := 0.0
var _ship_prev := INF
var _ship_v := 0.0
var _boat_oars: Array = []
var _boat_prev := Vector3.INF
var _wake_t := 0.0
var _debris_t := 0.0


## Halat: tek parça, burgulu ip (Stage.rope). Eskiden 1-4 düz silindir parçası: yerde keskin zikzak, kırık tel gibiydi.
func _rope_make(parent: Node3D, r := 0.035, col := Color("b89a6a")) -> MeshInstance3D:
	return Stage.rope(parent, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, r, col)


func _rope_set(rope: MeshInstance3D, pts: Array) -> void:
	Stage.rope_to(rope, pts)


## Sarkan halat noktaları (Stage.sag_points)
static func _sag(a: Vector3, b: Vector3, sag: float, n: int) -> Array:
	return Stage.sag_points(a, b, sag, n)


func _ground_at(s: float, x: float) -> Vector3:
	var p := s_to_world(s, x)
	return Vector3(p.x, surface_h(p.x, p.z), p.z)


## Kızağı enine kesen halat: iki yanda ikişer asker iki eliyle tutar (Soldier "haul": eller halatın üstünde), geriye
## yaslanıp "hey-ya" diye asılır; halat yolun üstünde hafif sarkık, askerlerin arkasında yerdeki kangala iner. Oyuncu
## geçip kadırga gelince bırakırlar: halat kızağa düşer, askerler geri çekilip kaçanı gösterir.
func _rope_team(o: Dictionary) -> void:
	var node: Node3D = o["node"]
	var s: float = o["s"]
	var span_root := Node3D.new()
	node.add_child(span_root)
	Stage.rope(span_root, Vector3(-(WIDTH + 0.7) / 2.0, 0.42, 0), Vector3((WIDTH + 0.7) / 2.0, 0.42, 0), 0.05, 0.045, Color("c9b48a"), 10)
	var tm := {"o": o, "span": span_root, "sides": [], "down": false, "shout": false}
	var coats := [Color("b3262d"), Color("2f5fa8"), Color("3f7a3a"), Color("c98a3a")]
	for side: int in [-1, 1]:
		var e := s_to_world(s, side * (WIDTH / 2.0 + 0.35), 0.42)
		var bg := _ground_at(s, side * (WIDTH / 2.0 + 3.0))
		var b := bg + Vector3(0, 1.2, 0)
		var p1 := e
		if Soldier.HALAT:
			# G38: halat yolun kenarından ilk askerin eline yükselir, iki askerin arasında bel üstünde gergin
			p1 = _ground_at(s, side * (WIDTH / 2.0 + 1.55)) + Vector3(0, Soldier.HALAT_Y - 0.04, 0)
			b = _ground_at(s, side * (WIDTH / 2.0 + (3.3 + Soldier.HALAT_SON if Soldier.HALAT_GOVDE else 3.3))) + Vector3(0, Soldier.HALAT_Y + 0.04, 0)
		# halat askerlerin elinde bel-göğüs hizasında (yolun üstünde 0,42 m: göz hizasından geçmez)
		var coil := _ground_at(s + 0.5, side * (WIDTH / 2.0 + (4.8 if Soldier.HALAT and Soldier.HALAT_GOVDE else 3.7)))
		Stage.rope_coil(self, coil, 0.3, 3.5, 0.03, Color("b89a6a"))
		var main := _rope_make(self, 0.045, Color("c9b48a"))
		var tail := _rope_make(self, 0.035)
		var men: Array = []
		for k in 2:
			var dist := 1.5 + k * (1.3 if Soldier.HALAT and Soldier.HALAT_GOVDE else 0.85) + (0.5 if Soldier.HALAT else 0.0)
			var zoff := (Soldier.HALAT_YAN if Soldier.HALAT else 0.14) * (1.0 if k == 0 else -1.0)
			var gp := _ground_at(s + zoff, side * (WIDTH / 2.0 + dist))
			var sol := Soldier.new(coats[(k + (side + 1)) % 4], "haul", "bork" if k == 0 else "turban")
			sol.set_meta("no_talk", true)
			sol.set_meta("no_unclip", true)
			sol.set_meta("no_turn", true)
			sol.rope = [p1, b]
			add_child(sol)
			sol.global_position = gp
			sol.face_toward(Vector3(e.x, gp.y, e.z) + Vector3(0, 0, zoff * -0.8))
			if Soldier.HALAT:
				_halata_don(sol)
			men.append({"sol": sol, "home": gp, "t": randf_range(0.0, 1.5), "don": sol.rotation.y})
		var sd := {"side": side, "e": e, "p1": p1, "b": b, "coil": coil, "main": main, "tail": tail, "men": men}
		tm["sides"].append(sd)
		_rope_lines(sd, false)
	_rope_teams.append(tm)


## Halatçı yüke (halatın ilk ucuna) bakar, gövdesi halata HALAT_DON kadar dönük
func _halata_don(sol: Soldier) -> void:
	var par := sol.get_parent_node_3d()
	var a: Vector3 = par.to_global(sol.rope[0])
	var b: Vector3 = par.to_global(sol.rope[1])
	var u := Vector3(a.x - b.x, 0, a.z - b.z).normalized()
	var ic := a - sol.global_position
	ic = Vector3(ic.x, 0, ic.z) - u * Vector3(ic.x, 0, ic.z).dot(u)
	var f := u * cos(Soldier.HALAT_DON) + ic.normalized() * sin(Soldier.HALAT_DON)
	f = par.global_basis.inverse() * f
	sol.rotation.y = atan2(f.x, f.z)


func _rope_lines(sd: Dictionary, down: bool) -> void:
	var e: Vector3 = sd["e"]
	var b: Vector3 = sd["b"]
	var coil: Vector3 = sd["coil"]
	var c_top := coil + Vector3(0, 0.12, 0)
	if down:
		var ed := e + Vector3(0, -0.36, 0)
		var bd := Vector3(b.x, b.y - 1.16, b.z)
		_rope_set(sd["main"], _sag(ed, bd, 0.02, 6))
		_rope_set(sd["tail"], [bd, bd.lerp(c_top, 0.5) + Vector3(0, 0.03, 0.2), c_top])
	else:
		var p1: Vector3 = sd["p1"]
		_rope_set(sd["main"], [e, p1, b] if p1 != e else _sag(e, b, 0.04, 6))
		_rope_set(sd["tail"], _sag(b, c_top, 0.35, 8))


func _rope_drop(tm: Dictionary) -> void:
	tm["down"] = true
	var span: Node3D = tm["span"]
	span.create_tween().tween_property(span, "position:y", -0.36, 0.35).set_ease(Tween.EASE_IN)
	for sd: Dictionary in tm["sides"]:
		_rope_lines(sd, true)
		for m: Dictionary in sd["men"]:
			var sol: Soldier = m["sol"]
			_relax(sol)
			sol.pose = "point"
			var back: Vector3 = m["home"] + Vector3(float(sd["side"]) * 0.9, 0, 0)
			back.y = surface_h(back.x, back.z)
			sol.create_tween().tween_property(sol, "global_position", back, 0.5).set_trans(Tween.TRANS_SINE)


func _rope_raise(tm: Dictionary) -> void:
	tm["down"] = false
	tm["shout"] = false
	(tm["span"] as Node3D).position.y = 0.0
	for sd: Dictionary in tm["sides"]:
		_rope_lines(sd, false)
		for m: Dictionary in sd["men"]:
			var sol: Soldier = m["sol"]
			_relax(sol)
			sol.pose = "haul"
			sol.global_position = m["home"]
			sol.face_toward(Vector3((sd["e"] as Vector3).x, sol.global_position.y, sol.global_position.z))
			if Soldier.HALAT:
				sol.rotation.y = float(m["don"])


## Pozdan poza geçerken IK'nin yazdığı kol/bacak dönüşleri sıfırlanır (öteki poz yalnız x eksenini yazıyor).
func _relax(sol: Soldier) -> void:
	var rg := sol.rig
	if rg == null:
		return
	for n: Node3D in [rg.arm_l, rg.arm_r, rg.elbow_l, rg.elbow_r, rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r]:
		if n:
			n.rotation = Vector3.ZERO
	if rg.body:
		rg.body.rotation = Vector3.ZERO
	sol.heave = 0.0


## Irgatın kızağı (yokuş aşağıda, ırgatın hizasında), koşumlu öküzler ve kızakları, kıçtaki fren halatları.
func _build_crews() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2205
	var rope_c := Color("b89a6a")
	# Irgatlar: dört asker kolları iterek makarayı döndürür, makara halatı sarar, kütük yüklü kızak yokuş yukarı
	# ırgata yanaşır. Varınca askerler kollara yaslanıp soluklanır (biri alnını siler).
	for cap: Node3D in _capstans:
		var s3: float = cap.get_meta("s3")
		var side: int = cap.get_meta("side")
		var turn := cap.get_node("Turn") as Node3D
		var sled := Node3D.new()
		sled.set_meta("no_bake", true)
		add_child(sled)
		_sled_model(sled)
		Props.bake_static(sled, sled.get_children())     # kızak tek parça çizilir (kızakla birlikte taşınır)
		var men: Array = []
		var k := 0
		for c in turn.get_children():
			if c is Soldier:
				# Dinlenirken "stand" pozuna geçer: o poz ilk karede askeri yerel konumunun yönüne çeviriyordu (kolun tersine)
				c.set_meta("no_turn", true)
				var a := k * PI / 2.0
				var d := Vector3(sin(a), 0, cos(a))
				_grips.append({"who": c, "frame": turn, "pts": [d * 1.12 + Vector3(0, 1.0, 0), d * 1.58 + Vector3(0, 1.0, 0)], "tut": {"r": 0.045, "it": true}})
				men.append(c)
				k += 1
		var sd := {"cap": cap, "turn": turn, "sled": sled, "rope": Stage.rope(self, Vector3.ZERO, Vector3(0, 0.1, 0), 0.0, 0.035, rope_c), "s3": s3, "side": side,
			"s": s3 + rng.randf_range(7.0, 9.6), "wait": rng.randf_range(0.0, 8.0), "speed": rng.randf_range(0.06, 0.09),
			"men": men, "moving": true, "rest": rng.randf_range(3.0, 8.0), "creak": null}
		_sleds.append(sd)
		_place_sled(sd)
	# Öküz takımları: iki öküz boyundurukta, boyunduruğun zinciri arkadaki kütük kızağına bağlı; kızağı yokuş yukarı ağır ağır
	# çekerek yürürler (yol kenarında, kendi şeritlerinde). Sürücü yanlarında yürür: bir eli öküzün sağrısında, öbüründe
	# üvendire. Takım düğümü her karede arazinin eğimine oturur (_tick_oxen). Eskiden koşumlu ama yerinde duruyorlardı.
	var ox_c := [Color("8a5a36"), Color("6a4a2a"), Color("b89868"), Color("4a3a2a")]
	for side: int in [-1, 1]:
		for i in 3:
			var s0: float = OX_S[i]
			if _cepte(s0, side, 3.0, 4.0):
				continue
			var team := Node3D.new()
			team.set_meta("no_bake", true)
			add_child(team)
			for sx: float in [-0.75, 0.75]:
				# Öküz (tur 3): omzu yüksek, sağrısı alçalan gövde, hörgüç, boyun ve sarkık gerdan, lir biçimli boynuzlar,
				# kulaklar; bacaklar adım atar, kuyruk sallanır (eskiden silindir gövde, kutu kafa)
				var ox := _ox_model(team, ox_c[(i * 2 + int(sx > 0.0) + side + 1) % ox_c.size()], rng)
				(ox["root"] as Node3D).position = Vector3(sx, 0, 0)
				(ox["root"] as Node3D).rotation.y = PI
				ox["t"] = rng.randf_range(4.0, 14.0)
				ox["ph"] = rng.randf() * TAU + (PI * 0.5 if sx > 0.0 else 0.0)
				_oxen.append(ox)
			var still: Array = []
			# G30: modelli öküzde boyunduruk modeli boyun üstünde (öküzler 180° dönük: boyun −z'de)
			var yhm = (_oxen[-1] as Dictionary).get("hm")
			var zy := 1.55
			var zz := -0.95
			if yhm != null:
				var bn: Vector3 = (yhm as HayvanModel).boyunduruk_noktasi()
				if HayvanModel.boyunduruk(team, 1.5, Vector3(0, bn.y, -bn.z)) != null:
					zy = bn.y - 0.12
					zz = -bn.z
				else:
					yhm = null
			if yhm == null:
				# G30b (KARARLARIM 1): yedekte kutu kiriş ve çubuk dikmeler yerine canli_kit'in boru boyunduruğu
				still.append(HayvanModel.boyunduruk_yedek(team, 1.5, 1.62, -0.92))
			var sl := Node3D.new()
			team.add_child(sl)
			_sled_model(sl)
			still.append(sl)
			sl.position = Vector3(0, 0, 3.7)
			# Zincir: boyunduruğun ortasından iki öküzün arasından kızağın kancasına (koyu, hafif sarkık)
			# G30b: model boyunduruğun kirişinin altındaki halkadan (meta)
			var zn: Vector3 = team.get_meta("zincir_nokta", Vector3(0, zy, zz))
			# G30d (DÜZELTME 14): kenevir ip (koyu burgulu düz çubuk "damalı" görünüyordu), açıklığın %13'ü sarkık; üst ucu her
			# karede boyunduruğun halkasında (boyunduruk kökü boynu izler: yürürken kopuk görünmesin; _tick_oxen)
			var ib := sl.position + Vector3(0, 0.3, -1.32)
			var ip := Stage.rope(team, zn, ib, zn.distance_to(ib) * KIZAK_IP_SARK, 0.028, Color("b89a6a"), 8)
			Props.bake_static(team, still)      # boyunduruk, kızak ve kütükleri tek parça (öküzler canlı kalır)
			var herder := Soldier.new(Color("7a5232"), "stand", "turban")
			herder.set_meta("no_talk", true)
			herder.set_meta("no_turn", true)
			add_child(herder)
			load("res://scripts/npc/uvendire.gd").kur(herder)
			_grips.append({"who": herder, "frame": team, "pts": [Vector3(1.28, 1.12, -0.5)], "tut": {"r": 0.35, "normal": Vector3(-1.0, -0.4, 0.0), "kay": Vector3(-0.33, -0.13, 0.0)}})
			var tdict := {"team": team, "herder": herder, "side": side, "s0": s0, "s": s0 + 3.0, "start": s0 + 3.0, "end": s0 - 3.0, "moving": false,
				"ip": ip, "ip_b": ib}
			_teams.append(tdict)
			_oxen[-1]["team"] = tdict
			_oxen[-2]["team"] = tdict
			_place_team(tdict)
	# Fren halatları: kıçtaki babalara volta edilmiş kalın iki halat kızağın başındaki kazıklara iner, kazığa iki buçuk tur
	# sarılır; kazığın ardında birer asker halatın ucunu iki eliyle tutup geriye yaslanır, ucun fazlası yerde kangal.
	# Kadırga kalkınca halat kazıktan çözülür: kıçtaki babadan sarkıp kızakta kısa bir uç olarak sürüklenir (eskiden
	# kadırga indikçe yokuş boyunca 100 m'yi aşan, neye bağlı olduğu anlaşılmayan iki krem çizgi uzuyordu).
	for sx: float in [-1.0, 1.0]:
		var bol := Vector3(sx * 1.5, 0.0, 25.0 + UST)
		var stake := Node3D.new()
		track.add_child(stake)
		Props.cyl(stake, 0.17, 1.2, bol + Vector3(0, 0.5, 0), Color("4a3422"), Vector3.ZERO, 8)
		Props.cyl(stake, 0.21, 0.1, bol + Vector3(0, 1.12, 0), Color("3a2a1a"), Vector3.ZERO, 8)
		Props.bake_static(stake, stake.get_children())
		var wrap := Stage.rope_wrap(track, bol, 0.2, 0.62, 0.86, 2.5, 0.036, rope_c, -PI * 0.5)
		var a := bol + Vector3(0, 0.62, 0.2)
		var b := Vector3(sx * 1.5, 0.95, 28.6 + UST)
		var p1 := a
		if Soldier.HALAT:
			p1 = Vector3(sx * 1.5, Soldier.HALAT_Y - 0.04, 26.4 + UST)
			b = Vector3(sx * 1.5, Soldier.HALAT_Y + 0.04, 27.1 + UST + Soldier.HALAT_SON)
		var sn := Soldier.new(Color("b3262d") if sx < 0.0 else Color("2f5fa8"), "haul", "bork")
		sn.set_meta("no_talk", true)
		sn.rope = [p1, b]
		track.add_child(sn)
		sn.position = Vector3(sx * 1.85, 0.0, 26.8 + UST)
		sn.rotation.y = PI + sx * 0.12
		if Soldier.HALAT:
			sn.position = Vector3(sx * (1.5 + Soldier.HALAT_YAN), 0.0, 27.1 + UST)
			_halata_don(sn)
		_snubbers.append(sn)
		var coil := Vector3(sx * 1.6, 0.0, 29.4 + UST)
		var coil_mi := Stage.rope_coil(track, coil, 0.32, 3.5, 0.036, rope_c)
		var held := Stage.rope(track, a, b, 0.03, 0.036, rope_c, 6)
		if p1 != a:
			_rope_set(held, [a, p1, b])
		var tail := Stage.rope(track, b, coil + Vector3(0, 0.14, 0), 0.3, 0.036, rope_c, 8)
		var line := Stage.rope(track, a, a + Vector3(0, 0, -1), 0.0, 0.042, rope_c)
		# Bırakılmış hâli: kıçtaki babadan kıç aynasının üstünden sarkıp kızakta sürüklenen kısa uç (kadırgayla taşınır)
		var bitt := _sk(Vector3(sx * 0.62, 3.0, 7.25))
		# Bırakılmış uç kızağa yatar, kıvrılır, ucu saçaklı (tur 3: eskiden yerde kısa, sert kenarlı bir boru gibiydi)
		var loose_pts: Array = [bitt, _sk(Vector3(sx * 0.66, 2.95, 7.85)), Vector3(sx * 0.8, 1.6, 8.3), Vector3(sx * 0.9, 0.35, 8.75),
			Vector3(sx * 1.02, 0.05, 9.3), Vector3(sx * 1.3, 0.04, 9.95), Vector3(sx * 1.38, 0.04, 10.6), Vector3(sx * 1.12, 0.04, 11.2),
			Vector3(sx * 0.86, 0.04, 11.75), Vector3(sx * 0.94, 0.04, 12.3)]
		if ITME_KIRIS and GModel.acik():
			# G38: itme kirişiyle kıç aynasının arasından iner, iki itenin arasından geriye sürüklenir (gövdelerinden geçiyordu)
			loose_pts = [bitt, _sk(Vector3(sx * 0.62, 2.96, 7.8)), Vector3(sx * 0.95, 1.6, 7.93), Vector3(sx * 0.8, 0.45, 8.0), Vector3(sx * 0.52, 0.06, 8.35),
				Vector3(sx * 0.38, 0.04, 9.1), Vector3(sx * 0.37, 0.04, 10.0), Vector3(sx * 0.6, 0.04, 10.8), Vector3(sx * 0.98, 0.04, 11.5), Vector3(sx * 0.86, 0.04, 12.2)]
		var loose := Stage.rope(ship, bitt, bitt, 0.0, 0.038, rope_c)
		Stage.rope_to(loose, loose_pts)
		loose.visible = false
		var fr1 := _fray(ship, loose_pts[-1], (loose_pts[-1] as Vector3) - (loose_pts[-2] as Vector3), rope_c)
		fr1.visible = false
		# Kazıktan kayan halatın kalan ucu: kazığın dibinden kangala yere yatar, ucu saçaklı
		var tail_on: Array = Stage.sag_points(b, coil + Vector3(0, 0.14, 0), 0.3, 8)
		var t0 := bol + Vector3(sx * 0.12, 0.04, 0.32)
		var tail_off: Array = [t0, bol + Vector3(sx * 0.35, 0.04, 0.9), bol + Vector3(sx * 0.15, 0.04, 1.6), coil + Vector3(0, 0.05, -0.36), coil + Vector3(0, 0.12, -0.1)]
		var fr2 := _fray(track, t0, t0 - (tail_off[1] as Vector3), rope_c)
		fr2.visible = false
		_brakes.append({"x": sx, "bol": bol, "bitt": bitt, "line": line, "wrap": wrap, "held": held, "tail": tail, "coil": coil_mi,
			"loose": loose, "sn": sn, "on": true, "frays": [fr1, fr2], "tail_on": tail_on, "tail_off": tail_off})


## Halatın saçaklı ucu: tip noktasında, dir yönünde açılan birkaç ince lif (parent'ın yerelinde; tek ağ).
func _fray(parent: Node3D, tip: Vector3, dir: Vector3, col: Color) -> Node3D:
	var g := Node3D.new()
	parent.add_child(g)
	var d := Vector3(dir.x, 0.0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.001 else Vector3.FORWARD
	var sd := Vector3.UP.cross(d).normalized()
	for k in 6:
		var a := (k - 2.5) * 0.28
		var e := tip + (d * cos(a) + sd * sin(a)) * (0.12 + (k % 2) * 0.04) + Vector3(0, 0.005 * k, 0)
		_rod(g, tip, e, 0.008, col.lightened(0.1 if k % 2 == 0 else -0.1), 4)
	Props.bake_static(g, g.get_children())
	return g


## Öküz modeli (+Z ileri): döndürür {root, legs[4], head, tail}. CANLI (kalite notu 32): canli_kit öküzü (kesit
## halkalı gövde: omuz yüksek, sağrı alçalan, karın sarkık; geniş alınlı baş, lir boynuz, gerdan, diz/bilek eklemli
## bacaklar, püsküllü kuyruk); kutu parça yok. Gövde gölge atar, küçük parçalar atmaz (eskisi gibi).
func _ox_model(parent: Node3D, coat: Color, rng: RandomNumberGenerator) -> Dictionary:
	# G30: gerçek öküz modeli (HayvanModel; yürüme animasyonu takımın hızıyla ayak kaymasız, böğürmede baş kalkar)
	if HayvanModel.var_mi("okuz"):
		var kok := Node3D.new()
		kok.name = "Okuz"
		parent.add_child(kok)
		var hm := HayvanModel.yeni("okuz", 1.5, {"renk": coat})
		kok.add_child(hm)
		var az := hm.ayak_z()
		var ahm = preload("res://scripts/npc/ayak_hayvan.gd").kur(kok, [hm], az.x, az.y)
		return {"root": kok, "hm": hm, "legs": [], "head": null, "tail": null, "bellow": 0.0, "w": rng.randf() * TAU, "ah": ahm}
	var kit: Dictionary = preload("res://scripts/world/ist/canli_kit.gd").dugum("okuz", {"renk": coat, "H": 1.5, "lod": 0, "birlestir": ["kulak"]})
	var root: Node3D = kit["root"]
	parent.add_child(root)
	var p: Dictionary = kit["p"]
	var legs: Array = []
	for i in 4:
		legs.append(p["b%d" % i])
	for m in root.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if m.get_parent() == p["govde"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# G17: takım düğümü yokuşa tek düzlem olarak oturur; iki öküzün toynakları ondan 0,12 m'ye dek gömülüyordu (yamacın
	# kavsi, yan eğim). Her öküz kendi toynaklarının altındaki zemine oturur (AyakHayvan: Goat, Ox ile aynı modül).
	var ah = preload("res://scripts/npc/ayak_hayvan.gd").kur(root, root.get_children(), (root.to_local(legs[0].global_position).z + root.to_local(legs[1].global_position).z) * 0.5,
		(root.to_local(legs[2].global_position).z + root.to_local(legs[3].global_position).z) * 0.5)
	return {"root": root, "legs": legs, "head": p["boyun"], "tail": p["kuyruk"], "bellow": 0.0, "w": rng.randf() * TAU, "ah": ah}


## Öküzün canlanması: takım yürürken çapraz adım (sol ön + sağ arka birlikte), baş adımla iner kalkar; dururken
## geviş getirir; kuyruk hep sallanır, arada sinek kovar gibi savrulur; ara sıra böğürür (baş kalkar).
func _tick_ox(o: Dictionary, delta: float) -> void:
	if o.get("ah") != null:
		o["ah"].guncelle(delta)
	var tm: Dictionary = o.get("team", {})
	var moving: bool = tm.get("moving", false)
	if o.has("hm"):
		var hm: HayvanModel = o["hm"]
		hm.hiz = 0.7 if moving else 0.0          # takımın yokuştaki hızı (_tick_oxen: 0,7 m/sn)
		o["t"] = float(o["t"]) - delta
		if float(o["t"]) <= 0.0:
			o["t"] = randf_range(8.0, 18.0)
			o["bellow"] = 1.2
		o["bellow"] = maxf(0.0, float(o["bellow"]) - delta)
		hm.bas_kalk = sin(clampf(float(o["bellow"]) / 1.2, 0.0, 1.0) * PI) if float(o["bellow"]) > 0.0 else 0.0
		return
	o["w"] = float(o["w"]) + delta
	var w: float = o["w"]
	var legs: Array = o["legs"]
	if moving:
		o["ph"] = float(o["ph"]) + delta * 3.4
	var ph: float = o["ph"]
	for i in 4:
		var leg: Node3D = legs[i]
		var a := sin(ph + (0.0 if i in [0, 3] else PI)) * 0.32 if moving else 0.0
		leg.rotation.x = lerpf(leg.rotation.x, a, clampf(delta * 10.0, 0.0, 1.0))
	o["t"] = float(o["t"]) - delta
	if float(o["t"]) <= 0.0:
		o["t"] = randf_range(8.0, 18.0)
		o["bellow"] = 1.2
	o["bellow"] = maxf(0.0, float(o["bellow"]) - delta)
	var hx := 0.1 * sin(ph * 2.0) if moving else 0.03 * sin(w * 2.2)
	if float(o["bellow"]) > 0.0:
		hx = -0.55 * sin(clampf(float(o["bellow"]) / 1.2, 0.0, 1.0) * PI)
	var head: Node3D = o["head"]
	head.rotation.x = lerpf(head.rotation.x, hx + 0.12, clampf(delta * 6.0, 0.0, 1.0))
	head.rotation.y = 0.12 * sin(w * 0.37)
	var tail: Node3D = o["tail"]
	tail.rotation.z = 0.28 * sin(w * 1.9) + 0.35 * maxf(0.0, sin(w * 0.6)) * sin(w * 9.0)
	tail.rotation.x = 0.15 + 0.1 * sin(w * 1.3)


## Öküz takımını yokuşta s'e (ön), kendi şeridine (kenardan 4,5 m) koyar; takım arazinin eğimine oturur, sürücü sol yanda.
func _place_team(t: Dictionary) -> void:
	var team: Node3D = t["team"]
	var side: int = t["side"]
	var c := _side_xz(float(t["s"]), side, 4.5)
	var p0 := Vector3(c.x, surface_h(c.x, c.y), c.y)
	# Takımın yerel ekseni: +z yokuş aşağı (kızak arkada), +x dünyada -x (yaw 180)
	var pb := Vector3(c.x, surface_h(c.x, c.y - 3.7), c.y - 3.7)
	var ps := Vector3(c.x - 1.0, surface_h(c.x - 1.0, c.y), c.y)
	var zl := (pb - p0).normalized()
	var xl := (ps - p0)
	xl = (xl - zl * xl.dot(zl)).normalized()
	var yl := zl.cross(xl).normalized()
	team.global_transform = Transform3D(Basis(xl, yl, zl), p0 + Vector3(0, -0.04, 0))
	var herder: Soldier = t["herder"]
	var hp := team.to_global(Vector3(1.8, 0, -0.2))
	herder.global_position = Vector3(hp.x, surface_h(hp.x, hp.z), hp.z)
	herder.global_rotation = Vector3(0, 0.0, 0)      # yokuş yukarı (+z dünyada)


## Kütük kızağı (-Z önü): iki kızak ayağı, çapraz kalaslar, üç kütük, önde halat kancası.
func _sled_model(sl: Node3D) -> void:
	kizak_kur(sl)


## Kütük kızağı (-Z önü; bölüm 2 ve 28o aynı kızak): iki kızak ayağı (önü kalkık), üç çapraz kalas, üç kütük, kütüklerin
## üstünden dolanan iki bağ ipi, önde halat halkası. G30d: ayak/kalas/kütük tek ahşap dilinde tek ağ (kalas_xf, kutuk);
## eski açık renkli düz çıtalar bağ ipiydi: kütüklerin üstünden dolanan kenevir ip. GMODEL=0: eski ilkel kızak aynen.
static func kizak_kur(sl: Node3D, kutuk_L := 2.2) -> void:
	var wood := Color("6b4a2e")
	if not GModel.acik():
		for sx: float in [-0.45, 0.45]:
			Props.box(sl, Vector3(0.12, 0.16, 2.5), Vector3(sx, 0.08, 0.05), wood.darkened(0.2))
			Props.box(sl, Vector3(0.12, 0.14, 0.45), Vector3(sx, 0.2, -1.3), wood.darkened(0.2), Vector3(35, 0, 0))
		for z: float in [-0.85, 0.0, 0.85]:
			Props.box(sl, Vector3(1.15, 0.08, 0.16), Vector3(0, 0.2, z), wood)
		for p: Vector3 in [Vector3(-0.22, 0.42, 0), Vector3(0.22, 0.42, 0), Vector3(0, 0.72, 0)]:
			Props.cyl(sl, 0.18, kutuk_L, p, C_LOG, Vector3(90, 0, 0), 8)
		for z: float in [-0.6, 0.6]:
			Props.box(sl, Vector3(0.7, 0.04, 0.05), Vector3(0, 0.92, z), Color("b89a6a"))
		Props.ring(sl, 0.06, 0.1, Vector3(0, 0.3, -1.32), Color("4a4d52"), Vector3(90, 0, 0))
		return
	kutuk_ertele = true      # HIZ: on parçanın ağı her parçada baştan kuruluyordu (55 parça işi); bir kez, sonda
	for sx: float in [-0.45, 0.45]:
		kalas_xf(sl, Vector3(0.12, 0.16, 2.5), Transform3D(Basis.IDENTITY, Vector3(sx, 0.08, 0.05)), wood.darkened(0.2))
		kalas_xf(sl, Vector3(0.12, 0.14, 0.45), Transform3D(Basis.from_euler(Vector3(deg_to_rad(35.0), 0, 0)), Vector3(sx, 0.2, -1.3)), wood.darkened(0.2))
	for z: float in [-0.85, 0.0, 0.85]:
		kalas_xf(sl, Vector3(1.15, 0.08, 0.16), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, z)), wood)
	for p: Vector3 in [Vector3(-0.22, 0.42, 0), Vector3(0.22, 0.42, 0), Vector3(0, 0.72, 0)]:
		kutuk(sl, 0.18, kutuk_L, p, Vector3(90, 0, 0))
	kutuk_bitir(sl)
	# bağ ipi: alttaki kalasın ucundan kütüklerin üstünden öbür uca (kütüklerin yüzeyini izler)
	for z: float in [-0.6, 0.6]:
		var pts: Array = [Vector3(-0.5, 0.24, z), Vector3(-0.43, 0.42, z), Vector3(-0.34, 0.62, z), Vector3(-0.17, 0.86, z), Vector3(0, 0.92, z),
			Vector3(0.17, 0.86, z), Vector3(0.34, 0.62, z), Vector3(0.43, 0.42, z), Vector3(0.5, 0.24, z)]
		var ip := Stage.rope(sl, pts[0], pts[-1], 0.0, 0.018, Color("b89a6a"), 8)
		Stage.rope_to(ip, pts)
	Props.ring(sl, 0.06, 0.1, Vector3(0, 0.3, -1.32), Color("4a4d52"), Vector3(90, 0, 0))


static var _kutuk_mat: StandardMaterial3D = null
static var _kutuk_doku: ImageTexture = null
const KUTUK_SEG := 12
## Ahşap tonu (yıpranmış koyu ahşap; boyunduruk ve kağnı ailesi: 28o güneşinde ΔE ≤ 15)
const KUTUK_TON := 0.82
## Kütük dokusunun bölgeleri (u): kabuk (yan yüz, boyuna lif) 0..1/3, alın (yıllık halka) 1/3..2/3, rendelenmiş tahta
## (kızak tabanı, kalas) 2/3..1
const KD_KABUK := 0.0
const KD_ALIN := 1.0 / 3.0
const KD_TAHTA := 2.0 / 3.0


## G30d (madde 5; DÜZELTME 12-13): kütük, kızak tabanı ve kalas TEK ahşap dili: gerçek UV'li ağ (yan yüz: u çevre, v boy;
## alın: kutupsal) ve bir kez üretilen tek paylaşılan doku (boyuna lifli kabuk, eşmerkezli yıllık halkalı alın, boyuna
## damarlı rendelenmiş tahta). G30c'de kağnı atlası (döşenebilir değil) nesne uzayında üç düzlemli eşleniyor ve
## Props.bake_static UV'yi atıyordu: yan yüzde enine "kaplan" şeridi, alında benek, kızak yolunda düz turuncu kütük.
## Bir ebeveynin bütün kütük/kalas parçaları TEK ağda (düğüm "Kutukler", no_bake: birleştirmeye girmez; çizim sayısı
## artmaz). GModel kapalıysa (GMODEL=0) null: çağıran ilkel silindiri kurar (yedek yol aynı).
static func kutuk(parent: Node3D, r: float, L: float, pos: Vector3, rot_deg := Vector3.ZERO, renk := C_LOG) -> MeshInstance3D:
	return kutuk_xf(parent, r, L, Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos), renk)


## Silindir ekseni xf'nin y ekseni (Props.cyl gibi), xf ebeveynin yerelinde
static func kutuk_xf(parent: Node3D, r: float, L: float, xf: Transform3D, renk := C_LOG) -> MeshInstance3D:
	if not GModel.acik():
		return null
	var acc := _kutuk_acc(parent)
	var tint := Color(renk.r / C_LOG.r, renk.g / C_LOG.g, renk.b / C_LOG.b) * KUTUK_TON
	var nb := xf.basis.inverse().transposed()
	var ek: Array = acc.get_meta("ek")
	var r1 := r * 0.94
	var tur := 2.0 * PI * r
	# Gövde düz boru değil: ara halkalarda budak, çöküntü ve hafif eğrilik (oylama 2: "gri boru gibi"); iki alın eski yerinde
	# Kalın kütük daha çok köşeli (yakından alnı onikigen görünüyordu) ve kabuğu çevrede 2-3 kez döner: yarıklar her kütükte aynı irilikte
	var seg := KUTUK_SEG if r < 0.28 else KUTUK_SEG * 2
	var tek := clampi(roundi(r / 0.17), 1, 3)
	var hal: Array = []
	var ara := clampi(roundi(L / 0.4), 2, 7)
	var tz := xf.origin.x * 3.1 + xf.origin.y * 5.3 + xf.origin.z * 1.7 + L
	for j in ara + 1:
		var t := float(j) / ara
		var y := -L * 0.5 + L * t
		var ic := sin(PI * t)
		var ox := r * 0.13 * ic * sin(tz)
		var oz := r * 0.13 * ic * cos(tz * 1.3)
		var halka: Array = []
		for k in seg + 1:
			var a := TAU * k / seg
			var rr := lerpf(r, r1, t) * (1.0 + minf(ic * 3.0, 1.0) * (0.045 * sin(j * 2.4 + tz) + 0.04 * sin(a * 3.0 + j * 1.9 + tz) + 0.025 * sin(a * 5.0 - j * 2.7)))
			var nn := Vector3(cos(a), (r - r1) / L, sin(a)).normalized()
			halka.append([Vector3(cos(a) * rr + ox, y, sin(a) * rr + oz), nn, (y + L * 0.5) / tur * tek])
		hal.append(halka)
	for j in ara:
		for k in seg:
			# çevre payı (u): kabuk bölgesi tek kez döşenir, her dönüşte başa sarar
			var pay := seg / tek
			var u0 := KD_KABUK + 0.01 + (1.0 / 3.0 - 0.02) * (k % pay) / pay
			var u1 := u0 + (1.0 / 3.0 - 0.02) / pay
			var a0: Array = hal[j][k]
			var a1: Array = hal[j][k + 1]
			var b0: Array = hal[j + 1][k]
			var b1: Array = hal[j + 1][k + 1]
			for q: Array in [[a0, u0], [b0, u0], [a1, u1], [a1, u1], [b0, u0], [b1, u1]]:
				ek.append([xf * (q[0][0] as Vector3), (nb * (q[0][1] as Vector3)).normalized(), Vector2(q[1], q[0][2]), tint])
	# alınlar (kutupsal: halka bölgesinin ortası merkez)
	for j in 2:
		var y := -L * 0.5 + L * j
		var rr := r if j == 0 else r1
		var nn := Vector3(0, -1 if j == 0 else 1, 0)
		var mrk := [xf * Vector3(0, y, 0), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0, 0.5), tint]
		for k in seg:
			var aa := TAU * k / seg
			var ab := TAU * (k + 1) / seg
			var pa := [xf * Vector3(cos(aa) * rr, y, sin(aa) * rr), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0 + cos(aa) * 0.155, 0.5 + sin(aa) * 0.465), tint]
			var pb := [xf * Vector3(cos(ab) * rr, y, sin(ab) * rr), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0 + cos(ab) * 0.155, 0.5 + sin(ab) * 0.465), tint]
			if j == 0:
				ek.append_array([mrk, pa, pb])
			else:
				ek.append_array([mrk, pb, pa])
	_kutuk_yenile(acc)
	return acc


## Rendelenmiş kalas (kızak tabanı, ayak, çapraz kalas): pahlı dikdörtgen kesit (8 köşe), boyuna damarlı tahta bölgesi.
## Boyutlar Props.box gibi (x, y, z; uzun eksen hangisiyse damar onun boyunca), xf ebeveynin yerelinde
static func kalas_xf(parent: Node3D, boyut: Vector3, xf: Transform3D, renk := C_LOG) -> MeshInstance3D:
	if not GModel.acik():
		return null
	var acc := _kutuk_acc(parent)
	var tint := Color(renk.r / C_LOG.r, renk.g / C_LOG.g, renk.b / C_LOG.b) * KUTUK_TON
	# uzun eksen: kesit öbür ikisi
	var eks := 0
	for i in 3:
		if boyut[i] > boyut[eks]:
			eks = i
	var e1 := (eks + 1) % 3
	var e2 := (eks + 2) % 3
	var L := boyut[eks]
	var w := boyut[e1] * 0.5
	var h := boyut[e2] * 0.5
	var pah := minf(w, h) * 0.3
	var kes: Array = [Vector2(w - pah, h), Vector2(-w + pah, h), Vector2(-w, h - pah), Vector2(-w, -h + pah), Vector2(-w + pah, -h), Vector2(w - pah, -h),
		Vector2(w, -h + pah), Vector2(w, h - pah)]
	var cevre := 0.0
	for i in kes.size():
		cevre += (kes[i] as Vector2).distance_to(kes[(i + 1) % kes.size()])
	var nb := xf.basis.inverse().transposed()
	var ek: Array = acc.get_meta("ek")
	var u := 0.0
	var v3 := func(a: float, b: float, c: float) -> Vector3:
		var o := Vector3.ZERO
		o[eks] = a
		o[e1] = b
		o[e2] = c
		return o
	for i in kes.size():
		var p: Vector2 = kes[i]
		var q: Vector2 = kes[(i + 1) % kes.size()]
		var d := q - p
		var n2 := Vector2(d.y, -d.x).normalized()
		var nn: Vector3 = v3.call(0.0, n2.x, n2.y)
		var u0 := KD_TAHTA + 0.01 + fmod(u / maxf(cevre, 0.01), 1.0) * (1.0 / 3.0 - 0.02)
		u += p.distance_to(q)
		var u1 := KD_TAHTA + 0.01 + minf(u / maxf(cevre, 0.01), 1.0) * (1.0 / 3.0 - 0.02)
		var A: Array = [xf * (v3.call(-L * 0.5, p.x, p.y) as Vector3), (nb * nn).normalized(), Vector2(u0, 0.0), tint]
		var B: Array = [xf * (v3.call(L * 0.5, p.x, p.y) as Vector3), (nb * nn).normalized(), Vector2(u0, L / 0.6), tint]
		var C: Array = [xf * (v3.call(-L * 0.5, q.x, q.y) as Vector3), (nb * nn).normalized(), Vector2(u1, 0.0), tint]
		var D: Array = [xf * (v3.call(L * 0.5, q.x, q.y) as Vector3), (nb * nn).normalized(), Vector2(u1, L / 0.6), tint]
		ek.append_array(_sarim([A, B, C], (nb * nn).normalized()))
		ek.append_array(_sarim([C, B, D], (nb * nn).normalized()))
	# uçlar (alın: halka bölgesinin kenarı, kesik uç)
	for j in 2:
		var x := -L * 0.5 + L * j
		var nn: Vector3 = v3.call(-1.0 if j == 0 else 1.0, 0.0, 0.0)
		var mrk := [xf * (v3.call(x, 0.0, 0.0) as Vector3), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0, 0.5), tint]
		for i in kes.size():
			var p: Vector2 = kes[i]
			var q: Vector2 = kes[(i + 1) % kes.size()]
			var pa := [xf * (v3.call(x, p.x, p.y) as Vector3), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0 + p.x * 0.5, 0.5 + p.y * 1.5), tint]
			var pb := [xf * (v3.call(x, q.x, q.y) as Vector3), (nb * nn).normalized(), Vector2(KD_ALIN + 1.0 / 6.0 + q.x * 0.5, 0.5 + q.y * 1.5), tint]
			ek.append_array(_sarim([mrk, pa, pb], (nb * nn).normalized()))
	_kutuk_yenile(acc)
	return acc


## Üçgenin sarımı Godot önyüzüne (saat yönü: (b−a)×(c−a) dış normalin tersi)
static func _sarim(t: Array, dis: Vector3) -> Array:
	var fn := ((t[1][0] as Vector3) - (t[0][0] as Vector3)).cross((t[2][0] as Vector3) - (t[0][0] as Vector3))
	return t if fn.dot(dis) <= 0.0 else [t[0], t[2], t[1]]


static func _kutuk_acc(parent: Node3D) -> MeshInstance3D:
	var acc := parent.get_node_or_null("Kutukler") as MeshInstance3D
	if acc == null:
		acc = MeshInstance3D.new()
		acc.name = "Kutukler"
		acc.set_meta("no_bake", true)
		acc.set_meta("gmodel_kat", "ahsap")
		acc.set_meta("no_walk", true)
		acc.set_meta("birlik_yok", true)
		acc.set_meta("ek", [])
		acc.material_override = _kutuk_malzeme()
		parent.add_child(acc)
	return acc


## Çok parçalı bir şey kurulurken (Ladder.agac: ~30 kütük) ağ her parçada değil, sonda bir kez üretilir
static var kutuk_ertele := false


## kutuk_ertele ile kurulan parçaların ağını bir kez üretir
static func kutuk_bitir(parent: Node3D) -> void:
	kutuk_ertele = false
	if GModel.acik():
		_kutuk_yenile(_kutuk_acc(parent))


static func _kutuk_yenile(acc: MeshInstance3D) -> void:
	if kutuk_ertele:
		return
	var ek: Array = acc.get_meta("ek")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sira: Array = []
	# kütük üçgenleri ekleme sırasıyla (her üçlü bir üçgen); yan yüz dörtgenleri [a0, b0, a1, a1, b0, b1] sırasıyla geldi:
	# sarım dış normale göre düzeltilir
	for t in range(0, ek.size() - 2, 3):
		sira.append_array(_sarim([ek[t], ek[t + 1], ek[t + 2]], ((ek[t][1] as Vector3) + (ek[t + 1][1] as Vector3) + (ek[t + 2][1] as Vector3)).normalized()))
	for q: Array in sira:
		st.set_normal(q[1])
		st.set_uv(q[2])
		st.set_color(q[3])
		st.add_vertex(q[0])
	acc.mesh = st.commit()


static func _kutuk_malzeme() -> StandardMaterial3D:
	if _kutuk_mat == null:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _kutuk_doku_uret()
		mat.vertex_color_use_as_albedo = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
		mat.roughness = 0.9
		mat.rim_enabled = true
		mat.rim = 0.2
		mat.rim_tint = 0.6
		if Props.outlines:
			mat.next_pass = Props._outline_mat()
		_kutuk_mat = mat
	return _kutuk_mat


## Tek paylaşılan ahşap dokusu (768 × 256, bir kez): [kabuk | alın | tahta]. Kabuk: dalgalı yarıklar ve pullar (v'de
## dönemli: boyda tekrar eder), koyu gri-kahve; alın: açık sarımsı kahve, eşmerkezli yıllık halkalar, ortada öz, kenarda
## kabuk halkası; tahta: açık kahve, boyuna ince damar. Renkler C_LOG ailesi (köşe rengi tonu çarpar).
static func _kutuk_doku_uret() -> ImageTexture:
	if _kutuk_doku == null:
		_kutuk_doku = ImageTexture.create_from_image(OndenDoku.al("kutuk", _kutuk_resmi, ["res://scripts/level/slipway.gd"]))
	return _kutuk_doku


const OndenDoku := preload("res://scripts/level/onden_doku.gd")

static func onden() -> void:
	if _kutuk_doku == null:
		OndenDoku.iste("kutuk", _kutuk_resmi, ["res://scripts/level/slipway.gd"])


static func _kutuk_resmi() -> Image:
	var W := 256
	var im := Image.create(W * 3, W, false, Image.FORMAT_RGBA8)
	var h1 := func(i: int) -> float: return fposmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)
	# kabuk: sütun başına sırt profili (yumuşatılmış rastgele), satırda dönemli dalga
	var sirt := PackedFloat32Array()
	sirt.resize(W)
	for x in W:
		var s := 0.0
		for k in range(-3, 4):
			s += float(h1.call((x + k + W) % W * 7 + 3)) * (1.0 - absf(k) / 4.0)
		sirt[x] = s / 4.0
	var kabuk := Color("564434")
	var kabuk_k := Color("3a2c20")
	# Kabuk yarık yarık: dalgalanan, yer yer açılıp kapanan boyuna yarıklar, ışık alan kenarları ve kısa enine çatlaklar
	# (düz ince çizgiliydi: suda ve yığında yakından bakılan kütük düz kahverengi boru gibiydi). İki yönde de dönemli
	var yarik := PackedFloat32Array()
	yarik.resize(W * W)
	var kenar := PackedFloat32Array()
	kenar.resize(W * W)
	for i in 19:
		var bx: float = (i + 0.5 + (float(h1.call(i * 5 + 1)) - 0.5) * 0.7) * W / 19.0
		var f1: float = float(h1.call(i * 3)) * TAU
		var f2: float = float(h1.call(i * 7)) * TAU
		var f3: float = float(h1.call(i * 11)) * TAU
		for y in W:
			var t := TAU * y / W
			var ox := bx + 2.6 * sin(t * (1 + i % 2) + f1) + 1.5 * sin(t * (3 + i % 4) + f2) + 0.9 * sin(t * (9 + i % 5) + i * 1.7)
			var g := maxf(0.15, (0.7 + 2.0 * maxf(0.0, 0.35 + 0.65 * sin(t * (2 + i % 3) + f3))) * (0.55 + 0.45 * sin(t * (5 + i % 3) + f1)))
			var ix := floori(ox)
			for q in range(-7, 8):
				var uz := absf(ix + q - ox)
				var n := y * W + posmod(ix + q, W)
				yarik[n] = maxf(yarik[n], (1.0 - smoothstep(g * 0.35, g + 0.8, uz)) * clampf(g, 0.35, 1.0))
				kenar[n] = maxf(kenar[n], smoothstep(g, g + 1.2, uz) * (1.0 - smoothstep(g + 1.2, g + 4.5, uz)) * (1.0 if ix + q > ox else 0.35))
	for i in 90:
		var bx: float = float(h1.call(i * 13 + 2)) * W
		var by: float = float(h1.call(i * 17 + 5)) * W
		var boy := 4 + int(float(h1.call(i * 19)) * 9.0)
		for q in boy:
			for z in range(-1, 2):
				var n := posmod(int(by + 1.4 * sin(q * 0.55 + i)) + z, W) * W + posmod(int(bx) + q, W)
				yarik[n] = maxf(yarik[n], (1.0 - absf(z) * 0.55) * sin(PI * (q + 0.5) / boy) * 0.6)
	# pürüz: 4 piksellik yumuşak benek (64 × 64 ızgara, dönemli)
	var benek := PackedFloat32Array()
	benek.resize(64 * 64)
	for i in benek.size():
		benek[i] = h1.call((i % 64) * 7 + (i / 64) * 131 + 3)
	var dip := kabuk_k.darkened(0.4)
	for y in W:
		for x in W:
			var n := y * W + x
			var bx0 := x / 4
			var by0 := y / 4
			var ax := (x % 4) * 0.25
			var ay := (y % 4) * 0.25
			var pur := lerpf(lerpf(benek[by0 * 64 + bx0], benek[by0 * 64 + (bx0 + 1) % 64], ax),
					lerpf(benek[(by0 + 1) % 64 * 64 + bx0], benek[(by0 + 1) % 64 * 64 + (bx0 + 1) % 64], ax), ay)
			var ben := 0.5 + 0.5 * sin(TAU * (y * 2.0 + x * 3.0) / W + 2.0 * sin(TAU * y / W))
			var m := 0.98 + 0.12 * ben + (pur - 0.5) * 0.22 + (sirt[x] - 0.5) * 0.2 + kenar[n] * 0.3
			im.set_pixel(x, y, Color(kabuk.r * m, kabuk.g * m, kabuk.b * m).clamp().lerp(dip, yarik[n] * 0.74))
	# alın: araları eşit olmayan, hafif dalgalı yıllık halkalar (içten dışa koyulaşıp keskin biter), koyu öz, kenardan öze
	# incelen kuruma yarıkları, dışta koyu kabuk çemberi (düz bir daireydi, ortasında öze değmeyen dümdüz bir çizgi)
	var alin := Color("9a7650")
	var halka_k := Color("8a6440").darkened(0.28)
	var cember := kabuk.lerp(kabuk_k, 0.25)
	var yarma := [[1.1, 0.08, 0.055], [3.3, 0.35, 0.05], [5.0, 0.5, 0.04], [2.2, 0.62, 0.03], [4.2, 0.7, 0.03]]      # açı, başlangıç, genişlik
	var cx := W * 0.5
	for y in W:
		for x in W:
			var dx := (x - cx) / (W * 0.5)
			var dy := (y - cx) / (W * 0.5)
			var rr := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var bozuk := rr * (1.0 + 0.03 * sin(ang * 3.0 + 1.3) + 0.016 * sin(ang * 5.0 + 0.7) + 0.007 * sin(ang * 11.0 + 2.0))
			var faz := bozuk * 15.0 + 0.3 * sin(bozuk * 11.0)
			var f := faz - floorf(faz)
			var h := smoothstep(0.35, 0.93, f) * (1.0 - smoothstep(0.93, 1.0, f)) * (0.625 + 0.225 * sin(floorf(faz) * 2.4))
			var c := alin.lerp(halka_k, h).darkened(0.16 * (1.0 - smoothstep(0.1, 0.55, rr)))
			if rr < 0.035:
				c = halka_k.darkened(0.15)
			for q: Array in yarma:
				if rr <= float(q[1]):
					continue
				var d := absf(wrapf(ang - float(q[0]) - 0.035 * sin(rr * 11.0 + float(q[0]) * 3.0) - 0.014 * sin(rr * 29.0 + float(q[0])), -PI, PI)) * rr
				var gen := float(q[2]) * 0.5 * clampf((rr - float(q[1])) / (0.9 - float(q[1])), 0.0, 1.0) + 0.002
				c = c.darkened(0.68 * (1.0 - smoothstep(gen * 0.5, gen + 0.008, d)) * smoothstep(float(q[1]), float(q[1]) + 0.05, rr))
			var kb := smoothstep(0.865, 0.885, rr + 0.012 * sin(ang * 9.0) + 0.008 * sin(ang * 23.0))
			im.set_pixel(W + x, y, c.lerp(cember.darkened(0.12 - 0.12 * sin(ang * 38.0 + 5.0 * sin(rr * 40.0))), kb))
	# tahta: boyuna damar (v boyunca), sütunda ince açık/koyu çizgiler
	var tahta := Color("765638")
	for y in W:
		for x in W:
			var d := 0.5 + 0.5 * sin(float(x) * 0.9 + 3.0 * sin(float(y) / W * TAU + float(x) * 0.05))
			var c := tahta.darkened(pow(d, 8.0) * 0.3).lightened(float(h1.call(x * 31 + 7)) * 0.08)
			im.set_pixel(2 * W + x, y, c)
	im.generate_mipmaps()
	return im


func _place_sled(sd: Dictionary) -> void:
	var s: float = sd["s"]
	var side: int = sd["side"]
	var c := _side_xz(s, side, 3.2)
	var f := _side_xz(s - 1.1, side, 3.2)
	var bk := _side_xz(s + 1.1, side, 3.2)
	var fp := Vector3(f.x, surface_h(f.x, f.y), f.y)
	var bp := Vector3(bk.x, surface_h(bk.x, bk.y), bk.y)
	var sled: Node3D = sd["sled"]
	sled.global_transform = Transform3D(Basis.looking_at((fp - bp).normalized(), Vector3.UP), Vector3(c.x, (fp.y + bp.y) * 0.5, c.y))
	var hook := sled.to_global(Vector3(0, 0.3, -1.32))
	var cap: Node3D = sd["cap"]
	var drum := cap.global_position + Vector3(0, 0.55, 0)
	var to := Vector3(hook.x - drum.x, 0, hook.z - drum.z).normalized()
	_rope_set(sd["rope"], _sag(drum + to * 0.33, hook, 0.12, 8))


func _work_tick(delta: float) -> void:
	if ship == null:
		return
	var cam := get_viewport().get_camera_3d()
	var cam_s := world_to_s(cam.global_position) if cam else -100.0
	# Kızağın üstünde güneşte süzülen toz zerreleri: çok küçük ve soluk (iri olunca havada asılı beyaz kareler gibi
	# görünüyordu); sualtında kapalı
	if cam and _motes == null:
		_motes = Vfx.motes(cam, Vector3(5.0, 1.6, 6.0), 36, Color(1.0, 0.9, 0.7, 0.55))
		_motes.position = Vector3(0, -0.4, -6.5)
		_motes.scale_amount_min = 0.5
		_motes.scale_amount_max = 1.0
	if _motes:
		_motes.visible = not _underwater_on or _fog_air.is_empty()
	var ship_s := -ship.position.z
	if _ship_prev == INF:
		_ship_prev = ship_s
	var v := (ship_s - _ship_prev) / maxf(delta, 0.0001)
	if absf(ship_s - _ship_prev) > 4.0:
		v = 0.0      # yakalanınca geri sarılan kadırga ışınlanır
	_ship_v = lerpf(_ship_v, v, clampf(delta * 6.0, 0.0, 1.0))
	_ship_prev = ship_s
	_gece_bagla(delta)
	_tick_sleds(delta, cam)
	_tick_oxen(delta, cam)
	_tick_ship(delta, ship_s)
	_tick_track(delta, cam, cam_s, ship_s)
	_tick_water(delta, cam)
	_apply_grips(cam)


## Oyuncu o yere bakmıyor (ya da çok uzak): işini bitiren kızak ve öküz takımı ancak o zaman başa alınır
func _gozden_uzak(cam: Camera3D, p: Vector3) -> bool:
	if cam == null:
		return true
	var v := p - cam.global_position
	var d := v.length()
	return d > 160.0 or (d > 35.0 and -cam.global_basis.z.dot(v / d) < 0.2)


## Öküz takımları kızağı yokuş yukarı ağır ağır çeker (0,7 m/sn): oyuncu 45 m'ye yaklaşınca yürümeye başlar (hangi yandan
## gelirse gelsin), yolunun sonunda soluklanır; oyuncu bakmıyorken başa döner.
const KIZAK_IP_SARK := 0.13

func _tick_oxen(delta: float, cam: Camera3D) -> void:
	for t: Dictionary in _teams:
		# G30d: kızak ipinin üst ucu boyunduruğun halkasında (kök boynu izler)
		var tk: Node3D = t["team"]
		var kk = tk.get_meta("boyunduruk_kok") if tk.has_meta("boyunduruk_kok") else null
		if t.has("ip") and kk is Node3D and is_instance_valid(kk) and (kk as Node3D).is_inside_tree():
			var a: Vector3 = (t["team"] as Node3D).to_local((kk as Node3D).global_position + Vector3(0, -0.03, 0))
			var b: Vector3 = t["ip_b"]
			Stage.rope_to(t["ip"], Stage.sag_points(a, b, a.distance_to(b) * KIZAK_IP_SARK, 8))
		var s: float = t["s"]
		var yer := (t["team"] as Node3D).global_position
		var near := cam != null and cam.global_position.distance_to(yer) < 45.0
		t["moving"] = near and s > float(t["end"])
		if near and s > float(t["end"]):
			t["s"] = maxf(float(t["end"]), s - delta * 0.7)
			_place_team(t)
		elif s <= float(t["end"]):
			t["dur"] = float(t.get("dur", 0.0)) + delta
			if float(t["dur"]) > 25.0 and _gozden_uzak(cam, yer):
				t["dur"] = 0.0
				t["s"] = t["start"]
				_place_team(t)


func _tick_sleds(delta: float, cam: Camera3D) -> void:
	for sd: Dictionary in _sleds:
		var moving := false
		if sd["wait"] > 0.0:
			sd["wait"] = float(sd["wait"]) - delta
			moving = true
		elif float(sd["s"]) > float(sd["s3"]) + 3.1:
			var ds: float = float(sd["speed"]) * delta
			sd["s"] = float(sd["s"]) - ds
			(sd["turn"] as Node3D).rotation.y += ds / 0.32
			_place_sled(sd)
			moving = true
		else:
			# Kızak ırgata vardı: soluklanırlar, ara sıra biri alnının terini siler. Oyuncu bakmıyorken yeni kızak bağlanır
			sd["dur"] = float(sd.get("dur", 0.0)) + delta
			if float(sd["dur"]) > 25.0 and _gozden_uzak(cam, (sd["sled"] as Node3D).global_position):
				sd["dur"] = 0.0
				sd["s"] = float(sd["s3"]) + randf_range(7.0, 9.6)
				sd["wait"] = randf_range(0.0, 2.0)
				_place_sled(sd)
			sd["rest"] = float(sd["rest"]) - delta
			if float(sd["rest"]) <= 0.0:
				sd["rest"] = randf_range(5.0, 11.0)
				var m: Soldier = (sd["men"] as Array).pick_random()
				if m.rig and m.rig.lock == 0:
					m.rig.emote("facepalm")
		if sd["wait"] > 0.0:
			moving = false
		if not moving:
			# Soluklanırken kollara yaslanır (dik dururken eller kola yetişmiyordu)
			for m: Soldier in sd["men"]:
				if m.rig and m.rig.lock == 0 and m.rig.body:
					m.rig.body.rotation.x = 0.32
		if moving != bool(sd["moving"]):
			sd["moving"] = moving
			for m: Soldier in sd["men"]:
				m.pose = "push" if moving else "stand"
			var cr = sd["creak"]
			if moving and cr == null:
				sd["creak"] = Audio.loop_at("kizak", sd["cap"], -13.0)
			elif not moving and cr != null and is_instance_valid(cr):
				(cr as AudioStreamPlayer3D).stop()
				sd["creak"] = null
	for o: Dictionary in _oxen:
		_tick_ox(o, delta)


func _tick_ship(delta: float, ship_s: float) -> void:
	var moving := _ship_v > 0.8
	# Pruvanın önündeki kütükler kadırgayla yuvarlanır, kızak kütüklerinden toz kalkar; sahte gölge kızağın ucunu geçmez
	for lg: Node3D in _bow_logs:
		lg.rotation.x -= _ship_v * delta / 0.3
	if _ship_dust:
		_ship_dust.emitting = moving
	if _ship_shadow:
		var room := LENGTH + 0.5 - (ship_s + 9.0)
		_ship_shadow.visible = room > 1.0
		_ship_shadow.scale = Vector3(1.0, 1.0, clampf(room / SHADOW_LEN, 0.05, 1.0))
		# Kadırga yaklaştıkça gölge koyulaşır (tur 4): 22 m'de soluk, 4 m'de koyu
		if _ship_shadow_mat:
			_ship_shadow_mat.albedo_color.a = lerpf(0.2, 0.7, clampf((22.0 - chase_gap) / 18.0, 0.0, 1.0))
	_push_ph += delta * clampf(_ship_v, 0.0, 8.0) * 1.9
	var ty := func(x: float, z: float) -> float: return track_y(x, z)
	for i in _pushers.size():
		var pu := _pushers[i]
		if pu.pose != "push":
			_relax(pu)
			pu.pose = "push"
		if pu.rig == null or pu.rig.body == null:
			continue
		# İtiş duruşu: gövde öne yatık; öndeki bacak bükük (diz önde), arkadaki geride gergin. Kadırga kayınca adım
		# sıklığı hızına bağlı koşu. Sonra tabanlar kızağa oturur (Stage.plant_feet), eller kıç aynasına (Stage.grip).
		pu.rig.body.rotation.x = 0.5 if not moving else 0.58
		for k in 2:
			var leg: Node3D = pu.rig.leg_l if k == 0 else pu.rig.leg_r
			var kn: Node3D = pu.rig.knee_l if k == 0 else pu.rig.knee_r
			if moving:
				var a := _push_ph + i * 1.3 + k * PI
				leg.rotation.x = sin(a) * 0.62 - 0.5
				kn.rotation.x = maxf(0.0, -cos(a)) * 1.05 + 0.2
			else:
				leg.rotation.x = -0.82 if k == 0 else 0.02
				kn.rotation.x = 0.95 if k == 0 else 0.1
		pu.rig.extremities()
		Stage.plant_feet(pu, ty)
	for sn: Soldier in _snubbers:
		if sn.pose != "haul":
			continue
		if moving:
			sn.heave = maxf(sn.heave, 0.85)      # halat kazıkta kayarken geriye asılır
		elif sn.heave <= 0.0 and randf() < delta * 0.4:
			sn.heave = 0.6
	# Fren halatları: kadırga kızağın başındayken bağlı (babadan kazığa sarkık eğri); kalkınca çözülüp kıçtan sürüklenir
	var attached := ship_s < -7.5 - UST
	for br: Dictionary in _brakes:
		if attached != bool(br["on"]):
			br["on"] = attached
			for key: String in ["line", "wrap", "held"]:
				(br[key] as Node3D).visible = attached
			(br["loose"] as Node3D).visible = not attached
			for fr: Node3D in br["frays"]:
				fr.visible = not attached
			_rope_set(br["tail"], br["tail_on"] if attached else br["tail_off"])
			var sn: Soldier = br["sn"]
			_relax(sn)
			sn.pose = "haul" if attached else "stand"
			if not attached and sn.rig:
				sn.rig.emote("surprise")
		if attached:
			var bw := track.to_local(ship.to_global(br["bitt"]))
			var stake: Vector3 = (br["bol"] as Vector3) + Vector3(0, 0.84, -0.2)
			_rope_set(br["line"], _sag(bw, stake, 0.12 + 0.01 * bw.distance_to(stake), 10))


func _tick_track(delta: float, cam: Camera3D, cam_s: float, ship_s: float) -> void:
	var bow := ship_s + 9.6
	var stern := ship_s - 7.7
	_tick_rollers(delta, cam_s, bow)
	_tick_cekilen(delta, cam_s)
	_tick_istif(bow)
	_tick_kopuk(delta, bow)
	# Su içen / alnını silen soluklananlar
	for dr: Dictionary in _drinkers:
		dr["t"] = float(dr["t"]) - delta
		var ds: Soldier = dr["sol"]
		if float(dr["t"]) <= 0.0 and is_instance_valid(ds) and ds.rig and ds.rig.lock == 0:
			dr["k"] = int(dr["k"]) + 1
			dr["t"] = randf_range(2.6, 4.2)
			ds.rig.emote("sip" if int(dr["k"]) % 3 != 0 else "facepalm")
	# Halat ekipleri: oyuncu yaklaşınca sık sık asılır ve bağırır; kadırga gelince bırakır
	for tm: Dictionary in _rope_teams:
		var o: Dictionary = tm["o"]
		if tm["down"]:
			continue
		var near := cam_s > float(o["s"]) - 16.0 and cam_s < float(o["s"]) + 1.0
		for sd: Dictionary in tm["sides"]:
			for m: Dictionary in sd["men"]:
				m["t"] = float(m["t"]) - delta
				if float(m["t"]) <= 0.0:
					(m["sol"] as Soldier).heave = 1.0
					m["t"] = randf_range(0.55, 0.9) if near else randf_range(1.5, 2.6)
		if near and not tm["shout"]:
			tm["shout"] = true
			Audio.sfx_at("heave_shout", (tm["sides"][0]["men"][0] as Dictionary)["sol"], -4.0)
		if o["resolved"] and bow > float(o["s"]) - 10.0:
			_rope_drop(tm)
	# Kütükler: sivri pruva yoldaki kütüğü iki yana iter
	for lg: Dictionary in _logs:
		# Sivri pruva kütüğe 4,5 m kala değer: kütük pruvanın önünde zıplayıp savrulur, gövde gelmeden yolun kenarına
		# yuvarlanır (eskiden 1 m kala itiliyordu, 0,4 sn'de kadırga üstünden geçiyor, kütük pruvaya saplanmış görünüyordu)
		if lg["kicked"] or bow < float(lg["o"]["s"]) - 4.5:
			continue
		lg["kicked"] = true
		var n: Node3D = lg["n"]
		var to: float = lg["to"]
		var from: Vector3 = n.position
		var dest := Vector3(to * 3.35, 0.42, from.z - randf_range(0.6, 1.4))
		var yaw := to * randf_range(0.9, 1.3)
		var tw := n.create_tween()
		tw.tween_method(func(t: float):
			if is_instance_valid(n):
				n.position = from.lerp(dest, t) + Vector3(0, sin(t * PI) * 0.55, 0)
				n.rotation = Vector3(t * to * -2.5, yaw * t, 0), 0.0, 1.0, 0.32).set_ease(Tween.EASE_OUT)
		Audio.sfx_at("kalas", n, -11.0)
		Vfx.dust_puff(self, n.global_position + Vector3(0, -0.3, 0), 1.0)      # küçük, yumuşak, hızla dağılan toz (tur 3)
	# Yolu kesen asker: yanından geçen oyuncuya uzanır, kadırga gelince yoldan dışarı sıçrar
	for b: Dictionary in _blockers:
		var sol: Soldier = b["sol"]
		var o2: Dictionary = b["o"]
		if not b["grabbed"] and o2["resolved"] and cam:
			b["grabbed"] = true
			var lat := Vector2(cam.global_position.x - sol.global_position.x, cam.global_position.z - sol.global_position.z).length()
			if lat < 3.4 and absf(cam_s - float(o2["s"])) < 3.0:
				_grab_at(sol, cam.global_position + Vector3(0, -0.55, 0))
		# Oyuncu başka şeritten yaklaşıyorsa (çarpışma yok: engeli aşıyor) asker 7 m kala görünür biçimde kızağın dışına,
		# oyuncudan UZAK yana sıçrar; eskiden şeritte "ezilecek gibi" dikilip oyuncu hemen yanından geçiyordu. Aynı şeritten
		# gelene dokunulmaz (tökezleme ve yakalama aynen: engelin kuralı).
		if b.get("kacan", false):
			# Kızağın üstünde çalışan işçi: gemiyi ve kaçanı görünce bağırıp kenara atlar
			if not b["leapt"] and cam_s > float(o2["s"]) - 17.0:
				b["leapt"] = true
				Audio.sfx_at("zorlan", sol, 0.0, randf_range(1.00, 1.07))
				_leap_aside(b)
			continue
		if not b["leapt"] and cam and cam_s > float(o2["s"]) - 7.0 and cam_s < float(o2["s"]):
			var dx: float = track.to_local(cam.global_position).x - (b["sol"] as Node3D).position.x
			if absf(dx) > 1.4:
				b["out"] = -signf(dx)
				b["leapt"] = true
				_leap_aside(b)
		if not b["leapt"] and bow > float(o2["s"]) - 7.0:
			b["leapt"] = true
			_leap_aside(b)
	# Yağcılar: kadırga yanlarından geçerken kovalarıyla geri sıçrar, geçince işlerine döner
	for g: Dictionary in _greasers:
		var gs: float = g["s"]
		var covered := bow > gs - 5.0 and stern < gs + 2.0
		var sol: Soldier = g["sol"]
		if covered and not g["away"]:
			g["away"] = true
			sol.pose = "stand"
			_relax(sol)
			var tw2 := sol.create_tween()
			g["tw"] = tw2
			tw2.tween_property(sol, "global_position", g["out"], 0.45).set_trans(Tween.TRANS_SINE)
			tw2.tween_callback(func():
				sol.face_toward(ship.global_position)
				if sol.rig:
					sol.rig.emote("surprise"))
		elif not covered and g["away"] and stern > gs + 2.0:
			g["away"] = false
			var tw3 := sol.create_tween()
			g["tw"] = tw3
			tw3.tween_property(sol, "global_position", g["home"], 0.8).set_trans(Tween.TRANS_SINE)
			tw3.tween_callback(func():
				sol.face_toward(s_to_world(gs + 1.0, 0.0))
				_relax(sol)
				sol.pose = "grease")
	# Gözcüler: kaçan adam yanından geçerken düdük çalar (işaret edip bağırması pozunda)
	for sp: Dictionary in _spotters:
		if cam == null:
			break
		var d := (sp["sol"] as Node3D).global_position.distance_to(cam.global_position)
		var spo: Soldier = sp["sol"]
		if d < 9.0 and not sp["blown"]:
			sp["blown"] = true
			Audio.sfx_at("whistle", sp["sol"], -10.0)
			# Tokmağı bırakıp kaçanı gösterir, bağırır
			if not sp.get("fled", false):
				_relax(spo)
				spo.rig.activity = ""
				spo.pose = "point"
		elif d > 30.0:
			sp["blown"] = false
			if not sp.get("fled", false) and spo.pose == "point":
				_relax(spo)
				spo.pose = "stand"
				spo.rig.activity = "hammer"
				spo.global_rotation.y = float(sp["rot"])
		# Kadırga yaklaşınca: oyuncunun arkasına (gelen kadırgaya) dehşetle bakar, kollarını kaldırıp yamaca kaçışır
		var sol: Soldier = sp["sol"]
		var ss := world_to_s(sol.global_position)
		if not sp.get("fled", false) and ((bow > ss - 16.0 and bow < ss + 4.0) or (cam_s > ss - 4.0 and cam_s < ss + 3.0 and chase_gap < 11.0)):
			sp["fled"] = true
			if not sp.has("home"):
				sp["home"] = sol.global_position
			sol.pose = "stand"
			sol.rig.activity = ""
			_relax(sol)
			Audio.sfx_at("zorlan", sol, -2.0)
			sol.face_toward(ship.global_position)
			# İstifin yanındaki daha uzağa kaçar: savrulan kütükler üstünden geçiyordu
			var kac := 4.8 if ss > float(ISTIF_S[0]) - 5.0 and ss < float(ISTIF_S[1]) + 9.0 else 2.2
			var away: Vector3 = sp["home"] + Vector3(signf(world_to_x(sol.global_position)) * kac, 0, 0)
			away.y = surface_h(away.x, away.z)
			var from4 := sol.global_position
			var tw4 := sol.create_tween()
			tw4.tween_interval(0.25)
			tw4.tween_method(func(t: float):
				if is_instance_valid(sol):
					var q := from4.lerp(away, t)
					sol.global_position = Vector3(q.x, surface_h(q.x, q.z), q.z), 0.0, 1.0, 0.7 if kac < 3.0 else 1.1).set_trans(Tween.TRANS_SINE)
			if sol.rig:
				sol.rig.emote("surprise")
		elif sp.get("fled", false) and bow < ss - 30.0:
			sp["fled"] = false
			sol.global_position = sp["home"]
			_relax(sol)
			sol.pose = "stand"
			sol.rig.activity = "hammer"
			sol.global_rotation.y = float(sp["rot"])


func _grab_at(sol: Soldier, target: Vector3) -> void:
	sol.pose = "stand"
	_relax(sol)
	await Stage.reach(sol, target, 0.25)
	if is_instance_valid(sol):
		sol.pose = "point"


## Yoldaki asker kadırganın önünden kızağın dışına sıçrar (kavisli atlayış), iner ve kaçanı gösterip bağırmayı sürdürür.
func _leap_aside(b: Dictionary) -> void:
	var sol: Soldier = b["sol"]
	var from := sol.position
	var out: float = b["out"]
	var land := s_to_world(world_to_s(sol.global_position), out * (WIDTH / 2.0 + 1.5))
	land.y = surface_h(land.x, land.z)
	var to := sol.get_parent_node_3d().to_local(land)
	sol.set_meta("airborne", true)
	var tw := sol.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(sol):
			sol.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.9, 0), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_LINEAR)
	tw.tween_callback(func():
		if is_instance_valid(sol):
			sol.remove_meta("airborne")
			Audio.sfx_at("inis", sol, -15.5))


## Ellerin temas noktaları: asker kendi pozunu yazdıktan sonra (process_priority) eller noktaya oturur (Stage.grip).
## Uzaktakiler atlanır; emote oynayan (alın silen, şaşıran) kendi kolunu kullanır.
func _apply_grips(cam: Camera3D) -> void:
	var cp := cam.global_position if cam else Vector3.ZERO
	for g: Dictionary in _grips:
		var who: Soldier = g["who"]
		if not is_instance_valid(who) or who.rig == null or who.rig.lock > 0 or not who.is_visible_in_tree():
			continue
		if cam and who.global_position.distance_squared_to(cp) > 60.0 * 60.0:
			continue
		Stage.grip(who, g["frame"], g["pts"], g.get("tut", {}))


# ---------------------------------------------------------------- su: iz, halka, damla

func _tick_water(delta: float, cam: Camera3D) -> void:
	# Devriye kayığı: kıçında genişleyen iz, pruvasında köpük, palalar suya girdikçe halka ve sıçrama
	if boat and boat.visible and boat.is_inside_tree():
		var bp := boat.global_position
		var spd := 0.0
		if _boat_prev != Vector3.INF and delta > 0.0:
			spd = Vector2(bp.x - _boat_prev.x, bp.z - _boat_prev.z).length() / delta
		_boat_prev = bp
		var near := cam == null or cam.global_position.distance_to(bp) < 60.0
		if near and spd > 0.4 and spd < 30.0:
			_wake_t -= delta
			if _wake_t <= 0.0:
				_wake_t = 0.2
				# Kıç izi (tur 3: belirgin): kıçın iki yanından açılan köpük halkaları ve ortada kalın köpük
				ripple(boat.to_global(Vector3(0, 0, 2.7)), 0.6, 3.2, 2.4, 0.7)
				for sx: float in [-0.7, 0.7]:
					ripple(boat.to_global(Vector3(sx, 0, 2.2)), 0.3, 2.2, 1.8, 0.55)
				ripple(boat.to_global(Vector3(0, 0, -2.7)), 0.25, 1.2, 0.7, 0.7)
		if near:
			for oa: Dictionary in _boat_oars:
				var oar: Node3D = oa["oar"]
				var tip := oar.to_global(Vector3(float(oa["side"]) * float(oa["out"]), 0, 0))
				var wet := tip.y < water_y + 0.03
				if wet and not oa["wet"]:
					ripple(tip, 0.15, 1.1, 1.0, 0.6)
					drops(tip, 7)
					Audio.sfx_at("kurek", boat, -20.5)
				oa["wet"] = wet
	else:
		_boat_prev = Vector3.INF
	# Yüzen kütük ve fıçılar: dalgada inip kalktıkça çevrelerinde ince halkalar
	_debris_t -= delta
	if _debris_t <= 0.0:
		_debris_t = 0.7
		for n: Node3D in swim_debris:
			if is_instance_valid(n) and n.visible and (cam == null or cam.global_position.distance_to(n.global_position) < 35.0) and randf() < 0.4:
				ripple(n.global_position, 0.9, 2.2, 1.6, 0.28)


## Suda genişleyip sönen ince halka (ortak: Vfx.water_ring).
func ripple(pos: Vector3, r0 := 0.4, r1 := 2.0, life := 1.4, alpha := 0.5) -> void:
	Vfx.water_ring(self, pos, water_y, r0, r1, life, alpha)


## Birkaç küçük damla: suya giren pala, kulaç atan el (ortak: Vfx.water_drops).
func drops(pos: Vector3, n := 8, up := 2.2, r := 0.022) -> void:
	Vfx.water_drops(self, pos, water_y, n, up, minf(r, 0.025))


## Sudan çıkanın giysisinden ve saçından damlayan su (ortak: Vfx.drip).
func drips(who: Node3D, seconds := 6.0, head: Node3D = null) -> void:
	Vfx.drip(who, seconds, head)


## Islak zemin: su birikintisi (ortak: Vfx.wet_mark, puddle).
func wet_spot(pos: Vector3, size: Vector2, yaw := 0.0, seconds := 30.0) -> void:
	Vfx.wet_mark(self, pos, yaw, false, seconds, maxf(size.x, size.y), true)


## Islak ayak izi (ortak: Vfx.wet_mark).
func wet_foot(pos: Vector3, yaw: float, left: bool, seconds := 40.0, normal := Vector3.UP) -> void:
	Vfx.wet_mark(self, pos, yaw, left, seconds, 1.0, false, normal)


## Scenery._t, açıları derece olarak alır.
static func _td(pos: Vector3, deg := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Scenery._t(pos, deg * (PI / 180.0), scl)

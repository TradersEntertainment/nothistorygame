class_name SeaWalls
extends Node3D
## Bölüm 4b: Haliç'in şehir yakası, 22 Nisan 1453 gecesi (GDD §9.4).
## Zincirin yüzen kütükleri (denge bölümü), surun dibinde dar bir taş rıhtım, mazgallı
## ve tuğla bantlı deniz suru, kuleler, meşaleler ve rıhtımın ucunda küçük kapı.
## Niko surun tepesinde dolaşır ve aşağıya bir şeyler fırlatır.

const DON := preload("res://scripts/level/donanma.gd")
const WATER_Y := 0.0
const CHAIN_START := Vector3(0.0, 0.45, 34.0)
const CHAIN_END := Vector3(0.0, 0.45, 2.0)
const QUAY_Y := 0.7
const QUAY_Z := 0.0          # rıhtımın deniz kenarı
const WALL_Z := -3.2         # surun ön yüzü
const WALL_H := 11.0
const GATE_X := 17.0

## Tek harita (kuşatma bölümleri): yalnız rıhtım ve surun bu parçası kurulur; su, zincir, sur devamı, şehir ve karşı
## kıyı (Galata) World1453'ten gelir. Bölüm add_child'dan önce true yapar.
var in_world := false
var world: SiegeField
var niko: Person
var lights: Array = []
var _t := 0.0
## TAŞIMA 11: yeni görünüş (deniz suru ortak kalemi: scripts/world/ist/deniz_set.gd) ya da eski set. Çarpışma, ölçü ve bütün
## bağlar (rıhtım, kapılar, kuleler, zincir, Niko) aynı; yeni kipte eski kutuların ağı gizli, gövde `wall` metası taşır.
## Seçim: SurSet.eski_istendi(bolum) (`--eskisur` ya da `--eskisur=4,17`); bölüm add_child'dan önce `bolum` verir.
var bolum := ""
## Sonda/test: −1 komut satırına bak, 0 yeni, 1 eski
var eski_zorla := -1
var eski := false
var _gor: Node3D
const DENIZ_YOL := "res://scripts/world/ist/deniz_set.gd"
const KULELER := [-22.0, -6.0, 30.0, 58.0]


func _ready() -> void:
	Audio.voice_space("outdoor")
	var moon := Night.environment(self, 0.01)
	# Ay Haliç'in üstünde (rıhtımdan ve kapıdan görünsün; 4b'deki tutulma sahnesi)
	moon.rotation_degrees = Vector3(-30, 20, 0)
	eski = SurSet.eski_istendi(bolum) if eski_zorla < 0 else eski_zorla == 1
	print("DENIZSET bolum=%s set=%s in_world=%s" % [bolum, "eski" if eski else "yeni", in_world])
	if not eski:
		_gor = Node3D.new()
		_gor.name = "DenizSetGorunus"
		add_child(_gor)
	if in_world:
		# Karşı kıyı (kuzey) yerel z ≈ 220'de: SeaBattle'ın ordusu ve Sultan oraya
		SeaBattle.world_shift = -(World1453.HORN_N_X - World1453.HORN_S_X) - 170.0
		_build_quay()
		_build_wall()
		world = World1453.build(self, "horn_chain", [Rect2(-60.0, -8.0, 140.0, 50.0)], true)
		_aya_irini_isigi()
	else:
		_build_water()
		_build_chain()
		_build_quay()
		_build_wall()
		_build_extension()
		_build_city()
		_build_far_side()
	if not eski:
		var nb: int = load(DENIZ_YOL).bitir(_gor, "DenizBirlesik")
		print("DENIZSET birlestir=%d" % nb)
	niko = Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"), "hat": "helm", "mustache": true, "skin": Color("d9a07a")})
	# Surun ön kenarında, iki mazgal arasında (rıhtımdan bakınca başı ve omuzları görünsün)
	niko.position = Vector3(4.8, QUAY_Y + WALL_H, WALL_Z - 0.25)
	add_child(niko)


func _exit_tree() -> void:
	if in_world:
		SeaBattle.world_shift = 0.0


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func _build_water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 600)
	pm.subdivide_width = 180
	pm.subdivide_depth = 120
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	sh.set_shader_parameter("shallow_color", Color(0.06, 0.16, 0.26))
	sh.set_shader_parameter("deep_color", Color(0.02, 0.05, 0.12))
	sh.set_shader_parameter("foam_color", Color(0.55, 0.62, 0.72))
	sh.set_shader_parameter("wave_height", 0.2)
	sh.set_shader_parameter("shore_z", QUAY_Z + 0.4)
	sh.set_shader_parameter("foam_width", 1.2)
	sh.set_shader_parameter("sky_tint", Color(0.16, 0.22, 0.4))
	sh.set_shader_parameter("glint", 0.5)
	w.material_override = sh
	w.position = Vector3(0, WATER_Y, 200)
	add_child(w)


func _build_chain() -> void:
	var n := int(CHAIN_START.distance_to(CHAIN_END) / 2.3)
	for i in n + 1:
		var p := CHAIN_START.lerp(CHAIN_END, float(i) / n)
		Props.cyl(self, 0.34, 2.1, p + Vector3(0, -0.12, 0), Color("6a4a2c"), Vector3(90, 0, 0), 8)
		Props.ring(self, 0.1, 0.18, p + Vector3(0, 0.1, 1.15), Color("4a4e56"), Vector3(0, 90, 0))
	# Zincirin şehir ucu: taş bağlama babası
	Props.cyl(self, 0.5, 1.4, CHAIN_END + Vector3(0.9, 0.0, -0.4), Color("6a6a70"), Vector3.ZERO, 8)


func _build_quay() -> void:
	var len := GATE_X + 8.0
	var body := Props.solid(self, Vector3(len, QUAY_Y + 1.0, -WALL_Z), Vector3(GATE_X / 2.0 - 1.0, (QUAY_Y - 1.0) / 2.0, WALL_Z / 2.0), Color("6d6a64"))
	if eski:
		Props.set_pattern(body, Color("6d6a64"), "concrete")
	else:
		# rıhtım taşı: aynı kutu (x −5…20, z −3,2…0, üst y 0,7), görünüş deniz suru kalemi; batı ucu x −6 kulesinin içinde
		load(DENIZ_YOL).gizle(body, true)
		load(DENIZ_YOL).rihtim(_gor, GATE_X - 22.0, GATE_X + 3.0, QUAY_Z, WALL_Z, QUAY_Y, -2.6, {"lod": 0, "tohum": 422}, [false, true])
	# Rıhtımda fıçılar, ağlar, halatlar
	for x in [3.0, 8.5, 12.0]:
		var fc := MeshInstance3D.new()      # çıtalı, çemberli dik fıçı (düz silindirdi)
		fc.mesh = load("res://scripts/level/donanma.gd").fici_ince(0, 0.35, 0.9, Color("7a5634"))
		fc.material_override = Props.fici_mat()
		fc.transform = Transform3D(Basis(Vector3.UP, x * 1.7), Vector3(x, QUAY_Y + 0.45, -2.4))
		add_child(fc)
		_silindir_kati(Vector3(x, QUAY_Y, -2.4), 0.36, 0.9)
	DON.ag_yigini(self, Vector3(6.0, QUAY_Y, -2.35), Vector3(1.35, 0.34, 0.95), 6)      # ağ yığını (boz kutuydu)
	Stage.rope_coil(self, Vector3(10.0, QUAY_Y, -1.0), 0.32, 4.0, 0.026)
	# Sur dibinde sığ, çarpışmasız eşyalar (rıhtım dar: yol açık kalır), surda fenerler, suda bağlı kayıklar
	var d := Dressing.new(422)
	d.chunk = 160.0
	var am := preload("res://scripts/level/gemi.gd").Ag.new()
	var x := -2.1          # x −4 kulenin içinde kalıyordu
	var k := 1
	while x < GATE_X - 2.0:
		if absf(x - 3.0) > 0.8 and absf(x - 8.5) > 0.8 and absf(x - 12.0) > 0.8 and absf(x - 6.0) > 1.0:
			d.at(Vector3(x, QUAY_Y, WALL_Z + 0.05), 0.0)
			match k % 5:
				0: DON.ag_yigini(self, Vector3(x, QUAY_Y, WALL_Z + 0.38), Vector3(0.95, 0.24, 0.62), k + 3)
				1:
					Stage.rope_coil(self, Vector3(x, QUAY_Y, WALL_Z + 0.42), 0.28, 4.0, 0.026)
					DON.amfora(am, Vector3(x + 0.6, QUAY_Y, WALL_Z + 0.32), 0.4, 0.95, Color("b5794c"), -7.0)
				2: DON.balik_sepeti(self, Vector3(x, QUAY_Y, WALL_Z + 0.4), k)
				3:
					DON.amfora(am, Vector3(x - 0.22, QUAY_Y, WALL_Z + 0.32), 1.2, 1.0, Color("a86a42"), -7.0)
					DON.amfora(am, Vector3(x + 0.27, QUAY_Y, WALL_Z + 0.33), -0.5, 0.92, Color("bd8658"), -8.0)
				_: DON.balik_sepeti(self, Vector3(x, QUAY_Y, WALL_Z + 0.4), k)
			if k % 2 == 0:
				d.wall_lantern(2.6)
			k += 1
		x += 1.9
	var baba_mat: StandardMaterial3D = null
	for bx in [1.0, 6.0, 11.0, 15.5]:
		DON.baba(self, Vector3(bx, QUAY_Y, -0.35))
		var tas := get_child(get_child_count() - 1) as MeshInstance3D      # gece karanlık surun önünde beyaz parlıyordu: islenmiş, sıcak gri taş
		if baba_mat == null:
			baba_mat = tas.material_override.duplicate()
			baba_mat.albedo_color = Color(0.4, 0.37, 0.33)
		tas.material_override = baba_mat
		_silindir_kati(Vector3(bx, QUAY_Y, -0.35), 0.24, 0.74)
	d.build(self)
	if not am.v.is_empty():
		preload("res://scripts/level/gemi.gd")._koy(self, am, preload("res://scripts/level/gemi.gd")._iki_yuz(), "RihtimAmfora")
	for bp in [Vector3(7.0, WATER_Y, 2.6), Vector3(12.5, WATER_Y, 3.0)]:
		DON.kayik(self, bp, PI / 2.0 + randf_range(-0.2, 0.2), 0.82, Color("5a3a22"), Color("3a5a8a"), {"tohum": int(bp.x)})


func _silindir_kati(dip: Vector3, r: float, h: float) -> void:
	var b := StaticBody3D.new()
	b.position = dip + Vector3(0, h * 0.5, 0)
	b.set_meta("wall", true)
	b.set_meta("no_climb", true)
	var cs := CollisionShape3D.new()
	var sil := CylinderShape3D.new()
	sil.radius = r
	sil.height = h
	cs.shape = sil
	b.add_child(cs)
	add_child(b)


func _build_wall() -> void:
	var x0 := -60.0
	var x1 := 80.0
	var top := QUAY_Y + WALL_H
	# Deniz kapısının geçidi (_build_gate'in kanatlarının ardı): rıhtımdan şehre yürünür. Eskiden geçit 5 m yandaydı (x 12,
	# kapısız bir delik), Niko'nun açtığı kapının ardı ise dolu duvardı
	var gx := GATE_X
	var gw := KAPI_HW
	var gh := KAPI_H + 2.0
	var gizli: Array = []
	for seg: Vector2 in [Vector2(x0, gx - gw), Vector2(gx + gw, x1)]:
		var body := Props.solid(self, Vector3(seg.y - seg.x, WALL_H + 2.0, 4.0), Vector3((seg.x + seg.y) / 2.0, top - (WALL_H + 2.0) / 2.0, WALL_Z - 2.0), Color("c9b89a"))
		Props.set_pattern(body, Color("c9b89a"), "ashlar")
		gizli.append(body)
	var over := (top - QUAY_Y) - gh + 2.0
	var lintel := Props.solid(self, Vector3(gw * 2.0, over, 4.0), Vector3(gx, top - over * 0.5, WALL_Z - 2.0), Color("c9b89a"))
	Props.set_pattern(lintel, Color("b8a888"), "ashlar")
	gizli.append(lintel)
	# Kapının altında eşik (rıhtım yüksekliğinde) ve arkasında şehre inen rampa
	var esik := Props.solid(self, Vector3(gw * 2.0, 0.4, 4.4), Vector3(gx, QUAY_Y - 0.22, WALL_Z - 2.0), Color.WHITE)
	Props.set_pattern(esik, Color("a89878"), "cobble")
	if not eski:
		for b: StaticBody3D in gizli:
			load(DENIZ_YOL).gizle(b)
		load(DENIZ_YOL).gizle(esik, true)
		# kuleler: aynı katı kutular (görünüş kalemden)
		for tx: float in KULELER:
			load(DENIZ_YOL).gizle(Props.solid(self, Vector3(6.0, WALL_H + 5.0, 6.5), Vector3(tx, QUAY_Y + (WALL_H + 5.0) / 2.0, WALL_Z - 1.2), Color("bfae90")))
			lights.append(Night.torch(self, Vector3(tx + 2.2, QUAY_Y + WALL_H + 5.0, WALL_Z + 1.6), 0.8, true))
		_yeni_sur(x0, x1, gx, gw, top - over, esik.position.y + 0.2)
		# Gece sur yüzü lacivert tek tondu: rıhtım nöbetçilerinin duvar fenerleri, taşa düşen ışığı ve sudaki yansıması
		var fl: Array = []
		for fx: float in [-50.0, -36.0, -14.0, 3.0, 38.0, 48.0, 67.0, 76.0]:
			if fx > x0 + 1.0 and fx < x1 - 1.0:
				fl.append([Vector3(fx, QUAY_Y + 5.0 + 0.4 * sin(fx), WALL_Z), Vector3.BACK, 4.2])
		for tx: float in KULELER:
			var sevli := tx != -6.0          # x −6 kulesi şevsiz (_yeni_sur)
			fl.append([Vector3(tx, QUAY_Y + 6.6, WALL_Z - 1.2 + 3.25 + (0.085 if sevli else 0.0)), Vector3.BACK, 4.4,
				2.5 if sevli else 2.95, 0.018 if sevli else 0.0])
		DON.sur_fenerleri(self, fl, WATER_Y)
		for tx2 in [-12.0, 12.0, 22.0, 44.0]:
			var l2 := Night.torch(self, Vector3(tx2, top, WALL_Z - 0.2), 1.2, tx2 == 12.0 or tx2 == 22.0)
			if l2:
				lights.append(l2)
		_build_gate()
		return
	# Tuğla bantlar
	for y in [3.0, 6.0, 9.0]:
		Props.box(self, Vector3(x1 - x0, 0.35, 0.06), Vector3((x0 + x1) / 2.0, QUAY_Y + y, WALL_Z + 0.02), Color("8a4a36"))
	# Mazgallar
	var x := x0
	# Mazgallar surun ön yüzünden biraz içeride: önlerinde dar bir kenar kalır (Niko orada durup aşağı eğilir,
	# rıhtımdan başı ve omuzları görünür)
	var merl: Array = []
	while x < x1:
		merl.append(Transform3D(Basis.from_scale(Vector3(0.8, 0.9, 0.6)), Vector3(x, top + 0.45, WALL_Z - 0.85)))
		x += 1.6
	Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(Color("bba98a"), 0.0, false, "ashlar"))
	# Kuleler
	for tx in KULELER:
		var tb := Props.solid(self, Vector3(6.0, WALL_H + 5.0, 6.5), Vector3(tx, QUAY_Y + (WALL_H + 5.0) / 2.0, WALL_Z - 1.2), Color("bfae90"))
		Props.set_pattern(tb, Color("bfae90"), "ashlar")
		for y in [4.0, 8.0, 12.0]:
			Props.box(self, Vector3(6.05, 0.35, 0.06), Vector3(tx, QUAY_Y + y, WALL_Z + 2.06), Color("8a4a36"))
		Props.box(self, Vector3(0.5, 1.4, 0.08), Vector3(tx, QUAY_Y + 9.0, WALL_Z + 2.06), Color("1a1410"))
		lights.append(Night.torch(self, Vector3(tx + 2.2, QUAY_Y + WALL_H + 5.0, WALL_Z + 1.6), 0.8, true))
	# Surun tepesinde meşaleler
	for tx2 in [-12.0, 12.0, 22.0, 44.0]:
		var l := Night.torch(self, Vector3(tx2, top, WALL_Z - 0.2), 1.2, tx2 == 12.0 or tx2 == 22.0)
		if l:
			lights.append(l)
	_build_gate()


const PENCERE_SH := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	vec2 p = UV * vec2(3.0, 6.0);                       // mermer kafes: üç göz en, altı göz boy
	vec2 f = abs(fract(p) - 0.5);
	float cam = smoothstep(0.42, 0.34, max(f.x, f.y));
	float k = length((UV - vec2(0.5, 0.72)) * vec2(1.0, 1.3));
	vec3 isik = mix(vec3(1.0, 0.62, 0.24), vec3(0.62, 0.2, 0.05), smoothstep(0.0, 0.75, k));
	ALBEDO = mix(vec3(0.05, 0.03, 0.035), isik * (0.85 + 0.1 * sin(TIME * 3.1 + floor(p.y))), cam);
}
"""

## Surun ardındaki kilise Aya İrini (Landmarks1453._aya_irini): Haliç'e bakan altı penceresinde kandil ışığı (kuşatma
## gecelerinde ayin); yapı karanlık, tek renk bir kütle gibi duruyordu. Yeni İstanbul parçası yerini aldıysa dokunulmaz.
func _aya_irini_isigi() -> void:
	if eski or "aya_irini" in IstSehir.replaced("horn_chain"):
		return
	var c: Vector3 = World1453.LANDMARKS["aya_irini"]
	var g := Landmarks1453._ground(c, 24.0)
	var sh := Shader.new()
	sh.code = PENCERE_SH
	var m := ShaderMaterial.new()
	m.shader = sh
	var qm := QuadMesh.new()
	qm.size = Vector2(1.3, 2.5)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = qm
	mm.instance_count = 6
	var yer := World1453.region("horn_chain").affine_inverse()
	var on := (yer.basis * Vector3.LEFT).normalized()
	for k in 6:
		var w := Vector3(c.x - 16.19, lerpf(g.x, g.y, 0.6) + 4.5, c.z - 14.0 + k * 6.0)
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP.cross(on), Vector3.UP, on), yer * w))
	var mi := MultiMeshInstance3D.new()
	mi.name = "AyaIriniIsigi"
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	add_child(mi)


## Yeni görünüş kesiti (deniz suru kalemi): g sözlüğü (bkz. deniz_set.gd başı)
func _kesit(lod := 0) -> Dictionary:
	return {"zf": WALL_Z, "s": 1.0, "T": 4.0, "H": QUAY_Y + WALL_H, "dip": -3.0, "su": WATER_Y, "lod": lod, "tohum": 42,
		"kz": WALL_Z - 0.55, "PT": 0.6, "PH": 0.45, "yol": QUAY_Y + WALL_H}


## Yakın kesit (x0…x1) yeni kalemle: gövde (kapının geçidi açık: eşik … lento altı), korkuluk ve dişler (eski diş dizisi:
## x0'dan 1,6 m adım, yüzden 0,85 m geride; önünde Niko'nun durduğu 0,55 m'lik kenar), kuleler, geçidin süsü.
func _yeni_sur(x0: float, x1: float, gx: float, gw: float, lento_y: float, esik_y: float) -> void:
	var D := load(DENIZ_YOL)
	var g := _kesit()
	D.govde(_gor, x0, x1, g, [{"a": gx - gw, "b": gx + gw, "y0": esik_y, "y1": lento_y}], "DenizSurYakin")
	var KIYI := preload("res://scripts/level/kiyi.gd")      # suya taşan görünen ayak da katı: yüzerek dayanan içine giriyordu
	KIYI.deniz_ayagi(self, x0, gx - gw, g)
	KIYI.deniz_ayagi(self, gx + gw, x1, g)
	var bos: Array = []
	for tx: float in KULELER:
		bos.append(Vector2(tx - 3.0, tx + 3.0))
	D.korkuluk(_gor, x0, x1, g, bos)
	D.disler(_gor, D.dis_dizisi(x0, 1.6, x1 - 0.01, 0.8, bos), 0.8, 0.5, g, 4201)
	for i in KULELER.size():
		var tx: float = KULELER[i]
		# x −6 kulesi rıhtımın batı ucunu kapatır (oyuncu dibinde yürür): pahsız, şevsiz (ayak izi = kutu)
		var ku := {"cx": tx, "w": 6.0, "zi": WALL_Z - 1.2 - 3.25, "zo": WALL_Z - 1.2 + 3.25, "HT": QUAY_Y + WALL_H + 5.0,
			"yb": QUAY_Y + WALL_H, "pah": 0.0 if tx == -6.0 else 0.45, "bat": 0.0 if tx == -6.0 else 0.2, "tohum": 4300 + i * 17}
		D.kule(_gor, ku, g)
		KIYI.deniz_kaidesi(self, ku, g)


## Surun iki yana devamı (-420..420): sudan yükselen gövde, tuğla bantlar, mazgallar, 42 m arayla kuleler,
## kulelerde gece meşaleleri. Yakın kesit (-60..80) _build_wall'dadır.
func _build_extension() -> void:
	var top := QUAY_Y + WALL_H
	var d := Dressing.new(4221)
	d.chunk = 160.0
	var nd := Dressing.new(4222)
	nd.chunk = 160.0
	var merl: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4223
	if not eski:
		_yeni_devam(rng, nd)
		return
	for seg in [[-420.0, -60.0], [80.0, 420.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var cx := (a + b) * 0.5
		Props.set_pattern(Props.box(self, Vector3(b - a, WALL_H + 2.0, 4.0), Vector3(cx, top - (WALL_H + 2.0) / 2.0, WALL_Z - 2.0), Color.WHITE), Color("c9b89a"), "ashlar")
		for y in [3.0, 6.0, 9.0]:
			d.box(Vector3(b - a, 0.35, 0.06), Vector3(cx, QUAY_Y + y, WALL_Z + 0.02), Color("8a4a36"))
		Props.box(self, Vector3(b - a, 1.0, 0.3), Vector3(cx, -0.2, WALL_Z + 0.1), Color("3a4a3a"))    # su çizgisinde yosun
		var x := a + 0.8
		while x < b:
			merl.append(Transform3D(Basis.from_scale(Vector3(0.8, 0.9, 0.6)), Vector3(x, top + 0.45, WALL_Z - 0.3)))
			x += 1.6
		var tx := a + 20.0 if a < 0.0 else a + 22.0
		while tx < b - 6.0:
			var th := WALL_H + rng.randf_range(4.0, 6.0)
			var t := Props.box(self, Vector3(6.0, th, 6.5), Vector3(tx, QUAY_Y + th / 2.0 - 0.6, WALL_Z - 1.2), Color.WHITE)
			Props.set_pattern(t, Color("bfae90"), "ashlar")
			for y in [4.0, 8.0, 12.0]:
				d.box(Vector3(6.05, 0.35, 0.06), Vector3(tx, QUAY_Y + y, WALL_Z + 2.06), Color("8a4a36"))
			d.box(Vector3(0.5, 1.4, 0.08), Vector3(tx, QUAY_Y + 9.0, WALL_Z + 2.06), Color("1a1410"))
			for k in 4:
				d.box(Vector3(1.0, 0.9, 1.0), Vector3(tx - 2.4 + k * 1.6, QUAY_Y + th + 0.4 - 0.6, WALL_Z + 1.6), Color("b0a080"))
			if rng.randf() < 0.6:
				nd.glow(Vector3(0.3, 0.45, 0.3), Vector3(tx + 2.2, QUAY_Y + th + 0.6, WALL_Z + 1.9), Color("ffb040"))
			tx += 42.0 + rng.randf_range(-3.0, 3.0)
	Scenery.scatter(self, Scenery._boxm(Vector3.ONE), merl, [], Props.mat(Color("bba98a")))
	d.build(self)
	Flame.from_glow_boxes(nd.build(self))     # nöbet ateşleri kutu değil alev
	# Surda nöbetçiler (uzak siluet, mazgalların ardında denize bakar): devam kesitlerinde sık, yakın kesitte
	# yalnız kapıdan ve Niko'nun yerinden uzak iki uçta
	var men: Array = []
	var cols: Array = []
	for seg in [[-420.0, -60.0, WALL_Z - 1.1], [80.0, 420.0, WALL_Z - 1.1], [-58.0, -30.0, WALL_Z - 1.6], [46.0, 78.0, WALL_Z - 1.6]]:
		var x: float = seg[0] + rng.randf_range(0.5, 3.0)
		while x < seg[1] - 1.0:
			men.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)), Vector3(x, top, seg[2])))
			cols.append(Garrison.COATS[rng.randi() % Garrison.COATS.size()])
			x += rng.randf_range(3.5, 8.0)
	var g := Node3D.new()
	g.name = "WallGuards"
	g.add_to_group("garrison")
	add_child(g)
	Garrison.far_men(g, men, cols)


## Yeni kalemle devam (4b): gövde (orta katman), korkuluk + dişler yakın kesitin dizisini sürdürür (1,6 m adım, aynı faz),
## kuleler eskisinin yerinde ve boyunda (aynı rng dizisi), kulelerde nöbet ateşi, mazgalların ardında nöbetçiler.
func _yeni_devam(rng: RandomNumberGenerator, nd: Dressing) -> void:
	var D := load(DENIZ_YOL)
	var top := QUAY_Y + WALL_H
	var g := _kesit(1)
	var gd := _kesit(0)
	var kuleler: Array = []
	for seg in [[-420.0, -60.0], [80.0, 420.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var bos: Array = []
		var tx := a + 20.0 if a < 0.0 else a + 22.0
		while tx < b - 6.0:
			var th := WALL_H + rng.randf_range(4.0, 6.0)
			kuleler.append([tx, th])
			bos.append(Vector2(tx - 3.0, tx + 3.0))
			if rng.randf() < 0.6:
				nd.glow(Vector3(0.3, 0.45, 0.3), Vector3(tx + 2.2, QUAY_Y + th - 0.6 + 1.2 + 0.25, WALL_Z + 1.5), Color("ffb040"))
			tx += 42.0 + rng.randf_range(-3.0, 3.0)
		D.govde(_gor, a, b, g, [], "DenizSurDevam")
		D.korkuluk(_gor, a, b, gd, bos)
		# yakın kesitin dizisi: x = −60 + 1,6 k
		var k0 := ceilf((a + 0.4 - (-60.0)) / 1.6)
		D.disler(_gor, D.dis_dizisi(-60.0 + k0 * 1.6, 1.6, b - 0.41, 0.8, bos), 0.8, 0.5, gd, 4202 + int(a))
	for i in kuleler.size():
		var tx: float = kuleler[i][0]
		var th: float = kuleler[i][1]
		D.kule(_gor, {"cx": tx, "w": 6.0, "zi": WALL_Z - 1.2 - 3.25, "zo": WALL_Z - 1.2 + 3.25, "HT": QUAY_Y + th - 0.6,
			"yb": top, "pah": 0.45, "bat": 0.2, "tohum": 4400 + i * 13}, g)
	Flame.from_glow_boxes(nd.build(self))     # nöbet ateşleri kutu değil alev
	# Surda nöbetçiler (uzak siluet): korkuluğun ardında (z −4,8), kulelerin içinde değil
	var men: Array = []
	var cols: Array = []
	for seg in [[-420.0, -60.0], [80.0, 420.0], [-58.0, -30.0], [46.0, 78.0]]:
		var x: float = seg[0] + rng.randf_range(0.5, 3.0)
		while x < seg[1] - 1.0:
			var yaw := rng.randf_range(-0.35, 0.35)
			var col: Color = Garrison.COATS[rng.randi() % Garrison.COATS.size()]
			var ic := false
			for kt: Array in kuleler:
				ic = ic or absf(x - float(kt[0])) < 3.4
			for tx2: float in KULELER:
				ic = ic or absf(x - tx2) < 3.4
			if not ic:
				men.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(x, top, WALL_Z - 1.6)))
				cols.append(col)
			x += rng.randf_range(3.5, 8.0)
	var gg := Node3D.new()
	gg.name = "WallGuards"
	gg.add_to_group("garrison")
	add_child(gg)
	Garrison.far_men(gg, men, cols)


## Surun ardında şehir: yamaca tırmanan evler (gece bazı pencereler yanar), kiliseler, serviler, uzakta Ayasofya.
func _build_city() -> void:
	var hf := func(x: float, z: float) -> float:
		# Tarihî yarımada Haliç'ten dik yükselir: surun ardındaki evler ve kubbeler denizden görünsün
		return 0.7 + smoothstep(-10.0, -150.0, z) * (32.0 + 8.0 * sin(x * 0.011 + 0.5)) + smoothstep(-200.0, -520.0, z) * 14.0
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("3a3830").lerp(Color("2e3428"), clampf(0.5 + 0.5 * sin(x * 0.05 - z * 0.04), 0.0, 1.0)).darkened(clampf(steep * 0.4, 0.0, 0.2))
	add_child(LowPoly.terrain(-430.0, 430.0, -540.0, WALL_Z - 3.0, 43, 27, hf, cf))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4224
	var hx: Array = []
	var hc: Array = []
	var nd := Dressing.new(4225)
	nd.chunk = 160.0
	for i in 620:
		var x := rng.randf_range(-420.0, 420.0)
		var z := WALL_Z - 9.0 - pow(rng.randf(), 1.4) * 480.0
		var sz := Vector3(rng.randf_range(5.0, 10.0), rng.randf_range(5.0, 11.0), rng.randf_range(5.0, 9.0))
		var y: float = hf.call(x, z)
		hx.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * Basis.from_scale(sz), Vector3(x, y - 0.4, z)))
		hc.append([Color("e8d8c0"), Color("d8c0a0"), Color("c8a888"), Color("e0ccb0"), Color("b89a80")][i % 5])
		if rng.randf() < 0.35:
			nd.glow(Vector3(0.6, 0.8, 0.6), Vector3(x + rng.randf_range(-sz.x, sz.x) * 0.3, y + sz.y * rng.randf_range(0.3, 0.7), z + sz.z * 0.5 + 0.05), Color("ffc870"))
	Scenery.scatter(self, Scenery.house_mesh(), hx, hc)
	nd.build(self)
	var kd := Dressing.new(557)
	kd.chunk = 160.0
	for i in 10:
		var p := Vector3(rng.randf_range(-380.0, 380.0), 0, rng.randf_range(-60.0, -380.0))
		p.y = hf.call(p.x, p.z) - 0.3
		var r := rng.randf_range(5.0, 8.0)
		Scenery.UZAK.kilise(kd, p, r, 0.16 * sin(p.x))
	kd.build(self)
	Scenery.hagia_sophia(self, Vector3(-140.0, hf.call(-140.0, -420.0) - 1.0, -420.0), 1.0)
	var cyp: Array = []
	for i in 260:
		var x := rng.randf_range(-420.0, 420.0)
		var z := rng.randf_range(WALL_Z - 10.0, -500.0)
		var sc := rng.randf_range(0.9, 1.5)
		cyp.append(Scenery._t(Vector3(x, hf.call(x, z) - 0.1, z), Vector3.ZERO, Vector3(sc, sc * 1.2, sc)))
	Scenery.scatter(self, Scenery.cypress_mesh(), cyp, [])


## Deniz kapısı (rıhtımın ucunda): surun içine gömülü taş çerçeve, tuğla ve mermer sıralı kemer, kemer içinde
## mozaik haç, demir çivili çift kanat ve kuşakları, kapı tokmakları, kemer üstünde kitabe ve iki fener; önünde
## eşik taşı ve iki basamak. Bölüm 4'te kanatlar kapalıdır (open_gate ile açılır), ardındaki geçidi gövde kapatır; tek
## haritalı bölümlerde kanatlar açık durur, rıhtımdan şehre yürünür.
const KAPI_HW := 1.15
const KAPI_H := 2.7
var gate_leaves: Array[Node3D] = []
var _kapi_kati: StaticBody3D


func _build_gate() -> void:
	var g := Vector3(GATE_X, QUAY_Y, WALL_Z)
	var hw := KAPI_HW
	var spring := KAPI_H
	var marble := Color("e8e0d0")
	if not eski:
		_yeni_kapi(g, hw, spring)
	else:
		_eski_kapi_cerceve(g, hw, spring, marble)
	_kapi_kanatlar(g, hw, spring)
	if in_world:
		for i in gate_leaves.size():
			gate_leaves[i].rotation.y = (-1.0 if i == 0 else 1.0) * deg_to_rad(-80.0)
	else:
		_kapi_kati = preload("res://scripts/level/mutfak.gd").kati(self, Vector3(hw * 2.0, spring + 0.3, 0.16), g + Vector3(0, spring * 0.5, 0.1))
	# Eşik ve basamaklar
	if eski:
		Props.box(self, Vector3(hw * 2.0 + 1.2, 0.12, 0.7), g + Vector3(0, 0.06, 0.45), Color("a8a090"))
	# İki yanda demir fenerler
	for sx: float in [-1.0, 1.0]:
		var lp := g + Vector3(sx * (hw + 0.95), 2.4, 0.45)
		# Duvara çakılı demir kolda asılı kafesli fener (siyah silindirin içinde parlayan toptu)
		var kol = preload("res://scripts/level/gemi.gd").Ag.new()
		var dm := Color("35322f")
		DON.silindir(kol, lp + Vector3(0, 0.27, -0.44), lp + Vector3(0, 0.29, 0.04), 0.018, 0.013, dm, 7)
		DON.silindir(kol, lp + Vector3(0, 0.02, -0.44), lp + Vector3(0, 0.27, -0.1), 0.012, 0.012, dm, 6)
		DON.silindir(kol, lp + Vector3(0, 0.29, 0.0), lp + Vector3(0, 0.22, 0.0), 0.007, 0.007, dm, 5)
		preload("res://scripts/level/gemi.gd")._koy(self, kol, DON.demir_mat(), "FenerKolu")
		DON.fener(self, lp + Vector3(0, -0.24, 0), 0.105, true, 0.6)
	lights.append(Night.torch(self, g + Vector3(hw + 1.5, 0, 0.5), 2.2))      # rıhtım x 20'de biter
	Props.interactable(self, "gate", Vector3(2.4, 3.0, 1.2), g + Vector3(0, 1.5, 0.6))


## Yeni kapı süsü (deniz suru kalemi): mermer söveler ve lento (kanatların üstü = eski kemer başlangıcı), dönüşümlü
## tuğla/taş boşaltma kemeri, kemer içinde altın zeminli mozaik haç (yarım disk, kutu değil), üstte mermer kitabe; önde
## eşik taşı (eskisinin ölçüsü: 0,12 m, rıhtımdan 0,7 m). Çarpışmasız (eskisi gibi).
func _yeni_kapi(g: Vector3, hw: float, spring: float) -> void:
	var D := load(DENIZ_YOL)
	var k := _kesit()
	D.kapi_kemer(_gor, g.x, hw, g.y, spring, k, {"kitabe": true, "mermer": Color("7a7063")})      # gece fener altında bembeyaz, yapıştırma gibi duruyordu
	var Ag = load("res://scripts/world/ist/sur_kule.gd").Ag
	var moz = Ag.new()
	var hac = Ag.new()
	var cy := g.y + spring + 0.42
	var r := hw + 0.2
	var c := Vector3(g.x, cy, g.z + 0.025)
	for i in 14:
		var a0 := PI * float(i) / 14.0
		var a1 := PI * float(i + 1) / 14.0
		moz.tri(c, c + Vector3(-cos(a0), sin(a0), 0) * (r - 0.02), c + Vector3(-cos(a1), sin(a1), 0) * (r - 0.02), Vector3.BACK)
	var hz := Vector3(0, 0, 0.012)
	hac.quad(c + hz + Vector3(-0.05, 0.12, 0), c + hz + Vector3(0.05, 0.12, 0), c + hz + Vector3(0.05, 0.82, 0), c + hz + Vector3(-0.05, 0.82, 0), Vector3.BACK)
	hac.quad(c + hz + Vector3(-0.21, 0.5, 0), c + hz + Vector3(0.21, 0.5, 0), c + hz + Vector3(0.21, 0.6, 0), c + hz + Vector3(-0.21, 0.6, 0), Vector3.BACK)
	moz.mesh_ekle(_gor, Props.mat(Color("9a7c44"), 0.0, false, "", false), "KapiMozaik", false)
	hac.mesh_ekle(_gor, Props.mat(Color("6e2a2a"), 0.0, false, "", false), "KapiHac", false)
	var ky := cy + r + 0.38 + 0.15 + 0.25
	preload("res://scripts/level/el_yazi.gd").tabela(self, "ΠΥΛΗ ΤΟΥ ΝΕΩΡΙΟΥ", Vector3(g.x, ky, g.z + 0.08), 26, Color("5a2a2a"), Vector3.ZERO, 2.2)
	# eşik taşı (eskisinin yeri ve boyu; ince örgü taş)
	var es = Ag.new()
	es.kutu(Vector3(g.x, g.y, g.z + 0.1), Vector3.RIGHT, Vector3.BACK, hw * 2.0 + 1.2, 0.12, 0.7, Color(0.92, 0.9, 0.86, 0.9))
	es.mesh_ekle(_gor, load("res://scripts/world/ist/sur_kule.gd")._tas_mat(Color("a8a090"), 0), "KapiEsik")


func _eski_kapi_cerceve(g: Vector3, hw: float, spring: float, marble: Color) -> void:
	# Taş çerçeve: iki söve (dışa taşan), üstte düz kuşak
	for sx: float in [-1.0, 1.0]:
		Props.set_pattern(Props.box(self, Vector3(0.55, spring + 1.9, 0.5), g + Vector3(sx * (hw + 0.28), (spring + 1.9) / 2.0, 0.2), Color.WHITE), marble, "marble")
		Props.box(self, Vector3(0.7, 0.25, 0.6), g + Vector3(sx * (hw + 0.28), spring, 0.22), Color("d0c4ac"))
	# Kemer: sıra sıra tuğla ve mermer
	for k in 11:
		var a := PI * (k + 0.5) / 11.0
		var c := marble if k % 2 == 0 else Color("b0503a")
		Props.box(self, Vector3(0.4, 0.34, 0.5), g + Vector3(-cos(a) * (hw + 0.17), spring + sin(a) * (hw + 0.17), 0.2), c, Vector3(0, 0, rad_to_deg(a) - 90.0))
	# Kemer içi: altın zeminli mozaik haç
	var tym := Props.ball(self, hw, g + Vector3(0, spring, 0.05), Color("c89a38"), Vector3(1, 1, 0.05), 16)
	tym.material_override = Props.mat(Color("c89a38"), 0.2, false, "", false)
	Props.box(self, Vector3(0.1, 0.7, 0.04), g + Vector3(0, spring + 0.45, 0.12), Color("8a1a22"))
	Props.box(self, Vector3(0.42, 0.1, 0.04), g + Vector3(0, spring + 0.55, 0.12), Color("8a1a22"))
	Props.box(self, Vector3(hw * 2.0 + 1.4, 0.25, 0.55), g + Vector3(0, spring + hw + 0.55, 0.22), marble)
	Props.box(self, Vector3(2.4, 0.4, 0.06), g + Vector3(0, spring + hw + 1.0, 0.1), Color("f2ecdc"))
	preload("res://scripts/level/el_yazi.gd").tabela(self, "ΠΥΛΗ ΤΟΥ ΝΕΩΡΙΟΥ", g + Vector3(0, spring + hw + 1.0, 0.14), 26, Color("5a2a2a"), Vector3.ZERO, 2.2)


func _kapi_kanatlar(g: Vector3, hw: float, spring: float) -> void:
	# Çift kanat (kapalı): ahşap, demir kuşaklar, çiviler, halka tokmaklar
	for sx: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = g + Vector3(sx * hw, 0, 0.12)
		add_child(leaf)
		# Dik kalaslar, arkada kuşak, önde dövme demir, çivi ve halka (düz kutu levhaydı); dış yüzü denize (+z)
		var ic := Node3D.new()
		ic.rotation.y = PI
		leaf.add_child(ic)
		DON.kapi_kanadi(ic, hw, spring, sx, Color("5a3a22"), 1.25)
		gate_leaves.append(leaf)


## Kanatlar içe açılır (Niko'yla içeri girerken).
func open_gate(secs := 1.0) -> void:
	if not gate_leaves.is_empty():
		Audio.sfx_at("kapi_ahsap", gate_leaves[0], 1.0, 0.86)
	var tw := create_tween().set_parallel(true)
	for i in gate_leaves.size():
		var sx := -1.0 if i == 0 else 1.0
		tw.tween_property(gate_leaves[i], "rotation:y", sx * deg_to_rad(-80.0), secs)
	await tw.finished
	if is_instance_valid(_kapi_kati):
		_kapi_kati.queue_free()


## Karşı kıyı: Galata tarafında karanlık tepeler; tepede surlu Ceneviz kasabası ve Galata Kulesi (GalataView),
## iki yanda Pera bağları ve dağınık ışıklar.
func _build_far_side() -> void:
	var hf := func(x: float, z: float) -> float:
		# Kıyıda suya iner (arazinin ön kenarı boşlukta asılı kalmasın)
		var shore := smoothstep(160.0, 186.0, z)
		return (2.0 + sin(x * 0.03) * 6.0 + cos(x * 0.05 + 1.0) * 4.0 + (z - 170.0) * 0.12) * shore - 1.5 * (1.0 - shore)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("1c2418").lerp(Color("262e20"), clampf(y / 20.0, 0.0, 1.0))
	add_child(LowPoly.terrain(-450.0, 450.0, 150.0, 300.0, 60, 15, hf, cf))
	GalataView.build(self, hf, Vector2(-30.0, 190.0), 37.6, Vector2(-30.0, 206.0), 34.0, WATER_Y + 0.35, 1453, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lights_mm: Array = []
	for i in 70:
		var p := Vector3(rng.randf_range(-420, 420), 0, rng.randf_range(175, 280))
		if Vector2(p.x, p.z).distance_to(Vector2(-30.0, 206.0)) < 44.0:
			continue
		p.y = hf.call(p.x, p.z) + 1.0
		lights_mm.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(1.5, 2.6)), p))
	Flame.scatter_glows(self, lights_mm, 0.9)      # uzak ocakların ışığı (düz parlak kürelerdi)

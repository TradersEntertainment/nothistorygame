class_name HardwareStore
extends Node3D
## Bölüm 8: gece açık tek hırdavatçı, "Nöbetçi Hırdavat · 7/24". 2026, pazartesi 05:00.
## Önde sokak, sokak lambası ve Zaman Bürosu'nun gri minibüsü; içeride üç reyon, arka duvarda
## anten askısı, sağda Cemil'in tezgâhı. Floresanlar titrer; reyonların arası loş (gizlilik için).
## Ajanların görüşünü kesen raflar SHELVES dikdörtgenleriyle tanımlıdır (x0, z0, x1, z1).

const Hirdavat := preload("res://scripts/level/hirdavat_model.gd")      # ASCI 44: yeni dükkân ve sokak
const SPAWN := Vector3(0.0, 0.0, 5.0)
const DOOR_Z := 0.0
const BACK_Z := -16.0
const HALF_W := 7.0
const CEMIL_POS := Vector3(5.93, 0.0, -2.6)      # tezgâhın hemen arkası: elleri tablaya yetişir
const COUNTER_POS := Vector3(5.0, 0.0, -2.6)
## v0.91: reyonlar iki uçtan kısaldı (z -13..-5 yerine -12.7..-5.6): ön ve arka geçitler genişledi, tezgâhla 3. reyonun
## arasından rahat geçilir
const SHELVES := [Rect2(-4.0, -12.7, 1.0, 7.1), Rect2(-0.5, -12.7, 1.0, 7.1), Rect2(3.0, -12.7, 1.0, 7.1)]
## Ajanların gövde yarıçapı (yol bulma): engeller bu kadar şişirilir
const BODY_R := 0.35
const VAN_POS := Vector3(-5.5, 0.0, 6.0)
const VAN_YENI := Vector3(-6.1, -0.2, 3.0)      # yeni sokakta kaldırıma koşut park
## Ürün yerleri: parça kimliği -> konum
const PARTS := {
	"capacitor": Vector3(-2.95, 1.05, -10.0),
	"antenna": Vector3(-4.2, 1.3, -15.6),
	"glass": Vector3(2.95, 0.9, -7.0),
	"tape": Vector3(4.6, 0.95, -14.8),
	"cutter": Vector3(4.35, 0.7, -11.5),     # rafın yanında (raf kolonunun içine giriyordu)
	"laminator": Vector3(-5.9, 0.95, -2.2),
	"raincoat": Vector3(-6.4, 1.2, -5.0),
}

var cemil: Person
var defter: Node3D           # veresiye defteri (veresiye.gd): ac() / yaz() / birak()
var part_nodes: Dictionary = {}
var lights: Array[OmniLight3D] = []
var tubes: Array[MeshInstance3D] = []
var _t := 0.0
var _kirpan := -1.0          # göz kırpan floresanın kuruluştaki gücü
var _ortam: Environment
var _gun := 0.0              # vitrinin dışı: 0 gece, 1 sabah 07:30
var _gun_hedef := 0.0
var _gun_boyali := 0.0
var _sokak_mal: Array[ShaderMaterial] = []      # sokağın kendi göğünü ve pusunu hesaplayan malzemeleri


func _ready() -> void:
	GModel.on_yukle(["istanbul2026_gri_minibus", "dukkan_rafi_1977"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	Audio.voice_space("room")
	_build_env()
	if Hirdavat.acik():
		_sokak_yeni()
	else:
		_build_street()
	_build_room()
	_build_shelves()
	_build_counter()
	_build_parts()


## Saat ilerledikçe vitrinin dışı ağarır (k: 0 gece, 1 sabah). Yalnız gök, sokağın pusu ve uzaklık sisi değişir; ortam ışığı
## aynı kalır, dükkânın loşluğu bozulmaz
func gun_agar(k: float) -> void:
	_gun_hedef = clampf(k, 0.0, 1.0)


func _gun_boya() -> void:
	_gun_boyali = _gun
	_ortam.background_color = Color("0c1020").lerp(Color("8fa0b4"), _gun)
	_ortam.fog_light_color = Color("1a2038").lerp(Color("3c4658"), _gun)
	if _sokak_mal.is_empty():
		var sk := get_node_or_null("Sokak8")
		for q: Node in (sk.find_children("*", "GeometryInstance3D", true, false) if sk else []):
			var m := (q as GeometryInstance3D).material_override as ShaderMaterial
			if m != null and not m in _sokak_mal and m.shader != null and m.shader.code.contains("uniform vec3 gok_ust"):
				_sokak_mal.append(m)
	for m in _sokak_mal:      # ilk değerler gölgelendiricinin kendi gece değerleri
		m.set_shader_parameter("gok_ust", Vector3(0.0105, 0.0165, 0.040).lerp(Vector3(0.17, 0.21, 0.28), _gun))
		m.set_shader_parameter("pus", Vector3(0.034, 0.033, 0.043).lerp(Vector3(0.13, 0.145, 0.175), _gun))
		m.set_shader_parameter("pus_yog", lerpf(0.011, 0.017, _gun))
		m.set_shader_parameter("perde", Vector3(0.0016, 0.0017, 0.0025).lerp(Vector3(0.020, 0.024, 0.031), _gun))


func _process(delta: float) -> void:
	_t += delta
	var kam := get_viewport().get_camera_3d()
	if kam != null:      # işaret halkası hep oyuncuya döner (yandan bakınca havada sarı bir çubuk gibi duruyordu)
		for id: String in part_nodes:
			var m := (part_nodes[id] as Node3D).get_node_or_null("Marker") as Node3D
			if m != null:
				var yon := kam.global_position - m.global_position
				m.basis = Basis(Vector3.UP, atan2(yon.x, yon.z)) * Basis(Vector3.RIGHT, PI * 0.5)
	if _ortam != null and _gun != _gun_hedef:
		_gun = move_toward(_gun, _gun_hedef, delta * 0.12)      # yakalanınca saat 10 dk atlar: gök sıçramasın
		if absf(_gun - _gun_boyali) > 0.008 or _gun == _gun_hedef:
			_gun_boya()
	# Floresanlardan biri arada bir göz kırpar
	if lights.size() > 2:
		var on := fmod(_t, 5.3) > 0.18 and fmod(_t, 5.3) < 5.0 or fmod(_t, 5.3) > 5.12
		if _kirpan < 0.0:
			_kirpan = lights[2].light_energy
		lights[2].light_energy = _kirpan * _los * (1.0 if on else 0.11)
		for i: int in [4, 5]:      # o sıranın iki tüpü de birlikte kısılır
			if i < tubes.size():
				if not tubes[i].has_meta("yanik"):
					tubes[i].set_meta("yanik", tubes[i].material_override)
				tubes[i].material_override = tubes[i].get_meta("yanik") if on else Props.mat(Color("8b93a0"), 0.12, false, "", false)


## Arka iki sıra floresan titreyip kısılır ya da açılır (k: 1 tam, 0 sönük): "rafların arkası karanlık". Tezgâh, vitrin ve ön
## geçit aydınlık kalır; raflar ve parçalar kısık ışıkta da okunur. ani: titremeden
var _los := 1.0
var _los1 := -1.0      # orta sıranın kuruluştaki gücü

func arka_isik(k: float, ani := false) -> void:
	if ani:
		_los_ver(k)
		return
	var bas := _los
	var tw := create_tween()
	for v: Array in [[k * 0.4, 0.07], [bas, 0.12], [k * 0.3, 0.05], [lerpf(bas, k, 0.5), 0.20], [k * 0.5, 0.06], [k, 0.0]]:
		tw.tween_callback(_los_ver.bind(float(v[0])))
		tw.tween_interval(float(v[1]) + 0.001)


func _los_ver(k: float) -> void:
	_los = k
	if lights.size() < 3:
		return
	if _los1 < 0.0:
		_los1 = lights[1].light_energy
	if _kirpan < 0.0:
		_kirpan = lights[2].light_energy
	lights[1].light_energy = _los1 * k
	lights[2].light_energy = _kirpan * k
	for i in range(2, tubes.size()):
		var m := Props.mat(Color("8b93a0").lerp(Color("eef4ff"), k), lerpf(0.12, 2.6, k), false, "", false)
		tubes[i].material_override = m
		tubes[i].set_meta("yanik", m)


func _build_env() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0c1020")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5a6480")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color("1a2038")
	e.fog_density = 0.012
	env.environment = e
	add_child(env)
	_ortam = e


# ---------------------------------------------------------------- sokak

## Minibüsün yeri (yeni ve eski sokakta ayrı)
static func van_yeri() -> Vector3:
	return VAN_YENI if Hirdavat.acik() else VAN_POS


## 5. bölümün yağmurlu sokağı. Kaldırım y 0, yol 15 cm aşağıda (bordürde görünmez alçak eğim); arabalar, direkler, ağaçlar katı;
## iki uç belediyenin bariyerleriyle kapalı (eskiden boş sokakta görünmez duvara çarpılıyordu)
func _sokak_yeni() -> void:
	Hirdavat.sokak(self)
	Hirdavat.sokak_katilari(self)
	for b: Array in [[Vector3(60, 0.2, 4.7), Vector3(0, -0.1, -0.65)], [Vector3(60, 0.2, 10.2), Vector3(0, -0.25, 6.75)], [Vector3(60, 0.2, 15.2), Vector3(0, -0.1, 19.4)]]:
		Props.solid(self, b[0], b[1], Color.WHITE).get_child(0).visible = false
	for yz: float in [1.0, -1.0]:      # bordür eğimi: 40 cm'de 15 cm
		Props.solid(self, Vector3(60, 0.2, 0.43), Vector3(0, -0.1686, 6.75 - yz * 4.8848), Color.WHITE, Vector3(yz * 20.56, 0, 0)).get_child(0).visible = false
	var bo := Hirdavat.Ofis.new()
	for sx: float in [-1.0, 1.0]:
		for k in 7:      # kaldırımda birer kısa, yolda beş
			var z: float = [0.88, 2.80, 4.78, 6.76, 8.74, 10.72, 12.55][k]
			Hirdavat.bariyer(bo, Vector3(sx * (14.58 + 0.04 * (k % 2)), -0.15 if k > 0 and k < 6 else 0.0, z), 90.0 + [1.0, -1.5, 1.0, 2.0, -1.0, 1.5, -1.0][k],
				[1.55, 1.9, 1.9, 1.9, 1.9, 1.9, 1.35][k], k == 2 or k == 4)
	bo.kur(self)
	for b: Array in [[Vector3(41.0, 4.0, 0.4), Vector3(0, 2.0, 13.4)], [Vector3(0.6, 4.0, 19.6), Vector3(-14.7, 2.0, 9.7)],
			[Vector3(0.6, 4.0, 19.6), Vector3(14.7, 2.0, 9.7)], [Vector3(8.0, 4.0, 0.4), Vector3(-11.0, 2.0, 0.0)], [Vector3(8.0, 4.0, 0.4), Vector3(11.0, 2.0, 0.0)],
			[Vector3(1.6, 1.2, 0.5), Vector3(-2.4, 0.6, 0.4)], [Vector3(1.3, 1.2, 0.5), Vector3(2.1, 0.6, 0.4)]]:
		Props.solid(self, b[0], b[1], Color.WHITE).get_child(0).visible = false
	for x: float in [-7.12, 7.12]:      # komşu binaların açıkta kalan yan duvarı
		Hirdavat.boya(Props.box(self, Vector3(0.08, 16.0, 9.0), Vector3(x, 8.0, -4.6), Color.WHITE), 4)
	build_van(self, VAN_YENI, -90.0)
	var g := Hirdavat.Ofis.new()
	g.golge(VAN_YENI + Vector3(-0.4, 0.05, 0), 0.0, 4.6, 1.8, 0.86, 0.32)
	g.kur(self)


func _build_street() -> void:
	Props.solid(self, Vector3(60, 0.2, 30), Vector3(0, -0.1, 12.0), Color("2a2c30"))
	Props.box(self, Vector3(60, 0.12, 3.0), Vector3(0, 0.06, 1.5), Color("5a5c60"))
	for i in 8:
		Props.box(self, Vector3(1.6, 0.01, 0.15), Vector3(-21.0 + i * 6.0, 0.005, 9.0), Color("d8d0b0"))
	# Komşu dükkânlar: kepenkler inik
	for x in [-14.0, 14.0]:
		Props.solid(self, Vector3(12.0, 6.0, 8.0), Vector3(x, 3.0, -4.0), Color("4a4640"))
		for k in 8:
			Props.box(self, Vector3(8.0, 0.3, 0.05), Vector3(x, 0.25 + k * 0.34, 0.03), Color("7a808a") if k % 2 == 0 else Color("6d737c"))
	# Karşı apartmanlar
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in 7:
		var x := -18.0 + i * 6.0
		var h := rng.randf_range(8.0, 13.0)
		Props.solid(self, Vector3(5.6, h, 5.0), Vector3(x, h / 2.0, 22.0), Color("35332f"))
		for k in 6:
			var lit := rng.randf() < 0.25
			var win := Props.box(self, Vector3(0.8, 0.9, 0.05), Vector3(x - 1.3 + (k % 2) * 2.6, 1.8 + (k / 2) * 2.6, 19.47), Color("ffd08a"))
			win.material_override = Props.mat(Color("ffd08a") if lit else Color("1a1e28"), 1.2 if lit else 0.0, false, "", false)
	# Sokağın sınırı: apartmanların önü ve iki uç (eskiden sokağın kenarından dünyanın dışına yürünüyordu)
	for b: Array in [[Vector3(41.0, 4.0, 0.4), Vector3(0, 2.0, 19.4)], [Vector3(0.4, 4.0, 19.6), Vector3(-20.4, 2.0, 9.7)],
			[Vector3(0.4, 4.0, 19.6), Vector3(20.4, 2.0, 9.7)]]:
		var wall := Props.solid(self, b[0], b[1], Color.WHITE)
		wall.get_child(0).visible = false
	# Sokak lambası
	Props.cyl(self, 0.07, 5.0, Vector3(4.0, 2.5, 2.6), Color("3a3f48"), Vector3.ZERO, 6)
	Props.box(self, Vector3(0.6, 0.12, 0.3), Vector3(3.75, 5.0, 2.6), Color("3a3f48"))
	var sl := OmniLight3D.new()
	sl.position = Vector3(3.6, 4.8, 2.6)
	sl.light_color = Color("ffb870")
	sl.light_energy = 2.2
	sl.omni_range = 10.0
	add_child(sl)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.0, 5.0, 10.0)
	fill.light_color = Color("9fb4ff")
	fill.light_energy = 1.4
	fill.omni_range = 16.0
	add_child(fill)
	build_van(self, VAN_POS, 0.0)
	# Sokak kedisi (kutunun üstünde uyuyor)
	Props.box(self, Vector3(0.6, 0.5, 0.5), Vector3(8.5, 0.25, 1.2), Color("8a6a40"))
	Props.ball(self, 0.2, Vector3(8.5, 0.62, 1.2), Color("d8883a"), Vector3(1.5, 0.7, 1.0), 8)
	Props.ball(self, 0.1, Vector3(8.78, 0.7, 1.2), Color("d8883a"), Vector3.ONE, 6)


## Zaman Bürosu'nun gri minibüsü (Bölüm 5'tekinin aynısı), projektörüyle.
## Minibüsün kasası, boyası ve takma parçaları: minibus_kasa / minibus_parca (bulanık dokulu gövde, düz siyah cam
## ve kütük gibi tampon yerine keskin boya, sokağın yansıması, plaka, kol, silecek, yağmur damlası)
static var _van_mt: Dictionary = {}


## Boyayı verir, camları takar; dönen: model biriminden minibüsün yereline dönüşüm
static func _van_giydir(kok: Node3D, van: Node3D, tur := "") -> Transform3D:
	var mi: MeshInstance3D = null
	for c: Node in kok.find_children("*", "MeshInstance3D", true, false):
		mi = c as MeshInstance3D
		break
	if mi == null or mi.mesh == null:
		return Transform3D()
	var xf := Transform3D()
	var d: Node = mi
	while d != null and d != van:
		xf = (d as Node3D).transform * xf
		d = d.get_parent()
	if not _van_mt.has("boya" + tur):
		for k: Array in [["boya", preload("res://scripts/level/minibus_kasa.gdshader")]]:
			var m := ShaderMaterial.new()
			m.shader = k[1]
			m.set_shader_parameter("vn_gur", Dressing.siva_doku())
			if tur == "_servis":      # 2026 personel servisi: beyaz, kuru, gündüz sokağı yansır
				m.set_shader_parameter("vn_renk", Vector3(0.74, 0.74, 0.72))
				m.set_shader_parameter("vn_islak", 0.0)
				m.set_shader_parameter("vn_gun", 1.0)
				m.set_shader_parameter("vn_gok1", Color("c9d6de"))
				m.set_shader_parameter("vn_gok2", Color("7fa3c4"))
			_van_mt[k[0] + tur] = m
	# Modelin yalnız yeri ve ölçüsü kullanılır: kaba üçgenli gövdenin yerine pürüzsüz kasa (minibus_kasa)
	var es := mi.get_active_material(0)
	var by: ShaderMaterial = _van_mt["boya" + tur]
	if es != null:
		by.next_pass = es.next_pass
	mi.mesh = preload("res://scripts/level/minibus_kasa.gd").ag()
	mi.set_surface_override_material(0, by)
	return xf


## 2026'nın beyaz personel servisi: aynı minibüs, kendi boyası ve plakası (burnu +x). Dönen: arka camın yeri (yazı için); model yoksa sıfır
static func servis_minibusu(parent: Node3D) -> Vector3:
	var van := Node3D.new()
	van.rotation_degrees.y = 90.0
	parent.add_child(van)
	var vm := GModel.koy(van, "istanbul2026_gri_minibus", Vector3.ZERO, 180.0, {"on": "+x", "ayak": Vector2(2.15, 5.7), "boy": 2.48, "kat": "metal"})
	if vm == null:
		van.queue_free()
		return Vector3.ZERO
	var vx := _van_giydir(vm, van, "_servis")
	preload("res://scripts/level/minibus_parca.gd").tak(van, vx, "34 SRV 26")
	return van.transform * (vx * Vector3(preload("res://scripts/level/minibus_kasa.gd").arka_x(0.1400, 0.0) - 0.0015, 0.1400, 0.0))


## Tavandaki takım (Hikmet: "Tavanda projektör. Bir de periskop!"): iki portbagaj çubuğu, dönen projektör ("Projektor", yüzü +x), periskop
static func _van_tavan(van: Node3D, vx: Transform3D) -> void:
	var K := preload("res://scripts/level/minibus_kasa.gd")
	var gri := Color("5b6067")
	var koyu := Color("24272c")
	var o := Hirdavat.Ofis.new()
	for x: float in [-0.10, 0.10]:      # enine çubuklar ve ayakları
		var u: float = K.ust_y(x, 0.0)
		var a: Vector3 = vx * Vector3(x, u, -0.15)
		var b: Vector3 = vx * Vector3(x, u, 0.15)
		a.y += 0.075
		b.y += 0.075
		o.boru(a, b, 0.018, koyu, "parlak", 10)
		for s: float in [-0.135, 0.0, 0.135]:
			var t: Vector3 = vx * Vector3(x, K.ust_y(x, s), s)
			o.boru(t + Vector3(0, -0.01, 0), Vector3(t.x, a.y, t.z), 0.014, koyu, "parlak", 8)
	var orta: Vector3 = vx * Vector3(0.0, K.ust_y(0.0, 0.0), 0.0)
	orta.y += 0.093
	o.kutu(Transform3D(Basis(), orta), Vector3(0.42, 0.024, absf((vx.basis * Vector3(0.24, 0, 0)).z) + 0.08), 0.008, gri, "parlak")
	o.torna(Transform3D(Basis(), orta), [[0.0, 0.0], [0.13, 0.0], [0.13, 0.030], [0.085, 0.045], [0.0, 0.045]], koyu, 24, "parlak")
	# Periskop: arkada, dirsekli boru, camı yola bakar
	var p: Vector3 = vx * Vector3(-0.28, K.ust_y(-0.28, 0.06), 0.06)
	o.torna(Transform3D(Basis(), p + Vector3(0, -0.02, 0)), [[0.0, 0.0], [0.095, 0.0], [0.090, 0.040], [0.052, 0.055], [0.0, 0.055]], koyu, 20, "parlak")
	o.boru(p, p + Vector3(0, 0.62, 0), 0.040, gri, "parlak", 16)
	for h: float in [0.20, 0.42]:
		o.torna(Transform3D(Basis(), p + Vector3(0, h, 0)), [[0.0, 0.0], [0.050, 0.0], [0.050, 0.022], [0.0, 0.022]], koyu, 16, "parlak")
	o.torna(Transform3D(Basis(), p + Vector3(0, 0.61, 0)), [[0.0, 0.0], [0.056, 0.0], [0.060, 0.05], [0.052, 0.10], [0.0, 0.125]], gri, 18, "parlak")
	o.boru(p + Vector3(0, 0.665, 0), p + Vector3(0.155, 0.665, 0), 0.046, gri, "parlak", 16)
	o.boru(p + Vector3(0.150, 0.665, 0), p + Vector3(0.172, 0.665, 0), 0.052, koyu, "parlak", 16)
	o.boru(p + Vector3(0.168, 0.665, 0), p + Vector3(0.175, 0.665, 0), 0.040, Color("9fd8ff"), "parlak", 16)
	o.kur(van)
	var pr := Node3D.new()
	pr.name = "Projektor"
	pr.position = orta + Vector3(0, 0.045, 0)
	van.add_child(pr)
	var q := Hirdavat.Ofis.new()
	for s: float in [-1.0, 1.0]:      # çatal
		q.kutu(Transform3D(Basis(), Vector3(0, 0.125, s * 0.185)), Vector3(0.050, 0.25, 0.014), 0.005, koyu, "parlak")
		q.boru(Vector3(0, 0.24, s * 0.150), Vector3(0, 0.24, s * 0.205), 0.022, Color("9aa0a8"), "parlak", 12)
	q.kutu(Transform3D(Basis(), Vector3(0, 0.010, 0)), Vector3(0.060, 0.020, 0.384), 0.006, koyu, "parlak")
	var yon := Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(-0.17, 0.24, 0))      # torna ekseni +x'e yatar
	q.torna(yon, [[0.0, 0.0], [0.070, 0.004], [0.125, 0.045], [0.160, 0.13], [0.165, 0.33], [0.178, 0.335], [0.178, 0.365], [0.150, 0.365], [0.145, 0.345], [0.0, 0.345]], gri, 28, "parlak")
	q.kur(pr)
	var cam := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.144
	dm.bottom_radius = 0.144
	dm.height = 0.006
	dm.radial_segments = 32
	cam.mesh = dm
	cam.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.180, 0.24, 0))
	cam.material_override = Props.mat(Color("eef4ff"), 2.6, false, "", false)
	cam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pr.add_child(cam)


## Kırmızı çevirmeli telefon: gövde, kadran, çatalda ahize ("Ahize" ayrı düğüm: telefon açılınca o kalkar), kıvrık kordon
static func kirmizi_telefon(phone: Node3D) -> void:
	var t := Hirdavat.Ofis.new()
	var kr := Color("b82a2a")
	var Y := Basis(Vector3.UP, -PI * 0.5)
	t.kutu(Transform3D(Y, Vector3(0, 0.035, 0)), Vector3(0.21, 0.065, 0.20), 0.022, kr, "parlak")
	t.kutu(Transform3D(Y * Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.070, 0)), Vector3(0.18, 0.060, 0.15), 0.022, kr, "parlak")
	var D := Transform3D(Y * Basis(Vector3.RIGHT, 0.45), Vector3(-0.030, 0.090, 0))
	t.torna(D, [[0.0, 0.0], [0.056, 0.0], [0.054, 0.010], [0.0, 0.012]], Color("ece6d8"), 20, "parlak")
	for i in 10:
		var a := 0.6 + i * 0.52
		t.torna(D * Transform3D(Basis(), Vector3(cos(a) * 0.041, 0.0095, sin(a) * 0.041)), [[0.0, 0.0], [0.0075, 0.0], [0.0075, 0.003], [0.0, 0.003]], Color("2a2c30"), 8)
	# Ahize ayrı düğüm: telefon açılınca o kalkar (tek ağda olduğu için kordonla kadran delikleri kayboluyordu)
	var ah := Hirdavat.Ofis.new()
	ah.boru(Vector3(0.045, 0.118, -0.085), Vector3(0.045, 0.118, 0.085), 0.016, kr.darkened(0.12), "parlak", 10)
	for q: float in [-0.095, 0.095]:
		ah.torna(Transform3D(Basis(), Vector3(0.045, 0.088, q)), [[0.0, 0.0], [0.030, 0.0], [0.032, 0.016], [0.020, 0.036], [0.0, 0.040]], kr.darkened(0.12), 14, "parlak")
	for i in 26:
		var f0 := i / 26.0
		var f1 := (i + 1) / 26.0
		t.boru(Vector3(0.05 + 0.10 * f0 + 0.010 * cos(i * 2.1), 0.075 * (1.0 - f0) + 0.010 + 0.010 * sin(i * 2.1), 0.11 + 0.05 * sin(f0 * 3.1)),
			Vector3(0.05 + 0.10 * f1 + 0.010 * cos((i + 1) * 2.1), 0.075 * (1.0 - f1) + 0.010 + 0.010 * sin((i + 1) * 2.1), 0.11 + 0.05 * sin(f1 * 3.1)), 0.003, Color("2a2c30"), "mat", 4)
	t.kur(phone)
	var ahize := Node3D.new()
	ahize.name = "Ahize"
	phone.add_child(ahize)
	ah.kur(ahize)


static func build_van(parent: Node3D, pos: Vector3, rot_y: float) -> Node3D:
	var van := Node3D.new()
	van.position = pos
	van.rotation_degrees.y = rot_y
	parent.add_child(van)
	# G26: gri minibüs G-modeli (önü +z; kasanın iki yanında büro yazısı); çarpışma aynı kutu
	var vm := GModel.koy(van, "istanbul2026_gri_minibus", Vector3(0, 0, 0.4), 180.0, {"on": "+x", "ayak": Vector2(2.0, 5.3), "boy": 2.3, "kat": "metal", "gece": true})
	if vm != null:
		var vx := _van_giydir(vm, van)
		preload("res://scripts/level/minibus_parca.gd").tak(van, vx)
		_van_tavan(van, vx)
		for side: int in [-1, 1]:
			# G26b: yazı camın değil kasanın gövde panelinin üstünde (DÜZELTME 22). Yer model ölçüsünden: yazı kasanın 12 cm açığında duruyor,
			# başı arka çamurluğun üstüne biniyordu; şimdi iki tekerlek arasındaki düz sacda
			for y: Array in [["UI_SIGN8_VAN", -0.0625, 0.2102, 40, "ece6d6", 1.30], ["UI_SIGN8_VAN_SUB", -0.0985, 0.2098, 22, "ddd8ca", 1.10]]:
				var yz: float = preload("res://scripts/level/minibus_kasa.gd").yan_z(-0.004, y[1]) + 0.0012
				var a: Vector3 = vx * Vector3(-0.004, y[1], yz)
				var b: Vector3 = vx * Vector3(-0.004, y[1], -yz)
				var yp := a if signf(a.x) == signf(side) else b
				var yl := Props.label(van, TranslationServer.translate(y[0]), yp, y[3], Color(String(y[4])), Vector3(0, 90 * side, 0), y[5])
				yl.double_sided = false
				yl.shaded = true      # boya gibi ışığı alsın: gece lacivert yazı gri sacda kendiliğinden parlıyordu
		var colm := Props.solid(van, Vector3(1.9, 2.0, 5.4), Vector3(0, 1.0, 0.4), Color(0, 0, 0, 0))
		colm.get_child(0).visible = false
		return van
	Props.box(van, Vector3(1.9, 1.7, 4.4), Vector3(0, 1.25, 0), Color("8a8f96"))
	Props.box(van, Vector3(1.9, 0.9, 0.9), Vector3(0, 0.85, 2.6), Color("8a8f96"))
	Props.box(van, Vector3(1.8, 0.55, 0.05), Vector3(0, 1.75, 2.24), Color("1a2238"), Vector3(-20, 0, 0))
	for side in [-1, 1]:
		Props.box(van, Vector3(0.05, 0.5, 1.2), Vector3(side * 0.96, 1.6, 1.2), Color("1a2238"))
		for wz in [-1.5, 1.7]:
			Props.cyl(van, 0.36, 0.25, Vector3(side * 0.9, 0.36, wz), Color("15171c"), Vector3(0, 0, 90), 10)
		var tx := Props.label(van, TranslationServer.translate("UI_SIGN8_VAN"), Vector3(side * 0.97, 1.35, -0.4), 40, Color("1d2330"), Vector3(0, 90 * side, 0), 2.6)
		tx.double_sided = false
		Props.label(van, TranslationServer.translate("UI_SIGN8_VAN_SUB"), Vector3(side * 0.97, 1.0, -0.4), 22, Color("3a3f48"), Vector3(0, 90 * side, 0), 2.2)
	for hx in [-0.65, 0.65]:
		var hl := Props.box(van, Vector3(0.3, 0.16, 0.05), Vector3(hx, 0.95, 3.06), Color("fff4d0"))
		hl.material_override = Props.mat(Color("fff4d0"), 3.0, false, "", false)
	Props.cyl(van, 0.2, 0.3, Vector3(0, 2.25, 0.6), Color("3a3f48"), Vector3(90, 0, 0), 10)
	Props.cyl(van, 0.04, 0.6, Vector3(-0.5, 2.4, -1.2), Color("3a3f48"), Vector3.ZERO, 6)
	Props.box(van, Vector3(0.12, 0.08, 0.2), Vector3(-0.5, 2.72, -1.15), Color("3a3f48"))
	var col := Props.solid(van, Vector3(1.9, 2.0, 5.4), Vector3(0, 1.0, 0.4), Color(0, 0, 0, 0))
	col.get_child(0).visible = false
	return van


# ---------------------------------------------------------------- dükkân

## Yeni dükkân: aynı duvar ve engeller, kendi gölgelendiricisi ve mal dolu duvarlar (hirdavat_model.gd)
func _oda_yeni() -> void:
	var d := -BACK_Z
	Hirdavat.boya(Props.solid(self, Vector3(HALF_W * 2, 0.1, d), Vector3(0, 0.0, BACK_Z / 2.0), Color.WHITE), 0)
	for w: Array in [[Vector3(0.3, 3.5, d), Vector3(-HALF_W, 1.72, BACK_Z / 2.0)], [Vector3(0.3, 3.5, d), Vector3(HALF_W, 1.72, BACK_Z / 2.0)],
			[Vector3(HALF_W * 2, 3.5, 0.3), Vector3(0, 1.72, BACK_Z)]]:
		Hirdavat.boya(Props.solid(self, w[0], w[1], Color.WHITE), 1)
	Hirdavat.boya(Props.box(self, Vector3(HALF_W * 2 + 0.3, 0.2, d), Vector3(0, 3.45, BACK_Z / 2.0), Color.WHITE), 2)
	for s in [-1, 1]:
		var cx: float = s * (HALF_W + 1.0) / 2.0
		Hirdavat.boya(Props.solid(self, Vector3(HALF_W - 1.0, 0.8, 0.26), Vector3(cx, 0.4, DOOR_Z), Color.WHITE), 3)
		var glass := Props.box(self, Vector3(HALF_W - 1.0, 2.2, 0.02), Vector3(cx, 1.9, DOOR_Z), Color("9fc4e0"))
		glass.material_override = Props.mat(Color(0.6, 0.8, 0.95, 0.07), 0.0, true, "", false)
		Props.solid(self, Vector3(HALF_W - 1.0, 2.2, 0.1), Vector3(cx, 1.9, DOOR_Z), Color(0, 0, 0, 0)).get_child(0).visible = false
		Props.box(self, Vector3(0.10, 3.0, 0.14), Vector3(s * 1.0, 1.5, DOOR_Z), Color("2e3238"))
	Hirdavat.boya(Props.box(self, Vector3(HALF_W * 2 + 0.3, 1.45, 0.30), Vector3(0, 3.68, DOOR_Z - 0.02), Color.WHITE), 3)
	var neon := Props.label(self, tr("UI_SIGN8_NEON"), Vector3(0, 3.89, DOOR_Z + 0.20), 64, Color("ff5a8a"), Vector3.ZERO, 5.6)
	neon.modulate = Color(1.7, 0.62, 1.0)
	Props.label(self, tr("UI_SIGN8_NEON_SUB"), Vector3(0, 3.53, DOOR_Z + 0.20), 26, Color("6ff2c8"), Vector3.ZERO, 4.0)
	for l0: Array in [[Vector3(0, 3.6, DOOR_Z + 1.2), Color("ff5a8a"), 1.1, 5.0], [Vector3(-5.2, 3.3, DOOR_Z + 0.9), Color("ffd090"), 1.3, 4.0], [Vector3(5.2, 3.3, DOOR_Z + 0.9), Color("ffd090"), 1.3, 4.0],
			[Vector3(0, 2.5, -0.9), Color("ffcf90"), 0.8, 7.0]]:
		var nl := OmniLight3D.new()
		nl.position = l0[0]
		nl.light_color = l0[1]
		nl.light_energy = l0[2]
		nl.omni_range = l0[3]
		add_child(nl)
	var o := Hirdavat.Ofis.new()
	for z in [-3.0, -8.0, -13.0]:
		for x in [-3.5, 3.5]:      # floresan armatürü: sac kasa, tavandan iki çubuk, tüp
			var tube := Props.cyl(self, 0.019, 1.36, Vector3(x, 3.13, z), Color("eef4ff"), Vector3(0, 0, 90), 10)
			tube.material_override = Props.mat(Color("eef4ff"), 2.6, false, "", false)
			tubes.append(tube)
			o.kutu(Transform3D(Basis(), Vector3(x, 3.19, z)), Vector3(1.50, 0.055, 0.13), 0.012, Color("d8d8d0"))
			for t: float in [-0.5, 0.5]:
				o.boru(Vector3(x + t, 3.21, z), Vector3(x + t, 3.36, z), 0.006, Color("8d9298"), "parlak", 6)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 3.0, z)
		l.light_color = Color("eef4ea")
		l.light_energy = 1.55
		l.omni_range = 9.5
		add_child(l)
		lights.append(l)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1986
	Hirdavat.pano(o, -HALF_W + 0.15, 1.0, -14.6, -9.9, 0.55, 2.45, rng)
	Hirdavat.pano(o, -HALF_W + 0.15, 1.0, -8.2, -5.7, 0.55, 2.45, rng)
	Hirdavat.pano(o, HALF_W - 0.15, -1.0, -7.2, -4.9, 0.55, 2.45, rng)
	Hirdavat.pano(o, HALF_W - 0.15, -1.0, -14.8, -8.8, 0.55, 2.45, rng)
	Hirdavat.boya_rafi(o, -HALF_W + 0.15, 1.0, -15.4, -1.2, 2.78, rng)
	Hirdavat.boya_rafi(o, HALF_W - 0.15, -1.0, -15.4, -1.0, 2.78, rng)
	Hirdavat.asili(o, rng)
	Hirdavat.vitrin_ve_arka(self, o, rng)
	Hirdavat.duvarlar(self, o, rng)
	Hirdavat.tezgah(self, o, COUNTER_POS, rng)
	Hirdavat.cephe(self, o)
	o.kur(self)
	# Duvar yazıları: tenekeye boyanmış levha
	for y: Array in [["UI_SIGN8_CREDIT", Vector3(HALF_W - 0.17, 2.0, -8.0), -90.0], ["UI_SIGN8_NOPARTS", Vector3(-HALF_W + 0.17, 2.0, -9.05), 90.0]]:
		var on: float = signf(-(y[1] as Vector3).x)
		Props.box(self, Vector3(0.02, 0.34, 1.42), y[1], Color("e8ddc0"))
		Props.label(self, tr(y[0]), (y[1] as Vector3) + Vector3(on * 0.02, 0, 0), 26, Color("8a2a24"), Vector3(0, y[2], 0), 1.32)


func _build_room() -> void:
	if Hirdavat.acik():
		_oda_yeni()
		return
	var wall := Color("c8c0a8")
	var d := -BACK_Z
	Props.solid(self, Vector3(HALF_W * 2, 0.1, d), Vector3(0, 0.0, BACK_Z / 2.0), Color("8a8478"))
	Props.set_pattern(Props.solid(self, Vector3(0.3, 3.4, d), Vector3(-HALF_W, 1.7, BACK_Z / 2.0), wall), wall, "wall")
	Props.set_pattern(Props.solid(self, Vector3(0.3, 3.4, d), Vector3(HALF_W, 1.7, BACK_Z / 2.0), wall), wall, "wall")
	Props.set_pattern(Props.solid(self, Vector3(HALF_W * 2, 3.4, 0.3), Vector3(0, 1.7, BACK_Z), wall), wall, "wall")
	Props.box(self, Vector3(HALF_W * 2 + 0.3, 0.2, d), Vector3(0, 3.45, BACK_Z / 2.0), Color("a8a090"))
	# Ön cephe: vitrin camları, cam kapı (aralık: x -1..1)
	for s in [-1, 1]:
		var cx: float = s * (HALF_W + 1.0) / 2.0
		Props.solid(self, Vector3(HALF_W - 1.0, 0.8, 0.3), Vector3(cx, 0.4, DOOR_Z), Color("5a5448"))
		var glass := Props.box(self, Vector3(HALF_W - 1.0, 2.2, 0.05), Vector3(cx, 1.9, DOOR_Z), Color("9fc4e0"))
		glass.material_override = Props.mat(Color(0.6, 0.8, 0.95, 0.18), 0.0, true, "", false)
		var col := Props.solid(self, Vector3(HALF_W - 1.0, 2.2, 0.1), Vector3(cx, 1.9, DOOR_Z), Color(0, 0, 0, 0))
		col.get_child(0).visible = false
		Props.box(self, Vector3(0.12, 3.0, 0.14), Vector3(s * 1.0, 1.5, DOOR_Z), Color("3a3f48"))
		# Vitrinde süpürge, kova, el arabası
		Props.cyl(self, 0.02, 1.4, Vector3(s * 4.5, 0.7, DOOR_Z - 0.4), Color("c8a060"), Vector3(0, 0, 15), 5)
		Props.cyl(self, 0.22, 0.35, Vector3(s * 5.5, 0.18, DOOR_Z - 0.5), Color("3a7ab8") if s < 0 else Color("d8b040"), Vector3.ZERO, 10, 0.28)
	Props.box(self, Vector3(HALF_W * 2, 0.5, 0.3), Vector3(0, 3.15, DOOR_Z), Color("5a5448"))
	# Neon tabela
	var sign_bg := Props.box(self, Vector3(6.4, 0.7, 0.1), Vector3(0, 3.8, DOOR_Z + 0.1), Color("1a1e28"))
	sign_bg.name = "SignBg"
	var neon := Props.label(self, tr("UI_SIGN8_NEON"), Vector3(0, 3.86, DOOR_Z + 0.17), 64, Color("ff5a8a"), Vector3.ZERO, 5.6)
	neon.modulate = Color(1.6, 0.6, 1.0)
	Props.label(self, tr("UI_SIGN8_NEON_SUB"), Vector3(0, 3.55, DOOR_Z + 0.17), 26, Color("6ff2c8"), Vector3.ZERO, 4.0)
	var nl := OmniLight3D.new()
	nl.position = Vector3(0, 3.6, DOOR_Z + 1.2)
	nl.light_color = Color("ff5a8a")
	nl.light_energy = 1.2
	nl.omni_range = 5.0
	add_child(nl)
	# Floresanlar
	for z in [-3.0, -8.0, -13.0]:
		for x in [-3.5, 3.5]:
			var tube := Props.box(self, Vector3(1.4, 0.06, 0.12), Vector3(x, 3.3, z), Color("eef4ff"))
			tube.material_override = Props.mat(Color("eef4ff"), 2.0, false, "", false)
			tubes.append(tube)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 3.0, z)
		l.light_color = Color("e4ecff")
		l.light_energy = 0.9
		l.omni_range = 8.0
		add_child(l)
		lights.append(l)
	# Duvar yazıları
	Props.label(self, tr("UI_SIGN8_CREDIT"), Vector3(HALF_W - 0.16, 2.7, -8.0), 22, Color("5a2a2a"), Vector3(0, -90, 0), 5.0)
	Props.label(self, tr("UI_SIGN8_NOPARTS"), Vector3(-HALF_W + 0.16, 2.7, -9.0), 22, Color("5a2a2a"), Vector3(0, 90, 0), 5.0)


func _build_shelves() -> void:
	var names := [tr("UI_SIGN8_AISLE1"), tr("UI_SIGN8_AISLE2"), tr("UI_SIGN8_AISLE3")]     # tabelalar çevrilir
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var box_cols := [Color("c8603a"), Color("3a7ab8"), Color("d8b040"), Color("5a9a4a"), Color("e8e0cc"), Color("8a3a5a"), Color("4a4a52")]
	if Hirdavat.acik():
		Hirdavat.raflar(self, SHELVES)
	for i in SHELVES.size():
		var r: Rect2 = SHELVES[i]
		var c := Vector3(r.position.x + r.size.x / 2.0, 0, r.position.y + r.size.y / 2.0)
		var gb := Props.solid(self, Vector3(r.size.x, 2.2, r.size.y), c + Vector3(0, 1.1, 0), Color("6a7078"))
		# G26b: 1977 dükkân rafı `dukkan_rafi_1977` (2,0 m; ön yüzü +x) gondolun iki yüzünde sırtsırta, gerçek ölçüde; kutu
		# gövde, kat tahtaları ve kutu ürünler kalkar (rafın kendi malı var). Tabelalar ve çarpışma aynı.
		if Hirdavat.acik():
			gb.get_child(0).visible = false
		elif GModel.acik() and GModel.var_mi("dukkan_rafi_1977"):
			gb.get_child(0).visible = false
			var hd := GModel.gercek_hedef("dukkan_rafi_1977", {"on": "+x", "kat": "ahsap"})
			var en := (GModel.donusum("dukkan_rafi_1977", hd) * GModel.kutu("dukkan_rafi_1977")).size
			var n := maxi(1, int(floor(r.size.y / en.x)))
			for s in [-1, 1]:
				for k in n:
					var z0 := r.position.y + (r.size.y - n * en.x) * 0.5 + (k + 0.5) * en.x
					var tn: Color = [Color.WHITE, Color(0.94, 0.92, 0.88)][(k + (1 if s > 0 else 0)) % 2]
					var hk := hd.duplicate()
					hk["ton"] = tn
					GModel.koy(self, "dukkan_rafi_1977", Vector3(c.x + s * (r.size.x * 0.5 - en.z * 0.5), 0, z0), -90.0 * s, hk)
		else:
			_raf_eski(r, c, rng, box_cols)
		for s in [-1, 1]:
			var end_z: float = r.position.y - 0.02 if s < 0 else r.end.y + 0.02
			Props.box(self, Vector3(0.9, 0.3, 0.04), Vector3(c.x, 2.45, end_z), Color("20252e"))
			for px: float in [-0.36, 0.36]:     # tabelayı rafın tepesine bağlayan iki dikme (havada duruyordu)
				Props.box(self, Vector3(0.025, 0.2, 0.025), Vector3(c.x + px, 2.3, end_z - s * 0.03), Color("8d949e"))
			Props.label(self, names[i], Vector3(c.x, 2.45, end_z + s * 0.03), 20, Color("ffd08a"), Vector3(0, 0 if s > 0 else 180, 0), 0.86)
	# Arka duvar: anten askısı, halat makaraları, arka masa
	for k in (0 if Hirdavat.acik() else 5):
		Props.cyl(self, 0.015, 1.2, Vector3(-5.6 + k * 0.5, 1.6, BACK_Z + 0.35), Color("c9ccd1"), Vector3(0, 0, 90), 5)
		Props.cyl(self, 0.01, 0.6, Vector3(-5.6 + k * 0.5, 1.9, BACK_Z + 0.35), Color("c9ccd1"), Vector3.ZERO, 4)
	for k in (0 if Hirdavat.acik() else 4):
		Props.cyl(self, 0.3, 0.25, Vector3(0.5 + k * 0.7, 0.4, BACK_Z + 0.4), Color("d8b070"), Vector3(90, 0, 0), 10)
	var arka := Props.solid(self, Vector3(1.8, 0.9, 0.8), Vector3(4.6, 0.45, BACK_Z + 1.2), Color("6a4a30"))
	if Hirdavat.acik():
		arka.get_child(0).visible = false
		Hirdavat.is_tezgahi(self, Vector3(4.6, 0, BACK_Z + 1.2))
	# Sol önde teşhir masası (laminasyon makinesi bunun üstünde durur; eskiden havadaydı)
	var tsh := Props.solid(self, Vector3(0.8, 0.06, 0.6), Vector3(-5.9, 0.86, -2.2), Color("7a5a3a"))
	if Hirdavat.acik():
		tsh.get_child(0).visible = false
		Hirdavat.teshir_masasi(self, Vector3(-5.9, 0, -2.2))
	for s in ([] if Hirdavat.acik() else [-1, 1]):
		for t in [-1, 1]:
			Props.box(self, Vector3(0.05, 0.83, 0.05), Vector3(-5.9 + s * 0.34, 0.415, -2.2 + t * 0.24), Color("4a3a2a"))
	if not Hirdavat.acik():
		Props.box(self, Vector3(0.2, 0.14, 0.16), Vector3(-6.18, 0.96, -2.4), Color("c8603a"))
		Props.box(self, Vector3(0.16, 0.1, 0.2), Vector3(-5.6, 0.94, -1.98), Color("3a7ab8"))


## Bugünkü gondol: kat tahtaları ve iki yüzde kutu ürünler (model yoksa)
func _raf_eski(r: Rect2, c: Vector3, rng: RandomNumberGenerator, box_cols: Array) -> void:
	for y in [0.35, 0.95, 1.55, 2.15]:
		Props.box(self, Vector3(r.size.x + 0.12, 0.05, r.size.y), c + Vector3(0, y, 0), Color("8d949e"))
		# İki yüzde ürünler
		for s in [-1, 1]:
			var z := r.position.y + 0.3
			while z < r.end.y - 0.3:
				var w := rng.randf_range(0.2, 0.45)
				var h := rng.randf_range(0.18, 0.42)
				Props.box(self, Vector3(0.36, h, w), Vector3(c.x + s * 0.35, y + 0.03 + h / 2.0, z + w / 2.0), box_cols[rng.randi() % box_cols.size()])
				z += w + 0.05


func _build_counter() -> void:
	if Hirdavat.acik():
		Props.solid(self, Vector3(1.0, 1.05, 3.2), COUNTER_POS + Vector3(0, 0.525, 0), Color.WHITE).get_child(0).visible = false
		var gk := Props.box(self, Vector3(0.215, 0.050, 0.004), COUNTER_POS + Vector3(-0.1235, 1.391, -1.16), Color("6ff2c8"), Vector3(0, 90, 0), 0.9)
		gk.material_override = Props.mat(Color("3fae86"), 0.8, false, "", false)
		Props.label(self, "0,00", COUNTER_POS + Vector3(-0.1262, 1.391, -1.16), 20, Color("0c2a1e"), Vector3(0, -90, 0), 0.13)
	else:
		Props.solid(self, Vector3(1.0, 1.05, 3.2), COUNTER_POS + Vector3(0, 0.525, 0), Color("7a5a3a"))
		Props.box(self, Vector3(1.1, 0.06, 3.3), COUNTER_POS + Vector3(0, 1.08, 0), Color("5a4028"))
		# Yazar kasa, çay bardağı, semaver, veresiye defteri, sabit telefon
		Props.box(self, Vector3(0.4, 0.22, 0.4), COUNTER_POS + Vector3(0.1, 1.22, -0.9), Color("3a3f48"))
		Props.box(self, Vector3(0.3, 0.12, 0.02), COUNTER_POS + Vector3(-0.05, 1.37, -0.9), Color("6ff2c8"), Vector3(0, 90, 0), 0.8)
		Props.cyl(self, 0.035, 0.09, COUNTER_POS + Vector3(-0.1, 1.155, 0.3), Color("c8603a"), Vector3.ZERO, 6, 0.028)
		Props.cyl(self, 0.14, 0.45, COUNTER_POS + Vector3(0.25, 1.33, 1.2), Color("c9ccd1"), Vector3.ZERO, 10, 0.1)
		Props.box(self, Vector3(0.3, 0.05, 0.22), COUNTER_POS + Vector3(-0.15, 1.135, -0.1), Color("2a4a8a"))
	var phone := Node3D.new()
	phone.name = "Phone"
	phone.position = COUNTER_POS + Vector3(-0.2, 1.11, 0.85)
	add_child(phone)
	if Hirdavat.acik():
		kirmizi_telefon(phone)
	else:
		Props.box(phone, Vector3(0.22, 0.08, 0.2), Vector3(0, 0.04, 0), Color("c8323a"))
		Props.box(phone, Vector3(0.26, 0.05, 0.07), Vector3(0, 0.11, 0), Color("a82a30")).name = "Ahize"
	Props.interactable(self, "phone", Vector3(0.5, 0.5, 0.5), phone.position + Vector3(0, 0.1, 0))
	cemil = Person.new({"coat": Color("7a6a50"), "pants": Color("4a4a52"), "hair": Color("d8d8d8"), "glasses": true,
		"mustache": true, "apron": Color("2f5fa8"), "skin": Color("d9a07a")})
	cemil.set_meta("spk", "SPK_CEMIL")
	cemil.position = CEMIL_POS
	cemil.rotation.y = -PI / 2.0
	add_child(cemil)
	if Hirdavat.acik():      # iki eli tezgâhta; konuşurken sağ eli serbest kalır, anlatır (kolları tezgâhın ardında kayboluyordu)
		var el := preload("res://scripts/level/el_sabit.gd").new()
		el.name = "ElTezgah"
		add_child(el)
		el.dayan(cemil, "l", COUNTER_POS + Vector3(0.46, 1.108, 0.31), Vector3(-1, 0, -0.22), 0.18, func() -> bool: return not defter.mesgul())
		el.dayan(cemil, "r", COUNTER_POS + Vector3(0.45, 1.108, -0.33), Vector3(-1, 0, 0.30), 0.22, func() -> bool: return is_instance_valid(cemil) and not cemil.talking and not defter.mesgul())
		defter = preload("res://scripts/level/veresiye.gd").kur(self, COUNTER_POS + Vector3(0.385, 1.107, 0.085), cemil)
	Props.interactable(self, "cemil", Vector3(1.4, 2.0, 1.4), COUNTER_POS + Vector3(0.4, 1.0, 0))


## Ürünler: her biri parlayan bir etiketle işaretli, alınınca kaybolur.
func _build_parts() -> void:
	for id in PARTS:
		var n := Node3D.new()
		n.position = PARTS[id]
		add_child(n)
		var kay := Hirdavat.parca(n, id) if Hirdavat.acik() else Vector3.ZERO
		match ("" if Hirdavat.acik() else id):
			"capacitor":
				Props.cyl(n, 0.06, 0.16, Vector3.ZERO, Color("2f5fa8"), Vector3.ZERO, 10)
				Props.cyl(n, 0.061, 0.02, Vector3(0, 0.07, 0), Color("c9ccd1"), Vector3.ZERO, 10)
				Props.label(n, "1453\nµF", Vector3(-0.065, 0, 0), 16, Color.WHITE, Vector3(0, -90, 0), 0.1)     # kutudan taşmasın
			"antenna":
				Props.cyl(n, 0.02, 1.1, Vector3.ZERO, Color("c9ccd1"), Vector3(0, 0, 90), 5)
				for k in 4:
					Props.cyl(n, 0.012, 0.5 - k * 0.08, Vector3(-0.4 + k * 0.25, 0, 0), Color("c9ccd1"), Vector3(90, 0, 0), 4)
			"glass":
				var g := Props.box(n, Vector3(0.05, 0.3, 0.5), Vector3.ZERO, Color("bfe0f0"))
				g.material_override = Props.mat(Color(0.75, 0.9, 1.0, 0.6), 0.3, true, "", false)
			"tape":
				# Çanta masanın üstünde (yarısı masanın içindeydi), son rulo çantanın üstünde
				Props.box(n, Vector3(0.6, 0.3, 0.4), Vector3(0, 0.1, 0), Color("6a6e76"))
				Props.label(n, tr("UI_SIGN8_SEALCASE"), Vector3(0, 0.1, 0.205), 16, Color("ff5a4a"), Vector3.ZERO, 0.55)
				Props.cyl(n, 0.1, 0.07, Vector3(0.1, 0.285, 0), Color("c98a3a"), Vector3.ZERO, 12)
				Props.cyl(n, 0.05, 0.072, Vector3(0.1, 0.285, 0), Color("8a6440"), Vector3.ZERO, 10)
			"cutter":
				for s in [-1, 1]:
					Props.cyl(n, 0.02, 0.6, Vector3(0, 0, s * 0.04), Color("c8323a"), Vector3(0, 0, 90 + s * 5), 5)
				Props.box(n, Vector3(0.12, 0.04, 0.06), Vector3(-0.34, 0, 0), Color("8d949e"))
			"laminator":
				Props.box(n, Vector3(0.45, 0.12, 0.25), Vector3.ZERO, Color("e8e0cc"))
				Props.box(n, Vector3(0.3, 0.01, 0.02), Vector3(0, 0.02, 0.13), Color("1a1e28"))
				Props.box(n, Vector3(0.04, 0.02, 0.02), Vector3(0.18, 0.07, 0.08), Color("6ff2c8"), Vector3.ZERO, 1.2)
			"raincoat":
				Props.cyl(n, 0.015, 0.7, Vector3(0, 0.4, 0), Color("3a3f48"), Vector3(0, 0, 90), 4)
				Props.box(n, Vector3(0.5, 1.0, 0.18), Vector3(0, -0.15, 0), Color("6a6e76"))
		var mark := Props.ring(n, 0.12, 0.16, Vector3(0, 0.3, 0) + kay, Color("ffd060"), Vector3(90, 0, 0), 1.2)
		mark.name = "Marker"
		Props.interactable(n, "part:" + id, Vector3(0.8, 0.8, 0.8), Vector3.ZERO)
		part_nodes[id] = n


func take_part(id: String) -> void:
	if part_nodes.has(id):
		var n: Node3D = part_nodes[id]
		part_nodes.erase(id)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
		tw.tween_callback(n.queue_free)


func hide_part(id: String) -> void:
	if part_nodes.has(id):
		var n: Node3D = part_nodes[id]
		if n.has_meta("sabit"):      # yağmurluksuz askı, bantsız çanta da kalkar
			(n.get_meta("sabit") as Node3D).queue_free()
		n.queue_free()
		part_nodes.erase(id)


## Parça ele alınırken: altın işaret halkası ve etkileşim kutusu dükkânda biter (halka elde de parlıyordu)
func bare_part(n: Node3D) -> void:
	Hirdavat.fisten_cek(n)
	for c in n.get_children():
		if c.name == "Marker" or str(c.name).begins_with("Interact"):
			n.remove_child(c)
			c.queue_free()


## Ajanların görüşünü raflar keser mi? (2B doğru parçası – dikdörtgen kesişimi)
static func blocked(a: Vector3, b: Vector3) -> bool:
	for r in SHELVES:
		var rect: Rect2 = r
		var steps := 12
		for i in range(1, steps):
			var t := float(i) / steps
			var p := Vector2(lerpf(a.x, b.x, t), lerpf(a.z, b.z, t))
			if rect.has_point(p):
				return true
	return false


# ---------------------------------------------------------------- ajanların yolu (v0.91)

## Yürünemeyen yerler (x, z): raflar (tahtalar ve ürünler 6 cm taşar), tezgâh ve arkası (Cemil'in yeri, sağ duvara
## kadar), arka masa, arka duvar boyunca askı ve makaralar, yan duvarlar, vitrin (önündeki süpürge ve kovalar dahil; kapı
## aralığı x -0.94..0.94 açık), yağmurluk askısı, teşhir masası.
static func obstacles() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s: Rect2 in SHELVES:
		out.append(s.grow_individual(0.06, 0.0, 0.06, 0.0))
	var cx := COUNTER_POS.x - 0.55
	out.append(Rect2(cx, COUNTER_POS.z - 1.65, HALF_W - cx, 3.3))
	out.append(Rect2(3.7, BACK_Z + 0.8, 1.8, 0.8))
	out.append(Rect2(-HALF_W, BACK_Z - 0.15, HALF_W * 2.0, 0.7))
	out.append(Rect2(-HALF_W - 0.15, BACK_Z - 0.15, 0.3, -BACK_Z + 0.3))
	out.append(Rect2(HALF_W - 0.15, BACK_Z - 0.15, 0.3, -BACK_Z + 0.3))
	out.append(Rect2(-HALF_W, DOOR_Z - 0.8, HALF_W - 0.94, 0.95))
	out.append(Rect2(0.94, DOOR_Z - 0.8, HALF_W - 0.94, 0.95))
	out.append(Rect2(-HALF_W, -5.15, 0.75, 0.3))
	out.append(Rect2(-6.3, -2.5, 0.8, 0.6))
	return out


## a→b yürünebilir mi (RectNav.clear, mağazanın engelleriyle)
static func walk_clear(a: Vector2, b: Vector2, obs: Array[Rect2], r := BODY_R) -> bool:
	return RectNav.clear(a, b, obs, r)


## from'dan to'ya reyonların, tezgâhın çevresinden dolanan yol (son nokta to; from dahil değil; RectNav.path)
static func path(from: Vector3, to: Vector3) -> Array[Vector3]:
	return RectNav.path(Vector3(from.x, 0.0, from.z), Vector3(to.x, 0.0, to.z), obstacles(), BODY_R)


## Bu nokta bir engelin içinde mi (r metre payla): testte ajanın rafa girdiğini yakalar
static func in_obstacle(p: Vector3, r := 0.2) -> bool:
	return RectNav.inside(p, obstacles(), r)

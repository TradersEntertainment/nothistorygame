extends Node3D
## F3 LAĞIM KİTİ: 10L tüneli, 21o Osmanlı lağımı ve 21 karşı lağımı aynı parçalardan kurulur.
## Parçalar docs/_ajan/blender/lagim/ (kit.py, yerler.py) ile üretilir → assets/models/g/lagim3/*.res; doku dizisi
## assets/textures/lagim/. Tek malzeme (scripts/shaders/lagim.gdshader). Çarpışma bölüm betiğinde kalır (kati()).
## Işık: gerçek OmniLight'lar doğrudan ışığı verir; aynı lambaların kilden sekmesi gölgelendiricide hesaplanır (lmb/lmr).
##
##   var lk := Lagim.new(); add_child(lk)
##   Lagim.koy(ust, "dilim_a", yer)        parça örneği
##   lk.mum_ekle(ust, yer, …)              alevi ve ışığı olan mum; lk.oran bütün mumların gücü (10L mum göstergesi)

const YOL := "res://assets/models/g/lagim3/%s.res"
const RENK := "res://assets/textures/lagim/lagim_renk.webp"
const NRK := "res://assets/textures/lagim/lagim_nrk.webp"
const GOLGE := preload("res://scripts/shaders/lagim.gdshader")
const KUCUK := Vector3(0.957, 0.917, 1.25)      # 21/21o kesiti (2,2 × 2,2; dilim 2,5 m)
const DILIM := ["dilim_a", "dilim_c", "dilim_b", "dilim_e", "dilim_d"]
const SICAK := Color("ffb468")
const ENCOK := 8

static var _mal: ShaderMaterial
static var _aglar := {}

var oran := 1.0                 # mum göstergesi: 1 dolu, 0 bitti
var lambalar: Array = []        # {n: Node3D (alev), isik: OmniLight3D ya da null, guc, sekme, faz, mumlu}
var gun: Array = []             # {yer, guc, renk, yari}: kuyudan sızan gün ışığının sekmesi
var _t := 0.0


## Kit eksiksiz mi (değilse bölüm eski kaba görünüşünü kurar)
static func var_mi() -> bool:
	return ResourceLoader.exists(YOL % "dilim_a") and ResourceLoader.exists(RENK) and ResourceLoader.exists(NRK)


static func malzeme() -> ShaderMaterial:
	if _mal == null:
		_mal = ShaderMaterial.new()
		_mal.shader = GOLGE
		_mal.set_shader_parameter("renk", load(RENK))
		_mal.set_shader_parameter("nrk", load(NRK))
	return _mal


static func ag(ad: String) -> Mesh:
	if not _aglar.has(ad):
		var yol := YOL % ad
		_aglar[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _aglar[ad]


static func koy(ust: Node3D, ad: String, yer := Vector3.ZERO, olcek := Vector3.ONE, don := Vector3.ZERO, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = ag(ad)
	mi.material_override = malzeme()
	mi.position = yer
	mi.rotation = don
	mi.scale = olcek
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi


## Görünmeyen çarpışma kutusu (ölçü ve yer eski kutuyla aynı)
static func kati(ust: Node3D, boy: Vector3, yer: Vector3) -> StaticBody3D:
	var g := StaticBody3D.new()
	g.position = yer
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = boy
	s.shape = b
	g.add_child(s)
	ust.add_child(g)
	return g


## Tünel dilimi: i sırası, z0 başlangıcı (dilim −z'ye uzanır). Beş biçim, bir de aynası: tekrar on dilimde bir
static func dilim(ust: Node3D, i: int, z0: float, kucuk := false) -> MeshInstance3D:
	var o := KUCUK if kucuk else Vector3.ONE
	if (i / DILIM.size()) % 2 == 1:
		o.x = -o.x
	return koy(ust, DILIM[posmod(i, DILIM.size())], Vector3(0, 0, z0), o, Vector3.ZERO, false)


## Destek çerçevesi: kök yerde (scale.y ile kalkar), sol ve sağ dikme ile başlık ayrı gövde. yeni: taze kesilmiş, talaşlı
static func destek(ust: Node3D, i: int, z: float, yeni: bool, kucuk := false) -> Node3D:
	var k := Node3D.new()
	k.position = Vector3(0, 0, z)
	if kucuk:
		k.scale = Vector3(KUCUK.x, KUCUK.y, 1.0)
	ust.add_child(k)
	var ad := "destek_yeni" if yeni else "destek_eski"
	if i % 2 == 1:
		ad += "2"
	var ayna := Vector3(-1, 1, 1) if (i / 2) % 2 == 1 else Vector3.ONE
	for b in ["_sol", "_sag", "_ust"]:
		koy(k, ad + b, Vector3.ZERO, ayna)
	if yeni:
		koy(k, ad + "_talas", Vector3.ZERO, ayna, Vector3.ZERO, false)
	return k


# ------------------------------------------------------------------ mumlar

## Alevi (Flame), ışığı ve sekmesi olan mum. guc: OmniLight gücü (0: yalnız alev ve sekme) · sekme: kilden dönen pay
func mum_ekle(ust: Node3D, alev: Vector3, guc := 1.0, menzil := 5.0, sekme := 0.05, golge := false, boy := 0.055, mumlu := true, isik_kay := Vector3.ZERO) -> Dictionary:
	var f := Flame.add(ust, alev, boy * 0.46, boy)
	var l: OmniLight3D = null
	if guc > 0.0:
		l = OmniLight3D.new()
		l.light_color = SICAK
		l.omni_range = menzil
		l.omni_attenuation = 1.7
		l.light_specular = 0.6
		l.set_meta("is_menzil", menzil)        # isik.gd içeride menzili büyütmesin: mum havuzu dar kalır, ek geçiş az parçaya düşer
		l.shadow_enabled = golge
		l.shadow_bias = 0.03
		l.shadow_normal_bias = 1.0
		l.shadow_blur = 1.6
		l.position = alev + Vector3(0, boy * 0.6, 0) + isik_kay
		ust.add_child(l)
	var d := {"n": f if f is Node3D else ust, "yer": alev, "ust": ust, "isik": l, "guc": guc, "sekme": sekme, "faz": lambalar.size() * 2.37, "mumlu": mumlu, "yari": 1.5}
	lambalar.append(d)
	return d


func mum_sil(d: Dictionary) -> void:
	lambalar.erase(d)
	if is_instance_valid(d["isik"]):
		(d["isik"] as Node).queue_free()
	if is_instance_valid(d["n"]) and d["n"] != d["ust"]:
		(d["n"] as Node).queue_free()


static func titrek(t: float, faz: float) -> float:
	return 1.0 + 0.05 * sin(t * 9.1 + faz) + 0.035 * sin(t * 15.7 + faz * 2.1) + 0.05 * sin(t * 2.3 + faz * 0.7)


func yuz_yeri(z: float) -> void:
	malzeme().set_shader_parameter("yuz_z", z)


func catlak(oran_: float, z := 0.0, boy := 1.6) -> void:
	malzeme().set_shader_parameter("catlak", oran_)
	malzeme().set_shader_parameter("catlak_yer", Vector4(0.12, 2.4, z, boy))


func _exit_tree() -> void:
	if _mal:
		_mal.set_shader_parameter("lmn", 0)
		_mal.set_shader_parameter("yuz_z", -1000.0)
		_mal.set_shader_parameter("catlak", 0.0)


func _process(dt: float) -> void:
	_t += dt
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam else Vector3.ZERO
	var l: Array = []
	for d: Dictionary in lambalar:
		if not is_instance_valid(d["ust"]) or not (d["ust"] as Node3D).is_visible_in_tree():
			continue
		var k := titrek(_t, d["faz"]) * ((0.35 + 0.65 * oran) if d["mumlu"] else 1.0)
		var p: Vector3 = (d["ust"] as Node3D).to_global(d["yer"]) + Vector3(0, 0.03, 0)
		if d["isik"] != null:
			(d["isik"] as OmniLight3D).light_energy = d["guc"] * k
		l.append([kp.distance_squared_to(p), p, d["sekme"] * k, SICAK, d["yari"]])
	for g: Dictionary in gun:
		l.append([kp.distance_squared_to(g["yer"]), g["yer"], g["guc"], g["renk"], g["yari"]])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var pb := PackedVector4Array()
	var rb := PackedVector4Array()
	pb.resize(ENCOK)
	rb.resize(ENCOK)
	for i in mini(l.size(), ENCOK):
		var a: Array = l[i]
		var c := (a[3] as Color).srgb_to_linear()
		pb[i] = Vector4(a[1].x, a[1].y, a[1].z, a[2])
		rb[i] = Vector4(c.r, c.g, c.b, a[4])
	var m := malzeme()
	m.set_shader_parameter("lmb", pb)
	m.set_shader_parameter("lmr", rb)
	m.set_shader_parameter("lmn", mini(l.size(), ENCOK))


# ------------------------------------------------------------------ 10L (Tolga'nın lağımı)

var _yuzler: Array = []
var mumsuz := 6                 # bu sıradan sonraki desteklere mum konmaz (10L: karşı odanın ışığı öne çıksın)

## Kazı yüzü: iki biçim (her ilerlemede öteki), sol duvarında kil topağına saplı mum. ust taşınır, mum da onunla gider
func yuz_kur(ust: Node3D, kucuk := false) -> Dictionary:
	for ad in ["yuz_a", "yuz_b"]:
		var m := koy(ust, ad, Vector3.ZERO, Vector3(KUCUK.x, KUCUK.y, 1.0) if kucuk else Vector3.ONE, Vector3.ZERO, false)
		m.visible = ad == "yuz_a"
		_yuzler.append(m)
	var y := Vector3(-1.10, 1.36, 0.66)
	koy(ust, "mum_kil", y)
	return mum_ekle(ust, y + Vector3(0.075, 0.125, 0.0), 0.55, 4.2, 0.012, true)


## Destek; çift sıradakilerin dikmesinde mumluk (sol, sağ diye değişir). Mum çerçeveyle birlikte kalkar
func destek_kur(ust: Node3D, i: int, z: float, yeni: bool, kucuk := false) -> Node3D:
	var d := destek(ust, i, z, yeni, kucuk)
	if i % 2 == 0 and i > 0 and i < mumsuz:
		var sx := -1.0 if (i / 2) % 2 == 0 else 1.0
		koy(d, "mum_civi", Vector3(sx * 0.955, 1.62, 0.02), Vector3.ONE, Vector3(0, -sx * PI * 0.5, 0))
		mum_ekle(d, Vector3(sx * 0.85, 1.762, 0.02), 0.42, 4.0, 0.022)
	return d


func on_l_guncelle(b: Node3D) -> void:
	oran = clampf(b._candle / b.CANDLE, 0.0, 1.0)
	var f: Node3D = b._face
	yuz_yeri(f.global_position.z + 0.2 if f.visible else -1000.0)
	for i in _yuzler.size():
		(_yuzler[i] as Node3D).visible = i == b._progress % 2
	b._lamp.light_energy *= 0.16


# ------------------------------------------------------------------ hava: hüzme ve toz

const HAVA := preload("res://scripts/shaders/lagim_hava.gdshader")

static func _hava(kip: int, a: Vector3, b: Vector3, en: Vector2, renk: Color, guc: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HAVA
	m.set_shader_parameter("kip", kip)
	m.set_shader_parameter("a", a)
	m.set_shader_parameter("b", b)
	m.set_shader_parameter("en", en)
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("guc", guc)
	return m


## Tozlu havada görünen ışık hüzmesi: tek levha + toz çoklu ağı (2 çizim)
static func huzme(ust: Node3D, a: Vector3, b: Vector3, en: Vector2, renk: Color, guc: float, toz := 90, toz_guc := 0.8) -> void:
	var kutu := AABB(a, Vector3.ZERO).expand(b).grow(en.y)
	var q := QuadMesh.new()
	q.subdivide_depth = 6
	if guc > 0.0:
		var l := MeshInstance3D.new()
		l.mesh = q
		l.material_override = _hava(0, a, b, en, renk, guc)
		l.custom_aabb = kutu
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ust.add_child(l)
	if toz > 0:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = QuadMesh.new()
		mm.instance_count = toz
		for i in toz:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		var t := MultiMeshInstance3D.new()
		t.multimesh = mm
		t.material_override = _hava(1, a, b, en * 0.95, renk, toz_guc)
		t.custom_aabb = kutu
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ust.add_child(t)


const GOK := Color("cfe0f2")

## 10L giriş kuyusu: ahşap kaplı kuyu, merdiven, makara ve sepet; yukarıdan çapraz inen soğuk gün ışığı
func kuyu_kur(ust: Node3D) -> void:
	koy(ust, "kuyu", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	koy(ust, "merdiven", Vector3(0.90, 0.0, 1.78))
	koy(ust, "makara", Vector3(-0.72, 0.0, 1.10))
	koy(ust, "aletler", Vector3(0.98, 0.0, 0.42))
	var gk := MeshInstance3D.new()          # kuyu ağzındaki gök
	var pm := PlaneMesh.new()
	pm.size = Vector2(9, 9)
	pm.flip_faces = true
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color("c4d4e4")
	gm.disable_fog = true
	pm.material = gm
	gk.mesh = pm
	gk.position = Vector3(0, 8.5, 1.4)
	gk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(gk)
	var g := SpotLight3D.new()
	g.position = Vector3(-1.05, 7.2, 1.95)
	g.look_at_from_position(g.position, Vector3(0.62, 0.0, 0.55))
	g.light_color = Color("b8d4ff")
	g.light_energy = 11.0
	g.spot_range = 10.0
	g.spot_angle = 15.0
	g.spot_attenuation = 0.4
	g.spot_angle_attenuation = 0.7
	g.shadow_enabled = true
	g.shadow_bias = 0.15
	g.shadow_normal_bias = 2.5
	g.shadow_blur = 2.0
	ust.add_child(g)
	huzme(ust, Vector3(-0.62, 5.4, 1.70), Vector3(0.62, 0.0, 0.55), Vector2(0.42, 0.62), Color("a8c8f4"), 0.55, 110, 0.8)
	gun.append({"yer": Vector3(0.45, 0.5, 0.8), "guc": 0.12, "renk": Color("b4ccf0"), "yari": 1.9})
	gun.append({"yer": Vector3(0.0, 4.4, 1.4), "guc": 0.16, "renk": Color("bcd2f0"), "yari": 1.6})


## Tünel havası: sis incelir (yüzün ışığı uzaktan seçilsin), kapkara yerine koyu soğuk kahve
func ortam(e: Environment) -> void:
	e.background_color = Color("0b0a0a")
	e.fog_density = 0.02
	e.fog_light_color = Color("1c1814")


# ------------------------------------------------------------------ karşı oda ve sofra (10L)

var _karsi: Node3D

func _asma(ust: Node3D, yer: Vector3, guc: float, menzil: float, sekme: float, golge: bool) -> void:
	koy(ust, "asma_kandil", yer)
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0
		var p := yer + Vector3(cos(a) * 0.140, -0.590, sin(a) * 0.140)
		if i == 0:
			mum_ekle(ust, p, guc, menzil, sekme, golge, 0.045, false, Vector3(-cos(a) * 0.14, -0.16, -sin(a) * 0.14))
		else:
			Flame.add(ust, p, 0.020, 0.042)


## Yağ kandili: kök tablanın üstü; don: burnun yönü
func kandil_koy(ust: Node3D, yer: Vector3, don: float, guc: float, menzil: float, sekme: float, golge := false, mumlu := false) -> Dictionary:
	koy(ust, "kandil", yer, Vector3.ONE, Vector3(0, don, 0))
	return mum_ekle(ust, yer + Vector3(0.100, 0.044, 0).rotated(Vector3.UP, don), guc, menzil, sekme, golge, 0.042, mumlu)


func karsi_kur(ust: Node3D, ch: Vector3) -> void:
	_karsi = Node3D.new()
	_karsi.position = ch
	ust.add_child(_karsi)
	koy(_karsi, "karsi", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	koy(_karsi, "karsi_esya")
	_asma(_karsi, Vector3(-0.42, 2.53, 0.18), 0.42, 5.0, 0.009, true)
	var m := Vector3(-1.62, 0.742, 0.02)
	kandil_koy(_karsi, m + Vector3(0.12, 0, -0.17).rotated(Vector3.UP, deg_to_rad(58)), 2.2, 0.24, 2.6, 0.008)
	kandil_koy(_karsi, Vector3(1.98, 1.695, -0.62), 2.6, 0.20, 2.6, 0.007)
	_karsi.visible = false


func karsi_ac() -> void:
	_karsi.visible = true


func sofra_kur(ust: Node3D, yer: Vector3) -> void:
	for d: Dictionary in lambalar:        # aynı anda tek gölgeli lamba (her biri bütün odayı bir kez daha çizdirir)
		if d["isik"] != null:
			(d["isik"] as OmniLight3D).shadow_enabled = false
	koy(ust, "sofra", yer)
	mum_ekle(ust, yer + Vector3(0, 0.162, -0.05), 0.30, 2.6, 0.008, true, 0.05, false)

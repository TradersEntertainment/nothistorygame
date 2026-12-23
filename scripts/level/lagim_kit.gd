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
const ALEV := preload("res://scripts/shaders/lagim_alev.gdshader")
const KUCUK := Vector3(0.957, 0.917, 1.25)      # 21/21o kesiti (2,2 × 2,2; dilim 2,5 m)
const DILIM := ["dilim_a", "dilim_c", "dilim_b", "dilim_e", "dilim_d"]
const SICAK := Color("ffb468")
const ENCOK := 8
const TOPRAK := 1 << 15        # takımın ağları ayrı ışık katmanında: kişilere vuran dolgu duvarı yıkamaz
const GOLGELI := 1 << 14       # takımdan yalnız bunlar mum gölgesi düşürür (sofra, masa): gölge geçişi bütün odayı yeniden çizmez
const KISILER := 0xFFFFF ^ (TOPRAK | GOLGELI)

static var _mal: ShaderMaterial
static var _yanik_mal: ShaderMaterial
static var _aglar := {}
static var _alev_mal: ShaderMaterial
static var _alev_ag: QuadMesh

var oran := 1.0                 # mum göstergesi: 1 dolu, 0 bitti
var lambalar: Array = []        # {n: Node3D (alev), isik: OmniLight3D ya da null, guc, sekme, faz, mumlu}
var el := {}                    # oyuncunun elindeki mumun sekmesi: {yer, guc}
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
	mi.layers = TOPRAK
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

## Mum alevi: tek çizim (alev ve parıltısı). boy: alevin boyu, yer: fitilin dibi
static func alev(ust: Node3D, yer: Vector3, boy: float) -> MeshInstance3D:
	if _alev_mal == null:
		_alev_mal = ShaderMaterial.new()
		_alev_mal.shader = ALEV
		_alev_ag = QuadMesh.new()
	var m := MeshInstance3D.new()
	m.name = "Alev"
	m.mesh = _alev_ag
	m.material_override = _alev_mal
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = yer
	m.scale = Vector3.ONE * boy
	m.extra_cull_margin = 0.25
	m.set_meta("flame", true)
	ust.add_child(m)
	return m


## Alevi, ışığı ve sekmesi olan mum. guc: OmniLight gücü (0: yalnız alev ve sekme) · sekme: kilden dönen pay
func mum_ekle(ust: Node3D, yer: Vector3, guc := 1.0, menzil := 5.0, sekme := 0.05, golge := false, boy := 0.055, mumlu := true, isik_kay := Vector3.ZERO) -> Dictionary:
	var f := alev(ust, yer, boy)
	var l: OmniLight3D = null
	if guc > 0.0:
		l = OmniLight3D.new()
		l.light_color = SICAK
		l.omni_range = menzil
		l.omni_attenuation = 1.7
		l.light_specular = 0.6
		l.set_meta("is_menzil", menzil)        # isik.gd içeride menzili büyütmesin: mum havuzu dar kalır, ek geçiş az parçaya düşer
		l.shadow_enabled = golge
		l.shadow_caster_mask = GOLGELI
		l.shadow_bias = 0.03
		l.shadow_normal_bias = 1.0
		l.shadow_blur = 1.6
		l.position = yer + Vector3(0, boy * 0.6, 0) + isik_kay
		ust.add_child(l)
	var d := {"n": f, "yer": yer, "ust": ust, "isik": l, "guc": guc, "sekme": sekme, "faz": lambalar.size() * 2.37, "mumlu": mumlu, "yari": 1.5, "hale": 0.42}
	lambalar.append(d)
	return d


## Mumun yalnız kişilere ve eşyaya vuran payı (duvar bunu almaz): yüzler, omuzlar okunsun, duvardaki havuz dar kalsın
func kisi_isigi(ust: Node3D, yer: Vector3, guc: float, menzil: float, renk := SICAK) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	l.omni_attenuation = 1.1
	l.light_specular = 0.5
	l.light_cull_mask = KISILER
	l.set_meta("is_menzil", menzil)
	l.position = yer
	ust.add_child(l)
	return l


## Nöbetçi duruşu: iki er birbirinin eşi gibi dikilmesin (yer değişmez)
func nobetci(p: Node3D, sx: float) -> void:
	p.rotation.y -= sx * 0.42
	if sx > 0.0:
		p.equip("shield", Color("7a2a24"))
	else:
		p.equip("spear")


## Boşta duran adamın eli dolu olsun: Dragan kandil, Grant ölçü değneği tutar. Kandilin ışığı küçük ve dar
func durus(p: Node3D, tur: String) -> void:
	p.equip(tur)
	if tur != "lamp":
		return
	for f: Node3D in p.find_children("Flame", "Node3D", true, false):
		f.visible = false          # yuvarlak alev yerine kitin mum alevi
		alev(f.get_parent(), f.position + Vector3(0, -0.004, 0), 0.05)
	for l: OmniLight3D in p.find_children("*", "OmniLight3D", true, false):
		l.light_color = SICAK
		l.light_energy = 0.22
		l.omni_range = 2.8
		l.omni_attenuation = 1.1
		l.position += Vector3(0, 0.15, 0.16)
		l.set_meta("is_menzil", 2.8)
		l.shadow_enabled = false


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
		_mal.set_shader_parameter("yarik", Vector4.ZERO)
	_yanik_mal = null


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
		l.append([kp.distance_squared_to(p), p, d["sekme"] * k, d.get("renk", SICAK), d["yari"], d["hale"] * k])
	if not el.is_empty():
		l.append([0.0, el["yer"], el["guc"], SICAK, 1.8, 0.0])
	for g: Dictionary in gun:
		l.append([kp.distance_squared_to(g["yer"]), g["yer"], g["guc"], g["renk"], g["yari"], 0.0])
	l.sort_custom(func(a, b): return a[0] < b[0])
	var pb := PackedVector4Array()
	var rb := PackedVector4Array()
	pb.resize(ENCOK)
	rb.resize(ENCOK)
	var hb := PackedFloat32Array()
	hb.resize(ENCOK)
	for i in mini(l.size(), ENCOK):
		var a: Array = l[i]
		var c := (a[3] as Color).srgb_to_linear()
		pb[i] = Vector4(a[1].x, a[1].y, a[1].z, a[2])
		rb[i] = Vector4(c.r, c.g, c.b, a[4])
		hb[i] = a[5]
	var ay := _ayaklar(kp)
	var ayn := ay.size()
	ay.resize(ENCOK)
	for m: ShaderMaterial in [malzeme(), _yanik_mal]:
		if m == null:
			continue
		m.set_shader_parameter("lmb", pb)
		m.set_shader_parameter("lmr", rb)
		m.set_shader_parameter("lmh", hb)
		m.set_shader_parameter("ayak", ay)
		m.set_shader_parameter("ayakn", ayn)
		m.set_shader_parameter("lmn", mini(l.size(), ENCOK))


## Kameraya en yakın sekiz kişinin bastığı yer (zemindeki temas gölgesi)
func _ayaklar(kp: Vector3) -> PackedVector4Array:
	var o := PackedVector4Array()
	var l: Array = []
	for c in get_parent().get_children():
		if c is Person and (c as Person).visible:
			var u := kp.distance_squared_to((c as Person).global_position)
			if u < 196.0:
				l.append([u, (c as Person).global_position])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(l.size(), ENCOK):
		o.append(Vector4(l[i][1].x, l[i][1].y, l[i][1].z, 0.24))
	return o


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
	kisi_isigi(ust, y + Vector3(0.20, 0.25, 0.25), 0.30, 3.6)
	return mum_ekle(ust, y + Vector3(0.075, 0.125, 0.0), 0.24, 3.2, 0.0035, false, 0.055, true, Vector3(0.10, 0.02, 0.10))


## Destek; çift sıradakilerin dikmesinde mumluk (sol, sağ diye değişir). Mum çerçeveyle birlikte kalkar
func destek_kur(ust: Node3D, i: int, z: float, yeni: bool, kucuk := false) -> Node3D:
	var d := destek(ust, i, z, yeni, kucuk)
	if i % 2 == 0 and i > 0 and i < mumsuz:
		var sx := -1.0 if (i / 2) % 2 == 0 else 1.0
		koy(d, "mum_civi", Vector3(sx * 0.955, 1.62, 0.02), Vector3.ONE, Vector3(0, -sx * PI * 0.5, 0))
		mum_ekle(d, Vector3(sx * 0.85, 1.762, 0.02), 0.76, 4.8, 0.046, false, 0.055, true, Vector3(-sx * 0.22, 0.0, 0.10))
		kisi_isigi(d, Vector3(sx * 0.62, 1.86, 0.1), 0.56, 5.0)
	return d


func on_l_guncelle(b: Node3D) -> void:
	oran = clampf(b._candle / b.CANDLE, 0.0, 1.0)
	var f: Node3D = b._face
	yuz_yeri(f.global_position.z + 0.2 if f.visible else -1000.0)
	for i in _yuzler.size():
		(_yuzler[i] as Node3D).visible = i == b._progress % 2
	el = {"yer": b._lamp.global_position, "guc": 0.055 * b._lamp.light_energy}
	b._lamp.light_cull_mask = KISILER
	b._lamp.light_energy *= 0.10 if b.player.global_position.z > -0.5 or not f.visible else 0.20      # kuyuda gün ışığı egemen
	_catlak_k = move_toward(_catlak_k, clampf(b._unsupported * 0.5, 0.0, 1.0), get_process_delta_time() * 0.9)
	catlak(_catlak_k, f.global_position.z + 1.9 + b._unsupported * 0.6, 1.5 + b._unsupported * 1.0)


var _catlak_k := 0.0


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


## Kuyu ağzındaki gök levhası
func _gok(ust: Node3D, yer: Vector3) -> void:
	var gk := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9, 9)
	pm.flip_faces = true
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color("c4d4e4")
	gm.disable_fog = true
	pm.material = gm
	gk.mesh = pm
	gk.position = yer
	gk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(gk)


func _gun_isigi(ust: Node3D, a: Vector3, b: Vector3, guc: float, aci: float) -> void:
	var g := SpotLight3D.new()
	g.position = a
	g.look_at_from_position(a, b)
	g.light_color = Color("b8d4ff")
	g.light_energy = guc
	g.spot_range = 10.0
	g.spot_angle = aci
	g.spot_attenuation = 0.4
	g.spot_angle_attenuation = 0.7
	g.shadow_enabled = true
	g.shadow_bias = 0.15
	g.shadow_normal_bias = 2.5
	g.shadow_blur = 2.0
	ust.add_child(g)


## 10L giriş kuyusu: ahşap kaplı kuyu, merdiven, makara ve sepet; yukarıdan çapraz inen soğuk gün ışığı
func kuyu_kur(ust: Node3D) -> void:
	koy(ust, "kuyu", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	koy(ust, "merdiven", Vector3(0.90, 0.0, 1.78))
	koy(ust, "makara", Vector3(-0.72, 0.0, 1.10))
	koy(ust, "aletler", Vector3(0.98, 0.0, 0.42))
	_gok(ust, Vector3(0, 8.5, 1.4))
	_gun_isigi(ust, Vector3(-1.05, 7.2, 1.95), Vector3(0.62, 0.0, 0.55), 11.0, 15.0)
	huzme(ust, Vector3(-0.62, 5.4, 1.70), Vector3(0.62, 0.0, 0.55), Vector2(0.42, 0.62), Color("a8c8f4"), 0.55, 110, 0.8)
	gun.append({"yer": Vector3(0.45, 0.5, 0.8), "guc": 0.065, "renk": Color("a4c2f0"), "yari": 2.5})
	gun.append({"yer": Vector3(0.0, 4.4, 1.4), "guc": 0.085, "renk": Color("a8c6f0"), "yari": 1.6})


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
			alev(ust, p, 0.042)


## Yağ kandili: kök tablanın üstü; don: burnun yönü
func kandil_koy(ust: Node3D, yer: Vector3, don: float, guc: float, menzil: float, sekme: float, golge := false, mumlu := false) -> Dictionary:
	koy(ust, "kandil", yer, Vector3.ONE, Vector3(0, don, 0))
	return mum_ekle(ust, yer + Vector3(0.100, 0.044, 0).rotated(Vector3.UP, don), guc, menzil, sekme, golge, 0.042, mumlu)


func karsi_kur(ust: Node3D, ch: Vector3) -> void:
	_karsi = Node3D.new()
	_karsi.position = ch
	ust.add_child(_karsi)
	koy(_karsi, "karsi", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	koy(_karsi, "karsi_esya").layers = TOPRAK | GOLGELI
	_asma(_karsi, Vector3(-0.42, 2.53, 0.18), 0.90, 5.2, 0.024, true)
	var m := Vector3(-1.62, 0.742, 0.02)
	kandil_koy(_karsi, m + Vector3(0.12, 0, -0.17).rotated(Vector3.UP, deg_to_rad(58)), 2.2, 0.42, 3.4, 0.022)
	kisi_isigi(_karsi, Vector3(-1.62, 1.22, -0.35), 0.62, 3.6)       # masadaki kandil: soldan ve alttan
	kisi_isigi(_karsi, Vector3(-0.42, 2.30, -0.55), 0.34, 3.4)       # tepedeki asma kandil
	mum_ekle(_karsi, Vector3(0.42, 1.30, -3.02), 0.0, 1.0, 0.020, false, 0.045, false)["n"].visible = false      # arka geçitte görünmeyen ışık: kapı ağzı kapkara kalmaz
	kandil_koy(_karsi, Vector3(1.98, 1.695, -0.62), 2.6, 0.20, 2.6, 0.007)
	_karsi.visible = false


func karsi_ac() -> void:
	_karsi.visible = true


func sofra_kur(ust: Node3D, yer: Vector3) -> void:
	for d: Dictionary in lambalar:        # aynı anda tek gölgeli lamba (her biri bütün odayı bir kez daha çizdirir)
		if d["isik"] != null:
			(d["isik"] as OmniLight3D).shadow_enabled = false
	koy(ust, "sofra", yer).layers = TOPRAK | GOLGELI
	mum_ekle(ust, yer + Vector3(0, 0.162, -0.05), 0.30, 2.6, 0.008, true, 0.05, false)


# ------------------------------------------------------------------ çöküntü ve yıkım (üç bölüm)

## Kopan toprak keseği; boy: eski kutunun ölçüsü
static func kesek(ust: Node3D, k: int, boy: Vector3, yer: Vector3) -> MeshInstance3D:
	return koy(ust, ["kesek_a", "kesek_b", "kesek_c"][posmod(k, 3)], yer, boy, Vector3(k * 1.3, k * 2.1, k * 0.7))


## Tavan çöker: kesekler düşer, ardından yıkıntı yığını yükselir. z: yığının ucu, −z yönüne 4,5 m
func cokert(ust: Node3D, yer: Vector3, kucuk: bool, sure: float) -> void:
	var o := KUCUK if kucuk else Vector3.ONE
	var y := koy(ust, "cokuntu", yer, Vector3(o.x, 0.04, 1.0), Vector3.ZERO, false)
	y.create_tween().tween_property(y, "scale:y", o.y, maxf(sure, 0.05)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Açılan kazı yüzünün yerinde kalan kırık çerçeve
func agiz_kur(ust: Node3D, yer: Vector3, kucuk: bool) -> void:
	koy(ust, "agiz", yer, Vector3(KUCUK.x, KUCUK.y, 1.0) if kucuk else Vector3.ONE, Vector3.ZERO, false)


## Duvara saplı mum; sx: +1 sağ duvar, −1 sol
func duvar_mumu(ust: Node3D, sx: float, y: float, z: float, guc := 0.42, menzil := 4.2, sekme := 0.022, golge := false) -> Dictionary:
	kisi_isigi(ust, Vector3(sx * 0.78, y + 0.30, z + 0.15), guc * 1.4, 5.2)
	koy(ust, "mum_kil", Vector3(sx * 1.115, y, z), Vector3.ONE, Vector3(0, PI if sx > 0.0 else 0.0, 0))
	return mum_ekle(ust, Vector3(sx * 1.040, y + 0.125, z), guc, menzil, sekme, golge, 0.055, false, Vector3(-sx * 0.26, 0.06, 0.05))


## Raf üstünde yağ kandili; don: rafın baktığı yön (0: +z)
func raf_kandil(ust: Node3D, yer: Vector3, don: float, guc := 0.34, menzil := 3.4, sekme := 0.016) -> Dictionary:
	koy(ust, "raf", yer, Vector3.ONE, Vector3(0, don, 0))
	var p := yer + Vector3(0, 0, 0.075).rotated(Vector3.UP, don)
	koy(ust, "kandil", p, Vector3.ONE, Vector3(0, don - PI * 0.32, 0))
	return mum_ekle(ust, p + Vector3(0.100, 0.044, 0).rotated(Vector3.UP, don - PI * 0.32), guc, menzil, sekme, false, 0.042, false, Vector3(0, 0.05, 0.10).rotated(Vector3.UP, don))


# ------------------------------------------------------------------ 21o: Osmanlı lağımı

var _dilimler := {}

## Kuyu (z 0…3,85), direk yığını, ilk çerçeve. Tünelin dibi kapalı
func osm_kur(ust: Node3D) -> void:
	koy(ust, "kuyu_o", Vector3.ZERO, Vector3(KUCUK.x, KUCUK.y, 1.0), Vector3.ZERO, false)
	koy(ust, "merdiven", Vector3(0.42, 0.0, 3.46), Vector3(1, 0.95, 1), Vector3(0, -PI * 0.5, 0))
	koy(ust, "makara", Vector3(-0.72, 0.0, 0.92), Vector3(1, 0.917, 1))
	koy(ust, "aletler", Vector3(0.92, 0.0, 0.42))
	koy(ust, "direk_yigini", Vector3(1.0, 0.0, 2.4))
	destek(ust, 0, -0.42, false, true)
	koy(ust, "yuz_b", Vector3(0, 0, -22.45), Vector3(KUCUK.x, KUCUK.y, 1.0), Vector3.ZERO, false)
	_gok(ust, Vector3(0, 8.0, 1.9))
	# Kuyu ağzından eğik inen soğuk gün ışığı: Paşa'nın yüzünün önüne düşer; duvardaki mum yüzü sıcak yandan açar
	_gun_isigi(ust, Vector3(0.75, 7.0, 0.55), Vector3(-0.55, 0.6, 2.75), 4.6, 15.0)
	huzme(ust, Vector3(0.52, 5.2, 0.85), Vector3(-0.60, 0.0, 2.85), Vector2(0.40, 0.60), Color("a8c8f4"), 0.30, 100, 0.8)
	gun.append({"yer": Vector3(-0.4, 0.5, 2.6), "guc": 0.030, "renk": Color("a4c2f0"), "yari": 1.8})
	gun.append({"yer": Vector3(0.0, 4.2, 1.9), "guc": 0.045, "renk": Color("a8c6f0"), "yari": 1.6})
	var d := OmniLight3D.new()           # tahtalardan dönen soğuk ışık (yüzler okunsun)
	d.light_color = Color("b4ccf0")
	d.light_energy = 0.12
	d.omni_range = 3.2
	d.light_specular = 0.2
	d.set_meta("is_menzil", 3.2)
	d.position = Vector3(0.35, 1.9, 1.7)
	ust.add_child(d)
	kisi_isigi(ust, Vector3(-0.78, 1.72, 2.27), 0.36, 5.2)
	koy(ust, "mum_civi", Vector3(-1.10, 1.40, 2.12), Vector3.ONE, Vector3(0, PI * 0.5, 0))      # tahta kaplamada kil topağı değil, çakılmış demir
	mum_ekle(ust, Vector3(-0.995, 1.542, 2.12), 0.26, 3.2, 0.006, false, 0.055, false, Vector3(0.24, 0.05, 0.05))


func osm_dilim(ust: Node3D, i: int, seg: float, mumlu: bool) -> void:
	_dilimler[i] = dilim(ust, i, -seg * i, true)
	if mumlu:
		duvar_mumu(ust, 1.0, 1.495, -seg * (i + 0.5))


## Baskın: sol duvar delinir (dördüncü dilim gedikli olanla değişir), gediğin içinden meşale ışığı vurur
func gedik_ac(ust: Node3D) -> void:
	var d: MeshInstance3D = _dilimler.get(3)
	if d == null:
		return
	d.mesh = ag("dilim_gedik")
	mum_ekle(ust, d.position + Vector3(-2.35, 0.75, -1.35), 0.60, 4.0, 0.030, false, 0.07, false, Vector3(0.45, 0.35, 0.1))


## Lağımlar buluştu: çerçeve kırığı, iki yanda birer mum
func osm_agiz(ust: Node3D, z: float) -> void:
	agiz_kur(ust, Vector3(0, 0, z), true)
	duvar_mumu(ust, -1.0, 1.42, z + 1.7, 0.45, 4.0, 0.018)
	duvar_mumu(ust, 1.0, 1.40, z - 2.6, 0.30, 3.4, 0.014)


func osm_guncelle(b: Node3D) -> void:
	var f: Node3D = b.face
	yuz_yeri(f.global_position.z + 0.2 if f.visible else -1000.0)
	for i in _yuzler.size():
		(_yuzler[i] as Node3D).visible = i == b.dug % 2


# ------------------------------------------------------------------ 21: karşı lağım, Osmanlı lağımı, sorgu odası

var _cerceveler: Array = []

## Tünel z +3 … −22 (kök TUN): on dilim, 2,5 m'de bir çerçeve, dört mum; kazı yüzünün ardında barutlu Osmanlı lağımı
func karsi_lagim_kur(ust: Node3D, kok: Vector3, boy: float) -> void:
	var k := Node3D.new()
	k.position = kok
	ust.add_child(k)
	for i in 10:
		dilim(k, i, 3.0 - 2.5 * i, true)
	var i := 0
	var z := 0.0
	while z > -boy:
		_cerceveler.append(destek(k, i, z, false, true))
		z -= 2.5
		i += 1
	for j in 4:
		duvar_mumu(k, -1.0 if j % 2 == 0 else 1.0, 1.30, -1.5 - j * 4.0, 0.40, 4.0, 0.020)
	koy(k, "yuz_b", Vector3(0, 0, 2.95), Vector3(KUCUK.x, KUCUK.y, 1.0), Vector3(0, PI, 0), false)
	var ot := -boy - 3.4
	for bz: float in [2.5, 0.5, -1.5]:
		destek(k, i, ot + bz, true, true)
		i += 1
	koy(k, "yuz_a", Vector3(0, 0, ot - 2.95), Vector3(KUCUK.x, KUCUK.y, 1.0), Vector3.ZERO, false)
	koy(k, "barut", Vector3(0, 0, ot))
	raf_kandil(k, Vector3(-1.10, 1.42, ot - 0.75), PI * 0.5, 0.34, 3.2, 0.018)


func karsi_guncelle(b: Node3D) -> void:
	var f: Node3D = b._face
	yuz_yeri(f.global_position.z + 0.2 if f.visible else -1000.0)
	if b._candle_light:
		el = {"yer": b._candle_light.global_position, "guc": 0.016 * b._candle_light.light_energy}
		b._candle_light.light_energy *= 0.55
		b._candle_light.light_cull_mask = KISILER
	else:
		el = {}


## Kazma yüzü deler: vuruş yerinden yarık yayılır
func yarik_ac(yer: Vector3, sure: float) -> void:
	var t := create_tween()
	t.tween_method(func(w: float): malzeme().set_shader_parameter("yarik", Vector4(yer.x, yer.y, yer.z, w)), 0.05, 0.85, maxf(sure, 0.02)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)


## Kapatma ateşi: yüze yakın çerçeveler kömürleşir (z: dünya eşiği)
func yak(z: float) -> void:
	if _yanik_mal == null:
		_yanik_mal = malzeme().duplicate() as ShaderMaterial
		_yanik_mal.set_shader_parameter("yanik", 1.0)
	for c: Node3D in _cerceveler:
		if is_instance_valid(c) and c.global_position.z < z:
			for m in c.get_children():
				(m as MeshInstance3D).material_override = _yanik_mal


## Ateş yığını: üç kat çalı demeti ve önünde zift (kök yığının ortası)
func cali_kur(ust: Node3D) -> void:
	for k in 9:
		koy(ust, "cali", Vector3(-0.42 + (k % 3) * 0.42 + 0.05 * (k % 2), 0.20 + (k / 3) * 0.29, -0.34 + (k / 3) * 0.10 + 0.22 * (k % 3)), Vector3(1.0 + 0.08 * (k % 2), 1, 1), Vector3(k * 1.7, (k * 0.37 - 1.4) * 0.35, 0))
	koy(ust, "zift", Vector3(0, 0, 0.95), Vector3.ONE, Vector3.ZERO, false)


func mesale_kur(ust: Node3D) -> void:
	koy(ust, "mesale")
	Flame.add(ust, Vector3(0, 0.33, 0), 0.075, 0.20)


const KOZ := preload("res://scripts/shaders/lagim_koz.gdshader")

## Sorgu odası (kök CAP): kabuk, direk ve tabure, masa, mangal, duvar dipleri; döner: Kasım'ın ipleri
func sorgu_kur(ust: Node3D, kok: Vector3) -> Array[Node3D]:
	var k := Node3D.new()
	k.position = kok
	ust.add_child(k)
	koy(k, "sorgu", Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	for ad in ["sorgu_direk", "sorgu_masa", "sorgu_sol", "sorgu_sag"]:
		koy(k, ad).layers = TOPRAK | GOLGELI
	kandil_koy(k, Vector3(1.78, 0.822, 0.22), 2.4, 1.25, 6.4, 0.042, true)
	var ml: Dictionary = lambalar[-1]
	(ml["isik"] as OmniLight3D).position += Vector3(-0.22, 0.46, -0.05)
	(ml["isik"] as OmniLight3D).light_color = Color("ffcb96")
	ml["renk"] = Color("ffcfa0")
	kisi_isigi(k, Vector3(0.55, 1.55, -0.15), 0.36, 3.4, Color("ffcb96"))      # masanın mumu esirin yüzünde
	# Tavandaki demir ızgaralı havalandırma: sol önde soğuk ışık, su kâselerinin üstüne iner
	var gk := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.86, 0.80)
	pm.flip_faces = true
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color("8ea4bc")
	pm.material = gm
	gk.mesh = pm
	gk.position = Vector3(-2.26, 2.66, 1.09)
	gk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(gk)
	var g := SpotLight3D.new()
	g.position = Vector3(-2.30, 3.4, 1.35)
	g.look_at_from_position(g.position, Vector3(-2.05, 0.0, 0.55))
	g.light_color = Color("a9c6f2")
	g.light_energy = 3.2
	g.spot_range = 5.5
	g.spot_angle = 30.0
	g.spot_attenuation = 0.5
	g.spot_angle_attenuation = 2.2
	k.add_child(g)
	huzme(k, Vector3(-2.27, 2.58, 1.10), Vector3(-2.08, 0.0, 0.60), Vector2(0.34, 0.52), Color("a8c4ee"), 0.22, 46, 0.6)
	gun.append({"yer": kok + Vector3(-2.1, 0.5, 0.65), "guc": 0.060, "renk": Color("a9c2ea"), "yari": 1.7})
	kisi_isigi(k, Vector3(-2.2, 2.1, 1.0), 0.40, 3.6, Color("a9c2ea"))
	kisi_isigi(k, Vector3(0.55, 1.9, 3.1), 0.20, 4.2, Color("e8c8a4"))      # ön duvardan dönen yumuşak dolgu: sırtın kumaşı okunur
	var mg := Vector3(-2.30, 0, -0.72)
	koy(k, "mangal", mg)
	var kz := koy(k, "koz", mg, Vector3.ONE, Vector3.ZERO, false)
	var km := ShaderMaterial.new()
	km.shader = KOZ
	kz.material_override = km
	var kl := OmniLight3D.new()
	kl.light_color = Color("ff9450")
	kl.light_energy = 0.32
	kl.omni_range = 2.6
	kl.set_meta("is_menzil", 2.6)
	kl.position = mg + Vector3(0, 0.78, 0)
	k.add_child(kl)
	gun.append({"yer": kok + mg + Vector3(0, 0.6, 0), "guc": 0.020, "renk": Color("ff8a48"), "yari": 1.0})
	raf_kandil(k, Vector3(-0.62, 1.60, -3.18), 0.0, 0.30, 3.0, 0.012)
	raf_kandil(k, Vector3(-3.10, 1.52, 1.32), PI * 0.5, 0.30, 3.2, 0.024)
	el = {}
	var ip := koy(k, "bag_ip", Vector3(-0.6, 0.93, -1.04), Vector3(1.0, 1.0, 1.10))
	return [ip]


## Yer altına inildi: surun ve ordugâhın görünmeyen parçaları çizilmesin
func yer_alti(b: Node3D) -> void:
	b.walls.visible = false

class_name SkyBody
extends Node3D
## Gökteki güneş ya da ay: bağlı olduğu DirectionalLight3D'nin geldiği yönde, kameradan hep aynı uzaklıkta
## (sonsuzda gibi) durur; sisten etkilenmez, halesiyle parlar. Işık döndürülürse (12B gün batımı) o da iner.
## Rengi ışığın renginden gelir (gün batımında turuncuya döner).

var light: DirectionalLight3D
var is_moon := false
var dist := 700.0
var _core: MeshInstance3D
var _halos: Array[MeshInstance3D] = []
var _core_mat: StandardMaterial3D
var _halo_mats: Array[StandardMaterial3D] = []
var _spot_mat: StandardMaterial3D
var _eclipse := 0.0   # 0: dolunay, 1: tam tutulma (bakır kırmızısı "kanlı ay")


## Işığa bağlı bir güneş/ay ekler. size: çekirdek yarıçapı (metre, 700 m uzaklıkta).
static func attach(parent: Node3D, l: DirectionalLight3D, moon := false) -> SkyBody:
	var b := SkyBody.new()
	b.light = l
	b.is_moon = moon
	parent.add_child(b)
	return b


## ASCI 44: yumuşak hale ve gerçek ay yüzü. Hale eskiden iç içe üç yarı saydam küreydi: gökte keskin kenarlı üç halka
## (24o tutulması, bütün gece sahneleri); ayın yüzü üç gri nokta, tutulma bütün diskin birden kızarmasıydı. Şimdi hale tek
## yüzey (uzaklıkla sönen), ayda denizler, ışınlı krater, kenar kararması; tutulmada yerin gölgesi diskin üstünden kayar.
## GDERI_AY0=1: eskisi
static var AY0 := OS.has_environment("GDERI_AY0")
const HALE := 7.0      # hale yarıçapı / çekirdek yarıçapı
var _ay_mat: ShaderMaterial
var _hale_mat: ShaderMaterial
var _hale: MeshInstance3D

const AY_KOD := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, ambient_light_disabled;
// SkyBody: ay yüzü
uniform float tutulma = 0.0;
varying vec3 yer;
float h3(vec3 p) { p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float gur(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return gur(p) * 0.5 + gur(p * 2.1) * 0.27 + gur(p * 4.3) * 0.15 + gur(p * 8.7) * 0.08; }
float leke(vec2 p, vec2 m, vec2 b, float n) { return 1.0 - smoothstep(0.62, 1.12, length((p - m) / b) + n); }
void vertex() { yer = normalize(VERTEX); }
void fragment() {
	vec3 n = normalize(yer);
	vec2 p = vec2(-n.x, n.y);                       // kameraya bakan yüz: yerel -Z
	float g = fbm(n * 3.1 + 4.0);
	float s = (g - 0.5) * 1.1;
	float d = leke(p, vec2(-0.30, 0.42), vec2(0.36, 0.30), s);
	d = max(d, leke(p, vec2(0.20, 0.42), vec2(0.22, 0.20), s) * 0.95);
	d = max(d, leke(p, vec2(0.36, 0.14), vec2(0.28, 0.20), s));
	d = max(d, leke(p, vec2(0.72, 0.27), vec2(0.11, 0.14), s * 0.6) * 0.9);
	d = max(d, leke(p, vec2(-0.62, 0.10), vec2(0.27, 0.50), s) * 0.85);
	d = max(d, leke(p, vec2(-0.20, -0.30), vec2(0.27, 0.22), s) * 0.7);
	d = max(d, leke(p, vec2(-0.55, -0.36), vec2(0.14, 0.14), s) * 0.8);
	d = max(d, leke(p, vec2(0.56, -0.08), vec2(0.18, 0.20), s) * 0.75);
	vec3 c = mix(vec3(0.96, 0.93, 0.84), vec3(0.55, 0.56, 0.55), d * 0.78);
	c *= 0.86 + 0.28 * fbm(n * 11.0);
	vec2 t = p - vec2(-0.10, -0.68);                // Tycho ve ışınları
	float a = atan(t.y, t.x);
	c += vec3(0.16, 0.15, 0.13) * exp(-length(t) * 3.2) * (0.35 + 0.65 * smoothstep(0.3, 0.9, gur(vec3(a * 3.5, 2.0, 7.0))));
	c += vec3(0.12) * exp(-dot(t, t) * 420.0) + vec3(0.10) * exp(-dot(p - vec2(-0.33, 0.15), p - vec2(-0.33, 0.15)) * 260.0);
	float kenar = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.55, kenar));
	// yerin gölgesi: yarıçapı 2,6 ay; soldan girer, tam tutulmada disk bakır rengi, gölgenin kenarına yakın yer açık
	vec2 gm = mix(vec2(-3.45, 1.35), vec2(-0.42, 0.20), tutulma);
	float ic = 2.6 - length(p - gm);
	float golge = smoothstep(-0.06, 0.26, ic);
	vec3 bakir = c * mix(vec3(0.86, 0.36, 0.20), vec3(0.34, 0.09, 0.05), smoothstep(0.3, 2.3, ic));
	c = pow(c, vec3(1.45));
	c = mix(c * 0.86, bakir * 0.8, golge);
	ALBEDO = c;
}
"""
const HALE_KOD := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;
// SkyBody: hale
uniform vec4 renk : source_color = vec4(1.0);
uniform float guc = 1.0;
uniform float oran = 7.0;
void fragment() {
	float d = length(UV * 2.0 - 1.0) * oran;        // çekirdek yarıçapı biriminde
	float a = 0.34 * exp(-max(d - 1.0, 0.0) * 1.9) + 0.15 * exp(-max(d - 1.0, 0.0) * 0.62);
	a *= 1.0 - smoothstep(oran * 0.55, oran, d);
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = renk.rgb;
	ALPHA = clamp(a * guc + (n - 0.5) / 160.0 * step(0.004, a), 0.0, 1.0);
}
"""
static var _sh := {}


static func _golgelendirici(kod: String) -> ShaderMaterial:
	if not _sh.has(kod):
		var sh := Shader.new()
		sh.code = kod
		_sh[kod] = sh
	var m := ShaderMaterial.new()
	m.shader = _sh[kod]
	return m


## GERÇEK EVRE: 1453'ün geceleri belli. Bölümün gününe ve saatine göre (acikdunya/gok_takvimi.gd BOLUM) ayın aydınlık yüzü
## o geceki kadardır, o saatte batmış ya da doğmamışsa disk çizilmez (ışığın yönü ve gücü değişmez). Son hücum gecesinde
## (29 Mayıs: yarıma inmiş, küçülen ay) gökte dolunay duruyordu. Sahnenin saati açılışından ayrıysa GECE yazar; günü
## bilinmeyen ya da gündüz görünen sahnede (düş, düğün) ay olduğu gibi kalır.
const TAKVIM := "res://scripts/acikdunya/gok_takvimi.gd"
const GOK := "res://scripts/acikdunya/gun_gok.gd"
const GECE := {"0": [29, 5, 1.5], "22": [18, 5, 3.0], "39o": [29, 5, 21.5]}
var _evre := {}               # boş: dolunay. {"batik": bool, "c": ay-güneş açısının kosinüsü, "s": sinüsü, "yan": güneşin ekrandaki yanı}


static func evre_hesapla(bolum: String) -> Dictionary:
	var tk: GDScript = load(TAKVIM)
	var v: Array = tk.call("bolum_vakti", bolum)
	if GECE.has(bolum):
		v = [tk.call("satir_gunu", GECE[bolum]), float(GECE[bolum][2])]
	if v.is_empty():
		return {}
	var g: Dictionary = tk.call("gok", int(v[0]), float(v[1]))
	if float(g["gunes_y"]) > -3.0 or float(g["evre"]) > 0.985:
		return {}
	var a: Vector3 = g["ay"]
	var c := clampf(a.dot(g["gunes"]), -1.0, 1.0)
	var t: Vector3 = ((g["gunes"] as Vector3) - a * c).normalized()
	var sag := a.cross(Vector3.UP).normalized()
	return {"batik": float(g["ay_y"]) < -2.0, "c": c, "s": sqrt(1.0 - c * c), "yan": Vector2(t.dot(sag), t.dot(sag.cross(a)))}


func _evre_bul() -> void:
	if not is_moon or light == null or light.has_meta("sky_body_only"):      # açık dünyanın ayını gun_gok.gd sürer
		return
	var n: Node = self
	while n != null:
		var ad := n.scene_file_path.get_file().get_basename()
		if ad.begins_with("chapter"):
			_evre = evre_hesapla(ad.trim_prefix("chapter"))
			return
		n = n.get_parent()


## Güneşin (ufkun altında) sahnedeki yönü: aydınlık yüz ve hale ona bakar
func _evre_yaz(dir: Vector3) -> void:
	var sag := dir.cross(Vector3.UP).normalized()
	var yan: Vector2 = _evre["yan"]
	var gd := dir * float(_evre["c"]) + (sag * yan.x + sag.cross(dir) * yan.y) * float(_evre["s"])
	_ay_mat.set_shader_parameter("gunes", gd)
	_hale_mat.set_shader_parameter("yan", Vector2(yan.x, -yan.y).normalized())


func _yeni(r: float) -> void:
	if is_moon:
		_ay_mat = _golgelendirici(AY_KOD if _evre.is_empty() else String(load(GOK).call("ay_kodu")))
		_core = _sphere(r, null)
		(_core.mesh as SphereMesh).radial_segments = 64
		(_core.mesh as SphereMesh).rings = 32
		_core.material_override = _ay_mat
	else:
		_core_mat = _mat(Color.WHITE, 1.0)
		_core = _sphere(r, _core_mat)
		(_core.mesh as SphereMesh).radial_segments = 48
	_hale_mat = _golgelendirici(HALE_KOD if _evre.is_empty() or not is_moon else String(load(GOK).call("hale_kodu")))
	_hale_mat.set_shader_parameter("oran", HALE)
	if is_moon and not _evre.is_empty():
		var e: float = (1.0 - float(_evre["c"])) * 0.5
		_ay_mat.render_priority = -99
		_hale_mat.set_shader_parameter("pay", lerpf(0.25, 1.0, e))
		_hale_mat.set_shader_parameter("evre", smoothstep(0.35, 0.95, e))
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * r * HALE * 2.0
	q.mesh = qm
	q.material_override = _hale_mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position.z = -r * 1.05      # çekirdeğin önünde değil, kenarından başlar: disk üstünde de aynı ince parıltı
	add_child(q)
	_hale = q


## Gece ortamı gündüze çevrilince (ay ışığı sıcak güneş rengine döner) gökte lekeli ay yüzü asılı kalıyordu: disk güneş
## olur, ışık yine mavileşince ay geri gelir. is_moon (kurucunun verdiği tür) değişmez.
var gunduz_cevir := true      # gece ortamını gündüze çeviren her yerde (Boğazkesen, Edirne avlusu, Trakya yolu da unutulmuştu)
var _gunduz := false


func _gunduz_bak() -> void:
	if AY0 or not gunduz_cevir or not is_moon or _eclipse > 0.0:
		return
	var c := light.light_color
	var g := c.r - c.b > (0.02 if _gunduz else 0.05)
	if g == _gunduz:
		return
	_gunduz = g
	for k in get_children():
		k.queue_free()
	is_moon = not g
	_yeni(16.0 if g else 28.0)
	is_moon = true


func _ready() -> void:
	var r := 28.0 if is_moon else 16.0
	if not AY0:
		_evre_bul()
		_yeni(r)
		_update()
		return
	_core_mat = _mat(Color.WHITE, 1.0)
	_core = _sphere(r, _core_mat)
	if is_moon:
		# Ay lekeleri (denizler)
		var dark := _mat(Color(0.62, 0.63, 0.6), 1.0)
		_spot_mat = dark
		# Kameraya bakan yüzde (yerel -Z): look_at ile hep kameraya döner
		for o in [Vector3(-0.3, 0.25, -0.8), Vector3(0.28, -0.1, -0.85), Vector3(-0.05, -0.4, -0.8)]:
			var sp := _sphere(r * 0.28, dark)
			sp.position = o * r * 0.82
	for k in 3:
		var hm := _mat(Color.WHITE, 0.0)
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo_mats.append(hm)
		_halos.append(_sphere(r * (1.6 + k * 1.3), hm))
	_update()


func _mat(c: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.disable_fog = true
	m.disable_receive_shadows = true
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _sphere(r: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	if not is_instance_valid(light):
		queue_free()
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var origin := cam.global_position if cam else Vector3.ZERO
	# Işık -Z yönüne yayılır: kaynak +Z yönündedir
	var dir := light.global_transform.basis.z.normalized() if light.is_inside_tree() else light.transform.basis.z.normalized()
	global_position = origin + dir * dist
	if (is_moon or not AY0) and absf(dir.dot(Vector3.UP)) < 0.99:
		look_at(origin, Vector3.UP)
	var c := light.light_color
	if not AY0:
		_gunduz_bak()
		var ay := is_moon and not _gunduz
		var hc := Color("c8d4ff").lerp(Color("c86a4a"), _eclipse) if ay else c
		_hale_mat.set_shader_parameter("renk", hc)
		_hale_mat.set_shader_parameter("guc", (0.8 if ay else 1.0) * (1.0 - _eclipse * 0.55))
		if ay:
			_ay_mat.set_shader_parameter("tutulma", _eclipse)
			if not _evre.is_empty():
				_evre_yaz(dir)
				_core.visible = not _evre["batik"]
				_hale.visible = _core.visible
		else:
			var gc := Color(1.0, 0.97, 0.88).lerp(c, 0.35)
			_core_mat.albedo_color = gc
			_core_mat.emission = gc
			_core_mat.emission_energy_multiplier = 3.0
		return
	if is_moon:
		var mc := Color("f4f0dc").lerp(Color("8a3a26"), _eclipse)
		_core_mat.albedo_color = mc
		_core_mat.emission = mc
		_core_mat.emission_energy_multiplier = lerpf(1.6, 1.1, _eclipse)
		if _spot_mat:
			var sc := Color(0.62, 0.63, 0.6).lerp(Color("5a2418"), _eclipse)
			_spot_mat.albedo_color = sc
			_spot_mat.emission = sc
	else:
		var core := Color(1.0, 0.97, 0.88).lerp(c, 0.35)
		_core_mat.albedo_color = core
		_core_mat.emission = core
		_core_mat.emission_energy_multiplier = 3.0
	for k in _halo_mats.size():
		var hc := (Color("c8d4ff") if is_moon else c)
		if is_moon:
			hc = hc.lerp(Color("c86a4a"), _eclipse)
		hc.a = [0.22, 0.09, 0.04][k] * (0.8 if is_moon else 1.0) * (1.0 - _eclipse * 0.6)
		_halo_mats[k].albedo_color = hc


## Ay tutulması: ay yavaşça bakır kırmızısına döner, hale söner, ay ışığı zayıflar. Tween döner.
func eclipse(on: bool, seconds := 5.0) -> Tween:
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_eclipse", 1.0 if on else 0.0, seconds).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(light):
		var e0 := light.light_energy
		tw.tween_property(light, "light_energy", e0 * (0.35 if on else 1.0 / 0.35), seconds)
	return tw

extends Node3D
## GERÇEK KÖPEK, KEÇİ, EŞEK (VE KEDİ: kedi_ayakta.gd): hazır yürüyüş klipleri bozuk olduğundan (hayvan_model.gd GİT/KAL: "gövde yumağa dönüyor") oyunda yordamsal,
## fareye benzeyen gövdeler geziyordu. Burada modelin yalnız ağı alınır; kemik ağırlığı köşenin yerinden verilir (gövde, baş, kuyruk,
## dört bacak × iki parça), yürüyüş hızdan hesaplanır: çapraz bacaklar birlikte, adım boyu yola eşit, ayak kaymaz.
## Ölçüler modelin kendi biriminde (gövde boyu 1): arac/kadro ölçümünden. Ağ tür başına bir kez kurulur, paylaşılır.
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const VERI := {
	"kopek": {"yaw": 0.3360, "kay": Vector2(-0.0434, -0.0351), "sirt": 0.58, "bas": Vector2(0.5, 0.27), "by": 0.45, "kuy": Vector2(0.49, -0.33),
		"on": Vector2(0.30, 0.42), "ar": Vector2(0.30, 0.50), "duz": -0.45, "ort": Vector3(0.276, 0.156, 0.072), "parlak": 1.0,
		"us": [Vector3(-0.079, 0.44, 0.24), Vector3(0.055, 0.44, 0.2), Vector3(-0.082, 0.44, -0.192), Vector3(0.043, 0.44, -0.297)],
		"al": [Vector3(-0.091, 0.17, 0.251), Vector3(0.071, 0.17, 0.204), Vector3(-0.09, 0.2, -0.252), Vector3(0.072, 0.2, -0.296)]},
	"keci": {"yaw": 0.2026, "kay": Vector2(0.0008, -0.1061), "sirt": 0.67, "bas": Vector2(0.52, 0.24), "by": 0.3, "kuy": Vector2(0.55, -0.40),
		"on": Vector2(0.22, 0.38), "ar": Vector2(0.22, 0.42), "duz": -0.45, "ort": Vector3(0.019, 0.017, 0.017), "parlak": 1.7,
		"us": [Vector3(-0.049, 0.42, 0.272), Vector3(0.043, 0.42, 0.234), Vector3(-0.108, 0.42, -0.195), Vector3(0.08, 0.42, -0.277)],
		"al": [Vector3(-0.044, 0.13, 0.261), Vector3(0.034, 0.13, 0.226), Vector3(-0.105, 0.18, -0.232), Vector3(0.08, 0.18, -0.311)]},
	# Eşek (küfeli semer): boya çarpanı almaz (semer ve küfe de boyanırdı); kuyruk düşey sarkar, bacaktan yeriyle ayrılır
	"esek": {"yaw": 0.1954, "kay": Vector2(0.0122, -0.1025), "sirt": 0.58, "bas": Vector2(0.52, 0.2), "by": 0.45, "kuy": Vector2(0.47, -0.345),
		"on": Vector2(0.24, 0.36), "ar": Vector2(0.26, 0.40), "duz": -0.3, "ort": Vector3(0.121, 0.083, 0.055), "parlak": 1.2, "boyasiz": true,
		"us": [Vector3(-0.028, 0.42, 0.223), Vector3(0.021, 0.42, 0.215), Vector3(-0.045, 0.42, -0.203), Vector3(0.026, 0.42, -0.273)],
		"al": [Vector3(-0.04, 0.17, 0.221), Vector3(0.031, 0.17, 0.208), Vector3(-0.062, 0.2, -0.263), Vector3(0.038, 0.2, -0.315)]},
	# Kedi: ayakta hâli kendi iskeletiyle gelir (kedi_ayakta.gd). "sirt" oturan kedinin ölçüsüyle aynı (1 / KEDI_BOY): başları eş
	"kedi": {"sirt": 0.68966, "betik": "res://scripts/npc/kedi_ayakta.gd", "yol": "res://assets/models/g/hayvan/kedi_ayakta.glb"},
}
enum {GOVDE, BAS, KUYRUK, UST, ALT = 7}
const KOD := """shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 carpan = vec3(1.0);
void fragment() {
	ALBEDO = min(texture(doku, UV).rgb * carpan, vec3(0.8));
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
"""
static var _ag := {}          # tür → ArrayMesh (null: yok)
static var _skin := {}
static var _doku := {}
static var _malz := {}
static var _golge: Shader

const BAKIS_EN := 1.9         # bundan yandaki noktaya başını çevirmez (rad)
var hiz := 0.0                # m/sn, sahibi yazar
var bak := 0.0                # başın yana dönüşü (rad; 0 düz)
var egil := 0.0               # başın eğilmesi (rad)
var tur := ""
var olcek := 1.0
var _sk: Skeleton3D
var _evre := 0.0
var _g := 0.0
var _t := 0.0


static func hazir(p_tur: String) -> bool:
	if not _ag.has(p_tur):
		_ag[p_tur] = null
		var yol := "res://assets/models/g/hayvan/%s.glb" % p_tur
		if VERI.has(p_tur):
			yol = VERI[p_tur].get("yol", yol)
		if VERI.has(p_tur) and Cesit.hazir(yol) and not OS.has_environment("DORTAYAK0"):
			if VERI[p_tur].has("betik"):
				(load(VERI[p_tur]["betik"]) as GDScript).ayakta_kur(yol)
			else:
				_kur(p_tur, yol)
	return _ag[p_tur] != null


static func yeni(p_tur: String, H: float, renk := Color.TRANSPARENT) -> Node3D:
	var n: Node3D = (load(VERI[p_tur].get("betik", "res://scripts/npc/dort_ayak.gd")) as GDScript).new()
	n.tur = p_tur
	n.olcek = H / float(VERI[p_tur]["sirt"])
	n._govde_kur(renk)
	return n


## Rengin çarpanı (dokunun sRGB değerine uygulanır): dokunun ortalamasından istenen dona, ölçülü; desen, burun ve göz kalır
static func carpan(p_tur: String, renk: Color) -> Vector3:
	var v: Dictionary = VERI[p_tur]
	if renk.a <= 0.0 or v.has("boyasiz"):
		return Vector3.ONE * float(v["parlak"])
	var l := renk.srgb_to_linear()
	var o: Vector3 = v["ort"]
	return Vector3(clampf(l.r / o.x, 0.3, 1.5), clampf(l.g / o.y, 0.3, 1.6), clampf(l.b / o.z, 0.3, 1.9))


func _govde_kur(renk: Color) -> void:
	var v: Dictionary = VERI[tur]
	_sk = Skeleton3D.new()
	_sk.name = "HayvanIskelet"
	for k in 11:
		_sk.add_bone("k%d" % k)
		_sk.set_bone_rest(k, Transform3D(Basis.IDENTITY, _yer(tur, k) if k < ALT else _yer(tur, k) - _yer(tur, k - 4)))
		if k >= ALT:
			_sk.set_bone_parent(k, k - 4)
		_sk.set_bone_pose_position(k, _sk.get_bone_rest(k).origin)
	_sk.scale = Vector3.ONE * olcek
	add_child(_sk)
	var c := carpan(tur, renk)
	var ka := "%s|%s" % [tur, c]
	if not _malz.has(ka):
		var m := ShaderMaterial.new()
		m.shader = _golge
		m.set_shader_parameter("doku", _doku[tur])
		m.set_shader_parameter("carpan", c)
		_malz[ka] = m
	var mi := MeshInstance3D.new()
	mi.name = "Hayvan"
	mi.mesh = _ag[tur]
	mi.skin = _skin[tur]
	mi.material_override = _malz[ka]
	mi.set_meta("birlik_yok", true)
	mi.set_meta("pisen_renk", ikiz_renk.bind(_ag[tur], _doku[tur], c))
	mi.custom_aabb = AABB(Vector3(-0.4, -0.05, -0.7), Vector3(0.8, 1.1, 1.5))
	_sk.add_child(mi)
	mi.skeleton = NodePath("..")
	_t = randf() * 20.0


static func _yer(p_tur: String, k: int) -> Vector3:
	var v: Dictionary = VERI[p_tur]
	match k:
		GOVDE: return Vector3.ZERO
		BAS: return Vector3(0, v["bas"].x, v["bas"].y)
		KUYRUK: return Vector3(0, v["kuy"].x, v["kuy"].y)
	return v["us"][k - UST] if k < ALT else v["al"][k - ALT]


## Ön ve arka ayakların gövde ortasına uzaklığı (AyakHayvan için; HayvanModel.ayak_z ile aynı)
func ayak_z() -> Vector2:
	return Vector2(0.26, -0.26) * olcek


## Yüzünü bir noktaya (genel konum) çevirir; başın o anki yerinden ölçer (sinerken, atlarken de tutar). Arkada kalana bakmaz: false
func bakis(nokta: Vector3, en := 1.1) -> bool:
	var y := to_local(nokta)
	var a := atan2(y.x, y.z)
	if absf(a) > BAKIS_EN:
		bak = 0.0
		egil = 0.0
		return false
	var b := to_local(_sk.global_transform * _sk.get_bone_global_pose(_bas_no()).origin) + Vector3(0, 0.08 * olcek, 0)
	bak = clampf(a, -en, en)
	egil = clampf(-atan2(y.y - b.y, maxf(Vector2(y.x - b.x, y.z - b.z).length(), 0.15)), -0.65, 0.65)
	return true


func _bas_no() -> int:
	return BAS


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_g = move_toward(_g, clampf(hiz / 0.35, 0.0, 1.0), delta * 5.0)
	var A := lerpf(0.3, 0.6, clampf(hiz / 2.4, 0.0, 1.0))
	_evre = fposmod(_evre + hiz * delta / (2.0 * sin(A) * 0.42 * olcek) * PI, TAU)
	var dur := (1.0 - _g) * (1.0 if bak == 0.0 and egil == 0.0 else 0.2)      # birine bakarken dalıp gitmez
	var v: Dictionary = VERI[tur]
	# Dururken ağır ağır çevresine bakar, ara sıra yeri koklar
	var bx := bak + dur * (sin(_t * 0.31) * 0.35 + sin(_t * 0.83) * 0.12)
	var ex := egil + dur * smoothstep(0.75, 0.95, sin(_t * 0.17)) * 0.75 + _g * 0.04 * sin(_evre * 2.0)
	_sk.set_bone_pose_rotation(BAS, Quaternion(Vector3.UP, float(v["duz"]) + bx) * Quaternion(Vector3.RIGHT, ex))
	_sk.set_bone_pose_rotation(KUYRUK, Quaternion(Vector3.BACK if tur == "esek" else Vector3.UP, sin(_t * (5.0 if tur == "kopek" else 2.0)) * 0.22))
	_sk.position.y = -olcek * 0.42 * (1.0 - cos(A * sin(_evre))) * _g + olcek * 0.004 * sin(_t * 1.9)
	for i in 4:
		var e := _evre + (0.0 if i == 0 or i == 3 else PI)
		_sk.set_bone_pose_rotation(UST + i, Quaternion(Vector3.RIGHT, -A * sin(e) * _g))
		_sk.set_bone_pose_rotation(ALT + i, Quaternion(Vector3.RIGHT, (0.75 if i < 2 else 0.55) * maxf(0.0, cos(e)) * _g))


static func _ilk_ag(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _ilk_ag(c)
		if m:
			return m
	return null


static func _kur(p_tur: String, yol: String) -> void:
	var ps := load(yol) as PackedScene
	if ps == null:
		return
	var kok := ps.instantiate()
	var mi := _ilk_ag(kok)
	var src := mi.mesh.surface_get_material(0) as BaseMaterial3D if mi and mi.mesh else null
	if src == null or src.albedo_texture == null:
		kok.free()
		return
	_doku[p_tur] = src.albedo_texture
	var a := mi.mesh.surface_get_arrays(0)
	kok.free()
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var d: Dictionary = VERI[p_tur]
	var don := Basis(Vector3.UP, -float(d["yaw"]))
	var kay := Vector3(d["kay"].x, 0.0, d["kay"].y)
	var us: Array = d["us"]
	var al: Array = d["al"]
	var bas: Vector2 = d["bas"]
	var kuy: Vector2 = d["kuy"]
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	for i in P.size():
		var p := don * P[i] - kay
		P[i] = p
		N[i] = don * N[i]
		var wb := smoothstep(0.0, 0.14, (p.y - bas.x) * float(d["by"]) * 1.6 + (p.z - bas.y) * 0.65)
		var kz := kuy.y - (0.36 * maxf(kuy.x - p.y, 0.0) if p_tur == "kopek" else 0.0)
		var wk := smoothstep(kz, kz - 0.05, p.z) * (smoothstep(0.12, 0.17, p.y) if p_tur == "kopek" else smoothstep(kuy.x - 0.05, kuy.x, p.y))
		if p_tur == "esek":
			wb *= smoothstep(0.19, 0.27, p.z)      # semerin ön direği başla eğilmesin
			wk = (1.0 - smoothstep(-0.352, -0.342, p.z)) * smoothstep(0.19, 0.205, p.y) * (1.0 - smoothstep(0.44, 0.48, p.y))
		var b := (0 if p.z > 0.0 else 2) + (0 if p.x < 0.0 else 1)
		var q: Vector2 = d["on"] if b < 2 else d["ar"]
		var w := (1.0 - smoothstep(q.x, q.y, p.y)) * (1.0 - wk)
		var az: Vector3 = al[b]
		if p.y >= q.x - 0.04:
			var m := az.lerp(us[b], clampf((p.y - az.y) / ((us[b] as Vector3).y - az.y), 0.0, 1.0))
			w *= (1.0 - smoothstep(0.06, 0.1, absf(p.x - m.x))) * (1.0 - smoothstep(0.10, 0.17, absf(p.z - m.z)))
		var alt := 1.0 - smoothstep(az.y - 0.03, az.y + 0.03, p.y)
		# en çok dört etki: gövde, baş ya da kuyruk, üst bacak, alt bacak
		var ek := maxf(wb, wk)
		var top := maxf(ek + w, 1.0)
		bo.append_array([GOVDE, BAS if wb >= wk else KUYRUK, UST + b, ALT + b])
		we.append_array([maxf(0.0, 1.0 - ek - w), ek / top, w * (1.0 - alt) / top, w * alt / top])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var s := Skin.new()
	for k in 11:
		s.add_bind(k, Transform3D(Basis.IDENTITY, -_yer(p_tur, k)))
	_skin[p_tur] = s
	if _golge == null:
		_golge = Shader.new()
		_golge.code = KOD
	_ag[p_tur] = m


## Uzaktaki pişmiş ikiz (Crowd._bake) dokusuzdur: köşe rengi dokudan okunur (sRGB), çarpanla
static func ikiz_renk(ag: ArrayMesh, doku: Texture2D, c: Vector3) -> PackedColorArray:
	var im := doku.get_image()
	if im.is_compressed():
		im = im.duplicate()
		im.decompress()
	var out := PackedColorArray()
	for t: Vector2 in ag.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		var k := im.get_pixel(int(fposmod(t.x, 1.0) * (im.get_width() - 1)), int(fposmod(t.y, 1.0) * (im.get_height() - 1)))
		out.append(Color(minf(k.r * c.x, 0.8), minf(k.g * c.y, 0.8), minf(k.b * c.z, 0.8)))      # yakın gölgelendirici gibi sRGB'de
	return out

extends RefCounted
## GERÇEK TAVUK: assets/models/g/hayvan/tavuk.glb iskeletsiz (KARAR 2'de bu yüzden kullanılmıyordu; oyunda köşeli, beyaz konturlu
## yordamsal tavuk geziyordu). Burada köşe yerinden kemik ağırlığı verilir: boyun ve baş, iki kanat, iki bacak. Kanat gövdeye kaynaşık:
## tüy yamasının eşi (ince kabuk) kanat kemiğine bağlanır, çırpınca açılır, altta gövde bütün kalır. Ağ bir kez kurulur, paylaşılır.
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const YOL := "res://assets/models/g/hayvan/tavuk.glb"
const BOY := 0.5                 # ibikle birlikte (m)
enum {GOVDE, BAS, KANAT_L, KANAT_R, BACAK_L, BACAK_R}
## Kemik başları (modelin kendi ölçüsünde: yükseklik ve uzunluk 1, ortası 0, baş +z)
const PIVOT := [Vector3.ZERO, Vector3(0, 0.1, 0.2), Vector3(-0.15, 0.09, -0.03), Vector3(0.15, 0.09, -0.03), Vector3(-0.068, -0.28, -0.06), Vector3(0.055, -0.28, -0.163)]
## Tüy: [ak payı, çarpan]
const DON := {"ak": [1.0, Vector3(1.0, 0.97, 0.9)], "kestane": [0.0, Vector3(0.95, 0.9, 0.85)], "koyu": [0.0, Vector3(0.36, 0.33, 0.36)], "sari": [0.35, Vector3(0.95, 0.72, 0.42)]}
const KOD := """shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform float ak = 0.0;
uniform vec3 carpan = vec3(1.0);
void fragment() {
	vec3 c = texture(doku, UV).rgb;
	// COLOR.r: tüy payı (bacak ve yüz 0); ibik ve sakal kırmızısı da kendi renginde kalır
	float tuy = COLOR.r * smoothstep(0.12, 0.2, c.g / max(c.r, 0.001));
	float p = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 acik = carpan * clamp(pow(p / 0.13, 0.55) * 0.5, 0.05, 0.7);
	vec3 boyali = mix(c * mix(carpan, vec3(1.0), ak), acik, ak);
	ALBEDO = mix(c, boyali, tuy);
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
"""
static var _ag: ArrayMesh
static var _skin: Skin
static var _doku: Texture2D
static var _golge: Shader
static var _malz := {}
static var _denendi := false


static func hazir() -> bool:
	if not _denendi:
		_denendi = true
		if Cesit.hazir(YOL) and not OS.has_environment("TAVUK0"):      # TAVUK0=1: eski yordamsal gövde
			_kur()
	return _ag != null


static func _ilk_ag(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _ilk_ag(c)
		if m:
			return m
	return null


static func _kur() -> void:
	var ps := load(YOL) as PackedScene
	if ps == null:
		return
	var kok := ps.instantiate()
	var mi := _ilk_ag(kok)
	var src := mi.mesh.surface_get_material(0) as BaseMaterial3D if mi and mi.mesh else null
	if src == null or src.albedo_texture == null:
		kok.free()
		return
	_doku = src.albedo_texture
	var a := mi.mesh.surface_get_arrays(0)
	kok.free()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kutu := AABB(v[0], Vector3.ZERO)
	for p in v:
		kutu = kutu.expand(p)
	var olc := 1.0 / maxf(kutu.size.y, 0.001)
	var orta := kutu.get_center()
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	var renk := PackedColorArray()
	var ek := {}      # kaynak köşe → kanat kabuğundaki eşi
	for i in v.size():
		v[i] = (v[i] - orta) * olc
		var p := v[i]
		var wb := smoothstep(0.08, 0.3, p.y) * smoothstep(-0.05, 0.12, p.z)
		var wl := 1.0 - smoothstep(-0.36, -0.28, p.y)
		var kb := BAS if wb > 0.0 else (BACAK_L if p.x < 0.0 else BACAK_R)
		var w := maxf(wb, wl)
		bo.append_array([GOVDE, kb, 0, 0])
		we.append_array([1.0 - w, w, 0.0, 0.0])
		renk.append(Color((1.0 - wl) * (1.0 - smoothstep(0.3, 0.36, p.y) * smoothstep(0.36, 0.41, p.z)), 0, 0))
	var asil := ix.size()
	for t in range(0, asil, 3):
		var ic := true
		var nx := 0.0
		for q in 3:
			var p := v[ix[t + q]]
			ic = ic and absf(p.x) > 0.15 and p.y > -0.16 and p.y < 0.1 and p.z > -0.29 and p.z < 0.18
			nx += n[ix[t + q]].x * signf(p.x)
		if not ic or nx < 0.6:
			continue
		for q in 3:
			var s := ix[t + q]
			if not ek.has(s):
				ek[s] = v.size()
				v.append(v[s] + n[s] * 0.008)
				n.append(n[s])
				uv.append(uv[s])
				renk.append(renk[s])
				bo.append_array([KANAT_L if v[s].x < 0.0 else KANAT_R, 0, 0, 0])
				we.append_array([1.0, 0.0, 0.0, 0.0])
			ix.append(ek[s])
	for i in v.size():
		v[i] = v[i] * BOY + Vector3(0, BOY * 0.5, 0)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = renk
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_skin = Skin.new()
	for k in PIVOT.size():
		_skin.add_bind(k, Transform3D(Basis.IDENTITY, -bas_yeri(k)))
	_golge = Shader.new()
	_golge.code = KOD
	_ag = m


static func bas_yeri(k: int) -> Vector3:
	return Vector3(PIVOT[k]) * BOY + (Vector3(0, BOY * 0.5, 0) if k != GOVDE else Vector3.ZERO)


static func _malzeme(don: String) -> ShaderMaterial:
	if not _malz.has(don):
		var m := ShaderMaterial.new()
		m.shader = _golge
		m.set_shader_parameter("doku", _doku)
		m.set_shader_parameter("ak", DON[don][0])
		m.set_shader_parameter("carpan", DON[don][1])
		_malz[don] = m
	return _malz[don]


## Uzaktaki pişmiş ikizin köşe rengi (Crowd._bake): gölgelendiricideki tüy boyasının aynısı, dokudan okunur
static func ikiz_renk(don: String) -> PackedColorArray:
	var im := _doku.get_image()
	if im.is_compressed():
		im = im.duplicate()
		im.decompress()
	var arr := _ag.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var pay: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var ak: float = DON[don][0]
	var cr: Vector3 = DON[don][1]
	var out := PackedColorArray()
	for i in uv.size():
		var k := im.get_pixel(int(fposmod(uv[i].x, 1.0) * (im.get_width() - 1)), int(fposmod(uv[i].y, 1.0) * (im.get_height() - 1)))
		var c := Vector3(k.r, k.g, k.b)
		var tuy := pay[i].r * smoothstep(0.12, 0.2, c.y / maxf(c.x, 0.001))
		var acik := cr * clampf(pow(c.dot(Vector3(0.2126, 0.7152, 0.0722)) / 0.13, 0.55) * 0.5, 0.05, 0.7)
		var b := c.lerp((c * cr.lerp(Vector3.ONE, ak)).lerp(acik, ak), tuy)
		out.append(Color(b.x, b.y, b.z))      # yakın gölgelendirici gibi sRGB'de
	return out


## Gövdeyi ebeveyne kurar; iskeleti döndürür (kemik sırası yukarıdaki enum). hazir() doğruysa çağrılır
static func kur(ebeveyn: Node3D, don: String) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "TavukIskelet"
	for k in PIVOT.size():
		sk.add_bone(["govde", "bas", "kanat_l", "kanat_r", "bacak_l", "bacak_r"][k])
		sk.set_bone_rest(k, Transform3D(Basis.IDENTITY, bas_yeri(k)))
		sk.set_bone_pose_position(k, bas_yeri(k))
	ebeveyn.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.name = "Tavuk"
	mi.mesh = _ag
	mi.skin = _skin
	mi.material_override = _malzeme(don)
	mi.set_meta("birlik_yok", true)
	mi.set_meta("pisen_renk", ikiz_renk.bind(don))
	mi.custom_aabb = AABB(Vector3(-0.4, 0, -0.35), Vector3(0.8, 0.65, 0.7))
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return sk

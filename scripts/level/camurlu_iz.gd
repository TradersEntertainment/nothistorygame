extends MultiMeshInstance3D
## ÇAMURLU AYAKKABI İZLERİ: bir yol boyunca sağ sol basan taban izleri; kaynağa yakın koyu, uzaklaştıkça soluk (çamur tabandan dökülür).
##   const CamurluIz := preload("res://scripts/level/camurlu_iz.gd")
##   var iz := CamurluIz.kur(host, [Vector3(…), Vector3(…)], {"islak": 0.0});  iz.islak = 1.0   # kurumuş → yeni basılmış
## Yol ebeveynin yerelinde, döşemenin üstünde (y). Burunlar yolun gidiş yönüne bakar. Adımlar düzgün cetvel gibi değildir (tohum).

## Ayar "taban": "kundura" (deri, ayrı topuk) | "spor" (tek parça, enine dişli lastik taban)
const AYAR := {"taban": "kundura", "adim": 0.70, "aralik": 0.105, "islak": 0.0, "son": 0.30, "tohum": 1815, "zemin": Callable(), "kuru": Color(0.50, 0.40, 0.28), "yas": Color(0.13, 0.085, 0.05)}

var a := {}
var islak := 0.0:
	set(v):
		islak = clampf(v, 0.0, 1.0)
		if _m:
			_m.albedo_color = Color((a["kuru"] as Color).lerp(a["yas"], islak), lerpf(0.80, 0.95, islak))
			_m.roughness = lerpf(0.95, 0.6, islak)
			_m.metallic_specular = lerpf(0.10, 0.16, islak)
var _m: StandardMaterial3D
static var _taban := {}


static func kur(ebeveyn: Node3D, yol: Array, ayar := {}) -> MultiMeshInstance3D:
	var n: MultiMeshInstance3D = (load("res://scripts/level/camurlu_iz.gd") as GDScript).new()
	n.name = "CamurluIz"
	n.a = AYAR.merged(ayar, true)
	n._yap(yol)
	ebeveyn.add_child(n)
	return n


func _yap(yol: Array) -> void:
	var c := Curve3D.new()
	for i in yol.size():
		var t := Vector3.ZERO
		if i > 0 and i < yol.size() - 1:
			t = ((yol[i + 1] as Vector3) - (yol[i - 1] as Vector3)) * 0.18
		c.add_point(yol[i], -t, t)
	var boy := c.get_baked_length()
	var n := int(boy / float(a["adim"]))
	var z: Callable = a["zemin"]      # (yer) → döşemenin y'si: halı, eşik gibi yükseklik farkında iz altta kalmasın
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a["tohum"])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _ayakkabi(String(a["taban"]))
	mm.instance_count = maxi(n, 0)
	for i in n:
		var s := (i + 0.5) * float(a["adim"]) + rng.randf_range(-0.04, 0.04)
		var p := c.sample_baked(s)
		var ileri := (c.sample_baked(minf(s + 0.2, boy)) - c.sample_baked(maxf(s - 0.2, 0.0))).normalized()
		var sol := i % 2 == 0
		var yan := ileri.cross(Vector3.UP).normalized() * (-1.0 if sol else 1.0)
		var b := Basis(Vector3.UP, atan2(ileri.x, ileri.z) + (0.12 if sol else -0.12) + rng.randf_range(-0.05, 0.05))
		var q := p + yan * (float(a["aralik"]) + rng.randf_range(-0.012, 0.012)) + Vector3(0, 0.004, 0)
		if z.is_valid():
			q.y = float(z.call(q)) + 0.004
		mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(-1.0 if sol else 1.0, 1.0, 1.0)), q))
		mm.set_instance_color(i, Color(1, 1, 1, lerpf(1.0, float(a["son"]), pow(float(i) / maxf(n - 1, 1.0), 0.7)) * rng.randf_range(0.75, 1.0)))
	multimesh = mm
	_m = StandardMaterial3D.new()
	_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m.vertex_color_use_as_albedo = true
	_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = _m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	islak = float(a["islak"])


## Taban, sağ ayak, burun +Z; 29 cm. Kundura: taban ve ayrı topuk. Spor: enine dişler, aralarında çamur basmayan oluklar
static func _ayakkabi(tur := "kundura") -> ArrayMesh:
	if _taban.has(tur):
		return _taban[tur]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tur == "spor":
		# [z ortası, sol x, sağ x, yarı kalınlık]: burundan topuğa dişler; ortadaki dişler kemerde daralır
		for d: Array in [[0.128, -0.022, 0.024, 0.010], [0.102, -0.038, 0.037, 0.009], [0.077, -0.044, 0.045, 0.009], [0.052, -0.045, 0.049, 0.009],
				[0.027, -0.042, 0.048, 0.009], [0.002, -0.036, 0.043, 0.008], [-0.021, -0.031, 0.036, 0.007], [-0.045, -0.032, 0.033, 0.008],
				[-0.070, -0.036, 0.036, 0.009], [-0.095, -0.037, 0.038, 0.009], [-0.121, -0.030, 0.031, 0.011]]:
			var on_: Array[Vector2] = []
			for q: Vector2 in [Vector2(d[1], -1), Vector2(lerpf(d[1], d[2], 0.5), -1.5), Vector2(d[2], -1), Vector2(d[2], 1), Vector2(lerpf(d[1], d[2], 0.5), 0.5), Vector2(d[1], 1)]:
				on_.append(Vector2(q.x, float(d[0]) + q.y * float(d[3])))
			Vfx._soft_poly(st, Vector2((float(d[1]) + float(d[2])) * 0.5, float(d[0]) - 0.002), on_, 0.8)
		st.generate_normals()
		_taban[tur] = st.commit()
		return _taban[tur]
	var on: Array[Vector2] = [Vector2(-0.027, -0.028), Vector2(0.030, -0.030), Vector2(0.041, 0.005), Vector2(0.049, 0.045), Vector2(0.047, 0.085),
		Vector2(0.034, 0.120), Vector2(0.008, 0.143), Vector2(-0.018, 0.138), Vector2(-0.037, 0.110), Vector2(-0.044, 0.070), Vector2(-0.038, 0.020)]
	var topuk: Array[Vector2] = [Vector2(-0.031, -0.066), Vector2(0.031, -0.068), Vector2(0.034, -0.100), Vector2(0.026, -0.130), Vector2(0.0, -0.143),
		Vector2(-0.026, -0.130), Vector2(-0.034, -0.100)]
	Vfx._soft_poly(st, Vector2(0.004, 0.06), on, 0.86)
	Vfx._soft_poly(st, Vector2(0.0, -0.102), topuk, 0.84)
	st.generate_normals()
	_taban[tur] = st.commit()
	return _taban[tur]

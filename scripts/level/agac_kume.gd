extends RefCounted
## ASCI 44: yaprak kümeli ağaç (çınar, servi, fıstık çamı). Eski ağaç köşeli, düz renkli öbeklerdi ("kâğıt ağaç"): dokulu çadır,
## at ve insanın yanında başka oyundan gelmiş gibi duruyordu. Burada her öbek koyu bir çekirdek ve çevresine dizili yaprak
## demeti kartlarından oluşur (kodla çizilen tek doku, kesik saydamlık); kart normali öbeğin yüzeyinden: ışık kümeyi yuvarlar.
## Tür başına tek ağ; MultiMesh ile çoğalır. preload ile çağrılır (class_name yok). GDERI_AGAC0=1: eskisi.

static var AC0 := OS.has_environment("GDERI_AGAC0")
static var _ag := {}
static var _doku := {}
static var _mt := {}


static func acik() -> bool:
	return not AC0


## Yaprak demeti: ortadan dışa yaslanan ~70 yaprak; alt sıradakiler koyu, üsttekiler açık (derinlik)
static func doku(igne := false) -> ImageTexture:
	if _doku.has(igne):
		return _doku[igne]
	var n := 256
	var rn := RandomNumberGenerator.new()
	rn.seed = 5 if igne else 3
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.42, 0.42, 0.42, 0.0))
	var adet := 190 if igne else 150
	for i in adet:
		var a := rn.randf() * TAU
		var r := sqrt(rn.randf()) * n * (0.36 if igne else 0.37)
		var m := Vector2(n * 0.5 + cos(a) * r, n * 0.5 + sin(a) * r)
		var yon := Vector2(cos(a), sin(a)).rotated(rn.randf_range(-0.9, 0.9))
		if igne:
			yon = Vector2(rn.randf_range(-0.45, 0.45), -1.0).normalized()
		var uz := rn.randf_range(17.0, 25.0) if igne else rn.randf_range(12.0, 17.0)
		var en := rn.randf_range(2.6, 4.2) if igne else rn.randf_range(5.0, 7.2)
		var ton := lerpf(0.42, 1.0, float(i) / adet) * rn.randf_range(0.88, 1.06)
		var dik := Vector2(-yon.y, yon.x)
		var kut := int(uz) + 2
		for y in range(maxi(0, int(m.y) - kut), mini(n, int(m.y) + kut)):
			for x in range(maxi(0, int(m.x) - kut), mini(n, int(m.x) + kut)):
				var d := Vector2(x, y) - m
				var u := d.dot(yon) / uz
				var v := d.dot(dik) / en
				if absf(u) >= 1.0:
					continue
				var gen := sqrt(1.0 - u * u) * (1.0 - 0.35 * u)      # ucu sivri
				if absf(v) > gen:
					continue
				var c := ton * (1.0 - 0.16 * float(absf(v) < 0.13)) * (0.9 + 0.14 * v)
				im.set_pixel(x, y, Color(c, c, c, 1.0))
	im.generate_mipmaps()
	_doku[igne] = ImageTexture.create_from_image(im)
	return _doku[igne]


static func mat(igne := false) -> ShaderMaterial:
	if _mt.has(igne):
		return _mt[igne]
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D yaprak : filter_linear_mipmap, repeat_disable;
varying vec3 renk;
void vertex() {
	float w = UV2.y;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 1.1 + o.x * 0.061 + o.z * 0.043;
	VERTEX.x += (sin(t) * 0.07 + sin(t * 2.7 + VERTEX.y * 2.0) * 0.025) * w;
	VERTEX.z += (sin(t * 1.37 + 1.7) * 0.05 + cos(t * 2.3 + VERTEX.x * 2.0) * 0.02) * w;
	renk = pow(COLOR.rgb, vec3(2.2));
}
void fragment() {
	vec3 c = renk;
	if (UV2.x > 0.5) {
		vec4 t = texture(yaprak, UV);
		// uzakta mip saydamlığı inceltir (ağaç seyrelir): eşik mip düzeyiyle gevşer
		float d = log2(max(max(length(dFdx(UV)), length(dFdy(UV))) * 256.0, 1.0));
		if (t.a * (1.0 + d * 0.3) < 0.45) discard;
		c *= mix(0.42, 1.4, t.r);
		BACKLIGHT = c * vec3(0.75, 0.85, 0.4);      // ince yaprak: güneş arkadan geçer (gölge yanı kapkara duruyordu)
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(renk_n, 0.0)).xyz);
}
"""
	sh.code = sh.code.replace("varying vec3 renk;", "varying vec3 renk;\nvarying vec3 renk_n;").replace(
		"	renk = pow", "	renk_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\n	renk = pow")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("yaprak", doku(igne))
	_mt[igne] = m
	return m


class Ag:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var ix := PackedInt32Array()

	func nokta(p: Vector3, nn: Vector3, cc: Color, uu: Vector2, kart: float, sal: float) -> int:
		v.append(p); n.append(nn); c.append(cc); u.append(uu); w.append(Vector2(kart, sal))
		return v.size() - 1

	func kart(m: Vector3, dis: Vector3, yan: Vector3, ust: Vector3, boy: float, alt: Color, us: Color, merkez: Vector3, sal: float) -> void:
		var i0 := v.size()
		for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var p := m + yan * q.x * boy + ust * q.y * boy
			var nn := ((p - merkez).normalized() + dis * 0.8 + Vector3.UP * 0.25).normalized()
			nokta(p, nn, alt.lerp(us, clampf(0.5 + 0.5 * nn.y, 0.0, 1.0)), Vector2(q.x * 0.5 + 0.5, 0.5 - q.y * 0.5), 1.0, sal)
		for k: int in [0, 1, 2, 0, 2, 3]:
			ix.append(i0 + k)

	## koyu çekirdek: kartların arasından gök görünmesin
	func cekirdek(m: Vector3, r: Vector3, renk: Color, sal: float, seg := 7, hal := 5) -> void:
		var i0 := v.size()
		for j in hal + 1:
			var fi := PI * j / hal
			for i in seg:
				var a := TAU * i / seg
				var d := Vector3(sin(fi) * cos(a), cos(fi), sin(fi) * sin(a))
				nokta(m + d * r, d, renk.darkened(0.25 * (0.5 - 0.5 * d.y)), Vector2.ZERO, 0.0, sal)
		for j in hal:
			for i in seg:
				var a := i0 + j * seg + i
				var b := i0 + j * seg + (i + 1) % seg
				for k: int in [a, b, a + seg, b, b + seg, a + seg]:
					ix.append(k)

	func dal(a: Vector3, b: Vector3, ra: float, rb: float, renk: Color, seg := 7) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var i0 := v.size()
		for j in 4:
			var t := j / 3.0
			for i in seg:
				var an := TAU * i / seg
				var d := x * cos(an) + z * sin(an)
				var r := lerpf(ra, rb, t) * (1.0 + 0.12 * sin(an * 3.0 + j * 1.3)) * (1.35 if j == 0 and ra > 0.15 else 1.0)
				nokta(a.lerp(b, t) + d * r, d, renk.darkened(0.12 * float((i + j) % 2)), Vector2.ZERO, 0.0, 0.0)
		for j in 3:
			for i in seg:
				var p := i0 + j * seg + i
				var q := i0 + j * seg + (i + 1) % seg
				for k: int in [p, p + seg, q, q, p + seg, q + seg]:
					ix.append(k)

	func bitir(m: Material) -> ArrayMesh:
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_NORMAL] = n
		ar[Mesh.ARRAY_COLOR] = c
		ar[Mesh.ARRAY_TEX_UV] = u
		ar[Mesh.ARRAY_TEX_UV2] = w
		ar[Mesh.ARRAY_INDEX] = ix
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		am.surface_set_material(0, m)
		am.set_meta("bitki_kit", "kume")      # Scenery.scatter kendi malzemesiyle çizer
		return am


## tur: "cinar" | "servi" | "cam" | "cali"; boy: metre (taban y = 0)
static func ag(tur: String, boy: float) -> ArrayMesh:
	var k := "%s|%.1f" % [tur, boy]
	if _ag.has(k):
		return _ag[k]
	var g := Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = hash(tur) & 0xffff
	if tur == "servi":
		var alt := Color("26391c")
		var ust := Color("6a8242")
		g.dal(Vector3(0, -0.3, 0), Vector3(0, boy * 0.14, 0), 0.13, 0.1, Color("5a4632"))
		var R := boy * 0.098
		var en := func(t: float) -> float: return R * pow(sin(PI * clampf(0.14 + t * 0.85, 0.0, 1.0)), 0.7) * (1.12 - 0.72 * t)
		for j in 3:
			var t := 0.2 + j * 0.27
			g.cekirdek(Vector3(0, boy * (0.08 + 0.9 * t), 0), Vector3(en.call(t) * 0.8, boy * 0.2, en.call(t) * 0.8), Color("1a2818"), 0.15 * t, 6, 5)
		for i in 74:
			var t := (i + 0.5) / 74.0
			var a := i * 2.39996 + rn.randf_range(-0.2, 0.2)
			var dis := Vector3(cos(a), 0, sin(a))
			var r: float = en.call(t)
			var m := Vector3(0, boy * (0.09 + 0.88 * t), 0) + dis * r * 0.78
			var ustv := (Vector3.UP + dis * (0.2 - 0.34 * t) + Vector3(rn.randf_range(-0.1, 0.1), 0, rn.randf_range(-0.1, 0.1))).normalized()
			var yan := ustv.cross(dis).normalized().rotated(ustv, rn.randf_range(-0.7, 0.7))
			g.kart(m, dis, yan, ustv, boy * lerpf(0.1, 0.066, t), alt, ust, Vector3(0, m.y, 0), 0.2 + t)
		_ag[k] = g.bitir(mat(true))
		return _ag[k]
	if tur == "cali":      # yere yakın çalı (boy: yükseklik; genişliği ~1,5 katı): üç öbek, yaprak kartları
		for o: Array in [[Vector3(0, 0.46, 0), 0.46], [Vector3(0.42, 0.33, 0.16), 0.35], [Vector3(-0.34, 0.36, -0.24), 0.37], [Vector3(-0.08, 0.28, 0.42), 0.3]]:
			var m: Vector3 = o[0] * boy
			var r: float = o[1] * boy
			g.cekirdek(m, Vector3(r * 0.72, r * 0.7, r * 0.72), Color("22321a"), 0.05, 6, 4)
			for i in 17:
				var y := 1.0 - 1.55 * (i + 0.5) / 17.0
				var a: float = i * 2.39996 + rn.randf_range(-0.3, 0.3)
				var dd := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				var yatik := (dd + Vector3(rn.randf_range(-0.6, 0.6), rn.randf_range(-0.4, 0.6), rn.randf_range(-0.6, 0.6))).normalized()
				var yan := yatik.cross(Vector3.UP if absf(yatik.y) < 0.92 else Vector3.RIGHT).normalized().rotated(yatik, rn.randf() * TAU)
				g.kart(m + dd * r * 0.76, dd, yan, yatik.cross(yan), r * rn.randf_range(0.5, 0.66), Color("2c3f1f"), Color("6f8544").lerp(Color("8f9450"), rn.randf() * 0.4), Vector3(0, 0.2 * boy, 0), 0.12)
		_ag[k] = g.bitir(mat())
		return _ag[k]
	var cam := tur == "cam"
	var alt := Color("24351a") if not cam else Color("1f301c")
	var ust := Color("7c9048") if not cam else Color("5d7640")
	var gov := boy * (0.36 if not cam else 0.62)
	var kabuk := Color("b0a288") if not cam else Color("6b4c38")
	g.dal(Vector3(0, -0.3, 0), Vector3(0.06 * boy * 0.3, gov, 0), boy * 0.042, boy * 0.028, kabuk, 8)
	var tep := Vector3(0.06 * boy * 0.3, gov, 0)
	# öbekler: [yön açısı, ortadan uzaklık, yükseklik, yarıçap] (boya oranla)
	var ob: Array = [[0.0, 0.0, 0.8, 0.2], [0.4, 0.2, 0.68, 0.175], [1.7, 0.21, 0.63, 0.18], [2.9, 0.2, 0.7, 0.17], [4.1, 0.22, 0.61, 0.175], [5.3, 0.19, 0.66, 0.18],
		[1.0, 0.27, 0.5, 0.135], [3.5, 0.28, 0.5, 0.14], [5.0, 0.12, 0.79, 0.14], [2.2, 0.12, 0.82, 0.14]]
	if cam:
		ob = [[0.0, 0.0, 0.88, 0.15], [0.3, 0.2, 0.83, 0.15], [1.5, 0.21, 0.81, 0.15], [2.8, 0.2, 0.84, 0.15], [4.0, 0.22, 0.81, 0.15], [5.2, 0.2, 0.83, 0.15], [0.9, 0.33, 0.77, 0.11], [3.4, 0.33, 0.77, 0.11], [4.7, 0.32, 0.78, 0.11]]
	var orta := Vector3(0, boy * (0.62 if not cam else 0.74), 0)
	for o: Array in ob:
		var m := Vector3(cos(o[0]) * o[1], o[2], sin(o[0]) * o[1]) * boy
		var r := float(o[3]) * boy
		var yas := 0.8 if not cam else 0.55
		if o[1] > 0.0:
			g.dal(tep - Vector3(0, gov * 0.12, 0), m - Vector3(0, r * 0.4, 0), boy * 0.017, boy * 0.007, kabuk, 5)
		g.cekirdek(m, Vector3(r * 0.74, r * 0.74 * yas, r * 0.74), alt.darkened(0.1), 0.6)
		var N := int(15.0 + r / boy * 55.0)
		for i in N:
			var y := 1.0 - 2.0 * (i + 0.5) / N
			var a: float = i * 2.39996 + rn.randf_range(-0.25, 0.25) + float(o[0])
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var p := m + d * Vector3(r, r * yas, r) * 0.8
			var yan := d.cross(Vector3.UP if absf(d.y) < 0.92 else Vector3.RIGHT).normalized()
			var don := rn.randf() * TAU
			var yatik := (d + Vector3(rn.randf_range(-0.75, 0.75), rn.randf_range(-0.55, 0.55), rn.randf_range(-0.75, 0.75))).normalized()
			yan = yatik.cross(yan.rotated(d, 0.5)).normalized()
			var us := yatik.cross(yan)
			g.kart(p, d, yan.rotated(yatik, don), us.rotated(yatik, don), r * rn.randf_range(0.5, 0.64), alt, ust.lerp(Color("93984c"), rn.randf() * 0.35), orta, 1.0)
	_ag[k] = g.bitir(mat(cam))
	return _ag[k]

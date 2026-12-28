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
	if not _doku.has(igne):
		_doku[igne] = ImageTexture.create_from_image(OndenDoku.al("yaprak%d" % int(igne), _doku_resmi.bind(igne), ["res://scripts/level/agac_kume.gd"]))
	return _doku[igne]


const OndenDoku := preload("res://scripts/level/onden_doku.gd")

static func onden() -> void:
	for igne: bool in [false, true]:
		if not _doku.has(igne):
			OndenDoku.iste("yaprak%d" % int(igne), _doku_resmi.bind(igne), ["res://scripts/level/agac_kume.gd"])


static func _doku_resmi(igne: bool) -> Image:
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
	return im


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
	} else if (UV2.x > 0.1) {      // gövde ve dal: örnek rengi yapraklar içindir (uzaktan altın sarısı değnek gibi duruyordu)
		float l = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(vec3(1.06, 0.97, 0.86) * l, c, 0.3) * 0.8;
	} else if (w_y > 0.02) {
		BACKLIGHT = c * vec3(1.0, 1.15, 0.6);      // yaprak öbeğinin içi: ışık süzülür (kartların arasından kara delik görünüyordu)
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(renk_n, 0.0)).xyz);
}
"""
	sh.code = sh.code.replace("varying vec3 renk;", "varying vec3 renk;\nvarying vec3 renk_n;\nvarying float w_y;").replace(
		"	renk = pow", "	renk_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\n	w_y = w;\n	renk = pow")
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
				nokta(a.lerp(b, t) + d * r, d, renk.darkened(0.12 * float((i + j) % 2)), Vector2.ZERO, 0.25, 0.0)      # 0.25: gövde, dal (kart değil)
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


## Asma çardağı: dört ince dikme, iki kiriş, aralıklı ızgara çıtaları, üstünde tek tek yapraklar (yer yer seyrek, kenardan sarkan
## filizler) ve dikmelerden birine sarılan gövde. p: çardağın orta tabanı, boy: (x, z), h: ızgaranın yüksekliği. Doku yok:
## köşe renkli çift yüzlü ağ, birleştirilen evlere ve setlere girer. Eskisi tek düz yeşil tepsiydi ("damda mantar").
static func asma_cardagi(parent: Node3D, p: Vector3, boy: Vector2, h: float, ahsap: Color, tohum := 0, yaprak := 170, dikme := true) -> MeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = 911 + tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uc := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, renk: Color, cift: bool) -> void:
		if (c - a).cross(b - a).dot(n) < 0.0:
			var q := b
			b = c
			c = q
		for k in (2 if cift else 1):
			st.set_color(renk if k == 0 else renk.darkened(0.25))
			st.set_normal(n if k == 0 else -n)
			for v: Vector3 in ([a, b, c] if k == 0 else [a, c, b]):
				st.add_vertex(p + v)
	var cubuk := func(a: Vector3, b: Vector3, r: float, renk: Color, seg: int) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		for i in seg:
			var d0 := x * cos(TAU * i / seg) + z * sin(TAU * i / seg)
			var d1 := x * cos(TAU * (i + 1) / seg) + z * sin(TAU * (i + 1) / seg)
			var n := (d0 + d1).normalized()
			uc.call(a + d0 * r, a + d1 * r, b + d1 * r * 0.9, n, renk, false)
			uc.call(a + d0 * r, b + d1 * r * 0.9, b + d0 * r * 0.9, n, renk, false)
	var hx := boy.x * 0.5
	var hz := boy.y * 0.5
	if dikme:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				cubuk.call(Vector3(sx * (hx - 0.2), 0, sz * (hz - 0.15)), Vector3(sx * (hx - 0.24), h, sz * (hz - 0.18)), 0.05, ahsap, 6)
	for sz: float in [-1.0, 1.0]:
		cubuk.call(Vector3(-hx, h, sz * (hz - 0.18)), Vector3(hx, h + 0.02, sz * (hz - 0.18)), 0.045, ahsap.darkened(0.08), 6)
	var cn := maxi(4, int(boy.x / 0.45))
	for i in cn:
		var x := lerpf(-hx + 0.12, hx - 0.12, float(i) / (cn - 1)) + rn.randf_range(-0.05, 0.05)
		cubuk.call(Vector3(x, h + 0.07, -hz), Vector3(x + rn.randf_range(-0.06, 0.06), h + 0.07, hz), 0.022, ahsap.lightened(0.06), 4)
	# gövde: dikmeye sarılıp ızgaraya çıkar, üstte iki kola ayrılır
	var gd := Color("5a4836")
	var on := Vector3(-hx + 0.26, 0, -hz + 0.2)
	for i in 6:
		var a0 := on + Vector3(cos(i * 1.4) * 0.07, h * i / 6.0, sin(i * 1.4) * 0.07)
		var a1 := on + Vector3(cos((i + 1) * 1.4) * 0.07, h * (i + 1) / 6.0, sin((i + 1) * 1.4) * 0.07)
		cubuk.call(a0, a1, 0.032 - i * 0.002, gd, 5)
	cubuk.call(on + Vector3(0, h, 0), Vector3(hx * 0.7, h + 0.12, hz * 0.2), 0.02, gd, 4)
	cubuk.call(on + Vector3(0, h, 0), Vector3(hx * 0.1, h + 0.12, hz * 0.8), 0.018, gd, 4)
	var bosluk := Vector2(rn.randf_range(-0.5, 0.6) * hx, rn.randf_range(-0.4, 0.5) * hz)
	var renkler := [Color("4c5f2c"), Color("5f7434"), Color("76863e"), Color("3f5228"), Color("8a8c48")]
	var i := 0
	var dene := 0
	while i < yaprak and dene < yaprak * 3:
		dene += 1
		var q := Vector3(rn.randf_range(-hx - 0.1, hx + 0.1), h + 0.1 + rn.randf() * 0.16, rn.randf_range(-hz - 0.1, hz + 0.1))
		var sark := i % 7 == 0
		if sark:       # kenardan sarkan filiz
			var yanda := rn.randf() < boy.x / (boy.x + boy.y)
			q = Vector3(rn.randf_range(-hx, hx) if yanda else (hx + 0.04) * (1.0 if rn.randf() < 0.5 else -1.0), h + 0.05 - rn.randf() * 0.42,
				(hz + 0.04) * (1.0 if rn.randf() < 0.5 else -1.0) if yanda else rn.randf_range(-hz, hz))
		elif Vector2((q.x - bosluk.x) / (hx * 0.5), (q.z - bosluk.y) / (hz * 0.55)).length() < 1.0 and rn.randf() < 0.75:
			continue
		i += 1
		var n := Vector3(rn.randf_range(-0.6, 0.6), 1.0, rn.randf_range(-0.6, 0.6)).normalized()
		if sark:
			n = Vector3(q.x / hx, 0.5, q.z / hz).normalized()
		var u := n.cross(Vector3.RIGHT.rotated(Vector3.UP, rn.randf() * TAU)).normalized()
		var w := n.cross(u)
		var b := rn.randf_range(0.13, 0.21)
		var renk: Color = (renkler[rn.randi() % renkler.size()] as Color).lightened(rn.randf() * 0.08)
		# beş köşeli asma yaprağı: ortası çukur, uçları kalkık
		var kv: Array = []
		for k in 5:
			var an := TAU * k / 5.0
			kv.append(q + (u * cos(an) + w * sin(an)) * b * (1.0 if k > 0 else 1.25) + n * 0.03)
		for k in 5:
			uc.call(q, kv[k], kv[(k + 1) % 5], n, renk.darkened(0.06 * (k % 3)), true)
	var mi := MeshInstance3D.new()
	mi.name = "AsmaCardagi"
	mi.mesh = st.commit()
	mi.material_override = (load("res://scripts/level/dressing.gd") as GDScript)._material()
	parent.add_child(mi)
	return mi


## Bitki kitinin (bitki_kit.gd TUR) yayvan/oval/şemsiye türleri yaprak kümesiyle: gövde, taç zarfı ve renk TUR'dan gelir (yerleşim,
## çarpışma ve boy aynı kalır). lod 0 yakın bahçe ağacı, lod 1 mahalle ağacı (~300 üçgen; hücre ağında binlercesi birleşir).
## Şehrin meyve ağaçları köşeli, düz renkli toplardı.
## yakin (yalnız lod 0): çok gövdeli ağaçta gövdeler dal ağzında birleşir, gövde tepesi kapanır, taçta küçük ve sık yaprak
## (altından bakınca dallar kopuk iki kütüğün üstünde duruyor, taçta kara çekirdek görünüyordu)
static func kit_ag(tur: String, d: Dictionary, lod: int, yakin := false) -> ArrayMesh:
	yakin = yakin and lod == 0
	var k := "kit|%s|%d%s|%.2f" % [tur, lod, "|y" if yakin else "", d.get("cio", 0.0)]
	if _ag.has(k):
		return _ag[k]
	var g := Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = (hash(tur) & 0xffff) + 5
	var gh: float = d["gh"]
	var gr: float = d["gr"]
	var tR: float = d["tR"]
	var tH: float = d["tH"]
	var yas: float = maxf(float(d["yas"]), 0.5)
	var ea := rn.randf() * TAU
	var egik := Vector3(cos(ea), 0, sin(ea)) * float(d["egik"])
	var tc := Vector3(0, d["tc"], 0) + egik
	var kb: Color = d["kb"]
	var y1: Color = d["y1"]
	var y2: Color = d["y2"]
	var cio: float = d.get("cio", 0.0)
	var c1: Color = d.get("ci1", y1)
	var c2: Color = d.get("ci2", y2)
	var N := 9 if lod == 0 else 5
	var kart := 38 if yakin else (22 if lod == 0 else 12)
	# öbek merkezleri: biri tepede, ötekiler zarfın çevresinde iki sıra
	var ob: Array = [[tc + Vector3(0, tH * 0.42, 0), tR * 0.5]]
	for i in N - 1:
		var a := i * 2.39996 + rn.randf_range(-0.3, 0.3)
		var ust := i % 3 == 2
		var uz := tR * (rn.randf_range(0.34, 0.46) if ust else rn.randf_range(0.52, 0.66))
		ob.append([tc + Vector3(cos(a) * uz, tH * (rn.randf_range(0.2, 0.42) if ust else rn.randf_range(-0.42, 0.08)), sin(a) * uz),
			tR * rn.randf_range(0.38, 0.5) * (1.0 if lod == 0 else 1.16)])
	var kok := maxi(1, int(d["kok"])) if lod == 0 else 1
	var tep := Vector3(0, gh, 0) + egik * (gh / maxf(float(d["tc"]), 0.1))
	for j in kok:
		var ay := Vector3.ZERO if kok == 1 else Vector3(cos(j * TAU / kok + ea), 0, sin(j * TAU / kok + ea)) * maxf(0.2, gr * 1.6)
		if yakin:
			var bel := ay * 0.75 + (tep * 0.55) + Vector3(sin(j * 2.1 + ea), 0, cos(j * 1.7 + ea)) * gr * 0.35
			g.dal(ay * 0.9 + Vector3(0, -0.3, 0), bel, gr * (1.25 if kok == 1 else 0.95), gr * 0.78, kb, 9)
			g.cekirdek(bel, Vector3.ONE * gr * 0.8, kb, 0.0, 8, 4)
			g.dal(bel, tep + ay * 0.12, gr * 0.78, gr * 0.62, kb.darkened(0.05), 9)
			if j == 0:
				g.cekirdek(tep, Vector3(gr * 0.8, gr * 0.7, gr * 0.8), kb.darkened(0.08), 0.0, 8, 4)
			continue
		g.dal(ay * 0.6 + Vector3(0, -0.3, 0), tep + ay, gr * (1.25 if kok == 1 else 0.85), gr * 0.7, kb, 7 if lod == 0 else 5)
	for i in ob.size():
		var m: Vector3 = ob[i][0]
		var r: float = ob[i][1]
		if lod == 0 or i % 2 == 1:
			if yakin:      # dal önce yana, sonra yukarı kıvrılır; ucunda iki ince sürgün
				var or1 := tep.lerp(m, 0.5) - Vector3(0, (m.y - tep.y) * 0.12, 0) + Vector3(sin(i * 3.1), 0, cos(i * 2.3)) * gr * 0.5
				g.dal(tep - Vector3(0, gr * 0.3, 0), or1, gr * 0.42, gr * 0.27, kb, 6)
				g.cekirdek(or1, Vector3.ONE * gr * 0.28, kb, 0.0, 6, 3)
				g.dal(or1, m, gr * 0.27, gr * 0.1, kb, 5)
				g.dal(or1, m + Vector3(cos(i * 1.9), -0.15, sin(i * 1.9)) * r * 0.75, gr * 0.17, gr * 0.05, kb, 4)
			else:
				g.dal(tep - Vector3(0, gh * 0.1, 0), m, gr * 0.45, gr * 0.16, kb, 4)
		var cicek := cio > 0.0 and fposmod(i * 0.618 + 0.21, 1.0) < cio
		var koyu := (c1.lerp(y1, 0.35) if cicek else y1).darkened(0.42)
		var cr := r * (0.56 if yakin else 0.74)
		g.cekirdek(m, Vector3(cr, cr * yas, cr), y1.darkened(0.3) if yakin else koyu, 0.5, 6 if lod == 0 else 5, 4 if lod == 0 else 3)
		for q in kart:
			var y := 1.0 - 2.0 * (q + 0.5) / kart
			var a: float = q * 2.39996 + i * 1.3 + rn.randf_range(-0.25, 0.25)
			var dd := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var yatik := (dd + Vector3(rn.randf_range(-0.75, 0.75), rn.randf_range(-0.55, 0.55), rn.randf_range(-0.75, 0.75))).normalized()
			var yan := yatik.cross(Vector3.UP if absf(yatik.y) < 0.92 else Vector3.RIGHT).normalized().rotated(yatik, rn.randf() * TAU)
			var ck := cicek and rn.randf() > float(d.get("yy", 0.0))
			var al := (c1 if ck else y1).darkened(0.3)
			var us := (c2 if ck else y2.lerp(y1, rn.randf() * 0.35)).darkened(0.06)
			if yakin:      # iç ve dış iki sıra: aralardan çekirdek değil arkadaki yaprak görünür
				g.kart(m + dd * Vector3(r, r * yas, r) * (0.84 if q % 3 != 0 else 0.6), dd, yan, yatik.cross(yan), r * rn.randf_range(0.36, 0.5), al, us, tc, 0.9)
			else:
				g.kart(m + dd * Vector3(r, r * yas, r) * 0.8, dd, yan, yatik.cross(yan), r * (rn.randf_range(0.5, 0.64) if lod == 0 else rn.randf_range(0.62, 0.78)), al, us, tc, 0.9)
	_ag[k] = g.bitir(mat())
	return _ag[k]


## tur: "cinar" | "servi" | "cam" | "cali"; boy: metre (taban y = 0)
## Gövde ölçüsü (yarıçap, boy; m): Scenery.scatter ağacı bununla katı yapar. Servinin yaprağı yere kadar iner: gövdeden geniş
static func govde_olcu(tur: String, boy: float) -> Vector2:
	match tur:
		"servi":
			return Vector2(boy * 0.05, boy * 0.45)
		"cinar":
			return Vector2(boy * 0.042, boy * 0.36)
		"cam":
			return Vector2(boy * 0.042, boy * 0.6)
	return Vector2.ZERO


static func ag(tur: String, boy: float) -> ArrayMesh:
	var yeni := not _ag.has("%s|%.1f" % [tur, boy])
	var m := _ag_kur(tur, boy)
	if yeni and govde_olcu(tur, boy) != Vector2.ZERO:
		m.set_meta("govde", govde_olcu(tur, boy))
	return m


static func _ag_kur(tur: String, boy: float) -> ArrayMesh:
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

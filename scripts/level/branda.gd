extends MeshInstance3D
## BRANDA / ÖRTÜ: yerde rulo duran bez, ser(k) ile önündeki yığının üstüne açılır ve altındakinin biçimini alır (araba, sandık,
## top, sökülmüş makine). Kendi yerelinde -z ucundan +z ucuna açılır; yön için düğümü döndür.
## Kurulum: var b := Branda.kur(ust, Rect2(x, z, en, boy), altindakiler, {"renk": Color("6b5a3a")}); b.ser(0..1) ya da b.ac(1.7)
## altindakiler: {"kutu": Rect2, "y": üstü, "kose": kesik köşe |x|+|z| sınırı}, {"boru": [x0, x1], "z":, "y": ekseni, "r":} ya da Node3D
##   (sınır kutusu alınır). Ayarlar: renk, sik (örgü aralığı, m), egim (bezin gerildiği en dik eğim), rulo (yarıçap), puruz

var alan := Rect2(-1, -1, 2, 2)
var egim := 1.2
var rulo := 0.095
var _n := Vector2i(40, 40)
var _h := PackedFloat32Array()


static func kur(ust: Node3D, yer: Rect2, altindakiler: Array, ayar := {}) -> MeshInstance3D:
	var b := new()
	b.alan = yer
	b.egim = ayar.get("egim", 1.2)
	b.rulo = ayar.get("rulo", 0.095)
	var sik: float = ayar.get("sik", 0.05)
	b._n = Vector2i(maxi(8, ceili(yer.size.x / sik) + 1), maxi(8, ceili(yer.size.y / sik) + 1))
	ust.add_child(b)
	b.material_override = kumas(ayar.get("renk", Color("2b4a66")), ayar.get("puruz", 0.5))
	b._yukseklik(altindakiler)
	b.ser(0.0)
	return b


static func kumas(renk: Color, puruz := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = puruz
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := FastNoiseLite.new()
	g.seed = 5
	g.frequency = 0.02
	g.fractal_octaves = 4
	var nt := NoiseTexture2D.new()
	nt.noise = g
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 3.0
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.35
	m.uv1_scale = Vector3(2.0, 2.0, 1.0)
	var ig := FastNoiseLite.new()
	ig.seed = 77
	ig.frequency = 0.008
	var it := NoiseTexture2D.new()
	it.noise = ig
	it.seamless = true
	var rk := Gradient.new()
	rk.set_color(0, Color(0.62, 0.62, 0.60))
	rk.set_color(1, Color(1.1, 1.1, 1.06))
	it.color_ramp = rk
	m.albedo_texture = it
	return m


func _kutular(altindakiler: Array) -> Array:
	var cik := []
	for a: Variant in altindakiler:
		if a is Dictionary:
			cik.append(a)
			continue
		var kok := a as Node3D
		if kok == null:
			continue
		var ag := kok.find_children("*", "MeshInstance3D", true, false)
		if kok is MeshInstance3D:
			ag.append(kok)
		for m: MeshInstance3D in ag:
			var k := (global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			cik.append({"kutu": Rect2(k.position.x, k.position.z, k.size.x, k.size.z), "y": k.end.y})
	return cik


func _yukseklik(altindakiler: Array) -> void:
	var kutular := _kutular(altindakiler)
	var nx := _n.x
	var nz := _n.y
	_h.resize(nx * nz)
	for j in nz:
		for i in nx:
			var p := alan.position + Vector2(i / float(nx - 1), j / float(nz - 1)) * alan.size
			var h := 0.015
			for a: Dictionary in kutular:
				if a.has("boru"):
					var u := absf(p.y - float(a["z"]))
					var r: float = a["r"]
					if u < r and p.x > float(a["boru"][0]) and p.x < float(a["boru"][1]):
						h = maxf(h, float(a["y"]) + sqrt(r * r - u * u))
					continue
				var k: Rect2 = a["kutu"]
				if not k.has_point(p):
					continue
				var o := (p - k.get_center()).abs()
				if o.x + o.y <= float(a.get("kose", INF)):
					h = maxf(h, float(a["y"]))
			_h[j * nx + i] = h
	var ham := _h.duplicate()
	var dx := alan.size.x / (nx - 1)
	var dz := alan.size.y / (nz - 1)
	for gecis in 2:      # bez tepelerden aşağı gerilir
		for jj in nz:
			for ii in nx:
				var j := jj if gecis == 0 else nz - 1 - jj
				var i := ii if gecis == 0 else nx - 1 - ii
				var h := _h[j * nx + i]
				for y: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
					var a := i + (y.x if gecis == 0 else -y.x)
					var b := j + (y.y if gecis == 0 else -y.y)
					if a >= 0 and a < nx and b >= 0 and b < nz:
						h = maxf(h, _h[b * nx + a] - egim * Vector2(y.x * dx, y.y * dz).length())
				_h[j * nx + i] = h
	for gecis in 2:      # yumuşar; altındakine girmez
		var e := _h.duplicate()
		for j in range(1, nz - 1):
			for i in range(1, nx - 1):
				var o := j * nx + i
				_h[o] = maxf(ham[o] + 0.012, (e[o] * 2.0 + e[o - 1] + e[o + 1] + e[o - nx] + e[o + nx]) / 6.0)
	for j in nz:      # kırışıklar
		for i in nx:
			var x := i * dx
			var z := j * dz
			_h[j * nx + i] += (0.5 + 0.5 * sin(x * 13.0 + sin(z * 5.0) * 1.6)) * 0.016 + (0.5 + 0.5 * sin(z * 17.0 + x * 7.0)) * 0.009


## Açılan ucun z'si (düğümün yerelinde)
func on(k: float) -> float:
	return lerpf(alan.position.y + rulo, alan.end.y, k)


## Çeken iki elin yeri: [sol, sağ, tutulan kenarın yönü], rulonun üstünde. kay: ortadan yana kayma; y: verilirse hep o yükseklik
func el(k: float, kay := 0.0, y := INF, aralik := 0.44) -> Array:
	var x := alan.get_center().x + kay
	var l: Array = [0, 0, Vector3.RIGHT]
	for i in 2:
		var px := x + aralik * (i - 0.5)
		var r0 := lerpf(rulo, 0.03, k)
		l[i] = Vector3(px, _boy(px, k) + r0 * 1.5 if y == INF else y, on(k) + r0 * 0.5)      # rulonun sırtı (eller 62 cm'de boşluğu tutuyordu)
	return l


## Açılan ucun altındaki bezin yüksekliği
func _boy(x: float, k: float) -> float:
	var i := clampi(roundi((x - alan.position.x) / alan.size.x * (_n.x - 1)), 0, _n.x - 1)
	var s := clampf(k, 0.0, 1.0) * (_n.y - 1)
	var s0 := mini(int(s), _n.y - 2)
	return lerpf(_h[s0 * _n.x + i], _h[(s0 + 1) * _n.x + i], s - s0) if k > 0.0 else 0.012


## Kendi başına açılır
func ac(sure := 1.7) -> Tween:
	var tw := create_tween()
	tw.tween_method(ser, 0.0, 1.0, sure)
	return tw


func ser(k: float) -> void:
	var nx := _n.x
	var nz := _n.y
	var dz := alan.size.y / (nz - 1)
	var s := k * (nz - 1)
	var s0 := mini(int(s), nz - 2)
	var r0 := lerpf(rulo, 0.03, k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz:
		var e := maxf(0.0, (j - s) * dz)
		var aci := e / r0
		var r := r0 * (1.0 - 0.5 * minf(1.0, aci / (TAU * 5.0)))
		for i in nx:
			var u := i / float(nx - 1)
			var x := alan.position.x + u * alan.size.x
			st.set_uv(Vector2(u, j / float(nz - 1)))
			if j <= s:
				st.add_vertex(Vector3(x, _h[j * nx + i], alan.position.y + j * dz))
			else:
				var h := lerpf(_h[s0 * nx + i], _h[(s0 + 1) * nx + i], s - s0) if k > 0.0 else 0.012
				st.add_vertex(Vector3(x, h + r0 - r * cos(aci), alan.position.y + s * dz + r * sin(aci)))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			for q: int in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	mesh = st.commit()

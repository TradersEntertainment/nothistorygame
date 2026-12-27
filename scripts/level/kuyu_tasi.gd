extends RefCounted
## Kuyu başının taş döşemesi: bileziğin çevresinde iki sıra, elle yontulmuş, araları açık yassı taş. Kimi taş eksiktir,
## her biri kendi yerinin toprağına oturur ve biraz yan yatar (kuyu çıplak toprağın ortasına bırakılmış gibi duruyordu).
const MD := preload("res://scripts/level/mekan_doku.gd")
const RENK := Color("a59b8b")
const UST := 0.125          # taşın üstü: zemin katmanı (IstMahalleDoku._zy) araziden 6–9,5 cm yukarıda


## host: kuyunun yeri (dönüşümü şehrin çerçevesinde). r: döşemenin dış yarıçapı
static func kur(host: Node3D, tohum: int, r := 2.3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([tohum, "kuyu"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var orta := lerpf(0.78, r, 0.44)
	for sira: Array in [[0.78, orta, 9, 0.0], [orta + 0.05, r, 14, 0.28]]:
		var n: int = sira[2]
		var a0 := rng.randf() * TAU
		for i in n:
			var a := a0 + (i + rng.randf_range(-0.12, 0.12)) * TAU / n
			var b := a0 + (i + 1 + rng.randf_range(-0.12, 0.12)) * TAU / n
			var r0 := float(sira[0]) + rng.randf_range(0.0, 0.05)
			var r1 := float(sira[1]) + rng.randf_range(-0.14, 0.1)
			var don := rng.randf_range(-0.03, 0.03)
			var yat := Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03))
			var ton := rng.randf_range(0.8, 1.06)
			if rng.randf() < float(sira[3]):
				continue
			var der := 0.022 / r0                       # iki yandan derz payı
			_tas(st, host, [Vector2.from_angle(a + der) * r0, Vector2.from_angle((a + b) * 0.5) * (r0 + 0.01), Vector2.from_angle(b - der) * r0,
				Vector2.from_angle(b - der + don) * r1, Vector2.from_angle((a + b) * 0.5) * (r1 + rng.randf_range(0.0, 0.07)), Vector2.from_angle(a + der + don) * r1],
				yat, Color(ton, ton * rng.randf_range(0.97, 1.0), ton * rng.randf_range(0.93, 1.0)))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "KuyuDoseme"
	mi.mesh = st.commit()
	mi.material_override = MD.tas_mat(RENK, true)
	host.add_child(mi)


## Tek taş: üstü düz, kenarı 2,5 cm pahlı, yanları toprağa gömülü
static func _tas(st: SurfaceTool, host: Node3D, p: Array, yat: Vector2, ton: Color) -> void:
	var o := Vector2.ZERO
	for q: Vector2 in p:
		o += q / p.size()
	var w := host.transform * Vector3(o.x, 0, o.y)
	var y := IstGeo.h(w.x, w.z) - host.position.y + UST
	var ust := []
	var kenar := []
	var alt := []
	for q: Vector2 in p:
		var d := q - o
		var e := y + d.dot(yat)
		ust.append(Vector3(q.x - d.x * 0.06, e, q.y - d.y * 0.06))
		kenar.append(Vector3(q.x, e - 0.025, q.y))
		alt.append(Vector3(q.x, y - 0.24, q.y))
	var m := Vector3(o.x, y, o.y)
	st.set_color(ton)
	for i in p.size():
		var j := (i + 1) % p.size()
		for v: Vector3 in [m, ust[j], ust[i], ust[i], kenar[j], kenar[i], ust[i], ust[j], kenar[j], kenar[i], alt[j], alt[i], kenar[i], kenar[j], alt[j]]:      # köşeler üstten bakınca saat yönünün tersine dizili
			st.add_vertex(v)

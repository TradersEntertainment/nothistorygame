extends RefCounted
## Taş döşemenin toprakta biten kenarı: döşeme cetvelle kesilmiş gibi dümdüz bitiyordu (24 ve açık dünyada sarayın sokağı).
## Kenardan dışarı kopmuş, toprağa yarı gömülü taşlar taşar; içeri doğru da toprak girintili çıkıntılı yayılır.
const MD := preload("res://scripts/level/mekan_doku.gd")
const TAS := Color("8f836c")
const TOPRAK := Color(0.50, 0.435, 0.345)
const GORUS := 90.0

static var _toz: StandardMaterial3D


## a → b: kenar çizgisi (host yereli, y: döşemenin üstü); dis: döşemenin dışına bakan birim yön
static func kur(host: Node3D, a: Vector3, b: Vector3, dis: Vector3, tohum: int) -> void:
	var boy := a.distance_to(b)
	if boy < 1.0:
		return
	var u := (b - a) / boy
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([tohum, "kenar"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# [adım, en yakın, en uzak, en küçük, en büyük yarıçap, eksik olma payı]: kenara yaslanan sıra, kopmuş taşlar, uzağa saçılan ufaklar
	for s: Array in [[0.52, 0.02, 0.22, 0.20, 0.34, 0.16], [0.95, 0.36, 0.95, 0.12, 0.27, 0.34], [2.3, 0.9, 2.3, 0.07, 0.17, 0.30]]:
		var x := rng.randf() * float(s[0])
		while x < boy:
			var uz := rng.randf_range(s[1], s[2])
			var c := a + u * x + dis * uz - Vector3(0, 0.06 * smoothstep(0.15, 0.6, uz), 0)      # dışarıdaki toprak döşemeden 6-8 cm alçak
			var r := rng.randf_range(s[3], s[4])
			x += float(s[0]) * rng.randf_range(0.7, 1.3)
			if rng.randf() >= float(s[5]):
				_tas(st, c, r, rng)
	st.generate_normals()
	_ekle(host, "KaldirimKenar", st.commit(), MD.tas_mat(TAS, true))

	var sz := SurfaceTool.new()
	sz.begin(Mesh.PRIMITIVE_TRIANGLES)
	sz.set_normal(Vector3.UP)
	var n := maxi(2, int(boy / 0.35))
	var gn := FastNoiseLite.new()
	gn.seed = tohum
	gn.frequency = 0.42
	var on := []
	for i in n + 1:
		var p := a + u * (boy * i / n) + Vector3(0, 0.007, 0)
		var g := 0.28 + 1.25 * maxf(gn.get_noise_1d(boy * i / n) + 0.30, 0.0)
		var sat := [[p + dis * 0.05, 0.94], [p - dis * g * 0.5, 0.72], [p - dis * g, 0.0]]
		if i > 0:
			for k in 2:
				for q: Array in [on[k], sat[k], sat[k + 1], on[k], sat[k + 1], on[k + 1]] if u.cross(dis).y > 0.0 else [on[k], sat[k + 1], sat[k], on[k], on[k + 1], sat[k + 1]]:
					var v: Vector3 = q[0]
					sz.set_color(Color(1, 1, 1, float(q[1])))
					sz.set_uv(Vector2(v.x, v.z) / 1.9)
					sz.add_vertex(v)
		on = sat
	_ekle(host, "KaldirimToz", sz.commit(), _toz_mat())


static func _ekle(host: Node3D, ad: String, ag: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = ag
	mi.material_override = mat
	mi.visibility_range_end = GORUS
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	host.add_child(mi)


## Köşeleri kırık, biraz yan yatmış, üstü yassı tek taş; pahı toprağa kadar iner
static func _tas(st: SurfaceTool, c: Vector3, r: float, rng: RandomNumberGenerator) -> void:
	var n := rng.randi_range(5, 7)
	var a0 := rng.randf() * TAU
	var en := rng.randf_range(0.68, 1.0)
	var yat := Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07))
	var ust := []
	var kenar := []
	var y := c.y + rng.randf_range(0.010, 0.032)
	for i in n:
		var q := (Vector2.from_angle(TAU * (i + rng.randf_range(-0.22, 0.22)) / n) * Vector2(1.0, en)).rotated(a0) * r * rng.randf_range(0.84, 1.08)
		ust.append(Vector3(c.x + q.x * 0.9, y + q.dot(yat), c.z + q.y * 0.9))
		kenar.append(Vector3(c.x + q.x * 1.05, c.y - 0.10, c.z + q.y * 1.05))
	var m := Vector3(c.x, y + 0.004, c.z)
	var t := rng.randf_range(0.78, 1.06)
	var renk := Color(t, t * rng.randf_range(0.95, 1.0), t * rng.randf_range(0.86, 0.96))
	var dip := Color(renk.r * 0.56, renk.g * 0.50, renk.b * 0.42)      # yanı toprağa bulanmış (ak, köşeli kâğıt parçaları gibi duruyordu)
	for i in n:
		var j := (i + 1) % n
		var q := [m, ust[i], ust[j], ust[i], kenar[i], kenar[j], ust[i], kenar[j], ust[j]]
		for s in 9:
			st.set_color(dip if s in [4, 5, 7] else (renk if s == 0 else renk.darkened(0.12)))
			st.add_vertex(q[s])


## Toprağın yayılması: kenarı gürültüyle dağılan yarı saydam toz
static func _toz_mat() -> StandardMaterial3D:
	if _toz:
		return _toz
	var fn := FastNoiseLite.new()
	fn.seed = 77
	fn.frequency = 0.02
	fn.fractal_octaves = 5
	var g := fn.get_seamless_image(256, 256)
	g.convert(Image.FORMAT_L8)
	var im := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var k := g.get_pixel(x, y).r
			var t := 0.86 + 0.26 * k
			im.set_pixel(x, y, Color(t, t * 0.99, t * 0.97, smoothstep(0.18, 0.62, k)))
	im.generate_mipmaps()
	_toz = Props.mat(TOPRAK, 0.0, true, "", false).duplicate() as StandardMaterial3D
	_toz.albedo_texture = ImageTexture.create_from_image(im)
	_toz.vertex_color_use_as_albedo = true
	return _toz

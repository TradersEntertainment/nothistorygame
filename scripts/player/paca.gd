extends RefCounted
## PAÇA: birinci şahıs tekme bacağının kotu (kalçadan bileğe, -Y boyunca). İki düz boru üst üste duruyordu: ekranın ortasında
## dokusuz lacivert bir koni, aynadaki Tolga'nın kotuyla da tutmuyordu. Diz kırışığı, paça yığılması, dikiş ve dokuma çizgisi var.
##   preload("res://scripts/player/paca.gd").kur(bacak)

const BOY := 1.03
const YARICAP := [[0.0, 0.098], [0.25, 0.091], [0.45, 0.080], [0.55, 0.077], [0.72, 0.079], [0.90, 0.074], [0.97, 0.077], [1.0, 0.081]]
const KOT := Color("3c5674")
const N := 28
const M := 64

static var _ag: ArrayMesh
static var _mal: StandardMaterial3D


static func kur(bacak: Node3D) -> MeshInstance3D:
	if _ag == null:
		_ag = _yap()
		_mal = _malzeme()
	var mi := MeshInstance3D.new()
	mi.name = "Paca"
	mi.mesh = _ag
	mi.material_override = _mal
	bacak.add_child(mi)
	return mi


static func _r(t: float) -> float:
	for i in YARICAP.size() - 1:
		if t <= YARICAP[i + 1][0]:
			return lerpf(YARICAP[i][1], YARICAP[i + 1][1], smoothstep(YARICAP[i][0], YARICAP[i + 1][0], t))
	return YARICAP[-1][1]


## a: 0 önde (-Z), ±PI/2 yanlarda; t: 0 kalça, 1 paça ağzı
static func _nokta(a: float, t: float) -> Vector3:
	var r := _r(t)
	var diz := exp(-pow((t - 0.52) / 0.07, 2.0))
	r += 0.0062 * diz * sin(t * 86.0 + 1.6 * sin(a + 0.4)) * (0.62 - 0.38 * cos(a))      # dizde kırışık, arkasında daha sık
	r += 0.0060 * smoothstep(0.78, 0.95, t) * (1.0 - smoothstep(0.985, 1.0, t)) * sin(t * 74.0 + 1.8 * sin(a + 0.7))      # paça yığılması
	r += 0.0050 * sin(a * 2.0 + t * 15.0 + 0.8 * sin(t * 9.0)) * smoothstep(0.02, 0.2, t) * (1.0 - 0.5 * diz)      # boydan çapraz bol kıvrım
	r += 0.0030 * diz * maxf(cos(a), 0.0)      # diz kapağı
	return Vector3(sin(a) * r, -t * BOY, -cos(a) * r * 1.06)


static func _yap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M + 1:
		var t := j / float(M)
		for i in N + 1:
			var a := (i / float(N)) * TAU - PI
			var e := 0.004
			var n := (_nokta(a + e, t) - _nokta(a - e, t)).cross(_nokta(a, t + e) - _nokta(a, t - e)).normalized()
			if n.dot(Vector3(sin(a), 0, -cos(a))) < 0.0:
				n = -n
			var acik := 0.20 * maxf(cos(a), 0.0) * (0.55 + 0.45 * exp(-pow((t - 0.5) / 0.16, 2.0)))      # önde ve dizde solmuş
			var c := KOT.lightened(acik).darkened(0.07 * (0.5 + 0.5 * sin(a * 5.0 + t * 31.0) * sin(t * 23.0 - a * 3.0)))      # yıkanmış kumaşın dalgası
			if absf(absf(a) - PI / 2.0) < 0.12:
				c = c.darkened(0.28)      # yan dikiş
			if t > 0.972:
				c = c.darkened(0.14) if t < 0.99 else c.lightened(0.10)      # baskı dikişi, yıpranmış ağız
			st.set_normal(n)
			st.set_uv(Vector2(i / float(N) * 15.0, t * 30.0))
			st.set_color(c)
			st.add_vertex(_nokta(a, t))
	for j in M:
		for i in N:
			var k := j * (N + 1) + i
			for v: int in [k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1]:
				st.add_index(v)
	return st.commit()


static func _malzeme() -> StandardMaterial3D:
	# dimi dokuma: çapraz iplik, arada ak iplik noktası
	var im := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var rg := RandomNumberGenerator.new()
	rg.seed = 1453
	for y in 32:
		for x in 32:
			var v := 0.90 + 0.05 * float((x + y) % 4 < 2) + rg.randf_range(-0.05, 0.05)
			im.set_pixel(x, y, Color(v, v, minf(v * 1.02, 1.0)))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.92
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

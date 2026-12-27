extends RefCounted
## Barut kesesi: namlunun deliğinden ince uzun keten kese, ağzı büzülüp iple bağlı (+Z ucu ağız).
## Kur: var k := BarutKesesi.yap({"boy": 0.5}) → Node3D (tek kese; elde taşımak için oyuncu.avuclarla)
##      BarutKesesi.yigin(host, yer, [0.28, 0.5]) → kuru kalas ızgara üstünde her boydan üçer kese
## Ayar: boy (m) · r (namlu deliğinden küçük olmalı) · ip (renk)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const BOY := 0.28
const R := 0.075
const IP_RENK := Color("7a6038")
const BOGUM := 0.075           # ağız ucundan içeride

static var _ag := {}
static var _bez_mal: StandardMaterial3D


static func yap(ayar := {}) -> Node3D:
	var boy := float(ayar.get("boy", BOY))
	var r := float(ayar.get("r", R))
	var k := Node3D.new()
	k.name = "Kese"
	var anahtar := "%.3f_%.3f" % [boy, r]
	if not _ag.has(anahtar):
		_ag[anahtar] = _kese_agi(boy, r)
	var mi := MeshInstance3D.new()
	mi.mesh = _ag[anahtar]
	mi.material_override = _bez()
	k.add_child(mi)
	var bz := boy * 0.5 - BOGUM
	var ip: Array = []
	for i in 31:
		var a := i / 30.0 * TAU * 2.5
		ip.append(Vector3(cos(a) * 0.031, sin(a) * 0.031, bz - 0.006 + 0.012 * i / 30.0))
	ip.append_array([Vector3(-0.05, -0.012, bz + 0.012), Vector3(-0.066, -0.05, bz + 0.004), Vector3(-0.069, -0.086, bz - 0.012)])
	Stage.rope_to(Stage.rope(k, Vector3.ZERO, Vector3.UP, 0.0, 0.0042, ayar.get("ip", IP_RENK)), ip)
	return k


static func _kese_agi(boy: float, yr: float) -> ArrayMesh:
	const YAN := 32
	var gr := FastNoiseLite.new()
	gr.seed = 1453
	gr.frequency = 1.0
	var bz := boy - BOGUM      # boğum (dipten)
	var hal: Array = []        # [dipten uzaklık, yarıçap, büzgü]
	for i in 9:
		var a := i / 8.0 * PI * 0.5
		hal.append([0.045 * (1.0 - cos(a)), yr * maxf(sin(a), 0.02), 0.0])
	var n := int(ceilf((bz - 0.045) / 0.016))
	for i in range(1, n + 1):
		var z := lerpf(0.045, bz, float(i) / n)
		var d := smoothstep(bz - 0.075, bz, z)
		hal.append([z, lerpf(yr, 0.026, d * d * (3.0 - 2.0 * d) if d < 1.0 else 1.0), smoothstep(bz - 0.13, bz - 0.01, z)])
	for q: Array in [[0.012, 0.03, 1.3], [0.03, 0.043, 1.6], [0.052, 0.052, 1.9], [0.07, 0.054, 2.1], [0.075, 0.048, 2.0], [0.062, 0.03, 1.4], [0.045, 0.004, 0.5]]:
		hal.append([bz + q[0], q[1], q[2]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in hal.size():
		var z: float = hal[h][0]
		var b: float = hal[h][2]
		for j in YAN + 1:
			var a := TAU * j / YAN
			var yon := Vector3(cos(a), sin(a), 0)
			var r: float = hal[h][1]
			r *= 1.0 + 0.09 * b * cos(9.0 * a + 0.6 * sin(2.0 * a)) + 0.09 * gr.get_noise_3d(yon.x * 1.4, yon.y * 1.4, z * 9.0) + 0.03 * gr.get_noise_3d(yon.x * 5.0, yon.y * 5.0, z * 30.0)
			var p := yon * r
			p.y = maxf(p.y, -yr * 0.86)      # elde ve yerde altı biraz yassı
			# Barut tozu: boğumda, ağzında ve yer yer gövdesinde
			var is_ := clampf(0.1 + 0.55 * smoothstep(0.5, 1.0, b) + 0.45 * gr.get_noise_3d(yon.x * 0.8 + 7.0, yon.y * 0.8, z * 3.0), 0.0, 0.75)
			st.set_color(Color.WHITE.lerp(Color(0.34, 0.32, 0.31), is_))
			st.set_uv(Vector2(a * yr, z) * 22.0)
			st.add_vertex(Vector3(p.x, p.y, z - boy * 0.5))
	for h in hal.size() - 1:
		for j in YAN:
			var i0 := h * (YAN + 1) + j
			for q: int in [i0, i0 + YAN + 1, i0 + 1, i0 + 1, i0 + YAN + 1, i0 + YAN + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Kaba dokunmuş keten: iplikleri dokuda (renk ve kabartma), kodda üretilir
static func _bez() -> StandardMaterial3D:
	if _bez_mal:
		return _bez_mal
	const B := 128
	var im := Image.create(B, B, true, Image.FORMAT_RGB8)
	var yk := Image.create(B, B, true, Image.FORMAT_RGB8)
	var rn := RandomNumberGenerator.new()
	rn.seed = 77
	var en: Array = []
	for i in 64:
		en.append(rn.randf_range(-0.09, 0.09))
	for y in B:
		for x in B:
			var ix := x / 8
			var iy := y / 8
			var ust: bool = (ix + iy) % 2 == 0
			var t := absf(((y if ust else x) % 8) - 3.5) / 3.5      # ipliğin ortasına uzaklık
			var e := absf(((x if ust else y) % 8) - 3.5) / 3.5
			var h := (1.0 - t * t) * (1.0 - 0.35 * e * e)
			var c: float = 0.74 + 0.2 * h + float(en[iy if ust else 32 + ix]) + rn.randf_range(-0.03, 0.03)
			im.set_pixel(x, y, Color(0.86, 0.79, 0.64) * clampf(c, 0.0, 1.1))
			yk.set_pixel(x, y, Color(h, h, h))
	yk.bump_map_to_normal_map(2.2)
	im.generate_mipmaps()
	yk.generate_mipmaps(true)
	_bez_mal = StandardMaterial3D.new()
	_bez_mal.albedo_texture = ImageTexture.create_from_image(im)
	_bez_mal.vertex_color_use_as_albedo = true
	_bez_mal.vertex_color_is_srgb = true
	_bez_mal.normal_enabled = true
	_bez_mal.normal_texture = ImageTexture.create_from_image(yk)
	_bez_mal.roughness = 0.95
	_bez_mal.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _bez_mal


## Izgara üstünde iki öbek (barut nemli taşa değmez): ikisi yan yana, biri üstlerindeki çukurda
static func yigin(host: Node3D, yer: Vector3, boylar := [BOY]) -> Node3D:
	var y := Node3D.new()
	host.add_child(y)
	y.position = yer
	var l: Array = []
	for s: float in [-0.42, 0.42]:
		l.append([Vector3(0.07, 0.06, 0.72), Vector3(s, 0.03, 0.05), Color("4c3826"), Vector3.ZERO])
	for i in 5:
		l.append([Vector3(1.12, 0.03, 0.125), Vector3(0, 0.075, -0.24 + i * 0.145), Color("6a5034").lightened(0.03 * (i % 3)), Vector3(0, [0.6, -0.8, 0.3, 1.0, -0.5][i], 0)])
	Mutfak.kalaslar(y, l)
	# Üçer kese: ikisi yan yana, biri üstlerindeki çukurda
	for b in boylar.size():
		var x := lerpf(-0.3, 0.27, float(b) / maxi(1, boylar.size() - 1)) if boylar.size() > 1 else 0.0
		for i in 3:
			var k := yap({"boy": float(boylar[b])})
			y.add_child(k)
			k.position = Vector3(x + [-0.08, 0.08, 0.0][i], 0.09 + (0.066 if i < 2 else 0.196), 0.05 + [0.0, 0.02, -0.02][i])
			k.rotation = Vector3(0, [0.03, -0.05, 0.08][i], [0.0, 0.7, 0.2][i] * 0.4)
	return y

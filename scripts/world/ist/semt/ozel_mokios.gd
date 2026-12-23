extends RefCounted
## Mokios sarnıcı (S3): çukur bostanın tabanı ve 54 tarhı. Eski tarhın yeri, çarpışması ve duvarları aynı (guneybati.gd _b_mokios);
## düz sarı taban yerine çiğnenmiş toprak, küre lahanalar yerine P16'nın lahana ve marul sıraları.
const SEMT := "Mokios sarnıcı (bostan)"
const SIRA := ["bostan_sira20_lahana", "bostan_sira20_marul"]
const PARCA := ["bostan_sira20_lahana", "bostan_sira20_marul", "incir_a", "incir_b", "servi_a", "servi_b"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const YAKIN := 22.0                   # m: bitkilerin ince ağı


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if IstSehir.active == null or not is_instance_valid(IstSehir.active):
		return
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]) == "mokios":
			_kur(ebeveyn, it)
			return
	push_error("S3MOKIOS öğe yok")


static func _kur(ebeveyn: Node3D, it: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var k := float(it["k"])
	var kok := Node3D.new()
	kok.name = "S3_mokios"
	kok.transform = Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
	ebeveyn.add_child(kok)
	# guneybati.gd _b_mokios ile aynı ölçüler
	var pw := maxf(147.0 * k, 40.0)
	var pl := maxf(170.0 * k, 46.0)
	var bl := minf(14.0, pw * 0.2)
	var px := bl + 1.8
	var nz := int((pl - 10.4) / 3.3)
	var nx := int((pw - 10.4) / px)
	var tarh: Array = []
	for j in nz:
		for i in nx:
			var c := Vector2(-((nx - 1) * px) * 0.5 + i * px, -((nz - 1) * 3.3) * 0.5 + j * 3.3)
			if absf(c.x) < 12.0 and absf(c.y) < 8.0 or absf(c.x) < bl * 0.5 + 1.2 and c.y > pl * 0.5 - 12.0:
				continue
			tarh.append(c)
	var m: ShaderMaterial = Koy._zemin_mal().duplicate()
	m.shader = Koy._golgeli().shader
	m.set_shader_parameter("cek", 0.0008)
	_taban(kok, m, pw * 0.5 - 1.1, pl * 0.5 - 1.1)
	_tarhlar(kok, m, tarh, bl)
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	for t in tarh.size():
		var parca: String = SIRA[(t / 3 + t % 3 * 2) % 2]
		var n := roundi(bl / 2.1)
		var xf: Array = []
		for i in n:
			var x: float = (tarh[t] as Vector2).x - bl * 0.5 + (i + 0.5) * bl / n
			xf.append(Transform3D(Basis(Vector3.UP, PI if r.randf() < 0.5 else 0.0).scaled(Vector3(bl / n / 2.1, r.randf_range(0.9, 1.15), 1.45)), Vector3(x, 0.215, (tarh[t] as Vector2).y)))
		S3.coklu(kok, "Tarh%d_k0" % t, Kit.ag(parca, 0), xf, [], [], 0.0, YAKIN, true)
		S3.coklu(kok, "Tarh%d_k1" % t, Kit.ag(parca, 1), xf, [], [], YAKIN, 0.0)
	# iki incir, iki servi: guneybati.gd'nin yerleri (gövde çarpışması orada)
	var hx := pw * 0.5
	var hz := pl * 0.5
	for a: Array in [["incir_a", -hx * 0.55, hz * 0.4, 0.82], ["incir_b", hx * 0.3, hz * 0.55, 0.78], ["servi_a", -hx + 3.0, -hz + 3.0, 0.58], ["servi_b", -hx + 3.0, -hz + 6.0, 0.48]]:
		var yer := Transform3D(Basis(Vector3.UP, a[1]).scaled(Vector3.ONE * float(a[3])), Vector3(a[1], 0.06, a[2]))
		S3.coklu(kok, a[0] + "_k0", Kit.ag(a[0], 0), [yer], [], [], 0.0, 40.0, true)
		S3.coklu(kok, a[0] + "_k1", Kit.ag(a[0], 1), [yer], [], [], 40.0, 160.0, true)
		S3.coklu(kok, a[0] + "_k2", Kit.ag(a[0], 2), [yer], [], [], 160.0, 0.0)
	it["holder"].child_entered_tree.connect(_izle)
	for n in it["holder"].get_children():
		_izle(n)
	print("S3MOKIOS tarh=%d ms=%.1f" % [tarh.size(), (Time.get_ticks_usec() - t0) / 1000.0])


## Eski küre ve koni bitkiler (guneybati.gd K.mm: SphereMesh, CylinderMesh) çizilmez; tarh gövdeleri kalır
static func _izle(n: Node) -> void:
	if String(n.name).begins_with("BitkiToplu"):
		(n as GeometryInstance3D).layers = 0
	if n is MultiMeshInstance3D:
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm != null and (mm.mesh is SphereMesh or mm.mesh is CylinderMesh) and mm.instance_count > 20:
			(n as MultiMeshInstance3D).layers = 0
	if not n.child_entered_tree.is_connected(_izle):
		n.child_entered_tree.connect(_izle)
	for c in n.get_children():
		_izle(c)


static func _taban(kok: Node3D, m: Material, hx: float, hz: float) -> void:
	var ad := 2.0
	var nu := int(hx * 2.0 / ad) + 2
	var nv := int(hz * 2.0 / ad) + 2
	var V: Array = []
	for j in nv:
		for i in nu:
			var p := Vector2(minf(-hx + i * ad, hx), minf(-hz + j * ad, hz))
			var kenar := minf(hx - absf(p.x), hz - absf(p.y))
			var g := 0.5 + 0.5 * sin(p.x * 0.23 + p.y * 0.11) * sin(p.y * 0.17 - p.x * 0.07)
			var ot := clampf((1.0 - smoothstep(0.5, 5.0, kenar)) * 0.9 + g * 0.25, 0.0, 1.0)
			var c := Color("a08a66").lerp(Color("8f7852"), g).lerp(Color("7f8850"), ot * ot)
			V.append([Vector3(p.x, 0.075, p.y), c, Vector2.ZERO])
	_ag(kok, "Taban", m, V, nu, nv, 1)


static func _tarhlar(kok: Node3D, m: Material, tarh: Array, bl: float) -> void:
	var V: Array = []
	for c: Vector2 in tarh:
		for z: float in [-0.8, 0.8]:
			for x: float in [-0.5, 0.5]:
				V.append([Vector3(c.x + x * bl, 0.247, c.y + z), Color("5f4a34"), Vector2(z / 0.55, 0.02)])
	_ag(kok, "TarhToprak", m, V, 2, 2, tarh.size())


## Düz yama: `kac` tane nu × nv ızgara; köşe [yer, renk, UV]
static func _ag(kok: Node3D, ad: String, m: Material, V: Array, nu: int, nv: int, kac: int) -> void:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var y := PackedFloat32Array()
	var ix := PackedInt32Array()
	for v: Array in V:
		p.append(v[0])
		n.append(Vector3.UP)
		c.append((v[1] as Color).srgb_to_linear())
		u.append(v[2])
		for i in 4:
			y.append(kok.global_position.y + (v[0] as Vector3).y)
	for q in kac:
		for j in nv - 1:
			for i in nu - 1:
				var a := q * nu * nv + j * nu + i
				ix.append_array(PackedInt32Array([a, a + 1, a + nu + 1, a, a + nu + 1, a + nu]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_CUSTOM0] = y
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	am.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	S3.isaretle(mi)
	mi.remove_meta("birlik_yok")
	kok.add_child(mi)

extends RefCounted
## Hikmet'in soygun kılığı (8.3 → 13 depo): "Gri yağmurluk, laminasyonlu kart, altında pijama." Kollarına yağmurluğun kolu
## giyilir (ağzından pijamanın kolu görünür), konuşma resminde hırka gri kumaşa döner. class_name YOK: preload ile.

const GRI := Color("626970")
static var _doku := {}


## İki kola: kolun kendi ölçüsünden bir tık geniş, kırışıklı kumaş boru; ön kol kemiğine bağlı
static func giy(player: Player) -> void:
	for r: HandRig in [player.rig, player.free_rig]:
		if r == null or r._iskelet == null or r._iskelet.has_node("Yagmurluk") or not r._kem.has("Kol"):
			continue
		var mi: MeshInstance3D = null
		for m in r._model.find_children("*", "MeshInstance3D", true, false):
			if (m as MeshInstance3D).has_meta("kol_model"):
				mi = m
		if mi == null:
			continue
		var bag := BoneAttachment3D.new()
		bag.name = "Yagmurluk"
		r._iskelet.add_child(bag)
		bag.bone_name = "Kol"
		var k := MeshInstance3D.new()
		k.mesh = _kol(mi.mesh, r._iskelet.get_bone_global_rest(r._kem["El"]).origin.z)
		k.transform = r._iskelet.get_bone_global_rest(r._kem["Kol"]).affine_inverse()
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.extra_cull_margin = 0.6
		k.set_meta("birlik_yok", true)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = GRI
		mt.vertex_color_use_as_albedo = true
		mt.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mt.specular_mode = BaseMaterial3D.SPECULAR_TOON
		mt.roughness = 0.62
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		k.material_override = mt
		bag.add_child(k)


static func _kol(ag: Mesh, bilek: float) -> ArrayMesh:
	const KES := 26
	const DILIM := 28
	var v: PackedVector3Array = ag.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var z0 := bilek + 0.046      # ağzından çizgili pijama kolu görünür
	var z1 := z0
	for p in v:
		z1 = maxf(z1, p.z)
	# Kolun ortası ve yarıçapı, boy boyunca
	var mn: Array[Vector2] = []
	var mx: Array[Vector2] = []
	for i in KES:
		mn.append(Vector2(9, 9))
		mx.append(Vector2(-9, -9))
	for p in v:
		var i := int(round((p.z - z0) / (z1 - z0) * (KES - 1)))
		if i < 0 or i >= KES:
			continue
		mn[i] = mn[i].min(Vector2(p.x, p.y))
		mx[i] = mx[i].max(Vector2(p.x, p.y))
	var orta: Array[Vector2] = []
	var yar: Array[Vector2] = []
	for i in KES:
		if mx[i].x < -1.0:
			orta.append(orta[-1] if i > 0 else Vector2.ZERO)
			yar.append(yar[-1] if i > 0 else Vector2(0.05, 0.05))
		else:
			orta.append((mn[i] + mx[i]) * 0.5)
			yar.append((mx[i] - mn[i]) * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halka := KES + 2      # ağzı içe kıvrılır
	for h in halka:
		var i := maxi(h - 2, 0)
		var a0 := maxi(i - 1, 0)
		var a1 := mini(i + 1, KES - 1)
		var o := (orta[a0] + orta[i] + orta[a1]) / 3.0
		var r := (yar[a0].max(yar[i])).max(yar[a1])
		var t := float(i) / (KES - 1)
		var z := lerpf(z0, z1 + 0.05, t)
		var pay := 0.009 + 0.006 * t
		if h == 0:
			pay = 0.004
			z += 0.012
		elif h == 1:
			pay = 0.0075
			z -= 0.002
		for k in DILIM + 1:
			var a := TAU * k / DILIM
			var kir := 0.0042 * sin(t * 46.0 + 2.2 * sin(a * 2.0 + 0.7) + 1.3 * sin(t * 17.0)) * smoothstep(0.02, 0.2, t) + 0.0014 * sin(a * 5.0 + t * 30.0)
			var d := Vector2(cos(a), sin(a))
			var q := o + d * (r + Vector2(pay + kir, pay + kir))
			var golge := 0.86 + 34.0 * kir
			if absf(t - 0.075) < 0.02:      # kol ağzının dikişi
				golge *= 0.82
			if h < 2:
				golge *= 0.6
			st.set_smooth_group(0)
			st.set_color(Color(golge, golge, golge))
			st.add_vertex(Vector3(q.x, q.y, z))
	for h in halka - 1:
		for k in DILIM:
			var p := h * (DILIM + 1) + k
			for w: int in [p, p + DILIM + 1, p + 1, p + 1, p + DILIM + 1, p + DILIM + 2]:
				st.add_index(w)
	st.generate_normals()
	return st.commit()


## Konuşma resmi: hırkanın kahverengisi gri kumaş olur (ten, saç ve pijama açık renk, etkilenmez). ac: false → eski hâli
static func portre(hud: Hud, ac: bool) -> void:
	if hud._studio == null or not hud._studio._cache.has("SPK_HIKMET"):
		return
	var n: Node3D = hud._studio._cache["SPK_HIKMET"]
	if not is_instance_valid(n):
		return
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("yagmurluk"):
			mi.material_override = mi.get_meta("yagmurluk")[0]
			mi.remove_meta("yagmurluk")
		if not ac:
			continue
		var m := mi.material_override as BaseMaterial3D
		if m == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			m = mi.get_active_material(0) as BaseMaterial3D
		if m == null or m.albedo_texture == null:
			continue
		var t := _gri(m.albedo_texture)
		if t == null:
			continue
		var y := m.duplicate() as BaseMaterial3D
		y.albedo_texture = t
		mi.set_meta("yagmurluk", [mi.material_override])
		mi.material_override = y


static func _gri(t: Texture2D) -> Texture2D:
	var id := t.get_rid().get_id()
	if _doku.has(id):
		return _doku[id]
	var im := t.get_image()
	if im == null or im.is_empty():
		return null
	im = im.duplicate()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGB8)
	im.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	var b := im.get_data()
	for i in range(0, b.size(), 3):
		var r := b[i]
		var g := b[i + 1]
		var m := b[i + 2]
		if r > m + 14 and r >= g and r + g + m < 372:      # koyu, sıcak: hırka
			var p := clampi(int((r + g + m) / 3.0 * 1.25 + 34.0), 0, 175)
			b[i] = int(p * 0.95)
			b[i + 1] = int(p * 0.99)
			b[i + 2] = mini(int(p * 1.05), 255)
	im = Image.create_from_data(512, 512, false, Image.FORMAT_RGB8, b)
	im.generate_mipmaps()
	_doku[id] = ImageTexture.create_from_image(im)
	return _doku[id]

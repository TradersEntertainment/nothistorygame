extends RefCounted
## P7 kıyası: yeni World1453.bake
const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const HIZLI := preload("res://scripts/world/ist/hizli_pisir.gd")

static func _kap(m: Material) -> HIZLI:
	var g := HIZLI.new()
	g.mat = m
	return g


static func bake(list: Array, top: Node3D, xf: Transform3D, parent: Node3D, node_name := "Baked", min_size := 0.05, max_tris := 0, flat := false,
		duz: Material = null, srgb := false) -> MeshInstance3D:
	# duz: desensiz parçaların malzemesi (yoksa duvar malzemesi: taş sırası dokulu; ahşap ve beze giydirmeyin)
	# srgb: köşe rengi sRGB okunur (albedo_color ile aynı renk). Kapalıyken yakın parçalar kaynağından çok açık çıkıyordu
	# (bembeyaz çit, sarı saman). `bake_uv` metalı malzeme (damarlı ağaç) kendi doku koordinatıyla pişer.
	var duz_m: Material = duz if duz else Dressing.duvar_mat()
	if srgb:
		duz_m = World1453.srgb_mat(duz_m)
	var groups := {}           # anahtar -> hizli_pisir.gd kabı
	var onb := {}              # ağ → açılmış yüzeyleri (aynı ortak ağ bir kez okunur)
	var gm_kok := {}           # G26: G-model kökleri (pişirilmez, kopyalanır)
	var kumas_kop := []        # bayrak düğümleri: [düğüm, dönüşüm]
	for n: MeshInstance3D in list:
		LoadingScreen.nabiz("w1453_bake")
		if n.mesh == null or not n.visible:
			continue
		var sz := n.mesh.get_aabb().size * n.scale.abs()
		if maxf(sz.x, maxf(sz.y, sz.z)) < min_size:
			continue
		var rel := Transform3D.IDENTITY
		var cur: Node = n
		var skip := false
		while cur != null and cur != top:
			if cur is Person or (cur is Node3D and not (cur as Node3D).visible):
				skip = true
				break
			if cur.has_meta("gmodel"):
				# G26: G-model pişirmeye girmez (doku ortalama renge inerdi); yakın sürümde kopyası olduğu gibi taşınır
				skip = true
				if not flat and not gm_kok.has(cur):
					gm_kok[cur] = true
				break
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		if skip:
			continue
		var t := xf * rel
		var nb := t.basis.inverse().transposed()
		if max_tris > 0 and not (n.mesh is PrimitiveMesh):
			var tc := 0
			for si in n.mesh.get_surface_count():
				tc += n.mesh.surface_get_array_index_len(si) / 3 if n.mesh.surface_get_array_index_len(si) > 0 else n.mesh.surface_get_array_len(si) / 3
			if tc > max_tris:
				var ab := n.mesh.get_aabb()
				var m0 := n.get_active_material(0) as BaseMaterial3D
				var rc := Color(0.7, 0.36, 0.26)
				if m0:
					rc = m0.albedo_color * World1453._avg(m0.albedo_texture)
				if not groups.has("flat"):
					groups["flat"] = _kap(Dressing.duvar_mat())
				var pm := PrismMesh.new()
				pm.size = ab.size
				var pt := t * Transform3D(Basis.IDENTITY, ab.get_center())
				var pa := pm.surface_get_arrays(0)
				var pv: PackedVector3Array = pa[Mesh.ARRAY_VERTEX]
				var pn: PackedVector3Array = pa[Mesh.ARRAY_NORMAL]
				var pidx: PackedInt32Array = pa[Mesh.ARRAY_INDEX]
				var pnb := pt.basis.inverse().transposed()
				var fst2: HIZLI = groups["flat"]
				for k in pidx:
					fst2.kose(pt * pv[k], (pnb * pn[k]).normalized(), Color(rc.r, rc.g, rc.b, 1.0))
				continue
		for si in n.mesh.get_surface_count():
			var m := n.get_active_material(si)
			var col := Color(0.8, 0.78, 0.74)
			var key := "flat"
			var gmat: Material = null
			if m is ShaderMaterial:
				# Kumaş (kumas.gd: tente, çadır bezi, bayrak) eskiden burada düşüyordu: tentelerin ve çadırların yalnız direği
				# kalıyordu. Yakında kendi malzemesiyle (bayrak dalgalansın diye düğüm kopyası), uzakta köşe renginde pişer.
				if (m as ShaderMaterial).shader == KUMAS.SHADER:
					_kumas_pisir(n, si, t, nb, m as ShaderMaterial, groups, kumas_kop, flat, duz_m)
				continue                  # alev, su, gölgelendiricili süs: uzak kabuğa girmez
			if m is BaseMaterial3D:
				var bm := m as BaseMaterial3D
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					continue
				if bm.emission_enabled and bm.emission_energy_multiplier > 0.5:
					continue
				col = bm.albedo_color
				if not flat and bm.albedo_texture and bm.has_meta("bake_uv"):
					key = "uv|%d" % bm.get_instance_id()
					gmat = bm
				elif bm.albedo_texture and bm.uv1_triplanar and bm.uv1_world_triplanar and not flat:
					key = "%s|%s%s" % [bm.albedo_texture.get_rid(), bm.uv1_scale, "|siva" if bm.has_meta("siva") else ""]
					if not groups.has(key):
						var gm := bm.duplicate() as StandardMaterial3D
						gm.albedo_color = Color.WHITE
						gm.vertex_color_use_as_albedo = true
						if srgb:
							gm.vertex_color_is_srgb = true
						gmat = gm
				elif bm.albedo_texture:
					col = col * World1453._avg(bm.albedo_texture)
			var a := HIZLI.acik(n.mesh, si, onb)
			if a.is_empty():
				continue
			if not groups.has(key):
				groups[key] = _kap(gmat if gmat else duz_m)
				(groups[key] as HIZLI).uvli = key.begins_with("uv|")
			# köşe renkli ağlar (canli_kit hayvanı, Dressing) eskiden düz beyaz pişiyordu
			(groups[key] as HIZLI).ekle(a, t, nb, col, m is BaseMaterial3D and (m as BaseMaterial3D).vertex_color_use_as_albedo)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	# Ayrıntı düzeyleri (ImporterMesh.generate_lods): uzaklaştıkça motor sadeleştirilmiş üçgen dizisini çizer
	var im := ImporterMesh.new()
	for key: String in groups:
		var g: HIZLI = groups[key]
		LoadingScreen.nabiz("w1453_bake")
		if not g.bos():
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, g.diziler(true), [], {}, g.mat)
	LoadingScreen.nabiz("w1453_bake")
	if im.get_surface_count() > 0:
		im.generate_lods(25.0, 60.0, [])
		mi.mesh = im.get_mesh()
	LoadingScreen.nabiz("w1453_lod")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	for kk: Array in kumas_kop:
		var kd := (kk[0] as MeshInstance3D).duplicate() as MeshInstance3D
		kd.transform = kk[1]
		kd.set_meta("no_walk", true)
		mi.add_child(kd)
	# G26: G-model kökleri pişmiş ağın yanına kopyalanır (aynı paylaşılan ağ ve malzemeler; çarpışmasız, no_walk)
	for gk: Node3D in gm_kok:
		var rel := Transform3D.IDENTITY
		var cur: Node = gk
		while cur != null and cur != top:
			if cur is Node3D:
				rel = (cur as Node3D).transform * rel
			cur = cur.get_parent()
		var kop := gk.duplicate() as Node3D
		kop.transform = xf * rel
		kop.set_meta("no_walk", true)
		for c in kop.find_children("*", "MeshInstance3D", true, false):
			c.set_meta("no_walk", true)
		mi.add_child(kop)
	return mi




static func _kumas_pisir(n: MeshInstance3D, si: int, t: Transform3D, nb: Basis, m: ShaderMaterial, groups: Dictionary,
		kop: Array, flat: bool, duz: Material) -> void:
	var arr := n.mesh.surface_get_arrays(si)
	if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] is PackedVector2Array else PackedVector2Array()
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if not flat:
		for q in uv:
			if q.y > 0.5 and (q.y < 1.5 or q.y > 9.5):
				kop.append([n, t])
				return
	var key := "flat" if flat else "kumas|%d" % m.get_instance_id()
	if not groups.has(key):
		groups[key] = _kap((duz if duz else Dressing.duvar_mat()) if flat else m)
		(groups[key] as HIZLI).uvli = not flat
		(groups[key] as HIZLI).uv2li = not flat
	var st: HIZLI = groups[key]
	var say := ix.size() if ix.size() > 0 else v.size()
	for yuz in (2 if flat else 1):
		for k in range(0, say - 2, 3):
			for q in 3:
				var j: int = k + (q if yuz == 0 else 2 - q)
				var i: int = ix[j] if ix.size() > 0 else j
				var c := cl[i] if i < cl.size() else Color.WHITE
				if not flat:
					st.uv.append(uv[i] if i < uv.size() else Vector2.ZERO)
					st.uv2.append(uv2[i] if i < uv2.size() else Vector2.ZERO)
				var nn := (nb * nr[i]).normalized() if i < nr.size() else Vector3.UP
				st.kose(t * v[i], nn if yuz == 0 else -nn, Color(c.r, c.g, c.b, 1.0))



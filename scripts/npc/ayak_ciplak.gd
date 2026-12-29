extends RefCounted
## AYAK: modelin ayakkabısını yerinde çıplak ayağa çevirir (terlik giyen kişi). Köşeler ayağın ortasına çekilir, rengi elin
## teninden alınır; ağın dizinleri ve uzak basamakları aynı kalır. Yalnız verilen kişinin ağı değişir (kopya), modele dokunulmaz.
## Kullanım: preload("res://scripts/npc/ayak_ciplak.gd").uygula(gd.skel, [ayak, parmak], el, zemin_y, ölçü) → değişen köşe sayısı

const YUKSEK := 0.11      # yerden bu yüksekliğe kadar olan köşe ayakkabıdır (üstü paça)
const EN := 0.74          # ayağın eni ve boyu, ayakkabınınkine göre
const BOY := 0.84
const TABAN := 0.022      # ayak terliğin tabanına basar (m)
const KALIN := 0.80


## `olcu`: ayakkabının ortası ve yönü (dünya): {"orta": Vector3, "ileri": Vector3}
static func uygula(skel: Skeleton3D, kemikler: Array, el: int, zemin: float, olcu: Dictionary) -> int:
	var degisen := 0
	var ileri: Vector3 = olcu["ileri"]
	var yan := Vector3.UP.cross(ileri).normalized()
	var orta: Vector3 = olcu["orta"]
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() > 0:
			continue
		var ayak := {}
		var eller := {}
		for b in mi.skin.get_bind_count():
			var kb := mi.skin.get_bind_bone(b)
			if kb < 0:
				kb = skel.find_bone(mi.skin.get_bind_name(b))
			if kb >= 0 and kb in kemikler:
				ayak[b] = skel.global_transform * skel.get_bone_global_pose(kb) * mi.skin.get_bind_pose(b)
			elif kb >= 0 and kb == el:
				eller[b] = true
		if ayak.is_empty():
			continue
		var yeni := ArrayMesh.new()
		var bu := 0
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_BONES] is PackedInt32Array:
				bu += _yuzey(arr, ayak, eller, zemin, orta, ileri, yan)
			var bicim: int = (mi.mesh as ArrayMesh).surface_get_format(s) & ((Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
					| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
					| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT) | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			yeni.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(s), arr, [], _basamaklar(mi.mesh, s), bicim)
			yeni.surface_set_material(s, mi.mesh.surface_get_material(s))
			yeni.surface_set_name(s, mi.mesh.surface_get_name(s))
		if bu > 0:
			yeni.custom_aabb = mi.mesh.custom_aabb
			mi.mesh = yeni
			degisen += bu
	return degisen


static func _yuzey(arr: Array, ayak: Dictionary, eller: Dictionary, zemin: float, orta: Vector3, ileri: Vector3, yan: Vector3) -> int:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
	@warning_ignore("integer_division")
	var n := bo.size() / maxi(1, v.size())
	var secili := PackedInt32Array()
	var ten := PackedInt32Array()
	var el_orta := Vector3.ZERO
	for i in v.size():
		if w[i * n] <= 0.5:
			continue
		var b := bo[i * n]
		if ayak.has(b):
			if ((ayak[b] as Transform3D) * v[i]).y < zemin + YUKSEK:
				secili.append(i)
		elif eller.has(b):
			ten.append(i)
			el_orta += v[i]
	if secili.is_empty():
		return 0
	# Ten: elin ortasına en yakın köşenin dokudaki yeri
	var ten_uv := Vector2.INF
	if not ten.is_empty() and uv.size() == v.size():
		el_orta /= ten.size()
		var en_az := INF
		for i in ten:
			var d := v[i].distance_squared_to(el_orta)
			if d < en_az:
				en_az = d
				ten_uv = uv[i]
	for i in secili:
		var t: Transform3D = ayak[bo[i * n]]
		var q := t * v[i]
		var d := q - orta
		q = orta + ileri * d.dot(ileri) * BOY + yan * d.dot(yan) * EN + Vector3.UP * (zemin - orta.y + TABAN + maxf(0.0, q.y - zemin) * KALIN)
		v[i] = t.affine_inverse() * q
		if ten_uv != Vector2.INF:
			uv[i] = ten_uv
	arr[Mesh.ARRAY_VERTEX] = v
	if ten_uv != Vector2.INF:
		arr[Mesh.ARRAY_TEX_UV] = uv
	return secili.size()


## Yüzeyin uzak basamakları {uzaklık: dizin}
static func _basamaklar(m: Mesh, s: int) -> Dictionary:
	var out := {}
	var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
	var iki: bool = int(d.get("vertex_count", 0)) <= 65535
	for l: Variant in d.get("lods", []):
		if not l is Dictionary:      # görüntüsüz motorda düz dizi
			continue
		var ham: PackedByteArray = l["index_data"]
		var ix := PackedInt32Array()
		if iki:
			@warning_ignore("integer_division")
			ix.resize(ham.size() / 2)
			for i in ix.size():
				ix[i] = ham.decode_u16(i * 2)
		else:
			ix = ham.to_int32_array()
		out[float(l["edge_length"])] = ix
	return out

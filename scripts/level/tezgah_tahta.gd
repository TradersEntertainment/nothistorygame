extends RefCounted
## `ordugah_tezgah` modelinin tahtası. Modelin kendi dokusu soluk griydi, üst yüzünün normalleri de kalas kenarlarına
## yayılıyordu: tezgâh oluklu sac gibi okunuyordu. Burada kahverengi, bıçak izli doku takılır, üst yüz düz ışık alır.
## Mutfak tezgâhı (un, yağ, kazan halkası): GModel hedefinde "doku": MUTFAK.

const TAHTA := "res://assets/textures/ordugah/tezgah_tahta.res"
const MUTFAK := "res://assets/textures/ordugah/tezgah_mutfak.res"


## GModel şablonu kurulurken bir kez: ağın üst yüzünü düzler, malzemeleri tahta dokusuyla değiştirir
static func sablon(mesh: Mesh, mats: Array) -> Mesh:
	if not ResourceLoader.exists(TAHTA):
		return mesh
	var t := load(TAHTA) as Texture2D
	if t == null:
		return mesh
	for i in mats.size():
		if mats[i] is BaseMaterial3D:
			var m := (mats[i] as BaseMaterial3D).duplicate() as BaseMaterial3D
			m.albedo_texture = t
			m.roughness = 0.94
			m.metallic_specular = 0.22      # göğün mavisini toplamasın
			mats[i] = m
	return _duzle(mesh)


## Yukarı bakan üçgenlerin köşeleri yalnız o üçgenlerin yönünü alır: kalasın yüzü düz, pahı yumuşak kalır
static func _duzle(mesh: Mesh) -> Mesh:
	var im := ImporterMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_INDEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (arr[Mesh.ARRAY_NORMAL] is PackedVector3Array) or not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array):
			return mesh
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var top := PackedVector3Array()
		top.resize(v.size())
		for t in range(0, ix.size() - 2, 3):
			var f := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			if f.length_squared() > 1e-14 and f.normalized().y > 0.93:
				for k in 3:
					top[ix[t + k]] += f
		for i in n.size():
			if top[i] != Vector3.ZERO:
				n[i] = top[i].normalized()
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TANGENT] = null
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mesh.surface_get_material(si))
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()

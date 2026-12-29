extends SceneTree
## KOLU HAFİFLET: oyuncunun kolu 50 bin üçgendir ve kameranın dibinde durduğu için motor hep en ağır basamağı çizer (iki kol 100 bin üçgen).
## Burada motorun kendi sadeleştiricisiyle EN_COK üçgenin altındaki ilk basamak alınır, kullanılmayan köşeler atılır; iskelet ve deri aynı kalır.
##   godot --headless --path <demo> -s alet/kol_ince.gd        (kol değişince bir kez)   → pismis/kol_ince.scn
## Asıl kol (kisi/kol_tolga.glb) pakete girmez (export_presets.cfg "exclude_filter").

const KOL := "res://kisi/kol_tolga.glb"
const EN_COK := 16000

func _init() -> void:
	var g := (load(KOL) as PackedScene).instantiate()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var a := mi.mesh.surface_get_arrays(0)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 0.0, [])
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var ilk := ix.size() / 3
		for i in im.get_surface_lod_count(0):
			ix = im.get_surface_lod_indices(0, i)
			print("KOL basamak ", i, " ", ix.size() / 3)
			if ix.size() / 3 <= EN_COK:
				break
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _topla(a, ix), [], {}, mi.mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		m.surface_set_material(0, mi.mesh.surface_get_material(0))
		m.custom_aabb = mi.mesh.get_aabb()
		mi.mesh = m
		print("KOL %s %d -> %d ucgen" % [mi.name, ilk, ix.size() / 3])
	var p := PackedScene.new()
	p.pack(g)
	print("KOL kayit ", error_string(ResourceSaver.save(p, "res://pismis/kol_ince.scn", ResourceSaver.FLAG_COMPRESS)))
	g.free()
	quit()


## Yalnız kullanılan köşeler kalır (her dizi köşe başına kaç sayı tutuyorsa öyle taşınır)
static func _topla(a: Array, ix: PackedInt32Array) -> Array:
	var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var yeni := PackedInt32Array()
	yeni.resize(n)
	yeni.fill(-1)
	var sira := PackedInt32Array()
	var y_ix := PackedInt32Array()
	for i in ix:
		if yeni[i] < 0:
			yeni[i] = sira.size()
			sira.append(i)
		y_ix.append(yeni[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if k == Mesh.ARRAY_INDEX or a[k] == null:
			continue
		var kac: int = a[k].size() / n
		var d: Variant = a[k].duplicate()
		d.resize(sira.size() * kac)
		for j in sira.size():
			for q in kac:
				d[j * kac + q] = a[k][sira[j] * kac + q]
		b[k] = d
	b[Mesh.ARRAY_INDEX] = y_ix
	return b

extends SceneTree
## parçaları ikili dökme: her satır [ad]; dosya r/<ad>.bin: yüzey sayısı, sonra malzeme adı, köşeler, dizin
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
func _initialize() -> void:
	Kiyi.hazirla()
	for ad: String in OS.get_cmdline_user_args():
		if not Kit.var_mi(ad):
			print("S2 YOK ", ad); continue
		var m := Kit.ag(ad, 0)
		var f := FileAccess.open("/tmp/claude-0/s/545219986531/scratchpad/y4/r/%s.bin" % ad, FileAccess.WRITE)
		f.store_32(m.get_surface_count())
		for s in m.get_surface_count():
			var mk := "?"
			for q: String in Kit._mal:
				if Kit._mal[q] == m.surface_get_material(s): mk = q.get_slice("|", 1)
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			f.store_buffer(mk.rpad(16).to_ascii_buffer())
			f.store_32(v.size()); f.store_32(ix.size())
			var B := PackedFloat32Array()
			for i in v.size():
				var k := c[i] if not c.is_empty() else Color(1, 0, 0, 0)
				B.append_array([v[i].x, v[i].y, v[i].z, n[i].x, n[i].y, n[i].z, u[i].x, u[i].y, k.r, k.g, k.b, k.a])
			f.store_buffer(B.to_byte_array()); f.store_buffer(ix.to_byte_array())
	print("S2 DOK bitti")
	quit()
func _process(_d: float) -> bool:
	return true

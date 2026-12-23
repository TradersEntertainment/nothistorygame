extends SceneTree
## uret.py'nin ham ağı → assets/ist3d/s3/*.res (sıkıştırılmış ArrayMesh; malzeme çalışırken takılır)
##   godot --headless --path . -s docs/_kanit_semt/s3/arac/ufuk/yaz.gd -- HAM.bin assets/ist3d/s3/ufuk.res
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[0], FileAccess.READ)
	f.seek(4)
	var m := ArrayMesh.new()
	var top := 0
	while f.get_position() < f.get_length():
		var nv := f.get_32()
		var ni := f.get_32()
		var p := f.get_buffer(nv * 12).to_float32_array()
		var n := f.get_buffer(nv * 12).to_float32_array()
		var c := f.get_buffer(nv * 4)
		var u := f.get_buffer(nv * 8).to_float32_array()
		var idx := f.get_buffer(ni * 4).to_int32_array()
		var V := PackedVector3Array()
		var N := PackedVector3Array()
		var C := PackedColorArray()
		var U := PackedVector2Array()
		for i in nv:
			V.append(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]))
			N.append(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]))
			C.append(Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
			U.append(Vector2(u[i * 2], u[i * 2 + 1]))
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = V
		d[Mesh.ARRAY_COLOR] = C
		d[Mesh.ARRAY_INDEX] = idx
		if m.get_surface_count() == 0:
			d[Mesh.ARRAY_NORMAL] = N
		else:
			d[Mesh.ARRAY_TEX_UV] = U
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		top += ni / 3
	m.resource_name = a[1].get_file().get_basename()
	ResourceSaver.save(m, "res://" + a[1], ResourceSaver.FLAG_COMPRESS)
	print("UFUKYAZ %s yuzey=%d ucgen=%d bayt=%d kutu=%s" % [a[1], m.get_surface_count(), top, FileAccess.get_file_as_bytes("res://" + a[1]).size(), m.get_aabb()])
	quit()

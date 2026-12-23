extends SceneTree
## ham ikili (geo.py yaz) → ArrayMesh .res. godot --headless --path . -s docs/_ajan/blender/lagim/paketle.gd -- <ham dizin> <res:// çıktı dizini> [ad…]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ad: Array = Array(a.slice(2))
	if ad.is_empty():
		for f in DirAccess.get_files_at(a[0]):
			if f.ends_with(".bin"):
				ad.append(f.get_basename())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(a[1]))
	for k: String in ad:
		var f := FileAccess.open(a[0].path_join(k + ".bin"), FileAccess.READ)
		var n := f.get_32()
		var t := f.get_32()
		var p := _v3(f.get_buffer(n * 12).to_float32_array())
		var nn := _v3(f.get_buffer(n * 12).to_float32_array())
		var uv := _v2(f.get_buffer(n * 8).to_float32_array())
		var uv2 := _v2(f.get_buffer(n * 8).to_float32_array())
		var rf := f.get_buffer(n * 16).to_float32_array()
		var r := PackedColorArray()
		r.resize(n)
		for i in n:
			r[i] = Color(rf[i * 4], rf[i * 4 + 1], rf[i * 4 + 2], rf[i * 4 + 3])
		var ix := f.get_buffer(t * 12).to_int32_array()
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = p
		d[Mesh.ARRAY_NORMAL] = nn
		d[Mesh.ARRAY_TEX_UV] = uv
		d[Mesh.ARRAY_TEX_UV2] = uv2
		d[Mesh.ARRAY_COLOR] = r
		d[Mesh.ARRAY_INDEX] = ix
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, null, k, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)      # 16 bitlik konum ve uv: yarı boy
		if t > 1500:                  # uzakta seyrelen ağ (kenar köşeleri kilitli: dilim ekleri açılmaz)
			im.generate_lods(25.0, 60.0, [])
		var lod := ""
		for i in im.get_surface_lod_count(0):
			lod += " %d" % (im.get_surface_lod_indices(0, i).size() / 3)
		var m := im.get_mesh()
		m.resource_name = k
		var yol := a[1].path_join(k + ".res")
		var e := ResourceSaver.save(m, yol, ResourceSaver.FLAG_COMPRESS)
		print(k, " köşe ", n, " üçgen ", t, " kayıt ", e, " lod", lod, " bayt ", FileAccess.open(yol, FileAccess.READ).get_length())
	quit()


func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(f.size() / 3)
	for i in o.size():
		o[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return o


func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	o.resize(f.size() / 2)
	for i in o.size():
		o[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return o

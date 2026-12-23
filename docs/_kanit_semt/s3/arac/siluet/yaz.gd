extends SceneTree
## İkili ağ → sıkıştırılmış .res: godot --headless --path . -s docs/_kanit_semt/s3/arac/siluet/yaz.gd -- sur KLASÖR   (ya da eski)
func _init() -> void:
	var ar := OS.get_cmdline_user_args()
	var ad := ar[0]
	var f := FileAccess.open(ar[1].path_join(ad + ".bin"), FileAccess.READ)
	var nv := f.get_32()
	var ni := f.get_32()
	var P := f.get_buffer(nv * 32).to_float32_array()
	var K := f.get_buffer(nv * 4)
	var E2 := f.get_buffer(nv * 4).to_float32_array()
	var ix := f.get_buffer(ni * 4).to_int32_array()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	for i in nv:
		var j := i * 8
		v.append(Vector3(P[j], P[j + 1], P[j + 2]))
		n.append(Vector3(P[j + 3], P[j + 4], P[j + 5]).normalized())
		u.append(Vector2(P[j + 6], P[j + 7]))
		c.append(Color8(K[i * 4], K[i * 4 + 1], K[i * 4 + 2], K[i * 4 + 3]))
		u2.append(Vector2(E2[i], 0.0))
	# Godot'ta ön yüz saat yönünde
	for i in range(0, ni, 3):
		var t := ix[i + 1]
		ix[i + 1] = ix[i + 2]
		ix[i + 2] = t
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	if ad == "eski":
		a[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var mt := ar[1].path_join(ad + "_kume.json")
	if ad == "eski":
		m.set_meta("kume", JSON.parse_string(FileAccess.get_file_as_string(mt)))
	else:
		m.set_meta("on_yer", int(JSON.parse_string(FileAccess.get_file_as_string(ar[1].path_join("sur_on.json")))))      # bu dizinden sonrası setin düz levhasını örten yer
	var yol := "res://assets/ist3d/s3/siluet_%s.res" % ad
	var h := ResourceSaver.save(m, yol, ResourceSaver.FLAG_COMPRESS)
	print("YAZ ", yol, " hata=", h, " köşe=", nv, " üçgen=", ni / 3, " bayt=", FileAccess.open(yol, FileAccess.READ).get_length(), " aabb=", m.get_aabb())
	quit(0)

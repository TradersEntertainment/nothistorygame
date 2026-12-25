extends Node3D
func _ready() -> void:
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	DirAccess.make_dir_recursive_absolute("C:/oyun/f2r/assets/textures/ordugah")
	for a in ["tahta", "mutfak"]:
		var im := Image.load_from_file("C:/oyun/kare/ajan/ordugah/tz_%s.png" % a)
		im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps()
		var t := PortableCompressedTexture2D.new()
		t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.92)
		var h := ResourceSaver.save(t, "C:/oyun/f2r/assets/textures/ordugah/tezgah_%s.res" % a)
		var g := ResourceLoader.load("C:/oyun/f2r/assets/textures/ordugah/tezgah_%s.res" % a, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		printerr("DK %s kayit=%d boy=%s" % [a, h, g.get_size() if g else "YOK"])
	var k := Node3D.new()
	add_child(k)
	var tt := Time.get_ticks_msec()
	var m := GModel.koy(k, "ordugah_tezgah", Vector3.ZERO, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2, "doku": "res://assets/textures/ordugah/tezgah_mutfak.res"}))
	printerr("DK model=%s ms=%d" % [m, Time.get_ticks_msec() - tt])
	if m:
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var mt := (mi as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			printerr("DK mat doku=%s rough=%.2f" % [mt.albedo_texture.resource_path if mt and mt.albedo_texture else "yok", mt.roughness if mt else -1.0])
	get_tree().quit()

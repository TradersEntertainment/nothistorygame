extends Node3D
## Pişmiş kalabalık askerinin uzak basamakları: eski (UV'siz) ve yeni (UV'li, yalnız en uzağı UV'siz) yan yana.
## Üçgen sayısını yazar, her uzaklıkta kare çeker. --out=klasör

func _ready() -> void:
	var o := "C:/oyun/kare"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--out="):
			o = s.substr(6)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-40, 150, 0)
	add_child(g)
	var c := Camera3D.new()
	c.fov = 70
	add_child(c)
	var P: GDScript = load("res://scripts/npc/g_deri_pisir.gd")
	var C: GDScript = load("res://scripts/npc/crowd.gd")
	var ags := [C.ottoman(Color(0.6, 0.12, 0.1)), C.ottoman(Color(0.15, 0.25, 0.5), "bork", ""), C.ottoman(Color(0.4, 0.3, 0.2), "azap"),
		C.ottoman(Color(0.5, 0.2, 0.1), "helmet"), C.byzantine(Color(0.3, 0.3, 0.4)), C.byzantine(Color(0.3, 0.3, 0.4), "bow"), C.civilian(Color(0.4, 0.5, 0.3))]
	var hep: Array[MeshInstance3D] = []
	for i in ags.size():
		var m: ArrayMesh = ags[i]
		var arr := m.surface_get_arrays(0)
		var t0 := Time.get_ticks_msec()
		var eski: Dictionary = P.lod_dizinleri(arr)
		var t1 := Time.get_ticks_msec()
		var yeni: Dictionary = P.lod_dizinleri_kisi(arr)
		var t2 := Time.get_ticks_msec()
		print("LODLEKE %d %s tam=%d ESKI(%d ms) %s YENI(%d ms) %s" % [i, m.get_meta("gderi", "-"), (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, t1 - t0, _yaz(eski), t2 - t1, _yaz(yeni)])
		for k in 2:
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], [eski, yeni][k])
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.material_override = C.mat_for(m)
			mi.position = Vector3((i - 3) * 1.1, [1.15, -1.15][k] - 0.9, 0)
			mi.rotation.y = [0.0, PI, 0.5, PI][i % 4]
			add_child(mi)
			hep.append(mi)
	for u in [4.0, 7.0, 10.0, 14.0, 20.0, 30.0]:
		c.position = Vector3(0, 0, u)
		c.fov = clampf(rad_to_deg(2.0 * atan(2.6 / u)), 5.0, 70.0)
		# basamak ekrandaki boya bakar: gerçek oyundaki 70 derece görüşe denk eşik
		var kat := tan(deg_to_rad(35.0)) / tan(deg_to_rad(c.fov * 0.5))
		get_viewport().mesh_lod_threshold = kat
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(o.path_join("lodleke_%02d.jpg" % int(u)), 0.94)
		print("LODKARE %d ucgen=%d" % [int(u), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


func _yaz(l: Dictionary) -> String:
	var ks := l.keys()
	ks.sort()
	return " ".join(ks.map(func(k): return "%.4f:%d" % [float(k), (l[k] as PackedInt32Array).size() / 3]))

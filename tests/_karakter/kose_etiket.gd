extends Node3D
## 0.99.144 tanı: GLB dinlenme pozunda verilen köşelere (dosya: "indeks x y z t" satırları, GLB sahne uzayı) küçük küre
## ve indeks yazısı; bileğin çevresinden 8 açıdan kare. Manşet yaprağının köşelerini bulmak için.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1400x1000 res://tests/_karakter/kose_etiket.tscn --
##   kareler=<dizin> model=nihat2 yan=L_ dosya=<aday.txt>

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


## kimlik=1 bit=<g>: bileğe (merkez, yarıçap r) yakın her üçgen (sıra k + 1) g. geçişte k'nin 3g..3g+2 bitleriyle tam
## açık/kapalı renkte, öbürleri siyah; ışıksız, ton eşlemesiz. Geçişler birleşince k okunur. <dizin>/ucgen.txt
## ("k x1 y1 z1 x2 y2 z2 x3 y3 z3", dünya uzayı). Aynı açıların olağan karesiyle yan yana okunur.
func _kimlik(m: Node3D, dir: String, merkez: Vector3, r: float, gecis: int) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	add_child(we)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dosya := FileAccess.open(dir.path_join("ucgen.txt"), FileAccess.WRITE)
	var k := 0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var gx := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			if ix.is_empty():
				ix = PackedInt32Array(range(v.size()))
			var pv := PackedVector3Array()
			var pc := PackedColorArray()
			for t in ix.size() / 3:
				var u := [gx * v[ix[t * 3]], gx * v[ix[t * 3 + 1]], gx * v[ix[t * 3 + 2]]]
				var c := Color.BLACK
				if ((u[0] + u[1] + u[2]) / 3.0).distance_to(merkez) < r:
					k += 1
					# Renk dönüşümü doğrusal değil: her geçişte üç bit, kanal ya tam açık ya kapalı (bit=0,1,2...).
					c = Color((k >> (3 * gecis)) & 1, (k >> (3 * gecis + 1)) & 1, (k >> (3 * gecis + 2)) & 1)
					dosya.store_line("%d %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f" % [k, u[0].x, u[0].y, u[0].z,
						u[1].x, u[1].y, u[1].z, u[2].x, u[2].y, u[2].z])
				for e in 3:
					pv.append(u[e])
					pc.append(c)
			var yeni := ArrayMesh.new()
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = pv
			ar[Mesh.ARRAY_COLOR] = pc
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
			yeni.surface_set_material(0, mat)
			var kopya := MeshInstance3D.new()
			kopya.mesh = yeni
			add_child(kopya)
		mi.visible = false
	dosya.close()


func _ready() -> void:
	GameState.autotest = true
	var kimlik := _arg("kimlik") == "1"
	if not kimlik:
		KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/kose_etiket")
	DirAccess.make_dir_recursive_absolute(dir)
	var ad := _arg("model", "nihat2")
	var y := _arg("yan", "L_")
	var m := (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	add_child(m)
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	sk.reset_bone_poses()
	if kimlik:
		await get_tree().process_frame
		var hb := sk.find_bone(y + "Hand")
		_kimlik(m, dir, sk.global_transform * sk.get_bone_global_pose(hb).origin, float(_arg("r", "0.07")), int(_arg("bit", "0")))
	var kure := SphereMesh.new()
	kure.radius = 0.0025
	kure.height = 0.005
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0, 0.6)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	kure.material = mat
	var f := FileAccess.open(_arg("dosya"), FileAccess.READ)
	while f and not f.eof_reached():
		var s := f.get_line().strip_edges().split(" ")
		if s.size() < 4:
			continue
		var p := Vector3(float(s[1]), float(s[2]), float(s[3]))
		var mi := MeshInstance3D.new()
		mi.mesh = kure
		add_child(mi)
		mi.global_position = p
		var lb := Label3D.new()
		lb.text = s[0]
		lb.font_size = 22
		lb.pixel_size = 0.00018
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.modulate = Color(1, 1, 0.2)
		lb.outline_size = 6
		add_child(lb)
		lb.global_position = p + Vector3(0, 0.003, 0)
	_kam = Camera3D.new()
	_kam.near = 0.005
	add_child(_kam)
	for i in 4:
		await get_tree().process_frame
	var h := sk.find_bone(y + "Hand")
	var fb := sk.find_bone(y + "Forearm")
	var hw := sk.global_transform * sk.get_bone_global_pose(h).origin
	var fw := sk.global_transform * sk.get_bone_global_pose(fb).origin
	var ax := (hw - fw).normalized()
	var L := hw.distance_to(fw)
	var ust := ax.cross(Vector3.UP).cross(ax).normalized()
	if ust.length() < 0.1:
		ust = ax.cross(Vector3.RIGHT).normalized()
	var hedef := hw - ax * L * float(_arg("hk", "0.08"))
	for i in 8:
		var d := ust.rotated(ax, TAU * i / 8.0)
		_kam.fov = float(_arg("fov", "30"))
		_kam.global_position = hedef + (d - ax * float(_arg("geri", "0.1"))).normalized() * L * float(_arg("mesafe", "0.9"))
		_kam.look_at(hedef, ax if absf(d.dot(Vector3.UP)) > 0.9 else Vector3.UP)
		_kam.current = true
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%s_%d%s.png" % [ad, y.trim_suffix("_"), i,
			"_id" + _arg("bit", "0") if kimlik else ""]))
	get_tree().quit()

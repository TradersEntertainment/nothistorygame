extends Node3D
## Eşya stüdyosu: listedeki GLB'leri çalışma anında yükler, birim boya ölçekler, iki açıdan kare çeker.
## Kullanım (xvfb): godot --path . --rendering-driver opengl3 --resolution 640x640 res://tests/_model/esya_kare.tscn --
##   liste=/root/is/esya_kare/liste.txt kareler=/root/is/esya_kare/kare   (liste satırı: ad<TAB>glb yolu)


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


func _ready() -> void:
	GameState.autotest = true
	var dir := _arg("kareler", "/root/is/esya_kare/kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.64, 0.67)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.8, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	# Look.apply_env (GameState node_added) parıltı ve renk düzeltmesi ekler: açık zeminde ince parçaları (direk ucu,
	# dal) beyaza boğuyordu. Stüdyo nötr kalsın: bir kare bekle, Look'un eklediklerini kapat.
	await get_tree().process_frame
	e.glow_enabled = false
	e.fog_enabled = false
	e.adjustment_enabled = false
	e.ssil_enabled = false
	e.tonemap_exposure = 1.0
	var gunes := DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-48, -35, 0)
	gunes.light_energy = 1.25
	gunes.shadow_enabled = true
	add_child(gunes)
	var dolgu := DirectionalLight3D.new()
	dolgu.rotation_degrees = Vector3(-20, 140, 0)
	dolgu.light_energy = 0.35
	add_child(dolgu)
	var zemin := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.2
	dm.bottom_radius = 1.2
	dm.height = 0.02
	zemin.mesh = dm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color(0.5, 0.5, 0.52)
	zemin.material_override = zm
	zemin.position.y = -0.01
	add_child(zemin)
	var kam := Camera3D.new()
	kam.fov = 32.0
	add_child(kam)
	kam.current = true
	var satirlar := FileAccess.get_file_as_string(_arg("liste")).split("\n", false)
	for s in satirlar:
		var p := s.split("\t")
		if p.size() < 2:
			continue
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(p[1], st) != OK:
			print("ESYAKARE okunamadi ", p[0])
			continue
		var n: Node3D = doc.generate_scene(st)
		add_child(n)
		await get_tree().process_frame
		var ab := AABB()
		var ilk := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			ab = b if ilk else ab.merge(b)
			ilk = false
		var olc := 1.0 / maxf(ab.get_longest_axis_size(), 0.001)
		n.scale = Vector3.ONE * olc
		n.position = -Vector3(ab.get_center().x, ab.position.y, ab.get_center().z) * olc
		var merkez := Vector3(0, ab.size.y * olc * 0.5, 0)
		var i := 0
		for aci in [Vector3(1.6, 1.0, 2.2), Vector3(-2.4, 0.7, -0.9)]:
			kam.look_at_from_position(merkez + aci.normalized() * 2.6, merkez, Vector3.UP)
			for k in 3:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [dir, p[0], i])
			i += 1
		print("ESYAKARE ", p[0], " boyut=", ab.size, " ucgen_yok")
		n.queue_free()
		await get_tree().process_frame
	print("ESYAKARE BITTI")
	get_tree().quit()

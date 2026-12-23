extends Node3D
## Pişmiş kalabalıkta kalkanlılar: Crowd.ottoman/byzantine ağları (oyundaki pişirme yolu) önden, yandan, arkadan.
## xvfb-run … res://tests/_kalkan/pismis.tscn -- --autotest --gderi=1 kareler=<dizin> [ad=pismis]
const L := [["O", "bork", "sword_shield"], ["O", "azap", "sword_shield"], ["O", "azap", "spear_shield"], ["B", "", "spear_shield"], ["B", "", "sword_shield"]]


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	var gi := DirectionalLight3D.new()
	gi.light_energy = 0.6
	gi.rotation = Vector3(-0.8, 0.5, 0)
	add_child(gi)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.62, 0.7)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.35, 0.35, 0.38)
	add_child(we)
	await get_tree().process_frame
	for i in L.size():
		var m: ArrayMesh
		if L[i][0] == "O":
			m = Crowd.ottoman(Crowd.OTT_COATS[i % Crowd.OTT_COATS.size()], L[i][1], L[i][2])
		else:
			m = Crowd.byzantine(Crowd.BYZ_COATS[i % Crowd.BYZ_COATS.size()], L[i][2])
		print("PISMIS %s ucgen=%d gderi=%s" % [L[i], m.surface_get_array_index_len(0) / 3, m.get_meta("gderi", "-")])
		for y in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = Crowd.mat_for(m)
			mi.position = Vector3(i * 1.5 - 3.0, -y * 2.3, 0)
			mi.rotation.y = [0.35, -1.4, 3.6][y]
			add_child(mi)
	var kam := Camera3D.new()
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	kam.size = 7.4
	kam.position = Vector3(0, -1.25, 9)
	add_child(kam)
	kam.current = true
	for i in 4:
		await RenderingServer.frame_post_draw
	if _arg("kareler") != "" and DisplayServer.get_name() != "headless":
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("%s/%s.jpg" % [_arg("kareler"), _arg("ad", "pismis")], 0.92)
	get_tree().quit()

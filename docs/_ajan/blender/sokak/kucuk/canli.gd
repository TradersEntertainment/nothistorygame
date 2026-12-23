extends Node3D
## canli.tscn: açık kalan deneme sahnesi. /root/is/canli/komut.json gelince gölgelendirici kaynağını (sokak_model.gd), dokuları ve
## yer değiştiren ağları yerinde yeniler, istenen kameraları çeker. {"out":dizin,"kam":["cadde",...],"kod":true,"doku":{"as_renk":"/yol.png"},"param":{"ayna_guc":1.5},"gizle":["S_araba"],"cik":false}
const SM := preload("res://scripts/level/sokak_model.gd")
const MM := preload("res://scripts/level/mekan_model.gd")
const K := "/root/is/canli/komut.json"
const A := {"sokak": [Vector3(0.2, 1.3, 1.6), Vector3(0.0, 0.8, 6.0)], "ac_a": [Vector3(-1.2, 1.6, 10.0), Vector3(0, 0.6, 3.0)], "ac_b": [Vector3(0.0, 0.55, 3.6), Vector3(-0.55, 1.3, 0.35)], "cadde": [Vector3(-9.0, 1.6, 9.5), Vector3(12.0, 1.4, 10.5)], "karsi": [Vector3(0.0, 1.6, 7.5), Vector3(5.0, 2.6, 17.0)]}
var kod_eski := {}
func _ready() -> void:
	var g := Garage.new()
	g.outside = true
	add_child(g)
	var h := Hikmet.new()
	h.position = Vector3(-0.55, 0, 0.35)
	add_child(h)
	h.visible = false
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	print("CANLI HAZIR")
	RenderingServer.render_loop_enabled = false
	while true:
		if not FileAccess.file_exists(K):
			OS.delay_msec(150)
			await get_tree().process_frame
			continue
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(K))
		DirAccess.remove_absolute(K)
		if j.get("cik", false):
			break
		if j.get("kod", false):
			_kod(j.get("kaynak", "/home/user/nothistorygame/scripts/level/sokak_model.gd"))
		var kok: Node = g.find_child("Sokak", true, false)
		var mz: ShaderMaterial = kok.get_node("S_zemin").material_override
		for t: String in j.get("doku", {}):
			var im := Image.load_from_file(j.doku[t])
			im.generate_mipmaps()
			var tx := ImageTexture.create_from_image(im)
			for q in kok.get_children():
				if q is MeshInstance3D and q.material_override is ShaderMaterial and (t.begins_with("yn_") or q == kok.get_node("S_zemin")):
					q.material_override.set_shader_parameter(t, tx)
		for ad: String in j.get("nesne", {}):      # {"bina1":{"is_b":"/yol.png"}} — yalnız adı geçen ağın malzemesi
			for q in kok.get_children():
				if q is MeshInstance3D and q.mesh.resource_path.get_file().get_slice(".", 0).trim_suffix("_u") == ad:
					for t: String in j.nesne[ad]:
						if j.nesne[ad][t] is String:
							var im := Image.load_from_file(j.nesne[ad][t])
							im.generate_mipmaps()
							q.material_override.set_shader_parameter(t, ImageTexture.create_from_image(im))
						else:
							q.material_override.set_shader_parameter(t, j.nesne[ad][t])
		for t: String in j.get("param", {}):
			mz.set_shader_parameter(t, j.param[t])
		for q in kok.get_children():
			if q is MeshInstance3D:
				q.visible = not (q.mesh.resource_path.get_file().get_slice(".", 0).trim_suffix("_u") in j.get("gizle", []) or (j.get("gizle", []).has("cam") and str(q.name).begins_with("S_cam")))
		var yg := g.find_child("Yagmur", true, false)
		if yg:
			yg.visible = not ("yagmur" in j.get("gizle", []))
		DirAccess.make_dir_recursive_absolute(j.out)
		RenderingServer.render_loop_enabled = true
		var kam: Dictionary = j.get("kamera", {})
		for k: String in j.kam:
			var v: Array = A[k] if A.has(k) else [Vector3(kam[k][0], kam[k][1], kam[k][2]), Vector3(kam[k][3], kam[k][4], kam[k][5])]
			c.fov = 72.0 if A.has(k) or kam[k].size() < 7 else kam[k][6]
			c.projection = Camera3D.PROJECTION_ORTHOGONAL if j.get("orto", {}).has(k) else Camera3D.PROJECTION_PERSPECTIVE
			c.size = j.get("orto", {}).get(k, 1.0)
			c.global_position = v[0]
			c.look_at(v[1])
			for i in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [j.out, k])
			print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		RenderingServer.render_loop_enabled = false
		print("KOMUT BITTI ", j.out)
	get_tree().quit()
func _kod(yol: String) -> void:
	var s := FileAccess.get_file_as_string(yol)
	var kd := {}
	for ad: String in ["ORTAK", "NESNE", "CAM", "ZEMIN", "GOK"]:
		var a := s.find("const KOD_" + ad + " := \"\"\"") + ("const KOD_" + ad + " := \"\"\"").length()
		kd[ad] = s.substr(a, s.find("\"\"\"", a) - a)
	var kr: Dictionary = {"nesne": kd.NESNE, "cam": kd.CAM, "zemin": kd.ZEMIN, "gok": kd.GOK, "kepenk": kd.NESNE.replace("	vec3 o = texture(orm, UV).rgb;", "	if (dn.y > 2.49) discard;\n	vec3 o = texture(orm, UV).rgb;"), "yaprak": kd.NESNE.replace("cull_back", "cull_disabled").replace("\tNORMAL = n;", "\tif (!FRONT_FACING) { n = -n; ns = -ns; }\n\tNORMAL = n;")}
	for ad: String in kr:
		var k: String = kr[ad].replace("//ORTAK", kd.ORTAK.replace("//RENK", MM.KOD_RENK))
		if kod_eski.get(ad, "") != k and SM._shd.has(ad):
			SM._shd[ad].code = k
			kod_eski[ad] = k

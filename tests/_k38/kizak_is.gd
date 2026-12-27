extends Node3D
## G38: kızak yolunun donmuş işçileri (Slipway._is_*): her eşyanın ilk kopyaları yakından, tek sayfa.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 560x560 res://tests/_k38/kizak_is.tscn -- cik=<jpg>

func _ready() -> void:
	GameState.autotest = true
	seed(5)
	var cik := "/tmp/kizak_is.jpg"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cik="):
			cik = a.substr(4)
	var yalniz := ""      # yalniz=kagit: yalnız o iş, dört yandan
	for a in OS.get_cmdline_user_args():
		if a.begins_with("yalniz="):
			yalniz = a.substr(7)
	var gun := DirectionalLight3D.new()
	gun.rotation_degrees = Vector3(-50, 40, 0)
	gun.shadow_enabled = true
	add_child(gun)
	var s := Slipway.new()
	add_child(s)
	for i in 12:
		await get_tree().process_frame
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 40.0
	kam.far = 14.0
	if yalniz == "halat":      # canlı halatçılar ve frenciler (Soldier "haul")
		await _halat(s, kam, cik)
		return
	if yalniz == "iten":       # kadırgayı kıçtan itenler; kay=1: kadırga kayarken
		await _iten(s, kam, cik)
		return
	var yer: Array = []
	for m in s.find_children("Is_*", "MultiMeshInstance3D", true, false):
		var mm := (m as MultiMeshInstance3D).multimesh
		print("KIZAKIS %s adet=%d" % [m.name, mm.instance_count])
		for i in mini(2, mm.instance_count):
			yer.append([m, (m as Node3D).global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb().get_center()])
	for k: String in s._hand_cache:
		print("KIZAKEL %s %s" % [k, str(s._hand_cache[k])])
	# aletler figürle pişer: figürlerin kendisi de çekilir
	for m in s.find_children("*", "MultiMeshInstance3D", true, false):
		var sp: Dictionary = m.get_meta("crowd_spec", {})
		if str(sp.get("arm", "")).begins_with("tool:") or sp.get("pose", "") in ["hold_paper", "carry"]:
			if yalniz != "" and not (str(sp.get("arm", "")) + str(sp.get("pose", ""))).contains(yalniz):
				continue
			yer.append([m, (m as Node3D).global_transform * (m as MultiMeshInstance3D).multimesh.get_instance_transform(0) * Vector3(0, 1.0, 0.35)])
	if yalniz != "":
		yer = yer.filter(func(y: Array) -> bool: return not String(y[0].name).begins_with("Is_")).slice(0, 2)
		yer = [yer[0], yer[0], yer[0], yer[0]] if yer.size() == 1 else [yer[0], yer[0], yer[1], yer[1]]
	var sut := 4
	var at := Image.create(480 * sut, 480 * ceili(yer.size() / float(sut)), false, Image.FORMAT_RGB8)
	for i in yer.size():
		var p: Vector3 = yer[i][1]
		var iyi := Vector3.ZERO
		var en := -1.0
		for k in 8:      # önü açık yön
			var y := p + Vector3(cos(k * PI / 4), 0.35, sin(k * PI / 4)) * 2.2
			var g := s.surface_h(y.x, y.z)
			var puan := y.y - g if y.y - g < 1.6 else 1.6 - (y.y - g) * 0.1
			puan += 0.4 * (Vector3(0, 0, 1).dot((y - p).normalized()))
			if puan > en:
				en = puan
				iyi = y
		if yalniz != "":
			var fx := (yer[i][0] as Node3D).global_transform * (yer[i][0] as MultiMeshInstance3D).multimesh.get_instance_transform(0)
			iyi = p + fx.basis.z.rotated(Vector3.UP, [1.1, -1.1, 0.5, 2.4][i]) * 1.9 + Vector3(0, 0.6, 0)
		kam.global_position = Vector3(iyi.x, maxf(iyi.y, s.surface_h(iyi.x, iyi.z) + 0.5), iyi.z)
		kam.look_at(p + Vector3(0, 0.1, 0))
		for q in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(480, 480, Image.INTERPOLATE_LANCZOS)
		at.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(i % sut, i / sut) * 480)
	at.save_jpg(cik, 0.88)
	print("KIZAKIS ", cik)
	get_tree().quit()


func _halat(s: Slipway, kam: Camera3D, cik: String) -> void:
	var er: Array = []
	for x in s.find_children("*", "Node3D", true, false):
		if x is Soldier and (x as Soldier).pose == "haul":
			er.append(x)
	print("KIZAKHALAT adet=%d takim=%d" % [er.size(), s._rope_teams.size()])
	er = er.slice(0, 4) + er.slice(-2) if er.size() > 6 else er
	var at := Image.create(480 * maxi(1, er.size()), 960, false, Image.FORMAT_RGB8)
	for i in er.size():
		var sol: Soldier = er[i]
		var p := sol.global_position + Vector3(0, 1.05, 0)
		var f := sol.global_basis.z.normalized()
		for k in 2:
			kam.global_position = p + f.rotated(Vector3.UP, [0.2, -1.2][k]) * 2.3 + Vector3(0, 0.5, 0)
			kam.look_at(p)
			for q in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(480, 480)
			at.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(i, k) * 480)
		var gd = sol.get_node_or_null("GDeri")
		if gd:
			for z: Dictionary in gd._zincir:
				if z["tur"] == "kol":
					print("KIZAKHALAT %d %s %s tut=%s" % [i, gd.ad, z["yan"], str(int(z.get("kv_t", -99)) > Engine.get_process_frames() - 5)])
	at.save_jpg(cik, 0.9)
	print("KIZAKIS ", cik)
	get_tree().quit()


func _iten(s: Slipway, kam: Camera3D, cik: String) -> void:
	var kay := "kay=1" in OS.get_cmdline_user_args()
	kam.far = 60.0
	var at := Image.create(480 * 4, 480 * 2, false, Image.FORMAT_RGB8)
	for i in 8:
		var sol: Soldier = s._pushers[[1, 0, 1, 2, 1, 0, 1, 2][i]]
		s._ship_v = 3.0 if kay else 0.0
		for q in 14:
			await get_tree().process_frame
		var p := sol.global_position + Vector3(0, 1.0, 0) + sol.global_basis.z * 0.3
		var f := sol.global_basis.z.normalized()
		kam.global_position = p + f.rotated(Vector3.UP, [-1.57, -2.3, 2.6, 1.57, -0.9, -1.8, 3.14, 0.9][i]) * [3.4, 2.3, 3.4, 2.3, 3.0, 2.3, 4.2, 3.0][i] + Vector3(0, 0.5, 0)
		kam.look_at(p)
		for q in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(480, 480)
		at.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(i % 4, i / 4) * 480)
	for sol: Soldier in s._pushers:
		var gd = sol.get_node_or_null("GDeri")
		if gd == null:
			continue
		var g: Transform3D = sol.global_transform.affine_inverse() * gd.skel.global_transform
		var yer := func(ad: String) -> Vector3: return g * gd.skel.get_bone_global_pose(gd.skel.find_bone(ad)).origin
		for y in ["L_", "R_"]:
			var u: Vector3 = yer.call(y + "Upperarm")
			var f: Vector3 = yer.call(y + "Forearm")
			var h: Vector3 = yer.call(y + "Hand")
			print("ITEN %s %s omuz=%s dirsek=%s el=%s kalkis=%.0f bukum=%.0f" % [gd.ad, y, u.snapped(Vector3.ONE * 0.01), f.snapped(Vector3.ONE * 0.01), h.snapped(Vector3.ONE * 0.01),
				rad_to_deg((f - u).angle_to(Vector3.DOWN)), rad_to_deg((f - u).angle_to(h - f))])
	at.save_jpg(cik, 0.9)
	print("KIZAKIS ", cik)
	get_tree().quit()

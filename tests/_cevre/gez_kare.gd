extends Node
## Bölümü kendi akışıyla açar, oyuncunun KENDİ kamerasından kare alır.
## --bolum=24o --out=<klasör> --bekle=<sn> --nokta="ad,x,z,bakx,bakz[,egim];…" (yerel dünya; y zeminden) [--dizi=N: nokta başına N kare, 0,5 sn ara]
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var b: String = a.get("bolum", "24o")
	if a.has("sonuc"):          # --sonuc=2:2.4,8:8.1
		for s: String in (a["sonuc"] as String).split(","):
			GameState.chapter_outcomes[int(s.get_slice(":", 0))] = s.get_slice(":", 1)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(0.5).timeout
	var t := 0.0
	var son := float(a.get("bekle", "9"))
	if a.has("cagir"):          # bölümün bir işlevini doğrudan oynat (ör. _dishes)
		await get_tree().create_timer(2.0).timeout
		ch.call_deferred(a["cagir"])
	while t < son:
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pl: Player = ch.get("player")
	if a.has("hudsuz"):
		ch.get("hud").visible = false
		pl.show_remote(false)
	if a.has("kod"):          # --kod="ch.day.x = 1" (bölüm hazırken bir satır)
		_kos(a["kod"], ch, pl)
		await get_tree().create_timer(float(a.get("kodbekle", "0.5"))).timeout
	var n := int(a.get("dizi", "1"))
	for s: String in (a.get("nokta", "bas") as String).split(";"):
		var p := s.split(",")
		if p.size() >= 5:
			var x := float(p[1])
			var z := float(p[2])
			var bx := float(p[3])
			var bz := float(p[4])
			var gy := func(xx: float, zz: float) -> float: return 0.0 if not ch.has_method("_ground_y") else (ch.call("_ground_y", xx, zz) if ch.get_method_argument_count("_ground_y") > 1 else ch.call("_ground_y", zz))
			pl.frozen = true
			pl.global_position = Vector3(x, gy.call(x, z) + 0.05, z)
			pl.velocity = Vector3.ZERO
			pl.face(ch.get("moon").global_position if p[3] == "ay" else Vector3(bx, gy.call(bx, bz) + (float(p[5]) if p.size() > 5 else 1.2), bz))
			if p.size() > 6:      # nokta başına kod: ch, pl
				_kos(p[6], ch, pl)
			await get_tree().create_timer(0.6).timeout
		for k in n:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg((a["out"] as String).path_join("%s_%s%s.jpg" % [b, p[0], "_%d" % k if n > 1 else ""]), 0.92)
			if n > 1:
				await get_tree().create_timer(0.5).timeout
		if a.has("isin"):      # --isin="0.5,0.4;…" (ekran orani): isindaki aglar ve malzemeleri
			_isin(a["isin"], p[0])
		print("GEZKARE %s ucgen=%d cizim=%d" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _kos(kod: String, ch: Node, pl: Node) -> void:
	var g := GDScript.new()
	g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + kod.replace("|", "\n\t") + "\n"
	if g.reload() == OK:
		g.k(ch, pl)
	else:
		print("GEZKARE KOD HATASI ", kod)


func _isin(liste: String, ad: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var boy := get_viewport().get_visible_rect().size
	for q: String in liste.split(";"):
		var c := q.split(",")
		var e := Vector2(float(c[0]), float(c[1])) * boy
		var o := cam.project_ray_origin(e)
		var d := cam.project_ray_normal(e)
		var sat: Array = []
		for id in RenderingServer.instances_cull_ray(o, o + d * 1500.0, cam.get_world_3d().scenario):
			var n := instance_from_id(id) as GeometryInstance3D
			if n == null or not n.is_visible_in_tree():
				continue
			var m: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D else null)
			var u := -1.0
			if m and n is MeshInstance3D:
				var ters := n.global_transform.affine_inverse()
				var lo := ters * o
				var ld := (ters.basis * d).normalized()
				var fc := m.get_faces()
				var en := INF
				for f in range(0, fc.size(), 3):
					var hp: Variant = Geometry3D.ray_intersects_triangle(lo, ld, fc[f], fc[f + 1], fc[f + 2])
					if hp != null:
						en = minf(en, (n.global_transform * (hp as Vector3)).distance_to(o))
				if en == INF:
					continue
				u = en
			var ata := ""
			var pp: Node = n
			while pp and ata == "":
				if pp.get_script():
					ata = (pp.get_script() as Script).resource_path.get_file()
				pp = pp.get_parent()
			var vr := ""
			if m and m.get_surface_count() > 0:
				var mt: Material = (n as GeometryInstance3D).material_override if (n as GeometryInstance3D).material_override else m.surface_get_material(0)
				vr = "%s %s" % [mt, (mt as BaseMaterial3D).albedo_color.to_html() if mt is BaseMaterial3D else ""]
			sat.append([u if u >= 0.0 else 9999.0, str(n.get_path()) + " " + ata + " kutu=" + str(n.global_transform * n.get_aabb()) + " " + vr, str(m.get_faces().size() / 3) if m else "?"])
		sat.sort_custom(func(x, y): return x[0] < y[0])
		for k in mini(4, sat.size()):
			print("ISIN %s %s uzak=%.1f ucgen=%s %s" % [ad, q, sat[k][0], sat[k][2], sat[k][1]])

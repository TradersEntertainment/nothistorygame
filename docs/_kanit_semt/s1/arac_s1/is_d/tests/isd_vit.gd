extends Node3D
# yardımcı D: çok kareli vitrin. json: [{"ad","parca":["ad"|"dosya:islev:arg"],"k":0,"yon":25,"egim":16,"aralik":1.5,"yakin":0.62}]
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")

func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var zem := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("9a8f78")
	pm.material = sm
	zem.mesh = pm
	zem.position.y = -0.03
	add_child(zem)
	var isik := String(arg.get("isik", "gunduz"))
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("9fb8cc")
	add_child(we)
	var gun := DirectionalLight3D.new()
	gun.rotation_degrees = Vector3(-46, 130, 0)
	gun.shadow_enabled = true
	gun.directional_shadow_max_distance = 120.0
	add_child(gun)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(String(arg["out"]))
	for kr: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(arg["json"])):
		var kok := Node3D.new()
		add_child(kok)
		var x := 0.0
		var en := AABB()
		var ilk := true
		for ad: String in kr["parca"]:
			var n: Node3D
			if ":" in ad:
				var q := ad.split(":")
				n = Node3D.new()
				kok.add_child(n)
				var t0 := Time.get_ticks_msec()
				load("res://scripts/world/ist/semt/%s.gd" % q[0]).call("vitrin", n, q[1])
				print("VIT %s ms=%d" % [ad, Time.get_ticks_msec() - t0])
			else:
				if not Kit.var_mi(ad):
					print("VIT YOK ", ad)
					continue
				n = Kit.dugum(ad, int(kr.get("k", 0)))
				if n == null:
					print("VIT KADEME YOK ", ad)
					continue
				kok.add_child(n)
			var ab := AABB()
			var uc := 0
			var b0 := true
			for g in [n] + n.find_children("*", "GeometryInstance3D", true, false):
				if not (g is GeometryInstance3D):
					continue
				var t := Transform3D.IDENTITY
				var q2: Node = g
				while q2 != n and q2 is Node3D:
					t = (q2 as Node3D).transform * t
					q2 = q2.get_parent()
				var bb := t * (g as GeometryInstance3D).get_aabb()
				if bb.size.length() < 0.001: continue
				ab = bb if b0 else ab.merge(bb)
				b0 = false
				var m: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
				var c: int = 1 if g is MeshInstance3D else (g.multimesh.instance_count if g is MultiMeshInstance3D else 0)
				if m is ArrayMesh:
					for si in m.get_surface_count():
						uc += c * (m.surface_get_array_index_len(si) if m.surface_get_array_index_len(si) > 0 else m.surface_get_array_len(si)) / 3
			n.position = Vector3(x - ab.position.x, 0, 0)
			print("VIT %s kutu=(%.2f %.2f %.2f)..(%.2f %.2f %.2f) ucgen=%d ek=%s" % [ad, ab.position.x, ab.position.y, ab.position.z, ab.end.x, ab.end.y, ab.end.z, uc, "" if ":" in ad else JSON.stringify(Kit.ek(ad)).left(400)])
			var w := AABB(Vector3(x, ab.position.y, ab.position.z), ab.size)
			en = w if ilk else en.merge(w)
			ilk = false
			x += ab.size.x + float(kr.get("aralik", 1.5))
		Kit.isik(isik, we.environment, gun)
		for km: Dictionary in kr.get("kam", [{"yon": kr.get("yon", 25), "egim": kr.get("egim", 16), "yakin": kr.get("yakin", 0.62)}]):
			if km.has("p"):
				cam.fov = 70.0
				cam.position = Vector3(km["p"][0], km["p"][1], km["p"][2])
				cam.look_at(Vector3(km["b"][0], km["b"][1], km["b"][2]))
			else:
				cam.fov = 40.0
				var c := en.get_center()
				var r := en.size.length() * 0.5
				var yon := deg_to_rad(float(km["yon"]))
				var eg := deg_to_rad(float(km["egim"]))
				cam.position = c + Vector3(sin(yon) * cos(eg), sin(eg), cos(yon) * cos(eg)) * (r / tan(deg_to_rad(20.0)) * float(km.get("yakin", 0.62)) + 1.0)
				cam.look_at(c)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(String(arg["out"]).path_join(String(kr["ad"]) + String(km.get("ek", "")) + ".jpg"), 0.92)
		kok.queue_free()
		await get_tree().process_frame
	print("VIT BITTI")
	get_tree().quit(0)

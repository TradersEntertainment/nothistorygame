extends Node3D
## (is_b yerel) çok takımlı vitrin; Kit parçası vitrini (yazan S1): parçaları şehir kurmadan, zeminde yan yana gösterir. Saniyeler sürer.
##   semt_vitrin.tscn -- parca=ad,ad,… [k=0] [isik=gunduz|aksam|gece] [yon=35] [egim=18] out=/klasör/ad.jpg
## Her parçanın adını, kutusunu, üçgen sayısını ve ek() alanlarını "VITRIN" satırıyla basar.
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")


func _tek(arg: Dictionary) -> void:
	var k := int(arg.get("k", "0"))
	var x := 0.0
	var en := AABB()
	var ilk := true
	for ad: String in String(arg["parca"]).split(",", false):
		if not Kit.var_mi(ad):
			print("VITRIN YOK ", ad)
			continue
		var n := Kit.dugum(ad, k)
		if n == null:
			print("VITRIN KADEME YOK %s k=%d kademeler=%s" % [ad, k, Kit.kademeler(ad)])
			continue
		var ab := AABB()
		var uc := 0
		var b0 := true
		for g in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if not (g is MeshInstance3D) or (g as MeshInstance3D).mesh == null:
				continue
			var m := (g as MeshInstance3D).mesh
			var t := Transform3D.IDENTITY
			var q: Node = g
			while q != n and q is Node3D:
				t = (q as Node3D).transform * t
				q = q.get_parent()
			ab = t * m.get_aabb() if b0 else ab.merge(t * m.get_aabb())
			b0 = false
			for si in m.get_surface_count():
				uc += (m.surface_get_array_index_len(si) if m is ArrayMesh and (m as ArrayMesh).surface_get_array_index_len(si) > 0 else (m as ArrayMesh).surface_get_array_len(si) if m is ArrayMesh else 0) / 3
		n.position = Vector3(x - ab.position.x, 0, 0)
		add_child(n)
		print("VITRIN %s kademe=%s kutu=(%.2f %.2f %.2f)+(%.2f %.2f %.2f) ucgen=%d ek=%s" % [ad, Kit.kademeler(ad), ab.position.x, ab.position.y, ab.position.z, ab.size.x, ab.size.y, ab.size.z, uc, JSON.stringify(Kit.ek(ad)).left(300)])
		var w := AABB(Vector3(x, ab.position.y, ab.position.z), ab.size)
		en = w if ilk else en.merge(w)
		ilk = false
		x += ab.size.x + 1.5
	var zem := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("9a8f78")
	pm.material = sm
	zem.mesh = pm
	zem.position.y = -0.02
	add_child(zem)
	var isik := String(arg.get("isik", "gunduz"))
	var gun := DirectionalLight3D.new()
	gun.rotation_degrees = Vector3(-46, 130, 0)
	gun.shadow_enabled = true
	gun.directional_shadow_max_distance = 120.0
	add_child(gun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("9fb8cc")
	add_child(we)
	Kit.isik(isik, we.environment, gun)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var c := en.get_center()
	var r := en.size.length() * 0.5
	var yon := deg_to_rad(float(arg.get("yon", "25")))
	var eg := deg_to_rad(float(arg.get("egim", "16")))
	cam.position = c + Vector3(sin(yon) * cos(eg), sin(eg), cos(yon) * cos(eg)) * (r / tan(deg_to_rad(20.0)) * 0.62 + 1.0)
	cam.look_at(c)
	cam.current = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(String(arg["out"]), 0.92)



func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var i := 0
	for t: String in String(arg["takim"]).split(";", false):
		i += 1
		var q := t.split(":")
		var a2 := {"parca": q[0], "k": q[1] if q.size() > 1 else "0", "yon": q[2] if q.size() > 2 else "25", "egim": q[3] if q.size() > 3 else "16", "out": String(arg["out"]).path_join("v%02d.jpg" % i)}
		await _tek(a2)
		for c in get_children():
			remove_child(c)
			c.free()
	get_tree().quit(0)

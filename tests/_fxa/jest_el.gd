extends Node3D
## W20 FX-A tanı: konuşma planının jesti (Rig.JEST_MODEL gi) sabitlenir; jest yapan elin yakın karesi (öndeki üç açı) + göğüs planı.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://tests/_fxa/jest_el.tscn --
##   --gderi=1 model=nihat2 gi=0,2,5,7,8,10 kare=<dizin>
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var dir := _arg("kare", "/tmp/jest_el")
	DirAccess.make_dir_recursive_absolute(dir)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 30.0
	var m := _arg("model", "nihat2")
	var s: Node3D
	if m.begins_with("H:"):
		s = Hikmet.new()
	else:
		s = Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", m)
		s.set_meta("no_chat", true)
	add_child(s)
	kam.position = Vector3(0, 1.4, 4)
	for i in 40:
		await get_tree().process_frame
	s.set("talking", true)
	var r = s.get("rig")
	var g = s.get_node_or_null("GDeri")
	get_viewport().disable_3d = true
	for gs in _arg("gi", "0,2,5,7,8,10").split(","):
		var gi := int(gs)
		for i in 60:
			var lt: float = r._t - r._jbas
			r._jplan = [[lt - 1.0, lt + 50.0, gi, 0.0]]
			r._jvur = []
			await get_tree().process_frame
		get_viewport().disable_3d = false
		var p := s.global_position
		var sk: Skeleton3D = g.skel
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol" or not (Rig.JEST_EL[gi] in [z["yan"], "iki"]):
				continue
			var gx := sk.global_transform
			var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
			var hw: Vector3 = gx * sk.get_bone_global_pose(z["kem"][2]).origin
			var mw: Vector3 = gx * sk.get_bone_global_pose(sk.find_bone(y + "Middle1")).origin
			var uw: Vector3 = gx * sk.get_bone_global_pose(sk.find_bone(y + "Middle4")).origin
			var iw: Vector3 = gx * sk.get_bone_global_pose(sk.find_bone(y + "Index1")).origin
			var pw: Vector3 = gx * sk.get_bone_global_pose(sk.find_bone(y + "Pinky1")).origin
			var ew: Vector3 = gx * sk.get_bone_global_pose(z["kem"][1]).origin
			var n: Vector3 = (gx.basis * sk.get_bone_global_pose(z["kem"][2]).basis * ((z["kv_b"]["hg"] as Transform3D).basis.inverse() * (z["kv_b"]["n0"] as Vector3))).normalized()
			var f := (uw - mw).normalized()
			print("JESTEL %s gi=%d %s%s avuc(on %.2f yuk %.2f yan %.2f) parmak(on %.2f yuk %.2f yan %.2f) onkol(on %.2f yuk %.2f yan %.2f) el=(%.2f %.2f %.2f)" % [m, gi, z["yan"], y, n.z, n.y, n.x, f.z, f.y, f.x,
				(hw - ew).normalized().z, (hw - ew).normalized().y, (hw - ew).normalized().x, hw.x, hw.y, hw.z])
			var i := 0
			for d: Vector3 in [Vector3(0.55, 0.15, 0.85), Vector3(0.0, 0.1, 1.0), Vector3(-0.55, 0.15, 0.85)]:
				kam.fov = 30.0
				kam.position = mw + d.normalized() * 0.75
				kam.look_at(mw)
				await _cek("%s/g%02d%s_%d.jpg" % [dir, gi, z["yan"], i])
				i += 1
			kam.fov = 30.0
			kam.position = p + Vector3(1.6, 1.5, 2.4)
			kam.look_at(p + Vector3(0, 1.15, 0))
			await _cek("%s/g%02d%s_%d.jpg" % [dir, gi, z["yan"], i])
		get_viewport().disable_3d = true
	get_tree().quit()


func _cek(yol: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(yol, 0.88)

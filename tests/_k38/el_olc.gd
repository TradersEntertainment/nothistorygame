extends Node3D
## G38 stüdyo: jest eli ölçüsü + kareler. model=a,b gi=8,10 kare=<dizin> [cek=0]
## ELOLC: bilek (el ekseni Hand->Middle1, ön kol Elbow->Hand): bük (+ avuç yanına), yan (+ işaret yanına);
## parmak kirişi (1->4) el eksenine göre bük; avuç normali dünya (ön, yukarı, yan-dışa); başparmak-el açısı
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var dir := _arg("kare", "/tmp/el_olc")
	DirAccess.make_dir_recursive_absolute(dir)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 30.0
	for m in _arg("model", "nihat2").split(","):
		await _bir(m, dir, kam)
	get_tree().quit()

func _bir(m: String, dir: String, kam: Camera3D) -> void:
	var s: Node3D
	if m.begins_with("H:"):
		s = Hikmet.new()
	else:
		s = Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", m)
		s.set_meta("no_chat", true)
	add_child(s)
	kam.position = Vector3(0, 1.4, 4)
	for i in 30:
		await get_tree().process_frame
	s.set("talking", true)
	var r = s.get("rig")
	var g = s.get_node_or_null("GDeri")
	get_viewport().disable_3d = true
	for gs in _arg("gi", "8,10").split(","):
		var gi := int(gs)
		for i in 45:
			var lt: float = r._t - r._jbas
			r._jplan = [[lt - 1.0, lt + 50.0, gi, 0.0]]
			r._jvur = []
			await get_tree().process_frame
		var p := s.global_position
		var sk: Skeleton3D = g.skel
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var jest: bool = Rig.JEST_EL[gi] in [z["yan"], "iki"]
			var gx := sk.global_transform
			var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
			var P := func(n: String) -> Vector3: return gx * sk.get_bone_global_pose(sk.find_bone(y + n)).origin
			var hw: Vector3 = P.call("Hand")
			var ew: Vector3 = gx * sk.get_bone_global_pose(z["kem"][1]).origin
			var ax: Vector3 = (P.call("Middle1") - hw).normalized()
			var ko := (hw - ew).normalized()
			var hbq := (gx.basis.orthonormalized() * sk.get_bone_global_pose(z["kem"][2]).basis.orthonormalized())
			var b: Dictionary = z["kv_b"]
			var hgi := (b["hg"] as Transform3D).basis.orthonormalized().inverse()
			var n: Vector3 = (hbq * (hgi * (b["n0"] as Vector3))).normalized()
			var kk: Vector3 = (hbq * (hgi * (b["k0"] as Vector3))).normalized()
			var buk := rad_to_deg(atan2(ax.dot(n), ax.dot(ko))) if false else rad_to_deg(asin(clampf(ax.dot((n - ko * n.dot(ko)).normalized()), -1, 1)))
			var yan := rad_to_deg(asin(clampf(ax.dot((kk - ko * kk.dot(ko)).normalized()), -1, 1)))
			var pr := []
			for f in ["Index", "Middle", "Ring", "Pinky"]:
				var a1: Vector3 = P.call(f + "1")
				var a2: Vector3 = P.call(f + "2")
				var a4: Vector3 = P.call(f + "4") if sk.find_bone(y + f + "4") >= 0 else P.call(f + "3")
				var c := (a4 - a1).normalized()
				pr.append("%s %.0f/%.0f" % [f[0], rad_to_deg(asin(clampf(c.dot(n), -1, 1))), rad_to_deg(asin(clampf((a2 - a1).normalized().dot(n), -1, 1)))])
			var n0 := n
			n = (n - ax * n.dot(ax)).normalized()      # tarak düzleminin normali (gerçek avuç)
			for q in pr.size():
				var f: String = ["Index", "Middle", "Ring", "Pinky"][q]
				var c4: Vector3 = P.call(f + "4") if sk.find_bone(y + f + "4") >= 0 else P.call(f + "3")
				pr[q] = "%s %.0f" % [f[0], rad_to_deg(asin(clampf((c4 - (P.call(f + "1") as Vector3)).normalized().dot(n), -1, 1)))]
			var nax := rad_to_deg(asin(clampf(ax.dot(n0), -1, 1)))
			var dx := s.global_basis.inverse()
			var nl := dx * n
			var kl := dx * ko
			var al := dx * ax
			var hl := dx * (hw - p)
			var sx := signf(hl.x)
			print("ELOLC %s gi=%d %s%s%s bilek(buk %.0f yan %.0f nax %.0f) parmak %s avuc(on %.2f yuk %.2f dis %.2f) onkol(on %.2f yuk %.2f dis %.2f) el(on %.2f yuk %.2f dis %.2f) yer=(%.2f %.2f %.2f)" % [m, gi, z["yan"], y, "*" if jest else " ", buk, yan, nax, " ".join(pr),
				nl.z, nl.y, nl.x * sx, kl.z, kl.y, kl.x * sx, al.z, al.y, al.x * sx, hl.x, hl.y, hl.z])
			if _arg("cek", "1") == "0" or not jest:
				continue
			get_viewport().disable_3d = false
			var mw: Vector3 = P.call("Middle1")
			var i := 0
			for d: Vector3 in [Vector3(0.55, 0.15, 0.85), Vector3(0.0, 0.1, 1.0), Vector3(-0.55, 0.15, 0.85)]:
				kam.position = mw + s.global_basis * d.normalized() * 0.75
				kam.look_at(mw)
				await _cek("%s/%s_g%02d%s_%d.jpg" % [dir, m.replace(":", ""), gi, z["yan"], i])
				i += 1
			kam.position = p + Vector3(1.0, 1.45, 2.2)
			kam.look_at(p + Vector3(0, 1.15, 0))
			await _cek("%s/%s_g%02d%s_%d.jpg" % [dir, m.replace(":", ""), gi, z["yan"], i])
			get_viewport().disable_3d = true
	get_viewport().disable_3d = false
	s.queue_free()
	await get_tree().process_frame

func _cek(yol: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(yol, 0.88)

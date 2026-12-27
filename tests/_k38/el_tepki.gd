extends Node3D
## G38 A5 ölçü: tepki (emote) sırasında elin ön kola göre kare başı dönüşü (derece, 30 fps). model=a,b tur=k1,k2 bas=bos|konus
## TEPKI model tur bas yan enbuyuk=<derece> t=<sn> | ilk 0,5 sn enbüyük | sayi>12
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	sb.add_child(cs)
	add_child(sb)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.position = Vector3(0, 1.4, 4)
	get_viewport().disable_3d = true
	for m in _arg("model", "nihat2").split(","):
		for b in _arg("bas", "bos,konus").split(","):
			for t in _arg("tur", "shrug,nod,surprise,point,laugh,facepalm").split(","):
				await _bir(m, t, b)
	get_tree().quit()

func _bir(m: String, tur: String, bas: String) -> void:
	var s: Node3D
	if m == "hikmet":
		s = Hikmet.new()
	else:
		s = Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", m)
		s.set_meta("no_chat", true)
	add_child(s)
	seed(11)
	for i in 30:
		await get_tree().process_frame
	if bas.begins_with("konus"):
		s.set("talking", true)
		for i in 60 + int("0" + bas.substr(5)):
			await get_tree().process_frame
	var g = s.get_node_or_null("GDeri")
	var sk: Skeleton3D = g.skel
	var son := {}
	var eb := {}
	s.call("emote", tur)
	for i in int(_arg("kare_say", "100")):
		await get_tree().process_frame
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
			var qf := sk.get_bone_global_pose(z["kem"][1]).basis.get_rotation_quaternion()
			var qh := sk.get_bone_global_pose(z["kem"][2]).basis.get_rotation_quaternion()
			var q := qf.inverse() * qh
			if son.has(y):
				var d := rad_to_deg((son[y][0] as Quaternion).angle_to(q))
				var de := rad_to_deg((son[y][1] as Quaternion).angle_to(qh))
				var e: Array = eb.get(y, [0.0, 0, 0, 0.0, 0.0])
				if d > e[0]:
					e[0] = d
					e[1] = i
				if d > 12.0:
					e[2] += 1
				if i <= 15:
					e[3] = maxf(e[3], d)
				e[4] = maxf(e[4], de)
				eb[y] = e
				if _arg("dok") == "1":
					print("KARE %s %s %d bag=%.1f dunya=%.1f w2=%.2f w2k=%.2f anim=%s" % [tur, y, i, d, de, g._w2, g._w2k, g.ap.current_animation])
			son[y] = [q, qh]
	for y: String in eb:
		var e: Array = eb[y]
		print("TEPKI %s %s %s %s enb=%.1f k=%d >12=%d ilk05=%.1f dunya=%.1f" % [m, tur, bas, y, e[0], e[1], e[2], e[3], e[4]])
	s.queue_free()
	await get_tree().process_frame

extends Node
## G38: tepki kliplerinde (ham) elin dünya ve ön kola göre kare başı dönüşü (30 fps). KLIPEL model klip L/R enb_bag enb_dunya t
func _ready() -> void:
	var ms: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			ms = a.substr(6).split(",")
	for m in ms:
		var s: Node3D = Hikmet.new() if m == "hikmet" else Person.new({})
		if m != "hikmet":
			s.set_meta("gderi_model", m)
			s.set_meta("no_chat", true)
		add_child(s)
		for i in 3:
			await get_tree().process_frame
		var g = s.get_node_or_null("GDeri")
		if g == null:
			print("KLIPEL %s YOK" % m)
			continue
		var sk: Skeleton3D = g.skel
		var ap: AnimationPlayer = g.ap
		for k: String in ["agree", "greet_01", "fold_arms", "afraid", "victory_celebration", "cheer", "laugh_01"]:
			if not ap.has_animation(k):
				continue
			var an := ap.get_animation(k)
			var iz := []
			for i in an.get_track_count():
				if an.track_get_type(i) == Animation.TYPE_ROTATION_3D:
					var b := sk.find_bone(String(an.track_get_path(i).get_concatenated_subnames()))
					if b >= 0:
						iz.append([i, b])
			var son := {}
			var eb := {"R_": [0.0, 0.0, 0.0], "L_": [0.0, 0.0, 0.0]}
			var t := 0.0
			while t <= an.length:
				for e: Array in iz:
					sk.set_bone_pose_rotation(e[1], an.rotation_track_interpolate(e[0], t))
				for y: String in ["R_", "L_"]:
					var qf := sk.get_bone_global_pose(sk.find_bone(y + "Forearm")).basis.get_rotation_quaternion()
					var qh := sk.get_bone_global_pose(sk.find_bone(y + "Hand")).basis.get_rotation_quaternion()
					if son.has(y):
						var d := rad_to_deg((son[y][0] as Quaternion).angle_to(qf.inverse() * qh))
						var dw := rad_to_deg((son[y][1] as Quaternion).angle_to(qh))
						eb[y][0] = maxf(eb[y][0], d)
						if dw > eb[y][1]:
							eb[y][1] = dw
							eb[y][2] = t
					son[y] = [qf.inverse() * qh, qh]
				t += 1.0 / 30.0
			print("KLIPEL %s %s R bag=%.1f dunya=%.1f t=%.2f | L bag=%.1f dunya=%.1f t=%.2f / %.2f" % ([m, k] + eb["R_"] + eb["L_"] + [an.length]))
		s.queue_free()
	get_tree().quit()

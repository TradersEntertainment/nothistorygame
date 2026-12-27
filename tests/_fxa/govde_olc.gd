extends Node3D
## W20 FX-A ölçü: boşta duran kişinin gövde yerleşimi (gövde çerçevesinde, ayak ortasına göre, cm). headless:
## godot --headless --fixed-fps 30 --path . res://tests/_fxa/govde_olc.tscn -- --gderi=1 modeller=nihat2,H:hikmet sure=10
var _k: Array = []
func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 1.2, 5)
	var ad := "nihat2"
	var sure := 10.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("modeller="):
			ad = a.substr(9)
		if a.begins_with("sure="):
			sure = float(a.substr(5))
	var x := 0.0
	for m in ad.split(","):
		var s: Node3D
		if m.begins_with("H:"):
			s = Hikmet.new()
		else:
			s = Person.new({"coat": Color("6a5a4a")})
			s.set_meta("gderi_model", m)
			s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x - 2.0, 0, 0)
		x += 1.2
		_k.append([m, s, {}, 0])
	var t := 0.0
	while t < sure:
		await get_tree().process_frame
		t += 1.0 / 30.0
		if t < 3.0:
			continue
		for e: Array in _k:
			var g = (e[1] as Node).get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			var sk: Skeleton3D = g.skel
			var gi := (g.rig.body as Node3D).global_transform
			var al := func(n: String) -> Vector3:
				return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
			var ay: Vector3 = ((al.call("L_Foot") as Vector3) + (al.call("R_Foot") as Vector3)) * 0.5
			for n in ["Hip", "Waist", "Spine01", "Spine02", "NeckTwist01", "Head", "L_Upperarm", "R_Upperarm", "L_Hand", "R_Hand", "L_Foot", "R_Foot"]:
				var d: Vector3 = gi.basis.orthonormalized().inverse() * ((al.call(n) as Vector3) - ay)
				e[2][n] = (e[2] as Dictionary).get(n, Vector3.ZERO) + d
			e[3] += 1
	for e: Array in _k:
		var o := "GOVDE %-12s n=%d" % [e[0], e[3]]
		for n: String in e[2]:
			var d: Vector3 = (e[2][n] as Vector3) / maxf(float(e[3]), 1.0) * 100.0
			o += " | %s yan %.1f yuk %.0f on %.1f" % [n, d.x, d.y, d.z]
		print(o)
	get_tree().quit()

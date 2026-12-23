extends Node3D
## 17 önsözü, Radu: siniyi kütüğe koyar, doğrulur, yürür. Koyuştan sonra leğen ve ayakların kişiye göre yeri (kişi uzayı, m).
## kisi=radu  Satır: SINI t= leğen(y,z) solayak(y,z) sağayak(y,z) gövde(y, eğim) w2 kilit hız
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = false
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 0.2, 60)
	cs.shape = bs
	yer.add_child(cs)
	yer.position.y = -0.1
	add_child(yer)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(2.5, 1.4, 3)
	kam.current = true
	var p := Person.new({"coat": Color("6a5a4a"), "beard": true})
	p.set_meta("gderi_model", _arg("kisi", "radu"))
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	add_child(p)
	for i in 10:
		await get_tree().process_frame
	p.carry("tray")
	await _yuru(p, Vector3(0, 0, 1.2), 1.2)
	_izle(p)
	print("SINI koyuyor")
	await p.put_carry(p.global_position + Vector3(0.0, 0.68, 0.55))
	print("SINI koydu, yürüyor")
	await _yuru(p, p.global_position + Vector3(1.4, 0, -0.9), 1.4)
	print("SINI vardı")
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()


func _yuru(p: Person, b: Vector3, hiz: float) -> void:
	var a := p.position
	var d := b - a
	p.rotation.y = atan2(d.x, d.z)
	var tw := create_tween()
	tw.tween_property(p, "position", b, d.length() / (hiz * 0.7))
	await tw.finished


func _izle(p: Person) -> void:
	var g: Node = p.get_node("GDeri")
	var t := 0.0
	var k := 0
	while is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1
		if k % 10 != 0:
			continue
		g.skel.force_update_all_bone_transforms()
		var x: Transform3D = p.global_transform.affine_inverse() * g.skel.global_transform
		var y := func(ad: String) -> Vector3: return (x * (g.skel.get_bone_global_pose(g.skel.find_bone(ad)) as Transform3D)).origin
		var h: Vector3 = y.call("Hip")
		var l: Vector3 = y.call("L_Foot")
		var r: Vector3 = y.call("R_Foot")
		var b: Vector3 = y.call("Head")
		print("SINI t=%.2f legen=%.2f,%.2f sol=%.2f,%.2f sag=%.2f,%.2f bas=%.2f,%.2f govde=%.2f,%.2f/%.2f w2=%.2f wa=%.2f k=%d hiz=%.2f is=%s" % [t, h.y, h.z, l.y, l.z, r.y, r.z, b.y, b.z,
				p.rig.body.position.y, p.rig.body.position.z, p.rig.body.rotation.x, g._w2, g._wa, p.rig.lock, p.rig.speed, p.rig.activity])

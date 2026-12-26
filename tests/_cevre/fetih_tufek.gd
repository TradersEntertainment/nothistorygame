extends Node3D
## Tüfekçinin elleri nerede: Gunner'ın kurduğu kişinin iskeletindeki omuz, dirsek, bilek yerleri (başsız ölçüm)

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 3.0)
	cam.current = true
	for k in 3:
		var look: Dictionary = [{"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "helm", "mustache": true, "beard": true},
			{"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")},
			{"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "helm", "mustache": true, "beard": true}][k]
		_olc(k, look)


func _olc(k: int, look: Dictionary) -> void:
	var gn: Node3D = load("res://scripts/combat/gunner.gd").new()
	gn.set_process(false)
	add_child(gn)
	gn.set_process(false)
	gn.position = Vector3(k * 3.0, 0, 0)
	var b = Person.new(look)
	for m in ["no_talk", "no_chat", "no_yield", "climber"]:
		b.set_meta(m, true)
	gn.soldier = b
	gn.add_child(b)
	b.rig.lock += 1
	gn._build_gun()
	for i in 90:
		if k < 2 or i < 40:
			gn._pose()
		await get_tree().process_frame
		if i in [5, 38, 60, 88]:
			var d = b.get_node_or_null("GDeri")
			if d == null:
				print("TUF %d kare=%d GDeri yok" % [k, i])
				continue
			var s := "TUF %d kare=%d tufek=%s" % [k, i, (b.to_local(gn._gun.global_position) as Vector3).snapped(Vector3.ONE * 0.01)]
			for z in d.get("_zincir"):
				if z["tur"] == "kol":
					s += " %s:" % z["yan"]
					for kem in z["kem"]:
						s += str(b.to_local(d.skel.global_transform * d.skel.get_bone_global_pose(kem).origin).snapped(Vector3.ONE * 0.01))
			print(s)
			if i == 38:
				var g = gn._gun
				var m: Array = g.get_meta("tufek")
				var Kv = load("res://scripts/npc/kavrama.gd")
				print("TUFM %d meta=%s kesit=%s | %s olcek=%s" % [k, m, Kv.kesit(g, "tufek", m[1]), Kv.kesit(g, "tufek", m[2]), g.global_basis.get_scale()])
				for z in d.get("_zincir"):
					if z["tur"] == "kol":
						var sk: Transform3D = d.skel.global_transform
						var th: Array = d._tufek_el(z, sk.affine_inverse())
						print("TUFE %d %s hedef=%s a=%.2f b=%.2f olc=%.2f" % [k, z["yan"], (b.to_local(sk * (th[0] as Vector3))).snapped(Vector3.ONE * 0.01) if not th.is_empty() else "BOS", z["a"], z["b"], sk.basis.get_scale().x])
	if k == 2:
		get_tree().quit()

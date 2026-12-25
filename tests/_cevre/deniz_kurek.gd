extends Node3D
## Kürekçilerin elleri sapta mı: her kürekçide iki avucun sap eksenine uzaklığı (dinlenirken, yakalayışta, bitişte)
var ks: Array = []
var cam: Camera3D

func _ready() -> void:
	GameState.autotest = true
	cam = Camera3D.new()
	add_child(cam)
	var g := SeaBattle.war_galley(self, Vector3.ZERO, 0.0)
	SeaBattle.add_rowers(g, -1.0, true)
	SeaBattle.add_rowers(g, 1.0, true, [], "turban")
	for r in g.get_meta("rowers", []):
		ks.append(["kadirga", r])
	var b := Node3D.new()
	add_child(b)
	b.position = Vector3(12, 0, 0)
	for i in 4:
		var s := 1.0 if i % 2 == 0 else -1.0
		var z := -2.0 + i * 1.4
		var p := Person.new({"coat": Color("6a5040"), "hat": "turban"})
		preload("res://scripts/level/donanma.gd").tayfa(p, i)
		p.position = Vector3(s * 0.45, 0.4, z)
		b.add_child(p)
		p.set_activity("row")
		p.rig.row_phase = Rig.ROW_REST
		if i < 2:
			OarGrip.attach(p, [[OarGrip.make_oar(b, Vector3(s * 0.95, 0.9, z + 0.5), s, 0.85, 2.4, 0.035, Vector2(0.55, 0.2), 0.12), "both"]])
			ks.append(["19o", p])
		else:
			p.position.x = 0.0
			var l: Array = []
			for sx: float in [-1.0, 1.0]:
				l.append([OarGrip.make_oar(b, Vector3(sx * 0.95, 0.9, z + 0.5), sx, 0.85, 2.0, 0.035, Vector2(0.5, 0.18), 0.12), "auto"])
			OarGrip.attach(p, l)
			ks.append(["19cift", p])
	cam.global_position = Vector3(4, 3, 6)
	cam.look_at(Vector3(1, 1.5, 0))
	cam.make_current()
	await get_tree().create_timer(3.0).timeout
	for d: Array in [["dinlen", Rig.ROW_REST], ["basta", 0.02], ["orta", 0.2], ["bitis", 0.41], ["geri", 0.7]]:
		for k in ks:
			k[1].rig.row_phase = d[1]
		await get_tree().create_timer(1.6).timeout
		_yaz(d[0])
	get_tree().quit()

func _yaz(ne: String) -> void:
	for k in ks:
		var r: Node3D = k[1]
		var og: OarGrip = null
		for c in r.get_children():
			if c is OarGrip:
				og = c
		var gd: Node = null
		for c in r.find_children("*", "", true, false):
			if "_zincir" in c and "kisi" in c:
				gd = c
		var s := "KUREK %-7s %-8s %s m=%s sm=%.2f lean=%.2f" % [ne, k[0], r.position.snapped(Vector3.ONE * 0.1), r.get_meta("gderi_model", "?"), og.reach_miss, r.rig.body.rotation.x]
		for i in 2:
			var t: Array = r.rig.temas[i]
			if t.is_empty():
				s += " | temas YOK"
				continue
			var P: Vector3 = t[1]
			var A: Vector3 = t[2]
			s += " | k%d yas=%d" % [i, Engine.get_process_frames() - int(t[5])]
			if gd == null:
				s += " GDERI YOK"
				continue
			for z: Dictionary in gd._zincir:
				if z["tur"] != "kol" or z["yan"] != ("l" if i == 0 else "r"):
					continue
				var sk: Skeleton3D = gd.skel
				var H := sk.global_transform * sk.get_bone_global_pose(z["kem"][2]).origin
				var om := sk.global_transform * (z["s"] as Vector3)
				var kol := (float(z["a"]) + float(z["b"])) * sk.global_basis.get_scale().x
				var d := H - P
				s += " el-sap=%.2f el-hedef=%.2f omuz-hedef=%.2f kol=%.2f tur=%s" % [(d - A * d.dot(A)).length(), d.length(), om.distance_to(P), kol, z.get("kv_tur", "-")]
		print(s)

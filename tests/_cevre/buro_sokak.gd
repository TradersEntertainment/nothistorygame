extends Node3D
## 1977 ve 2026 caddelerinde yürünecek yerler boş mu, dolmuş arabaya giriyor mu; kuş sürüsü gökte birden belirip kayboluyor mu. bassiz.sh ile
func _bos(p: Vector3, r := 0.3) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = 1.6
	q.shape = c
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
	q.collision_mask = 1
	var l := get_world_3d().direct_space_state.intersect_shape(q, 2)
	return "" if l.is_empty() else str(((l[0]["collider"] as Node).get_parent()).name) + "/" + str((l[0]["collider"] as Node).name)


func _zemin(x: float, z: float) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 1.2, z), Vector3(x, -3, z), 1))
	return (h["position"] as Vector3).y if not h.is_empty() else -99.0


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 4.0)
	cam.current = true
	for ad: String in ["1977", "2026"]:
		var s: Node3D = load("res://scripts/level/street1977.gd").new() if ad == "1977" else load("res://scripts/level/monday.gd").new("W2", false)
		add_child(s)
		for k in 4:
			await get_tree().physics_frame
		var x0 := -48.0 if ad == "1977" else -88.0
		var x1 := 48.0 if ad == "1977" else 73.0
		for z: float in ([-3.4, 0.0, 3.9] if ad == "1977" else [-3.3, 0.2, 2.0, 7.4]):
			var dol := ""
			var yok := 0
			var x := x0
			while x <= x1:
				var g := _zemin(x, z)
				if g < -50.0:
					yok += 1
				var e := _bos(Vector3(x, maxf(g, 0.0), z))
				if e != "":
					dol += " %.0f:%s" % [x, e]
				x += 1.0
			print("%s z=%.1f zeminsiz=%d dolu=%s" % [ad, z, yok, dol.left(700)])
		if ad == "1977":
			for p: Vector3 in [Street1977.SPAWN, Street1977.KIOSK + Vector3(0, 0, -1.3), Street1977.KAHVE + Vector3(0, 0, 1.5), Street1977.AGENCY_DOOR + Vector3(0, 0, -0.9), Street1977.VISITOR]:
				print("NOKTA %s %s" % [p, _bos(p + Vector3(0, 0.12, 0), 0.25)])
			var dd: Node3D = s.get("dolmus")
			var onceki := dd.global_position
			var en := 0.0
			var gx0 := 99.0
			var gx1 := -99.0
			var carp := {}
			for k in 2400:
				s._process(0.05)
				var ad2 := dd.global_position.distance_to(onceki)
				if ad2 > 1.0 and dd.visible:
					print("DOLMUS sicradi %.1f m %s -> %s" % [ad2, onceki, dd.global_position])
				en = maxf(en, ad2 / 0.05)
				gx0 = minf(gx0, dd.global_position.x)
				gx1 = maxf(gx1, dd.global_position.x)
				onceki = dd.global_position
			print("DOLMUS en hizli %.1f m/s x %.0f..%.0f %s" % [en, gx0, gx1, carp])
		s.queue_free()
		await get_tree().physics_frame
		await get_tree().physics_frame
	var ku: Node3D = load("res://scripts/level/kus_suru.gd").kur(self, [Vector3(0, 0, -20), Vector3(0.6, 0, -20.4)], {"seed": 3})
	cam.position = Vector3(0, 1.6, 0)
	cam.look_at(Vector3(0, 1.6, -20))
	var d: Dictionary = ku._k[0]
	var n: Node3D = d["n"]
	var son := ""
	for k in 9000:
		var t := k * 0.02
		if t > 3.0 and t < 4.0:
			cam.position = Vector3(0, 1.6, -17.5)
		elif t >= 4.0 and t < 40.0:
			cam.position = Vector3(0, 1.6, 0)
		elif t >= 40.0:
			cam.rotation.y = PI
		if t > 80.0:
			cam.rotation.y = 0.0
		var o_v := n.visible
		var o_s := n.scale.x
		ku._process(0.02)
		var du := "%d %s" % [d["hal"], n.visible]
		if du != son or absf(n.scale.x - o_s) > 0.05:
			print("KUS t=%.1f hal=%s gorunur=%s olcek=%.2f uzak=%.0f" % [t, d["hal"], n.visible, n.scale.x, cam.global_position.distance_to(n.global_position)])
			son = du
	get_tree().quit()

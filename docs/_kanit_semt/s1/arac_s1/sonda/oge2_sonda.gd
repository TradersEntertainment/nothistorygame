extends Node3D
func _ready() -> void:
	for e in [["sapel", 0.75], ["sapel", 1.0], ["kilise_kucuk", 1.0], ["kilise_orta", 0.75], ["harap_kilise", 0.75], ["harabe_sarmasik", 1.0], ["harabe_kemer", 1.0], ["mezarlik", 0.5], ["manastir", 0.6], ["cit", 4.5], ["duvar", 6.0], ["ciftlik", 1.0], ["kulube", 1.0]]:
		var n := Node3D.new(); add_child(n); n.set_meta("tohum", 5)
		match e[0]:
			"cit": IstBitkiYama.build_cit(n, 0.5, 0, e[1])
			"duvar": IstBitkiYama.build_bahce_duvari(n, 0.5, 0, e[1])
			"ciftlik": IstEvler.ev(n, 7.0, 6.0, 3.4, 5, 0, "teras")
			"kulube": IstEvler.ev(n, 4.0, 4.0, IstEvler.KULUBE_H, 5, 0, "kulube")
			_: IstKiliseler.build(e[0], n, e[1], 0)
		var b := AABB(); var ilk := true
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = m.global_transform * m.get_aabb()
			b = bb if ilk else b.merge(bb); ilk = false
		print("OGE2 ", e, " ", b.position.snapped(Vector3.ONE * .1), " ", b.end.snapped(Vector3.ONE * .1))
		for cs in n.find_children("*", "CollisionShape3D", true, false):
			print("OGE2   ", cs.shape.get_class(), " ", cs.shape.size.snapped(Vector3.ONE * .1) if cs.shape is BoxShape3D else "-", " ", cs.global_position.snapped(Vector3.ONE * .1), " ", snappedf(cs.global_rotation.y, 0.1))
		n.free()
	get_tree().quit()

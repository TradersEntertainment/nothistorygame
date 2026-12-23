extends Node3D
func _ready() -> void:
	_kos.call_deferred()
func _kos() -> void:
	var c := IstGeo.w2(-760, 0)
	IstDunya.build(self, false, Vector3(c.x, 40, c.y))
	var sk = IstMahalleDoku.aktif.sk
	var a := {}
	for o in sk.oge: a[o["tur"]] = int(a.get(o["tur"], 0)) + 1
	print("OGESONDA oge=", JSON.stringify(a, "", true))
	var dk := {}
	for o in sk.doku: dk[o["tur"]] = int(dk.get(o["tur"], 0)) + 1
	print("OGESONDA doku=", JSON.stringify(dk, "", true))
	print("OGESONDA avlu=", sk.avlu.size(), " ", sk.avlu[0])
	var ay := {}
	for t in a:
		if String(t).begins_with("set_") or Ayrinti._find(t).size() > 0:
			var n := Node3D.new(); add_child(n)
			Ayrinti.build(t, n, 1.0, 1)
			var b := AABB(); var ilk := true
			for m in n.find_children("*", "MeshInstance3D", true, false):
				var bb: AABB = m.global_transform * m.get_aabb()
				b = bb if ilk else b.merge(bb); ilk = false
			ay[t] = [snapped(b.position, Vector3.ONE * 0.1), snapped(b.end, Vector3.ONE * 0.1), n.find_children("*", "CollisionShape3D", true, false).size()]
			n.free()
	for t in ay: print("OGESONDA kutu ", t, " ", ay[t])
	get_tree().quit()

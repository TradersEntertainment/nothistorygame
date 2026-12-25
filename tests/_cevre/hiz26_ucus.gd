extends Node
## Uçuş taraması: yeni (bir kez + eklenenler) ile eski (her kalkışta baştan sona) aynı düğümleri buluyor mu? (bassiz.sh)
var ch: Node
var pw: Node


func _kutu(x: float, gor: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3, 3, 3)
	mi.mesh = bm
	mi.position = Vector3(x, 60, 0)
	mi.visible = gor
	return mi


func _eksik() -> Array:
	var out: Array = []
	var yig: Array = [ch]
	while not yig.is_empty():
		var n: Node = yig.pop_back()
		if pw._tara_dur(n) or (n is Node3D and not (n as Node3D).visible):
			continue
		yig.append_array(n.get_children())
		if n is GeometryInstance3D and not n.has_meta("soft") and not n.has_meta("flight_checked"):
			out.append(n)
	return out


func _ready() -> void:
	var t := get_tree()
	ch = (load("res://scenes/chapter35o.tscn") as PackedScene).instantiate()
	t.root.add_child.call_deferred(ch)
	await t.create_timer(4.0).timeout
	t.current_scene = ch
	var pl = ch.get("player")
	var A := _kutu(100.0, false)
	ch.add_child(A)
	pw = pl.enable_nihat_powers(11)
	for i in 5:
		await t.physics_frame
	print("UCUS kok=", pw._tara_kok == ch, " ilk eksik=", _eksik().size(), " kalan=", pw._tara_kalan.size(), " A=", A.get_child_count() > 0)
	A.visible = true
	var ust := Node3D.new()
	var B := _kutu(110.0, true)
	ust.add_child(B)
	ch.add_child(ust)
	var gz := Node3D.new()
	gz.visible = false
	var C := _kutu(120.0, true)
	gz.add_child(C)
	ch.add_child(gz)
	var S := _kutu(140.0, true)      # eklenip hemen silinen
	ch.add_child(S)
	S.free()
	await t.physics_frame
	print("UCUS 2 once eksik=", _eksik().size())
	var y1: int = pw.ensure_flight_solids()
	print("UCUS 2 yapilan=", y1, " A=", A.get_child_count() > 0, " B=", B.get_child_count() > 0, " C=", C.get_child_count() > 0, " eksik=", _eksik().size())
	gz.visible = true
	var D := _kutu(130.0, true)
	ust.add_child(D)
	await t.physics_frame
	var y2: int = pw.ensure_flight_solids()
	print("UCUS 3 yapilan=", y2, " C=", C.get_child_count() > 0, " D=", D.get_child_count() > 0, " eksik=", _eksik().size())
	await t.create_timer(3.0).timeout
	pw.ensure_flight_solids()
	var e := _eksik()
	print("UCUS 4 eksik=", e.size(), " ", e.slice(0, 5))
	print("UCUS BITTI")
	t.quit()

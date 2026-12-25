extends Node
func _ready() -> void:
	var TS = load("res://tests/_cevre/sg_ters.gd")
	for lod in 2:
		var h := Node3D.new()
		add_child(h)
		load("res://scripts/world/ist/kemer_su.gd").build_bozdogan(h, 0.5, lod)
		TS.tara(h)
	print("SGMK kemer tamam")
	var g := Galata.new()
	g.in_world = false
	add_child(g)
	await get_tree().process_frame
	TS.tara(g)
	var t0 := Time.get_ticks_msec()
	var ip := g.get_node_or_null("Iskele") as Node3D
	print("SGMK iskele ", ip, " ", ip.global_position if ip else null)
	await g.iskele_al(0.3)
	print("SGMK iskele sonra ", ip.get_parent().name, " ", ip.global_position, " gorunur=", ip.visible, " ms=", Time.get_ticks_msec() - t0)
	var w := SeaWalls.new()
	add_child(w)
	await get_tree().process_frame
	TS.tara(w)
	print("SGMK bitti")
	get_tree().quit()

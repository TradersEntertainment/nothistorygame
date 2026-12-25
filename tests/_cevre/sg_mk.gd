extends Node
## Verilen kurucuları tek tek kurar, ters sarımlı ağları yazar: -- level/galata.gd level/sea_walls.gd …
func _ready() -> void:
	var TS = load("res://tests/_cevre/sg_ters.gd")
	for y: String in OS.get_cmdline_user_args():
		var t0 := Time.get_ticks_msec()
		var s = load("res://scripts/" + y)
		if s == null or not s.can_instantiate():
			print("SGMK yok ", y)
			continue
		var g = s.new()
		if not g is Node:
			print("SGMK dugum degil ", y)
			continue
		if "in_world" in g:
			g.in_world = false
		g.name = y.get_file().get_basename()
		add_child(g)
		await get_tree().process_frame
		await get_tree().process_frame
		print("SGMK ", y, " kuruldu ms=", Time.get_ticks_msec() - t0)
		TS.tara(g, true)
		if y.ends_with("galata.gd"):
			var ip := g.get_node_or_null("Iskele") as Node3D
			await g.iskele_al(0.3)
			print("SGMK iskele sonra ", ip.global_position, " gorunur=", ip.visible)
		g.queue_free()
		await get_tree().process_frame
	print("SGMK bitti")
	get_tree().quit()

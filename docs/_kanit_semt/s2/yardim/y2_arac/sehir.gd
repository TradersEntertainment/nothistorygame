extends Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	_k.call_deferred()
func _k() -> void:
	var ch := (load("res://scenes/chapter19.tscn") as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch); get_tree().current_scene = ch
	for i in 20: await get_tree().physics_frame
	for ad: String in ["S2Revak","S2Kiliseler","S2ZincirDunya","S2KiyiSuru"]:
		var n := ch.find_children(ad + "*", "", true, false)
		print("SEHIR ", ad, " ", n.size(), " alt=", (n[0].get_child_count() if n.size() else 0), " yer=", (n[0].get_child(0).global_position if n.size() and n[0].get_child_count() else null))
	var v := []
	for c in ch.find_children("*", "", true, false):
		if c is HornWorld: v.append([c.region_name, c.get_child_count()])
	print("SEHIR horn ", v)
	get_tree().quit()

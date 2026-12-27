extends Node
## bassiz.sh: 22o'nun hatalı oyuncu davranışları (D:/oyun_gecici/duz22o/dene.gd)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.flags["guards_like_tolga"] = true
	var ch: Node = (load("res://scenes/chapter22o.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(6.0).timeout
	if ch.get("player") == null:
		print("D22 KURULMADI")
		get_tree().quit()
		return
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string("D:/oyun_gecici/duz22o/dene.gd")
	print("D22 yukle ", g.reload(), " t=", Time.get_ticks_msec())
	var o = g.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum22="):
			o.bolum = a.get_slice("=", 1)
	await o.k(ch, ch.get("player"))

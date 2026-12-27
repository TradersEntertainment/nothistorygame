extends Node
## bassiz.sh ile oynanış senaryosu (görüntüsüz): --zincir="8:yuru.gd:is=8;…" (senaryolar C:/oyun/kare/oyn/s). Sürücü zincir.gd'dir; kare çekilmez.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var z := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--zincir="):
			z = s.substr(9)
	seed(1453)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % z.get_slice(":", 0)) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(2.0).timeout
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string("C:/oyun/kare/oyn/s/zincir.gd")
	g.reload()
	var n = g.new()
	get_tree().root.add_child(n)
	n.basla(ch)

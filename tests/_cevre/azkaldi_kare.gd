extends Node
## "Az kalmıştı" bildiriminin karesi: kaybetme botuyla düelloya girer, tek rakip ve az canla GERÇEK darbeyi bekler, yenilgiyi çeker.
##   sahne_kare.sh azkaldi azkaldi_kare.tscn --autotest=lose bolum=22o kareler=C:/oyun/kare/azkaldi
class Gozcu extends Node:
	var yer := ""
	var d: Node
	var t := 0.0
	var i := 0
	var bitti := false
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(dt: float) -> void:
		if d == null:
			var g := get_tree().get_nodes_in_group("active_duel")
			if g.is_empty() or g[0].alive_enemies().is_empty():
				return
			d = g[0]
			d.finished.connect(func(w: bool) -> void:
				print("AZKARE bitti kazandi=%s" % w)
				t = 0.0
				bitti = true)
			return
		if not bitti:
			if not is_instance_valid(d):
				d = null
				return
			var a: Array = d.alive_enemies()
			for k in range(1, a.size()):
				d.enemies.erase(a[k])
			d.reserve = 0
			if not a.is_empty():
				a[0].hp = a[0].max_hp * 0.18
			d.hp = minf(d.hp, 5.0)
			if d.link_player:
				d.player.hp = minf(d.player.hp, 5.0)
			return
		t += dt
		if t > i * 0.5 + 0.2:
			i += 1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/a_%02d.jpg" % [yer, i])
			if i >= 6:
				get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	var b := "22o"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			g.yer = a.substr(8)
		if a.begins_with("bolum="):
			b = a.substr(6)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % b)

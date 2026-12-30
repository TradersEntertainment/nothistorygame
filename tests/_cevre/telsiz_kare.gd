extends Node
## Telsizle oyalama denemesi: bölümü botla açar, dinleyen nöbetçi olunca oyuncuyu yakınına koyar, telsizi bıraktırır, oyuncunun gözünden çeker.
##   sahne_kare.sh telsiz25 telsiz_kare.tscn --autotest=osm_yan bolum=25 kareler=C:/oyun/kare/telsiz25
class Gozcu extends Node:
	var bant := false      # bant=1: konan telsizin tuşu koli bandıyla bantlanır
	var yer := ""
	var n: Node
	var pl: Player
	var t := 0.0
	var i := 0
	var kim: Node3D
	var bek := 0.0
	var ilk := Vector3.ZERO
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(dt: float) -> void:
		if n == null:
			bek += dt
			if bek < 1.0:
				return
			bek = 0.0
			pl = get_tree().get_first_node_in_group("player") as Player
			if pl == null:
				for q in get_tree().root.find_children("*", "Player", true, false):
					pl = q
			if pl == null:
				return
			var bs := get_tree().current_scene
			if bs != null and "_devriye" in bs and bs._devriye == null and bs.city != null:      # bot koşusunda devriye kurulmaz
				GameState.autotest = false
				bs._devriye_kur()
				GameState.autotest = true
			for o in get_tree().get_nodes_in_group("ses_duyar"):
				if o.duyar_mi():
					var g: Array = o.kisi if "kisi" in o else o._ops["duyan"].call()
					if g.is_empty():
						continue
					kim = g[0]
					for x: Node3D in g:
						if x.global_position.distance_to(pl.global_position) < kim.global_position.distance_to(pl.global_position):
							kim = x
					for y in get_tree().get_nodes_in_group("yer_kurali"):
						if y.gizli():
							print("TELSIZKARE sakliyken=%s" % preload("res://scripts/player/telsiz.gd").acik(pl))
							y._cik(true)
						if not (y._yakin as Dictionary).is_empty():      # saklanma yerinin dibinden uzaklaş
							pl.global_position += Vector3(3.5, 0.1, 0).rotated(Vector3.UP, bek + i)
							return
					if "yol" in o:
						pl.global_position = kim.global_position + (pl.global_position - kim.global_position).limit_length(12.0) + Vector3(0, 0.3, 0)
					pl.frozen = false if "yol" in o else pl.frozen
					if preload("res://scripts/player/telsiz.gd").kullan(pl, get_tree().get_first_node_in_group("hud")):
						n = o
						ilk = kim.global_position
						var iz := (pl.global_position - ilk).normalized()
						if "yol" in o:
							print("TELSIZKARE devriye duydu=%s" % o.duy(pl.telsiz_yerde.global_position, pl.telsiz_yerde))
						elif bant:
							if not "tape" in GameState.bag:
								GameState.bag.append("tape")
							pl.select_item(GameState.bag.find("tape") + 1)
						else:
							pl.global_position += Vector3(iz.x, 0, iz.z) * 4.0      # bırakan uzaklaşır
						print("TELSIZKARE kondu yer=%s nobetci=%.1f m" % [pl.telsiz_yerde.global_position.snapped(Vector3.ONE * 0.1), ilk.distance_to(pl.telsiz_yerde.global_position)])
						return
					print("TELSIZKARE konamadi donuk=%s yerde=%s" % [pl.frozen, pl.is_on_floor()])
			return
		t += dt
		if t > i * 1.0 + 0.5:
			i += 1
			var d := -1.0
			if is_instance_valid(pl.telsiz_yerde):
				d = kim.global_position.distance_to(pl.telsiz_yerde.global_position)
				var b := (pl.telsiz_yerde.global_position if i % 2 == 1 else kim.global_position + Vector3(0, 1.2, 0)) - pl.camera.global_position
				pl.rotation.y = atan2(-b.x, -b.z)
				pl.camera.rotation.x = atan2(b.y, Vector2(b.x, b.z).length())
			print("TELSIZKARE %d uzak=%.1f yurudu=%.1f istem=%s elde=%s" % [i, d, kim.global_position.distance_to(ilk), pl.telsiz_yerde.istem() if is_instance_valid(pl.telsiz_yerde) else "-", pl._remote_model.visible])
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/t_%02d.jpg" % [yer, i])
			if bant and i in [1, 2] and is_instance_valid(pl.telsiz_yerde):
				print("TELSIZKARE bant elde=%s yazi=%s" % [pl.held_item(), pl.telsiz_yerde._yazi()])
				if i == 2:
					pl._use_held()
					print("TELSIZKARE bantli=%s kalan=%d bant=%d" % [pl.telsiz_yerde.bantli, pl.telsiz_yerde.kalan, GameState.charge("tape")])
			if bant and i == 4:
				pl.global_position += (pl.global_position - kim.global_position).normalized() * Vector3(4, 0, 4)
			if i == 11 and is_instance_valid(pl.telsiz_yerde):
				pl.telsiz_yerde.al()
			if i >= 12:
				get_tree().quit()

func _ready() -> void:
	var g := Gozcu.new()
	var b := "25"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kareler="):
			g.yer = a.substr(8)
		if a == "bant=1":
			g.bant = true
		if a.begins_with("bolum="):
			b = a.substr(6)
	DirAccess.make_dir_recursive_absolute(g.yer)
	get_tree().root.add_child.call_deferred(g)
	get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % b)

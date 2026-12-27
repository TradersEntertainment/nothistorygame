extends Node
## 30o: kule merdivenine tırmanan iki el ve kolluklar, gerçek hızda, oyuncunun kendi kamerasından (ilk saniye sık, sonra seyrek)
##   SURE=300 bash C:/oyun/arac/sahne_kare.sh tutus_30o tutus_30o.tscn --kare=D:/oyun_gecici/KUCUK/tutus/30o_kule
var yer := "D:/oyun_gecici/KUCUK/tutus/30o_kule"


class Bolum extends "res://scripts/chapter30o.gd":
	signal hazir

	func _run() -> void:
		phase = "tower"
		player.show_remote(true)
		var dip := tower_ladder.point_at(0.0) + tower_ladder.front_dir() * 1.3
		player.global_position = Vector3(dip.x, dip.y + 0.1, dip.z)
		player.face(tower_ladder.point_at(2.6))
		player.frozen = false
		await hud.fade_to(0.0, 0.2)
		hazir.emit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--kare="):
			yer = q.trim_prefix("--kare=")
	DirAccess.make_dir_recursive_absolute(yer)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	await get_tree().process_frame
	var ch := Bolum.new()
	ch.name = "Chapter30o"
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	await ch.hazir
	await get_tree().create_timer(1.0, true, false, true).timeout
	var p: Player = ch.player
	Input.action_press("move_forward")
	var t := 0.0
	var son := -1.0
	var k := 0
	while t < 9.0 and k < 34:
		await RenderingServer.frame_post_draw
		t += get_process_delta_time()
		var sik := p.ladder == null or p._ladder_t < 1.6
		if t - son >= (0.12 if sik else 0.45):
			son = t
			k += 1
			var g := p.free_hand.position.distance_to(p._both_l) if p._both_l != Vector3.INF else -1.0
			get_viewport().get_texture().get_image().save_jpg(yer.path_join("k%02d_%04.2fs_t%.1f_uz%d.jpg" % [k, t, p._ladder_t if p.ladder else -1.0,
				int(p.free_rig._iskelet.get_node("KollukUzanti").visible) if p.free_rig._iskelet and p.free_rig._iskelet.has_node("KollukUzanti") else 9]), 0.9)
			if g < 0.0 and k > 28:
				break
	Input.action_release("move_forward")
	print("TUTUS30O bitti kare=%d" % k)
	get_tree().quit()

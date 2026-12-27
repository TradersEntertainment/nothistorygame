extends Node
## Telsizdekinin kartı bölümün içinden: 5. bölümde Tolga'nın üç gecesi (ordugâh, şehir, hücre) ve Rıza; bölümün akışı durur, kart konuşur
##   SURE=300 bash C:/oyun/arac/sahne_kare.sh kart_yeri kart_yeri_kare.tscn --kare=C:/oyun/kare/gece28/KUCUK/kart
var yer := "C:/oyun/kare/gece28/KUCUK/kart"
const Yeri := preload("res://scripts/veri/telsiz_yeri.gd")


class Bolum extends "res://scripts/chapter5.gd":
	func _run() -> void:
		player.global_position = Garage.SPAWN_POS
		player.face(Garage.PLATFORM_POS + Vector3(0, 1.3, 0))


func _ready() -> void:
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
	ch.name = "Chapter5"
	ch.scene_file_path = "res://scenes/chapter5.tscn"      # yer tablosu bölümü sahne adından tanır
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	await _sn(3.0)
	ch.hud.set_fade(0.0)
	for q: Array in [["SPK_TOLGA", "D5_T_ACCIDENT_CAMP", "4a.1"], ["SPK_TOLGA", "D5_T_ACCIDENT_CITY", "4b.1"], ["SPK_TOLGA", "D5_T_ACCIDENT_CELL", "4b.3"], ["SPK_RIZA", "D13_R_CARD", "4a.1"]]:
		GameState.chapter_outcomes[4] = q[2]
		var ad := "5_%s_%s" % [String(q[0]).trim_prefix("SPK_").to_lower(), Yeri.yer(q[0])]
		ch.hud._show_line(q[0], tr(GameState.line_variant(q[1])), true)
		await _sn(2.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(yer.path_join(ad + ".jpg"), 0.92)
		print("KART ", ad, " arka=", ch.hud._studio._arka.visible, " kart=", ch.hud._portrait.visible)
	print("KART bitti")
	get_tree().quit()


func _sn(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

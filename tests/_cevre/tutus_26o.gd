extends Node
## 26o: Nihat'ın telsiz kartı ve sancak direğinin iki elle kaldırılıp dikilmesi, oyuncunun kendi kamerasından (bot direği tutmaz)
##   SURE=300 bash C:/oyun/arac/sahne_kare.sh tutus_26o tutus_26o.tscn --kare=D:/oyun_gecici/KUCUK/tutus/26o_sancak
## Tutuş kareleri ve "TUTUS … gec_ort=" ölçüsü ortak gözcüden (tutus_film.gd)
const Film := preload("res://tests/_cevre/tutus_film.gd")
var yer := "D:/oyun_gecici/KUCUK/tutus/26o_sancak"


class Bolum extends "res://scripts/chapter26o.gd":
	signal kart
	signal bitti

	func _run() -> void:
		_dalga_hazirla(_dalga_sayisi(3), 3)
		walls.make_dawn(0.01)
		player.global_position = _ova(Vector3(6.0, 0.05, 52.0))
		player.face(Vector3(0, 6.0 + OO.y, sur.dis_sur_z1()))
		player.show_remote(true)
		await hud.fade_to(0.0, 0.2)
		kart.emit()
		await hud.say("SPK_NIHAT", "D26O_N_01")
		# Surun üstü: düello kazanılmış, Hasan kulenin yanında
		water = 3
		o_ladders = 3
		phase = "o3"
		_duel_won = true
		climb_ladder.visible = true
		var yon := _sancak_yon()
		player.global_position = BANNER_TOWER + Vector3(-yon * 1.6, 0.05, 1.4)
		player.face(BANNER_TOWER + Vector3(0, 1.4, 0))
		hasan.visible = true
		hasan.global_position = Vector3(BANNER_TOWER.x - yon * 5.0, BANNER_TOWER.y, sur.dis_yol_z())
		await _raise_banner()
		await _sancak_dik()
		bitti.emit()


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
	ch.name = "Chapter26o"
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	await ch.kart
	await _sn(2.2)
	await _cek("kart_nihat")
	var g: Node = Film.Gozcu.new()
	g.kl = yer
	g.ara = 0.3
	g.en_cok = 16
	get_tree().root.add_child(g)
	while not ch._duel_won:
		await get_tree().process_frame
	Input.action_press("interact")
	await ch.bitti
	Input.action_release("interact")
	await _sn(0.6)
	await _cek("dikildi")
	print("TUTUS bitti")
	get_tree().quit()


func _sn(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _cek(ad: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(yer.path_join(ad + ".jpg"), 0.92)

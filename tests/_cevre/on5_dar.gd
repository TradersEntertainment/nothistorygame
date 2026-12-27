extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): 15'in garaj anları, bölümün kendi işlevleriyle, oyuncunun gözünden.
##   durumlar: cekmece (poliçe çekmeceden), cay (N4: çay elden ele), kart (W6: kartpostal)  → kare/ajan/tarayici/esya/vlad_NNN.jpg
const OUT := "C:/oyun/kare/ajan/tarayici/esya/"
const ARA := 4      # kaç karede bir (30 kare/sn)


class On5 extends "res://scripts/chapter15.gd":
	func _ready() -> void:
		pass

	func _process(_d: float) -> void:
		pass


var _k := 0
var _resim: Array[Image] = []


func _ready() -> void:
	preload("res://tests/_cevre/koy_denet.gd").bagla()
	GameState.shots_dir = OUT      # kurulum perdesi açılmasın
	var a := On5.new()
	add_child(a)
	a.hud = Hud.new()
	a.add_child(a.hud)
	a.player = Player.new()
	a.add_child(a.player)
	a.player.frozen = true
	a.player.gravity_on = false
	a.hud.set_cinematic(true)
	a.hud.set_fade(1.0)
	RenderingServer.frame_post_draw.connect(_cek.bind(a.hud))
	match (OS.get_cmdline_user_args() + PackedStringArray([""]))[0]:
		"cay":
			a.final_id = "time_repair"
			a.N = "N4"
			await a._scene_garage()
		"kart":
			a.W = "W6"
			await a._scene_garage()
		_:
			await a._garaj_cekmece()
	for i in _resim.size():
		_resim[i].save_jpg(OUT + "vlad_%03d.jpg" % i, 0.88)
	print("DAR bitti kare=", _resim.size(), " bellek=", OS.get_static_memory_usage() / 1048576, " vram=", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	get_tree().quit()


func _cek(hud: Hud) -> void:
	if hud._fade.color.a > 0.5:
		return
	_k += 1
	if _k % ARA or DisplayServer.get_name() == "headless":
		return
	var i := get_viewport().get_texture().get_image()
	i.resize(640, 360)
	_resim.append(i)

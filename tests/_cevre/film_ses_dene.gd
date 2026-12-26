extends Node3D
## Oyuncu filminin ses günlüğü tutuyor mu (oyuncu_film.gd _sesler): adım zemini, düz efekt, yerli efekt ve sessizlik ayrı ayrı yazılmalı.
## Koşmak: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/film_ses_dene.tscn

class Bot extends RefCounted:
	var t := 0.0
	var ilk = null
	var hud = null
	var bitti := false


func _ready() -> void:
	var b := Bot.new()
	var f: Node = load("res://tests/_cevre/oyuncu_film.gd").new()
	f.b = b
	f.kl = OS.get_user_data_dir()
	add_child(f)
	var k := Camera3D.new()
	add_child(k)
	var uzak := Node3D.new()
	uzak.position = Vector3(0, 0, -6)
	add_child(uzak)
	Audio.step_surface = "stone"
	Audio.step("kimse")
	await _bekle(f, b, 0.6)
	Audio.step_surface = "wood"
	Audio.step("kimse")
	Audio.sfx("church_bell")
	Audio.sfx_at("church_bell", uzak)
	await _bekle(f, b, 0.6)
	b.t += 20.0
	Audio.sfx("church_bell", 0.0)
	await _bekle(f, b, 0.8)
	var y := FileAccess.get_file_as_string(f.kl.path_join("film.txt"))
	print(y)
	var ok := true
	for a: String in ["ADIM stone", "ADIM wood", "church_bell", " 6 m", "SESSIZ"]:
		if not a in y:
			ok = false
			print("FILM_SES eksik: ", a)
	print("FILM_SES ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)


func _bekle(f: Node, b: Bot, sn: float) -> void:
	var u := 0.0
	while u < sn:
		await get_tree().process_frame
		u += get_process_delta_time()
		b.t += get_process_delta_time()
		f._sesler()

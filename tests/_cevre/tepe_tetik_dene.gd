extends "res://tests/_cevre/acik_kule.gd"
## "Çatıdayım" sözü nerede çalıyor: gerçek Player Ayasofya'nın kulesini ve Galata Kulesi'ni yürüyerek çıkar; oyunun tetiğinin
## (climbed_* bayrağı) çaldığı yer yazılır: ayakta mı, zemin düz mü, üstü açık mı. Rampada duran (düz ölçüsü tutmayan) da çalmalı.
##   SURE=235 N=400 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/tepe_tetik_dene.tscn   → "TEPE …" satırları ve SONUC PASS|FAIL
const Tepe := preload("res://scripts/level/tepe_tetik.gd")
const KT := preload("res://scripts/level/kule_tepesi.gd")

var izle := {}      # bayrak -> çaldığı andaki durum


func _ready() -> void:
	GameState.settings["auto_advance"] = false
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.global_position = Vector3(0, 300, 0)
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 4.0
	var isi := "cati,teras,galata,egik"      # dördü birlikte 240 sn'ye sığmayabilir: --is=galata,egik
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--is="):
			isi = x.trim_prefix("--is=")
	for i: String in isi.split(","):
		match i:
			"galata":
				await _galata()
			"egik":
				await _egik()
			_:
				await _aya(i)
	print("TEPE SONUC %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit()


func _physics_process(_d: float) -> void:
	for b: String in ["climbed_ayasofya", "climbed_galata", "egik"]:
		if bool(GameState.flags.get(b, false)) and not izle.has(b):
			izle[b] = {"yer": player.global_position.snapped(Vector3.ONE * 0.01), "egim": snappedf(rad_to_deg(player.get_floor_angle()), 0.1),
				"acik": Tepe.ustu_acik(player), "ust": Tepe.ustte(player, false)}


func _sonuc(ad: String, bayrak: String, gok: bool, en_az: float) -> void:
	var d: Dictionary = izle.get(bayrak, {})
	var iyi: bool = not d.is_empty() and d["ust"] and (d["acik"] or not gok) and (d["yer"] as Vector3).y > en_az
	print("TEPE %s %s %s" % [ad, "tamam" if iyi else "HATA", d])
	hata += 0 if iyi else 1


func _aya(son: String) -> void:
	izle.clear()
	GameState.flags.clear()
	var b := ByzCity.new()
	b.part = "aya"
	b.set("in_world", false)
	add_child(b)
	await _bekle(8)
	var c := KT.KULE
	player.global_position = c + Vector3(0, 0.1, 7.0)
	player.velocity = Vector3.ZERO
	await _bekle(30)
	var w: Array = [c + Vector3(0, 0, 3.6), c + Vector3(0, 0, 2.7)]
	for k in range(1, 61):
		var a := TAU * 2.5 * k / 60.0
		w.append(c + Vector3(sin(a) * 2.6, 0, cos(a) * 2.6))
	if son == "cati":
		w.append(c + Vector3(0, 0, -5.0))
	else:
		for k in range(1, 15):
			var a := PI * (5.0 + k / 14.0)
			w.append(c + Vector3(sin(a) * 2.6, 0, cos(a) * 2.6))
		w.append(c + Vector3(1.2, 0, 2.6))
		w.append(c + Vector3(2.6, 0, -1.8))
	var r := await _yuru(w)
	await _bekle(400)
	print("TEPE ayasofya %s yuruyus=%d son yer=%s" % [son, r, player.global_position.snapped(Vector3.ONE * 0.01)])
	_sonuc("ayasofya " + son, "climbed_ayasofya", true, 15.8 if son == "cati" else KT.TERAS_Y - 0.4)
	await _sil(b)


func _galata() -> void:
	izle.clear()
	GameState.flags.clear()
	var g := Galata.new()
	g.in_world = false
	add_child(g)
	await _bekle(8)
	var t := Galata.TOWER
	player.global_position = t + Vector3(9.0, 4.2, 0)
	player.velocity = Vector3.ZERO
	await _bekle(30)
	var w: Array = [t + Vector3(4.2, 0, 0), t + Vector3(3.05, 0, 0)]
	for k in range(1, 37):
		var a := PI * 0.5 + TAU * 1.5 * k / 36.0
		w.append(t + Vector3(sin(a) * 3.05, 0, cos(a) * 3.05))
	var up0 := PI * 0.5 + TAU * 1.5 + deg_to_rad(20.0)
	for k in range(0, 37):
		var a := up0 + TAU * 1.5 * k / 36.0
		w.append(t + Vector3(sin(a) * 3.15, 0, cos(a) * 3.15))
	w.append(t + Vector3(sin(up0 + TAU * 1.5 + 0.35) * 2.9, 0, cos(up0 + TAU * 1.5 + 0.35) * 2.9))
	w.append(t + Vector3(sin(up0 + TAU * 1.5 + 0.8) * 2.4, 0, cos(up0 + TAU * 1.5 + 0.8) * 2.4))
	var r := await _yuru(w)
	await _bekle(400)
	print("TEPE galata yuruyus=%d son yer=%s" % [r, player.global_position.snapped(Vector3.ONE * 0.01)])
	_sonuc("galata", "climbed_galata", false, Galata.TW_TOP_Y - 0.15)
	await _sil(g)


## Yedek ölçü: 25 derece eğimli zeminde kıpırdamadan duran da çalar; alt eğimde yürürken çalmaz
func _egik() -> void:
	izle.clear()
	GameState.flags.clear()
	var k := Node3D.new()
	add_child(k)
	Props.ramp(k, Vector3(0, 0, 8), Vector3(0, 7.5, -8), 6.0, Color.WHITE)
	Tepe.kur(k, AABB(Vector3(-5, -1, -12), Vector3(10, 14, 24)), func(_p: Player) -> void: GameState.flags["egik"] = true)
	player.global_position = Vector3(0, 1.2, 6.0)
	player.velocity = Vector3.ZERO
	player.frozen = false
	await _bekle(20)
	await _yuru([Vector3(0, 0, 2.0)])
	var erken := bool(GameState.flags.get("egik", false))
	await _bekle(400)
	var d: Dictionary = izle.get("egik", {})
	print("TEPE egik %s yururken=%s durunca=%s" % ["HATA" if erken or d.is_empty() else "tamam", erken, d])
	hata += 1 if erken or d.is_empty() else 0
	await _sil(k)

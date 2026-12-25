extends Node
## AÇIK DÜNYA · P5/P8 denemesi (başsız): lağım kuyusunun ağzı (acikdunya/lagim_agzi.gd) düz zeminde kurulur; oyuncu inişe yürür
## ve E hedefini görür, rampadan döşemeye çıkar, hiçbir yandan kuyuya düşmez; küfe bir tur döner (aşağı, dolu, yukarı, taşınır,
## boşalır, döner). Koşu: SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/lagim_agzi_dene.tscn [--uz=4]
const LagimAgzi := preload("res://scripts/acikdunya/lagim_agzi.gd")

var hata := 0
var oyuncu: Player
var agiz: Node3D
var gorulen: Array = []


func _ready() -> void:
	_kos.call_deferred()


func _bak(ad: String, olur: bool, ek := "") -> void:
	hata += int(not olur)
	print("AGIZDENE %s %s %s" % ["tamam" if olur else "HATA", ad, ek])


func _process(_d: float) -> void:
	if agiz and (gorulen.is_empty() or gorulen[-1][0] != agiz._evre):
		gorulen.append([agiz._evre, Time.get_ticks_msec()])


## h'ye sure saniye yürür; ziplar: her yarım saniyede zıplar. Son yeri ağzın yerelinde döner
func _yuru(bas: Vector3, h: Vector3, sure: float, ziplar := false) -> Vector3:
	oyuncu.global_position = agiz.to_global(bas + Vector3(0, 0.15, 0))
	oyuncu.velocity = Vector3.ZERO
	for i in 15:
		await get_tree().physics_frame
	var t := 0.0
	var n := 0
	while t < sure:
		var q := agiz.to_local(oyuncu.global_position)
		if Vector2(q.x - h.x, q.z - h.z).length() < 0.12:
			break
		oyuncu.face(agiz.to_global(Vector3(h.x, q.y + 1.5, h.z)))
		Input.action_press("move_forward")
		if ziplar and n % 30 == 0:
			Input.action_press("jump")
		elif ziplar and n % 30 == 6:
			Input.action_release("jump")
		await get_tree().physics_frame
		n += 1
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	Input.action_release("jump")
	for i in 20:
		await get_tree().physics_frame
	return agiz.to_local(oyuncu.global_position)


func _kos() -> void:
	var uz := 3.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--uz="):
			uz = float(arg.trim_prefix("--uz="))
	print("AGIZDENE basla uz=%.0f acilis=%d ms" % [uz, Time.get_ticks_msec()])
	var s := Node3D.new()
	s.name = "Bolum"
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	cs.shape = bs
	z.add_child(cs)
	z.position.y = -0.5
	s.add_child(z)
	oyuncu = Player.new()
	s.add_child(oyuncu)
	oyuncu.global_position = Vector3(0, 0.3, 14)
	await get_tree().process_frame
	oyuncu.frozen = false
	var t := Time.get_ticks_usec()
	agiz = LagimAgzi.kur(s, Transform3D(Basis(Vector3.UP, 0.4), Vector3(2, 0, -1)), {"uz": uz, "istem": "lagim_in"})
	print("AGIZDENE kurulum %.0f ms dugum=%d" % [(Time.get_ticks_usec() - t) / 1000.0, agiz.find_children("*", "", true, false).size()])
	for i in 30:
		await get_tree().physics_frame
	var odak: Array = [""]
	oyuncu.focus_changed.connect(func(id: String) -> void: odak[0] = id)
	var ini := agiz.to_local(agiz.inis())
	var q := await _yuru(Vector3(ini.x, 0, uz + 6.0), ini, 8.0)
	oyuncu.face(agiz.to_global(Vector3(ini.x, 0.75, uz + 0.05)))
	for i in 20:
		await get_tree().physics_frame
	_bak("inise varir", Vector2(q.x - ini.x, q.z - ini.z).length() < 0.35 and absf(q.y) < 0.1, str(q.snapped(Vector3.ONE * 0.01)))
	_bak("E hedefi", odak[0] == "lagim_in", str(odak[0]))
	for ad: String in ["dragan", "pasa"]:
		var d := agiz.to_local(agiz.durak(ad))
		q = await _yuru(d + Vector3(-0.6, 0, 2.5), d, 5.0)
		_bak("durak %s bos" % ad, Vector2(q.x - d.x, q.z - d.z).length() < 0.35, str(q.snapped(Vector3.ONE * 0.01)))
	# rampadan döşemeye: taşıyan yoldayken döşeme boş
	q = await _yuru(Vector3(0.62, 0, uz + 3.0), Vector3(0.62, 0, uz - 0.05), 6.0)
	_bak("dosemeye cikar", q.y > 0.3 or q.z > uz - 0.1, "%s evre=%s" % [q.snapped(Vector3.ONE * 0.01), agiz._evre])
	# her yandan kuyuya zorla: yürüyerek ve zıplayarak
	for k: Array in [["on", Vector3(-0.7, 0, uz + 1.4)], ["sol", Vector3(-2.6, 0, 0.7)], ["sag", Vector3(2.6, 0, 0.7)], ["arka", Vector3(-0.4, 0, -1.0)], ["doseme", Vector3(0.62, 0.4, uz - 0.1)],
			["doseme on kiyi", Vector3(0.1, 0.4, uz + 0.05)], ["doseme sag kiyi", Vector3(1.0, 0.4, uz - 0.2)]]:
		for z2: bool in [false, true]:
			q = await _yuru(k[1], Vector3(-0.1, 0, uz * 0.35), 3.0, z2)
			var ic: bool = absf(q.x) < 0.95 and q.z > 0.12 and q.z < float(agiz._zc) + 0.4
			_bak("kuyuya girilmez %s%s" % [k[0], " ziplayarak" if z2 else ""], not ic and q.y > -0.05, str(q.snapped(Vector3.ONE * 0.01)))
	# küfe bir tam tur
	oyuncu.global_position = agiz.to_global(Vector3(-3, 0.2, uz + 6))
	var son := Time.get_ticks_msec() + 75000
	while Time.get_ticks_msec() < son and gorulen.filter(func(e: Array) -> bool: return e[0] == "asagi").size() < 2:
		await get_tree().process_frame
	var ad2: Array = []
	for i in gorulen.size():
		ad2.append("%s %.1f" % [gorulen[i][0], (gorulen[i][1] - gorulen[0][1]) / 1000.0])
	var tur: Array = ["asagi", "dolar", "yukari", "al", "gider", "doker", "doner", "ver", "asagi"]
	_bak("kufe bir tur", gorulen.slice(0, 9).map(func(e: Array) -> String: return e[0]) == tur, str(ad2))
	print("AGIZDENE sonuc uz=%.0f hata=%d" % [uz, hata])
	get_tree().quit()

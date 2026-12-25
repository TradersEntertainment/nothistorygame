extends Node
## Günün akışının kareleri: kapak.sh --kod='load("res://tests/_cevre/acik_gun_kare.gd").kos(ch,pl)' ile bölümün içinde koşar, kendi kapatır.
const Akis := preload("res://scripts/acikdunya/gun_akisi.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const YOL := "D:/oyun_gecici/acik_gun/"
var ch: Node
var pl: Player
var a: Node
var kam: Camera3D
var goz := Vector3(-7.5, 1.6, -38.5)
var ates := Vector3(-4, 0, -43)


static func kos(c: Node, p: Player) -> void:
	var n: Node = load("res://tests/_cevre/acik_gun_kare.gd").new()
	n.ch = c
	n.pl = p
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	c.get_tree().root.add_child(n)


func _cek(ad: String, bekle := 8) -> void:
	for i in bekle:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(YOL + ad + ".jpg", 0.9)
	print("KARE ", ad)


func _bak(yon: Vector3, y := 0.16, fov := 72.0) -> void:
	kam.fov = fov
	kam.global_transform = Transform3D(Basis.looking_at(Vector3(yon.x, 0, yon.z).normalized() + Vector3(0, y, 0), Vector3.UP), ch.to_global(goz) if ch is Node3D else goz)


func _vakit(g: Array, s: float) -> void:
	a.vakit_yukle({"gun": Takvim.gun(g[0], g[1]), "saat": s})
	for i in 40:
		a._uygula(0.25, true, false)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(YOL)
	Engine.time_scale = 1.0
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud:
		hud.visible = false
	ch.set_process(false)
	pl.frozen = true
	pl.global_position = goz - Vector3(0, 1.55, 0)
	kam = Camera3D.new()
	kam.near = pl.camera.near
	kam.far = pl.camera.far
	kam.cull_mask = pl.camera.cull_mask
	add_child(kam)
	kam.current = true
	print("KARE far=", kam.far)
	_bak(Vector3(1, 0, 0), 0.05)
	await _cek("00_once", 20)
	var t0 := Time.get_ticks_usec()
	a = Akis.kur(ch, {"bolum": "11"})
	print("KARE kurulum %.1f ms %s" % [(Time.get_ticks_usec() - t0) / 1000.0, a.cevre.durum()])
	var dogu: Vector3 = a.kuzey * Vector3(0.94, 0, -0.34)
	var bati: Vector3 = a.kuzey * Vector3(-0.96, 0, -0.26)
	var guney: Vector3 = a.kuzey * Vector3(0, 0, 1)
	print("KARE kuzey ", a.kuzey * Vector3(0, 0, -1), " isik ", a.isik, " yan ", a._yan.size(), " kaynak ", a._kaynak)
	await _cek("01_devir", 12)
	for v: Array in [["02_dogu_2200", dogu, [25, 4], 22.0], ["03_dogu_0330", dogu, [26, 4], 3.5], ["04_dogu_0420", dogu, [26, 4], 4.33], ["05_dogu_0450", dogu, [26, 4], 4.83], ["06_dogu_0515", dogu, [26, 4], 5.25],
			["07_dogu_0630", dogu, [26, 4], 6.5], ["08_dogu_0900", dogu, [26, 4], 9.0], ["09_guney_1200", guney, [26, 4], 12.0], ["10_bati_1630", bati, [26, 4], 16.5], ["11_bati_1815", bati, [26, 4], 18.25],
			["12_bati_1850", bati, [26, 4], 18.85], ["13_bati_1920", bati, [26, 4], 19.33], ["14_bati_2000", bati, [26, 4], 20.0], ["15_bati_2130", bati, [26, 4], 21.5]]:
		_vakit(v[2], v[3])
		_bak(v[1])
		await _cek(v[0])
		print("KARE    y %.1f %s guc %.2f %s" % [a.y, a._kaynak, a.isik.light_energy, a.cevre.durum()])
	# Ateşin çevresi: gündüz ve gece aynı yerden
	for v: Array in [["16_ates_1200", 12.0], ["17_ates_1845", 18.75], ["18_ates_2300", 23.0]]:
		_vakit([26, 4], v[1])
		kam.fov = 62.0
		kam.global_transform = Transform3D(Basis.looking_at(ates + Vector3(0, 0.7, 0) - goz, Vector3.UP), goz)
		await _cek(v[0])
	# Ay: evreleri ve 22 Mayıs
	for v: Array in [["20_ay_25nisan", [26, 4], 1.5], ["21_ay_13mayis", [13, 5], 21.0], ["22_ay_16mayis", [16, 5], 21.5], ["23_ay_22mayis_1945", [22, 5], 19.75], ["24_ay_22mayis_2010", [22, 5], 20.17], ["25_ay_28mayis", [29, 5], 3.0], ["26_ay_gunduz", [16, 5], 16.0]]:
		_vakit(v[1], v[2])
		var d: Vector3 = a.g["ay"]
		kam.fov = 16.0
		kam.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), goz + Vector3(0, 6, 0))
		await _cek(v[0])
	_vakit([22, 5], 19.9)
	_bak(a.g["ay"], 0.2)
	await _cek("27_tutulma_genis")
	_vakit([24, 4], 22.5)
	_bak(a.kuzey * Vector3(0, 0, -1), 0.75)
	await _cek("28_kuzey_yildiz")
	# Süre
	_vakit([25, 4], 22.0)
	pl.camera.current = true
	for kip in ["dur", "ak"]:
		a.kip = kip
		var n := 0
		var top := 0
		var us := 0
		var en := 0
		var b := Time.get_ticks_msec()
		while Time.get_ticks_msec() - b < 6000:
			await get_tree().process_frame
			n += 1
			if a._t < 0.02:
				us += a.us_son
				en = maxi(en, a.us_son)
				top += 1
		print("KARE sure %s: %.2f ms/kare, adim ort %.0f us en cok %d us" % [kip, 6000.0 / n, us / maxf(top, 1.0), en])
	a.kip = "dur"
	# Ateş başında ertesi sabah: oyuncunun gözünden
	_vakit([25, 4], 22.0)
	pl.look_at(Vector3(ates.x, pl.global_position.y, ates.z))
	pl.camera.rotation.x = -0.2
	await _cek("30_gecis_oncesi")
	var i := [0]
	var bitti := [false]
	a.gecis_bitti.connect(func() -> void: bitti[0] = true)
	a.ates_basi(pl, ates)
	var bas := Time.get_ticks_msec()
	while not bitti[0] and i[0] < 24:
		i[0] += 1
		await _cek("31_gecis_%02d" % i[0], 1)
		print("KARE    %.1f sn %s y %.1f" % [(Time.get_ticks_msec() - bas) / 1000.0, a.saat_yazi(), a.y])
		await get_tree().create_timer(0.55).timeout
	await _cek("32_gecis_sonrasi", 20)
	print("KARE bitti")
	get_tree().quit()

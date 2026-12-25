extends Node
## Günün akışının kareleri: ET=acikgun kapak.sh 11 --adet=0 --kod='load("res://tests/_cevre/acik_gun_kare.gd").kos(ch,pl)' ile bölümün
## içinde koşar, kendi kapatır. Kareler D:/oyun_gecici/acik_gun/. Kurulumun takılması, gündüz sönen fenerler, alaca, ay, yıldız, yolda
## gün batımı (yola_bagla), E istemi (dinlenme_yeri), ateş başında bir gece, yatakta beş gün.
const Akis := preload("res://scripts/acikdunya/gun_akisi.gd")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const YOL := "D:/oyun_gecici/acik_gun/"
var ch: Node
var pl: Player
var a: Node
var kam: Camera3D
var goz := Vector3(-7.5, 1.6, -38.5)
var ates := Vector3(-4, 0, -43)
var hud: Hud


static func kos(c: Node, p: Player) -> void:
	var n: Node = load("res://tests/_cevre/acik_gun_kare.gd").new()
	n.ch = c
	n.pl = p
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	c.get_tree().root.add_child(n)


func _cek(ad: String, bekle := 6) -> void:
	for i in bekle:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(YOL + ad + ".jpg", 0.9)
	print("KARE ", ad)


func _bak(yer: Vector3, yon: Vector3, y := 0.16, fov := 72.0) -> void:
	kam.current = true
	kam.fov = fov
	kam.global_transform = Transform3D(Basis.looking_at(Vector3(yon.x, 0, yon.z).normalized() + Vector3(0, y, 0), Vector3.UP), yer)


func _vakit(g: Array, s: float) -> void:
	a.vakit_yukle({"gun": Takvim.gun(g[0], g[1]), "saat": s})
	for i in 40:
		a._uygula(0.25, true, false)
	a.cevre.is_adim(200000)


## n karenin en uzunu ve ortalaması (ms)
func _kareler(ad: String, n: int) -> void:
	var en := 0.0
	var top := 0
	var t := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		var s := Time.get_ticks_usec()
		en = maxf(en, (s - t) / 1000.0)
		top += s - t
		t = s
	print("KARE kare suresi %s: ortalama %.1f ms, en uzun %.1f ms" % [ad, top / 1000.0 / n, en])


func _izle(ad: String, ara: float, en_cok: int) -> void:
	var bitti := [false]
	a.gecis_bitti.connect(func() -> void: bitti[0] = true, CONNECT_ONE_SHOT)
	var bas := Time.get_ticks_msec()
	var i := 0
	while not bitti[0] and i < en_cok:
		i += 1
		await _cek("%s_%02d" % [ad, i], 1)
		print("KARE    %.1f sn %s %s y %.1f" % [(Time.get_ticks_msec() - bas) / 1000.0, Takvim.tarih_yazi(a.gun), a.saat_yazi(), a.y])
		await get_tree().create_timer(ara).timeout
	while not bitti[0]:
		await get_tree().process_frame


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(YOL)
	Engine.time_scale = 1.0
	hud = get_tree().get_first_node_in_group("hud") as Hud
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
	_bak(goz, Vector3(1, 0, 0), 0.05)
	await _cek("00_once", 20)
	await _kareler("kurulumdan once", 60)
	var t0 := Time.get_ticks_usec()
	a = Akis.kur(ch, {"bolum": "11"})
	print("KARE kurulum %.1f ms (dugum %d)" % [(Time.get_ticks_usec() - t0) / 1000.0, get_tree().get_node_count()])
	await _kareler("kurulum surerken", 60)
	await _cek("01_devir", 2)
	var kr := 0
	while not a.hazir_mi() and kr < 1500:
		await get_tree().process_frame
		kr += 1
	print("KARE hazir +%d kare %s" % [kr + 62, a.cevre.durum()])
	var dogu: Vector3 = a.kuzey * Vector3(0.94, 0, -0.34)
	var bati: Vector3 = a.kuzey * Vector3(-0.96, 0, -0.26)
	var yol := Vector3(0, 1.6, -9)
	for v: Array in [["02_dogu_0420", goz, dogu, [26, 4], 4.33], ["03_dogu_0450", goz, dogu, [26, 4], 4.83], ["04_dogu_0515", goz, dogu, [26, 4], 5.25], ["05_fenerli_yol_0900", yol, Vector3(0, 0, -1), [26, 4], 9.0],
			["06_bati_1815", goz, bati, [26, 4], 18.25], ["07_bati_1850", goz, bati, [26, 4], 18.85], ["08_bati_1920", goz, bati, [26, 4], 19.33]]:
		_vakit(v[3], v[4])
		_bak(v[1], v[2], 0.16 if v[1] == goz else 0.06)
		await _cek(v[0])
		print("KARE    y %.1f %s guc %.2f %s" % [a.y, a._kaynak, a.isik.light_energy, a.cevre.durum()])
	# Mutfağın ateşi öğlen
	_vakit([26, 4], 12.0)
	_bak(Vector3(-11.2, 1.6, -5.4), Vector3(-0.8, 0, 3.4), -0.3, 62.0)
	await _cek("09_mutfak_1200")
	for v: Array in [["10_hilal_13mayis", [13, 5], 21.0], ["11_ay_gunduz", [16, 5], 16.0], ["12_ay_22mayis", [22, 5], 20.17]]:
		_vakit(v[1], v[2])
		var d: Vector3 = a.g["ay"]
		kam.fov = 12.0
		kam.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), goz + Vector3(0, 6, 0))
		await _cek(v[0])
	_vakit([24, 4], 22.5)
	_bak(goz, a.kuzey * Vector3(0, 0, -1), 0.75)
	await _cek("13_kuzey_yildiz")
	if "kisa" in OS.get_cmdline_user_args():
		get_tree().quit()
		return

	# Yolda gün batımı: fenerli yolda 58 m koşu, 18.15 → 19.12
	_vakit([26, 4], 18.25)
	pl.camera.current = true
	pl.global_position = Vector3(0, 0.05, -4)
	pl.rotation = Vector3.ZERO
	pl.camera.rotation.x = 0.05
	print("KARE yol ", a.yola_bagla(pl, Vector3(0, 0.05, -66), a.gun, 19.2))
	var bas := Time.get_ticks_msec()
	var i := 0
	var en := 0
	while pl.global_position.z > -62.0:
		pl.global_position = Vector3(0, CampDay.height(0, pl.global_position.z) + 0.05, -4.0 - 5.2 * (Time.get_ticks_msec() - bas) / 1000.0)
		await get_tree().process_frame
		en = maxi(en, a.us_son)
		if (Time.get_ticks_msec() - bas) / 1500 >= i:
			i += 1
			await _cek("20_yol_%02d" % i, 0)
			print("KARE    %.1f sn z %.0f %s akis %.1f dk/sn y %.1f %s" % [(Time.get_ticks_msec() - bas) / 1000.0, pl.global_position.z, a.saat_yazi(), a._yol_v, a.y, a.cevre.durum().left(20)])
	print("KARE yol bitti %s kalan %.2f kip %s, adim en cok %d us" % [a.saat_yazi(), a.yol_kalan(), a.kip, en])
	a.dur()

	# Ateş başı: önce E istemi, sonra oyuncunun gözünden ertesi sabah
	_vakit([25, 4], 22.0)
	if hud:
		hud.visible = true
	pl.global_position = goz - Vector3(0, 1.55, 0)
	var yer: StaticBody3D = a.dinlenme_yeri(ch, ates)
	pl.look_at(Vector3(ates.x, pl.global_position.y, ates.z))
	pl.camera.rotation.x = -0.25
	pl.global_position += (Vector3(ates.x, 0, ates.z) - Vector3(goz.x, 0, goz.z)).normalized() * 2.6
	pl.frozen = false
	await _cek("30_istem", 25)
	print("KARE odak '%s' istem '%s'" % [pl.focus_id, hud.prompt_text() if hud else ""])
	pl.interacted.emit(String(yer.get_meta("interact_id")))
	await _izle("31_gecis", 0.6, 20)
	await _cek("32_gecis_sonrasi", 20)
	print("KARE odak '%s' istem '%s' katman %d donuk %s" % [pl.focus_id, hud.prompt_text() if hud else "", yer.collision_layer, pl.frozen])

	# Yatakta beş gün: 7 Mayıs gecesinden 12 Mayıs sabahına, göğe bakarak (yer: ateşin yanındaki açıklık)
	_vakit([7, 5], 22.5)
	a.uyu(pl, goz - Vector3(0, 1.6, 0), {"gun": Takvim.gun(12, 5), "saat": 5.2})
	await _izle("40_uyku", 0.8, 16)
	await _cek("41_uyku_sonrasi", 10)
	print("KARE bitti")
	get_tree().quit()

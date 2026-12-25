extends Node
## Binilebilir atın kareleri: bölümün içinde düz bir yer bulur, at ve bağlama yeri kurar, bindirir, sürer; oyuncunun gözünden
## ve dışarıdan çeker, kapatır.
##   ET=at_kare SURE=700 bash C:/oyun/arac/kapak.sh 43o --bekle=20 --kodbekle=500 --kod='var n = load("res://tests/_cevre/acik_at_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Çıktı: C:/oyun/kare/kapak/at_*.jpg
const Binek := preload("res://scripts/acikdunya/binek.gd")

var ch: Node
var pl: Player
var hud
var kam: Camera3D
var at


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kaydet(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/at_%s.jpg" % ad, 0.92)
	print("KAPAK at_%s hiz=%.1f %s goz=%.2f fps=%d" % [ad, at.hiz() if at else 0.0, at.yuruyus() if at else "", pl.eye_height, Engine.get_frames_per_second()])


func goz(ad: String, egim := 0.0, yan := 0.0, yazi := false) -> void:
	pl.camera.current = true
	if at.binili():
		pl.rotation.y = at.yon() + PI + yan
		at._tas_yazilan = at._tas1
	pl.camera.rotation.x = egim
	if hud:
		hud.visible = yazi
	await sn(0.3)
	await kaydet(ad)


func dis(ad: String, c: Vector3, b: Vector3, fov := 50.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	if hud:
		hud.visible = false
	await sn(0.35)
	await kaydet(ad)
	pl.camera.current = true


func tus(e: String, b: bool) -> void:
	if b:
		Input.action_press(e)
	else:
		Input.action_release(e)


func birak() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump"]:
		Input.action_release(a)


## Düz, boş bir koşu şeridi: [başlangıç, yön]
func yer_bul(o: Vector3) -> Array:
	for r: float in [14.0, 20.0, 28.0, 38.0, 50.0, 65.0, 80.0, 100.0]:
		for k in 16:
			var a := TAU * k / 16.0
			var p := o + Vector3(sin(a), 0, cos(a)) * r
			for m in 8:
				var y := TAU * m / 8.0
				var f := Vector3(sin(y), 0, cos(y))
				var tamam := true
				var y0 := NAN
				for s in 12:
					for yn: float in [-1.6, 0.0, 1.6]:
						var q := p + f * (s * 3.0 - 3.0) + Vector3(f.z, 0, -f.x) * yn
						var h := Unclip.floor_hit(ch if ch is Node3D else pl, Vector3(q.x, o.y, q.z), 8.0, 9.0)
						if h.is_empty() or (h[1] as Vector3).y < 0.94 or (not is_nan(y0) and absf(float(h[0]) - y0) > 1.6) or at_su(Vector3(q.x, h[0], q.z)) \
								or Unclip.in_solid(pl, Vector3(q.x, h[0], q.z), 0.3):
							tamam = false
							break
						if is_nan(y0):
							y0 = h[0]
					if not tamam:
						break
				if tamam:
					return [Vector3(p.x, y0, p.z), y]
	return []


func at_su(p: Vector3) -> bool:
	return at != null and at._su(p)


func _process(_d: float) -> void:
	if pl != null and pl.frozen:
		pl.frozen = false            # bölümün açılışı deneme sürerken Tolga'yı kilitlemesin


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pl = ch.get("player")
	hud = ch.get("hud")
	if hud == null:
		hud = get_tree().get_first_node_in_group("hud")
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	kam.cull_mask = pl.camera.cull_mask
	kam.attributes = pl.camera.attributes
	get_tree().create_timer(480.0).timeout.connect(func() -> void: get_tree().quit())
	pl.frozen = false
	var t0 := Time.get_ticks_msec()
	var ata: Node3D = ch if ch is Node3D else get_tree().root.find_children("*", "SiegeField", true, false)[0]
	at = Binek.kur(ata, pl, pl.global_position + Vector3(3, 0, 0), 0.0, {"don": Color("7a4a2c"), "ortu": Color("6a2a26")})
	print("KARE kurulum %d ms, yuzey %s, dunya suyu %s" % [Time.get_ticks_msec() - t0, Audio.step_surface, at._su(pl.global_position)])
	var y := yer_bul(pl.global_position)
	print("KARE yer ", y)
	if y.is_empty():
		get_tree().quit()
		return
	var p: Vector3 = y[0]
	var a: float = y[1]
	var f := Vector3(sin(a), 0, cos(a))
	var s := Vector3(-f.z, 0, f.x)      # atın sağı
	at._yerles(p, a)
	at._otla_kur()
	pl.global_position = p - s * 2.1 + f * 0.3 + Vector3(0, 0.05, 0)
	pl.face(p + Vector3(0, 1.3, 0))
	await sn(1.5)
	await goz("01_istem", pl.camera.rotation.x, 0.0, true)
	await dis("02_yandan", p - s * 3.6 + f * 1.2 + Vector3(0, 1.6, 0), p + Vector3(0, 1.1, 0.0) + f * 0.2, 50.0)
	at.bin()
	await sn(0.75)
	await kaydet("03_binerken")
	while not at.binili():
		await get_tree().process_frame
	await sn(0.6)
	await goz("04_ileri", 0.0, 0.0, true)
	await goz("05_biraz_asagi", -0.3)
	await goz("06_eller", -0.62)
	await goz("07_asagi", -1.2)
	await goz("08_yana", -0.6, 1.2)
	await goz("09_arkaya", -0.5, 2.6)
	for t: String in ["lighter", "thermos", "remote", "selfie"]:
		at._gov.tutus = t
		at._gov._model = ""
		at._gov.tazele()
		at._gov.binili(true)
		await goz("10_tutus_" + t, -0.62)
	at._gov.tutus = "sap"
	at._gov._model = ""
	at._gov.tazele()
	at._gov.binili(true)
	var r: float = p.y
	await dis("11_binili_yandan", p - s * 3.4 + f * 1.8 + Vector3(0, 1.7, 0), p + Vector3(0, 1.35, 0) + f * 0.2, 50.0)
	await dis("12_binili_onden", p + f * 4.0 - s * 1.2 + Vector3(0, 1.6, 0), p + Vector3(0, 1.4, 0), 45.0)
	pl.camera.current = true
	tus("move_forward", true)
	await sn(1.0)
	await goz("13_adim", -0.12)
	await sn(1.6)
	await goz("14_tiris", -0.12)
	tus("sprint", true)
	await sn(1.4)
	await goz("15_dortnal", -0.1)
	birak()
	tus("move_back", true)
	await sn(0.35)
	await goz("16_fren", -0.35)
	birak()
	while at.hiz() > 0.05:
		await get_tree().process_frame
	at.birak()
	at._yerles(p, a)
	pl.global_position = p - s * 1.4
	await sn(0.2)
	at.bin(true)
	await sn(0.4)
	tus("move_forward", true)
	await sn(2.6)
	tus("jump", true)
	await sn(0.42)
	tus("jump", false)
	await kaydet("17_atlama")
	await sn(0.6)
	tus("move_left", true)
	await sn(0.8)
	await goz("18_donus", -0.2)
	birak()
	while at.hiz() > 0.05:
		await get_tree().process_frame
	# insanlar: önünde duranlar kenara çekilir
	at.birak()
	at._yerles(p, a)
	pl.global_position = p - s * 1.4
	for i in 5:
		var k := Person.new({"coat": [Color("7a4a2a"), Color("3c5a34"), Color("8a6a4a"), Color("4a4a6a"), Color("6a3a2a")][i], "robe": Color("6a4a3a"), "hat": "turban"})
		ata.add_child(k)
		k.global_position = p + f * (8.0 + i * 1.3) + s * ([0.1, -0.9, 0.7, -0.3, 1.2][i])
		k.rotation.y = a + PI + 0.4 * (i - 2)
	await sn(1.0)
	at.bin(true)
	await sn(0.4)
	await goz("19_insanlar", -0.08)
	tus("move_forward", true)
	await sn(2.4)
	await goz("20_insanlar_cekildi", -0.08)
	birak()
	await sn(1.5)
	# bağlama yeri
	var b: Node3D = Binek.baglama_yeri(ata, p + f * 1.9, a)
	at.birak()
	at._yerles(p - f * 0.05, a)
	pl.global_position = p - s * 2.4 + Vector3(0, 0.05, 0)
	at.bagla(b)
	await sn(2.0)
	await dis("21_bagli", p - s * 3.4 + f * 2.4 + Vector3(0, 1.7, 0), p + f * 0.9 + Vector3(0, 0.95, 0), 50.0)
	await dis("22_bagli_yakin", p - s * 1.6 + f * 2.7 + Vector3(0, 1.55, 0), p + f * 1.6 + Vector3(0, 1.1, 0), 45.0)
	print("KARE bitti yer=%s bagli=%s taban=%.2f" % [at.yer(), at.bagli() != null, r])
	get_tree().quit()

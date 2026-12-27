extends Node
## Büro kapısı ve kişi değişimi kareleri, oyuncunun gözünden: kapak.sh içinden --kod ile köke eklenir, kareleri kendi çeker, çıkar.
## bash arac/kapak.sh 43o --kod='var n = load("res://tests/_cevre/acik_kapi_cekim.gd").new()|n.ch = ch|n.pl = pl|n.mod = "kapi"|n.yer = Vector3(0.6,0,-14)|n.yon = 0.0|n.ad = "ordu"|ch.get_tree().root.add_child(n)' --kodbekle=600
## mod: "kapi" (duran kapı, açılış, içerisi) · "yol" (kapıdan geçip hedef bölüme) · "kisi" (aynı yerde kişi değişimi) · "kisi_yol" (hedef bölümle) · "kisi+yol" (art arda)
const KAPI := preload("res://scripts/acikdunya/buro_kapisi.gd")
const KISI := preload("res://scripts/acikdunya/kahraman_degis.gd")
const YER := "C:/oyun/kare/ajan/acikdunya/"
var ch: Node
var pl: Player
var mod := "kapi"
var ad := "x"
var yer := Vector3.ZERO          # kapının (ya da kişinin) yeri; y yaklaşık zemin
var yon := 0.0                   # kapının içeri bakan yönü (derece, 0 = −Z)
var hedef := "20o"
var ek := {}
var serit := false               # kadranın yıl şeridini dosyaya döker (hangi hücre çizilmiş)
var kareli := true               # false: kare çekilmez, yalnız süre ölçülür (kare çekmek kişi değişimini yavaş gösterir)
var elbise := ""                 # kişi değişiminde yeni kişinin el kılığı
var _n := 0
var _n_c := 0
var _n_i := 0


func kare(k: String) -> void:
	if not kareli:
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "%s_%s.jpg" % [ad, k], 0.9)
	_n += 1


func bekle(t: float) -> void:
	await get_tree().create_timer(t).timeout


func zemin(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 6.0, 1)
	q.exclude = [pl.get_rid()]
	var r := pl.get_world_3d().direct_space_state.intersect_ray(q)
	return p if r.is_empty() else r["position"]


func koy(p: Vector3, bak: Vector3) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = zemin(p) + Vector3(0, 0.05, 0)
	pl.face(bak)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(YER)
	get_tree().create_timer(560.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	var hud: Hud = ch.get("hud")
	var t0 := Time.get_ticks_msec()
	while hud._fade.color.a > 0.02 and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	print("KAPICEK basla ad=%s mod=%s" % [ad, mod])
	yer = zemin(yer)
	if serit:
		await serit_dok()
	if ad == "ordu" and mod == "kapi+yol":
		mod = "kapi+kisi+yol"        # fesin kenarı iniş sırasında görünmüyor mu
	for m in mod.split("+"):         # "kisi+yol": ikisi tek açılışta
		mod = m.trim_suffix("_olc")
		kareli = mod == m
		if mod == "kapi" or mod == "yol":
			await kapi(hud)
		else:
			await kisi(hud)
	print("KAPICEK bitti kare=%d" % _n)
	get_tree().quit()


func serit_dok() -> void:
	var kb: Node = load("res://scripts/acikdunya/buro_kabin.gd").new()
	get_tree().root.add_child(kb)
	await bekle(0.4)
	kb.yazilar("9 NİSAN 1453", "7 MAYIS 1453")
	for t: float in [0.3, 3.0]:
		await bekle(t)
		var im: Image = kb._serit.get_texture().get_image()
		im.save_png(YER + "%s_serit_%d.png" % [ad, int(t)])
		var dolu := []
		for i in int(kb._adet):
			var n := 0
			for x in range(0, 420, 4):
				for y in range(8, 64, 6):
					if im.get_pixel(420 * (i / 6) + x, 72 * (i % 6) + y).r > 0.4:
						n += 1
			dolu.append(n)
		print("KAPICEK serit t=%.1f boy=%s hucre=%s" % [t, im.get_size(), dolu])
	kb.queue_free()


func kapi(hud: Hud) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yon))
	var on := b.z                  # kapının önü (oyuncunun geldiği yan)
	var yan := b.x
	var k := KAPI.kur(ch, Transform3D(b, yer), hedef if mod == "yol" else "", ek.merged({"yakin": 12.0}))
	k.girdi.connect(func(_y: Node) -> void: print("KAPICEK girdi t=%d" % Time.get_ticks_msec()))
	hud.visible = false
	var orta := yer + Vector3(0, 1.3, 0)
	k.acik = false
	pl.frozen = false
	koy(yer + on * 7.5 + yan * 0.8, orta)
	await bekle(1.6)
	print("KAPICEK kapi y=%.2f (istenen %.2f)" % [k.global_position.y, yer.y])
	orta.y = k.global_position.y + 1.3
	if mod == "kapi":
		await kare("1_uzak")
		koy(yer + on * 3.0 + yan * 2.4, orta)
		await bekle(0.5)
		await kare("2_yan")
		koy(yer + on * 1.7, orta + Vector3(0, -0.2, 0))
		await bekle(0.5)
		await kare("3_kapali")
		koy(yer + on * 1.6 + yan * 0.5, k.global_position + on * 0.3)
		await bekle(0.5)
		await kare("4_esik")
		koy(yer - on * 3.2 + yan * 1.6, orta)
		await bekle(0.5)
		await kare("5_arka")
		koy(yer + on * 4.2 - yan * 0.6, orta)
		await bekle(0.3)
		k.acik = true
		await bekle(0.55)
		await kare("6_aciliyor")
		await bekle(1.0)
		await kare("7_acik")
		koy(yer + on * 2.3 + yan * 1.5, orta)
		await bekle(0.5)
		await kare("8_acik_yan")
		koy(yer + on * 1.5, orta + Vector3(0, 0.1, 0))
		await bekle(0.5)
		await kare("9_acik_yakin")
		koy(yer - on * 3.0 - yan * 1.2, orta)
		await bekle(1.2)
		await kare("10_arkadan_acik")
	hud.visible = true
	if mod != "yol":
		k.queue_free()               # "kapi+yol": aynı yere ikinci kapı kurulur
		await bekle(0.2)
		return
	# Oyuncu yürüyerek girer; tuş gerçek oynanıştaki gibi basılı
	k.acik = true
	koy(yer + on * 5.2, k.global_position + Vector3(0, 1.5, 0))
	pl.frozen = false
	await bekle(0.4)
	Input.action_press("move_forward")
	var t0 := Time.get_ticks_msec()
	var y: Node = null
	while y == null and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
		pl.frozen = false
		y = KAPI.YOLCULUK.suren()
	Input.action_release("move_forward")
	print("KAPICEK yuruyus ms=%d yol=%s" % [Time.get_ticks_msec() - t0, y])
	if y == null:
		await kare("girmedi")
		return
	for i in 11:
		await kare("y%02d" % i)
		await bekle(0.2)
	t0 = Time.get_ticks_msec()
	var yk := 0
	while is_instance_valid(y) and y.evre <= y.Evre.YOLDA and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		if y.evre == y.Evre.YOLDA and yk < 6 and y._t > yk * 0.7:
			await kare("yolda%d" % yk)
			yk += 1
	for i in 12:
		await kare("v%02d" % i)
		await bekle(0.3)
	print("KAPICEK sahne=%s yolculuk_suruyor=%s" % [get_tree().current_scene.scene_file_path, is_instance_valid(y)])
	await bekle(4.0)
	await kare("son")


func kisi(hud: Hud) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yon))
	hud.visible = true
	pl.frozen = false
	koy(yer, yer - b.z * 6.0 + Vector3(0, 1.5, 0))
	await bekle(1.0)
	await kare("k0")
	var ke := ek.duplicate()
	if mod == "kisi":
		ke["degistir"] = func() -> void:
			koy(yer + (ek.get("oteki", b.x * 9.0) as Vector3), yer + Vector3(0, 1.2, 0))
			if elbise != "":
				pl.hand_style = elbise
	var t0 := Time.get_ticks_msec()
	var g: Node = KISI.gec(hedef if mod == "kisi_yol" else "", ke)
	print("KAPICEK kisi=%s" % g)
	if g == null:
		return
	while is_instance_valid(g) and g._g == null:      # aşağıda kalacak kişi giydirilirken birkaç kare beklenir
		await get_tree().process_frame
	print("KAPICEK cikis ms=%d" % (Time.get_ticks_msec() - t0))
	if ke.has("degistir"):
		g._g.acildi.connect(func() -> void: print("KAPICEK acildi ms=%d" % (Time.get_ticks_msec() - t0)))
	else:
		g._g.acildi.connect(func() -> void: print("KAPICEK acildi ms=%d kapali=%d" % [Time.get_ticks_msec() - t0, g._g.bekledi_ms]))
	g.ortuldu.connect(func() -> void: print("KAPICEK ortuldu ms=%d" % (Time.get_ticks_msec() - t0)))
	g.indi.connect(func() -> void: print("KAPICEK indi ms=%d" % (Time.get_ticks_msec() - t0)))
	g.bitti.connect(func() -> void: print("KAPICEK bitti ms=%d" % (Time.get_ticks_msec() - t0)))
	while kareli and is_instance_valid(g) and g.evre <= g.Evre.CIKAR:      # animasyon anına göre: kare yazmak zamanı kaydırmasın
		await get_tree().process_frame
		if is_instance_valid(g) and g._t >= _n_c * 0.27:
			await kare("c%d" % _n_c)
			_n_c += 1
	while is_instance_valid(g) and g.evre < g.Evre.INER and Time.get_ticks_msec() - t0 < 150000:
		await get_tree().process_frame
	while kareli and is_instance_valid(g) and g.evre == g.Evre.INER:
		await get_tree().process_frame
		if is_instance_valid(g) and g._t >= _n_i * 0.26:
			await kare("i%02d" % _n_i)
			_n_i += 1
	while is_instance_valid(g):
		await get_tree().process_frame
	await bekle(1.0)
	await kare("kson")

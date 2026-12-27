extends Node
## Örtülü geçişin gerçek bölümlerle turu: dünyadaki kapı (30 m'de ön yükleme, 3B kanat), uyuyan bölüme dönüş (sis), tekne ve eğilme.
## Kareleri kendi çeker, ölçümleri yazar, bitince çıkar.
## SURE=700 ET=gecistur YUKLEME_IZ=500 bash arac/kapak.sh 35o --bekle=2 --kod='var n = load("res://tests/_cevre/acik_gecis_tur.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)' --kodbekle=660
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const KAPI := preload("res://scripts/acikdunya/gecis_kapisi.gd")
const CIZIM := preload("res://scripts/acikdunya/ortu_cizim.gd")
const YER := "C:/oyun/kare/ajan/gecis/"
const OTAG := "res://scenes/chapter12.tscn"
const KANAT_YON := 90.0            # modelin eni z boyunca: kapı boşluğa enine dursun
var ch: Node
var _t0 := 0
var _kor := DisplayServer.get_name() == "headless"      # görüntüsüz: yalnız kapı, uyuma ve dönüş denenir


func bak(ad: String, k: bool, ek: Variant = "") -> void:
	print("GECISTUR %s %s %s  t=%.0f" % ["TAMAM" if k else "KALDI", ad, ek, (Time.get_ticks_msec() - _t0) / 1000.0])


func kare(ad: String) -> void:
	if _kor:
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "t_%s.jpg" % ad, 0.9)


func bek(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


## Geçişi baştan sona çeker: kapanırken iki kare, örtü kapalı (kuruluma dek çizilen son kare), açılırken üç kare, sonrası
func izle(g: Node, ad: String) -> void:
	if g == null:
		bak(ad + " basladi", false)
		return
	var n := 0
	while is_instance_valid(g) and g.evre < 2:
		if (n == 0 and g._p > 0.35) or (n == 1 and g._p > 0.7):
			await kare("%s_1kapan%d" % [ad, n])
			n += 1
		else:
			await get_tree().process_frame
	await g.sahne_hazir
	var kap: int = g.bekledi_ms
	await kare(ad + "_2kapali")
	await g.acildi
	for i in 3:
		while is_instance_valid(g) and g.evre == g.Evre.ACILIR and g._p < [0.25, 0.5, 0.75][i]:
			await get_tree().process_frame
		await kare("%s_3acil%d" % [ad, i])
	if is_instance_valid(g):
		await g.bitti
	await bek(0.6)
	await kare(ad + "_4son")
	bak(ad, GECIS.suren() == null and GameState._loader == null, "kapali %.1f sn" % (kap / 1000.0))


func yurur_mu(ad: String) -> void:
	var pl: Player = get_tree().current_scene.get("player")
	var p := pl.global_position
	Input.action_press("move_forward")
	await bek(1.2)
	Input.action_release("move_forward")
	bak(ad, not pl.frozen and pl.global_position.distance_to(p) > 0.8, "%.2f m donuk=%s" % [pl.global_position.distance_to(p), pl.frozen])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec()
	get_tree().create_timer(650.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	var pl: Player = ch.get("player")
	var hud: Hud = ch.get("hud")
	while hud._fade.color.a > 0.02 and Time.get_ticks_msec() - _t0 < 60000:
		await get_tree().process_frame
	if not _kor:
		await _yuk_olc()
	# 1: dünyadaki kapı. Oyuncu 26 m öteden gelir; o yol 9 sn sürer (bu sırada ön yükleme), son 2,5 m'yi yürür
	var d := _bos_yer(pl)
	var mil := Node3D.new()
	ch.add_child(mil)
	mil.global_position = d + Vector3(-0.55, 0, 0)
	GModel.koy(mil, "istanbul2026_apartman_kapisi", Vector3(0.55, 0, 0), KANAT_YON, {"uyum": "boy", "boy": 2.3})
	var k: Node3D = KAPI.kur(ch, Transform3D(Basis.IDENTITY, d), OTAG, {"tur": "kapi", "sakla": true, "jump": false, "kanat": mil,
		"kanat_aci": Vector3(0, 85, 0), "nobetci": null})
	var g_: Array = [null]
	k.gecti.connect(func(x: Node) -> void: g_[0] = x)
	pl.frozen = false
	pl.global_position = Vector3(1.2, ThraceRoad.ground_y(1.2, -14.0) + 0.1, -14.0)
	pl.rotation.y = 0.0
	pl.camera.rotation.x = 0.0
	var ty := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ty < 9000:
		await get_tree().process_frame
	bak("on yukleme", _kor or GECIS.hazir_mi(OTAG), "ms=%d oran=%.2f dosya=%d" % [GECIS._yuk.ms, GECIS._yuk.oran(), GECIS._yuk._tut.size()])
	await kare("kapi_0once")
	var model0 := GModel.istenen.keys()
	pl.frozen = false
	pl.global_position = d + Vector3(0, 0.1, 2.5)
	pl.rotation.y = 0.12
	pl.move_mode = "script"
	pl.script_velocity = Vector3(0, 0, -1.8)
	ty = Time.get_ticks_msec()
	while g_[0] == null and Time.get_ticks_msec() - ty < 9000:
		await get_tree().process_frame
	await izle(g_[0], "kapi")
	bak("35o uyuyor", GECIS._uyuyan("res://scenes/chapter35o.tscn") == ch and get_tree().current_scene.scene_file_path == OTAG)
	print("GECISTUR 12'nin modelleri ", GModel.istenen.keys().filter(func(a: String) -> bool: return not a in model0))
	await bek(1.0)
	# 2: otağdan yola: uyuyan bölüm, sis
	var g: Node = GECIS.cik({"tur": "sis"})
	await izle(g, "donus")
	bak("35o ayni", get_tree().current_scene == ch and GameState.current_chapter == 35, GameState.current_chapter)
	await yurur_mu("donunce yurur")
	await kare("donus_5yurudu")
	if _kor:
		print("GECISTUR bitti %.0f" % ((Time.get_ticks_msec() - _t0) / 1000.0))
		get_tree().quit()
		return
	# 3: iskele örtüsüyle kuyuya; bölüm bölümden sakla'sız girilince dönüş yeri yazılmaz
	GameState.flags.erase("acik_donus")
	g = GECIS.gec("res://scenes/chapter10l.tscn", {"tur": "tekne", "oyala": "yok", "jump": false})
	await izle(g, "tekne")
	bak("10l'den donus yok", GECIS.cik() == null)
	# 4: kuyu ağzından eğilerek
	g = GECIS.gec("res://scenes/chapter5.tscn", {"tur": "egil", "oyala": "yok", "jump": false})
	await izle(g, "egil")
	print("GECISTUR bitti %.0f" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	get_tree().quit()


## Kapının önünde ve arkasında 5 m boş olan ilk yer (konvoyun arabaları, kalas yığını yolda duruyor)
func _bos_yer(pl: Player) -> Vector3:
	for z: float in [-22.0, -26.0, -30.0]:
		for x: float in [1.2, 5.0, 8.0, 11.0, -6.0, -9.0, -12.0]:
			var y := ThraceRoad.ground_y(x, z)
			if not pl.test_move(Transform3D(Basis.IDENTITY, Vector3(x, y + 0.25, z + 3.0)), Vector3(0, 0, -5.0)):
				print("GECISTUR kapi yeri %.1f, %.1f" % [x, z])
				return Vector3(x, y, z)
	return Vector3(1.2, ThraceRoad.ground_y(1.2, -30.0), -30.0)


## Örtünün ekran kartına ve ana iş parçacığına yükü: örtüsüz ve örtülü 24'er kare
func _yuk_olc() -> void:
	var vp := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var satir := ""
	for t: String in ["", "cadir", "kapi", "sis", "tekne", "egil"]:
		var c: CanvasLayer = null
		if t != "":
			c = CIZIM.new()
			get_tree().root.add_child(c)
			c.kur(t, {})
			c.isik_ver(GECIS.ortam_isigi(get_viewport(), t), true)
		var gpu: Array = []
		var us: Array = []
		for i in 24:
			if c:
				var a := Time.get_ticks_usec()
				c.bekleme(2.0 + i * 0.05)
				c.ilerleme(0.5, true, 0.05)
				c.ciz(1.0, 0.05)
				us.append(Time.get_ticks_usec() - a)
			await get_tree().process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		gpu.sort()
		us.sort()
		satir += " %s gpu=%.2f ms%s |" % [t if t != "" else "ortusuz", gpu[12], "" if us.is_empty() else " betik=%d us" % us[12]]
		if c:
			c.temizle()
			c.queue_free()
	RenderingServer.viewport_set_measure_render_time(vp, false)
	print("GECISTUR yuk", satir)

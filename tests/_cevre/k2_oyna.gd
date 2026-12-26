extends Node
## KUSATMA2 ortak: bölümü oyuncu gibi oynatıp kareleri panoya dizer (640x360, 4x3). Alt sınıf _oyna(yol) yazar.
var ch: Node
var pl: Player
var ad := "k2"
var ara := 3.0          # kare aralığı (sn); 0: kendiliğinden çekmez
var soz_sn := 3.0       # bir satır en çok bu kadar dinlenir; 0: geçilmez
var ek := ""              # zincirin sonuna senaryonun kendi eklediği yol ("21:k2_21:grant")
var kes := ""             # bu evre gelince git() yürümeyi bırakır (bölüm oyuncuyu taşıdıysa)
var _kl: Array = []
var _n := 0
var _bit := false
var _t0 := 0.0

## yol: "kurtar" ya da tek açılışta sırayla: "kurtar;36b:k2_36b:sure;22:k2_22:bos" (sonrakiler bölüm:senaryo:yol)
func kos(p_ch: Node, p_pl: Player, hepsi := "") -> void:
	var yol := hepsi.get_slice(";", 0)
	var kalan := hepsi.trim_prefix(yol).trim_prefix(";")
	ch = p_ch
	pl = p_pl
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_t0 = Time.get_ticks_msec() / 1000.0
	_ceker()
	_gecer()
	await call("_oyna", yol)
	_bit = true
	_pano()
	print("KAPAK %s BITTI" % ad)
	if kalan == "":
		kalan = ek
	if kalan == "":
		get_tree().quit()
		return
	for a in ["move_forward", "move_back", "tespit"]:
		Input.action_release(a)
	var p := kalan.get_slice(";", 0).split(":")
	var son := kalan.trim_prefix(kalan.get_slice(";", 0)).trim_prefix(";")
	ch.queue_free()
	for k in 6:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	var y: Node = (load("res://scenes/chapter%s.tscn" % p[0]) as PackedScene).instantiate()
	get_tree().root.add_child(y)
	var t := 0.0
	while t < 120.0 and not is_instance_valid(y.get("player")):
		await bekle(0.5)
		t += 0.5
	await bekle(3.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("K2 SIRADAKI %s" % ":".join(p))
	load("res://tests/_cevre/%s.gd" % p[1]).new().kos(y, y.get("player"), p[2] + (";" + son if son != "" else ""))
	queue_free()

func sn() -> float:
	return Time.get_ticks_msec() / 1000.0 - _t0

func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout

func evre(l: Array, en := 60.0) -> bool:
	var t := 0.0
	while not (str(ch.get("phase")) in l) and t < en:
		await get_tree().process_frame
		t += get_process_delta_time()
	if t >= en:
		print("K2 ZAMAN evre=%s beklenen=%s" % [ch.get("phase"), l])
	return t < en

func _ceker() -> void:
	while not _bit:
		await bekle(maxf(ara, 0.2))
		if ara > 0.0 and not _bit:
			await al("")

func _gecer() -> void:
	var t := 0.0
	while not _bit:
		await get_tree().process_frame
		if _bit:
			return
		var hud: Hud = ch.get("hud")
		if hud == null or not is_instance_valid(hud) or not hud.line_open or soz_sn <= 0.0:
			t = 0.0
			continue
		t += get_process_delta_time()
		if t > soz_sn:
			t = 0.0
			_gec_tusu(true)
			await get_tree().process_frame
			await get_tree().process_frame
			_gec_tusu(false)

func al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	_kl.append(im)
	_n += 1
	var hud: Hud = ch.get("hud")
	print("K2 kare=%d pano=%d t=%.1f evre=%s donuk=%s yer=%s fps=%d %s" % [_n, (_n - 1) / 12 + 1, sn(), ch.get("phase"), pl.frozen, pl.global_position.snapped(Vector3.ONE * 0.1),
		Engine.get_frames_per_second(), ne])
	if _kl.size() >= 12:
		_pano()

func _pano() -> void:
	if _kl.is_empty():
		return
	var no := ceili(_n / 12.0)
	var yap := Image.create(640 * 4, 360 * ceili(_kl.size() / 4.0), false, Image.FORMAT_RGB8)
	for i in _kl.size():
		yap.blit_rect(_kl[i], Rect2i(0, 0, 640, 360), Vector2i((i % 4) * 640, (i / 4) * 360))
	yap.save_jpg("C:/oyun/kare/kapak/%s_%d.jpg" % [ad, no], 0.86)
	print("KAPAK %s_%d n=%d" % [ad, no, _kl.size()])
	_kl.clear()

## Büyük tek kare (1920x1080)
func buyuk(ne: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/%s_%s.jpg" % [ad, ne], 0.88)
	print("KAPAK %s_%s t=%.1f" % [ad, ne, sn()])

## Gerçek ileri tuşuyla yürür; bakis verilirse geri geri değil, yürürken oraya bakmaz (yön = hedef)
func git(h: Vector3, dur := 0.6, en := 20.0) -> bool:
	var t := 0.0
	var son := pl.global_position
	var takil := 0.0
	while t < en and (kes == "" or str(ch.get("phase")) != kes):
		var y := h - pl.global_position
		y.y = 0.0
		if y.length() <= dur:
			break
		if not pl.frozen:
			pl.face(Vector3(h.x, pl.global_position.y + 1.5, h.z))
			Input.action_press("move_forward")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		takil = takil + get_physics_process_delta_time() if pl.global_position.distance_to(son) < 0.005 else 0.0
		son = pl.global_position
		if takil > 4.0:
			print("K2 TAKILDI yer=%s hedef=%s donuk=%s" % [pl.global_position, h, pl.frozen])
			break
	Input.action_release("move_forward")
	return t < en

func bak(p: Vector3) -> void:
	pl.face(p)
	await get_tree().create_timer(0.15).timeout

func e() -> void:
	print("K2 E odak=%s istem=%s" % [pl.focus_id, (ch.get("hud") as Hud).prompt_text()])
	for b: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = b
		Input.parse_input_event(ev)
		await get_tree().physics_frame
		await get_tree().physics_frame

func sec(i: int, en := 30.0) -> void:
	var t := 0.0
	var hud: Hud = ch.get("hud")
	while not hud._choice_box.visible and t < en:
		await get_tree().process_frame
		t += get_process_delta_time()
	await bekle(1.2)
	print("K2 SECIM %d" % i)
	hud._choice_made.emit(i)
	t = 0.0
	while hud._choice_box.visible and t < 3.0:      # kutu kapanmadan sıradaki seçim aynı kutuya basmasın
		await get_tree().process_frame
		t += get_process_delta_time()

## Vizörde gerçek E tuşu: deklanşör ayrı eylemle okunur (TusSahibi.deklansor). action_press kare çizildikten sonra
## çağrılınca o karenin basışı sayılıyor, vizör "yeni basıldı" görmüyordu: fotoğraf çekilmiyor, süre doluyordu
func foto() -> void:
	for b: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		ev.keycode = KEY_E
		ev.pressed = b
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)

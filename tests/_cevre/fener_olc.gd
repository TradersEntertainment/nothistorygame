extends Node
## TELEFONLA SAĞ TIK DONMASI: bölüm oyuncununki gibi perdeyle açılır, birkaç saniye sonra telefonun flaşı ve feneri yanar; sonraki 1,2 sn'nin en uzun
## karesi yazılır (ışık ilk yandığında malzemeler derlenirse burada görünür). --chapter=30o, --sirasn=<bekleme sn>. ISITISIK0=1: çözüm kapalı
var _t := 0
var _en := 0.0
var _say := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000000
	RenderingServer.frame_pre_draw.connect(func() -> void: _c0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _c1 = Time.get_ticks_usec())
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		var bos := Node.new()
		kok.add_child(bos)
		get_tree().current_scene = bos
		_kos()).call_deferred()

var _c0 := 0
var _c1 := 0
var _ac := 0
var _bas := Time.get_ticks_msec()
var _pv := false
var _film := OS.get_environment("ACILIS_FILM")      # klasör: açılıştan başlayarak saniyede bir küçük kare
var _fn := 0

func _process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	var pv: bool = GameState._loader != null
	if pv != _pv:
		_pv = pv
		print("FENER perde %s  %.1f sn" % ["ACILDI" if pv else "KALKTI", (Time.get_ticks_msec() - _bas) / 1000.0])
	if _film != "" and _ac > 0 and Time.get_ticks_msec() - _ac > _fn * 1000 and _fn < 40:
		var g := get_viewport().get_texture().get_image()
		g.resize(640, 360)
		g.save_jpg(_film.path_join("a_%02d.jpg" % _fn), 0.85)
		_fn += 1
	if _ac > 0 and _t > 0 and t - _t > 120000:      # uzun karenin nerede geçtiği: önceki işaretten çizime dek betik, çizim, çizimden sonra motor + fizik
		print("FENER uzun kare %5.1f sn  toplam %5.0f ms = betik %5.0f + cizim %5.0f + sonra %5.0f  (golgelendirici +%d) is=%s" % [(t / 1000 - _ac) / 1000.0,
			(t - _t) / 1000.0, (_c0 - _t) / 1000.0, (_c1 - _c0) / 1000.0, (t - _c1) / 1000.0, _gs(), _su_an])
	if _say and _t > 0:
		_en = maxf(_en, (t - _t) / 1000.0)
	_t = t

var _su_an := "-"
var _gsay := -1
var _gyol := ""

## Diskteki derlenmiş gölgelendirici sayısının artışı
func _gs() -> int:
	if _gyol == "":
		var k := "user://shader_cache/SceneShaderGLES3"
		for d in DirAccess.get_directories_at(k):
			_gyol = k.path_join(d)
	var n := DirAccess.get_files_at(_gyol).size()
	var f := n - _gsay if _gsay >= 0 else 0
	_gsay = n
	return f

func _olc(ad: String, is_: Callable, sn := 1.2) -> void:
	await get_tree().process_frame
	_en = 0.0
	_t = Time.get_ticks_usec()
	_say = true
	_su_an = ad
	is_.call()
	await get_tree().create_timer(sn, true, false, true).timeout
	_say = false
	print("FENER %-22s en uzun kare %7.1f ms" % [ad, _en])

func _kos() -> void:
	var ch := maxi(GameState.start_chapter, 1)
	var yol := GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
	GameState.ensure_defaults_for(12)
	if yol.ends_with("o.tscn"):
		GameState.flags["siege_side"] = "O"
	var t0 := Time.get_ticks_msec()
	GameState.change_scene(yol, false)
	await get_tree().create_timer(1.0, true, false, true).timeout
	while GameState._loader != null:
		await get_tree().process_frame
	print("FENER bolum acildi %d ms" % (Time.get_ticks_msec() - t0))
	_gs()
	_ac = Time.get_ticks_msec()
	var sn := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sirasn="):
			sn = float(a.get_slice("=", 1))
	await get_tree().create_timer(sn, true, false, true).timeout
	var p := get_tree().get_first_node_in_group("player") as Player
	await _olc("isiksiz", func() -> void: pass)
	await _olc("flas+fener ilk", p._phone_light)
	await _olc("fener surerken", func() -> void: pass)
	await _olc("flas+fener ikinci", p._phone_light)
	for k in 3:
		await _olc("donup bakinca %d" % k, func() -> void: p.rotation.y += PI / 2.0)
		await _olc("orada flas+fener %d" % k, p._phone_light)
	# Oyuncunun gerçek yolu: telefon eldeyken sağ tık; fenersiz ve fenerli birer kare
	var kl := OS.get_environment("FENER_KARE")
	if kl != "":
		await get_tree().create_timer(8.5, true, false, true).timeout      # öncekinin feneri sönsün
		for k in 2:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(kl.path_join("fener_%d.jpg" % k), 0.9)
			var i := GameState.bag.find("phone")
			if i >= 0:
				p.select_item(i + 1)
			await get_tree().create_timer(0.8, true, false, true).timeout
			await _olc("eldeki telefonla", p._use_held)
	print("FENER bitti")
	get_tree().quit()

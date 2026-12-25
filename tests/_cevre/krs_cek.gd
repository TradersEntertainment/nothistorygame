extends Node
## Yol karşılaşmaları (karsilasma.gd) gerçek sahnelerde, oyuncunun gözünden. Üç yer tek koşuda: şehir (gündüz), ordugâh (gündüz, gece).
## Koşu: ET=krs SURE=700 bash C:/oyun/arac/kapak.sh 10l --adet=0 --bekle=1 --kodbekle=690 \
##   --kod="pl.get_tree().root.add_child(load('res://tests/_cevre/krs_cek.gd').new())"
## Satırlar "KRS …"; kareler C:/oyun/kare/karsilasma/y_<yer>_<olay>_<n>.jpg
const DIZ := "C:/oyun/kare/karsilasma/"
const SEHIR := "extends \"res://scripts/chapter6.gd\"\nfunc _run() -> void:\n\tawait get_tree().create_timer(2.0, false).timeout\n\tplayer.global_position = ByzCity.START + Vector3(0, 0.05, 0)\n\tplayer.face(ByzCity.START + Vector3(0, 1.5, -20))\n\tplayer.show_remote(true)\n\thud.set_fade(0.0)\n\tphase = \"krs\"\n"
const ORDU := "extends \"res://scripts/chapter43o.gd\"\nfunc _run() -> void:\n\tawait get_tree().create_timer(2.0, false).timeout\n\tplayer.global_position = _gy(PLAYER_AT) + Vector3(0, 0.05, 0)\n\tplayer.face(_gy(CampDay.KITCHEN_SPAWN) + Vector3(0, 1.5, 0))\n\tplayer.show_remote(true)\n\thud.set_fade(0.0)\n\tphase = \"krs\"\n"
var ch: Node
var pl: Player
var hud: Hud
var k: Node3D
var on := ""
var t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(DIZ)
	_kos.call_deferred()


func _yaz(s: String) -> void:
	print("KRS %6.1f  %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s])


func _bek(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _sahne(bolum: String, betik: String) -> void:
	if is_instance_valid(ch):
		get_tree().current_scene = null
		ch.queue_free()
		await _bek(0.5)
	var g := GDScript.new()
	g.source_code = betik
	g.reload()
	ch = (load("res://scenes/%s.tscn" % bolum) as PackedScene).instantiate()
	ch.set_script(g)
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	var son := Time.get_ticks_msec() + 200000
	while ch.phase != "krs" and Time.get_ticks_msec() < son:
		await get_tree().process_frame
	await _bek(3.0)
	pl = ch.player
	hud = ch.hud
	pl.frozen = false
	_yaz("%s kuruldu faz=%s" % [bolum, ch.phase])


func _kur() -> void:
	k = load("res://scripts/acikdunya/karsilasma.gd").kur(ch, {"gizli": false, "tolga": true})
	k.test_on = true
	k.acik = false
	k._oyuncu()
	k.bitti.connect(func(a: String, r: String) -> void: _yaz("  sonuç %s %s" % [a, r]))
	k.odul.connect(func(a: String, t: String, n: int) -> void: _yaz("  karşılık %s %s %d kese=%d leblebi=%d sayfa=%s" % [a, t, n, int(GameState.flags.get("kese", 0)), GameState.charge("chickpeas"), GameState.lore.keys()]))
	_yaz("bağlam (ayarsız) %s · CityLife=%s" % [k._baglam(), k._yasam])


func _kos() -> void:
	GameState.settings["playtest"] = false
	GameState.chapter_outcomes[4] = "4b.1"
	GameState.bag = ["phone", "chickpeas", "cube"] as Array[String]
	for e: Node in get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter")):
		e.queue_free()
	await _bek(0.3)
	on = "sehir"
	await _sahne("chapter6", SEHIR)
	_kur()
	_aday_say()
	for ad: String in ["araba", "satici", "balikci", "devriye", "kedi", "hamal", "tellal"]:
		await _olay(ad)
	await _kendi()
	on = "ordu"
	await _sahne("chapter43o", ORDU)
	_kur()
	_aday_say()
	for ad: String in ["hattat", "ulak", "satici", "araba"]:
		await _olay(ad)
	ch.day.make_night()
	await _bek(2.0)
	on = "gece"
	k._bag_t = -9999
	_yaz("gece bağlam %s" % k._baglam())
	for ad: String in ["devriye", "dervis"]:
		await _olay(ad)
	_yaz("BİTTİ")
	get_tree().quit()


## Kendi seçtiği yer: her olay için 60 denemede kaç kez yer bulunuyor
func _aday_say() -> void:
	var r := []
	for ad: String in k.uygunlar():
		var n := 0
		for i in 60:
			n += 0 if k._yer_bul(k.OL.TABLO[ad]).is_empty() else 1
		r.append("%s %d" % [ad, n])
	k._liste.clear()
	_yaz("60 denemede yer: %s" % [r])


## Zorlamadan: oyuncu W ile yürür, sayaç dolunca olay kendiliğinden kurulur
func _kendi() -> void:
	k.ayar.erase("gece")
	k.acik = true
	k._sayac = k._aralik
	Input.action_press("move_forward")
	var son := Time.get_ticks_msec() + 25000
	while k.canli() == "" and Time.get_ticks_msec() < son:
		await get_tree().process_frame
		if pl.horizontal_speed() < 0.4:
			pl.rotation.y += 0.03
	Input.action_release("move_forward")
	var o = k.olay()
	_yaz("kendiliğinden: %s uzaklık=%.0f görünür=%s" % [k.canli(), o.kok.global_position.distance_to(pl.global_position) if o else -1.0, k.gorunur(o.kok.global_position) if o else false])
	k.temizle()
	k.acik = false


func _yer(bas: Vector3, r: float, uz: float) -> Array:
	for h in range(1, 16):
		for i in 14:
			var a := i * TAU / 14.0 + h * 0.37
			var q: Vector3 = k._uygun_yer(bas + Vector3(cos(a), 0, sin(a)) * h * 3.0, r)
			if not q.is_finite():
				continue
			for j in 10:
				var b := j * TAU / 10.0
				var d: Vector3 = k._uygun_yer(q + Vector3(cos(b), 0, sin(b)) * uz, 0.4)
				if d.is_finite() and k._isin(q + Vector3(0, 1.2, 0), d + Vector3(0, 1.2, 0)).is_empty():
					return [q, d]
	return []


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%sy_%s_%s.jpg" % [DIZ, on, ad], 0.9)


func _sus(o) -> void:
	var son := Time.get_ticks_msec() + 12000
	while (hud.street_busy() or not o.sozler.is_empty()) and Time.get_ticks_msec() < son:
		await _bek(0.2)


## Gerçek tuş: klavyede E ya da kolda X (atanan etkileşim düğmesi)
func _bas(kol: bool) -> void:
	for d in [true, false]:
		var e: InputEvent
		if kol:
			e = InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_X
		else:
			e = InputEventKey.new()
			e.keycode = KEY_E
			e.physical_keycode = KEY_E
		e.pressed = d
		Input.parse_input_event(e)
		await _bek(0.1)


func _olay(ad: String) -> void:
	var t: Dictionary = k.OL.TABLO[ad]
	k.ayar.erase("donem")
	k.ayar.erase("bolum")
	if ad == "tellal":
		k.ayarla({"donem": "conq", "bolum": "31o"})
	pl.frozen = false
	var yakin := 9.0 if t.has("yol") else (3.4 if ad == "araba" else 2.3)
	var y := _yer(pl.global_position, float(t["r"]), yakin)
	for i in 12:      # yürüyenlerin yolu açık bir yer
		if y.is_empty() or not t.has("yol") or k.hat_bul(y[0], 8.0).size() > 3:
			break
		y = _yer(pl.global_position + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), float(t["r"]), yakin)
	if y.is_empty():
		_yaz("%s yer yok" % ad)
		return
	pl.global_position = (y[1] as Vector3) + Vector3(0, 0.05, 0)
	pl.velocity = Vector3.ZERO
	await get_tree().physics_frame
	k.prof_max_us = 0.0
	k.kur_max_us = 0.0
	k.prof_sum_us = 0.0
	k.prof_n = 0
	if not k.cagir(ad, y[0]):
		_yaz("%s kurulamadı" % ad)
		return
	var b := Time.get_ticks_msec()
	while k.olay() and not k.olay().hazir and Time.get_ticks_msec() - b < 30000:
		await get_tree().process_frame
	var o = k.olay()
	if o == null:
		_yaz("%s kalktı" % ad)
		return
	var kur := Time.get_ticks_msec() - b
	var bak: Vector3 = (y[0] as Vector3) + Vector3(0, 0.75 if ad in ["araba", "hamal", "dervis"] else 1.1, 0)
	pl.face(bak)
	await _cek(ad + "_0")      # kişilerin ilk yönü
	await _bek(2.2)
	pl.face(bak)
	await _bek(0.3)
	await _cek(ad + "_1")
	match ad:
		"araba":
			o.v["deneme"] = true
			await _bek(1.4)
			await _cek("araba_2")
		"satici", "balikci", "dervis":
			_yaz("  odak=%s istem=«%s»" % [pl.focus_id, hud.prompt_text()])
			await _sus(o)
			await _bas(ad == "balikci")
			await _bek(1.2)
			await _cek(ad + "_2")
			if ad == "dervis":
				await _sus(o)
				await _bas(false)
				await _bek(1.5)
				await _cek(ad + "_3")
		"hamal":
			_yaz("  odak=%s istem=«%s»" % [pl.focus_id, hud.prompt_text()])
			pl.global_position = pl.global_position.lerp(y[0], 0.45)
			pl.face((y[0] as Vector3) + Vector3(0, 0.3, 0))
			await _bek(0.3)
			await _cek("hamal_2")
		"kedi":
			pl.global_position = (o.v["kedi"] as Node3D).global_position + ((y[1] as Vector3) - (y[0] as Vector3)).normalized() * 1.5 + Vector3(0, 0.05, 0)
			pl.face((o.v["kedi"] as Node3D).global_position + Vector3(0, 0.2, 0))
			await _bek(0.4)
			await _cek("kedi_2")
		"hattat":
			pl.global_position = pl.global_position.lerp(y[0], 0.4)
			pl.face((y[0] as Vector3) + Vector3(0, 0.9, 0))
			await _bek(0.4)
			await _cek("hattat_2")
		"devriye", "tellal", "ulak":
			var son := Time.get_ticks_msec() + 9000
			while is_instance_valid(o.kok) and o.govde[0].global_position.distance_to(pl.global_position) > 4.5 and Time.get_ticks_msec() < son:
				await get_tree().process_frame
			pl.face(o.govde[0].global_position + Vector3(0, 1.1, 0))
			await get_tree().process_frame
			await _cek(ad + "_2")
	_yaz("%s hazır %d ms · kurulum en uzun kare işi %.0f us · sonra ort %.0f en %.0f us · faz=%s bitti=%s söz=%s" % [ad, kur, k.kur_max_us, k.prof_sum_us / maxf(1.0, k.prof_n), k.prof_max_us, o.faz, o.bitti, o.dendi])
	k.temizle()
	await get_tree().process_frame

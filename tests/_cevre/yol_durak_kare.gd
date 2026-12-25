extends "res://tests/_cevre/yol_p1_gercek.gd"
## P4 · dinlenme yerinin kareleri ve süreleri: gerçek 24o biter, (1) ateş başında oturup 43o'ya, (2) çadırda uyuyup 25'e.
##   SURE=700 ET=p4durak bash C:/oyun/arac/kapak_once.sh 5 --yol --bekle=1 --kodbekle=9999 \
##     --kod="pl.get_tree().root.add_child(load('res://tests/_cevre/yol_durak_kare.gd').new())"
## hangi "ates", "cadir" ya da ikisi (P4_IS ortam değişkeni). P4_KARE=0: kare alınmaz, yalnız süre. Kareler C:/oyun/kare/ajan/yol_durak/; günlükte "P4D …"
const YER := "C:/oyun/kare/ajan/yol_durak/"
const G := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const AKIS := preload("res://scripts/acikdunya/gun_akisi.gd")
const EV := ["OYALA", "KAPANIR", "ORTULU", "VARIS", "ACILIR", "BITTI", "ODA", "UYANIS"]
const ARA := {1: 0.28, 2: 5.0, 3: 0.5, 4: 0.33, 6: 0.33, 7: 0.3}

var _is := ""
var _evre := -9
var _t_e := 0
var _t_bas := 0
var _son := 0
var _resim: Array = []
var _kare := true
var _izle := false
var _pl: Player
var _son_ciz := 0
var _en := 0


func p(s: String) -> void:
	print("P4D %7d %s" % [Time.get_ticks_msec() - _t_bas, s])


func _al(ad: String) -> void:
	if not _kare:
		return
	var im := get_viewport().get_texture().get_image()
	if im and not im.is_empty():
		_resim.append([ad, im.save_jpg_to_buffer(0.9)])      # ham kareler belleği doldurmasın


func _bas_dok() -> void:
	for r: Array in _resim:
		FileAccess.open(YER + r[0] + ".jpg", FileAccess.WRITE).store_buffer(r[1])
	print("P4D kare=%d" % _resim.size())
	_resim.clear()


func _ciz() -> void:
	if not _izle:
		return
	var now := Time.get_ticks_msec()
	if _son_ciz > 0:
		_en = maxi(_en, now - _son_ciz)
	_son_ciz = now
	var g: Node = G.suren()
	var e: int = g.evre if g else -1
	if e != _evre:
		p("evre %s (öncekinin en uzun kare arası %d ms)" % [EV[e] if e >= 0 else "yok", _en])
		_en = 0
		_evre = e
		_t_e = now
		_son = 0
	if e < 0:
		var ak: Node = AKIS.ornek
		if ak and ak.gecisde and now - _son > 420:
			_son = now
			_al("%s_0_%05d_saat%04.1f" % [_is, now - _t_bas, ak.saat])
		return
	if now - _son > int(float(ARA.get(e, 0.4)) * 1000.0):
		_son = now
		_al("%s_%d_%05d_%s" % [_is, {1: 1, 6: 2, 2: 3, 3: 4, 7: 5, 4: 6}.get(e, 7), now - _t_bas, EV[e]])


func _sahne(s: Dictionary) -> Node:
	Y = GameState.yol_gd()
	Y.set("zorla", 1)
	(load("res://scripts/acikdunya/yol_tablo.gd") as GDScript).deneme([s])
	GameState.flags["siege_side"] = "O"
	GameState.settings["playtest"] = false
	for e: Node in get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter")):
		e.queue_free()
	await _bek(0.3)
	var ilk := String(s["m"]) == "chapter24o"
	var m: Node = (load("res://scenes/%s.tscn" % s["m"]) as PackedScene).instantiate()
	m.set_script(load("res://tests/_cevre/yol_p1_24o.gd" if ilk else "res://tests/_cevre/yol_p4_43o.gd"))
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	await _bek(4.0)
	if ilk:
		m._morning_sky()
	m.bitir()
	await _bek(2.5)
	return m


func _gec(ad: String, s: Dictionary, bas_yer: Vector3) -> void:
	_is = ad
	var m := await _sahne(s)
	_pl = m.player
	var d: Vector3 = s["durak"]["yer"]
	_pl.global_position = bas_yer
	_pl.velocity = Vector3.ZERO
	var v := d - bas_yer
	_pl.rotation.y = atan2(-v.x, -v.z)
	_pl.camera.rotation.x = -0.05
	_t_bas = Time.get_ticks_msec()
	await _bek(2.5)
	_al("%s_00_yaklasma" % ad)
	p("evre=%s odak=%s istem=%s akis=%s" % [Y.evre(), _pl.focus_id, m.hud.prompt_text(), is_instance_valid(AKIS.ornek)])
	if _pl.focus_id != Y.ODAK:
		await _yuru(_pl, d, 1.4, 12.0, func() -> bool: return _pl.focus_id == Y.ODAK)
		await _bek(0.4)
	_al("%s_01_istem" % ad)
	p("durakta odak=%s istem=%s yer=%s" % [_pl.focus_id, m.hud.prompt_text(), _pl.global_position])
	# Gerçek oyuncu bölümü dakikalarca oynamıştır: ordugâhın kurulumu bitmiş, emanete hazırdır (P4_BEKLE=0: beklemeden)
	if OS.get_environment("P4_BEKLE") != "0":
		var t0_ := Time.get_ticks_msec()
		var hz: bool = await _kadar(func() -> bool:
			return get_tree().get_nodes_in_group("emanet").all(func(n_: Node) -> bool: return not n_.has_method("emanet_olur") or n_.call("emanet_olur")), 150.0)
		p("ordugâh emanete hazır=%s bekleme_ms=%d" % [hz, Time.get_ticks_msec() - t0_])
	_t_bas = Time.get_ticks_msec()
	_evre = -9
	_son_ciz = 0
	_en = 0
	_izle = true
	_pl.interacted.emit(Y.ODAK)
	var ok: bool = await _kadar(func() -> bool:
		var sc := get_tree().current_scene
		return sc != null and sc != m and sc.is_node_ready() and G.suren() == null, 240.0)
	p("bitti ok=%s emanet=%s" % [ok, (load("res://scripts/acikdunya/emanet.gd") as GDScript).get("olcum")])
	_izle = false
	var n := get_tree().current_scene
	_pl = n.player
	p("öbür yan: yer=%s göz=%.2f fizik=%s donuk=%s 3b_kapalı=%s" % [_pl.global_position, _pl.eye_height, _pl.is_physics_processing(), _pl.frozen, get_tree().root.disable_3d])
	_al("%s_7_sonra" % ad)
	await _bek(2.0)
	_al("%s_8_sonra2" % ad)
	_bas_dok()


func _kos() -> void:
	DirAccess.make_dir_recursive_absolute(YER)
	_kare = OS.get_environment("P4_KARE") != "0"
	RenderingServer.frame_post_draw.connect(_ciz)
	get_tree().create_timer(660.0, true, false, true).timeout.connect(get_tree().quit)
	var isler := OS.get_environment("P4_IS")
	var t := {}
	for x: Dictionary in (load("res://scripts/acikdunya/yol_satir_p3.gd") as GDScript).get_script_constant_map()["SATIR"]:
		t[x["id"]] = x.duplicate(true)
	if isler in ["", "ates"]:
		await _gec("ates", t["24o>43o"], Vector3(-7.5, 0.1, -5.5))
	if isler in ["", "cadir"]:
		await _gec("cadir", t["43o>25"], Vector3(-15.5, 0.1, 9.5))
	print("P4D TAMAM")
	get_tree().quit()

extends Node
## Bölüm 2'nin iki yüzme yolu gerçek hızda, oyuncunun gözünden: zincir (kayık gelince dalar), sonra kıyı (halka görünce dalar).
## Her ara sn'de bir kare, 24'lük levhalar: kare/kapak/yo_<yol>_<n>.jpg
##   kapak.sh 2 --bekle=5 --kodbekle=400 --kod='var n = load("res://tests/_cevre/yuzme_oyna.gd").new()|n.ch = ch|n.pl = pl|ch.add_child(n)'
var ch: Node
var pl: Player
var yollar := "zincir,kiyi"
var ara := 1.0
var dal := true
var _bitti := false
var _yol := ""
var _lv: Image
var _n := 0
var _lvn := 0


func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var lv: Node = ch.get("level")
	var hud: Hud = ch.get("hud")
	ch.set("phase", "swim")
	await get_tree().create_timer(0.5, false).timeout
	for y: String in yollar.split(","):
		_yol = y
		_bitti = false
		hud.set_fade(0.0)
		hud.clear_card()
		hud.show_controls(false)
		lv.call("yol_kapat", false)
		ch.set("_boat_on", true)
		pl.sit_view(false)
		pl.gravity_on = false
		pl.velocity = Vector3.ZERO
		pl.move_mode = "walk"
		pl.stow_hands(true)
		pl.global_position = ch.call("_water", lv.call("swim_start"))
		pl.frozen = true
		pl.floating = true
		ch.call("_place_watchers")
		_surdur()
		_cek()
		if y == "zincir":
			await ch.call("_to_chain")
		else:
			await ch.call("_to_shore")
		_bitti = true
		print("KAPAK oyna %s sonuc=%s ok=%s" % [y, ch.get("_outcome"), ch.get("_arrow_hits")])
		await get_tree().create_timer(1.6, false).timeout
	print("YUZMEOYNA bitti")
	get_tree().quit()


## Oyuncunun yaptığı: hedefe döner, W basılı; istem ya da halka görünce dalar
func _surdur() -> void:
	var lv: Node = ch.get("level")
	var gh: Vector3 = lv.call("chain_point") + Vector3(1.5, 0, 1.5) if _yol == "zincir" else ch.call("_shore_water", ch.call("_shore_landing"))
	while not _bitti:
		await get_tree().physics_frame
		if pl.frozen or not pl.floating:
			Input.action_release("move_forward")
			continue
		var to := gh - pl.global_position
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-to.x, -to.z), 0.05)
		Input.action_press("move_forward")
		var tek := false
		if dal and float(ch.get("_dive_t")) <= 0.0 and float(ch.get("_breath")) > 0.3:
			if _yol == "zincir":
				var b: Node3D = lv.get("boat")
				tek = Vector2(b.global_position.x - pl.global_position.x, b.global_position.z - pl.global_position.z).length() < 5.5
		if tek:
			ch.set("_dive_t", 1.6)
	Input.action_release("move_forward")


func _cek() -> void:
	while not _bitti:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if _n % 24 == 0:
			_lv = Image.create_empty(1920, 1620, false, Image.FORMAT_RGB8)
		if _n % 4 == 3:
			im.save_jpg("C:/oyun/kare/kapak/yo_%s_t%03d.jpg" % [_yol, _n], 0.9)
		im.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		_lv.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i((_n % 4) * 480, ((_n % 24) / 4) * 270))
		_n += 1
		if _n % 24 == 0:
			_yaz()
		await get_tree().create_timer(ara, false).timeout
	_yaz()
	_n = 0


func _yaz() -> void:
	if _lv:
		_lv.save_jpg("C:/oyun/kare/kapak/yo_%s_%d.jpg" % [_yol, _n], 0.9)

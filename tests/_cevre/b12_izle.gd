extends Node
## Bölüm 12 izleyicisi (kapak.sh --kod ile takılır): gerçek oyuncunun yolları, günlük ve kare. --izle=a,b,… senaryo listesi
const D := "D:/oyun_gecici/denetim12/"
var ch: Node
var t := 0.0
var ad := ""
var _tercih: Array = []        # sırayla istenen seçenekler (listede olan ilk alınır ve düşer)
var _gec_sn := 0.35            # seçim ne kadar sonra yapılır
var _secti := false
var _gec := true               # sözleri tuşla geç
var _g := 0.0
var _hiz := 0.0                # iç oğlanının en yüksek hızı
var _son := Vector3.INF
var _satir := {}
var _hiz_yer := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var l := "taht,meclis,mutfak,esya"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--izle="):
			l = s.substr(7)
	for s in l.split(","):
		ad = s
		await call("_s_" + s)
	print("IZLE BITTI")
	Engine.time_scale = 1.0
	get_tree().quit()


func _ac(sonuc: Dictionary, bayrak: Dictionary, canta: Array, tercih: Array) -> void:
	if is_instance_valid(ch):
		ch.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	else:
		var eski := get_tree().root.find_child("Chapter12*", true, false)
		for c in get_tree().root.get_children():
			if c.get("hall") != null:
				eski = c
		if eski:
			eski.queue_free()
			await get_tree().process_frame
	GameState._snapshots.clear()        # yoksa bölüm ilk senaryonun hâlini geri yükler
	GameState.flags = {"fez": true}
	for k in bayrak:
		GameState.flags[k] = bayrak[k]
	GameState.bag.clear()
	for c: String in canta:
		GameState.bag.append(c)
	GameState.paradox = 0
	GameState.chapter_outcomes = {}
	for k in sonuc:
		GameState.chapter_outcomes[k] = sonuc[k]
	_tercih = tercih
	_satir.clear()
	_hiz = 0.0
	_son = Vector3.INF
	t = 0.0
	ch = (load("res://scenes/chapter12.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	ch.hud.line_shown.connect(_satir_geldi)
	Engine.time_scale = 4.0 if DisplayServer.get_name() == "headless" else 1.6
	print("IZLE === %s merak=%s fare=%d" % [ad, ch._merak, Input.mouse_mode])


func _satir_geldi(k: String) -> void:
	_satir[k] = t
	print("IZLE %s t=%.1f SATIR %s cubuk=%s merak=%d fare=%d" % [ad, t, k, _cubuk(), ch._merak, Input.mouse_mode])


func _cubuk() -> String:
	return (ch.hud._chase_box.get_child(0) as Label).text if ch.hud._chase_box.visible else "KAPALI"


func _process(dt: float) -> void:
	if not is_instance_valid(ch) or ch.get("hall") == null or ch.hall == null:
		return
	t += dt
	var p: Vector3 = ch.hall.page.position
	if _son != Vector3.INF and dt > 0.0:
		var h := _son.distance_to(p) / dt
		if h > _hiz:
			_hiz = h
			_hiz_yer = "t=%.1f %s->%s dt=%.3f" % [t, _son.snapped(Vector3.ONE * 0.01), p.snapped(Vector3.ONE * 0.01), dt]
	_son = p
	_g += dt
	var kutu: VBoxContainer = ch.hud._choice_box
	if kutu.visible and not _secti:
		_secti = true
		_sec(kutu)
	elif not kutu.visible:
		_secti = false
	if _gec and _g > 0.3 and ch.hud.line_open:
		_g = 0.0
		for bas in [true, false]:
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = bas
			Input.parse_input_event(e)
			await get_tree().process_frame


func _sec(kutu: VBoxContainer) -> void:
	await get_tree().create_timer(_gec_sn).timeout
	var ms: Array = []
	for b in kutu.get_children():
		if b is Button and not b.is_queued_for_deletion():
			ms.append((b as Button).text)
	for w: String in _tercih:
		var i := ms.find(tr(w).trim_prefix("⏱ "))
		if i >= 0:
			print("IZLE %s t=%.1f SECIM %s (%d seçenek) sayfa=%s serbest=%s" % [ad, t, w, ms.size(), ch.hall.page.position.snapped(Vector3.ONE * 0.1), ch.player.free_look])
			_tercih.erase(w)
			ch.hud._choice_made.emit(i)
			return
	print("IZLE %s t=%.1f SECIM YOK %s" % [ad, t, ms])
	ch.hud._choice_made.emit(0)


func _kare(k: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D + ad + "_" + k + ".jpg", 0.88)
	print("IZLE %s t=%.1f KARE %s" % [ad, t, k])


func _bekle(k: Callable, sn: float) -> bool:
	var u := 0.0
	while u < sn:
		if k.call():
			return true
		await get_tree().process_frame
		u += get_process_delta_time()
	print("IZLE %s t=%.1f ZAMAN DOLDU" % [ad, t])
	return false


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _satirda(k: String, sn := 90.0) -> bool:
	return await _bekle(func(): return _satir.keys().any(func(a: String) -> bool: return a.begins_with(k)), sn)      # _NONAME gibi çeşitler de


## Mektubu burunda vermiş oyuncu: girişte Fatih tahtta oturur, söz bitince kalkar
func _s_taht() -> void:
	await _ac({6: "6a.1", 8: "8.1", 10: "10G.2"}, {"ch12_candarli": true, "merak": 1}, [], [])
	await _satirda("D12_T_ENTER_LETTER", 60.0)
	_gec = false
	await _sn(1.0)
	await _kare("otur")
	print("IZLE taht fatih=%s taht_y=%.2f" % [ch.hall.fatih.position, GModel.yuzey_y("otag_ici_taht", OtagHall._taht_hedef(), 0.0, -0.32, 1.1)])
	ch.player.camera.fov = 26.0
	await _sn(0.3)
	await _kare("otur_yakin")
	ch.player.camera.fov = 70.0
	_gec = true
	await _satirda("D12_F_01_LETTER", 30.0)
	await _sn(0.5)
	await _kare("ayakta")
	print("IZLE taht kalkti fatih=%s is=%s" % [ch.hall.fatih.position, ch.hall.fatih.activity])


## Hikmet'le: mektup sorusu, 12.6 (halı), tezkire
func _s_meclis() -> void:
	await _ac({6: "6a.1", 8: "8.4", 10: "10H.1"}, {"byz_letter": true, "merak": 2}, [],
		["UI_CH12_WHO_C", "UI_CH12_CANNON_A", "UI_CH12_KEY_D"])
	await _satirda("D12_F_LETTER_HEYET", 150.0)
	await _bekle(func(): return not ch.hud.line_open, 20.0)
	await _sn(1.6)
	await _kare("mektup_bas")
	await _satirda("D12_END_12_6_1", 120.0)
	_gec = false
	await _sn(1.4)
	await _kare("hali1")
	ch.player.rotation.y += 0.0
	_gec = true
	await _satirda("D12_END_12_6_2", 30.0)
	_gec = false
	await _sn(1.2)
	await _kare("hali2")
	_ust_bak(true)
	await _sn(0.2)
	await _kare("hali_ust")
	_ust_bak(false)
	_gec = true
	await _bekle(func(): return ch.hall.page.rig._held != null and ch.hall.fatih.activity == "" and ch.hud._fade.color.a < 0.05, 40.0)
	await _kare("tezkire_iceri")
	await _bekle(func(): return ch.hall.fatih.rig._held != null, 20.0)
	await _kare("tezkire_devir")
	for i in 4:
		await _sn(0.5)
		await _kare("tezkire_devir%d" % (i + 2))
	await _satirda("D12_F_TEZKIRE_HIKMET", 30.0)
	await _sn(0.8)
	await _kare("tezkire_fatih")
	await _bekle(func(): return ch.phase == "done", 60.0)
	print("IZLE meclis sonuc=%s fatih=%s" % [ch._outcome, ch.hall.fatih.position])


var _ucu: Camera3D
func _ust_bak(ac: bool) -> void:
	if ac:
		_ucu = Camera3D.new()
		ch.add_child(_ucu)
		_ucu.global_position = Vector3(0.0, 1.9, -1.4)
		_ucu.look_at(Vector3(0, 0.1, -3.0))
		_ucu.fov = 50.0
		_ucu.current = true
	else:
		ch.player.camera.current = true
		_ucu.queue_free()


## Kilit soruda iki kez kaybeden: ret sözünden sonra "yeterince uyandırmadın" yok, dönüşte çubuk var, Hikmet çıkar
func _s_mutfak() -> void:
	await _ac({6: "6a.1", 8: "8.4", 10: "10O.1"}, {"merak": 1}, [],
		["UI_CH12_WHO_A", "UI_CH12_CANNON_A", "UI_CH12_KEY_B", "UI_CH12_WHO_A", "UI_CH12_KEY_B"])
	await _satirda("D12_F_RETRY", 200.0)
	await _sn(0.4)
	await _kare("donus")
	await _satirda("D12_T_KITCHEN_END", 120.0)
	print("IZLE mutfak merak_sozu=%s" % _satir.has("D12_F_KITCHEN"))
	_gec = false
	var kam: Camera3D = ch.player.camera
	_ucu = Camera3D.new()
	ch.add_child(_ucu)
	_ucu.global_position = Vector3(1.5, 1.75, -3.6)
	_ucu.look_at(Vector3(-0.5, 1.0, 3.0))
	_ucu.fov = 66.0
	_ucu.current = true
	for i in 5:
		await _sn(1.3)
		await _kare("cikis%d" % i)
		print("IZLE mutfak hikmet=%s" % ch.hikmet.position)
	kam.current = true
	_ucu.queue_free()
	_gec = true
	await _bekle(func(): return ch.phase == "done", 60.0)
	print("IZLE mutfak sonuc=%s hikmet=%s gorunur=%s sorulan=%d" % [ch._outcome, ch.hikmet.position, ch.hikmet.visible, ch._key_asked])


## Heyeti rezil eden (merak -1), üç eşyayı hiç beklemeden seçer; "Frenk elçisi"
func _s_esya() -> void:
	_gec_sn = 0.35
	await _ac({6: "6a.1", 8: "8.1", 10: "10H.2"}, {"merak": -1}, ["phone", "cube", "book"],
		["UI_CH12_WHO_B", Items.name_key("phone"), Items.name_key("cube"), Items.name_key("book"), "UI_CH12_CANNON_A", "UI_CH12_KEY_A"])
	await _satirda("D12_F_ITEMS_B", 90.0)
	await _bekle(func(): return ch.hall.fatih.rig._held != null, 60.0)
	print("IZLE esya telefon Fatih'te t=%.1f" % t)
	await _satirda("D12_F_ITEM_PHONE", 60.0)
	await _sn(0.4)
	await _kare("telefon")
	# telefon dönerken menü açık
	await _bekle(func(): return ch._geri_yolda, 30.0)
	_gec_sn = 1.6
	await _sn(1.2)
	await _kare("menu_donus")
	await _satirda("D12_F_ITEM_CUBE", 60.0)
	print("IZLE esya kup Fatih'te t=%.1f" % t)
	_gec_sn = 0.2
	await _satirda("D12_F_ITEM_BOOK", 90.0)
	print("IZLE esya kitap Fatih'te t=%.1f" % t)
	await _kare("kitap")
	await _satirda("D12_F_FRANK", 60.0)
	_gec = false
	for i in 5:
		await _sn(2.2)
		await _kare("son_donus%d" % i)
		print("IZLE esya sayfa=%s yolda=%s satir=%s" % [ch.hall.page.position.snapped(Vector3.ONE * 0.1), ch._geri_yolda, _satir.keys().back()])
	_gec = true
	print("IZLE esya hepsi bitti t=%.1f enhiz=%.2f %s serbest=%s" % [t, _hiz, _hiz_yer, ch.player.free_look])
	await _sn(0.6)
	await _kare("frenk")
	await _satirda("D12_END_12_1_3", 120.0)
	await _bekle(func(): return ch.hall.page.rig._held != null, 10.0)
	_gec = false
	await _sn(1.5)
	await _kare("tezkire_elde")
	_gec = true
	await _bekle(func(): return ch.phase == "done", 60.0)
	print("IZLE esya sonuc=%s enhiz=%.2f %s" % [ch._outcome, _hiz, _hiz_yer])

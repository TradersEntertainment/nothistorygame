extends Node
## Bölüm 4 izleyicisi (kapak.sh --kod ile takılır): gerçek oyuncunun yolları (tuşla yürüyüş), günlük ve kare.
## --izle=a,b,… senaryo listesi
const D := "D:/oyun_gecici/denetim4/"
var ch: Node
var t := 0.0
var ad := ""
var _hedef: Array = []
var _kos := false
var _dengele := false
var _son := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	var l := "kos,yuru,bot"
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--izle="):
			l = s.substr(7)
	for s in l.split(","):
		ad = s
		await call("_s_" + s)
		_birak()
	print("IZLE BITTI")
	get_tree().quit()


var _satir := {}
func _ac(onceki: String, canta: Array, bayrak := {}) -> void:
	_birak()
	if is_instance_valid(ch):
		ch.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	GameState._snapshots.clear()
	GameState.flags = {"fez": true}
	for k in bayrak:
		GameState.flags[k] = bayrak[k]
	GameState.bag.clear()
	for c: String in canta:
		GameState.bag.append(c)
	GameState.lore = {} if GameState.lore is Dictionary else []
	GameState.chapter_outcomes = {2: onceki}
	GameState.settings["timed_choices"] = false
	ch = (load("res://scenes/chapter4.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	t = 0.0
	_satir.clear()
	ch.hud.line_shown.connect(func(k: String): _satir[k] = t)
	ch.hud.line_shown.connect(func(k: String): print("IZLE %s t=%.1f SATIR %s ses=%.1f faz=%s yer=%s" % [ad, t, k, GameState.voice_len(ch.hud.voice_stream(k)), ch.phase, ch.player.global_position.snapped(Vector3.ONE * 0.1)]))
	print("IZLE === %s" % ad)


func _birak() -> void:
	_hedef = []
	_kos = false
	_dengele = false
	for a in ["move_forward", "sprint"]:
		Input.action_release(a)


func _bas(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var f := InputEventAction.new()
	f.action = a
	Input.parse_input_event(f)
	await get_tree().process_frame


func _kare(k: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D + ad + "_" + k + ".jpg", 0.9)
	print("IZLE %s t=%.1f KARE %s" % [ad, t, k])


## kosul doğru olana dek bekler (en çok sn); gec: replikleri tuşla geçer
func _bekle(kosul: Callable, sn: float, gec := false) -> bool:
	var u := 0.0
	var g := 0.0
	while u < sn:
		if kosul.call():
			return true
		await get_tree().process_frame
		var d := get_process_delta_time()
		u += d
		g += d
		if gec and g > 0.25 and ch.hud.line_open:
			g = 0.0
			await _bas("advance")
	print("IZLE %s t=%.1f ZAMAN DOLDU" % [ad, t])
	return false


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _process(delta: float) -> void:
	t += delta
	if not is_instance_valid(ch) or ch.player == null:
		return
	var p: Player = ch.player
	if _dengele:
		ch._tilt *= 0.9
		ch._tilt_v = 0.0
	if not _hedef.is_empty():
		var h: Vector3 = _hedef[0]
		var f := Vector3(h.x - p.global_position.x, 0, h.z - p.global_position.z)
		if f.length() < 0.25:
			_hedef.pop_front()
			if _hedef.is_empty():
				Input.action_release("move_forward")
				Input.action_release("sprint")
		elif not p.frozen:
			p.rotation.y = atan2(-f.x, -f.z)
			Input.action_press("move_forward")
			if _kos:
				Input.action_press("sprint")
	if t - _son > 0.5 or t < _son:
		_son = t
		if ad in ["sag", "bant", "termos"] or ch.phase == "quay":
			print("IZ %s t=%.1f %s donuk=%s" % [ad, t, p.global_position.snapped(Vector3.ONE * 0.01), p.frozen])


# ------------------------------------------------------------------ 4a

func _s_gizli() -> void:
	await _ac("2.1", [])
	await _bekle(func(): return ch.phase == "sneak", 30.0, true)
	await _sn(0.3)
	# siper: ikizler bakarken sandıkların tam arkası görülmez, açık yer görülür
	ch.set_process(false)
	for q: Array in [[Vector3(-2.6, 0.05, 1.6), false], [Vector3(3.5, 0.05, 2.7), false], [Vector3(-5.6, 0.05, 2.0), false], [Vector3(0, 0.05, 2.0), true], [Vector3(-0.9, 0.05, 3.4), true]]:
		ch.player.global_position = q[0]
		await get_tree().physics_frame
		await get_tree().physics_frame
		var g: bool = ch._sees(ch.camp.hasan) or ch._sees(ch.camp.huseyin)
		print("IZLE gizli SIPER %s goruldu=%s beklenen=%s %s" % [q[0], g, q[1], "TAMAM" if g == q[1] else "HATA"])
	for c in ch.get_children():
		if c is Lore:
			for it in c._items.duplicate():
				print("IZLE gizli SAYFA %s" % it.global_position)
				ch.player.global_position = it.global_position + Vector3(0.4, 0.05, 0.4)
				await _bekle(func(): return not is_instance_valid(it) or not it in c._items, 8.0, true)
			print("IZLE gizli SAYFA kalan=%d defter=%d" % [c._items.size(), GameState.lore.size()])
	ch.player.global_position = Vector3(-2.6, 0.05, 1.5)
	ch.player.face(Vector3(0, 1.4, 6.7))
	ch.set_process(true)
	await _kare("siper")
	await _bekle(func(): return ch._arguing, 40.0, true)
	_hedef = [Vector3(-1.3, 0, 1.4), Vector3(0, 0, 4.6), Vector3(0, 0, 7.5), Vector3(1.4, 0, 8.5), Vector3(1.4, 0, 10.5)]
	await _bekle(func(): return ch.player.global_position.z > 6.0 or ch._busy, 8.0)
	await _kare("kapi")
	await _bekle(func(): return ch._outcome != "" or ch._busy, 8.0)
	print("IZLE gizli SONUC %s yakalanma=%d %s" % [ch._outcome, ch.catches, "TAMAM" if ch._outcome == "4a.1" else "HATA"])


func _yakalan(yol: Array, secim: int) -> void:
	await _bekle(func(): return ch.phase == "sneak", 30.0, true)
	await _sn(0.3)
	_hedef = yol
	await _bekle(func(): return ch._busy, 20.0)
	_birak()
	print("IZLE %s t=%.1f YAKALANDI %s" % [ad, t, ch.player.global_position])
	await _bekle(func(): return ch.hud.is_choosing(), 40.0)
	await _bas("choice_%d" % secim)


func _s_sag() -> void:
	await _ac("2.2", ["cube"])
	await _yakalan([Vector3(0, 0, 5.0)], 1)
	await _bekle(func(): return ch.player.move_mode == "script", 60.0, true)
	await _sn(1.2)
	await _kare("yuruyus")
	await _bekle(func(): return ch._outcome != "" and ch.phase == "vista", 60.0)


func _s_bant() -> void:
	await _ac("2.1", ["tape"])
	await _yakalan([Vector3(-3.0, 0, -1.5), Vector3(0, 0, 5.0)], 1)
	await _bekle(func(): return ch.player.move_mode == "script", 60.0, true)
	await _sn(0.8)
	await _kare("yuruyus")
	await _bekle(func(): return ch.phase == "vista", 60.0, true)


func _s_termos() -> void:
	await _ac("2.1", ["thermos"])
	await _bekle(func(): return ch.phase == "sneak", 30.0, true)
	ch.player.global_position = Vector3(0.4, 0.05, 4.9)
	await _yakalan([], 1)
	await _bekle(func(): return ch.phase == "vista", 60.0, true)


func _s_islak() -> void:
	await _ac("2.4", ["chickpeas"], {"wet": true})
	var say := [0]
	ch.hud.line_shown.connect(func(k: String): say[0] += 1 if k == "D4A_HU_WET" else 0)
	await _bekle(func(): return ch.phase == "sneak", 30.0, true)
	for i in 3:
		await _bekle(func(): return ch.phase == "sneak" and not ch._busy and not ch.player.frozen, 60.0, true)
		ch.player.global_position = Vector3(0, 0.05, 3.0)
		await _bekle(func(): return ch._busy, 20.0)
		await _bekle(func(): return ch.hud.is_choosing(), 40.0, true)
		await _bas("choice_%d" % (1 if i == 0 else GameState.bag.size() + 1))
	await _bekle(func(): return ch.player.global_position.x < -10.5, 60.0, true)
	await _bekle(func(): return ch.hud.line_open, 20.0)
	await _sn(1.0)
	await _kare("bulasik")
	ch.player.rotation.y += 0.7
	await _sn(0.2)
	await _kare("bulasik_sol")
	ch.player.rotation.y -= 1.4
	await _sn(0.2)
	await _kare("bulasik_sag")
	print("IZLE islak SONUC %s islak_soz=%d %s" % [ch._outcome, say[0], "TAMAM" if say[0] == 1 and ch._outcome == "4a.3" else "HATA"])


# ------------------------------------------------------------------ 4b

func _zincir() -> void:
	await _bekle(func(): return ch.phase == "balance", 60.0, true)
	_dengele = true
	await _sn(1.6)
	await _kare("denge")


func _s_yuru() -> void:
	await _ac("2.3", ["phone", "chickpeas"])
	await _zincir()
	await _bekle(func(): return ch.phase == "quay" and not ch.player.frozen, 60.0)
	_dengele = false
	_hedef = [Vector3(18.0, 0, -1.2)]
	await _bekle(func(): return ch.phase in ["gate", "fallen"], 30.0)
	print("IZLE yuru t=%.1f KAPI faz=%s isabet=%d tavuk=%d %s" % [t, ch.phase, ch.hits, ch._chickens, "TAMAM" if ch.phase == "gate" and ch.hits <= 2 else "HATA"])
	await _bekle(func(): return ch._son_ucuyor or is_instance_valid(ch.sinerji), 12.0)
	await _sn(0.5)
	await _kare("son_atis")
	await _bekle(func(): return ch.hud.last_key() == "D4B_T_SINERJI" if ch.hud.has_method("last_key") else is_instance_valid(ch.sinerji) and not ch._sinerji_soz, 14.0)
	await _sn(1.2)
	await _kare("tavuk")
	await _bekle(func(): return ch.hud.prompt_text().contains("Fener") or ch.hud.prompt_text().contains("Torch"), 90.0, true)
	await _sn(0.6)
	await _kare("istem")
	await _bas("interact")
	await _sn(1.6)
	await _kare("fener")
	await _bekle(func(): return ch.hud.is_choosing(), 90.0, true)
	await _kare("kapi")
	await _bas("choice_1")
	await _sn(0.9)
	await _kare("ayna")
	await _bekle(func(): return ch.hud.is_choosing(), 60.0, true)
	print("IZLE yuru SONUC sinerji=%s isabet=%d elde=%s" % [GameState.flags.get("sinerji", false), ch.hits, ch.player.held_item()])


func _s_kos() -> void:
	await _ac("2.3", ["selfie", "lighter"])
	await _zincir()
	await _bekle(func(): return ch.phase == "quay" and not ch.player.frozen, 60.0)
	_dengele = false
	# geçit: önünde bir kare, sonra içine yürümeyi dene (atış yokken)
	ch.set_process(false)
	ch.player.global_position = Vector3(10.6, 0.75, -0.3)
	ch.player.face(Vector3(12.0, 2.0, -3.6))
	await _sn(0.3)
	await _kare("gecit")
	ch.player.global_position = Vector3(12.9, 0.75, -1.8)
	_hedef = [Vector3(12.9, 0, -9.0)]
	await _sn(2.0)
	print("IZLE kos GECIT z=%.2f %s" % [ch.player.global_position.z, "TAMAM" if ch.player.global_position.z > -3.6 else "HATA"])
	_birak()
	for c in ch.get_children():
		if c is Lore:
			for it in c._items:
				print("IZLE kos SAYFA %s" % it.global_position)
	ch.player.global_position = Vector3(0.6, 0.75, -0.9)
	await _sn(0.3)
	ch.set_process(true)
	_kos = true
	_hedef = [Vector3(18.0, 0, -1.2)]
	await _bekle(func(): return ch.phase == "gate", 30.0)
	_birak()
	await _bekle(func(): return ch.hud.prompt_text().begins_with("[E]"), 120.0, true)
	await _bas("interact")
	await _sn(1.6)
	await _kare("cakmak")
	print("IZLE kos SONUC sinerji=%s isabet=%d elde=%s" % [GameState.flags.get("sinerji", false), ch.hits, ch.player.held_item()])


func _s_dur() -> void:
	await _ac("2.3", [])
	await _bekle(func(): return ch.phase == "balance", 60.0, true)
	await _sn(0.5)
	ch._chain_s = 100.0
	await _bekle(func(): return ch.phase == "quay" and not ch.player.frozen, 60.0)
	ch.player.global_position = Vector3(4.6, 0.75, -1.4)
	var s := 0.0
	while s < 19.0 and ch.phase == "quay":      # yerinde duran oyuncu: sözler kesilmeden sıralanıyor mu
		ch.hits = 0
		await get_tree().process_frame
		s += get_process_delta_time()
	ch.player.global_position = Vector3(4.6, 0.75, 1.2)      # rıhtımdan denize
	await _bekle(func(): return ch._outcome == "4b.3" and ch.player.global_position.x > 30.0, 20.0)
	await _bekle(func(): return ch.hud.line_open, 20.0)
	await _sn(0.8)
	await _kare("hucre")
	_hedef = [Vector3(ch.player.global_position.x, 0, ch.player.global_position.z + 8.0)]
	await _sn(3.0)
	var yz: float = ch.player.global_position.z + 40.0
	print("IZLE dur HUCRE z=%.2f %s sinerji=%s" % [yz, "TAMAM" if yz < 1.9 else "HATA", GameState.flags.get("sinerji", false)])
	_birak()


## Halkadan kaçan ama oyalanmayan oyuncu: darbe almadan kapıya varır
func _s_kacin() -> void:
	await _ac("2.3", ["phone"])
	await _zincir()
	await _bekle(func(): return ch.phase == "quay" and not ch.player.frozen, 60.0)
	_dengele = false
	var y := []
	for i in 9:
		y.append(Vector3(2.0 + i * 2.0, 0, -0.7 if i % 2 == 0 else -2.6))
	_hedef = y
	await _bekle(func(): return ch.phase in ["gate", "fallen"], 30.0)
	print("IZLE kacin t=%.1f KAPI faz=%s isabet=%d tavuk=%d" % [t, ch.phase, ch.hits, ch._chickens])
	_birak()
	await _bekle(func(): return is_instance_valid(ch.sinerji) and not ch._sinerji_soz, 20.0)
	await _sn(1.0)
	await _kare("tavuk")


## Bölümün kendi botu, zincir yolu (bot1.sh yalnız ağıl yolunu oynuyor). Sonunda oyunu kendisi kapatır.
func _s_bot() -> void:
	GameState.autotest = true
	GameState.autotest_variant = "chain"
	await _ac("2.3", ["chickpeas"])
	await _bekle(func(): return false, 120.0)


## Dengede hemen düşen: çığlık Hikmet'in sözünü keser mi
func _s_dus() -> void:
	await _ac("2.3", [])
	await _dus([], "D4B_H_02")


## Selfie çubuklu ama hiç tuşa basmayan
func _s_duscubuk() -> void:
	await _dus(["selfie"], "D4B_T_SELFIE")


func _dus(canta: Array, son: String) -> void:
	await _ac("2.3", canta)
	await _bekle(func(): return ch.phase == "balance", 60.0, true)
	await _bekle(func(): return _satir.has(son), 30.0)
	await _sn(2.0)
	await _kare("isinma")
	await _bekle(func(): return ch.phase == "fallen", 60.0)
	var ses: float = GameState.voice_len(ch.hud.voice_stream(son))
	var fark: float = _satir["D2_T_FALL_SCREAM"] - _satir[son]
	print("IZLE %s SONUC %s ses=%.1f cigliga_kadar=%.1f %s" % [ad, son, ses, fark, "TAMAM" if fark > ses else "HATA"])


## Rıhtımda düz yürüyen; tus: kapıda sözü geçer. Sayfalar, donukluk, sözlerin tamlığı
func _yol(kos: bool, tus: bool, gosterim := false) -> void:
	await _ac("2.3", ["phone"])
	await _bekle(func(): return ch.phase == "balance", 60.0, true)
	if not gosterim:      # yalnız "yol" bütün zinciri yürür (Niko'nun iki sözü)
		GameState.flags["_n1"] = true
		GameState.flags["_n2"] = true
		ch._chain_s = 26.0
	_dengele = true
	await _bekle(func(): return ch.phase == "quay" and not ch.player.frozen, 60.0, true)
	_dengele = false
	var t0 := t
	_kos = kos
	_hedef = [Vector3(16.0, 0, -1.2)]
	var varis := -1.0
	var kart := false
	var son := false
	var adk := false
	var g := 0.0
	while not ch.player.frozen and t - t0 < 40.0:
		await get_tree().process_frame
		g += get_process_delta_time()
		if varis < 0.0 and ch.player.global_position.x > 15.2:
			varis = t
		if gosterim and not kart and GameState.lore.size() > 0:
			kart = true
			_kare_sonra("kart", 0.6)
		if gosterim and not son and varis > 0.0 and _satir.has("D4B_N_THROW_CHICKEN_4"):
			son = true
			_kare_sonra("kapida_atis", 0.7)
			_kare_sonra("kapida_indi", 2.2)
		if gosterim and not adk and _satir.has("D4B_T_SINERJI"):
			adk = true
			_kare_sonra("kapida_tavuk", 0.2)
			_kare_sonra("kapida_tavuk2", 1.15)
			_kare_sonra("kapida_tavuk3", 4.0)
		if tus and varis > 0.0 and g > 0.35:
			g = 0.0
			await _bas("advance")
	var d := t
	await _bekle(func(): return _satir.has("D4B_N_ECLIPSE_1"), 20.0)
	print("IZLE %s SONUC varis=%.1f donuk=%.1f (varistan %.1f) kapida_serbest=%.1f donuktan_tutulmaya=%.1f sayfa=%s isabet=%d tavuk=%d sinerji=%s sozler=%s" % [ad, varis - t0, d - t0, d - varis,
		d - varis, _satir.get("D4B_N_ECLIPSE_1", 0.0) - d, GameState.lore.keys(), ch.hits, ch._chickens, GameState.flags.get("sinerji", false), _satir])


func _kare_sonra(k: String, sn: float) -> void:
	await _sn(sn)
	await _kare(k)


func _s_yol() -> void:
	await _yol(false, false, true)


func _s_gec() -> void:
	await _yol(false, true)


func _s_kosu() -> void:
	await _yol(true, false)

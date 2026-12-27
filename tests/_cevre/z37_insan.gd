extends RefCounted
## 37o'yu ilk kez oynayan gibi gerçek tuşlarla oynar (fetih_oyna.gd senaryosu). Kareler sırayla, arayüzle birlikte.
var o: Node
var ch: Node
var pl: Player


func k(o_: Node, ch_: Node, pl_: Player) -> void:
	o = o_
	ch = ch_
	pl = pl_
	o.ek = func() -> String:
		var s := ""
		for p: Node3D in ch._savunan:
			s += ("%.1f,%.1f " % [p.global_position.x, p.global_position.y]) if is_instance_valid(p) else "- "
		var nn := ""
		for n: Variant in ch._nis:
			nn += (str(n.durum) if is_instance_valid(n) else "-") + " "
		return "fici=%d kanca=%s bal=%.1f can=%.0f sav=%s nis=%s tas=%d kesik=%d" % [ch.barrels_down, ch._hook_target, ch._bal, pl.hp, s, nn, ch.stone_hits, ch.cuts]
	await o.evre("cymbal", 200.0)
	await o.kadar(func() -> bool: return not pl.frozen, 60.0)
	o.film = 4.0
	await _tepeden()
	var u := 0.0
	# Orta karar oyuncu: Urban'ı beklemez, bataryanın yan kapısından bölüğe koşar; söz bitmeden varır, kalkanı alıp dener
	for q: Vector3 in [ch.gun.position + Vector3(-11.4, 0, 7.6), ch.gun.position + Vector3(-15.1, 0, 6.4), ch.gun.position + Vector3(-15.1, 0, -9.0)]:
		await o.git(q, 12.0, true, 1.0)
	await o.git(func() -> Vector3: return ch.turgut.global_position, 15.0, true, 2.6)
	await o.bekle(0.5)
	if is_instance_valid(ch._yer_kalkan):
		await o.git(ch._yer_kalkan.global_position, 6.0, false, 1.3)
		await o.bak(ch._yer_kalkan.global_position + Vector3(0, 0.1, 0))
		await o.bekle(0.4)
		print("FO KALKAN istem=%s" % ch.hud.prompt_text())
		await o.kare("kalkan")
		await _bas("interact")
		await o.bekle(0.6)
		await o.bak(ch._barikat_orta() + Vector3(0, 2.0, 0))
		Input.action_press("dive")
		await o.bekle(0.6)
		await o.kare("kalkan_yukari")
		await o.bekle(0.8)
		Input.action_release("dive")
		print("FO KALKAN aldi=%s" % ch._kalkan_aldi)
	else:
		print("FO KALKAN YOK zil=%s" % ch._zil_hazir)
	while not ch._zil_hazir and u < 90.0:
		var once: float = o.t
		if ch._kalkan_aldi:      # oturan oyuncu: yazı çıkınca kalkan kaldırır
			if ch.hud._qte.visible:
				Input.action_press("dive")
				await o.bekle(0.9)
				await o.kare("yoklama")
			else:
				Input.action_release("dive")
				await o.bekle(0.2)
		elif pl.global_position.distance_to(ch.turgut.global_position) < 3.0:
			await o.bekle(0.5)
		elif ch.urban.global_position.distance_to(ch.turgut.global_position) < 5.0:
			await o.git(ch.turgut.global_position, 1.0, false, 1.9)
		else:
			await o.git(func() -> Vector3: return ch.urban.global_position, 1.0, false, 2.6)
			await o.bekle(0.05)
		u += o.t - once
	Input.action_release("dive")
	print("FO URBAN u=%.1f urban=%s" % [u, ch.urban.global_position])
	await o.git(func() -> Vector3: return ch.turgut.global_position, 8.0, true, 1.9)
	if pl.global_position.distance_to(ch.turgut.global_position) > 3.0:
		print("FO YOL KAPALI yer=%s turgut=%s" % [pl.global_position, ch.turgut.global_position])
		pl.global_position = ch.turgut.global_position + Vector3(0.2, 0.05, 1.9)
	await o.bak(ch.turgut.global_position + Vector3(0, 1.2, 0))
	await o.bekle(0.6)
	await o.kare("zil")
	for i in 6:
		if ch._took_cymbal:
			break
		await _bas("interact")
		await o.bekle(0.4)
	if not ch._took_cymbal:
		print("FO ZIL ALINAMADI")
		ch._on_interact("turgut")
	while ch.phase == "cymbal":
		await o.get_tree().process_frame
		if ch.meter.enabled and ch.meter.phase + o.get_process_delta_time() * 1.6 / 1.5 > 0.78 and not ch.meter._pressed_this:
			await _bas("jump")
	await o.evre("march")
	o.film = 3.0
	await _yuru()
	o.film = 1.6
	await _kalas()
	await _barikat()
	o.film = 3.0
	await _cek()
	await o.bekle(6.0)


func _yuru() -> void:
	while ch.phase == "march":
		await o.get_tree().process_frame
		if ch.beats_done == 9:
			ch.beats_done = 14
		var kal: bool = ch.hud._qte.visible
		if kal:
			Input.action_press("dive")
		else:
			Input.action_release("dive")
		if not kal and ch.meter.enabled and ch.meter.phase + o.get_process_delta_time() * 1.6 / 1.5 > 0.78 and not ch.meter._pressed_this:
			await _bas("jump")
	Input.action_release("dive")


func _kalas() -> void:
	await o.kadar(func() -> bool: return not pl.frozen, 40.0)
	var film0: float = o.film
	o.film = 0.9
	await o.git(ch.PLANK_PILE + Vector3(2.0, 0, 0.6), 25.0, true, 0.5)
	await o.bak(ch.PLANK_PILE + Vector3(0, 0.4, 0))
	o.film = 0.22      # yığına eğilme ve omza kalkış sık karelerle
	for i in 6:
		if ch._carrying_plank:
			break
		await _bas("interact")
		await o.bekle(0.4)
	print("FO KALAS ELDE=%s" % ch._carrying_plank)
	await o.bekle(1.6)
	o.film = 0.9
	await o.git(Vector3(ch.PLANK_X, 0, ch.EDGE_Z + 7.6), 30.0, false, 0.6)
	await o.git(Vector3(ch.PLANK_X, 0, ch.EDGE_Z + 1.6), 9.0, false, 0.6)
	for i in 8:
		if ch._kalas_iniyor or ch._plank_down:
			break
		await _bas("interact")
		await o.bekle(0.5)
	if not ch._kalas_iniyor and not ch._plank_down:
		print("FO KALAS INMEDI")
		ch._on_interact("edge")
	print("FO KOPRU n=%d ekip=%d t=%.1f" % [ch._kopru.dosenen, ch._kopru.alinan, o.t])
	o.film = 0.3       # kıyıda eğilip sürüşleri
	await o.bak(Vector3(ch.PLANK_X, ch.PLANK_Y + 0.3, ch.EDGE_Z + 1.5), 0.3)
	await o.bekle(2.6)
	o.film = 0.9
	await o.bak(Vector3(ch.PLANK_X, ch.PLANK_Y, ch.EDGE_Z - 6.0), 0.5)
	await o.kadar(func() -> bool: return ch._plank_down, 14.0)
	print("FO KOPRU ACIK=%s n=%d t=%.1f" % [ch._plank_down, ch._kopru.dosenen, o.t])
	o.film = film0
	await o.kadar(func() -> bool: return not pl.frozen, 20.0)
	await o.git(Vector3(ch.PLANK_X, 0, ch.EDGE_Z + 1.2), 12.0, false, 0.4)
	var u := 0.0
	while ch.phase == "plank" and pl.global_position.z > ch.FAR_Z + 0.2 and u < 80.0:
		pl.face(Vector3(ch.PLANK_X, pl.global_position.y + 1.2, ch.FAR_Z - 4.0))
		Input.action_press("move_forward")
		Input.action_release("move_left")
		Input.action_release("move_right")
		if ch._bal > 0.12:
			Input.action_press("move_left")
		elif ch._bal < -0.12:
			Input.action_press("move_right")
		await o.get_tree().process_frame
		u += o.get_process_delta_time()
	for t: String in ["move_forward", "move_left", "move_right"]:
		Input.action_release(t)
	print("FO GECTI n=%d dusme=%d t=%.1f" % [ch._kopru.dosenen, ch.falls, o.t])
	# Dönüp bölüğün geçişine bak
	await o.bak(Vector3(ch.PLANK_X, 0.0, ch.EDGE_Z))
	await o.bekle(2.0)
	await o.kare("gecis")
	await o.bekle(2.0)
	await o.kare("gecis")


## Terasın solunda (−8, 21 dolayı) turuncu-siyah lekeli bir öbek görünüyordu: çevredeki ağların adı ve yolu yazılır
func _barikat() -> void:
	await o.evre(["stockade"], 30.0)
	await o.git(Vector3(ch.PLANK_X + 3.0, 0, 21.0), 12.0, true, 1.0)
	await o.git(Vector3(0.3, 0, ch.SPOT_Z), 20.0, true, 0.8)
	await o.bak(ch.giust.global_position + Vector3(0, 1.4, 0), 0.8)
	await o.kare("on")
	await o.bekle(1.5)
	var yenil := OS.get_environment("Z37_YENIL") == "1"      # dövüşte elini kaldırmayan oyuncu: yenilgi yolunun kareleri
	var foto := 0.0
	var itildi := false
	var son_hp := pl.hp
	var u := 0.0
	while ch.phase in ["stockade", "yuklen"] and u < 330.0:
		await o.get_tree().process_frame
		var dt: float = o.get_process_delta_time()
		u += dt
		if pl.hp < son_hp - 0.5:
			print("FO ISABET %.0f -> %.0f yer=%s tas=%s" % [son_hp, pl.hp, pl.global_position.snapped(Vector3.ONE * 0.1), is_instance_valid(ch._tas_n)])
		son_hp = pl.hp
		var duel: bool = o.get_tree().get_first_node_in_group("active_duel") != null
		GameState.autotest = duel and not yenil
		if duel or pl.frozen or pl.is_down or ch._sallying:
			continue
		if ch.phase == "yuklen":
			o.film = 0.35 if ch._doruk else 0.7      # yedek gelirken azabın vuruluşu sık karelerle
			if ch._yukleniyor and pl.global_position.z > ch.BARREL_Z + 1.0:
				await o.git(Vector3(ch._gecit().x, 0, ch.BARREL_Z + 1.2), 0.4, true, 0.5)
			continue
		# Taşın gölgesinden kaç
		if is_instance_valid(ch._tas_gol):
			var g: Vector3 = ch._tas_gol.global_position
			var d := pl.global_position - g
			if Vector2(d.x, d.z).length() < 1.7:
				await o.git(pl.global_position + Vector3(-2.0 if g.x > 0.0 else 2.0, 0, 0), 0.8, true, 0.3)
				continue
		if not ch.cam.done and foto < 12.0:
			await o.bak(ch.giust.global_position + Vector3(0, 1.6, 0), 0.3)
			await o.bekle(0.3)
			print("FO DEKLANSOR kamera=%s istem=%s" % [ch.hud.tus.kamera, ch.hud.prompt_text()])
			await _bas("tespit")
			await o.bekle(0.3)
			foto += 0.6
			continue
		if not itildi and ch._hook == null and ch.barrels_down == 1:      # işarete yürüyen oyuncu: barikatın dibine çıkar
			itildi = true
			await o.git(Vector3(0.9, 0, ch.BARREL_Z + 0.9), 5.0, true, 0.6)
			await o.kare("dibinde")
			print("FO DIBINDE yer=%s can=%.0f" % [pl.global_position.snapped(Vector3.ONE * 0.1), pl.hp])
			for q in 3:
				await o.bekle(0.35)
				await o.kare("itildi")
			print("FO ITILDI yer=%s can=%.0f" % [pl.global_position.snapped(Vector3.ONE * 0.1), pl.hp])
			continue
		if ch._hook == null:
			var i: int = ch._next_barrel()
			if i < 0:
				continue
			if absf(pl.global_position.x) > 1.6 or absf(pl.global_position.z - ch.SPOT_Z) > 1.6:
				await o.git(Vector3(clampf(pl.global_position.x, -1.0, 1.0), 0, ch.SPOT_Z), 2.0, false, 0.4)
			await o.bak(ch._barrels[i].global_position + Vector3(0, 0.7, 0), 0.3)
			await o.bekle(0.15)
			await _bas("interact")
			await o.bekle(0.5)
		elif ch.meter.enabled and ch.meter.phase + o.get_process_delta_time() * 1.6 / 1.5 > 0.78 and not ch.meter._pressed_this:
			await _bas("jump")
	GameState.autotest = false
	o.film = 1.6
	print("FO BARIKAT BITTI u=%.1f foto=%s" % [u, ch.cam.done if is_instance_valid(ch.cam) else "?"])


func _cek() -> void:
	await _cek_yarali()
	await _surukle()


## Çekilme borusundan yaralının başına kadar
func _cek_yarali() -> void:
	await o.evre(["cekil", "drag"], 30.0)
	var c0: float = o.t
	if OS.get_environment("Z37_YENIL") == "1":      # geçit gerçekten kapandı mı
		await o.bak(ch._barikat_orta() + Vector3(0, 1.0, 0), 0.4)
		await o.kare("yenildi")
	for q: Vector3 in [Vector3(-3.0, 0, 21.0), Vector3(ch.PLANK_X + 2.6, 0, float(ch.sur.teras()["z1"]) - 1.4), Vector3(ch.PLANK_X, 0, ch.FAR_Z - 0.6),
			Vector3(ch.PLANK_X, 0, ch.EDGE_Z + 0.6), ch.DRAG_FROM]:
		if ch.phase == "cekil":
			await o.git(q, 14.0, true, 0.7)
			print("FO CEKIL %s yer=%s t=%.1f" % [q.snapped(Vector3.ONE * 0.1), pl.global_position.snapped(Vector3.ONE * 0.1), o.t - c0])
	await o.evre("drag", 80.0)
	await o.bak(ch._sled.global_position + Vector3(0, 0.3, 0), 0.4)
	await o.kare("yarali")


func _surukle() -> void:
	await o.kadar(func() -> bool: return not pl.frozen, 40.0)
	var u := 0.0
	var arkaya := false
	while ch.phase == "drag" and u < 60.0 and not (u > 5.0 and pl.frozen):
		if u > 6.0 and not arkaya:      # çekerken dönüp yaralıya bakar: kalkanın içinde mi, ip kenarda mı
			arkaya = true
			Input.action_release("move_forward")
			await o.bak(ch._sled.global_position + Vector3(0, 0.25, 0.2), 0.4)
			await o.kare("yarali_yolda")
		pl.face(Vector3(ch._dodge_x(), pl.global_position.y + 1.4, pl.global_position.z + 5.0))
		Input.action_press("move_forward")
		if ch._slipping >= 0.0:
			await _bas("interact")
		await o.get_tree().process_frame
		u += o.get_process_delta_time()
	Input.action_release("move_forward")
	await o.bak(pl.global_position + Vector3(0, 1.3, -5))
	await o.evre("dawn", 40.0)
	await o.bekle(5.0)
	await o.kare("safak")
	await o.kadar(func() -> bool: return not ch.hud.chain_busy(), 30.0)
	await o.bekle(0.5)
	await o.bak(ch._barikat_orta() + Vector3(0, 1.0, 0), 0.4)
	await o.kare("safak_barikat")
	await o.bekle(2.2)
	await o.kare("safak_barikat")


## Tuş olayı kare başında işlenir: bekleyen herkes "yeni basıldı" görür (Input.action_press sıraya göre kaçıyordu)
func _bas(ad: String) -> void:
	for b: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = ad
		e.pressed = b
		Input.parse_input_event(e)
		await o.get_tree().process_frame
		await o.get_tree().process_frame


## Bataryadan bölüğe yolun kuşbakışı (yalnız bakış)
func _tepeden() -> void:
	var c := Camera3D.new()
	o.get_tree().root.add_child(c)
	c.far = 500.0
	c.fov = 60.0
	c.global_position = Vector3(1.0, 48.0, 112.0)
	c.look_at(Vector3(1.0, -3.5, 111.0), Vector3(0, 0, -1))
	c.make_current()
	for k in 3:
		await o.get_tree().process_frame
	await o.kare("tepe")
	# Ortak parçalar bölümden bağımsız, tek satırla: boş ovada hazır köprü ve boş kızak (kum havuzunda böyle konur)
	var y: float = ch.O.y
	var kp: Node3D = load("res://scripts/level/kalas_koprusu.gd").kur(o.get_tree().root, Vector3(34, y + 2.2, 100), {"hazir": true, "derinlik": 2.2, "yon": 90.0})
	var kz: Node3D = load("res://scripts/level/kalkan_kizak.gd").kur(o.get_tree().root, Vector3(34, y, 104.5), {"yon": 90.0})
	var is_ := OmniLight3D.new()
	is_.omni_range = 22.0
	is_.light_energy = 3.0
	o.get_tree().root.add_child(is_)
	is_.global_position = Vector3(34, y + 5.0, 108)
	c.global_position = Vector3(31, y + 2.6, 112)
	c.look_at(Vector3(34, y + 1.0, 101), Vector3.UP)
	for k in 4:
		await o.get_tree().process_frame
	await o.kare("parca")
	print("FO PARCA kopru acik=%s tamam=%s kalas=%d kizak=%s" % [kp.acik(), kp.tamam(), kp.dosenen, kz.halka_yeri().snapped(Vector3.ONE * 0.01)])
	for n: Node in [kp, kz, is_]:
		n.queue_free()
	pl.camera.make_current()
	c.queue_free()

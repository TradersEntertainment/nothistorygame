extends Node3D
## Ortak parça denemesi (görüntüsüz): top doldururken yolda duran topçu çekiliyor mu; namluya yağ işi boş sahnede tek satırla bitiyor mu?
const TopIsi := preload("res://scripts/combat/top_isi.gd")
const KazikCak := preload("res://scripts/player/kazik_cak.gd")
const NamluYagi := preload("res://scripts/combat/namlu_yagi.gd")

func _uzak(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	return q.distance_to(Vector3(p.x, 0, p.z))


## Yürüyen kişi oyuncunun içinden geçmiyor mu (Stage._kay): tam üstünden geçen yol, dibinde biten yol, bilerek dibine gelen
func _icinden(player: Player) -> void:
	player.global_position = Vector3(40, 0.05, 40)
	player.camera.make_current()
	var p := Person.new({"coat": Color("7a3a2a"), "hat": "turban"})
	add_child(p)
	for d: Array in [["gecen", Vector3(37, 0, 40.02), Vector3(43, 0, 40.0), true], ["donen", Vector3(37, 0, 39.8), Vector3(40.0, 0, 43.0), true],
			["ustune", Vector3(37, 0, 40), Vector3(40.2, 0, 40.1), false], ["bilerek", Vector3(37, 0, 40), Vector3(40.4, 0, 40.0), true]]:
		player.frozen = d[3]
		p.global_position = d[1]
		await get_tree().process_frame
		var bit := [false]
		var git := func() -> void:
			await Stage.approach(p, d[2], 0.0, 2.2)
			bit[0] = true
		git.call()
		var en := INF
		var sicrama := 0.0
		var once := p.global_position
		while not bit[0]:
			await get_tree().process_frame
			en = minf(en, Vector2(p.global_position.x - player.global_position.x, p.global_position.z - player.global_position.z).length())
			sicrama = maxf(sicrama, once.distance_to(p.global_position) / maxf(get_process_delta_time(), 0.001))
			once = p.global_position
		print("ORD YOL %s en_yakin=%.2f en_hizli=%.1f son=%s" % [d[0], en, sicrama, p.global_position.snapped(Vector3.ONE * 0.01)])
	p.queue_free()


## Eldeki eşya konuşanın yüzünü örtünce el iniyor, söz bitince kalkıyor mu (ElOrtmez): sağda duran örtülür, ortada duran örtülmez;
## oyuncu eşyasını isterse el hemen döner
func _yuz(player: Player, hud: Hud) -> void:
	const ElOrtmez := preload("res://scripts/player/el_ortmez.gd")
	player.global_position = Vector3(-40, 0.05, 40)
	player.frozen = true
	player.face(player.global_position + Vector3(0, 1.6, -10))
	GameState.bag.clear()
	GameState.bag.append("tape")
	player.select_item(1)
	player.show_remote(true)
	for i in 60:
		await get_tree().process_frame
	var kam := player.camera
	var p := Person.new({"coat": Color("7a3a2a"), "hat": "turban"})
	add_child(p)
	var el: Vector3 = kam.global_transform.affine_inverse() * (player._held_model as Node3D).global_position
	for d: Array in [["orten", el.x / -el.z, false], ["ortada", 0.0, false], ["istek", el.x / -el.z, true]]:
		p.global_position = kam.global_position + (-kam.global_basis.z + kam.global_basis.x * float(d[1])) * 3.0
		p.global_position.y = kam.global_position.y - 1.6 + (el.y / -el.z) * 3.0 * (1.0 if d[0] != "ortada" else 0.0)
		await get_tree().process_frame
		hud.line_open = true
		ElOrtmez.bak(player, hud, p)
		var indi := 0.0
		var t := 0.0
		while t < 2.0:
			await get_tree().process_frame
			t += get_process_delta_time()
			if player._tuck_n > 0 and indi == 0.0:
				indi = t
			if d[2] and t > 1.2 and player.held == 1:
				player.select_item(0)
		var sozde: int = player._tuck_n
		hud.line_open = false
		for i in 400:
			await get_tree().process_frame
		print("ORD YUZ %s indi=%.2f sozun_sonunda=%d sonra=%d" % [d[0], indi, sozde, player._tuck_n])
	p.queue_free()


## İş görülünce, bakış aynı yerde kalsa da eski istem siliniyor mu (Player._istem_tazele); bölümün kendi yazdığı istem duruyor mu;
## iki eli dolu oyuncunun sağ eli E'ye basınca yükten ayrılıyor mu
func _istem(player: Player, hud: Hud) -> void:
	player.global_position = Vector3(-60, 0.05, 40)
	player.frozen = false
	player.show_remote(true)
	player.face(player.global_position + Vector3(0, 1.6, -10))
	var kutu := Props.interactable(self, "fici", Vector3(1.0, 2.4, 0.4), player.global_position + Vector3(0, 1.2, -1.4))
	var durum := {"dolu": false, "bas": 0, "kip": ""}
	var odak := func(id: String) -> void: hud.set_prompt("E: doldur" if id == "fici" and not durum["dolu"] else "")
	var bas := func(_id: String) -> void:
		durum["bas"] += 1
		durum["dolu"] = durum["kip"] != "acik"
		if durum["kip"] == "yazar":
			hud.set_prompt("E: iç")
	player.focus_changed.connect(odak)
	player.interacted.connect(bas)
	for kip: String in ["acik", "biter", "yazar"]:
		durum["dolu"] = false
		durum["kip"] = kip
		for i in 60:
			await get_tree().physics_frame
		player.odak_yenile()
		for i in 10:
			await get_tree().physics_frame
		var once := hud.prompt_text()
		player.hold_both(Vector3(-0.19, -0.36, -0.62), Vector3(0.16, -0.36, -0.62))
		for i in 60:
			await get_tree().process_frame
		var el := player.hand.position
		var ayri := 0.0
		var e := InputEventAction.new()
		e.action = "interact"
		e.pressed = true
		Input.parse_input_event(e)
		var t := 0.0
		while t < 1.2:
			await get_tree().process_frame
			t += get_process_delta_time()
			ayri = maxf(ayri, el.distance_to(player.hand.position))
		print("ORD ISTEM %s once='%s' sonra='%s' basildi=%d el_ayrildi=%.3f" % [kip, once, hud.prompt_text(), durum["bas"], ayri])
		player.release_both()
	player.focus_changed.disconnect(odak)
	player.interacted.disconnect(bas)
	kutu.queue_free()


func _ready() -> void:
	GameState.autotest = false
	var hud := Hud.new()
	add_child(hud)
	var player := Player.new()
	add_child(player)
	hud.set_fade(0.0)
	Props.solid(self, Vector3(200, 0.4, 200), Vector3(0, -0.2, 0), Color.WHITE)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Engine.time_scale = 2.0
	# Topçu barutla namlunun, usta yardımcısı tapayla namlunun tam arasında
	var top := TopIsi.kur(self, Vector3.ZERO, {"hedef": Vector3(0, 1, -40), "topcu": [
		{"yer": Vector3(-1.4, 0, 0.5), "bak": Vector3.ZERO, "renk": Color("6a4a3a"), "alet": "powder_ladle"},
		{"yer": Vector3(-3.4, 0, 3.4), "bak": Vector3.ZERO, "renk": Color("7a5232"), "alet": ""}]})
	player.global_position = Vector3(-4.6, 0.1, 5.0)
	player.frozen = true
	top.atis()
	await get_tree().process_frame
	var a: Vector3 = player.global_position
	var b: Vector3 = top.crew._spot()
	var k: Person = top.topcular[1]
	print("ORD YOL once kutu=%s hedef=%s uzak=%.2f" % [top._kutu, b.snapped(Vector3.ONE * 0.1), _uzak(k.global_position, a, b)])
	for i in 200:
		await get_tree().process_frame
	print("ORD YOL sonra uzak=%.2f cekiliyor=%s bakis=%.2f" % [_uzak(k.global_position, a, b), k.has_meta("cekiliyor"), k.global_basis.z.dot((-k.global_position).normalized())])
	top.queue_free()
	await get_tree().process_frame
	# Yağ işi
	var g := TopIsi.kucuk_top(self, Vector3(10, 0, 0))
	var y := NamluYagi.kur(self, g, {"kup": Vector3(-1.6, 0, 0.4), "kup_kur": true, "noktalar": [-0.6, 0.6], "sirt": Vector2(0.1, 0.9)})
	player.global_position = Vector3(8.8, 0.1, 0.4)
	player.frozen = false
	await get_tree().process_frame
	player.interacted.emit("nyagi_kup" + y._no)
	print("ORD YAG testi=%s hal=%s" % [is_instance_valid(y._testi), y._hal])
	var t := 0.0
	while y.suruyor() and t < 20.0:
		if y._hal == "dok":
			player.interacted.emit("nyagi_yer" + y._no)
		await get_tree().process_frame
		t += get_process_delta_time()
	print("ORD YAG bitti=%s dokulen=%d sn=%.1f donuk=%s el=%s" % [not y.suruyor(), y.dokulen, t, player.frozen, player.free_hold])
	# Kazık çakma: iyi vuruşlar (tokmak tepedeyken E)
	var kz := Node3D.new()
	add_child(kz)
	Props.cyl(kz, 0.06, 1.8, Vector3.ZERO, Color("6a4a2c"))
	kz.global_position = Vector3(20, 1.0, 0)
	player.global_position = Vector3(21.5, 0.1, 1.0)
	var bas := [false]
	var basan := func() -> void:
		while not bas[0]:
			await get_tree().create_timer(0.9, false).timeout
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
	basan.call()
	await KazikCak.cak(player, kz, 0.6)
	bas[0] = true
	print("ORD KAZIK y=%.2f egik=%.1f uzak=%.2f donuk=%s" % [kz.global_position.y, kz.rotation_degrees.z, Vector2(player.global_position.x - 20.0, player.global_position.z).length(), player.frozen])
	await _icinden(player)
	# Tokmak sehpası nişan bakışının dışına kayıyor mu (sehpa gözün 1,2 m önüne istendi)
	var t2 := TopIsi.kur(self, Vector3(0, 0, 80), {"hedef": Vector3(0, 1, 40), "topcu": [], "ekip": {"aim_back": 6.0, "aim_side": 2.0},
		"yerler": {"powder": Vector3(-2.2, 0, 1.8), "ball": Vector3(1.3, 0, 1.2), "wad": Vector3(2.4, 0, 1.8), "rammer": Vector3(-2.0, 0, 3.3)}})
	print("ORD SEHPA yer=%s (istenen (-2.0, 0, 3.3), x en cok -3.5)" % t2.top.to_local(t2.crew.supplies["rammer"]).snapped(Vector3.ONE * 0.01))
	await _istem(player, hud)
	await _yuz(player, hud)
	print("ORD BITTI")
	get_tree().quit()

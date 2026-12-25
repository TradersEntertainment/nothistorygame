extends Node
## Bölüm 7 mantık denemesi (bassiz.sh): iz/hologram/tanık replikleri, soğuk iz, fısıltı, gün batımı, 7b geçişi
var soz: Array = []
var ch: Node
var pl: Node
var hata := 0


## kapak.sh --tur içinden: açılmış bölüme takılır. Önce oyuncunun gözünden kareler, sonra hızlı mantık denemesi, en son gün batımı
func basla(bolum: Node, dal: String) -> void:
	ch = bolum
	pl = ch.player
	while ch.get("phase") != "free":
		await get_tree().process_frame
	GameState.flags["fez"] = dal == "b"
	GameState.flags.erase("kaftan_src")
	GameState.flags.erase("leblebi_given")
	GameState.flags["shown"] = {}
	print("A7 basladi ", Time.get_ticks_msec() / 1000)
	if dal == "a":
		await _kare_a()
	else:
		await _kare_b()
	ch.hud.line_shown.connect(func(k: String) -> void: soz.append(k))
	GameState.autotest = true
	GameState.autotest_variant = "deneme"
	while ch.hud.chain_busy():
		await get_tree().process_frame
	if dal == "a":
		await _a()
	else:
		await _b()
	print("A7 SONUC hata=", hata)
	get_tree().quit()


func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/7k_%s.jpg" % ad, 0.92)
	print("A7 kare ", ad)


func _sn(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _yerles(p: Vector3, bak: Vector3) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = p
	pl.face(bak)
	await _sn(0.6)


func _holo_kare(loc: String, ad: String, kay: Vector3) -> void:
	var n: Vector3 = (ch._traces[loc]["node"] as Node3D).global_position
	ch._busy = true
	pl.frozen = true
	await _yerles(n + kay, n)
	ch._holo(loc)
	await _sn(1.8)
	await _kare(ad)
	await _sn(1.2)
	await _kare(ad + "2")
	while ch.get_children().any(func(k: Node) -> bool: return k.has_meta("hologram")):
		await get_tree().process_frame
	ch._busy = false
	pl.frozen = false


func _kare_a() -> void:
	var n: Vector3 = (ch._traces["kitchen"]["node"] as Node3D).global_position
	await _yerles(n + Vector3(0.9, 0.05, 1.0), n)
	await _kare("a_kase")
	await _holo_kare("kitchen", "a_bulasik", Vector3(1.6, 0.05, 1.9))
	ch._takas = true
	GameState.flags["fez"] = true
	await _holo_kare("kitchen", "a_takas", Vector3(1.6, 0.05, 1.9))
	ch._takas = false
	GameState.flags["fez"] = false
	GameState.flags["leblebi_given"] = true
	await _holo_kare("kitchen", "a_onluk", Vector3(1.6, 0.05, 1.9))
	GameState.flags.erase("leblebi_given")
	n = (ch._traces["otag"]["node"] as Node3D).global_position
	await _yerles(n + Vector3(0.6, 0.05, 0.8), n)
	await _kare("a_puskul")
	n = (ch._traces["tent"]["node"] as Node3D).global_position
	await _yerles(n + Vector3(0.7, 0.05, 0.9), n)
	await _kare("a_cadir_once")
	await ch._sogut(ch._traces["tent"]["node"])
	await _sn(0.2)
	await _kare("a_cadir_tuy")
	await _yerles(ch.door.global_position + Vector3(1.4, 0.05, -1.3), Vector3(0, 3.0, -30.0))
	await _kare("a_saat12")
	ch._hour = 16.0
	ch._spend(0.5)
	await _sn(1.6)
	await _kare("a_saat1630")


## Önlüklü hologram (mutfak yolu) şehirde de çekilebilir: kendi zemininde, oyuncunun 1,7 m önünde
func _onluk_kare() -> void:
	for i in 2:
		var h := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "skin": Color("e6ad88"),
			"hat": ["none", "fez"][i], "apron": Color("e8e2d4")})
		h.position = pl.global_position + pl.global_transform.basis * Vector3(-0.5 + i, -0.05, -1.7)
		ch.add_child(h)
		await get_tree().process_frame
		ch._holo_boya(h)
		h.rotation.y = pl.rotation.y + [0.9, -0.5][i]
		h.emote("stir_cup")
	pl.face(pl.global_position + pl.global_transform.basis * Vector3(0, 1.0, -1.7))
	await _sn(0.8)
	await _kare("b_onluk")
	await _sn(1.0)
	await _kare("b_onluk2")
	for k in ch.get_children():
		if k.has_meta("hologram"):
			k.queue_free()
	await _sn(0.2)


func _kare_b() -> void:
	await _onluk_kare()
	var c := ByzCity.CELL_START
	await _yerles(c + Vector3(4.6, 0.05, 1.0), c + Vector3(0, 1.0, 0))
	await _kare("b_hucre")
	await _yerles(c + Vector3(3.2, 0.05, -0.4), c + Vector3(0, 1.0, 0))
	await _kare("b_hucre_yakin")
	await _holo_kare("cell", "b_holo", Vector3(1.5, 0.05, 0.6))
	await _yerles(ch.city.ic_global(Vector3(15.5, 0.05, -14.3)), ch.city.ic_global(Vector3(40.0, 1.6, -14.3)))
	await _kare("b_gecis_ic")
	ch._on_interact("gecis:sur")
	while ch._busy:
		await get_tree().process_frame
	await _sn(0.4)
	await _kare("b_varis_sur")
	await _yerles(ch.city.sur_global(Vector3(19.4, 0.05, -14.0)), ch.city.sur_global(Vector3(10.0, 1.6, -14.0)))
	await _kare("b_gecis_sur")
	ch._on_interact("gecis:ic")
	while ch._busy:
		await get_tree().process_frame
	await _sn(0.4)
	await _kare("b_varis_ic")
	ch._hour = 16.0
	ch._spend(0.5)
	await _sn(1.6)
	await _kare("b_saat1630")


func _bak(ad: String, olan: Variant, olmasi: Variant) -> void:
	var ok := str(olan) == str(olmasi)
	if not ok:
		hata += 1
	print("A7 %s %s: %s%s" % ["TAMAM" if ok else "YANLIS", ad, olan, "" if ok else "  (beklenen %s)" % olmasi])


func _tara(loc: String) -> Array:
	soz.clear()
	ch._hour = 12.0
	ch._scanned.erase(loc)
	ch._traces[loc]["kind"] = ch._iz_turu(loc)
	pl.global_position = (ch._traces[loc]["node"] as Node3D).global_position + Vector3(1.4, 0.05, 1.2)
	await ch._scan(loc)
	return soz.filter(func(k: String) -> bool: return k.begins_with("D7_"))


func _konus(npc: String) -> Array:
	soz.clear()
	ch._hour = 12.0
	ch._talked.erase(npc)
	await ch._talk(npc)
	return soz.duplicate()


func _a() -> void:
	# 4a.3, eşya gösterilmedi
	_bak("bulasik gorunus", ch._trace_look("kitchen"), "dish")
	_bak("bulasik tarama", await _tara("kitchen"), ["D7_N_HOT"])
	soz.clear()
	await ch._found("kitchen")
	_bak("bulasik uzaktan", soz, ["D7_N_FOUND_NOFEZ", "D7_N_FOUND2"])
	# leblebi
	GameState.flags["leblebi_given"] = true
	GameState.flags["shown"] = {"kadri": ["chickpeas"]}
	_bak("leblebi tarama", await _tara("kitchen"), ["D7_N_TRACE_KITCHEN", "D7_N_HOLO_KITCHEN", "D7_N_HOT"])
	_bak("leblebi kadri", await _konus("kadri"), ["D7_KADRI_HELLO", "D7_N_KADRI_ASK", "D7_KADRI_PROTECT", "D7_N_KADRI_FEZ"])
	# termos takası
	GameState.flags.erase("leblebi_given")
	GameState.flags["shown"] = {"kadri": ["thermos"]}
	GameState.flags["fez"] = true
	ch._takas = true
	_bak("takas gorunus", ch._trace_look("kitchen"), "tea")
	_bak("takas tarama", await _tara("kitchen"), ["D7_N_HOT"])
	_bak("takas kadri", await _konus("kadri"), ["D7_KADRI_HELLO", "D7_N_KADRI_ASK", "D7_KADRI_SAW_THERMOS"])
	soz.clear()
	await ch._found("kitchen")
	_bak("takas uzaktan", soz, ["D7_N_FOUND", "D7_T_FAR_Y", "D7_N_FOUND2"])
	# başka yol: Kadri'ye çakmak gösterilmiş, Lütfi'ye uğranmamış
	ch._takas = false
	ch._route = "C"
	ch._truth = "artillery"
	GameState.chapter_outcomes[4] = "4a.1"
	GameState.flags["shown"] = {"kadri": ["lighter"], "urban": ["phone"]}
	_bak("cakmak ilik", await _tara("kitchen"), ["D7_N_TRACE_KITCHEN_FIRE", "D7_N_WARM"])
	_bak("cakmak kadri", await _konus("kadri"), ["D7_KADRI_HELLO", "D7_N_KADRI_ASK", "D7_KADRI_SAW_FIRE"])
	_bak("telefon top", await _tara("artillery"), ["D7_N_TRACE_ARTILLERY_PHONE", "D7_N_HOLO_ARTILLERY_PHONE", "D7_N_HOT"])
	_bak("ugranmamis cadir", await _tara("tent"), ["D7_N_COLD"])
	var cn: Node3D = ch._traces["tent"]["node"]
	await get_tree().process_frame
	_bak("soguk esya kalkti", cn.get_node_or_null("Esya") == null, true)
	_bak("pazar keci yok", await _tara("market"), ["D7_N_WARM"])
	GameState.flags["goat_caught"] = true
	_bak("pazar keci var", await _tara("market"), ["D7_N_TRACE_MARKET", "D7_N_WARM"])
	# fısıltı
	ch._talked.clear()
	ch._eaves.clear()
	ch._on_eavesdrop(ch.hasan)
	_bak("fisilti dost degil", ch._eaves.has("guards"), false)
	GameState.chapter_outcomes[4] = "4a.2"
	ch._on_eavesdrop(ch.hasan)
	_bak("fisilti dost", ch._eaves.has("guards"), true)
	await _batis(Vector3(1.5, 12.0, 14.0))


func _b() -> void:
	var m: Person = ch._mahkum
	_bak("mahkum hucrede", ch._mahkum != null and m.is_inside_tree() and m.global_position.distance_to(ByzCity.CELL_START) < 2.0, true)
	_bak("mahkum tanik degil", m.is_in_group("persons"), false)
	var yer: Array = [Vector3.ZERO]
	var bul := func(n: Node) -> void:
		if n is Person:
			await get_tree().process_frame
			if is_instance_valid(n):
				yer[0] = (n as Person).position
	ch.child_entered_tree.connect(bul)
	_bak("hucre tarama", await _tara("cell"), ["D7_N_TRACE_CELL", "D7_N_HOLO_CELL", "D7_N_HOT"])
	ch.child_entered_tree.disconnect(bul)
	_bak("hologram parmaklik ardinda", (yer[0] as Vector3).x < ByzCity.CELL_START.x + 2.0 and (yer[0] as Vector3).x > ByzCity.CELL_START.x, true)
	_bak("ugranmamis sur", await _tara("walls"), ["D7_N_COLD"])
	ch._on_eavesdrop(ch.city.niko)
	_bak("niko dost degil", ch._eaves.has("niko"), false)
	# geçiş: E ile, oyuncunun kullandığı yoldan
	ch._hour = 12.0
	pl.global_position = ch.city.ic_global(Vector3(15.5, 0.05, -14.3))
	for i in 20:
		await get_tree().physics_frame
	_bak("gecis odagi", pl.focus_id, "gecis:sur")
	print("A7 istem: ", ch.hud._prompt.text)
	pl.interacted.emit("gecis:sur")
	while ch._busy:
		await get_tree().process_frame
	for i in 30:
		await get_tree().physics_frame
	var y: Vector3 = ch.city.to_local(pl.global_position)
	print("A7 varis sur: ", y, " saat ", ch._hour)
	_bak("surda", y.distance_to(Vector3(21.9, y.y, -15.4)) < 1.0 and absf(y.y) < 1.0, true)
	_bak("sur varis odagi bos", pl.zone_focus, "")
	pl.global_position = ch.city.sur_global(Vector3(19.4, 0.05, -14.0))
	for i in 20:
		await get_tree().physics_frame
	_bak("donus odagi", pl.focus_id, "gecis:ic")
	pl.interacted.emit("gecis:ic")
	while ch._busy:
		await get_tree().process_frame
	for i in 30:
		await get_tree().physics_frame
	y = ch.city.saray_kok.to_local(pl.global_position)
	print("A7 varis ic: ", y)
	_bak("icte", y.distance_to(Vector3(12.6, y.y, -14.3)) < 1.0 and absf(y.y) < 1.0, true)
	_bak("saat harcanmadi", ch._hour, 12.0)
	await _batis(ch.city.sur_global(Vector3(24.0, 6.0, -12.0)))


## 16:30'da uzakta ve havada iken yarım saat harcanır: söz kapıda, batan güneşe bakarken; rapor daktilonun başında gelmeli
func _batis(yer: Vector3) -> void:
	GameState.autotest = false
	ch._hour = 16.5
	pl.global_position = yer
	if pl.powers:
		pl.powers.set_flying(true)
	soz.clear()
	ch._spend(0.5)
	while not "D7_N_SUNSET" in soz:
		await get_tree().process_frame
	await _sn(1.0)
	var harf := "a" if ch.day else "b"
	await _kare(harf + "_gunbatimi")
	while not "D7_N_REPORT" in soz:
		await get_tree().process_frame
	_bak("rapor kapida", pl.global_position.distance_to(ch.door.global_position + Vector3(1.4, 0.05, -1.3)) < 0.6 and not pl.powers.flying, true)
	var g: DirectionalLight3D = ch.day._sun if ch.day else ch.city._sun
	_bak("gunes alcak", g.rotation_degrees.x > -12.0, true)
	await _sn(1.2)
	await _kare(harf + "_daktilo")

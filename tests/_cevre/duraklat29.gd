extends Node
## Geçici: Bölüm 29'da duraklatma menüsü açıkken yardım dönüşü ve ateş beklemesi (eski / yeni betik)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	Engine.time_scale = 3.0
	for ad in ["eski", "yeni"]:
		await _dene(ad)
	print("D29 BITTI ", Time.get_ticks_msec())
	get_tree().quit()


func _bekle(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _menu(s: float) -> void:
	get_tree().paused = true
	await _bekle(s)
	get_tree().paused = false


func _dene(ad: String) -> void:
	var src := FileAccess.get_file_as_string("D:/oyun_gecici/duraklat29/%s.txt" % ad).replace("\r\n", "\n")
	src = src.replace("await hud.say(", "await _sus(").replace("\telse:\n\t\t_run()\n", "\telse:\n\t\tpass\n").replace("const FIRE_TIME := 45.0", "const FIRE_TIME := 0.5")
	src += "\n\nfunc _sus(_a, _b = null) -> void:\n\tawait get_tree().process_frame\n"
	var sc := GDScript.new()
	sc.source_code = src
	print("D29 ", ad, " derleme=", sc.reload(), " ", Time.get_ticks_msec())
	var ch = sc.new()
	ch.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ch)
	await _bekle(1.0)
	# A: yardıma gelen iki taşçı
	ch.phase = "duel"
	var yardim: Array = ch._yardim_cagir(0.0)
	var m := Melee.of(ch, null, ch.player, "spathion")
	for p in yardim:
		m._raise(p, m._make_risen(p, 0, 0.4))
	await _bekle(8.0)
	for r: Dictionary in m._risen:
		if is_instance_valid(r["d"]):
			r["d"].global_position = ch._deck(Vector3(0.8, 0.05, 3.5))
	ch.phase = "duel_son"
	m.stand_down()
	for p in yardim:
		ch._yardim_bitti(p)
	await _bekle(0.4)
	print("D29 ", ad, " A menu oncesi gorunur=", yardim.map(func(p): return p.visible))
	await _menu(12.0)
	var atti := {}
	var t := 0.0
	while t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		for p in yardim:
			if ch._taslar.has(p):
				atti[p] = true
	print("D29 ", ad, " A sonuc gorunur=", yardim.map(func(p): return p.visible), " yardim_isareti=", yardim.map(func(p): return p.has_meta("yardim")),
		" yeniden_tas_alan=", atti.size(), "/", yardim.size())
	# B: sönmeyen ateşler, söz hemen geçilmiş
	for menu in [true, false]:
		var son := {}
		var is_ := func():
			await ch._fire_phase()
			son["yanan"] = ch._yanan
		is_.call()
		var g := 0.0
		while ch._yanan <= 0 and g < 40.0:
			await get_tree().process_frame
			g += get_process_delta_time()
		var bas: int = ch._yanan
		await _bekle(0.3)
		if menu:
			await _menu(8.0)
		g = 0.0
		while not son.has("yanan") and g < 20.0:
			await get_tree().process_frame
			g += get_process_delta_time()
		print("D29 ", ad, " B menu=", menu, " bas=", bas, " bolum gecince yanan=", son.get("yanan", "DONMEDI"), " oyun_suresi=", snappedf(g + 0.3, 0.1))
		await _bekle(8.0)
	ch.queue_free()
	await _bekle(0.3)

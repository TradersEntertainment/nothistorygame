extends Node
## bassiz: sıradaki ayak üstü sözler duraklatmada kaybolmuyor mu, kaftan 2026'da dolapta mı
var hud
var gorulen: Array = []

func _bekle(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().process_frame

func _dur(s: float) -> void:
	get_tree().paused = true
	Audio.hold(true)
	print("DS duraklatildi playing=%s stream_paused=%s" % [hud._voice.playing, hud._voice.stream_paused])
	await _bekle(s)
	get_tree().paused = false
	Audio.hold(false)
	print("DS devam playing=%s" % hud._voice.playing)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	GameState.settings["voice_speed"] = 1.8
	var b = load("res://tests/_cevre/ds33_bolum.gd").new()
	hud = Hud.new()
	add_child(hud)
	b.hud = hud
	add_child(b)
	hud.line_shown.connect(func(k: String):
		gorulen.append("%s%s" % [k, "(DURAKLIYKEN)" if get_tree().paused else ""])
		print("DS soz %s t=%d duraklatildi=%s" % [k, Time.get_ticks_msec(), get_tree().paused]))
	await _bekle(1.0)
	# 1. sıra
	b.phase = "warn"
	b._sirayla([["SPK_FIRUZ", "D33O_FZ_SHIP", 3.0], ["SPK_RIZZO", "D33O_RZ_01", 3.5], ["SPK_FIRUZ", "D33O_FZ_WARN", 4.0], ["SPK_TOLGA", "D33O_T_WARN", 4.0]], ["warn"], true)
	await _bekle(1.0)
	await _dur(2.0)
	await _bekle(1.86)      # ilk sözün bitişine denk gelen ikinci duraklatma
	await _dur(1.0)
	var t := Time.get_ticks_msec()
	while gorulen.size() < 4 and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	b.phase = ""
	await _bekle(3.5)
	print("DS SIRA %s" % [gorulen])
	gorulen.clear()
	# 2. çalan sözün ardında bekleyen tek söz
	hud.bark("SPK_FIRUZ", "D33O_FZ_SHIP", 3.0)
	hud.bark("SPK_RIZZO", "D33O_RZ_01", 3.0)
	await _bekle(1.0)
	await _dur(1.5)
	t = Time.get_ticks_msec()
	while gorulen.size() < 2 and Time.get_ticks_msec() - t < 20000:
		await get_tree().process_frame
	print("DS KUYRUK %s" % [gorulen])
	# 3. kaftan: fes bayrağı açık/kapalı × 1453, 2026
	GameState.flags["has_kaftan"] = true
	var k: Array = []
	for dolap: bool in [false, true]:
		for fes: bool in [true, false]:
			GameState.flags["fez"] = fes
			if "kilik_dolapta" in hud:
				hud.kilik_dolapta = dolap
			hud.set_fez(fes and not dolap)
			k.append(PortraitLooks.look("SPK_TOLGA")["p"].has("robe"))
	print("DS KAFTAN %s (beklenen [true, true, false, false])" % [k])
	get_tree().quit()

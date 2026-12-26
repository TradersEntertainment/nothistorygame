extends Node3D
## Ayak üstü söz kapısı bölümsüz sahnede açılıp kapanıyor mu (32o filminde 280 sn tıkalı kalmıştı):
##   PACE=1 bassiz.sh res://tests/_cevre/savas_bark_dene.tscn --autotest=x
var hud: Hud


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	var pl := Player.new()
	add_child(pl)
	await get_tree().create_timer(0.5).timeout
	print("BARK pace=%s autotest=%s fast=%s" % [GameState.pace, GameState.autotest, hud._fast()])
	load("res://tests/_cevre/savas_soz_izle.gd").new().kos(self, pl)
	await hud.soz_akisi([["SPK_TOLGA", "D32O_T_01"]], {"is": true})
	var bas := Time.get_ticks_msec()
	var enuzun := 0.0
	for k: String in ["AZ_SAFE", "AZ_VOLLEY", "AZ_SAFE", "AZ_B3", "AZ_GREEKFIRE", "AZ_FIRE_LOST", "AZ_VOLLEY", "AZ_SAFE"]:
		var t0 := Time.get_ticks_msec()
		hud.bark("SPK_AZAP", "D32O_" + k, 2.5)
		await get_tree().create_timer(1.0).timeout
		while hud._bark_busy and hud._voice.playing and Time.get_ticks_msec() - t0 < 25000:
			await get_tree().process_frame
		var sn := (Time.get_ticks_msec() - t0) / 1000.0
		enuzun = maxf(enuzun, sn)
		print("BARK %s kapali=%.1f sn ses=%.1f" % [k, sn, hud._voice.stream.get_length() if hud._voice.stream else 0.0])
	print("BARK DENE %s en_uzun=%.1f toplam=%.1f" % ["PASS" if enuzun < 12.0 else "FAIL", enuzun, (Time.get_ticks_msec() - bas) / 1000.0])
	get_tree().quit()

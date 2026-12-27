extends Node
## 41o açılışı, sözler geçilmeden: oyuncu ovadan yürür, halkaya girer, kılıcı alır. Hedefin ne zaman yazılıp silindiği ve işsiz geçen süre (başsız)

func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var ch = load("res://scenes/chapter41o.tscn").instantiate()
	get_tree().root.add_child(ch)
	Engine.time_scale = 3.0
	while not is_instance_valid(ch.player) or ch.player.frozen:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	var pl = ch.player
	print("G41 basladi gercek=%.0f turgut=%s" % [Time.get_ticks_msec() / 1000.0, ch.yard.to_local(ch.turgut.global_position).snapped(Vector3.ONE * 0.1)])
	# Yol açık mı: gövde itilerek yürür
	var bas: Vector3 = pl.global_position
	var uc: Vector3 = ch.yard.at(Vector3(0.6, 0, 9.0))
	var n := 0
	for i in 900:
		await get_tree().physics_frame
		var g: Vector3 = uc - pl.global_position
		g.y = 0.0
		if g.length() < 0.6:
			break
		pl.velocity = g.normalized() * 12.0 + Vector3.DOWN * 4.0
		pl.move_and_slide()
		n = i
	print("G41 YOL adim=%d kalan=%.1f" % [n, pl.global_position.distance_to(uc)])
	pl.global_position = bas
	pl.velocity = Vector3.ZERO
	var t := 0.0
	var son := "?"
	var soz := ""
	var bos := 0.0
	var en_bos := 0.0
	while t < 85.0 and ch.phase in ["walk", "", "intro"]:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var h := str(ch.hud._hedef_ham)
		if h != son:
			print("G41 %.1f HEDEF '%s' (oyuncu yerel %s)" % [t, h, ch.yard.to_local(pl.global_position).snapped(Vector3.ONE * 0.1)])
			son = h
		var a := str(ch.hud.simdiki.get("anahtar", "")) if ch.hud.line_open else ""
		if a != soz:
			print("G41 %.1f SOZ %s hizir=%s" % [t, a, ch.yard.to_local(ch.hizir.global_position).snapped(Vector3.ONE * 0.1)])
			soz = a
		bos = bos + dt if h == "" else 0.0
		en_bos = maxf(en_bos, bos)
		# Hedefe yürür (3,3 m/sn), iki metre kala durur; kılıç uzatılınca alır
		if not pl.frozen and h != "":
			var yer = ch.yard.at(ch.MEYDAN_YOLU[3])
			if ch.phase == "walk" and not ch._isi_basladi:      # Turgut'un yanında yürür
				yer = ch.turgut.global_position
			if ch.drill._kilic_kutu != null and is_instance_valid(ch.drill._kilic_kutu):
				yer = ch.hizir.global_position
				if pl.global_position.distance_to(yer) < 2.3:
					ch.drill._kilic_e("talim_kilic")
			elif t < 30.0 and ch.turgut.global_position.distance_to(pl.global_position) > 4.4 and h == tr("UI_OBJ_TALIM_HOCA_O"):
				yer = ch.turgut.global_position
			elif ch._kukla_hazir:
				yer = ch.yard.at(TrainingYard.DRILL_AT)
			var y: Vector3 = yer - pl.global_position
			y.y = 0.0
			if y.length() > (0.6 if ch._kukla_hazir else 1.6):
				pl.global_position += y.normalized() * 3.3 * dt
	print("G41 BITTI t=%.1f evre=%s en_uzun_hedefsiz=%.1f kilic=%s" % [t, ch.phase, en_bos, ch.drill.kilic_elde])
	get_tree().quit()

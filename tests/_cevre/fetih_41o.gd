extends Node
## 41o merdiven dersi, gerçek tuşlarla: torbalar söz sürerken iniyor mu, tepede ne kadar bekleniyor, eller nerede (başsız)

func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var ch = load("res://scenes/chapter41o.tscn").instantiate()
	get_tree().root.add_child(ch)
	Engine.time_scale = 3.0
	var t := 0.0
	while (not is_instance_valid(ch.player) or ch.player.frozen) and t < 90.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0
	var pl = ch.player
	print("D41 acilis %.0f evre=%s gercek=%.0f" % [t, ch.phase, Time.get_ticks_msec() / 1000.0])
	# Bölümün kendi akışı Turgut'a yaklaşmayı bekler: onu uzağa alıp derse başka bir hoca verilir
	var hoca := Person.new(ch.TURGUT_LOOK)
	ch.add_child(hoca)
	hoca.global_position = ch.yard.at(Vector3(1.5, 0, 3.0))
	hoca.set_meta("spk", "SPK_AZAPBASI")
	ch.turgut.global_position += Vector3(60, 0, 60)
	ch.turgut = hoca
	ch.drill.teacher = hoca
	ch.hud.zincir_birak()
	# Baştaki yürüyüş yolu açık mı: oyuncunun gövdesi başlangıçtan halkanın ağzına itilir
	var bas: Vector3 = ch.yard.at(ch.BASLANGIC)
	var son_yer: Vector3 = ch.yard.at(Vector3(0.6, 0, 9.0))
	pl.velocity = Vector3.ZERO
	var adim := 0
	pl.global_position = Vector3(bas.x, bas.y + 0.6, bas.z)
	for i in 1200:
		await get_tree().physics_frame
		var y: Vector3 = son_yer - pl.global_position
		y.y = 0.0
		if y.length() < 0.6:
			break
		pl.velocity = y.normalized() * 6.0 + Vector3.DOWN * 3.0
		pl.move_and_slide()
		adim = i
	print("D41 YOL adim=%d kalan=%.1f yer=%s carpma=%d" % [adim, pl.global_position.distance_to(son_yer), pl.global_position, pl.get_slide_collision_count()])
	ch.hud.zincir_birak()
	pl.global_position = ch.yard.at(ch.yard.ladder_foot() + Vector3(0, 0.05, 3.0))
	var bitti := [false]
	var ders := func() -> void:
		await ch._ladder_drill()
		bitti[0] = true
	ders.call()
	t = 0.0
	var son := -1.0
	var ust := 0.0
	while not ch._tepede() and t < 60.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		pl.face(ch.yard.ladder.point_at(2.4 if pl.ladder == null else clampf(pl._ladder_t + 2.0, 0.0, 4.9)))
		if ch._bag_falling or ch._water in ["warn", "pour"]:
			Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
			if pl.ladder != null and pl._ladder_t >= ch.SU_SINIR - 0.05 and not ch._water_done:
				ust += dt      # W basılı, çıkış yok
		if ch._water != "":
			Input.action_press("move_left")
		else:
			Input.action_release("move_left")
		if t - son >= 0.5:
			son = t
			print("D41 t=%.1f merd=%s yuk=%.2f torba=%d/%d dusen=%s su=%s el=%s/%s soz='%s'" % [t, pl.ladder != null, pl._ladder_t, ch.bag_hits, ch.bags, ch._bag_falling, ch._water,
				pl._both_l.snapped(Vector3.ONE * 0.01) if pl._both_l != Vector3.INF else "-", pl._both_r.snapped(Vector3.ONE * 0.01) if pl._both_r != Vector3.INF else "-",
				str(ch.hud.get("_sub_text").text).left(28) if ch.hud.line_open else ""])
	Input.action_release("move_forward")
	Input.action_release("move_left")
	print("D41 BITTI t=%.1f tepede=%s bos_bekleme=%.1f torba=%d su_isabet=%d gercek=%.0f" % [t, ch._tepede(), ust, ch.bags, ch.water_hits, Time.get_ticks_msec() / 1000.0])
	# Dönüş: Hızır'ın ÖNÜNDE duran oyuncu için ders biter mi
	var on: Vector3 = ch.hizir.global_position + ch.hizir.global_basis.z * 2.2
	pl.ladder = null
	pl.global_position = Vector3(on.x, ch.hizir.global_position.y + 0.05, on.z)
	t = 0.0
	while not bitti[0] and t < 25.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	print("D41 DONUS bitti=%s t=%.1f hedef='%s'" % [bitti[0], t, ch.hud._hedef_ham])
	get_tree().quit()

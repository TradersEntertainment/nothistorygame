extends "res://tests/_cevre/savas_20o_d.gd"
## Savaş ekibi: 20o ikinci bakış: duvar parçasının rengi, kızıl halka, sıcak namlu, çatlak; gece tüfek (gerçek nişan ve atış),
## koşu, tepedeki dövüş, dönüş.   load("res://tests/_cevre/savas_20o_e.gd").new().kos(ch, pl)

func kos(c: Node, p: Player) -> void:
	ch = c
	pl = p
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _s(7.0)
	pl.frozen = false
	var g: Vector3 = ch.gun.position
	var kam := Camera3D.new()
	kam.fov = 58.0
	ch.add_child(kam)
	kam.global_position = Vector3(5.0, 6.5, 41.0)
	kam.look_at(Vector3(0, 4.0, 15.0))
	kam.make_current()
	await _s(0.4)
	await _al("saglam yakindan")
	ch.yikim.ilerle(Vector3(0.4, 4.0, 16.8))
	await _s(3.5)
	await _al("asama 1")
	pl.camera.make_current()
	pl.global_position = g + Vector3(3.4, 0.05, -1.0)
	pl.face(g + Vector3(1.0, 1.4, -8.0))
	ch.karsi.ates()
	for k in 3:
		await _s([0.4, 0.9, 0.9][k])
		await _al("halka %d" % k)
	await _s(2.5)
	ch._cool_step(true)
	pl.global_position = g + Vector3(3.6, 0.05, 1.6)
	pl.face(g + Vector3(0.0, 1.7, -3.4))
	await _s(0.8)
	await _al("sicak")
	await _s(12.6)
	for k in 3:
		await _s(0.4)
		await _al("catlak %d" % k)
	await _sayfa("e1")
	await _soz_gec()
	ch.gun_crew.end()
	ch.drill.stop()
	ch.hits = 3
	ch._outcome = "20O.1"
	for i in 2:
		ch.yikim.ilerle(Vector3(0.4, 4.0, 16.8))
	ch.yikim.gece(8.0)
	ch.SavasAlani.rampa(ch.walls)
	var bitti := [false]
	(func() -> void:
		await ch._assault()
		bitti[0] = true).call()
	var t := 0.0
	var son := -9.0
	var vur := 0.0
	var atis := 0.0
	var sayfa := 2
	while t < 190.0 and not bitti[0]:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		pl.hp = maxf(pl.hp, 70.0)
		if ch.hud.is_faded():
			continue
		var tufek: Array = ch.get_children().filter(func(c2: Node) -> bool: return c2 is Handgun)
		if not tufek.is_empty():
			atis += dt
			var gn: Handgun = tufek[0]
			var hs: Array = gn.alive_targets().filter(func(n: Node3D) -> bool: return n.visible)
			if atis > 3.0 and not hs.is_empty():
				Input.action_press("gun_aim")
				pl.face((hs[0] as Node3D).global_position + Vector3(0, 1.35, 0))
				if atis > 5.2:
					await _al("nisan %d hp=%.0f" % [gn.shots, pl.hp])
					gn.loaded = true
					gn._fire()
					await _s(0.7)
					await _al("atis %d isabet=%d" % [gn.shots, gn.hits])
					Input.action_release("gun_aim")
					atis = 0.5
		else:
			_yuru(dt)
			vur -= dt
			var r: Array = ch.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Duelist and (n as Duelist).team == 1 and (n as Duelist).alive()) if vur <= 0.0 else []
			if not r.is_empty():
				vur = 2.2
				r.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(pl.global_position) < b.global_position.distance_to(pl.global_position))
				if (r[0] as Node3D).global_position.distance_to(pl.global_position) < 2.8:
					(r[0] as Duelist).take_swing(randi() % 4, 45.0, pl.global_position)
		var ara: float = {"assault": 2.4, "rush": 1.7, "geri": 1.7}.get(String(ch.phase), 3.0)
		if t - son > ara and (tufek.is_empty() or atis < 0.1):
			son = t
			await _al("%s t=%.0f %s" % [ch.phase, t, pl.global_position.snapped(Vector3.ONE * 0.1)])
			if kl.size() >= 15:
				await _sayfa("e%d" % sayfa)
				sayfa += 1
	print("S20D bitti=%s hp=%.0f hits=%d tasidi=%s" % [bitti[0], pl.hp, ch.gun_hits, ch.tasidi])
	await _sayfa("e%d" % sayfa)
	get_tree().quit()


func _soz_gec() -> void:
	ch.hud.cut_voice()
	while ch.hud.line_open or ch.hud.is_choosing():
		Input.action_press("interact")
		await _s(0.1)
		Input.action_release("interact")
		await _s(0.3)

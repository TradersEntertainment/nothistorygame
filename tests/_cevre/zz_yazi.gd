extends Node
## Geçici: 33o ve 34o'da ekrandaki yazı ile bölümün saydığı sonuç aynı mı
var ch: Node
func _bekle(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
func _at(c, nisan: Vector3) -> void:
	c.begin()
	c._marker.visible = false
	c.state = "aim"
	var esk: Callable = c.target
	c.target = func() -> Vector3: return nisan
	c._solve_aim()
	c._apply_aim()
	c._solve_aim()
	c._apply_aim()
	c.target = esk
	c._fire()
	for i in 4000:
		if c.state != "fly":
			break
		await get_tree().process_frame
func _ready() -> void:
	var b: String = OS.get_cmdline_user_args()[0].trim_prefix("--b=")
	ch = load("res://scenes/chapter%s.tscn" % b).instantiate()
	var sc := GDScript.new()
	sc.source_code = "extends \"res://scripts/chapter%s.gd\"\nfunc _run() -> void:\n\tpass\n" % b
	sc.reload()
	ch.set_script(sc)
	get_tree().root.add_child.call_deferred(ch)
	await _bekle(3.0)
	print("DEN hazir ", b, " ", Time.get_ticks_msec())
	ch.phase = "deneme"
	ch.player.frozen = true
	if b == "33o":
		var Z: float = ch.SHIP_Z
		ch.rizzo = SeaBattle.carrack(ch, Vector3(-105.0, 0, Z), -PI * 0.5, 8, 3302)
		ch._ship_moving = true
		for l: Array in [[true, [[0, 0], [-9, 0], [-9, 20], [8, 6], [8, 24], [0, 24], [15, 0], [-17, 2], [0, -16], [0, 75]]], [false, [[0, 0], [-5, 2], [7, 0], [0, 16], [-14, 0], [0, -14], [-50, 0]]]]:
			ch._setup_crew(ch.level.big_gun if l[0] else ch.level.small_gun, l[0])
			var c = ch.crew
			c.before_fire = Callable()
			await _bekle(0.3)
			for o: Array in l[1]:
				ch.rizzo.global_position.x = -105.0
				var m: Vector3 = ch.rizzo.global_position if l[0] else ch._ring_pos()
				await _at(c, Vector3(m.x + 1.8 * 2.8 + o[0], 0, Z + o[1]))
				var r: Vector3 = ch.rizzo.global_position if l[0] else ch._ring_pos()
				var d: Vector3 = c.last_impact - r
				print("DEN %s istenen=%s dustugu dx=%.1f y=%.1f dz=%.1f uzak=%.1f counted=%s yazi='%s' yon=%s" % ["BUYUK" if l[0] else "UYARI", o, d.x, c.last_impact.y, d.z, Vector2(d.x, d.z).length(), c.counted, c.feedback, c.miss_dir])
				await _bekle(0.7)
	else:
		for i in ch.level.clay.size():
			ch.level.break_clay(i)
		await ch._onto_sled()
		ch._test_shot()
		while not ch.drill.active:
			await get_tree().process_frame
		await _bekle(7.0)
		var c = ch.crew
		c.before_fire = Callable()
		c.finished.disconnect(ch.drill._on_crew_done)
		await _bekle(0.3)
		var p: Vector3 = ch.level.post.global_position
		for o: Array in [[0, 0], [0, -20], [0, -45], [0, 60], [12, 0], [40, 0]]:
			var q := p + Vector3(o[0], 0, o[1])
			await _at(c, Vector3(q.x, ch._gy(q).y, q.z))
			if c.last_impact.distance_to(c.muzzle.global_position) < 12.0:
				var rq := PhysicsRayQueryParameters3D.create(c._p0, c.last_impact + c._vel.normalized() * 1.0)
				rq.exclude = [ch.player.get_rid()]
				var rh: Dictionary = ch.get_world_3d().direct_space_state.intersect_ray(rq)
				print("DEN AGIZ ", c._p0, " ", c.last_impact, " elev=", c.elev, " ", (rh["collider"] as Node).get_path() if rh else "-")
			var d: Vector3 = c.last_impact - p
			print("DEN DIREK istenen=%s dustugu dx=%.1f y=%.1f dz=%.1f uzak=%.1f bolum=%s counted=%s yazi='%s' yon=%s" % [o, d.x, d.y, d.z, Vector2(d.x, d.z).length(), Vector2(d.x, d.z).length() < ch.HIT_DIST, c.counted, c.feedback, c.miss_dir])
			await _bekle(0.7)
	print("DEN SON ", Time.get_ticks_msec())
	get_tree().quit()

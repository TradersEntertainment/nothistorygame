extends Node
## 37o yüklenme yolu: bölümün botu gediğe kadar oynar, sonra oyuncu yamacın dört ayrı yerinden W ile işarete yürür (bassiz.sh ile).
## Yükseklik ızgarası, engel adları ve her yürüyüşün izi "ZY" satırlarında.
var surucu := false
var ch: Node3D
var pl: Player

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/z37_yamac.gd").new()
	r.surucu = true
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()

func kos() -> void:
	GameState.autotest = true
	GameState.ensure_defaults_for(37)
	GameState.skip_title = true
	GameState.change_scene("res://scenes/chapter37o.tscn", false)
	var son := ""
	while true:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s == null or s.get("phase") == null:
			continue
		if str(s.phase) != son:
			son = str(s.phase)
			print("ZY evre ", son, " ", Time.get_ticks_msec() / 1000)
		if son == "yuklen" and s._yukleniyor:
			ch = s
			break
	GameState.autotest = false
	pl = ch.player
	pl.frozen = false
	await get_tree().create_timer(2.5).timeout
	var g: Vector2 = ch._gecit()
	print("ZY gecit ", g, " BARREL_Z ", ch.BARREL_Z)
	for i in ch._barrels.size():
		print("ZY fici %d %s down=%s" % [i, (ch._barrels[i] as Node3D).global_position.snappedf(0.01), ch._barrels[i].has_meta("down")])
	var uz := ch.get_world_3d().direct_space_state
	for z in range(14, 26):
		var sat := "ZY z%d " % z
		for xi in range(-8, 9):
			sat += "%6.2f" % ch._floor_y(xi, z)
		print(sat)
	var sek := CapsuleShape3D.new()
	sek.radius = 0.3
	sek.height = 1.2
	var adlar := {}
	for xi in range(-14, 15):
		for zi in range(28, 50):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = sek
			q.collision_mask = pl.collision_mask
			q.exclude = [pl.get_rid()]
			var p := Vector3(xi * 0.5, 0, zi * 0.5)
			p.y = ch._floor_y(p.x, p.z) + 1.15
			q.transform.origin = p
			for h in uz.intersect_shape(q, 4):
				var ad := str(ch.get_path_to(h["collider"]))
				if not adlar.has(ad):
					adlar[ad] = []
				adlar[ad].append(Vector2(p.x, p.z))
	for ad in adlar:
		print("ZY engel %s n=%d %s" % [ad, adlar[ad].size(), str(adlar[ad]).left(260)])
	for b: Vector2 in [Vector2(-5, 20), Vector2(-5, 18), Vector2(0, 23), Vector2(5, 20)]:
		await _yuru(b, g)
	get_tree().quit()

func _yuru(b: Vector2, g: Vector2) -> void:
	pl.global_position = Vector3(b.x, ch._floor_y(b.x, b.y) + 0.1, b.y)
	pl.velocity = Vector3.ZERO
	var iz := ""
	var t := 0.0
	var ara := 0.0
	Input.action_press("move_forward")
	while t < 7.0:
		await get_tree().physics_frame
		if get_tree().paused:
			get_tree().paused = false
		pl.frozen = false
		pl.hp = 100.0
		var dt := get_physics_process_delta_time()
		t += dt
		ara -= dt
		var h := Vector3(g.x, pl.global_position.y, ch.BARREL_Z)
		pl.rotation.y = atan2(-(h.x - pl.global_position.x), -(h.z - pl.global_position.z))
		if ara <= 0.0:
			ara = 0.5
			var car := []
			for i in pl.get_slide_collision_count():
				var c := pl.get_slide_collision(i)
				car.append("%s n%.2f" % [c.get_collider().name if c.get_collider() else "?", c.get_normal().y])
			iz += "\nZY   %.1f %s yer=%s %s" % [t, pl.global_position.snappedf(0.1), pl.is_on_floor(), str(car).left(170)]
		if pl.global_position.z < ch.BARREL_Z + 3.0 and absf(pl.global_position.x - g.x) < 3.2:
			iz += "\nZY   VARDI %.1f sn %s" % [t, pl.global_position.snappedf(0.1)]
			break
	Input.action_release("move_forward")
	print("ZY yuru %s%s" % [b, iz])

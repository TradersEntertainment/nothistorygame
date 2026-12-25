extends Node
## Gecici: 29 dovus sonrasi esya ve tayfa denemesi (goruntusuz)
func _ready() -> void:
	var ch: Node = (load("res://scenes/chapter29.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await ch.ready
	get_tree().current_scene = ch
	for i in 20: await get_tree().process_frame
	var car: Node3D = ch.carrack
	print("A29B kuruldu ms=", Time.get_ticks_msec(), " gemi=", ch.ships.size(), " cevre=", ch.filo.get_child_count())
	ch.child_entered_tree.connect(ch._esya_dustu)
	var say := 0
	var kotu := 0
	for k in 16:
		var geri := k % 2 == 1
		var d := Duelist.new({"coat": Color("b3262d"), "hat": "azap"}, "kilij", 0.3, true)
		d.team = 1
		ch.add_child(d)
		var lx: float = [-2.95, -2.6, -2.2, -0.5][(k / 2) % 4]
		var ly := 5.175 if lx < -2.54 else 4.6
		d.global_position = car.to_global(Vector3(lx, ly, -4.0 + k * 0.5))
		d.rotation.y = car.rotation.y + k * 0.8
		for i in 3: await get_tree().process_frame
		var es := [d.sword, d.shield]
		var zem := car.to_local(Vector3(d.global_position.x, d._ground_y(), d.global_position.z)).y
		if geri: d.withdraw()
		else: d.kill()
		await get_tree().create_timer(1.15, false).timeout
		for e in es:
			if not is_instance_valid(e) or not e.is_inside_tree() or e.get_parent() != ch: continue
			var l := car.to_local((e as Node3D).global_position)
			var f := 4.6 + (0.575 if absf(l.x) > 3.35 - 0.81 else 0.0)
			say += 1
			var iyi := absf(l.x) > 3.85 or l.y - f < 0.2
			if not iyi: kotu += 1
			print("A29B %s zemin=%.2f %s esya=%s fark=%.2f %s" % ["geri" if geri else "olum", zem, "kilic" if e == es[0] else "kalkan", l.snapped(Vector3.ONE * 0.01), l.y - f, "tamam" if iyi else "HAVADA"])
		d.queue_free()
	print("A29B esya=", say, " havada=", kotu)
	# tayfanin dibinde ceset
	var p: Person = ch._taslar.keys()[0] if not ch._taslar.is_empty() else car.get_meta("crew")[0]
	var c := Duelist.new({"coat": Color("b3262d"), "hat": "azap"}, "kilij", 0.3, false)
	ch.add_child(c)
	c.global_position = p.global_position + Vector3(0.1, 0, 0.1)
	c.kill()
	var once := p.position
	ch._cesetten_cekil(p)
	await get_tree().create_timer(1.0, false).timeout
	print("A29B tayfa ", once, " -> ", p.position, " cesede uzaklik=", absf(car.to_local(c.global_position).z - p.position.z))
	var en := 99.0
	for q in car.get_meta("crew"):
		if q != p and signf(q.position.x) == signf(p.position.x): en = minf(en, absf(q.position.z - p.position.z))
	print("A29B en yakin tayfa=", en, " BITTI")
	get_tree().quit()

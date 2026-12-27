extends Node3D
## C ekibi: yer bulamayan işçinin yeniden araması: süresi ve kadraja taşınıp taşınmadığı (eski/yeni)

func _kutu(at: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	b.position = at
	add_child(b)


func _ready() -> void:
	var dar := "--dar" in OS.get_cmdline_user_args()
	var o := Vector3(0, 0, -30.0)
	_kutu(o + Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	# Sık direkler (1 m ara): kişi sığar, iş parçaları sığmaz. dar değilse işçinin 1,9 m sağından ötesi açık (kadraj orası)
	for i in range(-8, 9):
		for j in range(-8, 9):
			var at := o + Vector3(i - 0.4 + 0.5, 0.6, j - 0.6 + 0.5)
			if dar or at.x < o.x - 2.4 + 1.6:
				_kutu(at, Vector3(0.5, 1.2, 0.5))
	for i in 3:
		await get_tree().physics_frame
	for ad: String in ["res://tests/_onar/C_eski_wf.gd", "res://scripts/level/wall_fight.gd"]:
		var wf: Node3D = load(ad).new()
		add_child(wf)
		wf.set_process(false)
		wf.call("add_builders", o, 1, 7)
		for i in 4:
			await get_tree().physics_frame
		var p: Person = (wf.get("builders") as Array)[0]
		var d: Dictionary = (wf.get("_is") as Dictionary)[p]
		print("%s ilk n=%s yer=%s" % [ad.get_file(), str(d["n"]), p.position.snapped(Vector3.ONE * 0.01)])
		# İşsiz kalmış say, ilk yerine koy: yeniden arama. Kamera işçiyi görmüyor, 2,2 m sağını görüyor
		if is_instance_valid(d["n"]):
			(d["n"] as Node).queue_free()
		d["n"] = null
		var ev := o + Vector3(-2.4, 0, -0.6)
		p.position = ev
		var kam := Camera3D.new()
		add_child(kam)
		kam.fov = 50.0
		var gb := get_viewport().get_visible_rect().size
		var sag := 7.0 * tan(deg_to_rad(25.0)) * gb.x / gb.y + 1.6      # kadrajın sol kenarı işçinin 1,6 m sağında
		kam.global_position = ev + Vector3(sag, 1.0, 7.0)
		kam.make_current()
		await get_tree().process_frame
		await get_tree().physics_frame
		var en := 0.0
		for k in 5:
			d["dene"] = 0
			wf.set("_is_t", 1.0)
			var t0 := Time.get_ticks_usec()
			wf.call("_is_izle", 0.0)
			en = maxf(en, (Time.get_ticks_usec() - t0) / 1000.0)
			print("   deneme ", k, " ", (Time.get_ticks_usec() - t0) / 1000.0)
			if d["n"] != null:
				break
		print("%s arama en=%.1f ms n=%s kayma=%.2f kadrajda(1 m)=%s" % [ad.get_file(), en, str(d["n"] != null), Vector2(p.position.x - ev.x, p.position.z - ev.z).length(),
			str(kam.is_position_in_frustum(p.global_position + Vector3.UP))])
		if true:
			var kv := [Vector3.ZERO]
			for r: float in [0.3, 0.6, 0.9, 1.2]:
				for k in 8:
					kv.append(Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r)
			for x: Array in [["kv", kv], ["uzak", wf.call("kv_uzak")]]:
				var t0 := Time.get_ticks_usec()
				wf.call("_is_ara", p, x[1], ev, 0.5, wf.call("_is_serit", ev), wf.get("KAZIK"), 0.3, true)
				print("   _is_ara ", x[0], " ", x[1].size(), " aday ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
			var t1 := Time.get_ticks_usec()
			for i in 3:
				t1 = Time.get_ticks_usec()
				wf.call("_is_barikat", p, wf.get("KAZIK"))
				print("   _is_barikat ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
			t1 = Time.get_ticks_usec()
			wf.call("_is_ucgenler", self, p.global_position, 1.2, 0.4, 2.2)
			print("   _is_ucgenler ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
			t1 = Time.get_ticks_usec()
			wf.call("_is_bekle", p, kv)
			print("   _is_bekle ", (Time.get_ticks_usec() - t1) / 1000.0, " ms")
			t1 = Time.get_ticks_usec()
			for i in 1000:
				wf.call("_is_kati", ev, 0.14)
			print("   _is_kati 1000x ", (Time.get_ticks_usec() - t1) / 1000.0)
			t1 = Time.get_ticks_usec()
			for i in 1000:
				wf.call("_is_ayak_zemin", p.transform)
			print("   _is_ayak_zemin 1000x ", (Time.get_ticks_usec() - t1) / 1000.0)
		wf.queue_free()
		kam.queue_free()
		await get_tree().process_frame
	get_tree().quit()

extends Node3D
## C ekibi: başarısız arama değişmeyen çevrede atlanır; barikat sonradan gelirse (gövde, sonra görünen ağ) işçi yine de işini bulur

func _kutu(kok: Node3D, at: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	c.shape = sh
	b.add_child(c)
	b.position = at
	kok.add_child(b)


func _tur(wf: Node3D, ad: String) -> void:
	for i in 2:
		await get_tree().physics_frame
	var is_: Dictionary = wf.get("_is")
	var once := {}
	for p in is_:
		once[p] = int(is_[p].get("dene", 0))
	wf.set("_is_t", 1.0)
	var t0 := Time.get_ticks_usec()
	wf.call("_is_izle", 0.0)
	var arayan := 0
	for p in is_:
		arayan += int(int(is_[p].get("dene", 0)) != once[p] and int(is_[p].get("dene", 0)) % 4 == 1)
	print("%s: %.1f ms arayan=%d is bulan=%d/%d" % [ad, (Time.get_ticks_usec() - t0) / 1000.0, arayan, is_.values().filter(func(d): return d["n"] != null).size(), is_.size()])


func _ready() -> void:
	var o := Vector3(0, 0, -30.0)
	var orman := Node3D.new()
	add_child(orman)
	_kutu(orman, o + Vector3(0, -0.5, 0), Vector3(40, 1, 40))
	for i in range(-9, 10):
		for j in range(-9, 10):
			_kutu(orman, o + Vector3(i + 0.1, 0.6, j - 0.1), Vector3(0.5, 1.2, 0.5))
	for i in 3:
		await get_tree().physics_frame
	for ad: String in ["res://tests/_onar/C_eski_wf.gd", "res://scripts/level/wall_fight.gd"]:
		print("== ", ad.get_file())
		var wf: Node3D = load(ad).new()
		add_child(wf)
		wf.set_process(false)
		wf.call("add_builders", o, 2, 7)
		for i in 4:
			await get_tree().physics_frame
		var kam := Camera3D.new()
		add_child(kam)
		kam.global_position = o + Vector3(0, 2, 15)
		kam.rotation.y = PI      # arkasını dönük
		kam.make_current()
		for k in 10:
			await _tur(wf, "bos %d" % k)
		var kok := Node3D.new()
		add_child(kok)
		var ps: Array = wf.get("builders")
		for p: Node3D in ps:
			_kutu(kok, p.global_transform * Vector3(0, 0.75, 0.9), Vector3(1.6, 1.5, 1.6))
		for k in 5:
			await _tur(wf, "yalniz govde %d" % k)
		for p: Node3D in ps:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(2.4, 0.6, 1.4)
			m.mesh = bm
			kok.add_child(m)
			m.global_position = p.global_transform * Vector3(0, 0.3, 0.9)
			m.rotation.y = p.rotation.y
		for k in 5:
			await _tur(wf, "govde ve ag %d" % k)
		wf.queue_free()
		kok.queue_free()
		kam.queue_free()
		await get_tree().process_frame
	get_tree().quit()

extends Node3D
## G28b başarım: birinci şahıs elin (sağ + sol) çizim (görünen ağ örneği) ve üçgen sayısı, prosedürel | model; ilk
## kurulum ve kıyafet değişimi (kol_kur) süresi. Satır: "KOLBASARIM <kip> <kol> cizim=… ucgen=… kurulum_ms=…".
##   godot --headless --path . res://tests/_kol28b/basarim.tscn


func _ucgen(n: Node) -> Vector2i:
	var c := 0
	var t := 0
	for g in n.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		c += mi.mesh.get_surface_count()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			t += ((ix as PackedInt32Array).size() if ix != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return Vector2i(c, t)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for kol in ["", "kol_tolga", "kol_tolga_pijama", "kol_tolga_kaftan", "kol_hikmet", "kol_nihat"]:
		var kok := Node3D.new()
		add_child(kok)
		var t0 := Time.get_ticks_usec()
		var r := HandRig.new()
		r.kol = kol
		kok.add_child(r)
		var l := HandRig.new()
		l.kol = kol
		l.scale = Vector3(-1, 1, 1)
		kok.add_child(l)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await get_tree().process_frame
		var u := _ucgen(kok)
		print("KOLBASARIM %s %s cizim=%d ucgen=%d kurulum_ms=%.1f (iki el, ilk yükleme dahil)" % [
			"model" if r.model_mi() else "prosedurel", kol if kol != "" else "-", u.x, u.y, ms])
		kok.queue_free()
	# Kıyafet değişimi (önden yüklenmiş sahnelerle): tolga → pijama → kaftan → tolga
	var k2 := Node3D.new()
	add_child(k2)
	var r2 := HandRig.new()
	r2.kol = "kol_tolga"
	k2.add_child(r2)
	var l2 := HandRig.new()
	l2.kol = "kol_tolga"
	l2.scale = Vector3(-1, 1, 1)
	k2.add_child(l2)
	await get_tree().process_frame
	for ad in ["kol_tolga_pijama", "kol_tolga_kaftan", "kol_tolga"]:
		var t1 := Time.get_ticks_usec()
		r2.kol_kur(ad)
		l2.kol_kur(ad)
		print("KOLBASARIM degisim %s ms=%.1f (iki el)" % [ad, (Time.get_ticks_usec() - t1) / 1000.0])
		await get_tree().process_frame
	# Kare başına _senkron maliyeti (iki el)
	var t2 := Time.get_ticks_usec()
	for i in 1000:
		r2._senkron()
		l2._senkron()
	print("KOLBASARIM senkron_us_kare=%.1f (iki el)" % ((Time.get_ticks_usec() - t2) / 1000.0))
	get_tree().quit()

extends Node3D
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.position = Vector3(0, 2, 0)
	var o = load("res://scripts/world/ist/semt/semt_ortu.gd").ortu_ekle(self, Rect2(-500, -500, 1000, 1000), func(x, z): return 0.0, Callable(), {"temas": false})
	for i in 90: await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	o._doldur(o._merkez)
	var t1 := Time.get_ticks_usec()
	var uc := 0
	for ad in o._agl:
		print("ORTU ", ad, " ", o._agl[ad][0].instance_count, " ", o._agl[ad][1].instance_count)
	var h0 := Time.get_ticks_usec()
	for i in 10: o._hucre_kur(Vector2i(20 + i, 5))
	print("ORTU hucre=%d doldur_us=%d kur_us=%d" % [o._hucre.size(), t1 - t0, (Time.get_ticks_usec() - h0) / 10])
	get_tree().quit()

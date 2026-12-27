extends Node3D
## İkinci göz (C): mızrak sapı dokusu işçi iş parçacığında. İlk equip süresi, dokunun kaçıncı karede geldiği, eskisiyle bayt eşitliği, ortalama
func _ready() -> void:
	var eski: GDScript = load("res://tests/_onar/C_goz2_blades_once.gd")
	for i in 3:
		await get_tree().process_frame
	var ort := func(im: Image) -> Color:
		var c := Color(0, 0, 0)
		for y in im.get_height():
			for x in im.get_width():
				c += im.get_pixel(x, y)
		return c / float(im.get_width() * im.get_height())
	var bosta := 0.0
	for i in 40:
		var a0 := Time.get_ticks_usec()
		await get_tree().process_frame
		if i > 20:
			bosta = maxf(bosta, (Time.get_ticks_usec() - a0) / 1000.0)
	print("SAP bosta en uzun kare %.1f ms" % bosta)
	var s := Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(s)
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	s.equip("spear")
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var tx := Blades._mizrak_mat(false).albedo_texture as ImageTexture
	var rid := tx.get_rid()
	var yer: Color = World1453._avg(tx) if "--avg" in OS.get_cmdline_user_args() else Color.BLACK
	var n := 0
	var en := 0.0
	while tx.get_image().get_pixel(0, 760).is_equal_approx(tx.get_image().get_pixel(5, 300)) and n < 150:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		en = maxf(en, (Time.get_ticks_usec() - a) / 1000.0)
		n += 1
	t0 = Time.get_ticks_usec()
	var et := eski._sap_dokusu() as ImageTexture
	var ems := (Time.get_ticks_usec() - t0) / 1000.0
	var yi := tx.get_image()
	var ei := et.get_image()
	print("SAP equip %.1f ms (onceki doku ureti %.1f ms) | doku %d. karede geldi, o arada en uzun kare %.1f ms | boy %dx%d mip=%s | bayt ayni=%s rid ayni=%s | ortalama %s yer tutucu avg %s" % [ms, ems, n, en,
		yi.get_width(), yi.get_height(), str(yi.has_mipmaps()), str(yi.get_data() == ei.get_data()), str(tx.get_rid() == rid), str(ort.call(yi)), str(yer)])
	print("SAP _avg gercek %s" % str(World1453._avg(et)))
	get_tree().quit()

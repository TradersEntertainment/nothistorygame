extends SceneTree
func _init() -> void:
	await process_frame
	await process_frame
	var P: GDScript = load("res://scripts/world/ist/semt/s2_blakhernai.gd")
	var D: GDScript = load("res://scripts/world/ist/semt/s2_diz.gd")
	var U: GDScript = load("res://scripts/world/ist/semt/s2_sur.gd")
	var t := Time.get_ticks_usec()
	var I := Transform3D.IDENTITY
	for ad in ["saray_cephe25_a", "saray_cephe25_b", "saray_cephe25_c", "saray_cephe25_kapi", "saray_cephe_uc", "saray_govde25", "saray_govde_uc", "kiyi_dip31_a", "kiyi_yuz31_a", "kiyi_yuz31_m"]:
		for k in 2: P.Orgu.kaynak(ad, k)
	print("kaynak ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	for u in ["baa", "cab", "bac", "aab", "Kaa", "bab", "cac", "uuu"]:
		for k in 2: P.goz(u, k)
	print("gozler ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	P.cati(0); P.cati(1); P.cati(0, true)
	print("cati ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	P._meryem(0); print("meryem0 ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	P._meryem(1); print("meryem1 ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	var k := Node3D.new(); var d = D.new("Blakhernai", 1); var s = U.new(1)
	P.saray(k, d, s, I, I); print("saray (gozler hazir) ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	P.cokuk_kanat(k, d, I, I); print("kanat ms ", (Time.get_ticks_usec() - t) / 1000); t = Time.get_ticks_usec()
	P.sehpa(); print("sehpa ms ", (Time.get_ticks_usec() - t) / 1000)
	k.free(); quit()

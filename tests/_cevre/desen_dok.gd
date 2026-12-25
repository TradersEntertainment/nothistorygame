extends SceneTree
func _init() -> void:
	for k: String in ["cobble", "flagstone", "ashlar", "tiles", "plaster", "marble", "brick", "rubble", "tekfur"]:
		var t0 := Time.get_ticks_msec()
		var im: Image = Props._pattern_tex(k).get_image()
		print("DESEN ", k, " ", Time.get_ticks_msec() - t0, " ms")
		im.save_png("C:/oyun/kare/desen/eski_%s.png" % k)
	quit()

extends Node3D
## G38 A7: bir modelin durma, konuşma ve yürüme (otur=1: oturma) şeridi, seçilen açılardan. kisi=<model>
## aci=<derece,derece> cik=<jpg>
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 26.0
	var p := Person.new({"coat": Color("6a5a4a")})
	p.set_meta("gderi_model", _arg("kisi"))
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	add_child(p)
	get_window().size = Vector2i(270, 480)
	if _arg("otur") != "":
		p.rig.activity = "sit"
	var acilar := _arg("aci", "35,90,270").split(",")
	var n := 6
	var atl := Image.create(270 * n, 480 * acilar.size() * 2, false, Image.FORMAT_RGB8)
	for kip in 2:
		for i in 60:
			await get_tree().process_frame
		if kip == 0:
			p.set_meta("no_talk", false)
			p.rig.emote("talk")
		for i in n:
			for q in (8 if kip == 0 else 5):
				if kip == 1 and _arg("otur") == "":
					p.global_position += p.global_basis.z * 1.3 * get_process_delta_time()
				await get_tree().process_frame
			for a in acilar.size():
				var y := deg_to_rad(float(acilar[a]))
				kam.position = p.global_position + Vector3(sin(y) * 4.3, 1.15, cos(y) * 4.3)
				kam.look_at(p.global_position + Vector3(0, 0.92, 0))
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(270, 480, Image.INTERPOLATE_LANCZOS)
				atl.blit_rect(im, Rect2i(0, 0, 270, 480), Vector2i(i * 270, (kip * acilar.size() + a) * 480))
	atl.save_jpg(_arg("cik", "/tmp/yuru.jpg"), 0.9)
	get_tree().quit()

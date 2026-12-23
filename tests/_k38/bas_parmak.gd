extends Node3D
## Kol modelinin basamak tutuşu: başparmak adayları yan yana. kol= at=y,z parmak=a,b,c,d,... bas=t0:t1:t2:t3,... cik=
## Her aday iki kare: üstte oyuncunun gözünden (bileğin gerisinden ve üstünden), altta başparmak yanından.
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color("8fa0b0")
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.75, 0.75, 0.8)
	we.environment = en
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-50, 30, 0)
	add_child(g)
	var rig := HandRig.new()
	rig.kol = _arg("kol", "kol_tolga")
	add_child(rig)
	rig.pose("basamak")
	var at := _arg("at", "-0.06,-0.075").split_floats(",")
	var c := Props.cyl(self, Ladder.BASAMAK_R, 0.4, Vector3(0, at[0], at[1]), Color("6a4a2c"), Vector3(0, 0, 90), 14)
	c.visible = _arg("cub", "1") == "1"
	var kam := Camera3D.new()
	kam.near = 0.01
	kam.fov = 26
	add_child(kam)
	kam.current = true
	var bas := _arg("bas").split(",")
	var n := bas.size()
	var S := 380
	var atl := Image.create(S * n, S * 2, false, Image.FORMAT_RGB8)
	get_window().size = Vector2i(S, S)
	for i in n:
		var t := bas[i].split_floats(":")
		var ps := _arg("parmak", "-52,-57,-46,-50,-46,-50,-40,-44").split_floats(",")
		for f in 4:
			(rig.fingers[f][0] as Node3D).rotation_degrees.x = ps[f * 2]
			(rig.fingers[f][1] as Node3D).rotation_degrees.x = ps[f * 2 + 1]
		(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + t[1], 10 + t[0], -30)
		(rig.thumb[1] as Node3D).rotation_degrees.x = t[2]
		(rig.thumb[2] as Node3D).rotation_degrees.x = t[3]
		for k in 2:
			kam.position = [Vector3(-0.1, 0.32, 0.38), Vector3(-0.5, -0.02, 0.02)][k]
			kam.look_at(Vector3(0, -0.035, -0.07))
			for z in 4:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(S, S)
			atl.blit_rect(im, Rect2i(0, 0, S, S), Vector2i(S * i, S * k))
	atl.save_jpg(_arg("cik", "/tmp/bas.jpg"), 0.9)
	get_tree().quit()

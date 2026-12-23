extends Node3D
## G38: SarEl tutuş tablosunun tezgâhı. Her yarıçap bir sütun; satırlar: başparmak yanından (oyuncunun gördüğü), önden, avuçtan.
##   sar.tscn -- kol=kol_tolga cik=/tam/yol.jpg [r=0.0125,0.0165,...]

func _arg(ad: String, y := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return y


func _ready() -> void:
	var rs := _arg("r", "0.0125,0.0165,0.021,0.028,0.035,0.047,0.08").split(",")
	var g := int(_arg("g", "300"))
	var sat := [[Vector3(0.0, 0.0, 0.0), 0.0], [Vector3(0.75, -0.1, -0.55), 0.0], [Vector3(-0.55, 0.15, -1.15), 0.0]]
	var vs: Array = []
	for j in sat.size():
		for i in rs.size():
			var v := SubViewport.new()
			v.own_world_3d = true
			v.size = Vector2i(g, g)
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(v)
			vs.append(v)
			_kur(v, float(rs[i]), sat[j][0])
	for i in 8:
		await RenderingServer.frame_post_draw
	var o := Image.create(g * rs.size(), g * sat.size(), false, Image.FORMAT_RGB8)
	for i in vs.size():
		var im := (vs[i] as SubViewport).get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		o.blit_rect(im, Rect2i(0, 0, g, g), Vector2i((i % rs.size()) * g, (i / rs.size()) * g))
	o.save_jpg(_arg("cik"), 0.9)
	get_tree().quit()


## Oyuncunun gözü (0,0,0), el sağ önde aşağıda, sap dik; ön kol omza iner (SarEl._yerles ile aynı çerçeve)
func _kur(v: SubViewport, r: float, goz: Vector3) -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("6f7f88")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.45
	v.add_child(we)
	var gu := DirectionalLight3D.new()
	gu.rotation_degrees = Vector3(-50, 35, 0)
	gu.light_energy = 0.7
	v.add_child(gu)
	var nokta := Vector3(0.2, -0.2, -0.55)
	var kok := Node3D.new()
	v.add_child(kok)
	kok.position = nokta
	var el := HandRig.new()
	el.kol = _arg("kol", "kol_tolga")
	kok.add_child(el)
	el.pose("open")
	var s := SarEl.new()
	s.el = el
	s.r = r
	s._parmak()
	s.free()
	var ek := Vector3.UP
	var kol := (Vector3(0.2, -0.5, 0.14) - nokta).normalized()
	var z := (kol + ek * kol.dot(-ek)).normalized().rotated(ek, deg_to_rad(float(_arg("don", "0"))))
	el.yerlestir(Basis(-ek, z.cross(-ek), z), kol, Vector3.ZERO)
	var c := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.26
	c.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("a8783a")
	c.material_override = m
	kok.add_child(c)
	var k := Camera3D.new()
	k.fov = 24.0
	v.add_child(k)
	k.position = goz
	k.look_at(nokta)
	k.current = true

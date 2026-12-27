extends Node3D
## Eski oyuncak bebeğe düşebilen yollar tek karede: ordugâhın esiri, kâtibi, çerçisi; türsüz siviller; hattat, ressam, kalpaklı, mehter.
## Modeli olmayan "BEBEK" satırı yazar. --out=klasör

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.current_chapter = 30
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.4, 0.45, 0.5)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.35
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-35, 20, 0)
	g.light_energy = 0.8
	add_child(g)
	var c := Camera3D.new()
	c.position = Vector3(0, 2.6, 9.5)
	c.fov = 62
	add_child(c)
	c.look_at(Vector3(0, 0.9, 0))
	var C: GDScript = load("res://scripts/npc/crowd.gd")
	var O: GDScript = load("res://scripts/world/ist/ordugah_kisi.gd")
	var x := -6.0
	for t in ["esir", "katip", "tuccar"]:
		var sp: Array = O.TIP[t]
		var m: ArrayMesh = C.civilian(sp[0], sp[1], sp[3], str(O.GMODEL.get(t, ""))) if sp.size() > 4 else C.ottoman(sp[0], sp[1], sp[2], sp[3], str(O.GMODEL.get(t, "")))
		_ag(m, t, Vector3(x, 0, 0))
		x += 1.1
	for h in ["turban", "", "scarf", "bork", "kamelaukion"]:
		_ag(C.civilian(Color(0.45, 0.35, 0.25), h), "sivil_" + h, Vector3(x, 0, 0))
		x += 1.1
	for k in [["SPK_CALLIGRAPHER", "turban"], ["SPK_PAINTER", "kamelaukion"], ["", "kalpak"]]:
		var p := Person.new({"coat": Color("4a5a6a"), "hat": k[1], "beard": true})
		if k[0] != "":
			p.set_meta("spk", k[0])
		p.position = Vector3(x, 0, 0)
		add_child(p)
		x += 1.1
	load("res://scripts/level/mehter.gd").halka(self, Vector3(0, 0, -4.5), func(_x: float, _z: float) -> float: return 0.0)
	await get_tree().create_timer(9.0).timeout
	await RenderingServer.frame_post_draw
	var o := "C:/oyun/kare"
	get_viewport().get_texture().get_image().save_jpg(o.path_join("bebek_bak.jpg"), 0.94)
	for p in find_children("*", "Person", true, false):
		if p.find_child("GDeriModel", true, false) == null:
			print("BEBEK kisi spk=%s hat=%s tip=%s" % [p.get_meta("spk", ""), p.get("hat"), p.get_meta("gderi_tip", "")])
	print("BEBEKBAK bitti")
	get_tree().quit()


func _ag(m: ArrayMesh, ad: String, yer: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = load("res://scripts/npc/crowd.gd").mat_for(m)
	mi.position = yer
	add_child(mi)
	print("%s %s model=%s" % ["PISMIS" if m.has_meta("gderi") else "BEBEK", ad, m.get_meta("gderi", "YOK")])

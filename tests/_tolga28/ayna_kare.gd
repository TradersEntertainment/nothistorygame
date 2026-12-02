extends Node3D
## G28 faz D: oyuncunun kendi modeli (_me_person: ayna, fotoğraf kipi, ara sahne). Altı kılık yan yana: Tolga fesli,
## fessiz, pijama, kaftan; Hikmet; Nihat. GDERI=1'de Tripo modeli ("gderi_model" metası), GDERI=0'da bugünkü bebek.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
##     res://tests/_tolga28/ayna_kare.tscn -- --out=DİZİN

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.autotest = true
	var out := "user://ayna_kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fc2e0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8e2ee")
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -20, 0)
	sun.shadow_enabled = true
	add_child(sun)
	Props.box(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("6f7a5a"))
	var p := Player.new()
	add_child(p)
	p.global_position = Vector3(0, 0.05, 6)
	p.camera.current = false
	await get_tree().process_frame
	var kiliklar := [["tolga", false, true, false], ["tolga", false, false, false], ["tolga", true, false, false],
		["tolga", false, true, true], ["hikmet", false, false, false], ["nihat", false, false, false]]
	var i := 0
	var adlar: Array = []
	for k: Array in kiliklar:
		p.hand_style = k[0]
		p.pyjama = k[1]
		GameState.flags["fez"] = k[2]
		GameState.flags["has_kaftan"] = k[3]
		var me: Person = p._me_person()
		adlar.append(str(me.get_meta("gderi_model", "bebek")))
		add_child(me)
		me.position = Vector3(-3.0 + i * 1.2, 0, 0)
		me.rotation.y = 0.0
		i += 1
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.4, 6.2), Vector3(0, 0.95, 0), Vector3.UP)
	cam.make_current()
	e.glow_enabled = false
	e.adjustment_enabled = false
	for f in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join("ayna_alti_kilik_%s.png" % ("yeni" if EsyaModel.acik() else "eski")))
	print("AYNAKARE ", adlar)
	get_tree().quit()

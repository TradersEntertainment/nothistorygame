extends Node3D
## G28 faz C/D kareleri (gerçek Player): show_prop türleri (göster anı), ayna/fotoğraf kipi için oyuncunun kendi modeli.
## Kip anahtardan (GDERI=0/1, iki koşu). Dosyalar: goster_<tür>_<eski|yeni>.png
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
##     res://tests/_tolga28/goster_kare.tscn -- --out=DİZİN [--only=letter,torch]

const TURLER := ["letter", "knife", "torch", "hammer", "ladle", "plank", "tea", "fez", "ring", "handset", "screwdriver",
	"slipper", "powder", "card", "guest_pass", "tezkire", "spare_fez"]
var out := "user://goster_kare"
var only: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(name: String) -> void:
	for k in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


func _run() -> void:
	GameState.autotest = true
	GameState.bag.assign(["phone", "chickpeas", "lighter"])
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fc2e0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8e2ee")
	e.ambient_light_energy = 0.45
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 0.2, 40)
	cs.shape = bs
	floor.add_child(cs)
	floor.position = Vector3(0, -0.1, 0)
	add_child(floor)
	Props.box(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("6f7a5a"))
	Props.box(self, Vector3(40, 3, 0.3), Vector3(0, 1.5, -10), Color("7a6a58"))
	var hud := Hud.new()
	add_child(hud)
	hud.fade_to(0.0, 0.01)
	var p := Player.new()
	add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	await get_tree().create_timer(0.8).timeout
	e.glow_enabled = false
	e.adjustment_enabled = false
	var kip := "yeni" if EsyaModel.acik() else "eski"
	for t: String in TURLER:
		if not only.is_empty() and not t in only:
			continue
		p.show_prop(t, 1.2)
		await get_tree().create_timer(0.5).timeout
		await _shot("goster_%s_%s" % [t, kip])
		await get_tree().create_timer(1.3).timeout
		print("GOSTERKARE ", t)
	print("GOSTERKARE BITTI")
	get_tree().quit()

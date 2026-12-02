extends Node3D
## G28 eşya stüdyosu: her eşyanın bugünkü (prosedürel) hâli solda, oturtulmuş Tripo modeli sağda; aynı ölçek, iki açı.
## Kutular yazılır (ESYAKIYAS satırı: eski kutu ve modelin kutusu). Kip anahtardan bağımsız: ikisini de kendisi kurar.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##     res://tests/_tolga28/esya_kiyas.tscn -- --out=DİZİN [--only=phone,lighter]

const IDS := ["phone", "lighter", "book", "chickpeas", "powerbank", "tape", "thermos", "selfie", "cologne", "cube",
	"spare_fez", "guest_pass", "tezkire", "bureau_camera", "open_book"]
const GDeri_ := preload("res://scripts/npc/g_deri.gd")


## Anahtara bağlı kurucular (Büro makinesi, açık kitap): eskisi anahtar kapalıyken, yenisi açıkken kurulur.
func _kur2(id: String, yeni: bool) -> Node3D:
	GDeri_._etkin = 1 if yeni else 0
	var n: Node3D = Items.bureau_camera() if id == "bureau_camera" else Items.open_book()
	GDeri_._etkin = 1
	return n


func _ready() -> void:
	var out := "user://esya_kiyas"
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred(out, only)


func _shot(path: String) -> void:
	for k in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _run(out: String, only: Array) -> void:
	GameState.autotest = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.64, 0.67)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.82, 0.86)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	await get_tree().process_frame
	e.glow_enabled = false
	e.fog_enabled = false
	e.adjustment_enabled = false
	e.ssil_enabled = false
	e.ssao_enabled = false
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	Props.box(self, Vector3(4, 0.02, 4), Vector3(0, -0.01, 0), Color(0.5, 0.5, 0.52))
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.01
	add_child(cam)
	cam.make_current()
	var ids: Array = []
	for id in IDS:
		if only.is_empty() or id in only:
			ids.append(id)
	for id: String in ids:
		var old: Node3D = _kur2(id, false) if id in ["bureau_camera", "open_book"] else Items.prosedurel(id)
		add_child(old)
		var nw: Node3D = _kur2(id, true) if id in ["bureau_camera", "open_book"] else (EsyaModel.esya(id) if id != "cube" else EsyaModel.kup())
		var ob := EsyaModel.kutu(old)
		var w := maxf(ob.size.x, maxf(ob.size.y, ob.size.z))
		old.position = Vector3(-w * 0.75, 0, 0)
		if nw:
			add_child(nw)
			nw.position = Vector3(w * 0.75, 0, 0)
			print("ESYAKIYAS %s eski=%s yeni=%s" % [id, ob, EsyaModel.kutu(nw)])
		else:
			print("ESYAKIYAS %s eski=%s yeni=YOK" % [id, ob])
		var c := Vector3(0, ob.get_center().y, 0)
		var i := 0
		for aci in [Vector3(0.6, 0.55, 1.0), Vector3(-0.5, 0.8, -1.0)]:
			cam.look_at_from_position(c + aci.normalized() * w * 4.2, c, Vector3.UP)
			await _shot(out.path_join("%s_%d.png" % [id, i]))
			i += 1
		old.queue_free()
		if nw:
			nw.queue_free()
		await get_tree().process_frame
	print("ESYAKIYAS BITTI")
	get_tree().quit()

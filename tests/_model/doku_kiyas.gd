extends Node3D
## Doku sıkıştırma karşılaştırması: içe aktarılmış (res://) modelleri yakından çeker. Önce ve sonra aynı komutla koşulur.
## Kullanım (xvfb): ... res://tests/_model/doku_kiyas.tscn -- kareler=/root/is/doku/once


func _arg(ad: String, varsayilan := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return varsayilan


const MODELLER := [["res://assets/models/g/seri/ayasofya.glb", Vector3(0.6, 0.35, 0.9), 0.55],
	["res://assets/models/g/kadro/imparator.glb", Vector3(0.0, 0.85, 0.32), 0.85],
	["res://assets/models/g/kadro/giustiniani.glb", Vector3(0.0, 0.85, 0.32), 0.85],
	["res://assets/models/g/sur/sur_ic_kule_sekiz.glb", Vector3(0.5, 0.4, 0.7), 0.45],
	["res://assets/models/g/ordugah/ordugah_cadir_buyuk.glb", Vector3(0.6, 0.3, 0.8), 0.4]]


func _ready() -> void:
	GameState.autotest = true
	var dir := _arg("kareler", "/root/is/doku/once")
	DirAccess.make_dir_recursive_absolute(dir)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.6, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var gunes := DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-45, -30, 0)
	add_child(gunes)
	var kam := Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	for m in MODELLER:
		if not ResourceLoader.exists(m[0]):
			print("DOKUKIYAS yok ", m[0])
			continue
		var n: Node3D = (load(m[0]) as PackedScene).instantiate()
		add_child(n)
		await get_tree().process_frame
		var ab := AABB()
		var ilk := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			ab = b if ilk else ab.merge(b)
			ilk = false
		var hedef := ab.position + ab.size * Vector3(0.5, m[1].y, 0.5)
		kam.look_at_from_position(hedef + Vector3(m[1].x, 0.0, m[1].z).normalized() * ab.get_longest_axis_size() * m[2], hedef, Vector3.UP)
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, m[0].get_file().get_basename()])
		n.queue_free()
		await get_tree().process_frame
	print("DOKUKIYAS BITTI")
	get_tree().quit()

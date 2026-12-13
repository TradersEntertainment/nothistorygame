extends Node3D
## 0.99.144 tanı (inceleme15 "bilekte manşet/saat tırtığı"): modeli (GDeri'siz, T-poz) yükler; her bileği ön kol ekseni
## çevresinde 8 açıdan yakın çeker (i=0 sırttan, 4 avuçtan; aynalı eş: L i <-> R (8-i)%8). dosya= ile GLB çalışma anında
## yüklenir (içe aktarmadan model denemesi; tools/model/manset_dolgu.py çıktısı).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x480 res://tests/_karakter/model_bilek.tscn --
##   model=nihat2 [dosya=<glb yolu>] kareler=<önek> [yan=L_,R_] [uzak=0.35]

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	var ad := _arg("model", "nihat2")
	var m: Node3D
	if _arg("dosya") != "":
		var gd := GLTFDocument.new()
		var gs := GLTFState.new()
		gd.append_from_file(_arg("dosya"), gs)
		m = gd.generate_scene(gs) as Node3D
	else:
		m = (load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	add_child(m)
	var isik := DirectionalLight3D.new()
	add_child(isik)
	isik.rotation_degrees = Vector3(-40, 30, 0)
	var ort := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.27, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.6)
	ort.environment = env
	add_child(ort)
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = 30
	kam.current = true
	await get_tree().process_frame
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var gx := sk.global_transform
	var uzak := float(_arg("uzak", "0.35"))
	for y in _arg("yan", "L_,R_").split(","):
		var f := gx * sk.get_bone_global_rest(sk.find_bone(y + "Forearm")).origin
		var h := gx * sk.get_bone_global_rest(sk.find_bone(y + "Hand")).origin
		var ax := (h - f).normalized()
		var ust := ax.cross(Vector3.UP).cross(ax).normalized()
		for i in 8:
			var d := ust.rotated(ax, TAU * i / 8.0)
			var hedef := h - ax * 0.02
			kam.global_position = hedef + (d * 0.95 - ax * 0.3).normalized() * uzak
			kam.look_at(hedef, ax if absf(d.dot(Vector3.UP)) > 0.9 else Vector3.UP)
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s%d.png" % [_arg("kareler", "/tmp/mb"), y, i])
	get_tree().quit()

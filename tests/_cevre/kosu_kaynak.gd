extends Node3D
## KOŞU KAYNAĞI KIYASI: aynı askerin koşusu ayrı kaynaklardan, yandan ve çaprazdan ardışık karelerle (film şeridi).
##   bash C:/oyun/arac/sahne_kare.sh kosu_kaynak kosu_kaynak.tscn kayit=C:/oyun/kare/savas30/K1/kaynak model=azap3a
## satırlar: glb (modelin kendi "run" klibi) · kos (Rig) · jog, sprint (LimbAnim, pişmiş figür)
const Figur := preload("res://scripts/kum/birlik_figur.gd")
const N := 16
var ar := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ar[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var w := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9bccb")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8d2dc")
	e.ambient_light_energy = 0.7
	w.environment = e
	add_child(w)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 35, 0)
	g.light_energy = 1.2
	g.shadow_enabled = true
	add_child(g)
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	z.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color("8a8262")
	z.material_override = zm
	add_child(z)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 30.0
	var model := str(ar.get("model", "azap3a"))
	var silah := str(ar.get("silah", "mizrak"))
	var satirlar: Array = []
	# 1: modelin kendi klibi
	var yol := "res://assets/models/g/kadro/%s.glb" % model
	var m := (load(yol) as PackedScene).instantiate() as Node3D
	add_child(m)
	var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	print("KOSU klipler ", ap.get_animation_list(), " kemik ", sk.get_bone_count())
	var l := ""
	for b in sk.get_bone_count():
		l += "%s<%s " % [sk.get_bone_name(b), sk.get_bone_name(sk.get_bone_parent(b)) if sk.get_bone_parent(b) >= 0 else "-"]
	print("KOSU kemikler ", l)
	for k in ap.get_animation_list():
		print("KOSU klip %s %.3f sn" % [k, ap.get_animation(k).length])
	var kutu := AABB()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		kutu = kutu.merge(m.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb())
	print("KOSU kutu ", kutu)
	ap.active = false
	# Klip elle örneklenir (iz iz): AnimationPlayer'ın saati karışmaz
	var ornekle := func(an: Animation, t: float) -> void:
		for i in an.get_track_count():
			var no := sk.find_bone(String(an.track_get_path(i)).get_slice(":", 1))
			if no < 0:
				continue
			match an.track_get_type(i):
				Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(no, an.rotation_track_interpolate(i, t))
				Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(no, an.position_track_interpolate(i, t))
	m.scale = Vector3.ONE * 1.76
	m.rotation.y = -PI * 0.5 if kutu.size.z > kutu.size.x else 0.0
	for k: String in ["run", "flee_01", "hit_to_body_01", "fall", "hurt"]:
		var an := ap.get_animation(k)
		var l2 := ""
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_POSITION_3D:
				var no := sk.find_bone(String(an.track_get_path(i)).get_slice(":", 1))
				var a0 := an.position_track_interpolate(i, 0.0)
				var a1 := an.position_track_interpolate(i, an.length)
				if a0.distance_to(a1) > 0.01 or sk.get_bone_name(no) in ["Hip", "Root", "Pelvis"]:
					l2 += "%s %s -> %s  " % [sk.get_bone_name(no), a0, a1]
		print("KOSU yer ", k, " ", l2)
		if k in ["run", "flee_01"]:      # ayakların yolu
			for ay: String in ["L_Foot", "R_Foot"]:
				var y := ""
				for i in 21:
					ornekle.call(an, an.length * i / 20.0)
					var q := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(ay))).origin
					y += "(%.2f %.2f) " % [q.z, q.y]
				print("KOSU ayak ", k, " ", ay, " ", y)
		satirlar.append([k, func(f: float) -> void:
			m.visible = true
			ornekle.call(an, (minf(an.length, 4.0)) * f)])
	# 2-4: pişmiş figür
	var t0 := Time.get_ticks_msec()
	var f = Figur.al({"model": model, "silah": silah, "yalniz": ["kos", "kac", "hucum"], "klip": {"hucum": {"tur": "ual", "k": "Jog_Fwd_Loop", "d": true, "hiz": 3.4}}})
	print("KOSU figur %d ms klip %s ucgen %s" % [Time.get_ticks_msec() - t0, f.klip, f.ucgen])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = f.aglar[0]
	mm.instance_count = 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = f.malz
	add_child(mmi)
	for k: String in ["kac"]:
		satirlar.append([k, func(fz: float) -> void:
			m.visible = false
			mmi.visible = true
			mm.buffer = Figur.satir(Vector3.ZERO, 0.0, f.klip_no[k], fz)])
	for a: Array in [["yan", Vector3(4.6, 1.0, 0.0)], ["capraz", Vector3(2.6, 1.7, 3.8)]]:
		var tuval := Image.create(N * 130, satirlar.size() * 240, false, Image.FORMAT_RGB8)
		kam.global_position = a[1]
		kam.look_at(Vector3(0, 0.95, 0))
		for s in satirlar.size():
			mmi.visible = false
			m.visible = false
			for i in N:
				(satirlar[s][1] as Callable).call(float(i) / N)
				for q in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var by := im.get_height()
				var gen := int(by * 0.542)
				im = im.get_region(Rect2i((im.get_width() - gen) / 2, 0, gen, by))
				im.resize(130, 240)
				tuval.blit_rect(im, Rect2i(0, 0, 130, 240), Vector2i(i * 130, s * 240))
		tuval.save_jpg("%s_%s_%s.jpg" % [ar.get("kayit", "C:/oyun/kare/savas30/K1/kaynak"), model, a[0]], 0.88)
	print("KOSU bitti")
	get_tree().quit()

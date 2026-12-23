extends Node3D
## G35 duran kare: yama şekillerini tek tek (ses, bölüm, GDeri olmadan) aynı toon ışığında çizer; bakış ve uzaklık ızgarası.
## Kullanım: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 360x360 res://tests/_agiz35/duran.tscn --
##   --glb=<mutlak yol.glb> --cikti=<png> [--sekil=rest,A,O] [--aci=0,35,80] [--uzak=0.6] [--boy=360] [--isik=gun|los] [--fov=9]
var o := {"glb": "", "cikti": "/tmp/g.png", "sekil": "rest,M,F,A,E,I,O,U,S,SH,T,GUL", "aci": "0", "uzak": "0.6", "boy": "360", "isik": "gun", "fov": "0", "dy": "0.0", "kir": "0"}
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute("res://scripts/npc")
	var Y = load("res://scripts/npc/g_deri_yuz_yama.gd")
	var V = load("res://scripts/npc/g_deri_yuz_yama_veri.gd")
	var YO = load("res://scripts/npc/g_deri_yuz_yol.gd")
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	st.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	if doc.append_from_file(o["glb"], st) != OK: print("HATA glb"); get_tree().quit(1); return
	var m: Node3D = doc.generate_scene(st)
	add_child(m)
	m.scale = Vector3.ONE * 1.78
	m.rotation.y = -PI * 0.5
	var ad: String = str(o["glb"]).get_file().get_basename()
	var skel: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var ya: MeshInstance3D = null
	var ymal: ShaderMaterial = null
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mm: BaseMaterial3D = src.duplicate()
		mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mm.vertex_color_use_as_albedo = true
		mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
		mm.metallic_specular = 0.2
		mm.roughness = 0.9; mm.metallic = 0.0
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		mm.disable_receive_shadows = true
		mm.rim_enabled = true; mm.rim = 0.12; mm.rim_tint = 0.5
		preload("res://scripts/npc/kisi_isik.gd").uygula(mm)          # G36 ışığı (scripts/level/isik.gd) yüzü ve yamayı oyundaki gibi boyar
		if Y.mi_mi(mi):
			ya = mi
			ymal = Y.malzeme(mm)
			mi.set_surface_override_material(0, ymal)
		else:
			mi.set_surface_override_material(0, mm)
	var we := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.62, 0.56, 0.45) if o["isik"] == "gun" else Color(0.05, 0.05, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.95, 0.88) if o["isik"] == "gun" else Color(0.55, 0.6, 0.8)
	e.ambient_light_energy = 0.45 if o["isik"] == "gun" else 0.25
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e; add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation = Vector3(-0.75, 0.55, 0); dl.light_energy = 1.0 if o["isik"] == "gun" else 0.12
	dl.light_color = Color(1.0, 0.95, 0.86) if o["isik"] == "gun" else Color(0.6, 0.7, 1.0)
	add_child(dl)
	if o["isik"] == "los":
		var ol := OmniLight3D.new(); ol.position = Vector3(0.8, 1.9, 1.2); ol.light_color = Color(1, 0.62, 0.3); ol.light_energy = 0.9; ol.omni_range = 5; add_child(ol)
	var kam := Camera3D.new(); add_child(kam); kam.near = 0.02
	var uz := float(o["uzak"]); var boy := int(o["boy"])
	var pu := clampf((uz - 1.2) / 1.3, 0.0, 1.0)          # GDeriYuz._yama_uz
	# baş: ağız konumu
	var ji := skel.find_bone("Jaw"); var du := skel.find_bone("DudakUst")
	await get_tree().process_frame
	var hedef: Vector3 = skel.global_transform * skel.get_bone_global_rest(du).origin + Vector3(0, float(o["dy"]), 0)
	kam.fov = float(o["fov"]) if float(o["fov"]) > 0 else rad_to_deg(2 * atan(0.13 / uz))
	kam.current = true
	get_window().size = Vector2i(boy, boy)
	var hinv := skel.get_bone_global_rest(skel.find_bone("Head")).basis.orthonormalized().inverse()
	var sat: Array = []
	for a: String in str(o["aci"]).split(","):
		var kol: Array = []
		for s: String in str(o["sekil"]).split(","):
			# "A" ya da "A0.5+I0.3"
			var aci := 0.0; var ic := 1.0; var dis := 1.0; var top := 0.0
			if ya:
				for i in ya.get_blend_shape_count(): ya.set_blend_shape_value(i, 0.0)
			if s != "rest":
				for pr: String in s.split("+"):
					var ad2 := pr.rstrip("0123456789."); var wv := pr.substr(ad2.length()); var w := float(wv) if wv != "" else 1.0
					var i: int = V.SIRA.find(ad2)
					if pu > 0.0 and ad2 in ["A", "E", "I", "O", "U"]:      # oyundaki uzaklık payı (g_deri_yuz_yol.gd)
						w *= 1.0 + YO.UZAK * (0.5 if ad2 in ["O", "U"] else 1.0) * pu
					if ya: ya.set_blend_shape_value(i, w)
					aci += w * float(V.CENE[i]); ic += w * (float(V.IC[i]) - 1.0); dis += w * (float(V.DIS[i]) - 1.0)
			if ya and pu > 0.0:
				ya.set_blend_shape_value(V.SIRA.find("DUD"), pu)
			if ymal:
				ymal.set_shader_parameter("uzak", pu)
				ymal.set_shader_parameter("agiz_ic", ic); ymal.set_shader_parameter("agiz_dis", dis)
			var tam: float = V.ACI.get(ad, 0.2)
			var q := Quaternion(hinv * Basis(Quaternion(Vector3(0, 0, 1), -aci * tam)) * hinv.inverse())
			var r0 := skel.get_bone_rest(ji)
			skel.set_bone_pose_rotation(ji, r0.basis.get_rotation_quaternion() * q)
			var da := skel.find_bone("DudakAlt"); var rd := skel.get_bone_rest(da)
			skel.set_bone_pose_rotation(da, rd.basis.get_rotation_quaternion() * q)
			skel.set_bone_pose_position(da, r0.origin + q * (rd.origin - r0.origin))
			var aa := deg_to_rad(float(a))
			kam.global_position = hedef + Vector3(sin(aa) * uz, 0.02, cos(aa) * uz)
			kam.look_at(hedef + Vector3(0, float(o["kir"]), 0))
			for f in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			kol.append(get_viewport().get_texture().get_image())
		sat.append(kol)
	var W: int = sat[0].size() * boy; var im := Image.create(W, sat.size() * boy, false, Image.FORMAT_RGB8)
	for r in sat.size():
		for c in sat[r].size():
			var g: Image = sat[r][c]; g.convert(Image.FORMAT_RGB8)
			im.blit_rect(g, Rect2i(0, 0, boy, boy), Vector2i(c * boy, r * boy))
	im.save_png(o["cikti"])
	print("KAYIT ", o["cikti"], " ", im.get_size())
	get_tree().quit()

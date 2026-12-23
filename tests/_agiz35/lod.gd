extends Node3D
## G35 LOD taraması: yama ağı oyundaki kurucuyla (Yama.ag: LOD'lu, karışım şekilli) 1,2–12 m'de, 1920×1080, 75° görüş açısı.
##   LOD35 model=<ad> uzak=<m> sekil=<ad> ucgen=<LOD'lu çizilen> tam=<LOD'suz> agiz_px=<ağız genişliği> fark_ort=<0–255> fark_enc=<0–255>
## fark: aynı karenin LOD'lu ve LOD'suz (mesh_lod_threshold 0) çiziminde ağız çevresi pikselleri. --cikti=<klasör>: örnek kırpımlar.
## Kullanım: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/_agiz35/lod.tscn -- [--model=a,b] [--cikti=klasör]
const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const KADRO := "res://assets/models/g/kadro/"
const UZ := [1.2, 1.8, 2.5, 3.5, 5.0, 8.0, 12.0]


func _ready() -> void:
	var adlar: Array = Yama.Veri.ACI.keys()
	var cikti := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
		elif a.begins_with("--cikti="):
			cikti = a.substr(8)
	get_window().size = Vector2i(1920, 1080)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.4, 0.4, 0.4)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	we.environment = e
	add_child(we)
	var dl := DirectionalLight3D.new()
	dl.rotation = Vector3(-0.75, 0.55, 0)
	add_child(dl)
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = 75.0
	kam.near = 0.05
	kam.current = true
	var hata := 0
	for ad: String in adlar:
		var m := (load(KADRO + ad + ".glb") as PackedScene).instantiate() as Node3D
		add_child(m)
		m.scale = Vector3.ONE * 1.78
		m.rotation.y = -PI * 0.5
		var ya := Yama.dugum(m)
		var skel: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		ya.mesh = Yama.ag(ya.mesh, ya.skin, skel, null)
		var yz: Array = m.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x != ya)
		await get_tree().process_frame
		var hedef: Vector3 = skel.global_transform * skel.get_bone_global_rest(skel.find_bone("DudakUst")).origin
		var ag := (skel.global_transform * skel.get_bone_global_rest(skel.find_bone("Agiz_R")).origin).distance_to(
				skel.global_transform * skel.get_bone_global_rest(skel.find_bone("Agiz_L")).origin)
		var onceki := 1 << 30
		var kir: Array = []
		for uz: float in UZ:
			kam.global_position = hedef + Vector3(0, 0, uz)
			kam.look_at(hedef)
			var px := ag / (2.0 * uz * tan(deg_to_rad(37.5))) * 1080.0
			for sk: String in ["rest", "A", "O"]:
				for i in ya.get_blend_shape_count():
					ya.set_blend_shape_value(i, 1.0 if Yama.Veri.SIRA[i] == sk else 0.0)
				# çene kemiği: oyundaki tam açının şekil payı (GDeriYuz._uygula'nın eşi)
				var ji := skel.find_bone("Jaw")
				var hinv := skel.get_bone_global_rest(skel.find_bone("Head")).basis.orthonormalized().inverse()
				var aci: float = 0.0 if sk == "rest" else float(Yama.Veri.CENE[Yama.Veri.SIRA.find(sk)]) * float(Yama.Veri.ACI[ad])
				skel.set_bone_pose_rotation(ji, skel.get_bone_rest(ji).basis.get_rotation_quaternion()
						* Quaternion(hinv * Basis(Quaternion(Vector3(0, 0, 1), -aci)) * hinv.inverse()))
				var res: Array = []
				var uc: Array = []
				for esik: float in [1.0, 0.0]:
					get_viewport().mesh_lod_threshold = esik
					for q in yz:
						q.visible = false
					for f in 2:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					uc.append(RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),
							RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
					for q in yz:
						q.visible = true
					for f in 2:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					var r := int(maxf(px * 1.6, 8.0))
					res.append(get_viewport().get_texture().get_image().get_region(Rect2i(960 - r, 540 - r, 2 * r, 2 * r)))
				var top := 0.0
				var enc := 0.0
				var a: Image = res[0]
				var b: Image = res[1]
				for y in a.get_height():
					for x in a.get_width():
						var ca := a.get_pixel(x, y)
						var cb := b.get_pixel(x, y)
						var d := (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0 * 255.0
						top += d
						enc = maxf(enc, d)
				var ort := top / float(a.get_width() * a.get_height())
				print("LOD35 model=%s uzak=%.1f sekil=%s ucgen=%d tam=%d agiz_px=%.1f fark_ort=%.2f fark_enc=%.0f" % [ad, uz, sk, uc[0], uc[1], px, ort, enc])
				if sk == "A":
					if uc[0] > onceki:
						hata += 1
						print("LOD35 model=%s HATA uzakta üçgen artıyor" % ad)
					onceki = uc[0]
					kir.append_array(res)
		if cikti != "":
			DirAccess.make_dir_recursive_absolute(cikti)
			var im := Image.create(180 * UZ.size(), 360, false, Image.FORMAT_RGB8)
			for k in kir.size():
				var g: Image = kir[k]
				g.convert(Image.FORMAT_RGB8)
				g.resize(180, 180, Image.INTERPOLATE_NEAREST)
				im.blit_rect(g, Rect2i(0, 0, 180, 180), Vector2i((k >> 1) * 180, (k & 1) * 180))
			im.save_png(cikti.path_join("lod_%s.png" % ad))
		m.queue_free()
		await get_tree().process_frame
	print("LOD35 %s hata=%d model=%d" % ["PASS" if hata == 0 else "FAIL", hata, adlar.size()])
	get_tree().quit(0 if hata == 0 else 1)

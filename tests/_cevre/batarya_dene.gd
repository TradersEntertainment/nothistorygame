extends Node3D
## batarya_dene.tscn -- out=<dizin> : yalnız mevzi kiti, bölümsüz hızlı bakış (20o gündüz ışığının aynısı). YALNIZ=… kare adları batarya_kare'den.
## GECE=1: gece göğü. Kızak ve namlu yerine kaba kutu: yalnız gölge ve ölçü için.
const KIT := preload("res://scripts/world/ist/batarya_kit.gd")
const BK := preload("res://tests/_cevre/batarya_kare.gd")


func _ready() -> void:
	var out := "user://batarya_dene"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var gece := OS.get_environment("GECE") == "1"
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("070b28") if gece else Color("4a86c8")
	sm.sky_horizon_color = Color("1c2450") if gece else Color("c8dcec")
	sm.ground_horizon_color = Color("a89878")
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sm
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8ccd4")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.92
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff4e0")
	sun.light_energy = 0.25 if gece else 1.2
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.10
	sun.shadow_normal_bias = 3.0
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var g := Node3D.new()
	add_child(g)
	var ekran := Node3D.new()
	ekran.name = "Screen"
	ekran.position = Vector3(0, 4.3, -6.5)
	g.add_child(ekran)
	var isik: Array = []
	var t0 := Time.get_ticks_msec()
	KIT.kur(g, ekran, isik)
	KIT.cit(g)
	print("KUR ms ", Time.get_ticks_msec() - t0)
	var top_uc := 0
	var top_ciz := 0
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		var u := 0
		var m: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else ((n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D else null)
		if m == null or n.get_parent().name == "Uzak" or m is QuadMesh:
			continue
		for s in m.get_surface_count():
			u += m.surface_get_array_index_len(s) / 3
		if n is MultiMeshInstance3D:
			u *= (n as MultiMeshInstance3D).multimesh.instance_count
		print("  AG ", n.name, " ", u)
		top_uc += u
		top_ciz += 1
	print("TOPLAM yakin ucgen=", top_uc, " cizim=", top_ciz)
	for q: Array in [[Vector3(0.62, 0.72, 9.2), Vector3(1.3, 0.36, 0)], [Vector3(0.62, 0.72, 9.2), Vector3(-1.3, 0.36, 0)], [Vector3(2.0, 0.42, 8.6), Vector3(0, 0.21, 0)], [Vector3(2.0, 2.0, 8.6), Vector3(0, 1.6, 0)]]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = q[0]
		b.mesh = bm
		b.position = q[1]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("6a5030")
		b.material_override = mt
		g.add_child(b)
	var y := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	y.mesh = pm
	y.position.y = -0.05
	var ym := StandardMaterial3D.new()
	ym.albedo_color = Color(0.60, 0.52, 0.36)
	ym.roughness = 1.0
	y.material_override = ym
	add_child(y)
	var cam := Camera3D.new()
	cam.fov = 72.0
	cam.far = 1000.0
	add_child(cam)
	cam.make_current()
	var yal := OS.get_environment("YALNIZ")
	for k: String in (Array(yal.split(",")) if yal != "" else ["kuyruk", "siper", "depo", "boydan", "kapak"]):
		var v: Array = BK.KARE.get(k, BK.EK.get(k, []))
		if v.is_empty():
			continue
		ekran.rotation.x = deg_to_rad(78.0) if v[2] else 0.0
		cam.position = v[0]
		cam.look_at(v[1])
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.9)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

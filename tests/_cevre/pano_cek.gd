extends Node3D
## Bir yerden dört yanın resmi (küp yüzleri): web demosunun uzak manzarası buradan çekilir (arac tarafında 360° resme çevrilir).
## Koşu: arac/sahne_kare.sh pano pano_cek.tscn bolge=horn_wall_o yer="0,11.25,62.6;…" boy=512
## Kare: C:/oyun/kare/pano/<bolge>_<sıra>_<yüz>.png

func _ready() -> void:
	var p := {"bolge": "horn_wall_o", "yer": "0,11.25,62.6", "boy": "512"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			p[a.get_slice("=", 0)] = a.get_slice("=", 1)
	SiegeField.world_on = true
	IstBaglama.acik = p.get("ayrinti", "1") == "1"
	var blak: Node3D = null
	if p["bolge"] == "blak":      # 30. bölümün kendi sahnesi (saray, avlu, sur dibi), gündüz
		blak = Blachernae.new()
		blak.set("in_world", true)
		add_child(blak)
		for n in 5:
			await get_tree().process_frame
		blak.call("make_day")
		for c in blak.get_children():
			if c is WorldEnvironment:      # uzak şehir puslu kalmasın
				(c as WorldEnvironment).environment.fog_density *= float(p.get("pus", "0.25"))
		for n in 5:
			await get_tree().process_frame
	else:
		World1453.build(self, p["bolge"], [], false)
	for n in get_tree().get_nodes_in_group("sonra_kur"):
		n.call("bitir")
	if blak == null:
		_gunduz(p)
	var boy := int(p["boy"])
	var sv := SubViewport.new()
	sv.size = Vector2i(boy, boy)
	sv.msaa_3d = Viewport.MSAA_4X
	sv.world_3d = get_viewport().find_world_3d()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var k := Camera3D.new()
	k.fov = 90.0
	k.near = float(p.get("yakin", "0.2"))
	k.far = 6000.0
	sv.add_child(k)
	k.current = true
	var gk := Camera3D.new()      # ayrıntı düzeyi ana kameradan seçilir
	add_child(gk)
	gk.current = true
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/pano")
	var ler: PackedStringArray = p["yer"].split(";")
	for i in ler.size():
		var y := ler[i].split_floats(",")
		k.global_position = Vector3(y[0], y[1], y[2])
		gk.global_position = k.global_position
		for n in int(p.get("bekle", "150")):
			await get_tree().process_frame
		var yuz := {"on": Vector3(0, 0, 0), "sag": Vector3(0, -90, 0), "arka": Vector3(0, 180, 0), "sol": Vector3(0, 90, 0), "ust": Vector3(90, 0, 0), "alt": Vector3(-90, 0, 0)}
		for ad: String in yuz:
			k.rotation_degrees = yuz[ad]
			gk.rotation = k.rotation
			for n in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			sv.get_texture().get_image().save_png("C:/oyun/kare/pano/%s_%d_%s.png" % [p["bolge"], i + int(p.get("ilk", "0")), ad])
		print("PANO ", p["bolge"], " ", i)
	print("PANO bitti")
	get_tree().quit()


## Bölümlerin gündüzü (Blachernae.make_day ile aynı renkler); güneş alçalmış ikindi
func _gunduz(p: Dictionary) -> void:
	var g := Night.environment(self, 0.0012)
	for c in get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			var sm := e.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = Color("4a86c8")
			sm.sky_horizon_color = Color("e6d8c0")
			sm.ground_horizon_color = Color("a89878")
			Look.refresh(c)
			e.ambient_light_color = Color("c8ccd4")
		elif c is SkyBody:
			(c as SkyBody).visible = false
	g.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	g.light_color = Color("ffe6bf")
	g.light_energy = 1.35
	g.rotation_degrees = Vector3(float(p.get("egim", "-30")), float(p.get("yon", "150")), 0)
	Night.mesaleler(self, false)

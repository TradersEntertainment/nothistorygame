extends RefCounted
## Kalabalık ağının sadeleşme basamakları: önde eski (sol) ve yeni (sağ) kişiler; bedel aynı kamerada iki hâlle ölçülür
const P := preload("res://scripts/npc/g_deri_pisir.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

static func _yer(ch: Node3D, x: float, z: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 12, z), Vector3(x, -14, z))
	var h := ch.get_world_3d().direct_space_state.intersect_ray(q)
	return h.get("position", Vector3(x, -3.2, z))

static func _ag(m: ArrayMesh, yeni: bool) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], P.lod_dizinleri_kisi(a) if yeni else P.lod_dizinleri(a))
	if m.surface_get_material(0):
		o.surface_set_material(0, m.surface_get_material(0))
	for k in m.get_meta_list():
		o.set_meta(k, m.get_meta(k))
	return o

static func _olc(ch: Node3D, ad: String) -> void:
	var vp := ch.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 20:
		await ch.get_tree().process_frame
	var g := 0.0
	var c := 0.0
	for i in 40:
		await ch.get_tree().process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 40.0
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp) / 40.0
	print("ORDLOD %s ucgen=%d cizim=%d gpu=%.1f cpu=%.1f" % [ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), g, c])

static func kur(ch: Node3D) -> void:
	var t := ch.get_tree()
	t.root.set_meta("ord_t", [load("C:/oyun/kare/ajan/ordugah/t_lod.gd"), load("C:/oyun/kare/ajan/ordugah/t_zemin.gd")])
	for n in t.root.get_children():      # çekim düğümü kendi süresinde oyunu kapatmasın: turu bu betik yürütür
		if n.get_script() and (n.get_script() as Script).resource_path.ends_with("kapak_aday.gd"):
			n.queue_free()
	await t.create_timer(4.0).timeout
	var l := [[Color("b3262d"), "bork", "", "sit_ground"], [Color("b3262d"), "bork", "spear", ""], [Color("8a6a4a"), "turban", "", "sohbet_dinle"], [Color("2f5fa8"), "bork", "", "sohbet_el"]]
	for i in l.size():
		var m: ArrayMesh = Crowd.ottoman(l[i][0], l[i][1], l[i][2], l[i][3])
		for y in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _ag(m, y == 1)
			mi.material_override = Crowd.mat_for(m)
			ch.add_child(mi)
			mi.global_position = _yer(ch, -11.0 + i * 0.95 + y * 4.4, 146.0)
			mi.rotation.y = 0.2
	for i in 4:
		Mutfak.cuval(ch, _yer(ch, -9.6 + i * 0.8, 144.4), Vector3(0.6, 0.55, 0.52), i * 60.0)
	var kam := Camera3D.new()
	kam.fov = 70
	kam.far = 3000
	ch.add_child(kam)
	var kay: Array = []
	for n in ch.get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm and mm.mesh is ArrayMesh and mm.mesh.has_meta("gderi"):
			kay.append([mm, mm.mesh])
	print("ORDLOD kume=", kay.size())
	var eski := {}
	var yeni := {}
	for k: Array in kay:
		if not eski.has(k[1]):
			eski[k[1]] = _ag(k[1], false)
			yeni[k[1]] = _ag(k[1], true)
	for v: Array in [[Vector3(12, -1.4, 139), Vector3(60, -3, 150), "dogu"], [Vector3(-22, -1.4, 137), Vector3(-80, -3, 142), "bati"], [Vector3(0, -1.4, 128), Vector3(0, -3, 200), "ordugah"]]:
		kam.look_at_from_position(v[0], v[1])
		for hal in 2:
			for k: Array in kay:
				(k[0] as MultiMesh).mesh = (eski if hal == 0 else yeni)[k[1]]
			kam.make_current()
			await _olc(ch, "%s %s" % [v[2], ["eski", "yeni"][hal]])
	kam.queue_free()
	print("ORDLOD bitti")
	for v: Array in [["lo1", Vector3(-7.4, -1.5, 142.2), Vector3(-7.4, -2.2, 146.0), 62], ["lo2", Vector3(-7.4, -1.5, 138.5), Vector3(-7.4, -2.2, 146.0), 38],
			["lo3", Vector3(-7.4, -1.5, 132.0), Vector3(-7.4, -2.2, 146.0), 22], ["lo4", Vector3(-8.4, -1.8, 142.8), Vector3(-8.4, -2.9, 144.6), 56],
			["ck4", Vector3(-9, -1.58, 140.1), Vector3(-22, -2.3, 128.5), 60]]:
		var k2 := Camera3D.new()
		k2.far = 3000
		k2.fov = v[3]
		t.root.add_child(k2)
		k2.look_at_from_position(v[1], v[2])
		if ch.get("player"):
			ch.player.visible = false
			ch.player.frozen = true
		for e in t.root.find_children("*", "CanvasLayer", true, false):
			(e as CanvasLayer).visible = false
		for i in 25:
			k2.current = true
			await t.process_frame
		await RenderingServer.frame_post_draw
		t.root.get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/28o_%s.jpg" % v[0], 0.94)
		k2.queue_free()
	print("ORDLOD kareler bitti")
	await (t.root.get_meta("ord_t")[1]).tur(ch, "28o", [["ort", "m", 12.0, 139.0, -110.0, -14.0], ["bat", "m", -22.0, 137.0, 100.0, -14.0], ["yer", "m", 40.0, 140.0, 200.0, -32.0]], [
		["24o", 14.0, [["tez", "o", Vector3(-12.2, 1.55, -5.1), Vector3(-12.2, 0.95, -6.75), 46],
			["bas", "p", 0.0, 0.0, 0.0, -12.0], ["mey", "c", 4.0, 14.0, 10.0, -14.0], ["yer", "c", 12.0, -14.0, 60.0, -34.0],
			["gece1", "o", Vector3(-4.5, 1.65, 1.0), Vector3(-16.0, 1.3, -3.5), 70], ["tuggece", "o", Vector3(1.0, 1.65, -44.0), Vector3(-0.5, 2.4, -62.0), 62],
			["", "k", func(c: Node) -> void:
				c.day.gunduz(true)
				c.day.sabah(), 2.5],
			["sabah1", "o", Vector3(-4.5, 1.65, 1.0), Vector3(-16.0, 1.3, -3.5), 70], ["tuggun", "o", Vector3(1.0, 1.65, -44.0), Vector3(-0.5, 2.4, -62.0), 62],
			["tugyak", "o", Vector3(-2.3, 1.65, -50.2), Vector3(-3.3, 2.0, -52.6), 60], ["tezgun", "o", Vector3(-11.9, 1.5, -5.4), Vector3(-12.05, 0.95, -6.75), 40]]],
		["10z", 10.0, [["", "k", func(c: Node) -> void: c._feast(), 16.0], ["g5", "w", Vector3(-5.0, 1.3, -8.9), Vector3(-5.7, 0.4, -6.7), 58], ["yem", "w", Vector3(-5.25, 1.0, -7.75), Vector3(-5.55, 0.4, -7.05), 42]]],
		["43o", 20.0, [["mey", "c", 4.0, 14.0, 10.0, -14.0], ["yer", "c", 12.0, -14.0, 60.0, -34.0]]],
		["25", 12.0, [["mey", "c", 4.0, 14.0, 10.0, -14.0], ["", "k", func(c: Node) -> void: c._liturgy(), 7.0], ["", "k", func(c: Node) -> void: c._on_interact("candle"), 6.0],
			["mum", "w", Vector3(-18.5, 1.65, -73.2), Vector3(-19.5, 1.2, -74.5), 34]]],
		["10", 10.0, [["ter", "w", Vector3(-1.0, 1.65, -38.4), Vector3(-3.5, 0.4, -40.6), 58]]],
		["20o", 12.0, [["bas", "p", 0.0, 0.0, 0.0, -12.0], ["ark", "p", 0.0, 3.0, 180.0, -14.0]]],
		["41o", 12.0, [["bas", "p", 0.0, 0.0, 0.0, -12.0], ["ark", "p", 0.0, 3.0, 180.0, -14.0]]],
		["22", 12.0, [["bas", "p", 0.0, 0.0, 0.0, -12.0], ["ark", "p", 0.0, 3.0, 180.0, -14.0]]]])
	print("ZM TUR BITTI")
	t.quit()

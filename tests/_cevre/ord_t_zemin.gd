extends RefCounted
## Zemin denemesi: aynı açılışta, aynı kamerada eski ve yeni gölgelendirici; birkaç bölüm art arda (kapak düğümü kaldırılır)
const Zemin := preload("res://scripts/level/zemin.gd")
const D := "C:/oyun/kare/ajan/ordugah/"

static func _yer(w: World3D, x: float, y: float, z: float) -> Vector3:
	var h := w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 9.0, z), Vector3(x, y - 25.0, z)))
	return h.get("position", Vector3(x, y, z))

static func _mats(t: SceneTree) -> Array:
	var s := {}
	for m in [Zemin.malzeme(), Zemin.v2_malzeme()]:
		s[m] = 1
	for n in t.root.find_children("*", "GeometryInstance3D", true, false):
		var l: Array = [(n as GeometryInstance3D).material_override]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				l.append((n as MeshInstance3D).get_active_material(i))
		for m in l:
			if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.get_file() in ["zemin.gdshader", "zemin_v2.gdshader"]:
				s[m] = 1
	return s.keys()

static func cek(ch: Node, ad: String, kams: Array) -> void:
	var t := Engine.get_main_loop() as SceneTree
	var w := t.root.find_world_3d()
	var pl = ch.get("player")
	var kok := Transform3D.IDENTITY
	for n in t.root.find_children("*", "Node3D", true, false):
		if n is CampDay:
			kok = (n as Node3D).global_transform
	var bas: Transform3D = pl.camera.global_transform if pl and pl.camera else Transform3D.IDENTITY
	if pl:
		pl.visible = false
		pl.frozen = true
	for e in t.root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	var k := Camera3D.new()
	k.far = 3000.0
	t.root.add_child(k)
	if pl and pl.camera:
		k.cull_mask = pl.camera.cull_mask
		k.attributes = pl.camera.attributes
	var ys := Shader.new()
	ys.code = FileAccess.get_file_as_string(D + "zemin_yeni.gdshader")
	var y2 := Shader.new()
	y2.code = FileAccess.get_file_as_string(D + "zemin_v2_yeni.gdshader")
	var ms := _mats(t)
	print("ZM %s malzeme=%d kok=%s bas=%s" % [ad, ms.size(), kok.origin, bas.origin])
	for v: Array in kams:
		if v[1] == "k":
			(v[2] as Callable).call(ch)
			await t.create_timer(float(v[3])).timeout
			for e in t.root.find_children("*", "CanvasLayer", true, false):
				(e as CanvasLayer).visible = false
			print("ZM kod %s" % v[0])
			continue
		if v[1] == "o" or v[1] == "w":
			var q: Vector3 = v[2]
			var h: Vector3 = v[3]
			if v[1] == "o":
				q = kok * (q + Vector3.UP * CampDay.height(q.x, q.z))
				h = kok * (h + Vector3.UP * CampDay.height(h.x, h.z))
			k.fov = float(v[4])
			k.look_at_from_position(q, h)
			if pl:
				pl.visible = false
				pl.frozen = true
				pl.global_position = q - Vector3.UP * 1.6
			for i in 40:
				k.current = true
				await t.process_frame
			await t.create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			t.root.get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/zm_%s_%s.jpg" % [ad, v[0]], 0.94)
			print("ZM kare %s_%s" % [ad, v[0]])
			continue
		var p: Vector3
		var yaw := deg_to_rad(float(v[4]))
		if v[1] == "p":
			var ys0 := bas.basis.get_euler().y
			p = bas.origin + Basis(Vector3.UP, ys0) * Vector3(v[2], 0, v[3])
			yaw += ys0
		elif v[1] == "c":
			p = kok * Vector3(v[2], 1.0, v[3])
			yaw += kok.basis.get_euler().y
		else:
			p = Vector3(v[2], 0, v[3])
		p = _yer(w, p.x, p.y, p.z) + Vector3.UP * 1.65
		k.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, deg_to_rad(float(v[5]))), p)
		k.fov = 70.0
		k.current = true
		if pl:
			pl.global_position = p - Vector3.UP * 1.65
		for hal in 2:
			var eski: Array = []
			if hal == 1:
				for m: ShaderMaterial in ms:
					eski.append([m, m.shader, m.get_shader_parameter("cakil_carpan"), m.get_shader_parameter("ordugah")])
					var cg := float(m.get_shader_parameter("cignenme")) if m.get_shader_parameter("cignenme") != null else 0.0
					var v2: bool = m.shader.resource_path.get_file() == "zemin_v2.gdshader"
					m.shader = y2 if v2 else ys
					if not v2 and absf(cg - 0.4) < 0.01:
						m.set_shader_parameter("cakil_carpan", 0.06)
						m.set_shader_parameter("ordugah", 1.0)
					elif not v2 and absf(cg - 0.45) < 0.01:
						m.set_shader_parameter("cakil_carpan", 0.08)
						m.set_shader_parameter("ordugah", 0.8)
			for i in 30:
				k.current = true
				await t.process_frame
			await t.create_timer(0.7).timeout
			await RenderingServer.frame_post_draw
			t.root.get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/zm_%s_%s_%s.jpg" % [ad, v[0], ["once", "sonra"][hal]], 0.93)
			for e: Array in eski:
				(e[0] as ShaderMaterial).shader = e[1]
				(e[0] as ShaderMaterial).set_shader_parameter("cakil_carpan", e[2])
				(e[0] as ShaderMaterial).set_shader_parameter("ordugah", e[3])
		print("ZM kare %s_%s %s" % [ad, v[0], p])
	k.queue_free()

static func tur(ch: Node, ad: String, kams: Array, liste: Array) -> void:
	var t := Engine.get_main_loop() as SceneTree
	await cek(ch, ad, kams)
	for s: Array in liste:
		ch.queue_free()
		for i in 6:
			await t.process_frame
		var t0 := Time.get_ticks_msec()
		ch = (load("res://scenes/chapter%s.tscn" % s[0]) as PackedScene).instantiate()
		t.root.add_child(ch)
		await t.create_timer(float(s[1])).timeout
		print("ZM %s acildi %d sn" % [s[0], (Time.get_ticks_msec() - t0) / 1000])
		await cek(ch, s[0], s[2])

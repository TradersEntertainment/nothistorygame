extends Node3D
## Kare içindeki bir pikselin hangi düğümden geldiğini bulur: o pikselin ışınına değen düğümleri tek tek kapatır
func _ready() -> void:
	_kos.call_deferred()
func _al() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
func _kos() -> void:
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	var d := IstDunya.build(self, false, Vector3(IstGeo.w2(-4440, 1420).x, 30, IstGeo.w2(-4440, 1420).y))
	var c := IstGeo.w2(-4440, 1420)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 70
	cam.far = 9000
	cam.position = Vector3(c.x, IstGeo.h(c.x, c.y) + 14.0, c.y)
	cam.rotation = Vector3(deg_to_rad(-22), deg_to_rad(-300), 0)
	cam.current = true
	d.izle = cam
	for i in 45:
		await get_tree().process_frame
	d.process_mode = Node.PROCESS_MODE_DISABLED
	var a := await _al()
	a.save_jpg("/tmp/claude-0/s/977169568003/scratchpad/kare/yirtik/sonda.jpg", 0.9)
	var pk := []
	for y in range(130, 160):
		for x in range(240, 340, 4):
			if a.get_pixel(x, y).get_luminance() > 0.78:
				pk.append(Vector2i(x, y))
	printerr("PIK beyaz=", pk.size())
	if pk.is_empty():
		get_tree().quit()
		return
	var p0: Vector2i = pk[pk.size() / 2]
	var o := cam.project_ray_origin(p0)
	var n := cam.project_ray_normal(p0)
	var ad: Array = []
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and (g.global_transform * g.get_aabb()).grow(0.5).intersects_segment(o, o + n * 90.0) != null:
			ad.append(g)
	printerr("PIK nokta=", p0, " aday=", ad.size())
	var r0 := a.get_pixelv(p0)
	while ad.size() > 1:
		var yari := ad.slice(0, ad.size() / 2)
		var l := yari.map(func(g: GeometryInstance3D) -> int: return g.layers)
		for g: GeometryInstance3D in yari: g.layers = 0
		var b := await _al()
		for i in yari.size(): yari[i].layers = l[i]
		var r1 := b.get_pixelv(p0)
		var degisti := absf(r1.r - r0.r) + absf(r1.g - r0.g) + absf(r1.b - r0.b) > 0.12
		ad = yari if degisti else ad.slice(ad.size() / 2)
		printerr("PIK kalan=", ad.size(), " ", r0.to_html(false), " ", r1.to_html(false))
	var g: GeometryInstance3D = ad[0]
	var mt: Material = g.material_override
	if mt == null and g is MeshInstance3D: mt = (g as MeshInstance3D).get_active_material(0)
	printerr("PIK BULUNDU %s ag=%s mat=%s %s" % [g.get_path(), g.get("mesh"), mt, (mt as ShaderMaterial).shader.resource_path + (mt as ShaderMaterial).shader.code.left(300).replace("\n", " ") if mt is ShaderMaterial else mt.get("albedo_color") if mt else ""])
	if mt is ShaderMaterial:
		for u: Dictionary in (mt as ShaderMaterial).shader.get_shader_uniform_list():
			printerr("PIK   ", u["name"], " = ", (mt as ShaderMaterial).get_shader_parameter(u["name"]))
	get_tree().quit()

extends Node3D
## Toz, duman, buğu topakları (Vfx.puf): her etki yan yana, iki anda. godot ... res://tests/_kalkan/duman_kare.tscn -- kareler=dizin ek=ad [gece=1]
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	var gece := _arg("gece") != ""
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("10141f") if gece else Color("8fb0cc")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8090b0") if gece else Color("c8d4e4")
	e.ambient_light_energy = 0.25 if gece else 0.6
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 48, 0)
	g.light_energy = 0.25 if gece else 1.3
	g.light_color = Color("a0b4e0") if gece else Color("fff0d8")
	g.shadow_enabled = true
	add_child(g)
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	z.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color("8a7a5c")
	z.material_override = zm
	add_child(z)
	var k := Camera3D.new()
	k.fov = 50.0
	add_child(k)
	k.look_at_from_position(Vector3(0, 3.2, 15), Vector3(0, 2.6, 0))
	k.make_current()
	Vfx.smolder(self, Vector3(9.5, 0, 0), 0.6, false)
	Vfx.steam(self, Vector3(6.5, 1.0, 3.0))
	await get_tree().create_timer(1.0).timeout
	Vfx.masonry(self, Vector3(-9.0, 2.5, 0), 0.6)
	Vfx.dust(self, Vector3(-4.6, 0.2, 2), 0.7)
	Vfx.ledge(self, Vector3(-1.6, 2.4, 3))
	Vfx.explosion(self, Vector3(2.6, 0.2, -4), 0.6)
	Vfx.gun_blast(self, Vector3(2.0, 1.5, -26), Vector3.ZERO.x + 1.0, Vector3.INF, not gece)
	for t in [0.35, 0.6, 1.2]:
		await get_tree().create_timer(t).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/duman_%s_%d.jpg" % [_arg("kareler"), _arg("ek"), int(t * 100)], 0.92)
	get_tree().quit()

extends Node3D
const ISIK := preload("res://scripts/level/isik.gd")
var kamera: Camera3D
var kureler: Array = []
func kare(ad: String) -> void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("res://%s.png" % ad.replace(" ", "_"))
	var s := ""
	for k: Node3D in kureler:
		var p := kamera.unproject_position(k.global_position + Vector3(0.12, 0.25, 0.4))
		var c := im.get_pixel(int(p.x), int(p.y))
		s += " %.3f,%.3f,%.3f" % [c.r, c.g, c.b]
	print("DENE %-26s%s" % [ad, s])
func _ready() -> void:
	kamera = Camera3D.new(); add_child(kamera); kamera.position = Vector3(0, 1.2, 6); kamera.fov = 40
	var we := WorldEnvironment.new(); var e := Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color("3a7fc4"); sm.sky_horizon_color = Color("c4dceb"); sm.ground_horizon_color = Color("cfc4aa"); sm.ground_bottom_color = Color("7a6a50")
	sky.sky_material = sm; e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.44; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 0.88
	e.fog_enabled = true; e.fog_density = 0.0042; e.fog_light_color = Color("d8d4c4")
	we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, -30, 0); sun.light_color = Color("ffe9c7"); sun.light_energy = 1.25; add_child(sun)
	var yer := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); yer.mesh = pm; var ym := StandardMaterial3D.new(); ym.albedo_color = Color("a89a7c"); yer.material_override = ym; add_child(yer)
	var renk := [Color("c8bfae"), Color("d8a07a"), Color("7a2a24"), Color("e8c070"), Color("404048")]
	for i in 5:
		var mi := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.5; sp.height = 1.0; mi.mesh = sp; mi.position = Vector3(-2.4 + i * 1.2, 0.5, 0)
		var m := StandardMaterial3D.new(); m.albedo_color = renk[i]; m.roughness = [1.0, 0.7, 0.9, 0.35, 0.5][i]; m.metallic = 1.0 if i == 3 else 0.0
		if i == 0: m.uv1_triplanar = true; m.uv1_world_triplanar = true; var nt := NoiseTexture2D.new(); nt.noise = FastNoiseLite.new(); m.albedo_texture = nt; m.metallic_specular = 0.0
		mi.material_override = m; add_child(mi); kureler.append(mi)
	kureler.append(yer)
	await get_tree().create_timer(1.0).timeout
	await kare("motor golgesiz")
	sun.shadow_enabled = true
	await kare("motor golgeli")
	ISIK.kur(self)
	await kare("bizim golgeli")
	print(ISIK.ornek.sayac)
	sun.shadow_enabled = false
	await kare("bizim golgesiz")
	sun.shadow_enabled = true
	await ISIK.ornek.onceye_don()
	await kare("geri donus")
	get_tree().quit()

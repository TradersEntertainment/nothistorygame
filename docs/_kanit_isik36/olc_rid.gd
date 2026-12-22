extends Node3D
const K := """
shader_type spatial;
uniform vec4 albedo : source_color;
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float roughness;
void fragment() { ALBEDO = albedo.rgb * texture(texture_albedo, UV).rgb; ROUGHNESS = roughness; IRRADIANCE = vec4(0.5,0.5,0.5,1.0); RADIANCE = vec4(vec3(0.001), 1.0); }
void light() { DIFFUSE_LIGHT += vec3(0.0,0.0,1.0) * 0.1; }
"""
var m: StandardMaterial3D
func kare(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var c := im.get_pixel(im.get_width() / 2, im.get_height() / 2)
	print("RID %-40s %.3f %.3f %.3f" % [ad, c.r, c.g, c.b])
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0, 3)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5
	env.environment = e; add_child(env)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4, 4); mi.mesh = q; add_child(mi)
	m = StandardMaterial3D.new(); m.albedo_color = Color(0.8, 0.4, 0.4); m.roughness = 0.7
	var im := Image.create(4, 4, false, Image.FORMAT_RGB8); im.fill(Color(0.5, 1, 1)); m.albedo_texture = ImageTexture.create_from_image(im)
	mi.mesh.surface_set_material(0, m)
	var d := DirectionalLight3D.new(); add_child(d); d.shadow_enabled = true; d.light_energy = 0.5
	await kare("motor golgelendiricisi")
	var sh := Shader.new(); sh.code = K
	RenderingServer.material_set_shader(m.get_rid(), sh.get_rid())
	await kare("RID'e bizimki (doku+renk korunmali)")
	m.albedo_color = Color(0.4, 0.8, 0.4)
	await kare("albedo_color degisti (yesile)")
	var m2 := m.duplicate(); mi.material_override = m2
	await kare("kopya (motora doner)")
	mi.material_override = null
	m.emission_enabled = true
	await kare("ozellik degisti (motora doner)")
	RenderingServer.material_set_shader(m.get_rid(), sh.get_rid())
	await kare("yeniden bizimki")
	print("RID params ", RenderingServer.material_get_param(m.get_rid(), "roughness"), " ", RenderingServer.material_get_param(m.get_rid(), "uv1_scale"))
	get_tree().quit()

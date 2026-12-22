extends Node3D
# Geçiş ayrımı: SPECULAR_LIGHT.x > 0 → taban geçişi (RADIANCE = küçük sabit), 0 → ek (gölgeli ışık) geçişi.
# Renk: taban geçişi ışığı KIRMIZI, ek geçiş ışığı YEŞİL yazar.
const K := """
shader_type spatial;
void fragment() { ALBEDO = vec3(1.0); ROUGHNESS = 1.0; IRRADIANCE = vec4(0.0,0.0,0.0,1.0); RADIANCE = vec4(vec3(0.001), 1.0); }
void light() {
	bool taban = SPECULAR_LIGHT.x > 0.0;
	DIFFUSE_LIGHT += (taban ? vec3(1.0,0.0,0.0) : vec3(0.0,1.0,0.0)) * 0.4 * ATTENUATION;
}
"""
func kare(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); var c := im.get_pixel(im.get_width() / 2, im.get_height() / 2)
	print("GECIS %-28s taban=%.3f ek=%.3f" % [ad, c.r, c.g])
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0, 3)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e; add_child(env)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4, 4); mi.mesh = q; add_child(mi)
	var sh := Shader.new(); sh.code = K
	var m := ShaderMaterial.new(); m.shader = sh; mi.material_override = m
	var d := DirectionalLight3D.new(); add_child(d); d.visible = false
	var o := OmniLight3D.new(); o.position.z = 1.5; o.omni_range = 6; add_child(o); o.visible = false
	var s := SpotLight3D.new(); s.position.z = 2; s.spot_range = 6; add_child(s); s.visible = false
	await kare("isiksiz")
	for gol: bool in [false, true]:
		for l: Light3D in [d, o, s]:
			l.visible = true; l.shadow_enabled = gol
			await kare("%s golge=%s" % [l.get_class(), gol])
			l.visible = false
	d.visible = true; o.visible = true; s.visible = true; d.shadow_enabled = true; o.shadow_enabled = false; s.shadow_enabled = false
	await kare("gunes golgeli + 2 golgesiz")
	get_tree().quit()

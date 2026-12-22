extends Node3D
const K := """shader_type spatial;
render_mode ambient_light_disabled;
uniform vec3 alb; uniform float ort; uniform int kip; uniform float poz;
varying vec3 is_l;
vec3 dog(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 c) { c = max(c, vec3(0.0)); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
vec3 T(vec3 x) { if (kip == 2) { return cik(x * poz); } x *= poz; vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) { if (kip == 2) { return dog(y) / poz; }
	vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333; vec3 a = 0.88 * (f - 1.0); vec3 b = 0.6 * f - 0.06;
	return (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a) / poz; }
void fragment() { is_l = alb * ort; ALBEDO = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = cik(is_l); }
void light() { vec3 g = LIGHT_COLOR * ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) * alb / PI; SPECULAR_LIGHT += kip == 0 ? g : max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)); }
"""
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0, 3)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; env.environment = e; add_child(env)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4, 4); mi.mesh = q; add_child(mi)
	var s := Shader.new(); s.code = K; var m := ShaderMaterial.new(); m.shader = s; mi.material_override = m
	m.set_shader_parameter("alb", Vector3(0.448, 0.319, 0.214)); m.set_shader_parameter("ort", 0.25)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-20, 10, 0); l.light_energy = 0.7; add_child(l)
	for du: Array in [["duz", false, false, 0, 1.0], ["duz_poz.85", false, false, 0, 0.85], ["parlama", true, false, 0, 0.85], ["ayar", false, true, 0, 0.85], ["ikisi", true, true, 0, 0.85], ["ikisi_agx", true, true, 3, 0.85]]:
		e.glow_enabled = du[1]; e.adjustment_enabled = du[2]; e.adjustment_contrast = 1.05; e.tonemap_mode = Environment.TONE_MAPPER_AGX if du[3] == 3 else Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = du[4]
		m.set_shader_parameter("poz", du[4])
		var sat := "OLC %-10s" % du[0]
		for v: Array in [["dogru", false, 0], ["bugun", true, 0], ["filmic", true, 1], ["srgb", true, 2]]:
			l.shadow_enabled = v[1]; m.set_shader_parameter("kip", v[2])
			for i in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var c := get_viewport().get_texture().get_image().get_pixel(100, 75)
			sat += " | %s %.3f %.3f %.3f" % [v[0], c.r, c.g, c.b]
		print(sat)
	get_tree().quit()

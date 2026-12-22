extends Node3D
# Aynı mat gri levha: ortam A + güneş G. gölgeli/gölgesiz, düz malzeme / light() düzeltmeli. Merkez piksel basılır.
const DUZ := """
shader_type spatial;
render_mode ambient_light_disabled;
uniform vec3 alb = vec3(0.5); uniform vec3 ort = vec3(0.1); uniform float poz = 1.0; uniform bool duzelt = false;
varying vec3 is_l;
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); vec3 s = 1.055 * pow(e, vec3(0.41666667)); for (int i = 0; i < 3; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878); return s; }
vec3 T(vec3 x) { x *= poz; vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) { vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333, a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06, c = 0.06 * f - 0.002; return (-b - sqrt(max(b * b - 4.0 * a * c, vec3(0.0)))) / (2.0 * a) / poz; }
void fragment() { ALBEDO = cik(alb); ROUGHNESS = 1.0; SPECULAR = 0.0; is_l = alb * ort; EMISSION = cik(is_l); }
void light() {
	vec3 g = LIGHT_COLOR / PI * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	if (duzelt) { vec3 al = max(alb, vec3(1e-3)); g = max(Ti(T(is_l + al * g) - T(is_l)), vec3(0.0)) / al; }
	DIFFUSE_LIGHT += g;
}
"""
func _ready() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0, 3)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 1.0
	env.environment = e; add_child(env)
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4, 4); mi.mesh = q; add_child(mi)
	var sh := Shader.new(); sh.code = DUZ
	var m := ShaderMaterial.new(); m.shader = sh; mi.material_override = m
	var l := DirectionalLight3D.new(); add_child(l); l.rotation_degrees = Vector3(0, 0, 0)
	for p: Array in [[0.4, 1.2], [0.2, 0.8], [0.6, 0.4]]:
		for d: Array in [["yalniz ortam", false, false, 0.0], ["yalniz gunes golgeli", true, false, -1.0], ["golgesiz", false, false, 1.0], ["golgeli", true, false, 1.0], ["golgeli+duzeltme", true, true, 1.0]]:
			m.set_shader_parameter("ort", Vector3.ONE * (0.0 if d[3] < 0.0 else float(p[0])))
			l.light_energy = p[1] * absf(d[3]); l.visible = d[3] != 0.0; l.shadow_enabled = d[1]; m.set_shader_parameter("duzelt", d[2])
			for i in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); var c := im.get_pixel(im.get_width() / 2, im.get_height() / 2)
			print("OLC ortam=%.1f gunes=%.1f %-22s %.3f" % [p[0], p[1], d[0], c.r])
	get_tree().quit()

extends MultiMeshInstance3D
## Yıldızlar kamerayla birlikte taşınır (sonsuzda gibi durur, oyuncu yürüyünce kaymaz).
## Gökyüzü aydınlanınca (gündüz, şafak) solar: gündüz gökte yıldız görünmesin.
## Oylama 1: iri kare beneklerdi ve uzak surların önünde çiziliyordu. Şimdi yumuşak yuvarlak ışık, hafif göz kırpma,
## ufka doğru sönme; küre kameranın görüş sınırına yakın (surlar, tepeler önde kalır).

const KOD := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
varying float v_e; varying float v_uf;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 k = INV_VIEW_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
	v_uf = smoothstep(0.03, 0.3, normalize(o - k).y);
	v_e = fract(dot(normalize(o - k), vec3(127.1, 311.7, 74.7)));
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = exp(-r * r * 9.0) + 0.22 * exp(-r * r * 2.6);
	a *= 1.0 - smoothstep(0.8, 1.0, r);
	a *= 0.82 + 0.18 * sin(TIME * (1.5 + 3.0 * v_e) + v_e * 40.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(a * COLOR.a * v_uf, 0.0, 1.0);
}"

var _sky: ProceduralSkyMaterial


## 1200 yıldız: çoğu sönük, azı parlak (kadir dağılımı)
static func ag() -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 1200
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var el := asin(rng.randf_range(0.03, 1.0))
		var dir := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
		var par := pow(rng.randf(), 5.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.9, 4.6, par)), dir * 420.0))
		var c := Color("fffbf0").lerp([Color("b4ccff"), Color("ffd8a8")][i % 2], rng.randf() * 0.6)
		c.a = lerpf(0.28, 1.0, sqrt(par)) * rng.randf_range(0.7, 1.0)
		mm.set_instance_color(i, c)
	return mm


func _ready() -> void:
	multimesh = ag()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = KOD
	m.render_priority = -100
	material_override = m
	ignore_occlusion_culling = true
	for c in get_parent().get_children():
		if c is WorldEnvironment and (c as WorldEnvironment).environment and (c as WorldEnvironment).environment.sky:
			_sky = (c as WorldEnvironment).environment.sky.sky_material as ProceduralSkyMaterial


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		global_position = cam.global_position
		scale = Vector3.ONE * maxf(1.0, cam.far * 0.93 / 420.0)
	if _sky:
		visible = _sky.sky_top_color.get_luminance() < 0.22

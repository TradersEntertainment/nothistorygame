extends Node3D
## DÖNÜŞ PENCERESİ: havada açılan ışık girdabı. Garajdaki makinenin ışığının aynısı; 1453'te Tolga'nın önünde, Büro deposunda makinenin
## halkalarının içinde açılır, kaçınca söner. class_name YOK: preload ile.
##   var p := preload("res://scripts/level/pencere_isik.gd").new(); ust.add_child(p); p.boy = 2.2; p.ac(1.2)

var boy := 2.0
var guc := 0.0
var _mat: ShaderMaterial
var _isik: OmniLight3D
var _t := 0.0

const KOD := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float amount = 0.0;
void fragment() {
	vec2 uv = UV - 0.5;
	float r = length(uv) * 2.0 / max(amount, 0.05);      // açılırken ortadan büyür
	float a = atan(uv.y, uv.x);
	float sw = 0.5 + 0.5 * sin(a * 5.0 + r * 16.0 - TIME * 9.0);
	float disc = smoothstep(1.0, 0.55, r);
	float kenar = smoothstep(0.80, 0.93, r) * smoothstep(1.0, 0.93, r);
	vec3 col = mix(vec3(0.20, 0.72, 1.0), vec3(1.0, 0.96, 0.85), smoothstep(0.45, 0.0, r));
	float k = (disc * (0.25 + 0.55 * sw) + kenar * 0.8) * amount;
	ALBEDO = col * k * 1.6;
	ALPHA = clamp(k, 0.0, 1.0);
}
"""


func _ready() -> void:
	name = "Pencere"
	var q := QuadMesh.new()
	q.size = Vector2(boy, boy)
	var m := MeshInstance3D.new()
	m.mesh = q
	var sh := Shader.new()
	sh.code = KOD
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_isik = OmniLight3D.new()
	_isik.light_color = Color("7ad8ff")
	_isik.light_energy = 0.0
	_isik.omni_range = boy * 3.2
	_isik.position = Vector3(0, 0, 0.3)
	add_child(_isik)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("amount", guc)
	_isik.light_energy = guc * (1.7 + 0.25 * sin(_t * 9.0))
	visible = guc > 0.01


func ac(sure: float) -> void:
	create_tween().tween_property(self, "guc", 1.0, sure).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func kapan(sure: float) -> void:
	create_tween().tween_property(self, "guc", 0.0, sure).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

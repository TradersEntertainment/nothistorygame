extends ColorRect
## ASCI 44: menülerin arkasındaki canlı resim. Oyunun kendi 3B garajından çekilmiş kare + derinlik haritası: kamera süzülür gibi
## kayar, Zamanatör'ün çekirdeği soluk alır, cam tüpler ve lamba titrer, ışıkta toz uçar. Eskiden düz 2B çizgi film resmiydi.
## class_name YOK: preload ile kullanılır.  var r := CanliResim.new(); r.kur(parlaklik); ekle

const RESIM := "res://assets/art/menu/garaj.jpg"
const DERIN := "res://assets/art/menu/garaj_derin.png"
const KOD := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D resim : filter_linear, repeat_disable;
uniform sampler2D derin : filter_linear, repeat_disable;
uniform vec2 boy = vec2(1600.0, 900.0);
uniform float zaman = 0.0;
uniform float kis = 1.0;
const vec2 CEK = vec2(0.5935, 0.4385);      // çekirdeğin resimdeki yeri

void fragment() {
	float o = (boy.x / boy.y) / (16.0 / 9.0);
	vec2 uv = UV - 0.5;
	uv *= o > 1.0 ? vec2(1.0, 1.0 / o) : vec2(o, 1.0);
	uv = uv * (0.945 - 0.012 * sin(zaman * 0.07)) + 0.5;
	vec2 kay = vec2(sin(zaman * 0.13) * 0.021, sin(zaman * 0.09 + 1.0) * 0.007);
	vec2 p = uv;
	for (int i = 0; i < 7; i++) {
		p = mix(p, uv + kay * (texture(derin, p).r - 0.25), 0.6);
	}
	vec3 c = texture(resim, p).rgb;
	float d = texture(derin, p).r;
	// çekirdek: ağır bir soluk, üstünde ince bir titreme; ışığı arkadaki duvara ve halkalara vurur, öndekilere değmez
	float sol = 0.5 + 0.5 * sin(zaman * 1.3);
	float ince = 0.5 + 0.5 * sin(zaman * 13.0) * sin(zaman * 7.3);
	vec2 q = (p - CEK) * vec2(1.78, 1.0);
	float uz = dot(q, q);
	float arka = 1.0 - smoothstep(0.35, 0.6, d);
	c += vec3(0.24, 0.95, 0.78) * exp(-uz * 9.0) * (0.02 + 0.13 * sol + 0.02 * ince) * (0.25 + c) * (0.2 + 0.8 * arka);
	c += vec3(0.75, 1.0, 0.95) * exp(-uz * 900.0) * (0.10 + 0.22 * sol);
	// turkuaz cam tüpler ve pistin halkası: çekirdekle birlikte parlar
	float cam = smoothstep(0.55, 0.85, c.g) * smoothstep(0.04, 0.2, c.g - c.r);
	c *= 1.0 + cam * (0.10 * sol + 0.07 * ince - 0.05);
	vec2 k = UV - 0.5;
	c *= 1.0 - dot(k, k) * 0.55;
	COLOR = vec4(c * kis, 1.0);
}
"""

var _m: ShaderMaterial
var _t := 0.0


static func var_mi() -> bool:
	return ResourceLoader.exists(RESIM) and ResourceLoader.exists(DERIN)


func kur(kis := 1.0, toz := true) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sh := Shader.new()
	sh.code = KOD
	_m = ShaderMaterial.new()
	_m.shader = sh
	_m.set_shader_parameter("resim", load(RESIM))
	_m.set_shader_parameter("derin", load(DERIN))
	_m.set_shader_parameter("kis", kis)
	material = _m
	if toz:
		_toz(34, 0.055, Color(0.62, 1.0, 0.9), Vector2(0.6, 0.45), Vector2(0.26, 0.38))
		_toz(16, 0.075, Color(1.0, 0.84, 0.6), Vector2(0.14, 0.4), Vector2(0.14, 0.3))


## Işıkta ağır ağır süzülen toz
func _toz(n: int, k: float, renk: Color, yer: Vector2, yari: Vector2) -> void:
	var c := CPUParticles2D.new()
	c.amount = n
	c.lifetime = 11.0
	c.preprocess = 11.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.direction = Vector2(0.4, -1.0)
	c.spread = 180.0
	c.gravity = Vector2(0.4, -0.7)
	c.initial_velocity_min = 2.0
	c.initial_velocity_max = 9.0
	c.scale_amount_min = k * 0.6
	c.scale_amount_max = k * 1.6
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(renk, 0.0), Color(renk, 0.42), Color(renk, 0.3), Color(renk, 0.0)])
	c.color_ramp = g
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gg.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	gt.gradient = gg
	c.texture = gt
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	c.material = cm
	add_child(c)
	var yerles := func() -> void:
		c.position = size * yer
		c.emission_rect_extents = size * yari
	yerles.call()
	resized.connect(yerles)


func _process(delta: float) -> void:
	_t += delta
	if _m:
		_m.set_shader_parameter("zaman", _t)
		_m.set_shader_parameter("boy", size)

class_name TitleBackdrop
extends CanvasLayer
## Başlık ve ana menünün arkası: son hücum gecesi (26o'nun kendi sahnesinden 2560×1440 kare + derinlik haritası).
## ASCI 44: eskiden burada LandWalls'ın süssüz hâli (düz kutu kuleler) canlı kuruluyordu; oyuncunun ilk gördüğü kare
## oyunun en çirkin karesiydi, menü de geç açılıyordu. Artık görüntü derinliğe göre kayar (kamera süzülür gibi), meşaleler
## titrer, duman ve kıvılcım akar, uzakta top ateşlenir. HUD'un (katman 10) altında, garajın üstündedir.

const RESIM := "res://assets/art/menu/kusatma.jpg"
const DERIN := "res://assets/art/menu/kusatma_derin.png"
const KOD := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D resim : filter_linear, repeat_disable;
uniform sampler2D derin : filter_linear, repeat_disable;
uniform vec2 boy = vec2(1600.0, 900.0);
uniform float zaman = 0.0;
uniform float parla = 0.0;            // top ateşi: 1 → 0
uniform vec2 top_yer = vec2(0.2, 0.8);

float rast(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rast(i), rast(i + vec2(1.0, 0.0)), f.x), mix(rast(i + vec2(0.0, 1.0)), rast(i + vec2(1.0, 1.0)), f.x), f.y);
}
float bulut(vec2 p) {
	float s = 0.0; float g = 0.5;
	for (int i = 0; i < 4; i++) { s += gur(p) * g; p = p * 2.03 + vec2(1.7, 9.2); g *= 0.5; }
	return s;
}

void fragment() {
	// ekranı kapla (oran korunur), hafif yakınlaş
	float o = (boy.x / boy.y) / (16.0 / 9.0);
	vec2 uv = UV - 0.5;
	uv *= o > 1.0 ? vec2(1.0, 1.0 / o) : vec2(o, 1.0);
	uv = uv * (0.93 - 0.012 * sin(zaman * 0.05)) + 0.5;
	// kamera süzülür: yakın olan çok, sur az, gök hiç kaymaz
	vec2 kay = vec2(sin(zaman * 0.11) * 0.034, sin(zaman * 0.083 + 1.0) * 0.011);
	vec2 p = uv;
	for (int i = 0; i < 7; i++) {
		p = mix(p, uv + kay * (texture(derin, p).r - 0.1), 0.6);
	}
	vec3 c = texture(resim, p).rgb;
	float d = texture(derin, p).r;
	// meşale ve ateş: sıcak pikseller kendi yerinde titrer
	float sicak = smoothstep(0.16, 0.5, c.r - c.b * 0.9);
	vec2 h = floor(p * vec2(26.0, 15.0));
	float tit = gur(vec2(zaman * 7.0 + rast(h) * 40.0, rast(h.yx) * 9.0));
	c *= 1.0 + sicak * (tit * 0.75 - 0.25);
	// sur dibinde sürünen duman (göğe taşmaz)
	float yer = smoothstep(0.28, 0.62, p.y) * step(0.02, d);
	float dm = bulut(p * vec2(4.2, 6.5) + vec2(-zaman * 0.035, zaman * 0.02)) * bulut(p * vec2(2.1, 3.0) + vec2(zaman * 0.02, 3.0));
	vec3 dr = mix(vec3(0.16, 0.19, 0.33), vec3(0.62, 0.36, 0.2), smoothstep(0.55, 1.0, p.y) * 0.5);
	c = mix(c, dr, clamp(dm * 1.1 - 0.16, 0.0, 0.42) * yer);
	// top ateşi: sıcak ışık surun yüzüne vurur, uzaklaştıkça söner
	vec2 q = (p - top_yer) * vec2(1.6, 1.0);
	c += parla * vec3(1.0, 0.55, 0.25) * exp(-dot(q, q) * 5.0) * (0.05 + step(0.02, d) * (0.12 + c * 1.6));
	// karanlıkta ayrıntı seçilsin; kenarlar hafif koyu
	c = pow(max(c, vec3(0.0)), vec3(0.86)) * 1.06;
	vec2 k = UV - 0.5;
	c *= 1.0 - dot(k, k) * 0.7;
	COLOR = vec4(c, 1.0);
}
"""

var _m: ShaderMaterial
var _r: ColorRect
var _t := 0.0
var _top_t := 5.0
var _parla := 0.0
var _root_3d_off := false


func _ready() -> void:
	layer = 5
	# Garaj (bölümün kendi 3B sahnesi) bu tam ekran katmanın altında kalıyor: boşuna çizilmesin
	var root := get_tree().root
	if not root.disable_3d:
		root.disable_3d = true
		_root_3d_off = true
	var sh := Shader.new()
	sh.code = KOD
	_m = ShaderMaterial.new()
	_m.shader = sh
	_m.set_shader_parameter("resim", load(RESIM))
	_m.set_shader_parameter("derin", load(DERIN))
	_r = ColorRect.new()
	_r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_r.material = _m
	add_child(_r)
	_kivilcim(46, 0.55, 1.0)
	_kivilcim(16, 1.1, 1.7)


## Alttan yükselen, rüzgârla savrulan kıvılcımlar
func _kivilcim(n: int, k: float, hiz: float) -> void:
	var c := CPUParticles2D.new()
	c.amount = n
	c.lifetime = 7.0 / hiz
	c.preprocess = 6.0
	c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	c.direction = Vector2(0.35, -1.0)
	c.spread = 22.0
	c.gravity = Vector2(9.0, -14.0)
	c.initial_velocity_min = 40.0 * hiz
	c.initial_velocity_max = 110.0 * hiz
	c.scale_amount_min = 0.1 * k
	c.scale_amount_max = 0.24 * k
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.72, 0.34, 0.95), Color(1.0, 0.42, 0.14, 0.7), Color(0.7, 0.16, 0.05, 0.0)])
	c.color_ramp = g
	var gt := GradientTexture2D.new()
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	gg.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	gt.gradient = gg
	c.texture = gt
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	c.material = cm
	add_child(c)
	var yerles := func() -> void:
		var b := _r.get_viewport_rect().size
		c.position = Vector2(b.x * 0.5, b.y * 0.96)
		c.emission_rect_extents = Vector2(b.x * 0.52, b.y * 0.1)
	yerles.call()
	_r.resized.connect(yerles)


func _exit_tree() -> void:
	if _root_3d_off and is_instance_valid(get_tree().root):
		get_tree().root.disable_3d = false
		_root_3d_off = false


func _process(delta: float) -> void:
	_t += delta
	_top_t -= delta
	_parla = move_toward(_parla, 0.0, delta * (1.6 if _parla > 0.4 else 0.5))
	if _top_t <= 0.0:
		_top_t = randf_range(10.0, 16.0)
		_parla = 1.0
		_m.set_shader_parameter("top_yer", Vector2(randf_range(0.1, 0.9), randf_range(0.6, 0.85)))
		Audio.sfx("top_uzak", -2.5, 0.93)
	_m.set_shader_parameter("zaman", _t)
	_m.set_shader_parameter("parla", _parla * (0.8 + 0.2 * sin(_t * 60.0)))
	_m.set_shader_parameter("boy", _r.size)

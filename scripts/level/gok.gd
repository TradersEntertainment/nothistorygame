extends RefCounted
## GÖK (oylama 1: "bulutsuz düz gökyüzü"): bulutsuz düz degrade göğe bulut örtüsü. Bir kez ekran kartında pişer
## (eş dikdörtgen izdüşüm, dikişsiz), sonra her sahnenin ProceduralSkyMaterial'ine sky_cover olarak takılır; renk ufuktan
## gelir: gündüz ak, akşam ve şafak ufuk renginde, gece ay ışığında belli belirsiz. Kendi örtüsü olan göğe dokunmaz.
## Bulut: bükülmüş yumuşak yığın, iki adımlı gölge (sırtlı gürültü şimşek gibi ak damarlar ve parça parça lekeler çıkarıyordu).
## Flame.update_day (GameState, 0,3 sn'de bir) çağırır. GDERI_GOK0=1: eskisi.

const KOD := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
const mat2 M = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
float fbm(vec2 p, int o) { float s = 0.0; float a = 0.5; float t = 0.0;
	for (int i = 0; i < o; i++) { s += a * n(p); t += a; p = M * p * 2.03 + 7.3; a *= 0.51; } return s / t; }
float kabar(vec2 p) { float s = 0.0; float a = 0.5; float t = 0.0;
	for (int i = 0; i < 4; i++) { float v = n(p); if (i > 0) { v = 1.0 - (2.0 * v - 1.0) * (2.0 * v - 1.0); } s += a * v; t += a; p = M * p * 2.11 + 7.3; a *= 0.5; } return s / t; }
float yog(vec2 p) {
	vec2 k = p + (vec2(fbm(p * 0.9 + 11.3, 4), fbm(p * 0.9 + vec2(-5.1, 2.7), 4)) - 0.5) * 0.55;
	return fbm(k * 1.05, 6) * 0.62 + kabar(k * 2.1 + 4.0) * 0.20 + (fbm(p * 0.38 + 3.7, 3) - 0.5) * 0.95 + 0.10; }
void fragment() {
	float bo = UV.x * TAU; float en = UV.y * PI;
	vec3 d = vec3(sin(bo) * sin(en), cos(en), cos(bo) * sin(en));
	float y = max(d.y, 0.0);
	vec2 p = d.xz / (y + 0.16) * 0.95;
	float v = yog(p);
	float a = smoothstep(0.555, 0.76, v) * 0.97;
	float g = clamp(0.60 + (v - yog(p + vec2(0.13, -0.09))) * 1.9 + (v - yog(p + vec2(0.30, -0.21))) * 0.9, 0.0, 1.0);
	float kalin = smoothstep(0.62, 0.94, v);
	float parlak = (0.74 + 0.26 * g) * (1.0 - 0.26 * kalin * (1.0 - g));
	a = max(a, smoothstep(0.42, 0.78, fbm(p * vec2(0.35, 1.1) + 20.0, 5)) * 0.16);
	a *= smoothstep(0.015, 0.16, d.y);
	COLOR = vec4(vec3(parlak), a);
}"

## Kit göğünün (ist_gok.gdshader) fırtına tavanı gürültüyü yön açısından okur; açı ±180°'de kapanmadığından ufuktan tepeye
## dümdüz dikey bir kesik vardı (24). Gürültünün kafesi çevrede tam sayı kez döndürülür: iki yanı birleşir. Gölgelendirici
## ortak kaynaktır, bir kez değişir; beklenen satırlar yoksa dokunulmaz.
static func dikissiz(s: Shader) -> void:
	if s == null or s.code.contains("float vnc(") or not s.code.contains("float vn2(vec2 p)") or not s.code.contains("\nvoid sky() {"):
		return
	var k := RegEx.create_from_string("vn2\\(vec2\\((az|ay_) \\* (\\d+\\.0)").sub(s.code, "vnc($2, vec2($1 * $2", true)
	s.code = k.replace("\nvoid sky() {", """
float vnc(float n, vec2 p) {      // vn2'nin yatayda n birimde bir yinelenen hâli
	vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = mod(i.x, n), b = mod(i.x + 1.0, n);
	return 0.5 + 0.72 * mix(mix(dot(g21(vec2(a, i.y)), f), dot(g21(vec2(b, i.y)), f - vec2(1.0, 0.0)), u.x),
		mix(dot(g21(vec2(a, i.y + 1.0)), f - vec2(0.0, 1.0)), dot(g21(vec2(b, i.y + 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}
void sky() {""")


static var _doku: ImageTexture
static var _pisiyor := false


static func guncelle(vp: Viewport, env: Environment) -> void:
	if env == null or env.background_mode != Environment.BG_SKY or env.sky == null:
		return
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	if sm == null or (sm.sky_cover != null and sm.sky_cover != _doku) or sm.has_meta("bulutsuz"):
		return
	if _doku == null:
		if not _pisiyor and DisplayServer.get_name() != "headless" and not OS.has_environment("GDERI_GOK0"):
			_pisiyor = true
			_pisir(vp)
		return
	var ust := sm.sky_top_color.get_luminance()
	var gun := smoothstep(0.06, 0.2, ust)
	var renk := sm.sky_horizon_color.lerp(Color.WHITE, 0.35 * gun)
	renk.a = lerpf(0.16, 0.72, gun)
	if sm.sky_cover != _doku:
		sm.sky_cover = _doku
		sm.sky_cover_modulate = renk
	elif not sm.sky_cover_modulate.is_equal_approx(renk) and _fark(sm.sky_cover_modulate, renk) > 0.02:
		sm.sky_cover_modulate = renk


static func _fark(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) + absf(a.a - b.a)


static func _pisir(vp: Viewport) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(2048, 1024)
	sv.disable_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cr := ColorRect.new()
	cr.size = Vector2(2048, 1024)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = KOD
	cr.material = m
	sv.add_child(cr)
	vp.get_tree().root.add_child.call_deferred(sv)
	await sv.tree_entered
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	sv.queue_free()
	if im == null or im.is_empty():
		return
	im.generate_mipmaps()
	_doku = ImageTexture.create_from_image(im)

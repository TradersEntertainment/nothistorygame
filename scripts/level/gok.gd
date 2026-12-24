extends RefCounted
## GÖK (oylama 1: "bulutsuz düz gökyüzü"): bulutsuz düz degrade göğe bulut örtüsü. Bir kez ekran kartında pişer
## (eş dikdörtgen izdüşüm, dikişsiz), sonra her sahnenin ProceduralSkyMaterial'ine sky_cover olarak takılır; renk ufuktan
## gelir: gündüz ak, akşam ve şafak ufuk renginde, gece ay ışığında belli belirsiz. Kendi örtüsü olan göğe dokunmaz.
## Flame.update_day (GameState, 0,3 sn'de bir) çağırır. GDERI_GOK0=1: eskisi.

const KOD := "shader_type canvas_item;
render_mode unshaded, blend_disabled;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float yigin(vec2 p) { float s = 0.0; float a = 0.5; mat2 m = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 6; i++) { float v = n(p); if (i > 1) { v = 1.0 - abs(v * 2.0 - 1.0); } s += a * v; p = m * p * 2.07 + 7.3; a *= 0.5; } return s; }
float yog(vec2 p) { float obek = n(p * 0.32 + 3.7); return yigin(p) + (obek - 0.5) * 0.42; }
void fragment() {
	float bo = UV.x * TAU; float en = UV.y * PI;
	vec3 d = vec3(sin(bo) * sin(en), cos(en), cos(bo) * sin(en));
	float y = max(d.y, 0.0);
	vec2 p = d.xz / (y + 0.16) * 0.95;
	float v = yog(p);
	float a = smoothstep(0.60, 0.80, v);
	float isikli = yog(p + vec2(0.16, -0.1));
	float g = clamp(0.62 + (v - isikli) * 2.6, 0.0, 1.0);
	float kalin = smoothstep(0.74, 1.0, v);
	float parlak = mix(1.0, 0.45, kalin * (1.0 - g)) * mix(0.62, 1.0, g);
	float tul = smoothstep(0.45, 0.8, yigin(p * vec2(0.5, 1.7) + 20.0)) * 0.22;
	a = max(a, tul);
	a *= smoothstep(0.015, 0.16, d.y);
	COLOR = vec4(vec3(parlak), a);
}"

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

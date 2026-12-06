// G30: hayvan modelinin malzemesi (HayvanModel). Karakter malzemesi gibi toon + kenar ışığı; doku deseni korunarak boyanır:
//  - don (G30b, TEK KURAL: HayvanModel.don_carpan): dokunun post pikselleri (az doygun) ÇARPMAYLA boyanır: renk = doku ×
//    don_carpan; çarpan kanal başına en çok ±%35 (sRGB), hedefin doygunluğu %30 düşük ve S ≤ 0,55. Deri dokusunun
//    ışık-gölge deseni olduğu gibi kalır (G30'da piksel istenen renge çevriliyordu: düz plastik). don_ac = 0: boyanmaz.
//    Doygun pikseller (eyer, örtü, püskül, yular) boyanmaz.
//  - örtü: kırmızı tonlu doygun pikseller (modelin kendi örtüsü) parlaklıkları korunarak `ortu` rengine çevrilir
//    (ortu_ac = 0 ise dokunulmaz).
//  - gece: dokunun kendisi hafif ışır (GDeri gece dolgusu gibi).
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;

uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 don_carpan = vec3(1.0);
uniform float don_ac = 0.0;
uniform vec3 ortu = vec3(0.7, 0.15, 0.17);
uniform float ortu_ac = 0.0;
uniform float gece = 0.0;
uniform vec4 carpan : source_color = vec4(1.0);

vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec3 c = texture(doku, UV).rgb;
	vec3 h = hsv(c);
	// post: doygunluk düşük-orta (kahve, gri, beyaz, siyah). Doygun eyer/örtü boyanmaz.
	float w_post = (1.0 - smoothstep(0.5, 0.75, h.y)) * don_ac;
	vec3 out_c = mix(c, c * don_carpan, w_post);
	// örtü: kırmızı tonu (h ~ 0 ya da ~1), doygun, koyu olmayan
	float kirmizi = max(1.0 - smoothstep(0.03, 0.07, h.x), smoothstep(0.93, 0.97, h.x));
	float w_ortu = ortu_ac * kirmizi * smoothstep(0.45, 0.65, h.y) * smoothstep(0.12, 0.25, h.z);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 ortu_c = ortu * clamp(lum / 0.2, 0.3, 1.8);
	out_c = mix(out_c, ortu_c, w_ortu);
	out_c *= carpan.rgb;
	ALBEDO = out_c;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	SPECULAR = 0.3;
	RIM = 0.18;
	RIM_TINT = 0.5;
	EMISSION = out_c * gece;
}

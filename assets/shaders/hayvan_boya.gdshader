// G30: hayvan modelinin malzemesi (HayvanModel). Karakter malzemesi gibi toon + kenar ışığı; doku deseni korunarak boyanır:
//  - don: dokunun post pikselleri (az doygun) istenen renge çevrilir: renk = don_renk × (pikselin parlaklığı / dokunun post
//    parlaklığı); desen ve gölgelenme (parlaklık farkı) kalır, ton ve doygunluk istenen renginki olur, açık renkte taşma
//    olmaz. don_ac = 0: boyanmaz. Doygun pikseller (eyer, örtü, püskül, yular) boyanmaz.
//  - örtü: kırmızı tonlu doygun pikseller (modelin kendi örtüsü) parlaklıkları korunarak `ortu` rengine çevrilir
//    (ortu_ac = 0 ise dokunulmaz).
//  - gece: dokunun kendisi hafif ışır (GDeri gece dolgusu gibi).
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;

uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 don_renk = vec3(1.0);
uniform float don_ac = 0.0;
uniform float post_lum = 0.2;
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
	float lum0 = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 out_c = mix(c, don_renk * clamp(lum0 / max(post_lum, 0.005), 0.25, 1.4), w_post);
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

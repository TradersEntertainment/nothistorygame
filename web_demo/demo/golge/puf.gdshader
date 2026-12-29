shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Duman ve toz pufu (hep kameraya döner). MODEL_MATRIX[2].x: altındaki toprağın yüksekliği. Örnek verisi: COLOR = renk ve yoğunluk; CUSTOM = (dönme, çeşit 0-3, aşınma 0-1, sıcaklık).
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform vec3 gunes = vec3(1.0, 0.95, 0.87);
uniform vec3 golge = vec3(0.57, 0.52, 0.47);
global uniform mat4 is_nyer;      // meşale ve patlama (kod/nokta_isik.gd): duman onların ışığını da alır
global uniform mat4 is_nrenk;
varying flat vec4 oz;
varying flat vec3 nk;
varying float yakin;
varying float yer;      // toprağa kalan pay: 0 toprakta, 1 üstünde
void vertex() {
	oz = INSTANCE_CUSTOM;
	float c = cos(oz.x), s = sin(oz.x);
	vec3 o = MODEL_MATRIX[3].xyz;
	float boy = length(MODEL_MATRIX[0].xyz);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * (VERTEX.xy * vec2(boy, length(MODEL_MATRIX[1].xyz)));      // ikinci sütun: boyuna uzama (kıvılcım çizgisi)
	vec3 g = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	nk = vec3(0.0);
	if (is_nyer[0].w > 0.0) {
		for (int i = 0; i < 4; i++) {
			float n = length(is_nyer[i].xyz - o), w = max(is_nyer[i].w, 0.01);
			float m = max(1.0 - pow(n / w, 4.0), 0.0);
			nk += is_nrenk[i].rgb * m * m / (n + 0.8 + boy * 0.35);
		}
		nk = nk / (1.0 + dot(nk, vec3(0.4)));
	}
	yakin = clamp((-g.z - boy * 0.18) / (boy * 0.55 + 0.4), 0.0, 1.0);      // kameranın içinden geçtiği puf solar: ekranı örten kat olmaz
	vec3 k = g + vec3(q, boy * 0.12);
	yer = ((INV_VIEW_MATRIX * vec4(k, 1.0)).y - MODEL_MATRIX[2].x) / (0.25 + boy * 0.13);
	POSITION = PROJECTION_MATRIX * vec4(k, 1.0);
	if (COLOR.a < 0.004 || yakin < 0.01) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
}
void fragment() {
	float v = floor(oz.y + 0.5);
	vec2 u = (UV * 0.98 + 0.01 + vec2(mod(v, 2.0), floor(v / 2.0))) * 0.5;
	vec4 t = texture(doku, u);
	float a = smoothstep(oz.z, oz.z + 0.45, t.a);      // yaşlandıkça kenarından erir
	vec3 l = mix(golge, gunes, clamp(t.r * 0.95 + t.g * 0.35 - 0.12, 0.0, 1.0));
	l += nk * (0.25 + 0.75 * t.r);
	vec3 kor = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.85, 0.5), clamp(oz.w - 0.5, 0.0, 1.0)) * (0.6 + t.b);
	ALBEDO = mix(COLOR.rgb * l, kor * 1.4, clamp(oz.w, 0.0, 1.0) * (0.35 + 0.65 * t.b));
	ALPHA = a * COLOR.a * yakin * smoothstep(0.0, 1.0, yer);
	FOG = vec4(0.0);
}

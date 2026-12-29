shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Duman ve toz pufu (hep kameraya döner). MODEL_MATRIX[2].x: altındaki toprağın yüksekliği. Örnek verisi: COLOR = renk ve yoğunluk; CUSTOM = (dönme, çeşit 0-3, aşınma 0-1, sıcaklık).
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform vec3 gunes = vec3(1.0, 0.95, 0.87);
uniform vec3 golge = vec3(0.57, 0.52, 0.47);
varying flat vec4 oz;
varying float yakin;
varying float yer;      // toprağa kalan pay: 0 toprakta, 1 üstünde
void vertex() {
	oz = INSTANCE_CUSTOM;
	float c = cos(oz.x), s = sin(oz.x);
	vec3 o = MODEL_MATRIX[3].xyz;
	float boy = length(MODEL_MATRIX[0].xyz);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * boy;
	vec3 g = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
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
	vec3 kor = mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.85, 0.5), clamp(oz.w - 0.5, 0.0, 1.0)) * (0.6 + t.b);
	ALBEDO = mix(COLOR.rgb * l, kor * 1.4, clamp(oz.w, 0.0, 1.0) * (0.35 + 0.65 * t.b));
	ALPHA = a * COLOR.a * yakin * smoothstep(0.0, 1.0, yer);
	FOG = vec4(0.0);
}

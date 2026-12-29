shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
// Patlama kare dizisi (8×8). Örnek verisi: CUSTOM = (kare 0-63, dönme, parlaklık, altındaki toprağın yüksekliği)
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec3 oz;
varying float yer;      // toprağa kalan pay: 0 toprakta, 1 üstünde
void vertex() {
	oz = INSTANCE_CUSTOM.xyz;
	float c = cos(oz.y), s = sin(oz.y);
	float boy = length(MODEL_MATRIX[0].xyz);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * boy;
	vec3 g = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 k = g + vec3(q, boy * 0.2);
	yer = ((INV_VIEW_MATRIX * vec4(k, 1.0)).y - INSTANCE_CUSTOM.w) / (0.2 + boy * 0.07);
	POSITION = PROJECTION_MATRIX * vec4(k, 1.0);
	if (oz.z < 0.01) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
}
void fragment() {
	float k = clamp(floor(oz.x), 0.0, 63.0);
	vec4 t = texture(doku, (UV * 0.96 + 0.02 + vec2(mod(k, 8.0), floor(k / 8.0))) / 8.0);
	t.a *= smoothstep(0.0, 1.0, yer);
	float ates = smoothstep(0.35, 0.95, t.r);      // ak kor çekirdek de ateştir (kırmızısı tam)
	ALBEDO = t.rgb * t.a * mix(0.95, 2.6, ates * ates) * oz.z;
	ALPHA = t.a * mix(0.95, 0.8, ates) * min(oz.z, 1.0);      // gündüz göğünde yalnız toplama solar: alev çoğunlukla örter
	FOG = vec4(0.0);
}

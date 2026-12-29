shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
// Kızgın namlunun buharı ve ışıması (hep kameraya döner, tek çizim). Örnek verisi: COLOR = renk ve yoğunluk;
// CUSTOM = (dönme, çeşit 0-3 buhar / 9 ışıma, aşınma 0-1, altındaki zeminin yüksekliği).
// Buhar namlunun yüzeyine yaklaştıkça solar (namlu silindiri formülle bilinir): düz çizgiyle kesilmez.
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform mat4 namlu = mat4(1.0);      // dünya → namlunun yereli (ağız −z)
uniform vec3 namlu_boy = vec3(1.06, -4.7, 5.0);      // yarıçap, ağız z, kuyruk z
uniform vec3 gunes = vec3(1.0, 0.97, 0.92);
uniform vec3 golge = vec3(0.76, 0.75, 0.75);
varying flat vec4 oz;
varying vec3 ny;
varying float zem;
varying float yakin;
void vertex() {
	oz = INSTANCE_CUSTOM;
	float c = cos(oz.x), s = sin(oz.x);
	float boy = length(MODEL_MATRIX[0].xyz);
	vec3 g = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	yakin = clamp((-g.z - boy * 0.15) / (boy * 0.5 + 0.3), 0.0, 1.0);
	vec3 k = g + vec3(mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * boy, 0.0);
	vec3 d = (INV_VIEW_MATRIX * vec4(k, 1.0)).xyz;
	ny = (namlu * vec4(d, 1.0)).xyz;
	zem = (d.y - oz.w) / (0.2 + boy * 0.12);
	POSITION = PROJECTION_MATRIX * vec4(k, 1.0);
	vec4 ger = PROJECTION_MATRIX * vec4(k.xy, min(k.z, -1.0), 1.0);      // eldeki testinin önünden geçerken onu düz çizgiyle kesmesin: bir metreden yakında sayılmaz
	POSITION.z = ger.z / ger.w * POSITION.w;
	if (COLOR.a < 0.004) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
}
void fragment() {
	if (oz.y > 8.0) {      // ışıma: yalnız ekler, örtmez
		float u = max(0.0, 1.0 - length(UV - 0.5) * 2.0);
		ALBEDO = COLOR.rgb * COLOR.a * u * u * (0.6 + 0.4 * u);
		ALPHA = 0.0;
	} else {
		float v = floor(oz.y + 0.5);
		vec4 t = texture(doku, (UV * 0.98 + 0.01 + vec2(mod(v, 2.0), floor(v / 2.0))) * 0.5);
		float a = smoothstep(oz.z, oz.z + 0.5, t.a) * COLOR.a * yakin * smoothstep(0.0, 1.0, zem);
		float icte = smoothstep(namlu_boy.y - 0.25, namlu_boy.y + 0.05, ny.z) * (1.0 - smoothstep(namlu_boy.z, namlu_boy.z + 0.3, ny.z));
		a *= mix(1.0, smoothstep(namlu_boy.x, namlu_boy.x + 0.42, length(ny.xy)), icte);
		ALBEDO = COLOR.rgb * mix(golge, gunes, clamp(t.r * 0.95 + t.g * 0.35 - 0.12, 0.0, 1.0)) * a;
		ALPHA = a;
	}
	FOG = vec4(0.0);
}

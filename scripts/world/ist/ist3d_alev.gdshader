shader_type spatial;
// IST3D alev levhası (P5'in alev5 gölgelendiricisi; P6: çoklu ağ + TIME). Y ekseninde kameraya döner, 4 × 2 kare, 12 kare/s, iki komşu kare karışır.
// INSTANCE_CUSTOM: x = faz, y = ayna
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D alev : source_color, filter_linear_mipmap, repeat_disable;
uniform float alev_kat = 2.3;
varying flat vec2 fa;
void vertex() {
	fa = INSTANCE_CUSTOM.xy;
	vec3 y = vec3(0.0, 1.0, 0.0);
	vec3 d = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz; d.y = 0.0; d = normalize(d);
	vec3 x = normalize(cross(y, d));
	float b = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * length(MODEL_MATRIX[0].xyz), 0.0), vec4(y * b, 0.0), vec4(d * b, 0.0), MODEL_MATRIX[3]);
}
vec4 kare(vec2 uv, float k) {
	k = mod(k, 8.0);
	vec2 h = vec2(mod(k, 4.0), floor(k / 4.0));
	uv.y = mix(0.36, 1.0, uv.y);                                    // dokunun üst üçte biri hep saç gibi kurdele: levha yalnız dolgun gövdeyi gösterir
	vec2 q = (h + clamp(uv, vec2(0.01, 0.005), vec2(0.99, 0.995))) / vec2(4.0, 2.0);
	vec4 t = texture(alev, q);
	t.a *= smoothstep(0.10, 0.46, textureLod(alev, q, 4.0).a);      // 16 piksellik ortalama: gövdeden kopan iplik gibi kıvrımlar söner, dolgun dil kalır
	return t;
}
void fragment() {
	float k = TIME * 12.0 + fa.x;
	vec2 u = UV; u.x = fa.y > 0.5 ? u.x : 1.0 - u.x;
	vec4 a = kare(u, floor(k)), b = kare(u, floor(k) + 1.0);
	float f = fract(k), al = mix(a.a, b.a, f);
	vec3 r = mix(a.rgb * a.a, b.rgb * b.a, f) / max(al, 0.004);
	ALBEDO = r * alev_kat * mix(1.15, 0.72, UV.y) * mix(vec3(1.05, 0.66, 0.42), vec3(1.0), smoothstep(0.05, 0.62, UV.y));                      // dipte çok levha üst üste: beyaza patlamasın
	ALPHA = al * smoothstep(0.0, 0.34, UV.y);                         // kesilen üst kenar görünmez, dil sivrilerek söner
}

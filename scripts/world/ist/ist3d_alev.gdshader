shader_type spatial;
// IST3D alev dili (P6): P5'in 4 × 2 karelik alev.png'si, saniyede 12 kare, iki kare arası yumuşak. Dik eksende kameraya döner, tabanı yerinde kalır.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D alev : filter_linear_mipmap, repeat_disable;
uniform float guc = 1.35;
varying flat float faz;
void vertex() {
	faz = INSTANCE_CUSTOM.x;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0), y = vec3(0.0, 1.0, 0.0), z = INV_VIEW_MATRIX[2].xyz;
	vec3 x = normalize(cross(y, z)); if (INSTANCE_CUSTOM.y > 0.5) { UV.x = 1.0 - UV.x; }
	vec3 w = MODEL_MATRIX[3].xyz + x * VERTEX.x * s.x + y * VERTEX.y * s.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
vec4 kare(vec2 uv, float k) { k = mod(k, 8.0); vec2 h = vec2(mod(k, 4.0), floor(k / 4.0)); return texture(alev, (h + clamp(uv, vec2(0.02), vec2(0.98))) / vec2(4.0, 2.0)); }
void fragment() {
	float t = TIME * 12.0 + faz * 8.0, f = floor(t);
	vec4 a = kare(UV, f), b = kare(UV, f + 1.0); float k = fract(t);
	float al = mix(a.a, b.a, k);
	vec3 c = mix(a.rgb * a.a, b.rgb * b.a, k) / max(al, 0.001);
	ALBEDO = c * guc; ALPHA = al * smoothstep(1.0, 0.86, UV.y);      // dip közün içinde erir (yuvarlak dip görünmez)
}

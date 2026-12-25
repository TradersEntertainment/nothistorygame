shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
// Yakından bakılan ateş (Kir.yangin): geniş gövdeli, yukarı doğru yırtılıp dil dil ayrılan alev. alev.gdshader'ın dar dilleri
// yakında yan yana dikilmiş parlak çubuklar gibi duruyordu. Dörtgen kameraya döner; renk dipte sarı, uçta kızıl.
uniform float energy = 1.15;

varying float v_faz;
varying float v_oran;
varying flat float v_titre;      // parlaklık titremesi: alevin her yerinde aynı

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float nz(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return nz(p) * 0.55 + nz(p * 2.03 + vec2(7.1, 3.3)) * 0.3 + nz(p * 4.1 + vec2(1.7, 9.2)) * 0.15;
}

uniform float gezer = 0.0;      // 1: elde taşınan alev (meşale); evre yerden değil dilin sırasından, koşarken titremez

void vertex() {
	vec2 sc = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 o = MODEL_MATRIX[3].xyz;
	v_faz = fract(sin(dot(o.xz, vec2(12.71, 31.17)) + o.y * 3.1) * 437.58);
	if (gezer > 0.5) {
		v_faz = fract(float(INSTANCE_ID) * 0.37 + 0.13);
	}
	v_titre = 0.92 + 0.08 * nz(vec2(TIME * 5.0, v_faz * 31.0));
	v_oran = sc.y / max(sc.x, 0.01);
	vec3 kam = normalize(INV_VIEW_MATRIX[3].xyz - o);
	vec3 sag = vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z);
	sag = length(sag) > 1e-4 ? normalize(sag) : vec3(1.0, 0.0, 0.0);
	vec3 yukari = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.75 * smoothstep(0.45, 0.95, kam.y)));
	vec3 w = o + sag * VERTEX.x * sc.x + yukari * VERTEX.y * sc.y;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float y = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float sg = v_faz * 31.0;
	float yl = y * v_oran;
	float xx = x + (fbm(vec2(x * 1.5 + sg, yl * 1.3 - t * 1.15)) - 0.5) * 0.75 * pow(y, 0.85);
	float w = 0.40 * pow(max(1.0 - y, 0.0), 0.62) * (0.62 + 0.38 * smoothstep(-0.05, 0.22, y));
	float f = 1.0 - abs(xx) / max(w, 0.004);
	f += (fbm(vec2(xx * 4.6 + sg * 1.7, yl * 2.1 - t * 2.2)) - 0.56) * (0.5 + 2.6 * y) - 0.25 * y;
	float a = smoothstep(0.0, 0.3, f) * smoothstep(0.0, 0.13, y - xx * xx * 0.9) * smoothstep(0.5, 0.42, abs(x)) * smoothstep(1.0, 0.93, y);
	float isi = clamp(f * 0.95 - y * 0.62 + 0.06, 0.0, 1.0);
	vec3 c = mix(vec3(0.72, 0.06, 0.006), vec3(1.0, 0.23, 0.018), smoothstep(0.0, 0.22, isi));
	c = mix(c, vec3(1.0, 0.50, 0.07), smoothstep(0.2, 0.52, isi));
	c = mix(c, vec3(1.0, 0.78, 0.30), smoothstep(0.5, 0.9, isi) * 0.8);
	ALBEDO = c * energy * v_titre;
	ALPHA = clamp(a * (0.72 + 0.28 * smoothstep(0.05, 0.4, isi)), 0.0, 1.0);
}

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
	// Diller birbirinin kopyası, koyu kırmızı kenarlı keskin kartlar gibi duruyordu: her dilin eni, hızı, eğimi ve soluğu ayrı;
	// kenar yumuşak sönüyor, içinde yukarı akan ince teller var (alevon.py ile sayısal önizlendi)
	float x = UV.x - 0.5;
	float sg = v_faz * 31.0;
	float f2 = fract(v_faz * 7.13);
	float f3 = fract(v_faz * 13.7);
	float t = TIME * (0.8 + 0.55 * f2);
	float y = (1.0 - UV.y) / (0.78 + 0.34 * nz(vec2(TIME * (1.1 + f3), v_faz * 57.0)));      // soluk alır gibi uzar kısalır
	float yl = y * v_oran;
	float xx = x - (nz(vec2(TIME * 0.55, v_faz * 91.0)) - 0.5) * 0.30 * y * y + (fbm(vec2(x * 1.3 + sg, yl * 0.95 - t * 1.05)) - 0.5) * (0.45 + 0.5 * f3) * pow(y, 0.8);
	float w = (0.30 + 0.12 * f2) * pow(max(1.0 - y, 0.0), 0.55 + 0.35 * f3) * (0.55 + 0.45 * smoothstep(-0.05, 0.25, y));
	float f = 1.0 - abs(xx) / max(w, 0.004);
	float k = nz(vec2(xx * 13.0 + sg, yl * 2.3 - t * 3.1)) - 0.5;
	f += (fbm(vec2(xx * 3.6 + sg * 1.7, yl * 1.15 - t * 1.9)) - 0.55) * (0.6 + 2.5 * y) + k * 0.42 * smoothstep(0.1, 0.6, y) - 0.22 * y;
	float a = smoothstep(0.0, 0.55, f) * smoothstep(0.01, 0.20, y - x * x * 1.5 - (nz(vec2(x * 7.0 + sg, t * 1.3)) - 0.5) * 0.10);
	a *= smoothstep(0.5, 0.40, abs(x)) * smoothstep(1.0, 0.86, y) * smoothstep(0.0, 0.07, UV.y);
	float isi = clamp(f * 0.80 - y * 0.58 + 0.06 + k * 0.22, 0.0, 1.0);
	vec3 c = mix(vec3(0.74, 0.09, 0.008), vec3(1.0, 0.25, 0.02), smoothstep(0.0, 0.24, isi));
	c = mix(c, vec3(1.0, 0.47, 0.06), smoothstep(0.2, 0.52, isi));
	c = mix(c, vec3(1.0, 0.76, 0.30), smoothstep(0.48, 0.92, isi) * 0.85);
	ALBEDO = c * energy * v_titre;
	ALPHA = clamp(a * (0.55 + 0.45 * smoothstep(0.05, 0.45, isi)), 0.0, 1.0);
}

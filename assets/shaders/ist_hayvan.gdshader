// G30: İstanbul yaşam katmanının hayvanları gerçek modelden (HayvanPisir.ag_kareli): dokulu, iki kare.
// Örnek özel verisi ist_insan ile aynı (INSTANCE_CUSTOM: x = renk dizini + evre, y = yol boyu L, z = hız, w = davranış + eğim).
// Köşe: VERTEX = birinci kare (yürüyüşün bir adımı ya da durma), CUSTOM0.xyz = ikinci kare (öbür adım ya da otlama).
// Yürürken iki kare adım temposunda değişir (uzakta okunan yürüyüş); otlayan baş indirip kaldırır; duran durur.
// Yol hareketi, dönüş, eğim ve yakında kaybolma ist_insan'dakiyle aynı.
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform float gece = 0.0;
uniform float yakin_bos = 0.0;
// Adım uzunluğu (m): yürüyüş temposu hızdan (iki kare = bir adım)
uniform float adim = 0.9;
// dört don çarpanı (doğrusal; örnek renk dizininden, HayvanModel.don_carpan); don_ac = 0: boyanmaz (hayvan_boya kuralı:
// doku × çarpan, desen kalır)
uniform vec3 don0 = vec3(1.0);
uniform vec3 don1 = vec3(1.0);
uniform vec3 don2 = vec3(1.0);
uniform vec3 don3 = vec3(1.0);
uniform float don_ac = 0.0;
// atlar (G30 kuralı, don_eski = 1): don0..3 istenen post renkleri, desen parlaklık oranıyla (post_lum)
uniform float don_eski = 0.0;
uniform float post_lum = 0.2;

varying vec3 v_don;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float idx = floor(cd.x);
	float ph = fract(cd.x);
	float L = cd.y;
	float spd = cd.z;
	float beh = mod(floor(cd.w), 8.0);
	float slope = fract(cd.w) - 0.5;
	vec3 v = VERTEX;
	vec3 nn = NORMAL;
	bool walk = L > 0.05 && (beh < 0.5 || (beh > 3.5 && beh < 4.5));
	float u = 0.0;
	float s = 0.0;
	bool back = false;
	if (L > 0.05) {
		u = fract(TIME * spd / (2.0 * L) + ph);
		back = u >= 0.5;
		s = back ? 2.0 - u * 2.0 : u * 2.0;
	}
	float k = 0.0;
	if (walk) {
		k = step(0.5, fract(TIME * spd / max(adim, 0.1) + ph * 7.0));
	} else if (beh > 1.5 && beh < 2.5) {
		k = smoothstep(0.2, 0.6, 0.5 + 0.5 * sin(TIME * 0.7 + ph * 30.0));
	}
	v = mix(v, CUSTOM0.xyz, k);
	if (back) {
		v.xz = -v.xz;
		nn.xz = -nn.xz;
	}
	v.z -= s * L;
	v.y += slope * s * L;
	if (yakin_bos > 0.0) {
		vec3 foot = vec3(0.0, slope * s * L, -s * L);
		vec3 wf = (MODEL_MATRIX * vec4(foot, 1.0)).xyz;
		vec3 cp = INV_VIEW_MATRIX[3].xyz;
		float dc = distance(wf, cp);
		float f = smoothstep(yakin_bos, yakin_bos + 10.0, dc);
		f = max(f, smoothstep(15.0, 26.0, cp.y - wf.y));
		v = foot + (v - foot) * f;
	}
	VERTEX = v;
	NORMAL = nn;
	int di = int(mod(idx, 4.0));
	v_don = di == 0 ? don0 : (di == 1 ? don1 : (di == 2 ? don2 : don3));
}

void fragment() {
	vec3 c = texture(doku, UV).rgb;
	// doygun pikseller (yük, eyer, örtü) boyanmaz (hayvan_boya kuralı)
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 1e-4);
	float w = (1.0 - smoothstep(0.5, 0.75, sat)) * don_ac;
	float lum0 = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 boyali = don_eski > 0.5 ? v_don * clamp(lum0 / max(post_lum, 0.005), 0.25, 1.4) : c * v_don;
	vec3 o = mix(c, boyali, w);
	ALBEDO = o;
	ROUGHNESS = 0.9;
	EMISSION = o * gece;
}

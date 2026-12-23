// UFUK (S3) ortak: göğün ufuk rengi (ist_gok.gdshader'ın y≈0 satırlarının aynısı), ışık, uzaklık pusu, örtü deseni. Renkler doğrusal.
uniform vec3 g_ufuk = vec3(0.54, 0.62, 0.70);
uniform vec3 g_pus = vec3(0.62, 0.68, 0.74);
uniform vec3 g_hale = vec3(1.0, 0.92, 0.75);
uniform float g_ates = 0.0;
uniform float g_isi = 0.0;
uniform vec3 gunes_yon = vec3(0.4, 0.6, 0.5);      // yerden güneşe (dünya)
uniform vec3 gunes = vec3(1.1, 1.05, 0.95);
uniform vec3 ortam = vec3(0.42, 0.45, 0.50);
uniform float pus_d0 = 4600.0;                     // bu uzaklıkta pus = pus_k (dikişte motorun sisiyle aynı)
uniform float pus_k = 0.42;
uniform float pus_L = 6500.0;                      // ötesinde sönme boyu
uniform float pus_son = 0.90;                      // en arkadaki dağda bile kalan kendi rengi: 1 − bu
uniform vec3 pus_mavi = vec3(0.86, 0.96, 1.10);     // orta katların pusu göğün ufkundan bir ton mavi ve koyu
uniform float pus_koyu = 0.80;
uniform float g_haleg = 0.0;
uniform float golgeli = 1.0;                       // güneş gölgeliyse Compatibility onu ayrı geçişte sRGB'de toplar: arazi böyle parlar, sırt da öyle toplanır
uniform float yay = 5400.0;                        // yamaç ve tarla deseninin yay yarıçapı (m): v2 5400, 35o 260
uniform float yapili = 0.0;                        // 1: köşe a < 0,02 yapıdır, örtü deseni almaz (35o köyleri)
uniform float gece = 0.0;                          // köy pencereleri
uniform float desen = 1.0;                         // metre başına desen ölçeği (v2: 1, 19 ve 35o: büyük)

float hs(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float gn(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1.0, 0.0)), u.x), mix(hs(i + vec2(0.0, 1.0)), hs(i + vec2(1.0, 1.0)), u.x), u.y);
}
vec3 dog(vec3 c) { return pow(c, vec3(2.2)); }
vec3 cik(vec3 e) { return max(1.055 * pow(max(e, vec3(0.0)), vec3(0.41666667)) - 0.055, vec3(0.0)); }
vec3 topla(vec3 a, vec3 b) { return mix(a + b, dog(pow(a, vec3(0.4545)) + pow(b, vec3(0.4545))), golgeli); }

// göğün ufuktaki rengi, bakış yönüne göre (güneşe doğru sıcak)
vec3 gok_ufku(vec3 yon) {
	vec2 a = normalize(yon.xz + vec2(1e-5)), b = normalize(gunes_yon.xz + vec2(1e-5));
	float ca = dot(a, b) * 0.5 + 0.5;
	vec3 h = mix(g_ufuk, g_pus, 0.76);
	h = mix(h, g_hale, g_ates * 0.90 * (0.12 + 0.88 * ca * ca * ca));
	h = mix(h, mix(vec3(0.86, 1.0, 1.16), g_hale * vec3(1.03, 1.0, 0.94), 0.12 + 0.55 * ca * ca) * dot(g_pus, vec3(0.3, 0.5, 0.2)) * (1.80 + 0.55 * ca * ca), g_isi * 0.88);
	float cp = max(dot(normalize(yon), normalize(gunes_yon)), 0.0);
	h += g_hale * g_haleg * (0.16 * pow(cp, 6.0) + 0.30 * pow(cp, 40.0));
	return cik(h);                                     // Compatibility göğü çıktısını doğrusala çevirmeden pozlar: ağ aynı sayıyı vermezse sırt gökten ayrı bir bant olur
}

vec3 puslu(vec3 c, float d, float y, vec3 yon) {
	float k = d < pus_d0 ? 1.0 - exp(log(max(1.0 - pus_k, 0.01)) * d / pus_d0) : mix(pus_k, pus_son, 1.0 - exp(-(d - pus_d0) / pus_L));
	k += (1.0 - k) * 0.30 * exp(-max(y, 0.0) * 0.045 * desen);                 // çukurda biriken pus: her sırtın dibi açılır, katlar ayrılır
	vec3 u = gok_ufku(yon);
	vec3 p = mix(u * pus_mavi * pus_koyu, u, smoothstep(0.50, 0.94, k));
	return mix(c, p, k);
}

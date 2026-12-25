// TUR-12 KUMAŞ: rüzgârda dalgalanan bayrak / sancak / flama, hafifçe nefes alan sarkık kumaş (tente, çadır perdesi,
// çamaşır, tuğ püskülü). Fizik gövdesi YOK: yalnız köşe gölgelendiricisi (bütçe: ağ başına birkaç ALU).
// Ağ verisi (scripts/world/ist/kumas.gd yazar):
//   UV.y  = kip: 0 sabit (direk, alem, ip: kıpırdamaz) · 1 bayrak · 2 sarkık kumaş
//   kip 1: UV.x = direkten uzaklık (m), UV2 = direk ekseninin yerel (x, z)'si. Bayrak gölgelendiricide DÜNYA rüzgâr
//          yönüne yeniden kurulur: direk kenarı (UV.x = 0) yerinde, serbest uç rüzgâr altında dalgalı, hafif sarkık.
//          Böylece aynı sahnedeki bütün bayraklar (kurucu hangi yöne kurmuş olursa olsun) aynı yöne uçar.
//   kip 2: UV.x = ağırlık (0 tutturulmuş kenar … 1 serbest), UV2.x = evre, UV2.y = genlik çarpanı (0 → 1; çamaşır 3). Yüzey normali boyunca çok hafif nefes +
//          rüzgâr yönünde az salınım.
// Uzakta (lod_bas … lod_son m) dalga söner; bayrak rüzgâr altında durur. Gece/gündüz aynı (ışık sahnenin).
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

// rüzgârın estiği yön (dünya, yatay): bayraklar bu yöne uçar. Bütün kumaş malzemeleri aynı değeri kullanır.
uniform vec3 ruzgar = vec3(0.62, 0.0, 0.78);
uniform float guc = 1.0;
uniform float lod_bas = 55.0;
uniform float lod_son = 110.0;
// köşe rengi sRGB mi (Props kökenli bayraklar) yoksa doğrusal mı (ordugâh Bld: vmat ile aynı ayar, çarpan 0,78/0,76/0,72)
uniform bool renk_srgb = true;
uniform vec3 carpan = vec3(1.0);

varying vec3 v_desen;     // x: u (m), y: v (m, üstten), z: H (hilal) / −H (çintemani) / 0 (yok)
varying float v_boy;      // bayrağın boyu L (m)

void vertex() {
	float kip = UV.y;
	v_desen = vec3(UV.x, 0.0, 0.0);
	v_boy = 0.0;
	vec2 an = UV2;
	vec3 W = normalize(vec3(ruzgar.x, 0.0, ruzgar.z) + vec3(1e-4, 0.0, 0.0));
	if (kip > 9.5) {
		// direk ekseni ağın kökeninde (tek bayrak düğümü); UV2 = (v, ±H): H < 0 → yerel yön (kurulduğu yöne uçar)
		float Hh = abs(UV2.y);
		v_desen = vec3(UV.x, UV2.x * Hh, COLOR.a < 0.4 ? -Hh : (COLOR.a < 0.75 ? Hh : 0.0));
		v_boy = UV.y - 10.0;
		if (UV2.y < 0.0 && length(VERTEX.xz) > 0.001) {
			vec3 yw = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 0.0)).xyz;
			W = normalize(vec3(yw.x, 0.0, yw.z) + vec3(1e-5, 0.0, 0.0));
		}
		an = vec2(0.0);
		kip = 1.0;
	}
	if (kip > 0.5) {
		vec3 UP = vec3(0.0, 1.0, 0.0);
		vec3 P = normalize(cross(UP, W));
		mat4 inv = inverse(MODEL_MATRIX);
		if (kip < 1.5) {
			// ---- bayrak
			vec3 eks = (MODEL_MATRIX * vec4(an.x, 0.0, an.y, 1.0)).xyz;
			vec3 anc = (MODEL_MATRIX * vec4(an.x, VERTEX.y, an.y, 1.0)).xyz;
			float ph = eks.x * 0.37 + eks.z * 0.21;
			float cam = length(eks - CAMERA_POSITION_WORLD);
			float f = guc * (1.0 - smoothstep(lod_bas, lod_son, cam));
			float d = UV.x;
			float t = TIME;
			// esinti: sarkma açısı 0,16…0,34 rad arası yavaşça değişir
			float es = 0.5 + 0.5 * sin(t * 0.53 + ph) * sin(t * 0.31 + ph * 1.3);
			float dr = mix(0.34, 0.16, es * f + (1.0 - f) * 0.5);
			float kd = cos(dr);
			float sd = sin(dr);
			// dalga: direkten uca doğru büyür (direk kenarı sabit); 1,5 m'den sonra genlik doygun
			float amp = (0.10 + 0.05 * es) * min(d, 1.6) + 0.035 * max(d - 1.6, 0.0);
			float k1 = 2.6;
			float w1 = 5.6;          // sabit açısal hız (esintiyle değişen hız zamanla evreyi koşturur)
			float s1 = sin(d * k1 - t * w1 + ph);
			float s2 = sin(d * 4.7 - t * 8.3 + ph * 1.7 + VERTEX.y * 1.3);
			float wav = (s1 * 0.8 + s2 * 0.2) * amp * f;
			float dwav = ((cos(d * k1 - t * w1 + ph) * k1 * 0.8 + cos(d * 4.7 - t * 8.3 + ph * 1.7 + VERTEX.y * 1.3) * 4.7 * 0.2) * amp
				+ (s1 * 0.8 + s2 * 0.2) * (d < 1.6 ? 0.10 + 0.05 * es : 0.035)) * f;
			// dalga boyunca kumaş kısalır (gerilmez): uç hafifçe direğe yaklaşır
			float kis = d * (1.0 - 0.04 * f * abs(s1));
			vec3 p = anc + W * (kis * kd) - UP * (kis * sd) + P * wav;
			vec3 dPdd = W * kd - UP * sd + P * dwav;
			vec3 nw = normalize(cross(-UP, dPdd));
			VERTEX = (inv * vec4(p, 1.0)).xyz;
			NORMAL = normalize((inv * vec4(nw, 0.0)).xyz);
		} else {
			// ---- sarkık kumaş (tente, perde, çamaşır, püskül): çok hafif nefes
			vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float cam = length(wp - CAMERA_POSITION_WORLD);
			float f = guc * (1.0 - smoothstep(lod_bas, lod_son, cam));
			float w = clamp(UV.x, 0.0, 1.0) * (UV2.y > 0.0 ? UV2.y : 1.0);     // UV2.y: genlik çarpanı (0 → 1)
			float ph = UV2.x + wp.x * 0.23 + wp.z * 0.17;
			float t = TIME;
			float nef = sin(t * 1.15 + ph) * 0.6 + sin(t * 2.3 + ph * 1.9 + wp.y * 0.8) * 0.4;
			// genlik dünya metresinde (örnek ölçeği — birim çadır ağı — genliği büyütmesin)
			vec3 nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
			vec3 ofs = nw * (nef * 0.035 * w * f) + W * ((0.5 + 0.5 * sin(t * 0.9 + ph)) * 0.05 * w * f);
			VERTEX += (inv * vec4(ofs, 0.0)).xyz;
		}
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (v_desen.z > 0.01) {
		// Osmanlı hilali (ağzı uçuşan uca bakar): beyaz disk eksi uca kaydırılmış disk; ölçü bayrak yüksekliğine göre
		float H = v_desen.z;
		vec2 q = vec2(v_desen.x, v_desen.y);
		float d1 = length(q - vec2(0.46, 0.46) * H) - 0.26 * H;
		float d2 = length(q - vec2(0.555, 0.435) * H) - 0.222 * H;
		float kp = max(fwidth(q.x), fwidth(q.y)) + 0.0004;
		c = mix(c, vec3(0.94, 0.925, 0.88), smoothstep(kp, -kp, d1) * smoothstep(-kp, kp, d2));
	} else if (v_desen.z < -0.01) {
		// Bölük sancağı: işlemeli kenar suyu ve ağzı uçuşan uca bakan tek büyük hilal. Her uzaklıkta keskin. (Oylama 3: üç
		// benekli çintemani uzaktan gülen surat gibi okunuyordu.)
		float H = -v_desen.z;
		vec2 q = v_desen.xy;
		float kp = max(fwidth(q.x), fwidth(q.y)) + 0.0004;
		vec3 ser = min(c.r, min(c.g, c.b)) > 0.6 ? vec3(0.61, 0.17, 0.14) : vec3(0.86, 0.75, 0.5);
		float ke = min(min(q.y, H - q.y), v_boy - q.x);
		float m = smoothstep(0.06 * H + kp, 0.06 * H - kp, ke);
		m = max(m, smoothstep(kp, -kp, abs(ke - 0.092 * H) - 0.008 * H));
		// Kenar suyu: iki çizginin arasında sıralı küçük baklavalar
		float bx = (q.y < 0.14 * H || q.y > 0.86 * H) ? q.x : q.y;
		float ba = abs(fract(bx / (0.085 * H)) - 0.5) * 0.085 * H + abs(ke - 0.128 * H);
		m = max(m, smoothstep(kp, -kp, ba - 0.02 * H) * step(ke, 0.152 * H));
		vec2 o = vec2(v_boy * 0.46, 0.5 * H);
		float dis = length(q - o) - 0.285 * H;
		float ic = length(q - o - vec2(0.105, 0.0) * H) - 0.235 * H;
		m = max(m, smoothstep(kp, -kp, dis) * smoothstep(-kp, kp, ic));
		c = mix(c, ser, m * 0.94);
		// Dokuma: yakında iplik, uzakta kendiliğinden söner
		float yak = 1.0 - smoothstep(0.0012, 0.0045, kp);
		c *= 1.0 + yak * (0.05 * sin(q.x * 640.0) + 0.05 * sin(q.y * 640.0) - 0.1 * m * (0.5 + 0.5 * sin((q.x + q.y) * 420.0)));
	}
	if (renk_srgb) {
		c = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	}
	ALBEDO = c * carpan;
	ROUGHNESS = 1.0;
	RIM = 0.2;
	RIM_TINT = 0.6;
}

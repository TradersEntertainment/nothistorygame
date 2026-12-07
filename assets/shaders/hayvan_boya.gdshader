// G30: hayvan modelinin malzemesi (HayvanModel). Karakter malzemesi gibi toon + kenar ışığı; doku deseni korunarak boyanır:
//  - don (G30b, TEK KURAL: HayvanModel.don_carpan): dokunun post pikselleri (az doygun) ÇARPMAYLA boyanır: renk = doku ×
//    don_carpan; çarpan kanal başına en çok ±%35 (sRGB), hedefin doygunluğu %30 düşük ve S ≤ 0,55. Deri dokusunun
//    ışık-gölge deseni olduğu gibi kalır (G30'da piksel istenen renge çevriliyordu: düz plastik). don_ac = 0: boyanmaz.
//    Doygun pikseller (eyer, örtü, püskül, yular) boyanmaz. Atlar G30 kuralında (don_eski = 1: post istenen renge,
//    desen parlaklık oranıyla; atlar denetimden geçti).
//  - örtü: kırmızı tonlu doygun pikseller (modelin kendi örtüsü) parlaklıkları korunarak `ortu` rengine çevrilir
//    (ortu_ac = 0 ise dokunulmaz).
//  - gece: dokunun kendisi hafif ışır (GDeri gece dolgusu gibi).
//  - deri (G30b, sığır/deve): dokunun ince deseni keskinleştirilir (bulanık mip'ten farkı × keskin); kısa kıl ve deri
//    lekesi nesne uzayında ince gürültüyle (kil; yakında, uzakta söner). Sığırın dokusu yumuşak boyalı (ince desen yok).
//  - yün (G30b, koyun): açık ve az doygun (yün) piksellerde nesne uzayında kıvırcık yün deseni: parlaklık ve yüzey
//    eğimi (türev tabanlı kabartma) değişir; uzakta (piksel başına desen hücresinden büyük) söner.
//  - tavan (G30c, sığır/deve/koyun): albedonun parlaklığı yumuşak dirsekle sınırlanır (açık don ve koyun sırtı güneşte
//    beyaza patlıyordu); keskinleştirme yalnız parlaklıkta (renk gürültüsü yok).
shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;

uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 don_carpan = vec3(1.0);
uniform float don_ac = 0.0;
// atlar (G30 kuralı, don_eski = 1): post istenen renge çevrilir, desen parlaklık oranıyla
uniform float don_eski = 0.0;
uniform vec3 don_renk = vec3(1.0);
uniform float post_lum = 0.2;
uniform vec3 ortu = vec3(0.7, 0.15, 0.17);
uniform float ortu_ac = 0.0;
uniform float gece = 0.0;
uniform vec4 carpan : source_color = vec4(1.0);
uniform float yun = 0.0;
uniform float keskin = 0.0;
uniform float kil = 0.0;
uniform float doy = 1.0;
uniform float yun_sik = 42.0;
// G30c: açık donun parlaklık tavanı (doğrusal; 1 = yok): dokunun açık yerleri güneşte beyaza patlamasın, yumuşak dirsekle
uniform float tavan = 1.0;

varying vec3 v_pos;

void vertex() {
	v_pos = VERTEX;
}

float _h3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float _gurultu(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(_h3(i), _h3(i + vec3(1, 0, 0)), f.x), mix(_h3(i + vec3(0, 1, 0)), _h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(_h3(i + vec3(0, 0, 1)), _h3(i + vec3(1, 0, 1)), f.x), mix(_h3(i + vec3(0, 1, 1)), _h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// kıvırcık yün: iki ölçekte gürültünün "kabarcık" biçimi (1 − |2n − 1|)
float _yun(vec3 p) {
	float a = 1.0 - abs(2.0 * _gurultu(p) - 1.0);
	float b = 1.0 - abs(2.0 * _gurultu(p * 2.13 + vec3(3.1, 1.7, 5.3)) - 1.0);
	return a * 0.65 + b * 0.35;
}

vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec3 c = texture(doku, UV).rgb;
	// G30b deri: dokunun kendi ince deseni (kıl, deri kıvrımı) yumuşak post üstünde silik kalıyordu: dokunun 2,5 mip
	// bulanık hâlinden farkı büyütülür (keskinleştirme; desen dokunun kendisi, yeni desen eklenmez)
	if (keskin > 0.0) {
		// yalnız ince ölçek (bulanık mip dokunun ada sınırlarını karıştırır: orta ölçek dikiş lekesi yapıyordu)
		vec3 cb = texture(doku, UV, 1.5).rgb;
		// G30c: yalnız parlaklık keskinleşir (kanal başına keskinleştirme açık donda mor-yeşil renk gürültüsü yapıyordu)
		float dl = dot(c - cb, vec3(0.2126, 0.7152, 0.0722));
		c = max(c * (1.0 + dl * keskin / max(dot(c, vec3(0.2126, 0.7152, 0.0722)), 0.02)), vec3(0.0));
	}
	// doygunluk (tür ayarı; devenin dokusu doygun sarı)
	c = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, doy);
	vec3 h = hsv(c);
	// post: doygunluk düşük-orta (kahve, gri, beyaz, siyah). Doygun eyer/örtü boyanmaz.
	float w_post = (1.0 - smoothstep(0.5, 0.75, h.y)) * don_ac;
	float lum0 = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 boyali = don_eski > 0.5 ? don_renk * clamp(lum0 / max(post_lum, 0.005), 0.25, 1.4) : c * don_carpan;
	vec3 out_c = mix(c, boyali, w_post);
	// örtü: kırmızı tonu (h ~ 0 ya da ~1), doygun, koyu olmayan
	float kirmizi = max(1.0 - smoothstep(0.03, 0.07, h.x), smoothstep(0.93, 0.97, h.x));
	float w_ortu = ortu_ac * kirmizi * smoothstep(0.45, 0.65, h.y) * smoothstep(0.12, 0.25, h.z);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 ortu_c = ortu * clamp(lum / 0.2, 0.3, 1.8);
	out_c = mix(out_c, ortu_c, w_ortu);
	out_c *= carpan.rgb;
	if (yun > 0.0) {
		vec3 yp = v_pos * yun_sik;
		float hy = _yun(yp);
		// yün: açık, az doygun piksel (yüz ve bacak da yünlü değilse dokuda daha koyu)
		float lum_y = dot(c, vec3(0.299, 0.587, 0.114));
		float wy = yun * smoothstep(0.38, 0.55, lum_y) * (1.0 - smoothstep(0.28, 0.45, h.y));
		// uzakta söner (piksel başına desen hücresi büyük: titreşme olmasın)
		float pd = length(fwidth(yp));
		wy *= 1.0 - smoothstep(0.35, 0.8, pd);
		out_c *= mix(1.0, 0.8 + 0.34 * hy, wy);
		vec3 sx = dFdx(VERTEX);
		vec3 sy = dFdy(VERTEX);
		vec3 r1 = cross(sy, NORMAL);
		vec3 r2 = cross(NORMAL, sx);
		float det = dot(sx, r1);
		float bs = dFdx(hy) * wy * 0.035;
		float bt = dFdy(hy) * wy * 0.035;
		vec3 gr = sign(det) * (bs * r1 + bt * r2);
		NORMAL = normalize(abs(det) * NORMAL - gr);
	}
	if (tavan < 0.999) {
		float lf = dot(out_c, vec3(0.2126, 0.7152, 0.0722));
		float diz = tavan * 0.6;
		if (lf > diz) {
			float l2 = diz + (tavan - diz) * tanh((lf - diz) / (tavan - diz));
			out_c *= l2 / lf;
		}
	}
	// G30d (madde 8): kıl deseni tavandan SONRA (tavan açık donda desenin kontrastını da sıkıştırıyordu: c8a878 yakından
	// düz krem)
	if (kil > 0.0) {
		// kısa kıl ve deri: nesne uzayında boy yönünde (z) uzamış ince gürültü (kıl yatışı) ve orta ölçekli leke; dokuyla
		// çarpılır (renk dokudan), post piksellerinde; uzakta söner
		vec3 kp = v_pos * vec3(160.0, 160.0, 48.0);
		float kn = _gurultu(kp) * 0.6 + _gurultu(kp * 2.07 + vec3(4.1, 2.3, 7.7)) * 0.4;
		float lk = _gurultu(v_pos * 9.0 + vec3(1.3, 5.1, 2.7));
		float pd = length(fwidth(kp));
		float wk = kil * w_post * (1.0 - smoothstep(0.5, 1.2, pd));
		out_c *= 1.0 + wk * ((kn - 0.5) * 0.55 + (lk - 0.5) * 0.25);
	}
	ALBEDO = out_c;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	SPECULAR = 0.3;
	RIM = 0.18;
	RIM_TINT = 0.5;
	EMISSION = out_c * gece;
}

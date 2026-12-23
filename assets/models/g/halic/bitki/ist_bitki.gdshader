shader_type spatial;
// IST3D bitki gölgelendiricisi (P9). Tek malzeme, tek atlas: bitki_renk.jpg (RGB, sRGB) + bitki_nrm.png (RG normal · B: yaprakta ışık geçirgenliği, kabukta pürüz · A saydamlık).
// Köşe verisi (SARTNAME §9.2 ile aynı anlam): COLOR.r gök payı · COLOR.g yer payı · COLOR.b kir (0) · COLOR.a ton (0,5 nötr)
//   CUSTOM0.x = 30 + 32·salınım(7 bit) + 4096·titreme(6) + 262144·evre(6)   (katman 30 = bitki, kitte kullanılmaz; bit düzeni §9.2 ile aynı)
//   CUSTOM0.y = yaprak kartının kendi normali (sekizyüzlü 12+12 bit): yandan görünen kart yumuşakça erir
//   UV2 = dalcık kartının köşe kayması (m); 0 = sabit yüzey. Titreme biti 63 = pişmiş görünüm kubbesi: UV2 yarı en/boy (m), evre + salınım göz içi yer, CUSTOM0.y görünüm hücresi (4 piksel birim)
//   INSTANCE_CUSTOM.x = örnek tonu (0 = verilmedi = nötr 0,5) · INSTANCE_CUSTOM.y = temas gölgesi (0 = yok, 1 = tam; gövde dibindeki ot için)
// Doku okuması: 2. Işık: gok_ust / gok_ufuk / yer_sekme / yangin SARTNAME §9.5 adlarıyla.
// Saydamlık: Godot 4.4.1 Compatibility alpha_to_coverage'ı YOK SAYIYOR (ölçüldü: kaynak/sina/a2c.gd, rampa 0→1 tek adım). Onun yerine depth_prepass_alpha:
//   dolu yaprak derinlik ön geçişine yazılır (sıralama sorunu yok, üst üste boyama az), yalnız bir piksellik kenar karışır → saçaksız kenar.
render_mode ambient_light_disabled, cull_disabled, depth_prepass_alpha;
uniform float gunes_kat = 1.0;
uniform sampler2D bitki_renk : filter_linear_mipmap_anisotropic, repeat_disable;   // source_color YAZILMAZ
uniform sampler2D bitki_nrm : filter_linear_mipmap, repeat_disable;
uniform sampler2D ist_dunya : filter_linear, repeat_disable, hint_default_white;   // SARTNAME §4 dünya kapanma haritası; verilmezse 1 sayılır
uniform mat4 ist_dunya_xf = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.5, 0.0, 0.5, 1.0));
uniform vec3 gok_ust = vec3(0.30, 0.40, 0.58); uniform vec3 gok_ufuk = vec3(0.44, 0.46, 0.48); uniform vec3 yer_sekme = vec3(0.30, 0.26, 0.20); uniform vec3 yangin = vec3(0.0);
uniform float ruzgar : hint_range(0.0, 3.0) = 1.0;            // 0 durgun · 1 esinti · 2,5 fırtına
uniform vec2 ruzgar_yon = vec2(0.86, 0.51);
uniform float gecirme : hint_range(0.0, 2.0) = 1.0;           // yaprağın arkasından gelen güneş
uniform float ton_guc : hint_range(0.0, 1.0) = 1.0;           // örnek başına ton farkı
uniform float cicek_doy = 1.0;
uniform float islak = 0.0;
uniform float poz = 0.92;                                     // Environment.tonemap_exposure ile AYNI olmalı
uniform float son = 1.0;                                      // KARAR 2: 1 = glow/adjustment açık (oyun), 0 = düz Environment
uniform float doy : hint_range(0.0, 1.0) = 1.0;               // az ışıkta renk doygunluğu düşer (gece göz renk görmez); isik() yazar
varying vec3 dn; varying vec3 dp; varying flat float yaprak; varying flat float ozk; varying float ark_l; varying flat float ton_o; varying float yan; varying vec2 dun_o; varying float cic; varying vec3 kw; varying vec3 kv; varying float otl; varying vec3 is_l; varying vec3 al_l; varying flat vec3 gor; varying vec4 uvb; varying flat float golge; varying float kw_g; varying flat float tem;      // gor: pişmiş görünüm mü, iki görünümün aynası · uvb: ikinci görünüm + karışım payı
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); return max(1.055 * pow(e, vec3(0.41666667)) - 0.055, 12.92 * e * step(e, vec3(0.0031308))); }
// KARAR 1 + 2: Compatibility gölgeli ışığı ayrı geçişte, sRGB'ye çevrilmiş renge ekler; light() c = Ti(T(ortam + güneş) - T(ortam)) verir → toplam doğrusal olur.
//   son = 1: glow ya da adjustment açık (OYUN), ton eğrisi en sonda → T yalnız sRGB · son = 0: düz Environment → T = Filmic (beyaz 1) + sRGB
vec3 dogk(vec3 c) { c = max(c, vec3(0.0)); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 T(vec3 x) { x *= poz; if (son > 0.5) return cik(x); vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) { if (son > 0.5) return dogk(y) / poz; vec3 f = dogk(min(y, vec3(0.999))) * 0.578355 + 0.0333333, a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06, c = 0.06 * f - 0.002; return (-b - sqrt(max(b * b - 4.0 * a * c, vec3(0.0)))) / (2.0 * a) / poz; }
void vertex() {
	golge = step(0.5, PROJECTION_MATRIX[3][3]); int k = int(CUSTOM0.x + 0.5); float sal = float((k >> 5) & 127) / 127.0, tit = float((k >> 12) & 63) / 63.0, faz = float((k >> 18) & 63) / 63.0 * 6.2832;
	yaprak = step(0.008, tit); ozk = 0.0; ton_o = INSTANCE_CUSTOM.x > 0.0 ? INSTANCE_CUSTOM.x : 0.5;
	vec3 o = MODEL_MATRIX[3].xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 ol2 = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)); dn = normalize(mat3(MODEL_MATRIX) * (NORMAL / ol2)); tem = INSTANCE_CUSTOM.y;      // eşitsiz ölçekte normal ters devrikle döner
	{      // her ağaç kendi eğriliğinde, kendi şişkinliğinde: aynı külahın kopyaları dizilmesin (yalnız 2 m'den yüksekte)
		float hs = fract(sin(dot(floor(o.xz * 10.0), vec2(12.9898, 78.233))) * 43758.5453), yy = max(w.y - o.y, 0.0), ys = smoothstep(1.5, 5.0, yy); vec2 rr = w.xz - o.xz; float th = atan(rr.y, rr.x + 1e-5);
		w.xz = o.xz + rr * (1.0 + ys * (0.13 * sin(yy * 0.85 + hs * 41.0) + 0.09 * sin(yy * 2.1 + hs * 17.0 + th) + 0.10 * sin(2.0 * th + hs * 23.0 + yy * 0.5))) + ys * yy * 0.045 * (hs - 0.2) * vec2(cos(hs * 61.0), sin(hs * 61.0));
	}
	int kk = int(CUSTOM0.y + 0.5); vec2 e = vec2(float(kk & 4095), float((kk >> 12) & 4095)) / 4095.0 * 2.0 - 1.0; vec3 kn = vec3(e.x, 1.0 - abs(e.x) - abs(e.y), e.y); float kt = max(-kn.y, 0.0); kn.x += kn.x >= 0.0 ? -kt : kt; kn.z += kn.z >= 0.0 ? -kt : kt;
	kw = normalize(mat3(MODEL_MATRIX) * kn); gor = vec3(step(0.99, tit), 1.0, 1.0); uvb = vec4(UV, 0.0, 0.0); bool dal = dot(UV2, UV2) > 1e-6 && gor.x < 0.5;
	if (gor.x > 0.5) {                                              // uzak kademe: yakın ağaçtan pişmiş görünüm (8 yön + yukarıdan 4 yön), kameraya dönen kubbeye giyilir
		float ol = length(MODEL_MATRIX[1].xyz), dik = step(0.5, PROJECTION_MATRIX[3][3]); vec3 f = normalize(mix(CAMERA_POSITION_WORLD - w, INV_VIEW_MATRIX[2].xyz, dik)), fm = normalize(f * mat3(MODEL_MATRIX));
		vec2 yl = vec2(floor(float((k >> 18) & 63) * 15.0 / 63.0 + 0.5) - 7.0, 0.0) / 6.0; yl.y = (float((k >> 5) & 127) - 64.0) / 60.0; vec2 hu = floor(vec2(float(kk & 4095), float((kk >> 12) & 4095)) * 255.0 / 4095.0 + 0.5) * 4.0 / 2048.0; float hw = hu.x * 0.5 - 4.0 / 2048.0, uc = UV.x - yl.x * hw;
		float el = asin(clamp(fm.y, -1.0, 1.0)), ustt = step(0.33 + 0.10 * fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5), el), m = mix(8.0, 4.0, ustt), az = fract(atan(fm.z, fm.x) / 6.2831853 + 1.0) * m, i0 = floor(az), i1 = mod(i0 + 1.0, m); i0 = mod(i0, m);
		gor.yz = 1.0 - 2.0 * step(vec2(m * 0.5 - 0.5), vec2(i0, i1)); vec2 su = mod(vec2(i0, i1), m * 0.5) + 4.0 * ustt; uvb = vec4(uc + yl.x * gor.z * hw + mod(su.y, 3.0) * hu.x, UV.y + floor(su.y / 3.0) * hu.y, smoothstep(0.38, 0.62, fract(az)), 0.0); UV = vec2(uc + yl.x * gor.y * hw + mod(su.x, 3.0) * hu.x, UV.y + floor(su.x / 3.0) * hu.y);
		vec3 u = normalize(vec3(1e-5, 1.0, 0.0) - f * f.y), s = cross(u, f); float a = UV2.x * ol, hh = UV2.y * ol * cos(el) + 0.8 * a * abs(sin(el)); w += s * yl.x * a + u * yl.y * hh + f * a * 0.75 * sqrt(max(0.0, 1.0 - dot(yl, yl))) * (1.0 - 2.0 * dik); uvb.w = yl.y; dn = f; sal = 0.12 + 0.10 * yl.y; tit = 0.0; }
	if (dal) {                                                      // dalcık kartı: dal ekseni (kw) ekranda korunur, kart onun çevresinde kameraya döner; yandan uzayan doku olmaz
		float ol = length(MODEL_MATRIX[1].xyz), dik = step(0.5, PROJECTION_MATRIX[3][3]); vec3 f = normalize(mix(CAMERA_POSITION_WORLD - w, INV_VIEW_MATRIX[2].xyz, dik));
		float oz = clamp(step(0.75, UV.x) * step(0.875, UV.y) + step(0.125, UV.x) * step(UV.x, 0.25) * step(0.5, UV.y) * step(UV.y, 0.75) + step(UV.x, 0.125) * step(0.625, UV.y) * step(UV.y, 0.75) + step(0.4375, UV.x) * step(UV.x, 0.5) * step(0.75, UV.y) * step(UV.y, 0.8125), 0.0, 1.0);      // öbek karosu mu (orta kademe)
		ozk = oz; vec3 ek = kw - f * dot(kw, f); float kis = 1.0 - length(ek); ek += (INV_VIEW_MATRIX[1].xyz - f * dot(INV_VIEW_MATRIX[1].xyz, f)) * 0.30 * kis; ek = normalize(ek + vec3(1e-5, 2e-5, 0.0)); float ds = (fract(faz * 2.546 + dot(VERTEX, vec3(3.17, 5.31, 4.73))) - 0.5) * 3.2 * max(kis, 0.38 * oz); ek = ek * cos(ds) + cross(ek, f) * sin(ds);      // ekseni bize bakan dalcık rastgele döner: tepeden bakışta lahana sarmalı olmaz
		 float sl = (0.6 * sin(TIME * 5.1 + faz * 3.0) + 0.4 * sin(TIME * 7.7 + faz * 5.0 + w.x)) * 0.075 * ruzgar; ek = ek * cos(sl) + cross(ek, f) * sin(sl);      // dalcık sapında titrer
		vec3 of = (cross(ek, f) * UV2.x + ek * UV2.y) * ol; float rr = max(abs(UV2.x), abs(UV2.y)) * ol; w += of; dn = normalize(dn + of / rr * mix(0.40, 0.10, oz));      // öbek kartı (orta kademe) top gibi kabarmaz
		w -= f * rr * 2.2 * dik; }                                  // gölge geçişi (dik izdüşüm): kart ışıktan geri çekilir, komşusunu düz çizgiyle kesmez
	float t = TIME, g = 0.65 + 0.35 * sin(t * 0.37 + dot(o.xz, vec2(0.05, 0.031)));                                       // esinti dalgası
	float s = sin(t * 1.25 + o.x * 0.21 + o.z * 0.17) * 0.6 + sin(t * 0.71 + o.x * 0.13) * 0.4 + 0.35;
	vec3 yn = vec3(ruzgar_yon.x, 0.0, ruzgar_yon.y);
	w += yn * (s * sal * 0.30 * g * ruzgar);
	w += vec3(sin(t * 2.3 + faz + w.y * 0.7), 0.55 * sin(t * 2.9 + faz * 1.7), cos(t * 2.1 + faz * 1.3 + w.x * 0.6)) * (0.030 * tit * g * ruzgar);   // dal ucu
	if (!dal) w += yn * (s * tit * tit * yaprak * 0.055 * g * ruzgar);          // ot eğilir
	otl = dal ? 0.0 : yaprak * smoothstep(0.55, 0.20, abs(dot(kw, dn))) * smoothstep(0.75, 0.95, dn.y);   // dik duran ot yaprağı
	yan = dal || gor.x > 0.5 ? 1.0 : abs(dot(kw, normalize(w - CAMERA_POSITION_WORLD)));
	vec3 d = (ist_dunya_xf * vec4(w + vec3(dn.x, 0.0, dn.z) * 0.15, 1.0)).xyz; vec4 h = textureLod(ist_dunya, d.xz, 0.0); float yk = clamp(d.y / max(h.g * 32.0, 0.5), 0.0, 1.0);
	dun_o = vec2(mix(mix(h.r, h.a, 1.0 - abs(dn.y)), 1.0, yk * yk), h.b);                                             // ist3d.gdshader ile aynı okuma
	dp = w; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 uv = UV + yaprak * (1.0 - gor.x) * 0.0009 * ruzgar * vec2(sin(TIME * 7.3 + UV.y * 170.0 + dp.x * 2.0), cos(TIME * 6.1 + UV.x * 150.0 + dp.z * 2.0));      // yaprak titremesi: doku içinde ~2 piksel
	vec3 a = texture(bitki_renk, uv, -0.9 * gor.x - 0.8 * ozk).rgb; vec4 q = texture(bitki_nrm, uv, -0.5 * ozk);
	vec2 gx = dFdx(UV) * 2048.0, gy = dFdy(UV) * 2048.0; float mip = max(0.0, 0.5 * log2(max(dot(gx, gx), dot(gy, gy)) + 1e-8));
	vec3 gn = vec3(0.0);
	if (gor.x > 0.5) {                                              // iki komşu yön yumuşakça karışır; normal kart düzleminden dünyaya döner
		vec4 q2 = texture(bitki_nrm, uvb.xy); vec2 tb = UV * 2048.0 * 0.42, bc = floor(tb), bf = fract(tb); bf = bf * bf * (3.0 - 2.0 * bf); vec4 bs = fract(sin(vec4(dot(bc, vec2(12.99, 78.23)), dot(bc + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(bc + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(bc + 1.0, vec2(12.99, 78.23)))) * 4375.85); float bz = smoothstep(-0.10, 0.10, uvb.z * 1.2 - 0.1 - mix(mix(bs.x, bs.y, bf.x), mix(bs.z, bs.w, bf.x), bf.y));      // iki görünüm saydam üst üste binmez: yaprak öbeği boyunda yamalarla biri ötekine geçer
		a = mix(a, texture(bitki_renk, uvb.xy, -0.9).rgb, bz); vec2 n2 = mix((q.rg * 2.0 - 1.0) * vec2(gor.y, 1.0), (q2.rg * 2.0 - 1.0) * vec2(gor.z, 1.0), bz); q = mix(q, q2, bz);
		vec3 f = normalize(CAMERA_POSITION_WORLD - dp), u = normalize(vec3(1e-5, 1.0, 0.0) - f * f.y); gn = normalize(cross(u, f) * n2.x + u * n2.y + f * sqrt(max(0.02, 1.0 - dot(n2, n2))));
		vec2 tx = UV * 2048.0, hc = floor(tx * 1.15), hf = fract(tx * 1.15); hf = hf * hf * (3.0 - 2.0 * hf); vec4 hs = fract(sin(vec4(dot(hc, vec2(12.99, 78.23)), dot(hc + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(hc + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(hc + 1.0, vec2(12.99, 78.23)))) * 4375.85);
		float yk = (mix(mix(hs.x, hs.y, hf.x), mix(hs.z, hs.w, hf.x), hf.y) - 0.5) * smoothstep(1.5, 0.7, max(length(gx), length(gy))) * smoothstep(0.02, 0.10, a.g); a *= 1.0 + 0.19 * yk;                    // yaprak ucu ölçeğinde benek: yakın sınırda (90 m) kenar tırtıklı, yüzey yapraklı durur; uzakta söner
		float al = q.a * (1.0 + 0.10 * mip) + 0.62 * yk * smoothstep(0.02, 0.25, q.a) * smoothstep(1.0, 0.75, q.a); ALPHA = clamp((al - 0.5) / max(fwidth(al), 0.02) + 0.5, 0.0, 1.0); }
	else if (yaprak > 0.5) {
		float yz = abs(dot(normalize(cross(dFdx(dp), dFdy(dp))), normalize(CAMERA_POSITION_WORLD - dp)));                                // yüzeyin gerçek eğimi: kıvrık kartın yan dönen parçası
		float al = q.a * (1.0 + 0.10 * mip) * smoothstep(0.24, 0.62, yan) * smoothstep(0.18, 0.46, yz);                                                    // mip seyrelme telafisi + yandan görünen kart erir
		if (golge > 0.5) { vec2 t9 = UV * 2048.0 / 13.0, hc = floor(t9), hf = fract(t9); hf = hf * hf * (3.0 - 2.0 * hf); vec4 hs = fract(sin(vec4(dot(hc, vec2(12.99, 78.23)), dot(hc + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(hc + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(hc + 1.0, vec2(12.99, 78.23)))) * 4375.85);
			al *= step(0.42, mix(mix(hs.x, hs.y, hf.x), mix(hs.z, hs.w, hf.x), hf.y));
			t9 = vec2(dot(dp, INV_VIEW_MATRIX[0].xyz), dot(dp, INV_VIEW_MATRIX[1].xyz)) * 3.1; hc = floor(t9); hf = fract(t9); hf = hf * hf * (3.0 - 2.0 * hf); hs = fract(sin(vec4(dot(hc, vec2(12.99, 78.23)), dot(hc + vec2(1.0, 0.0), vec2(12.99, 78.23)), dot(hc + vec2(0.0, 1.0), vec2(12.99, 78.23)), dot(hc + 1.0, vec2(12.99, 78.23)))) * 4375.85);
			al *= step(mix(mix(hs.x, hs.y, hf.x), mix(hs.z, hs.w, hf.x), hf.y), 0.74); }      // ışık huzmesi: bütün yaprak katlarında aynı yerde açılan delik → yerde güneş benekleri                                              // gölge geçişi: yaprak boyunda delikler → iki kart düzleminin kesiştiği yerde cetvel çizgisi değil benekli gölge
		al = (al - 0.5) / max(fwidth(al), 0.02) + 0.5; ALPHA = clamp(al, 0.0, 1.0); } else ALPHA = 1.0;
	vec3 N = normalize(dn), p1 = dFdx(dp), p2 = dFdy(dp); vec2 u1 = dFdx(UV), u2 = dFdy(UV); float det = u1.x * u2.y - u2.x * u1.y; det = det < 0.0 ? -1.0 : 1.0;
	vec3 Tg = (p1 * u2.y - p2 * u1.y) * det, B = (p2 * u1.x - p1 * u2.x) * det; float s = inversesqrt(max(max(dot(Tg, Tg), dot(B, B)), 1e-24));     // gerçek dP/dU, dP/dV: ekran yönünden bağımsız
	vec2 n = (q.rg * 2.0 - 1.0) * (yaprak > 0.5 ? 0.45 : 1.0); vec3 Np = normalize(N + (Tg * n.x - B * n.y) * s); if (gor.x > 0.5) { N = gn; Np = gn; }
	vec3 r = a * (0.80 + 0.40 * COLOR.a); float to = (ton_o - 0.5) * 2.0 * ton_guc;
	r *= mix(vec3(1.0), yaprak > 0.5 ? vec3(1.0 + 0.10 * to, 1.0 + 0.07 * to, 1.0 - 0.10 * to) : vec3(1.0 + 0.08 * to), 1.0); r *= (1.0 - 0.25 * islak) * (1.0 - 0.40 * tem); cic = smoothstep(0.0, 0.10, a.b - a.g); float aks = smoothstep(1.3, 2.2, gok_ufuk.r / max(gok_ufuk.b, 1e-3)), dy = smoothstep(0.35, 1.0, doy);      // aks: akşam kızıllığı
	r = mix(r, vec3(dot(r, vec3(0.30, 0.59, 0.11))) * vec3(0.98, 1.0, 1.02), 0.45 * aks * (1.0 - yaprak));      // akşam güneşinde kabuk somon rengi parlamaz
	float sari = yaprak * smoothstep(0.16, 0.34, min(a.r, a.g) - a.b) * smoothstep(0.42, 0.60, a.r); r *= 1.0 - sari * max(0.60 * aks, 0.86 * (1.0 - dy));      // sarı çiçek alacada ve gecede kendi ışığı varmış gibi parlamaz
	r = mix(vec3(dot(r, vec3(0.30, 0.59, 0.11))) * mix(mix(vec3(1.02, 1.00, 0.82), vec3(0.74, 0.96, 1.20), yaprak), vec3(1.0), doy), r, dy * (1.0 - yaprak * max(cic, smoothstep(0.12, 0.30, a.r - a.g)) * max(0.36 * aks, 0.95 * (1.0 - dy)))); float ak = yaprak * max(cic * 0.55, smoothstep(0.50, 0.68, a.b));                                                       // çiçek (mavi > yeşil ya da ak): ince taç yaprağı gölgede kirlenmez
	float kap = gor.x > 0.5 ? q.b * mix(0.72, 1.06, smoothstep(-0.95, 0.35, uvb.w)) : COLOR.r, kap0 = kap;      // uzak tacın altı koyu: hacim
	 kap *= 1.0 - 0.28 * yaprak * (1.0 - kap); kap = mix(kap, 1.0, 0.18 * ak); float ark = yaprak * (1.0 - gor.x) * smoothstep(-0.05, 0.55, -dot(N, normalize(CAMERA_POSITION_WORLD - dp))) * (1.0 - 0.70 * cic) * (1.0 - 0.85 * smoothstep(0.20, 0.70, N.y) * smoothstep(-0.30, 0.02, normalize(CAMERA_POSITION_WORLD - dp).y)); ark_l = ark; kap *= 1.0 - 0.66 * ark; kap = max(kap, (1.0 - doy) * mix(0.55, 1.60, yaprak)); kap = mix(kap, 1.0, 0.60 * otl * smoothstep(14.0, 48.0, length(CAMERA_POSITION_WORLD - dp)));      // uzakta ot kütlesi zeminle aynı tona erir, ufukta koyu çizgi kalmaz
	      // ark: yaprağın arkası görünüyor (taca alttan bakış): gök ışığı değil süzülen ışık                                            // gece: gölge kara deliğe dönmez
	float g = kap * dun_o.x * clamp((1.15 + Np.y) / (1.15 + N.y), 0.4, 1.7), y = COLOR.g * dun_o.y * clamp((1.15 - Np.y) / (1.15 - N.y), 0.4, 1.7);
	float ack = 0.25 + 0.75 * smoothstep(0.0, 0.45, dun_o.x), skm = (kap * (1.0 - dun_o.x) * (0.40 + 0.45 * dun_o.y) + COLOR.g * (1.0 - dun_o.y) * 0.35) * ack;      // KARAR 4: komşu yapının kapattığı gökten o yapının yüzü görünür, gölgedeki zemin de sektirir (ist3d ile aynı formül)
	vec3 ysk = mix(yer_sekme, vec3(dot(yer_sekme, vec3(0.30, 0.59, 0.11))) * vec3(0.90, 1.08, 0.72), 0.70 * aks * yaprak);      // akşam: alçak çalı ve ota yerden seken ışık yeşil otun rengindedir, pas rengi değil
	vec3 isi = mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y + 0.22 * aks * yaprak, 0.0, 1.0)) * g + (ysk + yangin) * y + ysk * skm;
	isi *= 1.0 + 1.5 * (1.0 - doy) * yaprak; isi += aks * dy * yaprak * (1.0 - cic) * clamp(0.075 / (dot(dog(r), vec3(0.30, 0.59, 0.11)) + 0.02), 0.2, 1.8) * vec3(0.014, 0.046, 0.020);      // akşam: gölgedeki koyu çalı siste pas rengine kaymaz
	isi += (1.0 - dy) * clamp(0.105 / (dot(dog(r), vec3(0.30, 0.59, 0.11)) + 0.02), 1.0, 2.4) * mix(vec3(0.020, 0.025, 0.030), vec3(0.080, 0.112, 0.140) * (0.45 + 0.55 * smoothstep(-0.4, 0.9, Np.y)) * mix(1.0, 0.45, cic), yaprak); isi *= 1.0 - yaprak * cic * max(0.30 * aks, 0.35 * (1.0 - dy));                                                                                     // gece: gözün karanlığa alışması; ay gölgesindeki yaprak kara leke olmaz
	if (yaprak > 0.5) isi *= mix(mix(mix(vec3(1.0, 1.04, 0.92), vec3(0.86, 1.03, 0.90), aks), vec3(1.02, 1.06, 0.80), dy * (1.0 - aks)), vec3(1.03, 0.96, 1.02), cic);                                                                           // yaprak arası sekme: hafif yeşil
	isi *= mix(vec3(1.0), vec3(0.92, 0.72, 0.56), aks * yaprak * (1.0 - cic) * smoothstep(0.34, 0.60, a.b));      // akşam: beyaz çiçek güneş rengini alır, kendi ışığı varmış gibi durmaz
	r = mix(vec3(dot(r, vec3(0.30, 0.59, 0.11))), r, mix(1.0, cicek_doy, yaprak * cic));      // 18B: erguvan karenin en doygun rengi olmasın
	ALBEDO = r; SPECULAR = 0.0; ROUGHNESS = yaprak > 0.5 ? 0.70 : q.b;      /* SPECULAR 0: motor eğik yüzeye gök yansıması ekler, taç buğulanır; parlama light() içinde */ NORMAL = normalize((VIEW_MATRIX * vec4(Np, 0.0)).xyz); al_l = dog(r); is_l = al_l * isi; EMISSION = cik(is_l); kv = (VIEW_MATRIX * vec4(kw, 0.0)).xyz;
	kw_g = mix(0.28, 1.0, smoothstep(0.45, 0.95, doy));      // ay ışığında yaprak taştan parlak olmaz
	BACKLIGHT = vec3((gor.x > 0.5 ? 0.68 : q.b) * gecirme * yaprak * mix(0.35, 1.0, doy), kap0, yaprak);                                                                 // light() için: geçirgenlik, gök payı, yaprak mı
}
void light() {
	float aks = smoothstep(1.3, 2.2, gok_ufuk.r / max(gok_ufuk.b, 1e-3)) * BACKLIGHT.z * (1.0 - cic);
	vec3 lr = mix((LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0)), vec3(dot((LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0)), vec3(0.30, 0.59, 0.11))), 0.50 * BACKLIGHT.z * (1.0 - 0.6 * cic) + 0.10 * aks) * mix(vec3(1.0), vec3(0.91, 0.97, 0.84), aks);                            // yaprak ışığı saçar: turuncu güneşte hardala dönmez, altın yeşil kalır
	float nl = dot(NORMAL, LIGHT); float yp = BACKLIGHT.z; float ic = mix(1.0, smoothstep(0.10, 0.62, BACKLIGHT.y), 0.75 * yp);   // taç içi güneş almaz
	float d = mix(max(nl, 0.0), clamp((nl + 0.18) / 1.18, 0.0, 1.0) * 0.82, yp); float ark = ark_l; d *= 1.0 - 0.50 * ark; d = max(d, otl * mix(0.85, 0.42, aks) * abs(dot(kv, LIGHT))); float gol = mix(ATTENUATION, 0.10 + 0.90 * ATTENUATION, yp * (1.0 - otl)); if (gor.x > 0.5) gol *= mix(0.15, 1.0, smoothstep(-0.05, 0.45, nl));      // pişmiş kubbe kendine gölge düşürmez: tacın güneşsiz yanını normal karartır
	
	float ters = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0); float gec = BACKLIGHT.x * (clamp(-nl * 0.6 + 0.35, 0.0, 1.0) * 0.30 + ters * 0.45);
	vec3 g = (vec3(d) + gec * mix(mix(vec3(0.72, 1.00, 1.02), vec3(1.06, 1.00, 0.50), smoothstep(0.45, 0.95, doy)), vec3(1.05, 0.90, 1.05), cic)) * gol * ic * lr / PI * mix(1.0, kw_g, yp) * mix(vec3(1.0), vec3(0.30, 0.32, 0.12), ark), al = max(al_l, vec3(1e-3));
	vec3 H = normalize(VIEW + LIGHT); float us = mix(60.0, 9.0, ROUGHNESS); g = al * g + pow(max(dot(NORMAL, H), 0.0), us) * max(nl, 0.0) * mix(0.10, 0.0, yp) * (1.0 - ROUGHNESS) * 2.0 * gol * ic * lr / PI;
	DIFFUSE_LIGHT += max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)) / al;
}

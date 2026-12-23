// Kaynak: IST3D P1 teslimi + tools/ist3d/golgelendirici.py (elle değiştirilmez)
shader_type spatial;
// IST3D tek kit gölgelendiricisi (P1). Adlar, kanallar ve birimler sözleşmedir (SARTNAME §9); yalnız gövde değişir. ist_kumas ve ist_temas bu dosyadan `turet.py` ile çıkar.
render_mode ambient_light_disabled, diffuse_lambert, specular_schlick_ggx, cull_back;
uniform sampler2DArray ist_renk : filter_linear_mipmap_anisotropic, repeat_enable;   // 24 katman, sRGB değer (source_color YAZILMAZ)
uniform sampler2DArray ist_nrk : filter_linear_mipmap_anisotropic, repeat_enable;    // R,G eğim (+U, +V yönü; 0,5 düz) · B pürüz · A kuytu
uniform sampler2D ist_ince : filter_linear_mipmap_anisotropic, repeat_enable;        // R,G eğim · B parlaklık; 0,5 m
uniform sampler2D ist_makro : filter_linear_mipmap, repeat_enable;                   // R ton · G akıntı · B leke; 16 m
uniform sampler2D ist_palet : filter_nearest, repeat_disable;                        // 128×1 sRGB; 0 = beyaz
uniform sampler2D ist_dunya : filter_linear, repeat_disable;                         // R zeminin gök payı · G açılma yüksekliği/32 m · B güneş gören zemin payı · A dik yüzün ÖNÜNDEKİ gök payı (kendi yapısı hariç, 0,5'e bölünmüş)
uniform sampler2D uzak_renk : filter_linear_mipmap_anisotropic, repeat_disable;      // uzak sayfa (katman 31 olan üçgenler UV2 ile okur)
uniform sampler2D uzak_nrk : filter_linear_mipmap_anisotropic, repeat_disable;       // R,G eğim · B pürüz · A kuytu
uniform mat4 ist_dunya_xf = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.5, 0.0, 0.5, 1.0));   // dünya m → (u, yükseklik m, v)
uniform vec3 gok_ust = vec3(0.30, 0.42, 0.62); uniform vec3 gok_ufuk = vec3(0.42, 0.45, 0.48); uniform vec3 yer_sekme = vec3(0.30, 0.26, 0.20); uniform vec3 yangin = vec3(0.0);
uniform float islak : hint_range(0.0, 1.0) = 0.0; uniform float ince_guc = 0.24; uniform int hata_ayikla = 0;
// --- KARAR 1-2: Compatibility gölgeli ışığı ayrı geçişte, sRGB'ye çevirdikten SONRA toplar. light() öyle bir pay verir ki ekranda T(ortam) + T(pay) = T(ortam + güneş) çıkar.
uniform float poz = 1.0;        // Environment.tonemap_exposure ile AYNI olmalı
uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;        // 1: glow ya da adjustment açık (oyun) → geçişler yalnız sRGB'de toplanır; 0: düz sahne → Filmic + sRGB
uniform float golgeli = 1.0;    // güneş gölge düşürüyor mu; uniform kapatılırsa motor zaten doğru toplar
uniform float lamba_golgeli = 1.0;    // gölgesiz meşale/fener taban geçişte doğrusal toplanır: öyle sahnede 0 verilir
varying vec3 is_l; varying vec3 ny_l; varying vec3 al_l; varying vec3 f0_l; varying float ao_l;
varying flat float kat; varying flat vec3 boya; varying flat float ton_o; varying float nem; varying float gevsek; varying vec3 dp; varying vec2 dun_o; varying flat vec3 ort_r;
const vec3 ORT[24] = vec3[24](vec3(0.6039, 0.5529, 0.4549), vec3(0.5451, 0.5216, 0.4588), vec3(0.6196, 0.5725, 0.4902), vec3(0.5216, 0.4824, 0.4118), vec3(0.6196, 0.6078, 0.5804), vec3(0.5176, 0.2980, 0.2353), vec3(0.5804, 0.3765, 0.2902), vec3(0.5843, 0.5333, 0.4431), vec3(0.5216, 0.4784, 0.4039), vec3(0.4667, 0.4392, 0.3725), vec3(0.8000, 0.8000, 0.8000), vec3(0.8000, 0.8000, 0.8000), vec3(0.8000, 0.8000, 0.8000), vec3(0.4784, 0.4078, 0.3137), vec3(0.8000, 0.8000, 0.8000), vec3(0.4196, 0.3529, 0.2745), vec3(0.1176, 0.1059, 0.0980), vec3(0.8000, 0.8000, 0.8000), vec3(0.4784, 0.4196, 0.3294), vec3(0.3725, 0.3176, 0.2510), vec3(0.4627, 0.4392, 0.2902), vec3(0.2706, 0.2588, 0.2471), vec3(0.8000, 0.8000, 0.8000), vec3(0.4902, 0.4157, 0.2824));    // katman_palet.json ortalamaları (donmuş)
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); vec3 s = 1.055 * pow(e, vec3(0.41666667)); for (int i = 0; i < 3; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878); return s; }
// motorun kendi sRGB çifti (parçalı); cik/dog ise motorun GİRİŞTE kullandığı yaklaşığın tersi ve kendisi
vec3 T(vec3 x) { x = max(x * poz, vec3(0.0)); if (son < 0.5) { x = ((x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333) / 0.578355; } x = clamp(x, vec3(0.0), vec3(1.0)); return mix(1.055 * pow(x, vec3(0.41666667)) - 0.055, x * 12.92, lessThan(x, vec3(0.0031308))); }
vec3 Ti(vec3 y) { y = clamp(y, vec3(0.0), vec3(0.9995)); vec3 f = mix(pow((y + 0.055) / 1.055, vec3(2.4)), y / 12.92, lessThan(y, vec3(0.04045))); if (son < 0.5) { f = f * 0.578355 + 0.0333333; vec3 a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06; f = (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a); } return f / poz; }
void vertex() {
	int k0 = int(CUSTOM0.x + 0.5);                                                  // 24 bit: katman 5 · palet 7 · nem 6 · gevşeklik 6
	kat = float(k0 & 31); boya = texelFetch(ist_palet, ivec2((k0 >> 5) & 127, 0), 0).rgb; nem = float((k0 >> 12) & 63) / 63.0; gevsek = float((k0 >> 18) & 63) / 63.0;
	ort_r = ORT[min(int(kat + 0.5), 23)];
	//KUMAS
	ton_o = INSTANCE_CUSTOM.x > 0.0 ? INSTANCE_CUSTOM.x : 0.5; dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nd = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 d = (ist_dunya_xf * vec4(dp + vec3(nd.x, 0.0, nd.z) * 0.15, 1.0)).xyz; vec4 h = textureLod(ist_dunya, d.xz, 0.0);
	float yk = clamp(d.y / max(h.g * 32.0, 0.5), 0.0, 1.0); dun_o = vec2(mix(mix(h.r, h.a, 1.0 - abs(nd.y)), 1.0, yk * yk), h.b);   // t² eğrisi ve A kanalı: ölçüm canta/dunya/dunya_sina3.py; 0,15 m öne bakış: dunya_harita.py
}
void fragment() {
	bool uz = kat > 30.5; vec2 uv = uz ? UV2 : UV; vec2 u1 = dFdx(uv), u2 = dFdy(uv);                             // katman 31 = uzak sayfa
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX), N = normalize(NORMAL), n1 = dFdx(NORMAL), n2 = dFdy(NORMAL); float uzk = length(VERTEX);
	vec4 a4 = uz ? textureGrad(uzak_renk, uv, u1, u2) : textureGrad(ist_renk, vec3(uv, kat), u1, u2); vec4 q = uz ? textureGrad(uzak_nrk, uv, u1, u2) : textureGrad(ist_nrk, vec3(uv, kat), u1, u2);
	float lod = 0.5 * log2(max(max(dot(u1, u1), dot(u2, u2)), 1e-12)) + 10.0;
	// --- BC1'in 565 yuvarlaması yakında yeşil-pembe leke yapar: parlaklık asıl mipten; renk tonu bir üst öbekten, katman ortalamasından küçük sapması silinir (pas, kabuk gibi gerçek renk farkı kalır)
	if (!uz) { const vec3 LU = vec3(0.30, 0.59, 0.11); vec3 rt = textureLod(ist_renk, vec3(uv, kat), max(lod, 0.0) + 2.6 * (1.0 - smoothstep(1.0, 3.0, lod))).rgb; vec3 c0 = ort_r / max(dot(ort_r, LU), 0.004), dc = rt / max(dot(rt, LU), 0.004) - c0; a4.rgb = (c0 + dc * smoothstep(0.014, 0.045, length(dc) * dot(rt, LU))) * mix(dot(a4.rgb, LU), dot(rt, LU), kat > 20.5 && kat < 21.5 ? 0.85 * (1.0 - smoothstep(0.0, 2.0, lod)) : 0.0); }    // koyu demirde 565 basamağı kare kare görünür: yakında parlaklık da üst mipten
	// --- yakın katman: 1,5 m'de tam, 4 m'de yok; ahşapta (14, 15) damar boyunca uzar, dokumada (22, 23) kısık
	bool ahsap = kat > 13.5 && kat < 15.5; float ig = uz ? 0.0 : ince_guc * (1.0 - smoothstep(1.5, 4.0, uzk)) * (kat > 21.5 ? 0.35 : kat > 9.5 && kat < 12.5 ? 0.35 : 1.0) * (0.25 + 0.75 * smoothstep(0.50, 0.82, q.b)); vec2 io = ahsap ? vec2(0.7, 4.0) : vec2(4.0); vec3 nc = textureGrad(ist_ince, UV * io, u1 * io, u2 * io).rgb;
	vec3 Ng = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float dik = 1.0 - abs(Ng.y);
	vec3 mk = texture(ist_makro, vec2(dp.x + dp.z, mix(dp.x - dp.z, dp.y, step(0.5, dik))) / 16.0).rgb;
	// --- kenar: köşe normallerinin ekrandaki eğriliği (1/m). + dışbükey pah (aşınmış, açık), − içbükey (toz tutar). Ağdan ek veri istemez; uzakta söner
	float eg = (dot(n1, p1) + dot(n2, p2)) / max(dot(p1, p1) + dot(p2, p2), 1e-12); float yakin = 1.0 - smoothstep(7.0, 22.0, uzk); float lu = dot(a4.rgb, vec3(0.30, 0.59, 0.11));
	float kenar = uz ? 0.0 : smoothstep(6.0, 70.0, eg * (0.4 + 1.6 * lu)) * yakin;
	vec3 a = a4.rgb * boya * (0.80 + 0.40 * COLOR.a) * (0.90 + 0.20 * ton_o) * (0.92 + 0.16 * mk.r) * (0.95 + 0.10 * mk.b) * (1.0 + (nc.b - 0.5) * 0.25 * ig);    // makro B: 2 m'lik tekrarı geniş yüzde kırar
	a *= 1.0 + 0.07 * kenar;
	// --- gözenek (0–13): kuytu kanalı orada kenara uzaklık taşır (0,525 = kenar); yakında keskin, uzakta mip ile yumuşak. Büyütülen 2 mm'lik doku bulanık leke kalıyordu
	vec2 gzn = vec2(0.0);
	if (kat < 13.5) {
		float gw = mix(0.10, 0.42, smoothstep(-2.0, 1.2, lod)), yk_ = 1.0 - smoothstep(-1.0, 0.8, lod), qg = q.a + (nc.b - 0.5) * 0.12 * yk_, gz = smoothstep(0.525 + gw, 0.525 - gw, qg); a *= 1.0 - (kat > 9.5 && kat < 12.5 ? 0.22 : 0.42) * gz;
		float dt = u1.x * u2.y - u1.y * u2.x; vec2 dq = vec2(dFdx(q.a), dFdy(q.a)); if (yk_ > 0.0 && abs(dt) > 1e-14) gzn = clamp(vec2(dq.x * u2.y - dq.y * u1.y, dq.y * u1.x - dq.x * u2.x) / dt * 0.0060, -0.5, 0.5) * smoothstep(0.74, 0.50, qg) * yk_; q.a = max(q.a, 0.58);    // oyuğun yamacı: kuytunun eğimi (±4 mm'de 0…1) → güneşe bakan dudağı aydınlanır
	}
	// --- bez dokuması (22): doku 2 mm'lik, ipi taşıyamaz; yakında iki atkı-çözgü dalgası, ipin eni pikselin altına inerken söner
	vec2 ip = uv * 400.0 + (nc.rg - 0.5) * 0.30, ipn = vec2(0.0); float bez = kat > 21.5 && kat < 22.5 ? 1.0 - smoothstep(0.16, 0.46, 400.0 * max(length(u1), length(u2))) : 0.0;
	if (bez > 0.0) { float ust = mod(floor(ip.x) + floor(ip.y), 2.0); vec2 sn = sin(ip * 2.0 * PI), cs = 0.5 - 0.5 * cos(ip * 2.0 * PI); ipn = -sn * mix(vec2(0.07, 0.20), vec2(0.20, 0.07), ust) * bez; vec2 ic_ = fract(sin(floor(ip) * vec2(12.9898, 78.233)) * 43758.5453); a *= 1.0 + 0.08 * bez * (mix(ic_.y, ic_.x, ust) - 0.5); a *= 1.0 - 0.15 * bez * (1.0 - mix(cs.y * (0.55 + 0.45 * cs.x), cs.x * (0.55 + 0.45 * cs.y), ust)) + 0.05 * bez; }
	// --- kir: önce çukura ve su yoluna oturur; nem: koyu ıslaklık, çokluğunda yosun
	//IS{
	float cukur = 1.0 - q.a, kb = COLOR.b;
	// geçişin ORTASI dokuyla yırtılır (0 ve 1 yerinde kalır): dik yüzde yukarı yalayan dil + sıvanın kendi pürtüğü. Köşeden köşeye düz geçiş püskürtme boya gibi okunuyordu
	vec2 dpv = vec2(dp.x + dp.z, mix(dp.x - dp.z, dp.y, step(0.5, dik))); vec2 dpx = dFdx(dpv), dpy = dFdy(dpv); vec3 mz = vec3(0.5);
	if (kb > 0.004 && kb < 0.996) mz = textureGrad(ist_makro, dpv * vec2(0.42, 0.19), dpx * vec2(0.42, 0.19), dpy * vec2(0.42, 0.19)).rgb;    // altıncı okuma yalnız kirin geçiş bandında (KARAR 4)
	float syv = kat > 9.5 && kat < 12.5 ? 1.0 : 0.18; float yrt = (1.00 * (mz.g - 0.5) + 0.45 * (mk.g - 0.5)) * dik + 0.32 * (mz.b - 0.5) + 1.3 * (lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05) - 1.0) * float(!uz) + 0.7 * (cukur - 0.12) + 0.5 * (nc.b - 0.5) * (1.0 - smoothstep(3.0, 9.0, uzk));
	float kr = clamp(kb * (1.0 + 0.9 * cukur) + 4.0 * kb * (1.0 - kb) * clamp(yrt, -0.50, 0.42) * syv - 0.14 * kenar * kb, 0.0, 1.0); kr = mix(kr, smoothstep(0.08, 0.92, kr), 0.45 * syv);
	//}IS
	a = mix(a, a * vec3(0.36, 0.31, 0.25), kr);
	float ny = clamp(nem * (1.0 + 0.9 * (mk.b - 0.5) + 0.8 * cukur), 0.0, 1.0), yer = float(kat > 17.5 && kat < 19.5), yosun = (1.0 - yer) * smoothstep(0.45, 0.95, ny + 0.35 * cukur);    // toprak ve çamurda (18, 19) nem = ıslak parıltı, yosun değil
	a = mix(a, a * mix(vec3(0.62, 0.68, 0.50), vec3(0.60, 0.57, 0.53), yer), ny); a = mix(a, vec3(0.30, 0.34, 0.17) * (0.55 + 0.9 * lu), 0.55 * yosun);
	// --- ıslaklık: gözenekli yüz koyulur ve doyar; su yatay yüzde ve çukurda toplanır
	float su = max(islak * clamp(0.55 + 0.45 * max(Ng.y, 0.0) + 0.6 * cukur, 0.0, 1.0), yer * smoothstep(0.25, 0.95, ny)); float gol = islak * smoothstep(0.75, 0.98, Ng.y) * smoothstep(0.50, 0.75, mk.b + 0.8 * cukur); gol = max(gol, yer * smoothstep(0.88, 1.0, nem));
	a *= mix(vec3(1.0), vec3(0.60, 0.61, 0.63) + 0.10 * a, su); a = mix(a, vec3(0.150, 0.118, 0.080), 0.80 * gol * yer);    // tekerlek izinde duran su bulanıktır
	// --- kabartma. Uzakta eğim zaten mip ile söner; kalanı pürüze aktarılır (parıltı titremesin)
	vec2 n = ((q.rg * 2.0 - 1.0) * (1.0 - 0.65 * su * yer) * (1.0 - 0.20 * gol * yer) * (uz ? 1.0 : mix(0.60, 1.0, smoothstep(-2.6, -0.8, lod))) + (nc.rg * 2.0 - 1.0) * ig + gzn) * (1.0 - 0.62 * gol) + ipn + (nc.rg * 2.0 - 1.0) * 0.006 * gol;    // ıslak çamurda sayfa eğimi kısılır: BC3 basamağı parıltıda kare kare görünür, biçimi ağ taşır
	vec3 b1 = cross(p2, N), b2 = cross(N, p1), Tu = b1 * u1.x + b2 * u2.x, Bv = b1 * u1.y + b2 * u2.y; float s = inversesqrt(max(max(dot(Tu, Tu), dot(Bv, Bv)), 1e-20)) * (dot(cross(p1, p2), N) < 0.0 ? -1.0 : 1.0);   // UV'den türev TBN: teğet akışı yok
	// işaret ZORUNLU: Compatibility çizicisi y eksenini çevirerek çizer; işaretsiz hâlinde bütün kabartma ÇUKUR görünüyordu (ölçüldü 22.12.2026, sina.gd KUBBE)
	NORMAL = normalize(N - (Tu * n.x + Bv * n.y) * s);                                                        // n = yüksekliğin +U ve +V yönündeki eğimi
	vec3 Np = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float g = COLOR.r * dun_o.x * clamp((1.15 + Np.y) / (1.15 + Ng.y), 0.4, 1.7), y = COLOR.g * dun_o.y * clamp((1.15 - Np.y) / (1.15 - Ng.y), 0.4, 1.7);
	// --- seken ışık: komşu yapının kapattığı gök yönünden o yapının yüzü görünür (güneşli sokakta parlak), gölgedeki zemin de göğü sektirir. Dip kapalı yerde (geçit) söner
	float ack = 0.25 + 0.75 * smoothstep(0.0, 0.45, dun_o.x), skm = (COLOR.r * (1.0 - dun_o.x) * (0.40 + 0.45 * dun_o.y) + COLOR.g * (1.0 - dun_o.y) * 0.35) * ack;
	vec3 isi = (mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y, 0.0, 1.0)) * g + (yer_sekme + yangin) * y + yer_sekme * skm) * mix(1.0, q.a, 0.85);
	float sulu = yer * smoothstep(0.60, 0.86, nem), pz = mix(clamp(q.b + 0.10 * kr, 0.3, 1.0), mix(0.42 + 0.20 * yer - 0.22 * sulu, 0.08, gol), su), oy = min(2.0 * (dot(n1, n1) + dot(n2, n2)) + 0.08 * smoothstep(3.0, 14.0, uzk), 0.25);
	// --- parlak yüzün göğü yansıtması (ıslak taş, dövme demir, cilalı mermer); pürüz 0,65 üstünde hiç yok, kuru taşın formülü değişmez
	float md = kat > 20.5 && kat < 21.5 ? 0.55 * smoothstep(0.82, 0.45, q.b) * (1.0 - kr) : 0.0, duz = 1.0 - smoothstep(0.20, 0.65, pz); vec3 Rw = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz, F0 = mix(vec3(0.04 + 0.05 * sulu + 0.10 * gol), dog(a), md);
	vec3 yan = mix(yer_sekme * 0.5 * COLOR.g * dun_o.y + yangin * COLOR.g, mix(gok_ufuk * (1.0 + 0.25 * gol), gok_ust, clamp(Rw.y * mix(1.4, 1.1, gol), 0.0, 1.0)) * COLOR.r * dun_o.x, smoothstep(-0.25, 0.25, Rw.y)) * (F0 + (1.0 - F0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0 - 2.0 * gol) * (1.0 - pz)) * max(duz, md * 0.8) * q.a;
	vec3 al = dog(a); float sp = mix(0.3, 0.5, su); al_l = al * (1.0 - md); f0_l = mix(vec3(0.16 * sp * sp), al, md); ao_l = mix(1.0, q.a, 0.35); is_l = al * isi * (1.0 - 0.75 * md) + yan;
	ALBEDO = a; METALLIC = md; ROUGHNESS = sqrt(clamp(pz * pz + oy, 0.0, 1.0)); SPECULAR = sp;
	//TEMAS
	if (hata_ayikla > 0) { al_l = vec3(0.0); f0_l = vec3(0.0); is_l = dog(hata_ayikla == 1 ? COLOR.rgb : hata_ayikla == 2 ? vec3(kat / 24.0, ton_o, nem * 0.5 + gevsek) : hata_ayikla == 3 ? boya : Np * 0.5 + 0.5); }
	EMISSION = cik(is_l); ny_l = N;
}
void light() {
	float nl = dot(NORMAL, LIGHT), gm = ATTENUATION * ao_l * smoothstep(0.0, 0.20, dot(ny_l, LIGHT));    // ışık sınırı ağın kendi normaliyle yumuşak söner: gölge haritasının basamağı pahta görünmez
	if (gm > 0.0005) {
		float nlp = max(nl, 0.0), nv = max(dot(NORMAL, VIEW), 1e-3); vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0), a2 = max(ROUGHNESS * ROUGHNESS, 0.004), dd = nh * nh * (a2 * a2 - 1.0) + 1.0;
		vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0) * step(0.01, f0_l.r);
		vec3 lr = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR, g = lr * gm * nlp * (al_l / PI + fr * (a2 * a2 / (PI * dd * dd) * 0.5 / max(mix(2.0 * nlp * nv, nlp + nv, a2), 1e-4) * SPECULAR_AMOUNT));
		//ARKA
		SPECULAR_LIGHT += (LIGHT_IS_DIRECTIONAL ? golgeli > 0.5 : SPECULAR_AMOUNT < 0.01) ? max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)) : g;    // al_l içinde: motor ayrıca ALBEDO ile çarpmasın diye SPECULAR_LIGHT'a yazılır
	}
}

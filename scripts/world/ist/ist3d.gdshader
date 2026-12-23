// Kaynak: IST3D P1 teslimi + tools/ist3d/golgelendirici.py (elle değiştirilmez)
shader_type spatial;
// IST3D tek kit gölgelendiricisi (P1). Adlar, kanallar ve birimler sözleşmedir (SARTNAME §9); yalnız gövde değişir. ist_kumas ve ist_temas bu dosyadan `turet.py` ile çıkar.
render_mode ambient_light_disabled, diffuse_lambert, specular_schlick_ggx, cull_back;
uniform sampler2DArray ist_renk : filter_linear_mipmap_anisotropic, repeat_enable;   // 24 katman, sRGB değer (source_color YAZILMAZ)
uniform sampler2DArray ist_nrk : filter_linear_mipmap_anisotropic, repeat_enable;    // R,G eğim (+U, +V yönü; 0,5 düz) · B pürüz · A kuytu
uniform sampler2DArray ist_isci : filter_linear_mipmap_anisotropic, repeat_enable;    // P6 isci.py: 0 taş · 1 harç · 2 sıva · 3 sıva orta ölçek; RG eğim ±0,6 · B parlaklık · A pay
uniform float isci_guc = 1.0; uniform float ince_kis = 0.10;
uniform sampler2D ist_ince : filter_linear_mipmap_anisotropic, repeat_enable;        // R,G eğim · B parlaklık (0,5 nötr) · A 1 = düz, 1…0,5 = tarak izi, 0,5…0 = oyuk ve çatlak; 0,5 m
uniform sampler2D ist_makro : filter_linear_mipmap, repeat_enable;                   // R ton · G akıntı · B leke; 16 m
uniform sampler2D ist_palet : filter_nearest, repeat_disable;                        // 128×1 sRGB; 0 = beyaz
uniform sampler2D ist_dunya : filter_linear, repeat_disable;                         // R zeminin gök payı · G açılma yüksekliği/32 m · B güneş gören zemin payı · A dik yüzün ÖNÜNDEKİ gök payı (kendi yapısı hariç, 0,5'e bölünmüş)
uniform sampler2D uzak_renk : filter_linear_mipmap_anisotropic, repeat_disable;      // uzak sayfa (katman 31 olan üçgenler UV2 ile okur)
uniform sampler2D uzak_nrk : filter_linear_mipmap_anisotropic, repeat_disable;       // R,G eğim · B pürüz · A kuytu
uniform mat4 ist_dunya_xf = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.5, 0.0, 0.5, 1.0));   // dünya m → (u, yükseklik m, v)
uniform vec3 gok_ust = vec3(0.30, 0.42, 0.62); uniform vec3 gok_ufuk = vec3(0.42, 0.45, 0.48); uniform vec3 yer_sekme = vec3(0.30, 0.26, 0.20); uniform vec3 yangin = vec3(0.0);
uniform float islak : hint_range(0.0, 1.0) = 0.0; uniform float ince_guc = 1.0; uniform int hata_ayikla = 0;
// --- KARAR 1-2: Compatibility gölgeli ışığı ayrı geçişte, sRGB'ye çevirdikten SONRA toplar. light() öyle bir pay verir ki ekranda T(ortam) + T(pay) = T(ortam + güneş) çıkar.
uniform float yon_guc = 1.15;    // gölgede yöne göre kabartı (P6 ara 11'den gövdeye alındı); 0 = yalnız yukarı-aşağı
uniform float poz = 1.0;        // Environment.tonemap_exposure ile AYNI olmalı
uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;        // 1: glow ya da adjustment açık (oyun) → geçişler yalnız sRGB'de toplanır; 0: düz sahne → Filmic + sRGB
uniform float golgeli = 1.0;    // güneş gölge düşürüyor mu; uniform kapatılırsa motor zaten doğru toplar
uniform float lamba_golgeli = 1.0;    // gölgesiz meşale/fener taban geçişte doğrusal toplanır: öyle sahnede 0 verilir
varying vec3 is_l; varying vec3 ny_l; varying vec3 al_l; varying vec3 f0_l; varying float ao_l; varying float dr_l;
varying flat float kat; varying flat vec3 boya; varying flat float ton_o; varying float nem; varying float gevsek; varying vec3 dp; varying vec2 dun_o; varying flat vec3 ort_r; varying flat vec2 ort_q;
const vec2 QO[24] = vec2[24](vec2(0.859, 0.986), vec2(0.878, 0.986), vec2(0.898, 0.987), vec2(0.918, 0.985), vec2(0.619, 0.990), vec2(0.876, 0.955), vec2(0.876, 0.955), vec2(0.946, 0.969), vec2(0.799, 0.991), vec2(0.838, 0.990), vec2(0.916, 0.995), vec2(0.918, 0.993), vec2(0.938, 0.987), vec2(0.958, 0.963), vec2(0.817, 0.967), vec2(0.859, 0.953), vec2(0.935, 0.960), vec2(0.837, 0.969), vec2(0.966, 0.974), vec2(0.798, 0.992), vec2(0.946, 0.973), vec2(0.549, 0.976), vec2(0.946, 0.988), vec2(0.939, 0.886)); varying flat vec3 ic;
const vec3 ORT[24] = vec3[24](vec3(0.6118, 0.5569, 0.4510), vec3(0.5255, 0.5176, 0.4824), vec3(0.6235, 0.5725, 0.4824), vec3(0.5608, 0.4824, 0.3765), vec3(0.6196, 0.6078, 0.5804), vec3(0.4549, 0.2863, 0.2353), vec3(0.5020, 0.3373, 0.2824), vec3(0.5333, 0.4824, 0.3961), vec3(0.5216, 0.4784, 0.4039), vec3(0.4667, 0.4392, 0.3725), vec3(0.8000, 0.8000, 0.8000), vec3(0.8000, 0.8000, 0.8000), vec3(0.8000, 0.8000, 0.8000), vec3(0.4784, 0.4078, 0.3137), vec3(0.8000, 0.8000, 0.8000), vec3(0.4196, 0.3529, 0.2745), vec3(0.1176, 0.1059, 0.0980), vec3(0.8000, 0.8000, 0.8000), vec3(0.4784, 0.4196, 0.3294), vec3(0.3725, 0.3176, 0.2510), vec3(0.4627, 0.4392, 0.2902), vec3(0.2706, 0.2588, 0.2471), vec3(0.8000, 0.8000, 0.8000), vec3(0.4902, 0.4157, 0.2824));    // katman_palet.json ortalamaları (donmuş)
// yakın katmanın (ist_ince) malzemeye göre ölçüsü: 2 m'de u tekrarı, v tekrarı, güç. Taş 4 = 0,5 m; tuğla ve harç iri taneli; sıvada mala yönünde uzar; ahşapta damar boyunca; mermer, demir, bez kısık
const vec3 INCE[24] = vec3[24](vec3(4.0, 4.0, 1.0), vec3(4.0, 4.0, 0.95), vec3(4.0, 4.0, 1.0), vec3(4.0, 4.0, 1.1), vec3(4.0, 4.0, 0.22), vec3(3.0, 4.0, 1.0), vec3(3.0, 4.0, 1.0), vec3(3.0, 3.0, 1.45), vec3(4.0, 4.0, 0.60), vec3(4.0, 4.0, 0.75), vec3(2.0, 4.0, 0.38), vec3(4.0, 2.0, 0.38), vec3(3.0, 3.0, 0.75), vec3(3.0, 3.0, 1.0), vec3(0.5, 4.0, 0.40), vec3(0.5, 4.0, 0.45), vec3(2.0, 4.0, 0.45), vec3(3.0, 4.0, 0.80), vec3(3.0, 3.0, 1.25), vec3(3.0, 3.0, 0.70), vec3(4.0, 4.0, 0.25), vec3(4.0, 4.0, 0.40), vec3(4.0, 4.0, 0.09), vec3(1.0, 6.0, 0.35));
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); vec3 s = 1.055 * pow(e, vec3(0.41666667)); for (int i = 0; i < 3; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878); return s; }
// motorun kendi sRGB çifti (parçalı); cik/dog ise motorun GİRİŞTE kullandığı yaklaşığın tersi ve kendisi
vec3 T(vec3 x) { x = max(x * poz, vec3(0.0)); if (son < 0.5) { x = ((x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333) / 0.578355; } x = clamp(x, vec3(0.0), vec3(1.0)); return mix(1.055 * pow(x, vec3(0.41666667)) - 0.055, x * 12.92, lessThan(x, vec3(0.0031308))); }
vec3 Ti(vec3 y) { y = clamp(y, vec3(0.0), vec3(0.9995)); vec3 f = mix(pow((y + 0.055) / 1.055, vec3(2.4)), y / 12.92, lessThan(y, vec3(0.04045))); if (son < 0.5) { f = f * 0.578355 + 0.0333333; vec3 a = 0.88 * (f - 1.0), b = 0.6 * f - 0.06; f = (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a); } return f / poz; }
void vertex() {
	int k0 = int(CUSTOM0.x + 0.5);                                                  // 24 bit: katman 5 · palet 7 · nem 6 · gevşeklik 6
	kat = (k0 & 4095) == 2242 ? 2.4 : float(k0 & 31); boya = texelFetch(ist_palet, ivec2((k0 >> 5) & 127, 0), 0).rgb; nem = float((k0 >> 12) & 63) / 63.0; gevsek = float((k0 >> 18) & 63) / 63.0;
	ort_r = ORT[min(int(kat + 0.5), 23)]; ort_q = QO[min(int(kat + 0.5), 23)]; ic = INCE[min(int(kat + 0.5), 23)]; ic.z *= kat > 30.5 ? 0.0 : ince_guc;
	//KUMAS
	ton_o = INSTANCE_CUSTOM.x > 0.0 ? INSTANCE_CUSTOM.x : 0.5; dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nd = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 d = (ist_dunya_xf * vec4(dp + vec3(nd.x, 0.0, nd.z) * 0.15, 1.0)).xyz; vec4 h = textureLod(ist_dunya, d.xz, 0.0);
	float yk = clamp(d.y / max(h.g * 32.0, 0.5), 0.0, 1.0); dun_o = vec2(mix(mix(h.r, h.a, 1.0 - abs(nd.y)), 1.0, yk * yk), h.b);   // t² eğrisi ve A kanalı: ölçüm canta/dunya/dunya_sina3.py; 0,15 m öne bakış: dunya_harita.py
}
void fragment() {
	bool uz = kat > 30.5; vec2 uv = uz ? UV2 : UV; vec2 u1 = dFdx(uv), u2 = dFdy(uv);                             // katman 31 = uzak sayfa
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX), N = normalize(NORMAL), n1 = dFdx(NORMAL), n2 = dFdy(NORMAL); float uzk = length(VERTEX), up = smoothstep(19.0, 25.0, uzk); bool ut = uzk > 25.0;
	// --- yakın katman: 1,6 m'de tam, 5 m'de yok (okuma da yapılmaz)
	float ig = ic.z * (1.0 - smoothstep(1.6, 5.0, uzk)); vec4 nc = vec4(0.5, 0.5, 0.5, 1.0); if (ig > 0.004) nc = textureGrad(ist_ince, UV * ic.xy, u1 * ic.xy, u2 * ic.xy);
	vec2 uk = uv; if (kat < 13.5) uk += (nc.rg - 0.5) * 0.0016 * min(ig, 1.0);                                // 2 mm'lik doku 0,5 m'de üç kat büyür: okuma yeri taneyle oynatılır, leke ve oyuk kenarı bulanık değil taneli biter
	vec4 a4 = uz ? textureGrad(uzak_renk, uv, u1, u2) : textureGrad(ist_renk, vec3(uk, kat), u1, u2); vec4 q = vec4(0.5, 0.5, ort_q); if (uz) q = textureGrad(uzak_nrk, uv, u1, u2); else if (!ut) q = mix(textureGrad(ist_nrk, vec3(uk, kat), u1, u2), q, up);
	float lod = 0.5 * log2(max(max(dot(u1, u1), dot(u2, u2)), 1e-12)) + 10.0;
	// --- BC1'in 565 yuvarlaması yakında yeşil-pembe leke yapar: parlaklık asıl mipten; renk tonu bir üst öbekten, katman ortalamasından küçük sapması silinir (pas, kabuk gibi gerçek renk farkı kalır)
	if (!uz) { const vec3 LU = vec3(0.30, 0.59, 0.11); vec3 rt = a4.rgb; if (lod < 3.0 && !ut) rt = textureLod(ist_renk, vec3(uv, kat), max(lod, 0.0) + 2.6 * (1.0 - smoothstep(1.0, 3.0, lod))).rgb; vec3 c0 = ort_r / max(dot(ort_r, LU), 0.004), dc = rt / max(dot(rt, LU), 0.004) - c0; bool sv = kat > 9.5 && kat < 11.5; a4.rgb = (c0 + dc * smoothstep(sv ? 0.035 : 0.014, sv ? 0.080 : 0.045, length(dc) * dot(rt, LU))) * mix(dot(a4.rgb, LU), dot(rt, LU), sv || (kat > 20.5 && kat < 21.5) ? 0.85 * (1.0 - smoothstep(0.0, 2.0, lod)) * (1.0 - smoothstep(0.012, 0.035, abs(dot(a4.rgb - rt, LU)))) : 0.0); if (kat > 9.5 && kat < 12.5) { vec2 eq = q.rg * 2.0 - 1.0; q.rg = 0.5 + 0.5 * eq * mix(smoothstep(0.018, 0.070, length(eq)), 1.0, smoothstep(0.5, 2.5, lod)); } }    // sıvanın hafif eğimi BC3 basamağının altında kalır: yakında yalnız belirgin mala sırtı geçer    // koyu demirde 565 basamağı kare kare görünür: yakında parlaklık da üst mipten
	bool dz = (kat > 7.5 && kat < 9.5) || (kat > 17.5 && kat < 19.5); vec2 dpv = dz ? dp.xz + vec2(dp.y) : vec2(dp.x + dp.z, dp.y + 0.5 * (dp.x - dp.z)); vec2 mkv = dpv / 16.0, mkx = dFdx(mkv), mky = dFdy(mkv); vec3 mk = vec3(0.5); if (!ut) mk = mix(textureGrad(ist_makro, mkv + (nc.rg - 0.5) * 0.0075 * min(ig, 1.0), mkx, mky).rgb, mk, up);    // yer kaplamasında düz izdüşüm: köşegen leke, duman gibi uzuyordu
	ig *= 0.25 + 0.75 * smoothstep(0.50, 0.82, q.b); float cu = clamp(1.0 - 2.0 * nc.a, 0.0, 1.0) * min(ig, 1.0), tr = nc.a > 0.5 ? 2.0 - 2.0 * nc.a : 0.0; if (kat < 4.5) cu = max(cu, 0.24 * tr * min(ig, 1.0) * smoothstep(0.42, 0.62, mk.r)); else nc.rg = mix(nc.rg, vec2(0.5), smoothstep(0.05, 0.30, tr));    // cilalı yerde tane silinir · cu: iğne oyuk ve kılcal çatlak; keski ve kırık izi (tr) yalnız taşta
	vec3 Ng = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float dik = 1.0 - abs(Ng.y);
	// --- sıva (10–12): kılcal ağ ve kalkmış kat her yerde değil, bölge bölge; bölge dünya yerinden gelir, 2 m'lik tekrar geniş yüzde okunmaz. Bölge dışında mala ve badana tonu kalır
	if (kat > 9.5 && kat < 12.5) {
		float ls = dot(a4.rgb, vec3(0.30, 0.59, 0.11)) / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.02); a4.rgb *= mix(1.0, max(ls, 0.5 * ls + 0.5 * 0.90) / max(ls, 0.05), step(ls, 0.90)); float sk = smoothstep(0.61, 0.75, mk.b + 0.40 * (mk.r - 0.5)); a4.rgb = mix(ort_r * clamp(dot(a4.rgb, vec3(0.30, 0.59, 0.11)) / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.02), 0.96, 1.09), a4.rgb, sk);
		q.rg = mix(vec2(0.5), q.rg, 0.34 + 0.66 * sk); q.a = min(q.a + 0.30 * (1.0 - sk), 1.0);
	}
	// --- kenar: köşe normallerinin ekrandaki eğriliği (1/m). + dışbükey pah (aşınmış, açık), − içbükey (toz tutar). Ağdan ek veri istemez; uzakta söner
	float eg = (dot(n1, p1) + dot(n2, p2)) / max(dot(p1, p1) + dot(p2, p2), 1e-12); float yakin = 1.0 - smoothstep(7.0, 22.0, uzk); float lu = dot(a4.rgb, vec3(0.30, 0.59, 0.11));
	float kenar = uz ? 0.0 : smoothstep(6.0, 70.0, eg * (kat > 15.5 && kat < 16.5 ? 1.3 : 0.4 + 1.6 * lu)) * yakin;
	// --- yakın işçilik
	vec4 w = vec4(0.5, 0.5, 0.5, 0.0), wo = w; float wg = 0.0, wt = 0.0; vec2 yu = vec2(1.0); vec3 by = boya; bool ksv = kat > 2.3 && kat < 2.5, tsi = !ksv && kat < 4.5 || (kat > 7.5 && kat < 9.5), hrc = kat > 6.5 && kat < 7.5, svl = ksv || (kat > 9.5 && kat < 12.5), tpr = kat > 17.5 && kat < 18.5;
	if (!uz && uzk < 8.0 && (tsi || hrc || svl || tpr)) { float ws = hrc ? 4.0 : tpr ? 1.7 : tsi ? 3.4 : 2.0; wg = isci_guc * (1.0 - smoothstep(hrc || tpr ? 2.0 : 3.0, 8.0, uzk)); wt = wg * (kat > 7.5 && kat < 9.5 ? mix(0.08, 0.85, smoothstep(0.42, 0.62, mk.b)) : kat > 3.5 && kat < 4.5 ? 0.35 : kat > 2.5 && kat < 3.5 ? 0.70 : tsi ? 0.45 + 0.65 * (0.5 + 0.5 * sin(COLOR.a * 61.0 + 1.3)) : 1.0); w = textureGrad(ist_isci, vec3(UV * ws, hrc || tpr ? 1.0 : svl ? 2.0 : 0.0), u1 * ws, u2 * ws); }
	if (tsi || svl) { nc = mix(nc, vec4(0.5, 0.5, 0.5, 1.0), ince_kis * isci_guc); cu *= 1.0 - ince_kis * isci_guc; }    // yakın yüzün yontusunu isci dokusu, pürüzünü P1'in tanesi taşır (ara 12: kısılmış tane taşı kil gibi gösteriyordu)
	if (kat > 9.5 && kat < 11.5 && !ut && dik > 0.5) {
		wo = mix(vec4(0.5, 0.5, 0.5, 0.0), textureGrad(ist_isci, vec3(mkv * 4.0, 3.0), mkx * 4.0, mky * 4.0), isci_guc * (1.0 - up)); yu = vec2(mkx.x * u1.x + mky.x * u2.x < 0.0 ? -1.0 : 1.0, mkx.y * u1.y + mky.y * u2.y < 0.0 ? -1.0 : 1.0);
		by = mix(boya, boya * 0.55 + vec3(0.33, 0.30, 0.25), clamp((wo.b - 0.52) * 3.2, 0.0, 0.42)); by = mix(by, vec3(0.64, 0.565, 0.455), 0.88 * wo.a);    // güneşin soldurduğu yer; badananın altındaki kaba kireç
	}
	vec3 a = a4.rgb * by * (0.80 + 0.40 * COLOR.a) * (0.90 + 0.20 * ton_o) * (0.92 + 0.16 * mk.r) * (0.95 + 0.10 * mk.b) * (1.0 + (nc.b - 0.5) * 0.90 * ig) * mix(vec3(1.0), vec3(0.50, 0.45, 0.38), 0.85 * cu);    // makro B: 2 m'lik tekrarı geniş yüzde kırar
	a *= (1.0 + (w.b - 0.5) * wt * (hrc ? 1.1 : 0.9)) * (1.0 + (wo.b - 0.5) * 1.0); if (hrc) a = mix(a, a * vec3(1.06, 0.74, 0.60), 0.85 * w.a * wg);
	a *= 1.0 + 0.07 * kenar; if (kat > 15.5 && kat < 16.5) a = mix(a * vec3(0.96, 1.0, 1.08), vec3(0.33, 0.335, 0.34), 0.36 * kenar * smoothstep(0.35, 0.65, mk.b + 0.6 * (nc.b - 0.5)));    // kömürün sırtında kül
	// --- taş ailesi (0–3, 5–7): ton lekesi ve kireç sıvaşması dünya yerinden gelir, taş sınırını aşar (18B: her taş ayrı ayrı temiz durmaz). Ek okuma yok, makro yeniden kullanılır; ortalama değişmez
	if (kat < 7.5 && abs(kat - 4.0) > 0.5) {
		float tl = 0.55 * (mk.r - 0.5) + 0.34 * (mk.b - 0.5), kb_ = smoothstep(0.54, 0.76, mk.b + 0.30 * (COLOR.a - 0.5) + 0.12 * (mk.g - 0.5) + 0.55 * (lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05) - 1.0) + 0.7 * (nc.b - 0.5) * ig);
		if (kat > 4.5 && kat < 6.5) a *= vec3(0.99, 0.95, 0.87);    // güneşte pembeye kaçan tuğla kızıl-kahvede kalır
		a *= (1.0 + 0.45 * tl) * vec3(1.0 + 0.10 * abs(tl), 1.0, 1.0 - 0.32 * abs(tl)); a = mix(a, vec3(0.655, 0.595, 0.480) * (0.45 + 0.55 * lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05)) * (0.85 + 0.30 * mk.r), (kat > 4.5 ? 0.14 : 0.40) * kb_);
	}
	// --- gözenek (0–13): kuytu kanalı orada kenara uzaklık taşır (0,525 = kenar); yakında keskin, uzakta mip ile yumuşak. Büyütülen 2 mm'lik doku bulanık leke kalıyordu
	if (kat < 13.5) { float gw = mix(0.075, 0.42, smoothstep(-2.0, 1.2, lod)), qa = q.a + (nc.b - 0.5) * (kat > 9.5 && kat < 12.5 ? 0.45 : 1.3) * ig * smoothstep(0.66, 0.60, q.a), gz = smoothstep(0.525 + gw, 0.525 - gw, qa) * (kat < 3.5 ? mix(0.12, 1.0, smoothstep(-0.25, 0.45, sin(COLOR.a * 47.0))) : 1.0); a *= mix(vec3(1.0), kat > 9.5 && kat < 12.5 ? mix(vec3(0.50, 0.45, 0.38), vec3(0.74, 0.70, 0.64), smoothstep(1.0, 3.0, uzk)) : kat > 6.5 && kat < 7.5 ? vec3(0.72, 0.67, 0.60) : vec3(0.60, 0.54, 0.47), gz); q.a = max(q.a, 0.58); }    // oyuğun içi kara değil, taşın kendi koyusu; kenarı taneyle düzensiz. Taş başına ton kümeyi kimi taşta söndürür: aynı küme taştan taşa yinelenmesin
	q.a *= 1.0 - 0.30 * cu;
	// --- bez dokuması (22): doku 2 mm'lik, ipi taşıyamaz. Eşit ızgara küçük tuğla gibi okunuyordu: her ip kendi tonunda, boyu içinde kalınlaşıp silinir; örgü ancak yer yer sezilir
	vec2 ip = uv * 400.0 + (nc.rg - 0.5) * 0.45, ipn = vec2(0.0); float bez = kat > 21.5 && kat < 22.5 ? 1.0 - smoothstep(0.16, 0.46, 400.0 * max(length(u1), length(u2))) : 0.0;
	if (bez > 0.0) {
		vec2 no_ = floor(ip), h1 = fract(sin(no_ * vec2(12.9898, 78.233)) * 43758.5453), h2 = fract(h1 * 57.31), boy = (0.5 + 0.5 * sin(ip.yx * (0.018 + 0.030 * h2) + h1 * 40.0)); boy *= boy;    // boy: ipin uzunluğu boyunca kalınlaşma
		vec2 cs = 0.5 - 0.5 * cos(ip * 2.0 * PI); float ust = mod(no_.x + no_.y, 2.0), sez = 0.25 + 0.75 * smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(uv.x * 9.0 + 3.0 * mk.b) * sin(uv.y * 7.0 + 2.0));
		a *= 1.0 + bez * (0.11 * (h1.y - 0.5) * boy.y + 0.07 * (h1.x - 0.5) * boy.x) - 0.055 * bez * sez * (1.0 - mix(cs.y, cs.x, ust)); ipn = -sin(ip * 2.0 * PI) * mix(vec2(0.03, 0.08), vec2(0.08, 0.03), ust) * bez * sez;
	}
	// --- kir: önce çukura ve su yoluna oturur; nem: koyu ıslaklık, çokluğunda yosun
	// akıntı ve yosun alanı: dünya yerinden okunur, taş sınırında kesilmez. Altıncı okuma yalnız kirli ya da nemli yerde ve 25 m'den yakında (KARAR 6)
	float akm = 1.0 - smoothstep(18.0, 25.0, uzk); vec3 mz = vec3(0.5);
	if (max(COLOR.b, nem) > 0.02 && akm > 0.0) mz = textureGrad(ist_makro, dpv * vec2(0.24, 0.15), dFdx(dpv) * vec2(0.24, 0.15), dFdy(dpv) * vec2(0.24, 0.15)).rgb;
	//IS{
	// akıntı: ist_makro G'si 4–15 cm'lik, 1–4 m'lik damlaların eşit dağılmış sırasıdır. Kir > (1 − G) olan sütun koyulur → kaynaktan aşağı kir azaldıkça sütunlar ayrı ayrı biter; kaplanan pay kirin kendisi olduğundan ORTALAMA KİR DEĞİŞMEZ
	float cukur = 1.0 - q.a, kb = COLOR.b, ak = (kat > 9.5 && kat < 15.5 ? 0.20 : 0.72) * akm * smoothstep(0.45, 0.80, dik) * smoothstep(0.06, 0.50, kb) * (kat > 9.5 && kat < 12.5 ? 1.0 : mix(0.22, 1.0, smoothstep(0.44, 0.62, mk.b + 0.35 * (mk.r - 0.5))));
	kb = mix(kb, 0.50 * smoothstep(-0.34, 0.34, kb + mz.g - 1.0 + 0.14 * (mz.b - 0.5) + 0.35 * (nc.b - 0.5) * min(ig, 1.0)) + 0.50 * smoothstep(-0.34, 0.34, kb + mk.g - 1.0), ak);    // ince damla + 15–50 cm'lik geniş iz
	// geçişin ORTASI dokuyla yırtılır (0 ve 1 yerinde kalır): sıvanın kendi pürtüğü ve lekesi
	float syv = kat > 9.5 && kat < 12.5 ? 0.62 : 0.18; float yrt = 0.30 * (mk.g - 0.5) * dik + (kat > 9.5 && kat < 12.5 ? 1.15 : 0.32) * (mz.b - 0.5) + 1.3 * (lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05) - 1.0) * float(!uz) + 0.7 * (cukur - 0.12) + 0.9 * (nc.b - 0.5) * min(ig, 1.0);
	float kr = clamp(kb * (1.0 + 0.9 * cukur) + 4.0 * kb * (1.0 - kb) * clamp(yrt, -0.50, 0.42) * syv - 0.14 * kenar * kb, 0.0, 1.0); kr = mix(kr, smoothstep(0.08, 0.92, kr), 0.45 * syv);
	//}IS
	vec3 isk = kat > 9.5 && kat < 12.5 ? vec3(0.47, 0.40, 0.31) : vec3(0.36, 0.31, 0.25); a = mix(a, a * isk, kr);
	// kömür tabanı (P6'dan alındı): gerçek kömür ışığın ≈ %4'ünü yansıtır; taban dokunun kendi pürtüğüyle oynar, isin koyuluk sırası bozulmaz. Derz ve toprakta (7, 18, 19) YOK: orası koyu kalır
	if (!((kat > 6.5 && kat < 7.5) || (kat > 17.5 && kat < 19.5))) { float kt_ = 0.150 + 0.060 * clamp(lu / max(dot(ort_r, vec3(0.30, 0.59, 0.11)), 0.05), 0.0, 1.6); a += vec3(1.06, 1.0, 0.92) * kt_ * clamp(1.0 - dot(a, vec3(0.30, 0.59, 0.11)) / kt_, 0.0, 1.0); }
	// nem: dipte üstü tırtıklı koyu bant, kuruduğu yerde ince açık tuz çizgisi, çokluğunda öbek öbek yosun. Toprak ve çamurda (18, 19) nem = ıslak parıltı
	float yer = float(kat > 17.5 && kat < 19.5), nk = 4.0 * nem * (1.0 - nem), ny = clamp(nem * (1.0 + 0.6 * cukur) + nk * (mix(0.50, 0.26, yer) * (mz.b - 0.5) + 0.26 * (mz.g - 0.5) * dik + mix(0.65, 0.30, yer) * (mk.b - 0.5)), 0.0, 1.0), bant = mix(smoothstep(0.06, 0.80, ny), 0.90 * smoothstep(0.10, 0.74, ny + 0.25 * (nc.b - 0.5) * min(ig, 1.0)), yer);
	a *= mix(vec3(1.0), mix(vec3(0.51, 0.47, 0.37), vec3(0.60, 0.57, 0.53), yer), bant) * (1.0 + 0.10 * (1.0 - yer) * dik * smoothstep(0.04, 0.10, ny) * (1.0 - smoothstep(0.10, 0.22, ny)));
	float yn = ny + 0.60 * (mz.b - 0.5) + 0.55 * (COLOR.a - 0.5) + 0.30 * (mz.g - 0.5) * dik + 0.35 * cukur + 1.2 * (nc.b - 0.5) * ig, yosun = (1.0 - yer) * smoothstep(0.18, 0.52, yn) * smoothstep(0.03, 0.16, nem);
	a = mix(a, a * mix(vec3(0.84, 0.85, 0.68), vec3(0.85, 0.88, 0.72), smoothstep(0.35, 0.85, ny)) + vec3(0.008, 0.010, 0.002) + vec3(0.102, 0.106, 0.070) * smoothstep(0.30, 0.08, dot(a, vec3(0.30, 0.59, 0.11))) * smoothstep(0.50, 0.92, COLOR.r + COLOR.g), 0.90 * yosun);    // haki: taşın dokusu altından okunur; koyu taşta yosunun kendi rengi görünür (gece dip kara bant olmuyor), derz koyu kalır; üst sınırda sarı-yeşil, dipte koyu
	// --- ıslaklık: gözenekli yüz koyulur ve doyar; su yatay yüzde ve çukurda toplanır
	float su = max(islak * clamp(0.55 + 0.45 * max(Ng.y, 0.0) + 0.6 * cukur, 0.0, 1.0), yer * smoothstep(0.25, 0.95, ny)); float gol = islak * smoothstep(0.75, 0.98, Ng.y) * smoothstep(0.50, 0.75, mk.b + 0.8 * cukur); gol = max(gol, yer * smoothstep(0.88, 1.0, nem));
	a *= mix(vec3(1.0), vec3(0.60, 0.61, 0.63) + 0.10 * a, su); float der = yer * smoothstep(0.84, 1.0, nem); a = mix(a, a * vec3(0.62, 0.58, 0.50), smoothstep(0.79, 0.88, nem) * yer); a = mix(a, vec3(0.060, 0.047, 0.032), 0.86 * der);    // duran su: kıyıda ıslak koyu şerit, sığda dipteki çamur görünür, derinde bulanık koyu
	// --- kabartma. Uzakta eğim zaten mip ile söner; kalanı pürüze aktarılır (parıltı titremesin)
	float pf = kat < 13.5 ? clamp(mix(0.50, 0.90, smoothstep(0.42, 0.66, mk.b + 0.5 * (mk.r - 0.5) + 0.25 * (0.5 - lu))) + 0.35 * kenar, 0.0, 1.0) : kat > 17.5 && kat < 19.5 ? 0.52 : 0.80;    // yüz sakin: tane öbek öbek belirginleşir, geniş alan düz kalır; kenarda ve kırıkta pütür durur
	vec2 n = ((q.rg * 2.0 - 1.0) * (1.0 - 0.65 * su * yer) * (1.0 - 0.20 * gol * yer) * (uz ? 1.0 : mix(0.60, 1.0, smoothstep(-2.6, -0.8, lod))) + (nc.rg * 2.0 - 1.0) * 0.88 * ig * pf + (w.rg * 2.0 - 1.0) * 1.18 * wt + (wo.rg * 2.0 - 1.0) * 0.60 * yu) * (1.0 - 0.985 * gol) + ipn + vec2(0.006 * sin(uv.x * 61.0 + 2.0 * sin(uv.y * 23.0)), 0.010 * sin(uv.y * 53.0 + 2.0 * sin(uv.x * 19.0)) + 0.030 * sin(uv.y * 236.0 + uv.x * 38.0 + 1.2 * sin(uv.x * 47.0))) * gol * yer;    // ıslak çamurda sayfa eğimi kısılır: BC3 basamağı parıltıda kare kare görünür, biçimi ağ taşır
	vec3 b1 = cross(p2, N), b2 = cross(N, p1), Tu = b1 * u1.x + b2 * u2.x, Bv = b1 * u1.y + b2 * u2.y; float s = inversesqrt(max(max(dot(Tu, Tu), dot(Bv, Bv)), 1e-20)) * (dot(cross(p1, p2), N) < 0.0 ? -1.0 : 1.0);   // UV'den türev TBN: teğet akışı yok
	// işaret ZORUNLU: Compatibility çizicisi y eksenini çevirerek çizer; işaretsiz hâlinde bütün kabartma ÇUKUR görünüyordu (ölçüldü 22.12.2026, sina.gd KUBBE)
	NORMAL = normalize(N - (Tu * n.x + Bv * n.y) * s);                                                        // n = yüksekliğin +U ve +V yönündeki eğimi
	vec3 Np = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float g = COLOR.r * dun_o.x * clamp((1.15 + Np.y) / (1.15 + Ng.y), 0.4, 1.7), y = COLOR.g * dun_o.y * clamp((1.15 - Np.y) / (1.15 - Ng.y), 0.4, 1.7);
	// --- seken ışık: komşu yapının kapattığı gök yönünden o yapının yüzü görünür (güneşli sokakta parlak), gölgedeki zemin de göğü sektirir. Dip kapalı yerde (geçit) söner
	float ack = 0.25 + 0.75 * smoothstep(0.0, 0.45, dun_o.x), skm = (COLOR.r * (1.0 - dun_o.x) * (0.40 + 0.45 * dun_o.y) + COLOR.g * (1.0 - dun_o.y) * 0.35) * ack;
	// ikinci sekme (P6'dan alındı): gök payı %5–15 olan dar aralıkta açık renkli yüzler arasında ışık yeniden seker; yalnız göğü az gören yüzde, derin çatlakta yarıya iner
	vec3 sk2 = 0.12 * (gok_ufuk * vec3(0.60, 0.55, 0.46) + yer_sekme) * (1.0 - smoothstep(0.0, 0.5, COLOR.r * dun_o.x)) * mix(0.5, 1.0, smoothstep(0.0, 0.6, COLOR.r + COLOR.g));
	vec3 isi = (mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * Np.y, 0.0, 1.0)) * g + (yer_sekme + yangin) * y + yer_sekme * skm + sk2 + yangin * 0.55 * clamp(1.0 - COLOR.r - COLOR.g, 0.0, 1.0) + (kat > 15.5 && kat < 16.5 ? 0.9 * (gok_ufuk * g + yer_sekme * y) : vec3(0.0))) * mix(1.0, q.a, 0.85);    // kapalı yüz komşusunu görür: ateş onu da aydınlatır. Kömür gümüşî parlar: gölgede düz kara kalmaz
	isi *= clamp(1.0 + yon_guc * dot(Np - Ng, vec3(0.64, 0.30, 0.64)), 0.45, 1.65);    // gölgede kabartı: ışık sokağın açık yanından gelir, yontunun o yana bakan yüzü açılır; ağın kendi normaline göre fark olduğundan duvarın ortalaması değişmez
	float sulu = yer * smoothstep(0.60, 0.86, nem), pz = mix(clamp(q.b + 0.10 * kr + (0.12 * cu - 0.5 * (nc.b - 0.5)) * ig, 0.3, 1.0), mix(0.42 + 0.27 * yer - 0.05 * sulu, 0.08, gol), su), oy = min(2.0 * (dot(n1, n1) + dot(n2, n2)) + 0.08 * smoothstep(3.0, 14.0, uzk), 0.25);
	// --- parlak yüzün göğü yansıtması (ıslak taş, dövme demir, cilalı mermer); pürüz 0,65 üstünde hiç yok, kuru taşın formülü değişmez
	float md = kat > 20.5 && kat < 21.5 ? 0.55 * smoothstep(0.82, 0.45, q.b) * (1.0 - kr) : 0.0, duz = 1.0 - smoothstep(0.20, 0.65, pz); vec3 Rw = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz, F0 = mix(vec3(0.04 + 0.02 * sulu * (1.0 - gol) + 0.075 * gol), dog(a), md);
	// duran su çevresini yansıtır: gök payından yerel ufuk çıkar (payı g olan yerin ufku kabaca sin = √(1−g)); ufkun altında komşu yüz, üstünde gök görünür
	float gp = clamp(COLOR.r * dun_o.x, 0.0, 1.0), uf = sqrt(1.0 - 0.96 * gp), gk = mix(smoothstep(-0.25, 0.25, Rw.y), smoothstep(uf - 0.06, uf + 0.26, Rw.y + 0.16 * (mk.b - 0.5)), gol * yer);
	vec3 yan = mix(mix(yer_sekme * 0.5 * COLOR.g * dun_o.y, yer_sekme * 0.55 * gp, gol * yer) + yangin * COLOR.g, mix(gok_ufuk * (1.0 + 0.25 * gol), gok_ust, clamp(Rw.y * mix(1.4, 1.1, gol), 0.0, 1.0)) * mix(gp, 1.0, 0.6 * gol * yer), gk) * (F0 + (1.0 - F0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0 - 1.5 * gol) * (1.0 - pz)) * max(duz, md * 0.8) * q.a;
	if (gol * yer > 0.01) { vec3 Rb = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(mix(N, NORMAL, mix(0.55, 0.28, smoothstep(1.2, 3.0, uzk))))), 0.0)).xyz; vec2 bu = Rb.xz / (abs(Rb.y) + 0.45) * 2.6 + dp.xz * 0.5; float bt = sin(bu.x * 1.9 + 1.7 * sin(bu.y * 1.3 + 0.6)) * sin(bu.y * 2.3 + 1.4 * sin(bu.x * 1.1)) + 0.45 * sin(bu.x * 4.7 + 2.0 * sin(bu.y * 3.1)) * sin(bu.y * 5.3 + 1.0);
		yan = mix(yan, dot(yan, vec3(0.30, 0.59, 0.11)) * vec3(1.02, 1.0, 0.95), 0.25 * gol) * mix(1.0, 0.52 + 1.60 * smoothstep(0.0, 0.62, bt), gol); }    // su göğü yansıtır: bulutlu ve kırık; kıyıya yakın yerde karşı kıyının koyusu
	vec3 al = dog(a); float sp = mix(0.3, 0.5, su); al_l = al * (1.0 - md); f0_l = mix(vec3(0.16 * sp * sp), al, md); ao_l = mix(1.0, q.a, 0.35); is_l = al * isi * (1.0 - 0.75 * md) + yan;
	dr_l = 1.0 - smoothstep(0.30, 0.94, COLOR.r + COLOR.g);    // derz, oyuk: iki payın toplamı açık yüzde 1'dir, kapandıkça düşer
	ALBEDO = a; METALLIC = md; ROUGHNESS = sqrt(clamp(pz * pz + oy, 0.0, 1.0)); SPECULAR = sp;
	//TEMAS
	if (hata_ayikla > 0) { al_l = vec3(0.0); f0_l = vec3(0.0); is_l = dog(hata_ayikla == 1 ? COLOR.rgb : hata_ayikla == 2 ? vec3(kat / 24.0, ton_o, nem * 0.5 + gevsek) : hata_ayikla == 3 ? boya : hata_ayikla == 4 ? vec3(step(25.0, uzk)) : Np * 0.5 + 0.5); }
	EMISSION = cik(is_l); ny_l = N;
}
void light() {
	// yakın meşale derzin içini taşın yüzü kadar aydınlatıp derinliği siliyordu: kapalı yere doğrudan ışığın bir payı girmez
	float nl = dot(NORMAL, LIGHT), gm = ATTENUATION * ao_l * (1.0 - (LIGHT_IS_DIRECTIONAL ? 0.22 : 0.34) * dr_l) * smoothstep(0.0, 0.30, dot(ny_l, LIGHT));    // ışık sınırı ağın kendi normaliyle yumuşak söner: gölge haritasının basamağı pahta görünmez
	if (gm > 0.0005) {
		float nlp = max(nl, 0.0), nv = max(dot(NORMAL, VIEW), 1e-3); vec3 h = normalize(VIEW + LIGHT); float nh = max(dot(NORMAL, h), 0.0), a2 = max(ROUGHNESS * ROUGHNESS, 0.004), dd = nh * nh * (a2 * a2 - 1.0) + 1.0;
		vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0) * step(0.01, f0_l.r);
		vec3 lr = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR * (1.0 - 0.65 * dr_l * dr_l), g = lr * gm * nlp * (al_l / PI + fr * (a2 * a2 / (PI * dd * dd) * 0.5 / max(mix(2.0 * nlp * nv, nlp + nv, a2), 1e-4) * SPECULAR_AMOUNT));
		//ARKA
		SPECULAR_LIGHT += (LIGHT_IS_DIRECTIONAL ? golgeli > 0.5 : SPECULAR_AMOUNT < 0.01) ? max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)) : g;    // al_l içinde: motor ayrıca ALBEDO ile çarpmasın diye SPECULAR_LIGHT'a yazılır
	}
}

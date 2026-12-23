// G36 ORTAK IŞIK: Compatibility çizicisinde ışığı DOĞRUSAL toplayan ortak işlevler (is_l / T / Ti adları bütün ekiplerde aynı).
// Kök: gölge düşüren ışık ayrı geçişte, sRGB'ye çevrildikten SONRA eklenir → tamponda T(ortam) + T(güneş); doğrusu
// T(ortam + güneş). Oyunda (glow + ayar açık) T yalnız sRGB × poz'dur (docs/_ajan/gorev/G36_ek1.md, olc_son.gd). light() ek geçişte ekrana T(ortam + güneş) − T(ortam) çıkacak değeri yazar.
// GEÇİŞ AYRIMI (ölçüldü, docs/_kanit_isik36/olc_gecis.gd): fragment() RADIANCE'a küçük pozitif bir değer yazar; motor onu
// yalnız TABAN geçişinde SPECULAR_LIGHT'a koyar. light() içinde SPECULAR_LIGHT.x > 0 → taban (gölgesiz ışıklar, doğrusal
// toplanır, düzeltme YOK); 0 → ek geçiş (gölgeli ışık, düzeltme VAR).
// Küresel değerleri scripts/level/isik.gd tek yerden yazar (Environment ve güneş değişince).
#define IS_PI 3.14159265

global uniform vec4 is_t0;    // x: poz (Environment tonemap_exposure), y: son (1: glow/ayar açık, motor ton eğrisini en sonda uygular, ek
                              // geçiş yalnız sRGB'de toplanır — OYUN; 0: düz ortam, ek geçiş Filmic + sRGB'den sonra), z: Filmic k
global uniform vec4 is_ust;   // gök yarım küresinin ışığı (doğrusal); w: kişinin dolgu çarpanı
global uniform vec4 is_gun;   // güneş/ay çarpanı (renk ve güç dengesi); w: lamba renginin beyaza çekilmesi
global uniform vec4 is_alt;   // yerin sektirdiği ışık (doğrusal); w: lambaların gücü
global uniform vec4 is_sis;   // sis rengi (doğrusal); w: yoğunluk

vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }    // motorun sRGB → doğrusalı (birebir)

// Doğrusal → sRGB, karekökle (kesiri 0,002'nin altında): pow yazılım çizicisinde ve eski ekran kartında ışık başına en pahalı işti
vec3 cik(vec3 x) {
	vec3 a = sqrt(max(x, vec3(0.0))), b = sqrt(a);
	return max(0.662002687 * a + 0.684122060 * b - 0.323583601 * sqrt(b) - 0.0225411470 * x, vec3(0.0));
}

// Yüzeyin renksiz yansıması: en mat taş, kumaş, toprak bile ışığın %3-4'ünü kendi rengine boyamadan geri verir. Dokular bunu
// taşımıyor (siyah 0, mavi kanal 0,05): doğru toplamada taş tuğlaya, gölge kapkaraya dönüyordu. Taban renge eklenir; ortam,
// güneş ve lamba aynı payı alır.
vec3 is_yuzey(vec3 srgb, float metal, float pay) {
	vec3 a = dog(srgb);
	a = mix(a * (1.0 - pay) + pay, a, metal);
	return cik(a);
}

// Taş, toprak, ahşap (turuncu ile sarı arası renk): renkleri sRGB'de toplanıp solan ışığa göre doygun seçilmişti; doğru toplamada
// taş döşeme tahta gibi kahverengi duruyordu. Doygunluğu renksiz payla orantılı düşer; kırmızı kumaş, yeşil yaprak dokunulmaz.
vec3 is_toprak(vec3 c) {
	float d = max(c.r - c.b, 1e-3), o = (c.g - c.b) / d;
	float k = smoothstep(0.02, 0.1, c.r - c.b) * smoothstep(0.3, 0.45, o) * (1.0 - smoothstep(0.8, 1.0, o));
	return mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), min(is_t0.w * 10.0, 0.5) * k);
}

// Lamba rengi: turuncu mum turuncu duvarı iki kez boyuyor, bütün oda tek kehribar tona boğuluyordu; ışığın gücü aynı kalır. Doygun
// kırmızı ikaz lambası kırmızı kalır (beyaza çekilince duvarı pembeye boyuyordu) ama gücü azalır: 6'lık parlama eski, yanan toplamaya
// göre seçilmişti; eli ve kolu kıpkırmızı bir levhaya çeviriyordu.
vec3 is_lamba(vec3 e) {
	float s = step(e.g, e.r * 0.12);                 // doğrusal: 0,12 ≈ sRGB 0,38
	return mix(e, vec3(dot(e, vec3(0.2126, 0.7152, 0.0722))), mix(is_gun.w, 0.15, s)) * mix(is_alt.w, 0.22, s);
}

// Lambanın dibi: 1/uzaklık sönümü 30 cm'deki tavanı, duvarı bembeyaz yakıyordu; güçlü ışık yumuşakça doyar, hale renkli kalır
vec3 is_doy(vec3 e) { return e / (1.0 + max(dot(e, vec3(0.2126, 0.7152, 0.0722)) - 0.3, 0.0) / 0.7); }

// Işık havuzu: lambanın yakını aydınlık, uzağı loş. Sönümü 1/uzaklık olan lamba odanın her yerini aynı aydınlatıyor, ışığın nereden
// geldiği okunmuyordu. Payı DENGE "havuz" (is_t0.y'nin 1'in üstü): içeride çok, gecede az, gündüz yok.
float is_havuz(float zay) { return mix(1.0, min(sqrt(zay) * 2.4, 1.7), max(is_t0.y - 1.0, 0.0)); }

// İçeride ortam yukarıdan aşağı söner: lamba tavandadır, duvarın, tezgâhın, askının dibi loş kalır. Düz ortamda pano, tezgâh önü ve
// kumaş "kendinden ışıklı" düz levha gibi duruyordu. Yalnız dik yüzeyler; dy: noktanın göz hizasına göre yüksekliği (m)
float is_yuk(float ny, float dy) {
	return mix(1.0, mix(0.62, 1.2, clamp((dy + 1.6) / 2.6, 0.0, 1.0)), (1.0 - abs(ny)) * min(max(is_t0.y - 1.0, 0.0) * 2.0, 1.0));
}

// Açık boyanmış ten (el sırtı, alın) ışıkta kireç gibi beyazlıyordu: en açık ucu gerçek ten yansımasına (%55-60) ve sıcağa çekilir
vec3 is_tenac(vec3 c) { return c * mix(vec3(1.0), vec3(0.93, 0.86, 0.8), smoothstep(0.55, 0.88, dot(c, vec3(0.2126, 0.7152, 0.0722)))); }

// Tenin gölge dolgusu: koyu boyanmış yüz (miğfer altı) çok, açık ten az alır (gölgedeki el kireç gibi parlamasın). İki uç birbirine
// yakın ve geçiş geniş: uzak olunca boyanmış gölge açık tenden parlak çıkıyor, yüz turuncu ve gri lekeleniyordu
vec3 is_tendolgu(vec3 c) { return mix(vec3(2.75, 2.42, 2.26), vec3(1.4, 1.2, 1.06), smoothstep(0.2, 0.72, dot(c, vec3(0.2126, 0.7152, 0.0722)))); }

// Yaprak ve ot payı (yeşil baskın, sarıya çalan sRGB renk; mavimsi yeşil sancak kumaştır): ışığı içinden geçirir, gölge yüzü çamur gibi kararmaz
float is_yaprak(vec3 c) { return smoothstep(0.1, 0.32, 1.0 - max(c.r, c.b) / max(c.g, 0.02)) * smoothstep(-0.04, 0.02, c.r - c.b); }

vec3 T(vec3 x) {
	x *= is_t0.x;
	if (is_t0.y < 0.5) x = ((x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333) * is_t0.z;
	return cik(x);
}

vec3 Ti(vec3 y) {
	vec3 x = dog(max(y, vec3(0.0)));
	if (is_t0.y < 0.5) {
		vec3 f = min(x, vec3(0.99)) / is_t0.z + 0.0333333;
		vec3 a = 0.88 * (1.0 - f), b = 0.06 - 0.6 * f;
		x = (sqrt(max(b * b - 4.0 * a * (0.002 - 0.06 * f), vec3(0.0))) - b) / (2.0 * a);
	}
	return x / is_t0.x;
}

// Ek geçişte yazılacak ışık: l tabanın doğrusal rengi (ortam + ışıma), g bu ışığın doğrusal katkısı, sis payı s
vec3 is_ekle(vec3 l, vec3 g, float s) {
	vec3 t = l * (1.0 - s) + is_sis.rgb * s;
	return Ti(T(t + g * (1.0 - s)) - T(t)) / max(1.0 - s, 0.02);
}

// Yarım küre ortamın gök payı: üstten gök/tavan, alttan yerin sektirdiği renk (ny: normalin dünya y'si). Gölgedeki duvar: dibi yerden seken sıcak ışığı, üstü göğü görür. İkisinin yarı yarıya karışımı her yükseklikte aynı ölü griydi.
// dy: göz hizasına göre yükseklik (m); içeride bu geçişi is_yuk yapar
float is_dik(float ny, float dy) { return 0.5 + 0.5 * ny + (1.0 - abs(ny)) * 0.24 * clamp(dy / 3.0, -1.0, 1.0) * step(is_t0.y, 1.001); }

// Gök yansıması (metal, ıslak yüzey): iki renk ve ufukta pürüzle genişleyen geçiş
vec3 is_yansi(float ry, float puruz) {
	float w = 0.08 + 0.9 * puruz;
	return mix(is_alt.rgb, is_ust.rgb * 1.25, smoothstep(-w, w, ry));
}

float is_sispay(float uz) { return 1.0 - exp(-uz * is_sis.w); }

// Parıltı (GGX, motorunkiyle aynı biçim); döndürdüğü 1/π dahil değil: LIGHT_COLOR / π ile çarpılır
float is_ggx(vec3 n, vec3 v, vec3 l, float r) {
	vec3 h = normalize(v + l);
	float a = max(r * r, 0.02), nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-3), nh = clamp(dot(n, h), 0.0, 1.0);
	float k = a / (1.0 - nh * nh + nh * nh * a * a);
	return k * k * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-3) * nl;
}

// Ten payı (sRGB doku rengi): sıcak, orta doygun, orta-açık
// kemik: köşe başa, ele bağlı (kisi_ao.gd); orada gölgeli boyanmış koyu ten de tendir (miğfer, kavuk altındaki yüz)
float is_tenmi(vec3 c, bool kemik) {
	float mx = max(c.r, 1e-3), rg = (c.r - c.g) / mx, gb = (c.g - c.b) / mx;
	// Başta kızıl boyanmış yanak, şakak ve dudak da tendir: dışarıda kalınca yüzün ortasında koyu kızıl leke oluyordu
	return smoothstep(kemik ? 0.05 : 0.08, kemik ? 0.12 : 0.16, rg) * (1.0 - smoothstep(kemik ? 0.54 : 0.44, kemik ? 0.68 : 0.54, rg)) * smoothstep(kemik ? -0.02 : 0.03, kemik ? 0.04 : 0.08, gb) * (1.0 - smoothstep(0.32, 0.42, gb)) * smoothstep(kemik ? 0.2 : 0.32, kemik ? 0.4 : 0.5, c.r);
}

extends RefCounted
## Hikmet'in garajı: Blender'da kodla modellenmiş, ışığı pişmiş (docs/_ajan/blender/garaj/atolye.py). Eski ilkel görünüş gizlenir;
## çarpışma, etkileşim ve hareketli düğümler Garage'ındır.
## Işık üç katmanda pişti: taban (tezgâh lambası ve ufak lambalar, üç yönlü), floresan (titrer), makine (güçlendikçe parlar).
static var ACIK := OS.get_environment("CEVRE3D") != "0" and ResourceLoader.exists("res://assets/models/g/mekan_b1/garaj/zemin.glb")      # CEVRE3D=0: eski odalar
const MM := preload("res://scripts/level/mekan_model.gd")
const YOL := "garaj"
const KATMAN := 1 << 15                              # garajın duran ağları: gerçek zamanlı kişi lambaları bunlara değmez (ışıkları pişmiş)
const HALKA := 1 << 14                               # dönen halkalar: kişi lambaları bunlara da değmez
const TUP := Vector3(0, 2.96, 0.3)                   # floresanın gölge düşüren noktası
const CEKIRDEK := Vector3(0, 1.3, -1.6)
const GOLGE_MENZIL := 15.0
const GOLGE_PAY := 0.42                              # kişinin ve halkaların gölgesi floresanın yalnız bu payını keser (uzun tüpün gölgesi yumuşaktır)
const KISI_MAKINE := 6.5                             # makinenin kişiye vurduğu turkuaz (omuz, saç, yanak)
const YATIK := 0.70                                  # iç halkanın görünüşteki yatıklığı (radyan)
const POZ := 1.52                                    # Blender önizlemesindeki +0,6 durak
## "AgX – Medium High Contrast" görünümünün kendi eğrisi (Blender'da gri basamakla ölçüldü; renkli basamakta fark < 0,02)
const HUZME := 0.028                                  # 0,15 idi: huzmeler kepengin yüzüne boyanmış dikey bant gibi okunuyordu
const YARIK := 1.90                                  # kapalı kepengin deliklerinden yere düşen sokak ışığı
const SOKAK_L := Vector3(-1.1, 5.2, 5.6)             # o ışığın geldiği sokak lambası
const EGRI := [0.0, 0.0, 0.02, 0.012, 0.05, 0.032, 0.10, 0.072, 0.15, 0.118, 0.20, 0.168, 0.25, 0.220, 0.30, 0.275, 0.35, 0.334, 0.40, 0.392, 0.45, 0.449, 0.50, 0.512, 0.60, 0.630, 0.70, 0.738, 0.80, 0.844, 0.90, 0.945, 1.0, 1.0]
const DOYGUN := 1.06
const MK := 0.76                                     # makinenin turkuazı (pişmiş katman): odanın ana ışığı
const FL := 0.30                                     # floresanın pişmiş payı: arızalı tüp odayı eşit aydınlatıp ışık havuzlarını siliyordu
const TABAN := 1.06                                  # sıcak havuzlar (tezgâh, raf, kapı)
const DERIN := 0.70                                  # az ışıklı yer bu payla koyulur (derin_ust altında): tavan ve raflar gölgeye düşer
const SERIN := Vector3(0.9, 1.7, 1.9)                # koyu köşenin serin dolgusu: siyaha kapanmasın
static var _sh: Shader
static var _msh: Shader


## MM.KOD_IC + pişmiş floresan/makine katmanları. Gölge lambası (lamba) enerji taşımaz: yalnız hareketlilerin gölgesini bildirir,
## ışığın kendisi pişmiş dokudan gelir (duran eşyanın yumuşak gölgesi orada).
static func _kod() -> Shader:
	if _sh != null:
		return _sh
	var k := MM.KOD_IC.replace("//RENK", MM.KOD_RENK + "\n//RENK_SONU").replace("//TOPLA", MM.KOD_TOPLA)
	k = _yerine(k, "varying float kes;", """varying float kes;
varying vec3 dg_l;
uniform sampler2D is3 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 fl_renk = vec3(1.0);
uniform vec3 mk_renk = vec3(1.0);
uniform float fl = 1.0;
uniform float mk = 1.0;
uniform float pay = 0.5;
uniform vec3 mk_yer = vec3(0.0);
uniform vec3 hl0 = vec3(0.0, 0.0, 1.0);      // dönen halkaların eksenleri (dünya)
uniform vec3 hl1 = vec3(0.0, 0.0, 1.0);
uniform vec3 hl2 = vec3(0.0, 0.0, 1.0);
uniform float hl_g = 0.0;
float halka_golge(vec3 p) {                  // çekirdekten bakınca halka bir büyük çemberdir: eksene dik doğrultular gölgede
	vec3 d = p - mk_yer;
	float u = length(d);
	d /= max(u, 1e-3);
	float a = smoothstep(0.015, 0.105, abs(dot(d, hl0)));
	a *= mix(0.25, 1.0, smoothstep(0.012, 0.135, abs(dot(d, hl1))));
	a *= mix(0.45, 1.0, smoothstep(0.010, 0.170, abs(dot(d, hl2))));
	return 1.0 - hl_g * (1.0 - a) * smoothstep(1.12, 1.5, u);
}
uniform vec3 lm[4];                          // tabandaki dört lamba: tezgâh, raf, kapı, gece lambası (yer, güç)
uniform float lp[4];
uniform float parilti = 1.0;
uniform float yarik = 0.0;                   // kapalı kepengin delikli lamalarından yere düşen sokak ışığı (yalnız zemin)
uniform vec3 sk = vec3(0.0);                 // sokak lambası (dünya)
uniform vec3 kp = vec3(0.0);                 // kepenk düzlemi: orta x, ilk delik sırasının altı, z
uniform float delik = 0.0;                   // kepenk: sokağa bakan delik sıralarının parlaklığı delikten deliğe değişir (yalnız kapalıyken)
float hy(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float delik_pay(float x, float r) {          // kimi delik pasla, bantla tıkalı; kimi yarı açık
	float h = hy(vec2(floor(x), r * 7.0 + 3.7));
	return h < 0.17 ? 0.10 : 0.55 + 0.45 * h;
}
float yarik_iz(vec3 p) {                     // noktadan lambaya giden doğru kepengi bir delikte mi kesiyor
	vec3 d = sk - p;
	float t = (kp.z - p.z) / d.z;
	vec2 q = p.xy + d.xy * t - kp.xy;
	float s = q.y / 0.08625;
	float r = floor(s);
	if (t <= 0.0 || r < 0.0 || r > 2.0 || abs(q.x) > 2.06) { return 0.0; }
	float b = 0.004 + 0.060 * t;
	float sx = (q.x + kp.x) / 0.2 + (mod(r, 2.0) < 0.5 ? 0.0 : 0.5);
	vec2 u = vec2(abs(fract(sx) - 0.5) * 0.2, (s - r - 0.5) * 0.08625);
	float uz = (1.0 - smoothstep(0.7, 2.3, kp.z - p.z)) * smoothstep(-1.35, -0.55, p.x - kp.x);      // odanın içine doğru soluklaşır; tezgâh tarafındaki uç söner (kopuk benekler kir okunuyordu)
	return (1.0 - smoothstep(-b, b, length(vec2(max(u.x - 0.041, 0.0), u.y)) - 0.014)) * min(1.0, 0.017 / b) * uz * delik_pay(sx, r);
}
float gg(vec3 n, vec3 v, vec3 l, float k) {
	vec3 h = normalize(v + l);
	float a = k * k;
	float nl = max(dot(n, l), 0.0);
	float nv = max(dot(n, v), 1e-3);
	float nh = max(dot(n, h), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	return a * a / (d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 0.02) * smoothstep(0.0, 0.08, nl);
}
vec3 fr_(vec3 f0, vec3 v, vec3 l) { return f0 + (1.0 - f0) * pow(1.0 - clamp(dot(v, normalize(v + l)), 0.0, 1.0), 5.0); }      // üst sınır şart: göz, yüzey ve lamba aynı doğrudayken eksi sayının üssü tek beyaz piksel bırakıyordu
uniform float derin = 0.0;                   // ışık havuzları ayrışsın: az ışıklı yer bu payla koyulur, havuzun içi değişmez
uniform float derin_ust = 0.78;
uniform vec3 serin_d = vec3(0.0);            // koyu köşeye tavandan seken serin dolgu (pişmiş dolaylı ışığın dağılımıyla)
uniform float mk_diz = 0.0;                  // çekirdeğin dibindeki duvar patlamasın: turkuazın tepesi yumuşak doyar
uniform float kenar = 0.0;                   // eşyanın makineye dönük kenarında ince turkuaz çizgi: koyu yığın duvardan ayrılsın
uniform vec2 yn_tavan = vec2(1e3, 1e3);      // yansımanın tavanı (x: içeri, y: kepenge doğru): tabela sacda gökkuşağı lekesi, çekirdek yağlı yerde kopuk turkuaz leke bırakıyordu
uniform float on_kis = 0.0;                  // zemin: ışık tebeşir çiziminden öne ve yana doğru azalır (eşit ışıklı boş üçte bir)
uniform float mk_on = 0.0;                   // zemin: çekirdeğin ışığı raf tarafında kepenge dek uzanır (kapıya bakan kare bütünüyle kahverengiydi)
uniform float ince_tavan = 1e3;              // pikselden ince pahın en çok parlaklığı: koyu parçanın lambaya bakan kenarı kesik ak dikiş bırakıyordu
uniform float yay = 0.0;                     // tavan: halkaların parlak iç yüzünden yansıyan ışık yayları
float halka_yay(vec3 p) {
	vec3 d = normalize(p - mk_yer);
	vec3 a = vec3(dot(d, hl0), dot(d, hl1), dot(d, hl2));
	vec3 k = exp(-pow((abs(a) - vec3(0.150, 0.185, 0.215)) / vec3(0.060, 0.070, 0.085), vec3(2.0)));
	float t = 0.72 + 0.28 * sin(atan(d.x, d.z) * 5.0 + TIME * 0.9);
	return dot(k, vec3(1.0, 0.75, 0.55)) * t;
}
uniform float sac = 0.0;                     // makine grubu: baklavalı sacın kabartması ve ışık oluğunun kesiti çözümleyici (doku 4 pikselde bulanıyordu)
vec4 baklava(vec3 p) {                       // malz.py izgara() ile aynı desen: 36 mm arayla mercekler, sırayla iki yöne. xyz dünya normali, w yükseklik
	vec2 i = vec2(p.x, 1.6 - p.z) / 0.036;
	vec2 l = fract(i) - 0.5;
	float s = mod(floor(i.x) + floor(i.y), 2.0) * 2.0 - 1.0;
	float u = (l.x + s * l.y) * 0.7071;
	float v = (l.x - s * l.y) * 0.7071;
	float q = clamp((u * u / 0.1849 + v * v / 0.0225 - 0.10) / 0.90, 0.0, 1.0);
	float dk = -6.0 * q * (1.0 - q) / 0.90 * 0.0020 / 0.036 * 1.4142;
	float a = u / 0.1849;
	float b = v / 0.0225;
	return vec4(normalize(vec3(-dk * (a + b), 1.0, dk * s * (a - b))), 1.0 - q * q * (3.0 - 2.0 * q));
}
uniform vec2 bos = vec2(0.0);                // zemin: makine (x), panel (y) yerinde değilse 1. Altları pişmiş ışıkta kapkaraydı: makine götürülünce yerde siyah bir sekizgen kalıyordu
vec2 bos_pay(vec2 p) {                       // p: makinenin ortasına göre. Makineyle sütunlarının ve panelin yeri, arkalarına düşen gölgeyle
	vec2 q = vec2(max(abs(p.x) - mix(1.75, 1.30, smoothstep(-0.3, 0.3, p.y)), 0.0), max(p.y - 0.95, 0.0));
	vec2 a = vec2(1.45, 0.75);
	vec2 b = vec2(1.20, -1.85);
	float u = clamp(dot(p - a, b) / dot(b, b), 0.0, 1.0);
	return bos * (1.0 - vec2(smoothstep(0.12, 0.50, length(q)), smoothstep(0.50, 0.85, length(p - a - b * u))));
}
// Orada hiçbir şey dururken zemine düşecek ışık: çevredeki açık zeminden oturtuldu (arac: gecici/b3/zemin_dolgu2.py; sapma %1–6)
vec3 bos_taban(vec2 p) {
	return max(vec3(0.3592, 0.1816, 0.0741) + vec3(-0.0214, -0.0061, 0.0023) * p.x + vec3(0.0478, 0.0170, 0.0031) * p.y + vec3(-0.0102, -0.0035, -0.0008) * p.x * p.x
		+ vec3(-0.0132, -0.0029, 0.0014) * p.x * p.y + vec3(0.0022, -0.0025, -0.0028) * p.y * p.y, vec3(0.0));
}
vec3 bos_kat(vec2 p) {                       // floresan, dolaylı, makinenin parlayıp sönerkenki ışığı
	return vec3(0.520 * pow(1.0 + 0.0781 * p.x * p.x + 0.0844 * (p.y - 1.903) * (p.y - 1.903), -2.414), 0.0091 + 0.0014 * p.y, 1.45 * (1.0 - smoothstep(1.0, 1.9, length(p))));
}
float egim(vec3 n, vec3 g, vec3 d) { return clamp((max(dot(n, d), 0.0) + 0.3) / (max(dot(g, d), 0.0) + 0.3), 0.45, 1.6); }""")
	# Taban ışığı: is0 = ortalama renk (EXR), oran = üç RNM yönünün payı (JPG, 0…3): üç EXR'nin yarı boyu
	k = _yerine(k, "vec3 L = (texture(is0, UV).rgb * w.x + texture(is1, UV).rgb * w.y + texture(is2, UV).rgb * w.z) / max(w.x + w.y + w.z, 1e-4) * isik_guc;",
		"vec3 L = texture(is0, UV).rgb * (dot(texture(oran, UV).rgb, w) * 3.0 / max(w.x + w.y + w.z, 1e-4) * isik_guc);")
	k = _yerine(k, "uniform sampler2D is1 : hint_default_black, filter_linear_mipmap, repeat_disable;\nuniform sampler2D is2 : hint_default_black, filter_linear_mipmap, repeat_disable;",
		"uniform sampler2D oran : hint_default_white, filter_linear_mipmap, repeat_disable;")
	k = _yerine(k, "	L = doy(L);", """	vec3 kt = texture(is3, UV).rgb;
	if (bos.x + bos.y > 0.0) {
		vec2 bp = dn.xz - mk_yer.xz;
		vec2 bk2 = bos_pay(bp);
		float bd = max(bk2.x, bk2.y);
		L = mix(L, max(L, bos_taban(bp) * isik_guc), bd);
		kt = mix(kt, max(kt, bos_kat(bp)), bd);
	}
	vec3 tb = doy(L);
	kt.b /= 1.0 + mk_diz * kt.b;
	vec3 nd = normalize((INV_VIEW_MATRIX * vec4(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z, 0.0)).xyz);
	vec3 gd = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	dg_l = fl_renk * (fl * kt.r * egim(nd, gd, normalize(lamba - dn)) * isik_guc);
	L += dg_l * (1.0 - pay) + (fl_renk * (fl * kt.g * 1.7) + mk_renk * (mk * kt.b * egim(nd, gd, normalize(mk_yer - dn)) * (1.0 + mk_on * smoothstep(1.2, 2.4, dn.z - mk_yer.z) * (1.0 - smoothstep(3.3, 4.4, dn.z - mk_yer.z)) * smoothstep(-0.6, 1.4, dn.x - mk_yer.x)) * (hl_g > 0.0 ? halka_golge(dn) : 1.0) * (1.0 + (yay > 0.0 ? yay * halka_yay(dn) : 0.0)))) * isik_guc;
	L *= mix(1.0 - derin, 1.0, smoothstep(0.01, derin_ust, dot(L + dg_l * pay, vec3(0.3, 0.5, 0.2))));
	L += serin_d * (min(kt.g, 0.02) * mix(0.45, 1.0, o.r));
	L = doy(L);
	if (on_kis > 0.0) {
		float ku = 1.0 - on_kis * smoothstep(0.85, 2.3, length((dn.xz - mk_yer.xz - vec2(-0.1, 3.5)) * vec2(0.85, 1.0))) * smoothstep(1.7, 2.5, dn.z - mk_yer.z);
		L *= ku;
		dg_l *= ku;
	}
	if (yarik > 0.0) { L += vec3(1.0, 0.40, 0.095) * (yarik * yarik_iz(dn) * max(dot(nd, normalize(sk - dn)), 0.0)); }
	dg_l *= pay;""")
	k = _yerine(k, "pow(1.0 - max(dot(VIEW, h), 0.0), 5.0)", "pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0)")
	k = _yerine(k, "	vec3 g = LIGHT_COLOR", """	bool ana = dot(normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), normalize(lamba - dn)) > 0.9999;
	float q = length(dn - lamba) / %.1f;
	q *= q; q *= q; q = max(1.0 - q, 0.0); q *= q;
	vec3 g = ana ? dg_l * (al_l + fr * dv * 0.6) * clamp(ATTENUATION / max(q, 1e-3), 0.0, 1.0) : LIGHT_COLOR""" % GOLGE_MENZIL)
	k = _yerine(k, "	bool ana = dot(lamba, lamba) > 0.0 && dot(normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), normalize(lamba - dn)) > 0.9999;\n	SPECULAR_LIGHT", "	SPECULAR_LIGHT")
	# Kepenk yarı açıkken (Bölüm 1): sokağın ışığı eşikten girer, eşiğin içi ıslaktır ve karşı yakayı yansıtır
	k = _yerine(k, "//RENK_SONU", KOD_DISARI)
	k = _yerine(k, "	vec3 nm = texture(kabart, UV).rgb;", """	float islak = 0.0;
	if (delik > 0.0) {      // deliğin içi boya değil boşluk: açık rengi kapı lambasıyla aydınlanıp hepsi aynı krem lekeye dönüyordu
		float gz = 1.0 - 0.94 * smoothstep(0.05, 0.5, texture(yayin, UV).r);
		a0 *= gz;
		a *= gz;
	}
	if (disari > 0.0 && yer) {
		islak = islaklik(dn - oda);
		a0 *= mix(1.0, 0.70, islak);
		a *= mix(1.0, 0.55, islak);
	}
	vec3 nm = texture(kabart, UV).rgb;""")
	k = _yerine(k, "	dg_l *= pay;", """	dg_l *= pay;
	if (disari > 0.0) L += sokak_isik(dn - oda, nd) * mix(0.45, 1.0, o.r);""")
	k = _yerine(k, "	vec3 r = reflect(-v, nw);", """	nw = normalize(mix(nw, bk.xyz, bw * 0.9));
	nw = normalize(mix(nw, vec3(0.0, 1.0, 0.0), islak * 0.93));
	vec3 r = reflect(-v, nw);""")
	k = _yerine(k, "	vec3 nx = dFdx(nw);", """	kaba = mix(kaba, mix(0.40, 0.09, smoothstep(-0.25, 0.15, r.z)), islak);      // ıslak yer yalnız sokağı keskin yansıtır; odaya bakınca (sokaktan) düşük çözünürlüklü oda görüntüsü basamaklı leke veriyordu
	vec3 nx = dFdx(nw);""")
	k = _yerine(k, "	ALBEDO = a0;", """	if (disari > 0.0 && yer) s = sokak_yansi(dn - oda, r, kaba, s);
	ALBEDO = a0;""")
	# Pikselden ince pah: normal bir pikselde yarım tur dönüyor; parıltı orada kesik beyaz çizgi, dar oluk kesik siyah çizgi bırakıyordu.
	# Böyle yerde dokular bir iki kademe küçükten okunur, yan bakışta paydası sıfıra giden parıltı kısılır.
	k = _yerine(k, "varying float kes;", "varying float kes;\nvarying float ince;\nuniform float ayri = 0.0;      // ışıyan parçalar ayrı yüzeyde (COLOR 0): ampulün ışığı atlasta komşu parçanın kenarına taşıyordu")
	k = _yerine(k, "	vec3 o = texture(orm, UV).rgb;\n	vec3 a0 = texture(renk, UV).rgb;", """	vec2 sm = texture(kabart, UV, 1.0).xy * 2.0 - 1.0;
	vec3 sn = normalize(TANGENT * sm.x + BINORMAL * sm.y + NORMAL);
	vec3 sx = dFdx(sn);
	vec3 sy = dFdy(sn);
	ince = smoothstep(0.08, 0.7, dot(sx, sx) + dot(sy, sy));
	vec3 o = texture(orm, UV, ince * 3.0).rgb;
	vec3 a0 = texture(renk, UV, ince * 3.0).rgb;""")
	k = _yerine(k, "	vec3 a = dog(a0);", """	vec4 bk = vec4(0.0, 1.0, 0.0, 0.0);
	float bw = 0.0;
	vec3 mp = dn - mk_yer;
	if (sac > 0.0) {
		bk = baklava(mp);
		vec2 bi = mp.xz / 0.036;
		bw = (1.0 - smoothstep(0.832, 0.838, length(mp.xz))) * smoothstep(0.232, 0.238, length(mp.xz)) * step(abs(mp.y + 1.182), 0.0025) * (1.0 - smoothstep(0.25, 0.80, max(length(dFdx(bi)), length(dFdy(bi)))));
		a0 *= mix(1.0, mix(0.80, 1.42, bk.w), bw);
	}
	vec3 a = dog(a0);""")
	k = _yerine(k, "	vec3 w = max(vec3(dot(t, vec3(0.8", """	if (bw > 0.0) {
		vec3 bn = (VIEW_MATRIX * vec4(bk.xyz, 0.0)).xyz;
		t = normalize(mix(t, vec3(dot(bn, TANGENT), dot(bn, BINORMAL), dot(bn, NORMAL)), bw));
	}
	vec3 w = max(vec3(dot(t, vec3(0.8""")
	k = _yerine(k, "texture(is0, UV).rgb", "texture(is0, UV, ince * 3.0).rgb")
	k = _yerine(k, "texture(is3, UV).rgb", "texture(is3, UV, ince * 3.0).rgb")
	k = _yerine(k, "(max(vec3(1.0 - kaba), F0) - F0)", "(max(vec3(1.0 - kaba), F0) - F0) * (1.0 - 0.85 * ince)")
	k = _yerine(k, "	float nv = max(dot(NORMAL, VIEW), 1e-3);\n	vec3 h = normalize(VIEW + LIGHT);", "	float nv = max(dot(NORMAL, VIEW), 0.06);\n	vec3 h = normalize(VIEW + LIGHT);")
	k = _yerine(k, "	float al = max(ROUGHNESS * ROUGHNESS, 0.003);", "	float al = max(ROUGHNESS * ROUGHNESS, 0.032);")
	k = _yerine(k, "/ max(mix(2.0 * nl * nv, nl + nv, al), 1e-4);", "/ max(mix(2.0 * nl * nv, nl + nv, al), 0.02) * smoothstep(0.0, 0.10, nl) * (1.0 - 0.9 * ince);")
	# Lambaların parıltısı: pişmiş ışıma lambalara payına göre bölünür (gölge ve sönüm pişmişten gelir), yön gözle birlikte değişir
	k = _yerine(k, "	ALBEDO = a0;", """	vec3 pr = vec3(0.0);
	if (parilti > 0.0) {
		vec3 l = normalize(mk_yer - dn);
		pr += mk_renk * (mk * kt.b * (hl_g > 0.0 ? halka_golge(dn) : 1.0)) * gg(nw, v, l, max(kaba, 0.24)) * fr_(mix(F0, vec3(dot(F0, vec3(0.3333))), 0.65), v, l);      // pirincin sarısı turkuazla çarpılınca asit yeşili parlıyordu
		l = lamba - dn;
		l.x += clamp(-l.x + r.x * abs(l.y / max(abs(r.y), 0.2)), -0.75, 0.75);      // tüp: gözün gördüğü en yakın noktası
		l = normalize(l);
		pr += fl_renk * (fl * kt.r * (1.0 - pay)) * gg(nw, v, l, max(kaba, 0.18)) * fr_(F0, v, l);
		float e[4];
		float te = 1.2;
		for (int i = 0; i < 4; i++) {
			vec3 y = lm[i] - dn;
			float q = dot(y, y) + 0.05;
			e[i] = lp[i] * max(dot(gd, y) / sqrt(q), 0.0) / q;
			te += e[i];
		}
		for (int i = 0; i < 4; i++) {
			l = normalize(lm[i] - dn);
			pr += tb * (e[i] / te) * gg(nw, v, l, max(kaba, 0.16)) * fr_(F0, v, l);
		}
		pr = min(pr * (parilti * mix(0.6, 1.0, o.r) * (1.0 - 0.85 * ince)), vec3(4.0));
		if (kenar > 0.0) {
			vec3 lc = mk_yer - dn;
			float kn = pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 3.0) * (1.0 - smoothstep(0.55, 0.95, abs(gd.y)));      // yatay yüz alçak bakışta bütünüyle film kaplıyordu
			pr += mk_renk * (kenar * mk * kn * smoothstep(-0.25, 0.7, dot(nw, normalize(lc))) * mix(0.3, 1.0, o.r) * (1.0 - 0.85 * ince) / (1.0 + dot(lc, lc) * 0.06));
		}
	}
	vec3 oluk = vec3(1.0);
	if (sac > 0.0 && COLOR.r < 0.5) {      // ışık oluğu ve cam tüp: ortası ak, kenarı turkuaz (düz beyaz şerit kâğıt gibi duruyordu)
		float mr = length(mp.xz);
		float ke = mp.y < -1.0 ? (mr < 0.4 ? smoothstep(0.06, 0.215, mr) : abs(mr - 0.9015) / 0.0435) : 1.0 - abs(dot(gd, v));
		oluk = mix(vec3(1.05, 1.30, 1.22), vec3(0.05, 0.50, 0.40), smoothstep(0.10, 1.0, ke));
	}
	ALBEDO = a0;""")
	k = _yerine(k, "smoothstep(0.22, 0.5, kaba))));", "smoothstep(0.22, 0.5, kaba))));\n	s *= 1.0 / max(1.0, max(max(s.r, s.g), s.b) / mix(yn_tavan.x, yn_tavan.y, smoothstep(-0.2, 0.25, r.z)));")      # sokağın yansıması bundan sonra eklenir, sınıra girmez
	k = _yerine(k, "yansi_guc * (1.0 - 0.5 * kaba) + ", "yansi_guc * (1.0 - 0.5 * kaba) + pr + ")
	k = _yerine(k, "texture(yayin, UV).rgb * yayin_guc;", "texture(yayin, UV).rgb * oluk * (yayin_guc * (1.0 - ayri * COLOR.r) * (delik > 0.0 ? delik * (0.45 + 0.55 * (1.0 - smoothstep(0.2, 3.0, abs(dn.x - kp.x + 1.1)))) * delik_pay((dn.x - kp.x) / 0.2 + (mod(floor((dn.y - kp.y) / 0.08625), 2.0) < 0.5 ? 0.0 : 0.5), floor((dn.y - kp.y) / 0.08625)) : 1.0));")
	k = _yerine(k, "(L + dolgu * o.r)", "(L + dolgu * mix(0.5, 1.0, o.r))")      # dar aralıkta (koli–ayna, raf altı) dolgu bütünüyle sönmesin
	# Ekranda 1'i aşan yüzeyin kenarı MSAA'da yumuşamıyor (dörtte biri örtülü piksel de beyaza kesiliyor): parlaklık 1,1'den sonra 2,7'ye yumuşak doyar (AgX bunu beyaza varmadan gösterir)
	k = _yerine(k, "	EMISSION = cik(is_l);", """	float ek = max(max(is_l.r, is_l.g), is_l.b) * poz;
	if (ek > 1.1) is_l *= (1.1 + 1.6 * (1.0 - exp(-(ek - 1.1) / 1.6))) / ek;
	float lu = dot(is_l, vec3(0.2126, 0.7152, 0.0722));
	is_l *= mix(1.0, min(1.0, ince_tavan / max(lu, 1e-4)), ince);
	lu = min(lu, dot(is_l, vec3(0.2126, 0.7152, 0.0722)));
	is_l = mix(vec3(lu), is_l, mix(0.66, 1.0, smoothstep(0.003, 0.055, lu)));      // karanlıkta göz rengi az seçer: raf altları kızıl kesiliyordu
	EMISSION = cik(is_l);""")
	_sh = Shader.new()
	_sh.code = k
	return _sh


## Sokaktan giren ışık (yalnız kepenk açıkken; oda = garajın orijini). Açıklık: x ±2,18, y 0…1,60, z 3
const KOD_DISARI := """uniform float disari = 0.0;
uniform bool yer = false;
uniform vec3 oda = vec3(0.0);
uniform sampler2D karsi : hint_default_black, filter_linear_mipmap, repeat_enable;      // karşı yakanın düz görüntüsü (z 17,5)
uniform vec3 sokak_lamba = vec3(-5.35, 5.0, 5.72);
uniform float karsi_iki = 0.0;       // > 0: iki yakalı webp (üst yarı karşı yaka, küp kök kodlu, çarpanı bu)
float hd(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float gd2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hd(i), hd(i + vec2(1.0, 0.0)), f.x), mix(hd(i + vec2(0.0, 1.0)), hd(i + vec2(1.0, 1.0)), f.x), f.y);
}
float islaklik(vec3 p) {              // yağmurun savurduğu su: eşikte bütün, içeri doğru dil dil, sonra damla damla
	float n = gd2(p.xz * vec2(1.3, 0.9) + 3.7) * 0.65 + gd2(p.xz * vec2(4.1, 3.3)) * 0.25 + gd2(p.xz * 13.0) * 0.10;
	float ic = 2.96 - p.z;
	float w = smoothstep(-0.07, 0.11, 0.18 + (n - 0.5) * 0.62 - ic);      // eşik boyunca dar su, içeri doğru incelerek kurur
	vec2 h = floor(p.xz * 9.0);
	vec2 m = fract(p.xz * 9.0) - 0.5 - (vec2(hd(h + 1.7), hd(h + 5.1)) - 0.5) * 0.6;
	float d = 1.0 - smoothstep(0.10, 0.16, length(m) / (0.5 + hd(h + 9.3)));
	w = max(w, d * step(hd(h), 0.46 - ic * 0.62) * 0.8);
	return w * (1.0 - smoothstep(2.12, 2.32, abs(p.x))) * step(p.y, 0.05);
}
float kose(vec3 a, vec3 b, vec3 n) { vec3 c = cross(a, b); return acos(clamp(dot(a, b), -1.0, 1.0)) * dot(c, n) / max(length(c), 1e-4); }
float koli(vec3 p, vec3 y, vec3 m, vec3 b, float a) {      // lambanın önündeki koli: ışını kutunun içinden geçen nokta gölgede
	mat2 d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	p -= m;
	p.xz = d * p.xz;
	y.xz = d * y.xz;
	vec3 u = (-b - p) / y;
	vec3 w = (b - p) / y;
	vec3 e = min(u, w);
	vec3 c = max(u, w);
	return 1.0 - smoothstep(0.0, 0.10, min(min(c.x, c.y), c.z) - max(max(max(e.x, e.y), e.z), 0.04));
}
vec3 sokak_isik(vec3 p, vec3 n) {
	if (p.z > (abs(p.x) < 2.14 ? 2.945 : 2.99)) {                                                     // ray ile açıklık arasındaki dış şerit, sövenin içi: doğrudan sokağa bakar
		if (abs(p.x) > 2.45 || p.y > 1.8) return vec3(0.0);
		return disari * vec3(1.0, 0.46, 0.20) * (0.24 * (1.0 + n.z) + 0.20 * max(dot(n, normalize(sokak_lamba - p)), 0.0));
	}
	vec3 a = vec3(-2.18, 0.0, 3.0) - p;
	vec3 b = vec3(2.18, 0.0, 3.0) - p;
	vec3 c = vec3(2.18, 1.60, 3.0) - p;
	vec3 d = vec3(-2.18, 1.60, 3.0) - p;
	// Açıklık yüzün büsbütün arkasındaysa izdüşümü ufku dolanıp tam ışık veriyordu
	float on = smoothstep(0.0, 0.30, max(max(dot(normalize(a), n), dot(normalize(b), n)), max(dot(normalize(c), n), dot(normalize(d), n))));
	a = normalize(a - n * min(dot(a, n), 0.0) + n * 1e-3);
	b = normalize(b - n * min(dot(b, n), 0.0) + n * 1e-3);
	c = normalize(c - n * min(dot(c, n), 0.0) + n * 1e-3);
	d = normalize(d - n * min(dot(d, n), 0.0) + n * 1e-3);
	float e = abs(kose(a, b, n) + kose(b, c, n) + kose(c, d, n) + kose(d, a, n)) * 0.15915494 * on;
	vec3 l = sokak_lamba - p;                                            // sokak lambası: eşikte, kepenk çıtasının gölgesiyle kesilen şerit
	float t = (3.0 - p.z) / l.z;
	vec2 h = p.xy + l.xy * t;
	float yu = 0.05 + (3.0 - p.z) * 0.40;      // eşikteki sokak ışığının kenarı yumuşak: keskin turuncu dil boya gibi duruyordu
	float g = (1.0 - smoothstep(1.60 - yu, 1.60 + yu, h.y)) * (1.0 - smoothstep(2.18 - yu, 2.18 + yu, abs(h.x)));
	if (g > 0.01 && p.x > 2.2) {                                          // kepenk köşesindeki üç koli (atolye.py)
		vec3 y = normalize(l);
		g *= koli(p, y, vec3(2.90, 0.2225, 2.30), vec3(0.29, 0.2225, 0.24), 3.351) * koli(p, y, vec3(2.95, 0.6225, 2.28), vec3(0.24, 0.1725, 0.215), 3.002);
	}
	float yan = smoothstep(-2.0, 1.6, p.x * sign(sokak_lamba.x));      // sokak lambasının yanı sıcak, öteki uç kaldırım gibi serin ve loş
	return disari * (mix(vec3(0.62, 0.42, 0.29), vec3(1.0, 0.46, 0.20), yan) * e * 1.05 + vec3(1.0, 0.42, 0.13) * g * max(dot(n, normalize(l)), 0.0) * 0.75);
}
vec3 sokak_yansi(vec3 p, vec3 r, float kaba, vec3 s) {
	if (r.z < 0.02) return s;
	float t = (3.0 - p.z) / r.z;
	vec2 h = p.xy + r.xy * t;
	float yu = 0.01 + kaba * kaba * t * 0.9;
	float m = (1.0 - smoothstep(1.60 - yu, 1.60 + yu, h.y)) * (1.0 - smoothstep(2.18 - yu, 2.18 + yu, abs(h.x)));
	vec3 q = p + r * ((17.5 - p.z) / r.z);
	vec3 c;
	if (karsi_iki > 0.0) {
		vec4 e = textureLod(karsi, vec2((q.x + 32.0) / 64.0, clamp(1.0 - q.y / 18.0, 0.02, 0.98) * 0.5), log2(1.0 + kaba * kaba * 700.0));
		c = mix(vec3(0.034, 0.033, 0.043), e.rgb * e.rgb * e.rgb * karsi_iki, e.a);
	} else {
		c = textureLod(karsi, vec2((q.x + 24.0) / 48.0, clamp(1.0 - q.y / 18.0, 0.002, 0.998)), log2(1.0 + kaba * kaba * 900.0)).rgb;
	}
	return mix(s, min(c * disari, vec3(3.0)), m);
}"""


## Karşı yakanın düz görüntüsü ve kapıya en yakın sokak lambası sokağın kendi dosyalarından: önce 2. sürüm (yn_cephe.webp, sokak2.json), yoksa ilk sürüm
static func _sokak(mal: Array[ShaderMaterial], o: Vector3) -> void:
	var yn := MM.KOK + "sokak/yn_cephe.webp"
	var iki := ResourceLoader.exists(yn)
	var res := yn if iki else MM.KOK + "sokak/yansi_karsi.exr"
	var yer := MM.KOK + ("sokak/sokak2.json" if iki else "sokak/yerlesim.json")
	if not ResourceLoader.exists(res):
		push_warning("garaj_model: sokağın yansıma görüntüsü yok, eşikten ışık girmiyor")
		return
	var lm := Vector3(-5.35, 5.0, 5.72)
	var j = JSON.parse_string(FileAccess.get_file_as_string(yer)) if FileAccess.file_exists(yer) else null
	if j is Dictionary and j.has("lamba"):
		var en := INF
		for p in j.lamba:
			var v := Vector3(p[0], p[1], p[2])
			if v.z > 3.0 and v.distance_to(Vector3(0, 0, 3)) < en:
				en = v.distance_to(Vector3(0, 0, 3))
				lm = v
	for m in mal:
		m.set_shader_parameter("disari", 1.0)
		m.set_shader_parameter("oda", o)
		m.set_shader_parameter("karsi", load(res))
		m.set_shader_parameter("sokak_lamba", lm)
		m.set_shader_parameter("karsi_iki", float(j.get("yn", 10.0)) if iki and j is Dictionary else 0.0)


static func _yerine(k: String, a: String, b: String) -> String:
	if k.find(a) < 0:
		push_error("garaj_model: MM.KOD_IC değişmiş, bulunamadı: " + a.left(60))
	return k.replace(a, b)


static func _malz(ad: String, sec: Dictionary) -> ShaderMaterial:
	var m := MM.ic_malzeme(YOL, ad, sec)
	m.shader = _kod()
	m.set_shader_parameter("is3", MM.doku(YOL, ad, "is3"))
	var oy := MM.KOK + YOL + "/" + ad + "_oran.jpg"
	if ResourceLoader.exists(oy):
		m.set_shader_parameter("oran", load(oy))
	if ad in ["afis", "levha"] and TranslationServer.get_locale().begins_with("en"):
		var en := MM.doku(YOL, ad + "_en", "renk")
		if en != null:
			m.set_shader_parameter("renk", en)
	return m


static func _ekle(ust: Node3D, ad: String, m: Material, katman := KATMAN) -> MeshInstance3D:
	var ag := MM.ag(YOL, ad)
	if ag == null or not is_instance_valid(ust):
		return null
	var mi := MeshInstance3D.new()
	mi.name = "M_" + ad
	if ad.begins_with("halka"):      # kutusu boşluğu da sayar: bakış denetimi üçgenlerine baksın
		mi.set_meta("birlesik", true)
	mi.mesh = ag
	mi.material_override = m
	if ag.get_surface_count() > 1 and m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("ayri", 1.0)
	mi.layers = katman
	mi.set_meta("model", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	if ad == "panel":
		panel_dili(mi)
	return mi


## Panelin plakalarındaki yazılar dokuya pişmiş (Türkçe): İngilizcede hazır "panel_en_renk.jpg" varsa o, yoksa DokuYazi basar.
## [yazı, dokudaki yeri (0–1)]
const PANEL_YAZI := [
	["HEDEF YIL", Rect2(0.236, 0.3565, 0.176, 0.028)],
	["ZAMANATÖR 3000 · MOD. 7", Rect2(0.004, 0.4835, 0.264, 0.032)],
	["GÜÇ", Rect2(0.8915, 0.665, 0.058, 0.030)],
	["FAZ", Rect2(0.8915, 0.701, 0.058, 0.030)],
	["DEVİR", Rect2(0.8915, 0.7525, 0.060, 0.030)],
]
const PLAKA := Color("1d1f21")
const PLAKA_YAZI := Color("ece6d4")


## Garajın paneli ve (Bölüm 13'te) delil rafındaki aynı panel
static func panel_dili(mi: MeshInstance3D) -> void:
	if mi == null or not TranslationServer.get_locale().begins_with("en"):
		return
	var m := mi.material_override
	var ad := "renk" if m is ShaderMaterial else "albedo_texture"
	var en := MM.doku(YOL, "panel_en", "renk")
	if en == null:
		preload("res://scripts/level/doku_yazi.gd").bas(mi, m, ad, PANEL_YAZI, PLAKA, PLAKA_YAZI)
	elif m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter(ad, en)
	else:
		m.set(ad, en)


static func _gizle(n: Node, kalan: Array) -> void:
	for c in n.get_children():
		if c in kalan:
			continue
		if c is MeshInstance3D or c is Sprite3D:
			(c as GeometryInstance3D).visible = false
		_gizle(c, kalan)


## Kişilere vuran lamba (odanın payı pişmiş)
static func _kisi(ust: Node3D, ad: String, yer: Vector3, renk: Color, guc: float, menzil: float, sonum := 1.0, parilti := 0.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = ad
	l.position = yer
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	l.omni_attenuation = sonum
	l.light_specular = parilti
	l.light_cull_mask = 0xFFFFFFFF ^ (KATMAN | HALKA | Mirror.HIDE_LAYER)
	ust.add_child(l)
	return l


static func giydir(g: Garage) -> void:
	preload("res://scripts/npc/kisi_isik.gd").mekan(g, 0.74)
	var kalan: Array = [g.fluoro_tube, g.frame_inner, g._core, g._beacon_ball] + g._needles
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial or mi.has_meta("kalsin"):
			kalan.append(mi)
	_gizle(g, kalan)
	# Baskıya geçen yazılar (patent, takvim, gerilim levhası, pano notları): dokuda; tabela ve panel ekranı kalır
	for l: Label3D in g.find_children("*", "Label3D", true, false):
		var y := g.to_local(l.global_position) if l.is_inside_tree() else l.position
		if y.x < -3.9 or y.distance_to(Vector3(2.46, 2.07, -2.975)) < 0.05 or y.distance_to(Vector3(1.38, 1.62, -1.74)) < 0.05:
			l.visible = false
		else:
			l.alpha_cut = Label3D.ALPHA_CUT_DISABLED      # keskin kesme ışıklı harfin kenarını basamaklandırıyordu
	_ibreler(g)
	var o := g.global_position
	var isg := float(OS.get_environment("GI")) if OS.has_environment("GI") else 1.0
	var yn := MM.KOK + YOL + "/yansima.exr"
	var sec := {"isik_guc": isg * TABAN, "yayin_guc": 1.0, "yansi": load(yn) if ResourceLoader.exists(yn) else null, "yansi_guc": isg, "diz": 1.6,
		"dolgu": Vector3(0.0045, 0.0055, 0.0065) if not OS.has_environment("DOLGU") else Vector3.ONE * float(OS.get_environment("DOLGU")), "kutu_a": o + Vector3(-4, 0, -3), "kutu_b": o + Vector3(4, 3.2, 3), "kutu_o": o + Vector3(0, 1.5, 0.6),
		"lamba": o + TUP, "mk_yer": o + CEKIRDEK, "pay": GOLGE_PAY,
		"fl_renk": _dogru("dce8f0") * FL, "mk_renk": _dogru("62e8d2") * MK, "derin": DERIN, "serin_d": SERIN, "mk_diz": 0.30,
		"lm": PackedVector3Array([o + Vector3(-3.20, 1.93, -0.36), o + Vector3(3.05, 2.482, 0.45), o + Vector3(-2.40, 2.255, 2.745), o + Vector3(-2.665, 0.42, 2.88)]),
		"lp": PackedFloat32Array([17.0, 6.0, 9.0, 0.08])}
	var mal: Array[ShaderMaterial] = []
	var koy := func(ust: Node3D, ad: String, katman := KATMAN) -> MeshInstance3D:
		var m := _malz(ad, sec)
		mal.append(m)
		return _ekle(ust, ad, m, katman)
	for ad: String in ["zemin", "duvar", "tavan", "duvar_on", "esya_sol", "esya_sag", "afis"]:
		koy.call(g, ad)
	mal[0].set_shader_parameter("yer", true)
	mal[0].set_shader_parameter("yn_tavan", Vector2(0.10, 0.10))
	mal[3].set_shader_parameter("yn_tavan", Vector2(0.16, 0.16))
	mal[3].set_shader_parameter("ince_tavan", 0.07)
	mal[5].set_shader_parameter("ince_tavan", 0.10)
	mal[4].set_shader_parameter("ince_tavan", 0.14)
	mal[0].set_shader_parameter("mk_on", 1.3)
	mal[0].set_shader_parameter("on_kis", 0.34)
	if not g.outside:
		mal[0].set_shader_parameter("yarik", YARIK)
		mal[0].set_shader_parameter("sk", o + SOKAK_L)
		mal[0].set_shader_parameter("kp", o + Vector3(0, 1.54375, Garage.D / 2 - 0.035))
	mal[2].set_shader_parameter("mk_renk", _dogru("62e8d2").lerp(Vector3.ONE * 0.45, 0.25) * MK * 0.30)
	mal[2].set_shader_parameter("yay", 0.35)      # 1,6 iken kaynağı okunmayan parlak çizikti
	for i: int in [3, 4, 5]:      # duvar_on, esya_sol, esya_sag
		mal[i].set_shader_parameter("kenar", 0.5)      # tavan: turkuaz sekmesi kısılır, oda yukarıda karanlığa karışsın
	for ad: String in ["duvar_sag", "ayna"]:      # aynanın arkası: yansımada görünmez
		(koy.call(g, ad, Mirror.HIDE_LAYER).material_override as ShaderMaterial).set_shader_parameter("ince_tavan", 0.10)
	# Makine ve panel kendi düğümlerinde: hikâyede gidince parçaları da gider
	var zm := g.get_node_or_null("Zamanator") as Node3D
	if zm:
		var mk: MeshInstance3D = koy.call(zm, "makine")
		if mk:
			mk.position = -zm.position
			(mk.material_override as ShaderMaterial).set_shader_parameter("sac", 1.0)
			(mk.material_override as ShaderMaterial).set_shader_parameter("yayin_guc", 0.16)      # ışık oluğu ve tüpler: düz beyaz değil, nane
		koy.call(zm, "levha")
	if g.panel_node:
		var pn: MeshInstance3D = koy.call(g.panel_node, "panel")
		if pn:
			pn.transform = g.panel_node.transform.affine_inverse()
		if g.panel_screen:      # yazı camın üstünde ve ortada
			g.panel_screen.position = Vector3(0, 1.247, -0.1105)
			g.panel_screen.pixel_size *= 1.25
	if g._core:
		var cs := Shader.new()
		cs.code = KOD_CEKIRDEK
		var cm := ShaderMaterial.new()
		cm.shader = cs
		g._core.material_override = cm
		var kure := SphereMesh.new()      # 12 dilimli top köşeli görünüyordu
		kure.radius = 0.12
		kure.height = 0.24
		kure.radial_segments = 40
		kure.rings = 20
		g._core.mesh = kure
		var hs := Shader.new()
		hs.code = KOD_HALE
		var hm := ShaderMaterial.new()
		hm.shader = hs
		var hq := QuadMesh.new()
		hq.size = Vector2(3.0, 3.0)      # çekirdek küçük cam bilye gibi duruyordu: ışığı çevresindeki havaya ve halkaların içine taşsın
		var hl := MeshInstance3D.new()
		hl.name = "CekirdekHalesi"
		hl.mesh = hq
		hl.material_override = hm
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hl.set_meta("model", true)
		g._core.add_child(hl)
	# Boş çerçevenin içi: aynı düğüm (gizli sonda yerine düğün fotoğrafı gelir)
	g.frame_inner.mesh = MM.ag(YOL, "ic")
	var im := _malz("ic", sec)
	mal.append(im)
	g.frame_inner.material_override = im
	g.frame_inner.layers = KATMAN
	g.frame_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kepenk: Kanat0…6 (açıkken üçü lentonun altında), alt çıta en alttaki dilimle gider
	var kt := MM.sahne(YOL, "kanat")
	var km := _malz("kepenk", sec)
	for q: ShaderMaterial in [km, mal[3]]:
		q.set_shader_parameter("mk_renk", _dogru("62e8d2") * MK * 0.6)      # karşı duvar ve kepenk yeşile kaçmasın: orası sokağın ve kapı lambasının sıcağı
	km.set_shader_parameter("fl_renk", _dogru("dce8f0") * 0.7 * FL)      # floresan sacı karşıdan düz yıkıyordu: kapı lambasının sıyırdığı çıtalar okunsun
	if not g.outside:      # sıraların parlaklığı düşük ve değişken: eşit beyaz çizgiler ekrandaki en parlak yerdi
		km.set_shader_parameter("delik", 0.27)
		km.set_shader_parameter("kp", mal[0].get_shader_parameter("kp"))
	mal.append(km)
	if kt:
		for i in (3 if g.outside else 7):
			var d := kt.find_child("Kanat%d" % i, true, false) as MeshInstance3D
			if d == null:
				continue
			var kn := MeshInstance3D.new()
			kn.name = "Kanat%d" % i
			kn.mesh = d.mesh
			kn.material_override = km
			kn.layers = KATMAN
			kn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kn.position = Vector3(0, (1.875 if g.outside else 0.25) + i * 0.345, Garage.D / 2 - 0.02)
			g.add_child(kn)
		kt.free()
	var ac: MeshInstance3D = koy.call(g, "altcita")
	if ac and g.outside:
		ac.position.y = 1.625
	# Dönenler (halkalar, kol): kendi metal gölgelendiricisi; gölgeleri duvara ve yere düşer
	for i in 3:
		var h := _ekle(g.rings[i], "halka%d" % i, _metal("halka%d" % i, sec, mal, [Vector3.ONE, Vector3.ONE, Vector3(1.2, 2.7, 3.6)][i]), HALKA)
		if h:
			(h.material_override as ShaderMaterial).set_shader_parameter("kabart_guc", 0.0)
			(h.material_override as ShaderMaterial).set_shader_parameter("eks", Vector3.UP if i == 2 else Vector3.BACK)
			(h.material_override as ShaderMaterial).set_shader_parameter("yuz", 0.024 if i == 2 else 0.030)
		if h:
			if i == 2:
				h.rotation.x = YATIK      # düğüm z çevresinde döner, ekseni hep yandan bakardı: önden yalnız kenarı (düz bir çubuk) görünüyordu
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var kl := _ekle(g.lever, "kol", _metal("kol", sec, mal, Vector3.ONE), 1)
	if kl:
		(kl.material_override as ShaderMaterial).set_shader_parameter("yum", 0.5)
		(kl.material_override as ShaderMaterial).set_shader_parameter("kabart_guc", 0.0)      # ince sapta örgü gibi noktalı kırıktı
		kl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for a: Mirror in g.find_children("*", "Mirror", true, false):
		a.eskit()
	_tepe_lambasi(g)
	if g.outside:
		_sokak(mal, o)
	_lambalar(g, zm, mal)
	_toz(g)
	_havada(g)
	_ortam(g, sec["yansi"])


## Garajın kendi ton ayarı: ışık Blender'da AgX ile kuruldu, oyunda da onunla görünür (ortak renk düzeltmesi gölgeyi açıp sıcak ile
## turkuazı birbirine karıştırıyordu). Look `kendi_tonu` işaretli ortama dokunmaz.
static func _ortam(g: Garage, yansi: Texture2D) -> void:
	for l in g.find_children("*", "WorldEnvironment", true, false):
		var e := (l as WorldEnvironment).environment
		e.set_meta("kendi_tonu", true)
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		e.tonemap_exposure = POZ
		e.tonemap_white = 16.0
		e.adjustment_enabled = true
		e.adjustment_brightness = 1.0
		e.adjustment_contrast = 1.0
		e.adjustment_saturation = DOYGUN
		e.adjustment_color_correction = _egri()
		e.fog_enabled = false
		e.glow_enabled = true
		e.glow_intensity = 0.5
		e.glow_bloom = 0.0
		e.glow_hdr_threshold = 1.0
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for i in 7:
			e.set_glow_level(i, [0.0, 0.4, 0.8, 1.0, 0.8, 0.5, 0.0][i])
		e.ambient_light_energy = 0.30
		e.ambient_light_color = Color("8d9496")
		if yansi != null:
			var ps := PanoramaSkyMaterial.new()
			ps.panorama = yansi
			var sk := Sky.new()
			sk.sky_material = ps
			sk.radiance_size = Sky.RADIANCE_SIZE_256
			e.sky = sk
			e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		MM.tazele(e)


static func _egri() -> GradientTexture1D:
	var g := Gradient.new()
	var yer := PackedFloat32Array()
	var renk := PackedColorArray()
	for i in EGRI.size() / 2:
		yer.append(EGRI[i * 2])
		renk.append(Color(EGRI[i * 2 + 1], EGRI[i * 2 + 1], EGRI[i * 2 + 1]))
	g.offsets = yer
	g.colors = renk
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 1024
	t.use_hdr = true
	return t


static func _dogru(h: String) -> Vector3:
	var c := Color(h).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


## Göstergelerin ibresi: ucu sivrilen ince çelik (kutu ibre ve onun kontur geçişi çift çizgi gibi görünüyordu). Düğüm aynı: titremesi Garage'da
static func _ibreler(g: Garage) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("7a1a14")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k: Array[Vector2] = [Vector2(-0.0045, -0.030), Vector2(0.0045, -0.030), Vector2(0.0050, 0.0), Vector2(0.0009, 0.100), Vector2(-0.0009, 0.100), Vector2(-0.0050, 0.0)]
	for i in range(1, 5):
		for v: Vector2 in [k[0], k[i + 1], k[i]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(v.x, v.y, 0.0))
	for i in 20:      # göbek kapağı
		for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * (i + 1) / 20.0) * 0.0115, Vector2.from_angle(TAU * i / 20.0) * 0.0115]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(v.x, v.y, 0.0006))
	var ag := st.commit()
	for n in g._needles:
		for c in n.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
		var mi := MeshInstance3D.new()
		mi.name = "Ibre"
		mi.mesh = ag
		mi.material_override = m
		mi.position.z = -0.0085
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("model", true)
		n.add_child(mi)


## Alarm lambası: yuvarlak kırmızı cam kubbe (Garage yalnız rengini/ışımasını değiştirir), üstünde cam parıltısı
static func _tepe_lambasi(g: Garage) -> void:
	if g._beacon_ball == null:
		return
	var k := SphereMesh.new()
	k.radius = 0.062
	k.height = 0.13
	k.radial_segments = 36
	k.rings = 18
	g._beacon_ball.mesh = k
	var c := SphereMesh.new()
	c.radius = 0.068
	c.height = 0.142
	c.radial_segments = 36
	c.rings = 18
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	vec3 n = normalize(NORMAL);
	float f = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.5);
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float p = smoothstep(0.90, 0.97, dot(w, normalize(vec3(-0.35, 0.62, 0.70)))) * 0.55;
	ALBEDO = vec3(0.55, 0.12, 0.08) * f * 0.55 + vec3(0.30, 0.55, 0.50) * f * 0.25 + vec3(1.0, 0.92, 0.85) * p + vec3(0.10, 0.012, 0.008);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	mi.name = "TepeCami"
	mi.mesh = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("model", true)
	g._beacon_ball.add_child(mi)


## Dönen parçanın malzemesi (KOD_METAL): dokuları, odanın yansıması, lambaların yerleri
static func _metal(ad: String, sec: Dictionary, mal: Array[ShaderMaterial], ton: Vector3) -> ShaderMaterial:
	if _msh == null:
		_msh = Shader.new()
		_msh.code = KOD_METAL.replace("//RENK", MM.KOD_RENK)
	var m := ShaderMaterial.new()
	m.shader = _msh
	for t: String in ["renk", "orm", "kabart", "yayin"]:
		m.set_shader_parameter(t, MM.doku(YOL, ad, t))
	for k: String in ["yansi", "kutu_a", "kutu_b", "kutu_o", "lamba", "mk_yer", "fl_renk"]:
		m.set_shader_parameter(k, sec[k])
	var o: Vector3 = sec["kutu_o"] - Vector3(0, 1.5, 0.6)
	m.set_shader_parameter("tezgah", o + Vector3(-3.20, 1.93, -0.36))
	m.set_shader_parameter("raf", o + Vector3(3.05, 2.482, 0.45))
	m.set_shader_parameter("mk_renk", _dogru("62e8d2"))
	m.set_shader_parameter("ton", ton)
	mal.append(m)
	return m


## Bu mekân açıkken ana görünümün ilk gölge bölümü tek lambaya ayrılır (geniş, yumuşak gölge); mekân kapanınca eski değer geri
## gelir (sonraki bölüm garajdan ya da Büro'dan gelindiğinde başka gölge bölüşümüyle çalışıyordu)
static var _tek := {}      # görünüm -> [kaç mekân açık, eski değer]

static func tek_golge(n: Node) -> void:
	var vp := n.get_viewport()
	var k := vp.get_instance_id()
	if not _tek.has(k):
		_tek[k] = [0, vp.positional_shadow_atlas_quad_0]
	_tek[k][0] = int(_tek[k][0]) + 1
	vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	n.tree_exiting.connect(func() -> void:
		if not _tek.has(k):
			return
		_tek[k][0] = int(_tek[k][0]) - 1
		if int(_tek[k][0]) <= 0:
			if is_instance_valid(vp):
				vp.positional_shadow_atlas_quad_0 = _tek[k][1]
			_tek.erase(k), CONNECT_ONE_SHOT)


static func _lambalar(g: Garage, zm: Node3D, mal: Array[ShaderMaterial]) -> void:
	# Garage'ın kendi lambaları yalnız kişilere (ve dönen halkalara) vurur: odanın payı pişmiş
	var maske := 0xFFFFFFFF ^ (KATMAN | Mirror.HIDE_LAYER)
	for l: Light3D in [g.fluoro_light, g.machine_light]:
		l.light_cull_mask = maske
		l.shadow_enabled = false
	g.fluoro_light.light_color = Color("cfdde6") * 0.33      # kişide önden gelen düz beyaz azalır; renk iki yandan gelir
	for l in g.find_children("*", "SpotLight3D", false, false):
		(l as SpotLight3D).light_cull_mask = maske
		(l as SpotLight3D).position = Vector3(-3.20, 1.97, -0.36)
	# Gölge lambası: enerjisi yok sayılır (gölgelendirici yalnız gölgesini okur); duran ağlar gölge haritasına girmez
	var s := OmniLight3D.new()
	s.name = "GolgeLambasi"
	s.position = TUP
	s.light_energy = 1.0
	s.omni_range = GOLGE_MENZIL
	s.omni_attenuation = 0.0
	s.light_cull_mask = KATMAN | Mirror.HIDE_LAYER
	s.shadow_enabled = true
	s.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	s.shadow_blur = 2.6
	s.shadow_bias = 0.06
	g.add_child(s)
	tek_golge(g)
	# Üç yön ayrı okunsun: tezgâhın sıcağı yandan ve yukarıdan (yüze biçim verir), makinenin turkuazı arkadan omuza ve başa ince kenar,
	# oyuncunun yanından zayıf dolgu (kaş altı ve göz kapanmasın). Sıcak lamba sarıya yakın: AgX turuncuyu beyaz pijamada pembeye çeviriyordu.
	var t := _kisi(g, "TezgahKisi", Vector3(-2.3, 2.05, 1.25), Color("ffca86"), 3.4, 5.0, 1.0, 0.2)
	var k := _kisi(g, "MakineKisi", Vector3(0.55, 2.4, -1.40), Color("5fe6d0"), KISI_MAKINE, 4.6, 0.9, 0.3)      # parıltı kısık: hırka deri gibi parlıyordu
	_kisi(g, "DolguKisi", Vector3(0.1, 1.42, 2.6), Color("ffeed2"), 0.42, 5.5, 0.8, 1.0)
	var e := Esle.new()
	e.name = "IsikEsle"
	e.g = g
	e.mal = mal
	e.yansi_guc = float(OS.get_environment("GI")) if OS.has_environment("GI") else 1.0
	e.kisi = k
	e.zm = zm
	e.esya_sh = Shader.new()
	e.esya_sh.code = "shader_type spatial;\nrender_mode ambient_light_disabled, shadows_disabled, cull_disabled;\n" + MM.KOD_RENK + KOD_ESYA
	e.yansi = mal[0].get_shader_parameter("yansi")
	for i in [0, 1, 2, 3]:      # zemin, duvar, tavan, duvar_on
		e.golgeli.append(mal[i])
	for m in mal:
		if m in e.golgeli:
			m.set_shader_parameter("hl_g", 0.75 if m != mal[2] else 0.22)
	g.add_child(e)
	t.set_meta("kisi", true)


## Pişmiş katmanların gücü gerçek lambaları izler: floresanın titremesi, makinenin ısınması, makinenin yokluğu
class Esle extends Node:
	var g: Garage
	var mal: Array[ShaderMaterial] = []
	var kisi: OmniLight3D
	var zm: Node3D
	var _fl := -1.0
	var _mk := -1.0
	var _esya := false
	var _tup := {}
	var esya_sh: Shader
	var yansi: Texture2D
	var golgeli: Array[ShaderMaterial] = []      # halkaların gölgesini alanlar
	static func _dg(h: String) -> Vector3:
		var c := Color(h).srgb_to_linear()
		return Vector3(c.r, c.g, c.b)

	const KIS := {"lighter": 0.80, "selfie": 0.80, "thermos": 0.75}      # duran eşyanın dokusu odaya göre açık kalıyordu
	const BOYA := {"selfie": Vector3(1.9, 1.9, 2.0), "lighter": Vector3(1.9, 1.15, 1.0), "chickpeas": Vector3(1.0, 0.70, 0.43)}      # kese kâğıdı: doku soluk griydi
	const KABA := {"lighter": 0.40, "selfie": 0.60, "thermos": 0.30, "cube": 0.38, "tape": 0.62}      # modellerin kendi pürüzü hep 1: parıltı buradan
	const ESYA := {"lighter": 0.62, "cube": 0.62, "tape": 0.66, "thermos": 0.80, "cologne": 0.85, "selfie": 0.55}      # yalnız görünüş: rafta gerçek boya yakın (etkileşim kutusu aynı)

	const DON := {"tape": 1.5708, "selfie": 1.5708}      # koli bandının kopan ucu yandan plaka gibi görünüyordu: duvara döner
	## Selfie çubuğu rafın ön kenarına koşut yatar: içeri doğru yatarken namlu, ayakta dururken dayanaksız mikrofon okunuyordu (yalnız görünüş)
	const SELFIE_YER := Vector3(-0.115, 0.004, -0.03)

	## Rafta ve tezgâhta duran eşya: eski kontur geçişi kalkar (kesik siyah çizgi), ışığı odanınki olur (oyunun lambaları kutu gibi düz
	## aydınlatıyordu). Yalnız garajdaki kopya; oyuncunun elindeki ayrı düğümdür. Saydam malzemenin yalnız konturu kalkar.
	func _duran(k: Node3D, kis: float, kb: float, boya := Vector3.ONE) -> void:
		var tez := k.global_position.x < g.global_position.x
		for n in k.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i) as BaseMaterial3D
				if m == null:
					continue
				if OS.has_environment("GARAJ_DOK"): print("KARE ESYA ", k.name, " ", mi.name, " ", m.albedo_color, " doku=", m.albedo_texture, " isima=", m.emission_enabled, m.emission_energy_multiplier, " koseRenk=", m.vertex_color_use_as_albedo, " saydam=", m.transparency)
				var y: Material
				if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.vertex_color_use_as_albedo:
					var c := m.duplicate() as BaseMaterial3D
					c.next_pass = null
					y = c
				else:
					var s := ShaderMaterial.new()
					s.shader = esya_sh
					var r := m.albedo_color.srgb_to_linear()
					s.set_shader_parameter("renk", Vector3(r.r, r.g, r.b) * kis * boya)
					if m.albedo_texture != null:
						s.set_shader_parameter("doku", m.albedo_texture)
					if m.emission_enabled and m.albedo_texture == null and m.emission_energy_multiplier > 0.5:      # dokulu modelin hafif öz ışıması (Isik.uygula) rengi soldurur: burada ışık odadan
						var e := m.emission.srgb_to_linear()
						s.set_shader_parameter("isil", Vector3(e.r, e.g, e.b) * minf(m.emission_energy_multiplier, 1.0) * 0.6)
					s.set_shader_parameter("kaba", kb if kb > 0.0 else clampf(m.roughness, 0.25, 0.9))
					s.set_shader_parameter("taban", k.global_position.y)
					s.set_shader_parameter("lamba", g.global_position + (Vector3(-3.2, 1.97, -0.36) if tez else Vector3(3.05, 2.482, 0.45)))
					s.set_shader_parameter("sicak", _dg("ffb060") * (1.45 if tez else 0.42))
					s.set_shader_parameter("serin", _dg("dce8f0") * (0.12 if tez else 0.14))
					s.set_shader_parameter("nane", _dg("62e8d2") * (0.08 if tez else 0.15))
					s.set_shader_parameter("mk_yer", g.global_position + CEKIRDEK)
					s.set_shader_parameter("tup", g.global_position + TUP)
					s.set_shader_parameter("yansi", yansi)
					mal.append(s)
					y = s
				if mi.material_override != null:
					mi.material_override = y
				else:
					mi.set_surface_override_material(i, y)
		_fl = -1.0
		_mk = -1.0

	## Tezgâhta duran eşyanın, asma lambanın ters yönüne uzanan yumuşak gölgesi (pişmiş ışıkta eşya yok). Eşyayla birlikte gider.
	const KOD_GOLGE := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float bas = 0.3;      // eşyanın kendi payı (boyun oranı)
uniform vec4 sinir = vec4(-1e3, -1e3, 1e3, 1e3);      // tablanın kenarı (x, z): gölge boşluğa taşmaz
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float s = mix(0.16, 0.50, UV.y);
	float a = (1.0 - smoothstep(0.52 - s * 0.6, 0.52 + s, x)) * smoothstep(0.0, bas * 0.7, UV.y) * (1.0 - smoothstep(bas, 1.0, UV.y));
	if (dn.x < sinir.x || dn.z < sinir.y || dn.x > sinir.z || dn.z > sinir.w) a = 0.0;
	ALBEDO = vec3(0.016, 0.009, 0.005);
	ALPHA = a * 0.68;
}"""
	var _golge_sh: Shader

	func _golge(k: Node3D) -> void:
		if k.global_position.x > g.global_position.x:
			return      # raf: lambayı üst raf keser, dip lekesi yeter
		var kutu := AABB()
		var ilk := true
		for n in k.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var b := mi.global_transform * mi.get_aabb()
			kutu = b if ilk else kutu.merge(b)
			ilk = false
		if ilk:
			return
		var y0 := k.global_position.y
		var l := g.global_position + Vector3(-3.20, 1.932, -0.36)
		var o := kutu.get_center()
		var yon := Vector3(o.x - l.x, 0, o.z - l.z)
		var u := yon.length()
		yon = yon.normalized()
		var h := maxf(kutu.end.y - y0, 0.01)
		var yan := Vector3(-yon.z, 0, yon.x)
		var en := absf(yan.x) * kutu.size.x + absf(yan.z) * kutu.size.z
		var dip := absf(yon.x) * kutu.size.x + absf(yon.z) * kutu.size.z
		var boy := dip + clampf(h * u / maxf(l.y - y0 - h, 0.25), 0.02, 0.55)
		var q := PlaneMesh.new()
		q.size = Vector2.ONE
		if _golge_sh == null:
			_golge_sh = Shader.new()
			_golge_sh.code = KOD_GOLGE
		var m := ShaderMaterial.new()
		m.shader = _golge_sh
		m.render_priority = -1
		m.set_shader_parameter("bas", dip * 0.8 / boy)
		var p := g.global_position
		m.set_shader_parameter("sinir", Vector4(p.x - 3.96, p.z - 1.89, p.x - 3.095, p.z + 1.89))
		var mi := MeshInstance3D.new()
		mi.name = "LambaGolgesi"
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("model", true)
		mi.set_meta("no_audit", true)
		k.add_child(mi)
		var c := o - yon * dip * 0.5 + yon * boy * 0.5
		mi.global_transform = Transform3D(Basis(yan * en * 1.55, Vector3.UP, yon * boy), Vector3(c.x, y0 + 0.0025, c.z))

	## Sokağın cephesinden odanın içine taşan parça (kapı üstü saçağı içeri yatık: tavanda kırmızı üçgen) çizilmez. Sokak dosyası
	## düzelince bu kesim boşa çalışır, bir şey değiştirmez. Malzeme aynı kalır: sokağın verdiği değerler sürer
	var _cephe := false

	func _cephe_bak() -> void:
		var c := g.get_node_or_null("Sokak/S_cephe") as MeshInstance3D
		if c == null or c.mesh == null:
			return
		_cephe = true
		for i in c.mesh.get_surface_count():
			var m := c.get_active_material(i) as ShaderMaterial
			if m == null or not m.shader.code.contains("void fragment() {"):
				continue
			var o := g.global_position
			var y := Shader.new()
			y.code = m.shader.code.replace("void fragment() {", "void fragment() {\n\t{ vec3 ic_ = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(%f, %f, %f); if (abs(ic_.x) < 3.95 && abs(ic_.y - 1.6) < 1.64 && abs(ic_.z) < (ic_.y > 2.95 ? 3.03 : 2.94)) { discard; } }" % [o.x, o.y, o.z])
			m.shader = y

	const TEMAS := 0.55      # loş odada ayak altı lekesi (temas_golge.gd) zemini simsiyah deliyordu: yalnız garajdayken hafifler
	const TEMAS_ESYA := 0.72
	const TEMAS_YON := 0.85
	var _temas: Node = null
	var _temas_t := 0.0
	var _temas_say := 0

	func _temas_bak(d: float) -> void:
		_temas_t -= d
		if _temas_t > 0.0 or is_instance_valid(_temas):
			return
		_temas_t = 0.7 if _temas_say < 6 else 2.5      # düğüm sonradan da gelebilir: aramayı bırakmaz, seyrekleştirir
		_temas_say += 1
		var n := get_tree().root.find_child("Temas", true, false) as MultiMeshInstance3D
		if n == null or n.multimesh == null or n.multimesh.mesh == null or n.material_override != null:
			return
		var m := n.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if m == null or not m.shader.code.contains("ALPHA = a * COLOR.a;"):
			return
		var y := m.duplicate() as ShaderMaterial
		y.shader = Shader.new()
		y.shader.code = m.shader.code.replace("ALPHA = a * COLOR.a;", "ALPHA = a * COLOR.a * (COLOR.r > 0.75 ? %.2f : (COLOR.r > 0.25 ? %.2f : %.2f));" % [TEMAS, TEMAS_ESYA, TEMAS_YON])      # sırayla: ayak altı, eşya, yönlü gövde
		n.material_override = y
		_temas = n

	func _exit_tree() -> void:
		if is_instance_valid(_temas):
			_temas.set("material_override", null)
			_temas = null

	## Makine ya da panel götürülmüşse (3.1, 5) yeri açık zemin gibi aydınlanır, cilalı duvarda ve yerde yansıması da kalmaz
	var _bos := Vector2.ZERO
	var yansi_guc := 1.0

	static func _yok(n: Node3D) -> float:
		return 1.0 - clampf(n.scale.x, 0.0, 1.0) if n != null and n.visible else 1.0

	func _bos_bak() -> void:
		var sok := g.get_node_or_null("Sokum") as Node3D      # 5: sökülürken parçalar yerinde durur
		var b := Vector2(_yok(zm), _yok(g.panel_node)) if sok == null or not sok.visible else Vector2.ZERO
		if b.is_equal_approx(_bos):
			return
		_bos = b
		mal[0].set_shader_parameter("bos", b)
		for i in 2:
			mal[i].set_shader_parameter("yansi_guc", yansi_guc * lerpf(1.0, 0.3, b.x))

	func _process(_d: float) -> void:
		_temas_bak(_d)
		if g.outside and not _cephe:
			_cephe_bak()
		if not _esya and not g.items.is_empty():
			_esya = true
			for id: String in g.items:
				_duran(g.items[id]["node"], KIS.get(id, 1.0), KABA.get(id, -1.0), BOYA.get(id, Vector3.ONE))
			for id: String in ESYA:
				if g.items.has(id):
					for c in (g.items[id]["node"] as Node3D).get_children():
						if c is Node3D and not c is CollisionObject3D:
							(c as Node3D).position *= ESYA[id]
							(c as Node3D).scale *= ESYA[id]
			for id: String in DON:
				if g.items.has(id):
					for c in (g.items[id]["node"] as Node3D).get_children():
						if c is Node3D and not c is CollisionObject3D:
							(c as Node3D).transform = Transform3D(Basis(Vector3.UP, DON[id]), Vector3.ZERO) * (c as Node3D).transform
			if g.items.has("selfie"):
				for c in (g.items["selfie"]["node"] as Node3D).get_children():
					if c is Node3D and not c is CollisionObject3D:
						(c as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.16), SELFIE_YER) * (c as Node3D).transform
			if g.items.has("lighter"):      # ayakta duran çakmak kırmızı bir parmak gibiydi: yana yatık, madeni başı görünür
				for c in (g.items["lighter"]["node"] as Node3D).get_children():
					if c is Node3D and not c is CollisionObject3D:
						(c as Node3D).transform = Transform3D(Basis(Vector3.UP, 0.45) * Basis(Vector3.BACK, -PI / 2.0), Vector3(-0.055, 0.017, 0.024)) * (c as Node3D).transform
			for id: String in g.items:
				_golge(g.items[id]["node"])
		if zm != null and zm.is_visible_in_tree() and g.rings.size() == 3:
			for m in golgeli:
				m.set_shader_parameter("hl0", g.rings[0].global_transform.basis.z.normalized())
				m.set_shader_parameter("hl1", g.rings[1].global_transform.basis.z.normalized())
				m.set_shader_parameter("hl2", (g.rings[2].global_transform.basis * Vector3(0, cos(YATIK), sin(YATIK))).normalized())
		var tm := g.fluoro_tube.material_override      # titreme kodu her seferinde konturlu ortak malzemeyi koyuyor: kontursuz eşi
		if tm != null and tm.next_pass != null:
			if not _tup.has(tm):
				var td := tm.duplicate() as Material
				td.next_pass = null
				if td is BaseMaterial3D:      # beyaza kesilmesin, tüpün gövdesi seçilsin
					(td as BaseMaterial3D).emission_energy_multiplier = minf((td as BaseMaterial3D).emission_energy_multiplier, 1.05)
				_tup[tm] = td
			g.fluoro_tube.material_override = _tup[tm]
		var fl := clampf(g.fluoro_light.light_energy / 1.3, 0.0, 2.0) if g.fluoro_light.is_visible_in_tree() else 0.0
		fl = lerpf(0.16, 1.0, clampf((fl - 0.27) / 0.73, 0.0, 1.0)) if fl > 0.0 else 0.0
		var var_mi := g.machine_light != null and (zm == null or zm.is_visible_in_tree())
		var mk := (1.0 + (g.machine_light.light_energy / 0.7 - 1.0) * 0.32) if var_mi else 0.0
		_bos_bak()
		if not is_equal_approx(fl, _fl):
			_fl = fl
			for m in mal:
				m.set_shader_parameter("fl", fl)
		if not is_equal_approx(mk, _mk):
			_mk = mk
			for m in mal:
				m.set_shader_parameter("mk", mk)
			if kisi:
				kisi.light_energy = KISI_MAKINE * minf(mk, 2.0)
				kisi.visible = var_mi


## Rafta/tezgâhta duran oyun eşyası: tezgâh ya da raf lambasının sıcağı, floresanın serini, makinenin nanesi; dibe doğru kararır
const KOD_ESYA := """
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 renk = vec3(0.5);
uniform vec3 isil = vec3(0.0);
uniform vec3 sicak = vec3(0.3);
uniform vec3 serin = vec3(0.1);
uniform vec3 nane = vec3(0.1);
uniform vec3 lamba = vec3(0.0);
uniform vec3 mk_yer = vec3(0.0);
uniform vec3 tup = vec3(0.0);
uniform float kaba = 0.6;
uniform float taban = 0.0;
uniform float fl = 1.0;
uniform float mk = 1.0;
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize(CAMERA_POSITION_WORLD - dn);
	if (dot(n, v) < -0.15) n = -n;      // zekâ küpünün çıkartmaları ters sarımlı: arka yüz elenince küp simsiyah kalıyordu (cull_disabled + bu satır)
	vec3 a = texture(doku, UV).rgb * renk;
	vec3 ld = lamba - dn;
	float u = dot(ld, ld);
	float s = max(dot(n, normalize(ld)) * 0.85 + 0.15, 0.0) / (0.35 + 0.55 * u);
	float f = max(dot(n, normalize(tup - dn)) * 0.86 + 0.14, 0.0);
	f *= mix(1.35, 0.75, 1.0 - f);
	float t = max(dot(n, normalize(mk_yer - dn)) * 0.75 + 0.25, 0.0);
	float us = mix(140.0, 10.0, kaba);
	vec3 p = (fl * serin * 5.0 * pow(max(dot(n, normalize(normalize(tup - dn) + v)), 0.0), us) + sicak * 2.2 / (0.35 + 0.55 * u) * pow(max(dot(n, normalize(normalize(ld) + v)), 0.0), us)) * (1.0 - kaba) * (1.0 - kaba);
	float d = mix(0.35, 1.0, smoothstep(-0.005, 0.075, dn.y - taban)) * (0.72 + 0.28 * n.y);
	vec3 L = (sicak * s + serin * (fl * f) + nane * (mk * t)) * d + vec3(0.030, 0.032, 0.034);
	vec3 r = reflect(-v, n);
	float b = 0.04 + 0.60 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0) * (1.0 - kaba);
	vec3 y = textureLod(yansi, vec2(atan(r.x, -r.z) * 0.15915494 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31830989), 1.5 + kaba * 4.0).rgb;
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = cik(a * L + min(y, vec3(1.0)) * b * d * 0.6 + p * d + isil);
}
void light() {}      // gerçek zamanlı lamba değmez: ışık yukarıda, odayla aynı yoldan (EMISSION) geçer"""


## Dönen halkalar ve kol: metal, odanın kendi yansıması ve dört lambasıyla (tüp, tezgâh, raf, çekirdek). Motorun standart malzemesi
## karanlık odada halkayı siyah çembere çeviriyordu.
const KOD_METAL := """shader_type spatial;
render_mode ambient_light_disabled, shadows_disabled, cull_back;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D yayin : hint_default_black, filter_linear_mipmap;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 ton = vec3(1.0);
uniform float yayin_guc = 0.34;
uniform float ayri = 0.0;            // ışıyan parçalar ayrı yüzeyde (COLOR 0)
uniform float kabart_guc = 0.7;      // halkada 0: pah gerçek geometri, dokudaki 4 piksellik pah kenarda kırçıl parlıyordu
uniform float yansi_guc = 1.0;
uniform vec3 kutu_a;
uniform vec3 kutu_b;
uniform vec3 kutu_o;
uniform vec3 lamba = vec3(0.0);
uniform vec3 mk_yer = vec3(0.0);
uniform vec3 tezgah = vec3(0.0);
uniform vec3 raf = vec3(0.0);
uniform vec3 fl_renk = vec3(1.0);
uniform vec3 mk_renk = vec3(1.0);
uniform float fl = 1.0;
uniform float mk = 1.0;
uniform vec3 eks = vec3(0.0);        // halkanın yerel ekseni: 45 derecelik 13 mm'lik pah bundan tanınır
uniform float yum = 0.12;            // normali piksel içinde dönen ince parçada pürüzün üst sınırı
uniform float firca = 0.9;
uniform float yuz = 0.0;            // halkanın ön yüzünün yüksekliği (perçin ve kelepçe bunun üstünde)
varying vec3 dn;
varying float eg;
varying float yk;
//RENK
void vertex() {
	dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eg = abs(dot(NORMAL, eks));
	yk = abs(dot(VERTEX, eks));
}
float ggx(vec3 n, vec3 v, vec3 l, float k) {
	vec3 h = normalize(v + l);
	float a = max(k * k, 0.004);
	float nh = max(dot(n, h), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float nl = max(dot(n, l), 0.0);
	return a * a / (3.14159 * d * d) * 0.25 / max(mix(nl, 1.0, a * 0.5) * mix(max(dot(n, v), 0.0), 1.0, a * 0.5), 0.05) * nl;
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a = dog(texture(renk, UV).rgb);
	a *= mix(vec3(1.0), ton, smoothstep(0.3, 0.8, (a.r - a.b) / max(a.r, 0.01)));      // yalnız boyalı yüz: perçinler çelik kalsın
	vec3 t;
	t.xy = (texture(kabart, UV).xy * 2.0 - 1.0) * kabart_guc;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float k = clamp(texture(orm, UV, 1.0).g, 0.16, 1.0);
	vec3 nx = dFdx(n);
	vec3 ny = dFdy(n);
	float sig = dot(nx, nx) + dot(ny, ny);
	k = sqrt(sqrt(k * k * k * k + min(yum, 0.5 * sig)));
	float ince = 1.0 - 0.85 * smoothstep(0.08, 0.7, sig);      // pikselden ince pah kesik parlak çizgi bırakmasın
	float mt = smoothstep(0.02, 0.50, o.b);      // doku yarı metal pişti (Cycles'ta boya + aşınma): burada düz boya gibi okunuyordu
	vec3 F0 = mix(vec3(0.045), a, mt);
	vec3 F = (F0 + (max(vec3(1.0 - k), F0) - F0) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0)) * mix(0.55, 1.0, ince);
	vec3 r = reflect(-v, n);
	vec3 u = max((kutu_a - dn) / r, (kutu_b - dn) / r);
	vec3 h = normalize(mix(r, dn + r * max(0.0, min(min(u.x, u.y), u.z)) - kutu_o, 0.45));      // odanın köşesi düz halka yüzünde kırık gibi yansıyordu
	vec3 y = min(textureLod(yansi, vec2(atan(h.x, -h.z) * 0.15915494 + 0.5, acos(clamp(h.y, -1.0, 1.0)) * 0.31830989), k * 6.0).rgb, vec3(3.0));
	vec3 c = y * F * o.r * yansi_guc;
	vec3 mat = a * (1.0 - mt) * 0.3183 + a * mt * 0.05;      // çok kaba metalin yayık payı
	vec3 l = lamba + vec3(clamp(dn.x - lamba.x + r.x * 1.2, -0.72, 0.72), 0.0, 0.0) - dn;      // tüp: çizgi lamba
	float q = dot(l, l);
	l = normalize(l);
	c += fl_renk * fl * 5.2 / (0.6 + q) * (mat * max(dot(n, l), 0.0) + F * ggx(n, v, l, max(k, 0.24)));
	l = tezgah - dn;
	q = dot(l, l);
	l = normalize(l);
	c += vec3(1.0, 0.46, 0.13) * 10.0 / (0.5 + q) * (mat * max(dot(n, l), 0.0) + F * ggx(n, v, l, max(k, 0.20)));
	l = raf - dn;
	q = dot(l, l);
	l = normalize(l);
	c += vec3(1.0, 0.57, 0.27) * 7.0 / (0.5 + q) * (mat * max(dot(n, l), 0.0) + F * ggx(n, v, l, max(k, 0.20)));
	l = mk_yer - dn;
	q = dot(l, l);
	l = normalize(l);
	c += mk_renk * mk * 7.0 / (0.5 + q) * (mix(mat, vec3(dot(mat, vec3(0.3333))), 0.45) * (max(dot(n, l), 0.0) * 0.8 + 0.2) + mix(F, vec3(dot(F, vec3(0.3333))), 0.65) * ggx(n, v, l, max(k, 0.30)));      // sarı metal × turkuaz = asit yeşili
	if (yuz > 0.0) {
		// Tornalanmış yüz: parıltı çevre doğrultusuna dik iki geniş yelpaze olur (düz boyalı karton okunuyordu)
		vec3 ek3 = normalize(mat3(MODEL_MATRIX) * eks);
		vec3 tg3 = normalize(cross(ek3, dn - mk_yer));
		float on = smoothstep(0.90, 0.985, eg) * (1.0 - smoothstep(yuz + 0.001, yuz + 0.003, yk));
		vec3 fr = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			vec3 q3 = (i == 0 ? lamba : (i == 1 ? tezgah : raf)) - dn;
			float u2 = dot(q3, q3);
			q3 = normalize(q3);
			float th = dot(tg3, normalize(v + q3));
			vec3 rn = i == 0 ? fl_renk * fl * 5.2 : (i == 1 ? vec3(1.0, 0.46, 0.13) * 10.0 : vec3(1.0, 0.57, 0.27) * 7.0);
			fr += rn / (0.6 + u2) * (0.62 * pow(max(0.0, 1.0 - th * th), 70.0) + 0.38 * pow(max(0.0, 1.0 - th * th), 14.0)) * smoothstep(0.0, 0.25, abs(dot(n, q3)));
		}
		c += fr * mix(vec3(0.22), min(a * 1.25, vec3(1.0)), 0.65) * on * firca;
		// Pah uzaktan bir pikselden ince: parıltısı nokta nokta kırılıyordu, yerine kesintisiz sakin bir çizgi
		float pah = smoothstep(0.25, 0.45, eg) * (1.0 - smoothstep(0.92, 0.985, eg)) * smoothstep(1.4, 2.6, length(VERTEX)) * (1.0 - smoothstep(yuz + 0.001, yuz + 0.003, yk));
		vec3 sac_ = mix(vec3(1.0), a / max(max(a.r, max(a.g, a.b)), 1e-3), 0.6) * (0.055 * fl + 0.115 * mk);
		c *= min(1.0, exp2(mix(7.0, -4.0, smoothstep(0.0, 0.8, pah))) / max(max(max(c.r, c.g), c.b), 1e-4));
		c += sac_ * vec3(0.80, 1.0, 0.95) * pah;
	}
	c *= min(1.0, mix(1.1, 128.0, smoothstep(0.15, 0.9, ince)) / max(max(max(c.r, c.g), c.b), 1e-4));      // perçin parlar ama pikselden ince kıvılcım patlamaz
	c += texture(yayin, UV).rgb * (yayin_guc * (1.0 - ayri * COLOR.r));
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = cik(c);
}
void light() {}"""


## Çekirdeğin çevresindeki ışıklı hava (kameraya dönük, toplanır; halkaların arkasında kalır)
const KOD_HALE := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
void vertex() {
	float o = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * o, INV_VIEW_MATRIX[1] * o, INV_VIEW_MATRIX[2] * o, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].xyz += normalize(MODELVIEW_MATRIX[3].xyz) * 0.17;      // kürenin arkasında: ortasından geçince arkadaki yarıyı ayrı boyuyor, küre çift görünüyordu
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = max(1.0 - r, 0.0);
	// Girdap açılınca hale büyüyüp zemine giriyor, kestiği yerde yere cetvelle çizilmiş ışık çizgisi düşüyordu: zemine yaklaşırken söner (çekirdek 1,3 m yukarıda)
	a *= smoothstep(0.02, 0.62, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y + 1.30);
	ALBEDO = vec3(0.16, 0.95, 0.78) * (pow(a, 6.0) * 0.50 + a * a * a * 0.22 + a * a * 0.05) * (0.94 + 0.06 * sin(TIME * 2.3));
}"""


## Makinenin çekirdeği: içi ak, sıcak; çevresinde dönen nane rengi akım telleri, kenarı koyu turkuaz. Geniş açıda karenin kenarına düşen top
## yumurta gibi uzuyordu: köşeler kameraya paralel düzlemde açılır, izdüşümü her yerde tam daire (derinliği yine topun derinliği)
const KOD_CEKIRDEK := """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 yer;
varying float on;
void vertex() {
	yer = normalize(VERTEX);
	vec4 m = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 o = mat3(MODELVIEW_MATRIX) * VERTEX;
	on = normalize(o).z;
	vec4 q = PROJECTION_MATRIX * vec4(m.xyz + o, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(m.xy + o.xy, m.z, 1.0);
	POSITION.z = q.z / q.w * POSITION.w;
}
float dal(vec3 p, float t) {
	float n = 0.0;
	float g = 0.55;
	for (int i = 0; i < 4; i++) {
		p += sin(p.yzx * 1.7 + t * (0.9 + 0.3 * float(i))) * 0.55;
		n += g * sin(p.x + p.y * 0.7 - p.z);
		p *= 1.7;
		g *= 0.6;
	}
	return n;
}
void fragment() {
	float f = clamp(on, 0.0, 1.0);
	vec3 p = normalize(yer);
	float n = dal(p * 2.1, TIME * 0.8);
	float tel = pow(1.0 - smoothstep(0.0, 0.34, abs(dal(p * 3.4 + 4.0, TIME * 1.3))), 2.0);      // ince parlak akım telleri
	float ic = smoothstep(0.30, 0.98, f + 0.13 * n);
	vec3 c = mix(vec3(0.02, 0.30, 0.27), vec3(0.12, 0.92, 0.76), smoothstep(0.0, 0.62, f + 0.10 * n));
	c = mix(c, vec3(0.80, 1.0, 0.93) * 1.30, ic * ic);
	c += vec3(0.34, 0.95, 0.80) * tel * (0.65 * (1.0 - ic) + 0.10);
	ALBEDO = c * (1.05 + 0.05 * sin(TIME * 2.3));
}"""


## Toz zerresi yakında altıgen parça gibi görünüyordu: yumuşak nokta, kameranın dibinde söner
static func _toz(g: Garage) -> void:
	if g._strip_sparks:      # priz kıvılcımı: ağır beyaz bilye yerine uçuş yönünde uzayan, sönen sıcak iz
		var iz := QuadMesh.new()
		iz.size = Vector2(0.006, 0.045)
		var km := Vfx._soft_mat(Color(1.0, 0.70, 0.32), true)
		km.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		km.cull_mode = BaseMaterial3D.CULL_DISABLED
		iz.material = km
		g._strip_sparks.mesh = iz
		g._strip_sparks.particle_flag_align_y = true
		var sol := Gradient.new()
		sol.set_color(0, Color(1.0, 0.95, 0.8))
		sol.set_color(1, Color(1.0, 0.45, 0.15, 0.0))
		g._strip_sparks.color_ramp = sol
	for p: CPUParticles3D in g.find_children("*", "CPUParticles3D", true, false):
		if p.amount != 140:
			continue
		var q := QuadMesh.new()
		q.size = Vector2(0.0045, 0.0045)
		var tm := Vfx._soft_mat(Color(1.0, 0.95, 0.85, 0.13))      # sayı (140) değişmez: çalışırken amount değişince zerreler yayıcının ortasında üst üste yığılıyordu
		tm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		tm.distance_fade_min_distance = 0.9
		tm.distance_fade_max_distance = 1.9
		q.material = tm
		p.mesh = q
		p.layers = Mirror.HIDE_LAYER      # aynanın dibindeki zerre camda sabit beyaz nokta gibi duruyordu


const KOD_HUZME := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(1.0, 0.75, 0.45);
uniform float guc = 0.1;
uniform float koni = 0.0;
uniform float sira = 0.0;
varying vec3 yn;
varying vec3 dn;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	yn = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float k = floor(UV.x);
	float u = abs(fract(UV.x) - 0.5) * 0.2;
	float b = 0.016 + 0.070 * UV.y;      // kenar baştan yumuşak, aşağıda tüyleşir: cetvelle çizilmiş şerit değil
	float a = (1.0 - smoothstep(-b, b, u - 0.044)) * (1.0 - smoothstep(0.070, 0.100, u)) * (0.16 + 0.84 * pow(1.0 - UV.y, 1.7)) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float hh = h2(vec2(k, sira * 7.0 + 3.7));      // yerdeki izle aynı delikler tıkalı (delik_pay)
	a *= hh < 0.17 ? 0.06 : 0.62 + 0.38 * hh;
	a *= 1.0 - smoothstep(1.35, 2.05, abs(UV.x * 0.2 - 0.15));      // yan duvara ve sağ sütuna tek tük bant düşmesin: demet ortada toplanır
	a *= 0.62 + 0.55 * gur(vec2(dn.x * 2.3 + TIME * 0.05, dn.y * 2.6 - TIME * 0.03 + dn.z));      // havadaki toz: ışık yer yer yoğun
	a *= smoothstep(0.35, 1.3, length(yn));
	ALBEDO = renk;
	ALPHA = a * guc;
}"""


const KOD_HAVA := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(1.0, 0.75, 0.45);
uniform float guc = 0.1;
uniform float koni = 0.0;      // 1: lamba konisi (UV.y: 0 tepe, 1 dip), 0: yuvarlak pus
varying vec3 yn;
void vertex() { yn = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a;
	if (koni > 0.5) {
		float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
		a = pow(k, 1.6) * pow(1.0 - UV.y, 1.5) * smoothstep(0.0, 0.05, UV.y);
	} else {
		vec2 u = UV * 2.0 - 1.0;
		a = pow(max(1.0 - dot(u, u), 0.0), 2.0);
	}
	a *= smoothstep(0.3, 1.2, length(yn));
	ALBEDO = renk;
	ALPHA = a * guc;
}"""


## Dış halkayı taşıyan ark: üstte elektrotla, altta göbekle halka arasındaki iki santimlik boşlukta titreyen kıvılcım demeti
const KOD_ARK := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 u = (UV - 0.5) * vec2(0.30, 0.17);
	float a = 0.0;
	float dik = 1.0 - smoothstep(0.018, 0.040, abs(u.y));
	for (int i = 0; i < 4; i++) {
		float t = floor(TIME * (9.0 + float(i) * 2.3) + float(i) * 5.0);
		float x = (h1(t + float(i) * 17.0) - 0.5) * 0.085 + (h1(t * 1.7 + floor(u.y * 190.0)) - 0.5) * 0.010;
		a += (1.0 - smoothstep(0.0008, 0.0042, abs(u.x - x))) * dik * (0.5 + 0.5 * h1(t + 3.0));
	}
	float d = length(u * vec2(0.62, 1.0));
	ALBEDO = vec3(0.75, 1.0, 0.95) * a * 0.9 + vec3(0.18, 0.95, 0.80) * pow(max(1.0 - d / 0.085, 0.0), 2.0) * 0.55;
}"""


static func _ark(zm: Node3D) -> void:
	var sh := Shader.new()
	sh.code = KOD_ARK
	for y: float in [2.409, 0.172]:
		var q := QuadMesh.new()
		q.size = Vector2(0.30, 0.17)
		var m := ShaderMaterial.new()
		m.shader = sh
		var mi := MeshInstance3D.new()
		mi.name = "Ark"
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(0, y, 0.045)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("model", true)
		mi.set_meta("no_audit", true)
		zm.add_child(mi)


## Havadaki ışık: tezgâh lambasının altında ince tozlu koni, halkaların arkasında turkuaz pus (siluet duvardan ayrılır)
static func _havada(g: Garage) -> void:
	var sh := Shader.new()
	sh.code = KOD_HAVA
	var k := CylinderMesh.new()
	k.top_radius = 0.17
	k.bottom_radius = 0.74
	k.height = 1.02
	k.radial_segments = 40
	k.rings = 1
	k.cap_top = false
	k.cap_bottom = false
	var c := _hava(g, sh, k, Vector3(-3.20, 1.965 - 0.51, -0.36), Color("ffc27a"), 0.115, 1.0)
	c.name = "LambaKonisi"
	for h: Array in [[Vector3(3.05, 2.482, 0.45), 0.13, 0.58, 1.05, 0.060], [Vector3(-2.40, 2.255, 2.745), 0.08, 0.30, 0.55, 0.075]]:      # apliklerin ağzından inen kısa koni
		var a := k.duplicate() as CylinderMesh
		a.top_radius = h[1]
		a.bottom_radius = h[2]
		a.height = h[3]
		_hava(g, sh, a, h[0] - Vector3(0, float(h[3]) * 0.5, 0), Color("ffc27a"), h[4], 1.0).name = "AplikKonisi"
	var zm := g.get_node_or_null("Zamanator") as Node3D
	if zm:
		_ark(zm)
		var q := QuadMesh.new()
		q.size = Vector2(3.4, 3.0)
		_hava(zm, sh, q, Vector3(0, 1.35, -0.75), Color("4fd8c4"), 0.085, 0.0).name = "MakinePusu"
		for sx: float in [-1.0, 1.0]:      # cam tüplerin çevresindeki hale: tüp düz beyaz çubuk değil, ışık kaynağı
			var t := QuadMesh.new()
			t.size = Vector2(0.42, 1.36)
			_hava(zm, sh, t, Vector3(sx * 1.16, 1.35, -0.055), Color("5fe6d0"), 0.34, 0.0).name = "TupHalesi"
	var tq := QuadMesh.new()
	tq.size = Vector2(2.1, 0.86)
	_hava(g, sh, tq, Vector3(2.75, 2.75, -2.915), Color("6fe0c4"), 0.10, 0.0).name = "TabelaHalesi"
	if not g.outside:
		_huzme(g)
	# Duvar lambalarının camı çevresine ışık taşırır (düz krem disk gibi duruyordu)
	for h: Array in [[Vector3(3.05, 2.470, 0.45), -90.0, 0.70, 0.80], [Vector3(-2.40, 2.235, 2.74), 180.0, 0.60, 0.90], [Vector3(-2.665, 0.43, 2.90), 180.0, 0.40, 0.55]]:
		var hq := QuadMesh.new()
		hq.size = Vector2.ONE * float(h[2])
		var hm := _hava(g, sh, hq, h[0], Color("ffb45e"), float(h[3]) * 0.5, 0.0)
		hm.name = "LambaHalesi"
		hm.rotation_degrees.y = h[1]


## Kapalı kepengin delikli lamalarından içeri süzülen sokak ışığı: her sıra için lambadan yere inen ince bir ışık perdesi
static func _huzme(g: Garage) -> void:
	var sh := Shader.new()
	sh.code = KOD_HUZME
	var z := Garage.D / 2 - 0.045
	for r in 3:
		var y := 1.54375 + (r + 0.5) * 0.08625
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 25:
			var x := lerpf(-2.1, 2.1, i / 24.0)
			var a := Vector3(x, y, z)
			var d := (a - SOKAK_L).normalized()
			st.set_uv(Vector2(x / 0.2 + (0.5 if r % 2 == 1 else 0.0), 0.0))
			st.add_vertex(a)
			st.set_uv(Vector2(x / 0.2 + (0.5 if r % 2 == 1 else 0.0), 1.0))
			st.add_vertex(a + d * (y - 0.02) / -d.y)
		var mi := _hava(g, sh, st.commit(), Vector3.ZERO, Color("ff9a48"), HUZME, 0.0)
		mi.name = "SokakHuzmesi%d" % r
		(mi.material_override as ShaderMaterial).set_shader_parameter("sira", float(r))


static func _hava(ust: Node3D, sh: Shader, ag: Mesh, yer: Vector3, renk: Color, guc: float, koni: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("guc", guc)
	m.set_shader_parameter("koni", koni)
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.material_override = m
	mi.position = yer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi

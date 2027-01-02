extends RefCounted
## ASCI 44: Büro koridoru ve odaları, yenilenen Nihat odasının dilinde. Koridorun kutu duvarları, düz floresanları, levha
## kostümleri ve beyaz karton yığınları yerine: duvar kâğıdı + oymalı petrol yeşili lambri + ceviz pervaz (hepsi tek
## gölgelendirici, lamba havuzlu ve köşesi gölgeli), sütlü cam küre lambalar, askıda gerçek kıyafetler, dosya yığınları.
## Çarpışmalar ve etkileşimler aynen kalır. Kapatma: CEVRE3D=0.
## class_name YOK: preload ile kullanılır.

const Ofis := preload("res://scripts/level/ofis.gd")
const DESEN := "res://assets/art/desen/buro_damask.png"
## İç sınırlar (x0, z0, x1, z1), lamba (x, y, z, güç), üst renk, lambri rengi. İlki koridor (lambaları sıralı).
const ODA := [
	[Vector4(-2.0, -84.0, 2.0, 0.0), Vector4(0, 2.86, 0, 1.0), Color("dccba0"), Color("2f6f69"), Color("ffe0b8")],
	[Vector4(2.0, -7.1, 7.0, -2.3), Vector4(4.5, 2.6, -4.6, 1.5), Color("e6cfa4"), Color("8a4a2c"), Color("ffc88a")],      # çay
	[Vector4(-8.5, -11.4, -2.0, -3.6), Vector4(-5.3, 2.9, -7.5, 1.9), Color("d9c79c"), Color("335a80"), Color("ffcf94")],    # bekleme
	[Vector4(2.0, -24.4, 9.0, -17.9), Vector4(5.7, 2.6, -21.2, 1.8), Color("cfc3a2"), Color("6a5234"), Color("ffdca4")],    # kayıp eşya
	[Vector4(-11.0, -24.0, -2.0, -13.0), Vector4(-6.5, 2.9, -18.0, 1.9), Color("a9b6ae"), Color("2c4148"), Color("d6e8f2")],   # arşiv
	[Vector4(-4.2, -31.2, -2.0, -27.3), Vector4(-3.2, 2.9, -29.25, 0.8), Color("d9c79c"), Color("7a3a34"), Color("ffe0b8")], # şikâyet
	[Vector4(2.0, -17.5, 6.4, -10.5), Vector4(4.0, 2.86, -14.0, 1.35), Color("cfc09a"), Color("3c5a40"), Color("ffdcae")],    # depo
	[Vector4(2.0, -28.8, 6.4, -24.6), Vector4(4.0, 2.86, -26.2, 0.85), Color("d6c8a4"), Color("2f6f69"), Color("ffe0b8")],    # başdenetçi
]

const KOD := """shader_type spatial;
render_mode ambient_light_disabled, diffuse_burley, specular_disabled;
uniform sampler2D kagit : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D karo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ofset;
uniform int tur = 0;                 // 0 duvar, 1 tavan, 2 zemin, 3 kilim
uniform vec3 kilim : source_color = vec3(0.3, 0.05, 0.05);
uniform vec4 oda[8];
uniform vec4 lamba[8];
uniform vec3 ust[8] : source_color;
uniform vec3 alt[8] : source_color;
uniform vec3 isik[8] : source_color;
const float BOY = 3.4;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofset;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float rast(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// kabartma profili: d < 0 içeri. Çerçeve pervazı (dış pah, düz, iç pah): eğim döner
float pah(float d, float a, float b) { return step(a, d) * step(d, b); }

// silme boğumu: a..b arasında yarım yuvarlak; eğim altta aşağı, üstte yukarı bakar
float bogum(float t, float a, float b) { return step(a, t) * step(t, b) * mix(-1.0, 1.0, clamp((t - a) / (b - a), 0.0, 1.0)); }

// fırça izi: boya yönünde uzun, enine ince çizgiler (x enine, y boyuna metre)
float firca(vec2 p) { return texture(kagit, vec2(p.x * 2.9, p.y * 0.13)).g * 0.6 + texture(kagit, vec2(p.x * 7.3 + 0.37, p.y * 0.31)).g * 0.4 - 0.5; }

void fragment() {
	vec3 n = wn;
	vec3 ic = wp + n * 0.06;
	int k = -1;
	for (int i = 0; i < 8; i++) {
		if (ic.x > oda[i].x && ic.x < oda[i].z && ic.z > oda[i].y && ic.z < oda[i].w && k < 0) { k = i; }
	}
	if (k < 0) { k = 0; }
	vec4 o = oda[k];
	vec3 renk;
	vec3 nn = n;
	float parlak = 0.06;
	float golge = 1.0;
	bool xe = abs(n.x) > abs(n.z);
	float u = xe ? wp.z : wp.x;
	vec3 tg = xe ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float y = wp.y;
	float fy = fwidth(y);
	float fu = fwidth(u);
	float uz = max(fy, fu);
	if (tur == 0) {
		vec4 kg = texture(kagit, vec2(u / 0.48, -y / 0.80));
		float gr = texture(kagit, vec2(u, y) * 0.23).g;
		if (y > BOY - 0.17) {                                  // alçı kartonpiyer
			float t = (y - (BOY - 0.17)) / 0.17;
			renk = vec3(0.80, 0.72, 0.55);
			nn = normalize(n - vec3(0.0, cos(t * 9.4) * 0.8, 0.0));
			golge = 0.75 + 0.25 * smoothstep(0.0, 0.25, t);
		} else if (y > 1.10) {                                 // duvar kâğıdı
			renk = ust[k] * mix(vec3(1.0), vec3(0.70, 0.58, 0.46), kg.r * 0.72);
			// iri desenin arasında yarım ölçekli soluk ikinci desen ve ince dikey dokuma: duvar yakından boş kalmasın
			float kg2 = texture(kagit, vec2(u / 0.24 + 0.25, -y / 0.40 + 0.25)).r * (1.0 - kg.r);
			renk *= 1.0 - 0.13 * kg2;
			renk *= 1.0 + 0.030 * sin(u * 1570.0) * clamp(0.0012 / max(fu, 0.00001) - 0.3, 0.0, 1.0);
			renk *= 0.88 + 0.22 * gr;
			renk = mix(renk, renk * vec3(0.86, 0.79, 0.66), smoothstep(0.55, 0.85, texture(kagit, vec2(u, y) * 0.071 + 0.4).g) * 0.35);      // yılların sarısı
			nn = normalize(n + vec3(0.0, -dFdy(kg.r) / max(fy, 0.0001) * 0.0006, 0.0));
			parlak = 0.05 + 0.10 * kg.r;
			float ek = abs(fract(u / 0.48) - 0.5);
			renk *= 1.0 - 0.10 * smoothstep(0.497, 0.4995, ek) * clamp(0.003 / max(fu, 0.0001), 0.0, 1.0);      // kâğıt eki
			golge = 1.0 - 0.34 * exp(-(y - 1.10) / 0.022);
			golge *= 1.0 - 0.32 * smoothstep(BOY - 0.26, BOY - 0.17, y);
		} else if (y > 1.00) {                                 // ceviz çıta: üstte ışık tutan tabla, iri yuvarlak, oluk, ince boğum
			float t = (y - 1.00) / 0.10;
			float dm = texture(kagit, vec2(u * 0.35, y * 6.0)).g * 0.6 + texture(kagit, vec2(u * 0.9 + 0.3, y * 17.0)).g * 0.4;
			renk = mix(vec3(0.20, 0.098, 0.048), vec3(0.44, 0.235, 0.118), smoothstep(0.25, 0.75, dm));
			float g = clamp(0.010 / max(fy, 0.0001), 0.0, 1.0);
			float eg = bogum(t, 0.05, 0.24) * 1.1 + bogum(t, 0.32, 0.78) * 1.25 + step(0.86, t) * 1.5;
			nn = normalize(n + vec3(0.0, mix(0.35, eg, g), 0.0));
			float oluk = max(exp(-abs(t - 0.28) / 0.030), max(exp(-abs(t - 0.82) / 0.028), exp(-t / 0.035)));
			renk *= 1.0 - 0.62 * oluk * g;
			renk *= 1.0 + 0.45 * smoothstep(0.90, 0.95, t);
			parlak = 0.85;
		} else if (y > 0.15) {                                 // lambri: çerçeveli pano
			float P = 0.84;
			float pu = (fract(u / P) - 0.5) * P;
			vec2 q = abs(vec2(pu, y - 0.575)) - vec2(P * 0.5 - 0.10, 0.315);
			float d = max(q.x, q.y);
			vec2 yon = q.x > q.y ? vec2(sign(pu), 0.0) : vec2(0.0, sign(y - 0.575));
			float e = pah(d, -0.012, 0.0) - pah(d, 0.0, 0.012) * 0.9 - pah(d, -0.052, -0.038) * 0.8 + pah(d, -0.020, -0.012) * 0.4;
			e *= clamp(0.012 / max(uz, 0.0001), 0.0, 1.0);
			// yağlıboya: göbek ve dik kayıtlar dikine, yatay kayıtlar enine fırçalanmış; yarı parlak
			bool enine = q.y > 0.0 && q.y > q.x;
			float fi = firca(enine ? vec2(y, u) : vec2(u, y));
			float yk = clamp(0.004 / max(uz, 0.0001), 0.0, 1.0);
			nn = normalize(n + (tg * yon.x + vec3(0.0, yon.y, 0.0)) * e * 1.5 + (enine ? vec3(0.0, 1.0, 0.0) : tg) * fi * 0.34 * yk);
			renk = alt[k] * 1.42 * (0.86 + 0.24 * gr) * (1.0 + fi * 0.42 * yk);
			renk *= 1.0 - 0.45 * exp(-abs(d - 0.013) / 0.010) * clamp(0.010 / max(uz, 0.0001), 0.0, 1.0);
			renk *= 1.0 - 0.30 * exp(-abs(d + 0.053) / 0.006) * clamp(0.008 / max(uz, 0.0001), 0.0, 1.0);
			renk = mix(renk, renk * 1.25 + vec3(0.01), smoothstep(0.55, 0.9, gr) * 0.25);
			renk = mix(renk, vec3(0.13, 0.12, 0.09), 0.30 * smoothstep(0.0, 0.5, gr - y * 1.1));      // dipte ayakkabı ve paspas izi
			golge = 1.0 - 0.58 * exp(-(1.0 - y) / 0.026) - 0.20 * exp(-(1.0 - y) / 0.10);      // çıtanın gölgesi
			parlak = 0.62;
		} else {                                               // süpürgelik
			float t = y / 0.15;
			renk = vec3(0.235, 0.118, 0.060) * (0.75 + 0.5 * texture(kagit, vec2(u * 0.35, y * 5.0)).g);
			nn = normalize(n + vec3(0.0, smoothstep(0.72, 0.95, t) * 1.3, 0.0));
			golge = 0.55 + 0.45 * smoothstep(0.0, 0.35, t);
			parlak = 0.35;
		}
	} else if (tur == 1) {                                      // tavan: sıva, ceviz kiriş
		float gr = texture(kagit, wp.xz * 0.19).g;
		renk = vec3(0.70, 0.62, 0.47) * (0.86 + 0.24 * gr);
	} else if (tur == 2) {
		float gr = texture(kagit, wp.xz * 0.27).g;
		if (k == 0 || k == 1) {
			renk = texture(karo, wp.xz * 0.5).rgb * vec3(0.98, 0.90, 0.76) * (0.80 + 0.32 * gr);
			parlak = 0.85;
		} else {                                                // balıksırtı parke
			vec2 p = wp.xz * 1.9;
			vec2 r = vec2(p.x + p.y, p.x - p.y) * 0.7071;
			float s = floor(r.x) + floor(r.y);
			bool yan = mod(s, 2.0) < 0.5;
			vec2 q = yan ? r : r.yx;
			float tah = floor(fract(q.y) * 4.0);
			float h = rast(vec2(floor(q.x) + tah * 7.0, floor(q.y) * 3.0 + (yan ? 0.0 : 50.0)));
			float ds = texture(kagit, vec2(q.x * 0.35 + h * 3.0, q.y * 2.4)).g;
			renk = mix(vec3(0.165, 0.080, 0.038), vec3(0.30, 0.160, 0.075), h * 0.65 + ds * 0.35);
			float a = min(abs(fract(fract(q.y) * 4.0) - 0.0), 1.0 - fract(fract(q.y) * 4.0));
			float fw = max(fwidth(p.x), fwidth(p.y)) * 4.0;
			renk *= 1.0 - 0.45 * (1.0 - smoothstep(0.02, 0.06 + fw, a)) * clamp(0.25 / max(fw, 0.0001), 0.0, 1.0);
			renk *= 0.85 + 0.3 * gr;
			parlak = 0.55;
		}
	} else {                                                    // kilim yolluk
		float gr = texture(kagit, wp.xz * vec2(1.6, 1.1)).g;
		renk = kilim * (0.75 + 0.5 * gr);
		float des = texture(kagit, vec2(wp.x / 0.70 + 0.5, wp.z / 1.16)).r;
		renk = mix(renk, renk * 0.62, des * 0.8);
		parlak = 0.0;
	}
	// köşe gölgesi: duvar dipleri, tavan birleşimi, oda köşeleri
	float kx = min(ic.x - o.x, o.z - ic.x);
	float kz = min(ic.z - o.y, o.w - ic.z);
	float ao = 1.0;
	if (tur == 0) {
		ao *= 1.0 - 0.34 * exp(-max(xe ? kz : kx, 0.0) / 0.30);
		ao *= 1.0 - 0.36 * exp(-y / 0.26);
		ao *= 1.0 - 0.34 * exp(-(BOY - y) / 0.42);
		ao *= 1.0 - 0.30 * exp(-max(xe ? kz : kx, 0.0) / 0.035);      // köşede ince çizgi gölge
	} else {
		ao *= (1.0 - 0.42 * exp(-max(kx, 0.0) / 0.30)) * (1.0 - 0.42 * exp(-max(kz, 0.0) / 0.30));
	}
	// lambalar: koridorda beş metrede bir küre, odalarda tek lamba
	vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 R = reflect(-V, nn);
	float L = 0.0;
	float S = 0.0;
	int adet = k == 0 ? 4 : 2;
	float ilk = floor((-wp.z - 3.0) / 5.0) - 1.0;
	for (int i = 0; i < adet; i++) {
		vec3 lp;
		float g;
		if (i == adet - 1 && k != 0) {                          // kapı ağzından koridorun ışığı girer
			lp = vec3(o.x > 0.0 ? 1.0 : -1.0, 2.4, (o.y + o.w) * 0.5);
			g = 0.35;
		} else if (k == 0) {
			float no = ilk + float(i);
			lp = vec3(0.0, lamba[0].y, -3.0 - 5.0 * no);
			g = (no < -0.5 || no > 16.5) ? 0.0 : (mod(no, 7.0) == 5.0 ? 0.10 : 1.0);
		} else {
			lp = lamba[k].xyz;
			g = lamba[k].w;
		}
		if (tur == 1) { lp.y -= 0.42; }                         // tavanda beyaz leke olmasın, ışık yayılsın
		vec3 dv = lp - wp;
		float m = length(dv);
		dv /= m;
		float dif = max(dot(nn, dv), 0.0);
		L += g * (dif * 0.92 + 0.10) * 2.45 / (1.0 + m * m * 0.62);
		float sp = max(dot(R, dv), 0.0);
		S += g * (pow(sp, 90.0) * 1.3 + pow(sp, 14.0) * 0.16 + (tur == 0 ? pow(sp, 5.0) * 0.07 : 0.0)) * (tur == 2 ? 1.0 : 0.55);
	}
	float fr = 0.25 + 0.75 * pow(1.0 - max(dot(nn, V), 0.0), 3.0);
	vec3 isg = isik[k];
	vec3 taban = mix(vec3(0.17, 0.15, 0.19), isg * 0.2, 0.5);
	vec3 c = renk * (isg * L + taban) * golge * ao + isg * S * fr * parlak * 0.30 * ao;
	ALBEDO = renk * 0.32 * ao;
	ROUGHNESS = 1.0;
	EMISSION = c;
}
"""


static func acik() -> bool:
	return load("res://scripts/level/buro_model.gd").acik() and ResourceLoader.exists(DESEN)


static func _malzeme(b: Node3D, tur: int) -> ShaderMaterial:
	var sh: Shader = b.get_meta("kor_sh") if b.has_meta("kor_sh") else null
	if sh == null:
		sh = Shader.new()
		sh.code = KOD
		b.set_meta("kor_sh", sh)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tur", tur)
	m.set_shader_parameter("ofset", b.global_position if b.is_inside_tree() else b.position)
	m.set_shader_parameter("kagit", load(DESEN))
	var kt: Texture2D = null
	for u: String in ["res://assets/models/g/mekan2/doku/buro_karo_1977_renk.jpg", "res://assets/models/g/mekan2/doku/buro_karo_1977.jpg"]:
		if ResourceLoader.exists(u):
			kt = load(u)
	if kt == null:
		var im := Image.create(2, 2, false, Image.FORMAT_RGB8)
		im.set_pixel(0, 0, Color("c9ba92"))
		im.set_pixel(1, 1, Color("c9ba92"))
		im.set_pixel(1, 0, Color("7e6a4a"))
		im.set_pixel(0, 1, Color("7e6a4a"))
		im.resize(256, 256, Image.INTERPOLATE_NEAREST)
		im.generate_mipmaps()
		kt = ImageTexture.create_from_image(im)
	m.set_shader_parameter("karo", kt)
	var od: Array[Vector4] = []
	var lm: Array[Vector4] = []
	var us := PackedColorArray()
	var al := PackedColorArray()
	var isg := PackedColorArray()
	for o: Array in ODA:
		od.append(o[0])
		lm.append(o[1])
		us.append(o[2])
		al.append(o[3])
		isg.append(o[4])
	m.set_shader_parameter("oda", od)
	m.set_shader_parameter("lamba", lm)
	m.set_shader_parameter("ust", us)
	m.set_shader_parameter("alt", al)
	m.set_shader_parameter("isik", isg)
	return m


static func _odada(p: Vector3) -> bool:
	for o: Array in ODA:
		var q: Vector4 = o[0]
		if p.x > q.x - 0.45 and p.x < q.z + 0.45 and p.z > q.y - 0.45 and p.z < q.w + 0.45:
			return true
	return false


## Koridor + odalar kurulduktan sonra: duran kutu yüzeylerin malzemesi değişir (gövde ve çarpışma aynı)
static func yuzeyler(b: Node3D, dugumler: Array) -> void:
	var mal: Array = [_malzeme(b, 0), _malzeme(b, 1), _malzeme(b, 2), _malzeme(b, 3)]
	for n: Node in dugumler:
		var mi: MeshInstance3D = null
		if n is StaticBody3D and n.get_child_count() > 0:
			mi = n.get_child(0) as MeshInstance3D
		elif n is MeshInstance3D:
			mi = n
		if mi == null or not (mi.mesh is BoxMesh):
			continue
		var p: Vector3 = (n as Node3D).position
		var s: Vector3 = (mi.mesh as BoxMesh).size
		if p.z > 0.05 or not _odada(p) or (p.x < -2.0 and p.z < -32.9 and p.z > -35.1):      # asansör kabini kendi hâlinde
			continue
		var t := -1
		if n is StaticBody3D and absf(p.y + 0.1) < 0.02 and s.y < 0.25:
			t = 2
		elif n is StaticBody3D and p.y > 3.05 and p.y < 3.62 and s.y < 0.25 and minf(s.x, s.z) > 1.5:
			t = 1
		elif n is MeshInstance3D and minf(s.x, s.z) <= 0.05 and maxf(s.x, s.z) > 3.5 and s.y > 0.85 and s.y < 1.15 and absf(p.y - s.y * 0.5) < 0.02:
			mi.visible = false      # odaların düz renk lambri levhası: oymalısını duvar çiziyor
			continue
		elif n is StaticBody3D and s.y > 0.95 and s.y < 1.12 and absf(p.y - s.y * 0.5) < 0.02 and minf(s.x, s.z) > 0.3 and minf(s.x, s.z) < 0.9 and maxf(s.x, s.z) > 2.0:
			t = 0      # tezgâhların yüzü de aynı oymalı lambri
		elif minf(s.x, s.z) >= 0.18 and minf(s.x, s.z) <= 0.42 and p.y + s.y * 0.5 > 3.3 and p.y + s.y * 0.5 < 3.5:
			t = 0
		elif n is MeshInstance3D and s.z > 80.0 and s.x > 1.0:
			t = 3
			(mal[3] as ShaderMaterial).set_shader_parameter("kilim", Color("7c2a28"))
		if t >= 0:
			mi.material_override = mal[t]
			if t == 2 and s.z < 80.0:      # oda zemini duvarın dibine kadar: kenarda boşluk görünmesin
				var ek := MeshInstance3D.new()
				var eb := BoxMesh.new()
				eb.size = Vector3(s.x + 0.6, s.y, s.z + 0.6)
				ek.mesh = eb
				ek.position = Vector3(0, -0.004, 0)
				ek.material_override = mal[2]
				ek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(ek)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Koridorun ceviz kirişleri ve sütlü cam küre lambaları (düz floresan kutuları yerine)
static func lambalar(b: Node3D, yerler: Array) -> void:
	var o := Ofis.new()
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color("fff1d2")
	cam.emission_enabled = true
	cam.emission = Color("ffdca0")
	cam.emission_energy_multiplier = 1.25
	var son := cam.duplicate() as StandardMaterial3D
	son.emission_energy_multiplier = 0.16
	for y: Array in yerler:      # [Vector3 (tavan noktası), yanık mı]
		var p: Vector3 = y[0]
		var k := Vector3(p.x, 2.86, p.z)
		var pr := Color("a9803a")
		o.torna(Transform3D(Basis(), Vector3(p.x, 3.37, p.z)), [[0.0, -0.036], [0.03, -0.035], [0.08, -0.005], [0.085, 0.03], [0.0, 0.03]], pr, 16, "parlak")
		o.boru(Vector3(p.x, 3.36, p.z), Vector3(p.x, 3.05, p.z), 0.011, pr, "parlak", 8)
		o.torna(Transform3D(Basis(), Vector3(p.x, 3.005, p.z)), [[0.0, -0.02], [0.092, -0.02], [0.085, 0.0], [0.035, 0.05], [0.0, 0.055]], pr, 18, "parlak")
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.155
		sm.height = 0.29
		sm.radial_segments = 24
		sm.rings = 12
		mi.mesh = sm
		mi.material_override = cam if y[1] else son
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = k
		b.add_child(mi)
	o.kur(b)


static func kirisler(b: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	var c := Color("4a2c1c")
	for i in 17:
		var z := -0.5 - 5.0 * i
		o.kutu(Transform3D(Basis(), Vector3(0, 3.33, z)), Vector3(4.0, 0.15, 0.17), 0.018, c)
		for sx: float in [-1.0, 1.0]:      # duvardaki konsol
			o.kutu(Transform3D(Basis(), Vector3(sx * 1.94, 3.18, z)), Vector3(0.12, 0.17, 0.13), 0.02, c)
	o.kur(b)


## Yıllı kapıların kanadı: düz levha yerine pervaz ve iki oymalı pano (iki yüzde); kök: menteşe düğümü, kanat -z'ye uzanır
static func kapi(k: Node3D, renk: Color) -> void:
	var o := Ofis.new()
	var r := renk.lightened(0.05)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.027
		for z: float in [-0.055, -0.945]:
			o.kutu(Transform3D(Basis(), Vector3(x, 1.1, z)), Vector3(0.022, 2.19, 0.105), 0.008, r)
		for y: Array in [[0.12, 0.22], [1.02, 0.15], [1.40, 0.07], [2.11, 0.15]]:
			o.kutu(Transform3D(Basis(), Vector3(x, y[0], -0.5)), Vector3(0.022, y[1], 0.80), 0.008, r)
		for z: float in [-0.305, -0.695]:
			o.kutu(Transform3D(Basis(), Vector3(x, 0.585, z)), Vector3(0.020, 0.60, 0.27), 0.009, r.lightened(0.04))
		o.kutu(Transform3D(Basis(), Vector3(x, 0.585, -0.5)), Vector3(0.022, 0.72, 0.075), 0.008, r)
		o.torna(Transform3D(Basis(Vector3.FORWARD, sx * PI * 0.5), Vector3(sx * 0.038, 1.05, -0.89)), _yumusak([[0.0, 0.0], [0.031, 0.0], [0.030, 0.004], [0.014, 0.010], [0.011, 0.020], [0.013, 0.030], [0.023, 0.037], [0.029, 0.047], [0.029, 0.057], [0.022, 0.066], [0.010, 0.071], [0.0, 0.072]]), Color("b08a44"), 36, "parlak")
	o.kur(k)


## Askıda kıyafet: omuzdan inen, eteğe doğru kıvrımı artan gövde + iki kol + yaka, önü düğmeli; köşe rengiyle tek ağ
static func kiyafetler(b: Node3D, liste: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := Ofis.new()
	for g: Dictionary in liste:
		_giysi(st, g, o)
		var p: Vector3 = g.yer
		var yon := Basis(Vector3.UP, g.yaw)
		var ah := Color("7a5a38")
		o.boru(p + yon * Vector3(-0.17, -0.055, 0), p + yon * Vector3(0, 0.0, 0), 0.010, ah)
		o.boru(p + yon * Vector3(0.17, -0.055, 0), p + yon * Vector3(0, 0.0, 0), 0.010, ah)
		o.boru(p, p + Vector3(0, 0.065, 0), 0.004, Color("b8b4aa"), "parlak", 6)
		o.boru(p + Vector3(0, 0.065, 0), p + Vector3(0.022, 0.085, 0), 0.004, Color("b8b4aa"), "parlak", 6)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kiyafetler"
	mi.mesh = st.commit()
	mi.material_override = _kumas_mal()
	b.add_child(mi)
	o.kur(b)


## Askıdaki kumaş: dimi dokuma, iplik oynaması, kenarda hafif hav (düz renk plastik gibi duruyordu)
static var _kumas: ShaderMaterial
static func _kumas_mal() -> ShaderMaterial:
	if _kumas != null:
		return _kumas
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 op; varying vec3 on;
float h3(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float g3(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(i), h3(i + vec2(1, 0)), f.x), mix(h3(i + vec2(0, 1)), h3(i + vec2(1, 1)), f.x), f.y); }
void vertex() { op = VERTEX; on = NORMAL; }
void fragment() {
	vec2 q = abs(on.x) > abs(on.z) ? op.zy : op.xy;
	float uz = clamp(1.0 - length(fwidth(q)) * 260.0, 0.0, 1.0);      // uzakta iplik titremesin
	float dimi = sin((q.x + q.y) * 1500.0) * 0.5 + 0.5;
	float ip = g3(q * vec2(420.0, 60.0)) * 0.5 + g3(q * vec2(60.0, 420.0)) * 0.5;
	float leke = g3(q * 9.0) * 0.6 + g3(q * 23.0) * 0.4;
	vec3 c = pow(COLOR.rgb, vec3(1.22));      // sRGB çevrimi bu çizicide fazlaydı: renkler kararıyordu
	c *= mix(1.0, 0.80 + 0.26 * dimi, uz) * (0.84 + 0.30 * ip) * (0.90 + 0.18 * leke);
	float ken = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	c = mix(c, c * 1.5 + 0.02, ken * 0.55);
	if (!FRONT_FACING) c *= 0.35;
	ALBEDO = c; ROUGHNESS = 0.96; SPECULAR = 0.16;
}
"""
	_kumas = ShaderMaterial.new()
	_kumas.shader = sh
	return _kumas


static func _giysi(st: SurfaceTool, g: Dictionary, o: Ofis = null) -> void:
	var renk: Color = g.renk
	var sus: Color = g.get("sus", renk.darkened(0.35))
	var boy: float = g.get("boy", 1.05)
	var faz: float = g.get("faz", 0.0)
	var xf := Transform3D(Basis(Vector3.UP, g.yaw), g.yer)
	var kusak: bool = g.has("kusak")
	var etek: float = g.get("etek", 0.25)
	var N := 48
	var M := 32
	var hal := func(t: float, a: float) -> Vector3:
		var y := -t * boy
		var om := smoothstep(0.0, 0.10, t)
		var en := lerpf(0.055, 0.205, om)
		var de := lerpf(0.05, 0.085, om)
		en = lerpf(en, 0.165 if kusak else 0.19, smoothstep(0.12, 0.40, t))
		en = lerpf(en, etek, smoothstep(0.42, 1.0, t))
		de = lerpf(de, 0.075 if kusak else 0.10, smoothstep(0.12, 0.40, t))
		de = lerpf(de, 0.13, smoothstep(0.42, 1.0, t))
		var kv := smoothstep(0.30, 1.0, t)
		var f := 1.0 + kv * (0.13 * sin(a * 7.0 + faz) + 0.07 * sin(a * 11.0 + faz * 2.3 + t * 3.0)) + 0.02 * sin(a * 4.0 + t * 14.0 + faz)
		y += om * 0.0 - (1.0 - om) * 0.0 - absf(cos(a)) * 0.045 * om * (1.0 - smoothstep(0.1, 0.3, t))
		return Vector3(cos(a) * en * f, y, sin(a) * de * f)
	for i in M:
		for j in N:
			var q := [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]
			for r: Array in q:
				var t := pow((float(i) + 0.5) / M, 1.25)      # renk yüzün ortasından: şerit ve kuşak kenarı keskin (köşe rengi yayılıyordu)
				var a := TAU * (float(j) + 0.5) / N
				var c := renk
				var on := absf(wrapf(a - PI * 0.5, -PI, PI))      # +z ön
				if t > 0.965 or (on < 0.10 and g.get("on", true)) or (t < 0.05):
					c = sus
				if kusak and t > 0.40 and t < 0.49:
					c = g.kusak
				if g.has("cizgi") and int(floor(a / TAU * 20.0)) % 4 == 0:
					c = g.cizgi
				t = pow(float(r[0]) / M, 1.25)
				a = TAU * float(r[1]) / N
				c = c.darkened(0.42 * smoothstep(0.3, 1.0, t) * (0.5 - 0.5 * sin(a * 7.0 + faz)))      # kıvrım dibi
				st.set_color(c)
				st.add_vertex(xf * (hal.call(t, a) as Vector3))
	if o != null and g.get("on", true):      # önde bir sıra düğme; yakada dikişli iki kapak
		for k in 6:
			var dt := 0.075 + k * 0.058
			var dp: Vector3 = hal.call(dt, PI * 0.5)
			o.torna(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), dp + Vector3(0, 0, -0.001)), [[0.0085, 0.0], [0.0090, 0.003], [0.0060, 0.0055], [0.0, 0.0050]], Color("c9a24a") if sus.get_luminance() > 0.35 else sus.lightened(0.45), 12, "parlak")
		for sx: float in [-1.0, 1.0]:
			var yk: Vector3 = hal.call(0.045, PI * 0.5 - sx * 0.55)
			o.kutu(xf * Transform3D(Basis.from_euler(Vector3(0.55, sx * 0.5, sx * 0.55)), yk + Vector3(0, -0.012, 0.010)), Vector3(0.062, 0.050, 0.005), 0.0022, sus)
	for sx: float in [-1.0, 1.0]:      # kollar
		var kb: float = g.get("kol", 0.56)
		var K := 12
		for i in K:
			for j in 12:
				for r: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
					var t := float(r[0]) / K
					var a := TAU * float(r[1]) / 12.0
					var bas := smoothstep(0.0, 0.16, t)      # omuzda dikişe daralır: kol ağzı açık boru gibi durmasın
					var rr := lerpf(0.052, float(g.get("agiz", 0.062)), t) * (1.0 + 0.10 * sin(t * 17.0 + a * 2.0 + faz)) * lerpf(0.10, 1.0, sqrt(bas))
					var orta := Vector3(sx * lerpf(0.150, 0.190 + 0.045 * sin(t * 1.6), sqrt(bas)), -0.062 - t * kb, 0.012 * sin(t * 4.0 + faz) + 0.03 * t)
					st.set_color(sus if i >= K - 1 else renk.darkened(0.10 + 0.12 * t))
					st.add_vertex(xf * (orta + Vector3(cos(a) * rr * 0.9, sin(a) * rr * 0.25 * (1.0 - t), sin(a) * rr)))


## Dosya yığını: karton kapaklar arasında taşan kâğıtlar, arada kurdeleli deste; hepsi hafif kaymış
static func dosyalar(b: Node3D, liste: Array) -> void:
	var o := Ofis.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kart := [Color("b98a48"), Color("8a4a3a"), Color("4f6f74"), Color("c9a868"), Color("6a7a52"), Color("a5683c"), Color("7a3530")]
	for y: Array in liste:      # [taban, yükseklik, en, der, tohum]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(y[4]) * 7919 + 13
		var p: Vector3 = y[0]
		var h := 0.0
		var kay := Vector2.ZERO
		while h < float(y[1]):
			var k := rng.randf_range(0.016, 0.05)
			kay = (kay + Vector2(rng.randf_range(-0.014, 0.014), rng.randf_range(-0.014, 0.014))).limit_length(0.05)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.16, 0.16)), p + Vector3(kay.x, h, kay.y))
			var e := float(y[2]) * rng.randf_range(0.9, 1.05)
			var d := float(y[3]) * rng.randf_range(0.9, 1.05)
			var c: Color = kart[rng.randi() % kart.size()].darkened(rng.randf() * 0.2)
			var kg := Color("e9dfc3").darkened(rng.randf() * 0.16)
			_kut(st, xf.translated_local(Vector3(0, 0.0015, 0)), Vector3(e, 0.003, d), c)
			var a := rng.randi_range(2, 3)
			for i in a:      # taşan kâğıt demetleri
				var ka := (k - 0.006) / a
				var ky := xf * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), Vector3(rng.randf_range(-0.008, 0.012), 0.003 + ka * (i + 0.5), rng.randf_range(-0.006, 0.010)))
				_kut(st, ky, Vector3(e * 0.955, ka * 0.96, d * 0.955), kg.darkened(0.06 * (i % 2)))
			_kut(st, xf.translated_local(Vector3(0, k - 0.0015, 0)), Vector3(e, 0.003, d), c.lightened(0.05))
			if rng.randf() < 0.28:      # etiket ya da kurdele
				_kut(st, xf.translated_local(Vector3(0, k * 0.5, d * 0.5 + 0.002)), Vector3(0.018, k + 0.004, 0.003), Color("a8242a"))
				_kut(st, xf.translated_local(Vector3(0, k + 0.001, 0)), Vector3(0.018, 0.002, d + 0.004), Color("a8242a"))
			elif rng.randf() < 0.5:
				_kut(st, xf.translated_local(Vector3(rng.randf_range(-0.08, 0.08), k * 0.5, d * 0.5 + 0.001)), Vector3(0.07, minf(k * 0.7, 0.022), 0.002), Color("f3ecd6"))
			h += k
		# tepede yana kaymış iki kâğıt
		for i in 2:
			o.kagit(p + Vector3(kay.x + rng.randf_range(-0.03, 0.03), h + 0.002 + i * 0.002, kay.y + rng.randf_range(-0.03, 0.03)), rng.randf_range(-0.5, 0.5), Color("efe6cc"))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Dosyalar"
	mi.set_meta("birlesik", true)
	mi.mesh = st.commit()
	mi.material_override = Ofis.malzeme("mat")
	b.add_child(mi)
	o.kur(b)


static func _kut(st: SurfaceTool, xf: Transform3D, boy: Vector3, renk: Color) -> void:
	var h := boy * 0.5
	for e in 3:
		var u := (e + 1) % 3
		var v := (e + 2) % 3
		for yon: float in [-1.0, 1.0]:
			var k: Array[Vector3] = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[e] = h[e] * yon
				p[u] = h[u] * q.x
				p[v] = h[v] * q.y
				k.append(xf * p)
			for i: int in ([0, 2, 1, 0, 3, 2] if yon > 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_smooth_group(-1)
				st.set_color(renk)
				st.add_vertex(k[i])


## Dört çekmeceli sac evrak dolabı (düz gri kutu yerine): etiketli, pirinç kulplu
static func evrak_dolabi(b: Node3D, p: Vector3, yaw: float, renk := Color("5f6d64")) -> void:
	var o := Ofis.new()
	var x := Transform3D(Basis(Vector3.UP, yaw), p)
	o.kutu(x * Transform3D(Basis(), Vector3(0, 0.70, 0)), Vector3(0.56, 1.36, 0.58), 0.012, renk)
	o.kutu(x * Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(0.50, 0.04, 0.52), 0.004, renk.darkened(0.5))
	for i in 4:
		var y := 0.215 + i * 0.325
		var one := 0.045 if i == 2 else 0.0      # biri aralık kalmış
		o.kutu(x * Transform3D(Basis(), Vector3(0, y, 0.285 + one * 0.5)), Vector3(0.50, 0.30, 0.03 + one), 0.010, renk.lightened(0.07))
		o.kutu(x * Transform3D(Basis(), Vector3(0, y + 0.05, 0.305 + one)), Vector3(0.13, 0.055, 0.008), 0.003, Color("a9803a"), "parlak")
		o.kutu(x * Transform3D(Basis(), Vector3(0, y + 0.05, 0.3095 + one)), Vector3(0.108, 0.036, 0.003), 0.001, Color("efe6cc"))
		o.boru(x * Vector3(-0.07, y - 0.035, 0.325 + one), x * Vector3(0.07, y - 0.035, 0.325 + one), 0.008, Color("b08a44"), "parlak")
		for sx: float in [-0.07, 0.07]:
			o.boru(x * Vector3(sx, y - 0.035, 0.295 + one), x * Vector3(sx, y - 0.035, 0.325 + one), 0.007, Color("b08a44"), "parlak")
	o.kur(b)


## Çevirme kesitini yumuşatır (Catmull-Rom, aralık başına 3 ara nokta)
static func _yumusak(l: Array) -> Array:
	var c: Array = [l[0]]
	for i in l.size() - 1:
		var q: Array = []
		for k in [i - 1, i, i + 1, i + 2]:
			var e: Array = l[clampi(k, 0, l.size() - 1)]
			q.append(Vector2(e[0], e[1]))
		for a in range(1, 5):
			var v := (q[1] as Vector2).cubic_interpolate(q[2], q[0], q[3], a / 4.0)
			c.append([maxf(v.x, 0.0), v.y])
	return c


## Bakır çaydanlık + üstünde demlik (eskiden iki koniydi)
static func caydanlik(b: Node3D, p: Vector3, bk := Color("c0703c"), olcek := 1.0, yaw := 0.0) -> void:
	var o := Ofis.new()
	var x := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * olcek), p)
	var kl := Color("2b2320")
	o.torna(x, _yumusak([[0.0, 0.0], [0.125, 0.002], [0.150, 0.03], [0.156, 0.075], [0.140, 0.125], [0.100, 0.165], [0.074, 0.176], [0.074, 0.186], [0.0, 0.187]]), bk, 40, "metal")
	o.torna(x, [[0.0, 0.186], [0.060, 0.188], [0.088, 0.215], [0.092, 0.250], [0.078, 0.290], [0.050, 0.316], [0.052, 0.322], [0.030, 0.336], [0.009, 0.342], [0.008, 0.352], [0.015, 0.362], [0.010, 0.374], [0.0, 0.376]], bk.lightened(0.08), 24, "metal")
	for q: Array in [[0.135, 0.085, 0.235, 0.185, 0.020], [0.080, 0.235, 0.150, 0.305, 0.012]]:      # ağızlar
		var a := x * Vector3(0, q[1], q[0])
		var c := x * Vector3(0, q[3], q[2])
		o.boru(a, a.lerp(c, 0.55) + Vector3(0, -0.012, 0.012), q[4], bk, "metal", 10)
		o.boru(a.lerp(c, 0.55) + Vector3(0, -0.012, 0.012), c, float(q[4]) * 0.72, bk, "metal", 10)
	for q: Array in [[0.105, 0.072, 0.075, 0.0], [0.078, 0.255, 0.050, 0.0]]:      # kulplar: yay
		var once := Vector3.ZERO
		for i in 9:
			var t := -1.15 + 2.3 * i / 8.0
			var n := x * Vector3(0, float(q[1]) + sin(t) * float(q[2]), -float(q[0]) - cos(t) * float(q[2]) * 0.95)
			if i > 0:
				o.boru(once, n, 0.0085, kl if i > 2 and i < 7 else bk, "parlak" if i > 2 and i < 7 else "metal", 8)
			once = n
	o.kur(b)


## Katlanmış erkek yeleği (önü yukarıda, yakası -z'de, 34 x 27 cm): çizgili yünlü, V yakanın içinde saten astar, devrik yaka, iliklenmiş
## ön, boynuz düğmeler, iki peto cep. Kutudan gövdenin üstüne iki tahta çubuk konmuştu
static func yelek(o: Ofis, x: Transform3D, renk: Color) -> void:
	var en := 0.17
	var bo := 0.135
	var vz := 0.004      # V yakanın dibi (ilk düğmenin üstü)
	var v_en := func(z: float) -> float: return 0.056 * pow(clampf((vz - z) / (vz + bo), 0.0, 1.0), 0.8)
	var ust := func(px: float, pz: float) -> float:
		var e := pow(maxf(1.0 - pow(absf(px) / en, 9.0), 0.0), 0.42) * pow(maxf(1.0 - pow(absf(pz) / bo, 9.0), 0.0), 0.42)
		var y := 0.060 + 0.0016 * sin(px * 21.0 + pz * 9.0) + 0.0012 * sin(pz * 34.0 - px * 12.0) - 0.006 * smoothstep(0.10, en, absf(px))
		y -= 0.006 * (1.0 - smoothstep(-0.006, 0.003, absf(px) - float(v_en.call(pz)))) * smoothstep(vz + 0.004, vz - 0.01, pz)
		y += 0.0020 * smoothstep(0.010, 0.0125, px) * smoothstep(vz - 0.004, vz + 0.004, pz)      # sol ön sağın üstüne biner
		return y * e
	var sik := func(t: float) -> float: return signf(t) * (1.0 - pow(1.0 - absf(t), 1.8))      # kenarda sık örgü: kat yeri yuvarlak dönsün
	var nokta := func(u: float, v: float) -> Vector3:
		var px: float = sik.call(u * 2.0 - 1.0) * en
		var pz: float = sik.call(v * 2.0 - 1.0) * bo
		return Vector3(px, ust.call(px, pz), pz)
	var saten := Color("6d2430")
	o.kabuk(x, nokta, 84, 60, func(u: float, v: float) -> Color:
		var q: Vector3 = nokta.call(u, v)
		if q.z < vz and absf(q.x) < float(v_en.call(q.z)) + 0.001:
			return saten.lightened(0.05 + 0.05 * sin(q.x * 90.0 + q.z * 40.0))
		if q.y < 0.046 and q.y > 0.004:      # yanda üst üste katlar
			return renk.darkened(0.42 if fmod(q.y, 0.0145) < 0.0045 else 0.06)
		if q.z > vz and absf(q.x - 0.011) < 0.0016:
			return renk.darkened(0.5)
		return renk.lightened(0.11) if int(u * 84.0) % 4 == 0 else renk, false, false, "mat")
	for s: float in [-1.0, 1.0]:      # devrik yaka: omuzdan ilk düğmeye daralır, dış kenarında çentik
		o.kabuk(x, func(u: float, v: float) -> Vector3:
			var pz := lerpf(-bo * 0.945, vz + 0.010, u)
			var gen := lerpf(0.030, 0.010, pow(u, 1.4)) * (1.0 - 0.42 * exp(-pow((u - 0.34) / 0.035, 2.0)))
			var px: float = s * (float(v_en.call(pz)) - 0.002 + gen * v)
			return Vector3(px, float(ust.call(s * (absf(px) + 0.004), pz)) + 0.0006 + 0.0038 * sin(PI * clampf(0.10 + 0.84 * v, 0.0, 1.0)), pz), 40, 8,
			func(_u: float, v: float) -> Color: return renk.darkened(0.34 if v > 0.9 or v < 0.1 else 0.16), false, s > 0.0, "mat")
		o.kabuk(x, func(u: float, v: float) -> Vector3:      # peto cep
			var px := s * lerpf(0.052, 0.122, u)
			var pz := 0.062 - 0.010 * u + lerpf(-0.0075, 0.0075, v)
			return Vector3(px, float(ust.call(px, pz)) + 0.0004 + 0.0018 * sin(PI * v), pz), 14, 6,
			func(_u: float, v: float) -> Color: return renk.darkened(0.55 if v < 0.18 else 0.14), false, s < 0.0, "mat")
	for i in 4:      # boynuz düğme: çukur ortası, dört deliği
		var d := Vector3(0.0, 0.0, vz + 0.017 + i * 0.031)
		d.y = float(ust.call(d.x, d.z)) - 0.0004
		var t := x * Transform3D(Basis(Vector3.UP, 0.4 * i), d)
		o.torna(t, [[0.0, 0.0], [0.0078, 0.0], [0.0084, 0.0014], [0.0076, 0.0027], [0.0060, 0.0026], [0.0048, 0.0019], [0.0, 0.0019]], Color("4a3222").lightened(0.06 * (i % 2)), 18, "parlak")
		for k in 4:
			o.torna(t * Transform3D(Basis(), Vector3(0.0017 if k % 2 == 0 else -0.0017, 0.0019, 0.0017 if k < 2 else -0.0017)), [[0.0008, 0.0], [0.0008, 0.0002], [0.0, 0.0002]], Color("140c08"), 8)


## Yazı makinesi: yuvarlak gövde, tuş sıraları, merdane ve takılı kâğıt; yazan -z tarafında oturur (yaw: tuşların baktığı yön)
static func daktilo(b: Node3D, p: Vector3, yaw: float) -> void:
	var o := Ofis.new()
	var x := Transform3D(Basis(Vector3.UP, yaw), p)
	var g := Color("26343a")
	o.kutu(x * Transform3D(Basis(), Vector3(0, 0.035, 0.0)), Vector3(0.34, 0.07, 0.32), 0.022, g)
	o.kutu(x * Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0.095, -0.075)), Vector3(0.33, 0.085, 0.14), 0.028, g.lightened(0.06))
	o.boru(x * Vector3(-0.205, 0.150, -0.105), x * Vector3(0.205, 0.150, -0.105), 0.021, Color("15191a"), "mat", 14)
	for sx: float in [-0.215, 0.215]:
		o.boru(x * Vector3(sx, 0.150, -0.105), x * Vector3(sx * 1.10, 0.150, -0.105), 0.027, Color("1a1e20"), "parlak", 14)
	o.boru(x * Vector3(-0.19, 0.158, -0.10), x * Vector3(-0.215, 0.185, -0.03), 0.004, Color("b8b4aa"), "parlak", 6)
	for r in 4:
		for c in 10 - (r % 2):
			var t := x * Vector3(-0.128 + c * 0.0285 + (r % 2) * 0.014, 0.079 + (3 - r) * 0.007, 0.132 - (3 - r) * 0.031)
			o.torna(Transform3D(Basis(), t), [[0.0, 0.0], [0.0102, 0.0], [0.0108, 0.005], [0.0085, 0.0075], [0.0, 0.0068]], Color("e6dfca"), 8)
	o.kutu(x * Transform3D(Basis(), Vector3(0, 0.076, 0.152)), Vector3(0.17, 0.010, 0.014), 0.004, Color("e6dfca"))
	o.kutu(x * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.235, -0.128)), Vector3(0.20, 0.19, 0.0016), 0.0007, Color("f1ead6"))
	for i in 5:
		o.kutu(x * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(-0.012 * (i % 3), 0.292 - i * 0.021, -0.1178 - i * 0.0034)), Vector3(0.145 - 0.024 * (i % 3), 0.0038, 0.0014), 0.0006, Color("3a3a40"))
	o.kur(b)


## Kostüm rafının başlıkları: ibikli Roma miğferi, bukleli pudralı peruk (mankende), astronot kaskı, püsküllü fes
static func basliklar(b: Node3D, x: float, y: float, z: float) -> void:
	var o := Ofis.new()
	# Roma miğferi: yüzü tezgâha (-x) dönük; ibik önden arkaya yay
	var pr := Color("b98a3c")
	var m := Transform3D(Basis(Vector3.UP, 0.35), Vector3(x - 0.02, y + 0.056, z))      # yanaklıkların üstünde durur (rafın altından çıkıyorlardı)
	o.torna(m, [[0.128, 0.03], [0.134, 0.05], [0.132, 0.11], [0.118, 0.165], [0.085, 0.205], [0.040, 0.226], [0.0, 0.230]], pr, 24, "parlak")
	o.torna(m, [[0.126, 0.052], [0.150, 0.056], [0.152, 0.064], [0.130, 0.072]], pr.lightened(0.12), 24, "parlak")
	for sz: float in [-1.0, 1.0]:      # yanaklıklar, enselik
		o.kutu(m * Transform3D(Basis(Vector3.UP, sz * 0.5), Vector3(-0.075, 0.005, sz * 0.098)), Vector3(0.075, 0.12, 0.010), 0.005, pr.darkened(0.08), "parlak")
	o.kutu(m * Transform3D(Basis(Vector3.FORWARD, 0.6), Vector3(0.135, 0.025, 0)), Vector3(0.075, 0.010, 0.17), 0.005, pr.darkened(0.1), "parlak")
	for i in 26:      # ibik tutamları
		var t := -0.95 + 2.05 * i / 25.0
		var y0 := Vector3(sin(t) * 0.140, 0.095 + cos(t) * 0.140, 0)
		var y1 := Vector3(sin(t) * 0.215, 0.095 + cos(t) * 0.215, 0)
		o.boru(m * y0, m * y1, 0.0145, Color("a02420").darkened(0.12 * (i % 3)), "mat", 6)
	# peruk: baş mankeni + bukle sıraları
	var pz := z + 1.2
	o.torna(Transform3D(Basis(), Vector3(x, y, pz)), [[0.0, 0.0], [0.07, 0.0], [0.065, 0.012], [0.032, 0.022], [0.034, 0.075], [0.062, 0.105], [0.078, 0.155], [0.072, 0.215], [0.040, 0.250], [0.0, 0.256]], Color("9a7450"), 18)
	var bk := Color("ece6da")
	for sira in 5:
		var h := 0.235 - sira * 0.042
		var r := [0.050, 0.082, 0.096, 0.100, 0.098][sira] as float
		var adet := [6, 9, 10, 8, 8][sira] as int
		for i in adet:
			var a := lerpf(-2.15, 2.15, float(i) / (adet - 1))      # yüz (-x) açık
			var c := Vector3(x + cos(a) * r, y + h, pz + sin(a) * r)
			var tg := Vector3(-sin(a), 0, cos(a)) * 0.026
			o.boru(c - tg, c + tg, 0.0225, bk.darkened(0.05 * ((i + sira) % 3)), "mat", 9)
	for sz: float in [-1.0, 1.0]:
		o.boru(Vector3(x + 0.03, y + 0.075, pz + sz * 0.105), Vector3(x + 0.035, y + 0.005, pz + sz * 0.115), 0.021, bk.darkened(0.06), "mat", 9)
	# astronot kaskı: kabuk, altın vizör, boyun halkası
	var kz := z + 2.4
	var kk := Transform3D(Basis(Vector3.UP, -0.25), Vector3(x, y, kz))
	o.torna(kk, [[0.0, 0.0], [0.118, 0.0], [0.122, 0.018], [0.118, 0.034], [0.150, 0.075], [0.166, 0.150], [0.152, 0.225], [0.108, 0.285], [0.050, 0.314], [0.0, 0.318]], Color("eceae4"), 28, "parlak")
	o.torna(kk, [[0.120, 0.006], [0.128, 0.010], [0.128, 0.026], [0.120, 0.030]], Color("b03a30"), 28, "parlak")
	o.torna(kk * Transform3D(Basis(Vector3.FORWARD, -PI * 0.5 + 0.08), Vector3(-0.080, 0.170, 0)).scaled_local(Vector3(0.88, 0.92, 1.12)), [[0.128, 0.0], [0.134, 0.010], [0.126, 0.022]], Color("d8d4ca"), 26, "parlak")
	o.torna(kk * Transform3D(Basis(Vector3.FORWARD, -PI * 0.5 + 0.08), Vector3(-0.088, 0.170, 0)).scaled_local(Vector3(0.88, 0.92, 1.12)), [[0.126, 0.004], [0.116, 0.040], [0.088, 0.068], [0.045, 0.084], [0.0, 0.089]], Color("c8922c"), 26, "parlak")
	# fes: püskül arkaya düşer
	var fz := z + 3.6
	o.torna(Transform3D(Basis(), Vector3(x, y, fz)), [[0.0, 0.0], [0.100, 0.0], [0.101, 0.006], [0.082, 0.138], [0.078, 0.145], [0.0, 0.147]], Color("a3262a"), 26)
	var tp := Vector3(x, y + 0.150, fz)
	var ku := tp + Vector3(-0.076, -0.004, 0.030)
	o.boru(tp, ku, 0.0035, Color("1c1a1c"), "mat", 6)
	o.boru(ku, ku + Vector3(-0.012, -0.045, 0.004), 0.0035, Color("1c1a1c"), "mat", 6)
	for i in 7:
		var a := TAU * i / 7.0
		o.boru(ku + Vector3(-0.012, -0.045, 0.004), ku + Vector3(-0.016 + cos(a) * 0.009, -0.112, 0.004 + sin(a) * 0.009), 0.0035, Color("1c1a1c"), "mat", 5)
	o.kur(b)

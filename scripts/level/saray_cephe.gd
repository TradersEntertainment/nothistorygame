extends RefCounted
## Vlaherna Sarayı (Tekfur örneği): gövde ve kule tek örgü cephe. Eskiden üst üste dizilmiş kutulardı (taş hatıl, söve, kemer
## taşı ayrı ayrı; pencerenin arkası düz siyah, önünde beyaz çubuk). Şimdi pencere ve kapılar duvarda gerçekten açılmış boşluk:
## içeride yarım arşın derinlik, alçı şebekede yuvarlak camlar, zemin katta dövme demir parmaklık; mermer söve, eşik, silme,
## taş-tuğla kemer, testere dişi saçak, taş döşemeli seki. class_name YOK: load ile kullanılır.
## Çerçeve (_yuz): duvar yüzü z = 0, +z dışarı, x dışarıdan bakınca sağa, y yukarı.

const KOD := """
shader_type spatial;
// Bizans sarayi cephesi (Tekfur ornegi): almasik tas-tugla orgu, mermer, kemer taslari, alci sebeke, kapi, demir, doseme.
// UV metre; UV2.x parca, UV2.y olcu (duvarda yari en, kemerde halka kalinligi, digerinde tohum); COLOR.r koyuluk.
varying flat float parca;
varying flat float olcu;
varying vec3 gd;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float gur(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fb(vec2 p) { return 0.5 * gur(p) + 0.3 * gur(p * 2.3 + 7.1) + 0.2 * gur(p * 5.3 + 3.7); }

// Sirada u'nun dustugu tas: x kimlik, y iki dik derze uzaklik (m)
vec2 sira(float u, float en, float sr, float oynak) {
	float x = u / en + 0.5 * mod(sr, 2.0) + 0.37 * h1(vec2(sr + 40.0, 3.0));
	float i = floor(x);
	float a = i + oynak * (h1(vec2(i + 60.0, sr + 20.0)) - 0.5);
	float b = i + 1.0 + oynak * (h1(vec2(i + 61.0, sr + 20.0)) - 0.5);
	if (x < a) { b = a; i -= 1.0; a = i + oynak * (h1(vec2(i + 60.0, sr + 20.0)) - 0.5); }
	else if (x > b) { a = b; i += 1.0; b = i + 1.0 + oynak * (h1(vec2(i + 61.0, sr + 20.0)) - 0.5); }
	return vec2(i, min(x - a, b - x) * en);
}
vec3 tas_rengi(float t) {
	vec3 c = mix(vec3(0.70, 0.65, 0.55), vec3(0.62, 0.58, 0.51), smoothstep(0.2, 0.5, t));
	return mix(c, vec3(0.73, 0.64, 0.49), smoothstep(0.72, 0.9, t));
}
vec3 tugla_rengi(float t) {
	vec3 c = mix(vec3(0.53, 0.32, 0.24), vec3(0.44, 0.27, 0.21), smoothstep(0.15, 0.5, t));
	return mix(c, vec3(0.62, 0.41, 0.29), smoothstep(0.7, 0.95, t));
}
const vec3 HARC = vec3(0.60, 0.545, 0.46);

void vertex() {
	parca = UV2.x;
	olcu = UV2.y;
}

void fragment() {
	vec2 uv = UV;
	float px = max(fwidth(uv.x), fwidth(uv.y));
	float yakin = 1.0 - smoothstep(0.018, 0.075, px);
	float orta = 1.0 - smoothstep(0.10, 0.34, px);
	int p = int(parca + 0.5);
	vec3 c = vec3(0.6);
	float h = 0.0;          // kabartma (m)
	float rg = 0.88;
	float mt = 0.0;
	float ince = gur(uv * 38.0) * 0.6 + gur(uv * 90.0) * 0.4;
	float kaba = fb(uv * 3.1 + parca * 5.0);
	if (p == 0) {      // almasik duvar: iki sira kesme tas, bes sira tugla
		float s = floor(uv.y);
		float y = uv.y - s;
		vec3 oz;
		if (y < 0.5) {
			float k = step(0.25, y);
			float iy = y - 0.25 * k;
			float sr = s * 7.0 + k;
			float ked = olcu - abs(uv.x);
			float kl = k < 0.5 ? 0.66 : 0.40;
			vec2 q = sira(uv.x, 0.52, sr, 0.5);
			if (ked < kl) { q = vec2(400.0 + sign(uv.x) * 9.0, kl - ked); }
			else { q.y = min(q.y, ked - kl); }
			float kn = min(q.y, min(iy, 0.25 - iy)) + (gur(uv * 23.0) - 0.5) * 0.013;
			float t = smoothstep(0.006, 0.019, kn);
			float to = h1(vec2(q.x + 80.0, sr + 9.0));
			vec3 ts = tas_rengi(to) * (0.90 + 0.17 * h1(vec2(sr + 5.0, q.x + 90.0)));
			float oyuk = smoothstep(0.7, 0.86, gur(uv * 26.0 + to * 30.0));
			ts *= 0.9 + 0.2 * ince - 0.13 * oyuk;
			c = mix(HARC * (0.80 + 0.22 * ince), ts, t);
			c *= mix(0.72, 1.0, smoothstep(0.0, 0.03, kn));
			h = t * (0.010 + 0.004 * to) + 0.003 * ince * t - 0.004 * oyuk * t;
			oz = vec3(0.605, 0.55, 0.465);
		} else {
			float yb = y - 0.5;
			float k = floor(yb / 0.1);
			float iy = yb - k * 0.1;
			float sr = s * 11.0 + k + 31.0;
			vec2 q = sira(uv.x, 0.35, sr, 0.18);
			float kn = min(q.y - 0.009, min(iy - 0.021, 0.079 - iy)) + (gur(uv * 31.0) - 0.5) * 0.009;
			float t = smoothstep(-0.002, 0.005, kn);
			float to = h1(vec2(q.x + 70.0, sr + 3.0));
			vec3 tg = tugla_rengi(to) * (0.86 + 0.26 * ince);
			c = mix(HARC * (0.84 + 0.22 * ince), tg, t);
			c *= mix(0.84, 1.0, smoothstep(-0.012, 0.012, abs(kn)));
			h = mix(0.004 * ince, 0.007 + 0.003 * to, t);
			oz = vec3(0.535, 0.405, 0.325);
		}
		vec3 uzak = mix(vec3(0.57, 0.485, 0.40), oz, 1.0 - smoothstep(0.05, 0.22, px));
		c = mix(uzak, c, yakin);
	} else if (p == 1) {      // mermer: gri damarli
		float d1 = fb(vec2(uv.x * 0.9 + uv.y * 0.5, uv.y * 2.2 - uv.x * 0.35) * 1.6 + olcu * 3.7);
		float dm = 1.0 - smoothstep(0.0, 0.05, abs(d1 - 0.48));
		float ek = abs(fract(uv.x / 1.35 + olcu * 0.31) - 0.5) * 1.35;
		c = mix(vec3(0.77, 0.75, 0.70), vec3(0.66, 0.65, 0.63), smoothstep(0.35, 0.65, d1));
		c = mix(c, vec3(0.50, 0.51, 0.52), 0.55 * dm * yakin);
		c *= 0.93 + 0.12 * ince;
		float dz = 1.0 - smoothstep(0.004, 0.011, 0.675 - ek);
		h = 0.0015 * ince + 0.004 * (1.0 - smoothstep(0.003, 0.012, abs(0.675 - ek)) );
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.002, 0.008, abs(0.675 - ek))) * yakin;
		h *= yakin;
		rg = 0.55 + 0.25 * kaba;
	} else if (p == 2) {      // kemer: bir kesme tas, uc tugla (UV.x yay boyu, UV.y yaricap boyunca)
		float x = uv.x / 0.44;
		float i = floor(x);
		float f = (x - i) * 0.44;
		float ky = min(uv.y, olcu - uv.y);
		float kn;
		vec3 ts;
		if (f < 0.17) { kn = min(f, 0.17 - f); ts = tas_rengi(h1(vec2(i + 9.0, 4.0))); }
		else {
			float g = (f - 0.17) / 0.09;
			float j = min(floor(g), 2.0);
			float fy = (g - j) * 0.09;
			kn = min(fy - 0.012, 0.078 - fy);
			ts = tugla_rengi(h1(vec2(i * 3.0 + j, 8.0)));
		}
		kn = min(kn, ky) + (gur(uv * 27.0) - 0.5) * 0.008;
		float t = smoothstep(0.001, 0.008, kn);
		c = mix(HARC * (0.84 + 0.2 * ince), ts * (0.88 + 0.22 * ince), t);
		c = mix(vec3(0.57, 0.48, 0.39), c, max(yakin, 0.25));
		h = t * 0.009 * yakin;
	} else if (p == 3) {      // alci sebeke, yuvarlak cam (revzen): camlar alcinin ardinda
		vec3 V = normalize(VIEW);
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec2 ux = dFdx(uv); vec2 uy = dFdy(uv);
		float dt = ux.x * uy.y - ux.y * uy.x;
		vec3 T = normalize((dx * uy.y - dy * ux.y) * sign(dt));
		vec3 B = normalize((dy * ux.x - dx * uy.x) * sign(dt));
		vec2 kay = vec2(dot(V, T), dot(V, B)) / max(dot(V, NORMAL), 0.25);
		vec2 g = uv / vec2(0.205, 0.178);
		float sr = floor(g.y);
		vec2 hc = vec2(floor(g.x - 0.5 * mod(sr, 2.0)) + 0.5 + 0.5 * mod(sr, 2.0), sr + 0.5) * vec2(0.205, 0.178);
		vec2 d = uv - hc;
		float r = length(d);
		float R = 0.071;
		float rk = length(d - kay * 0.026);
		float al = smoothstep(R - 0.004, R + 0.003, r);
		float ich = smoothstep(R - 0.003, R + 0.004, rk);
		vec3 alci = vec3(0.71, 0.67, 0.585) * (0.88 + 0.17 * ince) * (0.86 + 0.2 * kaba);
		alci *= mix(0.8, 1.0, smoothstep(R, R + 0.03, r));
		float cid = h1(hc * 7.0 + 90.0);
		vec3 cam = cid < 0.72 ? vec3(0.19, 0.225, 0.20) : (cid < 0.88 ? vec3(0.17, 0.205, 0.235) : vec3(0.27, 0.225, 0.15));
		cam *= 0.95 + 0.6 * h1(hc * 3.0 + 50.0);
		vec2 gz = uv - kay * 0.9;      // ardindaki oda: tavana dogru koyu, asagida donuk aydinlik
		cam *= 0.62 + 0.75 * smoothstep(0.75, 0.2, fract(gz.y * 0.42 + 0.2)) * gur(gz * 1.7);
		cam += 0.05 * smoothstep(0.02, 0.0, abs(rk - R * 0.55));
		c = mix(mix(cam, alci * 0.50, ich), alci, al);
		c = mix(vec3(0.42, 0.42, 0.37), c, yakin);
		h = (al * 0.010 * smoothstep(R - 0.004, R + 0.016, r) + (1.0 - al) * 0.0016 * cos(rk * 210.0)) * yakin;
		rg = mix(0.16, 0.9, max(al, ich * 0.9));
		rg = mix(0.6, rg, yakin);
	} else if (p == 4) {      // kapi kanadi: kalin mese tahta
		float w = 0.158;
		float i = floor(uv.x / w);
		float f = uv.x - i * w;
		float to = h1(vec2(i + 30.0, 12.0));
		float dm = gur(vec2(uv.x * 62.0 + 3.0 * gur(vec2(uv.x * 9.0, uv.y * 1.3 + to * 9.0)), uv.y * 1.7 + to * 40.0));
		float dm2 = gur(vec2(uv.x * 150.0, uv.y * 5.0 + to * 20.0));
		c = mix(vec3(0.56, 0.42, 0.29), vec3(0.42, 0.305, 0.205), dm * 0.75 + dm2 * 0.25) * (0.82 + 0.34 * to);
		c = mix(c, vec3(0.45, 0.40, 0.33), 0.35 * smoothstep(0.6, 0.0, uv.y) + 0.12 * kaba);
		float kn = min(f, w - f);
		c *= mix(0.30, 1.0, smoothstep(0.002, 0.009, kn));
		h = (smoothstep(0.0, 0.012, kn) * 0.007 - 0.0022 * dm) * yakin;
		rg = 0.78;
	} else if (p == 5) {      // dovme demir
		c = mix(vec3(0.165, 0.16, 0.155), vec3(0.31, 0.19, 0.12), 0.65 * smoothstep(0.5, 0.8, fb(uv * 9.0 + olcu)));
		c *= 0.85 + 0.3 * ince;
		h = 0.0014 * gur(uv * 55.0) * yakin;
		rg = 0.55;
		mt = 0.35;
	} else if (p == 6) {      // doseme: irili ufakli kapak taslari
		float sr = floor(uv.y / 0.72);
		float iy = uv.y - sr * 0.72;
		vec2 q = sira(uv.x, 0.98, sr, 0.62);
		float kn = min(q.y, min(iy, 0.72 - iy)) + (gur(uv * 14.0) - 0.5) * 0.02;
		float t = smoothstep(0.004, 0.016, kn);
		float to = h1(vec2(q.x + 50.0, sr + 50.0));
		vec3 ts = mix(tas_rengi(to), vec3(0.60, 0.585, 0.55), 0.45) * (0.86 + 0.2 * h1(vec2(sr + 70.0, q.x + 30.0)));
		ts *= 0.88 + 0.16 * ince + 0.14 * kaba;
		float ctl = 1.0 - smoothstep(0.0, 0.012, abs(gur(uv * 1.9 + to * 40.0) - 0.5) * (to > 0.7 ? 1.0 : 9.0));
		ts *= 1.0 - 0.4 * ctl * yakin;
		vec3 der = mix(vec3(0.36, 0.33, 0.26), vec3(0.29, 0.34, 0.19), smoothstep(0.45, 0.7, gur(uv * 2.7)));
		c = mix(der * (0.8 + 0.3 * ince), ts, t);
		c = mix(vec3(0.58, 0.545, 0.475), c, orta);
		h = t * (0.010 + 0.006 * to + 0.006 * gur(uv * 4.0)) * orta;
		rg = 0.82;
	} else if (p == 7) {      // iri kesme tas (subasman, pencere yani, basamak)
		float sr = floor(uv.y / 0.36);
		float iy = uv.y - sr * 0.36;
		vec2 q = sira(uv.x, 0.78, sr + olcu, 0.4);
		float kn = min(q.y, min(iy, 0.36 - iy)) + (gur(uv * 19.0) - 0.5) * 0.012;
		float t = smoothstep(0.003, 0.015, kn);
		float to = h1(vec2(q.x + 33.0, sr + 44.0 + olcu));
		vec3 ts = tas_rengi(to) * (0.84 + 0.18 * h1(vec2(q.x + 3.0, sr + 60.0)));
		float tarak = gur(vec2((uv.x + uv.y) * 46.0, (uv.x - uv.y) * 7.0));      // tarak izi
		ts *= 0.88 + 0.13 * ince + 0.10 * tarak * smoothstep(0.03, 0.05, kn);
		c = mix(HARC * 0.72, ts, t);
		c = mix(vec3(0.60, 0.555, 0.475), c, orta);
		h = (t * 0.012 + 0.003 * tarak * smoothstep(0.03, 0.05, kn)) * orta;
	} else if (p == 9) {      // tugla-tas baklava bezeme
		vec2 g = uv / 0.088;
		vec2 i = floor(g);
		vec2 f = (g - i) * 0.088;
		vec2 m = abs(mod(i + 4.0, 8.0) - 4.0);
		bool ak = mod(m.x + m.y, 4.0) < 1.5;
		float kn = min(min(f.x, 0.088 - f.x), min(f.y, 0.088 - f.y)) + (gur(uv * 30.0) - 0.5) * 0.006;
		float t = smoothstep(0.004, 0.010, kn);
		float to = h1(i + 100.0);
		vec3 ts = ak ? tas_rengi(to * 0.6) : tugla_rengi(to);
		c = mix(HARC * 0.86, ts * (0.88 + 0.22 * ince), t);
		c = mix(vec3(0.57, 0.46, 0.37), c, max(yakin, 0.3 * orta));
		h = t * 0.007 * yakin;
	} else {      // tek tugla (testere disi, kemer silmesi)
		c = tugla_rengi(h1(vec2(floor(uv.x / 0.105) + 7.0, olcu + 5.0))) * vec3(0.92, 0.95, 0.97) * (0.80 + 0.24 * ince);
		c *= mix(0.72, 1.0, smoothstep(0.0, 0.012, abs(fract(uv.x / 0.105 + 0.5) - 0.5) * 0.105));
		c = mix(vec3(0.54, 0.40, 0.31), c, orta);
	}
	if (p == 0 || p == 1 || p == 2 || p == 7 || p == 9 || p == 10) {      // yipranma: genis leke, yagmur izi, dipte toprak
		float gen = fb(uv * 0.33 + 11.0);
		c *= 0.86 + 0.28 * gen;
		float iz = fb(vec2(uv.x * 2.1 + 0.5 * gur(uv * 0.8), uv.y * 0.24 + 4.0));
		c *= 1.0 - 0.13 * smoothstep(0.5, 0.78, iz) * (0.4 + 0.6 * gur(uv * 0.7 + 3.0));
		if (p == 0) {
			float dip = 1.0 - smoothstep(0.1, 1.5, uv.y + 0.9 * gur(vec2(uv.x * 1.4, 2.0)) - 0.4);
			c = mix(c, c * vec3(0.76, 0.75, 0.64), dip);
			c = mix(c, vec3(0.37, 0.39, 0.26), 0.28 * dip * smoothstep(0.5, 0.75, fb(uv * 2.1)));
		}
	}
	c *= COLOR.r;
	ALBEDO = min(pow(clamp(c, 0.0, 1.0), vec3(2.2)) * 1.22, vec3(0.86));      // cephe kuzeye bakar, gün boyu gölgede: karanlık kalmasın
	ROUGHNESS = rg;
	METALLIC = mt;
	SPECULAR = p == 3 ? 0.6 : 0.3;
	AO = COLOR.r;
	// Kabartma: yuksekligin ekran turevinden (teget gerekmez)
	vec3 ex = dFdx(VERTEX);
	vec3 ey = dFdy(VERTEX);
	vec3 r1 = cross(ey, NORMAL);
	vec3 r2 = cross(NORMAL, ex);
	float det = dot(ex, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(mix(NORMAL, normalize(abs(det) * NORMAL - gr), 0.85));
}
"""

static var _malzeme: ShaderMaterial = null

static func malzeme() -> ShaderMaterial:
	if _malzeme == null:
		var sh := Shader.new()
		sh.code = KOD
		_malzeme = ShaderMaterial.new()
		_malzeme.shader = sh
	return _malzeme


## Parçalar (gölgelendiricideki sayılar)
const DUVAR := 0.0
const MERMER := 1.0
const KEMER := 2.0
const SEBEKE := 3.0
const TAHTA := 4.0
const DEMIR := 5.0
const DOSEME := 6.0
const KESME := 7.0
const BAKLAVA := 9.0
const TUGLA := 10.0

class Ag extends RefCounted:
	var st := SurfaceTool.new()
	var xf := Transform3D.IDENTITY
	var n := 0

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func nokta(p: Vector3, nr: Vector3, uv: Vector2, parca: float, olcu: float, koyu: float) -> void:
		st.set_normal((xf.basis * nr).normalized())
		st.set_uv(uv)
		st.set_uv2(Vector2(parca, olcu))
		st.set_color(Color(koyu, koyu, koyu))
		st.add_vertex(xf * p)
		n += 1

	## a sol alt, b sağ alt, c sağ üst, d sol üst (dışarıdan bakınca); u: dört köşenin UV'si; k: alt/üst koyuluk ya da dört köşe
	func q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: Array, parca: float, olcu := 0.0, k: Array = [1.0, 1.0, 1.0, 1.0]) -> void:
		var nr := (b - a).cross(d - a)
		if nr.length_squared() < 1e-12:
			nr = (c - b).cross(d - b)
		if nr.length_squared() < 1e-12:
			return
		nr = nr.normalized()
		var s := n
		nokta(a, nr, u[0], parca, olcu, k[0])
		nokta(b, nr, u[1], parca, olcu, k[1])
		nokta(c, nr, u[2], parca, olcu, k[2])
		nokta(d, nr, u[3], parca, olcu, k[3])
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.add_index(s + i)

	## Pahlı taş: merkez c (duvara değen yüzün ortası), boy (en, yükseklik, çıkıntı), pah; UV yüzün kendi metresi
	func tas(c: Vector3, boy: Vector3, pah: float, parca: float, olcu := 0.0, koyu := 1.0) -> void:
		var x := boy.x * 0.5
		var y := boy.y * 0.5
		var z := boy.z
		var o: Array = [Vector3(-x, -y, 0), Vector3(x, -y, 0), Vector3(x, y, 0), Vector3(-x, y, 0)]
		var m: Array = [Vector3(-x, -y, z - pah), Vector3(x, -y, z - pah), Vector3(x, y, z - pah), Vector3(-x, y, z - pah)]
		var i: Array = [Vector3(-x + pah, -y + pah, z), Vector3(x - pah, -y + pah, z), Vector3(x - pah, y - pah, z), Vector3(-x + pah, y - pah, z)]
		var uv := func(p: Vector3) -> Vector2: return Vector2(c.x + p.x, c.y + p.y + p.z)
		var kk := [koyu, koyu, koyu, koyu]
		q(c + i[0], c + i[1], c + i[2], c + i[3], [uv.call(i[0]), uv.call(i[1]), uv.call(i[2]), uv.call(i[3])], parca, olcu, kk)
		for j in 4:
			var l := (j + 1) % 4
			q(c + m[j], c + m[l], c + i[l], c + i[j], [uv.call(m[j]), uv.call(m[l]), uv.call(i[l]), uv.call(i[j])], parca, olcu, kk)
			q(c + o[j], c + o[l], c + m[l], c + m[j], [uv.call(o[j]), uv.call(o[l]), uv.call(m[l]), uv.call(m[j])], parca, olcu, [koyu * 0.7, koyu * 0.7, koyu, koyu])

	## Silme: kesit [(y, z)…] alttan üste, x0'dan x1'e; m0/m1: uçta gönye payı (1 dışbükey köşe, 0 düz kesik)
	func silme(x0: float, x1: float, kesit: Array, parca: float, olcu := 0.0, m0 := 0.0, m1 := 0.0) -> void:
		var v := 0.0
		for i in kesit.size() - 1:
			var p: Vector2 = kesit[i]
			var r: Vector2 = kesit[i + 1]
			var v1 := v + p.distance_to(r)
			var ka := 0.62 if p.y < 0.005 else 1.0
			var kb := 0.8 if r.y < 0.005 else 1.0
			q(Vector3(x0 - p.y * m0, p.x, p.y), Vector3(x1 + p.y * m1, p.x, p.y), Vector3(x1 + r.y * m1, r.x, r.y), Vector3(x0 - r.y * m0, r.x, r.y),
				[Vector2(x0, v), Vector2(x1, v), Vector2(x1, v1), Vector2(x0, v1)], parca, olcu, [ka, ka, kb, kb])
			v = v1
		for uc: Array in [[x0, m0, -1.0], [x1, m1, 1.0]]:      # düz kesik ucun kapağı
			if float(uc[1]) > 0.0:
				continue
			for i in range(1, kesit.size() - 1):
				var a := Vector3(uc[0], (kesit[0] as Vector2).x, (kesit[0] as Vector2).y)
				var b := Vector3(uc[0], (kesit[i] as Vector2).x, (kesit[i] as Vector2).y)
				var c := Vector3(uc[0], (kesit[i + 1] as Vector2).x, (kesit[i + 1] as Vector2).y)
				if float(uc[2]) > 0.0:
					q(b, a, c, c, [Vector2(b.z, b.y), Vector2(a.z, a.y), Vector2(c.z, c.y), Vector2(c.z, c.y)], parca, olcu)
				else:
					q(a, b, c, c, [Vector2(a.z, a.y), Vector2(b.z, b.y), Vector2(c.z, c.y), Vector2(c.z, c.y)], parca, olcu)

	## Yuvarlak çubuk (parmaklık, halka parçası, sütunce)
	func cubuk(a: Vector3, b: Vector3, r0: float, r1: float, seg: int, parca: float, olcu := 0.0) -> void:
		var d := (b - a).normalized()
		var s := (Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).cross(d).normalized()
		var t := d.cross(s)
		var bas := n
		var L := a.distance_to(b)
		for i in seg + 1:
			var w := TAU * i / seg
			var nr := s * cos(w) + t * sin(w)
			nokta(a + nr * r0, nr, Vector2(w * r0, 0), parca, olcu, 1.0)
			nokta(b + nr * r1, nr, Vector2(w * r0, L), parca, olcu, 1.0)
		for i in seg:
			for j: int in [0, 1, 3, 0, 3, 2]:
				st.add_index(bas + i * 2 + j)

	func ag() -> ArrayMesh:
		return st.commit()


# ---------------------------------------------------------------- boşluklar

const DILIM := 14

## Boşluğun tepesi (x'te): bos = {x, y, w, h (üzengiye dek), kemer}
static func _ust(o: Dictionary, x: float) -> float:
	var t: float = float(o["y"]) + float(o["h"])
	if not bool(o["kemer"]):
		return t
	var r: float = float(o["w"]) * 0.5
	var u: float = x - float(o["x"])
	return t + sqrt(maxf(r * r - u * u, 0.0))


static func _xler(o: Dictionary) -> Array:
	var r: float = float(o["w"]) * 0.5
	if not bool(o["kemer"]):
		return [float(o["x"]) - r, float(o["x"]) + r]
	var l: Array = []
	for i in DILIM + 1:
		l.append(float(o["x"]) - cos(PI * i / DILIM) * r)
	return l


## Duvar yüzü: x −yari…yari, y y0…y1; boşluklar kemer eğrisiyle birlikte kesilir (basamak basamak kırık kemer yok)
static func _duvar(k: Ag, yari: float, y0: float, y1: float, bos: Array) -> void:
	var xs: Array = [-yari, yari]
	for o: Dictionary in bos:
		xs.append_array(_xler(o))
	xs.sort()
	for i in xs.size() - 1:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		if b - a < 0.0005:
			continue
		var m := (a + b) * 0.5
		var ic: Array = []
		for o: Dictionary in bos:
			if absf(m - float(o["x"])) < float(o["w"]) * 0.5:
				ic.append(o)
		ic.sort_custom(func(p: Dictionary, r: Dictionary) -> bool: return float(p["y"]) < float(r["y"]))
		var ya := y0
		var yb := y0
		for o: Dictionary in ic + [{}]:
			var t := y1 if o.is_empty() else float(o["y"])
			if t > maxf(ya, yb) + 0.0005 or t > minf(ya, yb) + 0.0005:
				k.q(Vector3(a, ya, 0), Vector3(b, yb, 0), Vector3(b, t, 0), Vector3(a, t, 0), [Vector2(a, ya), Vector2(b, yb), Vector2(b, t), Vector2(a, t)], DUVAR, yari)
			if not o.is_empty():
				ya = _ust(o, a)
				yb = _ust(o, b)


## Boşluğun yanakları (derinlik der) ve dibindeki dolgu (parça); dolgunun UV'si boşluğun kendi ortasından
static func _oyuk(k: Ag, o: Dictionary, der: float, dolgu: float, yanak := KESME) -> void:
	var xs := _xler(o)
	var y0: float = o["y"]
	var x: float = o["x"]
	var s := 0.0
	var on: Array = [Vector2(xs[0], y0)]
	for u: float in xs:
		on.append(Vector2(u, _ust(o, u)))
	on.append(Vector2(xs[-1], y0))
	for i in on.size() - 1:
		var a: Vector2 = on[i]
		var b: Vector2 = on[i + 1]
		var l := a.distance_to(b)
		if l < 0.0005:
			continue
		k.q(Vector3(a.x, a.y, 0), Vector3(a.x, a.y, -der), Vector3(b.x, b.y, -der), Vector3(b.x, b.y, 0),
			[Vector2(0, s), Vector2(der, s), Vector2(der, s + l), Vector2(0, s + l)], yanak, x, [0.92, 0.5, 0.5, 0.92])
		s += l
	k.q(Vector3(xs[0], y0, 0), Vector3(xs[-1], y0, 0), Vector3(xs[-1], y0, -der), Vector3(xs[0], y0, -der),
		[Vector2(xs[0], 0), Vector2(xs[-1], 0), Vector2(xs[-1], der), Vector2(xs[0], der)], MERMER, x, [0.95, 0.95, 0.55, 0.55])
	for i in xs.size() - 1:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		var ta := _ust(o, a)
		var tb := _ust(o, b)
		var ku := 0.62
		k.q(Vector3(a, y0, -der), Vector3(b, y0, -der), Vector3(b, tb, -der), Vector3(a, ta, -der),
			[Vector2(a - x, 0), Vector2(b - x, 0), Vector2(b - x, tb - y0), Vector2(a - x, ta - y0)], dolgu, x, [0.95, 0.95, ku, ku])


## Yarım daire halka (kemer taşları): iç yarıçap r, kalınlık t, duvardan cik kadar önde
static func _halka(k: Ag, x: float, y: float, r: float, t: float, cik: float, parca: float) -> void:
	var N := 20
	var arka := -0.02
	for i in N:
		var a0 := PI - PI * i / N
		var a1 := PI - PI * (i + 1) / N
		var e0 := Vector3(cos(a0), sin(a0), 0)
		var e1 := Vector3(cos(a1), sin(a1), 0)
		var c := Vector3(x, y, 0)
		var on := Vector3(0, 0, cik)
		var ar := Vector3(0, 0, arka)
		var rm := r + t * 0.5
		var s0 := rm * PI * i / N
		var s1 := rm * PI * (i + 1) / N
		k.q(c + e0 * r + on, c + e1 * r + on, c + e1 * (r + t) + on, c + e0 * (r + t) + on, [Vector2(s0, 0), Vector2(s1, 0), Vector2(s1, t), Vector2(s0, t)], parca, t)
		k.q(c + e0 * (r + t) + on, c + e1 * (r + t) + on, c + e1 * (r + t) + ar, c + e0 * (r + t) + ar,
			[Vector2(s0, t * 0.5), Vector2(s1, t * 0.5), Vector2(s1, t * 0.5), Vector2(s0, t * 0.5)], parca, t, [1.0, 1.0, 0.7, 0.7])
		k.q(c + e0 * r + ar, c + e1 * r + ar, c + e1 * r + on, c + e0 * r + on,
			[Vector2(s0, t * 0.5), Vector2(s1, t * 0.5), Vector2(s1, t * 0.5), Vector2(s0, t * 0.5)], parca, t, [0.7, 0.7, 0.9, 0.9])


## Kemerin üstündeki ince tuğla silme ve üzengi taşları
static func _kemer(k: Ag, x: float, y: float, r: float, t: float) -> void:
	_halka(k, x, y, r, t, 0.012, KEMER)
	_halka(k, x, y, r + t, 0.055, 0.06, TUGLA)
	for s: float in [-1.0, 1.0]:
		k.tas(Vector3(x + s * (r + t * 0.5), y - 0.055, 0), Vector3(t + 0.08, 0.11, 0.055), 0.015, MERMER, x)


## Denizlik: dışarı taşan, damlalıklı mermer
static func _denizlik(k: Ag, x: float, y: float, w: float) -> void:
	k.silme(x - w * 0.5 - 0.11, x + w * 0.5 + 0.11, [Vector2(y - 0.13, 0.0), Vector2(y - 0.12, 0.055), Vector2(y - 0.065, 0.075), Vector2(y - 0.055, 0.115), Vector2(y - 0.012, 0.115), Vector2(y + 0.002, 0.095), Vector2(y + 0.006, -0.02)], MERMER, x)


## Zemin kat parmaklığı: dövme demir, dikmeler lokmadan geçer
static func _parmaklik(k: Ag, o: Dictionary) -> void:
	var x: float = o["x"]
	var w: float = o["w"]
	var y: float = o["y"]
	var z := -0.075
	var n := int(w / 0.15)
	for i in range(1, n):
		var u := x - w * 0.5 + w * i / n
		k.cubuk(Vector3(u, y - 0.02, z), Vector3(u, _ust(o, u) + 0.02, z), 0.0125, 0.0125, 6, DEMIR, x)
	var tepe: float = float(o["h"]) + w * 0.5
	for j in range(1, int(tepe / 0.34) + 1):
		var v := y + j * 0.34
		var yan := w * 0.5
		if v > y + float(o["h"]):
			yan = sqrt(maxf(yan * yan - pow(v - y - float(o["h"]), 2.0), 0.0))
		if yan < 0.12:
			continue
		k.cubuk(Vector3(x - yan - 0.02, v, z + 0.004), Vector3(x + yan + 0.02, v, z + 0.004), 0.012, 0.012, 6, DEMIR, x)
		for i in range(1, n):
			var u := x - w * 0.5 + w * i / n
			if absf(u - x) < yan - 0.03:
				k.tas(Vector3(u, v, z - 0.018), Vector3(0.042, 0.042, 0.044), 0.01, DEMIR, x)


## Tek pencere. tur: 0 alçı şebeke, 1 şebekenin önünde demir parmaklık
static func _pencere(k: Ag, o: Dictionary, t: float) -> void:
	_oyuk(k, o, 0.4 if int(o["tur"]) == 1 else 0.32, SEBEKE)
	_kemer(k, o["x"], float(o["y"]) + float(o["h"]), float(o["w"]) * 0.5, t)
	_denizlik(k, o["x"], o["y"], o["w"])
	if int(o["tur"]) == 1:
		_parmaklik(k, o)


## İkiz pencere: ortada mermer sütunce, ikisinin üstünde yük kemeri
static func _ikiz(k: Ag, x: float, y: float, w: float, h: float) -> Array:
	var ar := w + 0.2
	var l: Array = []
	for s: float in [-0.5, 0.5]:
		l.append({"x": x + s * ar, "y": y, "w": w, "h": h, "kemer": true, "tur": 0})
	for o: Dictionary in l:
		_oyuk(k, o, 0.32, SEBEKE)
		_halka(k, o["x"], y + h, w * 0.5, 0.095, 0.02, MERMER)
	_denizlik(k, x, y, ar + w)
	k.tas(Vector3(x, y + 0.05, 0), Vector3(0.19, 0.1, 0.13), 0.02, MERMER, x)
	k.cubuk(Vector3(x, y + 0.1, 0.055), Vector3(x, y + h - 0.2, 0.055), 0.062, 0.054, 12, MERMER, x)
	k.cubuk(Vector3(x, y + h - 0.2, 0.055), Vector3(x, y + h - 0.07, 0.055), 0.056, 0.088, 12, MERMER, x)
	k.tas(Vector3(x, y + h - 0.035, 0), Vector3(0.24, 0.07, 0.15), 0.012, MERMER, x)
	_kemer(k, x, y + h, ar * 0.5 + w * 0.5 + 0.1, 0.24)
	return l


## Kapı: mermer söve (iki silmeli), lento, eşik ve iki basamak; kanatlar içeride, demir kuşaklı; lentonun üstünde baklava alınlık
static func _kapi(k: Ag, x: float, y: float, w: float, h: float) -> Array:
	var o := {"x": x, "y": y, "w": w, "h": h, "kemer": false, "tur": 2}
	var al := {"x": x, "y": y + h + 0.5, "w": w - 0.3, "h": 0.0, "kemer": true, "tur": 3}
	_oyuk(k, o, 0.34, TAHTA, MERMER)
	_oyuk(k, al, 0.1, BAKLAVA)
	_kemer(k, x, al["y"], (w - 0.3) * 0.5, 0.26)
	# Söve kesiti: [boşluktan uzaklık, çıkıntı]
	var ks := [Vector2(0.0, -0.03), Vector2(0.0, 0.05), Vector2(0.09, 0.05), Vector2(0.10, 0.075), Vector2(0.185, 0.075), Vector2(0.21, 0.115), Vector2(0.265, 0.115), Vector2(0.27, 0.0)]
	var v := 0.0
	for i in ks.size() - 1:
		var p: Vector2 = ks[i]
		var r: Vector2 = ks[i + 1]
		var v1 := v + p.distance_to(r)
		var X := w * 0.5
		var T := y + h
		var kk := [0.7 if p.y <= 0.0 else 1.0, 0.7 if r.y <= 0.0 else 1.0]
		k.q(Vector3(x + X + p.x, y, p.y), Vector3(x + X + r.x, y, r.y), Vector3(x + X + r.x, T + r.x, r.y), Vector3(x + X + p.x, T + p.x, p.y),
			[Vector2(0.2, v), Vector2(0.2, v1), Vector2(h + 0.2, v1), Vector2(h + 0.2, v)], MERMER, 1.0, [kk[0], kk[1], kk[1], kk[0]])
		k.q(Vector3(x - X - r.x, y, r.y), Vector3(x - X - p.x, y, p.y), Vector3(x - X - p.x, T + p.x, p.y), Vector3(x - X - r.x, T + r.x, r.y),
			[Vector2(0.2, v1), Vector2(0.2, v), Vector2(h + 0.2, v), Vector2(h + 0.2, v1)], MERMER, 2.0, [kk[1], kk[0], kk[0], kk[1]])
		k.q(Vector3(x - X - p.x, T + p.x, p.y), Vector3(x + X + p.x, T + p.x, p.y), Vector3(x + X + r.x, T + r.x, r.y), Vector3(x - X - r.x, T + r.x, r.y),
			[Vector2(-X * 0.6, v), Vector2(X * 0.6, v), Vector2(X * 0.6, v1), Vector2(-X * 0.6, v1)], MERMER, 3.0, [kk[0], kk[0], kk[1], kk[1]])
		v = v1
	k.silme(x - w * 0.5 - 0.33, x + w * 0.5 + 0.33, [Vector2(y + h + 0.27, 0.0), Vector2(y + h + 0.28, 0.12), Vector2(y + h + 0.34, 0.15), Vector2(y + h + 0.36, 0.21), Vector2(y + h + 0.42, 0.21), Vector2(y + h + 0.45, 0.0)], MERMER, 4.0)
	# Eşik ve basamak
	k.silme(x - w * 0.5 - 0.3, x + w * 0.5 + 0.3, [Vector2(y - 0.4, 0.3), Vector2(y - 0.02, 0.3), Vector2(y, 0.28), Vector2(y + 0.001, -0.34)], MERMER, 5.0)
	k.silme(x - w * 0.5 - 0.6, x + w * 0.5 + 0.6, [Vector2(y - 0.5, 0.66), Vector2(y - 0.165, 0.66), Vector2(y - 0.15, 0.64), Vector2(y - 0.149, 0.0)], KESME, 6.0)
	# Kanatlar: orta bini, üç demir kuşak, iri başlı çiviler, menteşe, halka
	var z := -0.34
	k.tas(Vector3(x, y + h * 0.5, z), Vector3(0.09, h - 0.02, 0.04), 0.012, TAHTA)
	for f: float in [0.13, 0.5, 0.87]:
		for s: float in [-1.0, 1.0]:
			var m := x + s * (w * 0.25 + 0.03)
			k.tas(Vector3(m, y + h * f, z), Vector3(w * 0.5 - 0.14, 0.085, 0.014), 0.005, DEMIR, 2.0)
			k.cubuk(Vector3(x + s * (w * 0.5 - 0.035), y + h * f - 0.09, z + 0.025), Vector3(x + s * (w * 0.5 - 0.035), y + h * f + 0.09, z + 0.025), 0.022, 0.022, 8, DEMIR)
			for j in 5:
				var u := x + s * (0.12 + j * (w * 0.5 - 0.24) / 4.0)
				k.cubuk(Vector3(u, y + h * f, z + 0.012), Vector3(u, y + h * f, z + 0.036), 0.021, 0.002, 8, DEMIR)
	for f: float in [0.24, 0.32, 0.4, 0.6, 0.68, 0.76]:      # kuşak aralarında kabaralar
		for s: float in [-1.0, 1.0]:
			for j in 3:
				var u := x + s * (0.16 + j * (w * 0.5 - 0.32) / 2.0)
				k.cubuk(Vector3(u, y + h * f, z - 0.002), Vector3(u, y + h * f, z + 0.02), 0.019, 0.002, 7, DEMIR)
	for s: float in [-1.0, 1.0]:      # halka tokmak: aynası, göbeği, sarkan halkası
		var c := Vector3(x + s * 0.17, y + h * 0.41, z)
		k.cubuk(c, c + Vector3(0, 0, 0.016), 0.062, 0.055, 12, DEMIR)
		k.cubuk(c + Vector3(0, 0, 0.0161), c + Vector3(0, 0, 0.0162), 0.055, 0.0, 12, DEMIR)
		k.cubuk(c + Vector3(0, 0, 0.012), c + Vector3(0, 0, 0.055), 0.024, 0.014, 8, DEMIR)
		var hm := c + Vector3(0, -0.07, 0.048)
		for i in 14:
			var a0 := TAU * i / 14.0
			var a1 := TAU * (i + 1) / 14.0
			k.cubuk(hm + Vector3(sin(a0) * 0.07, cos(a0) * 0.07, -0.012 * (1.0 - cos(a0))), hm + Vector3(sin(a1) * 0.07, cos(a1) * 0.07, -0.012 * (1.0 - cos(a1))), 0.0095, 0.0095, 6, DEMIR)
	return [o, al]


## Paye: pencerelerin arasında yere inen yassı destek; aynı örgü, tepesinde mermer başlık
static func _paye(k: Ag, x: float, y0: float, y1: float, yari: float) -> void:
	var w := 0.23
	var z := 0.13
	for g: Array in [[-w, z, w, z], [-w, 0.0, -w, z], [w, z, w, 0.0]]:
		var a := Vector3(x + float(g[0]), 0, g[1])
		var b := Vector3(x + float(g[2]), 0, g[3])
		var ua := x + float(g[0]) - (z if g[1] == 0.0 else 0.0)
		var ub := x + float(g[2]) + (z if g[3] == 0.0 else 0.0)
		k.q(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0),
			[Vector2(ua, y0), Vector2(ub, y0), Vector2(ub, y1), Vector2(ua, y1)], DUVAR, 99.0, [0.75 if g[1] == 0.0 else 1.0, 0.75 if g[3] == 0.0 else 1.0, 0.75 if g[3] == 0.0 else 1.0, 0.75 if g[1] == 0.0 else 1.0])
	k.silme(x - w - 0.03, x + w + 0.03, [Vector2(y1 - 0.02, 0.0), Vector2(y1 - 0.01, z + 0.02), Vector2(y1 + 0.07, z + 0.06), Vector2(y1 + 0.13, z + 0.06), Vector2(y1 + 0.2, 0.0)], MERMER, x)


## Testere dişi: köşesi dışarı bakan tuğla sırası
static func _disler(k: Ag, x0: float, x1: float, y: float, h: float, z := 0.0) -> void:
	var n := maxi(1, int((x1 - x0) / 0.2))
	var e := (x1 - x0) / n
	for i in n:
		var a := x0 + i * e
		var m := a + e * 0.5
		var u := a * 1.0
		k.q(Vector3(a, y, z), Vector3(m, y, z + e * 0.5), Vector3(m, y + h, z + e * 0.5), Vector3(a, y + h, z), [Vector2(u, 0), Vector2(u + 0.1, 0), Vector2(u + 0.1, h), Vector2(u, h)], TUGLA, y, [0.55, 1.0, 1.0, 0.55])
		k.q(Vector3(m, y, z + e * 0.5), Vector3(a + e, y, z), Vector3(a + e, y + h, z), Vector3(m, y + h, z + e * 0.5), [Vector2(u, 0), Vector2(u + 0.1, 0), Vector2(u + 0.1, h), Vector2(u, h)], TUGLA, y, [1.0, 0.55, 0.55, 1.0])
		k.q(Vector3(a, y, z), Vector3(a + e, y, z), Vector3(m, y, z + e * 0.5), Vector3(m, y, z + e * 0.5), [Vector2(u, 0), Vector2(u, 0), Vector2(u, 0), Vector2(u, 0)], TUGLA, y, [0.5, 0.5, 0.6, 0.6])


const KAT_SILME := [Vector2(0.0, 0.0), Vector2(0.01, 0.05), Vector2(0.09, 0.075), Vector2(0.12, 0.13), Vector2(0.21, 0.13), Vector2(0.25, 0.09), Vector2(0.29, 0.0)]
const SACAK := [Vector2(0.0, 0.1), Vector2(0.02, 0.17), Vector2(0.12, 0.22), Vector2(0.2, 0.33), Vector2(0.3, 0.42), Vector2(0.44, 0.44), Vector2(0.47, 0.42), Vector2(0.5, 0.0)]

static func _kay(ks: Array, y: float) -> Array:
	var l: Array = []
	for p: Vector2 in ks:
		l.append(p + Vector2(y, 0))
	return l


## Bir cephe. kolon: pencere sıralarının x'leri; kapi: kapının x'i (INF yok); m0/m1 uç gönyesi
static func _govde_yuzu(k: Ag, yari: float, kolon: Array, paye: Array, kapi: float, m0: float, m1: float) -> void:
	var bos: Array = []
	for x: float in kolon:
		var o := {"x": x, "y": 1.75, "w": 1.12, "h": 1.0, "kemer": true, "tur": 1}
		_pencere(k, o, 0.26)
		bos.append(o)
	var ust := kolon.duplicate()
	if kapi != INF:
		bos.append_array(_kapi(k, kapi, 0.55, 1.96, 2.78))
		ust.append(kapi)
	for x: float in ust:
		var o := {"x": x, "y": 6.2, "w": 1.3, "h": 1.9, "kemer": true, "tur": 0}
		_pencere(k, o, 0.26)
		bos.append(o)
		bos.append_array(_ikiz(k, x, 11.5, 0.62, 1.55))
	_duvar(k, yari, -0.5, 15.5, bos)
	# Subasman: dört sıra iri taş, üstü pahlı; kapıda kesilir
	var par: Array = [[-yari, yari, m0, m1]] if kapi == INF else [[-yari, kapi - 1.27, m0, 0.0], [kapi + 1.27, yari, 0.0, m1]]
	for p: Array in par:
		k.silme(p[0], p[1], [Vector2(-0.5, 0.1), Vector2(0.98, 0.1), Vector2(1.06, 0.0)], KESME, 1.0, p[2], p[3])
	for x: float in paye:
		_paye(k, x, 1.0, 10.02, yari)
		if kapi == INF or absf(x - kapi) > 1.27 + 0.36:
			k.tas(Vector3(x, 0.27, 0.08), Vector3(0.68, 1.54, 0.17), 0.03, KESME, x)
		else:      # kapının yanındaki paye: kaidesi basamağa dayanır
			k.tas(Vector3(x, 0.27, 0.0), Vector3(0.6, 1.54, 0.21), 0.03, KESME, x)
	for y: float in [5.02, 10.55]:
		k.silme(-yari, yari, _kay(KAT_SILME, y), MERMER, y, m0, m1)
	_disler(k, -yari, yari, 10.4, 0.14)
	k.q(Vector3(-yari, 14.55, 0.015), Vector3(yari, 14.55, 0.015), Vector3(yari, 15.08, 0.015), Vector3(-yari, 15.08, 0.015),
		[Vector2(-yari, 0.044), Vector2(yari, 0.044), Vector2(yari, 0.572), Vector2(-yari, 0.572)], BAKLAVA, 0.0)
	k.silme(-yari, yari, [Vector2(14.47, 0.0), Vector2(14.475, 0.05), Vector2(14.55, 0.05), Vector2(14.555, 0.015)], TUGLA, 3.0, m0, m1)
	k.silme(-yari, yari, [Vector2(15.08, 0.015), Vector2(15.085, 0.05), Vector2(15.15, 0.05), Vector2(15.155, 0.0)], TUGLA, 4.0, m0, m1)
	_disler(k, -yari, yari, 15.24, 0.15)
	_disler(k, -yari + 0.1, yari - 0.1, 15.52, 0.15, 0.1)
	k.silme(-yari, yari, [Vector2(15.38, 0.0), Vector2(15.39, 0.1), Vector2(15.8, 0.1)], TUGLA, 5.0, m0, m1)
	k.silme(-yari, yari, _kay(SACAK, 15.79), MERMER, 6.0, m0, m1)


## Kule yüzü; y0 altı gövdenin içinde kalıyorsa oradan başlar
static func _kule_yuzu(k: Ag, y0: float) -> void:
	var bos: Array = []
	for y: float in [3.0, 8.4, 14.9]:
		if y < y0:
			continue
		var o := {"x": 0.0, "y": y, "w": 0.72 if y < 5.0 else 1.05, "h": 0.9 if y < 5.0 else 1.5, "kemer": true, "tur": 1 if y < 5.0 else 0}
		_pencere(k, o, 0.26)
		bos.append(o)
	for x: float in [-1.75, 1.75]:
		bos.append_array(_ikiz(k, x, 21.3, 0.66, 1.75))
	_duvar(k, 4.0, y0, 25.8, bos)
	if y0 < 0.0:
		k.silme(-4.0, 4.0, [Vector2(-0.5, 0.1), Vector2(0.98, 0.1), Vector2(1.06, 0.0)], KESME, 1.0, 1.0, 1.0)
	for y: float in [6.9, 13.3, 20.3]:
		if y > y0:
			k.silme(-4.0, 4.0, _kay(KAT_SILME, y), MERMER, y, 1.0, 1.0)
	_disler(k, -4.0, 4.0, 20.15, 0.14)
	_disler(k, -4.0, 4.0, 25.72, 0.15)
	k.silme(-4.0, 4.0, [Vector2(25.86, 0.0), Vector2(25.87, 0.1), Vector2(26.33, 0.1)], TUGLA, 5.0, 1.0, 1.0)
	_disler(k, -3.9, 3.9, 26.02, 0.15, 0.1)
	k.silme(-4.0, 4.0, _kay(SACAK, 26.3), MERMER, 6.0, 1.0, 1.0)


static func _yuz(k: Ag, org: Vector3, yaw: float) -> void:
	k.xf = Transform3D(Basis(Vector3.UP, yaw), org)


## Seki: taş döşemeli kaide (üstü yerel y 0,25), kenarında yuvarlatılmış kapak taşı; kapının önünde bahçeye inen basamaklar
static func _seki(k: Ag, x0: float, x1: float, z0: float, z1: float, dip: float) -> void:
	k.xf = Transform3D.IDENTITY
	var Y := 0.25
	k.q(Vector3(x0, Y, z1), Vector3(x1, Y, z1), Vector3(x1, Y, z0), Vector3(x0, Y, z0), [Vector2(z1, x0), Vector2(z1, x1), Vector2(z0, x1), Vector2(z0, x0)], DOSEME)
	for g: Array in [[Vector3((x0 + x1) * 0.5, 0, z1), 0.0, (x1 - x0) * 0.5], [Vector3((x0 + x1) * 0.5, 0, z0), PI, (x1 - x0) * 0.5], [Vector3(x0, 0, (z0 + z1) * 0.5), -PI * 0.5, (z1 - z0) * 0.5], [Vector3(x1, 0, (z0 + z1) * 0.5), PI * 0.5, (z1 - z0) * 0.5]]:
		_yuz(k, g[0], g[1])
		var y: float = g[2]
		k.silme(-y, y, [Vector2(dip, 0.0), Vector2(Y - 0.15, 0.0)], KESME, 2.0, 1.0, 1.0)
		k.silme(-y, y, [Vector2(Y - 0.15, 0.0), Vector2(Y - 0.145, 0.045), Vector2(Y - 0.03, 0.06), Vector2(Y - 0.004, 0.045), Vector2(Y + 0.002, 0.0), Vector2(Y + 0.002, -0.32)], KESME, 5.0, 1.0, 1.0)
	_yuz(k, Vector3(x0, 0, 0), -PI * 0.5)
	for i in 5:
		var yb := Y - 0.17 * (i + 1)
		if yb < dip + 0.1:
			break
		var zb := 0.38 * (i + 1)
		k.silme(-1.5 - 0.1 * i, 1.5 + 0.1 * i, [Vector2(yb - 0.4, zb), Vector2(yb - 0.03, zb), Vector2(yb - 0.004, zb - 0.012), Vector2(yb, zb - 0.035), Vector2(yb + 0.001, zb - 0.45)], KESME, 7.0 + i)


## o: sarayın yerel sıfırı (dünya); dip: sekinin altı (yerel y); INF ise seki yok
static func kur(parent: Node3D, o: Vector3, dip := INF) -> MeshInstance3D:
	var k := Ag.new()
	_yuz(k, Vector3(-13, 0, 1), -PI * 0.5)
	_govde_yuzu(k, 6.0, [-4.2, 2.05, 4.4], [-2.72, 0.72, 3.22], -1.0, 0.0, 1.0)
	_yuz(k, Vector3(4, 0, -7), PI)
	_govde_yuzu(k, 9.0, [-7.2, -4.4, -1.6, 1.1, 6.9], [-5.8, -3.0, -0.25, 2.28, 5.72], 4.0, 1.0, 0.0)
	_yuz(k, Vector3(13, 0, 0), PI * 0.5)
	_govde_yuzu(k, 7.0, [-5.4, -2.7, 0.0, 2.7, 5.4], [-4.05, -1.35, 1.35, 4.05], INF, 1.0, 1.0)
	_yuz(k, Vector3(0, 0, 7), 0.0)
	_govde_yuzu(k, 13.0, [-11.0, -8.25, -5.5, -2.75, 0.0, 2.75, 5.5, 8.25, 11.0], [-9.62, -6.87, -4.12, -1.37, 1.37, 4.12, 6.87, 9.62], INF, 1.0, 1.0)
	_yuz(k, Vector3(-13, 0, -9), -PI * 0.5)
	_kule_yuzu(k, -0.5)
	_yuz(k, Vector3(-9, 0, -13), PI)
	_kule_yuzu(k, -0.5)
	_yuz(k, Vector3(-5, 0, -9), PI * 0.5)
	_kule_yuzu(k, -0.5)
	_yuz(k, Vector3(-9, 0, -5), 0.0)
	_kule_yuzu(k, 15.6)
	k.xf = Transform3D.IDENTITY      # saçakların üstü (damın altı görünmesin)
	for r: Array in [[-13.0, 13.0, -7.0, 7.0, 16.28], [-13.0, -5.0, -13.0, -5.0, 26.79]]:
		k.q(Vector3(r[0], r[4], r[3]), Vector3(r[1], r[4], r[3]), Vector3(r[1], r[4], r[2]), Vector3(r[0], r[4], r[2]), [Vector2(r[0], r[3]), Vector2(r[1], r[3]), Vector2(r[1], r[2]), Vector2(r[0], r[2])], DOSEME)
	if dip != INF:
		_seki(k, -15.0, 15.0, -14.2, 11.0, dip)
	var mi := MeshInstance3D.new()
	mi.name = "SarayCephesi"
	mi.mesh = k.ag()
	mi.material_override = malzeme()
	mi.position = o
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi

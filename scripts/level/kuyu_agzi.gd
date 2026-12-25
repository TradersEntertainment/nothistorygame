extends RefCounted
## Kuyu ağzı (ortak parça): elle yontulmuş, boyu ve eni birbirinden farklı taşlardan örülü duvar; üstünde ipin yüzyıllarca
## oluk açtığı ağız taşları; dibinde yosun, su dökülen yanda ıslaklık. İçi aşağı doğru derin görünür (diskte ışın izlenir:
## örme taş, karanlık, dipte su ve göğün yansıması). Tek ağ + tek disk.
const TASLAR := [Color("b3a384"), Color("a59476"), Color("bbae92"), Color("9b8d76"), Color("a88e6d"), Color("92877a")]
const HARC := Color("7c6f5a")
const YOSUN := Color("56602f")
const OLUK := [[0.32, 0.030, 0.045], [0.55, 0.018, 0.035], [2.05, 0.022, 0.04], [3.3, 0.028, 0.045], [3.62, 0.016, 0.03], [4.9, 0.02, 0.04]]      # [açı, derinlik, yarı en]
const DOKUL := [0.44, 3.45]      # suyun döküldüğü yanlar (açı)
const DISK_Y := 0.1

static var _kes := {}


static func _yay(t: float) -> float:      # kenar yuvarlağı: 0 (kenar) → 1 (yüz)
	t = clampf(t, 0.0, 1.0)
	return sqrt(1.0 - (1.0 - t) * (1.0 - t))


static func _izgara(st: SurfaceTool, p: PackedVector3Array, c: PackedColorArray, nu: int, nv: int, bas: int, ters := false) -> int:
	for j in nv:
		for i in nu:
			var du := p[j * nu + mini(i + 1, nu - 1)] - p[j * nu + maxi(i - 1, 0)]
			var dv := p[mini(j + 1, nv - 1) * nu + i] - p[maxi(j - 1, 0) * nu + i]
			var n := du.cross(dv)
			n = n.normalized() if n.length_squared() > 1e-14 else Vector3.UP
			st.set_normal(-n if ters else n)
			st.set_color(c[j * nu + i])
			st.add_vertex(p[j * nu + i])
	for j in nv - 1:
		for i in nu - 1:
			var q := bas + j * nu + i
			for t: int in ([q, q + 1, q + nu + 1, q, q + nu + 1, q + nu] if ters else [q, q + nu + 1, q + 1, q, q + nu, q + nu + 1]):
				st.add_index(t)
	return bas + nu * nv


static func _islak(a: float, y: float, g: float) -> float:
	var w := smoothstep(0.26, 0.0, y + g * 0.16) * 0.8
	for d: float in DOKUL:
		var f := angle_difference(a, d) / 0.3
		w = maxf(w, exp(-f * f) * (0.55 + 0.45 * smoothstep(0.8, 0.0, y)) * clampf(0.75 + g * 1.5, 0.0, 1.0))
	return w


## R: dış, r: iç yarıçap, h: ağzın yüksekliği
static func ag(tohum: int, R := 0.76, r := 0.57, h := 0.8) -> ArrayMesh:
	var ad := "%d|%.2f|%.2f|%.2f" % [tohum, R, r, h]
	if _kes.has(ad):
		return _kes[ad]
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 3.2
	nz.fractal_octaves = 3
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bas := [0]                     # dizide: lambda sayıyı kopyalar
	var kap := 0.145                   # ağız taşının kalınlığı
	var ust := h - kap
	# --- harç gövdesi: taşların ardında, dışta ve içte
	for ic in 2:
		var p := PackedVector3Array()
		var c := PackedColorArray()
		for j in 11:
			var y := lerpf(-0.04, ust + 0.03, j / 10.0)
			for i in 73:
				var a := TAU * (i % 72) / 72.0
				var g := nz.get_noise_3d(sin(a) * 2.0, y * 2.0, cos(a) * 2.0 + ic * 9.0)
				var rr := (R - 0.026 + g * 0.012) if ic == 0 else (r + 0.03 + g * 0.008)
				p.append(Vector3(sin(a) * rr, y, cos(a) * rr))
				var k := HARC.darkened(clampf(0.16 - g * 0.5, 0.0, 0.5)).lerp(YOSUN, clampf(smoothstep(0.5, 0.0, y) * (0.35 + 1.4 * g), 0.0, 0.7))
				if ic == 1:
					k = k.darkened(0.35 + 0.45 * smoothstep(ust, 0.0, y))
				k.a = _islak(a, y, g)
				c.append(k)
		bas[0] = _izgara(st, p, c, 73, 11, bas[0], ic == 1)
	# --- örgü: sıraların boyu, taşların eni değişir
	var dizi := func(yuz_r: float, sira_boy: Array, y0: float, en0: float, en1: float, ic: bool, nus: Array, nvs: Array) -> void:
		var y := y0
		for s in sira_boy.size():
			var boy: float = sira_boy[s]
			var enler: Array = []
			var top := 0.0
			while top < TAU * yuz_r - en0 * 0.6:
				var e := rn.randf_range(en0, en1) * (1.0 if rn.randf() < 0.8 else 0.72)
				enler.append(e)
				top += e
			var a := rn.randf() * TAU
			for e: float in enler:
				var da: float = e / top * TAU
				_tas(st, nz, rn, a, a + da, y, y + boy, yuz_r, ic, nus, nvs, bas[0], float(s))
				bas[0] += nus.size() * nvs.size()
				a += da
			y += boy
	var boylar: Array = []
	var kalan := ust
	for o: float in [0.30, 0.22, 0.27, 0.21]:
		boylar.append(o * ust)
		kalan -= o * ust
	dizi.call(R, boylar, 0.0, 0.2, 0.44, false, [-1.0, -0.94, -0.82, -0.5, -0.15, 0.2, 0.55, 0.84, 0.95, 1.0], [-1.0, -0.88, -0.62, -0.15, 0.3, 0.68, 0.9, 1.0])
	dizi.call(r, [ust * 0.26, ust * 0.24, ust * 0.26, ust * 0.24], 0.0, 0.24, 0.42, true, [-1.0, -0.9, -0.5, 0.0, 0.5, 0.9, 1.0], [-1.0, -0.82, -0.3, 0.3, 0.82, 1.0])
	# --- ağız taşları
	var kes := [[R - 0.05, 0.0], [R + 0.004, 0.006], [R + 0.022, 0.03], [R + 0.024, 0.075], [R + 0.014, 0.115], [R - 0.018, 0.139], [R - 0.07, 0.145], [(R + r) * 0.5, 0.146],
		[r + 0.045, 0.141], [r + 0.012, 0.126], [r - 0.006, 0.098], [r - 0.01, 0.05], [r - 0.004, 0.012], [r + 0.04, 0.0]]
	var mer := Vector2((R + r) * 0.5, 0.07)
	for tur in 2:      # 0: taşların arasını dolduran harç halkası, 1: taşlar
		var n := 1 if tur == 0 else 8
		var a := 0.9
		var pay: Array = []
		var top := 0.0
		for i in n:
			pay.append(rn.randf_range(0.72, 1.3))
			top += float(pay[-1])
		for i in n:
			var a1: float = a + float(pay[i]) / top * TAU
			var nu := 73 if tur == 0 else 15
			var ton: Color = (TASLAR[rn.randi() % TASLAR.size()] as Color).lerp(TASLAR[2], 0.35)
			var yk := rn.randf_range(-0.008, 0.007) if tur == 1 else -0.022
			var eg := rn.randf_range(-0.012, 0.012) if tur == 1 else 0.0
			var p := PackedVector3Array()
			var c := PackedColorArray()
			for q: Array in kes:
				for u in nu:
					var t := float(u) / (nu - 1)
					t = 0.5 + 0.5 * signf(t - 0.5) * pow(absf(t - 0.5) * 2.0, 0.72) if tur == 1 else t      # uçlara doğru sık
					var pa := lerpf(a, a1, t)
					var uc := minf(t, 1.0 - t) * (a1 - a) * mer.x
					var yv := _yay((uc - 0.004) / 0.028) if tur == 1 else 1.0
					var v := Vector2(q[0], q[1])
					v = mer + (v - mer) * ((0.80 + 0.20 * yv) if tur == 1 else 0.86)
					var dn := Vector3(sin(pa) * v.x, v.y, cos(pa) * v.x)
					var g := nz.get_noise_3dv(dn * 1.6 + Vector3(i * 3.0, 0, 0))
					var ol := 0.0
					for l: Array in OLUK:
						var f := angle_difference(pa, l[0]) / float(l[2])
						ol += float(l[1]) * exp(-f * f)
					var kiy := smoothstep(r + 0.12, r + 0.02, v.x) * smoothstep(0.02, 0.09, v.y)
					var kir_ := maxf(0.0, nz.get_noise_3dv(dn * 2.6 + Vector3(0, 7.0, 0)) - 0.16) * smoothstep(R - 0.05, R, v.x) * smoothstep(0.05, 0.12, v.y)
					v.x += (ol * kiy + g * 0.012 - kir_ * 0.10) if tur == 1 else 0.0
					v.y += (-ol * 0.6 * kiy + g * 0.010 - kir_ * 0.06 + yk + eg * (t - 0.5)) if tur == 1 else 0.0
					var ap := pa if tur == 0 else pa + (0.004 / mer.x) * (1.0 if t < 0.5 else -1.0) * (1.0 if uc < 0.01 else 0.0)
					p.append(Vector3(sin(ap) * v.x, ust + v.y, cos(ap) * v.x))
					var k := ton.darkened(clampf(0.06 - g * 0.55, 0.0, 0.4)) if tur == 1 else HARC.darkened(0.3)
					k = k.darkened(0.30 * (1.0 - yv))
					k = k.lerp(Color("6d604b"), clampf(ol * kiy * 30.0, 0.0, 0.75))
					k = k.lightened(0.06 * smoothstep(0.12, 0.14, v.y) * (1.0 - clampf(ol * 30.0, 0.0, 1.0)))
					k = k.lerp(YOSUN, clampf((nz.get_noise_3dv(dn * 1.1 + Vector3(0, 0, 21.0)) - 0.14) * 2.2, 0.0, 0.42) * smoothstep(0.12, 0.05, v.y))
					if v.x < r + 0.02:
						k = k.darkened(0.3 * smoothstep(0.12, 0.0, v.y))
					k.a = maxf(_islak(pa, ust + v.y, g) * 0.75, clampf(ol * kiy * 14.0, 0.0, 0.6))
					c.append(k)
			bas[0] = _izgara(st, p, c, nu, kes.size(), bas[0])
			a = a1
	var m := st.commit()
	m.surface_set_material(0, _mal())
	_kes[ad] = m
	return m


static func _tas(st: SurfaceTool, nz: FastNoiseLite, rn: RandomNumberGenerator, a0: float, a1: float, y0: float, y1: float, R: float, ic: bool, nus: Array, nvs: Array, bas: int, sira: float) -> void:
	var der := rn.randf_range(0.006, 0.012)
	var hx := (a1 - a0) * R * 0.5 - der * 0.5
	var hy := (y1 - y0) * 0.5 - der * 0.5
	var am := (a0 + a1) * 0.5
	var ym := (y0 + y1) * 0.5
	var kose := minf(0.034, minf(hx, hy) * 0.6)
	var cik := rn.randf_range(-0.012, 0.010)          # yüzün örgüden çıkıklığı
	var yat := Vector2(rn.randf_range(-0.03, 0.03), rn.randf_range(-0.05, 0.05))
	var don := rn.randf_range(-0.035, 0.035)
	var ton: Color = (TASLAR[rn.randi() % TASLAR.size()] as Color).lerp(TASLAR[rn.randi() % TASLAR.size()], rn.randf() * 0.6)
	ton = ton.darkened(rn.randf() * 0.12)
	var fz := rn.randf() * 40.0
	var p := PackedVector3Array()
	var c := PackedColorArray()
	for v: float in nvs:
		for u: float in nus:
			var q := Vector2(u * hx, v * hy)
			var k := Vector2(absf(q.x) - (hx - kose), absf(q.y) - (hy - kose))
			if k.x > 0.0 and k.y > 0.0 and k.length() > kose:
				k = k.normalized() * kose
				q = Vector2(signf(q.x) * (hx - kose + k.x), signf(q.y) * (hy - kose + k.y))
			var e := minf(hx - absf(q.x), hy - absf(q.y))
			if k.x > 0.0 and k.y > 0.0:
				e = kose - k.length()
			q = q.rotated(don * smoothstep(0.0, 0.03, e) * 0.5)
			var g := nz.get_noise_3d(q.x * 2.0 + fz, q.y * 2.0, sira * 5.0)
			var gi := nz.get_noise_3d(q.x * 6.0 + fz, q.y * 6.0 + 30.0, sira)
			var a := am + q.x / R
			# alt ve üst kenar cetvel gibi değil: sıra çizgisi hafifçe dalgalanır
			var y := ym + q.y + nz.get_noise_3d(sin(a) * 1.3, y0 * 4.0 if v < 0.0 else y1 * 4.0, cos(a) * 1.3) * 0.02 * (1.0 if y0 > 0.01 or v > 0.0 else 0.0) * (0.0 if ic else 1.0)
			var der_ := 0.034 * (1.0 - _yay(e / 0.03)) - cik * smoothstep(0.0, 0.02, e) - (g * 0.02 + gi * 0.012 + q.x * yat.x + q.y * yat.y) * smoothstep(0.0, 0.03, e)
			var rr := R + der_ if ic else R - der_
			p.append(Vector3(sin(a) * rr, y, cos(a) * rr))
			var w := Vector3(sin(a), y, cos(a))
			var yo := nz.get_noise_3dv(w * 1.2 + Vector3(0, 0, 50.0))
			var col := ton.darkened(clampf(0.08 - g * 0.6 - gi * 0.25, 0.0, 0.45)).darkened(0.34 * (1.0 - smoothstep(0.0, 0.022, e)))
			col = col.lerp(YOSUN, clampf(smoothstep(0.42, 0.02, y + yo * 0.35) * (0.34 + yo * 1.7) + (0.2 if e < 0.012 and y < 0.5 else 0.0), 0.0, 0.8))
			col = col.lerp(Color("4c4436"), 0.45 * smoothstep(0.07, 0.0, y))      # toprak çizgisi
			if ic:
				col = col.lerp(YOSUN.darkened(0.2), clampf(0.3 + yo * 1.2, 0.0, 0.6)).darkened(0.12 + 0.62 * smoothstep(0.66, 0.08, y))
			col.a = 0.55 if ic else _islak(a, y, g)
			c.append(col)
	_izgara(st, p, c, nus.size(), nvs.size(), bas, ic)


static func _mal() -> ShaderMaterial:
	if _kes.has("mal"):
		return _kes["mal"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float uz = smoothstep(9.0, 3.0, -VERTEX.z);
	float iri = n3(lp * 9.0) * 0.6 + n3(lp * 21.0) * 0.4;
	float ince = n3(lp * 58.0) * 0.55 + n3(lp * 120.0) * 0.45;
	c *= 0.70 + 0.52 * iri;
	c *= mix(1.0, 0.70 + 0.60 * ince, uz);
	float benek = smoothstep(0.70, 0.80, n3(lp * 34.0 + 5.0)) * uz;      // küçük oyuklar
	c *= 1.0 - 0.42 * benek;
	float liken = smoothstep(0.66, 0.76, n3(lp * 13.0 + 31.0)) * smoothstep(0.35, 0.65, ince);
	c = mix(c, vec3(0.42, 0.40, 0.29), liken * 0.35);
	float w = clamp(COLOR.a + (iri - 0.5) * 0.5 * step(0.05, COLOR.a), 0.0, 1.0);
	c *= mix(1.0, 0.50, w);
	ALBEDO = c;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n3(lp * 46.0) - 0.5, n3(lp * 46.0 + 9.0) - 0.5, n3(lp * 46.0 + 17.0) - 0.5, 0.0)).xyz * 0.5 * uz * (1.0 - 0.5 * w));
	ROUGHNESS = mix(0.94, 0.42, w);
	SPECULAR = mix(0.15, 0.45, w);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_kes["mal"] = m
	return m


## Ağzın içindeki derinlik: disk üstünde ışın izlenir (silindir duvar, dipte su). ip: kuyuya inen ipin yeri (x, z) ya da INF
static func _derin(r: float, h: float, dip: float, ip: Vector2) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float r; uniform float agiz; uniform float dip; uniform vec2 ip; uniform vec3 gok = vec3(0.30, 0.36, 0.42);
varying vec3 lp; varying vec3 lc;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1,0)), f.x), mix(h(i + vec2(0,1)), h(i + vec2(1,1)), f.x), f.y); }
void vertex() { lp = VERTEX; lc = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(lp - lc);
	float A = dot(d.xz, d.xz) + 1e-6; float B = dot(lp.xz, d.xz); float C = dot(lp.xz, lp.xz) - r * r;
	float t = (-B + sqrt(max(B * B - A * C, 0.0))) / A;
	float ts = (dip - lp.y) / min(d.y, -1e-4);
	vec3 c;
	if (ts < t) {
		vec3 q = lp + d * ts;
		vec2 dal = vec2(n2(q.xz * 9.0 + TIME * 0.35), n2(q.zx * 8.0 - TIME * 0.3)) - 0.5;
		vec3 y = vec3(d.x + dal.x * 0.06, -d.y, d.z + dal.y * 0.06);
		vec2 g = q.xz + y.xz * ((agiz - dip) / max(y.y, 1e-3));
		c = vec3(0.010, 0.014, 0.014) + gok * 0.55 * smoothstep(r, r * 0.9, length(g));
	} else {
		vec3 q = lp + d * t;
		float a = atan(q.x, q.z);
		float sy = q.y / 0.19 + 0.2 * n2(vec2(a * 2.0, 3.0));
		float sx = a * r / 0.33 + h(vec2(floor(sy), 4.0)) * 3.0;
		vec2 f = vec2(fract(sx), fract(sy));
		float ke = min(min(f.x, 1.0 - f.x) * 1.7, min(f.y, 1.0 - f.y));
		float g = n2(vec2(a * 14.0, q.y * 20.0));
		c = vec3(0.17, 0.155, 0.115) * (0.6 + 0.5 * h(floor(vec2(sx, sy)))) * (0.7 + 0.6 * g) * mix(0.4, 1.0, smoothstep(0.02, 0.14, ke + 0.05 * g));
		c = mix(c, vec3(0.045, 0.06, 0.02), 0.55 * smoothstep(0.45, 0.75, n2(vec2(a * 3.0, q.y * 3.0))));
		float k = clamp((q.y - dip) / (agiz - dip), 0.0, 1.0);
		c *= 0.03 + 0.97 * k * k * k;
	}
	if (ip.x < 90.0) {      // ip
		vec2 o = lp.xz - ip;
		float ti = max(-dot(o, d.xz) / A, 0.0);
		vec3 q = lp + d * ti;
		if (length(q.xz - ip) < 0.017 && ti < min(t, ts)) {
			float k = clamp((q.y - dip) / (agiz - dip), 0.0, 1.0);
			c = vec3(0.20, 0.155, 0.085) * (0.75 + 0.25 * sin(q.y * 160.0)) * (0.05 + 0.95 * k * k);
		}
	}
	ALBEDO = c;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("r", r)
	m.set_shader_parameter("agiz", h)
	m.set_shader_parameter("dip", dip)
	m.set_shader_parameter("ip", ip)
	return m


## Yerdeki ıslak halka: dökülen suyun koyulttuğu taş (saydam leke, kenarı dağınık)
static func _leke(tohum: int, R: float, y: float) -> MeshInstance3D:
	var nz := FastNoiseLite.new()
	nz.seed = tohum + 3
	nz.frequency = 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hl := [0.0, 0.06, 0.16, 0.3, 0.48, 0.7, 0.95]
	for q: float in hl:
		for i in 73:
			var a := TAU * (i % 72) / 72.0
			var u := R + 0.24 + 0.16 * nz.get_noise_2d(sin(a) * 2.0, cos(a) * 2.0)
			for d: float in DOKUL:
				var f := angle_difference(a, d) / 0.42
				u += 0.62 * exp(-f * f)
			var rr := lerpf(R - 0.05, maxf(u, R + 0.08), q)
			var g := nz.get_noise_2d(sin(a) * rr * 3.0, cos(a) * rr * 3.0)
			var c := Color("2f2a20").lerp(Color("3c4122"), clampf(smoothstep(0.3, 0.0, q) * (0.5 + 1.5 * g), 0.0, 0.8))
			c.a = clampf((1.0 - smoothstep(0.35, 0.95, q + g * 0.5)) * 0.62, 0.0, 0.7)
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(sin(a) * rr, y, cos(a) * rr))
	for j in hl.size() - 1:
		for i in 72:
			var p := j * 73 + i
			for v: int in [p, p + 74, p + 1, p, p + 73, p + 74]:
				st.add_index(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.45
	m.metallic_specular = 0.4
	var mi := MeshInstance3D.new()
	mi.name = "IslakYer"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	return mi


## Bütün ağız: örgü + derinlik diski + ıslak yer. yer_y: çevredeki döşemenin üstü (leke bunun 6 mm üstünde; INF: leke yok)
static func kur(parent: Node3D, tohum: int, opt := {}) -> MeshInstance3D:
	var R: float = opt.get("R", 0.76)
	var r: float = opt.get("r", 0.57)
	var h: float = opt.get("h", 0.8)
	var mi := MeshInstance3D.new()
	mi.name = "KuyuAgzi"
	mi.mesh = ag(tohum, R, r, h)
	parent.add_child(mi)
	var dm := CylinderMesh.new()
	dm.top_radius = r + 0.035
	dm.bottom_radius = r + 0.035
	dm.height = 0.002
	dm.radial_segments = 32
	dm.rings = 1
	var di := MeshInstance3D.new()
	di.name = "KuyuIci"
	di.mesh = dm
	di.material_override = _derin(r + 0.03, h - DISK_Y, float(opt.get("dip", -5.0)) - DISK_Y, opt.get("ip", Vector2(99, 99)))      # yükseklikler diskin yerelinde
	di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	di.set_meta("no_walk", true)
	mi.add_child(di)
	di.position.y = DISK_Y
	if float(opt.get("yer_y", INF)) < 1.0e6:
		mi.add_child(_leke(tohum, R, float(opt["yer_y"]) + 0.006))
	return mi


## Yol boyunca yuvarlak kesitli ağ (ip, demir çubuk). burgu > 0: ip gibi bükümlü renk
static func _boru(st: SurfaceTool, bas: int, yol: PackedVector3Array, yc: float, renk: Color, burgu := 0.0) -> int:
	const S := 8
	var p := PackedVector3Array()
	var c := PackedColorArray()
	var s := 0.0
	var yan := Vector3.ZERO
	for i in yol.size():
		var t := (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]).normalized()
		if i == 0:
			yan = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.UP).normalized()
		else:
			yan = (yan - t * yan.dot(t)).normalized()
			s += yol[i].distance_to(yol[i - 1])
		var b := t.cross(yan)
		for k in S + 1:
			var a := TAU * (k % S) / S
			var bk := 0.5 + 0.5 * sin(a * 2.0 + s * burgu)
			p.append(yol[i] + (yan * cos(a) + b * sin(a)) * yc * (1.0 + (0.10 * bk if burgu > 0.0 else 0.0)))
			var k_ := renk.darkened(0.42 * (1.0 - bk) if burgu > 0.0 else 0.0)
			k_.a = 0.0
			c.append(k_)
	return _izgara(st, p, c, S + 1, yol.size(), bas)


## Kuyunun üstü: iki dikme, kiriş, demir askılı oluklu makara; ip makaradan ağza iner, öteki ucu dikmeye dolanıp bağlıdır.
## ip_x: ipin indiği yer (z = 0). Dikmeler ağız taşlarına gömülü: x = ±dx
static func makara(parent: Node3D, ip_x := 0.1, dx := 0.7, boy := 1.95) -> MeshInstance3D:
	var ag_ := Color("6b4c30")
	load("res://scripts/level/mutfak.gd").direkler(parent, [[Vector3(-dx, -0.05, 0), Vector3(-dx, boy + 0.09, 0), 0.066], [Vector3(dx, -0.05, 0), Vector3(dx, boy + 0.07, 0), 0.064],
		[Vector3(-dx - 0.2, boy, 0.0), Vector3(dx + 0.19, boy + 0.012, 0.0), 0.056]], ag_, 4433)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var o := Vector3(0, boy - 0.215, 0)
	var demir := Color("3b3633")
	var ip := Color("a48a60")
	# kirişi saran demir askı ve mil
	var hal := PackedVector3Array()
	for i in 17:
		var a := TAU * i / 16.0
		hal.append(Vector3(0, boy + 0.006 + cos(a) * 0.066, sin(a) * 0.066))
	n = _boru(st, n, hal, 0.0075, demir)
	for s: float in [-1.0, 1.0]:
		n = _boru(st, n, PackedVector3Array([Vector3(0, boy - 0.01, s * 0.066), Vector3(0, boy - 0.07, s * 0.05), Vector3(0, boy - 0.13, s * 0.036), o + Vector3(0, -0.022, s * 0.036)]), 0.0085, demir)
	n = _boru(st, n, PackedVector3Array([o + Vector3(0, 0, -0.05), o + Vector3(0, 0, 0.05)]), 0.011, demir)
	# makara: ortası oluklu ağaç teker
	var R := absf(ip_x) - 0.013
	var kes := [[0.012, -0.024], [R * 0.5, -0.026], [R + 0.014, -0.022], [R + 0.018, -0.016], [R + 0.002, -0.009], [R, 0.0], [R + 0.002, 0.009], [R + 0.018, 0.016], [R + 0.014, 0.022], [R * 0.5, 0.026], [0.012, 0.024]]
	var p := PackedVector3Array()
	var c := PackedColorArray()
	for q: Array in kes:
		for i in 25:
			var a := TAU * (i % 24) / 24.0
			p.append(o + Vector3(cos(a) * float(q[0]), sin(a) * float(q[0]), q[1]))
			var k := Color("5b3f27").darkened(0.18 * absf(sin(a * 4.0)) + (0.3 if absf(float(q[1])) < 0.01 else 0.0))
			k.a = 0.0
			c.append(k)
	n = _izgara(st, p, c, 25, kes.size(), n)
	# ip: ağızdan yukarı, makaranın üstünden, dikmeye inip üç kez dolanır; ucu sarkar
	var yol := PackedVector3Array()
	for i in 40:
		yol.append(Vector3(ip_x, lerpf(DISK_Y - 0.02, o.y, i / 40.0), 0))
	for i in 13:
		var a := PI * i / 12.0 * 1.12
		yol.append(o + Vector3(cos(a), sin(a), 0) * absf(ip_x))
	var bag := Vector3(-dx, 1.12, 0)
	var ba := yol[-1]
	var var_ := bag + Vector3(0.02, 0.03, 0.079)
	for i in range(1, 16):
		var t := i / 15.0
		yol.append(ba.lerp(var_, t) + Vector3(0, -0.03 * sin(PI * t), 0))
	for i in range(1, 49):
		var a := PI * 0.5 + TAU * i / 16.0
		yol.append(bag + Vector3(cos(a) * 0.079, 0.03 - i * 0.0018, sin(a) * 0.079))
	for i in range(1, 9):
		yol.append(bag + Vector3(0.012 * sin(i * 0.9), -0.056 - i * 0.028, 0.079 + 0.006 * i * (1.0 - i / 10.0)))
	n = _boru(st, n, yol, 0.0125, ip, 190.0)
	var m := st.commit()
	m.surface_set_material(0, _mal())
	var mi := MeshInstance3D.new()
	mi.name = "Makara"
	mi.mesh = m
	parent.add_child(mi)
	return mi

extends RefCounted
## Edirne Sarayı bahçesinin yakından görülen parçaları (edirne_palace.gd): ulu çınar, silmeli mermer havuz kenarı, kıpırdayan
## havuz suyu, kaideli ve yastıklı köşk dikmesi, perdahlı sıva (altında toz, üstünde kalem işi kuşak), oluklu kiremit.
## Eskiden: çatalsız çubuk dallı ağaç, dört beyaz kutu, düz mavi levha, düz kare dikme, dökük sıva dokusu, ızgara çizgili dam.

const Gemi := preload("res://scripts/level/gemi.gd")
const Kume := preload("res://scripts/level/agac_kume.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

const GUR := """
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
"""

static var _m := {}


static func _mat(ad: String, kod: String) -> ShaderMaterial:
	if not _m.has(ad):
		var sh := Shader.new()
		sh.code = kod.replace("//GUR", GUR)
		var m := ShaderMaterial.new()
		m.shader = sh
		_m[ad] = m
	return _m[ad]


# ---------------------------------------------------------------- ulu çınar

## Çınar kabuğu: levha levha dökülen, krem, zeytin ve boz lekeli
const KABUK := """shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
varying vec3 yp;
//GUR
void vertex() { yp = VERTEX; }
void fragment() {
	float a = atan(yp.z, yp.x);
	vec2 q = vec2(UV.x * 3.0, yp.y * 1.15);
	float l = gur(q * vec2(1.6, 1.3) + 3.0) * 0.65 + gur(q * vec2(4.0, 3.2)) * 0.35;
	vec3 c = mix(vec3(0.135, 0.105, 0.068), vec3(0.245, 0.205, 0.135), smoothstep(0.3, 0.5, l));
	c = mix(c, vec3(0.42, 0.37, 0.255), smoothstep(0.57, 0.63, l));
	c = mix(c, vec3(0.20, 0.215, 0.115), 0.6 * smoothstep(0.62, 0.7, gur(q * 1.1 + 17.0)));
	c *= 0.82 + 0.3 * gur(vec2(UV.x * 26.0, yp.y * 3.2));
	c *= mix(0.62, 1.0, smoothstep(-0.1, 1.1, yp.y));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

static var _cinar_ag := {}

## Ulu çınar: dibi kök kabartmalı kıvrık gövde, dirsekli ana dallar, onlardan ayrılan ince dallar; yapraklar dal uçlarında
## ayrı öbekler. boy: metre; taç yarıçapı ≈ boy × 0,38. cesit: 0..2
static func cinar(parent: Node3D, p: Vector3, boy: float, yaw: float, cesit := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "UluCinar"
	mi.mesh = _cinar(cesit % 3)
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * boy / 10.0), p)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


static func _boru(ag: Gemi.Ag, yol: Array, seg: int, kok: float) -> void:
	# yol: [[Vector3, yarıçap], …]
	var ilk := ag.v.size()
	var x := Vector3.RIGHT
	for j in yol.size():
		var p: Vector3 = yol[j][0]
		var r: float = yol[j][1]
		var y: Vector3 = ((yol[mini(j + 1, yol.size() - 1)][0] as Vector3) - (yol[maxi(j - 1, 0)][0] as Vector3)).normalized()
		x = (x - y * x.dot(y)).normalized()
		var z := x.cross(y)
		for i in seg + 1:
			var an := TAU * i / seg
			var d := x * cos(an) + z * sin(an)
			var kb := 1.0 + 0.05 * sin(an * 3.0 + j * 0.9) + (kok * pow(maxf(0.0, 1.0 - p.y / 1.3), 2.0) * (0.55 + 0.45 * sin(an * 5.0 + 0.7)) if kok > 0.0 else 0.0)
			ag.v.append(p + d * r * kb)
			ag.n.append(d)
			ag.c.append(Color.WHITE)
			ag.u.append(Vector2(an * maxf(r, 0.12) / 1.2, p.y))
	ag.izgara(ilk, yol.size(), seg + 1, false)


static func _cinar(c: int) -> ArrayMesh:
	if _cinar_ag.has(c):
		return _cinar_ag[c]
	var rn := RandomNumberGenerator.new()
	rn.seed = 1444 + c * 71
	var ag := Gemi.Ag.new()
	var yp := Kume.Ag.new()
	var eg := Vector3(rn.randf_range(-0.35, 0.35), 0, rn.randf_range(-0.35, 0.35))
	var tep := Vector3(0, 3.1, 0) + eg
	_boru(ag, [[Vector3(0, -0.4, 0), 0.66], [Vector3(0, 0.05, 0), 0.6], [Vector3(0, 0.5, 0) + eg * 0.05, 0.5], [Vector3(0, 1.2, 0) + eg * 0.2, 0.44],
		[Vector3(0, 2.1, 0) + eg * 0.5, 0.42], [tep, 0.4], [tep + Vector3(0, 0.45, 0), 0.24]], 14, 0.55)
	var uc: Array = []
	var nd := 6
	for i in nd:
		var a := TAU * i / nd + rn.randf_range(-0.25, 0.25) + c
		var dik := i == nd - 1
		var yon := Vector3(cos(a), 0, sin(a))
		var uz := rn.randf_range(0.3, 0.8) if dik else rn.randf_range(1.7, 2.35)
		var h := rn.randf_range(4.0, 4.6) if dik else rn.randf_range(2.1, 3.4)
		var p0 := tep + Vector3(0, rn.randf_range(-0.5, 0.2), 0)
		var p3 := p0 + yon * uz + Vector3(0, h, 0)
		var p1 := p0 + yon * uz * 0.55 + Vector3(0, h * 0.18, 0) + Vector3(rn.randf_range(-0.15, 0.15), 0, rn.randf_range(-0.15, 0.15))
		var p2 := p0 + yon * uz * 0.8 + Vector3(0, h * 0.62, 0) + Vector3(rn.randf_range(-0.25, 0.25), 0, rn.randf_range(-0.25, 0.25))
		var yol: Array = []
		var r0 := rn.randf_range(0.2, 0.26)
		for k in 9:
			var t := k / 8.0
			yol.append([p0.bezier_interpolate(p1, p2, p3, t), lerpf(r0, 0.05, pow(t, 0.75))])
		_boru(ag, yol, 9, 0.0)
		uc.append([p3, rn.randf_range(1.05, 1.3)])
		for q in 3:
			var t := 0.42 + q * 0.2
			var b0 := p0.bezier_interpolate(p1, p2, p3, t)
			var ya := a + (0.95 if q % 2 == 0 else -0.95) + rn.randf_range(-0.3, 0.3)
			var by := Vector3(cos(ya), rn.randf_range(0.25, 0.8), sin(ya)).normalized()
			var bu := rn.randf_range(1.1, 1.7) * (0.8 if dik else 1.0)
			var b2 := b0 + by * bu + Vector3(0, 0.35, 0)
			var bk := b0 + by * bu * 0.5 + Vector3(0, -0.05, 0)
			var rr := lerpf(r0, 0.05, pow(t, 0.75)) * 0.62
			_boru(ag, [[b0, rr], [b0.lerp(bk, 0.6), rr * 0.8], [bk, rr * 0.66], [bk.lerp(b2, 0.5), rr * 0.45], [b2, rr * 0.25]], 6, 0.0)
			uc.append([b2, rn.randf_range(0.8, 1.05)])
	var tm := tep + Vector3(0, 2.7, 0)
	var y1 := Color("4f6a2c")
	var y2 := Color("8fa44c")
	for i in uc.size():
		var m: Vector3 = uc[i][0]
		# taç zarfı: köşklerin damına değmesin
		var yt := Vector2(m.x, m.z)
		if yt.length() > 2.9:
			yt = yt.normalized() * 2.9
			m = Vector3(yt.x, m.y, yt.y)
		var r: float = uc[i][1]
		yp.cekirdek(m, Vector3(r * 0.5, r * 0.36, r * 0.5), y1.darkened(0.3), 0.5, 6, 4)
		for q in 52:      # küçük demetler, kenarda tek tük taşan sürgün: taç kenarı kesilmiş kâğıt gibi sert değil, dantelli
			var y := 1.0 - 2.0 * (q + 0.5) / 52.0
			var a := q * 2.39996 + i * 1.3 + rn.randf_range(-0.3, 0.3)
			var dd := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var yatik := (dd * 0.8 + Vector3(rn.randf_range(-0.8, 0.8), rn.randf_range(0.0, 1.1), rn.randf_range(-0.8, 0.8))).normalized()
			var yan := yatik.cross(Vector3.UP if absf(yatik.y) < 0.92 else Vector3.RIGHT).normalized().rotated(yatik, rn.randf() * TAU)
			var us := y2.lerp(y1, rn.randf() * 0.5)
			yp.kart(m + dd * Vector3(r, r * 0.72, r) * (rn.randf_range(1.0, 1.24) if q % 6 == 0 else rn.randf_range(0.55, 0.98)), dd, yan, yatik.cross(yan), rn.randf_range(0.17, 0.26) if q % 6 == 0 else rn.randf_range(0.26, 0.4), y1.darkened(0.08), us, tm, 0.9)
	var am := ag.bitir()
	am.surface_set_material(0, _mat("kabuk", KABUK))
	var ya := yp.bitir(Kume.mat())
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ya.surface_get_arrays(0))
	am.surface_set_material(1, Kume.mat())
	_cinar_ag[c] = am
	return am


# ---------------------------------------------------------------- havuz

const MERMER := """shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
varying vec3 wp;
varying vec3 wn;
//GUR
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	// UV.x: kenar boyunca metre, UV.y: profil boyunca metre
	vec3 c = vec3(0.70, 0.675, 0.615);
	float t = floor(UV.x / 1.18);
	c *= 0.9 + 0.13 * h1(vec2(t, 5.0));
	vec2 q = vec2(UV.x, UV.y) * 2.3 + t * 7.0;
	// Damar: ince, yer yer kaybolan boz teller ve geniş, sönük bulut (kalın çatlak çizgisi gibi duruyordu)
	float d = abs(gur(q + 1.7 * gur(q * 0.8)) - 0.5);
	float d2 = abs(gur(q * 2.7 + 2.1 * gur(q * 1.9 + 4.0)) - 0.5);
	c *= 0.95 + 0.08 * gur(q * 0.55 + 3.0);
	c = mix(c, vec3(0.50, 0.495, 0.48), 0.26 * (1.0 - smoothstep(0.0, 0.02, d)) * smoothstep(0.35, 0.65, gur(q * 0.9 + 8.0)));
	c = mix(c, vec3(0.55, 0.54, 0.51), 0.16 * (1.0 - smoothstep(0.0, 0.03, d2)) * smoothstep(0.4, 0.7, gur(q * 1.4 + 2.0)));
	c *= 0.93 + 0.12 * gur(wp.xz * 9.0 + wp.y * 11.0);
	float dz = abs(fract(UV.x / 1.18) - 0.5) * 1.18;
	float dpx = max(fwidth(UV.x), 0.0005);
	c *= mix(1.0 - 0.45 * clamp(0.006 / dpx, 0.0, 1.0), 1.0, smoothstep(0.0, 0.005 + dpx, 0.59 - dz));      // taşların derzi: saç kalınlığı
	c = mix(c, vec3(0.27, 0.25, 0.185), 0.65 * (1.0 - smoothstep(0.0, 0.1 + 0.07 * gur(vec2(UV.x * 5.0, 2.0)), COLOR.r)));      // dipte toprak
	c = mix(c, vec3(0.16, 0.20, 0.13), 0.75 * COLOR.g * (0.6 + 0.4 * gur(vec2(UV.x * 7.0, 9.0))));      // su çizgisinde yosun
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

## Havuz kenarı: ayaklı kaide, pano yüzü, dışa taşan yuvarlak silmeli bilezik; taş taş derzli, su çizgisinde yosun. Çarpışması yok.
## merkez: havuzun ortası (zemin), ic: iç ölçü (x, z), h: kenarın üstü, en: kenar kalınlığı, su: su yüzü
static func havuz_kenari(parent: Node3D, merkez: Vector3, ic: Vector2, h: float, en: float, su: float) -> MeshInstance3D:
	var pr: Array = [[en + 0.075, -0.02], [en + 0.075, 0.055], [en + 0.05, 0.078], [en, 0.085], [en - 0.015, 0.11], [en - 0.015, h - 0.125], [en + 0.01, h - 0.1],
		[en + 0.028, h - 0.078], [en + 0.05, h - 0.055], [en + 0.056, h - 0.03], [en + 0.045, h - 0.008], [en + 0.02, h], [0.03, h], [0.006, h - 0.012], [0.0, h - 0.035], [0.0, su + 0.02], [0.0, su - 0.05], [0.0, 0.0]]
	var ag := Gemi.Ag.new()
	var hx := ic.x * 0.5
	var hz := ic.y * 0.5
	for k in 4:
		var a := k * PI * 0.5
		var dis := Vector3(sin(a), 0, cos(a))
		var boyu := Vector3(cos(a), 0, -sin(a))
		var uz := hx if k % 2 == 0 else hz      # kenarın yarı boyu
		var ote := hz if k % 2 == 0 else hx
		var ilk := ag.v.size()
		var v := 0.0
		for j in pr.size():
			var o: float = pr[j][0]
			var y: float = pr[j][1]
			if j > 0:
				v += Vector2(o - float(pr[j - 1][0]), y - float(pr[j - 1][1])).length()
			var t := Vector2(float(pr[mini(j + 1, pr.size() - 1)][0]) - float(pr[maxi(j - 1, 0)][0]), float(pr[mini(j + 1, pr.size() - 1)][1]) - float(pr[maxi(j - 1, 0)][1])).normalized()
			var nn := (dis * t.y - Vector3.UP * t.x).normalized()
			for s: float in [-1.0, 1.0]:
				var b := s * (uz + o)
				ag.v.append(merkez + dis * (ote + o) + boyu * b + Vector3(0, y, 0))
				ag.n.append(nn)
				ag.c.append(Color(clampf(y / 0.36, 0.0, 1.0) if j < 14 else 1.0, 1.0 if j >= 16 else 0.0, 0.0))
				ag.u.append(Vector2(b + 20.0 + k * 13.0, v))
		ag.izgara(ilk, pr.size(), 2, true)
	return Gemi._koy(parent, ag, _mat("mermer", MERMER), "HavuzKenari")


const SU := """shader_type spatial;
render_mode blend_mix, cull_disabled, specular_disabled, diffuse_lambert_wrap, shadows_disabled;
uniform vec2 yari = vec2(3.0, 2.0);
varying vec3 wp;
varying vec2 yer;
//GUR
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; yer = VERTEX.xz; }
float yuk(vec2 p) {
	// Halkalar kusursuz daire değil: rüzgârla eğrilir, kırılır, kenara varmadan söner
	float r = length(p) + 0.16 * (gur(p * 1.7 + vec2(TIME * 0.21, -TIME * 0.13)) - 0.5) + 0.05 * (gur(p * 5.3 - TIME * 0.3) - 0.5);
	float h = 0.009 * sin(r * 19.0 - TIME * 6.5 + 1.3 * gur(p * 0.9)) * exp(-r * 1.15) * (0.35 + 0.9 * gur(p * 2.3 + 11.0 - TIME * 0.17));
	h += 0.006 * sin(dot(p, vec2(5.1, 3.2)) + TIME * 1.7) + 0.005 * sin(dot(p, vec2(-3.7, 6.4)) + TIME * 2.1);
	h += 0.012 * (gur(p * 3.1 + vec2(TIME * 0.35, -TIME * 0.22)) - 0.5);
	return h;
}
void fragment() {
	float e = 0.02;
	float h0 = yuk(yer);
	vec3 n = normalize(vec3(-(yuk(yer + vec2(e, 0.0)) - h0) / e, 1.0, -(yuk(yer + vec2(0.0, e)) - h0) / e));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float fr = 0.05 + 0.95 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 y = reflect(-v, n);
	vec3 gok = mix(vec3(0.60, 0.70, 0.78), vec3(0.18, 0.36, 0.62), clamp(y.y * 1.3, 0.0, 1.0));
	float parla = pow(clamp(dot(y, normalize(vec3(0.35, 0.78, 0.5))), 0.0, 1.0), 220.0);
	vec3 dip = vec3(0.035, 0.115, 0.13);
	// ağ ağ oynaşan ışık (dipteki karolarda)
	float ag = 1.0 - abs(gur(yer * 3.4 + vec2(TIME * 0.4, TIME * 0.21)) + gur(yer * 3.1 - vec2(TIME * 0.33, -TIME * 0.27)) - 1.0) * 3.2;
	vec3 c = mix(dip + vec3(0.09, 0.15, 0.14) * pow(clamp(ag, 0.0, 1.0), 4.0), gok, clamp(fr, 0.0, 0.85));
	float kr = length(yer);
	float kopuk = (1.0 - smoothstep(0.16, 0.42, kr + 0.12 * gur(yer * 14.0 + TIME))) * smoothstep(0.35, 0.65, gur(yer * 21.0 - TIME * 0.9));
	c = mix(c, vec3(0.8, 0.86, 0.88), 0.7 * kopuk) + vec3(0.9, 0.85, 0.7) * parla;
	vec2 kd = yari - abs(yer);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.16, min(kd.x, kd.y)));      // kenarın gölgesi
	ALBEDO = c;
	ALPHA = clamp(0.58 + 0.4 * fr + kopuk * 0.3 + parla, 0.0, 0.97);
	ROUGHNESS = 1.0;
}
"""

## Havuz suyu: fıskiyeden yayılan halkalar, göğün yansıması, dipte oynaşan ışık
static func havuz_suyu(parent: Node3D, p: Vector3, boy: Vector2) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	w.name = "HavuzSuyu"
	var pm := PlaneMesh.new()
	pm.size = boy
	w.mesh = pm
	w.position = p
	# Ölçüye göre ayrı malzeme: tek malzemede son kurulan suyun ölçüsü ötekine de geçiyordu (duvar çeşmesinin yalağı büyük havuzu
	# ortasında açık bir dikdörtgen kalan koyu levhaya çeviriyordu)
	var m: ShaderMaterial = _mat("su%.2f_%.2f" % [boy.x, boy.y], SU)
	m.set_shader_parameter("yari", boy * 0.5)
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(w)
	return w


# ---------------------------------------------------------------- köşk

const SIVA := """shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform vec3 renk = vec3(0.80, 0.735, 0.61);
uniform float ust = 3.4;      // kuşağın üst kenarı (dünya y)
uniform float alt = 0.3;      // döşeme (dünya y)
varying vec3 wp;
varying vec3 wn;
//GUR
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float u = abs(wn.x) > 0.5 ? wp.z : wp.x;
	vec3 c = renk * (0.93 + 0.1 * gur(vec2(u, wp.y) * 0.9) + 0.05 * gur(vec2(u * 2.4, wp.y * 6.0)));
	c *= 0.985 + 0.03 * gur(vec2(u * 19.0, wp.y * 23.0));
	c *= mix(0.84, 1.0, smoothstep(0.0, 0.55, wp.y - alt + 0.12 * gur(vec2(u * 3.0, 1.0))));
	// Kalem işi kuşak: iki ince cetvel arasında sıra lale ve baklava
	float y = ust - wp.y;
	if (abs(wn.y) < 0.5 && y > 0.0 && y < 0.36) {
		float px = max(length(fwidth(vec2(u, wp.y))), 0.0005);
		vec3 lac = vec3(0.045, 0.075, 0.20), kir = vec3(0.42, 0.055, 0.035), alt_ = vec3(0.62, 0.42, 0.11);
		float ic = smoothstep(0.03, 0.03 + px, y) * (1.0 - smoothstep(0.33, 0.33 + px, y));
		vec3 k = mix(kir, lac, ic);
		vec2 q = vec2(abs(fract(u / 0.36) - 0.5) * 0.36, y - 0.18);
		float lale = max(q.x * 1.25 + abs(q.y) * 0.8 - 0.088, 0.03 - length(q - vec2(0.0, -0.085)));
		k = mix(k, alt_, 1.0 - smoothstep(-px, px, lale));
		k = mix(k, kir, 1.0 - smoothstep(-px, px, q.x * 1.25 + abs(q.y) * 0.8 - 0.045));
		vec2 r = vec2(0.18 - q.x, q.y);
		k = mix(k, vec3(0.10, 0.36, 0.35), 1.0 - smoothstep(-px, px, length(r) - 0.036));
		k = mix(k, alt_, 1.0 - smoothstep(-px, px, length(r) - 0.014));
		c = mix(c, k * (0.88 + 0.2 * gur(vec2(u, wp.y) * 17.0)), 0.93);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
"""

## Perdahlı saray sıvası; tavan altında kalem işi kuşak (ust: kuşağın üst kenarının dünya y'si, alt: döşeme)
static func siva(ust: float, alt: float) -> ShaderMaterial:
	var m: ShaderMaterial = _mat("siva%.2f_%.2f" % [ust, alt], SIVA)
	m.set_shader_parameter("ust", ust)
	m.set_shader_parameter("alt", alt)
	return m


const REVZEN := """shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled, shadows_disabled;
//GUR
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 0.995) discard;
	float a = atan(p.y, p.x);
	float px = max(fwidth(r), 0.004);
	// Alçı şebeke: ortada sekiz kollu yıldız, çevresinde sekiz damla göz, aralarda küçük yuvarlaklar
	float k8 = mod(a + 0.3927, 0.7854) - 0.3927;
	vec2 q = vec2(cos(k8), sin(k8)) * r;
	float yildiz = r * (1.0 + 0.3 * cos(a * 8.0)) - 0.21;
	float damla = length((q - vec2(0.56, 0.0)) * vec2(1.0, 1.0 + 0.7 * (q.x - 0.35))) - 0.165;
	float k8b = mod(a, 0.7854) - 0.3927;
	vec2 q2 = vec2(cos(k8b), sin(k8b)) * r;
	float yuv = length(q2 - vec2(0.745, 0.0)) - 0.075;
	float yuv2 = length(q2 - vec2(0.40, 0.0)) - 0.055;
	vec3 c = vec3(0.71, 0.665, 0.565) * (0.92 + 0.13 * gur(p * 14.0));      // alçı
	c = mix(c, vec3(0.44, 0.29, 0.09), smoothstep(0.022 + px, 0.022, abs(r - 0.875)));      // yaldız cetvel
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.05, 0.995 - r));
	float sek = floor((a + 0.3927) / 0.7854);
	float tek = mod(sek, 2.0);
	vec3 cam = vec3(0.0);
	float g = 0.0;
	float d;
	d = smoothstep(px, -px, yildiz); cam = mix(cam, vec3(0.85, 0.50, 0.08), d); g = max(g, d);
	d = smoothstep(px, -px, damla); cam = mix(cam, mix(vec3(0.60, 0.035, 0.035), vec3(0.03, 0.10, 0.50), tek), d); g = max(g, d);
	d = smoothstep(px, -px, yuv); cam = mix(cam, vec3(0.02, 0.36, 0.20), d); g = max(g, d);
	d = smoothstep(px, -px, yuv2); cam = mix(cam, vec3(0.05, 0.40, 0.44), d); g = max(g, d);
	// gözlerin kenarında alçının kalınlığı
	float kn = min(min(yildiz, damla), min(yuv, yuv2));
	c *= mix(0.5, 1.0, smoothstep(0.0, 0.035, kn));
	float is = 0.75 + 0.45 * gur(p * 6.0 + 4.0) + 0.25 * (1.0 - r);
	ALBEDO = mix(c, cam * 0.35, g);
	EMISSION = cam * is * g * 1.15;
	ROUGHNESS = 1.0;
}
"""

## Revzen: alçı şebeke arasında renkli cam (pasta dilimi gibi dört renkli çarktı). duzlem()'e verilir, UV 0..1
static func revzen() -> ShaderMaterial:
	return _mat("revzen", REVZEN)


## Aynı revzenin dış yüzü: içerisi loş olduğundan cam dışarıdan koyu ve sönük görünür, ışımaz
static func revzen_dis() -> ShaderMaterial:
	return _mat("revzen_dis", REVZEN.replace("ALBEDO = mix(c, cam * 0.35, g);", "ALBEDO = mix(c, vec3(0.020, 0.026, 0.034) + cam * 0.06, g);")
		.replace("EMISSION = cam * is * g * 1.15;", ""))


## Köşk dikmesi: mermer kaide, pahlı ahşap gövde, bilezikler, üstte yastık ve iki eliböğründe. taban: döşemede orta nokta,
## h: tavana kadar. ks (kalaslar) ve ts (taşlar) listelerine ekler; çizimi çağıran kurar (dikme_kur). yon: yastığın yönü
static func dikme(ks: Array, ts: Array, taban: Vector3, h: float, yon: Vector3, renk: Color, sol := true, sag := true) -> void:
	var yaw := atan2(-yon.z, yon.x)
	var by := Basis(Vector3.UP, yaw)
	ts.append([taban, Vector3(0.4, 0.13, 0.4), rad_to_deg(yaw), Color("d6cfbf")])
	ts.append([taban + Vector3(0, 0.13, 0), Vector3(0.32, 0.1, 0.32), rad_to_deg(yaw), Color("ded8ca")])
	var y0 := 0.23
	var ek := func(boy: Vector3, yer: Vector3, c: Color, eg := 0.0) -> void:
		ks.append([boy, taban + by * yer, c, by * Basis(Vector3.BACK, deg_to_rad(eg))])
	ek.call(Vector3(0.2, h - y0 - 0.16, 0.2), Vector3(0, y0 + (h - y0 - 0.16) * 0.5, 0), renk)
	ks.append([Vector3(0.2, h - y0 - 0.2, 0.2) * Vector3(0.985, 1, 0.985), taban + Vector3(0, y0 + (h - y0 - 0.16) * 0.5, 0), renk.darkened(0.08), by * Basis(Vector3.UP, PI * 0.25)])      # pah: 45° dönük eş gövde
	for b: Array in [[y0 + 0.05, 0.27, 0.07], [y0 + 0.62, 0.262, 0.045], [h - 0.78, 0.27, 0.05], [h - 0.22, 0.3, 0.08]]:
		ek.call(Vector3(b[1], b[2], b[1]), Vector3(0, b[0], 0), renk.darkened(0.2))
	ek.call(Vector3(1.0 if sol and sag else 0.62, 0.15, 0.19), Vector3(0.0 if sol == sag else (0.19 if sag else -0.19), h - 0.085, 0), renk.lightened(0.04))
	for s: float in [-1.0, 1.0]:
		if (s < 0.0 and sol) or (s > 0.0 and sag):
			ek.call(Vector3(0.1, 0.74, 0.09), Vector3(s * 0.27, h - 0.42, 0), renk.darkened(0.06), -s * 41.0)


static func dikme_kur(parent: Node3D, ks: Array, ts: Array) -> void:
	Mutfak.kalaslar(parent, ks)
	preload("res://scripts/level/moloz.gd").blok(parent, ts, "DikmeKaide")

## Hocanın değneği (yerel Y boyunca, ortası kökte, 1,1 m): kızılcık dalı, budaklı ve hafif eğri; topuzlu başı, deri sarılı
## tutağı, bileğe geçen sırım halkası
static func degnek(kok: Node3D) -> void:
	var don: GDScript = load("res://scripts/level/donanma.gd")
	var ag: RefCounted = Gemi.Ag.new()
	var ahsap := Color("8a5a34")
	var yer := func(t: float) -> Vector3: return Vector3(0.012 * sin(t * PI) + 0.003 * sin(t * 17.0), 0.55 - t * 1.1, 0.004 * sin(t * 9.0))
	for i in 14:
		var a := i / 14.0
		var b := (i + 1) / 14.0
		var bud := 0.0028 if i in [4, 7, 9, 12] else 0.0
		don.silindir(ag, yer.call(a), yer.call(b), lerpf(0.0195, 0.0125, a) + bud, lerpf(0.0195, 0.0125, b) + (0.0028 if i + 1 in [4, 7, 9, 12] else 0.0), ahsap.darkened(0.1 * absf(sin(i * 2.3))), 10)
	don.torna(ag, Transform3D(Basis(), Vector3(0, 0.53, 0)), [Vector2(0.018, 0.0), Vector2(0.024, 0.012), Vector2(0.035, 0.035), Vector2(0.036, 0.055), Vector2(0.026, 0.078), Vector2(0.0, 0.086)], ahsap.darkened(0.18), 12)
	for i in 9:      # deri sarım
		don.torna(ag, Transform3D(Basis(Vector3(0, 0, 1), 0.12), (yer.call(0.13 + i * 0.0125) as Vector3)), [Vector2(0.019, -0.008), Vector2(0.0235, -0.004), Vector2(0.0235, 0.004), Vector2(0.019, 0.008)], Color("5a2f22").lightened(0.05 * (i % 2)), 10)
	var oa := Vector3(0, 0.42, 0.02)
	var hal: Array = []
	for i in 13:      # sırım halka: yatay asılıyken aşağı (yerel +X) sarkar
		var a := TAU * i / 12.0
		hal.append(oa + Vector3(-0.055 + 0.075 * -cos(a) - 0.02, 0.035 * sin(a), 0.004 * sin(a * 2.0)))
	for i in 12:
		don.silindir(ag, hal[i], hal[i + 1], 0.0035, 0.0035, Color("4a281c"), 5)
	Gemi._koy(kok, ag, Gemi._iki_yuz(), "Degnek")


## Değneğin asıldığı iki oyma çengel (o: değneğin ortası, z_duvar: duvar yüzü; oda -z yanında)
static func degnek_askisi(parent: Node3D, o: Vector3, z_duvar: float) -> void:
	var don: GDScript = load("res://scripts/level/donanma.gd")
	var ag: RefCounted = Gemi.Ag.new()
	var c := Color("4a3020")
	for sx: float in [-0.3, 0.3]:
		var x := o.x + sx
		don.kutu(ag, Transform3D(Basis(), Vector3(x, o.y - 0.02, z_duvar - 0.012)), Vector3(0.075, 0.17, 0.028), c, 0.008)
		var yol := [Vector3(x, o.y - 0.045, z_duvar - 0.02), Vector3(x, o.y - 0.04, o.z + 0.0), Vector3(x, o.y - 0.03, o.z - 0.03), Vector3(x, o.y + 0.02, o.z - 0.045)]
		for i in 3:
			don.silindir(ag, yol[i], yol[i + 1], 0.016 - i * 0.002, 0.014 - i * 0.002, c.lightened(0.06), 8)
	Gemi._koy(parent, ag, Gemi._iki_yuz(), "DegnekAskisi")


# ---------------------------------------------------------------- kör oylama 3: taş yol, kiremit sıraları, avlunun insanları

# ---------------------------------------------------------------- şimşir çit, sarmaşık, avlu duvarı

const YAPRAK_KOD := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
varying float dip;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dip = length(VERTEX);
	VERTEX.xy += 0.0035 * sin(TIME * 1.7 + w.x * 3.0 + w.zx * 2.0) * smoothstep(0.0, 0.06, dip);
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = COLOR.rgb * mix(0.55, 1.12, smoothstep(0.0, 0.065, dip));      // sürgünün dibi gölgede
	BACKLIGHT = COLOR.rgb * 0.35;
	ROUGHNESS = 0.85;
}
"""

static var _yaprak_ag := {}

## tur 0: şimşir sürgünü (küçük oval yapraklar, +z'ye uzar), tur 1: beş loplu sarmaşık yaprağı (yüzü +z)
static func _yaprak(tur: int) -> ArrayMesh:
	if _yaprak_ag.has(tur):
		return _yaprak_ag[tur]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uc := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (b - a).cross(c - a).normalized()
		if n.z < 0.0:
			n = -n
		n = (n * 0.45 + Vector3(0, 0, 1)).normalized()
		for v: Vector3 in [a, b, c]:
			st.set_normal((n + Vector3(v.x, v.y, 0) * 4.0).normalized())
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	if tur == 0:
		for k in 7:
			var a := k * 2.4
			var egim := 0.95 - 0.13 * k
			var d := Vector3(cos(a) * sin(egim), sin(a) * sin(egim), cos(egim))
			var yan := d.cross(Vector3(0, 0, 1)).normalized() if k < 6 else Vector3.RIGHT
			var o := Vector3(0, 0, 0.004 * k)
			var L := 0.05 + 0.006 * (k % 3)
			var or_ := o + d * L * 0.5 - Vector3(0, 0, 0.006)
			uc.call(o, or_ + yan * 0.017, o + d * L)
			uc.call(o, o + d * L, or_ - yan * 0.017)
	else:
		var p := [Vector2(0, -0.045), Vector2(0.034, -0.052), Vector2(0.03, -0.02), Vector2(0.066, 0.004), Vector2(0.03, 0.018), Vector2(0, 0.082),
			Vector2(-0.03, 0.018), Vector2(-0.066, 0.004), Vector2(-0.03, -0.02), Vector2(-0.034, -0.052)]
		for k in p.size():
			var a: Vector2 = p[k]
			var b: Vector2 = p[(k + 1) % p.size()]
			uc.call(Vector3(0, 0, 0.012), Vector3(a.x, a.y, -absf(a.x) * 0.22), Vector3(b.x, b.y, -absf(b.x) * 0.22))
	_yaprak_ag[tur] = st.commit()
	return _yaprak_ag[tur]


static func _yaprak_kumesi(parent: Node3D, tur: int, xf: Array, rk: Array, ad: String, uzak := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _yaprak(tur)
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, (rk[i] as Color).srgb_to_linear())
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = _mat("yaprak", YAPRAK_KOD)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	if uzak > 0.0:
		mi.visibility_range_end = uzak
	parent.add_child(mi)


## Budanmış şimşir çit (pürüzsüz yeşil boruydu): makasla düzlenmiş köşeli kesit, dışı tek tek yaprak sürgünü; yer yer seyrelmiş,
## içinden dalları görünen boşluklar. c: tabanın ortası, boy: (x, yükseklik, z), uzun kenar çitin yönü
static func cit(parent: Node3D, c: Vector3, boy: Vector3, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 6100 + tohum
	var L := maxf(boy.x, boy.z)
	var hw := minf(boy.x, boy.z) * 0.5
	var u := Vector3.RIGHT if boy.x > boy.z else Vector3.BACK
	var v := Vector3(u.z, 0, -u.x)
	var bos: Array = []      # [yer, yarı en, derinlik]
	for k in maxi(1, int(round(L / 2.6))):
		bos.append([rn.randf_range(0.7, L - 0.7), rn.randf_range(0.1, 0.24), rn.randf_range(0.55, 1.0)])
	var doluluk := func(s: float) -> float:
		var d := 1.0
		for b: Array in bos:
			d = minf(d, 1.0 - float(b[2]) * (1.0 - smoothstep(float(b[1]) * 0.45, float(b[1]) * 1.5, absf(s - float(b[0])))))
		return d
	var kesit := func(s: float) -> Array:      # [Vector2(yan, y)…] soldan dibe, tepeden sağa
		var d: float = doluluk.call(s)
		var uca := smoothstep(0.0, 0.1, minf(s, L - s))
		var w := hw * lerpf(0.42, 0.93 + 0.05 * sin(s * 2.3 + tohum) + 0.03 * sin(s * 7.1), d) * lerpf(0.86, 1.0, uca)
		var h := boy.y * lerpf(0.5, 1.0 + 0.035 * sin(s * 1.7 + tohum * 2.0) + 0.02 * sin(s * 5.3), d) * lerpf(0.95, 1.0, uca)
		return [Vector2(-w * 0.72, 0.05), Vector2(-w * 0.96, 0.16), Vector2(-w, h - 0.05), Vector2(-w + 0.045, h), Vector2(w - 0.045, h), Vector2(w, h - 0.05), Vector2(w * 0.96, 0.16), Vector2(w * 0.72, 0.05)]
	var bas := c - u * L * 0.5
	var ag := Gemi.Ag.new()
	var ns := int(L / 0.12) + 1
	for i in ns + 1:
		var s := L * i / ns
		var ks: Array = kesit.call(s)
		for q: Vector2 in ks:
			ag.v.append(bas + u * s + v * q.x * 0.66 + Vector3(0, q.y * 0.84, 0))      # yaprak katlarının ardında kalır
			ag.n.append((v * q.x * 3.0 + Vector3(0, q.y - boy.y * 0.4, 0)).normalized())
			ag.c.append(Color("1d3a10").darkened(0.2 * rn.randf()))      # yaprakların arası: koyu yeşil gölge
			ag.u.append(Vector2(s, q.y))
	ag.izgara(0, ns + 1, 8, false)
	for uc in 2:      # uçların kapağı
		var i0: int = 0 if uc == 0 else ns * 8
		var o: int = ag.v.size()
		ag.v.append(bas + u * (0.0 if uc == 0 else L) + Vector3(0, boy.y * 0.45, 0))
		ag.n.append(-u if uc == 0 else u)
		ag.c.append(Color("1d3a10"))
		ag.u.append(Vector2.ZERO)
		for k in 8:
			ag.i.append_array(PackedInt32Array([o, i0 + k, i0 + (k + 1) % 8]))
	for b: Array in bos:      # boşlukta görünen gövdeler
		for k in 5:
			var s0 := float(b[0]) + rn.randf_range(-0.16, 0.16)
			var p0 := bas + u * s0 + v * rn.randf_range(-0.04, 0.04)
			_cubuk(ag, p0 - Vector3(0, 0.05, 0), p0 + Vector3(0, 0.42, 0) + v * rn.randf_range(-0.12, 0.12) + u * rn.randf_range(-0.1, 0.1), 0.011, Color("5b4a33"))
	var gv: MeshInstance3D = Gemi._koy(parent, ag, Gemi._iki_yuz(), "CitGovde")
	gv.set_meta("no_walk", true)
	var xf: Array = []
	var rk: Array = []
	var say := int(L * 470.0)      # küçük ve sık yaprak, budanmış düz yüz (iri yapraklar kesilmiş kâğıt gibi duruyordu)
	var ic := int(L * 150.0)      # iç kat: iri, koyu, sık yaprak; dıştakilerin arasından düz gövde değil bunlar görünür
	var yeni := Color("7d9a45")
	for k in say + 60 + ic:
		var icte: bool = k >= say + 60
		var uca: bool = k >= say and not icte
		var s := rn.randf() * L if not uca else (0.0 if k % 2 == 0 else L)
		var d: float = doluluk.call(s)
		if not uca and rn.randf() > lerpf(0.4, 1.0, d):
			continue
		var ks: Array = kesit.call(s)
		var p: Vector2
		var n: Vector3
		if uca:
			var w: float = (ks[5] as Vector2).x
			p = Vector2(rn.randf_range(-w, w), rn.randf_range(0.08, (ks[3] as Vector2).y))
			n = -u if s == 0.0 else u
		else:
			var t := rn.randf()      # yanlar ve tepe, boylarıyla orantılı
			if t < 0.38:
				var y := rn.randf_range(0.06, (ks[2] as Vector2).y)
				p = Vector2((ks[2] as Vector2).x * lerpf(0.8, 1.0, smoothstep(0.05, 0.2, y)), y)
				n = -v
			elif t < 0.76:
				var y := rn.randf_range(0.06, (ks[5] as Vector2).y)
				p = Vector2((ks[5] as Vector2).x * lerpf(0.8, 1.0, smoothstep(0.05, 0.2, y)), y)
				n = v
			else:
				p = Vector2(lerpf((ks[2] as Vector2).x, (ks[5] as Vector2).x, rn.randf()), (ks[3] as Vector2).y)
				n = Vector3.UP
		var sap := 0.18 if icte else 0.32
		var yon := (n + Vector3(rn.randfn(0.0, sap), rn.randfn(0.0 if icte else 0.12, sap * 0.9), rn.randfn(0.0, sap))).normalized()
		var yk := yon.cross(Vector3.UP if absf(yon.y) < 0.9 else Vector3.RIGHT).normalized()
		var o := rn.randf_range(1.5, 2.0) if icte else rn.randf_range(0.66, 1.12)
		var bs := Basis(yk, yon.cross(yk), yon).rotated(yon, rn.randf() * TAU).scaled(Vector3.ONE * o)
		xf.append(Transform3D(bs, bas + u * s + v * p.x * (0.8 if icte else rn.randf_range(0.93, 1.02)) + Vector3(0, p.y * (0.92 if icte else 1.0) - 0.012, 0)))
		var r := Color("2f5a1a").lerp(Color("3f7024"), rn.randf()) if icte else Color("36561f").lerp(Color("5a7a30"), rn.randf()).lerp(yeni, 0.55 * rn.randf() * smoothstep(0.25, 0.5, p.y))
		rk.append((Color("8a7a3a") if rn.randf() < 0.025 and not icte else r).darkened(0.32 * (1.0 - smoothstep(0.05, 0.35, p.y))))
	_yaprak_kumesi(parent, 0, xf, rk, "CitYaprak")


static func _cubuk(ag: Gemi.Ag, a: Vector3, b: Vector3, r: float, renk: Color) -> void:
	var don: GDScript = load("res://scripts/level/donanma.gd")
	don.silindir(ag, a, b, r, r * 0.55, renk, 5)


## Duvara tırmanan sarmaşık: dipten çıkan kıvrık gövdeler, çatallanan sürgünler, boyunca yapraklar. o: duvar dibinde ortası,
## n: duvardan dışarı yön, en: yayıldığı en, boy: tırmandığı boy
static func sarmasik(parent: Node3D, o: Vector3, n: Vector3, en: float, boy: float, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 7300 + tohum
	var sag := Vector3.UP.cross(n)
	var ag := Gemi.Ag.new()
	var xf: Array = []
	var rk: Array = []
	var dal: Array = []      # [x, y, açı, kalan boy, kalınlık]
	for k in 5:
		dal.append([rn.randf_range(-0.35, 0.35) * en * 0.5, 0.0, rn.randfn(0.0, 0.35), boy * rn.randf_range(0.7, 1.15), 0.024])
	var sayac := 0
	while not dal.is_empty() and sayac < 60:
		sayac += 1
		var q: Array = dal.pop_front()
		var x: float = q[0]
		var y: float = q[1]
		var a: float = q[2]
		var kal: float = q[3]
		var r: float = q[4]
		var top := kal
		while kal > 0.0:
			var ad := 0.16
			a = clampf(a + rn.randfn(0.0, 0.3) - x / en * 0.22, -1.35, 1.35)
			var x1 := x + sin(a) * ad
			var y1 := y + cos(a) * ad
			if y1 > boy or absf(x1) > en * 0.55:
				break
			var t := kal / top
			_cubuk(ag, o + sag * x + Vector3(0, y, 0) + n * 0.015, o + sag * x1 + Vector3(0, y1, 0) + n * 0.015, r * (0.35 + 0.65 * t), Color("574733"))
			for j in 5 if y1 > 0.35 else 1:
				var yx := lerpf(x, x1, rn.randf()) + rn.randfn(0.0, 0.1)
				var yy := lerpf(y, y1, rn.randf()) + rn.randfn(0.0, 0.1)
				if yy < 0.05 or yy > boy + 0.06:
					continue
				var yon := (n + sag * rn.randfn(0.0, 0.32) + Vector3(0, rn.randfn(0.28, 0.25), 0)).normalized()
				var yk := Vector3.UP.cross(yon).normalized()
				var bs := Basis(yk, yon.cross(yk), yon).rotated(yon, PI + rn.randfn(0.0, 0.55)).scaled(Vector3.ONE * rn.randf_range(0.7, 1.35))
				xf.append(Transform3D(bs, o + sag * yx + Vector3(0, yy, 0) + n * rn.randf_range(0.03, 0.11)))
				var c := Color("2f4c22").lerp(Color("5c7a34"), rn.randf())
				rk.append(c.lerp(Color("8f9c48"), 0.6) if rn.randf() < 0.1 else (Color("7a4a2c") if rn.randf() < 0.03 else c))
			if rn.randf() < 0.13 and kal > 0.8 and dal.size() < 24:
				dal.append([x1, y1, a + (0.8 if rn.randf() < 0.5 else -0.8), kal * rn.randf_range(0.5, 0.85), r * 0.6])
			x = x1
			y = y1
			kal -= ad
	var g: MeshInstance3D = Gemi._koy(parent, ag, Gemi._iki_yuz(), "SarmasikDali")
	g.set_meta("no_walk", true)
	_yaprak_kumesi(parent, 1, xf, rk, "Sarmasik")


## Payanda: uzun avlu duvarını bölen, yontma taş sıralarından örülmüş, tepesi eğik kapaklı destek. o: duvar yüzünde dibi, n: dışarı
static func payanda(ag: Gemi.Ag, o: Vector3, n: Vector3, h: float, tohum := 1) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 8100 + tohum
	var don: GDScript = load("res://scripts/level/donanma.gd")
	var sag := Vector3.UP.cross(n)
	var b := Basis(sag, Vector3.UP, n)
	var y := -0.1
	var sira := 0
	while y < h - 0.05:
		var sh := minf(rn.randf_range(0.27, 0.36), h - y)
		var cik := lerpf(0.62, 0.4, clampf(y / h, 0.0, 1.0))
		var w := 0.96
		var bol := 0.5 + (0.16 if sira % 2 == 0 else -0.16)
		for k in 2:
			var en := w * (bol if k == 0 else 1.0 - bol)
			var x := -w * 0.5 + (en * 0.5 if k == 0 else w - en * 0.5)
			don.kutu(ag, Transform3D(b, o + sag * x + Vector3(0, y + sh * 0.5, 0) + n * (cik * 0.5 - 0.05 + rn.randf_range(-0.008, 0.012))), Vector3(en - 0.014, sh - 0.014, cik + 0.1),
				Color("cdbf9f").lerp(Color("a8997c"), rn.randf()), 0.022)
		y += sh
		sira += 1
	don.kutu(ag, Transform3D(b * Basis(Vector3.RIGHT, 0.62), o + Vector3(0, h + 0.12, 0) + n * 0.16), Vector3(1.08, 0.12, 0.66), Color("b9ab8c"), 0.03)


## Duvar çeşmesi: sivri kemerli mermer ayna taşı, bronz lüle, akan su, yalak; yanında testi. o: duvar yüzünde dibi, n: dışarı
static func duvar_cesmesi(parent: Node3D, o: Vector3, n: Vector3) -> void:
	var don: GDScript = load("res://scripts/level/donanma.gd")
	var sag := Vector3.UP.cross(n)
	var b := Basis(sag, Vector3.UP, n)
	var ag := Gemi.Ag.new()
	var mer := Color("d9d3c4")
	don.kutu(ag, Transform3D(b, o + Vector3(0, 1.0, 0) + n * 0.05), Vector3(1.5, 2.0, 0.16), mer.darkened(0.12), 0.03)
	for s: float in [-1.0, 1.0]:      # iki yanda söve
		don.kutu(ag, Transform3D(b, o + sag * s * 0.78 + Vector3(0, 0.95, 0) + n * 0.1), Vector3(0.24, 1.9, 0.3), mer, 0.035)
		don.kutu(ag, Transform3D(b, o + sag * s * 0.78 + Vector3(0, 1.94, 0) + n * 0.12), Vector3(0.32, 0.12, 0.38), mer.lightened(0.15), 0.03)
	var nk := 11      # sivri kemerin taşları (iki merkezli)
	for k in nk:
		var t := (k + 0.5) / nk * 2.0 - 1.0
		var a := (1.0 - absf(t)) * 1.16
		var x := signf(t) * (cos(a) * 1.06 - 0.28) if t != 0.0 else 0.0
		var y := 2.0 + sin(a) * 0.92
		var don_a := -signf(t) * (PI * 0.5 - a)
		don.kutu(ag, Transform3D(b * Basis(Vector3.BACK, don_a), o + sag * x + Vector3(0, y, 0) + n * 0.12), Vector3(0.25, 0.27, 0.32), mer.darkened(0.16 if k % 2 == 0 else 0.0), 0.02)
	don.kutu(ag, Transform3D(b, o + Vector3(0, 2.33, 0) + n * 0.03), Vector3(1.24, 0.85, 0.12), Color("9fb2ae"), 0.02)      # kemerin aynası
	don.kutu(ag, Transform3D(b, o + Vector3(0, 0.98, 0) + n * 0.15), Vector3(0.52, 0.72, 0.08), mer.lightened(0.2), 0.04)
	# Yalak: dört kenarı ve dibi
	for q: Array in [[Vector3(0, 0.2, 0.32), Vector3(1.3, 0.2, 0.62)], [Vector3(0, 0.4, 0.6), Vector3(1.3, 0.24, 0.12)], [Vector3(-0.6, 0.4, 0.34), Vector3(0.12, 0.24, 0.5)], [Vector3(0.6, 0.4, 0.34), Vector3(0.12, 0.24, 0.5)]]:
		don.kutu(ag, Transform3D(b, o + b * (q[0] as Vector3)), q[1], mer.darkened(0.06), 0.03)
	don.torna(ag, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5 + 0.12), o + Vector3(0, 1.08, 0) + n * 0.16), [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.06, 0.02), Vector2(0.022, 0.03), Vector2(0.02, 0.17), Vector2(0.03, 0.19), Vector2(0.0, 0.19)], Color("9a6a30"), 10)
	Gemi._koy(parent, ag, _mat("duvar_tasi", DUVAR_TAS), "DuvarCesmesi")
	var su := MeshInstance3D.new()
	su.name = "CesmeSuyu"
	preload("res://scripts/ses/su_sesi.gd").koy(parent, o + Vector3(0, 0.7, 0) + n * 0.35)
	var ip := Gemi.Ag.new()
	var p0 := o + Vector3(0, 1.06, 0) + n * 0.35
	for k in 6:
		var a0 := p0 + n * 0.018 * k - Vector3(0, 0.0034 * k * k * 5.0, 0)
		var a1 := p0 + n * 0.018 * (k + 1) - Vector3(0, 0.0034 * (k + 1) * (k + 1) * 5.0, 0)
		don.silindir(ip, a0, a1, 0.011, 0.01, Color(0.82, 0.92, 0.96), 6)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.8, 0.92, 0.97, 0.6)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.roughness = 0.1
	su.mesh = ip.bitir()
	su.material_override = sm
	parent.add_child(su)
	var yz := havuz_suyu(parent, o + Vector3(0, 0.43, 0) + n * 0.33, Vector2(1.08 if absf(sag.x) > 0.5 else 0.46, 0.46 if absf(sag.x) > 0.5 else 1.08))
	yz.name = "YalakSuyu"


const DUVAR_TAS := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
varying vec3 w;
//GUR
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(w.x + w.z, w.y) + w.zy * vec2(0.13, 0.21);
	float a = gur(p * 2.1), b = gur(p * 9.0 + 4.0), c = gur(p * 38.0);
	vec3 k = COLOR.rgb * (0.86 + 0.2 * a) * (0.9 + 0.18 * b) * (0.92 + 0.16 * c);
	k = mix(k, k * vec3(0.6, 0.57, 0.5), smoothstep(0.62, 0.85, gur(vec2(p.x * 5.0, p.y * 0.8) + 11.0)) * 0.45);      // akıntı izi
	k = mix(k, vec3(0.10, 0.12, 0.05), 0.55 * smoothstep(0.55, 0.0, w.y) * smoothstep(0.35, 0.7, a));      // dipte yosun
	ALBEDO = k;
	ROUGHNESS = 0.92;
}
"""


## Avlu duvarının iç yüzü baştan sona aynı taştı: payandalar, üstlerine tırmanan sarmaşıklar, kuzeybatıda duvar çeşmesi.
## x: doğu-batı duvarının iç yüzü, zk: kuzey duvarının iç yüzü
## Döner: çarpışma kutuları [[boy, orta]…]
static func duvar_susu(parent: Node3D, x: float, zk: float) -> Array:
	var kati: Array = []
	var ag := Gemi.Ag.new()
	var i := 0
	for px: float in [-18.6, -10.4, -6.0, 6.0, 10.4, 18.6]:
		payanda(ag, Vector3(px, 0, zk), Vector3.FORWARD, 3.5, i)
		kati.append([Vector3(1.0, 3.5, 0.6), Vector3(px, 1.75, zk - 0.3)])
		i += 1
	for pz: float in [-14.2, -7.6, 8.2, 14.6]:
		payanda(ag, Vector3(x, 0, pz), Vector3.LEFT, 3.5, i)
		kati.append([Vector3(0.6, 3.5, 1.0), Vector3(x - 0.3, 1.75, pz)])
		i += 1
	for pz: float in [2.6, 9.4, 15.6]:
		payanda(ag, Vector3(-x, 0, pz), Vector3.RIGHT, 3.5, i)
		kati.append([Vector3(0.6, 3.5, 1.0), Vector3(-x + 0.3, 1.75, pz)])
		i += 1
	var mi: MeshInstance3D = Gemi._koy(parent, ag, _mat("duvar_tasi", DUVAR_TAS), "Payandalar")
	mi.set_meta("no_walk", true)
	i = 0
	for s: Array in [[Vector3(-14.4, 0, zk), Vector3.FORWARD, 3.4, 4.3], [Vector3(-8.0, 0, zk), Vector3.FORWARD, 2.6, 4.0], [Vector3(8.3, 0, zk), Vector3.FORWARD, 3.0, 4.4], [Vector3(16.6, 0, zk), Vector3.FORWARD, 3.0, 3.4],
			[Vector3(x, 0, -11.0), Vector3.LEFT, 3.6, 4.4], [Vector3(x, 0, 11.4), Vector3.LEFT, 3.4, 4.2], [Vector3(-x, 0, 6.2), Vector3.RIGHT, 3.4, 4.3], [Vector3(-x, 0, 17.6), Vector3.RIGHT, 2.6, 3.6]]:
		sarmasik(parent, s[0], s[1], s[2], s[3], i)
		i += 1
	duvar_cesmesi(parent, Vector3(13.2, 0, zk), Vector3.FORWARD)
	kati.append([Vector3(1.9, 2.6, 0.7), Vector3(13.2, 1.3, zk - 0.35)])
	return kati


const TAS_KOD := """
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
varying vec3 w;
//GUR
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz + w.y * vec2(0.7, 0.3);
	float a = gur(p * 2.1), b = gur(p * 9.0 + 4.0), c = gur(p * 38.0);
	vec3 k = COLOR.rgb * (0.84 + 0.2 * a) * (0.88 + 0.22 * b) * (0.9 + 0.2 * c);
	k = mix(k, k * vec3(0.62, 0.6, 0.54), smoothstep(0.7, 0.82, gur(p * 5.3 + 11.0)) * 0.55);      // oyuk ve kir
	k = mix(k, vec3(0.33, 0.37, 0.2), smoothstep(0.62, 0.8, gur(p * 1.3 + 31.0)) * smoothstep(0.45, 0.7, b) * 0.25);      // yosun
	ALBEDO = pow(k, vec3(1.7)) * 1.08;
	ROUGHNESS = 0.9;
}
"""


## Taş yol: eğri kesilmiş tek tek taşlar, araları toprak; dış kenarı girintili (çimin sınırı bıçak gibiydi, taşlar bulanık ve
## iki metreydi). alanlar: [Rect2 (xz)…]; y: çimin yüksekliği
static func tas_yol(parent: Node3D, alanlar: Array, y: float, renk: Color, tohum := 7) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uc := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, k: Color) -> void:
		var ters := (b - a).cross(c - a).dot(n) > 0.0
		for v: Vector3 in ([a, c, b] if ters else [a, b, c]):
			st.set_color(k)
			st.set_normal(n)
			st.add_vertex(v)
	for al: Rect2 in alanlar:
		var uzun_x := al.size.x > al.size.y
		var L := maxf(al.size.x, al.size.y)
		var W := minf(al.size.x, al.size.y)
		var s := 0.0
		while s < L - 0.05:
			var d := rng.randf_range(0.4, 0.66)
			if L - s - d < 0.3:
				d = L - s
			var t := 0.0
			while t < W - 0.02:
				var e := rng.randf_range(0.42, 0.86)
				if W - t - e < 0.34:
					e = W - t
				var dis0 := t < 0.01
				var dis1 := t + e > W - 0.01
				# kenar taşı içeri ya da dışarı taşar, bazısı eksik (yerinde ot)
				if (dis0 or dis1) and rng.randf() < 0.07:
					t += e
					continue
				var t0 := t + (rng.randf_range(-0.12, 0.1) if dis0 else 0.008)
				var t1 := t + e - (rng.randf_range(-0.12, 0.1) if dis1 else 0.008)
				var s0 := s + 0.008
				var s1 := s + d - 0.008
				var kp := 0.02 + rng.randf() * 0.045
				var poli: Array = [Vector2(s0 + kp, t0), Vector2(s1 - kp, t0), Vector2(s1, t0 + kp), Vector2(s1, t1 - kp), Vector2(s1 - kp, t1), Vector2(s0 + kp, t1), Vector2(s0, t1 - kp), Vector2(s0, t0 + kp)]
				var ust: Array = []
				var alt: Array = []
				var orta := Vector2((s0 + s1) * 0.5, (t0 + t1) * 0.5)
				var h := y + 0.02 + rng.randf() * 0.012
				var eg := Vector2(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012))
				for q: Vector2 in poli:
					var j := q + Vector2(rng.randf_range(-0.022, 0.022), rng.randf_range(-0.022, 0.022))
					var ic := j + (orta - j).normalized() * 0.022
					for u: Array in [[ic, h + (ic - orta).dot(eg), ust], [j, y - 0.01, alt]]:
						var z: Vector2 = u[0]
						(u[2] as Array).append(Vector3(al.position.x + z.x, u[1], al.position.y + z.y) if uzun_x else Vector3(al.position.x + z.y, u[1], al.position.y + z.x))
				var m := Vector3(al.position.x + orta.x, h, al.position.y + orta.y) if uzun_x else Vector3(al.position.x + orta.y, h, al.position.y + orta.x)
				var k := renk.darkened(rng.randf() * 0.2).lerp(Color("b4aca0"), rng.randf() * 0.5)
				for i in 8:
					var i2 := (i + 1) % 8
					uc.call(m, ust[i], ust[i2], Vector3.UP, k)
					var yn: Vector3 = ((alt[i] as Vector3) + alt[i2] - 2.0 * m) * Vector3(1, 0, 1)
					yn = (yn.normalized() + Vector3.UP * 0.6).normalized()
					uc.call(ust[i], alt[i], alt[i2], yn, k.darkened(0.3))
					uc.call(ust[i], alt[i2], ust[i2], yn, k.darkened(0.3))
				t += e
			s += d
	var mi := MeshInstance3D.new()
	mi.name = "TasYol"
	mi.mesh = st.commit()
	mi.material_override = _mat("tasyol", TAS_KOD)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


static var _kiremit_ag: ArrayMesh

## Bir alaturka kiremit: aşağı doğru genişleyen yarım oluk (boyu +z, sırtı +y), alt ucunda et kalınlığı
static func _kiremit() -> ArrayMesh:
	if _kiremit_ag:
		return _kiremit_ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const M := 6
	for i in M:
		var a0 := PI * i / M
		var a1 := PI * (i + 1) / M
		var d0 := Vector3(-cos(a0), sin(a0) * 0.86, 0)
		var d1 := Vector3(-cos(a1), sin(a1) * 0.86, 0)
		var u0 := d0 * 0.074
		var u1 := d1 * 0.074
		var b0 := d0 * 0.094 + Vector3(0, 0.012, 0.42)
		var b1 := d1 * 0.094 + Vector3(0, 0.012, 0.42)
		for v: Array in [[u0, d0, 1.0], [u1, d1, 1.0], [b1, d1, 1.0], [u0, d0, 1.0], [b1, d1, 1.0], [b0, d0, 1.0],
				[b0, Vector3.BACK, 0.8], [b1, Vector3.BACK, 0.8], [b1 - d1 * 0.02, Vector3.BACK, 0.8], [b0, Vector3.BACK, 0.8], [b1 - d1 * 0.02, Vector3.BACK, 0.8], [b0 - d0 * 0.02, Vector3.BACK, 0.8],
				[b0 - d0 * 0.02, Vector3.BACK, 0.16], [b1 - d1 * 0.02, Vector3.BACK, 0.16], [Vector3(0, 0.01, 0.37), Vector3.BACK, 0.12]]:
			st.set_color(Color(v[2], v[2], v[2]))
			st.set_normal((v[1] as Vector3).normalized())
			st.add_vertex(v[0])
	_kiremit_ag = st.commit()
	return _kiremit_ag


## Kırma çatı, tek tek kiremitle: dört eğim, her birinde üst üste binen kiremit sıraları, sırtlarda ve tepede mahya, saçakta tahta
## alın. Üçgen çatının alnına da kiremit dokusu basılıydı. olcu: (x, yükseklik, z); yer: ortası (prizma gibi)
static func kirma_cati(parent: Node3D, olcu: Vector3, yer: Vector3, renk := Color("bd7a58"), tohum := 5, kb := 1.0) -> Node3D:      # kb: kiremit boyu (saray damında iri)
	var g := Node3D.new()
	g.name = "KirmaCati"
	g.position = yer
	parent.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var hx := olcu.x * 0.5
	var hz := olcu.z * 0.5
	var hy := olcu.y * 0.5
	var k := minf(hx, hz)      # sırtlar planda 45°
	var tx := hx - k
	var tz := hz - k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yuz := func(p: Array, n: Vector3, c: Color) -> void:
		for i in p.size() - 2:
			var a: Vector3 = p[0]
			var b: Vector3 = p[i + 1]
			var d: Vector3 = p[i + 2]
			var ters := (b - a).cross(d - a).dot(n) > 0.0
			for v: Vector3 in ([a, d, b] if ters else [a, b, d]):
				st.set_color(c)
				st.set_normal(n)
				st.add_vertex(v)
	var yerler: Array = []
	var tonlar: Array = []
	var koy := func(o: Vector3, asagi: Vector3, n: Vector3, olc: float) -> void:
		var z := asagi.normalized()
		var x := n.cross(z).normalized()
		yerler.append(Transform3D(Basis(x * olc * kb, z.cross(x).normalized() * olc * kb, z * kb), o))
		var t := rng.randf()
		tonlar.append(renk.darkened(0.3 * rng.randf()) if t < 0.7 else (renk.lightened(0.14) if t < 0.9 else renk.lerp(Color("6e6a58"), 0.55)))
	var alt := renk.darkened(0.62)
	for y: Array in [[Vector3(1, 0, 0), hx, hz, tz], [Vector3(-1, 0, 0), hx, hz, tz], [Vector3(0, 0, 1), hz, hx, tx], [Vector3(0, 0, -1), hz, hx, tx]]:
		var d: Vector3 = y[0]
		var yan := Vector3(-d.z, 0, d.x)
		var uz: float = y[2]
		var tp: float = y[3]
		var sac := d * float(y[1]) + Vector3(0, -hy, 0)
		var tepe := d * (float(y[1]) - k) + Vector3(0, hy, 0)
		var asagi := d * k + Vector3(0, -olcu.y, 0)
		var LL := asagi.length()
		var n := (d * olcu.y + Vector3.UP * k).normalized()
		yuz.call([sac - yan * uz, sac + yan * uz, tepe + yan * tp, tepe - yan * tp], n, alt)
		# saçak alnı ve altı
		yuz.call([sac - yan * uz, sac + yan * uz, sac + yan * uz - Vector3(0, 0.1, 0), sac - yan * uz - Vector3(0, 0.1, 0)], d, Color("4e321e"))
		var ns := int(uz * 2.0 / (0.205 * kb))
		var ar := uz * 2.0 / ns
		for i in ns:
			var u := -uz + (i + 0.5) * ar
			var tam := clampf((uz - absf(u)) / k, 0.0, 1.0)      # bu sütunun boyu / eğimin boyu
			var bs := LL * tam
			var m := int(ceil(bs / (0.34 * kb)))
			for j in m:
				var s := (j * 0.34 + 0.4) * kb                    # kiremidin üst ucunun saçağa uzaklığı
				if s > bs + 0.26 * kb:
					continue
				var o := sac + yan * (u + rng.randf_range(-0.008, 0.008)) - asagi.normalized() * (s - 0.07 * kb) + n * (0.012 + rng.randf() * 0.006)
				koy.call(o, asagi.rotated(n, rng.randf_range(-0.03, 0.03)), n, 1.0)
	# Mahyalar: dört sırt ve tepe
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(sx * tx, hy, sz * tz)
			var b := Vector3(sx * hx, -hy, sz * hz)
			var v := b - a
			var n := v.cross(Vector3(-sz * sx * v.z * sx, 0, v.x * sz * sx)).normalized()
			n = (Vector3.UP - v.normalized() * v.normalized().dot(Vector3.UP)).normalized()
			var boyu := v.length() - 0.38      # son mahya saçak köşesinde biter (havada dışarı taşıyordu)
			var m := int(boyu / (0.33 * kb))
			for j in m + 1:
				koy.call(a + v.normalized() * (boyu * j / m) + n * 0.055, v, n, 1.4)
			# Mahyanın altındaki harç: saçak köşesinde altı boş kalıp havada duruyordu
			var yd := n.cross(v.normalized())
			var son := a + v.normalized() * (v.length() - 0.03)
			var harc := Color("9c8d74")
			for yy: float in [-1.0, 1.0]:
				yuz.call([a + yd * yy * 0.15 - n * 0.06, son + yd * yy * 0.15 - n * 0.06, son + yd * yy * 0.075 + n * 0.1, a + yd * yy * 0.075 + n * 0.1], (yd * yy + n * 0.4).normalized(), harc)
			yuz.call([son - yd * 0.15 - n * 0.06, son + yd * 0.15 - n * 0.06, son + yd * 0.075 + n * 0.1, son - yd * 0.075 + n * 0.1], v.normalized(), harc)
	var tv := Vector3(0, 0, tz * 2.0) if tz > tx else Vector3(tx * 2.0, 0, 0)
	var tm := int(tv.length() / (0.33 * kb))
	for j in tm:
		koy.call(Vector3(0, hy + 0.05, 0) - tv * 0.5 + tv * (float(j) / tm), tv, Vector3.UP, 1.45)
	yuz.call([Vector3(-hx, -hy - 0.1, -hz), Vector3(hx, -hy - 0.1, -hz), Vector3(hx, -hy - 0.1, hz), Vector3(-hx, -hy - 0.1, hz)], Vector3.DOWN, Color("5a3c24"))
	var govde := MeshInstance3D.new()
	govde.name = "CatiAlti"
	govde.mesh = st.commit()
	govde.material_override = _mat("cati", TAS_KOD.replace("vec3(0.33, 0.37, 0.2)", "k"))
	g.add_child(govde)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _kiremit()
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, yerler[i])
		mm.set_instance_color(i, tonlar[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Kiremitler"
	mi.multimesh = mm
	mi.material_override = _mat("cati", TAS_KOD.replace("vec3(0.33, 0.37, 0.2)", "k"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return g


## Avlunun insanları: çimde kilimde karşılıklı ders çalışan iki talebe, lale tarhını çapalayan bahçıvan, yolu süpüren hizmetkâr, seki
## başında konuşan iki lala. Hepsi donmuş kalabalık ağı (iş yükü yok)
static func avlu_kisileri(parent: Node3D) -> void:
	var Crowd: GDScript = load("res://scripts/npc/crowd.gd")
	var bak := func(p: Vector3, y: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, atan2(y.x, y.z)), p)
	var l: Array = []
	for k: Array in [
			[Vector3(-5.9, 0.03, 4.4), Vector3(1, 0, 0.1), "turban", "", "sit_ground", Color("2e6a4a")], [Vector3(-4.5, 0.03, 4.5), Vector3(-1, 0, -0.1), "turban", "", "sit_ground", Color("2f5fa8")],
			[Vector3(10.7, 0, -9.3), Vector3(1, 0, 0), "turban", "tool:shovel", "dig", Color("8a6a4a")],
			[Vector3(1.55, 0, -13.2), Vector3(-1, 0, 0.3), "turban", "tool:broom", "sweep", Color("6a4a3a")],
			[Vector3(-6.6, 0, -6.6), Vector3(1, 0, 0.35), "turban", "", "sohbet_el", Color("7a2e4a")], [Vector3(-5.5, 0, -6.2), Vector3(-1, 0, -0.35), "turban", "", "hands_behind", Color("3a5a6a")]]:
		l.append([bak.call(k[0], k[1]), {"side": "O", "coat": k[5], "hat": k[2], "arm": k[3], "pose": k[4]}])
	Crowd.place(parent, l, true, true)

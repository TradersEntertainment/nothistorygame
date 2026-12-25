extends RefCounted
## ASCI 44: Ayasofya'nın içi (24, 25, 26, 31o, 44b). Eski iç düz renkli kutu, çıplak tuğla ve havada asılı kubbeciklerdi.
## Burada aynı plan ve aynı çarpışma üstünde: aynalı mermer kaplama, yeşil (verde antico) ve porfir sütunlar, sepet başlıklar,
## revaklar ve galeri, pandantifler, altin mozaik kubbe ve yarım kubbeler, Meryem ve Çocuk, Pantokrator, serafimler, gümüş
## templon, ambon, sentronon, kandil halkaları. Dokular aya_pisir.py ve aya_figur.py ile üretildi. class_name YOK.
const D := "res://assets/art/aya/"
const Y1 := 7.0          # zemin revakının silmesi (alt)
const Y2 := 7.45         # galeri döşemesi
const Y3 := 11.30        # galeri revakının silmesi (alt)
const Y4 := 11.60
const TEPE := 16.28      # kubbe dibi

static var _mal := {}


static func acik() -> bool:
	return load("res://scripts/level/buro_model.gd").acik() and ResourceLoader.exists(D + "kaplama.webp")


# ---------------------------------------------------------------- malzemeler

const ALTIN_KOD := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leke : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 dp;
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 t = texture(doku, UV).rgb;
	float b = texture(leke, dp.xz * 0.09 + dp.y * 0.07).r * 0.6 + texture(leke, dp.zy * 0.21 + dp.x * 0.13).g * 0.4;
	t *= mix(vec3(0.86, 0.81, 0.73), vec3(1.05, 1.02, 0.97), smoothstep(0.2, 0.8, b)) * COLOR.rgb;
	NORMAL_MAP = texture(nrm, UV).xyz;
	NORMAL_MAP_DEPTH = 0.75;
	ALBEDO = t; ROUGHNESS = 0.36; SPECULAR = 0.85;
	// taşlar farklı açıda dizilidir: bakana dönük olanlar parlar
	vec3 q = texture(nrm, UV).xyz * 2.0 - 1.0;
	float par = pow(clamp(dot(normalize(NORMAL + (TANGENT * q.x + BINORMAL * q.y) * 1.1), VIEW), 0.0, 1.0), 9.0);
	EMISSION = t * COLOR.a * (0.55 + 0.75 * par);
}
"""

static func mal(ad: String) -> Material:
	if _mal.has(ad):
		return _mal[ad]
	if ad == "altin":
		var sh := Shader.new()
		sh.code = ALTIN_KOD
		var g := ShaderMaterial.new()
		g.shader = sh
		g.set_shader_parameter("doku", load(D + "altin.webp"))
		g.set_shader_parameter("nrm", load(D + "altin_n.webp"))
		g.set_shader_parameter("leke", load(D + "leke.webp"))
		_mal[ad] = g
		return g
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42
	m.metallic_specular = 0.5
	match ad:
		"kaplama", "doseme", "oyma":
			m.albedo_texture = load(D + ad + ".webp")
			m.normal_enabled = true
			m.normal_texture = load(D + ad + "_n.webp")
			m.normal_scale = 1.0
			m.roughness = {"kaplama": 0.40, "doseme": 0.34, "oyma": 0.62}[ad]
		"beyaz", "verde", "porfir", "omfalion":
			m.albedo_texture = load(D + ad + ".webp")
			m.roughness = {"beyaz": 0.45, "verde": 0.26, "porfir": 0.26, "omfalion": 0.30}[ad]
		"gumus":
			m.albedo_texture = load(D + "oyma.webp")
			m.normal_enabled = true
			m.normal_texture = load(D + "oyma_n.webp")
			m.metallic = 0.55
			m.roughness = 0.36
		"tunc", "pirinc":
			m.metallic = 0.5
			m.roughness = 0.42 if ad == "tunc" else 0.32
		"pencere":
			m.albedo_color = Color(0.25, 0.25, 0.25)
			m.albedo_texture = load(D + "pencere.webp")
			m.emission_enabled = true
			m.emission_texture = load(D + "pencere.webp")
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 1.35
		"mat":
			m.roughness = 0.85
			m.metallic_specular = 0.25
		"mum":
			m.roughness = 0.55
			m.emission_enabled = true
			m.emission = Color("5a4a2a")
			m.emission_energy_multiplier = 0.35
		"alev":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.9, 1.35, 0.62)
		"cam":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.08
			m.emission_enabled = true
			m.emission = Color("ffcf80")
			m.emission_energy_multiplier = 0.25
		_:      # resimler: meryem, pantokrator, serafim, leon, ikona
			m.albedo_texture = load(D + ad + ".webp")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.5
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 0.32 if ad != "ikona" else 0.10
			if ad != "ikona":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.5
	_mal[ad] = m
	return m


# ---------------------------------------------------------------- ağ toplayıcı

class Ag:
	var s := {}

	func al(m: String) -> Dictionary:
		if not s.has(m):
			s[m] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
		return s[m]

	## Düz dörtgen: a sol alt köşe, u sağa, v yukarı; yüz u × v yönüne bakar
	func dort(m: String, a: Vector3, u: Vector3, v: Vector3, uv: Rect2, c := Color.WHITE) -> void:
		dort4(m, [a, a + u, a + u + v, a + v], [uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)], u.cross(v).normalized(), c)

	func dort4(m: String, p: Array, t: Array, n: Vector3, c := Color.WHITE) -> void:
		var d := al(m)
		var k: int = d.v.size()
		for i in 4:
			d.v.append(p[i])
			d.n.append(n)
			d.u.append(t[i])
			d.c.append(c)
		var on: bool = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(n) >= 0.0
		for q: int in ([0, 2, 1, 0, 3, 2] if on else [0, 1, 2, 0, 2, 3]):
			d.i.append(k + q)

	## Eğri yüzey: f(u, v) -> Vector3, t(u, v, p) -> Vector2, r(u, v, p) -> Color; bak'a dönük (disa: tersine)
	func yuz(m: String, nu: int, nv: int, f: Callable, t: Callable, bak: Vector3, disa := false, r := Callable(), kapali := false) -> void:
		var d := al(m)
		var k: int = d.v.size()
		var g := PackedVector3Array()
		for i in nu + 1:
			for j in nv + 1:
				g.append(f.call(float(i) / nu, float(j) / nv))
		var w := nv + 1
		var nn := PackedVector3Array()
		var isaret := 0.0
		for i in nu + 1:
			for j in nv + 1:
				var i0 := i - 1 if i > 0 else (nu - 1 if kapali else 0)
				var i1 := i + 1 if i < nu else (1 if kapali else nu)
				var a := g[i1 * w + j] - g[i0 * w + j]
				var b := g[i * w + mini(j + 1, nv)] - g[i * w + maxi(j - 1, 0)]
				var n := a.cross(b)
				if n.length_squared() < 1e-12:
					var j2 := clampi(j, 1, nv - 1)
					n = (g[i1 * w + j2] - g[i0 * w + j2]).cross(b)
				n = n.normalized()
				nn.append(n)
				isaret += n.dot(bak - g[i * w + j])
		var y := (1.0 if isaret >= 0.0 else -1.0) * (-1.0 if disa else 1.0)
		for i in nu + 1:
			for j in nv + 1:
				var p := g[i * w + j]
				d.v.append(p)
				d.n.append(nn[i * w + j] * y)
				d.u.append(t.call(float(i) / nu, float(j) / nv, p))
				d.c.append(r.call(float(i) / nu, float(j) / nv, p) if r.is_valid() else Color.WHITE)
		for i in nu:
			for j in nv:
				var q := k + i * w + j
				for e: int in ([q, q + w + 1, q + w, q, q + 1, q + w + 1] if y > 0.0 else [q, q + w, q + w + 1, q, q + w + 1, q + 1]):
					d.i.append(e)

	## Pahlı kutu; doku metre ile (ol: metre başına tekrar)
	func kutu(m: String, xf: Transform3D, b: Vector3, pah := 0.02, ol := 0.6, c := Color.WHITE) -> void:
		var h := b * 0.5
		var i := h - Vector3.ONE * minf(pah, minf(h.x, minf(h.y, h.z)) * 0.9)
		var uv := func(p: Vector3, e: int) -> Vector2:
			return (Vector2(p.z + p.x * 0.3, -p.y) if e == 0 else (Vector2(p.x, p.z) if e == 1 else Vector2(p.x, -p.y))) * ol + Vector2(0.13, 0.37)
		for e in 3:
			var a := (e + 1) % 3
			var o := (e + 2) % 3
			for sg: float in [-1.0, 1.0]:
				var p: Array = []
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var v := Vector3.ZERO
					v[e] = h[e] * sg
					v[a] = i[a] * q.x
					v[o] = i[o] * q.y
					p.append(v)
				var n := Vector3.ZERO
				n[e] = sg
				dort4(m, p.map(func(x: Vector3) -> Vector3: return xf * x), p.map(func(x: Vector3) -> Vector2: return uv.call(x, e)), (xf.basis * n).normalized(), c)
				for sh: float in [-1.0, 1.0]:      # e-a kenarının pahı
					var p2: Array = []
					for q: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1)]:
						var v := Vector3.ZERO
						v[e] = (h[e] if q.x < 0.5 else i[e]) * sg
						v[a] = (i[a] if q.x < 0.5 else h[a]) * sh
						v[o] = i[o] * q.y
						p2.append(v)
					var n2 := Vector3.ZERO
					n2[e] = sg
					n2[a] = sh
					dort4(m, p2.map(func(x: Vector3) -> Vector3: return xf * x), p2.map(func(x: Vector3) -> Vector2: return uv.call(x, e)), (xf.basis * n2).normalized(), c)

	## Çevrilmiş kesit: prof [Vector3(yarıçap, y, v)…]; us: çevrede kaç doku; ez: x ölçeği (oval)
	func torna(m: String, xf: Transform3D, prof: Array, n: int, us: float, c := Color.WHITE, a0 := 0.0, a1 := TAU, ez := 1.0) -> void:
		var d := al(m)
		for j in prof.size() - 1:
			var p: Vector3 = prof[j]
			var q: Vector3 = prof[j + 1]
			if Vector2(p.x - q.x, p.y - q.y).length() < 0.0005:
				continue
			var nr := func(w: int) -> Vector2:      # köşe normali: kırılma 40 dereceden azsa yumuşak
				var ke := Vector2(q.y - p.y, p.x - q.x).normalized()
				var o := w - 1 if w == j else w + 1
				if o >= 0 and o < prof.size():
					var t := Vector2((prof[o] as Vector3).x, (prof[o] as Vector3).y)
					var h := Vector2((prof[w] as Vector3).x, (prof[w] as Vector3).y)
					var kk := (Vector2(h.y - t.y, t.x - h.x) if w == j else Vector2(t.y - h.y, h.x - t.x)).normalized()
					if kk.dot(ke) > 0.72:
						return (kk + ke).normalized()
				return ke
			var n0: Vector2 = nr.call(j)
			var n1: Vector2 = nr.call(j + 1)
			var k: int = d.v.size()
			for i in n + 1:
				var a := lerpf(a0, a1, float(i) / n)
				var y := Vector3(sin(a) * ez, 0, cos(a))
				for w in 2:
					var r: Vector3 = p if w == 0 else q
					var nm: Vector2 = n0 if w == 0 else n1
					d.v.append(xf * (Vector3(y.x * r.x, r.y, y.z * r.x)))
					d.n.append((xf.basis * Vector3(sin(a) / ez * nm.x, nm.y, cos(a) * nm.x)).normalized())
					d.u.append(Vector2(us * float(i) / n, r.z))
					d.c.append(c)
			for i in n:
				var e := k + i * 2
				for t: int in [e, e + 1, e + 3, e, e + 3, e + 2]:
					d.i.append(t)

	## Silme: yatay çizgi boyunca kesit; prof [Vector3(dışa, yukarı, v)…]; yon: +1 çizginin solu
	func silme(m: String, yol: Array, prof: Array, yon := 1.0, us := 0.6, kapali := false, c := Color.WHITE) -> void:
		var n := yol.size()
		var son := n if kapali else n - 1
		var dn := func(i: int) -> Vector3:
			var e: Vector3 = (yol[(i + 1) % n] as Vector3) - yol[i % n]
			e.y = 0
			return Vector3.UP.cross(e.normalized()) * yon
		var gon := func(i: int) -> Vector3:
			var a: Vector3 = dn.call(posmod(i - 1, n)) if (kapali or i > 0) else dn.call(i)
			var b: Vector3 = dn.call(i % n) if (kapali or i < n - 1) else dn.call(n - 2)
			return (a + b) / maxf(1.0 + a.dot(b), 0.35)
		var u := 0.0
		for i in son:
			var p: Vector3 = yol[i]
			var q: Vector3 = yol[(i + 1) % n]
			var g0: Vector3 = gon.call(i)
			var g1: Vector3 = gon.call(i + 1) if (kapali or i + 1 < n) else dn.call(n - 2)
			var nn: Vector3 = dn.call(i)
			var u1 := u + p.distance_to(q) * us
			for j in prof.size() - 1:
				var a: Vector3 = prof[j]
				var b: Vector3 = prof[j + 1]
				var nr := (nn * (b.y - a.y) + Vector3.UP * (a.x - b.x)).normalized()
				dort4(m, [p + g0 * a.x + Vector3.UP * a.y, q + g1 * a.x + Vector3.UP * a.y, q + g1 * b.x + Vector3.UP * b.y, p + g0 * b.x + Vector3.UP * b.y],
					[Vector2(u, a.z), Vector2(u1, a.z), Vector2(u1, b.z), Vector2(u, b.z)], nr, c)
			u = u1

	func kur(parent: Node3D, ad: String, menzil := 75.0, golge := true) -> void:
		for m: String in s:
			var d: Dictionary = s[m]
			var ar := []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX] = d.v
			ar[Mesh.ARRAY_NORMAL] = d.n
			ar[Mesh.ARRAY_TEX_UV] = d.u
			ar[Mesh.ARRAY_COLOR] = d.c
			ar[Mesh.ARRAY_INDEX] = d.i
			if not m in ["pencere", "alev", "cam", "omfalion"]:
				var M: GDScript = load("res://scripts/level/ayasofya_model.gd")
				var cc: PackedColorArray = d.c
				var vv: PackedVector3Array = d.v
				for i in cc.size():
					var t: float = M.ton(vv[i])
					cc[i] = Color(cc[i].r * t, cc[i].g * t, cc[i].b * t, cc[i].a * (t if m == "altin" else 1.0))
				ar[Mesh.ARRAY_COLOR] = cc
			var st := SurfaceTool.new()
			st.create_from_arrays(ar)
			if m in ["altin", "kaplama", "doseme", "oyma", "gumus"]:
				st.generate_tangents()
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [ad, m]
			mi.mesh = st.commit()
			mi.material_override = load("res://scripts/level/ayasofya_model.gd").mal(m)
			mi.visibility_range_end = menzil
			mi.set_meta("birlesik", true)
			mi.set_meta("no_walk", true)
			if not golge or m in ["alev", "cam", "pencere", "pantokrator", "meryem", "serafim", "leon"]:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
		s.clear()


## Derinlik: yan nefler, galeriler ve köşe balkonlarının ardı pencereden uzak, loş; kubbe altı aydınlık (merkeze göre yer)
static func ton(p: Vector3) -> float:
	var ax := absf(p.x)
	var az := absf(p.z)
	if p.z > 16.9:
		return 0.80
	if p.z < -16.0:
		return lerpf(0.80, 1.0, smoothstep(4.0, 9.0, p.y))
	var ic := smoothstep(11.05, 12.0, ax)                                    # revakın ardı
	ic = maxf(ic, smoothstep(0.15, 1.1, az - (13.2 - 0.422 * (ax - 5.5))) * smoothstep(5.3, 6.2, ax))      # köşenin ardı
	var kat := 0.56 if p.y < 7.2 else (0.46 if p.y < 12.05 else 1.0)
	var t := lerpf(1.0, kat, ic)
	return t * lerpf(0.88, 1.0, smoothstep(0.0, 9.0, p.y))


# ---------------------------------------------------------------- yapı parçaları

const SILME := [Vector3(0.0, 0.0, 0.515), Vector3(0.05, 0.0, 0.515), Vector3(0.05, 0.05, 0.505), Vector3(0.09, 0.07, 0.99), Vector3(0.20, 0.17, 0.77),
	Vector3(0.22, 0.17, 0.51), Vector3(0.22, 0.21, 0.515), Vector3(0.20, 0.21, 0.745), Vector3(0.31, 0.38, 0.505), Vector3(0.34, 0.38, 0.505), Vector3(0.34, 0.45, 0.515), Vector3(0.0, 0.45, 0.515)]
const INCE := [Vector3(0.0, 0.0, 0.515), Vector3(0.03, 0.0, 0.505), Vector3(0.05, 0.04, 0.99), Vector3(0.14, 0.18, 0.77), Vector3(0.17, 0.18, 0.51), Vector3(0.17, 0.25, 0.515), Vector3(0.0, 0.25, 0.515)]
const TAS := Color("f4ecdc")
const PARLAK := Color(1, 1, 1, 0.34)

static func _kp(y: float, h := 8.0) -> float:
	return 1.0 - y / h


## Mermer kaplama düz duvar: a sol alt köşe, u yönü ve boyu; y a.y'den; dokunun y0'ından başlar
static func kaplama(g: Ag, a: Vector3, u: Vector3, h: float, y0 := 0.0, u0 := 0.0, k := 1.0) -> void:
	if u.length() < 0.01 or h < 0.01:
		return
	g.dort("kaplama", a, u, Vector3(0, h, 0), Rect2(u0, _kp(y0), u.length() / 4.0 / k, -h / 8.0 / k), Color("f6f0e4"))


static func altin(g: Ag, a: Vector3, u: Vector3, v: Vector3, isik := 0.34) -> void:
	g.dort("altin", a, u, v, Rect2(a.x + a.z, -a.y, u.length(), -v.length()), Color(1, 1, 1, isik))


## Delikli kaplama duvar (kapılar): delik [x0, x1, y üst]; a: başlangıç, d: yön, L: boy
static func kaplama_kapili(g: Ag, a: Vector3, d: Vector3, L: float, h: float, delik: Array, y0 := 0.0, k := 1.0) -> void:
	var x := 0.0
	for q: Array in delik:
		kaplama(g, a + d * x, d * (float(q[0]) - x), h, y0, x / 4.0 / k, k)
		kaplama(g, a + d * float(q[0]) + Vector3(0, float(q[2]), 0), d * (float(q[1]) - float(q[0])), h - float(q[2]), y0 + float(q[2]) / k, float(q[0]) / 4.0 / k, k)
		x = q[1]
	kaplama(g, a + d * x, d * (L - x), h, y0, x / 4.0 / k, k)


## Sütun: Attika kaide, gövde (şişkin), tunç bilezikler, sepet başlık ve üzengi taşı; h: üzengi üstü
static func sutun(g: Ag, tas: String, p: Vector3, r: float, h: float, n := 20) -> void:
	var xf := Transform3D(Basis.IDENTITY, p)
	g.kutu("beyaz", xf.translated(Vector3(0, r * 0.18, 0)), Vector3(r * 2.95, r * 0.36, r * 2.95), 0.015, 0.7, TAS)
	var b := r
	g.torna("beyaz", xf, [Vector3(b * 1.36, b * 0.36, 0.0), Vector3(b * 1.45, b * 0.48, 0.05), Vector3(b * 1.45, b * 0.60, 0.1), Vector3(b * 1.36, b * 0.70, 0.15), Vector3(b * 1.20, b * 0.74, 0.2),
		Vector3(b * 1.16, b * 0.88, 0.25), Vector3(b * 1.24, b * 0.94, 0.3), Vector3(b * 1.28, b * 1.03, 0.32), Vector3(b * 1.22, b * 1.13, 0.36), Vector3(b * 1.04, b * 1.17, 0.4)], n, 2.0, TAS)
	var kap := r * 1.55          # başlık yüksekliği
	var uz := r * 0.55           # üzengi taşı
	var y0 := b * 1.16
	var y1 := h - kap - uz
	var pr: Array = []
	for i in 7:
		var t := i / 6.0
		pr.append(Vector3(r * (1.0 + 0.035 * sin(PI * minf(t * 1.25, 1.0)) - 0.10 * t), lerpf(y0, y1, t), -lerpf(y0, y1, t) / 1.3))
	g.torna(tas, xf, pr, n, maxf(1.0, roundf(TAU * r / 1.3)))
	for q: Array in [[y0 + 0.02, 1.0], [y1 - 0.09, 0.9]]:
		g.torna("tunc", xf, [Vector3(r * q[1], q[0], 0), Vector3(r * q[1] + 0.022, q[0] + 0.012, 0), Vector3(r * q[1] + 0.022, q[0] + 0.065, 0), Vector3(r * q[1], q[0] + 0.077, 0)], n, 1.0, Color("7a5c30"))
	# sepet başlık: dipte yuvarlak, üstte kare
	var bas := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ks := smoothstep(0.35, 1.0, v)
		var c := cos(a)
		var s := sin(a)
		var kr := 1.0 / maxf(absf(c), absf(s))
		var ra := r * lerpf(0.94, 1.36, pow(v, 1.5) * 0.75 + v * 0.25) * lerpf(1.0, minf(kr, 1.30), ks) + r * 0.05 * sin(v * PI)
		return p + Vector3(s * ra, y1 + kap * v, c * ra)
	g.yuz("oyma", 32, 8, bas, func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * 2.0, 0.495 * (1.0 - v)), p + Vector3(0, y1 + kap * 0.4, 0), true,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("efe3cc").darkened(0.18 * (1.0 - v)), true)
	# üzengi: ters kesik piramit, dört yüz
	var e0 := r * 1.40
	var e1 := r * 1.68
	for k in 4:
		var q := Basis(Vector3.UP, k * PI / 2.0)
		var ya := h - uz
		g.dort4("oyma", [p + q * Vector3(-e0, ya, e0), p + q * Vector3(e0, ya, e0), p + q * Vector3(e1, h - r * 0.12, e1), p + q * Vector3(-e1, h - r * 0.12, e1)],
			[Vector2(0, 0.745), Vector2(0.3, 0.745), Vector2(0.3, 0.51), Vector2(0, 0.51)], (q * Vector3(0, -0.3, 1)).normalized(), Color("efe6d4"))
		g.dort4("beyaz", [p + q * Vector3(-e1, h - r * 0.12, e1), p + q * Vector3(e1, h - r * 0.12, e1), p + q * Vector3(e1, h, e1), p + q * Vector3(-e1, h, e1)],
			[Vector2(0, 0.1), Vector2(0.4, 0.1), Vector2(0.4, 0), Vector2(0, 0)], q * Vector3(0, 0, 1), TAS)


## Kemer: üzengi ortası c, açıklık yönü d, yarım açıklık a, yükseklik b, derinlik der, kuşak kalınlığı kal
static func kemer(g: Ag, ic: String, c: Vector3, d: Vector3, a: float, b: float, der: float, kal: float, n := 18, cik := 0.05, kusak := "oyma") -> void:
	var w := d.cross(Vector3.UP)
	var ev := 1.0
	g.yuz(ic, n, 1, func(u: float, v: float) -> Vector3: return c + d * (-cos(u * PI) * a) + Vector3.UP * (sin(u * PI) * b) + w * ((v - 0.5) * der),
		func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * PI * (a + b) * 0.5 * ev, v * der), c, false,
		func(_u: float, _v: float, _p: Vector3) -> Color: return Color(1, 1, 1, 0.30))
	if kal <= 0.0:
		return
	var L := PI * (a + b) * 0.5
	for sg: float in [-1.0, 1.0]:
		for i in n:
			var p: Array = []
			var t: Array = []
			for q: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
				var o := q.x / n * PI
				var k := kal * q.y
				p.append(c + d * (-cos(o) * (a + k)) + Vector3.UP * (sin(o) * (b + k)) + w * sg * (der * 0.5 + cik * (0.4 + 0.6 * q.y)))
				t.append(Vector2(q.x / n * L * 0.55, 0.985 if q.y < 0.5 else 0.755))
			g.dort4(kusak, p, t, w * sg, Color("f1e8d6") if kusak == "oyma" else Color(1, 1, 1, 0.4))
			var o0 := float(i) / n * PI
			var o1 := float(i + 1) / n * PI
			var f := func(o: float, kk: float) -> Vector3: return c + d * (-cos(o) * (a + kal)) + Vector3.UP * (sin(o) * (b + kal)) + w * sg * (der * 0.5 + kk)
			g.dort4("beyaz", [f.call(o0, 0.0), f.call(o1, 0.0), f.call(o1, cik), f.call(o0, cik)], [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.05), Vector2(0, 0.05)], (d * -cos((o0 + o1) * 0.5) + Vector3.UP * sin((o0 + o1) * 0.5)).normalized(), TAS)


## Kemerlerin üstündeki yüz (alınlık): c0 dan d yönünde, boy L; acik: [[orta, a, b]…]; y0 üzengi, y1 üst; der: duvar kalınlığı
static func alinlik(g: Ag, m: String, c0: Vector3, d: Vector3, L: float, acik_: Array, y0: float, y1: float, der: float, renk := Color.WHITE) -> void:
	var xs: Array = [0.0, L]
	for q: Array in acik_:
		for i in 17:
			xs.append(clampf(float(q[0]) - cos(i / 16.0 * PI) * float(q[1]), 0.0, L))
	xs.sort()
	var alt := func(x: float) -> float:
		for q: Array in acik_:
			var t := (x - float(q[0])) / float(q[1])
			if absf(t) < 1.0:
				return y0 + float(q[2]) * sqrt(1.0 - t * t)
		return y0
	var w := d.cross(Vector3.UP)
	for sg: float in [-1.0, 1.0]:
		for i in xs.size() - 1:
			var x0: float = xs[i]
			var x1: float = xs[i + 1]
			if x1 - x0 < 0.002:
				continue
			var a0: float = alt.call(x0 + 0.0008)
			var a1: float = alt.call(x1 - 0.0008)
			var p := func(x: float, y: float) -> Vector3: return Vector3(c0.x, 0, c0.z) + d * x + Vector3.UP * y + w * sg * der * 0.5
			var t := func(x: float, y: float) -> Vector2:
				return Vector2(x * 0.17, 0.745 - 0.235 * (y - y0) / (y1 - y0)) if m == "oyma" else Vector2(x, -y)
			g.dort4(m, [p.call(x0, a0), p.call(x1, a1), p.call(x1, y1), p.call(x0, y1)], [t.call(x0, a0), t.call(x1, a1), t.call(x1, y1), t.call(x0, y1)], w * sg, renk)


## Haç tonoz gözü (altin): köşeler x0..x1, z0..z1; üzengi y, yükseklik b
static func tonoz(g: Ag, x0: float, x1: float, z0: float, z1: float, y: float, b: float, isik := 0.20) -> void:
	var f := func(u: float, v: float) -> Vector3:
		var a := u * 2.0 - 1.0
		var c := v * 2.0 - 1.0
		return Vector3(lerpf(x0, x1, u), y + b * maxf(sqrt(maxf(1.0 - a * a, 0.0)), sqrt(maxf(1.0 - c * c, 0.0))), lerpf(z0, z1, v))
	g.yuz("altin", 16, 16, f, func(_u: float, _v: float, p: Vector3) -> Vector2: return Vector2(p.x, p.z), Vector3((x0 + x1) * 0.5, y - 4.0, (z0 + z1) * 0.5), false,
		func(u: float, v: float, _p: Vector3) -> Color:
			var k := 1.0 - 0.45 * smoothstep(0.75, 1.0, maxf(absf(u * 2.0 - 1.0), absf(v * 2.0 - 1.0)))
			return Color(k, k, k, isik * k))


## Kemerli pencere: dip ortası c, sağ yön s (birim), en w, boy h; normal s × yukarı
static func pencere(g: Ag, c: Vector3, s: Vector3, w: float, h: float, cer := 0.10, der := 0.10, up := Vector3.UP) -> void:
	var n := s.cross(up).normalized()
	var r := w * 0.5
	var ku := h - r
	var d := g.al("pencere")
	var hat: Array = [[Vector2(-r, 0), Vector2(-1, 0)]]
	for i in 11:
		var a := PI - PI * i / 10.0
		hat.append([Vector2(cos(a) * r, ku + sin(a) * r), Vector2(cos(a), sin(a))])
	hat.append([Vector2(r, 0), Vector2(1, 0)])
	var k: int = d.v.size()
	var orta := Vector2(0, h * 0.5)
	for q: Vector2 in [orta] + hat.map(func(x: Array) -> Vector2: return x[0]):
		d.v.append(c + s * q.x + up * q.y + n * 0.015)
		d.n.append(n)
		d.u.append(Vector2(q.x / w + 0.5, 1.0 - q.y / h))
		d.c.append(Color.WHITE)
	for i in hat.size():
		for q: int in [k, k + 1 + i, k + 1 + (i + 1) % hat.size()]:
			d.i.append(q)
	var p := func(i: int, dis: float, on: float) -> Vector3:
		var q: Vector2 = (hat[i][0] as Vector2) + (hat[i][1] as Vector2) * dis
		return c + s * q.x + up * q.y + n * on
	for i in hat.size() - 1:
		var ni: Vector2 = (((hat[i][1] as Vector2) + hat[i + 1][1]) as Vector2).normalized()
		var dn := s * ni.x + up * ni.y
		var t := [Vector2(0, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.08), Vector2(0, 0.08)]
		g.dort4("beyaz", [p.call(i, 0.0, 0.0), p.call(i + 1, 0.0, 0.0), p.call(i + 1, 0.0, der), p.call(i, 0.0, der)], t, -dn, TAS.darkened(0.25))
		g.dort4("beyaz", [p.call(i, 0.0, der), p.call(i + 1, 0.0, der), p.call(i + 1, cer, der * 0.7), p.call(i, cer, der * 0.7)], t, (n + dn * 0.3).normalized(), TAS)
		g.dort4("beyaz", [p.call(i, cer, der * 0.7), p.call(i + 1, cer, der * 0.7), p.call(i + 1, cer, 0.0), p.call(i, cer, 0.0)], t, dn, TAS.darkened(0.12))
	g.kutu("beyaz", Transform3D(Basis(s, up, n), c + n * der * 0.6 - up * 0.05), Vector3(w + cer * 3.0, 0.10, der * 1.6), 0.02, 0.8, TAS)


## İki eğri arası yüzey (A alt, B üst); sis: dışa kabarma (merkezden)
static func gergi(g: Ag, A: Array, B: Array, mrk: Vector3, sis: float, nv: int, isik0: float, isik1: float) -> void:
	var n := A.size() - 1
	var f := func(u: float, v: float) -> Vector3:
		var i := int(roundf(u * n))
		var p := (A[i] as Vector3).lerp(B[i], v)
		p += (p - mrk).normalized() * sin(PI * v) * sis
		if p.y < 16.04:
			p.z = clampf(p.z, -15.94, 15.94)      # uç duvarın tuğla yüzünü geçmesin
		return p
	g.yuz("altin", n, nv, f, func(u: float, v: float, p: Vector3) -> Vector2: return Vector2(atan2(p.x - mrk.x, p.z - mrk.z) * 8.0, -p.y), mrk, false,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, lerpf(isik0, isik1, v)))


static func ornekle(yol: Array, n: int) -> Array:
	var L := [0.0]
	for i in yol.size() - 1:
		L.append(float(L[i]) + (yol[i] as Vector3).distance_to(yol[i + 1]))
	var c: Array = []
	for k in n + 1:
		var s: float = float(L[-1]) * k / n
		var i := 0
		while i < yol.size() - 2 and float(L[i + 1]) < s:
			i += 1
		c.append((yol[i] as Vector3).lerp(yol[i + 1], clampf((s - float(L[i])) / maxf(float(L[i + 1]) - float(L[i]), 0.0001), 0.0, 1.0)))
	return c


## Oymalı mermer levha (korkuluk): a'dan b'ye, yükseklik h
static func levha(g: Ag, a: Vector3, b: Vector3, h: float, kal := 0.12) -> void:
	var d := (b - a)
	var L := d.length()
	d /= L
	var n := d.cross(Vector3.UP)
	var xf := Transform3D(Basis(d, Vector3.UP, n), (a + b) * 0.5 + Vector3(0, h * 0.5, 0))
	g.kutu("beyaz", xf, Vector3(L, h, kal), 0.02, 0.55, TAS)
	g.kutu("beyaz", xf.translated_local(Vector3(0, h * 0.5 + 0.02, 0)), Vector3(L + 0.02, 0.10, kal + 0.10), 0.03, 0.55, TAS)
	g.kutu("beyaz", xf.translated_local(Vector3(0, -h * 0.5 + 0.06, 0)), Vector3(L + 0.02, 0.12, kal + 0.08), 0.03, 0.55, TAS)
	var k := maxi(1, int(roundf(L / 1.5)))
	for sg: float in [-1.0, 1.0]:
		var z := kal * 0.5 + 0.004
		for i in k:
			var w := L / k
			var x := -L * 0.5 + w * (i + 0.5)
			var ix := w - 0.20
			var iy := h - 0.34
			var y := 0.03
			# çerçeve bandı (inci dizisi) ve ortada baklava içinde çark
			for q: Array in [[Vector3(0, iy * 0.5, 0), ix, 0.05, 0.0], [Vector3(0, -iy * 0.5, 0), ix, 0.05, 0.0], [Vector3(ix * 0.5, 0, 0), iy, 0.05, 90.0], [Vector3(-ix * 0.5, 0, 0), iy, 0.05, 90.0]]:
				g.kutu("beyaz", xf.translated_local(Vector3(x, y, sg * z) + (q[0] as Vector3)) * Transform3D(Basis(Vector3.BACK, deg_to_rad(q[3])), Vector3.ZERO), Vector3(q[1], q[2], 0.035), 0.012, 0.8, Color("fff8ea"))
			var eg := atan2(iy, ix)
			for q: Array in [[0.25, 0.25, 1.0], [-0.25, 0.25, -1.0], [0.25, -0.25, -1.0], [-0.25, -0.25, 1.0]]:
				g.kutu("beyaz", xf.translated_local(Vector3(x + ix * q[0], y + iy * q[1], sg * z)) * Transform3D(Basis(Vector3.BACK, -eg * q[2]), Vector3.ZERO), Vector3(Vector2(ix, iy).length() * 0.5, 0.035, 0.03), 0.012, 0.8, Color("fff8ea"))
			var rr := minf(ix, iy) * 0.24
			var cx := xf.translated_local(Vector3(x, y, sg * (z - 0.004))) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 * sg), Vector3.ZERO)
			g.torna("oyma", cx, [Vector3(rr, 0.0, 0.51), Vector3(rr, 0.03, 0.505), Vector3(rr * 0.82, 0.04, 0.51), Vector3(rr * 0.76, 0.012, 0.77), Vector3(rr * 0.30, 0.018, 0.95), Vector3(rr * 0.22, 0.04, 0.51), Vector3(0.0, 0.05, 0.505)], 18, 1.0, Color("fff4e0"))


# ---------------------------------------------------------------- kuruluş

static func kur(root: Node3D, cami: bool) -> void:
	_zemin(root, cami)
	for sx: float in [-1.0, 1.0]:
		_yan(root, sx)
		LoadingScreen.nabiz("ayasofya_model")
	for sz: float in [-1.0, 1.0]:
		_uc(root, sz)
		LoadingScreen.nabiz("ayasofya_model")
	_kule(root)
	LoadingScreen.nabiz("ayasofya_model")
	_kubbe(root)
	LoadingScreen.nabiz("ayasofya_model")
	_apsis(root, cami)
	_narteks(root)
	LoadingScreen.nabiz("ayasofya_model")
	if not cami:
		_templon(root)
		_ambon(root)
		ikonluk(root, Vector3(-3.5, 0, 12.5), 0.0)
		mumluk(root, Vector3(-3.5, 0, 13.75), 11, 7)      # ikonun yanında; önünde duran kadının içinde değil
	_kandiller(root)
	_huzmeler(root)


static func _zemin(root: Node3D, cami: bool) -> void:
	var g := Ag.new()
	g.yuz("doseme", 44, 44, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-15.97, 15.97, u), 0.03, lerpf(15.97, -15.97, v)),
		func(_u: float, _v: float, p: Vector3) -> Vector2: return Vector2(p.x, p.z) / 4.0, Vector3(0, 9, 0), false,
		func(_u: float, _v: float, p: Vector3) -> Color: return Color("f3ecdf").darkened(0.38 * _dip(p)))
	for zz: float in [-9.0, -3.0, 3.0, 9.0]:      # "cennet ırmakları"
		for q: Array in [["beyaz", 0.50, 0.034], ["verde", 0.38, 0.0375]]:
			g.dort(q[0], Vector3(-11.0, q[2], zz + q[1]), Vector3(22.0, 0, 0), Vector3(0, 0, -2.0 * q[1]), Rect2(0, 0, 22.0 * 0.8, -1.6 * q[1]), Color("f0eadc"))
	g.dort("omfalion", Vector3(3.4, 0.048, -3.9), Vector3(5.2, 0, 0), Vector3(0, 0, -5.2), Rect2(0, 1, 1, -1))
	g.dort("doseme", Vector3(-5.6, 0.03, -15.97), Vector3(11.2, 0, 0), Vector3(0, 0, -6.4), Rect2(0, 0, 2.8, -1.6), Color("f3ecdf"))
	g.dort("doseme", Vector3(-7.6, 0.045, 21.35), Vector3(23.2, 0, 0), Vector3(0, 0, -5.4), Rect2(0, 0, 5.8, -1.35), Color("efe7d8"))
	g.kur(root, "AyaZemin", 75.0, false)
	# sütun ve kütle diplerinde yumuşak temas gölgesi
	var gl: Array = []
	for sx: float in [-1.0, 1.0]:
		for zz: float in [-4.5, -1.5, 1.5, 4.5]:
			gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.5, 1, 2.5)), Vector3(sx * 11.0, 0.040, zz)))
		for sz: float in [-1.0, 1.0]:
			gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.3, 1, 2.3)), Vector3(sx * 5.5, 0.040, sz * 13.2)))
			if sx > 0.0 or sz < 0.0:
				gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.3, 1, 2.3)), Vector3(sx * 7.7, 0.040, sz * 12.6)))
				gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(6.4, 1, 7.2)), Vector3(sx * 11.5, 0.039, sz * 9.5)))
	gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.7, 1, 2.7)), Vector3(TERLEYEN.x, 0.040, TERLEYEN.z)))
	if not cami:      # ikona duvarının dibi
		gl.append(Transform3D(Basis.IDENTITY.scaled(Vector3(17.0, 1, 2.2)), Vector3(0, 0.041, -10.6)))
	_golge(root, gl)


## Duvar dibi karanlığı (zemin için): dış duvara ve kule köşesine yakınlık
static func _dip(p: Vector3) -> float:
	var d := minf(minf(15.97 - absf(p.x), 15.97 - p.z), 99.0 if absf(p.x) < 5.0 else p.z + 15.97)
	d = minf(d, Vector2(maxf(p.x + 7.0, 0.0), maxf(7.0 - p.z, 0.0)).length())
	return 1.0 - smoothstep(0.0, 1.3, d)


static func _golge(root: Node3D, xf: Array) -> void:
	var m := StandardMaterial3D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	gr.colors = PackedColorArray([Color(0.05, 0.035, 0.02, 0.62), Color(0.05, 0.035, 0.02, 0.50), Color(0.05, 0.035, 0.02, 0.14), Color(0.05, 0.035, 0.02, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	m.albedo_texture = gt
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = -1
	_cok(root, "AyaGolge", PlaneMesh.new(), xf, m, 60.0, 0.5)


static func _cok(root: Node3D, ad: String, mesh: Mesh, xf: Array, m: Material, menzil: float, olc := 1.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, (xf[i] as Transform3D) * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * olc), Vector3.ZERO))
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = menzil
	mi.set_meta("birlesik", true)
	mi.set_meta("no_walk", true)
	root.add_child(mi)
	return mi


# ---------------------------------------------------------------- gün ışığı huzmeleri

const HUZME_KOD := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 renk = vec3(1.0, 0.86, 0.62);
uniform float guc = 0.13;
uniform sampler2D leke : hint_default_white, filter_linear_mipmap, repeat_enable;
varying float boy; varying float yan; varying float kes;
void vertex() {
	vec3 d = MODEL_MATRIX[1].xyz;
	vec3 p = MODEL_MATRIX[3].xyz + d * VERTEX.y;
	vec3 g = normalize(CAMERA_POSITION_WORLD - p);
	vec3 s = cross(normalize(d), g);
	float l = length(s);
	kes = smoothstep(0.10, 0.45, l);      // huzmenin içine bakınca söner
	s /= max(l, 0.001);
	p += s * VERTEX.x * mix(1.0, 1.9, VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	boy = VERTEX.y; yan = VERTEX.x * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float a = pow(max(1.0 - yan * yan, 0.0), 1.6) * smoothstep(0.0, 0.05, boy) * (1.0 - smoothstep(0.35, 1.0, boy) * 0.86);
	a *= 0.75 + 0.5 * texture(leke, vec2(yan * 0.12 + TIME * 0.004, boy * 0.7 - TIME * 0.006)).r;
	ALBEDO = renk * a * guc * kes;
}
"""
const YER_KOD := """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk = vec3(1.0, 0.86, 0.62);
uniform float guc = 0.42;
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float ust = 1.0 - smoothstep(0.0, 0.5, max(length(vec2(u.x, max(-u.y - 0.35, 0.0) * 1.25)) - 0.72, 0.0) * 2.2);
	float e = smoothstep(1.0, 0.62, abs(u.x)) * smoothstep(1.0, 0.72, abs(u.y)) * ust;
	vec2 k = abs(fract(vec2(UV.x * 5.0, UV.y * 8.0)) - 0.5);
	e *= 0.80 + 0.20 * smoothstep(0.48, 0.30, max(k.x, k.y));
	ALBEDO = renk * e * guc;
}
"""
static var _huz: ShaderMaterial
static var _yer: ShaderMaterial

## Güney (x+) timpanon pencerelerinden nefe inen huzmeler ve döşemedeki ışık lekeleri; batı alnından üç huzme
static func _huzmeler(root: Node3D) -> void:
	if _huz == null:
		_huz = ShaderMaterial.new()
		_huz.shader = Shader.new()
		_huz.shader.code = HUZME_KOD
		_huz.set_shader_parameter("leke", load(D + "leke.webp"))
		_yer = ShaderMaterial.new()
		_yer.shader = Shader.new()
		_yer.shader.code = YER_KOD
	var d := Vector3(-0.64, -0.74, 0.20).normalized()
	var xf: Array = []
	var yf: Array = []
	var ekle := func(p: Vector3, yon: Vector3, w: float, h: float) -> void:
		var L := (p.y - 0.06) / -yon.y
		var x := yon.cross(Vector3.RIGHT if absf(yon.x) < 0.8 else Vector3.BACK).normalized()
		xf.append(Transform3D(Basis(x * w, yon * L, x.cross(yon)), p))
		var q := p + yon * L
		var ua := Vector3(yon.x, 0, yon.z).normalized()
		yf.append(Transform3D(Basis(ua.cross(Vector3.UP) * w * 1.25, Vector3.UP, -ua * h * 1.35 * Vector2(yon.x, yon.z).length() / -yon.y), Vector3(q.x, 0.060, q.z)))
	for i in 7:
		if i % 2 == 0:
			ekle.call(Vector3(10.6, 12.75, -4.95 + i * 1.65), d, 0.95, 1.55)
	for i in 5:
		ekle.call(Vector3(10.6, 14.6, -3.3 + i * 1.65), d, 0.95, 1.40)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	q.subdivide_depth = 6
	var m := _cok(root, "AyaHuzme", q, xf, _huz, 80.0)
	m.custom_aabb = AABB(Vector3(-16, 0, -16), Vector3(32, 18, 32))
	_cok(root, "AyaIsikYer", PlaneMesh.new(), yf, _yer, 60.0, 0.5)


## Günün ışığı (saniyede bir): huzmeler ve yerdeki lekeler yalnız güneş güney (+x) pencerelerinden, yeterince yüksekten
## gelirken; siste, akşamda ve ay ışığında yok. guc: güneşin dışarıdaki gücü (içerideki loşluktan önce).
static func gun_bak(root: Node3D, gunes: DirectionalLight3D, guc: float) -> void:
	var gunduz := 1.0
	var env := root.get_viewport().world_3d.environment if root.get_viewport() and root.get_viewport().world_3d else null
	if env and env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var sm := env.sky.sky_material as ProceduralSkyMaterial
		gunduz = smoothstep(0.14, 0.42, sm.sky_top_color.get_luminance() * sm.sky_energy_multiplier)
	elif env and env.has_meta("gun_payi"):      # açık dünyanın gölgelendirici göğü
		gunduz = float(env.get_meta("gun_payi"))
	var yon := (root.global_basis.inverse() * -gunes.global_basis.z).normalized()      # ışığın gidişi (yapının yerelinde)
	var h := smoothstep(0.35, 1.0, guc) * smoothstep(0.1, 0.35, -yon.x) * smoothstep(sin(deg_to_rad(12.0)), sin(deg_to_rad(24.0)), -yon.y) * gunduz
	if gunes.light_color.b > gunes.light_color.r or not gunes.visible:
		h = 0.0      # ay
	gun(gunes.light_color, h, lerpf(0.05, lerpf(0.62, 1.0, h), gunduz))


## Pencerelerin ve huzmelerin rengi, gücü
static func gun(renk: Color, guc := 1.0, cam := 1.0) -> void:
	var p := mal("pencere") as StandardMaterial3D
	p.emission = Color.WHITE.lerp(renk, 0.75)
	p.emission_energy_multiplier = 1.35 * cam
	p.albedo_color = Color(0.25, 0.25, 0.25) * lerpf(0.4, 1.0, cam)
	if _huz:
		var v := Vector3(renk.r, renk.g, renk.b)
		_huz.set_shader_parameter("renk", v)
		_huz.set_shader_parameter("guc", 0.13 * guc)
		_yer.set_shader_parameter("renk", v)
		_yer.set_shader_parameter("guc", 0.34 * guc)


## Yan: zemin revakı, galeri revakı, timpanon, yan nefin tonozları ve duvarı, ayaklar
static func _yan(root: Node3D, sx: float) -> void:
	var g := Ag.new()
	var x := sx * 11.0
	var zs := 7.0 if sx < 0.0 else 7.7          # batıda rampa kulesinin duvarına, doğuda ayağa dayanır
	var d := Vector3(0, 0, 1)
	var c0 := Vector3(x, 0, -7.7)
	var L := zs + 7.7
	# zemin revakı
	var ay := 5.62
	var ac: Array = []
	var ust: Array = []
	var kol := [-4.5, -1.5, 1.5, 4.5]
	for zz: float in kol:
		sutun(g, "verde", Vector3(x, 0, zz), 0.38, ay, 22)
	var sin_ := [-7.7] + kol + [zs]
	for i in 5:
		var a: float = float(sin_[i]) + (0.0 if i == 0 else 0.62)
		var b: float = float(sin_[i + 1]) - (0.0 if i == 4 else 0.62)
		ac.append([(a + b) * 0.5 + 7.7, (b - a) * 0.5, 1.10])
		kemer(g, "altin", Vector3(x, ay, (a + b) * 0.5), d, (b - a) * 0.5, 1.10, 0.92, 0.16, 16)
	alinlik(g, "oyma", c0, d, L, ac, ay, Y1, 0.92, Color("cdb9a4"))
	for sg: float in [-1.0, 1.0]:
		g.silme("oyma", [Vector3(x + sg * 0.46, Y1, -7.7), Vector3(x + sg * 0.46, Y1, zs)], SILME, sg, 0.42, false, Color("f1e8d6"))
	g.dort("beyaz", Vector3(x - 0.46 * 1.0, Y2, zs), Vector3(0.92, 0, 0), Vector3(0, 0, -L), Rect2(0, 0, 0.5, L * 0.5), TAS)
	# galeri revakı
	var gy := 10.18
	var gk := [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]
	for zz: float in gk:
		sutun(g, "verde", Vector3(x, Y2, zz), 0.20, gy - Y2, 14)
	var gs := [-7.7] + gk + [zs]
	for i in 7:
		var a: float = float(gs[i]) + (0.0 if i == 0 else 0.33)
		var b: float = float(gs[i + 1]) - (0.0 if i == 6 else 0.33)
		ust.append([(a + b) * 0.5 + 7.7, (b - a) * 0.5, 0.78])
		kemer(g, "altin", Vector3(x, gy, (a + b) * 0.5), d, (b - a) * 0.5, 0.78, 0.5, 0.10, 12, 0.04)
		levha(g, Vector3(x, Y2, a - (0.0 if i == 0 else 0.10)), Vector3(x, Y2, b + (0.0 if i == 6 else 0.10)), 0.95)
	alinlik(g, "oyma", c0, d, L, ust, gy, Y3, 0.5, Color("cdb9a4"))
	for sg: float in [-1.0, 1.0]:
		g.silme("oyma", [Vector3(x + sg * 0.25, Y3, -7.7), Vector3(x + sg * 0.25, Y3, zs)], INCE, sg, 0.5, false, Color("f1e8d6"))
	# timpanon: büyük kemerin alti, iki sıra pencere
	var xi := sx * 10.72
	for i in 32:
		var z0 := -8.05 + i * 16.1 / 32.0
		var z1 := z0 + 16.1 / 32.0
		var h0 := 7.0 + 9.2 * sqrt(maxf(1.0 - z0 * z0 / 81.0, 0.0))
		var h1 := 7.0 + 9.2 * sqrt(maxf(1.0 - z1 * z1 / 81.0, 0.0))
		g.dort4("altin", [Vector3(xi, Y4 - 0.1, z0), Vector3(xi, Y4 - 0.1, z1), Vector3(xi, maxf(h1, Y4), z1), Vector3(xi, maxf(h0, Y4), z0)],
			[Vector2(z0, -Y4), Vector2(z1, -Y4), Vector2(z1, -h1), Vector2(z0, -h0)], Vector3(-sx, 0, 0), Color(1, 1, 1, 0.42))
	var sag := Vector3.UP.cross(Vector3(-sx, 0, 0))
	for i in 7:
		pencere(g, Vector3(xi, 11.98, -4.95 + i * 1.65), sag, 0.95, 1.55)
	for i in 5:
		pencere(g, Vector3(xi, 13.95, -3.3 + i * 1.65), sag, 0.95, 1.40)
	# büyük kemer
	kemer(g, "altin", Vector3(x, 7.0, 0), d, 9.0, 9.2, 1.4, 0.0, 36)
	_kemer_kusak(g, Vector3(x, 7.0, 0), d, 9.0, 9.2, -sx * 0.7)
	# yan nef: dış duvar, pencereler, tonozlar
	var xw := sx * 15.95
	var zn := 7.0 if sx < 0.0 else 15.95
	var du := Vector3.UP.cross(Vector3(-sx, 0, 0))
	var bas := Vector3(xw, 0.0, zn if du.z < 0.0 else -15.95)
	kaplama(g, bas, du * (zn + 15.95), Y1)
	kaplama(g, bas + Vector3(0, Y2, 0), du * (zn + 15.95), 4.6, 0.0)
	altin(g, bas + Vector3(0, Y2 + 4.6, 0), du * (zn + 15.95), Vector3(0, 4.3, 0), 0.2)
	var goz := [[-7.7, -4.5], [-4.5, -1.5], [-1.5, 1.5], [1.5, 4.5], [4.5, zs]]
	for q: Array in goz:
		tonoz(g, minf(sx * 11.4, xw), maxf(sx * 11.4, xw), q[0], q[1], ay, 1.32)
		pencere(g, Vector3(xw - sx * 0.02, 2.75, (float(q[0]) + float(q[1])) * 0.5), du, 1.15, 3.1, 0.12)
		pencere(g, Vector3(xw - sx * 0.02, 9.0, (float(q[0]) + float(q[1])) * 0.5), du, 1.15, 2.3, 0.12)
		for e: float in [q[0], q[1]]:
			g.kutu("kaplama", Transform3D(Basis.IDENTITY, Vector3(xw - sx * 0.12, ay * 0.5, e)), Vector3(0.24, ay, 0.62), 0.02, 0.25, Color("efe6d6"))
			g.kutu("oyma", Transform3D(Basis.IDENTITY, Vector3(xw - sx * 0.14, ay - 0.10, e)), Vector3(0.32, 0.22, 0.74), 0.03, 0.4, Color("f1e8d6"))
	tonoz(g, minf(sx * 11.3, xw), maxf(sx * 11.3, xw), -15.95, -11.3, ay, 1.32)
	tonoz(g, minf(sx * 13.0, xw), maxf(sx * 13.0, xw), -11.3, -7.7, ay, 1.32)
	if sx < 0.0:
		_terleyen_sutun(g, ay + 1.32)
	if sx > 0.0:
		tonoz(g, 11.3, xw, 11.3, 15.95, ay, 1.32)
		tonoz(g, 13.0, xw, 7.7, 11.3, ay, 1.32)
		pencere(g, Vector3(xw - 0.02, 2.75, 13.6), du, 1.15, 3.1, 0.12)
	# kuzey köşelerde payanda kulesi içeri taşar (x 13,5+, z -13,5'in ardı): iki yüzü kaplı köşe ayağı
	for q: Array in [[0.0, Y1], [Y2, 4.6]]:
		var ka := [Vector3(sx * 15.95, q[0], -13.44), Vector3(sx * 13.44, q[0], -13.44), Vector3(sx * 13.44, q[0], -15.95)]
		if sx < 0.0:
			ka.reverse()
		for i in 2:
			kaplama(g, ka[i + 1], (ka[i] as Vector3) - ka[i + 1], q[1], 0.0, 0.0)
	g.torna("beyaz", Transform3D(Basis.IDENTITY, Vector3(sx * 13.44, 0, -13.44)), [Vector3(0.055, 0.42, 0), Vector3(0.055, Y1, 5)], 8, 0.3, TAS)
	# galerinin tavanı ve uç duvarları
	g.dort("altin", Vector3(minf(sx * 11.2, xw), 11.95, -15.95), Vector3(absf(xw - sx * 11.2), 0, 0), Vector3(0, 0, zn + 15.95), Rect2(0, 0, 4.8, zn + 15.95), Color(0.8, 0.8, 0.8, 0.10))
	# ayaklar (kuzey ve doğuda güney)
	for sz: float in [-1.0, 1.0]:
		if sx < 0.0 and sz > 0.0:
			continue
		var mz := sz * 9.5
		var hat: Array = [Vector3(sx * 10.0, 0, mz - 1.8), Vector3(sx * 10.0, 0, mz + 1.8), Vector3(sx * 13.0, 0, mz + 1.8), Vector3(sx * 13.0, 0, mz - 1.8)]
		if sx > 0.0:
			hat.reverse()
		_blok(g, hat, 0.0, Y1)
		g.silme("oyma", hat.map(func(p: Vector3) -> Vector3: return p + Vector3(0, Y1, 0)), SILME, 1.0, 0.42, true, Color("f1e8d6"))
		g.dort("beyaz", Vector3(sx * 11.5 - 1.5, Y2, mz + 1.8), Vector3(3, 0, 0), Vector3(0, 0, -3.6), Rect2(0, 0, 1, 1), TAS)
		var h2: Array = hat.map(func(p: Vector3) -> Vector3: return Vector3(sx * 10.32, 0, p.z) if absf(p.x) < 10.5 else p)
		_blok(g, h2, Y2, 4.85)
		for p: Vector3 in hat:
			g.torna("beyaz", Transform3D(Basis.IDENTITY, p), [Vector3(0.055, 0.42, 0), Vector3(0.055, Y1, 5)], 8, 0.3, TAS)
	g.kur(root, "AyaYan%s" % ("B" if sx < 0.0 else "D"))


## Terleyen Sütun (Aziz Gregorios): kuzey yan nefte tonozu taşıyan mermer sütun; alt yarısı dövme tunç levhayla kaplı, üç
## kuşaklı, yüzünde başparmakla aşınmış delik. Çarpışması ve etkileşimi ayasofya.gd _piers_and_arcades'te (aynı yer).
const TERLEYEN := Vector3(-13.6, 0, 3.0)

static func _terleyen_sutun(g: Ag, h: float) -> void:
	var r := 0.42
	sutun(g, "beyaz", TERLEYEN, r, h, 26)
	var xf := Transform3D(Basis.IDENTITY, TERLEYEN)
	var k := r * 1.02 + 0.008
	g.torna("pirinc", xf, [Vector3(r * 0.99, 0.94, 0), Vector3(k, 0.95, 0.1), Vector3(k, 1.62, 1.0), Vector3(k, 2.27, 2.0), Vector3(r * 0.99, 2.28, 2.1)], 26, 2.0, Color("c08e52"))
	for y: float in [1.0, 1.6, 2.2]:
		g.torna("pirinc", xf, [Vector3(k, y - 0.05, 0), Vector3(k + 0.02, y - 0.04, 0), Vector3(k + 0.02, y + 0.04, 0), Vector3(k, y + 0.05, 0)], 26, 1.0, Color("d0a062"))
	# başparmak deliği: aşınıp parlamış kenar, karanlık dip (sütunun +z yüzü)
	var dl := xf.translated(Vector3(0, 1.3, k - 0.005)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	g.torna("pirinc", dl, [Vector3(0.082, 0.0, 0), Vector3(0.074, 0.012, 0), Vector3(0.056, 0.016, 0), Vector3(0.042, 0.006, 0)], 20, 1.0, Color("f0cc80"))
	g.torna("mat", dl, [Vector3(0.044, 0.0075, 0), Vector3(0.0, 0.0075, 0)], 20, 1.0, Color("0e0b08"))


## Mermer kaplı dolu blok (saat yönünün tersine dört köşe, dışa bakar)
static func _blok(g: Ag, hat: Array, y: float, h: float) -> void:
	var u := 0.0
	for i in 4:
		var a: Vector3 = hat[i]
		var b: Vector3 = hat[(i + 1) % 4]
		kaplama(g, a + Vector3(0, y, 0), b - a, h, 0.0, u)
		u += a.distance_to(b) / 4.0


## Büyük kemerin nefe bakan mermer kuşağı
static func _kemer_kusak(g: Ag, c: Vector3, d: Vector3, a: float, b: float, on: float) -> void:
	var w := Vector3(on, 0, 0) if absf(d.z) > 0.5 else Vector3(0, 0, on)
	var n := w.normalized()
	for i in 40:
		var o0 := PI * i / 40.0
		var o1 := PI * (i + 1) / 40.0
		var f := func(o: float, k: float, z: float) -> Vector3: return c + d * (-cos(o) * (a + k)) + Vector3.UP * (sin(o) * (b + k * 0.9)) + w + n * z
		var L := (a + b) * 0.5 * PI / 40.0 * 0.42
		g.dort4("oyma", [f.call(o0, -0.02, 0.03), f.call(o1, -0.02, 0.03), f.call(o1, 0.34, 0.07), f.call(o0, 0.34, 0.07)], [Vector2(i * L, 0.745), Vector2((i + 1) * L, 0.745), Vector2((i + 1) * L, 0.505), Vector2(i * L, 0.505)], n, Color("f1e8d6"))
		var m := (o0 + o1) * 0.5
		g.dort4("beyaz", [f.call(o0, -0.02, 0.03), f.call(o1, -0.02, 0.03), f.call(o1, -0.02, -0.06), f.call(o0, -0.02, -0.06)], [Vector2(0, 0), Vector2(0.4, 0), Vector2(0.4, 0.05), Vector2(0, 0.05)], (d * cos(m) - Vector3.UP * sin(m)).normalized(), TAS)


static func _kemer_y(x: float) -> float:
	return 7.0 + 9.2 * sqrt(maxf(1.0 - x * x / 100.0, 0.0))


## Uç bölge (sz -1 apsis, +1 narteks): büyük kemer, köşe balkonları, uç duvar, yarım kubbe
static func _uc(root: Node3D, sz: float) -> void:
	var g := Ag.new()
	var zw := sz * 15.95
	var dx := Vector3(-sz, 0, 0)          # duvara bakanın sağı
	kemer(g, "altin", Vector3(0, 7.0, sz * 9.6), Vector3(1, 0, 0), 10.0, 9.2, 1.4, 0.0, 40)
	_kemer_kusak(g, Vector3(0, 7.0, sz * 9.6), Vector3(1, 0, 0), 10.0, 9.2, -sz * 0.7)
	# kemerin arka yüzünün üstü ve yarım kubbenin dibi (z = ±10,3)
	var zr := sz * 10.32
	for i in 28:
		var x0 := -6.74 + i * 13.48 / 28.0
		var x1 := x0 + 13.48 / 28.0
		var u := func(x: float) -> float: return 15.8 + 4.83 * sqrt(maxf(1.0 - x * x / 47.6 - 0.0178, 0.0)) + 0.02
		g.dort4("altin", [Vector3(x0, _kemer_y(x0), zr), Vector3(x1, _kemer_y(x1), zr), Vector3(x1, u.call(x1), zr), Vector3(x0, u.call(x0), zr)],
			[Vector2(x0, -_kemer_y(x0)), Vector2(x1, -_kemer_y(x1)), Vector2(x1, -float(u.call(x1))), Vector2(x0, -float(u.call(x0)))], Vector3(0, 0, sz), Color(1, 1, 1, 0.34))
	# yarım kubbe
	var hz := Vector3(0, 15.8, sz * 9.4)
	g.yuz("altin", 30, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(-PI / 2.0, PI / 2.0, u)
		var e := v * PI / 2.0
		return hz + Vector3(sin(a) * cos(e) * 6.9, sin(e) * 4.83, sz * cos(a) * cos(e) * 6.9), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * 20.0, -v * 8.0), hz, false,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, lerpf(0.75, 0.40, v)))
	for i in 5:
		if i == 2:
			continue      # ortadaki uç duvarın ardında kalır
		var a := (i - 2) * 0.52
		var o := Vector3(sin(a), 0, sz * cos(a))
		pencere(g, hz + o * 6.80 + Vector3(0, 0.55, 0), Vector3.UP.cross(-o), 0.9, 1.3, 0.09, 0.09, (Vector3.UP - o * 0.18).normalized())
	g.silme("oyma", _halka(Vector3(0, TEPE - 0.22, sz * 9.4), 6.86, -82.0, 82.0, 26, sz), INCE, sz, 0.5, false, Color("f1e8d6"))
	# köşe balkonları: ayak → iki porfir sütun → duvar
	var ay := 5.62
	var gy := 10.18
	for sx: float in [-1.0, 1.0]:
		var kule := sx < 0.0 and sz > 0.0
		var hat: Array = [Vector3(sx * 10.0, 0, sz * 11.3), Vector3(sx * 7.7, 0, sz * 12.6), Vector3(sx * 5.5, 0, sz * 13.2), Vector3(sx * 5.95, 0, zw)]
		if kule:
			hat = [Vector3(-7.0, 0, 13.05), Vector3(-5.5, 0, 13.2), Vector3(-5.95, 0, zw)]
		var son := hat.size() - 1
		for i in range(1, son):
			sutun(g, "porfir", hat[i], 0.34, ay, 22)
			if not kule:
				sutun(g, "porfir", (hat[i] as Vector3) + Vector3(0, Y2, 0), 0.20, gy - Y2, 14)
		for i in son:
			var a: Vector3 = hat[i]
			var b: Vector3 = hat[i + 1]
			var L := a.distance_to(b)
			var d := (b - a) / L
			var p0 := 0.0 if i == 0 else 0.55
			var p1 := L if i == son - 1 else L - 0.55
			var or_ := (p0 + p1) * 0.5
			var ya := (p1 - p0) * 0.5
			kemer(g, "altin", a + d * or_ + Vector3(0, ay, 0), d, ya, 1.10, 0.62, 0.13, 14)
			alinlik(g, "oyma", a, d, L, [[or_, ya, 1.10]], ay, Y1, 0.62, Color("cdb9a4"))
			levha(g, a + d * maxf(p0 - 0.32, 0.0) + Vector3(0, Y2, 0), a + d * minf(p1 + 0.32, L) + Vector3(0, Y2, 0), 0.95)
			if not kule:
				var q0 := 0.0 if i == 0 else 0.33
				var q1 := L if i == son - 1 else L - 0.33
				kemer(g, "altin", a + d * ((q0 + q1) * 0.5) + Vector3(0, gy, 0), d, (q1 - q0) * 0.5, 0.78, 0.5, 0.10, 12, 0.04)
				alinlik(g, "oyma", a, d, L, [[(q0 + q1) * 0.5, (q1 - q0) * 0.5, 0.78]], gy, Y3, 0.5, Color("cdb9a4"))
		for sg: float in [-1.0, 1.0]:
			g.silme("oyma", _kay(hat, 0.31 * sg, Y1), SILME, sg, 0.42, false, Color("f1e8d6"))
			if not kule:
				g.silme("oyma", _kay(hat, 0.25 * sg, Y3), INCE, sg, 0.5, false, Color("f1e8d6"))
		# balkon döşemesi: alti altin, üstü mermer
		var k: Array = hat.duplicate()
		if not kule:
			k.append_array([Vector3(sx * 15.95, 0, zw), Vector3(sx * 15.95, 0, sz * 11.3)])
		else:
			k.append(Vector3(-7.0, 0, zw))
		var pg := PackedVector2Array(k.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)))
		var uc := Geometry2D.triangulate_polygon(pg)
		for t in range(0, uc.size(), 3):
			for yy: Array in [["altin", 6.98, -1.0], ["beyaz", Y2, 1.0]]:
				var pp: Array = []
				for e in 3:
					pp.append(Vector3(pg[uc[t + e]].x, yy[1], pg[uc[t + e]].y))
				pp.append(pp[2])
				g.dort4(yy[0], pp, pp.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z) * 0.8), Vector3(0, yy[2], 0), Color(1, 1, 1, 0.14))
		if not kule:
			kaplama(g, Vector3(sx * 5.95, Y2, zw) if dx.x * sx > 0.0 else Vector3(sx * 15.95, Y2, zw), dx * 10.0, 4.6)
			pencere(g, Vector3(sx * 10.0, 8.9, zw - sz * 0.02), dx, 1.15, 2.4, 0.12)
			# zemin katında köşenin uç duvarı
			kaplama(g, Vector3(sx * 5.95, 0, zw) if dx.x * sx > 0.0 else Vector3(sx * 15.95, 0, zw), dx * 10.0, Y1)
			pencere(g, Vector3(sx * 10.6, 2.75, zw - sz * 0.02), dx, 1.15, 3.1, 0.12)
			g.dort("altin", Vector3(minf(sx * 5.0, sx * 15.95), 11.95, minf(sz * 10.4, zw)), Vector3(10.95, 0, 0), Vector3(0, 0, absf(zw - sz * 10.4)), Rect2(0, 0, 10.95, 5.6), Color(0.8, 0.8, 0.8, 0.10))
		# konkav altin örtü: silmeden yarım kubbenin dibine
		var A: Array
		if not kule:
			A = [Vector3(sx * 5.95, Y4 - 0.04, zw), Vector3(sx * 5.55, Y4 - 0.04, sz * 13.25), Vector3(sx * 7.7, Y4 - 0.04, sz * 12.65), Vector3(sx * 9.9, Y4 - 0.04, sz * 11.35), Vector3(sx * 8.69, Y4 - 0.04, zr)]
		else:
			A = [Vector3(-5.95, Y4 - 0.04, zw), Vector3(-6.98, Y4 - 0.04, zw - 0.5), Vector3(-6.98, Y4 - 0.04, zr)]
		var on: Array = []          # alın kemeri (uç duvardaki yarım elips) boyunca aşağı
		for i in 13:
			var o := PI / 2.0 * i / 12.0
			on.append(Vector3(sx * 5.95 * sin(o), Y4 + 4.35 * cos(o), zw))
		var arka: Array = []
		for i in 9:
			var xx := lerpf(8.69, 6.74, i / 8.0) if not kule else lerpf(6.98, 6.74, i / 8.0)
			arka.append(Vector3(sx * xx, _kemer_y(xx), zr))
		var AA: Array = on + ornekle(A, 26).slice(1) + arka.slice(1)
		var BB: Array = []
		var m := AA.size() - 1
		for i in AA.size():
			var pa: Vector3 = AA[i]
			var fi := deg_to_rad(82.4) * (i / float(m))
			var fa := atan2(absf(pa.x), maxf(absf(pa.z) - 9.4, 0.001))
			fi = lerpf(fi, clampf(fa, 0.0, deg_to_rad(82.4)), 0.75)
			BB.append(Vector3(sx * 6.8 * sin(fi), TEPE, sz * (9.4 + 6.8 * cos(fi))))
		gergi(g, AA, BB, Vector3(0, 11.0, sz * 9.0), 0.30, 7, 0.24, 0.62)
	# alın (uç duvarın yarım elipsi) ve alti
	if sz > 0.0:
		# duvara bakan gözden soldan sağa: +x → -x
		kaplama_kapili(g, Vector3(5.95, 0, zw), Vector3(-1, 0, 0), 12.93, Y1, [[0.25, 2.25, 4.5], [4.35, 7.55, 6.0], [9.65, 11.95, 4.5]])
		for q: Array in [[4.7, 2.0, 4.5], [0.0, 3.2, 6.0], [-4.85, 2.3, 4.5]]:
			_kapi(g, Vector3(q[0], 0, 0), q[1], q[2], 15.9, 17.05, float(q[2]) > 5.0)
		g.silme("oyma", [Vector3(5.64, Y1, zw), Vector3(-5.64, Y1, zw)], SILME, -1.0, 0.42, false, Color("f1e8d6"))
		kaplama(g, Vector3(5.95, Y2, zw), Vector3(-12.93, 0, 0), Y3 - Y2)
		g.silme("oyma", [Vector3(5.95, Y3, zw), Vector3(-6.98, Y3, zw)], INCE, -1.0, 0.5, false, Color("f1e8d6"))
		for i in 3:
			pencere(g, Vector3((i - 1) * 2.7, 8.2, zw - 0.02), dx, 1.5, 2.7, 0.14, 0.12)
	else:
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(-5.95 if sx < 0.0 else 5.02, 0, zw)
			kaplama(g, a, Vector3(0.93, 0, 0), Y1)
			kaplama(g, a + Vector3(0, Y2, 0), Vector3(0.93, 0, 0), Y3 - Y2)
	# alın: altin, ortasında üçlü pencere (narteks) ya da apsisin ağzı
	for i in 32:
		var x0 := -5.95 + i * 11.9 / 32.0
		var x1 := x0 + 11.9 / 32.0
		var ustu := func(x: float) -> float: return Y4 + 4.35 * sqrt(maxf(1.0 - x * x / 35.4, 0.0)) + 0.01
		var alti := func(x: float) -> float:
			if sz > 0.0 or absf(x) > 5.02:
				return Y3
			return maxf(11.0 + 4.44 * sqrt(maxf(1.0 - x * x / 25.6, 0.0)), 11.0)
		g.dort4("altin", [Vector3(x0, alti.call(x0), zw), Vector3(x1, alti.call(x1), zw), Vector3(x1, ustu.call(x1), zw), Vector3(x0, ustu.call(x0), zw)],
			[Vector2(x0, -float(alti.call(x0))), Vector2(x1, -float(alti.call(x1))), Vector2(x1, -float(ustu.call(x1))), Vector2(x0, -float(ustu.call(x0)))], Vector3(0, 0, -sz), Color(1, 1, 1, 0.38))
	if sz > 0.0:
		for i in 3:
			pencere(g, Vector3((i - 1) * 2.3, 11.95, zw - 0.02), dx, 1.7, [2.3, 3.1, 2.3][i], 0.16, 0.14)
	g.kur(root, "AyaUc%s" % ("A" if sz < 0.0 else "N"))


static func _kay(hat: Array, k: float, y: float) -> Array:
	var c: Array = []
	for i in hat.size():
		var a: Vector3 = hat[maxi(i - 1, 0)]
		var b: Vector3 = hat[mini(i + 1, hat.size() - 1)]
		var h: Vector3 = hat[i]
		var n0 := Vector3.UP.cross((h - a).normalized()) if i > 0 else Vector3.UP.cross((b - h).normalized())
		var n1 := Vector3.UP.cross((b - h).normalized()) if i < hat.size() - 1 else n0
		c.append(h + (n0 + n1) / maxf(1.0 + n0.dot(n1), 0.35) * k + Vector3(0, y, 0))
	return c


static func _halka(c: Vector3, r: float, a0: float, a1: float, n: int, sz := 1.0) -> Array:
	var l: Array = []
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		l.append(c + Vector3(sin(a) * r, 0, sz * cos(a) * r))
	return l


## Kapı: mermer söve ve lento (nef yüzü z0, narteks yüzü z1), açıklığın içi kaplı; imparator kapısı tunç çerçeveli
static func _kapi(g: Ag, c: Vector3, w: float, h: float, z0: float, z1: float, buyuk: bool) -> void:
	var r := w * 0.5
	for sx: float in [-1.0, 1.0]:
		var xj := c.x + sx * (r - 0.03)      # duvarın tuğla yüzünün önünde
		g.dort4("beyaz", [Vector3(xj, 0, z0), Vector3(xj, 0, z1), Vector3(xj, h, z1), Vector3(xj, h, z0)], [Vector2(0, 0), Vector2(0.6, 0), Vector2(0.6, -h * 0.5), Vector2(0, -h * 0.5)], Vector3(-sx, 0, 0), TAS)
	g.dort("beyaz", Vector3(c.x - r, h - 0.03, z0), Vector3(w, 0, 0), Vector3(0, 0, z1 - z0), Rect2(0, 0, w * 0.5, 0.6), TAS.darkened(0.2))
	for q: Array in [[z0, -1.0], [z1, 1.0]]:
		for e: Array in [[0.10, 0.24, 0.10], [0.27, 0.12, 0.15]]:      # iki kademeli söve
			var o: float = r + e[0]
			for sx: float in [-1.0, 1.0]:
				g.kutu("beyaz" if not buyuk or e[1] > 0.2 else "tunc", Transform3D(Basis.IDENTITY, Vector3(c.x + sx * o, h * 0.5, q[0] + q[1] * e[2] * 0.5)), Vector3(e[1], h, e[2]), 0.025, 0.5, TAS if not buyuk or e[1] > 0.2 else Color("7a5c30"))
			g.kutu("beyaz" if not buyuk or e[1] > 0.2 else "tunc", Transform3D(Basis.IDENTITY, Vector3(c.x, h + e[0], q[0] + q[1] * e[2] * 0.5)), Vector3(w + e[0] * 2.0 + e[1], e[1], e[2]), 0.025, 0.5, TAS if not buyuk or e[1] > 0.2 else Color("7a5c30"))
		var yol := [Vector3(c.x + r + 0.42, h + 0.34, q[0]), Vector3(c.x - r - 0.42, h + 0.34, q[0])]
		g.silme("oyma", yol, INCE, -1.0 if q[1] < 0.0 else 1.0, 0.5, false, Color("f1e8d6"))
		for sx: float in [-1.0, 1.0]:
			g.kutu("oyma", Transform3D(Basis.IDENTITY, Vector3(c.x + sx * (r + 0.42), h + 0.46, q[0] + q[1] * 0.08)), Vector3(0.05, 0.24, 0.16), 0.01, 0.5, Color("f1e8d6"))


## Rampa kulesinin nefe bakan iki yüzü (güneybatı köşesi)
static func _kule(root: Node3D) -> void:
	var g := Ag.new()
	var x := -6.96
	var z := 6.96
	for q: Array in [[0.0, Y1], [Y2, Y3 - Y2]]:
		kaplama(g, Vector3(x, q[0], z), Vector3(-8.99, 0, 0), q[1], 0.0, 0.0)
		kaplama(g, Vector3(x, q[0], 15.95), Vector3(0, 0, z - 15.95), q[1], 0.0, -(15.95 - z) / 4.0)
	g.silme("oyma", [Vector3(x, Y1, 15.95), Vector3(x, Y1, z), Vector3(-15.95, Y1, z)], SILME, -1.0, 0.42, false, Color("f1e8d6"))
	g.silme("oyma", [Vector3(x, Y3, 15.95), Vector3(x, Y3, z), Vector3(-15.95, Y3, z)], INCE, -1.0, 0.5, false, Color("f1e8d6"))
	altin(g, Vector3(x, Y4 - 0.1, z), Vector3(-8.99, 0, 0), Vector3(0, 4.8, 0), 0.34)
	altin(g, Vector3(x, Y4 - 0.1, 15.95), Vector3(0, 0, z - 15.95), Vector3(0, 4.8, 0), 0.34)
	g.torna("beyaz", Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), [Vector3(0.055, 0.42, 0), Vector3(0.055, Y1, 5)], 8, 0.3, TAS)
	pencere(g, Vector3(x + 0.02, 8.4, 11.4), Vector3.UP.cross(Vector3(1, 0, 0)), 0.9, 1.9)
	g.kur(root, "AyaKule")


## Ana kubbe, 40 pencere, 40 kaburga, Pantokrator, pandantifler ve serafimler
static func _kubbe(root: Node3D) -> void:
	var g := Ag.new()
	var c := Vector3(0, 16.2, 0)
	var R := 10.72
	var kk := 0.55
	g.yuz("altin", 64, 14, func(u: float, v: float) -> Vector3:
		var e := v * PI / 2.0
		return c + Vector3(sin(u * TAU) * cos(e) * R, sin(e) * R * kk, cos(u * TAU) * cos(e) * R), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * 60.0, -v * 13.0), c, false,
		func(_u: float, v: float, _p: Vector3) -> Color:
			var k := lerpf(1.0, 0.72, smoothstep(0.1, 0.7, v))
			return Color(k, k, k, lerpf(1.05, 0.42, smoothstep(0.05, 0.75, v))), true)
	for k in 40:
		var a := TAU * k / 40.0
		var o := Vector3(sin(a), 0, cos(a))
		pencere(g, c + o * (R - 0.10) + Vector3(0, 0.22, 0), Vector3.UP.cross(-o), 0.82, 1.62, 0.09, 0.12, (Vector3.UP - o * 0.16).normalized())
		# kaburga: pencerelerin arasından madalyona
		var b := a + TAU / 80.0
		var yan := Vector3(cos(b), 0, -sin(b))
		var ob := Vector3(sin(b), 0, cos(b))
		for i in 10:
			var q: Array = []
			for w: Vector2 in [Vector2(i, -1), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i + 1, -1)]:
				var e := lerpf(0.02, 1.24, w.x / 10.0)
				q.append(c + ob * cos(e) * (R - 0.10) + Vector3(0, sin(e) * (R - 0.10) * kk, 0) + yan * w.y * (0.05 + 0.20 * cos(e)))
			g.dort4("oyma", q, [Vector2(0.0 + i * 0.22, 0.51), Vector2(i * 0.22, 0.745), Vector2(i * 0.22 + 0.22, 0.745), Vector2(i * 0.22 + 0.22, 0.51)], (-ob * 0.6 - Vector3.UP * 0.8).normalized(), Color("e2b75a"))
	g.silme("oyma", _halka(Vector3(0, TEPE - 0.30, 0), 10.66, 0.0, 360.0, 72).slice(0, 72), SILME, 1.0, 0.42, true, Color("f1e8d6"))
	# Pantokrator: tepede madalyon
	var rp := 2.9
	g.yuz("pantokrator", 40, 5, func(u: float, v: float) -> Vector3:
		var r := rp * (1.0 - v) + 0.001
		return c + Vector3(-sin(u * TAU) * r, R * kk * sqrt(1.0 - r * r / (R * R)) - 0.10, cos(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(0.5 + sin(u * TAU) * 0.497 * (1.0 - v), 0.5 - cos(u * TAU) * 0.497 * (1.0 - v)), c, false, Callable(), true)
	# pandantifler
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var A: Array = []
			var B: Array = []
			var a0 := atan2(5.76, 8.9)
			var ak := atan2(9.99, 8.9)
			var a1 := atan2(10.3, 2.5)
			for i in 45:
				var t := i / 44.0
				var al: float
				if t < 0.5:
					al = lerpf(a0, ak, 1.0 - pow(1.0 - t * 2.0, 2.2))
				else:
					al = lerpf(ak, a1, pow(t * 2.0 - 1.0, 2.2))
				if al <= ak:
					var xx := 8.9 * tan(al)
					A.append(Vector3(sx * xx, _kemer_y(xx), sz * 8.9))
				else:
					var zz := minf(10.3 / tan(al), 8.95)
					A.append(Vector3(sx * 10.3, 7.0 + 9.2 * sqrt(maxf(1.0 - zz * zz / 81.0, 0.0)), sz * zz))
				B.append(Vector3(sx * sin(al) * 10.6, TEPE, sz * cos(al) * 10.6))
			gergi(g, A, B, Vector3(0, 9.0, 0), 0.55, 9, 0.30, 0.70)
			var yn := Vector3(sx * 0.74, 0, sz * 0.67)
			var og := func(u: float, v: float) -> Vector3:      # serafim: örtünün üstünde, ondan 5 cm içeride
				var al := lerpf(ak - 0.27, ak + 0.27, u)
				var pb := Vector3(sx * sin(al) * 10.6, TEPE, sz * cos(al) * 10.6)
				var pa := Vector3(sx * 8.9 * tan(al), _kemer_y(8.9 * tan(al)), sz * 8.9) if al <= ak else Vector3(sx * 10.3, 7.0 + 9.2 * sqrt(maxf(1.0 - pow(10.3 / tan(al), 2.0) / 81.0, 0.0)), sz * 10.3 / tan(al))
				var y := lerpf(11.6, 15.7, v)
				var w := clampf((y - pa.y) / (pb.y - pa.y), 0.0, 1.0)
				var p := pa.lerp(pb, w)
				p += (p - Vector3(0, 9.0, 0)).normalized() * sin(PI * w) * 0.55
				return p - yn * 0.10
			var ters := sx * sz > 0.0
			g.yuz("serafim", 10, 10, og, func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(1.0 - u if ters else u, 1.0 - v), Vector3(0, 9, 0))
	# kemer tepelerinin üstü (kubbe halkası kemerin arkasında kalır)
	for sg: float in [-1.0, 1.0]:
		for i in 16:
			var x0 := -5.8 + i * 11.6 / 16.0
			var x1 := x0 + 11.6 / 16.0
			g.dort4("altin", [Vector3(x0, _kemer_y(x0), sg * 8.9), Vector3(x1, _kemer_y(x1), sg * 8.9), Vector3(x1, TEPE, sg * 8.9), Vector3(x0, TEPE, sg * 8.9)], [Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, -1), Vector2(x0, -1)], Vector3(0, 0, -sg), PARLAK)
			var z0 := -2.6 + i * 5.2 / 16.0
			var z1 := z0 + 5.2 / 16.0
			var ky := func(z: float) -> float: return 7.0 + 9.2 * sqrt(1.0 - z * z / 81.0)
			g.dort4("altin", [Vector3(sg * 10.3, ky.call(z0), z0), Vector3(sg * 10.3, ky.call(z1), z1), Vector3(sg * 10.3, TEPE, z1), Vector3(sg * 10.3, TEPE, z0)], [Vector2(z0, 0), Vector2(z1, 0), Vector2(z1, -1), Vector2(z0, -1)], Vector3(-sg, 0, 0), PARLAK)
	g.kur(root, "AyaKubbe", 90.0)


## Apsis: aynalı kaplama, üç pencere, Meryem ve Çocuk, sentronon, altar ve kiborion
static func _apsis(root: Node3D, cami: bool) -> void:
	var g := Ag.new()
	var c := Vector3(0, 0, -17.0)
	var r := 4.95
	var duv := func(y0: float, y1: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var a := lerpf(PI / 2.0, PI * 1.5, u)
			return c + Vector3(sin(a) * r, lerpf(y0, y1, v), cos(a) * r)
	var L := PI * r / 4.0
	g.yuz("kaplama", 28, 1, duv.call(0.0, 5.95), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * roundf(L), _kp(v * 5.95)), c + Vector3(0, 3, 0))
	g.yuz("altin", 28, 4, duv.call(6.1, 11.02), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * L * 4.0, -v * 5.0), c + Vector3(0, 8, 0), false, func(_u: float, _v: float, _p: Vector3) -> Color: return Color(1, 1, 1, 0.42))
	g.silme("oyma", _halka(c + Vector3(0, 5.95, 0), r, 90.0, 270.0, 28), SILME, -1.0, 0.42, false, Color("f1e8d6"))
	g.silme("oyma", _halka(c + Vector3(0, 10.85, 0), r, 90.0, 270.0, 28), INCE, -1.0, 0.5, false, Color("f1e8d6"))
	for sx: float in [-1.0, 1.0]:      # ağız yanları
		g.dort4("beyaz", [Vector3(sx * 4.97, 0, -15.95), Vector3(sx * 4.97, 0, -17.05), Vector3(sx * 4.97, 11.05, -17.05), Vector3(sx * 4.97, 11.05, -15.95)], [Vector2(0, 0), Vector2(0.6, 0), Vector2(0.6, -6), Vector2(0, -6)], Vector3(-sx, 0, 0), TAS)
	# yarım kubbe ve ağız kemeri
	var ck := c + Vector3(0, 11.0, 0)
	g.yuz("altin", 30, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(PI / 2.0, PI * 1.5, u)
		var e := v * PI / 2.0
		return ck + Vector3(sin(a) * cos(e) * 5.06, sin(e) * 4.44, cos(a) * cos(e) * 5.06), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u * 14.0, -v * 7.0), ck, false,
		func(_u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, lerpf(0.55, 0.36, v)))
	kemer(g, "altin", Vector3(0, 11.0, -16.45), Vector3(1, 0, 0), 5.04, 4.44, 1.1, 0.0, 30)
	for i in 36:
		var o0 := PI * i / 36.0
		var o1 := PI * (i + 1) / 36.0
		var f := func(o: float, k: float, z: float) -> Vector3: return Vector3(-cos(o) * (5.02 + k), 11.0 + sin(o) * (4.42 + k), -15.93 + z)
		g.dort4("oyma", [f.call(o0, 0.0, 0.05), f.call(o1, 0.0, 0.05), f.call(o1, 0.30, 0.09), f.call(o0, 0.30, 0.09)], [Vector2(i * 0.18, 0.745), Vector2(i * 0.18 + 0.18, 0.745), Vector2(i * 0.18 + 0.18, 0.505), Vector2(i * 0.18, 0.505)], Vector3(0, 0, 1), Color("f1e8d6"))
	for k in 3:
		var a := PI + (k - 1) * 0.55
		var o := Vector3(sin(a), 0, cos(a))
		pencere(g, c + o * (r - 0.02) + Vector3(0, 6.95, 0), Vector3.UP.cross(-o), 1.25, 3.1, 0.14, 0.12)
	# Meryem ve Çocuk (Theotokos, 867)
	g.yuz("meryem", 12, 18, func(u: float, v: float) -> Vector3:
		var e := lerpf(0.10, 1.10, v)
		var a := PI - (u - 0.5) * 3.35 / (5.0 * cos(e * 0.72))
		return ck + Vector3(sin(a) * cos(e) * 5.0, sin(e) * 4.38, cos(a) * cos(e) * 5.0), func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u, 1.0 - v), ck)
	# sentronon: duvar boyunca üç basamak, ortada patrik tahtı
	var body := StaticBody3D.new()
	root.add_child(body)
	for k in 3:
		var ri := r - 0.55 * (3 - k)
		var y1 := 0.42 * (k + 1)
		g.torna("beyaz", Transform3D(Basis.IDENTITY, c), [Vector3(ri + 0.55, y1, 0), Vector3(ri - 0.04, y1, 0.3), Vector3(ri - 0.06, y1 - 0.03, 0.32), Vector3(ri - 0.04, y1 - 0.07, 0.34), Vector3(ri, y1 - 0.08, 0.36), Vector3(ri, y1 - 0.42, 0.6)], 30, 5.0, TAS, deg_to_rad(96), deg_to_rad(264))
		for j in 12:
			var a := deg_to_rad(lerpf(103, 257, j / 11.0))
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3((ri + 0.3) * deg_to_rad(15.0), y1, 0.55)
			cs.shape = bs
			cs.transform = Transform3D(Basis(Vector3.UP, a), c + Vector3(sin(a) * (ri + 0.28), y1 * 0.5, cos(a) * (ri + 0.28)))
			body.add_child(cs)
	var tx := Transform3D(Basis.IDENTITY, c + Vector3(0, 0, -3.7))
	g.kutu("beyaz", tx.translated(Vector3(0, 1.0, 0.0)), Vector3(1.1, 1.0, 0.9), 0.04, 0.5, TAS)
	g.kutu("beyaz", tx.translated(Vector3(0, 1.95, -0.42)), Vector3(1.1, 1.5, 0.16), 0.05, 0.5, TAS)
	g.torna("beyaz", tx.translated(Vector3(0, 2.68, -0.50)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), [Vector3(0.55, 0.0, 0), Vector3(0.55, 0.14, 0.1), Vector3(0.52, 0.16, 0.12), Vector3(0, 0.16, 0.4)], 20, 1.0, TAS)
	if not cami:      # tahtın arkalığındaki haç camide kalmaz
		g.kutu("pirinc", tx.translated(Vector3(0, 2.62, -0.33)), Vector3(0.07, 0.62, 0.03), 0.01, 0.5, Color("c9982f"))
		g.kutu("pirinc", tx.translated(Vector3(0, 2.74, -0.33)), Vector3(0.40, 0.07, 0.03), 0.01, 0.5, Color("c9982f"))
	g.kutu("mat", tx.translated(Vector3(0, 1.55, 0.02)), Vector3(0.92, 0.12, 0.74), 0.05, 0.5, Color("7a1f26"))
	for sx: float in [-1.0, 1.0]:
		g.kutu("beyaz", tx.translated(Vector3(sx * 0.52, 1.75, 0.0)), Vector3(0.14, 0.5, 0.86), 0.05, 0.5, TAS)
	for q: Array in [[Vector3(1.18, 1.62, 0.9), Vector3(0, 0.81, 0)], [Vector3(1.1, 1.3, 0.2), Vector3(0, 2.25, -0.44)]]:      # taht katı
		var ts := CollisionShape3D.new()
		var tb := BoxShape3D.new()
		tb.size = q[0]
		ts.shape = tb
		ts.position = tx * (q[1] as Vector3)
		body.add_child(ts)
	var al := Vector3(0, 0, -13.2)
	if not cami:
		_altar(g, al)
	g.kur(root, "AyaApsis")


static func _altar(g: Ag, al: Vector3) -> void:
	# altar örtüsü: vişne kadife, altin sırma kenar ve haç
	var xf := Transform3D(Basis.IDENTITY, al)
	g.kutu("mat", xf.translated(Vector3(0, 0.52, 0)), Vector3(1.8, 1.0, 1.1), 0.05, 0.5, Color("7d1c28"))
	g.kutu("mat", xf.translated(Vector3(0, 1.035, 0)), Vector3(1.86, 0.05, 1.16), 0.022, 0.5, Color("8f2430"))
	for q: Array in [[0.10, 0.05], [0.90, 0.035]]:
		g.kutu("pirinc", xf.translated(Vector3(0, q[0], 0)), Vector3(1.815, q[1], 1.115), 0.006, 0.5, Color("c9982f"))
	for e: Array in [[0.0, 0.56], [PI, 0.56]]:
		var q := xf * Transform3D(Basis(Vector3.UP, e[0]), Vector3.ZERO)
		g.kutu("pirinc", q.translated_local(Vector3(0, 0.52, e[1])), Vector3(0.07, 0.52, 0.02), 0.006, 0.5, Color("c9982f"))
		g.kutu("pirinc", q.translated_local(Vector3(0, 0.62, e[1])), Vector3(0.36, 0.07, 0.02), 0.006, 0.5, Color("c9982f"))
	# İncil, haç, iki şamdan
	g.kutu("pirinc", Transform3D(Basis(Vector3.RIGHT, -0.35), al + Vector3(0, 1.17, 0.12)), Vector3(0.34, 0.07, 0.44), 0.012, 0.5, Color("c9982f"))
	g.kutu("mat", Transform3D(Basis(Vector3.RIGHT, -0.35), al + Vector3(0, 1.17, 0.12)), Vector3(0.30, 0.05, 0.455), 0.004, 0.5, Color("efe4c8"))
	g.torna("pirinc", xf.translated(Vector3(0, 1.06, -0.25)), [Vector3(0.13, 0, 0), Vector3(0.12, 0.03, 0), Vector3(0.04, 0.07, 0), Vector3(0.03, 0.30, 0), Vector3(0.0, 0.31, 0)], 12, 1.0, Color("c9982f"))
	g.kutu("pirinc", xf.translated(Vector3(0, 1.62, -0.25)), Vector3(0.045, 0.60, 0.03), 0.012, 0.5, Color("d2a43a"))
	g.kutu("pirinc", xf.translated(Vector3(0, 1.72, -0.25)), Vector3(0.36, 0.045, 0.03), 0.012, 0.5, Color("d2a43a"))
	for sx: float in [-1.0, 1.0]:
		var p := al + Vector3(sx * 0.66, 1.06, -0.1)
		g.torna("pirinc", Transform3D(Basis.IDENTITY, p), [Vector3(0.10, 0, 0), Vector3(0.09, 0.025, 0), Vector3(0.025, 0.06, 0), Vector3(0.035, 0.14, 0), Vector3(0.018, 0.18, 0), Vector3(0.02, 0.30, 0), Vector3(0.06, 0.33, 0), Vector3(0.06, 0.345, 0), Vector3(0, 0.345, 0)], 12, 1.0, Color("c9982f"))
		mum(g, p + Vector3(0, 0.34, 0), 0.022, 0.26)
	# kiborion: dört gümüş sütun, kemerler, sekizgen külah, küre ve haç
	var G := Color("dfe2e6")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Transform3D(Basis.IDENTITY, al + Vector3(sx * 1.4, 0, sz * 1.2))
			g.torna("gumus", p, [Vector3(0.20, 0, 0.51), Vector3(0.20, 0.10, 0.52), Vector3(0.16, 0.16, 0.51), Vector3(0.125, 0.20, 0.51), Vector3(0.115, 1.5, 0.515), Vector3(0.14, 1.52, 0.51), Vector3(0.14, 1.60, 0.52), Vector3(0.115, 1.62, 0.51), Vector3(0.108, 2.95, 0.515)], 14, 1.0, G)
			g.torna("gumus", p, [Vector3(0.11, 2.95, 0.49), Vector3(0.14, 3.10, 0.30), Vector3(0.22, 3.30, 0.02), Vector3(0.23, 3.38, 0.51)], 14, 1.0, G)
	for e: Array in [[Vector3(1, 0, 0), 1.2, 1.18, 2.8], [Vector3(0, 0, 1), 1.4, 0.98, 2.4]]:
		for sg: float in [-1.0, 1.0]:
			var o: Vector3 = (e[0] as Vector3).cross(Vector3.UP) * sg * float(e[1])
			kemer(g, "gumus", al + o + Vector3(0, 3.38, 0), e[0], e[2], 0.72, 0.20, 0.09, 14, 0.02, "gumus")
			alinlik(g, "gumus", al + o - (e[0] as Vector3) * (float(e[2]) + 0.22), e[0], float(e[2]) * 2.0 + 0.44, [[float(e[2]) + 0.22, e[2], 0.72]], 3.38, 4.20, 0.20, G)
	var kn := [al + Vector3(1.52, 4.18, 1.32), al + Vector3(1.52, 4.18, -1.32), al + Vector3(-1.52, 4.18, -1.32), al + Vector3(-1.52, 4.18, 1.32)]
	g.silme("gumus", kn, [Vector3(0, 0, 0.51), Vector3(0.03, 0.02, 0.99), Vector3(0.12, 0.13, 0.77), Vector3(0.13, 0.17, 0.51), Vector3(0.0, 0.18, 0.51)], -1.0, 0.8, true, G)
	g.torna("gumus", Transform3D(Basis(Vector3.UP, PI / 8.0), al), [Vector3(1.66, 4.33, 0.51), Vector3(1.62, 4.40, 0.52), Vector3(1.05, 5.05, 0.745), Vector3(0.45, 5.72, 0.62), Vector3(0.10, 6.05, 0.51)], 8, 2.0, G)
	g.torna("pirinc", Transform3D(Basis.IDENTITY, al), [Vector3(0.05, 6.0, 0), Vector3(0.16, 6.08, 0), Vector3(0.19, 6.20, 0), Vector3(0.16, 6.32, 0), Vector3(0.04, 6.38, 0), Vector3(0, 6.39, 0)], 14, 1.0, Color("d2a43a"))
	g.kutu("pirinc", Transform3D(Basis.IDENTITY, al + Vector3(0, 6.72, 0)), Vector3(0.07, 0.72, 0.05), 0.015, 0.5, Color("d2a43a"))
	g.kutu("pirinc", Transform3D(Basis.IDENTITY, al + Vector3(0, 6.84, 0)), Vector3(0.44, 0.07, 0.05), 0.015, 0.5, Color("d2a43a"))


static func mum(g: Ag, p: Vector3, r: float, h: float, yanik := true) -> void:
	var xf := Transform3D(Basis.IDENTITY, p)
	g.torna("mum", xf, [Vector3(r * 1.12, 0, 0), Vector3(r, h * 0.2, 0), Vector3(r * 0.95, h - r * 0.4, 0), Vector3(r * 0.7, h, 0), Vector3(0, h - r * 0.3, 0)], 8, 1.0, Color("f1e4c0"))
	g.torna("mat", xf, [Vector3(r * 0.13, h - r * 0.3, 0), Vector3(r * 0.10, h + maxf(r * 0.6, 0.010), 0), Vector3(0, h + maxf(r * 0.6, 0.010), 0)], 4, 1.0, Color("241a12"))
	if yanik:
		var a := maxf(r * 0.62, 0.010)
		var y := h + maxf(r * 0.35, 0.006)
		g.torna("alev", xf, [Vector3(0, y, 0), Vector3(a * 0.8, y + a * 0.8, 0), Vector3(a, y + a * 1.6, 0), Vector3(a * 0.6, y + a * 3.2, 0), Vector3(0, y + a * 5.4, 0)], 7, 1.0)


## Gümüş kaplı templon: oymalı levhalar, alti sütun, kemerli arşitrav, beş ikona, orta kapı
static func _templon(root: Node3D) -> void:
	var g := Ag.new()
	var z := -10.6
	var G := Color("dfe2e6")
	for sx: float in [-1.0, 1.0]:
		levha(g, Vector3(sx * 1.5, 0, z), Vector3(sx * 6.3, 0, z), 1.08, 0.18)
	for i in 7:
		var x := -6.3 + i * 2.1
		if absf(x) < 0.5:
			continue
		var p := Transform3D(Basis.IDENTITY, Vector3(x, 0, z))
		g.kutu("beyaz", p.translated(Vector3(0, 0.62, 0)), Vector3(0.30, 1.24, 0.30), 0.03, 0.6, TAS)
		g.torna("gumus", p, [Vector3(0.15, 1.24, 0.51), Vector3(0.15, 1.30, 0.52), Vector3(0.105, 1.36, 0.51), Vector3(0.10, 2.10, 0.515), Vector3(0.125, 2.12, 0.51), Vector3(0.125, 2.18, 0.52), Vector3(0.10, 2.20, 0.51), Vector3(0.095, 2.74, 0.515)], 14, 1.0, G)
		g.torna("gumus", p, [Vector3(0.10, 2.74, 0.49), Vector3(0.12, 2.84, 0.28), Vector3(0.19, 2.98, 0.02), Vector3(0.20, 3.02, 0.51)], 14, 1.0, G)
	var hat := [Vector3(6.5, 3.0, z + 0.14), Vector3(-6.5, 3.0, z + 0.14), Vector3(-6.5, 3.0, z - 0.14), Vector3(6.5, 3.0, z - 0.14)]
	g.silme("gumus", hat, [Vector3(0, 0, 0.51), Vector3(0.02, 0.0, 0.745), Vector3(0.02, 0.26, 0.515), Vector3(0.05, 0.28, 0.99), Vector3(0.12, 0.36, 0.77), Vector3(0.13, 0.42, 0.51), Vector3(0.0, 0.43, 0.51)], 1.0, 0.9, true, G)
	g.dort("gumus", Vector3(-6.5, 3.0, z - 0.14), Vector3(13, 0, 0), Vector3(0, 0, 0.28), Rect2(0, 0.51, 6, 0.01), G)
	g.dort("gumus", Vector3(-6.5, 3.43, z + 0.14), Vector3(13, 0, 0), Vector3(0, 0, -0.28), Rect2(0, 0.51, 6, 0.01), G)
	for i in 5:
		var x := -4.8 + i * 2.4
		var h := 1.32 if i == 2 else 1.16
		var w := h * 0.75
		var y := 3.44
		for sg: float in [1.0, -1.0]:
			var r := Vector3(sg, 0, 0)
			g.dort("ikona", Vector3(x, y + 0.08, z + sg * 0.045) - r * w * 0.5, r * w, Vector3(0, h, 0), Rect2(i / 5.0 + 0.002, 0.995, 0.196, -0.99))
		var xf := Transform3D(Basis.IDENTITY, Vector3(x, y + 0.08 + h * 0.5, z))
		for q: Array in [[Vector3(0, h * 0.5 + 0.035, 0), Vector3(w + 0.16, 0.09, 0.13)], [Vector3(0, -h * 0.5 - 0.035, 0), Vector3(w + 0.16, 0.09, 0.13)], [Vector3(w * 0.5 + 0.035, 0, 0), Vector3(0.09, h + 0.10, 0.13)], [Vector3(-w * 0.5 - 0.035, 0, 0), Vector3(0.09, h + 0.10, 0.13)]]:
			g.kutu("pirinc", xf.translated(q[0]), q[1], 0.02, 0.5, Color("c39431"))
		g.kutu("mat", xf, Vector3(w, h, 0.07), 0.005, 0.5, Color("5a3a20"))
		# önünde sarkan kandil
		_kandil(g, Vector3(x, 2.35, z + 0.42), Vector3(x, 3.40, z + 0.20))
	g.kutu("pirinc", Transform3D(Basis.IDENTITY, Vector3(0, 5.32, z)), Vector3(0.08, 0.86, 0.06), 0.015, 0.5, Color("d2a43a"))
	g.kutu("pirinc", Transform3D(Basis.IDENTITY, Vector3(0, 5.45, z)), Vector3(0.52, 0.08, 0.06), 0.015, 0.5, Color("d2a43a"))
	# orta kapının vişne perdeleri (iki yana toplanmış)
	for sx: float in [-1.0, 1.0]:
		var f := func(u: float, v: float) -> Vector3:
			var topla := lerpf(0.42, 0.16, smoothstep(1.0, 0.42, v) if v > 0.42 else smoothstep(0.0, 0.42, v) * 0.75 + 0.25)
			return Vector3(sx * (1.95 - u * topla * 2.0), 1.26 + v * 1.68, z + sin(u * TAU * 4.0) * 0.045 + 0.02)
		for dis: bool in [false, true]:
			g.yuz("mat", 36, 12, f, func(u: float, v: float, _p: Vector3) -> Vector2: return Vector2(u, v), Vector3(sx * 1.5, 1.5, z + 3.0), dis,
				func(u: float, v: float, _p: Vector3) -> Color: return (Color("c9982f") if v < 0.045 or (v > 0.40 and v < 0.445) else Color("7d1c28")).darkened(0.30 * (0.5 - 0.5 * sin(u * TAU * 4.0))))
	g.kur(root, "AyaTemplon")


## Yağ kandili: üç zincirle asılı cam kâse
static func _kandil(g: Ag, p: Vector3, asma: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, p)
	g.torna("pirinc", xf, [Vector3(0.0, -0.09, 0), Vector3(0.02, -0.08, 0), Vector3(0.03, -0.04, 0), Vector3(0.075, 0.0, 0), Vector3(0.095, 0.05, 0), Vector3(0.10, 0.06, 0), Vector3(0.09, 0.062, 0)], 12, 1.0, Color("c39431"))
	g.torna("cam", xf, [Vector3(0.06, 0.03, 0), Vector3(0.075, 0.13, 0), Vector3(0.085, 0.16, 0)], 10, 1.0, Color(0.95, 0.85, 0.6, 0.35))
	g.torna("alev", xf, [Vector3(0, 0.10, 0), Vector3(0.012, 0.115, 0), Vector3(0.014, 0.13, 0), Vector3(0.008, 0.155, 0), Vector3(0, 0.185, 0)], 7, 1.0)
	for k in 3:
		var a := TAU * k / 3.0
		zincir(g, p + Vector3(sin(a) * 0.095, 0.06, cos(a) * 0.095), p.lerp(asma, 0.45) + Vector3(0, 0.05, 0))
	zincir(g, p.lerp(asma, 0.45) + Vector3(0, 0.05, 0), asma)


static func zincir(g: Ag, a: Vector3, b: Vector3, r := 0.006) -> void:
	var d := b - a
	var e := d.cross(Vector3.RIGHT if absf(d.normalized().x) < 0.8 else Vector3.UP).normalized()
	var xf := Transform3D(Basis(e, d.normalized(), e.cross(d.normalized())), a)
	g.torna("tunc", xf, [Vector3(r, 0, 0), Vector3(r, d.length(), 0)], 4, 1.0, Color("6a5230"))


## Ambon: iki yandan merdivenli, sütunlar üstünde oval kürsü; templona uzanan solea
static func _ambon(root: Node3D) -> void:
	var g := Ag.new()
	var am := Vector3(0, 0, -1.0)
	var xf := Transform3D(Basis.IDENTITY, am)
	g.kutu("kaplama", xf.translated(Vector3(0, 0.84, 0)), Vector3(1.9, 1.66, 1.5), 0.05, 0.25, Color("f3ecdf"))
	g.torna("oyma", xf, [Vector3(0.95, 1.52, 0.51), Vector3(1.10, 1.60, 0.99), Vector3(1.22, 1.70, 0.77), Vector3(1.26, 1.70, 0.51), Vector3(1.26, 1.78, 0.515), Vector3(0, 1.78, 0.515)], 32, 3.0, Color("f1e8d6"), 0.0, TAU, 1.12)
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			sutun(g, "verde", am + Vector3(sx * 1.22, 0, -0.75 + k * 0.5), 0.10, 1.56, 12)
		# kürsünün kavisli korkuluğu (merdiven ağızları açık)
		var a0 := deg_to_rad(38.0 if sx > 0.0 else 218.0)
		var a1 := deg_to_rad(142.0 if sx > 0.0 else 322.0)
		for q: Array in [[1.20, 1.0], [1.08, -1.0]]:
			var pr := [Vector3(q[0], 1.76, 0.745), Vector3(q[0], 2.56, 0.51)]
			if q[1] < 0.0:
				pr.reverse()
			g.torna("oyma", xf, pr, 20, 1.6, Color("f1e8d6"), a0, a1, 1.12)
		g.torna("beyaz", xf, [Vector3(1.05, 2.55, 0), Vector3(1.04, 2.60, 0.02), Vector3(1.08, 2.65, 0.05), Vector3(1.20, 2.65, 0.1), Vector3(1.25, 2.60, 0.12), Vector3(1.23, 2.55, 0.14)].map(func(p: Vector3) -> Vector3: return p) , 20, 1.5, TAS, a0, a1, 1.12)
		for a: float in [a0, a1]:
			var p := am + Vector3(sin(a) * 1.14 * 1.12, 1.76, cos(a) * 1.14)
			g.torna("beyaz", Transform3D(Basis.IDENTITY, p), [Vector3(0.10, 0, 0), Vector3(0.09, 0.06, 0.1), Vector3(0.075, 0.08, 0.1), Vector3(0.07, 0.85, 0.6), Vector3(0.10, 0.90, 0.7), Vector3(0.10, 0.94, 0.7), Vector3(0.05, 0.98, 0.7), Vector3(0.085, 1.05, 0.8), Vector3(0.06, 1.13, 0.8), Vector3(0, 1.15, 0.8)], 12, 1.0, TAS)
	for sz: float in [-1.0, 1.0]:
		for k in 5:
			var h := 0.34 * (k + 1)
			g.kutu("beyaz", xf.translated(Vector3(0, h * 0.5, sz * (2.4 - k * 0.3))), Vector3(1.0, h, 0.33), 0.02, 0.6, TAS)
			g.kutu("beyaz", xf.translated(Vector3(0, h - 0.03, sz * (2.42 - k * 0.3))), Vector3(1.06, 0.06, 0.36), 0.02, 0.6, Color("fff8ea"))
		for sx: float in [-1.0, 1.0]:      # merdiven yan levhası: eğik korkuluk
			var p := func(z: float, y: float, x: float) -> Vector3: return am + Vector3(sx * (0.53 + x), y, sz * z)
			for q: Array in [[0.0, -1.0], [0.12, 1.0]]:
				g.dort4("beyaz", [p.call(2.62, 0.0, q[0]), p.call(1.0, 0.0, q[0]), p.call(1.0, 2.50, q[0]), p.call(2.62, 0.92, q[0])], [Vector2(0, 0), Vector2(0.9, 0), Vector2(0.9, -1.4), Vector2(0, -0.5)], Vector3(sx * q[1], 0, 0), TAS)
			g.dort4("beyaz", [p.call(2.66, 0.94, -0.03), p.call(2.66, 0.94, 0.15), p.call(1.0, 2.55, 0.15), p.call(1.0, 2.55, -0.03)], [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 1.2), Vector2(0, 1.2)], Vector3(0, 0.72, sz * 0.7).normalized(), Color("fff8ea"))
			g.dort4("beyaz", [p.call(2.62, 0.0, 0.0), p.call(2.62, 0.0, 0.12), p.call(2.62, 0.92, 0.12), p.call(2.62, 0.92, 0.0)], [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.5), Vector2(0, 0.5)], Vector3(0, 0, sz), TAS)
	# solea
	for sx: float in [-1.0, 1.0]:
		var zo := (-10.6 + am.z - 2.6) / 2.0 - 0.2
		levha(g, Vector3(sx * 0.9, 0, zo - 3.0), Vector3(sx * 0.9, 0, zo + 3.0), 0.86, 0.16)
	g.kur(root, "AyaAmbon")
	# Kürsünün korkuluğu ve merdivenin yan levhaları katı (gövde ve basamaklar ayasofya.gd _templon_ambo'da)
	var kb := StaticBody3D.new()
	kb.name = "AmbonKorkuluk"
	root.add_child(kb)
	var kati := func(b: Vector3, t: Transform3D) -> void:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b
		cs.shape = bs
		cs.transform = xf * t
		kb.add_child(cs)
	for sx: float in [-1.0, 1.0]:
		for j in 5:
			var a := deg_to_rad(48.0 + j * 21.0)
			kati.call(Vector3(0.46, 0.92, 0.16), Transform3D(Basis(Vector3.UP, a * sx), Vector3(sx * sin(a) * 1.14 * 1.12, 2.2, cos(a) * 1.14)))
		for sz: float in [-1.0, 1.0]:
			for j in 4:
				var z := 1.2 + j * 0.405
				var bh := lerpf(2.5, 0.92, (z - 1.0) / 1.62)
				kati.call(Vector3(0.12, bh, 0.41), Transform3D(Basis.IDENTITY, Vector3(sx * 0.59, bh * 0.5, sz * z)))


## İkonluk (proskynetarion): oymalı ahşap ayak, eğik tabla, örtü ve ikona
static func ikonluk(root: Node3D, p: Vector3, yaw: float) -> void:
	var g := Ag.new()
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, p)
	var W := Color("4a2c18")
	g.kutu("mat", xf.translated_local(Vector3(0, 0.05, 0)), Vector3(0.66, 0.10, 0.52), 0.02, 0.5, W)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			g.torna("mat", xf.translated_local(Vector3(sx * 0.25, 0.10, sz * 0.18)), [Vector3(0.04, 0, 0), Vector3(0.045, 0.04, 0), Vector3(0.025, 0.08, 0), Vector3(0.035, 0.30, 0), Vector3(0.022, 0.44, 0), Vector3(0.035, 0.58, 0), Vector3(0.024, 0.80, 0), Vector3(0.04, 0.88, 0), Vector3(0.04, 0.95, 0)], 10, 1.0, W)
	var eg := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), Vector3(0, 1.12, 0.0))
	g.kutu("mat", xf.translated_local(Vector3(0, 0.92, 0)), Vector3(0.62, 0.10, 0.46), 0.02, 0.5, W)
	g.kutu("mat", eg, Vector3(0.70, 0.045, 0.60), 0.015, 0.5, W)
	g.kutu("mat", eg.translated_local(Vector3(0, 0.026, 0.02)), Vector3(0.50, 0.012, 0.66), 0.004, 0.5, Color("7d1c28"))
	g.kutu("mat", xf.translated_local(Vector3(0, 0.80, 0.305)), Vector3(0.50, 0.34, 0.012), 0.004, 0.5, Color("7d1c28"))
	g.kutu("pirinc", xf.translated_local(Vector3(0, 0.655, 0.306)), Vector3(0.502, 0.045, 0.014), 0.004, 0.5, Color("c9982f"))
	var ik := eg.translated_local(Vector3(0, 0.055, -0.01))
	g.kutu("pirinc", ik, Vector3(0.40, 0.035, 0.52), 0.01, 0.5, Color("c39431"))
	g.dort("ikona", ik * Vector3(-0.165, 0.0185, 0.22), ik.basis * Vector3(0.33, 0, 0), ik.basis * Vector3(0, 0, -0.44), Rect2(0.202, 0.99, 0.196, -0.98))
	g.kur(root, "AyaIkonluk", 40.0)


## Mumluk: tunç ayak, kum dolu tepsi, ince mumlar. n: mum sayısı; dönen: tepsinin üst yüksekliği
static func mumluk(root: Node3D, p: Vector3, n := 9, tohum := 1, yanik := true, bitik := false) -> void:
	var g := Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 7919
	var xf := Transform3D(Basis.IDENTITY, p)
	g.torna("tunc", xf, [Vector3(0.27, 0, 0), Vector3(0.27, 0.03, 0), Vector3(0.20, 0.07, 0), Vector3(0.07, 0.13, 0), Vector3(0.045, 0.20, 0), Vector3(0.075, 0.27, 0), Vector3(0.045, 0.34, 0), Vector3(0.035, 0.58, 0), Vector3(0.065, 0.66, 0),
		Vector3(0.035, 0.74, 0), Vector3(0.06, 0.86, 0), Vector3(0.20, 0.95, 0), Vector3(0.46, 0.99, 0), Vector3(0.50, 1.03, 0), Vector3(0.515, 1.085, 0), Vector3(0.495, 1.085, 0), Vector3(0.48, 1.045, 0)], 24, 1.0, Color("9a7638"))
	g.torna("mat", xf, [Vector3(0.485, 1.05, 0), Vector3(0.30, 1.062, 0), Vector3(0, 1.066, 0)], 20, 1.0, Color("b59d72"))
	for k in n:
		var a := TAU * (k + rn.randf_range(-0.2, 0.2)) / n
		var r := 0.35 * (1.0 if k % 3 else 0.62)
		var h := rn.randf_range(0.14, 0.26) if not bitik else rn.randf_range(0.015, 0.045)
		mum(g, p + Vector3(sin(a) * r, 1.05, cos(a) * r), 0.012 if not bitik else 0.015, h, yanik and not bitik)
	g.kur(root, "AyaMumluk", 40.0)


## Kandil halkaları (polykandela): ajurlu pirinç çember, zincirler, cam kandiller, yumuşak parıltı
static func _kandiller(root: Node3D) -> void:
	var g := Ag.new()
	var spots := [Vector3(0, 4.8, 3.5), Vector3(-5.5, 4.8, -3.0), Vector3(5.5, 4.8, -3.0), Vector3(-5.5, 4.8, 6.0), Vector3(5.5, 4.8, 6.0),
		Vector3(-13.5, 3.8, -8.0), Vector3(13.5, 3.8, -8.0), Vector3(13.5, 3.8, 8.0), Vector3(-13.5, 3.8, 0.0), Vector3(13.5, 3.8, 0.0)]
	var isik: Array = []
	var P := Color("b98a34")
	for i in spots.size():
		var p: Vector3 = spots[i]
		var big := i < 5
		var rr := 1.55 if big else 0.72
		var xf := Transform3D(Basis.IDENTITY, p)
		var n := 16 if big else 8
		# çember: iki kenar teli ve aralarında ajur
		for q: float in ([1.0, 0.80] if big else [1.0]):
			var r := rr * q
			g.torna("pirinc", xf, [Vector3(r - 0.012, -0.02, 0), Vector3(r + 0.012, -0.02, 0), Vector3(r + 0.018, 0.02, 0), Vector3(r - 0.018, 0.02, 0), Vector3(r - 0.012, -0.02, 0)], 40 if big else 24, 1.0, P)
		if big:
			for k in n * 2:
				var a := TAU * k / (n * 2.0)
				var m := (rr * 0.9)
				g.kutu("pirinc", Transform3D(Basis(Vector3.UP, a + (0.6 if k % 2 else -0.6)), p + Vector3(sin(a) * m, 0, cos(a) * m)), Vector3(0.014, 0.014, rr * 0.25), 0.003, 0.5, P)
			g.torna("pirinc", xf.translated(Vector3(0, 1.55, 0)), [Vector3(0.0, -0.12, 0), Vector3(0.05, -0.08, 0), Vector3(0.11, 0.0, 0), Vector3(0.05, 0.08, 0), Vector3(0.0, 0.12, 0)], 12, 1.0, P)
		var tepe := p + Vector3(0, 1.6 if big else 1.1, 0)
		var ust := 15.75 if big and absf(p.x) < 1.0 else (0.0)
		if ust == 0.0:
			ust = 6.9 if not big else (16.2 + 5.6 * sqrt(maxf(1.0 - Vector2(p.x, p.z).length_squared() / 116.0, 0.0)) - 0.15)
		else:
			ust = 16.2 + 5.89 * sqrt(1.0 - 12.25 / 115.0) - 0.15
		for k in (4 if big else 3):
			var a := TAU * (k + 0.5) / (4.0 if big else 3.0)
			zincir(g, p + Vector3(sin(a) * rr, 0.02, cos(a) * rr), tepe, 0.007)
		zincir(g, tepe, Vector3(p.x, ust, p.z), 0.009)
		for k in n:
			var a := TAU * k / n
			var lp := p + Vector3(sin(a) * rr, 0.0, cos(a) * rr)
			var lx := Transform3D(Basis.IDENTITY, lp)
			g.torna("pirinc", lx, [Vector3(0.0, -0.10, 0), Vector3(0.012, -0.09, 0), Vector3(0.034, -0.02, 0), Vector3(0.045, 0.03, 0), Vector3(0.036, 0.03, 0)], 8, 1.0, P)
			g.torna("cam", lx, [Vector3(0.032, 0.02, 0), Vector3(0.046, 0.10, 0), Vector3(0.052, 0.12, 0)], 8, 1.0, Color(0.95, 0.88, 0.66, 0.35))
			g.torna("alev", lx, [Vector3(0, 0.07, 0), Vector3(0.012, 0.085, 0), Vector3(0.013, 0.10, 0), Vector3(0.007, 0.125, 0), Vector3(0, 0.15, 0)], 6, 1.0)
			isik.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.30), lp + Vector3(0, 0.10, 0)))
	g.kur(root, "AyaKandil", 60.0, false)
	parilti(root, isik)


static var _par: StandardMaterial3D

## Alevlerin çevresinde yumuşak hale (tek çizim)
static func parilti(root: Node3D, xf: Array, renk := Color(1.0, 0.72, 0.34, 0.42)) -> void:
	if _par == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = gr
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_par = StandardMaterial3D.new()
		_par.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_par.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_par.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_par.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_par.billboard_keep_scale = true
		_par.albedo_texture = gt
		_par.albedo_color = renk
		_par.disable_fog = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "AyaParilti"
	mi.multimesh = mm
	mi.material_override = _par
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	root.add_child(mi)


## Narteks: kaplama, haç tonozlar, kapı söveleri, tunç kanatlar, İmparator Kapısı alınlığında VI. Leon mozaiği
static func _narteks(root: Node3D) -> void:
	var g := Ag.new()
	var zi := 17.05
	var zd := 20.47
	var ks := 0.72
	kaplama_kapili(g, Vector3(-7.05, 0, zi), Vector3(1, 0, 0), 22.1, 5.75, [[1.05, 3.35, 4.5], [5.45, 8.65, 5.75], [10.75, 12.75, 4.5]], 0.0, ks)
	kaplama_kapili(g, Vector3(15.05, 0, zd), Vector3(-1, 0, 0), 22.1, 5.75, [[3.85, 6.25, 4.2], [8.85, 11.25, 4.2], [13.55, 16.55, 4.2], [18.85, 21.25, 4.2]], 0.0, ks)
	kaplama(g, Vector3(-7.05, 0, zd), Vector3(0, 0, zi - zd), 5.75, 0.0, 0.0, ks)
	kaplama(g, Vector3(15.05, 0, zi), Vector3(0, 0, zd - zi), 5.75, 0.0, 0.0, ks)
	for q: Array in [[[Vector3(-7.05, 5.75, zi), Vector3(-2.2, 5.75, zi)], -1.0], [[Vector3(2.2, 5.75, zi), Vector3(15.05, 5.75, zi)], -1.0], [[Vector3(-7.05, 5.75, zd), Vector3(15.05, 5.75, zd)], 1.0]]:
		g.silme("oyma", q[0], INCE, q[1], 0.5, false, Color("f1e8d6"))
	altin(g, Vector3(-7.05, 6.0, zi), Vector3(22.1, 0, 0), Vector3(0, 3.95, 0), 0.26)
	altin(g, Vector3(15.05, 6.0, zd), Vector3(-22.1, 0, 0), Vector3(0, 3.95, 0), 0.26)
	altin(g, Vector3(-7.05, 6.0, zd), Vector3(0, 0, zi - zd), Vector3(0, 3.95, 0), 0.26)
	altin(g, Vector3(15.05, 6.0, zi), Vector3(0, 0, zd - zi), Vector3(0, 3.95, 0), 0.26)
	for i in 5:
		var x0 := -7.05 + i * 4.42
		tonoz(g, x0, x0 + 4.42, zi, zd, 7.6, 2.2, 0.24)
		var p := Vector3(x0 + 2.21, 5.3, (zi + zd) * 0.5)
		_kandil(g, p, p + Vector3(0, 4.45, 0))
	# VI. Leon alınlığı
	var r := 2.05
	var o := Vector3(0, 6.42, zi + 0.03)
	var d := g.al("leon")
	var k: int = d.v.size()
	for i in 34:
		var a := PI * (i - 1) / 32.0
		var q := Vector2.ZERO if i == 0 else Vector2(-cos(a), sin(a))
		d.v.append(o + Vector3(q.x * r, q.y * r, 0))
		d.n.append(Vector3(0, 0, 1))
		d.u.append(Vector2(0.5 + q.x * 0.5, 0.995 - q.y * 0.99))
		d.c.append(Color.WHITE)
	for i in range(1, 33):
		for q: int in [k, k + i, k + i + 1]:
			d.i.append(q)
	for i in 24:
		var o0 := PI * i / 24.0
		var o1 := PI * (i + 1) / 24.0
		var f := func(a: float, e: float, z: float) -> Vector3: return o + Vector3(-cos(a) * (r + e), sin(a) * (r + e), z)
		g.dort4("oyma", [f.call(o0, -0.03, 0.05), f.call(o1, -0.03, 0.05), f.call(o1, 0.20, 0.08), f.call(o0, 0.20, 0.08)], [Vector2(i * 0.12, 0.985), Vector2(i * 0.12 + 0.12, 0.985), Vector2(i * 0.12 + 0.12, 0.755), Vector2(i * 0.12, 0.755)], Vector3(0, 0, 1), Color("f1e8d6"))
	for q: Array in [[-5.0, 2.4], [0.0, 3.0], [5.0, 2.4], [10.0, 2.4]]:      # dış kapıların kalınlığı: mermer
		for s: float in [-1.0, 1.0]:
			var xj: float = float(q[0]) + s * (float(q[1]) * 0.5 - 0.03)
			g.dort4("beyaz", [Vector3(xj, 0, 20.45), Vector3(xj, 0, 21.42), Vector3(xj, 4.2, 21.42), Vector3(xj, 4.2, 20.45)], [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, -2.1), Vector2(0, -2.1)], Vector3(-s, 0, 0), TAS)
		g.dort("beyaz", Vector3(float(q[0]) - float(q[1]) * 0.5, 4.17, 20.45), Vector3(q[1], 0, 0), Vector3(0, 0, 0.97), Rect2(0, 0, 1.2, 0.5), TAS.darkened(0.2))
	# tunç kapı kanatları (içe açık): çerçeve, aynalar, kabaralar
	for q: Array in [[-5.0, 2.4], [0.0, 3.0], [5.0, 2.4], [10.0, 2.4]]:
		for s: float in [-1.0, 1.0]:
			var w: float = float(q[1]) * 0.5
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(s * 80.0)), Vector3(float(q[0]) + s * (w + 0.05), 2.0, 20.2))
			var T := Color("6f5128")
			g.kutu("tunc", xf, Vector3(w, 4.0, 0.07), 0.01, 0.5, T.darkened(0.25))
			for sg: float in [-1.0, 1.0]:
				for e: Array in [[Vector3(-w * 0.5 + 0.07, 0, 0), Vector3(0.14, 4.0, 0.03)], [Vector3(w * 0.5 - 0.07, 0, 0), Vector3(0.14, 4.0, 0.03)]]:
					g.kutu("tunc", xf.translated_local((e[0] as Vector3) + Vector3(0, 0, sg * 0.045)), e[1], 0.012, 0.5, T)
				for j in 5:
					g.kutu("tunc", xf.translated_local(Vector3(0, -1.92 + j * 0.96, sg * 0.045)), Vector3(w, 0.15, 0.03), 0.012, 0.5, T)
					if j < 4:
						g.kutu("tunc", xf.translated_local(Vector3(0, -1.44 + j * 0.96, sg * 0.040)), Vector3(w - 0.44, 0.56, 0.025), 0.012, 0.5, T.lightened(0.05))
						g.torna("tunc", xf.translated_local(Vector3(0, -1.44 + j * 0.96, sg * 0.05)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 * sg), Vector3.ZERO), [Vector3(0.11, 0, 0), Vector3(0.10, 0.02, 0), Vector3(0.05, 0.022, 0), Vector3(0.04, 0.045, 0), Vector3(0, 0.055, 0)], 14, 1.0, T.lightened(0.12))
	g.kur(root, "AyaNarteks", 60.0)

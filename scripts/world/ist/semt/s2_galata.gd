extends RefCounted
## Galata surunun parçaları: P14'ün sur dilimi, kulesi ve ambarı kesilip oyundaki surun ölçüsüne yeniden dizilir (taş hiç uzamaz, araya düz taş sırası girer).
## Yeni ağlar P14'ün kendi malzemesini ve kademelerini taşır; adları "gs_*" olur ve SemtKit'e kaydedilir: Diz.koy ve SemtKur.diz onları kit parçası gibi dizer.
##   const G := preload("res://scripts/world/ist/semt/s2_galata.gd");  G.hazirla()
## Dizim yönü öteki parçalarla aynıdır: +z dışarı.
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const KAYNAK := ["galata_sur_dilim", "galata_sur_kule", "galata_istinat", "galata_merdiven"]
## Oyundaki sur (IstMarmaraSur.dims(1)): yürüme yolu 12 m, kalınlık 3,4; kule 8 × 7,6, terası 14,5
const H := 12.0
const ADIM := 12.0 / 7.0            # bir diş aralığı: perdenin en küçük parçası
const DILIM := 7
const DUZ := [-99.0, 99.0, -1.33, 1.33]
const DUZ_KULE := [-3.23, 3.23, -4.74, 1.93]
const SIRA := 2.15                  # düz taş sırasının boyu

static var _hazir := false


## parca: kaynak ad · sira: [{y: [alt, üst], dy, yan: "dis"|"ic"|"", yuz: [x0, x1, z0, z1] (yalnız bu yüzlerin içinde kalan), cevir: bool (dış yüzü içe çevir)}] ·
## x: [x0, x1] kesit (boş = hepsi) · xf: son dönüşüm · at: kutular (içindeki üçgen atılır; [x0, x1, y0, y1, z0, z1, yalnız süs mü])
static func kesit(ad: String, parca: String, siralar: Array, x: Array, xf: Transform3D, at := [], carp := []) -> void:
	var aglar := {}
	for k: int in Kit.kademeler(parca):
		var m := Kit.ag(parca, k)
		var y := ArrayMesh.new()
		for s in m.get_surface_count():
			var o := _yuz(m, s, k, siralar, x, xf, at)
			if (o[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
				continue
			y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
			y.surface_set_material(y.get_surface_count() - 1, m.surface_get_material(s))
		if y.get_surface_count() > 0:
			aglar[k] = y
	kaydet(ad, aglar, Kit.uzakliklar(parca), carp)


static func kaydet(ad: String, aglar: Dictionary, uzak: Array, carp := []) -> void:
	Kit.surum()
	var uc := {}
	var kt := AABB()
	for k: int in aglar:
		Kit._ag["y2/%s|%d" % [ad, k]] = aglar[k]
		uc["k%d" % k] = 0
		kt = (aglar[k] as Mesh).get_aabb() if uc.size() == 1 else kt
	Kit._dizin[ad] = ["y2", {"ad": ad, "aile": "p12", "ucgen": uc, "dosya": {}, "kademe_m": uzak,
		"ek": {"alt": [kt.position.x, kt.position.y, kt.position.z], "ust": [kt.end.x, kt.end.y, kt.end.z], "carp": carp}}]


## Bir yüzeyin kesiti. Malzemenin yön damgası UV2.x'tedir (8'in katı, 22,5° adım): 180° dönen yüzde 8 adım kayar.
static func _yuz(m: Mesh, s: int, k: int, siralar: Array, x: Array, xf: Transform3D, at: Array) -> Array:
	var a := m.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var r: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var U := PackedVector2Array()
	var U2 := PackedVector2Array()
	var R := PackedColorArray()
	var tas := k > 0 or _tas_mi(m, s)
	var nb := xf.basis.inverse().transposed()
	var ters := xf.basis.determinant() < 0.0
	var orta2 := 0.0 if x.is_empty() else float(x[0]) + float(x[1])     # iç yüze çevrilen kesit kendi ortasında döner
	for i in range(0, ix.size(), 3):
		var A := v[ix[i]]
		var B := v[ix[i + 1]]
		var C := v[ix[i + 2]]
		var lo := A.min(B).min(C)
		var hi := A.max(B).max(C)
		if not x.is_empty() and (hi.x <= x[0] or lo.x >= x[1] or hi.x - lo.x < 0.001 and (absf(lo.x) > 5.98)):
			continue
		if _atilir(at, lo, hi, tas):
			continue
		var mz := (lo.z + hi.z) * 0.5
		for q: Dictionary in siralar:
			var y: Array = q["y"]
			if hi.y <= y[0] or lo.y >= y[1] or (hi.y - lo.y < 0.001 and (lo.y <= y[0] + 0.01 and lo.y > 0.5)):
				continue
			var yan: String = q.get("yan", "")
			if yan == "dis" and mz > -0.45 or yan == "ic" and mz <= -0.45:
				continue
			if q.has("yuz"):                                     # taşan süs (silme, levha, çerçeve, fener) atılır; mazgal ve kiriş oyukları dolu kalır
				var f: Array = q["yuz"]
				if lo.x < f[0] or hi.x > f[1] or lo.z < f[2] or hi.z > f[3]:
					continue
			var P: Array = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]            # köşelerin ağırlıkları
			if lo.y < y[0]:
				P = _kirp(P, A.y, B.y, C.y, y[0], 1.0)
			if hi.y > y[1]:
				P = _kirp(P, A.y, B.y, C.y, y[1], -1.0)
			if not x.is_empty():
				if lo.x < x[0]:
					P = _kirp(P, A.x, B.x, C.x, x[0], 1.0)
				if hi.x > x[1]:
					P = _kirp(P, A.x, B.x, C.x, x[1], -1.0)
			if P.size() < 3:
				continue
			var kay := Vector3(0, float(q.get("dy", 0.0)), 0)
			var don: bool = q.get("cevir", false)
			for j in range(1, P.size() - 1):
				for w: Array in ([P[0], P[j + 1], P[j]] if ters else [P[0], P[j], P[j + 1]]):
					var p: Vector3 = A * w[0] + B * w[1] + C * w[2]
					var nn: Vector3 = n[ix[i]] * w[0] + n[ix[i + 1]] * w[1] + n[ix[i + 2]] * w[2]
					var tx := Vector4(1, 0, 0, 1)
					if not t.is_empty():
						tx = Vector4(t[ix[i] * 4], t[ix[i] * 4 + 1], t[ix[i] * 4 + 2], t[ix[i] * 4 + 3])
					if don:
						p = Vector3(orta2 - p.x, p.y, -p.z)
						nn = Vector3(-nn.x, nn.y, -nn.z)
						tx = Vector4(-tx.x, tx.y, -tx.z, tx.w)
					V.append(xf * (p + kay))
					N.append((nb * nn).normalized())
					var tv := (xf.basis * Vector3(tx.x, tx.y, tx.z)).normalized()
					T.append_array([tv.x, tv.y, tv.z, -tx.w if ters else tx.w])
					U.append(u[ix[i]] * w[0] + u[ix[i + 1]] * w[1] + u[ix[i + 2]] * w[2])
					if not u2.is_empty():
						U2.append(_damga(u2[ix[i]] * w[0] + u2[ix[i + 1]] * w[1] + u2[ix[i + 2]] * w[2], don))
					if not r.is_empty():
						R.append(r[ix[i]] * w[0] + r[ix[i + 1]] * w[1] + r[ix[i + 2]] * w[2])
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = V
	o[Mesh.ARRAY_NORMAL] = N
	o[Mesh.ARRAY_TANGENT] = T
	o[Mesh.ARRAY_TEX_UV] = U
	if not U2.is_empty():
		o[Mesh.ARRAY_TEX_UV2] = U2
	if not R.is_empty():
		o[Mesh.ARRAY_COLOR] = R
	return o


static func _damga(q: Vector2, don: bool) -> Vector2:
	if not don:
		return q
	var kk := floorf(q.x / 8.0 + 0.5)
	if kk < 0.5:
		return q
	return Vector2(q.x + (64.0 if kk <= 8.5 else -64.0), q.y)


## Yakın kademede "taş yüz": en çok üçgenli p14_h yüzeyi (söve, silme ve levha ayrı yüzeydedir)
static func _tas_mi(m: Mesh, s: int) -> bool:
	if not m.has_meta("gs_tas"):
		var en := 0
		var say := -1.0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var al := 0.0
			for j in range(0, ix.size(), 3):
				var c := (v[ix[j + 1]] - v[ix[j]]).cross(v[ix[j + 2]] - v[ix[j]])
				if absf(c.y) < 0.4 * c.length():
					al += c.length()
			if al > say:
				say = al
				en = i
		m.set_meta("gs_tas", en)
	return int(m.get_meta("gs_tas")) == s


static func _atilir(at: Array, lo: Vector3, hi: Vector3, tas: bool) -> bool:
	for b: Array in at:
		if lo.x >= b[0] and hi.x <= b[1] and lo.y >= b[2] and hi.y <= b[3] and lo.z >= b[4] and hi.z <= b[5] and not (tas and b.size() > 6 and b[6]):
			return true
	return false


## Çokgeni (ağırlıklarla) düzlemle kırp: yon +1 → değer ≥ d kalır
static func _kirp(P: Array, a: float, b: float, c: float, d: float, yon: float) -> Array:
	var o: Array = []
	for i in P.size():
		var p: Array = P[i]
		var q: Array = P[(i + 1) % P.size()]
		var u: float = (p[0] * a + p[1] * b + p[2] * c - d) * yon
		var w: float = (q[0] * a + q[1] * b + q[2] * c - d) * yon
		if u >= 0.0:
			o.append(p)
		if u * w < 0.0:
			var f := u / (u - w)
			o.append([lerpf(p[0], q[0], f), lerpf(p[1], q[1], f), lerpf(p[2], q[2], f)])
	return o


# ---------------------------------------------------------------- parçalar

static func hazirla() -> void:
	if _hazir:
		return
	_hazir = true
	var t0 := Time.get_ticks_msec()
	# perde: P14 dilimi 5,5 m'lik yürüme yoluyla; 12 m'ye üç sıra eklenerek çıkar (sırada kemer kuşağı ve levha yok, kiriş oyukları kalır). Dış yüz −z → +z çevrilir.
	var ust := 4.35 - (H - 5.5 - 3.0 * SIRA)
	var UST := {"y": [ust, 9.0], "dy": H - 5.5}
	var perde: Array = [{"y": [-0.6, 4.35], "yan": "ic"}, {"y": [-0.6, 2.2], "yan": "dis"}, {"y": [2.2, 4.35], "yan": "dis", "dy": SIRA}, UST]
	for i: float in [0.0, 2.0, 3.0]:
		perde.append({"y": [2.2, 4.35], "yan": "dis", "dy": i * SIRA, "yuz": DUZ})
	for i: float in [1.0, 2.0, 3.0]:
		perde.append({"y": [2.2, 4.35], "yan": "dis", "dy": i * SIRA, "yuz": DUZ, "cevir": true})
	var yuz: Array = perde.filter(func(q: Dictionary) -> bool: return q.get("yan", "") == "dis" and not q.get("cevir", false)) + [{"y": [ust, 5.49], "yan": "dis", "dy": H - 5.5}]
	var dis: Array = [{"y": [5.51, 9.0], "yan": "dis", "dy": H - 5.5}]
	var temel: Array = [{"y": [2.2, 4.35], "yan": "dis", "dy": -4.35, "yuz": DUZ}, {"y": [2.2, 4.35], "yan": "dis", "dy": -4.35, "yuz": DUZ, "cevir": true}]
	var cev := Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1, 1, 3.4 / 2.6))
	for i in DILIM:
		var x0 := -6.0 + i * ADIM
		var orta := x0 + ADIM * 0.5
		var kes: Array = [x0, x0 + ADIM]
		var xf := Transform3D(cev, Vector3(orta, 0, 0))
		kesit("gs_perde_%d" % i, "galata_sur_dilim", perde, kes, xf)
		kesit("gs_temel_%d" % i, "galata_sur_dilim", temel, kes, xf)
		# köşe kulesinin yüzü: dış yüz z = 0'da
		kesit("gs_yuz_%d" % i, "galata_sur_dilim", yuz, kes, Transform3D(Basis(Vector3.UP, PI), Vector3(orta, 0, -1.3)))
		kesit("gs_dis_%d" % i, "galata_sur_dilim", dis, kes, Transform3D(Basis(Vector3.UP, PI), Vector3(orta, 0, -1.3)))
	# kule: gövdeye 4,3 m düz taş; teras 10,2 → 14,5. Yan yüzdeki sur kapıları perdenin gövdesinde kalır
	var kule: Array = [{"y": [-0.6, 4.75]}, {"y": [2.6, 4.75], "dy": 2.15, "yuz": DUZ_KULE}, {"y": [2.6, 4.75], "dy": 4.3, "yuz": DUZ_KULE}, {"y": [4.75, 16.0], "dy": 4.3}]
	var kx := Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(8.0 / 7.5, 1, 7.6 / 7.15)), Vector3(0, 0, 0.32))
	var kulah: Array = [[-3.35, -0.35, 10.15, 16.0, -0.95, 2.05]]
	kesit("gs_kule_a", "galata_sur_kule", kule, [], kx)
	kesit("gs_kule_b", "galata_sur_kule", kule, [], kx, kulah)
	print("S2GALATA hazirla ms=%d" % (Time.get_ticks_msec() - t0))


# ---------------------------------------------------------------- liman ve yıkıntı parçaları (Neorion, terk edilmiş Ceneviz iskelesi, Prosphorion)

const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
static var _liman := false


static func hazirla_liman() -> void:
	if _liman:
		return
	_liman = true
	Kiyi.hazirla()
	_gemi_evi()
	_kemer()
	_kaburga()
	_kalafat()
	_yikik_ambar()
	_cadir()
	_kazik()
	_kumsal()


## Bir çubuk: p0 → p1, kare kesitli
static func _cubuk(a: Object, ad: String, p0: Vector3, p1: Vector3, en: float, kal: float, yan := Vector3.RIGHT) -> void:
	var y := (p1 - p0).normalized()
	var z := yan.cross(y).normalized() if absf(yan.dot(y)) < 0.98 else Vector3.BACK
	a.kutu(ad, Transform3D(Basis(y.cross(z).normalized(), y, z), (p0 + p1) * 0.5), Vector3(en, p0.distance_to(p1) + 0.02, kal), minf(en, kal) * 0.12)


## Yıkık tepeli duvar: A → B (sağdan sola değil, dışarıdan bakınca soldan sağa), kal kalınlık içeri; boy: [[u 0–1, yükseklik], …]; del: [[u0, u1, y0, y1, kemer]] (m)
static func _yikik(a: Object, mal: Variant, A: Vector3, B: Vector3, kal: float, boy: Array, del := [], adim := 0.9) -> void:
	var L := A.distance_to(B)
	var ux := (B - A) / L
	var n := ux.cross(Vector3.UP)
	var sinir: Array = [0.0]
	var u := 0.0
	while u < L - adim * 0.6:
		u = minf(L, u + a.r.randf_range(adim * 0.6, adim * 1.3))
		var d := del.filter(func(q: Array) -> bool: return u > float(q[0]) - 0.05 and u < float(q[1]) + 0.3)
		if not d.is_empty():                                   # açıklık bir sütunun içinde kalır
			u = float(d[0][1]) + 0.3
		sinir.append(minf(u, L))
	if L - float(sinir[-1]) > 0.02:
		sinir.append(L)
	var onceki := 0.0
	for i in sinir.size() - 1:
		var u0: float = sinir[i]
		var u1: float = sinir[i + 1]
		var t := (u0 + u1) * 0.5 / L
		var h := float(boy[-1][1])
		for k in boy.size() - 1:
			if t >= float(boy[k][0]) and t <= float(boy[k + 1][0]):
				h = lerpf(boy[k][1], boy[k + 1][1], (t - float(boy[k][0])) / maxf(0.001, float(boy[k + 1][0]) - float(boy[k][0])))
		h = maxf(0.35, h + a.r.randf_range(-0.22, 0.22))
		var D: Array = []
		var Di: Array = []
		for q: Array in del:
			if q[0] >= u0 - 0.01 and q[1] <= u1 + 0.01:
				h = maxf(h, float(q[3]) + 0.45)
				D.append({"x": q[0] - u0, "y": q[2], "w": q[1] - q[0], "h": q[3] - q[2], "d": kal, "ic": "", "kemer": q[4], "pervaz": "akmermer" if q[1] - q[0] > 1.5 else "", "pw": 0.32})
				Di.append({"x": u1 - q[1], "y": q[2], "w": q[1] - q[0], "h": q[3] - q[2], "d": 0.02, "ic": "", "kemer": q[4]})
		a.duvar(mal, A + ux * u0, ux, Vector3.UP, u1 - u0, h, {"u": u0, "dip": 0.7, "delik": D})
		a.duvar(mal, A + ux * u1 - n * kal, -ux, Vector3.UP, u1 - u0, h, {"u": L - u1, "dip": 0.7, "delik": Di})
		a.duvar("moloz", A + ux * u0 + Vector3(0, h, 0), ux, -n, u1 - u0, kal, {"u": u0})
		if absf(h - onceki) > 0.03:
			var y0 := minf(h, onceki)
			var o := A + ux * u0 + Vector3(0, y0, 0)
			if h > onceki:
				a.duvar("moloz", o - n * kal, n, Vector3.UP, kal, h - onceki)
			else:
				a.duvar("moloz", o, -n, Vector3.UP, kal, onceki - h)
		onceki = h
	a.duvar("moloz", B, -n, Vector3.UP, kal, onceki)


## Tonozun içi: z boyunca, aşağı bakar
static func _ic_tonoz(a: Object, ad: String, x0: float, x1: float, z0: float, z1: float, y0: float, nn := 12) -> void:
	var xm := (x0 + x1) * 0.5
	var ra := (x1 - x0) * 0.5
	for i in nn:
		var p := Vector2(cos(PI * i / nn), sin(PI * i / nn)) * ra
		var q := Vector2(cos(PI * (i + 1) / nn), sin(PI * (i + 1) / nn)) * ra
		var o := Vector3(xm + q.x, y0 + q.y, z0)
		a.duvar(ad, o, Vector3(0, 0, 1), Vector3(p.x - q.x, p.y - q.y, 0).normalized(), z1 - z0, p.distance_to(q), {"ao": 0.62})


## Üç gözlü gemi evi: iki göz ayakta, üçüncünün tonozu çökmüş. Ağzı +z (deniz), taban y 0; gözler 6 m
static func _gemi_evi() -> void:
	var a: Object = Kiyi.Ag.new(61)
	var KU: Array = [["kesme", 0.95], ["kesme", 0.95], ["tugla", 0.34]]
	var Z := -13.0
	for i in 2:
		var x0 := -10.5 + i * 7.0
		a.duvar(KU, Vector3(x0, -0.6, 0), Vector3.RIGHT, Vector3.UP, 7.0, 7.6, {"dip": 1.6, "u": i * 7.0, "delik": [{"x": 0.7, "y": 0.0, "w": 5.6, "h": 6.2, "d": 0.8, "ic": "", "kemer": true, "pervaz": "tugla", "pw": 0.55}]})
		_ic_tonoz(a, "tugla", x0 + 0.7, x0 + 6.3, Z, -0.8, 2.8)
		a.duvar(KU, Vector3(x0 + 6.3, -0.6, -0.8), Vector3(0, 0, -1), Vector3.UP, -Z - 0.8, 3.4, {"dip": 1.4, "ao": 0.8})
		a.duvar(KU, Vector3(x0 + 0.7, -0.6, Z), Vector3(0, 0, 1), Vector3.UP, -Z - 0.8, 3.4, {"dip": 1.4, "ao": 0.8})
		a.duvar("moloz", Vector3(x0 + 0.7, -0.6, Z), Vector3.RIGHT, Vector3.UP, 5.6, 6.2, {"dip": 1.4, "ao": 0.55})
	# taç: kırık sıra; üst toprak dam
	_yikik(a, "moloz", Vector3(-10.5, 7.0, 0.0), Vector3(3.5, 7.0, 0.0), 0.7, [[0, 0.9], [0.3, 0.4], [0.55, 1.1], [0.8, 0.5], [1, 1.4]])
	a.duvar("moloz", Vector3(-10.5, 7.02, -0.7), Vector3.RIGHT, Vector3(0, 0, -1), 14.0, -Z - 0.7)
	a.duvar(KU, Vector3(-10.5, -0.6, Z), Vector3(0, 0, 1), Vector3.UP, -Z, 7.6, {"dip": 1.6})
	a.duvar(KU, Vector3(3.5, -0.6, Z), Vector3(-1, 0, 0), Vector3.UP, 14.0, 7.6, {"dip": 1.6})
	# üçüncü göz: kırılmış kemer dirseği, alçalan yan duvar, arkada tonozdan kalan parça
	a.duvar(KU, Vector3(3.5, -0.6, 0), Vector3(0, 0, -1), Vector3.UP, -Z, 7.6, {"dip": 1.6, "u": 3.0})
	for i in 4:                                                # koparılmış tonozun üzengisi: basamak basamak taşan tuğla
		a.kutu("tugla", Transform3D(Basis.IDENTITY, Vector3(3.5 + 0.12 + i * 0.16, 3.1 + i * 0.36, -7.4)), Vector3(0.3 + i * 0.3, 0.38, 9.4 - i * 1.3), 0.02)
	_yikik(a, KU, Vector3(9.6, -0.6, 0.0), Vector3(9.6, -0.6, Z), 0.8, [[0, 2.3], [0.25, 4.4], [0.6, 3.4], [1, 5.6]])
	_yikik(a, KU, Vector3(8.8, -0.6, 0.0), Vector3(9.6, -0.6, 0.0), 0.8, [[0, 2.0], [1, 2.4]])
	_yikik(a, "moloz", Vector3(3.5, -0.6, Z + 0.7), Vector3(8.8, -0.6, Z + 0.7), 0.7, [[0, 6.4], [0.5, 3.8], [1, 5.0]])
	for i in 26:                                               # çöken tonozun molozu
		var s := Vector3(a.r.randf_range(0.35, 1.0), a.r.randf_range(0.25, 0.5), a.r.randf_range(0.3, 0.7))
		var p := Vector3(a.r.randf_range(4.2, 8.4), 0, a.r.randf_range(Z + 1.4, 1.6))
		p.y = 0.1 + 0.9 * exp(-pow((p.x - 6.2) / 1.6, 2.0)) * exp(-pow((p.z + 7.0) / 4.0, 2.0)) * a.r.randf_range(0.5, 1.2)
		a.kutu("tugla" if i % 3 else "kesme", Transform3D(Basis.from_euler(Vector3(a.r.randf_range(-0.5, 0.5), a.r.randf() * TAU, a.r.randf_range(-0.5, 0.5))), p), s, 0.03)
	for x: float in [-8.7, -5.3]:                              # kızak ızgarası: gözden suya inen iki kalas, altında enine ağaçlar
		_cubuk(a, "karatahta", Vector3(x, 0.55, Z + 1.0), Vector3(x, -0.35, 5.5), 0.34, 0.3)
	for i in 8:
		_cubuk(a, "tahta", Vector3(-9.4, 0.32 - i * 0.11, Z + 2.0 + i * 2.1), Vector3(-4.6, 0.32 - i * 0.11, Z + 2.0 + i * 2.1), 0.2, 0.2, Vector3.UP)
	a.yaz("gs_gemi_evi", [70.0, 200.0, 0.0], {"ayak_izi": [[-10.5, -13.0, 9.6, 0.0]], "carp": [[-10.15, 3.2, -6.5, 0.7, 7.6, 13.0, 0.0], [-3.5, 3.2, -6.5, 1.4, 7.6, 13.0, 0.0], [3.15, 3.2, -6.5, 0.7, 7.6, 13.0, 0.0], [9.2, 1.5, -6.5, 0.8, 4.2, 13.0, 0.0], [-0.5, 3.2, -12.8, 20.0, 7.6, 0.6, 0.0]]})


## Dalgakıranda tek başına kalmış kemer: ayaklar 1,2 × 3 m, araları 2,8 m (eski katının ölçüsü). a: kemer duruyor, b: yalnız ayaklar
static func _kemer() -> void:
	var KU: Array = [["kesme", 0.95], ["kesme", 0.95], ["tugla", 0.34]]
	for t in 2:
		var a: Object = Kiyi.Ag.new(70 + t)
		if t == 0:
			for s: float in [1.0, -1.0]:
				var o := Vector3(-2.6 * s, -0.5, 1.5 * s)
				a.duvar(KU, o, Vector3(s, 0, 0), Vector3.UP, 5.2, 5.4, {"dip": 1.0, "delik": [{"x": 1.2, "y": 0.0, "w": 2.8, "h": 4.3, "d": 1.5, "ic": "", "kemer": true, "pervaz": "tugla", "pw": 0.4}]})
				a.duvar(KU, Vector3(2.6 * s, -0.5, 1.5 * s), Vector3(0, 0, -s), Vector3.UP, 3.0, 5.4, {"dip": 1.0})
			_yikik(a, "moloz", Vector3(-2.6, 4.9, 1.5), Vector3(2.6, 4.9, 1.5), 3.0, [[0, 0.4], [0.35, 0.8], [0.7, 0.4], [1, 1.5]])
		else:
			for q: Array in [[-2.6, 3.4, 2.6], [1.4, 2.2, 3.0]]:
				_yikik(a, KU, Vector3(q[0], -0.5, 1.5), Vector3(q[0] + 1.2, -0.5, 1.5), 3.0, [[0, q[1]], [1, q[2]]])
				a.duvar(KU, Vector3(q[0], -0.5, -1.5), Vector3(0, 0, 1), Vector3.UP, 3.0, q[1] - 0.2, {"dip": 1.0})
			for i in 7:
				a.kutu("kesme", Transform3D(Basis.from_euler(Vector3(a.r.randf_range(-0.4, 0.4), a.r.randf() * 6.0, a.r.randf_range(-0.4, 0.4))), Vector3(a.r.randf_range(-1.2, 1.2), 0.15, a.r.randf_range(-1.6, 1.8))), Vector3(a.r.randf_range(0.5, 1.0), 0.45, 0.55), 0.04)
		a.yaz("gs_kemer_" + ["a", "b"][t], [60.0, 160.0, 0.0])


## Kızakta gemi iskeleti: omurga, baş ve kıç bodoslaması, eğri kaburgalar, dipte birkaç kaplama tahtası. Boyu 13 m, z ekseninde
static func _kaburga() -> void:
	var a: Object = Kiyi.Ag.new(83)
	_cubuk(a, "karatahta", Vector3(0, 0.55, -5.2), Vector3(0, 0.55, 5.0), 0.26, 0.34)
	for k: Array in [[-1.0, 5.2, 2.0], [1.0, 5.0, 1.7]]:
		var p := Vector3(0, 0.55, k[0] * k[1])
		for i in 5:
			var t := (i + 1) / 5.0
			var q := Vector3(0, 0.55 + 2.9 * t * t * 0.55 + 2.9 * t * 0.45, k[0] * (k[1] + k[2] * sqrt(t)))
			_cubuk(a, "karatahta", p, q, 0.24, 0.32)
			p = q
	for i in 11:
		var z := -4.7 + i * 0.93
		var g := 1.75 * sqrt(maxf(0.08, 1.0 - pow(z / 6.4, 2.0)))
		var son := 3.1 + 0.5 * pow(z / 5.0, 2.0)
		for s: float in [-1.0, 1.0]:
			if i in [3, 8] and s > 0.0:
				continue                                        # eksik kaburga
			var p := Vector3(0, 0.7, z)
			var kes := 7 if not (i == 6 and s < 0.0) else 4       # biri kırık
			for j in kes:
				var t := (j + 1) / 7.0
				var q := Vector3(s * g * minf(1.0, sin(t * PI * 0.62) * 1.08), 0.7 + (son - 0.7) * (1.0 - cos(t * PI * 0.5)), z)
				_cubuk(a, "tahta", p, q, 0.17, 0.2, Vector3.BACK)
				p = q
	for j in 5:                                                # sancakta dip kaplaması
		var y := 0.82 + j * 0.07
		for i in 9:
			var z0 := -4.7 + i * 0.93
			var g0 := 1.75 * sqrt(maxf(0.08, 1.0 - pow(z0 / 6.4, 2.0)))
			var g1 := 1.75 * sqrt(maxf(0.08, 1.0 - pow((z0 + 0.93) / 6.4, 2.0)))
			var f := 0.24 + j * 0.13
			_cubuk(a, "tahta", Vector3(-g0 * f - 0.1, y + j * 0.06, z0), Vector3(-g1 * f - 0.1, y + j * 0.06, z0 + 0.93), 0.05, 0.2)
	for z: float in [-3.6, 0.2, 3.7]:                          # takarya
		a.kutu("karatahta", Transform3D(Basis.IDENTITY, Vector3(0, 0.2, z)), Vector3(1.5, 0.4, 0.4), 0.03)
		for s: float in [-1.0, 1.0]:
			_cubuk(a, "tahta", Vector3(s * 2.6, 0.0, z), Vector3(s * 1.45, 2.0, z), 0.12, 0.12)
	a.yaz("gs_kaburga", [60.0, 160.0, 420.0], {"ayak_izi": [[-1.6, -5.6, 1.6, 5.4]], "carp": [[0, 1.0, 0, 2.6, 2.0, 11.0, 0.0]]})


## Kalafatçının takımı: taş ocakta zift kazanı, üçayak, közlü odun; ahşap kollu iri çapa
static func _kalafat() -> void:
	var a: Object = Kiyi.Ag.new(90)
	for i in 9:
		var f := TAU * i / 9.0
		if i == 2:
			continue                                            # ocağın ağzı
		a.kutu("kesme", Transform3D(Basis(Vector3.UP, -f + a.r.randf_range(-0.2, 0.2)), Vector3(cos(f) * 0.62, 0.17, sin(f) * 0.62)), Vector3(0.3, a.r.randf_range(0.3, 0.42), 0.4), 0.05)
	for q: Array in [[0.40, 0.28, 0.42, 0.40], [0.42, 0.40, 0.72, 0.58], [0.72, 0.58, 1.02, 0.60], [1.02, 0.60, 1.10, 0.66]]:
		a.silindir("siyah", Vector3(0, q[0], 0), Vector3(0, q[2], 0), q[1], q[3], 16)
	a.silindir("siyah", Vector3(0, 0.92, 0), Vector3(0, 0.96, 0), 0.59, 0.59, 16, "siyah")
	for i in 3:
		var f := TAU * i / 3.0 + 0.5
		a.silindir("karatahta", Vector3(cos(f) * 1.15, 0, sin(f) * 1.15), Vector3(-cos(f) * 0.12, 2.35, -sin(f) * 0.12), 0.05, 0.04, 7, "tahta")
	a.silindir("siyah", Vector3(0, 2.1, 0), Vector3(0, 1.2, 0), 0.015, 0.015, 5)
	for i in 7:
		var f: float = a.r.randf() * TAU
		a.silindir("karatahta", Vector3(cos(f) * 0.75, 0.08, sin(f) * 0.75), Vector3(-cos(f) * 0.2, 0.2, -sin(f) * 0.2), 0.055, 0.05, 6, "tahta")
	a.silindir("tahta", Vector3(0.5, 0.95, 0.1), Vector3(1.25, 1.5, 0.35), 0.025, 0.025, 6, "tahta")
	a.yaz("gs_kazan", [40.0, 110.0, 260.0], {"carp": [[0, 0.5, 0, 1.4, 1.0, 1.4, 0.0]]})
	a = Kiyi.Ag.new(91)
	var b := Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 1.32)), Vector3(0, 0.62, 0))
	a.silindir("pas", b * Vector3(0, -1.2, 0), b * Vector3(0, 1.35, 0), 0.075, 0.06, 8, "pas")
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0, -1.2, 0)
		for i in 4:
			var q := Vector3(0, -1.2 + pow((i + 1) / 4.0, 1.8) * 0.62, s * 0.26 * (i + 1))
			a.silindir("pas", b * p, b * q, 0.075 - i * 0.008, 0.07 - i * 0.008, 7, "pas")
			p = q
		a.kutu("pas", b * Transform3D(Basis.from_euler(Vector3(s * 0.55, 0, 0)), Vector3(0, -0.66, s * 0.93)), Vector3(0.24, 0.32, 0.04), 0.01)
	_cubuk(a, "karatahta", b * Vector3(-0.95, 1.05, 0), b * Vector3(0.95, 1.05, 0), 0.17, 0.17, Vector3.BACK)
	a.yaz("gs_capa", [40.0, 110.0, 260.0])


## Terk edilmiş çatısız ambar: 18 × 9 m, eski katının duvar boyları; ön yüz −z, ortada 4 m kapı aralığı; kırık haçlı arma, içeride moloz ve çökmüş kirişler
static func _yikik_ambar() -> void:
	var a: Object = Kiyi.Ag.new(101)
	var K: Array = [["kesme", 0.9], ["kesme", 0.9], ["tugla", 0.2]]
	_yikik(a, K, Vector3(-9, -0.4, 4.5), Vector3(9, -0.4, 4.5), 0.7, [[0, 5.0], [0.3, 5.5], [0.5, 4.2], [0.7, 5.6], [1, 4.6]], [[3.0, 4.0, 3.0, 4.4, true], [12.6, 13.6, 3.0, 4.4, true]])
	_yikik(a, K, Vector3(-9, -0.4, -4.5), Vector3(-9, -0.4, 4.5), 0.7, [[0, 4.6], [0.5, 3.4], [1, 5.0]])
	_yikik(a, K, Vector3(9, -0.4, 4.5), Vector3(9, -0.4, -4.5), 0.7, [[0, 3.0], [0.5, 4.8], [1, 5.0]])
	_yikik(a, K, Vector3(-2, -0.4, -4.5), Vector3(-9, -0.4, -4.5), 0.7, [[0, 5.0], [0.6, 5.2], [1, 4.4]], [[2.2, 4.4, 0.4, 3.4, true]])
	_yikik(a, K, Vector3(9, -0.4, -4.5), Vector3(2, -0.4, -4.5), 0.7, [[0, 3.6], [0.4, 2.4], [1, 3.0]])
	a.duvar("moloz", Vector3(-8.3, 0.2, 3.8), Vector3.RIGHT, Vector3(0, 0, -1), 16.6, 7.6)
	for i in 34:
		var u: float = pow(a.r.randf(), 0.7) * 2.6
		var f: float = a.r.randf() * TAU
		var p := Vector3(1.0 + cos(f) * u * 1.2, 0.25 + maxf(0.0, 1.05 - u * 0.42), sin(f) * u * 0.9)
		a.kutu("kesme" if i % 2 else "tugla", Transform3D(Basis.from_euler(Vector3(a.r.randf_range(-0.5, 0.5), a.r.randf() * TAU, a.r.randf_range(-0.5, 0.5))), p), Vector3(a.r.randf_range(0.35, 0.9), a.r.randf_range(0.22, 0.45), a.r.randf_range(0.3, 0.6)), 0.035)
	for j in 4:
		_cubuk(a, "karatahta", Vector3(-7.2 + j * 3.5, 4.3 - j * 0.35, 3.9), Vector3(-7.0 + j * 3.3, 0.5, -0.9 + (j % 2) * 1.2), 0.22, 0.22)
	# kırık arma: kapının solunda, yarısı düşmüş mermer levha
	var l: Array = Kiyi.LEVHA["hac"]
	a.kutu("akmermer", Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(-3.6, 3.9, -4.56)), Vector3(1.0, 1.0, 0.12), 0.03)
	a.dort(l[0], Vector3(-3.18, 3.48, -4.63), Vector3(-4.02, 3.48, -4.63), Vector3(-4.02, 4.32, -4.63), Vector3(-3.5, 4.32, -4.63), [Vector2(l[1], l[4]), Vector2(l[3], l[4]), Vector2(l[3], l[2]), Vector2(lerpf(l[1], l[3], 0.4), l[2])], [Color(1, .2, 0, 0), Color(1, .2, 0, 0), Color(1, .2, 0, 0), Color(1, .2, 0, 0)])
	a.yaz("gs_yikik_ambar", [70.0, 200.0, 0.0], {"ayak_izi": [[-9, -4.5, 9, 4.5]]})


## Asker çadırı: iki direk, sırt ipi, gergin bez; 3,4 × 4 m. Bez soluk keten (düz sıva dokusu, dikiş hattı pah)
static func _cadir() -> void:
	for t in 2:
		var a: Object = Kiyi.Ag.new(111 + t)
		var en := 1.75
		var boy := 2.1
		var h := 2.35
		var nz := 6
		for s: float in [-1.0, 1.0]:
			for i in nz:
				var z0 := -boy + i * 2.0 * boy / nz
				var z1 := -boy + (i + 1) * 2.0 * boy / nz
				var sar := func(z: float) -> float: return 0.12 * (1.0 - pow(z / boy, 2.0))      # sırt hafif sarkar
				var P := func(z: float, k: float) -> Vector3: return Vector3(s * en * k + s * 0.10 * sin(k * PI) * -1.0, (h - sar.call(z)) * (1.0 - k) + 0.12 * k, z * (1.0 + 0.06 * k))
				for j in 3:
					var k0 := j / 3.0
					var k1 := (j + 1) / 3.0
					var p: Array = [P.call(z0, k1), P.call(z1, k1), P.call(z1, k0), P.call(z0, k0)]
					if s < 0.0:
						p = [p[1], p[0], p[3], p[2]]
					var U: Array = [Vector2(z0, k1), Vector2(z1, k1), Vector2(z1, k0), Vector2(z0, k0)].map(func(q: Vector2) -> Vector2: return Vector2(q.x * 0.085, lerpf(0.59, 0.70, q.y)))
					if s < 0.0:
						U = [U[1], U[0], U[3], U[2]]
					var kr := Color(0.96, 0.25, 0.12 if j == 2 else 0.0, 0.0)
					a.dort("p14_h", p[1], p[0], p[3], p[2], [U[1], U[0], U[3], U[2]], [kr, kr, kr, kr])
					a.dort("p14_h", p[0], p[1], p[2], p[3], U, [kr, kr, kr, kr].map(func(c: Color) -> Color: return Color(0.6, c.g, c.b, 0.0)))
		for z: float in [-boy, boy]:
			a.silindir("karatahta", Vector3(0, -0.2, z), Vector3(0, h + 0.25, z), 0.045, 0.04, 7, "tahta")
			for s: float in [-1.0, 1.0]:
				a.silindir("halat", Vector3(0, h, z), Vector3(s * 0.9, 0.05, z * 1.75), 0.012, 0.012, 4)
				a.silindir("karatahta", Vector3(s * 0.9, -0.15, z * 1.75), Vector3(s * 0.93, 0.22, z * 1.78), 0.03, 0.025, 5, "tahta")
		if t == 1:                                             # arka yüz kapalı, ağzında kalkan yığını yok
			a.dort("p14_h", Vector3(en, 0.1, -boy * 1.05), Vector3(-en, 0.1, -boy * 1.05), Vector3(0, h, -boy), Vector3(0, h, -boy), [Vector2(0, 0.70), Vector2(0.3, 0.70), Vector2(0.15, 0.59), Vector2(0.15, 0.59)], [Color(0.9, .25, .1, 0), Color(0.9, .25, .1, 0), Color(1, .25, 0, 0), Color(1, .25, 0, 0)])
		a.yaz("gs_cadir_" + ["a", "b"][t], [50.0, 140.0, 380.0], {"ayak_izi": [[-1.7, -2.1, 1.7, 2.1]], "carp": [[0, 0.8, 0, 2.4, 1.6, 4.0, 0.0]]})


## Suda çürük kazık öbeği: eğik, kısalmış iskele kazıkları, tek kalmış kiriş
static func _kazik() -> void:
	var a: Object = Kiyi.Ag.new(121)
	for i in 7:
		for s: float in [-1.1, 1.1]:
			var p := Vector3(s + a.r.randf_range(-0.12, 0.12), -2.6, i * 2.0 - 6.0)
			var h: float = a.r.randf_range(0.5, 1.7)
			if a.r.randf() < 0.12:
				continue
			a.silindir("karatahta", p, p + Vector3(a.r.randf_range(-0.35, 0.35), 2.6 + h, a.r.randf_range(-0.3, 0.3)), 0.16, a.r.randf_range(0.09, 0.14), 9, "tahta", {"renk": Color(0.8, 0.2, 0.25, 0.0)})
	_cubuk(a, "karatahta", Vector3(-1.4, 1.0, -4.0), Vector3(1.5, 0.75, -3.8), 0.2, 0.2, Vector3.BACK)
	_cubuk(a, "karatahta", Vector3(1.05, 1.0, -6.2), Vector3(1.2, 0.35, -1.6), 0.2, 0.18)
	_cubuk(a, "tahta", Vector3(-1.2, 1.12, -4.4), Vector3(-0.6, 0.2, 0.6), 0.24, 0.06)
	a.yaz("gs_kazik", [60.0, 160.0, 420.0])


## Dolmuş limanın kumsalı. Yerel çerçeve surun kendisi: x duvar boyunca (−44…4), z duvardan denize (5…27), y dünya kotu (su 0).
## Yükseklik işlevi dışarıya da açık: eşya ve çarpışma kutuları aynı yüzeye oturur.
static func kum_y(x: float, z: float) -> float:
	var kiyi := 19.0 + 2.0 * sin(x * 0.31) + 1.2 * sin(x * 0.83 + 1.0)
	kiyi = lerpf(7.0, kiyi, smoothstep(-45.0, -37.0, x) * (1.0 - smoothstep(-2.0, 5.0, x)))
	var t := kiyi - z
	var y := 0.55 * (1.0 - exp(-t / 5.0)) if t > 0.0 else t * 0.11
	return y + 0.02 + 0.045 * sin(x * 1.31 + 0.6 * z) * sin(z * 0.97) + 0.03 * sin(x * 2.9 + 1.0) * sin(z * 2.3 + 0.4 * x)


static func _kumsal() -> void:
	var aglar := {}
	for k in [0, 1, 2]:
		var ad: float = [0.7, 1.4, 3.2][k]
		var nx := ceili(50.0 / ad)
		var nz := ceili(24.0 / ad)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var tg := PackedFloat32Array()
		var c := PackedColorArray()
		var u := PackedVector2Array()
		var cu := PackedFloat32Array()
		var ix := PackedInt32Array()
		for j in nz + 1:
			for i in nx + 1:
				var x := -45.0 + 50.0 * i / nx
				var z := 5.0 + 24.0 * j / nz
				var y := kum_y(x, z)
				v.append(Vector3(x, y, z))
				var dx := kum_y(x + 0.4, z) - kum_y(x - 0.4, z)
				var dz := kum_y(x, z + 0.4) - kum_y(x, z - 0.4)
				n.append(Vector3(-dx, 0.8, -dz).normalized())
				tg.append_array([1.0, 0.0, 0.0, 1.0])
				c.append(Color(1.0, 0.0, 0.06, clampf(0.62 - 0.9 * absf(y - 0.05) * (1.0 if y < 0.05 else 0.0) + 0.1 * sin(x * 0.7) * sin(z * 0.5), 0.1, 0.9)))
				u.append(Vector2(x * 0.5, z * 0.5))
				var nem := int(clampf((0.26 - y) / 0.26, 0.0, 1.0) * 46.0)          # su kıyısında ıslak bant
				cu.append(float(19 | (nem << 12)))
		for j in nz:
			for i in nx:
				var a := j * (nx + 1) + i
				ix.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
		var d: Array = []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = v
		d[Mesh.ARRAY_NORMAL] = n
		d[Mesh.ARRAY_TANGENT] = tg
		d[Mesh.ARRAY_COLOR] = c
		d[Mesh.ARRAY_TEX_UV] = u
		d[Mesh.ARRAY_CUSTOM0] = cu
		d[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, Kit.ag("kiyi_camur60", 0).surface_get_material(0))
		aglar[k] = m
	kaydet("gs_kumsal", aglar, [40.0, 110.0, 0.0])


## Toprak şerit: L[sütun][satır] dünya noktaları (satır +x'in solundan sağına). Kitin toprak katmanıyla (18) tek ağ; ad kite yazılır, yeri birim dönüşüm.
static func toprak(ad: String, L: Array, uzak := [60.0, 160.0, 420.0]) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedFloat32Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var cu := PackedFloat32Array()
	var ix := PackedInt32Array()
	var m := (L[0] as Array).size()
	for i in L.size():
		for j in m:
			var p: Vector3 = L[i][j]
			var a: Vector3 = L[mini(i + 1, L.size() - 1)][j] - L[maxi(i - 1, 0)][j]
			var b: Vector3 = L[i][mini(j + 1, m - 1)] - L[i][maxi(j - 1, 0)]
			var nn := b.cross(a).normalized()
			nn = nn if nn.y >= 0.0 else -nn
			v.append(p)
			n.append(nn)
			tg.append_array([1.0, 0.0, 0.0, 1.0])
			c.append(Color(1.0, 0.0, 0.18, 0.5 + 0.22 * sin(p.x * 0.9) * sin(p.z * 0.7)))
			u.append(Vector2(p.x, p.z + p.y * 0.6) * 1.4)
			cu.append(18.0)
	for i in L.size() - 1:
		for j in m - 1:
			var a := i * m + j
			for q: Array in [[a, a + 1, a + m], [a + 1, a + m + 1, a + m]]:
				var ters := (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]]).y > 0.0       # ön yüz saat yönünde
				ix.append_array([q[0], q[2], q[1]] if ters else q)
	var d: Array = []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_TANGENT] = tg
	d[Mesh.ARRAY_COLOR] = c
	d[Mesh.ARRAY_TEX_UV] = u
	d[Mesh.ARRAY_CUSTOM0] = cu
	d[Mesh.ARRAY_INDEX] = ix
	var g := ArrayMesh.new()
	g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	g.surface_set_material(0, Kit.ag("yol_toprak25_a", 0).surface_get_material(0))
	kaydet(ad, {0: g}, uzak)


# ---------------------------------------------------------------- eski dünyanın kulesi (10g, 13, 27)

## Oyundaki kulenin dış yarıçapı ve kapısı (scripts/level/galata.gd): P12 kulesi bu kabuğa giydirilir
const KULE_R := 4.24
const KULE_KAPI := [4.0, 6.4, 1.12]          # y alt, y üst, yarı en (kulenin +x yüzü)


static func _kule_r0(y: float) -> float:
	return lerpf(4.0, 3.96, clampf((y - 2.6) / 5.4, 0, 1)) if y < 8.0 else lerpf(3.96, 3.79, clampf((y - 8.0) / 9.0, 0, 1))


static func _kule_y(y: float) -> float:
	if y <= 0.0:
		return y
	if y < 17.0:
		return y * 21.0 / 17.0
	if y < 22.0:
		return 21.0 + (y - 17.0) * 5.9 / 5.0
	if y < 24.4:
		return 26.9 + (y - 22.0) * 3.1 / 2.4
	return 30.0 + (y - 24.4)


## P12 kulesinin noktası → oyundaki kulenin yüzü: duvar KULE_R'ye oturur, taşan süs taştığı kadar kalır; gövde içine (r < 3,78) hiçbir şey girmez
static func _kule_nokta(p: Vector3, don: Basis) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var q := r
	if p.y < 24.3:
		var t := r - _kule_r0(p.y)
		if p.y < 2.3 and t > 0.1:
			t = 0.1 + (t - 0.1) * 0.35                 # kaide: oyuncunun yürüdüğü yere taşmaz
		q = maxf(KULE_R + t, 3.80)
	else:
		q = r * 1.05
	var k := q / maxf(r, 0.001)
	return don * Vector3(p.x * k, _kule_y(p.y), p.z * k)


static func hazirla_kule() -> void:
	if Kit._dizin.has("gs_kule10g"):
		return
	var don := Basis(Vector3.UP, deg_to_rad(150.0))              # P12'nin zemin kapısı arkaya döner: oyundaki kapı yukarıda
	var aglar := {}
	for k: int in Kit.kademeler("galata_kulesi"):
		var m := Kit.ag("galata_kulesi", k)
		var y := ArrayMesh.new()
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var L: Array = []                                      # üçgenler: [[i, i, i], [ağırlık × 3]]
			for i in range(0, ix.size(), 3):
				var P := [v[ix[i]], v[ix[i + 1]], v[ix[i + 2]]]
				var at := false
				for p: Vector3 in P:
					var r := Vector2(p.x, p.z).length()
					at = at or (p.y < 9.0 and r > 4.62) or (p.y > 22.2 and p.y < 24.2 and r < 3.6)
				if at:
					continue
				_kule_bol(L, [ix[i], ix[i + 1], ix[i + 2]], [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], P, don, 0)
			if L.is_empty():
				continue
			var V := PackedVector3Array()
			var N := PackedVector3Array()
			var o: Array = []
			o.resize(Mesh.ARRAY_MAX)
			var ek := {}
			for kanal: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if a[kanal] != null:
					ek[kanal] = PackedColorArray() if kanal == Mesh.ARRAY_COLOR else PackedVector2Array()
			for q: Array in L:
				for w: Vector3 in q[1]:
					var i0: int = q[0][0]
					var i1: int = q[0][1]
					var i2: int = q[0][2]
					V.append(_kule_nokta(v[i0] * w.x + v[i1] * w.y + v[i2] * w.z, don))
					N.append((don * (n[i0] * w.x + n[i1] * w.y + n[i2] * w.z)).normalized())
					for kanal: int in ek:
						ek[kanal].append(a[kanal][i0] * w.x + a[kanal][i1] * w.y + a[kanal][i2] * w.z)
			o[Mesh.ARRAY_VERTEX] = V
			o[Mesh.ARRAY_NORMAL] = N
			for kanal: int in ek:
				o[kanal] = ek[kanal]
			var st := SurfaceTool.new()
			st.create_from_arrays(o)
			st.index()
			if ek.has(Mesh.ARRAY_TEX_UV):
				st.generate_tangents()
			st.commit(y)
			y.surface_set_material(y.get_surface_count() - 1, m.surface_get_material(s))
		aglar[k] = y
	kaydet("gs_kule10g", aglar, Kit.uzakliklar("galata_kulesi"))


## Kapı ağzına düşen üçgen ince ince bölünür, içeride kalanı atılır
static func _kule_bol(L: Array, i: Array, w: Array, P: Array, don: Basis, der: int) -> void:
	var Q: Array = []
	for u: Vector3 in w:
		Q.append(_kule_nokta(P[0] * u.x + P[1] * u.y + P[2] * u.z, don))
	var lo: Vector3 = Q[0].min(Q[1]).min(Q[2])
	var hi: Vector3 = Q[0].max(Q[1]).max(Q[2])
	var y0: float = KULE_KAPI[0]
	var y1: float = KULE_KAPI[1]
	var e: float = KULE_KAPI[2]
	if hi.x < 2.0 or hi.y <= y0 or lo.y >= y1 or hi.z <= -e or lo.z >= e:
		L.append([i, w])
		return
	if lo.y >= y0 - 0.02 and hi.y <= y1 + 0.02 and lo.z >= -e - 0.02 and hi.z <= e + 0.02:
		return
	if der >= 7 or (hi - lo).length() < 0.14:
		var c: Vector3 = (Q[0] + Q[1] + Q[2]) / 3.0
		if c.y < y0 or c.y > y1 or absf(c.z) > e:
			L.append([i, w])
		return
	var ab: Vector3 = (w[0] + w[1]) * 0.5
	var bc: Vector3 = (w[1] + w[2]) * 0.5
	var ca: Vector3 = (w[2] + w[0]) * 0.5
	for t: Array in [[w[0], ab, ca], [ab, w[1], bc], [ca, bc, w[2]], [ab, bc, ca]]:
		_kule_bol(L, i, t, P, don, der + 1)


## Bitişik sıra evi: P14 evinin merdivensiz gövdesi (4,88 m). Üst katın yana taşan duvarı ve saçağı (2,65 m) sıkıştırılarak 2,46 m'ye iner:
## komşusuyla çakışmaz, sokak köşesinde yan duvar açık kalmaz
static func hazirla_sira() -> void:
	for h: String in ["a", "b", "c", "d"]:
		var ad := "gs_ev_" + h
		if Kit._dizin.has(ad):
			continue
		# atılan: sokağa taşan saksı, çuval, basamak, çardak (oyuncunun yolu); yandaki dış merdiven
		kesit(ad, "ceneviz_evi_" + h, [{"y": [-0.6, 12.0]}], [-2.72, 2.72], Transform3D.IDENTITY, [[-9.0, 9.0, -0.7, 3.62, 2.86, 9.0], [2.43, 9.0, -1.0, 3.62, -9.0, 9.0], [-9.0, -2.43, -1.0, 3.62, -9.0, 9.0], [-9.0, 9.0, -1.0, 12.0, -9.0, -3.15], [-9.0, 9.0, 3.5, 5.3, -9.0, -2.96]])
		for k: int in Kit.kademeler(ad):
			var m: ArrayMesh = Kit._ag["y2/%s|%d" % [ad, k]]
			var y := ArrayMesh.new()
			for s in m.get_surface_count():
				var o := m.surface_get_arrays(s)
				var v: PackedVector3Array = o[Mesh.ARRAY_VERTEX]
				for i in v.size():
					if absf(v[i].x) > 2.40:
						v[i].x = signf(v[i].x) * (2.40 + (absf(v[i].x) - 2.40) * 0.2)
					v[i].z = maxf(v[i].z, -3.05)                 # arkaya taşan merdiven sahanlığı
				o[Mesh.ARRAY_VERTEX] = v
				y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
				y.surface_set_material(s, m.surface_get_material(s))
			Kit._ag["y2/%s|%d" % [ad, k]] = y
	if not Kit._dizin.has("gs_kapi10g"):
		kesit("gs_kapi10g", "galata_sur_kapi", [{"y": [-0.6, 14.0]}], [], Transform3D.IDENTITY, [[-9.0, 9.0, 0.03, 2.6, 1.45, 9.0]])


# ---------------------------------------------------------------- bahçe, kilise avlusu

## Duvarlı ev bahçesi: üç yanı kuru duvar, önü yarı açık; içinde sebze tarhı ya da meyve ağacı, dipte ot
static func bahce(d: RefCounted, i: int, q: Array) -> void:
	var b := Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], 0, q[1]))
	var en: float = q[3] * 0.5
	var der: float = q[4] * 0.5
	var y := func(x: float, z: float) -> Vector2:
		var p := b * Vector3(x, 0, z)
		return Vector2(p.x, p.z)
	var K: Array = [y.call(-en * 0.1, der), y.call(-en, der), y.call(-en, -der), y.call(en, -der), y.call(en, der), y.call(en * 0.45, der)]
	d.duvar(K, ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_c"], 0.0, {"ton": 0.4})
	var tarh: Array = ["bostan_tarh60_lahana", "bostan_tarh60_bakla", "bostan_tarh60_sogan", "bostan_tarh60_marul"]
	var agac: Array = ["incir", "dut", "nar", "ayva"]
	if en > 6.0:
		for s: float in [-1.0, 1.0]:
			var p: Vector2 = y.call(s * 3.3, -1.2)
			d.koy(tarh[(i + int(s > 0.0)) % 4], p.x, p.y, q[2], {"egik": true})
		var u: Vector2 = y.call(-en + 1.6, der - 1.4)
		d.bitki(agac[i % 4], u.x, u.y, {"olcek": 0.75})
	elif en > 4.0:
		var p: Vector2 = y.call(-0.9, 0.0)
		d.koy(tarh[i % 4], p.x, p.y, q[2], {"egik": true, "olcek": 0.85})
		var u: Vector2 = y.call(en - 1.2, -der + 1.3)
		d.bitki(agac[i % 4], u.x, u.y, {"olcek": 0.7})
	else:
		var u: Vector2 = y.call(0.4, -0.4)
		d.bitki(agac[i % 4], u.x, u.y, {"olcek": 0.8})
	d.serp(["ot_b", "ot_a", "ot_d", "papatya", "ot_kuru"], q[0], q[1], der, int(en * 2.2), 0.7)


## Kilise avlusu: servi ve meyve ağacı, altında ot; tarhlı manastır bahçesi
static func koru(d: RefCounted, q: Array) -> void:
	var no := int(absf(q[1]) + absf(q[2]))
	match q[0]:
		"tarh":
			d.koy(["bostan_tarh60_sogan", "bostan_tarh60_lahana", "bostan_tarh60_marul"][no % 3], q[1], q[2], q[3], {"egik": true})
		"agac":
			d.bitki(["servi", "dut", "zeytin", "incir", "servi", "nar"][no % 6], q[1], q[2], {"olcek": 0.85})
			d.serp(["ot_a", "ot_b", "ot_kuru", "papatya"], q[1], q[2], 2.6, 7, 0.7)
		_:
			d.serp(["ot_a", "ot_b", "ot_kuru", "ot_d", "cali", "papatya", "ot_a"], q[1], q[2], 2.0, 7, 0.6)

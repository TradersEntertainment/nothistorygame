extends RefCounted
## KİREMİT ÇATI AĞI: beşik çatının kabartmalı kiremitleri, saçak uçları, mahyası, kalkanı (Props.cati_dizi). Saf hesap: yalnız dizi
## üretir, iş parçacığında da koşar. Köşe başına işlev çağrısı yok: diziler baştan boyutlanır, yerinde yazılır.
##   var d := CatiAg.dizi(boyut, kose_rengi, kiremit_m, duz)      # [köşe, normal, uv, renk]; kiremit_m: dokunun bir karosu (m)
## Köşe ve üçgen sırası eski biçimle birebir aynıdır (tests/_cevre/sus_hiz_dene).

const T := Vector2(0.06, 0.12)      # dokunun düz kiremit yeri


static func dizi(size: Vector3, renk: Color, kiremit_m: float, duz := false) -> Array:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var L := Vector2(hx, size.y).length()
	var ar := kiremit_m / 8.0      # saçakta kiremit uçları: dokunun sütunlarıyla aynı aralık
	var adet := int(size.z / ar)
	for sx: float in [-1.0, 1.0]:
		var n := Vector3(sx * size.y, hx, 0).normalized()
		var asagi := Vector3(sx * hx, -size.y, 0).normalized()
		var r0 := Vector3(0, hy, -hz)
		if duz:
			var r1 := Vector3(0, hy, hz)
			var e0 := Vector3(sx * hx, -hy, -hz)
			var e1 := Vector3(sx * hx, -hy, hz)
			var u1 := size.z / kiremit_m
			var v1 := L / kiremit_m
			_uc(V, N, U, C, r0, r1, e1, n, Vector2(0, 0), Vector2(u1, 0), Vector2(u1, v1), renk, 1.0)
			_uc(V, N, U, C, r0, e1, e0, n, Vector2(0, 0), Vector2(u1, v1), Vector2(0, v1), renk, 1.0)
		else:
			_sira(V, N, U, C, r0, asagi, n, size.z, L, renk, sx, kiremit_m)
		# her uç: dört dilimli yarım boru (dilim başına üç üçgen); yön ve sarım bütün uçlarda aynı
		var d0 := PackedVector3Array()
		var d1 := PackedVector3Array()
		var yo := PackedVector3Array()
		for m in 4:
			var a0 := PI * m / 4.0
			var a1 := PI * (m + 1) / 4.0
			d0.append(Vector3(0, 0, -cos(a0)) + n * sin(a0))
			d1.append(Vector3(0, 0, -cos(a1)) + n * sin(a1))
			yo.append((d0[m] + d1[m]).normalized())
		var k0 := V.size()
		var yer := adet * 36
		V.resize(k0 + yer)
		N.resize(k0 + yer)
		U.resize(k0 + yer)
		C.resize(k0 + yer)
		var kk := Color(renk.r * 0.42, renk.g * 0.42, renk.b * 0.42)
		for k in adet:
			var o := Vector3(sx * hx, -hy, -hz + (k + 0.5) * ar) - asagi * 0.1
			var son := o + asagi * 0.17
			var ton := 0.82 + 0.3 * fposmod(k * 0.618 + (0.4 if sx > 0.0 else 0.0), 1.0)
			var kc := Color(renk.r * ton, renk.g * ton, renk.b * ton)
			for m in 4:
				var p0 := o + d0[m] * 0.064
				var p1 := o + d1[m] * 0.064
				var s0 := son + d0[m] * 0.064
				var s1 := son + d1[m] * 0.064
				var q := yo[m]
				var ters := (p1 - p0).cross(s1 - p0).dot(q) > 0.0      # Godot: saat yönü ön yüz
				V[k0] = p0
				V[k0 + 1] = s1 if ters else p1
				V[k0 + 2] = p1 if ters else s1
				ters = (s1 - p0).cross(s0 - p0).dot(q) > 0.0
				V[k0 + 3] = p0
				V[k0 + 4] = s0 if ters else s1
				V[k0 + 5] = s1 if ters else s0
				ters = (s0 - son).cross(s1 - son).dot(asagi) > 0.0
				V[k0 + 6] = son
				V[k0 + 7] = s1 if ters else s0
				V[k0 + 8] = s0 if ters else s1
				for h in 9:
					N[k0] = q if h < 6 else asagi
					C[k0] = kc if h < 6 else kk
					U[k0] = T
					k0 += 1
	for sz: float in [-1.0, 1.0]:
		var g := Vector2(2.1, 2.1)
		var a := Vector3(-hx, -hy, sz * hz)
		var b := Vector3(hx, -hy, sz * hz)
		var c := Vector3(0, hy, sz * hz)
		_uc(V, N, U, C, a, b, c, Vector3(0, 0, sz), Vector2(a.x, -a.y) * g, Vector2(b.x, -b.y) * g, Vector2(c.x, -c.y) * g, renk, 0.8)
	# mahya: üst üste binen yarım kiremitler
	var mn := maxi(2, int(size.z / 0.34))
	for k in mn:
		var z0 := -hz + size.z * k / mn - 0.03
		var z1 := -hz + size.z * (k + 1) / mn
		var ton := 0.85 + 0.25 * fposmod(k * 0.618, 1.0)
		for m in 5:
			var a0 := PI * m / 5.0
			var a1 := PI * (m + 1) / 5.0
			var e0 := Vector3(-cos(a0), sin(a0), 0)
			var e1 := Vector3(-cos(a1), sin(a1), 0)
			var q := (e0 + e1).normalized()
			var o := Vector3(0, hy - 0.03, 0)
			_uc(V, N, U, C, o + e0 * 0.12 + Vector3(0, 0, z0), o + e1 * 0.12 + Vector3(0, 0, z0), o + e1 * 0.095 + Vector3(0, 0, z1), q, T, T, T, renk, ton)
			_uc(V, N, U, C, o + e0 * 0.12 + Vector3(0, 0, z0), o + e1 * 0.095 + Vector3(0, 0, z1), o + e0 * 0.095 + Vector3(0, 0, z1), q, T, T, T, renk, ton)
	_uc(V, N, U, C, Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3.DOWN, T, T, T, renk, 0.35)
	_uc(V, N, U, C, Vector3(-hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3.DOWN, T, T, T, renk, 0.35)
	return [V, N, U, C]


static func _uc(V: PackedVector3Array, N: PackedVector3Array, U: PackedVector2Array, C: PackedColorArray,
		a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, renk: Color, k: float) -> void:
	var ters := (b - a).cross(c - a).dot(n) > 0.0      # Godot: saat yönü ön yüz
	V.append(a)
	V.append(c if ters else b)
	V.append(b if ters else c)
	U.append(ua)
	U.append(uc if ters else ub)
	U.append(ub if ters else uc)
	var kc := Color(renk.r * k, renk.g * k, renk.b * k)
	for _i in 3:
		N.append(n)
		C.append(kc)


## Kabartmalı kiremit yüzeyi: her sütun yarım yuvarlak (üç yüz, yumuşak normal), sütun kimi sırada kesilip üst üste biner,
## sütunlar bir iki santim kaymış ve ton ton. (Yüz dümdüzdü: kiremit, düz levhaya basılmış resim gibi duruyordu.)
static func _sira(V: PackedVector3Array, N: PackedVector3Array, U: PackedVector2Array, C: PackedColorArray, r0: Vector3, asagi: Vector3,
		n: Vector3, en: float, L: float, renk: Color, yon: float, kiremit_m: float) -> void:
	var ar := kiremit_m / 8.0
	var sr := kiremit_m / 4.0      # dokunun bir kiremit sırası
	var sut := maxi(1, ceili(en / ar))
	var z := Vector3(0, 0, 1)
	var sol := yon < 0.0
	var fs := PackedFloat64Array()      # üç yüzün dört kenarı: pay, sırt yüksekliği, normal
	var ns := PackedVector3Array()
	for m in 4:
		var f := m / 3.0
		fs.append(sin(PI * f))
		ns.append((n + z * (f * 2.0 - 1.0) * 0.95).normalized())
	var i := V.size()
	var yer := i
	for k in sut:
		var o := fposmod(sin(k * 12.9898 + yon * 4.1 + en * 3.7) * 43758.5, 1.0)
		var o2 := fposmod(o * 57.31, 1.0)
		var za := k * ar
		var zb := minf(za + ar, en)
		var by := 0.040 + 0.014 * o      # sırt yüksekliği
		var t0 := 0.0
		var ilk := true
		while t0 < L - 0.01:
			var say := 2 + int(o2 * 5.0) if not ilk else 1 + int(o * 5.0)
			ilk = false
			o2 = fposmod(o2 * 91.7 + 0.13, 1.0)
			var t1 := minf(t0 + say * sr, L)
			if L - t1 < sr * 0.8:
				t1 = L
			var ton := 0.86 + 0.26 * o2
			var kc := Color(renk.r * ton, renk.g * ton * (0.97 + 0.05 * o), renk.b * ton)
			var binen := t1 < L
			var k1 := 0.022 if binen else 0.008      # parçanın alt ucu kalkık: alttakinin üstüne biner
			var kk := Color(kc.r * 0.35, kc.g * 0.33, kc.b * 0.33)
			var p := r0 + asagi * t0
			var q := r0 + asagi * t1
			var v1 := t1 / kiremit_m
			if i + 36 > yer:
				yer = (i + 36) * 2
				V.resize(yer)
				N.resize(yer)
				U.resize(yer)
				C.resize(yer)
			for m in 3:
				var g0 := lerpf(za, zb, m / 3.0)
				var g1 := lerpf(za, zb, (m + 1) / 3.0)
				var h0 := fs[m] * by
				var h1 := fs[m + 1] * by
				var y0 := z * g0
				var y1 := z * g1
				var n0 := ns[m]
				var n1 := ns[m + 1]
				var a := p + y0 + n * h0
				var b := p + y1 + n * h1
				var c := q + y1 + n * (h1 + k1)
				var d := q + y0 + n * (h0 + k1)
				var ua := Vector2(g0, t0) / kiremit_m
				var ub := Vector2(g1, t0) / kiremit_m
				var uc := Vector2(ub.x, v1)
				var ud := Vector2(ua.x, v1)
				V[i] = a
				N[i] = n0
				U[i] = ua
				V[i + 3] = a
				N[i + 3] = n0
				U[i + 3] = ua
				if sol:      # Godot: saat yönü ön yüz
					V[i + 1] = b
					V[i + 2] = c
					V[i + 4] = c
					V[i + 5] = d
					N[i + 1] = n1
					N[i + 2] = n1
					N[i + 4] = n1
					N[i + 5] = n0
					U[i + 1] = ub
					U[i + 2] = uc
					U[i + 4] = uc
					U[i + 5] = ud
				else:
					V[i + 1] = c
					V[i + 2] = b
					V[i + 4] = d
					V[i + 5] = c
					N[i + 1] = n1
					N[i + 2] = n1
					N[i + 4] = n0
					N[i + 5] = n1
					U[i + 1] = uc
					U[i + 2] = ub
					U[i + 4] = ud
					U[i + 5] = uc
				for h in 6:
					C[i] = kc
					i += 1
				if binen:      # binen ucun koyu kesiti
					var e := q + y1 + n * h1 - asagi * 0.004
					var g := q + y0 + n * h0 - asagi * 0.004
					V[i] = d
					V[i + 3] = d
					if sol:
						V[i + 1] = c
						V[i + 2] = e
						V[i + 4] = e
						V[i + 5] = g
					else:
						V[i + 1] = e
						V[i + 2] = c
						V[i + 4] = g
						V[i + 5] = e
					for h in 6:
						N[i] = asagi
						U[i] = T
						C[i] = kk
						i += 1
			t0 = t1
	V.resize(i)
	N.resize(i)
	U.resize(i)
	C.resize(i)

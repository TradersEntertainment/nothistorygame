extends RefCounted
## ARAZİ 3B: verilen yükseklik işlevinden zengin yamaç ağı (class_name YOK; preload ile).
##   static func ag(yukseklik: Callable(x, z) -> y, alan: Rect2, adim: float, lod: int, renk := Callable(x, z, y, dik) -> Color, ak := akis()) -> ArrayMesh
## · Köşeler işlevin ÜSTÜNDEDİR (konum değişmez). lod 0'da ızgara çizgileri, köşe arasındaki sapma ≤ 0,03 m olana dek kendiliğinden sıklaşır
##   (kırık çizgili kıyı, set dibi); lod arttıkça adım 2^lod büyür, izin verilen sapma 0,03 · 3^lod olur.
## · Dere yatağı ve erozyon oluğu yalnız NORMALDE, köşe renginde ve UV2.x'te (−1 sırt … +1 oluk; zemin3d.gdshader okur) vardır.
##   Oluklar gerçek su akışından çıkar: her noktanın suyu en dik komşuya iner, biriken su yatağı oyar.
## · Ağ köşe ARASINDA işlevden 3 cm'ye dek ayrılır: üstüne konacak her şey (taş, ot, dal, ayak) yuzey() ile yerleştirilir, yoksa ufak parça havada durur.
## · lod > 0 ağın kenarında aşağı inen dar etek vardır: komşu parçayla arada ışık sızmaz.
const SAPMA := 0.03
const VADI := 24.0         # iri vadinin görünen derinliği (m; yalnız normal)
const PAY := 48.0          # akış, parça dışından da su alsın (komşu parçalarda oluk sürsün)


## Su akışı alanı: düzgün ızgarada her noktanın suyu en dik komşuya iner. Komşu parçalar AYNI alanı kullanmalı (arazi() öyle yapar);
## ag'yi parça parça kendin çağırıyorsan bütün alan için bir kez akis() üret, her çağrıya ver: yoksa parça sınırında oluklar kopar.
## İki ölçek: ince oluk (adim'lik ızgara) ve "kaba" vadi (10 m'lik ızgara; karşı yamaçta sırt ve dere yatağı okunsun).
static func akis(yukseklik: Callable, alan: Rect2, adim: float) -> Dictionary:
	var a := _akis(yukseklik, alan, maxf(adim, 2.0), _pur(), 3.2, 90.0, 1)
	a["kaba"] = _akis(yukseklik, alan, 10.0, _pur(1.0 / 150.0, 1204, 2), 9.0, 34.0, 2)
	return a


static func _akis(yukseklik: Callable, alan: Rect2, k: float, g1: FastNoiseLite, guc: float, ust: float, yumusat: int) -> Dictionary:
	var x0 := (floorf((alan.position.x - PAY) / k)) * k
	var z0 := (floorf((alan.position.y - PAY) / k)) * k
	var nx := int(ceil((alan.end.x + PAY - x0) / k)) + 1
	var nz := int(ceil((alan.end.y + PAY - z0) / k)) + 1
	var G := PackedFloat32Array()          # akışın gördüğü yüzey: işlev + pürüz
	G.resize(nx * nz)
	var sira := PackedInt64Array()
	sira.resize(nx * nz)
	for i in nx * nz:
		var x := x0 + (i % nx) * k
		@warning_ignore("integer_division")
		var z := z0 + (i / nx) * k
		G[i] = float(yukseklik.call(x, z)) + g1.get_noise_2d(x, z) * guc
		sira[i] = (int((G[i] + 2000.0) * 1000.0) << 24) | i
	sira.sort()
	var A := PackedFloat32Array()
	A.resize(nx * nz)
	A.fill(1.0)
	var kom: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
	for s in range(nx * nz - 1, -1, -1):
		var i := int(sira[s] & 0xFFFFFF)
		var cx := i % nx
		@warning_ignore("integer_division")
		var cz := i / nx
		var eni := 0.0
		var hed := -1
		for d in kom:
			var xx := cx + d.x
			var zz := cz + d.y
			if xx < 0 or zz < 0 or xx >= nx or zz >= nz:
				continue
			var e := (G[i] - G[zz * nx + xx]) * (1.0 if d.x == 0 or d.y == 0 else 0.70710678)
			if e > eni:
				eni = e
				hed = zz * nx + xx
		if hed >= 0:
			A[hed] += A[i]
	# birikimi 0–1 oyuğa çevir, yumuşat
	var O := PackedFloat32Array()
	O.resize(nx * nz)
	for i in nx * nz:
		O[i] = clampf(log(A[i]) / log(ust), 0.0, 1.0)
	var Y := O
	for t in yumusat:
		O = Y
		Y = O.duplicate()
		for cz in range(1, nz - 1):
			for cx in range(1, nx - 1):
				var i := cz * nx + cx
				Y[i] = O[i] * 0.36 + (O[i - 1] + O[i + 1] + O[i - nx] + O[i + nx]) * 0.12 + (O[i - nx - 1] + O[i - nx + 1] + O[i + nx - 1] + O[i + nx + 1]) * 0.04
	return {"x0": x0, "z0": z0, "k": k, "nx": nx, "nz": nz, "Y": Y}


static func _pur(sik := 1.0 / 60.0, tohum := 1453, kat := 4) -> FastNoiseLite:
	var g := FastNoiseLite.new()
	g.seed = tohum
	g.frequency = sik
	g.fractal_octaves = kat
	return g


## oyuk alanından ikili doğrusal örnek
static func _okur(ak: Dictionary) -> Callable:
	var Y: PackedFloat32Array = ak["Y"]
	var x0: float = ak["x0"]
	var z0: float = ak["z0"]
	var kk: float = ak["k"]
	var nx: int = ak["nx"]
	var nz: int = ak["nz"]
	return func(x: float, z: float) -> float:
		var u := clampf((x - x0) / kk, 0.0, nx - 1.001)
		var v := clampf((z - z0) / kk, 0.0, nz - 1.001)
		var i := int(v) * nx + int(u)
		return lerpf(lerpf(Y[i], Y[i + 1], u - int(u)), lerpf(Y[i + nx], Y[i + nx + 1], u - int(u)), v - int(v))


static func ag(yukseklik: Callable, alan: Rect2, adim: float, lod: int, renk := Callable(), ak := {}) -> ArrayMesh:
	var k := adim * pow(2.0, lod)
	var sap := SAPMA * pow(3.0, lod)
	if ak.is_empty():
		ak = akis(yukseklik, alan, adim)
	var xs := _cizgi(alan.position.x, alan.end.x, k, sap, func(x: float, t: float) -> float: return yukseklik.call(x, lerpf(alan.position.y, alan.end.y, t)))
	var zs := _cizgi(alan.position.y, alan.end.y, k, sap, func(z: float, t: float) -> float: return yukseklik.call(lerpf(alan.position.x, alan.end.x, t), z))
	var g1 := _pur()
	var kk: float = ak["k"]
	var oku := _okur(ak)
	var vadi := _okur(ak["kaba"])
	# --- köşeler
	var ns := xs.size()
	var ms := zs.size()
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	P.resize(ns * ms)
	N.resize(ns * ms)
	C.resize(ns * ms)
	U.resize(ns * ms)
	var G := PackedFloat32Array()      # gerçek eğim (zenginleştirilmemiş): gölgelendirici tepe çizgisini buradan bilir
	G.resize(ns * ms * 3)
	var yes := Color("5a6e3c")
	var kur := Color("8a8050")
	for mz in ms:
		for mx in ns:
			var v := mz * ns + mx
			var x := xs[mx]
			var z := zs[mz]
			var y: float = yukseklik.call(x, z)
			# gerçek eğim: işlevden (küçük adım); ek eğim: oluk derinliği + pürüz
			var gx: float = (yukseklik.call(x + 0.5, z) - yukseklik.call(x - 0.5, z))
			var gz: float = (yukseklik.call(x, z + 0.5) - yukseklik.call(x, z - 0.5))
			var dik := sqrt(gx * gx + gz * gz)
			var gir := smoothstep(0.02, 0.16, dik)          # düz yerde oluk yok
			var ex: float = (-(oku.call(x + kk, z) - oku.call(x - kk, z)) * 3.4 + (g1.get_noise_2d(x + kk, z) - g1.get_noise_2d(x - kk, z)) * 2.56) / (2.0 * kk) * gir
			var ez: float = (-(oku.call(x, z + kk) - oku.call(x, z - kk)) * 3.4 + (g1.get_noise_2d(x, z + kk) - g1.get_noise_2d(x, z - kk)) * 2.56) / (2.0 * kk) * gir
			ex -= (float(vadi.call(x + 8.0, z)) - float(vadi.call(x - 8.0, z))) / 16.0 * VADI * gir
			ez -= (float(vadi.call(x, z + 8.0)) - float(vadi.call(x, z - 8.0))) / 16.0 * VADI * gir
			var ek := Vector2(ex, ez).limit_length(minf(0.85, 0.04 + 2.2 * dik))      # az eğimli ovada yüz güneşten tümüyle dönmesin
			P[v] = Vector3(x, y, z)
			G[v * 3] = gx
			G[v * 3 + 1] = gz
			G[v * 3 + 2] = 1.0
			N[v] = Vector3(-gx - ek.x, 1.0, -gz - ek.y).normalized()
			var oy := clampf((float(oku.call(x, z)) - 0.30) * 1.3 + (float(vadi.call(x, z)) - 0.42) * 1.5, -0.6, 1.0) * smoothstep(0.02, 0.14, dik)
			U[v] = Vector2(oy, 0.0)
			var c: Color = renk.call(x, z, y, dik) if renk.is_valid() else yes.lerp(kur, clampf(0.5 + g1.get_noise_2d(z * 0.7 + 300.0, x * 0.7), 0.0, 1.0) * 0.6)
			# ipucu türünü bozmadan: otlu yerde oluk yeşile, sırt kuruya çalar
			if c.g > c.b * 1.25:
				c = c.lerp(Color(yes.r, yes.g, yes.b, c.a), maxf(oy, 0.0) * 0.45) if c.g >= c.r * 0.92 else c
				c = c.lerp(Color(kur.r, kur.g, kur.b, c.a), maxf(-oy, 0.0) * 0.5) if c.g > c.r else c
			C[v] = c
	var I := PackedInt32Array()
	I.resize((ns - 1) * (ms - 1) * 6)
	var q := 0
	for mz in ms - 1:
		for mx in ns - 1:
			var a := mz * ns + mx
			# köşegen: iki seçenekten işleve yakın olanı
			var orta: float = yukseklik.call((xs[mx] + xs[mx + 1]) * 0.5, (zs[mz] + zs[mz + 1]) * 0.5)
			var k1 := absf((P[a].y + P[a + ns + 1].y) * 0.5 - orta)
			var k2 := absf((P[a + 1].y + P[a + ns].y) * 0.5 - orta)
			var d: Array = [a, a + 1, a + ns + 1, a, a + ns + 1, a + ns] if k1 < k2 else [a, a + 1, a + ns, a + 1, a + ns + 1, a + ns]
			for t: int in d:
				I[q] = t
				q += 1
	if lod > 0:
		var es := P.size()
		_etek(P, N, C, U, I, ns, ms, k * 0.25 + 0.3)
		for v in range(es, P.size()):      # etek köşesi: eğim yok sayılır, bayrak kalır
			G.append_array([0.0, 0.0, 1.0])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = P
	ar[Mesh.ARRAY_NORMAL] = N
	ar[Mesh.ARRAY_COLOR] = C
	ar[Mesh.ARRAY_TEX_UV2] = U
	ar[Mesh.ARRAY_CUSTOM0] = G
	ar[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## a..b çizgileri: k adımla başlar, ara nokta sapması sap'ı aşan aralık ikiye bölünür (en çok 6 kez)
static func _cizgi(a: float, b: float, k: float, sap: float, f: Callable) -> PackedFloat32Array:
	var o := PackedFloat32Array([a])
	var n := maxi(1, int(ceil((b - a) / k - 0.001)))
	for i in n:
		_bol(o, lerpf(a, b, float(i) / n), lerpf(a, b, float(i + 1) / n), sap, f, 6)
	return o


static func _bol(o: PackedFloat32Array, a: float, b: float, sap: float, f: Callable, der: int) -> void:
	var kotu := false
	if der > 0 and b - a > 0.12:
		for s in 24:
			var t := (s + 0.5) / 24.0
			var fa: float = f.call(a, t)
			var fb: float = f.call(b, t)
			for y: float in [0.25, 0.5, 0.75]:
				if absf(lerpf(fa, fb, y) - float(f.call(lerpf(a, b, y), t))) > sap * 0.45:
					kotu = true
					break
			if kotu:
				break
	if kotu:
		var m := (a + b) * 0.5
		_bol(o, a, m, sap, f, der - 1)
		_bol(o, m, b, sap, f, der - 1)
	else:
		o.append(b)


static func _etek(P: PackedVector3Array, N: PackedVector3Array, C: PackedColorArray, U: PackedVector2Array, I: PackedInt32Array, ns: int, ms: int, boy: float) -> void:
	var cev := PackedInt32Array()
	for x in ns: cev.append(x)
	for z in range(1, ms): cev.append(z * ns + ns - 1)
	for x in range(ns - 2, -1, -1): cev.append((ms - 1) * ns + x)
	for z in range(ms - 2, 0, -1): cev.append(z * ns)
	var b := P.size()
	for v in cev:
		P.append(P[v] - Vector3(0, boy, 0))
		N.append(N[v])
		C.append(C[v])
		U.append(U[v])
	var n := cev.size()
	for i in n:
		var j := (i + 1) % n
		for t: int in [cev[i], b + i, cev[j], cev[j], b + i, b + j]:
			I.append(t)


## Büyük alanı parçalara böler; her parça lod 0/1/2'yi görünme uzaklığıyla değiştirir. ilk_lod: oyuncunun hiç yaklaşamadığı yerde (karşı kıyı) 1 ver, kurulum kısalır. Döner: Node3D (çarpışmasız, yalnız görüntü).
static func arazi(yukseklik: Callable, alan: Rect2, mat: Material, adim := 2.0, parca := 96.0, renk := Callable(), uzaklik := [110.0, 280.0], ilk_lod := 0) -> Node3D:
	var kok := Node3D.new()
	var ak := akis(yukseklik, alan, adim)
	var nx := maxi(1, int(round(alan.size.x / parca)))
	var nz := maxi(1, int(round(alan.size.y / parca)))
	var b := Vector2(alan.size.x / nx, alan.size.y / nz)
	for j in nz:
		for i in nx:
			var r := Rect2(alan.position + Vector2(i * b.x, j * b.y), b)
			for l in range(ilk_lod, uzaklik.size() + 1):
				var mi := MeshInstance3D.new()
				mi.mesh = ag(yukseklik, r, adim, l, renk, ak)
				mi.material_override = mat
				mi.visibility_range_begin = 0.0 if l == ilk_lod else float(uzaklik[l - 1])
				mi.visibility_range_end = 0.0 if l == uzaklik.size() else float(uzaklik[l])
				kok.add_child(mi)
	return kok


## ÇİZİLEN ağın yüksekliği: Callable(x, z) -> y. arazi() ile aynı yukseklik, alan, adim, parca, lod verilir. Serpintiye, ota, gölgeye yükseklik işlevi yerine bu geçer.
static func yuzey(yukseklik: Callable, alan: Rect2, adim := 2.0, parca := 96.0, lod := 0) -> Callable:
	var nx := maxi(1, int(round(alan.size.x / parca)))
	var nz := maxi(1, int(round(alan.size.y / parca)))
	var b := Vector2(alan.size.x / nx, alan.size.y / nz)
	var k := adim * pow(2.0, lod)
	var sap := SAPMA * pow(3.0, lod)
	var cizgi := {}      # parça -> [xs, zs]
	var goz := {}        # hücre -> [y00, y10, y01, y11, köşegen]
	return func(x: float, z: float) -> float:
		if x < alan.position.x or z < alan.position.y or x > alan.end.x or z > alan.end.y:
			return yukseklik.call(x, z)
		var i := clampi(int((x - alan.position.x) / b.x), 0, nx - 1)
		var j := clampi(int((z - alan.position.y) / b.y), 0, nz - 1)
		var p := j * nx + i
		if not cizgi.has(p):
			var r := Rect2(alan.position + Vector2(i * b.x, j * b.y), b)
			cizgi[p] = [_cizgi(r.position.x, r.end.x, k, sap, func(u: float, t: float) -> float: return yukseklik.call(u, lerpf(r.position.y, r.end.y, t))),
				_cizgi(r.position.y, r.end.y, k, sap, func(u: float, t: float) -> float: return yukseklik.call(lerpf(r.position.x, r.end.x, t), u))]
		var xs: PackedFloat32Array = cizgi[p][0]
		var zs: PackedFloat32Array = cizgi[p][1]
		var mx := clampi(xs.bsearch(x, false) - 1, 0, xs.size() - 2)
		var mz := clampi(zs.bsearch(z, false) - 1, 0, zs.size() - 2)
		var a := Vector3i(p, mx, mz)
		if not goz.has(a):
			var y: Array = [yukseklik.call(xs[mx], zs[mz]), yukseklik.call(xs[mx + 1], zs[mz]), yukseklik.call(xs[mx], zs[mz + 1]), yukseklik.call(xs[mx + 1], zs[mz + 1])]
			var orta: float = yukseklik.call((xs[mx] + xs[mx + 1]) * 0.5, (zs[mz] + zs[mz + 1]) * 0.5)
			y.append(absf((y[0] + y[3]) * 0.5 - orta) < absf((y[1] + y[2]) * 0.5 - orta))
			goz[a] = y
		var q: Array = goz[a]
		var u := (x - xs[mx]) / (xs[mx + 1] - xs[mx])
		var v := (z - zs[mz]) / (zs[mz + 1] - zs[mz])
		if q[4]:      # köşegen 00–11
			return q[0] + (q[1] - q[0]) * u + (q[3] - q[1]) * v if u > v else q[0] + (q[2] - q[0]) * v + (q[3] - q[2]) * u
		return q[0] + (q[1] - q[0]) * u + (q[2] - q[0]) * v if u + v < 1.0 else q[3] + (q[2] - q[3]) * (1.0 - u) + (q[1] - q[3]) * (1.0 - v)

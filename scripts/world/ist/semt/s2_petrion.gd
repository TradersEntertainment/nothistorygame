extends RefCounted
## S2 ağ biçici: kit evlerinin duvar, kapı, pencere ve çatı dilimlerinden istenen ölçüde ev örer (ortada tek kapı, 7,85 m cephe). Yeni doku ve
## saklanan ağ yok: köşe verisi P4 parçalarından okunur, malzeme kitindir. Petrion caddesi ve Blakhernai kullanır.
##   var o := Or.new(); o.al(kaynak("ev_50_sira"), kutu_min, kutu_max, donusum, {…}); o.ag() -> ArrayMesh
## Kaynak parça bağlı bileşenlerine ayrılır (taş, tuğla, tahta, menteşe); `at` işlevi istenmeyeni (saçak dayağı, perde, saksı) düşürür.
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const PARCA := ["ev_44_sira", "ev_50_sira", "ev_49_firin", "ev_55_sira", "ev_56_sira", "ev_13_sira", "ev_31_dukkan", "ev_9_sira"]
const DERZ := 0.006              # kesilen taşın dikişteki derz payı
const EN := 3.925                # cephe yarı eni

## Zemin kat kaynağı: kapı ortası x, cephe z, yarı en
const ZEMIN := {"ev_44_sira": [-1.0, 5.0, 2.5], "ev_50_sira": [-1.2, 3.5, 3.0], "ev_9_sira": [-0.8, 4.0, 2.0], "ev_13_sira": [-1.0, 4.5, 2.5],
	"ev_49_firin": [-1.2, 3.5, 3.0], "ev_55_sira": [1.0, 3.5, 2.5], "ev_56_sira": [-1.0, 3.5, 2.5], "ev_31_dukkan": [-1.9, 4.5, 3.0]}
## Üst kat: yarı en, üst cephe z, arka z, pencere ortaları
const UST := {"ev_31_dukkan": [3.0, 5.2, -4.5, [-1.5, 1.5]], "ev_55_sira": [2.5, 4.2, -3.5, [-1.25, 1.25]], "ev_44_sira": [2.5, 5.7, -5.0, [-1.25, 1.25]],
	"ev_56_sira": [2.5, 4.2, -3.5, [-1.25, 1.25]]}
## Çatı: yarı en, saçak altı y, ön z, arka z
const CATI := {"ev_55_sira": [2.5, 5.47, 4.2, -3.5], "ev_56_sira": [2.5, 5.47, 4.2, -3.5], "ev_50_sira": [3.0, 3.18, 4.2, -3.5], "ev_49_firin": [3.0, 3.05, 3.5, -3.5],
	"ev_31_dukkan": [3.0, 5.51, 5.2, -4.5], "ev_44_sira": [2.5, 5.52, 5.7, -5.0]}


class Kaynak:
	var V: PackedVector3Array
	var N: PackedVector3Array
	var C: PackedColorArray
	var U: PackedVector2Array
	var U2: PackedVector2Array
	var K: PackedFloat32Array
	var I: PackedInt32Array
	var par: Array = []          # [alt, üst, katman, palet, üçgen başları]


static var _k := {}
static var _ev := {}


static func kaynak(ad: String, kad := 0) -> Kaynak:
	var an := ad if kad == 0 else "%s|%d" % [ad, kad]
	if _k.has(an):
		return _k[an]
	var a := Kit.ag(ad, kad).surface_get_arrays(0)
	var k := Kaynak.new()
	k.V = a[Mesh.ARRAY_VERTEX]
	k.N = a[Mesh.ARRAY_NORMAL]
	k.C = a[Mesh.ARRAY_COLOR]
	k.U = a[Mesh.ARRAY_TEX_UV]
	if a[Mesh.ARRAY_TEX_UV2] != null:
		k.U2 = a[Mesh.ARRAY_TEX_UV2]
	k.K = a[Mesh.ARRAY_CUSTOM0]
	k.I = a[Mesh.ARRAY_INDEX]
	var kay := PackedInt32Array()
	kay.resize(k.V.size())
	var say := {}
	var p := PackedInt32Array()
	for i in k.V.size():
		var q := Vector3i((k.V[i] * 2000.0).round())
		var w: int = say.get(q, -1)
		if w < 0:
			w = say.size()
			say[q] = w
			p.append(w)
		kay[i] = w
	for t in range(0, k.I.size(), 3):
		var kok := PackedInt32Array([kay[k.I[t]], kay[k.I[t + 1]], kay[k.I[t + 2]]])
		for j in 3:
			var x := kok[j]
			while p[x] != x:
				p[x] = p[p[x]]
				x = p[x]
			kok[j] = x
		p[kok[1]] = kok[0]
		var y := kok[2]
		while p[y] != y:
			y = p[y]
		p[y] = kok[0]
	var ob := {}
	for t in range(0, k.I.size(), 3):
		var x := kay[k.I[t]]
		while p[x] != x:
			x = p[x]
		var kd := int(k.K[k.I[t]] + 0.5)
		var g: Array = ob.get(x, [])
		if g.is_empty():
			g = [k.V[k.I[t]], k.V[k.I[t]], kd & 31, (kd >> 5) & 127, PackedInt32Array()]
			ob[x] = g
		for j in 3:
			var v := k.V[k.I[t + j]]
			g[0] = (g[0] as Vector3).min(v)
			g[1] = (g[1] as Vector3).max(v)
		g[4].append(t)
	k.par = ob.values()
	_k[an] = k
	return k


class Or:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var U2 := PackedVector2Array()
	var K := PackedFloat32Array()
	var I := PackedInt32Array()

	## Kaynağın [a, b] kutusundaki dilimi, M dönüşümüyle (ölçek, ayna, dönme). o: at (Callable(alt, ust, kat, pal) -> bool: düşür) ·
	## boya {eski palet: yeni} · bagimsiz (bool: kesme yok, ortası kutuda olan bileşen bütün alınır) · bük (Callable(Vector3) -> Transform3D: son konum)
	func al(k: Kaynak, a: Vector3, b: Vector3, M: Transform3D, o := {}) -> void:
		var at: Callable = o.get("at", Callable())
		var boya: Dictionary = o.get("boya", {})
		var butun := bool(o.get("butun", false))
		var ters := M.basis.determinant() < 0.0
		var nb := M.basis.inverse().transposed()
		var eslem := PackedInt32Array()
		eslem.resize(k.V.size())
		for q: Array in o.get("par", k.par):
			var lo: Vector3 = q[0]
			var hi: Vector3 = q[1]
			var kat: int = q[2]
			var a2 := a
			var b2 := b
			if kat < 7:
				a2.x += DERZ
				b2.x -= DERZ
			if hi.x < a2.x or lo.x > b2.x or hi.y < a2.y or lo.y > b2.y or hi.z < a2.z or lo.z > b2.z:
				continue
			if at.is_valid() and at.call(lo, hi, kat, q[3]):
				continue
			var ek := float((int(boya[q[3]]) - int(q[3])) << 5) if boya.has(q[3]) else 0.0
			var ic := lo.x >= a2.x and lo.y >= a2.y and lo.z >= a2.z and hi.x <= b2.x and hi.y <= b2.y and hi.z <= b2.z
			if butun and not ic:
				var or_ := (lo + hi) * 0.5
				if or_.x < a.x or or_.y < a.y or or_.z < a.z or or_.x > b.x or or_.y > b.y or or_.z > b.z:
					continue
				ic = true
			for t: int in q[4]:
				var i0 := k.I[t]
				var i1 := k.I[t + 1]
				var i2 := k.I[t + 2]
				if ters:
					var g := i1
					i1 = i2
					i2 = g
				if ic:
					for i: int in [i0, i1, i2]:
						var e := eslem[i]
						if e == 0:
							e = _nokta(M * k.V[i], nb * k.N[i], k.C[i], k.U[i], k.U2[i] if not k.U2.is_empty() else Vector2.ZERO, k.K[i] + ek) + 1
							eslem[i] = e
						I.append(e - 1)
				else:
					_kes(k, i0, i1, i2, a2, b2, M, nb, ek)

	## Kırık tepeli dilim. M eksene koşut (olc), D son dönüşüm; tepe(x) → M uzayında y. Küçük bileşen (taş, tuğla) ortası tepeyi aşarsa düşer,
	## büyük bileşen (harç yüzü, silme) `adim` enli şeritlerle kesilir
	func yikik(k: Kaynak, a: Vector3, b: Vector3, M: Transform3D, D: Transform3D, tepe: Callable, adim := 0.4, o := {}) -> void:
		var at0: Callable = o.get("at", Callable())
		var pay := Vector3(float(o.get("dis", 0.0)), 0, 0)              # komşu dilime geçen diş taşları kesilmez
		var n := maxi(1, roundi((b.x - a.x) * absf(M.basis.x.x) / adim))
		var Y := PackedFloat32Array()                                   # şerit tepeleri, kaynağın yerelinde
		var az := INF
		var cok := -INF
		for i in n:
			var y := (float(tepe.call((M * Vector3(lerpf(a.x, b.x, (i + 0.5) / n), 0, 0)).x)) - M.origin.y) / M.basis.y.y
			Y.append(y)
			az = minf(az, y)
			cok = maxf(cok, y)
		if cok <= a.y + 0.02:
			return                                                      # dilim bütünüyle tepenin üstünde
		var iri: Array = []
		var ufak: Array = []
		for q: Array in k.par:
			var lo: Vector3 = q[0]
			var hi: Vector3 = q[1]
			if at0.is_valid() and at0.call(lo, hi, q[2], q[3]):
				continue
			if hi.x - lo.x > 1.3 or hi.y - lo.y > 1.3:
				iri.append(q)
			else:
				var c := M * ((lo + hi) * 0.5)
				if az >= b.y or c.y <= float(tepe.call(c.x)):
					ufak.append(q)
		var DM := D * M
		var o2 := o.duplicate()
		o2.erase("at")
		o2["par"] = ufak
		al(k, a - pay, b + pay, DM, o2)
		o2["par"] = iri
		if az >= b.y:                                                   # tepe bu dilimin üstünde: şeride bölünmez
			al(k, a - Vector3(DERZ, 0, 0), b + Vector3(DERZ, 0, 0), DM, o2)
			return
		for i in n:
			if Y[i] > a.y + 0.02:
				al(k, Vector3(lerpf(a.x, b.x, float(i) / n) - DERZ, a.y, a.z), Vector3(lerpf(a.x, b.x, float(i + 1) / n) + DERZ, minf(b.y, Y[i]), b.z), DM, o2)

	## İs ve yosun: her köşenin paleti ve nemi yerine göre yeniden yazılır. f(konum) → is payı 0–1 (0,3 altı değişmez); nem(konum) → 0–1
	## alt: bu kotun altındaki köşelere bakılmaz
	func boya_yer(bas: int, f := Callable(), nem := Callable(), alt := -INF) -> void:
		for i in range(bas, V.size()):
			if V[i].y < alt:
				continue
			var q := int(K[i] + 0.5)
			if f.is_valid():
				var s := float(f.call(V[i]))
				if s > 0.3:
					var yeni := 16 if s < 0.5 else (43 if s < 0.8 else 34)
					q = (q & ~(127 << 5)) | (yeni << 5)
					C[i].b = maxf(C[i].b, minf(1.0, s * 0.7))
			if nem.is_valid():
				q = (q & ~(63 << 12)) | (maxi((q >> 12) & 63, clampi(int(63.0 * float(nem.call(V[i]))), 0, 63)) << 12)
			K[i] = float(q)

	func _nokta(p: Vector3, n: Vector3, c: Color, u: Vector2, u2: Vector2, kd: float) -> int:
		V.append(p)
		N.append(n.normalized())
		C.append(c)
		U.append(u)
		U2.append(u2)
		K.append(kd)
		return V.size() - 1

	func _kes(k: Kaynak, i0: int, i1: int, i2: int, a: Vector3, b: Vector3, M: Transform3D, nb: Basis, ek: float) -> void:
		var A := k.V[i0]
		var B := k.V[i1]
		var D := k.V[i2]
		var lo := A.min(B).min(D)
		var hi := A.max(B).max(D)
		if hi.x <= a.x or hi.y <= a.y or hi.z <= a.z or lo.x >= b.x or lo.y >= b.y or lo.z >= b.z:
			if not (hi.x >= a.x and hi.y >= a.y and hi.z >= a.z and lo.x <= b.x and lo.y <= b.y and lo.z <= b.z):
				return
		if lo.x >= a.x and lo.y >= a.y and lo.z >= a.z and hi.x <= b.x and hi.y <= b.y and hi.z <= b.z:      # kesilmeyen üçgen
			for i: int in [i0, i1, i2]:
				_nokta(M * k.V[i], nb * k.N[i], k.C[i], k.U[i], k.U2[i] if not k.U2.is_empty() else Vector2.ZERO, k.K[i] + ek)
				I.append(V.size() - 1)
			return
		var P: Array[Vector3] = [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
		for e in 3:
			for yan in 2:
				if (lo[e] >= a[e]) if yan == 0 else (hi[e] <= b[e]):
					continue
				var Q: Array[Vector3] = []
				for j in P.size():
					var w0 := P[j]
					var w1 := P[(j + 1) % P.size()]
					var d0 := A[e] * w0.x + B[e] * w0.y + D[e] * w0.z
					var d1 := A[e] * w1.x + B[e] * w1.y + D[e] * w1.z
					d0 = d0 - a[e] if yan == 0 else b[e] - d0
					d1 = d1 - a[e] if yan == 0 else b[e] - d1
					if d0 >= 0.0:
						Q.append(w0)
					if (d0 > 0.0 and d1 < 0.0) or (d0 < 0.0 and d1 > 0.0):
						Q.append(w0.lerp(w1, d0 / (d0 - d1)))
				P = Q
				if P.size() < 3:
					return
		var bas := V.size()
		for w in P:
			_nokta(M * (A * w.x + B * w.y + D * w.z), nb * (k.N[i0] * w.x + k.N[i1] * w.y + k.N[i2] * w.z), k.C[i0] * w.x + k.C[i1] * w.y + k.C[i2] * w.z,
				k.U[i0] * w.x + k.U[i1] * w.y + k.U[i2] * w.z, k.U2[i0] * w.x + k.U2[i1] * w.y + k.U2[i2] * w.z if not k.U2.is_empty() else Vector2.ZERO, k.K[i0] + ek)
		for j in range(1, P.size() - 1):
			I.append_array([bas, bas + j, bas + j + 1])

	func ag() -> ArrayMesh:
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = V
		d[Mesh.ARRAY_NORMAL] = N
		d[Mesh.ARRAY_COLOR] = C
		d[Mesh.ARRAY_TEX_UV] = U
		d[Mesh.ARRAY_TEX_UV2] = U2
		d[Mesh.ARRAY_CUSTOM0] = K
		d[Mesh.ARRAY_INDEX] = I
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, Kit.ag("ev_50_sira", 0).surface_get_material(0))
		return m


## Ölçek + öteleme: kaynak [x0…] noktası hedef [X0…] noktasına
static func olc(s: Vector3, kay0: Vector3, hed0: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3(s.x, 0, 0), Vector3(0, s.y, 0), Vector3(0, 0, s.z)), hed0 - kay0 * s)


# ---------------------------------------------------------------- cephe dilimleri (yerel: x cephe boyunca, ortası 0; z 0 cephe düzlemi, +z sokak)

const KY := 0.92                 # kapı diliminin yarı eni (söve ve kemer içinde)
const KS := 1.08                 # kapının en ölçeği


static func _dayak(f: float) -> Callable:          # saçak dayağı, kiriş ucu, tente, tezgâh: cepheden taşan
	return func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool:
		if kat == 12 and hi.y - lo.y > 1.5:           # duvar boyu sıva: saçak altına da döner, dilim zaten keser
			return false
		return hi.z > f + 0.2 or (hi.x - lo.x > 1.6 and hi.y - lo.y < 0.07 and kat != 15 and lo.y > 1.0) or (kat == 15 and lo.y > 1.0 and hi.z > f + 0.02) or (kat in [6, 18, 22] and hi.z > f + 0.05) or (kat < 5 and hi.z > f + 0.06 and lo.y > 1.9)


## Kapı kanadının tahtaları, menteşesi ve halkası
static func _kanat_mi(f: float, lo: Vector3, hi: Vector3, kat: int) -> bool:
	return kat in [14, 21] and hi.y < 1.93 and hi.z < f - 0.1 and lo.z > f - 0.32 and hi.y - lo.y < 1.9 and lo.y > 0.06


## Zemin katın kapı dilimi; kanat ayrı ağa (kn) gider
static func kapi(o: Or, kn: Or, ad: String, H := 3.0, boya := {}, dboya := {}) -> void:
	var g: Array = ZEMIN[ad]
	var f: float = g[1]
	var k := kaynak(ad)
	var a := Vector3(g[0] - KY, -0.1, f - 0.7)
	var b := Vector3(g[0] + KY, 3.04, f + 0.25)
	var M := olc(Vector3(KS, H / 3.0, 1), Vector3(g[0], 0, f), Vector3.ZERO)
	var d := _dayak(f)
	o.al(k, a, b, M, {"boya": dboya, "at": func(lo: Vector3, hi: Vector3, kat: int, p: int) -> bool: return d.call(lo, hi, kat, p) or _kanat_mi(f, lo, hi, kat)})
	if kn != null:
		kn.al(k, a, b, M, {"butun": true, "boya": boya, "at": func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool: return not _kanat_mi(f, lo, hi, kat)})


static func _pencere_ici(cx: float, y0: float, f: float) -> Callable:     # kepenk, perde, saksı, çerçeve: yerine kapalı kepenk gelir
	return func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool:
		var c := (lo + hi) * 0.5
		return absf(c.x - cx) < 0.72 and lo.y > y0 - 0.12 and hi.y < y0 + 1.5 and lo.z > f - 0.19 and (kat in [14, 21, 22, 18] or (kat == 15 and hi.x - lo.x < 0.7 and hi.y - lo.y < 0.8 and hi.z < f + 0.01) or (kat == 6 and hi.z > f + 0.05))


## Kapalı kepenk: ev_31'in kapalı kanadı iki yana. x, y: pencere açıklığının ortası ve dibi; sx, sy ölçek; dz cephe; pal boya (0 = olduğu gibi)
static func kepenk(o: Or, x: float, y: float, sx: float, sy: float, dz: float, pal := 0, eksik := 0) -> void:
	var k := kaynak("ev_31_dukkan")
	var at := func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool: return not (kat in [14, 21] and lo.z > 5.14 and hi.z < 5.22)
	for yan: float in [1.0, -1.0]:
		if (eksik == 1 and yan < 0.0):
			continue
		var M := olc(Vector3(yan * sx * 0.9, sy, 1.0), Vector3(-1.5 + 0.045, 3.84, 5.2), Vector3(x, y, dz + 0.012 * yan * 0.4))
		o.al(k, Vector3(-1.85, 3.86, 5.1), Vector3(-1.44, 5.2, 5.22), M, {"butun": true, "at": at, "boya": {30: pal} if pal > 0 else {}})


## Kırık kepenk: tek menteşeden sarkan kanat
static func kepenk_sarkik(o: Or, x: float, y: float, sx: float, sy: float, dz: float, pal := 0) -> void:
	var k := kaynak("ev_31_dukkan")
	var at := func(lo: Vector3, hi: Vector3, kat: int, _p: int) -> bool: return not (kat in [14, 21] and lo.z > 5.14 and hi.z < 5.22)
	var d := Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-19.0)) * Basis(Vector3.UP, deg_to_rad(38.0)), Vector3(x + 0.33 * sx, y + 1.0 * sy, dz + 0.03))
	o.al(k, Vector3(-1.85, 3.86, 5.1), Vector3(-1.44, 5.2, 5.22), d * olc(Vector3(-sx, sy, 1.0), Vector3(-1.79, 4.84, 5.2), Vector3.ZERO), {"butun": true, "at": at, "boya": {30: pal} if pal > 0 else {}})


## Zemin katın kanadı: kapı kenarından ev köşesine. yan +1 sağ (x > 0), −1 sol. Pencere varsa kapalı kepenkli
static func kanat(o: Or, ad: String, yan: float, H := 3.0, pal := 0, boya := {}, ic := KY * KS) -> void:
	var g: Array = ZEMIN[ad]
	var f: float = g[1]
	var ks := -signf(float(g[0]))                    # kaynakta kanat kapının hangi yanında
	var x0: float = g[0] + ks * KY
	var x1: float = ks * float(g[2])
	var s := (EN - ic) / absf(x1 - x0)
	var M := olc(Vector3(s * ks * yan, H / 3.0, 1), Vector3(x0, 0, f), Vector3(ic * yan, 0, 0))
	var a := Vector3(minf(x0, x1 + ks * 0.1), -0.1, f - 0.7)
	var b := Vector3(maxf(x0, x1 + ks * 0.1), 3.04, f + 0.25)
	var d := _dayak(f)
	var w := {"ev_50_sira": 1.5, "ev_9_sira": 1.0, "ev_13_sira": 1.25, "ev_49_firin": 1.5}
	var p := _pencere_ici(float(w[ad]), 1.39, f) if w.has(ad) else Callable()
	o.al(kaynak(ad), a, b, M, {"boya": boya, "at": func(lo: Vector3, hi: Vector3, kat: int, pl: int) -> bool: return d.call(lo, hi, kat, pl) or (p.is_valid() and p.call(lo, hi, kat, pl))})
	if w.has(ad):
		var q := M * Vector3(float(w[ad]), 1.39, f)
		kepenk(o, q.x, q.y, s, H / 3.0, 0.0, pal)


## Üst kat: y 3 → saçak H; cumba (m): üst katın sokağa taşması (0 = düz cephe). kirik: soldaki pencerenin kepengi sarkık
static func ust(o: Or, ad: String, H: float, cumba := 0.0, pal := 0, kirik := false, boya := {}) -> void:
	var g: Array = UST[ad]
	var k := kaynak(ad)
	var f: float = g[1]
	var sx := EN / float(g[0])
	var sy := (H - 3.0) / 2.5
	var X := float(g[0]) + 0.1
	var ic: Array = (g[3] as Array).map(func(cx: float) -> Callable: return _pencere_ici(cx, 3.84, f))
	var M := olc(Vector3(sx, sy, 1), Vector3(0, 3.0, f), Vector3(0, 3.0, cumba))
	o.al(k, Vector3(-X, 2.985, f - 0.6), Vector3(X, 5.5, f + 0.3), M, {"boya": boya, "at": func(lo: Vector3, hi: Vector3, kat: int, pl: int) -> bool:
		return hi.y < 3.03 or ic.any(func(c: Callable) -> bool: return c.call(lo, hi, kat, pl))})
	var sz := (7.0 + cumba - 0.6) / (f - 0.6 - float(g[2]))
	o.al(k, Vector3(-X, 2.985, float(g[2]) - 0.1), Vector3(X, 5.5, f - 0.6), olc(Vector3(sx, sy, sz), Vector3(0, 3.0, float(g[2])), Vector3(0, 3.0, -7.0)), {"boya": boya, "at": func(_lo: Vector3, hi: Vector3, _kat: int, _pl: int) -> bool: return hi.y < 3.05})
	for i in 2:
		var q := M * Vector3(float(g[3][i]), 3.84, f)
		if kirik and i == 1:
			kepenk(o, q.x, q.y, sx, sy, cumba, pal, 1)
			kepenk_sarkik(o, q.x, q.y, sx, sy, cumba, pal)
		else:
			kepenk(o, q.x, q.y, sx, sy, cumba, pal)
	if cumba > 0.05:                                  # taşan katın dayakları, kiriş uçları, tavan tahtası
		o.al(k, Vector3(-X, 2.0, f - 0.76), Vector3(X, 3.02, f + 0.12), olc(Vector3(sx, 1, cumba / 0.7), Vector3(0, 0, f - 0.7), Vector3.ZERO),
			{"butun": true, "at": func(lo: Vector3, hi: Vector3, kat: int, _pl: int) -> bool: return not (kat in [14, 15] or (kat < 5 and hi.z > f - 0.63)) or hi.z < f - 0.62 or lo.z < f - 0.8 or lo.y < 2.1 or (hi.x - lo.x > 1.5 and lo.y < 2.8) or (kat >= 14 and hi.y < 2.6)})


## Zemin katın yan ve arka duvarı
static func yanlar(o: Or, ad: String, H := 3.0) -> void:
	var g: Array = ZEMIN[ad]
	var X := float(g[2]) + 0.1
	var sz := 6.4 / (2.0 * float(g[1]) - 0.6)
	o.al(kaynak(ad), Vector3(-X, -0.1, -float(g[1]) - 0.1), Vector3(X, 3.0, float(g[1]) - 0.6), olc(Vector3(EN / float(g[2]), H / 3.0, sz), Vector3(0, 0, -float(g[1])), Vector3(0, 0, -7.0)))


static func cati(o: Or, ad: String, H: float, cumba := 0.0) -> void:
	var g: Array = CATI[ad]
	var X := float(g[0]) + 0.1
	o.al(kaynak(ad), Vector3(-X, float(g[1]), -9), Vector3(X, 9.5, 9), olc(Vector3(EN / float(g[0]), 1.0, (7.0 + cumba) / (float(g[2]) - float(g[3]))), Vector3(0, float(g[1]), float(g[3])), Vector3(0, H, -7.0)))


## Düz taş-tuğla duvar parçası (ev_31 üst katının pencere arası): [X0, X1] × [Y0, Y1] (3…H), cephe z
static func duz(o: Or, X0: float, X1: float, Y0: float, Y1: float, H: float, z := 0.0) -> void:
	var sy := (H - 3.0) / 2.5
	var n := maxi(1, ceili((X1 - X0) / 2.35))
	var w := (X1 - X0) / n
	for i in n:
		var wk := w / 1.3
		var x0 := -0.88 + (1.78 - wk) * (0.5 if n == 1 else float(i) / (n - 1))
		o.al(kaynak("ev_31_dukkan"), Vector3(x0, 3.18 if Y0 < 3.2 else 3.0 + (Y0 - 3.0) / sy, 5.0), Vector3(x0 + wk, 3.0 + (Y1 - 3.0) / sy, 5.4), olc(Vector3(1.3, sy, 1), Vector3(x0, 3.0, 5.2), Vector3(X0 + i * w, 3.0, z)),
			{"at": func(lo: Vector3, _hi: Vector3, kat: int, _p: int) -> bool: return kat in [14, 21, 22] or lo.y < 3.1 and kat == 15})


## Ahşap kiriş ya da dikme: ev_44'ün dikmesi (0,15 × 2,36 × 0,08) istenen kutuya. yatay: boy x yönünde
static func kiris(o: Or, a: Vector3, b: Vector3, yatay := false) -> void:
	var k := kaynak("ev_44_sira")
	var lo := Vector3(-1.86, 3.16, 5.66)
	var bo := Vector3(0.15, 2.36, 0.09)
	var d := b - a
	var M: Transform3D
	if yatay:
		M = Transform3D(Basis(Vector3(0, d.y / bo.x, 0), Vector3(d.x / bo.y, 0, 0), Vector3(0, 0, -d.z / bo.z)), Vector3.ZERO)
		M.origin = Vector3(a.x, a.y, b.z) - M.basis * lo
	else:
		M = olc(d / bo, lo, a)
	o.al(k, lo - Vector3.ONE * 0.03, lo + bo + Vector3.ONE * 0.03, M, {"butun": true, "at": func(l: Vector3, h: Vector3, kat: int, _p: int) -> bool: return kat != 15 or h.y - l.y < 2.0})


## Doğrultusu serbest kiriş (yanık hatıl, sırık, sehpa ayağı): P'den Q'ya, kesiti kal × kal
static func cubuk(o: Or, P: Vector3, Q: Vector3, kal := 0.14, pal := 0) -> void:
	var k := kaynak("ev_44_sira")
	var lo := Vector3(-1.86, 3.16, 5.66)
	var bo := Vector3(0.15, 2.36, 0.09)
	var Y := (Q - P).normalized()
	var X := (Vector3.UP.cross(Y) if absf(Y.y) < 0.9 else Vector3.RIGHT.cross(Y)).normalized()
	var M := Transform3D(Basis(X * kal / bo.x, Y * P.distance_to(Q) / bo.y, X.cross(Y) * kal / bo.z), Vector3.ZERO)
	M.origin = P - M.basis * (lo + Vector3(bo.x * 0.5, 0, bo.z * 0.5))
	o.al(k, lo - Vector3.ONE * 0.03, lo + bo + Vector3.ONE * 0.03, M, {"butun": true, "boya": {0: pal} if pal > 0 else {}, "at": func(l: Vector3, h: Vector3, kat: int, _p: int) -> bool: return kat != 15 or h.y - l.y < 2.0})


## Tahta kaplama (kapı tahtaları): M düzleminde en × boy (x en, y boy), sıra sıra
static func tahta(o: Or, M: Transform3D, en: float, boy: float, pal := 20) -> void:
	var k := kaynak("ev_44_sira")
	var n := maxi(1, roundi(en / 1.1))
	var m := maxi(1, roundi(boy / 2.4))
	for i in n:
		for j in m:
			o.al(k, Vector3(-1.56, 0.1, 4.785), Vector3(-0.44, 1.9, 4.8), M * olc(Vector3(en / n / 1.08, boy / m / 1.77, 1), Vector3(-1.54, 0.11, 4.79), Vector3(en * i / n, boy * j / m, 0)),
				{"butun": true, "boya": {20: pal}, "at": func(_l: Vector3, h: Vector3, kat: int, p: int) -> bool: return kat != 14 or p != 20 or h.y < 1.8})


## Düz sıva yüzü (ev_56 zemin katının temiz yeri)
static func siva(o: Or, M: Transform3D, en: float, boy: float, pal := 5) -> void:
	var k := kaynak("ev_56_sira")
	var n := maxi(1, roundi(en / 2.6))
	for i in n:
		o.al(k, Vector3(0.05, 1.75, 3.4), Vector3(2.25, 2.95, 3.52), M * olc(Vector3(en / n / 2.2, boy / 1.2, 1), Vector3(0.05, 1.75, 3.5), Vector3(en * i / n, 0, 0)),
			{"boya": {5: pal}, "at": func(_l: Vector3, _h: Vector3, kat: int, _p: int) -> bool: return kat != 12})


# ---------------------------------------------------------------- evler

## Bütün ev. t: {kapi, sag, sol (zemin kaynakları), ust ("" = düz damlı tek kat), cati, H (saçak), cumba, siva (palet), pal (kepenk), kpal (kapı boyası), kirik, mavi (kapı dilimi boş: esya_kapi_mavi)}
## Dönen: [ev ağı, kapı kanadı ağı ya da null]
static func ev(t: Dictionary) -> Array:
	var ad := JSON.stringify(t)
	if _ev.has(ad):
		return _ev[ad]
	var o := Or.new()
	var kn := Or.new()
	var tek := String(t.get("ust", "")) == ""
	var hz := 3.2 if tek else 3.0
	var sv := {}                                      # sıva boyası: kaynakların sıvaları tek renge
	if t.has("siva"):
		for e: int in [4, 5, 6, 7, 9, 10, 11]:
			sv[e] = int(t["siva"])
	if t.get("mavi", false):
		_mavi(o, hz)
	else:
		kapi(o, kn, t["kapi"], hz, {20: int(t["kpal"]), 19: int(t["kpal"]), 18: int(t["kpal"])} if t.has("kpal") else {}, sv)
	kanat(o, t["sag"], 1.0, hz, int(t.get("pal", 0)), sv)
	kanat(o, t["sol"], -1.0, hz, int(t.get("pal", 0)), sv)
	yanlar(o, t["sag"], hz)
	if not tek:
		var H := float(t.get("H", 6.0))
		ust(o, t["ust"], H, float(t.get("cumba", 0.0)), int(t.get("pal", 0)), bool(t.get("kirik", false)), sv)
		cati(o, t["cati"], H, float(t.get("cumba", 0.0)))
	_ev[ad] = [o.ag(), kn.ag() if not kn.V.is_empty() else null]
	return _ev[ad]


## Mavi kapının (1,74 m) iki yanı ve arkası: ince duvar dolgusu ev_44'ün kapısız yanından
static func _mavi(o: Or, H: float) -> void:
	var k := kaynak("ev_44_sira")
	for yan: float in [1.0, -1.0]:
		var w := KY * KS - 0.84
		o.al(k, Vector3(0.15, -0.1, 4.9), Vector3(0.15 + w, 3.04, 5.1), olc(Vector3(yan, H / 3.0, 1), Vector3(0.15, 0, 5.0), Vector3(yan * 0.84, 0, 0)), {"at": _dayak(5.0)})


## Yanacak ev: zemin kat bütün; üst katta cumba ağzı (yerel x −2,7…−0,5; y 3…5,6) ve pencere (x 1,5…2,5; y 3,5…4,7) açık, içi sıvalı oda
static func yanan_ev(t: Dictionary) -> Array:
	var o := Or.new()
	var kn := Or.new()
	kapi(o, kn, t["kapi"])
	kanat(o, t["sag"], 1.0, 3.0, int(t.get("pal", 0)))
	kanat(o, t["sol"], -1.0, 3.0, int(t.get("pal", 0)))
	yanlar(o, t["sag"])
	var H := 6.2
	for q: Array in [[-EN, -2.7, 3.0, H], [-0.5, 1.5, 3.0, H], [2.5, EN, 3.0, H], [1.5, 2.5, 3.0, 3.5], [1.5, 2.5, 4.7, H], [-2.7, -0.5, 5.6, H]]:
		duz(o, q[0], q[1], q[2], q[3], H)
	kiris(o, Vector3(-EN, 2.98, -0.1), Vector3(EN, 3.16, 0.05), true)
	for q: Array in [[Vector3(-2.72, 3.0, -0.24), Vector3(-2.58, 5.6, 0.03), false], [Vector3(-0.62, 3.0, -0.24), Vector3(-0.48, 5.6, 0.03), false], [Vector3(-2.8, 5.5, -0.24), Vector3(-0.4, 5.68, 0.05), true],
			[Vector3(1.46, 3.44, -0.24), Vector3(1.58, 4.76, 0.04), false], [Vector3(2.42, 3.44, -0.24), Vector3(2.54, 4.76, 0.04), false], [Vector3(1.36, 4.66, -0.24), Vector3(2.64, 4.8, 0.06), true], [Vector3(1.36, 3.4, -0.24), Vector3(2.64, 3.52, 0.1), true]]:
		kiris(o, q[0], q[1], q[2])
	# oda: üç duvar, tavan, döşeme; ön duvarın iç yüzü
	var y := 3.02
	var hi := 6.05 - y
	siva(o, Transform3D(Basis.IDENTITY, Vector3(-3.72, y, -6.78)), 7.44, hi)
	siva(o, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.72, y, -0.2)), 6.6, hi)
	siva(o, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.72, y, -6.8)), 6.6, hi)
	for q: Array in [[-3.72, -2.7, 0.0, hi], [-0.5, 1.5, 0.0, hi], [2.5, 3.72, 0.0, hi], [1.5, 2.5, 0.0, 0.48], [1.5, 2.5, 1.68, hi], [-2.7, -0.5, 2.6, hi]]:
		siva(o, Transform3D(Basis(Vector3.UP, PI), Vector3(q[1], y + q[2], -0.21)), q[1] - q[0], q[3] - q[2])
	tahta(o, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(-3.72, y, 0.0)), 7.44, 6.8, 19)
	tahta(o, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(-3.72, y + hi, -6.8)), 7.44, 6.6, 19)
	for i in 4:
		kiris(o, Vector3(-3.72, y + hi - 0.2, -6.3 + i * 1.8), Vector3(3.72, y + hi - 0.01, -6.12 + i * 1.8), true)
	# üst katın yan duvarları ve çatı
	var g: Array = UST["ev_31_dukkan"]
	o.al(kaynak("ev_31_dukkan"), Vector3(-3.1, 2.985, -4.6), Vector3(3.1, 5.5, 4.6), olc(Vector3(EN / 3.0, (H - 3.0) / 2.5, 6.4 / 9.1), Vector3(0, 3.0, float(g[2])), Vector3(0, 3.0, -7.0)), {"at": func(_lo: Vector3, h: Vector3, _k: int, _p: int) -> bool: return h.y < 3.05})
	cati(o, t["cati"], H)
	return [o.ag(), kn.ag()]


# ---------------------------------------------------------------- moloz bloğu, düğüm

## Devrilmiş duvar parçası: kutu ölçüsünde, dört yüzü taş örgü (kiyi_dip31), üstü kırık sıra. Yerel orta 0
static func blok(boy: Vector3, tohum: int) -> ArrayMesh:
	var o := Or.new()
	var k := kaynak("kiyi_dip31_a")
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	for q: Array in [[0.0, boy.x, boy.z], [90.0, boy.z, boy.x], [180.0, boy.x, boy.z], [270.0, boy.z, boy.x]]:
		var w: float = minf(q[1], 2.9)
		var x0 := r.randf_range(-1.5, 1.5 - w)
		var y0 := r.randf_range(0.0, 3.0 - boy.y)
		o.al(k, Vector3(x0, y0, -0.2), Vector3(x0 + w, y0 + boy.y, 0.2), Transform3D(Basis(Vector3.UP, deg_to_rad(q[0])), Vector3.ZERO) * olc(Vector3(q[1] / w, 1, 1), Vector3(x0 + w * 0.5, y0 + boy.y * 0.5, 0), Vector3(0, 0, float(q[2]) * 0.5)))
	var ust_ := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, boy.y * 0.5, 0))
	var x1 := r.randf_range(-1.5, 1.5 - boy.x)
	o.al(k, Vector3(x1, 0.4, -0.2), Vector3(x1 + boy.x, 0.4 + boy.z, 0.2), ust_ * olc(Vector3.ONE, Vector3(x1 + boy.x * 0.5, 0.4 + boy.z * 0.5, 0), Vector3.ZERO))
	return o.ag()


static func dugum(ebeveyn: Node3D, m: Mesh, xf: Transform3D, ad: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.transform = xf
	for a: String in ["no_walk", "no_bake", "birlik_yok"]:
		mi.set_meta(a, true)
	ebeveyn.add_child(mi)
	return mi

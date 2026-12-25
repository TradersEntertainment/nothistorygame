extends RefCounted
## YOL AĞINI PİŞİRİR (araç; oyun çalışırken çağrılmaz). Girdi: tests/_cevre/acik_yol_ham.gd'nin oyundan döktüğü ham veri (arazi, su,
## şehir planı, kapılar, siper geçitleri, çadırlar, ordugâh planı). Surun dışında hazır yol verisi yok: patikalar, bu verinin
## üstünde en az zahmetli yollar aranıp üst üste binenler birleştirilerek bulunur (insanın ayağıyla açtığı yol gibi).
## ARAYÜZ: eski(ham) → yol_agi.kur verisi (bütün eski dünya) · v2_dis(ham) → İstanbul v2'nin sur dışı, su ve kapı kısmı
##   ("bag": şehir sokaklarına çalışırken bağlanacak kapı içi noktaları; yol_kaynak.gd birleştirir)
## Koşu: D:/oyun_gecici/mini_yol/pisir.gd → yol_veri_eski.res, yol_veri_v2.res

const AG := preload("yol_agi.gd")

const ACIK := 0
const KATI := 1


# ---------------------------------------------------------------- ızgara boyama

static func _hz(iz: Dictionary, q: Vector2) -> Vector2i:
	return Vector2i(floori((q.x - float(iz["x0"])) / float(iz["g"])), floori((q.y - float(iz["z0"])) / float(iz["g"])))


static func _or(iz: Dictionary, c: Vector2i) -> Vector2:
	return Vector2(float(iz["x0"]) + (c.x + 0.5) * float(iz["g"]), float(iz["z0"]) + (c.y + 0.5) * float(iz["g"]))


static func _ic(iz: Dictionary, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < int(iz["nx"]) and c.y < int(iz["nz"])


# ---------------------------------------------------------------- patika ağı

## iz ızgarasında (kati: geçilmez, ag: zahmet ≥ 1) uclar'ı bağlayan patikalar. Döner: [[a, b]…] (uçlar dahil)
static func patikalar(iz: Dictionary, kati: PackedByteArray, ag: PackedFloat32Array, uclar: PackedVector2Array, o := {}) -> Array:
	var nx := int(iz["nx"])
	var nz := int(iz["nz"])
	var g := float(iz["g"])
	var en_uzak: float = o.get("en_uzak", 420.0)
	# Parçalar (4 komşulu taşma)
	var et := PackedInt32Array()
	et.resize(nx * nz)
	var buyuk := {}
	var no := 0
	for bas in nx * nz:
		if kati[bas] != ACIK or et[bas] != 0:
			continue
		no += 1
		var kuyruk := PackedInt32Array([bas])
		et[bas] = no
		var k := 0
		while k < kuyruk.size():
			var c := kuyruk[k]
			k += 1
			var x := c % nx
			if x > 0 and kati[c - 1] == ACIK and et[c - 1] == 0:
				et[c - 1] = no
				kuyruk.append(c - 1)
			if x < nx - 1 and kati[c + 1] == ACIK and et[c + 1] == 0:
				et[c + 1] = no
				kuyruk.append(c + 1)
			if c >= nx and kati[c - nx] == ACIK and et[c - nx] == 0:
				et[c - nx] = no
				kuyruk.append(c - nx)
			if c < nx * (nz - 1) and kati[c + nx] == ACIK and et[c + nx] == 0:
				et[c + nx] = no
				kuyruk.append(c + nx)
		if kuyruk.size() * g * g > float(o.get("en_az_alan", 9000.0)):
			buyuk[no] = kuyruk.size()
	var ast := AStarGrid2D.new()
	ast.region = Rect2i(0, 0, nx, nz)
	ast.cell_size = Vector2(g, g)
	ast.offset = Vector2(float(iz["x0"]) + g * 0.5, float(iz["z0"]) + g * 0.5)
	ast.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ast.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	ast.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	ast.update()
	for c in nx * nz:
		var v := Vector2i(c % nx, c / nx)
		if kati[c] != ACIK:
			ast.set_point_solid(v, true)
		elif ag[c] != 1.0:
			ast.set_point_weight_scale(v, ag[c])
	# Uçlar: en yakın açık hücre (büyük parçada, arada sur ya da kıyı yok)
	var eng := AG.new()
	eng.engel_kur(o.get("engel", PackedVector2Array()))
	var grup := {}                     # parça → [[nokta, hücre]]
	for q: Vector2 in uclar:
		var c0 := _hz(iz, q)
		var en := INF
		var sec := Vector2i(-1, -1)
		var rr := int(ceil(float(o.get("tut", 44.0)) / g))
		for r in rr + 1:
			if r * g > en + g * 2.0:
				break
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if maxi(absi(dx), absi(dz)) != r:
						continue
					var c := c0 + Vector2i(dx, dz)
					if not _ic(iz, c) or not buyuk.has(et[c.y * nx + c.x]):
						continue
					var d := _or(iz, c).distance_to(q)
					if d < en and (d < 1.0 or not eng.engelli(q, _or(iz, c))):
						en = d
						sec = c
		if sec.x < 0:
			print("  yol_pisir: uç bağlanamadı ", q.round())
			continue
		var e := et[sec.y * nx + sec.x]
		if not grup.has(e):
			grup[e] = []
		(grup[e] as Array).append([q, sec])
	var iz_ = PackedByteArray()
	iz_.resize(nx * nz)
	var kenarlar: Array = []
	for e: int in grup:
		var l: Array = grup[e]
		var ciftler := _ciftler(l, en_uzak)
		var kume := PackedInt32Array()
		kume.resize(l.size())
		for i in l.size():
			kume[i] = i
		for c: Array in ciftler:
			var a: Vector2i = l[c[1]][1]
			var b: Vector2i = l[c[2]][1]
			var yol := ast.get_id_path(a, b)
			if yol.is_empty():
				continue
			var ka := AG._kok(kume, c[1])
			var kb := AG._kok(kume, c[2])
			if ka == kb and yol.size() * g > float(c[0]) * 1.9 + 60.0:
				continue
			kume[ka] = kb
			for h: Vector2i in yol:
				iz_[h.y * nx + h.x] = 1
				ast.set_point_weight_scale(h, 1.0)
	_incelt(iz_, kati, nx, nz)
	# Uçlar izin en yakın hücresine bağlanır (o hücre düğüm olarak kalır)
	var zor := {}
	for e: int in grup:
		for u: Array in grup[e]:
			var q: Vector2 = u[0]
			var c0: Vector2i = u[1]
			var en := INF
			var sec := Vector2.INF
			for r in 9:
				if r * g > en + g:
					break
				for dz in range(-r, r + 1):
					for dx in range(-r, r + 1):
						var c := c0 + Vector2i(dx, dz)
						if maxi(absi(dx), absi(dz)) == r and _ic(iz, c) and iz_[c.y * nx + c.x] == 1 and _acik(iz, kati, _or(iz, c0), _or(iz, c)):
							var d := _or(iz, c).distance_to(_or(iz, c0))
							if d < en:
								en = d
								sec = _or(iz, c)
			if sec != Vector2.INF:
				var h := _hz(iz, sec)
				zor[h.y * nx + h.x] = true
				if _or(iz, c0).distance_to(q) > g and _or(iz, c0).distance_to(sec) > g:
					kenarlar.append([q, _or(iz, c0), true])
					kenarlar.append([_or(iz, c0), sec, true])
				else:
					kenarlar.append([q, sec, true])
	var out := _cizgeye(iz, iz_, kati, float(o.get("tol", 1.0)) * g, zor)
	out.append_array(kenarlar)
	return out


## Komşu uç çiftleri (Gabriel çizgesi: aralarındaki çemberde başka uç yok), kısadan uzuna: [[uzaklık, i, j]]
static func _ciftler(l: Array, en_uzak: float) -> Array:
	var pts := PackedVector2Array()
	for u: Array in l:
		pts.append(u[0])
	var out: Array = []
	var var_ := {}
	var uc := Geometry2D.triangulate_delaunay(pts)
	for t in uc.size() / 3:
		for k in 3:
			var i := uc[t * 3 + k]
			var j := uc[t * 3 + (k + 1) % 3]
			var key := Vector2i(mini(i, j), maxi(i, j))
			if var_.has(key):
				continue
			var_[key] = true
			var d := pts[i].distance_to(pts[j])
			var m := (pts[i] + pts[j]) * 0.5
			var bos := true
			for q in pts.size():
				if q != i and q != j and pts[q].distance_to(m) < d * 0.5 - 0.01:
					bos = false
					break
			if bos and (d < en_uzak or pts.size() < 12):
				out.append([d, i, j])
	if uc.is_empty():
		for i in pts.size() - 1:
			out.append([pts[i].distance_to(pts[i + 1]), i, i + 1])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


## Yan yana giden izler tek olsun: bir hücre şişir, sonra iskelete incelt (Zhang–Suen)
static func _incelt(iz_: PackedByteArray, kati: PackedByteArray, nx: int, nz: int) -> void:
	var ek := PackedInt32Array()
	for c in nx * nz:
		if iz_[c] == 0 and kati[c] == ACIK:
			var x := c % nx
			if x > 0 and x < nx - 1 and c >= nx and c < nx * (nz - 1) and (iz_[c - 1] + iz_[c + 1] + iz_[c - nx] + iz_[c + nx]) >= 1:
				ek.append(c)
	for c in ek:
		iz_[c] = 1
	var liste := PackedInt32Array()
	for c in nx * nz:
		if iz_[c] == 1 and c % nx > 0 and c % nx < nx - 1 and c >= nx and c < nx * (nz - 1):
			liste.append(c)
	var ko := [-nx, -nx + 1, 1, nx + 1, nx, nx - 1, -1, -nx - 1]
	var degisti := true
	while degisti:
		degisti = false
		for adim in 2:
			var sil := PackedInt32Array()
			var kal := PackedInt32Array()
			for c in liste:
				var n := 0
				var gec := 0
				var v := PackedByteArray()
				v.resize(8)
				for k in 8:
					v[k] = iz_[c + int(ko[k])]
					n += v[k]
				for k in 8:
					if v[k] == 0 and v[(k + 1) % 8] == 1:
						gec += 1
				var uygun := n >= 2 and n <= 6 and gec == 1
				if uygun:
					if adim == 0:
						uygun = v[0] * v[2] * v[4] == 0 and v[2] * v[4] * v[6] == 0
					else:
						uygun = v[0] * v[2] * v[6] == 0 and v[0] * v[4] * v[6] == 0
				if uygun:
					sil.append(c)
				else:
					kal.append(c)
			for c in sil:
				iz_[c] = 0
			if not sil.is_empty():
				degisti = true
			liste = kal


## İskeletten kenarlar: kavşaklar arası zincirler sadeleştirilir (sadeleşen parça engelden geçmez)
static func _cizgeye(iz: Dictionary, iz_: PackedByteArray, kati: PackedByteArray, tol: float, zor: Dictionary) -> Array:
	var nx := int(iz["nx"])
	var nz := int(iz["nz"])
	var kom := {}
	for c in nx * nz:
		if iz_[c] == 0:
			continue
		var x := c % nx
		var y := c / nx
		var l: Array = []
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if x + d.x >= 0 and x + d.x < nx and y + d.y >= 0 and y + d.y < nz and iz_[c + d.x + d.y * nx] == 1:
				l.append(c + d.x + d.y * nx)
		for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if x + d.x >= 0 and x + d.x < nx and y + d.y >= 0 and y + d.y < nz and iz_[c + d.x + d.y * nx] == 1 \
					and iz_[c + d.x] == 0 and iz_[c + d.y * nx] == 0:
				l.append(c + d.x + d.y * nx)
		kom[c] = l
	# Kavşak kümeleri: bitişik kavşak hücreleri tek düğüm
	var kav := {}
	for c: int in kom:
		if (kom[c] as Array).size() != 2 or zor.has(c):
			kav[c] = c
	for c: int in kav.keys():
		for m: int in kom[c]:
			if kav.has(m):
				var a := _kokd(kav, c)
				var b := _kokd(kav, m)
				if a != b:
					kav[a] = b
	var out: Array = []
	var gez := {}
	for c: int in zor:                                 # kümeye katılmış uç hücresi kümenin düğümüne bağlanır
		if kav.has(c) and _kokd(kav, c) != c:
			var r := _kokd(kav, c)
			out.append([_or(iz, Vector2i(c % nx, c / nx)), _or(iz, Vector2i(r % nx, r / nx)), false])
	for c: int in kav:
		var kc := _kokd(kav, c)
		for m0: int in kom[c]:
			if gez.has(Vector2i(c, m0)):
				continue
			var pl := PackedVector2Array([_or(iz, Vector2i(kc % nx, kc / nx))])
			if kc != c:
				pl.append(_or(iz, Vector2i(c % nx, c / nx)))
			var once := c
			var m := m0
			gez[Vector2i(once, m)] = true
			while not kav.has(m):
				pl.append(_or(iz, Vector2i(m % nx, m / nx)))
				var l: Array = kom[m]
				var s: int = l[0] if l[0] != once else l[1]
				once = m
				m = s
			gez[Vector2i(m, once)] = true
			var km := _kokd(kav, m)
			if km == kc and pl.size() < 4:
				continue
			if km != m:
				pl.append(_or(iz, Vector2i(m % nx, m / nx)))
			pl.append(_or(iz, Vector2i(km % nx, km / nx)))
			var sp := _sade(iz, kati, pl, tol)
			for i in sp.size() - 1:
				out.append([sp[i], sp[i + 1], false])
	return out


static func _kokd(k: Dictionary, i: int) -> int:
	while k[i] != i:
		i = k[i]
	return i


static func _sade(iz: Dictionary, kati: PackedByteArray, pl: PackedVector2Array, tol: float) -> PackedVector2Array:
	var tut := PackedByteArray()
	tut.resize(pl.size())
	tut[0] = 1
	tut[pl.size() - 1] = 1
	var yigin: Array = [Vector2i(0, pl.size() - 1)]
	while not yigin.is_empty():
		var s: Vector2i = yigin.pop_back()
		if s.y - s.x < 2:
			continue
		var en_u := -1.0
		var en_i := -1
		for i in range(s.x + 1, s.y):
			var d := pl[i].distance_to(Geometry2D.get_closest_point_to_segment(pl[i], pl[s.x], pl[s.y]))
			if d > en_u:
				en_u = d
				en_i = i
		if en_u > tol or not _acik(iz, kati, pl[s.x], pl[s.y]):
			if en_u < 0.01:
				en_i = (s.x + s.y) / 2
			tut[en_i] = 1
			yigin.append(Vector2i(s.x, en_i))
			yigin.append(Vector2i(en_i, s.y))
	var out := PackedVector2Array()
	for i in pl.size():
		if tut[i] == 1:
			out.append(pl[i])
	return out


static func _acik(iz: Dictionary, kati: PackedByteArray, a: Vector2, b: Vector2) -> bool:
	var k := maxi(1, int(ceil(a.distance_to(b) / (float(iz["g"]) * 0.3))))
	for j in k + 1:
		var c := _hz(iz, a.lerp(b, float(j) / k))
		if not _ic(iz, c) or kati[c.y * int(iz["nx"]) + c.x] != ACIK:
			return false
	return true


## Kapsama noktaları: adim'lik ızgarada, alan(q) doğruysa ve başka uca yakın değilse
static func _kapsa(iz: Dictionary, kati: PackedByteArray, uclar: PackedVector2Array, adim: float, alan: Callable) -> void:
	var g := float(iz["g"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var z := float(iz["z0"]) + adim * 0.5
	while z < float(iz["z0"]) + int(iz["nz"]) * g:
		var x := float(iz["x0"]) + adim * 0.5
		while x < float(iz["x0"]) + int(iz["nx"]) * g:
			var q := Vector2(x, z) + Vector2(rng.randf_range(-0.34, 0.34), rng.randf_range(-0.34, 0.34)) * adim
			x += adim
			if not _ic(iz, _hz(iz, q)):
				continue
			if not alan.call(q):
				continue
			var c := _hz(iz, q)
			if kati[c.y * int(iz["nx"]) + c.x] != ACIK:
				continue
			var yakin := false
			for u in uclar:
				if u.distance_to(q) < adim * 0.42:
					yakin = true
					break
			if not yakin:
				uclar.append(q)
		z += adim


## Arazinin göze görünmeyen küçük zorlukları: patika cetvelle çizilmiş gibi düz gitmesin
static func _dogal(iz: Dictionary, ag: PackedFloat32Array) -> void:
	var gn := FastNoiseLite.new()
	gn.seed = 1453
	gn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	gn.frequency = 1.0 / 95.0
	gn.fractal_octaves = 2
	for c in ag.size():
		if ag[c] > 1.5:
			var q := _or(iz, Vector2i(c % int(iz["nx"]), c / int(iz["nx"])))
			ag[c] = ag[c] * (1.0 + 1.5 * clampf(0.5 + 0.9 * gn.get_noise_2dv(q), 0.0, 1.0))


## Su ızgarası: k×k hücrenin hepsi suysa ve kıyıdan pay kadar uzaksa açık
static func _su_izgara(iz: Dictionary, k: int, pay: int) -> Array:
	var nx := int(iz["nx"]) / k
	var nz := int(iz["nz"]) / k
	var ham := PackedByteArray()
	ham.resize(nx * nz)
	var tur: PackedByteArray = iz["tur"]
	for j in nz:
		for i in nx:
			var su := true
			for dj in k:
				for di in k:
					if tur[(j * k + dj) * int(iz["nx"]) + i * k + di] != 1:
						su = false
			ham[j * nx + i] = ACIK if su else KATI
	var kati := ham.duplicate()
	for j in nz:
		for i in nx:
			for dj in range(-pay, pay + 1):
				for di in range(-pay, pay + 1):
					var a := clampi(i + di, 0, nx - 1)
					var b := clampi(j + dj, 0, nz - 1)
					if ham[b * nx + a] == KATI:
						kati[j * nx + i] = KATI
	return [{"x0": iz["x0"], "z0": iz["z0"], "nx": nx, "nz": nz, "g": float(iz["g"]) * k}, kati]


## Eğim (m/m): iki hücre arası
static func _egim(iz: Dictionary, c: int) -> float:
	var nx := int(iz["nx"])
	var h: PackedFloat32Array = iz["h"]
	var tur: PackedByteArray = iz["tur"]
	var x := c % nx
	if x < 1 or x >= nx - 1 or c < nx or c >= nx * (int(iz["nz"]) - 1):
		return 0.0
	if tur[c - 1] != 0 or tur[c + 1] != 0 or tur[c - nx] != 0 or tur[c + nx] != 0:
		return 0.0
	return Vector2(h[c + 1] - h[c - 1], h[c + nx] - h[c - nx]).length() / (2.0 * float(iz["g"]))


# ---------------------------------------------------------------- toplayıcı

## depo'ya kapı ekler, sırasını verir
static func _kapi(kl: Array, ad: String, sinif: String, p: Vector2, yok := false) -> int:
	kl.append({"ad": ad, "sinif": sinif, "p": p, "yok": yok, "acik": false})
	return kl.size() - 1


static func _bitir(depo: Dictionary, kl: Array, engel: PackedVector2Array, yer: Dictionary, dunya: String, temiz: Callable) -> Dictionary:
	var a := AG.toparla(depo, temiz, 60.0)
	print("  yol_pisir ", dunya, ": düğüm ", (a["p"] as PackedVector2Array).size(), " kenar ", (a["tur"] as PackedByteArray).size(), " atılan ", a["atilan"])
	a["kapilar"] = kl
	a["engel"] = engel
	a["yer"] = yer
	a["dunya"] = dunya
	a["imza"] = "1"
	return a


# ---------------------------------------------------------------- eski dünya (World1453)

static func eski(ham: Dictionary) -> Dictionary:
	var e: Dictionary = ham["eski"]
	var iz: Dictionary = e["izgara"]
	var nx := int(iz["nx"])
	var nz := int(iz["nz"])
	var tur: PackedByteArray = iz["tur"]
	var kati := PackedByteArray()
	kati.resize(nx * nz)
	var ag := PackedFloat32Array()
	ag.resize(nx * nz)
	var yl: Dictionary = e["yer"]
	var gc := Vector2(yl["galata_center"].x, yl["galata_center"].z)
	var gaps: Array = e["gaps"]
	for c in nx * nz:
		var q := _or(iz, Vector2i(c % nx, c / nx))
		var k := tur[c] != 0
		# Kara surları, peribolos ve hendek; Blakherna'nın surları ve saray zemini
		k = k or (q.y > -12.0 and q.y < 40.0 and q.x > -706.0 and q.x < 706.0)
		# Siper, bataryalar ve büyük topun yeri (setten yalnız geçitlerden geçilir)
		k = k or (q.y > 92.0 and q.y < 114.0 and absf(q.x) < 692.0)
		k = k or (q.y > 88.0 and q.y < 124.0 and q.x > -14.0 and q.x < 32.0)
		k = k or (q.y > 138.0 and q.y < 164.0 and q.x > -44.0 and q.x < 64.0)          # topçuların ordugâhı
		k = k or absf(q.distance_to(gc) - 150.0) < 3.6                                    # Galata suru
		k = k or (absf(q.x + 700.0) < 5.0 and q.y > 0.0 and q.y < 526.0)                    # Haliç'in iç kolunun kıyısı
		k = k or (q.y < -2064.0 and q.x < -896.0)                                          # Boğaz'ın kuzeyi: Üsküdar'a karadan yol yok
		var eg := _egim(iz, c)
		k = k or eg > 0.75
		kati[c] = KATI if k else ACIK
		var w := 2.2 + eg * 4.0
		if absf(q.y - 116.8) < 2.6 and absf(q.x) < 640.0:
			w = 1.1                                          # setin ardındaki yol (LANE_Z)
		elif q.y > 122.0 and q.y < 162.0:
			w = 4.0                                          # bölüklerin dizildiği yer
			for g: float in gaps:
				if absf(q.x - g) < 3.0:
					w = 1.1
		ag[c] = w
	# Ordugâh meydanı (CampDay): tezgâh, çadır ve ocaklar oyunun kendi çarpışmasından (tests/_cevre/acik_yol_kare.gd döker)
	var my: Dictionary = e.get("meydan", {})
	var mr := Rect2(my["x0"], my["z0"], my["n"], my["n"]) if not my.is_empty() else Rect2()
	for t: Vector3 in e["cadir"]:
		if not mr.has_point(Vector2(t.x, t.y)):
			_daire(iz, kati, Vector2(t.x, t.y), t.z + 1.0)
	if not my.is_empty():
		var a := _hz(iz, mr.position)
		var b := _hz(iz, mr.end)
		for cz in range(a.y, b.y + 1):
			for cx in range(a.x, b.x + 1):
				if meydan_dolu(my, _or(iz, Vector2i(cx, cz)), float(iz["g"]) * 0.5) > 0.3:
					kati[cz * nx + cx] = KATI
	for h: Vector2 in e["galata_ev"]:
		_daire(iz, kati, h, 5.6)
	_daire(iz, kati, Vector2(yl["galata_tower"].x, yl["galata_tower"].z), 9.0)
	_kutu(iz, kati, Vector2(30, 480), Vector2.RIGHT, 24.0, 19.0)
	var slip := Vector2(e["slip"].x, e["slip"].z)
	var kizak := PackedVector2Array([Vector2(-1500, -1720), slip, Vector2(-924, slip.y)])
	_agirlik(iz, ag, kizak, 5.0, 1.0)
	var depo := {"pl": [], "h": {}, "el": [], "var": {}}
	var kl: Array = []
	var yer := {}
	var uc := PackedVector2Array()
	# ---- şehrin içi: CityPlan
	var pl: Dictionary = e["plan"]
	var pp: PackedVector2Array = pl["p"]
	var ev := _ev_izgara(e)
	_sehir(depo, pl, ev)
	# ---- kara kapıları
	for g: float in e["land_gates"]:
		var ad := "kara_%d" % int(g)
		var k := _kapi(kl, ad, "kara", Vector2(g, 0))
		_bag(depo, pp, Vector2(g, -6.0), 30.0)
		AG.kenar_koy(depo, Vector2(g, -6), Vector2(g, 20), 4.0, AG.KAPI, k)
		AG.kenar_koy(depo, Vector2(g, 20), Vector2(g, 42), 5.0, AG.KAPI, k)
		uc.append(Vector2(g, 42))
		yer[ad] = Vector2(g, 42)
	# ---- siperdeki geçitler
	for g: float in gaps:
		var k := _kapi(kl, "siper_%d" % int(g), "siper", Vector2(g, 112))
		AG.kenar_koy(depo, Vector2(g, 88), Vector2(g, 118), 8.0, AG.ORDUGAH, k)
		uc.append(Vector2(g, 88))
		uc.append(Vector2(g, 118))
	# ---- otağ, kızak, bölge yerleri
	yer["otag"] = Vector2(30, 457)
	uc.append(Vector2(30, 457))
	yer["kizak_tepe"] = slip
	for q in kizak:
		uc.append(q)
	for ad: String in yl:
		var q := Vector2(yl[ad].x, yl[ad].z)
		if _hucre(iz, tur, q) == 0:
			yer[ad] = q
			if not _kati(iz, kati, q):
				uc.append(q)
	# ---- kıyılar: [ad, kıyı noktası, su noktası, kapı, sınıf, yok]
	var su: Array = _su_izgara(iz, 3, 1)
	var suz: Dictionary = su[0]
	var suk: PackedByteArray = su[1]
	var suc := PackedVector2Array()
	for g: float in e["horn_gates"] + [yl["petrion_gate"].z]:
		var ad := "halic_%d" % int(-g)
		var iskele: bool = g < -700.0          # ötekilerin önünde yürünen kıyı yok (bölüm kurarsa açar)
		var k := _kapi(kl, ad, "halic", Vector2(-700, g), not iskele)
		_bag(depo, pp, Vector2(-690, g), 45.0)
		var kn := Vector2(-700, g)
		if iskele:
			# Surla su arasındaki rıhtım yolu; iskele kapının 16 m içerisinde (HornWorld._horn_shore)
			kn.x = clampf(_kiyi_x(e["kiyi"], g) + 3.0, -712.0, -704.0)
			AG.kenar_koy(depo, Vector2(-690, g), kn, 4.0, AG.KAPI, k)
			var kn2 := Vector2(clampf(_kiyi_x(e["kiyi"], g + 16.0) + 3.0, -712.0, -704.0), g + 16.0)
			AG.kenar_koy(depo, kn, kn2, 4.0, AG.YOL)
			kn = kn2
		else:
			AG.kenar_koy(depo, Vector2(-690, g), kn, 4.0, AG.KAPI, k)
		var s := Vector2(-768, kn.y)
		AG.kenar_koy(depo, kn, s, 5.0, AG.ISKELE)
		suc.append(s)
		yer["iskele_" + ad] = kn
	var ma := Vector2(700, -14)
	var mb := Vector2(yl["tip"].x, yl["tip"].z + 4.0) if yl.has("tip") else Vector2(-600, -1716)
	var mn := Vector2(0.7946, -0.6071)
	for f: float in e["marmara_gates"]:
		var q := ma.lerp(mb, f)
		var ad := "marmara_%d" % int(f * 100.0)
		var k := _kapi(kl, ad, "marmara", q, true)
		_bag(depo, pp, q - mn * 15.0, 60.0)
		AG.kenar_koy(depo, q - mn * 15.0, q - mn * 8.0, 4.0, AG.KAPI, k)
		AG.kenar_koy(depo, q - mn * 8.0, q + mn * 40.0, 3.0, AG.ISKELE, k)
		suc.append(q + mn * 40.0)
		yer["iskele_" + ad] = q - mn * 8.0
	# Kayığın yanaştığı kıyılar (kuzey yakası, Eyüp, Galata rıhtımı, Boğaz)
	for r: Array in [["kizak_agzi", Vector2(-926, slip.y), 0], ["pinarlar", Vector2(-930, -1120), 0], ["kasimpasa", Vector2(0, -560), 1],
			["haskoy", Vector2(0, -260), 1], ["ic_kol", Vector2(0, 330), 1], ["eyup_kiyi", Vector2(-694, 250), 2], ["galata_rihtim", Vector2(-926, -1322), 0],
			["bogaz", Vector2(-928, -1900), 0], ["uskudar_kiyi", Vector2(yl["uskudar"].x, 0), 3]]:
		var q: Vector2 = r[1]
		var yon := Vector2(1, 0) if int(r[2]) != 2 else Vector2(-1, 0)
		if int(r[2]) == 3:
			yon = Vector2(0, 1)
			q.y = -2298.0
		# Kıyı çizgisini ızgaradan bul: karadan suya ilk geçiş
		if int(r[2]) == 1:
			q.x = -1640.0
		if int(r[2]) in [1, 3]:
			while _hucre(iz, tur, q) == 0:
				q += yon * 2.0
			q -= yon * 8.0
		var s := q
		var k := 0
		while _hucre(suz, suk, s) != ACIK and k < 60:
			s += yon * 4.0
			k += 1
		AG.kenar_koy(depo, q, s, 3.0, AG.ISKELE, -1 if r[0] == "galata_rihtim" else _kapi(kl, "kiyi_" + str(r[0]), "karsi", q))
		uc.append(q)
		suc.append(s)
		yer[r[0]] = q
	# ---- köprü (Osmanlı köprüsü: yalnız bölümü kurar)
	var kk := _kapi(kl, "kopru", "kopru", Vector2(-731, -90), true)
	var ky := Vector2(-774, -90)
	while _hucre(iz, tur, ky) != 0 or _kati(iz, kati, ky):
		ky.x -= 2.0
	uc.append(ky)
	AG.kenar_koy(depo, ky, Vector2(-703, -90), 3.0, AG.KOPRU, kk)
	yer["kopru"] = ky
	# ---- engeller
	var en := PackedVector2Array()
	var lg: Array = (e["land_gates"] as Array).duplicate()
	for z: float in [-2.3, 15.0, 21.0, 35.0]:
		_delikli(en, Vector2(-580, z), Vector2(702, z), lg.map(func(g: float) -> float: return g + 580.0), 3.5)
	_ekle(en, PackedVector2Array([Vector2(-580, -2.3), Vector2(-580, 37), Vector2(-702, 37)]))
	_delikli(en, Vector2(-690, 112), Vector2(690, 112), gaps.map(func(g: float) -> float: return g + 690.0), 5.0)
	var hz: Array = (e["horn_gates"] as Array) + [yl["petrion_gate"].z]
	_delikli(en, Vector2(-700, 40), Vector2(-700, -1660), hz.map(func(g: float) -> float: return 40.0 - g), 3.0)
	_ekle(en, PackedVector2Array([Vector2(-700, -1660), Vector2(-600, -1720)]))
	_delikli(en, ma, mb, (e["marmara_gates"] as Array).map(func(f: float) -> float: return ma.distance_to(mb) * f), 3.0)
	_ekle(en, PackedVector2Array([ma, Vector2(702, 900)]))
	_ekle(en, PackedVector2Array([Vector2(-700, 40), Vector2(-700, 520)]))
	var kz := PackedVector2Array()
	var zz := -1720.0
	while zz <= 520.0:
		var x := -1640.0
		while _hucre(iz, tur, Vector2(x, zz)) == 0 and x < -704.0:
			x += 4.0
		if absf(zz + 90.0) > 9.0:
			kz.append(Vector2(x - 2.0, zz))
		zz += 20.0
	kz.append(Vector2(-700, 520))
	_ekle(en, AG.sadelestir(kz, 2.0))
	for i in 40:
		var a0 := Vector2.from_angle(TAU * i / 40.0) * 150.0 + gc
		var a1 := Vector2.from_angle(TAU * (i + 1) / 40.0) * 150.0 + gc
		if _hucre(iz, tur, (a0 + a1) * 0.5) == 0:
			_ekle(en, PackedVector2Array([a0, a1]))
	# ---- patikalar
	_dogal(iz, ag)
	_kapsa(iz, kati, uc, 48.0, func(q: Vector2) -> bool: return q.distance_to(gc) < 140.0)
	_kapsa(iz, kati, uc, 165.0, func(q: Vector2) -> bool: return q.y > 40.0 or q.x < -920.0)
	for s: Array in _meydanda(patikalar(iz, kati, ag, uc, {"en_uzak": 420.0, "engel": en}), my):
		var m := ((s[0] as Vector2) + (s[1] as Vector2)) * 0.5
		var t: int = AG.PATIKA
		if _uzak(m, kizak) < 7.0:
			t = AG.KIZAK
		elif m.y > 92.0 and m.y < 680.0 and absf(m.x) < 660.0:
			t = AG.ORDUGAH
		elif m.distance_to(gc) < 146.0:
			t = AG.SOKAK
		AG.kenar_koy(depo, s[0], s[1], 4.0 if t == AG.KIZAK else 3.0, t)
	# ---- su yolları; zincir kayığı durdurur
	var za := Vector2(yl["chain_s"].x, yl["chain_s"].z)
	var zb := Vector2(yl["chain_n"].x, yl["chain_n"].z)
	_su_yolu(depo, kl, suz, suk, suc, za, zb)
	return _bitir(depo, kl, en, yer, "eski", func(a: Vector2, b: Vector2) -> bool:
		return absf(a.x) < 690.0 and a.y < -14.0 and b.y < -14.0 and AG._temiz(ev, a, b))


## Meydandan geçen kenarlar 1 m'lik ızgarada tezgâhın, ocağın çevresinden dolanır (ağ 4 m'lik hücreyle kurulur, onları göremez)
static func _meydanda(l: Array, my: Dictionary) -> Array:
	if my.is_empty():
		return l
	const PAY := 24                                          # çevresinde boş sayılan şerit: meydana giren kenarlar da dolansın
	var n := int(my["n"])
	var o := Vector2(my["x0"], my["z0"])
	var dolu: PackedByteArray = my["dolu"]
	var yol := AStarGrid2D.new()
	yol.region = Rect2i(-PAY, -PAY, n + PAY * 2, n + PAY * 2)
	yol.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	yol.update()
	for y in n:
		for x in n:
			if dolu[y * n + x] == 1:
				yol.set_point_solid(Vector2i(x, y))
			elif meydan_dolu(my, o + Vector2(x + 0.5, y + 0.5), 1.0) > 0.0:
				yol.set_point_weight_scale(Vector2i(x, y), 2.5)
	var bos := func(a: Vector2, b: Vector2) -> bool:
		var k := maxi(1, ceili(a.distance_to(b) / 0.25))
		for j in k + 1:
			if meydan_dolu(my, a.lerp(b, float(j) / k), 0.0) > 0.5:
				return false
		return true
	# Dolu yere düşen uç en yakın boş hücreye kayar (yere bağlı: aynı uç her kenarda aynı yere gider)
	var tasi := func(p: Vector2) -> Vector2:
		if meydan_dolu(my, p, 0.0) < 0.5:
			return p
		var c := Vector2i((p - o).floor())
		var iyi := p
		var yak := INF
		for y in range(c.y - 8, c.y + 9):
			for x in range(c.x - 8, c.x + 9):
				var q := o + Vector2(x + 0.5, y + 0.5)
				if q.distance_to(p) < yak and meydan_dolu(my, q, 1.0) == 0.0:
					yak = q.distance_to(p)
					iyi = q
		return iyi
	var out: Array = []
	for s: Array in l:
		var a: Vector2 = tasi.call(s[0])
		var b: Vector2 = tasi.call(s[1])
		var ca := Vector2i((a - o).floor())
		var cb := Vector2i((b - o).floor())
		if a.distance_to(b) < 0.5:
			continue
		if bos.call(a, b) or not yol.region.has_point(ca) or not yol.region.has_point(cb):
			out.append([a, b, s[2]])
			continue
		var h := PackedVector2Array([a])
		var ids := yol.get_id_path(ca, cb)
		if ids.is_empty():
			print("  meydanda dolanacak yer yok: ", a, " ", b)
			continue
		for i in range(1, ids.size() - 1):
			h.append(o + Vector2(ids[i]) + Vector2(0.5, 0.5))
		h.append(b)
		var i := 0
		while i < h.size() - 1:
			var j := h.size() - 1
			while j > i + 1 and not bos.call(h[i], h[j]):
				j -= 1
			out.append([h[i], h[j], s[2]])
			i = j
	return out


## q çevresinde (yarıçap r) meydanın dolu kısmı, 0–1. my: {x0, z0, n (m), dolu: 1 m'lik ızgara}
static func meydan_dolu(my: Dictionary, q: Vector2, r: float) -> float:
	var n := int(my["n"])
	var c := Vector2i(floori(q.x - float(my["x0"])), floori(q.y - float(my["z0"])))
	var k := maxi(0, int(r))
	var top := 0
	var dolu := 0
	for x in range(c.x - k, c.x + k + 1):
		for y in range(c.y - k, c.y + k + 1):
			if x >= 0 and y >= 0 and x < n and y < n:
				top += 1
				dolu += int((my["dolu"] as PackedByteArray)[y * n + x])
	return float(dolu) / top if top > 0 else 0.0


# ---------------------------------------------------------------- v2 (IstGeo, IstOrdugah): sur dışı, su, kapılar

static func v2_dis(ham: Dictionary) -> Dictionary:
	var v: Dictionary = ham["v2"]
	var iz: Dictionary = v["izgara"]
	var nx := int(iz["nx"])
	var nz := int(iz["nz"])
	var tur: PackedByteArray = iz["tur"]
	var hat: Dictionary = v["hat"]
	var kati := PackedByteArray()
	kati.resize(nx * nz)
	var ag := PackedFloat32Array()
	ag.resize(nx * nz)
	for c in nx * nz:
		var eg := _egim(iz, c)
		kati[c] = KATI if tur[c] != 0 or eg > 0.8 else ACIK
		ag[c] = 2.2 + eg * 4.0
	# Sur bandı: kara surunda peribolos ve hendek dahil
	_hat(iz, kati, hat["kara_suru"], 54.0)
	_hat(iz, kati, hat["blakherna_suru"], 16.0)
	for ad: String in ["halic_suru", "marmara_suru", "galata_suru"]:
		_hat(iz, kati, hat[ad], 9.0)
	var depo := {"pl": [], "h": {}, "el": [], "var": {}}
	var kl: Array = []
	var yer := {}
	var uc := PackedVector2Array()
	var en := PackedVector2Array()
	var kizak := PackedVector2Array()
	var kanat: Array = []
	var kopru := {}
	# ---- ordugâh planı
	for it: Dictionary in v["plan"]:
		var p: Vector2 = it["pos"]
		var a: Dictionary = it["args"]
		match String(it["kind"]):
			"kanat":
				kanat.append(a["alan"])
				_kanat(iz, kati, ag, a["alan"])
			"kizak":
				for q: Vector2 in a["line"]:
					if kizak.is_empty() or kizak[kizak.size() - 1].distance_to(q) > 1.0:
						kizak.append(q)
			"fici_kopru":
				kopru = it
			"siper":
				pass
			_:
				var u := Vector2(cos(float(it["yaw"])), -sin(float(it["yaw"])))
				var on := Vector2(sin(float(it["yaw"])), cos(float(it["yaw"])))       # önü yerel +z
				var o: Vector3 = it["olcu"]
				_kutu(iz, kati, p, u, o.x * 0.5 + 2.0, o.z * 0.5 + 2.0)
				var q := p + on * (o.z * 0.5 + 8.0)
				if String(it["kind"]) in ["batarya", "sahi_top"]:
					q = p - on * (o.z * 0.5 + 8.0)                                       # topun önünde değil ardında
				yer[it["id"]] = q
				uc.append(q)
	var no := 0
	for it: Dictionary in v["plan"]:
		if it["kind"] != "siper":
			continue
		var ln: PackedVector2Array = it["args"]["line"]
		_hat(iz, kati, ln, 5.0)
		# Geçitler: IstOrdugahYapi2.build_siper ile aynı bölme (12 m'de ilk, sonra 28 m'de bir 3 m'lik parça konmaz)
		var acc := 0.0
		var sonraki := 12.0
		var bas := ln[0]
		for i in ln.size() - 1:
			var l := ln[i].distance_to(ln[i + 1])
			var ns := maxi(int(ceil(l / 3.0)), 1)
			for k in ns:
				acc += l / ns
				if acc < sonraki:
					continue
				sonraki += 28.0
				var m := ln[i].lerp(ln[i + 1], (k + 0.5) / ns)
				var u := (ln[i + 1] - ln[i]).normalized()
				_ekle(en, PackedVector2Array([bas, m - u * 1.6]))
				bas = m + u * 1.6
				no += 1
				if no % 3 != 1:
					continue
				var n := u.orthogonal()
				AG.kenar_koy(depo, m - n * 12.0, m + n * 12.0, 3.0, AG.ORDUGAH, _kapi(kl, "siper_%d" % no, "siper", m))
				uc.append(m - n * 12.0)
				uc.append(m + n * 12.0)
		_ekle(en, PackedVector2Array([bas, ln[ln.size() - 1]]))
	# ---- su
	var su: Array = _su_izgara(iz, 3, 1)
	var suz: Dictionary = su[0]
	var suk: PackedByteArray = su[1]
	var suc := PackedVector2Array()
	# ---- kapılar: sur hattına oturur; içi "bag" (şehir sokağına çalışırken bağlanır), dışı ova ya da iskele
	var bag: Array = []
	var kapi_n: Array = []
	var kaplar: Array = v["yerler"].filter(func(y: Array) -> bool: return y[1] == "kapi")
	kaplar.append(["Galata kara kapısı", "kapi", _w2(-480.0, 2010.0)])
	for y: Array in kaplar:
		var en_h := ""
		var en_u := 120.0
		var p := Vector2.ZERO
		var u := Vector2.RIGHT
		for ad: String in hat:
			if ad == "zincir" or (ad == "galata_suru") != (y[0] == "Galata kara kapısı"):
				continue
			var hl: PackedVector2Array = hat[ad]
			for i in hl.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(y[2], hl[i], hl[i + 1])
				if q.distance_to(y[2]) < en_u - 0.01:
					en_u = q.distance_to(y[2])
					en_h = ad
					p = q
					u = (hl[i + 1] - hl[i]).normalized()
		if en_h == "" or kapi_n.any(func(q: Vector2) -> bool: return q.distance_to(p) < 14.0):
			continue
		kapi_n.append(p)
		var ic_kod := 3 if en_h == "galata_suru" else 2
		var n := u.orthogonal()
		if _hucre(iz, tur, p + n * 22.0) == ic_kod and _hucre(iz, tur, p - n * 22.0) != ic_kod:
			n = -n
		var sinif: String = {"kara_suru": "kara", "blakherna_suru": "kara", "halic_suru": "halic", "marmara_suru": "marmara", "galata_suru": "galata"}[en_h]
		var dis: float = {"kara_suru": 58.0, "blakherna_suru": 22.0, "halic_suru": 12.0, "marmara_suru": 12.0, "galata_suru": 13.0}[en_h]
		if sinif in ["halic", "marmara"]:
			var t := 2.0
			while t < dis and _hucre(iz, tur, p + n * (t + 1.0)) != 1:
				t += 1.0
			dis = t - 3.0 if t > 4.0 else -1.5             # suyun içinden yükselen sur: kapı doğrudan kayığa açılır
		var k := _kapi(kl, y[0], sinif, p)
		var ic := p - n * 11.0
		AG.kenar_koy(depo, ic, p + n * dis, 4.0, AG.KAPI, k)
		bag.append({"p": ic, "ad": y[0], "sinif": sinif})
		yer[y[0]] = p + n * dis
		if sinif in ["kara", "galata"]:
			uc.append(p + n * dis)
		else:
			var kn := p + n * dis
			var s := kn
			var t := 0
			while _hucre(suz, suk, s) != ACIK and t < 40:
				s += n * 5.0
				t += 1
			if t < 40:
				AG.kenar_koy(depo, kn, s, 3.0, AG.ISKELE, k if dis < 0.0 else -1)
				suc.append(s)
			if _hucre(iz, tur, kn) == 0 and not _kati(iz, kati, kn + n * 4.0):
				uc.append(kn)
	# ---- kızak, köyler, adı olan öteki yerler
	for i in range(0, kizak.size(), 2):
		uc.append(kizak[i])
	uc.append(kizak[kizak.size() - 1])
	yer["kizak_basi"] = kizak[0]
	yer["kizak_sonu"] = kizak[kizak.size() - 1]
	var kiyilar: Array = [["kizak_sonu", kizak[kizak.size() - 1]]]
	for k: Array in v["koy"]:
		if _hucre(iz, tur, k[1]) in [0, 1]:
			kiyilar.append([k[0], k[1]])
	kiyilar.append(["diplokionion", yer["diplokionion"]])
	kiyilar.append(["Galata rıhtım dışı", _w2(-900.0, 2150.0)])
	for k: Array in kiyilar:
		var kara: Vector2 = _yakin(iz, tur, k[1], 0)
		if kara == Vector2.INF:
			continue
		yer[k[0]] = kara
		uc.append(kara)
		var s := _yakin(suz, suk, kara, ACIK, 24)
		if s == Vector2.INF:
			continue
		# İskele parçası kıyıdan başlar: sudan karaya doğru ilk kara noktası
		var d := (kara - s).normalized()
		var q := s
		while q.distance_to(kara) > 3.0 and _hucre(iz, tur, q) == 1:
			q += d * 2.0
		q += d * 5.0
		if _hucre(iz, tur, q) != 0 or _kati(iz, kati, q):
			continue
		AG.kenar_koy(depo, q, s, 3.0, AG.ISKELE, -1 if str(k[0]).begins_with("Galata") else _kapi(kl, "kiyi_" + str(k[0]), "karsi", q))
		uc.append(q)
		suc.append(s)
		yer["iskele_" + str(k[0])] = q
	for y: Array in v["yerler"]:
		if y[1] != "kapi" and _hucre(iz, tur, y[2]) == 0 and not _kati(iz, kati, y[2]):
			uc.append(y[2])
			yer[y[0]] = y[2]
	# ---- fıçı köprüsü (18: Osmanlı köprüsü)
	if not kopru.is_empty():
		var L := float(kopru["args"]["uzunluk"]) * 0.5 + 3.0
		var u := Vector2(cos(float(kopru["yaw"])), -sin(float(kopru["yaw"])))
		var a := (kopru["pos"] as Vector2) - u * L
		var b := (kopru["pos"] as Vector2) + u * L
		AG.kenar_koy(depo, a, b, 3.0, AG.KOPRU, _kapi(kl, "kopru", "kopru", kopru["pos"]))
		yer["kopru_a"] = a
		yer["kopru_b"] = b
		uc.append(a)
		uc.append(b)
	# ---- engeller: surlar (kapı ağızları açık) ve kıyılar
	for ad: String in hat:
		if ad == "zincir":
			continue
		var hl: PackedVector2Array = hat[ad]
		for i in hl.size() - 1:
			var ds: Array = []
			var u := hl[i + 1] - hl[i]
			for q: Vector2 in kapi_n:
				var t := (q - hl[i]).dot(u.normalized())
				if t > -4.0 and t < u.length() + 4.0 and q.distance_to(hl[i] + u.normalized() * t) < 1.0:
					ds.append(t)
			_delikli(en, hl[i], hl[i + 1], ds, 4.0)
	for ad: String in v["kiyi"]:
		var ky := _kapali(v["kiyi"][ad])
		for i in ky.size() - 1:
			# Kıyı çokgeninin yalnız denize bakan kenarları
			var m := (ky[i] + ky[i + 1]) * 0.5
			var n := (ky[i + 1] - ky[i]).orthogonal().normalized() * 12.0
			if (_hucre(iz, tur, m + n) == 1) != (_hucre(iz, tur, m - n) == 1):
				en.append(ky[i])
				en.append(ky[i + 1])
	# ---- patikalar
	_agirlik(iz, ag, kizak, 6.0, 1.0)
	var kara_sur: PackedVector2Array = hat["kara_suru"]
	_dogal(iz, ag)
	_kapsa(iz, kati, uc, 170.0, func(q: Vector2) -> bool: return _uzak(q, kara_sur) < 620.0)
	_kapsa(iz, kati, uc, 330.0, func(_q: Vector2) -> bool: return true)
	for s: Array in patikalar(iz, kati, ag, uc, {"en_uzak": 760.0, "tut": 60.0, "engel": en}):
		var m := ((s[0] as Vector2) + (s[1] as Vector2)) * 0.5
		var t: int = AG.PATIKA
		if _uzak(m, kizak) < 8.0:
			t = AG.KIZAK
		else:
			for al: PackedVector2Array in kanat:
				if m.distance_to(al[0]) < 260.0 and (Geometry2D.is_point_in_polygon(m, al) or _uzak(m, _kapali(al)) < 9.0):
					t = AG.ORDUGAH
					break
		AG.kenar_koy(depo, s[0], s[1], 4.0 if t == AG.KIZAK else 3.0, t)
	var z: PackedVector2Array = hat["zincir"]
	_su_yolu(depo, kl, suz, suk, suc, z[0], z[z.size() - 1])
	var out := _bitir(depo, kl, en, yer, "v2", func(_a: Vector2, _b: Vector2) -> bool: return false)
	out["bag"] = bag
	var gl: PackedVector2Array = (hat["galata_suru"] as PackedVector2Array).duplicate()
	if yer.has("Galata rıhtım dışı"):
		gl.append(yer["Galata rıhtım dışı"])
	_hat_kapisi(out, gl, "Galata nöbet hattı")
	return out


## Tarafsız Galata'dan Osmanlı eline karadan çıkan yollar: noktaların 80 m dışındaki çevreyi kesen kenarlar "karsi" kapısı olur
static func _hat_kapisi(o: Dictionary, nokta: PackedVector2Array, ad: String) -> void:
	var cevre := PackedVector2Array()
	for q in nokta:
		for i in 8:
			cevre.append(q + Vector2.from_angle(i * TAU / 8.0) * 80.0)
	cevre = Geometry2D.convex_hull(cevre)
	var q: PackedVector2Array = o["p"]
	var e: PackedInt32Array = o["e"]
	var t: PackedByteArray = o["tur"]
	var k: PackedInt32Array = o["kapi"]
	var sira := -1
	for i in t.size():
		if k[i] >= 0 or t[i] in [AG.SU, AG.ISKELE, AG.KAPI]:
			continue
		var a := q[e[i * 2]]
		var b := q[e[i * 2 + 1]]
		if Geometry2D.is_point_in_polygon(a, cevre) == Geometry2D.is_point_in_polygon(b, cevre):
			continue
		if sira < 0:
			sira = _kapi(o["kapilar"], ad, "karsi", (a + b) * 0.5)
		k[i] = sira
	o["kapi"] = k


## IstGeo.w2 (S = 0,35; kaydırma yok)
static func _w2(e: float, n: float) -> Vector2:
	return Vector2(e * 0.35, -n * 0.35)


static func _kapali(pl: PackedVector2Array) -> PackedVector2Array:
	var k := pl.duplicate()
	k.append(pl[0])
	return k


## Çadır kanadı: içi kapalı, kenarındaki ortak yol (10–12 m) ucuz
static func _kanat(iz: Dictionary, kati: PackedByteArray, ag: PackedFloat32Array, al: PackedVector2Array) -> void:
	var kp := _kapali(al)
	var lo := al[0]
	var hi := al[0]
	for q in al:
		lo = lo.min(q)
		hi = hi.max(q)
	var a := _hz(iz, lo - Vector2(6, 6))
	var b := _hz(iz, hi + Vector2(6, 6))
	for cz in range(maxi(a.y, 0), mini(b.y, int(iz["nz"]) - 1) + 1):
		for cx in range(maxi(a.x, 0), mini(b.x, int(iz["nx"]) - 1) + 1):
			var q := _or(iz, Vector2i(cx, cz))
			var c := cz * int(iz["nx"]) + cx
			if _uzak(q, kp) <= 4.6:
				ag[c] = minf(ag[c], 1.2)
			elif Geometry2D.is_point_in_polygon(q, al):
				kati[c] = KATI


## q'ya en yakın, değeri kod olan hücrenin ortası (en çok r hücre)
static func _yakin(iz: Dictionary, d: PackedByteArray, q: Vector2, kod: int, r := 60) -> Vector2:
	var c0 := _hz(iz, q)
	var en := INF
	var out := Vector2.INF
	for k in r:
		if k * float(iz["g"]) > en + float(iz["g"]):
			break
		for dz in range(-k, k + 1):
			for dx in range(-k, k + 1):
				if maxi(absi(dx), absi(dz)) != k:
					continue
				var c := c0 + Vector2i(dx, dz)
				if _ic(iz, c) and d[c.y * int(iz["nx"]) + c.x] == kod and _or(iz, c).distance_to(q) < en:
					en = _or(iz, c).distance_to(q)
					out = _or(iz, c)
	return out


# ---------------------------------------------------------------- ortak yardımcılar

## Haliç'in şehir kıyısında suyun başladığı x (Landmarks1453.shore_xw; z < −320)
static func _kiyi_x(ky: PackedVector2Array, z: float) -> float:
	var x := -712.0
	var en := INF
	for q in ky:
		if absf(q.y - z) < en:
			en = absf(q.y - z)
			x = q.x
	return x


## Eski şehrin 2 m'lik doluluğu: evler (CityPlan) ve anıt tabanları 2, boş 0 (AG._temiz bunu okur)
static func _ev_izgara(e: Dictionary) -> Dictionary:
	var iz := {"x0": -704.0, "z0": -1724.0, "nx": 704, "nz": 864, "g": 2.0}
	var d := PackedByteArray()
	d.resize(704 * 864)
	for h: Dictionary in e["ev"]:
		var o: Array = h["obb"]
		_kutu(iz, d, o[0], o[1], float(o[2]) + 0.6, float(o[3]) + 0.6)
	for f: Dictionary in e["ayak"]:
		if f.has("box"):
			_kutu(iz, d, f["box"][0], f["box"][1], f["box"][2], f["box"][3])
		else:
			_daire(iz, d, f["c"], float(f["r"]) * 0.7)
	for i in d.size():
		d[i] *= 2
	iz["occ"] = d
	return iz


## CityPlan'ın ara sokakları ana yola değmeden bitiyor (arası boş arsa): evden geçmeyen en yakın yerden ana yola bağlanır
static func _sehir(depo: Dictionary, pl: Dictionary, ev: Dictionary) -> void:
	var pp: PackedVector2Array = pl["p"]
	var ana: Array = []
	var ara := {}
	for i in (pl["e"] as Array).size():
		var s: Vector2i = pl["e"][i]
		if int(pl["k"][i]) < 2:
			ana.append([pp[s.x], pp[s.y], pl["w"][i], int(pl["k"][i]), [0.0, 1.0]])
		else:
			ara[s.x] = true
			ara[s.y] = true
			AG.kenar_koy(depo, pp[s.x], pp[s.y], pl["w"][i], AG.SOKAK)
	var aday: Array = []
	for i: int in ara:
		for k in ana.size():
			var n := Geometry2D.get_closest_point_to_segment(pp[i], ana[k][0], ana[k][1])
			var u := n.distance_to(pp[i])
			if u < 48.0 and u > 0.9 and AG._temiz(ev, pp[i], n):
				aday.append([u, i, k, n])
	aday.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var konan := PackedVector2Array()
	for a: Array in aday:
		var bos := true
		for q in konan:
			if q.distance_to(a[3]) < 30.0:
				bos = false
				break
		if bos:
			konan.append(a[3])
			(ana[a[2]][4] as Array).append(AG._t(ana[a[2]][0], ana[a[2]][1], a[3]))
			AG.kenar_koy(depo, pp[a[1]], a[3], 4.0, AG.SOKAK)
	for k: Array in ana:
		var t: Array = k[4]
		t.sort()
		for i in t.size() - 1:
			AG.kenar_koy(depo, (k[0] as Vector2).lerp(k[1], t[i]), (k[0] as Vector2).lerp(k[1], t[i + 1]), k[2], k[3])


static func _hucre(iz: Dictionary, d: PackedByteArray, q: Vector2) -> int:
	var c := _hz(iz, q)
	return d[c.y * int(iz["nx"]) + c.x] if _ic(iz, c) else 255


static func _kati(iz: Dictionary, kati: PackedByteArray, q: Vector2) -> bool:
	return _hucre(iz, kati, q) != ACIK


static func _daire(iz: Dictionary, kati: PackedByteArray, c: Vector2, r: float) -> void:
	var lo := _hz(iz, c - Vector2(r, r))
	var hi := _hz(iz, c + Vector2(r, r))
	for cz in range(maxi(lo.y, 0), mini(hi.y, int(iz["nz"]) - 1) + 1):
		for cx in range(maxi(lo.x, 0), mini(hi.x, int(iz["nx"]) - 1) + 1):
			if _or(iz, Vector2i(cx, cz)).distance_to(c) <= r:
				kati[cz * int(iz["nx"]) + cx] = KATI


static func _kutu(iz: Dictionary, kati: PackedByteArray, c: Vector2, u: Vector2, hu: float, hv: float) -> void:
	var r := Vector2(hu, hv).length()
	var lo := _hz(iz, c - Vector2(r, r))
	var hi := _hz(iz, c + Vector2(r, r))
	var v := Vector2(-u.y, u.x)
	for cz in range(maxi(lo.y, 0), mini(hi.y, int(iz["nz"]) - 1) + 1):
		for cx in range(maxi(lo.x, 0), mini(hi.x, int(iz["nx"]) - 1) + 1):
			var q := _or(iz, Vector2i(cx, cz)) - c
			if absf(q.dot(u)) <= hu and absf(q.dot(v)) <= hv:
				kati[cz * int(iz["nx"]) + cx] = KATI


static func _hat(iz: Dictionary, kati: PackedByteArray, pl: PackedVector2Array, r: float) -> void:
	for i in pl.size() - 1:
		var u := (pl[i + 1] - pl[i])
		if u.length() > 0.1:
			_kutu(iz, kati, (pl[i] + pl[i + 1]) * 0.5, u.normalized(), u.length() * 0.5 + r * 0.6, r)


static func _agirlik(iz: Dictionary, ag: PackedFloat32Array, pl: PackedVector2Array, r: float, w: float) -> void:
	var gec := PackedByteArray()
	gec.resize(ag.size())
	_hat(iz, gec, pl, r)
	for c in ag.size():
		if gec[c] == KATI:
			ag[c] = minf(ag[c], w)


static func _uzak(q: Vector2, pl: PackedVector2Array) -> float:
	var en := INF
	for i in pl.size() - 1:
		en = minf(en, q.distance_to(Geometry2D.get_closest_point_to_segment(q, pl[i], pl[i + 1])))
	return en


static func _ekle(en: PackedVector2Array, pl: PackedVector2Array) -> void:
	for i in pl.size() - 1:
		en.append(pl[i])
		en.append(pl[i + 1])


## a–b duvarı; kapılar (başından metre) yarı kadar açık
static func _delikli(en: PackedVector2Array, a: Vector2, b: Vector2, yerleri: Array, yari: float) -> void:
	yerleri.sort()
	var u := (b - a).normalized()
	var son := 0.0
	for y: float in yerleri:
		if y - yari > son:
			en.append(a + u * son)
			en.append(a + u * (y - yari))
		son = y + yari
	if son < a.distance_to(b):
		en.append(a + u * son)
		en.append(b)


## q'yu şehir planının en yakın düğümüne sokakla bağlar
static func _bag(depo: Dictionary, pp: PackedVector2Array, q: Vector2, en_uzak: float) -> void:
	var en := en_uzak
	var sec := -1
	for i in pp.size():
		if pp[i].distance_to(q) < en:
			en = pp[i].distance_to(q)
			sec = i
	if sec < 0:
		print("  yol_pisir: kapı sokağa bağlanamadı ", q)
	elif en > 0.9:
		AG.kenar_koy(depo, pp[sec], q, 4.0, AG.YOL)


## Zincirin iki yanı ayrı aranır; ortasından yalnız "zincir" kapısı açıkken geçilir
static func _su_yolu(depo: Dictionary, kl: Array, suz: Dictionary, suk: PackedByteArray, suc: PackedVector2Array, za: Vector2, zb: Vector2) -> void:
	_hat(suz, suk, PackedVector2Array([za, zb]), float(suz["g"]) * 0.8)
	var n := (zb - za).orthogonal().normalized() * float(suz["g"]) * 3.0
	var m := (za + zb) * 0.5
	var k := _kapi(kl, "zincir", "zincir", m)
	AG.kenar_koy(depo, m - n, m + n, 8.0, AG.SU, k)
	suc.append(m - n)
	suc.append(m + n)
	_kapsa(suz, suk, suc, 260.0, func(_q: Vector2) -> bool: return true)
	var ag := PackedFloat32Array()
	ag.resize(suk.size())
	ag.fill(1.3)
	for s: Array in patikalar(suz, suk, ag, suc, {"en_uzak": 700.0, "tol": 1.4, "tut": 60.0, "en_az_alan": 40000.0}):
		AG.kenar_koy(depo, s[0], s[1], 8.0, AG.SU)

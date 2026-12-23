extends RefCounted
## v2 Galata suru: bütün dilimler, köşe kuleleri ve dolgular P14'ün gri Ceneviz taşıyla giydirilir (düz perde, kare kule, haçlı arma, külahlı gözcü).
## Ölçü eski kurucudan okunur (IstMarmaraSur): çarpışma, yürüme yolu, merdivenler aynı kalır; eski çizim layers = 0. Kalıp: ozel_halic_suru.gd.
const G := preload("res://scripts/world/ist/semt/s2_galata.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Eski := preload("res://scripts/world/ist/semt/ozel_halic_suru.gd")
const SEMT := "Galata sur dibi"
const GIZLE := ["galata_sur"]        # eski kapı hendeği şehrin içine bakıyordu (yer kaydı devralındı)
const PARCA := ["galata_sur_dilim", "galata_sur_kule", "galata_istinat", "galata_merdiven", "kiyi_midye60", "kiyi_ust31", "galata_sur_kapi", "yol_toprak25_a", "rumeli_kalas", "kapari_a", "cali_a", "katirtirnagi_a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	G.hazirla()
	var se := IstSehir.active
	var s := Sur.new(1267)
	var uzak := {}
	var parca: Array = []
	for it: Dictionary in se.hat_items:
		if String(it.get("hat", "")) != "galata_suru":
			continue
		var id := String(it["id"])
		var xf := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
		if id.begins_with("kose_"):
			_kose(s, it, xf)
		elif id.begins_with("kdolgu_"):
			_dolgu(s, it)
		else:
			_kosu(s, xf, float(it["len"]), int(id.get_slice("_", 2)))
			parca.append([int(id.get_slice("_", 2)), xf, float(it["len"])])
		uzak[_h(it["pos"])] = true
		Eski._izle(it["holder"])
	Kur.diz(ebeveyn, s.dizim, [48.0, 144.0, 400.0])          # az tür, uzun sıra: iri hücre düğüm ve çizim sayısını düşürür
	_sur_dibi(ebeveyn, parca)
	var karisik := {}
	for it: Dictionary in se.hat_items:
		if String(it.get("hat", "")) != "galata_suru":
			karisik[_h(it["pos"])] = true
	for c in se.get_children():
		if c is MeshInstance3D and is_equal_approx((c as MeshInstance3D).visibility_range_begin, IstSehir.HAT_BEGIN):
			var h := Vector2i(floori(c.position.x / IstSehir.HAT_CELL), floori(c.position.z / IstSehir.HAT_CELL))
			if uzak.has(h) and not karisik.has(h):
				Kur.cizimi_kapat(c)
	print("S2GALATASUR modul=%d dugum=%d" % [s.dizim.size(), ebeveyn.get_child_count()])


static func _h(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / IstSehir.HAT_CELL), floori(p.z / IstSehir.HAT_CELL))


## Yüz boyunca n diş aralığı; ortalanmış dizi kemerleri tam bırakır
static func _sira(s: Sur, ad: String, xf: Transform3D, a: float, b: float, o := {}) -> void:
	var en := b - a
	if en < 0.25:
		return
	var n := maxi(1, roundi(en / G.ADIM))
	var w := en / n
	var bas := maxi(0, (G.DILIM - n) / 2)
	for i in n:
		s.koy(ad + str((bas + i) % G.DILIM), Sur.olcekli(Sur.yer(xf, a + (i + 0.5) * w, float(o.get("y", 0.0)), float(o.get("z", 0.0))), Vector3(w / G.ADIM, 1, 1)), 0.5)


## Zeminin yüz dibinden ne kadar aşağıda olduğu (≤ 0)
static func _alt(xf: Transform3D, a: float, b: float, z: Array) -> float:
	var y := INF
	for k in 5:
		for zz: float in z:
			var p := xf * Vector3(lerpf(a, b, k / 4.0), 0, zz)
			y = minf(y, IstGeo.h(p.x, p.z))
	return clampf(y - xf.origin.y, -6.0, 0.0)


static func _temel(s: Sur, xf: Transform3D, a: float, b: float, z: Array) -> void:
	var y := -0.55
	var al := _alt(xf, a, b, z)
	while al < y:
		_sira(s, "gs_temel_", xf, a, b, {"y": y})
		y -= G.SIRA


static func _midye(s: Sur, cer: Transform3D, en: float) -> void:
	var p := cer * Vector3(0, 0, 1.0)
	if IstGeo.su(p.x, p.z):
		var n := maxi(1, roundi(en / 6.0))
		for i in n:
			s.koy("kiyi_midye60", Sur.olcekli(Sur.yer(cer, -en * 0.5 + (i + 0.5) * en / n, -cer.origin.y, 0.05), Vector3(en / n / 6.0, 1, 1)))


static func _kosu(s: Sur, xf: Transform3D, L: float, no: int) -> void:
	var d := IstMarmaraSur.dims(1.0)
	var TW: float = d["TW"]
	var on: float = float(d["T"]) * 0.5 + float(d["PROJ"])
	var a := -L * 0.5
	for x: float in IstMarmaraSur.tower_xs(L, 1.0):
		_perde(s, xf, a, x - 3.4)
		s.koy("gs_kule_a" if no % 3 == 1 else "gs_kule_b", Sur.yer(xf, x, 0, 0), 0.5)
		_temel(s, xf, x - TW * 0.5, x + TW * 0.5, [-1.7, on])
		if _alt(xf, x - 4.0, x + 4.0, [on]) < -0.5:            # kulenin öne çıkan gövdesinin temeli: üç yüz
			for f: Array in [[0.0, on - 1.7, 0.0, 8.0], [4.0 - 1.7, 2.1, 90.0, 7.6], [-4.0 + 1.7, 2.1, 270.0, 7.6]]:
				_temel(s, Sur.yer(xf, x + f[0], 0, f[1], f[2]), -f[3] * 0.5, f[3] * 0.5, [1.7])
		_midye(s, Sur.yer(xf, x, 0, on + 0.45), TW)
		a = x + 3.4                                               # perde kulenin gövdesine (3,41) dayanır
	_perde(s, xf, a, L * 0.5)


static func _perde(s: Sur, xf: Transform3D, a: float, b: float) -> void:
	if b - a < 0.3:
		return
	_sira(s, "gs_perde_", xf, a, b)
	_temel(s, xf, a, b, [-1.7, 1.7])
	_midye(s, Sur.yer(xf, (a + b) * 0.5, 0, 2.55), b - a)


## Köşe kulesi (IstSurKule.kose): sekizgen; yürüme yönlerinde korkuluk açık
static func _kose(s: Sur, it: Dictionary, xf: Transform3D) -> void:
	var sz := float(it["r"])
	var h := sz * 0.5 + 0.12
	var c := sz * 0.29
	var pl := IstSehir._sade(IstGeo.yol("galata_suru"))
	var p2 := Vector2(it["pos"].x, it["pos"].z)
	var en := 0
	for i in pl.size():
		if pl[i].distance_to(p2) < pl[en].distance_to(p2):
			en = i
	var yon: Array = []
	if en > 0:
		yon.append((pl[en - 1] - pl[en]).normalized())
	if en < pl.size() - 1:
		yon.append((pl[en + 1] - pl[en]).normalized())
	var walk := float(it["walk"]) - float(it["pos"].y)
	xf.origin.y += walk - G.H                                  # yüz 12 m'dir: kot yürüme yolundan asılır
	for i in 8:
		var a := TAU * i / 8.0
		var n := Vector2(sin(a), cos(a))
		var duz := i % 2 == 0
		var uz := h if duz else (h * 2.0 - c) / sqrt(2.0)
		var kn := (h - c) * 2.0 if duz else c * sqrt(2.0)
		var cer := xf * Transform3D(Basis(Vector3.UP, a), Vector3(n.x * uz, 0, n.y * uz))
		_sira(s, "gs_yuz_", cer, -kn * 0.5, kn * 0.5)
		_temel(s, Sur.yer(cer, 0, 0, -1.7), -kn * 0.5, kn * 0.5, [1.7])
		_midye(s, Sur.yer(cer, 0, 0, 0.7), kn)
		if yon.all(func(y: Vector2) -> bool: return n.dot(y) <= 0.45):
			_sira(s, "gs_dis_", cer, -kn * 0.5, kn * 0.5)
	s.ust(Sur.yer(xf, 0, 0, h - c), h * 2.0, G.H + 0.01, (h - c) * 2.0)
	for y: float in [-1.0, 1.0]:
		s.ust(Sur.yer(xf, 0, 0, h if y > 0 else -(h - c)), (h - c) * 2.0 + c * 0.7, G.H, c)


static func _dolgu(s: Sur, it: Dictionary) -> void:
	var pl := IstSehir._sade(IstGeo.yol("galata_suru"))
	var ss: Vector2 = it["kd_s"]
	if ss.y - ss.x < 0.6:
		return
	var L: Array = [ss.x]
	var acc := 0.0
	for i in range(1, pl.size() - 1):
		acc += pl[i - 1].distance_to(pl[i])
		if acc > ss.x + 0.5 and acc < ss.y - 0.5:
			L.append(acc)
	L.append(ss.y)
	var y0 := float(it["walk"]) - G.H
	for i in L.size() - 1:
		var a: Vector2 = IstSehir._hat_nokta(pl, L[i] + 0.01)["p"]
		var b: Vector2 = IstSehir._hat_nokta(pl, L[i + 1] - 0.01)["p"]
		var m := (a + b) * 0.5
		var o := IstSehir._out((b - a).normalized(), m, "galata_suru")
		_perde(s, Transform3D(Basis(Vector3.UP, atan2(o.x, o.y)), Vector3(m.x, y0, m.y)), -a.distance_to(b) * 0.5, a.distance_to(b) * 0.5)


# ---------------------------------------------------------------- sur dibi

const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const HENDEK := 9.0                 # kule burnundan karşı duvara

## Kuzeybatı sur dibi (dışarısı): kuru hendek, karşı duvarın ardında toprak şev, kuleli kapı ve kalas köprü; hendekte ot, sur yüzünde kapari, keçiler
## Karşı duvarın arkasındaki toprak set: duvar başından kıra iner, sur boyunca kesintisiz; kapı köprüsünde açık
static func _toprak_set(d: Diz, parca: Array) -> void:
	var on := 5.9 + HENDEK
	var kol: Array = [[]]
	for q: Array in parca:
		if q[0] < 182 or q[0] > 188:
			continue
		var xf: Transform3D = q[1]
		var L: float = q[2]
		for i in 9:
			var x := L * (i / 8.0 - 0.5)
			var kapi: bool = q[0] == 185
			if kapi and x > 0.01:
				if not (kol[-1] as Array).is_empty():
					kol.append([])
				continue
			var s: Array = []
			var pay := 1.0
			if (kapi and x > -0.01) or (q[0] == 182 and i == 0) or (q[0] == 188 and i == 8):
				pay = 0.05
			for z: Array in [[0.3, 1.70], [1.4, 1.78], [2.8, 1.36], [4.6, 0.72], [6.6, 0.22], [8.2, -0.25]]:
				var p := xf * Vector3(x, 0, on + float(z[0]) + 0.25 * sin(x * 1.7 + z[0]))
				s.append(Vector3(p.x, d.h(p.x, p.z) + float(z[1]) * pay + 0.05 * sin(p.x * 2.1) * sin(p.z * 1.7), p.z))
			kol[-1].append([(xf * Vector3(x, 0, 0)).x, s])
	for i in kol.size():
		var l: Array = kol[i]
		if l.size() < 2:
			continue
		l.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var ad := "gs_set_%d" % i
		G.toprak(ad, l.map(func(q: Array) -> Array: return q[1]))
		d.dizim.append([{"id": ad, "semt": SEMT, "parca": ad, "k": 0, "ton": 0.5}, Transform3D.IDENTITY])


static func _sur_dibi(ebeveyn: Node3D, parca: Array) -> void:
	var d := Diz.new(SEMT, 97)
	_toprak_set(d, parca)
	for q: Array in parca:
		var xf: Transform3D = q[1]
		var L: float = q[2]
		var no: int = q[0]
		if no < 182 or no > 188:
			continue
		var don := rad_to_deg(xf.basis.get_euler().y)
		var on := 5.9 + HENDEK
		var kapi := no == 185
		for i in 2:
			var x := (i - 0.5) * L * 0.5
			if kapi and i == 1:
				continue
			var p := xf * Vector3(x, 0, on)
			var y := d.h(p.x, p.z)
			d.koy("galata_istinat", p.x, p.z, don + 180.0, {"y": y - 1.9, "olcek": Vector3(L * 0.5 / 6.0 * 1.01, 1, 1), "ton": 0.4})
			for s in 26:                                         # setin üstü ot ve çalı: kot, _toprak_set kesitinin aynısı
				var o := d.r.randf_range(0.5, 8.0)
				var c := xf * Vector3(x + d.r.randf_range(-3.2, 3.2), 0, on + o)
				var ust := 1.72 if o < 1.6 else lerpf(1.72, -0.2, clampf((o - 1.6) / 6.4, 0.0, 1.0))
				d.bitki(["ot_kuru", "ot_a", "ot_d", "ot_b", "ot_kuru", "ot_a", "katirtirnagi", "ot_d", "cali"][s % 9], c.x, c.z, {"dy": ust - 0.1, "olcek": 1.25 if not s % 9 in [6, 8] else 0.65})
		for s in 16:
			var c := xf * Vector3(d.r.randf_range(-L * 0.5, L * 0.5), 0, d.r.randf_range(3.0 if s % 3 else 6.4, on - 0.7))
			d.bitki(["ot_b", "ot_d", "ot_a", "ot_kuru", "ot_b", "cali", "ot_d"][s % 7], c.x, c.z, {"olcek": 1.3 if s % 7 != 5 else 0.7})
		if no % 2 == 0:
			var c := xf * Vector3(-L * 0.36, 0, 1.75)
			d.koy("kapari_a", c.x, c.z, don, {"y": xf.origin.y + 3.1 + (no % 3) * 1.4, "olcek": 1.4})
		if kapi:
			var g := xf * Vector3(L * 0.25 + 0.6, 0, 0.6)
			d.koy("galata_sur_kapi", g.x, g.z, don + 180.0, {"carp": "ekle", "otur": "max"})
			for q2: float in [5.6, 7.8, 10.0, 12.2, 14.4]:
				var c := xf * Vector3(L * 0.25 + 0.6, 0, q2)
				d.koy("rumeli_kalas", c.x, c.z, don, {"olcek": Vector3(1.6, 1.0, 1.9), "dy": 0.12 + (q2 - 5.6) * 0.17})
	for q: Array in [[-268.0, -693.0, 3], [-236.0, -702.0, 4]]:
		d.suru("keci", q[0], q[1], 3.0, q[2], 60.0)
	d.bitir(ebeveyn)

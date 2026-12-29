class_name GalataView
extends RefCounted
## Uzaktan (80–200 m) görülen Galata (1453): tepeye tırmanan Ceneviz kasabası. Sıkışık evler (kiremit çatı, gece
## yanan pencereler), yamaca tırmanan surlar ve burçlar, rıhtım ve direkler, tepede Galata Kulesi (Christea Turris:
## taş gövde, mazgallı şerefe, konik külah, Ceneviz bayrağı). Bütün parçalar tek birleşik ağda (Dressing): ucuz.
##
## hf(x, z): zemin yüksekliği. tower_xz: kulenin yeri; top_y: kule ucundaki fenerin yüksekliği (tespit noktası).
## center_xz / radius: kasabanın merkezi ve yarıçapı (surlar bu çemberde); sea_y: deniz seviyesi (rıhtım için).

const STONE := Color("6e6a64")
const STONE_DARK := Color("4e4b48")
const ROOF := Color("7a3a2c")
const WIN := Color("ffc870")


## houses: verilirse (tek harita: HornWorld) evler kutu olarak çizilmez; yerleri [{c, yaw, v, away}] listesiyle bu işleve
## verilir (CityHouses.build: Galata bölümündeki ve şehirdeki evlerle aynı Kit evleri, üç ayrıntı katmanı). Evler
## birbirine girmesin diye 11 m'den yakın olanı atılır.
## yeni_sur (TUR 15; yalnız HornWorld "springs" bölgesi, 17o): surlar ve burçlar deniz suru kaleminin uzak katmanıyla
## (deniz_set.uzak_parca_uclu / uzak_kule, tek ağ, sur_doku tur 1); yamaca ≤ 8 m'lik düz tepeli basamaklarla tırmanır,
## dipleri en alçak zeminin 2 m altında. Rastgele dizi eskisi kadar tüketilir (rıhtım ve gemiler aynı yerde).
## uc: {dilim: başlangıç noktası} — bölgenin kendi suruna bağlanan dilim çemberden değil o noktadan başlar (Galata'nın batı ucu)
static func build(parent: Node3D, hf: Callable, tower_xz: Vector2, top_y: float, center_xz: Vector2, radius: float,
		sea_y := 0.0, seed := 1453, night := true, keep: Array = [], houses := Callable(), yeni_sur := false, uc := {}) -> void:
	var hl: Array = []
	var free := func(x: float, z: float, m: float) -> bool:
		for r: Rect2 in keep:
			if r.grow(m).has_point(Vector2(x, z)):
				return false
		return true
	var d := Dressing.new(seed)
	var gl := Dressing.new(seed)      # ışıklar ayrı düğümde: gün doğunca söner (Flame.GECE_ALEV), akşam yanar
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var plasters := [Color("8a8272"), Color("7e6e5e"), Color("927a66"), Color("857e70"), Color("6e6658")]
	if not night:
		plasters = [Color("e8d8b8"), Color("d8b890"), Color("c8a888"), Color("e0c8a8"), Color("d0b8a0")]
	# --- Evler: merkezden dışa, zemin denizin üstündeyse; kuleye çok yakın olmasın
	var placed := 0
	var tries := 0
	while placed < 240 and tries < 3000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius * 0.95
		var x := center_xz.x + cos(a) * r
		var z := center_xz.y + sin(a) * r
		var gy: float = hf.call(x, z)
		if gy < sea_y + 0.6:
			continue
		if Vector2(x, z).distance_to(tower_xz) < 7.0 or not free.call(x, z, 4.0):
			continue
		var w := rng.randf_range(3.5, 6.0)
		var dp := rng.randf_range(3.5, 6.0)
		var h := rng.randf_range(4.5, 9.0)
		var yaw := rng.randf_range(-12, 12) + (90.0 if rng.randf() < 0.5 else 0.0)
		var c: Color = plasters[rng.randi() % plasters.size()]
		var base := gy - 1.5          # yamaçta gömülsün (alt boşluk kalmasın)
		var hh := h + 1.5
		if houses.is_valid():
			var near := false
			for o: Dictionary in hl:
				if (o["c"] as Vector2).distance_to(Vector2(x, z)) < 11.0:
					near = true
			for k in rng.randi_range(1, 3):
				rng.randf(); rng.randf(); rng.randf(); rng.randf()
			if not near:
				var yr := deg_to_rad(yaw)
				# Sokak yönü: cephe merkezden dışa değil yamaç boyunca (eve sokaktan girilir)
				hl.append({"c": Vector2(x, z), "yaw": yr, "v": [0, 1, 3, 4][int(absf(x * 7.0 + z * 3.0)) % 4], "away": Vector2(cos(yr), -sin(yr))})
			placed += 1
			continue
		d.box(Vector3(w, hh, dp), Vector3(x, base + hh * 0.5, z), c, Vector3(0, yaw, 0))
		d.prism(Vector3(w + 0.6, 1.6, dp + 0.6), Vector3(x, base + hh + 0.8, z), ROOF.lightened(rng.randf() * 0.1), Vector3(0, yaw, 0))
		# Pencereler: gece bir kısmı yanar (sıcak ışık), gündüz koyu
		var wn := rng.randi_range(1, 3)
		var fb := Basis(Vector3.UP, deg_to_rad(yaw))
		for k in wn:
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var off := fb * Vector3(rng.randf_range(-w * 0.35, w * 0.35), 0, side * (dp * 0.5 + 0.03))
			var wy := base + 1.5 + rng.randf_range(1.2, h - 1.5)
			if night and rng.randf() < 0.55:
				gl.glow(Vector3(0.62, 0.82, 0.11), Vector3(x, wy, z) + off, WIN)
			d.box(Vector3(0.6, 0.8, 0.08), Vector3(x, wy, z) + off, Color("1a1814"), Vector3(0, yaw, 0))
		placed += 1
	# --- Surlar: kasabayı çeviren çember (yamaca tırmanır), her 22 m'de bir burç; denizde kalan dilimler atlanır
	var seg := 40
	var yeni_ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new() if yeni_sur else null
	var kati: Array = []      # bölümün sokağına bağlanan dilim ve burcu katıdır (dibinden yüzen, içine giriyordu)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0: Vector2 = uc[i] if uc.has(i) else center_xz + Vector2(cos(a0), sin(a0)) * radius
		var p1 := center_xz + Vector2(cos(a1), sin(a1)) * radius
		var mid := (p0 + p1) * 0.5
		var gy: float = hf.call(mid.x, mid.y)
		if not uc.has(i) and (gy < sea_y - 0.5 or not free.call(mid.x, mid.y, 3.0)):
			continue
		var gy0 := maxf(gy, sea_y)
		var ln := p0.distance_to(p1) + 0.4
		var yaw := rad_to_deg(atan2(p1.x - p0.x, p1.y - p0.y)) + 90.0
		var wh := 4.5
		if yeni_ag != null:
			_sur_yeni(yeni_ag, hf, p0, p1, center_xz, sea_y, wh, kati if uc.has(i) else [])
		else:
			var dirv := (p1 - p0).normalized()
			var par := maxi(1, ceili(ln / 26.0))      # uzun bağlantı dilimi basamaklanır: her parça kendi zemininde
			for b in par:
				var bm := p0.lerp(p1, (b + 0.5) / par)
				var by := gy0 if par == 1 else maxf(float(hf.call(bm.x, bm.y)), sea_y)
				d.box(Vector3(ln / par + (0.4 if par > 1 else 0.0), wh + 2.0, 1.8), Vector3(bm.x, by - 2.0 + (wh + 2.0) * 0.5, bm.y), STONE, Vector3(0, yaw, 0))
				# Mazgallar
				for k in int(ln / par / 1.6):
					var q := p0.lerp(p1, float(b) / par) + dirv * (0.8 + k * 1.6)
					d.box(Vector3(0.7, 0.8, 1.9), Vector3(q.x, by + wh + 0.4, q.y), STONE, Vector3(0, yaw, 0))
		if i % 3 == 0:
			if uc.has(i):
				gy0 = maxf(float(hf.call(p0.x, p0.y)), sea_y)
			var glow_y := gy0 + wh + 3.3
			if yeni_ag != null:
				glow_y = _kule_yeni(yeni_ag, hf, p0, deg_to_rad(yaw), sea_y, wh, kati if uc.has(i) else []) + 0.25
			else:
				d.box(Vector3(3.6, wh + 4.0, 3.6), Vector3(p0.x, gy0 - 2.0 + (wh + 4.0) * 0.5, p0.y), STONE_DARK, Vector3(0, yaw, 0))
				for k in 4:
					var o := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(-1.4 + (k % 2) * 2.8, 0, -1.4 + (k / 2) * 2.8)
					d.box(Vector3(0.8, 0.8, 0.8), Vector3(p0.x, gy0 + wh + 2.4, p0.y) + o, STONE_DARK)
			if rng.randf() < 0.6:
				gl.glow(Vector3(0.5, 0.5, 0.5), Vector3(p0.x, glow_y, p0.y), Color("ffb050"))
	if yeni_ag != null:
		var mi: MeshInstance3D = yeni_ag.mesh_ekle(parent, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "GalataSurYeni")
		if mi:
			mi.visibility_range_end = 1200.0
		if not kati.is_empty():
			var body := StaticBody3D.new()
			body.name = "GalataSurKati"
			body.set_meta("wall", true)
			body.set_meta("no_climb", true)
			for k: Array in kati:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = k[1]
				cs.shape = bs
				cs.transform = k[0]
				body.add_child(cs)
			parent.add_child(body)
		print("DENIZSET galataview GalataSurYeni ucgen=%d" % yeni_ag.n)
	# --- Rıhtım: deniz kıyısında ahşap iskele, fenerler, demirli gemilerin direkleri (tek haritada _rihtim: yanına gidiliyor)
	var quay := 0
	if houses.is_valid():
		_rihtim(parent, d, hf, center_xz, radius, sea_y, free)
	for i in (0 if houses.is_valid() else 72):
		var a := TAU * i / 72.0
		var p := center_xz + Vector2(cos(a), sin(a)) * radius * 1.12
		var gy: float = hf.call(p.x, p.y)
		if absf(gy - sea_y) > 1.5 or quay > 14 or not free.call(p.x, p.y, 14.0):
			continue
		quay += 1
		d.box(Vector3(6.0, 0.4, 2.2), Vector3(p.x, sea_y + 0.5, p.y), Color("4a3422"), Vector3(0, rad_to_deg(-a), 0))
		if quay % 3 == 0:
			gl.glow(Vector3(0.35, 0.45, 0.35), Vector3(p.x, sea_y + 1.8, p.y), Color("ffc060"))
		if quay % 2 == 0:
			var mp := center_xz + Vector2(cos(a), sin(a)) * (radius * 1.12 + rng.randf_range(6.0, 12.0))
			d.cyl(0.18, 11.0, Vector3(mp.x, sea_y + 5.5, mp.y), Color("2e2620"), Vector3.ZERO, 5)
			d.box(Vector3(0.12, 0.12, 5.0), Vector3(mp.x, sea_y + 8.5, mp.y), Color("2e2620"), Vector3(0, rad_to_deg(-a) + rng.randf_range(-20, 20), 20))
			d.box(Vector3(9.0, 1.4, 2.6), Vector3(mp.x, sea_y + 0.4, mp.y), Color("2a1e16"), Vector3(0, rad_to_deg(-a) + 90.0, 0))
	if not hl.is_empty():
		houses.call(hl)
	if not free.call(tower_xz.x, tower_xz.y, 2.0):
		_isiklar(gl, parent)
		d.build(parent)            # kule bölgenin kendisinde (Bölüm 27)
		return
	# --- Galata Kulesi: taş gövde, şerefe (çıkma + mazgal), konik külah, bayrak; fener top_y'de (külah altında, şerefede)
	var ty: float = hf.call(tower_xz.x, tower_xz.y) - 1.0
	var gallery_y := top_y - 1.2
	var body_h := gallery_y - ty
	d.cyl(4.2, body_h, Vector3(tower_xz.x, ty + body_h * 0.5, tower_xz.y), STONE, Vector3.ZERO, 14)
	for k in 3:   # kat bantları
		d.cyl(4.35, 0.4, Vector3(tower_xz.x, ty + body_h * (0.3 + k * 0.22), tower_xz.y), STONE_DARK, Vector3.ZERO, 14)
	for k in 8:   # dar pencereler (gece bazıları yanar)
		var a := TAU * k / 8.0 + 0.3
		var wp := Vector3(tower_xz.x + cos(a) * 4.22, ty + body_h * (0.45 + (k % 3) * 0.14), tower_xz.y + sin(a) * 4.22)
		if k % 2 == 0:
			gl.glow(Vector3(0.53, 1.23, 0.53), wp, WIN)
		d.box(Vector3(0.5, 1.2, 0.5), wp, Color("1a1814"))
	d.cyl(5.2, 1.0, Vector3(tower_xz.x, gallery_y - 0.5, tower_xz.y), STONE_DARK, Vector3.ZERO, 16)   # şerefe çıkması
	for k in 14:
		var a := TAU * k / 14.0
		d.box(Vector3(0.9, 1.1, 0.5), Vector3(tower_xz.x + cos(a) * 5.0, gallery_y + 0.55, tower_xz.y + sin(a) * 5.0), STONE, Vector3(0, rad_to_deg(-a) + 90.0, 0))
	d.cyl(3.6, 3.0, Vector3(tower_xz.x, gallery_y + 1.5, tower_xz.y), STONE, Vector3.ZERO, 14)          # şerefe odası
	d.cyl(4.4, 7.5, Vector3(tower_xz.x, gallery_y + 3.0 + 3.75, tower_xz.y), Color("3c4250"), Vector3.ZERO, 14, 0.02)   # külah
	d.cyl(0.08, 3.0, Vector3(tower_xz.x, gallery_y + 11.5, tower_xz.y), Color("2a2a2a"), Vector3.ZERO, 4)
	d.box(Vector3(0.04, 1.2, 1.9), Vector3(tower_xz.x, gallery_y + 12.3, tower_xz.y + 0.95), Color("f0ece4"))   # Ceneviz bayrağı
	d.box(Vector3(0.05, 1.2, 0.26), Vector3(tower_xz.x, gallery_y + 12.3, tower_xz.y + 0.95), Color("c8262f"))
	d.box(Vector3(0.05, 0.24, 1.9), Vector3(tower_xz.x, gallery_y + 12.3, tower_xz.y + 0.95), Color("c8262f"))
	_isiklar(gl, parent)
	d.build(parent)


static func _isiklar(gl: Dressing, parent: Node3D) -> void:
	var n := gl.build(parent)
	n.name = "GalataIsiklari"
	n.add_to_group(Flame.GECE_ALEV)
	n.visible = Flame._day < 0.5


## Galata limanı (tek harita): kıyı çizgisi boyunca suya uzanan ahşap iskeleler, üstlerinde yük ve fener direği, bağlı
## kayıklar, açıkta demirli Ceneviz nefleri. Eskiden iskeleler sur çemberine bağlıydı; kıyı o çembere yalnız iki yerde
## değdiği için liman iki kısa kalastan ibaretti. Bölgenin kendi rıhtımı (keep) boş bırakılır.
static func _rihtim(parent: Node3D, d: Dressing, hf: Callable, c: Vector2, radius: float, sea_y: float, bos: Callable) -> void:
	var DON = load("res://scripts/level/donanma.gd")
	var HW = load("res://scripts/world/horn_world.gd")
	var kayik := {"row": [], "fisher": []}
	var nef: Array = []
	var gemi: bool = Landmarks1453.italian_ships(parent)
	var gy := sea_y + 1.05
	var n := 0
	for i in 8:
		var z := c.y - radius + 18.0 + i * (2.0 * radius - 36.0) / 7.0
		# Su çizgisi (xs) ve zeminin güverte yüksekliğine ulaştığı yer (xk)
		var xs: float = World1453.horn_n_x(z) + 14.0
		while xs > c.x and float(hf.call(xs, z)) < sea_y:
			xs -= 0.5
		var xk := xs
		while xk > xs - 16.0 and float(hf.call(xk, z)) < gy - 0.1:
			xk -= 0.5
		if not bos.call(xs, z, 26.0):
			continue
		var L := 13.0 + xs - xk
		var ort := Vector3(xk + L * 0.5, gy, z)
		var kz: Array = []
		var k := -L * 0.5 + 1.2 + (xs - xk)
		while k < L * 0.5:
			kz.append(k)
			k += 3.4
		var isk: Node3D = DON.iskele(parent, ort, 3.0, L, kz, 31 + i)
		isk.name = "GalataIskele%d" % i
		isk.rotation.y = PI * 0.5      # iskelenin boyu (yerel z) suya, +x'e
		for g in isk.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 900.0
		d.at(Vector3.ZERO)
		d.solid(Vector3(L, 0.5, 3.0), ort - Vector3(0, 0.25, 0))
		d.at(ort + Vector3(-1.0, 0, 0.55))
		match n % 4:
			0: d.barrels(Vector3.ZERO)
			1: d.sacks(Vector3.ZERO)
			2: d.crates(Vector3.ZERO)
			_: d.net(Vector3.ZERO)
		d.at(ort + Vector3(L * 0.5 - 0.35, 0, -1.2))      # iskele başında fener direği
		d.cyl(0.06, 2.35, Vector3(0, 1.17, 0), Color("4a3422"), Vector3.ZERO, 8)
		d.wall_lantern(1.9)
		d.at(Vector3.ZERO)
		var su := Vector3(xs + 7.0, sea_y, z)
		(kayik["fisher" if n % 3 == 2 else "row"] as Array).append(Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.08 * (n % 3 - 1)), su + Vector3(0, 0, 2.9)))
		if n % 2 == 0:
			(kayik["row"] as Array).append(Transform3D(Basis(Vector3.UP, -PI * 0.5 + 0.06), su + Vector3(1.5, 0, -2.9)))
		if gemi and n % 2 == 1 and bos.call(xs + 34.0, z, 18.0):
			nef.append(Transform3D(Basis(Vector3.UP, (n % 3 - 1) * 0.18), Vector3(xs + 34.0, sea_y, z + 10.0)))
		n += 1
	var yk: Array = []
	for tur: String in kayik:
		if (kayik[tur] as Array).is_empty():
			continue
		DON.gemi_kume(parent, kayik[tur], "kayik", HW.KAYIK_DUZ, Landmarks1453.ship_mesh(tur), Landmarks1453.ship_material(), 160.0, 900.0, 160.0, "GalataKayik")
		for t: Transform3D in kayik[tur]:
			yk.append(t * HW.KAYIK_DUZ)
	if not yk.is_empty():
		DON.gemi_katisi(parent, yk, "kayik")
	if not nef.is_empty():
		DON.gemi_kume(parent, nef, "koka_demirli", HW.NEF_DUZ, Landmarks1453.ship_mesh("carrack_genoa"), Landmarks1453.ship_material(), 430.0, 1400.0, 130.0, "GalataNef")


## TUR 15: Galata surunun bir dilimi (p0 → p1) yeni kalemle: ≤ 8 m'lik düz tepeli basamaklar. Her basamağın tabanı altındaki
## en alçak zemin (dip 2 m daha aşağıda: havada kalmaz), tepesi en yüksek zeminin (denizde deniz seviyesinin) wh üstü.
## Dış yüz (kaide) kasabanın dışına bakar.
static func _sur_yeni(ag, hf: Callable, p0: Vector2, p1: Vector2, center: Vector2, sea_y: float, wh: float, kati: Array) -> void:
	var DZ = load("res://scripts/world/ist/deniz_set.gd")
	var L := p0.distance_to(p1)
	var m := maxi(1, int(ceil(L / 8.0)))
	var dv := (p1 - p0) / L
	for j in m:
		var a := p0.lerp(p1, float(j) / m) - dv * 0.2
		var b := p0.lerp(p1, float(j + 1) / m) + dv * 0.2
		var out := ((a + b) * 0.5 - center).normalized()
		var lo := INF
		var hi := -INF
		for t in 5:
			var q := a.lerp(b, t / 4.0)
			for o: float in [-1.25, 1.25]:
				var g: float = hf.call(q.x + out.x * o, q.y + out.y * o)
				lo = minf(lo, g)
				hi = maxf(hi, g)
		var top := maxf(hi, sea_y) + wh
		DZ.uzak_parca_uclu(ag, Vector3(a.x, lo, a.y), Vector3(b.x, lo, b.y), 1.8, top - lo, -2.0, Vector3(out.x, 0, out.y))
		var tb := Basis(Vector3.UP, atan2(dv.x, dv.y))
		var on := Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
		kati.append([Transform3D(tb, on + Vector3(0, (top + 1.0 + lo - 2.0) * 0.5, 0)), Vector3(1.8, top + 3.0 - lo, a.distance_to(b))])
		kati.append([Transform3D(tb, on + Vector3(out.x, 0, out.y) * 0.8 + Vector3(0, lo - 0.65, 0)), Vector3(0.9, 2.7, a.distance_to(b))])      # taşan kaidesi


## TUR 15: Galata burcu (p: eski kutu burcun yeri) yeni kalemle (deniz_set.uzak_kule, 4,4 m pahlı kare): tabanı ayak izinin
## en alçak zemini, terası en yüksek zeminin wh + 2 m üstü (sur tepesinden yüksek). Döner: teras korkuluğunun tepesi (y).
static func _kule_yeni(ag, hf: Callable, p: Vector2, yaw: float, sea_y: float, wh: float, kati: Array) -> float:
	var lo := INF
	var hi := -INF
	for k in 9:
		var o := Vector2((k % 3 - 1) * 2.5, (k / 3 - 1) * 2.5)
		var g: float = hf.call(p.x + o.x, p.y + o.y)
		lo = minf(lo, g)
		hi = maxf(hi, g)
	var th := maxf(hi, sea_y) + wh + 2.0 - lo
	load("res://scripts/world/ist/deniz_set.gd").uzak_kule(ag, Vector3(p.x, lo, p.y), 4.4, th, -2.0, yaw)
	kati.append([Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, lo + (th - 0.9) * 0.5, p.y)), Vector3(4.6, th + 3.1, 4.6)])
	return lo + th + 1.1

class_name Landmarks1453
extends RefCounted
## 1453'te ayakta olan tarihî yapılar (docs/CITY_LIFE.md §2): veri ve low-poly modeller (Dressing ilkelleri; birleşik
## ağlar WorldWalk ile katılaşır). Dünya koordinatında (World1453.LANDMARKS). Bir kısmı başka yerde kurulur ("var"):
## Ayasofya, Hipodrom'un duvarları ve dikilitaşı, Konstantin Sütunu, Büyük Saray terasları (HornWorld), Havariyun ve
## Bozdoğan Kemeri (HornWorld._monuments), Tekfur Sarayı (HornWorld._blachernae), Galata Kulesi (GalataView); burada
## onlara yalnız eksik parçalar eklenir (Hipodrom'un oturma basamakları, Örme Dikilitaş, sphendone; sarayın yıkıntıları;
## Konstantin Forumu'nun revakı).
## CityPlan anıtların tabanını (r ya da box) sokaktan ve evden boş bırakır. Bölümün oynanış alanına (keep) giren yapı
## kurulmaz.

const BRICK := Color("b46a4e")
const BRICK2 := Color("a85c44")
const WARM := Color("c88a64")
const STONE := Color("cdbd9e")
const LIGHT := Color("e2d6bc")
const MARBLE := Color("e8e2d4")
const LEAD := Color("7a8594")
const TILE := Color("a0503a")
const BRONZE := Color("8a6a3a")
const GOLD := Color("d8b040")
const DARK := Color("2a2228")
const WOOD := Color("6a4a2c")
const PORPHYRY := Color("7a3040")

## [anahtar, LANDMARKS anahtarı, taban yarıçapı, kurulu mu (başka yerde), gözcü noktası yüksekliği (yoksa 0)]
const DATA := [
	["ayasofya", "ayasofya", 42.0, true, 24.6],          # gözcü: yerdeki Ayasofya'nın kubbesi (World1453.AYA_DOME_TOP)
	["aya_irini", "aya_irini", 26.0, false, 0.0],
	["augustaion", "augustaion", 22.0, false, 31.0],
	["cistern", "cistern", 7.0, false, 0.0],
	["hippodrome", "hippodrome", 60.0, true, 0.0],
	["great_palace", "great_palace", 40.0, true, 0.0],
	["forum_constantine", "column", 24.0, true, 29.2],   # gözcü: sütunun tepesi (ByzCity.COLUMN_TOP)
	["forum_tauri", "forum_tauri", 28.0, false, 34.4],
	["aqueduct", "aqueduct_a", 20.0, true, 0.0],
	["apostles", "apostles", 28.0, true, 0.0],
	["pantokrator", "pantokrator", 30.0, false, 0.0],
	["khora", "khora", 18.0, false, 0.0],
	["pammakaristos", "pammakaristos", 18.0, false, 0.0],
	["studios", "studios", 30.0, false, 0.0],
	["golden_gate", "golden_gate", 24.0, false, 0.0],
	["harbor_theodosius", "harbor_theodosius", 30.0, false, 0.0],
	["harbor_kontoskalion", "harbor_kontoskalion", 30.0, false, 0.0],
	["quay_venice", "quay_venice", 26.0, false, 0.0],
	["quay_amalfi", "quay_amalfi", 26.0, false, 0.0],
	["quay_genoa", "quay_genoa", 26.0, false, 0.0],
	["tekfur", "blachernae", 18.0, true, 0.0],
	["blachernae_palace", "blachernae_palace", 18.0, false, 0.0],
	["galata_tower", "galata_tower", 8.0, true, 0.0],
]
## Marmara kıyı surunun yönü (kara surlarının güney ucundan burna) ve denize bakan normali
const SHORE_DIR := Vector2(-0.6071, -0.7946)
const SEA_N := Vector2(0.7946, -0.6071)


## Bütün yapılar: {"key", "name_key", "info_key", "pos": Vector3 (y = görünen yüzey), "r": float} ve varsa
## "view": Vector3 (gözcü noktası: tepesinde durulan yer, dünya)
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Array in DATA:
		var p := _pos(d[0], d[1])
		var y := World1453.surface_h(p.x, p.z)
		var e := {"key": d[0], "name_key": "LM_%s_NAME" % String(d[0]).to_upper(), "info_key": "LM_%s_INFO" % String(d[0]).to_upper(),
			"pos": Vector3(p.x, y, p.z), "r": d[2]}
		if float(d[4]) > 0.0:
			e["view"] = Vector3(p.x, y + float(d[4]), p.z)
		if d[0] == "galata_tower":
			e["view"] = Vector3(p.x, World1453.galata_top(p) - 1.2, p.z)
		elif d[0] == "aqueduct":
			e["view"] = Vector3(p.x, 20.3, p.z)
		out.append(e)
	return out


static func _pos(key: String, lm: String) -> Vector3:
	if key == "aqueduct":
		return ((World1453.LANDMARKS["aqueduct_a"] as Vector3) + (World1453.LANDMARKS["aqueduct_b"] as Vector3)) * 0.5
	return World1453.LANDMARKS[lm]


## Şehir planı için tabanlar (dünya x, z): {"c": Vector2, "r": float} ya da yönlü dikdörtgen "box": [orta, u, yarı u, yarı v]
static func footprints() -> Array:
	var out: Array = []
	for d: Array in DATA:
		var p := _pos(d[0], d[1])
		if not World1453.in_city(p.x, p.z):
			continue
		var c := Vector2(p.x, p.z)
		var f := {"key": d[0], "c": c, "r": d[2]}
		match String(d[0]):
			"ayasofya":
				f["box"] = [c, Vector2.RIGHT, 40.0, 44.0]
			"hippodrome":
				f["box"] = HornWorld._hipo().taban()
			"great_palace":
				f["box"] = HornWorld._hipo().saray_taban()
			"apostles":
				f["box"] = [c, Vector2.RIGHT, 26.0, 26.0]
			"aqueduct":
				var a: Vector3 = World1453.LANDMARKS["aqueduct_a"]
				var b: Vector3 = World1453.LANDMARKS["aqueduct_b"]
				var u := Vector2(b.x - a.x, b.z - a.z)
				f["box"] = [c, u.normalized(), u.length() * 0.5 + 4.0, 5.0]
			"studios":
				f["box"] = [c, SHORE_DIR, 32.0, 15.0]
			"golden_gate":
				f["box"] = [c + Vector2(0, -2.0), Vector2.RIGHT, 24.0, 10.0]
			"aya_irini":
				f["box"] = [c + Vector2(0, 5.0), Vector2.RIGHT, 19.0, 35.0]      # avlusu dahil (26 m'lik daire avluyu dışarıda bırakıyordu)
		out.append(f)
	return out


# ---------------------------------------------------------------- kurulum

## Yeni yapıları kurar (free(x, z, pay): bölümün oynanış alanı dışı mı). Döner: dünyada duran yapıların anahtarları
## (başka yerde kurulanlar dahil); parent'a "landmarks1453" metası olarak da yazılır.
static func build(parent: Node3D, free: Callable, region := "") -> Array[String]:
	var d := Dressing.new(1453)
	d.chunk = 240.0
	var built: Array[String] = []
	for e: Dictionary in all():
		var key: String = e["key"]
		var p: Vector3 = e["pos"]
		if key in IstSehir.replaced(region):       # İstanbul 1453: yerine scripts/world/ist parçası kuruluyor (IstSehir)
			built.append(key)
			continue
		var existing := false
		for row: Array in DATA:
			if row[0] == key:
				existing = row[3]
		# Başka yerde kurulanlar (bölümün kendi sahnesindekiler dahil) hep durur; Tekfur'u Blakherna bölümü kendi kurar
		if existing:
			if key != "tekfur" or region != "blachernae":
				built.append(key)
			if key != "forum_constantine":
				continue
		# Büyük tabanlarda keep'e uzaklık yapının kendi genişliğiyle ölçülür (Hipodrom'un duvarları ±44 m)
		if not free.call(p.x, p.z, minf(float(e["r"]), 40.0)):
			continue
		var ok := not existing
		match key:
			"aya_irini":
				_aya_irini(d, p)
			"augustaion":
				_augustaion(d, p)
			"cistern":
				_cistern(d, p)
			"forum_constantine":
				_forum_constantine(d, p)
			"forum_tauri":
				_forum_tauri(d, p)
			"pantokrator":
				_pantokrator(d, p)
			"khora":
				_khora(d, p)
			"pammakaristos":
				_pammakaristos(d, p)
			"studios":
				_studios(d, p)
			"golden_gate":
				_golden_gate(d, p)
			"harbor_theodosius", "harbor_kontoskalion":
				load("res://scripts/world/liman1453.gd").kur(parent, d, p, key == "harbor_kontoskalion")
				if key == "harbor_kontoskalion":      # ambar (surun içi)
					var wp := Vector2(p.x, p.z) - SEA_N * 4.0 - SHORE_DIR * 28.0
					_frame(d, Vector3(wp.x, 0, wp.y), 12.0, atan2(SHORE_DIR.x, SHORE_DIR.y), Vector2(12.0, 26.0))
					_warehouse(d, Vector3.ZERO, 24.0, 10.0, 8.0)
					d.at(Vector3.ZERO)
			"quay_venice":
				_quay(d, p, "venice")
			"quay_amalfi":
				_quay(d, p, "amalfi")
			"quay_genoa":
				_quay(d, p, "genoa")
			"blachernae_palace":
				_blachernae_palace(d, p, region == "horn_bridge")      # 18b surundan 30 m: sura bakan yüzleri yakın ayrıntılı
		if ok:
			built.append(key)
	_furnish(d, free, parent, "forum_arcadii" in IstSehir.replaced(region))
	d.build(parent)
	_place_quay_ships(parent)
	parent.set_meta("landmarks1453", built)
	return built


## Tabanın en alçak ve en yüksek yüzeyi (r yarıçapında)
static func _ground(c: Vector3, r: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for k in 9:
		var o := Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 8.0) * r
		var y := World1453.surface_h(c.x + o.x, c.z + o.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return Vector2(lo, hi)


## Yapının çerçevesi: taban yüksekliği (yamaçta en yüksek köşe ile en alçak arası) ve gerekiyorsa taş kaide
## oz: kaidenin ortası (yerel z); yapı merkezine göre bir yana uzuyorsa
static func _frame(d: Dressing, c: Vector3, r: float, yaw := 0.0, size := Vector2.ZERO, oz := 0.0) -> float:
	var g := _ground(c, r)
	var y0 := lerpf(g.x, g.y, 0.6)
	d.at(Vector3(c.x, y0, c.z), yaw)
	if g.y - g.x > 0.6:
		var s := size if size != Vector2.ZERO else Vector2(r * 1.6, r * 1.6)
		var bot := g.x - 1.0 - y0
		d.box(Vector3(s.x, 0.25 - bot, s.y), Vector3(0, (0.25 + bot) * 0.5, oz), STONE.darkened(0.12))
	return y0


## p'de (yerel) duran, yaw_deg'e bakan alt çerçevede çizer; bitince eski çerçeveye dönülür
static func _alt(d: Dressing, p: Vector3, yaw_deg: float, ciz: Callable) -> void:
	var f := d._frame
	d._frame = f * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), p)
	ciz.call()
	d._frame = f


## Kemer halkası: bir taş, bir tuğla; duvarı boydan boya geçer. r: iç yarıçap, uz: üzengi yüksekliği, kal: derinlik (z ortası oz)
static func _kemer(d: Dressing, r: float, uz: float, kal: float, oz: float, en := 0.42) -> void:
	var n := maxi(9, int(r * 7.0) | 1)
	for i in n:
		var a := PI * (i + 0.5) / n
		d.box(Vector3(PI * (r + en) / n + 0.01, en, kal), Vector3(cos(a) * (r + en * 0.5), uz + sin(a) * (r + en * 0.5), oz),
			LIGHT.darkened(0.04) if i % 2 == 0 else BRICK.darkened(0.08), Vector3(0, 0, rad_to_deg(a) - 90.0))


## Kapalı kilise kapısı: iki basamak, mermer söve, taş-tuğla kemer, alınlık, demir kuşaklı çift kanat. p: duvar yüzünde
## eşiğin ortası (yerel), kapı yaw_deg yönüne (0: +z) bakar. Eskiden büyük kiliselerin hiçbirinde kapı yoktu
static func _kapi(d: Dressing, p: Vector3, yaw_deg: float, w: float, h: float) -> void:
	_alt(d, p, yaw_deg, func() -> void:
		var e := 0.36
		d.box(Vector3(w + 2.0, 0.18, 1.3), Vector3(0, 0.09, 0.65), LIGHT.darkened(0.12))
		d.box(Vector3(w + 1.2, 0.18, 0.8), Vector3(0, 0.27, 0.4), LIGHT.darkened(0.06))
		for s: float in [-1.0, 1.0]:
			d.box(Vector3(0.38, h, 0.34), Vector3(s * (w * 0.5 + 0.19), e + h * 0.5, 0.15), MARBLE.darkened(0.05))
			d.box(Vector3(0.5, 0.2, 0.42), Vector3(s * (w * 0.5 + 0.19), e + h, 0.17), MARBLE)
		_kemer(d, w * 0.5, e + h + 0.1, 0.34, 0.15)
		d.cyl(w * 0.5 + 0.03, 0.12, Vector3(0, e + h + 0.1, 0.06), BRICK2.darkened(0.18), Vector3(90, 0, 0), 24)      # alınlık (alt yarısı kanatların ardında)
		d.box(Vector3(w, 0.2, 0.3), Vector3(0, e + h - 0.1, 0.13), MARBLE.darkened(0.08))
		var n := maxi(3, roundi(w * 0.5 / 0.24))
		var en := w * 0.5 / n
		for s: float in [-1.0, 1.0]:
			for k in n:
				d.kalas(Vector3(en - 0.015, h - 0.2, 0.08), Vector3(s * (k + 0.5) * en, e + (h - 0.2) * 0.5, 0.14), WOOD.darkened(0.08 + 0.06 * ((k * 2 + int(s)) % 3)))
			for f: float in [0.12, 0.48, 0.84]:
				d.box(Vector3(w * 0.5 - 0.06, 0.11, 0.03), Vector3(s * w * 0.25, e + h * f, 0.195), DARK.lightened(0.05))
			d.cyl(0.085, 0.05, Vector3(s * 0.16, e + h * 0.42, 0.22), BRONZE.darkened(0.25), Vector3(90, 0, 0), 12))


## Avlu duvarındaki açık kemerli kapı (içinden yürünür): iki ayak, taş-tuğla kemer, üstünde duvar ve kiremit harpuşta.
## p: geçidin ortası, duvarın orta çizgisi, döşeme düzeyi; kal: duvar kalınlığı. Toplam eni w + 1,6
static func _avlu_kapisi(d: Dressing, p: Vector3, yaw_deg: float, w: float, uz: float, kal: float, col: Color) -> void:
	_alt(d, p, yaw_deg, func() -> void:
		var r := w * 0.5
		var tepe := uz + r + 0.9
		for s: float in [-1.0, 1.0]:
			d.box(Vector3(0.8, tepe + 0.6, kal + 0.2), Vector3(s * (r + 0.4), tepe * 0.5 - 0.3, 0), col)
			d.box(Vector3(0.95, 0.18, kal + 0.4), Vector3(s * (r + 0.36), uz - 0.09, 0), LIGHT.darkened(0.08))
		_kemer(d, r, uz, kal + 0.3, 0.0)
		const N := 12
		for i in N:      # kemerin üstündeki dolgu: halkanın dış yüzünden harpuştaya
			var x := lerpf(-r, r, (i + 0.5) / N)
			var y := uz + sqrt(maxf((r + 0.25) * (r + 0.25) - x * x, 0.0))
			d.box(Vector3(w / N + 0.01, tepe - y, kal + 0.16), Vector3(x, (tepe + y) * 0.5, 0), col)
		d.prism(Vector3(w + 2.0, 0.6, kal + 0.7), Vector3(0, tepe + 0.3, 0), TILE.darkened(0.05)))


## Kaidenin kenarından zemine inen taş basamaklar: p üst kenarın ortası (yerel), yaw_deg yönüne iner; zemin yüksekse kurulmaz
static func _merdiven(d: Dressing, p: Vector3, yaw_deg: float, w: float) -> void:
	_alt(d, p, yaw_deg, func() -> void:
		for k in 24:
			var y := -0.19 * (k + 1)
			var z := 0.36 * k
			var g := INF
			var gu := -INF
			for q: Vector2 in [Vector2(-w * 0.5, z), Vector2(w * 0.5, z), Vector2(-w * 0.5, z + 0.36), Vector2(w * 0.5, z + 0.36)]:
				var v := d._frame * Vector3(q.x, 0, q.y)
				var gy := World1453.surface_h(v.x, v.z) - v.y
				g = minf(g, gy)
				gu = maxf(gu, gy)
			if g > y:
				break
			var alt := minf(g - 0.4, y - 0.5)
			d.box(Vector3(w, y - alt, 0.36), Vector3(0, (y + alt) * 0.5, z + 0.18), LIGHT.darkened(0.1 + 0.05 * (k % 2)))
			for s: float in [-1.0, 1.0]:      # yan bordür
				d.box(Vector3(0.3, y - alt + 0.3, 0.36), Vector3(s * (w * 0.5 + 0.15), (y + 0.3 + alt) * 0.5, z + 0.18), STONE.darkened(0.12)))


## Kasnaklı kubbe: kasnak, kurşun kubbe, tepe haçı (yerel çerçevede)
static func _dome(d: Dressing, p: Vector3, r: float, drum: float, flat := 0.62, cross := true) -> void:
	d.cyl(r, drum, p + Vector3(0, drum * 0.5, 0), LIGHT.darkened(0.08), Vector3.ZERO, 14)
	d.cyl(r + 0.08, drum * 0.3, p + Vector3(0, drum * 0.55, 0), DARK, Vector3.ZERO, 14)      # pencere dizisi
	d.ball(r * 1.04, p + Vector3(0, drum, 0), LEAD, Vector3(1, flat, 1), 14)
	if cross:
		var top := drum + r * 1.04 * flat
		d.box(Vector3(0.25, 1.6, 0.25), p + Vector3(0, top + 0.7, 0), GOLD)
		d.box(Vector3(0.9, 0.22, 0.22), p + Vector3(0, top + 1.0, 0), GOLD)


static func _apse(d: Dressing, p: Vector3, r: float, h: float, col: Color) -> void:
	d.cyl(r, h, p + Vector3(0, h * 0.5, 0), col, Vector3.ZERO, 12)
	d.ball(r * 1.02, p + Vector3(0, h, 0), LEAD, Vector3(1, 0.5, 1), 12)


# ---------------------------------------------------------------- yapılar

## Aya İrini: bazilika gövdesi, büyük kubbe ve onun batısında basık ikinci kubbe, apsis, avlu
static func _aya_irini(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 24.0, 0.0, Vector2(34.0, 63.0), 4.0)      # avluyu da taşır (batı duvarı yamaçta havada kalıyordu)
	d.box(Vector3(22, 13, 40), Vector3(0, 6.5, 0), BRICK)
	d.box(Vector3(22.4, 0.5, 40.4), Vector3(0, 13.2, 0), TILE)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(5, 9, 36), Vector3(sx * 13.5, 4.5, 1), BRICK.darkened(0.06))
		for k in 6:
			d.box(Vector3(0.2, 2.6, 1.4), Vector3(sx * 16.05, 4.5, -14 + k * 6), DARK)
	_apse(d, Vector3(0, 0, -20), 7.0, 11.0, BRICK.darkened(0.03))
	_dome(d, Vector3(0, 13.4, -6), 7.5, 4.0)
	_dome(d, Vector3(0, 13.4, 10), 6.0, 1.6, 0.45, false)
	_kapi(d, Vector3(0, 0.25, 20), 0.0, 2.6, 3.2)
	# Avlu (atrium): ortasından geçilen kemerli kapı
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(9.4, 5, 1.2), Vector3(sx * 7.3, 2.5, 34), BRICK.lightened(0.06))
		d.box(Vector3(1.2, 5, 14), Vector3(sx * 11.4, 2.5, 27), BRICK.lightened(0.06))
	_avlu_kapisi(d, Vector3(0, 0.25, 34), 0.0, 3.6, 2.6, 1.2, BRICK.lightened(0.06))
	_merdiven(d, Vector3(0, 0.25, 35.5), 0.0, 4.6)


## Augustaion: Justinianus Sütunu (bronz kaplı gövde, tepesinde doğuya bakan atlı imparator)
static func _augustaion(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 6.0, 0.0, Vector2(10.0, 10.0))
	d.box(Vector3(9, 1.2, 9), Vector3(0, 0.6, 0), MARBLE.darkened(0.06))
	d.box(Vector3(6.6, 1.0, 6.6), Vector3(0, 1.7, 0), MARBLE.darkened(0.02))
	d.box(Vector3(4.6, 3.2, 4.6), Vector3(0, 3.8, 0), MARBLE)
	d.cyl(1.35, 24.0, Vector3(0, 17.4, 0), Color("a07a4a"), Vector3.ZERO, 12)
	for k in 6:
		d.cyl(1.47, 0.35, Vector3(0, 7.4 + k * 4.2, 0), BRONZE.darkened(0.2), Vector3.ZERO, 12)
	d.box(Vector3(3.6, 1.4, 3.6), Vector3(0, 30.1, 0), MARBLE)
	# At (−z'ye, doğuya bakar) ve süvari. Elindeki haçlı küre 1453'ten önce düşmüştü (Nihat da söylüyor; yeni şehirde de yok)
	var y := 30.8
	d.box(Vector3(1.4, 1.5, 3.8), Vector3(0, y + 2.4, 0), BRONZE)
	for lx: float in [-0.45, 0.45]:
		d.cyl(0.2, 1.8, Vector3(lx, y + 0.9, 1.4), BRONZE.darkened(0.1), Vector3.ZERO, 6)
	d.cyl(0.2, 1.8, Vector3(-0.45, y + 0.9, -1.4), BRONZE.darkened(0.1), Vector3.ZERO, 6)
	d.cyl(0.2, 1.6, Vector3(0.45, y + 1.6, -2.0), BRONZE.darkened(0.1), Vector3(-60, 0, 0), 6)   # kalkık ön ayak
	d.box(Vector3(0.7, 2.0, 1.0), Vector3(0, y + 3.6, -2.0), BRONZE, Vector3(-35, 0, 0))
	d.box(Vector3(0.6, 0.7, 1.5), Vector3(0, y + 4.4, -2.7), BRONZE, Vector3(25, 0, 0))
	d.box(Vector3(0.3, 1.6, 0.3), Vector3(0, y + 2.2, 2.2), BRONZE.darkened(0.1), Vector3(30, 0, 0))
	d.cyl(0.55, 2.0, Vector3(0, y + 4.1, 0.2), BRONZE.lightened(0.05), Vector3.ZERO, 8)
	d.ball(0.42, Vector3(0, y + 5.5, 0.2), BRONZE.lightened(0.05), Vector3.ONE, 8)
	d.cyl(0.25, 0.9, Vector3(0, y + 6.3, 0.2), GOLD, Vector3.ZERO, 6, 2.2)              # tüylü miğfer (toupha)
	d.box(Vector3(0.28, 0.28, 1.6), Vector3(0.6, y + 4.6, -0.6), BRONZE)


## Yerebatan Sarnıcı girişi: dört sütunlu, piramit çatılı köşk; ortasında aşağı inen merdivenin karanlık ağzı
static func _cistern(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 5.0, 0.0, Vector2(10.0, 10.0))
	d.box(Vector3(9, 0.8, 9), Vector3(0, 0.4, 0), MARBLE.darkened(0.12))
	for cx: float in [-3.6, 3.6]:
		for cz: float in [-3.6, 3.6]:
			d.cyl(0.35, 4.2, Vector3(cx, 2.9, cz), MARBLE, Vector3.ZERO, 8)
	d.box(Vector3(8.4, 0.7, 8.4), Vector3(0, 5.35, 0), MARBLE.darkened(0.04))
	d.cyl(6.3, 2.6, Vector3(0, 7.0, 0), TILE, Vector3(0, 45, 0), 4, 0.04)
	d.box(Vector3(2.4, 0.05, 4.0), Vector3(0, 0.83, 0.8), Color("141014"))
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.3, 0.9, 4.0), Vector3(sx * 1.35, 1.25, 0.8), MARBLE.darkened(0.08))


## Konstantin Forumu: sütunun çevresinde yuvarlak revak (sütun dizisi, üstünde arşitrav), Mese'nin girdiği iki kapı
static func _forum_constantine(d: Dressing, p: Vector3) -> void:
	_colonnade(d, p, 20.5, 28, [Vector2(-528.0, -1370.0), Vector2(-430.0, -1215.0)])


static func _colonnade(d: Dressing, p: Vector3, r: float, n: int, exits: Array) -> void:
	d.at(Vector3.ZERO)
	var gaps: Array = []
	for x: Vector2 in exits:
		gaps.append(atan2(x.y - p.z, x.x - p.x))
	var pts: Array = []
	for i in n:
		var a := TAU * i / n
		var skip := false
		for g: float in gaps:
			if absf(angle_difference(a, g)) < deg_to_rad(16.0):
				skip = true
		if skip:
			pts.append(null)
			continue
		var q := Vector2(p.x, p.z) + Vector2.from_angle(a) * r
		var y := World1453.surface_h(q.x, q.y) - 0.2
		d.cyl(0.55, 7.7, Vector3(q.x, y + 3.85, q.y), MARBLE, Vector3.ZERO, 8)
		d.box(Vector3(1.4, 0.6, 1.4), Vector3(q.x, y + 7.9, q.y), MARBLE.darkened(0.05))
		pts.append(Vector3(q.x, y, q.y))
	for i in n:
		var a: Variant = pts[i]
		var b: Variant = pts[(i + 1) % n]
		if a == null or b == null:
			continue
		var pa: Vector3 = a
		var pb: Vector3 = b
		var m := (pa + pb) * 0.5
		var yaw := rad_to_deg(atan2(pb.x - pa.x, pb.z - pa.z))
		d.box(Vector3(1.1, 0.9, pa.distance_to(pb) + 0.6), Vector3(m.x, maxf(pa.y, pb.y) + 8.6, m.z), LIGHT, Vector3(0, yaw, 0))
	# Kapılar: Mese'nin girdiği yerde iki ayak ve kemer
	for g: float in gaps:
		var ends: Array = []
		for s: float in [-1.0, 1.0]:
			var q := Vector2(p.x, p.z) + Vector2.from_angle(g + s * deg_to_rad(17.0)) * r
			var y := World1453.surface_h(q.x, q.y) - 0.3
			d.box(Vector3(2.6, 11.5, 2.6), Vector3(q.x, y + 5.75, q.y), MARBLE.darkened(0.04), Vector3(0, -rad_to_deg(g), 0))
			ends.append(Vector3(q.x, y, q.y))
		var e0: Vector3 = ends[0]
		var e1: Vector3 = ends[1]
		var mm := (e0 + e1) * 0.5
		d.box(Vector3(2.0, 2.4, e0.distance_to(e1) + 2.6), Vector3(mm.x, maxf(e0.y, e1.y) + 12.4, mm.z), MARBLE.darkened(0.08),
			Vector3(0, rad_to_deg(atan2(e1.x - e0.x, e1.z - e0.z)), 0))


## Tauri (Theodosius) Forumu: Mese üstünde üç gözlü zafer takı, ortada sarmal kabartmalı Theodosius Sütunu
static func _forum_tauri(d: Dressing, p: Vector3) -> void:
	# Sütun
	var y0 := _frame(d, p, 4.0, 0.0, Vector2(8.0, 8.0))
	d.box(Vector3(7.5, 1.0, 7.5), Vector3(0, 0.5, 0), MARBLE.darkened(0.08))
	d.box(Vector3(5.0, 4.0, 5.0), Vector3(0, 3.0, 0), MARBLE)
	d.cyl(2.0, 28.0, Vector3(0, 19.0, 0), MARBLE.darkened(0.03), Vector3.ZERO, 12)
	for k in 9:
		d.cyl(2.1, 0.55, Vector3(0, 7.0 + k * 3.0, 0), Color("b8ac94"), Vector3(9, k * 40.0, 0), 12)
	d.box(Vector3(4.6, 1.4, 4.6), Vector3(0, 33.7, 0), MARBLE)       # heykelsiz başlık (1453'te heykel yoktu)
	# Zafer takı: Mese'nin Philadelphion yönündeki çıkışında, geçit Mese boyunca
	var nx := Vector2(-330.0, -1065.0) - Vector2(p.x, p.z)
	var dir := nx.normalized()
	var c := Vector2(p.x, p.z) + dir * 22.0
	var ac := Vector3(c.x, 0, c.y)
	var ag := _ground(ac, 11.0)
	var ay := lerpf(ag.x, ag.y, 0.6)
	d.at(Vector3(ac.x, ay, ac.z), atan2(dir.x, dir.y))
	for px: float in [-10.5, -4.5, 4.5, 10.5]:
		# kaide yalnız ayakların altında: boydan boya levha Mese'yi yarım metrelik basamakla kesiyordu
		d.box(Vector3(3.2, 0.35 - (ag.x - 1.0 - ay), 7.4), Vector3(px, (0.35 + ag.x - 1.0 - ay) * 0.5, 0), STONE.darkened(0.12))
		d.box(Vector3(2.6, 13.0, 5.0), Vector3(px, 6.5, 0), MARBLE)
		for sz: float in [-1.0, 1.0]:
			d.cyl(0.5, 12.0, Vector3(px, 6.0, sz * 3.0), MARBLE.darkened(0.06), Vector3.ZERO, 8)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(3.4, 4.0, 4.8), Vector3(sx * 7.5, 11.0, 0), MARBLE.darkened(0.04))
	d.box(Vector3(24.2, 5.0, 5.6), Vector3(0, 15.5, 0), MARBLE.darkened(0.02))
	d.box(Vector3(24.8, 0.6, 6.2), Vector3(0, 18.3, 0), LIGHT.darkened(0.1))
	d.at(Vector3(p.x, y0, p.z))


## Pantokrator Manastırı (Zeyrek): yan yana üç kilise (kuzey, ortada şapel, güney), ortak narteks
static func _pantokrator(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 26.0, 0.0, Vector2(54.0, 50.0), 2.0)      # narteks (z 23,9) ve önündeki basamak kaidenin üstünde
	for ch: Array in [[-17.5, 30.0, [-3.0], 12.0], [0.0, 26.0, [-5.0, 5.0], 10.0], [17.5, 34.0, [-5.0], 13.0]]:
		var ox: float = ch[0]
		var L: float = ch[1]
		var h: float = ch[3]
		var cz := 16.0 - L * 0.5
		var col := BRICK if ox != 0.0 else BRICK2
		d.box(Vector3(13, h, L), Vector3(ox, h * 0.5, cz), col)
		# Haç kollarının beşik çatıları (enine ve boyuna) ve kubbeler
		d.prism(Vector3(13.4, 2.6, L + 0.4), Vector3(ox, h + 1.3, cz), TILE)
		d.prism(Vector3(13.4, 2.6, 9.0), Vector3(ox, h + 1.3, cz - 3.0), TILE.darkened(0.06), Vector3(0, 90, 0))
		for dz: float in ch[2]:
			_dome(d, Vector3(ox, h + 1.0, cz + dz), 4.6 if ox != 0.0 else 3.6, 4.5)
		_apse(d, Vector3(ox, 0, cz - L * 0.5), 4.0, h - 2.0, col.darkened(0.04))
		for sx: float in [-1.0, 1.0]:
			for k in 4:
				d.box(Vector3(0.2, 2.6, 1.3), Vector3(ox + sx * 6.55, h * 0.6, cz - L * 0.3 + k * L * 0.2), DARK)
		for k in 3:
			d.box(Vector3(1.4, 2.4, 0.2), Vector3(ox - 3.0 + k * 3.0, 4.0 if k != 1 else 6.7, 23.95), DARK)      # ortadaki kapının üstünde
		_kapi(d, Vector3(ox, 0.25, 23.9), 0.0, 2.2, 2.7)
		_merdiven(d, Vector3(ox, 0.25, 27.0), 0.0, 3.6)
	d.box(Vector3(49, 8.5, 8), Vector3(0, 4.25, 19.9), BRICK.lightened(0.05))
	d.prism(Vector3(8.4, 2.0, 49.4), Vector3(0, 9.5, 19.9), TILE, Vector3(0, 90, 0))


## Khora (Kariye): kubbeli naos, iç ve dış narteks (küçük kubbeler), güneyde uzun parekklesion
static func _khora(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 14.0, 0.0, Vector2(26.0, 31.0), 1.0)
	d.box(Vector3(12, 11, 12), Vector3(0, 5.5, 0), WARM)
	_dome(d, Vector3(0, 11, 0), 3.8, 4.5)
	_apse(d, Vector3(0, 0, -6), 3.6, 9.0, WARM.darkened(0.05))
	d.box(Vector3(14, 8, 4), Vector3(0, 4, 8), WARM.lightened(0.04))
	d.box(Vector3(18, 7, 4.5), Vector3(0, 3.5, 12.2), WARM.lightened(0.08))
	for sx: float in [-5.0, 5.0]:
		_dome(d, Vector3(sx, 7, 12.2), 1.8, 1.2, 0.6, false)
	d.box(Vector3(5.5, 8.5, 20), Vector3(9.1, 4.25, 1), WARM.darkened(0.03))
	_dome(d, Vector3(9.1, 8.5, -2), 2.2, 2.0, 0.6, false)
	for k in 5:
		if k != 2:
			d.box(Vector3(1.2, 2.0, 0.2), Vector3(-6.0 + k * 3.0, 3.0, 14.5), DARK)
	_kapi(d, Vector3(0, 0.25, 14.45), 0.0, 2.0, 2.6)
	_merdiven(d, Vector3(0, 0.25, 16.5), 0.0, 3.4)


## Pammakaristos (Fethiye): bantlı tuğla duvarlar, ana kubbe, güneyde kubbeli parekklesion, kuzeyde dehliz
static func _pammakaristos(d: Dressing, p: Vector3) -> void:
	_frame(d, p, 14.0, 0.0, Vector2(31.0, 32.0))
	d.box(Vector3(14, 11, 18), Vector3(0, 5.5, 0), BRICK2)
	for hh: float in [3.0, 6.5, 9.5]:
		d.box(Vector3(14.3, 0.45, 18.3), Vector3(0, hh, 0), LIGHT)
	_dome(d, Vector3(0, 11, -1), 4.0, 4.0)
	_apse(d, Vector3(0, 0, -9), 3.6, 9.0, BRICK2.darkened(0.04))
	d.box(Vector3(7, 8.5, 15), Vector3(10.6, 4.25, -0.5), BRICK2.lightened(0.04))
	for hh: float in [3.3, 6.3]:
		d.box(Vector3(7.3, 0.4, 15.3), Vector3(10.6, hh, -0.5), LIGHT)
	_dome(d, Vector3(10.6, 8.5, -2), 2.4, 2.5)
	_apse(d, Vector3(10.6, 0, -8), 2.4, 7.0, BRICK2)
	d.box(Vector3(4, 7, 18), Vector3(-9.1, 3.5, 0), BRICK2.darkened(0.04))
	d.box(Vector3(26, 7.5, 5), Vector3(2.0, 3.75, 11.4), BRICK2.lightened(0.02))
	for sx: float in [-3.0, 7.0]:
		_dome(d, Vector3(sx, 7.5, 11.4), 1.7, 1.2, 0.6, false)
	_kapi(d, Vector3(2.0, 0.25, 13.9), 0.0, 2.0, 2.6)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(1.2, 2.0, 0.2), Vector3(2.0 + sx * 5.0, 3.4, 13.95), DARK)
	_merdiven(d, Vector3(2.0, 0.25, 16.0), 0.0, 3.4)


## Studios Manastırı: şehrin en eski bazilikası; beşik çatılı orta nef, yan nefler, apsis, revaklı avlu
static func _studios(d: Dressing, p: Vector3) -> void:
	# Uzun ekseni kıyı boyunca: apsis (yerel −z) burna, avlu (yerel +z) kara surlarına bakar
	var yaw := atan2(-SHORE_DIR.x, -SHORE_DIR.y)
	_frame(d, p, 22.0, yaw, Vector2(30.0, 66.0), 2.0)
	d.box(Vector3(14, 15, 36), Vector3(0, 7.5, -4), BRICK)
	d.prism(Vector3(14.6, 4.5, 36.6), Vector3(0, 17.25, -4), TILE)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(6, 9, 34), Vector3(sx * 10, 4.5, -4), BRICK.darkened(0.06))
		d.box(Vector3(6.8, 0.4, 34.6), Vector3(sx * 10, 9.4, -4), TILE, Vector3(0, 0, -sx * 12.0))
		for k in 7:
			d.box(Vector3(0.2, 3.0, 1.6), Vector3(sx * 7.05, 12.0, -19 + k * 5.0), DARK)
	_apse(d, Vector3(0, 0, -22), 6.5, 12.0, BRICK.darkened(0.04))
	d.box(Vector3(26, 9, 4), Vector3(0, 4.5, 16), BRICK.lightened(0.04))
	_kapi(d, Vector3(0, 0.25, 18), 0.0, 2.6, 3.2)
	# Avlu: üç yanda duvar (önünde içinden geçilen kemerli kapı), iki sıra sütun, ortada kuyu
	_avlu_kapisi(d, Vector3(0, 0.25, 33), 0.0, 3.4, 2.5, 1.0, BRICK.lightened(0.08))
	_merdiven(d, Vector3(0, 0.25, 35.0), 0.0, 4.4)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(10.5, 5, 1), Vector3(sx * 7.75, 2.5, 33), BRICK.lightened(0.08))
		d.box(Vector3(1, 5, 16), Vector3(sx * 12.5, 2.5, 25.5), BRICK.lightened(0.08))
		for i in 5:
			d.cyl(0.4, 4.4, Vector3(sx * 9.5, 2.2, 19.5 + i * 3.2), MARBLE, Vector3.ZERO, 8)
	d.well(Vector3(3.6, 0.25, 26))      # kapıdan kiliseye giden yolun kıyısında, döşemenin üstünde


## Altınkapı: iç surun önünde iki mermer kule ve üç gözlü zafer takı (yaldızlı kapı)
static func _golden_gate(d: Dressing, p: Vector3) -> void:
	# G23 (K2): eski dünyanın kara surları yeni kalemle kuruluyorsa Altın Kapı kalemin kapı dilimidir (çifte yapı olmaz)
	if SiegeField.yeni_kalem_on:
		return
	var gx: float = World1453.LAND_GATES[World1453.LAND_GATES.size() - 1]
	var y := SiegeField.city_surf(gx, -10.0) - 0.4
	d.at(Vector3(gx, y, 0.0))
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(12, 22, 12), Vector3(sx * 16.0, 11.0, -9.7), MARBLE)
		d.box(Vector3(12.6, 0.8, 12.6), Vector3(sx * 16.0, 22.3, -9.7), MARBLE.darkened(0.08))
		for k in 4:
			d.box(Vector3(1.4, 1.2, 1.4), Vector3(sx * 16.0 - 4.5 + k * 3.0, 23.3, -15.6), MARBLE.darkened(0.06))
	for px: float in [-4.65, 4.65]:
		d.box(Vector3(1.5, 12.5, 10.8), Vector3(px, 6.25, -9.3), MARBLE.darkened(0.03))
	d.box(Vector3(20, 6, 10.8), Vector3(0, 15.5, -9.3), MARBLE.darkened(0.02))
	d.box(Vector3(20.4, 0.6, 11.2), Vector3(0, 18.8, -9.3), GOLD.darkened(0.15))
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(5.0, 1.2, 10.6), Vector3(sx * 7.5, 9.0, -9.3), MARBLE.darkened(0.06))
	# Yaldızlı kapı kanatları (açık, iki yana yaslı)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.25, 9.0, 3.2), Vector3(sx * 3.7, 4.5, -13.0), GOLD.darkened(0.25))


## Ambar: uzun, iki katlı, kiremit çatılı; uzun kenarında kemerli kapılar (yerel z boyunca uzun)
static func _warehouse(d: Dressing, p: Vector3, L: float, w: float, h: float) -> void:
	d.box(Vector3(w, h, L), p + Vector3(0, h * 0.5, 0), Color("c8b090"))
	d.prism(Vector3(w + 0.6, 2.8, L + 0.6), p + Vector3(0, h + 1.4, 0), TILE)
	for sx: float in [-1.0, 1.0]:
		for k in int(L / 6.0):
			var z := -L * 0.5 + 3.0 + k * 6.0
			d.box(Vector3(0.2, 3.2, 2.4), p + Vector3(sx * (w * 0.5 + 0.02), 1.6, z), Color("3a2a1e"))
			d.box(Vector3(0.2, 1.2, 1.2), p + Vector3(sx * (w * 0.5 + 0.02), h - 2.0, z), DARK)


## Haliç iskelesi (Venedik, Amalfi, Ceneviz): surun içinde iki ambar ve sancak, dışında iskele ve gemiler
static func _quay(d: Dressing, p: Vector3, who: String) -> void:
	var flag: Color = {"venice": Color("a8242a"), "amalfi": Color("2a4a8a"), "genoa": Color("ece6d8")}[who]
	var cross: Color = {"venice": GOLD, "amalfi": Color("ece6d8"), "genoa": Color("b02028")}[who]
	for sz: float in [-1.0, 1.0]:
		var c := Vector3(p.x + 2.0, 0, p.z + sz * 18.0)
		_frame(d, c, 12.0, PI * 0.5, Vector2(11.0, 25.0))
		_warehouse(d, Vector3.ZERO, 22.0, 10.0, 9.0 if sz > 0.0 else 8.0)
	var y := World1453.surface_h(p.x + 10.0, p.z)
	d.at(Vector3(p.x + 10.0, y, p.z - 10.0))
	d.cyl(0.14, 12.0, Vector3(0, 6.0, 0), WOOD, Vector3.ZERO, 6)
	d.box(Vector3(0.1, 1.8, 3.0), Vector3(0, 11.0, 1.6), flag)
	d.box(Vector3(0.14, 1.8, 0.4), Vector3(0, 11.0, 1.6), cross)
	d.box(Vector3(0.14, 0.35, 3.0), Vector3(0, 11.0, 1.6), cross)
	# Surun dışında iskele ve gemiler (kapının yanında)
	var px := World1453.HORN_S_X
	d.at(Vector3(px, World1453.SEA_Y, p.z + 16.0))
	d.box(Vector3(40, 3.0, 6), Vector3(-32.0, 0.1, 0), WOOD.darkened(0.1))
	for k in 8:
		for sz: float in [-1.0, 1.0]:
			d.cyl(0.25, 4.0, Vector3(-14.0 - k * 5.0, 0.2, sz * 3.2), WOOD.darkened(0.25), Vector3.ZERO, 5)
	for k in 2:
		# Nefler 24 m: ikisi iç içe binmesin (eskiden 14 m arayla); biri iskelenin bir yanında, öteki öbür yanında
		_quay_ships.append([who, Transform3D(Basis(Vector3.UP, -PI * 0.5 + (k - 0.5) * 0.12),
			Vector3(shore_xw(p.z + 25.0, World1453.SEA_Y, HornWorld.kiyi_surf) - 14.0 if k == 0 else px - 72.0, World1453.SEA_Y, p.z + 16.0 + (9.0 if k == 0 else -11.0)))])
	d.at(Vector3.ZERO)


## Tüccar gemisi (yerel x boyunca, su yüzü y 0)
static var _quay_ships: Array = []


## İskelelerdeki tüccar gemileri (ship_mesh: Venedik, Ceneviz nefleri; Amalfi düz boyalı), türe göre birer çoklu ağ
static func _place_quay_ships(parent: Node3D) -> void:
	var by := {}
	for q: Array in _quay_ships:
		var kind: String = {"venice": "carrack_venice", "genoa": "carrack_genoa"}.get(q[0], "carrack")
		if not by.has(kind):
			by[kind] = []
		by[kind].append(q[1])
	_quay_ships.clear()
	for kind: String in by:
		var mi := Scenery.scatter(parent, ship_mesh(kind), by[kind], [], ship_material())
		mi.name = "QuayShips"
		mi.visibility_range_end = 1400.0


static func _ship(d: Dressing, p: Vector3, flag: Color) -> void:
	d.box(Vector3(14, 2.6, 4.2), p + Vector3(0, 0.6, 0), Color("4a3222"))
	d.box(Vector3(4, 2.0, 4.0), p + Vector3(5.5, 2.6, 0), Color("5a3a26"))
	d.box(Vector3(13, 0.3, 3.8), p + Vector3(0, 1.95, 0), Color("8a6a40"))
	d.cyl(0.22, 13.0, p + Vector3(-0.5, 8.0, 0), Color("4a3220"), Vector3.ZERO, 5)
	d.box(Vector3(5.0, 6.0, 0.1), p + Vector3(-0.5, 9.0, 0), Color("e8e0d0"))
	d.box(Vector3(1.4, 0.9, 0.08), p + Vector3(-1.0, 15.0, 0), flag)


## Blakherna Sarayı: Haliç'e bakan bantlı tuğla saray, köşede kule, şehre bakan sütunlu loca
## yakin: −x ve −z cepheleri ile kulede örgülü söveli, mermer kafesli kemer pencereler, köşe taşları, subasman, payeler ve
## testere dişi saçak; damları (sıra sıra kiremit) ve bahçeyi HornWorld._vlaherna kurar
static func _blachernae_palace(d: Dressing, p: Vector3, yakin := false) -> void:
	var y0 := _frame(d, p, 15.0, 0.0, Vector2(30.0, 22.0))
	var yp: Array = []      # yakın pencereler: [cephenin ortası, yaw, x, y, en, boy]
	# ASCI 44: gövde ve kule tek düz kızıl kutuydu; Tekfur Sarayı'nın taş-tuğla almaşığı: solgun tuğla, iki sırada bir taş hatıl
	var tugla := Color("946654")
	d.box(Vector3(26, 16, 14), Vector3(0, 8, 0), tugla)
	for k in 9:
		if k not in [2, 5, 8]:
			d.box(Vector3(26.12, 0.34, 14.12), Vector3(0, 1.5 + k * 1.75, 0), LIGHT.darkened(0.16))
	for hh: float in [5.0, 10.5, 15.7]:
		d.box(Vector3(26.3, 0.5, 14.3), Vector3(0, hh, 0), LIGHT)
	# G18: pencereler dört cephede (eskiden yalnız +x ve +z: Haliç kıyısındaki bölümlerden — 18b sur yolu, 35 m — görünen
	# −z ve −x cepheleri penceresiz, beyaz kat silmeli düz tuğla KUTU okunuyordu); zemin katta kapı ve küçük pencereler,
	# pencere altında taş denizlik. Kule (x −13…−5, z −13…−5) önüne düşen pencere konmaz.
	# Pencere kemerleri: bir tuğla bir taş örgülü yarım daire (düz dikdörtgen pencereli, damsız gövde bugünün apartmanı gibiydi)
	var kemer := func(o: Vector3, x_yuzu: bool, r: float) -> void:
		d.cyl(r, 0.24, o, DARK, Vector3(0, 0, 90) if x_yuzu else Vector3(90, 0, 0), 16)
		for i in 9:
			var a := PI * (i + 0.5) / 9.0
			var en := PI * (r + 0.17) / 9.0 + 0.02
			var c := LIGHT if i % 2 == 0 else tugla.darkened(0.12)
			if x_yuzu:
				d.box(Vector3(0.3, 0.34, en), o + Vector3(0, sin(a), cos(a)) * (r + 0.17), c, Vector3(90.0 - rad_to_deg(a), 0, 0))
			else:
				d.box(Vector3(en, 0.34, 0.3), o + Vector3(cos(a), sin(a), 0) * (r + 0.17), c, Vector3(0, 0, rad_to_deg(a) - 90.0))
	# Kiremit kırma dam ve saçak silmesi
	d.box(Vector3(26.9, 0.35, 14.9), Vector3(0, 16.1, 0), LIGHT.darkened(0.1))
	if not yakin:
		d.prism(Vector3(15.0, 3.3, 27.0), Vector3(0, 17.9, 0), TILE.darkened(0.08), Vector3(0, 90, 0))
	for row: float in [2.6, 7.6, 13.0]:
		var wh := 1.6 if row < 5.0 else 2.4
		for k in 5:
			for sx: float in [1.0, -1.0]:
				var wz := -5.0 + k * 2.5
				if sx < 0.0 and wz < -4.0:
					continue
				if row < 5.0 and sx < 0.0 and k == 2:
					continue
				if yakin and sx < 0.0:
					yp.append([Vector3(-13.07, 0, 0), -PI * 0.5, wz, row - wh * 0.5, 1.5, wh])
					continue
				d.box(Vector3(0.2, wh, 1.6), Vector3(sx * 13.05, row, wz), DARK)
				kemer.call(Vector3(sx * 13.03, row + wh * 0.5, wz), true, 0.8)
				d.box(Vector3(0.35, 0.18, 1.9), Vector3(sx * 13.12, row - wh * 0.5 - 0.09, wz), LIGHT)
			for sz: float in [1.0, -1.0]:
				var wx := -9.0 + k * 4.5
				if sz < 0.0 and wx < -4.0:
					continue
				if row < 5.0 and sz < 0.0 and k == 2:
					continue
				if yakin and sz < 0.0:
					yp.append([Vector3(0, 0, -7.07), PI, -wx, row - wh * 0.5, 1.5, wh])
					continue
				d.box(Vector3(1.6, wh, 0.2), Vector3(wx, row, sz * 7.05), DARK)
				kemer.call(Vector3(wx, row + wh * 0.5, sz * 7.03), false, 0.8)
				d.box(Vector3(1.9, 0.18, 0.35), Vector3(wx, row - wh * 0.5 - 0.09, sz * 7.12), LIGHT)
	# zemin katta iki kapı (−z ve −x cephesi): ahşap kanat, taş söve ve lento
	d.box(Vector3(2.0, 3.2, 0.25), Vector3(0.0, 1.6, -7.08), Color("5a3e26"))
	d.box(Vector3(2.8, 0.5, 0.45), Vector3(0.0, 3.45, -7.15), LIGHT)
	d.box(Vector3(0.25, 3.2, 2.0), Vector3(-13.08, 1.6, 0.0), Color("5a3e26"))
	d.box(Vector3(0.45, 0.5, 2.8), Vector3(-13.15, 3.45, 0.0), LIGHT)
	d.box(Vector3(8, 26, 8), Vector3(-9, 13, -9), tugla.darkened(0.05))
	for k in 14:
		d.box(Vector3(8.12, 0.42, 8.12), Vector3(-9, 1.4 + k * 1.75, -9), LIGHT.darkened(0.14 + 0.05 * (k % 2)))
	for ky: float in [9.5, 16.0, 22.4]:
		var kh := 2.6 if ky > 20.0 else 1.7
		for a: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			for o: float in ([-1.5, 1.5] if ky > 20.0 else [0.0]):
				var kp := Vector3(-9.0 + a.x * 4.08 + a.y * o, ky, -9.0 + a.y * 4.08 + a.x * o)
				if yakin:
					var yy := atan2(a.x, a.y)
					yp.append([Vector3(-9.0 + a.x * 4.07, 0, -9.0 + a.y * 4.07), yy, (kp - Vector3(-9.0, ky, -9.0)).dot(Vector3(cos(yy), 0, -sin(yy))), ky - kh * 0.5, 1.05, kh])
					continue
				d.box(Vector3(0.2 if a.x != 0.0 else 1.1, kh, 1.1 if a.x != 0.0 else 0.2), kp, DARK)
				kemer.call(kp + Vector3(0, kh * 0.5, 0), a.x != 0.0, 0.55)
				d.box(Vector3(0.36 if a.x != 0.0 else 1.5, 0.2, 1.5 if a.x != 0.0 else 0.36), kp - Vector3(0, kh * 0.5 + 0.1, 0), LIGHT)
	d.box(Vector3(8.6, 0.8, 8.6), Vector3(-9, 26.4, -9), LIGHT.darkened(0.08))
	if not yakin:
		d.cyl(6.2, 3.2, Vector3(-9, 28.4, -9), TILE.darkened(0.12), Vector3(0, 45, 0), 4, 0.04)
	d.box(Vector3(4, 0.6, 14), Vector3(15.0, 6.3, 0), LIGHT.darkened(0.06))
	for k in 4:
		d.cyl(0.35, 6.0, Vector3(16.5, 3.0, -6.0 + k * 4.0), MARBLE, Vector3.ZERO, 8)
	if not yakin:
		return
	var CEP := load("res://scripts/level/cephe.gd")
	var o := Vector3(p.x, y0, p.z)
	for ky: Array in [[Vector3(-13.21, 0, 0), -PI * 0.5], [Vector3(0, 0, -7.21), PI]]:      # kapı: tahta tahta iki kanat, demir kuşak, iri çivi, halka
		d.at(o + (ky[0] as Vector3), ky[1])
		for k in 8:
			d.box(Vector3(0.235, 3.14, 0.06), Vector3(-0.875 + k * 0.25, 1.6, 0.0), Color("6a4a2e").darkened(0.09 * ((k * 5) % 4)))
		for yy: float in [0.5, 1.6, 2.7]:
			d.box(Vector3(1.96, 0.12, 0.04), Vector3(0, yy, 0.045), Color("2e2a28"))
			for k in 8:
				d.ball(0.045, Vector3(-0.875 + k * 0.25, yy, 0.07), Color("45403c"), Vector3.ONE, 6)
		for sx: float in [-1.0, 1.0]:
			d.cyl(0.1, 0.035, Vector3(sx * 0.2, 1.35, 0.07), Color("45403c"), Vector3(90, 0, 0), 10)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1812
	for q: Array in yp:
		d.at(o + (q[0] as Vector3), q[1])
		CEP.kemerli(d, rn, q[2], q[3], q[4], q[5], LIGHT.darkened(0.06))
	# Cephe: [ortası, yaw, yarı en, boy, payelerin yeri, testere dişinin yüksekliği]
	for c: Array in [[Vector3(-13.03, 0, 0), -PI * 0.5, 7.0, 15.4, [-3.75, -1.25, 1.25, 3.75], 15.0], [Vector3(0, 0, -7.03), PI, 13.0, 15.4, [-11.2, -6.75, -2.25, 2.25], 15.0],
			[Vector3(-13.03, 0, -9.0), -PI * 0.5, 4.0, 26.0, [], 25.7], [Vector3(-9.0, 0, -13.03), PI, 4.0, 26.0, [], 25.7], [Vector3(-4.97, 0, -9.0), PI * 0.5, 4.0, 26.0, [], 25.7]]:
		d.at(o + (c[0] as Vector3), c[1])
		var ye: float = c[2]
		CEP.koseler(d, rn, ye, 0.6, c[3], LIGHT.darkened(0.12))
		CEP.subasman(d, rn, -ye, ye, 0.75, STONE.darkened(0.16), Vector2(-1.4, 1.4) if (c[4] as Array).size() > 0 else Vector2(99, 99))
		for px: float in c[4]:      # payeler: pencere aralarında yere inen yassı destekler, taş-tuğla almaşık
			var yk := 0.75
			var s := 0
			while yk < 14.6:
				var hh := 0.36 if s % 3 == 0 else 0.3
				d.box(Vector3(0.5, hh - 0.02, 0.2), Vector3(px, yk + hh * 0.5, 0.06), (LIGHT.darkened(0.1) if s % 3 == 0 else tugla).darkened(rn.randf() * 0.12))
				yk += hh
				s += 1
			d.box(Vector3(0.7, 0.2, 0.34), Vector3(px, yk + 0.08, 0.1), LIGHT)
		var nt := int(ye * 2.0 / 0.3)
		for k in nt:      # testere dişi saçak: köşesi dışarı bakan tuğlalar
			d.box(Vector3(0.2, 0.15, 0.2), Vector3(-ye + (k + 0.5) * ye * 2.0 / nt, float(c[5]), 0.05), tugla.darkened(rn.randf() * 0.18), Vector3(0, 45, 0))


# ---------------------------------------------------------------- meydanların donanımı

## Meydan havuzu (phiale): iki basamak, sekiz köşeli mermer tekne (panolar, silmeler, köşe sütunceleri), ortada ayaklı çanak
## ve kozalak (pigna), çanağın ağzından inen su; teknedeki su ağızdan bir karış aşağıda, derin ve koyu. Eskiden düz bir silindirin
## üstünde düz mavi diskti. Çizim sayısı aynı (aynı Dressing ağı)
static func _havuz(d: Dressing) -> void:
	var m := MARBLE.darkened(0.06)
	d.cyl(2.95, 0.26, Vector3(0, 0.05, 0), m.darkened(0.16), Vector3.ZERO, 16)
	d.cyl(2.6, 0.18, Vector3(0, 0.27, 0), m.darkened(0.08), Vector3.ZERO, 16)
	for k in 8:
		var a := TAU * k / 8.0
		var n := Vector3(sin(a), 0, cos(a))
		var yaw := Vector3(0, rad_to_deg(a), 0)
		d.box(Vector3(1.72, 0.62, 0.17), n * 2.02 + Vector3(0, 0.66, 0), m.darkened(0.05 * (k % 3)), yaw)
		d.box(Vector3(1.3, 0.34, 0.03), n * 2.115 + Vector3(0, 0.66, 0), m.darkened(0.2), yaw)          # pano oyuğu
		d.box(Vector3(1.2, 0.26, 0.03), n * 2.125 + Vector3(0, 0.66, 0), m.lightened(0.05), yaw)
		d.box(Vector3(1.8, 0.1, 0.27), n * 2.05 + Vector3(0, 0.40, 0), m.darkened(0.1), yaw)
		d.box(Vector3(1.84, 0.11, 0.34), n * 2.03 + Vector3(0, 1.02, 0), m.lightened(0.04), yaw)
		var b := a + TAU / 16.0
		var kose := Vector3(sin(b), 0, cos(b)) * 2.2
		d.cyl(0.095, 0.6, kose + Vector3(0, 0.67, 0), m.lightened(0.05), Vector3.ZERO, 10)
		# çanağın ağzından inen ince su
		d.cyl(0.016, 1.08, Vector3(sin(b), 0, cos(b)) * 0.8 + Vector3(0, 1.42, 0), Color("b4cacb"), Vector3.ZERO, 5, 0.6)
		d.cyl(0.13, 0.012, Vector3(sin(b), 0, cos(b)) * 0.8 + Vector3(0, 0.885, 0), Color("9fb8b6"), Vector3.ZERO, 10)      # düştüğü yerde köpük
	d.cyl(1.96, 0.05, Vector3(0, 0.85, 0), Color("33504c"), Vector3.ZERO, 24)
	d.cyl(1.25, 0.052, Vector3(0, 0.851, 0), Color("3f615b"), Vector3.ZERO, 24)
	d.cyl(0.36, 0.3, Vector3(0, 0.95, 0), m.darkened(0.1), Vector3.ZERO, 14, 0.7)
	d.cyl(0.17, 0.95, Vector3(0, 1.5, 0), m, Vector3.ZERO, 14, 0.85)
	d.cyl(0.24, 0.09, Vector3(0, 1.72, 0), m.darkened(0.06), Vector3.ZERO, 14)
	d.cyl(0.24, 0.22, Vector3(0, 1.87, 0), m.darkened(0.08), Vector3.ZERO, 18, 3.3)
	d.cyl(0.84, 0.07, Vector3(0, 2.0, 0), m.lightened(0.04), Vector3.ZERO, 18)
	d.cyl(0.74, 0.012, Vector3(0, 2.036, 0), Color("4a6c66"), Vector3.ZERO, 18)
	d.cyl(0.1, 0.24, Vector3(0, 2.12, 0), m, Vector3.ZERO, 10)
	for k in 5:      # kozalak: yukarı doğru daralan pul halkaları
		d.cyl(0.19 - 0.012 * k * k * 0.75, 0.1, Vector3(0, 2.28 + k * 0.085, 0), Color("8c7a4c").darkened(0.1 * (k % 2)), Vector3(0, k * 22.0, 0), 9, 0.72)
	d.ball(0.075, Vector3(0, 2.7, 0), Color("8c7a4c"), Vector3(1, 1.4, 1), 8)


## Havuzun kıpırdayan yüzü: çanaktan inen sekiz suyun çevresinde halkalar (düz, kıpırtısız levhaydı). Uzakta altındaki
## düz su görünür; çizilen parça sayısı artmaz
const SU := preload("res://scripts/level/pinar_su.gdshader")
static var _su_ag: ArrayMesh
static var _su_mat: ShaderMaterial
static func havuz_suyu(parent: Node3D, p: Vector3) -> void:
	if _su_ag == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 32:
			for v: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * k / 32.0) * 1.94, Vector2.from_angle(TAU * (k + 1) / 32.0) * 1.94]:
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.set_uv(v)
				st.add_vertex(Vector3(v.x, 0, v.y))
		_su_ag = st.commit()
		_su_mat = ShaderMaterial.new()
		_su_mat.shader = SU
		_su_mat.set_shader_parameter("halka", 0.8)
	var mi := MeshInstance3D.new()
	mi.name = "HavuzSuyu"
	mi.mesh = _su_ag
	mi.material_override = _su_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.position = p + Vector3(0, 0.899, 0)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


## Forumlarda çeşme ve tezgâhlar, pazarlarda tezgâh halkası, limanlarda sandık, fıçı, ağ; Arkadios Forumu'nda sütun
static func _furnish(d: Dressing, free: Callable, parent: Node3D, yeni_arkadius := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3320
	for pl: Dictionary in CityPlan.plazas():
		var c: Vector3 = pl["pos"]
		var r: float = pl["r"]
		if not free.call(c.x, c.z, r + 2.0):
			continue
		var kind: String = pl["kind"]
		var name: String = pl["name"]
		# Philadelphion'un porfir Tetrarkları ve Bovis'in tunç öküz başı 1204'te (Haçlılar) götürüldü/eritildi: 1453'te yok
		match name:
			"Forum Arcadii" when not yeni_arkadius:
				d.at(Vector3(c.x, World1453.surface_h(c.x, c.z) - 0.2, c.z))
				d.box(Vector3(6.0, 4.0, 6.0), Vector3(0, 2.0, 0), MARBLE)
				d.cyl(1.7, 24.0, Vector3(0, 16.0, 0), MARBLE.darkened(0.03), Vector3.ZERO, 12)
				for k in 7:
					d.cyl(1.8, 0.5, Vector3(0, 6.0 + k * 3.0, 0), Color("b8ac94"), Vector3(9, k * 40.0, 0), 12)
				d.box(Vector3(4.0, 1.2, 4.0), Vector3(0, 28.6, 0), MARBLE)
		# Çeşme (sütunlu forumlarda kenarda)
		if kind == "forum" or kind == "market":
			var fq := Vector2(c.x, c.z)
			if name in ["Forum Constantini", "Forum Tauri", "Augustaion", "Forum Arcadii", "Philadelphion"] or CityPlan.on_road(fq.x, fq.y, 1.5):
				for k in 8:
					var q := Vector2(c.x, c.z) + Vector2.from_angle(0.9 + k * TAU / 8.0) * r * 0.55
					if not CityPlan.on_road(q.x, q.y, 2.5):
						fq = q
						break
			if not CityPlan.on_road(fq.x, fq.y, 1.5):
				d.at(Vector3(fq.x, World1453.surface_h(fq.x, fq.y) - 0.1, fq.y))
				_havuz(d)
				havuz_suyu(parent, Vector3(fq.x, World1453.surface_h(fq.x, fq.y) - 0.1, fq.y))
		# Tezgâhlar: halkada, meydanın ortasına bakar, yolların üstüne konmaz
		var n := 0
		if kind == "market":
			n = 7
		elif kind == "forum":
			n = 5
		for k in n:
			var a := TAU * k / n + rng.randf_range(-0.2, 0.2)
			var q := Vector2(c.x, c.z) + Vector2.from_angle(a) * (r - 3.0)
			if CityPlan.on_road(q.x, q.y, 2.0) or CityPlan.in_house(q.x, q.y, 1.0):
				continue
			var yaw := atan2(c.x - q.x, c.z - q.y)
			d.at(Vector3(q.x, World1453.surface_h(q.x, q.y) - 0.05, q.y), yaw).stall(Vector3.ZERO, Dressing.CLOTH[rng.randi() % Dressing.CLOTH.size()])
		if kind == "harbor":
			for k in 6:
				var a := TAU * k / 6.0 + rng.randf_range(-0.3, 0.3)
				var q := Vector2(c.x, c.z) + Vector2.from_angle(a) * rng.randf_range(r * 0.5, r - 2.0)
				if CityPlan.on_road(q.x, q.y, 1.5):
					continue
				d.at(Vector3(q.x, World1453.surface_h(q.x, q.y) - 0.05, q.y), rng.randf() * TAU)
				match k % 4:
					0:
						d.crates(Vector3.ZERO)
					1:
						d.barrels(Vector3.ZERO)
					2:
						d.sacks(Vector3.ZERO)
					_:
						d.net(Vector3.ZERO)
	d.at(Vector3.ZERO)


# ---------------------------------------------------------------- tarih (bölümün kuşatmadaki yeri)

## Bölümün kuşatma sayfaları arasındaki sırası (Siege.ORDER tarih sırasıdır); kuşatma sayfası değilse −1 (Perde I–III,
## fetih sonrası ana hikâye, testler: onlarda dünyanın varsayılanı değişmez).
static func siege_index(n: Node) -> int:
	var ch := CityLife.chapter_of(n)
	return -1 if ch == "" else Siege.ORDER.find(ch.to_int())


## Osmanlı kadırgaları Haliç'te mi: kızaklarla 22 Nisan'da girdiler. Kuşatma sayfalarından 28 Nisan'dan (17) öncekiler
## (7–20 Nisan: 42, 36, 28, 41, 37, 29) ve 1452–Mart 1453 sayfaları onları görmez; kızak yolu da henüz yok.
static func fleet_in_horn(n: Node) -> bool:
	var i := siege_index(n)
	return i < 0 or i >= Siege.ORDER.find(17)


## Ayasofya'nın kubbesinde haç: 1 Haziran (27, ilk cuma namazı) sayfasında yok; 29–31 Mayıs sayfaları değişmez.
static func aya_cross(n: Node) -> bool:
	var i := siege_index(n)
	return i < 0 or i < Siege.ORDER.find(27)


## Zincirin içindeki İtalyan gemileri 29 Mayıs öğleden sonra kaçtı: 30 Mayıs – 1 Haziran (31o) sayfasında yoklar. 27'de
## (1 Haziran, Galata) gemiler sahnenin konusu (kalkan gemilere bakılır): orada dokunulmaz.
static func italian_ships(n: Node) -> bool:
	return siege_index(n) != Siege.ORDER.find(31)


# ---------------------------------------------------------------- uzak siluet (skyline)

## Uzak siluet: şehrin yedi tepesi ve üstlerindeki kiremit çatılı mahalleler, tepelerin üstünde tanınır yapılar
## (Ayasofya, Havariyun, Pantokrator, Konstantin Sütunu, Bozdoğan Kemeri) ve Galata Kulesi; tek ağ, tek çizim.
## Ortamın üstel pusu 1 km ötesini neredeyse tamamen yutar (ordugâhtan, surlardan şehir görünmüyordu): siluet pusu
## kendisi hesaplar (motorun pusu kapalı), sıcak ve açık tonlu, pustan bir iki kademe koyu kalır (en çok SK_MAX_FOG).
## Sahne ölçeği: NEAR'dan uzakta tepeler yükselir (yedi tepe hissi), anıtlar SK_MON_SCALE katına büyür ve altlarındaki
## tepeyle birlikte kalkar; NEAR..NEAR+RAMP arasında yumuşakça. NEAR'dan yakında köşeler tek noktaya iner (gizlenir),
## asıl model devralır (Ayasofya'nın birleşik ağı NEAR'ın ötesinde gizlenir: iki model üst üste çizilmez). Uzaklık her
## parçanın tabanından ölçülür (UV: taban x, z; UV2.x: taban y; UV2.y: tepe parçası −1, anıt için altındaki tepenin
## yüksekliği). Katı değil (WorldWalk gölgelendirici malzemeyi ve "no_walk"u almaz; uçuşta "soft"), gölge vermez.
const SK_NEAR := 650.0
const SK_RAMP := 500.0
const SK_FAR_K := 0.08
const SK_MAX_FOG := 0.55
const SK_MON_SCALE := 2.3
const SK_SHADER := """
shader_type spatial;
render_mode fog_disabled, cull_back, shadows_disabled, specular_disabled, ambient_light_disabled, depth_draw_opaque;
uniform vec3 fog_col : source_color = vec3(0.8, 0.82, 0.85);
uniform float dens = 0.0024;
uniform float near_d = 650.0;
uniform float ramp = 500.0;
uniform float far_k = 0.08;
uniform float max_fog = 0.55;
uniform float tint = 1.0;
uniform float mon_scale = 2.3;
uniform float hill_amp = 1.3;
uniform float base_fade = 46.0;
uniform float base_haze = 0.95;
varying float f;
varying float rel;
varying float hill;
varying float gunes;
void vertex() {
	vec3 base = vec3(UV.x, UV2.x, UV.y);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float d = distance(cam.xz, base.xz);
	float k = smoothstep(near_d, near_d + ramp, d);
	if (d < near_d) {
		VERTEX = vec3(0.0);
	} else if (UV2.y < -0.5) {
		VERTEX.y = base.y + (VERTEX.y - base.y) * k * hill_amp;
	} else {
		VERTEX = base + (VERTEX - base) * (1.0 + (mon_scale - 1.0) * k);
		VERTEX.y += UV2.y * k * hill_amp;
	}
	float e = dens * (near_d + far_k * max(d - near_d, 0.0));
	f = min(1.0 - exp(-e), max_fog);
	rel = VERTEX.y - base.y - (UV2.y < -0.5 ? 0.0 : UV2.y * k * hill_amp);      // anıtın altındaki tepenin yükselişi hariç
	hill = UV2.y < -0.5 ? 1.0 : 0.0;
}
void fragment() {
	// Motorun pusu kapalı (fog_disabled), kendi pusu: rengi pus rengine kendisi karıştırır. Tepenin alt kenarı (tabandan
	// base_fade metre) pusa karışır: tepe havada asılı kahverengi bir leke gibi durmaz; tepe rengi de pus tonuna yaklaşır.
	float lo = 1.0 - smoothstep(0.0, base_fade, rel);
	float ff = clamp(f + (1.0 - f) * lo * base_haze * (0.8 + 0.2 * hill), 0.0, 1.0);
	vec3 c = COLOR.rgb * tint;
	c = mix(c, fog_col, 0.28 + 0.17 * hill);
	// Işıksızdı: yapılar ufukta kartondan kesilmiş tek renk leke kalıyordu. Şimdi güneşe dönük yüz aydınlık, ters yüz koyu;
	// ikisinin ortalaması eski renk.
	float yuz = mix(0.62, 0.84, hill);
	ALBEDO = c * (1.0 - ff);
	EMISSION = c * (1.0 - ff) * yuz + fog_col * ff;
	ROUGHNESS = 1.0;
	gunes = mix(0.62, 0.3, hill);
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(gunes) * clamp(dot(NORMAL, LIGHT) * 1.1, 0.0, 1.0);
	}
}
"""
const SK_BRICK := Color("a2624a")
const SK_LEAD := Color("6e7a8a")
const SK_STONE := Color("b0a088")
const SK_HILL := Color("d2b48a")
const SK_WALLS := [Color("e2cfae"), Color("d6bc96"), Color("e8d8bc"), Color("cdb08c")]
const SK_ROOFS := [Color("c6745a"), Color("b8664c"), Color("d08a66"), Color("b26a50")]
## Yedi tepe: [x, z, yarıçap, sahne yüksekliği] (dünya koordinatı; şehrin kendi arazisi alçak, siluet abartılı)
const SK_HILLS := [
	[-560.0, -1500.0, 120.0, 20.0],      # I: Akropolis, Ayasofya
	[-470.0, -1300.0, 120.0, 24.0],      # II: Konstantin Forumu
	[-390.0, -1120.0, 150.0, 30.0],      # III: Tauri Forumu
	[-330.0, -770.0, 160.0, 32.0],       # IV: Havariyun
	[-575.0, -470.0, 130.0, 28.0],       # V: Pammakaristos
	[-560.0, -140.0, 120.0, 24.0],       # VI: Blakherna'nın yamacı
	[250.0, -450.0, 170.0, 24.0],        # VII: Kseròlophos
]
static var _sk_mat: ShaderMaterial


static func skyline_material() -> ShaderMaterial:
	if _sk_mat == null:
		var sh := Shader.new()
		sh.code = SK_SHADER
		_sk_mat = ShaderMaterial.new()
		_sk_mat.shader = sh
		_sk_mat.set_shader_parameter("near_d", SK_NEAR)
		_sk_mat.set_shader_parameter("ramp", SK_RAMP)
		_sk_mat.set_shader_parameter("far_k", SK_FAR_K)
		_sk_mat.set_shader_parameter("max_fog", SK_MAX_FOG)
		_sk_mat.set_shader_parameter("mon_scale", SK_MON_SCALE)
	return _sk_mat


## Ortamın pusuna uyar (HornWorld her yarım saniyede çağırır): pus rengi, yoğunluğu; gece (koyu pus) kütle koyulaşır.
static func skyline_sync(env: Environment) -> void:
	var m := skyline_material()
	if env == null or not env.fog_enabled:
		m.set_shader_parameter("dens", 0.0)
		return
	m.set_shader_parameter("fog_col", env.fog_light_color)
	m.set_shader_parameter("dens", env.fog_density)
	m.set_shader_parameter("tint", 0.3 if env.fog_light_color.get_luminance() < 0.25 else 1.0)


## Parça, bölgenin oynanış alanındaki HER noktadan SK_NEAR'ın içinde mi: gölgelendirici onu hep tek noktaya indirir (hiç
## görünmez), kurmaya değmez. Ölçüt: alanın en uzak köşesi bile SK_NEAR'ın %90'ından yakın. Yalnız ağır bölgelerde işe
## yarar (alan büyük ve parça yakınsa); alan dışına uçuşta kamera bu eşiği aşabilir, o yüzden %10 pay bırakılır.
static func _sk_never(c: Vector3, keep: Array) -> bool:
	if keep.is_empty():
		return false
	for r: Rect2 in keep:
		for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			if Vector2(c.x - q.x, c.z - q.y).length() > SK_NEAR * 0.9:
				return false
	return true


## Bir noktanın altındaki siluet tepesinin yüksekliği (anıtlar tepeyle birlikte kalkar)
static func _sk_lift(x: float, z: float) -> float:
	var best := 0.0
	for hl: Array in SK_HILLS:
		var rho := Vector2(x - hl[0], z - hl[1]).length() / float(hl[2])
		if rho < 1.0:
			best = maxf(best, float(hl[3]) * sqrt(1.0 - rho * rho))
	return best


## free(x, z, pay): bölümün alanı dışı mı (HornWorld._free). Yalnız dünyada gerçekten duran yapıların silueti kurulur.
static func skyline(parent: Node3D, free: Callable, region: String, keep: Array = []) -> MeshInstance3D:
	var k := MeshKit.new()
	var st := {"uv": PackedVector2Array(), "uv2": PackedVector2Array()}
	var S := Vector3(1.03, 1.02, 1.03)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7071453
	# Yedi tepe: alçak kubbe (sıcak toprak rengi) ve üstünde kat kat kiremit çatılı evler
	for hl: Array in SK_HILLS:
		var hc := Vector3(hl[0], 0, hl[1])
		if not free.call(hc.x, hc.z, 40.0) or _sk_never(hc, keep):
			continue
		var r: float = hl[2]
		var H: float = hl[3]
		var by := World1453.surface_h(hc.x, hc.z) - 3.0
		var i0 := k.v.size()
		k.dome(Transform3D(Basis(), Vector3(hc.x, by, hc.z)), r, SK_HILL, (H + 3.0) / r, 14, 4)
		for q in 70:
			var a := rng.randf() * TAU
			var rho := sqrt(rng.randf()) * 0.9
			var x := hc.x + cos(a) * rho * r
			var z := hc.z + sin(a) * rho * r
			if not free.call(x, z, 6.0):
				continue
			var y := by + (H + 3.0) * sqrt(1.0 - rho * rho)
			var w := rng.randf_range(7.0, 12.0)
			var dd := rng.randf_range(6.0, 10.0)
			var hh := rng.randf_range(4.0, 7.0) + rho * 3.0
			var b := Basis(Vector3.UP, rng.randf() * TAU)
			k.box(Transform3D(b, Vector3(x, y + hh * 0.5 - 1.5, z)), Vector3(w, hh, dd), SK_WALLS[q % SK_WALLS.size()])
			k.gable(Transform3D(b, Vector3(x, y + hh - 1.5, z)), Vector3(w + 0.8, 2.4, dd + 0.8), SK_ROOFS[q % SK_ROOFS.size()])
		_sk_mark(k, st, i0, Vector3(hc.x, by, hc.z), -1.0)
	# Ayasofya: yerdeki modelin (ByzCity.aya_exterior, World1453.far_aya) silueti, aynı yerde ve yönde: ~35 m gövde, köşe
	# payandaları, 16 m'de kasnak, basık kurşun kubbe, eksende iki yarım kubbe (eskiden iki kat büyük ayrı bir model)
	var ay: Vector3 = World1453.LANDMARKS["ayasofya"]
	if region != "byz_aya" and free.call(ay.x, ay.z, 60.0) and not _sk_never(ay, keep):
		var i0 := k.v.size()
		var rb := World1453.region("byz_aya")
		var p := rb * ByzCity.AYA
		var b := Transform3D(rb.basis.scaled(S), p)
		_sk_ayasofya(k, b)
		_sk_mark(k, st, i0, p, _sk_lift(p.x, p.z))
	# Iustinianus Sütunu (Augustaion; atlı heykelin kaba kütlesi)
	var au: Vector3 = World1453.LANDMARKS["augustaion"]
	if region != "byz_aya" and free.call(au.x, au.z, 22.0) and not _sk_never(au, keep):
		var i0 := k.v.size()
		var g := _ground(au, 6.0)
		var p := Vector3(au.x, lerpf(g.x, g.y, 0.6), au.z)
		k.cyl(Transform3D(Basis(), p), 1.5, 31.0, SK_STONE.darkened(0.15), 8)
		k.box(Transform3D(Basis(), p + Vector3(0, 33.0, 0)), Vector3(1.6, 3.0, 4.0), SK_BRICK.darkened(0.2))
		_sk_mark(k, st, i0, p, _sk_lift(p.x, p.z))
	# Havariyun (HornWorld._monuments)
	var ap: Vector3 = World1453.LANDMARKS["apostles"]
	if free.call(ap.x, ap.z, 30.0) and not _sk_never(ap, keep):
		var i0 := k.v.size()
		var c := Vector3(ap.x, HornWorld.east_surf(ap.x, ap.z) - 0.5, ap.z)
		var b := Transform3D(Basis.from_scale(S), c)
		k.box(b * _sk_at(0, 7, 0), Vector3(46, 14, 14), SK_BRICK)
		k.box(b * _sk_at(0, 7, 0), Vector3(14, 14, 46), SK_BRICK)
		for o: Vector3 in [Vector3.ZERO, Vector3(16, 0, 0), Vector3(-16, 0, 0), Vector3(0, 0, 16), Vector3(0, 0, -16)]:
			var r := 6.0 if o == Vector3.ZERO else 4.8
			k.cyl(b * _sk_at(o.x, 14.0, o.z), r + 0.1, 4.0, SK_BRICK.lightened(0.08), 12)
			k.dome(b * _sk_at(o.x, 18.0, o.z), r + 0.4, SK_LEAD, 0.64, 12, 3)
		_sk_mark(k, st, i0, c, _sk_lift(c.x, c.z))
	# Pantokrator (Landmarks1453._pantokrator: üç kilise, narteks)
	var pk: Vector3 = World1453.LANDMARKS["pantokrator"]
	if free.call(pk.x, pk.z, 30.0) and not _sk_never(pk, keep):
		var i0 := k.v.size()
		var g := _ground(pk, 26.0)
		var c := Vector3(pk.x, lerpf(g.x, g.y, 0.6), pk.z)
		var b := Transform3D(Basis.from_scale(S), c)
		for ch: Array in [[-17.5, 30.0, [-3.0], 12.0], [0.0, 26.0, [-5.0, 5.0], 10.0], [17.5, 34.0, [-5.0], 13.0]]:
			var ox: float = ch[0]
			var L: float = ch[1]
			var h: float = ch[3]
			var cz := 16.0 - L * 0.5
			k.box(b * _sk_at(ox, (h + 2.8) * 0.5 - 0.5, cz - 1.0), Vector3(13.8, h + 3.8, L + 2.4), SK_BRICK)
			for dz: float in ch[2]:
				var r := 4.6 if ox != 0.0 else 3.6
				k.cyl(b * _sk_at(ox, h + 1.0, cz + dz), r + 0.2, 4.6, SK_BRICK.lightened(0.08), 10)
				k.dome(b * _sk_at(ox, h + 5.5, cz + dz), r * 1.04 + 0.25, SK_LEAD, 0.64, 10, 3)
		k.box(b * _sk_at(0, 5.0, 19.9), Vector3(49.6, 11.0, 8.6), SK_BRICK.lightened(0.04))
		_sk_mark(k, st, i0, c, _sk_lift(c.x, c.z))
	# Konstantin Sütunu (porfir; yerdeki sütunun ölçüsü: ByzCity.column_parts)
	var col: Vector3 = World1453.LANDMARKS["column"]
	if region != "byz_aya" and free.call(col.x, col.z, 24.0) and not _sk_never(col, keep):
		var i0 := k.v.size()
		var y := HornWorld.east_surf(col.x, col.z)
		k.box(Transform3D(Basis(), Vector3(col.x, y + 1.5, col.z)), Vector3(4.2, 3.0, 4.2), SK_STONE)
		k.cyl(Transform3D(Basis(), Vector3(col.x, y + 3.0, col.z)), 1.55, ByzCity.COLUMN_TOP - 3.0, Color("8a4a4a"), 8)
		_sk_mark(k, st, i0, Vector3(col.x, y - 0.5, col.z), _sk_lift(col.x, col.z))
	# Bozdoğan Kemeri (HornWorld._monuments: ayaklar ve iki kuşak); tepeler arasındaki vadiyi aşar
	var a: Vector3 = World1453.LANDMARKS["aqueduct_a"]
	var e: Vector3 = World1453.LANDMARKS["aqueduct_b"]
	var mid := (a + e) * 0.5
	if free.call(mid.x, mid.z, 6.0) and not _sk_never(mid, keep):
		var i0 := k.v.size()
		var n := int(a.distance_to(e) / 9.0)
		var yb := Basis(Vector3.UP, atan2(e.x - a.x, e.z - a.z))
		var top := HornWorld.aqueduct_top()
		for q in n + 1:
			var p := a.lerp(e, float(q) / n)
			if not free.call(p.x, p.z, 6.0):
				continue
			var g := HornWorld.east_surf(p.x, p.z)
			k.box(Transform3D(yb, Vector3(p.x, (top + g) * 0.5 - 1.0, p.z)), Vector3(3.45, top - g + 2.2, 3.25), SK_STONE)
		for lvl: float in [top - 9.0, top - 0.5]:
			k.box(Transform3D(yb, Vector3(mid.x, lvl, mid.z)), Vector3(3.6, 1.8, a.distance_to(e) + 3.4), SK_STONE.darkened(0.06))
		_sk_mark(k, st, i0, Vector3(mid.x, HornWorld.east_surf(mid.x, mid.z), mid.z), _sk_lift(mid.x, mid.z))
	# Galata Kulesi (GalataView: gövde, şerefe, külah)
	var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
	if free.call(tw.x, tw.z, 2.0) and not _sk_never(tw, keep):
		var i0 := k.v.size()
		var ty := HornWorld.north_surf(tw.x, tw.z) - 1.0
		var gy := World1453.galata_top(tw) - 1.2
		var base := Transform3D(Basis(), Vector3(tw.x, ty, tw.z))
		k.cyl(base, 4.4, gy + 3.1 - ty, SK_STONE, 12)
		k.cyl(base * _sk_at(0, gy - 1.1 - ty, 0), 5.45, 1.3, SK_STONE.darkened(0.1), 12)
		k.cyl(base * _sk_at(0, gy + 3.0 - ty, 0), 4.6, 7.8, SK_LEAD.darkened(0.15), 12, 0.0)
		_sk_mark(k, st, i0, Vector3(tw.x, ty, tw.z), 0.0)
	if k.is_empty():
		return null
	var arr := front_faces(k.arrays())
	arr[Mesh.ARRAY_TEX_UV] = st["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = st["uv2"]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "Skyline"
	mi.mesh = am
	mi.material_override = skyline_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Gölgelendirici köşeleri yükseltir ve büyütür: görünürlük kutusu buna yetsin
	mi.extra_cull_margin = 120.0
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	parent.add_child(mi)
	return mi


## MeshKit üçgenleri dışarıdan saat yönünün tersine dizer; Godot'nun ön yüzü saat yönü (CityStream bu yüzden yüz
## ayıklamayı kapatır). Arka yüz ayıklamalı kendi gölgelendiricilerimiz için her üçgenin iki köşesi yer değiştirir.
static func front_faces(arr: Array) -> Array:
	for a: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var src = arr[a]
		for i in range(0, src.size() - 2, 3):
			var t = src[i + 1]
			src[i + 1] = src[i + 2]
			src[i + 2] = t
		arr[a] = src
	return arr


static func _sk_at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))


## i0'dan bu yana eklenen köşelere parçanın tabanını ve türünü yazar (gölgelendirici uzaklığı parça başına ölçer)
static func _sk_mark(k: MeshKit, st: Dictionary, i0: int, base: Vector3, lift: float) -> void:
	for i in k.v.size() - i0:
		st["uv"].append(Vector2(base.x, base.z))
		st["uv2"].append(Vector2(base.y, lift))


# ---------------------------------------------------------------- gemiler (görünüş)

## Gemi ağları: yerel +z baş, su yüzü y 0; köşe renkli, tek ağ. Tek kurucu: zincirin ardındaki ve iskelelerdeki tüccar
## gemileri, Diplokionion'daki kadırgalar, Haliç'te dolaşan tekneler. Yalnız görünüş (oynanışta kullanılan gemiler
## bölümlerin kendi sahnesindedir, dokunulmaz).
##   carrack_genoa / carrack_venice / carrack: kalın gövdeli nef: kıç ve baş kasarası, iki direk ve kıçta latin direği,
##     şişkin kare yelkenler (Ceneviz: beyaz üstüne kırmızı haç; Venedik: kırmızı-krem şeritler), halatlar, flama
##   galley / galley_ott: uzun alçak kadırga, mahmuzlu baş, kürek dizisi, latin yelken, kıçta köşk, sancak
##   fisher: latin yelkenli balıkçı teknesi; row: kayık ve iki kürekçi
##   "_w" eki: hareket eden tekne (pruvada köpük, kıçta dümen suyu izi)
static var _ships := {}

const SH_TAR := Color("2e241e")
const SH_HULL := Color("5a3e28")
const SH_DECK := Color("9a7a50")
const SH_ROPE := Color("3a3026")
const SH_SAIL := Color("ece4d0")
const SH_FOAM := Color("eef2f2")


static var _ship_mat: StandardMaterial3D


## Gemi malzemesi: köşe renkli, toon; DIŞ ÇİZGİ YOK. (Dressing._material'ın dış çizgisi ters yüz kabuğu çizer: ince çift
## yüzlü yelkenlerde ve kürek çubuklarında uzaktan siyah benekler/lekeler çıkarıyordu: gemiler "koyu küme" gibi okunuyordu.)
static func ship_material() -> StandardMaterial3D:
	if _ship_mat == null:
		_ship_mat = StandardMaterial3D.new()
		_ship_mat.vertex_color_use_as_albedo = true
		_ship_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_ship_mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
		_ship_mat.roughness = 0.9
		_ship_mat.metallic_specular = 0.2
		_ship_mat.rim_enabled = true
		_ship_mat.rim = 0.2
		_ship_mat.rim_tint = 0.6
	return _ship_mat


static func ship_mesh(kind: String) -> ArrayMesh:
	if _ships.has(kind):
		return _ships[kind]
	var k := MeshKit.new()
	var wake := kind.ends_with("_w")
	var base := kind.trim_suffix("_w")
	var L := 6.0
	match base:
		"carrack_genoa", "carrack_venice", "carrack":
			L = _carrack(k, base)
		"galley", "galley_ott":
			L = _galley(k, base)
		"fisher":
			L = _fisher(k)
		_:
			L = _rowboat(k)
	if wake:
		_wake(k, L)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, front_faces(k.arrays()))
	_ships[kind] = am
	return am


## Yönlü üçgen: dış yüz out yönüne bakacak sırayla (MeshKit kuralı: dışarıdan saat yönünün tersi)
static func _ot(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) < 0.0:
		k._tri(Transform3D.IDENTITY, a, c, b, col)
	else:
		k._tri(Transform3D.IDENTITY, a, b, c, col)


static func _oq(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	_ot(k, a, b, c, col, out)
	_ot(k, a, c, d, col, out)


## İki yüzlü üçgen (yelken, flama)
static func _tri2(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	k._tri(Transform3D.IDENTITY, a, b, c, col)
	k._tri(Transform3D.IDENTITY, a, c, b, col.darkened(0.1))


## a'dan b'ye kare kesitli çubuk (direk, seren, halat, kürek)
static func _rod(k: MeshKit, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var up := b - a
	var len := up.length()
	if len < 0.01:
		return
	var y := up / len
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	k.box(Transform3D(Basis(x * r * 2.0, y * len, z * r * 2.0), (a + b) * 0.5), Vector3.ONE, col)


## Gövde: istasyonlar boyunca (kıçtan başa) yarı genişlik, güverte ve omurga yüksekliği; kuşaklar: alt (katran), gövde,
## boya kuşağı, küpeşte. Döndürür: [güvertenin yüksekliği (orta), istasyonlar [z, w, yt]]
static func _hull(k: MeshKit, L: float, B: float, D: float, T: float, sheer: float, stern_w: float, paint: Color, hull := SH_HULL) -> Array:
	var N := 10
	var st: Array = []
	for i in N + 1:
		var t := float(i) / N
		var z := lerpf(-L * 0.5, L * 0.5, t)
		var w := B * 0.5 * maxf(pow(sin(PI * clampf(t * 0.94 + 0.03, 0.0, 1.0)), 0.6), stern_w * (1.0 - t * 2.0))
		if t >= 1.0:
			w = 0.05
		var yt := D + sheer * pow(absf(t - 0.45) * 2.0, 2.0)
		var yb := -T * (1.0 - pow(absf(t - 0.5) * 2.0, 3.0) * 0.7)
		st.append([z, w, yt, yb])
	for s: float in [-1.0, 1.0]:
		for i in N:
			var p: Array = []
			for j in [i, i + 1]:
				var z: float = st[j][0]
				var w: float = st[j][1]
				var yt: float = st[j][2]
				var yb: float = st[j][3]
				p.append([Vector3(0, yb, z), Vector3(s * w * 0.8, yb * 0.35, z), Vector3(s * w, 0.15, z),
					Vector3(s * w * 1.02, yt * 0.6, z), Vector3(s * w * 0.96, yt, z)])
			var cols := [SH_TAR, SH_TAR.lightened(0.1), hull, paint]
			for b in 4:
				var out := Vector3(s, -0.6 if b == 0 else 0.0, 0)
				_oq(k, p[0][b], p[1][b], p[1][b + 1], p[0][b + 1], cols[b], out)
			# Küpeştenin iç yüzü ve güverte
			var d0 := Vector3(s * (st[i][1] as float) * 0.88, (st[i][2] as float) - 0.35, st[i][0])
			var d1 := Vector3(s * (st[i + 1][1] as float) * 0.88, (st[i + 1][2] as float) - 0.35, st[i + 1][0])
			_oq(k, p[0][4], p[1][4], d1, d0, hull.darkened(0.2), Vector3(-s, 0.3, 0))
			_oq(k, d0, d1, Vector3(0, d1.y, d1.z), Vector3(0, d0.y, d0.z), SH_DECK, Vector3.UP)
	# Kıç aynası ve baş bodoslaması
	var s0: Array = st[0]
	var tr := [Vector3(0, s0[3], s0[0]), Vector3(s0[1] * 0.8, s0[3] * 0.35, s0[0]), Vector3(s0[1], 0.15, s0[0]),
		Vector3(s0[1] * 1.02, s0[2] * 0.6, s0[0]), Vector3(s0[1] * 0.96, s0[2], s0[0])]
	var c0 := Vector3(0, (s0[2] as float) * 0.5, s0[0])
	for s: float in [-1.0, 1.0]:
		for b in 4:
			var a: Vector3 = tr[b] * Vector3(s, 1, 1)
			var e: Vector3 = tr[b + 1] * Vector3(s, 1, 1)
			_ot(k, c0, a, e, hull.darkened(0.1) if b > 1 else SH_TAR, Vector3(0, 0, -1))
		_ot(k, c0, tr[4] * Vector3(s, 1, 1), Vector3(0, s0[2], s0[0]), paint.darkened(0.1), Vector3(0, 0, -1))
	return [(st[5][2] as float) - 0.35, st]


## Şişkin kare yelken: genişlik W, yükseklik H, üst kenarın ortası top, z'de karına doğru şişer (iki yüzlü, ızgara)
static func _square_sail(k: MeshKit, top: Vector3, W: float, H: float, bulge: float, base: Color, pattern: String) -> void:
	var nu := 5
	var nv := 3
	var pt := func(u: int, v: int) -> Vector3:
		var fu := float(u) / nu * 2.0 - 1.0
		var fv := float(v) / nv
		return top + Vector3(fu * W * 0.5 * (1.0 - fv * 0.08), -fv * H, bulge * (1.0 - fu * fu) * sin(fv * PI * 0.9 + 0.15))
	for u in nu:
		for v in nv:
			var col := base
			match pattern:
				"cross":
					if u == 2 or v == 1:
						col = Color("b02028")
				"stripes":
					col = Color("a8242a") if u % 2 == 0 else base
			_tri2(k, pt.call(u, v), pt.call(u + 1, v), pt.call(u + 1, v + 1), col)
			_tri2(k, pt.call(u, v), pt.call(u + 1, v + 1), pt.call(u, v + 1), col)


## Latin yelken: seren a (alt, önde) → b (üst, arkada) boyunca, yelkenin alt köşesi c; ortası şişer
static func _lateen(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, bulge: Vector3, col: Color) -> void:
	var m1 := (a + b) * 0.5
	var m2 := (b + c) * 0.5 + bulge * 0.6
	var m3 := (a + c) * 0.5 + bulge * 0.6
	var mid := (a + b + c) / 3.0 + bulge
	for tri: Array in [[a, m1, mid], [m1, b, mid], [b, m2, mid], [m2, c, mid], [c, m3, mid], [m3, a, mid]]:
		_tri2(k, tri[0], tri[1], tri[2], col)


## Flama: direğin tepesinden rüzgâr yönünde uzun ince üçgen
static func _pennant(k: MeshKit, top: Vector3, len: float, col: Color) -> void:
	_tri2(k, top, top + Vector3(0, -0.7, 0), top + Vector3(0.3, -0.45, -len), col)


static func _carrack(k: MeshKit, kind: String) -> float:
	var L := 24.0
	var paint := Color("b8963e") if kind == "carrack_venice" else (Color("a8242a") if kind == "carrack_genoa" else Color("3e5478"))
	var h := _hull(k, L, 7.4, 3.0, 1.6, 1.6, 0.62, paint)
	var dy: float = h[0]
	# Kıç kasarası (iki kat) ve baş kasarası (üçgen çıkıntı)
	k.box(Transform3D(Basis(), Vector3(0, dy + 1.6, -L * 0.36)), Vector3(6.0, 3.2, 5.6), SH_HULL.lightened(0.05))
	k.box(Transform3D(Basis(), Vector3(0, dy + 3.6, -L * 0.40)), Vector3(5.0, 1.0, 3.8), paint)
	k.box(Transform3D(Basis(), Vector3(0, dy + 1.4, L * 0.36)), Vector3(4.2, 2.4, 4.0), SH_HULL.lightened(0.05))
	k.box(Transform3D(Basis(), Vector3(0, dy + 2.8, L * 0.37)), Vector3(4.4, 0.4, 4.2), paint)
	# Direkler: ana direk, baş direği, kıçta latin direği; serenler
	var main := Vector3(0, dy, 0.5)
	var fore := Vector3(0, dy, L * 0.3)
	var miz := Vector3(0, dy, -L * 0.3)
	_rod(k, main, main + Vector3(0, 19.0, 0), 0.28, SH_HULL.darkened(0.2))
	_rod(k, fore, fore + Vector3(0, 13.0, 0), 0.2, SH_HULL.darkened(0.2))
	_rod(k, miz, miz + Vector3(0, 11.0, 0), 0.18, SH_HULL.darkened(0.2))
	k.cyl(Transform3D(Basis(), main + Vector3(0, 16.5, 0)), 1.0, 1.0, SH_HULL, 8)          # gabya (direk sepeti)
	_rod(k, main + Vector3(-6.0, 15.4, 0.4), main + Vector3(6.0, 15.4, 0.4), 0.14, SH_HULL.darkened(0.25))
	_rod(k, fore + Vector3(-4.0, 11.6, 0.3), fore + Vector3(4.0, 11.6, 0.3), 0.12, SH_HULL.darkened(0.25))
	var pat := "cross" if kind == "carrack_genoa" else ("stripes" if kind == "carrack_venice" else "")
	_square_sail(k, main + Vector3(0, 15.2, 0.6), 11.6, 10.0, 2.2, SH_SAIL, pat)
	_square_sail(k, fore + Vector3(0, 11.4, 0.5), 7.6, 6.6, 1.4, SH_SAIL, "")
	_lateen(k, miz + Vector3(0, 3.0, 3.2), miz + Vector3(0, 12.0, -4.2), miz + Vector3(0, 2.6, -3.6), Vector3(1.0, 0, 0), SH_SAIL.darkened(0.04))
	_rod(k, miz + Vector3(0, 3.0, 3.2), miz + Vector3(0, 12.0, -4.2), 0.1, SH_HULL.darkened(0.25))
	# Cıvadra (bowsprit), halatlar: baş ve kıç istinga, iki yanda çarmıh
	var bow := Vector3(0, dy + 2.6, L * 0.5)
	_rod(k, bow, bow + Vector3(0, 2.4, 6.0), 0.15, SH_HULL.darkened(0.2))
	_rod(k, main + Vector3(0, 18.6, 0), bow + Vector3(0, 2.2, 5.4), 0.05, SH_ROPE)
	_rod(k, main + Vector3(0, 18.6, 0), Vector3(0, dy + 3.8, -L * 0.44), 0.05, SH_ROPE)
	_rod(k, fore + Vector3(0, 12.6, 0), bow + Vector3(0, 2.3, 5.8), 0.04, SH_ROPE)
	for s: float in [-1.0, 1.0]:
		for dz: float in [-1.2, 0.0, 1.2]:
			_rod(k, main + Vector3(0, 16.0, 0), Vector3(s * 3.6, dy + 0.4, 0.5 + dz), 0.04, SH_ROPE)
		_rod(k, fore + Vector3(0, 11.0, 0), Vector3(s * 3.0, dy + 0.4, L * 0.3), 0.04, SH_ROPE)
	# Flama ve sancak
	var flag := Color("ece6d8") if kind == "carrack_genoa" else (Color("a8242a") if kind == "carrack_venice" else Color("2a4a8a"))
	_pennant(k, main + Vector3(0, 19.0, 0), 5.0, flag)
	_pennant(k, Vector3(0, dy + 6.4, -L * 0.42), 2.6, flag)
	if kind == "carrack_genoa":
		_tri2(k, Vector3(0, dy + 5.9, -L * 0.44), Vector3(0, dy + 6.2, -L * 0.44 - 0.5), Vector3(0, dy + 5.6, -L * 0.44 - 1.6), Color("b02028"))
	elif kind == "carrack_venice":
		_tri2(k, Vector3(0, dy + 5.9, -L * 0.44), Vector3(0, dy + 6.2, -L * 0.44 - 0.5), Vector3(0, dy + 5.6, -L * 0.44 - 1.6), Color("d8b040"))
	return L


static func _galley(k: MeshKit, kind: String) -> float:
	var L := 30.0
	var ott := kind == "galley_ott"
	var paint := Color("8a2b22") if ott else Color("2a4a6a")
	var h := _hull(k, L, 4.6, 1.5, 0.8, 0.5, 0.45, paint)
	var dy: float = h[0]
	# Mahmuz (baştaki çıkıntı) ve kıç köşkü
	_rod(k, Vector3(0, 0.9, L * 0.5 - 0.5), Vector3(0, 1.2, L * 0.5 + 4.0), 0.22, SH_HULL.darkened(0.15))
	k.box(Transform3D(Basis(), Vector3(0, dy + 1.1, -L * 0.38)), Vector3(3.6, 2.2, 4.2), paint.lightened(0.1))
	k.box(Transform3D(Basis(), Vector3(0, dy + 2.35, -L * 0.38)), Vector3(4.0, 0.3, 4.6), paint.darkened(0.1))
	# Kürekler: iki yanda 12'şer, suya eğik
	for s: float in [-1.0, 1.0]:
		for q in 12:
			var z := -L * 0.3 + q * (L * 0.6 / 11.0)
			_rod(k, Vector3(s * 1.6, dy + 0.5, z), Vector3(s * 7.4, -0.4, z - 0.8), 0.06, SH_DECK.darkened(0.25))
	# Direk, latin seren ve yelken, sancak
	var m := Vector3(0, dy, L * 0.12)
	_rod(k, m, m + Vector3(0, 13.0, 0), 0.2, SH_HULL.darkened(0.2))
	var ya := m + Vector3(0, 3.0, 9.0)
	var yb := m + Vector3(0, 16.0, -9.5)
	_rod(k, ya, yb, 0.12, SH_HULL.darkened(0.25))
	_lateen(k, ya, yb, m + Vector3(0, 2.4, -7.0), Vector3(1.4, 0, 0), SH_SAIL if not ott else Color("efe6d2"))
	_rod(k, m + Vector3(0, 12.6, 0), Vector3(0, dy + 1.0, L * 0.47), 0.04, SH_ROPE)
	_rod(k, m + Vector3(0, 12.6, 0), Vector3(0, dy + 1.0, -L * 0.42), 0.04, SH_ROPE)
	_pennant(k, m + Vector3(0, 13.0, 0), 4.5, Color("c8262f") if ott else Color("ece6d8"))
	_pennant(k, Vector3(0, dy + 4.2, -L * 0.44), 2.4, Color("c8262f") if ott else Color("a8242a"))
	_rod(k, Vector3(0, dy + 2.4, -L * 0.44), Vector3(0, dy + 4.3, -L * 0.44), 0.05, SH_HULL)
	return L


static func _fisher(k: MeshKit) -> float:
	var L := 8.0
	var h := _hull(k, L, 2.4, 0.9, 0.5, 0.4, 0.4, Color("3e6a5a"))
	var dy: float = h[0]
	var m := Vector3(0, dy, 1.2)
	_rod(k, m, m + Vector3(0, 6.5, 0), 0.08, SH_HULL.darkened(0.2))
	var ya := m + Vector3(0, 1.0, 3.4)
	var yb := m + Vector3(0, 7.6, -3.4)
	_rod(k, ya, yb, 0.06, SH_HULL.darkened(0.25))
	_lateen(k, ya, yb, m + Vector3(0, 0.7, -2.8), Vector3(0.7, 0, 0), SH_SAIL.darkened(0.06))
	k.box(Transform3D(Basis(), Vector3(0, dy + 0.5, -2.2)), Vector3(0.45, 0.9, 0.35), Color("94382c"))
	k.box(Transform3D(Basis(), Vector3(0, dy + 1.1, -2.2)), Vector3(0.3, 0.3, 0.3), Color("d8b090"))
	k.box(Transform3D(Basis(), Vector3(0.4, dy + 0.2, -0.6)), Vector3(0.9, 0.3, 0.9), Color("7a6a50"))      # ağ yığını
	return L


static func _rowboat(k: MeshKit) -> float:
	var L := 5.6
	var h := _hull(k, L, 1.7, 0.6, 0.35, 0.25, 0.5, Color("7a5a3a"))
	var dy: float = h[0]
	for z: float in [-0.9, 0.9]:
		k.box(Transform3D(Basis(), Vector3(0, dy + 0.5, z)), Vector3(0.45, 0.9, 0.35), Color("7a4a32") if z < 0.0 else Color("3e5478"))
		k.box(Transform3D(Basis(), Vector3(0, dy + 1.1, z)), Vector3(0.3, 0.3, 0.3), Color("d8b090"))
		for s: float in [-1.0, 1.0]:
			_rod(k, Vector3(s * 0.7, dy + 0.5, z), Vector3(s * 2.6, -0.3, z - 0.3), 0.05, SH_DECK.darkened(0.2))
	return L


## Hareket eden teknenin köpüğü: pruvada iki yana açılan bıyık, kıçta uzayan dümen suyu (su yüzünün hemen üstünde)
static func _wake(k: MeshKit, L: float) -> void:
	var y := 0.06
	var bz := L * 0.5
	for s: float in [-1.0, 1.0]:
		_ot(k, Vector3(0, y, bz + 0.3), Vector3(s * L * 0.12, y, bz - L * 0.25), Vector3(s * L * 0.22, y, bz - L * 0.55), SH_FOAM, Vector3.UP)
	# Kıçta dümen suyu: eskiden tek parça, 2,2 gemi boyunda düz beyaz bir bıçak (uzaktan suyun üstünde yatık beyaz "T"/bıçak
	# gibi okunuyordu). Şimdi kopuk köpük yamaları: ortada üç küçülen leke, iki yanda açılan "V" izinin kesik parçaları
	var sz := -L * 0.5
	var foam := Color("e2eaeb")
	for i in 3:
		var z0 := sz - 0.05 * L - i * 0.38 * L
		var hw := L * 0.07 * (1.0 - i * 0.25)
		_oq(k, Vector3(-hw, y, z0), Vector3(hw, y, z0), Vector3(hw * 0.8, y, z0 - 0.28 * L), Vector3(-hw * 0.8, y, z0 - 0.28 * L), foam.darkened(0.03 * i), Vector3.UP)
	for sd: float in [-1.0, 1.0]:
		for i in 4:
			var t0 := 0.15 + i * 0.5
			var t1 := t0 + 0.3
			var x0 := sd * L * (0.08 + 0.11 * t0)
			var x1 := sd * L * (0.08 + 0.11 * t1)
			var w := L * 0.018 * (1.0 + i * 0.2)
			_oq(k, Vector3(x0 - w, y, sz - t0 * L), Vector3(x0 + w, y, sz - t0 * L), Vector3(x1 + w, y, sz - t1 * L), Vector3(x1 - w, y, sz - t1 * L), foam.darkened(0.04 * i), Vector3.UP)


# ---------------------------------------------------------------- Haliç kıyısı (alçak rıhtım + toprak yamaç)
## Şehir kıyı suru yamacın tepesinde durur; sudan surun dibine kadar inen yamaç artık taş kaplı değil:
##   · su çizgisinde alçak (≈2 m) taş rıhtım: ıslak koyu taş, yosun bandı, sıra taş; üstünde dar rıhtım yolu (bağlama
##     babaları, fıçı, sandık, balya, ağ, balıkçı barakası, çekili kayık), aralıklarla suya inen basamaklar
##   · rıhtımın üstü toprak ve kaya: köşe renkli (toprak, kuru ot, zeytin, yeşil) kaplama, kaya, çalı, servi, incir,
##     bostan sekileri (istinat duvarı + tarla), surdaki kapılara ve yan kapılara tırmanan patikalar ve taş merdivenler
## Hepsi görünüş: arazi yüksekliği ve çarpışma değişmez (düğümler no_walk). 240 m'lik parça başına tek köşe renkli ağ.

const SH_STEP := 15.0           # çizgi aralığı (z)
const SH_Q := 4.5               # rıhtım yolunun genişliği
const SH_OFF := 0.6             # kaplama arazinin üstünde (uzakta derinlik çakışması olmasın)
const SH_WALL_X := -701.5       # kıyı surunun dış yüzü
const SH_RIB := [0.0, 0.14, 0.3, 0.48, 0.66, 0.84, 1.0]
const QY_BLOCK := [Color("8c826b"), Color("7d735d"), Color("968c75"), Color("71694e"), Color("857a61"), Color("a0967d")]
const QY_MOSS := Color("4e5c32")
const QY_WET := Color("393e34")
const SH_SOIL := Color("7a6746")
const SH_DRY := Color("8c8052")
const SH_OLIVE := Color("6c733f")
const SH_GREEN := Color("557039")
const SH_ROCK := Color("9a9282")
const SH_CLAY := Color("89613f")


static func _sh_hash(x: float, z: float) -> float:
	return fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)


static func _sh_color(x: float, z: float, rel: float, steep: float) -> Color:
	var n := 0.5 + 0.2 * sin(z * 0.043 + x * 0.11) + 0.2 * sin(z * 0.017 - x * 0.07 + 2.1) + 0.15 * sin(z * 0.11 + x * 0.05)
	var m := 0.5 + 0.5 * sin(z * 0.13 + x * 0.21 + 0.7)
	var c := SH_SOIL.lerp(SH_CLAY, (1.0 - smoothstep(0.0, 0.2, n - 0.2)))
	c = c.lerp(SH_DRY, smoothstep(0.3, 0.45, n))
	c = c.lerp(SH_OLIVE, smoothstep(0.5, 0.62, n))
	c = c.lerp(SH_GREEN, smoothstep(0.62, 0.78, n) * (1.0 - 0.5 * rel))
	if (steep > 0.55 and m > 0.45) or m > 0.86:
		c = c.lerp(SH_ROCK, 0.7)
	var j := _sh_hash(x, z)
	return c.darkened(0.1 * j).lightened(0.05 * (1.0 - j))


## Su çizgisinin x'i (z'deki arazi suyun altından üstüne çıktığı yer); yoksa INF
static func shore_xw(z: float, sea_y: float, vis: Callable) -> float:
	var x := -770.0
	if float(vis.call(x, z)) > sea_y + 0.02:
		return -770.0
	while x < -703.0:
		var x2 := minf(x + 3.0, -702.0)
		if float(vis.call(x2, z)) > sea_y + 0.02:
			var lo := x
			var hi := x2
			for _j in 5:
				var mid := (lo + hi) * 0.5
				if float(vis.call(mid, z)) > sea_y + 0.02:
					hi = mid
				else:
					lo = mid
			return hi
		x = x2
	return INF


## i. çizgi (z = z_top − 15 i): su çizgisi, rıhtım yolu yüksekliği, yamaç kaplamasının köşeleri ve renkleri
static func shore_line(i: int, z_top: float, sea_y: float, vis: Callable, cache: Dictionary) -> Dictionary:
	if cache.has(i):
		return cache[i]
	var z := z_top - SH_STEP * i
	var r := {"z": z, "ok": false}
	var xw := shore_xw(z, sea_y, vis)
	if xw > -758.0 and xw < SH_WALL_X - 6.0:
		var xf := xw + 0.1
		var xb := xf + clampf((SH_WALL_X - xw) * 0.4, 2.2, SH_Q)      # dar kıyıda (surun dibine 6-11 m) rıhtım yolu da daralır
		var ys := 0.0
		for dz: float in [-7.5, 0.0, 7.5]:
			ys += float(vis.call(xb, z + dz))
		var yq := clampf(ys / 3.0 + 0.1, sea_y + 1.5, sea_y + 2.4)
		var rib := PackedVector3Array()
		var rc := PackedColorArray()
		var x_end := SH_WALL_X - 0.1
		for c in SH_RIB.size():
			var x := lerpf(xb, x_end, float(SH_RIB[c]))
			var y := float(vis.call(x, z)) + SH_OFF
			if c == 0:
				y = maxf(y, yq)
			rib.append(Vector3(x, y, z))
		for c in rib.size():
			var c2 := mini(c + 1, rib.size() - 1)
			var c1 := c2 - 1 if c == rib.size() - 1 else c
			var steep := (rib[c2].y - rib[c1].y) / maxf(rib[c2].x - rib[c1].x, 0.1)
			rc.append(_sh_color(rib[c].x, z, float(SH_RIB[c]), steep))
		r = {"z": z, "ok": true, "xw": xw, "xf": xf, "xb": xb, "yq": yq, "rib": rib, "rc": rc}
	cache[i] = r
	return r


static func _sh_tri(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, out: Vector3) -> void:
	var nn := (b - a).cross(c - a)
	if nn.length_squared() < 1e-9:
		return
	if nn.dot(out) < 0.0:
		var t := b
		b = c
		c = t
		var tc := cb
		cb = cc
		cc = tc
		nn = -nn
	nn = nn.normalized()
	k.v.append(a)
	k.v.append(b)
	k.v.append(c)
	for q in 3:
		k.n.append(nn)
	k.c.append(ca)
	k.c.append(cb)
	k.c.append(cc)


static func _sh_quad(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, out: Vector3) -> void:
	_sh_tri(k, a, b, c, ca, cb, cc, out)
	_sh_tri(k, a, c, d, ca, cc, cd, out)


static func _sh_flat(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, col: Color, ctr: Vector3) -> void:
	_sh_tri(k, a, b, c, col, col, col, (a + b + c) / 3.0 - ctr)


## Düzensiz kaya: taban halkası, orta halka, tepe (15 üçgen)
static func _sh_rock(k: MeshKit, p: Vector3, r: float, h: float, col: Color, rng: RandomNumberGenerator) -> void:
	var n := 5
	var base: Array[Vector3] = []
	var mid: Array[Vector3] = []
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * i / n + rng.randf_range(-0.25, 0.25)
		var rr := r * rng.randf_range(0.8, 1.2)
		base.append(p + Vector3(cos(a) * rr, -0.4, sin(a) * rr))
		mid.append(p + Vector3(cos(a + 0.3) * rr * 0.62, h * rng.randf_range(0.55, 0.8), sin(a + 0.3) * rr * 0.62))
	var apex := p + Vector3(rng.randf_range(-0.2, 0.2) * r, h, rng.randf_range(-0.2, 0.2) * r)
	var ctr := p + Vector3(0, h * 0.4, 0)
	for i in n:
		var j := (i + 1) % n
		var cc := col.lightened(rng.randf_range(-0.08, 0.08))
		_sh_flat(k, base[i], base[j], mid[j], cc, ctr)
		_sh_flat(k, base[i], mid[j], mid[i], cc, ctr)
		_sh_flat(k, mid[i], mid[j], apex, col.lightened(0.12 + rng.randf() * 0.06), ctr)


## Çalı / ağaç tepesi / servi: taban halkası (r0), orta halka (r1, yükseklik h·mid), tepe (15 üçgen)
static func _sh_blob(k: MeshKit, p: Vector3, r0: float, r1: float, h: float, mid: float, col: Color, rng: RandomNumberGenerator) -> void:
	var n := 5
	var a0 := rng.randf() * TAU
	var base: Array[Vector3] = []
	var ring: Array[Vector3] = []
	for i in n:
		var a := a0 + TAU * i / n
		base.append(p + Vector3(cos(a) * r0, -0.1, sin(a) * r0))
		ring.append(p + Vector3(cos(a + 0.2) * r1, h * mid, sin(a + 0.2) * r1))
	var apex := p + Vector3(0, h, 0)
	var ctr := p + Vector3(0, h * 0.35, 0)
	for i in n:
		var j := (i + 1) % n
		var cc := col.lightened(rng.randf_range(-0.05, 0.05))
		_sh_flat(k, base[i], base[j], ring[j], cc.darkened(0.08), ctr)
		_sh_flat(k, base[i], ring[j], ring[i], cc.darkened(0.08), ctr)
		_sh_flat(k, ring[i], ring[j], apex, cc.lightened(0.08), ctr)


## Yamaç kaplamasının (i. ve i+1. çizgi) herhangi bir noktasındaki yüksekliği: f çizgiler arası (0 = üst, 1 = alt), u sütun (0..1)
static func _sh_rib_at(L0: Dictionary, L1: Dictionary, f: float, u: float) -> Vector3:
	var rb0: PackedVector3Array = L0.rib
	var rb1: PackedVector3Array = L1.rib
	var s := clampf(u, 0.0, 1.0) * (rb0.size() - 1)
	var c := mini(int(s), rb0.size() - 2)
	var t := s - c
	var p0 := rb0[c].lerp(rb0[c + 1], t)
	var p1 := rb1[c].lerp(rb1[c + 1], t)
	return p0.lerp(p1, f)


## Patika: kıyı yolundan surdaki kapıya iki viraj ve son 11 m taş merdiven. wide: ana kapı (geniş merdiven)
static func _sh_path(k: MeshKit, zg: float, sgn: float, wide: bool, L: Dictionary, vis: Callable) -> void:
	var xe := SH_WALL_X - 0.15
	var xb: float = L.xb
	var pts: Array[Vector2] = [Vector2(xb + 0.4, zg + 8.0 * sgn), Vector2(lerpf(xb, xe, 0.38), zg - 8.0 * sgn), Vector2(lerpf(xb, xe, 0.7), zg + 6.0 * sgn), Vector2(xe - 11.5, zg)]
	var up := Vector3(0, SH_OFF + 0.3, 0)
	var hw := 0.9
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var have := false
	var pi_ := 0
	for li in pts.size() - 1:
		var a := pts[li]
		var b := pts[li + 1]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var steps := maxi(2, int(a.distance_to(b) / 3.0))
		for s in steps + (1 if li == pts.size() - 2 else 0):
			var q := a.lerp(b, float(s) / steps)
			var yl := float(vis.call(q.x + nrm.x * hw, q.y + nrm.y * hw))
			var yr := float(vis.call(q.x - nrm.x * hw, q.y - nrm.y * hw))
			var pl := Vector3(q.x + nrm.x * hw, yl, q.y + nrm.y * hw) + up
			var pr := Vector3(q.x - nrm.x * hw, yr, q.y - nrm.y * hw) + up
			if have:
				var col := Color("a79975").darkened(0.05 * (pi_ % 3)).lightened(0.02 * (pi_ % 2))
				_sh_quad(k, prev_l, prev_r, pr, pl, col, col, col, col, Vector3.UP)
				pi_ += 1
			prev_l = pl
			prev_r = pr
			have = true
	# Taş merdiven: x ekseni boyunca, 1,05 m'lik basamaklar (açık tırabzan, koyu yükselti)
	var sw := 1.8 if wide else 1.25
	var x := xe - 11.5
	var j := 0
	while x < xe - 0.05:
		var x1 := minf(x + 1.05, xe)
		var ya := float(vis.call(x, zg)) + SH_OFF + 0.35
		var yb := float(vis.call(x1, zg)) + SH_OFF + 0.35
		var tc := Color("9d947d") if j % 2 == 0 else Color("847d67")
		_sh_quad(k, Vector3(x, ya, zg + sw), Vector3(x1 - 0.14, yb - 0.1, zg + sw), Vector3(x1 - 0.14, yb - 0.1, zg - sw), Vector3(x, ya, zg - sw), tc, tc, tc, tc, Vector3.UP)
		_sh_quad(k, Vector3(x1 - 0.14, yb - 0.1, zg + sw), Vector3(x1, yb, zg + sw), Vector3(x1, yb, zg - sw), Vector3(x1 - 0.14, yb - 0.1, zg - sw), Color("4e483c"), Color("4e483c"), Color("4e483c"), Color("4e483c"), Vector3.UP)
		x = x1
		j += 1


## Rıhtım yolundaki küçük yük/eşya öbeği; p: rıhtım yolunun üstü (y = yol yüzü)
static func _sh_cluster(k: MeshKit, kind: int, p: Vector3, rng: RandomNumberGenerator) -> void:
	match kind:
		0:     # fıçılar
			for q in 2 + rng.randi() % 2:
				var o := Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-1.1, 1.1))
				k.cyl(Transform3D(Basis(), p + o), 0.4, 0.85, Color("7a5534").darkened(rng.randf_range(0.0, 0.2)), 6, 0.34)
		1:     # sandıklar
			for q in 2:
				var o := Vector3(rng.randf_range(-0.8, 0.8), 0.4, rng.randf_range(-1.0, 1.0))
				k.box(Transform3D(Basis(Vector3.UP, rng.randf() * 1.2), p + o), Vector3(0.85, 0.8, 0.85), Color("89693c").darkened(rng.randf_range(0.0, 0.15)))
			_sh_blob(k, p + Vector3(0.6, 0, 1.2), 0.5, 0.45, 0.7, 0.55, Color("c8b989"), rng)
		2:     # balyalar
			for q in 2:
				var o := Vector3(rng.randf_range(-0.6, 0.6), 0.35 + 0.65 * q, rng.randf_range(-0.4, 0.4))
				k.box(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), p + o), Vector3(1.3, 0.65, 0.9), Color("b7a05f").darkened(0.06 * q))
		3:     # ağ yığını ve şamandıra
			var cc := Color("6b7a57")
			k.box(Transform3D(Basis(Vector3.UP, rng.randf() * 0.5), p + Vector3(0, 0.18, 0)), Vector3(1.7, 0.36, 1.2), cc)
			k.box(Transform3D(Basis(Vector3.UP, 0.4), p + Vector3(0.5, 0.45, 0.2)), Vector3(0.35, 0.3, 0.35), Color("af492f"))
		_:
			pass


## Balıkçı barakası: rıhtım yolunun gerisinde, kapısı suya bakar
static func _sh_hut(k: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	# Gerçek tahta kulübe (düz kutuydu): bindirme kaplama tahtaları, köşe dikmeleri, çakma kapı, kepenkli pencere,
	# sıra sıra örtülü beşik çatı, temel taşları; duvara dayalı kürek
	var ilk := k.c.size()
	var ahsap := [Color("8f7452"), Color("a08a6c"), Color("7d6448")][rng.randi() % 3] as Color
	var orto := [Color("6f6250"), Color("8a7648")][rng.randi() % 2] as Color
	var W := 1.5       # yarı en (x), H duvar, D yarı boy (z)
	var H := 2.2
	var D := 1.9
	var ton := func(c: Color) -> Color: return c.darkened(rng.randf_range(0.0, 0.24)).lightened(rng.randf_range(0.0, 0.08))
	k.box(Transform3D(Basis(), p + Vector3(0, 1.08, 0)), Vector3(W * 2.0 - 0.1, 2.12, D * 2.0 - 0.1), Color("2e241a"))      # tahta aralarından görünen karanlık
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(), p + Vector3(sx * W, 1.08, sz * D)), Vector3(0.15, 2.3, 0.15), ahsap.darkened(0.3))
			k.dome(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(sx * W, -0.04, sz * D)), 0.24, Color("8d867a"), 0.55, 7, 2)
	var r := 0
	while r < 8:
		var y := 0.17 + r * 0.272
		for sx: float in [-1.0, 1.0]:
			var egim := Basis(Vector3.BACK, sx * 0.12)
			if sx < 0.0 and y < 1.85:      # kapının iki yanı
				for sz: float in [-1.0, 1.0]:
					k.box(Transform3D(egim, p + Vector3(sx * W, y, sz * 1.24)), Vector3(0.045, 0.3, 1.2), ton.call(ahsap))
			else:
				k.box(Transform3D(egim * Basis(Vector3.RIGHT, rng.randf_range(-0.006, 0.006)), p + Vector3(sx * W, y, 0)), Vector3(0.045, 0.3, D * 2.0 - 0.1), ton.call(ahsap))
		for sz: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.RIGHT, -sz * 0.12) * Basis(Vector3.BACK, rng.randf_range(-0.006, 0.006)), p + Vector3(0, y, sz * D)), Vector3(W * 2.0 - 0.1, 0.3, 0.045), ton.call(ahsap))
		r += 1
	for q in 4:      # alınlık
		for sz: float in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.RIGHT, -sz * 0.12), p + Vector3(0, H + 0.12 + q * 0.25, sz * D)), Vector3(maxf(W * 2.0 * (1.0 - (q + 0.62) * 0.235), 0.3), 0.27, 0.045), ton.call(ahsap))
	# kapı: söveler, lento, dört dikey tahta, iki kuşak
	for sz: float in [-1.0, 1.0]:
		k.box(Transform3D(Basis(), p + Vector3(-W - 0.02, 0.95, sz * 0.6)), Vector3(0.14, 1.9, 0.11), ahsap.darkened(0.36))
	k.box(Transform3D(Basis(), p + Vector3(-W - 0.02, 1.9, 0)), Vector3(0.15, 0.13, 1.44), ahsap.darkened(0.36))
	for q in 4:
		k.box(Transform3D(Basis(), p + Vector3(-W - 0.02, 0.93, -0.4 + q * 0.268)), Vector3(0.05, 1.78, 0.25), ton.call(ahsap.darkened(0.16)))
	for y: float in [0.4, 1.45]:
		k.box(Transform3D(Basis(), p + Vector3(-W - 0.06, y, 0)), Vector3(0.04, 0.13, 1.02), ahsap.darkened(0.32))
	k.box(Transform3D(Basis(), p + Vector3(-W - 0.25, 0.04, 0)), Vector3(0.5, 0.12, 1.2), Color("8d867a"))
	# kepenkli pencere (güney alınlığı)
	k.box(Transform3D(Basis(), p + Vector3(0.1, 1.3, D + 0.03)), Vector3(0.7, 0.62, 0.05), Color("1c1610"))
	for sx: float in [-1.0, 1.0]:
		k.box(Transform3D(Basis(Vector3.UP, sx * -0.5), p + Vector3(0.1 + sx * 0.5, 1.3, D + 0.13)), Vector3(0.36, 0.64, 0.035), ton.call(ahsap.darkened(0.2)))
	k.box(Transform3D(Basis(), p + Vector3(0.1, 0.96, D + 0.06)), Vector3(0.86, 0.07, 0.14), ahsap.darkened(0.34))
	# çatı: iki yamaç, alttan üste beş sıra bindirme
	var ac := atan2(1.12, 1.8)
	for sx: float in [-1.0, 1.0]:
		for q in 5:
			var u := 0.2 + q * 0.445           # saçaktan mahyaya, eğim boyunca
			var c := Vector3(sx * (1.93 - u * cos(ac)), H - 0.1 + u * sin(ac) + 0.035, 0)
			for g in 3:
				k.box(Transform3D(Basis(Vector3.BACK, -sx * (ac - 0.07)), p + c + Vector3(0, rng.randf_range(-0.01, 0.012), -1.47 + g * 1.47)), Vector3(0.56, 0.05, 1.45), ton.call(orto))
	k.box(Transform3D(Basis(), p + Vector3(0, H + 1.13, 0)), Vector3(0.22, 0.09, 4.44), orto.darkened(0.3))
	# duvara dayalı kürek
	var kb := Basis(Vector3.BACK, -0.24)
	var kd := p + Vector3(-W - 0.56, 0.0, 1.35)
	k.cyl(Transform3D(kb, kd), 0.028, 1.7, Color("a48c66"), 6)
	k.box(Transform3D(kb, kd + kb * Vector3(0, 1.85, 0)), Vector3(0.03, 0.62, 0.15), Color("9a8260"))
	for i in range(ilk, k.c.size()):      # köşe alfası 0: kıyı malzemesi buraya taş örgüsü ve ot değil ağaç damarı çizer
		k.c[i] = Color(k.c[i], 0.0)


## Bir 240 m'lik parçanın rıhtım + yamaç ağı. segs: segment sıraları (i: i. ve i+1. çizgi arası). vis(x, z): görünen arazi yüksekliği.
## sfree(x, z): oynanış alanı dışında mı; qfree: su kenarındaki eşya/kayık için (kayıkla oynanan bölge 500 m'si hariç).
## avoid: yan kapı açılmayacak z'ler (kuleler, ana kapılar, iskeleler); piers: iskelelerin z'si (yanlarına eşya konmaz); gates: ana kapı açıklıklarının z'si. boats: {"row": [], "fisher": []}
static func shore_mesh(segs: Array, z_top: float, sea_y: float, vis: Callable, sfree: Callable, qfree: Callable, avoid: Array, piers: Array, gates: Array, cache: Dictionary, boats: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var okc := {}
	var seg_ok := func(j: int) -> bool:
		if okc.has(j):
			return okc[j]
		var a := shore_line(j, z_top, sea_y, vis, cache)
		var b := shore_line(j + 1, z_top, sea_y, vis, cache)
		var v: bool = bool(a.ok) and bool(b.ok) and bool(sfree.call(-715.0, (float(a.z) + float(b.z)) * 0.5))
		okc[j] = v
		return v
	var row_bb := Landmarks1453.ship_mesh("row").get_aabb()
	# Yürünen yüzlerin üçgenleri (çağıran isterse: boats["yuz"]) ve barakaların, yük öbeklerinin kutuları (boats["kutu"])
	var kati := func(ilk: int) -> void:
		if boats.has("yuz"):
			(boats["yuz"] as Array).append_array(Array(k.v.slice(ilk)))
	for j: int in segs:
		if not seg_ok.call(j):
			continue
		var L0 := shore_line(j, z_top, sea_y, vis, cache)
		var L1 := shore_line(j + 1, z_top, sea_y, vis, cache)
		var z0: float = L0.z
		var z1: float = L1.z
		var zc := (z0 + z1) * 0.5
		var rng := RandomNumberGenerator.new()
		rng.seed = 7700 + j * 31
		var xf0: float = L0.xf
		var xf1: float = L1.xf
		var xb0: float = L0.xb
		var xb1: float = L1.xb
		var yq0: float = L0.yq
		var yq1: float = L1.yq
		var NX := Vector3(-1, 0, 0)
		# --- rıhtım yüzü: ıslak taş, yosun, 1-2 sıra kesme taş
		var lv := func(L: Dictionary, r: int, st: int) -> float:
			var yq: float = L.yq
			match r:
				0: return sea_y - 0.5
				1: return sea_y + 0.55
				2: return sea_y + 1.1
				_:
					return lerpf(sea_y + 1.1, yq, float(r - 2) / float(st))
		var stone_rows := 2 if (yq0 + yq1) * 0.5 - sea_y - 1.1 > 1.0 else 1
		var row_cnt := 2 + stone_rows
		var ilk_yuz := k.v.size()
		for r in row_cnt:
			var f := 0.0
			var nb := 2 if r == 0 else (3 if r == 1 else 4)
			var off := 0.5 if r >= 3 else 0.0
			while f < 0.999:
				var f2 := minf(f + (1.0 / nb) * rng.randf_range(0.8, 1.2) + (off * 0.5 / nb if f == 0.0 and off > 0.0 else 0.0), 1.0)
				if 1.0 - f2 < 0.12:
					f2 = 1.0
				var col: Color
				if r == 0:
					col = QY_WET.lightened(rng.randf_range(-0.04, 0.05))
				elif r == 1:
					col = QY_MOSS.lerp(QY_WET, rng.randf_range(0.0, 0.5)).lightened(rng.randf_range(-0.03, 0.06))
				else:
					col = (QY_BLOCK[rng.randi() % QY_BLOCK.size()] as Color).darkened(rng.randf_range(0.0, 0.05) + 0.03 * (r - 2))
				var xa := lerpf(xf0, xf1, f)
				var xbb := lerpf(xf0, xf1, f2)
				var ya0 := lerpf(float(lv.call(L0, r, stone_rows)), float(lv.call(L1, r, stone_rows)), f)
				var ya1 := lerpf(float(lv.call(L0, r + 1, stone_rows)), float(lv.call(L1, r + 1, stone_rows)), f)
				var yb0 := lerpf(float(lv.call(L0, r, stone_rows)), float(lv.call(L1, r, stone_rows)), f2)
				var yb1 := lerpf(float(lv.call(L0, r + 1, stone_rows)), float(lv.call(L1, r + 1, stone_rows)), f2)
				var za := lerpf(z0, z1, f)
				var zb := lerpf(z0, z1, f2)
				_sh_quad(k, Vector3(xa, ya0, za), Vector3(xbb, yb0, zb), Vector3(xbb, yb1, zb), Vector3(xa, ya1, za), col, col, col, col, NX)
				f = f2
		kati.call(ilk_yuz)
		# köpük çizgisi (su kenarı)
		var foam := Color("eef2f2").darkened(0.03 * (j % 3))
		var fw := 1.2 + 0.5 * (j % 2)
		_sh_quad(k, Vector3(xf0 - fw, sea_y + 0.06, z0), Vector3(xf1 - fw, sea_y + 0.06, z1), Vector3(xf1 - 0.05, sea_y + 0.06, z1), Vector3(xf0 - 0.05, sea_y + 0.06, z0), foam, foam, foam, foam, Vector3.UP)
		ilk_yuz = k.v.size()
		# --- rıhtım yolu: kenar taşı (açık) ve toprak-taş yol
		var cp := Color("aaa087").darkened(0.04 * (j % 3))
		_sh_quad(k, Vector3(xf0, yq0, z0), Vector3(xf1, yq1, z1), Vector3(xf1 + 0.55, yq1, z1), Vector3(xf0 + 0.55, yq0, z0), cp, cp, cp, cp, Vector3.UP)
		var xmid0 := xf0 + 0.55 + (xb0 - xf0 - 0.55) * 0.5
		var xmid1 := xf1 + 0.55 + (xb1 - xf1 - 0.55) * 0.5
		var rd := Color("8e8466").darkened(0.05 * ((j + 1) % 3))
		var rd2 := Color("847a5d").darkened(0.05 * (j % 2))
		_sh_quad(k, Vector3(xf0 + 0.55, yq0, z0), Vector3(xf1 + 0.55, yq1, z1), Vector3(xmid1, yq1, z1), Vector3(xmid0, yq0, z0), rd, rd, rd, rd, Vector3.UP)
		_sh_quad(k, Vector3(xmid0, yq0, z0), Vector3(xmid1, yq1, z1), Vector3(xb1, yq1, z1), Vector3(xb0, yq0, z0), rd2, rd2, rd2, rd2, Vector3.UP)
		# rıhtım ucu (komşu parça yoksa kapat)
		for side in 2:
			var nj := j - 1 if side == 0 else j + 1
			if nj >= 0 and seg_ok.call(nj):
				continue
			var Lc := L0 if side == 0 else L1
			var cz: float = Lc.z
			var yb_c := minf(float(vis.call(float(Lc.xb), cz)) - 0.3, float(Lc.yq) - 0.2)
			var oz := Vector3(0, 0, 1.0 if side == 0 else -1.0)
			var cs := QY_BLOCK[0] as Color
			_sh_quad(k, Vector3(float(Lc.xf), sea_y - 0.4, cz), Vector3(float(Lc.xb), yb_c, cz), Vector3(float(Lc.xb), float(Lc.yq), cz), Vector3(float(Lc.xf), float(Lc.yq), cz), cs, cs, cs, cs, oz)
		# --- rıhtım yolunun gerisi: istinat (yamaç yoldan yüksekse) ve yamaç kaplaması
		var rb0: PackedVector3Array = L0.rib
		var rb1: PackedVector3Array = L1.rib
		var rc0: PackedColorArray = L0.rc
		var rc1: PackedColorArray = L1.rc
		if rb0[0].y > yq0 + 0.1 or rb1[0].y > yq1 + 0.1:
			var rcol := (QY_BLOCK[(j * 7) % QY_BLOCK.size()] as Color).darkened(0.12)
			_sh_quad(k, Vector3(xb0, yq0, z0), Vector3(xb1, yq1, z1), Vector3(xb1, rb1[0].y, z1), Vector3(xb0, rb0[0].y, z0), rcol, rcol, rcol, rcol, NX)
		for c in rb0.size() - 1:
			_sh_quad(k, rb0[c], rb0[c + 1], rb1[c + 1], rb1[c], rc0[c], rc0[c + 1], rc1[c + 1], rc1[c], Vector3.UP)
		# --- bostan sekisi: üç çizgilik gruplarda istinat duvarı ve tarla
		var grp := int(floor(j / 3.0))
		if _sh_hash(grp * 1.7, 31.0) < 0.5:
			var ci := 2 + int(_sh_hash(grp * 3.1, 5.0) * 3.0)
			var A0 := rb0[ci]
			var A1 := rb1[ci]
			var bw := minf(3.2, SH_WALL_X - 0.4 - A0.x)
			if bw > 1.5:
				var sc := (QY_BLOCK[(grp * 3) % QY_BLOCK.size()] as Color).lightened(0.06)
				var hh := 1.1
				_sh_quad(k, A0 + Vector3(0, -0.4, 0), A1 + Vector3(0, -0.4, 0), A1 + Vector3(0, hh, 0), A0 + Vector3(0, hh, 0), sc, sc, sc, sc, NX)
				var bc := Color("6b5a39") if grp % 2 == 0 else Color("5c7135")
				var B0 := Vector3(A0.x + bw, maxf(A0.y + hh, float(vis.call(A0.x + bw, z0)) + SH_OFF + 0.05), z0)
				var B1 := Vector3(A1.x + bw, maxf(A1.y + hh, float(vis.call(A1.x + bw, z1)) + SH_OFF + 0.05), z1)
				_sh_quad(k, A0 + Vector3(0, hh, 0), A1 + Vector3(0, hh, 0), B1, B0, bc, bc, bc, bc, Vector3.UP)
		# --- yan kapı (poterne) ve patika
		var path_here := false
		for gz: float in gates:
			if gz <= z0 and gz > z1:
				path_here = true
				_sh_path(k, gz, 1.0 if _sh_hash(gz, 3.0) > 0.5 else -1.0, true, shore_line(int(round((z_top - gz) / SH_STEP)), z_top, sea_y, vis, cache), vis)
		if not path_here and j % 7 == 3:
			var near := false
			for az: float in avoid:
				near = near or absf(az - zc) < 15.0
			if not near:
				path_here = true
				_sh_path(k, zc, 1.0 if j % 2 == 0 else -1.0, false, L0, vis)
				var dy := float(vis.call(SH_WALL_X, zc)) + SH_OFF
				var dx := SH_WALL_X - 0.12
				var fr := Color("8c826b")
				# Kapalı kapı: taş söve, lento, eşik, dik kalaslı ve demir kuşaklı kanat (boyalı iki levhaydı, açık geçit gibi duruyordu)
				for sg: float in [-1.0, 1.0]:
					for q in 5:
						k.box(Transform3D(Basis(), Vector3(dx - 0.08, dy + 0.25 + q * 0.5, zc + sg * (1.16 + 0.05 * (q % 2)))), Vector3(0.4, 0.48, 0.42 + 0.1 * (q % 2)), fr.darkened(0.05 * ((q * 3) % 4)))
				k.box(Transform3D(Basis(), Vector3(dx - 0.1, dy + 2.72, zc)), Vector3(0.46, 0.46, 3.0), fr.lightened(0.05))
				k.box(Transform3D(Basis(), Vector3(dx - 0.3, dy - 0.1, zc)), Vector3(1.0, 0.34, 2.6), fr.darkened(0.1))
				for q in 6:
					k.box(Transform3D(Basis(), Vector3(dx - 0.04, dy + 1.28, zc - 0.79 + q * 0.316)), Vector3(0.1, 2.42, 0.305), Color(Color("5d4228").darkened(0.06 * ((q * 2) % 5)), 0.0))
				for yk: float in [0.45, 1.3, 2.15]:
					k.box(Transform3D(Basis(), Vector3(dx - 0.1, dy + yk, zc)), Vector3(0.05, 0.13, 1.86), Color("2c2825"))
		# --- suya inen basamaklar (rıhtım yüzünde, öne doğru)
		var pier_near := false
		for ppz: float in piers:
			pier_near = pier_near or absf(ppz - zc) < 14.0
		if j % 9 == 5 and not pier_near and bool(qfree.call(xf0, zc)):
			var sz := zc
			var sx0 := (xf0 + xf1) * 0.5
			var syq := (yq0 + yq1) * 0.5
			var nst := 6
			for si in nst:
				var xa := sx0 - 0.55 * si
				var ya := lerpf(syq, sea_y - 0.1, float(si) / nst)
				var yb := lerpf(syq, sea_y - 0.1, float(si + 1) / nst)
				var tc := Color("a29982") if si % 2 == 0 else Color("89806b")
				_sh_quad(k, Vector3(xa, ya, sz + 1.2), Vector3(xa - 0.55, ya, sz + 1.2), Vector3(xa - 0.55, ya, sz - 1.2), Vector3(xa, ya, sz - 1.2), tc, tc, tc, tc, Vector3.UP)
				_sh_quad(k, Vector3(xa - 0.55, ya, sz + 1.2), Vector3(xa - 0.55, yb, sz + 1.2), Vector3(xa - 0.55, yb, sz - 1.2), Vector3(xa - 0.55, ya, sz - 1.2), Color("4e483c"), Color("4e483c"), Color("4e483c"), Color("4e483c"), NX)
		kati.call(ilk_yuz)
		# --- rıhtım yolundaki eşyalar
		var quay_ok: bool = bool(qfree.call(xf0, zc)) and not pier_near and not path_here and xb0 - xf0 > 4.2 and xb1 - xf1 > 4.2
		if quay_ok:
			var f_b := rng.randf_range(0.2, 0.8)
			var pq := Vector3(lerpf(xf0, xf1, f_b), lerpf(yq0, yq1, f_b), lerpf(z0, z1, f_b))
			var roll := rng.randf()
			if rng.randf() < 0.45:      # bağlama babası
				var pb := Vector3(pq.x + 0.3, pq.y, lerpf(z0, z1, 0.15))
				k.cyl(Transform3D(Basis(), pb), 0.2, 0.55, Color("3c342b"), 5, 0.3)
			if roll < 0.22:
				_sh_hut(k, Vector3(xb0 - 1.7, lerpf(yq0, yq1, 0.5), zc), rng)
				if boats.has("kutu"):
					(boats["kutu"] as Array).append([Transform3D(Basis(), Vector3(xb0 - 1.7, lerpf(yq0, yq1, 0.5) + 1.4, zc)), Vector3(3.1, 2.8, 3.9)])
			elif roll < 0.7:
				_sh_cluster(k, int(roll * 7.0) % 4, Vector3(pq.x + 1.8, pq.y, pq.z), rng)
				if boats.has("kutu"):
					(boats["kutu"] as Array).append([Transform3D(Basis(), Vector3(pq.x + 1.8, pq.y + 0.35, pq.z)), Vector3(1.7, 0.7, 1.7)])
			elif roll < 0.84:
				var bt := Transform3D(Basis(Vector3.UP, (0.0 if rng.randf() < 0.5 else PI) + rng.randf_range(-0.15, 0.15)).rotated(Vector3.FORWARD, rng.randf_range(-0.08, 0.08)), Vector3(pq.x + 2.1, pq.y - row_bb.position.y + 0.05, pq.z))
				(boats["row" if rng.randf() < 0.6 else "fisher"] as Array).append(bt)
		# --- yamaç: kaya, çalı, servi, incir (patika ve kapı çevresi hariç)
		var near_path := path_here
		for gz: float in gates:
			near_path = near_path or absf(gz - zc) < 14.0
		if not near_path:
			var uu := rng.randf_range(0.12, 0.95)
			if rng.randf() < 0.55:
				var pr := _sh_rib_at(L0, L1, rng.randf(), uu)
				if boats.has("kaya"):      # kırık kaya kümesi (çağıran kurar): beş köşeli kaya, kıyı malzemesinde tuğla örülü kutuya benziyordu
					var kb := rng.randf_range(0.7, 1.6)
					for q in 4:
						var kx := pr.x + (0.0 if q == 0 else rng.randf_range(-1.8, 1.8))
						var kz := pr.z + (0.0 if q == 0 else rng.randf_range(-2.2, 2.2))
						(boats["kaya"] as Array).append([Vector3(kx, float(vis.call(kx, kz)) + SH_OFF - 0.25 * kb, kz), kb * (1.0 if q == 0 else rng.randf_range(0.3, 0.6)), false])
				else:
					_sh_rock(k, pr, rng.randf_range(1.5, 3.6), rng.randf_range(1.2, 3.0), SH_ROCK.darkened(rng.randf_range(0.0, 0.2)), rng)
			for q in 2 + rng.randi() % 3:
				var pr2 := _sh_rib_at(L0, L1, rng.randf(), rng.randf_range(0.1, 0.95))
				var bcol := [Color("557039"), Color("697a3c"), Color("7a8948"), Color("5f7039"), Color("898450")][rng.randi() % 5] as Color
				var br := rng.randf_range(1.4, 2.8)
				if boats.has("cali"):      # yaprak kümeli ağ (çağıran kurar)
					(boats["cali"] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(br * 0.95, br * 0.85, br * 0.95)), pr2 - Vector3(0, 0.12, 0)))
					continue
				_sh_blob(k, pr2, br, br * 0.95, br * 1.0, 0.55, bcol, rng)
			if rng.randf() < 0.2:
				var pc := _sh_rib_at(L0, L1, rng.randf(), rng.randf_range(0.35, 0.9))
				if boats.has("servi"):
					(boats["servi"] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(8.0, 12.0)), pc - Vector3(0, 0.15, 0)))
				else:
					_sh_blob(k, pc, 1.1, 1.3, rng.randf_range(9.0, 14.0), 0.4, Color("32502f").lightened(rng.randf_range(0.0, 0.08)), rng)
			if rng.randf() < 0.10:
				var pf := _sh_rib_at(L0, L1, rng.randf(), rng.randf_range(0.3, 0.85))
				if boats.has("cinar"):
					(boats["cinar"] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(4.2, 6.0)), pf - Vector3(0, 0.15, 0)))
				else:
					k.cyl(Transform3D(Basis(), pf + Vector3(0, -0.2, 0)), 0.3, 2.4, Color("5a4632"), 4, 0.15)
					_sh_blob(k, pf + Vector3(0, 1.9, 0), 2.7, 3.0, 2.8, 0.5, [Color("6b893c"), Color("7a9343")][rng.randi() % 2] as Color, rng)
	var am := ArrayMesh.new()
	if k.is_empty():
		return am
	# Köşe renkleri doğrusal okunur: yazılan renkler ekrandaki renk olsun
	for ci in k.c.size():
		k.c[ci] = k.c[ci].srgb_to_linear()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, front_faces(k.arrays()))
	return am


## Ayasofya'nın uzak kütlesi (yerel: apsis −z, narteks +z): iki katlı yan nefler ve kurşun damları, dört büyük payanda kulesi,
## pencereli kasnak, basık kubbe, eksende iki yarım kubbe, onların köşelerinde dört küçük yarım kubbe (eksedra), apsis, narteks
static func _sk_ayasofya(k: MeshKit, b: Transform3D) -> void:
	var tas := Color("bf9078")
	var koyu := Color("5a4a46")
	k.box(b * _sk_at(0, 4.6, 0), Vector3(35.5, 9.2, 34.0), tas.darkened(0.04))            # alt kat, yan nefler
	k.box(b * _sk_at(0, 9.4, 0), Vector3(36.1, 0.5, 34.6), SK_LEAD)
	k.box(b * _sk_at(0, 7.0, 0), Vector3(29.5, 14.0, 29.0), tas)                             # galeri katı
	k.box(b * _sk_at(0, 14.1, 0), Vector3(30.1, 0.5, 29.6), SK_LEAD)
	k.box(b * _sk_at(0, 9.0, 0), Vector3(24.0, 16.6, 21.0), tas.lightened(0.05))             # kubbeyi taşıyan küp
	k.box(b * _sk_at(0, 17.3, 0), Vector3(24.4, 0.4, 21.4), SK_LEAD)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box(b * _sk_at(sx * 15.4, 9.0, sz * 8.4), Vector3(7.4, 18.0, 4.2), tas.darkened(0.1))      # payanda kulesi
			k.gable(b * _sk_at(sx * 15.4, 18.0, sz * 8.4) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Vector3(4.8, 1.7, 7.9), SK_LEAD)
			k.cyl(b * _sk_at(sx * 7.6, 0.0, sz * 15.4), 4.7, 10.2, tas, 14)                       # eksedra
			k.dome(b * _sk_at(sx * 7.6, 10.2, sz * 15.4), 4.8, SK_LEAD, 0.55, 14, 3)
		for q in 5:      # kemer altı pencereleri (kalkan duvarı)
			k.box(b * _sk_at(sx * 12.0, 12.4 + (1.2 if q == 2 else (0.7 if q % 2 else 0.0)), (q - 2) * 2.5), Vector3(0.5, 3.0, 1.2), koyu)
		for q in 7:
			k.box(b * _sk_at(sx * 17.8, 5.6, (q - 3) * 4.4), Vector3(0.4, 3.2, 1.6), koyu)
	for sz: float in [-1.0, 1.0]:      # büyük yarım kubbeler
		k.cyl(b * _sk_at(0, 0.0, sz * 9.6), 10.0, 12.6, tas, 20)
		k.dome(b * _sk_at(0, 12.6, sz * 9.6), 10.1, SK_LEAD, 0.52, 20, 4)
	k.cyl(b * _sk_at(0, 16.4, 0), 11.2, 3.4, tas.lightened(0.08), 24)                          # kasnak
	for q in 20:
		var a := TAU * (q + 0.5) / 20.0
		k.box(b * _sk_at(sin(a) * 11.2, 18.3, cos(a) * 11.2) * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(1.3, 2.0, 0.5), koyu)
	k.dome(b * _sk_at(0, 19.8, 0), 11.6, SK_LEAD, 0.46, 24, 5)
	k.cyl(b * _sk_at(0, 25.0, 0), 0.22, 2.6, Color("c8a24a"), 6)
	k.cyl(b * _sk_at(0, 0.0, -18.6), 4.6, 9.4, tas, 14)                                        # apsis
	k.dome(b * _sk_at(0, 9.4, -18.6), 4.7, SK_LEAD, 0.5, 14, 3)
	k.box(b * _sk_at(0, 3.9, 19.4), Vector3(35.0, 7.8, 6.0), tas.darkened(0.06))               # narteks
	k.gable(b * _sk_at(0, 7.8, 19.4) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Vector3(6.6, 1.6, 35.6), SK_LEAD)

class_name WallRear
extends RefCounted
## Kara surlarının hemen içi (1453): şehir surla başlamaz. Theodosius surlarının gerisi bostanlar, bağlar, yıkık
## kiliseler ve boş arsalarla doluydu (şehir 50 bin kişiye inmiş, mahalleler köy köy dağınık). Kuşatmada bu şerit
## savunmanın artçı düzeni olur: çadırlar, kazanlar, taş ve ok yığınları, yedek bölükler, sedyeler, at bağları,
## gediği kapatan barikatın kerestesi. Mesoteichion (Lykos vadisi, Romanos Kapısı) en kalabalığı; uzaklaştıkça seyrelir.
## Evler bu şeridin ötesinde başlar (CityPlan.depth ile aynı çizgi).

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
const MUTFAK := preload("res://scripts/level/mutfak.gd")
const DON := preload("res://scripts/level/donanma.gd")
const LYKOS_X := 10.0                       # gedik (büyük topun nişanı; Giustiniani'nin barikatı)
const STOCKADE := Vector2(1.0, 19.0)         # dış surun yıkılıp barikatla kapatılan kesimi (x aralığı)
const TENT := [Color("d8ccb0"), Color("c8b898"), Color("b8a888"), Color("9a8a70")]


## Evsiz şeridin derinliği (iç surdan şehre doğru, m): 65..120 arası dalgalı, kenarı düz çizgi gibi okunmasın
static func depth(x: float) -> float:
	return 92.0 + 18.0 * sin(x * 0.017 + 0.6) + 10.0 * sin(x * 0.051 + 2.0)


## (x, z) evsiz şeritte mi (Blakherna'nın kuzeyi hariç: orada surlar Haliç'e döner)
static func in_band(x: float, z: float, margin := 0.0) -> bool:
	return x > World1453.WALL_N_X and z > -depth(x) - margin and z < 4.0


## G21 — LYKOS ŞERİDİ (eski dünya): Romanos (x 37) ile Pempton (x −230) arasında surun ardı derinleşir: iç surun şehir
## yüzünden (z ≈ −2,3) 150–250 m içeri bostan, bağ, harabe (yıkık kilise), boş meydan ve dağınık ev. İstanbul v2 ile
## ortak tanım IstGeo.serit_agirlik(t, derinlik): t = 0 Romanos, 1 Pempton. depth()/in_band() DEĞİŞMEZ (rng sırası):
## şerit CityPlan'ın son-süzgeci (evler seyrelir) ve WallRear'ın ayrı rng'li ek geçişiyle (_serit_fill) kurulur.
const SERIT_ROMANOS_X := 37.0
const SERIT_PEMPTON_X := -230.0
const SERIT_IC_Z := -2.3                    # iç surun şehir yüzü


static func serit_t(x: float) -> float:
	return (SERIT_ROMANOS_X - x) / (SERIT_ROMANOS_X - SERIT_PEMPTON_X)


## Şeridin derinliği (iç surun şehir yüzünden, m; x'te): IstGeo.serit_derinlik ile aynı profil
static func serit_derinlik(x: float) -> float:
	return IstGeo.serit_derinlik(serit_t(x))


## (x, z) Lykos şeridinde mi (pay: yapının yarı boyu; kenarı şeride değen de sayılır)
static func in_serit(x: float, z: float, pay := 0.0) -> bool:
	if z > 4.0 or x < SERIT_PEMPTON_X - 80.0 or x > SERIT_ROMANOS_X + 110.0:
		return false
	return IstGeo.serit_agirlik(serit_t(x), (SERIT_IC_Z - z) - pay) >= 0.5


## Lykos barikatı bu alanda kurulur mu (dünyanın surları ortayı da kuruyor ve bölümün kendi alanı orayı kaplamıyor)
static func stockade_on(field: SiegeField) -> bool:
	return field.world and field.fill_center and field._free(LYKOS_X, 15.0, 6.0, true)


## Kuşatma sürüyor mu (bölümün tarihi 7 Nisan – 28 Mayıs): surdan ok atılır, kızgın yağ kaynar. Öncesinde
## (1452 – Mart 1453) ve fetihten sonra surlar sakin. Bölümsüz sahneler (testler, menü) kapalı; REAR_ACTIVE açar.
static func active(field: Node) -> bool:
	if OS.get_environment("REAR_ACTIVE") != "":
		return true
	var ch := CityLife.chapter_of(field)
	if ch == "":
		return false
	var n := ch.to_int()
	var i := BolumSirasi.ORDER.find(n)
	return n != 26 and i >= BolumSirasi.ORDER.find(42) and i <= BolumSirasi.ORDER.find(32)


## Askerî yoğunluk: Lykos'ta 1, kapılarda 0,8, aralarda 0,2
static func busy(x: float) -> float:
	var w := exp(-pow((x - LYKOS_X) / 170.0, 2.0))
	for g: float in World1453.LAND_GATES:
		w = maxf(w, 0.8 * exp(-pow((x - g) / 45.0, 2.0)))
	return maxf(w, 0.2)


var f: SiegeField
var rng := RandomNumberGenerator.new()
var d: Dressing
var night: Dressing
var men: Array = []         # Crowd.place öğeleri
var horses := 0
var crew: PoseCrew          # talim eden, ok atan, yük kaldıran askerler (poz döngüsü; donuk dikilmesinler)
var _group := 0
var oil_xs: Array = []      # kızgın yağ yerleri (x): sur ayrıntıları ve savunanlar oradan çekilir
var bahce: Node3D           # bostan, bağ, örme çit ve yıkıntı ağları
var _meydan_st: SurfaceTool # kuyu başı meydanlarının döşemesi (hepsi tek ağ)
var _gone := {}             # surdan kaldırılan figürler (kazanın, rampanın yerinde duranlar)
var oil_nodes: Array = []   # canlı kazanlar (surda): {"node", "pivot", "lip"}
var spots: Array = []       # RearLife: kameraya yakınken gerçek askere dönüşenler ({xf, spec, do, crew|still, ...})
var _taken: Array = []      # kurulmuş öbekler: Vector3(x, z, yarıçap); komşular iç içe geçmesin


static func build(field: SiegeField) -> Node3D:
	YK = field.yeni_kalem
	WALK_Y = SiegeField.EskiSur.DIS_YOL_Y if YK else 8.0
	WALK_Z = SiegeField.EskiSur.DIS_YOL_Z if YK else 14.9
	DZW = 2.6 if YK else 0.0
	DZP = 2.2 if YK else 0.0
	DZB = 2.5 if YK else 0.0
	var w := WallRear.new()
	w.f = field
	w.rng.seed = 1453529
	w.d = Dressing.new(529)
	w.d.chunk = 160.0
	w.night = Dressing.new(530)
	w.night.chunk = 160.0
	w.crew = PoseCrew.new(531)
	field.add_child(w.crew)
	w.bahce = Node3D.new()
	w.bahce.name = "SurArkasiBahce"
	w.bahce.set_meta("no_walk", true)
	field.add_child(w.bahce)
	w._fill()
	if stockade_on(field):
		w._stockade()
	var hot := active(field)
	if hot:
		w._oil_posts()
	w._wall_details()
	w._wall_spots(hot)
	w._serit_fill()                 # G21: en sonda, ayrı rng ile (öncekilerin sırası kaymaz)
	# Dünyanın yürünürlüğü (WorldWalk) görüntüyü katılaştırmasın: ekin sıraları, ızgara taşları basamak oluyordu
	# (Bölüm 7'de şehirden taşan halk bostanın üstünde havada kalıyordu). Katı olması gerekenlerin kendi kutuları var.
	w.d.build(field).set_meta("no_walk", true)
	if w._meydan_st != null:
		var md := MeshInstance3D.new()
		md.name = "KuyuMeydanlari"
		md.mesh = w._meydan_st.commit()
		md.material_override = CityPlan.doseme_mat("flagstone")
		md.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.bahce.add_child(md)
	w.crew.set_meta("no_walk", true)
	var placed: Array = []
	if not w.men.is_empty():
		placed = Crowd.place(field, w.men, true, true)
	w.crew.build()
	w._still_spots(placed)
	var life := RearLife.new()
	life.field = field
	life.crew = w.crew
	life.spots = w.spots
	life.hot = hot
	life.oil = w.oil_nodes
	field.add_child(life)
	if OS.get_environment("WORLD_PROF") != "":
		print("PROF wallrear duran=%d hareketli=%d" % [w.men.size(), w.crew.size()])
	var nr := w.night.build(field)
	nr.set_meta("no_walk", true)
	return nr


## Duran (Crowd) askerler de yakından canlansın: oturan, karıştıran, çekiçleyen, bekleyen. Yatan yaralılar figür kalır.
## Her birinin çoklu ağdaki kopyaları (yakın ve uzak) bulunur ki canlanınca gizlensin.
func _still_spots(placed: Array) -> void:
	var at := {}
	for n in placed:
		var mmi := n as MultiMeshInstance3D
		if mmi == null:
			continue
		for i in mmi.multimesh.instance_count:
			var o := mmi.multimesh.get_instance_transform(i).origin
			var k := Vector2i(roundi(o.x * 10.0), roundi(o.z * 10.0))
			if not at.has(k):
				at[k] = []
			(at[k] as Array).append([mmi, i])
	for it: Array in men:
		var xf: Transform3D = it[0]
		if xf.basis.y.y < 0.5:
			continue
		var spec: Dictionary = it[1]
		var k := Vector2i(roundi(xf.origin.x * 10.0), roundi(xf.origin.z * 10.0))
		var pose := str(spec.get("pose", ""))
		var role := str(spec.get("role", ""))
		var sp := {"xf": xf, "spec": spec, "do": role if role != "" else (pose if pose != "" else "stand"), "still": at.get(k, [])}
		for key: String in ["visit", "cauldron", "path"]:
			if spec.has(key):
				sp[key] = spec[key]
		spots.append(sp)


func _ok(x: float, z: float, r: float) -> bool:
	if x < World1453.HORN_S_X + r + 2.0 or x > World1453.marmara_x(z) - r - 2.0:
		return false
	if absf(x) < 56.0 and z > -46.0 and not f.fill_center:
		return false                         # LandWalls'ın kendi kesiti (bölümün seviyesi)
	if not f._free(x, z, r, true):
		return false
	for t: Vector3 in _taken:
		if Vector2(x - t.x, z - t.y).length() < r + t.z:
			return false
	# Sokağa yalnız kenarı değmesin (surun ardındaki yol boyunca dizilir); evlere ve yapılara tam pay
	return not CityPlan.on_street(x, z, minf(r, 2.5)) and not CityPlan.blocked(x, z, minf(r, 1.0)) and not CityPlan.in_house(x, z, r)


func _claim(p: Vector3, r: float) -> void:
	_taken.append(Vector3(p.x, p.z, r))


func _y(x: float, z: float) -> float:
	return SiegeField.city_surf(x, z)


func _fill() -> void:
	var x0 := maxf(World1453.WALL_N_X, f.wall_x_min) + 12.0
	var x1 := World1453.marmara_x(-10.0) - 14.0
	# Talim alanları ve okçu talimi: Lykos'ta ve kapıların gerisinde (önce kurulur, rastgele öbekler etrafına dizilir)
	for ax: float in [LYKOS_X - 70.0, LYKOS_X + 100.0, 175.0, -230.0, 340.0, -460.0, 520.0]:
		for tries in 4:
			if _drill_yard(Vector3(ax + rng.randf_range(-15.0, 15.0), 0, rng.randf_range(-38.0, -46.0))):
				break
	for ax: float in [LYKOS_X + 55.0, -150.0, 270.0, -380.0, 430.0]:
		for tries in 4:
			if _archery(Vector3(ax + rng.randf_range(-15.0, 15.0), 0, rng.randf_range(-30.0, -34.0))):
				break
	# Surun dibi (z −12..−50): artçı düzen, üç sıra; sur dibindeki yolun iki yanı
	var x := x0
	while x < x1:
		var w := busy(x)
		var placed := false
		for row: Vector3 in [Vector3(-13.0, -20.0, 1.15), Vector3(-25.0, -35.0, 0.95), Vector3(-39.0, -48.0, 0.7)]:
			if rng.randf() < w * row.z:
				placed = _post(Vector3(x + rng.randf_range(-4.0, 4.0), 0, rng.randf_range(row.x, row.y)), w) or placed
		if not placed and rng.randf() < 0.6:
			var p := Vector3(x + rng.randf_range(-6.0, 6.0), 0, rng.randf_range(-7.5, -10.0))
			if _ok(p.x, p.z, 2.0):
				p.y = _y(p.x, p.z)
				_stones(p)
		x += rng.randf_range(14.0, 20.0) if w > 0.5 else rng.randf_range(20.0, 28.0)
	# Gerisi: bostan, bağ, meyve bahçesi, harabe
	x = x0
	while x < x1:
		var z := -54.0 - rng.randf_range(0.0, 6.0)
		var lim := -depth(x) + 8.0
		while z > lim:
			var r := rng.randf()
			var px := x + rng.randf_range(-2.0, 2.0)
			if r < 0.5:
				z -= _plot(Vector3(px, 0, z))
			elif r < 0.68:
				z -= _orchard(Vector3(px, 0, z))
			elif r < 0.8:
				z -= _ruin(Vector3(px, 0, z))
			else:
				z -= rng.randf_range(8.0, 16.0)       # boş arsa (çayır)
			z -= rng.randf_range(2.0, 6.0)
		x += rng.randf_range(22.0, 30.0)


# ---------------------------------------------------------------- artçı düzen

func _post(p: Vector3, w: float) -> bool:
	var r := rng.randf()
	var near_gate := false
	for g: float in World1453.LAND_GATES:
		if absf(p.x - g) < 40.0:
			near_gate = true
	if w > 0.7 and r < 0.14:
		return _reserve(p)
	if near_gate and r < 0.42 and horses < 16:
		return _horses(p)
	if r < 0.6:
		return _tents(p)
	if r < 0.75:
		return _aid(p)
	if r < 0.88:
		return _depot(p)
	return _repairs(p)


## Çadır öbeği: 2–3 sırtlı çadır, ortada ocak ve kazan (aşçı karıştırır), bağdaş kurmuş askerler; gece ateş
func _tents(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 8.0):
		return false
	_claim(p, 8.0)
	p.y = _y(p.x, p.z)
	var n := rng.randi_range(2, 3)
	for i in n:
		var a := -0.9 + i * 0.9 + rng.randf_range(-0.15, 0.15)
		var q := p + Vector3(cos(a + PI * 0.5) * 5.6, 0, -sin(a + PI * 0.5) * 5.6 - 1.0)
		q.y = _y(q.x, q.z)
		var c: Color = TENT[rng.randi() % TENT.size()]
		var yaw := rad_to_deg(a) + rng.randf_range(-12.0, 12.0)
		d.at(q, deg_to_rad(yaw))
		d.prism(Vector3(4.0, 2.6, 5.2), Vector3(0, 1.3, 0), c)
		d.box(Vector3(1.0, 1.6, 0.04), Vector3(0, 0.8, 2.6), c.darkened(0.45))       # açık kapı (gölge)
		d.cyl(0.04, 3.0, Vector3(0, 1.5, 2.65), Color("5a3a22"), Vector3.ZERO, 4)
		d.solid(Vector3(4.0, 2.6, 5.2), Vector3(0, 1.3, 0))
	d.at(Vector3.ZERO)
	d.hearth(p)
	night.glow(Vector3(0.6, 0.8, 0.6), p + Vector3(0, 0.45, 0), Color("ffa030"))
	men.append(_man(p + Vector3(0.9, 0, 0.5), atan2(-0.9, -0.5), "stir"))
	for k in rng.randi_range(2, 4):
		var a := rng.randf_range(0.6, TAU - 0.6)
		var q := p + Vector3(cos(a), 0, sin(a)) * 1.9
		men.append(_man(q, atan2(p.x - q.x, p.z - q.z), "bagdas"))
	if rng.randf() < 0.6:
		d.spear_rack(p + Vector3(-3.0, 0, 3.0))
	return true


## Yedek bölük: 3x5 dizili, sura (+z) bakar; önde subay ve sancak (imparatorluk ya da Ceneviz)
func _reserve(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 6.0):
		return false
	_claim(p, 6.0)
	_loose_drill(p, rng.randi_range(6, 9), p + Vector3(0, 0, 6.0))
	var sg := p + Vector3(rng.randf_range(-1.0, 1.0), 0, 4.2)
	var sm := _man(sg, PI, "", "spear")
	(sm[1] as Dictionary)["role"] = "instructor"
	(sm[1] as Dictionary)["visit"] = [p]
	men.append(sm)
	var fp := p + Vector3(4.6, 0, 1.8)
	fp.y = _y(fp.x, fp.z)
	if absf(p.x - LYKOS_X) < 120.0 and rng.randf() < 0.6:
		_genoese(fp)
	else:
		d.banner_pole(fp, Color("8a1a3a"))
		d.ball(0.2, fp + Vector3(0.47, 3.55, 0.03), Color("d8b040"), Vector3(1, 1, 0.2), 8)   # çift başlı kartalın altını
	return true


## Dağınık talim kümesi (dizili bölük değil): n kişi bir öbekte, her biri kendi temposunda mızrak dürter ya da
## kalkanın altına çöker; yüzleri aşağı yukarı eğitmene (face) dönük, aralarında düzensiz boşluk.
func _loose_drill(p: Vector3, n: int, face: Vector3) -> void:
	var placed: Array = []
	for k in n * 4:
		if placed.size() >= n:
			break
		var a := rng.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 3.2)
		var clash := false
		for o: Vector3 in placed:
			if Vector2(o.x - q.x, o.z - q.z).length() < 1.3:
				clash = true
		if clash:
			continue
		placed.append(q)
		q.y = _y(q.x, q.z)
		var shield := rng.randf() < 0.35
		var yaw := atan2(face.x - q.x, face.z - q.z) + rng.randf_range(-0.5, 0.5)
		_crew(Transform3D(Basis(Vector3.UP, yaw), q), {"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()],
			"arm": "spear_shield" if shield else "spear"}, "cover" if shield else "thrust", -1, Vector2(16.0, 32.0),
			{"beat": rng.randf_range(3.2, 5.4), "off": rng.randf() * 5.0})


## Talim meydanı (Osmanlı ordugâhındaki gibi): çiğnenmiş toprak, tahta kılıçla dövüşen çiftler, saman kuklaya vuranlar,
## dağınık mızrak çalışanlar, aralarında dolaşıp gösteren eğitmen, kütükte oturup izleyenler, silah sehpası, su fıçısı.
func _drill_yard(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 13.0):
		return false
	_claim(p, 13.0)
	var yaw0 := rng.randf_range(-0.4, 0.4)
	var b := Basis(Vector3.UP, yaw0)
	var gy := _y(p.x, p.z)
	d.box(Vector3(24.0, 0.05, 17.0), Vector3(p.x, gy + 0.02, p.z), Color("6a5c44"), Vector3(0, rad_to_deg(yaw0), 0))
	var visit: Array = []
	var used: Array = []
	# Çiftler (2–3): yönleri karışık
	for k in rng.randi_range(2, 3):
		var c := _free_in(p, b, used, 3.6)
		if c == Vector3.INF:
			continue
		used.append(c)
		visit.append(c)
		var ax := Basis(Vector3.UP, rng.randf() * TAU) * Vector3.RIGHT
		var ends: Array = []
		for i in 2:
			var q := c + ax * (-1.0 + i * 2.0)
			q.y = _y(q.x, q.z)
			ends.append(q)
		var ids: Array = []
		for i in 2:
			var q: Vector3 = ends[i]
			var o: Vector3 = ends[1 - i]
			crew.add(Transform3D(Basis(Vector3.UP, atan2(o.x - q.x, o.z - q.z)), q),
				{"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()], "arm": "spear_shield"}, "thrust")
			ids.append(crew.size() - 1)
		spots.append({"xf": Transform3D(Basis.IDENTITY, c), "do": "spar", "pair": ids, "ends": ends,
			"spec": {"coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()]}, "crew": -1})
	# Saman kuklalar (1–2) ve vuranları
	for k in rng.randi_range(1, 2):
		var c := _free_in(p, b, used, 2.6)
		if c == Vector3.INF:
			continue
		used.append(c)
		c.y = _y(c.x, c.z)
		_dummy(c)
		var a := rng.randf() * TAU
		var q := c + Vector3(cos(a), 0, sin(a)) * 1.5
		q.y = _y(q.x, q.z)
		_crew(Transform3D(Basis(Vector3.UP, atan2(c.x - q.x, c.z - q.z)), q),
			{"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()], "arm": "spear"}, "thrust", -1,
			Vector2(16.0, 32.0), {"beat": rng.randf_range(2.6, 3.6), "off": rng.randf() * 4.0})
		visit.append(c)
	# Dağınık mızrak çalışanlar
	var gc := _free_in(p, b, used, 3.8)
	if gc != Vector3.INF:
		used.append(gc)
		visit.append(gc)
		_loose_drill(gc, rng.randi_range(5, 7), p)
	# Kenarda: kütük ve oturup izleyenler, silah sehpası, su fıçısı, sancak
	var side := p + b * Vector3(10.0, 0, rng.randf_range(-4.0, 4.0))
	side.y = _y(side.x, side.z)
	d.cyl(0.22, 2.6, side + Vector3(0, 0.22, 0), Color("6a4a2e"), Vector3(90, rad_to_deg(yaw0), 0), 8)
	d.solid(Vector3(0.7, 1.0, 2.7), side + Vector3(0, 0.5, 0), rad_to_deg(yaw0))     # basamak gibi çıkılmasın (gezinen halk üstünde kalıyordu)
	for k in rng.randi_range(2, 3):
		var q := side + b * Vector3(-0.7, 0, -0.9 + k * 0.9)
		men.append(_man(q, yaw0 - PI * 0.5 + rng.randf_range(-0.4, 0.4), "bagdas"))
	d.spear_rack(p + b * Vector3(-10.5, 0, -3.0))
	d.barrel(p + b * Vector3(-10.0, 0, 3.0))
	var fp := p + b * Vector3(-10.8, 0, 5.8)
	fp.y = _y(fp.x, fp.z)
	if absf(p.x - LYKOS_X) < 120.0:
		_genoese(fp)
	else:
		d.banner_pole(fp, Color("8a1a3a"))
	# Eğitmen: çiftlerin, kuklaların ve öbeğin arasında dolaşır (yakında; uzakta duran figür)
	var ip := p + b * Vector3(0, 0, 5.5)
	ip.y = _y(ip.x, ip.z)
	var it := _man(ip, PI + yaw0, "", "")
	(it[1] as Dictionary)["role"] = "instructor"
	(it[1] as Dictionary)["visit"] = visit
	men.append(it)
	return true


## Talim meydanında boş bir yer (yerel kutu ±9 x ±6), öncekilerden en az gap uzakta
func _free_in(p: Vector3, b: Basis, used: Array, gap: float) -> Vector3:
	for k in 20:
		var q := p + b * Vector3(rng.randf_range(-8.0, 8.0), 0, rng.randf_range(-5.5, 5.0))
		var ok := true
		for o: Vector3 in used:
			if Vector2(o.x - q.x, o.z - q.z).length() < gap * 2.0:
				ok = false
		if ok:
			return q
	return Vector3.INF


## Saman kukla: kazık, çapraz ayak, çuval gövde, baş, kol sopası
func _dummy(c: Vector3) -> void:
	for r: float in [0.0, 90.0]:
		d.box(Vector3(0.9, 0.1, 0.12), c + Vector3(0, 0.05, 0), Color("5a3e26"), Vector3(0, r, 0))
	d.cyl(0.05, 1.9, c + Vector3(0, 0.95, 0), Color("5a3e26"), Vector3.ZERO, 6)
	d.cyl(0.23, 0.75, c + Vector3(0, 1.15, 0), Color("d8b860"), Vector3.ZERO, 10, 0.82)      # (üst oran: 0,2 idi, gövde sivri koniydi)
	d.box(Vector3(1.1, 0.07, 0.07), c + Vector3(0, 1.42, 0), Color("7a5634"))
	d.ball(0.17, c + Vector3(0, 1.72, 0), Color("c8b080"), Vector3(1.0, 1.1, 1.0), 10)
	d.solid(Vector3(0.5, 1.9, 0.5), c + Vector3(0, 0.95, 0))


## Okçu talimi: bir sıra okçu şehre doğru (surdan uzağa) ok atar; karşıda saman hedefler, oklar önlerine saplanır
func _archery(p: Vector3) -> bool:
	if not _ok(p.x, p.z - 7.0, 10.0):
		return false
	_claim(p + Vector3(0, 0, -7.0), 10.0)
	for k in 7:
		var q := p + Vector3(-6.0 + k * 2.0, 0, 0)
		q.y = _y(q.x, q.z)
		_crew(Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.05, 0.05)), q),
			{"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()], "arm": "bow"}, "archer", -1, Vector2(12.0, 14.0))
	for k in 4:
		var t := p + Vector3(-6.0 + k * 4.0, 0, -14.5)
		t.y = _y(t.x, t.z)
		d.cyl(0.75, 1.3, t + Vector3(0, 0.65, 0), Color("c8b070"), Vector3(90, 0, 0), 10)
		d.cyl(0.42, 1.32, t + Vector3(0, 0.65, 0), Color("b3262d"), Vector3(90, 0, 0), 10)
		d.cyl(0.15, 1.34, t + Vector3(0, 0.65, 0), Color("f0e8d0"), Vector3(90, 0, 0), 8)
		d.box(Vector3(0.1, 1.4, 0.1), t + Vector3(-0.5, 0.7, -0.6), Color("5a3a22"), Vector3(-20, 0, 0))
		d.box(Vector3(0.1, 1.4, 0.1), t + Vector3(0.5, 0.7, -0.6), Color("5a3a22"), Vector3(-20, 0, 0))
		d.solid(Vector3(1.6, 1.4, 1.4), t + Vector3(0, 0.7, -0.2))
	men.append(_man(p + Vector3(8.0, 0, -1.0), -PI * 0.5, "", "bow"))
	return true


## Yük kaldırıp indiren (ok demeti, taş, sandık)
func _worker(q: Vector3, yaw: float) -> void:
	q.y = _y(q.x, q.z)
	# Yakından bakınca yükü sur dibine taşır (RearLife): yüklendiği yer kendi yeri, bıraktığı yer surun dibi
	var drop := Vector3(q.x + rng.randf_range(-4.0, 4.0), 0, rng.randf_range(-6.5, -8.0))
	_crew(Transform3D(Basis(Vector3.UP, yaw), q), {"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()], "arm": ""}, "pass", -1,
		Vector2(16.0, 32.0), {"drop": drop})


func _crew(xf: Transform3D, spec: Dictionary, cycle: String, group := -1, reach := Vector2(16.0, 32.0), extra := {}) -> void:
	crew.add(xf, spec, cycle, group, reach)
	var sp := {"xf": xf, "spec": spec, "do": cycle, "crew": crew.size() - 1, "group": group}
	sp.merge(extra)
	spots.append(sp)


## At bağları (kapıların yanında: haberci ve süvari)
func _horses(p: Vector3) -> bool:
	if not _ok(p.x + 2.6, p.z, 6.5):
		return false
	_claim(p, 6.5)
	p.y = _y(p.x, p.z)
	d.picket(p)
	d.picket(p + Vector3(5.2, 0, 0))
	d.hay(p + Vector3(-4.2, 0, 0.4))
	horses += 6
	_worker(p + Vector3(2.6, 0, 2.2), PI)
	return true


## Yaralılar: sedyelerde yatanlar, başlarında çömelen ve su taşıyan; bez gölgelik
func _aid(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 5.0):
		return false
	_claim(p, 4.5)
	p.y = _y(p.x, p.z)
	d.at(p, 0.0)
	for sx in [-2.0, 2.0]:
		d.cyl(0.06, 2.4, Vector3(sx, 1.2, -1.6), Color("5a3a22"), Vector3.ZERO, 4)
		d.cyl(0.06, 2.4, Vector3(sx, 1.2, 1.6), Color("5a3a22"), Vector3.ZERO, 4)
	d.box(Vector3(4.4, 0.05, 3.6), Vector3(0, 2.42, 0), Color("d8d0bc"))
	d.at(Vector3.ZERO)
	for k in 3:
		var q := p + Vector3(-1.5 + k * 1.5, 0, 0)
		q.y = _y(q.x, q.z)
		for sx in [-0.32, 0.32]:
			d.cyl(0.03, 2.3, q + Vector3(sx, 0.18, 0), Color("6b4a2e"), Vector3(90, 0, 0), 4)
		d.box(Vector3(0.62, 0.04, 1.9), q + Vector3(0, 0.2, 0), Color("b8a888"))
		# Yatan yaralı: sedyede sırtüstü, ayakları sura (DURUŞ "sirt_uzan": eklemlerinden yatar, baş altında bohça;
		# eskiden ayakta kalıbın bütün hâlde yatırılmışıydı)
		var lie := Transform3D(Basis(), q + Vector3(0, 0.22, 0.2))
		men.append([lie, {"side": "B", "coat": Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()], "arm": "", "pose": "sirt_uzan"}])
		d.box(Vector3(0.3, 0.06, 0.5), q + Vector3(0, 0.33, 0.2), Color("e8e0d0"))      # sargı bezi
	d.amphorae(p + Vector3(3.2, 0, -0.6))
	men.append(_man(p + Vector3(-0.75, 0, 1.6), PI, "bagdas"))
	_worker(p + Vector3(2.8, 0, 1.0), -PI * 0.6)
	return true


## Cephane: taş yığını, ok sandıkları, kalkanlar, fıçılar
func _depot(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 4.0):
		return false
	_claim(p, 4.0)
	p.y = _y(p.x, p.z)
	_stones(p)
	d.chests(p + Vector3(2.4, 0, -0.4))
	_shields(p + Vector3(-2.6, 0, 0.6))
	d.barrels(p + Vector3(0.4, 0, -2.4))
	_worker(p + Vector3(1.4, 0, 1.6), PI * 0.8)
	_worker(p + Vector3(-1.2, 0, 1.8), PI * 1.2)
	return true


## Barikat onarımı: kereste yığını, toprak sepetleri, öküz arabası; çekiçle çalışanlar
func _repairs(p: Vector3) -> bool:
	if not _ok(p.x, p.z, 5.0):
		return false
	_claim(p, 5.0)
	p.y = _y(p.x, p.z)
	for k in 6:
		d.cyl(0.14, 4.2, p + Vector3(-1.0 + (k % 3) * 0.3, 0.14 + (k / 3) * 0.26, 0), Color("8a6a44").darkened(rng.randf() * 0.2), Vector3(90, 90, 0), 6)
	d.solid(Vector3(4.4, 0.6, 1.2), p + Vector3(-0.7, 0.3, 0))
	for k in 4:
		d.basket(p + Vector3(1.6 + k * 0.7, 0, 1.4), Color("5a4630"))
	d.cart(p + Vector3(-3.5, 0, 2.4))
	men.append(_man(p + Vector3(0.2, 0, 1.5), PI, "hammer"))
	_worker(p + Vector3(2.4, 0, 2.6), 0.4)
	_worker(p + Vector3(3.4, 0, 0.6), PI * 0.6)
	return true


## Duvara yaslı kalkanlar (Bizans: koyu kırmızı, kahve, demir grisi; uzaktan renkli top gibi okunmasın)
func _shields(p: Vector3) -> void:
	var cols := [Color("6a2a24"), Color("5a4634"), Color("4a4e56"), Color("7a3a2a")]
	if Dressing.Mutfak.acik():
		for k in 4:
			rng.randi()      # tohum sırası eskisiyle aynı kalsın
		d.shields_biz(p + Vector3(0, 0, -0.1), 4, false)
		return
	for k in 4:
		var c: Color = cols[rng.randi() % cols.size()]
		d.cyl(0.36, 0.06, p + Vector3(-0.5 + k * 0.34, 0.38, 0.12), c, Vector3(75, 0, 0), 12)
		d.cyl(0.08, 0.08, p + Vector3(-0.5 + k * 0.34, 0.4, 0.16), Color("8a7a5a"), Vector3(75, 0, 0), 8)


## Atılacak taş yığını (surun dibinde; mancınık yok, elle ve sapanla atılır)
func _stones(p: Vector3) -> void:
	var c := Color("9a9088")
	for k in 14:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.0, 0.9) * (1.0 - k / 20.0)
		d.ball(rng.randf_range(0.16, 0.28), p + Vector3(cos(a) * rr, 0.12 + k * 0.035, sin(a) * rr), c.darkened(rng.randf() * 0.25), Vector3(1, 0.8, 1), 6)
	d.solid(Vector3(1.8, 0.7, 1.8), p + Vector3(0, 0.35, 0))


## Ceneviz sancağı: beyaz zemin, kırmızı haç (Giustiniani'nin adamları)
## alt: direğin fp'nin altına uzayan payı (barikatın toprağına gömülür)
func _genoese(fp: Vector3, alt := 0.0) -> void:
	d.cyl(0.05, 4.4 + alt, fp + Vector3(0, 2.2 - alt * 0.5, 0), Color("5a3a22"), Vector3.ZERO, 5)
	d.solid(Vector3(0.12, 4.4 + alt, 0.12), fp + Vector3(0, 2.2 - alt * 0.5, 0))
	d.box(Vector3(1.2, 0.85, 0.03), fp + Vector3(0.62, 3.8, 0), Color("f0ece4"))
	d.box(Vector3(1.2, 0.17, 0.035), fp + Vector3(0.62, 3.8, 0), Color("b3262d"))
	d.box(Vector3(0.17, 0.85, 0.035), fp + Vector3(0.62, 3.8, 0), Color("b3262d"))


func _man(q: Vector3, yaw: float, pose: String, arm := "", keep_y := false) -> Array:
	if not keep_y:
		q.y = _y(q.x, q.z)
	var coat: Color = Crowd.BYZ_COATS[rng.randi() % Crowd.BYZ_COATS.size()]
	return [Transform3D(Basis(Vector3.UP, yaw), q), {"side": "B", "coat": coat, "arm": arm, "pose": pose}]


# ---------------------------------------------------------------- bostan, bağ, harabe

## Bostan: çitle çevrili toprak, ekin sıraları, köşede kuyu ya da kulübe. Döndürdüğü: z'de kapladığı yer
func _plot(c: Vector3) -> float:
	var w := rng.randf_range(12.0, 18.0)
	var h := rng.randf_range(9.0, 14.0)
	if not _rect_ok(c, w, h):
		return 4.0
	c.y = _y(c.x, c.z - h * 0.5)
	var mid := c + Vector3(0, 0, -h * 0.5)
	# Toprak, ekin sırası ve çit parça parça yere oturur (tek düz levha yamaçta bir yanda havada, öbür yanda gömülüydü)
	var tohum := rng.randi() % 9973
	rng.randi()
	# Ekin gerçek bitki sıraları (bakla, soğan, marul); eskiden yeşil düz kutu şeritlerdi, içine girilince belli oluyordu
	_yama("bostan", mid, w, h, tohum)
	for k in (int(h / 1.2) if rng.randf() < 0.5 else int(w / 1.2)):      # (rastgele sıranın geri kalanı kaymasın)
		rng.randf()
		rng.randf()
	# Çit (dal örgü) üç yanda, sokağa bakan yan açık
	var cag := DON.Gemi.Ag.new()
	var ka := Vector2(mid.x - w * 0.5, mid.z - h * 0.5)
	var kb := Vector2(mid.x + w * 0.5, mid.z - h * 0.5)
	for kn: Array in [[ka, kb], [ka, Vector2(ka.x, mid.z + h * 0.5)], [kb, Vector2(kb.x, mid.z + h * 0.5)]]:
		_serme_kati(kn[0], kn[1], 1.0, 0.08, 0.45)
		_orgu(cag, kn[0], kn[1], tohum)
	_ag_koy(cag, "OrguCit", 260.0)
	if rng.randf() < 0.35:
		var kw := mid + Vector3(w * 0.5 + 1.6, 0, -h * 0.3)
		kw.y = _y(kw.x, kw.z)
		if _kuyu_uzak(kw, 45.0):              # her bostanın başında ayrı kuyu olmaz: komşu bostanlar aynı kuyudan sulanır
			_kuyular.append(kw)
			d.well(kw)
			d.trough(Vector3(kw.x, _y(kw.x, kw.z + 1.6), kw.z + 1.6))
	elif rng.randf() < 0.3:
		var s := mid + Vector3(-w * 0.5 + 1.6, 0, -h * 0.5 + 1.5)
		var st := LowPoly.seat(s.x, s.z, 1.2, 1.0, _y)
		s.y = st.x + 0.35 + st.y                      # taban en yüksek köşede; duvar aşağı köşeye iner
		d.box(Vector3(2.4, 2.3 + st.y, 2.0), s + Vector3(0, 0.85 - st.y * 0.5, 0), Color("8a7458"))
		d.prism(Vector3(2.8, 0.8, 2.4), s + Vector3(0, 2.4, 0), Color("6a5236"))
		d.solid(Vector3(2.4, 2.0, 2.0), s + Vector3(0, 1.0, 0))
	return h


## a'dan b'ye uzanan çitin çarpışması: en çok 3 m'lik parçalar, her biri kendi yerinde
func _serme_kati(a: Vector2, b: Vector2, yuk: float, en: float, orta: float) -> void:
	var boy := a.distance_to(b)
	var n := maxi(1, ceili(boy / 3.0))
	var yaw := atan2(-(b.y - a.y), b.x - a.x)
	for k in n:
		var p := a.lerp(b, float(k) / n)
		var q := a.lerp(b, float(k + 1) / n)
		var yp := _y(p.x, p.y)
		var yq := _y(q.x, q.y)
		d.solid(Vector3(boy / n, yuk + absf(yq - yp) * 0.5, en + 0.04), Vector3((p.x + q.x) * 0.5, (yp + yq) * 0.5 + orta, (p.y + q.y) * 0.5), rad_to_deg(yaw))


## Bostan ya da bağ yaması üç katmanda: yakında tek tek bitki, ortada seyrek ve iri, uzakta yalnız renkli yer. Hepsi araziye yatar
func _yama(tur: String, mid: Vector3, w: float, h: float, tohum: int) -> void:
	var o := Vector3(mid.x, _y(mid.x, mid.z), mid.z)
	var yer := func(a: float, b: float) -> float: return _y(o.x + a, o.z + b) - o.y
	var kat := [Vector2(0.0, 72.0), Vector2(72.0, 260.0), Vector2(260.0, 900.0)]
	for l in 3:
		var kok := IstBitkiYama.patch(bahce, tur, Vector2(w, h), 1.0, l, tohum, yer)
		kok.position = o
		for g: GeometryInstance3D in kok.find_children("*", "GeometryInstance3D", true, false):
			g.visibility_range_begin = (kat[l] as Vector2).x
			g.visibility_range_end = (kat[l] as Vector2).y


func _ag_koy(ag, ad: String, uzak: float, mat: Material = null) -> void:
	if ag.v.is_empty():
		return
	var mi: MeshInstance3D = DON.Gemi._koy(bahce, ag, mat if mat else DON.kiyi_mat(), ad)
	mi.visibility_range_end = uzak


func _yikik_mat() -> Material:
	return load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false)


## Dal örgü çit: dik kazıklar ve aralarından bir önden bir arkadan geçen dallar (kıyı malzemesinin ahşabı: köşe alfası 0,3)
func _orgu(ag, a: Vector2, b: Vector2, tohum: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = tohum * 31 + int(a.x * 7.0 + b.y * 13.0)
	var boy := a.distance_to(b)
	var n := maxi(2, roundi(boy / 0.85))
	var u := (b - a) / boy
	var yan := Vector3(-u.y, 0, u.x)
	var ux := Vector3(u.x, 0, u.y)
	var tep: Array = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var y := _y(p.x, p.y)
		var alt := Vector3(p.x, y - 0.25, p.y)
		var ust := Vector3(p.x, y + rr.randf_range(1.02, 1.3), p.y) + ux * rr.randf_range(-0.05, 0.05) + yan * rr.randf_range(-0.04, 0.04)
		var renk := Color("5a4632").darkened(rr.randf() * 0.25)
		renk.a = 0.3
		for e: Array in [[ux, yan], [yan, -ux], [-ux, -yan], [-yan, ux]]:
			var nn: Vector3 = e[0]
			var t: Vector3 = e[1]
			ag.dort(alt + (nn + t) * 0.032, alt + (nn - t) * 0.032, ust + (nn - t) * 0.026, ust + (nn + t) * 0.026, nn, renk)
		tep.append(Vector3(p.x, y, p.y))
	for k in 8:
		var h0 := 0.1 + k * 0.118
		var renk := Color("7a5f42").lerp(Color("4c3a28"), rr.randf())
		renk.a = 0.3
		var kal := rr.randf_range(0.026, 0.042)
		for i in n:
			var s0 := 0.05 if (i + k) % 2 == 0 else -0.05
			var p: Vector3 = tep[i] + Vector3(0, h0 + rr.randf_range(-0.02, 0.02), 0) + yan * s0
			var q: Vector3 = tep[i + 1] + Vector3(0, h0 + rr.randf_range(-0.02, 0.02), 0) - yan * s0
			ag.dort(p - Vector3(0, kal, 0), q - Vector3(0, kal, 0), q + Vector3(0, kal, 0), p + Vector3(0, kal, 0), yan, renk)


## Yıkık duvar: a'dan b'ye. Surun taş ve tuğla hatıllı örgüsü (sur_doku.gd "deniz"); tepesi yer yer çökmüş, sütun sütun eğik kırık
## çizgi, üstü moloz dolgu. boyler: [a'dan uzaklık, yerden yükseklik] noktaları (arası doğrusal; 0: boşluk)
func _yikik(ag, a: Vector2, b: Vector2, kal: float, boyler: Array, tohum: int) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = tohum
	var L := a.distance_to(b)
	var n := maxi(1, roundi(L / 0.46))
	var u := (b - a) / L
	var ux := Vector3(u.x, 0, u.y)
	var yan := Vector3(-u.y, 0, u.x) * (kal * 0.5)
	var tas := Color.WHITE.darkened(rr.randf_range(0.0, 0.1))
	var dolgu := Color(tas, 0.5)
	var ust: Array = []      # sütunun sol ve sağ tepesi (dünya y), temeli
	for i in n:
		var t := (i + 0.5) / n * L
		var h := 0.0
		for k in boyler.size() - 1:
			var p: Vector2 = boyler[k]
			var q: Vector2 = boyler[k + 1]
			if t >= p.x and t <= q.x:
				h = lerpf(p.y, q.y, (t - p.x) / maxf(q.x - p.x, 0.01))
		var m := a + u * t
		var y := _y(m.x, m.y)
		if h < 0.3:
			ust.append(Vector3(-INF, -INF, y))
			continue
		var o := minf(h * 0.35, 1.0)
		h = maxf(h + rr.randf_range(-0.4, 0.2) * o, 0.35)
		ust.append(Vector3(y + h + rr.randf_range(-0.2, 0.14) * o, y + h + rr.randf_range(-0.2, 0.14) * o, y - 1.2))
	for i in n:
		var c: Vector3 = ust[i]
		if c.x == -INF:
			continue
		var p0 := a + u * (L * i / n)
		var p1 := a + u * (L * (i + 1) / n)
		var A := Vector3(p0.x, 0, p0.y)
		var B := Vector3(p1.x, 0, p1.y)
		var hA := Vector3(0, c.x, 0)
		var hB := Vector3(0, c.y, 0)
		var y0 := Vector3(0, c.z, 0)
		for e: float in [1.0, -1.0]:
			ag.dort(A + yan * e + y0, B + yan * e + y0, B + yan * e + hB, A + yan * e + hA, (yan * e).normalized(), tas)
		ag.dort(A + yan + hA, B + yan + hB, B - yan + hB, A - yan + hA, (Vector3.UP - ux * ((c.y - c.x) * n / L)).normalized(), dolgu)
		for e in 2:      # komşudan yüksek kalan yan yüz
			var kom: float = c.z
			var j := i - 1 if e == 0 else i + 1
			if j >= 0 and j < n and (ust[j] as Vector3).x > -INF:
				kom = (ust[j] as Vector3).y if e == 0 else (ust[j] as Vector3).x
			var tep := c.x if e == 0 else c.y
			if kom < tep - 0.01:
				var P := A if e == 0 else B
				ag.dort(P + yan + Vector3(0, kom, 0), P - yan + Vector3(0, kom, 0), P - yan + Vector3(0, tep, 0), P + yan + Vector3(0, tep, 0), ux * (-1.0 if e == 0 else 1.0), tas)


## Meyve bahçesi ya da bağ: seyrek ağaçlar / asma sıraları
func _orchard(c: Vector3) -> float:
	var w := rng.randf_range(13.0, 18.0)
	var h := rng.randf_range(10.0, 16.0)
	if not _rect_ok(c, w, h):
		return 4.0
	var vine := rng.randf() < 0.45
	if vine:
		# gerçek asma kütükleri (eskiden kazıklar üstünde yeşil düz kutulardı)
		_yama("bag", Vector3(c.x, 0, c.z - h * 0.5), w, h, int(absf(c.x) * 7.0 + absf(c.z) * 13.0) % 9973)
		for k in int(h / 1.8):
			rng.randf()
	else:
		for k in rng.randi_range(5, 9):
			var q := Vector3(c.x + rng.randf_range(-w * 0.5 + 1.5, w * 0.5 - 1.5), 0, c.z - rng.randf_range(1.5, h - 1.5))
			q.y = _y(q.x, q.z)
			var s := rng.randf_range(0.8, 1.2)
			d.cyl(0.12 * s, 1.6 * s, q + Vector3(0, 0.8 * s, 0), Color("5a4028"), Vector3.ZERO, 5)
			d.ball(1.3 * s, q + Vector3(0, 2.3 * s, 0), Color("4a6a30").lightened(rng.randf() * 0.12), Vector3(1, 0.8, 1), 7)
			d.solid(Vector3(0.3, 1.6, 0.3), q + Vector3(0, 0.8, 0))
	return h


## Yıkık kilise ya da manastır: tuğla duvar kalıntıları, yarım apsis, devrik sütun tamburları
func _ruin(c: Vector3) -> float:
	var w := rng.randf_range(10.0, 15.0)
	var h := rng.randf_range(14.0, 20.0)
	if not _rect_ok(c, w, h):
		return 4.0
	var mid := c + Vector3(0, 0, -h * 0.5)
	mid.y = _y(mid.x, mid.z) - 0.1
	rng.randi()          # (eskiden duvar rengi: sonraki dizilişin rastgelesi kaymasın)
	# Döşeme düz, taş temeli en alçak köşeye kadar iner; yüksek yanı toprağın altında kalır. Duvarlar kendi yerinden
	# yükselir, 1,2 m temeli var (hepsi ortanın yüksekliğinde kurulunca yamaçta altları boş kalıyordu)
	var fus := mid.y + 0.25
	var fal := minf(fus - 0.3, LowPoly.seat(mid.x, mid.z, w * 0.5, h * 0.5, _y).x - 0.3)
	var ag := DON.Gemi.Ag.new()
	var dag := DON.Gemi.Ag.new()
	var doseme := Color("9a8e78")
	var kose := [Vector3(mid.x - w * 0.5, 0, mid.z - h * 0.5), Vector3(mid.x + w * 0.5, 0, mid.z - h * 0.5), Vector3(mid.x + w * 0.5, 0, mid.z + h * 0.5), Vector3(mid.x - w * 0.5, 0, mid.z + h * 0.5)]
	dag.dort(kose[0] + Vector3(0, fus, 0), kose[1] + Vector3(0, fus, 0), kose[2] + Vector3(0, fus, 0), kose[3] + Vector3(0, fus, 0), Vector3.UP, doseme)
	for k in 4:
		var p: Vector3 = kose[k]
		var q: Vector3 = kose[(k + 1) % 4]
		var nn: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][k]
		dag.dort(p + Vector3(0, fal, 0), q + Vector3(0, fal, 0), q + Vector3(0, fus, 0), p + Vector3(0, fus, 0), nn, doseme.darkened(0.15))
	var tohum := int(absf(c.x) * 11.0 + absf(c.z) * 17.0)
	# Uzun duvarlar parça parça (yükseklikleri değişen kesimler)
	for sx in [-0.5, 0.5]:
		var z := -h * 0.5
		var boyler: Array = []
		while z < h * 0.5 - 1.0:
			var seg := rng.randf_range(2.0, 4.5)
			if rng.randf() < 0.72:
				var wh := rng.randf_range(1.0, 5.5)
				var p := mid + Vector3(sx * w, 0, z + seg * 0.5)
				var yb := minf(_y(p.x, p.z - seg * 0.5), _y(p.x, p.z + seg * 0.5)) - 1.2
				var yt := _y(p.x, p.z) - 0.1 + wh
				p.y = (yb + yt) * 0.5
				rng.randf()
				d.solid(Vector3(0.9, yt - yb, seg), p)
				# kesim ortada tam boyda, uçlarında dökülmüş
				var t0 := z + h * 0.5
				boyler.append_array([Vector2(t0, wh * 0.45), Vector2(t0 + seg * 0.3, wh * 1.06), Vector2(t0 + seg * 0.7, wh), Vector2(t0 + seg, wh * 0.5)])
			else:
				boyler.append_array([Vector2(z + h * 0.5, 0.0), Vector2(z + h * 0.5 + seg, 0.0)])
			z += seg
		_yikik(ag, Vector2(mid.x + sx * w, mid.z - h * 0.5), Vector2(mid.x + sx * w, mid.z + h * 0.5), 0.9, boyler, tohum + int(sx * 10.0))
	# Yarım apsis (doğuda: şehre bakan uç) ve devrik sütunlar
	var ap := mid + Vector3(0, 0, -h * 0.5)
	var apn: Array = []
	for k in 5:
		var a := PI + k * PI / 4.0
		var q := ap + Vector3(cos(a) * w * 0.4, 0, sin(a) * w * 0.4 * 0.6)
		q.y = _y(q.x, q.z) - 0.1
		var hh := rng.randf_range(2.0, 6.5)
		apn.append([a, hh])
		d.solid(Vector3(2.4, hh + 1.2, 0.9), q + Vector3(0, hh * 0.5 - 0.6, 0), -rad_to_deg(a) + 90.0)
	for k in 12:      # apsisin yarım yuvarlağı: 12 kısa parça, boyu ölçülen yerlerin arasında yumuşak
		var uc: Array = []
		for e in 2:
			var a := PI + (k + e) * PI / 12.0
			var fi := clampf((a - PI) / (PI / 4.0), 0.0, 3.999)
			uc.append([Vector2(ap.x + cos(a) * w * 0.4, ap.z + sin(a) * w * 0.24), lerpf(apn[int(fi)][1], apn[int(fi) + 1][1], fi - int(fi))])
		_yikik(ag, uc[0][0], uc[1][0], 0.9, [Vector2(0, uc[0][1]), Vector2(20.0, uc[1][1])], tohum + 40 + k)
	_ag_koy(dag, "YikintiDoseme", 1200.0)
	_ag_koy(ag, "Yikinti", 1200.0, _yikik_mat())
	for k in rng.randi_range(2, 4):
		var q := mid + Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0, rng.randf_range(-h * 0.3, h * 0.3))
		q.y = maxf(fus, _y(q.x, q.z)) + 0.1
		d.cyl(0.35, 1.0, q, Color("d8d0c0"), Vector3(90, rng.randf_range(0, 180), 0), 10)
	for k in 3:
		var q := mid + Vector3(rng.randf_range(-w * 0.4, w * 0.4), 0, rng.randf_range(-h * 0.4, h * 0.4))
		q.y = maxf(fus, _y(q.x, q.z)) - 0.05
		d.rubble(q)
	return h


func _rect_ok(c: Vector3, w: float, h: float) -> bool:
	for q in [Vector2(0, -h * 0.5), Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(-w * 0.5, -h), Vector2(w * 0.5, -h), Vector2(0, -h)]:
		if not _ok(c.x + q.x, c.z + q.y, 1.5):
			return false
	if _serit_mod:
		return in_serit(c.x, c.z - h, -2.0)          # uzak kenar da şeridin içinde
	return c.z - h > -depth(c.x) - 2.0


# ---------------------------------------------------------------- G21: Lykos şeridi (ek geçiş)

var _serit_mod := false
var serit_say := {}


## Bandın (depth) ötesinden şeridin derinliğine kadar: bostan, bağ/meyve bahçesi, yıkık kilise, boş meydan, kulübeli
## bostan; araları dağınık evler (CityPlan son-süzgecinde kalan öbekler) ve sokaklar (halk yürür). Ayrı rng: bu geçiş
## öncekilerin hiçbirini kaydırmaz. Boş çayır yok: sığmayan yere ağaç kümesi ya da ot yığını.
func _serit_fill() -> void:
	var r0 := rng
	rng = RandomNumberGenerator.new()
	rng.seed = 1453532
	_serit_mod = true
	serit_say = {"bostan": 0, "bag": 0, "harabe": 0, "meydan": 0, "agac": 0}
	var meydanlar: Array = []
	for gecis in 2:
		_serit_tara(meydanlar, SERIT_PEMPTON_X - 60.0 + gecis * 13.0, gecis)
	_serit_mod = false
	rng = r0
	if OS.get_environment("WORLD_PROF") != "" or GameState.autotest:
		print("LYKOS21 eski_serit %s" % str(serit_say))


## Şeridi sur boyunca sütun sütun tarar (ikinci geçiş 13 m kaydırılmış: birincinin arasında kalan yerler)
func _serit_tara(meydanlar: Array, x0: float, gecis: int) -> void:
	var x := x0
	while x < SERIT_ROMANOS_X + 90.0:
		var z := -depth(x) - rng.randf_range(4.0, 8.0)
		if not _yolda(x):
			x += rng.randf_range(24.0, 30.0)
			continue
		while z > -serit_derinlik(x) - 4.0:
			var px := x + rng.randf_range(-2.0, 2.0)
			if not in_serit(px, z):
				z -= 6.0
				continue
			var r := rng.randf()
			if gecis == 1:
				r = 0.09 + r * 0.91                      # ikinci geçişte meydan yok
			var used := 0.0
			if r < 0.09 and _meydan_uzak(meydanlar, px, z):
				used = _serit_meydan(Vector3(px, 0, z))
				if used > 4.0:
					meydanlar.append(Vector2(px, z))
					serit_say["meydan"] += 1
			elif r < 0.84:
				# bostan / bağ / yıkık kilise: sokakların arasına sığsın diye üç yerde denenir
				var tur := "bostan" if r < 0.44 else ("bag" if r < 0.68 else "harabe")
				for o: Vector2 in [Vector2.ZERO, Vector2(7.0, -2.0), Vector2(-7.0, -2.0), Vector2(0.0, -5.0)]:
					var q := Vector3(px + o.x, 0, z + o.y)
					used = _plot(q) if tur == "bostan" else (_orchard(q) if tur == "bag" else _ruin(q))
					if used > 4.0:
						serit_say[tur] += 1
						px = q.x
						z = q.z
						break
			else:
				used = _agac_kumesi(Vector3(px, 0, z))
				if used > 3.0:
					serit_say["agac"] += 1
			if used > 4.0:
				_claim(Vector3(px, 0, z - used * 0.5), maxf(used * 0.5, 8.5))     # ikinci geçiş üstüne binmesin
			if used <= 4.0:
				used = maxf(used, _agac_kumesi(Vector3(px, 0, z)))
				if used > 3.0:
					_claim(Vector3(px, 0, z - used * 0.5), 5.5)     # sığmayan yere küçük ağaç kümesi
				if used > 3.0:
					serit_say["agac"] += 1
				elif _kucuk(Vector3(px, 0, z - 2.0)):
					serit_say["kucuk"] = int(serit_say.get("kucuk", 0)) + 1
			z -= maxf(used, 4.0) + rng.randf_range(2.0, 5.0)
		x += rng.randf_range(24.0, 30.0)


## En küçük dolgu (sokak arasında kalan dar yer): tek meyve ağacı ve yanında ot yığını ya da kuyu
func _kucuk(c: Vector3) -> bool:
	if not _ok(c.x, c.z, 2.5) or not in_serit(c.x, c.z, -2.0):
		return false
	_claim(c, 2.5)
	c.y = _y(c.x, c.z)
	var s := rng.randf_range(0.8, 1.2)
	d.cyl(0.12 * s, 1.6 * s, c + Vector3(0, 0.8 * s, 0), Color("5a4028"), Vector3.ZERO, 5)
	d.ball(1.3 * s, c + Vector3(0, 2.3 * s, 0), Color("4a6a30").lightened(rng.randf() * 0.12), Vector3(1, 0.8, 1), 7)
	d.solid(Vector3(0.3, 1.6, 0.3), c + Vector3(0, 0.8, 0))
	if rng.randf() < 0.5:
		d.hay(c + Vector3(1.6, 0, 0.4))
	return true


func _yolda(x: float) -> bool:
	return x > maxf(World1453.WALL_N_X, f.wall_x_min) + 12.0 and x < World1453.marmara_x(-10.0) - 14.0


var _kuyular: Array = []

func _kuyu_uzak(p: Vector3, ara: float) -> bool:
	for q: Vector3 in _kuyular:
		if Vector2(q.x - p.x, q.z - p.z).length() < ara:
			return false
	return true


func _meydan_uzak(ms: Array, x: float, z: float) -> bool:
	for m: Vector2 in ms:
		if m.distance_to(Vector2(x, z)) < 85.0:
			return false
	return true


## Boş meydan: taş döşeme, ortada kuyu, kenarda iki ağaç ve taş sedir, yıkık duvar parçası (sarmaşıklı). Döndürdüğü: z'de
## kapladığı yer (0: kurulmadı)
func _serit_meydan(c: Vector3) -> float:
	var R := rng.randf_range(6.5, 8.5)
	var mid := c + Vector3(0, 0, -R)
	if not _ok(mid.x, mid.z, R) or not in_serit(mid.x, mid.z, -R):
		return 0.0
	_claim(mid, R)
	mid.y = _y(mid.x, mid.z)
	if _meydan_st == null:
		_meydan_st = SurfaceTool.new()
		_meydan_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityPlan.meydan_ekle(_meydan_st, Vector2(mid.x, mid.z), R, _y)
	d.well(mid)
	_kuyular.append(mid)
	for k in 2:
		var a := rng.randf() * TAU
		var q := mid + Vector3(cos(a), 0, sin(a)) * (R - 1.2)
		q.y = _y(q.x, q.z)
		var s := rng.randf_range(0.9, 1.3)
		d.cyl(0.16 * s, 2.2 * s, q + Vector3(0, 1.1 * s, 0), Color("5a4028"), Vector3.ZERO, 6)
		d.ball(1.7 * s, q + Vector3(0, 3.0 * s, 0), Color("4e7032").lightened(rng.randf() * 0.1), Vector3(1, 0.85, 1), 8)
		d.solid(Vector3(0.4, 2.2 * s, 0.4), q + Vector3(0, 1.1 * s, 0))
		d.bench(mid + Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * (R - 1.6))
	# meydanın bir yanında yıkık duvar (kemerli kapı boşluğu kalmış), dibinde moloz
	var a2 := rng.randf() * TAU
	var wq := mid + Vector3(cos(a2), 0, sin(a2)) * (R + 1.2)
	wq.y = _y(wq.x, wq.z) - 0.05
	rng.randi()          # (eskiden duvar rengi: sonraki dizilişin rastgelesi kaymasın)
	var yaw := -rad_to_deg(a2) + 90.0
	var bas := Basis(Vector3.UP, deg_to_rad(yaw))
	var wag := DON.Gemi.Ag.new()
	var w0 := wq + bas * Vector3(-3.6, 0, 0)
	var w1 := wq + bas * Vector3(3.6, 0, 0)
	_yikik(wag, Vector2(w0.x, w0.z), Vector2(w1.x, w1.z), 0.7, [Vector2(0, 2.3), Vector2(1.0, 2.9), Vector2(3.0, 3.5), Vector2(4.2, 1.9), Vector2(7.3, 0.7)], int(absf(mid.x) * 5.0))
	_ag_koy(wag, "YikikDuvar", 700.0, _yikik_mat())
	for k in 4:
		var hh: float = [2.8, 3.4, 1.6, 0.9][k]
		var q := wq + bas * Vector3(-2.7 + k * 1.8, 0, 0)
		q.y = _y(q.x, q.z) - 0.05 + hh * 0.5 - 0.4               # 0,8 m temel (yamaçta altı boş kalmasın)
		rng.randf()
		d.solid(Vector3(1.7, hh + 0.8, 0.7), q, yaw)
	var mq := wq + bas * Vector3(2.5, 0, 1.0)
	mq.y = _y(mq.x, mq.z) - 0.05
	d.rubble(mq)
	return R * 2.0


## Ağaç kümesi (sığmayan arsa boş kalmasın): 3–5 meyve ağacı ve bir ot yığını
func _agac_kumesi(c: Vector3) -> float:
	var h := rng.randf_range(7.0, 10.0)
	if not _rect_ok(c, 8.0, h):
		return 3.0
	for k in rng.randi_range(3, 5):
		var q := Vector3(c.x + rng.randf_range(-3.5, 3.5), 0, c.z - rng.randf_range(1.0, h - 1.0))
		q.y = _y(q.x, q.z)
		var s := rng.randf_range(0.8, 1.2)
		d.cyl(0.12 * s, 1.6 * s, q + Vector3(0, 0.8 * s, 0), Color("5a4028"), Vector3.ZERO, 5)
		d.ball(1.3 * s, q + Vector3(0, 2.3 * s, 0), Color("4a6a30").lightened(rng.randf() * 0.12), Vector3(1, 0.8, 1), 7)
		d.solid(Vector3(0.3, 1.6, 0.3), q + Vector3(0, 0.8, 0))
	var hp := c + Vector3(rng.randf_range(-2.0, 2.0), 0, -h * 0.5)
	hp.y = _y(hp.x, hp.z)
	d.hay(hp)
	return h


# ---------------------------------------------------------------- sur üstü: okçular, kızgın yağ, ayrıntılar

static var WALK_Y := 8.0            # dış surun yürüyüş yolu (LandWalls.OUTER_H; G23 yeni kalemde 8,5)
static var WALK_Z := 14.9
## G23: eski dünyanın surları yeni kalemle (SiegeField.yeni_kalem): sur işleri yeni yüzlere oturur. Dış sur yolu +2,6 m
## (z 14,9 → 17,5), dış surun peribolos yüzüne yaslananlar +2,2 m (iç yüz 14 → 16,2), barikat +2,5 m (sur ortası 15 → 17,5).
## Kutu surda hepsi 0 (davranış aynı).
static var DZW := 0.0
static var DZP := 0.0
static var DZB := 0.0
static var YK := false


## Dış sur boyunca bir yer sur işine uygun mu: kapıların, dış kulelerin, barikatın, bölüm alanlarının dışında
func _wall_ok(x: float, half: float) -> bool:
	if x < maxf(World1453.WALL_N_X, f.wall_x_min) + 12.0 or x > SiegeField.EXT - 20.0:
		return false
	if absf(x) < 56.0 and not f.fill_center:
		return false
	for g: float in World1453.LAND_GATES:
		if absf(x - g) < SiegeField.GATE_HW + 6.0 + half:
			return false
	if YK:
		# yeni kalemin dış kuleleri ve tepe basamakları, kapı, merdiven sahanlığı, Lykos açıklığı
		if not SiegeField.EskiSur.dis_yol_bos(x, half + 1.1):
			return false
	var t0 := 51.5 if f.fill_center else 106.5
	var ax := absf(x)
	var t := t0
	while t < SiegeField.EXT and not YK:
		if absf(ax - t) < 3.6 + half:
			return false
		t += 55.0
	if x > STOCKADE.x - 3.0 - half and x < STOCKADE.y + 3.0 + half and stockade_on(f):
		return false
	for o: float in oil_xs:
		if absf(x - o) < 17.0 + half:
			return false
	for z: float in [WALK_Z, 9.0]:
		if not f._free(x, z, half + 1.0, true):
			return false
	return true


## Surun yürüyüş yolunda iç kenara dizili ayrıntılar: ok demetleri, atılacak taş yığınları, su kovası; iki sur arasında
## (peribolos) dış sura dayalı yedek merdivenler ve toprak çuvalları. Kuşatmadan önce de yerinde (hazırlık).
func _wall_details() -> void:
	var x := maxf(World1453.WALL_N_X, f.wall_x_min) + 14.0
	while x < SiegeField.EXT - 20.0:
		var w := busy(x)
		if rng.randf() < 0.25 + 0.6 * w and _wall_ok(x, 0.8):
			var p := Vector3(x, WALK_Y, 14.25 + DZW)
			match rng.randi() % 3:
				0:
					# Ok demeti: iple bağlı, ucu yukarı, merdivene yaslı değil iç kenarda dik
					for k in 9:
						var a := k * TAU / 9.0
						d.cyl(0.008, 0.82, p + Vector3(cos(a) * 0.06, 0.41, sin(a) * 0.06), Color("8a6a40"), Vector3(sin(a) * 4.0, 0, cos(a) * 4.0), 3)
						d.box(Vector3(0.05, 0.06, 0.012), p + Vector3(cos(a) * 0.07, 0.8, sin(a) * 0.07), Color("e8e0d0"))
					d.cyl(0.07, 0.04, p + Vector3(0, 0.3, 0), Color("6a5236"), Vector3.ZERO, 8)
				1:
					for k in 6:
						d.ball(rng.randf_range(0.12, 0.2), p + Vector3(rng.randf_range(-0.3, 0.3), 0.1 + (k / 4) * 0.14, rng.randf_range(-0.15, 0.15)),
							Color("8a8278").darkened(rng.randf() * 0.2), Vector3(1, 0.8, 1), 6)
				2:
					d.cyl(0.17, 0.32, p + Vector3(0, 0.16, 0), Color("6b4a2e"), Vector3.ZERO, 10, 0.85)
					d.cyl(0.155, 0.02, p + Vector3(0, 0.3, 0), Color("4a6a78"), Vector3.ZERO, 10)
		# İki sur arasında: dış surun iç yüzüne dayalı yedek merdiven ya da toprak çuvalı yığını
		if rng.randf() < 0.18 + 0.4 * w and _wall_ok(x + 3.0, 1.2):
			var q := Vector3(x + 3.0, SiegeField.city_surf(x + 3.0, 13.0 + DZP), 13.0 + DZP)
			if rng.randf() < 0.5:
				for sx: float in [-0.25, 0.25]:
					d.box(Vector3(0.07, 5.2, 0.07), q + Vector3(sx, 2.5, 0.35), Color("7a5634"), Vector3(-14, 0, 0))
				for k in 12:
					d.box(Vector3(0.5, 0.05, 0.05), q + Vector3(0, 0.3 + k * 0.4, 0.08 + k * 0.1), Color("6a4a2c"), Vector3(-14, 0, 0))
				d.solid(Vector3(0.7, 5.0, 0.4), q + Vector3(0, 2.5, 0.5))
			else:
				for k in 5:
					d.ball(0.32, q + Vector3(-0.6 + (k % 3) * 0.6, 0.2 + (k / 3) * 0.32, 0), Color("8a7a58"), Vector3(1.3, 0.6, 0.9), 8)
				d.solid(Vector3(1.9, 0.7, 0.8), q + Vector3(0, 0.35, 0))
		x += rng.randf_range(7.0, 14.0) if w > 0.4 else rng.randf_range(14.0, 26.0)


## Kızgın yağ: dış surun yolunda ocak üstünde devrilen kazan (başında karıştıran ve kolu tutan), iki sur arasında
## büyük kazanda yağın ısıtıldığı ocak (yağ küpleri, odun, ateşi besleyen, kepçeyle küpe dolduran), ikisini bağlayan
## dış surun iç yüzüne yaslı taş rampa ve küpü omzunda yukarı taşıyan. Lykos'ta ve kapıların yanında.
func _oil_posts() -> void:
	var cands: Array = [LYKOS_X - 42.0, LYKOS_X + 34.0, LYKOS_X + 82.0, LYKOS_X - 95.0]
	for g: float in World1453.LAND_GATES:
		cands.append(g - 30.0)
		cands.append(g + 30.0)
	var done: Array = []
	for cx: float in cands:
		var x0 := cx + rng.randf_range(-4.0, 4.0)
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		var ok := false
		for tries in 6:
			# Kazan, rampa ve ısıtma ocağı bir arada sığmalı (rampa 15 m)
			if _wall_ok(x0, 1.5) and _wall_ok(x0 + dir * 8.5, 7.0) and _wall_ok(x0 - dir * 3.0, 2.0):
				ok = true
				break
			x0 += rng.randf_range(-9.0, 9.0)
			dir = -dir
		if not ok:
			continue
		done.append(x0)
		_oil_post(x0, dir)
		oil_xs.append(x0)


func _oil_post(x0: float, dir: float) -> void:
	# --- Surun yolunda kazan (canlı düğüm: RearLife devirir)
	var c := Node3D.new()
	c.name = "OilCauldron"
	c.set_meta("no_walk", true)
	c.position = Vector3(x0, WALK_Y, 15.2 + DZW)
	f.add_child(c)
	MUTFAK.sur_ocagi(c, 0.5)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.6, 0)
	light.light_color = Color("ff8a3a")
	light.light_energy = 1.2
	light.omni_range = 5.0
	c.add_child(light)
	for sx: float in [-0.62, 0.62]:
		Props.cyl(c, 0.035, 1.25, Vector3(sx, 0.62, 0.3), Color("3a3a40"), Vector3.ZERO, 5)
	Props.cyl(c, 0.03, 1.32, Vector3(0, 1.2, 0.3), Color("3a3a40"), Vector3(0, 0, 90), 5)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 1.15, 0.3)
	c.add_child(pivot)
	var pot := Node3D.new()
	pot.position = Vector3(0, -0.36, -0.3)
	pivot.add_child(pot)
	MUTFAK.yag_kazani(pot, 0.8)
	Vfx.steam(c, Vector3(0, 1.45, 0))
	oil_nodes.append({"node": c, "pivot": pivot})
	var cauldron := oil_nodes.size() - 1
	# Ocak ve kazan katı (yolda içinden yürünmesin)
	Props.solid(c, Vector3(1.2, 1.5, 0.9), Vector3(0, 0.75, 0.05), Color(0, 0, 0, 0)).visible = false
	# Kazanın ve rampanın üst ucunun yerinde duran savunanlar oradan çekilir
	_clear_wall(x0, 2.6)
	_clear_wall(x0 + dir * 14.2, 2.5 if YK else 1.8)
	# Başında: karıştıran (yakında kepçeyle karıştırır) ve devirme kolunu tutan
	var stir := _man(Vector3(x0 - 1.05, WALK_Y, 14.85 + DZW), PI * 0.5 - 0.2, "stir", "", true)
	men.append(stir)
	var lever := _man(Vector3(x0 + 0.15, WALK_Y, 14.35 + DZW), 0.0, "", "", true)
	(lever[1] as Dictionary)["role"] = "oil_lever"
	(lever[1] as Dictionary)["cauldron"] = cauldron
	men.append(lever)
	# --- İki sur arasında ısıtma ocağı
	var h := Vector3(x0 - dir * 3.0, 0, 8.6 + DZP)
	h.y = SiegeField.city_surf(h.x, h.z)
	for k in 10:
		var a := TAU * k / 10.0
		d.ball(0.2, h + Vector3(cos(a) * 0.85, 0.1, sin(a) * 0.85), Color("6a6460").darkened(rng.randf() * 0.2), Vector3(1, 0.7, 1), 6)
	for k in 4:
		d.cyl(0.08, 1.1, h + Vector3(0, 0.14, 0), Color("4a3020"), Vector3(90, k * 45, 0), 6)
	d.cyl(0.6, 0.05, h + Vector3(0, 0.03, 0), Color("2a2420"), Vector3.ZERO, 10)
	for k in 3:
		var a2 := k * TAU / 3.0
		d.box(Vector3(0.07, 1.9, 0.07), h + Vector3(cos(a2) * 0.75, 0.9, sin(a2) * 0.75), Color("2a2a2e"), Vector3(sin(a2) * -14, 0, cos(a2) * 14))
	d.cyl(0.62, 0.72, h + Vector3(0, 0.95, 0), Color("2a2826"), Vector3.ZERO, 12, 0.85)
	d.cyl(0.6, 0.02, h + Vector3(0, 1.31, 0), Color("b07a2a"), Vector3.ZERO, 12)
	d.solid(Vector3(1.8, 1.4, 1.8), h + Vector3(0, 0.7, 0))
	night.glow(Vector3(0.7, 0.5, 0.7), h + Vector3(0, 0.3, 0), Color("ffa030"))
	var fire := Vfx.fire(f, h + Vector3(0, 0.12, 0), 0.55)
	fire.name = "OilFire"
	fire.set_meta("no_walk", true)
	Vfx.steam(f, h + Vector3(0, 1.6, 0))
	# Yağ küpleri (dolu, ağzı bezle bağlı), odun yığını
	for k in 5:
		var q := h + Vector3(-dir * (2.2 + (k % 3) * 0.55), 0, 1.6 + (k / 3) * 0.6)
		d.cyl(0.24, 0.62, q + Vector3(0, 0.31, 0), Color("a86a3a").darkened(rng.randf() * 0.15), Vector3.ZERO, 10, 0.55)
		d.cyl(0.13, 0.08, q + Vector3(0, 0.66, 0), Color("d8cfb8"), Vector3.ZERO, 8)
	d.solid(Vector3(1.8, 0.7, 1.4), h + Vector3(-dir * 2.75, 0.35, 1.9))
	d.firewood(h + Vector3(dir * 1.8, 0, -1.4))
	men.append(_man(h + Vector3(0.95, 0, 0.55), atan2(-0.95, -0.55), "stir"))
	var feeder := _man(h + Vector3(-0.6, 0, -1.2), atan2(0.6, 1.2), "lean_down")
	men.append(feeder)
	# --- Rampa: dış surun iç yüzüne yaslı, ısıtma ocağının yanından yürüyüş yoluna (taş basamaklı)
	var zr := 13.35 + DZP
	var a := Vector3(x0 + dir * 1.8, SiegeField.city_surf(x0 + dir * 1.8, zr), zr)
	# yeni kalemde dış surun peribolos yanında korkuluk var: rampa korkuluğun tepesine çıkar (oradan sur yoluna inilir)
	# (dişlerin de üstüne: 1,8 m; korkuluğun üstündeki taş eşik dişleri içine alır)
	var b := Vector3(x0 + dir * 14.6, WALK_Y + (ESIK if YK else 0.0), zr)
	# Yürünen yüzey (eğik, katı) görünmez; görünen: dış surun iç yüzüne yaslı dolu taş merdiven (her basamak yere kadar
	# örülü, kenarında koyu harç çizgisi) ve tepede küçük sahanlık
	var r := Props.ramp(f, a, b, 1.3, Color.WHITE)
	(r.get_child(0) as Node3D).visible = false
	var steps := int(a.distance_to(Vector3(b.x, a.y, b.z)) / 0.4)
	var rise := (b.y - a.y) / float(steps)
	var run := (b.x - a.x) / float(steps)
	var sc := SiegeField.STONE.darkened(0.22)
	for k in steps:
		var top := a.y + rise * (k + 1)
		var q := Vector3(a.x + run * (k + 0.5), (a.y + top) * 0.5 - 0.02, zr)
		d.box(Vector3(absf(run) + 0.01, top - a.y + 0.04, 1.3), q, sc.darkened(0.06 if k % 2 == 0 else 0.0))
		d.box(Vector3(absf(run) * 0.35, 0.03, 1.32), Vector3(a.x + run * (k + 0.85), top + 0.005, zr), sc.darkened(0.35))
	d.box(Vector3(1.4, 0.3, 1.3), Vector3(b.x + run * 2.0, b.y - 0.15, zr), sc)
	if YK:
		_oil_esik(b, dir, sc)
	# Korkuluksuz dış kenarda (iki sur arası tarafı) dikili birkaç kazık ve ip: düşülmesin
	for k in 5:
		var t := (k + 0.5) / 5.0
		var q2 := a.lerp(b, t)
		d.cyl(0.04, 1.0, q2 + Vector3(0, 0.5, -0.6), Color("5a3a22"), Vector3.ZERO, 4)
	d.cyl(0.012, a.distance_to(b), (a + b) * 0.5 + Vector3(0, 0.95, -0.6), Color("8a7a5a"), Vector3(0, 0, -rad_to_deg(atan2(b.y - a.y, b.x - a.x)) + 90.0), 3)
	# Taşıyan: küpü ocaktan alır, rampadan çıkar, kazana boşaltır, döner (uzakta: küpün yanında bekleyen figür)
	var pick := h + Vector3(-dir * 1.6, 0, 1.0)
	# Rampanın başından önce sur yoluna geçilir, sonra yol boyunca kazana (çapraz gidince rampanın üstünden havaya çıkıyordu)
	var path := [pick, a + Vector3(-dir * 0.6, 0, -0.2), a, b]
	if YK:
		path.append(Vector3(b.x, b.y, WALK_Z - 0.5))
		path.append(Vector3(b.x - dir * ESIK_BOY, WALK_Y, WALK_Z - 0.5))
	else:
		path.append(Vector3(b.x, WALK_Y, WALK_Z - 0.6))
	path.append(Vector3(x0 + dir * 1.3, WALK_Y, WALK_Z - 0.6))
	var car := _man(pick, PI, "", "")
	(car[1] as Dictionary)["role"] = "oil_carrier"
	(car[1] as Dictionary)["path"] = path
	(car[1] as Dictionary)["cauldron"] = cauldron
	men.append(car)
	_claim(Vector3(x0, 0, 8.0 + DZP), 4.0)


const ESIK := 1.8                # eşiğin sur yolundan yüksekliği (korkuluk 1,2 + diş 0,6)
const ESIK_BOY := 2.1            # eşikten yola inen basamakların boyu


## Yeni sur kaleminde rampanın başı: dış surun arka korkuluğunu aşan taş eşik (z 16,2–17,3) ve sur yoluna inen altı
## basamak (kazana doğru, −dir). Basamaklar yolun arka yarısında; yanından 0,95 m geçilir.
func _oil_esik(b: Vector3, dir: float, sc: Color) -> void:
	var z0 := 16.0
	var z1 := 17.3
	var zc := (z0 + z1) * 0.5
	d.box(Vector3(1.5, ESIK + 0.02, z1 - z0), Vector3(b.x + dir * 0.75, WALK_Y + ESIK * 0.5 - 0.01, zc), sc.lightened(0.04))
	d.solid(Vector3(1.5, ESIK, z1 - z0), Vector3(b.x + dir * 0.75, WALK_Y + ESIK * 0.5, zc))
	var n := 6
	var kos := ESIK_BOY / n
	for k in n:
		var top := ESIK * (1.0 - float(k + 1) / (n + 1))
		d.box(Vector3(kos + 0.01, top, 0.65), Vector3(b.x - dir * (k + 0.5) * kos, WALK_Y + top * 0.5, z1 - 0.325), sc.darkened(0.05 if k % 2 == 0 else 0.0))
	var r := Props.ramp(f, Vector3(b.x - dir * ESIK_BOY, WALK_Y, z1 - 0.325), Vector3(b.x, WALK_Y + ESIK, z1 - 0.325), 0.65, Color.WHITE)
	(r.get_child(0) as Node3D).visible = false


## Dış surun yolunda x'in r yakınındaki figürleri (savunan ve okçu) kalıcı olarak kaldırır
func _clear_wall(x: float, r: float) -> void:
	for i in f.wall_watch.size():
		var xf: Transform3D = f.wall_watch[i][0]
		if xf.origin.y > 5.0 and xf.origin.z > 10.0 and absf(xf.origin.x - x) < r:
			_gone["w%d" % i] = true
			for ref: Array in f.wall_watch[i][2]:
				var mmi := ref[0] as MultiMeshInstance3D
				var hid: Dictionary = mmi.get_meta("hidden", {})
				hid[int(ref[1])] = true
				mmi.set_meta("hidden", hid)
				mmi.multimesh.set_instance_transform(int(ref[1]), RearLife.HIDDEN)
	if f.wall_crew:
		for i in f.wall_archers.size():
			var xf: Transform3D = f.wall_archers[i][0]
			if absf(xf.origin.x - x) < r:
				_gone["a%d" % i] = true
				f.wall_crew.suppress(int(f.wall_archers[i][1]), true)


## Sur üstündeki savunanlar ve okçular da yakında canlansın
func _wall_spots(hot: bool) -> void:
	if hot and f.wall_crew:
		for ai in f.wall_archers.size():
			var a: Array = f.wall_archers[ai]
			if _gone.has("a%d" % ai):
				continue
			spots.append({"xf": a[0], "spec": {"side": "B", "coat": a[2], "arm": "bow"}, "do": "wall_archer", "crew": int(a[1]), "pc": f.wall_crew})
	for wi in f.wall_watch.size():
		if _gone.has("w%d" % wi):
			continue
		var wv: Array = f.wall_watch[wi]
		var xf: Transform3D = wv[0]
		var spec: Dictionary = wv[1]
		spots.append({"xf": xf, "spec": spec, "do": "wall_bow" if str(spec["arm"]) == "bow" and hot else "wall_watch", "still": wv[2], "hot": hot})


# ---------------------------------------------------------------- Lykos barikatı

## Dış surun gedikteki kesimi (STOCKADE) top atışlarıyla yıkıldı; Giustiniani'nin adamları yerine toprak dolu
## fıçılar, kazıklar, dal örgüsü ve molozdan bir barikat çekti (Barbaro, Kritovulos). SiegeField dış suru burada keser.
func _stockade() -> void:
	var a := STOCKADE.x
	var b := STOCKADE.y
	var mid := (a + b) * 0.5
	var len := b - a
	var earth := Color("6a5438")
	# Moloz yamacı (iki yüze taşar) ve toprak gövde
	for k in 26:
		var x := rng.randf_range(a - 1.0, b + 1.0)
		d.ball(rng.randf_range(0.6, 1.3), Vector3(x, rng.randf_range(0.0, 0.8), rng.randf_range(16.8, 19.0) + DZB), SiegeField.STONE.darkened(rng.randf_range(0.3, 0.55)), Vector3(1.3, 0.6, 1.0), 6)
	d.box(Vector3(len, 4.2, 3.4), Vector3(mid, 2.1, 15.0 + DZB), earth)
	d.solid(Vector3(len, 6.0, 3.4), Vector3(mid, 3.0, 15.0 + DZB))
	# Üstte toprak dolu fıçılar ve dal örgüsü sepetler, önünde sivri kazıklar
	var x := a + 0.6
	while x < b - 0.4:
		d.cyl(0.42, 1.04, Vector3(x, 4.72, 15.9 + DZB), Color("6b4a2e").darkened(rng.randf() * 0.2), Vector3.ZERO, 10)      # fıçı ağı (h<=1,05)
		d.cyl(0.36, 0.08, Vector3(x, 5.25, 15.9 + DZB), earth.darkened(0.2), Vector3.ZERO, 10)
		d.cyl(0.36, 0.9, Vector3(x + 0.45, 4.65, 14.6 + DZB), Color("66502f"), Vector3.ZERO, 8)
		x += 0.95
	x = a + 0.3
	while x < b:
		d.cyl(0.07, 2.4, Vector3(x, 4.9, 16.9 + DZB), Color("7a5634"), Vector3(-25, 0, 0), 4, 0.1)
		d.cyl(0.07, 2.0, Vector3(x + 0.2, 1.0, 19.0 + DZB), Color("7a5634"), Vector3(-35, 0, 0), 4, 0.1)
		x += 0.6
	# Dikme direkler ve çapraz kalaslar (barikatın iskeleti)
	x = a + 0.2
	while x < b:
		d.box(Vector3(0.24, 6.6, 0.24), Vector3(x, 3.3, 16.5 + DZB), Color("5a3a22"))
		x += 2.4
	d.box(Vector3(len, 0.22, 0.2), Vector3(mid, 5.6, 16.55 + DZB), Color("6a4a2c"))
	_genoese(Vector3(mid + 2.0, 5.3, 15.0 + DZB), 1.3)      # toprak gövdenin üstü y 4,2: direk 1,1 m havada duruyordu
	# Barikatın arkasında (peribolos) Giustiniani'nin bölüğü
	for k in 7:
		men.append(_man(Vector3(a + 1.5 + k * 2.4, 0, 12.0 + DZB + rng.randf_range(-0.6, 0.6)), 0.0, "", ["spear_shield", "spear", "bow"][k % 3]))

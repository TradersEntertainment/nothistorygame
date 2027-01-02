class_name Camp
extends Node3D
## Bölüm 4a: Osmanlı ordugâhı, 22 Nisan 1453 gecesi (GDD §9.3).
## Kazıklı çitle çevrili esir alanı: esir çadırı, kapanmış pazar tezgâhları, siper
## olacak sandık ve fıçılar. Tek çıkış, meşaleli nöbet noktası (Hasan ile Hüseyin).
## Çitin dışında ordugâh: çadırlar, kamp ateşleri, "OTAĞ" tabelası, ufukta surlar.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const PEN_X := 10.0
const PEN_Z0 := -12.0
const GATE_Z := 6.0
const GATE_HALF := 1.3
const ESCAPE_Z := 9.5

const TENT_SPAWN := Vector3(-4.0, 0.0, -5.6)
const MARKET_SPAWN := Vector3(6.2, 0.0, -2.0)
const HASAN_POS := Vector3(-1.0, 0.0, GATE_Z + 0.7)
const HUSEYIN_POS := Vector3(1.0, 0.0, GATE_Z + 0.7)

## Arazi ızgarası: 4 m aralık. İki yanda ±130 m: uzak çadırların ve ateşlerin de altı dolu (±90'da bitiyordu)
const AX := 130.0
const AZ0 := -90.0 - 10.0 * 230.0 / 58.0
const AZ1 := 140.0 + 3.0 * 230.0 / 58.0
const ANX := 65
const ANZ := 71

var _arazi_n: FastNoiseLite
var hasan: Soldier
var huseyin: Soldier
var lights: Array = []
var _t := 0.0


func _ready() -> void:
	GModel.on_yukle(["asker_cadiri2", "cadir_koni", "cadir_subay", "ordugah_cadir_buyuk", "sancak2", "saman_yigini2", "ordugah_odun_yigini"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	Audio.voice_space("outdoor")
	Night.environment(self, 0.014)
	_build_ground()
	_build_pen()
	_build_market()
	_build_gate()
	_build_camp()


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func _hf(x: float, z: float) -> float:
	if _arazi_n == null:
		_arazi_n = FastNoiseLite.new()
		_arazi_n.seed = 4
		_arazi_n.frequency = 0.03
	return _arazi_n.get_noise_2d(x, z) * clampf((Vector2(x, z).length() - 18.0) / 30.0, 0.0, 1.0) * 4.0


## (x, z)'de görünen zemin
func _yuz(x: float, z: float) -> float:
	return LowPoly.surface_y(x, z, -AX, AX, AZ0, AZ1, ANX, ANZ, _hf)


## r yarıçaplı çevrede zeminin en alçak ve en yüksek yeri
func _yayla(p: Vector3, r: float) -> Vector2:
	var s := LowPoly.seat(p.x, p.z, r * 0.75, r * 0.75, _yuz)
	return Vector2(s.x + 0.35, s.y)


## Çadır yamaca kazıklanır: eğimin dörtte üçü kadar yatar, eteğinin en alçak yeri zemine değer (hepsi y = 0'daydı)
func _cadir_oturt(t: Node3D, p: Vector3, r: float, yaw: float) -> void:
	var s := r * 0.9
	var n := Vector3(_yuz(p.x - s, p.z) - _yuz(p.x + s, p.z), 2.0 * s, _yuz(p.x, p.z - s) - _yuz(p.x, p.z + s)).normalized()
	n = Vector3.UP.lerp(n, 0.75).normalized()
	var y := _yuz(p.x, p.z)
	var alcak := 0.0
	for k in 8:
		var o := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0)) * s
		alcak = minf(alcak, _yuz(p.x + o.x, p.z + o.z) - y + (n.x * o.x + n.z * o.z) / n.y)
	t.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw), Vector3(p.x, y + alcak - 0.03, p.z))


func _build_ground() -> void:
	_hf(0.0, 0.0)
	var noise := _arazi_n
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		if absf(x) < PEN_X and z > PEN_Z0 and z < GATE_Z + 14.0:
			return Color("4a3a2a").lerp(Color("3a3024"), noise.get_noise_2d(x * 4.0, z * 4.0) * 0.5 + 0.5)
		return Color("26331f").lerp(Color("34402a"), noise.get_noise_2d(x * 3.0, z * 3.0) * 0.5 + 0.5)
	load("res://scripts/level/zemin.gd").yore("ordugah", self)      # ZEMİN: yöre paleti
	# Arazi kurulurken katı: tepede de çukurda da görünen yüzeye basılır
	var arazi := LowPoly.terrain(-AX, AX, AZ0, AZ1, ANX, ANZ, _hf, cf)
	add_child(arazi)
	LowPoly.solid(arazi)
	_ground_wear()
	# Ortadaki düz alanın altı dolu kalsın (bütün ordugâhı kaplıyordu: çukurların üstünde havada yürünüyordu)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(22, 1, 22)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	floor_body.add_child(shape)
	add_child(floor_body)


## Gece ordugâhının zemini (Nature.ground_detail, her tür tek çoklu ağ, çarpışmasız): esir alanında ve kapı
## önünde çiğnenmiş çamur, ayak izleri (çadırdan kapıya), saman (çadır ve saman yığını çevresi), ateş diplerinde kül ve
## kömür; çitin dışında at izleri, ot öbekleri ve taş. Eskiden tek renk koyu düz levhaydı.
func _ground_wear() -> void:
	var sy := _yuz
	var pen := Rect2(-PEN_X + 0.3, PEN_Z0 + 0.3, PEN_X * 2.0 - 0.6, GATE_Z - PEN_Z0 + 13.0)
	var in_pen := func(x: float, z: float) -> bool: return absf(x) < PEN_X - 0.3 and z > PEN_Z0 + 0.3 and z < GATE_Z - 0.3
	var near_gate := func(x: float, z: float) -> bool: return absf(x) < 4.0 and z > GATE_Z - 4.0 and z < GATE_Z + 18.0
	var fires: Array = [Vector3(-6.0, 0, -1.0), Vector3(0, 0, GATE_Z + 2.2)]
	var ring := func(x: float, z: float, r0: float, r1: float) -> bool:
		for f: Vector3 in fires:
			var d := Vector2(x - f.x, z - f.z).length()
			if d > r0 and d < r1:
				return true
		return false
	Nature.ground_detail(self, pen, "camp_mud", 0.12, 4401, sy, func(x: float, z: float) -> bool: return in_pen.call(x, z) or near_gate.call(x, z))
	# Ayak izleri: çadırdan kapıya giden patika ve kapının önü (nöbet yeri)
	var lane := func(x: float, z: float) -> bool:
		var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(TENT_SPAWN.x, TENT_SPAWN.z), Vector2(0, GATE_Z + 6.0))
		return q.distance_to(Vector2(x, z)) < 1.4 or bool(near_gate.call(x, z))
	Nature.ground_detail(self, pen, "footprint", 0.35, 4402, sy, lane)
	Nature.ground_detail(self, Rect2(-9.0, -11.0, 7.0, 6.0), "straw", 0.7, 4403, sy, in_pen)
	# Gece de seçilsin: alanın her yerine dağılmış saman çöpü ve çakıl (koyu çamur gece zeminde pek okunmuyor)
	Nature.ground_detail(self, pen, "straw", 0.16, 4410, sy, in_pen)
	Nature.ground_detail(self, pen, "pebble", 0.18, 4411, sy, func(x: float, z: float) -> bool: return in_pen.call(x, z) or near_gate.call(x, z))
	Nature.ground_detail(self, pen, "ash", 1.2, 4404, sy, func(x: float, z: float) -> bool: return ring.call(x, z, 0.5, 1.15))
	Nature.ground_detail(self, pen, "coal", 3.0, 4405, sy, func(x: float, z: float) -> bool: return ring.call(x, z, 0.5, 0.95))
	# Çitin dışı: at izleri ve çiğnenmiş toprak (ateşlerin ve atların çevresi), ot öbekleri, taş
	var outside := func(x: float, z: float) -> bool: return not (absf(x) < PEN_X + 0.5 and z > PEN_Z0 - 0.5 and z < GATE_Z + 0.5)
	var ground_out := Rect2(-34.0, -26.0, 68.0, 76.0)
	Nature.ground_detail(self, ground_out, "camp_mud", 0.035, 4406, sy, outside)
	Nature.ground_detail(self, ground_out, "hoofprint", 0.05, 4407, sy, outside)
	Nature.ground_detail(self, ground_out, "grass", 0.25, 4408, sy, func(x: float, z: float) -> bool:
		return bool(outside.call(x, z)) and not near_gate.call(x, z) and Vector2(x, z).length() > 14.0)
	Nature.ground_detail(self, ground_out, "stone", 0.02, 4409, sy, outside)


func _stake_line(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.42)
	var yeni := Mutfak.acik()
	if yeni:      # ASCI 44: düz silindir ve koni yerine baltayla yontulmuş kazıklar, içeriden iki sıra bağ sırığı
		var kz: Array = []
		var yn := (b - a).normalized()
		var ic := Vector3(-yn.z, 0, yn.x) * (1.0 if Vector3(-yn.z, 0, yn.x).dot(-(a + b)) > 0.0 else -1.0)
		# Oylama 2 ("aynı boyda, aynı eğimde dizi"): boy 2,0–2,75, eğim ve kalınlık her birinde ayrı, sıra hafif eğri; dibinde kazılıp
		# geri tepilmiş toprak ve taş
		var rn := RandomNumberGenerator.new()
		rn.seed = int(a.x * 13.0 + a.z * 5.0 + b.x * 3.0) + 77
		var ts: Array = []
		var tr: Array = []
		for i in n + 1:
			var uc := i == 0 or i == n
			var p := a.lerp(b, float(i) / maxf(1.0, n)) + (Vector3.ZERO if uc else ic * rn.randf_range(-0.05, 0.05) + yn * rn.randf_range(-0.04, 0.04))
			var h := rn.randf_range(2.3, 2.45) if uc else (rn.randf_range(2.0, 2.2) if rn.randf() < 0.25 else rn.randf_range(2.25, 2.75))
			var eg := (0.03 if uc else 0.11) * h * 0.5
			kz.append([p + Vector3(0, -0.2, 0), p + yn * rn.randf_range(-eg, eg) + ic * rn.randf_range(-eg, eg * 0.6) + Vector3(0, h, 0), rn.randf_range(0.115, 0.185), rn.randf_range(0.2, 0.46)])
			for k in rn.randi_range(2, 4):
				var u := rn.randf_range(0.1, 0.34)
				ts.append(Transform3D(Basis.from_euler(Vector3(rn.randf() * 0.6, rn.randf() * TAU, 0)) * Basis.from_scale(Vector3(u * 1.4, u * 0.5, u)),
					p + yn * rn.randf_range(-0.24, 0.24) + ic * (0.17 if rn.randf() < 0.5 else -0.17) * rn.randf_range(0.8, 1.5) + Vector3(0, 0.012, 0)))
				tr.append(Color("6b5138").darkened(rn.randf_range(0.0, 0.3)) if rn.randf() < 0.72 else Color("8a8274").darkened(rn.randf_range(0.0, 0.3)))
		Scenery.scatter(self, Nature.rock(1), ts, tr, Nature.rock_material())
		for h: float in [0.72, 1.78]:
			for s in maxi(1, roundi(a.distance_to(b) / 4.5)):
				var k := float(maxi(1, roundi(a.distance_to(b) / 4.5)))
				kz.append([a.lerp(b, s / k) + ic * 0.17 - yn * (0.12 if s > 0 else 0.0) + Vector3(0, h + 0.05 * sin(s * 2.0), 0),
					a.lerp(b, (s + 1) / k) + ic * 0.17 + Vector3(0, h - 0.04, 0), 0.05])
		Mutfak.direkler(self, kz, Color("6e5238"), int(a.x * 7.0 + b.z * 3.0) + 41)
	for i in (0 if yeni else n + 1):
		var p := a.lerp(b, float(i) / maxf(1.0, n))
		var h := 2.4 + sin(i * 1.7) * 0.15
		Props.cyl(self, 0.16, h, p + Vector3(0, h / 2, 0), Color("5a4028"), Vector3(0, 0, sin(i * 2.3) * 2.0), 6)
		Props.cyl(self, 0.16, 0.3, p + Vector3(0, h + 0.15, 0), Color("6a4c30"), Vector3.ZERO, 6, 0.0)
	# Çarpışma: tek uzun kutu
	var mid := (a + b) / 2.0
	var len := a.distance_to(b)
	var body := StaticBody3D.new()
	body.position = mid + Vector3(0, 1.3, 0)
	body.rotation.y = atan2(b.x - a.x, b.z - a.z)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.35, 2.6, len)
	shape.shape = bs
	body.add_child(shape)
	add_child(body)


func _build_pen() -> void:
	_stake_line(Vector3(-PEN_X, 0, PEN_Z0), Vector3(PEN_X, 0, PEN_Z0))
	_stake_line(Vector3(-PEN_X, 0, PEN_Z0), Vector3(-PEN_X, 0, GATE_Z))
	_stake_line(Vector3(PEN_X, 0, PEN_Z0), Vector3(PEN_X, 0, GATE_Z))
	_stake_line(Vector3(-PEN_X, 0, GATE_Z), Vector3(-GATE_HALF, 0, GATE_Z))
	_stake_line(Vector3(GATE_HALF, 0, GATE_Z), Vector3(PEN_X, 0, GATE_Z))
	# Esir çadırı (üstünde "Frenk casusu" yazılı bir tahta)
	var t := Night.tent(self, TENT_SPAWN + Vector3(0, 0, -2.4), 2.0, Color("b8ad94"), Color("4a4038"))
	t.rotation.y = 0.0
	var yeni := Mutfak.acik() and EsyaModel.var_mi("esya_fici")
	if yeni:
		Mutfak.esya(self, "esya_kalas", TENT_SPAWN + Vector3(0, 1.6, -0.35), Vector3(1.36, 0.3, 0.045), 0.0, {"ana": "", "ton": Color(1.3, 1.2, 1.05)})
		for s: float in [-1.0, 1.0]:
			Stage.rope(self, TENT_SPAWN + Vector3(s * 0.56, 1.86, -0.35), TENT_SPAWN + Vector3(s * 0.04, 2.72, -2.36), 0.03, 0.012, Color("a08256"))
		GModel.koy(self, "ordugah_kilim_yatak", TENT_SPAWN + Vector3(-0.35, 0, -1.5), 90.0, {"ayak": Vector2(0.9, 1.8), "kat": "kumas"})
	else:
		Props.box(self, Vector3(1.3, 0.35, 0.05), TENT_SPAWN + Vector3(0, 1.75, -0.35), Color("8a6a44"))
	if not yeni or load("res://scripts/level/el_yazi.gd").yaz(self, "FRENK CASUSU", TENT_SPAWN + Vector3(0, 1.75, -0.318), 1.16, 0.17, Color("f3e4bd")) == null:
		Props.label(self, "FRENK CASUSU", TENT_SPAWN + Vector3(0, 1.75, -0.32), 30, Color("e4d6b0") if yeni else Color("2a1a10"), Vector3.ZERO, 1.2)
	for i in (0 if yeni else 6):
		Props.box(self, Vector3(0.5, 0.08, 0.3), TENT_SPAWN + Vector3(-0.8 + (i % 3) * 0.6, 0.04, -1.0 - (i / 3) * 0.4), Color("c8a860"), Vector3(0, i * 25, 0))
	lights.append(Night.campfire(self, Vector3(-6.0, 0, -1.0), 0.8))
	Mutfak.ates_basi(self, Vector3(-6.0, 0, -1.0), 0.0, 1, 0)      # bomboş ateşin çevresine oturma kütükleri, kilim, odun
	# Siper: sandıklar ve fıçılar (nöbetçilerin görüşünü keser)
	var cover := [Vector3(-2.6, 0, 2.6), Vector3(2.8, 0, 3.4), Vector3(-5.5, 0, 3.0), Vector3(0.4, 0, -1.2), Vector3(4.5, 0, 0.8)]
	for i in cover.size():
		var p: Vector3 = cover[i]
		# Katı gövde görünen yığın boyunda (üstte sandık 1,8 m, çuval 1,7 m): 1,1 m'lik gövde görüş ışınının (1,3-1,6 m) altında
		# kalıyor, yığının tam arkasındaki oyuncu yine görülüyordu
		var by := (1.8 if i % 2 == 0 else 1.7) if yeni else 1.1
		var alt := Props.solid(self, Vector3(1.2, by, 0.9), p + Vector3(0, by * 0.5, 0), Color("8a6440"), Vector3(0, i * 17, 0))
		# Fıçı sandıkla birlikte döner (son iki siperde sandığın 7-11 cm içindeydi); katısı da aynı noktada
		var fk := p + Vector3(-0.98, 0, 0.4).rotated(Vector3.UP, deg_to_rad(i * 17.0))
		if yeni:      # ASCI 44: düz kutu ve silindir yerine çemberli sandıklar, fıçı, üstte çuval ya da küçük sandık
			alt.get_child(0).visible = false
			_sandik(p, i * 17.0, Vector3(1.2, 1.1, 0.95))
			var ust := p + Vector3(0.2, 1.1, 0.05).rotated(Vector3.UP, deg_to_rad(i * 17.0))
			if i % 2 == 0:
				_sandik(ust, i * 17.0 + 12.0, Vector3(0.86, 0.72, 0.74))
			else:
				for k in 2:
					Mutfak.esya(self, "esya_barut_torbasi", ust + Vector3(-0.3 + k * 0.5, 0, 0.05 * k), Vector3(0.44, 0.6, 0.4), i * 40.0 + k * 100.0, {"ton": Color(0.86, 0.74, 0.56)})
			Mutfak.esya(self, "esya_fici", fk, Vector3(0.7, 0.92, 0.7), i * 63.0)
		else:
			Props.box(self, Vector3(0.9, 0.8, 0.8), p + Vector3(0.2, 1.5, 0.05), Color("9a7448"), Vector3(0, i * 17 + 10, 0))
			Props.cyl(self, 0.35, 0.9, fk + Vector3(0, 0.45, 0), Color("6a4a2c"), Vector3.ZERO, 8)
		var barrel := StaticBody3D.new()
		barrel.position = fk + Vector3(0, 0.45, 0)
		var sh := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.35
		cy.height = 0.9
		sh.shape = cy
		barrel.add_child(sh)
		add_child(barrel)


## Kapaklı sandık: taban p'de, tam boyut; boyası soluk (model parlak turuncu ve mor köşeliydi)
func _sandik(p: Vector3, yaw: float, boyut: Vector3) -> void:
	var n := GModel.koy(self, "sandik", p, yaw, {"uyum": "ayak", "ayak": Vector2(1.0, 1.0), "kat": "ahsap", "doygunluk": 0.3, "ton": Color(0.8, 0.7, 0.58)})
	if n:
		n.scale *= Vector3(boyut.x, boyut.y / 0.94, boyut.z)


func _build_market() -> void:
	var awning := [Color("b3262d"), Color("2f5fa8"), Color("c98a3a"), Color("3a6b3a")]
	var yeni := Mutfak.acik() and GModel.var_mi("ordugah_tezgah")
	var mal := Mutfak.Boya.new()
	for i in 4:
		var p := Vector3(7.5, 0, -9.0 + i * 3.4)
		var tz := Props.solid(self, Vector3(1.4, 0.9, 2.4), p + Vector3(0, 0.45, 0), Color("7a5a38"))
		if yeni:      # ASCI 44: gece kapanmış tezgâh: sehpalı masa, sarkık gölgelik, ipli örtünün altında öbek öbek mal
			tz.get_child(0).visible = false
			GModel.koy(self, "ordugah_tezgah", p, 0.0, {"ayak": Vector2(1.3, 2.4), "boy": 0.88, "kat": "ahsap"})
			var gk := Node3D.new()
			gk.position = p
			gk.rotation.y = PI * 0.5
			add_child(gk)
			Mutfak.golgelik(gk, Vector3.ZERO, Vector2(2.6, 1.7), awning[i], -1.0, 40 + i)
			Mutfak.ortu(self, p + Vector3(0, 0.84, 0), Vector2(1.22, 2.3), [Color("a2937a"), Color("8f8468"), Color("ac9c80"), Color("978a72")][i], 11 + i)
			Mutfak.dip(mal, self, p + Vector3(-0.75, 0, 1.5), ["ekmek", "sebze", "meyve", "kap"][i], 30 + i)
			continue
		for k in 4:
			Props.cyl(self, 0.04, 2.2, p + Vector3(-0.65 + (k % 2) * 1.3, 1.1, -1.1 + (k / 2) * 2.2), Color("4a3020"), Vector3.ZERO, 4)
		Props.box(self, Vector3(1.8, 0.05, 2.8), p + Vector3(-0.2, 2.2, 0), awning[i], Vector3(0, 0, -10))
		# Örtülü mallar
		Props.box(self, Vector3(1.2, 0.3, 2.0), p + Vector3(0, 1.05, 0), Color("c8b894"), Vector3(0, 0, 3))
		for k in 3:
			Props.ball(self, 0.12, p + Vector3(-0.4 + k * 0.3, 1.25, 0.9), [Color("e0a020"), Color("b3262d"), Color("6a8a3a")][k], Vector3.ONE, 6)
	# Keçi ağılı ve saman
	var sm := Props.solid(self, Vector3(1.6, 0.9, 1.2), Vector3(-7.5, 0.45, -9.5), Color("c8a860"))      # saman yığını katı
	if yeni:
		mal.kur(self, "PazarMal")
		sm.get_child(0).visible = false
		GModel.koy(self, "saman_yigini2", Vector3(-7.5, 0, -9.5), 15.0, {"ayak": Vector2(2.1, 1.8), "boy": 1.35, "kat": "saman"})
	else:
		Props.box(self, Vector3(1.2, 0.6, 1.0), Vector3(-7.2, 1.2, -9.4), Color("d8b870"), Vector3(0, 20, 0))


## Ağılın kapısı: yontma iki sövenin üstünde bağlı çift hatıl, söveye payanda, içeri açılmış sırıklı kanat
## (kapı, kazıkların arasındaki boşluktan ibaretti)
func _agil_kapisi() -> void:
	var X := GATE_HALF - 0.02
	var z := GATE_Z + 0.02
	var l: Array = []
	for s: float in [-1.0, 1.0]:
		l.append([Vector3(s * X, -0.25, z), Vector3(s * X, 3.16, z), 0.13])
		l.append([Vector3(s * (X - 0.02), 2.34, z), Vector3(s * (X - 0.52), 2.86, z), 0.045])
		if s > 0.0:
			l.append([Vector3(s * X, 1.9, z), Vector3(s * (X + 0.05), -0.05, z - 0.95), 0.065])
	l.append([Vector3(-X - 0.42, 2.9, z - 0.13), Vector3(X + 0.36, 2.94, z - 0.13), 0.085])
	l.append([Vector3(-X - 0.3, 2.95, z + 0.14), Vector3(X + 0.45, 2.9, z + 0.14), 0.075])
	# Kanat: sol sövede, içeri açık (dışarıda meşale ve Hasan duruyor); altı dikme, üç yatay, bir çapraz
	var e := Vector3(-X - 0.1, 0, z - 0.2)
	var yon := Vector3(-0.28, 0, -1.0).normalized()
	var EN := 1.62
	for i in 6:
		var q := e + yon * (0.06 + i * (EN - 0.12) / 5.0)
		l.append([q + Vector3(0, 0.12, 0), q + Vector3(0, 2.12 + 0.05 * sin(i * 2.7), 0), 0.043])
	for h: float in [0.42, 1.14, 1.86]:
		l.append([e + yon * -0.06 + Vector3(0.06, h, 0), e + yon * EN + Vector3(0.06, h + 0.02, 0), 0.042])
	l.append([e + yon * 0.08 + Vector3(0.1, 0.45, 0), e + yon * (EN - 0.1) + Vector3(0.1, 1.84, 0), 0.036])
	Mutfak.direkler(self, l, Color("6e5238"), 77).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Mutfak.kati(self, Vector3(0.16, 2.1, EN), e + yon * EN * 0.5 + Vector3(0, 1.1, 0), rad_to_deg(atan2(yon.x, yon.z)))      # kanadın içinden yürünüyor, nöbetçi içinde duruyordu
	for s: float in [-1.0, 1.0]:
		Stage.rope_wrap(self, Vector3(s * X, 2.92, z), 0.17, 0.0, 0.2, 4.0, 0.016, Color("a08256"))
	for h: float in [0.42, 1.86]:      # menteşe yerine halat
		Stage.rope_wrap(self, Vector3(-X - 0.05, h, z - 0.1), 0.16, 0.0, 0.1, 3.0, 0.013, Color("a08256"))
	# Hatıldan sarkan fener: kapının altını aydınlatan sıcak nokta (meşalenin ışığı yeter, ek ışık yok)
	Stage.rope(self, Vector3(0.55, 2.86, z), Vector3(0.55, 2.52, z), 0.0, 0.008, Color("8a7048"))
	Mutfak.esya(self, "esya_fener", Vector3(0.55, 2.2, z), Vector3(0.2, 0.34, 0.2), 20.0)
	Flame.glow(self, Vector3(0.55, 2.35, z), 0.7, 0.45, Color("ffe0a0"), Color("ff9a3a"))


## Kapının dışında iki yanda sırıklı alçak çit (at çiti): kapıdan çıkan yandan dolanmaz, nöbetçilerin yanından geçer.
## Yerinde 3 m'lik görünmez duvar vardı.
func _kapi_citi(x: float) -> void:
	var z0 := GATE_Z + 0.2
	var z1 := ESCAPE_Z + 0.7
	var l: Array = []
	for i in 4:
		var z := lerpf(z0, z1, i / 3.0)
		l.append([Vector3(x, -0.25, z), Vector3(x + 0.03 * sin(i * 2.3 + x), 1.52 + 0.07 * sin(i * 1.9 + x), z), 0.07])
	for h: float in [0.42, 0.86, 1.3]:
		for i in 3:
			var ic := -0.09 * signf(x)
			l.append([Vector3(x + ic, h + 0.04 * sin(i * 2.0 + h * 9.0), lerpf(z0, z1, i / 3.0) - 0.16), Vector3(x + ic, h + 0.04 * cos(i * 3.0 + h * 5.0), lerpf(z0, z1, (i + 1) / 3.0) + 0.16), 0.045])
	Mutfak.direkler(self, l, Color("6e5238"), 91 + int(x))
	for i in 4:
		Stage.rope_wrap(self, Vector3(x, 0.8, lerpf(z0, z1, i / 3.0)), 0.13, 0.0, 0.12, 3.0, 0.012, Color("a08256"))
	Mutfak.kati(self, Vector3(0.24, 1.7, z1 - z0 + 0.3), Vector3(x, 0.85, (z0 + z1) * 0.5))


func _build_gate() -> void:
	for sx: float in [-1.0, 1.0]:
		_kapi_citi(sx * 4.2)
	lights.append(Night.torch(self, Vector3(-GATE_HALF - 0.3, 0, GATE_Z + 0.2), 2.6))
	lights.append(Night.torch(self, Vector3(GATE_HALF + 0.3, 0, GATE_Z + 0.2), 2.6))
	if Mutfak.acik():
		_agil_kapisi()
	# Mangal
	if Mutfak.acik():      # üç ayaklı demir mangal, içinde köz (ağzına dek dolu kara kazanın üstünde alev yanıyordu)
		var ml := Mutfak.demir_mangal(self, Vector3(0, 0, GATE_Z + 2.2), 5, 0.95)
		(ml.get_parent() as Node3D).scale = Vector3.ONE * 1.3
		ml.set_meta("base", 0.95)
		lights.append(ml)
		Mutfak.kati(self, Vector3(0.62, 0.8, 0.62), Vector3(0, 0.4, GATE_Z + 2.2), 45.0)
	else:
		Props.cyl(self, 0.35, 0.5, Vector3(0, 0.5, GATE_Z + 2.2), Color("3a3a3a"), Vector3.ZERO, 8, 0.45)
		lights.append(Night.campfire(self, Vector3(0, 0.75, GATE_Z + 2.2), 0.4))
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = HASAN_POS
	hasan.rotation.y = PI
	add_child(hasan)
	nobet_durusu(true)
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	huseyin.set_meta("speaker", "SPK_GUARDS")      # "Hasan ile Hüseyin" sözü: kartta kampta olmayan börklü bir yeniçeri yüzü çıkıyordu
	huseyin.position = HUSEYIN_POS
	huseyin.rotation.y = HUSEYIN_YAW
	add_child(huseyin)
	if Mutfak.acik():      # nöbetçilerin eli boştu: Hüseyin mızraklı; tartışırken ve konuşurken mızrağı kapı direğinin dibine diker
		huseyin.equip("spear")
		_dikili = Node3D.new()
		_dikili.position = HUSEYIN_POS + Vector3(0.5, 0.0, 0.1)
		_dikili.rotation_degrees = Vector3(3, 0, -5)
		_dikili.visible = false
		add_child(_dikili)
		Blades.mizrak(_dikili, -0.12, 2.55, 0.025)
	nobet_durusu(true)
	Props.interactable(self, "guards", Vector3(3.4, 2.0, 1.6), Vector3(0, 1.0, GATE_Z + 0.7))
	# Tabela: otağa giden yol
	if Mutfak.acik() and EsyaModel.var_mi("esya_kalas"):
		Mutfak.direkler(self, [[Vector3(2.6, -0.2, GATE_Z + 7.06), Vector3(2.62, 2.42, GATE_Z + 7.06), 0.07]], Color("7a5a3a"), 5)
		Mutfak.esya(self, "esya_kalas", Vector3(3.2, 1.92, GATE_Z + 7.0), Vector3(1.66, 0.36, 0.05), 180.0, {"ana": "", "ton": Color(1.25, 1.15, 1.0), "egim": Vector3(0, 0, -4)})
		if load("res://scripts/level/el_yazi.gd").yaz(self, "OTAĞ →", Vector3(3.2, 2.085, GATE_Z + 6.965), 1.3, 0.2, Color("f3e4bd"), Vector3(0, 180, -4)) == null:
			Props.label(self, "OTAĞ →", Vector3(3.2, 2.075, GATE_Z + 6.955), 34, Color("e4d6b0"), Vector3(0, 180, -4), 1.3)
	else:
		Props.cyl(self, 0.06, 2.4, Vector3(2.6, 1.2, GATE_Z + 7.0), Color("4a3020"), Vector3.ZERO, 5)
		Props.box(self, Vector3(1.6, 0.4, 0.06), Vector3(3.2, 2.1, GATE_Z + 7.0), Color("8a6a44"), Vector3(0, 180, -4))
		Props.label(self, "OTAĞ →", Vector3(3.2, 2.1, GATE_Z + 6.96), 40, Color("2a1a10"), Vector3(0, 180, -4), 1.3)


func _build_camp() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var colors := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8"), Color("b8a888")]
	var bands := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]
	var yr := RandomNumberGenerator.new()      # yer kaydırmanın zarı ayrı: çadırların boyu, rengi, yönü eskisi gibi
	yr.seed = 1454
	var yasak := [Rect2(-PEN_X - 3.0, -200.0, (PEN_X + 3.0) * 2.0, 200.0 + GATE_Z + 10.0)]
	for i in 34:
		var a := rng.randf_range(-PI * 0.95, PI * 0.95)
		var r := rng.randf_range(18.0, 60.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r + 8.0)
		if absf(p.x) < PEN_X + 3.0 and p.z < GATE_Z + 10.0:
			continue
		var cr := rng.randf_range(1.6, 2.6)
		var yaw := rng.randf() * TAU
		var yer := Scenery.cadir_disina(self, p, cr * 1.1, yasak, yr)      # iç içe çadır olmasın; uzaktakiler de deftere bakar
		if yer == Vector3.INF:
			continue
		Scenery.cadir_kaydet(self, yer, cr * 1.1)
		_cadir_oturt(Night.tent(self, yer, cr, colors[i % 4], bands[i % 4]), yer, cr, yaw)
	for i in 7:
		var p := Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(14, 50))
		if absf(p.x) < 6.0:
			p.x += 12.0
		# Ateş yakın çevrenin en düz yerinde yanar, zemine oturur; başındakiler ve kazan kendi bastıkları yerde (hepsi y = 0'daydı)
		var duz := INF
		var ilk := p
		for k in 81:
			var q := ilk + Vector3(k % 9 - 4, 0, k / 9 - 4)
			if absf(q.x) < 6.0 or Scenery.cadir_degiyor(self, q, 2.3, 0.0):
				continue
			var yy := _yayla(q, 2.2).y + 0.04 * Vector2(q.x - ilk.x, q.z - ilk.z).length()
			if yy < duz:
				duz = yy
				p = q
		p.y = _yuz(p.x, p.z)
		Scenery.cadir_kaydet(self, p, 2.3)
		lights.append(Night.campfire(self, p, 1.0))
		# Ateş başında üç kişi: biri ayakta ısınır (ara sıra kıpırdanır), biri bağdaş kurmuş oturur, üçüncüsü (her ikinci
		# ateşte) ateşin üstündeki kazanı kepçeyle karıştırır (eskiden üçü de kıpırtısız dikiliyordu)
		var standing: Array = []
		for k in 3:
			var a := TAU * k / 3.0 + 0.4
			var at := p + Vector3(cos(a), 0, sin(a)) * 1.6
			at.y = _yuz(at.x, at.z)
			var yaw := atan2(-cos(a), -sin(a))
			var coat: Color = [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a")][k]
			if k == 2 and i % 2 == 0:
				Stage.station(self, "stir_pot", p + Vector3(cos(a), 0, sin(a)) * 0.8, -Vector3(cos(a), 0, sin(a)),
					{"fire": false, "person": false, "coat": coat, "hat": "bork", "seed": 4500 + i, "ground": _yuz})
				continue
			if k == 1:
				var ps := Person.new({"coat": coat, "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "beard": i % 2 == 1})
				ps.set_meta("gderi_tip", "osm_azap")      # G25b: kadro modeli tipi
				ps.position = p + Vector3(cos(a), 0, sin(a)) * 1.3
				ps.position.y = _yuz(ps.position.x, ps.position.z)
				ps.rotation.y = yaw
				add_child(ps)
				ps.set_activity("sit_ground")
				continue
			if Mutfak.acik():      # ASCI 44: ayaktaki de boş dikilmez: oturana anlatır, kimi göğe bakar
				var pa := Person.new({"coat": coat, "pants": Color("3a2a1e"), "hat": "bork", "mustache": true})
				pa.set_meta("gderi_tip", "osm_yeniceri" if i % 2 else "osm_azap")
				pa.position = at
				pa.rotation.y = yaw + 0.35
				add_child(pa)
				pa.set_activity(["sohbet_el", "sohbet_iki_el", "goge_bak", "sohbet_gul"][i % 4])
				continue
			var s := Soldier.new(coat, "stand", "bork" if k != 1 else "turban")
			s.position = at
			s.rotation.y = yaw
			s.scale = Vector3(1, 0.8, 1)
			add_child(s)
			standing.append(s)
		Crowd.idle_vary(standing, {"every": Vector2(4.0, 10.0), "emotes": ["nod", "arms_cross", "shrug", "think", "laugh"]})
	# Çitin hemen dışı: bağlı atlar, arabalar, çuvallar, silah sehpaları (çitin arasından görünür; kaçış yolu açık kalır)
	var dd := Dressing.new(422)
	var spots := 0
	var tries := 0
	while spots < 16 and tries < 200:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(13.0, 30.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r - 2.0)
		if absf(p.x) < 5.0 and p.z > GATE_Z - 2.0 and p.z < GATE_Z + 26.0:
			continue
		if absf(p.x) < PEN_X + 2.0 and p.z < GATE_Z + 2.0 and p.z > PEN_Z0 - 2.0:
			continue
		var yl := _yayla(p, 1.6)
		if yl.y > 0.32 or Scenery.cadir_degiyor(self, p, 1.8, 0.0):      # araba ve atlar düzce yerde, çadırın dışında
			continue
		p.y = yl.x + yl.y * 0.35
		Scenery.cadir_kaydet(self, p, 1.8)
		dd.at(p, rng.randf() * TAU)
		match spots % 5:
			0: dd._c_horses()
			1: dd.cart(Vector3.ZERO)
			2: dd.sacks(Vector3.ZERO)
			3: dd.spear_rack(Vector3.ZERO)
			_: dd.barrels(Vector3.ZERO)
		spots += 1
	dd.build(self)
	# Gece ordugâhı: çitin ötesinde yüzlerce çadır ve ateş (ufuk boş kalmaz)
	var avoid := [Rect2(-PEN_X - 6.0, PEN_Z0 - 6.0, (PEN_X + 6.0) * 2.0, GATE_Z - PEN_Z0 + 22.0)]
	Scenery.camp(self, Vector3(0, 0, 20), 22.0, 110.0, 260, avoid, _yuz, 1454, true)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ffb050")
	glow.emission_enabled = true
	glow.emission = Color("ff9a3a")
	glow.emission_energy_multiplier = 4.0
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fires: Array = []
	for i in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(24.0, 115.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r + 20.0)
		if Scenery._blocked(p, avoid):
			continue
		if Scenery.cadir_degiyor(self, p, 0.8, 0.0):      # çadırın içinde yanmasın
			continue
		p.y = _yuz(p.x, p.z) + 0.3
		fires.append(Scenery._t(p, Vector3.ZERO, Vector3.ONE * rng.randf_range(0.8, 1.6)))
	if Mutfak.acik():      # uzak ateşler: turuncu top yerine alev ve sıcak ışıması
		var fp: Array = []
		for f: Transform3D in fires:
			fp.append(Scenery._t(f.origin - Vector3(0, 0.25, 0), Vector3.ZERO, Vector3.ONE * f.basis.get_scale().x * 0.9))
		Flame.scatter_glows(self, fp, 0.9)
		Flame.scatter_flames(self, fp, 1.5)
	else:
		var fm := Scenery._ball(0.35)
		fm.material = glow
		var fmi := Scenery.scatter(self, fm, fires, [])
		fmi.material_override = glow
	# Tepeler ufuk çizgisinin altında kalıyordu: gece göğünün önünde alçak, dalgalı bir sırt
	Scenery.hills(self, Vector3(0, 11.0, 20), 240.0, 26, Color("1a2418"), 44)
	# Ufukta surlar: meşale noktalarıyla
	var wall_z := 150.0
	var sur := Mutfak.acik()
	if sur:
		Scenery.city_walls(self, wall_z, 420.0, 1.0, 1453, false, false)      # kutu siluet yerine mazgallı çift sur
	else:
		Props.box(self, Vector3(420, 16, 6), Vector3(0, 6, wall_z), Color("2a2c34"))
	for i in 18:
		var x := -200.0 + i * 24.0
		if not sur:
			Props.box(self, Vector3(10, 24, 10), Vector3(x, 10, wall_z - 2), Color("24262e"))
		if sur:      # sur dibinde küçük, titreyen ateş (eski: sarı parlak top; yıldız sanılıyordu)
			var sp := Vector3(x + 5.5, 13.9, wall_z + 7.0)
			Flame.tongue(self, sp, 1.5, 2.4, 1.2)
			Flame.glow(self, sp + Vector3(0, 1.0, 0), 7.0, 0.5)
			continue
		Flame.tongue(self, Vector3(x + 5.5, 15.2 + (i % 3), wall_z - 7.2), 1.2, 2.0, 1.2)
		Flame.glow(self, Vector3(x + 5.5, 16.0 + (i % 3), wall_z - 7.2), 6.0, 0.5)


## Oylama 1 ("iki nöbetçi aynı pozda, kolları sarkık, manken gibi"): Hasan kollarını kavuşturur, Hüseyin elleri arkasında
## bekler. Tartışırken ve konuşurken (açık = false) kendi el kol hareketlerine döner. Oylama 2: Hüseyin mızraklı ve yarı dönük
## (dışarıdan bakınca iki sırt görünüyordu); görüş yönleri aynı (chapter4._sees).
const HUSEYIN_YAW := -2.0
var _dikili: Node3D

func nobet_durusu(acik: bool) -> void:
	if OS.has_environment("GDERI_HALK0"):
		return
	if hasan and hasan.rig:
		hasan.rig.activity = "arms_folded" if acik else ""
	if huseyin and huseyin.rig:
		huseyin.rig.activity = "hands_behind" if acik and not _dikili else ""      # önde kavuşuk (GDeri.EL_AKT)
		var mz := huseyin.find_child("Spear", true, false) as Node3D
		if mz and _dikili:
			mz.visible = acik
			_dikili.visible = not acik
			if acik:
				huseyin.set_meta("armed", true)
			elif huseyin.has_meta("armed"):
				huseyin.remove_meta("armed")

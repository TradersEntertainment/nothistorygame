class_name TrainingYard
extends Node3D
## Talim meydanı (Bölüm 41o: Osmanlı ordugâhında azapların talim yeri; 42b: surların içinde, iç surun ardındaki
## meydanda Giustiniani'nin talimi). Kendi düz zemini (sıkıştırılmış kum), ip çitli talim halkası, kazıkta saman kukla,
## silah sehpası, saman balyaları, su fıçısı, ok hedefleri ve talim iskelesi: 4,2 m yüksekliğinde ahşap bir sur parçası
## (ön yüzünde dayalı merdiven, arkasında rampa, üstünde tahta mazgallar ve korkuluk).
## Yerel eksenler: +z meydanın girişi (oyuncu oradan gelir), iskele -z ucunda; merdiven iskelenin ön (+z) yüzündedir.
##   side "O": yeşil-kırmızı sancak, hasır kalkanlar; "B": Ceneviz haçlı sancak, demir kalkanlar. Bizans tarafında
##   merdivenin devrileceği yerde saman balyaları (itilen merdivenden düşen talimci samana düşer).

const Talim := preload("res://scripts/level/talim_model.gd")      # ASCI 44: gerçek saman, kalas iskele, toprak meydan
const RING := Vector3(0.0, 0.0, 3.5)     # talim halkasının ortası
const RING_R := 4.6
const KUKLA := Vector3(-1.6, 0.0, 2.6)   # kazıktaki saman kukla
const DRILL_AT := Vector3(-1.6, 0.0, 4.7)  # kuklanın önünde oyuncunun durduğu yer
const PARTNER := Vector3(1.6, 0.0, 2.2)  # talim arkadaşının yeri (halkanın öbür yanı)
const TOWER := Vector3(0.0, 0.0, -9.0)   # iskelenin ortası
const TOWER_H := 4.2
const TOWER_W := 6.0
const TOWER_D := 2.4
const LADDER_H := 4.9
const LADDER_TILT := 15.0
const START := Vector3(0.0, 0.0, 10.5)
const Mutfak := preload("res://scripts/level/mutfak.gd")
const WOOD := Color("7a5634")
const WOOD_D := Color("5a3e26")
const SAND := Color("8f7b56")           # sıkışmış toprak (açık kum gün ışığında bembeyaz parlıyordu)
const HAY := Color("d8b860")

var side := "O"
var ladder: Ladder
var kukla_root: Node3D           # kuklanın görüntüsü (Duelist'in gövdesi gizlidir; bu sallanır, devrilir)
var _guard_kol: Node3D           # ensede dönen kol
var _guard_tw: Tween
var _guard_bar: Node3D           # kuklanın muhafız sopası (yönü gösterir)
var sparrers: Array[Duelist] = []
var _wobble := 0.0
var _wobble_dir := 1.0


func _init(p_side := "O") -> void:
	side = p_side
	name = "TrainingYard"


func _ready() -> void:
	_ground()
	_ring()
	_tower()
	_props()


## Yerel → dünya
func at(local: Vector3) -> Vector3:
	return to_global(local)


# ================================================================ zemin, halka

func _ground() -> void:
	# Meydanın kum zemini: çevreden biraz yüksek, katı (eğimli ovada ya da kaldırımda düz talim alanı)
	var g := Props.solid(self, Vector3(24.0, 0.3, 28.0), Vector3(0, -0.13, -1.0), SAND)
	g.set_meta("adim", "sand")
	if Talim.acik():
		(g.get_child(0) as Node3D).visible = false
		Talim.zemin(self, Vector2(12.0, 14.0), Vector3(0, 0, -1.0), RING)
		return
	if side == "B":
		Props.set_pattern(g, Color("b8a888"), "flagstone")
	else:
		Props.set_pattern(g, SAND, "plaster")
	# Ayak izleri, sürtme izleri (koyu lekeler)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141 if side == "O" else 4242
	for i in 26:
		var p := Vector3(rng.randf_range(-5.0, 5.0), 0.022, RING.z + rng.randf_range(-4.0, 4.0))
		if Vector2(p.x - RING.x, p.z - RING.z).length() > RING_R - 0.3:
			continue
		Props.cyl(self, rng.randf_range(0.25, 0.6), 0.01, p, SAND.darkened(0.25 + rng.randf() * 0.1), Vector3.ZERO, 10)


func _ring() -> void:
	# İp çit: sekiz kazık, aralarında sarkan ip; girişte (+z) açıklık
	var n := 10
	var posts: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n + PI * 0.5 + TAU / n * 0.5
		posts.append(RING + Vector3(cos(a) * RING_R, 0, sin(a) * RING_R))
	# Kazıklar ve ip ince dekor (çarpışmasız): bitirici kamerası açı seçerken saysın, dibine düşeni gizlesin ("cam_fence")
	if Talim.acik():
		for i in n:
			_fence_piece(Talim.kazik(posts[i], self, 90 + i), posts[i], posts[i] + Vector3(0, 1.12, 0))
			var b: Vector3 = posts[(i + 1) % n]
			if ((posts[i] + b) * 0.5).z > RING.z + RING_R * 0.85:
				continue
			_fence_piece(Talim.ip(posts[i] + Vector3(0, 0.88, 0), b + Vector3(0, 0.88, 0), self), posts[i] + Vector3(0, 0.88, 0), b + Vector3(0, 0.88, 0))
		return
	for p in posts:
		for k: Node3D in [Props.cyl(self, 0.06, 1.1, p + Vector3(0, 0.55, 0), WOOD_D, Vector3.ZERO, 6),
				Props.ball(self, 0.07, p + Vector3(0, 1.1, 0), WOOD, Vector3.ONE, 6)]:
			_fence_piece(k, p, p + Vector3(0, 1.17, 0))
	for i in n:
		var a: Vector3 = posts[i]
		var b: Vector3 = posts[(i + 1) % n]
		var mid := (a + b) * 0.5
		# Girişte ip yok (halkanın +z yüzü)
		if mid.z > RING.z + RING_R * 0.85:
			continue
		var d := b - a
		var ln := d.length()
		var rope := Props.cyl(self, 0.015, ln, mid + Vector3(0, 0.88, 0), Color("b8a070"), Vector3.ZERO, 4)
		rope.look_at_from_position(mid + Vector3(0, 0.88, 0), b + Vector3(0, 0.88, 0), Vector3.UP)
		rope.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		_fence_piece(rope, a + Vector3(0, 0.88, 0), b + Vector3(0, 0.88, 0))


## İnce dekor parçası: Duel'in öldürme kamerası için uçları (seg_a, seg_b; ebeveyninin, yani talim alanının uzayında)
func _fence_piece(n: Node3D, a: Vector3, b: Vector3) -> void:
	n.add_to_group("cam_fence")
	n.set_meta("seg_a", a)
	n.set_meta("seg_b", b)


# ================================================================ talim iskelesi

## Ahşap sur parçası: dört direk, kalın tahta yüz (katı), üstte yürüme döşemesi ve tahta mazgallar; arkada rampa
## (basamak tahtalarıyla); ön yüzde dayalı merdiven.
func _tower() -> void:
	var c := TOWER
	var hx := TOWER_W * 0.5
	var hz := TOWER_D * 0.5
	var top := TOWER_H
	var i0 := get_child_count()
	# Gövde: kalın tahta duvar (katı, oyuncu içinden geçmez); önü ve yanları tahta kaplı
	var body := Props.solid(self, Vector3(TOWER_W, top, TOWER_D), c + Vector3(0, top * 0.5, 0), WOOD)
	Props.set_pattern(body, WOOD, "wood")
	for k in 7:
		var x := -hx + 0.2 + k * (TOWER_W - 0.4) / 6.0
		Props.box(self, Vector3(0.22, top + 0.1, 0.22), c + Vector3(x, top * 0.5, hz + 0.06), WOOD_D)
	for y: float in [1.2, 2.6, 3.9]:
		Props.box(self, Vector3(TOWER_W + 0.1, 0.16, 0.1), c + Vector3(0, y, hz + 0.14), WOOD_D)
	# Döşeme ve mazgallar (ön yüzde, merdivenin geldiği yerde açık)
	Props.box(self, Vector3(TOWER_W + 0.3, 0.14, TOWER_D + 0.3), c + Vector3(0, top + 0.07, 0), WOOD_D)
	for k in 6:
		var x := -hx + 0.5 + k * (TOWER_W - 1.0) / 5.0
		if absf(x) < 0.7:
			continue          # merdivenin başı: mazgal yok
		var m := Props.solid(self, Vector3(0.7, 0.9, 0.14), c + Vector3(x, top + 0.59, hz + 0.05), WOOD)
		Props.set_pattern(m, WOOD, "wood")
	# Yanlarda ve arkada korkuluk (alçak: üstten bakan görür)
	for s: float in [-1.0, 1.0]:
		Props.solid(self, Vector3(0.12, 0.8, TOWER_D), c + Vector3(s * (hx - 0.06), top + 0.54, 0), WOOD_D)
	# Arkada rampa: yerden döşemeye (basamak tahtaları üstünde), korkuluklu
	var back_z := c.z - hz
	var r := Props.ramp(self, c + Vector3(hx - 0.8, top + 0.14, -hz + 0.2), c + Vector3(hx - 0.8, 0.02, -hz - 6.4), 1.5, WOOD)
	Props.set_pattern(r, WOOD, "wood")
	for k in 14:
		var u := (k + 0.5) / 14.0
		var p := c + Vector3(hx - 0.8, lerpf(top + 0.14, 0.02, u) + 0.05, lerpf(-hz + 0.2, -hz - 6.4, u))
		Props.box(self, Vector3(1.5, 0.05, 0.1), p, WOOD_D)
	Props.box(self, Vector3(0.08, 0.08, 7.0), c + Vector3(hx - 0.02, top * 0.5 + 0.9, -hz - 3.1), WOOD_D, Vector3(-rad_to_deg(atan2(top, 6.6)), 0, 0))
	# Döşemenin arka kenarı rampaya açılır; rampanın olmadığı yerde korkuluk
	Props.solid(self, Vector3(TOWER_W - 1.7, 0.8, 0.12), c + Vector3(-0.85, top + 0.54, -hz + 0.06), WOOD_D)
	if Talim.acik():
		Talim.gizle(self, i0)
		Talim.iskele(self, c, TOWER_W, TOWER_D, top)
	# Sancak (iskelenin köşesinde)
	_banner(c + Vector3(-hx + 0.3, top, hz - 0.3))
	# Ön yüzde dayalı merdiven: dibi meydanda, tepesi döşemenin kenarında
	ladder = Ladder.new(LADDER_H, LADDER_TILT, Color("6a4a2c"))
	ladder.name = "DrillLadder"
	add_child(ladder)
	var lean := LADDER_H * sin(deg_to_rad(LADDER_TILT))
	ladder.position = c + Vector3(0, 0, hz + lean + 0.12)     # önü (+Z yereli) meydana bakar, tepesi iskeleye (-z) yaslanır
	# Bizans: merdivenin devrileceği yerde saman balyaları
	if side == "B":
		if Talim.acik():
			Talim.yigin(self, c + Vector3(0, 0, hz + 4.25), 2.15, 1.7, 0.70, 9)
			for k in 3:
				Talim.demet(self, c + Vector3(-2.6 + 0.16 * k, 0.17 + 0.26 * float(k == 2), hz + 3.4 + 0.36 * (k % 2)), c + Vector3(-1.65 + 0.1 * k, 0.17 + 0.26 * float(k == 2), hz + 3.0 + 0.36 * (k % 2)), 0.17, 60 + k)
			Mutfak.kati(self, Vector3(3.2, 0.5, 2.3), c + Vector3(0, 0.25, hz + 4.25))
		for k in (0 if Talim.acik() else 4):
			var bp := c + Vector3(-1.0 + (k % 2) * 2.0, 0.35, hz + 3.6 + (k / 2) * 1.3)
			_bale(bp, k * 0.3)


## Merdivenin dibinde oyuncunun durduğu yer (yerel): tırmanmak için merdivene dönük
func ladder_foot() -> Vector3:
	var lean := LADDER_H * sin(deg_to_rad(LADDER_TILT))
	return TOWER + Vector3(0, 0, TOWER_D * 0.5 + lean + 1.0)


## İskelenin üstünde merdivenin başı (yerel): itmek için durulan yer
func ladder_head() -> Vector3:
	return TOWER + Vector3(0, TOWER_H + 0.15, TOWER_D * 0.5 - 0.6)


func _banner(p: Vector3) -> void:
	Props.cyl(self, 0.04, 2.8, p + Vector3(0, 1.4, 0), WOOD_D, Vector3.ZERO, 6)
	# TUR-12: ince çift yüzlü, dalgalanan bayrak; şerit/haç kumaşın yaması (eski: 2 cm'lik kutular)
	if side == "O":
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, p + Vector3(0, 2.65, 0), Vector3.RIGHT, 0.875, 0.6, Color("2f6a3a"), [[0.03, 0.8, 1.0, 1.0, Color("b3262d")]], 6)
	else:
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, p + Vector3(0, 2.65, 0), Vector3.RIGHT, 0.875, 0.6, Color("f2ede0"),
			[[0.03, 0.4, 1.0, 0.6, Color("b3262d")], [0.45, 0.0, 0.59, 1.0, Color("b3262d")]], 6)


func _bale(p: Vector3, yaw: float) -> void:
	Props.solid(self, Vector3(1.2, 0.7, 0.8), p, HAY, Vector3(0, rad_to_deg(yaw) * 0.2, 0))
	for s: float in [-0.3, 0.3]:
		Props.box(self, Vector3(0.03, 0.72, 0.82), p + Vector3(s, 0, 0), Color("8a6a3a"), Vector3(0, rad_to_deg(yaw) * 0.2, 0))


# ================================================================ meydanın eşyası

func _props() -> void:
	# Silah sehpası: tahta kılıçlar, mızraklar, kalkanlar (halkanın sağında). G38: silahlar model; kılıçlar rafta durup üst
	# kirişe yaslanır, mızraklar arkadan kirişe dayalı, kalkanlar rafın önünde yerde (hepsi kutuydu ve kirişe değmeden asılıydı).
	# Sehpanın önü (yerel +x) halkaya bakar
	var rk := Node3D.new()
	rk.name = "Sehpa"
	add_child(rk)
	rk.position = RING + Vector3(RING_R + 1.4, 0, -0.5)
	rk.rotation.y = PI
	for s: float in [-0.95, 0.95]:
		Props.cyl(rk, 0.05, 1.5, Vector3(0, 0.75, s), WOOD_D, Vector3.ZERO, 10)
	Props.cyl(rk, 0.04, 2.1, Vector3(0, 1.35, 0), WOOD_D, Vector3(90, 0, 0), 10)
	Props.box(rk, Vector3(0.26, 0.05, 1.96), Vector3(0.08, 0.47, 0), WOOD_D)
	var kilic := "tahta_kilic_egri" if side == "O" else "tahta_kilic_duz"
	for k in 5:
		var n := Node3D.new()
		rk.add_child(n)
		n.name = "RafKilic%d" % k        # dağıtılan kılıcın yeri boşalır (drill.gd raf_kilici)
		n.position = Vector3(0.145, 0.637, -0.66 + k * 0.33)
		n.rotation_degrees = Vector3(0, 0, 5.5)
		Props.box(n, Vector3(0.04, 1.0, 0.07), Vector3(0, 0.36, 0), WOOD)
		Props.box(n, Vector3(0.05, 0.05, 0.22), Vector3(0, 0.02, 0), WOOD_D)
		EsyaModel.k38_el(n, kilic)
	for k in 3:
		var sp := Node3D.new()
		rk.add_child(sp)
		sp.position = Vector3(-0.34, 0.0, -0.5 + k * 0.33)
		sp.rotation_degrees = Vector3(0, 0, -11.5)
		Blades.mizrak(sp, 0.0, 2.6, 0.022)
	var sh_col := Color("66502f") if side == "O" else Color("7a2a24")
	for k in 3:
		var kn := Blades.shield(rk, sh_col.darkened(k * 0.08))
		kn.name = "RafKalkan%d" % k      # talim arkadaşı kendine birini alır (drill.gd _kalkan_devri)
		kn.position = Vector3(0.31, 0.3, -0.62 + k * 0.62)
		kn.rotation_degrees = Vector3(-15, 90, 0)
		EsyaModel.Kavrama.model_tak(kn, "shield_osm" if side == "O" else "shield_biz")
	Mutfak.kati(rk, Vector3(0.7, 1.4, 2.0), Vector3(0, 0.7, 0))      # içinden geçiliyordu
	# Saman balyaları ve su fıçısı (halkanın solunda); oturup bekleyenler için
	if Talim.acik():
		Talim.sira(self, RING + Vector3(-RING_R - 1.6, 0, -0.5), 2.3)
		Talim.yigin(self, RING + Vector3(-RING_R - 3.5, 0, -1.9), 1.15, 0.95, 0.85, 4)
		Mutfak.kati(self, Vector3(1.9, 0.7, 1.6), RING + Vector3(-RING_R - 3.5, 0.35, -1.9))
		Talim.demet(self, RING + Vector3(-RING_R - 2.7, 0.17, 0.1), RING + Vector3(-RING_R - 2.5, 0.17, 1.05), 0.17, 5)
		Talim.demet(self, RING + Vector3(-RING_R - 3.05, 0.16, 0.0), RING + Vector3(-RING_R - 2.95, 0.16, 1.0), 0.16, 6)
		Talim.demet(self, RING + Vector3(-RING_R - 2.9, 0.43, 0.05), RING + Vector3(-RING_R - 2.72, 0.43, 0.98), 0.16, 7)
		Mutfak.su_ficisi(self, RING + Vector3(-RING_R - 1.4, 0, 2.2), 0.38, 0.95)
		Mutfak.kova(self, RING + Vector3(-RING_R - 0.85, 0, 2.55), 0.15, 0.27, Color("2f3d36"))
		# Hedefler okçuların tam karşısında ve onlara dönük (yan duruyorlardı); arkada ok tutan saman set
		Talim.hedef(self, Vector3(-8.75, 0, -4.0), 1)
		Talim.hedef(self, Vector3(-7.05, 0, -4.3), 2)
		Talim.yigin(self, Vector3(-7.9, 0, -6.4), 2.5, 0.85, 1.15, 12)
		Mutfak.kati(self, Vector3(4.2, 0.9, 1.4), Vector3(-7.9, 0.45, -6.4))
		for hp: Vector3 in [Vector3(-8.75, 0, -4.0), Vector3(-7.05, 0, -4.3)]:
			Mutfak.kati(self, Vector3(1.1, 1.7, 0.6), hp + Vector3(0, 0.85, -0.1))
		_silah_bakim()
		return
	for k in 3:
		_bale(RING + Vector3(-RING_R - 1.6, 0.35 + (0.7 if k == 2 else 0.0), -1.0 + (k % 2) * 1.0 if k < 2 else -0.5), k * 0.4)
	var bar := RING + Vector3(-RING_R - 1.4, 0, 2.2)
	Props.cyl(self, 0.38, 0.95, bar + Vector3(0, 0.48, 0), WOOD_D, Vector3.ZERO, 12)
	Props.cyl(self, 0.35, 0.02, bar + Vector3(0, 0.94, 0), Color("4a6a7a"), Vector3.ZERO, 12)
	Props.box(self, Vector3(0.08, 0.04, 0.5), bar + Vector3(0.2, 0.98, 0), WOOD, Vector3(0, 30, 0))
	# Ok hedefleri (meydanın sol arkasında, iki saman hedef)
	for k in 2:
		var tp := Vector3(-8.5, 0, -2.0 - k * 3.0)
		Props.box(self, Vector3(0.12, 1.6, 0.12), tp + Vector3(0, 0.8, -0.3), WOOD_D, Vector3(-15, 0, 0))
		Props.cyl(self, 0.6, 0.25, tp + Vector3(0, 1.1, 0), HAY, Vector3(80, 90, 0), 16)
		Props.cyl(self, 0.4, 0.26, tp + Vector3(0, 1.1, 0), Color("f2ede0"), Vector3(80, 90, 0), 16)
		Props.cyl(self, 0.18, 0.27, tp + Vector3(0, 1.1, 0), Color("b3262d"), Vector3(80, 90, 0), 12)


## Girişin sağı (boş topraktı): zırh askıları, bileği çarkı, çatılmış mızraklar; yolun ve halkanın dışında, gövdeleri katı
func _silah_bakim() -> void:
	var ask := Node3D.new()
	ask.name = "ZirhAskisi"
	add_child(ask)
	ask.position = Vector3(5.3, 0.024, 6.3)
	ask.rotation.y = deg_to_rad(-38.0)
	Mutfak.zirh_askisi(ask, 2, 41 if side == "O" else 42)
	if side == "B":
		_bizanslastir(ask, [[Vector3(0.05, 0.3, 0.68), 0.0]])
		Mutfak.coklu(ask, "silah/silah_spathion", [Mutfak._yasli_kilic(Vector3(-0.27, 0.93, 0.38), Vector3(-0.42, 0.0, 0.62))])
	Mutfak.kati(ask, Vector3(1.9, 1.7, 0.7), Vector3(0.35, 0.85, 0.35))
	var bil := Node3D.new()
	bil.name = "Bilegi"
	add_child(bil)
	bil.position = Vector3(8.6, 0.024, 6.0)
	bil.rotation.y = deg_to_rad(-62.0)
	Mutfak.bilegi(bil)
	Mutfak.kati(bil, Vector3(2.4, 1.0, 0.8), Vector3(0.2, 0.5, 0.1))
	Mutfak.catma(self, Vector3(7.4, 0.024, 8.6), 6)
	if side == "B":
		var ck: Array = []
		for i in 2:
			var a := TAU * (i * 2 + 0.5) / 6.0
			ck.append([Vector3(cos(a) * 0.66, 0.3, sin(a) * 0.66), rad_to_deg(PI * 0.5 - a)])
		_bizanslastir(get_node("Catma"), ck)
	Mutfak.sepetler(self, [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(0.28, 0.34, 0.28)), Vector3(6.9, 0.024, 5.1))])


## Ceneviz ve Bizans talim yerinde (42b) yuvarlak Osmanlı kalkanı, sivri miğfer ve kılıç duruyordu: yerlerine haçlı kalkan,
## yuvarlak tepeli burunluklu miğfer. kalkanlar: [yer, yön°]
func _bizanslastir(k: Node3D, kalkanlar: Array) -> void:
	for c in k.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh.instance_count == 1:
			c.free()
		elif k.name == &"ZirhAskisi" and c.get_class() == "Node3D" and absf((c as Node3D).position.y - 1.58) < 0.01:
			var n := c as Node3D
			preload("res://scripts/level/siper.gd").migfer(k, n.position, n.rotation_degrees, true)
			n.free()
	for i in kalkanlar.size():
		var kn := Blades.shield(k, Color("7a2a24").darkened(i * 0.08))
		kn.position = kalkanlar[i][0]
		kn.rotation_degrees = Vector3(-20, kalkanlar[i][1], 0)
		EsyaModel.Kavrama.model_tak(kn, "shield_biz")


# ================================================================ saman kukla

## Kazıktaki saman kukla: hedef olan Duelist'in gövdesi gizlenir, yerine bu görünür. Kollar çapraz sopa; muhafız
## sopası (sol / sağ / üst) kuklanın tuttuğu yönü gösterir. Darbede sallanır, bitiricide devrilir.
func make_kukla(look_side: String) -> Duelist:
	var d := Duelist.new({"coat": Color("c8a860"), "pants": Color("a88a50"), "hat": ""}, "kilij" if look_side == "O" else "spathion", 0.3, false)
	d.name_key = "SPK_KUKLA"
	d.drill = true
	d.pinned = true
	d.drill_guard = Duelist.DIR_TOP
	d.max_hp = 99999.0
	d.hp = d.max_hp
	d.damage = 0.0
	d.set_meta("kukla", true)
	d.set_meta("no_finish", true)        # bitirici yalnız kendi dersinde (yön dersinde üç darbeyle sersemleyen kukla bitiriliyordu)
	d.position = KUKLA
	add_child(d)
	d.global_position = at(KUKLA)
	d.rotation.y = 0.0
	d.body.visible = false
	d.body.set_meta("no_audit", true)
	kukla_root = Node3D.new()
	kukla_root.name = "Kukla"
	d.add_child(kukla_root)
	if Talim.acik():
		var sv := Node3D.new()
		sv.name = "Sway"
		kukla_root.add_child(sv)
		Talim.kukla(sv, d)
		_sopa_kur(sv)
		Talim.mafsal(_guard_kol)
		Talim.sopa(_guard_bar)
		set_guard_visual(Duelist.DIR_TOP)
		return d
	# Ayak: çapraz tahta; kazık; gövde (çuval, iple bağlı); baş (çuval, kömürle yüz); kollar (çapraz sopa)
	for r: float in [0.0, 90.0]:
		Props.box(d, Vector3(0.9, 0.1, 0.12), Vector3(0, 0.05, 0), WOOD_D, Vector3(0, r, 0))
	var sway := Node3D.new()
	sway.name = "Sway"
	kukla_root.add_child(sway)
	Props.cyl(sway, 0.05, 1.9, Vector3(0, 0.95, 0), WOOD_D, Vector3.ZERO, 6)
	Props.cyl(sway, 0.23, 0.75, Vector3(0, 1.15, 0), HAY, Vector3.ZERO, 10, 0.2)
	Props.cyl(sway, 0.245, 0.04, Vector3(0, 0.95, 0), Color("8a6a3a"), Vector3.ZERO, 10)
	Props.cyl(sway, 0.215, 0.04, Vector3(0, 1.35, 0), Color("8a6a3a"), Vector3.ZERO, 10)
	Props.box(sway, Vector3(1.1, 0.07, 0.07), Vector3(0, 1.42, 0), WOOD)
	Props.ball(sway, 0.17, Vector3(0, 1.72, 0), Color("c8b080"), Vector3(1.0, 1.1, 1.0), 10)
	for sx: float in [-0.06, 0.06]:
		Props.ball(sway, 0.022, Vector3(sx, 1.75, 0.155), Color("2a2622"), Vector3.ONE, 6)
	Props.box(sway, Vector3(0.12, 0.018, 0.02), Vector3(0, 1.67, 0.16), Color("2a2622"))       # kömürle bıyık
	_sopa_kur(sway)
	Props.cyl(_guard_kol, 0.026, Talim.MAFSAL_KOL + 0.1, Vector3(0, Talim.MAFSAL_KOL * 0.5, 0), WOOD_D, Vector3.ZERO, 6)
	Props.cyl(_guard_kol, 0.022, Talim.MAFSAL_ON + 0.1, Vector3(0, Talim.MAFSAL_KOL, Talim.MAFSAL_ON * 0.5), WOOD_D, Vector3(90, 0, 0), 6)
	Props.box(_guard_bar, Vector3(0.08, 0.08, 0.95), Vector3(0, 0, 0), Color("4a6a9a"))
	Props.box(_guard_bar, Vector3(0.1, 0.1, 0.1), Vector3(0, 0, 0.5), Color("2a2622"))
	set_guard_visual(Duelist.DIR_TOP)
	return d


## Muhafız sopası ensedeki çivide dönen kolun ucunda (Talim.mafsal): _guard_kol döner, sopa ona bağlı gelir
func _sopa_kur(sway: Node3D) -> void:
	_guard_kol = Node3D.new()
	_guard_kol.name = "SopaKolu"
	_guard_kol.position = Vector3(0, 1.53, -0.24)
	sway.add_child(_guard_kol)
	_guard_bar = Node3D.new()
	_guard_bar.position = Vector3(0, Talim.MAFSAL_KOL, Talim.MAFSAL_ON)
	_guard_bar.rotation_degrees = Vector3(0, 90, 0)
	_guard_kol.add_child(_guard_bar)


## Kuklanın muhafız sopası: soldan gelene karşı sol (oyuncunun solu), sağ, ya da başın üstünde yatay. Kukla oyuncuya dönük
## (+z yereli ona bakar): oyuncunun solu yerel -x
func set_guard_visual(dir: int) -> void:
	if _guard_kol == null:
		return
	var a := 0.0
	if dir == Duelist.DIR_LEFT:
		a = PI * 0.5
	elif dir == Duelist.DIR_RIGHT:
		a = -PI * 0.5
	if _guard_tw:
		_guard_tw.kill()
	_guard_tw = _guard_kol.create_tween()
	_guard_tw.tween_property(_guard_kol, "rotation:z", a, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Darbe yedi: kukla vuruşun yönüne sallanır (seken darbede az)
func kukla_hit(dir: int, hard := true) -> void:
	_wobble = 0.35 if hard else 0.12
	_wobble_dir = -1.0 if dir == Duelist.DIR_LEFT else (1.0 if dir == Duelist.DIR_RIGHT else 0.0)
	Audio.sfx_at("tokmak" if hard else "tahta_kilic", kukla_root, -13.0 if hard else -9.0)
	if hard:
		Vfx.dust(self, to_local(kukla_root.global_position) + Vector3(0, 1.2, 0), 0.25)


## Bitirici: kukla kazığından kırılıp devrilir, saman saçılır
func kukla_fall() -> void:
	if kukla_root == null:
		return
	var sw := kukla_root.get_node_or_null("Sway") as Node3D
	if sw == null:
		return
	_wobble = 0.0
	var tw := sw.create_tween()
	tw.tween_property(sw, "rotation:x", -1.38, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Audio.sfx_at("kalas", kukla_root, -7.0)
		Vfx.dust(self, to_local(kukla_root.global_position) + Vector3(0, 0.2, -1.2), 0.6))


## Kukla yerde yatarak başlar (41o: hoca "kuklayı dik" der); saman gövde toprağa gömülmeyecek kadar eğik
func kukla_yatir() -> void:
	var sw := kukla_root.get_node_or_null("Sway") as Node3D if kukla_root else null
	if sw:
		sw.rotation = Vector3(-1.38, 0, 0)


## Kukla yeniden dikilir (bir sonraki talim için). sure 0: hemen
var _dik_tw: Tween

func kukla_raise(sure := 0.5) -> void:
	var sw := kukla_root.get_node_or_null("Sway") as Node3D if kukla_root else null
	if sw == null:
		return
	if _dik_tw and _dik_tw.is_valid():
		_dik_tw.kill()
	if sure <= 0.0:
		sw.rotation = Vector3.ZERO
		return
	_dik_tw = sw.create_tween()
	_dik_tw.tween_property(sw, "rotation", Vector3.ZERO, sure).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	# Talim eden çiftler meydandan uzaklaşmaz (yan adımlarla kayıp gidiyorlardı): evinden 2,5 m'yi geçen geri çekilir
	for d in sparrers:
		if not is_instance_valid(d) or not d.has_meta("home"):
			continue
		var home: Vector3 = d.get_meta("home")
		var off := d.global_position - home
		off.y = 0.0
		if off.length() > 2.5:
			d.global_position -= off.normalized() * minf(off.length() - 2.5, delta * 2.0)
	if kukla_root == null or not is_instance_valid(kukla_root):
		return
	var sw := kukla_root.get_node_or_null("Sway") as Node3D
	if sw == null or sw.rotation.x < -0.3:
		return
	_wobble = move_toward(_wobble, 0.0, delta * 0.6)
	var t := GameState.play_time      # duraklatmada akmaz
	var a := sin(t * 14.0) * _wobble
	sw.rotation.z = a * _wobble_dir if _wobble_dir != 0.0 else 0.0
	sw.rotation.x = -absf(a) * (0.6 if _wobble_dir == 0.0 else 0.25)


# ================================================================ arka planda talim yapan çiftler

## Meydanın kenarında iki asker tahta kılıçla talim eder: gerçek düello yapay zekâsı (yön, siper, karşılama), kan yok,
## can gitmez. at: çiftin ortası (yerel), looks: iki kıyafet.
func add_sparring_pair(local: Vector3, looks: Array, blade: String) -> Array[Duelist]:
	var pair: Array[Duelist] = []
	for i in 2:
		var d := Duelist.new(looks[i], blade, 0.55 + i * 0.1, i == 0)
		d.practice = true
		d.max_hp = 99999.0
		d.hp = d.max_hp
		d.damage = 0.0
		d.set_meta("no_talk", true)
		add_child(d)
		d.global_position = at(local + Vector3(-1.1 + i * 2.2, 0, 0))
		d.set_meta("home", d.global_position)
		pair.append(d)
		sparrers.append(d)
	pair[0].target = pair[1]
	pair[1].target = pair[0]
	for d in pair:
		woodify(d.sword)
	return pair


## Kılıcı tahta kılıca çevirir (talimde gerçek kılıç kullanılmaz)
static func woodify(n: Node) -> void:
	if n == null:
		return
	n.set_meta("tahta", true)      # sesi de tahta (Duelist._tahta)
	# ASCI 44: rakiplerin kılıcı da tahta talim kılıcı modeli (boyanan eski kılıcın üstüne çelik model geliyordu)
	var egri := n.get_parent() != null and str(n.get_parent().get_meta("esya_tur", "sword")) != "spathion"
	if n is Node3D and EsyaModel.k38_el(n as Node3D, "tahta_kilic_egri" if egri else "tahta_kilic_duz") != null:
		n.set_meta("gderi_silah", "tahta")      # kavrama çelik modeli takmasın
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("9a7448")
	m.roughness = 0.9
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m

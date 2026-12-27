class_name IstHalicLiman
extends RefCounted
## Limanlar ve kıyı işleri: Neorion (kumlanmış eski liman), ticaret iskeleleri (skala) + ahşap vinçler + demirli nao,
## balık pazarı. Yerel: merkez kıyı hattının ortası, deniz -z, zemin y=0, rıhtım üstü y=0,4.

const K = preload("res://scripts/world/ist/halic_kit.gd")
const DON := preload("res://scripts/level/donanma.gd")
const MU := preload("res://scripts/level/mutfak.gd")
const QY := 0.4


static func _boat(p: Node3D, pos: Vector3, yaw: float, sc: float, hull_col: Color) -> void:
	DON.kayik_liman(p, pos, yaw, sc * 1.1, hull_col)      # oturaklı, kürekli, halatlı kayık (iki kutu oturaklı boş gövdeydi)
	# katı gövde: suya batmış, rıhtıma yaslı kayık (kutu hacmi; üstü 0,5*sc)
	var sb := Props.solid(p, Vector3(1.4 * sc, 0.62 * sc, 5.0 * sc), pos + Vector3(0, 0.2 * sc, 0), hull_col, Vector3(0, rad_to_deg(yaw), 0))
	sb.visible = false


# =========================== İSKELE ===========================
static func build_iskele(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicIskele"
	host.add_child(root)
	var span := 32.0 + 24.0 * clampf(k, 0.3, 1.0)
	var qz1 := -2.0
	var qz0 := -8.0
	if lod >= 2:
		K.slab(root, -span, span, qz0, qz1, -1.6, QY, Color("a89a80"))
		K.slab(root, -3, 3, qz0 - 20, qz0, 0.0, 0.4, Color("7a5a38"))
		return
	K.slab(root, -span, span, qz0, qz1, -1.6, QY, Color("a89a80"), "flagstone").name = "Rihtim"
	K.sea(root, -span - 20.0, span + 20.0, qz0 - 48.0, qz0, 1.6)
	# Beş iskele (skala): dikdörtgen ahşap, suya 14-20 m
	var jx := [-span * 0.8, -span * 0.4, 0.0, span * 0.4, span * 0.8]
	var jl := [14.0, 20.0, 18.0, 15.0, 12.0]
	for i in 5:
		K.jetty(root, qz0, qz0 - jl[i], jx[i], QY, 2.4)
	# Vinçler: iki ahşap çıkrıklı vinç (insan gücüyle), rıhtım ucunda
	_crane(root, Vector3(-span * 0.6, QY, qz0 + 1.8))
	_crane(root, Vector3(span * 0.6, QY, qz0 + 1.8))
	# Yığınlar
	K.barrel_stack(root, Vector3(-span * 0.25, QY, qz0 + 2.0), 3, 2, 2)
	K.bale_stack(root, Vector3(span * 0.22, QY, qz0 + 2.0), 3, 2, 2)
	K.barrel_stack(root, Vector3(span * 0.95, QY, qz0 + 2.0), 2, 2, 1)
	K.bale_stack(root, Vector3(-span * 0.92, QY, qz0 + 2.0), 2, 1, 3, Color("c9b68a"))
	K.crate_steps(root, Vector3(span * 0.22, QY, qz0 + 2.6 + 2.0), Vector3(0, 0, -1), 2)
	# Demirli nao (iskele 1'in sağında): gövde, direk, seren, toplanmış yelken, halat
	_ship(root, Vector3(jx[1] + 1.2 + 1.5 + 2.1, 0.0, qz0 - 11.0), jx[1])
	# Rıhtıma ve iskelelere şehir tarafı: taş merdiven çıkışı (rıhtım y=0.4 -> zemin 0 -> 2 basamak 0,2)
	# Düşük cephe: rıhtımın şehir yüzü 0,4 m basamak
	K.stair(root, Vector3(0, 0, qz1 + 0.34 * 2), Vector3(0, 0, -1), QY, 3.0, Color("b0a080"))


static func _crane(p: Node3D, pos: Vector3) -> void:
	# Taban kasası + iki dikme + çıkrık tekerleği (insan basar) + yatay kiriş; iki katı dikme arası ≥ 2,4 m
	var base := K.blk(p, Vector3(5.0, 0.6, 4.0), pos + Vector3(0, 0.3, 0), Color("7a5a38"), "wood")
	base.name = "VincTaban"
	(base.get_child(0) as Node3D).visible = false
	# Taban: iki yanda üst üste dört kalın kiriş, üstte kalas döşeme (düz kutuydu)
	var tk: Array = []
	for k in 4:
		var kr := Color("6a4d30").lerp(Color("7f6040"), fposmod(k * 0.37 + pos.x * 0.1, 1.0))
		for sz: float in [-1.0, 1.0]:
			tk.append([Vector3(4.96 - 0.1 * (k % 2), 0.125, 0.2), pos + Vector3(0.05 * (k % 2), 0.066 + k * 0.128, sz * 1.88), kr.darkened(0.06 * (k % 3))])
		for sx: float in [-1.0, 1.0]:
			tk.append([Vector3(0.2, 0.125, 3.9 + 0.08 * (k % 2)), pos + Vector3(sx * 2.38, 0.066 + k * 0.128, 0), kr.darkened(0.05 + 0.05 * (k % 2))])
	for k in 17:
		tk.append([Vector3(0.285, 0.075, 4.02 + 0.05 * sin(k * 2.7)), pos + Vector3(-2.36 + k * 0.295, 0.563, 0.02 * sin(k * 1.9)), Color("7a5a38").lerp(Color("93724a"), fposmod(k * 0.618, 1.0))])
	MU.kalaslar(p, tk)
	var by := pos.y + 0.6
	for s in [-1.0, 1.0]:
		K.blk(p, Vector3(0.4, 6.0, 0.4), pos + Vector3(s * 1.8, by - pos.y + 3.0, -1.2), K.TIMBER_D, "wood")
		K.blk(p, Vector3(0.4, 6.0, 0.4), pos + Vector3(s * 1.8, by - pos.y + 3.0, 1.2), K.TIMBER_D, "wood")
	# Çark, kol, çatı, halat ve yük: tek ağ (halka, altı kutu kol ve çubuk ipti)
	DON.vinc(p, Vector3(pos.x, by, pos.z), K.TIMBER)


static func _ship(p: Node3D, pos: Vector3, plank_x: float) -> void:
	# Gemi iskeleye paralel (boyu z ekseninde), iskele kenarından 1,5 m açıkta; gemiden iskeleye 1,6 m'lik tahta köprü
	var ship := Node3D.new()
	ship.position = pos
	p.add_child(ship)
	# ASCI 44: gövde gerçek boyunda örülür (tahta eni doğru çıksın), köke küçültülerek asılır
	var ks: Array = []
	for q: Array in [[-2.9, 0.2, 1.1, -0.05], [-2.0, 0.7, 0.75, -0.34], [0.0, 0.85, 0.66, -0.42], [2.0, 0.7, 0.74, -0.36], [2.8, 0.4, 0.95, -0.22]]:      # karina suyun (-0,35) 1,1 m altında; başı ve kıçı havadaydı
		ks.append({"z": q[0] * 3.4, "w": q[1] * 3.4, "top": q[2] * 3.4, "bottom": q[3] * 3.4})
	DON.nao(ship, ks, 0.6 * 3.4)      # güverte, ambar, ırgat, sarılı yelkenler, çarmıh (kutu kasaralar ve çubuk direklerdi)
	var deck_top := 0.6 * 3.4
	var hull_block := Props.solid(p, Vector3(4.2, deck_top + 0.5, 18.0), pos + Vector3(0, (deck_top - 0.5) * 0.5, 0.0), Color("5a3a22"))
	hull_block.visible = false
	# Kıç kasarası (katı, 0,7 m): güverteden yükselir
	Props.solid(p, Vector3(3.0, 0.7, 3.6), pos + Vector3(0, deck_top + 0.35, 6.4), Color("6a4a2c"))
	# Tahta köprü: iskele kenarından (x = plank_x + 1,0) güverteye
	var gx := plank_x + 1.1
	Props.ramp(p, Vector3(gx, QY, pos.z + 1.0), Vector3(gx + 2.3, deck_top, pos.z + 1.0), 1.6, Color("7a5a38"))


static func perches_iskele(k: float) -> Array:
	var span := 32.0 + 24.0 * clampf(k, 0.3, 1.0)
	return [Vector3(-span * 0.6, 0.6 + 6.0 + 0.2, -8.0 + 1.8), Vector3(span * 0.6, 0.6 + 6.0 + 0.2, -8.0 + 1.8)]


static func climbs_iskele(k: float) -> Array:
	var span := 32.0 + 24.0 * clampf(k, 0.3, 1.0)
	return [[Vector3(span * 0.22, QY, -8.0 + 2.6 + 2.4), Vector3(span * 0.22, QY + 1.0, -8.0 + 2.0 - 0.3), "sandik"],
		[Vector3(-span * 0.4, QY, -8.5), Vector3(-span * 0.4, QY, -16.0), "basamak"]]


# =========================== NEORİON ===========================
static func build_neorion(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicNeorion"
	host.add_child(root)
	var w := 22.0 + 18.0 * clampf(k, 0.3, 1.0)
	var d := 20.0 + 12.0 * clampf(k, 0.3, 1.0)
	# Limanın çevresi: taş rıhtım halkası (3 m genişlik, 0,4 yüksek); havuz içi: yarısı kumla dolmuş (zeminle aynı), yarısı sığ su
	var ring_w := 3.0
	# Denize açılan ağız: kuzey rıhtımında, doğu (sulu) havuzun önünde 10 m; üçüncü tersane girişinin batısında
	var ag1 := w * 0.7 - 3.2
	var ag0 := ag1 - 10.0
	if lod >= 2:
		# uzakta da havuz: rıhtım kolları, batıda kum, doğuda su (eskiden dolu taş platformdu)
		var rk := Color("a89a80")
		K.slab(root, -w - ring_w, ag0, -d - ring_w, -d, -1.6, QY, rk)
		K.slab(root, ag1, w + ring_w, -d - ring_w, -d, -1.6, QY, rk)
		for s: float in [-1.0, 1.0]:
			K.slab(root, minf(s * w, s * (w + ring_w)), maxf(s * w, s * (w + ring_w)), -d, d, -1.6, QY, rk)
		K.slab(root, -w, 0.0, -d, d, -1.6, -0.02, Color("c9b88a"))
		K.slab(root, 0.0, w, -d, d, -1.7, -0.3, K.WATER)
		K.slab(root, ag0, ag1, -d - ring_w, -d, -1.7, -0.3, K.WATER)
		return
	# kuzey (deniz) ve iki yan rıhtım; güney şehir tarafı açık
	K.slab(root, -w - ring_w, ag0, -d - ring_w, -d, -1.6, QY, Color("a89a80"), "flagstone").name = "RihtimKuzey"
	K.slab(root, ag1, w + ring_w, -d - ring_w, -d, -1.6, QY, Color("a89a80"), "flagstone").name = "RihtimKuzeyDogu"
	K.slab(root, ag0, ag1, -d - ring_w, -d, -1.7, -0.9, Color("6a6a5a"), "cobble").name = "TabanAgiz"
	DON.liman_suyu(root, Vector2(ag1 - ag0, ring_w), Vector3((ag0 + ag1) * 0.5, -0.32, -d - ring_w * 0.5))
	K.slab(root, -w - ring_w, -w, -d, d, -1.6, QY, Color("a89a80"), "flagstone").name = "RihtimBati"
	K.slab(root, w, w + ring_w, -d, d, -1.6, QY, Color("a89a80"), "flagstone").name = "RihtimDogu"
	# Havuz tabanı: batı yarı kumla dolu (y -0,05, yürünür), doğu yarı sığ su (-0,9)
	K.slab(root, -w, 0.0, -d, d, -1.6, -0.02, Color("c9b88a"), "rubble").name = "KumBati"
	K.slab(root, 0.0, w, -d, d, -1.7, -0.9, Color("6a6a5a"), "cobble").name = "TabanDogu"
	DON.liman_suyu(root, Vector2(w, d * 2.0), Vector3(w * 0.5, -0.3, 0))
	K.sea(root, -w - ring_w, w + ring_w, -d - ring_w - 40.0, -d - ring_w, 1.6)
	# Rıhtım uçlarından basamaklar: şehir yüzünden sığ kumsala çıkış
	# Kum üzerinde çekilmiş kayıklar ve yarı gömülü bir eski teknenin iskeleti
	_boat(root, Vector3(-w * 0.55, 0.0, -d * 0.35), 0.6, 1.2, Color("5a3a22"))
	_boat(root, Vector3(-w * 0.25, 0.0, d * 0.2), 2.4, 1.1, Color("6a4a2c"))
	_boat(root, Vector3(w * 0.45, -0.2, -d * 0.3), 1.6, 1.4, Color("5a3a22"))
	# Eski tonoz kalıntısı: kuzey rıhtımda kırık kemerli tersane girişleri (3 kemer, alçak katı duvar)
	# (ayaklar rıhtımın deniz yanında: havuz yanında 1,4 m'lik yürüme payı kalır)
	var az := -d - ring_w + 0.8
	for i in 3:
		var ax := -w * 0.7 + i * w * 0.7
		K.blk(root, Vector3(1.2, 4.0 - i * 0.6, 1.6), Vector3(ax - 2.0, 2.0 - i * 0.3, az), Color("b8a888"), "ashlar").name = "TersaneAyak"
		K.blk(root, Vector3(1.2, 4.0 - i * 0.6, 1.6), Vector3(ax + 2.0, 2.0 - i * 0.3, az), Color("b8a888"), "ashlar").name = "TersaneAyak"
		Props.box(root, Vector3(5.3, 0.5, 1.7), Vector3(ax, 4.25 - i * 0.6, az), Color("a99a7c"))
	# Yığılmış tomruk ve tahta (tersane malzemesi): iki katı yığın, ağ ve halat kangalları
	var tk: Array = []      # istif edilmiş kalaslar (üç düz kutuydu; çarpışmaları aynen)
	for t: Array in [[Vector3(5.0, 0.7, 1.6), Vector3(-w * 0.2, 0.35, d * 0.7)], [Vector3(4.0, 0.7, 1.4), Vector3(-w * 0.2, 1.05, d * 0.7)], [Vector3(2.0, 0.5, 1.2), Vector3(-w * 0.2 - 3.2, 0.25, d * 0.7)]]:
		var tb0: Vector3 = t[0]
		var tm: Vector3 = t[1]
		var gv := K.blk(root, tb0, tm, Color("7a5a38"), "wood")
		gv.name = "TahtaYigin"
		(gv.get_child(0) as Node3D).visible = false
		var ks := int(round(tb0.y / 0.1))
		var es := int(round(tb0.z / 0.27))
		for y in ks:
			for e in es:
				var q := (y * 5 + e * 3) % 7
				tk.append([Vector3(tb0.x - 0.05 * q, tb0.y / ks - 0.012, tb0.z / es - 0.014), tm + Vector3(0.05 * (q % 3 - 1), -tb0.y * 0.5 + (y + 0.5) * tb0.y / ks, -tb0.z * 0.5 + (e + 0.5) * tb0.z / es), Color("86663e").darkened(0.045 * q)])
	MU.kalaslar(root, tk)
	for j in 5:
		Stage.rope_coil(root, Vector3(-w * 0.8 + j * 1.2, 0.0, d * 0.45), 0.3, 3.0, 0.03)
	# Yarı gömülü eski teknenin omurgası ve kaburgaları (kumda; altı dik çubuktu)
	DON.batik(root, Vector3(-w * 0.45 + 2.0, 0.0, -d * 0.7), 0.5, 6.4, 5)
	# Moloz ve ot
	var mol: Array = []
	for j in 14:
		var rx := -w + 1.0 + fmod(j * 5.3, w - 2.0)
		for q in 3:
			mol.append([Vector3(rx + 0.34 * sin(j + q * 2.1), -0.02, -d + 2.0 + fmod(j * 3.1, d * 1.6) + 0.34 * cos(j * 2.0 + q * 2.1)), [0.46, 0.27, 0.17][q], (j + q) % 4 == 0])
	var mr := RandomNumberGenerator.new()
	mr.seed = 1454
	preload("res://scripts/level/moloz.gd").serp(root, mol, mr)
	# Bağlama babaları
	var xf: Array = []
	for i in 8:
		var bx := -w + i * (2.0 * w) / 7.0
		if bx < ag0 - 0.3 or bx > ag1 + 0.3:
			xf.append(Transform3D(Basis.IDENTITY, Vector3(bx, QY + 0.22, -d - 0.4)))
	K.multi(root, K.cyl_mesh(0.12, 0.44, 6), xf, K.TIMBER_D, "wood")


static func perches_neorion(k: float) -> Array:
	var w := 22.0 + 18.0 * clampf(k, 0.3, 1.0)
	var d := 20.0 + 12.0 * clampf(k, 0.3, 1.0)
	return [Vector3(-w * 0.7, 4.5, -d - 2.2)]      # ilk tersane girişinin üst taşı


static func climbs_neorion(k: float) -> Array:
	var w := 22.0 + 18.0 * clampf(k, 0.3, 1.0)
	var d := 20.0 + 12.0 * clampf(k, 0.3, 1.0)
	return [[Vector3(-w - 4.0, QY, d * 0.5), Vector3(-w + 1.0, QY, d * 0.5), "basamak"]]


# =========================== BALIK PAZARI ===========================
## Balık pazarının düzlüğü: 48 × 16 m tek düzey (yamaca gömülüydü); yükseklik meydanın ortasından
static func teras_balik(k: float) -> Array:
	var w := 16.0 + 6.0 * clampf(k, 0.3, 1.0)
	var out: Array = []
	for i in 7:
		out.append([lerpf(-w + 4.0, w - 4.0, i / 6.0), 7.0, 9.0, 0.0, 7.0])
	return out


static func build_balik(host: Node3D, k: float, lod: int) -> void:
	var root := Node3D.new()
	root.name = "HalicBalik"
	host.add_child(root)
	root.position.y = K.zem(host, 0.0, 7.0)
	var w := 16.0 + 6.0 * clampf(k, 0.3, 1.0)
	var tcols := [Color("a8402a"), Color("3a5a8a"), Color("c8a030"), Color("5a7a3a"), Color("c8a0a0")]
	if lod >= 2:
		# uzakta da açık pazar: taş zemin, altı tezgâh ve gölgelik, ortada balık havuzu (eskiden 3 m'lik dolu blok)
		K.slab(root, -w - 2.0, w + 2.0, -1.0, 15.0, -K.TEMEL, 0.06, Color("8f8e84"))
		K.slab(root, -2.0, 2.0, 6.0, 8.0, 0.0, 0.96, Color("b4a384"))
		for i in 6:
			var ux := -w + 3.0 + (i % 3) * (w * 2.0 - 6.0) / 2.0
			var uz := 3.0 + (i / 3) * 7.0
			K.slab(root, ux - 1.5, ux + 1.5, uz - 0.55, uz + 0.55, 0.0, 0.95, Color("8a6a40"))
			K.slab(root, ux - 1.55, ux + 1.55, uz - 0.95, uz + 0.95, 2.45, 2.6, tcols[i % 5].lerp(Color("8a7a60"), 0.2))
		return
	# Islak taş meydan
	K.slab(root, -w - 2.0, w + 2.0, -1.0, 15.0, -K.TEMEL, 0.06, Color("8f8e84"), "flagstone").name = "PazarZemin"      # yamaç yanında altı görünüyordu
	for i in 6:
		var sx := -w + 3.0 + (i % 3) * (w * 2.0 - 6.0) / 2.0
		var sz := 3.0 + (i / 3) * 7.0
		_stall(root, Vector3(sx, 0.06, sz), tcols[i % 5])
	# Merkezde taş balık havuzu/tezgâhı (sağlam, tırmanılır 0,9 yüksek)
	var tank := K.blk(root, Vector3(4.0, 0.9, 2.0), Vector3(0, 0.51, 7.0), Color("b4a384"), "ashlar")
	tank.name = "BalikTezgah"
	var tb: RefCounted = MU.Boya.new()
	for s: float in [-1.0, 1.0]:
		MU.mal(tb, root, Vector3(s * 0.95, 0.97, 7.0), "balik", -s, 61 + int(s))
	tb.kur(root, "HavuzBaligi")
	# Kurutma ağları: iki direk + ağ sırası
	for s in [-1.0, 1.0]:
		Props.cyl(root, 0.09, 3.0, Vector3(s * (w - 1.0), 1.5, 12.5), K.TIMBER_D, Vector3.ZERO, 6)
	for j in 5:
		Props.cyl(root, 0.06, 2.95, Vector3(-w + 1.0 + (j + 0.5) * (w * 2.0 - 2.0) / 5.0, 1.48, 12.62), K.TIMBER_D, Vector3.ZERO, 7)
	DON.balik_agi(root, Vector3(-w + 1.0, 2.95, 12.5), Vector3(-0.6, 2.95, 12.5), 1.7, 3)
	DON.balik_agi(root, Vector3(0.6, 2.95, 12.5), Vector3(w - 1.0, 2.95, 12.5), 1.5, 8)
	# Tabure/sepet/leğen
	for j in 7:
		if MU.esya(root, ["esya_sepet", "esya_kova", "esya_sepet"][j % 3], Vector3(-w + 1.5 + j * 4.0, 0.06, 1.2 + (j % 3) * 0.7), Vector3(0.5, 0.42, 0.5), j * 50.0) == null:
			Props.cyl(root, 0.32, 0.3, Vector3(-w + 1.5 + j * 4.0, 0.21, 1.2 + (j % 3) * 0.7), Color("a07a44"), Vector3.ZERO, 8, 0.26)


static func _stall(p: Node3D, pos: Vector3, awn: Color) -> void:
	# Tezgâh (katı, 0,9 yüksek) + 4 direk + kumaş tente (3 m üstte) + sepetler
	var tb := K.blk(p, Vector3(3.0, 0.9, 1.1), pos + Vector3(0, 0.45, 0), Color("8a6a40"), "wood")
	tb.name = "Tezgah"
	(tb.get_child(0) as Node3D).visible = false
	# Kalın tahta üst, önü yarıya dek tahta perdeli, altı açık sehpa (düz kutuydu)
	var tk: Array = []
	for k in 4:
		tk.append([Vector3(3.0 + 0.04 * sin(k * 2.3), 0.055, 0.268), pos + Vector3(0.015 * sin(k * 5.1), 0.872, -0.41 + k * 0.274), Color("8a6a40").lerp(Color("a5835a"), fposmod(k * 0.618, 1.0))])
	for sx: float in [-1.36, 0.0, 1.36]:
		for sz: float in [-0.42, 0.42]:
			tk.append([Vector3(0.1, 0.85, 0.1), pos + Vector3(sx, 0.425, sz), Color("5e4329")])
		tk.append([Vector3(0.09, 0.09, 0.94), pos + Vector3(sx, 0.79, 0), Color("664a2e")])
		tk.append([Vector3(0.07, 0.07, 0.9), pos + Vector3(sx, 0.2, 0), Color("5a4028")])
	for k in 3:
		for sz: float in [-0.485, 0.485]:
			tk.append([Vector3(2.9 - 0.03 * k, 0.15, 0.026), pos + Vector3(0.01 * k, 0.75 - k * 0.162, sz), Color("7a5c3a").lerp(Color("957650"), fposmod(k * 0.37 + sz, 1.0))])
	MU.kalaslar(p, tk)
	# Sarkık çizgili bez gölgelik, buz gibi dizili balık, dibinde kova (dört çubuk, levha tente ve altı kutuydu)
	var th := int(pos.x * 7.0 + pos.z * 3.0)
	MU.golgelik(p, pos, Vector2(3.1, 1.9), awn.lerp(Color("8a7a60"), 0.2), -1.0, th)
	var b: RefCounted = MU.Boya.new()
	MU.mal(b, p, pos + Vector3(0, 0.905, 0.0), "balik", -1.0, th)
	MU.dip(b, p, pos + Vector3(1.9, 0, -0.9), "balik", th)
	b.kur(p, "Balik")


static func perches_balik(k: float) -> Array:
	return [Vector3(0, 0.96 + 0.05, 7.0)]


static func climbs_balik(k: float) -> Array:
	return [[Vector3(0, 0, 4.4), Vector3(0, 0.96, 6.3), "basamak"]]

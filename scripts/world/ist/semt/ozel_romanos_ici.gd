extends RefCounted
## ROMANOS KAPISI İÇİ, özel kurucu (kanca-1a, yazan S1 Kol B): çiğnenmiş toprak, gülle izleri, sura yaslanmış baraka, zırh
## onaran, ok ve su yeri, yaralı köşesi, Ceneviz ve kartallı sancak. Bitki yok: hub dairesindeki bostan, bağ ve buğday
## yamalarının çizimi kapanır (çarpışmaları durur). Ortak işlevler ozel_lykos.gd'de.
## Yerler HUB YERELİNDE yazılır (SurHub.hub_v2: +x sura doğru); dünya = MERKEZ + X·lx + Z·lz.
## Bölümler (6b, 7b, 8y, 10h, 12b, 31o, 26) bu alanı kendileri kurar: IstBaglama'nın sildiği yere hiçbir şey dizilmez.
## 31o'da cadde P6'nındır: bu kurucu o bölümde hiç çalışmaz.

const O := preload("res://scripts/world/ist/semt/ozel_lykos.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kumas := preload("res://scripts/world/ist/kumas.gd")

const SEMT := "Romanos kapısı içi"
const BOLUM := []
const DUNYA := "v2"
const PARCA := ["esya_cuval_a", "esya_cuval_b", "esya_kup_dik", "esya_kup_a", "esya_araba_a", "esya_tahta_b", "esya_kiris_a", "esya_mesale_ayak",
	"esya_bez_mavi", "esya_bez_kirmizi", "esya_sepet_a", "esya_tas_d", "esya_tas_f", "esya_teker_yatik", "bostan_gubre"]

const MERKEZ := Vector2(-1660.161, -296.244)
const X := Vector2(-0.9506, -0.3104)
const Z := Vector2(0.3104, -0.9506)
const YARICAP := 47.0
const SUR_YUZU := 32.2               # iç surun şehir yüzü (hub yereli x; ışınla ölçüldü: 32,25–32,50)

const CUKUR := [[7.5, -11.5, 0, 1.0], [13.0, -7.0, 1, 0.8], [20.5, -21.0, 2, 1.25], [15.5, -31.0, 0, 0.9], [-3.0, -13.0, 1, 0.75], [24.5, 9.5, 2, 1.1], [11.0, 21.0, 0, 1.0],
	[4.5, 24.0, 1, 0.8], [22.0, 33.0, 2, 1.2], [-19.0, 1.0, 0, 0.8], [26.0, -40.0, 1, 1.1]]
## [lx, lz, dönüş° (hub yereline göre), ne, çeşit]
const YAPI := [
	[32.1, 35.0, 0, "baraka", 0], [32.1, -63.0, 0, "baraka", 1], [32.1, -71.0, 0, "baraka", 0], [-0.5, -19.0, -20, "zirhci", 0],
	[-9.0, -33.5, -60, "barinak", 0], [-8.0, -39.5, 30, "barinak", 1], [0.0, 10.5, 75, "barinak", 2], [0.0, 29.5, 200, "barinak", 1],
	[0.0, 20.0, 120, "zirhci", 0],
]
## [parça, lx, lz, dönüş°, katı mı, ölçek]
const ESYA := [
	["esya_cuval_a", -7.4, -32.0, 121, false, 1.1], ["esya_cuval_a", -5.4, -31.2, 303, false, 1.1], ["esya_cuval_b", -4.4, -31.9, 278, false, 1.1], ["esya_kup_dik", -10.4, -31.4, 0, true, 1.1],
	["esya_kup_dik", -10.6, -29.0, 40, true, 0.95], ["esya_kiris_a", 0.3, -21.9, 70, false, 1.0], ["esya_mesale_ayak", -0.7, -23.2, 0, true, 1.0], ["esya_sepet_a", -7.3, -17.2, 0, false, 1.2],
	["esya_bez_mavi", -5.3, -39.5, 30, false, 1.0], ["esya_bez_kirmizi", -10.2, -37.3, 80, false, 1.0], ["esya_kup_dik", -4.9, -44.4, 0, true, 1.0], ["esya_kup_a", 2.4, 11.0, 0, false, 1.2],
	["esya_mesale_ayak", 2.2, 8.5, 0, true, 1.0], ["esya_araba_a", -7.5, -8.5, 25, true, 1.25], ["esya_teker_yatik", -7.0, -5.5, 0, false, 1.1], ["esya_tas_d", 25.6, 27.4, 320, false, 1.66],
	["esya_tas_d", -31.4, -24.4, 132, false, 1.64], ["esya_tas_d", 17.0, 24.6, 7, false, 1.74], ["esya_tas_d", 30.1, 12.8, 154, false, 1.82], ["esya_tas_f", 1.8, -23.2, 187, false, 1.28],
	["esya_tahta_b", -35.3, 17.1, 273, false, 1.67], ["esya_tas_d", -28.0, -17.2, 143, false, 1.99], ["esya_tahta_b", -5.1, -8.1, 277, false, 1.92], ["esya_tas_f", -28.0, -9.2, 324, false, 1.87],
	["esya_tas_d", -16.6, -8.3, 246, false, 1.88], ["esya_tas_d", 17.1, -0.8, 210, false, 1.92],
]
const SANCAK := [[30.0, -59.0, 0], [30.0, 39.0, 1], [1.5, -18.0, 0], [-1.6, 7.1, 1]]


static func yer(lx: float, lz: float) -> Vector2:
	return MERKEZ + X * lx + Z * lz


static func kur(kok: Node3D, bolum: String) -> void:
	if bolum.begins_with("31"):
		return
	for d: Dictionary in IstSehir.sokak.doku:
		if String(d["tur"]) in ["bostan", "bag", "bugday"] and (d["c"] as Vector2).distance_to(MERKEZ) < YARICAP:
			var id := _yama_kimligi(d)
			if id != "":
				Kur.gizle(id)
	toprak(kok)
	for c: Array in CUKUR:
		var p := yer(c[0], c[1])
		if not Kur.bolumun_alaninda(Vector3(p.x, 0, p.y)):
			O.koy_yer(kok, SEMT, "gulle_izi_%d_%d" % [int(c[0]), int(c[1])], O.gulle_izi_agi(int(c[2])), p.x, p.y, float(c[0]) * 31.0, [], 1.0, float(c[3]))
	for n in YAPI.size():
		var y: Array = YAPI[n]
		var p := yer(y[0], y[1])
		# yerel dönüş: hub'ın +x'i dünyada 71,9°'lik yönün tersidir; 0° = önü şehre bakar
		var yaw := 71.92 + float(y[2])
		match String(y[3]):
			"baraka":
				O.koy_yer(kok, SEMT, "romanos_baraka_%d" % n, O.baraka_agi(int(y[4])), p.x, p.y, yaw, O.BARAKA_KUTU)
			"barinak":
				O.koy_yer(kok, SEMT, "romanos_barinak_%d" % n, O.barinak_agi(int(y[4])), p.x, p.y, yaw, O.BARINAK_KUTU)
			"zirhci":
				O.koy_yer(kok, SEMT, "romanos_zirhci_%d" % n, O.zirhci_agi(), p.x, p.y, yaw, O.ZIRHCI_KUTU)
	var l: Array = []
	for e: Array in ESYA:
		var p := yer(e[1], e[2])
		l.append([e[0], p.x, p.y, 71.92 + float(e[3]), e[4], e[5] if e.size() > 5 else 1.0])
	O.yerlestir(kok, SEMT, l)
	for s: Array in SANCAK:
		var p := yer(s[0], s[1])
		if O.Bayrak.arsa_acik() and not Kur.bolumun_alaninda(Vector3(p.x, 0, p.y)):
			sancak(kok, Vector3(p.x, O.zem(p.x, p.y), p.y), int(s[2]))


static func _yama_kimligi(d: Dictionary) -> String:
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]).begins_with("doku_" + String(d["tur"]) + "_") and Vector2(it["pos"].x, it["pos"].z).distance_to(d["c"]) < 0.5:
			return it["id"]
	return ""


## Çiğnenmiş toprak: daire içinde ev olmayan her yer, sokağın kendi toprak malzemesiyle (IstMahalleDoku._zm[1]; açık semtte
## P10). Köşe rengi tür rengidir: kurak toprak, ayak izinden kararan yollar; kenarı otun altına iner.
static func toprak(kok: Node3D) -> void:
	var md := IstMahalleDoku.aktif
	if md == null or not is_instance_valid(md) or md._zm.size() < 2:
		return
	var y0 := O.zem(MERKEZ.x, MERKEZ.y)
	var sk := IstSehir.sokak
	var A := 2.0
	var n := int(YARICAP / A) + 1
	var no := {}
	var v := PackedVector3Array()
	var c3 := PackedColorArray()
	var ix := PackedInt32Array()
	for j in range(-n, n):
		for i in range(-n, n):
			var c := MERKEZ + Vector2(i + 0.5, j + 0.5) * A
			if c.distance_to(MERKEZ) > YARICAP - 3.0 * O.dalga(c.x, c.y, 7.0, 101) or sk.cell(c.x, c.y) in [2, 4] or Kur.bolumun_alaninda(Vector3(c.x, 0, c.y)):
				continue
			var ii: PackedInt32Array = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				if not no.has(q):
					var p := MERKEZ + Vector2(q) * A
					var kenar := 0
					for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						var h := p + k
						if h.distance_to(MERKEZ) > YARICAP - 3.0 * O.dalga(h.x, h.y, 7.0, 101) or sk.cell(h.x, h.y) in [2, 4]:
							kenar += 1
					p += Vector2(O.h2(p.x, p.y, 102) - 0.5, O.h2(p.x, p.y, 103) - 0.5) * 1.1
					no[q] = v.size()
					v.append(Vector3(p.x - MERKEZ.x, O.zem(p.x, p.y) + (0.02 if kenar == 0 else -0.05) - y0, p.y - MERKEZ.y))
					c3.append((IstMahalleDoku.R_TOPRAK as Color).lerp(IstMahalleDoku.R_CAMUR, 0.2 + 0.7 * smoothstep(0.35, 0.8, O.dalga(p.x, p.y, 7.0, 104))))
				ii.append(no[q])
			ix.append_array([ii[0], ii[1], ii[2], ii[0], ii[2], ii[3]])
	O.toprak_agi(kok, "romanos_toprak", SEMT, Vector3(MERKEZ.x, y0, MERKEZ.y), v, c3, ix)


## Sancak: 5,6 m direk; 0 Ceneviz (ak üstünde al haç), 1 Palaiologos kartalı (al üstünde sarı)
static func sancak(kok: Node3D, o: Vector3, tur: int) -> void:
	var g := O.Ag.new()
	O.direk(g, Vector3(0, -0.2, 0), Vector3(0, 5.6, 0), 0.055, 0.035, 7, 15)
	O.direk(g, Vector3(0, 5.58, 0), Vector3(0, 5.86, 0), 0.05, 0.004, 5, 21, 0, 0.6)
	for i in 5:
		var a := TAU * i / 5.0
		O.tahta(g, Transform3D(Basis.from_euler(Vector3(0.2, a, 0.1)), Vector3(cos(a) * 0.2, 0.08, sin(a) * 0.2)), Vector3(0.26, 0.2, 0.2), 0, 0, 0.5, _r(i), 0.03)
	O.koy_ag(kok, SEMT, "sancak_direk_%d" % int(o.x * 10.0), g.ag(), Transform3D(Basis(), o), [[0.0, 2.8, 0.0, 0.24, 5.6, 0.24]])
	var yama: Array = []
	if tur == 0:
		yama = [[0.0, 0.41, 1.0, 0.59, Color("a02a2c")], [0.42, 0.0, 0.56, 1.0, Color("a02a2c")]]
	else:
		var s := ["..##....##..", ".#.##..##.#.", "....#..#....", "#...####...#", "##.######.##", "############", "############", "##.######.##", "#..######..#", "....####....", "...#.##.#...", "..#..##..#.."]
		for j in s.size():
			var i := 0
			while i < 12:
				var b := i
				while i < 12 and s[j][i] == "#":
					i += 1
				if i > b:
					yama.append([0.14 + b * 0.06, 0.12 + j * 0.064, 0.14 + i * 0.06, 0.12 + (j + 1) * 0.064, Color("c79a3c")])
				i += 1
	var k := Node3D.new()
	k.name = "Sancak"
	k.position = o
	O.isaretle(k, SEMT)
	kok.add_child(k)
	Kumas.bayrak(k, Vector3(0, 5.5, 0), Vector3.RIGHT, 1.7, 1.15, Color("e6dfcc") if tur == 0 else Color("7e2224"), yama, 8)


static func _r(t: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 900 + t
	return r

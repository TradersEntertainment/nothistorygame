class_name IstGalataSur
extends RefCounted
## Galata kara surları: çift burçlu kapı, mazgallı yürüme yolu, dışında kuru hendek ve karşı sırt (kontrskarp).
## Sur kuzeye (-z) bakar; iç yüz güneyde (+z). Hendek tabanı zemin düzeyindedir, karşı kıyı sırt olarak yükselir
## (zemin düzlemini oymak yerine): kapı önünde sırt açıktır.
const O := preload("res://scripts/world/ist/galata_ortak.gd")
const KANAT := preload("res://scripts/world/ist/kapi_kanat.gd")


## Kapı gövdesinin hat boyunca boyu (uç burçlar içinde): şehir kurucusu suru bu kadar keser
static func boy(k: float) -> float:
	return 2.0 * (maxf(26.0 * k, 17.0) + maxf(7.0 * k, 4.6))


## Yürüme yolunun yüksekliği ve kalınlığı: komşu sur dilimi buna uyar
static func yol(k: float) -> Vector2:
	return Vector2(maxf(10.0 * k, 5.5), maxf(3.2 * k, 2.6))


static func build(h: Node3D, k: float, lod: int, out: Dictionary) -> void:
	var t := maxf(3.2 * k, 2.6)                 # sur kalınlığı (yürüme yolu ≥ 1,4 m)
	var Hw := maxf(10.0 * k, 5.5)
	var E := maxf(26.0 * k, 17.0)               # uç burca kadar yarı uzunluk (kenar 84,7 m: gövde 66 m, iki yanı sura bağlanır)
	var tw := maxf(7.0 * k, 4.6)                # burç kenarı
	var gate := 3.2
	var gh := 3.4
	var wm := maxf(8.0 * k, 5.0)                # hendek genişliği
	var dep := maxf(3.5 * k, 1.8)               # karşı sırt yüksekliği
	var xs := -E * 0.5                          # iç merdiven x'i
	var n := ceili(Hw / 0.3)
	var sb := Vector3(xs, 0, t * 0.5 + n * 0.36)
	out["climbs"].append([Vector3(xs, 0, sb.z + 0.5), Vector3(xs, Hw, t * 0.5 + 0.18), "basamak"])
	out["perches"].append(Vector3(-E, Hw + tw * 0.0 + 1.15, -t * 0.5 + 0.25))
	out["perches"].append(Vector3(E, Hw + 1.15, -t * 0.5 + 0.25))
	if lod >= 3:
		return
	if lod == 1 or lod == 2:
		O.sol(h, Vector3(2 * E, Hw, t), Vector3(0, 0, 0), O.STONE)
		for sx: float in [-E, E, -gate * 0.5 - tw * 0.5, gate * 0.5 + tw * 0.5]:
			O.sol(h, Vector3(tw, Hw + 2.0, tw), Vector3(sx, 0, -tw * 0.3), O.STONE_D)
		return
	# --- sur gövdesi: kapı aralığının iki yanı + lento
	for s: float in [-1.0, 1.0]:
		var x0 := gate * 0.5
		var ln := E - x0
		O.sol(h, Vector3(ln, Hw, t), Vector3(s * (x0 + ln * 0.5), 0, 0), O.STONE, "ashlar")
	O.sol(h, Vector3(gate, Hw - gh, t), Vector3(0, gh, 0), O.STONE, "ashlar")
	# kemer sövesi ve kapı kanatları: Galata tarafsızdı, kapısı gündüz iki yana da açıktı; kanatlar geçidin duvarına yaslı
	O.vis(h, Vector3(gate + 0.6, 0.35, t + 0.3), Vector3(0, gh - 0.1, 0), O.LIGHT, "ashlar")
	KANAT.kur(h, Vector3(0, 0, -t * 0.5 + 0.35), 0.0, gate, gh - 0.1, false, 0, 53.0)
	# --- sur üstü: dış parapet (katı, 1,1 m) + mazgal; iç korkuluk merdivende açık. İkisi de kapı burçlarının üstünde kesilir
	# (burcun kendi korkuluğu var; yol burcun tepesine açılır)
	var py := Hw
	var tb := gate * 0.5 + tw
	var mer: Array = []
	for pr: Vector2 in [Vector2(-E, -tb), Vector2(-gate * 0.5, gate * 0.5), Vector2(tb, E)]:
		var ln := pr.y - pr.x
		O.sol(h, Vector3(ln, 1.1, 0.5), Vector3((pr.x + pr.y) * 0.5, py, -t * 0.5 + 0.25), O.STONE, "ashlar")
		var nm := maxi(int(ln / 1.8), 1)
		for i in nm:
			mer.append(Transform3D(Basis(), Vector3(pr.x + (i + 0.5) * ln / nm, py + 1.1 + 0.4, -t * 0.5 + 0.25)))
	O.mm(h, Vector3(0.9, 0.8, 0.5), mer, O.STONE, "ashlar")
	for pr: Vector2 in [Vector2(-E, xs - 1.0), Vector2(xs + 1.0, -tb), Vector2(-gate * 0.5, gate * 0.5), Vector2(tb, E)]:
		if pr.y - pr.x > 0.3:
			O.sol(h, Vector3(pr.y - pr.x, 1.0, 0.4), Vector3((pr.x + pr.y) * 0.5, py, t * 0.5 - 0.2), O.STONE_D, "ashlar")
	# --- burçlar: kapının iki yanı + uç burçlar, düz katı tepe (yürüme yoluyla aynı düzeyde) + mazgal
	var tx: Array = [-gate * 0.5 - tw * 0.5, gate * 0.5 + tw * 0.5, -E - tw * 0.5 + 0.0, E + tw * 0.5]
	for x: float in tx:
		var tz := -(t * 0.5 + tw * 0.5) + t * 0.5 + 0.0
		O.sol(h, Vector3(tw, Hw, tw + t * 0.5), Vector3(x, 0, -tw * 0.25 - t * 0.0), O.STONE, "ashlar")
		var g := Node3D.new()
		g.position = Vector3(x, Hw + 0.0, -tw * 0.25)
		h.add_child(g)
		# korkuluk dört yanı dolaşır; yürüme yolunun geçtiği yerde (surun eni) iki yan açık kalır: sur baştan sona yürünür
		var yd := (tw + t * 0.5) * 0.5
		var y0 := tw * 0.25 - t * 0.5 + 0.5          # yolun iki kıyısı (burcun kendi ekseninde)
		var y1 := tw * 0.25 + t * 0.5 - 0.4
		O.sol(g, Vector3(tw, 1.1, 0.5), Vector3(0, 0, -yd + 0.25), O.STONE, "ashlar")
		O.sol(g, Vector3(tw, 1.1, 0.4), Vector3(0, 0, yd - 0.2), O.STONE, "ashlar")
		var bm: Array = []
		var nx := maxi(2, int(tw / 1.7))
		for i in nx:
			bm.append(Transform3D(Basis(), Vector3(-tw * 0.5 + (i + 0.5) * tw / nx, 1.5, -yd + 0.25)))
		for sx: float in [-1.0, 1.0]:
			var kx := sx * (tw * 0.5 - 0.25)
			O.sol(g, Vector3(0.5, 1.1, y0 + yd), Vector3(kx, 0, (y0 - yd) * 0.5), O.STONE, "ashlar")
			if yd - y1 > 0.2:
				O.sol(g, Vector3(0.5, 1.1, yd - y1), Vector3(kx, 0, (y1 + yd) * 0.5), O.STONE, "ashlar")
			var nz := maxi(1, int((y0 + yd) / 1.7))
			for i in nz:
				bm.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(kx, 1.5, -yd + (i + 0.5) * (y0 + yd) / nz)))
		O.mm(g, Vector3(0.9, 0.8, 0.5), bm, O.STONE, "ashlar")
		# ok yarığı
		O.vis(h, Vector3(0.25, 1.1, 0.2), Vector3(x, Hw * 0.55, -tw * 0.25 - (tw + t * 0.5) * 0.5 - 0.05), O.DARK)
		O.mesale(h, Vector3(x, Hw + 2.1, -tw * 0.25 - yd + 0.75), 0.3, 0.5, 1.94)
	# kapı burçlarının dış köşelerinde taş köşe kuleciği (bartizan) ve konik külah
	for sx2: float in [-1.0, 1.0]:
		var bx: float = sx2 * (gate * 0.5 + tw - 1.0)
		var bzz := -tw * 0.25 - (tw + t * 0.5) * 0.5 + 0.9
		O.cyl(h, 1.0, 3.7, Vector3(bx, Hw, bzz), O.STONE, "ashlar", 10)
		O.cyl(h, 1.35, 1.8, Vector3(bx, Hw + 3.7, bzz), O.TILE_D, "tiles", 10, 0.1, false)
		O.vis(h, Vector3(0.3, 0.9, 0.2), Vector3(bx, Hw + 2.0, bzz - 1.0), O.DARK)
	# ok yarıkları, kuşak ve payandalar (dış yüz)
	var slits: Array = []
	for i in int(2 * E / 4.0):
		slits.append(Transform3D(Basis(), Vector3(-E + 2.0 + i * 4.0, Hw * 0.58, -t * 0.5 - 0.02)))
	O.mm(h, Vector3(0.2, 1.0, 0.2), slits, O.DARK)
	O.vis(h, Vector3(2 * E, 0.35, t + 0.3), Vector3(0, Hw - 0.8, 0), O.LIGHT, "ashlar")
	for i in int(2 * E / 9.0):
		var px := -E + 4.5 + i * 9.0
		if absf(px) > gate * 0.5 + tw + 0.5:
			O.sol(h, Vector3(1.0, Hw * 0.8, 0.5), Vector3(px, 0, -t * 0.5 - 0.25), O.STONE, "ashlar")
	# bayrak (sağ kapı burcu)
	O.flag(h, Vector3(gate * 0.5 + tw * 0.5 - 0.8, Hw, -tw * 0.25 + 0.8), 4.5, 2.0, 1.3)
	# --- merdiven (iç yüz)
	O.stair(h, sb, Vector3(0, 0, -1), Hw, 1.5, O.STONE_D, "ashlar")
	# --- hendek: dış kıyı sırtı (kapı aralığı boş) + iki yüzünde rampa
	var bz := -(t * 0.5 + wm)
	var gl := 2.0
	for s: float in [-1.0, 1.0]:
		var x0 := gl
		var ln := E + tw - x0
		var cx := s * (x0 + ln * 0.5)
		O.sol(h, Vector3(ln, dep, 2.0), Vector3(cx, 0, bz - 1.0), O.STONE_D, "rubble")
		var rz := bz - 2.0
		O.ramp(h, Vector3(cx, 0, rz - 3.2 * dep), Vector3(0, 0, 1), 3.2 * dep, dep, ln, Color("7d6e4c"))
		# iç yüz: karşı duvarın dibinde alçak toprak döküntüsü. Hendeğin tabanı sur dibine kadar boş kalır; içine düşen,
		# kapı önündeki açıklıktan çıkar
		O.ramp(h, Vector3(cx, 0, bz + wm * 0.28), Vector3(0, 0, -1), wm * 0.28, dep * 0.3, ln, Color("7d6e4c"))
	# kapı önünde ahşap köprü/ geçit (zemin düzeyinde yürüme tahtası)
	O.vis(h, Vector3(gl * 2 - 0.2, 0.05, wm + 1.0), Vector3(0, 0.0, -(t * 0.5 + wm * 0.5)), O.WOOD, "wood")
	# --- tepeye çıkılamayan dış yüz için düz taş; yan tarafta sur dibinde moloz
	O.cargo(h, Vector3(xs - 3.0, 0, t * 0.5 + 1.4), 5)

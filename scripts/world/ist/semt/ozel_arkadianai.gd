extends RefCounted
## SEMT özel kurucusu: Arkadianai, Ahırkapı, Hodegon (yazan: S1 kol B-c). Denize inen basamaklı dik sokak, ayazma, dar taş evler,
## surun üstünden ufuk; kapari ve incir. Deniz kapıları: yeri değişmez, surun yüzüne ≤ 14 cm kabartma (geçit oyunda kapalı duvardır,
## çarpışması aynen durur).

const SEMT := "Arkadianai"
const PARCA := ["incir_a", "kapari_a", "su_ayazma_kurna"]

const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const ADLAR := ["Arkadianai", "Hodegon ve Ahırkapı"]


static func kur(kok: Node3D, _bolum: String) -> void:
	O.bitki_yenile(kok)
	var d := O.Diz.new(SEMT)
	var i := O.Is.new()
	O.yokus(kok, [Vector2(130.6, 6.4), Vector2(139.5, 9.4), Vector2(146.0, 10.6), Vector2(155.0, 10.2), Vector2(164.6, 8.8)], 3.6)
	O.yokus(kok, [Vector2(119.4, -8.4), Vector2(109.0, -8.4), Vector2(98.0, -10.0)], 3.0)
	O.ev(kok, d, i, "ev_56_sira", 114.4, -3.6, 90.0, 2.5, 3.95, 4.0, 7.0, 0.4)
	O.ev(kok, d, i, "ev_13_sira", 98.8, -0.6, 180.0, 2.5, 5.0, 5.0, 4.8, 0.62)
	_ayazma(kok, d, i)
	O.bahce(d, "doku_bahce_98", Vector3(158.31, 1.77, 5.12), [Vector2(-1.35, -1.4), Vector2(0.87, 3.75)], ["incir_b", "kutuk_b"], [["bostan_tarh60_lahana", 1.6, -1.2, 12.0]])
	O.bahce(d, "doku_bahce_96", Vector3(125.87, 11.35, -41.29), [Vector2(-2.68, -1.92), Vector2(1.55, 3.93)], ["incir_a", "nar_a"], [])
	O.bahce(d, "doku_bahce_93", Vector3(192.54, 1.46, -89.49), [Vector2(-1.67, -2.22), Vector2(0.94, 2.83)], ["incir_b", "nar_a"], [["bostan_tarh60_sogan", 0.4, 0.4, 80.0]])
	O.bahce(d, "doku_bahce_100", Vector3(85.35, 6.78, 58.82), [Vector2(-2.42, -2.37), Vector2(1.51, 4.05)], ["incir_a", "nar_b"], [["bostan_tarh60_bakla", 0.6, 0.2, 0.0]])
	for q: Array in [[137.0, -4.5, "incir_a", 0.8], [151.6, 3.2, "incir_b", 0.8], [98.0, 9.2, "incir_b", 0.8], [106.6, -12.6, "incir_a", 0.7], [152.6, -31.6, "incir_a", 0.8], [101.6, 57.6, "incir_b", 0.8]]:
		if O.occ(q[0], q[1]) in [0, 5]:
			O.agac(kok, d, q[2], Vector3(q[0], 0, q[1]), float(q[0]) * 31.0, q[3], 0.2)
	_kapilar(d, i)
	_ahirkapi(i)
	O.duvar_kapla(i, ADLAR, {"tugla": 0, "tas": [0, 3, 1, 0, 4], "sira": [0.2, 0.32], "en": [0.26, 0.7], "siva": 0.18, "kir": 0.26})
	_kapari(d)
	var ot := ["ot_kuru_a", "ot_a_a", "ot_c_a", "balliba_a", "ot_b_a"]
	O.cayir(kok, Rect2(96, -14, 80, 40), ADLAR, ot, 1.15, 0.5, 51)
	O.cayir(kok, Rect2(96, -60, 100, 44), ADLAR, ot, 1.5, 0.42, 52)
	d.bitir(kok)
	i.kos(kok)


## Kapari: avlu duvarlarının derzlerinden sarkar (yüze dik, yerden 1,4–2,3 m)
static func _kapari(d: O.Diz) -> void:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m):
		return
	for ck: Vector2i in m._duvar_cells:
		for bx: Array in m._duvar_cells[ck]["boxes"]:
			var b: Vector3 = bx[1]
			var x: Transform3D = bx[0]
			if absf(b.z - 0.4) > 0.001 or b.y < 1.9 or b.x < 1.6 or not O.semtte(x.origin.x, x.origin.z, ADLAR):
				continue
			var r := absf(sin(x.origin.x * 12.9 + x.origin.z * 78.2))
			if r > 0.42:
				continue
			var s := 1.0 if r > 0.2 else -1.0
			var yz := Basis(x.basis.orthonormalized()) * Basis(Vector3.UP, 0.0 if s > 0.0 else PI)
			d.ekle("kapari_a" if r > 0.3 else "kapari_b", Transform3D(yz.scaled(Vector3.ONE * (0.9 + r)), x.origin + yz * Vector3((r * 5.0 - 1.0) * 0.3 * b.x * 0.5, b.y * 0.5 - 0.5 - r, 0.27)), 0.4 + r)


## Hodegon ayazması: yamaca gömülü tonozlu küçük çeşme evi; kurna, haçlı alınlık, bekleme sekileri, sıra taşları
static func _ayazma(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	if not O.arsa():
		return
	var t := O.yer(141.2, 2.4, -90.0)
	var f := t * Vector3(0, 0, 2.6)
	t.origin.y = IstGeo.h(f.x, f.z) - 0.02
	i.ekle("ayazma", func(g: O.Ag) -> void:
		var dl := {"x": 1.9, "s": 1.35, "r": 1.02}
		var s := {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3, 0], "kir": 0.26, "delik": [dl], "kemer_t": 0.4}
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-1.9, -0.7, 0.9)), 3.8, 3.95, 0.5, {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3, 0], "kir": 0.26, "delik": [{"x": 1.9, "s": 2.05, "r": 1.02}], "kemer_t": 0.4, "tepe": "yok"})
		for sx: float in [-1.0, 1.0]:
			g.duvar(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 1.66, -0.7, 0.66)), 2.1, 3.0, 0.48, {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3], "kir": 0.3, "tepe": "yok"})
		s["delik"] = []
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-1.5, -0.7, -1.3)), 3.0, 3.4, 0.4, {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3], "siva": 0.7, "kir": 0.36, "tepe": "yok"})
		# iki yüzlü kiremit dam ve alınlık haçı
		for sx: float in [-1.0, 1.0]:
			var es := g.x
			g.x = es * Transform3D(Basis(Vector3.UP, PI * 0.5 * sx), Vector3(0, 0, -0.15))
			g.kiremit(2.9, 2.25, 2.15, 3.35, 0.0, 22)
			g.x = es
		g.boya(O.MOLOZ, 0, 0.45, 0.3)
		for z: float in [1.12, -1.48]:
			var yv := 1.0 if z > 0.0 else -1.0
			for k in 6:
				var w := 1.9 * (1.0 - k / 6.0)
				g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.32 + k * 0.17, z - 0.18 * yv)), Vector3(w * 2.0, 0.165, 0.3), 0.02)
		g.boya(O.MERMER, 0, 0.62, 0.1)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 1.16)), Vector3(0.1, 0.62, 0.07), 0.012)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.84, 1.16)), Vector3(0.4, 0.1, 0.07), 0.012)
		# eşik ve iki basamak, sekiler, sıra taşları
		for k in 2:
			g.boya([O.MERMER, 0][k], 0, 0.48, 0.24)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, -0.2 - k * 0.1, 1.35 + k * 0.36)), Vector3(2.3 + k * 0.5, 0.3, 0.42), 0.04)
		for sx: float in [-1.0, 1.0]:
			g.boya(O.MERMER, 0, 0.52, 0.22)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * 1.85, 0.3, 1.6)), Vector3(0.95, 0.13, 0.44), 0.035, true)
			for q: float in [-0.3, 0.3]:
				g.boya(0, 0, 0.45, 0.28)
				g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * 1.85 + q, -0.3, 1.6)), Vector3(0.18, 0.61, 0.36), 0.03)
		g.boya(O.DOSEME, 0, 0.45, 0.35)
		g.dort(Vector3(-1.5, 0.03, 0.9), Vector3(1.5, 0.03, 0.9), Vector3(1.5, 0.03, -1.1), Vector3(-1.5, 0.03, -1.1), 0.7, 0.7)
		, t, 32.0, 200.0)
	d.ekle("su_ayazma_kurna", t * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -1.08)), 0.55)
	d.ekle("esya_kup_a", O.yer(136.9, 4.7, 40.0), 0.5)
	d.ekle("esya_kup_b", O.yer(136.4, 0.4, 130.0), 0.4)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-1.5, 1.2, 0.0)), Vector3(0.9, 3.4, 2.7))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(1.5, 1.2, 0.0)), Vector3(0.9, 3.4, 2.7))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.2, -1.2)), Vector3(3.8, 3.4, 0.9))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 2.9, 0.0)), Vector3(3.8, 0.9, 2.7))
	for sx: float in [-1.0, 1.0]:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(sx * 1.85, 0.15, 1.6)), Vector3(0.95, 0.6, 0.44))


# ---------------------------------------------------------------- deniz kapıları

## Kapı noktaları: [ad, x, z, hattın dönüşü°, duvar ekseninin noktaya uzaklığı (denize +), deniz yüzü kayması, şehir yüzü [kayma, ek uzaklık]]
## Uzaklıklar oyunun duvar kutusundan (3,4 m kalın, 12 m yüksek) ölçüldü.
const KAPI := [
	["degirmenkapi", 161.7, 50.8, 75.3, 0.13, 0.0, [0.0, 0.0]],
	["demirkapi", 121.5, 106.4, 38.8, 0.52, 0.0, [-2.0, 0.0]],
	["balikhane", 68.3, 155.1, 55.0, -0.07, 0.0, [1.3, 1.77]]]


static func _kapilar(d: O.Diz, i: O.Is) -> void:
	for q: Array in KAPI:
		var b := Basis(Vector3.UP, deg_to_rad(q[3]))
		var y := IstGeo.h(q[1], q[2])
		for s: float in [1.0, -1.0]:
			var u: float = float(q[5]) if s > 0.0 else float(q[6][0])
			var v: float = float(q[4]) + s * 1.7 - (float(q[6][1]) if s < 0.0 else 0.0)
			var p := Vector3(q[1], 0, q[2]) + b * Vector3(u, 0, v)
			p.y = IstGeo.h(p.x + (b * Vector3(0, 0, s)).x * 0.8, p.z + (b * Vector3(0, 0, s)).z * 0.8)
			if absf(p.y) > 6.0:
				p.y = y
			var t := Transform3D(b * Basis(Vector3.UP, 0.0 if s > 0.0 else PI), p)
			var ad: String = q[0]
			i.ekle("%s_%s" % [ad, "deniz" if s > 0.0 else "sehir"], func(g: O.Ag) -> void: _kapi(g, ad), t, 34.0, 260.0)
			if ad == "balikhane":
				d.ekle("esya_sepet_a", O.yer((t * Vector3(-2.0, 0, 0.6)).x, (t * Vector3(-2.0, 0, 0.6)).z, 20.0), 0.5)
				d.ekle("esya_sepet_b", O.yer((t * Vector3(-2.7, 0, 0.7)).x, (t * Vector3(-2.7, 0, 0.7)).z, 120.0), 0.4)
				for k in 3:
					d.ekle("carsi_asili_balik", t * Transform3D(Basis.IDENTITY, Vector3(1.75 + k * 0.55, 2.5, 0.12)), 0.5)
	# Doğu Kapısı: köşe kulesinin deniz ve şehir yüzünde (kule 9 × 9 m, eksene paralel; ölçü oyunun gövdesinden)
	for s: float in [1.0, -1.0]:
		var p := Vector3(183.0 + s * 4.5, 0, -104.2)
		p.y = IstGeo.h(p.x + s, p.z)
		if p.y < -1.0:
			p.y = 0.4
		i.ekle("dogu_kapisi_%s" % ("deniz" if s > 0.0 else "sehir"), func(g: O.Ag) -> void: _kapi(g, "dogu"), Transform3D(Basis(Vector3.UP, PI * 0.5 * s), p), 34.0, 260.0)


## Ahırkapı: v2'nin açık geçidi (3,61 × 4,4 m, duvar 2,7 m) içine tuğla kemer, iki yüze mermer söve ve haçlı taş. Geçit açık kalır;
## yüz geçidin yanağından en çok 13 cm içeride. (P17'nin "ahirkapi" parçası k 0,5 ölçüsünde; v2'deki 0,75: kule yüzü 0,6 m şaşar, konmaz)
static func _ahirkapi(i: O.Is) -> void:
	i.ekle("ahirkapi_yuz", func(g: O.Ag) -> void:
		g.x = Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.35))
		g.kemer({"x": 0.0, "s": 2.62, "r": 1.68}, 2.7, {"kemer_t": 0.9, "kir": 0.3, "sove": [4, 0, 1]})
		for u: float in [0.0, PI]:
			g.x = Transform3D(Basis(Vector3.UP, u), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.35))
			for sx: float in [-1.0, 1.0]:
				var y := 0.0
				var k := 0
				while y < 2.57:
					var e := minf(g.g.randf_range(0.42, 0.62), 2.62 - y)
					var w := 0.46 if k % 2 == 0 else 0.62
					g.boya([O.MERMER, O.MERMER, 0][k % 3], 0, 0.48 + g.g.randf_range(-0.1, 0.12), 0.28)
					g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * (1.68 + w * 0.5), y, 0.0)), Vector3(w, e - 0.012, 0.16), 0.03)
					y += e
					k += 1
			g.boya(O.MERMER, 0, 0.54, 0.22)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 5.4, 0.0)), Vector3(1.2, 0.7, 0.14), 0.03, true)
			g.boya(O.MERMER, 0, 0.38, 0.3)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 5.5, 0.075)), Vector3(0.08, 0.5, 0.04), 0.01, true)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 5.76, 0.075)), Vector3(0.36, 0.08, 0.04), 0.01, true)
		g.x = Transform3D.IDENTITY
		, Transform3D(Basis(Vector3.UP, 0.96399), Vector3(-6.04, 3.79, 168.12)), 34.0, 260.0)


## Yerel: duvar yüzü z 0, +z dışarı, eşik y 0. Kemerli (dogu, demirkapi) ya da lentolu (degirmenkapi, balikhane).
static func _kapi(g: O.Ag, ad: String) -> void:
	var kemerli := ad in ["dogu", "demirkapi"]
	var r := 1.35
	var h := 2.35 if kemerli else 3.0
	# kanatlar: tahta ya da demir kaplı
	var demir := ad == "demirkapi"
	for s: float in [-1.0, 1.0]:
		var n := 5
		for k in n:
			var x0 := s * (0.02 + k * r / n)
			var x1 := s * (0.02 + (k + 1) * r / n - 0.014)
			var xm := absf(x0 + x1) * 0.5
			var ust := h + (sqrt(maxf(0.0, r * r - xm * xm)) if kemerli else 0.0)
			g.boya(O.TAHTA, 19, 0.36 + g.g.randf() * 0.14, 0.4)
			g.yastik(Vector3(minf(x0, x1), 0.04, 0.012), Vector3.RIGHT, Vector3.UP, absf(x1 - x0), ust - 0.04, 0.02, 0.012)
		if demir:
			for sat in 5:
				for sut in 2:
					var yy := 0.12 + sat * 0.62
					var xx := 0.06 + sut * 0.63
					if yy > h and xx + 0.6 > sqrt(maxf(0.0, r * r - pow(yy + 0.58 - h, 2.0))):
						continue
					g.boya(O.DEMIR, 0, 0.42 + g.g.randf() * 0.2, 0.25)
					g.yastik(Vector3(xx if s > 0.0 else -xx - 0.6, yy, 0.034), Vector3.RIGHT, Vector3.UP, 0.6, 0.58, 0.014, 0.012)
					for m in 4:
						g.boya(O.DEMIR, 0, 0.8, 0.1)
						g.tas(Transform3D(Basis.IDENTITY, Vector3((xx if s > 0.0 else -xx - 0.6) + (0.07 if m % 2 == 0 else 0.53), yy + (0.05 if m < 2 else 0.47), 0.055)), Vector3(0.045, 0.045, 0.03), 0.012)
		else:
			for yy: float in [0.5, 1.5, 2.45]:
				if yy < h:
					g.boya(O.DEMIR, 0, 0.5, 0.3)
					g.tas(Transform3D(Basis.IDENTITY, Vector3(s * r * 0.52, yy, 0.045)), Vector3(r * 0.92, 0.09, 0.03), 0.008)
	# söveler
	for s: float in [-1.0, 1.0]:
		var y := 0.0
		var k := 0
		while y < h - 0.05:
			var e := minf(g.g.randf_range(0.42, 0.62), h - y)
			g.boya(O.MERMER, 0, 0.48 + g.g.randf_range(-0.1, 0.12), 0.24)
			var w := 0.42 if k % 2 == 0 else 0.56
			g.tas(Transform3D(Basis.IDENTITY, Vector3(s * (r + w * 0.5), y, 0.035)), Vector3(w, e - 0.012, 0.21), 0.03)
			y += e
			k += 1
	if kemerli:
		for k in 15:
			var a := PI * (k + 0.5) / 15.0
			g.boya([O.MERMER, 0, 2][k % 3], 0, 0.5 + g.g.randf_range(-0.1, 0.1), 0.22)
			g.tas(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * (r + 0.01), h + sin(a) * (r + 0.01), 0.035)), Vector3(PI * (r + 0.25) / 15.0 - 0.012, 0.52, 0.21), 0.025, true)
	else:
		g.boya(O.MERMER, 0, 0.55, 0.2)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, h, 0.04)), Vector3(4.0, 0.56, 0.22), 0.045, true)
		# hafifletme kemeri: tuğla
		for k in 17:
			var a := PI * (0.12 + 0.76 * (k + 0.5) / 17.0)
			g.boya(5 if k % 2 else 6, 0, 0.42 + g.g.randf_range(-0.12, 0.12), 0.26)
			g.tas(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 1.55, h - 0.12 + sin(a) * 1.55, 0.01)), Vector3(0.22, 0.42, 0.16), 0.012, true)
	g.boya(0, 0, 0.42, 0.35)
	g.tas(Transform3D(Basis.IDENTITY, Vector3(0, -0.4, 0.06)), Vector3(r * 2.0 + 1.1, 0.46, 0.26), 0.04)
	match ad:
		"dogu":
			# iki yanda mermer kaplama: kule yüzünün alt kuşağı, gömülü sütun gövdeleri
			for s: float in [-1.0, 1.0]:
				for m in 6:
					var x := 2.02
					while x < 4.2:
						var e := minf(g.g.randf_range(0.6, 1.2), 4.4 - x)
						g.boya(O.MERMER, 0, 0.52 + g.g.randf_range(-0.1, 0.12), 0.16 + 0.03 * (6 - m))
						g.tas(Transform3D(Basis.IDENTITY, Vector3(s * (x + e * 0.5), m * 0.72, 0.0)), Vector3(e - 0.014, 0.708, 0.22), 0.028)
						x += e
				for m in 3:
					g.boya(O.MERMER, 0, 0.6, 0.14)
					g.torna([Vector2(0.26, -0.12), Vector2(0.26, -0.03), Vector2(0.24, 0.0), Vector2(0.0, 0.0)], 14, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * (2.5 + m * 0.72), 4.75 + 0.1 * (m % 2), 0.13)))
			g.boya(O.MERMER, 0, 0.56, 0.18)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 4.34, 0.03)), Vector3(8.7, 0.24, 0.2), 0.04, true)
		"degirmenkapi":
			# sövelerin yanına gömülü iki eski değirmen taşı
			for q: Vector2 in [Vector2(2.75, 1.0), Vector2(-2.7, 1.9)]:
				_degirmen(g, q)
		"demirkapi":
			g.boya(O.MERMER, 0, 0.56, 0.2)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, h + r + 0.75, 0.02)), Vector3(1.3, 0.62, 0.16), 0.03, true)
			g.boya(O.MERMER, 0, 0.4, 0.3)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, h + r + 0.84, 0.1)), Vector3(0.08, 0.44, 0.04), 0.01, true)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, h + r + 1.06, 0.1)), Vector3(0.36, 0.08, 0.04), 0.01, true)
		"balikhane":
			# duvara asılı ağ: iki kazık arasında sarkan kıl ağ, mantarları
			for a in 9:
				for b in 7:
					var f := func(i2: int, j: int) -> Vector3: return Vector3(-3.9 + i2 * 0.21, 2.9 - j * 0.26 - 0.34 * sin(PI * i2 / 9.0) * (1.0 - j * 0.07), 0.05 + 0.02 * ((i2 + j) % 2))
					var p0: Vector3 = f.call(a, b)
					for q: Vector3 in [f.call(a + 1, b + 1), f.call(a + 1, b)]:
						var yn := (q - p0).normalized()
						var dk := yn.cross(Vector3.BACK) * 0.008
						g.boya(O.KUMAS, 9, 0.35, 0.3)
						g.dort(p0 - dk, p0 + dk, q + dk, q - dk)
						g.dort(p0 + dk, p0 - dk, q - dk, q + dk)
			for a in 10:
				g.boya(O.KIRIS, 0, 0.65, 0.2)
				g.tas(Transform3D(Basis.IDENTITY, Vector3(-3.9 + a * 0.21, 2.86 - 0.34 * sin(PI * a / 9.0), 0.06)), Vector3(0.07, 0.07, 0.06), 0.02)


static func _degirmen(g: O.Ag, p: Vector2) -> void:
	var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(p.x, p.y, 0.0))
	g.boya(1, 0, 0.42, 0.26)
	g.torna([Vector2(0.57, 0.0), Vector2(0.56, 0.09), Vector2(0.5, 0.12), Vector2(0.13, 0.11), Vector2(0.12, 0.02)], 18, t)
	g.boya(O.YANIK, 0, 0.4, 0.4)
	for k in 9:
		var a := TAU * k / 9.0
		var c := Vector3(p.x + cos(a) * 0.32, p.y + sin(a) * 0.32, 0.123)
		var e := Vector3(cos(a), sin(a), 0) * 0.16
		var n := Vector3(-sin(a), cos(a), 0) * 0.012
		g.dort(c - e - n, c + e - n, c + e + n, c - e + n)

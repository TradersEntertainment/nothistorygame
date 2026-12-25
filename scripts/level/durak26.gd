extends RefCounted
## 2026 · Eminönü'nde pazartesi sabahı (Bölüm 15 finali, monday.gd). Asfalt, kilit taşı kaldırım, apartmanlar, dükkânlar, durak,
## büfe, gazete standı, reklam panosu, servis minibüsü ve arabalar. Eskiden hepsi düz kutulardı (ASCI 44).

const C := preload("res://scripts/level/cadde77.gd")
const D := preload("res://scripts/level/dugun.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const ALU := Color("5b6168")
const KOYU := Color("2b2f35")
const ON_Z := -6.0        # kuzey cephelerin yüzü
const GUNEY_Z := 9.2


static func _t(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(egim), p)


# ---------------------------------------------------------------- zemin

static func _yer(ata: Node3D, c: Vector3, s: Vector2, tur: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/durak26_yol.gdshader")
	m.set_shader_parameter("tur", tur)
	m.set_shader_parameter("merkez", Vector2(c.x, c.z))
	m.set_shader_parameter("siva", Dressing.siva_doku())
	C._duzlem(ata, c, s, m)


## Cadde x -70..70; batıda caminin önündeki yaya meydanı (x -91..-70), doğuda enine sokak (x 70..74). İki uç da evlerle kapanır
## (cepheler). Kaldırım ve meydan 0,13 yüksek ve öyle basılır; bordür boyunca görünmez alçak eğim oyuncuyu takılmadan çıkarır.
static func zemin(ata: Node3D) -> void:
	Mutfak.kati(ata, Vector3(167, 0.2, 40), Vector3(-7.5, -0.1, 0))
	_yer(ata, Vector3(0, 0, 2.1), Vector2(140, 6.2), 0)
	_yer(ata, Vector3(0, 0.13, -3.55), Vector2(140, 5.0), 1)
	_yer(ata, Vector3(0, 0.13, 7.25), Vector2(140, 4.0), 1)
	_yer(ata, Vector3(-80.6, 0.13, 1.6), Vector2(21.2, 29.4), 1)
	_yer(ata, Vector3(72.05, 0.0, 1.6), Vector2(4.1, 29.4), 0)
	Mutfak.kati(ata, Vector3(140, 0.13, 5.4), Vector3(0, 0.065, -3.75))
	Mutfak.kati(ata, Vector3(140, 0.13, 4.4), Vector3(0, 0.065, 7.45))
	Mutfak.kati(ata, Vector3(22.0, 0.13, 31.0), Vector3(-81.0, 0.065, 1.6))
	var bx := func(c: Vector3, uz: float, yaw: float) -> void:      # eğim: c bordürün üst kenarı, yaw yolun yönü (yerel +z'ye iner)
		var b := Props.solid(ata, Vector3(uz, 0.1, 0.52), Vector3.ZERO, Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
		var e := asin(0.13 / 0.5)
		b.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, e), c) * Transform3D(Basis(), Vector3(0, -0.05, 0.25))
	bx.call(Vector3(0, 0.13, -1.05), 140.0, 0.0)
	bx.call(Vector3(0, 0.13, 5.25), 140.0, PI)
	bx.call(Vector3(-70.0, 0.13, 2.1), 6.2, PI * 0.5)
	for z: float in [-3.75, 7.45]:
		bx.call(Vector3(70.0, 0.13, z), 5.4, PI * 0.5)
	var o := Ofis.new()
	for i in 6:      # meydanın bordürü ve arabayı durduran demir babalar
		o.kutu(_t(Vector3(-70.0, 0.05, -0.45 + i * 1.03), PI * 0.5), Vector3(1.015, 0.18, 0.16), 0.025, Color("9a978f").darkened(0.05 * ((i * 7) % 4)))
	for i in 5:
		var bp := Vector3(-70.55, 0.13, -0.5 + i * 1.3)
		o.torna(_t(bp), [[0.0, 0.0], [0.13, 0.0], [0.13, 0.025], [0.075, 0.05], [0.07, 0.72], [0.085, 0.75], [0.085, 0.8], [0.06, 0.86], [0.0, 0.89]], Color("2f3338"), 18, "parlak")
		o.torna(_t(bp), [[0.0735, 0.5], [0.0735, 0.6]], Color("d8d4c8"), 18)
		Mutfak.kati(ata, Vector3(0.16, 0.9, 0.16), bp + Vector3(0, 0.45, 0))
	for e: float in [-1.0, 1.0]:      # enine sokağın köşesinde kaldırımın yan bordürü
		for i in 5 if e < 0.0 else 4:
			o.kutu(_t(Vector3(70.0, 0.05, -1.5 - i if e < 0.0 else 5.75 + i), PI * 0.5), Vector3(0.985, 0.18, 0.16), 0.025, Color("9a978f").darkened(0.05 * ((i * 7) % 4)))
	for z: float in [-1.0, 5.2]:
		for i in 140:
			var x := -69.5 + i
			var sari := z < 0.0 and x > -15.0 and x < 3.5
			o.kutu(_t(Vector3(x, 0.05, z)), Vector3(0.985, 0.18, 0.16), 0.025, (Color("d2a53a") if (i % 2 == 0) else Color("8e8b84")) if sari else Color("9a978f").darkened(0.05 * ((i * 7) % 4)))
	for x: float in [-26.0, -4.0, 18.0]:      # ızgaralar, rögar
		o.kutu(_t(Vector3(x, 0.004, -0.72)), Vector3(0.6, 0.012, 0.34), 0.003, Color("2c2e32"))
		for k in 8:
			o.kutu(_t(Vector3(x - 0.245 + k * 0.07, 0.011, -0.72)), Vector3(0.026, 0.004, 0.26), 0.001, Color("0c0d10"))
		o.torna(_t(Vector3(x + 7.0, 0.002, 3.4)), [[0.36, 0.0], [0.36, 0.006], [0.31, 0.008], [0.3, 0.004], [0.0, 0.006]], Color("3a3c40"), 28)
	o.kur(ata)


# ---------------------------------------------------------------- cepheler

## Apartmana 2026: pencere altı klima, çanak anten
static func _klima(o: Ofis, p: Vector3) -> void:
	o.kutu(_t(p), Vector3(0.78, 0.54, 0.28), 0.03, Color("e4e4de"))
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(-0.1, 0, 0.141)), [[0.215, 0.0], [0.215, 0.012], [0.2, 0.014], [0.19, 0.004], [0.0, 0.004]], Color("4c5054"), 22)
	for k in 4:
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(-0.1, 0, 0.15)), [[0.05 + k * 0.045, 0.0], [0.056 + k * 0.045, 0.004], [0.062 + k * 0.045, 0.0]], Color("c8c8c2"), 20)
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(p + Vector3(e * 0.28, -0.29, -0.02)), Vector3(0.04, 0.05, 0.34), 0.006, ALU)
	o.boru(p + Vector3(0.39, -0.1, -0.05), p + Vector3(0.46, -0.1, -0.12), 0.018, Color("d8d6cc"), "mat", 6)
	o.boru(p + Vector3(0.46, -0.1, -0.12), p + Vector3(0.46, 0.7, -0.12), 0.018, Color("d8d6cc"), "mat", 6)


static func _canak(o: Ofis, p: Vector3) -> void:
	var y := _t(p, 0.7, Vector3(PI * 0.5 - 0.5, 0, 0))
	o.torna(y, [[0.0, -0.012], [0.14, 0.002], [0.28, 0.042], [0.37, 0.1], [0.36, 0.1], [0.27, 0.05], [0.14, 0.012], [0.0, 0.0]], Color("d6d6d0"), 24)
	o.boru(y * Vector3(0, 0, 0.3), y * Vector3(0, 0.36, 0.02), 0.01, ALU, "parlak", 6)
	o.kutu(y * _t(Vector3(0, 0.36, 0.02)), Vector3(0.05, 0.08, 0.05), 0.01, Color("e8e6e0"))
	o.boru(p, Vector3(p.x, p.y - 0.1, 0.0), 0.018, ALU, "mat", 6)


static func apartman(yan: Node3D, x0: float, x1: float, kat: int, boya: Color, dogr: Color, r: RandomNumberGenerator, acik: Array, dolu: Array, uzak := false) -> void:
	C.apartman(yan, x0, x1, kat, boya, dogr, r, acik, dolu, uzak)
	if uzak:
		return
	var o := Ofis.new()
	var n := maxi(1, int((x1 - x0) / 2.9))
	var ad := (x1 - x0) / n
	for k in range(1, kat):
		for i in n:
			if i != n / 2 and r.randf() < 0.45:
				_klima(o, Vector3(x0 + ad * (i + 0.5) + 0.1, k * 3.0 + 0.58, 0.2))
	if kat > 3:
		_canak(o, Vector3(x0 + ad, 3.0 * (kat - 1) + 2.45, 0.42))
	o.kur(yan)


## Giydirme cepheli iş hanı: katlarda ayna cam, alüminyum kapaklar, döşeme hizasında renkli kuşak
static func is_hani(yan: Node3D, x0: float, x1: float, kat: int, kusak: Color, r: RandomNumberGenerator) -> void:
	var o := Ofis.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := x1 - x0
	var xc := (x0 + x1) * 0.5
	var h := kat * 3.3 + 1.0
	o.kutu(_t(Vector3(xc, 3.4 + (h - 3.4) * 0.5, -3.52)), Vector3(w, h - 3.4, 7.0), 0.03, Color("4a5058"))
	for k in range(1, kat):
		o.kutu(_t(Vector3(xc, 3.3 * k + 0.45, 0.05)), Vector3(w, 0.8, 0.14), 0.02, kusak)
		var n := int(w / 1.3)
		for i in n:
			D._cam(st, _t(Vector3(x0 + w * (i + 0.5) / n, 3.3 * k + 2.05, 0.06)), w / n - 0.06, 2.36, Color(0.0, r.randf(), 1.0))
	for i in int(w / 1.3) + 1:
		o.kutu(_t(Vector3(x0 + w * i / int(w / 1.3), 3.4 + (h - 3.4) * 0.5, 0.1)), Vector3(0.07, h - 3.4, 0.16), 0.012, Color("a8adb2"), "parlak")
	o.kutu(_t(Vector3(xc, h, 0.0)), Vector3(w + 0.1, 0.5, 0.5), 0.03, Color("b4b8bc"))
	o.kutu(_t(Vector3(xc, 3.32, 0.12)), Vector3(w + 0.1, 0.34, 0.5), 0.03, Color("b4b8bc"))
	o.kur(yan)
	Mutfak.kati(yan, Vector3(w, 3.3, 7.0), Vector3(xc, 1.65, -3.5))
	var mi := MeshInstance3D.new()
	mi.name = "Camlar"
	mi.mesh = st.commit()
	mi.material_override = D._pencere_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	yan.add_child(mi)


## İçecek dolabı: camlı kapak, ışıklı arka, raf raf şişe
static func dolap(o: Ofis, p: Vector3, yaw: float, renk: Color) -> void:
	var t := _t(p, yaw)
	o.kutu(t * _t(Vector3(0, 0.95, -0.05)), Vector3(0.66, 1.9, 0.5), 0.03, renk)
	o.kutu(t * _t(Vector3(0, 0.98, 0.205)), Vector3(0.58, 1.3, 0.01), 0.004, Color("eef4f6"), "parlak")
	o.kutu(t * _t(Vector3(0, 1.77, 0.21)), Vector3(0.6, 0.2, 0.02), 0.008, Color("f2f0e8"), "parlak")
	for y in 4:
		o.kutu(t * _t(Vector3(0, 0.36 + y * 0.32, 0.25)), Vector3(0.56, 0.012, 0.09), 0.003, Color("c4c8cc"), "parlak")
		for k in 7:
			var rk: Color = [Color("a82a22"), Color("2f6a3a"), Color("d88a2a"), Color("4a3424"), Color("cfe0ea"), Color("d8c23a"), Color("2f5a92")][(k * 2 + y * 3) % 7]
			o.torna(t * _t(Vector3(-0.24 + k * 0.08, 0.366 + y * 0.32, 0.25)), [[0.03, 0.0], [0.032, 0.13], [0.012, 0.19], [0.013, 0.22], [0.0, 0.22]], rk, 9, "parlak")
	for e: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(e * 0.3, 0.98, 0.3)), Vector3(0.05, 1.36, 0.03), 0.008, KOYU)
	o.kutu(t * _t(Vector3(0, 0.98, 0.31)), Vector3(0.56, 1.3, 0.006), 0.002, Color(0.8, 0.9, 0.95, 0.16), "cam")
	o.kutu(t * _t(Vector3(0.24, 1.0, 0.335)), Vector3(0.025, 0.4, 0.03), 0.008, Color("d0d4d8"), "parlak")


## 2026 dükkânı: alüminyum doğrama, boydan cam, kutu tabela. tur: "doner" | "eczane" | "telefon" | "market"
static func dukkan(yan: Node3D, lx: float, w: float, yazi: String, renk: Color, yaz: Color, tur: String, r: RandomNumberGenerator) -> void:
	var o := Ofis.new()
	var der := 2.2
	var ic: Color = {"doner": Color("e6e0d2"), "eczane": Color("eef2f0"), "telefon": Color("dfe4ea"), "market": Color("e8e2d0")}[tur]
	C._duvar(yan, Vector3(w, 3.0, 0.1), Vector3(lx, 1.5, -der - 0.05), ic, true)
	for e: float in [-1.0, 1.0]:
		C._duvar(yan, Vector3(0.06, 3.0, der), Vector3(lx + e * (w * 0.5 - 0.03), 1.5, -der * 0.5), ic.darkened(0.06), true)
	o.kutu(_t(Vector3(lx, 2.96, -der * 0.5)), Vector3(w, 0.08, der), 0.01, Color("f0efe8"))
	o.kutu(_t(Vector3(lx, 0.09, -der * 0.5)), Vector3(w, 0.1, der), 0.01, Color("b9b2a4"))
	for k in 2:
		o.kutu(_t(Vector3(lx - w * 0.22 + k * w * 0.44, 2.91, -1.0)), Vector3(1.0, 0.03, 0.2), 0.008, Color("fffdf4"), "parlak")
	# doğrama: üç göz cam, sağda kapı
	var kx := lx + w * 0.5 - 0.62
	for x: float in [lx - w * 0.5 + 0.04, lx - w * 0.5 + (w - 1.2) * 0.5, kx - 0.5, lx + w * 0.5 - 0.04]:
		o.kutu(_t(Vector3(x, 1.38, 0.0)), Vector3(0.08, 2.5, 0.1), 0.012, KOYU)
	for y: float in [0.2, 2.58]:
		o.kutu(_t(Vector3(lx, y, 0.0)), Vector3(w, 0.1, 0.1), 0.012, KOYU)
	o.kutu(_t(Vector3(lx - 0.55, 1.4, 0.0)), Vector3(w - 1.3, 2.3, 0.008), 0.002, Color(0.8, 0.9, 0.94, 0.12), "cam")
	o.kutu(_t(Vector3(kx + 0.05, 1.4, 0.0)), Vector3(1.0, 2.3, 0.008), 0.002, Color(0.8, 0.9, 0.94, 0.12), "cam")
	o.boru(Vector3(kx - 0.36, 0.9, 0.07), Vector3(kx - 0.36, 1.5, 0.07), 0.015, Color("d0d4d8"), "parlak", 8)
	# tabela kutusu
	o.kutu(_t(Vector3(lx, 2.96, 0.14)), Vector3(w + 0.1, 0.6, 0.2), 0.03, renk)
	o.kutu(_t(Vector3(lx, 2.96, 0.245)), Vector3(w - 0.04, 0.5, 0.012), 0.004, renk.lightened(0.08), "parlak")
	Props.label(yan, yazi, Vector3(lx, 2.96, 0.258), 34, yaz, Vector3.ZERO, w * 0.86)
	match tur:
		"doner":
			# tezgâh, cam siperlik, dönerin kendisi, ışıklı fiyat panoları
			o.kutu(_t(Vector3(lx - 0.6, 0.62, -0.75)), Vector3(w - 1.5, 0.98, 0.6), 0.02, Color("b9bec2"), "parlak")
			o.kutu(_t(Vector3(lx - 0.6, 1.13, -0.72)), Vector3(w - 1.4, 0.05, 0.7), 0.012, Color("e2e5e6"), "parlak")
			var dp := Vector3(lx - w * 0.5 + 0.75, 1.16, -0.75)
			o.torna(_t(dp), [[0.0, 0.0], [0.2, 0.0], [0.2, 0.03], [0.02, 0.04], [0.02, 0.1], [0.12, 0.12], [0.16, 0.25], [0.2, 0.5], [0.23, 0.75], [0.21, 0.92], [0.1, 0.98], [0.02, 1.0], [0.012, 1.15], [0.0, 1.15]], Color("8a4a26"), 22)
			for k in 9:
				o.torna(_t(dp), [[0.125 + k * 0.0125, 0.16 + k * 0.085], [0.135 + k * 0.0125, 0.18 + k * 0.085], [0.13 + k * 0.0125, 0.2 + k * 0.085]], Color("b8703a") if k % 2 == 0 else Color("6a3218"), 22)
			o.kutu(_t(dp + Vector3(0, 0.56, -0.36)), Vector3(0.5, 1.0, 0.1), 0.02, Color("8f959a"), "parlak")
			for k in 4:
				o.kutu(_t(dp + Vector3(0, 0.2 + k * 0.24, -0.3)), Vector3(0.42, 0.12, 0.02), 0.006, Color("ff8a3a"), "parlak")
			for k in 3:
				var px := lx - 1.0 + k * 0.95
				o.kutu(_t(Vector3(px, 2.25, -der + 0.06)), Vector3(0.88, 0.62, 0.05), 0.012, [Color("a8281f"), Color("2a2a2c"), Color("a8281f")][k], "parlak")
				o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px - 0.22, 2.3, -der + 0.09)), [[0.15, 0.0], [0.0, 0.01]], Color("d89a52"), 20)
				o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px - 0.22, 2.3, -der + 0.1)), [[0.1, 0.0], [0.0, 0.01]], [Color("7a3a1c"), Color("4a7a34"), Color("c23a2a")][k], 18)
				for q in 4:
					o.kutu(_t(Vector3(px + 0.2, 2.42 - q * 0.11, -der + 0.09)), Vector3(0.34 - 0.05 * (q % 2), 0.03, 0.004), 0.001, Color("f4efe2"))
			dolap(o, Vector3(lx + 0.35, 0.14, -der + 0.35), 0.0, Color("a8281f"))
		"eczane":
			for s in 5:
				o.kutu(_t(Vector3(lx - 0.4, 0.55 + s * 0.42, -der + 0.2)), Vector3(w - 1.0, 0.03, 0.34), 0.006, Color("ffffff"))
				for k in 18:
					var rk: Color = [Color("ffffff"), Color("4a9a7a"), Color("d8e6ee"), Color("e8b04a"), Color("4a7ab0"), Color("e07a7a")][(k * 5 + s * 3) % 6]
					o.kutu(_t(Vector3(lx - 0.4 - (w - 1.2) * 0.5 + k * (w - 1.2) / 17.0, 0.565 + s * 0.42 + 0.06 + 0.03 * ((k + s) % 3), -der + 0.22)), Vector3(0.11, 0.12 + 0.06 * ((k + s) % 3), 0.09), 0.006, rk)
			o.kutu(_t(Vector3(lx - 0.5, 0.62, -1.0)), Vector3(w - 1.8, 0.96, 0.5), 0.03, Color("f4f6f4"), "parlak")
			o.kutu(_t(Vector3(lx - 0.5, 0.62, -0.74)), Vector3(w - 1.9, 0.3, 0.02), 0.006, Color("3f9a72"), "parlak")
			# duvardan çıkan E
			var ep := Vector3(lx - w * 0.5 + 0.1, 3.75, 0.62)
			o.kutu(_t(ep, PI * 0.5), Vector3(0.7, 0.7, 0.12), 0.04, Color("c22a24"))
			o.boru(ep + Vector3(0, 0.2, -0.35), ep + Vector3(0, 0.2, -0.64), 0.02, ALU, "mat", 6)
			for s: float in [-1.0, 1.0]:
				Props.label(yan, "E", ep + Vector3(s * 0.066, 0, 0), 130, Color("ffffff"), Vector3(0, s * 90.0, 0))
		"telefon":
			for s in 5:
				for k in 13:
					var rk := Color.from_hsv(fmod(k * 0.173 + s * 0.29, 1.0), 0.45, 0.75)
					o.kutu(_t(Vector3(lx - w * 0.5 + 0.4 + k * (w - 0.8) / 12.0, 0.75 + s * 0.4, -der + 0.04)), Vector3(0.12, 0.23, 0.02), 0.012, rk, "parlak")
					o.kutu(_t(Vector3(lx - w * 0.5 + 0.375 + k * (w - 0.8) / 12.0, 0.83 + s * 0.4, -der + 0.052)), Vector3(0.05, 0.05, 0.008), 0.004, Color("1c1e22"))
			o.kutu(_t(Vector3(lx - 0.6, 0.6, -0.9)), Vector3(w - 1.6, 0.9, 0.5), 0.02, Color("2f3a4a"), "parlak")
			o.kutu(_t(Vector3(lx - 0.6, 1.07, -0.9)), Vector3(w - 1.6, 0.05, 0.52), 0.01, Color(0.8, 0.9, 0.95, 0.4), "cam")
			for k in 8:
				o.kutu(_t(Vector3(lx - 0.6 - (w - 2.0) * 0.5 + k * (w - 2.0) / 7.0, 1.06, -0.85), 0.1), Vector3(0.075, 0.012, 0.155), 0.005, Color("15171c"), "parlak")
		"market":
			for e: float in [-1.0, 0.95]:
				Mutfak.esya(yan, "mekan2/dukkan_rafi_1977", Vector3(lx + e - 0.2, 0.14, -der + 0.32), Vector3(0.55, 2.1, 1.85), -90.0)
			dolap(o, Vector3(lx - w * 0.5 + 0.5, 0.14, -0.6), PI * 0.5, Color("2f5fa8"))
			for k in 4:
				C._meyve(o, Vector3(lx - w * 0.5 + 0.45 + k * 0.62, 0.13, 0.5), [Color("c03a2c"), Color("d98a2a"), Color("6a8a34"), Color("d8c04a")][k], r)
	o.kur(yan)
	var l := OmniLight3D.new()
	l.position = Vector3(lx - 0.2, 2.55, -0.9)
	l.light_color = Color("fff4e0")
	l.light_energy = 1.1
	l.omni_range = 3.0
	yan.add_child(l)
	Mutfak.kati(yan, Vector3(w, 3.0, 0.14), Vector3(lx, 1.5, -0.02))      # camın ve kapalı kapının hattı
	if tur == "market":      # kaldırımdaki meyve kasaları
		Mutfak.kati(yan, Vector3(2.5, 0.5, 0.5), Vector3(lx - w * 0.5 + 1.38, 0.25, 0.5))


## Caddenin iki yakası. sus: durağın arkasındaki dükkânların yazısı dünya sonucundan bağımsızdır (tabelalar monday.gd'de)
static func cepheler(ata: Node3D, r: RandomNumberGenerator) -> void:
	D.gunduz = true
	var kuzey := Node3D.new()
	kuzey.position = Vector3(0, 0, ON_Z)
	ata.add_child(kuzey)
	var boya := [Color("d9c9a8"), Color("b7806a"), Color("a9b4b6"), Color("dcd6c6"), Color("c7a06e"), Color("93a394"), Color("cbb0a0")]
	var dg := [Color("f0efea"), Color("6b4a34"), Color("eceae2"), Color("4a4f55")]
	var dk := [[-19.5, 4.4, "ŞİFA ECZANESİ", Color("f2f4f2"), Color("c22a24"), "eczane"], [-1.9, 5.0, "MEYDAN DÖNER", Color("b3261e"), Color("fff4d8"), "doner"],
		[15.4, 4.6, "HALİÇ İLETİŞİM · KILIF · TAMİR", Color("23486e"), Color("ffffff"), "telefon"]]
	var seg := [[-70.0, -60.0, 4], [-60.0, -50.0, 5], [-50.0, -41.0, 4], [-41.0, -32.0, 5], [-32.0, -24.0, 4], [-24.0, -15.0, 5], [-15.0, -6.0, 4], [-6.0, 2.6, 5], [2.6, 11.0, 0], [11.0, 20.0, 4], [20.0, 30.0, 5], [30.0, 40.0, 4], [40.0, 50.0, 5], [50.0, 60.0, 4], [60.0, 70.0, 5]]
	for i in seg.size():
		var a: Array = seg[i]
		if a[2] == 0:
			is_hani(kuzey, a[0], a[1], 5, Color("5f7f92"), r)
			_lobi(kuzey, a[0], a[1])
			continue
		var acik: Array = []
		for q: Array in dk:
			if q[0] > a[0] and q[0] < a[1]:
				acik.append([float(q[0]) - float(q[1]) * 0.5, float(q[0]) + float(q[1]) * 0.5])
		apartman(kuzey, a[0], a[1], a[2], boya[(i * 3 + 1) % boya.size()], dg[i % 4], r, acik, [], absf((a[0] + a[1]) * 0.5) > 34.0)
	for q: Array in dk:
		dukkan(kuzey, q[0], q[1], q[2], q[3], q[4], q[5], r)
	var guney := Node3D.new()
	guney.position = Vector3(0, 0, GUNEY_Z)
	guney.rotation.y = PI
	ata.add_child(guney)
	var gd := [[-13.0, 4.6, "TAZE MARKET", Color("2f7a3e"), Color("fff8e0"), "market"]]
	var gs := [[-70.0, -60.0, 5], [-60.0, -51.0, 4], [-51.0, -42.0, 5], [-42.0, -33.0, 4], [-33.0, -25.0, 5], [-25.0, -17.0, 4], [-17.0, -8.5, 5], [-8.5, 0.0, 4], [0.0, 9.0, 5], [9.0, 18.0, 4], [18.0, 28.0, 5], [28.0, 38.0, 4], [38.0, 48.0, 5], [48.0, 60.0, 4], [60.0, 70.0, 5]]
	for i in gs.size():
		var a: Array = gs[i]
		var acik: Array = []
		for q: Array in gd:
			if q[0] > a[0] and q[0] < a[1]:
				acik.append([-float(q[0]) - float(q[1]) * 0.5, -float(q[0]) + float(q[1]) * 0.5])
		apartman(guney, -float(a[1]), -float(a[0]), a[2], boya[(i * 5 + 2) % boya.size()], dg[(i + 1) % 4], r, acik, [], absf((a[0] + a[1]) * 0.5) > 34.0)
	for q: Array in gd:
		dukkan(guney, -float(q[0]), q[1], q[2], q[3], q[4], q[5], r)
	# caddenin doğu ucu: karşıdan gelen sokağın cephesi
	var dogu := Node3D.new()
	dogu.position = Vector3(74.0, 0, 2.0)
	dogu.rotation.y = -PI * 0.5
	ata.add_child(dogu)
	for i in 3:
		C.apartman(dogu, [-15.4, -4.5, 4.5][i], [-4.5, 4.5, 14.6][i], 4 + i % 2, boya[i], dg[i], r, [], [], true)
	# enine sokağın ve cami meydanının iki yanı (köşe evlerin arkasıyla aynı hizada; eskiden buralar boşluktu)
	for q: Array in [[Vector3(0, 0, -12.9), 0.0, [[-91.6, -80.5, 4], [-80.5, -70.0, 5], [70.0, 74.2, 4]]], [Vector3(0, 0, 16.1), PI, [[70.0, 80.5, 5], [80.5, 91.6, 4], [-74.2, -70.0, 5]]]]:
		var y := Node3D.new()
		y.position = q[0]
		y.rotation.y = q[1]
		ata.add_child(y)
		for i in 3:
			var a: Array = q[2][i]
			C.apartman(y, a[0], a[1], a[2], boya[(i * 2 + (3 if q[1] > 0.0 else 1)) % boya.size()], dg[(i + 1) % 4], r, [], [], true)
	D.gunduz = false


## İş hanının girişi: taş kaplama, cam kapı, saçak
static func _lobi(yan: Node3D, x0: float, x1: float) -> void:
	var o := Ofis.new()
	var xc := (x0 + x1) * 0.5
	o.kutu(_t(Vector3(xc, 1.6, -3.6)), Vector3(x1 - x0, 3.2, 6.8), 0.02, Color("6a665f"))
	for i in 6:
		for k in 4:
			var x := x0 + (i + 0.5) * (x1 - x0) / 6.0
			if absf(x - xc) < 1.6 and k < 3:
				continue
			o.kutu(_t(Vector3(x, 0.5 + k * 0.8, -0.06)), Vector3((x1 - x0) / 6.0 - 0.02, 0.78, 0.3), 0.012, Color("8f8a80").darkened(0.04 * ((i * 3 + k) % 4)))
	o.kutu(_t(Vector3(xc, 1.32, -0.12)), Vector3(2.7, 2.4, 0.02), 0.004, Color("26323c"), "parlak")
	for x: float in [-1.36, -0.03, 0.03, 1.36]:
		o.kutu(_t(Vector3(xc + x, 1.32, -0.06)), Vector3(0.06, 2.4, 0.09), 0.012, Color("b8bcc0"), "parlak")
	for e: float in [-1.0, 1.0]:
		o.boru(Vector3(xc + e * 0.14, 0.9, 0.04), Vector3(xc + e * 0.14, 1.7, 0.04), 0.018, Color("d8dcde"), "parlak", 8)
	o.kutu(_t(Vector3(xc, 2.62, 0.55)), Vector3(3.6, 0.08, 1.3), 0.02, Color("b4b8bc"))
	o.kur(yan)


# ---------------------------------------------------------------- araba

static var _govde := {}

static func _egri(l: Array, x: float) -> float:
	for i in l.size() - 1:
		if x <= float(l[i + 1][0]):
			var t := clampf((x - float(l[i][0])) / maxf(float(l[i + 1][0]) - float(l[i][0]), 1e-4), 0.0, 1.0)
			return lerpf(l[i][1], l[i + 1][1], t)
	return l[-1][1]


## Bugünün arabası: kesitlerden örülmüş gövde (burnu +x). tip 0 hatchback, 1 sedan
static func _araba_ag(tip: int, renk: Color) -> ArrayMesh:
	var k := "%d|%s" % [tip, renk.to_html()]
	if _govde.has(k):
		return _govde[k]
	var ar := -2.05 if tip == 0 else -2.25
	var bel := [[ar, 0.66], [ar + 0.06, 0.86], [ar + 0.5, 0.97], [-0.4, 0.95], [0.95, 0.93], [1.5, 0.86], [1.9, 0.74], [2.08, 0.56]]
	var tav := [[ar, 0.67], [ar + 0.07, 0.89], [ar + 0.3, 1.24], [ar + 0.62, 1.44], [-0.35, 1.5], [0.3, 1.44], [0.75, 1.21], [1.12, 0.96], [1.5, 0.89], [1.9, 0.76], [2.08, 0.57]]
	if tip == 1:
		tav = [[ar, 0.67], [ar + 0.07, 0.9], [-1.5, 1.03], [-1.12, 1.27], [-0.8, 1.4], [-0.3, 1.45], [0.3, 1.4], [0.75, 1.19], [1.12, 0.96], [1.5, 0.89], [1.9, 0.76], [2.08, 0.57]]
	var en := [[ar, 0.6], [ar + 0.08, 0.76], [ar + 0.4, 0.86], [-0.5, 0.885], [1.3, 0.87], [1.8, 0.78], [2.0, 0.64], [2.08, 0.5]]
	var alt := [[ar, 0.42], [ar + 0.12, 0.26], [-1.2, 0.2], [1.5, 0.2], [1.95, 0.25], [2.08, 0.4]]
	var xs: Array = [ar, ar + 0.03, ar + 0.08, ar + 0.18, ar + 0.3, ar + 0.45, ar + 0.62, ar + 0.8]
	for v: float in [-1.12, -0.98, -0.8, -0.6, -0.4, -0.31, 0.0, 0.3, 0.4, 0.55, 0.75, 0.95, 1.12, 1.3, 1.5, 1.7, 1.84, 1.95, 2.03, 2.08]:
		if v > float(xs[-1]) + 0.02:
			xs.append(v)
	var kes: Array = []
	for x: float in xs:
		var b := _egri(bel, x)
		var t := _egri(tav, x)
		var w := _egri(en, x)
		var kab := clampf((t - b) / 0.35, 0.0, 1.0)
		var wt := lerpf(w * 0.93, 0.62, kab)
		var a := _egri(alt, x)
		kes.append([Vector3(x, a, w * 0.9), Vector3(x, lerpf(a, b, 0.3), w * 0.99), Vector3(x, lerpf(a, b, 0.62), w), Vector3(x, b, w * 0.965),
			Vector3(x, lerpf(b, t, 0.86) if kab > 0.1 else lerpf(b, t, 0.6), wt), Vector3(x, t - 0.012, wt * 0.84), Vector3(x, t, 0.0)])
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cam := Color("141a20")
	for yan: float in [1.0, -1.0]:
		for i in kes.size() - 1:
			for j in 6:
				var q: Array = [kes[i][j], kes[i + 1][j], kes[i + 1][j + 1], kes[i][j + 1]]
				var xm: float = (xs[i] + xs[i + 1]) * 0.5
				var yuk: float = _egri(tav, xm) - _egri(bel, xm)
				var c := renk
				if j == 0:
					c = Color("1b1c1f")
				elif j == 3 and yuk > 0.16 and not (xm > -0.41 and xm < -0.3) and xm < 0.98 and xm > ar + (0.3 if tip == 0 else 0.75):
					c = cam
				elif j == 5 and yuk > 0.03:
					var on := xm > 0.36 and xm < 1.12
					var arka := (xm > ar + 0.1 and xm < ar + 0.55) if tip == 0 else (xm > -1.5 and xm < -0.85)
					if on or arka:
						c = cam
				for n: int in ([0, 1, 2, 0, 2, 3] if yan > 0.0 else [0, 2, 1, 0, 3, 2]):
					s.set_color(c)
					s.set_smooth_group(0)
					s.add_vertex((q[n] as Vector3) * Vector3(1, 1, yan))
		for uc in 2:      # burun ve arka kapak
			var kk: Array = kes[0 if uc == 0 else -1]
			for j in 6:
				var tr: Array = [Vector3(kk[0].x, kk[2].y, 0), kk[j], kk[j + 1]]
				for n: int in ([0, 1, 2] if (yan > 0.0) == (uc == 0) else [0, 2, 1]):
					s.set_color(renk if j > 0 else Color("1b1c1f"))
					s.add_vertex((tr[n] as Vector3) * Vector3(1, 1, yan))
	s.generate_normals()
	_govde[k] = s.commit()
	return _govde[k]

static var _boya_mat: StandardMaterial3D


static func araba(ata: Node3D, p: Vector3, yaw: float, renk: Color, tip := 0, plaka := "34 ZMN 453") -> Node3D:
	var n := Node3D.new()
	n.name = "Araba"
	n.position = p
	n.rotation.y = yaw
	ata.add_child(n)
	if _boya_mat == null:
		_boya_mat = StandardMaterial3D.new()
		_boya_mat.vertex_color_use_as_albedo = true
		_boya_mat.vertex_color_is_srgb = true
		_boya_mat.roughness = 0.24
		_boya_mat.metallic_specular = 0.65
		_boya_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := MeshInstance3D.new()
	g.name = "Govde"
	g.mesh = _araba_ag(tip, renk)
	g.material_override = _boya_mat
	g.set_meta("birlesik", true)
	g.set_meta("no_bake", true)
	n.add_child(g)
	var o := Ofis.new()
	var ar := -2.05 if tip == 0 else -2.25
	for x: float in [1.3, -1.28]:
		for e: float in [-1.0, 1.0]:
			tekerlek(o, Vector3(x, 0.315, e * 0.78), e, 0.315)
	# farlar, ızgara, stoplar, plakalar
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(1.9, 0.66, e * 0.56), -e * 0.5, Vector3(0, 0, 0.12)), Vector3(0.2, 0.13, 0.3), 0.045, Color("e6edf2"), "parlak")
		o.kutu(_t(Vector3(1.96, 0.66, e * 0.52), -e * 0.45), Vector3(0.1, 0.06, 0.1), 0.02, Color("fffbe8"), "parlak")
		o.kutu(_t(Vector3(ar + 0.05, 0.82, e * 0.6), e * 0.35), Vector3(0.09, 0.17, 0.26), 0.035, Color("9a1a16"), "parlak")
		o.kutu(_t(Vector3(0.78, 1.0, e * 0.97)), Vector3(0.1, 0.13, 0.17), 0.04, renk, "parlak")
		o.kutu(_t(Vector3(0.78, 0.96, e * 0.88)), Vector3(0.05, 0.04, 0.12), 0.012, KOYU)
		for x: float in [-0.36, 0.72] + ([-1.12] if tip == 1 else []):
			o.kutu(_t(Vector3(x, 0.62, e * (_egri([[-2.2, 0.8], [-0.5, 0.886], [1.3, 0.872]], x) - 0.001))), Vector3(0.008, 0.55, 0.006), 0.002, renk.darkened(0.6))
		for x: float in [-0.22, -1.0]:
			o.kutu(_t(Vector3(x, 0.83, e * 0.878)), Vector3(0.16, 0.025, 0.03), 0.01, renk.lightened(0.1), "parlak")
	o.kutu(_t(Vector3(2.06, 0.44, 0)), Vector3(0.05, 0.14, 0.84), 0.02, Color("141518"))
	o.kutu(_t(Vector3(2.03, 0.62, 0)), Vector3(0.05, 0.05, 0.6), 0.015, Color("202226"))
	o.kutu(_t(Vector3(ar - 0.005, 0.38, 0)), Vector3(0.08, 0.16, 1.1), 0.03, Color("1a1b1e"))
	for q: Array in [[2.092, 0.5, 90.0], [ar - 0.012, 0.62, -90.0]]:
		o.kutu(_t(Vector3(q[0], q[1], 0)), Vector3(0.012, 0.11, 0.5), 0.003, Color("f2f2ee"))
		o.kutu(_t(Vector3(q[0] + 0.002 * signf(q[2]), q[1], 0.23 if q[2] < 0.0 else 0.23)), Vector3(0.012, 0.1, 0.04), 0.002, Color("2a4fa8"))
		Props.label(n, plaka, Vector3(q[0] + 0.009 * signf(q[2]), q[1], -0.02), 20, Color("15171c"), Vector3(0, q[2], 0), 0.42)
	o.golge(Vector3(0, 0.002, 0), 0.0, 3.7, 1.45, 0.62, 0.3)
	o.kur(n)
	Mutfak.kati(n, Vector3(2.08 - ar, 1.45, 1.76), Vector3((2.08 + ar) * 0.5, 0.725, 0))
	return n


static func tekerlek(o: Ofis, p: Vector3, e: float, r: float) -> void:
	var t := Transform3D(Basis(Vector3.RIGHT, e * PI * 0.5), p)
	# çamurluk boşluğu
	o.torna(t, [[r * 1.17, 0.06], [r * 1.17, 0.104], [0.0, 0.104]], Color("0c0d0f"), 26)
	o.torna(t, [[r, 0.02], [r, 0.112], [r * 0.95, 0.105], [r * 0.6, 0.105]], Color("17181a"), 26)
	o.torna(t, [[r * 0.98, 0.1], [r * 0.95, 0.118], [r * 0.66, 0.122], [r * 0.63, 0.112]], Color("1c1d20"), 26)
	o.torna(t, [[r * 0.64, 0.121], [r * 0.6, 0.124], [r * 0.56, 0.108], [0.0, 0.106]], Color("3a3d42"), 24, "parlak")
	for k in 5:
		o.kutu(t * Transform3D(Basis(Vector3.UP, TAU * k / 5.0), Vector3.ZERO) * _t(Vector3(r * 0.32, 0.114, 0)), Vector3(r * 0.58, 0.014, r * 0.17), 0.005, Color("b9bdc2"), "parlak")
	o.torna(t, [[r * 0.14, 0.112], [r * 0.12, 0.126], [0.0, 0.127]], Color("8f9498"), 14, "parlak")


## Personel servisi: Büro minibüsüyle aynı model, beyaz boyalı, kendi plakasıyla; arka camında yazı (burnu +x)
static func servis(ata: Node3D) -> void:
	var cam := preload("res://scripts/level/hardware_store.gd").servis_minibusu(ata)
	if cam != Vector3.ZERO:
		Props.label(ata, "SERVİS 14:53", cam, 30, Color("e8e2d2"), Vector3(0, -90, 0), 1.0)
	var o := Ofis.new()
	o.golge(Vector3(0, 0.002, 0), 0.0, 5.2, 1.8, 0.62, 0.32)
	o.kur(ata)
	Mutfak.kati(ata, Vector3(5.2, 2.3, 1.9), Vector3(0, 1.15, 0))


# ---------------------------------------------------------------- durak, pano, büfe, gazete standı

## Durak: sundurma (kavisli çatı, cam arka ve yan), tahta bank, ışıklı pano, tabela direği. st: sundurmanın orta ön noktası
static func durak(ata: Node3D, st: Vector3) -> void:
	var o := Ofis.new()
	var g := Vector3(0, 0.13, 0)
	for x: float in [-1.75, 1.75]:
		o.kutu(_t(st + g + Vector3(x, 1.2, -0.72)), Vector3(0.09, 2.4, 0.09), 0.02, KOYU)
		o.kutu(_t(st + g + Vector3(x, 2.38, -0.2)), Vector3(0.07, 0.1, 1.3), 0.02, KOYU)
	# kavisli çatı
	for k in 7:
		var a := (k - 3) * 0.075
		o.kutu(_t(st + g + Vector3(0, 2.52 - 0.02 * absf(k - 3.0) * absf(k - 3.0) * 0.35, -0.2 + (k - 3) * 0.215), 0.0, Vector3(a, 0, 0)), Vector3(3.8, 0.045, 0.225), 0.008, Color("3f6f98") if k in [0, 6] else Color("8fa9bb"))
	o.kutu(_t(st + g + Vector3(0, 2.42, 0.47)), Vector3(3.84, 0.16, 0.06), 0.02, Color("23486e"))
	# cam arka: üç göz, alüminyum kuşaklar
	for i in 3:
		o.kutu(_t(st + g + Vector3(-1.16 + i * 1.16, 1.3, -0.72)), Vector3(1.1, 1.9, 0.012), 0.003, Color(0.75, 0.88, 0.95, 0.2), "cam")
	for y: float in [0.34, 2.27]:
		o.kutu(_t(st + g + Vector3(0, y, -0.72)), Vector3(3.5, 0.05, 0.05), 0.012, KOYU)
	for x: float in [-0.58, 0.58]:
		o.kutu(_t(st + g + Vector3(x, 1.3, -0.72)), Vector3(0.035, 1.95, 0.04), 0.01, KOYU)
	# yan ışıklı pano (batı yanı)
	o.kutu(_t(st + g + Vector3(-1.75, 1.35, -0.14)), Vector3(0.14, 1.95, 1.1), 0.03, KOYU)
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(st + g + Vector3(-1.75 + e * 0.073, 1.38, -0.14)), Vector3(0.006, 1.74, 0.96), 0.002, Color("e9b23c"), "parlak")
		o.kutu(_t(st + g + Vector3(-1.75 + e * 0.077, 0.86, -0.14)), Vector3(0.004, 0.68, 0.96), 0.001, Color("b3261e"), "parlak")
		o.torna(Transform3D(Basis(Vector3.BACK, -e * PI * 0.5), st + g + Vector3(-1.75 + e * 0.078, 1.45, -0.14)), [[0.3, 0.0], [0.29, 0.003], [0.13, 0.004], [0.13, 0.0]], Color("a8642c"), 26)
		for k in 12:
			var a := TAU * k / 12.0
			o.kutu(_t(st + g + Vector3(-1.75 + e * 0.083, 1.45 + sin(a) * 0.21, -0.14 + cos(a) * 0.21)), Vector3(0.003, 0.02, 0.03), 0.001, Color("f4e6c0"))
		Props.label(ata, "SICAK\nSİMİT", st + g + Vector3(-1.75 + e * 0.082, 0.86, -0.14), 52, Color("fff4dc"), Vector3(0, e * 90.0, 0), 0.8)
	# bank: beş ahşap çıta, iki döküm ayak
	for k in 5:
		o.kutu(_t(st + Vector3(0.35, 0.565, -0.56 + k * 0.085)), Vector3(2.1, 0.035, 0.07), 0.01, Color("8a5e3a").darkened(0.05 * (k % 2)))
	for x: float in [-0.45, 1.15]:
		o.kutu(_t(st + Vector3(x, 0.34, -0.39)), Vector3(0.06, 0.42, 0.34), 0.02, KOYU)
	# tabela direği ve sefer çizelgesi
	var d := st + Vector3(2.75, 0.13, 0.35)
	o.boru(d, d + Vector3(0, 3.1, 0), 0.04, ALU, "parlak", 12)
	o.torna(_t(d), [[0.13, 0.0], [0.13, 0.02], [0.05, 0.04], [0.05, 0.1]], ALU, 14)
	o.kutu(_t(d + Vector3(0, 2.78, 0.06)), Vector3(1.8, 0.5, 0.06), 0.03, Color("f0c632"))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(d + Vector3(0, 2.78 + e * 0.235, 0.06)), Vector3(1.82, 0.035, 0.075), 0.012, Color("23486e"))
	o.kutu(_t(d + Vector3(0, 1.5, 0.05)), Vector3(0.36, 0.5, 0.03), 0.012, KOYU)
	o.kutu(_t(d + Vector3(0, 1.5, 0.067)), Vector3(0.32, 0.46, 0.004), 0.001, Color("f4f2ea"))
	o.kutu(_t(d + Vector3(0, 1.69, 0.07)), Vector3(0.32, 0.07, 0.003), 0.001, Color("23486e"))
	for k in 9:
		for s in 3:
			o.kutu(_t(d + Vector3(-0.1 + s * 0.1, 1.62 - k * 0.04, 0.07)), Vector3(0.07, 0.011, 0.002), 0.0005, Color("6a6d72"))
	# çöp kutusu
	var ck := st + Vector3(2.1, 0.13, -0.75)
	o.torna(_t(ck), [[0.19, 0.0], [0.22, 0.05], [0.24, 0.7], [0.26, 0.72], [0.26, 0.77], [0.2, 0.8], [0.18, 0.74], [0.0, 0.72]], Color("4a6a52"), 20)
	o.golge(st + Vector3(0.35, 0.13, -0.4), 0.0, 2.0, 0.3, 0.35, 0.2)
	o.golge(ck, 0.0, 0.4, 0.4, 0.4, 0.15)
	o.kur(ata)
	for k: Array in [[Vector3(3.6, 2.4, 0.1), Vector3(0, 1.2, -0.72)], [Vector3(0.16, 2.4, 1.14), Vector3(-1.75, 1.2, -0.14)], [Vector3(2.1, 0.46, 0.42), Vector3(0.35, 0.23, -0.39)],
			[Vector3(0.12, 3.0, 0.12), Vector3(2.75, 1.5, 0.35)], [Vector3(0.48, 0.8, 0.48), Vector3(2.1, 0.4, -0.75)], [Vector3(0.12, 2.4, 0.12), Vector3(1.75, 1.2, -0.72)]]:
		Mutfak.kati(ata, k[0], st + g + (k[1] as Vector3))


## Reklam panosu: iki çelik ayak, derin kasa, üstte üç ışık kolu. bp: yer ortası; yüz 4,6 × 2,2 m, ortası 3,8 m
static func pano(ata: Node3D, bp: Vector3, zemin_: Color, serit: Color) -> void:
	var o := Ofis.new()
	for x: float in [-1.5, 1.5]:
		o.kutu(_t(bp + Vector3(x, 1.45, -0.1)), Vector3(0.16, 2.7, 0.2), 0.02, Color("4a5058"))
		o.kutu(_t(bp + Vector3(x, 0.17, -0.1)), Vector3(0.42, 0.08, 0.42), 0.015, Color("8e8b84"))
		for e: float in [-0.13, 0.13]:
			o.torna(_t(bp + Vector3(x + e, 0.21, 0.03)), [[0.02, 0.0], [0.02, 0.03], [0.0, 0.035]], Color("9aa0a4"), 6)
	o.kutu(_t(bp + Vector3(0, 3.8, -0.06)), Vector3(4.86, 2.46, 0.2), 0.03, Color("3a4048"))
	o.kutu(_t(bp + Vector3(0, 3.8, 0.045)), Vector3(4.6, 2.2, 0.02), 0.005, zemin_)
	o.kutu(_t(bp + Vector3(0, 2.86, 0.056)), Vector3(4.6, 0.32, 0.006), 0.002, serit)
	o.kutu(_t(bp + Vector3(0, 3.045, 0.056)), Vector3(4.6, 0.035, 0.006), 0.002, serit.lightened(0.45))
	for x: float in [-1.5, 0.0, 1.5]:
		o.boru(bp + Vector3(x, 5.0, -0.05), bp + Vector3(x, 5.28, 0.5), 0.02, ALU, "mat", 6)
		o.kutu(_t(bp + Vector3(x, 5.27, 0.56), 0.0, Vector3(0.7, 0, 0)), Vector3(0.34, 0.07, 0.2), 0.02, KOYU)
	o.kur(ata)
	for x: float in [-1.5, 1.5]:
		Mutfak.kati(ata, Vector3(0.24, 2.6, 0.28), bp + Vector3(x, 1.43, -0.1))


## Büfe: yuvarlak köşeli sac kulübe; önde tezgâh boşluğu, arkada cips ve bisküvi rafı, tost makinesi, yanda içecek dolabı
static func bufe(ata: Node3D, p: Vector3, yazi: String) -> void:
	var n := Node3D.new()
	n.position = p + Vector3(0, 0.13, 0)
	ata.add_child(n)
	var o := Ofis.new()
	var k1 := Color("b3261e")
	o.kutu(_t(Vector3(0, 0.06, 0)), Vector3(3.04, 0.12, 2.04), 0.02, Color("5a5d62"))
	o.kutu(_t(Vector3(0, 0.55, 0.93)), Vector3(3.0, 0.9, 0.12), 0.03, k1)
	for i in 6:
		o.kutu(_t(Vector3(-1.2 + i * 0.48, 0.55, 0.995)), Vector3(0.4, 0.7, 0.02), 0.01, k1.lightened(0.07))
	o.kutu(_t(Vector3(0, 1.32, -0.95)), Vector3(3.0, 2.5, 0.1), 0.02, Color("d8d2c4"))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(Vector3(e * 1.46, 1.32, 0.0)), Vector3(0.1, 2.5, 1.95), 0.03, k1)
		o.kutu(_t(Vector3(e * 1.44, 1.32, 0.93)), Vector3(0.14, 2.5, 0.14), 0.04, Color("e8e4da"))
	o.kutu(_t(Vector3(0, 1.03, 0.9)), Vector3(2.8, 0.05, 0.5), 0.015, Color("c9ced2"), "parlak")
	# raflar: cips, bisküvi, su
	var pr := [Color("d8402a"), Color("e8b02a"), Color("2f6ab0"), Color("3f8a4a"), Color("8a3a8a"), Color("e07a2a"), Color("efe8d8")]
	for s in 4:
		o.kutu(_t(Vector3(0, 0.95 + s * 0.38, -0.78)), Vector3(2.8, 0.025, 0.26), 0.006, Color("a8adb2"))
		for i in 15:
			var hh := 0.24 + 0.05 * ((i + s) % 3)
			o.kutu(_t(Vector3(-1.29 + i * 0.184, 0.965 + s * 0.38 + hh * 0.5, -0.76), 0.06 * sin(i * 2.1 + s)), Vector3(0.155, hh, 0.07), 0.022, pr[(i * 3 + s * 2) % 7], "parlak")
			o.kutu(_t(Vector3(-1.29 + i * 0.184, 0.965 + s * 0.38 + hh * 0.55, -0.722)), Vector3(0.1, hh * 0.3, 0.006), 0.002, pr[(i * 3 + s * 2 + 3) % 7])
	# tezgâhta: tost makinesi, çay kazanı, simitli cam fanus, sakız standı
	o.kutu(_t(Vector3(-1.0, 1.13, 0.75)), Vector3(0.42, 0.14, 0.34), 0.02, Color("8f959a"), "parlak")
	o.kutu(_t(Vector3(-1.0, 1.25, 0.74), 0.0, Vector3(-0.18, 0, 0)), Vector3(0.42, 0.08, 0.34), 0.02, KOYU, "parlak")
	o.torna(_t(Vector3(-0.45, 1.055, 0.76)), [[0.13, 0.0], [0.15, 0.03], [0.15, 0.3], [0.1, 0.35], [0.06, 0.36], [0.09, 0.42], [0.08, 0.5], [0.02, 0.53], [0.0, 0.54]], Color("c4c8cc"), 22, "parlak")
	o.kutu(_t(Vector3(0.35, 1.21, 0.86)), Vector3(0.62, 0.3, 0.36), 0.02, Color(0.85, 0.93, 0.96, 0.18), "cam")
	for i in 8:
		_simit(o, _t(Vector3(0.14 + (i % 4) * 0.14, 1.09 + (i / 4) * 0.045, 0.82 + 0.06 * (i % 2)), i * 0.7, Vector3(0.2, 0, 0.12 * sin(i * 2.0))), 0.07)
	for s in 3:
		for i in 4:
			o.kutu(_t(Vector3(0.88 + i * 0.1, 1.08 + s * 0.07, 0.98 - s * 0.06)), Vector3(0.085, 0.05, 0.05), 0.008, pr[(i + s * 2) % 7])
	# çatı, saçak, ışıklı tabela
	o.kutu(_t(Vector3(0, 2.62, 0.1)), Vector3(3.3, 0.12, 2.4), 0.04, Color("e8e4da"))
	o.kutu(_t(Vector3(0, 2.9, 1.08)), Vector3(3.3, 0.5, 0.16), 0.05, Color("f6f2e6"), "parlak")
	o.kutu(_t(Vector3(0, 2.67, 1.165)), Vector3(3.2, 0.05, 0.01), 0.003, k1)
	Props.label(n, yazi, Vector3(0, 2.92, 1.166), 26, Color("1d2330"), Vector3.ZERO, 3.0)
	o.kutu(_t(Vector3(0, 2.53, 0.3)), Vector3(1.6, 0.03, 0.14), 0.008, Color("fffdf0"), "parlak")
	dolap(o, Vector3(1.92, -0.0, 0.62), 0.0, Color("2f5fa8"))
	for i in 3:      # su kolileri
		o.kutu(_t(Vector3(-1.95, 0.14 + i * 0.25, 0.55), 0.05 * i), Vector3(0.5, 0.24, 0.36), 0.04, Color("a9cbe0"), "parlak")
	o.golge(Vector3(0, 0, 0), 0.0, 3.0, 2.0, 0.5, 0.25)
	o.kur(n)
	C.tente(n, Vector3(0, 2.52, 1.0), 2.9, 0.75, 0.34, Color("b3261e"), Color("f4eede"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 2.3, 0.2)
	l.light_color = Color("fff2d8")
	l.light_energy = 0.8
	l.omni_range = 2.4
	n.add_child(l)
	Mutfak.kati(n, Vector3(3.0, 2.6, 2.0), Vector3(0, 1.3, 0))
	Mutfak.kati(n, Vector3(0.7, 1.9, 0.6), Vector3(1.92, 0.95, 0.57))      # içecek dolabı
	Mutfak.kati(n, Vector3(0.55, 0.76, 0.4), Vector3(-1.95, 0.38, 0.55))      # su kolileri


static func _simit(o: Ofis, t: Transform3D, r: float) -> void:
	var once := Vector3(r, 0, 0)
	for k in range(1, 13):
		var a := TAU * k / 12.0
		var q := Vector3(cos(a) * r, 0, sin(a) * r)
		o.boru(t * once, t * q, r * 0.24, Color("a8642c"), "mat", 7)
		once = q


## Gazete standı: eğik tel raf, üst sırada dergiler, altta gazeteler; ortası manşete ayrık. np: yer ortası
static func stant(ata: Node3D, np: Vector3) -> void:
	var n := Node3D.new()
	n.position = np + Vector3(0, 0.13, 0)
	ata.add_child(n)
	var o := Ofis.new()
	var y := Color("23486e")
	for e: float in [-1.0, 1.0]:
		o.boru(Vector3(e * 0.95, 0.0, 0.32), Vector3(e * 0.95, 2.0, -0.1), 0.02, y, "parlak", 8)
		o.boru(Vector3(e * 0.95, 0.0, -0.42), Vector3(e * 0.95, 2.0, -0.12), 0.02, y, "parlak", 8)
		o.boru(Vector3(e * 0.95, 0.5, 0.21), Vector3(e * 0.95, 0.5, -0.33), 0.014, y, "parlak", 6)
	for q: Array in [[0.02, 0.32], [0.95, 0.12], [2.0, -0.1]]:
		o.boru(Vector3(-0.95, q[0], q[1]), Vector3(0.95, q[0], q[1]), 0.014, y, "parlak", 6)
	# arka tel, iki yanda dergi sıraları
	for i in 13:
		var x := -0.9 + i * 0.15
		o.boru(Vector3(x, 0.5, 0.2), Vector3(x, 1.98, -0.105), 0.004, Color("9aa0a4"), "parlak", 4)
	var eg := Vector3(-0.21, 0, 0)
	for s in 3:
		for e: float in [-1.0, 1.0]:
			for i in 2:
				C._dergi(o, _t(Vector3(e * (0.58 + i * 0.25), 1.78 - s * 0.36, -0.05 + s * 0.078), 0.0, eg), s * 4 + i + (2 if e > 0.0 else 0))
	# alt raf: gazete desteleri
	o.kutu(_t(Vector3(0, 0.56, 0.2)), Vector3(1.86, 0.03, 0.42), 0.008, y)
	for i in 4:
		var p := Vector3(-0.69 + i * 0.46, 0.575, 0.2)
		for j in 7:
			o.kutu(_t(p + Vector3(0, 0.006 + j * 0.011, 0), sin(j * 2.3 + i) * 0.04), Vector3(0.4, 0.009, 0.3), 0.003, Color("ebe5d4").darkened(0.03 * (j % 3)))
		o.kutu(_t(p + Vector3(0, 0.08, -0.1)), Vector3(0.36, 0.001, 0.06), 0.0004, [Color("b3262d"), Color("1d2330"), Color("2f5fa8"), Color("2f7a3e")][i])
		o.kutu(_t(p + Vector3(-0.09, 0.08, 0.035)), Vector3(0.16, 0.001, 0.14), 0.0004, Color("7d7a72"))
		for q in 7:
			o.kutu(_t(p + Vector3(0.09, 0.08, -0.03 + q * 0.021)), Vector3(0.16, 0.001, 0.007), 0.0003, Color("8f8a7e"))
	# manşetin kıskaçları
	for e: float in [-0.2, 0.2]:
		o.kutu(_t(Vector3(e, 1.77, -0.02), 0.0, eg), Vector3(0.03, 0.07, 0.03), 0.006, Color("c89a60"))
	o.golge(Vector3.ZERO, 0.0, 1.8, 0.7, 0.45, 0.2)
	o.kur(n)
	Mutfak.kati(n, Vector3(1.95, 2.0, 0.78), Vector3(0, 1.0, -0.04))


## Simitçi arabası (hazır model) ve üstünde yazı
static func simitci(ata: Node3D, p: Vector3) -> void:
	Mutfak.esya(ata, "istanbul2026/istanbul2026_simit_tezgahi", p + Vector3(0, 0.13, 0), Vector3(1.3, 1.75, 0.85), -90.0)
	var o := Ofis.new()
	o.kutu(_t(p + Vector3(0, 0.69, 0.655)), Vector3(0.6, 0.16, 0.02), 0.006, Color("f2ead2"))
	o.golge(p + Vector3(0, 0.13, 0), 0.0, 0.7, 1.1, 0.45, 0.2)
	o.kur(ata)
	Props.label(ata, "SİMİT 20 TL", p + Vector3(0, 0.69, 0.67), 26, Color("a8262a"), Vector3.ZERO, 0.55)
	Mutfak.kati(ata, Vector3(0.82, 1.7, 1.3), p + Vector3(0, 0.98, 0))


## Sakabaşı çeşmesi: mermer ayna taşı, sivri kemer, kurna, pirinç musluk. p: yer ortası (yüzü +z)
static func cesme(ata: Node3D, p: Vector3, yazi: String) -> void:
	var o := Ofis.new()
	var b := p + Vector3(0, 0.13, 0)
	var m := Color("d8d2c2")
	o.kutu(_t(b + Vector3(0, 1.2, -0.12)), Vector3(2.0, 2.4, 0.5), 0.02, m.darkened(0.12))
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(b + Vector3(e * 0.95, 1.15, 0.12)), Vector3(0.28, 2.3, 0.3), 0.025, m)
		o.kutu(_t(b + Vector3(e * 0.95, 2.12, 0.13)), Vector3(0.36, 0.12, 0.38), 0.03, m.lightened(0.1))
		o.kutu(_t(b + Vector3(e * 0.95, 0.12, 0.13)), Vector3(0.36, 0.24, 0.38), 0.03, m.lightened(0.05))
	o.kutu(_t(b + Vector3(0, 2.45, 0.02)), Vector3(2.4, 0.14, 0.72), 0.04, m.lightened(0.1))
	o.kutu(_t(b + Vector3(0, 2.6, 0.0)), Vector3(2.2, 0.16, 0.6), 0.05, m)
	# sivri kemer taşları
	for e: float in [-1.0, 1.0]:
		for k in 7:
			var a := (k + 0.5) / 7.0 * 1.12
			var q := Vector3(e * (-0.3 + cos(a) * 0.98), 1.02 + sin(a) * 0.98, 0.17)
			o.kutu(Transform3D(Basis(Vector3.BACK, e * a), b + q), Vector3(0.2, 0.17, 0.12), 0.012, m if k % 2 == 0 else Color("b8604a").lerp(m, 0.4))
	o.kutu(_t(b + Vector3(0, 0.95, 0.15)), Vector3(1.1, 0.9, 0.04), 0.012, m.lightened(0.08))
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), b + Vector3(0, 1.12, 0.175)), [[0.2, 0.0], [0.19, 0.02], [0.15, 0.022], [0.14, 0.01], [0.0, 0.014]], m, 24)
	o.boru(b + Vector3(0, 1.0, 0.17), b + Vector3(0, 1.0, 0.33), 0.022, Color("b8923a"), "parlak", 10)
	o.boru(b + Vector3(0, 1.0, 0.32), b + Vector3(0, 0.93, 0.34), 0.018, Color("b8923a"), "parlak", 10)
	o.kutu(_t(b + Vector3(0, 1.05, 0.27)), Vector3(0.1, 0.02, 0.02), 0.006, Color("b8923a"), "parlak")
	# kurna: dört yan, içinde su
	for e: float in [-1.0, 1.0]:
		o.kutu(_t(b + Vector3(e * 0.68, 0.25, 0.5)), Vector3(0.12, 0.5, 0.66), 0.03, m)
	o.kutu(_t(b + Vector3(0, 0.25, 0.8)), Vector3(1.48, 0.5, 0.12), 0.03, m)
	o.kutu(_t(b + Vector3(0, 0.2, 0.48)), Vector3(1.3, 0.36, 0.6), 0.01, Color("5a7a80"), "parlak")
	o.boru(b + Vector3(0, 0.92, 0.34), b + Vector3(0, 0.38, 0.36), 0.008, Color("cfe4ea"), "parlak", 7)
	o.golge(b + Vector3(0, 0, 0.3), 0.0, 2.2, 1.0, 0.45, 0.2)
	o.kur(ata)
	Props.label(ata, yazi, b + Vector3(0, 2.61, 0.31), 24, Color("5a4a30"), Vector3.ZERO, 1.9)
	Mutfak.kati(ata, Vector3(2.2, 2.6, 1.1), b + Vector3(0, 1.3, 0.2))


## Caddenin batı ucunu kapatan selâtin camisi (Yeni Cami): kademeli kubbeler, iki minare
static func cami(ata: Node3D, p: Vector3) -> void:
	var o := Ofis.new()
	var tas := Color("b5ada0")
	var kur := Color("7d8a92")
	o.kutu(_t(p + Vector3(0, 6.0, 0)), Vector3(26, 12, 38), 0.2, tas)
	o.kutu(_t(p + Vector3(0, 13.5, 0)), Vector3(21, 4, 27), 0.3, tas)
	o.kutu(_t(p + Vector3(0, 12.1, 0)), Vector3(26.6, 0.5, 38.6), 0.1, tas.lightened(0.1))
	var kubbe := func(c: Vector3, r: float, h: float) -> void:
		var pr: Array = [[r * 1.04, -h], [r * 1.04, 0.0]]
		for k in 9:
			var a := PI * 0.5 * k / 8.0
			pr.append([maxf(cos(a) * r, 0.02), sin(a) * r * 0.82])
		o.torna(_t(c), pr.slice(0, 2), tas, 26)
		o.torna(_t(c), pr.slice(1), kur, 26)
		o.torna(_t(c + Vector3(0, r * 0.82, 0)), [[0.1 + r * 0.02, 0.0], [0.05, r * 0.12], [0.12, r * 0.16], [0.03, r * 0.26], [0.0, r * 0.34]], Color("c8a24a"), 8)
	kubbe.call(p + Vector3(0, 19.0, 0), 8.6, 3.6)
	for q: Vector3 in [Vector3(9.0, 15.5, 0), Vector3(-9.0, 15.5, 0), Vector3(0, 15.5, 10.5), Vector3(0, 15.5, -10.5)]:
		kubbe.call(p + q, 6.4, 1.0)
	for x: float in [-9.5, 9.5]:
		for z: float in [-13.5, 13.5]:
			kubbe.call(p + Vector3(x, 14.6, z), 3.2, 2.4)
	for i in 5:
		kubbe.call(p + Vector3(11.0, 12.6, -14.0 + i * 7.0), 2.6, 0.6)
	# pencere sıraları (doğu yüzü)
	for s in 3:
		for i in 9:
			var c := p + Vector3(13.03, 2.6 + s * 3.4, -15.2 + i * 3.8)
			o.kutu(_t(c), Vector3(0.1, 1.9, 1.3), 0.03, Color("4a5258"))
			o.torna(Transform3D(Basis(Vector3.BACK, -PI * 0.5), c + Vector3(-0.05, 0.95, 0)), [[0.65, 0.0], [0.65, 0.1], [0.0, 0.1]], Color("4a5258"), 14)
	for z: float in [-21.0, 21.0]:
		var c := p + Vector3(8.0, 0, z)
		o.torna(_t(c), [[2.1, 0.0], [2.1, 13.0], [1.5, 15.0], [1.5, 27.0], [1.9, 27.8], [2.1, 28.2], [2.1, 29.2], [1.35, 29.2], [1.35, 37.0], [1.75, 37.8], [1.95, 38.2], [1.95, 39.2], [1.2, 39.2], [1.2, 45.0], [1.45, 45.2]], tas.lightened(0.06), 14)
		Mutfak.kati(ata, Vector3(3.8, 12.0, 3.8), c + Vector3(0, 6.0, 0))
		o.torna(_t(c), [[1.5, 45.2], [0.1, 54.0], [0.05, 55.2], [0.0, 55.4]], kur, 14)
	o.kur(ata)
	Mutfak.kati(ata, Vector3(26, 12, 38), p + Vector3(0, 6.0, 0))

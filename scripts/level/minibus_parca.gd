extends RefCounted
## Büro minibüsünün parçaları (tek ağ): tekerlek, tampon, ızgara, far, ayna, plaka, kapı kolu, stop camı, silecek, oluk, anten, egzoz.
## Model bunları bulanık dokuyla gösteriyordu; tampon kütük gibiydi. vx: model biriminden (ön +x, boy 1) minibüsün yereline.
## class_name YOK: preload ile.

const Ofis := preload("res://scripts/level/ofis.gd")
const K := preload("res://scripts/level/minibus_kasa.gd")
const KARA := Color("1c1d1f")
const KROM := Color("b9bec4")


static func tak(van: Node3D, vx: Transform3D, plaka := "34 ZB 1453") -> void:
	var o := Ofis.new()
	var sx := vx.basis.x.length()
	var sy := vx.basis.y.length()
	var sz := vx.basis.z.length()
	var on := vx.basis.x.normalized()
	var ust := vx.basis.y.normalized()
	var yan := ust.cross(on).normalized()
	var ys := signf(yan.dot(vx.basis.z))      # modelin +z'si yerelde hangi yanda
	var b := Basis(yan, ust, on)
	var kutu := func(p: Vector3, boy: Vector3, r: float, renk: Color, tur := "mat", yaw := 0.0) -> void:      # boy: metre (en, yükseklik, derinlik)
		o.kutu(Transform3D(b * Basis(Vector3.UP, yaw), vx * p), boy, r, renk, tur)
	# Arka tampon: kalın plastik gövde, basamak dişleri, köşeyi dönen uç, krom çıta, iki lastik tampon
	kutu.call(Vector3(-0.4945, -0.110, 0), Vector3(0.385 * sz, 0.058 * sy, 0.034 * sx), 0.035, KARA)
	kutu.call(Vector3(-0.5145, -0.099, 0), Vector3(0.36 * sz, 0.022, 0.014), 0.006, KROM, "metal")
	for s: float in [-1.0, 1.0]:
		kutu.call(Vector3(-0.4800, -0.110, s * 0.2005), Vector3(0.018 * sz, 0.058 * sy, 0.062 * sx), 0.030, KARA)
		kutu.call(Vector3(-0.5150, -0.110, s * 0.088), Vector3(0.075, 0.215, 0.060), 0.022, Color("131415"))
		kutu.call(Vector3(-0.5120, -0.124, s * 0.150), Vector3(0.12, 0.035, 0.012), 0.005, Color("7c1512"), "parlak")
	for k in 9:
		kutu.call(Vector3(-0.4960 + 0.0022 * (k % 2), -0.0805, -0.120 + k * 0.030), Vector3(0.075, 0.006, 0.10), 0.003, Color("2a2b2d"))
	# Ön tampon: orta parça ve geriye kıvrılan iki uç
	kutu.call(Vector3(0.4915, -0.112, 0), Vector3(0.25 * sz, 0.054 * sy, 0.034 * sx), 0.035, KARA)
	kutu.call(Vector3(0.5085, -0.104, 0), Vector3(0.245 * sz, 0.022, 0.012), 0.005, KROM, "metal")
	for s: float in [-1.0, 1.0]:
		var egim := atan2(0.0145 * sx, 0.078 * sz) * s * ys
		kutu.call(Vector3(0.4800, -0.112, s * 0.158), Vector3(0.090 * sz, 0.054 * sy, 0.040 * sx), 0.035, KARA, "mat", egim)
		kutu.call(Vector3(0.4992, -0.104, s * 0.158), Vector3(0.080 * sz, 0.022, 0.012), 0.005, KROM, "metal", egim)
		kutu.call(Vector3(0.4700, -0.112, s * 0.2005), Vector3(0.014 * sz, 0.054 * sy, 0.050 * sx), 0.025, KARA)
	# Plakalar
	for q: Array in [[-0.4866, -0.0530, 180.0], [0.5105, -0.1220, 0.0]]:
		var f := -1.0 if q[0] < 0.0 else 1.0
		var p := Vector3(q[0], q[1], 0)
		kutu.call(p, Vector3(0.545, 0.135, 0.012), 0.008, Color("26282b"))
		kutu.call(p + Vector3(f * 0.0014, 0, 0), Vector3(0.520, 0.110, 0.008), 0.006, Color("eceded"), "parlak")
		var sol := yan * (0.240 * f)      # bakana göre solda mavi şerit
		o.kutu(Transform3D(b, vx * (p + Vector3(f * 0.0022, 0, 0)) - sol), Vector3(0.042, 0.108, 0.005), 0.003, Color("1c3f94"), "parlak")
		var yer := vx * (p + Vector3(f * 0.0030, 0, 0))
		var l := Props.label(van, plaka, yer + yan * (0.022 * f), 48, Color("121314"), Vector3(0, q[2], 0), 0.44)
		l.double_sided = false
		l.outline_size = 0
	kutu.call(Vector3(-0.4875, -0.0350, 0), Vector3(0.20, 0.024, 0.030), 0.008, Color("2a2b2d"))      # plaka lambası
	# Stop camları: kırmızı, turuncu, beyaz; gövdenin köşesine gömülü, köşeyi döner
	for s: float in [-1.0, 1.0]:
		var lx := K.arka_x(-0.040, 0.178) + 0.0105
		kutu.call(Vector3(lx, -0.040, s * 0.1945), Vector3(0.0400 * sz, 0.058 * sy, 0.028 * sx), 0.022, Color("18191a"))
		for q: Array in [[-0.0560, 0.0190, Color("a3160f")], [-0.0368, 0.0140, Color("d9d6cf")], [-0.0220, 0.0120, Color("cf6a12")]]:
			kutu.call(Vector3(lx - 0.0006, q[0], s * 0.1948), Vector3(0.0385 * sz, float(q[1]) * sy, 0.0295 * sx), 0.018, q[2], "parlak")
	# Kapı kolları: kara yuva, krom kol, anahtar deliği
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.140, 0.0180], [0.072, 0.0180]]:
			if q[0] < 0.1 and s < 0.0:
				continue      # sürgülü kapı yalnız kaldırım yanında
			var p := Vector3(q[0], q[1], s * K.yan_z(q[0], q[1]))
			var d := yan * (ys * s)
			o.kutu(Transform3D(b, vx * p), Vector3(0.010, 0.062, 0.185), 0.004, Color("131415"))
			o.kutu(Transform3D(b, vx * p + d * 0.020 + ust * 0.008), Vector3(0.014, 0.026, 0.150), 0.006, KROM, "metal")
			for e: float in [-1.0, 1.0]:
				o.kutu(Transform3D(b, vx * p + d * 0.010 + ust * 0.008 + on * (e * 0.066)), Vector3(0.020, 0.020, 0.016), 0.004, KROM.darkened(0.2), "metal")
			o.boru(vx * p - on * 0.115 + ust * 0.004, vx * p - on * 0.115 + ust * 0.004 + d * 0.012, 0.013, KROM.darkened(0.1), "metal", 14)
	var ka := K.arka_x(0.030, 0.0) - 0.0010
	kutu.call(Vector3(ka, 0.0300, 0), Vector3(0.20, 0.070, 0.012), 0.010, Color("131415"))
	kutu.call(Vector3(ka - 0.0035, 0.0325, 0), Vector3(0.16, 0.026, 0.022), 0.008, KROM, "metal")
	kutu.call(Vector3(ka - 0.0020, 0.0235, 0), Vector3(0.034, 0.020, 0.014), 0.006, KROM.darkened(0.2), "metal")
	# Silecekler: arkada bir, önde iki; süpürgesi cama değer
	var cam_ar := func(y: float, z: float, pay: float) -> Vector3: return vx * Vector3(K.arka_x(y, z) - pay, y, z)
	var cam_on := func(y: float, z: float, pay: float) -> Vector3: return vx * Vector3(K.on_x(y, z) + pay, y, z)
	var mil: Vector3 = cam_ar.call(0.0665, 0.010, 0.0)
	o.boru(mil + on * 0.02, mil - on * 0.030, 0.017, KARA, "mat", 12)
	o.boru(mil - on * 0.022, cam_ar.call(0.0920, -0.062, 0.0040), 0.0065, KARA, "mat", 6)
	o.boru(cam_ar.call(0.0885, -0.008, 0.0020), cam_ar.call(0.0965, -0.118, 0.0020), 0.0075, Color("0f1011"), "mat", 6)
	for q: Array in [[0.030, 0.105], [-0.110, -0.035]]:
		var m0: Vector3 = cam_on.call(0.0545, q[0], 0.0)
		o.boru(m0 - ust * 0.02, m0 + ust * 0.022, 0.014, KARA, "mat", 10)
		o.boru(m0 + ust * 0.016, cam_on.call(0.0800, lerpf(q[0], q[1], 0.60), 0.0042), 0.0062, KARA, "mat", 6)
		for k in 3:
			var t0 := k / 3.0
			var t1 := (k + 1) / 3.0
			o.boru(cam_on.call(lerpf(0.0725, 0.0850, t0), lerpf(q[0] - 0.012, q[1] + 0.022, t0), 0.0018), cam_on.call(lerpf(0.0725, 0.0850, t1), lerpf(q[0] - 0.012, q[1] + 0.022, t1), 0.0018), 0.0075, Color("0f1011"), "mat", 6)
	# Yağmur oluğu, anten, egzoz
	for s: float in [-1.0, 1.0]:
		var ol: Array = []
		for k in 9:
			var x := lerpf(-0.440, 0.232, k / 8.0)
			ol.append(vx * Vector3(x, 0.2030, s * (K.yan_z(x, 0.2030) + 0.0012)))
		for k in 8:
			o.boru(ol[k], ol[k + 1], 0.010, Color("70767c"), "parlak", 6)
	_yuz(o, vx, b, sz, sy, sx, ys)
	_tekerler(o, vx, yan * ys, on, ust, sx)
	for s: float in [-1.0, 1.0]:      # yan ayna: iki kol, yuvarlak kabuk (camı kasanın ağında)
		var ay := K.ayna_yeri(s)
		for q: Array in [[0.070, -0.020], [0.079, 0.012]]:
			o.boru(vx * Vector3(0.322, q[0], s * (K.yan_z(0.322, q[0]) - 0.003)), vx * (ay + Vector3(0.002, q[1], -s * 0.006)), 0.012, KARA, "mat", 8)
		o.kutu(Transform3D(b, vx * Vector3(0.322, 0.0745, s * (K.yan_z(0.322, 0.0745) + 0.0006))), Vector3(0.022, 0.085, 0.075), 0.008, KARA)
		o.kutu(Transform3D(b, vx * (ay + Vector3(0.0015, 0, 0))), Vector3(0.0425 * sz, 0.0560 * sy, 0.0195 * sx), 0.030, Color("202225"), "mat")
		o.kutu(Transform3D(b, vx * (ay + Vector3(0.0050, 0, 0))), Vector3(0.0330 * sz, 0.0450 * sy, 0.0200 * sx), 0.045, Color("24262a"), "parlak")
	var ant: Vector3 = vx * Vector3(0.190, K.ust_y(0.190, -0.125) - 0.001, -0.125)
	o.boru(ant, ant + ust * 0.030, 0.016, KARA, "mat", 10)
	o.boru(ant + ust * 0.02, ant + ust * 0.62 - on * 0.30, 0.0030, Color("2a2b2d"), "mat", 5)
	o.boru(vx * Vector3(-0.440, -0.1580, 0.120), vx * Vector3(-0.512, -0.1600, 0.120), 0.030, Color("6a625a"), "metal", 14)
	o.boru(vx * Vector3(-0.5115, -0.1600, 0.120), vx * Vector3(-0.5128, -0.1600, 0.120), 0.024, Color("0c0b0a"), "mat", 14)
	o.kur(van)


## Burun: ızgara çıtaları, dörtgen farlar (krom çerçeve, yansıtıcı, nervürlü cam), köşeyi dönen sinyaller
static func _yuz(o: Ofis, vx: Transform3D, b: Basis, sz: float, sy: float, sx: float, ys: float) -> void:
	for k in 6:
		var y := -0.0655 + k * 0.0086
		var on: Array = []
		for j in 9:
			var z := lerpf(-0.112, 0.112, j / 8.0)
			on.append(vx * Vector3(K.on_x(y, z) + 0.0012, y, z))
		for j in 8:
			o.boru(on[j], on[j + 1], 0.0095, Color("2c2e31"), "parlak", 6)
	for s: float in [-1.0, 1.0]:
		var egim := s * ys * 0.21
		var fb := b * Basis(Vector3.UP, egim)
		var p := Vector3(K.on_x(-0.044, s * 0.1420), -0.0440, s * 0.1420)
		o.kutu(Transform3D(fb, vx * (p + Vector3(-0.0040, 0, 0))), Vector3(0.0480 * sz, 0.0520 * sy, 0.070), 0.022, Color("b9bec4"), "metal")
		o.kutu(Transform3D(fb, vx * (p + Vector3(-0.0022, 0, 0))), Vector3(0.0425 * sz, 0.0455 * sy, 0.066), 0.020, Color("8f979d"), "parlak")
		var yz := Transform3D(fb, vx * (p + Vector3(-0.0022, 0, 0)))
		o.torna(yz * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.0300)), [[0.084, 0.0], [0.084, 0.0060], [0.078, 0.0060], [0.060, 0.0040], [0.030, 0.0050], [0.0, 0.0075]], Color("dfe5e8"), 28, "parlak")
		for k in 7:
			var x := (k - 3) * 0.0235
			o.boru(yz * Vector3(x, -0.092, 0.0345), yz * Vector3(x, 0.092, 0.0345), 0.0016, Color("c9d0d4"), "parlak", 5)
		var q := Vector3(K.on_x(-0.044, s * 0.1800) - 0.0070, -0.0440, s * 0.1870)
		o.kutu(Transform3D(b * Basis(Vector3.UP, s * ys * 0.62), vx * q), Vector3(0.0300 * sz, 0.0480 * sy, 0.012 * sx), 0.020, Color("d2700f"), "parlak")


## Tekerlek: sırtı yivli lastik, delikli sac jant, göbek kapağı; çamurluk ağzında lastik dudak, içte kapalı davlumbaz, altta taban
static func _tekerler(o: Ofis, vx: Transform3D, dis: Vector3, on: Vector3, ust: Vector3, sx: float) -> void:
	for t: Vector2 in K.TEKER:
		for s: float in [-1.0, 1.0]:
			var y := dis * s
			var xf := Transform3D(Basis(on * s, y, (on * s).cross(y)).orthonormalized(), vx * Vector3(t.x, t.y, s * 0.2060))
			o.torna(xf, [[0.222, -0.19], [0.330, -0.19], [0.352, -0.170], [0.355, -0.135], [0.355, -0.045], [0.350, -0.014], [0.334, 0.004], [0.300, 0.012], [0.262, 0.010], [0.236, 0.000], [0.228, -0.014]], Color("1b1b1d"), 36)
			for r: float in [-0.150, -0.110, -0.070]:      # sırtın çevre yivleri
				o.torna(xf, [[0.3560, r], [0.3560, r + 0.010]], Color("0b0b0c"), 36)
			o.torna(xf, [[0.234, -0.012], [0.238, 0.002], [0.230, 0.006], [0.222, -0.004], [0.214, -0.034], [0.190, -0.040], [0.160, -0.026], [0.120, -0.022], [0.092, -0.034], [0.080, -0.030], [0.076, 0.002], [0.066, 0.012], [0.0, 0.016]], Color("8a8e92"), 32, "metal")
			for k in 10:
				var a := TAU * k / 10.0
				o.torna(xf * Transform3D(Basis(), Vector3(cos(a) * 0.168, -0.0315, sin(a) * 0.168)), [[0.0190, 0.0], [0.0190, 0.0040], [0.0, 0.0040]], Color("0a0a0b"), 10)
			var c := Vector3(t.x, t.y, 0.0)
			var on2: Array = []
			var yay := 0.0815
			for k in 23:      # çamurluk dudağı
				var a := lerpf(-0.24, PI + 0.24, k / 22.0)
				var p := c + Vector3(cos(a) * yay, sin(a) * yay / 0.885, 0.0)
				if p.y > K.ALT - 0.004:
					on2.append(vx * Vector3(p.x, p.y, s * (K.yan_z(p.x, maxf(p.y, K.ALT)) + 0.0006)))
			for k in on2.size() - 1:
				o.boru(on2[k], on2[k + 1], 0.0135, Color("1a1b1d"), "mat", 8)
			o.torna(Transform3D(xf.basis, vx * Vector3(t.x, t.y, s * 0.128)), [[0.50, 0.0], [0.0, 0.002]], Color("08080a"), 28)
	o.kutu(Transform3D(Basis(dis, ust, on).orthonormalized(), vx * Vector3(-0.005, -0.1445, 0.0)), Vector3(1.10, 0.03, 0.90 * sx), 0.01, Color("0a0a0b"))
	for s: float in [-1.0, 1.0]:      # marşpiyel çıtası
		for q: Array in [[-0.462, -0.346], [-0.176, 0.170], [0.342, 0.450]]:
			var a: Vector3 = vx * Vector3(q[0], -0.1490, s * (K.yan_z(q[0], -0.149) - 0.001))
			var e: Vector3 = vx * Vector3(q[1], -0.1490, s * (K.yan_z(q[1], -0.149) - 0.001))
			o.boru(a, e, 0.020, Color("1a1b1d"), "mat", 8)

extends RefCounted
## Büro minibüsünün sonradan takılan parçaları (tek ağ): tampon, plaka, kapı kolu, stop camı, arka silecek, oluk, anten, egzoz.
## Model bunları bulanık dokuyla gösteriyordu; tampon kütük gibiydi. vx: model biriminden (ön +x, boy 1) minibüsün yereline.
## class_name YOK: preload ile.

const Ofis := preload("res://scripts/level/ofis.gd")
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
	kutu.call(Vector3(0.4950, -0.112, 0), Vector3(0.25 * sz, 0.054 * sy, 0.026 * sx), 0.035, KARA)
	kutu.call(Vector3(0.5085, -0.104, 0), Vector3(0.245 * sz, 0.022, 0.012), 0.005, KROM, "metal")
	for s: float in [-1.0, 1.0]:
		var egim := atan2(0.0145 * sx, 0.078 * sz) * s * ys
		kutu.call(Vector3(0.4868, -0.112, s * 0.158), Vector3(0.088 * sz, 0.054 * sy, 0.026 * sx), 0.035, KARA, "mat", egim)
		kutu.call(Vector3(0.4995, -0.104, s * 0.158), Vector3(0.080 * sz, 0.022, 0.012), 0.005, KROM, "metal", egim)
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
	# Stop camları: kırmızı, turuncu, beyaz; köşeyi döner
	for s: float in [-1.0, 1.0]:
		kutu.call(Vector3(-0.4835, -0.042, s * 0.1935), Vector3(0.036 * sz + 0.02, 0.051 * sy, 0.016), 0.008, Color("18191a"))
		for q: Array in [[-0.0540, 0.0190, Color("a3160f")], [-0.0365, 0.0125, Color("d9d6cf")], [-0.0245, 0.0100, Color("cf6a12")]]:
			kutu.call(Vector3(-0.4860, q[0], s * 0.1935), Vector3(0.034 * sz, float(q[1]) * sy, 0.022), 0.007, q[2], "parlak")
			kutu.call(Vector3(-0.4765, q[0], s * 0.2095), Vector3(0.016, float(q[1]) * sy, 0.014 * sx), 0.005, (q[2] as Color).darkened(0.12), "parlak")
	# Kapı kolları: kara yuva, krom kol, anahtar deliği
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.150, 0.0180, 0.2050], [0.078, 0.0180, 0.2085]]:
			if q[0] < 0.1 and s < 0.0:
				continue      # sürgülü kapı yalnız kaldırım yanında
			var p := Vector3(q[0], q[1], s * float(q[2]))
			var d := yan * (ys * s)
			o.kutu(Transform3D(b, vx * p), Vector3(0.010, 0.062, 0.185), 0.004, Color("131415"))
			o.kutu(Transform3D(b, vx * p + d * 0.020 + ust * 0.008), Vector3(0.014, 0.026, 0.150), 0.006, KROM, "metal")
			for e: float in [-1.0, 1.0]:
				o.kutu(Transform3D(b, vx * p + d * 0.010 + ust * 0.008 + on * (e * 0.066)), Vector3(0.020, 0.020, 0.016), 0.004, KROM.darkened(0.2), "metal")
			o.boru(vx * p - on * 0.115 + ust * 0.004, vx * p - on * 0.115 + ust * 0.004 + d * 0.012, 0.013, KROM.darkened(0.1), "metal", 14)
	kutu.call(Vector3(-0.4850, 0.0300, 0), Vector3(0.20, 0.070, 0.012), 0.010, Color("131415"))
	kutu.call(Vector3(-0.4885, 0.0325, 0), Vector3(0.16, 0.026, 0.022), 0.008, KROM, "metal")
	kutu.call(Vector3(-0.4870, 0.0235, 0), Vector3(0.034, 0.020, 0.014), 0.006, KROM.darkened(0.2), "metal")
	# Arka silecek
	var mil: Vector3 = vx * Vector3(-0.4835, 0.0665, 0.010)
	o.boru(mil + on * 0.02, mil - on * 0.030, 0.017, KARA, "mat", 12)
	var uc: Vector3 = vx * Vector3(-0.4735, 0.0900, -0.062)
	o.boru(mil - on * 0.022, uc, 0.0065, KARA, "mat", 6)
	o.boru(vx * Vector3(-0.4728, 0.0860, -0.008), vx * Vector3(-0.4722, 0.0945, -0.118), 0.0075, Color("0f1011"), "mat", 6)
	# Yağmur oluğu, tavan menteşeleri, anten, egzoz
	for s: float in [-1.0, 1.0]:
		o.boru(vx * Vector3(-0.452, 0.2010, s * 0.1790), vx * Vector3(0.258, 0.1985, s * 0.1735), 0.011, Color("7d838a"), "parlak", 6)
		kutu.call(Vector3(-0.4590, 0.2040, s * 0.105), Vector3(0.11, 0.030, 0.050), 0.008, Color("6f757c"), "parlak")
	var ant: Vector3 = vx * Vector3(0.232, 0.236, -0.130)
	o.boru(ant, ant + ust * 0.030, 0.016, KARA, "mat", 10)
	o.boru(ant + ust * 0.02, ant + ust * 0.62 - on * 0.30, 0.0030, Color("2a2b2d"), "mat", 5)
	o.boru(vx * Vector3(-0.440, -0.1580, 0.120), vx * Vector3(-0.512, -0.1600, 0.120), 0.030, Color("6a625a"), "metal", 14)
	o.boru(vx * Vector3(-0.5115, -0.1600, 0.120), vx * Vector3(-0.5128, -0.1600, 0.120), 0.024, Color("0c0b0a"), "mat", 14)
	o.kur(van)

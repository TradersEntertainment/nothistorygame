extends RefCounted
## DÜĞÜN AVLUSUNUN ÖN YÜZÜ (Bölüm 13): çocukların tebeşirle çizdiği seksek, plastik top, teneke kamyon, gazoz kasaları, boş şişeler,
## çekilmiş sandalyeler, kâğıt serpantin. Oyuncunun önü boş beton duruyordu. Hepsi iki üç ağda. class_name YOK: preload ile
##   preload("res://scripts/level/avlu_esya.gd").kur(wedding)

const Ofis := preload("res://scripts/level/ofis.gd")
const D := preload("res://scripts/level/dugun.gd")
const C77 := preload("res://scripts/level/cadde77.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")


static func _t(p: Vector3, yaw := 0.0, egim := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, egim), p)


static func kur(ata: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1977
	var o := Ofis.new()
	_seksek(ata, o, Vector3(-1.75, 0, 6.6), 0.16, r)
	_top(o, Vector3(1.95, 0, 5.35), 0.115)
	_kamyon(o, Vector3(-3.15, 0, 4.75), 0.9)
	# Gazoz kasaları: iki yanda, masalara yakın duvar dibinde
	for q: Array in [[Vector3(8.6, 0, 1.3), 0.12], [Vector3(8.6, 0.185, 1.3), -0.10], [Vector3(8.05, 0, 1.55), 0.5], [Vector3(-8.7, 0, 1.1), 1.45], [Vector3(-8.7, 0.185, 1.1), 1.62],
			[Vector3(4.55, 0, 4.9), 0.35]]:
		_kasa(o, q[0], q[1], r)
	Mutfak.kati(ata, Vector3(1.2, 0.5, 0.7), Vector3(8.35, 0.25, 1.4))
	Mutfak.kati(ata, Vector3(0.5, 0.5, 0.6), Vector3(-8.7, 0.25, 1.1))
	for q: Array in [[Vector3(8.35, 0, 1.4), 1.05, 0.5], [Vector3(-8.7, 0, 1.1), 0.36, 0.48], [Vector3(4.55, 0, 4.9), 0.48, 0.34]]:
		o.golge(q[0], 0.0, q[1], q[2], 0.55, 0.12)
	# Boşlar: ayakta ve devrik
	for q: Array in [[Vector3(4.95, 0, 5.15), 0.0], [Vector3(5.02, 0, 4.72), 0.0], [Vector3(4.12, 0, 5.28), 1.1], [Vector3(7.55, 0, 1.35), 0.0], [Vector3(-8.15, 0, 1.35), 2.3]]:
		_sise(o, q[0], q[1], r)
	# Çekilmiş sandalyeler
	D.sandalye(ata, Vector3(5.35, 0, 4.25), -2.45)
	D.sandalye(ata, Vector3(-5.45, 0, 5.15), 2.2)
	for q: Vector3 in [Vector3(5.35, 0, 4.25), Vector3(-5.45, 0, 5.15)]:
		o.golge(q, 30.0, 0.40, 0.40, 0.50, 0.12)
	# Serpantinler
	var renk := [Color("c8323a"), Color("e0a92e"), Color("2f6ea8"), Color("e8e0d0"), Color("3f8a4e")]
	for i in 17:
		var p := Vector3(r.randf_range(-6.2, 6.2), 0.004, r.randf_range(2.9, 7.4))
		_serpantin(o, p, r.randf() * TAU, r.randi_range(14, 34), renk[i % 5], r)
	o.kur(ata)
	for mi: Node in ata.get_children():
		if mi is MeshInstance3D and String(mi.name).begins_with("Ofis_"):
			mi.set_meta("is_golgesiz", true)      # dağınık parçalar tek ağda: ortak temas gölgesi gri dikdörtgen olurdu


## Tebeşirle seksek: tek, tek, tek, çift, tek, çift; çizgiler elle çekilmiş
static func _seksek(ata: Node3D, o: Ofis, p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var t := _t(p, yaw)
	var a := 0.40
	var no := 1
	var z := 0.0
	for sira: int in [1, 1, 1, 2, 1, 2]:
		for k in sira:
			var x := (k - (sira - 1) * 0.5) * a
			var c := t * Vector3(x, 0, z)
			for e: float in [-1.0, 1.0]:
				_tebesir(o, t * Vector3(x - a * 0.5, 0, z + e * a * 0.5), t * Vector3(x + a * 0.5, 0, z + e * a * 0.5), r)
				_tebesir(o, t * Vector3(x + e * a * 0.5, 0, z - a * 0.5), t * Vector3(x + e * a * 0.5, 0, z + a * 0.5), r)
			_rakam(o, _t(c, yaw + r.randf_range(-0.12, 0.12)), no, r)
			no += 1
		z -= a
	# taş: sekseğin kaydırağı
	o.torna(Transform3D(Basis.from_scale(Vector3(0.036, 0.013, 0.028)), t * Vector3(0.05, 0.012, -a * 2.0)), [[0.0, -1.0], [0.8, -0.7], [1.0, 0.0], [0.75, 0.7], [0.0, 1.0]], Color("8d867a"), 9)


## Kesik kesik, eni oynayan tebeşir çizgisi (yerde 2 mm)
static func _tebesir(o: Ofis, a: Vector3, b: Vector3, r: RandomNumberGenerator, en := 0.016) -> void:
	var n := maxi(1, int(a.distance_to(b) / 0.10))
	var y := atan2(-(b - a).z, (b - a).x)
	var kay := Vector3(r.randf_range(-0.006, 0.006), 0, r.randf_range(-0.006, 0.006))
	for i in n:
		if r.randf() < 0.07:
			continue
		var m := a.lerp(b, (i + 0.5) / n) + kay + Vector3(r.randf_range(-0.003, 0.003), 0.0042, r.randf_range(-0.003, 0.003))
		var ton := r.randf_range(0.0, 0.22)
		o.kutu(_t(m, y), Vector3(a.distance_to(b) / n * r.randf_range(0.90, 1.04), 0.0012, en * r.randf_range(0.6, 1.1)), 0.0004, Color("cfc8ba").darkened(ton))


## Rakamlar tek çizgiyle (tebeşir): noktalar kare içinde −1…1
const RAKAM := {1: [[-0.3, -0.6], [0.1, -1.0], [0.1, 1.0]], 2: [[-0.6, -0.6], [0.0, -1.0], [0.6, -0.5], [-0.6, 1.0], [0.6, 1.0]],
	3: [[-0.5, -0.9], [0.5, -0.8], [0.0, -0.1], [0.55, 0.5], [-0.5, 0.95]], 4: [[0.3, 1.0], [0.3, -1.0], [-0.6, 0.35], [0.7, 0.35]],
	5: [[0.55, -1.0], [-0.45, -1.0], [-0.5, -0.1], [0.45, 0.1], [0.4, 0.8], [-0.5, 0.95]], 6: [[0.4, -1.0], [-0.45, 0.1], [-0.3, 0.95], [0.45, 0.6], [0.2, 0.0], [-0.45, 0.2]],
	7: [[-0.6, -0.95], [0.6, -0.95], [-0.1, 1.0]], 8: [[0.0, 0.0], [-0.5, -0.5], [0.0, -1.0], [0.5, -0.5], [-0.5, 0.5], [0.0, 1.0], [0.5, 0.5], [0.0, 0.0]]}


static func _rakam(o: Ofis, t: Transform3D, no: int, r: RandomNumberGenerator) -> void:
	var l: Array = RAKAM[no]
	for i in l.size() - 1:
		_tebesir(o, t * Vector3(float(l[i][0]) * 0.075, 0, float(l[i][1]) * 0.095), t * Vector3(float(l[i + 1][0]) * 0.075, 0, float(l[i + 1][1]) * 0.095), r, 0.012)


## Dilimli plastik top
static func _top(o: Ofis, p: Vector3, k: float) -> void:
	var t := Transform3D(Basis(Vector3(0.5, 0.2, 0.8).normalized(), 0.9), p + Vector3(0, k, 0))
	var renk := [Color("c22f35"), Color("ece4d4"), Color("2c62a4"), Color("ece4d4"), Color("c22f35")]
	for b in 5:
		var pr: Array = []
		for i in 5:
			var a := -PI * 0.5 + PI * (b + i / 4.0) / 5.0
			pr.append([maxf(0.0, cos(a)) * k, sin(a) * k])
		o.torna(t, pr, renk[b].darkened(0.06), 28, "mat")      # oynanmaktan matlaşmış plastik
	o.golge(p, 0.0, 0.07, 0.07, 0.62, 0.09)


## Teneke oyuncak kamyon, ipi önünde
static func _kamyon(o: Ofis, p: Vector3, yaw: float) -> void:
	var t := _t(p, yaw)
	var kir := Color("b7352f")
	var mav := Color("2f6494")
	o.kutu(t * _t(Vector3(0, 0.048, 0)), Vector3(0.09, 0.014, 0.30), 0.004, Color("3a3a3c"))
	o.kutu(t * _t(Vector3(0, 0.092, 0.105)), Vector3(0.104, 0.082, 0.082), 0.016, kir, "parlak")
	o.kutu(t * _t(Vector3(0, 0.070, 0.158)), Vector3(0.088, 0.040, 0.040), 0.012, kir, "parlak")
	o.kutu(t * _t(Vector3(0, 0.108, 0.1465), 0.0, -0.10), Vector3(0.080, 0.030, 0.003), 0.001, Color("bcd0d8"), "parlak")
	for e: float in [-1.0, 1.0]:
		o.kutu(t * _t(Vector3(e * 0.0525, 0.107, 0.105)), Vector3(0.002, 0.030, 0.046), 0.0008, Color("bcd0d8"), "parlak")
		o.kutu(t * _t(Vector3(e * 0.053, 0.090, -0.055)), Vector3(0.006, 0.056, 0.200), 0.002, mav, "parlak")
		o.torna(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * 0.028, 0.068, 0.176)), [[0.0, 0.0], [0.008, 0.0], [0.007, 0.005], [0.0, 0.006]], Color("f0e6b8"), 10, "parlak")
		for z: float in [0.112, -0.095]:
			var w := t * Transform3D(Basis(Vector3.FORWARD, e * PI * 0.5), Vector3(e * 0.044, 0.029, z))
			o.torna(w, [[0.0, 0.0], [0.026, 0.0], [0.029, 0.004], [0.029, 0.014], [0.026, 0.018], [0.014, 0.018], [0.012, 0.015], [0.0, 0.016]], Color("1d1d1f"), 16)
	for z: float in [0.045, -0.155]:
		o.kutu(t * _t(Vector3(0, 0.090, z)), Vector3(0.106, 0.056, 0.006), 0.002, mav, "parlak")
	o.kutu(t * _t(Vector3(0, 0.064, -0.055)), Vector3(0.102, 0.006, 0.200), 0.002, mav.darkened(0.2))
	var on := t * Vector3(0, 0.050, 0.180)
	for i in 16:
		var f := (i + 1) / 16.0
		var q := t * Vector3(sin(f * 7.0) * 0.09 * f, 0.050 * (1.0 - minf(1.0, f * 5.0)) + 0.004, 0.180 + f * 0.62)
		o.boru(on, q, 0.0022, Color("d8cba8"), "mat", 5)
		on = q
	o.golge(p, rad_to_deg(yaw), 0.09, 0.30, 0.55, 0.05)


## Gazoz kasası (cadde77'deki ağaç kasa, döndürülmüş)
static func _kasa(o: Ofis, p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var t := _t(p, yaw)
	o.kutu(t * _t(Vector3(0, 0.015, 0)), Vector3(0.46, 0.03, 0.32), 0.004, Color("a87a48"))
	for e: float in [-1.0, 1.0]:
		for y: float in [0.062, 0.140]:
			o.kutu(t * _t(Vector3(0, y, e * 0.155)), Vector3(0.46, 0.058, 0.014), 0.003, Color("b88a54").darkened(r.randf() * 0.15))
			o.kutu(t * _t(Vector3(e * 0.225, y, 0)), Vector3(0.014, 0.058, 0.296), 0.003, Color("a87a48").darkened(r.randf() * 0.15))
	for i in 12:
		if r.randf() < 0.22:
			continue
		_gazoz(o, t * _t(Vector3(-0.165 + (i % 4) * 0.11, 0.03, -0.1 + int(i / 4.0) * 0.1)), [Color("2f7a44"), Color("c7a35a"), Color("7a3a1c")][r.randi() % 3], r.randf() < 0.5)


static func _gazoz(o: Ofis, t: Transform3D, renk: Color, kapak: bool) -> void:
	o.torna(t, [[0.0, 0.0], [0.028, 0.0], [0.031, 0.01], [0.031, 0.1], [0.026, 0.135], [0.0135, 0.175], [0.0125, 0.21], [0.0, 0.21]], renk, 12, "parlak")
	o.torna(t, [[0.0312, 0.045], [0.0318, 0.046], [0.0318, 0.088], [0.0312, 0.089]], Color("f0e8d6"), 12)
	if kapak:
		o.torna(t * _t(Vector3(0, 0.208, 0)), [[0.0, 0.0], [0.0165, 0.0], [0.0145, 0.01], [0.0, 0.011]], Color("c8ccd0"), 10, "parlak")


## yatik 0: ayakta; değilse yerde yatar, o yöne dönük
static func _sise(o: Ofis, p: Vector3, yatik: float, r: RandomNumberGenerator) -> void:
	var t := _t(p) if yatik == 0.0 else Transform3D(Basis(Vector3.UP, yatik) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.031, 0))
	_gazoz(o, t, [Color("2f7a44"), Color("c7a35a")][r.randi() % 2], false)
	o.golge(p if yatik == 0.0 else p + Basis(Vector3.UP, yatik) * Vector3(0, 0, 0.10), rad_to_deg(yatik), 0.05, 0.05 if yatik == 0.0 else 0.2, 0.5, 0.05)


## Yere düşmüş kâğıt serpantin: gevşek halkalar
static func _serpantin(o: Ofis, p: Vector3, yaw: float, n: int, renk: Color, r: RandomNumberGenerator) -> void:
	var y := Basis(Vector3.UP, yaw)
	var s := r.randf_range(0.022, 0.040)
	var on := Vector3.INF
	for i in n:
		var a := i * 0.62
		var q := p + y * Vector3(i * 0.013 + cos(a) * s, 0.002 + (0.5 + 0.5 * sin(a * 0.5 + yaw)) * 0.016, sin(a) * s + sin(i * 0.12) * 0.07)
		if on != Vector3.INF:
			o.boru(on, q, 0.0032, renk.darkened(0.12 * float(i % 2)), "mat", 4)
		on = q

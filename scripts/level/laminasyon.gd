extends RefCounted
## MASA ÜSTÜ LAMİNASYON MAKİNESİ: ısıtmalı ağız ve merdane, ağızdan çıkan plastik kart, ısı düğmesi, açma tuşu, yanan iki ışık,
## duvardaki prize giden kablo. Alınınca fisten_cek: ışık söner, kablo toplanır, priz duvarda kalır.
## Kurulum: Laminasyon.kur(host, yer, {"yon": PI * 0.5})   yer: makinenin ortası, masa yüzeyinin 6 cm üstü; ağzı +z
## Ayarlar (AYAR): ust, alt, merdane (renk); yazi ("" = yok); yon (rad); kart (ağızda kart); ornek (masada örnek kartlar);
## priz (makine yerelinde duvardaki yeri, INF = fişsiz); kenar (masanın arka kenarı, m); sabit (prizin kalacağı düğüm). class_name YOK.

const Ofis := preload("res://scripts/level/ofis.gd")
const SIYAH := Color("101215")
const AYAR := {"ust": Color("e4e0d4"), "alt": Color("3c4148"), "merdane": Color("8a3a2c"), "yazi": "LAMİNASYON A4", "yon": 0.0, "kart": true,
	"ornek": true, "priz": Vector3(-0.10, 0.10, -0.9225), "kenar": 0.41, "sabit": null}
const KABLO_YER := Vector3(-0.100, -0.036, -0.094)      # kablonun makineden çıktığı yer
const KABLO_R := 0.0042


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var ay := AYAR.merged(ayar, true)
	var n := Node3D.new()
	n.name = "Laminasyon"
	n.position = yer
	n.rotation.y = ay.yon
	host.add_child(n)
	var o := Ofis.new()
	_makine(n, o, ay)
	o.kur(n)
	_sarili(n)
	var sb := Node3D.new()      # makine gidince kalanlar: priz, örnek kartlar
	sb.name = "Laminasyon_Sabit"
	sb.transform = n.transform
	(ay.sabit if ay.sabit != null else host).add_child(sb)
	var p: Vector3 = ay.priz
	var so := Ofis.new()
	if p != Vector3.INF:
		so.kutu(Transform3D(Basis(), p + Vector3(0, 0, -0.0135)), Vector3(0.090, 0.090, 0.030), 0.010, Color("e8e4d8"), "parlak")
		so.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p), [[0.030, 0.0], [0.030, 0.003], [0.024, 0.003], [0.022, 0.0005], [0.0, 0.0005]], Color("d8d4c6"), 20, "parlak")
		_kablo(n, p, ay.kenar)
	if ay.ornek:
		for i in 3:
			var kx := Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.25 - 0.3 * i), Vector3(0.215 - 0.010 * i, -0.0585 + 0.0016 * i, 0.300 - 0.012 * i))
			so.kutu(kx, Vector3(0.060, 0.0012, 0.092), 0.0005, Color("f4efe0"))
			so.kutu(kx * Transform3D(Basis(), Vector3(-0.022, 0.0008, 0)), Vector3(0.014, 0.0006, 0.088), 0.0002, [Color("b8342c"), Color("2f66a8"), Color("4d8a58")][i])
	so.kur(sb)
	if p == Vector3.INF:
		fisten_cek(n, 0.0)
	return n


static func _makine(n: Node3D, o: Ofis, ay: Dictionary) -> void:
	var acik: Color = ay.ust
	var koyu: Color = ay.alt
	var siyah := SIYAH
	var k := func(p: Vector3, s: Vector3, r: float, renk: Color, tur := "parlak", ex := 0.0) -> void:
		o.kutu(Transform3D(Basis(Vector3.RIGHT, ex), p), s, r, renk, tur)
	for a: float in [-0.185, 0.185]:
		for b: float in [-0.070, 0.070]:
			k.call(Vector3(a, -0.056, b), Vector3(0.030, 0.010, 0.022), 0.003, siyah, "mat")
	k.call(Vector3(0, -0.032, 0), Vector3(0.440, 0.044, 0.190), 0.014, koyu)
	k.call(Vector3(0, 0.012, -0.006), Vector3(0.424, 0.056, 0.172), 0.024, acik)
	# Ağız: iki dudak arasında koyu yarık, içinde merdane
	k.call(Vector3(-0.030, -0.004, 0.082), Vector3(0.332, 0.017, 0.022), 0.003, siyah, "mat")
	k.call(Vector3(-0.030, 0.0085, 0.089), Vector3(0.346, 0.008, 0.016), 0.0035, Color("9aa1a8"), "metal")
	k.call(Vector3(-0.030, -0.0155, 0.092), Vector3(0.346, 0.007, 0.018), 0.003, Color("9aa1a8"), "metal")
	o.boru(Vector3(-0.190, -0.0095, 0.088), Vector3(0.130, -0.0095, 0.088), 0.0052, ay.merdane, "mat", 10)
	k.call(Vector3(-0.030, -0.040, 0.142), Vector3(0.330, 0.004, 0.104), 0.0015, Color("565c64"), "parlak", 0.14)      # çıkış tablası
	for a: float in [-0.196, 0.136]:
		k.call(Vector3(a, -0.036, 0.142), Vector3(0.006, 0.014, 0.104), 0.002, koyu, "parlak", 0.14)
	# Üstte ısı ızgarası, sarı sıcak uyarısı, sağda düğmeler
	for i in 9:
		k.call(Vector3(-0.150 + i * 0.026, 0.0402, -0.036), Vector3(0.017, 0.0016, 0.052), 0.0006, Color("8e8a7e"), "mat")
	k.call(Vector3(-0.150, 0.0402, 0.036), Vector3(0.040, 0.0014, 0.024), 0.0005, Color("e0b020"))
	k.call(Vector3(0.166, 0.0402, -0.004), Vector3(0.066, 0.0030, 0.138), 0.0014, koyu)
	o.torna(Transform3D(Basis(), Vector3(0.166, 0.0415, -0.040)), [[0.0, 0.0], [0.0215, 0.0], [0.0205, 0.004], [0.0150, 0.005], [0.0138, 0.016], [0.0, 0.017]], Color("d8d4c8"), 22, "parlak")
	k.call(Vector3(0.166, 0.0588, -0.047), Vector3(0.0030, 0.0012, 0.013), 0.0005, Color("b8342c"))
	k.call(Vector3(0.166, 0.0440, 0.004), Vector3(0.022, 0.0070, 0.030), 0.0025, Color("b8342c"), "parlak", 0.10)
	for i in 2:
		k.call(Vector3(0.150 + i * 0.032, 0.0425, 0.044), Vector3(0.014, 0.0050, 0.014), 0.0022, siyah)
	if ay.kart:      # ağızdan çıkan kart: saydam kılıf, içinde vesikalıklı kimlik
		var K := Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(-0.045, -0.0085, 0.142))
		o.kutu(K, Vector3(0.118, 0.0012, 0.120), 0.0004, Color(0.92, 0.97, 1.0, 0.42), "cam")
		o.kutu(K * Transform3D(Basis(), Vector3(0, 0, 0.006)), Vector3(0.098, 0.0017, 0.072), 0.0005, Color("f6f1e2"), "parlak")
		o.kutu(K * Transform3D(Basis(), Vector3(0, 0.0010, -0.023)), Vector3(0.098, 0.0006, 0.013), 0.0002, Color("2f66a8"), "parlak")
		o.kutu(K * Transform3D(Basis(), Vector3(-0.031, 0.0010, 0.012)), Vector3(0.026, 0.0006, 0.034), 0.0002, Color("9fb4c8"), "parlak")
		o.torna(K * Transform3D(Basis(), Vector3(-0.031, 0.0013, 0.006)), [[0.0070, 0.0], [0.0070, 0.0004], [0.0, 0.0004]], Color("d9a07a"), 14, "parlak")
		o.kutu(K * Transform3D(Basis(), Vector3(-0.031, 0.0013, 0.0225)), Vector3(0.020, 0.0006, 0.011), 0.0002, Color("3a4658"), "parlak")
		for i in 4:
			o.kutu(K * Transform3D(Basis(), Vector3(0.017 - (0.008 if i == 3 else 0.0), 0.0010, -0.006 + i * 0.0105)), Vector3(0.048 - (0.016 if i == 3 else 0.0), 0.0006, 0.0030), 0.0002, Color("6a7078"), "parlak")
	if ay.yazi != "":
		var ad := Props.label(n, ay.yazi, Vector3(-0.030, 0.0418, 0.036), 26, koyu, Vector3(-90, 0, 0), 0.150)      # üstte yatar, önden okunur
		ad.double_sided = false
		ad.outline_size = 0


## Fişteyken: yanan ışıklar ve prize giden kablo (kökü makinenin arkasında, oraya toplanır)
static func _kablo(n: Node3D, priz: Vector3, kenar: float) -> void:
	var fis := Node3D.new()
	fis.name = "Fiste"
	fis.position = KABLO_YER
	n.add_child(fis)
	var b := Ofis.new()
	var masa := Vector3(KABLO_YER.x, -0.0545, 0.0)      # kablo masanın üstünde yatar, arka kenardan sarkar, prize çıkar
	var sark := Vector3(lerpf(masa.x, priz.x, 0.5), minf(masa.y, priz.y) - 0.18, lerpf(-kenar, priz.z, 0.52))
	var yol: Array[Vector3] = [KABLO_YER, masa + Vector3(-0.012, 0, -0.154), masa + Vector3(-0.030, 0, lerpf(-0.154, -kenar, 0.55)), masa + Vector3(-0.016, 0.001, -kenar - 0.005),
		Vector3(masa.x - 0.012, -0.090, -kenar - 0.055), sark, Vector3(lerpf(sark.x, priz.x, 0.8), lerpf(sark.y, priz.y, 0.35), lerpf(sark.z, priz.z, 0.72)), priz + Vector3(0, -0.075, 0.050), priz + Vector3(0, -0.012, 0.034), priz + Vector3(0, 0, 0.022)]
	var onc := yol[0]
	for i in yol.size() - 1:
		var once := yol[maxi(i - 1, 0)]
		var son := yol[mini(i + 2, yol.size() - 1)]
		for j in 5:
			var q := yol[i].cubic_interpolate(yol[i + 1], once, son, (j + 1) / 5.0)
			b.boru(onc - KABLO_YER, q - KABLO_YER, KABLO_R, SIYAH, "mat", 7)
			onc = q
	b.torna(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), priz + Vector3(0, 0, 0.028) - KABLO_YER), [[0.0, 0.0], [0.010, 0.0], [0.019, 0.012], [0.019, 0.026], [0.0, 0.028]], SIYAH, 16, "parlak")
	b.kur(fis)
	for i in 2:
		Props.box(fis, Vector3(0.0085, 0.0040, 0.0085), Vector3(0.150 + i * 0.032, 0.0452, 0.044) - KABLO_YER, Color("ff5038") if i == 0 else Color("58f08a"), Vector3.ZERO, 1.6).name = "Isik%d" % i


## Fişi çekilince: kablo kangal olur, telle bağlı
static func _sarili(n: Node3D) -> void:
	var sar := Node3D.new()
	sar.name = "Sarili"
	sar.visible = false
	n.add_child(sar)
	var b := Ofis.new()
	for i in 3:
		var yc := Vector3(-0.100 - 0.004 * i, -0.028 + 0.004 * i, -0.112 - 0.006 * i)
		for j in 18:
			var a0 := TAU * j / 18.0
			var a1 := TAU * (j + 1) / 18.0
			b.boru(yc + Vector3(cos(a0) * 0.046, sin(a0) * 0.024, 0), yc + Vector3(cos(a1) * 0.046, sin(a1) * 0.024, 0), KABLO_R, SIYAH, "mat", 6)
	b.kutu(Transform3D(Basis(), Vector3(-0.104, -0.024, -0.118)), Vector3(0.010, 0.060, 0.026), 0.004, Color("d8d4c8"), "mat")
	b.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.148, -0.036, -0.118)), [[0.0, 0.0], [0.010, 0.0], [0.017, 0.010], [0.017, 0.022], [0.0, 0.024]], SIYAH, 14, "parlak")
	b.kur(sar)


## Makine alınınca: fiş prizden çıkar, ışıklar söner, kablo makineye toplanır. n: makine ya da onu taşıyan düğüm
static func fisten_cek(n: Node3D, sure := 0.25) -> void:
	var m := n if n.has_node("Sarili") else n.get_node_or_null("Laminasyon") as Node3D
	if m == null:
		return
	var s := m.get_node("Sarili") as Node3D
	var f := m.get_node_or_null("Fiste") as Node3D
	if f == null or sure <= 0.0 or not m.is_inside_tree():
		if f != null:
			f.queue_free()
		s.visible = true
		return
	for c in f.get_children():
		if String(c.name).begins_with("Isik"):
			c.queue_free()
	var tw := m.create_tween()
	tw.tween_property(f, "scale", Vector3.ONE * 0.05, sure).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		s.visible = true
		f.queue_free())

extends RefCounted
## İNCE MUŞAMBA YAĞMURLUK: kapüşonlu, bağcıklı, çıtçıtlı, cepli; askıda asılı ya da katlı durur.
## Kurulum: YagmurlukAsili.kur(host, yer, {"yon": PI * 0.5, "renk": Color("d8b020")})   dönen düğüm alınıp taşınabilir
## (Üstte giyileni, elin kolunu saran: yagmurluk.gd)
## Ayarlar (AYAR): renk; bagcik, dugme, boncuk (renk); yon (rad: önü +z iken dönüş); katli (true: katlanmış, rafa ve sepete);
## kirik (kumaş kırığı, 0 = ütülü)
## Yer, asılıyken çengelin takıldığı askının 13 cm altı (etek 1,0 m aşağıda); katlıyken ortası (alt yüz 4 cm aşağıda). class_name YOK.

const Ofis := preload("res://scripts/level/ofis.gd")
const AYAR := {"renk": Color("a4acb6"), "bagcik": Color("e8ebee"), "dugme": Color("e8ebee"), "boncuk": Color("3a3f46"), "yon": 0.0, "katli": false, "kirik": 1.0}


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var a := AYAR.merged(ayar, true)
	var n := Node3D.new()
	n.name = "Yagmurluk"
	n.position = yer
	n.rotation.y = a.yon
	host.add_child(n)
	var o := Ofis.new()
	if a.katli:
		_katli(o, a)
	else:
		_asili(o, Transform3D.IDENTITY, a)
	o.kur(n)
	return n


static func _katli(o: Ofis, ay: Dictionary) -> void:
	var g: Color = ay.renk
	for k in 5:      # ince muşamba beş kat, her kat biraz kaymış; çıtçıtlı ön şerit ve kapüşon üstte
		o.kutu(Transform3D(Basis(Vector3.UP, 0.03 * (k % 2) - 0.015), Vector3(0.004 * (k % 3), -0.032 + k * 0.015, 0.003 * (k % 2))),
			Vector3(0.285 - k * 0.005, 0.0165, 0.190 - k * 0.004), 0.0080, g.darkened(0.06 * (k % 2)), "parlak")
	o.kutu(Transform3D(Basis(), Vector3(0.0, 0.0375, 0.052)), Vector3(0.040, 0.0040, 0.078), 0.0018, g.lightened(0.10), "parlak")
	for k in 2:
		o.torna(Transform3D(Basis(), Vector3(0.0, 0.0390, 0.034 + k * 0.040)), [[0.0088, 0.0], [0.0088, 0.0022], [0.0060, 0.0040], [0.0, 0.0034]], ay.dugme, 12, "parlak")
	o.torna(Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.62)), Vector3(0, 0.034, -0.040)), [[0.098, 0.0], [0.100, 0.007], [0.092, 0.017], [0.066, 0.025], [0.030, 0.029], [0.0, 0.030]], g.lightened(0.04), 26, "parlak")
	o.torna(Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.30)), Vector3(0, 0.0440, 0.012)), [[0.078, 0.0], [0.076, 0.006], [0.0, 0.008]], g.darkened(0.55), 22, "parlak")
	for t: float in [-1.0, 1.0]:
		o.boru(Vector3(t * 0.066, 0.046, 0.016), Vector3(t * 0.050, 0.040, 0.082), 0.0026, ay.bagcik, "parlak", 6)


## Sivri sırt: kumaş kırığının kesiti (0…1, periyodu PI)
static func _sirt(x: float, us: float) -> float:
	return pow(1.0 - absf(sin(x)), us)


static func _asili(o: Ofis, xf: Transform3D, ay: Dictionary) -> void:
	var g: Color = ay.renk
	var krk: float = ay.kirik
	var govde := func(t: float, v: float) -> Vector3:
		var a := TAU * v
		var om := smoothstep(0.0, 0.085, t)
		var en := lerpf(lerpf(lerpf(0.062, 0.200, om), 0.196, smoothstep(0.12, 0.35, t)), 0.262, smoothstep(0.40, 1.0, t))
		var de := lerpf(lerpf(lerpf(0.052, 0.060, om), 0.068, smoothstep(0.12, 0.35, t)), 0.098, smoothstep(0.40, 1.0, t))
		var kv := smoothstep(0.22, 1.0, t)
		var k := 1.0 + kv * (0.10 * sin(a * 6.0 + 0.7) + 0.06 * sin(a * 11.0 + 2.1 + t * 3.0)) + 0.012 * sin(a * 5.0 + t * 16.0)
		# Çapraz iki takım kırık (düz yüzey şişme bebek gibi duruyordu)
		var ck := 0.55 * _sirt(t * 9.0 + a * 1.5 + 0.9 * sin(a * 2.0), 4.0) + 0.45 * _sirt(t * 13.0 - a * 2.5 + 1.3 + 0.7 * sin(t * 7.0), 4.0)
		k += krk * 0.065 * smoothstep(0.10, 0.26, t) * (1.0 - smoothstep(0.93, 0.97, t)) * (ck - 0.25)
		var y := -maxf(t, lerpf(0.050, 0.085, minf(t / 0.085, 1.0)))      # yaka kapüşonun dibinde biter
		return Vector3(cos(a) * en * k, y - absf(cos(a)) * 0.05 * om * (1.0 - smoothstep(0.1, 0.3, t)), sin(a) * de * k)
	o.kabuk(xf, govde, 68, 88, func(t: float, v: float) -> Color:
		if t > 0.972:
			return g.darkened(0.14)
		return g.darkened(0.16 * smoothstep(0.22, 1.0, t) * (0.5 - 0.5 * sin(TAU * v * 6.0 + 0.7))))
	# Gövdenin üstüne dikilen parçalar: aynı yüzeyi birkaç mm dışından izler, kenarı gövdeye iner
	var yama := func(t0: float, t1: float, v0: float, v1: float, kal: float, renk: Color, nu: int, nv: int) -> void:
		o.kabuk(xf, func(u: float, v: float) -> Vector3:
			var vv := lerpf(v0, v1, v)
			var p: Vector3 = govde.call(lerpf(t0, t1, u), vv)
			var k := kal * (1.0 - pow(absf(2.0 * v - 1.0), 8.0)) * (1.0 - pow(absf(2.0 * u - 1.0), 14.0))
			return p + Vector3(cos(TAU * vv) * 0.4, 0.0, sin(TAU * vv)).normalized() * k,
			nu, nv, func(_u: float, _v: float) -> Color: return renk, false)
	yama.call(0.075, 0.215, 0.015, 0.485, 0.008, g.lightened(0.05), 8, 36)        # omuz kapağı
	yama.call(0.055, 0.965, 0.232, 0.268, 0.012, g.lightened(0.10), 34, 6)        # ön şerit
	for k in 7:
		var dp: Vector3 = govde.call(0.115 + k * 0.118, 0.25)
		o.torna(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), dp + Vector3(0, 0, 0.011)), [[0.0088, 0.0], [0.0088, 0.0022], [0.0060, 0.0040], [0.0, 0.0034]], ay.dugme, 14, "parlak")
	for s: float in [-1.0, 1.0]:
		var v0 := 0.25 + s * 0.070
		var v1 := 0.25 + s * 0.185
		yama.call(0.575, 0.705, minf(v0, v1), maxf(v0, v1), 0.005, g.darkened(0.05), 8, 12)
		yama.call(0.555, 0.605, minf(v0, v1) - 0.004, maxf(v0, v1) + 0.004, 0.011, g.lightened(0.05), 5, 12)
		# Kol: omuzdan aşağı boş sarkar, dirsekte kırışır, ağzı lastikli
		var kol := func(t: float, v: float) -> Vector3:
			var a := TAU * v
			var bas := smoothstep(0.0, 0.18, t)
			var dirsek := exp(-pow((t - 0.52) / 0.16, 2.0))
			var kr := (0.09 + 0.13 * dirsek) * (_sirt(t * 17.0 + a + s, 2.5) - 0.35) + 0.08 * (_sirt(t * 8.0 - a * 1.5 + s * 2.0, 3.0) - 0.3)
			var rr := lerpf(0.056, 0.047, t) * (1.0 + krk * kr) * lerpf(0.12, 1.0, sqrt(bas))
			rr *= 1.0 - 0.22 * smoothstep(0.90, 0.95, t)
			var orta := Vector3(s * lerpf(0.150, 0.205 + 0.050 * sin(t * 1.6), sqrt(bas)), -0.120 - t * 0.545, 0.012 * sin(t * 4.0) + 0.035 * t + 0.018 * smoothstep(0.45, 1.0, t))
			return orta + Vector3(cos(a) * rr * 0.66, 0.0, sin(a) * rr)      # boş kol yassı sarkar
		o.kabuk(xf, kol, 48, 28, func(t: float, _v: float) -> Color: return g.darkened(0.16 if t > 0.91 else 0.05 + 0.07 * t))
		# Kapüşon bağcığı ve boncuğu
		o.boru(xf * Vector3(s * 0.040, -0.066, 0.064), xf * Vector3(s * 0.050, -0.205, 0.082), 0.0028, ay.bagcik, "parlak", 6)
		o.torna(xf * Transform3D(Basis(), Vector3(s * 0.0495, -0.200, 0.082)), [[0.0, -0.012], [0.0070, -0.009], [0.0070, 0.009], [0.0, 0.012]], ay.boncuk, 10, "parlak")
		o.boru(xf * Vector3(s * 0.120, -0.110, 0), xf * Vector3(0, -0.050, 0), 0.009, Color("7a5a38"))
	# Kapüşon: ağzı öne ve yukarı bakan yumuşak torba, içi koyu, kenarı kıvrık
	var kb := Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0, -0.030))
	var kap := func(u: float, v: float, kc: float) -> Vector3:
		var th := 2.0 * u
		var ph := TAU * v
		var r := kc * (1.0 + 0.030 * sin(ph * 5.0 + th * 3.0) + 0.020 * sin(ph * 3.0 - th * 6.0))
		return kb * (Vector3(sin(th) * cos(ph) * 0.126, sin(th) * sin(ph) * 0.105, -cos(th) * 0.110) * r)
	o.kabuk(xf, func(u: float, v: float) -> Vector3: return kap.call(u, v, 1.0), 14, 28, func(_u: float, _v: float) -> Color: return g)
	o.kabuk(xf, func(u: float, v: float) -> Vector3: return kap.call(u, v, 0.955), 14, 28, func(u: float, _v: float) -> Color: return g.darkened(0.62 - 0.22 * u), true, true)
	for k in 28:
		o.boru(xf * (kap.call(1.0, k / 28.0, 0.985) as Vector3), xf * (kap.call(1.0, (k + 1) / 28.0, 0.985) as Vector3), 0.0065, g.lightened(0.05), "parlak", 7)
	# Askı çengeli kapüşonun önünden çıkar
	var ce := Color("b8b4aa")
	o.boru(xf * Vector3(0, -0.050, 0), xf * Vector3(0, 0.115, 0), 0.004, ce, "parlak", 6)
	for k in 6:
		var a0 := PI * (1.0 - k / 6.0 * 1.15)
		var a1 := PI * (1.0 - (k + 1) / 6.0 * 1.15)
		o.boru(xf * Vector3(0.016 + 0.016 * cos(a0), 0.132 + 0.016 * sin(a0), 0), xf * Vector3(0.016 + 0.016 * cos(a1), 0.132 + 0.016 * sin(a1), 0), 0.004, ce, "parlak", 6)
	o.boru(xf * Vector3(0, 0.112, 0), xf * Vector3(0, 0.133, 0), 0.004, ce, "parlak", 6)

class_name Tas
extends RefCounted
## KIRIK TAŞ: kutunun köşeleri rasgele düzlemlerle kesilir; düz küp değil, kırık taş çıkar. Uçan parça, moloz ve kırıntı hep buradan.
##   Tas.ekle(orgu, yer, Vector3(en, boy, derin), rng, renk, Tas.TASLAR[0], dönüş)      # bir ağa taş ekler
##   Tas.ag(rng, malzeme, tugla)                                                        # boyu 1 olan tek taş ağı (MultiMesh için)
## TASLAR / TUGLALAR: doku/tas.jpg içinde derzsiz tek tek taşların alanı.

const TASLAR := [Rect2(0.075, 0.362, 0.235, 0.135), Rect2(0.350, 0.362, 0.290, 0.135), Rect2(0.220, 0.195, 0.140, 0.130), Rect2(0.695, 0.195, 0.265, 0.130),
	Rect2(0.040, 0.540, 0.280, 0.120), Rect2(0.360, 0.540, 0.245, 0.130), Rect2(0.390, 0.195, 0.270, 0.130), Rect2(0.650, 0.020, 0.250, 0.135)]
const TUGLALAR := [Rect2(0.110, 0.706, 0.150, 0.026), Rect2(0.410, 0.772, 0.170, 0.024), Rect2(0.800, 0.830, 0.160, 0.026)]


## Dışbükey çokyüzlü: [[normal, [noktalar]], …]; ortası sıfırda
static func yuzler(rng: RandomNumberGenerator, b: Vector3, kesik := 7) -> Array:
	var k := b * 0.5
	var l: Array = []
	for e in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[e] = s
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[(e + 1) % 3] = k[(e + 1) % 3]
			w[(e + 2) % 3] = k[(e + 2) % 3]
			var o := n * k[e]
			l.append([n, [o - u - w, o + u - w, o + u + w, o - u + w] if s > 0.0 else [o - u - w, o - u + w, o + u + w, o + u - w]])
	for i in kesik:
		var n := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
		n = Vector3(n.x / b.x, n.y / b.y, n.z / b.z).normalized()
		var uc := 0.0      # taşın o yöndeki ucu
		for f: Array in l:
			for p: Vector3 in f[1]:
				uc = maxf(uc, p.dot(n))
		l = _kes(l, n, uc * rng.randf_range(0.58, 0.90))
	return l


static func _kes(l: Array, n: Vector3, d: float) -> Array:
	var son: Array = []
	var kes: Array = []
	for f: Array in l:
		var g: Array = []
		var p: Array = f[1]
		for i in p.size():
			var a: Vector3 = p[i]
			var b: Vector3 = p[(i + 1) % p.size()]
			var ua := a.dot(n) - d
			var ub := b.dot(n) - d
			if ua <= 0.0:
				g.append(a)
			if (ua < 0.0 and ub > 0.0) or (ua > 0.0 and ub < 0.0):
				var c := a.lerp(b, ua / (ua - ub))
				g.append(c)
				kes.append(c)
		if g.size() > 2:
			son.append([f[0], g])
	if kes.size() > 2:
		var o := Vector3.ZERO
		for p: Vector3 in kes:
			o += p
		o /= kes.size()
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := n.cross(u)
		kes.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - o).dot(w), (a - o).dot(u)) < atan2((b - o).dot(w), (b - o).dot(u)))
		var tek: Array = []
		for p: Vector3 in kes:
			if tek.is_empty() or (tek[-1] as Vector3).distance_to(p) > 0.0005:
				tek.append(p)
		if tek.size() > 2:
			son.append([n, tek])
	return son


static func ekle(o: Orgu, yer: Vector3, b: Vector3, rng: RandomNumberGenerator, renk: Color, alan: Rect2, t := Basis.IDENTITY, kesik := 7) -> void:
	var by := maxf(b.x, maxf(b.y, b.z)) / (minf(alan.size.x, alan.size.y) * 0.94)      # iki yönde eşit ölçek: doku uzamaz
	for f: Array in yuzler(rng, b, kesik):
		var n: Vector3 = f[0]
		var p: Array = f[1]
		var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := n.cross(u)
		var dn := (t * n).normalized()
		var r := renk * (0.90 + 0.13 * dn.y) * rng.randf_range(0.93, 1.07)
		for i in range(1, p.size() - 1):
			for q: Vector3 in [p[0], p[i + 1], p[i]]:      # saat yönü: dışarıdan görünen yüz
				o.v.append(yer + t * q)
				o.n.append(dn)
				o.c.append(r)
				o.uv.append(alan.get_center() + Vector2(q.dot(u), q.dot(w)) / by)


static func ag(rng: RandomNumberGenerator, m: Material, tugla := false) -> ArrayMesh:
	var o := Orgu.new()
	var b := Vector3(1.0, 0.36, 0.62) if tugla else Vector3(1.0, rng.randf_range(0.62, 0.82), rng.randf_range(0.66, 0.9))
	ekle(o, Vector3.ZERO, b, rng, Orgu.ton(1.0), TUGLALAR[0] if tugla else TASLAR[rng.randi() % TASLAR.size()], Basis.IDENTITY, 4 if tugla else 8)
	return o.ag(m)

extends RefCounted
## 2026, Eminönü: caddenin batı ucunu kapatan selâtin camisi. Oyuncu meydana girip kapısına dek yürüyebilir. Eskisi uzaktan
## görünen bir siluetti: ön yarım kubbe ve küçük kubbeler duvarın dışına taşıp havada duruyordu, kapısı ve avlu revağı yoktu.
## Ölçü: c gövdenin ortası (yerde), ön yüz +x'e bakar. Kademe: gövde 12 m, orta kare 19 m, ana kubbe; her kubbe damın içinde oturur.
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const TAS := Color("bfb6a6")
const MERMER := Color("d9d4c8")
const KURSUN := Color("7d8a92")
const ALTIN := Color("c8a24a")
const KIZIL := Color("a5523f")
const CAM := Color("333c42")
const YX := 17.0            # gövdenin yarı derinliği
const YZ := 19.0            # yarı genişliği
const GOZ := 5.0            # revağın bir gözü
const DER := 4.3            # revağın derinliği
const DOSEME := 0.43        # revak döşemesi (kaldırım 0,13)


static func _t(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## Kurşun kaplı kubbe: kasnak (h), dilim dikişleri, tunç alem
static func _kubbe(o: Ofis, c: Vector3, r: float, h: float, dikis := 0, pencere := 0, yay := TAU) -> void:
	o.torna(_t(c), [[r * 1.04, -h], [r * 1.04, -0.12]], TAS, 30)
	o.torna(_t(c), [[r * 1.04, -0.12], [r * 1.08, -0.06], [r * 1.08, 0.04], [r * 1.0, 0.1]], TAS.lightened(0.12), 30)
	var pr: Array = []
	for k in 10:
		var a := PI * 0.5 * k / 9.0
		pr.append([maxf(cos(a) * r, 0.02), sin(a) * r * 0.82 + 0.06])
	o.torna(_t(c), pr, KURSUN, 30)
	for i in dikis:
		var a := TAU * i / dikis
		for k in 6:
			var q: Array = []
			for e in 2:
				var t := PI * 0.5 * (k + e) / 6.6
				q.append(c + Vector3(cos(t) * r * cos(a), sin(t) * r * 0.82 + 0.07, cos(t) * r * sin(a)))
			o.boru(q[0], q[1], 0.045 + r * 0.002, KURSUN.darkened(0.12), "mat", 4)
	for i in pencere:
		var a := -yay * 0.5 + yay * (i + (0.5 if yay >= TAU else 0.0)) / (pencere if yay >= TAU else pencere - 1)
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var w := c + Vector3(cos(a), 0, sin(a)) * r * 1.04 + Vector3(0, -h * 0.5 - 0.06, 0)
		pencere_kemerli(o, Transform3D(b, w), minf(r * 0.13, 0.95), h * 0.62, false)
	o.torna(_t(c + Vector3(0, r * 0.82 + 0.04, 0)), [[0.1 + r * 0.02, 0.0], [0.05, r * 0.1], [0.12, r * 0.14], [0.03, r * 0.22], [0.0, r * 0.3]], ALTIN, 10)


## Sivri kemer eğrisi: u -1..1 → 0..1
static func _egri(u: float) -> float:
	return sqrt(maxf(0.0, 1.0 - u * u)) * 0.84 + 0.16 * (1.0 - absf(u))


static func _dort(o: Ofis, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, renk: Color) -> void:
	var s := o._al("mat")
	o._ucgen(s, [a, b, c], [n, n, n], renk)
	o._ucgen(s, [a, c, d], [n, n, n], renk)


## Kemer açıklıklı duvar parçası. Yerel: x duvar boyunca, y yukarı, z dışarı (yüzler ±kal/2). L boyunda, ys..H arası; açıklık w, üzengi ys,
## tepe yt. halka: bir kızıl bir beyaz kemer taşları
static func kemer_duvar(o: Ofis, xf: Transform3D, L: float, H: float, w: float, ys: float, yt: float, kal: float, renk: Color, halka := 0.0) -> void:
	var N := 18
	var nb := xf.basis
	var e: Array = []
	for i in N + 1:
		var u := -1.0 + 2.0 * i / N
		u = signf(u) * sin(absf(u) * PI * 0.5)      # yanlarda sık
		e.append(Vector2(u * w * 0.5, ys + (yt - ys) * _egri(u)))
	for sz: float in [-1.0, 1.0]:
		var z := sz * kal * 0.5
		for i in N:
			var a: Vector2 = e[i]
			var b: Vector2 = e[i + 1]
			_dort(o, xf * Vector3(a.x, a.y, z), xf * Vector3(b.x, b.y, z), xf * Vector3(b.x, H, z), xf * Vector3(a.x, H, z), nb.z * sz, renk)
			if halka > 0.0:
				var zz := z + sz * 0.02
				var da := (Vector2(a.x, a.y - ys) + Vector2(0, 0.001)).normalized() * halka
				var db := (Vector2(b.x, b.y - ys) + Vector2(0, 0.001)).normalized() * halka
				_dort(o, xf * Vector3(a.x, a.y, zz), xf * Vector3(b.x, b.y, zz), xf * Vector3(b.x + db.x, b.y + db.y, zz), xf * Vector3(a.x + da.x, a.y + da.y, zz), nb.z * sz,
					KIZIL if i % 2 == 0 else MERMER)
		for sx: float in [-1.0, 1.0]:
			if L > w + 0.01:
				_dort(o, xf * Vector3(sx * w * 0.5, ys, z), xf * Vector3(sx * L * 0.5, ys, z), xf * Vector3(sx * L * 0.5, H, z), xf * Vector3(sx * w * 0.5, H, z), nb.z * sz, renk)
	for i in N:      # kemerin karnı
		var a: Vector2 = e[i]
		var b: Vector2 = e[i + 1]
		var n := Vector3(-(b.y - a.y), b.x - a.x, 0).normalized() * -1.0
		_dort(o, xf * Vector3(a.x, a.y, -kal * 0.5), xf * Vector3(b.x, b.y, -kal * 0.5), xf * Vector3(b.x, b.y, kal * 0.5), xf * Vector3(a.x, a.y, kal * 0.5), nb * n, renk.darkened(0.08))


## Dolu sivri kemerli levha (cam, ayna taşı): dibi y 0
static func _levha(o: Ofis, xf: Transform3D, w: float, h: float, yay: float, renk: Color) -> void:
	var N := 12
	var n := xf.basis.z
	for i in N:
		var u0 := -1.0 + 2.0 * i / N
		var u1 := -1.0 + 2.0 * (i + 1) / N
		_dort(o, xf * Vector3(u0 * w * 0.5, 0, 0), xf * Vector3(u1 * w * 0.5, 0, 0), xf * Vector3(u1 * w * 0.5, h - yay + yay * _egri(u1), 0), xf * Vector3(u0 * w * 0.5, h - yay + yay * _egri(u0), 0), n, renk)


## Üst sıra penceresi: taş söveli sivri kemer, içinde alçı petek (dışlık). xf: pencerenin ortası, z dışarı
static func pencere_kemerli(o: Ofis, xf: Transform3D, w: float, h: float, petek := true) -> void:
	var yay := w * 0.55
	var dip := xf * Transform3D(Basis(), Vector3(0, -h * 0.5, 0))
	_levha(o, dip * Transform3D(Basis(), Vector3(0, -0.12, 0.03)), w + 0.34, h + 0.32, yay + 0.12, TAS.lightened(0.16))
	_levha(o, dip * Transform3D(Basis(), Vector3(0, 0, 0.045)), w, h, yay, CAM)
	o.kutu(dip * Transform3D(Basis(), Vector3(0, -0.1, 0.09)), Vector3(w + 0.46, 0.14, 0.2), 0.03, TAS.lightened(0.18))
	if not petek:
		return
	for k in 3:
		var u := -0.5 + k * 0.5
		var y1 := h - yay + yay * _egri(u)
		o.kutu(dip * Transform3D(Basis(), Vector3(u * w * 0.5, y1 * 0.5, 0.06)), Vector3(0.05, y1, 0.035), 0.008, MERMER)
	for k in 5:
		var y := h * (0.12 + k * 0.17)
		if y < h - yay * 0.45:
			o.kutu(dip * Transform3D(Basis(), Vector3(0, y, 0.06)), Vector3(w * 0.98, 0.045, 0.035), 0.008, MERMER)


## Alt sıra penceresi: mermer söveli dikdörtgen, demir lokmalı parmaklık, üstünde kızıl beyaz sağır kemer. xf: dibi, z dışarı
static func pencere_alt(o: Ofis, xf: Transform3D, w: float, h: float) -> void:
	o.kutu(xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0.01)), Vector3(w, h, 0.04), 0.004, CAM.darkened(0.25))
	for sx: float in [-1.0, 1.0]:
		o.kutu(xf * Transform3D(Basis(), Vector3(sx * (w * 0.5 + 0.11), h * 0.5, 0.06)), Vector3(0.22, h + 0.02, 0.16), 0.025, MERMER)
	o.kutu(xf * Transform3D(Basis(), Vector3(0, h + 0.13, 0.06)), Vector3(w + 0.5, 0.26, 0.17), 0.025, MERMER)
	o.kutu(xf * Transform3D(Basis(), Vector3(0, -0.09, 0.09)), Vector3(w + 0.56, 0.18, 0.24), 0.03, MERMER)
	for k in 4:
		var x := w * (-0.375 + k * 0.25)
		o.boru(xf * Vector3(x, 0.0, 0.1), xf * Vector3(x, h, 0.1), 0.016, Color("2c2e30"), "mat", 6)
	for k in 6:
		var y := h * (0.08 + k * 0.168)
		o.boru(xf * Vector3(-w * 0.5, y, 0.1), xf * Vector3(w * 0.5, y, 0.1), 0.014, Color("2c2e30"), "mat", 6)
	var ust := xf * Transform3D(Basis(), Vector3(0, h + 0.26, 0.05))
	kemer_duvar(o, ust, w + 0.3, 0.02, w + 0.3, 0.0, 0.86, 0.02, TAS, 0.26)
	_levha(o, ust * Transform3D(Basis(), Vector3(0, 0, 0.012)), w + 0.3, 0.86, 0.86, TAS.darkened(0.1))


static func _sutun(o: Ofis, p: Vector3, ust: float) -> void:
	o.kutu(_t(p + Vector3(0, 0.09, 0)), Vector3(0.82, 0.18, 0.82), 0.03, MERMER.darkened(0.06))
	o.torna(_t(p), [[0.36, 0.18], [0.38, 0.24], [0.36, 0.3], [0.31, 0.34], [0.32, 0.4], [0.28, 0.46]], MERMER, 20)
	o.torna(_t(p), [[0.275, 0.46], [0.262, ust * 0.5], [0.245, ust - 0.72]], Color("b9b4ab"), 20)
	o.torna(_t(p), [[0.27, ust - 0.74], [0.3, ust - 0.7], [0.27, ust - 0.66]], ALTIN.darkened(0.25), 20)
	for k in 4:      # mukarnaslı başlık: dört kademe genişler
		var e := 0.52 + k * 0.1
		o.kutu(_t(p + Vector3(0, ust - 0.6 + k * 0.15, 0), PI * 0.25 * float(k % 2)), Vector3(e, 0.16, e) * (Vector3(0.9, 1, 0.9) if k % 2 == 1 else Vector3.ONE), 0.03, MERMER.darkened(0.03 * float(k % 2)))
	o.kutu(_t(p + Vector3(0, ust - 0.04, 0)), Vector3(0.86, 0.1, 0.86), 0.02, MERMER)


static func kur(ata: Node3D, c: Vector3) -> void:
	var o := Ofis.new()
	var on := c.x + YX
	# gövde ve orta kare: kesme taş
	Props.set_pattern(Props.box(ata, Vector3(YX * 2.0, 12.0, YZ * 2.0), c + Vector3(0, 6.0, 0), Color.WHITE), TAS, "ashlar")
	Props.set_pattern(Props.box(ata, Vector3(19.6, 7.2, 19.6), c + Vector3(0, 15.6, 0), Color.WHITE), TAS, "ashlar")
	Mutfak.kati(ata, Vector3(YX * 2.0, 12.0, YZ * 2.0), c + Vector3(0, 6.0, 0))
	o.kutu(_t(c + Vector3(0, 0.55, 0)), Vector3(YX * 2.0 + 0.24, 1.1, YZ * 2.0 + 0.24), 0.05, TAS.darkened(0.1))
	for k in 3:
		o.kutu(_t(c + Vector3(0, 11.72 + k * 0.16, 0)), Vector3(YX * 2.0 + 0.2 + k * 0.2, 0.17, YZ * 2.0 + 0.2 + k * 0.2), 0.05, TAS.lightened(0.1))
	o.kutu(_t(c + Vector3(0, 19.2, 0)), Vector3(20.2, 0.34, 20.2), 0.08, TAS.lightened(0.1))
	o.kutu(_t(c + Vector3(0, 12.22, 0)), Vector3(YX * 2.0 - 0.8, 0.12, YZ * 2.0 - 0.8), 0.03, KURSUN)
	# kubbeler
	_kubbe(o, c + Vector3(0, 21.4, 0), 8.6, 2.2, 32, 20)
	for i in 4:
		var y := Basis(Vector3.UP, i * PI * 0.5)
		_kubbe(o, c + y * Vector3(9.4, 13.9, 0), 6.0, 1.8, 24 if i == 0 else 0, 0)
		o.torna(_t(c + y * Vector3(9.6, 12.0, 9.6), PI / 8.0), [[1.35, 0.0], [1.35, 8.2], [1.5, 8.3], [1.5, 8.55], [1.3, 8.6]], TAS, 8)
		_kubbe(o, c + y * Vector3(9.6, 0, 9.6) + Vector3(0, 20.7, 0), 1.3, 0.2)
		_kubbe(o, c + Vector3([12.9, -12.9, -12.9, 12.9][i], 13.6, [14.6, 14.6, -14.6, -14.6][i]), 3.1, 1.5, 0, 0)
	var yarim := c + Vector3(9.4, 13.9, 0)      # ön yarım kubbenin kasnak pencereleri
	for k in 7:
		var a := deg_to_rad(-72.0 + k * 24.0)
		pencere_kemerli(o, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), yarim + Vector3(cos(a), 0, sin(a)) * 6.25 + Vector3(0, -0.92, 0)), 0.8, 1.25, false)
	# ön yüzün pencereleri (z ekseni boyunca; dışarı +x)
	var dis := Basis(Vector3.UP, PI * 0.5)
	for i in 9:
		pencere_kemerli(o, Transform3D(dis, Vector3(on, 10.0, c.z - 15.6 + i * 3.9)), 1.25, 2.1)
	for z: float in [-15.9, 15.9]:
		pencere_kemerli(o, Transform3D(dis, Vector3(on, 6.6, c.z + z)), 1.3, 2.3)
		pencere_alt(o, Transform3D(dis, Vector3(on, 1.5, c.z + z)), 1.4, 2.2)
	for z: float in [-10.0, -5.0, 5.0, 10.0]:
		pencere_alt(o, Transform3D(dis, Vector3(on, 1.5, c.z + z)), 1.4, 2.2)
	_revak(ata, o, Vector3(on, 0, c.z))
	_kapi(o, Transform3D(dis, Vector3(on, DOSEME, c.z)))
	# minareler: gövdenin ön köşelerinde, çift şerefeli
	for z: float in [-21.0, 21.0]:
		var m := Vector3(on - 5.0, 0, c.z + z)
		o.torna(_t(m), [[2.1, 0.0], [2.1, 13.0], [1.5, 15.0], [1.5, 27.0], [1.9, 27.8], [2.1, 28.2], [2.1, 29.2], [1.35, 29.2], [1.35, 37.0], [1.75, 37.8], [1.95, 38.2], [1.95, 39.2], [1.2, 39.2], [1.2, 45.0], [1.45, 45.2]], TAS.lightened(0.06), 16)
		o.torna(_t(m), [[1.5, 45.2], [0.1, 54.0], [0.05, 55.2], [0.0, 55.4]], KURSUN, 16)
		Mutfak.kati(ata, Vector3(3.8, 12.0, 3.8), m + Vector3(0, 6.0, 0))
	o.kur(ata)


## Son cemaat yeri: beş gözlü, kubbeli revak; iki basamakla çıkılır
static func _revak(ata: Node3D, o: Ofis, q: Vector3) -> void:
	var W := GOZ * 5.0
	var ust := 4.6          # sütun üstü (kemer üzengisi)
	var dam := 7.6
	# döşeme ve basamaklar; görünmez eğim basamakları yürünür kılar
	o.kutu(_t(q + Vector3(DER * 0.5 + 0.35, DOSEME * 0.5, 0)), Vector3(DER + 0.9, DOSEME, W + 1.2), 0.03, MERMER.darkened(0.12))
	o.kutu(_t(q + Vector3(DER + 0.95, 0.14, 0)), Vector3(0.7, 0.28, W + 1.2), 0.03, MERMER.darkened(0.16))
	Mutfak.kati(ata, Vector3(DER + 0.8, DOSEME, W + 1.2), q + Vector3(DER * 0.5 + 0.4, DOSEME * 0.5, 0))
	var eg := Props.solid(ata, Vector3(1.1, 0.1, W + 1.2), Vector3.ZERO, Color.WHITE)
	eg.get_child(0).visible = false
	eg.set_meta("no_climb", true)
	eg.transform = Transform3D(Basis(Vector3.BACK, -asin(0.3 / 1.0)), q + Vector3(DER + 0.8, DOSEME, 0)) * Transform3D(Basis(), Vector3(0.5, -0.05, 0))
	for i in 9:      # döşeme derzleri
		o.kutu(_t(q + Vector3(DER * 0.5 + 0.3, DOSEME + 0.001, -W * 0.5 + 1.25 + i * 2.8)), Vector3(DER + 0.7, 0.004, 0.02), 0.001, MERMER.darkened(0.4))
	for i in 6:
		var z := -W * 0.5 + i * GOZ
		_sutun(o, q + Vector3(DER - 0.1, DOSEME, z), ust - DOSEME)
		Mutfak.kati(ata, Vector3(0.62, ust, 0.62), q + Vector3(DER - 0.1, ust * 0.5, z))
		# sütunu duvara bağlayan enine kemer
		kemer_duvar(o, Transform3D(Basis(), q + Vector3(DER * 0.5 - 0.05, 0, z)), DER, dam, DER - 0.9, ust, ust + 1.9, 0.5, TAS)
	var dis := Basis(Vector3.UP, PI * 0.5)
	for i in 5:
		var z := -W * 0.5 + (i + 0.5) * GOZ
		kemer_duvar(o, Transform3D(dis, q + Vector3(DER - 0.1, 0, z)), GOZ, dam, GOZ - 0.86, ust, ust + (2.45 if i == 2 else 2.2), 0.56, TAS, 0.34)
		o.boru(q + Vector3(DER - 0.1, ust + 0.06, z - GOZ * 0.5 + 0.3), q + Vector3(DER - 0.1, ust + 0.06, z + GOZ * 0.5 - 0.3), 0.025, Color("3a3a3a"), "mat", 6)      # demir gergi
		_kubbe(o, q + Vector3(DER * 0.5 - 0.05, dam + 0.75, z), 1.95, 0.6, 12)
		# kubbenin içi görünür: göz üstünde sıvalı tavan ve kandil zinciri
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI), q + Vector3(DER * 0.5 - 0.05, dam - 0.3, z)), [[0.0, 0.02], [0.5, 0.0], [1.0, 0.03], [1.5, 0.0], [1.62, 0.05]], MERMER, 24)
		o.boru(q + Vector3(DER * 0.5 - 0.05, dam - 0.3, z), q + Vector3(DER * 0.5 - 0.05, 4.4, z), 0.008, Color("2c2e30"), "mat", 5)
		o.torna(_t(q + Vector3(DER * 0.5 - 0.05, 4.05, z)), [[0.0, 0.0], [0.1, 0.04], [0.14, 0.16], [0.1, 0.28], [0.03, 0.34]], ALTIN, 14, "metal")
	o.kutu(_t(q + Vector3(DER * 0.5 - 0.05, dam - 0.14, 0)), Vector3(DER + 0.2, 0.3, W + 0.5), 0.02, TAS.lightened(0.05))
	for k in 3:      # saçak silmesi
		o.kutu(_t(q + Vector3(DER * 0.5 - 0.05, dam + 0.05 + k * 0.1, 0)), Vector3(DER + 0.6 + k * 0.16, 0.11, W + 0.6 + k * 0.16), 0.03, TAS.lightened(0.12) if k < 2 else KURSUN)


## Taç kapı: mermer çerçeve, mukarnaslı niş, kızıl beyaz basık kemer, kündekâri iki kanat (kapalı). xf: eşiğin ortası, z dışarı
static func _kapi(o: Ofis, xf: Transform3D) -> void:
	for sx: float in [-1.0, 1.0]:
		o.kutu(xf * Transform3D(Basis(), Vector3(sx * 1.72, 3.05, 0.26)), Vector3(0.62, 6.1, 0.56), 0.04, MERMER)
		o.kutu(xf * Transform3D(Basis(), Vector3(sx * 1.36, 2.95, 0.2)), Vector3(0.1, 5.7, 0.36), 0.03, MERMER.darkened(0.08))
		o.torna(xf * Transform3D(Basis(), Vector3(sx * 1.34, 0, 0.44)), [[0.1, 0.0], [0.12, 0.1], [0.075, 0.2], [0.07, 3.3], [0.11, 3.42], [0.12, 3.6]], MERMER.darkened(0.12), 14)
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 6.28, 0.28)), Vector3(4.1, 0.42, 0.62), 0.05, MERMER)
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 6.54, 0.3)), Vector3(4.3, 0.12, 0.72), 0.03, MERMER.lightened(0.05))
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 3.0, 0.02)), Vector3(2.9, 6.0, 0.08), 0.01, MERMER.darkened(0.16))
	for k in 6:      # mukarnas: yukarı doğru daralıp öne taşan sıralar
		var w := 2.66
		var n := 9 - k
		for i in n:
			var x := (float(i) - (n - 1) * 0.5) * w / 9.0
			o.torna(xf * Transform3D(Basis(), Vector3(x, 4.4 + k * 0.26, 0.1 + k * 0.05)), [[0.02, -0.08], [0.1, 0.02], [0.155, 0.14], [0.16, 0.27]], MERMER.darkened(0.05 * float((i + k) % 2)), 8)
		o.kutu(xf * Transform3D(Basis(), Vector3(0, 4.66 + k * 0.26, 0.08 + k * 0.03)), Vector3(w * (n + 0.3) / 9.0, 0.035, 0.24 + k * 0.08), 0.01, MERMER)
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 3.92, 0.1)), Vector3(2.3, 0.56, 0.08), 0.02, Color("2f5a4a"))      # kitabe levhası
	for s: float in [-1.0, 1.0]:
		o.kutu(xf * Transform3D(Basis(), Vector3(0, 3.92 + s * 0.29, 0.12)), Vector3(2.4, 0.05, 0.08), 0.015, ALTIN)
		o.kutu(xf * Transform3D(Basis(), Vector3(s * 1.18, 3.92, 0.12)), Vector3(0.05, 0.62, 0.08), 0.015, ALTIN)
	for i in 9:      # basık kemer taşları
		o.kutu(xf * Transform3D(Basis(Vector3.BACK, -(float(i) - 4.0) * 0.045), Vector3((float(i) - 4.0) * 0.25, 3.32 - pow(float(i) - 4.0, 2.0) * 0.011, 0.12)), Vector3(0.245, 0.42, 0.14), 0.015, KIZIL if i % 2 == 0 else MERMER)
	var agac := Color("5b3a24")
	for sx: float in [-1.0, 1.0]:
		var k := xf * Transform3D(Basis(), Vector3(sx * 0.5, 0, 0.1))
		o.kutu(k * Transform3D(Basis(), Vector3(0, 1.53, 0)), Vector3(0.98, 3.04, 0.07), 0.01, agac)
		for y: float in [0.45, 1.5, 2.6]:
			var h := 0.62 if y != 1.5 else 1.2
			o.kutu(k * Transform3D(Basis(), Vector3(0, y, 0.035)), Vector3(0.74, h, 0.05), 0.02, agac.lightened(0.07))
			for e in 2:
				o.kutu(k * Transform3D(Basis(Vector3.BACK, PI * 0.25 + e * PI * 0.5), Vector3(0, y, 0.065)), Vector3(0.045, h * 0.8, 0.02), 0.006, agac.lightened(0.18))
			o.torna(k * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0.06)), [[0.1, 0.0], [0.08, 0.03], [0.03, 0.045], [0.0, 0.05]], ALTIN.darkened(0.15), 12, "metal")
		o.torna(k * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-sx * 0.38, 1.18, 0.035)), [[0.07, 0.0], [0.05, 0.02], [0.025, 0.04], [0.035, 0.08], [0.0, 0.1]], ALTIN, 12, "metal")
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 1.52, 0.14)), Vector3(0.05, 3.02, 0.04), 0.01, agac.darkened(0.2))
	o.kutu(xf * Transform3D(Basis(), Vector3(0, 0.03, 0.3)), Vector3(2.7, 0.08, 0.6), 0.02, MERMER.darkened(0.1))

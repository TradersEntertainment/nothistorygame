extends RefCounted
## ASCI 44: Bizans/Galata yapılarının cephe işçiliği (ortak parça takımı). class_name YOK: preload ile kullanılır.
## Bütün parçalar bir Dressing'e çizilir (yerel çerçeve: duvar yüzeyi z=0, +z dışarı, x cadde boyunca, y yukarı); çarpışmasız.
## Rastgelelik çağıranın verdiği üreteçten gelir (sahnenin dizilimi değişmesin).

const TAS := Color("a89a86")
const TUGLA := Color("8a5642")
const KARANLIK := Color("16120f")
const DEMIR := Color("2e2a28")


## Çerçeveli pencere: karanlık boşluk, söve, lento, taş denizlik, bölmeler; kepenk: -1 yok, 0 kapalı, derece: açıklık
static func pencere(d: Dressing, r: RandomNumberGenerator, x: float, y: float, w: float, h: float, agac: Color, kepenk_renk: Color, kepenk := 30.0, tas := TAS, on := 0.0) -> void:
	d.box(Vector3(w, h, 0.05), Vector3(x, y, 0.004 + on), KARANLIK)
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.08, h + 0.1, 0.11), Vector3(x + sx * (w * 0.5 + 0.03), y, 0.045 + on), agac)
	d.box(Vector3(w + 0.24, 0.11, 0.13), Vector3(x, y + h * 0.5 + 0.05, 0.05 + on), agac.darkened(0.1))
	d.box(Vector3(w + 0.34, 0.09, 0.22), Vector3(x, y - h * 0.5 - 0.05, 0.08 + on), tas.lightened(0.08))
	if kepenk == 0.0:
		for sx: float in [-1.0, 1.0]:
			for t in 2:
				d.box(Vector3(w * 0.25 - 0.008, h, 0.03), Vector3(x + sx * w * (0.125 + 0.25 * t), y, 0.06 + on), kepenk_renk.darkened(r.randf() * 0.18))
			for yy: float in [-0.33, 0.33]:
				d.box(Vector3(w * 0.46, 0.06, 0.025), Vector3(x + sx * w * 0.25, y + yy * h, 0.085 + on), kepenk_renk.darkened(0.25))
		return
	d.box(Vector3(0.04, h, 0.04), Vector3(x, y, 0.05 + on), agac.darkened(0.15))
	d.box(Vector3(w, 0.035, 0.04), Vector3(x, y + h * 0.1, 0.05 + on), agac.darkened(0.15))
	if kepenk < 0.0:
		return
	for sx: float in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, deg_to_rad(-sx * kepenk))
		for t in 2:
			var p := b * Vector3(sx * (w * 0.125 + t * w * 0.25), 0, 0)
			d.box(Vector3(w * 0.25 - 0.008, h, 0.03), Vector3(x + sx * (w * 0.5 + 0.07) + p.x, y, 0.09 + absf(p.z) + on), kepenk_renk.darkened(r.randf() * 0.18), Vector3(0, -sx * kepenk, 0))
		var o := b * Vector3(sx * w * 0.25, 0, 0)
		for yy: float in [-0.33, 0.33]:
			d.box(Vector3(w * 0.46, 0.06, 0.025), Vector3(x + sx * (w * 0.5 + 0.07) + o.x, y + yy * h, 0.115 + absf(o.z) + on), kepenk_renk.darkened(0.25), Vector3(0, -sx * kepenk, 0))


## Söveli, tuğla-taş kemerli kapı. acik: kanat yok, içi karanlık
static func kapi(d: Dressing, r: RandomNumberGenerator, x: float, w: float, h: float, renk: Color, acik := false, tas := TAS) -> void:
	# Kemer taşları tuğlalarla sırayla diziliyordu: taş sıvayla aynı renkte kaybolunca kapının üstünde havada üç tuğla kalıyordu.
	# Şimdi: harç zeminli dişli taş söve, kesintisiz tuğla kemer (iki sıra), ortada kilit taşı, üstünde ince silme.
	var harc := tas.darkened(0.42)
	var n := maxi(3, int(h / 0.45))
	var sv: Array = []
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.2, h, 0.1), Vector3(x + sx * (w * 0.5 + 0.1), h * 0.5, 0.045), harc)
		for k in n:
			var g := 0.2 + 0.07 * (k % 2)
			sv.append([Vector3(g, h / n - 0.022, 0.18), Vector3(x + sx * (w * 0.5 + g * 0.5), (k + 0.5) * h / n, 0.045), tas.darkened(0.04 + r.randf() * 0.14)])
		d.box(Vector3(0.32, 0.09, 0.22), Vector3(x + sx * (w * 0.5 + 0.13), h - 0.02, 0.055), tas.lightened(0.05))      # üzengi taşı: kemer buna oturur
	_yontma(d, sv)
	for k in maxi(7, int(w * 6.5)) | 1:
		r.randf()      # çağıranın üreteci eskisi kadar ilerlesin (sahnenin dizilimi değişmesin)
	var rk := RandomNumberGenerator.new()
	rk.seed = int(absf(x) * 97.0 + w * 1013.0 + h * 57.0) + 5
	var ky := h + 0.03
	for s: Array in [[0.105, 0.2, 0.17, 0.0], [0.25, 0.075, 0.2, 0.22]]:      # [sıranın ortası, eni, çıkıntısı, koyuluk]: tuğla kemer, dış silme
		var ea := w * 0.5 + float(s[0])
		var eb := w * 0.3 + float(s[0])
		var m := (maxi(13, int(w * 13.0)) | 1) if float(s[3]) == 0.0 else 17
		for k in m:
			var a := PI * (k + 0.5) / m
			var dik := atan2(sin(a) / eb, cos(a) / ea)      # elipsin dışa bakan dikmesi
			var adim := Vector2(ea * sin(a), eb * cos(a)).length() * PI / m
			var kilit: bool = k == m / 2 and float(s[3]) == 0.0
			d.box(Vector3(float(s[1]) + (0.05 if kilit else 0.0), adim * (0.9 if float(s[3]) == 0.0 else 1.06), float(s[2]) + (0.05 if kilit else 0.0)), Vector3(x + cos(a) * ea, ky + sin(a) * eb, 0.045),
				tas.lightened(0.04) if kilit else (TUGLA.lightened(0.1 - rk.randf() * 0.1).darkened(rk.randf() * 0.2) if float(s[3]) == 0.0 else TUGLA.darkened(0.25)), Vector3(0, 0, rad_to_deg(dik)))
		if float(s[3]) == 0.0:
			for k in m:      # tuğlaların arasındaki harç
				var a := PI * (k + 0.5) / m
				d.box(Vector3(0.17, Vector2(ea * sin(a), eb * cos(a)).length() * PI / m * 1.1, 0.1), Vector3(x + cos(a) * ea, ky + sin(a) * eb, 0.045), harc, Vector3(0, 0, rad_to_deg(atan2(sin(a) / eb, cos(a) / ea))))
	d.box(Vector3(w + 0.44, 0.12, 0.42), Vector3(x, 0.05, 0.12), tas.darkened(0.08))
	d.box(Vector3(w, h, 0.04), Vector3(x, h * 0.5, 0.004), Color("0e0c0a"))
	for k in 4:      # kemerin içi: basamaklı yarım elips (köşeleri tuğlanın dışına taşan düz levhaydı)
		var t := (k + 0.5) / 4.0
		d.box(Vector3((w + 0.06) * sqrt(1.0 - t * t), w * 0.08 + 0.012, 0.05), Vector3(x, h + t * w * 0.32, 0.01), Color("0e0c0a") if acik else renk.darkened(0.3))
	if acik:
		return
	var kn := maxi(4, int(w / 0.21))
	for k in kn:
		d.box(Vector3(w / kn - 0.01, h - 0.05, 0.05), Vector3(x - w * 0.5 + (k + 0.5) * w / kn, h * 0.5, 0.05 + 0.007 * (k % 2)), renk.darkened(r.randf() * 0.22))
	for yy: float in [0.22, 0.8]:
		d.box(Vector3(w * 0.95, 0.08, 0.025), Vector3(x, h * yy, 0.09), DEMIR)
	d.cyl(0.05, 0.02, Vector3(x + w * 0.33, h * 0.5, 0.1), Color("3a3532"), Vector3(90, 0, 0), 10)


## Zemin sırası: yer yer oynak kesme taşlar. bos: [x0, x1] kapı boşluğu (taş konmaz)
static func subasman(d: Dressing, r: RandomNumberGenerator, x0: float, x1: float, h: float, tas := TAS, bos := Vector2(99, 99)) -> void:
	var x := x0
	var l: Array = []
	while x < x1 - 0.08:
		var w := minf(r.randf_range(0.42, 0.85), x1 - x)
		if x + w < bos.x or x > bos.y:
			l.append([Vector3(w - 0.025, h * r.randf_range(0.9, 1.06), 0.13 + r.randf() * 0.04), Vector3(x + w * 0.5, h * 0.5, 0.0), tas.darkened(r.randf() * 0.2)])
		x += w
	if not l.is_empty():
		_yontma(d, l)


## Yontma taşlar (duvarın kendi taş dokusu, pahlı, çevresi harçlı): l = [[boy, yer, renk], …], çerçevenin yerelinde. Tek ağ
static func _yontma(d: Dressing, l: Array) -> void:
	var t: Array = l.map(func(s: Array) -> Array: return [s[0], s[1], clampf(0.42 + (s[2] as Color).get_luminance() * 0.98, 0.3, 1.06)])
	d._isler.append([d._frame, func(n: Node3D) -> void: load("res://scripts/level/mekan_doku.gd").yontma(n, t)])


## Köşe taşları (iki kenarda, şaşırtmalı). Duvardan 1,6 cm taşar (4,7 cm taşan, bulanık lekeli düz kutulardı)
static func koseler(d: Dressing, r: RandomNumberGenerator, yari: float, y0: float, y1: float, tas := TAS) -> void:
	var l: Array = []
	for sx: float in [-1.0, 1.0]:
		for k in int((y1 - y0) / 0.36):
			var kw := 0.44 if k % 2 == 0 else 0.27
			l.append([Vector3(kw, 0.336, 0.08), Vector3(sx * (yari - kw * 0.5), y0 + (k + 0.5) * 0.36, -0.024), tas.lightened(r.randf() * 0.1)])
	_yontma(d, l)


static func kusak(d: Dressing, r: RandomNumberGenerator, x0: float, x1: float, y: float, sira := 2, renk := TUGLA) -> void:
	# Tek tek tuğla (eskiden bir uçtan bir uca tek düz şeritti: yakından boyalı tahta gibi duruyordu)
	for k in sira:
		var ton := r.randf() * 0.12
		var x := x0
		var i := 0
		while x < x1 - 0.04:
			var u := absf(sin((x * 1.7 + y * 7.3 + k * 3.1) * 12.9898))
			var boy := minf((0.17 if i == 0 and k % 2 == 1 else 0.32) + 0.05 * u, x1 - x)
			d.box(Vector3(boy - 0.016, 0.048 + 0.008 * u, 0.044 + 0.014 * u), Vector3(x + boy * 0.5, y + k * 0.085, 0.01), renk.lightened(0.05).darkened(ton + 0.26 * fmod(u * 7.0, 1.0)))
			x += boy
			i += 1


## Kemerli pencere: tuğla-taş söve ve kemer, mermer kafes; kafes=false: yanmış, boş
static func kemerli(d: Dressing, r: RandomNumberGenerator, x: float, y0: float, w: float, h: float, tas := TAS, kafes := true) -> void:
	var y1 := y0 + h
	d.box(Vector3(w, h, 0.03), Vector3(x, y0 + h * 0.5, 0.012), KARANLIK)
	for k in 4:
		var t := (k + 0.5) / 4.0
		d.box(Vector3(w * sqrt(1.0 - t * t), w * 0.125 + 0.01, 0.03), Vector3(x, y1 + t * w * 0.5, 0.012), KARANLIK)
	var n := maxi(3, int(h / 0.27))
	for sx: float in [-1.0, 1.0]:
		for k in n:
			d.box(Vector3(0.17, h / n - 0.015, 0.16), Vector3(x + sx * (w * 0.5 + 0.085), y0 + (k + 0.5) * h / n, 0.045), (tas if k % 2 == 0 else TUGLA).darkened(r.randf() * 0.12))
	var m := maxi(7, int(w * 13.0)) | 1
	for k in m:
		var a := PI * (k + 0.5) / m
		var yr := w * 0.5 + 0.1
		d.box(Vector3(0.2, PI * yr / m - 0.015, 0.17), Vector3(x + cos(a) * yr, y1 + sin(a) * yr, 0.045), (TUGLA if k % 3 != 0 else tas).darkened(r.randf() * 0.16), Vector3(0, 0, rad_to_deg(a)))
	d.box(Vector3(w + 0.42, 0.12, 0.26), Vector3(x, y0 - 0.06, 0.08), tas.lightened(0.08))
	if kafes:
		d.box(Vector3(0.05, h + w * 0.4, 0.05), Vector3(x, y0 + h * 0.5 + w * 0.2, 0.05), tas.lightened(0.14))
		for k in int(h / 0.33):
			d.box(Vector3(w, 0.045, 0.05), Vector3(x, y0 + 0.2 + k * 0.33, 0.05), tas.lightened(0.14))


## Büyük kilise kapısı (Ayasofya dış narteksi): kademeli mermer söve, silmeli lento, üstünde iki sıra tuğla-taş hafifletme kemeri ve
## mermer levhalı alınlık. Kapı boşluğu gerçek (karanlık levha konmaz); w, h: boşluk
static func tac_kapi(d: Dressing, r: RandomNumberGenerator, x: float, w: float, h: float, tas := TAS) -> void:
	var m := tas.lightened(0.16)
	for sx: float in [-1.0, 1.0]:
		for q: Array in [[0.24, 0.30, 0.12, 0.0], [0.13, 0.20, 0.36, 0.05]]:      # iç ve dış kademe: [en, çıkıntı, kapıdan uzaklık, koyuluk]
			var n := 4
			for k in n:
				var hh := (h - 0.34) / n
				d.box(Vector3(float(q[0]), hh - 0.008, float(q[1])), Vector3(x + sx * (w * 0.5 + float(q[2])), 0.34 + (k + 0.5) * hh, float(q[1]) * 0.5 - 0.06), m.darkened(float(q[3]) + r.randf() * 0.07))
		d.box(Vector3(0.5, 0.36, 0.42), Vector3(x + sx * (w * 0.5 + 0.23), 0.17, 0.13), m.darkened(0.12))
	for q: Array in [[0.0, 0.40, 0.28, 0.0], [0.40, 0.10, 0.36, 0.08], [0.50, 0.12, 0.46, 0.0]]:      # lento, silme, kornişi
		d.box(Vector3(w + 0.86 + float(q[2]) * 0.4, float(q[1]), float(q[2])), Vector3(x, h + float(q[0]) + float(q[1]) * 0.5, float(q[2]) * 0.5 - 0.06), m.darkened(float(q[3]) + r.randf() * 0.04))
	var y0 := h + 0.66
	var ar := w * 0.5 + 0.12
	for k in 10:      # alınlık levhaları
		var yy := (k + 0.5) * ar / 10.0
		d.box(Vector3(2.0 * sqrt(maxf(0.01, ar * ar - yy * yy)), ar / 10.0 + 0.003, 0.04), Vector3(x, y0 + yy, 0.0), Color("8f8472").darkened(0.05 * (k % 3) + r.randf() * 0.04))
	for halka in 2:
		var n := 23 + halka * 8
		var yr := ar + 0.13 + halka * 0.28
		for k in n:
			var a := PI * (k + 0.5) / n
			d.box(Vector3(0.26, PI * yr / n - 0.02, 0.26 - halka * 0.09), Vector3(x + cos(a) * yr, y0 + sin(a) * yr, 0.05),
				(TUGLA if (k + halka) % 4 != 0 else tas).darkened(r.randf() * 0.18), Vector3(0, 0, rad_to_deg(a)))


## Mahalle kilisesi: cepheye subasman, tuğla kuşaklar, payeler, kademeli kapı kemeri ve alınlık, kemerli pencereler, testere dişi saçak.
## Çerçeve (d.at) çağırandan önce kurulu olmalı. W, H: cephe eni ve boyu; kw, kh: kapı boşluğu
## ic: kapının ardı gerçek boşluk (narteks), karanlık levha konmaz
static func kilise(d: Dressing, r: RandomNumberGenerator, W: float, H: float, kw: float, kh: float, tas := TAS, ic := false) -> void:
	var y2 := W * 0.5
	if not ic:
		d.box(Vector3(kw, kh, 0.03), Vector3(0, kh * 0.5, 0.0), Color("0d0a09"))
	d.box(Vector3(kw + 0.8, 0.16, 0.5), Vector3(0, 0.05, 0.2), tas.darkened(0.12))
	subasman(d, r, -y2, -kw * 0.5 - 0.45, 0.6, tas.darkened(0.08))
	subasman(d, r, kw * 0.5 + 0.45, y2, 0.6, tas.darkened(0.08))
	var kemer := kw * 0.5 + 0.62      # dış kemer yarıçapı
	var y := 1.35
	while y < H - 1.6:
		var x0 := 0.0
		if y < kh + 0.35:
			x0 = kw * 0.5 + 0.4
		elif y < kh + 0.45 + kemer:
			x0 = kemer + 0.1
		if x0 > 0.0:
			kusak(d, r, -y2 + 0.05, -x0, y, 4)
			kusak(d, r, x0, y2 - 0.05, y, 4)
		else:
			kusak(d, r, -y2 + 0.05, y2 - 0.05, y, 4)
		y += 1.4
	var px := kw * 0.5 + 1.3
	for x: float in [-y2 + 0.3, -px, px, y2 - 0.3]:
		var yy := 0.62
		var k := 0
		while yy < H - 1.0:
			var hh := 0.36 if k % 2 == 0 else 0.12
			d.box(Vector3(0.56, hh - 0.015, 0.2), Vector3(x, yy + hh * 0.5, 0.05), (tas if k % 2 == 0 else TUGLA).darkened(r.randf() * 0.14))
			yy += hh
			k += 1
		d.box(Vector3(0.72, 0.14, 0.3), Vector3(x, H - 0.95, 0.08), tas.lightened(0.06))
	for sx: float in [-1.0, 1.0]:
		var n := int(kh / 0.46)
		for k in n:
			var g := 0.3 + 0.08 * (k % 2)
			d.box(Vector3(g, kh / n - 0.015, 0.34), Vector3(sx * (kw * 0.5 + g * 0.5), (k + 0.5) * kh / n, 0.06), tas.lightened(r.randf() * 0.12))
	d.box(Vector3(kw + 0.8, 0.24, 0.38), Vector3(0, kh + 0.13, 0.06), tas.lightened(0.1))
	for halka in 2:
		var n := 21 + halka * 6
		var yr := kw * 0.5 + 0.12 + halka * 0.27
		for k in n:
			var a := PI * (k + 0.5) / n
			d.box(Vector3(0.25, PI * yr / n - 0.025, 0.3 - halka * 0.1), Vector3(cos(a) * yr, kh + 0.25 + sin(a) * yr, 0.06),
				(TUGLA if (k + halka) % 3 != 0 else tas).darkened(r.randf() * 0.16), Vector3(0, 0, rad_to_deg(a)))
	var ar := kw * 0.5
	for k in 8:
		var yy := (k + 0.5) * ar / 8.0
		d.box(Vector3(2.0 * sqrt(maxf(0.01, ar * ar - yy * yy)), ar / 8.0 + 0.004, 0.05), Vector3(0, kh + 0.25 + yy, 0.005), Color("b4a084").darkened(r.randf() * 0.05))
	d.box(Vector3(0.1, ar * 0.62, 0.03), Vector3(0, kh + 0.25 + ar * 0.42, 0.04), Color("6e3430"))
	d.box(Vector3(ar * 0.4, 0.1, 0.03), Vector3(0, kh + 0.25 + ar * 0.52, 0.04), Color("6e3430"))
	var ph := minf(1.7, H - 7.3)
	for x: float in [-y2 + 1.75, -px - 1.35, px + 1.35, y2 - 1.75]:
		if absf(x) > px + 0.6 and absf(x) < y2 - 0.9:
			kemerli(d, r, x, H - 2.25 - ph, 0.62, ph, tas)
	# saçak
	for k in int((W - 0.2) / 0.235):
		d.box(Vector3(0.15, 0.13, 0.15), Vector3(-y2 + 0.2 + k * 0.235, H - 0.58, 0.08), TUGLA.darkened(r.randf() * 0.2), Vector3(0, 45, 0))
	d.box(Vector3(W + 0.1, 0.12, 0.3), Vector3(0, H - 0.73, 0.05), tas)
	d.box(Vector3(W + 0.2, 0.16, 0.42), Vector3(0, H - 0.4, 0.1), tas.lightened(0.05))
	d.box(Vector3(W + 0.2, 0.12, 0.5), Vector3(0, H - 0.05, 0.14), TUGLA.darkened(0.15))
	for k in int((W + 0.1) / 0.244):
		d.cyl(0.105, 0.62, Vector3(-y2 + 0.05 + k * 0.244, H + 0.06, 0.06), Color("94523c").lerp(Color("6e4234"), r.randf()), Vector3(74, 0, 0), 8)


## Pencereli kasnak ve kurşun kaplı kubbe (yerel köken: damın üstü, kubbenin ekseni). R: kubbe yarıçapı. hac: tepede haç
static func kubbe(d: Dressing, r: RandomNumberGenerator, R: float, hac := true, tas := TAS) -> void:
	d.cyl(R * 1.017, 0.3, Vector3(0, 0.15, 0), tas, Vector3.ZERO, 32)
	d.cyl(R * 0.95, 2.2, Vector3(0, 1.3, 0), tas.darkened(0.08), Vector3.ZERO, 32)
	for k in 12:
		var a := TAU * k / 12.0
		var b := Vector3(sin(a), 0, cos(a))
		var ya := rad_to_deg(a)
		d.box(Vector3(R * 0.166, 1.25, 0.06), b * R * 0.947 + Vector3(0, 1.3, 0), KARANLIK, Vector3(0, ya, 0))
		d.cyl(R * 0.083, 0.06, b * R * 0.947 + Vector3(0, 1.92, 0), KARANLIK, Vector3(90, ya, 0), 16)
		var c2 := Vector3(sin(a + TAU / 24.0), 0, cos(a + TAU / 24.0))
		d.cyl(0.13, 2.1, c2 * R * 0.967 + Vector3(0, 1.3, 0), tas.lightened(0.05), Vector3.ZERO, 10)
		for m in 7:
			var t := PI * (m + 0.5) / 7.0
			var yan := Vector3(cos(a), 0, -sin(a))
			d.box(Vector3(0.16, 0.14, 0.14), b * R * 0.96 + yan * cos(t) * R * 0.12 + Vector3(0, 1.95 + sin(t) * R * 0.12, 0), TUGLA.darkened(r.randf() * 0.15), Vector3(0, ya, 0))
	d.cyl(R * 1.04, 0.16, Vector3(0, 2.45, 0), tas.lightened(0.05), Vector3.ZERO, 32)
	d.ball(R, Vector3(0, 2.45, 0), Color("6d7278"), Vector3(1.0, 0.72, 1.0), 32)
	for k in 16:
		var a := TAU * k / 16.0
		for m in 9:
			var t0 := PI * 0.5 * m / 9.0
			var t1 := PI * 0.5 * (m + 1) / 9.0
			var p0 := Vector3(sin(a) * cos(t0), sin(t0) * 0.722, cos(a) * cos(t0)) * R * 1.0067 + Vector3(0, 2.45, 0)
			var p1 := Vector3(sin(a) * cos(t1), sin(t1) * 0.722, cos(a) * cos(t1)) * R * 1.0067 + Vector3(0, 2.45, 0)
			var yat := Vector2(p1.x - p0.x, p1.z - p0.z).length()
			d.box(Vector3(0.07, p0.distance_to(p1) + 0.03, 0.05), (p0 + p1) * 0.5, Color("595e64"), Vector3(-rad_to_deg(atan2(yat, p1.y - p0.y)), rad_to_deg(a), 0))
	var te := 2.45 + R * 0.72
	d.cyl(0.16, 0.3, Vector3(0, te + 0.1, 0), Color("6d7278"), Vector3.ZERO, 12)
	if hac:
		d.box(Vector3(0.09, 1.0, 0.09), Vector3(0, te + 0.7, 0), Color("8a7440"))
		d.box(Vector3(0.09, 0.09, 0.56), Vector3(0, te + 0.85, 0), Color("8a7440"))


## Yıkık duvarın üst dişleri: taş sıralarıyla, komşuları birbirini izleyen kırık çizgi (tek tek kutu gibi durmaz)
## Bütün bir mahalle kilisesi (kır ve kasaba; kutu + silindir + yassı küreydi): tuğla-taş gövde, kapılı ön yüz, kemerli yan
## pencereler, yuvarlak apsis, kiremit çatı, pencereli kasnaklı kurşun kubbe. p: tabanın ortası, yön yaw (kapı +z)
static func mahalle_kilisesi(d: Dressing, r: RandomNumberGenerator, p: Vector3, yaw: float, W := 8.0, D := 10.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	d.at(p, yaw)
	d.box(Vector3(W, 7.6, D), Vector3(0, 2.8, 0), TUGLA.lerp(Color("c9a184"), 0.45))
	d.solid(Vector3(W, 7.6, D), Vector3(0, 2.8, 0))
	d.cyl(W * 0.2, 5.6, Vector3(0, 1.8, -D * 0.5), TUGLA.lerp(Color("c9a184"), 0.35), Vector3.ZERO, 14)
	d.cyl(W * 0.23, 0.18, Vector3(0, 4.62, -D * 0.5), TAS, Vector3.ZERO, 14)
	d.cyl(W * 0.23, 0.9, Vector3(0, 5.15, -D * 0.5), Color("a8583a"), Vector3.ZERO, 14, 0.05)
	d.at(p + b * Vector3(0, 0, D * 0.5), yaw)
	kilise(d, r, W, 6.6, 1.5, 2.4)
	for s: float in [-1.0, 1.0]:
		d.at(p + b * Vector3(s * W * 0.5, 0, 0), yaw + s * PI * 0.5)
		for y: float in [1.35, 2.75, 4.15, 5.55]:
			kusak(d, r, -D * 0.5 + 0.05, D * 0.5 - 0.05, y, 4)
		for x: float in [-D * 0.26, 0.0, D * 0.26]:
			kemerli(d, r, x, 3.0, 0.62, 1.2)
		d.box(Vector3(D + 0.2, 0.2, 0.36), Vector3(0, 6.5, 0.1), TAS)
	d.at(p, yaw)
	d.prism(Vector3(W + 0.7, 1.25, D + 0.7), Vector3(0, 7.2, 0), Color("a8583a"))
	d.at(p + Vector3(0, 6.7, 0), yaw)
	kubbe(d, r, W * 0.28)
	d.at(Vector3.ZERO)


static func dis(d: Dressing, r: RandomNumberGenerator, x0: float, x1: float, y: float, en_cok: float, kalin: float, renk: Color, is_renk := Color("2a2420"), z := 0.0) -> void:
	var x := x0
	var h := r.randf() * en_cok
	while x < x1 - 0.05:
		var w := minf(r.randf_range(0.26, 0.46), x1 - x)
		h = clampf(h + r.randf_range(-0.42, 0.42) * en_cok, 0.0, en_cok)
		var yy := 0.0
		while yy < h:
			var b := minf(r.randf_range(0.17, 0.24), h - yy + 0.06)
			d.box(Vector3(w - 0.012, b - 0.012, kalin * r.randf_range(0.86, 1.04)), Vector3(x + w * 0.5 + r.randf_range(-0.03, 0.03), y + yy + b * 0.5, z),
				renk.lerp(TUGLA, 0.5 if r.randf() < 0.2 else 0.0).lerp(is_renk, clampf(yy / maxf(en_cok, 0.1) * 0.7 + r.randf() * 0.25, 0.0, 0.85)))
			yy += b
		x += w


## Mermer sütun: kare kaide, simitli taban, hafif şişkin gövde, sepet başlık, abaküs. kirik: başlıksız kütük
static func sutun(parent: Node3D, dip: Vector3, r: float, h: float, kirik := false) -> MeshInstance3D:
	var pr: Array = [[0.0, 1.5], [0.14, 1.5], [0.14, 1.34], [0.2, 1.42], [0.26, 1.34], [0.29, 1.16], [0.34, 1.16], [0.38, 1.24], [0.42, 1.16], [0.45, 1.02]]
	if kirik:
		pr.append_array([[h, 1.0], [h + 0.02, 0.0]])
	else:
		pr.append_array([[h * 0.4, 1.0], [h - 0.62, 0.88], [h - 0.6, 1.0], [h - 0.55, 1.0], [h - 0.53, 0.9], [h - 0.42, 0.98], [h - 0.16, 1.5], [h - 0.14, 1.62], [h, 1.62], [h, 0.0]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for k in pr.size() - 1:
		for i in n:
			var kose := func(kk: int, ii: int) -> Vector3:
				var a := TAU * ii / n
				var yr: float = float(pr[kk][1]) * r
				var y: float = pr[kk][0]
				# kaide ve abaküs kare
				if y <= 0.14 and kk < 2 or (not kirik and kk >= pr.size() - 3 and yr > 0.0):
					var c := maxf(absf(cos(a)), absf(sin(a)))
					return Vector3(cos(a) / c, 0, sin(a) / c) * yr * 0.92 + Vector3(0, y, 0)
				return Vector3(cos(a) * yr, y, sin(a) * yr)
			var p := [kose.call(k, i), kose.call(k + 1, i), kose.call(k + 1, i + 1), kose.call(k, i + 1)]
			for t: Array in [[0, 2, 1], [0, 3, 2]]:      # dışarıdan bakınca saat yönü (tersti: yakın yüz çizilmiyor, içi görünüyordu)
				if t[2] == 1 and (p[1] as Vector3).distance_to(p[2]) < 0.0005:
					continue
				for q: int in t:
					st.add_vertex(p[q])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Props.mat(Color("d8d0c0"), 0.0, false, "marble")
	mi.position = dip
	parent.add_child(mi)
	return mi


static var _is_mat := {}


## Yumuşak kurum lekeleri. tur: "is_yer" (yere yatık, yuvarlak), "is_dil" (pencereden yukarı), "is_ust" (üst kenardan aşağı)
## xf: 1×1 dörtgenin dönüşümü (yüzü +z, ortası kökende); yer için yer_xf kullan
static func is_lekeleri(parent: Node3D, tur: String, xf: Array, koyu := 0.85) -> void:
	if xf.is_empty() or not ResourceLoader.exists("res://assets/textures/desen/%s.png" % tur):
		return
	var key := "%s|%.2f" % [tur, koyu]
	if not _is_mat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/desen/%s.png" % tur)
		m.albedo_color = Color(1, 1, 1, koyu)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_is_mat[key] = m
	var q := QuadMesh.new()
	var mi := Scenery.scatter(parent, q, xf, [], _is_mat[key])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)


static func yer_xf(p: Vector3, cap: float, yaw: float, uzun := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(cap, cap * uzun, 1.0)), p)


## Dökülmüş sıva: kenarı kırık açık harç, altından tuğla sıraları
static func dokuk(d: Dressing, r: RandomNumberGenerator, x: float, y: float, en: float, boy: float, harc := Color("8f8370")) -> void:
	var n := maxi(3, int(boy * 2.0 / 0.075))
	for i in n:
		var v := (i + 0.5) / n * 2.0 - 1.0
		var yari := en * sqrt(1.0 - v * v) * r.randf_range(0.72, 1.08)
		var kay := r.randf_range(-0.05, 0.05)
		d.box(Vector3(yari * 2.0 + 0.05, 0.078, 0.02), Vector3(x + kay, y + v * boy, 0.008), harc.darkened(0.12))
		var bx := -yari + (0.0575 if i % 2 == 0 else 0.0)
		while bx < yari - 0.06:
			var bw := minf(0.225, yari - bx)
			d.box(Vector3(bw - 0.018, 0.056, 0.03), Vector3(x + kay + bx + bw * 0.5, y + v * boy, 0.01), TUGLA.lightened(0.1).darkened(r.randf() * 0.32))
			bx += 0.235


## Sıva çatlağı: y'den aşağı kırıla kırıla inen, incelen çizgi
static func catlak(d: Dressing, r: RandomNumberGenerator, x: float, y: float, boy: float) -> void:
	var a := r.randf_range(-0.4, 0.4)
	var kal := boy
	var i := 0
	while kal > 0.02 and i < 14:
		var l := minf(kal, r.randf_range(0.12, 0.26))
		a = clampf(a + r.randf_range(-0.9, 0.9), -0.95, 0.95)
		var s := Vector3(sin(a), -cos(a), 0) * l
		d.box(Vector3(lerpf(0.006, 0.017, kal / boy), l * 1.08, 0.006), Vector3(x, y, 0.001) + s * 0.5, Color("4d4438"), Vector3(0, 0, rad_to_deg(a)))
		x += s.x
		y += s.y
		kal -= l * 0.8
		i += 1


## Ev kitinin (IstEvler) açıkta kalan yan duvarı dümdüz boştu: kat kirişi ve kiriş başları, kepenkli pencereler, zemin katta
## parmaklıklı ışık deliği, dökülmüş sıva, çatlak. D: duvarın eni, H: saçak, gf: zemin kat; cati: ahşap çıkmalı üst kat (köşe tahtası, hatıl)
static func yan_duvar(d: Dressing, r: RandomNumberGenerator, D: float, H: float, gf: float, agac: Color, kepenk: Color, siva: Color, cati := false) -> void:
	var y2 := D * 0.5
	if H > gf + 0.5:
		d.box(Vector3(D - 0.04, 0.17, 0.08), Vector3(0, gf + 0.02, 0.02), agac)
		for k in int(D / 0.95):
			d.box(Vector3(0.12, 0.13, 0.16), Vector3(-y2 + 0.55 + k * 0.95, gf - 0.13, 0.03), agac.darkened(0.18))
	var kat := maxi(0, roundi((H - gf) / 2.7))
	var n := 2 if D >= 7.5 else 1
	var px: Array = []
	for k in n:
		px.append((k - (n - 1) * 0.5) * D * 0.46 + r.randf_range(-0.3, 0.3))
	for fl in kat:
		var wy := IstEvler.pencere_y(gf, H, fl, true)
		if wy < 0.0:
			continue
		for x: float in px:
			pencere(d, r, x, wy, 0.74, 1.02, agac, kepenk, [26.0, 0.0, 58.0, 12.0][r.randi() % 4], TAS)
			catlak(d, r, x + 0.42 * (1.0 if r.randf() < 0.5 else -1.0), wy - 0.62, r.randf_range(0.4, 0.8))
		var y0 := gf + 0.1 + fl * 2.7
		var y1 := minf(y0 + 2.6, H - 0.12)
		if cati:
			# köşe tahtaları ve ince hatıllar (dikme ve çapraz payanda Orta Avrupa evi gibi duruyordu)
			for x: float in [-y2 + 0.07, y2 - 0.07]:
				d.box(Vector3(0.12, y1 - y0, 0.05), Vector3(x, (y0 + y1) * 0.5, 0.008), agac.darkened(r.randf() * 0.12))
			for y: float in [y0 + 0.36, y1 - 0.2]:
				d.box(Vector3(D - 0.26, 0.09, 0.03), Vector3(0, y, 0.002), agac.lightened(0.08))
		else:
			for k in 2:
				var x := r.randf_range(-y2 + 0.8, y2 - 0.8)
				var bos := true
				for q: float in px:
					bos = bos and absf(q - x) > 1.25
				if bos:
					dokuk(d, r, x, r.randf_range(y0 + 0.5, y1 - 0.5), r.randf_range(0.3, 0.62), r.randf_range(0.2, 0.36), siva)
	# Zemin katta parmaklıklı küçük ışık deliği
	var ix := r.randf_range(-y2 * 0.55, y2 * 0.55)
	pencere(d, r, ix, gf - 0.95, 0.46, 0.5, agac.darkened(0.1), kepenk, -1.0, TAS)
	for k in 3:
		d.box(Vector3(0.022, 0.5, 0.022), Vector3(ix - 0.12 + k * 0.12, gf - 0.95, 0.075), DEMIR)

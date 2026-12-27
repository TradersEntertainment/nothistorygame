extends RefCounted
## Büro minibüsünün kasası: köşeleri yuvarlak tek pürüzsüz yüzey. Modelin kendi gövdesi kaba üçgenlerdendi; ön direkte sac camın içine
## kama gibi giriyor, cam kenarı tırtıklı, ayna düz kutuydu. Ölçü model birimi (ön +x, boy 1); camlar, kapı aralıkları minibus_kasa.gdshader'da.
## class_name YOK: preload ile.

const TEKER := [Vector2(-0.2605, -0.1693), Vector2(0.2555, -0.1693)]
const ALT := -0.150
static var _ag: ArrayMesh


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


## Kasanın işaretli uzaklığı (içerisi eksi)
static func f(x: float, y: float, z: float) -> float:
	var az := absf(z)
	var yan := _smax(az - 0.2180, az + 0.205 * (y - 0.05) - 0.2095, 0.020)
	yan = _smax(yan, az - 0.2180 - 0.30 * (y + 0.105), 0.020)
	var arka := _smax(-x - 0.4835 + 0.12 * z * z, -x - 0.4835 + 0.155 * (y - 0.030) + 0.12 * z * z, 0.03)
	var kabin := _smax(yan, y - 0.2430 + 0.30 * z * z, 0.040)
	kabin = _smax(kabin, arka, 0.034)
	kabin = _smax(kabin, 0.790 * (x + 0.36 * z * z) + 0.612 * y - 0.3330, 0.030)
	var burun := _smax(yan, 0.508 * x + 0.861 * y - 0.2397 + 0.34 * z * z, 0.026)
	var onyuz := x - 0.4740 + 0.62 * z * z + 0.05 * absf(y + 0.05)
	burun = _smax(burun, onyuz, 0.030)
	burun = _smax(burun, y - 0.110, 0.01)
	burun = _smax(burun, arka, 0.02)
	kabin = _smax(kabin, onyuz, 0.030)
	return -_smax(-kabin, -burun, 0.012)


static func _bul(a: Vector3, b: Vector3) -> Vector3:      # a içeride, b dışarıda
	for i in 15:
		var m := (a + b) * 0.5
		if f(m.x, m.y, m.z) < 0.0:
			a = m
		else:
			b = m
	return (a + b) * 0.5


static func _dik(p: Vector3) -> Vector3:
	var e := 0.0008
	var c := f(p.x, p.y, p.z)
	return Vector3(f(p.x + e, p.y, p.z) - c, f(p.x, p.y + e, p.z) - c, f(p.x, p.y, p.z + e) - c).normalized()


## Yüzeydeki yerler: yan sacın z'si (+), burun ve arka yüzün x'i
static func yan_z(x: float, y: float) -> float:
	return _bul(Vector3(x, y, 0.0), Vector3(x, y, 0.3)).z


static func on_x(y: float, z: float) -> float:
	return _bul(Vector3(0.0, y, z), Vector3(0.6, y, z)).x


static func arka_x(y: float, z: float) -> float:
	return _bul(Vector3(0.0, y, z), Vector3(-0.6, y, z)).x


static func ust_y(x: float, z: float) -> float:
	return _bul(Vector3(x, -0.06, z), Vector3(x, 0.4, z)).y


## Yarım kesit (sağ yan, alttan tepeye); x sabit
static func _kesit(x: float) -> Array:
	var o := Vector3(x, -0.060, 0.0)
	var t := _bul(o, Vector3(x, 0.4, 0.0)).y
	var w := 0.212
	var r: Array = []
	var yy := t + 0.060
	for k: float in [-1.0, 0.0, 0.12, 0.25, 0.38, 0.50, 0.62, 0.73, 0.82, 0.88, 0.93, 0.97]:
		var y := lerpf(-0.060, t, k) if k >= 0.0 else ALT
		var h := Vector3(x, y, w)
		r.append(_bul(o, o + (h - o) * 1.8))
	r[0] = Vector3(x, ALT, yan_z(x, ALT))
	for k: float in [1.0, 0.965, 0.93, 0.89, 0.84, 0.77, 0.66, 0.50, 0.33, 0.16, 0.0]:
		var h := Vector3(x, t, w * k)
		r.append(_bul(o, o + (h - o) * (1.8 if yy > 0.1 else 2.6)))
	return r


static func ag() -> ArrayMesh:
	if _ag != null:
		return _ag
	var xs: Array = []
	for i in 9:
		xs.append(-0.462 + 0.0045 * i)
	for i in 14:
		xs.append(-0.405 + 0.043 * i)
	for i in 26:
		xs.append(0.182 + 0.0103 * i)
	var hal: Array = []
	for x: float in xs:
		hal.append(_kesit(x))
	# iki uç: kesit ortaya doğru küçülür, x yüzeyden bulunur
	for uc: int in [0, 1]:
		var ilk: Array = hal[0] if uc == 0 else hal[-1]
		var orta := Vector2(-0.045, 0.0)
		for s: float in [0.985, 0.965, 0.94, 0.91, 0.87, 0.80, 0.68, 0.50, 0.28, 0.0]:
			var r: Array = []
			for p: Vector3 in ilk:
				var q := orta.lerp(Vector2(p.y, p.z), s)
				if is_equal_approx(p.y, ALT):
					q.x = ALT
				r.append(Vector3(arka_x(q.x, q.y) if uc == 0 else on_x(q.x, q.y), q.x, q.y))
			if uc == 0:
				hal.push_front(r)
			else:
				hal.append(r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = (hal[0] as Array).size()
	for s: float in [1.0, -1.0]:
		var bas := 0 if s > 0.0 else hal.size() * n
		for r: Array in hal:
			for p: Vector3 in r:
				var q := Vector3(p.x, p.y, p.z * s)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2.ZERO)
				st.set_normal(_dik(q))
				st.add_vertex(q)
		for i in hal.size() - 1:
			for j in n - 1:
				var a := bas + i * n + j
				var d := [a, a + 1, a + n + 1, a, a + n + 1, a + n]
				if s < 0.0:
					d.reverse()
				for q: int in d:
					st.add_index(q)
	# ayna camları: gövdesinin arkaya bakan yüzünde (parça minibus_parca'da); uv -1..1
	var bs := 2 * hal.size() * n
	for s: float in [1.0, -1.0]:
		var m := ayna_yeri(s)
		for k: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
			st.set_color(Color(0.2, 0, 0))
			st.set_uv(Vector2(k[0], k[1]))
			st.set_normal(Vector3(-1.0, 0.02, -s * 0.16).normalized())
			st.add_vertex(m + Vector3(-0.0094, float(k[1]) * 0.0245, float(k[0]) * 0.0185))
		for q: int in [0, 2, 1, 0, 3, 2]:
			st.add_index(bs + q)
		bs += 4
	_ag = st.commit()
	return _ag


## Yan aynanın gövde ortası
static func ayna_yeri(s: float) -> Vector3:
	return Vector3(0.330, 0.092, s * (yan_z(0.318, 0.070) + 0.034))

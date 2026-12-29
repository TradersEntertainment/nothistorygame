class_name Efekt
extends Node3D
## EFEKT HAVUZU: duman, toz, alev, kırıntı, patlama ışığı, sarsıntı, ağır çekim, ekran kenarı. Bütün pufların toplamı TEK çizim, alevler
## tek, kırıntılar tek; hepsi baştan kurulur (oyun sırasında yeni malzeme derlenmez, donma olmaz).
## Yeni etki = var olan puf()/alev()/kirik() çağrılarının yeni bir dizilişi; yeni malzeme değil.

const PUF_N := 84
const ALEV_N := 10
const KIRIK_N := 60
const YAG_N := 12
const TOZ := Color(1.0, 0.92, 0.79)
const DUMAN := Color(1.0, 0.98, 0.95)
const KIR := Color(0.60, 0.50, 0.39)

var kenar_renk := Color.WHITE
var kenar := 0.0                     # 0..1 ekran kenarı (Gosterge çizer)
var sars := 0.0                      # birikmiş sarsıntı 0..1 (Oyuncu okur)
var fov_ek := 0.0
var yogunluk := 1.0                  # kalite: puf sayısı katı
var saha: Saha
var _puf: Array = []
var _alev: Array = []
var _kirik: Array = []
var _pm: MultiMesh
var _am: MultiMesh
var _km: MultiMesh
var _isik_t := 9.0
var _isik_sn := 1.0
var _isik_guc := 0.0
var _yag: MultiMeshInstance3D
var _akit_t := 0.0
var _kenar_hiz := 0.0
var _fov_hiz := 0.0
var _yavas_bit := 0
var _yavas := 1.0
var _bos_p := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func kur(s: Saha) -> void:
	saha = s
	_pm = _havuz(PUF_N, "res://golge/puf.gdshader", "res://doku/duman.png")
	_am = _havuz(ALEV_N, "res://golge/alev.gdshader", "res://doku/alev.png")
	var o := Orgu.new()
	var r := RandomNumberGenerator.new()
	r.seed = 4
	o.kaya(Vector3.ZERO, 1.0, r, Orgu.ton(1.0), Rect2(0.03, 0.55, 0.18, 0.065))
	_km = MultiMesh.new()
	_km.transform_format = MultiMesh.TRANSFORM_3D
	_km.use_colors = true
	_km.mesh = o.ag(Malzeme.dunya("res://doku/moloz.jpg", Color(1.1, 1.03, 0.9), 2.0, 0.6))
	_km.instance_count = KIRIK_N
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _km
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	_bos_p.resize(PUF_N * 20)
	_yag = MultiMeshInstance3D.new()
	_yag.multimesh = MultiMesh.new()
	_yag.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var kr := CylinderMesh.new()
	kr.top_radius = 1.0
	kr.bottom_radius = 1.0
	kr.height = 1.0
	kr.radial_segments = 8
	kr.rings = 1
	kr.material = Malzeme.duz(Color(0.86, 0.60, 0.14))
	_yag.multimesh.mesh = kr
	_yag.multimesh.instance_count = YAG_N
	_yag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yag.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	_yag.visible = false
	add_child(_yag)
	_yaz()


func _havuz(n: int, kod: String, doku: String) -> MultiMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = load(kod)
	m.set_shader_parameter("doku", load(doku))
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	return mm


# ------------------------------------------------------------------ parçalar
## b0→b1: başta ve sonda boy (m); isi: 0 soğuk … 1,5 ak kor; bek: gecikme (sn)
func puf(p: Vector3, h: Vector3, b0: float, b1: float, omur: float, renk: Color, alfa := 0.8, isi := 0.0, bek := 0.0, surt := 2.2, yuk := 0.5) -> void:
	if _puf.size() >= PUF_N:
		_puf.pop_front()
	_puf.append([p, h, b0, b1, omur, 0.0, renk, alfa, isi, bek, surt, yuk, _rng.randf() * TAU, _rng.randf_range(-0.35, 0.35), _rng.randi() % 4])


func alev(p: Vector3, boy: float, sn: float, h := Vector3.ZERO, bek := 0.0, bas := 6.0, son := 46.0) -> void:
	if _alev.size() >= ALEV_N:
		_alev.pop_front()
	_alev.append([p, h, boy, sn, 0.0, bek, bas, son, _rng.randf() * TAU])


func kirik(p: Vector3, h: Vector3, boy: float, renk: Color, omur := 1.6) -> void:
	if _kirik.size() >= KIRIK_N:
		_kirik.pop_front()
	_kirik.append([p, h, boy, renk, omur, Basis.from_euler(Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU), Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(4.0, 12.0)])


## Patlama ışığı: ayrı lamba değil, ortam ışığının bir an sıcak parlaması. Ayrı lamba her malzemeyi ikinci kez derletir (ölçüldü: +1,9 sn yükleme)
## ve her kareyi pahalandırır; gündüz sahnesinde fark görülmez.
func isik(guc: float, sn: float) -> void:
	_isik_guc = guc
	_isik_sn = sn
	_isik_t = 0.0


func sarsinti(x: float) -> void:
	sars = clampf(sars + x, 0.0, 1.0)


func fov(derece: float, sn := 0.35) -> void:
	fov_ek = -derece
	_fov_hiz = derece / sn


func kenar_vur(renk: Color, guc: float, sn: float) -> void:
	kenar_renk = renk
	kenar = guc
	_kenar_hiz = guc / sn


## Ağır çekim: gerçek saniyeyle
func yavas(oran: float, sn: float) -> void:
	_yavas = oran
	_yavas_bit = Time.get_ticks_msec() + int(sn * 1000.0)


func yavas_bitir() -> void:
	_yavas_bit = 0


# ------------------------------------------------------------------ dizilişler
func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _say(n: int) -> int:
	return maxi(1, int(round(n * yogunluk)))


## Büyük topun ateşi. x: namlu ağzı (−z ileri), g: güç 0,5..1
func top_ates(x: Transform3D, g: float) -> void:
	var ileri := -x.basis.z.normalized()
	var yan := x.basis.x.normalized()
	var p := x.origin
	alev(p + ileri * 3.6 * g, 15.0 * g, 0.50, ileri * 16.0)
	alev(p + ileri * 8.0 * g + Vector3(0, 0.6, 0), 12.0 * g, 0.42, ileri * 24.0, 0.03)
	alev(p + ileri * 0.9, 9.0 * g, 0.34, ileri * 5.0)
	alev(p + ileri * 1.5 + yan * 1.8, 6.5 * g, 0.36, (ileri + yan) * 7.0, 0.02)
	alev(p + ileri * 1.5 - yan * 1.8, 6.5 * g, 0.36, (ileri - yan) * 7.0, 0.02)
	isik(1.5 * g, 0.42)
	for i in _say(13):      # ileri fışkıran koyu gövde
		var k := i / 13.0
		puf(p + ileri * (0.6 + k * 5.0) + Vector3(_r(-0.4, 0.4), _r(-0.3, 0.5), 0), ileri * _r(9.0, 26.0) * g + yan * _r(-3.0, 3.0) + Vector3(0, _r(0.0, 2.6), 0), _r(1.8, 2.8), _r(7.5, 12.0) * g, _r(5.0, 9.0), DUMAN * _r(0.80, 0.98), 0.80, _r(0.7, 1.4), k * 0.05, _r(2.0, 2.9), 0.55)
	for i in _say(8):      # namlunun iki yanına açılan halka
		var a := i / 8.0 * TAU
		var d := yan * cos(a) + Vector3(0, sin(a), 0)
		puf(p + d * 1.1, d * _r(6.0, 10.0) * g + ileri * 3.0, 1.1, _r(4.0, 6.0), _r(2.6, 4.2), DUMAN * 0.9, 0.62, 0.5, 0.0, 3.2, 0.5)
	for i in _say(12):      # yerden kalkan toz
		var a := _r(0.0, TAU)
		var q := Vector3(cos(a), 0, sin(a))
		puf(Vector3(p.x, p.y - 1.4, p.z) + q * _r(1.0, 3.0), q * _r(4.0, 9.0) + Vector3(0, _r(0.3, 1.2), 0), 0.9, _r(3.2, 5.4), _r(2.2, 3.8), KIR * _r(0.95, 1.25), 0.5, 0.0, _r(0.02, 0.14), 2.4, 0.25)
	for i in 10:
		kirik(Vector3(p.x, p.y - 1.4, p.z) + Vector3(_r(-2, 2), 0.1, _r(-2, 2)), Vector3(_r(-4, 4), _r(3, 7), _r(-4, 4)), _r(0.04, 0.12), Color(0.6, 0.5, 0.4))
	sarsinti(0.9)
	fov(5.0)
	kenar_vur(Color("fff0c8"), 0.55, 0.35)


## Atıştan sonra bataryanın üstünde asılı kalan barut dumanı (gülle kamerasından dönüşte). x: namlu ağzı
func duman_kalinti(x: Transform3D) -> void:
	var ileri := -x.basis.z.normalized()
	var yan := x.basis.x.normalized()
	for i in _say(9):
		puf(x.origin + ileri * _r(2.5, 9.0) + yan * _r(-7.0, 7.0) + Vector3(0, _r(-0.4, 3.4), 0), yan * _r(0.5, 1.1) + Vector3(0, _r(0.1, 0.4), 0), _r(4.0, 6.0), _r(8.0, 11.0), _r(7.0, 11.0), DUMAN * _r(0.82, 0.96), 0.50, 0.0, 0.0, 0.15, 0.03)


## Uzaktaki topun ateşi: bir parıltı, bir öbek duman (görüntü: kuşatma yalnız bizim toptan ibaret değil)
func uzak_top(p: Vector3, ileri: Vector3) -> void:
	puf(p, ileri * 4.0, 1.6, 3.4, 0.45, Color.WHITE, 1.0, 1.5)
	for i in _say(5):
		puf(p + ileri * (0.6 + i * 0.7), ileri * _r(4.0, 11.0) + Vector3(_r(-0.8, 0.8), _r(0.2, 1.2), 0), 1.2, _r(4.5, 7.0), _r(5.0, 8.0), DUMAN * _r(0.85, 0.98), 0.62, 0.5, i * 0.04, 2.2, 0.35)


## Uzakta sura vuran gülle: yalnız toz
func uzak_vurus(p: Vector3) -> void:
	for i in _say(4):
		puf(p + Vector3(_r(-0.8, 0.8), _r(-0.8, 0.8), 0.6), Vector3(_r(-2.5, 2.5), _r(0.0, 2.4), _r(2.0, 5.0)), 1.0, _r(4.0, 6.5), _r(4.0, 6.0), TOZ * _r(0.80, 0.95), 0.66, 0.0, i * 0.05, 1.9, -0.05)


## Güllenin sura vuruşu
func sur_vur(p: Vector3, g: float) -> void:
	alev(p + Vector3(0, 0, 1.2), 7.5 * g, 0.26, Vector3(0, 0, 5), 0.0, 2.0, 30.0)
	isik(0.6 * g, 0.22)
	for i in _say(9):      # öne fışkıran tozun çekirdeği
		var d := Vector3(_r(-0.8, 0.8), _r(-0.35, 0.95), _r(0.5, 1.2)).normalized()
		puf(p + d * 0.8, d * _r(9.0, 20.0) * g, _r(1.2, 2.0), _r(6.0, 9.5) * g, _r(2.6, 4.2), TOZ * _r(0.85, 1.0), 0.88, 0.0, 0.0, _r(2.6, 3.6), 0.4)
	for i in _say(14):      # yüz boyunca yayılan perde
		var a := i / 14.0 * TAU
		var d := Vector3(cos(a) * 1.15, sin(a) * 0.85, 0.25)
		puf(p + d * 1.2, d * _r(4.0, 9.0) * g + Vector3(0, 0, _r(0.5, 2.5)), _r(1.6, 2.6), _r(7.0, 11.0) * g, _r(4.0, 6.5), TOZ * _r(0.80, 0.98), 0.72, 0.0, _r(0.0, 0.12), 2.1, 0.25)
	for i in 34:
		var d := Vector3(_r(-0.9, 0.9), _r(-0.3, 1.0), _r(0.5, 1.4)).normalized()
		kirik(p + d * 0.4, d * _r(8.0, 24.0) * g, _r(0.08, 0.34), Color.WHITE * _r(0.8, 1.15), 2.2)
	sarsinti(0.75)


## Çöken duvarın dibinden kabaran toz (yarıçap r)
func cokme_tozu(p: Vector3, r: float, g: float) -> void:
	for i in _say(int(9 + 7 * g)):
		var d := Vector3(_r(-1, 1), 0, _r(0.15, 1.0))
		puf(p + Vector3(d.x * r * 0.7, _r(0.2, 1.4), d.z * 2.0), d * _r(2.0, 5.5) + Vector3(0, _r(0.4, 2.2) * g, 0), _r(2.0, 3.2), _r(7.0, 12.0), _r(5.0, 8.0), TOZ * _r(0.78, 0.95), 0.72, 0.0, _r(0.0, 0.7), 1.5, 0.35)


## Toprağa düşen gülle
func yer_vur(p: Vector3, g := 1.0) -> void:
	for i in _say(8):
		puf(p + Vector3(_r(-0.4, 0.4), 0.3, _r(-0.4, 0.4)), Vector3(_r(-1.6, 1.6), _r(6.0, 13.0), _r(-1.6, 1.6)) * g, _r(0.6, 1.1), _r(2.6, 4.4) * g, _r(1.5, 2.6), KIR * _r(0.8, 1.05), 0.8, 0.0, 0.0, 2.6, -1.0)
	for i in _say(7):      # sütunun gövdesi: yerden kopuk bir top gibi durmasın
		puf(p + Vector3(_r(-0.3, 0.3), 0.2, _r(-0.3, 0.3)), Vector3(_r(-0.9, 0.9), i * 1.15 + 0.6, _r(-0.9, 0.9)) * g, _r(0.9, 1.3), _r(2.4, 3.6) * g, _r(1.7, 2.7), KIR * _r(0.78, 1.0), 0.78, 0.0, 0.0, 2.6, -0.6)
	for i in _say(8):
		var a := i / 8.0 * TAU
		puf(p + Vector3(cos(a), 0.2, sin(a)) * 0.6, Vector3(cos(a), 0.12, sin(a)) * _r(4.0, 7.5) * g, 0.8, _r(2.8, 4.2) * g, _r(1.6, 2.8), KIR * _r(1.0, 1.25), 0.55, 0.0, 0.0, 2.6, 0.2)
	for i in 22:
		kirik(p + Vector3(0, 0.2, 0), Vector3(_r(-5, 5), _r(5, 13), _r(-5, 5)) * g, _r(0.06, 0.26), Color(0.55, 0.42, 0.30) * _r(0.8, 1.2), 2.0)
	sarsinti(0.45 * g)


func buhar(p: Vector3, boy := 1.0) -> void:
	puf(p, Vector3(_r(-0.5, 0.5), _r(1.2, 2.2), _r(-0.5, 0.5)), 0.35 * boy, _r(1.5, 2.4) * boy, _r(1.3, 2.1), Color(1.15, 1.15, 1.18), 0.34, 0.0, 0.0, 1.0, 0.9)


func toz(p: Vector3, boy := 1.0) -> void:
	for i in 4:
		puf(p + Vector3(_r(-0.2, 0.2), 0.0, _r(-0.2, 0.2)) * boy, Vector3(_r(-1, 1), _r(0.2, 1.0), _r(-1, 1)) * boy, 0.25 * boy, _r(0.9, 1.5) * boy, _r(0.8, 1.4), KIR * 1.15, 0.45, 0.0, 0.0, 2.4, 0.2)


func iz(p: Vector3, h: Vector3) -> void:
	puf(p, h * 0.03 + Vector3(_r(-0.3, 0.3), _r(-0.1, 0.4), 0), 0.55, 2.1, 1.1, DUMAN * 0.95, 0.42, 0.0, 0.0, 1.0, 0.3)


## Dökülen yağ: a'dan b'ye inen parlak ip (tek çizim). Her kare çağrılır; çağrılmayınca kendiliğinden kesilir
func akit(a: Vector3, b: Vector3) -> void:
	_akit_t = 0.06
	_yag.visible = true
	var on := a
	var t := Time.get_ticks_msec() * 0.001
	for i in YAG_N:
		var u := (i + 1) / float(YAG_N)
		var p := Vector3(lerpf(a.x, b.x, u), lerpf(a.y, b.y, u * u), lerpf(a.z, b.z, u))      # önce ileri, sonra aşağı
		p.x += sin(t * 17.0 + u * 9.0) * 0.006
		var d := p - on
		var y := d.normalized() if d.length() > 0.001 else Vector3.DOWN
		var yn := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).normalized()
		var r := lerpf(0.026, 0.013, u) * (1.0 + 0.10 * sin(t * 31.0 - u * 14.0))
		_yag.multimesh.set_instance_transform(i, Transform3D(Basis(yn * r, y * d.length() * 1.12, yn.cross(y) * r), (on + p) * 0.5))
		on = p


func kivilcim(p: Vector3, n := 3) -> void:
	for i in n:
		puf(p, Vector3(_r(-1.4, 1.4), _r(0.8, 2.6), _r(-0.6, 1.6)), 0.055, 0.02, _r(0.2, 0.45), Color(2.4, 0.95, 0.20), 1.0, 1.0, 0.0, 0.5, -3.0)


func dinle() -> int:
	return _puf.size() + _alev.size() + _kirik.size()


func temizle() -> void:
	_puf.clear()
	_alev.clear()
	_kirik.clear()
	sars = 0.0
	kenar = 0.0
	fov_ek = 0.0
	_isik_t = 9.0
	_isigi_yaz()
	_yaz()


func _isigi_yaz() -> void:
	var k := maxf(0.0, 1.0 - _isik_t / _isik_sn)
	saha.parla(_isik_guc * k * k)


# ------------------------------------------------------------------ sürüş
func _process(dt: float) -> void:
	var an := Time.get_ticks_msec()
	var olc := _yavas if an < _yavas_bit else 1.0
	Engine.time_scale = move_toward(Engine.time_scale, olc, 0.02 + dt / maxf(Engine.time_scale, 0.05) * 4.0)
	var gdt := dt / maxf(Engine.time_scale, 0.05)
	sars = maxf(0.0, sars - gdt * 0.85)
	kenar = maxf(0.0, kenar - _kenar_hiz * gdt)
	fov_ek = minf(0.0, fov_ek + _fov_hiz * gdt)
	_akit_t -= dt
	if _akit_t <= 0.0:
		_yag.visible = false
	if _isik_t < _isik_sn:
		_isik_t += dt
		_isigi_yaz()
	for i in range(_puf.size() - 1, -1, -1):
		var q: Array = _puf[i]
		if q[9] > 0.0:
			q[9] -= dt
			continue
		q[5] += dt
		if q[5] >= q[4]:
			_puf.remove_at(i)
			continue
		var h: Vector3 = q[1]
		h *= exp(-q[10] * dt)
		h.y += q[11] * dt
		q[1] = h
		q[0] += h * dt
		q[12] += q[13] * dt
	for i in range(_alev.size() - 1, -1, -1):
		var q: Array = _alev[i]
		if q[5] > 0.0:
			q[5] -= dt
			continue
		q[4] += dt
		q[0] += q[1] * dt
		q[1] *= exp(-4.0 * dt)
		if q[4] >= q[3]:
			_alev.remove_at(i)
	for i in range(_kirik.size() - 1, -1, -1):
		var q: Array = _kirik[i]
		q[4] -= dt
		q[1].y -= 11.0 * dt
		q[0] += q[1] * dt
		q[5] = Basis(q[6], q[7] * dt) * (q[5] as Basis)
		if q[4] <= 0.0:
			_kirik.remove_at(i)
	_yaz()


var _son := [-1, -1, -1]

func _yaz() -> void:
	# puf: arkadan öne sıralı (saydam üst üste doğru görünsün)
	if _puf.size() > 0 or _son[0] != 0:
		var kam := get_viewport().get_camera_3d() if is_inside_tree() else null
		var kp := kam.global_position if kam else Vector3.ZERO
		var sira: Array = []
		for q: Array in _puf:
			if q[9] <= 0.0:
				sira.append([kp.distance_squared_to(q[0]), q])
		sira.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var t := _bos_p.duplicate()
		for i in sira.size():
			var q: Array = sira[i][1]
			var u: float = q[5] / q[4]
			var b := lerpf(q[2], q[3], 1.0 - pow(1.0 - u, 2.4))
			var o := i * 20
			t[o] = b
			t[o + 5] = b
			t[o + 10] = b
			t[o + 2] = saha.zemin_y(q[0].x, q[0].z)      # puf.gdshader: toprağa değen puf dibinden erir, düz kesilmez
			t[o + 3] = q[0].x
			t[o + 7] = q[0].y
			t[o + 11] = q[0].z
			var r: Color = q[6]
			t[o + 12] = r.r
			t[o + 13] = r.g
			t[o + 14] = r.b
			t[o + 15] = q[7] * smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.35, 1.0, u))
			t[o + 16] = q[12]
			t[o + 17] = q[14]
			t[o + 18] = u * 0.55
			t[o + 19] = q[8] * maxf(0.0, 1.0 - u * 7.0)
		_pm.buffer = t
		_pm.visible_instance_count = sira.size()
		_son[0] = sira.size()
	if _alev.size() > 0 or _son[1] != 0:
		var n := 0
		for q: Array in _alev:
			if q[5] > 0.0:
				continue
			var u: float = q[4] / q[3]
			_am.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * q[2] * (0.55 + 0.6 * sqrt(u))), q[0]))
			_am.set_instance_custom_data(n, Color(lerpf(q[6], q[7], u), q[8], 1.0 - smoothstep(0.7, 1.0, u), saha.zemin_y(q[0].x, q[0].z)))
			n += 1
		_am.visible_instance_count = n
		_son[1] = n
	if _kirik.size() > 0 or _son[2] != 0:
		for i in _kirik.size():
			var q: Array = _kirik[i]
			_km.set_instance_transform(i, Transform3D((q[5] as Basis).scaled(Vector3.ONE * q[2]), q[0]))
			_km.set_instance_color(i, q[3])
		_km.visible_instance_count = _kirik.size()
		_son[2] = _kirik.size()

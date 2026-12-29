class_name OkYagmuru
extends Node3D
## OK YAĞMURU: havada uçan ve yere, taşa saplanan oklar; bir kısmının ucu yanar. Hepsi tek çizim (alevleri Levha'da). Her okun yolu zamanın
## işlevidir: yer = p0 + v·t + ½g·t². at(p0, hedef, sure, yanan) bir ok yollar; yağdır(...) bir salvo. Oyuncunun yanından geçen vızlar.
##   var o := OkYagmuru.new();  add_child(o);  o.kur(saha)
##   o.yagdir(nereden: AABB, nereye: AABB, sayi, yayilma_sn, ucus_sn, yanan_payi)

const G := Vector3(0, -9.8, 0)
const BOY := 0.82
const EN_COK := 90
const KALIR := 14.0            # saplı kaldığı süre

var saha: Saha
var dinleyen := Callable()     # → Vector3: oyuncunun başı (vızıltı ve yakına düşen ok için)
signal yakina(yer: Vector3)    # oyuncunun 2,2 m yakınına saplandı
var _l: Array = []             # [p0, v, t, sure, yanan, evre, vızladı, saplanma dönüşümü]
var _mm: MultiMesh
var _ses_t := 0.0
var t_olc := 1.0               # donan karede 0


## Ok ağı: ucu −z'de (0,0,0), gövde +z'ye uzanır
static func ag() -> ArrayMesh:
	var o := Orgu.new()
	o.olcek = 0.5
	var ah := Orgu.ton(0.95, 0.08)
	o.kutu(Vector3(0, 0, BOY * 0.5 + 0.03), Vector3(0.013, 0.013, BOY - 0.06), ah, 15)
	o.kutu(Vector3(0, 0, 0.04), Vector3(0.026, 0.012, 0.075), Orgu.ton(0.42), 63)
	for i in 3:      # tüyler
		var b := Basis(Vector3.BACK, i * TAU / 3.0)
		var a := b * Vector3(0, 0.005, 0)
		var y := b * Vector3(0, 0.036, 0)
		for ters: bool in [false, true]:
			o.dort(a + Vector3(0, 0, BOY - 0.17), a + Vector3(0, 0, BOY - 0.02), y + Vector3(0, 0, BOY - 0.01), y + Vector3(0, 0, BOY - 0.12), Orgu.ton(1.15 if i else 0.75), Color(-1, 0, 0), ters)
	return o.ag(Malzeme.dunya("res://doku/tahta.jpg", Color.WHITE, 2.0))


func kur(s: Saha) -> void:
	saha = s
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = ag()
	_mm.instance_count = EN_COK
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	Levha.al().ciz["ok"] = _ciz


func _exit_tree() -> void:
	if is_instance_valid(Levha.o):
		Levha.o.ciz.erase("ok")


func at(p0: Vector3, hedef: Vector3, sure: float, yanan := false, bek := 0.0) -> void:
	if _l.size() >= EN_COK:
		_l.pop_front()
	_l.append([p0, (hedef - p0 - G * sure * sure * 0.5) / sure, -bek, sure, yanan, randf(), false, null])


func yagdir(a: AABB, b: AABB, n: int, yay: float, sure: float, yanan := 0.35) -> void:
	for i in n:
		var h := b.position + b.size * Vector3(randf(), randf(), randf())
		if b.size.y == 0.0:
			h.y = saha.zemin_y(h.x, h.z)
		at(a.position + a.size * Vector3(randf(), randf(), randf()), h, sure * randf_range(0.88, 1.12), randf() < yanan, randf() * yay)


func temizle() -> void:
	_l.clear()
	_mm.visible_instance_count = 0


## Uçuş yönüne bakan duruş (ucu yer)
static func durus(yer: Vector3, v: Vector3) -> Transform3D:
	var y := v.normalized()
	return Transform3D(Basis.looking_at(y, Vector3.UP if absf(y.y) < 0.98 else Vector3.RIGHT), yer)


func _process(dt: float) -> void:
	_ses_t -= dt
	dt *= t_olc
	var o: Vector3 = dinleyen.call() if dinleyen.is_valid() else Vector3.INF
	var n := 0
	for i in range(_l.size() - 1, -1, -1):
		var q: Array = _l[i]
		q[2] += dt
		var t: float = q[2]
		if t < 0.0:
			continue
		if t > float(q[3]) + KALIR:
			_l.remove_at(i)
			continue
		var x: Transform3D
		if t < float(q[3]):
			var p: Vector3 = q[0] + q[1] * t + G * t * t * 0.5
			x = durus(p, q[1] + G * t)
			if not q[6] and o != Vector3.INF and p.distance_squared_to(o) < 30.0:
				q[6] = true
				if _ses_t <= 0.0:
					_ses_t = 0.09
					Demo.o.ses.cal("ok_gec", -7.0, randf_range(0.95, 1.1), p)
		else:
			if q[7] == null:
				var s: float = q[3]
				var v: Vector3 = q[1] + G * s
				q[7] = durus(q[0] + q[1] * s + G * s * s * 0.5 + v.normalized() * 0.10, v + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 1.6)
				var u: float = (q[7] as Transform3D).origin.distance_to(o) if o != Vector3.INF else 99.0
				if u < 16.0 and _ses_t <= 0.0:
					_ses_t = 0.06
					Demo.o.ses.cal("ok_yer", -9.0, randf_range(0.9, 1.1), (q[7] as Transform3D).origin)
				if u < 2.2 + 1.6:
					yakina.emit((q[7] as Transform3D).origin)
			x = q[7]
		_mm.set_instance_transform(n, x)
		n += 1
	_mm.visible_instance_count = n


func _ciz(l: Levha) -> void:
	for q: Array in _l:
		var t: float = q[2]
		if t < 0.0 or not q[4]:
			continue
		if t < float(q[3]):
			var p: Vector3 = q[0] + q[1] * t + G * t * t * 0.5
			var v: Vector3 = q[1] + G * t
			l.ekle(Levha.IZ, p, 0.13, minf(v.length() * 0.055, t * v.length()), Color(1.0, 0.33, 0.06, 0.0), 1.15, 0.0, v.normalized())
			l.ekle(Levha.HALE, p, 0.85, 0.85, Color(1.0, 0.36, 0.08, 0.0), 0.75)
		else:
			var x := (q[7] as Transform3D).origin - (q[7] as Transform3D).basis.z * -0.16
			var k := clampf((float(q[3]) + KALIR - t) * 0.5, 0.0, 1.0)
			l.ekle(Levha.HALE, x, 0.9, 0.9, Color(1.0, 0.32, 0.06, 0.0), 0.42 * k, 0.0, Vector3.UP, 0.16)
			l.ekle(Levha.ALEV, x - Vector3(0, 0.05, 0), 0.17 * k, 0.32 * k, Color.WHITE, 1.0, q[5])

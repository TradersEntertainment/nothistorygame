class_name OkAtimi
extends Node3D
## OKLAR VE TAŞLAR: havada uçan küçük şeyler. Hepsi tek çizim (ortak "dunya" malzemesi), yeni gölgelendirici istemez.
##   ok.at(nereden, nereye)              eğik atış; düştüğü yerde saplanır, birkaç saniye kalır
##   ok.at(a, b, {"tur": "tas"})         taş: döner, yere vurunca toz çıkarır, kalmaz
##   ok.yagmur(a, b, 12, 6.0)            a çevresindeki kalabalıktan b çevresine bir salvo (dağılım m)
## signal dustu(yer, tur)

const N := 64
const G := 9.8

signal dustu(yer: Vector3, tur: String)
var saha: Saha
var efekt: Efekt
var _mm := MultiMesh.new()
var _mi: MultiMeshInstance3D
var _isin := 20      # perde arkasında bir kez çizilsin
var _l: Array = []      # [yer, hız, boy, kalan sn, saplandı, tur, bek]
var _r := RandomNumberGenerator.new()


func kur(s: Saha, e: Efekt) -> void:
	saha = s
	efekt = e
	_r.seed = 11
	var o := Orgu.new()
	# Ok: 0,8 m gövde, ucunda demir, dibinde tüy (−z ileri). Köşe rengi 0,5 = dokunun kendisi
	o.kutu(Vector3.ZERO, Vector3(0.016, 0.016, 0.78), Color(0.62, 0.48, 0.32))
	o.kutu(Vector3(0, 0, -0.41), Vector3(0.026, 0.012, 0.07), Color(0.42, 0.43, 0.46))
	o.kutu(Vector3(0, 0, 0.33), Vector3(0.075, 0.006, 0.13), Color(0.85, 0.82, 0.76))
	o.kutu(Vector3(0, 0, 0.33), Vector3(0.006, 0.075, 0.13), Color(0.85, 0.82, 0.76))
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = o.ag(Malzeme.dunya("res://doku/moloz.jpg", Color(1.1, 1.03, 0.9), 2.0, 0.6))
	_mm.instance_count = N
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	_mi = mi


func at(a: Vector3, b: Vector3, k := {}) -> void:
	if _l.size() >= N:
		_l.pop_front()
	var d := b - a
	var yat := Vector2(d.x, d.z).length()
	var t := maxf(0.35, yat / float(k.get("hiz", 38.0 if k.get("tur", "ok") == "ok" else 11.0)))
	_l.append([a, Vector3(d.x / t, d.y / t + 0.5 * G * t, d.z / t), float(k.get("boy", 1.0)), t, false, str(k.get("tur", "ok")), float(k.get("bek", 0.0))])


func yagmur(a: Vector3, b: Vector3, n: int, dag := 5.0, yay := 8.0) -> void:
	for i in n:
		var p := a + Vector3(_r.randf_range(-yay, yay), 0.0, _r.randf_range(-1.0, 1.0))
		var q := b + Vector3(_r.randf_range(-dag, dag), 0.0, _r.randf_range(-dag, dag) * 0.6)
		q.y = saha.zemin_y(q.x, q.z)
		at(p, q, {"bek": _r.randf_range(0.0, 0.7), "hiz": _r.randf_range(34.0, 44.0), "boy": 1.25})


func _process(dt: float) -> void:
	if _isin > 0:
		_isin -= 1
		_mi.visible = true
		return
	if _l.is_empty() and not _mi.visible:
		return
	var j := 0
	for i in range(_l.size() - 1, -1, -1):
		var q: Array = _l[i]
		if q[6] > 0.0:
			q[6] -= dt
			continue
		q[3] -= dt
		if not q[4]:
			q[1].y -= G * dt
			q[0] += q[1] * dt
			if q[3] <= 0.0:
				dustu.emit(q[0], q[5])
				if q[5] == "ok":
					q[4] = true
					q[3] = 6.0
				else:
					efekt.toz(q[0], 0.5)
					_l.remove_at(i)
					continue
		elif q[3] <= 0.0:
			_l.remove_at(i)
			continue
		var v: Vector3 = q[1].normalized()
		var x := Basis.looking_at(v, Vector3.UP if absf(v.y) < 0.98 else Vector3.RIGHT)
		if q[5] == "tas":
			x = Basis.from_euler(Vector3(q[3] * 7.0, q[3] * 3.0, 0)) * Basis.from_scale(Vector3(7.0, 6.0, 0.16))
		_mm.set_instance_transform(j, Transform3D(x * Basis.from_scale(Vector3.ONE * q[2]), q[0]))
		_mm.set_instance_color(j, Color.WHITE)
		j += 1
	_mm.visible_instance_count = j
	_mi.visible = j > 0      # bu çizici boş MultiMesh'i de bir kez çizer

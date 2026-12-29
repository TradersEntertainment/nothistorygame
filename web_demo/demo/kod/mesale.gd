class_name Mesale
extends Node3D
## MEŞALE VE ATEŞ: direkli meşale, yerde yanan odun öbeği, duvar üstündeki demir çanak. Direkler tek ağ, alevler Levha'da tek çizim,
## ışıkları NoktaIsik'ten (motorun lambası yok). Tanımdan kurulur: {"tur": "direk"|"odun"|"canak", "yer": [x,z] ya da [x,y,z], "guc", "menzil"}
## {"tur": "uzak", "alan": [x0, z0, x1, z1], "sayi": n, "boy": m}: ufuktaki ordugâh ateşleri; yalnız alev ve hale, ışığı ve ağı yok
##   var m := Mesale.new();  add_child(m);  m.kur(liste, saha)  ·  m.gor(true)  ·  m.ek = func() -> Array[Vector3]  (elde taşınan meşalelerin ucu)

const RENK := Color(1.0, 0.60, 0.26)

var saha: Saha
var ek := Callable()               # gezen meşaleler (koşucuların elindekiler)
var _l: Array = []                 # [yer, en, boy, evre, güç, menzil, hale, halenin yerden yüksekliği]
var _duman := 0.0


func kur(liste: Array, s: Saha) -> void:
	saha = s
	var o := Orgu.new()
	o.olcek = 0.9
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for q: Dictionary in liste:
		if q["tur"] == "uzak":
			var al: Array = q["alan"]
			for i in int(q["sayi"]):
				var x := lerpf(al[0], al[2], (i + r.randf()) / float(q["sayi"]))
				var z := lerpf(al[1], al[3], r.randf())
				var b: float = float(q.get("boy", 1.6)) * r.randf_range(0.7, 1.25)
				_l.append([Vector3(x, saha.zemin_y(x, z), z), b * 0.7, b, r.randf(), 0.0, 0.0, q.get("hale", 3.2)])
			continue
		var y: Array = q["yer"]
		var p := Vector3(y[0], saha.zemin_y(y[0], y[1]), y[1]) if y.size() == 2 else Tanim.v3(y)
		match String(q["tur"]):
			"direk":
				var b: float = q.get("boy", 2.0)
				o.kutu(p + Vector3(0, b * 0.5 - 0.15, 0), Vector3(0.075, b + 0.3, 0.075), Orgu.ton(0.62, 0.05), 63, Transform3D.IDENTITY)
				o.kutu(p + Vector3(0, b + 0.02, 0), Vector3(0.15, 0.22, 0.15), Orgu.ton(0.16))
				_l.append([p + Vector3(0, b + 0.06, 0), 0.34, 0.62, r.randf(), q.get("guc", 2.0), q.get("menzil", 10.0), 2.7])
			"canak":      # surun tepesinde, demir ayaklı çanak
				o.kutu(p + Vector3(0, 0.42, 0), Vector3(0.07, 0.84, 0.07), Orgu.ton(0.2))
				o.kutu(p + Vector3(0, 0.90, 0), Vector3(0.40, 0.14, 0.40), Orgu.ton(0.14))
				_l.append([p + Vector3(0, 0.94, 0), 0.46, 0.78, r.randf(), q.get("guc", 0.0), q.get("menzil", 8.0), 3.2])
			"odun":
				var b: float = q.get("boy", 1.0)
				for i in 9:
					var a := i / 9.0 * TAU + r.randf() * 0.5
					var t := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, r.randf_range(-0.5, -0.12)), p + Vector3(sin(a), 0.0, cos(a)) * 0.34 * b + Vector3(0, 0.14 * b, 0))
					o.kutu(Vector3.ZERO, Vector3(r.randf_range(0.09, 0.15), r.randf_range(0.09, 0.14), r.randf_range(0.8, 1.3)) * b, Orgu.ton(r.randf_range(0.16, 0.34)), 63, t)
				for i in 4:
					var a := i / 4.0 * TAU + 0.4
					var k := 0.42 * b if i > 0 else 0.0
					_l.append([p + Vector3(sin(a) * k, 0.10 * b, cos(a) * k), r.randf_range(0.6, 0.8) * b, r.randf_range(0.75, 1.25) * b * (1.0 if i > 0 else 1.45), r.randf(), q.get("guc", 3.0) if i == 0 else 0.0,
						q.get("menzil", 13.0), 3.6 if i == 0 else 0.0])
	for q: Array in _l:
		var p: Vector3 = q[0]
		q.append(maxf(0.01, p.y + float(q[2]) * 0.4 - saha.zemin_y(p.x, p.z)))
	if not o.v.is_empty():
		add_child(o.dugum(Malzeme.dunya("res://doku/tahta.jpg", Color.WHITE, 2.0)))
	gor(false)


func gor(acik: bool) -> void:
	visible = acik
	set_process(acik)
	if acik:
		Levha.al().ciz["mesale"] = _ciz
	else:
		Levha.al().ciz.erase("mesale")
	for i in _l.size():
		if float(_l[i][4]) > 0.0:
			if acik:
				NoktaIsik.koy("m%d" % i, _l[i][0] + Vector3(0, float(_l[i][2]) * 0.5, 0), _l[i][5], RENK, _l[i][4], 0.13)
			else:
				NoktaIsik.kaldir("m%d" % i)


func _ciz(l: Levha) -> void:
	var kam := get_viewport().get_camera_3d()
	var c := kam.global_position if kam else Vector3.ZERO
	for q: Array in _l:
		var p: Vector3 = q[0]
		if float(q[6]) > 0.0:
			l.ekle(Levha.HALE, p + Vector3(0, float(q[2]) * 0.4, 0), float(q[2]) * float(q[6]), float(q[2]) * float(q[6]), Color(1.0, 0.30, 0.055, 0.0), 0.42 + 0.04 * sin(Time.get_ticks_msec() * 0.011 + float(q[3]) * 40.0), 0.0, Vector3.UP, q[7])
		l.ekle(Levha.ALEV, p, q[1], q[2], Color.WHITE, 1.0, q[3])
		if p.distance_squared_to(c) < 900.0:
			l.ekle(Levha.ALEV, p + Vector3(0, 0.01, 0), float(q[1]) * 0.55, float(q[2]) * 0.6, Color(1.0, 1.15, 1.4), 0.8, float(q[3]) + 0.37)
	if ek.is_valid():
		var i := 0
		for p: Vector3 in ek.call():
			i += 1
			l.ates(p - Vector3(0, 0.09, 0), 0.26, 0.50, i * 0.31, 2.8, maxf(0.1, p.y - saha.zemin_y(p.x, p.z)))      # alev çaputun üstünden değil, içinden çıkar
			NoktaIsik.koy("e%d" % i, p + Vector3(0, 0.2, 0), 7.5, RENK, 1.5, 0.12)


## Odunların isi: ara ara koyu bir puf (uzaktaki ateşin üstünde duman direği)
func _process(dt: float) -> void:
	_duman -= dt
	if _duman > 0.0 or Demo.o.efekt.dinle() > 46:
		return
	_duman = 0.32
	var q: Array = _l.pick_random() if not _l.is_empty() else []
	if q.is_empty() or float(q[6]) < 3.4:
		return
	Demo.o.efekt.puf(q[0] + Vector3(randf_range(-0.2, 0.2), float(q[2]) * 0.9, 0), Vector3(0.5, 1.5, 0.1), 0.6, 3.6, 5.5, Color(0.30, 0.27, 0.26), 0.42, 0.0, 0.0, 0.25, 0.12)

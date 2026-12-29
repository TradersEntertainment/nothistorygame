class_name KosuYolu
extends Node3D
## KOŞU YOLU: açık alanda ve hendek dolgusunda duran tahta siperler, saplı oklar, yere düşmüş kalkan ve merdivenler. Hepsi tek ağ, tek çizim.
## Tanım: {"siperler": [[x, z, dönüş°, en]], "merdivenler": [[x,z,dönüş°]], "oklar": [x0,x1,z0,z1,sayı]}
##   ortulu(yer): oyuncu bir siperin ardında mı (surdan gelen ok tutmaz)

var saha: Saha
var siperler: Array = []       # [Vector3 yer, dönüş rad, en]


func kur(d: Dictionary, s: Saha) -> void:
	saha = s
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var o := Orgu.new()
	o.olcek = 1.0
	for q: Array in d.get("siperler", []):
		var p := Vector3(q[0], saha.zemin_y(q[0], q[1]), q[1])
		var en: float = q[3] if q.size() > 3 else 2.2
		siperler.append([p, deg_to_rad(q[2]), en])
		_siper(o, Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), p), en, r)
	for q: Array in d.get("merdivenler", []):
		_merdiven(o, Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], saha.zemin_y(q[0], q[1]) + 0.05, q[1])))
	var m := Malzeme.dunya("res://doku/tahta.jpg", Color.WHITE, 2.0)
	if not o.v.is_empty():
		add_child(o.dugum(m))
	# saplı oklar: önceki yaylımlardan kalanlar (yerde ve siperlerin yüzünde)
	var x: Array[Transform3D] = []
	if d.has("oklar"):
		var a: Array = d["oklar"]
		for i in int(a[4]):
			var p := Vector3(r.randf_range(a[0], a[1]), 0, r.randf_range(a[2], a[3]))
			if absf(p.x) > 2.2 and p.z < float(saha.sur["hendek_z"][1]) + 0.5:
				continue
			p.y = saha.zemin_y(p.x, p.z) - 0.07
			x.append(OkYagmuru.durus(p, Vector3(r.randf_range(-0.4, 0.4), -0.8, r.randf_range(0.5, 1.3))))
	for q: Array in siperler:
		for i in 5:
			var t := Transform3D(Basis(Vector3.UP, q[1]), q[0])
			x.append(OkYagmuru.durus(t * Vector3(r.randf_range(-0.45, 0.45) * float(q[2]), r.randf_range(0.45, 1.5), -0.24 + 0.05), Vector3(r.randf_range(-0.25, 0.25), -0.35, 1.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = OkYagmuru.ag()
	mm.instance_count = x.size()
	for i in x.size():
		mm.set_instance_transform(i, x[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Ayaklı tahta siper: dik kalaslar, iki kuşak, arkada iki payanda. Yüzü −z'ye (sura) bakar, hafif geri yatıktır
func _siper(o: Orgu, t: Transform3D, en: float, r: RandomNumberGenerator) -> void:
	var y := t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(7.0)), Vector3.ZERO)
	var n := int(round(en / 0.29))
	for i in n:
		var b := 1.72 + r.randf_range(-0.12, 0.10)
		o.kay = Vector2(r.randf(), r.randf())
		o.kutu(Vector3((i - (n - 1) * 0.5) * en / n, b * 0.5 - 0.08, -0.12), Vector3(en / n - 0.012, b, 0.055), Orgu.ton(r.randf_range(0.62, 0.92), 0.04), 63, y)
	for h: float in [0.42, 1.28]:
		o.kutu(Vector3(0, h, -0.055), Vector3(en + 0.06, 0.13, 0.07), Orgu.ton(0.6), 63, y)
	for k: float in [-0.36, 0.36]:
		o.kutu(Vector3(0, 0, 0), Vector3(0.09, 1.72, 0.09), Orgu.ton(0.55), 63, t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-34.0)), Vector3(k * en, 0.62, 0.42)))
		o.kutu(Vector3(k * en, 0.05, 0.42), Vector3(0.10, 0.09, 1.05), Orgu.ton(0.5), 63, t)


## Yerde yatan hücum merdiveni
func _merdiven(o: Orgu, t: Transform3D) -> void:
	for k: float in [-0.24, 0.24]:
		o.kutu(Vector3(k, 0.03, 0), Vector3(0.075, 0.075, 5.4), Orgu.ton(0.7, 0.05), 63, t)
	for i in 13:
		o.kutu(Vector3(0, 0.03, (i - 6) * 0.4), Vector3(0.46, 0.05, 0.05), Orgu.ton(0.82, 0.05), 63, t)


## Engel kutuları (Oyuncu.engeller biçiminde: merkez, yarı boy, dönüş)
func engeller() -> Array:
	var l: Array = []
	for q: Array in siperler:
		var t := Basis(Vector3.UP, q[1]) * Vector3(0, 0, 0.12)
		l.append([Vector2(q[0].x + t.x, q[0].z + t.z), Vector2(float(q[2]) * 0.5, 0.30), -float(q[1])])
	return l


## Siperin arkasında (sura göre) ve ona yakın mı
func ortulu(p: Vector3) -> bool:
	for q: Array in siperler:
		var y := Transform3D(Basis(Vector3.UP, q[1]), q[0]).affine_inverse() * p
		if absf(y.x) < float(q[2]) * 0.5 + 0.25 and y.z > -0.1 and y.z < 3.4:
			return true
	return false

class_name Savrulma
extends Node3D
## SAVRULMA: patlayan gülle, havada asılı taşlar, oklar, koli bandı ve savrulan kişi. Her parçanın yeri zamanın işlevidir: yaz(t) t anını kurar.
## İleri oynatmak, dondurmak, geri sarmak aynı işlevdir (t artar, durur, azalır). Donan kare = yaz(don).
## Tanım ("savrulma"): {"kisi": {"figur", "klip", "bas":[x,y,z], "son":[x,y,z], "yon"°}, "patlama":[x,y,z], "don": sn, "tas": n, "kivilcim": n,
##   "oklar": [[x,y,z, yön x,y,z, yanan]…], "bant": [x,y,z], "yanindakiler": [[figur, x, z, yön°, klip, faz]…], "bos": [x,y,yarıçap]}

var saha: Saha
var a: Dictionary
var t := 0.0
var kisi                                 # figur_oku Kisi
var _c := Vector3.ZERO                   # patlamanın yeri
var _tas: Array = []                     # [son yer, boy, eksen, dönüş hızı, gecikme, renk]
var _kiv: Array = []                     # [yön × hız, kalınlık, boy, gecikme]
var _pf: Array = []                      # [yön, uzaklık, boy, renk, alfa, sıcaklık, çeşit, dönme]
var _km: MultiMesh
var _om: MultiMesh
var _pm: MultiMesh
var _pt := PackedFloat32Array()
var _bant: Node3D
var _serit: MeshInstance3D
var _yan: Array = []


func kur(ayar: Dictionary, s: Saha) -> void:
	a = ayar
	saha = s
	_c = Tanim.v3(a["patlama"])
	var r := RandomNumberGenerator.new()
	r.seed = int(a.get("tohum", 9))
	# kişi
	var q: Dictionary = a["kisi"]
	var fg: String = q["figur"] if ResourceLoader.exists("res://pismis/kisi/%s.res" % q["figur"]) else q.get("yedek", "topcu")
	var tp := Figuran.topluluk(saha, fg, "savrulma", 1)
	tp.menzil = [60.0, 90.0, 120.0]      # yüzü görünecek: hep ince ağ
	kisi = tp.ekle(Tanim.v3(q["bas"]), deg_to_rad(q["yon"]), q["klip"])
	kisi.hiz = 0.0
	for y: Array in a.get("yanindakiler", []):
		var tq := Figuran.topluluk(saha, y[0], "savrulma", 6)
		var k = tq.ekle(Vector3(y[1], saha.zemin_y(y[1], y[2]), y[2]), deg_to_rad(y[3]), y[4])
		k.faz = y[5]
		k.hiz = 0.0
		k.boy = r.randf_range(0.96, 1.04)
		k.renk = Color.WHITE * r.randf_range(0.86, 1.05)
		_yan.append([k, y[5]])
	# taşlar: son yerleri patlamanın çevresinde bir kabukta; kişinin önünü örtmez
	var o := Orgu.new()
	var r2 := RandomNumberGenerator.new()
	r2.seed = 4
	o.kirik(Vector3.ZERO, 1.15, r2, Orgu.ton(1.0), Rect2(0.03, 0.55, 0.18, 0.065))
	_km = _coklu(o.ag(Malzeme.dunya("res://doku/moloz.jpg", Color(1.1, 1.03, 0.9), 2.0, 0.6)), int(a["tas"]) + (a.get("on_taslar", []) as Array).size(), true)
	var goz := Tanim.v3(a["kamera"]["goz"])
	var gv := Tanim.v3(a["kamera"]["bak"])
	var ks := Tanim.v3(q["son"]) + Vector3(0, 0.9, 0)
	var den := 0
	while _tas.size() < int(a["tas"]) and den < 4000:
		den += 1
		var yon := Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.12, 1.0), r.randf_range(-0.30, 1.0)).normalized()
		var p := _c + yon * r.randf_range(1.6, 6.4)
		var u := p.distance_to(goz)
		if p.y < saha.zemin_y(p.x, p.z) + 0.25 or u < 1.5 or absf(p.x) > float(saha.t["gedik_yari_en"]) and p.z < float(saha.sur["dis_z"][1]) + 0.3:
			continue
		var bak := (gv - goz).normalized()
		var v := p - goz
		var w := ks - goz
		if v.dot(bak) < 0.6:
			continue
		if v.length() < w.length() + 1.6 and v.normalized().angle_to(w.normalized()) < 0.33:      # kişinin önünde ve dibinde taş yok
			continue
		var b := r.randf_range(0.05, 0.16) if _tas.size() % 3 else r.randf_range(0.16, 0.40)
		if u < 2.4:
			b = minf(b, 0.11)
		_tas.append([p, b, Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(3.0, 11.0), r.randf_range(0.0, 0.06), Color(1, 0.97, 0.92) * r.randf_range(0.34, 0.62)])
	for q2: Array in a.get("on_taslar", []):      # karenin kenarındaki iri taşlar: derinlik verir [x, y, z, boy]
		_tas.append([Vector3(q2[0], q2[1], q2[2]), q2[3], Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(3.0, 7.0), 0.0, Color(1, 0.97, 0.92) * 0.42])
	# kıvılcımlar
	for i in int(a["kivilcim"]):
		var yon := Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.1, 1.0), r.randf_range(-0.25, 1.0)).normalized()
		_kiv.append([yon * r.randf_range(4.0, 17.0), r.randf_range(0.012, 0.03), r.randf_range(0.18, 0.62), r.randf_range(0.0, 0.10)])
	# duman tacı ve yerden kalkan toz
	for i in 46:
		var ac := i / 30.0 * TAU
		if i < 30:      # yağlı kara duman: topun üstünde ve yanlarında kabarır, ateş önünde kalır
			var us := maxf(0.0, sin(ac))
			_pf.append([Vector3(cos(ac) * 1.2, sin(ac) * 0.8 + 0.55, -0.35 + 0.2 * sin(ac * 3.0)), r.randf_range(2.6, 3.6) + us * 1.2, r.randf_range(2.6, 3.8) + us * 0.8, Color(0.085, 0.095, 0.115) * r.randf_range(0.6, 1.3), 0.94, r.randf_range(0.0, 0.16), i % 4, r.randf() * TAU])
		else:           # yerden kalkan toz
			_pf.append([Vector3(cos(ac * 2.5), 0.05, 0.6 + 0.4 * sin(ac * 2.5)), r.randf_range(1.6, 4.4), r.randf_range(1.2, 2.3), Color(0.30, 0.23, 0.18) * r.randf_range(0.8, 1.15), 0.42, 0.0, i % 4, r.randf() * TAU])
	_pm = _coklu(null, _pf.size(), true, true)
	_pt.resize(_pf.size() * 20)
	# oklar
	var ol: Array = a.get("oklar", [])
	_om = _coklu(OkYagmuru.ag(), maxi(1, ol.size()), false)
	# koli bandı: elinden kurtulan rulo ve arkasında açılan şerit
	_bant = Node3D.new()
	add_child(_bant)
	_bant.add_child(_rulo())
	_serit = MeshInstance3D.new()
	_serit.mesh = _serit_agi()
	_serit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_serit)
	gor(false)


func _coklu(ag: Mesh, n: int, renkli: bool, puf := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = renkli
	mm.use_custom_data = puf
	mm.mesh = Demo.o.efekt._pm.mesh if puf else ag
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	add_child(mi)
	return mm


## Koli bandı rulosu: dışı gri bant, içi karton halka. Ekseni y; dış yarıçap 7 cm, eni 5 cm
func _rulo() -> MeshInstance3D:
	var o := Orgu.new()
	var n := 36
	for i in n:
		var a := Vector3(cos(i * TAU / n), 0, sin(i * TAU / n))
		var b := Vector3(cos((i + 1) * TAU / n), 0, sin((i + 1) * TAU / n))
		var h := Vector3(0, 0.025, 0)
		var gri := Color(0.40, 0.41, 0.43)
		var kat := Color(0.30, 0.31, 0.33)
		var krt := Color(0.46, 0.33, 0.20)
		var yz: Array = [[a * 0.070 - h, a * 0.070 + h, b * 0.070 + h, b * 0.070 - h, gri], [a * 0.038 - h, b * 0.038 - h, b * 0.038 + h, a * 0.038 + h, krt]]
		for y: float in [-1.0, 1.0]:
			for q: Array in [[0.038, 0.043, krt], [0.043, 0.070, kat]]:
				yz.append([a * float(q[0]) + h * y, a * float(q[1]) + h * y, b * float(q[1]) + h * y, b * float(q[0]) + h * y, q[2]])
		for q: Array in yz:      # iki yüzlü: küçük eşya, her yandan görünür
			o.dort(q[0], q[1], q[2], q[3], q[4])
			o.dort(q[0], q[3], q[2], q[1], q[4])
	return o.dugum(Malzeme.duz(Color(1, 1, 1)))


## Rulodan ele uzanan bant: 5 cm enli, eğriler çizerek kıvrılır. Yerler dünyadadır, donan kareye göre ("bant_yol": ara noktalar)
func _serit_agi() -> ArrayMesh:
	var e := Curve3D.new()
	e.bake_interval = 0.02      # olağan 20 cm aralık bandı köşeli gösterir
	var l: Array = [a["bant"]] + a.get("bant_yol", []) + [a["bant_ucu"]]
	for i in l.size():
		var p := Tanim.v3(l[i]) + (Vector3(0, 0.068, 0) if i == 0 else Vector3.ZERO)      # rulonun dış kenarından soyulur
		var k := (Tanim.v3(l[mini(i + 1, l.size() - 1)]) - Tanim.v3(l[maxi(i - 1, 0)])) * 0.22
		e.add_point(p, -k, k)
	var o := Orgu.new()
	var boy := e.get_baked_length()
	var n := 60
	var on := Vector3.ZERO
	var oy := Vector3.ZERO
	for i in n + 1:
		var u := i / float(n)
		var p := e.sample_baked(boy * u)
		var t_ := (e.sample_baked(minf(boy, boy * u + 0.03)) - e.sample_baked(maxf(0.0, boy * u - 0.03))).normalized()
		var y := Basis(t_, u * 5.0 + 0.6 * sin(u * 9.0)) * t_.cross(Vector3(0.3, 0.2, 1.0)).normalized() * 0.025
		if i > 0:
			var r := Color(0.42, 0.43, 0.46)
			o.dort(on - oy, on + oy, p + y, p - y, r)
			o.dort(on - oy, p - y, p + y, on + oy, r * 0.8)
		on = p
		oy = y
	return o.ag(Malzeme.duz(Color(1, 1, 1)))


func gor(acik: bool) -> void:
	visible = acik
	kisi.gorunur = acik
	for q: Array in _yan:
		q[0].gorunur = acik
	if acik:
		Levha.al().ciz["savrulma"] = _ciz
	else:
		Levha.al().ciz.erase("savrulma")
		NoktaIsik.kaldir("sv_patlama")
		NoktaIsik.kaldir("sv_yuz")


## 0 → 1: hızlı fırlar, sona doğru yavaşlar
static func _ac(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 1.7)


## t anının görüntüsü (0: gülle değdi · "don": donan kare)
func yaz(x: float) -> void:
	t = x
	var T: float = a["don"]
	var u := clampf(t / T, 0.0, 1.0)
	var q: Dictionary = a["kisi"]
	kisi.yer = Tanim.v3(q["bas"]).lerp(Tanim.v3(q["son"]), _ac(u))
	kisi.faz = u
	for y: Array in _yan:
		y[0].faz = maxf(0.0, float(y[1]) - (1.0 - u) * 0.12)
	for i in _tas.size():
		var p: Array = _tas[i]
		var k := _ac(clampf((t - float(p[4])) / (T - float(p[4])), 0.0, 1.0))
		var yer := _c.lerp(p[0], k) + Vector3(0, sin(k * PI) * 0.35, 0)
		_km.set_instance_transform(i, Transform3D(Basis(p[2], float(p[3]) * t).scaled(Vector3.ONE * float(p[1]) * (1.0 if k > 0.0 else 0.0001)), yer))
		_km.set_instance_color(i, p[5])
	_km.visible_instance_count = _tas.size()
	var ol: Array = a.get("oklar", [])
	for i in ol.size():
		var o: Array = ol[i]
		var v := Vector3(o[3], o[4], o[5]).normalized()
		_om.set_instance_transform(i, OkYagmuru.durus(Vector3(o[0], o[1], o[2]) - v * (T - t) * 30.0, v))
	_om.visible_instance_count = ol.size()
	var bs := Tanim.v3(a["bant"])
	_bant.position = Tanim.v3(a["bant_ucu"]).lerp(bs, _ac(u))
	_bant.rotation = Vector3(1.75 + (u - 1.0) * 7.0, 0.30, 0.42 + (u - 1.0) * 3.0)
	_bant.visible = u > 0.05
	_serit.visible = u > 0.9
	NoktaIsik.koy("sv_patlama", _c + Vector3(0, 0.9, 1.1), 17.0, Color(1.0, 0.60, 0.28), 9.0 * _isi(u), 0.0, true)
	var g := Tanim.v3(a["yuz_isigi"])
	NoktaIsik.koy("sv_yuz", g, 7.5, Color(1.0, 0.84, 0.68), float(a.get("yuz_guc", 2.4)) * smoothstep(0.0, 0.5, u), 0.0, true)


static func _isi(u: float) -> float:
	return minf(1.0, 0.35 + u * 6.0) * (1.0 - 0.25 * u)


## Duman pufları (Efekt'in malzemesiyle), kameraya göre arkadan öne
func _process(_dt: float) -> void:
	if not visible:
		return
	var kp := get_viewport().get_camera_3d().global_position
	var u := clampf(t / float(a["don"]), 0.0, 1.0)
	var k := _ac(u)
	var l: Array = []
	for q: Array in _pf:
		var p: Vector3 = _c + (q[0] as Vector3) * float(q[1]) * k
		p.y = maxf(p.y, saha.zemin_y(p.x, p.z) + 0.3)
		l.append([kp.distance_squared_to(p), p, q])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for i in l.size():
		var q: Array = l[i][2]
		var p: Vector3 = l[i][1]
		var j := i * 20
		var b := float(q[2]) * (0.25 + 0.75 * k)
		_pt[j] = b
		_pt[j + 5] = b
		_pt[j + 10] = b
		_pt[j + 2] = saha.zemin_y(p.x, p.z)
		_pt[j + 3] = p.x
		_pt[j + 7] = p.y
		_pt[j + 11] = p.z
		var r: Color = q[3]
		_pt[j + 12] = r.r
		_pt[j + 13] = r.g
		_pt[j + 14] = r.b
		_pt[j + 15] = float(q[4]) * smoothstep(0.0, 0.15, u)
		_pt[j + 16] = q[7]
		_pt[j + 17] = q[6]
		_pt[j + 18] = 0.12
		_pt[j + 19] = q[5]
	_pm.buffer = _pt


func _ciz(l: Levha) -> void:
	var T: float = a["don"]
	var u := clampf(t / T, 0.0, 1.0)
	var k := _ac(minf(1.0, u * 1.6 + 0.04))
	var b := float(a.get("ates_boy", 6.0)) * (0.12 + 0.88 * k)
	var c := _c + Vector3(0, 0.55 * k, 0)
	var yk := maxf(0.05, c.y - saha.zemin_y(c.x, c.z))
	l.ekle(Levha.HALE, c, b * 2.6, b * 2.2, Color(1.0, 0.36, 0.10, 0.0), 0.13, 0.0, Vector3.UP, yk)
	for q: Array in [[0.0, 0.0, 0.92, 0.3, 0.95], [-0.70, 0.10, 0.56, 2.1, 0.75], [0.72, 0.0, 0.60, 4.0, 0.8], [-0.34, 0.92, 0.58, 5.2, 0.7], [0.44, 0.82, 0.54, 3.1, 0.7], [0.0, 0.2, 0.5, 1.2, 0.85]]:
		l.ekle(Levha.ATES, c + Vector3(float(q[0]) * b * 0.42, float(q[1]) * b * 0.34, 0.12 * float(q[3])), b * float(q[2]), b * float(q[2]), Color(1.0, 0.86, 0.72, 0.92), float(q[4]) * 0.82, q[3])
	l.ekle(Levha.HALE, c + Vector3(0, 0, 0.6), b * 0.62, b * 0.62, Color(1.0, 0.72, 0.34, 0.0), 0.40, 0.0, Vector3.UP, yk)
	for q: Array in _kiv:
		var g := t - float(q[3])
		if g <= 0.0:
			continue
		var v: Vector3 = q[0]
		var p := _c + v * _ac(g / T) * T + Vector3(0, -2.4 * g * g, 0)
		if p.y < saha.zemin_y(p.x, p.z) + 0.03:
			continue
		var h := (v + Vector3(0, -4.8 * g, 0)).normalized()
		l.ekle(Levha.IZ, p, q[1], minf(float(q[2]), p.distance_to(_c)), Color(1.0, 0.40, 0.08, 0.0), 1.9, 0.0, h)
	var ol: Array = a.get("oklar", [])
	for o: Array in ol:
		if bool(o[6]):
			var v := Vector3(o[3], o[4], o[5]).normalized()
			var p := Vector3(o[0], o[1], o[2]) - v * (T - t) * 30.0
			l.ekle(Levha.IZ, p, 0.16, 0.75, Color(1.0, 0.33, 0.06, 0.0), 1.5, 0.0, v)
			l.ekle(Levha.HALE, p, 0.7, 0.7, Color(1.0, 0.36, 0.08, 0.0), 0.7)

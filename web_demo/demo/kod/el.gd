class_name El
extends Node3D
## EL: birinci şahıs kol(lar) ve tutulan eşya. Kol modeli tanımsızsa çizilmez, eşya yine görünür. Kameranın çocuğudur.
##   al("barut") · birak() · salla(x): yürüyüş sallantısı · egim: testinin eğilmesi 0..1
## Eşyaların tutuluşu TUT tablosunda: [glb, ölçek, yer, dönüş(derece), sağ el yeri, sağ el dönüşü, parmak kıvrımı, sol el var mı]

const TUT := {
	"barut": ["barut_torbasi", Vector3(0.44, 0.46, 0.44), Vector3(0.06, -0.40, -0.68), Vector3(6, 20, 0), Vector3(0.26, -0.44, -0.62), Vector3(28, 28, -70), -46.0, true],
	"gulle": ["gulle", Vector3(0.74, 0.74, 0.74), Vector3(0.0, -0.66, -0.86), Vector3(0, 0, 0), Vector3(0.40, -0.62, -0.70), Vector3(30, 30, -62), -30.0, true],
	"tokmak": ["tokmak", Vector3(1.25, 1.25, 0.95), Vector3(0.24, -0.34, -1.35), Vector3(0, 180, 0), Vector3(0.24, -0.36, -0.42), Vector3(10, 2, -84), -84.0, false],
	"testi": ["testi", Vector3(0.40, 0.44, 0.40), Vector3(0.20, -0.30, -0.66), Vector3(0, 0, 0), Vector3(0.41, -0.29, -0.56), Vector3(16, 26, -72), -48.0, true],
	"bant": ["", Vector3.ONE, Vector3(0.18, -0.20, -0.52), Vector3(70, 0, 0), Vector3(0.24, -0.25, -0.42), Vector3(30, 10, -70), -58.0, false],
}

const TESTI_AGZI := Vector3(0, 0.165, -0.15)      # testinin ön dudağı (kendi yerelinde)

var tutulan := ""
var egim := 0.0
var _esya := {}
var _yerde := {}
var _sag: Node3D
var _sol: Node3D
var _gor := 0.0
var _faz := 0.0
var _itme := Vector3.ZERO


func kur() -> void:
	_sag = _kol(false)
	_sol = _kol(true)
	for k: String in TUT:
		var t: Array = TUT[k]
		var n: Node3D
		if k == "bant":      # koli bandı rulosu: Tolga'nın kendi eşyası
			var r := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.036
			tm.outer_radius = 0.062
			tm.rings = 28
			tm.ring_segments = 10
			tm.material = Malzeme.duz(Color(0.56, 0.57, 0.59))
			r.mesh = tm
			r.scale = Vector3(1, 1.7, 1)
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n = Node3D.new()
			n.add_child(r)
		else:
			n = Malzeme.esya(t[0], t[1], Color.WHITE, false)
			if k == "testi":      # kulplar iki yana gelsin: eller kulptan tutar, ağzı öne eğilir
				(n.get_child(0) as Node3D).rotation.y = PI * 0.5
		n.position = t[2]
		n.rotation_degrees = t[3]
		n.visible = false
		add_child(n)
		_esya[k] = n
	_goster("")


func _kol(ayna: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	if not ResourceLoader.exists("res://kisi/kol_tolga.glb"):
		return n
	var g := (load("res://kisi/kol_tolga.glb") as PackedScene).instantiate() as Node3D
	for m in Malzeme.giydir(g, Color(1.0, 1.0, 1.0), 1.0, false, 1.0):
		m.extra_cull_margin = 1.0
	n.add_child(g)
	if ayna:
		n.scale.x = -1.0
	n.set_meta("sk", g.find_children("*", "Skeleton3D", true, false)[0])
	return n


## Bütün parmakları aynı açıyla kıvırır (0 açık, −85 yumruk)
func _kivir(n: Node3D, c: float) -> void:
	var sk := n.get_meta("sk", null) as Skeleton3D
	if sk == null:
		return
	var i := 0
	for p: String in ["Isaret", "Orta", "Yuzuk", "Serce"]:
		for k: Array in [["1", 0.9], ["2", 0.95], ["3", 0.6]]:
			var b := sk.find_bone(p + k[0])
			if b >= 0:
				sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(deg_to_rad(c * k[1] * (1.0 + 0.03 * i)), 0, 0)))
		i += 1
	for k: Array in [["Bas2", 0.45], ["Bas3", 0.5]]:
		var b := sk.find_bone(k[0])
		if b >= 0:
			sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(deg_to_rad(c * k[1]), 0, 0)))


## Yerdeki eşya (tanım "esyalar"): {"ad", "yer", "don"}; eline alınca yerdeki kalkar, bırakınca döner
func yere(q: Dictionary, s: Saha) -> void:
	var t: Array = TUT[q["ad"]]
	var n := Malzeme.esya(t[0], t[1])
	s.add_child(n)
	n.position = s.yer(Tanim.v3(q["yer"]))
	n.rotation_degrees = Tanim.v3(q.get("don", [0, 0, 0]))
	if not q.get("kalir", false):
		_yerde[q["ad"]] = n


func al(k: String) -> void:
	tutulan = k
	if _yerde.has(k):
		(_yerde[k] as Node3D).visible = false
	_gor = 0.0
	_goster(k)


func birak() -> void:
	if tutulan != "tokmak":      # tokmak namlunun içindeyken sehpa boştur; işi bitince adım geri("tokmak") der
		geri(tutulan)
	tutulan = ""
	_goster("")


## Yerdeki eşya yerine döner (tokmak işi bitince sehpaya)
func geri(k: String) -> void:
	if _yerde.has(k):
		(_yerde[k] as Node3D).visible = true


func it(v: Vector3) -> void:
	_itme = v


func esya(k: String) -> Node3D:
	return _esya[k]


func _goster(k: String) -> void:
	for e: String in _esya:
		(_esya[e] as Node3D).visible = e == k
	_sag.visible = k != ""
	_sol.visible = k != "" and bool(TUT[k][7]) if k != "" else false
	if k == "":
		return
	var t: Array = TUT[k]
	_sag.position = t[4]
	_sag.rotation_degrees = t[5]
	_sol.position = Vector3(2.0 * t[2].x - t[4].x, t[4].y, t[4].z)
	_sol.rotation_degrees = Vector3(t[5].x, -t[5].y, -t[5].z)
	_kivir(_sag, t[6])
	_kivir(_sol, t[6])


func yuruyus(hiz: float, dt: float) -> void:
	_faz += hiz * dt * 1.9
	_gor = move_toward(_gor, 1.0, dt * 3.2)
	var g := 1.0 - _gor
	var s := clampf(hiz / 3.0, 0.0, 1.0)
	_itme = _itme.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	position = Vector3(sin(_faz) * 0.012 * s, -absf(cos(_faz)) * 0.014 * s - g * g * 0.5, 0) + _itme
	if tutulan == "testi":
		var e := smoothstep(0.0, 1.0, egim)
		_esya["testi"].rotation_degrees = Vector3(-52.0 * e, 14.0 * e, 6.0 * e)
		_esya["testi"].position = (TUT["testi"][2] as Vector3) + Vector3(0.05, 0.16, -0.10) * e
		_sag.position = (TUT["testi"][4] as Vector3) + Vector3(0.04, 0.16, -0.15) * e
		_sol.position = Vector3(2.0 * TUT["testi"][2].x - TUT["testi"][4].x, TUT["testi"][4].y, TUT["testi"][4].z) + Vector3(0.07, 0.14, -0.05) * e

extends "res://scripts/npc/archer_loop.gd"
## Haliç surunun okçusu (18B, yeni set): iki atış arasında dimdik beklemez, yarım döner, boştaki avucunu mazgal dişinin iç yüzüne dayayıp
## karşı kıyıyı gözler; atarken suya döner. Yalnız hareket; atışın zamanı ve oku ortak döngüden gelir.
## Yay: eşyayı tutan el eşyanın yerine gider (GDeri), o yüzden bebeğin kolu ve yayın açısı yazılır: önünde, ayakta. (Yanda sarkınca iki ucu
## gövdenin iki yanından çıkıyor, kalçayı deliyor gibi okunuyordu.)
## Boştaki kol: çizilen iskelette çözülür. Bebeğin kolu modele başka oranla geçiyor, dirsek omuz hizasına kalkıp el havada kalıyordu.

var tas := Vector3.INF      # avucun değeceği yer (dünya)
var don := 0.45             # gözlerken gövdenin dönüşü (rad)
var yuz := Vector3(0, 0, 1) # taş yüzünün dışa bakan normali
## Bu bebeğin eli tek parça (parmak kemiği yok), başparmağı avucun altına sarkar: düz basınca yalnız o değiyordu. Köşelerden hesaplanan en geniş temas
## (tests/_cevre/el_olc.gd): el parmak ekseninde 32° yana yatar, başparmakla dış parmak uçları birlikte değer.
const YAT := Vector3(0.0, -0.53, 1.0)      # (parmak yönü, yan, aşağı)
const BILEK := Vector3(0.090, -0.040, 0.0840)      # bilek kemiğinden değen noktaya (m, aynı eksenler)
const SIPER := Vector3(0.0, 0.160, 0.166)      # başın kökünden avucun ortasına (yana, yukarı, öne; m)
var dik := false            # eli taşta değil: yayı önünde dikine tutar, ucu yere yakın; karşıyı gözler
var goz_siper := false      # boştaki elini alnına siper eder: güneş sağdan, karşı kıyıyı kolluyor
var _w := 0.0
var _yon := 0.0
var _gd: Node
var _son: Node


func kur(el: Vector3, donus: float) -> void:
	tas = el
	don = donus
	_yon = (get_parent() as Node3D).rotation.y
	_w = 1.0            # açılışta yerleşik: eli yolda başlamaz
	_next += 20.0
	_son = Son.new()
	_son.set("ana", self)
	add_child(_son)


## Taşa dayanmadan bekleyen okçu: yayı uzak elindeyken gövdesiyle mazgal dişi arasında kesiliyor, kopuk iki parça okunuyordu
func kur_dik(donus: float, siper := false) -> void:
	dik = true
	goz_siper = siper
	don = donus
	_yon = (get_parent() as Node3D).rotation.y
	_w = 1.0
	_next += 20.0
	if siper:
		_son = Son.new()
		_son.set("ana", self)
		add_child(_son)


func _process(delta: float) -> void:
	super(delta)
	var p := get_parent() as Person
	if p == null or p.rig == null or (tas == Vector3.INF and not dik):
		return
	if _state == "rest" and _t == 0.0:      # oku yeni bıraktı: ortak döngüden uzun bekler, atıştan çok gözler
		_next += 20.0
	var rg: Rig = p.rig
	if _state == "rest" and rg.activity == "" and not dik:
		rg.activity = "push"
	_w = move_toward(_w, 1.0 if _state == "rest" else 0.0, delta * 1.8)
	var k := smoothstep(0.0, 1.0, _w)
	p.rotation.y = _yon + don * k
	if k <= 0.0 or rg.arm_l == null:
		return
	# Person bu karede duruşu yazdı; çocuk ondan sonra çalışır
	rg.body.rotation.x = lerpf(rg.body.rotation.x, 0.05, k)
	if dik:
		rg.arm_l.rotation = rg.arm_l.rotation.lerp(Vector3(-0.30, 0.0, -rg.arm_rest_z - 0.02), k)
		if rg.elbow_l:
			rg.elbow_l.rotation.x = lerpf(rg.elbow_l.rotation.x, -0.95, k)
		var y_ := p.find_child("Bow", true, false) as Node3D
		if y_:
			y_.rotation.x = lerpf(y_.rotation.x, 1.13, k)
		return
	rg.arm_l.rotation = rg.arm_l.rotation.lerp(Vector3(-0.04, 0.0, -rg.arm_rest_z - 0.05), k)
	if rg.elbow_l:
		rg.elbow_l.rotation.x = lerpf(rg.elbow_l.rotation.x, -0.78, k)
	var yay := p.find_child("Bow", true, false) as Node3D
	if yay:
		yay.rotation.x = lerpf(yay.rotation.x, 0.70, k)


## Çizilen kol: GDeri bu karenin pozunu yazdıktan sonra omuz–dirsek–bilek taşa göre çözülür
func coz() -> void:
	var p := get_parent() as Person
	var k := smoothstep(0.0, 1.0, _w)
	if p == null or not p.is_visible_in_tree() or (tas == Vector3.INF and not goz_siper) or k <= 0.0:
		return
	if _gd == null or not is_instance_valid(_gd):
		for c: Node in p.find_children("*", "", true, false):
			if c.has_method("el_konumu"):
				_gd = c
				break
		if _gd == null:
			return
	var sk: Skeleton3D = _gd.get("skel")
	if sk == null or not sk.is_visible_in_tree():
		return
	for z: Dictionary in _gd.get("_zincir"):
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var b: Dictionary = z.get("kv_b", {})
		if b.is_empty():
			return
		var kem: Array = z["kem"]
		var gi := sk.global_transform.affine_inverse()
		var gb := gi.basis.orthonormalized()
		var a := sk.get_bone_global_pose(kem[0])
		var f := sk.get_bone_global_pose(kem[1])
		var h := sk.get_bone_global_pose(kem[2])
		var gx := p.global_basis.x.normalized()
		var gz := p.global_basis.z.normalized()
		var t_ := tas
		var y_ := yuz
		if goz_siper:      # avuç kaşın üstünde, aşağı bakar; parmaklar alnın önünden öbür yana
			var kb := sk.find_bone("Head")
			var bas := sk.global_transform * sk.get_bone_global_pose(kb).origin if kb >= 0 else p.global_position + Vector3(0, 1.55, 0)
			t_ = bas + gz * SIPER.z + gx * SIPER.x + Vector3(0, SIPER.y, 0)
			y_ = (Vector3.UP + gz * 0.40 - gx * 0.10).normalized()
		# el: parmaklar yukarı ve hafif içe, avuç taşa; bilek avucun altında, taştan bir avuç kalınlığı dışarıda
		var n := (gb * -y_).normalized()
		var fy := (gb * ((Vector3(0.30, 0, -1.0) if yuz.y > 0.6 else Vector3(0, 1, 0)) + yuz.cross(Vector3.UP) * 0.28)).normalized()      # taşın üstünde parmaklar suya bakar
		if goz_siper:
			fy = (gb * (-gx + gz * 0.42 + Vector3(0, 0.16, 0))).normalized()
		fy = (fy - n * fy.dot(n)).normalized()
		var s: float = b["s"]
		var ky := (n.cross(fy) * s).normalized()
		var f0: Vector3 = b["f0"]
		var n0: Vector3 = b["n0"]
		var hb := Basis(fy, ky, n) * Basis(f0, (n0.cross(f0) * s).normalized(), n0).inverse() * Basis(b["hq0"] as Quaternion)
		hb = Basis(Quaternion((fy * YAT.x + n.cross(fy) * YAT.y + n * YAT.z).normalized(), n)) * hb
		var olc := sk.global_transform.basis.get_scale().x
		var hedef := gi * t_ - (fy * BILEK.x + n.cross(fy) * BILEK.y + n * BILEK.z) / olc
		var o := a.origin
		var l1 := o.distance_to(f.origin)
		var l2 := f.origin.distance_to(h.origin)
		var e := (hedef - o).normalized()
		var d := clampf(o.distance_to(hedef), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
		var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var alt := gb * (Vector3(0, -1, 0) + gx * (0.62 if goz_siper else 0.42))
		alt = (alt - e * alt.dot(e)).normalized()
		var dir := o + e * x + alt * sqrt(maxf(l1 * l1 - x * x, 0.0))
		var bil := o + e * d
		var qa := Quaternion((f.origin - o).normalized(), (dir - o).normalized())
		var qf := Quaternion((qa * (h.origin - f.origin)).normalized(), (bil - dir).normalized())
		var par := sk.get_bone_parent(kem[0])
		var pb := sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
		var ab := (Basis(qa) * a.basis).orthonormalized()
		var fb := (Basis(qf) * Basis(qa) * f.basis).orthonormalized()
		var q := [Quaternion(pb.inverse() * ab), Quaternion(ab.inverse() * fb), Quaternion((fb.inverse() * hb).orthonormalized())]
		for i in 3:
			sk.set_bone_pose_rotation(kem[i], sk.get_bone_pose_rotation(kem[i]).slerp(q[i], k))
		var tw := {}
		_gd.call("_burulma_dagit", z, sk.get_bone_pose_rotation(kem[2]), tw)
		for i: int in tw:
			sk.set_bone_pose_rotation(i, tw[i])
		sk.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)      # bu karede çizilsin
		return


## GDeri kişinin pozunu çizimden hemen önce (frame_pre_draw) yazar: daha erken çözülen el o karede siliniyordu. Bağlantı onunkinden sonra kurulur, ardından çalışır.
class Son extends Node:
	var ana: Node

	func _ready() -> void:
		if DisplayServer.get_name() != "headless":
			RenderingServer.frame_pre_draw.connect(_son)

	func _son() -> void:
		if is_instance_valid(ana) and is_inside_tree() and can_process():
			ana.call("coz")

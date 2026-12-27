extends Node
## OkYarasi: okla vurulan kişide ok gerçek gövdesine saplı kalır (kolu, bacağı sallanınca onunla gider); istenirse boş eliyle yarasını tutar.
## Kurulum (yer: sol_kol, sag_kol, sol_bacak, sag_bacak): OkYarasi.kur(kisi, "sol_kol", ucus_yonu, {"tut": true})      # ucus_yonu: okun dünyadaki uçuş yönü; queue_free() ile çıkar
##   kir(): sapı kırılır, kısa kalır (kişi yerden kalkarken)   ·   OkYarasi.nokta(kisi, "sag_bacak"): uçan okun hedefi (dünyada)
## Ayarlar (AYAR): pay (kemik boyunca 0–1; verilmezse PAY), boy (okun boyu, m), gomulu (gövdeye giren ucu, m), tut (öbür eliyle yarayı tutar)

const Ik := preload("res://scripts/level/el_ik.gd")
## Bacakta dize yakın: uyluğun ortası uzun giysinin eteği altında, ok karna saplanmış gibi duruyordu
const PAY := {"sol_kol": 0.55, "sag_kol": 0.55, "sol_bacak": 0.86, "sag_bacak": 0.86}
const AYAR := {"pay": -1.0, "boy": 0.78, "gomulu": 0.04, "tut": false}
const AG_BOY := 0.94           # Assault.arrow_mesh'in boyu
const AG_UC := 0.515           # ortasından temrenin ucuna
const TUT_HIZ := 4.0

var kisi: Person
var yer := ""
var yon := Vector3.FORWARD
var a := {}
var ok: MeshInstance3D
var _bag := Transform3D()
var _bagli := false


static func kur(kim: Person, nereye: String, ucus: Vector3, ayar := {}) -> Node:
	var o := new()
	o.name = "OkYarasi"
	o.kisi = kim
	o.yer = nereye
	o.yon = ucus.normalized()
	o.a = AYAR.merged(ayar, true)
	kim.add_child(o)
	return o


func _ready() -> void:
	ok = MeshInstance3D.new()
	ok.mesh = Assault.arrow_mesh()
	ok.material_override = Crowd.material()
	ok.set_meta("transient", true)
	ok.visible = false
	kisi.add_child(ok)
	ok.top_level = true


## Kemiğin gerçek yeri ancak çizimden hemen önce okunur (süreç adımında ham kliptir): ok orada yerleşir
func _process(_delta: float) -> void:
	if not is_instance_valid(kisi):
		return
	if not RenderingServer.frame_pre_draw.is_connected(_kare):
		RenderingServer.frame_pre_draw.connect(_kare, CONNECT_ONE_SHOT)
	if a["tut"]:
		_tut(ok.global_transform * Vector3(0, 0, AG_UC) if _bagli else nokta(kisi, yer))


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_kare):
		RenderingServer.frame_pre_draw.disconnect(_kare)
	if is_instance_valid(ok):
		ok.queue_free()
	if a["tut"] and is_instance_valid(kisi):
		kisi._uzan_w = 0.0


## Okun sapı kırılır: gövdedeki ucu yerinde kalır, sapın bu payı görünür
func kir(kalan := 0.5) -> void:
	_bag = _bag * Transform3D(Basis.from_scale(Vector3(1, 1, kalan)), Vector3(0, 0, AG_UC * (1.0 - kalan)))


## Uzvun iki kemiği (kişinin GERÇEK sağı solu: modelin R/L adları tutmayabilir); model yoksa boş
static func _kemik(kim: Person, nereye: String) -> Array:
	var gd = kim.get_node_or_null("GDeri")
	if gd == null or gd.get("skel") == null:
		return []
	var sag := nereye.begins_with("sag")
	if nereye.ends_with("kol"):
		var k := Ik.kol(gd, Ik.taraf(kim, "sag" if sag else "sol"))
		return [] if k.is_empty() else [gd.skel, k["kem"][0], k["kem"][1]]
	var sk: Skeleton3D = gd.skel
	var l := sk.find_bone("L_Thigh")
	var r := sk.find_bone("R_Thigh")
	if l < 0 or r < 0:
		return []
	var ara := sk.global_transform * sk.get_bone_global_pose(r).origin - sk.global_transform * sk.get_bone_global_pose(l).origin
	var on := "R_" if (ara.dot(kim.global_basis.x) < 0.0) == sag else "L_"
	return [sk, sk.find_bone(on + "Thigh"), sk.find_bone(on + "Calf")]


## Yaralı uzvun yarası: yeri ve uzvun dönüşü (model giyiliyse onun kemiği, değilse bebeğin eklemi)
static func _uzuv(kim: Person, nereye: String, pay := -1.0) -> Transform3D:
	pay = float(PAY[nereye]) if pay < 0.0 else pay
	var k := _kemik(kim, nereye)
	if not k.is_empty():
		var sk: Skeleton3D = k[0]
		var g := sk.global_transform * sk.get_bone_global_pose(k[1])
		return Transform3D(g.basis.orthonormalized(), g.origin.lerp(sk.global_transform * sk.get_bone_global_pose(k[2]).origin, pay))
	var r := kim.rig
	# Bebeğin "l" yanı kişinin SAĞI (el_ik.gd taraf)
	var ek: Node3D = {"sag_kol": r.arm_l, "sol_kol": r.arm_r, "sag_bacak": r.leg_l, "sol_bacak": r.leg_r}[nereye]
	return Transform3D(ek.global_basis.orthonormalized(), ek.global_transform * Vector3(0, -(0.3 if nereye.ends_with("kol") else 0.42) * pay, 0))


static func nokta(kim: Person, nereye: String) -> Vector3:
	return _uzuv(kim, nereye).origin


func _kare() -> void:
	if not is_inside_tree() or not is_instance_valid(kisi) or not kisi.is_inside_tree():
		return
	var u := _uzuv(kisi, yer, float(a["pay"]))
	if not _bagli:
		_bagli = true
		var ol := float(a["boy"]) / AG_BOY
		var dik := Vector3.UP if absf(yon.y) < 0.95 else Vector3.RIGHT
		_bag = u.affine_inverse() * Transform3D(Basis.looking_at(-yon, dik) * Basis.from_scale(Vector3(1, 1, ol)),
			u.origin + yon * (float(a["gomulu"]) - AG_UC * ol))
		ok.visible = true
	ok.global_transform = u * _bag
	ok.force_update_transform()      # çizimden hemen önce yazılan yer bu karede görünsün


func _tut(yara: Vector3) -> void:
	var r := kisi.rig
	var tutar: bool = r != null and r.lock == 0
	var sol := Ik.taraf(kisi, "sag" if yer.begins_with("sol") else "sol") == "l"      # sağlam eli (bebeğin harfi)
	kisi._uzan_w = move_toward(kisi._uzan_w, 1.0 if tutar else 0.0, TUT_HIZ * get_process_delta_time())
	if not tutar:
		return
	kisi._uzan_sol = sol
	kisi._uzan_hedef = yara + kisi.global_basis * Vector3(0, 0, 0.05)
	Rig.reach(r.arm_l if sol else r.arm_r, r.elbow_l if sol else r.elbow_r, kisi._uzan_hedef, Vector3.DOWN)

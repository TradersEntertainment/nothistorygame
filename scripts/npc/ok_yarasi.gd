extends Node
## OkYarasi: okla vurulan kişide ok gerçek gövdesine saplı kalır (kolu, bacağı sallanınca onunla gider); istenirse boş eliyle yarasını tutar.
## Kurulum: OkYarasi.kur(kisi, "sol_kol", ucus_yonu, {"tut": true})      # ucus_yonu: okun dünyadaki uçuş yönü; queue_free() ile çıkar
##   kir(): sapı kırılır, kısa kalır (kişi yerden kalkarken)   ·   OkYarasi.nokta(kisi, "sag_bacak"): uçan okun hedefi (dünyada)
## Ayarlar (AYAR): pay (kemik boyunca 0–1; verilmezse PAY), boy (okun boyu, m), gomulu (gövdeye giren ucu, m), tut (öbür eliyle yarayı tutar)

const YER := {"sol_kol": ["L_Upperarm", "L_Forearm"], "sag_kol": ["R_Upperarm", "R_Forearm"],
	"sol_bacak": ["L_Thigh", "L_Calf"], "sag_bacak": ["R_Thigh", "R_Calf"]}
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
	# Kişinin kendi pozu yazıldıktan sonra her karede
	kisi.create_tween().set_loops().bind_node(self).tween_method(_kare, 0.0, 1.0, 1.0)


func _exit_tree() -> void:
	if is_instance_valid(ok):
		ok.queue_free()
	if a["tut"] and is_instance_valid(kisi):
		kisi._uzan_w = 0.0


## Okun sapı kırılır: gövdedeki ucu yerinde kalır, sapın bu payı görünür
func kir(kalan := 0.5) -> void:
	_bag = _bag * Transform3D(Basis.from_scale(Vector3(1, 1, kalan)), Vector3(0, 0, AG_UC * (1.0 - kalan)))


## Yaralı uzvun yarası: yeri ve uzvun dönüşü (model giyiliyse onun kemiği, değilse bebeğin eklemi)
static func _uzuv(kim: Person, nereye: String, pay := -1.0) -> Transform3D:
	pay = float(PAY[nereye]) if pay < 0.0 else pay
	var gd = kim.get_node_or_null("GDeri")
	var sk: Skeleton3D = gd.skel if gd != null else null
	if sk != null:
		var u := sk.find_bone(YER[nereye][0])
		var v := sk.find_bone(YER[nereye][1])
		if u >= 0 and v >= 0:
			var g := sk.global_transform * sk.get_bone_global_pose(u)
			var son := sk.global_transform * sk.get_bone_global_pose(v).origin
			return Transform3D(g.basis.orthonormalized(), g.origin.lerp(son, pay))
	var r := kim.rig
	var ek: Node3D = {"sol_kol": r.arm_l, "sag_kol": r.arm_r, "sol_bacak": r.leg_l, "sag_bacak": r.leg_r}[nereye]
	return Transform3D(ek.global_basis.orthonormalized(), ek.global_transform * Vector3(0, -(0.3 if nereye.ends_with("kol") else 0.42) * pay, 0))


static func nokta(kim: Person, nereye: String) -> Vector3:
	return _uzuv(kim, nereye).origin


func _kare(_k: float) -> void:
	var u := _uzuv(kisi, yer, float(a["pay"]))
	if not _bagli:
		_bagli = true
		var ol := float(a["boy"]) / AG_BOY
		var dik := Vector3.UP if absf(yon.y) < 0.95 else Vector3.RIGHT
		_bag = u.affine_inverse() * Transform3D(Basis.looking_at(-yon, dik) * Basis.from_scale(Vector3(1, 1, ol)),
			u.origin + yon * (float(a["gomulu"]) - AG_UC * ol))
		ok.visible = true
	ok.global_transform = u * _bag
	if a["tut"]:
		_tut(u.origin)


func _tut(yara: Vector3) -> void:
	var r := kisi.rig
	var tutar: bool = r != null and r.lock == 0
	var sol: bool = not yer.begins_with("sol")
	kisi._uzan_w = move_toward(kisi._uzan_w, 1.0 if tutar else 0.0, TUT_HIZ * get_process_delta_time())
	if not tutar:
		return
	kisi._uzan_sol = sol
	kisi._uzan_hedef = yara + kisi.global_basis * Vector3(0, 0, 0.05)
	Rig.reach(r.arm_l if sol else r.arm_r, r.elbow_l if sol else r.elbow_r, kisi._uzan_hedef, Vector3.DOWN)

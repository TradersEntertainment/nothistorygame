extends Node3D
## OMUZDA YARALI: oyuncu yerdeki bir kişiyi sırtlar. Omzundaki, yerdekinin kendisidir (yüzü, giysisi aynı): çizmeleri önünde
## sallanır, bacakları sağ omuzdan geri uzanır, sol el baldırını tutar; adımda salınır (Carry), yürüyüş ağırlaşır.
##   var y := preload("res://scripts/player/omuzda_yarali.gd").al(player, yarali)      # yarali: Person ya da Soldier
##   y.birak(yer)      # yere, yüzü oyuncuya dönük oturur; yer verilmezse oyuncunun önüne   ·   player.speed_mult geri gelir
## Ayarlar: "hiz" (yürüyüş çarpanı), "agirlik" (Carry, 0..1), "yer" (kamera yereli duruş), "tut" (sol elin kavradığı nokta, kişi
## yereli), "iste" (bırakılınca yapacağı iş).

const AYAR := {
	"hiz": 0.75,
	"agirlik": 1.0,
	"yer": Transform3D(Basis(Vector3(0.924, 0.0, -0.382), Vector3(0.37, 0.245, 0.896), Vector3(0.094, -0.97, 0.226)), Vector3(-0.03, -0.47, -1.02)),
	"tut": Vector3(-0.1, 0.42, -0.1),
	"iste": "sit_ground",
}
const PATH := "res://scripts/player/omuzda_yarali.gd"
const IM := ["no_talk", "no_audit", "climber", "no_turn", "no_rally"]

var ayar := {}
var oyuncu: Player
var kisi: Node3D                 # yerdeki (gizli bekler)
var _hiz_once := 1.0


static func al(p_oyuncu: Player, p_kisi: Node3D, p_ayar := {}) -> Node3D:
	var n: Node3D = (load(PATH) as GDScript).new()
	n.name = "OmuzdaYarali"
	n.set("oyuncu", p_oyuncu)
	n.set("kisi", p_kisi)
	var a := AYAR.duplicate(true)
	a.merge(p_ayar, true)
	n.set("ayar", a)
	p_oyuncu.camera.add_child(n)
	n.call("_al")
	return n


func _al() -> void:
	var es := _esi()
	for m: String in IM:
		es.set_meta(m, true)
	var gd := kisi.get_node_or_null("GDeri")
	if gd != null and str(gd.get("ad")) != "":      # kişi modeli komşulara göre seçilir: söylenmezse omuzda başka biri olurdu
		es.set_meta("gderi_model", gd.get("ad"))
	for m: String in ["gderi_tip", "gderi_tohum"]:
		if kisi.has_meta(m):
			es.set_meta(m, kisi.get_meta(m))
	var yer: Transform3D = ayar["yer"]
	es.transform = yer
	add_child(es)
	kisi.visible = false
	oyuncu.show_remote(false)
	oyuncu.sol_tut(yer * (ayar["tut"] as Vector3), yer.basis.y)
	_hiz_once = oyuncu.speed_mult
	oyuncu.speed_mult = _hiz_once * float(ayar["hiz"])
	Carry.attach(oyuncu, self, {"weight": float(ayar["agirlik"])})
	Audio.sfx("land_pot", -10.0, 0.6)


## Yerdekinin ikizi: kişinin türü ve giysisi aynı
func _esi() -> Node3D:
	if kisi is Person:
		return Person.new((kisi as Person).gderi_p)
	if kisi is Soldier:
		var s := kisi as Soldier
		return Soldier.new(s.coat, "stand", s.hat)
	return kisi.duplicate() as Node3D


func birak(yer := Vector3.INF) -> void:
	if is_instance_valid(oyuncu):
		oyuncu.free_hold = Vector3.INF
		oyuncu.speed_mult = _hiz_once
		if yer == Vector3.INF:
			var on := -oyuncu.global_basis.z
			yer = oyuncu.global_position + Vector3(on.x, 0, on.z).normalized() * 1.5
	if is_instance_valid(kisi):
		kisi.global_position = yer
		if kisi.has_method("face_toward") and is_instance_valid(oyuncu):
			kisi.call("face_toward", oyuncu.global_position)
		kisi.visible = true
		if kisi is Person:
			(kisi as Person).set_activity(String(ayar["iste"]))
		elif kisi.get("rig") != null:
			(kisi.get("rig") as Rig).activity = String(ayar["iste"])
	Audio.sfx("land_pot", -10.0, 0.6)
	queue_free()

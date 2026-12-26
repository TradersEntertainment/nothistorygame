extends Node3D
## Meşe takoz: yerde durur; oyuncu iki eliyle alıp tekerin önüne koyar, ya da bir adam kucağında getirir. Teker dayanınca araba durur.
## Kur: `var t := Takoz.kur(self, yer, {"yaw": 35.0})`. Sonra `al(player)`, `koy(yer, egim, yaw)`, `birak(yer)`, `cek(yer)`; adam: `await Takoz.getir(kisi, hedef, ayar)`.
## Ayarlar: yaw, yatis (derece), boy (ölçek). Kendisi kural bilmez: ne zaman alınacağına, tekerin nerede olduğuna çağıran karar verir.

const TEKER_PAY := 0.38      # tekerin yere bastığı yer, takozun ortasına bu kadar kala durur
const EL_YER := Vector3(0.0, -0.31, -0.64)      # taşırken takozun ortası, kameraya göre
const EL_EGIM := 0.22                            # üstü biraz oyuncuya dönük (radyan)

var elde := false
var _p: Player


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/level/takoz.gd").new()
	n.name = "Takoz"
	n.position = yer
	n.rotation_degrees = Vector3(ayar.get("yatis", 8.0), ayar.get("yaw", 0.0), 0)
	host.add_child(n)
	EsyaModel.k38_el(n, "takoz", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * float(ayar.get("boy", 1.1))), Vector3(0, 0.125, 0)))
	return n


func al(p: Player) -> void:
	elde = true
	_p = p
	reparent(p.camera)
	# İki avuç takozun iki ucunda: model ortasından tutulmuyordu, sağ el odunun içinde kayboluyordu
	var kb := kutu()
	var b := Basis(Vector3.RIGHT, EL_EGIM) * Basis(Vector3.UP, PI * 0.5)
	create_tween().tween_property(self, "transform", Transform3D(b, EL_YER - b * kb.get_center()), 0.25)
	var uc := Vector3(kb.size.z * 0.5 + 0.015, 0, 0)
	p.avuclarla(EL_YER - uc + Vector3(0, -0.05, 0.03), EL_YER + uc + Vector3(0, -0.05, 0.03))
	p.hiz_ver("takoz", 0.85)
	Audio.sfx("land_pot", -10.0, 0.7)


## Modelin kutusu (takozun kendi yerelinde)
func kutu() -> AABB:
	var ters := global_transform.affine_inverse()
	var kb := AABB()
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.mesh:
			var a: AABB = ters * m.global_transform * m.get_aabb()
			kb = a if kb.size == Vector3.ZERO else kb.merge(a)
	return kb


func _elden(host: Node) -> void:
	if elde:
		elde = false
		_p.release_both()
		_p.hiz_al("takoz")
	if get_parent() != host:
		reparent(host)


## Tekerin önüne: ince ucu -Z'ye (yaw 0) bakar, eğim yolun eğimi (radyan)
func koy(host: Node, yer: Vector3, egim := 0.0, yaw := 0.0) -> void:
	_elden(host)
	var a := global_position
	var y0 := rotation.y
	create_tween().tween_method(func(k: float) -> void:
		global_position = a.lerp(yer, k) + Vector3(0, 0.15 * sin(PI * k), 0)
		rotation = Vector3(egim * k, lerp_angle(y0, yaw, k), 0), 0.0, 1.0, 0.3)
	Audio.sfx("land_pot", -6.0, 0.7)


func birak(host: Node, yer: Vector3) -> void:
	_elden(host)
	var tw := create_tween().set_parallel()      # elden yere düşer (bir karede yere geçiyordu)
	tw.tween_property(self, "global_position", yer, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation", Vector3(0, 0.5, 0), 0.28)
	tw.chain().tween_callback(func() -> void: Audio.sfx_at("land_pot", self, -4.0, 0.7))


## Yük ipe geçince tekerin önünden çekilir
func cek(yer: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(self, "global_position", yer, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "rotation", Vector3(0.1, rotation.y + 0.7, 0), 0.55)
	Audio.sfx("wood_creak", -4.0, 1.2)


## Adam kucağında yeni bir takozla `hedef()` yerine koşar (yer yürürken değişebilir). Döner: takoz (hâlâ adamın kucağında).
## ayar: hiz, zemin(x, z) -> y
static func getir(kisi: Node3D, hedef: Callable, ayar := {}) -> Node3D:
	if kisi.has_method("set_activity"):
		kisi.call("set_activity", "")
	Stage.grip_release(kisi)
	var n := kur(kisi, Vector3(0, 0.86, 0.36), {"yaw": 90.0, "yatis": 0.0})
	Stage.grip_hold(kisi, n, [Vector3(0, 0.08, 0.2), Vector3(0, 0.08, -0.2)])
	for k in 3:
		var y: Vector3 = hedef.call()
		if (kisi.global_position - y).slide(Vector3.UP).length() > 0.5:
			await Stage.approach(kisi, y, 0.0, ayar.get("hiz", 3.0), Vector3.ZERO, ayar.get("zemin", Callable()))
		if n.get_parent() != kisi:      # vazgec() elinden aldı
			return null
	Stage.grip_release(kisi)
	return n


## Getiren adama artık gerek kalmadı (oyuncu yetişti): takozu ellerinden yere bırakır
static func vazgec(kisi: Node3D, host: Node, yer: Vector3) -> void:
	for n in kisi.get_children():
		if n.has_method("birak") and n.has_method("kutu"):
			Stage.grip_release(kisi)
			n.call("birak", host, yer)

extends Node
## Dok: oyuncunun gösterdiği şişe (Player.show_prop) hedefin üstüne eğilir, içindeki incecik akıp hedefe düşer, sonra doğrulur.
## Kurulum: player.show_prop("cologne", 3.6); Dok.kur(player, kapagin_yeri)      # beklemek için: await Dok.kur(…).bitti
## Ayarlar (AYAR): bekle (şişe elde görünene dek), el (bileğin kameradaki yeri), egim (ağzın yere bakması, 0–1), sn (akma), damla (m), ses
##   Kol omuzdan uzanır, şişe ön kolun burgusuyla eğilir: eşyayı tek başına döndürmek kolu ters çeviriyordu.

signal bitti

const SagTut := preload("res://scripts/player/sag_tut.gd")
const AYAR := {"bekle": 0.7, "el": Vector3(0.08, 0.0, -0.38), "egim": 0.34, "sn": 1.6, "damla": 0.008, "adet": 56, "ses": ["splash", -20.0, 1.8]}
const DON_SN := 0.45
const BURGU_EN := 165          # ön kolun en çok burgusu (derece)

var player: Player
var hedef := Vector3.ZERO
var a := {}
var _sise: Node3D
var _el0: Transform3D
var _bag: Transform3D          # şişenin eldeki yeri


static func kur(oyuncu: Player, nereye: Vector3, ayar := {}) -> Node:
	var d := new()
	d.name = "Dok"
	d.player = oyuncu
	d.hedef = nereye
	d.a = AYAR.merged(ayar, true)
	oyuncu.add_child(d)
	return d


func _ready() -> void:
	await get_tree().create_timer(0.05 if Stage.fast() else float(a["bekle"]), false).timeout
	_sise = player._prop_item
	if is_instance_valid(_sise) and player.hand != null and not Stage.fast():
		_el0 = player.hand.transform
		_bag = _el0.affine_inverse() * _sise.transform
		await _dok()
	bitti.emit()
	queue_free()


## Bilek w'de, kol omuzdan uzanmış, ön kol b derece burulmuşken şişenin yeri
func _poz(w: Vector3, b: float) -> Transform3D:
	var z := (SagTut.OMUZ - w).normalized()
	var q := Quaternion((_el0.basis * Vector3.BACK).normalized(), z)
	return Transform3D(Basis(z, deg_to_rad(b)) * Basis(q) * _el0.basis, w) * _bag


## Ağzı yeterince yere bakana dek burulur (bakış açısına göre değişir)
func _burgu() -> int:
	var asagi := player.camera.global_basis.inverse() * Vector3.DOWN
	for b in range(0, BURGU_EN, 5):
		if _poz(a["el"], b).basis.y.normalized().dot(asagi) >= float(a["egim"]):
			return b
	return BURGU_EN


func _git(k0: float, k1: float, b: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(_sise):
			_sise.transform = _poz(_el0.origin.lerp(a["el"], smoothstep(0.0, 0.8, k)), b * smoothstep(0.15, 1.0, k)), k0, k1, DON_SN)
	await tw.finished


func _dok() -> void:
	var b := _burgu()
	await _git(0.0, 1.0, b)
	if not is_instance_valid(_sise):
		return
	var s: Array = a["ses"]
	Audio.sfx(s[0], s[1], s[2])
	var p := Vfx._drop_particles(self, a["adet"], a["damla"])
	p.top_level = true
	p.spread = 2.0
	p.gravity = Vector3(0, -9.8, 0)
	var kb: AABB = SagTut.kutu(_sise)
	var agiz := _sise.to_global(Vector3(kb.get_center().x, kb.end.y, kb.get_center().z))
	var t := sqrt(2.0 * maxf(0.05, agiz.y - hedef.y) / 9.8)
	var hiz := Vector3(hedef.x - agiz.x, 0, hedef.z - agiz.z) / t
	p.global_position = agiz
	p.lifetime = t
	p.direction = hiz.normalized() if hiz.length() > 0.05 else Vector3.DOWN
	p.initial_velocity_min = hiz.length() * 0.96
	p.initial_velocity_max = hiz.length() * 1.04
	p.emitting = true
	await get_tree().create_timer(float(a["sn"]), false).timeout
	p.emitting = false
	if is_instance_valid(_sise):
		await _git(1.0, 0.0, b)
	await get_tree().create_timer(t, false).timeout

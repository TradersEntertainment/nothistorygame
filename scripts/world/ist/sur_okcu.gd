extends "res://scripts/npc/archer_loop.gd"
## Haliç surunun okçusu (18B, yeni set): iki atış arasında dimdik beklemez, mazgala yaslanıp karşı kıyıyı gözler. Yalnız hareket;
## atışın zamanı ve oku ortak döngüden gelir.

const EL := -0.46      # üst kolun açısı: el mazgal taşının üstüne değer (ortak duruşta 15 cm havada kalıyordu)
var _w := 0.0


func _process(delta: float) -> void:
	super(delta)
	var p := get_parent() as Person
	if p == null or p.rig == null:
		return
	if _state == "rest" and p.rig.activity == "":
		p.rig.activity = "push"
	_w = move_toward(_w, 1.0 if _state == "rest" else 0.0, delta * 2.5)
	if _w > 0.0 and p.rig.arm_l and p.rig.arm_r:      # Person bu karede duruşu yazdı; çocuk ondan sonra çalışır
		for a: Node3D in [p.rig.arm_l, p.rig.arm_r]:
			a.rotation.x = lerpf(a.rotation.x, EL, _w)
		p.rig.body.rotation.x = lerpf(p.rig.body.rotation.x, 0.17, _w)

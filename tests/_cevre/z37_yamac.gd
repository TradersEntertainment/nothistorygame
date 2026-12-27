extends Node3D
## 37o yüklenme yolu, yalnız set ve devrilmiş üç fıçı: oyuncu yamacın beş ayrı yerinden W ile işarete dümdüz yürür (bassiz.sh ile).
## Yükseklik ızgarası, eğim ve her yürüyüşün izi "ZY" satırlarında.
const Mutfak_ := preload("res://scripts/level/mutfak.gd")
const YamacIsareti := preload("res://scripts/level/yamac_isareti.gd")
const BZ := 16.6
var sur
var pl: Player

func _yer(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, -9.0, z), 1, [pl.get_rid()] if pl else [])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"].y if not h.is_empty() else -9.0

func _ready() -> void:
	sur = SurSet.sec("37o", false)
	var w := SurSetSahne.al(self, sur, {"dolgu": 0.0, "kalas": false, "hendek_bolme": false, "gun_gate": true, "gun_gate_ayrinti": true})
	w.set_repair(2)
	for i in 4:
		await get_tree().physics_frame
	for k in 5:      # 0 ve 4 ayakta, 1-3 devrilmiş
		var b := Node3D.new()
		add_child(b)
		Mutfak_.fici(b, Vector3.ZERO, k * 67.0, 1.16)
		var yer: Vector2 = {2: Vector2(2.15, 2.5), 1: Vector2(-2.35, 2.7), 3: Vector2(3.0, 3.1)}.get(k, Vector2(-2.8 + k * 1.4, 0))
		var p := Vector3(yer.x, 0, BZ + yer.y)
		p.y = _yer(p.x, p.z) + (0.4 if k in [1, 2, 3] else 0.0)
		b.position = p
		if k in [1, 2, 3]:
			b.rotation = Vector3(PI * 0.5 + atan2(_yer(p.x, p.z) - _yer(p.x, p.z + 1.0), 1.0), signf(yer.x) * 0.45, 0)
		print("ZY fici %d %s carp=%d" % [k, p.snappedf(0.01), b.find_children("*", "CollisionShape3D", true, false).size()])
	pl = Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, _yer(0, 22) + 0.1, 22)
	pl.frozen = false
	pl.enable_climb([Rect2(-32.0, 14.0, 64.0, 98.0)])
	for i in 3:
		await get_tree().physics_frame
	for zi in range(0):
		var sat := "ZY z%.1f " % (zi * 0.5)
		for xi in range(-14, 9):
			sat += "%5.1f" % _yer(xi * 0.5, zi * 0.5)
		print(sat)
	for b: Vector2 in [Vector2(-5, 20), Vector2(-5.3, 18.5), Vector2(-3.5, 22), Vector2(0, 23), Vector2(5, 20), Vector2(5.2, 18.5), Vector2(-9, 19), Vector2(9, 21)]:
		await _yuru(b)
	get_tree().quit()

func _yuru(b: Vector2) -> void:
	pl.global_position = Vector3(b.x, _yer(b.x, b.y) + 0.1, b.y)
	pl.velocity = Vector3.ZERO
	var iz := ""
	var t := 0.0
	var ara := 0.0
	Input.action_press("move_forward")
	while t < 9.0:
		await get_tree().physics_frame
		pl.frozen = false
		pl.hp = 100.0
		var dt := get_physics_process_delta_time()
		t += dt
		ara -= dt
		var h: Vector3 = YamacIsareti.yer(pl.global_position, Vector3(0, 0, BZ - 0.2), Vector3(0, 0, BZ + 6.9), 2.2) - pl.global_position
		pl.rotation.y = atan2(-h.x, -h.z)
		if ara <= 0.0:
			ara = 0.8
			var car := []
			for i in pl.get_slide_collision_count():
				var c := pl.get_slide_collision(i)
				var o := c.get_collider() as Node
				car.append("%s/%s n%s" % [o.get_parent().name if o else "?", o.name if o else "?", c.get_normal().snappedf(0.1)])
			iz += "\nZY   %.1f %s yer=%s %s" % [t, pl.global_position.snappedf(0.1), pl.is_on_floor(), str(car).left(210)]
		if pl.global_position.z < BZ + 3.0 and absf(pl.global_position.x) < 3.2:
			iz += "\nZY   VARDI %.1f sn %s" % [t, pl.global_position.snappedf(0.1)]
			break
	Input.action_release("move_forward")
	print("ZY yuru %s%s" % [b, iz])

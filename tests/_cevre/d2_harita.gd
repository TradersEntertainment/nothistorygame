extends Node3D
## Bassiz: ordugâhın (43o) ve Petrion'un (39o) dolu yerlerinin kaba haritası (1 m kare; # dolu, . açık)
func _ready() -> void:
	var kip := OS.get_cmdline_user_args()
	if "petrion" in kip:
		await _petrion()
	else:
		var day := CampDay.al(self, {})
		for i in 90:
			await get_tree().physics_frame
		print("yolda ", day.in_world)
		_harita(-30, 28, -58, 30, func(x: float, z: float) -> float: return CampDay.height(x, z))
	get_tree().quit()


func _harita(x0: int, x1: int, z0: int, z1: int, y: Callable) -> void:
	var uz := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.35
	k.height = 1.1
	q.shape = k
	q.collision_mask = 1
	for z in range(z0, z1 + 1):
		var s := ""
		for x in range(x0, x1 + 1):
			q.transform = Transform3D(Basis(), Vector3(x, float(y.call(x, z)) + 1.0, z))
			var d := false
			for h: Dictionary in uz.intersect_shape(q, 6):
				var c: Node = h["collider"]
				if c is StaticBody3D and not str(c.name).begins_with("Interact"):
					d = true
			s += "#" if d else ("+" if x == 0 or z % 10 == 0 else ".")
		print("%4d %s" % [z, s])


func _petrion() -> void:
	var p: Node3D = load("res://scripts/level/petrion.gd").new()
	add_child(p)
	for i in 60:
		await get_tree().physics_frame
	var uz := get_world_3d().direct_space_state
	for z in range(-86, 22, 2):
		var s := "%4d " % z
		for x in [-3.0, 0.0, 3.0]:
			var r := uz.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 14, z), Vector3(x, -20, z), 1))
			s += "%7.2f" % (r["position"].y if not r.is_empty() else -99.0)
		print(s)

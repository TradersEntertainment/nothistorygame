extends Node3D
## Oyuncunun durabildiği yerler: kapsül çarpışmasıyla 0,2 m ızgarada, girişten taşırma
func _ready() -> void:
	var g := Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	for i in 8:
		await get_tree().physics_frame
	var s := CapsuleShape3D.new()
	s.radius = 0.30
	s.height = 1.7
	var sp := get_world_3d().direct_space_state
	var bos := {}
	for ix in range(-20, 21):
		for iz in range(-15, 16):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = s
			q.collision_mask = 1
			q.transform.origin = Vector3(ix * 0.2, 0.95, iz * 0.2)
			if sp.intersect_shape(q, 1).is_empty():
				bos[Vector2i(ix, iz)] = true
	var kuy: Array[Vector2i] = [Vector2i(0, 10)]
	var gor := {}
	while not kuy.is_empty():
		var p: Vector2i = kuy.pop_back()
		if gor.has(p) or not bos.has(p):
			continue
		gor[p] = true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			kuy.append(p + d)
	for iz in range(-15, 16):
		var l := ""
		for ix in range(-20, 21):
			l += "#" if gor.has(Vector2i(ix, iz)) else ("o" if bos.has(Vector2i(ix, iz)) else ".")
		print("KARE %5.1f %s" % [iz * 0.2, l])
	get_tree().quit()

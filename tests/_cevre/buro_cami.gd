extends Node3D
## 2026 camisi: kurulma süresi, üçgen sayısı, meydandan kapıya yürünür mü (basamak eğimi), revakta takılan yer var mı. bassiz.sh ile
func _ready() -> void:
	load("res://scripts/level/durak26.gd").zemin(self)
	var t := Time.get_ticks_usec()
	load("res://scripts/level/durak26.gd").cami(self, Vector3(-104, 0, 1.6))
	print("CAMI kurulum_ms=%d" % ((Time.get_ticks_usec() - t) / 1000))
	var top := 0
	for m: MeshInstance3D in find_children("Ofis_*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			top += m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size() / 3
	print("CAMI ucgen=%d" % top)
	for k in 4:
		await get_tree().physics_frame
	for z: float in [1.6, -8.4, 6.6, 13.0]:
		var b := CharacterBody3D.new()
		var s := CollisionShape3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.32
		c.height = 1.75
		s.shape = c
		s.position.y = 0.875
		b.add_child(s)
		add_child(b)
		b.global_position = Vector3(-78, 0.2, z)
		for f in 420:
			b.velocity = Vector3(-3.0, b.velocity.y - 0.3 if not b.is_on_floor() else 0.0, 0)
			b.move_and_slide()
			await get_tree().physics_frame
		print("YURU z=%.1f son=%s yerde=%s" % [z, b.global_position, b.is_on_floor()])
		b.queue_free()
	get_tree().quit()

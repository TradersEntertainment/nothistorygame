extends Node3D
## Kontoskalion rıhtımının arkası: görünen yüzeyler (ağlardan ışınla) ile kiyi_surf. bassiz.sh res://tests/_cevre/ed_kont.tscn
const L := preload("res://scripts/world/liman1453.gd")

func _ready() -> void:
	var w := World1453.build(self, "slipway", [Rect2(-60, -160, 120, 170)], false)
	for i in 4:
		await get_tree().process_frame
	var g := HornWorld._my_nok(1670.0, 0.0)
	L._g = g
	var orta := L._n(0, 20)
	print("KONT g=%s my_y=%d" % [g, HornWorld._my_y.size()])
	var X := w.global_transform.affine_inverse()
	print("KONT w=%s" % w.global_transform)
	var n := 0
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		var ab: AABB = X * m.global_transform * m.get_aabb()
		if not ab.grow(0.5).intersects(AABB(orta - Vector3(45, 40, 45), Vector3(90, 80, 90))):
			continue
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := m.mesh.create_trimesh_shape()
		if sh == null:
			continue
		sh.backface_collision = false
		cs.shape = sh
		b.add_child(cs)
		b.collision_layer = 1 << (21 if String(m.name).begins_with("LimanTasi") else 20)
		print("KONT ag ", m.name, " ust=", m.get_parent().name, " bas=", m.visibility_range_begin, " son=", m.visibility_range_end)
		add_child(b)
		b.global_transform = m.global_transform
		b.set_meta("ad", String(m.name) if not String(m.name).begins_with("@") else String(m.get_parent().name) + "/" + String(m.name))
		n += 1
	print("KONT ag=%d" % n)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sp := get_world_3d().direct_space_state
	for si in 7:
		var s := -9.0 + si * 3.0
		var o := PackedStringArray()
		for wi in 17:
			var ww := 12.0 + wi * 0.75
			var p := L._n(s, ww)
			var q := PhysicsRayQueryParameters3D.create(w.global_transform * (p + Vector3(0, 30, 0)), w.global_transform * (p - Vector3(0, 20, 0)), 1 << 20)
			q.hit_back_faces = false
			var h := sp.intersect_ray(q)
			q.collision_mask = 1 << 21
			var h2 := sp.intersect_ray(q)
			var dk := "-" if h2.is_empty() else "%.1f" % (X * (h2["position"] as Vector3)).y
			o.append("%.1f:%.1f/" % [ww, L._yer(s, ww)] + dk + "/" + ("%s" % ("yok" if h.is_empty() else "%.1f%s" % [(X * (h["position"] as Vector3)).y, String((h["collider"] as Node).get_meta("ad")).substr(0, 7)])))
		print("KONT s=%.0f  %s" % [s, "  ".join(o)])
	get_tree().quit()

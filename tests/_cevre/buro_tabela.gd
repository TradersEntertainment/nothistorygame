extends Node3D
## Hırdavat dükkânının tabelası: yazılar sahnede mi, önünü kapatan yüz var mı. bassiz.sh ile
func _ready() -> void:
	var h: Node3D = load("res://scripts/level/hardware_store.gd").new()
	add_child(h)
	for k in 5:
		await get_tree().process_frame
	for l: Label3D in h.find_children("*", "Label3D", true, false):
		print("YAZI '%s' gor=%s yer=%s px=%.4f katman=%d uzak=%.1f" % [l.text.left(24), l.is_visible_in_tree(), l.global_position, l.pixel_size, l.layers, l.visibility_range_end])
	# tabela önündeki yüzler: x 0,7 y 3,9 noktasından geçen, z > 0 üçgenler
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var f := m.mesh.get_faces()
		var enb := -INF
		for i in range(0, f.size(), 3):
			var t = Geometry3D.ray_intersects_triangle(Vector3(0.7, 3.9, 5.0), Vector3(0, 0, -1), m.global_transform * f[i], m.global_transform * f[i + 1], m.global_transform * f[i + 2])
			if t != null:
				enb = maxf(enb, (t as Vector3).z)
		if enb > -1.0:
			print("YUZ %s z=%.3f" % [h.get_path_to(m), enb])
	get_tree().quit()

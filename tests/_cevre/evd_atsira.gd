extends Node3D
func _ready() -> void:
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var hf := func(x: float, z: float) -> float: return z * 0.25
	Scenery.camp(self, Vector3.ZERO, 20.0, 90.0, 20, [], hf, 1705, true)
	print("EVD camp ms=", Time.get_ticks_msec() - t0)
	for c in get_children():
		if c is MultiMeshInstance3D and (c.name.begins_with("Hayvan") or (c as MultiMeshInstance3D).visibility_range_begin > 100.0):
			var m := (c as MultiMeshInstance3D).multimesh
			print("EVD %s n=%d ucgen=%d %.0f-%.0f kutu=%s kati=%d" % [c.name, m.instance_count, m.mesh.get_faces().size() / 3, c.visibility_range_begin, c.visibility_range_end, c.custom_aabb, c.get_child_count()])
	get_tree().quit()

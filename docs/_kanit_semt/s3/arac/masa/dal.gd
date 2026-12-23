extends Node3D
# dal.gd: bir şehir eserinin (id) kademesine göre çocuklarını listeler
func _ready() -> void:
	var id := "langa"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("id="): id = a.substr(3)
	var d = IstDunya.build(self)
	for i in 30: await get_tree().process_frame
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]) != id: continue
		print("DAL ", id, " pos=", it["pos"], " yaw=", it["yaw"], " k=", it["k"], " anahtar=", it.keys())
		var h: Node3D = it["holder"]
		var ters := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"]).affine_inverse()
		for n in h.find_children("*", "GeometryInstance3D", true, false):
			var g: Node3D = n
			var m = n.multimesh.mesh if n is MultiMeshInstance3D else (n.mesh if n is MeshInstance3D else null)
			var y := (ters * g.global_transform).origin
			print("DAL %s %s yer=%s olcek=%s kutu=%s n=%s mal=%s" % [h.get_path_to(n), m.get_class() if m else "-", y.snapped(Vector3.ONE*.01), g.global_transform.basis.get_scale().snapped(Vector3.ONE*.01), m.get_aabb().size.snapped(Vector3.ONE*.01) if m else "-", n.multimesh.instance_count if n is MultiMeshInstance3D else 1, str(n.material_override).left(30)])
	print("DAL BITTI")
	get_tree().quit()

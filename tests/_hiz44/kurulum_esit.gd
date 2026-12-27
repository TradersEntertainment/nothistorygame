extends Node
## Bölüm kurulumunun eşitliği: çarpışma şekilleri, çoğaltılmış nesneler ve zemin aşınma maskesi tek satırlık özetlere dökülür.
## godot --headless --fixed-fps 60 --path . res://tests/_hiz44/kurulum_esit.tscn -- --bolum=43o --dok=<dosya>
## Eski ve yeni ağacın dökümleri `diff` ile kıyaslanır.

func _ready() -> void:
	var b := "43o"
	var dok := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			b = a.trim_prefix("--bolum=")
		elif a.begins_with("--dok="):
			dok = a.trim_prefix("--dok=")
	seed(1453)
	var s: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(s)
	for i in 30:
		await get_tree().process_frame
	var r: Array[String] = []
	for n in s.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape == null:
			continue
		var h := ""
		if cs.shape is ConvexPolygonShape3D:
			h = "kabuk %d %d" % [(cs.shape as ConvexPolygonShape3D).points.size(), hash((cs.shape as ConvexPolygonShape3D).points)]
		elif cs.shape is ConcavePolygonShape3D:
			h = "ag %d" % hash((cs.shape as ConcavePolygonShape3D).get_faces())
		elif cs.shape is BoxShape3D:
			h = "kutu %s" % var_to_str((cs.shape as BoxShape3D).size)
		else:
			h = cs.shape.get_class()
		r.append("S %s %s" % [h, var_to_str(cs.global_transform) if cs.is_inside_tree() else ""])
	for n in s.find_children("*", "MultiMeshInstance3D", true, false):
		var m := (n as MultiMeshInstance3D).multimesh
		if m != null and m.mesh != null:
			r.append("M %d %d %d %d %s %s %s" % [m.instance_count, hash(n.get_meta("xforms", [])), hash(m.mesh.get_faces()) if m.mesh is ArrayMesh else 0, m.mesh.get_faces().size(), m.mesh.resource_path, m.mesh.resource_name, var_to_str(m.mesh.get_aabb())])
	for n in s.find_children("*", "MeshInstance3D", true, false):
		var me := (n as MeshInstance3D).mesh
		if me != null:
			r.append("A %s %s" % [me.get_class(), var_to_str(me.get_aabb())])
	r.sort()
	var z = load("res://scripts/level/zemin.gd").get("_sahne")
	if z is Dictionary:
		for k in (z as Dictionary):
			var v = z[k]
			r.append("Z %s %s" % [k, str(hash((v as Image).get_data())) if v is Image else (str(hash(v)) if v is PackedByteArray or v is PackedFloat32Array else "-")])
	var f := FileAccess.open(dok, FileAccess.WRITE)
	f.store_string("\n".join(r) + "\n")
	f.close()
	print("KURULUM %s satir=%d ozet=%d" % [b, r.size(), hash(r)])
	get_tree().quit()

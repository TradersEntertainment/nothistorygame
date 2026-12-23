extends Node3D
## başsız: verilen v2 noktalarının çevresindeki çizimler. nokta=ad:x:z:r,…
var ay := {}
func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: ay[kv[0]] = kv[1]
	var P: Array = []
	for q: String in String(ay["nokta"]).split(","): P.append(q.split(":"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.global_position = Vector3(float(P[0][1]), 30, float(P[0][2]))
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	var d = IstDunya.build(self, false, cam.global_position)
	d.izle = cam
	for q in P:
		var x := float(q[1]); var z := float(q[2]); var r := float(q[3])
		cam.global_position = Vector3(x, IstGeo.h(x, z) + 1.7, z)
		for i in 240: await get_tree().process_frame
		for n: VisualInstance3D in d.find_children("*", "VisualInstance3D", true, false):
			if n.layers == 0 or not n.is_visible_in_tree(): continue
			var yol := String(d.get_path_to(n)).right(110)
			if n is MultiMeshInstance3D:
				if n.multimesh == null or n.multimesh.mesh == null: continue
				var k := 0; var en := 1e9
				for i in n.multimesh.instance_count:
					var o: Vector3 = (n.global_transform * n.multimesh.get_instance_transform(i)).origin
					var u := Vector2(o.x - x, o.z - z).length()
					if u < r: k += 1
					en = minf(en, u)
				if k > 0:
					var b: AABB = n.multimesh.mesh.get_aabb()
					print("CEVRE %s MM %d/%d en=%.1f boy=%.1fx%.1fx%.1f %s mal=%s ag=%s" % [q[0], k, n.multimesh.instance_count, en, b.size.x, b.size.y, b.size.z, yol, _mal(n), n.multimesh.mesh.resource_path.get_file()])
			elif n is MeshInstance3D and n.mesh != null:
				var b: AABB = n.global_transform * n.mesh.get_aabb()
				if b.size.x > 90 or b.size.z > 90: continue
				if b.grow(0.3).has_point(Vector3(x, clampf(b.get_center().y, b.position.y, b.end.y), z)) :
					print("CEVRE %s M boy=%.1fx%.1fx%.1f y=%.1f %s mal=%s" % [q[0], b.size.x, b.size.y, b.size.z, b.position.y - IstGeo.h(x, z), yol, _mal(n)])
	print("CEVRE BITTI")
	get_tree().quit()
func _mal(n) -> String:
	var m: Material = n.material_override
	if m == null: m = (n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh).surface_get_material(0)
	if m is ShaderMaterial: return m.shader.resource_path.get_file() if m.shader != null else "?"
	if m is StandardMaterial3D: return "std " + m.albedo_color.to_html(false)
	return str(m)

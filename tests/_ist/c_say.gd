extends Node3D
## Çalışma sondası (teslim edilmez): kameradan görünen çizim ve üçgen, öbek öbek (başsız tahmin; gölge geçişi sayılmaz)
var dunya: Node3D
func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var cam := Camera3D.new()
	cam.far = 30000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	IstSehir.on_pisirme = false
	IstDunya.butce_us = 3000000
	dunya = IstDunya.build(self, false, Vector3(0, 40, 0))
	dunya.izle = cam
	var sec := Array(String(arg.get("sec", "")).split(",", false))
	for k: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(arg["kamera"])):
		if not sec.is_empty() and not sec.any(func(s: String) -> bool: return String(k["ad"]).ends_with(s)):
			continue
		cam.fov = 70.0
		var p := IstGeo.w2(float(k["e"]), float(k["n"]))
		cam.global_position = Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + float(k.get("goz", 1.65)), p.y)
		var a := deg_to_rad(float(k["yon"]))
		cam.look_at(cam.global_position + Vector3(sin(a), tan(deg_to_rad(float(k.get("egim", 0.0)))), -cos(a)) * 10.0, Vector3.UP)
		for t in 60:
			await get_tree().process_frame
			var sh := IstSehir.active
			sh._last_cam = Vector3.INF
			for q in 400:
				sh._process(0.0)
				if sh._queue.is_empty():
					break
			if t > 6 and sh._queue.is_empty() and int(dunya.olcum()["isler"]) == 0:
				break
		var pl := cam.get_frustum()
		var o := {}
		var par := {}
		for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree() or g.layers == 0:
				continue
			var ab := g.global_transform * g.get_aabb()
			var c := ab.get_center()
			var u := c.distance_to(cam.global_position)
			if (g.visibility_range_begin > 0.0 and u < g.visibility_range_begin) or (g.visibility_range_end > 0.0 and u > g.visibility_range_end):
				continue
			var ic := true
			for q: Plane in pl:
				var en := ab.position + Vector3(ab.size.x if q.normal.x < 0 else 0.0, ab.size.y if q.normal.y < 0 else 0.0, ab.size.z if q.normal.z < 0 else 0.0)
				if q.is_point_over(en):
					ic = false
					break
			var yol := String(dunya.get_path_to(g)).split("/")
			var ad := yol[0]
			if yol.size() > 2 and yol[1] == "Semt":
				ad = "Semt/" + yol[2]
			elif yol.size() > 1:
				ad = yol[0] + "/" + (yol[1].rstrip("0123456789@_-") if yol[1].begins_with("Ist_") or yol[1].begins_with("@") else yol[1])
				if yol.size() > 2 and yol[1] == "IstMahalleDoku":
					ad += "/" + yol[2].rstrip("0123456789@_-")
			if not o.has(ad):
				o[ad] = [0, 0, 0, 0]
			var ms := 0
			var tr := 0
			var m: Mesh = null
			var kac := 1
			if g is MeshInstance3D:
				m = (g as MeshInstance3D).mesh
			elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
				m = (g as MultiMeshInstance3D).multimesh.mesh
				kac = (g as MultiMeshInstance3D).multimesh.instance_count
			if m != null:
				ms = m.get_surface_count()
				if m is ArrayMesh:
					for si in ms:
						var ni := (m as ArrayMesh).surface_get_array_index_len(si)
						tr += (ni if ni > 0 else (m as ArrayMesh).surface_get_array_len(si)) / 3
			if ic:
				o[ad][0] += ms
				o[ad][1] += tr * kac
			if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and u < 200.0 + ab.size.length() * 0.5:
				o[ad][2] += ms
				o[ad][3] += tr * kac
		var ks := o.keys()
		ks.sort_custom(func(x, y): return o[x][0] > o[y][0])
		var s := "SAY %s" % k["ad"]
		for q in ks.slice(0, 16):
			s += "\n     %-40s cizim=%d ucgen=%d golge=%d/%d" % [q, o[q][0], o[q][1], o[q][2], o[q][3]]
		print(s)
	get_tree().quit()

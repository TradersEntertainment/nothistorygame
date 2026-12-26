extends Node3D
## 37o gediginde z 13.6–16.6, |x|<4 icinde gorunen aglari listeler (bassiz.sh ile)
func _ready() -> void:
	var sur := SurSet.sec("37o", false)
	var w := SurSetSahne.al(self, sur, {"dolgu": 0.0, "kalas": false, "hendek_bolme": false, "gun_gate": true, "gun_gate_ayrinti": true})
	w.set_repair(6)
	print("ZB z0=%.2f z1=%.2f" % [sur.dis_sur_z0(), sur.dis_sur_z1()])
	_tara(w, "hemen")
	await get_tree().create_timer(3.0).timeout
	_tara(w, "sonra")
	get_tree().quit()

func _tara(w: Node, ad: String) -> void:
	var kutu := AABB(Vector3(-3.6, 1.35, 13.8), Vector3(7.2, 2.6, 2.6))
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var g := m.global_transform
		if not (g * m.get_aabb()).intersects(kutu):
			continue
		for si in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(si)
			if a.is_empty():
				print("ZB bos ", m.name)
				continue
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix = a[Mesh.ARRAY_INDEX]
			var n := 0
			var ys := {}
			var say: int = (ix.size() if ix != null and ix.size() > 0 else v.size()) / 3
			for t in say:
				var ic := true
				var c := Vector3.ZERO
				var my := -99.0
				for k in 3:
					var p: Vector3 = g * v[ix[t * 3 + k] if ix != null and ix.size() > 0 else t * 3 + k]
					ic = ic and absf(p.x) <= 4.02 and p.z > 13.5 and p.z < 16.9
					c += p / 3.0
					my = maxf(my, p.y)
				if ic and absf(c.x) < 3.98 and my > 1.3:
					n += 1
					ys["%.2f" % my] = int(ys.get("%.2f" % my, 0)) + 1
			if n > 0:
				print("ZB %s %s ucgen=%d/%d index=%s mat=%s yol=%s ys=%s" % [ad, m.name, n, say, ix != null and ix.size() > 0, m.material_override, w.get_path_to(m), str(ys).left(200)])
	for m: MultiMeshInstance3D in w.find_children("*", "MultiMeshInstance3D", true, false):
		if m.is_visible_in_tree() and (m.global_transform * m.get_aabb()).intersects(kutu) and m.multimesh:
			for i in m.multimesh.instance_count:
				var b := m.global_transform * m.multimesh.get_instance_transform(i) * m.multimesh.mesh.get_aabb()
				if b.intersects(kutu) and b.size.length() < 9.0 and b.size.length() > 0.7:
					print("ZB coklu %s %d %s" % [w.get_path_to(m), i, b])

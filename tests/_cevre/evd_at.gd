extends RefCounted
## Geçici (şehir/doğa şeridi): ordugâhın ilk at sırasına ve en yakın uzak çadıra birer im koyar; kare noktaları onların yerelinde
static func kur(ch: Node) -> void:
	var hm := Scenery.horse_mesh()
	var n := Node3D.new()
	n.name = "EvdAt"
	ch.add_child(n)
	for m: MultiMeshInstance3D in ch.get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		if m.multimesh and m.multimesh.mesh == hm and m.multimesh.instance_count > 5:
			n.global_transform = m.global_transform * m.multimesh.get_instance_transform(4)
			print("EVD at n=%d yer=%s" % [m.multimesh.instance_count, n.global_position])
			break
	var y := ch.get_tree().root.find_child("CadirYakin", true, false)
	print("EVD cadir_yakin=%s hucre=%d acik=%d" % [y, y._hucre.size() if y else -1, y._acik.size() if y else -1])

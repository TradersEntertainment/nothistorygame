extends Node3D
## Bölümsüz deneme: BurcNobeti ve SurGedigi boş sahnede tek satırla kurulur mu, kaç üçgen ve çizim ister, kaldırınca iz kalır mı?
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/ortak_sur_dene.tscn
const BurcNobeti := preload("res://scripts/level/burc_nobeti.gd")
const SurGedigi := preload("res://scripts/level/sur_gedigi.gd")


func _ready() -> void:
	var b := BurcNobeti.kur(self, [[Vector3(0, 12, 0), Vector2(4, 4)], [Vector3(20, 12, 0), Vector2(4, 4)], [Vector3(40, 12, 0), Vector2(3, 3)]])
	await get_tree().process_frame
	_say("burc", b)
	var g := SurGedigi.kur(self, Transform3D.IDENTITY, {"en": 12.0, "boy": 3.0, "kim": [[0.0, -1.5, 0.0, {"side": "O", "arm": "spear"}]]})
	await get_tree().process_frame
	_say("gedik", g)
	b.queue_free()
	g.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("ORTAK kalan cocuk=", get_child_count())
	get_tree().quit()


func _say(ad: String, kok: Node3D) -> void:
	var top := 0
	var ciz := 0
	for n in kok.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var kac := 1
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			kac = (n as MultiMeshInstance3D).multimesh.instance_count
		elif n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		if m == null:
			continue
		var u := 0
		for k in m.get_surface_count():
			var d := m.surface_get_arrays(k)
			u += ((d[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if d[Mesh.ARRAY_INDEX] != null else (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		top += u * kac
		ciz += m.get_surface_count()
		print("ORTAK ", ad, " ", n.name, " adet=", kac, " ucgen=", u * kac, " menzil=", (n as GeometryInstance3D).visibility_range_begin, "-", (n as GeometryInstance3D).visibility_range_end)
	print("ORTAK ", ad, " toplam ucgen=", top, " cizim=", ciz)
